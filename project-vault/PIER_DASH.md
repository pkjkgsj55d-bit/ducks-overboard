# Pier Dash

A friendly race for one or more players on the starting harbor.

- **Start:** stand on the checkered pad on the south-west deck (-13.5, 13.5). Six seconds after the first person steps on, everyone on the pad races together. Stepping off cancels.
- **Course:** pass between the flags on Poppy, Honey, Lilac and Bluebell pier in that order, then return to the pad. The next flag glows and has a column of light over it.
- **Waves are real.** Being washed home adds 4 seconds, so it is never a shortcut.
- **Results:** time, place and personal best show on a small card. The sign shows the best time on this server.
- **No rewards.** It changes no ducks, XP, tokens or saves. Times last for the session.
- **Fair times:** the race keeps its own unbroken path for each racer. Moves nobody could run, and anything after them, never count until the racer is back where they were or has been set down in the middle of the harbor. Only deck-height positions pass a flag. A new body, the secret obby or another map zone ends the race. There are no remotes.

Code: `src/shared/PierDash.luau` (rules), `src/server/PierDash.server.luau`, `src/client/PierDash.client.luau`. Tests: `tests/pier_dash.luau`, `tools/sim/pier_dash.luau`. Not seen in Roblox Studio yet.
