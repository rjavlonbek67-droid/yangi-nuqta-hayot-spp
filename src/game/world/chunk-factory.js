import * as THREE from 'three';
import {
  CHUNK,
  blockedRects,
  buildableRects,
  chunkSeed,
  groundHeight,
  landUse,
  mulberry32,
  roadRects,
} from './layout.js';
import { signMaterial } from './materials.js';
import { scatterPoints } from './scatter.js';

const dummy = new THREE.Object3D();
const SHOP_NAMES = ["DO'KON", 'OVQAT', 'OSHXONA', 'BOZOR', 'NON', 'CHOYXONA'];
const WALLS = ['brick', 'plaster', 'paint', 'concreteWall', 'paintAlt'];
const cone = new THREE.ConeGeometry(0.85, 3.4, 6);
const flowerGeo = new THREE.SphereGeometry(0.16, 6, 5);

function tileUv(geometry, scaleX, scaleY) {
  const uv = geometry.attributes.uv;
  for (let index = 0; index < uv.count; index += 1) {
    uv.setXY(index, uv.getX(index) * scaleX, uv.getY(index) * scaleY);
  }
  uv.needsUpdate = true;
}

function addMesh(group, geometry, material, x, y, z, disposables, shadow) {
  const mesh = new THREE.Mesh(geometry, material);
  mesh.position.set(x, y, z);
  mesh.castShadow = shadow;
  mesh.receiveShadow = true;
  mesh.userData.disposeGeometry = true;
  group.add(mesh);
  disposables.push(geometry);
  return mesh;
}

function plane(rect, y, material, disposables, group, tile) {
  const width = Math.max(0.2, rect.maxX - rect.minX);
  const depth = Math.max(0.2, rect.maxZ - rect.minZ);
  const geometry = new THREE.PlaneGeometry(width, depth, 1, 1);
  tileUv(geometry, width / tile, depth / tile);
  geometry.rotateX(-Math.PI / 2);
  return addMesh(group, geometry, material, (rect.minX + rect.maxX) / 2, y, (rect.minZ + rect.maxZ) / 2, disposables, false);
}

function solid(group, rect, height, material, colliders, disposables, shadow) {
  const width = rect.maxX - rect.minX;
  const depth = rect.maxZ - rect.minZ;
  const geometry = new THREE.BoxGeometry(width, height, depth);
  tileUv(geometry, width / 2.4, height / 2.4);
  addMesh(group, geometry, material, (rect.minX + rect.maxX) / 2, height / 2, (rect.minZ + rect.maxZ) / 2, disposables, shadow);
  colliders.push({
    minX: rect.minX,
    maxX: rect.maxX,
    minY: 0,
    maxY: height,
    minZ: rect.minZ,
    maxZ: rect.maxZ,
  });
}

function instanceParts(group, model, points, castShadow) {
  if (!model || points.length === 0) return;
  for (const part of model.parts) {
    const mesh = new THREE.InstancedMesh(part.geometry, part.material, points.length);
    mesh.castShadow = castShadow;
    mesh.receiveShadow = true;
    points.forEach((point, index) => {
      dummy.position.set(point.x, groundHeight(point.x, point.z), point.z);
      dummy.rotation.set(0, point.rot, 0);
      dummy.scale.setScalar(point.scale);
      dummy.updateMatrix();
      mesh.setMatrixAt(index, dummy.matrix);
    });
    group.add(mesh);
  }
}

function pick(list, rng) {
  return list[Math.floor(rng() * list.length) % list.length];
}

