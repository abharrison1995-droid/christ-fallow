# Combat phase 3 • Frame time

The owner retained Job 37's 4.8 budget. The combat north star depends on responsive mouse flings and real follow-through. These changes remove repeated work while preserving arm drive, whole-body response, joint limits, contact tests, physics cadence and rendering quality.

## Method

On the same AMD laptop, run one Forward+ Vulkan case at a time through `%TEMP%\cfo10w30\run-case.ps1` with a fresh ID, explicit project, `-QuitFrames 60000 -Realtime -Script res://scripts/tools/benchmark_campaign_frames.gd -CaseArgs @('--scenario=custom-caps','--warmup=45','--samples=180')`. Use the default 1600×900, full scale, MSAA and sun shadows. Match the archived builds with the checkout's imported assets. Verify exit 0, `CAMPAIGN FRAME BENCHMARK COMPLETE`, contact at each cap and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in either log. IDs below use the `cfp3-` prefix.

For first person substitute `--scenario=chieftain-melee` and add `--k1j`. A campaign Chieftain on foot faces an unarmed adult warrior at 1.41 m. Disable colony streaming and pause nearby units so the target stays in place. Send right-button hold, mouse motion and release through the viewport every 58 physics ticks. Require the live body, first-person mode, positive solid hits and target HP loss during sampling. This covers the rendered hands and physical sweep. It does not assess subjective feel or fighting a moving opponent.

## Where the time went

Temporary script timers and `--engine-breakdown` with engine `--debug` on matched exports (`profold`, `profnow`). All numbers in ms. Engine columns are medians. Outside tick is time outside scene sampling on single-tick frames, including engine physics and overhead. It cannot isolate Jolt. Process excludes the draw signal interval. GPU work overlaps CPU work.

| Build | Cap | Scene tick | Outside tick | Process | Draw interval | Render CPU | GPU |
|---|---:|---:|---:|---:|---:|---:|---:|
| 847e305 | 600 | 3.606 | 0.721 | 4.768 | 4.003 | 2.423 | 7.565 |
| 847e305 | 1500 | 8.210 | 1.527 | 5.161 | 5.290 | 3.131 | 8.844 |
| 847e305 | 3000 | 5.946 | 1.648 | 5.279 | 6.063 | 3.732 | 8.305 |
| 60d0c2f | 600 | 4.500 | 1.301 | 4.659 | 3.850 | 2.336 | 7.576 |
| 60d0c2f | 1500 | 7.518 | 1.890 | 5.444 | 5.306 | 3.100 | 8.641 |
| 60d0c2f | 3000 | 6.838 | 2.013 | 5.403 | 6.277 | 3.861 | 8.853 |

At 1,500 points, inclusive timer means on K1b → pre-change were as follows. Nested measurements overlap. Instrumentation and the number of ticks and contacts vary, so these runs rank costs only.

- HumanUnit physics dominated at 7.924 → 6.887 per tick, including tribal AI at 2.84 → 2.21 and animation at 1.712 → 1.665. NPC swings inside AI cost 0.173 → 0.225, including sweeps at 0.045 → 0.111.
- Live bodies added 0.610 per tick, including muscles at 0.262 and motors at 0.199. Tier selection cost 0.069, pose capture 0.067 and pose writes 0.107 per tick. Physical contact resolution cost 0.038. There was no reason to simplify armour or reduce pose fidelity.
- Projectile physics averaged 1.164 → 0.528 per tick. The deeper 1,500-point probe (`detail`) found 0.47 per tick building embedded visuals and 0.59 in target pressure. A later 3,000-point probe (`afterprof`) still spent 0.318 per tick in shot setup and 0.176 building embedded visuals.
- Per frame, world prompts cost 1.044 → 0.963 in process, world generation 0.490 → 0.510 and HUD 0.131 → 0.146. The separate canvas draw cost 1.50 in the deeper probe.

## Sequential trials

