// The ticket press. Integer geometry only, in the same grid as the game.
// Regions: pass (0,0), marquee (0,240), route (0,360), pier (184,360),
// electric railcar (184,424), emblems (16 px cells starting at 0,512).
import { readFileSync, writeFileSync } from 'node:fs';
import { PNG } from 'pngjs';

const palette = new Set(
  readFileSync(new URL('../art/palette.hex', import.meta.url), 'utf8')
    .trim()
    .split(/\s+/),
);
const plate = new PNG({ width: 512, height: 560 });
const paints = new Map();
const black = '#000112',
  ink = '#0c0e25',
  navy = '#17254c',
  slate = '#2b2549',
  plum = '#3f2f53',
  iron = '#2d4463',
  seam = '#335e6e',
  steel = '#5f8697',
  jade = '#235755',
  teal = '#308089',
  glass = '#68c7cd',
  mint = '#86e3b6',
  sky = '#bae9df',
  pearl = '#f9fffd',
  bone = '#fff6cb',
  paper = '#d2d2b8',
  sand = '#c4a672',
  gold = '#fec367',
  copper = '#c28952',
  brass = '#866240',
  bark = '#5e4b4d',
  ox = '#822c45',
  coral = '#ff864b',
  rose = '#df6164',
  pink = '#f89ba5',
  lilac = '#968efd',
  ice = '#ccceff',
  leaf = '#8ab776',
  lime = '#bae691';
let left = 0,
  top = 0;
function origin(x, y) {
  left = x;
  top = y;
}
function dot(x, y, c) {
  if (!paints.has(c)) {
    if (!palette.has(c)) throw Error('Not on palette: ' + c);
    paints.set(c, Buffer.from(c.slice(1) + 'ff', 'hex'));
  }
  const u = x + left,
    v = y + top;
  if (!Number.isInteger(u + v) || u < 0 || v < 0 || u >= plate.width || v >= plate.height)
    throw Error([u, v]);
  plate.data.set(paints.get(c), 4 * (v * plate.width + u));
}
function rect(x, y, w, h, c) {
  for (let j = 0; j < h; j++) for (let i = 0; i < w; i++) dot(x + i, y + j, c);
}
function line(x, y, u, v, c, w = 1) {
  const n = Math.max(1, Math.abs(u - x), Math.abs(v - y));
  for (let i = 0; i <= n; i++)
    rect(Math.round(x + ((u - x) * i) / n), Math.round(y + ((v - y) * i) / n), w, w, c);
}
function round(x, y, w, h, d, c) {
  for (let j = 0; j < h; j++) {
    const gap = Math.max(0, d - Math.min(j, h - 1 - j));
    rect(x + gap, y + j, w - 2 * gap, 1, c);
  }
}
function oval(x, y, a, b, c) {
  for (let j = -b; j <= b; j++) {
    const r = Math.floor(a * Math.sqrt(1 - (j * j) / (b * b)));
    rect(x - r, y + j, r * 2 + 1, 1, c);
  }
}
function pin(x, y, c = sand) {
  round(x - 2, y - 1, 5, 5, 1, ink);
  round(x - 2, y - 2, 5, 5, 1, bark);
  rect(x - 1, y - 1, 3, 3, c);
  dot(x - 1, y - 1, bone);
  line(x - 1, y + 1, x + 1, y - 1, brass);
}
function star(x, y, c) {
  rect(x - 2, y, 5, 1, c);
  rect(x, y - 2, 1, 5, c);
  dot(x, y, pearl);
}
function cabin(x, y, roof, colour, lights) {
  rect(x, y, 14, 12, colour);
  rect(x + 2, y - 2, 10, 2, colour);
  rect(x + 5, y - 4, 3, 2, colour);
  rect(x, y, 14, 1, roof);
  rect(x + 2, y - 2, 10, 1, roof);
  for (let i = 0; i < 3; i++)
    for (let j = 0; j < 2; j++) rect(x + 2 + 4 * i, y + 3 + 4 * j, 2, 2, i === j ? lights : roof);
}
function skyline(x, y, w) {
  for (let i = 0; i < w; i += 5) {
    const h = 5 + ((3 * i + Math.floor(i / 13) * 4) % 14);
    rect(x + i, y - h, 5, h, iron);
    rect(x + i, y - h, 4, 1, steel);
    if (i % 3) rect(x + i + 1, y - h + 2, 1, 2, steel);
  }
  for (let i = 4; i < w - 14; i += 19) cabin(x + i, y - 9 - (i % 5), iron, navy, i % 3 ? gold : glass);
}
function rail(x, y, w) {
  rect(x, y, w, 1, steel);
  rect(x, y + 1, w, 2, ink);
  for (let i = 2; i < w - 2; i += 5) rect(x + i, y + 1, 2, 1, brass);
}
function carriage(x, y, front = false) {
  round(x, y, 34, 13, 3, ink);
  round(x + 1, y + 1, 32, 11, 2, coral);
  rect(x + 3, y + 1, 28, 1, bone);
  rect(x + 1, y + 3, 32, 5, ox);
  for (let i = 0; i < 5; i++) {
    const u = x + 2 + 6 * i;
    rect(u, y + 3, 5, 5, ink);
    rect(u + 1, y + 4, 3, 3, i === 1 ? gold : sky);
    dot(u + 1, y + 6, i === 1 ? coral : steel);
  }
  rect(x + 1, y + 8, 32, 1, bone);
  rect(x + 2, y + 11, 30, 1, ox);
  for (const u of [x + 5, x + 24]) {
    rect(u, y + 12, 5, 2, ink);
    rect(u + 1, y + 12, 3, 1, steel);
  }
  if (front) {
    rect(x + 30, y + 3, 3, 5, navy);
    rect(x + 30, y + 4, 3, 3, glass);
    rect(x + 31, y + 9, 3, 2, bone);
    rect(x + 10, y - 2, 7, 2, iron);
    line(x + 13, y - 2, x + 17, y - 5, ink);
    line(x + 17, y - 5, x + 11, y - 7, ink);
    rect(x + 6, y - 8, 10, 1, bark);
  }
}

