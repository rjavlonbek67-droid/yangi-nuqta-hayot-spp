import { registerSW } from 'virtual:pwa-register';
import { startGame } from './game/game.js';

registerSW({ immediate: true });

const canvas = document.querySelector('#view');
const hud = document.querySelector('#hud');
startGame(canvas, hud);
