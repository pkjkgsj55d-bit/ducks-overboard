# World events foundation (local prototype)

**Scope**: scheduled weather, lightweight local VFX, a read-only state contract, and pure future reward rules. No economy, paid products, profile writes, hatches, pet catalog, or rescue code changed by this branch. **No reward or variant is granted yet.** The card explicitly says `Weather only - perks not live`. This is a tangible event preview, not a live economy feature.

## Timing and planned perks

Clock: server UTC `workspace:GetServerTimeNow()`. A cycle begins every 600 seconds at an epoch multiple of 600; event index is `(cycle * 5) % 6 + 1`. The same event is visible across servers/late joins. Start inclusive, end exclusive. Every six cycles (one hour), all events occur exactly once; no consecutive repeat. Active periods are 120–150 seconds followed by at least 450 seconds of quiet gameplay.

| ID | Label | Active seconds | Planned earned multiplier | Event variant tag | Exact planned odds (earned-token hatch only) |
|---|---|---:|---:|---|---:|
| blood_moon | Blood Moon | 135 | 1.25x | crimson | 2000/10000 = 20.00% |
| slime_rain | Slime Rain | 120 | 1.20x | slime | 2000/10000 = 20.00% |
| meteor_shower | Meteor Shower | 120 | 1.40x | meteor | 2000/10000 = 20.00% |
| celestial_starlight | Celestial Starlight | 150 | 1.30x | celestial | 2000/10000 = 20.00% |
| solar_flare | Solar Flare | 120 | 1.45x | solar | 2000/10000 = 20.00% |
| eclipse | Eclipse | 120 | 1.50x | eclipse | 2000/10000 = 20.00% |

Visuals: soft crimson or golden celestial orb, offset eclipse shadow, mint sky droplets, orange meteor trails, lavender drifting stars; original local 3D neon geometry, no downloads, audio, catastrophic weather, blood/gore, camera manipulation, global lighting/tint or flashes. No collision/query/touch; no server physics. At most 12 decorative parts. HUD is read-only, centered and below the main lookout, with layout scaling and arithmetic clearance between the toast and pet button, no modal, no countdown pressure. LowFX removes all event geometry, leaving only the card. A scriptable camera or existing rescue/pet panel clears effects and hides the card; event end clears both. No screen-sized effect. All visuals are optional context; rescues proceed unchanged.

## Replication contract (schema v1)

Server creates `ReplicatedStorage.Dock.WorldEventState` after publishing initial attributes. No remote requests. Client uses `ActiveCycle` plus current authoritative synchronized time and the shared schedule rather than assuming multiple attribute writes are atomic.

| Attribute | Type/meaning |
|---|---|
| SchemaVersion | number, 1 |
| ActiveCycle | integer cycle, -1 inactive; commit marker |
| EventId / EventName | strings, empty inactive |
| StartsAt / EndsAt / NextStartAt | UTC seconds |
| EarnedMultiplierBps | integer 10000–15000, inactive 10000 |
| VariantId | string event tag, empty inactive |
| VariantOddsBps | integer odds numerator out of 10000, inactive 0 |
| RewardsWired / VariantsWired | boolean; both false in this branch |

Metadata only. These attributes are for UI/debugging, **not** grant authority. Server should independently call shared rules using one captured server timestamp. Even if the client edits its copies of attributes locally, it cannot change payouts.

## Integration handoff (integration owner / issue #18)

- Economy owner: define which base earned rescue/expedition reward receives `WorldEvents.earnedReward(base, serverUtc)`. Apply once to integer base only; integer floor; cap at 1.5x; no stacking with paid multipliers, rebirth costs, premium balances, quest awards or receipts. Existing crew multiplier interaction must be explicitly selected and bounded; do not blindly multiply a final reward. Keep old ledger/receipt semantics and test maximum total payouts. Enable `RewardsWired` only after grants, persistence, UI copy and tests match.
- Pet owner: call `WorldEvents.rollVariant(true, serverUtc, serverRoll)` only after validating a genuinely earned-token hatch. Distinguish earned tokens from any purchased/convertible token balance before wiring. Capture a single timestamp and server generated integer [1,10000]; persist variant and receipt atomically so retries do not reroll. Keep variant chance independent of ordinary species odds and preserve existing pity/guarantees. The owner-approved equipped stats below apply once integrated. No paid wheels/paid event hatches/paid rerolls. Unknown or unverified payment provenance is ineligible. Do not grant until variant models, inventory migration, duplicate handling, testing and actual disclosure are implemented; enable `VariantsWired` only then.
- UX owner: confirm card safe positions on desktop, mobile portrait/landscape and gamepad alongside revised first-minute HUD. Keep exact final odds visible when variants are actually integrated; revise the caption to show both perks if both become available. No fake urgency, purchase prompts or missed-event punishments.
- Gate: add `tests/world_events.luau` to central `tools/check.py` rather than touching another owner's file on this branch; run Luau analysis and tests, then run `python tools/check.py`. Before live use, playtest event rollover, late joining, effect toggle, pet cinematics and both modal panels, plus real mobile layout/FPS. Verify profile idempotency, correct eligible/paid distinctions and cap before enabling grant flags. No live saves, Robux prompt or public publish by this branch.

