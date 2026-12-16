//! Authoritative room simulation. No transport, socket or database state lives here.
//! Profiles retain the JSON save layout used by existing Neon Harbor characters.
use serde_json::{Value, json};
use std::collections::{BTreeMap, VecDeque};
use std::sync::LazyLock;

mod actions;
mod collision;
mod economy;
mod spar;
mod town;
use actions::*;
use town::*;

pub type Id = i64;
const HZ: u64 = 30;
const CENTERS: [i64; 6] = [120, 360, 600, 840, 1080, 1320];
const JUNCTIONS: [i64; 2] = [480, 960];
const WEATHER_DURATION_SECONDS: f64 = 90.;
const WEATHER_BLEND_SECONDS: f64 = 20.;
const WEATHER: &[&str] = &[
    "rain", "heavy", "storm", "fog", "overcast", "drizzle", "clear", "wind", "snow",
];
static CITY: LazyLock<Value> = LazyLock::new(|| {
    serde_json::from_str(include_str!("../../data/world.json")).expect("district inventory")
});

fn district(d: usize) -> &'static str {
    CITY[d]["name"].as_str().unwrap()
}
fn kind(d: usize, door: usize) -> &'static str {
    CITY[d]["doors"][door].as_str().unwrap()
}
fn station(d: usize) -> usize {
    (0..6)
        .find(|&i| kind(d, i) == "station")
        .expect("district station")
}

// GameMaker may encode integral values with a decimal part. Never round fractional inputs.
fn whole(n: &Value) -> Option<i64> {
    let v = n.as_f64()?;
    (v.is_finite() && v.fract() == 0.0 && v.abs() < 9_007_199_254_740_992.0).then_some(v as i64)
}
fn valid_look(v: &Value) -> bool {
    v.as_array()
        .is_some_and(|a| a.len() == 11 && a.iter().all(|n| matches!(whole(n), Some(0..=5))))
}
fn default_profile() -> Value {
    json!({"name":"","look":[2,1,0,1,2,4,1,1,0,0,1],"d":6,"inside":-1,"x":720,"y":218,"dir":270,
        "coins":economy::STARTING_COINS,"items":["Mint tea"],"unlocked":[],"secrets":[],"visited":[],"best":0,"delivery":null,"completed":0})
}

#[derive(Clone, Copy, Debug)]
struct Pos {
    d: usize,
    inside: i64,
    x: f64,
    y: f64,
}
impl Pos {
    fn of(v: &Value) -> Self {
        let d = whole(&v["d"]).filter(|i| (0..8).contains(i)).unwrap_or(6) as usize;
        Self {
            d,
            inside: whole(&v["inside"])
                .filter(|&i| (-1..=12).contains(&i) || (d == spar::HARBOR && i == spar::BAY))
                .unwrap_or(-1),
            x: v["x"].as_f64().unwrap_or(720.),
            y: v["y"].as_f64().unwrap_or(218.),
        }
    }
    fn dist(self, x: f64, y: f64) -> f64 {
        (self.x - x).hypot(self.y - y)
    }
    fn same(self, b: Self) -> bool {
        self.d == b.d && self.inside == b.inside
    }
    fn near(self, b: Self, r: f64) -> bool {
        self.same(b) && self.dist(b.x, b.y) <= r
    }
    fn visible(self, b: Self) -> bool {
        self.same(b)
            && (self.inside != -1 || ((self.x / 240.).floor() - (b.x / 240.).floor()).abs() <= 2.)
    }
    fn door(self) -> usize {
        self.inside.rem_euclid(7) as usize
    }
    fn indoor(self) -> bool {
        matches!(self.inside,0..=5 | 7..=12)
    }
}

#[derive(Clone, Copy, Default)]
struct Input {
    seq: i64,
    dx: f64,
    dy: f64,
    sprint: bool,
}
impl Input {
    fn parse(m: &Value) -> Option<Self> {
        let (seq, dx, dy) = (whole(&m["seq"])?, m["dx"].as_f64()?, m["dy"].as_f64()?);
        if seq < 0 || !(-1.0..=1.0).contains(&dx) || !(-1.0..=1.0).contains(&dy) {
            return None;
        }
        let sprint = match m["sprint"].as_bool() {
            Some(b) => b,
            None => match whole(&m["sprint"])? {
                0 => false,
                1 => true,
                _ => return None,
            },
        };
        Some(Self {
            seq,
            dx,
            dy,
            sprint,
        })
    }
}

