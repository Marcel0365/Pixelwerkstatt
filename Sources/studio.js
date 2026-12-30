'use strict';
const $ = (id) => document.getElementById(id),
  native = window.webkit?.messageHandlers?.werkstatt;
const call = (action, extra = {}) => native.postMessage({ action, ...extra });
const samples = [
  [
    'Eine Katzenhexe mit schwarzem Fell, lila Robe, blauem Umhang und goldenem Zauberstab',
    'A cat witch with black fur, a purple robe, a blue cape and a golden wand',
  ],
  ['Ein silberner Roboter mit rotem Schal und Schwert', 'A silver robot with a red scarf and a sword'],
  [
    'Eine Waldelfe mit langen roten Haaren, grüner Tunika, gelbem Rucksack und Bogen',
    'A wood elf with long red hair, a green tunic, a yellow backpack and a bow',
  ],
];
const language = $('language');
const requested = new URLSearchParams(location.search).get('lang');
language.value = ['de', 'en'].includes(requested)
  ? requested
  : navigator.language.startsWith('de')
    ? 'de'
    : 'en';
const t = (de, en) => (language.value === 'de' ? de : en);
const labels = ['S', 'SW', 'W', 'NW', 'N', 'NO', 'O', 'SO'];
const englishLabels = ['S', 'SW', 'W', 'NW', 'N', 'NE', 'E', 'SE'];
const englishDirs = [
  'South',
  'Southwest',
  'West',
  'Northwest',
  'North',
  'Northeast',
  'East',
  'Southeast',
];
const shortDirection = (i) => t(labels[i], englishLabels[i]);
const directionName = (i) => t(dirs[i], englishDirs[i]);
const prompts = [
  'Ein oranger Fuchs mit türkisfarbenem Schal und dunkelblauer Jacke',
  'An orange fox with a teal scarf and a navy jacket',
];
const texts = [];
for (const attr of ['textContent', 'aria-label', 'placeholder']) {
  const key = attr === 'textContent' ? 'data-en' : 'data-en-' + attr;
  for (const element of document.querySelectorAll('[' + key + ']')) {
    const de = attr === 'textContent' ? element.textContent : element.getAttribute(attr);
    const en = element.getAttribute(key);
    texts.push(() => {
      if (attr === 'textContent') element.textContent = t(de, en);
      else element.setAttribute(attr, t(de, en));
    });
  }
}
function translate() {
  document.documentElement.lang = language.value;
  for (const apply of texts) apply();
  directions.forEach((b, i) => {
    b.lastChild.textContent = shortDirection(i);
    b.title = directionName(i);
  });
  $('center').title = t('Laufen oder stehen', 'Run or idle');
  if (!native)
    $('historyNote').textContent = t(
      'Deine Änderungen gelten nur für diesen Tab. Speichere sie als PNG.',
      'Edits stay in this tab. Export a PNG to keep them.',
    );
  if (!ready) {
    $('model').textContent = t('KI inaktiv', 'AI offline');
    $('model').className = 'off';
    $('feedback').textContent = native
      ? t(
          'Aktiviere Apple Intelligence in den Systemeinstellungen und öffne die App erneut.',
          'Turn on Apple Intelligence in System Settings and reopen the app.',
        )
      : t('Öffne die Mac-App für die lokale KI.', 'Open the Mac app to use on-device AI.');
  }
  if (prompts.includes($('prompt').value)) $('prompt').value = t(...prompts);
}
language.onchange = () => {
  translate();
  colorsUI();
  update();
};

const reduced = matchMedia('(prefers-reduced-motion: reduce)');
let gallery = [],
  active,
  frames,
  pal,
  mode = 0,
  dir = 7,
  f = 0,
  playing = !reduced.matches,
  editing = false,
  clock,
  ink = 'A',
  erase = false,
  stroke = null;
let historyStack = [],
  ready = false,
  serial = Promise.resolve();
