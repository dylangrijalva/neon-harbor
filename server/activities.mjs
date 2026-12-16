import { centers, districts, distance, hz, nearest, emotes } from './rules.mjs';
import { resident } from './residents.mjs';
import { relayPrompts, terraceChoice, terraceInteraction, usePrism } from './relay.mjs';

const treasures = [
  'Silk knot',
  'Brass cog',
  'Prism',
  'Sea glass',
  'Quartz',
  'Fern seed',
  'Rail pin',
  'Sky shell',
];
// Faint corner plaques form a second trail through all eight districts.
const plaques = [
  [55, 'Kite line', 'The lanterns map old cable routes.'],
  [1010, 'Cog seal', 'Gear Nine once turned the whole city.'],
  [410, 'Roof stamp', 'The first rooftop belonged to the birds.'],
  [1370, 'Tide mark', 'High tide used to reach this curb.'],
  [650, 'River gauge', 'This river cooled the first generator.'],
  [810, 'Seed bank', 'These roots have crossed the bay.'],
  [320, 'Ticket zero', 'The earliest trains carried only light.'],
  [1120, 'Cloud dial', 'A hundred kites once held this tower.'],
];
const nearPlaque = (p) => distance(p, { x: plaques[p.d][0], y: 282 }) <= 30;
const seats = [240, 720, 1200].map((x) => ({ x, y: 269 }));
const stock = {
  ramen: ['Miso bowl', 4, 'eat'],
  shop: ['Copper cap', 20, 'wear'],
  cafe: ['Mint tea', 3, 'drink'],
  greenhouse: ['Star apple', 2, 'eat'],
  workshop: ['Brass bell', 6, 'wave'],
  laundry: ['Indigo flower', 10, 'wear'],
  library: ['Sky atlas', 5, 'phone'],
};
export function wearableLook(look, unlocked, send) {
  const result = [...look];
  for (const [slot, item] of [
    [8, stock.shop[0]],
    [9, stock.laundry[0]],
  ]) {
    if (look[slot] === 5 && !unlocked.includes(item)) {
      result[slot] = 0;
      send({ t: 'notice', text: 'Buy ' + item + ' to unlock it.' });
    }
  }
  return result;
}

export function droppedItems(room, d, tick) {
  const drops = [];
  for (const x of [480, 960]) {
    const key = d + ':' + x;
    if ((room.cooldowns.get(key) ?? 0) <= tick) drops.push({ x, y: 230, item: treasures[d] });
  }
  return drops;
}

export const building = (p) => districts[p.d].doors[p.inside];
const place = (a, b) => a.d === b.d && a.inside === b.inside;
const nearExit = (p) => Math.abs(p.x - 240) <= 45 && p.y >= 206;
const nearCounter = (p) => distance(p, { x: 240, y: 148 }) <= 90;
const doorAt = (p) => (p.y <= 206 ? centers.findIndex((x) => Math.abs(x - p.x) <= 35) : -1);
const others = (c, radius) =>
  [...c.room.members.values()].filter(
    (peer) => peer !== c && place(c.data, peer.data) && distance(c.data, peer.data) <= radius,
  );
const notice = (c, text) => c.send({ t: 'notice', text });

export function gesture(c, emote, clock) {
  if (!emotes.has(emote)) return;
  c.emote = emote;
  c.emoteEnd = clock.tick + (['sit', 'sleep', 'umbrella'].includes(emote) ? 60 : 3) * hz;
  if (emote === 'dance' && clock.event && clock.tick >= c.nextDance) {
    const together = others(c, 120).some((o) => o.emote === 'dance');
    c.data.coins += together ? 5 : 3;
    notice(c, together ? 'Festival duet! +5' : 'Lantern dance! +3');
    c.nextDance = clock.tick + 20 * hz;
    c.dirty = true;
  }
}

export function quest(p) {
  if (!p.delivery) return 'Ask a resident for a delivery.';
  const target = resident(p.delivery.to);
  return 'Find ' + target.name + ' in ' + districts[target.d].name + ' / block ' + (target.i + 1);
}

