# Expedition ducklings

Original Codex local art pass at 2cc9e1e continued the passive skills build at a02430e. This independently reconciled version is based on shared 3c967e2 and preserves its newer Harbor bank-label typography; original native performance limitations remain. It changes the waiting ducks in Outer Harbor, Stormglass, Embervault and Aurora. The home harbor and server scripts are unchanged.

## What to look for

Approach a waiting duck from the bank. Its resting pose faces the approach, including the smaller banks on Outer Harbor islands. Walking past a nearby duck should reveal a glance, a blink and a short wing lift. The duck has a lighter bib, two-piece bill, cheek patches and layered wing feathers. The existing district crests move with the head.

The movement is decorative. A glance does not signal that a pet can collect a duck. The pet timer and confirmed pickup still come from the server. Collected sites and sites waiting for a refill stay empty.

## Rendering cost

The new models use 16 parts each, or 17 with a crest, up from 8 or 9. The Outer and Stormglass renderers build up to 10 new models on arrival and six per update afterward. They reuse the existing species pool and still show at most 36 nearby birds, or 14 in FX Light. Animation is limited to the closest eight within 32 studs. More distant birds settle once. The two later routes use the same distance cutoff and have widely spaced sites. FX Light leaves every waiting bird still with open eyes.

## Local checks

The project checker passed. Rojo mapped the shared duck module, both route renderers and the existing shared script mapping once each. Simulation scripts were absent from the place mapping.

Run `python tools/check.py` and then `python tools/sim/run.py` with each scene name separately. All ten scenes passed.

- expedition_ducks, outer_rescue_pool, supply_visual
- passive_hud, passive_pets_current
- harbor_district_visual, main_spawn_hub, captains_cove
- stormglass_route, sequential_portals

The expedition_ducks scene sampled 5.5 seconds of poses in each zone. The wing tip rose by 0.38 to 0.48 studs relative to the body. The test checked eye highlights during blinks, turns toward either side, bill and crest alignment, nonphysical parts, private carry and refill bits, and teardown. No new instances appeared during stationary animation.

The outer_rescue_pool scene found three moving ducks near a cluster and none at the island bank. Switching to FX Light settled the three poses once with no further transform writes. The simulation reused 17 models on the crossing between sampled islands and verified the new facing angle at the destination.

## Remaining checks

No desktop apps were opened for this unattended pass. Verify the approach view, blink timing and wing motion in Studio. Measure the cost of the added detail on a phone and check two live clients with different private pickup states. The Claude brief was previewed offline only. No external review or publication occurred.
