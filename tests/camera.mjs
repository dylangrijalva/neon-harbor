// Run with node --test tests/camera.mjs. Execute the game's actual GML camera
// and projection functions. Capture draw calls instead of simulating the GPU.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { source } from './gml.mjs';

const scripts = [
  source('camera_tracking'),
  source('weather_effects', ['sky_exposed']),
  source('street_props', ['lamp_x']),
  source('resident_animation', ['cast_has_motion', 'cast_actor']),
  source('display_and_streaming', ['present', 'cursor_x', 'cursor_y']),
  source('world_rendering', ['scene', 'people', 'floor_x', 'floor_y']),
  source('nameplates', ['plates']),
];

function camera(zoom = 1) {
  const hero = {
    id: 1,
    x: 720,
    y: 218,
    d: 0,
    inside: -1,
    dx: 0,
    dy: 0,
    dir: 270,
    look: [1, 1, 1, 0, 2, 3, 1, 3, 0, 0, 2],
    sprint: false,
    emote: '',
    chat: '',
    name: 'Mica',
  };
  const c = {
    hero,
    px: hero.x,
    py: hero.y,
    zoom,
    roster: [hero],
    my_id: hero.id,
    ready: true,
    nh_area_ready: () => c.ready,
    abs: Math.abs,
    exp: Math.exp,
    floor: Math.floor,
    ceil: Math.ceil,
    cos: Math.cos,
    pi: Math.PI,
    frac: (n) => n - Math.floor(n),
    point_distance: (x, y, u, v) => Math.hypot(x - u, y - v),
    max: Math.max,
    min: Math.min,
    sin: Math.sin,
    sign: Math.sign,
    round: Math.round,
    clamp: (n, lo, hi) => Math.max(lo, Math.min(hi, n)),
    lerp: (a, b, t) => a + (b - a) * t,
    is_undefined: (value) => value === undefined,
    is_array: Array.isArray,
    is_numeric: Number.isFinite,
    variable_struct_exists: Object.hasOwn,
    array_length: (list) => list.length,
    array_push: (list, item) => list.push(item),
    array_sort: (list, compare) => list.sort(compare),
    surface: 1,
    surface_exists: () => true,
    quality: 0,
    shader_ok: false,
    rain_level: 0,
    reduce_flash: true,
    clock_s: 0,
    cast_time: 0,
    elapsed: 1 / 60,
    snap: { tick: 0, minutes: 720, weather: 'clear' },
    c_white: 0,
    ink: 0,
    cream: 0,
    sea: 0,
    yellow: 0,
    spr_player_faces: 1,
    spr_player_outfits: 2,
    spr_player_footwear: 3,
    districts: [{ doors: ['shop'] }],
    interiors: { shop: 26 },
    variable_struct_get: (s, k) => s[k],
    nh_floor_bounds: () => [46, 417, 198],
    nh_len: () => 16,
    nh_actor(x, y) {
      c.actor = { x, y };
    },
    nh_center(x, y) {
      c.label = { x, y };
    },
    draw_surface_ext(_, x, y, sx, sy) {
      c.crop = { x, y, sx, sy };
    },
  };
  for (const name of [
    'surface_set_target',
    'surface_reset_target',
    'draw_clear',
    'draw_set_alpha',
    'draw_set_color',
    'draw_triangle',
    'nh_wrap',
    'gpu_set_texfilter',
    'nh_atmosphere',
    'nh_street',
    'nh_kind',
    'nh_details',
    'nh_door_activity',
    'nh_props',
    'nh_particles',
    'nh_cast_shadow',
    'nh_actor_layer',
    'nh_cast_prop',
    'nh_job_detail',
    'nh_glow',
    'nh_box',
    'nh_address',
    'nh_backdrop',
    'nh_fixtures',
    'nh_terrace',
    'nh_upper',
  ])
    c[name] = () => {};
  for (const script of scripts) script.runInNewContext(c);
  c.nh_camera_init();
  c.nh_camera_enter(hero, false);
  return c;
}

