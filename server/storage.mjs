import { DatabaseSync } from 'node:sqlite';
import { createHash, randomBytes, randomInt } from 'node:crypto';
import { dirname } from 'node:path';
import { mkdirSync } from 'node:fs';

const alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
const code = () => Array.from({ length: 6 }, () => alphabet[randomInt(alphabet.length)]).join('');
const digest = (token) => createHash('sha256').update(token).digest('hex');

export function openStore(filename) {
  if (filename !== ':memory:') mkdirSync(dirname(filename), { recursive: true });
  const db = new DatabaseSync(filename);
  db.exec(`
    PRAGMA journal_mode=WAL;
    PRAGMA busy_timeout=3000;
    CREATE TABLE IF NOT EXISTS rooms (
      code TEXT PRIMARY KEY, created INTEGER DEFAULT (unixepoch())
    ) STRICT;
    CREATE TABLE IF NOT EXISTS relays (
      room TEXT NOT NULL REFERENCES rooms(code),
      district INTEGER NOT NULL CHECK(district BETWEEN 0 AND 7),
      PRIMARY KEY (room, district)
    ) STRICT;
    CREATE TABLE IF NOT EXISTS profiles (
      id INTEGER PRIMARY KEY,
      key_hash TEXT UNIQUE NOT NULL,
      save TEXT NOT NULL,
      updated INTEGER DEFAULT (unixepoch())
    ) STRICT;
    INSERT OR IGNORE INTO rooms (code) VALUES ('public');
  `);
  const roomExists = db.prepare('SELECT 1 FROM rooms WHERE code=?');
  const addRoom = db.prepare('INSERT OR IGNORE INTO rooms (code) VALUES (?)');
  const restored = db.prepare('SELECT district FROM relays WHERE room=?');
  const restore = db.prepare('INSERT OR IGNORE INTO relays (room,district) VALUES (?,?)');
  const create = db.prepare('INSERT INTO profiles(key_hash,save) VALUES (?,?)');
  const lookup = db.prepare('SELECT id,save FROM profiles WHERE key_hash=?');
  const update = db.prepare('UPDATE profiles SET save=?, updated=unixepoch() WHERE id=?');
  return {
    restored(room) {
      return restored.all(room).map((row) => row.district);
    },
    restore(room, district) {
      restore.run(room, district);
    },
    room(request) {
      if (request !== 'create') return roomExists.get(request) ? request : undefined;
      for (;;) {
        const next = code();
        if (addRoom.run(next).changes) return next;
      }
    },
    find(token) {
      if (typeof token !== 'string' || !/^[a-f0-9]{64}$/.test(token)) return;
      const row = lookup.get(digest(token));
      if (row) return { id: row.id, token, data: JSON.parse(row.save) };
    },
    create(data) {
      const token = randomBytes(32).toString('hex');
      const result = create.run(digest(token), JSON.stringify(data));
      return { id: result.lastInsertRowid, token, data };
    },
    save({ id, data }) {
      update.run(JSON.stringify(data), id);
    },
    close() {
      db.close();
    },
  };
}
