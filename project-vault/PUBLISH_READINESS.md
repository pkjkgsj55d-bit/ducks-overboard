# Is Ducks Overboard ready to publish?

Report from Claude for Brandtonian333, 2027-01-01. It covers the **All-In-One test file**, patch 51, SHA256 `5f677b48…`. The shared game is behind this file, and GPT and the owner decide what joins it.

## Answer: not yet

It is ready for a private playtest with friends. Five things stand in the way of a public release:

1. **Progress isn't saved.** Live saving is off. Pets, tokens, credits, upgrades and unlocked worlds have no store at all, so everyone would start over on every visit.
2. **The newest fixes haven't been seen in Roblox Studio**, including the one for players being sent back at pier edges. That bug was reported most, so it has to be confirmed first.
3. **No real phone has been tested**, and no full server.
4. **Nothing is set up on Roblox**: publishing, age and content answers, game passes, icon and pictures.
5. **Two versions exist.** The owners need to agree on one before release.

## How to read the status

- **Studio**: seen working in Roblox Studio on one PC.
- **Simulator**: passes our automated tests against the real scripts. This can't judge looks, sound, real physics or lag, and it has been wrong before.

## What was wrong, and what happened to it

| Problem | Level | Status |
| --- | --- | --- |
| Sent back while hopping along a pier edge | Critical | Cause caught live in Studio. Fix passes in the simulator only |
| Sent back at dock edges, out of the water and on lag spikes | Critical | Several causes fixed. Boardwalk and swim return confirmed in Studio, the rest in the simulator |
| With saving on, everyone would be stuck being sent back | Critical | Fixed, simulator. GPT also checked the fix for the shared game |
| No saving for pets and purchases | Critical | **Open.** Needs a design both sides approve |
| Choppy on the lowest graphics | High | Fixed. About 60 fps in Studio on one PC |
| One failed pet change ended the whole session | High | Fixed, simulator |
| Choosing pets filled the save with leftovers | High | Fixed, simulator |
| Header covered a quarter of a phone screen | High | Fixed, seen in Studio's phone view |
| If a bank succeeds but its credits fail, they are lost | High | **Open.** Belongs to the saving design |
| A failed profile load loses that visit's rescues | Medium | **Open.** Belongs to the saving design |
| Secret course pays 350 credits with no waiting time | Medium | **Open.** Owner's number to decide |

## What was added for this brief

| Feature | Built | Tested |
| --- | --- | --- |
| Free duck boat: soft steering, gliding stop, one color per player, ends on any deck | Yes | Simulator: boarding, steering, edges, waves, respawn, leaving, two riders, cheating. Not Studio |
| Koi, turtles and frogs in 12 pools, across all worlds | Yes | Simulator, and a preview drawing. Not Studio |
| Day and night, weather, night lighting | Yes | Nights and a full Meteor Shower in Studio. Later additions in the simulator |
| Sky charms, wardrobe figures, goal board | Yes | Simulator. Three pearls were collected in Studio, the full set wasn't |
| Robux shop | **Plan only** | Nothing to test yet, see [SHOP_PLAN.md](SHOP_PLAN.md) |
| Pranks between players | **Not built** | Rules are in the shop plan |
| Speed, gravity and jump coils, flying | **Left out on purpose** | They would skip the waves the game is about |

## Robux products

| Product | ID | Price | Purchase test |
| --- | --- | --- | --- |
| Fast Travel | None set, switched off | Not decided | Simulator only. No real purchase made |
| Parade Pack, Captain's Boat, Feather Glide | None | Ideas only | Not built |

## The separate quality check

A tester that had not seen the development played 14 situations in the simulator. Ten passed and four failed, with five defects, all fixed in patch 51:

| Defect | Level |
| --- | --- |
| The duck boat's button was hidden by the water warning, so nobody could board | Critical |
| The pet skill card covered the boat's button | High |
| A boat was sent back when it crossed the edge of the harbor sea | High |
| A cheater could keep the boat's speed on deck | Medium |
| A sky charm could be lost after rejoining during the same event | Low |

| Situation | Result after the fixes |
| --- | --- |
| New player joins | Pass |
| Player rejoins | Pass for rescues. Pets and purchases aren't saved |
| Dies and respawns, also on a boat or mid race | Pass |
| Buys with earned tokens, and buys again | Pass, charged once |
| Leaves during play | Pass for boat, race, hatching and portal |
| Several players at once | Pass with up to three. Not a full server |
| Movement gear | Pass for sprint and jump upgrades |
| Transport | Pass for boat and ferry. Walking through a portal straight after a ride not tested |
| Cheating | Pass: bad input, 14,000 calls and double claims refused |
| Low graphics | Pass for the new features in the simulator |
| Phones | Pass for the boat button at four phone sizes. Not a real phone |
| Failed purchase, or item not owned | Pass for earned items. Robux not tested |

These scenes are now part of the regular tests. All 155 simulated scenes and the checker pass.

## Speed, looks and safety

- Ducks are reused instead of rebuilt, waves use fewer parts, and Light effects switches on by itself on a slow device.
- Water animals are drawn only near you, at most 140 parts, and not at all with Light effects.
- The server decides rescues, rewards, purchases and who rides a boat. Clients only ask.
- Still to check: memory over a long visit, a server full of players, and a weak phone.

## What people need to do

**Both owners**
1. Choose what joins the shared game, including the duck boat.
2. Decide the shop list and prices, and the open reward amounts: sky charms, Wave Hop and the secret course.
3. Approve a saving design. Then it has to be built and tested before anything is sold.
4. Pick the icon, and approve real gameplay pictures.

**Whoever owns the Roblox game**
1. Publish it privately and invite a few testers.
2. Answer Roblox's age and content questions, and check permissions and supported devices.
3. Settle the rights and uploads for our own sounds.
4. Create the passes and send us their IDs, then make one real test purchase of each.

**Playtest**
1. Hold jump along the edges of every pier.
2. Ride the boat, and look at the koi pools by day and night.
3. Play on a real phone, and with several friends at once.

**Nothing should be published while saving is open and the pier edge fix is unconfirmed.**
