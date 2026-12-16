// Shared by the fast palette test and the full native artwork inventory.
import assert from 'node:assert/strict';
import { globSync, readFileSync } from 'node:fs';
import { PNG } from 'pngjs';

const resource = (path) => JSON.parse(readFileSync(path, 'utf8').replace(/,(?=\s*[}\]])/g, ''));
export const spriteNames = resource('data/resource-names.json').sprites;
const artKeys = new Map(Object.entries(spriteNames).map(([key, name]) => [name, key]));
export const artKey = (name) => artKeys.get(name);
const project = resource('Eastward-Multiplayer.yyp');
export const tilesets = project.resources
  .filter(({ id }) => id.path.startsWith('tilesets/'))
  .map(({ id }) => resource(id.path));

export function checkCopies(key, master) {
  const name = spriteNames[key];
  const copies = globSync('sprites/' + name + '/**/*.png');
  assert.equal(copies.length, 2, name);
  const tiles = tilesets.find((t) => t.spriteId.name === name);
  if (!tiles) {
    for (const path of copies) assert.ok(readFileSync(path).equals(master), path + ' out of date');
    return 0;
  }
  // Both editable layers and the compiled image must retain every source
  // pixel below the reserved blank row. Compression can differ.
  const source = PNG.sync.read(master);
  const padding = tiles.tileHeight * source.width * 4;
  const expected = Buffer.concat([Buffer.alloc(padding), source.data]);
  const packed = 'tilesets/' + tiles.name + '/output_tileset.png';
  const bytes = readFileSync(packed);
  const sheet = PNG.sync.read(bytes);
  assert.equal(sheet.width, source.width);
  assert.equal(sheet.height, source.height + tiles.tileHeight);
  assert.ok(sheet.data.equals(expected), packed);
  assert.equal(tiles.out_columns, sheet.width / tiles.tileWidth);
  assert.equal(tiles.tile_count, tiles.out_columns * (sheet.height / tiles.tileHeight));
  assert.equal(tiles.$GMTileSet, 'v1');
  for (const path of copies) assert.ok(readFileSync(path).equals(bytes), path + ' out of date');
  return tiles.tileHeight;
}
