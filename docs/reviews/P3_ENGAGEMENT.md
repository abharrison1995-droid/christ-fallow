# P3 · Group engagement and follower movement

24 December 2026 · `job/p3-engagement` from `overhaul` at `0893809` · [First owner feedback](OWNER_PLAYTEST_01.md#3-followers-and-enemy-behaviour)

**Owner playtest deferred to P8.** The P2 input prototype remains uncommitted in its own worktree. This independent P3 build uses the P1 combat controls. Final integration and hands-on approval remain open.

## What happened

- The follower snapped on straight stops, corners and reversals. A corner trace showed an old waypoint at X 113.60 and a live destination at X 117.22. On alternate decisions the actor moved between X 113.74 and 113.93 at nearly the same Z. A step towards the live goal left the old waypoint's 18 cm arrival radius, sending the follower back. The destination had moved less than the 4 m route reuse threshold.
- A controlled pursuit with a cached endpoint 3.5 m in front of the Chieftain reproduced **32 reversals** before the first swing on the original build. The same change of target on P3 took **zero reversals**. This reproduces a cause of pacing. The seeded baseline crowd did attack, so the exact owner-reported indefinite group stall remains unconfirmed.
- The original battle also showed simultaneous pile-ons. Follow-up fighters could take the inner places by unit ID while closer fighters headed for outer positions. The number of simultaneous close attacks had no comparable limit.

## Changes

1. `overhaul_route_follower.gd` updates the final cached waypoint when the walker reaches it and navigation confirms the next leg is clear. The original revision, distance, obstacle and stall checks remain in force.
2. `human_unit.gd` turns on-foot followers along the shortest arc at up to 7 radians per second, using elapsed simulation time. The Waking Hollow follower shares the turn on the trail and when facing the leader at heel. Travel speed, the 4.5 m formation offset, the 1.8 m stop threshold, mounted steering, attack facing and teleport recovery are unchanged.
3. `tactical_combat.gd` and `unit_combat_ai.gd` prioritise the nearest engaged melee fighters within the player's approach. The front three close to their own weapon reach. Others fan out to navigable lateral positions and can replace a fallen or staggered attacker. A new normal on-foot attack checks nearby live swings aimed at that player. Three in flight or a fresh wind-up under 0.12 s delays a new start for 0.08–0.14 s. No queue or saved reservation can go stale. These tuning values are provisional. Ranged and mounted attack paths, Arena-specific logic and NPC-versus-NPC slot assignment remain separate.
4. The combat change affects the decision to close and begin a swing. The physical attack, strength, collision, guard, feint and recovery systems still determine its result. There is no automatic hit. No save fields, content switches, audio assets or plugins changed.

## Rendered comparison

The external QA folder is `~/Desktop/cf-lab-59175f992d/p3-engagement`. Open `index.html` for seven pairs, or extract `P3-review.zip`. Front-line positions can diverge despite matched inputs and seed. Static screenshots show crowd shape. The frame traces measure the movement.

`verify_p3.gd` uses a live Custom Battle with seed 421. The harness gives the Chieftain extra HP and stun resistance so all three measurements can finish. These damage figures cannot predict ordinary survival time. Each phase lasts 540 physics ticks at 60 Hz. Quick throw stays on cooldown for the first two phases. The third sends F every 90 ticks. Counts exclude swings carried over from a previous phase. The longest gap includes approach time and any quiet tail. The HP measurement is independent of swing count.

- Default and `--short` drive W, W then D, and W then S with a follower on Follow. Each stop includes two seconds of settling. All three final idle windows had zero accumulated turning. The maximum step in yaw fell from nearly 180° to 13.4° or less. The test then stages the cached endpoint and releases a mixed or knife-heavy army.
- `--mass` starts ten spearmen, ten knife raiders, ten brutes and a chief on each side. After verifying combat contact, it forces the remaining friendly warriors to fall at two seconds. The opposing units keep their routes, target caches, attack clocks and ongoing swings. This isolates the transition to the last survivor.
- Acceptance requires damage from the group, at least three swing starts from at least two attackers, fewer than four seconds without a start and no more than three simultaneous swings in each phase. In the retreat phase the Chieftain must move over a metre.

| Case | Phase | Starts | Attackers | Peak simultaneous | Longest gap (s) | HP lost | Displacement (m) | Throws started |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 30v30 before | stand | 63 | 10 | 8 | 1.47 | 463.6 | 0.2 | 0 |
| 30v30 before | retreat | 68 | 15 | 7 | 0.55 | 483.4 | 2.2 | 0 |
| 30v30 before | throw | 65 | 17 | 9 | 0.72 | 260.7 | 0.7 | 6 |
| 30v30 P3 | stand | 37 | 9 | 3 | 1.00 | 153.8 | 0.1 | 0 |
| 30v30 P3 | retreat | 16 | 10 | 3 | 1.25 | 163.0 | 25.3 | 0 |
| 30v30 P3 | throw | 33 | 8 | 3 | 1.12 | 302.9 | 0.6 | 6 |
| Mixed P3 | stand | 28 | 7 | 3 | 2.17 | 110.3 | 0.3 | 0 |
| Mixed P3 | retreat | 14 | 8 | 3 | 1.45 | 112.4 | 25.6 | 0 |
| Mixed P3 | throw | 33 | 5 | 3 | 0.60 | 315.1 | 0.2 | 6 |
| Knives P3 | stand | 27 | 4 | 3 | 2.10 | 326.2 | 0.7 | 0 |
| Knives P3 | retreat | 26 | 13 | 3 | 1.02 | 388.8 | 23.5 | 0 |
| Knives P3 | throw | 32 | 4 | 3 | 0.63 | 359.7 | 0.3 | 6 |

The final matched retreat had much more room to move. At P8, try a normal-health Chieftain on a slope and near props. Check whether the gaps let the player break contact too easily, whether pressure resumes after a missed throw and whether the follower stays settled outside the cave. Recheck with P2 and finite ammunition integrated.

## Accepted Linux runs

Godot 4.8 stable, Forward+ Vulkan, RTX 3060 Ti. Use the [Linux runner](../VERIFICATION.md#linux-forward-runner) with `-NonInteractive`, a unique ID, explicit `-Project`, `-QuitFrames 60000` and one GPU process at a time. All cases below returned 0, printed the listed marker and had no `FAIL `, `SCRIPT ERROR`, `Parse Error` or engine error lines in either stream. Commands, captures and logs are filed by ID. Navigation used the generated Crown Ridges tiles from the P3 mixed case. No Windows execution.

| ID | Script and arguments | Marker |
| --- | --- | --- |
| `p3-mixed-1798156015927470496` | `verify_p3.gd` | P3 ENGAGEMENT VERIFICATION PASSED |
| `p3-knives-1798156059554436901` | `verify_p3.gd --short` | P3 ENGAGEMENT VERIFICATION PASSED |
| `p3-mass-1798156147450808509` | `verify_p3.gd --mass` | P3 ENGAGEMENT VERIFICATION PASSED |
| `p3-tactical-1798155503500860198` | `verify_tactical_combat.gd` | TACTICAL COMBAT VERIFICATION PASSED (34 checks) |
| `p3-rally-1798155559975343638` | `verify_warband_rally.gd` | WARBAND RALLY VERIFICATION PASSED (50 checks) |
| `p3-q2-1798155609205394824` | `verify_q2.gd` | Q2 PASSED |
| `p3-decision-1798155646442977749` | `verify_decision_ai.gd` | DECISION AI VERIFICATION PASSED (22 checks) |
| `p3-open-1798155784310759557` | `verify_opening_cavern.gd` | OPENING CAVERN VERIFICATION PASSED (293 checks) |
| `p3-navrt-1798155953274047398` | `verify_overhaul_navigation.gd -Realtime --max-fps 120 --height-dir=<QA folder>/height` | CROWN RIDGES NAVIGATION PASSED |
| `p3-physical-1798155971127903099` | `verify_physical_combat.gd --k1j-only` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `p3-ui-1798156191175432066` | `verify_campaign_ui.gd` | CAMPAIGN UI VERIFICATION PASSED |
| `p3-ui110-1798156243353992926` | `verify_campaign_ui.gd --large-ui` | CAMPAIGN UI VERIFICATION PASSED |
| `p3-prompts-1798156296615428303` | `verify_world_prompts.gd` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `p3-wild-1798156345936201207` | `verify_wild_bands.gd` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `p3-save-1798156413003920872` | `verify_campaign_save.gd` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `p3-custom-1798156500779686135` | `verify_custom_battles.gd` | VERIFICATION PASSED (182 checks) |
| `p3-oldmelee-1798155078643961831` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p3-melee-1798156601601391709` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p3-oldcap-1798155118372639978` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p3-cap-1798156641673574750` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p3-oldlarge-1798156677146167233` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p3-large-1798156712127399326` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |

## Realtime regression samples

Each run measures 180 wall frames after 45 warm-up frames with positive melee damage or Custom Battle contact. The Custom Battle scenes are spectator loads. The dedicated P3 verifier exercises player-directed pressure. Short samples do not establish a frame-time ceiling.

| Scenario | Build | Median (ms) | p95 | p99 | Max | Over 16.7 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Chieftain melee K1j | Before | 4.919 | 11.997 | 13.468 | 13.757 | 0/180 |
| Chieftain melee K1j | P3 | 4.906 | 10.993 | 12.289 | 13.251 | 0/180 |
| Custom 1500 | Before | 4.276 | 11.596 | 12.305 | 12.994 | 0/180 |
| Custom 1500 | P3 | 3.854 | 10.674 | 11.739 | 11.956 | 0/180 |
| Custom 3000 | Before | 3.685 | 9.157 | 12.772 | 28.874 | 1/180 |
| Custom 3000 | P3 | 3.725 | 9.435 | 11.949 | 12.221 | 0/180 |

## Controls and exclusions

- `p3-before-1798155181817515717` and `p3-shortbase-1798155243686868239` caught the follower reversals on `0893809`. `p3-control-1798155316107586843` also caught the stale pursuit and overlapping swings. These controls returned 1. The comparison uses the latter's follower frames.
- The original 30v30 control and the refined `p3-masscontrol-1798156103670206679` on the clean P1 worktree failed the simultaneous swing checks. The latter ran the same source as the final `--mass` test using external `compare.gd`. Those failed controls are retained for the before images and numbers.
- `p3-first-1798155393368221811` stopped after two type inference errors. Explicit booleans resolved both. `p3-nav-1798155542026575594` exited 0 without its completion marker. Running capped at 120 FPS allowed the asynchronous checks to finish within the same frame limit.
