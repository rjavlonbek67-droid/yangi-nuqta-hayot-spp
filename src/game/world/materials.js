import * as THREE from 'three';

function surface(maps, role, extras = {}) {
  return new THREE.MeshStandardMaterial({
    map: maps[role] || null,
    normalMap: maps[`${role}:normal`] || null,
    roughness: 0.88,
    metalness: 0,
    ...extras,
  });
}

export function createMaterials(maps) {
  return {
    grass: surface(maps, 'grass', { roughness: 0.95 }),
    ground: surface(maps, 'ground', { roughness: 1 }),
    asphalt: surface(maps, 'asphalt', { roughness: 0.94 }),
    concrete: surface(maps, 'concrete', { roughness: 0.9 }),
    concreteWall: surface(maps, 'concrete-wall', { roughness: 0.82 }),
    brick: surface(maps, 'brick', { roughness: 0.78 }),
    plaster: surface(maps, 'plaster', { roughness: 0.9 }),
    paint: surface(maps, 'paint', { color: 0xf2efe6, roughness: 0.84 }),
    roof: surface(maps, 'roof', { roughness: 0.8 }),
    sand: surface(maps, 'sand', { roughness: 0.95 }),
    dirt: surface(maps, 'dirt', { roughness: 1 }),
    wood: surface(maps, 'wood', { roughness: 0.7 }),
    glass: new THREE.MeshStandardMaterial({ color: 0xc5dde6, metalness: 0.78, roughness: 0.06 }),
    paintAlt: new THREE.MeshStandardMaterial({ color: 0xe7d7c3, roughness: 0.86 }),
    line: new THREE.MeshStandardMaterial({ color: 0xf4f4ee, roughness: 0.6 }),
    water: new THREE.MeshStandardMaterial({
      color: 0x2c7580,
      roughness: 0.12,
      metalness: 0.08,
      transparent: true,
      opacity: 0.9,
    }),
    leaf: new THREE.MeshStandardMaterial({ color: 0x2d7a3a, roughness: 0.9 }),
    trunk: new THREE.MeshStandardMaterial({ color: 0x6b4a32, roughness: 0.9 }),
    flower: [
      new THREE.MeshStandardMaterial({ color: 0xf2f2ea, roughness: 0.7 }),
      new THREE.MeshStandardMaterial({ color: 0xe7c1cf, roughness: 0.7 }),
      new THREE.MeshStandardMaterial({ color: 0xf0d56c, roughness: 0.7 }),
    ],
  };
}

const signs = new Map();

export function signMaterial(text) {
  if (!signs.has(text)) {
    const canvas = document.createElement('canvas');
    canvas.width = 256;
    canvas.height = 96;
    const context = canvas.getContext('2d');
    context.fillStyle = '#14352f';
    context.fillRect(0, 0, 256, 96);
    context.fillStyle = '#e6c878';
    context.font = '700 40px sans-serif';
    context.textAlign = 'center';
    context.textBaseline = 'middle';
    context.fillText(text, 128, 50);
    const texture = new THREE.CanvasTexture(canvas);
    texture.colorSpace = THREE.SRGBColorSpace;
    signs.set(text, new THREE.MeshStandardMaterial({ map: texture, roughness: 0.6 }));
  }
  return signs.get(text);
}