// Front plate of the punch machine. The paper passes behind two metal belts.
origin(0, 0);
for (const [k, c] of [
  [0, black],
  [1, brass],
  [2, gold],
  [3, bark],
  [5, ink],
  [6, steel],
  [7, navy],
  [9, ink],
])
  round(k, k, 352 - 2 * k, 240 - 2 * k, Math.max(1, 10 - k), c);
for (const x of [4, 344])
  for (let y = 25; y < 210; y += 9) {
    rect(x, y, 4, 5, black);
    rect(x + 1, y, 2, 4, brass);
    rect(x + 1, y, 2, 1, sand);
  }
for (const x of [8, 343]) for (const y of [8, 231]) pin(x, y);
round(11, 10, 330, 31, 4, jade);
rect(15, 10, 322, 1, mint);
rect(11, 20, 330, 17, seam);
rect(13, 37, 326, 2, iron);
for (let i = 0; i < 18; i++) {
  const x = 214 + i * 7;
  line(x, 12, x - 8, 19, teal);
}
skyline(219, 35, 115);
rect(216, 33, 124, 7, ink);
rail(217, 32, 121);
carriage(272, 18);
carriage(306, 18, true);
rect(14, 40, 324, 2, brass);
rect(14, 40, 324, 1, sand);
round(12, 43, 328, 14, 2, slate);
round(11, 208, 330, 22, 3, paper);
rect(13, 208, 326, 1, bone);
rect(14, 229, 324, 1, sand);
for (let x = 18; x < 336; x += 6) rect(x, 204, 3, 1, iron);
for (const x of [12, 339]) {
  rect(x - 1, 66, 3, 124, slate);
  for (let y = 66; y < 197; y += 15) rect(x - 1, y, 3, 2, seam);
}
for (const x of [28]) {
  oval(x, 25, 15, 15, ink);
  oval(x, 25, 14, 14, brass);
  oval(x, 25, 13, 13, gold);
  oval(x, 25, 12, 12, ink);
  oval(x, 25, 10, 10, slate);
  dot(x - 8, 16, bone);
  dot(x + 11, 30, bone);
}
for (const x of [12, 339]) {
  pin(x, 53);
  pin(x, 204);
}

