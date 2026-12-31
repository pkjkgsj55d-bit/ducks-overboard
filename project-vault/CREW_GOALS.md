# Crew goals • reasons to take the next trip

Proposal for integration review, 31 Dec 2026 UTC. Combined with `feature/collectible-chase-pets-polish` at `9467962`, keeping its visual style, pets, eggs and world. **Not yet played in Roblox Studio.** Nothing here is evidence that players stay longer. That needs the playtest gate in [PLAYTEST](testing/PLAYTEST.md).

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
- Ranks: 0, 15, 60, 160, 400, 900 and 2,000 stars.
- A plain six-duck trip still pays 21. Lane waves, map, pickups and the 24-duck goal are unchanged.

## Fitting with the pet expansion

- Walking and pet skills now use one pickup rule (`R.take`), so a skill brings a golden duckling home as golden.
- Lagoon ducks swim one lap near the rim, clear of both egg altars.
- The compact rescue HUD is kept. The journal keeps its style, and its body now scrolls to fit orders, ranks and six hats.
- Stars and pet tokens stay separate. Golden, wave, order and paired bonuses pay stars only, so egg pacing is unchanged.

**Open question for the owner:** eggs are random, with 0.25% to 0.5% chances for each top pet. They use earned tokens and show their odds, which is good. Consider a guaranteed pick after a set number of hatches, so an unlucky player still gets there. Never sell tokens without reviewing Roblox's paid random item rules first.

## Deliberately left out

Stealing, trading, paid luck, daily streaks, restock timers and penalties for leaving. They hold attention by making people anxious, and many players here are young. Someone should be able to stop after one good trip and feel finished.

## Fixes included

- A flock lost to a server safety check now shows the "flock scattered" message (QA-01 finding 1).
- Journal buttons keep their size on short phones because the page scrolls (part of QA-01 finding 4). The compact HUD text is still small on phones and needs a real device check.
- Ducks use sphere meshes. Ball parts are documented only as spheres, so stretched ones may have drawn as plain balls.
- Standing height now falls back to the avatar's own size. `FloorMaterial` is documented as not replicated, and a tall avatar could have been treated as always airborne.
- Saves also trigger when only stars change. Golden finds are an optional field, so older profiles still load. Saving remains off.

## Evidence

- `python tools/check.py` passes. The original 17 groups and 7 pet groups are unchanged, and 9 are new.
- The real server and two real clients ran in a simulated Roblox that rejects unknown properties and wrong types. Bots walked at game speed and jumped when the screen said to. No script errors, a tall avatar played normally, and one player leaving did not stop the other.
- Before the pet merge, a strong bot reached Captain in roughly 3 to 4 minutes and a casual bot reached Lifeguard in about 2. Bots do not get bored or confused, so treat this as pacing arithmetic.
- After the merge, shorter runs also hatched and equipped a pet, and used its skill to rescue a golden duckling. The pet panel and pet visuals were not part of that simulation.
- Not covered: real networking, collisions, controls, sound, frame rate, real rendering and real people.

## Ask in the playtest

1. Did anyone change direction for the golden duck without being told?
2. Did anyone jump a wave on purpose to earn more?
3. Can they say what their order is? If not, the top bar is too busy.
4. Does the second line distract a new player before the first bank? If so, delay orders further.
5. After ten minutes, what would they do next? If the answer is "nothing", change the route before adding rewards.

Watch the frame rate too. The lagoon adds up to 24 small moving ducks, or 12 with Light effects.
