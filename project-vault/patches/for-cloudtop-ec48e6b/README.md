# For the Cloudtop review draft ec48e6b

`0001-spawn-landing.patch`: the same fix as `for-active-48e4a08/0002-spawn-landing.patch`, for this draft. The new scene `spawn_landing` fails on `ec48e6b` and passes with the patch. check.py, `outer_first_rescue` and `first_outer_objective` pass. The rest of the scenes were not run on this draft. `main_spawn_hub` fails with and without the patch, because it still expects the message "1/3 Find a duckling". Not seen in Studio yet.
