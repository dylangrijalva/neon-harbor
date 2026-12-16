use super::*;

fn world() -> World {
    let mut w = World::new([false; 8], 0);
    for id in 1..=2 {
        w.join(id, Value::Null, format!("Rider{id}"), Value::Null);
    }
    w
}
fn ticks(w: &mut World, count: u64) {
    for _ in 0..count {
        w.step();
    }
}
fn press(w: &mut World, id: Id, command: &str) {
    w.message(id, &json!({"t":command}));
    ticks(w, 3);
}
fn set(w: &mut World, id: Id, d: usize, inside: i64, x: i64, y: i64) {
    w.person(id).data["d"] = json!(d);
    w.person(id).relocate(inside, x, y);
}
fn walk(w: &mut World, id: Id, dx: i64, dy: i64, count: usize) {
    for _ in 0..count {
        let seq = w.players[&id].ack + 1;
        w.message(
            id,
            &json!({"t":"input","seq":seq,"dx":dx,"dy":dy,"sprint":true}),
        );
        w.step();
    }
}
fn pos(w: &World, id: Id) -> Pos {
    w.players[&id].pos()
}
fn coins(w: &World, id: Id) -> i64 {
    whole(&w.players[&id].data["coins"]).unwrap()
}
fn seen(w: &World, id: Id) -> usize {
    w.snapshot(id)["players"].as_array().unwrap().len()
}
fn who(w: &World, id: Id) -> Value {
    w.locals(pos(w, 1))
        .into_iter()
        .find(|n| n["id"] == id)
        .unwrap()
}

#[test]
fn input_validation_replay_normalization_and_one_step_per_tick() {
    let mut w = world();
    for m in [
        json!({"seq":1,"dx":10,"dy":0,"sprint":true}),
        json!({"seq":1.5,"dx":1,"dy":0,"sprint":true}),
        json!({"seq":-2,"dx":1,"dy":0,"sprint":false}),
        json!({"seq":0,"dx":1,"dy":0,"sprint":2}),
        json!({"seq":1,"dx":[],"dy":0,"sprint":false}),
    ] {
        let mut m = m;
        m["t"] = json!("input");
        w.message(1, &m);
    }
    w.step();
    assert_eq!(pos(&w, 1).x, 720.);
    walk(&mut w, 1, 1, -1, 1);
    assert!((pos(&w, 1).dist(720., 218.) - 4.).abs() < 1e-6);
    assert_eq!(w.players[&1].data["dir"].as_f64(), Some(45.));
    let before = pos(&w, 1).x;
    for i in 0..20 {
        w.message(
            1,
            &json!({"t":"input","seq":i,"dx":1,"dy":0,"sprint":false}),
        );
    }
    w.step();
    assert_eq!(pos(&w, 1).x, before + 2.);
    ticks(&mut w, 6);
    assert_eq!(pos(&w, 1).x, before + 12.);
    w.message(
        1,
        &json!({"t":"input","seq":19,"dx":1,"dy":0,"sprint":true}),
    );
    w.step();
    assert_eq!(pos(&w, 1).x, before + 12.);
    assert_eq!(w.snapshot(1)["ack"], 19);
}

