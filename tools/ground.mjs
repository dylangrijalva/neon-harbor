// Neon Harbor: one cutaway for every street address. Run node tools/ground.mjs.
// All geometry is on a blank indexed 480 × 270 grid. World-space contact rows
// and the counter openings match nh_floor_bounds, nh_fixtures and nh_host.
// No source images are loaded. An address owns its own deterministic seed.
import { readFileSync, writeFileSync, mkdirSync } from 'node:fs';
import { PNG } from 'pngjs';
import { swatches, closest } from './palette.mjs';

const sites = JSON.parse(readFileSync('data/buildings.json'));
const W = 480,
  H = 270;
const colors = swatches.map((s) => Buffer.from(s.slice(1), 'hex'));
const { floor, round, abs, sin, cos, PI, sqrt, min, max } = Math;

// Each ramp travels from contact shadow through local color to reflected
// light. These are palette indices, including the glints and colored glass.
const ink = 3,
  night = 19,
  violet = 30,
  gold = 206,
  paper = 242,
  white = 253;
const brass = [25, 45, 77, 134, 206, 233],
  oak = [25, 40, 69, 112, 153, 207],
  cedar = [24, 35, 78, 115, 155, 207],
  steel = [19, 38, 49, 72, 116, 210],
  jade = [19, 22, 43, 76, 121, 198],
  blue = [14, 38, 44, 70, 116, 184],
  plum = [19, 30, 57, 85, 148, 211],
  coral = [24, 35, 55, 102, 186, 226],
  indigo = [7, 19, 39, 52, 107, 194],
  sage = [22, 36, 47, 81, 136, 187],
  milk = [30, 60, 112, 160, 209, 253],
  teak = [19, 25, 45, 65, 126, 183];
// The walking surface is a step cooler and darker than the furniture.
const slate = [3, 19, 38, 72, 116, 210];
const midnight = [3, 7, 19, 39, 107, 194];
const canal = [3, 14, 22, 43, 76, 121];
const cherry = [3, 24, 35, 78, 115, 155];
const walnut = [3, 25, 40, 69, 112, 153];
const districts = [
  // Trim, fabric, light, spark, flooring. A merchant's textiles and fittings
  // continue the district vocabulary even in a borrowed ground-floor plan.
  [cedar, jade, 225, 211, oak],
  [steel, brass, 203, 225, slate],
  [indigo, plum, 211, 200, midnight],
  [blue, jade, 206, 198, blue],
  [jade, steel, 193, 217, canal],
  [sage, oak, 219, 195, sage],
  [blue, brass, 233, 206, slate],
  [milk, blue, 246, 223, oak],
];
let grid, seed, site, d, k, A, B, light, spark, stone, lights, floorY;
const chance = (n) => random(100) < n;
function random(n) {
  seed ^= seed << 13;
  seed ^= seed >>> 17;
  seed ^= seed << 5;
  return floor(((seed >>> 0) / 4294967296) * n);
}
const pick = (a) => a[random(a.length)];
function dot(x, y, c) {
  x = round(x);
  y = round(y);
  if (x >= 0 && x < W && y >= 0 && y < H) grid[y * W + x] = c;
}
function box(x, y, w, h, c) {
  x = round(x);
  y = round(y);
  w = round(w);
  h = round(h);
  const l = max(0, x),
    r = min(W, x + w);
  if (l >= r) return;
  for (let j = max(0, y); j < min(H, y + h); j++) grid.fill(c, j * W + l, j * W + r);
}
function line(x, y, u, v, c) {
  const steps = max(abs(round(u) - round(x)), abs(round(v) - round(y)), 1);
  for (let i = 0; i <= steps; i++) dot(x + ((u - x) * i) / steps, y + ((v - y) * i) / steps, c);
}
function path(c, ...xy) {
  for (let i = 2; i < xy.length; i += 2) line(xy[i - 2], xy[i - 1], xy[i], xy[i + 1], c);
}
function oval(x, y, rx, ry, c) {
  rx = round(rx);
  ry = round(ry);
  for (let j = -ry; j <= ry; j++) {
    const h = round(rx * sqrt(1 - (j / (ry + 0.2)) ** 2));
    box(x - h, y + j, h * 2 + 1, 1, c);
  }
}
function rim(x, y, rx, ry, c, thickness = 1) {
  const n = round(max(rx, ry) * 7);
  for (let i = 0; i < n; i++) {
    const a = (i * PI * 2) / n;
    box(x + cos(a) * rx, y + sin(a) * ry, thickness, thickness, c);
  }
}
function rect(x, y, w, h, c) {
  box(x, y, w, 1, c);
  box(x, y + h - 1, w, 1, c);
  box(x, y, 1, h, c);
  box(x + w - 1, y, 1, h, c);
}
function cut(x, y, w, h, n, c) {
  box(x, y + n, w, h - n * 2, c);
  for (let j = 0; j < n; j++) {
    const v = n - j;
    box(x + v, y + j, w - 2 * v, 1, c);
    box(x + v, y + h - 1 - j, w - 2 * v, 1, c);
  }
}
function sparkle(x, y, c = white) {
  line(x - 2, y, x + 2, y, c);
  line(x, y - 2, x, y + 2, c);
  dot(x, y, 255);
}
function nail(x, y) {
  box(x - 1, y - 1, 3, 3, night);
  box(x - 1, y - 1, 2, 2, brass[3]);
  dot(x - 1, y - 1, brass[5]);
}
// Broken edge highlights are short contiguous strokes. Keep a dark silhouette
// around an entire object, with the broadest light plane facing the window.
function glint(x, y, span, c) {
  if (span < 5) return;
  box(x, y, min(5, span - 2), 1, c);
  if (span >= 10) box(x + 7, y, 2, 1, c);
}
function beam(x, y, w, h, r = oak) {
  box(x, y, w, h, ink);
  if (h > 2 * w) {
    box(x + 1, y + 1, w - 2, h - 2, r[1]);
    box(x + 1, y + 1, max(1, w - 3), h - 3, r[3]);
    box(x + 1, y + 2, 1, h - 5, r[4]);
    for (let v = y + 8; v < y + h - 6; v += 31) {
      box(x + 1, v, 1, 4, r[5]);
      if (w >= 6) box(x + w - 3, v + 2, 2, 4, r[2]);
    }
    return;
  }
  const depth = max(1, floor(h / 3));
  box(x + 1, y + 1, w - 2, h - 2, r[1]);
  box(x + 1, y + 1, w - 3, h - 3, r[2]);
  box(x + 1, y + 1, w - 3, depth, r[3]);
  box(x + 2, y + 1, w - 5, 1, r[4]);
  box(x + 1, y + 2, 1, h - 4, r[3]);
  glint(x + 3, y + 1, w - 5, r[5]);
  for (let u = x + 22; u < x + w - 10; u += 47) {
    glint(u, y + 1, x + w - u - 2, r[5]);
    if (h >= 8) {
      box(u - 6, y + depth + 2, 7, 1, r[1]);
      box(u - 8, y + depth + 1, 3, 1, r[1]);
    }
  }
}
function inset(x, y, w, h, r = oak, c = r[1]) {
  cut(x, y, w, h, 2, ink);
  cut(x + 1, y + 1, w - 2, h - 2, 1, r[2]);
  box(x + 2, y + 2, w - 4, h - 4, r[0]);
  box(x + 3, y + 3, w - 6, h - 6, c);
  box(x + 2, y + h - 2, w - 4, 1, r[4]);
  box(x + w - 2, y + 2, 1, h - 4, r[3]);
  if (w >= 14 && h >= 10) {
    box(x + 3, y + 3, w - 6, 2, r[1]);
    box(x + 3, y + 5, 2, h - 8, r[1]);
    glint(x + w - 12, y + h - 2, 10, r[5]);
    box(x + 2, y + 1, min(6, w - 4), 1, r[4]);
  }
}
function arc(x, y, rx, ry, c, w = 1) {
  for (let i = 0; i <= rx * 4; i++) {
    const t = (PI * i) / (rx * 4);
    box(x + cos(t) * rx, y - sin(t) * ry, w, w, c);
  }
}
function vault(x, y, w, h, r, fill) {
  // y is top, h includes vertical jambs.
  const radius = min(floor(w / 2), round(h * 0.47));
  for (let i = 0; i < h; i++) {
    const v = i < radius ? round(w * 0.5 * (1 - sqrt(max(0, 1 - ((radius - i) / radius) ** 2)))) : 0;
    box(x + v, y + i, w - 2 * v, 1, fill);
  }
  arc(x + w / 2, y + radius, w / 2, radius, r[0], 4);
  arc(x + w / 2, y + radius, w / 2, radius, r[4], 2);
  box(x, y + radius, 3, h - radius, r[3]);
  box(x + w - 1, y + radius, 3, h - radius, r[3]);
}
function glow(x, y, r, c = light, strength = 0.5) {
  lights.push({ x, y, r, c, strength });
}
function floorShadow(x, y, w, h) {
  oval(x + 2, y + 1, w + 1, h, stone[1]);
  oval(x, y, w - 1, h, night);
  oval(x, y - 1, w - 3, max(1, h - 2), ink);
}
function rope(x, y, u, v, dip, c = brass[3]) {
  for (let i = 0; i <= u - x; i++) {
    const t = i / (u - x),
      a = y + (v - y) * t + dip * t * (1 - t) * 4;
    box(x + i, a, 1, 2, ink);
    dot(x + i, a - 1, c);
  }
}

// A fixture casts three hard-edged pools of local colour. Protect ink and
// glass highlights. The live renderer adds moving light and weather later.
const tints = new Map();
function reflectedColor(base, lamp, step) {
  if (base === ink || base === 0 || base >= 240) return base;
  const key = base + lamp * 256 + step * 65536;
  if (!tints.has(key)) {
    const [r, g, b] = colors[base];
    const [lr, lg, lb] = colors[lamp];
    const gain = [0, 0.035, 0.084, 0.155][step];
    tints.set(key, closest(r + lr * gain, g + lg * gain, b + lb * gain));
  }
  return tints.get(key);
}
function drawLight({ x, y, r, c, strength }) {
  const radius = max(4, round(r * (0.32 + 0.46 * strength)));
  const reach = floor(radius * 0.78);
  for (let dy = -reach; dy <= reach; dy++) {
    const v = round(y) + dy;
    if (v < 0 || v >= H) continue;
    const edge = round(radius * sqrt(1 - (dy / reach) ** 2));
    for (let dx = -edge; dx <= edge; dx++) {
      const u = round(x) + dx;
      if (u < 0 || u >= W) continue;
      // Snap light breaks to the receiving timber or metal plane.
      const snappedX = round(dx / 4) * 4,
        snappedY = round(dy / 3) * 3;
      const zone = snappedX ** 2 + 1.6 * snappedY ** 2;
      const step = zone < radius * radius * 0.21 ? 3 : zone < radius * radius * 0.56 ? 2 : 1;
      if (grid[v * W + u] <= night && step === 1) continue;
      const at = v * W + u;
      grid[at] = reflectedColor(grid[at], c, min(step, 1 + round(strength * 3)));
    }
  }
}
function renderPixels() {
  lights.forEach(drawLight);
  const out = new PNG({ width: W, height: H });
  for (let i = 0; i < grid.length; i++) {
    out.data.set(colors[grid[i]], i * 4);
    out.data[i * 4 + 3] = 255;
  }
  return out;
}

// Wood grain follows the board. A split is drawn with one stepped notch
// and a short return on its lower lip, never a spray of single pixels.
function floorboard(x, y, w, h, r, level) {
  box(x + 1, y + 1, w - 1, h - 1, r[level]);
  box(x + 2, y + 1, w - 3, 1, r[level + 1]);
  box(x + 1, y + 2, 1, h - 3, r[1]);
  const start = x + 7 + random(w - 39);
  const stripe = y + 3 + random(h - 5);
  if (chance(64)) {
    box(start, stripe, 11, 1, r[1]);
    box(start + 10, stripe - 1, 5, 1, r[1]);
    box(start + 17, stripe - 1, 3, 1, r[1]);
    box(start + 5, stripe + 1, 5, 1, r[3]);
  }
  if (chance(44)) glint(start + 12, y + 1, 10, r[4]);
  if (chance(26)) {
    const knot = x + w - 15;
    oval(knot, y + 5, 5, 1, r[1]);
    box(knot - 2, y + 5, 5, 1, r[0]);
    box(knot - 7, y + 6, 5, 1, r[3]);
  }
  box(x + 2, y + h - 1, w - 3, 1, r[max(0, level - 1)]);
  for (const u of [x + 3, x + w - 4]) {
    box(u, y + 3, 2, 2, r[0]);
    dot(u, y + 3, r[3]);
  }
}

