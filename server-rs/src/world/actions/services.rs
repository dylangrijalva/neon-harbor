//! Commerce, shared meals, cosmetics and the station pulse cabinet.
use super::*;
const STOCK: [(&str, &str, i64, &str); 7] = [
    ("ramen", "Miso bowl", 4, "eat"),
    ("shop", "Copper cap", 20, "wear"),
    ("cafe", "Mint tea", 3, "drink"),
    ("greenhouse", "Star apple", 2, "eat"),
    ("workshop", "Brass bell", 6, "wave"),
    ("laundry", "Indigo flower", 10, "wear"),
    ("library", "Sky atlas", 5, "phone"),
];
pub(super) fn labels(values: &[&str]) -> Vec<String> {
    values.iter().map(|v| v.to_string()).collect()
}
pub(super) fn greeting(k: &str) -> &'static str {
    match k {
        "station" => "The line follows the old power cable. Which way are you headed?",
        "ramen" => "The soup has been simmering since the first train. Want a bowl?",
        "shop" => "The copper in these caps came from the old turbine winding.",
        "apartment" => "Come in. You can hear the ferry bells from the window.",
        "laundry" => "An indigo flower turned up in the rinse again. It suits you.",
        "cafe" => "The mint comes from a little garden above the ticket hall.",
        "greenhouse" => "Star apples only ripen when the relay hums. Try one.",
        "workshop" => "Ring this little bell and listen for the echo under the street.",
        "library" => "The roof paths are hard to see from down here. Take an atlas.",
        "hotel" => "The last room overlooks the harbor. Stay for a little while.",
        "hidden" => "There is an old shift log tucked inside the control cabinet.",
        _ => "Catch the moving line in the gold band with F. Five coins if you can!",
    }
}
pub(super) fn options(p: Pos) -> Vec<String> {
    if p.inside >= 7 {
        return labels(&["Read the story", "Share a meal", "Sit together"]);
    }
    let k = kind(p.d, p.door());
    if let Some(&(_, item, price, _)) = STOCK.iter().find(|s| s.0 == k) {
        return labels(&[
            &format!("Buy {item} / {price}"),
            "Sell finds",
            "Share a meal",
        ]);
    }
    labels(match k {
        "arcade" => &["Play pulse", "Sell finds"][..],
        "station" => &["Next district", "Previous district", "Sell finds"],
        "hidden" => &["Read the log", "Sell finds"],
        "apartment" => &["Sit together", "Share a meal", "Sleep"],
        "hotel" => &["Sleep", "Share a meal"],
        _ => &["Sit together", "Share a meal"],
    })
}

