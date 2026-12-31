# Capital polish and defence qualification

**Review branch:** little-steve/capital-polish. **Base:** 42c4f0d6dbf4b61d1f6519172b4efff9747fc56b. Opt-in only. No changes to, merge into, or push to overhaul. Exact candidate commit is supplied in the verified handoff alongside this review. Owner approved model-city first, then regional rollout. All capital sites/names remain provisional.

## Outcome

8/8 selected capital receipts fully passed. 470/470 selected native preview checks; 103/103 ordinary K1i/K1j combat regression checks passed without review tags. Selected receipts below are the actual run versions, not eight reruns of every later conditional patch. The model city was retested against the shared final systems; late fixes were specific to blocked perimeter/gate cases or the opt-in alternate anchor. All prior recorded failures are retained.

| Region | Actual receipt | Result | Paving cells / approaches | Native gate span | Wall gaps / seam fail | Cover / landing damage | Adult shelter arrived |
|---|---|---|---:|---|---:|---:|---:|
| Awakening Valley | capitalpolish_home_final01 | PASS 99/99 | 259 / 38 | 2/2 | 0 / 0 | 1 / 18.58 HP | 25/25 |
| Sunbough Forest | capitalpolish_regional_forest_02 | PASS 53/53 | 872 / 39 | 2/2 | 0 / 0 | 1 / 18.91 HP | 25/25 |
| Reedwater Shore | capitalpolish_regional_shore_03 | PASS 53/53 | 914 / 39 | 2/2 | 0 / 0 | 1 / 21.45 HP | 25/25 |
| Earthroot Highlands | capitalpolish_regional_ridge_02 | PASS 53/53 | 260 / 39 | 2/2 | 0 / 0 | 1 / 23.34 HP | 25/25 |
| Embercrest Badlands | capitalpolish_regional_badlands_02 | PASS 53/53 | 301 / 41 | 2/2 | 0 / 0 | 1 / 22.17 HP | 25/25 |
| Splitstone Canyon | capitalpolish_regional_canyon_04 | PASS 53/53 | 293 / 39 | 2/2 | 0 / 0 | 1 / 21.32 HP | 25/25 |
| Crown Peaks | capitalpolish_regional_peaks_03 | PASS 53/53 | 225 / 39 | 2/2 | 0 / 0 | 1 / 21.27 HP | 25/25 |
| Siltfen Marsh | capitalpolish_regional_marsh_03 | PASS 53/53 | 248 / 39 | 2/2 | 0 / 0 | 1 / 18.10 HP | 25/25 |


## Actual changes and evidence

- Terrain-sampled 2 m paving network, with 1 m fallback when native walkability demands it. Exact gate centreline connectors are actual checked traversal edges, including narrow gate passage and native worksite, civic, rally and ladder approaches. Region-specific packed earth, staggered stone and reed/timber mats.
- Native building wall/gate/watchtower types and the approved stage meshes only; tier 1/2/3 preview HP multipliers .65 / 1 / 1.45. Check physical wall seams, ground fit and actual native gate traversal, not a drawn ring. Terrain-conformed alternative wall layouts, narrow obstacle checks, local doglegs and gate placement on native cell centres where needed. A defensible alternative provisional Crown Peaks terrace was selected after the original steep site failed; its tribe/contour concept stays the same.
- Opt-in ranger guard lease, real native walking to ladder pad, marker-driven upward and downward movement, stowed gear and a measured procedural ladder pose. A real game actor fires native arrows on the post, hostile fixture is hit, incoming ground-to-lower-deck trajectory is physically intercepted by the staged tower shell, exposed shot hits and deliberately clear miss does not hit the ranger. Native stage destruction debris, evacuation/fall and exactly one landing damage are exercised. No default tower attack/damage/HP changes.
- Adult civic prototypes: actual actor visits, paired barter with conserved separate local review ledger, cooking, physical meal transit to tavern host/patron, court visit to staged chief, patrol/sentry and native alarm cue, real walk to allocated outdoor hut shelter sites, stand-down and cleanup. Ordinary production economy is not replaced by the review ledger. Stationary hostile fixtures make reproducible guard and alarm tests; not a live enemy raid.
- New behaviour starts only through review flags/metadata. Native K1i/K1j normal regression runs have no review metadata.

## Honest integration holds

- Existing approved art: reinforced wall has an over-budget intact/damaged visual; all watchtower intact/damaged stage meshes are over 1,430 triangles. Preserve approved art for review; do not promote until budget/visual fit approved. HP multipliers are proposals, not accepted campaign health/balance values.
- Native stone gates are open passages with solid piers, not closable doors. Production gate-open/close commands and AI/collision are still a distinct job. Real raids, 30/45/60 crowd performance under attack, player assignment UI, normal campaign Save/Continue and Windows/main-PC broader qualification remain integration checks. Children were not sheltered in this probe; adults walk to **outdoor** hut leeward/assembly positions as native huts are solid, not enterable shelters.
- Ladder motion is a procedural candidate measured against authored rung centres with residual visual foot/hand mismatch. Captures verify moving up and down and fall effect, not production-perfect grip/foot contacts. Exact contact/terrain, damaged deck and collapse with multiple occupants, wound/knockback/interruptions need integration checks.
- Existing native broad projectile fallback can select a borderline above-deck projectile after knockback; a clear-miss test is measured from current aim point instead of stale deck root. Keep the documented failed first attempt.
- Permanent names, placements, tribe lore, economy, main branch and Half Sword fundamentals are untouched. Household ownership and home context UI are a separate follow-on job.

