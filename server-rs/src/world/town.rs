//! The timetable is a pure function of room time. Late arrivals get the same crowds.
use super::*;
pub(super) static LOCALS: LazyLock<Value> =
    LazyLock::new(|| serde_json::from_str(include_str!("locals.json")).unwrap());
static BUILDINGS: LazyLock<Value> =
    LazyLock::new(|| serde_json::from_str(include_str!("../../../data/buildings.json")).unwrap());

pub(super) fn site(p: Pos) -> (&'static str, &'static str) {
    if p.inside == spar::BAY {
        return ("Bellwake Bay", "Meet a challenger or return by ferry.");
    }
    if !p.indoor() {
        return (district(p.d), "");
    }
    let b = &BUILDINGS[p.d * 6 + p.door()];
    let (name, story) = if p.inside >= 7 {
        ("upper", "upperStory")
    } else {
        ("name", "groundStory")
    };
    (
        b[name].as_str().unwrap_or(""),
        b[story].as_str().unwrap_or(""),
    )
}

pub(super) fn resident(id: Id) -> &'static Value {
    let n = (-id - 1) as usize;
    &LOCALS["blocks"][n / 6][n % 6]
}
pub(super) fn quest(data: &Value) -> String {
    if let Some(target @ -48..=-1) = whole(&data["delivery"]["to"]) {
        let n = (-target - 1) as usize;
        format!(
            "Find {} in {} / block {}",
            resident(target)[0].as_str().unwrap(),
            district(n / 6),
            n % 6 + 1
        )
    } else {
        "Ask Tess at Central Station / block 3.".into()
    }
}

// One wardrobe and a choreographed prop, gait and tempo per character.
// Keep the quest IDs stable. Upstairs, a neighbor is still the same person.
static CAST: LazyLock<Value> =
    LazyLock::new(|| serde_json::from_str(include_str!("cast.json")).expect("resident profiles"));

pub(super) fn profile(id: Id) -> &'static Value {
    let n = (-id) as usize;
    match n {
        1..=48 => &CAST["regular"][n - 1],
        100..=147 => &CAST["hosts"][n - 100],
        200..=215 => &CAST["terrace"][n - 200],
        300..=307 => &CAST["music"][0],
        400..=447 => {
            let home = n - 400;
            &CAST["regular"][home / 6 * 6 + (home + 3) % 6]
        }
        500..=531 => &CAST["shifts"][n - 500],
        600..=671 => &CAST["walkers"][n - 600],
        _ => unreachable!("unknown resident"),
    }
}

fn actor(p: Pos, id: Id, job: &str, x: f64, y: f64, emote: &str) -> Value {
    let npc = profile(id);
    json!({"id":id,"name":npc["name"],"job":job,"d":p.d,"inside":p.inside,
        "look":npc["look"],"motion":npc["motion"],"x":x.round(),"y":y.round(),
        "dx":0,"dy":0,"dir":270,"sprint":false,"emote":emote,"chat":""})
}

// A return trip with a short stop at each end and eased takeoff and landing.
fn journey(phase: f64, rest: f64) -> (f64, f64) {
    let leg = (phase.fract() * 2. - 1.).abs();
    let x = ((leg - rest) / (1. - 2. * rest)).clamp(0., 1.);
    let direction = if x == 0. || x == 1. {
        0.
    } else if phase.fract() < 0.5 {
        -1.
    } else {
        1.
    };
    (x * x * (3. - 2. * x), direction)
}

// Three independent lanes per screen. Short backstreet walks, an express
// footpath and a winding route beside the kerb all share the same room clock.
fn walkers(p: Pos, tick: f64, wet: bool, list: &mut Vec<Value>) {
    for i in 0..9 {
        let index = p.d * 9 + i;
        let id = -600 - index as Id;
        let npc = profile(id);
        let row = i % 3;
        let start = (i / 3 * 480 + [35, 104, 52][row]) as f64;
        let span = [216., 318., 372.][row];
        let pace = npc["motion"][2].as_f64().unwrap();
        let phase = tick / (HZ as f64 * [24., 18., 32.][row]) * (0.52 + pace * 0.0048)
            + (index * 37 % 101) as f64 / 101.;
        let (progress, dir) = journey(phase, [0.14, 0.06, 0.10][row]);
        let x = start + span * progress;
        let bend = (progress * std::f64::consts::TAU + index as f64).sin();
        let y = [208., 238., 264.][row] + [6., 8., 9.][row] * bend;
        if !p.visible(Pos { x, y, ..p }) {
            continue;
        }
        let emote = if wet && index % 3 != p.d % 3 {
            "umbrella"
        } else {
            ""
        };
        let mut a = actor(p, id, npc["job"].as_str().unwrap(), x, y, emote);
        a["dx"] = json!(dir);
        a["dir"] = json!(if dir < 0. {
            180
        } else if dir > 0. {
            0
        } else {
            270
        });
        list.push(a);
    }
}
impl World {
    pub(super) fn downpour(&self) -> bool {
        matches!(self.weather(), "heavy" | "storm")
    }
    fn wet(&self, d: usize) -> bool {
        d != 4 && matches!(self.weather(), "rain" | "drizzle" | "heavy" | "storm")
    }
    pub(super) fn market(&self) -> bool {
        (1020.0..1380.).contains(&self.minutes())
    }

