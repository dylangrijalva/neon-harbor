// Check the editable masters *and* the sprites actually used by GameMaker.
// Run with node --test tests/art.mjs after npm run resources.
import assert from 'node:assert/strict';
import { existsSync, globSync, readFileSync } from 'node:fs';
import { createHash } from 'node:crypto';
import { test } from 'node:test';
import { PNG } from 'pngjs';
import { artKey, checkCopies, tilesets } from '../tools/registered-art.mjs';
import { swatches } from '../tools/palette.mjs';

const palette = new Set(swatches.map((x) => parseInt(x.slice(1), 16)));
// GameMaker permits trailing commas after resource fields and array entries.
const resource = (path) => JSON.parse(readFileSync(path, 'utf8').replace(/,(?=\s*[}\]])/g, ''));
const yyp = resource('Eastward-Multiplayer.yyp');
const sprites = yyp.resources.map((r) => r.id).filter((r) => r.path.startsWith('sprites/'));
const dimensions = {
  weather: [192, 288],
  verge: [1440, 768],
  train: [282, 37],
  interface: [512, 560],
  sheetj: [960, 540],
  sheetk: [960, 540],
  ink: [512, 512],
  type: [192, 1488],
  actors_head: [1536, 840],
  actors_legs: [1536, 240],
  actors_body: [1536, 924],
  details: [768, 1908],
  props: [1536, 1024],
  cast: [576, 1536],
  life: [1024, 216],
};
for (let d = 0; d < 8; d++) {
  dimensions['quay' + d] = [1440, 320];
  dimensions['floor' + d] = dimensions['loft' + d] = [1440, 540];
}

test('native grid and frame copies match the registered GameMaker layers', () => {
  const files = globSync('art/*.png').sort();
  const registered = sprites.map((sp) => 'art/' + artKey(sp.name) + '.png').sort();
  assert.deepEqual(registered, files);
  for (const key of Object.keys(dimensions)) assert.ok(files.includes('art/' + key + '.png'), key);
  assert.ok(files.includes('art/type.png'));
  for (const sp of sprites) {
    const key = artKey(sp.name);
    const bytes = readFileSync('art/' + key + '.png');
    const meta = resource(sp.path);
    const { width, height, data } = PNG.sync.read(bytes);
    const reserved = checkCopies(key, bytes);
    assert.deepEqual([width, height + reserved], [meta.width, meta.height], key);
    if (key in dimensions) assert.deepEqual([width, height], dimensions[key], key);
    assert.equal(meta.edgeFiltering, false, sp.name);
    let visible = 0;
    for (let i = 0; i < data.length; i += 4) {
      if (!data[i + 3]) continue;
      ++visible;
      const color = data.readUInt32BE(i) >>> 8;
      if (!palette.has(color))
        assert.fail(key + ' off palette at ' + ((i / 4) % width) + ',' + Math.floor(i / 4 / width));
    }
    assert.ok(visible > 0, key + ' is empty');
  }
});

test('every master color round-trips through the native lookup table', () => {
  const { data } = PNG.sync.read(readFileSync('art/ink.png'));
  for (const hex of swatches) {
    const [r, g, b] = [...Buffer.from(hex.slice(1), 'hex')].map((v) => Math.round((v * 63) / 255));
    const offset = 4 * ((Math.floor(b / 8) * 64 + g) * 512 + (b % 8) * 64 + r);
    assert.equal(data.readUInt32BE(offset) >>> 8, parseInt(hex.slice(1), 16), hex);
  }
});