function project(c, sx = c.px, sy = c.py) {
  Object.assign(c.hero, { sx, sy });
  c.actor = c.label = c.crop = undefined;
  c.nh_scene();
  const { x, y, sx: scale, sy: vertical } = c.crop;
  assert.equal(scale, c.hero.inside < 0 ? c.zoom : 1);
  assert.equal(scale, vertical);
  assert.ok(Number.isInteger(x / scale) && Number.isInteger(y / scale));
  assert.ok(x <= 0 && x + scale * 480 >= 480 && y <= 0 && y + scale * 270 >= 270);
  const feet = { x: x + scale * c.actor.x, y: y + scale * c.actor.y };
  assert.ok(feet.x >= 0 && feet.x < 480 && feet.y >= 40 * scale && feet.y < 270, JSON.stringify(feet));
  // The text starts three pixels above the anchor and slides in at the screen edges.
  assert.equal(c.label.x, c.clamp(feet.x, 18, 462));
  assert.equal(c.label.y, feet.y - 37 * scale - 13);
  return feet;
}

test('old fractional zoom profiles migrate onto the integer grid', () => {
  assert.equal(camera(1.5).zoom, 2);
  assert.equal(camera(1).zoom, 1);
});

test('nameplates clear the tallest frame of a gesture at both zoom levels', () => {
  for (const zoom of [1, 2]) {
    const c = camera(zoom);
    const feet = project(c);
    c.nh_box = (x, y, w, h) => {
      c.bottom = y + h - 1;
    };
    for (const [emote, hat, height] of [
      ['', 2, 39],
      ['shuffle', 3, 43],
      ['cheer', 1, 43],
      ['dance', 2, 41],
      ['umbrella', 0, 45],
    ]) {
      c.hero.emote = emote;
      c.hero.look[8] = hat;
      c.bottom = undefined;
      c.nh_scene();
      const gap = feet.y - height * zoom - c.bottom;
      assert.ok(gap >= 3 && gap <= 8, `${emote} at ${zoom}× has ${gap}px clearance`);
    }
    c.rain_level = 1;
    c.roster = [{ ...c.hero, id: -1, emote: '', job: 'porter', motion: [1, 2, 100] }];
    c.bottom = undefined;
    c.nh_scene();
    assert.ok(c.bottom <= feet.y - 50 * zoom - 3);
    c.roster[0].motion = [];
    c.roster[0].look = [];
    c.bottom = undefined;
    c.nh_plates(Math.round(c.cx), Math.round(c.cy), zoom, -c.crop.x, -c.crop.y);
    assert.ok(c.bottom <= feet.y - 50 * zoom - 3);
  }
});

test('phone light follows the visible hand, including NPC use and mirrored views', () => {
  const c = camera();
  c.px = 240;
  c.hero.emote = 'phone';
  c.hero.sx = c.px;
  c.hero.sy = c.py;
  const lights = [];
  c.nh_glow = (x, y, r, color, strength) => {
    if (color === 0x55d6eb) lights.push([x - c.px, y - c.py, r, strength]);
  };
  // tools/actors.py draws the handset from x=-4 to -3 in the front view.
  for (const [dir, offset] of [[270, -4], [315, -2], [0, 0], [180, -2], [225, 0], [45], [90], [135]]) {
    c.hero.dir = dir;
    c.nh_people(0, 0);
    assert.deepEqual(lights.splice(0), offset === undefined ? [] : [[offset, -21, 10, 0.2]]);
  }
  // A cast member carries a different prop outside their phone animation.
  c.roster = [{ ...c.hero, id: -1, look: Array(11).fill(0), motion: [1, 0, 100] }];
  c.nh_people(0, 0);
  assert.equal(lights.length, 0);
  c.snap.tick = 90;
  c.nh_people(0, 0);
  assert.deepEqual(lights, [[-4, -21, 10, 0.2]]);
});

