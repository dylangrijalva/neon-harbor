// Export just the checked-in Room Editor data and its referenced PNGs.
// No network access or local server is needed to browse the resulting file.
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname } from 'node:path';
import { readResource, tileCells } from './room-data.mjs';

const manifest = readResource('Eastward-Multiplayer.yyp');
const buildings = readResource('data/buildings.json');
const districts = readResource('data/world.json');
const images = {};
const cache = new Map();
function load(path) {
  if (!cache.has(path)) cache.set(path, readResource(path));
  return cache.get(path);
}
function embed(path) {
  images[path] ??= readFileSync(path).toString('base64');
  return path;
}
function placement(item) {
  const object = load(item.objectId.path);
  if (!object.spriteId) return null;
  const sprite = load(object.spriteId.path);
  const frame = sprite.frames[item.imageIndex];
  const png = embed(dirname(object.spriteId.path) + '/' + frame.name + '.png');
  const { xorigin, yorigin } = sprite.sequence;
  const { x, y, scaleX, scaleY, rotation, imageIndex, name } = item;
  return { name, object: object.name, png, x, y, scaleX, scaleY, rotation, imageIndex, xorigin, yorigin };
}
function layerData(layer) {
  const { name, visible } = layer;
  if (layer.tilesetId) {
    const bank = load(layer.tilesetId.path);
    const png = embed(dirname(layer.tilesetId.path) + '/output_tileset.png');
    const { tileWidth, tileHeight, out_columns } = bank;
    return {
      name,
      visible,
      png,
      tileWidth,
      tileHeight,
      out_columns,
      cells: tileCells(layer.tiles),
      across: layer.tiles.SerialiseWidth,
      x: layer.x,
      y: layer.y,
      bank: bank.name,
    };
  }
  return { name, visible, objects: (layer.instances || []).map(placement).filter(Boolean) };
}

const rooms = manifest.RoomOrderNodes.filter(({ roomId }) => roomId.name !== 'rm_neon_harbor').map(
  ({ roomId }) => {
    const room = load(roomId.path);
    const district = room.parent.name;
    const d = districts.findIndex((place) => place.name === district);
    const address = room.name.match(/_(\d\d)_([12])f_/);
    let title = room.name.endsWith('_street') ? 'Street' : 'Terrace';
    if (room.name.endsWith('_bellwake_bay')) title = 'Bellwake Bay';
    if (address) {
      const site = buildings[d * 6 + Number(address[1]) - 1];
      title = address[1] + ' · ' + address[2] + 'F · ' + (address[2] === '1' ? site.name : site.upper);
    }
    const { Width: width, Height: height } = room.roomSettings;
    return { name: room.name, district, title, width, height, layers: room.layers.map(layerData) };
  },
);
const data = JSON.stringify({ rooms, images }).replaceAll('<', '\\u003c');
const html = readFileSync('tools/room-inspector.html', 'utf8').replace('/* ROOM_DATA */', () => data);
mkdirSync('dist', { recursive: true });
const output = 'dist/NeonHarbor-Rooms.html';
writeFileSync(output, html);
console.log('Wrote ' + rooms.length + ' rooms to ' + output);
