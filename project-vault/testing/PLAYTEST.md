# Blind playtest • QA-01

Build from develop. Record SHA and Studio version. Open build/DucksOverboard.rbxl locally. In Test choose Server & Clients, set two clients, start. Run solo once too. No API access required. Keep the project private. For a fresh tester, hide this script and watch quietly. Never record a face, chat or account info.

1. Time from movement control to finding a duck, bank, first jump and second departure. Ask what they expected only after observing. Can they identify safe ground and danger while muted?
2. Both players walk to the nearest Poppy duck on the same tide. Confirm each gets one follower. A banks, B is hit by a wave. A keeps credit, B loses only the unbanked trail, total increases by exactly one. Check respawn, simultaneous banks and locked hat requests.
3. Lose a wave, then clear one. Collect both side spots at 55, reach the island, turn home. Six birds give 21 stars absent every bonus. See [crew goals](../CREW_GOALS.md) for the golden duck, wave, order and paired bonuses. Check a 24-rescue crew threshold, 12-second multiplier and that the triggering delivery is scored before activation. Leave and reconnect during a trip. A remaining player must never get stuck.
4. Check phone emulator in both orientations at narrow width and on an actual phone once private access exists. Check jump clearance, menu reach, words, touch overlap, contrast, reduced effects, silent play, keyboard and gamepad switching. Compare 0/100/200 ms latency when available. Inspect Developer Console and MicroProfiler. Watch the tower at spawn.
5. Report in QA-01.md with actual passes, failures, blocked tests, repro, expected vs observed, clip without names if consented and proposed priority. Never label emulator results as hardware.

## Decision rule

Directional pilot, not a benchmark. With 10 fresh eligible players across at least two input modes seek 8 first banks within 30 seconds, 6 voluntary second departures in 60 seconds, 5 attempts beyond the second duck in 3 minutes and 0 progression-loss defects. Track confusion and exits even on passing runs. If below threshold, change cues first. If they understand but still leave, change the route decision. Hold map expansion and monetization until a repeat pilot supports them.