// Broad cast-metal badge. Three separate wing feathers and luminous letters.
origin(0, 240);
for (const s of [-1, 1]) {
  for (let k = 0; k < 3; k++) {
    const y = 40 + 14 * k;
    for (const [j, c] of [
      [0, ink],
      [1, brass],
      [2, gold],
      [3, k === 0 ? bone : coral],
      [6, ox],
    ]) {
      if (j >= 8) continue;
      const w = 46 - k * 10 - j;
      for (let r = 0; r < 12 - j; r++) {
        const u = 176 + s * (172 - 10 * k - j - Math.floor(r * 0.7));
        rect(s < 0 ? u : u - w, y + j + r, w, 1, c);
      }
    }
  }
}
for (const [k, c] of [
  [0, black],
  [1, bark],
  [2, copper],
  [3, gold],
  [4, brass],
  [6, navy],
  [7, teal],
  [8, ink],
])
  round(30 + k, 21 + k, 292 - 2 * k, 77 - 2 * k, Math.max(1, 12 - k), c);
round(48, 33, 256, 43, 6, slate);
for (let r = 0; r < 15; r++) rect(55, 34 + r, 242, 1, r < 5 ? iron : plum);
for (let x = 50; x < 306; x += 8) {
  dot(x, 78, brass);
  dot(x + 1, 78, sand);
}
for (const x of [42, 309]) for (const y of [34, 84]) pin(x, y, copper);
for (const s of [-1, 1]) {
  for (let i = 0; i < 11; i++) {
    const x = 176 + s * (31 + 10 * i);
    rect(x - 1, 26, 3, 3, ox);
    rect(x - 1, 26, 2, 2, sand);
  }
  for (let i = 0; i < 3; i++) {
    const w = 54 - i * 10,
      x = 176 + s * (21 + i * 4);
    rect(s < 0 ? x - w : x, 11 + 4 * i, w, 3, ink);
    rect(s < 0 ? x - w + 1 : x + 1, 11 + 4 * i, w - 2, 1, i ? mint : gold);
  }
}
for (const [r, c] of [
  [19, black],
  [18, copper],
  [17, gold],
  [16, ink],
  [14, teal],
  [13, navy],
])
  oval(176, 19, r, r, c);
for (let i = 0; i < 12; i++) {
  const a = (i * Math.PI) / 6;
  dot(176 + Math.round(11 * Math.cos(a)), 19 + Math.round(11 * Math.sin(a)), bone);
}
line(176, 19, 176, 10, gold);
line(176, 19, 183, 22, mint);
oval(176, 19, 2, 2, coral);
dot(176, 19, pearl);
const glyphs = {
  N: [0xc3, 0xe3, 0xf3, 0xf3, 0xdb, 0xdb, 0xcf, 0xcf, 0xc7, 0xc3],
  E: [0xff, 0xff, 0xc0, 0xc0, 0xfc, 0xfc, 0xc0, 0xc0, 0xff, 0xff],
  O: [0x7e, 0xff, 0xe7, 0xc3, 0xc3, 0xc3, 0xc3, 0xe7, 0xff, 0x7e],
  H: [0xc3, 0xc3, 0xc3, 0xc3, 0xff, 0xff, 0xc3, 0xc3, 0xc3, 0xc3],
  A: [0x3c, 0x7e, 0xe7, 0xc3, 0xc3, 0xff, 0xff, 0xc3, 0xc3, 0xc3],
  R: [0xfe, 0xff, 0xc3, 0xc3, 0xff, 0xfe, 0xdc, 0xce, 0xc7, 0xc3],
  B: [0xfc, 0xfe, 0xc7, 0xc7, 0xfe, 0xff, 0xc3, 0xc3, 0xff, 0xfe],
};
for (const [depth, c] of [
  [5, black],
  [4, ox],
  [2, rose],
  [1, bone],
  [0, pearl],
]) {
  for (const [i, letter] of [...'NEONHARBOR'].entries()) {
    const x = 41 + i * 26 + (i >= 4 ? 9 : 0);
    glyphs[letter].forEach((bits, y) => {
      for (let j = 0; j < 8; j++)
        if (bits & (128 >> j)) {
          const u = x + 3 * j + Math.floor((10 - y) * 0.4),
            v = 38 + 3 * y + depth;
          let tint = c;
          if (!depth)
            tint =
              i < 4
                ? [pearl, sky, mint, glass][Math.floor(y / 3)]
                : [bone, '#ffe98d', gold, coral][Math.floor(y / 3)];
          rect(u, v, 3, 3, tint);
          if (!depth && y === 0) rect(u, v, 3, 1, pearl);
        }
    });
  }
}
for (const x of [64, 288]) star(x, 84, gold);
for (const s of [-1, 1])
  for (let j = 0; j < 3; j++) {
    const x = 176 + s * 59,
      w = 36 - 7 * j;
    rect(s < 0 ? x - w : x, 81 + j * 3, w, 1, j ? teal : mint);
  }