function flagstone(x, y, w, h, r, level, industrial) {
  const shade = r[level - 1],
    lit = r[level + 1];
  cut(x + 1, y + 1, w - 1, h - 1, 1, r[level]);
  box(x + 2, y + 1, w - 4, 1, lit);
  box(x + 1, y + 2, 1, h - 5, lit);
  box(x + 2, y + h - 1, w - 4, 1, shade);
  box(x + w - 1, y + 3, 1, h - 5, shade);
  if (chance(36)) {
    glint(x + 3, y + 1, 10, r[min(4, level + 2)]);
    box(x + 2, y + 2, 4, 1, lit);
  }
  if (chance(41)) {
    const u = x + 4 + random(w - 16);
    box(u, y + 4, 7, 1, lit);
    box(u - 2, y + 5, 4, 1, lit);
    box(u + 9, y + 4, 2, 1, lit);
  }
  if (industrial) {
    for (const [u, v] of [
      [x + 3, y + 3],
      [x + w - 5, y + h - 5],
    ]) {
      box(u, v, 3, 3, r[0]);
      box(u, v, 2, 2, r[3]);
      dot(u, v, r[4]);
    }
  } else if (chance(20)) {
    const u = x + 6 + random(w - 18);
    box(u, y + h - 2, 6, 1, shade);
    box(u + 4, y + h - 3, 4, 1, shade);
    box(u + 6, y + h - 4, 2, 1, lit);
  }
}
function pavement() {
  const plank = ['ramen', 'cafe', 'apartment', 'library'].includes(site.kind);
  const industrial = ['workshop', 'laundry', 'hidden'].includes(site.kind);
  const ramp = plank ? [teak, oak, cherry][(d + k) % 3] : stone;
  const shadow = plank || stone === oak ? walnut : d === 4 ? canal : midnight;
  box(0, floorY - 14, W, H - floorY + 14, night);
  const h = plank ? 8 + random(4) : 12 + random(5),
    w = plank ? 67 + random(32) : 24 + random(13);
  const offset = random(w);
  for (let row = 0, y = floorY - 12; y < H; row++, y += h) {
    const start = plank ? -random(w) : offset - w - ((d + k) % 3 === 1 ? (row % 2) * w * 0.5 : 0);
    for (let x = floor(start), col = 0; x < W; x += w, col++) {
      let level = chance(16) ? 1 : 2;
      if (!plank && (d === 2 || site.kind === 'hotel') && (col + row) % 2 === 0) level = 3;
      if (d === 7 && chance(35)) level = 3;
      // Both side returns cast a stepped taper towards the middle of the room.
      const edge = 82 - row * 6;
      const shaded = row === 0 || x + w / 2 < edge || x + w / 2 > W - edge;
      const finish = shaded ? shadow : ramp;
      if (row === 0) level = 1;
      if (plank) floorboard(x, y, w, h, finish, level);
      else flagstone(x, y, w, h, finish, level, industrial && col % 3 === 0);
    }
  }
  // The shadow under the back counter is one uninterrupted band.
  box(0, floorY - 12, W, 4, ink);
  box(0, floorY - 8, W, 2, night);
  // Light from the side windows catches the raised lip of the stones.
  for (const side of [-1, 1]) {
    const center = 240 + side * (90 + 11 * (d % 4));
    for (let row = 1; floorY - 12 + h * row < H - 2; row++) {
      const y = floorY - 11 + h * row;
      const x = center + side * row * 4;
      glint(x, y, 12, ramp[4]);
      if (row % 2) box(x + 12, y, 5, 1, ramp[3]);
      if (row % 3 === 2) box(x - 9, y + 1, 11, 1, ramp[3]);
    }
  }
  // Recessed brass thresholds, service gratings and the unbroken exit lane.
  for (const side of [-1, 1]) {
    const x = 240 + side * (141 + (d % 3) * 13);
    for (let y = floorY - 8; y < 270; y++) {
      const u = x + side * floor((y - floorY) * 0.1);
      box(u, y, 7, 1, night);
      dot(u + 1, y, A[3]);
      dot(u + 4, y, B[3]);
      if (y % 15 === 0) {
        box(u + 1, y, 5, 4, ink);
        box(u + 1, y, 5, 2, brass[3]);
        box(u + 1, y, 2, 1, brass[5]);
      }
    }
    if (industrial) {
      const u = 240 + side * 93;
      inset(u - 17, 239, 35, 10, steel, night);
      for (let j = -12; j <= 12; j += 3) box(u + j, 242, 1, 4, steel[3]);
    }
  }
  beam(0, 261, 179, 9, A);
  beam(301, 261, 179, 9, A);
  for (let x = 0; x < 480; x += 16) if (x < 172 || x > 306) nail(x, 266);
  // Pair of brass end caps around the foyer runner. Their straight front
  // edge keeps the south-facing threshold clear beneath the exit plaque.
  for (const side of [-1, 1]) {
    const x = 240 + side * 65;
    cut(x - 6, 258, 13, 11, 2, ink);
    cut(x - 5, 259, 11, 8, 1, brass[2]);
    box(x - 4, 259, 9, 2, brass[4]);
    box(x - 4, 259, 4, 1, brass[5]);
    nail(x, 264);
  }
}
function walls() {
  box(0, 0, W, H, A[0]);
  const board = site.kind === 'apartment' || site.kind === 'library' || d === 6;
  const recess = d === 4 ? canal : [ink, A[0], A[1], A[2], A[3]];
  const w = board ? 11 + random(4) : 20 + random(13),
    h = board ? 52 : 10 + random(6);
  for (let y = -2, row = 0; y < floorY; y += h, row++) {
    for (let x = -w + (row % 2) * floor(w / 2); x < W; x += w) {
      const inShadow = y < 26 || y + h > floorY - 34 || x < 50 || x + w > 430 || d === 4;
      const r = chance(24) ? B : inShadow ? recess : A;
      const level = chance(38) ? 1 : 2;
      box(x + 1, y + 1, w - 1, h - 1, r[level]);
      box(x + 1, y + 1, w - 2, 1, r[3]);
      box(x + 1, y + 2, 1, h - 3, r[2]);
      if (board) {
        box(x + 3, y + 3, 2, 11 + random(19), r[1]);
        box(x + w - 3, y + 1, 1, h - 2, r[0]);
        box(x + 2, y + 2, 1, 7, r[3]);
        if (chance(50)) nail(x + floor(w / 2), y + 5);
      } else {
        box(x + 2, y + h - 1, w - 4, 1, r[0]);
        if (chance(40)) {
          const u = x + 3 + random(w - 12);
          box(u, y + 2, 6, 1, r[3]);
          box(u + 5, y + 3, 3, 1, r[3]);
        }
        if (chance(24)) box(x + w - 6, y + h - 2, 4, 1, r[0]);
      }
    }
  }
  pavement();
  beam(0, floorY - 22, W, 10, teak);
  beam(0, 4, W, 14, A);
  beam(0, 23, W, 6, brass);
}

