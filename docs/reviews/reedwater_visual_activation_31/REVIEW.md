# Reedwater visual activation

This review starts at `fed58467ea6ca8744ee607b603809ff77cac57b8` on the isolated `codex/reedwater-visual-activation-31` branch. The six selected catalogue IDs are the only Reedwater routes in scope. The reviewed GLBs replace the base visual through the existing regional loader. The source clip contract and per-instance marker fitting remain in use. No assets, combat values, AI rules, save fields, dialogue, audio or swing cues are changed.

## Routes

All paths below are relative to `res://`. The triangle counts measure visible skinned geometry, excluding the hidden hit markers. The approved manifest also counts 72 marker triangles per model.

| Catalogue ID | Legacy path | Reviewed path | Visible triangles, legacy → reviewed | Source attack |
|---|---|---|---:|---|
| reedwater_shore/oryctodromeus | assets/models/wildlife/regional/reedwater_shore/oryctodromeus.glb | assets/models/review_or8/reedwater/oryctodromeus.glb | 846 → 4,732 | Bite fallback, no authored clip |
| reedwater_shore/anzu | assets/models/wildlife/regional/reedwater_shore/anzu.glb | assets/models/review_or8/reedwater/anzu.glb | 894 → 5,278 | BeakStrike, 0.8333 s |
| reedwater_shore/parasaurolophus_reedbank | assets/models/wildlife/regional/reedwater_shore/parasaurolophus_reedbank.glb | assets/models/review_or8/reedwater/parasaurolophus_reedbank.glb | 1,140 → 5,216 | Attack, 0.9667 s |
| reedwater_shore/scelidosaurus | assets/models/wildlife/regional/reedwater_shore/scelidosaurus.glb | assets/models/review_or8/reedwater/scelidosaurus.glb | 1,124 → 5,710 | Attack, 0.8333 s |
| reedwater_shore/giant_beaver | assets/models/wildlife/regional/reedwater_shore/giant_beaver.glb | assets/models/review_or8/reedwater/giant_beaver.glb | 1,100 → 5,094 | Bite, 0.7000 s |
| reedwater_shore/stupendemys | assets/models/wildlife/regional/reedwater_shore/stupendemys.glb | assets/models/review_or8/reedwater/stupendemys.glb | 1,216 → 4,892 | Attack, 0.8333 s |

The loader checks the source animation names and durations against the existing contract before mounting a reviewed scene. A failed load or contract check falls back to the original. The `--legacy-regional-visual-art` flag takes precedence over both defaults and the opt-in flag. The original scenes remain available for rollback.

## Fit and movement

The initial live run exposed surface and contact failures. Read-only posed-mesh searches measured candidate marker translations across idle, walk and stop. Follow-up physical-arrow searches checked the actual impact-time ray. Full live runs also verified attached shafts. Translations are local to the reviewed instances and leave marker dimensions and bone mappings unchanged.

The game prioritizes Walk and Run where available. It allows shallow-water traversal and blocks deep water. Scelidosaurus, giant beaver and Stupendemys were exercised on a traversable shallow-water lane. Their retained Swim clips were also inspected on the mounted rigs, with the production controller paused for that preview only. The preview does not establish a new swimming behaviour.

## Verification

The scripts in this directory use the title and campaign entry points, real projectiles and melee contact, attached shafts, actual chase and damage ticks, source clip comparisons and visual path checks. Search scripts are diagnostics and do not replace the full verifier.

The final default verification passed 1,168 checks. All six routes are admitted and no route is held. The earlier candidate failures were corrected with marker translations. The legacy proof recorded 27 failures in 1,168 checks, including existing surface and attachment discrepancies. Its exit was 1 and it remains a baseline comparison.

The final matched chase run produced the same attack names, durations, first-hit ticks and HP for all six. Oryctodromeus uses the existing Bite fallback without an authored attack clip. Across the separate three-trial chase comparison, 17 of 18 traces matched exactly. One Stupendemys hit occurred at tick 105 on the reviewed rig and 102 on the legacy rig, with identical HP and attack-frame count. No timing or damage values changed.

The cold default and legacy Continue processes each passed 27 checks. Both copied the same save with SHA-256 `fac920be034c1c29adb57c7b584452b5a9daed8a7ef3c73b2d41b0bd2a048a50`. The write used an explicit HP fixture for identity checking. The independent combat tests used live damage.

