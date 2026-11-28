export const CHUNK = 64;
export const CITY = 2;
export const SPAWN = { x: 32, y: 0, z: 32 };

export function chunkCoord(value) {
  return Math.floor(value / CHUNK);
}

export function landUse(cx, cz) {
  if (Math.abs(cx) > CITY || Math.abs(cz) > CITY) return natureKind(cx, cz);
  if (cz === -2 && cx !== 0) return 'park';
  if (cz === 2 && cx > 0) return 'parking';
  if (cz === 2 && cx < 0) return 'park';
  if (cz === 0 && cx !== 0) return 'shops';
  if (cz === -1 && cx > 0) return 'towers';
  if (cz === -1 && cx < 0) return 'offices';
  if (cz === 1 && cx > 0) return 'houses';
  if (cz === 1 && cx < 0) return 'apartments';
  if (cx === 0 && cz === 0) return 'intersection';
  return 'street';
}

export function natureKind(cx, cz) {
  if (cz >= 3 && cz <= 4 && cx >= -1 && cx <= 2) return 'river';
  if (cx <= -3 && cx >= -4 && cz >= -1 && cz <= 1) return 'lake';
  if (cz <= -3 && cz >= -4 && Math.abs(cx) <= 3) return 'hills';
  if (Math.abs(cx) >= 3 && Math.abs(cz) >= 2) return 'forest';
  if (Math.abs(cx) === 3 || Math.abs(cz) === 3) return 'field';
  return 'wild';
}

export function roadRects(cx, cz) {
  const x0 = cx * CHUNK;
  const z0 = cz * CHUNK;
  const x1 = x0 + CHUNK;
  const z1 = z0 + CHUNK;
  const rects = [];
  if (Math.abs(cx) <= CITY && (cz === 0 || cz === 1 || cz === -1)) {
    const half = cz === 0 ? 7 : 4.5;
    const mid = z0 + CHUNK / 2;
    rects.push({ minX: x0, maxX: x1, minZ: mid - half, maxZ: mid + half, kind: cz === 0 ? 'avenue' : 'street' });
  }
  if (cx === 0 && Math.abs(cz) <= CITY) {
    const mid = x0 + CHUNK / 2;
    rects.push({ minX: mid - 7, maxX: mid + 7, minZ: z0, maxZ: z1, kind: 'boulevard' });
  }
  if (cx === 0 && Math.abs(cz) === CITY + 1) {
    rects.push({ minX: x0 + 25, maxX: x0 + 39, minZ: z0, maxZ: z1, kind: 'dirt' });
  }
  if (cz === 0 && Math.abs(cx) === CITY + 1) {
    rects.push({ minX: x0, maxX: x1, minZ: z0 + 25, maxZ: z0 + 39, kind: 'dirt' });
  }
  return rects;
}

function clip(rect, bounds) {
  return {
    ...rect,
    minX: Math.max(rect.minX, bounds.minX),
    maxX: Math.min(rect.maxX, bounds.maxX),
    minZ: Math.max(rect.minZ, bounds.minZ),
    maxZ: Math.min(rect.maxZ, bounds.maxZ),
  };
}

export function blockedRects(cx, cz) {
  const bounds = { minX: cx * CHUNK, maxX: (cx + 1) * CHUNK, minZ: cz * CHUNK, maxZ: (cz + 1) * CHUNK };
  return roadRects(cx, cz).map((road) => {
    const margin = road.kind === 'dirt' ? 1.4 : 2.8;
    return clip({
      minX: road.minX - margin,
      maxX: road.maxX + margin,
      minZ: road.minZ - margin,
      maxZ: road.maxZ + margin,
      kind: road.kind,
    }, bounds);
  }).filter((rect) => rect.maxX - rect.minX > 0.4 && rect.maxZ - rect.minZ > 0.4);
}

function overlaps(a, b) {
  return a.minX < b.maxX && a.maxX > b.minX && a.minZ < b.maxZ && a.maxZ > b.minZ;
}

function subtractRect(source, cut) {
  if (!overlaps(source, cut)) return [source];
  const parts = [];
  if (source.minX < cut.minX) parts.push({ ...source, maxX: Math.min(source.maxX, cut.minX) });
  if (source.maxX > cut.maxX) parts.push({ ...source, minX: Math.max(source.minX, cut.maxX) });
  const midMinX = Math.max(source.minX, cut.minX);
  const midMaxX = Math.min(source.maxX, cut.maxX);
  if (midMaxX - midMinX > 0.2) {
    if (source.minZ < cut.minZ) {
      parts.push({ minX: midMinX, maxX: midMaxX, minZ: source.minZ, maxZ: Math.min(source.maxZ, cut.minZ) });
    }
    if (source.maxZ > cut.maxZ) {
      parts.push({ minX: midMinX, maxX: midMaxX, minZ: Math.max(source.minZ, cut.maxZ), maxZ: source.maxZ });
    }
  }
  return parts.filter((part) => part.maxX - part.minX > 0.2 && part.maxZ - part.minZ > 0.2);
}

export function buildableRects(cx, cz) {
  let rects = [{
    minX: cx * CHUNK + 1.2,
    maxX: (cx + 1) * CHUNK - 1.2,
    minZ: cz * CHUNK + 1.2,
    maxZ: (cz + 1) * CHUNK - 1.2,
  }];
  for (const block of blockedRects(cx, cz)) {
    rects = rects.flatMap((rect) => subtractRect(rect, block));
  }
  return rects.filter((rect) => rect.maxX - rect.minX > 6 && rect.maxZ - rect.minZ > 6);
}

export function containsPoint(rect, x, z) {
  return x >= rect.minX && x <= rect.maxX && z >= rect.minZ && z <= rect.maxZ;
}

export function groundHeight(x, z) {
  const cx = chunkCoord(x);
  const cz = chunkCoord(z);
  const use = Math.abs(cx) > CITY || Math.abs(cz) > CITY ? natureKind(cx, cz) : null;
  if (use !== 'hills' && use !== 'forest') return 0;
  const nx = (x - cx * CHUNK) / CHUNK;
  const nz = (z - cz * CHUNK) / CHUNK;
  const edge = Math.min(nx, nz, 1 - nx, 1 - nz);
  const fade = Math.min(1, Math.max(0, edge) * 5);
  const hump = Math.sin(nx * Math.PI) * Math.sin(nz * Math.PI);
  const amount = use === 'hills' ? 6.5 : 1.1;
  return hump * fade * amount;
}

export function mulberry32(seed) {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let value = Math.imul(state ^ (state >>> 15), 1 | state);
    value = (value + Math.imul(value ^ (value >>> 7), 61 | value)) ^ value;
    return ((value ^ (value >>> 14)) >>> 0) / 4294967296;
  };
}

export function chunkSeed(cx, cz, salt) {
  return (Math.imul(cx + 40, 73856093) ^ Math.imul(cz + 40, 19349663) ^ salt) >>> 0;
}
