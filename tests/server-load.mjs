import assert from 'node:assert/strict';
import { monitorEventLoopDelay } from 'node:perf_hooks';
import { connect } from './server-helpers.mjs';
import { startServer } from './rust-server.mjs';

const count = 16;
const server = await startServer({ db: ':memory:', port: 0, host: '127.0.0.1' });
const delay = monitorEventLoopDelay({ resolution: 5 });
let timer;
try {
  const clients = await Promise.all(Array.from({ length: count }, () => connect(server.port)));
  const profiles = await Promise.all(clients.map((c, i) => c.login('Rider ' + i)));
  assert.equal(new Set(profiles.map((p) => p.id)).size, count);
  const full = await connect(server.port);
  full.send({ t: 'hello', name: 'Spare', room: 'public' });
  assert.match((await full.next('error')).text, /full/);
  await full.close();
  await Promise.all(clients.map((c) => c.next('state', (s) => s.players.length === count)));
  const samples = [];
  const stats = clients.map(() => ({ states: 0, bytes: 0, ack: 0, moved: false }));
  for (const [i, c] of clients.entries()) {
    c.socket.on('message', (data) => {
      const m = JSON.parse(data.toString());
      if (m.t === 'pong') samples.push(performance.now() - m.at);
      if (m.t !== 'state') return;
      stats[i].states++;
      stats[i].bytes += data.length;
      stats[i].ack = m.ack;
      stats[i].moved ||= m.players.some((p) => p.id !== profiles[i].id && p.x !== 720);
    });
  }
  let seq = 0;
  const start = performance.now();
  delay.enable();
  timer = setInterval(() => {
    seq++;
    for (const [i, c] of clients.entries()) {
      c.send(
        { t: 'input', seq, dx: Math.floor((seq + i) / 30) % 2 ? 1 : -1, dy: 0, sprint: i % 2 === 0 },
        true,
      );
      if (seq % 15 === 0) c.send({ t: 'ping', at: performance.now() });
    }
  }, 1000 / 30);
  await new Promise((resolve) => setTimeout(resolve, 8000));
  clearInterval(timer);
  const seconds = (performance.now() - start) / 1000;
  await Promise.all(clients.map((c) => c.next('state', (s) => s.ack === seq)));
  delay.disable();
  samples.sort((a, b) => a - b);
  const minimumHz = Math.min(...stats.map((s) => s.states / seconds));
  const report = {
    clients: count,
    seconds: +seconds.toFixed(2),
    inputsPerClient: seq,
    minSnapshotHz: +minimumHz.toFixed(2),
    totalKiBPerSecond: Math.round(stats.reduce((sum, s) => sum + s.bytes, 0) / seconds / 1024),
    p95LocalPingMs: +samples[Math.floor(samples.length * 0.95)].toFixed(2),
    p99LoopDelayMs: +(delay.percentile(99) / 1e6).toFixed(2),
    rejectedSeventeenth: true,
  };
  console.log(JSON.stringify(report, null, 2));
  assert.ok(minimumHz >= 12);
  assert.ok(stats.every((s) => s.ack === seq && s.moved));
  assert.ok(samples.length >= count * 10);
} finally {
  clearInterval(timer);
  delay.disable();
  await server.close();
}
