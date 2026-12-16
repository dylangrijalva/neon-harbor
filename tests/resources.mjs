// Asset identifiers form a public boundary between generated files, the IDE,
// hand-written scripts and the command-line build.
import assert from 'node:assert/strict';
import { existsSync, globSync, readFileSync } from 'node:fs';
import { test } from 'node:test';
import { source } from './gml.mjs';
import { readResource as resource, tileCells } from '../tools/room-data.mjs';

const read = (path) => readFileSync(path, 'utf8');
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
});

test('only startup creates the persistent controller and each destination owns its instances', () => {
  const order = project.RoomOrderNodes.map(({ roomId }) => roomId);
  assert.equal(order[0].name, 'rm_neon_harbor');
  assert.equal(order.length, 114);
  assert.equal(new Set(order.map((r) => r.name)).size, 114);
  const controller = resource('objects/obj_game_controller/obj_game_controller.yy');
  assert.equal(controller.persistent, true);
  assert.ok(controller.eventList.some((event) => event.eventType === 7 && event.eventNum === 4));
  const objects = new Map(
    resources.filter(({ path }) => path.startsWith('objects/')).map(({ path }) => [path, resource(path)]),
  );
  const folders = new Set(project.Folders.map((f) => f.folderPath));
  for (const roomId of order) {
    const room = resource(roomId.path);
    assert.equal(room.name, roomId.name);
    assert.ok(folders.has(room.parent.path), room.name);
    const instances = room.layers.flatMap((layer) => layer.instances || []);
    const names = instances.map((i) => i.name);
    assert.equal(new Set(names).size, instances.length, room.name);
    assert.deepEqual(room.instanceCreationOrder.map((i) => i.name).sort(), names.sort(), room.name);
    assert.ok(
      room.instanceCreationOrder.every((i) => i.path === roomId.path),
      room.name,
    );
    const count = (kind) => instances.filter((i) => i.objectId.name === kind).length;
    if (roomId === order[0]) {
      assert.equal(count('obj_game_controller'), 1);
      continue;
    }
    assert.equal(count('obj_game_controller'), 0);
    assert.equal(count('obj_player_spawn'), 1, room.name);
    assert.ok(count('obj_collision_footprint') > 0, room.name);
    assert.ok(
      room.layers.some((l) => l.name === 'Residents' && l.instances.length),
      room.name,
    );
    assert.ok(
      room.layers.some((l) => l.name === 'Scenery' && l.tilesetId),
      room.name,
    );
    if (room.name.endsWith('_street')) assert.equal(count('obj_street_door'), 6, room.name);
    for (const item of instances) {
      const obj = objects.get(item.objectId.path);
      assert.equal(obj.name, item.objectId.name);
      assert.equal(obj.persistent, false);
      if (obj.parentObjectId?.name !== 'obj_room_placement') continue;
      const sprite = resource(obj.spriteId.path);
      assert.ok(item.imageIndex >= 0 && item.imageIndex < sprite.frames.length, room.name + ' ' + obj.name);
    }
  }
});

test('the generated collision layouts and room directory match the gameplay addresses', () => {
  const game = Object.fromEntries(
    project.RoomOrderNodes.map(({ roomId }) => [roomId.name, resource(roomId.path)]),
  );
  source('city_data').runInNewContext(game);
  assert.deepEqual(JSON.parse(JSON.stringify(game.nh_tile_layouts())), resource('data/tilemaps.json'));
  const pages = game.nh_room_directory();
  const names = resource('data/resource-names.json').sprites;
  const districts = resource('data/world.json');
  assert.equal(pages.length, districts.length);
  for (const [d, rooms] of pages.entries()) {
    assert.equal(rooms.length, d === 3 ? 15 : 14);
    for (const [slot, room] of rooms.entries()) {
      const inside = slot - 1;
      assert.equal(room.parent.name, districts[d].name);
      if (inside !== -1 && inside !== 6 && inside !== 13) {
        const door = String((inside % 7) + 1).padStart(2, '0');
        assert.ok(room.name.includes('_' + door + (inside >= 7 ? '_2f_' : '_1f_')), room.name);
      }
      const key =
        inside === 13
          ? 'bellwake'
          : inside === 6
            ? d < 4
              ? 'sheetj'
              : 'sheetk'
            : (inside < 0 ? 'quay' : inside >= 7 ? 'loft' : 'floor') + d;
      const tiles = room.layers.find((l) => l.name === 'Scenery').tilesetId;
      assert.equal(resource(tiles.path).spriteId.name, names[key]);
    }
  }
});

test('repainted room data keeps literal cells, runs and mirrored tiles', () => {
  const mirrored = (1 << 28) | 33;
  const expanded = [0, 0, 0, 32, mirrored, 34, 34];
  assert.deepEqual(tileCells({ TileCompressedData: [-3, 0, 2, 32, mirrored, -2, 34] }), expanded);
  assert.deepEqual(tileCells({ TileSerialiseData: expanded }), expanded);
});

test('Bellwake encounter slots, ferry and placed challengers match the host data', () => {
  const layout = (name) => resource('rooms/' + name + '/' + name + '.yy');
  const placed = (room, kind) =>
    room.layers.flatMap((layer) => layer.instances || []).filter((item) => item.objectId.name === kind);
  const game = {};
  source('city_data', ['bellwake_cast']).runInNewContext(game);
  const roster = resource('data/bellwake.json');
  assert.deepEqual(JSON.parse(JSON.stringify(game.nh_bellwake_cast())), roster);
  const marker = placed(layout('rm_old_harbor_street'), 'obj_bellwake_ferry');
  assert.deepEqual(
    marker.map(({ x, y }) => [x, y]),
    [[840, 272]],
  );
  const bay = layout('rm_old_harbor_bellwake_bay');
  const deck = placed(bay, 'obj_bellwake_challenger').sort((a, b) => a.imageIndex - b.imageIndex);
  assert.equal(deck.length, 17);
  assert.deepEqual(
    placed(bay, 'obj_player_spawn').map(({ x, y }) => [x, y]),
    [[240, 237]],
  );
  for (const [index, rival] of roster.entries()) {
    assert.equal(deck[index].imageIndex, index);
    assert.deepEqual([deck[index].x, deck[index].y], [rival.x, rival.y], rival.name);
    assert.ok(rival.line.trim().length > 0);
    assert.equal(rival.group, index < 10 ? 'Tide Choir' : index < 13 ? 'Lantern Admiral' : 'Sea Emperor');
  }
});
