// Independent, ordinary protocol peers supply repeatable rendering load.
import { connect } from './server-helpers.mjs';
const actors = [];
for (let k = 0; k < 15; k++) {
  const p = await connect(Number(process.env.PORT));
  const look = [
    k % 6,
    (k + 2) % 6,
    (k + 4) % 6,
    k % 6,
    k % 6,
    (k + 3) % 6,
    (k + 1) % 6,
    k % 6,
    k % 5,
    k % 5,
    k % 6,
  ];
  p.send({ t: 'hello', v: 1, name: 'Rider ' + (k + 1), room: 'public', look });
  await p.next('welcome');
  actors.push(p);
}
console.log('Crowd ready');
let seq = 0;
const run = setInterval(() => {
  seq++;
  actors.forEach((p, k) => {
    const stop = 12 + k * 4;
    let dx = seq < stop ? (k % 2 ? 1 : -1) : 0;
    let dy = seq < Math.abs(2 * k - 11) * 2 ? (k % 3 ? 1 : -1) : 0;
    if (seq > 95 && k % 3 === 0) dx = Math.floor((seq + k) / 33) % 2 ? 1 : -1;
    if (seq % 72 === k * 3 && k % 3 !== 0)
      p.send({ t: 'emote', emote: ['wave', 'cheer', 'shrug', 'dance'][k % 4] });
    if (p.socket.readyState === 1) p.send({ t: 'input', seq, dx, dy, sprint: false });
  });
}, 1000 / 30);
process.once('SIGTERM', () => {
  clearInterval(run);
  process.exit(0);
});
