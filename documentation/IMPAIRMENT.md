# Delayed and missing world updates

Run `bash tests/impairment.sh` at the project root after `npm ci`. The script builds the locked Rust release server, starts an isolated room with in-memory SQLite and runs two independent WebSocket peers against a loopback proxy. Both listeners use the local machine. The script selects ephemeral ports and stops the processes on completion. It requires Node.js 24, Cargo and the project dependencies. It does not change macOS networking.

## What the proxy does

Each application message waits 65 ms before forwarding in each direction. On each connection, the proxy discards every tenth input and every tenth server state, counted separately. It preserves message order, binary or text encoding, and the GameMaker trailing NUL. Join, chat, emote, application ping and other control messages incur the delay and stay reliable. WebSocket protocol control frames terminate at the proxy.

This simulates missing game updates. WebSocket normally runs over reliable TCP, where a dropped IP packet might cause retransmission and stall later messages. The experiment does not reproduce IP loss, congestion, limited bandwidth or retransmission. The proxy binds only to loopback and prints aggregate counts without logging message content or login tokens.

## Native client use

Start a Rust server first. With a server on port 8787, run this in a separate terminal.

```sh
node tests/impairment.mjs --port 8899 --upstream ws://127.0.0.1:8787/ws
```

Join the same room from two Mac clients using address `127.0.0.1` and port `8899`. A port of zero selects an ephemeral listener and prints its port. The optional `--delay` flag sets one-way milliseconds. The optional `--every` flag sets the discard interval. Use zero to disable discards. Stop the proxy with Control-C for counts. Connections includes reconnects. Bytes count application payloads scheduled for forwarding, excluding discarded updates and transport overhead.

## Recorded automated result

In a 5.57-second run, one peer joined a private room already occupied by the other. Nearby Unicode chat, session chat and the partner high-five reached their intended recipients. The clients walked in opposite directions from the station, stopped at x=480 and x=960, then met in the same terrace. Both reached (240,150) after 77 delivered movement commands each. The server acknowledged sequence 85. After one client terminated its socket and rejoined with its saved token, it retained its ID, position, one restored light and 27 coins. Pressing the relay again gave no duplicate payout.

| Measurement | Observed |
|---|---:|
| Concurrent peers | 2 |
| Connections including reconnect | 3 |
| Input updates discarded | 16 of 170 |
| State updates discarded | 14 of 157 |
| Application round trips | 34 |
| Median round trip | 133.47 ms |
| 95th percentile round trip | 135.58 ms |
| Largest state gap | 4 simulation ticks, about 133 ms |
| Upstream payload scheduled | 9,269 bytes |
| Downstream payload scheduled | 319,056 bytes |

The automated run exercises Rust authority, routing and reconnection with protocol clients. It does not measure the Mac renderer, visual prediction quality or frame rate. Snapshot counts and timings vary with the host scheduler.
