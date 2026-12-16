// Loopback fault injector for the WebSocket protocol. Delay each direction and
// discard selected *application updates*. TCP and WebSocket frames remain valid.
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { parseArgs } from 'node:util';
import { setTimeout as sleep } from 'node:timers/promises';
import { WebSocket, WebSocketServer } from 'ws';
import { connect } from './server-helpers.mjs';
import { startServer } from './rust-server.mjs';

async function proxy(port, upstream, delayMs, every) {
  const server = new WebSocketServer({ host: '127.0.0.1', port, perMessageDeflate: false, maxPayload: 4096 });
  const total = { connections: 0, input: 0, state: 0, lostInput: 0, lostState: 0, upBytes: 0, downBytes: 0 };
  server.on('connection', (client) => {
    const remote = new WebSocket(upstream, { perMessageDeflate: false, handshakeTimeout: 5000 });
    total.connections++;
    const counts = { input: 0, state: 0 };
    const timers = new Set();
    const waiting = [];
    function later(fn) {
      const t = setTimeout(() => {
        timers.delete(t);
        fn();
      }, delayMs);
      timers.add(t);
    }
    function send(to, data, binary) {
      if (to.readyState === WebSocket.OPEN) to.send(data, { binary });
    }
    function forward(to, data, binary, up) {
      // Inspect only the update type. Preserve the byte payload and opcode,
      // including native GameMaker's binary packets with a trailing NUL.
      let type;
      try {
        type = JSON.parse(data.toString('utf8').replace(/\0$/, '')).t;
      } catch {
        /* pass invalid data to authority */
      }
      if ((up && type === 'input') || (!up && type === 'state')) {
        counts[type]++;
        total[type]++;
        if (every && counts[type] % every === 0) {
          total[up ? 'lostInput' : 'lostState']++;
          return;
        }
      }
      total[up ? 'upBytes' : 'downBytes'] += data.length;
      later(() => {
        if (to === remote && remote.readyState === WebSocket.CONNECTING) waiting.push([data, binary]);
        else send(to, data, binary);
      });
    }
    remote.on('open', () => {
      for (const [data, binary] of waiting) send(remote, data, binary);
      waiting.length = 0;
    });
    client.on('message', (data, binary) => forward(remote, data, binary, true));
    remote.on('message', (data, binary) => forward(client, data, binary, false));
    remote.on('error', () => client.close(1011, 'Upstream unavailable'));
    client.on('error', () => remote.terminate());
    client.on('close', () => {
      for (const t of timers) clearTimeout(t);
      if (remote.readyState === WebSocket.CONNECTING) remote.terminate();
      else remote.close();
    });
    remote.on('close', (code, reason) => {
      if (client.readyState !== WebSocket.OPEN) return;
      later(() =>
        client.close(
          (code >= 3000 && code < 5000) || [1000, 1001, 1007, 1008].includes(code) ? code : 1011,
          reason,
        ),
      );
    });
  });
  await once(server, 'listening');
  return {
    port: server.address().port,
    total,
    async close() {
      for (const c of server.clients) c.terminate();
      await new Promise((resolve) => server.close(resolve));
    },
  };
}

const { values } = parseArgs({
  options: {
    port: { type: 'string', default: '8899' },
    upstream: { type: 'string', default: 'ws://127.0.0.1:8787/ws' },
    delay: { type: 'string', default: '65' },
    every: { type: 'string', default: '10' },
    test: { type: 'boolean', default: false },
  },
});
const port = Number(values.port),
  delay = Number(values.delay),
  every = Number(values.every);
assert.ok(Number.isInteger(port) && port >= 0 && port <= 65535, '--port must be 0..65535');
assert.ok(Number.isInteger(delay) && delay >= 0 && delay <= 2000, '--delay must be 0..2000 milliseconds');
assert.ok(Number.isInteger(every) && (every === 0 || every >= 2), '--every must be zero or an integer >=2');
assert.ok(['ws:', 'wss:'].includes(new URL(values.upstream).protocol), '--upstream requires ws:// or wss://');
if (!values.test) {
  const link = await proxy(port, values.upstream, delay, every);
  console.log(
    'Fault proxy ready on 127.0.0.1:' +
      link.port +
      ' with ' +
      delay +
      'ms per direction, drop interval ' +
      every,
  );
  const done = async () => {
    await link.close();
    console.log(JSON.stringify(link.total));
  };
  process.once('SIGINT', done);
  process.once('SIGTERM', done);
} else {
  await testSession();
}

