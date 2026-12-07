# Refactor patterns

How to split a large owner script without changing behaviour, which helpers already exist, and the V1 refactor checklist. The completed November 2026 passes, their audit findings and original measurements are in the [archived refactor log](archive/pre-v1/REFACTOR_NOV_2026.md).

## Patterns

- **Stateless helpers.** Move a responsibility into a helper of static functions, loaded with `const Helper = preload("res://...")`. Helpers have no `class_name`, which keeps the preload graph acyclic.
- **Untyped owner argument.** A helper that needs live state takes the owner as an untyped first argument (`static func tick(owner, delta)`) instead of preloading the owner's script.
- **The owner keeps its surface.** State, signals, lifecycle, public methods, and every private method or field a verifier reads stay on the owner. Moved methods keep a thin forwarding wrapper with the same name and signature.
- **Typed reads.** Annotate types when reading untyped `Dictionary` or `Array` entries, owner members and `node.get("prop")`. Use `== true` or `!= null` for nullable flags.
- **Saves stay put.** Keep v5 keys, defaults, stable IDs and the spawn and restore order unchanged.
- **One owner per checkpoint.** Extract one owner at a time and commit each separately. Keep verification fixes and gameplay fixes in their own commits, with reproduction notes.
- **Measure before and after.** Run the same verifiers on the starting checkout and after each extraction, and record the commands and results.

## Extracted helpers

| Owner | Helpers | Responsibility |
| --- | --- | --- |
| [HumanUnit](../scripts/entities/human_unit.gd) | [UnitCombatAI](../scripts/entities/unit_combat_ai.gd), [UnitStats](../scripts/entities/unit_stats.gd), [UnitAIRoutines](../scripts/entities/unit_ai_routines.gd), [Visuals](../scripts/entities/human_unit_visuals.gd), [Serialization](../scripts/entities/human_unit_serialization.gd) | Combat decision ticks and attacks, stat math, civilian schedules and threat response, rigs, gear and wounds, and the v5 snapshot. The unit keeps navigation, HP, damage, death, physics ordering and the forwarding wrappers (`_process_*`, `_engage_*`, `_execute_attack_on`, `_fire_*`). |
| [GameState](../scripts/core/game_state.gd) | [DiplomacyConquestRules](../scripts/core/diplomacy_conquest_rules.gd), [CampaignSave](../scripts/core/campaign_save.gd), [CampaignStorage](../scripts/core/campaign_storage.gd) | Tribute, truces, opinion, conquest and victory; save validation; atomic file I/O. GameState keeps every method signature, state dictionary and signal. |
| [HUDController](../scripts/ui/hud_controller.gd) | [HUDPanels](../scripts/ui/hud_panels.gd), the drawers in [scripts/ui/drawers](../scripts/ui/drawers/) | Panel construction and live updates. The controller keeps widget references, overlay orchestration, shortcut routing and the wrappers the UI verifiers call. |
| [PlayerController](../scripts/entities/player_controller.gd) | [Build mode](../scripts/entities/player_build_mode.gd), [Camera rig](../scripts/entities/player_camera_rig.gd) | Blueprint preview, validation and placement; the orbit, first-person and Arena cameras. The controller routes input and movement. |
| [WildlifeEntity](../scripts/entities/wildlife_entity.gd) | [Husbandry](../scripts/entities/wildlife_husbandry.gd) | Taming, pens, maturity, training, harvest and mount seats. The entity applies motion and rider contact. |
| [ColonySimulation](../scripts/core/colony_simulation.gd) | [Abstract combat](../scripts/core/colony_abstract_combat.gd) | Military strength, scouts, raids and their outcomes. The simulation keeps the member ledger and save lifecycle. |
| [ColonyDrawer](../scripts/ui/drawers/colony_drawer.gd) | [Herds and outposts](../scripts/ui/drawers/colony_drawer_herds.gd), [Arena](../scripts/ui/drawers/colony_drawer_arena.gd) | Section builders, workforce readouts and Arena fighter selection. The drawer keeps tabs, widgets and focus. |

## V1 refactor before Wild Bands

V1 Job 7a runs after the captive, command tutorial, guide, and room saves in Job 7 are verified. It precedes Wild Bands core in Job 8. Record the post-Job 7 baseline, then address the [downed combat verifier follow-up](#downed-combat-follow-up) before making the behavior-preserving changes. Checkpoint verification fixes and the refactor separately. [V1 serial queue](V1_QUEUE.md#serial-queue)

- **Chieftain interaction and gathering**. Keep input routing in [PlayerController](../scripts/entities/player_controller.gd), resource eligibility in [GatheringRules](../scripts/core/gathering_rules.gd), and swing-harvest credit in [GameState](../scripts/core/game_state.gd). Extract focused interaction or contact handling where it makes the paths easier to follow. Check Interact and attack in both camera views, including hand pickups, fist and tool harvesting, and the cave prompts.
- **Scenery and resource footprints**. Clarify how [WorldGenerator](../scripts/systems/world_generator.gd) registers and clears footprints and how [SolidProps](../scripts/systems/solid_props.gd) serves the Chieftain, walkers, and Build. Reuse the existing footprint queries and verify their lifecycle around placement, felling, respawn, and campaign teardown and restore.
- **Verification**. Compare the before and after results for `verify_player_gathering`, `verify_solid_props`, `verify_standing_gate`, `verify_chieftain_combat`, `verify_downed_combat`, `verify_opening_cavern`, `verify_cave_expedition`, and `verify_campaign_save`. Exercise the Job 7 button and hotkey routes and warm and cold loads. Preserve v5 keys, defaults, and stable IDs. Record the commands and results with the refactor.

### Downed combat follow-up

Schedule this at the start of V1 Job 7a, after Job 7 and before the refactor and Wild Bands. Job 1 recorded intermittent failures in the clean-stab movement pin and the Pelt Mantle stagger check. The clean `c1c28de` baseline failed 3 of 8 runs. [Job 1 verification notes](design/GATHERING_AND_6R.md#job-1-delivery-notes-6-dec)

1. Re-run [verify_downed_combat.gd](../scripts/tools/verify_downed_combat.gd) on the post-Job 7 checkpoint. Record the target's stats, equipment, applied damage, and resulting reaction on the two checks.
2. Use fixed combatant stats and controlled damage input for the reaction fixtures. Verify that the clean stab pins movement and that the same heavy blunt hit staggers an unarmoured target and stays below the stagger threshold with the Pelt Mantle. Check the existing downed-unit aid, recovery, and untreated death flows in the full suite.
3. Repeat the full downed combat and chieftain combat suites through the Forward+ runner and record the results. If the controlled checks reveal a gameplay defect, record the reproduction and keep any combat behavior change in a separate checkpoint.

## Verification

Use the runner and pass rules in [VERIFICATION.md](VERIFICATION.md). Compare each extraction against the gate sets for the areas it touches.
