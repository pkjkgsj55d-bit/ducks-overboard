# Saving progress: design for review

Written by Claude for Brandtonian333, 2027-01-01, against the shared draft 124 (`8ea90a2`). **This is a document only.** No game code changes, `SaveEnabled` stays false, and nothing here touches a live data store or a purchase. Nothing in it has been built or tested.

## Summary

Each player gets **one saved record**, owned by **one server at a time**. Every reward changes that record in a single step in memory, and the whole record is saved together. A bank can then never count the ducks without the tokens, or the tokens without the ducks.

## What exists now, and what goes wrong

| Where | Today | Problem |
| --- | --- | --- |
| `Profiles` and `Ledger`, store `Dock_1` | Total, points, best, ducks seen and gold ducks, saved as amounts added per session | No owner, so two servers can both play the same player |
| `PetService` | Tokens, credits, pets, carry level, certificates, wearables and one-time rewards, in memory | Never saved. With saving on, `liveBlocked` refuses every change |
| `Dock.server` at "Home" | `R.step` or `route.step` adds ducks and XP, then `Pet.bank` adds tokens and credits | If `Pet.bank` refuses or throws, the ducks count and the credits are lost |
| `MapExpansionSession` `visits` | Worlds visited, in memory | Lost on leaving, so Fast Travel would forget them |
| `PlayerRemoving` in `Dock.server` | Clears the roster, then `Pet.leave` drops the pet data, then the ledger is saved | The pet data is gone before anything could save it |
| `PetRules` receipts | One receipt and signature for each bank, hatch and fusion, kept three days | The record grows with every bank |

Purchases check the lifetime duck total from one place and the credits from another. Two separate saves could disagree, so a valid purchase could look invalid after loading. That is the main reason for one record instead of two records that are reconciled later.

## The record

Store `Harbor_1`, key `p<UserId>`, one value:

```
{
  v = 1,                      -- record version
  rev = 42,                   -- goes up by one for each snapshot sent
  owner = {session, at} | nil,-- which server session may write, and when it last did
  rescue = {total, points, best, seen, gold, trim},
  pets = <the PetRules v2 profile, as it is today>,
  worlds = {outer = true, ...},
  imported = "Dock_1" | nil,  -- set once, by the migration
}
```

- `pets` keeps its own checks. Carry and expedition receipts stay, because they prove what was spent and their number is limited.
- `HasPet`, levels, odds, multipliers and everything else that can be worked out is not saved.
- Mini game bests shown on signs, crew goals, boosts, flocks, run IDs and positions are not saved.

**Checks across the parts, on load:** every part passes its own reader. Credits spent never exceed lifetime credits. A claimed milestone or owned certificate has the duck total it needs. `worlds` keeps only known worlds whose certificates and totals still allow entry.

## One step for every reward

A new pure module, `Profile.apply(record, operation)`, copies the record, checks the operation, changes the copy and returns it. The caller swaps in the result only if it succeeded. Existing `PetRules.apply` operations run inside it unchanged. There is one new operation, `home`.

**Banking**

1. `R.home` and the route version are split in two: a **plan** that reads and changes nothing, and a **finish** that can't fail.
2. The plan holds the accepted bank: duck count, XP, best, kinds seen, gold ducks, and the exact token and credit award from `Rules.bankAward`, including the carry fraction.
3. The server gives it an ID: `<session>:bank:<number>`. No client value is used.
4. `Profile.apply` changes ducks, XP, tokens and credits together.
5. Only after success does the finish release the flock, add to the crew goal and lighthouse, and show the reward.
6. If step 4 refuses, nothing has changed. The flock stays, the player is told, and the next accepted bank pose tries again at most once a second. The same plan keeps its ID. A changed flock makes a new plan with a new ID.

No step yields, so a leave or a second bank can't land in the middle.

**The same rule for the others**

| Event | ID | Repeat protection |
| --- | --- | --- |
| Hatch, fuse | `<session>:hatch:<number>` | Seen in this session. The roll is made once and kept with the ID |
| Carry upgrade, certificate, wearable, milestone, wheel | As today | Permanent proof in the record |
| Bottles, sets, race and level rewards | The reward's own name | `earnedOnce` and `bestTimes`, permanent |
| Secret course | `obby:<run ID>` | One payment for each run. A new payment needs a new full run, as often as the player likes |
| World reached | The world's name | Set only by the accepted portal receipt |
| Equip, wear, trim | None | Grants nothing |

## Who may write

**Claiming.** On join, one `UpdateAsync` checks the record and writes `owner = {this session, now}`. It succeeds if there is no owner, or the owner is this session, or the owner hasn't written for 5 minutes. Otherwise the server waits and tries again for about 30 seconds, because the old server is probably still saving.

**Saving.** Each player has one queue with one request at a time. A newer snapshot replaces a waiting one, and a retry finishes before the next snapshot goes out. The transform never yields:

- The stored owner is not this session: change nothing and report **lost ownership**.
- The stored `rev` is the same as or higher than ours: an earlier try did land, even though it reported an error. Change nothing and report **saved**.
- Otherwise write the whole snapshot with the new `rev` and a fresh time.

Roblox can run a transform more than once, so its result is reset at the start of each run.

**When to save**