Each cell gives scene physics median / wall median / wall p95 in ms for one exploratory run. These are noisy and cannot establish isolated savings. The first current run had a GPU p95 above 41 ms at 1,500 points. The interleaved repeats decide the budget.

| Trial | 600 | 1,500 | 3,000 |
|---|---|---|---|
| historic | 3.192 / 13.210 / 23.518 | 7.494 / 25.889 / 37.687 | 5.319 / 22.445 / 31.132 |
| current | 4.135 / 15.339 / 22.646 | 8.473 / 37.666 / 64.153 | 6.010 / 25.510 / 35.336 |
| cut1 | 4.237 / 14.131 / 22.344 | 7.741 / 29.282 / 42.221 | 6.131 / 24.782 / 35.011 |
| cut2 | 3.879 / 13.794 / 19.883 | 7.481 / 28.790 / 43.168 | 5.853 / 23.590 / 32.780 |
| cut3 | 3.776 / 13.925 / 21.096 | 7.317 / 26.117 / 41.363 | 5.649 / 23.451 / 33.153 |
| cut4 | 3.630 / 13.839 / 20.024 | 7.084 / 24.470 / 45.968 | 5.441 / 23.028 / 33.032 |
| cut5 | 3.785 / 14.491 / 20.485 | 7.284 / 25.671 / 42.051 | 5.781 / 25.258 / 34.376 |
| cut6 | 3.642 / 13.626 / 20.833 | 6.723 / 23.983 / 35.485 | 5.717 / 22.915 / 31.648 |

1. Keep the sling stone and two snapped projectile scenes loaded between volleys. Instantiate separate nodes for every shot and impact.
2. Skip crowd scans when the candidate cannot beat the current target even with the leader threat bonus. Only crowding and unreachable penalties remain. Equal scores still keep the first candidate.
3. Compute the existing motor gains, speed settings and effective inertia at body build. Strength, slack and Chieftain multipliers still update live.
4. Read NPC mobility state and advance cooldowns on HumanUnit, resolve idle directly and bypass empty cargo work unless a bundle or handling emote is present.
5. Tried sharing opaque nameplate styles. Dropped this after the trial showed no clear gain.
6. From trial 4, read the imported mesh's colour flag instead of copying surface arrays from the GPU. Keep the array fallback for other mesh types.

## Budget result

Interleave `abpre1` (60d0c2f), `abpost1` (working tree) through pair 3, then `abfpPre1` / `abfpPost1` through pair 3 with the same benchmark script in each project. No probes or debug profiler. All twelve cases passed. Each row uses the median of three runs. Ceilings use Job 37's physics median plus 0.500 ms and the slow ends of the wall spreads from `j37fix-48-bench{cap}-r{1,2,3}-1216025849`. Lower times are better.

| Points | Metric (ms) | Job 37 | Ceiling | Before | After |
|---|---|---:|---:|---:|---:|
| 600 | Physics median | 3.580 | 4.080 | 3.849 | 3.695 |
| 600 | Wall median | 14.022 | 14.069 | 14.107 | 13.573 |
| 600 | Wall p95 | 21.193 | 22.482 | 20.052 | 17.597 |
| 1,500 | Physics median | 7.682 | 8.182 | 7.586 | 6.949 |
| 1,500 | Wall median | 26.072 | 27.782 | 28.383 | 23.359 |
| 1,500 | Wall p95 | 40.083 | 45.360 | 39.319 | 32.628 |
| 3,000 | Physics median | 5.883 | 6.383 | 5.970 | 5.470 |
| 3,000 | Wall median | 21.242 | 22.455 | 25.071 | 20.860 |
| 3,000 | Wall p95 | 31.675 | 32.972 | 34.057 | 29.548 |
| First person | Physics median | — | — | 7.511 | 7.402 |
| First person | Wall median | — | — | 34.224 | 33.936 |
| First person | Wall p95 | — | — | 44.806 | 44.780 |