export function arcade(c, tick) {
  const active = c.game && c.game.end > tick;
  const phase = active ? (tick - c.game.start) % 72 : 0;
  return {
    active: !!active,
    marker: 1 - Math.abs(phase / 36 - 1),
    target: active ? c.game.target : 0.5,
    seconds: active ? Math.ceil((c.game.end - tick) / hz) : 0,
    best: c.data.best,
  };
}

export function prompts(c, npcs, drops, tick) {
  const p = c.data;
  if (p.inside === 6) return relayPrompts(c, npcs, tick);
  if (p.inside !== -1) {
    const action = building(p) === 'arcade' ? (c.game ? 'Stop pulse' : 'Play pulse') : options(p)[0];
    return { hint: nearExit(p) ? 'Exit' : nearCounter(p) ? 'Counter' : 'Meet the host', action };
  }
  const door = doorAt(p);
  const npc = nearest(p, npcs, 40);
  const hint = door !== -1 ? 'Enter ' + districts[p.d].doors[door] : npc ? 'Talk to ' + npc.name : '';
  const drop = nearest(p, drops, 38);
  const action = nearPlaque(p)
    ? 'Read plaque'
    : nearest(p, seats, 35)
      ? 'Sit'
      : drop
        ? 'Pick up ' + drop.item
        : npc
          ? 'Delivery'
          : 'Wave';
  return { hint, action };
}

function options(p) {
  const type = building(p);
  if (stock[type]) {
    const [item, price] = stock[type];
    return ['Buy ' + item + ' / ' + price, 'Sell finds', 'Share a meal'];
  }
  switch (type) {
    case 'arcade':
      return ['Play pulse', 'Sell finds'];
    case 'station':
      return ['Next district', 'Previous district', 'Sell finds'];
    case 'hidden':
      return ['Read the log', 'Sell finds'];
    case 'apartment':
      return ['Sit together', 'Share a meal', 'Sleep'];
    case 'hotel':
      return ['Sleep', 'Share a meal'];
    default:
      return ['Sit together', 'Share a meal'];
  }
}

export function board(c, d, clock) {
  if (!Number.isInteger(d) || !districts[d] || c.trip) return;
  const next = 3 * hz;
  c.trip = { d, tick: clock.tick + next - (clock.tick % next) };
  c.dialogue = null;
  c.game = null;
  notice(c, 'Train to ' + districts[d].name);
}

function relocate(c, x, y, inside) {
  Object.assign(c.data, { inside, x, y, dir: 270 });
  // Discard movement sampled before travel, a door transition or sitting down.
  if (c.inputs.length) c.ack = c.inputs.at(-1).seq;
  c.inputs.length = 0;
  c.dx = c.dy = 0;
  c.sprint = false;
  c.emote = '';
  c.game = null;
  c.dialogue = null;
  c.dirty = true;
}

export function advance(c, clock) {
  if (clock.tick >= c.chatEnd) c.chat = '';
  if (clock.tick >= c.emoteEnd) c.emote = '';
  if (c.trip && clock.tick >= c.trip.tick) {
    const d = c.trip.d;
    c.trip = null;
    c.data.d = d;
    relocate(c, centers[districts[d].doors.indexOf('station')], 211, -1);
    notice(c, 'Arrived in ' + districts[d].name);
  }
  if (c.game && c.game.end <= clock.tick) {
    c.game = null;
    notice(c, 'Out of time. F to retry.');
  }
}

function play(c, clock) {
  const { tick } = clock;
  if (!c.game) {
    c.game = { start: tick, end: tick + hz * 8, target: 0.24 + Math.random() * 0.52 };
    return notice(c, 'Pulse! Tap F inside the target.');
  }
  const { marker, target } = arcade(c, tick);
  c.game = null;
  const error = Math.abs(marker - target);
  if (error > 0.13) return notice(c, 'Missed! F to retry.');
  const score = Math.round((1 - error) * 100);
  c.data.coins += 5;
  c.data.best = Math.max(c.data.best, score);
  c.dirty = true;
  gesture(c, 'dance', clock);
  notice(c, 'Pulse ' + score + '! +5 coins');
  for (const peer of others(c, 480)) notice(peer, c.data.name + ' scored ' + score + '!');
}

