# Firefly Glade

A team mini game on Harbor Exchange, the calm middle island of the bigger map. No wave reaches it.

- Step on the green pad by the glass jar. After 6 seconds everyone on the pad plays as one team.
- Fireflies hover over glowing rings. Walk into a ring to catch one, and another appears somewhere else.
- Each level lasts 20 seconds and asks for a few more fireflies than the last. More friends means a higher goal, but less than double for two.
- Walking off the island leaves the team. The others play on.
- Best level is tracked for each visit and for the server. In the consolidated practice build, completing a new high-water level earns 3 pet tokens per level, up to 36 total via the existing reward ledger. Only current accepted dry-deck participants who caught at least one firefly during that completed level qualify. Idle, noncontributing or departed peers do not receive rewards. No physical rescues, credited ducks, XP or lighthouse progress are granted.

Rules: `src/shared/FireflyGlade.luau`. Server: `src/server/FireflyGlade.server.luau`, which believes only `AcceptedMovementEvidence` through `DeckWatch`, now with a map zone. Looks: `src/client/FireflyGlade.client.luau`. Nature keeps clear of the pad and the fireflies in `OuterLife.client.luau`.

Refitted to the current 702-site Grand Rescue Coast; actual physical ring footprints and current authored static/moving nature clearance are checked. Real accepted movement simulation through the pickup-free ferry completes solo level4/49 catches and two-player level8/106+92 catches (seed1), and denies unsupported warps, removes only the player who leaves by ferry, and preserves all rescue/credit/token/XP totals when the test intentionally omits the Rewards adapter. The integrated reward fixture proves exact solo level4/12 tokens, idle enrolled peer denied despite level2 completion, unpaid prior contributor departed through the ferry before another player completes two levels and receives zero, and active team level6/18 tokens each; physical rescue/credits/XP unchanged. Native Studio play/FPS remain unverified.

Tests: `tests/firefly_glade.luau`, `tools/sim/firefly_glade.luau` (no adapter), `tools/sim/firefly_glade_rewards.luau` (actual current reward adapter).
