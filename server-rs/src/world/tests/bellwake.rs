use super::*;
use crate::storage::Store;
use spar::{BAY, HARBOR};

fn command(w: &mut World, id: Id, action: &str) {
    w.message(id, &json!({"t":"spar","move":action}));
}

fn cue_reply(w: &World, id: Id) -> Value {
    let state = w.snapshot(id);
    let cue = &state["spar"];
    assert_eq!(cue["phase"], "cue");
    json!({"t":"spar","move":cue["move"],"round":cue["round"]})
}

fn win(w: &mut World, id: Id) {
    command(w, id, "start");
    let hearts = w.snapshot(id)["spar"]["maxEnemy"].as_u64().unwrap();
    for round in 1..=hearts {
        let reply = cue_reply(w, id);
        assert_eq!(reply["round"], round);
        w.message(id, &reply);
        w.message(id, &reply);
        let state = w.snapshot(id);
        assert_eq!(state["spar"]["enemy"], hearts - round);
        if round < hearts {
            assert_eq!(state["spar"]["phase"], "hit");
            assert_eq!(state["spar"]["duration"], 15);
            ticks(w, 15);
            // A delayed replay must not answer this next cue.
            w.message(id, &reply);
            assert_eq!(w.snapshot(id)["spar"]["phase"], "cue");
        }
    }
    assert_eq!(w.snapshot(id)["spar"]["phase"], "won");
}

#[test]
fn harbor_ferry_both_directions_and_no_building_or_terrace_alias() {
    let mut w = world();
    for (district, x, y) in [(2, 840, 272), (HARBOR, 873, 272), (HARBOR, 840, 239)] {
        set(&mut w, 1, district, -1, x, y);
        press(&mut w, 1, "interact");
        assert_eq!(pos(&w, 1).inside, -1);
    }
    set(&mut w, 1, HARBOR, -1, 840, 190);
    press(&mut w, 1, "interact");
    assert_eq!(pos(&w, 1).inside, 3);
    set(&mut w, 1, HARBOR, -1, 840, 240);
    set(&mut w, 2, HARBOR, -1, 840, 242);
    assert_eq!(w.snapshot(1)["hint"], "Bellwake Bay");
    press(&mut w, 1, "interact");
    let state = w.snapshot(1);
    assert_eq!(state["place"], "Bellwake Bay");
    assert_eq!(state["npcs"], json!([]));
    assert_eq!(state["hint"], "Old Harbor");
    assert_eq!(state["occupancy"], json!([0, 0, 0, 0, 0, 0]));
    assert_eq!(seen(&w, 1), 1);
    assert_eq!(pos(&w, 1).inside, BAY);
    assert_eq!(pos(&w, 1).dist(240., 237.), 0.);
    press(&mut w, 1, "action");
    assert_eq!(w.snapshot(1)["charge"], 0);
    walk(&mut w, 1, 0, -1, 6);
    assert_eq!(w.snapshot(1)["hint"], "Spar Kiln");
    walk(&mut w, 1, 0, 1, 6);
    press(&mut w, 1, "interact");
    assert_eq!(pos(&w, 1).inside, -1);
    assert_eq!(pos(&w, 1).dist(840., 261.), 0.);
    assert_eq!(seen(&w, 1), 2);
}

#[test]
fn roster_first_win_receipts_rematches_and_sqlite_restore() {
    let mut db = Store::open(":memory:").unwrap();
    let (id, token) = db.create().unwrap();
    let mut w = World::new([false; 8], 0);
    w.join(id, Value::Null, "Mica".into(), Value::Null);
    let roster: Vec<Value> =
        serde_json::from_str(include_str!("../../../../data/bellwake.json")).unwrap();
    assert_eq!(roster.len(), 17);
    let mut balance = coins(&w, id);
    let mut wins = 0;
    for (i, actor) in roster.iter().enumerate() {
        let (hp, duration, reward) = match i {
            0..10 => (3, 54, 8),
            10..13 => (4, 42, 14),
            _ => (5, 33, 22),
        };
        set(
            &mut w,
            id,
            HARBOR,
            BAY,
            whole(&actor["x"]).unwrap(),
            whole(&actor["y"]).unwrap(),
        );
        press(&mut w, id, "interact");
        let intro = &w.snapshot(id)["spar"];
        assert_eq!(intro["phase"], "intro");
        assert_eq!(intro["foe"], i);
        assert_eq!(intro["reward"], reward);
        assert_eq!(intro["maxEnemy"], hp);
        win(&mut w, id);
        balance += reward;
        wins |= 1 << i;
        assert_eq!(w.snapshot(id)["spar"]["reward"], reward);
        assert_eq!(w.snapshot(id)["sparWins"], wins);
        w.message(id, &json!({"t":"wallet"}));
        let ledger = w.drain().pop().unwrap().1;
        let last = &ledger["entries"][0];
        assert_eq!(last["label"], actor["group"]);
        assert_eq!(last["delta"], reward);
        assert_eq!(last["balance"], balance);
        // All ranks allow practice. Wins after the first never pay again.
        win(&mut w, id);
        assert_eq!(w.snapshot(id)["spar"]["reward"], 0);
        assert_eq!(coins(&w, id), balance);
        command(&mut w, id, "start");
        assert_eq!(w.snapshot(id)["spar"]["duration"], duration);
        if i < roster.len() - 1 {
            command(&mut w, id, "leave");
        }
    }
    db.checkpoint("public", &mut w, false).unwrap();
    let (_, profile) = db.lookup(&token, false).unwrap().unwrap();
    assert!(profile.get("spar").is_none());
    let mut fresh = World::new([false; 8], 0);
    fresh.join(id, profile, String::new(), Value::Null);
    assert_eq!(pos(&fresh, id).inside, BAY);
    assert_eq!(fresh.snapshot(id)["sparWins"], 131071);
    assert!(fresh.snapshot(id).get("spar").is_none());
    press(&mut fresh, id, "interact");
    assert_eq!(fresh.snapshot(id)["spar"]["reward"], 0);
    win(&mut fresh, id);
    assert_eq!(coins(&fresh, id), balance);
}

