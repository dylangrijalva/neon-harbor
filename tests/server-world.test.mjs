import test from 'node:test';
import assert from 'node:assert/strict';
import { createWorld } from '../server/world.mjs';
import { openStore } from '../server/storage.mjs';
import { centers, districts, clock, hz, weatherCycle } from '../server/rules.mjs';
import { resident, residents, residentPose } from '../server/residents.mjs';

function fixture(t) {
  const w = createWorld(openStore(':memory:'));
  t.after(() => w.close());
  let tick = 0;
  function step(n = 1) {
    for (let i = 0; i < n; i++) {
      w.step();
      tick++;
    }
  }
  function join(name) {
    let seq = 0;
    const latest = {};
    const c = w.join(
      { room: 'public', name },
      (msg) => {
        latest[msg.t] = structuredClone(msg);
      },
      () => {},
    );
    function send(type, params = {}) {
      w.message(c, { t: type, ...params });
    }
    function move(dx, dy, n = 1, sprint = true) {
      for (let i = 0; i < n; i++) {
        send('input', { seq: ++seq, dx, dy, sprint });
        step();
      }
    }
    return { c, send, move, latest, p: c.data };
  }
  return { join, step, time: () => clock(tick) };
}

test('bounded movement, unit-normalized diagonals, wrapping and all eight rail stops', (t) => {
  const { join, step } = fixture(t);
  const { move, p, send } = join('Jun');
  move(1, -1, 1, false);
  assert.ok(Math.abs(Math.hypot(p.x - 720, p.y - 218) - 2) < 1e-7);
  assert.equal(p.dir, 45);
  move(0, -1, 15);
  assert.equal(p.y, 176);
  move(0, 1, 40);
  assert.equal(p.y, 286);
  p.x = 1428;
  move(1, 0);
  assert.equal(p.d, 7);
  assert.equal(p.x, 10);
  move(-1, 0);
  assert.equal(p.d, 6);
  assert.equal(p.x, 1430);
  for (let d = 0; d < 8; d++) {
    send('travel', { d });
    step(3 * hz);
    assert.equal(p.d, d);
    assert.equal(p.inside, -1);
    assert.equal(p.x, centers[districts[d].doors.indexOf('station')]);
  }
});

test('all 48 entries, interior collision limits, counters, exits and persistent district secrets', (t) => {
  const { join, step } = fixture(t);
  const { move, p, send, latest } = join('Ari');
  for (let d = 0; d < 8; d++) {
    for (const [i, x] of centers.entries()) {
      Object.assign(p, { d, x, y: 176 });
      send('interact');
      step(4);
      assert.equal(p.inside, i);
      assert.equal(latest.state.npcs[0].job, districts[d].doors[i]);
      move(0, -1, 18);
      assert.equal(p.y, 138);
      send('interact');
      assert.equal(latest.dialogue.id, latest.state.npcs[0].id);
      assert.ok(latest.dialogue.choices.length > 0);
      move(0, 1, 28);
      assert.equal(p.y, 238);
      send('interact');
      step(4);
      assert.equal(p.inside, -1);
      assert.equal(p.x, x);
      assert.equal(p.y, 211);
    }
  }
  const hidden = districts.filter((d) => d.doors.includes('hidden')).length;
  assert.equal(p.secrets.length, hidden);
  assert.equal(p.coins, 15 + 8 * hidden);
});

test('spatial filtering, synchronized collection, sale, cosmetic purchase and wearing', (t) => {
  const { join, step } = fixture(t);
  const a = join('Ari');
  const b = join('Jun');
  a.p.x = 480;
  a.p.y = 230;
  b.p.x = 1420;
  step(2);
  assert.equal(a.latest.state.online.length, 2);
  assert.equal(a.latest.state.players.length, 1);
  b.p.x = 481;
  b.p.y = 230;
  a.send('action');
  b.send('action');
  step(4);
  assert.equal(a.latest.state.players.length, 2);
  assert.equal(a.latest.state.drops.length, 1);
  assert.deepEqual(a.latest.state.drops, b.latest.state.drops);
  assert.ok(a.p.items.includes('Rail pin'));
  assert.ok(!b.p.items.includes('Rail pin'));
  Object.assign(a.p, { x: 1080, y: 176 });
  a.send('interact');
  step(4);
  a.send('interact');
  const { id, choices } = a.latest.dialogue;
  a.send('choice', { id, choice: choices.indexOf('Sell finds') });
  assert.equal(a.p.coins, 22);
  step(4);
  a.send('action');
  assert.equal(a.p.coins, 2);
  assert.equal(a.p.look[8], 5);
  assert.deepEqual(a.p.unlocked, ['Copper cap']);
  step(4);
  a.send('action');
  assert.equal(a.p.coins, 2);
  assert.equal(a.p.items.filter((x) => x === 'Copper cap').length, 1);
});

