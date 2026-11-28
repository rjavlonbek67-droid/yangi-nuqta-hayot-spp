const STORAGE_KEY = 'ynhs:camera';

export function loadCameraId() {
  try {
    return localStorage.getItem(STORAGE_KEY) || '';
  } catch {
    return '';
  }
}

export function saveCameraId(id) {
  try {
    localStorage.setItem(STORAGE_KEY, id);
  } catch {
    /* private mode can reject storage */
  }
}

export function createHud(root, presets) {
  root.innerHTML = `
    <div class="top">
      <div class="title">
        <span class="title-full">YANGI NUQTA HAYOT SPP</span>
        <span class="title-short">NUQTA</span>
        <span class="regions" id="regions"></span>
      </div>
      <div class="cam-bar" role="toolbar" aria-label="Kameralar"></div>
    </div>
    <p class="hint desktop-hint">WASD yurish · Shift yugurish · Space sakrash · 1-7 kamera · V almashtirish · sichqoncha qarash · o'ng tugma surish · g'ildirak yaqinlashtirish</p>
    <p class="hint touch-hint touch-only">Stik yurish · barmoq bilan qarash · ikki barmoq yaqinlashtirish va surish</p>
    <div class="stick touch-only" id="stick" aria-hidden="true"><div class="stick-knob"></div></div>
    <div class="actions">
      <button type="button" class="round touch-only" id="run">Yugurish</button>
      <button type="button" class="round touch-only" id="jump">Sakrash</button>
      <button type="button" class="round" id="cycle">Kamera</button>
      <button type="button" class="round" id="quality">Sifat</button>
    </div>
    <p class="loading" id="loading">Muhit yuklanmoqda...</p>
  `;

  const bar = root.querySelector('.cam-bar');
  const buttons = presets.map((preset, index) => {
    const button = document.createElement('button');
    button.type = 'button';
    button.className = 'cam';
    button.dataset.index = String(index);
    button.textContent = preset.hotkey ? `${preset.hotkey} ${preset.label}` : preset.label;
    button.setAttribute('aria-pressed', 'false');
    bar.appendChild(button);
    return button;
  });

  root.querySelectorAll('button').forEach((button) => {
    button.addEventListener('keydown', (event) => event.preventDefault());
  });

  const coarse = window.matchMedia('(pointer: coarse)').matches;
  document.body.classList.toggle('touch', coarse);

  return {
    stick: root.querySelector('#stick'),
    knob: root.querySelector('.stick-knob'),
    jump: root.querySelector('#jump'),
    run: root.querySelector('#run'),
    cycle: root.querySelector('#cycle'),
    quality: root.querySelector('#quality'),
    loading: root.querySelector('#loading'),
    regions: root.querySelector('#regions'),
    buttons,
    setActive(index) {
      buttons.forEach((button, buttonIndex) => {
        const on = buttonIndex === index;
        button.setAttribute('aria-pressed', on ? 'true' : 'false');
        if (on) {
          const left = button.offsetLeft - (bar.clientWidth - button.clientWidth) / 2;
          bar.scrollTo({ left: Math.max(0, left) });
        }
      });
    },
    setRunning(on) {
      root.querySelector('#run').setAttribute('aria-pressed', on ? 'true' : 'false');
    },
  };
}
