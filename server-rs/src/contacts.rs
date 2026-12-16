//! Harbor Chat. Contact consent survives reconnects. Private text travels only
//! between the two participants' live sockets and never enters World or SQLite.
use crate::{
    Hub,
    protocol::{allowed, clean},
    storage::Store,
    world::Id,
};
use axum::extract::ws::Message;
use rusqlite::{Result, params};
use serde_json::{Value, json};
use std::time::{SystemTime, UNIX_EPOCH};

impl Store {
    pub(crate) fn linked(&self, a: Id, b: Id) -> Result<bool> {
        self.0.query_row(
            "SELECT EXISTS(SELECT 1 FROM contacts WHERE lo=? AND hi=?)",
            [a.min(b), a.max(b)],
            |r| r.get(0),
        )
    }
    fn friends(&self, a: Id, b: Id) -> Result<bool> {
        self.0.query_row(
            "SELECT EXISTS(SELECT 1 FROM contacts WHERE lo=? AND hi=? AND accepted=1)",
            [a.min(b), a.max(b)],
            |r| r.get(0),
        )
    }
    fn book(&self, id: Id) -> Result<Vec<Value>> {
        // Project just the public identity. The address book must never reveal a
        // private room code, a character's location or the rest of their save.
        let mut q=self.0.prepare_cached("
            SELECT p.id, json_extract(p.save,'$.name'), json_extract(p.save,'$.look'),
                   CASE WHEN c.accepted=1 THEN 'friend'
                        WHEN c.initiator=?1 THEN 'outgoing' ELSE 'incoming' END AS status,
                   coalesce(s.mode,'clear')
            FROM contacts c
            JOIN profiles p ON p.id = CASE WHEN c.lo=?1 THEN c.hi ELSE c.lo END
            LEFT JOIN social s ON s.owner=?1 AND s.peer=p.id
            WHERE c.lo=?1 OR c.hi=?1
            ORDER BY (c.accepted=0 AND c.initiator!=?1) DESC, c.accepted DESC, lower(json_extract(p.save,'$.name')),p.id")?;
        q.query_map([id], |row| {
            let appearance: String = row.get(2)?;
            let look: Value = serde_json::from_str(&appearance).unwrap_or_default();
            Ok(
                json!({"id":row.get::<_,Id>(0)?,"name":row.get::<_,String>(1)?,"look":look,
                "status":row.get::<_,String>(3)?,"social":row.get::<_,String>(4)?}),
            )
        })?
        .collect()
    }

    // A pair has a single row, so a repeated request can never stand in for consent.
    fn contact_change(&self, a: Id, b: Id, op: &str) -> Result<bool> {
        let pair = [a.min(b), a.max(b)];
        let changed=match op {
            "remove"=>self.0.execute("DELETE FROM contacts WHERE lo=? AND hi=?",pair)?,
            "accept"=>self.0.execute(
                "UPDATE contacts SET accepted=1
                 WHERE lo=?1 AND hi=?2 AND initiator=?3 AND accepted=0
                 AND NOT EXISTS(SELECT 1 FROM social WHERE (owner=?1 AND peer=?2) OR (owner=?2 AND peer=?1))",
                params![pair[0],pair[1],b])?,
            "request"=>self.0.execute(
                "INSERT OR IGNORE INTO contacts(lo,hi,initiator)
                 SELECT ?1,?2,?3 WHERE (SELECT count(*) FROM contacts WHERE lo=?1 OR hi=?1)<64
                    AND (SELECT count(*) FROM contacts WHERE lo=?2 OR hi=?2)<64
                    AND (SELECT count(*) FROM contacts WHERE initiator=?3 AND accepted=0)<12",
                params![pair[0],pair[1],a])?,
            _=>0,
        };
        Ok(changed == 1)
    }
}

impl Hub {
    pub(crate) fn send_contacts(&self, id: Id) {
        if let Some(peer) = self.peers.get(&id) {
            match self.store.book(id) {
                Ok(entries) => peer.send(&json!({"t":"contacts","entries":entries})),
                Err(_) => self.notice(id, "Could not load contacts."),
            }
        }
    }

    fn contact_change(&mut self, id: Id, code: &str, msg: &Value) {
        let recent = &mut self.peers.get_mut(&id).unwrap().social.contact_actions;
        recent.retain(|t| self.tick - *t < 300);
        if recent.len() >= 10 {
            return self.notice(id, "Too many contact requests. Try later.");
        }
        recent.push_back(self.tick);
        let Some(peer) = msg["id"].as_i64().filter(|n| *n > 0 && *n != id) else {
            return;
        };
        let Some(op @ ("request" | "accept" | "remove")) = msg["op"].as_str() else {
            return;
        };
        if op == "request"
            && (!self.rooms[code].players.contains_key(&peer)
                || !self.hears(id, peer)
                || !self.hears(peer, id))
        {
            return self.notice(id, "Contact unavailable.");
        }
        // Only the invited player may accept. Either participant can decline,
        // withdraw or remove, including after the other player has gone offline.
        match self.store.contact_change(id, peer, op) {
            Ok(true) => {
                self.send_contacts(id);
                self.send_contacts(peer);
                self.notice(
                    id,
                    match op {
                        "request" => "Contact request sent.",
                        "accept" => "Contact added.",
                        _ => "Contact removed.",
                    },
                );
            }
            Ok(false) => self.notice(id, "Contact unavailable or already listed."),
            Err(_) => self.notice(id, "Could not update contacts."),
        }
    }

    fn private_message(&mut self, id: Id, code: &str, msg: &Value) {
        if !self
            .peers
            .get_mut(&id)
            .unwrap()
            .social
            .allow_chat(self.tick)
        {
            return self.notice(id, "Give others a turn.");
        }
        let Some(to) = msg["id"].as_i64() else { return };
        if to == id
            || !self.rooms[code].players.contains_key(&to)
            || !self.hears(id, to)
            || !self.hears(to, id)
            || !self.store.friends(id, to).unwrap_or(false)
        {
            return self.notice(id, "Private message unavailable.");
        }
        let text = clean(&msg["text"], 100);
        if !allowed(&text) {
            return self.notice(id, "Message filtered.");
        }
        let at = SystemTime::now()
            .duration_since(UNIX_EPOCH)
            .unwrap_or_default()
            .as_secs();
        let private = Message::Text(
            json!({"t":"dm","id":id,"recipient":to,"text":text,"at":at})
                .to_string()
                .into(),
        );
        if self.peers[&to].channel.try_send(private.clone()).is_err() {
            return self.notice(id, "Contact unavailable. Try again.");
        }
        // This echo acknowledges enqueueing for the peer. It is not a read receipt.
        let _ = self.peers[&id].channel.try_send(private);
    }

    pub(crate) fn phone(&mut self, id: Id, code: &str, msg: &Value) -> bool {
        match msg["t"].as_str() {
            Some("contact") => self.contact_change(id, code, msg),
            Some("dm") => self.private_message(id, code, msg),
            _ => return false,
        }
        true
    }
}
