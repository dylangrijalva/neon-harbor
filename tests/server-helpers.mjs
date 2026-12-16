import { WebSocket } from 'ws';
import { once } from 'node:events';

export async function connect(port, path = '/ws') {
  const socket = new WebSocket('ws://127.0.0.1:' + port + path);
  const queue = [];
  const listeners = new Set();
  const send = (msg, binary = false) => {
    if (msg.t === 'hello') msg = { v: 1, ...msg };
    socket.send(binary ? Buffer.from(JSON.stringify(msg) + '\0') : JSON.stringify(msg));
  };
  socket.on('message', (data) => {
    const msg = JSON.parse(data.toString());
    for (const listener of listeners) {
      if (listener.match(msg)) {
        listeners.delete(listener);
        listener.resolve(msg);
        return;
      }
    }
    queue.push(msg);
    if (queue.length > 120) queue.shift();
  });
  await once(socket, 'open');
  function next(type, filter = () => true, timeout = 3000) {
    const match = (m) => m.t === type && filter(m);
    const i = queue.findIndex(match);
    if (i !== -1) return Promise.resolve(queue.splice(i, 1)[0]);
    return new Promise((resolve, reject) => {
      const listener = {
        match,
        resolve: (value) => {
          clearTimeout(timer);
          resolve(value);
        },
      };
      const timer = setTimeout(() => {
        listeners.delete(listener);
        reject(new Error('No ' + type + ' matching ' + filter + '\n' + JSON.stringify(queue.at(-1))));
      }, timeout);
      listeners.add(listener);
    });
  }
  async function close() {
    if (socket.readyState === WebSocket.CLOSED) return;
    const closed = once(socket, 'close');
    socket.close();
    await closed;
  }
  return {
    socket,
    send,
    next,
    close,
    async login(name, room = 'public', token = '', binary = false) {
      send({ t: 'hello', name, room, token }, binary);
      return next('welcome');
    },
  };
}
