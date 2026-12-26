# P6 · Ash Horn and Barrius of Ugh

26 December 2026 · Linux review on `job/p6-ash-horn` from local P5 `81a76ef`

The [opening plan](../design/DEMONIC_INFESTATION.md) starts at the painted shrine. Approaching it leaves the den quiet. Use Interact or the guide button to release the masked guardian. The first defeat starts a 2.4-second transformation in place. The gate stays shut, the reward stays hidden and further hits cannot skip the change. Only the Ascendant’s defeat opens the gate and grants the Level 2 milestone. His bundle supplies five Food and a hide once.

## Fight and rescue

- The owner’s two GLBs in `assets/models/cave/ash_horn/` supply 2,996 and 3,595 triangles respectively. The 17-bone upright skin follows the existing physical combat rig. Guard, parry, shield bash and player momentum retain the existing contact rules. A shadowless fire-coloured light fills the face.
- The 34-bone Ascendant has 210 HP after the 180 HP upright form. The beast walks and commits to marked slams, leaps, charges and shockwaves. Its supplied wing animation accompanies a travelling leap. Physical strikes test the head, chest and pelvis. Thin wings and tail stay outside the damage volumes. Shared cave geometry and movement checks constrain the body. The wing tips can intersect scenery near the walls and pillars.
- The models supply breathing, roar and flap clips. Limb tracking, gait, transition and collapse are procedural. Check hand alignment, camera clearance, how the wings read at melee range and recovery timing during owner playtesting. P2 remains a separate branch.
- Barrius of Ugh asks for food beyond the gate. Take the bundle, spend three Food or leave and return before exiting. The dialogue keeps the Chieftain’s selected greeting. The old captive recording differs from the approved text, so Barrius replies in text. Follow, Hold and the choice of Campfire site remain available. No audio assets changed.
- Save v5 accepts absent fields. The optional form flag, remaining transformation time and den position keep one boss through warm and cold loads. The active fight retains HP and restarts at its home position. A checkpoint retry replenishes the current form. Only the saved captive with the original default name is renamed. Historical entries and custom names remain intact.
- Faith remains hidden. The wider shrine campaign and settlement resistance belong to P7.

## Reproduction

Source `~/Godot/4.8-stable/cf-qa-env.sh`. Each case uses `pwsh -NoProfile -NonInteractive` with `/tmp/cfo10w30/run-case.ps1 -Project <worktree> -Id <unique> -QuitFrames 60000 -Script res://scripts/tools/<script>`. Pass script options through `-CaseArgs`. Run a single Forward+ Vulkan process. Before cases use the P5 worktree. Evidence lives outside Git in `~/Desktop/cf-lab-59175f992d/p6-ash-horn/` with full commands and a rendered gallery.

## Realtime Linux samples

Each matched room view uses 30 warm-up frames and 120 measured frames. The table summarises the ten stations in both cameras. The maximum is the slowest view’s p95. Both tours visit the dormant den. The separate full-route captures show the live boss.

| Tour | Median view p95 | Maximum view p95 | Highest draw count |
| --- | ---: | ---: | ---: |
| P5 | 5.33 ms | 8.46 ms | 1304 |
| P6 | 5.26 ms | 8.71 ms | 1349 |

The scratch script `den.gd` extends the tour with a live encounter. It places the Chieftain six metres from the guardian, runs 30 warm-up frames and 450 measured frames per view and checks that the fight remains live. For a direct comparison the script spawns each form at full health. This measures a short approach and contact window. The full route tests the transformation separately.

| Live den | Third person p95 | First person p95 |
| --- | ---: | ---: |
| P5 guardian | 5.27 ms | 5.72 ms |
| P6 Ash Horn | 5.33 ms | 5.36 ms |
| P6 Ascendant | 5.58 ms | 5.49 ms |

At close range the boss bar can cover the top of the mask in first person, and the wings extend beyond the frame. Third person gives a clearer view of the whole creature. Both wrists now follow the original weapon grips within 3 cm in the stagger check. The initial angle-only pose left about 40 cm of separation.

| Scenario | Build | Median ms | p95 ms | p99 ms | Maximum ms | Over 16.7 ms | Sim speed | Contact |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| chieftain-melee | P5 | 4.897 | 12.734 | 17.360 | 22.438 | 2/180 | 1.003 | 1 hit |
| chieftain-melee | P6 | 4.632 | 10.285 | 11.833 | 14.892 | 0/180 | 0.995 | 1 hit |
| custom-600 | P5 | 2.817 | 5.995 | 7.391 | 7.476 | 0/180 | 0.987 | 7 damaged |
| custom-600 | P6 | 2.268 | 6.420 | 7.878 | 8.570 | 0/180 | 0.992 | 7 damaged |
| custom-1500 | P5 | 4.364 | 11.753 | 12.793 | 15.661 | 0/180 | 0.997 | 18 damaged |
| custom-1500 | P6 | 4.493 | 11.055 | 14.074 | 14.697 | 0/180 | 0.999 | 16 damaged |
| custom-3000 | P5 | 3.671 | 9.520 | 12.587 | 20.593 | 1/180 | 0.996 | 10 damaged |
| custom-3000 | P6 | 3.729 | 9.027 | 11.457 | 11.649 | 0/180 | 0.991 | 10 damaged |