test('missing or malformed NPC motion falls back to the shared actor rig and a single light', () => {
  const c = camera();
  const npc = { ...c.hero, id: -1, sx: 210, sy: 140, emote: 'phone' };
  c.roster = [npc];
  let count = 0;
  c.nh_glow = () => count++;
  for (const motion of [undefined, null, 'bad', [], [1, 2], [0, 3, 'bad'], [32, 3, 80], [2, -1, 80]]) {
    npc.motion = motion;
    count = 0;
    c.actor = undefined;
    c.nh_people(0, 0);
    assert.deepEqual(c.actor, { x: npc.sx, y: npc.sy });
    assert.equal(count, 1);
  }
});

test('centered integer presentation and cursor inversion agree after a resize', () => {
  const c = camera();
  c.application_surface = 2;
  c.display_shot = '';
  c.floor = Math.floor;
  c.gpu_set_blendenable = () => {};
  c.gpu_set_texfilter = (enabled) => assert.equal(enabled, false);
  for (const [width, height, scale] of [
    [480, 270, 1],
    [1101, 729, 2],
    [1920, 1001, 3],
    [1920, 1080, 4],
  ]) {
    c.window_get_width = () => width;
    c.window_get_height = () => height;
    c.nh_present();
    const x = Math.floor((width - 480 * scale) / 2);
    const y = Math.floor((height - 270 * scale) / 2);
    assert.deepEqual(c.crop, { x, y, sx: scale, sy: scale });
    for (const [px, py] of [
      [0, 0],
      [240, 135],
      [479, 269],
    ]) {
      c.window_mouse_get_x = () => x + px * scale;
      c.window_mouse_get_y = () => y + py * scale;
      assert.equal(c.nh_cursor_x(), px);
      assert.equal(c.nh_cursor_y(), py);
    }
  }
});

test('small clients request the minimum native size and never downsample', () => {
  const c = camera();
  c.display_shot = '';
  c.application_surface = 2;
  c.floor = Math.floor;
  c.window_get_width = () => 360;
  c.window_get_height = () => 200;
  c.window_get_fullscreen = () => false;
  c.window_set_size = (width, height) => {
    c.size = [width, height];
  };
  c.gpu_set_blendenable = () => {};
  c.nh_present();
  assert.deepEqual(c.size, [480, 270]);
  assert.equal(c.crop.sx, 1);
  assert.equal(c.crop.sy, 1);
});

test('rail arrival waits for scenery, eases down and hands back to follow', () => {
  for (const zoom of [1, 2]) {
    const c = camera(zoom);
    const target = project(c);
    c.nh_camera_enter(c.hero, true);
    c.ready = false;
    c.nh_camera_step(1 / 60);
    const start = project(c);
    assert.ok(start.x < target.x && start.y > target.y, `no arrival sweep at ${zoom}×`);
    for (let i = 0; i < 90; i++) c.nh_camera_step(1 / 60);
    assert.deepEqual(project(c), start);
    c.ready = true;
    let previous = start;
    for (let i = 0; i < 72; i++) {
      c.nh_camera_step(1 / 60);
      const next = project(c);
      assert.ok(next.x >= previous.x && next.y <= previous.y);
      assert.ok(Math.hypot(next.x - previous.x, next.y - previous.y) <= 4 * zoom);
      previous = next;
    }
    assert.deepEqual(previous, target);
    assert.equal(c.view_pan, undefined);
  }
});

test('scripted camera holds and returns to the live target', () => {
  const c = camera();
  c.nh_camera_cue(550, 12, 0.25, 0.25, 0.5);
  for (let i = 0; i < 24; i++) c.nh_camera_step(1 / 60);
  assert.equal(c.cx, 550);
  assert.equal(c.cy, 12);
  c.px += 12;
  for (let i = 0; i < 42; i++) c.nh_camera_step(1 / 60);
  assert.equal(c.cx, c.px - 240);
  assert.equal(c.view_pan, undefined);
});