    pub(super) fn locals(&self, p: Pos) -> Vec<Value> {
        let mut list = Vec::new();
        // Bellwake's fixed challengers are already placed in the GameMaker room.
        if p.inside == spar::BAY {
            return list;
        }
        let d = p.d;
        let station_x = CENTERS[station(d)] as f64;
        let wet = self.wet(d);
        let now = self.minutes();
        let tick = self.tick as f64;
        if p.inside == 6 {
            for i in 0..2 {
                let phase = tick / 80. + i as f64 * 3.;
                let dx = if phase.cos().abs() > 0.3 {
                    phase.cos().signum()
                } else {
                    0.
                };
                let emote = if self.lights[d] {
                    "dance"
                } else if wet {
                    "umbrella"
                } else if dx == 0. {
                    "wave"
                } else {
                    ""
                };
                let mut a = actor(
                    p,
                    -200 - (d * 2 + i) as Id,
                    if i == 0 { "lamplighter" } else { "historian" },
                    if i == 0 { 92. } else { 375. } + phase.sin() * 15.,
                    if i == 0 { 183. } else { 219. },
                    emote,
                );
                a["dx"] = json!(dx);
                a["dir"] = json!(if dx < 0. { 180 } else { 0 });
                if i == 0 && self.tick % 360 < 86 {
                    a["chat"] = json!(if self.lights[d] {
                        "We have light!"
                    } else {
                        "Pulse the relay!"
                    });
                }
                list.push(a);
            }
            return list;
        }
        if p.indoor() {
            let kind = kind(d, p.door());
            let upper = p.inside >= 7;
            let dwell = tick / (380. + ((p.d * 6 + p.door()) % 7) as f64 * 32.)
                + (p.d + p.door()) as f64 * 0.137;
            let (along, dir) = journey(dwell, 0.16);
            let mut a = actor(
                p,
                -100 - (d * 6 + p.door()) as Id - if upper { 300 } else { 0 },
                if upper { "resident" } else { kind },
                218. + along * 44.,
                121.,
                "",
            );
            a["dx"] = json!(dir);
            a["dir"] = json!(if dir == 0. {
                270
            } else if dir < 0. {
                225
            } else {
                315
            });
            list.push(a);
            if !upper && kind == "station" && self.downpour() {
                list.push(actor(p, -300 - d as Id, "musician", 100., 164., "dance"));
            }
            return list;
        }
        // Regular residents always remain within their address block, so deliveries stay findable.
        for (i, &center) in CENTERS.iter().enumerate() {
            let id = -((d * 6 + i + 1) as Id);
            let person = resident(id);
            let phase =
                tick / (415. + ((d * 6 + i) * 37 % 290) as f64) + (d * 11 + i * 19) as f64 / 48.;
            let (progress, dy) = journey(phase, 0.19);
            let moving = dy != 0.;
            let dark = !(360.0..1200.).contains(&now);
            let lunch = (720.0..815.).contains(&now);
            let side = if i % 2 == 0 { 1. } else { -1. };
            let offset = if dark {
                64.
            } else if lunch {
                112.
            } else {
                102.
            };
            let x = center as f64 + side * (36. + (offset - 36.) * progress);
            let end = if wet {
                219.
            } else if lunch {
                268.
            } else {
                225. + (i % 3) as f64 * 18.
            };
            let y = if wet {
                184. + 35. * progress
            } else {
                193. + (end - 193.) * progress
            };
            let emote = if wet {
                "umbrella"
            } else if moving {
                ""
            } else if lunch {
                "eat"
            } else if dark {
                "phone"
            } else {
                "interact"
            };
            let mut a = actor(p, id, person[1].as_str().unwrap(), x, y, emote);
            a["dx"] = json!(dy * side);
            a["dy"] = json!(dy);
            a["dir"] = json!(if !moving {
                270
            } else if dy * side < 0. {
                if dy > 0. { 225 } else { 135 }
            } else if dy > 0. {
                315
            } else {
                45
            });
            if !moving && self.tick % 450 < 100 && i as u64 == self.tick / 450 % 6 {
                a["chat"] = json!(if wet { "Stay dry!" } else { "Hello there!" });
            }
            list.push(a);
        }
        if !self.downpour() {
            list.push(actor(
                p,
                -300 - d as Id,
                "musician",
                station_x + 64.,
                240.,
                "dance",
            ));
        }
        // The rush follows station departures. Deliveries, stalls and late tables draw
        // different groups, clustered off the threshold so the entrance stays readable.
        let home = |k: &str| (0..6).find(|&i| kind(d, i) == k).map(|i| CENTERS[i] as f64);
        let diner = home("ramen").or_else(|| home("cafe")).unwrap_or(station_x);
        let (job, center, count, emote) = match now as i64 {
            300..=419 => ("porter", home("shop").unwrap_or(station_x), 2, "pickup"),
            420..=539 | 960..=1079 => ("commuter", station_x, 4, "phone"),
            540..=959 => ("vendor", home("shop").unwrap_or(diner), 2, "interact"),
            1200..=1439 | 0..=239 => ("diner", diner, 3, "eat"),
            _ if self.market() => ("vendor", 240., 2, "wave"),
            _ => ("porter", station_x, 1, "interact"),
        };
        for i in 0..count {
            let side = if i % 2 == 0 { -1. } else { 1. };
            let (gap, dir) = if job == "commuter" {
                journey(tick / 180. + i as f64 * 0.08, 0.10)
            } else {
                (0., 0.)
            };
            let x = center + side * (48. + gap * 31. + (i / 2) as f64 * 29.);
            let y = if self.downpour() {
                186.
            } else {
                211. + (i % 2) as f64 * 7.
            };
            let mut a = actor(
                p,
                -500 - (d * 4 + i) as Id,
                job,
                x,
                y,
                if wet && !self.downpour() {
                    "umbrella"
                } else {
                    emote
                },
            );
            if dir != 0. {
                a["dx"] = json!(dir * side);
                a["dir"] = json!(if dir * side < 0. { 180 } else { 0 });
            }
            if i == 0 && self.tick % 400 < 78 {
                a["chat"] = json!(match job {
                    "commuter" => "Train soon!",
                    "vendor" => "Fresh today!",
                    "diner" => "One more bowl!",
                    _ => "Easy there!",
                });
            }
            list.push(a);
        }
        list.retain(|a| p.visible(Pos::of(a)));
        walkers(p, tick, wet, &mut list);
        list
    }
}

