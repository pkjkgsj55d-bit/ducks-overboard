# Main 1 Rescue Expanse - 2026-12-31
Owner requested 300% linear collecting area and about nine times as many ducks. Spawn hub/egg market/earned portals and original docks remain. Isolated integration: no publishing or monetization changes.

## Actual construction
- Existing dry rescue area (old Starter+Outer, excluding non-rescue Grand Plaza): 109,764.875 sq studs. New: 978,648 sq studs, 8.9158576x. Starter rescue union 99,366; Outer 879,282. Outer horizontal extent 514 -> 1,550 studs (3.01556x), depth from seam 553 -> 1,551 studs (~2.8x). Usable floor, not sea/bounding box.
- Eight actual 100x100 Starter cells at x+-180/+-300,z+-58; visible grass/sand walks, raised named signs, decorative lamps and radius18 bank rings. Two 246x24 continuous trunks connect existing east/west beaches to collectable land.
- Eight actual Outer radius175 islands at x+-600,z420/780/1140/1500, with themed banks and route landmarks. Two 178x26 horizontal bridges attach existing east/west islands; six 32x18 seam bridges join adjacent satellites. Original linked Main1 boardwalk remains.
- Main1 sites 78 ->702 exactly: Starter47->423, Outer31->279. Existing sites within each map retain order; later maps each remain9. No new paid reward or direct grant.
- Existing four Starter breakers and original live Outer South giant-wave challenge unchanged. New districts calm for practical local collecting. Existing gates, physical unlock progression, loading and later map layouts unchanged.
- Local bank rings are legitimate server banks. Accepted motion, horizontal/vertical budget and real support raycast remain required. Unsupported fresh arrivals at far banks fail. FirstTrail/HUD/stamina use actual local banks; no warp or new payout rule.
- Exact old static geometry comparison against prior3e96a7d: only water sheet extended and seven noncolliding sign parts each in Honey/Bluebell re-angled clear of new bridge; otherwise all old static geometry identical. Repositioned backdrop terrain outside new usable floor, 168 same cosmetic perimeter parts around enlarged Main1, later sea intervals disjoint.

## Evidence
- Shared RescueCellLayout defines exact cells, deck/bank predicates and spot catalog.
- tools/check_main1_expanse.py --baseline verifies all eight generated floors, both trunks, quarter-stud route samples, original geometry and sign clearance.
- tests/map_expansion.luau measures exact union, old linked map, all route bridges, terrain, old gates and unchanged waves.
- Strict tools/sim/main1_rescue_expanse.luau uses actual generated Harbor and runtime Outer parts and real Dock/Jump/Pet/MapTransit: fresh spawn->bank->expanded starter capture->local bank exactly +8 tokens/one saved->old bank->free physical Outer seam->farthest x600,z1500 capture->new bank exactly +8/one saved->1080-stud actual return. Independent peer far-bank warp fails.
- Strict expanded_starter_geometry, multiplayer_supply, supply_visual: all site footprints, 4 then 2 player local bank cooldown/receipt, bounded client representation and 120 flock overflow.
- Builder: 1,273 runtime parts, 49 walkable supports plus4 seabeds; static starter 1,203 parts,30 supports plus4 seabeds. Broad authored floors instead of dense collision lattice.
- Unsupported test formerly x120,z0 now actual deck, so replaced with three genuine unsupported gaps plus positive x120,z0 assertion. Actual map builder test retains all old gate/sign/wave checks and asserts exact16 extra supports/8 banks.
- Source-derived matched-scale topology: art/review/Main1RescueExpanseTopology.png and .svg, generator tools/render_main1_expanse_topology.py; not native screenshot.

Native Studio device performance, true network latency and visual screenshots still require native verification. No publication, canonical changes or paid actions.
