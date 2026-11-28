function overlaps(x, y, z, radius, height, box) {
  if (y >= box.maxY - 0.02 || y + height <= box.minY) return false;
  return x > box.minX - radius && x < box.maxX + radius && z > box.minZ - radius && z < box.maxZ + radius;
}

function landOnTop(x, y, z, ny, radius, boxes) {
  let landed = ny;
  let didLand = false;
  for (const box of boxes) {
    const inX = x > box.minX - radius && x < box.maxX + radius;
    const inZ = z > box.minZ - radius && z < box.maxZ + radius;
    if (!inX || !inZ) continue;
    if (y >= box.maxY - 0.12 && landed <= box.maxY && landed > box.minY) {
      landed = box.maxY;
      didLand = true;
    }
  }
  return { y: landed, didLand };
}

export function tryMove(x, y, z, dx, dy, dz, radius, height, boxes, groundY) {
  const floorAt = groundY || (() => 0);
  let nx = x + dx;
  let ny = y + dy;
  let nz = z + dz;
  if (boxes.some((box) => overlaps(nx, y, z, radius, height, box))) nx = x;
  if (boxes.some((box) => overlaps(nx, y, nz, radius, height, box))) nz = z;
  const landing = landOnTop(nx, y, nz, ny, radius, boxes);
  ny = landing.y;
  let grounded = landing.didLand;
  const floor = floorAt(nx, nz);
  if (ny < floor) {
    ny = floor;
    grounded = true;
  }
  if (boxes.some((box) => overlaps(nx, ny, nz, radius, height, box))) ny = y;
  return { x: nx, y: ny, z: nz, grounded: grounded || ny <= floor + 0.02 };
}

function slab(origin, dir, min, max, tmin, tmax) {
  if (Math.abs(dir) < 1e-8) {
    if (origin < min || origin > max) return null;
    return [tmin, tmax];
  }
  let t1 = (min - origin) / dir;
  let t2 = (max - origin) / dir;
  if (t1 > t2) {
    const swap = t1;
    t1 = t2;
    t2 = swap;
  }
  const nextMin = Math.max(tmin, t1);
  const nextMax = Math.min(tmax, t2);
  if (nextMin > nextMax) return null;
  return [nextMin, nextMax];
}

export function rayBox(ox, oy, oz, dx, dy, dz, box, margin = 0) {
  const xs = slab(ox, dx, box.minX - margin, box.maxX + margin, 0, Number.POSITIVE_INFINITY);
  if (!xs) return null;
  const ys = slab(oy, dy, box.minY - margin, box.maxY + margin, xs[0], xs[1]);
  if (!ys) return null;
  const zs = slab(oz, dz, box.minZ - margin, box.maxZ + margin, ys[0], ys[1]);
  if (!zs) return null;
  return zs[0];
}

export function firstHitT(ox, oy, oz, dx, dy, dz, maxT, boxes, margin = 0.2) {
  let best = null;
  for (const box of boxes) {
    const t = rayBox(ox, oy, oz, dx, dy, dz, box, margin);
    if (t !== null && t > 0.05 && t < maxT && (best === null || t < best)) best = t;
  }
  return best;
}
