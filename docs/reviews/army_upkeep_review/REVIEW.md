# S4 | Army readiness shadow ledger and paid building maintenance

Base: S3 f493c018a059fa4e850712915a447b239c2a88ea. Opt in with --army-upkeep-review (can combine with earlier review flags); no default promotion, no damage/armor statistic or weapon timing changes.

## Implemented
- A single explicit, native stock-issued chest armour binds to one eligible adult player spearman-family warrior. Display actual native armed/armoured status and stock spares in the roster. Keep shadow condition across reissuing the same tracked armour to the same warrior; never claim general physical stock identity or add a new item to stock.
- Observe the actual accepted native damage boundary only: positive, typed, opposing-source torso damage with the tracked armour equipped; exclude shield and other zones. Deduplicate same source/target in the same physics step in the shadow ledger only. This conservative dedup may undercount separate same-step contacts. Shadow condition does not affect health damage, armor, combat mechanics, movement, or speed.
- Manual paid service is available only at a finished usable owned equipment station with both fighter and commander present and no recent damage stagger; restores shadow condition by up to 25, with trial game cost. This is not an automated smith order yet, and it does not heal or affect protection.
- Actual damage-based building repair via the native Build drawer and underlying native repair method. Requires nearby intact finished own building taking no current combat damage; validates affordability, charges candidate proportional fictional resource costs, then repairs up to 25% of maximum HP. Refuses remote, foreign, destroyed, unfinished and full-health buildings. No passive tax or resource rebalance.

## Actual local Godot 4.8 Forward+ verification
- armyupkeepreview02: 32/32, exit 0, blank stderr. Native equipment stock issue from explicit test fixture, matched identical native armour/control calls, actual accepted native damage authority shadow-only receipt, same-step dedup while unchanged native damage, separate torso vs head, same tracked armour exchange, roster button, paid shadow repair, actual building damage and Build button/native HP repair, exact costs and negatives including no materials/full/foreign/destroyed/unfinished/remote.
- armyupkeepcontinue01: 13/13, exit 0, blank stderr. Actual fresh title Continue from non-full shadow-condition save, stable warrior/armour identity, condition and actual native repaired building HP; invalid save rejection.
- armyupkeepk1i01: 77/77, exit 0, blank stderr. Native old K1i physical combat verification with S4 flag.
- armyupkeepk1j01: 26/26, exit 0, blank stderr. Native K1j physical contact/follow-through suite with S4 flag.
- 148/148 final selected checks. First exploratory 26/26 not counted again. Gear issue and matched damage injections are explicit QA fixtures through native authority, not a live enemy encounter. K1i/K1j exercise actual physical combat separately; no claim of armor wear altering that feel. Screenshots are native roster and Build repair UI.

## Integration verdict
Conditional GO for isolated one-warrior readiness/shadow ledger and manual damage-based repair candidate. Hold genuine wear-driven combat stats, weapon condition, tracked gear transfers to another warrior, batch service automation, death/succession and per-site ownership; no blanket taxes. Exact lifetime and prices are proposals awaiting real S5 data. Big Steve should repeat tests against returned refactor, with manual live attack and inventory transfer checks. No main-PC FPS guarantee, no overhaul or default change.
