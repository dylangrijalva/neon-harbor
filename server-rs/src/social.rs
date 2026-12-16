// All routing decisions use server positions, with recipient-specific speech bubbles.
use crate::{
    Hub,
    protocol::{allowed, clean},
    world::{Id, World},
};
use serde_json::{Value, json};
use std::collections::{HashMap, HashSet, VecDeque};

#[derive(Default)]
pub struct Social {
    prefs: HashMap<Id, String>,
    recent: VecDeque<u64>,
    pub(crate) contact_actions: VecDeque<u64>,
    heard_by: HashSet<Id>,
    last_offer: Option<u64>,
    enabled: bool,
    voice: VecDeque<u64>,
}
impl Social {
    pub fn new(prefs: HashMap<Id, String>) -> Self {
        Self {
            prefs,
            ..Default::default()
        }
    }
    pub(crate) fn allow_chat(&mut self, now: u64) -> bool {
        self.recent.retain(|t| now - *t < 150);
        if self.recent.len() >= 4 {
            return false;
        }
        self.recent.push_back(now);
        true
    }
    fn muted(&self, id: Id) -> bool {
        self.prefs.contains_key(&id)
    }
    fn blocked(&self, id: Id) -> bool {
        self.prefs.get(&id).is_some_and(|m| m == "block")
    }
}
fn near(w: &World, a: Id, b: Id, r: f64) -> bool {
    let (x, y) = (&w.players[&a].data, &w.players[&b].data);
    x["d"] == y["d"]
        && x["inside"] == y["inside"]
        && (x["x"].as_f64().unwrap_or_default() - y["x"].as_f64().unwrap_or_default())
            .hypot(x["y"].as_f64().unwrap_or_default() - y["y"].as_f64().unwrap_or_default())
            <= r
}
impl Hub {
    pub(crate) fn hears(&self, receiver: Id, speaker: Id) -> bool {
        !self.peers[&receiver].social.muted(speaker)
            && !self.peers[&speaker].social.blocked(receiver)
    }
    pub fn filter(&self, id: Id, s: &mut Value) {
        if let Some(ps) = s["players"].as_array_mut() {
            for actor in ps {
                let Some(peer) = actor["id"].as_i64() else {
                    continue;
                };
                if peer == id {
                    continue;
                }
                if let Some(other) = self.peers.get(&peer) {
                    if !other.social.heard_by.contains(&id) || !self.hears(id, peer) {
                        actor["chat"] = json!("");
                    }
                    if self.peers[&id].social.blocked(peer) || other.social.blocked(id) {
                        actor["emote"] = json!("");
                        actor.as_object_mut().unwrap().remove("shuffleEnd");
                    }
                }
            }
        }
        if let Some(entries) = s["online"].as_array_mut() {
            for v in entries {
                if let Some(i) = v["id"].as_i64() {
                    if let Some(mode) = self.peers[&id].social.prefs.get(&i) {
                        v["social"] = json!(mode);
                    }
                }
            }
        }
    }
    pub fn social(&mut self, id: Id, code: &str, m: &Value) -> bool {
        match m["t"].as_str() {
            Some("listen") => {
                self.peers.get_mut(&id).unwrap().social.enabled =
                    m["enabled"] == true || m["enabled"] == 1;
            }
            Some("voice") => {
                use base64::Engine;
                let sender = &mut self.peers.get_mut(&id).unwrap().social;
                if !sender.enabled {
                    return true;
                }
                sender.voice.retain(|t| self.tick - *t < 30);
                if sender.voice.len() >= 60 {
                    return true;
                }
                let Some(data) = m["data"].as_str() else {
                    return true;
                };
                if data.len() != 856
                    || !base64::engine::general_purpose::STANDARD
                        .decode(data)
                        .is_ok_and(|b| b.len() == 640)
                {
                    return true;
                }
                sender.voice.push_back(self.tick);
                let w = &self.rooms[code];
                let a = &w.players[&id].data;
                for (&other, p) in &w.players {
                    if id == other
                        || !self.peers[&other].social.enabled
                        || !near(w, id, other, 240.)
                        || !self.hears(other, id)
                    {
                        continue;
                    }
                    let distance = (a["x"].as_f64().unwrap_or(0.)
                        - p.data["x"].as_f64().unwrap_or(0.))
                    .hypot(a["y"].as_f64().unwrap_or(0.) - p.data["y"].as_f64().unwrap_or(0.));
                    let gain = ((240. - distance) / 192.).clamp(0., 1.);
                    if gain > 0. {
                        self.peers[&other]
                            .send(&json!({"t":"voice","id":id,"gain":gain,"data":data}));
                    }
                }
            }
            Some("social") => {
                let Some(peer) = m["id"].as_i64() else {
                    return true;
                };
                let Some(mode @ ("mute" | "block" | "clear")) = m["mode"].as_str() else {
                    return true;
                };
                if peer == id
                    || (!self.rooms[code].players.contains_key(&peer)
                        && !self.store.linked(id, peer).unwrap_or(false))
                {
                    return true;
                }
                if self.store.set(id, peer, mode).is_err() {
                    self.notice(id, "Could not save this setting.");
                    return true;
                }
                let prefs = &mut self.peers.get_mut(&id).unwrap().social.prefs;
                if mode == "clear" {
                    prefs.remove(&peer);
                } else {
                    prefs.insert(peer, mode.to_string());
                }
                self.send_contacts(id);
                self.notice(
                    id,
                    match mode {
                        "mute" => "Chat muted.",
                        "block" => "Chat, gestures and high-fives blocked.",
                        _ => "Social settings restored.",
                    },
                );
            }
            Some("chat") => {
                let now = self.tick;
                if !self.peers.get_mut(&id).unwrap().social.allow_chat(now) {
                    self.notice(id, "Give others a turn.");
                    return true;
                }
                let text = clean(&m["text"], 100);
                if !allowed(&text) {
                    self.notice(id, "Message filtered.");
                    return true;
                }
                let channel = match m.get("channel").and_then(Value::as_str) {
                    Some("nearby") => "nearby",
                    Some("session") | None => "session",
                    _ => {
                        self.notice(id, "Choose nearby or session chat.");
                        return true;
                    }
                };
                let w = &self.rooms[code];
                let recipients: HashSet<_> = w
                    .players
                    .keys()
                    .copied()
                    .filter(|&peer| {
                        self.hears(peer, id) && (channel == "session" || near(w, id, peer, 240.))
                    })
                    .collect();
                let at = std::time::SystemTime::now()
                    .duration_since(std::time::UNIX_EPOCH)
                    .unwrap_or_default()
                    .as_secs();
                let msg = json!({"t":"chat","channel":channel,"id":id,"name":w.players[&id].data["name"],"text":text,"at":at});
                for r in &recipients {
                    self.peers[r].send(&msg);
                }
                self.peers.get_mut(&id).unwrap().social.heard_by = recipients;
                let p = self
                    .rooms
                    .get_mut(code)
                    .unwrap()
                    .players
                    .get_mut(&id)
                    .unwrap();
                p.chat = text;
                p.chat_end = now + 180;
            }
            Some("emote") if m["emote"] == "highfive" => {
                let w = &self.rooms[code];
                let candidates: Vec<_> = w
                    .players
                    .keys()
                    .copied()
                    .filter(|&p| {
                        p != id && near(w, id, p, 66.) && self.hears(p, id) && self.hears(id, p)
                    })
                    .collect();
                if let Some(&partner) = candidates
                    .iter()
                    .find(|p| w.players[p].emote == "offer" && w.players[p].emote_end > self.tick)
                {
                    let left =
                        w.players[&partner].data["x"].as_f64() <= w.players[&id].data["x"].as_f64();
                    for (person, facing) in [(partner, left), (id, !left)] {
                        let p = self
                            .rooms
                            .get_mut(code)
                            .unwrap()
                            .players
                            .get_mut(&person)
                            .unwrap();
                        p.emote = "five".into();
                        p.emote_end = self.tick + 48;
                        p.data["dir"] = json!(if facing { 0 } else { 180 });
                        self.notice(person, "High five!");
                    }
                } else if candidates.is_empty() {
                    self.notice(id, "Stand beside a friend to high-five.");
                } else {
                    let social = &mut self.peers.get_mut(&id).unwrap().social;
                    if social.last_offer.is_some_and(|t| self.tick - t < 90) {
                        return true;
                    }
                    social.last_offer = Some(self.tick);
                    let p = self
                        .rooms
                        .get_mut(code)
                        .unwrap()
                        .players
                        .get_mut(&id)
                        .unwrap();
                    p.emote = "offer".into();
                    p.emote_end = self.tick + 150;
                    let invite = format!(
                        "{} offers a high-five! Press H to accept.",
                        p.data["name"].as_str().unwrap_or("A friend")
                    );
                    for peer in candidates {
                        self.notice(peer, &invite);
                    }
                    self.notice(id, "Hand up for five seconds. Stay still!");
                }
            }
            _ => return false,
        }
        true
    }
}
