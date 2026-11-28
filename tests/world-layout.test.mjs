import assert from 'node:assert/strict';
import test from 'node:test';
import { CHUNK, SPAWN, blockedRects, buildableRects, containsPoint, groundHeight, roadRects } from '../src/game/world/layout.js';

test('avenue chunks share one continuous road', () => {
  const west = roadRects(0, 0).find((rect) => rect.kind === 'avenue');
  const east = roadRects(1, 0).find((rect) => rect.kind === 'avenue');
  assert.equal(west.maxX, east.minX);
  assert.equal(west.minZ, east.minZ);
  assert.equal(west.maxZ, east.maxZ);
});

test('the boulevard meets the avenue at the central intersection', () => {
  const roads = roadRects(0, 0);
  const avenue = roads.find((rect) => rect.kind === 'avenue');
  const boulevard = roads.find((rect) => rect.kind === 'boulevard');
  assert.ok(avenue && boulevard);
  assert.ok(avenue.minX < boulevard.maxX && boulevard.minX < avenue.maxX);
  assert.ok(avenue.minZ < boulevard.maxZ && boulevard.minZ < avenue.maxZ);
});

test('the spawn sidewalk is kept clear of building lots', () => {
  assert.ok(blockedRects(0, 0).some((rect) => containsPoint(rect, SPAWN.x, SPAWN.z)));
  assert.equal(buildableRects(0, 0).some((rect) => containsPoint(rect, SPAWN.x, SPAWN.z)), false);
});

test('hills rise inside the chunk and return to the ground at the edge', () => {
  const edge = groundHeight(CHUNK / 2, -3 * CHUNK + 0.2);
  const crown = groundHeight(CHUNK / 2, -3 * CHUNK + CHUNK / 2);
  assert.ok(edge < 0.4);
  assert.ok(crown > 4);
});
