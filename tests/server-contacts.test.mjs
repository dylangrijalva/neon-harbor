import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { startServer } from './rust-server.mjs';
import { connect } from './server-helpers.mjs';

async function setup(t) {
  const dir = await mkdtemp(join(tmpdir(), 'harbor-chat-'));
  const db = join(dir, 'contacts.sqlite');
  let server = await startServer({ db });
  const peers = [];
  async function stop() {
    await Promise.all(peers.splice(0).map((p) => p.close()));
    await server.close();
  }
  t.after(async () => {
    await stop();
    await rm(dir, { recursive: true, force: true });
  });
  return {
    db,
    async join(name, room = 'public', token = '') {
      const p = await connect(server.port);
      peers.push(p);
      p.profile = await p.login(name, room, token);
      p.book = (...states) =>
        p.next(
          'contacts',
          (m) =>
            m.entries.length === states.length && states.every((s) => m.entries.some((e) => e.status === s)),
        );
      p.first = await p.next('contacts');
      p.link = (other, op) => p.send({ t: 'contact', id: other.profile.id, op });
      p.dm = (to, text) => p.send({ t: 'dm', id: to.profile.id, text });
      return p;
    },
    async restart() {
      await stop();
      server = await startServer({ db });
    },
  };
}

async function invite(a, b) {
  a.link(b, 'request');
  const [
    {
      entries: [to],
    },
    {
      entries: [from],
    },
  ] = await Promise.all([a.book('outgoing'), b.book('incoming')]);
  assert.equal(to.id, b.profile.id);
  assert.equal(from.id, a.profile.id);
  assert.deepEqual(Object.keys(from).sort(), ['id', 'look', 'name', 'social', 'status']);
}
async function accept(a, b) {
  b.link(a, 'accept');
  await Promise.all([a.book('friend'), b.book('friend')]);
}
function absent(p, type, match = () => true) {
  return assert.rejects(p.next(type, match, 170), /No /);
}

test('Harbor Chat requires consent, routes only to the pair and never leaks into bubbles or saves', async (t) => {
  const env = await setup(t);
  const a = await env.join('Lía'),
    b = await env.join('Rio'),
    c = await env.join('Observer');
  await invite(a, b);
  a.link(b, 'accept');
  await a.next('notice', (n) => n.text.includes('unavailable'));
  a.dm(b, 'not accepted yet');
  await a.next('notice', (n) => n.text.includes('Private message unavailable'));
  await absent(b, 'dm');
  await accept(a, b);
  const text = '¡Llego al andén! 🌙';
  a.send({ t: 'dm', id: b.profile.id, text, sender: c.profile.id, name: 'Forged', at: 1 });
  const both = await Promise.all([a.next('dm'), b.next('dm')]);
  assert.deepEqual(both[0], both[1]);
  assert.equal(both[1].id, a.profile.id);
  assert.equal(both[1].recipient, b.profile.id);
  assert.equal(both[1].text, text);
  assert.ok(Math.abs(Date.now() / 1000 - both[1].at) < 5);
  await Promise.all([absent(c, 'dm'), absent(c, 'contacts'), absent(c, 'chat')]);
  c.send({ t: 'ping', at: 99 });
  await c.next('pong');
  const s = await c.next('state', (s) => s.tick > 8);
  assert.equal(s.players.find((p) => p.id === a.profile.id).chat, '');
  assert.ok(!JSON.stringify(s).includes(text));
  await env.restart();
  const db = new DatabaseSync(env.db, { readOnly: true });
  try {
    const rows = db.prepare('SELECT * FROM contacts').all();
    assert.equal(rows.length, 1);
    assert.deepEqual(Object.keys(rows[0]).sort(), ['accepted', 'hi', 'initiator', 'lo']);
    assert.ok(
      !db
        .prepare('SELECT save FROM profiles')
        .all()
        .some((row) => row.save.includes(text)),
    );
  } finally {
    db.close();
  }
  const next = await env.join('', 'public', a.profile.token);
  assert.equal(next.first.entries[0].status, 'friend');
  assert.equal(next.first.entries[0].id, b.profile.id);
  const other = await env.join('Rio', 'create', b.profile.token);
  next.dm(other, 'different rooms');
  await next.next('notice', (n) => n.text.includes('unavailable'));
  await absent(other, 'dm');
  next.link(other, 'remove');
  await Promise.all([next.book(), other.book()]);
});

