# Release gates

Everything below is pending unless the test log contains evidence for the exact build. Record date, commit, place version, tester, device, outcome and blockers. The human owner controls publishing, permissions and money.

## 1. Local prototype → private test

- [ ] Integration lead builds a clean checkout. Peer reviews the diff, dependencies, asset rights, absence of secrets and remote input handling. Revert to the prior build once in staging.
- [ ] Test solo and with two local clients. Include late join, mid-round departure, death, repeated inputs, disconnection, reconnect and simultaneous scoring. No duplicate awards or stuck rounds. Exercise a full session on touch hardware and desktop. Enable other device families only after equivalent tests.
- [ ] Owner confirms the correct Roblox creator or group, approved collaborators, private playtest audience and separate staging data. Use a **new** private place, never overwrite an existing experience. Verify audience after saving. Stop if a dialog would release, charge, change ownership or grant unapproved access.
- [ ] Invite only verified, authorized accounts. Give playtest rights to testers, reserve Edit for developers. Roblox's [early tester workflow](https://create.roblox.com/docs/production/publishing/publish-games-and-places) allows up to ten eligible friends subject to age checks and content restrictions. Confirm nonmembers cannot join.
- [ ] If saves are enabled, use isolated test keys in a staging universe. Simulate delayed and failed loads, throttled writes, overlapping sessions and shutdown. Failed loads must never overwrite progress with defaults. Demonstrate recovery before rollout.

## 2. Private test → release candidate

- [ ] Observe first-time players without coaching. Record time to first action, first success or loss, where they stalled and whether they chose another round. Do not count an automatic restart as a voluntary replay. Keep only aggregated findings, never private chat, personal data or credentials.
- [ ] Compare server logs with actual event counts in a published **private** test server before relying on analytics. In Studio validate locally. Roblox [custom events](https://create.roblox.com/docs/production/analytics/custom-events) need a published server and dashboard aggregation can take 24 hours. Validate event order, first-action timing, duplicate suppression and failed-send behavior. Missing analytics must not stop play.
- [ ] Review the [onboarding funnel](https://create.roblox.com/docs/production/analytics/funnel-events) or equivalent observations from arrival through first duckling pickup, first safe return, wave survived, completed round and voluntary replay. For day 1 and day 7, use returning players divided by the original new-player cohort after the entire window has elapsed. Split mobile and desktop when samples allow. Record cohort size and build. Never extrapolate from the two developers.
- [ ] Independent reviewer checks store claims against recorded gameplay, original art/audio licenses, safe areas, legibility without color or sound, realistic frame times, memory growth, save recovery, trust boundaries, and confirmation that no paid UI is active. Resolve all crashes, progress loss and play blockers.
- [ ] Prepare a tagged rollback build and compatible data schema. Assign one on-call human, a feedback channel and a precise rollback trigger. Rehearse restoring a prior place version without destroying newer data.

## 3. Owner approval → release

Policy snapshot from official sources on 2026-12-31 UTC. Recheck live **Creator Hub → Publish Settings → Manage Audience** for every release and update. Eligibility of these accounts is unverified.

- [ ] Verify current [release requirements](https://create.roblox.com/docs/production/publishing/publish-games-and-places). A free 16+ route requires an account in good standing at least two days old, age check and truthful content screening. Complete the [ratings questionnaire](https://create.roblox.com/docs/production/promotion/content-ratings) as applicable. A family-friendly design alone doesn't establish eligibility.
- [ ] For wider [Kids or Select](https://create.roblox.com/docs/production/publishing/kids-and-select) reach, verify the owner as required, enable 2FA, complete ratings and pass evaluation. Kids allows Minimal or Mild, Select also allows Moderate. The standard path requires an active Plus or Premium subscription for two consecutive months or a fee. The [November 19 update](https://devforum.roblox.com/t/a-simpler-path-to-publish-plus-invite-early-testers/4930524) and current guide indicate **100 unique qualifying highly engaged plays within 60 days** for entry. Regular visits do not guarantee qualification. Never buy or fabricate engagement.
- [ ] Keep spend at zero. The cited guides list a 1,000 R$ per-game fee option and 50,000 R$ expedited review option. Their refund timing descriptions differ. Never assume a refund. No payment, subscription, advertising, outreach, access expansion or live sale without specific authorization. Review [the business model](MONETIZATION.md) again before proposing any store.
- [ ] Owner explicitly approves the exact build, listing, audience and launch window **before public release**. Confirm the live audience, approved devices, successful fresh join and awards. Save the build ID and place version in the release log.

## 4. Maintenance

- [ ] Check joins, server errors, save failures and crashes immediately, after one hour and the next day. If joins fail widely, progress is lost or rewards duplicate, pause rollout, contain writes, notify the owner, and use the agreed rollback plan. Preserve evidence without identifiers.
- [ ] Review day 1 and day 7 cohorts, first-round losses, voluntary replay and feedback before expanding. Patch the largest observed obstacle first. Change one major variable per build and repeat the gates.
