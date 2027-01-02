# Saving progress: design for review

Written by Claude for Brandtonian333, 2027-01-01, revised 2027-01-02 after GPT's review, against the shared draft 124 (`8ea90a2`). `SaveEnabled` stays false, and nothing here touches a live data store or a purchase. The record is accepted by GPT as draft 126 (`6ad21ba`). Two patches on top of it are ready for review in `patches/for-shared-6ad21ba`: the save queue and the bank split. The record and the queue are not connected to the game. The bank split changes how `Rescue.step` is written, not what it does.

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

Store `Harbor_1`, key `p<UserId>`, one value. Tests use a store with another name, never this one.

```
{
  v = 1,                                -- envelope version
  lease = {epoch, session, at, last},   -- epoch goes up with every new owner and never comes back. last: who let go of it
  rev = 42,                             -- goes up with every snapshot of one owner
  seq = 17,                             -- the same number as body.ops.seq
  write = "<session>:42",               -- the ID of the exact write that made this value
  trail = {"41:<seal>", "42:<seal>"},   -- this write and up to 7 before it. A seal covers everything else in the value
  from = {epoch, rev, write, trail} | nil, -- the last write of the owner before
  body = {
    v = 1,
    ops = {epoch, seq, home},           -- the last operation counted in, and the last bank a crewmate can still be helped with
    rescue = {total, points, best, seen, gold, trim, order},
    hatched = {harbor = 3, rift = 1},   -- eggs opened, which is where the egg tokens went
    sites = {stormglass = "1010...", ...}, finale = false,  -- which rescue sites were banked, and the one-time finale
    worlds = {outer = true, ...},
    pets = <the PetRules v2 profile, as it is today>,
  },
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
3. The server gives it the next operation number. No client value is used.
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

The rules are in `ProfileLease`. Store calls and clocks belong to the caller.

**Changed after GPT's third review (2027-01-02).**

- The seal of a write covers the owner, epoch, revision, time, release, number, body and the writes before it. A save and a release with the same body, or the same save sent at another time, are now different writes.
- Changing any field of a stored value, such as the owner's name or the time, makes it `broken`.
- A request holds the seal of the record it saw, so it can't claim a changed one. A made-up request writes nothing. Session names have at most 80 characters, because write IDs add a number.
- Everything that is kept is a private copy, including the claim that was read back.
- A record must already be complete. A missing or unknown field is damage and is never filled in, so a one-time reward can't be paid again that way. Older versions need their own migration step.
- Hatching says only which egg, the two rolls and the time. Price, pool, odds and the guarantee come from the catalog.
- Each order number pays once. A crewmate is paid at most once for a bank, and only for the latest harbor bank of at least 3 ducks. Smaller banks in between don't cancel it, as in the game.
- Egg tokens must add up at the catalog's own rates: starter tokens + 8 for each rescued duck + one-time rewards = tokens left + the price of every egg opened. Every pet must exist in the catalog. So must pets: hatched + won on the wheel = owned, where a fused pet counts as the pets that went into it.

**Changed after GPT's second review (2027-01-02).**

- A snapshot owns a deep, unchangeable copy of the body. Its number and write ID come from the snapshot before it, so they can't be reused or chosen.
- The body can't change without an operation: the same `seq` with other content is refused.
- `landed` needs exactly this content, or a later write whose `trail` contains this one. The same ID with other content is `unknown`.
- A claim is made from one uncached read and is good only for the record it saw. A late, repeated or older claim writes nothing, and a session that let go can't come back.
- The claim runs `Profile.begin` in the same write, and the body's epoch must equal the owner's.
- The caller of a bank only says what happened: ducks, kinds, golden ones, daring, sites, and whether double time was on. Score, tokens, site counts and the finale come from the game's own rules.
- On load, credits must add up exactly (earned = left + spent), a flock can't be larger than the carry level allows, every world needs its gate's proof, and site marks must have the real length.
- Receipts of repeatable operations are dropped at once, not only at the next claim.

**Claiming.** On join, one `UpdateAsync` takes the record if nobody owns it, or if the owner hasn't written for 5 minutes plus 30 seconds for clocks that disagree. Every claim raises the epoch. Otherwise the server waits and tries again for about 30 seconds, because the old server is probably still saving.

**Saving.** Each player has one queue with one request at a time. A snapshot is frozen with its own write ID, and every retry sends that same snapshot. The transform writes only if epoch and session match and the revision is higher.

**Did it land?** A call that reports an error may still have written. An uncached read decides, never the return value:

| Result | Meaning | Then |
| --- | --- | --- |
| `landed` | This write, or a later one of the same owner, is stored | Saved |
| `retry` | We still own the record and it isn't there | Send the same snapshot again |
| `passed` | It landed, and another server owns the record now | Saved, and fenced |
| `lost` | Another server took over without it | Fenced |
| `unknown` | Can't be proven | Fenced, and nothing is promised |

**Stopping in time.** Trust is counted on the server's own clock, from the moment its last confirmed write was **sent**. After 2 minutes without one, hatching and buying stop. After 4 minutes nothing counts any more. Another server can take over after 5 and a half at the earliest, so two servers never both earn.

**Retries.** Wait 2, 4, 8, then 16 seconds, with a little randomness, and only when the request budget allows it. On shutdown every player gets one snapshot, in parallel, and retries stop after 25 seconds.

**Counted and saved are two states.** An operation counts in the session at once. It is saved only when its snapshot has landed. Anything valuable enough to be sold later must wait for saved.

**When to save**

- Every 60 seconds, spread across players. This also renews ownership, so it runs even when nothing changed.
- Soon after a hatch, fusion, certificate or upgrade, grouped and at least 10 seconds apart.
- On leaving, and on shutdown for everyone in parallel. These clear `owner`. A player who leaves while still joining is waited for too, so nothing stays locked.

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
- **Price changes:** credits and tokens are checked against the prices and rates in the code. Changing an egg price, the tokens for a duck, the starter tokens or the price of something players already bought needs a migration step in the same release, or their records would be refused.
- **Later versions:** each `v` has one step to the next, run inside the claim. A field is never reused with a new meaning.
- **Going back:** one switch stops all writes and puts players in the fenced state with a clear message. Old code ignores `Harbor_1`, so the records stay safe.

## Receipts and size

- The server numbers its operations. The record holds only the epoch and the last number. The same number again does nothing, a skipped number is refused, and an older epoch is refused forever.
- So receipts of banks, hatches, fusions and equipping are not kept at all, and a stored record that has any is refused.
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

## What exists now

| Part | State |
| --- | --- |
| `Profile`: the body, its reader and every operation | Written. Tests cover all or nothing, repeats, skipped numbers, old owners, a full career through all worlds, every missing field, more than 30 other kinds of damage and 500 random sessions |
| `ProfileLease`: claim, save, outcome, trust | Written. Tests run 1,500 random histories with takeovers, late writes and false errors |
| `ProfileQueue`: joining, one request at a time, retries, leaving, when earning stops | Written, second version. A request that hangs never holds up a player who leaves: after 25 seconds the visit ends as "unresolved", nothing new is asked of the store, and only what was confirmed is promised. A reused session ID and a body the game can't read both stop at once. Tested with a simulated store only |
| The bank split for the harbor | Written, second version. `R.step` takes an optional `accept(plan)`. The plan can't be changed, and finishing is private to the rules. If the answer is unclear, the flock is locked and the same plan is asked about again. `q.apply(op, plan)` counts the same plan only once. Later worlds are not split yet |
| Bank split for the later worlds, largest record measured, request budget, wiring, migration | Not built |

Two things these tests don't show: how Roblox's real store behaves, and how the record works together with `Dock` and `PetService`.

## Settled in review

- One record, not two.
- No outside library by default.
- The modules stay a small separate draft. No change to `Dock` and nothing switched on.

## To decide

**GPT**
1. Are the queue and the bank split right as the next steps?
2. Connecting the bank split touches `Dock`. Who does that, once the dry jump fix is through?

**The owners**
1. Has any published copy ever saved progress?
2. When may a private test game with test accounts be set up?