test('Harbor Chat validates targets, permits declining, blocks messages and respects saved mutes', async (t) => {
  const env = await setup(t);
  const a = await env.join('Sun'),
    b = await env.join('Moon'),
    c = await env.join('Outsider', 'create');
  for (const id of [a.profile.id, -1, 0, 1.5, null, '2', c.profile.id])
    a.send({ t: 'contact', id, op: 'request' });
  await Promise.all([absent(a, 'contacts'), absent(c, 'contacts')]);
  await invite(a, b);
  b.link(a, 'remove');
  await Promise.all([a.book(), b.book()]);
  await invite(a, b);
  await accept(a, b);
  for (const mode of ['mute', 'block']) {
    b.send({ t: 'social', id: a.profile.id, mode });
    await b.next('contacts', (m) => m.entries[0]?.social === mode);
    a.dm(b, 'hello');
    b.dm(a, 'reply');
    await Promise.all([absent(a, 'dm'), absent(b, 'dm')]);
  }
  await env.restart();
  const aa = await env.join('', 'public', a.profile.token);
  const bb = await env.join('', 'public', b.profile.token);
  assert.equal(bb.first.entries[0].social, 'block');
  aa.dm(bb, 'after reconnect');
  await absent(bb, 'dm');
  bb.send({ t: 'social', id: aa.profile.id, mode: 'clear' });
  await bb.next('contacts', (m) => m.entries[0]?.social === 'clear');
  aa.dm(bb, 'Together again');
  assert.equal((await bb.next('dm')).text, 'Together again');
});

test('Harbor Chat shares moderation and chat rate limits, rejects forged peers and withdrawn requests', async (t) => {
  const env = await setup(t);
  const a = await env.join('Taro'),
    b = await env.join('Fin');
  await invite(a, b);
  a.link(b, 'remove');
  await Promise.all([a.book(), b.book()]);
  b.link(a, 'accept');
  await b.next('notice', (m) => m.text.includes('unavailable'));
  await invite(a, b);
  await accept(a, b);
  a.dm(b, 'https://example.org');
  await a.next('notice', (m) => m.text.includes('filtered'));
  a.send({ t: 'chat', channel: 'session', text: 'public text' });
  await b.next('chat');
  a.dm(b, 'x'.repeat(140));
  assert.equal((await b.next('dm')).text.length, 100);
  a.dm(b, 'last');
  assert.equal((await b.next('dm')).text, 'last');
  a.dm(b, 'too many');
  await a.next('notice', (m) => m.text.includes('turn'));
  await absent(b, 'dm');
});

test('Harbor Chat keeps same-name travelers distinct, handles offline acceptance and throttles repeated requests', async (t) => {
  const env = await setup(t);
  const a = await env.join('Pen');
  const b = await env.join('Pal');
  const other = await env.join('Pal');
  await invite(a, b);
  // Requesting each other cannot bypass the explicit Accept action.
  b.link(a, 'request');
  await b.next('notice', (m) => m.text.includes('already listed'));
  await a.close();
  await b.next('state', (m) => m.online.every((p) => p.id !== a.profile.id));
  b.link(a, 'accept');
  await b.book('friend');
  b.send({ t: 'social', id: a.profile.id, mode: 'mute' });
  await b.next('contacts', (m) => m.entries[0]?.social === 'mute');
  b.send({ t: 'social', id: a.profile.id, mode: 'clear' });
  await b.next('contacts', (m) => m.entries[0]?.social === 'clear');
  const renamed = await env.join('Pencil', 'public', a.profile.token);
  assert.equal(renamed.first.entries[0].id, b.profile.id);
  renamed.dm(b, 'Hello again');
  assert.equal((await b.next('dm')).id, renamed.profile.id);
  other.dm(renamed, 'An impostor');
  await other.next('notice', (m) => m.text.includes('unavailable'));
  await Promise.all([
    absent(other, 'dm'),
    absent(other, 'contacts'),
    absent(renamed, 'dm', (m) => m.id === other.profile.id),
  ]);
  for (let i = 0; i < 11; i++) renamed.link(b, 'request');
  await renamed.next('notice', (m) => m.text.includes('Too many contact requests'));
  await absent(b, 'contacts');
});
