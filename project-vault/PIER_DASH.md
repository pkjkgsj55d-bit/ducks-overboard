# Pier Dash

A friendly race for one or more players on the starting harbor.

- **Start:** stand on the checkered pad on the south-west deck (-13.5, 13.5). Six seconds after the first person steps on, everyone on the pad races together. Stepping off cancels.
- **Course:** reach the line marked by the flags on Poppy, Honey, Lilac and Bluebell pier in that order (anywhere on that pier's deck counts, on either side of the flags), then return to the pad. The next flag glows and has a column of light over it.
- **Waves are real.** Being washed home adds 4 seconds, so it is never a shortcut.
- **Results:** time, place and personal best show on a small card. The sign shows the best time on this server.
- **No rewards.** It changes no ducks, XP, tokens or saves. Times last for the session.
- **Fair times:** progress comes only from movement the harbor has accepted (`DeckWatch.luau` reads `AcceptedMovementEvidence`). A flag needs two joined deck positions past its line, so jumping a wave there counts after landing. A new body, the secret obby or another map zone ends the race. There are no remotes. Without the evidence module the race stays closed.

Code: `src/shared/PierDash.luau` (rules), `src/server/PierDash.server.luau`, `src/client/PierDash.client.luau`. Tests: `tests/pier_dash.luau`, `tools/sim/pier_dash.luau`. Not seen in Roblox Studio yet.
