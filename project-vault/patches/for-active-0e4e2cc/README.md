# Looks-only patches for active-testing 0e4e2cc

Apply in order with `git am`. Neither touches server code, collision, progression, receipts, Eclipse or the hatch.

1. `0001-harbor-meadow-stars-sea.patch`: five client scripts and `Stars.luau`. Life on the eight harbor duck fields, twinkling stars, the moon's path on the water, moon jellies by the piers at night, and sea and grass colors for every event and weather. The reef half of our meadow is left out, because `OuterLife` already has one.
2. `0002-duck-behavior.patch`: `Ocean.luau` only. Duck bodies are reused instead of rebuilt, and far ducks use fewer parts. Ducks sleep at night, splash in rain, look up during events, and hop when their player jumps. The shared waves are unchanged.

## What still looks different from our All-In-One file

| Area | All-In-One | active-testing |
|---|---|---|
| Start plaza | Grass lawn, two cream paths, slim column, flower beds, duck balloons, rainbow | Captain's Cove, compass rose, wide column |
| Starter waves | One smooth roller with rounded ends and a glowing lip | Stepped breaker. The hit test follows its boxes, so the looks and the hit shape have to change together |
| Outer waves | Rounded swells | Earlier shape |
| Top panel | Slim bar on phones, opens when tapped | Full panel |
| Place names | Big name when you enter an area | None |
| Flock | Count over each line | Count on the overflow label only |
| Later worlds | Aurora glow, one shared lamp script | Own versions |
| Sound | Our own recordings stay silent until they are uploaded and approved | Not included |
