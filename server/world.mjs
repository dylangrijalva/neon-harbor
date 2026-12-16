import { hz, roomLimit, applyInput, cleanText, clock, freshProfile, moderate, validLook } from './rules.mjs';
import { host, residents, residentPose } from './residents.mjs';
import { gridFor, gridState, terraceLocals } from './relay.mjs';
import {
  advance,
  arcade,
  board,
  building,
  choose,
  droppedItems,
  gesture,
  interact,
  prompts,
  quest,
  use,
  wearableLook,
} from './activities.mjs';

const visible = (c) => {
  const { name, d, inside, look } = c.data;
  return { id: c.id, name, d, inside, look };
};
const actor = (c) => ({
  ...visible(c),
  x: c.data.x,
  y: c.data.y,
  dir: c.data.dir,
  dx: c.dx,
  dy: c.dy,
  sprint: c.sprint,
  emote: c.emote,
  chat: c.chat,
});
const scene = (p) => p.d * 10 + p.inside;
const cell = (p) => (p.inside === -1 ? Math.floor(p.x / 240) : 0);
const key = (p, offset = 0) => scene(p) * 10 + cell(p) + offset;

function neighbors(cells, p) {
  const result = [];
  for (let i = -2; i <= 2; i++) {
    const bucket = cells.get(key(p, i));
    if (bucket) result.push(...bucket);
  }
  return result;
}

function populate(p, time, grid) {
  if (p.inside === 6) return terraceLocals(p.d, time, grid);
  if (p.inside !== -1) return [host(p.d, p.inside, building(p), time.tick)];
  return residents
    .slice(p.d * 6, p.d * 6 + 6)
    .map((r) => residentPose(r, time.minutes, time.weather, time.tick));
}

function snapshot(room, time) {
  const online = [];
  const cells = new Map();
  const scenes = new Map();
  for (const c of room.members.values()) {
    const p = c.data;
    online.push(visible(c));
    if (!cells.has(key(p))) cells.set(key(p), []);
    cells.get(key(p)).push(actor(c));
    if (!scenes.has(scene(p))) {
      scenes.set(scene(p), {
        npcs: populate(p, time, room.grid),
        drops: p.inside === -1 ? droppedItems(room, p.d, time.tick) : [],
      });
    }
  }
  for (const c of room.members.values()) {
    const p = c.data;
    const { npcs, drops } = scenes.get(scene(p));
    const local = npcs.filter((n) => Math.abs(cell(n) - cell(p)) <= 2);
    c.send({
      t: 'state',
      ...time,
      online,
      players: neighbors(cells, p),
      npcs: local,
      ack: c.ack,
      coins: p.coins,
      items: p.items,
      unlocked: p.unlocked,
      quest: quest(p),
      secrets: p.secrets,
      ...gridState(room.grid, p.d, time.tick),
      ...prompts(c, local, drops, time.tick),
      train: c.trip ? Math.ceil((c.trip.tick - time.tick) / hz) : 0,
      drops,
      arcade: arcade(c, time.tick),
    });
  }
}

function enqueue(c, m) {
  if (
    !Number.isSafeInteger(m.seq) ||
    m.seq <= c.lastSeq ||
    !Number.isFinite(m.dx) ||
    !Number.isFinite(m.dy) ||
    Math.abs(m.dx) > 1 ||
    Math.abs(m.dy) > 1 ||
    ![true, false, 0, 1].includes(m.sprint)
  )
    return;
  c.lastSeq = m.seq;
  // A burst must never buy extra movement. Skip stale commands after a stall.
  if (c.inputs.length === 6) c.inputs.shift();
  c.inputs.push({ dx: m.dx, dy: m.dy, seq: m.seq, sprint: !!m.sprint });
}

function chat(c, raw, time) {
  const text = cleanText(raw, 100);
  c.recent = c.recent.filter((t) => time.tick - t < 5 * hz);
  if (c.recent.length >= 4) return c.send({ t: 'notice', text: 'Give others a turn.' });
  c.recent.push(time.tick);
  if (!text || !moderate(text)) return c.send({ t: 'notice', text: 'Message filtered.' });
  c.chat = text;
  c.chatEnd = time.tick + 6 * hz;
  for (const peer of c.room.members.values()) peer.send({ t: 'chat', name: c.data.name, id: c.id, text });
}