round(113, 91, 126, 12, 5, black);
round(115, 91, 122, 10, 4, brass);
round(117, 91, 118, 8, 3, navy);
rail(120, 98, 111);
for (const x of [78, 268]) for (const y of [99, 103, 107]) rect(x, y, 6, 2, bark);

// Illustrated rail loop. The coast, bays and islands are shared with the
// drawn journey selector. Numbers are drawn live in the game's own alphabet.
origin(0, 360);
round(0, 0, 180, 146, 5, bark);
round(1, 1, 178, 144, 4, sand);
round(2, 2, 176, 142, 3, navy);
round(3, 3, 174, 140, 2, iron);
for (let i = 0; i < 90; i++) {
  const x = 5 + ((i * 61) % 164),
    y = 5 + ((i * 37) % 135);
  rect(x, y, 3 + (i % 3), 1, i % 2 ? seam : steel);
}
for (const [x, y, w, h] of [
  [95, 50, 67, 37],
  [54, 60, 44, 36],
  [90, 93, 46, 40],
  [122, 98, 39, 26],
  [33, 85, 16, 15],
  [152, 110, 9, 12],
  [24, 32, 11, 8],
]) {
  oval(x, y, w, h, steel);
  oval(x, y, w - 1, h - 1, sand);
  oval(x, y, w - 2, h - 2, teal);
  oval(x, y, w - 4, h - 4, jade);
}
for (const [x, y] of [
  [38, 43],
  [83, 38],
  [121, 47],
  [60, 87],
  [112, 127],
  [17, 96],
  [42, 113],
  [137, 86],
  [149, 73],
]) {
  for (let i = 0; i < 4; i++) {
    const u = x + ((i * 7) % 15),
      v = y + ((i * 11) % 5);
    rect(u, v, 2, 5, ink);
    oval(u, v, 3, 4, navy);
    oval(u, v - 1, 3, 3, i % 2 ? teal : leaf);
    dot(u - 1, v - 3, lime);
  }
}
for (const [x, y] of [
  [53, 49],
  [71, 44],
  [90, 56],
  [128, 34],
  [47, 68],
  [98, 99],
  [128, 103],
  [70, 90],
  [69, 110],
]) {
  cabin(x, y, steel, iron, gold);
  rect(x + 3, y - 4, 7, 2, rose);
}
const route = [
  [24, 48],
  [49, 23],
  [103, 23],
  [151, 41],
  [151, 87],
  [119, 119],
  [59, 119],
  [24, 84],
];
const corners = [
  [24, 48],
  [49, 23],
  [103, 23],
  [133, 23],
  [151, 41],
  [151, 87],
  [119, 119],
  [59, 119],
  [24, 84],
  [24, 48],
];
for (const [size, color] of [
  [6, ink],
  [4, bone],
  [2, coral],
]) {
  const k = size / 2;
  for (let i = 1; i < corners.length; i++) {
    const [x, y] = corners[i - 1],
      [u, v] = corners[i];
    line(x - k, y - k, u - k, v - k, color, size);
  }
}
for (const [x, y] of route) {
  oval(x, y, 8, 8, ink);
  oval(x, y, 7, 7, brass);
  oval(x, y, 6, 6, bone);
  oval(x, y, 5, 5, navy);
}
for (const x of [77, 87, 97]) rect(x, 65, 6, 2, steel);
for (const s of [-1, 1]) {
  line(88, 60, 88 + s * 7, 74, ink, 2);
  line(88, 60, 88 + s * 6, 73, gold);
  line(88, 70, 88 + s * 6, 73, gold);
}
star(88, 57, bone);

// Harbor skyline through the observatory window on the portrait cards.
origin(184, 360);
round(0, 0, 200, 62, 4, iron);
for (let j = 1; j < 5; j++) rect(2, 10 * j, 196, 9, [iron, seam, teal, steel, sand][j]);
oval(146, 24, 14, 14, coral);
oval(146, 22, 13, 12, gold);
for (const [x, y] of [
  [16, 9],
  [34, 18],
  [105, 11],
  [133, 19],
  [168, 9],
  [184, 21],
])
  star(x, y, bone);