async function testSession() {
  assert.equal(delay, 65, 'Automated scenario requires default delay');
  assert.equal(every, 10, 'Automated scenario requires default loss interval');
  const server = await startServer();
  const wire = await proxy(0, 'ws://127.0.0.1:' + server.port + '/ws', delay, every);
  const started = performance.now();
  const peers = [];
  const pings = [];
  const gaps = [];
  let finalTick = 0;
  async function open() {
    const peer = await connect(wire.port);
    peers.push(peer);
    let previous;
    peer.socket.on('message', (data) => {
      const msg = JSON.parse(data);
      if (msg.t === 'pong') pings.push(performance.now() - msg.at);
      if (msg.t !== 'state') return;
      if (previous !== undefined) gaps.push(msg.tick - previous);
      previous = msg.tick;
      finalTick = Math.max(finalTick, msg.tick);
    });
    return peer;
  }
  try {
    const a = await open();
    const alice = await a.login('Lina', 'create', '', true);
    await a.next('state', (s) => s.online.length === 1);
    const b = await open();
    const bob = await b.login('Nico', alice.room);
    assert.notEqual(alice.id, bob.id);
    await Promise.all([a, b].map((peer) => peer.next('state', (s) => s.players.length === 2)));
    a.send({ t: 'chat', channel: 'nearby', text: 'Rendezvous près du quai 🌊' }, true);
    assert.equal((await b.next('chat')).text, 'Rendezvous près du quai 🌊');
    b.send({ t: 'chat', channel: 'session', text: 'On my way!' });
    assert.equal((await a.next('chat', (m) => m.id === bob.id)).channel, 'session');
    a.send({ t: 'emote', emote: 'highfive' }, true);
    await b.next('state', (s) => s.players.some((p) => p.id === alice.id && p.emote === 'offer'));
    b.send({ t: 'emote', emote: 'highfive' });
    await Promise.all(
      [a, b].map((peer) =>
        peer.next('state', (s) => s.players.length === 2 && s.players.every((p) => p.emote === 'five')),
      ),
    );
    // 66 commands lose 6 updates. 60 sprint ticks carry each player 240 pixels.
    // The next 19 commands lose 2 updates, leaving 17 ticks to reach the terrace.
    for (let seq = 1; seq <= 85; seq++) {
      for (const [peer, sign] of [
        [a, -1],
        [b, 1],
      ]) {
        peer.send(
          { t: 'input', seq, dx: seq <= 66 ? sign : 0, dy: seq <= 66 ? 0 : 1, sprint: true },
          peer === a,
        );
        if (seq % 5 === 0) peer.send({ t: 'ping', at: performance.now() });
      }
      await sleep(34);
      if (seq === 66) {
        const positions = await Promise.all([a, b].map((peer) => peer.next('state', (s) => s.ack === 66)));
        for (const [i, x] of [
          [0, 480],
          [1, 960],
        ]) {
          const me = positions[i].players.find((p) => p.id === [alice.id, bob.id][i]);
          assert.equal(me.x, x);
          assert.equal(me.y, 218);
        }
      }
    }
    const together = await Promise.all(
      [a, b].map((peer) =>
        peer.next(
          'state',
          (s) =>
            s.ack === 85 &&
            s.players.length === 2 &&
            s.players.every((p) => p.inside === 6 && p.x === 240 && p.y === 150),
        ),
      ),
    );
    for (const s of together) assert.equal(s.restored, 0);
    a.send({ t: 'interact' }, true);
    await b.next('state', (s) => s.action === 'Assist!');
    b.send({ t: 'action' });
    for (const peer of [a, b]) {
      const s = await peer.next('state', (s) => s.restored === 1);
      assert.equal(s.coins, 27);
      assert.equal(s.lights[6], true);
    }
    const beforeDrop = finalTick;
    a.socket.terminate();
    await b.next('state', (s) => s.online.length === 1 && s.tick > beforeDrop);
    const resumed = await open();
    const returned = await resumed.login('', alice.room, alice.token, true);
    assert.equal(returned.id, alice.id);
    const state = await resumed.next('state', (s) => s.players.length === 2);
    assert.equal(state.coins, 27);
    assert.equal(state.restored, 1);
    assert.equal(state.players.find((p) => p.id === alice.id).inside, 6);
    resumed.send({ t: 'action' }, true);
    const after = await resumed.next('state', (s) => s.tick >= state.tick + 9);
    assert.equal(after.coins, 27, 'A restored relay must not pay twice');
    assert.equal(confirmedCount(wire.total), 154);
    assert.equal(pings.length, 34);
    assert.ok(wire.total.lostState > 0 && gaps.some((g) => g === 4));
    assert.ok(
      gaps.every((g) => g === 2 || g === 4),
      'Unexpected state order or unplanned gap',
    );
    pings.sort((a, b) => a - b);
    const quantile = (q) => +pings[Math.ceil(pings.length * q) - 1].toFixed(2);
    assert.ok(quantile(0.5) >= 2 * delay - 5);
    assert.ok(quantile(0.95) < 1000, 'Round trip exceeded one second');
    console.log(
      JSON.stringify(
        {
          ...wire.total,
          elapsedSeconds: +((performance.now() - started) / 1000).toFixed(2),
          delayPerDirectionMs: delay,
          discardEvery: every,
          peers: 2,
          pings: pings.length,
          medianRttMs: quantile(0.5),
          p95RttMs: quantile(0.95),
          maxStateGapTicks: Math.max(...gaps),
          acceptedInputsPerPeer: 77,
          terminalAck: 85,
          restored: after.restored,
          coinsAfterResume: after.coins,
        },
        null,
        2,
      ),
    );
  } finally {
    await Promise.all(peers.map((peer) => peer.close()));
    await wire.close();
    await server.close();
  }
}
function confirmedCount(totals) {
  assert.equal(totals.input, 170);
  assert.equal(totals.lostInput, 16);
  return totals.input - totals.lostInput;
}
