// Portable visual review. The pictures come straight from the native GameMaker
// harness, with no browser recreation of the renderer or remote dependencies.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import assert from 'node:assert/strict';
import { createHash } from 'node:crypto';
import { PNG } from 'pngjs';
const base = process.argv[2] || '.build/visual-redraw';
const json = (path) => JSON.parse(readFileSync(path));
const audit = json(base + '/audit.json'),
  sites = json('data/buildings.json'),
  districts = json('data/world.json');
const images = {};
function embed(tag) {
  const bytes = readFileSync(base + '/' + tag + '.png');
  const { width, height, data } = PNG.sync.read(bytes);
  assert.equal(width, 480);
  assert.equal(height, 270);
  const rgb = Buffer.alloc(width * height * 3);
  for (let i = 0, j = 0; i < data.length; i += 4, j += 3) rgb.writeUIntBE(data.readUInt32BE(i) >>> 8, j, 3);
  assert.equal(createHash('sha256').update(rgb).digest('hex'), audit[tag].sha256, tag);
  assert.equal(audit[tag].outside, 0);
  images[tag] = bytes.toString('base64');
  return tag;
}
const chapters = [];
for (let d = 0; d < 8; d++) {
  const pages = [];
  for (let block = 0; block < 3; block++) {
    const [left, right] = sites.slice(d * 6 + block * 2, d * 6 + block * 2 + 2);
    const id = 'light-d' + d + '-v' + block + '-';
    pages.push({
      name: left.name + ' & ' + right.name,
      kind: 'Street ' + (block + 1),
      plates: {
        Noon: embed(id + 'clear-noon-q2'),
        Night: embed(id + 'clear-night-q2'),
        Storm: embed(id + 'storm-night-q2'),
        Snow: embed(id + 'snow-dusk-q2'),
      },
    });
  }
  const deck = 'light-d' + d + '-v3-clear-';
  pages.push({
    name: 'Relay terrace',
    kind: 'Public deck',
    plates: {
      Noon: embed(deck + 'noon-q2'),
      Night: embed(deck + 'night-q2'),
      Snow: embed('light-d' + d + '-v3-snow-dusk-q2'),
    },
  });
  for (const site of sites.slice(d * 6, 6 * d + 6)) {
    for (const up of [false, true]) {
      const room = site.door + (up ? 7 : 0);
      const noon = 'd' + d + (up ? '-upper' : '-door') + site.door;
      const night = 'floor-d' + d + '-r' + room + '-night-q2';
      pages.push({
        name: up ? site.upper : site.name,
        kind: up ? '2F' : '1F',
        caption: up ? site.upperStory : site.groundStory,
        plates: { Noon: embed(noon), Night: embed(night) },
      });
    }
  }
  chapters.push({ name: districts[d].name, pages });
}
const rivals = json('data/bellwake.json');
const bay = (names) =>
  Object.fromEntries(names.map((label) => [label, embed('bellwake-' + label.toLowerCase())]));
chapters.push({
  name: 'Bellwake Bay',
  pages: [
    { name: 'The ferry and deck', kind: 'Old Harbor', plates: bay(['Ferry', 'Clear', 'Rain', 'Snow']) },
    { name: 'Match the cue', kind: 'Sparring', plates: bay(['Strike', 'Guard', 'Dodge']) },
    { name: 'Bout results', kind: 'Sparring', plates: bay(['Hit', 'Miss', 'Won', 'Lost']) },
    ...rivals.map((r, i) => ({
      name: r.name,
      kind: r.group,
      plates: { Meet: embed('bellwake-rival-' + String(i).padStart(2, '0')) },
    })),
  ],
});
const ui = Object.keys(audit).filter((t) => /^ui-|^crowd-/.test(t));
chapters.push({
  name: 'Interface',
  pages: ui.map((t) => ({
    name: t
      .replace(/^ui-/, '')
      .split('-')
      .map((w) => w.charAt(0).toUpperCase() + w.slice(1))
      .join(' '),
    kind: t.startsWith('ui') ? 'UI' : '16P',
    plates: { View: embed(t) },
  })),
});
const template = readFileSync('tools/review.html', 'utf8');
mkdirSync('dist', { recursive: true });
writeFileSync(
  'dist/NeonHarbor-Visual-Review.html',
  template.replace('/* CAPTURES */', () => JSON.stringify({ chapters, images }).replaceAll('<', '\\u003c')),
);
console.log(Object.keys(images).length + ' native captures embedded');
