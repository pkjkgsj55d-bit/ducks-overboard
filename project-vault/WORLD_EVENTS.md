# World events foundation (local prototype)

**Scope**: scheduled weather, lightweight local VFX, a read-only state contract, and pure future reward rules. No economy, paid products, profile writes, hatches, pet catalog, or rescue code changed by this branch. **No reward or variant is granted yet.** The card explicitly says `Weather only - perks not live`. This is a tangible event preview, not a live economy feature.

## Timing and planned perks

Clock: server UTC `workspace:GetServerTimeNow()`. A cycle begins every 600 seconds at an epoch multiple of 600; event index is `(cycle * 5) % 6 + 1`. The same event is visible across servers/late joins. Start inclusive, end exclusive. Every six cycles (one hour), all events occur exactly once; no consecutive repeat. Active periods are 120–150 seconds followed by at least 450 seconds of quiet gameplay.

| ID | Label | Active seconds | Planned earned multiplier | Cosmetic variant tag | Exact planned odds (earned-token hatch only) |
|---|---|---:|---:|---|---:|
| blood_moon | Blood Moon | 135 | 1.25x | crimson | 250/10000 = 2.50% |
| slime_rain | Slime Rain | 120 | 1.20x | slime | 300/10000 = 3.00% |
| meteor_shower | Meteor Shower | 120 | 1.40x | meteor | 175/10000 = 1.75% |
| celestial_starlight | Celestial Starlight | 150 | 1.30x | celestial | 200/10000 = 2.00% |
| solar_flare | Solar Flare | 120 | 1.45x | solar | 150/10000 = 1.50% |
| eclipse | Eclipse | 120 | 1.50x | eclipse | 100/10000 = 1.00% |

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
| VariantId | string cosmetic tag, empty inactive |
| VariantOddsBps | integer odds numerator out of 10000, inactive 0 |
| RewardsWired / VariantsWired | boolean; both false in this branch |

Metadata only. These attributes are for UI/debugging, **not** grant authority. Server should independently call shared rules using one captured server timestamp. Even if the client edits its copies of attributes locally, it cannot change payouts.

## Integration handoff (integration owner / issue #18)

- Economy owner: define which base earned rescue/expedition reward receives `WorldEvents.earnedReward(base, serverUtc)`. Apply once to integer base only; integer floor; cap at 1.5x; no stacking with paid multipliers, rebirth costs, premium balances, quest awards or receipts. Existing crew multiplier interaction must be explicitly selected and bounded; do not blindly multiply a final reward. Keep old ledger/receipt semantics and test maximum total payouts. Enable `RewardsWired` only after grants, persistence, UI copy and tests match.
- Pet owner: call `WorldEvents.rollVariant(true, serverUtc, serverRoll)` only after validating a genuinely earned-token hatch. Distinguish earned tokens from any purchased/convertible token balance before wiring. Capture a single timestamp and server generated integer [1,10000]; persist variant and receipt atomically so retries do not reroll. Do not alter species pool weights or pity/guarantees. Cosmetic variant cannot improve combat, income or luck. No paid wheels/paid event hatches/paid rerolls. Unknown or unverified payment provenance is ineligible. Do not grant until variant models, inventory migration, duplicate handling, testing and actual disclosure are implemented; enable `VariantsWired` only then.
- UX owner: confirm card safe positions on desktop, mobile portrait/landscape and gamepad alongside revised first-minute HUD. Keep exact final odds visible when variants are actually integrated; revise the caption to show both perks if both become available. No fake urgency, purchase prompts or missed-event punishments.
- Gate: add `tests/world_events.luau` to central `tools/check.py` rather than touching another owner's file on this branch; run Luau analysis and tests, then run `python tools/check.py`. Before live use, playtest event rollover, late joining, effect toggle, pet cinematics and both modal panels, plus real mobile layout/FPS. Verify profile idempotency, correct eligible/paid distinctions and cap before enabling grant flags. No live saves, Robux prompt or public publish by this branch.

## Verification

On PC123 branch based on canonical e2881929: `luau-analyze src/shared/WorldEvents.luau tests/world_events.luau` and `luau tests/world_events.luau` passed all 5 groups (the odds test enumerates every 1..10000 value for all six events for both eligible and ineligible hatches). Central check passed all 45 baseline groups, compile, client constructor alias and Visuals API regression scan, geometry generation, Rojo build and place-header validation. Existing stamina same-line lint warnings did not fail baseline. Built `build/DucksOverboard.rbxl` locally (ignored), no upload. Real Studio preview/rendering, UX fit and sustained frame rate are **not verified**; active Studio belongs to the owner, so no window takeover occurred.

Rebased cleanly onto canonical 254b2cb (PR #20; includes PR #19 UX). Combined 45 baseline groups, 7 UX audit groups (luau art/ui/UX03_audit.luau), and 5 event groups rerun with place build. HUD vertical clearance calculated from the current Lookout toast scale and PetLookout y=151; real Studio mobile/landscape fit still unverified.
