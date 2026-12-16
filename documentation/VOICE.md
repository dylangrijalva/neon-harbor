# Nearby voice on macOS

Voice starts off on each launch and turns off when you leave a session. Open **Esc → Nearby voice** and press **Enter** to opt in. macOS may ask for microphone access. If you decline, you can still listen, type and use emotes. In System Settings, choose **Privacy & Security → Microphone** to change access. A development run can appear under the GameMaker runner or the application that launched it.

Hold **V** while exploring to talk. Release it to close the microphone. The game shows **MIC LIVE** during capture and the names of nearby speakers while receiving their audio. Opening a menu, losing focus, disconnecting or changing rooms also closes capture. To speak again, press V again.

Press **Tab**, choose a traveler and use **Left / Right** to set their volume in 10% increments. **M** mutes their text and voice. **B** blocks interactions including voice. Use the same key to clear a mute or block. Volume changes are local to the running client. The server saves mute and block preferences.

## Transport and privacy

The client sends audio only to the server selected for this game. Use a trusted host. The host relays the audio and can access it. The supplied server keeps voice out of saved progress and chat history. This is live PCM with no end-to-end encryption. Plain WebSockets on the local network are unencrypted. Use the secure WebSocket endpoint for a remote connection.

Both peers must send a protocol v1 `listen` message with `enabled` set to true. Protocol v1 `voice` messages carry a `data` field with 640 bytes of signed 16-bit little-endian PCM as 856 standard Base64 characters. One 20 ms frame contains 320 samples at 16 kHz, mono. Each active sender uses about 43 kB/s before JSON and transport overhead. The server accepts up to 60 frames a second and supplies the speaker ID and a gain from 0 to 1. It checks the session, district, room, floor and block settings. Gain is full through 48 pixels and falls to zero by 240 pixels. The receiving client checks the local roster again and applies the listener's gain setting.

Each speaker gets a bounded queue with three frames of startup buffering and space for ten frames. Playback callbacks return buffers to the pool. Muting, leaving a room, switching voice off or going silent releases playback resources. Late packets do not reopen a microphone. The game does not create audio recordings.

## Native implementation

- `tools/voice_probe.rs` exports a C ABI permission check and a gate that requires the authorized status, explicit opt-in and push-to-talk. `tools/voice_permission.m` requests access only after the player selects voice. The [Apple capture authorization guide](https://developer.apple.com/documentation/avfoundation/requesting-authorization-to-capture-and-save-media) covers the usage description and audio input entitlement.
- `tools/voice_resources.py` compiles the bridge for the build machine's native architecture and registers `datafiles/libnhvoice.dylib` as an included file. Run `.venv/bin/python tools/resources.py` on an Apple Silicon Mac with the Rust toolchain and Xcode command line tools installed, then run `bash tools/build.sh`. The game loads the library through [GameMaker external_define](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/OS_And_Compiler/external_define.htm). The development runner inspected here has the audio input entitlement and a microphone usage description. A separately signed app needs its own permission configuration and testing.
- `scripts/scr_voice_chat/scr_voice_chat.gml` owns talk state, packetization, playback, per-player settings and speaker indicators. GameMaker's [recording callback](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Asset_Management/Audio/Audio_Buffers/audio_start_recording.htm) is event 73. The [playback queue](https://manual.gamemaker.io/monthly/en/GameMaker_Language/GML_Reference/Asset_Management/Audio/Audio_Buffers/audio_create_play_queue.htm) uses event 74. Recorder 0 must advertise mono signed 16-bit audio at 16 kHz. If the device is missing or incompatible, the player stays in listen-only mode.
- `server-rs/src/social.rs` routes voice using authoritative positions. The server ignores client claims about the speaker's identity and distance.

## Reproduce the checks

Run from the project root on macOS with the GameMaker LTS 2026 runtime. Rebuild Rust first so the test uses the current executable.

```sh
cargo build --release --locked --manifest-path server-rs/Cargo.toml
.venv/bin/python tests/audio_voice.py
.venv/bin/python tests/audio_peers.py
.venv/bin/python tests/audio_native.py
.venv/bin/python tests/audio.py
```

The automated checks use temporary GameMaker projects. They play quiet synthetic audio and never enable a microphone. The peer test runs two Mac Runner processes and binds a Rust server to an ephemeral loopback port with an in-memory database.

| Check | Observed result on the development Mac |
| --- | --- |
| Native bridge and playback | GameMaker 2026.1.1.30 loaded the arm64 Rust library. AVFoundation reported authorized. Two recorder sources were visible and the first advertised 16 kHz mono signed 16-bit audio. All 24 permission and push-to-talk combinations passed. A 24-frame synthesized queue played. |
| Denied permission | A test-only native function returned the denied status to both clients. The production toggle and talk handlers stayed in listen-only mode. The actual Mac permission database was unchanged. |
| Paired clients | Generated PCM crossed the Rust relay. The listener verified playback, queue recycling, local volume mute and restore, server mute and clear, distance attenuation and silence across the station entrance. The speaker retained the outdoor ambience and the listener switched to the interior bed. |
| One authorized microphone check | Two isolated native GameMaker windows on this Mac used a private loopback server. A scripted V hold triggered the talk handler for less than one second. All 42 transmitted frames reached the receiver, whose native queue reported playback and buffer recycling. Key release closed capture. No microphone audio was saved. This one-time check is separate from the automated tests. |
| Environment mixer | Native playback gains during a half drizzle-to-heavy transition at 40% ambience measured 0.19 outside, 0.03 in a ground-floor room and 0.06 upstairs. The mixer test also checked the synthesized shop bell, fog, storm timing, crossfades and cue separation. |

The development tests establish native playback state and routing. They do not measure speech intelligibility, echo cancellation, physical speaker output, or a real first-run macOS denial. Remote voice over the internet and distribution signing have not been verified. The one-time mic check preceded a final extra held-key check and stale-room queue guard. The subsequent two-client run used synthetic PCM.
