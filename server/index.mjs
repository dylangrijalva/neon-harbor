import { createServer } from 'node:http';
import { WebSocket, WebSocketServer } from 'ws';
import { openStore } from './storage.mjs';
import { createWorld } from './world.mjs';
import { hz } from './rules.mjs';

export async function startServer({
  port = Number(process.env.PORT ?? 8787),
  host = process.env.HOST || '127.0.0.1',
  db = process.env.DB_PATH || '.local/neon-harbor.sqlite',
  origin = process.env.ALLOWED_ORIGIN,
  calendarRate = 1,
} = {}) {
  const world = createWorld(openStore(db), calendarRate);
  const server = createServer((req, res) => {
    const healthy = req.url === '/health';
    res.writeHead(healthy ? 200 : 404, { 'Content-Type': 'application/json', 'Cache-Control': 'no-store' });
    res.end(
      JSON.stringify(healthy ? { ok: true, players: world.players() } : { error: 'Use WebSocket on /ws' }),
    );
  });
  const wss = new WebSocketServer({ noServer: true, maxPayload: 4096, perMessageDeflate: false });
  server.on('upgrade', (req, socket, head) => {
    socket.on('error', () => socket.destroy());
    const presented = req.headers.origin;
    const allowed = origin
      ? presented === origin
      : ['http://', 'https://'].some((s) => presented === s + req.headers.host);
    if ((presented && !allowed) || !['/', '/ws'].includes(req.url)) {
      socket.end('HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n');
      return;
    }
    wss.handleUpgrade(req, socket, head, (ws) => wss.emit('connection', ws));
  });
  wss.on('connection', (ws) => {
    let client;
    let budget = 100;
    let last = performance.now();
    ws.alive = true;
    ws.lastInput = performance.now();
    const login = setTimeout(() => ws.close(4000, 'Login timeout'), 10000);
    const send = (msg) => {
      if (ws.readyState !== WebSocket.OPEN) return;
      if (ws.bufferedAmount > 512 * 1024) return ws.terminate();
      ws.send(JSON.stringify(msg));
    };
    ws.on('error', () => ws.terminate());
    ws.on('close', () => {
      clearTimeout(login);
      world.disconnect(client);
    });
    ws.on('pong', () => {
      ws.alive = true;
    });
    ws.on('message', (data) => {
      ws.alive = true;
      const now = performance.now();
      ws.lastInput = now;
      budget = Math.min(100, budget + (now - last) * 0.065) - 1;
      last = now;
      if (budget < 0) return ws.close(1008, 'Message rate');
      let msg;
      try {
        msg = JSON.parse(data.toString('utf8').replace(/\0$/, ''));
      } catch {
        return ws.close(1007, 'Invalid JSON');
      }
      if (!msg || typeof msg.t !== 'string') return;
      if (client) return world.message(client, msg);
      if (msg.t !== 'hello') return;
      client = world.join(msg, send, (code, reason) => ws.close(code, reason));
      if (client) clearTimeout(login);
    });
  });
  try {
    await new Promise((resolve, reject) => {
      server.once('error', reject);
      server.listen(port, host, resolve);
    });
  } catch (error) {
    world.close();
    throw error;
  }
  const simulation = setInterval(world.step, 1000 / hz);
  const heartbeat = setInterval(() => {
    for (const ws of wss.clients) {
      if (!ws.alive) {
        ws.terminate();
        continue;
      }
      ws.alive = false;
      // Native GameMaker sends regular input and application-level pings.
      // Empty control pings cause a protocol close on the macOS VM.
      if (performance.now() - ws.lastInput > 10000) ws.ping();
    }
  }, 15000);
  return {
    port: server.address().port,
    async close() {
      clearInterval(simulation);
      clearInterval(heartbeat);
      for (const ws of wss.clients) ws.terminate();
      wss.close();
      await new Promise((resolve) => server.close(resolve));
      world.close();
    },
  };
}

if (import.meta.main) {
  const service = await startServer();
  console.log('Neon Harbor listening on ' + (process.env.HOST || '127.0.0.1') + ':' + service.port);
  const stop = () => service.close().then(() => process.exit(0));
  process.once('SIGINT', stop);
  process.once('SIGTERM', stop);
}
