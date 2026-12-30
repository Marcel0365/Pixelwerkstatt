const { strict: assert } = require('node:assert');
const fs = require('node:fs'),
  vm = require('node:vm'),
  path = require('node:path');
const { fox, words, entries, build, palette, parse } = vm.runInNewContext(
  fs.readFileSync(path.join(__dirname, '../Sources/pixels.js'), 'utf8') +
    '\n;({fox,words,entries,build,palette,parse})',
);
const prompt = parse(
  'Ein oranger Fuchs mit türkisfarbenem Schal und dunkelblauer Jacke',
  { skin: 'green', accent: 'yellow', clothing: 'white' },
  1,
);
assert.equal(prompt.skin, 'orange');
assert.equal(prompt.accent, 'teal');
assert.equal(prompt.clothing, 'navy');
assert.equal(parse('Eine Waldelfe mit langen roten Haaren und gelbem Rucksack', {}, 1).hairColor, 'red');
assert.equal(parse('Ein Ritter mit blauer Rüstung und goldenem Schild', {}, 1).clothing, 'blue');
const options = Object.fromEntries(
  Object.keys(words).map((k) => [k, entries(words[k]).map((e) => e[0])]),
);
for (let i = 0; i < options.species.length; i++) {
  const d = { ...fox, seed: i };
  for (const [key, values] of Object.entries(options)) d[key] = values[i % values.length];
  const p = palette(d),
    set = build(d);
  assert.equal(set.length, 2);
  for (const mode of set) {
    assert.equal(mode.length, 8);
    for (const row of mode) {
      assert.equal(row.length, 8);
      assert(new Set(row.map((frame) => frame.join(''))).size >= 2);
      for (const frame of row) {
        assert.equal(frame.length, 32);
        for (const line of frame) {
          assert.equal(line.length, 32);
          for (const token of new Set(line)) assert(token === '.' || /^#[a-f\d]{6}$/i.test(p[token]));
        }
      }
    }
  }
}

const englishFox = parse(
  'An orange fox with a teal scarf and a navy jacket',
  {
    skin: 'green',
    accent: 'yellow',
    clothing: 'white',
  },
  1,
);
for (const key of ['species', 'skin', 'clothing', 'accent', 'accessory', 'outfit']) {
  assert.equal(englishFox[key], prompt[key], key);
}
const witch = parse('A cat witch with black fur, a purple robe, a blue cape and a golden wand', {}, 1);
assert.equal(witch.species, 'cat');
assert.equal(witch.hat, 'wizard hat');
assert.equal(witch.accessory, 'cape');
assert.equal(witch.gearColor, 'gold');

// Keep all eight phases readable, including when the fox runs away from the camera.
const [run] = build(fox);
for (const row of run) {
  assert.equal(new Set(row.map((frame) => frame.join(''))).size, 8);
}
const north = run[4];
for (const diagonal of [run[3], run[5]]) {
  for (let f = 0; f < 8; f++) {
    assert.notEqual(diagonal[f].slice(0, 15).join(''), north[f].slice(0, 15).join(''));
  }
}
for (const [phase, plantedSide] of [
  [2, 1],
  [6, 0],
]) {
  const ground = north[phase][30];
  const feet = [ground.slice(0, 16), ground.slice(16)];
  assert.match(feet[plantedSide], /KKK/);
  assert.equal(feet[1 - plantedSide], '.'.repeat(16));
}
for (const east of [5, 6, 7]) {
  run[east].forEach((frame, f) => {
    const mirror = frame.map((line) => [...line].reverse().join(''));
    assert.equal(mirror.join(''), run[8 - east][f].join(''));
  });
}
console.log('OK · ' + options.species.length + ' Figuren · 128 Bilder pro Figur');

const selfie = {
  ...fox,
  species: 'human',
  skin: '#dfb987',
  hairColor: '#462d22',
  clothing: '#3576ce',
  portrait: { beard: false, glasses: false, closeEyes: true },
};
const sampled = palette(selfie);
assert.equal(sampled.S, selfie.skin);
assert.equal(sampled.H, selfie.hairColor);
assert.equal(sampled.C, selfie.clothing);
const front = (d) => build(d)[1][0][0].join('');
for (const option of ['beard', 'glasses', 'closeEyes']) {
  const portrait = { ...selfie.portrait, [option]: !selfie.portrait[option] };
  assert.notEqual(front(selfie), front({ ...selfie, portrait }), option);
}
for (const hair of ['short', 'long', 'spiky', 'bob', 'bald']) {
  const [walk, idle] = build({ ...selfie, hair });
  for (const row of walk) assert.equal(new Set(row.map((f) => f.join(''))).size, 8);
  for (const pose of [...walk, ...idle].flat()) {
    assert.equal(pose.length, 32);
    for (const line of pose) {
      assert.equal(line.length, 32);
      for (const token of line) assert(token === '.' || sampled[token]);
    }
  }
}
console.log('OK · Photo sprite palette, accessories, hair and movement');
