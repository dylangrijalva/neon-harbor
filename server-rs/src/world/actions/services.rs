//! Commerce, shared meals, cosmetics and the station pulse cabinet.
use super::*;
use economy::{FIND_PRICE, ItemUse, Product, product, stock};

/// A displayed label is never parsed as a command. E and F use the same
/// ordered list, with the quick action first for existing clients.
#[derive(Clone, Copy)]
pub(super) enum ServiceAction {
    Offer(Product),
    Sell,
    Share,
    Next,
    Previous,
    Play,
    Log,
    Story,
    Sleep,
    Sit,
}

impl ServiceAction {
    pub(super) fn label(self, player: &Player) -> String {
        match self {
            Self::Offer(item) if item.owned(player) => {
                let verb = if matches!(item.action, ItemUse::Wear(_)) {
                    "Equip"
                } else {
                    "Use"
                };
                format!("{verb} {} / owned", item.name)
            }
            Self::Offer(item) => format!("Buy {} / {}", item.name, item.price),
            Self::Sell => format!("Sell all finds / {FIND_PRICE} each"),
            Self::Share => "Share a meal".into(),
            Self::Next => "Next district".into(),
            Self::Previous => "Previous district".into(),
            Self::Play => "Play pulse".into(),
            Self::Log => "Read the log".into(),
            Self::Story => "Read the story".into(),
            Self::Sleep => "Sleep".into(),
            Self::Sit => "Sit together".into(),
        }
    }
}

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
        _ => "Catch the moving line in the gold band with F to earn coins!",
    }
}
pub(super) fn options(p: Pos) -> Vec<ServiceAction> {
    use ServiceAction::*;
    if p.inside >= 7 {
        return vec![Story, Share, Sit];
    }
    let k = kind(p.d, p.door());
    if let Some([main, extra]) = stock(k) {
        // Keep sell/share at their original indices for protocol v1.
        return vec![Offer(main), Sell, Share, Offer(extra)];
    }
    match k {
        "arcade" => vec![Play, Sell],
        "station" => vec![Next, Previous, Sell],
        "hidden" => vec![Log, Sell],
        "apartment" => vec![Sit, Share, Sleep],
        "hotel" => vec![Sleep, Share],
        _ => vec![Sit, Share],
    }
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
        let Some(Product { action, .. }) = product(item) else {
            return self.notice(id, "Sell this at a counter.");
        };
        let message = match action {
            ItemUse::Wear(slot) => {
                c.data["look"][slot] = json!(5);
                c.dirty = true;
                format!("{item} equipped!")
            }
            ItemUse::Meal(_) => {
                c.data["items"].as_array_mut().unwrap().remove(i);
                c.dirty = true;
                format!("{item}!")
            }
            ItemUse::Gesture(_) => format!("{item}!"),
        };
        self.gesture(id, action.gesture());
        self.notice(id, message);
    }
    pub(super) fn share(&mut self, id: Id) {
        let peers = self.nearby(id, 112.);
        let c = &self.players[&id];
        let meal = c.data["items"]
            .as_array()
            .unwrap()
            .iter()
            .filter_map(Value::as_str)
            .filter_map(product)
            .find(|offer| matches!(offer.action, ItemUse::Meal(_)));
        let Some(meal) = meal.filter(|_| !peers.is_empty()) else {
            return self.notice(id, "Bring food and a friend nearby.");
        };
        let name = c.data["name"].as_str().unwrap().to_string();
        self.use_item(id, meal.name);
        for peer in peers {
            self.gesture(peer, meal.action.gesture());
            self.notice(peer, format!("{name} shared {}!", meal.name));
        }
        self.notice(id, format!("Shared {}!", meal.name));
    }
    pub(super) fn counter(&mut self, id: Id, choice: ServiceAction) {
        use ServiceAction::*;
        let p = self.players[&id].pos();
        match choice {
            Sell => match self.person(id).sell_finds() {
                Ok(total) => self.notice(id, format!("Sold finds! +{total} coins")),
                Err(message) => return self.notice(id, message),
            },
            Share => return self.share(id),
            Next => return self.board(id, (p.d + 1) % 8),
            Previous => return self.board(id, (p.d + 7) % 8),
            Play => return self.play(id),
            Log => return self.notice(id, "Core log: the harbor runs on tides."),
            Story => return self.inspect(id, p),
            Sleep => return self.gesture(id, "sleep"),
            Sit => return self.gesture(id, "sit"),
            Offer(item) => {
                let player = self.person(id);
                if item.owned(player) {
                    return self.use_item(id, item.name);
                }
                if let Err(message) = player.buy(item) {
                    return self.notice(id, message);
                }
                if matches!(item.action, ItemUse::Wear(_)) {
                    return self.use_item(id, item.name);
                }
                self.notice(id, format!("{} added! -{} coins", item.name, item.price));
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
        let payout = c.earn(Reward::ARCADE);
        let name = c.data["name"].as_str().unwrap().to_string();
        self.gesture(id, "dance");
        self.notice(id, format!("Pulse {score}! +{payout} coins"));
        for peer in self.nearby(id, 480.) {
            self.notice(peer, format!("{name} scored {score}!"));
        }
    }
}
