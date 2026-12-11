# Job 20 — Playable Custom Battles

Cloud branch `job20-cloud` starts at `87b6bb76cd38a30ee8bc8daab8dab072fbe1c4cd` on `overhaul`. The published branch matched that exact commit. The remote did not advertise `overhaul-o0`, so the local ancestry command exited 128. No Windows checkout was touched.

## What changed

Start → Custom Battle opens a Bone Ledger page. Each army starts filled. Choose Clear for a manual roster, adjust any of the 24 class and tier counts, or replace the whole side with Random Fill or Reroll. Each edit shows a fresh spend, remainder and warrior count. Changing the cap keeps affordable armies and clears unaffordable ones. The builder and launch path both enforce the price limit. The mode button switches between commanding and watching.

The field uses the existing Crown Ridges camp 0 terrain, omitting ordinary population. Each adult enters through `FactionController.spawn_colonist()` with class, melee and ranged rank and six gear slots. The spawn API does not consume unit level, so the field sets it and recalculates stats immediately after setup. Spatial and navigation caches rebuild before player attachment. The campaign player controller leads the first side, including the regular order strip, POV and World Map Rally.

CPU sides use the battle-30 war state, Charge and raid objectives. A half-second refresh tracks the opposing Chieftain. Campaign travelling groups and parley stay off. Warriors use the existing combat and mobility decisions with no retreat toward a nonexistent healing Campfire. Spectating hands faction 0's leader back to the AI after camera setup and blocks player movement, attack, camera takeover, orders and map. Pause still works.

Campaign drawer buttons, stockpiles, objective and Build stay unavailable. Inspection cannot change equipment, and battle pause, radar and map legend cannot persist preference changes. Save v5 and assets are unchanged. No new geometry needs a triangle check.

## Provisional Session 10 picks

- Centered ranks up to ten wide at 1.45 m spacing, mirrored across midfield. The fronts start 7 m apart and each Chieftain starts 8 m from center.
- First Chieftain down loses, including when warriors survive. Both down on one physics tick is a draw. No player succession. The session freezes the field and retains a winner ID until teardown.
- Two independent scrollable army ledgers, one shared cap, mode and footer. Back to Builder retains the edited armies.
- Fixed 21 m side-on spectator camera over midfield through the existing Arena rig.

## Verification

Godot 4.3 stable official 77dcf97d8 on Linux. Imported once with `--headless --editor --import`. Each script ran from the project root in a fresh scratch directory with APPDATA, CHRIST_FALLOW_QA_APPDATA, XDG_DATA_HOME and XDG_CONFIG_HOME set to that directory. The Linux equivalent was

```sh
godot --headless --max-fps 180 --quit-after 60000 --path . --script res://scripts/tools/verify_custom_battles.gd -- --large-ui
```

Omit the last argument for default scale. Non-title cases generally used `--fixed-fps 60` instead of the process cap. Unpaced title tests can hit the frame limit before asynchronous terrain preparation completes. Such an exit 0 without a pass marker does not count. Separate console and stderr logs were checked for FAIL, script errors, parse errors and script load failures. The headless dummy renderer emits null mesh parameter errors (`m` in mesh_get_surface_count) and teardown allocation warnings. These are recorded separately from verifier failures.

The extended gate creates a real campaign save, enters via keyboard and mouse, changes both ledgers, checks the cap, tiers, counts, spawned stats and kit, then uses Z, Rally, Charge, pause and the refused actions. Both battles run to a natural Chieftain fall without injected damage. The gate exercises both end buttons, live pause return, fresh New Game and Continue. It compares campaign and preference bytes, timestamps and file lists, and checks for surviving battle nodes, groups, units and navigation obstacles.

