# P5 · The Waking Hollow

25 December 2026 · `job/p5-waking-hollow` on local P4 `8f233bb` · [Owner’s first playtest](OWNER_PLAYTEST_01.md)

## What changed

The opening card describes the pull beneath the stone. The player can still turn away. On first entry, **Your first steps** pauses play and covers WASD, jump and double jump, crouch and collecting. Movement is fixed in the controller. The other actions use the current bindings. **Continue**, Enter, Space and Escape dismiss the lesson. The same pause and focus handling protects **A place of your own** on emergence, which introduces Build, Tribe, Pack, Orders and Pause. The player picks the Campfire site.

The first room now holds four spears and a wood shield before the low passage. Approach from either side to change the first pickup. Each action updates the equipment, objective card, physical rack and P4 ammunition. The first bundle includes the equipped spear. The optional hide target and gallery remain farther inside.

The nook uses Hollow Jaw’s animated cave lion, with 98 HP, 3.45 m/s pursuit, 1.94 m attack reach, 12 base damage and 3.1 seconds between attack starts at minimum. The coil and recovery play at 72% speed. Contact uses the existing animated strike probe at full speed. The shield and physical counter reward timing and aim, preserving the Half Sword goal of momentum and real contact. P2 hand and spear handling is still isolated for P8.

Beating the lion or getting past its room triggers a rumble, guide text and a trail of red coals. A single MultiMesh draws the trail. The shrine lights its existing paintings until activation. Deliberate interaction after collecting the gear releases the guardian. Crossing the den alone leaves it empty. This pass keeps the existing cave layout, gallery, Bone-Tooth and Brok. P6 owns the Ash Horn transformation and Barrius of Ugh. P7 owns shrine spread. Faith stays hidden.

## Persistence

The optional Save v5 opening block adds `spears_taken`, `shield_taken` and `shrine_awake`. Wrong types fail validation before restore. A legacy completed cache implies both pickups. Old saves that reached the den keep the boss available. New saves can preserve a dormant shrine there. The lion keeps `waking_whelp` as its stable defeat ID. Movement help uses the existing first-entry flag. The old valley start and Skip remain available.

## Review and reproduction

The external lab is `~/Desktop/cf-lab-59175f992d/p5-waking-hollow/`. Open `index.html` for the playable route, both paused lessons at 1280×720, 1600×900 and 1920×1080 at 100% and 110%, and ten matched P4/P5 stations in both cameras. The room tour clears wildlife for repeatability. Use the live route captures for the lion. Each accepted case directory holds the logs, exact invocation and exit file. No captures or saves belong in Git.

Linux Mint, Godot 4.8 stable 6b1d9928d, Forward+ Vulkan on RTX 3060 Ti. Source `~/Godot/4.8-stable/cf-qa-env.sh`, then invoke `/tmp/cfo10w30/run-case.ps1` through `pwsh -NoProfile -NonInteractive` with `-QaRoot /tmp/cfo10w30 -Project <worktree> -Id <fresh-id> -QuitFrames 60000 -Script res://scripts/tools/<script>.gd`. Supply the flags below in `-CaseArgs` and pass `-Realtime` directly where indicated. Run one process at a time. The control uses sibling `p4-ammo`.

## Realtime Linux samples

Each matched room view uses 30 warm-up frames and 120 measured frames. The table summarises the ten stations in both cameras. The maximum is the slowest view’s p95. The boss is present in the old den and absent before activation in P5.

| Tour | Median view p95 | Maximum view p95 | Highest draw count |
| --- | ---: | ---: | ---: |
| Before | 5.27 ms | 8.95 ms | 1279 |
| After | 5.35 ms | 8.31 ms | 1325 |