function collect(c, drop, clock) {
  if (c.data.items.length >= 24) return notice(c, 'Bag full. Sell your finds.');
  c.room.cooldowns.set(c.data.d + ':' + drop.x, clock.tick + hz * 40);
  c.data.items.push(drop.item);
  c.data.coins += 2;
  c.dirty = true;
  gesture(c, 'pickup', clock);
  notice(c, drop.item + ' found! +2');
}

function deliver(c, npc, clock) {
  const p = c.data;
  if (!p.delivery) {
    const source = resident(npc.id);
    const to = -(((source.d + 1) % 8) * 6 + ((source.i + 2) % 6) + 1);
    p.delivery = { from: npc.id, to };
    gesture(c, 'pickup', clock);
    notice(c, quest(p));
  } else if (p.delivery.to === npc.id) {
    const partners = others(c, 88).filter((o) => o.data.delivery?.to === npc.id);
    for (const member of [c, ...partners]) {
      member.data.delivery = null;
      member.data.completed++;
      member.data.coins += partners.length ? 18 : 12;
      member.dirty = true;
      gesture(member, 'wave', clock);
      notice(member, partners.length ? 'Team delivery! +18 each' : 'Delivered! +12');
    }
  } else {
    return notice(c, quest(p));
  }
  c.dirty = true;
}

export function use(c, item, clock) {
  const p = c.data;
  const index = p.items.indexOf(item);
  if (index === -1) return;
  if (item === 'Core prism') return usePrism(c, clock.tick);
  const type = Object.values(stock).find((s) => s[0] === item)?.[2];
  if (!type) return notice(c, 'Sell this at a counter.');
  if (type === 'wear') p.look[item === 'Copper cap' ? 8 : 9] = 5;
  if (type === 'eat' || type === 'drink') p.items.splice(index, 1);
  c.dirty = true;
  gesture(c, type === 'wear' ? 'wave' : type, clock);
  notice(c, item + (type === 'wear' ? ' equipped!' : '!'));
}

function share(c, clock) {
  const meal = c.data.items.find((item) => ['Miso bowl', 'Mint tea', 'Star apple'].includes(item));
  const friends = others(c, 112);
  if (!meal || !friends.length) return notice(c, 'Bring food and a friend nearby.');
  use(c, meal, clock);
  for (const peer of friends) {
    gesture(peer, meal === 'Mint tea' ? 'drink' : 'eat', clock);
    notice(peer, c.data.name + ' shared ' + meal + '!');
  }
  notice(c, 'Shared ' + meal + '!');
}

function counter(c, choice, clock) {
  const p = c.data;
  const label = options(p)[choice];
  const type = building(p);
  if (label === 'Sell finds') {
    const finds = p.items.filter((item) => treasures.includes(item));
    if (!finds.length) return notice(c, 'Find glints in the street first.');
    p.items = p.items.filter((item) => !treasures.includes(item));
    p.coins += finds.length * 5;
    notice(c, 'Sold finds for ' + finds.length * 5);
  } else if (label === 'Share a meal') {
    return share(c, clock);
  } else if (label === 'Next district' || label === 'Previous district') {
    return board(c, (p.d + (choice === 0 ? 1 : 7)) % 8, clock);
  } else if (label === 'Play pulse') {
    return play(c, clock);
  } else if (label === 'Read the log') {
    return notice(c, 'Core log: the harbor runs on tides.');
  } else if (label === 'Sleep' || label === 'Sit together') {
    return gesture(c, label === 'Sleep' ? 'sleep' : 'sit', clock);
  } else if (stock[type] && choice === 0) {
    const [item, cost, kind] = stock[type];
    if (kind === 'wear' && p.unlocked.includes(item)) return use(c, item, clock);
    if (p.coins < cost) return notice(c, 'Need ' + (cost - p.coins) + ' more coins.');
    if (p.items.length >= 24) return notice(c, 'Bag full. Sell your finds.');
    p.items.push(item);
    p.coins -= cost;
    if (kind === 'wear') {
      p.unlocked.push(item);
      return use(c, item, clock);
    }
    notice(c, item + ' added!');
  } else return;
  gesture(c, 'interact', clock);
  c.dirty = true;
}

