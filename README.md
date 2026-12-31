# Ducks Overboard!

Can you bring six ducklings back before the wave catches you?

Walk up to a duck on any pier. Lead it inside the turquoise ring under the lighthouse. Head farther out for a larger flock, jump the white crest, or race back early. Friends can rescue the same birds without stealing them. Together, save 24 for 12 seconds of double stars. Chase the golden duckling, jump waves with ducks in tow for extra stars, finish orders and climb from Paddler to Sea Legend.

## Play locally

Use the [.rbxl from the private builds](https://github.com/pkjkgsj55d-bit/ducks-overboard/releases) when available, or build from source below. Open in Roblox Studio, press Play. Standard walking and jump work. Flock opens the log, earned hats, sound and effects. Keyboard F and gamepad Y also toggle it. Stop with Shift+F5. Saves, analytics uploads, purchases and publishing are off in practice.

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
