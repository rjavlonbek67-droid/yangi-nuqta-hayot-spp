import { registerSW } from 'virtual:pwa-register';
import { startGame } from './game/game.js';

registerSW({ immediate: true });

const canvas = document.querySelector('#view');
const hud = document.querySelector('#hud');
startGame(canvas, hud).catch((error) => {
  const node = document.createElement('p');
  node.className = 'loading';
  node.textContent = error.message || 'Yuklashda xato';
  document.body.appendChild(node);
});
