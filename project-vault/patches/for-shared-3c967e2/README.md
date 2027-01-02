# Looks only, for shared `3c967e2`

One patch, made on exactly `3c967e2`: `git apply 0001-looks-only.patch`. It has no boat, movement, reward, paid or saving change and no uploaded sound ID.

| What you see | Files | Moving or extra parts at once |
| --- | --- | --- |
| Day and night, 12 minutes each, with moon, sunrise and sunset. Light by place and by event | `Sky.client`, `DayNight`, `SkyClock`, `PlaceMood` | None |
| Twinkling stars, shooting stars, a path of moonlight on the sea | `NightSky.client`, `Stars`, `MoonPath.client` | Small fixed pools |
| Rain, fog, mist, breeze and storms with puddles | `Weather.client`, `shared/Weather` | Fixed pools |
| Red moon, strange sun and eclipse, replacing the one fixed ball in `WorldEvents.client` | `EventSky.client` | Fixed |
| Lamps that light up at night, fireflies | `NightLamps.client`, `NightLife.client` | Fixed |
| Start plaza: lawn, paths, compass, fountain, flowers, big duck | `ArrivalGarden.client`, `Tap`, `tools/world.py` | 752 |
| Flower meadows on the rescue fields, reefs in the Outer Harbor | `Meadow.client`, `RescueCellLayout.Reef`, `OuterLife.client` | 834, at most 3 fields out at a time |
| Koi ponds, a whale offshore | `Ponds.client`, `Whale.client` | 140 and 85 |
| Sea color by weather and place, softer aurora, animals that rest at night | `SeaMood.client`, `AuroraSky.client`, `Wildlife.client` | None added |

**Lifecycle.** Everything is made on the client, anchored, without collision, touch or queries, and removed when its script stops. The start garden, meadows, ponds and whale also go away in other worlds and during the secret course. Light effects removes the extras and stops their motion. With Light effects there is **no lightning**: no bolt and no sky glow.

**Sounds.** Only files that ship with Roblox (`rbxasset://sounds/`): soft rain and wind, distant thunder, a flower chime. All follow the sound switch. If the owner wants none, remove `loop(...)` in `Weather.client` and the `Sound` blocks in `Meadow`, `ArrivalGarden` and `Whale`.

**Decisions for the owner.** The day gets a real night (12 minutes), where the shared game is always bright. The plaza center changes from teal to lawn, and the big column gets slimmer because the camera went black inside it.

**Studio only.** The workspace attributes `TestTime`, `TestWeather`, `TestEvent` and `TestBolt` preview looks and do nothing in a published game.

**Tested.** `tools/check.py` and 122 simulated scenes on this base. Most of these looks were also seen in Studio as part of our own version, where the lowest graphics setting ran at about 60 frames a second. **This exact combination has not been opened in Studio.** Two changes are not seen in Studio at all yet: puddles on top of the grass and the closer lightning.
