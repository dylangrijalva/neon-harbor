// Write the evidence tables only after the complete native run. Keep prior
// source hashes separate so tests can detect accidentally restored artwork.
import { createHash } from 'node:crypto';
import assert from 'node:assert/strict';
import { readFileSync, writeFileSync, globSync } from 'node:fs';
import { checkCopies } from './registered-art.mjs';
import { readResource } from './room-data.mjs';
import { PNG } from 'pngjs';

const read = (name) => readFileSync(name, 'utf8');
const json = (name) => JSON.parse(read(name));
const digest = (b) => createHash('sha256').update(b).digest('hex');
const short = (b) => digest(b).slice(0, 12);
const { masters, drawing } = json('documentation/visual-baseline.json');
const sites = json('data/buildings.json');
const frontages = json('data/frontages.json');
const places = json('data/world.json');
const folder = process.argv[2] || '.build/visual-redraw';
const audit = json(folder + '/audit.json');
const cases = Object.keys(audit);
const ui = cases.filter((t) => t.startsWith('ui-'));
assert.ok(
  cases.length >= 5215 && ui.length >= 45 && audit['light-d7-v3-snow-dusk-q2'],
  'Use the full gallery',
);
assert.ok(
  cases.every((key) => audit[key].outside === 0),
  'Off-palette pixels',
);
const vm = digest(readFileSync('dist/NeonHarbor.vm.zip'));
const baseline = new Set(Object.values(masters).map((m) => m.sha));
const items = globSync('art/*.png').sort();
const inventory = [];
function line(s = '') {
  inventory.push(s);
}
function table(headers) {
  line('| ' + headers.join(' | ') + ' |');
  line('| ' + headers.map(() => '---').join(' | ') + ' |');
}
function row(...cells) {
  line('| ' + cells.join(' | ') + ' |');
}
const info = {
  bellwake: ['bellwake.py', 'Bellwake Bay, sparring compass, harbor, rigging and gangplank'],
  bellwake_cast: ['bellwake_cast.py', 'Seventeen original challengers in three poses each'],
  actors_legs: ['actors.py', 'Legs, soles, stepping, sitting and dance poses'],
  actors_body: ['actors.py', 'Torsos, sleeves, hands, equipment and gestures'],
  actors_head: ['actors.py', 'Faces, expressions, hair and accessories'],
  cast: ['cast.py', 'Carried items, clothing details and weather poses'],
  details: ['details.py', '16 animation strips in 59 size rows, eight frames per row'],
  props: [
    'streetside.mjs',
    'Benches, street lights, fence spans, reeds, fans, cats, birds, vehicles, plaques and suspended spans',
  ],
  life: ['life.py', '16 stairs, eight cabinets, ten objects, three signals, two notes, eight canopies'],
  interface: [
    'interface.mjs',
    'Panels, title, pass, train, skyline, route map, 41 pictograms, cursor and menu states',
  ],
  ink: ['palette.mjs', 'Unchanged 64³ lookup for the 256 approved swatches'],
  type: [
    'lettering.py',
    'Custom alphabet, numerals, punctuation and accented characters with Tiny5 fallback',
  ],
  train: ['streets.mjs', 'Three-car station window animation'],
  verge: [
    'streets.mjs',
    'Eight foreground strips for locally faded foliage, trusses, pipes and mooring posts',
  ],
  weather: [
    'streetside.mjs',
    'Nine eight-cell rows for pickups, lanterns, leaves, rain, splashes, steam, motes, snowflakes and drifts',
  ],
  sheetj: ['terraces.py', 'Lantern Market through Old Harbor, four terraces'],
  sheetk: ['terraces.py', 'Underground City through Sky District, four terraces'],
};
for (let d = 0; d < 8; d++) {
  const title = places[d].name;
  info['quay' + d] = ['streets.mjs', title + ', skyline, alleys, roofs, six facades, doors, paving and curb'];
  info['floor' + d] = ['ground.mjs', title + ', six separate ground floors'];
  info['loft' + d] = ['lofts.py', title + ', six separate upstairs rooms'];
}
line('# Visual inventory');
line();
line(
  'The [starting register](visual-baseline.json) records ' +
    Object.keys(masters).length +
    ' source textures and ' +
    Object.keys(drawing).length +
    ' drawing functions or events before the replacement. The current build contains ' +
    items.length +
    ' masters. Each visible source has new artwork. The lookup table retains the approved swatches.',
);
line();
line(
  'The native run recorded ' +
    cases.length.toLocaleString('en-US') +
    ' frames at 480 × 270, including ' +
    ui.length +
    ' interface states. No captured pixel fell outside the [palette](../art/palette.hex). The tables identify captures by their filenames in the local gallery. Image and frame identifiers below are SHA-256 prefixes. File hashes use PNG bytes. Frame hashes use decoded RGB.',
);
line();
line('GameMaker VM SHA-256 `' + vm + '`');
line();
line('## Room Editor layouts');
line();
const project = readResource('Eastward-Multiplayer.yyp');
const layouts = project.RoomOrderNodes.filter(({ roomId }) => roomId.name !== 'rm_neon_harbor').map(
  ({ roomId }) => readResource(roomId.path),
);
const placements = (room) => room.layers.flatMap((layer) => layer.instances || []);
const objects = new Set(layouts.flatMap(placements).map((i) => i.objectId.path));
const frames = [...objects].reduce(
  (total, path) => total + readResource(readResource(path).spriteId.path).frames.length,
  0,
);
line(
  'The [room directory](../rooms/) contains ' +
    layouts.length +
    ' playable rooms with ' +
    layouts.flatMap(placements).length.toLocaleString('en-US') +
    ' placed instances. ' +
    objects.size +
    ' object types use ' +
    frames +
    ' selectable sprite frames. The startup controller lives in a separate room. [Inspect and edit the layouts](../DEVELOPING.md#inspect-and-edit-a-room).',
);
line();
table(['District', 'Street', 'Terrace', 'Ground floors', 'Upstairs', 'Instances', 'Collision guides']);
for (const { name } of places) {
  const group = layouts.filter((room) => room.parent.name === name);
  const kind = (suffix) => group.filter((r) => r.name.endsWith(suffix));
  const link = (suffix) => '[Open](../rooms/' + kind(suffix)[0].name + '/)';
  const items = group.flatMap(placements);
  row(
    name,
    link('_street'),
    link('_terrace'),
    group.filter((r) => r.name.includes('_1f_')).length,
    group.filter((r) => r.name.includes('_2f_')).length,
    items.length,
    items.filter((i) => i.objectId.name === 'obj_collision_footprint').length,
  );
}
line();
line('## Bellwake Bay');
line();
line(
  'The [festival deck](../rooms/rm_old_harbor_bellwake_bay/) is an extra destination in Old Harbor. See `bellwake-ferry`, `bellwake-clear`, `bellwake-rain` and `bellwake-snow` for the route and lighting.',
);
line();
table(['Challenger', 'Group', 'Deck position', 'Native introduction']);
for (const [index, fighter] of json('data/bellwake.json').entries()) {
  const tag = 'bellwake-rival-' + String(index).padStart(2, '0');
  assert.ok(audit[tag]);
  row(fighter.name, fighter.group, [fighter.x, fighter.y].join(', '), tag);
}
line();
line('## Current masters');
line();
table(['Source', 'Size', 'Generator', 'Coverage', 'File hash']);
for (const name of items) {
  const key = name.slice(4, -4);
  const bytes = readFileSync(name);
  assert.equal(baseline.has(digest(bytes)), key === 'ink', name);
  const [tool, description] = info[key];
  const { width, height } = PNG.sync.read(bytes);
  checkCopies(key, bytes);
  row(
    '[' + key + '](../' + name + ')',
    width + ' × ' + height,
    '[' + tool + '](../tools/' + tool + ')',
    description,
    short(bytes),
  );
}
line();
line('## Frame coverage');
line();
line(
  'The layered character sheets retain the original frame keys. The redraw covers 764 populated head and accessory cells, 2,015 upper body cells, 960 leg cells and 384 carried prop frames. The animation review includes 23 actions, with 32 shuffle frames and 16 frames per other action. Separate fixtures use 47 occupied cells, and the animated detail sheet contains 472 occupied cells.',
);
line();
line('## Retired sources');
line();
line(
  'The corresponding GameMaker sprites and groups were removed. The import test checks the master, sprite metadata, frame and editable layer against one another.',
);
line();
table(['Former master', 'File hash', 'Current source']);
for (const name in masters)
  if (!items.includes(name)) {
    const tag = name.slice(4, -4);
    const use = /sheet[ghi]/.test(tag)
      ? 'floor0–7'
      : /sheet[lm]/.test(tag)
        ? 'loft0–7'
        : tag === 'sheetf'
          ? 'quay0–7 and train'
          : 'quay0–7';
    row(tag, masters[name].sha.slice(0, 12), use);
  }
