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

## Living things

- **Ducks** (`Ocean.luau`): every duck is posed part by part. They blink at uneven times, look around, watch you when you come close, wag, and now and then shake out their wings. Following ducks bob their heads as they walk. Ducks beyond 34 studs hold a simple pose.
- **Pets** (`PetMeshes.luau`): the four common pets blink. A sculpt blinks if its eyes are one piece made of the `Eye` material, with shines in `Glint`. The mythic pets have no eyelids, so they don't blink.
- **Wildlife** (`Wildlife.client.luau`): five gulls that glide and flap, a shy crab on each beach, and butterflies. All placed from `Config.Lanes`.
- **Plants** (`Ambience`, `Cozy`): whole palms lean with their fronds, parasols rock, and dune grass bends in the wind and around your feet.
- **For new maps:** give any plant part or model under `Harbor` a number attribute `Sway` (1 is normal, up to 3) and it leans in the wind from its base. No code needed.

Light effects turns off wildlife and plant movement. `python tools/sim/run.py living` checks all of this except the pets, which `pet_models` checks.

## Beaches with their own character

`src/client/Beaches.client.luau` gives each beach something of its own, taken from its pier's name: a picnic among poppies, beehives with bees and daisies, a painter's easel by lilacs, and a brass telescope by bluebells. It is local and never collidable, stays on the sand clear of the path and duck spots, and only the nearest beach is drawn (72 to 88 parts). A beach is built the first time you come near it and then kept in memory, 309 parts once all four have been visited. Light effects hides the flowers and bees but does not free their memory. Scene: `tools/sim/beaches.luau`. Not seen in Roblox Studio.

## Nature on the bigger map

`src/client/OuterLife.client.luau` adds trees, swaying plants, butterflies and small animals (crabs, frogs and rabbits that hop, rest and blink) to every island in `MapExpansionPolicy`, colored to match each one. It keeps clear of routes, shelters, landmarks and duck spots. Trees show from about 210 studs away. Plants and animals are drawn only on the nearest island, and each island is built when it is needed. Only the current and previous islands keep their small things, and islands more than 420 studs away are freed, so under 800 parts stay in memory. A rebuilt island looks the same as before. It is local and never collidable, with no remotes or rewards. Light effects hides the small things and holds the trees still. Scene: `tools/sim/outer_life.luau`, which skips when the bigger map is not in the tree. Not seen in Roblox Studio.

The later worlds (Embervault, Aurora) have their own nature themes in `OuterLife.client.luau`. A palette without a theme falls back to the harbor one. Nothing grows near an entry in `MapExpansionPolicy.Gates`.
