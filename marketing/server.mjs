// Node 24. The site has no dependency on the game server or its save database.
import { createHash, randomBytes } from 'node:crypto';
import { closeSync, existsSync, mkdirSync, openSync, realpathSync } from 'node:fs';
import { open, realpath } from 'node:fs/promises';
import { createServer } from 'node:http';
import { basename, dirname, extname, join, resolve, sep } from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import { pipeline } from 'node:stream/promises';

const root = realpathSync(join(import.meta.dirname, 'public'));
const types = new Map(
  Object.entries({
    '.html': 'text/html; charset=utf-8',
    '.css': 'text/css; charset=utf-8',
    '.js': 'text/javascript; charset=utf-8',
    '.mjs': 'text/javascript; charset=utf-8',
    '.json': 'application/json',
    '.webmanifest': 'application/manifest+json',
    '.txt': 'text/plain; charset=utf-8',
    '.vtt': 'text/vtt; charset=utf-8',
    '.svg': 'image/svg+xml',
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.webp': 'image/webp',
    '.avif': 'image/avif',
    '.gif': 'image/gif',
    '.ico': 'image/x-icon',
    '.mp4': 'video/mp4',
    '.webm': 'video/webm',
    '.mov': 'video/quicktime',
    '.mp3': 'audio/mpeg',
    '.ogg': 'audio/ogg',
    '.wav': 'audio/wav',
    '.m4a': 'audio/mp4',
    '.ttf': 'font/ttf',
    '.otf': 'font/otf',
    '.woff': 'font/woff',
    '.woff2': 'font/woff2',
  }),
);

// Support single byte ranges, including open-ended and suffix requests from media players.
function rangeOf(header, size) {
  const m = /^bytes=(\d*)-(\d*)$/i.exec(header.trim());
  if (!m || (!m[1] && !m[2])) return;
  const start = m[1] ? Number(m[1]) : Math.max(0, size - Number(m[2]));
  const end = m[1] && m[2] ? Math.min(size - 1, Number(m[2])) : size - 1;
  if (start <= end) return { start, end };
}
async function serveFile(req, res, path) {
  if (!['GET', 'HEAD'].includes(req.method)) {
    res.writeHead(405, { Allow: 'GET, HEAD' }).end();
    return;
  }
  let name;
  try {
    name = decodeURIComponent(path === '/' ? '/index.html' : path);
  } catch {
    return res.writeHead(400).end();
  }
  const mime = types.get(extname(name).toLowerCase());
  if (
    !mime ||
    !name.startsWith('/') ||
    name.includes('\\') ||
    name.includes('\0') ||
    name.split('/').some((p) => p.startsWith('.'))
  ) {
    return res.writeHead(404).end();
  }
  const file = await realpath(join(root, name));
  if (
    !file.startsWith(root + sep) ||
    file
      .slice(root.length + 1)
      .split(sep)
      .some((p) => p.startsWith('.')) ||
    types.get(extname(file).toLowerCase()) !== mime
  )
    return res.writeHead(404).end();
  const handle = await open(file, 'r');
  try {
    const stat = await handle.stat();
    if (!stat.isFile()) return res.writeHead(404).end();
    const size = stat.size;
    const requested = req.method === 'GET' && req.headers.range;
    const range = requested && rangeOf(requested, size);
    res.setHeader('Accept-Ranges', 'bytes');
    if (requested && !range) return res.writeHead(416, { 'Content-Range': 'bytes */' + size }).end();
    if (range) res.setHeader('Content-Range', `bytes ${range.start}-${range.end}/${size}`);
    res.writeHead(range ? 206 : 200, {
      'Content-Type': mime,
      'Content-Length': range ? range.end - range.start + 1 : size,
      'Cache-Control': 'no-cache',
      'Last-Modified': stat.mtime.toUTCString(),
    });
    if (req.method === 'HEAD' || !size) return res.end();
    await pipeline(handle.createReadStream(range || {}), res);
  } finally {
    await handle.close();
  }
}