export function createWorld(store, calendarRate = 1) {
  const rooms = new Map();
  const online = new Map();
  let time = clock(0);

  function disconnect(c) {
    if (!c || online.get(c.id) !== c) return;
    store.save(c);
    online.delete(c.id);
    c.room.members.delete(c.id);
    if (!c.room.members.size) rooms.delete(c.room.code);
  }

  function join(m, send, close) {
    if (typeof m.room !== 'string') {
      send({ t: 'error', text: 'A room code is required.' });
      return;
    }
    const requested = ['create', 'public'].includes(m.room) ? m.room : m.room.trim().toUpperCase();
    const saved = store.find(m.token);
    const previous = saved && online.get(saved.id);
    const name = cleanText(m.name || saved?.data.name, 18);
    if (!name || !moderate(name)) {
      send({ t: 'error', text: 'Choose a different name.' });
      return;
    }
    const look = validLook(m.look)
      ? m.look
      : (previous?.data.look ?? saved?.data.look ?? [2, 1, 0, 1, 2, 4, 1, 1, 0, 0, 1]);
    const code = store.room(requested);
    if (!code) {
      send({ t: 'error', text: 'Unknown room code.' });
      return;
    }
    const room = rooms.get(code) ?? {
      code,
      members: new Map(),
      cooldowns: new Map(),
      grid: gridFor(store, code),
    };
    if (room.members.size >= roomLimit && previous?.room !== room) {
      send({ t: 'error', text: 'Room full. Try a private room.' });
      return;
    }
    if (previous) {
      saved.data = previous.data;
      disconnect(previous);
      previous.send({ t: 'replaced' });
      previous.close(4001, 'Profile resumed');
    }
    const notices = [];
    const accepted = wearableLook(look, saved?.data.unlocked ?? [], (msg) => notices.push(msg));
    const profile = saved ?? store.create(freshProfile(name, accepted));
    const c = {
      id: profile.id,
      data: profile.data,
      room,
      send,
      close,
      dirty: true,
      inputs: [],
      ack: 0,
      lastSeq: -1,
      dx: 0,
      dy: 0,
      sprint: false,
      emote: '',
      chat: '',
      recent: [],
      chatEnd: 0,
      emoteEnd: 0,
      nextDance: 0,
      nextAction: 0,
      game: null,
      trip: null,
      dialogue: null,
    };
    Object.assign(c.data, { name, look: accepted });
    online.set(c.id, c);
    room.members.set(c.id, c);
    rooms.set(code, room);
    send({ t: 'welcome', id: c.id, room: code, token: profile.token });
    for (const msg of notices) send(msg);
    return c;
  }

  function message(c, m) {
    if (online.get(c.id) !== c) return;
    switch (m.t) {
      case 'input':
        return enqueue(c, m);
      case 'ping':
        if (Number.isFinite(m.at)) c.send({ t: 'pong', at: m.at });
        return;
      case 'chat':
        return chat(c, m.text, time);
      case 'emote':
        return gesture(c, m.emote, time);
      case 'look':
        if (validLook(m.look)) {
          c.data.look = wearableLook(m.look, c.data.unlocked, c.send);
          c.dirty = true;
        }
        return;
      case 'travel':
        return board(c, m.d, time);
      case 'choice':
        return choose(c, m, time);
      case 'use':
        return use(c, m.item, time);
      case 'interact':
      case 'action':
        if (time.tick < c.nextAction) return;
        c.nextAction = time.tick + 3;
        return interact(c, populate(c.data, time, c.room.grid), m.t === 'action', time);
    }
  }

  function step() {
    time = clock(time.tick + 1, calendarRate);
    for (const c of online.values()) {
      applyInput(c, c.inputs.shift());
      advance(c, time);
      if (time.tick % (2 * hz) === 0 && c.dirty) {
        store.save(c);
        c.dirty = false;
      }
    }
    if (time.tick % 2 === 0) for (const room of rooms.values()) snapshot(room, time);
  }
  return {
    join,
    disconnect,
    message,
    step,
    players: () => online.size,
    close() {
      for (const c of online.values()) disconnect(c);
      store.close();
    },
  };
}
