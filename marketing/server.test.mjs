import { test } from 'node:test';
import assert from 'node:assert/strict';
import { copyFile, mkdir, mkdtemp, rm, symlink, writeFile } from 'node:fs/promises';
import { join } from 'node:path';
import { tmpdir } from 'node:os';
import { pathToFileURL } from 'node:url';
import { DatabaseSync } from 'node:sqlite';
import { createHash } from 'node:crypto';

async function fixture(t) {
  // Copy the standalone server so asset and symlink fixtures never touch the actual site.
  const dir = await mkdtemp(join(tmpdir(), 'nh-wishlist-'));
  const root = join(dir, 'public');
  const db = join(dir, 'private', 'test.sqlite');
  await mkdir(root);
  const script = join(dir, 'server.mjs');
  await copyFile(new URL('server.mjs', import.meta.url), script);
  const { startMarketing } = await import(pathToFileURL(script).href);
  let server;
  async function stop() {
    if (server?.listening)
      await new Promise((done, reject) => server.close((err) => (err ? reject(err) : done())));
  }
  async function restart() {
    await stop();
    server = await startMarketing({ db, port: 0, host: '127.0.0.1' });
  }
  t.after(async () => {
    await stop();
    await rm(dir, { recursive: true, force: true });
  });
  await restart();
  function get(path, init) {
    return fetch('http://127.0.0.1:' + server.address().port + path, init);
  }
  function request(method, body, cookie, headers = {}) {
    return get('/api/wishlist', {
      method,
      headers: { 'content-type': 'application/json; charset=utf-8', ...(cookie && { cookie }), ...headers },
      body: typeof body === 'string' ? body : JSON.stringify(body),
    });
  }
  const read = (sql) => {
    const conn = new DatabaseSync(db, { readOnly: true });
    try {
      return conn.prepare(sql).all();
    } finally {
      conn.close();
    }
  };
  return { db, root, dir, get, request, read, restart, startMarketing };
}

async function save(f, email, cookie) {
  const r = await f.request('POST', { email }, cookie);
  assert.equal(r.status, 200);
  assert.deepEqual(await r.json(), { ok: true });
  assert.match(r.headers.get('cache-control'), /no-store/);
  const token = r.headers.get('set-cookie');
  assert.match(token, /^nh_wishlist=[a-f0-9]{64};/);
  assert.match(token, /HttpOnly/i);
  assert.match(token, /SameSite=Strict/i);
  assert.match(token, /Path=\/api\/wishlist/);
  assert.ok(!token.includes(email));
  return token.split(';')[0];
}

test('case-insensitive wishlist, independent browser ownership, private status, restart and deletion', async (t) => {
  const f = await fixture(t);
  const saved = async (cookie) => (await f.request('GET', undefined, cookie)).json();
  assert.deepEqual(await saved(), { saved: false });
  const a = await save(f, ' Jun+Neon@Example.COM ');
  assert.deepEqual(await saved(a), { saved: true });
  assert.equal(await save(f, 'jun+neon@example.com', a), a);
  const b = await save(f, 'Jun+neon@example.com');
  assert.notEqual(a, b);
  assert.deepEqual(
    f.read('SELECT email FROM wishlist').map((x) => x.email),
    ['jun+neon@example.com'],
  );
  const hashes = f.read('SELECT token_hash FROM wishlist_claims').map((x) => x.token_hash);
  assert.equal(hashes.length, 2);
  assert.ok(hashes.includes(createHash('sha256').update(a.split('=')[1]).digest('hex')));
  assert.ok(!hashes.includes(a.split('=')[1]));
  await f.restart();
  assert.deepEqual(await saved('ignored=1; ' + b + '; other=2'), { saved: true });
  const forged = 'nh_wishlist=' + 'a'.repeat(64);
  assert.deepEqual(await saved(forged), { saved: false });
  assert.equal((await f.request('DELETE', { email: 'jun+neon@example.com' }, forged)).status, 200);
  assert.deepEqual(await saved(a), { saved: true });
  const remove = await f.request('DELETE', undefined, a);
  assert.deepEqual(await remove.json(), { ok: true });
  assert.match(remove.headers.get('set-cookie'), /Max-Age=0/);
  assert.deepEqual(await saved(a), { saved: false });
  assert.deepEqual(await saved(b), { saved: true });
  assert.equal(f.read('SELECT * FROM wishlist').length, 1);
  const replacement = await save(f, 'Second@EXAMPLE.NET', b);
  assert.deepEqual(
    f.read('SELECT email FROM wishlist').map((x) => x.email),
    ['second@example.net'],
  );
  for (let i = 0; i < 2; i++) assert.equal((await f.request('DELETE', undefined, replacement)).status, 200);
  assert.equal(f.read('SELECT * FROM wishlist').length, 0);
  assert.equal(f.read('SELECT * FROM wishlist_claims').length, 0);
});

