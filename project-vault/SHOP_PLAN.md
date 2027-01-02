# Robux shop plan

Proposal from Claude for Brandtonian333, 2027-01-01. **Nothing here is for sale.** No pass exists, no ID is set, and every price is a suggestion for both owners to decide.

## The short version

- **Start with game passes only.** Roblox keeps track of who owns a pass, so a pass still works after a rejoin even though the game saves no pet progress yet. Repeatable products need our own saving first, or a player could pay and lose the item.
- **Four passes at most**, from 79 to 199 Robux. Two are looks, one is convenience, one is a small movement edge.
- **Everything needed to finish the game stays free**: every world, the ferry, the duck boat, eggs, upgrades and mini games.

## First passes

| Pass | Price idea | What you get, for good | Edge | State |
| --- | ---: | --- | --- | --- |
| Parade Pack | 79 | Other flags, balloon colors and confetti for your duck parade | None | The parade exists. Styles not built |
| Captain's Boat | 99 | Boat colors and shapes, a captain's hat on the boat, a friendly horn | None. Same speed as the free boat | The free boat exists in the alternate file. Styles not built |
| Fast Travel | 149 | Travel from the map to places you have already earned | Saves walking, skips nothing | Built, and tested without a real pass. Switched off until a pass ID is set |
| Feather Glide | 199 | Hold jump to fall more slowly | Small: easier landings | Not built. Needs the owner's design approval, because it changes movement |

Feather Glide would be off in the secret obby, in mini games and near waves, so a paid item never beats a challenge. Speed coils, gravity coils and flying are left out: they would skip the wave timing that the game is about, and they would clash with the movement checks.

**Comparable prices.** A guide lists Pet Simulator 99 passes at [175 to 3,250 Robux](https://progameguides.com/roblox/all-pet-simulator-99-gamepasses-are-they-worth-it-roblox/). Its cheapest is convenience and its dearest sells luck, which we will not copy. A new, unknown game should start lower.

## Later, once saving works

| Product, can be bought again | Price idea | What it does |
| --- | ---: | --- |
| Harbor Party | 49 | Fireworks and music for everyone on the server for one minute |
| Splash Balloons, 20 | 25 | Throw a water balloon that makes a friend's screen edge drip for 2 seconds |

**Rules for pranks.** Everyone gets a few balloons free each day. A splash never moves, slows or hurts anyone and never costs a duck. There are six seconds of protection after each hit, a range limit, a cooldown, and a setting that turns pranks off completely.

## Never for sale

Eggs, pet tokens, credits, wheel spins and luck. Roblox counts a random item as paid if it is bought with Robux **or with in-game currency bought with Robux**, and then asks for exact odds and restrictions per player ([rules](https://create.roblox.com/docs/production/monetization/paid-random-items)). Keeping them earned avoids that and keeps the game fair. Also never: countdown pressure, fake discounts, "you lost, pay to continue", or a pop-up nobody asked for.

## Where players see it

1. **Captain's stand** at the water's edge by the start plaza: a slowly turning boat with its name and price.
2. **Parade stand** by the egg market, showing the flags and balloons.
3. **Fast Travel** on the travel map, where it is useful.
4. **The Shop page.** GPT owns its design, see draft 122.

One sign per stand, no arrows, and no stand on the walk from the start to the first duck. Each card says "Yours for good" or "One use", and what it does. The price comes from Roblox when the card opens. If that lookup fails, the buy button is hidden.

## How a purchase has to work

1. The player presses buy and Roblox shows its own confirmation.
2. The server asks Roblox whether the player owns the pass. The client's word never counts.
3. The server checks again on every join, because passes can also be bought [outside the game](https://create.roblox.com/docs/production/monetization/passes).
4. We don't save ownership ourselves. A free trial also counts as owned for a while, so a saved copy could be wrong.
5. Repeatable products go through one `ProcessReceipt` handler. It saves the item and the receipt together, and only then tells Roblox it was granted. If anything fails, Roblox [tries again](https://create.roblox.com/docs/production/monetization/developer-products) when the player next joins.

## Tests before anything is switched on

| Check | Passes | Repeatable products |
| --- | --- | --- |
| Right ID and right price shown | Needs the published game | Needs the published game |
| Delivered after buying | Simulator, then a real test purchase | Simulator, then a real test purchase |
| Bought again | Already owned, so no second charge | Each receipt grants once |
| Cancelled or failed | Nothing granted, clear message | Same |
| Leaves in the middle | Owned on next join | Granted on next join, once |
| Rejoins | Still owned | Saved count is right |
| Client pretends to own it | Refused by the server | Refused by the server |
| Lookup fails | Shown as unavailable, never as owned | Same |

## What the owners need to do

1. Agree on the list, the prices and how income is shared.
2. Publish the game privately. Passes [can't be created before that](https://create.roblox.com/docs/production/monetization/passes).
3. Create each pass under Monetization, then Passes, and send us its ID.
4. Approve the saving design before any repeatable product.
5. Make one real purchase of each on a test account, then rejoin, before opening the game.

## Decisions we need

- Are these four passes right, and are the prices?
- Is the free duck boat accepted into the shared game? Captain's Boat depends on it.
- Is Feather Glide wanted at all? Without it, nothing for sale gives an edge except faster travel.
