// Run with node --test tests/camera.mjs. Execute the game's actual GML camera
// and projection functions. Capture draw calls instead of simulating the GPU.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { Script } from 'node:vm';

function source(name, functions) {
  const path = `../scripts/nh_${name}/nh_${name}.gml`;
  const gml = readFileSync(new URL(path, import.meta.url), 'utf8');
  const code = !functions
    ? gml
    : functions
        .map((fn) => {
          const match = gml.match(new RegExp(`^function nh_${fn}\\([^]*?^}`, 'm'));
          assert.ok(match, `Missing nh_${fn} in ${path}`);
          return match[0];
        })
        .join('\n');
  return new Script(code.replace(/\bmod\b/g, '%').replace(/#([\da-f]{6})/gi, '0x$1'), { filename: path });
}

const scripts = [
  source('camera'),
  source('display', ['present', 'cursor_x', 'cursor_y']),
  source('world', ['scene', 'people', 'floor_x', 'floor_y']),
  source('ui', ['plates']),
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
    max: Math.max,
    min: Math.min,
    sin: Math.sin,
    sign: Math.sign,
    round: Math.round,
    clamp: (n, lo, hi) => Math.max(lo, Math.min(hi, n)),
    lerp: (a, b, t) => a + (b - a) * t,
    is_undefined: (value) => value === undefined,
    array_length: (list) => list.length,
    array_sort: (list, compare) => list.sort(compare),
    surface: 1,
    surface_exists: () => true,
    quality: 0,
    reduce_flash: true,
    clock_s: 0,
    cast_time: 0,
    elapsed: 1 / 60,
    snap: { tick: 0, minutes: 720, weather: 'clear' },
    c_white: 0,
    ink: 0,
    sea: 0,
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
    'gpu_set_texfilter',
    'nh_atmosphere',
    'nh_street',
    'nh_kind',
    'nh_details',
    'nh_door_activity',
    'nh_props',
    'nh_particles',
    'nh_cast_shadow',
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
  assert.equal(c.label.y, feet.y - 41 * scale - 3);
  return feet;
}

test('old fractional zoom profiles migrate onto the integer grid', () => {
  assert.equal(camera(1.5).zoom, 2);
  assert.equal(camera(1).zoom, 1);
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
