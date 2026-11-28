import * as THREE from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';

const HEIGHT = {
  tree: 9,
  bush: 1.7,
  rock: 1.5,
  streetlight: 6.2,
  hydrant: 1.05,
  fence: 1.6,
};

function extractRoot(root, targetHeight) {
  root.position.set(0, 0, 0);
  root.rotation.set(0, 0, 0);
  root.scale.set(1, 1, 1);
  root.updateMatrixWorld(true);
  const bounds = new THREE.Box3().setFromObject(root);
  const size = new THREE.Vector3();
  bounds.getSize(size);
  const scale = targetHeight / Math.max(size.y, 0.001);
  root.scale.setScalar(scale);
  root.position.set(
    -((bounds.min.x + bounds.max.x) / 2) * scale,
    -bounds.min.y * scale,
    -((bounds.min.z + bounds.max.z) / 2) * scale,
  );
  root.updateMatrixWorld(true);
  const fitted = new THREE.Box3().setFromObject(root);
  const fittedSize = new THREE.Vector3();
  fitted.getSize(fittedSize);
  const parts = [];
  root.traverse((node) => {
    if (!node.isMesh) return;
    const geometry = node.geometry.clone();
    geometry.applyMatrix4(node.matrixWorld);
    const material = Array.isArray(node.material) ? node.material[0] : node.material;
    if (material && material.transparent && material.alphaTest < 0.2) {
      material.transparent = false;
      material.alphaTest = 0.45;
      material.depthWrite = true;
    }
    parts.push({ geometry, material });
  });
  return { parts, length: Math.max(fittedSize.x, fittedSize.z, 1) };
}

function extractPreferred(gltf, targetHeight, name) {
  const match = gltf.scene.children.find((child) => child.name === name);
  if (!match) return extractVariants(gltf, targetHeight);
  const holder = new THREE.Group();
  holder.add(match);
  return [extractRoot(holder, targetHeight)];
}

function extractVariants(gltf, targetHeight) {
  const children = [...gltf.scene.children];
  if (children.length <= 1) return [extractRoot(gltf.scene, targetHeight)];
  return children.map((child) => {
    const holder = new THREE.Group();
    holder.add(child);
    return extractRoot(holder, targetHeight);
  });
}

function makeFoliage(bark, height, kind) {
  const root = new THREE.Group();
  const trunkMaterial = new THREE.MeshStandardMaterial({ map: bark, roughness: 0.92 });
  const crown = new THREE.MeshStandardMaterial({
    color: kind === 'fir' ? 0x1d6840 : kind === 'bush' ? 0x3c8644 : 0x2b6d39,
    roughness: 0.9,
  });
  if (kind === 'bush') {
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.07, 0.11, 0.32, 6), trunkMaterial);
    trunk.position.y = 0.16;
    root.add(trunk);
    const ball = new THREE.Mesh(new THREE.SphereGeometry(0.4, 7, 6), crown);
    ball.position.y = 0.48;
    ball.scale.set(1, 0.72, 1);
    root.add(ball);
  } else {
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.045, 0.08, 0.26, 6), trunkMaterial);
    trunk.position.y = 0.13;
    root.add(trunk);
    const layers = kind === 'fir' ? 3 : 2;
    for (let layer = 0; layer < layers; layer += 1) {
      const cone = new THREE.Mesh(new THREE.ConeGeometry(0.36 - layer * 0.07, 0.34, 7), crown);
      cone.position.y = 0.34 + layer * 0.2;
      root.add(cone);
    }
  }
  return extractRoot(root, height);
}

function loadTexture(url, color) {
  const loader = new THREE.TextureLoader();
  return loader.loadAsync(url).then((texture) => {
    texture.wrapS = THREE.RepeatWrapping;
    texture.wrapT = THREE.RepeatWrapping;
    texture.colorSpace = color ? THREE.SRGBColorSpace : THREE.NoColorSpace;
    return texture;
  });
}

export async function loadLibrary(quality) {
  const response = await fetch('/assets/catalog.json');
  if (!response.ok) throw new Error('CC0 asset catalog is missing.');
  const text = (await response.text()).replace(/^\uFEFF/, '');
  const catalog = JSON.parse(text);
  const gltfLoader = new GLTFLoader();
  const models = { tree: [], bush: [], rock: [], streetlight: [], hydrant: [], fence: [] };
  const maps = {};
  for (const asset of catalog) {
    if (asset.format === 'texture-mesh') {
      const bark = await loadTexture(`/${asset.maps[0]}`, true);
      const kind = asset.role === 'bush' ? 'bush' : (asset.name.startsWith('fir') ? 'fir' : 'pine');
      models[asset.role].push({ id: asset.name, ...makeFoliage(bark, HEIGHT[asset.role] || 8, kind) });
      continue;
    }
    if (asset.format === 'glTF') {
      const gltf = await gltfLoader.loadAsync(`/${asset.location}`);
      const preferred = asset.name === 'modular_chainlink_fence' || asset.name === 'fire_hydrant' ? asset.name : '';
      const extractedList = preferred
        ? extractPreferred(gltf, HEIGHT[asset.role] || 2, preferred)
        : extractVariants(gltf, HEIGHT[asset.role] || 2);
      for (const extracted of extractedList) {
        models[asset.role].push({ id: asset.name, ...extracted });
      }
    } else if (asset.maps) {
      const diffuse = asset.maps.find((item) => item.includes('_diff_')) || asset.location;
      const normal = asset.maps.find((item) => item.includes('_nor_'));
      maps[asset.role] = await loadTexture(`/${diffuse}`, true);
      if (normal && quality?.id !== 'low') maps[`${asset.role}:normal`] = await loadTexture(`/${normal}`, false);
    }
  }
  return { catalog, models, maps };
}
