# G10 larger southern wave verification - actual source strict simulator
Exact base 67fc361967ee5c9da51865d5b643d6cd09ac4ac7 (Stormglass truthful gate copy). Test-only branch, no runtime code, policy, reward, geometry, purchase, manifest or live changes.

## Actual exercised progression and results
Run `py -3 tools/sim/run.py larger_wave_clearance` in the normal Windows dev environment. Uses actual Dock, PetService, generated map geometry, MapTransit, SecretObbyCourse, JumpProgressionService, Main1HazardRules and local wave renderer. Actual physical rescue/ordinary banks earn XP; two actual obby completions provide 700 fixed credits while XP/physical/tokens stay unchanged. No profile injection, debug grant or synthetic wallet. Strict test path and raycast are analytic fixtures, not native Roblox physics.

| Encounter | Earned stage / actual Humanoid | Actual crest cycle | Result |
| --- | --- | --- | --- |
| Breaker (24 above deck, speed28) | 2 / 82, XP58 lifetime718 at starter check | 20 | Real Wave loss at valid below-tier jump, no Leap/XP/physical/credit/token |
| Breaker | 3 / 104, XP177 lifetime755 | 29 | Full 6.4 band opposite-edge clear, actual deck landing one Leap; +2 daring worth only, then real bank +2 physical/+2 ordinary credits/+16 tokens |
| Tsunami (38 above deck, speed34) | 3 / 104 | 30 | Real Wave loss, no Leap/XP/physical/credit/token |
| Tsunami | 4 / 128, XP504 lifetime853 | 45 | Full band clear, actual deck landing one Leap; +2 daring worth only, then real bank +2 physical/+2 ordinary credits/+16 tokens |

Analytic jump uses actual current supported power, 20 studs/sec outward, 30Hz samples, centers moving crest about ballistic apex. Stage3 measured apex27.5627 and stage4 apex41.7333 above deck; below-tier stage2 breaker peak16.8777 and stage3 tsunami peak27.1693 before real server wave recovery. Actual shared current forecast identifies live correct class and denies clearance below tier; higher-tier launch is within its reported full-band window. All failure cases are actual Wave event (not generic movement reset), lose actual carried flock, no instant payout or XP. Successful landing emits exactly one real Leap, no repeat during additional landing frames or bank frames; bank requires physical flock. Existing per-wave/cycle replay and flight authority regressions stay intact. Current permit/certificate economy unaffected.

During real active larger encounter, actual local live LowFX renderer has exactly one south lane, four allocated parts, two visible essential body/crest, exact 104 span x 6.4 band top30 breaker/top44 tsunami, noncollide/query/touch, cleanup on return. This is strict geometry, not visual pixels or frame time. Separate actual stage1 second player walks north and captures a real duck while southern tsunami is active; no fake wave or Leap, ordinary +1 physical/+1 credit/+8 tokens and safe return; A receives no cross-player reward. Other safe routes remain available as previously implemented.

No geometry/authority mismatch found, therefore no runtime edits or bypass needed. Native disposable Studio Play still needed for actual avatar replication, jump controls, wave visibility/latency, mobile/LowFX and timing feel. No native frame/FPS claim.
