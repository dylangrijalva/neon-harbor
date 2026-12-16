//! Bellwake Bay. Each traveler owns one transient bout. Only first wins and
//! their matching coin receipts travel with the persistent profile.
use super::{HZ, Player, Pos, Value, economy::Reward, json, whole};
use serde::Deserialize;
use std::sync::LazyLock;

pub(super) const HARBOR: usize = 3;
pub(super) const BAY: i64 = 13;
const ROSTER_SIZE: usize = 17;
const CUES: [&str; 3] = ["strike", "guard", "dodge"];
const FEEDBACK_TICKS: u64 = HZ / 2;

#[derive(Deserialize)]
struct Fighter {
    name: String,
    group: Group,
    x: f64,
    y: f64,
}

#[derive(Deserialize)]
enum Group {
    #[serde(rename = "Tide Choir")]
    Crew,
    #[serde(rename = "Lantern Admiral")]
    Admiral,
    #[serde(rename = "Sea Emperor")]
    Emperor,
}

struct Rules {
    hearts: u8,
    cue_ticks: u64,
    reward: Reward,
}

impl Group {
    fn rules(&self) -> Rules {
        match self {
            Self::Crew => Rules {
                hearts: 3,
                cue_ticks: 54,
                reward: Reward::CREW,
            },
            Self::Admiral => Rules {
                hearts: 4,
                cue_ticks: 42,
                reward: Reward::ADMIRAL,
            },
            Self::Emperor => Rules {
                hearts: 5,
                cue_ticks: 33,
                reward: Reward::EMPEROR,
            },
        }
    }
}

// The index is also the room sprite frame and the bit in a player's save.
// Append future rivals without reordering existing entries.
static ROSTER: LazyLock<[Fighter; ROSTER_SIZE]> = LazyLock::new(|| {
    serde_json::from_str(include_str!("../../../data/bellwake.json")).expect("Bellwake roster")
});

pub(super) fn restore_record(data: &mut Value) {
    let mask = whole(&data["sparWins"]).filter(|&n| n >= 0).unwrap_or(0);
    data["sparWins"] = json!(mask & ((1 << ROSTER_SIZE) - 1));
}

pub(super) fn opponent_name(foe: usize) -> &'static str {
    &ROSTER[foe].name
}

pub(super) fn opponent_near(p: Pos) -> Option<usize> {
    ROSTER
        .iter()
        .enumerate()
        .map(|(index, foe)| (index, p.dist(foe.x, foe.y)))
        .filter(|&(_, distance)| distance <= 32.)
        .min_by(|a, b| a.1.total_cmp(&b.1))
        .map(|(index, _)| index)
}

#[derive(Clone, Copy, PartialEq, Eq, serde::Serialize)]
#[serde(rename_all = "lowercase")]
enum Phase {
    Intro,
    Cue,
    Hit,
    Miss,
    Won,
    Lost,
}

pub(super) struct Bout {
    pub(super) foe: usize,
    phase: Phase,
    hp: u8,
    enemy: u8,
    round: u8,
    cue: usize,
    duration: u64,
    deadline: u64,
    reward: i64,
}

impl Bout {
    fn intro(foe: usize, now: u64, reward: i64) -> Self {
        let duration = 60 * HZ;
        Self {
            foe,
            phase: Phase::Intro,
            hp: 3,
            enemy: ROSTER[foe].group.rules().hearts,
            round: 0,
            cue: 0,
            duration,
            deadline: now + duration,
            reward,
        }
    }

    fn transition(&mut self, phase: Phase, now: u64, duration: u64) {
        self.phase = phase;
        self.duration = duration;
        self.deadline = now + duration;
    }

    fn next_round(&mut self, now: u64) {
        // Vary the required move, even across consecutive successful beats.
        self.cue = if self.round == 0 {
            rand::random_range(0..CUES.len())
        } else {
            (self.cue + rand::random_range(1..CUES.len())) % CUES.len()
        };
        self.round += 1;
        self.reward = 0;
        self.transition(Phase::Cue, now, ROSTER[self.foe].group.rules().cue_ticks);
    }

    fn miss(&mut self, now: u64) {
        self.hp -= 1;
        if self.hp == 0 {
            self.transition(Phase::Lost, now, 20 * HZ);
        } else {
            self.transition(Phase::Miss, now, FEEDBACK_TICKS);
        }
    }

    pub(super) fn snapshot(&self, now: u64) -> Value {
        let cue = if self.round == 0 { "" } else { CUES[self.cue] };
        json!({
            "foe":self.foe, "phase":self.phase, "hp":self.hp,
            "enemy":self.enemy, "maxEnemy":ROSTER[self.foe].group.rules().hearts,
            "round":self.round, "move":cue, "remaining":self.deadline.saturating_sub(now),
            "duration":self.duration, "reward":self.reward
        })
    }
}

impl Player {
    fn wins(&self) -> u64 {
        self.data["sparWins"].as_u64().expect("normalized wins")
    }

    pub(super) fn meet_opponent(&mut self, foe: usize, now: u64) {
        self.stop_motion();
        let reward = if self.wins() & (1 << foe) == 0 {
            self.available_payout(ROSTER[foe].group.rules().reward)
        } else {
            0
        };
        self.spar = Some(Bout::intro(foe, now, reward));
    }

    pub(super) fn spar_input(&mut self, now: u64, packet: &Value) {
        let Some(bout) = self.spar.as_mut() else {
            return;
        };
        let Some(action) = packet["move"].as_str() else {
            return;
        };
        if action == "leave" {
            self.spar = None;
            return;
        }
        if action == "start" && matches!(bout.phase, Phase::Intro | Phase::Won | Phase::Lost) {
            *bout = Bout::intro(bout.foe, now, 0);
            bout.next_round(now);
            return;
        }
        // Never let a delayed reply answer the next cue, even for a miss.
        if bout.phase != Phase::Cue
            || whole(&packet["round"]) != Some(i64::from(bout.round))
            || !CUES.contains(&action)
        {
            return;
        }
        if CUES[bout.cue] != action {
            bout.miss(now);
            return;
        }
        bout.enemy -= 1;
        if bout.enemy > 0 {
            bout.transition(Phase::Hit, now, FEEDBACK_TICKS);
            return;
        }

        let foe = bout.foe;
        bout.transition(Phase::Won, now, 20 * HZ);
        let bit = 1 << foe;
        if self.wins() & bit == 0 {
            self.data["sparWins"] = json!(self.wins() | bit);
            self.dirty = true;
            let paid = self.earn(ROSTER[foe].group.rules().reward);
            self.spar.as_mut().unwrap().reward = paid;
        }
    }

    pub(super) fn advance_spar(&mut self, now: u64) {
        let Some(bout) = self.spar.as_mut() else {
            return;
        };
        if now < bout.deadline {
            return;
        }
        match bout.phase {
            Phase::Intro | Phase::Won | Phase::Lost => self.spar = None,
            Phase::Cue => bout.miss(now),
            Phase::Hit | Phase::Miss => bout.next_round(now),
        }
    }
}
