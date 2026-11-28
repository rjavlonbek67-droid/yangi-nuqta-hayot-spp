export class InputController {
  constructor(canvas) {
    this.canvas = canvas;
    this.keys = new Set();
    this.moveX = 0;
    this.moveY = 0;
    this.lookX = 0;
    this.lookY = 0;
    this.zoom = 0;
    this.panX = 0;
    this.panY = 0;
    this.jump = false;
    this.runHeld = false;
    this.runLatched = false;
    this.pointerIsTouch = false;
    this.pointers = new Map();
    this.stickId = null;
    this.lastPinch = null;
    this._onKeyDown = (event) => this._keyDown(event);
    this._onKeyUp = (event) => this._keyUp(event);
    this._onPointerDown = (event) => this._pointerDown(event);
    this._onPointerMove = (event) => this._pointerMove(event);
    this._onPointerUp = (event) => this._pointerUp(event);
    this._onWheel = (event) => this._wheel(event);
    this._onContext = (event) => event.preventDefault();
    window.addEventListener('keydown', this._onKeyDown);
    window.addEventListener('keyup', this._onKeyUp);
    canvas.addEventListener('pointerdown', this._onPointerDown);
    canvas.addEventListener('pointermove', this._onPointerMove);
    window.addEventListener('pointerup', this._onPointerUp);
    window.addEventListener('pointercancel', this._onPointerUp);
    canvas.addEventListener('wheel', this._onWheel, { passive: false });
    canvas.addEventListener('contextmenu', this._onContext);
  }

  attachStick(element, knob) {
    this.stick = element;
    this.knob = knob;
    element.addEventListener('pointerdown', (event) => this._stickDown(event));
    element.addEventListener('pointermove', (event) => this._stickMove(event));
    element.addEventListener('pointerup', (event) => this._stickUp(event));
    element.addEventListener('pointercancel', (event) => this._stickUp(event));
  }

  setRunLatched(value) {
    this.runLatched = value;
  }

  requestJump() {
    this.jump = true;
  }

  get running() {
    return this.runHeld || this.runLatched;
  }

  sampleMove() {
    let x = 0;
    let y = 0;
    if (this.keys.has('KeyW') || this.keys.has('ArrowUp')) y += 1;
    if (this.keys.has('KeyS') || this.keys.has('ArrowDown')) y -= 1;
    if (this.keys.has('KeyD') || this.keys.has('ArrowRight')) x += 1;
    if (this.keys.has('KeyA') || this.keys.has('ArrowLeft')) x -= 1;
    x += this.moveX;
    y += this.moveY;
    const length = Math.hypot(x, y);
    if (length > 1) {
      x /= length;
      y /= length;
    }
    return { x, y };
  }

  consumeFrame() {
    this.lookX = 0;
    this.lookY = 0;
    this.zoom = 0;
    this.panX = 0;
    this.panY = 0;
    this.jump = false;
  }

  _keyDown(event) {
    if (event.repeat) return;
    if (event.code === 'Space') {
      event.preventDefault();
      this.jump = true;
    }
    if (event.code === 'ShiftLeft' || event.code === 'ShiftRight') this.runHeld = true;
    this.keys.add(event.code);
  }

  _keyUp(event) {
    this.keys.delete(event.code);
    if (event.code === 'ShiftLeft' || event.code === 'ShiftRight') {
      this.runHeld = this.keys.has('ShiftLeft') || this.keys.has('ShiftRight');
    }
  }

  _pointerDown(event) {
    if (event.pointerType === 'touch') this.pointerIsTouch = true;
    this.pointers.set(event.pointerId, {
      x: event.clientX,
      y: event.clientY,
      type: event.pointerType,
      button: event.button,
    });
    if (this.pointers.size >= 2) this.lastPinch = this._pinchMetrics();
    try {
      this.canvas.setPointerCapture(event.pointerId);
    } catch {
      /* capture can fail if the pointer already ended */
    }
  }

  _pointerMove(event) {
    const pointer = this.pointers.get(event.pointerId);
    if (!pointer) return;
    const dx = event.clientX - pointer.x;
    const dy = event.clientY - pointer.y;
    pointer.x = event.clientX;
    pointer.y = event.clientY;
    if (event.pointerType === 'touch') this.pointerIsTouch = true;
    if (this.pointers.size >= 2 && event.pointerType === 'touch') {
      this._applyPinch();
      return;
    }
    if (event.pointerType === 'mouse' && pointer.button === 2) {
      this.panX += dx;
      this.panY += dy;
      return;
    }
    if (pointer.button === 0 || event.pointerType === 'touch') {
      this.lookX += dx;
      this.lookY += dy;
    }
  }

  _pointerUp(event) {
    this.pointers.delete(event.pointerId);
    if (this.pointers.size < 2) this.lastPinch = null;
  }

  _wheel(event) {
    event.preventDefault();
    this.zoom -= Math.sign(event.deltaY) * 45;
  }

  _pinchMetrics() {
    const points = [...this.pointers.values()];
    if (points.length < 2) return null;
    const dx = points[0].x - points[1].x;
    const dy = points[0].y - points[1].y;
    return {
      dist: Math.hypot(dx, dy),
      midX: (points[0].x + points[1].x) / 2,
      midY: (points[0].y + points[1].y) / 2,
    };
  }

  _applyPinch() {
    const metrics = this._pinchMetrics();
    if (!metrics || !this.lastPinch) {
      this.lastPinch = metrics;
      return;
    }
    this.zoom += metrics.dist - this.lastPinch.dist;
    this.panX += metrics.midX - this.lastPinch.midX;
    this.panY += metrics.midY - this.lastPinch.midY;
    this.lastPinch = metrics;
  }

  _stickDown(event) {
    event.preventDefault();
    event.stopPropagation();
    this.pointerIsTouch = true;
    this.stickId = event.pointerId;
    this.stick.setPointerCapture(event.pointerId);
    this._stickMove(event);
  }

  _stickMove(event) {
    if (event.pointerId !== this.stickId) return;
    const rect = this.stick.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    const dx = event.clientX - cx;
    const dy = event.clientY - cy;
    const max = rect.width * 0.36;
    const length = Math.hypot(dx, dy) || 1;
    const clamped = Math.min(length, max);
    const nx = (dx / length) * clamped;
    const ny = (dy / length) * clamped;
    this.knob.style.transform = `translate(${nx}px, ${ny}px)`;
    let mx = nx / max;
    let my = -ny / max;
    if (Math.hypot(mx, my) < 0.18) {
      mx = 0;
      my = 0;
    }
    this.moveX = mx;
    this.moveY = my;
  }

  _stickUp(event) {
    if (event.pointerId !== this.stickId) return;
    this.stickId = null;
    this.moveX = 0;
    this.moveY = 0;
    this.knob.style.transform = 'translate(0px, 0px)';
  }
}
