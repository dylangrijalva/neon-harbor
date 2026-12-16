// Asset identifiers form a public boundary between generated files, the IDE,
// hand-written scripts and the command-line build.
import assert from 'node:assert/strict';
import { existsSync, globSync, readFileSync } from 'node:fs';
import { test } from 'node:test';
import { source } from './gml.mjs';

const read = (path) => readFileSync(path, 'utf8');
const resource = (path) => JSON.parse(read(path).replace(/,(?=\s*[}\]])/g, ''));
const project = resource('Eastward-Multiplayer.yyp');
const resources = project.resources.map(({ id }) => id);
const prefixes = {
  objects: 'obj',
  rooms: 'rm',
  scripts: 'scr',
  shaders: 'sh',
  sprites: 'spr',
  sounds: 'snd',
  tilesets: 'tiles',
};

test('resource IDs, source paths, IDE names and room references agree', () => {
  const names = new Set();
  for (const { name, path } of resources) {
    const folder = path.split('/')[0];
    assert.match(name, new RegExp('^' + prefixes[folder] + '_[a-z][a-z0-9_]+$'));
    assert.ok(!names.has(name), name);
    names.add(name);
    assert.equal(path, [folder, name, name + '.yy'].join('/'));
    const meta = resource(path);
    assert.equal(meta.name, name, path);
    assert.equal(meta['%Name'], name, path);
    if (folder === 'scripts') assert.ok(existsSync(path.replace(/\.yy$/, '.gml')), path);
    if (folder === 'sounds') assert.ok(existsSync('sounds/' + name + '/' + meta.soundFile), path);
  }
  const registered = new Set(resources.map(({ path }) => path));
  for (const folder of Object.keys(prefixes)) {
    for (const path of globSync(folder + '/*/*.yy')) assert.ok(registered.has(path), path);
  }
  for (const path of globSync('{objects,scripts}/*/*.gml')) {
    for (const [name] of read(path).matchAll(/\b(?:spr|snd|sh|tiles|obj|rm)_\w+\b/g)) {
      assert.ok(names.has(name), name + ' in ' + path);
    }
  }
  for (const { roomId } of project.RoomOrderNodes) {
    const room = resource(roomId.path);
    assert.equal(room.name, roomId.name);
    const instances = room.layers.flatMap((layer) => layer.instances || []);
    assert.ok(instances.some((instance) => instance.objectId.name === 'obj_game_controller'));
    for (const instance of instances) assert.ok(registered.has(instance.objectId.path));
  }
});

test('the generated collision layouts and page assignments match the editable data', () => {
  const tiles = resources.filter(({ path }) => path.startsWith('tilesets/'));
  const game = Object.fromEntries(tiles.map(({ name }) => [name, name]));
  source('city_data').runInNewContext(game);
  assert.deepEqual(JSON.parse(JSON.stringify(game.nh_tile_layouts())), resource('data/tilemaps.json'));
  const pages = [...game.nh_tileset_pages()];
  assert.deepEqual(
    pages.map((p) => p.length),
    [8, 8, 8, 2],
  );
  const names = resource('data/resource-names.json').sprites;
  const banks = ['quay', 'floor', 'loft', 'sheet'];
  for (const [index, bank] of banks.entries()) {
    for (const [page, id] of pages[index].entries()) {
      const key = bank + (index === 3 ? ['j', 'k'][page] : page);
      const descriptor = resource(tiles.find((t) => t.name === id).path);
      assert.equal(descriptor.spriteId.name, names[key]);
    }
  }
});