#[test]
fn concurrent_spars_are_private_and_dont_queue_movement_or_travel() {
    let mut w = world();
    command(&mut w, 1, "start");
    assert!(w.snapshot(1).get("spar").is_none());
    for id in 1..=2 {
        set(&mut w, id, HARBOR, BAY, 48, 83);
        w.message(
            id,
            &json!({"t":"input","seq":1,"dx":1,"dy":0,"sprint":true}),
        );
        press(&mut w, id, "interact");
        assert_eq!(w.snapshot(id)["ack"], 1);
    }
    assert_eq!(w.snapshot(2)["players"][0]["sparFoe"], 10);
    command(&mut w, 1, "start");
    let before = coins(&w, 1);
    let first = &w.snapshot(1)["spar"];
    for packet in [
        json!({"t":"spar","move":"start","foe":16,"reward":42}),
        json!({"t":"spar","move":"strike","round":1.01}),
        json!({"t":"spar","move":"guard","round":2}),
        json!({"t":"spar","move":"win","round":1}),
        json!({"t":"spar","move":"dodge"}),
        json!({"t":"interact"}),
        json!({"t":"travel","d":7}),
    ] {
        w.message(1, &packet);
    }
    assert_eq!(w.snapshot(1)["spar"], *first);
    let wrong = if first["move"] == "strike" {
        "guard"
    } else {
        "strike"
    };
    w.message(1, &json!({"t":"spar","move":wrong,"round":1}));
    assert_eq!(w.snapshot(1)["spar"]["phase"], "miss");
    assert_eq!(w.snapshot(1)["spar"]["hp"], 2);
    walk(&mut w, 1, 1, 1, 15);
    assert_eq!(w.snapshot(1)["ack"], 16);
    assert_eq!(pos(&w, 1).dist(48., 83.), 0.);
    assert_eq!(w.snapshot(1)["spar"]["phase"], "cue");
    ticks(&mut w, 42 + 15 + 42);
    assert_eq!(w.snapshot(1)["spar"]["phase"], "lost");
    assert_eq!(w.snapshot(1)["spar"]["hp"], 0);
    assert_eq!(coins(&w, 1), before);
    assert_eq!(w.snapshot(2)["spar"]["phase"], "intro");
    win(&mut w, 2);
    assert_eq!(w.snapshot(1)["sparWins"], 0);
    assert_eq!(w.snapshot(2)["sparWins"], 1 << 10);
    ticks(&mut w, 20 * HZ);
    assert!(w.snapshot(1).get("spar").is_none());
    assert!(w.snapshot(2)["players"][0].get("sparFoe").is_none());
    assert_eq!(pos(&w, 1).dist(48., 83.), 0.);
    w.message(1, &json!({"t":"travel","d":7}));
    press(&mut w, 1, "interact");
    assert!(w.snapshot(1).get("spar").is_none());
    ticks(&mut w, 90);
    assert_eq!((pos(&w, 1).d, pos(&w, 1).inside), (7, -1));
}

#[test]
fn wrong_district_invalid_record_and_idle_intro_recover_safely() {
    let mut w = world();
    w.join(
        1,
        json!({"d":4,"inside":13,"sparWins":-3}),
        "Ola".into(),
        Value::Null,
    );
    assert_eq!(pos(&w, 1).inside, -1);
    assert_eq!(w.snapshot(1)["sparWins"], 0);
    set(&mut w, 1, HARBOR, BAY, 240, 122);
    press(&mut w, 1, "interact");
    assert_eq!(w.snapshot(1)["spar"]["phase"], "intro");
    ticks(&mut w, 60 * HZ);
    assert!(w.snapshot(1).get("spar").is_none());
    walk(&mut w, 1, 0, -1, 3);
    assert_eq!(pos(&w, 1).dist(240., 110.), 0.);
}
