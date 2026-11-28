import * as THREE from 'three';

function material(color, extras = {}) {
  return new THREE.MeshStandardMaterial({
    color,
    roughness: 0.86,
    metalness: 0,
    ...extras,
  });
}

function box(parent, size, position, mat, colliders, blocks) {
  const mesh = new THREE.Mesh(new THREE.BoxGeometry(size[0], size[1], size[2]), mat);
  mesh.position.set(position[0], position[1], position[2]);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  parent.add(mesh);
  if (blocks) {
    colliders.push({
      minX: position[0] - size[0] / 2,
      maxX: position[0] + size[0] / 2,
      minY: position[1] - size[1] / 2,
      maxY: position[1] + size[1] / 2,
      minZ: position[2] - size[2] / 2,
      maxZ: position[2] + size[2] / 2,
    });
  }
  return mesh;
}

function building(parent, colliders, spec, wall, roof, glass) {
  const [w, h, d] = spec.size;
  const [x, , z] = spec.pos;
  box(parent, [w, h, d], [x, h / 2, z], wall, colliders, true);
  box(parent, [w + 0.4, 0.28, d + 0.4], [x, h + 0.14, z], roof, colliders, false);
  const faceZ = z + d / 2 + 0.02;
  const rows = h > 7 ? 3 : 2;
  const cols = w > 7 ? 3 : 2;
  for (let row = 0; row < rows; row += 1) {
    for (let col = 0; col < cols; col += 1) {
      const wx = x - w * 0.28 + (col * w * 0.28);
      const wy = 1.3 + row * 1.7;
      box(parent, [0.7, 0.9, 0.06], [wx, wy, faceZ], glass, colliders, false);
    }
  }
  if (spec.awning) {
    box(parent, [w * 0.7, 0.08, 1.3], [x, 2.4, z + d / 2 + 0.55], roof, colliders, false);
  }
}

function tree(parent, colliders, x, z, scale, trunkMat, leafMat) {
  const trunkH = 1.5 * scale;
  box(parent, [0.28 * scale, trunkH, 0.28 * scale], [x, trunkH / 2, z], trunkMat, colliders, true);
  const crown = new THREE.Mesh(new THREE.SphereGeometry(0.95 * scale, 12, 10), leafMat);
  crown.position.set(x, trunkH + 0.55 * scale, z);
  crown.castShadow = true;
  crown.receiveShadow = true;
  parent.add(crown);
}