function landscape() {
  const c = $('scene').getContext('2d');
  const rect = (x, y, w, h, s) => {
    c.fillStyle = s;
    c.fillRect(x, y, w, h);
  };
  let seed = 7;
  const random = (n) => {
    seed = (seed * 16807) % 2147483647;
    return seed % n;
  };
  rect(0, 0, 160, 96, '#b1dfdf');
  rect(0, 19, 160, 28, '#cbeae0');
  for (const [x, y] of [
    [8, 17],
    [120, 9],
    [95, 21],
    [28, 8],
  ]) {
    rect(x, y, 25, 3, '#fff9e1');
    rect(x + 5, y - 3, 15, 4, '#fff9e1');
    rect(x + 9, y - 5, 7, 3, '#fff9e1');
  }
  for (const [x, y, w, h] of [
    [34, 19, 50, 30],
    [124, 12, 54, 39],
    [88, 25, 40, 30],
    [0, 29, 50, 23],
  ]) {
    for (let j = 0; j < h; j += 2) {
      let a = Math.floor((w * j) / h);
      rect(x - a, y + j, 2 * a + 3, 3, '#84babc');
      rect(x - a, y + j, Math.floor(a * 1.1), 3, '#a0cdc5');
      if (j < 7) rect(x - a, y + j, a * 2 + 2, 2, '#f2f7e3');
    }
  }
  function tree(x, y, h, a, b) {
    rect(x - 1, y - h, 3, h, '#6b6653');
    for (let k = 0; k < 3; k++) {
      for (let j = 0; j < h * 0.42; j += 2) {
        let w = Math.floor((j + 2) * 0.58 + k);
        rect(x - w, y - h + j + Math.round((k * h) / 5), w * 2 + 1, 3, b);
        rect(x - w, y - h + j + Math.round((k * h) / 5), w + 1, 2, a);
      }
    }
  }
  for (let i = 0; i < 32; i++) tree(i * 6, 56, 12 + random(17), '#72b09a', '#65a393');
  rect(0, 48, 160, 48, '#a4ca86');
  rect(0, 54, 160, 42, '#b7d98d');
  for (let j = 0; j < 42; j++) {
    let w = 14 + Math.floor(j * 0.74),
      x = 80 + Math.round(Math.sin(j / 11) * 12);
    rect(x - w, 54 + j, w * 2, 1, '#edda9f');
    if (j % 2 === 0) rect(x - w - random(5), 54 + j, w, 1, '#edda9f');
  }
  for (let i = 0; i < 220; i++) {
    const x = random(160),
      y = 56 + random(40);
    rect(
      x,
      y,
      1 + random(3),
      1,
      c.getImageData(x, y, 1, 1).data[0] > 200 ? '#dfc58d' : i % 2 ? '#8cbe7a' : '#d0e29a',
    );
  }
  for (const [x, y, h] of [
    [11, 61, 46],
    [27, 59, 30],
    [4, 72, 44],
    [139, 57, 31],
    [152, 66, 49],
    [129, 59, 25],
  ])
    tree(x, y, h, '#448e77', '#306a65');
  for (let i = 0; i < 33; i++) {
    const x = (i % 2 ? 0 : 125) + random(35),
      y = 70 + random(26);
    rect(x, y, 2, 4, '#649c68');
    rect(x + 2, y - 1, 1, 3, '#649c68');
    if (i % 3 === 1) {
      rect(x - 1, y - 2, 4, 2, '#fff7cd');
      rect(x, y - 3, 2, 4, '#fff7cd');
      rect(x, y - 2, 2, 2, '#ed9d40');
    }
  }
}
function draw(canvas, rows, p = pal, x = 0, y = 0) {
  const c = canvas.getContext('2d');
  c.clearRect(x, y, 32, 32);
  rows.forEach((line, j) => {
    for (let i = 0; i < 32; i++) {
      let k = line[i];
      if (k !== '.') {
        c.fillStyle = p[k];
        c.fillRect(x + i, y + j, 1, 1);
      }
    }
  });
}
function tile(label, onClick, parent) {
  const b = document.createElement('button'),
    c = document.createElement('canvas');
  c.width = c.height = 32;
  b.append(c, label);
  b.onclick = onClick;
  $(parent).append(b);
  return b;
}
const directions = [],
  cells = [];
