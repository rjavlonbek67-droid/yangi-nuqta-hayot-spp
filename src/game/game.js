import * as THREE from 'three';
import { CameraManager } from './camera-manager.js';
import { createHud, loadCameraId, saveCameraId } from './hud.js';
import { InputController } from './input.js';
import { createPlayer } from './player.js';
import { CAMERA_PRESETS } from './presets.js';
import { createWorld } from './world.js';

export function startGame(canvas, hudRoot) {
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
  scene.fog = new THREE.Fog(0x9ec9ef, 28, 95);

  const camera = new THREE.PerspectiveCamera(58, window.innerWidth / window.innerHeight, 0.08, 240);
  const world = createWorld();
  scene.add(world.group);
  const player = createPlayer();
  scene.add(player.group);

  const cameras = new CameraManager(camera, CAMERA_PRESETS);
  const saved = loadCameraId();
  const savedIndex = cameras.presets.findIndex((preset) => preset.id === saved);
  if (savedIndex >= 0) cameras.setIndex(savedIndex);

  const hud = createHud(hudRoot, cameras.presets);
  hud.setActive(cameras.index);
  const input = new InputController(canvas);
  input.attachStick(hud.stick, hud.knob);

  hud.buttons.forEach((button) => {
    button.addEventListener('click', () => {
      cameras.setIndex(Number(button.dataset.index));
    });
  });
  hud.cycle.addEventListener('click', () => cameras.cycle(1));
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
    renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, 1.75));
    renderer.setSize(width, height, false);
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
    player.update(dt, wishX, wishZ, input.jump, input.running, world.colliders);
    cameras.update(dt, { player, input, colliders: world.colliders });
    world.sun.position.set(player.position.x + 28, 42, player.position.z + 18);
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