The first headless import completed asset finalization but exited with signal 6 and a double-free message at shutdown. The subsequent Forward+ runs loaded and verified every source and reviewed scene. All Vulkan cases used the shared lock, isolated application data and a 60,000-frame limit. Early parse failures and unsuccessful fit trials are retained below.

### Controlled frame sample

The matched Forward+ benchmark used 45 warm-up frames and 180 wall-time samples per population. It tested 1, 4 and 12 of each species plus a combined population of 12. The p95 values below are milliseconds. These are single runs on this PC and do not establish a general performance guarantee.

| Population | Legacy p95 | Reviewed p95 |
|---|---:|---:|
| reedwater_shore/oryctodromeus × 12 | 6.637 | 5.945 |
| reedwater_shore/anzu × 12 | 6.239 | 6.442 |
| reedwater_shore/parasaurolophus_reedbank × 12 | 6.423 | 6.449 |
| reedwater_shore/scelidosaurus × 12 | 6.426 | 6.458 |
| reedwater_shore/giant_beaver × 12 | 6.0 | 6.086 |
| reedwater_shore/stupendemys × 12 | 5.585 | 8.454 |
| combined × 12 | 6.498 | 6.987 |

### Case receipts

| Case ID | Exit | Passed / total |
|---|---:|---:|
| `rw31-pilot-1798718746255943317` | 1 | No suite marker |
| `rw31-pilot2-1798718757862811984` | 1 | 1013 / 1036 |
| `rw31-legacy-1798718816526067966` | 1 | 1015 / 1036 |
| `rw31-search-1798718897505501737` | 0 | 97 / 97 |
| `rw31-fitted-1798719045345233501` | 1 | 1034 / 1042 |
| `rw31-movement-pilot-1798719051308059382` | 1 | No suite marker |
| `rw31-search7-1798719474821326715` | 0 | 111 / 111 |
| `rw31-movement-pilot2-1798719489057848242` | 1 | 58 / 60 |
| `rw31-searchbody-1798719624317988768` | 0 | 57 / 57 |
| `rw31-movement-wide-1798719638479058602` | 0 | 60 / 60 |
| `rw31-refit-1798719719884764716` | 0 | 694 / 694 |
| `rw31-movement-old-1798719723258496788` | 0 | 60 / 60 |
| `rw31-default-proof-1798719922399223825` | 1 | 1162 / 1168 |
| `rw31-swim-default-1798719930084741408` | 0 | 69 / 69 |
| `rw31-save-write-1798719946411209545` | 1 | No suite marker |
| `rw31-perf-default-1798719953448948120` | 0 | 141 / 141 |
| `rw31-rollback-proof-1798720018029015608` | 1 | 1140 / 1168 |
| `rw31-impact-search-1798720090701745803` | 1 | No suite marker |
| `rw31-swim-legacy-1798720177841898066` | 0 | 69 / 69 |
| `rw31-save-write-1798720191378708354` | 0 | 10 / 10 |
| `rw31-impact-search2-1798720280900962642` | 0 | 30 / 30 |
| `rw31-perf-legacy-1798720295074849242` | 0 | 141 / 141 |
| `rw31-default-final-1798720448642716915` | 1 | 1167 / 1168 |
| `rw31-continue-default-1798720472266460241` | 0 | 27 / 27 |
| `rw31-continue-legacy-1798720509538722186` | 0 | 27 / 27 |
| `rw31-chase-default-1798720539421992278` | 0 | 63 / 63 |
| `rw31-rollback-final-1798720606506147427` | 1 | 1141 / 1168 |
| `rw31-impact-repeat-1798720638709375073` | 0 | 28 / 28 |
| `rw31-chase-legacy-1798720814756603887` | 0 | 63 / 63 |
| `rw31-default-final2-1798720819223949062` | 0 | 1168 / 1168 |
| `rw31-continue-final-default-1798721571504108928` | 0 | 27 / 27 |
| `rw31-continue-final-legacy-1798721608944520238` | 0 | 27 / 27 |

## Evidence

The external evidence root is `/mnt/616343e7-ef3d-4c86-afc1-b7e3e82b4369/cf-reedwater-activation-evidence-31`. Each case contains the command, exit status, both logs and captures. The matched in-game review sheet is `reedwater-legacy-vs-reviewed.jpg` in that directory. The retained swim-clip previews are in `reedwater-swim-clip-previews.jpg`. The cold Continue cases copy the same fixture save into separate fresh application-data directories.

No live merge or push is included. Other regional routes and their defaults remain untouched.