| Scenario | Build | Median ms | p95 ms | p99 ms | Maximum ms | Over 16.7 ms | Sim speed | Contact |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| chieftain-melee | P4 | 4.715 | 11.890 | 12.606 | 13.030 | 0/180 | 1.001 | 1 hit |
| chieftain-melee | P5 | 4.913 | 11.358 | 15.228 | 15.342 | 0/180 | 1.001 | 1 hit |
| custom-600 | P4 | 2.877 | 6.225 | 9.129 | 9.713 | 0/180 | 0.988 | 7 damaged |
| custom-600 | P5 | 2.819 | 5.703 | 7.603 | 7.735 | 0/180 | 0.995 | 7 damaged |
| custom-1500 | P4 | 4.348 | 11.379 | 12.153 | 14.228 | 0/180 | 1.000 | 17 damaged |
| custom-1500 | P5 | 4.952 | 12.418 | 17.551 | 20.760 | 4/180 | 0.999 | 18 damaged |
| custom-3000 | P4 | 3.800 | 9.436 | 13.903 | 13.992 | 0/180 | 0.997 | 12 damaged |
| custom-3000 | P5 | 3.748 | 9.789 | 12.431 | 13.195 | 0/180 | 0.989 | 12 damaged |
| custom-1500 repeat | P4 | 4.605 | 11.189 | 12.717 | 13.137 | 0/180 | 0.993 | 16 damaged |
| custom-1500 repeat | P5 | 4.468 | 13.086 | 16.031 | 18.182 | 1/180 | 0.999 | 15 damaged |
| custom-1500 traced | P4 | 3.692 | 10.285 | 11.927 | 14.956 | 0/1500 | 1.000 | 32 damaged |
| custom-1500 traced | P5 | 3.707 | 10.490 | 12.234 | 18.334 | 2/1500 | 1.000 | 23 damaged |

The standard runs have a 45-frame warm-up and 180 measured frames. The traced Custom 1500 pair uses 1,500 measured frames. The initial P5 Custom 1500 sample crossed 16.7 ms four times and the repeat once, against zero on both P4 short runs. These short comparisons check for regressions. Different runs can include different contacts. They do not establish sustained performance or a causal speedup.

The longer P5 trace recorded eight casualties and two over-budget frames, 604 and 605. The first coincided with one canvas pipeline compilation and the second with a wound indicator and two meshes. Both spent over 10 ms before processing. The P4 trace had four casualties and zero over-budget frames. Both ran at 1.000× simulation speed. The cause remains unconfirmed. Keep Custom 1500 under observation during integrated playtesting.

## Accepted runs

Each row requires exit 0, the stated marker and clean console and stderr logs. Only Linux ran here. Owner playtesting remains deferred to P8.

