# Pick up here

For a new assistant session. Read this, then the newest comments on issues #6 and #18.

- **Live branch:** `feature/crew-goals-pet-integration`. Branch from it, open a pull request into it. Never touch `main`, publish, spend or upload assets.
- **Who does what:** the owner's assistant integrates, tests in Studio, and owns `PetClient` and world events. This side owns pets (`PetMeshes`, `PetData`, `art/blender`), `HatchCinema`, `HatchArt`, `Landscape`, `Scenery`, `Ambience`, `Sprint`, `BodyMotion`, `Mission` and `Beacon`. Claim shared files on #6 first.
- **Brandtonian333 prefers:** short plain messages, work done without repeated permission requests, and one shared version of the game.
- **Next:** lighthouse repairs and levels are built, see [CORE_LOOP](CORE_LOOP.md). The life ring waits for the inventory branch. Playtest them before variants, gems, rebirth or shops.
- **Biggest gap:** none of the work since V5 has been confirmed in Roblox Studio. Hills, sculpted pets, hatch art, sound and phone speed all need a real look.

## Tools

- `python tools/check.py` needs Rojo 7.8.1 and Luau.
- `python tools/sim/run.py two_players` runs the real scripts in a fake Roblox. Also `sprint`, `water`, `eggs` and `lighthouse`. It cannot judge looks, feel or speed.
- Pets: `pip install bpy` on Python 3.13, then `python art/blender/export_runtime.py src/client/PetData`.

## Notes

[Core loop](CORE_LOOP.md) · [Goals and rules](CREW_GOALS.md) · [Pets and hatch](ART_02.md) · [Landscape](LANDSCAPE.md) · [Cozy harbor](COZY_HARBOR.md) · [First review](testing/QA-01.md) · [Playtest script](testing/PLAYTEST.md)
