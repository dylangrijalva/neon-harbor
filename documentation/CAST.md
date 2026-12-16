# Harbor residents

Each district has six neighbors with errands and nine new pedestrians who follow three routes per pair of blocks. Porters, vendors, diners and commuters join them on their existing shifts. The server sends the people near each player. The cast has 217 named profiles across the eight districts, including indoor and rooftop characters.

At Central Station, look for Jojo spinning a yo-yo, Ren taking photos or Reed playing guitar. Walk close and press **E** to hear a pedestrian's story. **F** takes or hands in a delivery near an errand giver, including when the musician is nearby. Reed moves into the station in heavy rain and storms. An upstairs neighbor keeps the same clothes and gestures seen on the street.

## Implementation

- `server-rs/src/world/cast.json` supplies a name, eleven wardrobe selections and a motion tuple for every person. The tuple selects a prop row, a gait from 0 to 7 and a tempo in percent. Each pedestrian also has a job and a short line.
- `server-rs/src/world/town.rs` assigns stable IDs, eases each walk to a stop and computes poses from room time. IDs −1 through −48 stay tied to the existing delivery route. The new walkers use −600 through −671. Their positions and motion tuples travel with ordinary NPC snapshots.
- `scripts/scr_resident_animation/scr_resident_animation.gml` uses interpolated travel distance for foot placement and the shared tick for blinks, breathing, weight shifts, head turns and hand movements. It combines eight gaits, individual tempos and twenty-four prop cycles. Eight canopy variations keep the legs moving in rain. Counter clipping uses the same edge as the sleeves.
- `tools/cast.py` draws the original 576 × 1536 pixel atlas. Run `.venv/bin/python tools/cast.py` from the project root before the normal resource import. There are twelve 48 × 48 cells in every row, anchored at (24, 46). Rebuild the Rust server after changing the compiled profile data.

## Checks

Run `cargo test --locked --manifest-path server-rs/Cargo.toml` for profile uniqueness, room-clock repeatability, street bounds, upstairs identity and the shared delivery route. The opening scene check in `tests/server-network.test.mjs` verifies the regular population and six to nine extra pedestrians within the initial network view. The visible camera shows a smaller area.

For a visual check, follow a walker to the end of their route, watch their feet while they turn and compare the same scene on two clients. Try the café counter and a rooftop during rain. The counter should hide the lower sprite layers and nearby umbrellas should move at different tempos.