#[cfg(test)]
mod cast_tests {
    use super::*;
    use std::collections::HashSet;
    #[test]
    fn distinct_profiles_and_stable_neighbors() {
        let mut wardrobes = HashSet::new();
        let mut motions = HashSet::new();
        for group in CAST.as_object().unwrap().values() {
            for npc in group.as_array().unwrap() {
                assert!(valid_look(&npc["look"]));
                assert!(wardrobes.insert(npc["look"].to_string()));
                assert!(motions.insert(npc["motion"].to_string()));
                assert!(matches!(whole(&npc["motion"][0]), Some(0..=23)));
                assert!(matches!(whole(&npc["motion"][1]), Some(0..=7)));
            }
        }
        assert_eq!(motions.len(), 217);
        for i in 0..48 {
            assert_eq!(profile(-1 - i)["name"], resident(-1 - i)[0]);
            let neighbor = -(i / 6 * 6 + (i + 3) % 6 + 1);
            assert_eq!(profile(-400 - i), profile(neighbor));
        }
    }
    #[test]
    fn walkers_stay_on_the_pavement_and_are_repeatable() {
        for d in 0..8 {
            let p = Pos {
                d,
                inside: -1,
                x: 710.,
                y: 230.,
            };
            for tick in [0., 300., 6924.] {
                let mut a = Vec::new();
                let mut b = Vec::new();
                walkers(p, tick, true, &mut a);
                walkers(p, tick, true, &mut b);
                assert_eq!(a, b);
                assert!(a.len() >= 6);
                for n in a {
                    let q = Pos::of(&n);
                    assert!(p.visible(q) && (176.0..=286.0).contains(&q.y));
                    assert!(profile(whole(&n["id"]).unwrap())["line"].is_string());
                }
            }
        }
    }
}