function footprintAgainstRoad(lot, roads, depth) {
  let best = null;
  let bestDistance = Infinity;
  const centerX = (lot.minX + lot.maxX) / 2;
  const centerZ = (lot.minZ + lot.maxZ) / 2;
  for (const road of roads) {
    const dx = Math.max(road.minX - centerX, 0, centerX - road.maxX);
    const dz = Math.max(road.minZ - centerZ, 0, centerZ - road.maxZ);
    const distance = dx * dx + dz * dz;
    if (distance < bestDistance) {
      bestDistance = distance;
      best = road;
    }
  }
  const width = lot.maxX - lot.minX;
  const span = lot.maxZ - lot.minZ;
  const useDepth = Math.min(depth, Math.max(6, Math.min(width, span) - 0.8));
  if (!best) {
    return { minX: lot.minX + 0.4, maxX: lot.maxX - 0.4, minZ: lot.minZ + 0.4, maxZ: lot.minZ + useDepth };
  }
  const roadCenterX = (best.minX + best.maxX) / 2;
  const roadCenterZ = (best.minZ + best.maxZ) / 2;
  if (Math.abs(centerX - roadCenterX) > Math.abs(centerZ - roadCenterZ)) {
    if (centerX > roadCenterX) {
      return { minX: lot.minX + 0.3, maxX: lot.minX + useDepth, minZ: lot.minZ + 0.4, maxZ: lot.maxZ - 0.4 };
    }
    return { minX: lot.maxX - useDepth, maxX: lot.maxX - 0.3, minZ: lot.minZ + 0.4, maxZ: lot.maxZ - 0.4 };
  }
  if (centerZ > roadCenterZ) {
    return { minX: lot.minX + 0.4, maxX: lot.maxX - 0.4, minZ: lot.minZ + 0.3, maxZ: lot.minZ + useDepth };
  }
  return { minX: lot.minX + 0.4, maxX: lot.maxX - 0.4, minZ: lot.maxZ - useDepth, maxZ: lot.maxZ - 0.3 };
}

function lotsIn(rect, rng) {
  const alongX = (rect.maxX - rect.minX) >= (rect.maxZ - rect.minZ);
  const length = alongX ? rect.maxX - rect.minX : rect.maxZ - rect.minZ;
  const lots = [];
  let cursor = 0;
  while (cursor < length - 7 && lots.length < 5) {
    const size = Math.min(length - cursor, 9 + rng() * 7);
    if (size < 7) break;
    lots.push(alongX
      ? { minX: rect.minX + cursor, maxX: rect.minX + cursor + size, minZ: rect.minZ, maxZ: rect.maxZ }
      : { minX: rect.minX, maxX: rect.maxX, minZ: rect.minZ + cursor, maxZ: rect.minZ + cursor + size });
    cursor += size + 1.1;
  }
  return lots;
}

function addBuilding(group, details, colliders, disposables, footprint, floors, materials, style, rng, quality, name) {
  const height = floors * 3.05;
  const wall = style.glass ? materials.glass : materials[pick(WALLS, rng)];
  solid(group, footprint, height, wall, colliders, disposables, quality.shadows);
  if (!style.glass) {
    const roof = {
      minX: footprint.minX - 0.35,
      maxX: footprint.maxX + 0.35,
      minZ: footprint.minZ - 0.35,
      maxZ: footprint.maxZ + 0.35,
    };
    const geometry = new THREE.BoxGeometry(roof.maxX - roof.minX, 0.34, roof.maxZ - roof.minZ);
    addMesh(group, geometry, materials.roof, (roof.minX + roof.maxX) / 2, height + 0.17, (roof.minZ + roof.maxZ) / 2, disposables, quality.shadows);
  }
  if (style.awning) {
    const awning = {
      minX: footprint.minX + 0.4,
      maxX: footprint.maxX - 0.4,
      minZ: footprint.minZ - 1.3,
      maxZ: footprint.minZ + 0.2,
    };
    const geometry = new THREE.BoxGeometry(awning.maxX - awning.minX, 0.12, 1.5);
    addMesh(group, geometry, materials.paintAlt, (footprint.minX + footprint.maxX) / 2, 3.15, footprint.minZ - 0.55, disposables, false);
    const sign = new THREE.PlaneGeometry(Math.min(4.2, footprint.maxX - footprint.minX), 1.05);
    const signMesh = addMesh(group, sign, signMaterial(name), (footprint.minX + footprint.maxX) / 2, 4.3, footprint.minZ - 0.08, disposables, false);
    signMesh.castShadow = false;
  }
  if (!quality.windows) return;
  const windows = [];
  const cols = Math.max(2, Math.floor((footprint.maxX - footprint.minX) / 3));
  for (let floor = 0; floor < floors; floor += 1) {
    for (let column = 0; column < cols; column += 1) {
      const x = footprint.minX + ((column + 0.5) * (footprint.maxX - footprint.minX)) / cols;
      windows.push({ x, y: 1.5 + floor * 3.05, z: footprint.maxZ + 0.06 });
      windows.push({ x, y: 1.5 + floor * 3.05, z: footprint.minZ - 0.06 });
    }
  }
  if (windows.length === 0) return;
  const geometry = new THREE.BoxGeometry(0.85, 1.15, 0.08);
  const mesh = new THREE.InstancedMesh(geometry, materials.glass, windows.length);
  windows.forEach((window, index) => {
    dummy.position.set(window.x, window.y, window.z);
    dummy.rotation.set(0, 0, 0);
    dummy.scale.set(1, 1, 1);
    dummy.updateMatrix();
    mesh.setMatrixAt(index, dummy.matrix);
  });
  details.add(mesh);
  disposables.push(geometry);
}

