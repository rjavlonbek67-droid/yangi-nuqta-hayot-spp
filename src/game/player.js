import * as THREE from 'three';
import { tryMove } from './collision.js';
import { SPAWN } from './world/layout.js';

const WALK_SPEED = 4.4;
const RUN_SPEED = 8;
const ACCEL = 22;
const GROUND_DECEL = 28;
const AIR_ACCEL = 10;
const GRAVITY = 24;
const JUMP_SPEED = 7.6;

function addPart(group, geometry, material, x, y, z) {
  const mesh = new THREE.Mesh(geometry, material);
  mesh.position.set(x, y, z);
  mesh.castShadow = true;
  mesh.receiveShadow = true;
  group.add(mesh);
  return mesh;
}

export function createPlayer() {
  const group = new THREE.Group();
  const avatar = new THREE.Group();
  group.add(avatar);

  const skin = new THREE.MeshStandardMaterial({ color: 0xe0b090, roughness: 0.7 });
  const shirt = new THREE.MeshStandardMaterial({ color: 0xf3efe4, roughness: 0.8 });
  const collar = new THREE.MeshStandardMaterial({ color: 0x1f7a68, roughness: 0.6 });
  const pants = new THREE.MeshStandardMaterial({ color: 0x243038, roughness: 0.85 });
  const hair = new THREE.MeshStandardMaterial({ color: 0x2a211c, roughness: 0.9 });
  const shoes = new THREE.MeshStandardMaterial({ color: 0x1b1b1b, roughness: 0.5 });

  addPart(avatar, new THREE.CapsuleGeometry(0.11, 0.46, 4, 8), pants, -0.12, 0.48, 0);
  addPart(avatar, new THREE.CapsuleGeometry(0.11, 0.46, 4, 8), pants, 0.12, 0.48, 0);
  addPart(avatar, new THREE.BoxGeometry(0.16, 0.08, 0.26), shoes, -0.12, 0.08, 0.04);
  addPart(avatar, new THREE.BoxGeometry(0.16, 0.08, 0.26), shoes, 0.12, 0.08, 0.04);
  addPart(avatar, new THREE.CapsuleGeometry(0.22, 0.46, 4, 10), shirt, 0, 1.12, 0);
  addPart(avatar, new THREE.BoxGeometry(0.36, 0.08, 0.2), collar, 0, 1.38, 0.02);
  addPart(avatar, new THREE.CapsuleGeometry(0.08, 0.36, 3, 6), shirt, -0.32, 1.12, 0);
  addPart(avatar, new THREE.CapsuleGeometry(0.08, 0.36, 3, 6), shirt, 0.32, 1.12, 0);
  addPart(avatar, new THREE.SphereGeometry(0.16, 16, 12), skin, 0, 1.62, 0);
  addPart(avatar, new THREE.SphereGeometry(0.17, 16, 10, 0, Math.PI * 2, 0, Math.PI * 0.55), hair, 0, 1.68, -0.01);

  group.position.set(SPAWN.x, SPAWN.y, SPAWN.z);
  group.rotation.y = Math.PI;

  const velocity = new THREE.Vector3();
  const player = {
    group,
    avatar,
    position: group.position,
    velocity,
    radius: 0.32,
    height: 1.76,
    eye: 1.58,
    grounded: true,
    heading: Math.PI,
    bob: 0,
    update(dt, wishX, wishZ, jump, running, boxes, groundY) {
      const targetSpeed = running ? RUN_SPEED : WALK_SPEED;
      const wishLength = Math.hypot(wishX, wishZ);
      const accel = player.grounded ? (wishLength > 0.05 ? ACCEL : GROUND_DECEL) : AIR_ACCEL;
      const wishVelX = wishLength > 0.05 ? (wishX / wishLength) * targetSpeed : 0;
      const wishVelZ = wishLength > 0.05 ? (wishZ / wishLength) * targetSpeed : 0;
      const blend = 1 - Math.exp(-accel * dt);
      velocity.x += (wishVelX - velocity.x) * blend;
      velocity.z += (wishVelZ - velocity.z) * blend;
      if (player.grounded && jump) {
        velocity.y = JUMP_SPEED;
        player.grounded = false;
      }
      velocity.y -= GRAVITY * dt;
      if (velocity.y < -42) velocity.y = -42;

      const fromX = group.position.x;
      const fromZ = group.position.z;
      const moved = tryMove(
        fromX,
        group.position.y,
        fromZ,
        velocity.x * dt,
        velocity.y * dt,
        velocity.z * dt,
        player.radius,
        player.height,
        boxes,
        groundY,
      );
      if (Math.abs(moved.x - fromX) < Math.abs(velocity.x * dt) * 0.45) velocity.x = 0;
      if (Math.abs(moved.z - fromZ) < Math.abs(velocity.z * dt) * 0.45) velocity.z = 0;
      group.position.set(moved.x, moved.y, moved.z);
      if (moved.grounded && velocity.y <= 0) {
        player.grounded = true;
        velocity.y = 0;
      } else {
        player.grounded = false;
      }

      if (wishLength > 0.2) {
        const target = Math.atan2(wishX, wishZ);
        let delta = target - player.heading;
        while (delta > Math.PI) delta -= Math.PI * 2;
        while (delta < -Math.PI) delta += Math.PI * 2;
        player.heading += delta * (1 - Math.exp(-10 * dt));
        group.rotation.y = player.heading;
      }

      const speed = Math.hypot(velocity.x, velocity.z);
      if (player.grounded && speed > 0.45) player.bob += dt * (running ? 12 : 8);
      const bob = player.grounded ? Math.sin(player.bob) * 0.035 * Math.min(speed / WALK_SPEED, 1.4) : 0;
      avatar.position.y = bob;
      return speed;
    },
  };
  return player;
}
