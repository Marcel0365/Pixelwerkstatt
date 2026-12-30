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
console.log('OK · ' + options.species.length + ' Figuren · 128 Bilder pro Figur');

const englishFox = parse('An orange fox with a teal scarf and a navy jacket', {
  skin: 'green', accent: 'yellow', clothing: 'white',
}, 1);
for (const key of ['species', 'skin', 'clothing', 'accent', 'accessory', 'outfit']) {
  assert.equal(englishFox[key], prompt[key], key);
}
const witch = parse('A cat witch with black fur, a purple robe, a blue cape and a golden wand', {}, 1);
assert.equal(witch.species, 'cat');
assert.equal(witch.hat, 'wizard hat');
assert.equal(witch.accessory, 'cape');
assert.equal(witch.gearColor, 'gold');
