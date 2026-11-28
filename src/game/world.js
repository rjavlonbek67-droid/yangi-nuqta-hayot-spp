import * as THREE from 'three';
import { buildChunk } from './world/chunk-factory.js';
import { chunkCoord, groundHeight, SPAWN } from './world/layout.js';
import { loadLibrary } from './world/library.js';
import { createMaterials } from './world/materials.js';
import { loadQualityId, qualityById, saveQualityId } from './world/quality.js';

export async function createWorld() {
  let quality = qualityById(loadQualityId());
  const library = await loadLibrary(quality);
  const group = new THREE.Group();
  const colliders = [];
  const chunks = new Map();
  const frustum = new THREE.Frustum();
  const viewMatrix = new THREE.Matrix4();
  const materials = createMaterials(library.maps);
  const sun = new THREE.DirectionalLight(0xfff1d6, 2.2);
  sun.position.set(40, 56, 24);
  sun.castShadow = quality.shadows;
  sun.shadow.mapSize.set(quality.shadowSize, quality.shadowSize);
  sun.shadow.camera.near = 4;
  sun.shadow.camera.far = 160;
  sun.shadow.camera.left = -48;
  sun.shadow.camera.right = 48;
  sun.shadow.camera.top = 48;
  sun.shadow.camera.bottom = -48;
  sun.shadow.bias = -0.0003;
  sun.shadow.normalBias = 0.05;
  group.add(sun);
  group.add(sun.target);
  group.add(new THREE.HemisphereLight(0xc5ddff, 0x4a6a3a, 1.2));
  const fill = new THREE.DirectionalLight(0xd5e4f5, 0.6);
  fill.position.set(-24, 18, -12);
  group.add(fill);

  const context = () => ({ materials, models: library.models, quality });

  function mount(cx, cz) {
    const chunk = buildChunk(cx, cz, context());
    group.add(chunk.group);
    for (const box of chunk.colliders) colliders.push(box);
    chunks.set(`${cx},${cz}`, chunk);
  }

  function unmount(key) {
    const chunk = chunks.get(key);
    if (!chunk) return;
    group.remove(chunk.group);
    for (const box of chunk.colliders) {
      const index = colliders.indexOf(box);
      if (index >= 0) colliders.splice(index, 1);
    }
    chunk.dispose();
    chunks.delete(key);
  }

  function sync(position) {
    const cx = chunkCoord(position.x);
    const cz = chunkCoord(position.z);
    const keep = new Set();
    for (let z = cz - quality.radius; z <= cz + quality.radius; z += 1) {
      for (let x = cx - quality.radius; x <= cx + quality.radius; x += 1) {
        const key = `${x},${z}`;
        keep.add(key);
        if (!chunks.has(key)) mount(x, z);
      }
    }
    for (const key of [...chunks.keys()]) {
      if (!keep.has(key)) unmount(key);
    }
  }

  sync(SPAWN);
  let elapsed = 0;

  return {
    group,
    colliders,
    sun,
    fogNear: 28,
    get fogFar() { return quality.fog; },
    get qualityId() { return quality.id; },
    get qualityLabel() { return quality.label; },
    groundHeight,
    loadedCount: () => chunks.size,
    loadedKeys: () => [...chunks.keys()],
    catalog: library.catalog,
    update(position, camera, dt) {
      elapsed += dt;
      materials.water.emissive.setHex(0x164850);
      materials.water.emissiveIntensity = 0.08 + Math.sin(elapsed * 0.8) * 0.05;
      sync(position);
      viewMatrix.multiplyMatrices(camera.projectionMatrix, camera.matrixWorldInverse);
      frustum.setFromProjectionMatrix(viewMatrix);
      for (const chunk of chunks.values()) {
        const visible = frustum.intersectsBox(chunk.box);
        chunk.group.visible = visible;
        const distance = Math.hypot(chunk.centerX - position.x, chunk.centerZ - position.z);
        chunk.details.visible = visible && distance < quality.detailDistance;
      }
    },
    setQuality(id) {
      quality = qualityById(id);
      saveQualityId(quality.id);
      sun.castShadow = quality.shadows;
      sun.shadow.mapSize.set(quality.shadowSize, quality.shadowSize);
      if (sun.shadow.map) {
        sun.shadow.map.dispose();
        sun.shadow.map = null;
      }
      for (const key of [...chunks.keys()]) unmount(key);
      return quality;
    },
    applyGraphics(renderer) {
      renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, quality.pixelRatio));
      renderer.shadowMap.enabled = quality.shadows;
    },
  };
}