test('directional anticipation, reversal and release agree at 30, 60 and 120 Hz', () => {
  const traces = [30, 60, 120].map((rate) => {
    const c = camera();
    const samples = [];
    for (const dx of [1, -1, 0]) {
      c.hero.dx = dx;
      for (let i = 1; i <= rate; i++) {
        c.px += (dx * 60) / rate;
        c.nh_camera_step(1 / rate);
        if (i % (rate / 10) === 0) samples.push(c.cx);
      }
      const lead = c.cx + 240 - c.px;
      if (dx) assert.ok(lead * dx > 0 && lead * dx < 24);
      else assert.ok(Math.abs(lead) < 1);
    }
    return samples;
  });
  for (let i = 0; i < traces[0].length; i++) {
    const values = traces.map((trace) => trace[i]);
    assert.ok(Math.max(...values) - Math.min(...values) < 2, values.join(', '));
  }
});

test('street corners, block joins and network corrections keep the hero and label together', () => {
  for (const zoom of [1, 2]) {
    const c = camera(zoom);
    for (const x of [10, 479.3, 481.75, 959.4, 961.8, 1430, 10]) {
      for (const y of [176, 212.7, 286]) {
        c.px = x;
        c.py = y;
        for (let i = 0; i < 60; i++) {
          c.nh_camera_step(1 / 60);
          assert.ok(c.cx >= 0 && c.cx <= 960 && c.cy >= 0 && c.cy <= 50);
          project(c);
        }
      }
    }
  }
});

test('diagonal sprints interrupt arrivals and clear both lead axes at rest', () => {
  for (const zoom of [1, 2]) {
    const c = camera(zoom);
    c.nh_camera_enter(c.hero, true);
    Object.assign(c.hero, { dx: -1, dy: -1, sprint: true });
    for (let i = 0; i < 30; i++) {
      c.px -= Math.SQRT2;
      c.py = Math.max(176, c.py - Math.SQRT2);
      c.nh_camera_step(1 / 60);
      project(c);
    }
    assert.equal(c.view_pan, undefined);
    assert.ok(c.cx < c.px - 240 && c.cy < c.nh_camera_floor(c.py));
    Object.assign(c.hero, { dx: 0, dy: 0, sprint: false });
    for (let i = 0; i < 120; i++) c.nh_camera_step(1 / 60);
    assert.ok(Math.abs(c.cx - (c.px - 240)) < 0.5);
    assert.ok(Math.abs(c.cy - c.nh_camera_floor(c.py)) < 0.5);
    const settled = project(c);
    for (let i = 0; i < 60; i++) {
      c.nh_camera_step(1 / 60);
      assert.deepEqual(project(c), settled);
    }
  }
});

test('interiors and terraces cancel reveals and keep fractional movement aligned', () => {
  const c = camera(2);
  for (const inside of [0, 6, 7, 12]) {
    c.nh_camera_cue(400, 12, 0.25, 0, 0.25);
    c.hero.inside = inside;
    c.nh_camera_enter(c.hero, true);
    c.nh_camera_step(1 / 60);
    assert.equal(c.view_pan, undefined);
    assert.equal(c.cx, 0);
    assert.equal(c.cy, 0);
    for (let i = 0; i < 100; i++) project(c, 50.4 + i * 3.7, 138.4 + i);
  }
});

