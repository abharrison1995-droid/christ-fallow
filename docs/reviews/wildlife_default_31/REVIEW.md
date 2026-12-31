# Qualified regional wildlife defaults — 31 December, 03:00 UTC
Isolated candidate only. Earlier Little Steve flags remain exact, explicit review scopes. Default selection is a source-type allowlist, not a global activation; --legacy-wildlife-contact restores all original visual routes. The actor remains authoritative for movement, damage, IDs, attack timing, save schema and original hit registry. Explicit review flags suppress normal default selection, preserving separate tests; never enable hold flags in normal gameplay.
## Main-PC qualification
- Original fox/bison 908 prior clean checks (reaction, cleanup, terrain, projectile, save and matched performance); P2 257/257 fit, 66 combat, 85 cleanup, 21 terrain and 9/9 cold Continue on/off.
- B01 390/390 actual shots/fits, 101 combat, 30 terrain and matched route/Continue; bighorn and goat default eligible. Irish elk repeated weak arrow and eight-shaft cap failures persist; saiga had reported actual edge-contact mismatch. Both held.
- B02 procedural attack-only source bind compatibility fixed without inventing an attack. 31 route, 105 combat, 38 terrain, Continue 10/10 on, 11/11 off. Moose/zebra qualify. Roe deer actual one attachment failure and repeated-hit cap/damage; macrauchenia edge skin mismatch; both held.
- B03 all four: 36 route, 520 fit, 145 combat, 176 cleanup, 44 terrain, 28+28 perf, 11+11 cold Continue.
- B04 all four: 44 route, 528 fit, 157 combat, 184 cleanup, 52 terrain, 36+36 perf, 11+11 cold Continue.
- B05 all four: 44 route, 528 fit, 148 combat, 184 cleanup, 52 terrain, 36+36 perf, 11+11 cold Continue.
- B06 all four: 48 route, 532 fit, 150 combat, 188 cleanup, 56 terrain, 40+40 perf, 11+11 cold Continue. Admitted to candidate default after these tests; expanded 24-route default/mixed check pending.
- B07 submitted and independently verified exact asset hashes and rig/marker/source clips; opt-in only pending live main-PC checks.
## First 20-route default/mixed gate
Default 159/159, rollback 119/119; all 20 species active in all 360 sampled actual physics ticks (7200/7200); exact matched root/speed deltas zero. Eight held/unqualified actual actors stayed on their original models. Mixed 57/57 on and off; live contact adapter bounded at 12 concurrent active actors even with 20.
| Mixed count | median wall ms legacy → default | median physics callback ms legacy → default | 1% low FPS legacy → default |
|---:|---:|---:|---:|
|4|4.579 → 4.670|2.335 → 2.492|96.2 → 121.8|
|12|4.969 → 6.040|2.604 → 3.587|122.1 → 106.1|
|20|5.529 → 6.961|3.121 → 4.216|122.2 → 90.9|
Identical seeded fixed-60Hz Forward+ Vulkan fixtures with actual uncapped frame measurements; local renderer cost, not shipping targets. 20 actor median overhead +1.432ms wall, +1.095ms physics. Need real fights, large encounters and other hardware; no broad FPS claim. 
Combined gates passed opening OR1–OR2 61, mount fit 74, Ash Horn motion 64, controls128. Original legacy campaign save verifier expected obsolete capelet and spear paths (five exact failures); updated QA checks exact approved asset manifest and actual scene/sha, preserving the save assertions. Rerun required. No production merge or push.

### 24-route extension and B07, 03:31 UTC
24-route default 187/187, rollback 139/139; 8,640 matched physics samples, every species active 360/360, max root and speed difference 0.0. Mixed 67/67 on/off with 4, 12, 20, 24 actors; maximum active contact adapters remains 12. 24-actor median wall 6.026→7.686ms; physics 3.418→4.647ms; measured 1% low FPS 109.0→84.3. This is an uncapped fixed-step fixture, not human playthrough or 30v30 performance.
B07 all four independently passed 52 route, 536 fit, 156 combat, 192 cleanup, 60 terrain, 44+44 perf, 11+11 cold Continue. The four join staged default, pending 28-route mixed. B08 four newly published routes independently exact assets/rig/binds/tracks, opt-in until actual tests.
Combined campaign save corrected QA 430/430, exit 0: original same five obsolete capelet/spear path failures reproduced on pre-wildlife-default baseline; manifest-accurate expected asset paths and SHA now verified without changing save or gameplay. Cold and warm v5 preserved.
Behavior-preserving refactor 5878023 extracts pure eligibility policy from WildlifeContact; tested 1,782 flag/type/default/held/rollback matrix combinations with zero failures. Owner retains exact tables, interface and original authority. Full after-refactor actual default/rollback and mixed route tests pending.

