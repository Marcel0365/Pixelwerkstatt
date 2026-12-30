'use strict';
const colors = {
  red: '#da4242',
  orange: '#f48432',
  gold: '#efb233',
  yellow: '#ffe573',
  peach: '#f6b981',
  pink: '#fa93b1',
  magenta: '#d93f92',
  lavender: '#b197e6',
  purple: '#8744bc',
  navy: '#344471',
  blue: '#336fd0',
  cyan: '#52dcee',
  teal: '#17aa9d',
  mint: '#66daa0',
  green: '#55a34c',
  olive: '#88883e',
  brown: '#945632',
  chestnut: '#743c33',
  beige: '#e7c096',
  white: '#fff7df',
  silver: '#b6c7d3',
  gray: '#81899a',
  black: '#37354b',
};
const fox = {
  name: 'Fino',
  species: 'fox',
  skin: 'orange',
  outfit: 'jacket',
  clothing: 'navy',
  accessory: 'scarf',
  accent: 'teal',
  hat: 'none',
  gear: 'none',
  hair: 'short',
  hairColor: 'chestnut',
  seed: 12,
};
// Explicit prompt details take precedence over inferred attributes.
const words = {
  species:
    'fox:fuchs|füchs|fox,cat:katz|kätz|kater|cat|kitten,wolf:wolf|wölf,rabbit:hasen?|kaninchen|rabbit|bunny,bear:(?<!wasch)bär|bear,panda:panda,frog:frosch|frösch|frog,dragon:drach|dragon,demon:dämon|teufel|demon,robot:robot|androi|mech|cyborg,skeleton:skelett|skeleton,raccoon:waschbär|raccoon,mouse:maus|mäus|mouse,bird:vogel|eule|rabe|bird|owl,elf:elf|(^| )elb|elfe,dwarf:zwerg|dwarf,orc:ork|orc|goblin,human:mensch|human',
  outfit:
    'armor:ritter|rüstung|armor|knight,robe:robe|hex[e]|zauberer|magier|wizard|witch|mage,ninja:ninja,ranger:waldläufer|jäger|(^| )ranger,pilot:pilot|astronaut,pirate:pirat,jacket:jacke|jacket|mantel|hoodie,dress:kleid|dress,overalls:latzhose|overall,tunic:tunika|tunic',
  accessory:
    'scarf:schal|scarf|halstuch,cape:umhang|cape|mantel|cloak,backpack:rucksack|backpack,wings:flügel|wing,bandana:bandana,collar:halsband|collar',
  gear: 'sword:schwert|klinge|katana|säbel|sword,staff:stab|staff,axe:axt|axe,lantern:laterne|lantern,bow:bogen|bow,hammer:hammer,wand:wand|zauberstab,shield:schild|shield,spear:speer|spear|lanze',
  hair: 'spiky:stachel|spiky,bob:bob,long:lang[a-z]* haar|long hair,bald:glatz|bald,braids:zöpfe|braids,ponytail:pferdeschwanz|ponytail,short:kurz[a-z]* haar|short hair',
  hat: 'hood:kapuze|hood,helmet:helm,wizard hat:hexenhut|zauberhut|spitzhut|wizard hat,crown:krone|könig|queen|king|crown|prinz,cap:kappe|basecap|cap(?!e),headband:stirnband|headband,horns:hörner|horn,flower:blume|flower,goggles:brille|goggles,straw hat:strohhut,beanie:mütze|beanie',
};
const entries = (s) => s.split(',').map((t) => t.split(':'));
const colorWords = entries(
  'navy:dunkelblau|marineblau|navy,cyan:hellblau|eisblau|cyan,teal:türkis|tuerkis|teal|petrol,orange:orange|orang,gold:gold,yellow:gelb|yellow,peach:pfirsich|peach,pink:rosa|pink,magenta:magenta,lavender:lavendel|flieder|lavender,purple:lila|violett|purpur|purple,blue:blau|blue,mint:mint|hellgrün,green:grün|gruen|green|smaragd,olive:oliv,brown:braun|brown,chestnut:kastanien|chestnut,beige:beige|creme,white:weiß|weiss|white|schnee,silver:silber|silver,gray:grau|gray|grey,black:schwarz|black,red:rot|red',
);
function parse(input, draft, seed) {
  const d = { ...fox, ...draft, seed },
    txt = input.toLowerCase().replace(/[-–]/g, ' '),
    fields = [];
  for (const [key, list] of Object.entries(words)) {
    let pos = -1;
    for (const [v, pattern] of entries(list)) {
      for (const m of txt.matchAll(new RegExp('(' + pattern + ')', 'gi'))) {
        if (m.index >= pos) {
          pos = m.index;
          d[key] = v;
        }
        fields.push([m.index, key]);
      }
    }
  }
  if (
    /(zauberer|hex[e]|magier|wizard|witch)/.test(txt) &&
    !/helm|mütze|kapuze|krone|cap\b|brille|stirnband/.test(txt)
  )
    d.hat = 'wizard hat';
  if (d.outfit === 'armor' && /ritter|knight/.test(txt) && !fields.some((f) => f[1] === 'hat'))
    d.hat = 'helmet';
  if (/ohne (hut|helm|kopfbedeckung)|no hat/.test(txt)) d.hat = 'none';
  if (/unbewaffnet|ohne waffe|unarmed/.test(txt)) d.gear = 'none';
  if (/ohne (schal|umhang|accessoire)/.test(txt)) d.accessory = 'none';
  if (!fields.some((f) => f[1] === 'accessory') && !draft.accessory) d.accessory = 'none';
  for (const [pattern, k] of [
    ['fell|haut|schuppen|fur|skin', 'species'],
    ['haar|hair|bart', 'hair'],
    ['shirt|kleidung|anzug|panzer|uniform|pullover|kutte', 'outfit'],
  ])
    for (const m of txt.matchAll(new RegExp(pattern, 'g'))) fields.push([m.index, k]);
  fields.sort((a, b) => a[0] - b[0]);
  const found = [];
  for (const [v, pattern] of colorWords)
    for (const m of txt.matchAll(new RegExp('(?:^|[^a-zäöüß])(' + pattern + ')[a-zäöüß]*', 'g')))
      found.push({ i: m.index + m[0].length - m[1].length, v });
  const used = new Set();
  for (const { i, v } of found.sort((a, b) => a.i - b.i)) {
    if (used.has(i)) continue;
    used.add(i);
    const f = fields.find(([pos]) => pos >= i && pos - i < 30 && !/[,;.]/.test(txt.slice(i, pos)));
    let key = f?.[1] || 'outfit';

    if (
      key === 'species' &&
      ['human', 'dwarf', 'elf'].includes(d.species) &&
      !txt.slice(i, i + 25).includes('haut')
    )
      key = 'outfit';
    d[
      {
        species: 'skin',
        outfit: 'clothing',
        hair: 'hairColor',
        hat: 'hatColor',
        gear: 'gearColor',
        accessory: 'accent',
      }[key]
    ] = v;
  }
  if (!fields.some((f) => f[1] === 'species') && /ritter|magier|hexe|knight|wizard/.test(txt))
    d.species = 'human';
  if (/(lange[nmrs]?|long) .*?(haar|hair)/.test(txt)) d.hair = 'long';
  if (d.species === 'robot' && !fields.some((f) => f[1] === 'outfit')) d.clothing = d.skin;
  d.name =
    String(d.name || 'Pixel')
      .replace(/[^a-zäöüßA-ZÄÖÜ0-9 -]/g, '')
      .slice(0, 22)
      .trim() || 'Pixel';
  return d;
}
function mix(a, b, t) {
  return (
    '#' +
    [1, 3, 5]
      .map((i) =>
        Math.round(parseInt(a.slice(i, i + 2), 16) * (1 - t) + parseInt(b.slice(i, i + 2), 16) * t)
          .toString(16)
          .padStart(2, '0'),
      )
      .join('')
  );
}
function palette(d) {
  const p = {
    K: '#241e36',
    W: '#fff1cf',
    B: '#41324a',
    L: '#a65e40',
    G: '#ffcb52',
    I: '#e8fcff',
    Z: '#657792',
  };
  for (const [s, key] of Object.entries({
    S: 'skin',
    C: 'clothing',
    A: 'accent',
    H: 'hairColor',
    T: 'hatColor',
    E: 'gearColor',
  })) {
    const sampled = d.portrait && /^#[0-9a-f]{6}$/i.test(d[key]);
    let c = sampled
      ? d[key]
      : colors[d[key]] || colors[s === 'T' ? d.clothing : 'silver'] || colors.silver;
    const a = (d.seed >>> ('SCAHTE'.indexOf(s) * 4)) % 16;
    if (!sampled) c = mix(c, a > 7 ? '#fff8bd' : '#1c1748', Math.abs(a - 7) * 0.016);
    p[s] = c;
    p[s.toLowerCase()] = mix(c, p.K, 0.37);
    p[String({ S: 1, C: 2, A: 3, H: 4, T: 5, E: 6 }[s])] = mix(c, '#fffbd4', 0.43);
  }
  return p;
}
// Row order in the exported sprite sheet.
const dirs = ['Süden', 'Südwesten', 'Westen', 'Nordwesten', 'Norden', 'Nordosten', 'Osten', 'Südosten'];
const vectors = [
  [0, 1],
  [-1, 1],
  [-1, 0],
  [-1, -1],
  [0, -1],
  [1, -1],
  [1, 0],
  [1, 1],
];
// Separate silhouettes avoid a flat, front-facing head on diagonal strides.
// S/s/1 share the character's fur color. W is the muzzle and K the outline.
function foxHead(q, y, back, profile, diag, blink, shape, box) {
  const ears = back
    ? [
        '.KK...........KK.',
        '.KKK.........KKK.',
        '.KsSK.......KSsK.',
        '.Ks1SKKKKKKKS1sK.',
        '.KsSS1111111SSsK.',
        '.KSSSSSSSSSSSSsK.',
      ]
    : [
        '.KK...........KK.',
        '.KSK.........KSK.',
        '.K1SK.......KS1K.',
        '.K1sSKKKKKKKSs1K.',
        '.KSsSS11111SSsSK.',
        '.KsSSS1SSS1SSSsK.',
      ];
  if (profile) {
    shape(q - 8, y - 8, [
      '...KK.....KK.......',
      '...KSK....KSK......',
      '...K1SK...K1SK.....',
      '...KSsSKKKKSSK.....',
      '...KSsSS1111SSK....',
      '..KSSSSSSSSSSSSK...',
      '.KsSSSSSSSSSSSSSK..',
      '.KsSSSSSSSSSS1SSK..',
      'KssSSSSSSSSSKKSSK..',
      '.KsSSSSSSSSSWKSSSKK',
      'KssSSSSSSWSSKKWWKKK',
      '.KssSSSWWWWWWWWWKK.',
      '..KssSWWWWWWWWWK...',
      '...KKssWWWWWWKK....',
      '.....KKKKKKKK......',
    ]);
    if (blink) shape(q + 4, y, ['SS', 'KK', 'WW']);
    return;
  }
  const base = q - 8;
  shape(base, y - 8, ears);
  if (back) {
    shape(
      base,
      y - 2,
      diag
        ? [
            '.KSSSSSSSSSSSSSSK.',
            '.KsSS1SSS1SSSSSSK.',
            'KssSSSSSSSSSSSSSSK',
            '.KsSSSSSSSSSSSSSWK',
            'KssSSSSSSSSSSSSWWK',
            '.KssSSSSSSSSssWWK.',
            '..KssSSssssssWWK..',
            '...KKsssssWWWKK...',
            '.....KKKKKKKK.....',
          ]
        : [
            '.KSSSSSSSSSSSSSK.',
            '.KsSSSSSSSSSSSsK.',
            'KssSSSSSSSSSSSssK',
            '.KsSSSSSSSSSSSsK.',
            'KssSSSSSSSSSSSssK',
            '.KssSSSSSSSSSssK.',
            '..KssssSSSssssK..',
            '...KKsssssssKK...',
            '.....KKKKKKK.....',
          ],
    );
    return;
  }
  shape(
    base,
    y - 2,
    diag
      ? [
          '.KSSSSSSSSSSSSSSK.',
          '.KsSSSS1SSSSSS1SK.',
          'KssSSSSKKSSSSSKKSK',
          '.KsSSSSWKSSSSSWKSK',
          'KsSSSWSKKSSSWWKKWK',
          '.KSSWWWWWWWKKWWWWK',
          '..KsWWWWWWWWWWWWK.',
          '...KKsWWWWWWWWKK..',
          '.....KKKKKKKKK....',
        ]
      : [
          '.KSSSSSSSSSSSSSK.',
          '.KsS1SSSSSSS1SsK.',
          'KsSSKKSSSSSKKSSsK',
          '.KSSWKSSSSSWKSSK.',
          'KSSWKKSSWSSKKWSSK',
          '.KSWWWWKKKWWWWSK.',
          '..KWWWWWWWWWWWK..',
          '...KKWWWWWWWKK...',
          '.....KKKKKKK.....',
        ],
  );
  if (blink)
    for (const x of diag ? [7, 14] : [4, 11]) {
      box(base + x, y, 2, 1, 'S');
      box(base + x, y + 1, 2, 1, 'K');
      box(base + x, y + 2, 2, 1, 'W');
    }
}

