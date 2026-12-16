import { districts, distance, hz, nearest } from './rules.mjs';
import { residents } from './residents.mjs';

const lines = [
  ['Ibi', 'Pao', 'The lantern lines once carried power from the old core.'],
  ['Alba', 'Kit', 'We saved the last copper coil from the scrapyard.'],
  ['Vivi', 'Len', 'The oldest rooftop signs still answer the relay.'],
  ['Pearl', 'Gus', 'Tides spin the great wheel under these docks.'],
  ['Pip', 'Joss', 'You can hear the core through the tunnel walls.'],
  ['Basil', 'Reed', 'The first saplings grew around the warm cables.'],
  ['Sol', 'Bea', 'The first spark sent a train around the harbor.'],
  ['Ty', 'Aria', 'These blades can restart the harbor in a gale.'],
];
const prize = 'Core prism';
const nearRelay = (p) => distance(p, { x: 240, y: 204 }) <= 62;
const windowTicks = 12 * hz;
const waitTicks = 3 * hz;
const say = (c, text) => c.send({ t: 'notice', text });

export function gridFor(store, room) {
  const lights = districts.map(() => false);
  for (const d of store.restored(room)) lights[d] = true;
  return {
    lights,
    pending: [],
    restore(d) {
      store.restore(room, d);
      lights[d] = true;
    },
  };
}

// Energy already returned to the grid is durable. Unfinished pulses are per live room.
function pendingAt(grid, d, tick) {
  const pulse = grid.pending[d];
  return pulse && tick < pulse.tick + windowTicks ? pulse : null;
}

export function gridState(grid, d, tick) {
  const pulse = pendingAt(grid, d, tick);
  return {
    lights: grid.lights,
    restored: grid.lights.filter(Boolean).length,
    charge: pulse ? Math.ceil((pulse.tick + windowTicks - tick) / hz) : 0,
  };
}

export function terraceLocals(d, time, grid) {
  const { weather, tick } = time;
  const wet = d !== 4 && ['rain', 'heavy', 'storm'].includes(weather);
  return [0, 1].map((i) => {
    const base = residents[d * 6 + i + 1];
    const phase = tick / 80 + i * 3;
    const moving = Math.abs(Math.cos(phase)) > 0.3;
    const dx = moving ? Math.sign(Math.cos(phase)) : 0;
    return {
      id: -200 - d * 2 - i,
      d,
      inside: 6,
      job: i ? 'historian' : 'lamplighter',
      name: lines[d][i],
      look: [...base.look.slice(0, 5), i ? 2 : 1, 3, 0, i ? 0 : 1, 2, 3],
      x: Math.round((i ? 375 : 92) + 15 * Math.sin(phase)),
      y: i ? 219 : 183,
      dir: dx < 0 ? 180 : dx > 0 ? 0 : 270,
      dx,
      dy: 0,
      sprint: false,
      emote: grid.lights[d] ? 'dance' : wet ? 'umbrella' : moving ? '' : 'wave',
      chat: !i && tick % 360 < 86 ? (grid.lights[d] ? 'We have light!' : 'Pulse the relay!') : '',
    };
  });
}

export function relayPrompts(c, npcs, tick) {
  const p = c.data,
    grid = c.room.grid;
  const pulse = pendingAt(grid, p.d, tick);
  let action = 'Pulse relay';
  if (grid.lights[p.d]) {
    action = grid.lights.every(Boolean) && !p.items.includes(prize) ? 'Claim prism' : 'Check grid';
  } else if (pulse) {
    const remaining = Math.ceil((pulse.tick + waitTicks - tick) / hz);
    action = pulse.id !== c.id ? 'Assist!' : remaining > 0 ? 'Wait ' + remaining + 's' : 'Pulse again!';
  }
  const npc = nearest(p, npcs, 45);
  return { action, hint: npc ? 'Talk to ' + npc.name : nearRelay(p) ? action : '' };
}

function checkGrid(c) {
  const lights = c.room.grid.lights;
  const next = lights.indexOf(false);
  if (next !== -1) return say(c, 'Next dark relay: ' + districts[next].name);
  const p = c.data;
  if (p.items.includes(prize)) return say(c, 'All eight lights shine together.');
  if (p.items.length >= 24) return say(c, 'Make bag space for your prism.');
  p.items.push(prize);
  p.coins += 24;
  c.dirty = true;
  say(c, 'All eight lit! Core prism and +24.');
}

function pulse(c, tick) {
  const { room, data: p } = c;
  const grid = room.grid;
  const d = p.d;
  if (grid.lights[d]) return checkGrid(c);
  const first = pendingAt(grid, d, tick);
  c.emote = 'interact';
  c.emoteEnd = tick + hz;
  if (!first) {
    grid.pending[d] = { tick, id: c.id };
    for (const peer of room.members.values()) {
      if (peer !== c && peer.data.inside === 6 && peer.data.d === d)
        say(peer, c.data.name + ' needs a pulse! Press F.');
    }
    return say(c, 'Ask a friend, or pulse again in 3s.');
  }
  const helper = room.members.get(first.id);
  const duet = helper && helper !== c && helper.data.inside === 6 && helper.data.d === d;
  if (!duet && tick - first.tick < waitTicks) return say(c, 'Wait for the relay to charge.');
  grid.restore(d);
  grid.pending[d] = null;
  const participants = duet ? [c, helper] : [c];
  for (const peer of room.members.values()) {
    const text = districts[d].name + ' lit!';
    if (!participants.includes(peer)) {
      say(peer, text);
      continue;
    }
    const amount = duet ? 12 : 6;
    peer.emote = 'wave';
    peer.emoteEnd = tick + hz * 2;
    if (!peer.data.visited.includes(d)) {
      peer.data.visited.push(d);
      peer.data.coins += amount;
      peer.dirty = true;
      say(peer, text + ' +' + amount + (duet ? ' duet' : ''));
    } else say(peer, text);
  }
}

export function terraceInteraction(c, npcs, action, clock, dialog) {
  const p = c.data;
  if (action || nearRelay(p)) return pulse(c, clock.tick);
  const npc = nearest(p, npcs, 45);
  if (!npc) return say(c, 'Meet the locals or visit the center.');
  return dialog(c, npc.id, npc.name, lines[p.d][2], ['How to help?', 'Check grid', 'Pulse relay'], clock);
}

export function terraceChoice(c, choice, clock) {
  if (choice === 0) return say(c, 'Pulse twice, 3s apart, or together!');
  if (choice === 1) return checkGrid(c);
  return pulse(c, clock.tick);
}

export function usePrism(c, tick) {
  c.emote = 'wave';
  c.emoteEnd = tick + 3 * hz;
  for (const peer of c.room.members.values()) {
    if (peer.data.d === c.data.d && peer.data.inside === c.data.inside)
      say(peer, c.data.name + ' recalls all eight lights.');
  }
}
