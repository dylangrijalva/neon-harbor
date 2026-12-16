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
const allSprites = yyp.resources.map((r) => r.id).filter((r) => r.path.startsWith('sprites/'));
const sprites = allSprites.filter((sp) => !sp.name.startsWith('spr_room_'));
const roomSprites = allSprites.filter((sp) => sp.name.startsWith('spr_room_'));
const dimensions = {
  bellwake: [480, 270],
  bellwake_cast: [544, 120],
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

test('backgrounds keep contiguous pixel clusters across every environment sheet', () => {
  // Count isolated dots only inside the image. Single-pixel highlights
  // are intentional, but a grain pass across the entire sheet breaks up
  // the otherwise solid walls, paving and shadows. Current peak is 2.82%.
  for (const tiles of tilesets) {
    const key = artKey(tiles.spriteId.name);
    const { data, width, height } = PNG.sync.read(readFileSync('art/' + key + '.png'));
    const rgb = new Uint32Array(data.buffer, data.byteOffset, width * height);
    let singles = 0;
    for (let y = 1; y < height - 1; y++) {
      for (let x = 1; x < width - 1; x++) {
        const i = y * width + x;
        const c = rgb[i];
        if (c !== rgb[i - 1] && c !== rgb[i + 1] && c !== rgb[i - width] && c !== rgb[i + width]) singles++;
      }
    }
    const share = singles / ((width - 2) * (height - 2));
    assert.ok(share < 0.04, key + ' has ' + (100 * share).toFixed(2) + '% isolated pixels');
  }
});

test('placeable objects have editable, palette-safe frames for their Room Editor poses', () => {
  const placed = new Set(
    yyp.RoomOrderNodes.flatMap(({ roomId }) =>
      resource(roomId.path).layers.flatMap((layer) => (layer.instances || []).map((i) => i.objectId.path)),
    ),
  );
  const previews = new Set(
    [...placed].map((path) => resource(path).spriteId?.name).filter((name) => name?.startsWith('spr_room_')),
  );
  assert.deepEqual([...previews].sort(), roomSprites.map((s) => s.name).sort());
  for (const sp of roomSprites) {
    const sprite = resource(sp.path);
    assert.equal(sprite.sequence.length, sprite.frames.length);
    assert.equal(sprite.edgeFiltering, false);
    const keys = sprite.sequence.tracks[0].keyframes.Keyframes;
    for (const [index, frame] of sprite.frames.entries()) {
      assert.equal(keys[index].Channels[0].Id.name, frame.name);
      const base = 'sprites/' + sp.name + '/';
      const image = readFileSync(base + frame.name + '.png');
      assert.ok(
        image.equals(readFileSync(base + 'layers/' + frame.name + '/' + sprite.layers[0].name + '.png')),
      );
      const { width, height, data } = PNG.sync.read(image);
      assert.deepEqual([width, height], [sprite.width, sprite.height]);
      let pixels = 0;
      for (let i = 0; i < data.length; i += 4) {
        if (!data[i + 3]) continue;
        pixels++;
        const rgb = data.readUInt32BE(i) >>> 8;
        if (!palette.has(rgb)) assert.fail(sp.name + ' frame ' + index + ' off palette ' + rgb.toString(16));
      }
      assert.ok(pixels, sp.name + ' frame ' + index);
    }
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
  assert.equal(tilesets.length, 27);
  const rooms = yyp.RoomOrderNodes.map(({ roomId }) => resource(roomId.path));
  const referenced = new Set(
    rooms.flatMap((room) => room.layers.filter((l) => l.tilesetId).map((l) => l.tilesetId.name)),
  );
  assert.deepEqual([...referenced].sort(), tilesets.map((t) => t.name).sort());
  for (const tiles of tilesets) {
    assert.equal(resource(tiles.spriteId.path).textureGroupId.name, tiles.textureGroupId.name);
    used.add(tiles.spriteId.name);
  }
  assert.deepEqual([...used].sort(), sprites.map((r) => r.name).sort());
  const groups = yyp.TextureGroups.filter((g) => g.loadType === 'dynamicgroup').map((g) => g.name);
  const names = [
    'Bellwake',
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

test('every Bellwake opponent has three distinct poses and a matching editor sprite', () => {
  const poses = PNG.sync.read(readFileSync('art/bellwake_cast.png'));
  const preview = resource('sprites/spr_room_bellwake_challenger/spr_room_bellwake_challenger.yy');
  const hashes = new Set();
  for (const [index, frame] of preview.frames.entries()) {
    const idle = PNG.sync.read(readFileSync('sprites/spr_room_bellwake_challenger/' + frame.name + '.png'));
    for (let row = 0; row < 3; row++) {
      const crop = new PNG({ width: 32, height: 40 });
      PNG.bitblt(poses, crop, index * 32, row * 40, 32, 40, 0, 0);
      if (row === 0) assert.ok(crop.data.equals(idle.data), 'idle pose ' + index);
      assert.ok(crop.data.some((value, n) => n % 4 === 3 && value > 0));
      hashes.add(createHash('sha256').update(crop.data).digest('hex'));
    }
  }
  assert.equal(hashes.size, 51);
});