for (let i = 0; i < 12; i++) rect(5 + i * 13, 8 + ((i * 7) % 17), 9 + (i % 3) * 3, 1, steel);
skyline(3, 39, 190);
rect(1, 38, 198, 13, navy);
for (let j = 0; j < 42; j++)
  rect(3 + ((j * 89) % 191), 39 + ((j * 7) % 11), 4, j % 3 === 0 ? 2 : 1, j % 4 ? seam : gold);
for (const x of [18, 69, 131, 181]) {
  rect(x - 1, 15, 3, 39, ink);
  rect(x, 18, 1, 32, iron);
  round(x - 4, 14, 9, 10, 2, ink);
  rect(x - 2, 16, 5, 6, gold);
  rect(x - 1, 16, 3, 5, bone);
}
rect(1, 50, 198, 10, slate);
rail(1, 49, 198);
rect(4, 59, 192, 2, black);
for (let j = 5; j < 197; j += 7) rect(j, 57, 4, 1, copper);
origin(184, 424);
carriage(0, 8);
carriage(35, 8);
carriage(70, 8, true);

// The inventory ticket and postmark are two sizes of the same punched stock.
origin(352, 0);
for (const [d, c] of [
  [0, brass],
  [1, sand],
  [2, bone],
  [4, copper],
  [5, bone],
])
  round(d, d, 140 - d * 2, 138 - d * 2, Math.max(1, 8 - d), c);
for (let x = 8; x < 134; x += 5) rect(x, 74, 3, 1, copper);
for (const x of [4, 135])
  for (const y of [74, 18, 119]) {
    oval(x, y, 3, 3, copper);
    oval(x, y, 2, 2, ink);
  }
for (let x = 13; x < 128; x += 4) rect(x, 122, 1 + (x % 3), 6, brass);
for (const [r, c] of [
  [32, sand],
  [31, bone],
  [29, bark],
  [28, iron],
  [26, navy],
])
  oval(70, 39, r, r, c);
for (const s of [-1, 1]) {
  for (let i = 0; i < 4; i++) {
    const x = 70 + s * 31,
      w = 24 - 4 * i;
    rect(s < 0 ? x - w : x, 32 + i * 5, w, 3, i ? copper : coral);
  }
}
star(26, 21, copper);
star(114, 55, copper);

