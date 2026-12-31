# Harbor landscape

Hillier, more natural background, requested by Brandtonian333. Built on `076a09a`. **Not yet seen in Roblox Studio.**

- **Terrain:** 20 islands from one height map in `src/shared/Landscape.luau`: eight green islets, eight hilly islands and four hazy ridges. The server writes them once at startup, one island per frame. They replace the 12 old rock clusters.
- **Scenery:** four fishing villages with jetties, two lighthouses, two windmills, trees, fishing boats and gulls in `src/client/Scenery.client.luau`. Local to each player and never collidable.
- **Light effects** hides the trees, gulls and light beams, about half the parts.
- **Untouched:** piers, collisions, waves, HUD, pets and lighting settings. Soft clouds are new.

## Checked

- `python tools/check.py` passes. New tests confirm open water within 150 studs, terrain inside Roblox's size limit, and boats that never run aground.
- Server and client scripts ran in a simulated Roblox with strict API checks. About 750 local parts, 248,000 solid terrain voxels.
- Harbor parts dropped from 889 to 713.

## Check in Studio

1. Islands only appear after pressing Play, because terrain is written at startup.
2. Stand at spawn and on each pier. Do the hills look natural, and are waves and ducks still easy to see against them?
3. Watch the first few seconds on a phone. If joining stutters, remove the four ridges first.
4. Compare frame rate with Light effects on and off.
