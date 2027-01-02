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
