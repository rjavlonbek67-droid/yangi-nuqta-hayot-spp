import * as THREE from 'three';
import { CameraManager } from './camera-manager.js';
import { createHud, loadCameraId, saveCameraId } from './hud.js';
import { InputController } from './input.js';
import { createPlayer } from './player.js';
import { CAMERA_PRESETS } from './presets.js';
import { createWorld } from './world.js';
import { nextQuality } from './world/quality.js';

export async function startGame(canvas, hudRoot) {
  const renderer = new THREE.WebGLRenderer({ canvas, antialias: true, powerPreference: 'high-performance' });
  renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.75));
  renderer.setSize(window.innerWidth, window.innerHeight, false);
  renderer.outputColorSpace = THREE.SRGBColorSpace;
  renderer.toneMapping = THREE.ACESFilmicToneMapping;
  renderer.toneMappingExposure = 1.08;
  renderer.shadowMap.enabled = true;
  renderer.shadowMap.type = THREE.PCFSoftShadowMap;

  const scene = new THREE.Scene();
  scene.background = new THREE.Color(0x9ec9ef);

  const camera = new THREE.PerspectiveCamera(58, window.innerWidth / window.innerHeight, 0.08, 500);
  const hud = createHud(hudRoot, CAMERA_PRESETS);
  const world = await createWorld();
  scene.fog = new THREE.Fog(0x9ec9ef, world.fogNear, world.fogFar);
  camera.far = world.fogFar + 80;
  camera.updateProjectionMatrix();
  scene.add(world.group);
  hud.loading.hidden = true;
  hud.quality.textContent = world.qualityLabel;
  world.applyGraphics(renderer);
  const player = createPlayer();
  scene.add(player.group);
  window.__ynhs = { player, world, camera, renderer };

  const cameras = new CameraManager(camera, CAMERA_PRESETS);
  const saved = loadCameraId();
  const savedIndex = cameras.presets.findIndex((preset) => preset.id === saved);
  if (savedIndex >= 0) cameras.setIndex(savedIndex);

  hud.setActive(cameras.index);
  const input = new InputController(canvas);
  input.attachStick(hud.stick, hud.knob);

  hud.buttons.forEach((button) => {
    button.addEventListener('click', () => {
      cameras.setIndex(Number(button.dataset.index));
    });
  });
  hud.cycle.addEventListener('click', () => cameras.cycle(1));
  hud.quality.addEventListener('click', () => {
    const applied = world.setQuality(nextQuality(world.qualityId));
    hud.quality.textContent = applied.label;
    scene.fog.far = world.fogFar;
    camera.far = world.fogFar + 80;
    camera.updateProjectionMatrix();
    world.applyGraphics(renderer);
    world.update(player.position, camera, 0);
  });
  hud.jump.addEventListener('pointerdown', (event) => {
    event.preventDefault();
    event.stopPropagation();
    input.requestJump();
  });
  hud.run.addEventListener('click', () => {
    input.setRunLatched(!input.runLatched);
    hud.setRunning(input.runLatched);
  });

  cameras.onChange = (preset) => {
    hud.setActive(cameras.index);
    if (preset) saveCameraId(preset.id);
  };

  const onKey = (event) => {
    if (event.repeat) return;
    const index = cameras.indexByHotkey(event.key);
    if (index >= 0) {
      cameras.setIndex(index);
      return;
    }
    if (event.key === 'v' || event.key === 'V' || event.key === 'c' || event.key === 'C' || event.key === ']') {
      cameras.cycle(1);
    }
    if (event.key === '[') cameras.cycle(-1);
  };
  window.addEventListener('keydown', onKey);

  const clock = new THREE.Clock();
  let running = true;

  function resize() {
    const width = window.innerWidth;
    const height = window.innerHeight;
    renderer.setSize(width, height, false);
    world.applyGraphics(renderer);
    camera.aspect = width / Math.max(height, 1);
    camera.updateProjectionMatrix();
  }
  window.addEventListener('resize', resize);

  function frame() {
    if (!running) return;
    const dt = Math.min(clock.getDelta(), 0.05);
    const move = input.sampleMove();
    const yaw = cameras.planarYaw();
    const forwardX = -Math.sin(yaw);
    const forwardZ = -Math.cos(yaw);
    const rightX = Math.cos(yaw);
    const rightZ = -Math.sin(yaw);
    const wishX = move.x * rightX + move.y * forwardX;
    const wishZ = move.x * rightZ + move.y * forwardZ;
    player.update(dt, wishX, wishZ, input.jump, input.running, world.colliders, world.groundHeight);
    cameras.update(dt, { player, input, colliders: world.colliders });
    world.update(player.position, camera, dt);
    hud.regions.textContent = `${world.loadedCount()} hudud`;
    world.sun.position.set(player.position.x + 36, 54, player.position.z + 22);
    world.sun.target.position.set(player.position.x, 0, player.position.z);
    world.sun.target.updateMatrixWorld();
    input.consumeFrame();
    renderer.render(scene, camera);
    requestAnimationFrame(frame);
  }

  document.addEventListener('visibilitychange', () => {
    running = !document.hidden;
    if (running) {
      clock.getDelta();
      requestAnimationFrame(frame);
    }
  });

  resize();
  requestAnimationFrame(frame);
  return { cameras, player, input };
}