// Ornament is drawn by hand on small grids. The same maritime, agricultural
// and railway emblems recur on the hardware, fabrics and station masonry.
const motifs = {
  lotus: ['....+....', '.+.+++.+.', '+.++#++.+', '+++#.#+++', '.+++++++.', '..##+##..', '....#....'],
  anchor: [
    '...+++...',
    '...+.+...',
    '....+....',
    '..##+##..',
    '+...+...+',
    '++..+..++',
    '..+++++..',
    '....+....',
  ],
  wing: ['.....##..', '...##+++.', '..#+..+.+', '.#+..++..', '+#.+++...', '.+##.....', '.+.......'],
  wheel: [
    '...+++...',
    '.+..#..+.',
    '+.+.#.+.+',
    '+..+++..+',
    '+##+.+##+',
    '+..+++..+',
    '+.+.#.+.+',
    '.+..#..+.',
    '...+++...',
  ],
  moon: [
    '....+++..',
    '..+++....',
    '.+++.....',
    '+++....#.',
    '+++...###',
    '.+++...#.',
    '..++++..+',
    '....++++.',
  ],
  cog: [
    '...+++...',
    '.+..#..+.',
    '.+++++++.',
    '..+#.#+..',
    '+++. .+++',
    '..+#.#+..',
    '.+++++++.',
    '.+..#..+.',
    '...+++...',
  ],
  sun: [
    '....+....',
    '.+..+..+.',
    '...+++...',
    '..+###+..',
    '+++###+++',
    '..+###+..',
    '...+++...',
    '.+..+..+.',
    '....+....',
  ],
  fish: ['.......+.', '..++++.++', '.#++++++++', '+++.#+++++', '.++++++.++', '...++..+.'],
  cloud: [
    '...+++...',
    '..+++++..',
    '.+#....+.',
    '++....+++',
    '+.......+',
    '.+++++++.',
    '..#..#...',
    '.#..#....',
  ],
  leaf: [
    '.......++',
    '.....++++',
    '...+++#+.',
    '..+++#++.',
    '.+++#++..',
    '.++#++...',
    '..#+.....',
    '.+.......',
  ],
  rail: [
    '..+++++..',
    '.+..#..+.',
    '.+..#..+.',
    '.+++++++.',
    '.+#+++#+.',
    '..+++++..',
    '..+...+..',
    '.+.....+.',
  ],
  cup: [
    '..#...#..',
    '...#.#...',
    '+++++++..',
    '.+....+++',
    '.+....+.+',
    '..++++++.',
    '....#....',
    '++++++++.',
  ],
  bowl: [
    '..#..#..#',
    '.#..#..#.',
    '..#..#..#',
    '+++++++++',
    '.+#++##+.',
    '..+++++..',
    '...+++...',
    '..+++++..',
  ],
  star: [
    '....+....',
    '...+++...',
    '...+++...',
    '+++###+++',
    '.+##### +',
    '..+###+..',
    '..+...+..',
    '.+.....+.',
  ],
  key: [
    '...+++...',
    '..+...+..',
    '..+...+..',
    '...+++...',
    '....+....',
    '....+++..',
    '....+....',
    '....+++..',
  ],
  bolt: [
    '...++++..',
    '...+++...',
    '..+++....',
    '.+++++++.',
    '....+++..',
    '...+++...',
    '...++....',
    '..+......',
  ],
};
const icons = ['lotus', 'cog', 'star', 'anchor', 'bolt', 'leaf', 'rail', 'wing'];
function crest(x, y, name = icons[d], c = gold, accent = white, s = 1) {
  const m = motifs[name];
  for (let j = 0; j < m.length; j++)
    for (let i = 0; i < m[j].length; i++) {
      const dot = m[j][i];
      if (dot === '+' || dot === '#') box(x + (i - 4) * s, y + (j - 4) * s, s, s, dot === '+' ? c : accent);
    }
}
function seal(x, y, icon = icons[d], r = 12, ramp = A) {
  oval(x, y + 1, r + 2, r + 2, ink);
  oval(x, y, r + 1, r + 1, brass[2]);
  oval(x, y, r, r, ramp[1]);
  rim(x, y, r - 1, r - 1, brass[4]);
  rim(x, y, r - 3, r - 3, ramp[3]);
  if (r > 16) {
    for (let i = 0; i < 8; i++) {
      const u = x + (r - 2) * cos((i * PI) / 4);
      const v = y + (r - 2) * sin((i * PI) / 4);
      box(u - 1, v - 1, 3, 3, brass[1]);
      box(u - 1, v - 1, 2, 2, brass[4]);
      dot(u - 1, v - 1, white);
    }
    path(white, x - 11, y - r + 5, x - 8, y - r + 3, x - 5, y - r + 2);
  }
  crest(x, y + 1, icon, light, paper, r > 14 ? 2 : 1);
}
function pillar(x, y, h, w = 15, r = A) {
  x -= floor(w / 2);
  box(x - 1, y, w + 2, h, ink);
  box(x, y, w, h, r[1]);
  box(x + 1, y, w - 4, h, r[2]);
  box(x + 2, y, 2, h, r[4]);
  box(x + 5, y, w - 10, h, r[3]);
  for (let v = y + 12; v < y + h - 18; v += 42) {
    box(x + 2, v, 2, 6, r[5]);
    box(x + 5, v + 10, 2, 7, r[2]);
    box(x + 6, v + 16, 2, 3, r[2]);
  }
  for (const v of [y, y + 11, y + h - 19, y + h - 7]) {
    beam(x - 3, v, w + 6, 7, r);
    box(x - 1, v + 1, w + 1, 1, brass[4]);
    nail(x + w / 2, v + 4);
  }
}
function pipe(x, y, h, r = steel, w = 9) {
  box(x - 1, y, w + 2, h, ink);
  box(x, y, w, h, r[1]);
  box(x + 1, y, w - 3, h, r[2]);
  box(x + 2, y, 2, h, r[4]);
  box(x + 4, y, w - 7, h, r[3]);
  for (let a = y + 7; a < y + h - 5; a += 24 + random(22)) beam(x - 2, a, w + 4, 5, r);
}
function clock(x, y, r = 13, p = { hour: 10, minute: 3 }, paint = brass) {
  oval(x, y + 2, r + 3, r + 3, ink);
  oval(x, y, r + 2, r + 2, paint[2]);
  rim(x, y, r + 1, r + 1, paint[4]);
  oval(x, y, r - 1, r - 1, ink);
  oval(x, y, r - 2, r - 2, milk[4]);
  oval(x - 1, y - 1, r - 4, r - 4, paper);
  for (let i = 0; i < 12; i++) {
    const ang = (i * PI) / 6;
    box(x + sin(ang) * (r - 4), y - cos(ang) * (r - 4), 1, i % 3 === 0 ? 2 : 1, oak[1]);
  }
  if (p.hour !== null)
    line(x, y, x + sin((p.hour * PI) / 6) * r * 0.5, y - cos((p.hour * PI) / 6) * r * 0.5, ink);
  if (p.minute !== null)
    line(x, y, x + sin((p.minute * PI) / 6) * r * 0.77, y - cos((p.minute * PI) / 6) * r * 0.77, ink);
  dot(x, y, coral[3]);
  dot(x - r * 0.68, y - r * 0.7, white);
}
function scroll(x, y, w, h, icon = icons[d], r = B) {
  box(x + 1, y + 2, w, h, r[0]);
  box(x, y, w, h - 2, r[2]);
  for (let i = 1; i < w - 1; i++) {
    const n = round(2 * sin(i * 0.5));
    box(x + i, y + 2, 1, h - 5 + n, r[i % 9 < 4 ? 2 : 3]);
    dot(x + i, y + h - 5 + n, r[4]);
  }
  beam(x - 3, y, w + 6, 5, brass);
  for (const u of [x + 2, x + w - 3]) box(u, y + 6, 1, h - 13, r[4]);
  crest(x + w / 2, y + h / 2, icon, light, paper, w >= 24 ? 2 : 1);
}
function lantern(x, y, size = 9, r = coral, lit = light, from = 0) {
  line(x, from, x, y - size, ink);
  line(x + 1, from, x + 1, y - size, brass[2]);
  box(x - 2, y - size - 6, 5, 6, night);
  oval(x, y, size + 1, size + 3, ink);
  oval(x, y, size, size + 2, r[2]);
  oval(x - 1, y - 1, size - 2, size, r[3]);
  oval(x - 2, y - 1, round(size * 0.6), size - 2, lit);
  oval(x - 3, y - 2, max(2, round(size * 0.31)), size - 4, white);
  for (let i = -size + 3; i <= size - 3; i += 4) {
    const w = round(sqrt((size + 1) ** 2 - i * i));
    box(x - w, y + i, w * 2, 1, r[2]);
    box(x - size * 0.6, y + i, size, 1, r[4]);
  }
  for (const j of [y - size - 3, y + size]) {
    box(x - size * 0.6 - 1, j, size * 1.2 + 2, 4, ink);
    box(x - size * 0.6, j + 1, size * 1.2, 1, brass[3]);
  }
  box(x - 2, y + size + 4, 5, 5, ink);
  box(x - 1, y + size + 4, 3, 4, r[3]);
  box(x - 1, y + size + 6, 1, 2, brass[4]);
  dot(x, y + size + 4, white);
  glow(x, y, 4 * size, lit, 0.64);
}
function lamp(x, y, h = 11, r = brass, c = light) {
  const w = round(h * 0.65);
  cut(x - w - 2, y - h - 2, w * 2 + 5, h * 2 + 5, 3, ink);
  cut(x - w, y - h, w * 2 + 1, h * 2 + 1, 2, r[3]);
  cut(x - w + 1, y - h + 1, w * 2 - 1, h * 2 - 1, 1, c);
  box(x - w + 3, y - h + 2, w * 2 - 6, h * 2 - 4, white);
  box(x - w + 2, y - h + 3, 2, 4, 255);
  box(x - w + 2, y + h - 3, w * 2 - 3, 2, brass[4]);
  box(x + w - 3, y - h + 1, 1, h * 2 - 4, r[4]);
  for (const u of [x - w + 1, x + w - 2]) box(u, y - h + 1, 1, h * 2 - 1, r[2]);
  for (const j of [y - h - 3, y + h]) beam(x - w - 2, j, w * 2 + 5, 5, r);
  box(x - 1, y - h - 5, 3, 3, r[4]);
  glow(x, y, h * 4, c, 0.83);
}
function pendant(x, y, h = 8, r = brass, c = light) {
  line(x, 0, x, y - h, ink);
  line(x + 1, 0, x + 1, y - h, r[2]);
  for (let v = 9; v < y - h - 6; v += 6) rect(x - 1, v, 4, 4, r[3]);
  lamp(x, y, h, r, c);
}
function book(x, y, h, w, r) {
  // One glancing highlight and two gilt bands make the spine legible at 1x.
  const top = y - h;
  box(x, top, w, h, ink);
  box(x + 1, top + 1, w - 1, h - 2, r[2]);
  box(x + 1, top + 1, max(1, w - 3), h - 3, r[3]);
  box(x + 1, top + 2, 1, h - 5, r[4]);
  box(x + 1, top + 1, w - 2, 1, r[5]);
  box(x + 1, y - 4, w - 1, 1, r[1]);
  box(x + 1, y - 3, w - 2, 1, r[4]);
  if (w >= 6 && h >= 12) {
    box(x + 2, top + 4, w - 3, 4, r[1]);
    box(x + 2, top + 4, w - 4, 2, brass[4]);
  }
}
function books(x, y, w, h = 18) {
  for (let u = x; u < x + w - 3;) {
    const a = min(4 + random(5), x + w - u);
    book(u, y, h - random(6), a, pick([A, B, indigo, oak, cedar, steel, jade, teak]));
    u += a;
  }
}
function figure(x, y, w, h, r, alight = false) {
  // Wheel-thrown bottle or earthenware jar. One pixel on the neck catches light.
  const b = round(w * 0.5);
  box(x - 2, y - h, 5, h, ink);
  box(x - 1, y - h, 3, h, r[3]);
  cut(x - b, y - h * 0.73, w + 1, round(h * 0.73), min(3, b), ink);
  cut(x - b + 1, y - h * 0.73 + 1, w - 1, round(h * 0.73) - 2, min(2, b - 1), r[2]);
  box(x - b + 2, y - h * 0.73 + 2, max(1, b - 1), h * 0.73 - 5, r[3]);
  box(x - 3, y - h - 1, 7, 3, ink);
  box(x - 2, y - h, 5, 1, r[4]);
  box(x - 2, y - h, 2, 1, r[5]);
  box(x - b + 1, y - h * 0.42, w - 1, 3, alight ? white : r[4]);
  box(x - b + 2, y - h * 0.63, 2, 2, white);
  if (w > 8) box(x - b + 2, y - h * 0.42 + 1, 3, 1, r[1]);
  if (alight) glow(x, y - h / 2, 15, r[4], 0.25);
}
function rowOfJars(x, y, w, h = 18) {
  for (let i = x; i < x + w - 7;) {
    const a = 6 + random(6);
    figure(i + floor(a / 2), y, a, h - random(6), pick([jade, brass, cedar, blue, milk, indigo]), chance(12));
    i += a + 1 + random(2);
  }
}
function ceramic(x, y, w = 16, r = milk, filled = false) {
  const h = round(w * 0.43);
  for (let j = 0; j < h; j++) {
    const u = round(w * 0.28 + j * 0.53);
    box(x - u, y - j, u * 2 + 1, 1, ink);
    if (j > 0) box(x - u + 1, y - j, u * 2 - 1, 1, r[2]);
    if (j > 1) box(x - u + 1, y - j, u * 1.25, 1, r[j > h * 0.55 ? 4 : 3]);
  }
  oval(x, y - h - 1, round(w * 0.5) + 1, 2, ink);
  oval(x, y - h, round(w * 0.5), 2, r[4]);
  oval(x, y - h, round(w * 0.5) - 2, 1, filled ? brass[3] : r[2]);
  if (filled) {
    box(x - 4, y - h - 1, 5, 2, white);
    dot(x + 2, y - h - 1, 187);
  }
  dot(x - 4, y - h, white);
}
function kettle(x, y, r = jade) {
  rim(x, y - 14, 8, 8, ink, 4);
  rim(x + 9, y - 9, 5, 5, ink, 4);
  rim(x + 1, y - 13, 8, 8, brass[3], 2);
  rim(x + 10, y - 8, 5, 5, r[3], 2);
  oval(x, y - 7, 10, 8, ink);
  oval(x, y - 7, 9, 7, r[2]);
  oval(x - 3, y - 8, 5, 5, r[3]);
  path(r[3], x - 8, y - 5, x - 14, y - 13, x - 17, y - 14);
  path(r[4], x - 9, y - 5, x - 14, y - 12, x - 16, y - 12);
  box(x - 8, y - 14, 17, 2, r[4]);
  box(x - 2, y - 16, 4, 2, brass[4]);
  box(x - 5, y - 11, 4, 2, r[4]);
  box(x - 5, y - 11, 2, 1, white);
  box(x - 3, y - 3, 8, 1, r[1]);
}
function drawer(x, y, w, h, r = oak) {
  inset(x, y, w, h, r, r[2]);
  const center = x + floor(w / 2);
  box(x + 3, y + 3, w - 6, 1, r[3]);
  glint(x + 4, y + 3, 10, r[4]);
  cut(center - 6, y + 4, 13, 6, 1, ink);
  box(center - 5, y + 5, 11, 3, brass[1]);
  box(center - 4, y + 5, 9, 1, brass[4]);
  box(center - 4, y + 5, 4, 1, brass[5]);
  box(center - 3, y + 7, 7, 1, r[3]);
}
function chest(x, y, w, h, r = A) {
  floorShadow(x + w / 2, y, w / 2 + 3, 4);
  box(x, y - h, w, h, ink);
  for (const u of [x + 2, x + w - 7]) {
    box(u, y - 5, 5, 6, ink);
    box(u + 1, y - 5, 3, 4, r[3]);
  }
  beam(x - 2, y - h - 3, w + 4, 7, r);
  for (let j = y - h + 5; j < y - 9; j += 12) drawer(x + 2, j, w - 4, 12, r);
}
function crate(x, y, w, h, r = teak) {
  floorShadow(x + w / 2, y, w / 2 + 3, 4);
  box(x, y - h, w, h, ink);
  for (let j = y - h + 1; j < y - 2; j += 5) beam(x + 1, j, w - 2, 5, r);
  for (const u of [x + 2, x + w - 6]) {
    box(u, y - h, 4, h, r[3]);
    box(u, y - h, 1, h, r[4]);
    nail(u + 2, y - 4);
  }
  for (let i = 0; i < 3; i++) line(x + 3 + i, y - 3, x + w - 6 + i, y - h + 2, r[3]);
  line(x + 3, y - 3, x + w - 6, y - h + 2, r[4]);
}
function stool(x, y, r = cedar) {
  floorShadow(x, y, 15, 4);
  for (const dir of [-1, 1]) {
    for (let i = -1; i <= 2; i++)
      line(x + dir * 7 + i, y - 28, x + dir * 10 + i, y - 1, i === -1 ? ink : i === 0 ? brass[4] : teak[2]);
  }
  beam(x - 9, y - 12, 19, 5, oak);
  oval(x, y - 27, 15, 8, ink);
  oval(x, y - 26, 14, 6, r[0]);
  oval(x, y - 27, 13, 5, r[1]);
  oval(x, y - 29, 13, 4, r[3]);
  oval(x - 1, y - 30, 11, 2, r[4]);
  box(x - 9, y - 30, 7, 1, r[5]);
  box(x - 9, y - 25, 16, 1, r[2]);
  box(x - 8, y - 24, 4, 1, r[4]);
}
function front(x, y, w, bottom, r = A, n = 5) {
  floorShadow(x + w / 2, bottom, w * 0.5 + 5, 5);
  box(x, y, w, bottom - y, ink);
  box(x + 2, y + 3, w - 4, bottom - y - 5, r[1]);
  const pitch = floor((w - 10) / n);
  for (let i = 0; i < n; i++) {
    const u = x + 5 + pitch * i;
    inset(u, y + 7, pitch - 2, bottom - y - 13, r, r[2]);
    if (pitch > 29 && bottom - y > 36) {
      const edge = u + pitch - 10;
      box(edge - 4, y + 15, 5, 2, r[3]);
      box(edge - 2, y + 17, 3, 3, r[3]);
      box(u + 8, bottom - 16, 6, 2, r[1]);
      box(u + 8, bottom - 19, 2, 3, r[1]);
    }
    if (pitch > 22 && bottom - y > 33) rect(u + 5, y + 12, pitch - 12, bottom - y - 23, r[3]);
    nail(u + 2, y + 10);
  }
  beam(x - 2, bottom - 6, w + 4, 6, r);
  beam(x - 4, y, w + 8, 8, brass);
  box(x - 3, y + 1, w + 6, 2, oak[4]);
  box(x + 1, y + 2, w - 3, 1, brass[4]);
  for (let u = x + 5; u < x + w - 14; u += 33) glint(u, y + 2, 11, brass[5]);
  for (const u of [x, x + w - 7]) {
    cut(u, y + 1, 7, 7, 1, ink);
    box(u + 1, y + 2, 5, 5, r[3]);
    nail(u + 3, y + 4);
  }
}
function dial(x, y, r = 8, angle = -0.9) {
  oval(x, y, r + 1, r + 1, ink);
  oval(x, y, r, r, brass[3]);
  oval(x, y, r - 1, r - 1, steel[1]);
  oval(x, y, r - 2, r - 2, milk[4]);
  if (r >= 12) {
    oval(x, y + 2, r - 5, r - 6, paper);
    for (let i = 0; i <= 14; i++) {
      const a = PI * (0.85 + (1.3 * i) / 14),
        u = cos(a),
        v = sin(a);
      const s = r - 3,
        stop = s - (i % 2 ? 1 : 3);
      line(x + s * u, y + s * v, x + stop * u, y + stop * v, i < 10 ? steel[2] : coral[3]);
    }
    box(x - 4, y + 4, 9, 3, steel[2]);
    for (let i = 0; i < 4; i++) dot(x - 3 + i * 2, y + 5, brass[5]);
    dot(x - r * 0.64, y - r * 0.65, white);
  }
  line(x, y, x + cos(angle) * (r - 3), y + sin(angle) * (r - 3), coral[2]);
  oval(x, y, r >= 12 ? 2 : 1, 1, ink);
  dot(x, y, brass[3]);
}
function cable(x, y, w, h, r = steel) {
  pipe(x, y, h, r);
  pipe(x + w, y, h, r);
  for (let j = 0; j < 9; j++) box(x + 4, y + j, w, 1, r[j === 1 ? 4 : j < 5 ? 3 : 2]);
  for (const u of [x + 4, x + w + 4]) {
    oval(u, y + 4, 6, 6, r[1]);
    oval(u, y + 4, 4, 4, r[3]);
    nail(u, y + 4);
  }
}
function leaf(x, y, dir, size = 5, r = sage) {
  const width = round(size * 0.48);
  for (let i = 0; i < size; i++) {
    const u = x + dir * i;
    const v = y - floor(i / 2);
    const half = round(width * 0.5 * sin((PI * i) / size));
    box(u, v - half - 1, 1, half * 2 + 3, ink);
    box(u, v - half, 1, half * 2 + 1, r[2]);
    box(u, v - half, 1, half + 1, i < size * 0.45 ? r[3] : r[4]);
    if (i > 1 && i < size - 1) dot(u, v + 1, r[1]);
    if (i >= size - 4 && i < size - 1) dot(u, v - half, r[5]);
  }
}
function sprig(x, y, h = 20, n = 7, r = sage, flowers = 0) {
  for (let i = 0; i < n; i++) {
    const u = x + random(round(h * 1.2)) - round(h * 0.6),
      v = y - 3 - random(h);
    line(x, y, u, v, r[1]);
    line(x - 1, y, u - 1, v, r[2]);
    const dir = u < x ? -1 : 1;
    leaf(u, v, dir, 5 + random(6), r);
    leaf((x + u) / 2, (y + v) / 2, -dir, 5 + random(4), r);
    if (flowers && chance(63)) flower(u, v - 3, flowers);
  }
}
function flower(x, y, c = 211) {
  oval(x, y, 4, 2, plum[2]);
  oval(x, y, 2, 4, plum[2]);
  oval(x, y - 1, 3, 1, c);
  oval(x, y - 1, 1, 3, c);
  box(x - 1, y - 1, 2, 2, gold);
  dot(x - 1, y - 1, white);
}
function planter(x, y, h = 21, r = cedar, c = 0) {
  floorShadow(x, y, 15, 3);
  sprig(x, y - 12, h, 10, sage, c);
  for (let i = 0; i < 14; i++) {
    const w = 8 + floor(i * 0.31);
    box(x - w, y - i, w * 2, 1, ink);
    if (i > 0) box(x - w + 1, y - i, w * 2 - 2, 1, r[2]);
    if (i > 1) box(x - w + 2, y - i, w, 1, r[3]);
  }
  beam(x - 14, y - 16, 28, 6, r);
  box(x - 9, y - 4, 18, 1, r[4]);
  dot(x - 6, y - 8, r[5]);
}
function vine(x, y, h, c = 0) {
  let a = x;
  for (let i = 0; i < h; i += 4) {
    const b = a + random(7) - 3;
    line(a, y + i, b, y + i + 5, sage[1]);
    line(a + 1, y + i, b + 1, y + i + 5, sage[2]);
    leaf(a, y + i + 4, chance(50) ? 1 : -1, 5 + random(6), chance(28) ? jade : sage);
    if (c && chance(26)) flower(a, y + i + 3, c);
    a = b;
  }
}