function addStreetProps(group, details, roads, models, materials, quality, disposables, colliders) {
  const lamps = [];
  for (const road of roads) {
    if (road.kind === 'dirt') continue;
    const acrossX = road.maxX - road.minX > road.maxZ - road.minZ;
    const span = acrossX ? [road.minX + 8, road.maxX - 8] : [road.minZ + 8, road.maxZ - 8];
    for (let cursor = span[0]; cursor < span[1]; cursor += 18) {
      if (acrossX) lamps.push({ x: cursor, z: road.minZ - 1.6, rot: 0, scale: 1 });
      else lamps.push({ x: road.minX - 1.6, z: cursor, rot: Math.PI / 2, scale: 1 });
    }
    if (road.kind === 'avenue' || road.kind === 'boulevard') {
      for (let step = 0; step < 6; step += 1) {
        const along = acrossX
          ? road.minX + ((step + 0.5) * (road.maxX - road.minX)) / 6
          : road.minZ + ((step + 0.5) * (road.maxZ - road.minZ)) / 6;
        const geometry = new THREE.BoxGeometry(acrossX ? 1.4 : 0.35, 0.04, acrossX ? 0.35 : 1.4);
        const x = acrossX ? along : (road.minX + road.maxX) / 2;
        const z = acrossX ? (road.minZ + road.maxZ) / 2 : along;
        addMesh(details, geometry, materials.line, x, 0.07, z, disposables, false);
      }
    }
  }
  instanceParts(group, models.streetlight[0], lamps, quality.shadows);
  if ((roads.some((road) => road.kind === 'avenue') && roads.some((road) => road.kind === 'boulevard'))) {
    const corners = [
      [roads.find((road) => road.kind === 'boulevard').minX - 1.2, roads.find((road) => road.kind === 'avenue').minZ - 1.2],
      [roads.find((road) => road.kind === 'boulevard').maxX + 1.2, roads.find((road) => road.kind === 'avenue').maxZ + 1.2],
    ];
    for (const [x, z] of corners) {
      const pole = new THREE.CylinderGeometry(0.08, 0.08, 4.2, 6);
      addMesh(group, pole, materials.concreteWall, x, 2.1, z, disposables, quality.shadows);
      for (const [offset, color] of [[3.5, 0xc4473a], [2.9, 0xe0b64a], [2.3, 0x3c8f4a]]) {
        const lamp = new THREE.BoxGeometry(0.28, 0.28, 0.16);
        const mesh = addMesh(group, lamp, new THREE.MeshStandardMaterial({ color, emissive: color, emissiveIntensity: 0.35 }), x + 0.2, offset, z, disposables, false);
        mesh.castShadow = false;
      }
      colliders.push({ minX: x - 0.2, maxX: x + 0.4, minY: 0, maxY: 4.2, minZ: z - 0.2, maxZ: z + 0.2 });
    }
  }
}