function secret(c, plaque = false) {
  const p = c.data;
  const title = plaque ? plaques[p.d][1] : districts[p.d].name + ' relay';
  const text = plaque ? plaques[p.d][2] : 'Secret relay!';
  if (p.secrets.includes(title)) return notice(c, text);
  p.secrets.push(title);
  p.coins += 8;
  c.dirty = true;
  notice(c, text + ' +8');
}

const greetings = {
  station: 'The line follows the old power cable. Which way are you headed?',
  ramen: 'The soup has been simmering since the first train. Want a bowl?',
  shop: 'The copper in these caps came from the old turbine winding.',
  apartment: 'Come in. You can hear the ferry bells from the window.',
  laundry: 'An indigo flower turned up in the rinse again. It suits you.',
  cafe: 'The mint comes from a little garden above the ticket hall.',
  greenhouse: 'Star apples only ripen when the relay hums. Try one.',
  workshop: 'Ring this little bell and listen for the echo under the street.',
  library: 'The roof paths are hard to see from down here. Take an atlas.',
  hotel: 'The last room overlooks the harbor. Stay for a little while.',
  hidden: 'There is an old shift log tucked inside the control cabinet.',
  arcade: 'Catch the moving line in the gold band with F. Five coins if you can!',
};

function dialog(c, id, name, text, choices, clock) {
  c.dialogue = { id, d: c.data.d, inside: c.data.inside, until: clock.tick + 30 * hz, choices };
  c.send({ t: 'dialogue', id, name, text, choices });
}

export function choose(c, msg, clock) {
  const pending = c.dialogue;
  const p = c.data;
  const { id, choice } = msg;
  if (!pending || pending.id !== id || !Number.isInteger(choice) || !pending.choices[choice]) return;
  c.dialogue = null;
  if (!place(p, pending) || pending.until < clock.tick) return notice(c, 'Talk again to continue.');
  if (p.inside === 6) return terraceChoice(c, choice, clock);
  if (p.inside !== -1) {
    if (nearCounter(p)) return counter(c, choice, clock);
    return notice(c, 'Move closer to the counter.');
  }
  if (choice === 0) return deliver(c, resident(id), clock);
  if (choice === 1) return notice(c, 'Try F by the curb at x' + plaques[p.d][0] + '.');
  if (choice === 2) return share(c, clock);
}

export function interact(c, npcs, action, clock) {
  const p = c.data;
  if (p.inside === 6) return terraceInteraction(c, npcs, action, clock, dialog);
  if (p.inside !== -1) {
    if (action) return counter(c, 0, clock);
    if (nearExit(p)) return relocate(c, centers[p.inside], 211, -1);
    if (!nearCounter(p)) return notice(c, 'Walk up to the counter.');
    const type = building(p);
    return dialog(c, npcs[0].id, npcs[0].name, greetings[type], options(p), clock);
  }
  if (!action) {
    const door = doorAt(p);
    if (door !== -1) {
      relocate(c, 240, 202, door);
      if (building(p) === 'hidden') secret(c);
      return;
    }
  } else {
    if (nearPlaque(p)) return secret(c, true);
    const bench = nearest(p, seats, 35);
    if (bench) {
      const occupied = others(c, 50).filter((o) => o.emote === 'sit');
      const free = [-10, 10].find(
        (offset) => !occupied.some((o) => Math.abs(o.data.x - bench.x - offset) < 10),
      );
      if (free === undefined) return notice(c, 'Both seats are taken.');
      relocate(c, bench.x + free, bench.y, -1);
      return gesture(c, 'sit', clock);
    }
    const drop = nearest(p, droppedItems(c.room, p.d, clock.tick), 38);
    if (drop) return collect(c, drop, clock);
  }
  const npc = nearest(p, npcs, 40);
  if (!npc) return action ? gesture(c, 'wave', clock) : notice(c, 'Stand near a door or resident.');
  if (action) return deliver(c, npc, clock);
  const person = resident(npc.id);
  return dialog(
    c,
    npc.id,
    person.name + ' / ' + person.job,
    person.story,
    [p.delivery ? 'My delivery' : 'Take delivery', 'Any tips?', 'Share a meal'],
    clock,
  );
}
