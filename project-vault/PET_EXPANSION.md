# Collectible chase pets local handoff

Date: 2026-12-31. Feature branch `feature/collectible-chase-pets`, based on origin/develop b66f353. Main/develop unchanged. Existing Claude QA-01 handoff was not overwritten. No Claude account access, credits or invites. Owner subsequently approved public GitHub feature-branch sync after privacy review; no main/develop merge or Roblox release.

## Gameplay and design
- Harbor Egg (8, 9, 8), 40 tokens, initial wallet 40; Rift Egg (-8, 9, 8), 90 tokens. Eight tokens per rescued bird. Both pools sum to 10,000, visible exact odds.
- Four chase pets, distinct models, effects, equipped idles and playable rescue-loop adaptations: Gravestar Leviathan timed orbit, Redline Jackal route marks/undo/commit, Cathedral Moth wave shielding and aimed spend, Dead Channel Hydra server-sampled route echoes. Common/rare scoop skill.
- Keyboard/gamepad/touch controls: P/LB or pets button, Q/X/Skill, R/RB commit route, T/LT undo, F8 Studio preview. Preview-only targets are separate, no award/economy mutation. Hatch camera skippable, reduced effects supported.
- Server authoritative checks for proximity, valid ownership, roll, finite aim and path, cooldown, per-player targets, flock cap and bounded replay. Live mode uses separate DockPets_1 atomic UpdateAsync spend+award before cinematic with idempotent operation receipts; practice saves remain disabled. Queued rescue rewards drain on leave/shutdown within bounded deadline; storage failures fail closed. Rejoin required after save failure; interrupted or throttled live storage recovery remains a live-test gate.
- `tools/blood_pet_audit/` optional Blood 0.0.28 offline verifier; runtime remains Luau because Blood does not target Roblox.

## Reproducible verification
- Portable Luau compile (all src and tests), shared static analysis, 17/17 pre-existing deterministic groups, 7/7 new pet rule groups including 20,000 roll boundaries, debit/receipt, ownership, malformed storage, invalid operations, shield wave deduplication and malformed pools.
- Harbor generator verified 887 parts and 13 walkable surfaces; Rojo build and Roblox binary header PASS.
- Blood check, 4/4 VM tests, lint clean, actual catalog cross-check PASS (optional audit).
- Build: `build/DucksOverboard.rbxl`. No live Studio multiplayer, mobile/controller, frame budget, actual camera/animation/sound playback or DataStore validation was performed. Do not equate static compilation/build success to a verified playtest. Test two clients, hatch skip/death/unequip/rejoin, controller/mobile controls, proximity/aim, cooldown, wave protection, route recording, practice isolation, save failures/retry with disposable test place before enabling saves/publication.