### 28/32-route extension — 04:31 UTC
28-route post-refactor default 215/215, rollback 159/159 and mixed 77/77 each. 10,080 matched physics samples, exact root and speed; 24-route pre/post policy refactor 8,640 exactly matched. Policy 2,706 matrix checks after B09 merge. B08 all four independently passed 56 route, 540 fit, 158 combat, 196 cleanup, 64 terrain, 48+48 perf, 11+11 cold Continue.
32-route default 243/243, rollback 179/179 and mixed 87/87 each. 11,520 matched physics samples, exact zero root/speed difference, maximum 12 active concurrent overlays. Every one of these 32 routes is qualified.
| Mixed count | median wall ms legacy → default | median physics ms legacy → default | 1% low FPS legacy → default |
|---:|---:|---:|---:|
|28|6.755 → 7.922|3.945 → 4.918|97.3 → 90.6|
|32|7.2685 → 8.451|4.219 → 5.312|98.34 → 85.49|
These are local controlled uncapped measurements; 32-route median overhead +1.1825ms wall, +1.093ms physics. Actual in-game large battles remain separate.

B09 Gigantopithecus, Mossplate Stegosaurus and Giant Pika: 55 route, 418 fit, 132 actual combat, twice 160/160 cleanup, 62 terrain, 49 on / 53 off perf (different scoped counts; compare per species only), 10/10 cold Continue on. Chalicotherium was excluded by Little Steve's explicit hold flag, genuine skin contact mismatch; retain the original model/rig. B09 cold Continue rollback initially exit 1, because the qualified-only save includes three animals and the legacy fixture demanded all four. Corrected test explicitly loads exactly the same three-animal save under the legacy flag, testing the selected species without changing game behavior. Retain original failure receipt and await corrected run before admission.
B10 submitted exact source contract check completed; candidate remains opt-in. Chuckwalla is held by Little Steve (high turn drift, terminal shot misses), and Leptictidium has prior intermittent final hit; main-PC independent qualification in progress. No production merge/push.

### B09 and B10 extension, 05:02 UTC
- B09 corrected same-save rollback 10/10 with explicit --saved-active-subset; original ALL-batch fixture failure is retained in receipts. Three qualified animals were present and showed exact original assets under rollback. Gigantopithecus, Mossplate Stegosaurus and Giant Pika admitted to staged default. Pika's prior intermittent weak-hit deviation remains documented; two independent cleanup sets passed. Chalicotherium remains held.
- B10 independent qualification: route 59/59, projectile fit 421/422 (Himalayan marmot walking FR projectile inflicted 7.2 HP but attachment assertion failed; observed hit and recovery), combat 134/134, cleanup 164/164 and repeat 163/164 (European ground squirrel one weak damage discrepancy; both terminal kills and cleanup otherwise passed), terrain 66/66, performance 53/53 on and 57/57 legacy with different scoped counts; cold Continue 10/10 each using the same qualified-only save. Marmot and squirrel remain held; Chuckwalla already held on original by LS and has high drift and prior terminal misses. Leptictidium passed both independent repeated cleanup runs, all its fit/combat/cold gates; prior LS terminal-shot failure retained as a sensitivity. It is admitted to staged default with rollback, subject to live manual review. All remaining holds stay legacy; no invented or retimed attacks.
- New 36-route full default/rollback and mixed tests in progress, with further independent B10 repeated contacts to characterize intermittent issues. See receipts. This is an isolated candidate, not production.

### 36-route qualification — 05:31 UTC
Full default 271/271, rollback 199/199 and mixed 97/97 both. All 12,960 matched physics samples active with exactly identical root and speed to legacy, concurrent active overlays still capped at 12. Selection-policy matrix 3,330/3,330. For 36 actors the median wall is 7.514 → 8.702ms, median physics 4.4195 → 5.4765ms, 1% low 89.17 → 86.34 FPS; controlled main-PC Vulkan frame measurement, not general FPS. Eight holds remain original. B10 repeated projectile fit 421/422 repeated same marmot FR shaft failure, cleanup third 164/164. European ground squirrel remains held for previously observed weak damage failure rather than passing by retries. Leptictidium has passed all three independent cleanup sets.
B11 exact branch c7058995f3b6b8557fd961bef349b5de0b1b2df5, expected B10 ancestor. Scope includes one new previously approved European badger GLB and profiles/review; independent asset contracts and actual editor import complete. Ringtail explicitly held for moving FR skin mismatch. Megalania, rock hyrax and badger opt-in under main-PC tests, with LS documented penetration/drift caveats. No default extension yet.