#[test]
fn all_48_entrances_96_stories_hosts_stairs_and_correct_street_return() {
    let mut w = world();
    let inventory: Value =
        serde_json::from_str(include_str!("../../../data/buildings.json")).unwrap();
    assert_eq!(inventory.as_array().unwrap().len(), 48);
    for d in 0..8 {
        for (i, &x) in CENTERS.iter().enumerate() {
            let b = &inventory[d * 6 + i];
            assert_eq!(b["d"], d);
            assert_eq!(b["door"], i);
            assert_eq!(b["kind"], kind(d, i));
            set(&mut w, 1, d, -1, x, 210);
            walk(&mut w, 1, 0, -1, 12);
            assert_eq!(pos(&w, 1).y, 176.);
            assert!(w.snapshot(1)["hint"].as_str().unwrap().starts_with("Enter"));
            press(&mut w, 1, "interact");
            assert_eq!(pos(&w, 1).inside, i as i64);
            assert_eq!(w.snapshot(1)["doors"][i], true);
            for upper in [false, true] {
                let s = w.snapshot(1);
                let expected = if upper { "upperStory" } else { "groundStory" };
                assert_eq!(s["story"], b[expected]);
                assert!(!s["story"].as_str().unwrap().is_empty());
                assert_eq!(s["place"], b[if upper { "upper" } else { "name" }]);
                assert_eq!(
                    s["npcs"][0]["job"],
                    if upper { "resident" } else { kind(d, i) }
                );
                assert_eq!(s["occupancy"][i], 1);
                let floor = pos(&w, 1).inside;
                set(&mut w, 1, d, floor, 240, 150);
                w.drain();
                press(&mut w, 1, "interact");
                let dialogue = w
                    .drain()
                    .into_iter()
                    .find(|(_, v)| v["t"] == "dialogue")
                    .unwrap()
                    .1;
                assert_eq!(dialogue["id"], s["npcs"][0]["id"]);
                assert!(!dialogue["choices"].as_array().unwrap().is_empty());
                set(&mut w, 1, d, floor, 96, 168);
                let before = coins(&w, 1);
                press(&mut w, 1, "action");
                press(&mut w, 1, "action");
                assert_eq!(coins(&w, 1), before + 4, "{b}");
                set(&mut w, 1, d, floor, 392, 158);
                assert_eq!(
                    w.snapshot(1)["hint"],
                    if upper { "Downstairs" } else { "Upstairs" }
                );
                press(&mut w, 1, "interact");
                assert_eq!(pos(&w, 1).inside, i as i64 + if upper { 0 } else { 7 });
            }
            set(&mut w, 1, d, i as i64, 240, 233);
            walk(&mut w, 1, 0, 1, 2);
            assert_eq!(pos(&w, 1).y, 238.);
            press(&mut w, 1, "interact");
            let p = pos(&w, 1);
            assert_eq!((p.d, p.inside, p.x, p.y), (d, -1, x as f64, 211.));
        }
    }
}
#[test]
fn simultaneous_floor_visibility_occupancy_arrivals_and_reconnect() {
    let mut w = world();
    for id in 1..=2 {
        set(&mut w, id, 6, -1, 840, 180);
        press(&mut w, id, "interact");
    }
    assert_eq!(seen(&w, 1), 2);
    set(&mut w, 1, 6, 3, 392, 158);
    press(&mut w, 1, "interact");
    assert_eq!(seen(&w, 1), 1);
    assert_eq!(seen(&w, 2), 1);
    assert_eq!(w.snapshot(2)["occupancy"][3], 2);
    assert_eq!(w.snapshot(2)["online"].as_array().unwrap().len(), 2);
    let saved = w.remove(1).unwrap();
    w.join(1, saved, "Returning".into(), Value::Null);
    assert_eq!(pos(&w, 1).inside, 10);
    set(&mut w, 2, 6, 3, 392, 158);
    press(&mut w, 2, "interact");
    assert_eq!(seen(&w, 1), 2);
    ticks(&mut w, 45);
    assert_eq!(w.snapshot(2)["doors"][3], false);
    set(&mut w, 2, 6, 10, 240, 233);
    press(&mut w, 2, "interact");
    assert_eq!(pos(&w, 2).inside, 3);
}
#[test]
fn eight_train_stops_neighborhood_crossings_and_evening_shortcut() {
    let mut w = world();
    set(&mut w, 1, 6, -1, 240, 185);
    press(&mut w, 1, "interact");
    assert_eq!(pos(&w, 1).x, 1200.);
    for d in 0..8 {
        for id in 1..=2 {
            w.message(id, &json!({"t":"travel","d":d}));
        }
        ticks(&mut w, 90);
        assert_eq!(pos(&w, 1).x, CENTERS[station(d)] as f64);
        assert_eq!(seen(&w, 1), 2);
        set(&mut w, 1, d, -1, 1428, 227);
        walk(&mut w, 1, 1, 0, 1);
        assert_eq!(pos(&w, 1).d, (d + 1) % 8);
        walk(&mut w, 1, -1, 0, 1);
        assert_eq!(pos(&w, 1).d, d);
    }
    w.tick = 270 * HZ;
    set(&mut w, 1, 6, -1, 240, 185);
    press(&mut w, 1, "interact");
    assert_eq!(pos(&w, 1).x, 240.);
}
#[test]
fn relay_duets_both_junctions_and_once_only_prism() {
    let mut w = world();
    for d in 0..8 {
        for (id, j) in [(1, 480), (2, 960)] {
            set(&mut w, id, d, -1, j, 285);
            walk(&mut w, id, 0, 1, 1);
            assert_eq!(pos(&w, id).inside, 6);
        }
        press(&mut w, 1, "interact");
        assert_eq!(w.snapshot(2)["action"], "Assist!");
        press(&mut w, 2, "action");
        assert_eq!(w.snapshot(1)["restored"], d + 1);
        for id in 1..=2 {
            assert_eq!(coins(&w, id), 15 + 12 * (d as i64 + 1));
        }
        if d == 7 {
            for id in 1..=2 {
                press(&mut w, id, "action");
                press(&mut w, id, "action");
                assert!(w.players[&id].has("items", "Core prism"));
                assert_eq!(coins(&w, id), 15 + 96 + 24);
            }
        }
        for (id, j) in [(1, 480.), (2, 960.)] {
            walk(&mut w, id, 0, -1, 5);
            assert_eq!((pos(&w, id).inside, pos(&w, id).x), (-1, j));
        }
    }
}
#[test]
fn solo_charge_deadline_duplicate_rewards_and_inventory_cooldown() {
    let mut w = world();
    set(&mut w, 1, 6, 6, 240, 204);
    press(&mut w, 1, "action");
    ticks(&mut w, 12 * HZ);
    assert_eq!(w.snapshot(1)["charge"], 0);
    press(&mut w, 1, "action");
    press(&mut w, 1, "action");
    assert_eq!(coins(&w, 1), 15);
    ticks(&mut w, 3 * HZ);
    press(&mut w, 1, "action");
    assert_eq!(coins(&w, 1), 21);
    let saved = w.remove(1).unwrap();
    let mut next = world();
    next.join(1, saved, "Rider".into(), Value::Null);
    press(&mut next, 1, "action");
    ticks(&mut next, 3 * HZ);
    press(&mut next, 1, "action");
    assert_eq!(coins(&next, 1), 21);
    for id in 1..=2 {
        set(&mut next, id, 6, -1, 480, 230);
        press(&mut next, id, "action");
    }
    assert_eq!(coins(&next, 1), 23);
    assert_eq!(coins(&next, 2), 15);
    assert_eq!(next.snapshot(2)["drops"].as_array().unwrap().len(), 1);
    ticks(&mut next, 40 * HZ);
    assert_eq!(next.snapshot(2)["drops"].as_array().unwrap().len(), 2);
}
#[test]
fn ordered_story_route_and_shared_hand_in() {
    let mut w = world();
    for (d, npc, block) in [(6, -39, 2), (0, -3, 2), (3, -19, 0)] {
        set(&mut w, 1, d, -1, CENTERS[block], 218);
        let n = who(&w, npc);
        for id in 1..=2 {
            set(
                &mut w,
                id,
                d,
                -1,
                whole(&n["x"]).unwrap(),
                whole(&n["y"]).unwrap(),
            );
        }
        press(&mut w, 1, "action");
        if d == 6 {
            press(&mut w, 2, "action");
            assert_eq!(w.players[&1].data["delivery"]["to"], -3);
        } else if d == 0 {
            assert_eq!(w.players[&2].data["delivery"]["to"], -19);
        }
    }
    for id in 1..=2 {
        assert_eq!(coins(&w, id), 33);
        assert_eq!(w.players[&id].data["completed"], 1);
        assert!(w.players[&id].data["delivery"].is_null());
    }
}
#[test]
fn calendar_blends_schedules_musician_and_festival() {
    let mut w = world();
    assert!(w.locals(pos(&w, 1)).iter().any(|n| n["job"] == "musician"));
    w.set_rate(10);
    ticks(&mut w, 8 * HZ);
    let s = w.snapshot(1);
    assert_eq!(s["weather"], "rain");
    assert_eq!(s["nextWeather"], "heavy");
    assert_eq!(s["blend"], 0.5);
    assert_eq!(s["event"], "Lantern dance");
    for _ in 0..2 {
        w.message(1, &json!({"t":"emote","emote":"dance"}));
    }
    assert_eq!(coins(&w, 1), 18);
    ticks(&mut w, HZ);
    assert!(!w.locals(pos(&w, 1)).iter().any(|n| n["job"] == "musician"));
    set(&mut w, 1, 6, 2, 100, 164);
    assert_eq!(w.snapshot(1)["npcs"][1]["job"], "musician");
    press(&mut w, 1, "interact");
    press(&mut w, 1, "interact");
    assert_eq!(coins(&w, 1), 27);
    w.set_rate(1);
    for (i, &weather) in WEATHER.iter().enumerate() {
        w.tick = i as u64 * 90 * HZ;
        assert_eq!(w.weather(), weather);
    }
    for (minute, role) in [
        (360, "porter"),
        (460, "commuter"),
        (600, "vendor"),
        (1240, "diner"),
    ] {
        w.tick = ((minute + 1440 - 1110) % 1440) * HZ / 2;
        set(&mut w, 1, 6, -1, 720, 212);
        assert!(w.locals(pos(&w, 1)).iter().any(|n| n["job"] == role));
    }
}