function addVegetation(group, details, rects, exclusions, models, materials, quality, rng, disposables, colliders, density) {
  const trees = [];
  const bushes = [];
  const flowers = [];
  for (const rect of rects) {
    trees.push(...scatterPoints(rng, rect, Math.max(1, Math.round(quality.trees * density)), exclusions, 6));
    bushes.push(...scatterPoints(rng, rect, Math.max(0, Math.round(quality.trees * density * 0.45)), exclusions, 3.5));
    flowers.push(...scatterPoints(rng, rect, Math.round(quality.flowers * density), exclusions, 1.2));
  }
  const real = models.tree.length > 0 ? trees.slice(0, quality.realTrees) : [];
  const standins = models.tree.length > 0 ? trees.slice(quality.realTrees) : trees;
  if (models.tree.length > 0) {
    const groups = models.tree.map(() => []);
    real.forEach((point, index) => groups[index % groups.length].push(point));
    groups.forEach((points, index) => instanceParts(group, models.tree[index], points, quality.shadows && quality.id === 'high'));
  }
  if (standins.length > 0) {
    const mesh = new THREE.InstancedMesh(cone, materials.leaf, standins.length);
    standins.forEach((point, index) => {
      dummy.position.set(point.x, groundHeight(point.x, point.z) + 1.6, point.z);
      dummy.rotation.set(0, point.rot, 0);
      dummy.scale.setScalar(point.scale);
      dummy.updateMatrix();
      mesh.setMatrixAt(index, dummy.matrix);
    });
    group.add(mesh);
  }
  instanceParts(details, models.bush[0], bushes, false);
  if (flowers.length > 0) {
    const mesh = new THREE.InstancedMesh(flowerGeo, materials.flower[0], flowers.length);
    flowers.forEach((point, index) => {
      dummy.position.set(point.x, groundHeight(point.x, point.z) + 0.12, point.z);
      dummy.rotation.set(0, 0, 0);
      dummy.scale.setScalar(0.7 + (index % 3) * 0.2);
      dummy.updateMatrix();
      mesh.setMatrixAt(index, dummy.matrix);
    });
    details.add(mesh);
  }
  const rocks = [];
  for (const rect of rects) rocks.push(...scatterPoints(rng, rect, Math.round(2 * density), exclusions, 5));
  if (models.rock.length > 0) {
    const groups = models.rock.map(() => []);
    rocks.forEach((point, index) => groups[index % groups.length].push(point));
    groups.forEach((points, index) => instanceParts(group, models.rock[index], points, false));
  }
  for (const tree of real) {
    colliders.push({
      minX: tree.x - 0.32,
      maxX: tree.x + 0.32,
      minY: groundHeight(tree.x, tree.z),
      maxY: groundHeight(tree.x, tree.z) + 2,
      minZ: tree.z - 0.32,
      maxZ: tree.z + 0.32,
    });
  }
  const grassPoints = [];
  for (const rect of rects) grassPoints.push(...scatterPoints(rng, rect, Math.round(quality.grass * density), exclusions, 1.1));
  if (grassPoints.length > 0) {
    const geometry = new THREE.ConeGeometry(0.08, 0.5, 4);
    const mesh = new THREE.InstancedMesh(geometry, materials.leaf, grassPoints.length);
    grassPoints.forEach((point, index) => {
      dummy.position.set(point.x, groundHeight(point.x, point.z) + 0.2, point.z);
      dummy.rotation.set(0, point.rot, 0);
      dummy.scale.set(1, 0.7 + (index % 5) * 0.12, 1);
      dummy.updateMatrix();
      mesh.setMatrixAt(index, dummy.matrix);
    });
    details.add(mesh);
    disposables.push(geometry);
  }
}

function addWater(group, colliders, disposables, rect, materials) {
  plane(rect, 0.2, materials.water, disposables, group, 8);
  colliders.push({ minX: rect.minX, maxX: rect.maxX, minY: 0, maxY: 1.5, minZ: rect.minZ, maxZ: rect.maxZ });
}