// Enamel platform and service pictograms, then weather and collectible pins.
// Coordinates within these cells include padding for a one-pixel dark contour.
function stamp(index) {
  origin((index % 32) * 16, 512 + 16 * Math.floor(index / 32));
}
function gear(sheen, edge, body) {
  for (const [x, y] of [
    [6, 1],
    [11, 3],
    [12, 7],
    [11, 11],
    [6, 12],
    [2, 11],
    [1, 7],
    [2, 3],
  ]) {
    rect(x, y, 3, 3, edge);
    rect(x, y, 2, 2, sheen);
  }
  oval(8, 8, 6, 6, edge);
  oval(8, 7, 5, 5, body);
  oval(8, 8, 4, 4, sheen);
  oval(8, 8, 3, 3, edge);
  oval(8, 8, 2, 2, ink);
}
stamp(0);
rect(5, 1, 6, 1, gold);
rect(7, 2, 2, 1, steel);
round(2, 3, 12, 10, 2, ox);
round(3, 3, 10, 9, 1, coral);
rect(4, 3, 8, 1, bone);
for (const x of [4, 8]) {
  rect(x, 5, 4, 4, ink);
  rect(x, 5, 3, 3, sky);
  dot(x, 7, glass);
  rect(x, 10, 3, 1, bone);
  line(x + 1, 13, x - 1, 15, steel);
}
rect(4, 12, 8, 1, steel);
rect(3, 14, 8, 1, steel);
stamp(1);
for (let i = 0; i < 13; i++) {
  const h = i <= 4 ? 4 - i / 2 : i <= 8 ? i / 2 : 8 - i / 2;
  rect(1 + i, Math.round(h), 1, 10, i < 4 ? sky : i < 8 ? teal : bone);
}
line(2, 9, 5, 6, ox);
line(5, 6, 8, 9, rose);
line(8, 9, 12, 5, ox);
oval(11, 5, 2, 2, rose);
dot(11, 5, bone);
stamp(2);
round(5, 1, 6, 5, 1, gold);
rect(6, 2, 4, 3, ink);
round(1, 6, 14, 8, 2, brass);
round(2, 4, 12, 10, 2, ox);
round(2, 3, 12, 6, 2, coral);
rect(4, 3, 8, 1, gold);
round(4, 9, 8, 4, 1, copper);
rect(7, 7, 2, 4, gold);
rect(7, 8, 2, 1, bone);
for (const x of [3, 12]) rect(x, 6, 1, 6, bark);
stamp(3);
round(3, 2, 11, 12, 1, ox);
rect(4, 1, 9, 12, coral);
rect(5, 2, 7, 9, bone);
for (let y = 3; y < 12; y += 3) {
  rect(1, y, 4, 1, glass);
  rect(6, y, 5, 1, sand);
}
rect(9, 8, 2, 7, rose);
dot(9, 14, pink);
stamp(4);
for (const [x, y, hat, body] of [
  [11, 6, coral, gold],
  [5, 5, teal, mint],
]) {
  round(x - 4, y + 3, 8, 5, 2, hat);
  rect(x - 1, y + 4, 2, 3, body);
  oval(x, y, 3, 3, hat);
  rect(x - 2, y, 5, 3, body);
  dot(x - 1, y, navy);
  dot(x + 1, y, navy);
}
stamp(5);
round(2, 4, 12, 7, 2, teal);
round(4, 3, 8, 11, 1, mint);
for (const s of [-1, 1]) {
  line(7 + 2 * s, 2, 7 + 5 * s, 5, sky, 2);
  line(7 + 2 * s, 3, 7, 6, navy, 2);
}
rect(7, 6, 1, 8, jade);
dot(8, 9, coral);
dot(8, 12, coral);
rect(5, 12, 2, 1, jade);
rect(10, 12, 2, 1, jade);
stamp(6);
gear(sky, seam, glass);
stamp(7);
round(1, 3, 14, 10, 2, copper);
round(1, 3, 14, 9, 2, gold);
for (const x of [1, 14]) rect(x, 7, 1, 2, ink);
for (const y of [4, 6, 8, 10]) dot(10, y, ox);
rect(3, 5, 6, 1, bark);
rect(3, 7, 4, 1, ox);
rect(3, 9, 5, 1, copper);
rect(12, 5, 1, 5, bone);
stamp(8);
round(1, 2, 14, 10, 3, teal);
round(1, 2, 14, 9, 3, sky);
rect(4, 10, 2, 4, sky);
dot(6, 11, sky);
for (const x of [4, 7, 10]) rect(x, 6, 2, 2, navy);
stamp(9);
oval(8, 8, 6, 6, copper);
oval(7, 7, 6, 6, gold);
oval(7, 7, 4, 4, brass);
oval(7, 7, 3, 3, coral);
line(7, 5, 7, 9, bone);
line(5, 7, 9, 7, bone);
line(3, 4, 5, 2, bone);
stamp(10);
oval(8, 8, 4, 4, coral);
oval(7, 7, 3, 3, gold);
star(6, 6, bone);
for (let i = 0; i < 8; i++) {
  const p = (i * Math.PI) / 4;
  line(
    8 + Math.round(6 * Math.cos(p)),
    8 + Math.round(6 * Math.sin(p)),
    8 + Math.round(7 * Math.cos(p)),
    8 + Math.round(7 * Math.sin(p)),
    gold,
  );
}
stamp(11);
for (let y = 2; y < 14; y++)
  for (let x = 1; x < 14; x++)
    if ((x - 7) ** 2 + (y - 8) ** 2 <= 36 && (x - 10) ** 2 + (y - 5) ** 2 > 29)
      dot(x, y, y < 11 ? bone : gold);
