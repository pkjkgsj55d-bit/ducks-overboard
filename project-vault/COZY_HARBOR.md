# Cozy harbor

Goal from Brandtonian333: a calm, beautiful place that feels like home, with music, light and scenery that match. **Not yet seen or heard in Roblox Studio.**

- **Waves** (`Ocean.luau`): a curling face, a foam lip, spray and trailing foam. Every wave has the same solid shape, which matches the server hit box and jump height. Only the foam and spray change between a clean, a calm and a foamy wave.
- **Ducks** (`Ocean.luau`): pale breast, layered wings, split bill, feet, and one signature item per species, such as Sunny's sunglasses. Waiting ducks ride over breakers.
- **Sky** (`Sky.client.luau`): bright day to a warm golden hour and back every ten minutes, shared by everyone. It never goes dark, following the game owner's bright and colorful direction. Sets the local `Dusk` attribute from 0 to 1 for other scripts.
- **Music**: held back. The game owner asked for original or authorized audio only, so no track IDs ship here until the owner approves a source.
- **Details** (`Cozy.client.luau`): lanterns and bulb strings that warm up at dusk, a campfire with log seats on each beach, sandcastles, shells, starfish, dune grass, fireflies and leaping fish. About 610 small parts and 28 lights without shadows. Light effects drops the small pieces, lights and movement.

## Side-course gate

`Dock.server.luau` now supports `SecretObbySession`. Without that module nothing changes. With it, a player can enter only when they carry no ducks, the harbor leaves them alone while they are away, and their movement history is cleared for the return. Normal anti-teleport checks are unchanged.

## Checks

`python tools/sim/run.py scenery` runs these scripts on the real built harbor. It checks for errors, that no detail collides, the full light cycle, and the gate. `python tools/sim/run.py obby_gate` runs the harbor, pet service and real course together with two players: refused while carrying ducks, three laps in a row, both inside at once, a fall, and leaving mid-run. It needs the PR 27 and PR 30 sources and prints SKIPPED without them. Previews were drawn from the same parts in an outside renderer, which shows shapes but not Roblox lighting.

## Look at in Studio

1. Is golden hour bright enough to read waves and ducks?
2. Does the center lighthouse stay solid when you stand under it?
3. Frame rate on a phone, with Light effects on and off.

## Cost

`two_players` moves about 21,600 parts a second, against 18,500 before this work and 40,000 in the first draft. Distant waves and ducks update less often. This counts simulator work, not frame rate.