test('packed labels and speech bubbles reserve space without changing actor depth order', () => {
  for (const zoom of [1, 2]) {
    const c = camera(zoom);
    c.roster = Array.from({ length: 16 }, (_, i) => ({
      ...c.hero,
      id: 16 - i,
      name: i === 15 ? 'Mica' : 'Rider ' + i,
      sx: 240,
      sy: 160,
      chat: i === 12 ? 'All aboard' : '',
    }));
    const roster = [...c.roster];
    const boxes = [];
    const names = [];
    c.nh_box = (x, y, w, h) => boxes.push({ x, y, w, h });
    c.nh_center = (_x, _y, name) => names.push(name);
    c.nh_plates(0, 0, zoom, zoom === 1 ? 0 : 240, zoom === 1 ? 0 : 80);
    assert.deepEqual(c.roster, roster);
    assert.deepEqual(names.slice(0, 2), ['Mica', 'Rider 12']);
    assert.equal(boxes.length, names.length + 1);
    for (const [i, a] of boxes.entries()) {
      assert.ok(a.y >= 0 && a.y + a.h <= 270);
      for (const b of boxes.slice(i + 1)) {
        assert.ok(a.y + a.h <= b.y || b.y + b.h <= a.y);
      }
    }
  }
});

const layouts = JSON.parse(readFileSync('data/tilemaps.json'));

test('all 112 areas stream one tileset and place every tile, including mirrored lofts', () => {
  const groups = new Set();
  const pages = (kind) => Array.from({ length: 8 }, (_, d) => kind + d);
  const ctx = {
    current_area: -2,
    loaded_atlases: [],
    scenery_map: -1,
    scenery_layer: 1,
    world_layouts: layouts,
    tileset_pages: [pages('Quay'), pages('Floor'), pages('Loft'), ['Atlas9', 'Atlas10']],
    test_mode: '',
    string: String,
    texturegroup_status_unloaded: 0,
    texturegroup_get_status: (g) => Number(groups.has(g)),
    texturegroup_load: (g) => groups.add(g),
    texturegroup_unload: (g) => groups.delete(g),
    array_length: (a) => a.length,
    array_contains: (a, x) => a.includes(x),
    layer_tilemap_create: (_, x, y, group, width, height) => ({ group, width, height, cells: [] }),
    layer_tilemap_destroy: (map) => {
      map.destroyed = true;
    },
    tile_set_mirror: (id, enabled) => (enabled ? -id : id),
    tilemap_set: (map, tile, x, y) => {
      map.cells[x + y * map.width] = tile;
    },
  };
  source('display_and_streaming', ['load_area']).runInNewContext(ctx);
  source('world_tiles').runInNewContext(ctx);
  for (let d = 0; d < 8; d++) {
    for (let inside = -1; inside <= 12; inside++) {
      const floor = inside < 0 ? 'Quay' : inside === 6 ? 'Atlas' : inside >= 7 ? 'Loft' : 'Floor';
      const expected = floor + (inside === 6 ? 9 + Math.floor(d / 4) : d);
      const previous = ctx.scenery_map;
      ctx.nh_load_area(d, inside);
      if (previous !== -1) assert.equal(previous.destroyed, true);
      assert.deepEqual([...groups], [expected]);
      const map = ctx.scenery_map;
      ctx.nh_load_area(d, inside);
      assert.equal(ctx.scenery_map, map);
      assert.equal(map.group, expected);
      const street = inside < 0;
      const slot = street ? 0 : inside === 6 ? d % 4 : inside % 7;
      const across = street ? 1 : inside === 6 ? 2 : 3;
      const mirror = inside >= 7 && (d + slot) % 2 === 1;
      const width = street ? 90 : 30,
        height = street ? 20 : 18;
      assert.deepEqual([map.width, map.height, map.cells.length], [width, height, width * height]);
      for (let y = 0; y < height; y++) {
        for (let x = 0; x < width; x++) {
          const col = (slot % across) * width + (mirror ? width - x - 1 : x);
          const row = 1 + Math.floor(slot / across) * height + y;
          const tile = row * across * width + col;
          assert.equal(map.cells[y * width + x], mirror ? -tile : tile);
        }
      }
    }
  }
});

