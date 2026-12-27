# P7 · Demon shrines and the settlement watch

26 December 2026 · Linux review on `job/p7-infestation`, based on local P6 `d1b7457`

## What to try

1. Complete the Waking Hollow and found a settlement. Ash Horn’s defeat appears in the Chronicle and buys one extra night before the surface threat peaks. Valley and Skip starts can play the same campaign.
2. Read the scout report. Open the world map with M. Two reports mark previously untouched shrines in different regions, chosen by distance from the first completed Campfire. Track shrine or T sets a waypoint. A marker can appear in fog without revealing surrounding terrain.
3. Keep a fit adult other than the Chieftain within 75 m of a completed Campfire. On the map select Patrol or press H. Four Food covers three staffed nights while keeping six in reserve. Taking everyone away suspends the watch and preserves its remaining supplies. Outside the map H retains the Warhorn binding.
4. At a marked shrine, use Interact and confirm. Watch for a javelin thrower. Defeat the horned demon to release the possessed villager. A green ring replaces the red crown, the next daily report describes the rescue, and the map records liberation. The other site still needs attention. Check the original trial at the liberated site.

## Rules and limitations

- The [campaign example](../design/DEMONIC_INFESTATION.md) starts local pressure at 1, or 0 with the cave victory. Each unprotected midnight increases it by one up to 3. Each subsequent night at 3 costs two Food per site if six can remain. A staffed watch reduces pressure by one instead. The watch is a settlement duty, with no new squad orders or pathfinding.
- The shrine demon reuses the owner’s upright Ash Horn skin with the existing physical combat rig. The worshipper uses ranged combat. A protected encounter character represents the afflicted villager. Liberation returns them home in the report and removes the enemy group. The player does not gain another permanent follower. The P7 verifier uses live Interact and confirmation, then applies lethal damage directly for the victory checks. Check encounter difficulty and silhouette recognition in P8. Pressure is local to each reported region. Transmission across the realm, permanent casualties and final victory remain open.
- Liberation is permanent for this example. Each original event retains its three clears and cooldowns. Only untouched sites qualify. The optional v5 block stores site IDs with pressure 0–3 or liberated −1 and the remaining patrol nights. As with the original trials, withdrawal or loading mid-fight resets the encounter. No active opponent or victim is restored. The opening hold, pause, Arena, practice and Custom Battle exclude pressure changes.
- The surface models carried a bright embedded point light. The two marked sites use a lower energy and switch colour on liberation. The original fanfare, player combat and Faith switch remain unchanged.
- Map save validation now checks remembered camp IDs against the actual saved factions, including dynamic and defeated tribes. The previous reader accepted an unknown faction in the malformed-map test.

## Verification notes

The colony upkeep verifier remains a **failed baseline**. P6 `p7-oldupkeep-1798280914894067098` and P7 `p7-upkeep-1798280603970998405` both exited 1 on the same three assertions. A player Forager starts with explicit `UNARMED`. The recruitment path attempts the default spear exchange only for an empty weapon ID. The Warhorn assertion also expects zero remaining spears. Recruitment balance is unchanged. These cases are excluded from the pass table. The first P6 melee sample lost its target during warm-up and was rerun. A world-systems runner stopped before writing its exit file and was also rerun.

Source `~/Godot/4.8-stable/cf-qa-env.sh` and use `pwsh -NoProfile -NonInteractive` with `/tmp/cfo10w30/run-case.ps1 -Project <worktree> -Id <unique> -QuitFrames 60000 -Script res://scripts/tools/<script>` and options in `-CaseArgs`. One Forward+ Vulkan process at a time. The P6 before fixture, complete commands, logs and gallery live outside Git under `~/Desktop/cf-lab-59175f992d/p7-infestation/`.

## Realtime Linux samples

| Scenario | Build | Median ms | p95 ms | p99 ms | Maximum ms | Over 16.7 ms | Sim speed | Contact |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| chieftain-melee | P6 | 15.242 | 18.992 | 25.820 | 26.796 | 40/180 | 0.998 | 3 hits |
| chieftain-melee | P7 | 5.179 | 11.582 | 13.839 | 14.465 | 0/180 | 1.006 | 1 hit |
| custom-600 | P6 | 2.759 | 6.760 | 7.936 | 9.648 | 0/180 | 0.984 | 7 damaged |
| custom-600 | P7 | 2.668 | 5.491 | 6.859 | 7.463 | 0/180 | 0.987 | 7 damaged |
| custom-1500 | P6 | 3.862 | 10.576 | 12.241 | 13.449 | 0/180 | 0.989 | 16 damaged |
| custom-1500 | P7 | 3.904 | 11.120 | 12.521 | 12.637 | 0/180 | 1.004 | 16 damaged |
| custom-3000 | P6 | 3.713 | 9.418 | 12.828 | 14.174 | 0/180 | 0.994 | 10 damaged |
| custom-3000 | P7 | 3.643 | 10.854 | 14.884 | 17.301 | 1/180 | 1.007 | 12 damaged |
| chieftain-melee repeat | P6 | 4.824 | 10.900 | 13.227 | 13.249 | 0/180 | 1.001 | 1 hit |
| chieftain-melee repeat | P7 | 4.762 | 10.709 | 11.671 | 11.922 | 0/180 | 0.999 | 1 hit |
| custom-3000 traced | P6 | 3.508 | 9.164 | 10.644 | 15.015 | 0/1500 | 1.001 | 29 damaged |
| custom-3000 traced | P7 | 3.536 | 9.218 | 10.938 | 13.636 | 0/1500 | 1.000 | 28 damaged |

