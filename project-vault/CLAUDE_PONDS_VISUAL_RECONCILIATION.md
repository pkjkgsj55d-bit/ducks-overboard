# Claude decorative pool reconciliation - practice art only

Exact base: 3c967e2d4fdef9bad9163dab84e65ee79f8c8111.
Source: Claude PR38 b45102d9e1b7a8409e4d1c4e03fb72fcc2f9bfaf, project-vault/patches/on-e090dc2/50-duck-boat-ponds.patch (Ponds.client.luau new blob 8d19efd). Preserve the actual original animals, colors, swimming, frog hops and original 12-pool concept; do not import boat, sprint, currency, rewards, input, server or event changes.

Relative to the original patch, reposition pools away from the actual current walkable layout, refuse any future walkable intersection across the sampling grid; max two nearby animated pools, remove old models before constructing new, suppress for LowFX, obby, death, actual loading GUIs, wrong zone and far distance. Entire model is noninteractive cosmetic only. No new assets, audio, uploads, saving or user-paid services.

Strict generated-geometry scenario checks every one of 12 pool locations against the current map policy and actual exported static starter / generated later-zone colliding parts, each 12-stud square at 2-stud spacing, actual motion, anchored/non-query/non-collision/non-touch, 140-BasePart maximum with two pools active, lifecycle through zone, far, LowFX, actual loading GUI, obby, death/recovery and script cleanup. Run py -3 tools/sim/run.py claude_ponds_visual after tools/build.py. Full checker also required.

Native visual quality, water surface appearance, renderer FPS, camera visibility, and phone play remain unverified. A/B native with current build required before promotion. The alternate All-In-One patch58 is not a source branch; do not merge the old PR38 runtime wholesale. Whale depends on unmerged Tap and old offshore geography; NightLife and NightLamps depend on unapplied sky/event/day-night attributes, so neither is included here. Existing shared Sky remains bright; event weather family must reconcile separately without new rewards, protected music or movement.