| Script (verify_ prefix) | Cloud case suffix | Exit | Marker or outcome | PASS lines |
|---|---|---:|---|---:|
| arena_trials | Mtmc | 0 | ARENA TRIALS VERIFICATION PASSED (137 checks) | 137 |
| boss_mechanics | 3Dy6 | 0 | No marker | 3 |
| campaign_save | b1ZA | 0 | CAMPAIGN SAVE VERIFICATION PASSED (410 checks) | — |
| campaign_ui | MgEt | 1 | CAMPAIGN UI VERIFICATION FAILED · flagged lines 9 | 147 |
| campaign_ui-large | 7LgO | 1 | CAMPAIGN UI VERIFICATION FAILED · flagged lines 3 | 153 |
| cave_expedition | cd18 | 1 | No marker · flagged lines 1 · FAIL First-person exit removes the torch and restores the parked shield | 160 |
| chieftain_combat | p0qc | 0 | CHIEFTAIN COMBAT VERIFICATION PASSED (73 checks) | 73 |
| combat_feedback | xQ2i | 1 | No marker · flagged lines 1 · FAIL Normal dash and arm wound update the shared chieftain HUD | 22 |
| combat_mobility | LXKL | 0 | COMBAT MOBILITY VERIFICATION PASSED (93 checks) | 93 |
| custom_battles | ysj3 | 0 | VERIFICATION PASSED (136 checks) | 136 |
| custom_battles-large | g55J | 0 | VERIFICATION PASSED (136 checks) | 136 |
| diplomacy_leaders | wdxF | 0 | DIPLOMACY LEADERS VERIFICATION PASSED | — |
| distant_colonies | Rzz5 | 124 | No marker | 2 |
| downed_combat | MucY | 0 | DOWNED COMBAT VERIFICATION PASSED (30 checks) | 30 |
| equipment_system | 94wW | 1 | EQUIPMENT SYSTEM VERIFICATION FAILED (329 passed, 3 failed) · flagged lines 3 | 329 |
| first_person_pov | gJoB | 0 | No marker | 3 |
| living_tribe | njug | 1 | LIVING TRIBE VERIFICATION FAILED · flagged lines 2 | 155 |
| living_valley | ZuOZ | 0 | ALL 31 LIVING VALLEY CHECKS PASSED | 31 |
| living_wilderness | gzQt | 0 | ALL 56 LIVING WILDERNESS CHECKS PASSED | 56 |
| long_campaign | af6B | 0 | ALL 23 LONG CAMPAIGN SOAK CHECKS PASSED | 23 |
| map_fog | SEG8 | 0 | No marker | 6 |
| map_fog-large | TiCM | 0 | No marker | 6 |
| o4b_pacing | 1o96 | 124 | No marker | — |
| o5e_arena_controls | 1syg | 0 | O5E ARENA CONTROLS PASSED layout=B checks_failed=0 | 38 |
| opening_cavern | MtqW | 1 | OPENING CAVERN VERIFICATION FAILED (12 of 258 failed) · flagged lines 13 | 246 |
| opening_tutorial | cqbX | 1 | OPENING TUTORIAL VERIFICATION FAILED · flagged lines 1 | 97 |
| player_gathering | iCHl | 0 | PLAYER GATHERING VERIFICATION PASSED (88 checks) | 88 |
| raid_types | iSI0 | 1 | No marker · flagged lines 1 · FAIL Isolated campaign data and Forward+ | — |
| raid_types (diagnostic) | tFYw | 0 | RAID TYPES VERIFICATION PASSED (77 checks) | 77 |
| role_kits | sIWt | 0 | No marker | — |
| role_kits (diagnostic) | yjhw | 0 | LIVE KITS ONLY (headless diagnostic) PASSED | — |
| seasonal_festivals | H2gA | 1 | No marker · flagged lines 1 · FAIL Isolated Forward+ campaign | — |
| seasonal_festivals (diagnostic) | d8vG | 0 | SEASONAL FESTIVALS VERIFICATION PASSED (100 checks) | 100 |
| solid_props | PvFR | 0 | SOLID PROPS VERIFICATION PASSED (51 checks) | 51 |
| standing_gate | wiyV | 0 | No marker | — |
| tactical_combat | JNaU | 0 | TACTICAL COMBAT VERIFICATION PASSED (34 checks) | 34 |
| travelling_groups | a5XB | 0 | TRAVELLING GROUPS VERIFICATION PASSED | 59 |
| warband_rally | JJaM | 1 | No marker · flagged lines 1 · FAIL The squad starts towards the rally | 20 |
| world_economy | Hjcm | 0 | WORLD ECONOMY VERIFICATION PASSED | 57 |
| world_prompts | GOx9 | 0 | WORLD PROMPTS VERIFICATION PASSED (63 checks) | — |
| world_systems | KFhZ | 1 | No marker · flagged lines 1 · FAIL Isolated campaign data and Forward+ | — |
| world_systems (diagnostic) | VCBg | 0 | O7 WORLD SYSTEMS VERIFICATION PASSED (276 checks) | 276 |

An em dash means the suite did not enumerate individual passes. A marker with a check total takes precedence over counts of printed PASS lines. A missing marker, any script error or a failed assertion keeps that case open regardless of exit status.

## Rendering and performance

The cloud computer had no display server. I extracted a software Vulkan driver and Xvfb locally, but Xvfb could not open its local display sockets. No rendered captures were produced. The 90-frame time below includes headless process pacing and concurrent CPU work. It says nothing about Windows or GPU performance.

- custom_battles with 600 points per army averaged 7.87 ms per headless process frame.
- custom_battles-large with 600 points per army averaged 11.27 ms per headless process frame.

## Departures and open checks

- The Windows PowerShell runner and native GPU were unavailable. The Linux staged check covers only text changes, each under 25 MiB, and an unchanged 121,505,036-byte assets tree under 300 MiB. No audio, heightmap, model, texture or import metadata changed.
- Campaign UI had nine default failures and three large-UI failures (compact guide, captured-caveman refresh and portrait). On a separate archive of the pinned commit the same nine default failures and all three large failures reproduced, with six more on large. The three equipment stagger failures reproduced on the pinned commit too. The opening tutorial failed the compact guide height. Living Tribe failed the two rendered portrait checks.
- The opening cavern failed 12 of 258 checks around Brok's dialogue, recruitment and guide state, including a subsequent nil access. First-person POV failed mouse capture, movement and reticle checks. Boss mechanics failed entry to Hollow Jaw and the Bone-Tooth HUD. These remain open on Windows. No general campaign fixes were made for them.
- Unmodified world systems, seasonal festivals and raid types require a rendering device. Separate scratch-only diagnostic copies retained the isolated data guard and exercised their logic without the display requirement. The role kit diagnostic exercised live kits without the capture step. The full role kits, standing gate, fog and Rally suites need rendered frames. The arena control matrix completed all 36 bouts. O5E's marker reports failures, with successful checks counted from the log.
- One intermediate large-UI rerun (fbjY) aborted with exit 134 after Godot logged a worker-thread notification error at the root. The full subsequent run completed. No Windows driver inference can be drawn. The long campaign soak passed once and a repeat (kjcV) failed the Day 61 band level check. The distant-colony diagnostic timed out after 300 seconds.
- For Windows, run the project runner with separate fresh app data and `--out-dir` under `scratch/j20/` for both scales. Capture the default and filled builder, large UI, player start and melee in both views, spectator and end banner. Check the adult models, camera framing, keyboard focus, frame times and the open cases above.

## Left for Job 21

Record casualties, survivors and KOs before field disposal. Build results and a same-seed rematch around the retained setup. Measure the cap scenarios on the target GPU before changing the provisional 600, 3,000 or 30 limits. The setup seed and armies are retained for the builder. Deterministic combat replay is outside this change.
