import * as THREE from 'three';
import { firstHitT } from './collision.js';
import { CAMERA_PRESETS } from './presets.js';

const LOOK_LIMIT = 1.05;

function clamp(value, min, max) {
  return Math.min(max, Math.max(min, value));
}

export class CameraManager {
  constructor(camera, presets = CAMERA_PRESETS) {
    this.camera = camera;
    this.presets = presets.map((preset) => ({ ...preset }));
    this.index = 0;
    this.yaw = 0;
    this.pitch = -0.28;
    this.distances = new Map();
    this.pan = new THREE.Vector3();
    this.desiredPosition = new THREE.Vector3();
    this.desiredTarget = new THREE.Vector3();
    this.lookTarget = new THREE.Vector3();
    this._forward = new THREE.Vector3();
    this._right = new THREE.Vector3();
    this._pivot = new THREE.Vector3();
    this._side = new THREE.Vector3();
    this.onChange = null;
    const first = this.current();
    if (first) this.camera.fov = first.fov ?? 58;
  }

  current() {
    return this.presets[this.index] ?? null;
  }

  add(preset) {
    this.presets.push({ ...preset });
    return this.presets.length - 1;
  }

  indexByHotkey(key) {
    return this.presets.findIndex((preset) => preset.hotkey === key);
  }

  setIndex(index) {
    if (this.presets.length === 0) return;
    const next = ((index % this.presets.length) + this.presets.length) % this.presets.length;
    if (next === this.index) return;
    this.index = next;
    this.pan.set(0, 0, 0);
    const preset = this.current();
    if (preset?.pitch !== undefined) this.pitch = preset.pitch;
    if (this.onChange) this.onChange(preset, this.index);
  }

  cycle(step) {
    this.setIndex(this.index + step);
  }

  distanceOf(preset) {
    if (!this.distances.has(preset.id)) this.distances.set(preset.id, preset.distance ?? 5);
    return this.distances.get(preset.id);
  }

  planarYaw() {
    return this.yaw;
  }

  update(dt, ctx) {
    const preset = this.current();
    if (!preset) return;
    this._applyLookAndZoom(preset, ctx.input);
    this._applyPan(ctx.input);
    if (preset.mode === 'first') this._updateFirst(preset, ctx);
    else if (preset.mode === 'top') this._updateTop(preset, ctx);
    else if (preset.mode === 'fixed') this._updateFixed(preset, ctx);
    else this._updateOrbit(preset, ctx);

    const damping = preset.damping ?? 10;
    const blend = 1 - Math.exp(-damping * dt);
    this.camera.position.lerp(this.desiredPosition, blend);
    this.lookTarget.lerp(this.desiredTarget, blend);
    this.camera.lookAt(this.lookTarget);
    const fov = preset.fov ?? 58;
    if (Math.abs(this.camera.fov - fov) > 0.05) {
      this.camera.fov += (fov - this.camera.fov) * blend;
      this.camera.updateProjectionMatrix();
    }
    ctx.player.group.visible = !preset.hidePlayer;
  }

  _applyLookAndZoom(preset, input) {
    const touch = input.pointerIsTouch;
    const sensitivity = touch ? 0.0048 : 0.0032;
    if (preset.mode !== 'fixed') {
      this.yaw -= input.lookX * sensitivity;
      const pitchScale = preset.mode === 'top' ? 0.15 : 1;
      this.pitch = clamp(this.pitch - input.lookY * sensitivity * pitchScale, -LOOK_LIMIT, LOOK_LIMIT);
    }
    if (preset.minDistance !== undefined) {
      const current = this.distanceOf(preset);
      const next = clamp(current - input.zoom * 0.012, preset.minDistance, preset.maxDistance);
      this.distances.set(preset.id, next);
    }
  }

  _applyPan(input) {
    this._right.set(Math.cos(this.yaw), 0, -Math.sin(this.yaw));
    this._forward.set(-Math.sin(this.yaw), 0, -Math.cos(this.yaw));
    this.pan.addScaledVector(this._right, input.panX * 0.012);
    this.pan.addScaledVector(this._forward, -input.panY * 0.012);
    if (this.pan.lengthSq() > 36) this.pan.setLength(6);
  }

  _pivotAt(player, height) {
    this._pivot.copy(player.position);
    this._pivot.y += height;
    this._pivot.add(this.pan);
    return this._pivot;
  }

  _forwardFromAngles() {
    const cp = Math.cos(this.pitch);
    this._forward.set(-Math.sin(this.yaw) * cp, Math.sin(this.pitch), -Math.cos(this.yaw) * cp);
    return this._forward;
  }

  _updateOrbit(preset, ctx) {
    const pivot = this._pivotAt(ctx.player, preset.height ?? 1.35);
    const forward = this._forwardFromAngles();
    const distance = this.distanceOf(preset);
    this._right.set(Math.cos(this.yaw), 0, -Math.sin(this.yaw));
    this.desiredPosition.copy(pivot).addScaledVector(forward, -distance);
    this.desiredPosition.addScaledVector(this._right, preset.shoulder ?? 0);
    if (preset.collide) this._collide(pivot, ctx.colliders);
    this.desiredTarget.copy(pivot);
  }

  _updateFirst(preset, ctx) {
    const eye = preset.height ?? ctx.player.eye;
    const pivot = this._pivotAt(ctx.player, eye);
    this.pan.set(0, 0, 0);
    pivot.copy(ctx.player.position);
    pivot.y += eye;
    const forward = this._forwardFromAngles();
    this.desiredPosition.copy(pivot);
    this.desiredTarget.copy(pivot).add(forward);
  }

  _updateTop(preset, ctx) {
    const pivot = this._pivotAt(ctx.player, 0.2);
    const distance = this.distanceOf(preset);
    const cp = Math.cos(-1.05);
    this.desiredPosition.set(
      pivot.x + Math.sin(this.yaw) * cp * distance,
      pivot.y + distance * 0.92,
      pivot.z + Math.cos(this.yaw) * cp * distance,
    );
    this.desiredTarget.copy(pivot);
  }

  _updateFixed(preset, ctx) {
    const place = preset.position ?? [0, 6, 12];
    this.desiredPosition.set(place[0], place[1], place[2]);
    if (preset.lookAtPlayer) {
      this.desiredTarget.copy(ctx.player.position);
      this.desiredTarget.y += 1.1;
    } else if (preset.target) {
      this.desiredTarget.set(preset.target[0], preset.target[1], preset.target[2]);
    }
    this.desiredTarget.add(this.pan);
  }

  _collide(pivot, boxes) {
    const dx = this.desiredPosition.x - pivot.x;
    const dy = this.desiredPosition.y - pivot.y;
    const dz = this.desiredPosition.z - pivot.z;
    const len = Math.hypot(dx, dy, dz);
    if (len < 0.2) return;
    const hit = firstHitT(pivot.x, pivot.y, pivot.z, dx / len, dy / len, dz / len, len, boxes, 0.25);
    if (hit === null) return;
    const keep = Math.max(0.55, hit - 0.35);
    this.desiredPosition.set(
      pivot.x + (dx / len) * keep,
      pivot.y + (dy / len) * keep,
      pivot.z + (dz / len) * keep,
    );
  }
}