test('two distinct bench slots, shared meal, cooperative quest and synchronized train', (t) => {
  const { join, step, time } = fixture(t);
  const a = join('Ari');
  const b = join('Jun');
  const c = join('Milo');
  for (const player of [a, b, c]) {
    player.p.y = 255;
    player.send('action');
  }
  assert.deepEqual([a.p.x, a.p.y, b.p.x, b.p.y], [710, 269, 730, 269]);
  assert.equal(c.latest.notice.text, 'Both seats are taken.');
  function meet(person) {
    const { minutes, weather, tick } = time();
    const { d, x, y } = residentPose(person, minutes, weather, tick);
    for (const player of [a, b]) Object.assign(player.p, { d, x, y: Math.max(y, 207) });
    step(4);
  }
  meet(residents[38]);
  a.send('interact');
  a.send('choice', { id: a.latest.dialogue.id, choice: 2 });
  assert.equal(a.p.items.length, 0);
  assert.equal(b.c.emote, 'drink');
  step(4);
  for (const player of [a, b]) {
    player.send('interact');
    player.send('choice', { id: player.latest.dialogue.id, choice: 0 });
    assert.ok(player.p.delivery);
    player.send('travel', { d: 7 });
  }
  assert.equal(a.c.trip.tick, b.c.trip.tick);
  step(3 * hz);
  assert.equal(a.p.d, 7);
  assert.equal(a.p.x, b.p.x);
  meet(resident(a.p.delivery.to));
  a.send('interact');
  a.send('choice', { id: a.latest.dialogue.id, choice: 0 });
  for (const player of [a, b]) {
    assert.equal(player.p.delivery, null);
    assert.equal(player.p.coins, 33);
    assert.equal(player.p.completed, 1);
  }
});

test('arcade start, stop, miss, scoring and festival rewards', (t) => {
  const { join, step, time } = fixture(t);
  const { p, send, latest, c } = join('Ari');
  p.x = 360;
  p.y = 176;
  send('interact');
  step(4);
  send('action');
  step(4);
  assert.equal(latest.state.arcade.active, true);
  send('action');
  step(4);
  assert.equal(p.coins, 15);
  assert.equal(latest.state.arcade.active, false);
  send('action');
  step(Math.round(c.game.target * 36));
  send('action');
  assert.equal(p.coins, 20);
  assert.ok(p.best > 95);
  step(20 * hz);
  assert.equal(time().event, 'Lantern dance');
  send('emote', { emote: 'dance' });
  send('emote', { emote: 'dance' });
  assert.equal(p.coins, 23);
});

test('six weather states, day wrap and resident routines in the rain', () => {
  assert.deepEqual(
    weatherCycle.map((_, i) => clock(i * 120 * hz).weather),
    weatherCycle,
  );
  assert.equal(clock(720 * hz).minutes, clock(0).minutes);
  assert.equal(clock(165 * hz).minutes, 0);
  assert.equal(residents.length, 48);
  assert.equal(new Set(residents.map((r) => r.name)).size, 48);
  assert.ok(new Set(residents.map((r) => r.look.join(','))).size >= 20);
  const r = residents[2];
  const wet = residentPose(r, 700, 'rain', 0);
  assert.equal(wet.emote, 'umbrella');
  assert.notEqual(wet.x, residentPose(r, 726, 'clear', 1).x);
});

test('eight collectible plaques, once-only rewards and server-side cosmetic locks', (t) => {
  const { join, step } = fixture(t);
  const { p, send, latest } = join('Nori');
  const look = [...p.look];
  look[8] = 5;
  look[9] = 5;
  send('look', { look });
  assert.deepEqual(p.look.slice(8, 10), [0, 0]);
  for (const [d, x] of [55, 1010, 410, 1370, 650, 810, 320, 1120].entries()) {
    Object.assign(p, { d, x, y: 282 });
    step(4);
    assert.equal(latest.state.action, 'Read plaque');
    send('action');
    step(4);
    send('action');
  }
  assert.equal(p.secrets.length, 8);
  assert.equal(p.coins, 15 + 8 * 8);
  for (const x of [1080, 1320]) {
    Object.assign(p, { d: 6, x, y: 176 });
    step(4);
    send('interact');
    step(4);
    send('action');
    p.y = 232;
    step(4);
    send('interact');
  }
  assert.deepEqual(p.unlocked, ['Copper cap', 'Indigo flower']);
  send('look', { look });
  assert.deepEqual(p.look.slice(8, 10), [5, 5]);
});

