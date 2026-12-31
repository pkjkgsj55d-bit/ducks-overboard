# ART-02 • Blender chase pets

Issue #6. Base `076a09a`. Owned paths: `art/`, `src/client/PetData/`, `src/client/PetMeshes.luau` and this file, plus hooks in `PetVisuals.luau`.

**Status:** all four chase pets have Blender source, rigs, animation and exports, and the client now builds them at runtime. **Not yet seen in Roblox Studio.**

## Runtime route, no upload

- `art/blender/export_runtime.py` writes mesh and animation data to `src/client/PetData/`. `src/client/PetMeshes.luau` rebuilds each pet with `EditableMesh` the first time it is needed.
- The follower, collection cards and hatch reveal use the sculpted model. Skill start winds up and holds, and release strikes.
- **Loading:** one pet at a time, in small time slices, with at most one editable mesh alive when compaction works.
- **Fallback, per pet:** a pet that fails keeps its native model, logs one warning, releases everything it built and is never retried. Other pets still load.
- **Published games** need "Allow Mesh / Image APIs" turned on in Experience Settings, otherwise players see the native models. The owner decides that. Uploaded assets remain the alternative.
- Tested in a simulated Roblox only: loading, swapping in, idle, move, skill, hatch, a disabled API, a failure partway through one pet, no compaction, and unequipping or leaving mid-load. **Real phone performance is untested.**

Look for in Studio: load hitches on first hatch, gaps at joints, facing, brightness, and frame rate with several players. The Moth is the heaviest at about 12,000 triangles and 55 pieces.

## What is here

| Pet | Triangles | Meshes | Bones | Height in studs |
|---|---:|---:|---:|---:|
| Gravestar Leviathan | 5,518 | 5 | 14 | 5.6 |
| Redline Jackal | 2,832 | 3 | 24 | 4.7 |
| Cathedral Moth | 10,822 | 7 | 22 | 4.1 |
| Dead Channel Hydra | 5,560 | 6 | 25 | 4.6 |

- `art/blender/build_pets.py` builds everything from code. No downloaded or generated assets.
- `art/pets/*.blend` are editable. `art/pets/*.glb` are the exports.
- `art/pets/character-sheet.jpg` shows Idle, Move, Hatch and Skill for each pet, rendered in Blender. It is not a Roblox screenshot.

Rebuild with Python 3.13:

```sh
pip install bpy
python art/blender/build_pets.py art/pets
```

Add `--render` for preview images or `--only moth` for one pet.

## Animation

Each pet has four clips at 30 fps: `Idle` and `Move` loop, `Hatch` and `Skill` play once. The bodies act, not only the effects: the moth's wings fold down as the ceiling, the jackal gallops through five strikes, the leviathan bites the star, and the hydra's heads strike one after another.

Timing marks for effects and sound, as a fraction of the clip. They are also markers in the `.blend`. Check them after import, since GLB may not carry markers.

| Pet | Hatch | Skill |
|---|---|---|
| Leviathan | StarStops .50, Bite .67, Hold .80 | Impact .55, Recovery .70 |
| Jackal | Appear .28, Tap .46, Ribbons .54, Snap .78 | Impact .28, Strike5 .74, Recovery .85 |
| Moth | CeilingFolds .30, Lands .50, Ignites .60, Opens .80, ShellTips .90 | Impact .55, Recovery .72 |
| Hydra | ClawReaches .28, DrawerPull .40, HeadsAppear .62, Tilts .73, StealsShell .94 | EchoA .37, EchoB .54, EchoC .71, Recovery .90 |

## Checked

- Every vertex is weighted to at most four bones. Every mesh has UVs and is under 20,000 triangles.
- Each GLB was loaded back into a clean Blender scene. All four clips were present and moved the mesh.

Not checked: Roblox import, materials in Roblox lighting, frame rate, phones, or how they read at follower size.

## Alternative: import and upload, for a person in Studio

1. Use a disposable copy of the current preview place.
2. Avatar tab, 3D Importer (or File, Import 3D). Choose one `.glb`. Import as a rigged model, scale in studs.
3. If the importer offers to upload, that creates assets on the signed-in account. **The owner should approve which account or group owns them first.**
4. Check facing. The nose should point along Roblox -Z.
5. Set materials: glow meshes (`Star`, `Core`, `Red`, `Cyan`, `Magenta`, `Acid`, `Furnace`) to Neon, `Pane` meshes to Glass, `Chrome` and `Brass` to Metal.
6. Import or publish the clips through the Animation Editor under the same owner.
7. Scale to follower size, about 40% to 50%, next to the current pet. Compare in daylight, at distance, and on a phone.

Mesh and animation IDs must come from that approved upload. None are invented here.

## Known weak spots

- The moth is the heaviest. Drop the pane borders first if phones struggle.
- Glow colors are plain materials. There are no painted textures yet.
- The jackal's legs are thin and may disappear at small sizes.

## Trend evidence

Charts were captured 31 Dec 2026 around 06:03 UTC, US, in [ranks.csv](research/ranks.csv). Descriptions come from listings and guides, not from timed play. See [CREW_GOALS](CREW_GOALS.md) for the top ten Top Playing Now games and what we already built from them.

| Game | Chart position | Pattern seen in the listing or guides | Use here |
|---|---|---|---|
| Steal An Egg | Top Playing Now 3 | Rare eggs everyone can see and chase | Chase pets must be recognizable from across the map |
| Blox Fruits | Top Trending desktop 2, Playing 2 | Named powers with a clear signature move | One readable skill pose per pet |
| Bee Swarm Simulator | Top Trending desktop 3, Playing 8 | Companions show progress in the world | Pets need a strong follower silhouette |
| Surf Giant Wave | Top Trending low-end phone 4 | A huge simple shape reads on a small screen | Big forms first, small detail second |
| Adopt Me! | Playing 5 | Pets as identity | Idle behavior with personality |

First-60-seconds and cinematic observations need someone to play these games. They are left open instead of guessed.

## Detail pass, anime hatch and motion

- **Pets:** beveled plates, scale and muscle relief, and baked shadow, edge shine and glow spill in vertex colors. 9,000 to 15,000 triangles each.
- **Hatch:** `HatchCinema.luau` runs a 7 s full-screen scene for Mythic pets: charge, screen cracks, eye cut-in, one impact flash, hero shot and title. Its textures are painted in code by `HatchArt.luau`. Everyday pets get a half-second ink burst. Skip stays on top, and Light effects skips the scene. If anything fails, the scene closes and the hatch continues.
- **Motion:** pets follow on a damped spring, bank into turns and match their stride to distance. Characters lean, build up speed, land with weight and kick up dust or water.
- Simulator renders only. In Studio check load time, phone memory (eight painted textures), lean direction on R6 and R15, and camera sway comfort.
- **Cost:** about 49,900 triangles across the four pets, up from 27,500. No phone has been measured yet. If one struggles, lower `DETAIL` in `build_pets.py` first.
- A scene that fails while being built, or is skipped, restores the HUD and stops its sounds at once.
