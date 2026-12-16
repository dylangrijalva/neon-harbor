# Working on Neon Harbor

Read [DEVELOPING.md](DEVELOPING.md) for build commands, ownership boundaries and editing recipes. For player behavior, see [the play guide](documentation/PLAY.md).

<!-- codebase-memory-mcp:start -->
For structural codebase exploration, use the installed `codebase-memory` skill.
<!-- codebase-memory-mcp:end -->

## Source boundaries

- The native GameMaker project is the client. Keep the Rust service authoritative for movement, inventory, permissions, relationships and rewards. The Node game simulation in `server/` is retained for migration fixtures.
- Use the existing controller events for orchestration. Put feature logic in named functions in `scripts/scr_*/`. Avoid adding gameplay to the launcher, marketing page or automated probes.
- Edit source art, generators and JSON before running `npm run resources`. The importer owns the GameMaker sprite and sound copies, generated data script, and resource declarations. Close the IDE first and inspect the diff before committing.
- Keep `art/palette.hex` authoritative. Preserve hard pixel boundaries, door thresholds, and the 480 × 270 internal surface. Run the palette and native checks after changing rendering.
- Keep the marketing site independent. Its API must serve only `marketing/public` plus the private per-browser wishlist endpoints. Use temporary SQLite files for tests.

## Review checklist

1. Keep changes focused and preserve any work already in progress. Update the relevant player and developer docs when controls, messages, or build steps change.
2. Use readable names, explicit units and small functions. Explain invariants and timing decisions in comments. Keep generated resources separate from handwritten logic.
3. Run `npm run lint:gml`, `npm test` and any relevant native or browser probes. State exactly which checks ran and why any were skipped. Inspect on-screen behavior after visual changes.
4. Keep the microphone off unless a player opts in. For automated voice checks use synthetic audio. Never include private chat, live audio, addresses, tokens, database files, local profiles or GameMaker installation files in a commit.
5. Before a release, rebuild the client and service, bundle them together, verify the extracted app, and check checksums. Keep platform credentials and signing identities outside the repository.