export function buildChunk(cx, cz, ctx) {
  const group = new THREE.Group();
  const details = new THREE.Group();
  group.add(details);
  const colliders = [];
  const disposables = [];
  const use = landUse(cx, cz);
  const roads = roadRects(cx, cz);
  const blocked = blockedRects(cx, cz);
  const rng = mulberry32(chunkSeed(cx, cz, 20261128));
  const { materials, models, quality } = ctx;
  const bounds = { minX: cx * CHUNK, maxX: (cx + 1) * CHUNK, minZ: cz * CHUNK, maxZ: (cz + 1) * CHUNK };

  const segments = use === 'hills' || use === 'forest' ? quality.segments : 1;
  const groundGeo = new THREE.PlaneGeometry(CHUNK, CHUNK, segments, segments);
  groundGeo.rotateX(-Math.PI / 2);
  const positions = groundGeo.attributes.position;
  for (let index = 0; index < positions.count; index += 1) {
    const x = cx * CHUNK + CHUNK / 2 + positions.getX(index);
    const z = cz * CHUNK + CHUNK / 2 + positions.getZ(index);
    positions.setY(index, groundHeight(x, z));
  }
  groundGeo.computeVertexNormals();
  tileUv(groundGeo, CHUNK / 8, CHUNK / 8);
  const groundMaterial = use === 'lake' || use === 'river' ? materials.sand : (use === 'wild' || use === 'field' ? materials.ground : materials.grass);
  const ground = new THREE.Mesh(groundGeo, groundMaterial);
  ground.position.set(cx * CHUNK + CHUNK / 2, 0, cz * CHUNK + CHUNK / 2);
  ground.receiveShadow = true;
  ground.userData.disposeGeometry = true;
  group.add(ground);
  disposables.push(groundGeo);

  for (const road of roads) {
    plane(road, 0.05, road.kind === 'dirt' ? materials.dirt : materials.asphalt, disposables, group, road.kind === 'dirt' ? 6 : 5);
  }
  for (const walk of blocked) {
    plane(walk, 0.03, materials.concrete, disposables, group, 4);
  }
  addStreetProps(group, details, roads, models, materials, quality, disposables, colliders);

  const exclusions = [...blocked];
  const footprints = [];
  const city = ['shops', 'towers', 'offices', 'houses', 'apartments', 'street', 'intersection'].includes(use);
  if (city) {
    const style = {
      shops: { floors: [1, 2], depth: 11, glass: false, awning: true },
      towers: { floors: [12, 20], depth: 16, glass: true, awning: false },
      offices: { floors: [5, 9], depth: 14, glass: false, awning: false },
      houses: { floors: [1, 2], depth: 9, glass: false, awning: false },
      apartments: { floors: [4, 7], depth: 12, glass: false, awning: false },
      street: { floors: [2, 4], depth: 11, glass: false, awning: false },
      intersection: { floors: [3, 6], depth: 12, glass: false, awning: false },
    }[use];
    for (const rect of buildableRects(cx, cz)) {
      for (const lot of lotsIn(rect, rng)) {
        const footprint = footprintAgainstRoad(lot, roads, style.depth);
        if (footprint.maxX - footprint.minX < 6 || footprint.maxZ - footprint.minZ < 6) continue;
        const floors = style.floors[0] + Math.floor(rng() * (style.floors[1] - style.floors[0] + 1));
        addBuilding(group, details, colliders, disposables, footprint, floors, materials, style, rng, quality, pick(SHOP_NAMES, rng));
        footprints.push(footprint);
        exclusions.push(footprint);
      }
    }
  }

  if (use === 'parking') {
    plane(bounds, 0.04, materials.asphalt, disposables, group, 5);
    for (let row = 0; row < 4; row += 1) {
      const z = bounds.minZ + 12 + row * 12;
      for (let stall = 0; stall < 5; stall += 1) {
        const x = bounds.minX + 8 + stall * 11;
        const geometry = new THREE.BoxGeometry(0.12, 0.02, 6);
        addMesh(details, geometry, materials.line, x, 0.08, z, disposables, false);
      }
    }
    if (models.hydrant[0]) instanceParts(group, models.hydrant[0], [{ x: bounds.maxX - 4, z: bounds.minZ + 4, rot: 0, scale: 1 }], false);
    if (models.fence[0]) {
      const posts = [];
      for (let cursor = bounds.minX + 2; cursor < bounds.maxX - 2; cursor += models.fence[0].length * 0.95) {
        posts.push({ x: cursor, z: bounds.minZ + 2, rot: Math.PI / 2, scale: 1 });
      }
      instanceParts(group, models.fence[0], posts, false);
    }
  }

  if (use === 'park' || use === 'field' || use === 'forest' || use === 'hills' || use === 'wild') {
    const path = { minX: bounds.minX + CHUNK * 0.42, maxX: bounds.minX + CHUNK * 0.58, minZ: bounds.minZ + 4, maxZ: bounds.maxZ - 4 };
    if (use === 'park') {
      plane(path, 0.04, materials.dirt, disposables, group, 5);
      exclusions.push(path);
      const benchZ = bounds.minZ + 16;
      const seat = new THREE.BoxGeometry(1.8, 0.12, 0.5);
      addMesh(group, seat, materials.wood, bounds.minX + 8, 0.48, benchZ, disposables, quality.shadows);
      colliders.push({ minX: bounds.minX + 7, maxX: bounds.minX + 9, minY: 0, maxY: 0.7, minZ: benchZ - 0.4, maxZ: benchZ + 0.4 });
    }
  }

  if (use === 'lake' || use === 'river') {
    const shore = use === 'river' ? 18 : 8;
    const joined = (nx, nz) => landUse(nx, nz) === use;
    const water = {
      minX: bounds.minX + (joined(cx - 1, cz) ? 0 : shore),
      maxX: bounds.maxX - (joined(cx + 1, cz) ? 0 : shore),
      minZ: bounds.minZ + (joined(cx, cz - 1) ? 0 : shore),
      maxZ: bounds.maxZ - (joined(cx, cz + 1) ? 0 : shore),
    };
    addWater(group, colliders, disposables, water, materials);
    exclusions.push(water);
  }

  if (use === 'shops' && cx === 1) {
    const stop = { minX: 70, maxX: 76, minZ: 39.5, maxZ: 42.2 };
    solid(group, { minX: stop.minX, maxX: stop.maxX, minZ: stop.minZ, maxZ: stop.minZ + 0.25 }, 2.5, materials.concrete, colliders, disposables, quality.shadows);
    const roof = new THREE.BoxGeometry(6.2, 0.12, 2.8);
    addMesh(group, roof, materials.paintAlt, 73, 2.55, 40.8, disposables, quality.shadows);
    const board = new THREE.PlaneGeometry(3.2, 0.7);
    addMesh(group, board, signMaterial('BEKAT'), 73, 2.1, 39.7, disposables, false);
  }

  const natureDensity = city ? 0.25 : (use === 'forest' ? 1 : use === 'wild' ? 0.35 : 0.7);
  const areas = city ? buildableRects(cx, cz) : [bounds];
  if (use !== 'lake' && use !== 'river' && use !== 'parking') {
    addVegetation(group, details, areas, exclusions, models, materials, quality, rng, disposables, colliders, natureDensity);
  } else if (use === 'lake' || use === 'river') {
    addVegetation(group, details, [bounds], exclusions, models, materials, quality, rng, disposables, colliders, 0.35);
  }

  return {
    group,
    details,
    colliders,
    box: new THREE.Box3(
      new THREE.Vector3(bounds.minX, -1, bounds.minZ),
      new THREE.Vector3(bounds.maxX, 80, bounds.maxZ),
    ),
    centerX: (bounds.minX + bounds.maxX) / 2,
    centerZ: (bounds.minZ + bounds.maxZ) / 2,
    dispose() {
      for (const geometry of disposables) geometry.dispose();
    },
  };
}