test('both junctions in all eight districts, terrace borders, locals and per-entrance return', (t) => {
  const { join, step } = fixture(t);
  const { p, move, send, latest } = join('Fern');
  for (let d = 0; d < 8; d++) {
    for (const junction of [480, 960]) {
      Object.assign(p, { d, x: junction + 41, y: 285 });
      move(0, 1);
      assert.equal(p.inside, -1);
      move(-1, 0);
      assert.equal(p.inside, -1);
      move(0, 1);
      assert.deepEqual([p.d, p.inside, p.x, p.y], [d, 6, 240, 150]);
      step(4);
      assert.equal(latest.state.npcs.length, 2);
      assert.equal(latest.state.hint, 'Pulse relay');
      assert.equal(latest.state.action, 'Pulse relay');
      move(-1, 0, 36);
      move(0, 1, 8);
      send('interact');
      assert.equal(latest.dialogue.name, latest.state.npcs[0].name);
      send('choice', { id: latest.dialogue.id, choice: 0 });
      assert.match(latest.notice.text, /Pulse/);
      move(-1, 0, 20);
      move(0, -1, 20);
      assert.deepEqual([p.inside, p.x, p.y], [6, 30, 130]);
      move(1, 0, 110);
      move(0, 1, 30);
      assert.deepEqual([p.inside, p.x, p.y], [6, 450, 243]);
      move(-1, 0, 42);
      assert.equal(p.x, 282);
      move(0, -1, 29);
      assert.deepEqual([p.inside, p.x, p.y], [-1, junction, 263]);
    }
  }
});

test('relay duets, synchronized lights and shared prize after restoring the entire grid', (t) => {
  const { join, step } = fixture(t);
  const a = join('Yui'),
    b = join('Ivo'),
    guest = join('Lia');
  for (let d = 0; d < 8; d++) {
    for (const [player, x] of [
      [a, 480],
      [b, 960],
    ]) {
      Object.assign(player.p, { d, inside: -1, x, y: 282 });
      player.move(0, 1);
    }
    a.send('interact');
    step(4);
    assert.equal(a.latest.state.charge, 12);
    assert.equal(b.latest.state.action, 'Assist!');
    b.send('action');
    step(4);
    for (const player of [a, b, guest]) {
      assert.equal(player.latest.state.restored, d + 1);
      assert.equal(player.latest.state.lights[d], true);
      assert.deepEqual(player.latest.state.lights, a.latest.state.lights);
      assert.equal(player.latest.state.charge, 0);
    }
    assert.equal(a.p.coins, 15 + (d + 1) * 12);
    assert.equal(b.p.coins, a.p.coins);
    assert.equal(guest.p.coins, 15);
  }
  assert.equal(a.latest.state.hint, 'Claim prism');
  a.send('interact');
  b.send('action');
  step(4);
  a.send('interact');
  assert.equal(a.p.items.filter((i) => i === 'Core prism').length, 1);
  assert.equal(a.p.coins, 15 + 8 * 12 + 24);
  assert.equal(b.p.coins, a.p.coins);
  a.send('use', { item: 'Core prism' });
  assert.match(b.latest.notice.text, /recalls all eight/);
});

test('expired pulse, solo wait, room isolation, saved progress after the room empties', (t) => {
  const w = createWorld(openStore(':memory:'));
  t.after(() => w.close());
  function connect(name, room, token) {
    const events = {};
    const c = w.join(
      { room, name, token },
      (m) => {
        events[m.t] = structuredClone(m);
      },
      () => {},
    );
    return { c, events };
  }
  function step(n) {
    for (let i = 0; i < n; i++) w.step();
  }
  const a = connect('Sora', 'create');
  const other = connect('Sol', 'public');
  const { room, token } = a.events.welcome;
  Object.assign(a.c.data, { x: 960, y: 285 });
  w.message(a.c, { t: 'input', seq: 1, dx: 0, dy: 1, sprint: false });
  step(2);
  w.message(a.c, { t: 'action' });
  step(hz * 12);
  assert.equal(a.events.state.charge, 0);
  w.message(a.c, { t: 'action' });
  step(hz);
  w.message(a.c, { t: 'action' });
  step(2 * hz);
  assert.equal(a.events.state.restored, 0);
  w.message(a.c, { t: 'action' });
  step(2);
  assert.equal(a.events.state.restored, 1);
  assert.equal(other.events.state.restored, 0);
  assert.equal(a.c.data.coins, 21);
  w.disconnect(a.c);
  const b = connect('', room, token);
  step(2);
  assert.equal(b.events.state.restored, 1);
  assert.equal(b.events.state.lights[6], true);
  assert.equal(b.c.data.inside, 6);
  for (let seq = 1; seq <= 5; seq++) {
    w.message(b.c, { t: 'input', seq, dx: 0, dy: -1, sprint: true });
    step(1);
  }
  assert.deepEqual([b.c.data.inside, b.c.data.x, b.c.data.y], [-1, 960, 263]);
});