for (const i of [3, 4, 5, 2, -1, 6, 1, 0, 7]) {
  if (i === -1) {
    const b = document.createElement('button');
    b.id = 'center';
    b.textContent = '◎';
    b.title = 'Laufen oder stehen';
    b.onclick = () => setMode(1 - mode);
    $('compass').append(b);
    continue;
  }
  directions[i] = tile(labels[i], () => changeDir(i), 'compass');
  directions[i].title = dirs[i];
}
for (let i = 0; i < 8; i++)
  cells.push(
    tile(
      String(i + 1),
      () => {
        f = i;
        playing = false;
        play();
      },
      'frames',
    ),
  );
const pressed = (b, v) => b.setAttribute('aria-pressed', String(v));
function tick() {
  draw($('view'), frames[mode][dir][f]);
  $('frame').textContent = t('Bild ', 'Frame ') + (f + 1) + ' / 8';
  cells.forEach((b, i) => pressed(b, i === f));
}
function play() {
  clearInterval(clock);
  tick();
  $('play').textContent = playing ? 'Ⅱ  Pause' : t('▶  Abspielen', '▶  Play');
  const fps = active.speed[mode];
  $('rate').textContent = fps + ' FPS';
  $('fps').value = fps;
  if (playing && !document.hidden)
    clock = setInterval(() => {
      f = (f + 1) % 8;
      tick();
    }, 1000 / fps);
}
function update() {
  $('dir').textContent = directionName(dir);
  directions.forEach((b, i) => {
    draw(b.firstChild, frames[mode][i][0]);
    pressed(b, i === dir);
  });
  cells.forEach((b, i) => draw(b.firstChild, frames[mode][dir][i]));
  for (const [id, v] of [
    ['edit', editing],
    ['walk', !mode],
    ['idle', mode],
    ['pen', !erase],
    ['rubber', erase],
  ])
    pressed($(id), v);
  $('stage').classList.toggle('edit', editing);
  $('tools').hidden = !editing;
  $('info').hidden = editing;
  $('undo').disabled = !historyStack.length;
  play();
}
function setMode(i) {
  mode = i;
  f = 0;
  update();
}
function changeDir(i) {
  dir = i;
  update();
}
function colorsUI() {
  $('palette').replaceChildren();
  for (const [k, v] of Object.entries(pal)) {
    const b = document.createElement('button');
    b.style.background = v;
    b.title = v;
    b.setAttribute('aria-label', t('Farbe ', 'Color ') + v);
    if (k === ink) b.className = 'selected';
    b.onclick = () => {
      ink = k;
      erase = false;
      colorsUI();
      pressed($('pen'), true);
      pressed($('rubber'), false);
    };
    $('palette').append(b);
  }
  $('color').value = pal[ink];
  $('hex').textContent = pal[ink].toUpperCase();
}
function make(d, prompt) {
  return { d, prompt, pal: palette(d), changes: {}, speed: [10, 5] };
}
function thumbnails() {
  $('history').replaceChildren();
  $('count').textContent = gallery.length + ' / 12';
  for (const a of gallery) {
    const b = tile(a.d.name, () => load(a), 'history');
    b.title = prompts.includes(a.prompt) ? t(...prompts) : a.prompt;
    pressed(b, a === active);
    draw(b.firstChild, a.changes['1-0-0'] || pose(a.d, 0, 0, true), a.pal);
  }
}
function load(a) {
  active = a;
  frames = build(a.d);
  pal = a.pal;
  for (const [key, rows] of Object.entries(a.changes)) {
    const [m, i, j] = key.split('-');
    frames[m][i][j] = rows.slice();
  }
  $('name').textContent = a.d.name;
  $('prompt').value = prompts.includes(a.prompt) ? t(...prompts) : a.prompt;
  ink = 'A';
  historyStack = [];
  editing = false;
  f = 0;
  thumbnails();
  colorsUI();
  update();
}
function persist() {
  const data = JSON.stringify(gallery);
  if (native)
    serial = serial
      .then(() => call('store', { data }))
      .catch(() => {
        $('feedback').textContent = t(
          'Verlauf konnte nicht gespeichert werden.',
          'Could not save history.',
        );
      });
}
function remember() {
  historyStack.push(JSON.stringify({ changes: active.changes, pal, dir, f, mode }));
  if (historyStack.length > 45) historyStack.shift();
  $('undo').disabled = false;
}
function current() {
  return [mode, dir, f].join('-');
}
function change() {
  const rows = frames[mode][dir][f];
  active.changes[current()] = rows.slice();
  draw(cells[f].firstChild, rows);
  tick();
}
$('undo').onclick = () => {
  if (!historyStack.length) return;
  const a = JSON.parse(historyStack.pop());
  active.pal = pal = a.pal;
  active.changes = a.changes;
  mode = a.mode;
  dir = a.dir;
  f = a.f;
  frames = build(active.d);
  for (const [key, rows] of Object.entries(a.changes)) {
    const [m, i, j] = key.split('-');
    frames[m][i][j] = rows.slice();
  }
  colorsUI();
  thumbnails();
  update();
  persist();
};
$('color').oninput = (e) => {
  remember();
  pal[ink] = e.target.value;
  colorsUI();
  thumbnails();
  update();
  persist();
};
$('play').onclick = () => {
  editing = false;
  playing = !playing;
  update();
};
$('fps').oninput = (e) => {
  active.speed[mode] = Number(e.target.value);
  play();
};
$('fps').onchange = persist;
$('walk').onclick = () => setMode(0);
$('idle').onclick = () => setMode(1);
$('edit').onclick = () => {
  editing = !editing;
  playing = false;
  update();
};
$('pen').onclick = () => {
  erase = false;
  update();
};
$('rubber').onclick = () => {
  erase = true;
  update();
};
$('reset').onclick = () => {
  remember();
  delete active.changes[current()];
  frames[mode][dir][f] = pose(active.d, dir, f, !!mode);
  thumbnails();
  update();
  persist();
};
function paint(e) {
  if (!stroke || !editing) return;
  const bounds = $('view').getBoundingClientRect();
  const x = Math.floor((32 * (e.clientX - bounds.left)) / bounds.width),
    y = Math.floor((32 * (e.clientY - bounds.top)) / bounds.height);
  if (x < 0 || y < 0 || x >= 32 || y >= 32) return;
  const [u, v] = stroke.last || [x, y],
    n = Math.max(Math.abs(u - x), Math.abs(v - y), 1);
  for (let i = 1; i <= n; i++) {
    const a = Math.round(u + ((x - u) * i) / n),
      b = Math.round(v + ((y - v) * i) / n),
      rows = frames[mode][dir][f];
    rows[b] = rows[b].slice(0, a) + stroke.key + rows[b].slice(a + 1);
  }
  stroke.last = [x, y];
  change();
}
$('view').oncontextmenu = (e) => e.preventDefault();
$('view').onpointerdown = (e) => {
  if (!editing) return;
  remember();
  stroke = { key: erase || e.button === 2 ? '.' : ink };
  $('view').setPointerCapture(e.pointerId);
  paint(e);
};
$('view').onpointermove = paint;
$('view').onlostpointercapture = () => {
  stroke = null;
  thumbnails();
  update();
  persist();
};
const keys = new Set(),
  controls = {
    arrowup: 'w',
    arrowdown: 's',
    arrowleft: 'a',
    arrowright: 'd',
    a: 'a',
    w: 'w',
    d: 'd',
    s: 's',
  };
