# Q5B · Chieftain’s Pack

23 December 2026 · `job/q5b` based on `overhaul` at `39107f6` · awaiting owner review. Audio work stays separate.

## Playing the change

Open **Tribe → Pack** with Tab or use the rebindable **K** shortcut. Esc or K returns control to the world. **Keep finds** defaults to off to preserve shared gathering and existing campaigns. Turn it on to keep the Chieftain’s own harvested pieces, hand pickups, hunt rewards, raid loot and cave finds. Tribal workers and other units still supply the tribe.

- The pack has 24 stacks of up to 99. Surplus finds that do not fit as a whole go to the tribe. Take up to five resources or one stockpile item per press. Fractional harvest yields retain their value.
- Eat one Food to recover up to 8 HP. Equipment goes through the existing exchange rules. Replaced gear returns to shared stores. Gear follows the existing stock key, so recipes sharing a key use its first equipment definition.
- Split off half, rounded up. Drop a stack outside and recover the bundle with Interact within 3 m. Up to 24 bundles persist. Deposit one stack or the whole pack to shared stores. A nearby completed Storage Mound names the same destination.
- The pack is unavailable in Custom Battle, combat testing and for an Arena combatant. Physical attack input, momentum, contact and recovery remain unchanged. The drawer blocks world controls while open.
- The optional v5 `chieftain_inventory` field holds stacks, the collection preference and bundles with numeric coordinates. Unknown items, Faith, nonfinite values, invalid quantities, excess entries and out-of-world positions fail validation before restore. Missing data starts empty.

## Linux evidence

Godot 4.8 stable Forward+ Vulkan, RTX 3060 Ti. One process at a time with fresh application data. The gallery at `~/Desktop/cf-lab-59175f992d/q5b/index.html` includes an empty pack, gear, ground recovery, mound transfer and 1280×720, 1600×900 and 1920×1080 at 100% and 110%. Each accepted run has exit 0, the explicit marker below and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in either stream. Logs and exact commands are under the same lab in `logs/<tag>/`. No Windows execution.

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -QaRoot /tmp/cfo10w30 -Project '$HOME/Desktop/christ-fallow-wt/q5b' -Id '$id' -QuitFrames 60000 -Script res://scripts/tools/$script.gd $extra"
```

| Case ID | Script and options | Result |
| --- | --- | --- |
| `q5b-shots-1798046493376395883` | `verify_q5b` | Q5B PACK VERIFICATION PASSED (74 checks) |
| `q5b-controls-1798046617915116111` | `verify_controls_and_menu_safety` | CONTROLS AND MENU SAFETY VERIFICATION PASSED (127 checks) |
| `q5b-gather-1798046559538181688` | `verify_player_gathering` | PLAYER GATHERING VERIFICATION PASSED (97 checks) |
| `q5b-econ-1798045622472279243` | `verify_world_economy` | WORLD ECONOMY VERIFICATION PASSED |
| `q5b-save-1798045711769153502` | `verify_campaign_save` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `q5b-cave-1798045797418793867` | `verify_cave_expedition` | CAVE EXPEDITION VERIFICATION PASSED (162 checks) |
| `q5b-ui-1798045865630044074` | `verify_campaign_ui` | CAMPAIGN UI VERIFICATION PASSED |
| `q5b-ui110-1798045917279078562` | `verify_campaign_ui -CaseArgs @('--large-ui')` | CAMPAIGN UI VERIFICATION PASSED |
| `q5b-tutorial-1798045969270971762` | `verify_opening_tutorial` | OPENING TUTORIAL VERIFICATION PASSED |
| `q5b-props-1798046011471778721` | `verify_solid_props` | SOLID PROPS VERIFICATION PASSED (51 checks) |
| `q5b-standing-1798046069209357191` | `verify_standing_gate` | STANDING STONE GATE VERIFICATION PASSED |
| `q5b-systems-1798046107459794554` | `verify_world_systems` | O7 WORLD SYSTEMS VERIFICATION PASSED (277 checks) |
| `q5b-physical-1798046166832645900` | `verify_physical_combat -CaseArgs @('--k1j-only')` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `q5b-prompts-1798046209696561504` | `verify_world_prompts` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `q5b-custom-1798046254605101322` | `verify_custom_battles` | VERIFICATION PASSED (182 checks) |
| `q5b-wild-1798046357821243665` | `verify_wild_bands` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `q5b-custom1500-1798046421432938803` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `q5b-melee-1798046455309221903` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=chieftain-melee','--k1j')` | CAMPAIGN FRAME BENCHMARK COMPLETE |

## Realtime wall frame times

Each run samples 180 frames. Times are in milliseconds. The earlier Q5A measurements are comparison points from the same Linux desktop.

| Scenario | Track | Median | p95 | p99 | Max | Over 16.7 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| custom1500 | Q5A | 4.131 | 10.694 | 16.394 | 17.859 | 1/180 |
| custom1500 | Q5B | 4.185 | 10.068 | 17.295 | 17.569 | 2/180 |
| melee | Q5A | 6.543 | 13.152 | 25.361 | 60.833 | 4/180 |
| melee | Q5B | 6.568 | 11.912 | 25.323 | 54.212 | 3/180 |

Both p95 values fell in these samples. Custom 1500 crossed 16.7 ms twice and melee still peaked at 54.212 ms. These short runs cannot establish a sustained performance change.

World prompts reported three ObjectDB instances at shutdown compared with two in the Q5A log. The cause remains unconfirmed. All other accepted stderr logs were empty. An early controls attempt hit a script name collision, corrected before the passing runs. An interrupted economy run was repeated in fresh application data.

The final pack run includes the live raider death reward path, a wildlife kill, the one-time cave seam, a rejected higher-tier helmet exchange, a full pack, and recovery after a cold load. The gathering and controls suites both passed again after the final refinements.

Whitespace and the staged binary budget passed with an isolated Git index. Q5B remains uncommitted.
