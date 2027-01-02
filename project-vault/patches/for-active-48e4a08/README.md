# Duck body reuse for active-testing 48e4a08

Performance only, `src/client/Ocean.luau` and one new scene. It replaces the reuse part of `for-active-0e4e2cc/0002`; the sleep, rain, hop and simple-body changes are not in here.

- Waiting ducks that go out of range, and followers that leave the flock, are parked and used again. At most 48 are kept, and all are destroyed when the script stops. The golden duck, the lagoon ducks and the portal cleanup work as before.
- Same shapes, colors, counts, motion, waves and pickups.

`duck_reuse` walks all eight harbor fields twice and counts the objects built on the second walk. Simulator numbers, not Studio memory:

| | Before | After |
|---|---|---|
| Second walk past eight fields | 15,660 | 2,016 |
| The same five-duck flock again | 183 | 8 |

What is left on the second walk includes the rescue markers and glints, which are still rebuilt.

It also checks that a reused duck has the same parts, sizes and colors, sits on the right spot, and that nothing is left behind. `check.py` passes, and so do the eight existing and new scenes that draw these ducks: `duck_reuse`, `ocean_lifecycle`, `supply_visual`, `flock_parade`, `multiplayer_supply`, `expedition_ducks`, `center_light` and `portal_loading_client`. The full suite was not rerun, and this has not been measured in Studio.

## 0002-spawn-landing.patch

Applies to active-testing `48e4a08` on its own (does not need 0001). Bug fix, no change to looks or rewards.

Roblox drops a new character in from above the SpawnLocation. `Dock.server.luau` demanded ground contact on the very first sample, so a character still falling was sent to the drop-off ring at (0,0). Now a new character above the spawn plaza or the bank gets up to 12 seconds to land, with no evidence, pickup or credit until it does. Hanging in the air and a first position anywhere else are still sent back.

New scene `spawn_landing`: drops of 0, 1, 3 and 8 studs. It fails on `48e4a08` ("dropped from 1 studs up and sent to 0,0"). With the patch, check.py passes and all 128 scenes pass. Not seen in Studio yet.
