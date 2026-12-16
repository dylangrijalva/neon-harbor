import test from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { startServer } from './rust-server.mjs';
import { connect } from './server-helpers.mjs';

const local = { db: ':memory:', host: '127.0.0.1', port: 0 };

test('GameMaker binary JSON, text frames, movement, chat, emotes, private rooms and presence', async (t) => {
  const server = await startServer(local);
  t.after(() => server.close());
  const a = await connect(server.port, '/');
  const b = await connect(server.port);
  const c = await connect(server.port);
  const first = await a.login('Jun', 'create', '', true);
  assert.match(first.room, /^[A-Z2-9]{6}$/);
  const second = await b.login('Suki', first.room);
  await c.login('Sol');
  assert.notEqual(first.id, second.id);
  const publicState = await c.next('state');
  assert.equal(publicState.online.length, 1);
  const initial = await b.next('state', (s) => s.players.length === 2);
  assert.equal(initial.players.find((p) => p.id === first.id).x, 720);
  assert.equal(initial.weather, 'rain');
  // Seven locals are joined by three walking routes per 480px street view.
  // Edge walkers move in and out of the replication area with the clock.
  const walkers = initial.npcs.filter((p) => p.id <= -600 && p.id >= -671);
  assert.equal(initial.npcs.length - walkers.length, 7);
  assert.ok(walkers.length >= 6 && walkers.length <= 9);
  assert.equal(new Set(initial.npcs.map((p) => p.id)).size, initial.npcs.length);
  assert.equal(new Set(initial.npcs.map((p) => p.look.join())).size, initial.npcs.length);
  assert.equal(new Set(initial.npcs.map((p) => p.motion.join())).size, initial.npcs.length);
  assert.ok(initial.npcs.some((p) => p.name === 'Reed' && p.job === 'musician'));
  assert.ok(initial.npcs.some((p) => p.name === 'Fio' && p.job === 'vendor'));
  assert.equal(JSON.stringify(initial).includes(first.token), false);
  a.send({ t: 'input', seq: 1, dx: 1, dy: 0, sprint: true }, true);
  const moved = await b.next('state', (s) => s.players.some((p) => p.id === first.id && p.x === 724));
  const same = await a.next('state', (s) => s.tick === moved.tick);
  assert.equal(same.ack, 1);
  assert.equal(same.minutes, moved.minutes);
  assert.equal(same.weather, moved.weather);
  a.send({ t: 'chat', text: 'Meet at the platform!' });
  assert.equal((await b.next('chat')).text, 'Meet at the platform!');
  a.send({ t: 'emote', emote: 'dance' });
  const dancing = await b.next('state', (s) =>
    s.players.some((p) => p.id === first.id && p.emote === 'dance'),
  );
  assert.equal(dancing.players.find((p) => p.id === first.id).chat, 'Meet at the platform!');
  a.send({ t: 'ping', at: 12345 });
  assert.equal((await a.next('pong')).at, 12345);
  const health = await fetch('http://127.0.0.1:' + server.port + '/health');
  assert.deepEqual(await health.json(), { ok: true, players: 3 });
  await b.close();
  const alone = await a.next('state', (s) => s.tick > dancing.tick && s.online.length === 1);
  assert.equal(alone.players.length, 1);
});