star(11, 5, ice);
dot(3, 2, ice);
for (let i = 12; i <= 14; i++) {
  stamp(i);
  const y = i === 12 ? 8 : 5;
  oval(8, y, 4, 4, sky);
  oval(5, y + 1, 3, 3, ice);
  oval(12, y + 1, 2, 2, sky);
  round(1, y + 1, 14, 4, 2, steel);
  rect(2, y + 1, 12, 2, glass);
  rect(6, y - 3, 4, 1, pearl);
  if (i === 13) for (const x of [4, 8, 12]) line(x, 10, x - 2, 13, glass);
  if (i === 14) {
    line(8, 7, 5, 10, gold, 2);
    rect(5, 10, 6, 1, bone);
    line(9, 11, 7, 13, gold, 2);
  }
}
stamp(15);
oval(8, 6, 4, 3, steel);
for (let y = 5; y < 14; y += 3) round(1 + (y % 2) * 2, y, 12, 2, 0, y < 10 ? sky : glass);
stamp(16);
for (const [y, x, k] of [
  [6, 10, -1],
  [8, 13, -1],
  [10, 8, 1],
]) {
  rect(2, y, x - 1, 1, sky);
  rect(x, y + Math.min(0, 3 * k), 2, 4, glass);
  rect(x - 2, y + 3 * k, 3, 1, sky);
}
stamp(17);
line(8, 8, 13, 1, gold);
line(10, 8, 14, 2, gold);
for (const x of [3, 6]) {
  line(x, 5, x + 1, 3, sky);
  dot(x, 2, sky);
}
oval(8, 9, 6, 4, ox);
oval(8, 8, 6, 3, coral);
rect(2, 7, 12, 2, bone);
rect(4, 7, 8, 1, copper);
dot(9, 7, leaf);
rect(5, 11, 6, 1, gold);
rect(6, 13, 4, 1, bone);
stamp(18);
round(10, 6, 5, 5, 1, bone);
rect(11, 7, 3, 3, teal);
round(2, 5, 10, 8, 2, glass);
rect(3, 5, 8, 2, bone);
rect(4, 5, 6, 1, jade);
rect(2, 13, 11, 1, sky);
for (const x of [5, 8]) line(x, 3, x + 1, 1, paper);
star(6, 9, mint);
stamp(19);
oval(9, 8, 5, 5, ox);
oval(8, 7, 5, 5, coral);
rect(3, 8, 11, 4, copper);
rect(2, 10, 9, 2, gold);
rect(1, 11, 6, 2, coral);
rect(7, 1, 3, 2, brass);
line(8, 3, 6, 8, gold);
rect(9, 7, 3, 2, bone);
stamp(20);
line(8, 5, 7, 1, sand);
oval(10, 2, 2, 1, lime);
for (const x of [6, 10]) {
  oval(x, 9, 4, 5, ox);
  oval(x - 1, 8, 3, 4, rose);
}
rect(5, 6, 2, 2, pink);
star(10, 9, gold);
stamp(21);
oval(8, 3, 2, 2, gold);
dot(8, 3, ink);
oval(8, 13, 1, 1, coral);
round(4, 4, 9, 8, 3, copper);
round(4, 4, 7, 8, 2, gold);
rect(6, 5, 1, 4, bone);
rect(2, 11, 12, 2, coral);
rect(3, 11, 10, 1, gold);
stamp(22);
line(5, 14, 8, 5, leaf);
line(7, 12, 12, 10, leaf, 2);
for (const [x, y] of [
  [8, 3],
  [4, 5],
  [11, 6],
  [5, 8],
  [9, 9],
]) {
  oval(x, y, 2, 2, lilac);
  rect(x - 1, y - 1, 2, 1, ice);
}
oval(7, 6, 2, 2, gold);
dot(6, 5, bone);
stamp(23);
for (const [r, c] of [
  [7, ice],
  [6, lilac],
  [4, teal],
  [3, mint],
])
  for (let i = -r; i <= r; i++) rect(8 - r + Math.abs(i), 8 + i, 2 * (r - Math.abs(i)) + 1, 1, c);
