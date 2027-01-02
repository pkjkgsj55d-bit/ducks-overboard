# Lantern Echo

The first mini game of our own. Four paper lanterns on the harbor deck light up in a pattern. The player walks it back over the tiles, and the pattern grows by one each round. **Not yet seen or heard in Roblox Studio.**

- **Start:** stand on the pale middle tile for a moment. One player at a time.
- **Ends on:** a wrong tile, eight seconds without a step, or walking eight studs away. After a game, step off the middle before playing again.
- **Fair to everyone:** each lantern has its own color, stripe count and note.
- **Calm by design:** no countdown on screen, no penalty, and it never uses the same lantern twice in a row.
- **Rewards:** only a personal best that lasts for the visit (`EchoBest`). No ducks, tokens, gems or XP.
- **Safe spot:** every tile is inside the wave-free harbor. Waves, ducks and the obby are unaffected.

The server reads positions itself and there are no remotes. Rules are in `src/shared/LanternEcho.luau`, checked by `tests/lantern_echo.luau` and `python tools/sim/run.py lantern_echo`. To move it, change `Center` there. The test fails if a tile leaves the safe zone.

Steps count only from movement the harbor has accepted (`DeckWatch.luau` reads `AcceptedMovementEvidence`). Without that module the game stays closed.
