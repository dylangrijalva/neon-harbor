//! Harbor coins stay with a profile across rooms. Only the simulation can post
//! a payment. Recent receipts are returned on demand, never in public actors.
use super::{Id, Player, TREASURES, Value, World, json, whole};

pub(super) const STARTING_COINS: i64 = 15;
pub(super) const FIND_PRICE: i64 = 5;
pub(super) const BAG_CAPACITY: usize = 24;
const RECEIPTS: usize = 6;
// GameMaker serializes numbers as doubles. Don't let a one-coin change vanish.
const MAX_BALANCE: i64 = (1 << 53) - 1;

#[derive(Clone, Copy)]
pub(super) struct Reward {
    label: &'static str,
    coins: i64,
}

impl Reward {
    const fn new(label: &'static str, coins: i64) -> Self {
        Self { label, coins }
    }
    pub const FIND: Self = Self::new("Street find", 2);
    pub const SECRET: Self = Self::new("Secret relay", 8);
    pub const SONG: Self = Self::new("Station song", 9);
    pub const PLAQUE: Self = Self::new("Plaque", 8);
    pub const STORY: Self = Self::new("Keepsake", 4);
    pub const ARCADE: Self = Self::new("Pulse cabinet", 5);
    pub const CREW: Self = Self::new("Tide Choir", 8);
    pub const ADMIRAL: Self = Self::new("Lantern Admiral", 14);
    pub const EMPEROR: Self = Self::new("Sea Emperor", 22);
    pub const CORE: Self = Self::new("Eight lights", 24);
    pub const RELAY: Self = Self::new("Relay", 6);
    pub const RELAY_DUET: Self = Self::new("Relay duet", 12);
    pub const DELIVERY: Self = Self::new("Delivery", 12);
    pub const TEAM_DELIVERY: Self = Self::new("Team delivery", 18);
    pub const DANCE: Self = Self::new("Lantern dance", 3);
    pub const DUET: Self = Self::new("Festival duet", 5);
}

#[derive(Clone, Copy)]
pub(super) enum ItemUse {
    Meal(&'static str),
    Wear(usize),
    Gesture(&'static str),
}

impl ItemUse {
    pub fn gesture(self) -> &'static str {
        match self {
            Self::Meal(name) | Self::Gesture(name) => name,
            Self::Wear(_) => "wave",
        }
    }
}

// Each counter has a quick purchase (F) and a second offer in its E menu.
// One product definition sets the price at every location that stocks it.
#[derive(Clone, Copy)]
pub(super) struct Product {
    pub name: &'static str,
    pub price: i64,
    pub action: ItemUse,
}

impl Product {
    const fn new(name: &'static str, price: i64, action: ItemUse) -> Self {
        Self {
            name,
            price,
            action,
        }
    }
    pub fn owned(self, player: &Player) -> bool {
        !matches!(self.action, ItemUse::Meal(_)) && player.has("items", self.name)
    }
}

const BOWL: Product = Product::new("Miso bowl", 4, ItemUse::Meal("eat"));
const CAP: Product = Product::new("Copper cap", 20, ItemUse::Wear(8));
const TEA: Product = Product::new("Mint tea", 3, ItemUse::Meal("drink"));
const APPLE: Product = Product::new("Star apple", 2, ItemUse::Meal("eat"));
const BELL: Product = Product::new("Brass bell", 6, ItemUse::Gesture("wave"));
const FLOWER: Product = Product::new("Indigo flower", 10, ItemUse::Wear(9));
const ATLAS: Product = Product::new("Sky atlas", 5, ItemUse::Gesture("phone"));
const CATALOGUE: [Product; 7] = [BOWL, CAP, TEA, APPLE, BELL, FLOWER, ATLAS];

pub(super) fn cosmetic_slots() -> impl Iterator<Item = (usize, &'static str)> {
    CATALOGUE.into_iter().filter_map(|item| match item.action {
        ItemUse::Wear(slot) => Some((slot, item.name)),
        _ => None,
    })
}

pub(super) fn stock(kind: &str) -> Option<[Product; 2]> {
    Some(match kind {
        "ramen" => [BOWL, TEA],
        "shop" => [CAP, APPLE],
        "cafe" => [TEA, BOWL],
        "greenhouse" => [APPLE, FLOWER],
        "workshop" => [BELL, CAP],
        "laundry" => [FLOWER, BELL],
        "library" => [ATLAS, TEA],
        _ => return None,
    })
}

pub(super) fn product(item: &str) -> Option<Product> {
    CATALOGUE.into_iter().find(|offer| offer.name == item)
}

pub(super) fn restore_wallet(data: &mut Value) {
    let coins = whole(&data["coins"]).unwrap_or(0).clamp(0, MAX_BALANCE);
    data["coins"] = json!(coins);
    if let Some(entries) = data["receipts"].as_array_mut() {
        entries.truncate(RECEIPTS);
        entries.retain(|entry| {
            entry["label"]
                .as_str()
                .is_some_and(|s| s.len() <= 32 && s.is_ascii())
                && whole(&entry["delta"]).is_some_and(|amount| amount != 0)
                && matches!(whole(&entry["balance"]), Some(0..=MAX_BALANCE))
        });
    } else {
        data["receipts"] = json!([]);
    }
}

impl Player {
    fn balance(&self) -> i64 {
        self.data["coins"].as_i64().expect("normalized wallet")
    }