test('handwritten GML uses approved swatches and nearest sampling', () => {
  for (const file of globSync('{objects,scripts}/*/*.gml')) {
    const code = readFileSync(file, 'utf8');
    assert.doesNotMatch(code, /gpu_set_texfilter\s*\(\s*(true|1)\s*\)/, file);
    for (const [hex] of code.matchAll(/#[a-f0-9]{6}\b/gi))
      assert.ok(palette.has(parseInt(hex.slice(1), 16)), file + ' ' + hex);
  }
});

test('the Mac station sign and railcar icon use the same master swatches', () => {
  for (const path of ['tools/Harbor.swift', 'tools/app.sh']) {
    const code = readFileSync(path, 'utf8');
    const colors = Array.from(code.matchAll(/\b0x([\da-f]{6})\b/gi), ([, hex]) => hex);
    assert.ok(colors.length > 5, path);
    for (const hex of colors) assert.ok(palette.has(parseInt(hex, 16)), path + ' ' + hex);
  }
});

test('each address has a unique street, ground floor and upper room on the native grid', () => {
  const sites = JSON.parse(readFileSync('data/buildings.json'));
  const plans = JSON.parse(readFileSync('data/frontages.json'));
  const seen = new Map();
  function distinct(canvas, x, y, w, h, label) {
    const hash = createHash('sha256');
    for (let row = y; row < y + h; row++) {
      const start = (row * canvas.width + x) * 4;
      const slice = canvas.data.subarray(start, start + w * 4);
      for (let k = 3; k < slice.length; k += 4) if (slice[k] !== 255) assert.fail('open pixel in ' + label);
      hash.update(slice);
    }
    const id = hash.digest('hex');
    assert.ok(!seen.has(id), label + ' duplicates ' + seen.get(id));
    seen.set(id, label);
  }
  for (let d = 0; d < 8; d++) {
    for (const type of ['floor', 'loft', 'quay']) {
      const sheet = PNG.sync.read(readFileSync('art/' + type + d + '.png'));
      for (let n = 0; n < 6; n++) {
        const site = sites[6 * d + n];
        assert.deepEqual([site.d, site.door], [d, n]);
        const label = type + ' ' + site.name;
        if (type === 'quay') {
          const [left, right, eave] = plans[d][n];
          assert.ok(left > 35 && right > 35 && left < 120 && right < 120 && eave >= 70 && eave <= 112, label);
          distinct(sheet, n * 240, 0, 240, 320, label);
        } else distinct(sheet, (n % 3) * 480, Math.floor(n / 3) * 270, 480, 270, label);
      }
    }
  }
  for (const deck of ['j', 'k']) {
    const image = PNG.sync.read(readFileSync('art/sheet' + deck + '.png'));
    for (let n = 0; n < 4; n++)
      distinct(image, (n % 2) * 480, Math.floor(n / 2) * 270, 480, 270, 'terrace ' + deck + n);
  }
  assert.equal(seen.size, 152);
});

test('the runtime references every registered sheet and no retired sprite', () => {
  const sources = globSync('{objects,scripts}/*/*.gml')
    .map((file) => readFileSync(file, 'utf8'))
    .join('\n');
  const used = new Set(sources.match(/\bspr_\w+\b/g));
  assert.equal(tilesets.length, 26);
  const referenced = new Set(sources.match(/\btiles_\w+\b/g));
  assert.deepEqual([...referenced].sort(), tilesets.map((t) => t.name).sort());
  for (const tiles of tilesets) {
    assert.equal(resource(tiles.spriteId.path).textureGroupId.name, tiles.textureGroupId.name);
    used.add(tiles.spriteId.name);
  }
  assert.deepEqual([...used].sort(), sprites.map((r) => r.name).sort());
  const groups = yyp.TextureGroups.filter((g) => g.loadType === 'dynamicgroup').map((g) => g.name);
  const names = [
    'Atlas9',
    'Atlas10',
    ...['Quay', 'Floor', 'Loft'].flatMap((prefix) => Array.from({ length: 8 }, (_, i) => prefix + i)),
  ];
  assert.deepEqual(groups.sort(), names.sort());
  for (const sp of sprites) {
    const meta = resource(sp.path),
      tag = artKey(sp.name);
    if (/^(quay|floor|loft)/.test(tag))
      assert.equal(meta.textureGroupId.name, tag[0].toUpperCase() + tag.slice(1));
  }
});

test('all visible sheets have replaced the original masters, except the color cube', () => {
  const before = JSON.parse(readFileSync('documentation/visual-baseline.json')).masters;
  const previous = new Set(Object.values(before).map((e) => e.sha));
  for (const file of globSync('art/*.png')) {
    const hash = createHash('sha256').update(readFileSync(file)).digest('hex');
    assert.equal(previous.has(hash), file === 'art/ink.png', file);
  }
  for (const file in before) {
    if (file === 'art/ink.png') continue;
    if (
      ![
        'actors_head',
        'actors_body',
        'actors_legs',
        'cast',
        'sheetj',
        'sheetk',
        'type',
        'props',
        'life',
        'details',
      ].includes(file.slice(4, -4))
    ) {
      assert.equal(existsSync(file), false, file);
      assert.equal(existsSync('sprites/spr_' + file.slice(4, -4)), false, file);
    }
  }
});