function openWishlist(filename) {
  const path = resolve(filename);
  if (path.startsWith(root + sep)) throw new Error('WISHLIST_DB must be outside public');
  mkdirSync(dirname(path), { recursive: true, mode: 0o700 });
  const actual = existsSync(path) ? realpathSync(path) : join(realpathSync(dirname(path)), basename(path));
  if (actual.startsWith(root + sep)) throw new Error('WISHLIST_DB must be outside public');
  closeSync(openSync(actual, 'a', 0o600));
  const db = new DatabaseSync(actual);
  db.exec(`
    PRAGMA foreign_keys=ON;
    PRAGMA busy_timeout=3000;
    PRAGMA journal_mode=WAL;
    CREATE TABLE IF NOT EXISTS wishlist(
      email TEXT PRIMARY KEY COLLATE NOCASE,
      created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
    ) STRICT;
    CREATE TABLE IF NOT EXISTS wishlist_claims(
      token_hash TEXT PRIMARY KEY,
      email TEXT NOT NULL REFERENCES wishlist(email)
    ) STRICT;
    CREATE INDEX IF NOT EXISTS claims_by_email ON wishlist_claims(email);
  `);
  const find = db.prepare('SELECT email FROM wishlist_claims WHERE token_hash=?');
  const add = db.prepare('INSERT OR IGNORE INTO wishlist(email) VALUES (?)');
  const claim = db.prepare('INSERT OR REPLACE INTO wishlist_claims(token_hash,email) VALUES (?,?)');
  const release = db.prepare('DELETE FROM wishlist_claims WHERE token_hash=?');
  const prune = db.prepare(
    'DELETE FROM wishlist WHERE email=? AND NOT EXISTS (SELECT 1 FROM wishlist_claims WHERE email=?)',
  );
  return {
    saved: (key) => !!key && !!find.get(key),
    change(key, email) {
      // A repeated signup in another browser must never give that browser the
      // ability to revoke someone else's signup or reveal that it existed.
      db.exec('BEGIN IMMEDIATE');
      try {
        const old = find.get(key);
        if (email) {
          add.run(email);
          claim.run(key, email);
        } else release.run(key);
        if (old && old.email !== email) prune.run(old.email, old.email);
        db.exec('COMMIT');
      } catch (err) {
        db.exec('ROLLBACK');
        throw err;
      }
    },
    close: () => db.close(),
  };
}