// Harbor windows have a fixed orthographic skyline. The space beyond them is
// limited to these openings for the runtime day and weather grade.
function windowBay(x, y, w, h, n = 3) {
  inset(x - 6, y - 6, w + 12, h + 12, brass, night);
  const top = d === 4 ? indigo : blue,
    cloud = d === 4 ? plum : milk;
  for (let i = 0; i < h; i++) box(x, y + i, w, 1, top[min(5, 2 + floor((5 * i) / h))]);
  for (let i = 0; i < 7; i++) {
    const u = random(w - 6),
      v = random(round(h * 0.5));
    const extent = min(6 + random(28), w - u);
    const hue = cloud[3 + random(3)];
    box(x + u, y + v, extent, 1, hue);
    box(x + u + 2, y + v + 1, extent - 4, 2, top[3]);
    box(x + u + 3, y + v, floor(extent / 2), 2, hue);
  }
  const horizon = y + round(h * 0.77);
  for (let z = 0; z < 2; z++) {
    let u = x;
    while (u < x + w) {
      const bw = min(w + x - u, 6 + random(16)),
        roof = horizon - round(h * (0.08 + random(42) / 100)) + round(z * h * 0.12);
      box(u, roof, bw, horizon - roof, top[3 - z]);
      box(u, roof, bw, 2, top[2 - z]);
      box(u + bw - 3, roof + 2, 3, horizon - roof - 2, top[2 - z]);
      if (chance(37)) box(u + 1, roof - 6, 2, 6, top[1]);
      for (let j = roof + 4; j < horizon - 2; j += 5)
        for (let a = 2; a < bw - 1; a += 4) if (chance(68)) box(u + a, j, 2, 2, pick([light, A[3], B[4]]));
      u += bw;
    }
  }
  box(x, horizon, w, y + h - horizon, top[2]);
  box(x, horizon, w, 2, top[1]);
  for (let j = horizon + 2; j < y + h - 1; j += 4) {
    for (let u = x + random(9); u < x + w - 10; u += 13 + random(12)) {
      box(u, j, 5 + random(5), 1, top[3]);
      box(u + 3, j + 1, 4, 1, chance(26) ? light : top[4]);
    }
  }
  for (let i = 1; i < n; i++) beam(x + round((i * w) / n) - 2, y, 4, h, teak);
  if (h > 42) beam(x, y + round(h * 0.34), w, 4, teak);
  beam(x - 8, y + h, w + 16, 7, oak);
}
function casing(x, y, w, h, material = A) {
  inset(x, y, w, h, material, night);
  beam(x - 2, y - 3, w + 4, 7, brass);
  beam(x - 3, y + h - 7, w + 6, 8, material);
  for (const u of [x + 2, x + w - 6]) {
    beam(u, y + 6, 5, h - 12, material);
    nail(u + 2, y + 10);
  }
}
function racks(x, y, w, rows = 3, h = 23, goods = 'jars', r = teak) {
  casing(x, y, w, h * rows + 12, r);
  for (let i = 0; i < rows; i++) {
    const v = y + h * (i + 1) + 3;
    if (goods === 'books') books(x + 8, v, w - 16, h - 5);
    if (goods === 'jars') rowOfJars(x + 8, v, w - 16, h - 5);
    if (goods === 'bowl')
      for (let j = x + 16; j < x + w - 12; j += 18)
        for (let k = 0; k < 2 + random(2); k++) ceramic(j, v - 4 * k, 14, k % 2 ? blue : milk);
    if (goods === 'boxes')
      for (let j = x + 8; j < x + w - 11;) {
        const rw = min(9 + random(10), x + w - j - 7),
          rh = 10 + random(h - 14);
        const tint = pick([A, B, cedar, teak, brass, sage, milk]);
        cut(j, v - rh, rw, rh, 1, ink);
        box(j + 1, v - rh + 1, rw - 2, rh - 2, tint[2]);
        rect(j + 1, v - rh + 1, rw - 2, rh - 2, tint[3]);
        box(j + 1, v - rh + 1, rw - 3, 2, tint[4]);
        box(j + 2, v - rh + 1, min(4, rw - 4), 1, tint[5]);
        box(j + rw - 3, v - rh + 3, 2, rh - 4, tint[1]);
        if (chance(32)) {
          box(j + 2, v - rh + 3, 2, rh - 5, tint[4]);
          box(j + 4, v - rh + 4, rw - 6, 1, light);
          box(j + 5, v - 4, rw - 6, 2, tint[1]);
        } else if (chance(43)) {
          oval(j + rw * 0.5, v - rh * 0.5, 3, 3, tint[1]);
          oval(j + rw * 0.5 - 1, v - rh * 0.5, 2, 2, tint[4]);
          dot(j + rw * 0.5, v - rh * 0.5, white);
        } else {
          box(j + 2, v - rh + 4, max(2, rw - 4), 3, tint[5]);
          dot(j + 4, v - rh + 5, tint[1]);
        }
        j += rw + 1;
      }
    beam(x + 3, v, w - 6, 5, r);
    if (goods === 'boxes')
      for (let j = x + 12; j < x + w - 18; j += 31 + random(18)) {
        box(j, v + 1, 12, 6, ink);
        box(j, v + 1, 11, 5, milk[4]);
        box(j + 1, v + 2, 5, 1, teak[2]);
        box(j + 8, v + 2, 2, 3, coral[3]);
      }
  }
}
function screen(x, y, w, h, r = A) {
  inset(x, y, w, h, r, r[0]);
  for (let i = 5; i < w - 5; i += 6) box(x + i, y + 3, 2, h - 6, r[2]);
  for (let j = 6; j < h - 4; j += 10) box(x + 3, y + j, w - 6, 2, r[3]);
}
function drape(x, y, w, h, r = B) {
  for (let j = 0; j < h; j++) {
    const fall = 0.5 + 0.48 * abs(j / h - 0.64) * 1.6;
    const amount = round(w * fall);
    box(x - 1, y + j, amount + 2, 1, ink);
    for (let i = 0; i < amount; i++) {
      let fold = sin((i / amount) * 25);
      dot(x + i, y + j, fold < -0.55 ? r[1] : fold < 0.25 ? r[2] : fold < 0.85 ? r[3] : r[4]);
    }
  }
  beam(x - 2, y + round(h * 0.64) - 2, w * 0.6, 5, brass);
  for (let i = 0; i < floor(w * 0.65); i++) box(x + i, y + h, 1, 2 + (i % 5), r[2]);
}
function poster(x, y, w, h, icon, r = A) {
  inset(x, y, w, h, brass, r[2]);
  for (let j = 0; j < 3; j++) box(x + 4, y + 4 + j * 2, w - 9 - random(5), 1, r[(j % 2) + 3]);
  crest(x + w / 2, y + h / 2 + 2, icon, paper, light, w > 30 ? 2 : 1);
  for (let j = x + 5; j < x + w - 7; j += 4) box(j, y + h - 7, 3, 2, r[4]);
}
function pennants(x, y, u, v, dip, n = 8) {
  rope(x, y, u, v, dip, brass[4]);
  for (let i = 0; i < n; i++) {
    const f = (i + 0.5) / n,
      a = x + (u - x) * f,
      b = y + (v - y) * f + 4 * dip * f * (1 - f);
    const r = pick([A, B, coral, brass]);
    for (let j = 0; j < 13; j++) {
      const w = 6 - floor(j / 2);
      box(a - w, b + j, w * 2 + 1, 1, r[j < 2 ? 4 : 3]);
      dot(a - w, b + j, r[2]);
      dot(a + w, b + j, r[4]);
    }
    dot(a, b + 5, white);
  }
}
function station() {
  const theme = [cedar, steel, indigo, jade, steel, sage, blue, milk][d];
  // The platform is below a real train opening. The steel frame stays
  // exactly outside the screen row used by the runtime train.
  for (const x of [23, 419]) windowBay(x, 54, 38, 79, 2);
  for (const x of [70, 409]) pillar(x, 17, 172, 15, theme);
  for (const x of [135, 344]) pillar(x, 11, 173, 20, brass);
  windowBay(158, 99, 163, 37, 4);
  casing(146, 16, 188, 81, theme);
  screen(153, 19, 174, 34, teak);
  // Split-flap destination rows, including the indicator that still works.
  for (let j = 0; j < 4; j++) {
    const y = 53 + 9 * j;
    box(155, y, 170, 8, 1);
    for (let i = 0; i < 32; i++) {
      const x = 157 + 5 * i;
      if (i % 10 === 5) continue;
      box(x, y, 4, 7, teak[0]);
      const c = i === 31 ? spark : (j + d) % 4 === 0 ? light : brass[3];
      if (chance(90)) box(x, y + 1, 3, 1, c);
      box(x + random(2) * 2, y + 2, 1, 4, c);
      box(x, y + 4, 3, 1, c);
      if (chance(45)) box(x, y + 6, 3, 1, c);
    }
  }
  for (const side of [-1, 1]) {
    const x = side < 0 ? 81 : 357;
    screen(x, 28, 42, 101, theme);
    inset(x + 3, 42, 36, 52, brass, teak[1]);
    for (let j = 0; j < 6; j++) {
      const cy = 49 + 7 * j;
      box(x + 9, cy, 4, 3, (d + j) % 4 === 0 ? light : brass[4]);
      box(x + 16, cy, random(8) + 11, 1, paper);
      box(x + 16, cy + 2, random(11) + 7, 1, brass[3]);
    }
    seal(x + 20, 114, icons[d], 14, theme);
  }
  // Each interchange has a different load-bearing roof arrangement.
  if (d === 0) {
    for (let j = 0; j < 2; j++) {
      beam(0, 5 + 12 * j, W, 10, j ? jade : cedar);
      for (let x = 2; x < 480; x += 13) oval(x, 13 + j * 12, 5, 3, jade[3]);
    }
    for (const x of [31, 56, 424, 449]) lantern(x, 38 + (x % 5) * 5, 9, coral);
  } else if (d === 1 || d === 4) {
    for (const x of [0, 84, 325, 414]) cable(x, 7, 42, 39, d === 4 ? jade : steel);
    for (const x of [108, 375]) dial(x, 25, 18, d === 1 ? -0.4 : -2.1);
    for (const x of [14, 462]) pipe(x, 6, 151, d === 4 ? steel : brass);
    if (d === 4) for (const x of [40, 66, 390, 412]) vine(x, 10, 42);
  } else if (d === 2) {
    for (const x of [0, 337]) {
      for (let j = 0; j < 6; j++) box(x, 9 + j * 4, 143, 2, j % 2 ? plum[4] : 193);
      pendant(x + 42, 52, 8, indigo, spark);
      seal(x + 86, 32, 'star', 19, plum);
    }
  } else if (d === 3 || d === 7) {
    for (let j = 0; j < 2; j++) {
      const x = j * 330;
      pennants(x, 2, x + 146, 4, 25, 9);
      seal(x + 76, 43, d === 3 ? 'anchor' : 'wing', 16);
    }
  } else if (d === 5) {
    for (const x of [0, 34, 61, 93, 127, 335, 374, 406, 450, 469]) vine(x, 2, 22 + random(52), 211);
  } else {
    for (const x of [76, 403]) {
      arc(x, 58, 51, 52, brass[4], 3);
      clock(x, 56, 24);
      for (const y of [86, 96, 106, 116]) beam(x - 8, y, 16, 6, brass);
    }
  }
  for (const x of [44, 435]) {
    beam(x - 16, 146, 32, 31, theme);
    lamp(x, 132, 11);
  }
  front(134, 154, 208, 191, theme, 5);
  seal(238, 175, 'rail', 13, theme);
  for (const x of [145, 325]) lamp(x, 141, 9, brass, light);
  for (let i = 0; i < 3; i++) book(287 + i * 6, 154, 13 + i * 4, 6, i === 1 ? B : oak);
  // A brass punch with two settings, a coal hopper, midnight moon, ferry,
  // lost route, sapling, stub clock, and wind vane, in line order.
  if (d === 0) {
    dial(197, 145, 7, -0.5);
    dial(211, 145, 7, -2.2);
  }
  if (d === 1) {
    crate(182, 153, 34, 12);
    for (let i = 0; i < 9; i++) oval(185 + random(26), 140 - random(5), 3, 3, steel[1]);
  }
  if (d === 2 || d === 3) seal(197, 140, d === 2 ? 'moon' : 'anchor', 11);
  if (d === 4)
    for (let i = 0; i < 5; i++) {
      box(188 + i * 4, 136 + i * 2, 6, 10, paper);
      dot(190 + i * 4, 139 + i * 2, night);
    }
  if (d === 5) planter(194, 153, 11, sage, 211);
  if (d === 6) clock(199, 142, 9);
  if (d === 7) {
    line(193, 132, 193, 153, brass[4]);
    pennants(191, 131, 218, 136, 0, 2);
  }
  for (const x of [42, 438]) {
    if (d % 2 === 0) planter(x, 201, 30, blue, d ? 211 : 186);
    else {
      crate(x - 18, 199, 36, 25);
      crate(x - 15, 173, 30, 18, A);
    }
  }
}

