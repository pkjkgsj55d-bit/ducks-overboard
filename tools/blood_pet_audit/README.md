# Optional Blood practice pet economy audit

Standalone developer QA using the existing Blood 0.0.28 compiler. Roblox runs Luau, not Blood; this package audits the **practice integration candidate** (expanded roster based on 67fc361) and never loads Roblox, modifies gameplay, saves, or installs tools. Before the candidate merges, canonical may legitimately fail these updated fixtures.

From this folder, with existing Blood 0.0.28, Python and Luau available on PATH, run:

```sh
python verify_catalog.py
blood --frozen check
blood --frozen test --engine vm
blood --frozen lint
```

For isolated development, set BLOOD_DB to a separate cache directory outside the Git checkout (the Blood store is store-backed); the frozen flag prevents package updates. No external packages are used.

The adapter verifies the actual Luau PetCatalog species, costs, starter/rescue tokens and seven-tier rarity weights (30/30/20/10/5/4/1) against Blood fixtures. It then runs runtime_probe.luau against the real pure WorldEvents, PetInventoryPolicy and PetRules code, comparing normalized luck weights, exact 20% independent earned-event outcomes across all six events, strongest-only 250x duck credits/10x weight luck, max four slots and three-for-one fusion. It checks effective versus base weights, protected equipped copies, replay safety, bank credit snapshots and unchanged rescue-token rate. The Blood VM independently exhausts all 40,000 outcomes of base and boosted Harbor/Rift pools and tests all 10,000 variant rolls; its checks reject invalid inputs. Fixtures are deliberately strict: update and audit together if product requirements change.

No claim of live DataStore persistence, runtime transpilation, real Studio camera/render, multiplayer or UI behavior. The separate Luau server/test suite and disposable Studio checks are still required.
