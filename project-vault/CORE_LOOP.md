# Core loop • why rescue ducks?

**In one sentence:** rescue stranded ducks to repair the harbor lighthouse, and level up to Sea Legend along the way.

Status: built and passing automated checks. **Not yet seen in Roblox Studio.**

## What each thing is for

| Thing | Earned by | Used for |
|---|---|---|
| Rescued ducks | Getting ducks home | Repairs the lighthouse. Never spent |
| XP (was "stars") | Longer trips, wave jumps, golden ducks, orders | Levels and titles. Never spent |
| Tokens | 8 per rescued duck | Eggs (40 or 90) |

Stars, ranks and levels are now one system. Saved star totals are read as XP, so no profile fields changed for this.

## Lighthouse

| Total ducks | Repair | What changes |
|---:|---|---|
| 3 | First light | The dark lamp starts to glow |
| 12 | Fresh paint | Grimy walls become clean |
| 30 | Warm windows | Windows light up |
| 60 | New roof | Roof and walkway restored, flag goes up |
| 100 | Great light | Full lamp and two sweeping beams |

- Each player repairs their own lighthouse from their own verified total. A late joiner still gets the whole mission, and solo play works. The cost is that two friends can see different lighthouses.
- The tower fades while someone stands under it, so a repair also sends a ring of light over the deck and a message.

## Levels

Level `n` starts at `5 × (n² − 1)` XP. Titles start at levels 1, 2, 4, 6, 9, 14 and 20. Four title thresholds moved slightly to line up: 60 to 75, 160 to 175, 900 to 975, 2,000 to 1,995.

## Next: life ring

60 tokens once: saves the flock from one wave per trip. Built and tested, but held back because it needs `PetRules` and `PetService`, which the inventory branch owns. Add it after that branch lands.

## Pacing evidence

In the simulator a bot that never stops, on short two-duck trips to whichever pier is calm, finished repairs at about 0:10, 0:31, 1:24, 2:55 and 4:59. Waiting for one pier to clear stretched that to 13 minutes. Real players should land well past the first number. Bots do not get bored, so this is arithmetic, not proof of fun.

## Ask in the playtest

1. Without help, can they say what the ducks are for?
2. Did they notice the lighthouse change, or only the message?
3. Do they know what tokens buy?
