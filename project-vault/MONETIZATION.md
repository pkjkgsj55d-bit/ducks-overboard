# Can this pay for itself?

**Decision for the prototype — no shop, no ad budget.** Prove that players choose a second round and return without payment prompts. Before taking any money, both human owners should agree in writing on IP, expense limits, ownership of payouts, revenue split after costs, maintenance and exit terms. No split assumed here.

## A small first experiment

| Option | Decision | What would change it |
| --- | --- | --- |
| Cosmetic pass | First candidate after play validation. Preview one permanent set of matching rescue-crew badges and dockside victory effects for Ducks Overboard! at a proposed 100 Robux base. Keep earned options equally legible. | Test if players want to match their teammates. Reject an effect if it hides a hazard or changes performance. |
| Private servers | Prefer free sessions for groups if supported. Avoid splitting the initial player pool into empty paid lobbies. | Reconsider paid hosting only if groups specifically want extra host controls. |
| Developer products | Skip consumables, revives, boosts and paid retries. | A repeatable celebration visible to the team would still need a spam limit and an idempotent receipt ledger. Low priority. |
| Subscription, paid access, expansions | Keep all playable areas and updates free. Two developers have not demonstrated a reliable monthly delivery schedule. | Consider an optional supporter wardrobe only after steady releases and evidence of demand. |
| Creator Rewards | Inspect the dashboard for incidental earnings. Never inflate sessions, gate exits or target qualifying spenders. | Reconcile actual payouts separately from sales. |

**Test design.** Start with an earned-only wardrobe. Observe selection and repeat use. If players care, compare one optional, self-opened preview against the same free wardrobe. Measure first-round completion, voluntary replay, next-day return, cancellations and complaints alongside conversion. Remove the offer for misleading UI, repeat prompts, failed grants or a material drop in play. Retain a free control. Report sample sizes and uncertainty before scaling.

## Monthly sensitivity, not a forecast

Illustrative inputs only. No traffic or conversion data yet. Each unique visitor who **doesn't already own** the pass gets at most one purchase. Prices are realized averages after regional differences. Assume the studio sells its own pass in its own game at a 70% share. Model uses the standard USD 0.0038 per eligible Earned Robux. [Product types and share](https://create.roblox.com/docs/monetize-experiences) · [DevEx](https://create.roblox.com/docs/production/monetization/developer-exchange)

| Scenario | Unique nonowners | Buy rate | Buyers | Avg R$ | Gross R$ | Studio R$ | USD equivalent |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Pessimistic | 1,000 | 0.2% | 2 | 60 | 120 | 84 | $0.32 |
| Working base | 10,000 | 1% | 100 | 80 | 8,000 | 5,600 | $21.28 |
| Optimistic | 100,000 | 2.5% | 2,500 | 90 | 225,000 | 157,500 | $598.50 |

Multiply visitors × buy rate × average price × 0.70 × 0.0038. Before expenses, taxes, adjustments or division between owners. Actual income can be zero. An existing balance of zero means **neither of the first two scenarios on its own clears the withdrawal minimum**. At base pricing, 536 sales yield 30,016 R$, requiring about 53,600 eligible visitors at 1% conversion. Estimated sales value per eligible visitor is only $0.002128, so paid acquisition is a bad bet on these assumptions. Recalculate from settled ledger entries and actual cohort value before spending anything.

## Rules to recheck before charging

Reviewed 2026-12-31 UTC. High confidence for the cited platform rules, unknown account eligibility. No purchases or enrollment performed.

- [DevEx terms overview](https://create.roblox.com/docs/production/monetization/developer-exchange) requires at least 30,000 Earned Robux per qualifying account, age 13+, verified email, DevEx portal, tax documentation and ongoing compliance. Roblox reviews eligibility. The [special rate](https://en.help.roblox.com/hc/en-us/articles/13061189551124-Developer-Exchange-Help-and-Information-Page) of USD 0.0054 effective June 8, 2026 covers only qualifying US verified adult spend in eligible games. Excluded here.
- [Creator Rewards](https://create.roblox.com/docs/creator-rewards) lists 5 R$ per eligible active spender day with at least 10 minutes and a first-three rule. The definition requires at least USD 9.99 of qualifying purchases in the prior 60 days and excludes recent new/reactivated accounts. Examples and summary differ on visit ordering. Use actual dashboard credits. Audience expansion can pay 35% on up to the first USD 100 in qualifying purchases under attribution, reactivation, verification, 10-minute and 100+ average DAU over 60 days conditions. Rewards have a 60-day hold. Neither program is in the model.
- [Fair presentation](https://create.roblox.com/docs/production/monetization) requires honest offers and informed choice. No fake discounts, urgency, loss screens selling a rescue, paid randomness or trading. Even indirect [paid randomness](https://create.roblox.com/docs/production/monetization/paid-random-items) brings odds disclosure and per-user restrictions.
- [Managed pricing](https://create.roblox.com/docs/production/monetization/regional-pricing) means fetching current price on the client via `GetProductInfoAsync`. Hide buying on lookup failure. Use native confirmation. Check `UserOwnsGamePassAsync` on the server on join and after purchase, retry failures and never trust client entitlements. If products are added, persist grants exactly once per purchase ID before acknowledging the [server receipt](https://create.roblox.com/docs/production/monetization/developer-products). Never grant from prompt closure. [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)
