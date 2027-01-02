# Active Testing — one shared playable version

Owner direction (2027-01-01 20:34 ET): all approved passing updates from Claude, Codex and Dot must roll forward into one always-current test version. This is not the production experience.

- Source: [active-testing](https://github.com/pkjkgsj55d-bit/ducks-overboard/tree/active-testing).
- [Always-current .rbxl](https://raw.githubusercontent.com/pkjkgsj55d-bit/ducks-overboard/refs/heads/builds/DucksOverboard-Active-Testing.rbxl). Download a fresh copy after a promotion; Studio File > Open from File > Play.
- [Manifest](https://github.com/pkjkgsj55d-bit/ducks-overboard/blob/builds/ACTIVE-TESTING.json): exact source, SHA256, byte size, checks, known issues and date. Verify local bytes against the manifest. An immutable named copy of every promoted artifact is retained on builds.

## Promotion checklist
1. Read MASTER_TASKS and existing active source/manifest. Identify each latest approved passing source delta and map dependencies. Keep actual Codex locally retained work and Claude's alternate work visible in the ledger until integrated or a specific blocker is proven. Do not automatically replace better existing modules or lose a newer bugfix.
2. Use isolated branches/worktrees based on current active-testing. Review scopes separately, compose tested patches rather than bulk-replacing source; never mix speculative paid, save or movement changes into a visual patch. Pure unbound prototypes and diagnostic variants are not gameplay features.
3. Verify exact composed tree with full checker, affected real simulator scenarios and appropriate independent/native comparison. If a known issue remains in an otherwise useful testing build, name it clearly; don't mark it fixed or call the game production-ready. Preserve all prior regression suites and hashes.
4. Check active-testing and builds refs have not changed. Fast-forward only. Build exact commit, add an immutable artifact and update DucksOverboard-Active-Testing.rbxl + ACTIVE-TESTING.json together in one guarded builds commit. No force pushes. Verify remote stable and immutable bytes match exact artifact. Main/live/prod unchanged.
5. Post exact source/hash and material changes/blockers in #34 and the master ledger. Both owners use the same stable link and verify the same hash; do not claim someone's Studio was opened without evidence. Do not overwrite an actively edited place.

Native jump reset reproduced on initial `3c967e2`; preserve reproduction and prioritize correction. Other separately reviewed visual changes may continue without weakening flight, hazard, pickup or portal authority.

## Major visual approval (owner 21:42 ET)
Do not promote major art/UI/lighting/animation overhaul until owner receives visual graphics of every viable option (native preferred, source proxy labeled) and explicitly selects winner. Build and test draft variants in isolation; routine bug fixes may continue without changing visual direction. Preserve actual collision/progression and report performance/visual gates.

**Owner clarified native visual review (21:50 ET):** show actual Studio Play screenshots for major options; preliminary diagrams/Blender proxies alone are insufficient. Owner picked B Claude's fuller plaza from matched native captures; integrate only chosen art after native fidelity/performance review. Windows launcher uses current official Studio executable and exact hash target; stale Downloads files are not the active launcher. Routine jump bugfix remains separate.
