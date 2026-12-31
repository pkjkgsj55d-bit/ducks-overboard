# FIX-01 • Truthful flock-loss feedback

Issue #4, from QA-01 defect 1. Base `9467962`. **Not played in Roblox Studio.**

## Change

Only `src/server/Dock.server.luau`. Both server reset paths now keep the count returned by `R.release` and send it in one `Splash` event:

- Rejected movement used to send 0 whatever was lost.
- Too long in the air used to send nothing.

A count of zero still shows "Back on dry land!". Movement limits, wave timing, pets and UI are unchanged.

## Evidence

The real server script ran in a simulated Roblox with one player, on the base and then on the fix. Each case expects exactly one loss event and an empty flock.

| Case | Carrying | Base | Fix |
|---|---:|---|---|
| Movement rejected | 1 | FAIL, sent 0 | PASS, sent 1 |
| Movement rejected | 0 | PASS, sent 0 | PASS, sent 0 |
| Airborne too long | 1 | FAIL, nothing sent | PASS, sent 1 |
| Airborne too long | 0 | FAIL, nothing sent | PASS, sent 0 |
| Fell off the pier | 1 and 0 | PASS | PASS |
| Hit by a wave | 1 and 0 | PASS | PASS |

`python tools/check.py` passes: 17/17 rescue groups and 7/7 pet groups.

**Limitation.** No regression test is committed. The Luau command line cannot give a required script Roblox globals such as `game`, so a server test needs a simulator that is larger than this fix. The table is a one-off run, not an automatic check.

## Studio steps

1. Press Play, collect one duck and stay on the pier.
2. In the **server** command bar run `game.Players:GetPlayers()[1].Character.HumanoidRootPart.CFrame *= CFrame.new(0,0,-40)`. Expected: back at the station, one "Washed back! Flock scattered" message.
3. Collect one duck again. In the server command bar run `local r=game.Players:GetPlayers()[1].Character.HumanoidRootPart; r.CFrame+=Vector3.new(0,4,0); r.Anchored=true; task.wait(1.3); r.Anchored=false`. Expected: the same single message.
4. Repeat both with no ducks. Expected: "Back on dry land!" once each.
5. Fall off once and get hit by a wave once while carrying a duck. Expected: "Washed back! Flock scattered" once each.

## Remaining risk

Real network timing is untested. QA-01 two-client and phone testing stays open. Recommendation: merge after the Studio steps.