#[derive(Default)]
pub struct Player {
    pub data: Value,
    pub emote: String,
    pub emote_end: u64,
    pub chat: String,
    pub chat_end: u64,
    pub dirty: bool,
    inputs: VecDeque<Input>,
    movement: Input,
    ack: i64,
    trip: Option<(usize, u64)>,
    dialog: Option<Dialogue>,
    game: Option<(u64, f64)>,
    spar: Option<spar::Bout>,
    next_action: u64,
    next_dance: u64,
}
impl Player {
    fn pos(&self) -> Pos {
        Pos::of(&self.data)
    }
    fn has(&self, field: &str, item: &str) -> bool {
        self.data[field]
            .as_array()
            .unwrap()
            .iter()
            .any(|v| v == item)
    }
    fn animate(&mut self, name: &str, until: u64) {
        self.emote = name.into();
        self.emote_end = until;
    }
    fn enqueue(&mut self, m: &Value) {
        let Some(i) = Input::parse(m) else { return };
        if i.seq <= self.inputs.back().map_or(self.ack, |last| last.seq) {
            return;
        }
        // Keep acknowledging input while the player is in the ring. A burst
        // of held movement must not walk them away when the panel closes.
        if self.spar.is_some() {
            self.ack = i.seq;
            return;
        }
        if self.inputs.len() == 6 {
            self.inputs.pop_front();
        }
        self.inputs.push_back(i);
    }
    fn stop_motion(&mut self) {
        if let Some(last) = self.inputs.back() {
            self.ack = last.seq;
        }
        self.inputs.clear();
        self.movement = Input::default();
        self.emote.clear();
    }
    fn relocate(&mut self, inside: i64, x: i64, y: i64) {
        self.data["inside"] = json!(inside);
        self.data["x"] = json!(x);
        self.data["y"] = json!(y);
        self.data["dir"] = json!(270);
        self.stop_motion();
        self.dialog = None;
        self.game = None;
        self.spar = None;
        self.dirty = true;
    }
    fn move_one(&mut self) {
        let Some(mut i) = self.inputs.pop_front() else {
            self.movement = Input::default();
            return;
        };
        self.ack = i.seq;
        let speed = i.dx.hypot(i.dy);
        if speed == 0. {
            self.movement = Input::default();
            return;
        }
        i.dx /= speed;
        i.dy /= speed;
        self.movement = i;
        if self.emote != "umbrella" {
            self.emote.clear();
        }
        let p = self.pos();
        let step = if i.sprint { 4. } else { 2. };
        let layout = collision::layout(p.inside);
        let [left, right, top, bottom] = layout.bounds;
        let (x, y) = layout.slide(p.x, p.y, i.dx * step, i.dy * step);
        self.data["dir"] = json!((-i.dy).atan2(i.dx).to_degrees().rem_euclid(360.));
        self.data["x"] = json!(x);
        self.data["y"] = json!(y);
        self.dirty = true;
        if p.inside == -1
            && i.dy > 0.
            && y >= bottom
            && let Some(j) = JUNCTIONS.into_iter().find(|&j| (x - j as f64).abs() <= 40.)
        {
            self.data["junction"] = json!(j);
            self.relocate(6, 240, 150);
        } else if p.inside == 6 && i.dy < 0. && y <= top && (x - 240.).abs() <= 42. {
            let j = whole(&self.data["junction"])
                .filter(|j| JUNCTIONS.contains(j))
                .unwrap_or(480);
            self.relocate(-1, j, 263);
            self.data["dir"] = json!(90);
        } else if p.inside == -1 && ((x <= left && i.dx < 0.) || (x >= right && i.dx > 0.)) {
            self.data["d"] = json!((p.d + if i.dx > 0. { 1 } else { 7 }) % 8);
            self.data["x"] = json!(if i.dx > 0. { left } else { right });
            self.dialog = None;
        }
    }
    fn identity(&self, id: Id) -> Value {
        let p = &self.data;
        json!({"id":id,"name":p["name"],"d":p["d"],"inside":p["inside"],"look":p["look"]})
    }
    fn actor(&self, id: Id) -> Value {
        let mut v = self.identity(id);
        let m = self.movement;
        for key in ["x", "y", "dir"] {
            v[key] = self.data[key].clone();
        }
        v["dx"] = json!(m.dx);
        v["dy"] = json!(m.dy);
        v["sprint"] = json!(m.sprint);
        v["emote"] = json!(self.emote);
        if self.emote == "shuffle" {
            v["shuffleEnd"] = json!(self.emote_end);
        }
        v["chat"] = json!(self.chat);
        if let Some(bout) = &self.spar {
            v["sparFoe"] = json!(bout.foe);
        }
        v
    }
}

