# G1R — Independent-recommended corrections and requalification

**Conditional GO for opt-in supervised G1 review; G2 remains held.** Initial published G1 `e6d0f9faa17b65c4f4445adadedc3cc59cb26a21`; independent GPT-6.3 Astra High review verified 369 selected checks and identified real source risks. Corrections authored by Little Steve personally, no altered physical combat, weapon stats, attack timing or AI tuning. Actual clean product tested at `504191693f6c9cc9869f8b7731bc46c8fbf1dbc0`; test-only successor `feea9e5af21cacae1149e0ef5dd36644f6cdb43e` added canonical cold-save comparison and live player probe. Original game base remains M1 `53d3d0695e211d176ce38529c46cdabdb0cd91e0`; overhaul untouched. No ladder or persistent rewards.

## Changes based on independent review
- Result authority: strict allowlisted entry, session-owned attempts and POV, canonical native record validation, no prefilled win, arena-only once-latched result. Invalid/stale requests rejected. Actual native damage paths unchanged.
- Abnormal lifecycle: validate actors/controller/arena before scoring or indexing, soft recoverable knockdown is not terminal, cleared eligibility or detached/deleted actor void, explicit abandon void, stop damage/input/arena projectiles, safe disposal of detached owned nodes. Preserve already-settled result if arena disappears during fall. Functional Retry/Leave even with controller disabled/detached/freed. Queue/load generation and pause hold owned by session; stale release refused.
- Unarmed rules: reject throw/held ranged intent and projectile issuance, including bound/rebound key and pad; no stone consumption or tutorial throw. Hide map, warband and ranged prompt, suppress irrelevant army commands; native fists, lock, movement still work. No modification to ordinary sandbox, existing campaign Grand Arena or weapon/AI systems.
- Evidence: misses recorded before any hits, actual HP/count checked through release settle, captions outside gameplay and no residual red feedback in TP miss (visually inspected). Native AI and real fresh-process Continue added, not merely terminal fixtures.

## Selected passing tests on clean runtime revision 50419169 (dirty=0)
| Case | Passes | Actual coverage |
|---|---:|---|
| g1r-adversarial-02 | 52 | real launch hold/Pause/Escape/stale gen, invalid entry and live injected outcome, ranged blocks bound/rebound/pad/last authority, soft fall, cleared eligibility, detached rival and controller, queued controller, forfeit, arena loss during settled win, retry and disposal |
| g1r-lifecycle-02-large | 64 | default roster, 1280x720 large UI, native early exit, repeated retry and separate terminal states, exact saved bytes/time/stage/gear stock |
| g1r-flagoff-01 | 5 | unchanged title, rejected opt-in launch without flag |
| g1r-q3c-01 | 92 | ordinary master/title sandbox, mixed kits, existing campaign separation and Continue |
| g1r-contact-02 | 36 | actual native input, both views, stationary controlled rival, zero hits in misses/holds, one BODY per close trial, receiver HP and hit counts stable through release |
| g1r-baseline-01 | 34 | same ordinary sandbox matched samples, no Gauntlet marker |
| g1r-capture-01 | 36 | actual native isolated capture frames, miss first, same contact and release |
| g1r-live-01 | 12 | unmodified rival and stationary player: actual autonomous 94 HP transitions, native swing observed all, native KO loss at physics tick 5385, no hero training/faction XP/stock conversion, native cleanup |
| Subtotal | 331 | all above clean exits and empty stderr |
| g1r-cold-02 at clean test-only feea9e5a | 12 | fresh process from prior isolated QA slot; canonical saved stock and faction XP exact, stage and bytes/time unchanged |
| **Total** | **343** | Clean selected successful runs, excludes failed attempts |

g1r-live-player-01 clean test-only revision: real active native rival, actual viewport control only, 4 accepted player contacts with native solid hit count, rival HP 159.8048 -> 132.6661. No natural win achieved in the finite 65-attempt automation, so this is a failed *natural win* gate, not an artificial win or proof the native win is impossible. Uncontrolled native loss passed. Native rival transient training 0 -> 9.7133 during the natural loss is discarded at session disposal; no campaign XP/training/stock conversion observed. Same-poll double terminal states use prepared fixtures, not proof of a physical same-tick double hit. Previous adversarial fixture missed an immediate gallery pipeline release; corrected actual session-before-title test passed. Cold01 combined equality failed because raw JSON and native canonical integer stock types differ; cold02 exact canonical stock and XP both passed and bytes/time unchanged, no runtime change. Captures are diagnostic, not a benchmark.

Matched local 120 rendered-frame intervals: G1R median/p95 9.702/10.500ms; ordinary 9.764/10.819ms. FP close actual 4.5732 HP one BODY in each; TP close 19.2391 G1 vs 10.9812 ordinary one BODY; different rival starting stats/impact, not damage-equivalence claim; both 4m deliberate misses zero. No main-device FPS claim.

Held: natural player victory, independent human feel/pace, full pad/motion-on/control-remap/focus-loss coverage and long-run performance, post-refactor integration and wider ladder. G1 is a credible supervised opt-in candidate with earlier high-priority issues gated, not a G2 approval. User should review a live duel before marks and gear progression. No broader work started.

## Receipts
- g1r-adversarial-02 : c4e62680b945ebef9a585c9ddd25b40d2786ec079ca906b5463182ed7967b17b
- g1r-lifecycle-02-large : 7fa66049fcb77805dded868e10f17bd4f9123b04556c25a97ad944be15126527
- g1r-flagoff-01 : 5159e048ca6f0d6bcaadc279b766ba5f6574c3dcc8976d5f4e905faab1061ede
- g1r-q3c-01 : 7c46490ac248a9d3bd9ae7fdabba4b620933768baf2a4140119a3812be9c5b3a
- g1r-contact-02 : aa85567f390d83cb8c49d49e876ccaa617d29157ef1f123229b980de108d5b77
- g1r-baseline-01 : 100567ed02d01551a494de7ba903159ed8f7522cc1c25af85e75ba6a3faa42e1
- g1r-capture-01 : 857d099aa39d28743fa2d1d260fd974fb776e382b9f2877117e87537fcd85393
- g1r-live-01 : 178558ee53fd675b30a90c8cb93e319ec4d9da40f62b66d9fee3e88aecad0560
- g1r-cold-02 : 079f1f4c01559eb40edb9d92969a2ebc01fa45a1f4d3f83fdb2f274a0efedada
- g1r-live-player-01 : c55e534f41f3c8f2f330ff6c591820c1dd0a8ebad55451f78c0d602a0b00e8d8
- g1r-cold-01 : a406dae307fc3fc34422f3d11eaf071f84bc88d6609d578211848a8ad1651075
- g1r-adversarial-01 : 2e56314d2b29a79189a696524646fbecdb979ec2fa1230dbfeba600c8cc0b4a7
- Corrected silent review MP4: d08cfce89d5f405a2e2ed84a12c27ce89bdf6211317982cf68fe9aef0e4a8720
