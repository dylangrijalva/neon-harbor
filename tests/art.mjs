// Check the editable masters *and* the sprites actually used by GameMaker.
// Run with node --test tests/art.mjs after npm run resources.
import assert from 'node:assert/strict';
import { globSync, readFileSync } from 'node:fs';
import { test } from 'node:test';
import { PNG } from 'pngjs';
import { swatches } from '../tools/palette.mjs';

const palette = new Set(swatches.map((x) => parseInt(x.slice(1), 16)));
// GameMaker permits trailing commas after resource fields and array entries.
const resource = (path) => JSON.parse(readFileSync(path, 'utf8').replace(/,(?=\s*[}\]])/g, ''));
const yyp = resource('Eastward-Multiplayer.yyp');
const sprites = yyp.resources.map((r) => r.id).filter((r) => r.path.startsWith('sprites/'));
const dimensions = {
  block61: [480, 320],
  paving: [480, 1168],
  roofs: [1440, 1024],
  ink: [512, 512],
  actors_head: [1536, 840],
  actors_legs: [1536, 240],
  actors_body: [1536, 924],
  details: [768, 1908],
  props: [1536, 1024],
  cast: [576, 1536],
  life: [1024, 216],
};
for (const id of 'abcdefghijklm') dimensions['sheet' + id] = [960, id <= 'f' ? 640 : 540];

test('native grid and frame copies match the registered GameMaker layers', () => {
  const files = globSync('art/*.png').sort();
  const registered = sprites.map((sp) => 'art/' + sp.name.slice(4) + '.png').sort();
  assert.deepEqual(registered, files);
  for (const key of Object.keys(dimensions)) assert.ok(files.includes('art/' + key + '.png'), key);
  assert.ok(files.includes('art/type.png'));
  for (const sp of sprites) {
    const key = sp.name.slice(4);
    const bytes = readFileSync('art/' + key + '.png');
    const meta = resource(sp.path);
    const { width, height, data } = PNG.sync.read(bytes);
    assert.deepEqual([width, height], [meta.width, meta.height], key);
    if (key in dimensions) assert.deepEqual([width, height], dimensions[key], key);
    assert.equal(meta.edgeFiltering, false, sp.name);
    const dir = 'sprites/' + sp.name;
    const copies = globSync(dir + '/**/*.png');
    assert.equal(copies.length, 2, key);
    for (const path of copies) assert.ok(readFileSync(path).equals(bytes), path + ' out of date');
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
