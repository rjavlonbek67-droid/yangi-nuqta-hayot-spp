import assert from 'node:assert/strict';
import test from 'node:test';
import { firstHitT, tryMove } from '../src/game/collision.js';

const wall = { minX: -4, maxX: 4, minY: 0, maxY: 6, minZ: -10, maxZ: -8 };

test('a wall stops horizontal movement and the body slides', () => {
  const moved = tryMove(0, 0, -7.2, 0, 0, -2, 0.32, 1.76, [wall]);
  assert.ok(moved.z > -8 - 0.05);
  assert.equal(moved.x, 0);
  assert.equal(moved.grounded, true);
});

test('movement beside a wall is kept', () => {
  const moved = tryMove(0, 0, -7.2, 1.5, 0, 0, 0.32, 1.76, [wall]);
  assert.ok(moved.x > 1);
  assert.equal(moved.z, -7.2);
});

test('a short crate can be landed on', () => {
  const crate = { minX: -1, maxX: 1, minY: 0, maxY: 0.7, minZ: -1, maxZ: 1 };
  const moved = tryMove(0, 0.9, 0, 0, -0.4, 0, 0.32, 1.76, [crate]);
  assert.ok(Math.abs(moved.y - 0.7) < 0.001);
  assert.equal(moved.grounded, true);
});

test('the camera ray hits a building between the pivot and the lens', () => {
  const hit = firstHitT(0, 1.4, -6, 0, 0, -1, 8, [wall], 0);
  assert.ok(hit !== null && hit < 3);
});