function bedroom() {
  windowBay(141, 32, 188, 81, 4);
  const fabric = [coral, steel, plum, blue, jade, sage, blue, milk][d];
  for (const x of [110, 321]) drape(x, 14, 46, 109, x === 321 && d === 5 ? jade : fabric);
  beam(105, 11, 261, 9, brass);
  racks(18, 34, 87, 2, 22, 'books', A);
  if (d === 6 || d === 1) clock(61, 105, 16, { hour: d === 1 ? 2 : 8, minute: d === 1 ? null : 10 });
  else poster(39, 87, 41, 43, d === 0 ? 'rail' : d === 4 ? 'cup' : d === 5 ? 'leaf' : 'star', B);
  // Bed in three planes. Turned posts and the nearest quilt edge are below
  // the pillows. Keep an aisle of at least 32 pixels beside the desk.
  floorShadow(112, 193, 78, 7);
  inset(29, 119, 148, 72, oak, teak[1]);
  for (let j = 0; j < 7; j++) beam(35 + j * 20, 125, 17, 35, A);
  for (const u of [28, 173]) {
    pillar(u, 117, 80, 9, oak);
    oval(u, 116, 6, 6, brass[2]);
    oval(u - 1, 114, 4, 4, gold);
  }
  cut(35, 142, 134, 41, 5, milk[1]);
  cut(35, 142, 134, 30, 5, milk[4]);
  for (const x of [52, 107]) {
    cut(x, 137, 44, 19, 4, milk[2]);
    cut(x, 135, 44, 16, 4, paper);
    cut(x + 3, 136, 37, 11, 3, white);
    line(x + 3, 148, x + 9, 146, milk[3]);
  }
  for (let j = 0; j < 34; j++) {
    const u = 40 + round(sin(j * 0.12) * 2);
    box(u, 151 + j, 130, 1, fabric[j < 13 ? 3 : 2]);
    for (let i = 0; i < 13; i++) {
      const v = u + 3 + i * 10 + round(sin(j * 0.33));
      dot(v, 151 + j, fabric[4]);
      if ((i + d) % 3 === 0) box(v + 1, 151 + j, 3, 1, fabric[j < 12 ? 2 : 1]);
      if ((i + d) % 3 === 1 && j < 12) box(v + 1, 151 + j, 2, 1, fabric[4]);
    }
    if (j % 9 === 0) box(u + 1, 151 + j, 128, 1, fabric[4]);
  }
  beam(34, 184, 137, 9, teak);
  for (let i = 41; i < 168; i++) {
    const u = round(151 + sin(i * 0.14) * 1.2 + sin(i * 0.42) * 0.9);
    box(i, u, 1, 5, fabric[2]);
    box(i, u, 1, 3, fabric[4]);
    dot(i, u, fabric[5]);
  }
  for (const x of [55, 83, 111, 139]) crest(x, 173, icons[d], paper, light);
  inset(365, 41, 78, 69, teak, B[1]);
  screen(366, 43, 76, 65);
  rowOfJars(369, 107, 70, 19);
  books(370, 73, 65);
  beam(364, 73, 79, 5, oak);
  beam(364, 107, 79, 6, oak);
  chest(235, 189, 62, 55, A);
  chest(357, 189, 65, 55, A);
  beam(229, 126, 202, 11, oak);
  lamp(364, 110, 12);
  stool(316, 193, fabric);
  if (d === 0 || d === 7) {
    // Aerials on the windowsill, photo and a tabletop microphone.
    for (let i = 0; i < 3; i++) {
      const u = 270 + 16 * i;
      box(u, 91 + i * 3, 2, 32 - i * 3, night);
      line(u - 5, 95 + i * 3, u + 5, 92 + i * 3, brass[4]);
    }
    poster(240, 99, 23, 27, d === 0 ? 'rail' : 'wing', A);
    if (d === 7) {
      beam(323, 122, 17, 4, steel);
      box(331, 109, 2, 14, brass[2]);
      oval(332, 104, 5, 8, steel[2]);
      for (let j = 100; j < 110; j += 3) box(329, j, 7, 1, steel[4]);
    }
  } else if (d === 1) {
    box(261, 119, 50, 7, steel[3]);
    box(299, 123, 12, 28, steel[2]);
    for (let j = 0; j < 7; j++) box(298, 129 + j * 3, 14, 1, steel[5]);
  } else if (d === 2 || d === 5) {
    planter(267, 125, 26, A, d === 2 ? 216 : 186);
    kettle(329, 126, jade);
    if (d === 2) {
      poster(295, 96, 23, 29, 'lotus', blue);
      glow(311, 102, 31, 182, 0.64);
    }
  } else if (d === 4) {
    kettle(283, 126, jade);
    ceramic(309, 126, 12);
    poster(326, 96, 23, 29, 'cup', coral);
  } else {
    for (let j = 0; j < 7; j++) {
      const x = 264 + j * 8,
        y = 110 + abs(j - 3) * 2;
      box(x, y, 7, 12, paper);
      box(x, y + 1, 6, 2, coral[3]);
      dot(x + 3, y + 10, ink);
    }
  }
  for (const x of [11, 459]) {
    planter(x, 210, 33, teak, d === 2 ? 211 : 0);
    vine(x, 5, 48);
  }
  if (d === 5) for (const x of [94, 133, 312, 349, 417]) vine(x, 7, 31 + random(25), 211);
}

function roomFrame() {
  // Walls return down both sides, cutting away above the walkable band.
  for (const dir of [-1, 1]) {
    const x = dir === 1 ? 479 : 0;
    const w = [20, 14, 21, 25, 16, 22, 18, 15][d];
    for (let i = 0; i < w; i++) {
      const u = x - dir * i;
      const base = floorY + 39 - floor(1.9 * i);
      const face = i < 3 ? ink : i < 7 ? A[0] : i % 7 === 0 ? A[2] : A[1];
      box(u, 0, 1, base, face);
      for (let j = 1; j < 11; j++) {
        const edge = base - j * 24;
        box(u, edge, 1, 2, ink);
        if (i > 6) dot(u, edge + 2, A[3]);
      }
      box(u, base, 1, 5, ink);
      dot(u, base - 1, brass[4]);
    }
    const timber = [ink, A[0], A[1], A[2], A[3], A[4]];
    pillar(x - dir * w, 0, floorY + 7, 11, timber);
    const rear = x - dir * (w + 8);
    if (d === 1 || d === 4) pipe(rear - 3, 0, 111, steel);
    if (d === 0 || d === 5 || d === 7) vine(rear, 9, 75, d === 5 ? 216 : 0);
    // Cutaway front corners leave the exit and lower-right interface legible.
    const a = x - dir * 12;
    if (d === 1 || d === 3 || site.kind === 'workshop') {
      crate(a - 19, 266, 38, 26, teak);
      crate(a - 18, 239, 30, 24, A);
    } else {
      planter(a, 268, 41, B, d === 0 || d === 5 ? 211 : 0);
      sprig(a + 9, 267, 30, 14, jade);
    }
  }
}
function tileStrip(x, y, w, h, r = blue) {
  box(x, y, w, h, r[0]);
  for (let i = 0; i < h - 1; i += 9)
    for (let j = 0; j < w - 9; j += 10) {
      box(x + j + 1, y + i + 1, 9, 8, r[chance(32) ? 2 : 3]);
      box(x + j + 2, y + i + 1, 7, 1, r[4]);
      if (chance(31)) dot(x + j + 2, y + i + 3, r[5]);
    }
}
function awning(x, y, w, h, count, r = coral, pattern = 'bowl') {
  const pitch = floor(w / count);
  beam(x - 6, y - 6, w + 12, 10, brass);
  for (let j = 0; j < count; j++) {
    const u = x + j * pitch;
    const hue = j === floor(count / 2) || j % 2 === 0 ? r[3] : r[2];
    const height = h - 2 + random(5);
    cut(u, y + 1, pitch - 1, height, 2, r[0]);
    for (let i = 1; i < pitch - 2; i++) {
      box(u + i, y + 2, 1, height - 5, i % 12 === 1 ? r[4] : i % 12 < 4 ? hue : i % 12 > 9 ? r[1] : r[2]);
    }
    box(u + 2, y + 3, pitch - 4, 2, r[4]);
    box(u + 2, y + height - 6, pitch - 4, 1, light);
    for (let i = 6; i < pitch - 3; i += 7) box(u + i, y + height - 4, 3, 1, light);
    if (j === floor(count / 2)) crest(u + pitch / 2, y + height / 2 + 1, pattern, white, light, 2);
    else {
      const mid = y + round(height * 0.49);
      for (let i = 3; i < pitch - 5; i += 9) arc(u + i + 4, mid + 5, 4, 3, r[4]);
    }
    nail(u + 4, y + 4);
    nail(u + pitch - 6, y + 4);
  }
}
function hob(x, y, w, r = steel) {
  const h = round(w * 0.58),
    z = round(w / 2);
  cut(x - z, y - h, w, h, 4, ink);
  cut(x - z + 1, y - h + 1, w - 2, h - 2, 4, r[1]);
  box(x - z + 3, y - h + 4, w * 0.64, h - 7, r[3]);
  box(x - z + 6, y - h + 2, 3, h - 6, r[4]);
  oval(x, y - h, z + 1, 4, ink);
  oval(x, y - h, z, 3, r[4]);
  oval(x, y - h, z - 2, 2, brass[2]);
  box(x - z - 5, y - h + 3, 6, 3, r[4]);
  box(x + z - 2, y - h + 3, 6, 3, r[4]);
}
function ramen() {
  const kitchen = d === 0 ? coral : d === 3 ? jade : blue;
  tileStrip(53, 48, 369, 91, kitchen);
  // Keep the hanging pans and stock pots clear of both cooks.
  casing(131, 58, 190, 79, teak);
  tileStrip(137, 65, 177, 65, steel);
  beam(139, 80, 172, 5, brass);
  for (let i = 0; i < 8; i++) {
    const x = 149 + i * 21;
    line(x, 85, x, 95 + 3 * (i % 2), brass[1]);
    oval(x, 98 + 3 * (i % 2), 6, 7, brass[1]);
    oval(x - 1, 97 + 3 * (i % 2), 5, 6, pick([steel[3], brass[3], cedar[3]]));
    rim(x - 1, 97 + 3 * (i % 2), 5, 6, gold);
  }
  racks(43, 65, 85, 3, 21, 'bowl');
  racks(325, 60, 104, 3, 22, 'jars');
  beam(126, 127, 192, 10, A);
  hob(151, 127, 25);
  hob(291, 126, 31);
  beam(24, 17, 423, 9, teak);
  for (const x of [48, 113, 339, 419]) pillar(x, 10, 176, 14, teak);
  for (const x of [57, 345]) poster(x, 22, 63, 42, d === 3 ? 'fish' : d === 6 ? 'rail' : 'lotus', kitchen);
  awning(120, 22, 218, 39, 5, kitchen, d === 3 ? 'fish' : 'bowl');
  for (const x of [66, 398]) lantern(x, 76, 21, kitchen, 225);
  for (const x of [44, 97, 356, 422]) {
    rope(x - 12, 0, x + 10, 6, 14);
    vine(x, 0, 39, d === 0 ? 211 : 0);
  }
  front(91, 146, 258, 37 + 146, kitchen, 7);
  for (const x of [94, 310]) rowOfJars(x, 146, 29, 19);
  ceramic(137, 145, 20, milk, true);
  ceramic(285, 145, 21, blue, true);
  // The burner is lit by the point animation centred on (206, 132).
  cut(192, 134, 29, 12, 3, ink);
  cut(193, 135, 27, 9, 2, steel[2]);
  box(195, 135, 23, 1, brass[4]);
  for (const x of [197, 201, 205, 209]) box(x, 138, 2, 4, night);
  nail(215, 140);
  // The spare serving, repaired bowl and last-train supper.
  if (d === 0) ceramic(262, 146, 18, milk, true);
  if (d === 3) path(gold, 280, 137, 284, 141, 281, 143, 285, 145);
  if (d === 6) {
    clock(362, 96, 14, { hour: 11, minute: 11 });
    box(124, 140, 21, 1, teak[3]);
  }
  for (const x of [153, 200, 277, 317]) stool(x, 210, kitchen);
  for (const x of [28, 430]) {
    crate(x, 204, 33, 28);
    planter(x + 16, 175, 23, jade, d === 0 ? 211 : 0);
  }
  beam(121, 187, 217, 5, brass);
  glow(175, 100, 68, 225, 0.5);
  glow(294, 109, 49, 203, 0.43);
}
function dessert(x, y, r) {
  oval(x, y, 11, 4, ink);
  oval(x, y, 10, 3, milk[2]);
  oval(x, y - 1, 10, 3, milk[4]);
  cut(x - 8, y - 11, 17, 11, 2, ink);
  cut(x - 7, y - 9, 15, 8, 2, r[2]);
  cut(x - 6, y - 10, 13, 7, 2, r[4]);
  box(x - 6, y - 6, 12, 1, white);
  oval(x, y - 10, 6, 2, paper);
  oval(x + 1, y - 12, 2, 2, coral[3]);
  dot(x, y - 13, white);
}
function cafe() {
  const china = [jade, brass, coral, blue, sage, plum, blue, milk][d];
  for (const x of [20, 391]) windowBay(x, 45, 69, 80, 3);
  for (const x of [103, 370]) pillar(x, 1, 165, 13, china);
  racks(111, 19, 68, 4, 20, 'jars');
  racks(294, 19, 66, 4, 20, 'bowl');
  vault(184, 15, 104, 99, brass, china[1]);
  for (let j = 0; j < 5; j++) arc(236, 68, 48 - j * 7, 49 - j * 7, china[j % 2 ? 2 : 3]);
  for (let x = 191; x < 287; x += 7) box(x, 69, 2, 46, china[2]);
  for (const x of [197, 213, 253, 269]) {
    rim(x, 84, 4, 5, brass[4]);
    ceramic(x, 93, 13, china);
    box(x - 1, 70, 2, 11, brass[3]);
  }
  beam(190, 95, 90, 4, oak);
  seal(235, 53, d === 2 ? 'sun' : d === 5 ? 'leaf' : 'cup', 23, china);
  kettle(284, 118, china);
  if (d !== 0 && d !== 7) ceramic(209, 118, 14, milk, true);
  for (const x of [34, 82, 397, 445]) drape(x, 24, 17, 87, china);
  for (const x of [72, 401]) pendant(x, 61, 10, brass, light);
  for (const x of [126, 337]) {
    lantern(x, 34, 12, china);
    rowOfJars(x - 12, 118, 30, 16);
  }
  // A deep display case. Each cake sits on a saucer behind the glass bar.
  front(179, 120, 150, 183, china, 5);
  inset(185, 125, 138, 40, brass, teak[0]);
  for (let j = 0; j < 2; j++) {
    for (let col = 0; col < 5; col++) dessert(200 + 26 * col, 143 + 16 * j, pick([cedar, milk, brass, plum]));
    beam(187, 143 + 16 * j, 133, 4, brass);
  }
  for (const x of [190, 252, 317]) {
    box(x, 127, 2, 35, milk[4]);
    line(x + 6, 127, x, 134, paper);
  }
  for (const x of [113, 328]) {
    chest(x, 175, 49, 38, teak);
    ceramic(x + 11, 134, 17, milk);
    // Leave the left hand worktop open for the cook's hands and mixing bowl.
    if (x === 328) kettle(x + 27, 134, china);
  }
  for (const side of [-1, 1]) {
    const x = 240 + side * 190;
    floorShadow(x, 217, 30, 6);
    pillar(x, 188, 27, 11, brass);
    oval(x, 182, 35, 12, teak[0]);
    oval(x, 180, 34, 11, teak[3]);
    oval(x, 178, 32, 9, oak[4]);
    oval(x + 1, 179, 28, 7, A[2]);
    ceramic(x - 13, 180, 12, milk, true);
    dessert(x + 17, 181, china);
    kettle(x + 2, 173, china);
    stool(x - side * 12, 233, china);
  }
  if (d === 0) {
    for (let i = 0; i < 5; i++) figure(186 + i * 7, 119, 6, 10 + i * 3, brass);
  } else if (d === 2) {
    for (const x of [192, 278]) seal(x, 83, 'sun', 10, coral);
  } else if (d === 5) {
    for (let x = 35; x < 450; x += 33) vine(x, 4, 14 + random(33), 216);
  } else {
    for (const x of [112, 361]) {
      rope(x - 9, 9, x + 10, 8, 24);
      crest(x, 49, 'wing', white, light);
    }
    rim(206, 116, 10, 3, gold, 2);
    ceramic(206, 116, 13, milk);
  }
  for (const x of [20, 459]) sprig(x, 168, 39, 18, sage, d === 5 ? 216 : 211);
  glow(240, 154, 93, light, 0.49);
}

