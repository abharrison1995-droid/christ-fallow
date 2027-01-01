# M2 — Native boar saddle custody and mixed deer/boar qualification

**CONDITIONAL GO for isolated integration review of the two qualified families, no broad activation.** Exact base M1 `53d3d0695e211d176ce38529c46cdabdb0cd91e0`; origin/overhaul unchanged `00523c156bde232e680bf77183fc5a41e8b3348e`. Branch little-steve/boar-saddle-custody-review. Both candidate flags independent: `--deer-saddle-custody-review`, `--boar-saddle-custody-review` plus earlier approved prerequisites in commands. No regional variants, other mounts, new art, attack/damage, balance, saves outside QA, gameplay integration or overhaul change.

M2 extends the existing M1 custody authority rather than duplicating accounting. Distinct `boar_saddles` item and boolean `boar_saddle_fitted` receipt; correct native saddle resource, no cross-family conversion, same local safe pen/depot and eligible free rider guards. Native boar level9/rank3 class gate, native boar daily ration 3 (deer2), two available healthy adult same-species breeders, daily/pen/breeding reserve. Candidate recipe 3 Hide, 2 Fiber, 2 Wood (not final economy balance), actual native shared bench smith/delivery, one pending paid order, no instant fallback. Explicit species-labelled UI orders/stock, mount assignment, release and return. Fitted animals protected from harvesting/breeding and both receipts retained by existing Save/Continue and flag-off rollback. Receipts are lost on animal death, stay with animal on rider death until genuine return or reassignment; no duplicated gear. Native legacy direct chief mounts unchanged pending wider policy.

## Qualification — actual Godot 4.8 Forward+/Vulkan, isolated QA slots
| Run | Passing | Evidence |
|---|---:|---|
| m2boar-pilot-01 | 52/52 | normal roster both flags, actual paid capture/feeds/order/delivery, UI, party return, mount/travel, local return, malformed stock/receipt, warm and cold Continue, ordinary rider/animal death, wrong-species stock |
| m2boar-mixed-01 | 18/18 | one actual mounted boar save plus explicit three deer/trained adult and second rider fixture, same mixed pen three each, real dual custody, independent breeder sets, two rider/animal IDs, cold Continue, exact separate returns |
| m2boar-gates-01 | 17/17 | wrong stock, youth/injury/food/rank/distance/actual hostile and native paid breeding, paid order cancellation |
| m2boar-rollback-01 | 9/9 | both review flags off, pre-existing mounted receipt retained through release/save, no return/order stock minted |
| m2boar-default-01 | 52/52 | default roster BOAR-only same full scenario |
| m2boar-capture-01 | 7/7 | actual mounted snapshot and movement, four angles, 90 sampled native frames, silent 7.5s MP4 |
| m2deer-cross-02 | 50/50 | unchanged M1 normal native verifier, both flags, diagnostic output: 3.02305m mounted travel and 0.0m rider gap |
| m2deer-only-01 | 50/50 | M1-only on successor, 3.01970m mounted travel and 0.0m rider gap |
| **Total** | **255/255** | final selected runs all exit0, empty stderr; excludes previous failed run |

Prior m2deer-cross-01 49/50, failed actual >3m travel/rider-gap composite; retained, no product motion edit or threshold relaxation. Subsequent repeats with diagnostic only both passed (not proof of root cause). Flag combination and original M1 preserved; exact paths remain a broader qualification risk. Explicit QA fixtures supplied reserve adults and completed rider training drill; actual tame, feed, smith, returns, paid birth, native movement and death tested. Mixed dual scenario used previously proven mounted boar and prepared deer fixture, not a second independently played whole capture/training/commission chain. No native trade or sale system changed. Actual mounted video uses native existing art; selection/debug icons still visible in footage, not a clean cinematic or exhaustive saddle geometry clearance. Held: obstructed and all terrain route qualification, full rider training progression, settlement sale and other custody policy, direct chieftain saddles, other species and main-device integration/performance. Conditional GO for Big Steve's isolated review only.

## Receipts (SHA-256)
- m2boar-pilot-01 console: b453f6292dfc589ef62a0169ac8006d1c9988b26954afaf0583536d4da5877ff
- m2boar-mixed-01 console: 47a2febd49ab5a9f714e91cf7e215ee42ea129e990cd6b64ade82cb073e8bffa
- m2boar-gates-01 console: 31f2286689d23714c824553c175908650c4e02dedc1a99e72cbb6684494297b3
- m2boar-rollback-01 console: 542d6b44e39d548e4f42a7bc01a47289d7d6febfcbc73a49a6103e27a9d2cb55
- m2boar-default-01 console: 078d1025c342191a9061a2e5b8d9d65c0103d3e9e757dbfabd9094ec2cf034af
- m2boar-capture-01 console: 157a00952498d6b7d3ab569c522f308ab230602ec1f650e2fcf43bf71c8f7187
- m2deer-cross-02 console: b005bda98a7e1bbea369bdc7f2b1f531f8a42e57be58ec007d933b40423c7458
- m2deer-only-01 console: 472c18a7f2a770e310f0d51fe8ab7a5433ae441ed4deac7692072c757ae695c8
- m2deer-cross-01 console: 6c56b6e7bfdee08f08e2b8518aa549eae7ea5063098d5c5f8415031522afe01a
- Native silent MP4: 267793fedb5901d65bd9e58db3f179cec768e74b090e85712e5f63d0b263afa6