The standard runs have a 45-frame warm-up and 180 measured frames. Contact counts can vary. Short samples do not establish sustained performance.

## Accepted runs

Each row requires exit 0, the stated marker and clean console and stderr logs. Only Linux ran here. Owner playtesting remains deferred to P8.

| Case | Script and options | Result |
| --- | --- | --- |
| `p6-before-1798249984852862871` | `verify_opening_cavern.gd --capture-review` | OPENING CAVERN VERIFICATION PASSED (385 checks) |
| `p6-oldtour-1798250901516155901` | `capture_waking_hollow_rooms.gd -Realtime` | WAKING HOLLOW ROOM TOUR PASSED (10 stations) |
| `p6-after-1798251249635732391` | `capture_waking_hollow_rooms.gd -Realtime` | WAKING HOLLOW ROOM TOUR PASSED (10 stations) |
| `p6-boss-1798251300027086351` | `verify_boss_mechanics.gd` | BOSS MECHANICS VERIFICATION PASSED (64 checks) |
| `p6-mobility-1798251364560198495` | `verify_combat_mobility.gd` | COMBAT MOBILITY VERIFICATION PASSED (111 checks) |
| `p6-prompts-1798251422648752569` | `verify_world_prompts.gd` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `p6-cave_expedition-1798250502162329556` | `verify_cave_expedition.gd` | CAVE EXPEDITION VERIFICATION PASSED (162 checks) |
| `p6-cave_threshold-1798250775381955380` | `verify_cave_threshold.gd` | CAVE THRESHOLD VERIFICATION PASSED (194 checks) |
| `p6-cave_persistence-1798250951347853666` | `verify_cave_persistence.gd` | CAVE PERSISTENCE VERIFICATION PASSED (43 checks) |
| `p6-shrine_encounter-1798251203753494279` | `verify_shrine_encounter.gd` | SHRINE ENCOUNTER VERIFICATION PASSED (45 checks) |
| `p6-opening_tutorial-1798252407541561579` | `verify_opening_tutorial.gd` | OPENING TUTORIAL VERIFICATION PASSED |
| `p6-chieftain_combat-1798252452361084953` | `verify_chieftain_combat.gd` | CHIEFTAIN COMBAT VERIFICATION PASSED (48 checks) |
| `p6-first_person_pov-1798252498512438603` | `verify_first_person_pov.gd` | FIRST PERSON POV VERIFICATION PASSED |
| `p6-chieftain_look-1798252560358747585` | `verify_chieftain_look.gd` | CHIEFTAIN LOOK VERIFICATION PASSED (565 checks) |
| `p6-peaks-1798251471378422360` | `verify_opening_cavern.gd --chieftain-lineage=peaksmen` | OPENING CAVERN VERIFICATION PASSED (354 checks) |
| `p6-look-1798251660904658245` | `verify_opening_cavern.gd --chieftain-body=braided --chieftain-skin=dark --chieftain-face=ochre_mask` | OPENING CAVERN VERIFICATION PASSED (354 checks) |
| `p6-matrix-1798252601260931483` | `verify_p4.gd` | P4 AMMUNITION VERIFICATION PASSED (109 checks) |
| `p6-save-1798251850416320851` | `verify_campaign_save.gd` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `p6-cave-1798251936048187100` | `verify_opening_cavern.gd` | OPENING CAVERN VERIFICATION PASSED (354 checks) |
| `p6-custom-1798252648020655585` | `verify_custom_battles.gd` | VERIFICATION PASSED (182 checks) |
| `p6-ui-1798252742366528026` | `verify_campaign_ui.gd` | CAMPAIGN UI VERIFICATION PASSED |
| `p6-ui110-1798252795598386471` | `verify_campaign_ui.gd --large-ui` | CAMPAIGN UI VERIFICATION PASSED |
| `p6-wild-1798252849473300249` | `verify_wild_bands.gd` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `p6-controls-1798252914922078582` | `verify_controls_and_menu_safety.gd` | CONTROLS AND MENU SAFETY VERIFICATION PASSED (127 checks) |
| `p6-melee-1798252955789105909` | `verify_physical_combat.gd --k1j-only` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `p6-held-1798253000437625286` | `verify_physical_combat.gd --k1i-only` | PHYSICAL COMBAT VERIFICATION PASSED (77 checks) |
| `p6-final-1798251002742694698` | `verify_opening_cavern.gd --capture-review` | OPENING CAVERN VERIFICATION PASSED (423 checks) |
| `p6-strikes-1798252125043388011` | `verify_physical_combat.gd --movie-k1f-bosses` | PHYSICAL COMBAT VERIFICATION PASSED (4 checks) |
| `p6-old-chieftain-melee-1798250202003265592` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p6-new-chieftain-melee-1798252297755039133` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p6-old-custom-600-1798250167904513099` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-600` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p6-new-custom-600-1798252263838837690` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-600` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p6-old-custom-1500-1798250240860177979` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p6-new-custom-1500-1798252337039458081` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p6-old-custom-3000-1798250276728013556` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p6-new-custom-3000-1798252372690472762` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p6-oldden-1798252166658693894` | `den.gd -Realtime --frames=450` | WAKING HOLLOW ROOM TOUR PASSED (2 stations) |
| `p6-newden-1798252214190438362` | `den.gd -Realtime --frames=450` | WAKING HOLLOW ROOM TOUR PASSED (3 stations) |
