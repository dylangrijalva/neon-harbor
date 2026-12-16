//! Shared foot-point collision. The client predicts the same horizontal slide
//! followed by the vertical slide, in world pixels, before camera projection.
use serde::Deserialize;
use std::sync::LazyLock;

#[derive(Deserialize)]
struct Layouts {
    street: Layout,
    indoor: Layout,
    terrace: Layout,
    bellwake: Layout,
}

#[derive(Deserialize)]
#[serde(rename_all = "camelCase")]
pub(super) struct Layout {
    pub bounds: [f64; 4],
    tile_width: f64,
    tile_height: f64,
    solids: Vec<Footprint>,
}

#[derive(Deserialize)]
struct Footprint {
    col: f64,
    row: f64,
    span: f64,
    // The seat or overhang can project beyond the solid base of a tile.
    depth: f64,
}

static MAPS: LazyLock<Layouts> = LazyLock::new(|| {
    serde_json::from_str(include_str!("../../../data/tilemaps.json")).expect("valid tile layouts")
});

pub(super) fn layout(inside: i64) -> &'static Layout {
    match inside {
        -1 => &MAPS.street,
        6 => &MAPS.terrace,
        super::spar::BAY => &MAPS.bellwake,
        _ => &MAPS.indoor,
    }
}

impl Layout {
    fn blocked(&self, x: f64, y: f64) -> bool {
        self.solids.iter().any(|solid| {
            let left = solid.col * self.tile_width;
            let top = solid.row * self.tile_height;
            x >= left
                && x < left + solid.span * self.tile_width
                && y >= top
                && y < top + solid.depth
        })
    }

    // All solid bases are wider and deeper than a single sprint step.
    pub fn slide(&self, x: f64, y: f64, dx: f64, dy: f64) -> (f64, f64) {
        let [left, right, top, bottom] = self.bounds;
        let next_x = (x + dx).clamp(left, right);
        let x = if self.blocked(next_x, y) { x } else { next_x };
        let next_y = (y + dy).clamp(top, bottom);
        let y = if self.blocked(x, next_y) { y } else { next_y };
        (x, y)
    }

    // Older saves may occupy a newly solid cell. Prefer stepping toward the
    // camera, then away. Every column has a clear path to the central aisle.
    pub fn restore(&self, x: f64, y: f64) -> (f64, f64) {
        let [left, right, top, bottom] = self.bounds;
        let x = x.clamp(left, right);
        let y = y.clamp(top, bottom);
        for distance in 0..=(bottom - top).ceil() as i32 {
            for candidate in [y + f64::from(distance), y - f64::from(distance)] {
                if (top..=bottom).contains(&candidate) && !self.blocked(x, candidate) {
                    return (x, candidate);
                }
            }
        }
        unreachable!("every column must have an open tile")
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::world::{Input, Player};
    use serde_json::json;

    #[test]
    fn movement_matches_the_clients_prediction_cases() {
        #[derive(Deserialize)]
        struct Step {
            name: String,
            inside: i64,
            from: [f64; 2],
            direction: [f64; 2],
            sprint: bool,
            to: [f64; 2],
        }
        let cases: Vec<Step> =
            serde_json::from_str(include_str!("../../../data/movement-cases.json")).unwrap();
        for step in cases {
            let mut player = Player {
                data: json!({"d":crate::world::spar::HARBOR, "inside":step.inside, "x":step.from[0], "y":step.from[1]}),
                ..Default::default()
            };
            player.inputs.push_back(Input {
                seq: 1,
                dx: step.direction[0],
                dy: step.direction[1],
                sprint: step.sprint,
            });
            player.move_one();
            let pos = player.pos();
            assert_eq!(player.ack, 1);
            assert!(pos.dist(step.to[0], step.to[1]) < 1e-6, "{}", step.name);
        }
    }

    #[test]
    fn all_columns_can_escape_and_saved_positions_are_repaired() {
        for inside in [-1, 0, 6, 7, crate::world::spar::BAY] {
            let map = layout(inside);
            let [left, right, top, bottom] = map.bounds;
            for solid in &map.solids {
                assert!(solid.depth > 4. && solid.span * map.tile_width > 4.);
                let x = (solid.col * map.tile_width + 2.).max(left);
                let y = (solid.row * map.tile_height + 2.).max(top);
                assert!(map.blocked(x, y));
                let (rx, ry) = map.restore(x, y);
                assert_eq!(rx, x);
                assert!(!map.blocked(rx, ry));
                assert!((top..=bottom).contains(&ry));
            }
            // A full-width corridor connects all room entrances.
            let aisle = if inside == -1 { 218. } else { 180. };
            for x in left as i32..=right as i32 {
                assert!(!map.blocked(f64::from(x), aisle));
            }
        }
        let mut world = crate::world::World::new([false; 8], 0);
        world.join(
            1,
            json!({"inside": -1, "x": 720, "y": 263}),
            "Mica".into(),
            serde_json::Value::Null,
        );
        let pos = world.players[&1].pos();
        assert_eq!((pos.x, pos.y), (720., 268.));
    }
}
