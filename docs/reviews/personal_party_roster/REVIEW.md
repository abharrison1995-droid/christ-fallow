# P1 - Ordinary persistent personal party

Base ce674100b1b3e3864f230fcdf9a17b04b84b0944 (O4 cumulative S1-S5/OR9); opt-in --personal-party-roster-review. Remote overhaul verified 00523c156bde232e680bf77183fc5a41e8b3348e, untouched. No default activation or new combat/damage authority.

- A nearby fit adult owned resident can join by the actual unit inspector; up to four ordinary companions. Order and returning state are optional fields on the actual native unit snapshot, not duplicate actors or an independent population. Chief, child, foreign, unavailable, active cargo/order, outpost/raid/scout/guard, mount and story duties are refused. Existing role, HP, equipment, face/lineage, skills, home and bed remain native. Ambiguous duplicate saved order fields fall back to ordinary duty without transferring assets; the existing native duplicate-unit-ID refusal remains intact. Missing fields preserve legacy.
- The party movement branch uses native steering after stagger/contact gates, without new attack commands. Orders do not force or reset roles; personal duty excludes normal army/militia selection, paid smith selection and tool scheduling, hunt and outpost assignments, and conflicting rider assignment. A reserved smith or service recipient cannot be invited until the paid task safely completes; no refund, free stock or discarded cargo. Returning follows native navigation to the resident's own existing hut or an owned completed hearth fallback, only then releases job control. No teleport. Ordinary native wounded state suspends orders, and native death removes membership.
- Inspector provides a plainly named Join/Return action and ordered party count/names near health. Following and Returning status accurately replace misleading ordinary role activity. More complete party commands, gear/depot safety and compact HUD are P3/P4. Existing protected story actors are deliberately unchanged until P2. Ordinary followers wait outside active caves; cave entry, actual foe defense, long routes/slopes, broader army/raid or mount interactions and named mortality remain separately gated. Ordinary healer assignment is held in P1, pending named/regular healer ownership in P2.

## Selected actual qualification

Windows Godot 4.8 Forward+ Vulkan, isolated native campaign data and shared GPU. Final/matched suite 843/843 assertions across 8 clean runs (exit0, blank stderr). Includes default and normal roster on real native actors, legacy, S3/S4 and O4/K1j:

| Case | Checks |
|---|---:|
| p1party-candidate-04 | 45/45 |
| p1party-normal-04 | 45/45 |
| p1party-legacy-04 | 3/3 |
| p1-s3-cross-04 | 21/21 |
| p1-s4-cross-04 | 32/32 |
| p1-k1j-cross-04 | 197/197 |
| p1-o4-baseline-household-05 | 250/250 |
| p1-o4-candidate-household-05 | 250/250 |

First pilot01 30/30; refined pilot02 35/35; pilot03 44/44. Actual inspection corrected native status formerly saying Drilling and moved the party control higher, then inspected large 1280x720 and normal captures. Final candidate exercises real click Join, allowed/refused invites, existing load preserved, four-slot limit, actual follow over several metres using native navigation, save mid-return and freshly remounted native Continue loader, persistent same actor and household bed slots, physical return and actual ordinary role assignment, rejoin at end, native wounded/death fixture and paid smith order. Actual paid order remains reserved while attempted invitation is refused; no resource debit/refund from that attempt; native worker produces and deposits exactly one item, can rejoin thereafter. Household/stock/role comparisons and army exclusion pass. Test fixtures place chief and create native residents/buildings, use native injury and death entry points; do not claim full manual exploration or combat.

Initial O4 cross04 249/250: last combined assertion after F10 failed once; cause not captured in first run and not attributed to a specific change. Added test-only diagnostics and matched household flag off/on: both 250/250 in 05; actual pause=false, Food=9 expected9, population2 expected2, party0, no repeat reward/rebuild, both clean. This is not evidence that an intermittent issue is permanently gone; hold repeat-seed/manual qualification. No changes to O4 runtime for the assertion. Both opening crossover runs use legacy named actors and zero new ordinary party members, not P2 proof.

Reproduce using existing run-case.ps1, real renderer, isolated scratch app data. Common flags S1-S4 O1-O4 --household-homes; candidate also --personal-party-roster-review, normal add --normal-roster; legacy omit P1; scripts/tools/verify_personal_party_review.gd, verify_worker_tool_review.gd, verify_army_upkeep_review.gd, verify_first_liberation.gd and verify_opening_shield_lesson.gd. O4 matched household diagnostic adds --p1-cross-diagnostic, K1j cross adds --normal-roster --k1j. Case receipt hashes in cases.csv. Source-level gates for conflicting outpost/mount duties, no live encounter or mount qualification. Conditional GO for isolated review only, pending Big Steve's refactor and full combined P1-P4 qualification. P2 follows only from this base.