test('predicted foot collisions match shared sprint, slide and threshold fixtures', () => {
  const ctx = camera();
  ctx.world_layouts = layouts;
  source('world_tiles', ['room_layout']).runInNewContext(ctx);
  source('tile_collision').runInNewContext(ctx);
  for (const step of JSON.parse(readFileSync('data/movement-cases.json'))) {
    ctx.hero.inside = step.inside;
    [ctx.px, ctx.py] = step.from;
    const [dx, dy] = step.direction;
    ctx.nh_predict_movement({ dx, dy, sprint: step.sprint });
    assert.ok(Math.hypot(ctx.px - step.to[0], ctx.py - step.to[1]) < 1e-6, step.name);
  }
});

test('vertical framing eases from the eaves to the foreground without a floor jump', () => {
  const c = camera();
  assert.equal(c.nh_camera_floor(176), 30);
  assert.equal(c.nh_camera_floor(286), 50);
  let previous = 1;
  for (let y = 176; y < 286; y++) {
    const dy = c.nh_camera_floor(y + 1) - c.nh_camera_floor(y);
    assert.ok(dy >= 0 && dy <= previous + 1e-8);
    previous = dy;
  }
});

test('snow follows server blends and stays outside the covered areas', () => {
  const c = camera();
  source('weather_effects').runInNewContext(c);
  Object.assign(c, { wet_level: 0, fog_level: 0, cloud_level: 0 });
  c.nh_weather_update('wind', 'snow', 0.5, true);
  assert.equal(c.snow_level, 0.5);
  assert.equal(c.rain_level, 0);
  c.nh_weather_update('snow', 'rain', 0, true);
  assert.equal(c.snow_level, 1);
  assert.equal(c.wet_level, 0);
  assert.ok(c.fog_level > 0 && c.cloud_level > 0);
  for (let d = 0; d < 8; d++) {
    assert.equal(c.nh_sky_exposed(d, -1), d !== 4);
    for (let room = 0; room < 13; room++)
      assert.equal(c.nh_sky_exposed(d, room), room === 6 && d !== 4 && d !== 6);
  }
  c.nh_weather_update('snow', 'rain', 0.5, true);
  assert.equal(c.snow_level, 0.5);
  assert.equal(c.rain_level, 0.235);
  c.nh_weather_update('snow', 'rain', 1, true);
  assert.equal(c.snow_level, 0);
});

test('snow stays on whole pixels and ledges stay fixed during camera motion', () => {
  const c = camera();
  const calls = [];
  Object.assign(c, {
    snow_level: 1,
    spr_weather_particles: 1,
    frontages: JSON.parse(readFileSync('data/frontages.json')).flat(),
    draw_sprite_part_ext: (_sprite, _frame, u, v, _w, _h, x, y) => {
      assert.ok(Number.isInteger(x) && Number.isInteger(y));
      calls.push({ u, v, x, y });
    },
  });
  source('weather_effects').runInNewContext(c);
  function sample(cx, tick) {
    calls.length = 0;
    c.cast_time = tick / 30;
    c.nh_snow_banks(0, -1, cx, 40);
    c.nh_snowfall(0, cx, 40, true);
    return {
      ledges: calls
        .filter((p) => p.v === 256 && p.y < 75 && p.x + cx > 30 && p.x + cx < 440)
        .map((p) => [p.u, p.x + cx, p.y]),
      flakes: calls.filter((p) => p.v === 224),
    };
  }
  c.nh_snow_banks(6, 6, 0, 0);
  c.nh_snow_banks(4, -1, 0, 40);
  assert.equal(calls.length, 0);
  const still = sample(0, 405);
  assert.ok(still.ledges.length && still.flakes.length);
  assert.deepEqual(still, sample(0, 405));
  const panned = sample(17, 426);
  assert.deepEqual(still.ledges, panned.ledges);
  assert.notDeepEqual(still.flakes, sample(0, 426).flakes);
  c.quality = 2;
  assert.ok(sample(0, 405).flakes.length > still.flakes.length);
});
