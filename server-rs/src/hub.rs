use crate::{
    protocol::{VERSION, allowed, clean},
    social::Social,
    storage::Store,
    world::{Id, World},
};
use axum::extract::ws::{CloseFrame, Message};
use serde_json::{Value, json};
use std::collections::HashMap;
use tokio::sync::mpsc::Sender;
pub struct Peer {
    pub code: String,
    pub channel: Sender<Message>,
    pub social: Social,
}
impl Peer {
    pub fn send(&self, m: &Value) {
        let _ = self.channel.try_send(Message::Text(m.to_string().into()));
    }
    pub fn close(&self, code: u16, reason: &'static str) {
        let _ = self.channel.try_send(Message::Close(Some(CloseFrame {
            code,
            reason: reason.into(),
        })));
    }
}
pub struct Hub {
    pub peers: HashMap<Id, Peer>,
    pub rooms: HashMap<String, World>,
    pub store: Store,
    pub tick: u64,
    pub rate: u64,
}
impl Hub {
    pub fn notice(&self, id: Id, s: &str) {
        if let Some(p) = self.peers.get(&id) {
            p.send(&json!({"t":"notice","text":s}));
        }
    }
    pub fn checkpoint(&mut self, code: &str, force: bool) {
        if let Err(err) = self
            .store
            .checkpoint(code, self.rooms.get_mut(code).unwrap(), force)
        {
            eprintln!("Could not checkpoint {code}: {err}");
        }
    }
    pub fn remove(&mut self, id: Id) -> Option<Value> {
        let p = self.peers.remove(&id)?;
        self.checkpoint(&p.code, true);
        let w = self.rooms.get_mut(&p.code)?;
        let saved = w.remove(id);
        if w.players.is_empty() {
            self.rooms.remove(&p.code);
        }
        saved
    }
    pub fn owns(&self, id: Id, channel: &Sender<Message>) -> bool {
        self.peers
            .get(&id)
            .is_some_and(|p| p.channel.same_channel(channel))
    }
    fn replace_session(&mut self, id: Id) -> Option<Value> {
        let peer = self.peers.get(&id)?;
        peer.send(&json!({"t":"replaced"}));
        peer.close(4001, "Session moved");
        self.remove(id)
    }

    pub fn discord_profile(&mut self, discord_id: &str) -> rusqlite::Result<Value> {
        let (id, token, saved) = self.store.discord_session(discord_id)?;
        let latest = self.replace_session(id).unwrap_or(saved);
        Ok(json!({
            "t": "discord_signed_in", "token": token,
            "name": latest["name"], "look": latest["look"]
        }))
    }

    pub fn sign_out_discord(&mut self, token: &str) -> rusqlite::Result<()> {
        if let Some(id) = self.store.revoke_discord(token)? {
            self.replace_session(id);
        }
        Ok(())
    }

    pub fn login(
        &mut self,
        m: &Value,
        channel: Sender<Message>,
        discord_enabled: bool,
    ) -> rusqlite::Result<Option<Id>> {
        let fail = |text: &str| {
            let _ = channel.try_send(Message::Text(
                json!({"t":"error","text":text,"v":VERSION})
                    .to_string()
                    .into(),
            ));
            Ok(None)
        };
        let Some(req) = m["room"].as_str() else {
            return fail("A room code is required.");
        };
        let requested = match req {
            "public" | "create" => req.to_owned(),
            _ => req.trim().to_uppercase(),
        };
        let token = m["token"].as_str().unwrap_or_default();
        let discord = match m.get("provider") {
            None => false,
            Some(provider) if provider == "guest" => false,
            Some(provider) if provider == "discord" => true,
            _ => return fail("Unknown sign-in provider."),
        };
        let old = self.store.lookup(token, discord)?;
        if discord && (!discord_enabled || old.is_none()) {
            let error = json!({"t":"error","reason":"discord_expired","text":"Sign in with Discord again."});
            let _ = channel.try_send(Message::Text(error.to_string().into()));
            return Ok(None);
        }
        let mut name = clean(&m["name"], 18);
        if name.is_empty() {
            if let Some((_, s)) = &old {
                name = clean(&s["name"], 18);
            }
        }
        if !allowed(&name) {
            return fail("Choose a different name.");
        }
        let Some(code) = self.store.room(&requested)? else {
            return fail("Unknown room code.");
        };
        if self.rooms.get(&code).is_some_and(|w| {
            w.players.len() >= 16
                && !old
                    .as_ref()
                    .is_some_and(|(id, _)| w.players.contains_key(id))
        }) {
            return fail("Room full. Try a private room.");
        }
        let (id, token, saved) = if let Some((id, s)) = old {
            (id, token.to_string(), self.replace_session(id).unwrap_or(s))
        } else {
            let (id, token) = self.store.create()?;
            (id, token, Value::Null)
        };
        let prefs = self.store.preferences(id)?;
        if !self.rooms.contains_key(&code) {
            let mut w = World::new(self.store.lights(&code)?, self.tick);
            w.set_rate(self.rate);
            self.rooms.insert(code.clone(), w);
        }
        let look = if m["look"]
            .as_array()
            .is_some_and(|a| a.len() == 11 && a.iter().all(|n| n.as_u64().is_some_and(|i| i < 6)))
        {
            m["look"].clone()
        } else if saved["look"].is_array() {
            saved["look"].clone()
        } else {
            json!([2, 1, 0, 1, 2, 4, 1, 1, 0, 0, 1])
        };
        self.rooms
            .get_mut(&code)
            .unwrap()
            .join(id, saved, name, look);
        let peer = Peer {
            code: code.clone(),
            channel,
            social: Social::new(prefs),
        };
        self.checkpoint(&code, true);
        peer.send(&json!({"t":"welcome","v":VERSION,"id":id,"room":code,"token":token}));
        self.peers.insert(id, peer);
        self.send_contacts(id);
        Ok(Some(id))
    }
    pub fn message(&mut self, id: Id, m: &Value) {
        let code = self.peers[&id].code.clone();
        if m["t"] == "ping" {
            if m["at"].is_number() {
                self.peers[&id].send(&json!({"t":"pong","at":m["at"]}));
            }
            return;
        }
        if self.phone(id, &code, m) || self.social(id, &code, m) {
            return;
        }
        let w = self.rooms.get_mut(&code).unwrap();
        let before = w.lights;
        w.message(id, m);
        if before != w.lights {
            self.checkpoint(&code, true);
        }
    }
    pub fn step(&mut self) {
        self.tick += 1;
        for (code, w) in &mut self.rooms {
            w.step();
            for (id, msg) in w.drain() {
                if let Some(p) = self.peers.get(&id) {
                    p.send(&msg);
                }
            }
            if self.tick.is_multiple_of(60) {
                if let Err(err) = self.store.checkpoint(code, w, true) {
                    eprintln!("Save failure {err}");
                }
            }
        }
        if self.tick.is_multiple_of(2) {
            for (&id, p) in &self.peers {
                let mut msg = self.rooms[&p.code].snapshot(id);
                self.filter(id, &mut msg);
                p.send(&msg);
            }
        }
    }
}