export function createWorld() {
  const group = new THREE.Group();
  const colliders = [];

  const grass = material(0x3f8a45);
  const grassDark = material(0x2f6d38);
  const roadMat = material(0x3c4248, { roughness: 0.95 });
  const lineMat = material(0xf2f2ea);
  const dirt = material(0x8a6a45);
  const trunk = material(0x6b4a32);
  const leaf = material(0x2d7a3a);
  const leafDeep = material(0x246332);
  const glass = material(0x16303a, { emissive: 0xffe1b0, emissiveIntensity: 0.28, roughness: 0.25 });
  const beige = material(0xe7d7bc);
  const white = material(0xf4f1ea);
  const terra = material(0xd8e0e4);
  const slate = material(0xc9b59a);
  const roofTile = material(0xc45c3e);
  const roofGray = material(0x5e6e78);
  const roofGold = material(0xc47b4a);

  const ground = new THREE.Mesh(new THREE.PlaneGeometry(180, 180), grass);
  ground.rotation.x = -Math.PI / 2;
  ground.receiveShadow = true;
  group.add(ground);

  const patch = new THREE.Mesh(new THREE.CircleGeometry(22, 28), grassDark);
  patch.rotation.x = -Math.PI / 2;
  patch.position.y = 0.01;
  patch.receiveShadow = true;
  group.add(patch);

  box(group, [3.2, 0.04, 16], [0, 0.03, 8], dirt, colliders, false);
  box(group, [96, 0.05, 8], [0, 0.04, 0], roadMat, colliders, false);
  box(group, [96, 0.04, 1.1], [0, 0.05, 4.4], material(0xb7b2a6), colliders, false);
  box(group, [96, 0.04, 1.1], [0, 0.05, -4.4], material(0xb7b2a6), colliders, false);
  for (let i = -8; i <= 8; i += 1) {
    box(group, [1.4, 0.02, 0.16], [i * 5, 0.08, 0], lineMat, colliders, false);
  }
  for (let i = -3; i <= 3; i += 1) {
    box(group, [0.7, 0.02, 0.28], [0, 0.08, i * 0.7], lineMat, colliders, false);
  }

  building(group, colliders, { pos: [-6, 0, -14], size: [8, 9, 7.5] }, white, roofGray, glass);
  building(group, colliders, { pos: [9, 0, -18], size: [7, 6.2, 8], awning: true }, beige, roofTile, glass);
  building(group, colliders, { pos: [-16, 0, -7], size: [6.2, 5, 7] }, terra, roofGray, glass);
  building(group, colliders, { pos: [15, 0, -7], size: [9, 4.4, 6], awning: true }, slate, roofGold, glass);

  const trees = [
    [-12, 8, 1.1], [12, 9, 1.3], [-8, 12, 0.9], [7, 13, 1.2],
    [-20, -2, 1.4], [22, -1, 1.1], [-4, -22, 1.3], [6, -24, 1],
    [20, -16, 1.2], [-18, -18, 1.15], [2, 20, 0.8], [-14, 16, 1],
  ];
  trees.forEach(([x, z, scale], index) => {
    tree(group, colliders, x, z, scale, trunk, index % 2 ? leafDeep : leaf);
  });

  const crate = material(0xa56b3c);
  box(group, [0.9, 0.7, 0.9], [3.2, 0.35, 6.5], crate, colliders, true);
  box(group, [0.7, 0.55, 0.7], [4.1, 0.28, 6.2], crate, colliders, true);
  box(group, [1.1, 0.8, 0.8], [-3.4, 0.4, 7.2], crate, colliders, true);

  const grassTuft = new THREE.ConeGeometry(0.09, 0.55, 4);
  const tuftMat = material(0x3c8f40);
  const tufts = new THREE.InstancedMesh(grassTuft, tuftMat, 220);
  tufts.castShadow = false;
  const dummy = new THREE.Object3D();
  let seed = 20261128;
  const rand = () => {
    seed = (seed * 1664525 + 1013904223) % 4294967296;
    return seed / 4294967296;
  };
  let placed = 0;
  let guard = 0;
  while (placed < 220 && guard < 2000) {
    guard += 1;
    const x = (rand() - 0.5) * 70;
    const z = (rand() - 0.5) * 70;
    if (Math.abs(z) < 5.2 && Math.abs(x) < 48) continue;
    if (Math.abs(x) < 2 && z > 0 && z < 16) continue;
    dummy.position.set(x, 0.2, z);
    dummy.scale.set(1, 0.7 + rand() * 0.8, 1);
    dummy.rotation.y = rand() * Math.PI;
    dummy.updateMatrix();
    tufts.setMatrixAt(placed, dummy.matrix);
    placed += 1;
  }
  tufts.count = placed;
  group.add(tufts);

  const sun = new THREE.DirectionalLight(0xfff2d8, 2.15);
  sun.position.set(28, 42, 18);
  sun.castShadow = true;
  sun.shadow.mapSize.set(2048, 2048);
  sun.shadow.camera.near = 2;
  sun.shadow.camera.far = 90;
  sun.shadow.camera.left = -28;
  sun.shadow.camera.right = 28;
  sun.shadow.camera.top = 28;
  sun.shadow.camera.bottom = -28;
  sun.shadow.bias = -0.00025;
  sun.shadow.normalBias = 0.04;
  group.add(sun);
  group.add(sun.target);

  const hemi = new THREE.HemisphereLight(0xb7d4ff, 0x3d5a32, 0.72);
  group.add(hemi);
  const fill = new THREE.DirectionalLight(0xc5d7ef, 0.35);
  fill.position.set(-20, 12, -10);
  group.add(fill);

  return { group, colliders, sun };
}
