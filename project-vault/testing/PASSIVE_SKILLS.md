# Passive pet rescues

Original Codex a02430e practice build continued Captain’s Cove at bd6f342. Equip a pet from Companions, then move near a duck on a rescue deck. The numbered timers follow the order on the Team screen. A charged pet still needs movement, a supported nearby target and space in the flock. Bank the flock to receive credit.

## What changed

Each equipped copy gets a timer above the manual skill. The panel expands upward to keep the cast button in place. A successful rescue briefly identifies the slot and the pet, or counts several recent rescues together. A small pearl trails back to the moving companion. FX Light keeps the confirmation and omits the pearl. When the flock fills, the prompt points players to the bank.

Expedition routes show only auto rescues because the server already rejects manual casts there. The display yields to a manual cast, preview, obstacle course or open secret note. The first slot retains the manual ability in the starter world.

Only the owner receives deadlines, via existing pet state, a character or zone reset, and confirmed pickups. Countdown updates use server time locally. A reset before the first eligible deck cannot light a ready slot. No new action remote, client pickup request, currency award or persistence change was added. Normal, Gold, Diamond and Prismatic intervals remain 10, 5, 4 and 3 seconds respectively.

## Evidence

The project checker passed and Rojo mapped the four affected scripts exactly once. No simulation scripts were included. All 15 simulation scenes below exited successfully. The two_players scene reports observations and does not measure native rendering performance.

Run `python tools/check.py`, then use `python tools/sim/run.py` with each scene name separately.

- passive_hud, passive_pets_current, expanded_pet_skills, skill_ribbons
- pet_menu_cursor, pet_client_lifecycle, egg_market, pet_followers, pet_inventory, pet_carry_capacity
- main_spawn_hub, captains_cove, hud_hazard, first_trail, two_players

The passive_hud scene drives the real client with synthetic messages. It checks duplicate copies, ready and full states, overlapping pickups, stale tier and peer events, return motion and cleanup, FX Light, menu priorities, changing zones and character invalidation. It checks dock geometry and cast offsets at 320×568 and 750×330 with touch input, 1280×720 with controller input and 1440×900 with keyboard input.

The passive_pets_current scene uses the generated world and real server scripts with deterministic hatches and waves and golden spawns disabled in the fixture. It earns and equips four matching pets, checks independent charges, fuses Gold and verifies owner-only events. It connects the actual client for the final Outer route. The five-second display becomes ready without collecting while idle. Moving earns one duck, shows the correct name and pearl, and leaves the wallet unchanged until banking. The peer remains unaffected.

## Remaining verification

This pass used simulation. Check actual type size and contrast, touch safe areas, the return arc around moving followers, frame times and two-client replication in Roblox Studio. The local Claude brief was previewed offline only. No external review or publishing was performed.

Reconciled on exact shared base 3c967e2: preserved hatch presentation correlation and storage fencing, owner-only metadata, all shared authority guards, actual themes. Added equal-deadline state-before-effect dedup, invalid clock fallback and actual 44px hit targets. Native frame-time and physical-device play remain pending.
