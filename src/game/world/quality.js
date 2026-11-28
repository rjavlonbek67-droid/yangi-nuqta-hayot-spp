const PRESETS = {
  low: {
    id: 'low',
    label: 'Past',
    radius: 1,
    grass: 28,
    flowers: 8,
    trees: 5,
    realTrees: 2,
    windows: false,
    shadows: false,
    shadowSize: 512,
    pixelRatio: 1,
    fog: 78,
    detailDistance: 46,
    segments: 8,
  },
  medium: {
    id: 'medium',
    label: "O'rta",
    radius: 1,
    grass: 70,
    flowers: 16,
    trees: 8,
    realTrees: 5,
    windows: true,
    shadows: true,
    shadowSize: 1024,
    pixelRatio: 1.25,
    fog: 115,
    detailDistance: 70,
    segments: 16,
  },
  high: {
    id: 'high',
    label: 'Yuqori',
    radius: 1,
    grass: 110,
    flowers: 24,
    trees: 11,
    realTrees: 11,
    windows: true,
    shadows: true,
    shadowSize: 2048,
    pixelRatio: 1.6,
    fog: 150,
    detailDistance: 95,
    segments: 24,
  },
};

const ORDER = ['low', 'medium', 'high'];

export function detectQuality() {
  const coarse = window.matchMedia('(pointer: coarse)').matches;
  const cores = navigator.hardwareConcurrency || 8;
  if (coarse && cores <= 6) return 'low';
  if (coarse) return 'medium';
  return 'high';
}

export function qualityById(id) {
  return PRESETS[id] || PRESETS.medium;
}

export function nextQuality(id) {
  const index = ORDER.indexOf(id);
  return ORDER[(index + 1) % ORDER.length];
}

export function loadQualityId() {
  try {
    return localStorage.getItem('ynhs:quality') || detectQuality();
  } catch {
    return detectQuality();
  }
}

export function saveQualityId(id) {
  try {
    localStorage.setItem('ynhs:quality', id);
  } catch {
    /* storage can be blocked */
  }
}