## Verification

On PC123 branch based on canonical e2881929: `luau-analyze src/shared/WorldEvents.luau tests/world_events.luau` and `luau tests/world_events.luau` passed all 5 groups (the odds test enumerates every 1..10000 value for all six events for both eligible and ineligible hatches). Central check passed all 45 baseline groups, compile, client constructor alias and Visuals API regression scan, geometry generation, Rojo build and place-header validation. Existing stamina same-line lint warnings did not fail baseline. Built `build/DucksOverboard.rbxl` locally (ignored), no upload. Real Studio preview/rendering, UX fit and sustained frame rate are **not verified**; active Studio belongs to the owner, so no window takeover occurred.

Rebased cleanly onto canonical 254b2cb (PR #20; includes PR #19 UX). Combined 45 baseline groups, 7 UX audit groups (luau art/ui/UX03_audit.luau), and 5 event groups rerun with place build. HUD vertical clearance calculated from the current Lookout toast scale and PetLookout y=151; real Studio mobile/landscape fit still unverified.

## Equipped event variant stats (owner-approved correction)

All six event variants have exactly 20.00% chance (2,000/10,000) per eligible earned-token hatch during their matching active event. Outside events, paid paths, mixed, converted or unknown provenance: zero. This roll remains independent of ordinary rarity and pity/guarantees. These stats replace the earlier draft one-time relic proposal; no relic currency or payout exists in this branch.

Each owned, equipped event variant grants:
- 250x **earned duck-value credits** per physical duck actually banked (1 becomes 250 credits; six become 1,500). Applies to each successful server-validated bank while the pet is equipped, including after its event ends. Unequipping restores ordinary credit value. Physical carry limit, rescue count, mission progress, crew goals, actual rescues, XP, real money and premium balances remain unchanged. Apply only to the dedicated earned duck-value economy, not recursively to other rewards. Weather's existing 1.2–1.5x applies to its separate earned reward, never multiplies duck-value credits.
- 10x **ordinary earned hatch luck** on Rare/Mythic weights before exact normalization. Common weights unchanged before normalization; final effective probabilities are calculated by normalizing to 10,000 integer basis points with deterministic rounding and positive minimum for every species. This is a 10x weight bonus, not a guarantee of 10 times each probability. For example, with the Harbor base pool, weights [5200,3500,800,450,25,25] become [2396,1613,3687,2074,115,115], summing exactly 10,000. The UI must display these actual adjusted odds before every eligible hatch, plus unchanged pity/guarantees and exact 20% event variant chance. Paid hatches receive base odds unchanged. No paid luck, paid odds manipulation, or paid event rerolls.

Up to four pets may be equipped once inventory integration is ready. For now the **strongest individual multiplier wins**; it is never multiplied or added with other equipped pets. Four event variants still grant 250x credits and 10x luck. The player must own four unique physical pet instances; duplicate species/tags are allowed only as distinct instances. Inventory/merge owner: preserve server-validated variant/provenance across three-copy fusion and each next tier; no multiplying event stats by Gold/Diamond tiers without separately approved balancing. Physical collection and merge code are not modified here.

Authoritative integration:
- E.equippedStats(verifiedVariantSlots) receives server-resolved tags from the actual current persisted loadout (up to four contiguous slots; empty string represents normal pet, events use canonical tag); no client loadout/variant/quantity can be trusted. Inventory owner validates unique instance IDs, ownership, merges, and duplicate prevention before this function is called.
- E.duckCredits(physicalBanked, verifiedVariantSlots) is a pure integer calculation. Server must use actual physical rescue count from validated bank receipt, snapshot authoritative equipped loadout at the bank, then apply exactly once to dedicated duck-value credits in the same persisted receipt transaction. Replay/retry must return prior receipt result, not create a new credit grant. Do not award from possession of a UI tag or merely claimed client rescue count. Raw counts and existing mission/carry mechanics remain unchanged.
- E.hatchPool(pool, rarities, earnedTokenHatch, verifiedVariantSlots) returns a copied normalized weighted pool suitable for ordinary server rarity roll, then existing pity/guarantees. Server derives eligibility from actual all-earned tokens, and snapshot loadout/eligible adjusted pool used on commit; the variant roll stays independent and uses separate server random integer. Persist adjusted pool context, both rolls, resulting instance and variant, debit, and receipt atomically. Retry must use same receipt outcome, never reroll.
- Replicated metadata VariantStatsWired=false, VariantDuckMultiplier=250 and VariantLuckMultiplier=10 while event active (1 when inactive) describe planned newly earned event pets, not active player buff state. Existing owned variant persists regardless of world weather. RewardsWired and VariantsWired remain false. No live payouts, UI numeric claims, purchases or profile changes in this branch. Enable flags only after authoritative grant, inventory and earned provenance integration, cap, receipt/idempotency and display tests. Clear the unapproved relic design from any roadmap and keep separate paid paths out of random event rewards.
