# Firefly Glade

A team mini game on Harbor Exchange, the calm middle island of the bigger map. No wave reaches it.

- Step on the green pad by the glass jar. After 6 seconds everyone on the pad plays as one team.
- Fireflies hover over glowing rings. Walk into a ring to catch one, and another appears somewhere else.
- Each level lasts 20 seconds and asks for a few more fireflies than the last. More friends means a higher goal, but less than double for two.
- Walking off the island leaves the team. The others play on.
- No rewards, only a best level for each visit and for the server. It never adds to rescues, tokens or the lighthouse.

Rules: `src/shared/FireflyGlade.luau`. Server: `src/server/FireflyGlade.server.luau`, which believes only `AcceptedMovementEvidence` through `DeckWatch`, now with a map zone. Looks: `src/client/FireflyGlade.client.luau`. Nature keeps clear of the pad and the fireflies in `OuterLife.client.luau`.

Without `MapExpansionPolicy` in the tree the game quits quietly. Simulated solo runs at walking pace finish 3 to 4 levels, and two friends about 6. Nobody has played it in Studio yet.

Tests: `tests/firefly_glade.luau`, `tools/sim/firefly_glade.luau`.