    /// Caller has validated bag capacity, funds and product ownership. The
    /// inventory and receipt are saved in the very same profile checkpoint.
    fn transfer(&mut self, label: &str, delta: i64) {
        let balance = self.balance() + delta;
        assert!((0..=MAX_BALANCE).contains(&balance));
        self.data["coins"] = json!(balance);
        let entries = self.data["receipts"]
            .as_array_mut()
            .expect("normalized receipts");
        entries.insert(0, json!({"label":label, "delta":delta, "balance":balance}));
        entries.truncate(RECEIPTS);
        self.dirty = true;
    }

    pub(super) fn available_payout(&self, reward: Reward) -> i64 {
        reward.coins.min(MAX_BALANCE - self.balance())
    }

    pub(super) fn earn(&mut self, reward: Reward) -> i64 {
        let amount = self.available_payout(reward);
        if amount > 0 {
            self.transfer(reward.label, amount);
        }
        amount
    }

    pub(super) fn buy(&mut self, offer: Product) -> Result<(), String> {
        if self.balance() < offer.price {
            return Err(format!("Need {} more coins.", offer.price - self.balance()));
        }
        let items = self.data["items"].as_array_mut().unwrap();
        if items.len() >= BAG_CAPACITY {
            return Err("Bag full. Sell your finds.".into());
        }
        items.push(json!(offer.name));
        if matches!(offer.action, ItemUse::Wear(_)) && !self.has("unlocked", offer.name) {
            self.data["unlocked"]
                .as_array_mut()
                .unwrap()
                .push(json!(offer.name));
        }
        self.transfer(offer.name, -offer.price);
        Ok(())
    }

    pub(super) fn sell_finds(&mut self) -> Result<i64, &'static str> {
        let is_find = |item: &Value| TREASURES.contains(&item.as_str().unwrap_or(""));
        let items = self.data["items"].as_array().unwrap();
        let total = items.iter().filter(|i| is_find(i)).count() as i64 * FIND_PRICE;
        if total == 0 {
            return Err("Find glints in the street first.");
        }
        if total > MAX_BALANCE - self.balance() {
            return Err("Wallet full. Spend some coins first.");
        }
        self.data["items"]
            .as_array_mut()
            .unwrap()
            .retain(|i| !is_find(i));
        self.transfer("Sold finds", total);
        Ok(total)
    }
}

impl World {
    pub(super) fn send_wallet(&mut self, id: Id) {
        let profile = &self.players[&id].data;
        self.out
            .push((id, json!({"t":"wallet", "entries":profile["receipts"]})));
    }
}