star(8, 8, bone);
dot(3, 3, gold);
dot(13, 3, gold);
stamp(24);
for (const s of [-1, 1]) {
  oval(8 + 3 * s, 6, 3, 4, rose);
  oval(8 + 3 * s, 6, 1, 2, navy);
  line(7, 5, 7 + s * 4, 12, pink, 2);
}
round(6, 5, 5, 4, 1, gold);
stamp(25);
gear(gold, copper, coral);
stamp(26);
for (let y = 1; y <= 13; y++) {
  const r = Math.min(y, 14 - y);
  rect(8 - r, y, r, 1, y < 7 ? sky : glass);
  rect(8, y, r, 1, y < 7 ? glass : lilac);
}
line(8, 2, 5, 7, pearl);
line(5, 7, 8, 12, sky);
line(2, 7, 13, 7, teal);
stamp(27);
for (let y = 2; y <= 13; y++) {
  const x = Math.max(2, 12 - y);
  rect(x, y, Math.min(14, 20 - y) - x, 1, y < 8 ? mint : teal);
}
line(4, 9, 11, 3, bone);
line(6, 12, 11, 9, glass);
stamp(28);
for (const [x, y] of [
  [4, 8],
  [11, 6],
  [7, 1],
]) {
  round(x - 2, y, 5, 13 - y, 2, lilac);
  rect(x - 1, y + 2, 2, 11 - y, ice);
  dot(x, y + 1, bone);
}
line(3, 13, 9, 11, steel);
stamp(29);
oval(7, 12, 3, 2, copper);
oval(6, 11, 2, 1, gold);
line(7, 11, 9, 4, leaf);
for (const [x, y] of [
  [4, 5],
  [11, 3],
  [10, 8],
]) {
  oval(x, y, 3, 2, leaf);
  rect(x - 2, y - 1, 5, 1, lime);
}
stamp(30);
rect(6, 4, 4, 8, brass);
rect(6, 4, 2, 8, gold);
for (const y of [2, 11]) {
  round(2, y, 12, 3, 1, copper);
  rect(3, y, 10, 1, bone);
  rect(4, y + 1, 8, 1, gold);
}
star(8, 7, coral);
stamp(31);
for (let i = -2; i <= 2; i++) {
  const x = 7 + 2 * i,
    y = 2 + Math.abs(i) * 2;
  line(7, 12, x, y, rose, 2);
  line(7, 11, x, y, pink);
  rect(x, y, 2, 1, bone);
}
rect(5, 12, 6, 2, coral);
star(8, 10, bone);
stamp(32);
round(2, 1, 12, 13, 2, brass);
rect(3, 1, 10, 11, navy);
rect(3, 12, 10, 1, bone);
rect(4, 1, 1, 11, lilac);
star(9, 6, gold);
dot(6, 3, mint);
dot(11, 9, mint);
stamp(33);
round(4, 1, 9, 14, 2, teal);
round(5, 2, 7, 12, 1, sky);
rect(6, 4, 5, 7, navy);
star(8, 7, mint);
dot(8, 12, iron);
stamp(34);
for (const [x, y] of [
  [8, 1],
  [14, 6],
  [12, 14],
  [4, 14],
  [2, 6],
]) {
  line(8, 8, x, y, copper, 2);
  line(7, 7, x - 1, y - 1, gold, 2);
}
oval(8, 8, 4, 3, gold);
star(7, 6, bone);
stamp(35);
for (let y = 0; y < 13; y++) {
  const w = Math.min(y + 1, 8, 16 - y);
  rect(1, y + 1, w, 1, ink);
  if (y > 1) rect(2, y + 1, w - 2, 1, bone);
}
line(5, 8, 9, 13, ink, 2);
line(5, 8, 9, 13, gold);
stamp(36);
round(1, 3, 14, 10, 2, copper);
rect(2, 4, 12, 8, bone);
for (const s of [-1, 1]) line(s > 0 ? 13 : 2, 4, 8, 9, bark);
rect(7, 7, 3, 3, rose);
stamp(37);
round(2, 4, 12, 9, 2, steel);
rect(3, 5, 10, 7, jade);
line(4, 4, 9, 1, sky);
oval(6, 8, 2, 2, glass);
rect(10, 7, 2, 3, gold);
stamp(38);
round(4, 6, 8, 8, 1, gold);
round(5, 2, 6, 7, 2, bone);
rect(6, 4, 4, 2, ink);
rect(7, 9, 2, 3, bark);
stamp(39);
for (let y = 0; y < 7; y++) {
  const w = Math.min(y + 1, 7 - y);
  rect(6, y + 5, w + 1, 1, gold);
}
line(2, 8, 8, 8, bone);
// The weather dial's six-armed ice crystal. Its upper forks catch skylight.
stamp(40);
for (const side of [-1, 1]) {
  const tip = side < 0 ? pearl : ice;
  line(8, 8, 8, 8 + 6 * side, tip);
  for (const wing of [-1, 1]) {
    line(8, 8 + 3 * side, 8 + wing * 2, 8 + 5 * side, sky);
    line(8, 8, 8 + wing * 6, 8 + side * 3, tip);
    line(8 + wing * 4, 8 + side * 2, 8 + wing * 4, 8 + side * 4, sky);
    dot(8 + wing * 5, 8 + side, glass);
  }
}
rect(7, 7, 3, 3, pearl);
dot(8, 8, glass);
writeFileSync(new URL('../art/interface.png', import.meta.url), PNG.sync.write(plate));
