// The original desktop SQLite tables remain readable without converting saves.
use crate::world::{Id, World};
use rand::Rng;
use rusqlite::{Connection, OptionalExtension, Result, params};
use serde_json::Value;
use sha2::{Digest, Sha256};
use std::collections::HashMap;
use std::path::Path;

pub struct Store(pub(crate) Connection);
const DISCORD_SESSION_SECONDS: i64 = 12 * 60 * 60;

pub fn random_key() -> String {
    rand::random::<[u8; 32]>()
        .iter()
        .map(|b| format!("{b:02x}"))
        .collect()
}

fn digest(s: &str) -> String {
    format!("{:x}", Sha256::digest(s.as_bytes()))
}

impl Store {
    pub fn open(path: &str) -> Result<Self> {
        if let Some(dir) = Path::new(path)
            .parent()
            .filter(|p| !p.as_os_str().is_empty())
        {
            std::fs::create_dir_all(dir)
                .map_err(|e| rusqlite::Error::ToSqlConversionFailure(Box::new(e)))?;
        }
        let db = Connection::open(path)?;
        db.execute_batch("
          PRAGMA busy_timeout=3000;
          PRAGMA journal_mode=WAL;
          PRAGMA foreign_keys=ON;
          CREATE TABLE IF NOT EXISTS rooms(code TEXT PRIMARY KEY, created INTEGER DEFAULT (unixepoch())) STRICT;
          CREATE TABLE IF NOT EXISTS relays(room TEXT NOT NULL REFERENCES rooms(code), district INTEGER NOT NULL CHECK(district BETWEEN 0 AND 7), PRIMARY KEY(room,district)) STRICT;
          CREATE TABLE IF NOT EXISTS profiles(id INTEGER PRIMARY KEY,key_hash TEXT UNIQUE NOT NULL,save TEXT NOT NULL,updated INTEGER DEFAULT (unixepoch())) STRICT;
          CREATE TABLE IF NOT EXISTS discord_profiles(
              identity_hash TEXT PRIMARY KEY,
              profile INTEGER UNIQUE NOT NULL REFERENCES profiles(id),
              expires INTEGER NOT NULL
          ) STRICT;
          INSERT OR IGNORE INTO rooms(code) VALUES('public');
          CREATE TABLE IF NOT EXISTS contacts (
              lo INTEGER NOT NULL REFERENCES profiles(id),
              hi INTEGER NOT NULL REFERENCES profiles(id),
              initiator INTEGER NOT NULL,
              accepted INTEGER NOT NULL DEFAULT 0 CHECK(accepted IN (0,1)),
              CHECK(lo<hi AND initiator IN (lo,hi)),
              PRIMARY KEY(lo,hi)
          ) STRICT;
          CREATE INDEX IF NOT EXISTS contacts_hi ON contacts(hi);
          CREATE TABLE IF NOT EXISTS social(owner INTEGER REFERENCES profiles(id),peer INTEGER REFERENCES profiles(id),mode TEXT NOT NULL,PRIMARY KEY(owner,peer)) STRICT;
        ")?;
        Ok(Self(db))
    }
    pub fn room(&self, requested: &str) -> Result<Option<String>> {
        if requested != "create" {
            return self
                .0
                .query_row("SELECT code FROM rooms WHERE code=?", [requested], |r| {
                    r.get(0)
                })
                .optional();
        }
        let alphabet = b"ABCDEFGHJKMNPQRSTUVWXYZ23456789";
        let mut rng = rand::rng();
        loop {
            let code: String = (0..6)
                .map(|_| alphabet[rng.random_range(0..alphabet.len())] as char)
                .collect();
            if self
                .0
                .execute("INSERT OR IGNORE INTO rooms(code) VALUES(?)", [&code])?
                == 1
            {
                return Ok(Some(code));
            }
        }
    }
    pub fn lights(&self, room: &str) -> Result<[bool; 8]> {
        let mut lit = [false; 8];
        let mut s = self
            .0
            .prepare_cached("SELECT district FROM relays WHERE room=?")?;
        for d in s.query_map([room], |r| r.get::<_, usize>(0))? {
            lit[d?] = true;
        }
        Ok(lit)
    }
    pub fn lookup(&self, token: &str, discord: bool) -> Result<Option<(Id, Value)>> {
        if token.len() != 64 || !token.bytes().all(|c| c.is_ascii_hexdigit()) {
            return Ok(None);
        }
        let row = self
            .0
            .query_row(
                "SELECT p.id, p.save FROM profiles p
                 LEFT JOIN discord_profiles d ON d.profile = p.id
                 WHERE p.key_hash = ? AND (d.profile IS NOT NULL) = ?
                   AND (d.expires IS NULL OR d.expires > unixepoch())",
                params![digest(token), discord],
                |r| Ok((r.get(0)?, r.get::<_, String>(1)?)),
            )
            .optional()?;
        row.map(|(id, s)| {
            serde_json::from_str(&s).map(|v| (id, v)).map_err(|e| {
                rusqlite::Error::FromSqlConversionFailure(
                    1,
                    rusqlite::types::Type::Text,
                    Box::new(e),
                )
            })
        })
        .transpose()
    }
    pub fn create(&self) -> Result<(Id, String)> {
        let token = random_key();
        self.0.execute(
            "INSERT INTO profiles(key_hash,save) VALUES(?,'null')",
            [digest(&token)],
        )?;
        Ok((self.0.last_insert_rowid(), token))
    }

    // Only a verified Discord user can reach this method. Never link an
    // existing guest token or trust a client-selected player ID.
    pub fn discord_session(&mut self, discord_id: &str) -> Result<(Id, String, Value)> {
        let identity = digest(&format!("discord:{discord_id}"));
        let token = random_key();
        let tx = self.0.transaction()?;
        let existing = tx
            .query_row(
                "SELECT profile FROM discord_profiles WHERE identity_hash = ?",
                [&identity],
                |row| row.get::<_, Id>(0),
            )
            .optional()?;
        let id = if let Some(id) = existing {
            tx.execute(
                "UPDATE profiles SET key_hash = ? WHERE id = ?",
                params![digest(&token), id],
            )?;
            id
        } else {
            tx.execute(
                "INSERT INTO profiles(key_hash, save) VALUES(?, 'null')",
                [digest(&token)],
            )?;
            tx.last_insert_rowid()
        };
        tx.execute(
            "INSERT INTO discord_profiles VALUES(?, ?, unixepoch() + ?)
             ON CONFLICT(identity_hash) DO UPDATE SET expires = excluded.expires",
            params![identity, id, DISCORD_SESSION_SECONDS],
        )?;
        tx.commit()?;
        let (_, save) = self
            .lookup(&token, true)?
            .ok_or(rusqlite::Error::QueryReturnedNoRows)?;
        Ok((id, token, save))
    }

    pub fn revoke_discord(&self, token: &str) -> Result<Option<Id>> {
        // A stale client can never revoke a newer session or a guest profile.
        self.0
            .query_row(
                "UPDATE discord_profiles SET expires = 0
             WHERE profile = (SELECT id FROM profiles WHERE key_hash = ?) AND expires > 0
             RETURNING profile",
                [digest(token)],
                |row| row.get(0),
            )
            .optional()
    }

    pub fn preferences(&self, owner: Id) -> Result<HashMap<Id, String>> {
        let mut q = self
            .0
            .prepare_cached("SELECT peer,mode FROM social WHERE owner=?")?;
        q.query_map([owner], |r| Ok((r.get(0)?, r.get(1)?)))?
            .collect()
    }
    pub fn set(&self, owner: Id, peer: Id, mode: &str) -> Result<()> {
        if mode == "clear" {
            self.0.execute(
                "DELETE FROM social WHERE owner=? AND peer=?",
                params![owner, peer],
            )?;
        } else {
            self.0.execute(
                "INSERT OR REPLACE INTO social VALUES(?,?,?)",
                params![owner, peer, mode],
            )?;
        }
        Ok(())
    }
    pub fn checkpoint(&mut self, code: &str, world: &mut World, force: bool) -> Result<()> {
        let tx = self.0.transaction()?;
        for (i, lit) in world.lights.iter().enumerate() {
            if *lit {
                tx.execute(
                    "INSERT OR IGNORE INTO relays(room,district) VALUES(?,?)",
                    params![code, i],
                )?;
            }
        }
        for (id, p) in &world.players {
            if force || p.dirty {
                tx.execute(
                    "UPDATE profiles SET save=?,updated=unixepoch() WHERE id=?",
                    params![p.data.to_string(), id],
                )?;
            }
        }
        tx.commit()?;
        for p in world.players.values_mut() {
            p.dirty = false;
        }
        Ok(())
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn token_hash_and_prefs() {
        let db = Store::open(":memory:").unwrap();
        let (a, t) = db.create().unwrap();
        let (b, _) = db.create().unwrap();
        assert_eq!(db.lookup(&t, false).unwrap().unwrap().0, a);
        assert!(db.lookup(&digest(&t), false).unwrap().is_none());
        db.set(a, b, "block").unwrap();
        assert_eq!(db.preferences(a).unwrap()[&b], "block");
        db.set(a, b, "clear").unwrap();
        assert!(db.preferences(a).unwrap().is_empty());
    }

    #[test]
    fn discord_rotates_and_expires_without_touching_guests() {
        let mut db = Store::open(":memory:").unwrap();
        let (guest, guest_token) = db.create().unwrap();
        let (id, token, _) = db.discord_session("123456789").unwrap();
        assert_ne!(id, guest);
        assert!(db.lookup(&guest_token, true).unwrap().is_none());
        assert!(db.lookup(&token, false).unwrap().is_none());
        db.0.execute(
            "UPDATE profiles SET save=? WHERE id=?",
            params![r#"{"name":"Pip"}"#, id],
        )
        .unwrap();
        let (again, rotated, save) = db.discord_session("123456789").unwrap();
        assert_eq!(again, id);
        assert_ne!(token, rotated);
        assert_eq!(save["name"], "Pip");
        assert!(db.lookup(&token, true).unwrap().is_none());
        assert_ne!(db.discord_session("777").unwrap().0, id);
        db.0.execute("UPDATE discord_profiles SET expires=0", [])
            .unwrap();
        assert!(db.lookup(&rotated, true).unwrap().is_none());
        assert_eq!(db.lookup(&guest_token, false).unwrap().unwrap().0, guest);
    }
}