#[test]
fn shopping_meals_cosmetic_locks_and_dialogue_replay() {
    let mut w = world();
    let look = json!([4, 1, 2, 0, 2, 3, 1, 1, 5, 5, 3]);
    w.message(1, &json!({"t":"look","look":look}));
    assert_eq!(w.players[&1].data["look"][8], 0);
    assert_eq!(w.players[&1].data["look"][9], 0);
    w.person(1).give(25);
    for (i, cost, slot, item) in [(4, 20, 8, "Copper cap"), (5, 10, 9, "Indigo flower")] {
        set(&mut w, 1, 6, i, 240, 146);
        w.drain();
        press(&mut w, 1, "interact");
        let msg = w
            .drain()
            .into_iter()
            .find(|(_, v)| v["t"] == "dialogue")
            .unwrap()
            .1;
        let before = coins(&w, 1);
        for _ in 0..2 {
            w.message(1, &json!({"t":"choice","id":msg["id"],"choice":0}));
        }
        assert_eq!(coins(&w, 1), before - cost);
        assert_eq!(w.players[&1].data["look"][slot], 5);
        assert!(w.players[&1].has("items", item));
        assert!(w.players[&1].has("unlocked", item));
        press(&mut w, 1, "action");
        assert_eq!(coins(&w, 1), before - cost);
    }
    set(&mut w, 1, 6, 3, 240, 150);
    press(&mut w, 1, "action");
    assert!(w.players[&1].has("items", "Miso bowl"));
    w.message(1, &json!({"t":"use","item":"Mint tea"}));
    let host = w.snapshot(1)["npcs"][0]["id"].clone();
    set(&mut w, 2, 6, 10, 240, 150);
    press(&mut w, 1, "interact");
    w.message(1, &json!({"t":"choice","id":host,"choice":2}));
    assert!(w.players[&1].has("items", "Miso bowl"));
    set(&mut w, 2, 6, 3, 250, 150);
    press(&mut w, 1, "interact");
    w.message(1, &json!({"t":"choice","id":host,"choice":2}));
    assert!(!w.players[&1].has("items", "Miso bowl"));
    assert_eq!(w.players[&2].emote, "eat");
}

