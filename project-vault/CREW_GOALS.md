# Crew goals • reasons to take the next trip

Proposal for integration review, 31 Dec 2026 UTC. Built on `b66f353`. **Not yet played in Roblox Studio.** Nothing here is evidence that players stay longer. That needs the playtest gate in [PLAYTEST](testing/PLAYTEST.md).

## The case against our own game

| Weakness in 0.1.1 | Why a player leaves | Answer in this build |
|---|---|---|
| Stars bought nothing and meant nothing | The score goes up and nobody cares | Seven ranks shown over your head, plus the player list |
| Every trip was the same trip | The best route is solved in two minutes | A golden duckling moves to a new pier every 45 s |
| Waves could only hurt | The smart move was to wait for calm | Jumping a wave with ducks adds stars, if you get home |
| Last unlock at 20 rescues | Finished within a few trips | Hats at 5, 20, 45, 90 and 160 |
| The crew goal was a number | No sense of doing it together | Rescued ducks swim in the lagoon, then jump when it fills |
| No reason to change how you play | Repetition | Eight short orders, swappable for free |

## What the top ten do, and what we took

Order is Top Playing Now from our [chart capture](research/ranks.csv), 31 Dec 2026 06:03 UTC. The feature column describes the design idea only. No names, art, characters or code were copied.

| # | Game | The part worth learning | Our version |
|---:|---|---|---|
| 1 | Anime Pixel Legends | Building a roster | Golden version of all eight birds to find |
| 2 | Blox Fruits | Visible levels and a next milestone | Ranks and "stars to next rank" |
| 3 | Steal An Egg | Everyone runs for the rare one | Golden duckling. Each player can rescue it, nobody can steal it |
| 4 | Brookhaven | A place to meet | The lagoon at home fills with the crew's ducks |
| 5 | Adopt Me! | Dressing up companions | Three new earned hats: beanie, party, halo |
| 6 | Murder Mystery 2 | Same map, different round | The golden pier changes where to go |
| 7 | Chop a Tree and Grow an Egg | A risky trip home | "Stars at risk" and the wave jump bonus |
| 8 | Bee Swarm Simulator | Small quests that vary the loop | Orders, one at a time |
| 9 | 99 Nights in the Forest | Doing it together matters | Home within 4 s of a friend, 3+ ducks each, pays both |
| 10 | Fisch | A log worth completing | Gold rings in the rescue log |

Rankings differ by source and by day. Other December trackers also put Steal An Egg, Adopt Me! or Blox Fruits first.

## Rules

- Golden duckling: first at 20 s, then every 45 s, stays 32 s. Worth +8. Never the starter spot, never the same pier twice running. The schedule is fixed and the same for everyone, so there is no paid or hidden chance. The beam and announcement wait until a player's first rescue.
- Wave jump: +1 per duck carried, at most +12 per trip, lost if the flock is lost.
- Orders: +5 to +12, never doubled. Swapping costs nothing.
- Ranks: 0, 15, 75, 175, 400, 975 and 1,995 XP, shown as levels. See [CORE_LOOP](CORE_LOOP.md).
- A plain six-duck trip still pays 21. Lane waves, map, pickups and the 24-duck goal are unchanged.

## Deliberately left out

Stealing, trading, paid luck, daily streaks, restock timers and penalties for leaving. They hold attention by making people anxious, and many players here are young. Someone should be able to stop after one good trip and feel finished.

## Fixes included

- A flock lost to a server safety check now shows the "flock scattered" message (QA-01 finding 1).
- Phone text and log buttons are larger. The log scrolls (QA-01 finding 4).
- Ducks use sphere meshes. Ball parts are documented only as spheres, so stretched ones may have drawn as plain balls.
- Standing height now falls back to the avatar's own size. `FloorMaterial` is documented as not replicated, and a tall avatar could have been treated as always airborne.
- Saves also trigger when only stars change. Golden finds are an optional field, so older profiles still load. Saving remains off.

## Evidence

- `python tools/check.py` passes. The original 17 groups are unchanged and 8 are new.
- The real server and two real clients ran in a simulated Roblox that rejects unknown properties and wrong types. Bots walked at game speed and jumped when the screen said to. No script errors, a tall avatar played normally, and one player leaving did not stop the other.
- In those runs a strong bot reached Captain in roughly 3 to 4 minutes and a casual bot reached Lifeguard in about 2. Bots do not get bored or confused, so treat this as pacing arithmetic.
- Not covered: real networking, collisions, controls, sound, frame rate, real rendering and real people.

## Ask in the playtest

1. Did anyone change direction for the golden duck without being told?
2. Did anyone jump a wave on purpose to earn more?
3. Can they say what their order is? If not, the top bar is too busy.
4. Does the second line distract a new player before the first bank? If so, delay orders further.
5. After ten minutes, what would they do next? If the answer is "nothing", change the route before adding rewards.

Watch the frame rate too. The lagoon adds up to 24 small moving ducks, or 12 with Light effects.

## Sprint, fatigue and shift lock

- **Sprint:** 28 studs/s against 20 walking. About 5.5 s of running from full, or 3.5 s with six ducks, so a big flock is a real choice.
- **Fatigue:** at empty the player is winded and slows to 16 until 35% has recovered. That is still faster than a breaker (14). Rest is faster standing still, and twice as fast inside the ring.
- **Authority:** the server runs the same rules in `src/shared/Stamina.luau`, sets the speed and widens its movement check only while sprinting is allowed. The client can only ask.
- **Shift lock:** custom, on Ctrl, because Shift is sprint. It releases for menus, the journal, hatch scenes and the Roblox menu.
- Tune everything at the top of `Stamina.luau`.
- Not yet tested in Studio: feel, camera behavior, real latency and phone button reach.

## Fair eggs and the first pet

- **Problem:** base odds for each top pet are 0.25% to 0.5%, so getting any of them averaged 100 to 200 hatches. At 40 to 90 tokens an egg and 8 tokens a duck, that is 1,000 or more rescues.
- **Guarantee:** a Rare or better within 5 hatches and a Mythic within 25, about 125 rescues with Harbor Eggs only. A guaranteed Mythic is one the player does not own, if possible. Base odds are unchanged. The remaining counts are always on screen, and both numbers are in `PetCatalog.Guarantee`.
- **First pet:** after the first bank, the HUD points to Harbor Egg until the player owns a pet. They can already afford it.
- Never sell tokens without reviewing Roblox's paid random item rules first.

## Water, weather and sound

- **Falling in:** 20% of full health on touch and again every 1.2 s in the water. Ducks stay with you. Wade to a pier and jump up. The fifth soak sends you home and scatters the flock. Breakers still reset, on the pier and in the water beside it.
- A hidden seabed under the harbor makes this possible. The 13 walkable surfaces are unchanged.
- **Clouds** are fuller and drift with a global wind.
- **Sound:** lapping water, wind, and a roar that travels with each breaker. Only sounds that ship with Roblox, so there are no gull calls yet. The audio button mutes them.
- **Movement:** palms, sailboats, buoys and ripples sway. Light effects keeps them still.
- Not yet heard or seen in Studio. Check loudness, whether the two built-in loops sound natural, and climbing out with small and tall avatars.
