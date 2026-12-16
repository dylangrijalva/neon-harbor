import { test } from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { startServer } from './rust-server.mjs';
import { connect } from './server-helpers.mjs';
import { openStore } from '../server/storage.mjs';
import { freshProfile } from '../server/rules.mjs';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
async function peers(t, count = 2) {
  const service = await startServer();
  t.after(() => service.close());
  return Promise.all(Array.from({ length: count }, () => connect(service.port)));
}
test('protocol v1 rejects incompatible, missing, malformed and oversized packets', async (t) => {
  const list = await peers(t, 6);
  const bad = ['{"t":"hello","v":92}', '{"t":"hello"}', '{bad', '42', Buffer.from([255]), 'x'.repeat(4100)];
  for (const [i, a] of list.entries()) {
    const closed = once(a.socket, 'close').catch(() => []);
    a.socket.send(bad[i]);
    if (i < 5) assert.equal((await a.next('error')).v, 1);
    const [code] = await closed;
    if (i < 5) assert.equal(code, 1007);
    else assert.ok(code !== 1000);
  }
});
test('Unicode channels, timestamp, range, late joins, mute, mutual block, partner high-five and voice gates', async (t) => {
  const [a, b, c] = await peers(t, 3);
  const first = await a.login('Inés');
  await a.send({ t: 'chat', text: 'before arrival', channel: 'nearby' });
  await a.next('chat');
  const other = await b.login('Кира');
  const initial = await b.next('state');
  assert.equal(initial.players.find((p) => p.id === first.id).chat, '');
  await c.login('Test');
  const voice = { t: 'voice', data: Buffer.alloc(640).toString('base64') };
  const absent = (who, type, filter = () => true) => assert.rejects(who.next(type, filter, 180), /No /);
  a.send({ t: 'listen', enabled: true });
  a.send(voice);
  await absent(b, 'voice');
  b.send({ t: 'listen', enabled: true });
  b.send({ t: 'ping', at: 2 });
  await b.next('pong');
  a.send(voice);
  const packet = await b.next('voice');
  assert.equal(packet.id, first.id);
  assert.equal(packet.gain, 1);
  a.send({ t: 'chat', channel: 'nearby', text: '¿Café? Привет, Κίρα!' });
  const message = await b.next('chat');
  assert.equal(message.text, '¿Café? Привет, Κίρα!');
  assert.equal(message.channel, 'nearby');
  assert.ok(message.at > 0);
  a.send({ t: 'emote', emote: 'highfive' });
  await b.next('notice', (m) => m.text.includes('Press H'));
  b.send({ t: 'emote', emote: 'highfive' });
  await a.next('state', (m) => m.players.filter((p) => p.emote === 'five').length === 2);
  b.send({ t: 'social', id: first.id, mode: 'mute' });
  await b.next('notice', (m) => m.text.includes('muted'));
  a.send(voice);
  a.send({ t: 'chat', channel: 'session', text: 'muted' });
  await Promise.all([absent(b, 'voice'), absent(b, 'chat')]);
  b.send({ t: 'social', id: first.id, mode: 'block' });
  await b.next('notice', (m) => m.text.includes('blocked'));
  b.send({ t: 'chat', channel: 'session', text: 'blocked' });
  await absent(a, 'chat', (m) => m.text === 'blocked');
  b.send({ t: 'social', id: first.id, mode: 'clear' });
  await b.next('notice', (m) => m.text.includes('restored'));
  for (let i = 1; i <= 30; i += 5) {
    for (let j = i; j < i + 5; j++) a.send({ t: 'input', seq: j, dx: 1, dy: j < 11 ? -1 : 0, sprint: true });
    await a.next('state', (s) => s.ack === i + 4);
  }
  a.send(voice);
  assert.ok((await b.next('voice')).gain < 0.9);
  a.send({ t: 'interact' });
  await a.next('state', (s) => s.players[0].inside === 3);
  b.send({ t: 'chat', channel: 'nearby', text: 'on the street' });
  a.send(voice);
  await Promise.all([absent(a, 'chat', (m) => m.text === 'on the street'), absent(b, 'voice')]);
  b.send({ t: 'chat', channel: 'session', text: 'all floors' });
  assert.equal((await a.next('chat', (m) => m.text === 'all floors')).id, other.id);
  await Promise.all([a.close(), b.close(), c.close()]);
});
test('Rust loads an original SQLite profile, private room and grid without a conversion step', async (t) => {
  const dir = await mkdtemp(join(tmpdir(), 'harbor-compat-'));
  const db = join(dir, 'test.sqlite');
  const old = openStore(db);
  const room = old.room('create');
  old.restore(room, 5);
  const profile = old.create({
    ...freshProfile('Vera', [1, 2, 3, 4, 1, 2, 3, 4, 0, 0, 1]),
    coins: 97,
    d: 3,
    x: 970,
  });
  old.close();
  const s = await startServer({ db });
  t.after(async () => {
    await s.close();
    await rm(dir, { recursive: true, force: true });
  });
  const a = await connect(s.port);
  assert.equal((await a.login('', room, profile.token)).id, profile.id);
  const state = await a.next('state');
  assert.equal(state.coins, 97);
  assert.equal(state.players[0].x, 970);
  assert.equal(state.lights[5], true);
  await a.close();
});

test('wallet purchases are private and survive a SQLite restart', async (t) => {
  const dir = await mkdtemp(join(tmpdir(), 'harbor-wallet-'));
  const db = join(dir, 'wallet.sqlite');
  const old = openStore(db);
  const profile = old.create({
    ...freshProfile('Dara', [1, 2, 3, 4, 1, 2, 3, 4, 0, 0, 1]),
    inside: 3,
    x: 240,
    y: 176,
  });
  old.close();
  let server = await startServer({ db });
  t.after(async () => {
    await server.close();
    await rm(dir, { recursive: true, force: true });
  });

  const shopper = await connect(server.port);
  const witness = await connect(server.port);
  await shopper.login('', 'public', profile.token);
  await witness.login('Eli');
  shopper.send({ t: 'interact' });
  const counter = await shopper.next('dialogue');
  assert.equal(counter.choices[3], 'Buy Mint tea / 3');
  shopper.send({ t: 'choice', id: counter.id, choice: 3, price: 0 });
  const purchase = await shopper.next('state', (s) => s.coins === 12);
  assert.deepEqual(purchase.items, ['Mint tea', 'Mint tea']);
  shopper.send({ t: 'wallet' });
  const receipt = await shopper.next('wallet');
  assert.deepEqual(receipt.entries, [{ label: 'Mint tea', delta: -3, balance: 12 }]);
  witness.send({ t: 'wallet', id: profile.id });
  assert.deepEqual((await witness.next('wallet')).entries, []);
  const actor = (await witness.next('state')).online.find((p) => p.id === profile.id);
  assert.ok(actor && !('coins' in actor || 'receipts' in actor));
  await Promise.all([shopper.close(), witness.close()]);
  await server.close();

  server = await startServer({ db });
  const returning = await connect(server.port);
  await returning.login('', 'create', profile.token);
  const restored = await returning.next('state');
  assert.equal(restored.coins, 12);
  assert.deepEqual(restored.items, purchase.items);
  returning.send({ t: 'wallet' });
  assert.deepEqual(await returning.next('wallet'), receipt);
  await returning.close();
});