#[test]
fn citrus_shuffle_keeps_one_clock_for_late_arrivals_and_stops_on_input() {
    let mut w = world();
    let shuffle = json!({"t":"emote","emote":"shuffle","shuffleEnd":1});
    ticks(&mut w, 17);
    w.message(1, &shuffle);
    let end = 17 + 4 * HZ;
    ticks(&mut w, HZ);
    w.message(1, &shuffle);
    w.join(3, Value::Null, "Visitor".into(), Value::Null);
    for id in 1..=3 {
        let s = w.snapshot(id);
        let performer = &s["players"][0];
        assert_eq!(performer["emote"], "shuffle");
        assert_eq!(performer["shuffleEnd"], end);
        assert_eq!(s["tick"], end - 3 * HZ);
    }
    ticks(&mut w, 3 * HZ);
    let s = w.snapshot(2);
    assert_eq!(s["players"][0]["emote"], "");
    assert!(s["players"][0].get("shuffleEnd").is_none());
    w.message(1, &shuffle);
    walk(&mut w, 1, 1, 0, 1);
    assert_eq!(w.players[&1].emote, "");
    w.message(1, &shuffle);
    w.message(1, &json!({"t":"emote","emote":"cancel"}));
    assert_eq!(w.players[&1].emote, "");
    w.tick = 80 * HZ;
    w.message(1, &shuffle);
    w.message(2, &json!({"t":"emote","emote":"dance"}));
    assert_eq!(coins(&w, 1), 18);
    assert_eq!(coins(&w, 2), 20);
}

