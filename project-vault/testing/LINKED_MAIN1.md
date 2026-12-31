# Linked Main1: physically connected larger map (test-only)

## Owner correction and exact baseline
Owner said the map still looked small and content was missing after opening Oracle B.
PC123 Downloads Oracle B verified SHA256
1E4301A3F9A1B779A7378D241480666E3C35B181596777921D8175D0AEF28004,
1,436,907 bytes. Its runtime 7cfa8c4 differs from Pier Adventure ef07467
only in Oracle client PetData/PetMeshes/PetVisuals and verification docs/tests.
This was not an old download. In ef07467 the original starter deck stayed small
and Outer Harbor was located at z1200, an 832-stud water gap after the starter
south pier, with ferry mandatory. Combined area had counted both disconnected
districts. G09 required a visually understandable physically connected first map.

## Physical change
- Exact prior original starter base geometry and all 13 historical walkables
  unchanged. Outer Hub relocated to (0,420), with existing same-size islands,
  paths, pickup positions relative to hub, south wave classes, banking and
  reward rules. Radius-82 cardinal islands and connected internal bridges.
- Actual new 16-wide promenade z106..180, split at z124; new radius-22 arrival
  plaza at z150, warm wood, golden trim, sea-glass ribbons, lanterns, arch,
  plants and scenic benches. Signs at spawn-proximate south pier z27, outer
  arch and return. First marker distance27, inside ordinary camera envelope.
  A south HUD cue after z99 is non-urgent and never overrides water/hazard.
- No visible duplicate sea surface: Main1 shares the original large cyan sea.
  Separate private outer seabed unchanged at Y1.6. Older interior cliff rings
  replaced by one complete shared 24-segment scenic perimeter around combined
  Main1 and a separate 24-segment Stormglass perimeter, 168 decorative parts.
  Conflicting background terrain repositioned outside Outer sea; cosmetic boat
  tracks remain in northern gulf, no clipping through new district.
- Sampled actual policy union 109,762.375 sq studs (Starter 11,018.875,
  Outer 98,743.5) = 10.16271237x original 10,800.5. Old Main1 combined area
  108,154.5, new +1,607.875. 420-stud centerline from original spawn to Outer
  exchange completely connected (every quarter-stud support verified in strict
  actual-builder raycast fixture). At normal 20 studs/s this is about 21 seconds
  walking before pauses/hazards/collecting; crossing seam at 124 studs is about
  six seconds direct. Normal starter wave timing and duck pickups remain;
  bank first, follow south pier, do not carry between districts. Optional free
  ferry remains. Map2 unchanged at (1680,1200), 71,056 sq studs and all existing
  earned gate/certificates/level/prestige/jump/physical requirements.
- Independent visual topology geometry comparison:
  art/map_review/LINKED_MAIN1_TOPOLOGY.svg and PNG, same scale 2 studs/pixel,
  sampled directly from exact policy A vs B using tools/render_linked_topology.py.
  These are topology diagrams, not screenshots or proof of native graphics.

## Authority / crossing
Dock is the only walking transition caller. Same character, current private
zone, fresh <=.16s prior accepted sample, real source and destination supports,
tight adjacent crossing band, same consumed horizontal credit (no refill),
empty flock, no active skill/activity. Generation changes once; no teleport,
capture, bank, XP, tokens, receipt, or progression grant at seam. Flock-bearing
grounded attempts preserve flock and stop at last verified source-side deck
with a rate-limited truthful bank-first message. Real airborne seam input
clamps only horizontal crossing Z and then runs full ordinary source-side
validator, retaining vertical physics until normal landing. Forged high Y,
stale samples, direct outer warp, wrong-zone and unsupported inputs cannot
establish destination tenancy. No public RemoteEvent or broad movement bounds
bypass. Ferry and Stormglass prompt routes retain prior rules.

## Verification
Full actual strict linked scene (tools/sim/linked_main1.luau): both players walk
simultaneously at <=18 studs/s, A no-prompt same-coordinate z128 one generation,
B four actual held starter birds stopped z123.6 with no loss/payout, real A
north route captures/bank exactly +1 physical/+1 wallet/+8 tokens (starting
tokens40), outer carried bird reverse block retained, ordinary bank, return
walking to starter, real jump lands safely then crosses, independent forged
zone/direct outer warp denied. Existing 20 strict scenes (map expansion,
scenic boundary, map transit, main1_slice, larger_wave_clearance, lag_hitch,
accepted_movement_evidence, starter_jump_upgrade, stormglass_route,
stormglass_certificates, jump_service, first_trail_earned, first_trail,
pier_dash, lantern_echo, obby_gate, weather, expanded_rarity, wardrobe_visuals,
loading_screen) verified; two old absolute-coordinate fixture references fixed
and rerun. Main1 giant and real stage3 breaker and stage4 tsunami actual
clear/land/bank + below-tier rejection; full earned Stormglass and Citadel
remain. Pure map/landscape/route/hazard/wave/transit geometry and check.py pass.
Native Studio visuals/input/physics/camera/performance still not verified.

## Full ledger source reconciliation (ef07467)
Present and actually tested in gameplay source: center-light fade correction,
warm dock palette/restoration, bright perimeter, loader fallback, four slots,
fusion, weather 30min/8min, 20% variant/250x/10x, 12 species, actual earned
odds/inventory/shop/certificates/rebirth, repeatable obby350, FirstTrail/Pier
Dash/Lantern Echo, safe motion/hitch, full earned Stormglass/Tide progression.
Not final/absent in current gameplay: noncanonical older egg visual B,
sculpted common-pet B, other held broad Claude visual modules, final native
screens/performance/mobile, group publish, real persistent migration, paid
random or fixed-price Robux production. Separate art consolidation explicitly
owns these visual variants; do not merge broad old source or claim native
quality based on these source/simulator results.

## Follow-up independent visual geometry QA
The independently verified 5888dbb gameplay had coplanar visible floor overlaps
where new promenade met original starter beach and north island, and where
arrival plaza met the north island. Those may cause native depth flicker.
Also the old Coral Watch decorative base was on the newly connected entry.
Narrow source fix: same actual collision and support at Y6, hidden physical
promenade/plaza; full-depth render-only sand top Y6.03, green inlay top Y6.06,
wood top Y6.08, raised trim/arrows; no duplicate center-path plane. Exact
meeting edge at z124, no gap or overlapping visible deck halves. North island
and starter geometry unchanged. Tower shifted laterally +34 studs, all four
tower parts moved together, radius8 base entirely inside island and separated
from the actual centerline and rescue spots. Actual strict builder checks
visual top heights and unchanged collision footprint/count, no native claim.