function emailAddress(raw) {
  if (typeof raw !== 'string') return;
  const email = raw.trim().toLowerCase();
  const [local, host, ...rest] = email.split('@');
  if (!local || !host || rest.length || email.length > 254 || local.length > 64) return;
  if (
    !/^[a-z0-9.!#$%&'*+/=?^_`{|}~-]+$/.test(local) ||
    local.startsWith('.') ||
    local.endsWith('.') ||
    local.includes('..')
  )
    return;
  const labels = host.split('.');
  if (labels.length < 2 || !/^[a-z][a-z0-9-]+$/.test(labels.at(-1))) return;
  if (labels.every((s) => /^[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?$/.test(s))) return email;
}

function limiter() {
  const windows = new Map();
  return (address) => {
    const now = Date.now();
    let entry = windows.get(address);
    if (!entry || entry.end <= now) {
      if (windows.size >= 4096) {
        for (const [ip, w] of windows) if (w.end <= now) windows.delete(ip);
        if (windows.size >= 4096) return false;
      }
      entry = { end: now + 60000, count: 0 };
      windows.set(address, entry);
    }
    return ++entry.count <= 30;
  };
}
const hash = (token) => createHash('sha256').update(token).digest('hex');
async function wishlist(req, res, store, allow) {
  res.setHeader('Cache-Control', 'no-store');
  const reply = (code, body) =>
    res.writeHead(code, { 'Content-Type': 'application/json; charset=utf-8' }).end(JSON.stringify(body));
  const fail = (code, error) => reply(code, { ok: false, error });
  const { origin, host, cookie = '' } = req.headers;
  if (
    (origin && origin !== 'http://' + host && origin !== 'https://' + host) ||
    ['cross-site', 'same-site'].includes(req.headers['sec-fetch-site'])
  )
    return fail(403, 'Use this site to manage your wishlist.');
  const token = /(?:^|;\s*)nh_wishlist=([a-f0-9]{64})(?:;|$)/.exec(cookie)?.[1];
  const key = token && hash(token);
  if (req.method === 'GET') return reply(200, { saved: store.saved(key) });
  if (!['POST', 'DELETE'].includes(req.method)) {
    res.setHeader('Allow', 'GET, POST, DELETE');
    return fail(405, 'Unsupported method.');
  }
  if (!allow(req.socket.remoteAddress)) {
    res.setHeader('Retry-After', '60');
    return fail(429, 'Please wait a minute and try again.');
  }
  const tls =
    req.socket.encrypted || req.headers['x-forwarded-proto'] === 'https' || origin?.startsWith('https:');
  const setCookie = (value, age) =>
    res.setHeader(
      'Set-Cookie',
      `nh_wishlist=${value}; Path=/api/wishlist; HttpOnly; SameSite=Strict; Max-Age=${age}${tls ? '; Secure' : ''}`,
    );
  if (req.method === 'DELETE') {
    if (key) store.change(key, null);
    setCookie('', 0);
    return reply(200, { ok: true });
  }
  if (req.headers['content-type']?.split(';')[0].trim().toLowerCase() !== 'application/json')
    return fail(415, 'Send JSON.');
  const chunks = [];
  let size = 0;
  for await (const chunk of req.iterator({ destroyOnReturn: false })) {
    size += chunk.length;
    if (size > 2048) {
      req.resume();
      return fail(413, 'Request too large.');
    }
    chunks.push(chunk);
  }
  let email;
  try {
    email = emailAddress(
      JSON.parse(new TextDecoder('utf-8', { fatal: true }).decode(Buffer.concat(chunks)))?.email,
    );
  } catch {
    return fail(400, 'Invalid JSON.');
  }
  if (!email) return fail(400, 'Enter a valid email address.');
  const owner = store.saved(key) ? token : randomBytes(32).toString('hex');
  store.change(hash(owner), email);
  setCookie(owner, 31536000);
  return reply(200, { ok: true });
}

export async function startMarketing({
  host = process.env.HOST || '127.0.0.1',
  port = Number(process.env.PORT ?? 4173),
  db = process.env.WISHLIST_DB || join(import.meta.dirname, '../.local/wishlist.sqlite'),
} = {}) {
  const store = openWishlist(db);
  const allow = limiter();
  const server = createServer({ requestTimeout: 15000, headersTimeout: 10000 }, async (req, res) => {
    res.setHeader('X-Content-Type-Options', 'nosniff');
    res.setHeader('Referrer-Policy', 'same-origin');
    res.setHeader(
      'Content-Security-Policy',
      "default-src 'self'; img-src 'self' data:; media-src 'self' blob:; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'",
    );
    const path = req.url.split('?')[0];
    try {
      if (path === '/api/wishlist') await wishlist(req, res, store, allow);
      else await serveFile(req, res, path);
    } catch (err) {
      if (res.headersSent || res.destroyed) return res.destroy();
      if (['ENOENT', 'EISDIR', 'ENOTDIR', 'EACCES', 'ENAMETOOLONG'].includes(err.code))
        return res.writeHead(404).end();
      res
        .writeHead(500, { 'Content-Type': 'application/json' })
        .end(JSON.stringify({ ok: false, error: 'Could not complete request.' }));
    }
  });
  server.once('close', store.close);
  await new Promise((done, reject) => {
    server.once('error', reject);
    server.listen(port, host, done);
  }).catch((err) => {
    store.close();
    throw err;
  });
  return server;
}

if (import.meta.main) {
  const server = await startMarketing();
  const { address, port } = server.address();
  console.log(`Neon Harbor wishlist at http://${address}:${port}`);
  process.once('SIGINT', () => server.close());
  process.once('SIGTERM', () => server.close());
}