window.onkeydown = (e) => {
  if (e.metaKey && e.key === 'Enter') {
    e.preventDefault();
    $('create').click();
    return;
  }
  if (e.metaKey || e.ctrlKey || e.altKey || /TEXTAREA|INPUT|SELECT/.test(e.target.tagName)) return;
  const k = controls[e.key.toLowerCase()];
  if (!k) return;
  e.preventDefault();
  if (e.repeat) return;
  keys.add(k);
  const dx = Number(keys.has('d')) - Number(keys.has('a')),
    dy = Number(keys.has('s')) - Number(keys.has('w'));
  const i = vectors.findIndex(([x, y]) => x === dx && y === dy);
  if (i >= 0) changeDir(i);
};
window.onkeyup = (e) => keys.delete(controls[e.key.toLowerCase()]);
window.onblur = () => keys.clear();
reduced.onchange = (e) => {
  if (e.matches) {
    playing = false;
    play();
  }
};
document.onvisibilitychange = () => {
  if (active) play();
};
[...$('suggest').children].forEach(
  (b, i) =>
    (b.onclick = () => {
      $('prompt').value = t(...samples[i]);
      $('prompt').focus();
    }),
);
$('create').onclick = async () => {
  const prompt = $('prompt').value.trim();
  if (!prompt) {
    $('feedback').textContent = t('Beschreibe zuerst deine Figur.', 'Describe your character first.');
    $('prompt').focus();
    return;
  }
  if (!ready) return;
  $('create').disabled = true;
  $('action').textContent = t('Entwurf entsteht …', 'Creating character…');
  $('feedback').textContent = '';
  $('notice').textContent = '';
  try {
    const result = await call('design', { prompt });
    const seed = crypto.getRandomValues(new Uint32Array(1))[0];
    const d = parse(prompt, JSON.parse(result), seed);
    const a = make(d, prompt);
    // Every pose contains the jacket or belt. Avoid a repeated shade for the same brief.
    if (gallery.some((item) => item.prompt === prompt && item.pal.C === a.pal.C)) {
      for (let i = 1; i <= 16; i++) {
        d.seed = (seed + 16 * i) >>> 0;
        a.pal = palette(d);
        if (!gallery.some((item) => item.prompt === prompt && item.pal.C === a.pal.C)) break;
      }
    }
    gallery.unshift(a);
    gallery = gallery.slice(0, 12);
    playing = !reduced.matches;
    mode = 0;
    dir = 7;
    load(a);
    persist();
  } catch (e) {
    $('feedback').textContent = t(
      'KI-Entwurf fehlgeschlagen. Bitte kürzer formulieren und Apple Intelligence prüfen.',
      'Generation failed. Try a shorter prompt and check Apple Intelligence.',
    );
  } finally {
    $('create').disabled = false;
    $('action').textContent = t('✦ Figur generieren', '✦ Generate character');
  }
};
function sheet(kind) {
  const c = document.createElement('canvas');
  const rows =
    kind === 'one'
      ? [[frames[mode][dir][f]]]
      : kind === 'row'
        ? [frames[mode][dir]]
        : kind === 'both'
          ? frames.flat()
          : frames[+(kind === 'idle')];
  c.width = rows[0].length * 32;
  c.height = rows.length * 32;
  rows.forEach((row, j) => row.forEach((frame, i) => draw(c, frame, pal, i * 32, j * 32)));
  return c;
}
$('save').onclick = async () => {
  const format = $('format').value,
    c = sheet(format);
  const suffix = {
    one: shortDirection(dir) + '-' + (f + 1),
    walk: t('Laufen-', 'Run-') + active.speed[0] + 'fps',
    idle: t('Stehen-', 'Idle-') + active.speed[1] + 'fps',
    both: t('Komplett', 'Complete'),
    row: shortDirection(dir) + '-' + active.speed[mode] + 'fps',
  }[format];
  const name = active.d.name + '-' + suffix + '.png',
    url = c.toDataURL();
  try {
    if (native) {
      const saved = await call('save', { data: url.split(',')[1], name });
      $('notice').textContent =
        saved === 'ok' ? c.width + ' × ' + c.height + ' px ' + t('gespeichert', 'saved') : '';
    } else {
      const a = document.createElement('a');
      a.href = url;
      a.download = name;
      a.click();
    }
  } catch (e) {
    $('notice').textContent = t('Speichern fehlgeschlagen.', 'Could not save file.');
  }
};
async function start() {
  landscape();
  draw($('mark'), pose(fox, 7, 0, true), palette(fox));
  $('create').disabled = true;
  if (native) {
    try {
      ready = (await call('status')) === 'available';
    } catch {}
    try {
      const data = JSON.parse(await call('load'));
      if (Array.isArray(data))
        gallery = data
          .filter((x) => x?.d && x?.pal && x?.changes && Array.isArray(x?.speed))
          .slice(0, 12);
    } catch {
      $('feedback').textContent = t(
        'Der lokale Verlauf konnte nicht geladen werden.',
        'Could not load local history.',
      );
    }
  }
  translate();
  $('create').disabled = !ready;
  if (!gallery.length) gallery = [make(fox, $('prompt').value)];
  load(gallery[0]);
}
start();