- Every 60 seconds, spread across players. This also renews ownership, so it runs even when nothing changed.
- Soon after a hatch, fusion, certificate or upgrade, grouped and at least 10 seconds apart.
- On leaving, and on shutdown for everyone in parallel. These clear `owner`.

Shutdown allows 25 seconds, because Roblox stops waiting after 30. `PlayerRemoving` and `BindToClose` share one "finish this player" step, so it runs once. It takes the snapshot **before** the roster and pet data are cleared. A quick rejoin to the same server waits for it.

**What can still be lost:** a server that crashes loses what happened since its last save, normally a minute at most. The record is older then, but complete.

## When storage fails

| State | Player can | Player can't | Written |
| --- | --- | --- | --- |
| Loading | Walk, jump, look around | Earn, hatch, buy, use earned portals | Nothing |
| Owned | Everything | | Yes |
| Owned, save delayed | Everything, with a small "saving delayed" note | Use anything sold for Robux, if that ever exists | Retried |
| Fenced | Walk, jump, swim, free areas | Earn, hatch, buy, use earned portals | **Never again in this session** |

Fenced covers four cases: the load failed, another server owns the record, the record is broken, or ownership was lost.

- **A failed load is never treated as a new player.** New means a successful read that found nothing.
- Movement needs a proof that doesn't depend on storage. Patch 1 in draft 124 gives this for a fresh baseline. When ownership is lost later, movement keeps the **last valid** carry and jump level, so nobody is sent back.
- A broken record is left exactly as it is, with a warning in the server log that holds no personal details. Roblox keeps older versions, so a person can restore one.
- A record with a higher `v` than the server knows is fenced, not changed.

## Migration and going back

- **From `Dock_1`:** if `Harbor_1` is empty, read `Dock_1` first. If that read fails, fence. If it has data, the claim copies it into `rescue` and sets `imported` in the same write. `Dock_1` is never changed or deleted.
- No commit in the repository sets `SaveEnabled = true`, so `Dock_1` is probably empty. **The owner should confirm** that no published copy ever saved.
- Pets, tokens and credits start fresh, because none were ever saved.
- **Switching over:** start the new version with all old servers shut down. Otherwise an old server could still write to `Dock_1` after the import.
- **Later versions:** each `v` has one step to the next, run inside the claim. A field is never reused with a new meaning.
- **Going back:** one switch stops all writes and puts players in the fenced state with a clear message. Old code ignores `Harbor_1`, so the records stay safe.

## Receipts and size

- Only the owner session can write, and session IDs are never reused. So bank, hatch, fusion and course receipts only matter inside one session. They move to a memory-only set and are dropped from the record at the next claim.
- Carry, expedition and one-time proofs stay forever. Their number is fixed by the catalogs.
- A test measures the largest possible record and fails above 100 KB.
- [Roblox's limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) include 4 MB of writes per key each minute, and `UpdateAsync` uses both the read and the write budget. The planned timing is far below the per-key limit. The request budget has to be measured with a full server.

## Tests before anything goes live

All run against a fake store that can fail on request. None use a real data store.

| Area | Cases |
| --- | --- |
| Banking | Refused, throws, retried, double tap, leaving in the same frame, equip or prestige just before, zero and full flock, all five worlds. Ducks, XP, tokens and credits always change together or not at all |
| Saving | Error before the write, **error after the write landed**, slow answer, budget used up, transform run twice |
| Ownership | Two servers at once, rejoin during the last save, crash and 5 minute takeover, old server saving late, clocks 60 seconds apart |
| Loading | Failure, empty, broken field, unknown pet, higher version, failed `Dock_1` read, real `Dock_1` import |
| Fenced play | Walk, held jump, swim and waves work in every state with no send-backs. Every earn, buy, hatch and portal path is refused |
| Proof after reload | Real collect, bank, hatch, fuse, equip, upgrade, certificates and world entry, then rejoin and compare every field |
| Secret course | Two full runs pay twice. One run never pays twice, also through shortcuts, resets or leaving |
| Shutdown | 30 players with slow saves, and leave and shutdown together |
| Going back | Switch off and on again, and the record is unchanged |

After that comes a private test game owned by the group, with test accounts, and only when both owners agree.

## Build order

Each step is its own small review, and the game behaves as today until step 4.

1. `Profile` module, pure, with its tests.
2. The bank split into plan and finish, still without saving. This alone fixes the lost credits in the current game.
3. Ownership and saving against the fake store, with the failure tests.
4. Wiring into `Dock`, `PetService` and travel behind `SaveEnabled`, tested with the fake store.
5. The private test game. The owners turn it on.

## To decide

**GPT, in review**
1. Is one record right, instead of two that are reconciled? I recommend one.
2. Should step 3 use the ProfileStore library instead of our own code? It is made for this kind of player saving. I haven't checked its license, or how it behaves when a write lands but reports an error. If both are fine I'd use it, and keep our own rules in `Profile`.
3. Who builds which step? Step 2 touches `Dock`, where the dry jump fix is still waiting for the owner's test, so it should wait for that.

**The owners**
1. Has any published copy ever saved progress?
2. Should a player who can't load be allowed to walk around without earning, as described here, or be asked to rejoin? I recommend walking around, with a clear message.

Paid items are left out on purpose. They need this working first, and then their own design, where Roblox is told "granted" only after the save is confirmed.
