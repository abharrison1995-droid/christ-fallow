# Refactor patterns

How to split a large owner script without changing behaviour, which helpers already exist, and the V1 refactor checklist. The completed November 2026 passes, their audit findings and original measurements are in the [archived refactor log](archive/pre-v1/REFACTOR_NOV_2026.md).

## Patterns

- **Stateless helpers.** Move a responsibility into a helper of static functions, loaded with `const Helper = preload("res://...")`. Helpers have no `class_name`, which keeps the preload graph acyclic.
- **Untyped owner argument.** A helper that needs live state takes the owner as an untyped first argument (`static func tick(owner, delta)`) instead of preloading the owner's script.
- **The owner keeps its surface.** State, signals, lifecycle, public methods, and every private method or field a verifier reads stay on the owner. Moved methods keep a thin forwarding wrapper with the same name and signature.
- **Typed reads.** Annotate types when reading untyped `Dictionary` or `Array` entries, owner members and `node.get("prop")`. Use `== true` or `!= null` for nullable flags. When a helper copies an object member into a typed local (`var leader: CharacterBody3D = p.leader_unit if is_instance_valid(p.leader_unit) else null`), guard it: assigning a freed instance to a typed variable is a runtime error, and the owner's own validity check may come later in the function.
- **Saves stay put.** Keep v5 keys, defaults, stable IDs and the spawn and restore order unchanged.
- **One owner per checkpoint.** Extract one owner at a time and commit each separately. Keep verification fixes and gameplay fixes in their own commits, with reproduction notes.
- **Measure before and after.** Run the same verifiers on the starting checkout and after each extraction, and record the commands and results.

## Extracted helpers

| Owner | Helpers | Responsibility |
| --- | --- | --- |
| [HumanUnit](../scripts/entities/human_unit.gd) | [UnitCombatAI](../scripts/entities/unit_combat_ai.gd), [UnitStats](../scripts/entities/unit_stats.gd), [UnitAIRoutines](../scripts/entities/unit_ai_routines.gd), [Visuals](../scripts/entities/human_unit_visuals.gd), [Serialization](../scripts/entities/human_unit_serialization.gd) | Combat decision ticks and attacks, stat math, civilian schedules and threat response, rigs, gear and wounds, and the v5 snapshot. The unit keeps navigation, HP, damage, death, physics ordering and the forwarding wrappers (`_process_*`, `_engage_*`, `_execute_attack_on`, `_fire_*`). |
| [GameState](../scripts/core/game_state.gd) | [DiplomacyConquestRules](../scripts/core/diplomacy_conquest_rules.gd), [CampaignSave](../scripts/core/campaign_save.gd), [CampaignStorage](../scripts/core/campaign_storage.gd) | Tribute, truces, opinion, conquest and victory; save validation; atomic file I/O. GameState keeps every method signature, state dictionary and signal. |
| [HUDController](../scripts/ui/hud_controller.gd) | [HUDPanels](../scripts/ui/hud_panels.gd), the drawers in [scripts/ui/drawers](../scripts/ui/drawers/) | Panel construction and live updates. The controller keeps widget references, overlay orchestration, shortcut routing and the wrappers the UI verifiers call. |
| [PlayerController](../scripts/entities/player_controller.gd) | [Build mode](../scripts/entities/player_build_mode.gd), [Camera rig](../scripts/entities/player_camera_rig.gd), [Interaction](../scripts/entities/player_interaction.gd), [Combat sweep](../scripts/entities/player_combat_sweep.gd) | Blueprint preview, validation and placement; the orbit, first-person and Arena cameras; Interact routing, the hand, deposit, feral, livestock, cave and weapon bench prompts and unit inspection; melee and player-node harvest sweep contact, blade glance, the obstacle ray, cleave targets, the first-person aim point and solo harvest credit. The controller routes input, movement, mounts and flight and keeps wrappers such as `_try_interact_or_harvest`, `_get_cleave_targets` and `_get_first_person_aim_point`. |
| [WorldGenerator](../scripts/systems/world_generator.gd) | [World spawners](../scripts/systems/world_spawners.gd), [SolidProps](../scripts/systems/solid_props.gd) statics | Wildlife herds, regional fauna, mounts and flyer nests, apexes, winter encounters and daily wanderers; node body registration, standing state, clearing and Build footprint checks. The world keeps `_spawn_animal`, `spawn_daily_wanderers`, `footprint_obstruction` and `_forget_resource_sites` (the one clearing path for new worlds and reloads). |
| [CaveExpedition](../scripts/systems/cave_expedition.gd), [OpeningCavern](../scripts/systems/opening_cavern.gd) | [Cave interior common](../scripts/systems/cave_interior_common.gd) | Teleport with spatial-index and camera sync, the safe exterior search, rock rays, ground aim and positional cues. Each interior keeps its state, rooms, torch loan, v5 fields and wrappers (`_teleport`, `_find_safe_world_position`, `rock_hit`). |
| [WildlifeEntity](../scripts/entities/wildlife_entity.gd) | [Husbandry](../scripts/entities/wildlife_husbandry.gd) | Taming, pens, maturity, training, harvest and mount seats. The entity applies motion and rider contact. |
| [ColonySimulation](../scripts/core/colony_simulation.gd) | [Abstract combat](../scripts/core/colony_abstract_combat.gd) | Military strength, scouts, raids and their outcomes. The simulation keeps the member ledger and save lifecycle. |
| [ColonyDrawer](../scripts/ui/drawers/colony_drawer.gd) | [Herds and outposts](../scripts/ui/drawers/colony_drawer_herds.gd), [Arena](../scripts/ui/drawers/colony_drawer_arena.gd) | Section builders, workforce readouts and Arena fighter selection. The drawer keeps tabs, widgets and focus. |