function goods(x, y, count, variant) {
  const hue = [coral, brass, jade, blue, sage, steel, steel, plum][variant];
  for (let i = 0; i < count; i++) {
    const u = x + i * 10,
      v = y - (i % 2) * 2;
    switch (variant) {
      case 0:
        // Mikan fruit was delivered without leaves. Nest the pile in offset
        // rows so its silhouette breaks above the edge of the slatted case.
        for (let j = 2; j >= 0; j--) {
          if (j === 2 && (i === 0 || chance(28))) continue;
          const cx = u + random(3) + (j % 2) * 3,
            cy = v - 4 - j * 4 + random(3);
          oval(cx, cy, 5, 4, teak[1]);
          oval(cx, cy, 4, 3, pick([181, 153, 186]));
          oval(cx - 1, cy - 1, 2, 1, 203);
          dot(cx - 2, cy - 1, white);
          dot(cx, cy - 3, teak[2]);
        }
        break;
      case 1:
        box(u, v - 15, 3, 14, hue[3]);
        box(u - 2, v - 15, 7, 3, gold);
        for (let j = v - 11; j < v - 1; j += 3) box(u - 1, j, 5, 1, paper);
        break;
      case 3:
        line(u, v - 18, u, v - 2, ink);
        oval(u, v - 8, 4, 7, teak[0]);
        oval(u, v - 9, 3, 5, coral[3]);
        box(u - 3, v - 9, 7, 4, white);
        break;
      case 4:
        sprig(u, v, 11, 4, jade);
        dot(u, v - 9, 217);
        break;
      default:
        box(u, v - 13, 7, 12, hue[2]);
        box(u, v - 12, 7, 3, gold);
        box(u + 2, v - 15, 3, 2, paper);
        box(u + 1, v - 9, 2, 7, hue[4]);
    }
  }
}
function shop() {
  const r = [coral, steel, plum, blue, jade, sage, blue, milk][d];
  casing(37, 51, 109, 138, steel);
  for (const x of [45, 77, 109]) {
    inset(x, 58, 28, 120, steel, blue[2]);
    box(x + 2, 60, 24, 5, 193);
    for (let j = 0; j < 4; j++) {
      rowOfJars(x + 4, 88 + j * 23, 21, 20);
      beam(x + 2, 88 + j * 23, 24, 5, steel);
    }
    box(x + 3, 72, 1, 81, 193);
    line(x + 4, 100, x + 12, 83, 210);
    box(x + 23, 109, 2, 20, steel[4]);
    glow(x + 11, 98, 33, 193, 0.32);
  }
  racks(148, 31, 182, 4, 22, 'boxes', teak);
  racks(332, 24, 110, 5, 24, d === 3 ? 'jars' : 'boxes', A);
  for (const x of [50, 141, 345, 425]) pendant(x, 40, 8, brass, light);
  // Hand-painted produce crest over a distinct row of local specialties.
  beam(151, 16, 177, 13, r);
  seal(239, 31, d === 3 ? 'fish' : icons[d], 19, r);
  front(150, 136, 179, 190, r, 4);
  inset(160, 144, 55, 39, teak, night);
  for (let j = 0; j < 2; j++) {
    goods(168, 164 + j * 16, 4, d);
    box(160, 164 + j * 16, 53, 2, brass[3]);
  }
  inset(237, 145, 79, 38, teak, night);
  goods(243, 164, 7, d);
  beam(237, 164, 79, 4, teak);
  goods(243, 182, 7, d);
  for (const x of [161, 238]) {
    const w = x === 161 ? 52 : 77;
    beam(x, 179, w, 5, teak);
    for (const u of [x + 2, x + w - 6]) {
      box(u, 146, 4, 37, oak[3]);
      nail(u + 1, 151);
      nail(u + 1, 178);
    }
    box(x + 12, 163, 17, 8, ink);
    box(x + 13, 163, 15, 7, milk[4]);
    box(x + 14, 164, 7, 1, teak[2]);
    box(x + 23, 165, 4, 3, cedar[3]);
  }
  box(170, 118, 24, 17, steel[1]);
  box(171, 119, 22, 11, steel[4]);
  box(173, 120, 17, 7, night);
  box(175, 121, 11, 2, 217);
  beam(165, 132, 35, 5, steel);
  if (d === 1 || d === 6) {
    pipe(331, 0, 119, steel);
    cable(127, 2, 70, 16);
  }
  if (d === 0) {
    lantern(82, 42, 13, coral);
    vine(115, 12, 36, 211);
  }
  if (d === 3) {
    rope(0, 18, 457, 21, 22);
    for (let x = 37; x < 432; x += 58) crest(x, 31 + round(11 * sin(x * 0.007)), 'fish', paper, gold);
  }
  if (d === 4) for (let x = 53; x < 451; x += 39) vine(x, 0, 16 + random(37));
  for (const x of [31, 422]) {
    crate(x, 194, 36, 23);
    goods(x + 4, 171, 3, d);
  }
}

function tank(x, y, w, h, r = steel) {
  const q = round(w / 2);
  oval(x, y - h, q, 8, r[0]);
  oval(x, y - h, q - 2, 6, r[3]);
  oval(x, y, q, 8, r[0]);
  for (let i = -q; i <= q; i++) {
    const fraction = (i + q) / w;
    const a = round(4 * sqrt(max(0, 1 - (i / q) ** 2)));
    box(
      x + i,
      y - h + a,
      1,
      h,
      r[
        fraction < 0.05 || fraction > 0.83
          ? 1
          : fraction < 0.16
            ? 2
            : fraction < 0.28
              ? 4
              : fraction < 0.52
                ? 3
                : 2
      ],
    );
  }
  for (const j of [y - h + 5, y - 12]) {
    for (let i = -q; i <= q; i++) {
      const v = j + round(4 * sqrt(max(0, 1 - (i / q) ** 2)));
      box(x + i, v, 1, 5, r[0]);
      box(x + i, v, 1, 3, r[3]);
      dot(x + i, v, r[4]);
      if (i % 9 === 0) dot(x + i, v + 1, r[1]);
    }
  }
}
function tools(x, y, w, h) {
  for (let v = y; v < y + h; v += 5) for (let u = x; u < x + w; u += 5) dot(u, v, teak[3]);
  for (let u = x + 7; u < x + w - 5; u += 12) {
    const v = y + 7 + random(7),
      len = 17 + random(h - 27);
    box(u - 2, v, 4, len, teak[0]);
    box(u - 1, v, 2, len, steel[4]);
    oval(u, v + len, 2, 3, steel[2]);
    dot(u, v + len, ink);
    if (chance(55)) {
      oval(u, v, 4, 5, steel[4]);
      oval(u, v - 2, 2, 3, teak[1]);
    } else {
      box(u - 5, v - 1, 11, 4, steel[2]);
      box(u - 5, v - 1, 11, 1, milk[4]);
    }
  }
}
function workshop() {
  const r = d === 1 && k === 0 ? brass : d === 3 ? blue : d === 7 ? jade : steel;
  for (const x of [45, 188, 280, 433]) pipe(x, 0, 150, r, 13);
  cable(72, 14, 48, 68, brass);
  cable(322, 17, 76, 95, A);
  vault(191, 34, 96, 135, r, teak[1]);
  inset(202, 84, 76, 77, r, r[1]);
  for (let j = 0; j < 4; j++) beam(208 + j * 16, 94, 14, 60, teak);
  beam(201, 120, 78, 7, r);
  seal(240, 86, d === 3 ? 'anchor' : d === 7 ? 'bolt' : 'cog', 22, r);
  inset(63, 63, 126, 57, teak, teak[1]);
  tools(69, 67, 113, 45);
  chest(58, 166, 64, 44, r);
  chest(122, 166, 62, 44, r);
  beam(49, 115, 142, 10, teak);
  rowOfJars(144, 115, 38, 16);
  // Copper burners and dampers fit around the working furnace mouth.
  tank(409, 157, 66, 95, r);
  pipe(401, 0, 64, r, 22);
  vault(391, 64, 37, 41, brass, teak[0]);
  oval(410, 93, 14, 11, coral[3]);
  oval(410, 92, 10, 7, 203);
  oval(410, 90, 6, 4, white);
  glow(410, 87, 56, 181, 0.93);
  beam(381, 103, 56, 7, r);
  for (let j = 0; j < 4; j++) beam(398, 114 + 6 * j, 33, 4, teak);
  tank(317, 158, 49, 89, r);
  dial(316, 98, 16, d === 4 ? -0.72 : -2.3);
  beam(290, 128, 54, 7, teak);
  pipe(286, 71, 93, brass, 7);
  for (const x of [134, 329]) pendant(x, 47, 10, brass, d === 4 ? 198 : 225);
  if (d === 1 && k === 0) {
    clock(93, 89, 17, { hour: 7, minute: null });
    for (let i = 0; i < 4; i++) {
      box(111 + i * 5, 100 + (i % 2) * 3, 4, 14, paper);
      box(111 + i * 5, 103 + (i % 2) * 3, 3, 1, coral[3]);
    }
    for (const x of [51, 366]) scroll(x, 15, 21, 37, 'cog', cedar);
  } else if (d === 1) {
    crate(109, 116, 30, 19);
    sprig(123, 95, 14, 6, steel);
    flower(121, 80, 210);
    for (const x of [54, 314]) {
      tank(x, 55, 36, 27, teak);
      dial(x, 40, 8);
    }
  } else if (d === 3 || d === 7) {
    inset(93, 88, 41, 27, cedar, steel[1]);
    for (let j = 0; j < 5; j++) box(99, 94 + j * 3, 17, 1, brass[4]);
    dial(124, 102, 6);
    line(124, 89, 137, 63, steel[4]);
    if (d === 3) {
      pennants(24, 20, 161, 17, 15, 7);
      rope(312, 18, 457, 24, 29);
    } else {
      for (let i = 0; i < 4; i++) line(78 + i * 4, 114, 64 + i * 6, 68, steel[4]);
      scroll(365, 22, 19, 52, 'wing');
    }
  } else {
    cable(42, 6, 89, 64, jade);
    dial(104, 96, 16, -0.8);
    dial(142, 97, 12, -2.1);
    for (const x of [63, 369, 406]) vine(x, 16, 40);
  }
  for (const x of [29, 420]) {
    crate(x, 182, 32, 21, r);
    figure(x + 15, 161, 12, 21, brass);
  }
  // The bench lip occludes the mechanic from the waist down.
  front(194, 145, 87, 171, r, 3);
  for (const x of [200, 270]) {
    box(x, 132, 5, 13, steel[1]);
    box(x - 2, 132, 10, 3, steel[4]);
    nail(x + 2, 141);
  }
  for (let j = 0; j < 5; j++) box(220 + 8 * j, 155, 4, 3, brass[4]);
}
function laundry() {
  const rr = d === 2 ? plum : d === 4 ? sage : blue;
  tileStrip(47, 36, 390, 134, rr);
  inset(209, 68, 80, 102, A, night);
  racks(215, 83, 67, 3, 24, 'boxes');
  awning(209, 62, 81, 43, 3, rr, d === 2 ? 'star' : d === 4 ? 'leaf' : 'rail');
  for (const x of [82, 131, 180, 314, 364, 414]) {
    const tint = x % 3 === 0 ? milk : steel;
    inset(x - 24, 89, 49, 77, tint, tint[3]);
    box(x - 22, 91, 44, 13, tint[4]);
    box(x - 22, 104, 44, 2, tint[1]);
    glint(x - 20, 91, 12, tint[5]);
    box(x - 21, 107, 2, 46, tint[4]);
    box(x + 20, 113, 2, 44, tint[2]);
    box(x - 19, 94, 15, 5, night);
    box(x - 18, 95, 8, 2, spark);
    nail(x + 16, 96);
    for (let i = 0; i < 3; i++) box(x + 1 + i * 4, 96, 3, 3, i === 2 ? coral[3] : steel[1]);
    oval(x, 129, 22, 22, ink);
    oval(x, 128, 21, 21, tint[1]);
    oval(x, 128, 20, 20, tint[4]);
    oval(x, 128, 18, 18, ink);
    oval(x, 128, 16, 16, steel[1]);
    oval(x - 3, 125, 12, 12, steel[2]);
    oval(x + 3, 132, 10, 8, rr[3]);
    oval(x - 5, 135, 8, 5, milk[4]);
    path(210, x - 11, 123, x - 9, 119, x - 4, 117);
    path(white, x - 14, 115, x - 11, 112, x - 6, 110);
    box(x + 17, 125, 5, 7, ink);
    box(x + 18, 126, 3, 5, tint[4]);
    box(x - 4, 151, 10, 2, tint[2]);
    for (let i = -12; i < 14; i += 4) box(x + i, 156, 2, 4, steel[2]);
  }
  for (const x of [56, 288]) {
    beam(x, 82, 154, 8, teak);
    beam(x, 41, 152, 6, A);
    rowOfJars(x + 2, 41, 79, 18);
    for (let i = 0; i < 4; i++) {
      for (let j = 0; j < 3 + random(3); j++) {
        const u = x + 8 + i * 35 + random(4),
          v = 77 - j * 6,
          c = pick([rr, steel, milk, cedar]);
        cut(u, v, 30, 6, 2, c[2]);
        box(u + 2, v, 25, 2, c[4]);
        box(u + 8, v + 1, 1, 4, c[5]);
      }
    }
  }
  // The odd sock, abandoned apron or station uniform on the drying line.
  rope(67, 10, 416, 4, 28);
  for (let i = 0; i < 8; i++) {
    const x = 87 + 43 * i,
      y = 11 + round(25 * sin(((x - 67) * PI) / 349));
    if (i === 3 && d === 2) {
      box(x, y, 10, 19, plum[4]);
      box(x - 6, y + 14, 16, 8, plum[3]);
      crest(x + 4, y + 10, 'star', white, gold);
    } else {
      const r = i === 4 ? rr : pick([steel, milk, A, B]);
      box(x, y, 17, 22, r[2]);
      box(x + 2, y, 12, 20, r[3]);
      box(x + 3, y + 16, 12, 2, r[5]);
      if (i === 4) {
        box(x - 5, y, 27, 8, r[3]);
        crest(x + 8, y + 11, d === 4 ? 'leaf' : 'rail', white, gold);
      }
    }
    box(x + 2, y - 3, 3, 6, brass[4]);
  }
  for (const x of [58, 252, 424]) pendant(x, 24, 7, steel, white);
  if (d === 4) for (const x of [35, 72, 177, 307, 412]) vine(x, 0, 51);
  for (const x of [24, 442]) planter(x, 195, 36, rr, 211);
  front(210, 142, 77, 170, rr, 3);
  for (let i = 0; i < 3; i++) {
    const y = 137 - i * 4;
    cut(265, y, 19, 5, 2, steel[1]);
    box(266, y, 16, 3, i === 1 ? rr[4] : paper);
    box(269, y, 2, 3, rr[3]);
  }
  figure(217, 142, 8, 14, rr);
}

