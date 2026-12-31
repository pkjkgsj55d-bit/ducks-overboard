# Optional Blood pet odds/economy audit

This is a standalone developer QA package. The Roblox runtime remains Luau (Blood 0.0.28 does not target the Roblox engine). It does not alter the game, saves, or existing Studio playtest procedure.

From this folder, run `python verify_catalog.py` first, then the following from a Blood 0.0.28 environment:

```sh
blood check
blood test --engine vm
blood lint
```

The Python adapter compares the actual Luau catalog to the independent fixtures, so the Blood VM tests cannot silently pass on stale odds. Audit covers all 20,000 discrete outcomes of the two eggs, invalid values, probability mass, starter access and minimum rescue counts. When deliberately changing the catalog, update and review the independent fixtures together. A format change in the Luau catalog may require updating the adapter. Neither this audit nor passing Luau tests proves live DataStore, controller, mobile, or multiple Studio-client behavior.