The standard runs have a 45-frame warm-up and 180 measured frames. In the short Custom 3000 pair, P7 crossed 16.7 ms once. With `--trace-hitches` and 1,500 measured frames, neither run crossed 16.7 ms. The repeat melee pair had one hit each and similar p95 values. The first accepted P6 sample took three hits and was much slower. Contact counts can vary. These samples do not establish sustained performance.

## Accepted runs

Each row requires exit 0, the stated marker and clean console and stderr logs. Only Linux ran here. Owner playtesting remains deferred to P8.

| Case | Script and options | Result |
| --- | --- | --- |
| `p7-before-1798280395850440340` | `before.gd` | P7 BASELINE PASSED |
| `p7-world-1798281440302333856` | `verify_world_systems.gd` | O7 WORLD SYSTEMS VERIFICATION PASSED (277 checks) |
| `p7-map-1798281208773266142` | `verify_map_fog.gd` | MAP FOG VERIFICATION PASSED (123 checks) |
| `p7-economy-1798280656666058545` | `verify_world_economy.gd` | WORLD ECONOMY VERIFICATION PASSED |
| `p7-arena-1798280703012551888` | `verify_arena_trials.gd` | ARENA TRIALS VERIFICATION PASSED (129 checks) |
| `p7-boss-1798281046677667199` | `verify_boss_mechanics.gd` | BOSS MECHANICS VERIFICATION PASSED (64 checks) |
| `p7-prompts-1798281111471553798` | `verify_world_prompts.gd` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `p7-shrine_encounter-1798280812477011470` | `verify_shrine_encounter.gd` | SHRINE ENCOUNTER VERIFICATION PASSED (45 checks) |
| `p7-save-1798281304945437750` | `verify_campaign_save.gd` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `p7-cave-1798281502432435278` | `verify_opening_cavern.gd` | OPENING CAVERN VERIFICATION PASSED (358 checks) |
| `p7-custom-1798281914988423914` | `verify_custom_battles.gd` | VERIFICATION PASSED (182 checks) |
| `p7-ui-1798282096797392066` | `verify_campaign_ui.gd` | CAMPAIGN UI VERIFICATION PASSED |
| `p7-ui110-1798282149982797725` | `verify_campaign_ui.gd --large-ui` | CAMPAIGN UI VERIFICATION PASSED |
| `p7-wild-1798282203665742235` | `verify_wild_bands.gd` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `p7-controls-1798282269464437033` | `verify_controls_and_menu_safety.gd` | CONTROLS AND MENU SAFETY VERIFICATION PASSED (127 checks) |
| `p7-melee-1798282310127844688` | `verify_physical_combat.gd --k1j-only` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `p7-held-1798282354901333764` | `verify_physical_combat.gd --k1i-only` | PHYSICAL COMBAT VERIFICATION PASSED (77 checks) |
| `p7-final-1798281390729326674` | `verify_p7.gd` | P7 INFESTATION PASSED (64 checks) |
| `p7-map110-1798281256706873557` | `verify_map_fog.gd --large-ui` | MAP FOG VERIFICATION PASSED (123 checks) |
| `p7-old-chieftain-melee-1798280266067662658` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-new-chieftain-melee-1798281727207419144` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-old-custom-600-1798280145213134253` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-600` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-new-custom-600-1798281692935089638` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-600` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-old-custom-1500-1798280317103438697` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-new-custom-1500-1798281766709847538` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-old-custom-3000-1798280357782243347` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-new-custom-3000-1798281802042182969` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-old-repeat-1798281836913212641` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-new-repeat-1798281875775682438` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-old-trace3000-1798282015286270526` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000 --samples=1500 --trace-hitches` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p7-new-trace3000-1798282056170583638` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000 --samples=1500 --trace-hitches` | CAMPAIGN FRAME BENCHMARK COMPLETE |