pub struct World {
    pub players: BTreeMap<Id, Player>,
    pub lights: [bool; 8],
    pub tick: u64,
    rate: u64,
    out: Vec<(Id, Value)>,
    pending: [Option<(Id, u64)>; 8],
    cooldown: [[u64; 2]; 8],
    doors: [[u64; 6]; 8],
}
impl World {
    pub fn new(lights: [bool; 8], tick: u64) -> Self {
        Self {
            players: BTreeMap::new(),
            lights,
            tick,
            rate: 1,
            out: vec![],
            pending: [None; 8],
            cooldown: [[0; 2]; 8],
            doors: [[0; 6]; 8],
        }
    }
    pub fn set_rate(&mut self, rate: u64) {
        self.rate = rate.max(1);
    }
    pub fn join(&mut self, id: Id, saved: Value, name: String, look: Value) {
        let mut data = default_profile();
        if let Value::Object(fields) = saved {
            data.as_object_mut().unwrap().extend(fields);
        }
        for key in ["items", "visited", "secrets", "unlocked"] {
            if !data[key].is_array() {
                data[key] = json!([]);
            }
        }
        economy::restore_wallet(&mut data);
        spar::restore_record(&mut data);
        let p = Pos::of(&data);
        let (x, y) = collision::layout(p.inside).restore(p.x, p.y);
        data["d"] = json!(p.d);
        data["inside"] = json!(p.inside);
        data["x"] = json!(x);
        data["y"] = json!(y);
        if !name.is_empty() {
            data["name"] = json!(name);
        }
        if !valid_look(&data["look"]) {
            data["look"] = default_profile()["look"].clone();
        }
        let chosen = if valid_look(&look) {
            look
        } else {
            data["look"].clone()
        };
        self.players.insert(
            id,
            Player {
                data,
                dirty: true,
                ack: -1,
                ..Default::default()
            },
        );
        self.set_look(id, chosen);
    }
    pub fn remove(&mut self, id: Id) -> Option<Value> {
        self.players.remove(&id).map(|p| p.data)
    }
    pub fn drain(&mut self) -> Vec<(Id, Value)> {
        std::mem::take(&mut self.out)
    }
    fn notice(&mut self, id: Id, text: impl Into<String>) {
        self.out
            .push((id, json!({"t":"notice","text":text.into()})));
    }
    fn person(&mut self, id: Id) -> &mut Player {
        self.players.get_mut(&id).unwrap()
    }
    fn nearby(&self, id: Id, r: f64) -> Vec<Id> {
        let p = self.players[&id].pos();
        self.players
            .iter()
            .filter_map(|(&other, c)| (id != other && p.near(c.pos(), r)).then_some(other))
            .collect()
    }
    fn set_look(&mut self, id: Id, mut look: Value) {
        if !valid_look(&look) {
            return;
        }
        for (i, item) in economy::cosmetic_slots() {
            if whole(&look[i]) == Some(5) && !self.players[&id].has("unlocked", item) {
                look[i] = json!(0);
                self.notice(id, format!("Buy {item} to unlock it."));
            }
        }
        let c = self.person(id);
        c.data["look"] = look;
        c.dirty = true;
    }
    pub fn message(&mut self, id: Id, m: &Value) {
        if !self.players.contains_key(&id) {
            return;
        }
        let now = self.tick;
        match m["t"].as_str().unwrap_or("") {
            "input" => self.person(id).enqueue(m),
            "wallet" => self.send_wallet(id),
            "spar" => self.person(id).spar_input(now, m),
            _ if self.players[&id].spar.is_some() => (),
            "look" => self.set_look(id, m["look"].clone()),
            "travel" => {
                if let Some(d @ 0..=7) = whole(&m["d"]) {
                    self.board(id, d as usize)
                }
            }
            "emote" => {
                if let Some(e) = m["emote"].as_str() {
                    self.gesture(id, e)
                }
            }
            "use" => {
                if let Some(item) = m["item"].as_str() {
                    self.use_item(id, item)
                }
            }
            "choice" => {
                if let (Some(speaker), Some(n @ 0..=4)) = (whole(&m["id"]), whole(&m["choice"])) {
                    self.choose(id, speaker, n as usize)
                }
            }
            "interact" | "action" if self.tick >= self.players[&id].next_action => {
                self.person(id).next_action = self.tick + 3;
                self.interact(id, m["t"] == "action");
            }
            _ => {}
        }
    }
    fn board(&mut self, id: Id, d: usize) {
        let departure = self.tick + 3 * HZ - self.tick % (3 * HZ);
        let c = self.person(id);
        if c.trip.is_some() {
            return;
        }
        c.trip = Some((d, departure));
        c.game = None;
        c.dialog = None;
        self.notice(id, format!("Train to {}", district(d)));
    }
    pub fn step(&mut self) {
        self.tick += 1;
        for (&id, c) in &mut self.players {
            c.move_one();
            c.advance_spar(self.tick);
            if self.tick >= c.emote_end {
                c.emote.clear();
            }
            if self.tick >= c.chat_end {
                c.chat.clear();
            }
            if let Some((d, end)) = c.trip
                && self.tick >= end
            {
                c.trip = None;
                c.data["d"] = json!(d);
                c.relocate(-1, CENTERS[station(d)], 211);
                self.out.push((
                    id,
                    json!({"t":"notice","text":format!("Arrived in {}",district(d))}),
                ));
            }
            if let Some((start, _)) = c.game
                && self.tick >= start + 8 * HZ
            {
                c.game = None;
                self.out
                    .push((id, json!({"t":"notice","text":"Out of time. F to retry."})));
            }
        }
    }
    fn minutes(&self) -> f64 {
        (1110. + 2. * self.seconds()) % 1440.
    }
    fn seconds(&self) -> f64 {
        self.tick as f64 * self.rate as f64 / HZ as f64
    }
    fn weather_index(&self) -> usize {
        (self.seconds() / WEATHER_DURATION_SECONDS) as usize % WEATHER.len()
    }
    fn weather_blend(&self) -> f64 {
        let remaining = WEATHER_DURATION_SECONDS - self.seconds() % WEATHER_DURATION_SECONDS;
        (1. - remaining / WEATHER_BLEND_SECONDS).clamp(0., 1.)
    }
    fn weather(&self) -> &'static str {
        WEATHER[self.weather_index()]
    }
    fn event(&self) -> &'static str {
        if (1150.0..1320.).contains(&self.minutes()) {
            "Lantern dance"
        } else {
            ""
        }
    }
    fn pulse_at(&self, d: usize) -> Option<(Id, u64)> {
        self.pending[d].filter(|(_, t)| self.tick < t + 12 * HZ)
    }
    pub fn snapshot(&self, id: Id) -> Value {
        let Some(c) = self.players.get(&id) else {
            return Value::Null;
        };
        let p = c.pos();
        let online: Vec<_> = self.players.iter().map(|(&id, c)| c.identity(id)).collect();
        let players: Vec<_> = self
            .players
            .iter()
            .filter(|(_, o)| p.visible(o.pos()))
            .map(|(&id, c)| c.actor(id))
            .collect();
        let npcs = self.locals(p);
        let (hint, action) = self.prompts(id, &npcs);
        let drops: Vec<_> = (0..2)
            .filter(|&i| p.inside == -1 && self.cooldown[p.d][i] <= self.tick)
            .map(|i| json!({"x":JUNCTIONS[i],"y":230,"item":TREASURES[p.d]}))
            .collect();
        let train = c.trip.map_or(0, |(_, t)| (t - self.tick).div_ceil(HZ));
        let charge = self
            .pulse_at(p.d)
            .map_or(0, |(_, t)| (t + 12 * HZ - self.tick).div_ceil(HZ));
        let (place, story) = site(p);
        let signal = match self.tick / HZ % 10 {
            0..=4 => "green",
            5 => "amber",
            _ => "red",
        };
        let mut state = json!({"t":"state","tick":self.tick,"minutes":self.minutes(),"weather":self.weather(),
            "nextWeather":WEATHER[(self.weather_index()+1)%WEATHER.len()],"blend":self.weather_blend(),
            "event":self.event(),"signal":signal,"online":online,"players":players,"npcs":npcs,
            "ack":c.ack.max(0),"coins":c.data["coins"],"findPrice":economy::FIND_PRICE,"items":c.data["items"],"unlocked":c.data["unlocked"],
            "quest":quest(&c.data),"secrets":c.data["secrets"],"lights":self.lights,
            "restored":self.lights.iter().filter(|&&lit|lit).count(),"charge":charge,"hint":hint,"action":action,
            "train":train,"drops":drops,"place":place,"story":story});
        state["arcade"] = arcade(c, self.tick);
        state["sparWins"] = c.data["sparWins"].clone();
        if let Some(bout) = &c.spar {
            state["spar"] = bout.snapshot(self.tick);
        }
        state["doors"] = json!(self.doors[p.d].map(|until| until > self.tick));
        let mut occupancy = [0; 6];
        for c in self.players.values() {
            let o = c.pos();
            if o.d == p.d && o.indoor() {
                occupancy[o.door()] += 1;
            }
        }
        state["occupancy"] = json!(occupancy);
        state
    }
}

#[cfg(test)]
mod tests;
