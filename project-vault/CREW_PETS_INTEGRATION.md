# Crew goals + cinematic pet integration

Merge inputs: polished pet branch at 9467962, teammate crew goals develop at af3fa21 (PR #5). Local isolated feature/crew-goals-pet-integration branch only; no direct main/develop writes or Roblox release.

- Preserve all incoming gold schedule, wave jump bonuses and stars-at-risk, Orders/Swap, ranks, living lagoon, paired returns and six hats; compact rescue journal and cinematic pets/harbor remain.
- Merge remotes: Swap alongside PetAction/PetState/PetEffect. QA-01 safety-loss feedback now uses actual lost count, while phase cancellation still runs. Buddy cleanup, news, save schema and rank progression retained.
- Shared server-authoritative capture helper handles physical contact and bounded pet skill pickups consistently, including active golden arrival refill, per-player availability, carriedGold and lastGold, capacity/dedup. Existing pet tokens remain eight per banked bird, independent of golden/wave/order/buddy star bonuses. Preview targets remain isolated.
- Initial merged verification: 25/25 base+crew groups, 8/8 pet groups including shared golden skill capture, all-source compile (4 KLOC), shared analyze, 11 constructor aliases/6 exports, Harbor 889 parts/13 walkable, binary header, actual catalog independent Blood fixtures. World source, PetCatalog and PetRules byte hashes match polished branch. Real Studio rendering, networking, mobile controls and live DataStore behavior still require tests.