test('validation, request limits, origin checks, and secure cookie behind an HTTPS proxy', async (t) => {
  const f = await fixture(t);
  for (const body of [
    '{',
    'null',
    {},
    { email: false },
    { email: 'user@localhost' },
    { email: 'a..b@example.org' },
    { email: 'a@-bad.org' },
    { email: 'a@bad..com' },
    { email: 'x@example.org\nBcc: x@example.org' },
    { email: 'x'.repeat(65) + '@example.org' },
    { email: 'hello@example.org extra' },
  ]) {
    const invalid = await f.request('POST', body);
    assert.equal(invalid.status, 400, JSON.stringify(body));
    assert.equal((await invalid.json()).ok, false);
  }
  assert.equal((await f.request('POST', 'x'.repeat(2200))).status, 413);
  assert.equal((await f.request('POST', {}, null, { 'content-type': 'text/plain' })).status, 415);
  assert.equal((await f.request('POST', {}, null, { origin: 'https://unrelated.example.org' })).status, 403);
  assert.equal((await f.request('DELETE', undefined, null, { 'sec-fetch-site': 'cross-site' })).status, 403);
  assert.equal((await f.request('PUT', {})).status, 405);
  assert.equal(f.read('SELECT * FROM wishlist').length, 0);
  const secure = await f.request('POST', { email: 'email@example.org' }, null, {
    'x-forwarded-proto': 'https',
  });
  assert.equal(secure.status, 200);
  assert.match(secure.headers.get('set-cookie'), /; Secure/);
});

test('write throttling leaves status available', async (t) => {
  const f = await fixture(t);
  for (let i = 0; i < 30; i++) assert.equal((await f.request('POST', {})).status, 400);
  const limited = await f.request('POST', { email: 'sample@example.org' });
  assert.equal(limited.status, 429);
  assert.ok(Number(limited.headers.get('retry-after')) > 0);
  assert.deepEqual(await (await f.request('GET')).json(), { saved: false });
});

test('only static public files are available, including fonts, imagery and audio', async (t) => {
  const f = await fixture(t);
  await writeFile(join(f.root, 'index.html'), '<h1>Harbor</h1>');
  const index = await f.get('/?source=direct');
  assert.equal(await index.text(), '<h1>Harbor</h1>');
  assert.match(index.headers.get('content-security-policy'), /default-src 'self'/);
  for (const [file, mime] of [
    ['style.css', 'text/css'],
    ['page.js', 'text/javascript'],
    ['map.svg', 'image/svg+xml'],
    ['game.png', 'image/png'],
    ['shot.webp', 'image/webp'],
    ['pixel.ttf', 'font/ttf'],
    ['font.woff2', 'font/woff2'],
    ['music.mp3', 'audio/mpeg'],
  ]) {
    await writeFile(join(f.root, file), 'asset');
    const response = await f.get('/' + file);
    assert.equal(response.headers.get('content-type').split(';')[0], mime);
    assert.equal(await response.text(), 'asset');
  }
  await writeFile(join(f.dir, 'nonpublic.json'), 'sensitive');
  await writeFile(join(f.root, '.hidden.json'), 'hidden');
  await symlink(join(f.dir, 'nonpublic.json'), join(f.root, 'indirect.json'));
  await symlink(f.db, join(f.root, 'database.txt'));
  for (const path of [
    '/nonpublic.json',
    '/..%2Fnonpublic.json',
    '/%2e%2e%2fnonpublic.json',
    '/.hidden.json',
    '/indirect.json',
    '/database.txt',
    '/server.mjs',
    '/private/test.sqlite',
    '/unknown',
  ]) {
    assert.equal((await f.get(path)).status, 404, path);
  }
  assert.equal((await f.get('/%EF%FC.png')).status, 400);
  assert.equal((await f.get('/index.html', { method: 'POST' })).status, 405);
  await assert.rejects(f.startMarketing({ port: 0, db: join(f.root, 'oops.sqlite') }), /outside public/);
});

test('trailer streaming accepts bounded, open and suffix ranges and rejects invalid ranges', async (t) => {
  const f = await fixture(t);
  const bytes = Buffer.from('0123456789');
  await writeFile(join(f.root, 'trailer.mp4'), bytes);
  const head = await f.get('/trailer.mp4', { method: 'HEAD' });
  assert.equal(head.status, 200);
  assert.equal(head.headers.get('content-type'), 'video/mp4');
  assert.equal(head.headers.get('accept-ranges'), 'bytes');
  assert.equal(head.headers.get('content-length'), '10');
  assert.equal(await head.text(), '');
  assert.equal(await (await f.get('/trailer.mp4')).text(), '0123456789');
  for (const [range, expected, span] of [
    ['0-0', '0', '0-0'],
    ['2-5', '2345', '2-5'],
    ['6-', '6789', '6-9'],
    ['-3', '789', '7-9'],
    ['8-20', '89', '8-9'],
    ['-20', '0123456789', '0-9'],
  ]) {
    const r = await f.get('/trailer.mp4', { headers: { range: 'bytes=' + range } });
    assert.equal(r.status, 206, range);
    assert.equal(r.headers.get('content-length'), String(expected.length));
    assert.equal(r.headers.get('content-range'), 'bytes ' + span + '/10');
    assert.equal(await r.text(), expected);
  }
  for (const range of ['bytes=10-', 'bytes=5-2', 'bytes=-0', 'bytes=0-2,5-9', 'bytes=-', 'bytes=bad']) {
    const r = await f.get('/trailer.mp4', { headers: { range } });
    assert.equal(r.status, 416, range);
    assert.equal(r.headers.get('content-range'), 'bytes */10');
  }
});