impl World {
    pub(in crate::world) fn use_item(&mut self, id: Id, item: &str) {
        let c = self.person(id);
        let Some(i) = c.data["items"]
            .as_array()
            .unwrap()
            .iter()
            .position(|v| v == item)
        else {
            return;
        };
        if item == "Core prism" {
            self.gesture(id, "wave");
            let text = format!(
                "{} recalls all eight lights.",
                self.players[&id].data["name"].as_str().unwrap()
            );
            for who in self.nearby(id, f64::INFINITY).into_iter().chain([id]) {
                self.notice(who, &text);
            }
            return;
        }
        let Some(&(_, _, _, action)) = STOCK.iter().find(|s| s.1 == item) else {
            return self.notice(id, "Sell this at a counter.");
        };
        if action == "wear" {
            c.data["look"][if item == "Copper cap" { 8 } else { 9 }] = json!(5);
        }
        if matches!(action, "eat" | "drink") {
            c.data["items"].as_array_mut().unwrap().remove(i);
        }
        c.dirty = true;
        self.gesture(id, if action == "wear" { "wave" } else { action });
        self.notice(
            id,
            format!(
                "{item}{}",
                if action == "wear" { " equipped!" } else { "!" }
            ),
        );
    }
    pub(super) fn share(&mut self, id: Id) {
        let peers = self.nearby(id, 112.);
        let c = &self.players[&id];
        let meal = c.data["items"]
            .as_array()
            .unwrap()
            .iter()
            .filter_map(Value::as_str)
            .find(|i| matches!(*i, "Miso bowl" | "Mint tea" | "Star apple"))
            .map(String::from);
        let Some(meal) = meal.filter(|_| !peers.is_empty()) else {
            return self.notice(id, "Bring food and a friend nearby.");
        };
        let name = c.data["name"].as_str().unwrap().to_string();
        self.use_item(id, &meal);
        for peer in peers {
            self.gesture(peer, if meal == "Mint tea" { "drink" } else { "eat" });
            self.notice(peer, format!("{name} shared {meal}!"));
        }
        self.notice(id, format!("Shared {meal}!"));
    }
    pub(super) fn counter(&mut self, id: Id, label: &str) {
        let p = self.players[&id].pos();
        match label {
            "Sell finds" => {
                let c = self.person(id);
                let items = c.data["items"].as_array_mut().unwrap();
                let before = items.len();
                items.retain(|i| !TREASURES.contains(&i.as_str().unwrap_or("")));
                let total = (before - items.len()) as i64 * 5;
                if total == 0 {
                    return self.notice(id, "Find glints in the street first.");
                }
                c.give(total);
                self.notice(id, format!("Sold finds for {total}"));
            }
            "Share a meal" => return self.share(id),
            "Next district" => return self.board(id, (p.d + 1) % 8),
            "Previous district" => return self.board(id, (p.d + 7) % 8),
            "Play pulse" => return self.play(id),
            "Read the log" => return self.notice(id, "Core log: the harbor runs on tides."),
            "Read the story" => return self.inspect(id, p),
            "Sleep" => return self.gesture(id, "sleep"),
            "Sit together" => return self.gesture(id, "sit"),
            _ => {
                let Some(&(_, item, cost, action)) =
                    STOCK.iter().find(|s| s.0 == kind(p.d, p.door()))
                else {
                    return;
                };
                let c = self.person(id);
                if action == "wear" && c.has("unlocked", item) {
                    return self.use_item(id, item);
                }
                let coins = whole(&c.data["coins"]).unwrap_or(0);
                if coins < cost {
                    return self.notice(id, format!("Need {} more coins.", cost - coins));
                }
                if c.data["items"].as_array().unwrap().len() >= 24 {
                    return self.notice(id, "Bag full. Sell your finds.");
                }
                c.data["items"].as_array_mut().unwrap().push(json!(item));
                c.give(-cost);
                if action == "wear" {
                    c.data["unlocked"].as_array_mut().unwrap().push(json!(item));
                    return self.use_item(id, item);
                }
                self.notice(id, format!("{item} added!"));
            }
        }
        self.gesture(id, "interact");
    }
    fn play(&mut self, id: Id) {
        let now = self.tick;
        let c = self.person(id);
        if c.game.is_none() {
            let target = 0.24 + ((now.wrapping_mul(73) ^ id as u64) % 521) as f64 / 1000.;
            c.game = Some((now, target));
            return self.notice(id, "Pulse! Tap F inside the target.");
        }
        let a = arcade(c, now);
        c.game = None;
        let error = (a["marker"].as_f64().unwrap() - a["target"].as_f64().unwrap()).abs();
        if error > 0.13 {
            return self.notice(id, "Missed! F to retry.");
        }
        let score = ((1. - error) * 100.).round() as i64;
        c.data["best"] = json!(whole(&c.data["best"]).unwrap_or(0).max(score));
        c.give(5);
        let name = c.data["name"].as_str().unwrap().to_string();
        self.gesture(id, "dance");
        self.notice(id, format!("Pulse {score}! +5 coins"));
        for peer in self.nearby(id, 480.) {
            self.notice(peer, format!("{name} scored {score}!"));
        }
    }
}
