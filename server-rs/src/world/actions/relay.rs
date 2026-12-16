use super::*;
impl World {
    pub(super) fn relay_hint(&self, id: Id) -> String {
        let c = &self.players[&id];
        let d = c.pos().d;
        if self.lights[d] {
            return if self.lights.iter().all(|&v| v) && !c.has("items", "Core prism") {
                "Claim prism"
            } else {
                "Check grid"
            }
            .into();
        }
        match self.pulse_at(d) {
            None => "Pulse relay".into(),
            Some((who, _)) if who != id => "Assist!".into(),
            Some((_, t)) if self.tick < t + 3 * HZ => {
                format!("Wait {}s", (t + 3 * HZ - self.tick).div_ceil(HZ))
            }
            _ => "Pulse again!".into(),
        }
    }
    pub(super) fn check_grid(&mut self, id: Id) {
        if let Some(next) = self.lights.iter().position(|&v| !v) {
            return self.notice(id, format!("Next dark relay: {}", district(next)));
        }
        let c = self.person(id);
        if c.has("items", "Core prism") {
            return self.notice(id, "All eight lights shine together.");
        }
        if c.data["items"].as_array().unwrap().len() >= BAG_CAPACITY {
            return self.notice(id, "Make bag space for your prism.");
        }
        c.data["items"]
            .as_array_mut()
            .unwrap()
            .push(json!("Core prism"));
        let payout = c.earn(Reward::CORE);
        self.notice(id, format!("All eight lit! Core prism and +{payout}."));
    }
    pub(super) fn pulse(&mut self, id: Id) {
        let p = self.players[&id].pos();
        let d = p.d;
        if self.lights[d] {
            return self.check_grid(id);
        }
        self.gesture(id, "interact");
        let Some((who, first)) = self.pulse_at(d) else {
            self.pending[d] = Some((id, self.tick));
            let text = format!(
                "{} needs a pulse! Press F.",
                self.players[&id].data["name"].as_str().unwrap()
            );
            for peer in self.nearby(id, f64::INFINITY) {
                self.notice(peer, &text);
            }
            return self.notice(id, "Ask a friend, or pulse again in 3s.");
        };
        let duet = id != who && self.players.get(&who).is_some_and(|c| p.same(c.pos()));
        if !duet && self.tick < first + 3 * HZ {
            return self.notice(id, "Wait for the relay to charge.");
        }
        self.lights[d] = true;
        self.pending[d] = None;
        for peer in self.players.keys().copied().collect::<Vec<_>>() {
            let mut text = format!("{} lit!", district(d));
            if peer == id || (duet && peer == who) {
                self.gesture(peer, "wave");
                let c = self.person(peer);
                let visited = c.data["visited"].as_array_mut().unwrap();
                if !visited.contains(&json!(d)) {
                    visited.push(json!(d));
                    let payout = c.earn(if duet {
                        Reward::RELAY_DUET
                    } else {
                        Reward::RELAY
                    });
                    text.push_str(&format!(" +{payout}"));
                    if duet {
                        text.push_str(" duet");
                    }
                }
            }
            self.notice(peer, text);
        }
    }
}