All nine budget checks passed, including each individual after run. First person remains around 29 fps and has no historical target. The 0.288 ms difference is within run variation. The three before takes recorded 6, 6 and 7 hits, the after takes 6 each for 61.59 damage per take. A fixed number of rendered frames covers varying amounts of physics time. The first setup attempt (`fp0`) lost the target to colony streaming. The corrected setup passed warmup and all measured pairs. The campaign logs also contain material and shutdown resource diagnostics outside the specified failure patterns.

**Owner follow-up.** Profile first-person frame time separately with the K1j melee benchmark. Keep the physical strike and whole-body follow-through intact.

## Regression checks

Use the same runner and frame limit without `-Realtime`, with `-Script res://scripts/tools/verify_<suite>.gd` and the options below in `-CaseArgs`. Movie options exercise the takes without video output. Each passing case requires exit zero, its verification pass marker and no failure or script/parse error in either log.

| Flow | Suite and cases | Result |
|---|---|---|
| Input, settings, physical contact, knockdown, tiers and recovery | physical_combat plain, `--movie-31a --only=spears` | 117, 72 |
| On-foot body, loadouts, armour, weapon families and projectiles | physical_combat with `--k1e-only`, `--k1f-only`, `--movie-k1g`, `--k1h-only`, `--k1i-only` | 29, 45, 57 twice, 134, 68 |
| Fling, contact and follow-through | physical_combat with `--k1j-only`, `--k1j-weapons-only`, `--k1j-blades-only` | 26, 87, 114 |
| Camera, guard, thrust and held melee | first_person_pov `--skinned-tribesman-trial`, chieftain_combat, held_melee plain and `--cave` | POV passed twice on repeat, 48 twice on repeat, 72, 68 |
| Interiors, harvesting and encounters | opening_cavern, cave_expedition, player_gathering, boss_mechanics | 293, 162, 90, 63 |
| Battle UI and interactions | custom_battles plain and `--large-ui`, world_prompts | 179, 179, 63 |
| Phase 2 regressions | cave_threshold, shrine_encounter, downed_combat | 194, 45, 30 |
| AI, orders and movement | tactical_combat, combat_mobility, decision_ai, npc_melee, warband_rally, raid_types | 34, 111, 22, 30, 50, 77 |

### Exceptions and fixture changes

- The standing shadow after knockback failed once (`pov`, also seen in `p1arms-pov`). Both unmodified repeats passed (`pov2`, `pov3`). Treat this as intermittent.
- The old heavy obsidian take lost 31.4 HP on both approved and working builds in both pairs (`helmpre1/2`, `helmpost1/2`). K1h resolves a crosswise spear as a blunt haft. Heavy obsidian glancing therefore uses 13% normal speed. Retained the 1.755 m strikes as damage checks and added a shallower pair at 1.757 m. Two runs (`haftangle`, `haftangle2`) gave an obsidian glance with zero damage and 34.2 HP lost on bone. The same placements can produce different posed normals. Separate analytic tests compare identical velocities against both materials and bracket the threshold. The review takes remain sensitive to millimetres of placement. No runtime resistance or contact rules changed.
- The original Chieftain test passed once in four runs. It varied between a live parry, a body hit and a miss. One run also missed the blade and third-person thrust checks after an NPC hit. Earlier logs include the same failures (`p1arms-chief2/3`, `p2reg-final-chief`). The verifier now seeds campaign placement and knockback separately, clears residual motion and stun between cases, allows the body to settle and specifies a chest thrust instead of permitting random retargeting to the head. The original mouse drag, live collision, parry and no-damage requirements remain. A second drag tried during diagnosis could also parry, so it was unsuitable as a guaranteed miss and was dropped. The first final run still missed the parry (`chiefstable1`), followed by two unchanged passes (`chiefstable2/3`). This interaction remains intermittent and warrants a manual check in the combat tour.