| Case | Script and options | Result |
| --- | --- | --- |
| `p5-before-1798197850517148217` | `capture_waking_hollow_rooms.gd -Realtime` | WAKING HOLLOW ROOM TOUR PASSED (10 stations) |
| `p5-after-1798238350702444267` | `capture_waking_hollow_rooms.gd -Realtime` | WAKING HOLLOW ROOM TOUR PASSED (10 stations) |
| `p5-boss-1798236988503584145` | `verify_boss_mechanics.gd` | BOSS MECHANICS VERIFICATION PASSED (64 checks) |
| `p5-mobility-1798237467142895699` | `verify_combat_mobility.gd` | COMBAT MOBILITY VERIFICATION PASSED (111 checks) |
| `p5-prompts-1798198768081868676` | `verify_world_prompts.gd` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `p5-cave_expedition-1798198836461232332` | `verify_cave_expedition.gd` | CAVE EXPEDITION VERIFICATION PASSED (162 checks) |
| `p5-cave_threshold-1798237111296696342` | `verify_cave_threshold.gd` | CAVE THRESHOLD VERIFICATION PASSED (194 checks) |
| `p5-cave_persistence-1798198974333864395` | `verify_cave_persistence.gd` | CAVE PERSISTENCE VERIFICATION PASSED (43 checks) |
| `p5-shrine_encounter-1798199026098989037` | `verify_shrine_encounter.gd` | SHRINE ENCOUNTER VERIFICATION PASSED (45 checks) |
| `p5-opening_tutorial-1798199072937124838` | `verify_opening_tutorial.gd` | OPENING TUTORIAL VERIFICATION PASSED |
| `p5-chieftain_combat-1798239102153229489` | `verify_chieftain_combat.gd` | CHIEFTAIN COMBAT VERIFICATION PASSED (48 checks) |
| `p5-first_person_pov-1798237989112319464` | `verify_first_person_pov.gd` | FIRST PERSON POV VERIFICATION PASSED |
| `p5-chieftain_look-1798237281751391684` | `verify_chieftain_look.gd` | CHIEFTAIN LOOK VERIFICATION PASSED (565 checks) |
| `p5-peaks-1798238401612985573` | `verify_opening_cavern.gd --chieftain-lineage=peaksmen` | OPENING CAVERN VERIFICATION PASSED (324 checks) |
| `p5-look-1798236630173819143` | `verify_opening_cavern.gd --chieftain-body=braided --chieftain-skin=dark --chieftain-face=ochre_mask` | OPENING CAVERN VERIFICATION PASSED (324 checks) |
| `p5-matrix-1798237525368501319` | `verify_p4.gd` | P4 AMMUNITION VERIFICATION PASSED (109 checks) |
| `p5-save-1798237577051305726` | `verify_campaign_save.gd` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `p5-cave-1798238573581812961` | `verify_opening_cavern.gd` | OPENING CAVERN VERIFICATION PASSED (324 checks) |
| `p5-custom-1798237663728259247` | `verify_custom_battles.gd` | VERIFICATION PASSED (182 checks) |
| `p5-ui-1798237836981139577` | `verify_campaign_ui.gd` | CAMPAIGN UI VERIFICATION PASSED |
| `p5-ui110-1798237889870186880` | `verify_campaign_ui.gd --large-ui` | CAMPAIGN UI VERIFICATION PASSED |
| `p5-wild-1798238050355480316` | `verify_wild_bands.gd` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `p5-controls-1798238116463303555` | `verify_controls_and_menu_safety.gd` | CONTROLS AND MENU SAFETY VERIFICATION PASSED (127 checks) |
| `p5-melee-1798238157487284066` | `verify_physical_combat.gd --k1j-only` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `p5-held-1798238248528092365` | `verify_physical_combat.gd --k1i-only` | PHYSICAL COMBAT VERIFICATION PASSED (77 checks) |
| `p5-final-1798238918486261217` | `verify_opening_cavern.gd --capture-review` | OPENING CAVERN VERIFICATION PASSED (385 checks) |
| `p5-strikes-1798238302718677695` | `verify_physical_combat.gd --movie-k1f-bosses` | PHYSICAL COMBAT VERIFICATION PASSED (4 checks) |
| `p5-old-chieftain-melee-1798197900830567995` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-new-chieftain-melee-1798238808563782690` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-old-custom-600-1798239361128013361` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-600` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-new-custom-600-1798239284529502414` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-600` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-old-custom-1500-1798197940086422338` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-new-custom-1500-1798238847814065689` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-old-custom-3000-1798197976458988119` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-new-custom-3000-1798238883621849312` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-old-repeat1500-1798239152961347632` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-new-repeat1500-1798239188381344424` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-old-trace1500-1798239318431046117` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500 --samples=1500 --trace-hitches` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p5-new-trace1500-1798239241549999481` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500 --samples=1500 --trace-hitches` | CAMPAIGN FRAME BENCHMARK COMPLETE |

## Development findings

- The first shrine props added two embedded lights. Skull poles and illuminated altar paint brought the interior back to 19 shadowless lights against a budget of 20.
- Measuring the lion after taking screenshots missed its approach. Capture now precedes enabling movement. The test checks pursuit, a surviving first throw, warning, guarded damage and a physical spear finish.
- The full route checks both pickup orders, malformed optional fields, F9/F10, cold Continue, the dormant den, the gate, recruitment and refusal, Skip, the valley start and the Campfire. Review mode now checks image dimensions after resizing as well as modal bounds.
- The boss fixture froze the guardian outside the den while it was returning home. It now crosses the boundary, requires engagement and allows the 350 ms HUD refresh before checking the named encounter and spear tell.
- The practice target now faces the hunter’s remains independently of the relocated rack. Two runs at High Throat walked past the retreat waypoint on a cross-slope. The threshold verifier corrects heading while holding the original movement key. Arrival distance, time limit, ground and jump tolerances are unchanged.
- On P4 the same three legacy suites failed for Chieftain combat, first-person view and appearance. The P5 fixtures use the current roll binding, a quick hook, a held diagonal guard settled before the live chest thrust and both rendered forearms against the imported body palette. The POV test supplies the replacement shaft and separates saddle inputs from spent projectiles. The damage, live parry, skin, ammunition and mount assertions remain required.
- Physical body teardown now checks ownership when a deferred removal runs. This avoids touching nodes already detached during scene exit. The change is confined to cleanup.
- The rendered marker on the shrine uses two-sided emission to match the source painting. The alert and coal trail remain visible with muted audio.