// A photo contributes a palette and a few sprite options, never image pixels or landmarks.
function portraitHead(d, q, y, back, profile, diag, blink, shape, box, blob) {
  const { beard, glasses, closeEyes } = d.portrait;
  const bald = d.hair === 'bald';
  const long = d.hair === 'long';
  const side = profile || diag;
  const center = q + (profile ? 5 : diag ? 2 : 0);
  const left = q - 8;
  if (long || d.hair === 'bob') {
    if (back) blob(left - 1, y - 6, 19, long ? 18 : 15, 'H');
    else {
      blob(left - 1, y - 5, profile ? 7 : 5, long ? 17 : 14, 'H');
      if (!side) blob(q + 5, y - 5, 5, long ? 17 : 14, 'H');
    }
  }
  blob(left, y - 6, 17, 14, 'S');
  box(q - 4, y - 5, 8, 1, '1');
  box(q - 4, y + 6, 9, 1, 's');
  if (!bald) {
    const spikes = d.hair === 'spiky';
    shape(left - 1, y - 9, [
      spikes ? '...K...KK....K.....' : '......KKKKKKK......',
      spikes ? '..KHK.KHHK.KKHK....' : '....KKHHHHHHHKK....',
      spikes ? '.KKHHK444HKHHHHKKK.' : '..KKHH44444HHHHKK..',
      '.KHHH44HHHHHHHHHHK.',
      '.KHHHHHHHHHHHHHHhK.',
      'KHHHHHHHHHHHHHHHhhK',
      'KHHHHHHHhHHHHHHhhhK',
      'KHHHhhHhhHHhhhhh.hK',
    ]);
    if (back) {
      box(left + 1, y - 4, 15, 9, 'H');
      box(left + 2, y + 5, 13, 1, 'H');
      box(left + 4, y + 6, 9, 1, 'H');
      box(q - 5, y + 4, 10, 2, 'h');
      box(q - 3, y + 6, 7, 1, 'h');
      if (long) {
        box(q - 5, y + 6, 10, 4, 'H');
        box(q - 5, y + 1, 1, 8, 'h');
        box(q + 4, y + 4, 1, 6, 'h');
      }
      if (diag) shape(q + 5, y, ['.KK.', 'KSSK', 'KsSK', '.KK.']);
    } else {
      const fringe = profile ? 6 : diag ? 4 : 2;
      box(left, y - 3, fringe, 5, 'H');
      box(left + 1, y - 2, fringe, 3, 'h');
      if (!side) box(q + 6, y - 3, 2, 5, 'h');
      if (long || d.hair === 'bob') {
        box(left, y + 1, 2, long ? 9 : 5, 'h');
        if (!side) box(q + 6, y + 1, 2, long ? 9 : 5, 'h');
      }
      shape(center - 3, y - 3, ['HHHH..', 'hHHh..', '.h....']);
    }
  }
  if (back) return;
  if (profile) shape(q + 7, y + 2, ['SK.', 'SSK', 'sKK']);
  if (beard) {
    const start = q + (profile ? -1 : diag ? -4 : -6);
    const end = q + (side ? 7 : 6);
    box(start, y + 4, end - start + 1, 2, 'H');
    box(start + 1, y + 6, end - start - 1, 1, 'h');
    box(start + 3, y + 7, end - start - 5, 1, 'K');
    box(start, y + 3, 2, 1, 'H');
    if (!side) box(end - 1, y + 3, 2, 1, 'H');
    box(center - 1, y + 4, profile ? 2 : 3, 1, 's');
  }
  box(center - 1, y + 5, profile ? 2 : 3, 1, beard ? 'K' : 's');
  if (profile) shape(q - 2, y + 1, ['KKK', 'KSK', 'KsK', '.K.']);
  const distance = closeEyes ? 3 : 4;
  const eyes = profile ? [center - 1] : [center - distance, center + (diag ? 3 : distance)];
  for (const x of eyes) {
    box(x - 1, y - 1, 3, 1, bald ? 's' : 'h');
    if (blink) box(x - 1, y + 2, 3, 1, 'K');
    else shape(x - 1, y + 1, ['IK', 'KK', 'KK']);
    if (glasses) shape(x - 3, y, ['KKKKKK', 'K....K', 'K....K', 'K....K', '.KKKK.']);
  }
  if (glasses) {
    if (profile) box(q, y + 1, 3, 1, 'K');
    else box(eyes[0] + 2, y + 1, eyes[1] - eyes[0] - 4, 1, 'K');
  }
}

