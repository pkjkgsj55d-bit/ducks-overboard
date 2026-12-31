# Ducks Overboard!

Can you bring six ducklings back before the wave catches you?

Walk up to a duck on any pier. Lead it inside the turquoise ring under the lighthouse. Head farther out for a larger flock, jump the white crest, or race back early. Friends can rescue the same birds without stealing them. Together, save 24 for 12 seconds of double stars. Chase the golden duckling, jump waves with ducks in tow for extra stars, finish orders and climb from Paddler to Sea Legend.

## Play locally

Use the [.rbxl from the private builds](https://github.com/pkjkgsj55d-bit/ducks-overboard/releases) when available, or build from source below. Open in Roblox Studio, press Play. Standard walking and jump work. Flock opens the log, earned hats, sound and effects. Keyboard F and gamepad Y also toggle it. Hold Shift to sprint and press Ctrl for shift lock. On a controller, click the left stick to sprint and press D-pad left to lock. Phones get RUN and LOCK buttons. Stop with Shift+F5. Saves, analytics uploads, purchases and publishing are off in practice.

## Collectible pet expansion (local preview)

- Start at the lighthouse ring. Harbor Egg is northeast of spawn at (8, 9, 8), 40 tokens; Rift Egg opposite at (-8, 9, 8), 90 tokens. Players begin with 40 tokens and earn eight per rescued bird. Egg panel shows exact odds (two pools, four chase pets; in-game rescue tokens only).
- Pets panel: P / controller LB / onscreen Pets button. Equip or unequip one pet from the collection; it follows the owner. Aim, Q / controller X / touch Skill to activate. Redline Jackal: Q adds up to five marked pickups, R / RB commits, T / LT undoes. Other chase skills recast with Skill.
- Gravestar uses a timed orbit release; Redline draws pickup routes; Cathedral catches waves inside a localized shelter then spends charge down an aimed lane; Hydra records validated movement, then replays three staggered pickup echoes. Common/rare pets scoop nearby pickups. Skills preserve the flock cap and personal rescue availability.
- In Roblox Studio, F8 or the pet panel's Studio preview opens Play Hatch / Try Skill for all four chase pets. Skill previews spawn separate practice pickups, do not award pets or mutate the live economy. Hatches are skippable; LowFX preference limits effects. All saves remain disabled in the practice build.
- Source branch: feature/collectible-chase-pets. Owner approved public GitHub feature-branch sync; no merge into main/develop and no Roblox release or publication.


## Reproduce the build

Use Python 3.10+, [Rojo 7.8.1](https://github.com/rojo-rbx/rojo/releases/tag/v7.8.1), [Luau CLI 0.751](https://github.com/luau-lang/luau/releases/tag/0.751), Git and Roblox Studio. Keep executables on PATH. No game runtime packages or plugins are needed.

```sh
git clone https://github.com/pkjkgsj55d-bit/ducks-overboard.git
cd ducks-overboard
git switch develop
python tools/check.py
```

On systems that call Python 3 `python3`, use that instead. Output is `build/DucksOverboard.rbxl`. For a build alone run `python tools/build.py`. Regenerate after geometry changes. Optional live workflow is `rojo serve` after generation, with the matching reviewed Rojo plugin in a **disposable local place** only. Keep generated instances out of hand-edited places. Never sync two writers to a shared live place.

## Handoff

- [Start here](project-vault/INDEX.md) for live state, tests, risks and owner decisions.
- [Claude Code onboarding](CLAUDE.md) for the second maker.
- [Contribution and recovery](CONTRIBUTING.md) for both humans and assistants.
- [Project board](https://github.com/pkjkgsj55d-bit/ducks-overboard/issues) for task claims.
- [Evidence behind the game](project-vault/DECISION_LOG.md) and [45-game panel](project-vault/research/SNAPSHOT.md).

Private work in progress. No public publication or reuse license is granted.