## Actual attempt history

- capitalpolish_regional_badlands_01: 52/53; physical tower cover intercepted incoming arrow.
- capitalpolish_regional_badlands_02: 53/53; No failed checks.
- capitalpolish_regional_canyon_01: 51/53; Native gate spans traverse; Connected native-checked paving approaches: ["gate_1_outside"].
- capitalpolish_regional_canyon_02: 51/53; Terrain-fitted closed wall perimeter; Native perimeter seams block traversal: [{ "point": (1088.497, 282.5618, 1432.0), "gap_m": 3.0093994140625 }, { "point": (1097.334, 282.1962, 1432.0), "gap_m": 3.0093994140625 }].
- capitalpolish_regional_canyon_03: 52/53; Native perimeter seams block traversal: [{ "point": (1089.742, 282.472, 1432.303), "gap_m": 0.79824960231781 }, { "point": (1089.742, 282.472, 1432.303), "gap_m": 0.79824960231781 }, { "point": (1091.163, 282.3079, 1429.297), "gap_m": 1.04013311862946 }, { "point": (1090.176, 282.4113, 1431.503), "gap_m": 1.05378222465515 }, { "point": (1091.597, 282.2473, 1428.497), "gap_m": 0.82712739706039 }, { "point": (1091.597, 282.2473, 1428.497), "gap_m": 0.82712739706039 }, { "point": (1094.234, 282.194, 1428.497), "gap_m": 0.82721048593521 }, { "point": (1094.234, 282.194, 1428.497), "gap_m": 0.82721048593521 }, { "point": (1095.655, 282.2203, 1431.503), "gap_m": 1.0538227558136 }, { "point": (1094.669, 282.2269, 1429.297), "gap_m": 1.04013311862946 }, { "point": (1096.09, 282.2533, 1432.303), "gap_m": 0.79824960231781 }, { "point": (1096.09, 282.2533, 1432.303), "gap_m": 0.79824960231781 }].
- capitalpolish_regional_canyon_04: 53/53; No failed checks.
- capitalpolish_regional_forest_01: 50/53; Connected native-checked paving approaches: ["lookout"]; deliberate above-deck miss; adult civilians moved to native hut shelter sites.
- capitalpolish_regional_forest_02: 53/53; No failed checks.
- capitalpolish_regional_marsh_01: 51/53; Native gate spans traverse; Connected native-checked paving approaches: ["gate_0_outside"].
- capitalpolish_regional_marsh_02: 51/53; Native gate spans traverse; Connected native-checked paving approaches: ["gate_0_outside"].
- capitalpolish_regional_marsh_03: 53/53; No failed checks.
- capitalpolish_regional_peaks_01: 28/29; Two native gates and two tower posts.
- capitalpolish_regional_peaks_02: 51/53; Terrain-fitted closed wall perimeter; Native perimeter seams block traversal: [{ "point": (-1176.77, 527.6959, -1399.702), "gap_m": 3.165771484375 }, { "point": (-1165.707, 528.0333, -1399.702), "gap_m": 18.9605712890625 }, { "point": (-1164.107, 528.0333, -1399.702), "gap_m": 22.1605224609375 }, { "point": (-1130.883, 524.9283, -1385.302), "gap_m": 3.199951171875 }].
- capitalpolish_regional_peaks_03: 53/53; No failed checks.
- capitalpolish_regional_ridge_01: 51/53; Native gate spans traverse; physical tower cover intercepted incoming arrow.
- capitalpolish_regional_ridge_02: 53/53; No failed checks.
- capitalpolish_regional_shore_01: 52/53; adult civilians moved to native hut shelter sites.
- capitalpolish_regional_shore_02: 52/53; adult civilians moved to native hut shelter sites.
- capitalpolish_regional_shore_03: 53/53; No failed checks.


## Reproduce

Use the existing isolated run-case.ps1 Forward+ Windows runner with --fortify=1 --defence-tier=<1|2|3> --guard-probe=1 --civic-probe=1 --region=<home|forest|shore|ridge|badlands|canyon|peaks|marsh> and script res://scripts/tools/regional_capital_preview.gd, 960x540, 18,000 frame cap. Model --review-labels=1. Forest --camera-variant=clear; shore --camera-variant=shore. Crown Peaks alternate --defence-anchor=1. Use new execution IDs, isolated QA appdata, real native terrain, and the shared GPU lock. Default K1i/K1j used res://scripts/tools/verify_physical_combat.gd --k1i-only/--k1j-only. Check actual exit status and both streams. See delivered evidence zip receipts, not inferred tests.
