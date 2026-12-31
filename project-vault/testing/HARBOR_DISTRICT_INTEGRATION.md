# Harbor District — isolated final integration review

This test-only merge combines two direct descendants of the exact current Pier Adventure practice source `ef07467e8db3b868f51fb9d25381cf606ceb91b5`:
- graphics / pet sculpts / mobile: `4ff642d688ef99820633c42ac0042d0ca4cf8528`, draft PR76.
- corrected contiguous Main1 map: `b8c965306e59120d5fcb5ff00e1ebe6078214ddd`, draft PR77 (narrow corrected visual child, includes hidden unchanged support and layered noncolliding surface, clear walking landmark).

Both scopes are independently reviewed. No broad Claude merge, no new persistence activation, no native publication. Do not promote LATEST or replace any previous build in Studio without explicit QA gates. See `GRAPHICS_CONSOLIDATION.md`, `LINKED_MAIN1.md` and machine-readable `HARBOR_DISTRICT_SOURCE_UNION.json` for provenance and evidence.

## Exact runtime union

The union audit compares the staged Git blob for every path under src, default.project.json and tools/world.py to the exact parents. **30 visual paths + 10 linked map paths = 40 changed runtime paths, zero runtime overlap, 75 unchanged runtime paths**; all 115 paths match the required parent exactly. Source map includes physical contiguous Main1 link and relocated Outer Harbor z420, not old z1200. Original static Harbor, old docks, loading and all unrelated gameplay modules preserved, no changes to reward/odds/authority outside exact independently reviewed map source. Six shared gameplay fixtures auto-merged; comparison against map parent shows only added EggMapArt fake module handles, no weakened assertions. The new linked test receives the same explicit module handle. The runner appends the actual linked test for the new combined visual fixture and passes real generated Harbor collision properties; no runtime code changes for integration.

## Actual combined verification

`tools/sim/run.py harbor_district_visual` on the final corrected source executes the unchanged linked gameplay assertions first: simultaneous physical walk into outer (A accepted z128, B blocked at 123.6 with 4 held starter birds, no scatter/mint), real north rescue/bank 1 physical and 1 credits with ordinary tokens, carried outer return directional guard, real airborne seam clamp and landing, physical reverse crossing, direct hostile warp/forged zone denied. Then starts all actual client visual scripts plus server/client weather, actual generated 714-part Harbor art and all collision flags.

- Real outer UI label after crossing and local rescue ring 24 parts centered at new z420; real starter boardwalk cue on return; both 26/42 fixed egg ornament sets present.
- Normal and LowFX actual relocated **giant, breaker and tsunami** render: exact authoritative width, span and top (center within one simulated frame), no collision, Normal four layers and LowFX two essential full-height silhouettes; actual southern z >420, not old map. Native wave appearance, network and physics not inferred.
- Actual bright day/golden-hour clock and brightness, real weather UI coexists, scene loaded. Every one of the 36 authored/fixture collidable support parts under Harbor + MapExpansionPreview anchored with no numeric Sway; exact CFrame, collision and anchored attributes unchanged throughout visual animation. Actual walk home cleans outer rescue/ring and wave folders.
- Pre-correction union also passed this actual gameplay/visual test. Corrected union passes exact final rerun.

All existing independent visual and map strict/pure evidence remains linked above. Run the existing map, wave, gameplay and presentation suites against this exact union for final release-review evidence; actual native Studio/phone, lighting, mesh API/fallback, input, network, frame-time/memory and appearance remain unverified. The offline geometry comparison is a proxy only; never call it a native screenshot or FPS. No owner Studio manipulation performed.

Rojo artifact local SHA256 at review: `e798a986be553e161b3c7a33f57ffeba08c0453cdeabdafd663f84bf4eced1bb`.

## Final narrow boardwalk art correction

The pre-correction direct union plus legacy route UI mock handle child 05f07094cf26f1a4ed5567a84834af1bce5510d3 passed 67/67 author checks (30 strict, four actual UI fixtures,31 pure files,full check+waterfront), actual combined visual separately and Blood parity/frozen VM8/8/zero lint. Exact runtime independently reviewed 28 strict/7 pure/8 UI/check.

Actual visual overlap found 10 prior Cozy decoration parts in new boardwalk. Adopted only exact public reviewed Claude Cozy blob 6daee8d918ce07982e93ee95fd1af70db4b3e42a from 4a98a882ad0b01a3aaa944ac47034aa152a889c9; no other runtime path edited. Source union manifest records this one override. Combined fixture tests all visible Cozy 8-corner transformed footprints against x[-8,8], z[106,124]; Normal 566/0 overlap, LowFX364/0, restored near after actual supported return walk566/0. Every cosmetic remains noncolliding/no touch/no query. Full combined linked movement/outer visuals/sky/weather/eggs and all 36 collision supports unchanged, all three wave classes normal/LowFX pass. Actual scene test595 local parts/28 lamps,LowFX393, full bright cycle and exact starter wave bounds; actual living foliage/duck/wildlife and LowFX pass.

Final corrected Rojo artifact supersedes the earlier E798 staged review, SHA256 46a035938f456c5d54c15d3d28e68ae4dbc7e0d3092a49eddcc30e070fbba50b, 2,192,523 bytes. Final pure/compile/API/geometry check rerun and matching exact rebuilt SHA required before publication. Prior immutable Pier Adventure and all prior visual variants untouched, no live publication or LATEST change.
