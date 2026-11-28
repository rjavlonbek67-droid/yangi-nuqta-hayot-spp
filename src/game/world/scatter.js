import { containsPoint } from './layout.js';

export function scatterPoints(rng, rect, count, exclusions, minGap) {
  const points = [];
  let guard = 0;
  const width = rect.maxX - rect.minX;
  const depth = rect.maxZ - rect.minZ;
  if (width < 1 || depth < 1 || count <= 0) return points;
  while (points.length < count && guard < count * 40) {
    guard += 1;
    const x = rect.minX + rng() * width;
    const z = rect.minZ + rng() * depth;
    if (exclusions.some((block) => containsPoint(block, x, z))) continue;
    if (points.some((point) => (point.x - x) ** 2 + (point.z - z) ** 2 < minGap * minGap)) continue;
    points.push({
      x,
      z,
      rot: rng() * Math.PI * 2,
      scale: 0.78 + rng() * 0.55,
    });
  }
  return points;
}
