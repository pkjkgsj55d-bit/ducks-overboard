# Cozy harbor

Goal from Brandtonian333: a calm, beautiful place that feels like home, with music, light and scenery that match. **Not yet seen or heard in Roblox Studio.**

- **Waves** (`Ocean.luau`): a curling face, a foam lip, spray and trailing foam. They come as a clean one, a small one, then a bigger one. Only the look changes. The hit box, timing and jump height are the same.
- **Ducks** (`Ocean.luau`): pale breast, layered wings, split bill, feet, and one signature item per species, such as Sunny's sunglasses. Waiting ducks ride over breakers.
- **Sky** (`Sky.client.luau`): bright afternoon to golden hour to dusk and back every ten minutes, shared by everyone. Sets the local `Dusk` attribute from 0 to 1 for other scripts.
- **Music** (`Music.client.luau`): four day tunes and three dusk tunes that fade into each other. The IDs come from Roblox's licensed library but were taken from public lists, so **check in Studio that each one plays and that its creator is Roblox**. A track that won't load is skipped. The journal's audio button mutes it.
- **Details** (`Cozy.client.luau`): lanterns and bulb strings that warm up at dusk, a campfire with log seats on each beach, sandcastles, shells, starfish, dune grass, fireflies and leaping fish. About 610 small parts and 28 lights without shadows. Light effects drops the small pieces, lights and movement.

## Side-course gate

`Dock.server.luau` now supports `SecretObbySession`. Without that module nothing changes. With it, a player can enter only when they carry no ducks, the harbor leaves them alone while they are away, and their movement history is cleared for the return. Normal anti-teleport checks are unchanged.

## Checks

`python tools/sim/run.py scenery` runs these scripts on the real built harbor. It checks for errors, that no detail collides, the full light cycle, and the gate. Previews were drawn from the same parts in an outside renderer, which shows shapes but not Roblox lighting.

## Look at in Studio

1. Is dusk bright enough to read waves and ducks?
2. Is the music calm, and is it quieter than the wave roar?
3. Frame rate on a phone, with Light effects on and off.
