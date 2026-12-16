//! The same interaction resolver drives prompts and input validation. Clients
//! request E/F actions, never a destination, payout or arbitrary item grant.
use super::*;
mod relay;
mod services;
use economy::{BAG_CAPACITY, Reward};
use services::*;

pub(super) const TREASURES: [&str; 8] = [
    "Silk knot",
    "Brass cog",
    "Prism",
    "Sea glass",
    "Quartz",
    "Fern seed",
    "Rail pin",
    "Sky shell",
];
const PLAQUES: [(i64, &str, &str); 8] = [
    (55, "Kite line", "The lanterns map old cable routes."),
    (1010, "Cog seal", "Gear Nine once turned the whole city."),
    (
        410,
        "Roof stamp",
        "The first rooftop belonged to the birds.",
    ),
    (1370, "Tide mark", "High tide used to reach this curb."),
    (650, "River gauge", "This river cooled the first generator."),
    (810, "Seed bank", "These roots have crossed the bay."),
    (
        320,
        "Ticket zero",
        "The earliest trains carried only light.",
    ),
    (1120, "Cloud dial", "A hundred kites once held this tower."),
];
pub(super) struct Dialogue {
    speaker: Id,
    at: Pos,
    until: u64,
    choices: Vec<String>,
}

enum Intent {
    Enter(usize),
    Ferry,
    ReturnFerry,
    Challenge(usize),
    Alley(i64),
    Exit,
    Stairs,
    Counter,
    Service,
    Talk(Id),
    Plaque,
    Bench(i64),
    Pickup(usize),
    Delivery(Id),
    Relay,
    Discover,
    Wave,
    Nothing,
}
use Intent::*;

fn nearest(p: Pos, npcs: &[Value], radius: f64) -> Option<&Value> {
    let dist = |n: &Value| {
        let b = Pos::of(n);
        p.dist(b.x, b.y)
    };
    npcs.iter()
        .filter(|n| dist(n) <= radius)
        .min_by(|a, b| dist(a).total_cmp(&dist(b)))
}
fn inside_counter(p: Pos) -> bool {
    p.dist(240., 148.) <= 90.
}
pub(super) fn arcade(c: &Player, now: u64) -> Value {
    let (start, target) = c.game.unwrap_or((now, 0.5));
    let active = c.game.is_some();
    json!({"active":active,"marker":1.-(((now-start)%72) as f64/36.-1.).abs(),"target":target,
        "seconds":if active{(start+8*HZ-now).div_ceil(HZ)}else{0},"best":c.data["best"]})
}