#[test]
fn arcade_timing_occupancy_emotes_and_seat_limit() {
    let mut w = world();
    set(&mut w, 1, 6, 1, 240, 185);
    press(&mut w, 1, "action");
    assert_eq!(w.snapshot(1)["arcade"]["active"], true);
    press(&mut w, 1, "action");
    assert_eq!(coins(&w, 1), 15);
    press(&mut w, 1, "action");
    let (start, target) = w.players[&1].game.unwrap();
    let until = start + (target * 36.).round() as u64 - w.tick;
    ticks(&mut w, until);
    press(&mut w, 1, "action");
    assert_eq!(coins(&w, 1), 20);
    assert!(whole(&w.snapshot(1)["arcade"]["best"]).unwrap() >= 98);
    press(&mut w, 1, "action");
    ticks(&mut w, 8 * HZ);
    assert_eq!(w.snapshot(1)["arcade"]["active"], false);
    w.join(3, Value::Null, "Visitor".into(), Value::Null);
    for id in 1..=3 {
        set(&mut w, id, 6, -1, 720, 260);
        press(&mut w, id, "action");
    }
    assert_eq!(pos(&w, 1).x, 710.);
    assert_eq!(pos(&w, 2).x, 730.);
    assert_ne!(w.players[&3].emote, "sit");
    for e in [
        "wave", "cheer", "point", "sit", "shrug", "laugh", "dance", "umbrella",
    ] {
        w.message(1, &json!({"t":"emote","emote":e}));
        assert_eq!(w.snapshot(2)["players"][0]["emote"], e);
        walk(&mut w, 1, 0, -1, 1);
        assert_eq!(
            w.players[&1].emote,
            if e == "umbrella" { "umbrella" } else { "" }
        );
    }
    w.message(1, &json!({"t":"emote","emote":"cancel"}));
    w.message(1, &json!({"t":"emote","emote":"five"}));
    assert_eq!(w.players[&1].emote, "");
}