line();
line('## Address review');
line();
line(
  'Every row has a native street view and independent ground and upper room captures. The location number in the first column is the shared gameplay address. Frontage plans share threshold y = 174 with the server. The camera follows the original walkable limits.',
);
line();
table(['District and door', 'Entrance', 'Roof and facade', 'Ground capture', 'Upper room', 'Upper capture']);
const stamp = (tag) => tag + ' · ' + audit[tag].sha256.slice(0, 12);
for (const { d, door, name, upper } of sites) {
  const [, , , roof, wall] = frontages[d][door];
  const prefix = 'd' + d + '-';
  assert.ok(audit[prefix + 'block' + Math.floor(door / 2)]);
  row(
    places[d].name + ' / ' + door,
    name,
    roof + ' / ' + wall,
    stamp(prefix + 'door' + door),
    upper,
    stamp(prefix + 'upper' + door),
  );
}
line();
table(['District', 'West', 'Midpoint', 'East', 'Terrace at night']);
for (let d = 0; d < 8; d++) {
  row(places[d].name, ...[0, 1, 2].map((n) => stamp('d' + d + '-block' + n)), stamp('d' + d + '-terrace0'));
}
line();
line('## Interface review');
line();
table(['Capture', 'Colors', 'Frame hash']);
for (const tag of ui.sort()) row(tag, audit[tag].colors, audit[tag].sha256.slice(0, 12));
line();
line('## Drawing code');
line();
line(
  'These functions and events draw or compose content directly. Some retain their original control flow and now consume the new artwork. The table separates rendering code from movement, interaction and protocol logic.',
);
line();
table(['Source', 'Drawing functions or events', 'File hash']);
const now = new Set();
for (const file of globSync('{objects,scripts}/*/*.gml').sort()) {
  const src = read(file);
  const found = [];
  for (const part of src.split(/(?=^function nh_)/m)) {
    const name = /^function (nh_\w+)/.exec(part)?.[1];
    if (
      !Object.hasOwn(drawing, 'function ' + name) &&
      !/(?:\bdraw_\w+\s*\(|\bspr_\w+|\bshader_set\(|\bnh_(?:box|inlay|keycap|center|stamp|text|wrap|detail_frame|weather_frame|life_cell|actor_layer|glow|contact|prop_cell)\s*\()/.test(
        part,
      )
    )
      continue;
    found.push(name || file.split('/').pop());
    now.add(name ? 'function ' + name : file);
  }
  if (found.length) row('[' + file.split('/').pop() + '](../' + file + ')', found.join(', '), short(src));
}
for (const file of [
  'scripts/scr_camera_tracking/scr_camera_tracking.gml',
  'shaders/sh_environment_lighting/sh_environment_lighting.fsh',
  'shaders/sh_palette_mapping/sh_palette_mapping.fsh',
  'tools/Harbor.swift',
  'tools/app.sh',
]) {
  row(
    '[' + file.split('/').pop() + '](../' + file + ')',
    {
      'scr_camera_tracking.gml': 'Lead, room bounds, scripted framing and rail arrival',
      'sh_environment_lighting.fsh': 'Apertures, exposure, wet surfaces, fog and local illumination',
      'sh_palette_mapping.fsh': 'Final palette mapping including labels and menus',
      'Harbor.swift': 'Native launcher, selector, keycaps and editable host field',
      'app.sh': 'macOS railcar icon',
    }[file.split('/').pop()],
    short(read(file)),
  );
}
const old = Object.keys(drawing).filter((k) => !now.has(k));
if (old.length) {
  line();
  line(
    'Former drawing entry points that are now delegated or retired include ' +
      old.map((k) => '`' + k.replace('function ', '') + '`').join(', ') +
      '.',
  );
}
line();
line('## Reproduce');
line();
line(
  'Run `npm run art`, `npm run build` and `bash tests/gallery.sh --full --output .build/visual-redraw`. Follow the [lighting and camera comparison](visual-reference.md), then run `node tools/visual-inventory.mjs .build/visual-redraw` to refresh the tables.',
);
writeFileSync('documentation/visual-inventory.md', inventory.join('\n') + '\n');