function gameCabinet(x, y, r, kind) {
  floorShadow(x, y, 23, 5);
  cut(x - 25, y - 99, 50, 99, 5, ink);
  inset(x - 22, y - 97, 44, 92, r, r[1]);
  beam(x - 22, y - 48, 44, 7, r);
  box(x - 18, y - 78, 36, 31, night);
  const c = kind % 2 === 0 ? 200 : 211;
  cut(x - 17, y - 74, 34, 27, 3, r[3]);
  cut(x - 15, y - 73, 30, 24, 3, indigo[1]);
  for (let j = 0; j < 4; j++) {
    const u = x + (j % 2 === 0 ? -12 : 8);
    box(u, y - 70 + j * 5, 4, 1, indigo[3]);
    box(u + 1, y - 69 + j * 5, 2, 1, r[3]);
  }
  crest(x, y - 61, ['fish', 'rail', 'moon', 'star'][kind], c, white, 2);
  for (let j = 0; j < 5; j++) box(x - 14 + j * 6, y - 88, 4, 4, c);
  box(x - 20, y - 81, 40, 2, c);
  beam(x - 25, y - 44, 50, 8, steel);
  oval(x - 10, y - 47, 3, 3, coral[4]);
  box(x - 10, y - 45, 2, 3, coral[3]);
  for (let i = 0; i < 3; i++) oval(x + 4 + i * 5, y - 44, 2, 1, i === 1 ? light : c);
  inset(x - 16, y - 33, 32, 26, r, night);
  box(x - 7, y - 26, 14, 6, r[2]);
  box(x - 4, y - 24, 8, 2, light);
  box(x - 16, y - 11, 31, 1, c);
  glow(x, y - 60, 34, c, 0.49);
}
function arcade() {
  const r = d === 2 ? plum : blue;
  screen(26, 16, 425, 117, r);
  vault(178, 28, 124, 151, brass, indigo[1]);
  for (let i = 0; i < 5; i++) {
    const x = 197 + i * 9;
    arc(240, 107, 44 - i * 7, 30 - i * 5, r[3]);
    box(x, 106, 1, 65, i % 2 ? 194 : 193);
    box(479 - x, 106, 1, 65, i % 2 ? 194 : 193);
  }
  for (let i = 0; i < 6; i++) box(201, 169 - i * 5, 79, 2, indigo[4 - (i % 3)]);
  for (const x of [57, 418]) {
    casing(x - 21, 58, 45, 122, r);
    racks(x - 18, 69, 39, 3, 25, 'jars', steel);
    seal(x, 155, d === 2 ? 'star' : 'rail', 13, r);
  }
  for (let i = 0; i < 4; i++) {
    const x = 114 + i * 54 + (i > 1 ? 102 : 0);
    gameCabinet(x, 186, i % 2 ? blue : r, i);
    stool(x, 193, i % 2 ? plum : jade);
  }
  inset(98, 10, 284, 65, steel, indigo[0]);
  for (let i = 0; i < 24; i++) {
    const x = 104 + random(270),
      y = 16 + random(53);
    if (i % 6 === 0) sparkle(x, y, steel[4]);
    else box(x, y, 2, 1, pick([indigo[3], steel[4], 217, 211]));
  }
  for (const x of [119, 351]) {
    for (let j = 0; j < 3; j++) box(x - 4, 38 + j * 7, 24, 2, j % 2 ? 211 : 193);
  }
  if (d === 2) {
    // A four-note refrain across a star field.
    for (let i = 0; i < 4; i++) {
      const u = 168 + 46 * i,
        v = 47 - 10 * (i % 2);
      oval(u, v + 7, 10, 6, 211);
      box(u + 8, v - 15, 3, 24, 211);
      line(u + 10, v - 14, u + 19, v - 4, 184);
      glow(u, v, 34, 211, 0.49);
    }
  } else {
    // Twin initials flank a shared score.
    for (const x of [172, 302]) {
      crest(x, 45, 'star', 225, 211, 4);
      for (let i = 0; i < 4; i++) box(x - 11 + i * 7, 65, 4, 2, white);
    }
    seal(239, 42, 'rail', 26, blue);
  }
  for (const x of [81, 395]) {
    pendant(x, 68, 10, plum, 211);
    glow(x, 57, 53, 200, 0.5);
  }
  // Coin exchange under the score board. A glowing token tilts in each
  // tray while the host works behind the dark countertop.
  front(201, 150, 78, 183, r, 3);
  for (const x of [211, 269]) {
    oval(x, 147, 7, 3, indigo[1]);
    for (let i = 0; i < 3; i++) oval(x + i, 146 - 2 * i, 5, 1, i % 2 ? brass[3] : gold);
  }
  box(204, 152, 71, 1, 211);
  crest(240, 167, d === 2 ? 'star' : 'rail', spark, paper);
}

function staircase(side, r) {
  // Eleven two-plane treads rise to the gallery. Leave the right landing
  // unobstructed at x398 for the interaction arrows.
  const c = 240 + side * 155;
  box(c - 46, 52, 93, 140, night);
  for (let i = 0; i < 14; i++) {
    const y = 52 + i * 10;
    box(c - 39, y, 79, 10, teak[2]);
    box(c - 39, y, 79, 4, teak[4]);
    box(c - 28, y, 57, 10, r[1]);
    box(c - 28, y, 57, 4, r[2]);
    box(c - 28, y + 4, 57, 1, r[4]);
    box(c - 24, y + 1, 2, 9, brass[3]);
    box(c + 22, y + 1, 2, 9, brass[3]);
    for (const u of [c - 39, c + 35]) box(u, y, 4, 9, teak[1]);
    box(c - 28, y + 9, 57, 1, ink);
    glint(c - 21, y + 4, 11, r[5]);
    box(c + 11, y + 4, 5, 1, r[5]);
    for (const side of [-1, 1]) box(c + side * 20 - 1, y + 1, 3, 2, r[3]);
  }
  for (const x of [c - 40, c + 40]) {
    pillar(x, 40, 157, 11, brass);
    for (const v of [70, 115, 179]) {
      box(x - 8, v - 3, 16, 6, teak[1]);
      oval(x, v - 4, 7, 6, brass[2]);
      oval(x - 2, v - 6, 5, 4, brass[4]);
    }
    lamp(x, 158, 7);
  }
}
function hotel() {
  const r = d === 2 ? plum : d === 3 ? blue : cedar;
  // Paneled mezzanine, brass key wall and carpeted returns.
  for (const x of [24, 430]) pillar(x + 12, 0, 170, 19, r);
  for (const x of [34, 344]) {
    screen(x, 0, 102, 49, r);
    beam(x - 5, 42, 112, 8, brass);
    for (let i = 0; i < 7; i++) {
      const u = x + 7 + i * 15;
      box(u, 15, 3, 30, oak[2]);
      oval(u + 1, 26, 3, 5, brass[4]);
    }
    beam(x - 5, 10, 112, 8, r);
  }
  staircase(-1, r);
  staircase(1, r);
  vault(139, 2, 200, 182, brass, teak[1]);
  arc(240, 90, 89, 80, brass[3], 3);
  for (const x of [147, 326]) pillar(x, 85, 99, 12, r);
  for (const x of [159, 276]) {
    inset(x, 73, 46, 62, r, teak[1]);
    for (let j = 0; j < 3; j++)
      for (let i = 0; i < 4; i++) {
        const u = x + 7 + i * 10,
          v = 82 + j * 16;
        if (d === 2 && j === 1 && i === 2) continue;
        rim(u, v, 2, 3, brass[4]);
        box(u, v + 3, 1, 7, light);
        dot(u + 1, v + 9, white);
        dot(u + 2, v + 7, gold);
      }
  }
  inset(206, 67, 68, 72, r, r[1]);
  scroll(219, 71, 43, 54, d === 7 ? 'sun' : d === 3 ? 'anchor' : 'key', r);
  // Three hanging chains and staggered crystal drops.
  for (let j = -2; j <= 2; j++) {
    const x = 240 + j * 22,
      y = 45 - abs(j) * 7;
    pendant(x, y, j === 0 ? 9 : 6, brass, light);
    if (j < 2) rope(x, y, x + 22, 45 - abs(j + 1) * 7, 9);
    for (let n = 0; n < 3; n++) {
      box(x - 5 + 5 * n, y + 8, 1, 6 + n * 3, gold);
      oval(x - 5 + 5 * n, y + 14 + n * 3, 1, 2, white);
    }
  }
  front(140, 146, 201, 192, r, 5);
  seal(240, 171, d === 2 ? 'lotus' : d === 3 ? 'anchor' : 'sun', 17, brass);
  lamp(157, 132, 8);
  if (d === 2) {
    box(173, 141, 29, 4, paper);
    box(189, 138, 15, 5, milk[3]);
    dot(191, 140, ink);
  } else clock(190, 132, 11, { hour: d === 3 ? 4 : 6, minute: d === 3 ? 11 : 0 });
  planter(321, 146, 24, brass, d === 2 ? 211 : d === 7 ? 225 : 210);
  for (const x of [21, 458]) planter(x, 214, 42, r, d === 2 ? 211 : d === 3 ? 184 : 225);
  if (d === 2) {
    for (const x of [84, 397]) vine(x, 0, 46, 216);
  }
  if (d === 3) {
    for (const x of [63, 356]) pennants(x, 5, x + 60, 7, 17, 4);
  }
  if (d === 7) {
    for (const x of [134, 331]) scroll(x, 5, 20, 62, 'wing', blue);
  }
}

