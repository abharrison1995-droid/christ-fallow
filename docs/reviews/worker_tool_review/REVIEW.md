# S3 | Worker tool condition and physical servicing — review candidate

Base: S2 a66671ec1aa5d4ae75d1a76e74caa104aa4119e5. Opt in with --physical-inventory-review --smith-order-review --worker-tools-review. One actual adult player lumberjack, one tracked starter work tool and stable resident/tool identity. No weapon/combat behavior, recipes, global labor rates, or default switch.

## Implemented and tested
- 72 completed extraction cycles per trial tool. Only the native successful gathering boundary that generates positive carried wood consumes a use. No wear during walking, idling, animation or ordinary failed approach. Spent tool permits slower, smaller fallback work (trial 0.35 speed, 0.4 yield) so early settlement isn't locked.
- At <=18 remaining uses, if a legitimate depot, eligible smith, materials and an available bench exist, the S2 paid work-order pipeline queues a fictional game tool service. Materials physically travel to the bench and the service result to the depot; the original worker must physically collect that exact receipt. One repair restores up to 36 uses to the same serial; after its second wear period replacement uses a new serial and 72 uses. Candidate costs and capacity are experiments, not final balancing.
- Role change neither renews nor wears the assigned tool. The native roster shows condition and pending service. Actual save/Continue preserves the assigned resident, tool serial, service ID and unclaimed receipt. Invalid condition, receipt identity and coordinates are rejected.
- Existing S2 ordinary equipment orders and native handcraft remain intact and no new live recipes are inserted in GameData.

## Actual local Godot 4.8 Forward+ verification
- workertoolreview01: 21/21, exit 0, blank stderr. Native actual 5-unit extraction, depletion, 2-unit fallback, physical delivery before role reassignment, paid repair delivered and collected, distinct paid replacement delivered and collected, 72/72 native roster screenshot. Test fixtures moved condition near expiry twice; performed real extraction and service thereafter, did not simulate a complete 72-cycle lifespan.
- workertoolcontinue01: 13/13, exit 0, blank stderr. Cold title Continue from genuine unclaimed replacement receipt, same exact worker/order, one physical collection, no repeated serial reset.
- workertoolprior01: 23/23, exit 0, blank stderr. S2 flag-only order regression.
- workertoollegacy01: 74/74, exit 0, blank stderr. Unflagged original Pack behavior.
- 131/131 selected checks on actual final prototype. No main-PC benchmarks or broad campaign playtime measurements.

## Handoff / held gates
Conditional GO for one bound lumberjack in opt-in review. This is not every worker, a separate full tooling stockpile, a general replacement or death/inheritance system, or an economy balance decision. Tool condition does not cover player combat equipment. Test genuine wounded/dead tool-owner succession and destroyed depots/bench, multiple workers and shared service priority after integration. Verify timing, rates, resource sinks and food protection in S5 with real matched play. Preserve S1/S2 custody, combat and prior hunting/raid systems. Main refactor not integrated here; repeat qualification on the combined candidate. No direct overhaul changes.