## V1 refactor before Wild Bands

V1 Job 7a ran early, before Job 4, as a behaviour-preserving cleanup on top of `2fb9179`. Each checkpoint is a local commit:

| Checkpoint | Commit | Change |
|---|---|---|
| 1 | `2c97a60` | Docs and hygiene: the V1 plan split into the queue and track specs, pre-V1 docs archived, slim entry docs. No code |
| 2 | `9bd0f19` | Deterministic downed combat reactions and the shared [verify_harness.gd](../scripts/tools/verify_harness.gd) |
| 3a | `45da2be` | PlayerController: [player_interaction.gd](../scripts/entities/player_interaction.gd) and [player_combat_sweep.gd](../scripts/entities/player_combat_sweep.gd). 2394 → 1812 lines |
| 3b | `93e0307` | WorldGenerator: [world_spawners.gd](../scripts/systems/world_spawners.gd), and one SolidProps footprint lifecycle. 1400 → 1265 lines |
| 3c | `d4d0607` | [cave_interior_common.gd](../scripts/systems/cave_interior_common.gd) shared by both interiors. CaveExpedition 1670 → 1623, OpeningCavern 1380 → 1339 lines |

- **Chieftain interaction and gathering.** Input routing stays in [PlayerController](../scripts/entities/player_controller.gd), resource eligibility in [GatheringRules](../scripts/core/gathering_rules.gd), and swing-harvest credit in [GameState](../scripts/core/game_state.gd) (`harvest_player_node`). Interact routing and its prompts are in the interaction helper; swing contact, cleave targets and the first-person aim point are in the combat sweep. Harvests never go through creature damage.
- **Scenery and resource footprints.** [SolidProps](../scripts/systems/solid_props.gd) owns the node footprint lifecycle: `body_of`, `body_blocks` and `set_body_standing` (felling and regrowth), `register_seeded_node` (new world and reload), `set_live_player_nodes` (placement), `clear_node_obstacles` through WorldGenerator's `_forget_resource_sites` (new world and reload) and its own `_exit_tree` (teardown), and `footprint_obstruction` (Build).
- **Optional `campaign_save.gd` reorganisation:** not done. Its static helpers are already grouped by save section, and reordering them would only churn a save-critical file.
- **Post-Job 7 re-check: green (9 Dec 2026).** The gate below passed on the Job 7 tree (`j7g1-*`, `j7g2-chieftain_combat`, `j7a1-*`), with Job 7's button and hotkey routes and warm and cold loads in every room. The captive's Interact enters through `player_interaction.gd`. [Results](reviews/JOB_7_CAVERN_PHASE_4_REVIEW.md#gate-suites)

**Gate.** Every case ran through `%TEMP%\cfo10w30\run-case.ps1` with `-QuitFrames 60000`, one Vulkan process at a time, and exited `0` with its pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines.

| Cases | Result |
|---|---|
| `c2base-downed_combat-1..3` (before Checkpoint 2) | 1 of 3 passed; runs 1 and 3 failed "A clean stab pins movement without a full stagger" |
| `c2-downed_combat-1..3`, `c2-chieftain_combat`, `c2-first_person_pov`, `c2-mounted_units` | All pass: downed combat 30 checks ×3, chieftain combat 73, mounted units 216 |
| `c3a-*` (after 3a) | player_gathering 43, chieftain_combat 73, first_person_pov, opening_cavern 128, cave_expedition 161, standing_gate, mounted_units 216 |
| `c3b-*` (after 3b) | solid_props 51, player_gathering 43, standing_gate, campaign_save 388, world_systems 277, opening_cavern 128 |
| `c3-*`, `c3large-campaign_ui` (after 3c, the full gate) | player_gathering 43, solid_props 51, standing_gate, chieftain_combat 73, downed_combat 30, first_person_pov, opening_cavern 128, cave_expedition 161, cave_threshold 194, shrine_encounter 45, cave_persistence 43, campaign_save 388, campaign_ui (default and `--large-ui`), mounted_units 216, world_systems 277 |

### Downed combat follow-up

**Done in `9bd0f19`.** The cause was test randomness, not a gameplay defect: spawn stats are random, and `TacticalCombat` rolls a random hit-stun (6% base, more for blunt and heavy blows) that staggers the target. The fixtures now use fixed stats and hold the stun roll off; `verify_tactical_combat` covers the stun chance with controlled rolls. The original plan follows. Job 1 recorded intermittent failures in the clean-stab movement pin and the Pelt Mantle stagger check. The clean `c1c28de` baseline failed 3 of 8 runs. [Job 1 verification notes](design/GATHERING_AND_6R.md#job-1-delivery-notes-6-dec)

1. Re-run [verify_downed_combat.gd](../scripts/tools/verify_downed_combat.gd) on the post-Job 7 checkpoint. Record the target's stats, equipment, applied damage, and resulting reaction on the two checks.
2. Use fixed combatant stats and controlled damage input for the reaction fixtures. Verify that the clean stab pins movement and that the same heavy blunt hit staggers an unarmoured target and stays below the stagger threshold with the Pelt Mantle. Check the existing downed-unit aid, recovery, and untreated death flows in the full suite.
3. Repeat the full downed combat and chieftain combat suites through the Forward+ runner and record the results. If the controlled checks reveal a gameplay defect, record the reproduction and keep any combat behavior change in a separate checkpoint.

## Verification

Use the runner and pass rules in [VERIFICATION.md](VERIFICATION.md). Compare each extraction against the gate sets for the areas it touches.