impl World {
    fn intent(&self, id: Id, npcs: &[Value], action: bool) -> Intent {
        let c = &self.players[&id];
        let p = c.pos();
        if p.inside == spar::BAY {
            if action || c.spar.is_some() || c.trip.is_some() {
                return Nothing;
            }
            if p.dist(240., 237.) <= 22. {
                return ReturnFerry;
            }
            return spar::opponent_near(p).map_or(Nothing, Challenge);
        }
        if p.inside == 6 {
            if action || p.dist(240., 204.) <= 62. {
                return Relay;
            }
            return nearest(p, npcs, 45.).map_or(Nothing, |n| Talk(n["id"].as_i64().unwrap()));
        }
        if p.indoor() {
            let musician = npcs.iter().find(|n| n["job"] == "musician");
            if action {
                if p.dist(96., 168.) <= 35. {
                    return if let Some(n) = musician {
                        Talk(n["id"].as_i64().unwrap())
                    } else {
                        Discover
                    };
                }
                return Service;
            }
            if p.dist(392., 158.) <= 38.
                || (p.inside >= 7 && (p.x - 240.).abs() <= 45. && p.y >= 206.)
            {
                return Stairs;
            }
            if (p.x - 240.).abs() <= 45. && p.y >= 206. {
                return Exit;
            }
            if let Some(n) = musician
                && p.dist(100., 164.) <= 40.
            {
                return Talk(n["id"].as_i64().unwrap());
            }
            return if inside_counter(p) { Counter } else { Nothing };
        }
        if !action {
            if p.y <= 206.
                && let Some(i) = CENTERS.iter().position(|&x| (p.x - x as f64).abs() <= 35.)
            {
                return Enter(i);
            }
            if p.d == spar::HARBOR && p.dist(840., 272.) <= 32. && c.trip.is_none() {
                return Ferry;
            }
            if self.market() {
                if p.dist(240., 185.) <= 32. {
                    return Alley(1200);
                }
                if p.dist(1200., 185.) <= 32. {
                    return Alley(240);
                }
            }
        } else {
            if p.dist(PLAQUES[p.d].0 as f64, 282.) <= 30. {
                return Plaque;
            }
            if let Some(x) = [240, 720, 1200]
                .into_iter()
                .find(|&x| p.dist(x as f64, 269.) <= 35.)
            {
                return Bench(x);
            }
            if let Some(i) = (0..2).find(|&i| {
                p.dist(JUNCTIONS[i] as f64, 230.) <= 38. && self.cooldown[p.d][i] <= self.tick
            }) {
                return Pickup(i);
            }
        }
        // Delivery targets take priority over transient crowds in the same spot.
        let target = &self.players[&id].data["delivery"]["to"];
        let wanted = npcs
            .iter()
            .find(|n| n["id"] == *target && p.near(Pos::of(n), 40.));
        // F takes an errand even if the musician or a passerby is alongside
        // the dispatcher. E still speaks to Reed within earshot.
        if action {
            let resident = npcs
                .iter()
                .filter(|n| matches!(whole(&n["id"]), Some(-48..=-1)) && p.near(Pos::of(n), 40.))
                .min_by(|a, b| {
                    let distance = |n: &Value| {
                        let q = Pos::of(n);
                        p.dist(q.x, q.y)
                    };
                    distance(a).total_cmp(&distance(b))
                });
            if let Some(n) = wanted.or(resident) {
                return Delivery(n["id"].as_i64().unwrap());
            }
        }
        let musician = npcs
            .iter()
            .find(|n| n["job"] == "musician" && p.near(Pos::of(n), 40.));
        if let Some(n) = wanted.or(musician).or_else(|| nearest(p, npcs, 40.)) {
            return Talk(n["id"].as_i64().unwrap());
        }
        if action { Wave } else { Nothing }
    }
    pub(super) fn prompts(&self, id: Id, npcs: &[Value]) -> (String, String) {
        let c = &self.players[&id];
        let p = c.pos();
        let label = |intent: Intent| -> String {
            match intent {
                Enter(i) => format!("Enter {}", kind(p.d, i)),
                Ferry => "Bellwake Bay".into(),
                ReturnFerry => "Old Harbor".into(),
                Challenge(foe) => format!("Spar {}", spar::opponent_name(foe)),
                Alley(_) => "Market shortcut".into(),
                Exit => "Exit".into(),
                Stairs => if p.inside >= 7 {
                    "Downstairs"
                } else {
                    "Upstairs"
                }
                .into(),
                Counter => "Counter".into(),
                Service => {
                    if c.game.is_some() {
                        "Stop pulse".into()
                    } else {
                        options(p)[0].label(c)
                    }
                }
                Talk(s) => format!(
                    "Talk to {}",
                    npcs.iter().find(|n| n["id"] == s).unwrap()["name"]
                        .as_str()
                        .unwrap()
                ),
                Plaque => "Read plaque".into(),
                Bench(_) => "Sit".into(),
                Pickup(_) => format!("Pick up {}", TREASURES[p.d]),
                Delivery(_) => "Delivery".into(),
                Relay => self.relay_hint(id),
                Discover => "Inspect keepsake".into(),
                Wave => "Wave".into(),
                Nothing => String::new(),
            }
        };
        (
            label(self.intent(id, npcs, false)),
            label(self.intent(id, npcs, true)),
        )
    }
    pub(super) fn interact(&mut self, id: Id, action: bool) {
        let p = self.players[&id].pos();
        let npcs = self.locals(p);
        match self.intent(id, &npcs, action) {
            Ferry => self.person(id).relocate(spar::BAY, 240, 237),
            ReturnFerry => self.person(id).relocate(-1, 840, 261),
            Challenge(foe) => {
                let now = self.tick;
                self.person(id).meet_opponent(foe, now);
            }
            Enter(i) => {
                self.doors[p.d][i] = self.tick + 45;
                self.person(id).relocate(i as i64, 240, 202);
                if kind(p.d, i) == "hidden" {
                    self.discover(
                        id,
                        &format!("{} relay", district(p.d)),
                        "Secret relay!",
                        Reward::SECRET,
                    );
                }
            }
            Exit => {
                self.doors[p.d][p.door()] = self.tick + 45;
                self.person(id).relocate(-1, CENTERS[p.door()], 211);
            }
            Stairs => self.person(id).relocate(
                if p.inside >= 7 {
                    p.inside - 7
                } else {
                    p.inside + 7
                },
                368,
                190,
            ),
            Alley(x) => {
                self.person(id).relocate(-1, x, 221);
                self.notice(id, "Through the evening courtyard.");
            }
            Counter => {
                let n = &npcs[0];
                let text = if p.inside >= 7 {
                    site(p).1
                } else {
                    greeting(kind(p.d, p.door()))
                };
                let choices = options(p)
                    .into_iter()
                    .map(|option| option.label(&self.players[&id]))
                    .collect();
                self.dialog(id, n, text, choices);
            }
            Service => self.counter(id, options(p)[0]),
            Talk(s) => {
                let n = npcs.iter().find(|n| n["id"] == s).unwrap();
                if p.inside == 6 {
                    self.dialog(
                        id,
                        n,
                        LOCALS["terraces"][p.d][2].as_str().unwrap(),
                        labels(&["How to help?", "Check grid", "Pulse relay"]),
                    );
                } else if n["job"] == "musician" {
                    if p.indoor() {
                        self.discover(
                            id,
                            &format!("{} storm song", district(p.d)),
                            "Reed plays the lost station theme.",
                            Reward::SONG,
                        );
                    } else {
                        self.notice(id, "Reed moves inside the station in a downpour.");
                    }
                } else if (-48..=-1).contains(&s) {
                    let primary = if self.players[&id].data["delivery"].is_object() {
                        "My delivery"
                    } else {
                        "Take delivery"
                    };
                    let text = if s == -39 && primary == "Take delivery" {
                        "Take these tickets to Aki at the market, then Sola by the harbor."
                    } else {
                        resident(s)[2].as_str().unwrap()
                    };
                    self.dialog(id, n, text, labels(&[primary, "Any tips?", "Share a meal"]));
                } else if (-671..=-600).contains(&s) {
                    self.notice(id, profile(s)["line"].as_str().unwrap());
                } else {
                    self.notice(
                        id,
                        match n["job"].as_str().unwrap_or("") {
                            "vendor" => "The courtyard shortcuts open at five.",
                            "diner" => "The last bowl tastes best after midnight.",
                            "commuter" => "The trains leave every three seconds.",
                            _ => "Heavy rain? Find Reed inside the station.",
                        },
                    );
                }
            }
            Plaque => {
                let (_, title, text) = PLAQUES[p.d];
                self.discover(id, title, text, Reward::PLAQUE);
            }
            Bench(x) => {
                let free = [x - 10, x + 10].into_iter().find(|&seat| {
                    !self.players.iter().any(|(&who, c)| {
                        id != who
                            && c.emote == "sit"
                            && p.same(c.pos())
                            && c.pos().dist(seat as f64, 269.) < 10.
                    })
                });
                if let Some(x) = free {
                    self.person(id).relocate(-1, x, 269);
                    self.gesture(id, "sit");
                } else {
                    self.notice(id, "Both seats are taken.");
                }
            }
            Pickup(i) => {
                if self.players[&id].data["items"].as_array().unwrap().len() >= BAG_CAPACITY {
                    return self.notice(id, "Bag full. Sell your finds.");
                }
                self.cooldown[p.d][i] = self.tick + 40 * HZ;
                let item = TREASURES[p.d];
                let c = self.person(id);
                c.data["items"].as_array_mut().unwrap().push(json!(item));
                let payout = c.earn(Reward::FIND);
                self.gesture(id, "pickup");
                self.notice(id, format!("{item} found! +{payout}"));
            }
            Delivery(s) => self.deliver(id, s),
            Relay => self.pulse(id),
            Discover => self.inspect(id, p),
            Wave => self.gesture(id, "wave"),
            Nothing => self.notice(
                id,
                if p.inside == spar::BAY {
                    "Use E near a rival or the ferry."
                } else if p.indoor() {
                    "Walk up to the counter."
                } else {
                    "Stand near a door or resident."
                },
            ),
        }
    }
    fn dialog(&mut self, id: Id, n: &Value, text: &str, choices: Vec<String>) {
        let speaker = n["id"].as_i64().unwrap();
        self.out.push((
            id,
            json!({"t":"dialogue","id":speaker,"name":n["name"],"text":text,"choices":choices}),
        ));
        let at = self.players[&id].pos();
        self.person(id).dialog = Some(Dialogue {
            speaker,
            at,
            until: self.tick + 30 * HZ,
            choices,
        });
    }
    pub(super) fn choose(&mut self, id: Id, speaker: Id, choice: usize) {
        let Some(dialog) = self.person(id).dialog.take() else {
            return;
        };
        if speaker != dialog.speaker || choice >= dialog.choices.len() {
            return;
        }
        let p = self.players[&id].pos();
        if !p.near(dialog.at, 55.) || self.tick > dialog.until {
            return self.notice(id, "Talk again to continue.");
        }
        if p.indoor() {
            if inside_counter(p) {
                if let Some(&service) = options(p).get(choice) {
                    self.counter(id, service);
                }
            } else {
                self.notice(id, "Move closer to the counter.");
            }
        } else if p.inside == 6 {
            match choice {
                0 => self.notice(id, "Pulse twice, 3s apart, or together!"),
                1 => self.check_grid(id),
                _ => self.pulse(id),
            }
        } else {
            match choice {
                0 => self.deliver(id, speaker),
                1 => self.notice(id, format!("Try F at the curb near x{}.", PLAQUES[p.d].0)),
                _ => self.share(id),
            }
        }
    }
    pub(super) fn gesture(&mut self, id: Id, e: &str) {
        if !matches!(
            e,
            "wave"
                | "cheer"
                | "point"
                | "shrug"
                | "dance"
                | "shuffle"
                | "laugh"
                | "sit"
                | "sleep"
                | "phone"
                | "drink"
                | "eat"
                | "umbrella"
                | "interact"
                | "pickup"
                | "cancel"
                | ""
        ) {
            return;
        }
        // A repeated packet must not restart the beat on every listener.
        if e == "shuffle" && self.players[&id].emote == "shuffle" {
            return;
        }
        let duration = match e {
            "sit" | "sleep" | "umbrella" => 60,
            "shuffle" => 4,
            _ => 3,
        };
        let end = self.tick + duration * HZ;
        self.person(id)
            .animate(if e == "cancel" { "" } else { e }, end);
        let dancing = |name: &str| matches!(name, "dance" | "shuffle");
        if dancing(e) && !self.event().is_empty() && self.tick >= self.players[&id].next_dance {
            let duet = self
                .nearby(id, 120.)
                .iter()
                .any(|other| dancing(&self.players[other].emote));
            self.person(id).next_dance = self.tick + 20 * HZ;
            let reward = if duet { Reward::DUET } else { Reward::DANCE };
            let payout = self.person(id).earn(reward);
            let event = if duet {
                "Festival duet"
            } else {
                "Lantern dance"
            };
            self.notice(id, format!("{event}! +{payout}"));
        }
    }
    fn discover(&mut self, id: Id, key: &str, text: &str, reward: Reward) {
        let c = self.person(id);
        if c.has("secrets", key) {
            return self.notice(id, text);
        }
        c.data["secrets"].as_array_mut().unwrap().push(json!(key));
        let payout = c.earn(reward);
        self.notice(id, format!("{text} +{payout}"));
    }
    fn inspect(&mut self, id: Id, p: Pos) {
        let (name, text) = site(p);
        self.discover(id, name, text, Reward::STORY);
    }
    fn deliver(&mut self, id: Id, npc: Id) {
        let data = &self.players[&id].data;
        if !data["delivery"].is_object() {
            let index = (-npc - 1) as usize;
            let to = if npc == -39 {
                -3
            } else {
                -(((((index / 6 + 1) % 8) * 6 + (index % 6 + 2) % 6) + 1) as Id)
            };
            let c = self.person(id);
            c.data["delivery"] = json!({"from":npc,"to":to});
            c.dirty = true;
            self.gesture(id, "pickup");
            return self.notice(id, quest(&self.players[&id].data));
        }
        if whole(&data["delivery"]["to"]) != Some(npc) {
            return self.notice(id, quest(data));
        }
        let mut team = self.nearby(id, 88.);
        team.retain(|peer| whole(&self.players[peer].data["delivery"]["to"]) == Some(npc));
        let teamed = !team.is_empty();
        team.push(id);
        for who in team {
            let c = self.person(who);
            if npc == -3 && c.data["delivery"]["from"] == -39 {
                c.data["delivery"]["to"] = json!(-19);
                c.dirty = true;
                self.notice(who, "Now take the tickets to Sola at Old Harbor.");
                continue;
            }
            c.data["delivery"] = Value::Null;
            c.data["completed"] = json!(whole(&c.data["completed"]).unwrap_or(0) + 1);
            let payout = c.earn(if teamed {
                Reward::TEAM_DELIVERY
            } else {
                Reward::DELIVERY
            });
            self.gesture(who, "wave");
            let message = if teamed {
                format!("Team delivery! +{payout} each")
            } else {
                format!("Delivered! +{payout}")
            };
            self.notice(who, message);
        }
    }
}
