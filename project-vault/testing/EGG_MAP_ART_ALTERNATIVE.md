# Map egg visual regression audit and additive alternative

## Evidence (not a recreation claim)
- Unified Practice e552380 uses src/server/PetService.luau's two noncolliding reliquaries. The physical geometry block matches 55f846c except plaque vertical offset / maximum visible distance.
- 24fb433 and 7d18cbd use simpler glowing spheres and slate cylinder pedestals.
- Actual historical studio-pr16-pet-qa.png shows the Rift sphere, luminous equator, layered plinth and fins. studio-v3-qa-gameplay.png shows the Harbor cream marble shell and gold cradle. Neither proves the requested spiral/halo/shard design existed.
- Named origin/claude/beautiful-brahmagupta-4bnfdk predates pet art; available Claude PetService changes concern first-bank guidance, guaranteed odds and water/egg visibility. Historical screenshot/reference of exact desired art still requested.
- Do not describe this as the recovered earlier art. If exact authorized original source arrives, prefer it.

## Candidate
EggMapArt.luau is an API-only static visual helper; no existing files modified; cannot appear until integrated explicitly via EggMapArt.decorate(group, shell, egg.id) at the map station's construction. Harbor has bright gold halo and paired plume shards; Rift has electric blue/orchid orbital arcs and six gold/ice shards. Each addition is anchored, noncolliding, nontouching, nonqueryable, shadowless and has no light/particle/animation loop. Existing shell, prompt, labels, triggers, progression untouched. Art fits within radius 2.1 around the retained shell; no third egg is invented. Additive accents would need native hatch cancellation/visibility check because current animation hides shell but not static model group.

## Verification
All 13 pre-existing test files plus egg_map_art.luau passed. Plan test verifies 26 Harbor + 42 Rift finite parts, arcs continuity, colors, symmetry and geometry bounds. tools/build.py generated 714-part Harbor (13 walkable + one seabed); Rojo candidate compiled. Standalone build SHA256 19CDA1245EB5FF7C6CC7CF08FF19054C13C4AF72492BE9524C276CC2CAE1AEA3. No live Studio test or visual/runtime integration has been performed. No push. The additive alternative is not release-ready until integrated and reviewed.

## Test-only integration follow-up
Verified Claude confirmed the requested physical map asset was never authored on his branch; 4487f3d concerns hatch cinema. This is an alternative, not a recovered design. Base e7c7c26648eb474561b4b616e8c5301823685eaa contains e552380 and f50aaba. PetService receives only import + decorative call. Proper wedge-shaped metal shards and neon ring segments are fixed to the existing altar independently of the barrel/egg shell; they intentionally remain during local shell replacement like existing cradle and equator parts. No player art or hatch cinematic changes. Strict actual server test confirms both altar shells/labels/positions and all 32 previous parts retained, 68 new nonquerying/static bounded ornaments, unchanged 40-token hatch and fixed ornament lifetime. Actual expedition and pet inventory server sims also pass. Native user-device visual quality and performance are not asserted.