function library() {
  windowBay(163, 9, 155, 51, 6);
  arc(240, 58, 78, 57, brass[4], 3);
  for (const side of [0, 1]) {
    const x = side ? 322 : 26;
    racks(x, 12, 132, 7, 23, 'books', oak);
    pillar(x, 11, 171, 12, brass);
    pillar(x + 130, 11, 171, 12, brass);
  }
  // Curved reading gallery, meridian rings and an open atlas.
  arc(240, 115, 74, 50, teak[0], 5);
  arc(240, 115, 76, 50, brass[4], 2);
  vault(172, 72, 137, 72, brass, teak[1]);
  seal(240, 100, 'leaf', 19, sage);
  for (const x of [148, 332]) pendant(x, 76, 8, brass, light);
  front(134, 153, 212, 43 + 153, teak, 5);
  seal(238, 177, 'leaf', 14);
  for (const x of [155, 330]) {
    for (let i = 0; i < 4; i++) {
      box(x - 10, 147 - i * 5, 22, 6, teak[1]);
      box(x - 9, 148 - i * 5, 19, 3, paper);
    }
  }
  // A pressed leaf and the two halves of the atlas.
  for (const dir of [-1, 1]) {
    for (let i = 0; i < 19; i++) {
      const x = 272 + dir * i,
        y = 133 - round(4 * sin(i * 0.18));
      box(x, y, 1, 17, milk[3]);
      box(x, y, 1, 15, paper);
      if (i > 3 && i < 16) for (let j = 0; j < 3; j++) dot(x, y + 4 + 3 * j, milk[2]);
    }
  }
  leaf(276, 141, 1, 10, sage);
  oval(310, 149, 13, 3, brass[3]);
  box(309, 125, 3, 24, brass[3]);
  rim(310, 129, 15, 15, gold);
  rim(310, 129, 6, 15, brass[3]);
  rim(310, 129, 15, 5, brass[4]);
  oval(310, 129, 4, 4, jade[4]);
  for (let i = 0; i < 6; i++) {
    line(119 + i, 18, 80 + i, 177, teak[i === 0 ? 0 : i === 2 ? 4 : 2]);
    line(144 + i, 18, 105 + i, 177, teak[i === 0 ? 0 : i === 2 ? 4 : 2]);
  }
  for (let i = 0; i < 10; i++) beam(116 - i * 4, 31 + i * 15, 29, 5, oak);
  for (const x of [45, 432]) {
    planter(x, 195, 43, brass, 211);
    vine(x, 0, 36);
  }
  for (const x of [129, 345]) vine(x, 12, 80, 216);
  glow(269, 121, 50, 225, 0.55);
}
function greenhouse() {
  // Glasshouse roof ribs and the distant mountain terraces.
  windowBay(76, 8, 329, 73, 7);
  for (let i = 0; i < 6; i++) {
    arc(240, 81, 47 + i * 44, 83 + i * 8, jade[0], 4);
    arc(240, 81, 47 + i * 44, 83 + i * 8, jade[3], 1);
  }
  for (let j = 0; j < 2; j++) {
    const x = j ? 317 : 26;
    screen(x, 40, 137, 123, jade);
    for (let i = 0; i < 4; i++) {
      const u = x + 14 + i * 34;
      planter(u, 147 - random(10), 48, teak, pick([211, 216, 225]));
    }
    beam(x, 131, 129, 9, teak);
  }
  for (const x of [95, 126, 336, 370]) {
    pipe(x, 7, 92, brass, 7);
    vine(x, 0, 78, 216);
  }
  vault(180, 45, 118, 120, brass, jade[1]);
  screen(195, 81, 91, 61, jade);
  for (let x = 191; x < 296; x += 17) vine(x, 69, 23, 211);
  // The glasshouse's single fruit glows under the apex.
  line(239, 52, 239, 87, sage[4]);
  leaf(239, 72, 1, 13, sage);
  leaf(239, 79, -1, 9, sage);
  oval(240, 91, 11, 12, cedar[1]);
  oval(240, 90, 9, 11, coral[3]);
  oval(236, 86, 5, 5, 181);
  glow(240, 90, 44, 181, 0.75);
  sparkle(235, 85);
  front(135, 141, 208, 36 + 141, jade, 6);
  for (const x of [156, 192, 288, 321]) planter(x, 141, 17, brass, x > 250 ? 211 : 225);
  for (const x of [44, 400]) {
    planter(x + 12, 205, 42, oak, 211);
    sprig(x + 20, 178, 44, 12, jade);
  }
  for (const x of [91, 168, 310, 384]) pendant(x, 52, 6, brass, 219);
  for (let x = 17; x < 480; x += 13) vine(x, 0, 13 + random(25), chance(64) ? 216 : 0);
  for (const x of [27, 445]) {
    lamp(x, 153, 12, brass);
    glow(x, 159, 55, 225, 0.63);
  }
}
function crystal(x, y, h, c) {
  const r = round(h * 0.3);
  for (let i = 0; i < h; i++) {
    const w = round(r * min(i / (h * 0.44), (h - i) / (h * 0.5)));
    box(x - w, y + i, w * 2 + 1, 1, ink);
    box(x - w + 1, y + i, max(0, w - 1), 1, c);
    box(x + 1, y + i, max(0, w - 1), 1, jade[4]);
    dot(x, y + i, i < h * 0.65 ? white : 198);
  }
  glow(x, y + h * 0.5, h, c, 0.65);
}
function hidden() {
  const r = [jade, steel, plum, blue, jade, sage, blue, indigo][d];
  const c = [233, 181, 211, 225, 200, 217, 225, 223][d];
  // Below-grade rooms cut into a canal. A pair of outfalls meet either
  // side of the stage. The active waterfall strips share these exact x's.
  for (const side of [-1, 1]) {
    const a = side < 0 ? 80 : 401;
    vault(a - 42, 26, 83, 125, steel, night);
    for (let i = 0; i < 4; i++) arc(a, 70, 36 - 6 * i, 39 - 7 * i, steel[i % 2 ? 1 : 2], 2);
    for (let j = 0; j < 6; j++) {
      beam(a - 24, 70 + j * 12, 47, 4, steel);
      box(a - 19, 74 + j * 12, 2, 8, blue[1]);
    }
    pipe(a - 8, 40, 53, r, 16);
    for (const [size, color] of [
      [15, ink],
      [14, brass[2]],
      [12, r[4]],
      [10, steel[0]],
      [8, steel[2]],
    ]) {
      oval(a, 47, size, size, color);
    }
    crest(a, 47, icons[d], light, paper);
    for (const side of [-1, 1]) vine(a + side * 19, 36, 41 + random(24));
    beam(a - 13, 84, 26, 10, r);
    box(a - 7, 93, 14, 61, r[3]);
    for (let i = 0; i < 14; i++)
      box(a - 7 + i, 95 + random(21), 1, 35 + random(12), pick([jade[4], blue[3], blue[4], 198]));
    box(a - 45, 144, 93, 34, blue[2]);
    for (let i = 0; i < 45; i++)
      box(
        a - 42 + random(72),
        144 + random(33),
        2 + random(11),
        1,
        pick([jade[4], blue[1], blue[3], blue[4]]),
      );
    for (let j = 0; j < 4; j++) rim(a + random(5) - 2, 146 + j * 2, 6 + j * 4, 1 + j, blue[4]);
    beam(a - 50, 176, 96, 8, r);
    for (const x of [a - 31, a + 31]) {
      pillar(x, 24, 117, 13, r);
      vine(x, 13, 32 + random(22));
    }
    for (const x of [a - 30, a + 30]) pillar(x, 159, 42, 8, r);
    beam(a - 38, 155, 76, 7, brass);
  }
  vault(125, 1, 229, 157, r, r[0]);
  arc(240, 106, 92, 91, r[2], 6);
  arc(240, 106, 94, 91, brass[4], 1);
  for (let i = 0; i < 12; i++) {
    const a = ((i + 0.5) * PI) / 12;
    const u = 240 + 87 * cos(a),
      v = 106 - 85 * sin(a);
    oval(u, v, 5, 5, r[2]);
    oval(u, v, 3, 3, r[3]);
    dot(u, v, c);
  }
  for (const x of [135, 345]) pillar(x, 18, 151, 21, r);
  for (const x of [120, 362]) pendant(x, 69, 10, r, c);
  for (const x of [160, 302]) {
    tank(x, 131, 31, 38, teak);
    dial(x, 110, 9);
  }
  front(110, 141, 259, 39 + 141, r, 7);
  seal(240, 161, icons[d], 13, r);
  // The six underground landmarks have distinct silhouettes and mechanisms.
  switch (d) {
    case 0:
      // Folded festival dragon with a crescent repaired in gold leaf.
      for (let i = 0; i < 17; i++) {
        const a = 0.3 + i * 0.28,
          x = 240 + 53 * cos(a),
          y = 75 + 36 * sin(a);
        oval(x, y, 11, 10, teak[0]);
        oval(x, y - 2, 9, 8, coral[2]);
        oval(x - 2, y - 4, 7, 5, coral[3]);
        path(gold, x - 5, y - 5, x, y - 1, x + 4, y - 5);
        box(x + 3, y - 13, 3, 7, paper);
      }
      cut(212, 24, 40, 27, 6, coral[3]);
      oval(242, 37, 4, 4, paper);
      dot(243, 37, ink);
      crest(227, 35, 'moon', gold, white, 2);
      path(gold, 246, 39, 259, 38, 265, 46, 274, 45);
      lantern(241, 77, 17, coral, c, 48);
      break;
    case 1:
      // The old service lift has a frozen floor dial.
      inset(186, 34, 108, 102, steel, teak[0]);
      for (let i = 0; i < 7; i++) {
        line(191 + i * 13, 44, 211 + i * 13, 126, steel[3]);
        line(211 + i * 13, 44, 191 + i * 13, 126, steel[4]);
      }
      dial(240, 51, 25, -2.5);
      crystal(240, 78, 31, c);
      break;
    case 3:
      // A raised hook and a brass anchor chained to the bridge.
      for (let j = 0; j < 8; j++) rim(240, 9 + j * 5, 3 + (j % 2), 4, brass[4]);
      rim(240, 49, 11, 10, brass[4], 3);
      box(236, 60, 9, 45, brass[3]);
      box(219, 70, 41, 6, gold);
      for (let i = 0; i < 5; i++)
        path(i === 0 ? white : c, 203, 77 + i, 213, 94 + i, 239, 106 + i, 267, 95 + i, 277, 79 + i);
      crest(205, 81, 'star', paper, gold);
      crest(276, 80, 'star', paper, gold);
      break;
    case 4:
      cable(187, 26, 89, 82, steel);
      for (const x of [195, 286]) dial(x, 83, 14, -1.2);
      oval(240, 72, 34, 34, steel[2]);
      oval(240, 72, 32, 32, blue[1]);
      rim(240, 72, 28, 28, jade[4]);
      crystal(240, 45, 53, c);
      for (let i = 0; i < 6; i++) dot(212 + random(49), 52 + random(34), white);
      break;
    case 5:
      for (const x of [155, 181, 211, 279, 312, 334]) vine(x, 0, 62 + random(24), 211);
      for (let i = 0; i < 5; i++)
        scroll(162 + 35 * i, 40 + random(23), 17, 41, i === 2 ? 'wing' : 'leaf', i % 2 ? milk : sage);
      sprig(242, 118, 38, 13, sage, 211);
      crystal(239, 67, 33, c);
      break;
    case 7:
      // Wind altar. Pairs of silk vanes form a compass rose.
      for (let i = 0; i < 8; i++) {
        const a = (i * PI) / 4;
        path(
          c,
          240 + 23 * cos(a),
          73 + 23 * sin(a),
          240 + 60 * cos(a + 0.18),
          73 + 48 * sin(a + 0.18),
          240 + 28 * cos(a + 0.38),
          73 + 23 * sin(a + 0.38),
        );
      }
      oval(240, 73, 26, 26, blue[3]);
      rim(240, 73, 24, 24, paper);
      crystal(240, 53, 40, c);
      break;
  }
  glow(240, 76, 92, c, 0.68);
  for (const x of [47, 429]) {
    planter(x, 222, 27, r);
    vine(x, 0, 83, d === 5 ? 211 : 0);
  }
}

function render(address) {
  site = address;
  d = site.d;
  k = site.door;
  [A, B, light, spark, stone] = districts[d];
  seed = 0x73616c74 ^ ((d + 13) * (k + 219) * 0x9e3779);
  floorY = {
    station: 196,
    ramen: 218,
    shop: 198,
    apartment: 205,
    arcade: 194,
    hotel: 198,
    laundry: 177,
    workshop: 179,
    cafe: 190,
    library: 202,
    greenhouse: 182,
    hidden: 185,
  }[site.kind];
  grid = new Uint8Array(W * H);
  lights = [];
  walls();
  const rooms = {
    station,
    apartment: bedroom,
    workshop,
    laundry,
    arcade,
    cafe,
    shop,
    ramen,
    hotel,
    greenhouse,
    library,
    hidden,
  };
  rooms[site.kind]();
  roomFrame();
  return renderPixels();
}
function generate() {
  const proofs = process.argv.includes('--proof');
  if (proofs) mkdirSync('.build/renewal/ground', { recursive: true });
  for (let district = 0; district < 8; district++) {
    const sheet = new PNG({ width: W * 3, height: H * 2 });
    for (let door = 0; door < 6; door++) {
      const address = sites[district * 6 + door];
      if (address.d !== district || address.door !== door) throw new Error('Unexpected address order.');
      if (proofs && process.argv.length > 3 && !process.argv.slice(3).includes(address.kind)) continue;
      const frame = render(address);
      if (proofs)
        writeFileSync('.build/renewal/ground/' + district + '-' + door + '.png', PNG.sync.write(frame));
      else PNG.bitblt(frame, sheet, 0, 0, W, H, (door % 3) * W, floor(door / 3) * H);
    }
    if (!proofs) writeFileSync('art/floor' + district + '.png', PNG.sync.write(sheet));
  }
}
if (import.meta.main) generate();
