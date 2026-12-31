# Carry capacity from equipped pets (test-only source)

Scope: base c78dab2 Harbor District Polished. No live persistence or publication. The active Skill Tides PetService/PetVisuals work remains separate. The intended owner-facing behavior is higher real personal flock capacity when pets are equipped, not a currency grant.

## Exact policy

- Base 6, max 24 physical carried ducks. Up to four private validated equipped rows: Common/Uncommon/Rare +1; Epic/Legendary +2; Mythic/Secret +3. Gold adds 1, Diamond 2, Prismatic 3 per equipped row. Normal adds 0. Equipped event variant multiplier and luck are unchanged and do not multiply capacity.
- Only synchronous server-owned proof from Pet.zoneEvidence drives the carry check; validates contiguous at most four owned stack keys, counts, identity/tier/rarity. Attributes are display-only. Invalid or missing/unavailable proof fails closed to base. The capture callback re-reads current private inventory; no stale equip state between frames.
- If equipment is reduced while carrying more than the new capacity, **the real flock stays** and any further capture is blocked until below capacity. Normal accepted movement/ownership, taken states, per-player real pickup IDs, ordinary bank, water/wave/obby/transit rules remain unchanged. Empty-flock portals still require actual zero carried ducks.
- Existing unboosted first-six triangular XP unchanged (1→1, 6→21). Additional real ducks add 6 XP each; at 24, ordinary pre-gold/pre-daring base 129 XP. Crew double, actual golden and legitimate wave bonuses preserved. Tokens always 8 per real banked duck and credited wallet uses existing verified variant/prestige calculation. No synthetic rescues, token or wallet grant. Existing six-flock achievement threshold and two-gem reward unchanged; private evidence maximum raised from old 6 to 24 to avoid the old assertion on a legitimate bigger bank.
- HUD retains six original duck pips at base; with equipped bonus, uses actual count/cap and a clear progress meter `PETS +N`. If held exceeds changed cap, red actual count/cap and `BANK FIRST` message. Meter layout remains separate from count and SAFE counter on a narrow phone.

## Integration boundary

No edit to PetService, PetClient, PetVisuals or Config. Skill Tides is separately active. Its actual skill/passive capture pre-check must replace each old `#p.flock>=C.Limit` with `R.full(p,C)` (preserve other conditions), including the existing `... or n>=max` skill capture line. R.capture independently enforces current cap, but the old early-return would otherwise stop pet skills at six; this is an explicit next coherent union requirement. Optional pet detail can display actual selected species/tier +carry via CarryCapacity.bonus (bounded total remains +18). Do not present preview/unowned as equipped capacity.

## Test method

`tests/carry_capacity.luau`: all 7 rarities ×4 fusion tiers, independently variant behavior, invalid count/key/hole/tier/more than four slots/proof missing, capacity max, 1–6 exact old and 7–24 marginal XP, valid physical 24 bank, invalid capacity callback, remote route >6 caps with actual global spot IDs, old achievement reward and impossible best>24 rejection.

`tools/sim/pet_carry_capacity.luau`: real Dock, PetService, generated map support and Lookout at 320×568, two players. Genuine owned Harbor Hatch/Equip and >6 physical captures, unequip while carrying, blocked further physical capture, full exact bank/token/credit, forged mirrored attribute resets. Base player independently caps at six. Maximum 24 trip uses isolated verified high-tier inventory import proof fixture only (not a production remoting grant or claim of 24 naturally hatched fused pets); then walks through original 24 authentic spot positions and actual server bank, 192 tokens, 24 normal credits, 129 XP before existing crew multiplier, correct meter and bank feedback. Wave/gold schedule intentionally disabled only in this single capacity-focused scenario so it can exercise all 24 physical spots without unrelated timing; production hazards unchanged and independently covered by actual legacy natural hazard/linked/Stormglass tests. Native Studio rendering, controller feel and live save migration are not established.


Final tested: 101 pure assertions; actual generated-map capacity strict pass (2 players, 6/24 real banks); separate actual linked_main1, larger_wave_clearance, stormglass_certificates (402 physical, 1770 certificate credits, Citadel), two_players, expanded_rarity all pass. Full tools/check.py compile/pure/API/Rojo passed.
