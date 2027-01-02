# Option B's start plaza for active-testing c78b852

Apply in order with `git am`. Looks only. No server code, collision, rewards, boat, taps, travel or wave changes.

1. `0001-arrival-garden.patch`: lawns and flower beds on both sides of the promenade, eight blossom trees that sway, two arcs of water beside Skipper, a white duck with five ducklings walking round the plaza, four balloons, a low rope fence above the lagoon and a daytime rainbow. Skipper, the life ring, the compass, every sign and every path stay. It replaces the three beds and two trees in `CaptainsCove`. The welcome column is slimmer, and a second cream path crosses the lawn.
2. `0002-harbor-meadow.patch`: details on the eight duck fields. This is the meadow part of `for-active-0e4e2cc/0001`, on its own. Do not apply both.

Cost: 727 small parts for the garden, none of them collide, cast shadows or answer queries. Light effects removes more than a quarter and stops all movement. Everything leaves the world outside the starter harbor and during the secret course. The harbor build stays at 1,449 parts, under its limit of 1,450.

Checked: `tools/check.py` and `tools/check_waterfront.py` pass, and so do the scenes. The new `arrival_garden` scene checks the plants against the real decks, planters, sign posts, paths and Barnaby's corner. `main_spawn_hub_setup` fails on its own, as it does on the unchanged base, because it is a helper and not a scene.

The two pictures are drawn by our own previewer from the real parts. They are not Studio pictures: signs have no text and the lighting is a stand-in. This version has not been seen in Studio, and its frame rate has not been measured.
