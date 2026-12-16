# Citrus Shuffle

Press **Q**, then **9**, or click the center of either emote page. Hover over the center and press **F** to save it, then press **G** in the street to play it again. Move or press **X** to stop. On a controller, use the directional pad to select the center and confirm.

The original four-second routine uses 32 hand-set poses. Heel flicks and shoulder pops lead into a pivot, two knee lifts and a jump. The matching 120 BPM cue pairs a pulse melody with octave bass, pitched kicks and synthesized claps. The wheel preview is silent.

The Rust server sets the end tick. A late arrival joins the current pose and beat. Only the nearest audible shuffle plays, with priority for your own. Sound falls off between 36 and 220 world pixels on the same floor. **Effects** controls its level, and the background score dips during playback. Muting a player silences their cue. Blocking also hides the gesture. Both dance styles qualify for the lantern festival and share its reward cooldown.

## Verification

Run these from the project root with the current native build and Rust release binary.

```sh
cargo test --locked --manifest-path server-rs/Cargo.toml citrus_shuffle
.venv/bin/python tests/audio.py
.venv/bin/python tests/audio_native.py
bash tests/shuffle.sh
```

The two-client probe performs a duet, replays a solo from favorites, verifies remote audio and checks cancellation. It saves 64 game frames at 16 fps in `.build/check/shuffle/`. Recreate just the original WAV with `.venv/bin/python -c 'from tools.music import citrus_shuffle; citrus_shuffle()'`.