function pose(d, dir, f, idle = false) {
  // Draw right-facing poses in layers. Mirror the final grid for west.
  const m = Array.from({ length: 32 }, () => Array(32).fill('.'));
  const [dx, z] = vectors[dir],
    side = Math.abs(dx),
    profile = z === 0,
    back = z < 0,
    diag = side && !profile;
  const u = profile ? 1 : side * 0.63,
    v = profile ? 0 : diag ? 0.75 : 1,
    sp = d.species;
  const animal = [
    'fox',
    'cat',
    'wolf',
    'bear',
    'panda',
    'raccoon',
    'mouse',
    'rabbit',
    'frog',
    'dragon',
    'bird',
  ].includes(sp);
  const human = ['human', 'elf', 'dwarf', 'orc', 'demon'].includes(sp);
  const r = Math.round;
  function px(x, y, c) {
    x = r(x);
    y = r(y);
    if (x >= 0 && x < 32 && y >= 0 && y < 32 && c !== '.') m[y][x] = c;
  }
  function box(x, y, w, h, c) {
    for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) px(x + i, y + j, c);
  }
  function shape(x, y, a) {
    a.forEach((s, j) => [...s].forEach((c, i) => px(x + i, y + j, c)));
  }
  function line(x, y, X, Y, c, w = 1) {
    const n = Math.max(1, Math.abs(X - x), Math.abs(Y - y));
    for (let k = 0; k <= n; k++)
      box(x + ((X - x) * k) / n - Math.floor(w / 2), y + ((Y - y) * k) / n - Math.floor(w / 2), w, w, c);
  }
  function oval(x, y, w, h, c) {
    for (let j = 0; j < h; j++) {
      let a = Math.floor(w * 0.5 * (1 - Math.sqrt(1 - ((2 * j + 1) / h - 1) ** 2)) + 0.48);
      box(x + a, y + j, w - a * 2, 1, c);
    }
  }
  function blob(x, y, w, h, c) {
    oval(x, y, w, h, 'K');
    oval(x + 1, y + 1, w - 2, h - 2, c);
  }
  // One stride: contact, support, toe-off, flight, then the opposite foot.
  // Screen-space joint positions keep the boot planted during the support phase.
  const bounce = idle ? [0, 0, 0, 1, 1, 1, 0, 0][f] : [0, 0, -1, -1][f % 4];
  const X = 15,
    y = 10 + bounce,
    q = X + (profile ? 2 : side),
    eye = y + 2;
  const robe = ['dress', 'robe'].includes(d.outfit),
    metal = ['armor', 'pilot'].includes(d.outfit),
    blink = idle && f === 5;
  const gear = d.gear;
  const phase = (n) => (f + (n === 1 ? 0 : 4)) % 8;
  const sweep = idle ? [0, 0, 1, 1, 0, -1, -1, 0][f] : [0, 1, 2, 1, 0, -1, -2, -1][f];
  function tail() {
    if (sp === 'rabbit') {
      blob(X - (side ? 8 : 3), y + 10, 6, 5, 'W');
      return;
    }
    const bushy = ['fox', 'wolf', 'raccoon'].includes(sp);
    if (!bushy && !['cat', 'dragon', 'mouse'].includes(sp)) return;
    if (back && !side) {
      // Foreshorten the rear view so both heels stay readable.
      if (bushy) {
        shape(X - 3, y + 11, ['..KKK..', '.KsssK.', 'KssSSsK', 'KsSSSsK', '.KSSSK.', '..KKK..']);
        const flag = [
          '..KKKK...',
          '.K1SSsK..',
          'K1SSSSsK.',
          'KSSSSSssK',
          'KsSWWSssK',
          '.KWWWWWK.',
          '..KWWWK..',
          '...KKK...',
        ];
        shape(X - 4 + sweep, y + 10, sweep < 0 ? flag.map((row) => [...row].reverse().join('')) : flag);
      } else {
        line(X, y + 12, X + sweep, y + 16, 'K', 3);
        line(X, y + 12, X + sweep, y + 16, 'S');
      }
      return;
    }
    if (!side) {
      // Seen from the front the tail sits behind the coat.
      if (bushy)
        shape(4, y + 9 + r(sweep / 2), ['.KK...', 'KWWK..', 'KWWSK.', 'KSSSSK', '.KsssK', '..KKKK']);
      return;
    }
    const wag = idle ? r(sweep) : [0, 1, 1, 0, -1, 0, 0, -1][f];
    if (!bushy) {
      for (const [c, w] of [
        ['K', 3],
        ['S', 1],
      ]) {
        line(12, y + 12, 6, y + 14, c, w);
        line(6, y + 14, 3, y + 12, c, w);
        line(3, y + 12, 3, y + 8 + wag, c, w);
      }
      return;
    }
    // The cream tip follows the base one beat later. Draw tapered sections,
    // keeping the tip clear of the scarf and the ankle silhouettes.
    const sections = [
      'KKK',
      'KWWKK',
      'KWWWKK',
      'KWWWSsK',
      'KWS1SSsK',
      'KWS1SSsK',
      'KS1SSsK',
      'KSSSsK',
      'KSSSsK',
      'KSSsK',
      'KssK',
      'KsK',
      'KK',
      'K',
    ];
    const heights = [8, 8, 8, 8, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12];
    sections.forEach((column, i) => {
      const lift = r(wag * (1 - i / 13));
      const row = y + heights[i] + lift;
      for (let j = 0; j < column.length; j++) {
        const c = column[j];
        px(i + 1, row + j, sp === 'raccoon' && (i === 5 || i === 8) && c !== 'K' ? 'B' : c);
      }
    });
  }
  function leg(n) {
    const i = phase(n),
      far = side && n === 1;
    const stride = idle ? 0 : [5, 2, -1, -4, -6, -5, -1, 3][i];
    const bend = idle ? 0 : [3, 2, 1, -1, -2, 0, 3, 4][i];
    const ankle = idle
      ? 30
      : profile
        ? [30, 30, 30, 29, 28, 27, 27, 28][i]
        : back
          ? [28, 29, 30, 30, 29, 27, 26, 26][i]
          : [30, 30, 29, 28, 26, 25, 26, 28][i];
    const spread = n * (profile ? 0 : diag ? 1 : 3);
    const hip = X + spread,
      foot = X + spread + r(stride * (diag ? 0.83 : u));
    const knee = hip + r(bend * u);
    const kneeY = idle ? 25 : Math.min(ankle - 2, y + 15 + (back ? -1 : 1) * r(bend * v * 0.4));
    for (const [color, width] of [
      ['K', 5],
      [far ? 'B' : 'c', 3],
    ]) {
      line(hip, y + 12, knee, kneeY, color, width);
      line(knee, kneeY, foot, ankle - 2, color, width);
    }
    const boot =
      back && !idle && i >= 4 && i <= 6
        ? ['.KKK.', 'KLLLK', 'KBBBK', 'KBBBK', '.KKK.']
        : side
          ? ['.KKK..', 'KLLLK.', 'KBBLLK', 'KKKKKK']
          : ['.KKK.', 'KLLLK', 'KBBBK', 'KKKKK'];
    shape(foot - 2, ankle - boot.length + 1, far ? boot.map((row) => row.replaceAll('L', 'B')) : boot);
  }
  function tool(x, h) {
    const a = Math.min(27, Math.max(25, x + 4));
    if (gear === 'none') return;
    if (gear === 'shield') {
      shape(x - 2, h - 4, ['.KKKKK.', 'KE666EK', 'KEAAAEK', 'KEAGAEK', 'KEAAAEK', '.KeEeK.', '..KKK..']);
      return;
    }
    if (gear === 'bow') {
      line(a - 1, h - 7, a + 2, h, 'K', 2);
      line(a + 2, h, a - 1, h + 6, 'K', 2);
      line(a - 2, h - 7, a - 2, h + 6, 'W');
      return;
    }
    if (gear === 'lantern') {
      shape(a - 2, h - 2, ['.KKK.', '.K.K.', 'KKKKK', 'KGWGK', 'KGWGK', 'KKKKK']);
      return;
    }
    let high = ['staff', 'spear', 'axe', 'hammer'].includes(gear);
    line(a, h + (high ? 5 : 2), a, h - (high ? 11 : 7), 'K', 3);
    line(a, h + (high ? 5 : 2), a, h - (high ? 11 : 7), 'L');
    if (gear === 'sword' || gear === 'spear')
      shape(a - 2, h - (high ? 15 : 10), [
        '..K..',
        '.K6K.',
        '.K6EK',
        '.K6EK',
        '.K6EK',
        '.K6EK',
        '.K6EK',
        '.K6EK',
        'KGGGK',
        '.KKK.',
      ]);
    else if (gear === 'axe' || gear === 'hammer')
      shape(a - 4, h - 12, [
        '.KKKKKKK.',
        'K666666EK',
        'KEEEEEEEK',
        'KeeeeeeeK',
        gear === 'axe' ? 'KK...KKKK' : 'KKKKKKKKK',
      ]);
    else shape(a - 2, h - (high ? 14 : 10), ['..K..', '.KEK.', 'KE6EK', '.KAK.', '..K..']);
  }
  let toolPosition;
  function arm(n) {
    const i = phase(n),
      swing = idle ? 0 : [-4, -3, -1, 2, 4, 3, 1, -2][i];
    const x = X + n * (profile ? 2 : diag ? 4 : 5);
    const hand = x + r(swing * (diag ? 0.88 : u)) + n * (idle ? 0 : r(Math.abs(swing) * v * 0.42));
    const h = y + 12 + (idle ? 0 : r(swing * z * v * 0.52) - r(Math.abs(swing) * 0.35));
    const elbow = x + r(swing * u * 0.55) - side;
    for (const [c, w] of [
      ['K', 5],
      [n === 1 && side ? 'c' : 'C', 3],
    ]) {
      line(x, y + 8, elbow, y + 11, c, w);
      line(elbow, y + 11, hand, h, c, w);
    }
    if (n === 1) toolPosition = [hand, h];
    if (d.portrait && !metal) {
      shape(hand - 2, h - 1, ['.KKK.', 'KSSSK', 'KsssK', '.KKK.']);
      return;
    }
    shape(hand - 2, h - 1, ['.KKK.', metal ? 'KIIIK' : 'KLLLK', metal ? 'KZZZK' : 'KLBBK', '.KKK.']);
  }
  function baggage() {
    if (d.accessory === 'wings') {
      for (let n of [-1, 1]) {
        const a = X + n * (profile ? 7 : 9) - side * 3;
        blob(a - 3, y + 5, 7, 9, 'A');
        line(a - 2 * n, y + 10, a + 2 * n, y + 5, '3', 2);
      }
    }
    if (d.accessory === 'cape') {
      shape(X - 7 - side * 3, y + 7, [
        '.KKKKKKKKKKKKK.',
        'KAAAAAAAAAAAAAK',
        'KA3AAAAAAAAAaAK',
        'KAA3AAAAAAAAaaK',
        'KAAAAAAAaAAAaaK',
        'KAAaAAAAaaAAaaK',

        idle || f % 4 < 2 ? 'KaaaaaaaaaaaaaK' : 'KaaaKKaaaaKKaaK',
        'KKKKKKKKKKKKKKK',
      ]);
    }
    if (d.accessory === 'backpack') {
      let a = X - 5 - side * 5;
      blob(a, y + 7, 10, 10, 'A');
      box(a + 1, y + 11, 8, 1, 'a');
      box(a + 4, y + 11, 2, 2, 'G');
      box(a + 2, y + 8, 5, 1, '3');
    }
  }
  if (!back) {
    tail();
    baggage();
  }
  if (profile || diag) arm(1);
  leg(1);
  leg(-1);
  // Leave a full row between the hem and an extended boot.
  shape(X - 5, y + 6, [
    '..KKKKKKK..',
    '.KCCCCCCCK.',
    'KCCCCCCCCcK',
    'KC2CCCCCCcK',
    'KC2CCCCCCcK',
    'KCCCCCCCCcK',
    'KBBBBBBBBBK',
    'KcccccccccK',
    '.KKKKKKKKK.',
  ]);
  if (robe) {
    shape(X - 6, y + 13, ['KCCCCCCCCCCCK', 'KAAAAAAAAAAAK', 'KKKKKKKKKKKKK']);
  }
  if (metal) {
    box(X - 4, y + 9, 9, 1, '2');
    box(X - 3, y + 11, 7, 1, 'c');
  }
  if (d.outfit === 'overalls') for (const i of [-3, 3]) box(X + i, y + 8, 1, 4, 'A');
  if (!back && ['jacket', 'pilot', 'pirate'].includes(d.outfit)) box(X + 2 * side, y + 9, 1, 3, 'K');
  if (d.outfit === 'ranger' || d.outfit === 'pirate') line(X - 4, y + 8, X + 4, y + 12, 'L', 2);
  if (!back) {
    box(X - 1 + side * 3, y + 12, 3, 2, 'G');
    px(X + side * 3, y + 12, d.seed & 16 ? 'A' : 'W');
  }
  if (back) baggage();
  if (!side) arm(1);
  arm(-1);
  if (back) tail();
  if (['scarf', 'bandana', 'collar'].includes(d.accessory)) {
    if (d.accessory === 'scarf' && (side || back)) {
      const flap = idle ? 0 : [0, 1, 1, 0][f % 4];
      if (side) {
        shape(2, y + 4 + flap, ['KKK.......', 'K33KKKKKKK', '.KAA333AAA', '..KKaaaKKK', '....KKK...']);
      } else {
        shape(X + 1, y + 7, ['KKKKK..', 'K33AAKK', '.KaAAAK', '..KKaaK', '....KK.']);
      }
    }
    shape(X - 6, y + 5, [
      '.KKKKKKKKKKK.',
      'K333AAAAAAAaK',
      'KAAAAAAAaaaaK',
      '.KaaaaaaaaaK.',
      '..KKKKKKKKK..',
    ]);
  }
  const wide = d.seed % 3 === 1 ? 1 : 0,
    w = 17 + 2 * wide;
  if (human && !d.portrait && ['long', 'braids', 'ponytail'].includes(d.hair)) {
    for (const i of [-1, 1]) blob(q + i * 7 - 2, y + 1, 5, 11, 'H');
  }
  if (['elf', 'orc'].includes(sp))
    for (let i of [-1, 1]) {
      const k = q + i * 9;
      line(k - i * 2, y + 3, k + i * 2, y - 1, 'K', 4);
      line(k - i * 2, y + 3, k + i * 2, y, 'S', 2);
    }
  const faceX = q + (profile ? 5 : diag ? 2 : 0);
  if (sp === 'fox') {
    foxHead(q, y, back, profile, diag, blink, shape, box);
  } else if (sp === 'human' && d.portrait) {
    portraitHead(d, q, y, back, profile, diag, blink, shape, box, blob);
  } else {
    if ((animal && sp !== 'bird') || sp === 'demon') {
      for (let n of [-1, 1]) {
        const x = q + n * (profile ? 5 : 6);
        if (['panda', 'bear', 'mouse', 'frog'].includes(sp)) {
          blob(x - 4, y - 7, 8, 8, sp === 'panda' ? 'K' : 'S');
          oval(x - 2, y - 5, 4, 4, sp === 'panda' ? 'B' : '1');
        } else if (sp === 'rabbit') {
          blob(x - 2, y - 9, 5, 10, 'S');
          box(x - 1, y - 7, 2, 6, 'L');
        } else {
          for (let j = 0; j < 7; j++) {
            const a = x - (n === 1 ? j : 1);
            box(a, y - 8 + j, j + 2, 1, 'K');
            if (j > 0) box(a + 1, y - 8 + j, j, 1, sp === 'demon' || sp === 'dragon' ? 'G' : 'S');
            if (j > 2) px(x - n, y - 8 + j, 'L');
          }
        }
      }
    }
    const crown = human && d.hair !== 'bald',
      face = sp === 'skeleton' ? 'W' : sp === 'panda' ? 'W' : 'S';
    const left = q - 8 - wide;
    if (sp === 'robot') {
      box(left, y - 5, w, 12, 'K');
      box(left + 1, y - 4, w - 2, 10, 'S');
      box(left + 2, y - 4, w - 5, 1, '1');
      line(q, y - 5, q, y - 8, 'K');
      box(q - 1, y - 9, 3, 2, 'A');
      box(left - 1, y, 2, 4, 'Z');
    } else {
      blob(left, y - 5, w, 13, face);
      box(q - 4, y - 4, 8, 1, '1');
      if (sp === 'wolf') shape(q - 3, y - 3, ['1SSSSS1', '.1SSS1.']);
      box(q - 4, y + 6, 9, 1, sp === 'panda' ? 'W' : 's');
    }
    if (crown) {
      if (back) {
        blob(left, y - 5, w, 13, 'H');
        box(q - 4, y - 4, 7, 1, '4');
        box(q - 5, y + 5, 10, 1, 'h');
      } else {
        box(q - 6, y - 4, 13, 4, 'H');
        box(q - 7, y - 2, 3, 7, 'H');
        for (let j = 0; j < 4; j++) box(q - 6 + j * 3, y - 1, 2, ((d.seed >> j) % 3) + 1, 'H');
        if (!side) box(q + 5, y - 2, 2, 6, 'H');
        if (d.hair === 'spiky')
          for (let i = 0; i < 3; i++) shape(q - 6 + i * 4, y - 7, ['..K.', '.KHK', 'KHHK', 'HHHH']);
        if (d.hair === 'bob') box(q - 8, y + 1, 3, 5, 'H');
        box(q - 4, y - 3, 5, 1, '4');
      }
    }
    if (!back && !human && sp !== 'robot' && sp !== 'skeleton') {
      const k = q + side * 3;
      if (d.seed % 4 === 1) shape(k - 2, y - 3, ['1...1', '.1.1.', '..1..']);
      if (d.seed % 4 === 2) shape(k - 2, y - 3, ['ss.ss', '.s.s.']);
      if (d.seed % 4 === 3) shape(k - 1, y - 3, ['.1.', '111', '.1.']);
    }

    if (!back) {
      if (profile && animal) blob(q + 5, y + 2, 6, 5, 'W');
      if (['wolf', 'cat', 'raccoon', 'mouse', 'rabbit', 'bear', 'panda'].includes(sp)) {
        oval(faceX - (profile ? 2 : 5), y + 3, profile ? 7 : 11, 4, 'W');
        box(faceX + side, y + 4, 2, 1, 'K');
      }
      if (sp === 'robot') blob(faceX - (profile ? 4 : 6), y, profile ? 7 : 13, 6, 'K');
      if (sp === 'bird') shape(faceX - 1, y + 3, ['GGG', 'KGG', '.K.']);
      if (sp === 'dwarf' || d.outfit === 'ninja') {
        oval(faceX - 5, y + 3, 11, 6, sp === 'dwarf' ? 'H' : 'c');
        box(faceX - 1, y + 4, 3, 1, sp === 'dwarf' ? 'h' : 'K');
      }
      if (sp === 'skeleton') box(faceX - 2, y + 5, 5, 1, 'K');
      for (const n of profile ? [-1] : [-1, 1]) {
        let ex = faceX + (profile ? -1 : n * 4);
        if (sp === 'panda' || sp === 'raccoon') oval(ex - 2, eye - 2, 5, 5, 'B');
        if (sp === 'skeleton') oval(ex - 1, eye - 2, 4, 5, 'K');
        if (blink) box(ex - 1, eye, 3, 1, 'K');
        else {
          box(ex - 1, eye - 1, 2, 3, sp === 'robot' ? 'A' : 'K');
          px(ex - 1, eye - 1, 'I');
        }
        if (d.seed & 1 && sp !== 'robot') box(ex - 1, eye - 2, 2, 1, 's');
      }
    } else if (!human) {
      box(q - 4, y + 4, 9, 2, 's');
      box(q - 2, y + 3, 5, 1, 's');
    }
  }
  if (d.hat === 'horns')
    for (const n of [-1, 1]) shape(q + n * 7 - 1, y - 8, ['.K.', 'KGK', 'KGK', 'KGG', 'KKK']);
  if (['wizard hat', 'straw hat', 'cap', 'helmet', 'hood', 'beanie', 'crown'].includes(d.hat)) {
    const hat = d.hat;
    if (hat === 'crown') {
      shape(q - 6, y - 8, [
        'K.....K.....K',
        'KGK..KGK..KGK',
        'KGGKKGWGKKGGK',
        'KGGGGGAGGGGGK',
        'KKKKKKKKKKKKK',
      ]);
    } else {
      if (hat === 'wizard hat') {
        for (let i = 0; i < 7; i++) {
          let a = q - i - 3 + r(i * 0.5);
          box(a, y - 9 + i, 2 * i + 3, 1, 'K');
          box(a + 1, y - 9 + i, 2 * i + 1, 1, 'T');
        }
        box(q - 6, y - 4, 13, 2, 'A');
      } else {
        blob(q - 8, y - 7, 17, 9, 'T');
        box(q - 5, y - 6, 8, 1, '5');
      }
      const brim = hat.endsWith('hat') ? 10 : 8;
      box(q - brim, y - 3, brim * 2 + 1, 3, 'K');
      box(q - brim + 1, y - 2, brim * 2 - 1, 1, hat === 'straw hat' ? 'G' : 'T');
      if (hat === 'cap') box(q + 3, y - 2, 8, 2, 'T');
      if (hat === 'hood' || hat === 'helmet')
        for (let n of [-1, 1]) {
          box(q + n * 7 - 1, y - 2, 3, 7, 'K');
          box(q + n * 7, y - 2, 1, 6, 'T');
        }
      if (hat === 'helmet') {
        box(q - 1, y - 8, 3, 7, '5');
        box(q, y - 9, 3, 2, 'A');
      }
      if (hat === 'beanie') blob(q - 2, y - 9, 5, 4, 'A');
      if (back) {
        oval(q - 8, y - 3, 17, 10, 'T');
        box(q - 5, y + 5, 11, 1, 't');
        box(q - 4, y + 6, 9, 1, 'K');
      }
    }
  }
  if (d.hat === 'headband' || d.outfit === 'ninja') {
    box(q - 7, y - 2, 15, 2, 'A');
    box(q - 3, y - 2, 6, 2, 'Z');
  }
  if (d.hat === 'flower') shape(q - 7, y - 5, ['.AA.', 'AGGA', 'AGGA', '.AA.']);
  if (d.hat === 'goggles' && !back) {
    for (const n of profile ? [0] : [-1, 1]) blob(faceX + n * 4 - 3, y - 1, 6, 5, 'A');
  }
  if (human && d.hair === 'ponytail') blob(q - 10, y - 5, 5, 8, 'H');
  if (toolPosition && gear !== 'none') {
    const [x, h] = toolPosition;
    const grip = Math.min(24, Math.max(x, 22));
    line(x, h + 1, grip + 3, h + 1, 'K', 3);
    line(x, h + 1, grip + 3, h + 1, 'L');
    tool(grip, h);
    if (gear !== 'shield') blob(grip - 1, h - 1, 5, 5, metal ? 'Z' : 'L');
  }
  return m.map((row) => (dx < 0 ? row.reverse() : row).join(''));
}
function build(d) {
  return [false, true].map((idle) =>
    dirs.map((_, i) => Array.from({ length: 8 }, (_, f) => pose(d, i, f, idle))),
  );
}
