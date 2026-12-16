import districts from '../data/world.json' with { type: 'json' };
export { districts };
export const hz = 30;
export const roomLimit = 16;
export const emotes = new Set([
  'wave',
  'dance',
  'laugh',
  'sit',
  'sleep',
  'phone',
  'drink',
  'eat',
  'umbrella',
  'interact',
  'pickup',
]);
export const weatherCycle = ['rain', 'heavy', 'storm', 'fog', 'clear', 'wind'];
export const streets = { left: 10, right: 1430, top: 176, bottom: 286 };
export const interiors = { left: 50, right: 430, top: 138, bottom: 238 };
export const terrace = { left: 30, right: 450, top: 130, bottom: 243 };
export const junction = (x) => [480, 960].find((center) => Math.abs(center - x) <= 40);
export const spawn = { d: 6, inside: -1, x: 720, y: 218, dir: 270 };
export const centers = [120, 360, 600, 840, 1080, 1320];
export const clamp = (v, min, max) => Math.max(min, Math.min(max, v));
export const distance = (a, b) => Math.hypot(a.x - b.x, a.y - b.y);
export const nearest = (p, list, radius) =>
  list.filter((v) => distance(v, p) <= radius).sort((a, b) => distance(p, a) - distance(p, b))[0];

export function freshProfile(name, look) {
  return {
    ...spawn,
    name,
    look,
    coins: 15,
    items: ['Mint tea'],
    unlocked: [],
    secrets: [],
    visited: [],
    best: 0,
    delivery: null,
    completed: 0,
  };
}

export function clock(tick, calendarRate = 1) {
  const seconds = (tick * calendarRate) / hz;
  const minutes = (1110 + seconds * 2) % 1440;
  const weather = weatherCycle[Math.floor(seconds / 120) % weatherCycle.length];
  const event = minutes >= 1150 && minutes < 1320 ? 'Lantern dance' : '';
  return { tick, minutes, weather, event };
}

export function cleanText(raw, limit) {
  if (typeof raw !== 'string') return '';
  return raw
    .normalize('NFKC')
    .replace(/[\p{Cc}\p{Cf}<>]/gu, ' ')
    .replace(/\s+/g, ' ')
    .trim()
    .slice(0, limit);
}
export function moderate(text) {
  // Small local safeguard, with server-specific additions supplied at launch.
  const extra = (process.env.CHAT_BLOCKED_WORDS || '')
    .toLowerCase()
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  const words = text.toLowerCase().match(/[\p{L}\p{N}]+/gu) ?? [];
  return (
    !/(?:https?:|www\.|discord\.gg|\b(?:kill yourself|kys|fuck|shit|cunt|bitch|asshole)\b)/i.test(text) &&
    !words.some((w) => extra.includes(w))
  );
}
export const validLook = (look) =>
  Array.isArray(look) && look.length === 11 && look.every((n) => Number.isInteger(n) && n >= 0 && n < 6);

export function applyInput(client, input) {
  const p = client.data;
  const dx = input?.dx ?? 0,
    dy = input?.dy ?? 0;
  const magnitude = Math.hypot(dx, dy);
  client.dx = dx;
  client.dy = dy;
  client.sprint = !!input?.sprint && magnitude > 0;
  if (input) client.ack = input.seq;
  if (!magnitude) return;
  if (client.emote !== 'umbrella') client.emote = '';
  p.dir = (360 + (Math.atan2(-dy, dx) * 180) / Math.PI) % 360;
  const step = (client.sprint ? 4 : 2) / magnitude;
  const bounds = p.inside === -1 ? streets : p.inside === 6 ? terrace : interiors;
  p.x = clamp(p.x + dx * step, bounds.left, bounds.right);
  p.y = clamp(p.y + dy * step, bounds.top, bounds.bottom);
  if (p.inside === -1 && dy > 0 && p.y >= streets.bottom && junction(p.x)) {
    Object.assign(p, { junction: junction(p.x), inside: 6, x: 240, y: 150 });
    client.dialogue = null;
  } else if (p.inside === 6 && dy < 0 && p.y <= terrace.top && Math.abs(p.x - 240) <= 42) {
    Object.assign(p, { inside: -1, x: p.junction ?? 480, y: 263 });
    client.dialogue = null;
  } else if (p.inside === -1 && ((dx > 0 && p.x >= streets.right) || (dx < 0 && p.x <= streets.left))) {
    p.d = (p.d + Math.sign(dx) + districts.length) % districts.length;
    p.x = dx > 0 ? streets.left : streets.right;
    client.dialogue = null;
  }
  client.dirty = true;
}