test('SQLite restart, private code, saved look/items/position, takeover and stale input rejection', async (t) => {
  const folder = await mkdtemp(join(tmpdir(), 'harbor-'));
  const options = { ...local, db: join(folder, 'save.sqlite') };
  let server = await startServer(options);
  t.after(async () => {
    await server.close();
    await rm(folder, { recursive: true, force: true });
  });
  const a = await connect(server.port);
  const first = await a.login('Suki', 'create');
  const look = [4, 0, 1, 2, 3, 3, 2, 1, 0, 1, 2];
  a.send({ t: 'look', look });
  a.send({ t: 'use', item: 'Mint tea' });
  a.send({ t: 'input', seq: 1, dx: -1, dy: 0, sprint: 0 });
  a.send({ t: 'input', seq: 1, dx: 1, dy: 0, sprint: 1 });
  a.send({ t: 'input', seq: 2, dx: 1000, dy: 0, sprint: 1 });
  await a.next('state', (s) => s.ack === 1);
  const b = await connect(server.port);
  const closed = once(a.socket, 'close');
  const resumed = await b.login('', first.room, first.token);
  assert.equal((await closed)[0], 4001);
  assert.equal(resumed.id, first.id);
  assert.equal((await b.next('state')).players[0].x, 718);
  await b.close();
  await server.close();
  server = await startServer(options);
  const c = await connect(server.port);
  const loaded = await c.login('', first.room, first.token);
  assert.deepEqual(loaded, first);
  const saved = await c.next('state');
  assert.equal(saved.players[0].name, 'Suki');
  assert.equal(saved.players[0].x, 718);
  assert.deepEqual(saved.players[0].look, look);
  assert.deepEqual(saved.items, []);
});

test('invalid room, moderation, chat limit and malformed frame containment', async (t) => {
  const server = await startServer(local);
  t.after(() => server.close());
  const a = await connect(server.port);
  a.send({ t: 'hello', name: 'Jun', room: 'NOTCODE' });
  assert.match((await a.next('error')).text, /Unknown room/);
  await a.login('Jun');
  a.send({ t: 'chat', text: 'https://example.org' });
  assert.match((await a.next('notice')).text, /filtered/);
  for (let i = 0; i < 4; i++) a.send({ t: 'chat', text: 'Hello ' + i });
  assert.match((await a.next('notice')).text, /turn/);
  const closed = once(a.socket, 'close');
  a.socket.send('{no json');
  assert.equal((await closed)[0], 1007);
  const b = await connect(server.port);
  await b.login('Sol');
  assert.equal((await b.next('state')).online.length, 1);
});

test('two sockets meet via opposite junctions and keep a restored relay across a SQLite restart', async (t) => {
  const folder = await mkdtemp(join(tmpdir(), 'harbor-relay-'));
  const options = { ...local, db: join(folder, 'save.sqlite') };
  let server = await startServer(options);
  t.after(async () => {
    await server.close();
    await rm(folder, { recursive: true, force: true });
  });
  const a = await connect(server.port);
  const b = await connect(server.port);
  const first = await a.login('Kiri', 'create');
  await b.login('Poe', first.room);
  // Simulate ordinary input without mutating authoritative positions.
  for (let start = 1; start <= 77; start += 5) {
    const last = Math.min(start + 4, 77);
    for (let seq = start; seq <= last; seq++) {
      for (const [player, sign] of [
        [a, -1],
        [b, 1],
      ]) {
        player.send({ t: 'input', seq, dx: seq <= 60 ? sign : 0, dy: seq <= 60 ? 0 : 1, sprint: true });
      }
    }
    await Promise.all([a, b].map((player) => player.next('state', (s) => s.ack === last)));
  }
  const together = await a.next(
    'state',
    (s) => s.players.length === 2 && s.players.every((p) => p.inside === 6),
  );
  assert.equal(together.restored, 0);
  a.send({ t: 'interact' });
  await b.next('state', (s) => s.action === 'Assist!');
  b.send({ t: 'action' });
  for (const player of [a, b]) {
    const lit = await player.next('state', (s) => s.restored === 1);
    assert.equal(lit.lights[6], true);
    assert.equal(lit.coins, 27);
  }
  await Promise.all([a.close(), b.close()]);
  await server.close();
  server = await startServer(options);
  const c = await connect(server.port);
  await c.login('', first.room, first.token);
  const restored = await c.next('state');
  assert.equal(restored.lights[6], true);
  assert.equal(restored.restored, 1);
  assert.equal(restored.coins, 27);
  assert.equal(restored.players[0].inside, 6);
});
