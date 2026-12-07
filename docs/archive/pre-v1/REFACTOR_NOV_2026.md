# Codebase refactor plan

**Completed.** The first pass landed on 20 November 2026 and the second on 22 November 2026. This file records both passes and their original verification. Phase 1 delivered spatial indexing and valley navigation, and Phase 3 advanced saves to `v4`. Use the agent guide for current ownership and the handoff for the next slice. [Agent guide](../../../AGENTS.md) · [Phase 1](ROADMAP.md#phase-1-simulation-performance--navigation-foundation) · [Phase 3](ROADMAP.md#phase-3-larger-760760-m-valley--full-screen-world-map) · [Current handoff](../../HANDOFF.md#resume-development)

## Goal

Give campaign rules, session lifecycle, and UI panels clear owners so each can change independently. Preserve the player-facing flows, the Godot 4.3 Forward+ rendering path, the single campaign save slot, and the current balance. The [larger valley and world map](FUTURE.md) and the [asset rollout](../../../tools/assets/OVERHAUL.md) have their own plans.

## What drove the order

| Finding | Refactor implication |
| --- | --- |
| The HUD advanced the Awakening Guide and paid its reward during refresh. Drawer callbacks wrote patron and tenet choices into faction data. | Put campaign rules behind shared actions before extracting UI panels. A hidden, rebuilt, or replaced panel should have no effect on whether a rule runs. |
| The title mounted the world directly. `GameState` combined scene references, file access, campaign state, and the load sequence. | Define one start/load/end sequence. `game_started` can fire before the world is ready. |
| `HumanUnit` combined stats, gear, animation, damage, faction transitions, and combat AI. | Extract calculations and threat decisions first. Reuse `UnitAIRoutines` and `BlessingEffects`, and let the unit retain lifecycle and presentation. |
| Simulation loops scanned scene containers, and the ground, placement, and radar used extents defined in different files. | Measure scan cost before indexing. Keep each existing extent and document its purpose in the shared layout. |

[HUD controller](../../../scripts/ui/hud_controller.gd) · [Drawer builders](../../../scripts/ui/hud_drawers.gd) · [GameState](../../../scripts/core/game_state.gd) · [World manager](../../../scripts/systems/world_generator.gd) · [HumanUnit](../../../scripts/entities/human_unit.gd)

## Implementation sequence

### 0. Establish a repeatable baseline (Completed)

- Bring the smallest useful parts of the 20 November UI probes into a repo-owned `SceneTree` verifier. Exercise controls through the title scene, HUD buttons, and viewport input. Keep generated fixtures, saves, and captures in an isolated scratch directory.
- Cover Start → Awakening → recruit three wanderers with `E` → place the Campfire through `B` and the HUD button. Check the Peace Buffer, blocked input while a drawer is open, `Esc` precedence, and guide completion or skip. Include repeated title → campaign → title cycles and conquest modal ownership.
- The first pass added a focused persistence probe for a `v3` round trip, representative `v1` and `v2` saves, a malformed or unsupported save, and an in-session reload. It asserted live state and signal order and reused asset verifiers for mesh, collider, and rig contracts.

**Exit check.** The two probes report explicit success, and a clean Forward+ run captures the title, opening HUD, Build, and a modal at 1600×900 and 720p. Include a wide layout and both ends of the UI scale range when setting the visual baseline.

### 1. Move campaign rules out of the HUD (Completed)

- Start with Awakening. Move the progression checks and reward to campaign-owned code using the existing flags and update paths. Let the guide render progress and request Skip. Move objectives to a gameplay query only where they reuse the same facts.
- Route patron selection, tenet changes, and role assignment through gameplay actions with existing validation and notifications. Reuse the action from every entry point that performs it, including Colony and the unit inspector. Extract one action family at a time.
- Give pause transitions a campaign-owned entry point. Keep modal visibility, focus, and input capture with the HUD. Verify that manual pause, a pending conquest, and campaign results cannot accidentally resume the simulation.

**Exit check.** Guide completion awards +10 Food, +10 Wood, and +5 Flint once. Skip leaves the Peace Buffer active. Saving and loading resumes the same guide step. Shared role and faith actions have the same effects from their existing entry points.

### 2. Split the HUD by feature (Completed)

- Extract Build and Colony first, followed by Faith, Diplomacy, and the inspector. Move the remaining HUD feature views and campaign dialogs where independent scene composition helps. Keep `hud_controller.gd` as the coordinator for navigation, signals, and which view owns input. Reuse `FallowTheme` and `MenuOverlay`.
- Give each extracted view its own selection, refresh, and focus state. Refresh live values in place when practical. When rows do need rebuilding, restore selection by building ID, unit ID, or faction ID instead of the visible button label.
- Keep world input in `PlayerController` and centralize each shared menu or tactical action at its current boundary. Preserve `Tab` and `M`, `P`, `F9/F10`, `B/C/R/V`, and squad shortcuts. Keep layout and control-copy changes out of this pass so screenshot comparisons can reveal regressions.

**Exit check.** Hotkeys and buttons agree, a click on UI never places a blueprint or attacks, long names and scrolling preserve selection, and the HUD remains readable at the verified window sizes and scale range.

### 3. Make campaign lifecycle and save ownership explicit (Completed)

- Keep the existing `GameState` entry points while extracting file access and atomic writing from live campaign application. Use `CampaignSave` as the shared validation and normalization boundary for title preview, Continue, and gameplay load. Maintain temporary sibling writes and the existing filename.
- Document and enforce the sequence from scene creation through registration, population or restore, leader attachment, and HUD activation. Centralize teardown and make repeated return-to-title safe. Treat legacy saves missing wildlife differently on cold load and in-session reload as the current code does.
- Reproduce the intermittent title shutdown warning recorded below. Check both the normal Quit button and process exit, including title ambience disposal, when verifying session teardown.
- Keep restore pairs close to the owning entity. Preserve unit IDs where valid, repair missing or duplicate IDs as today, and retain serialized cooldowns, faction state, warhorn, squad orders, pending conquest, and damage stages. Keep `ui_preferences.cfg` separate.

**Exit check.** Invalid loads leave the active campaign intact. `campaign_loaded` follows live restoration and combat-command restore. Pending conquest opens after that signal. Cold load, quick load, and repeated launches clear previous HUD, controller, entity, and build-preview references. The first pass wrote `v3` saves. The current validator supports versions 1–4. [Campaign save schema](../../../scripts/core/campaign_save.gd)

### 4. Extract unit rules and then measure simulation cost (Completed)

- Extract stat derivation and selected damage calculations into directly callable helpers. Keep `HumanUnit` responsible for HP changes, wounding, death, conversion, and presentation. Preserve serialized IDs, equip behavior, current attack timing, and projectile faction attribution when the shooter disappears.
- Take one responsibility at a time out of the unit tick. Reuse `UnitAIRoutines` for schedules and target queries and `BlessingEffects` for shared blessings. Keep animation and skin handoff intact while changing decisions.
- Profile a fixed-seed opening, a developed settlement, and a raid before adding caches or a spatial index. If scans dominate, change one query family and test updates on spawn, death, conversion, destruction, and load. Consolidate world extent values into a shared layout description while preserving the current ground, placement, and radar extents.
- Split large content or mesh helpers by domain only where it makes the verified gameplay boundary easier to maintain. Keep stable enum values, serialized keys, and GLB node/material contracts. Leave balance and visual promotion decisions with the [asset and combat design plan](../../../tools/assets/OVERHAUL.md).

**Exit check.** Fixed-input combat outcomes agree with the baseline, including civilian self-defense, a Brute hitting a building, and a projectile whose shooter was removed. Crag-Born and valley checks pass with Forward+. Performance claims include before and after measurements from the same scenarios.

## First implementation batch

The first batch established the Forward+ campaign and save probes, then moved **Awakening Guide progression and reward** into campaign processing. The probes also provide the entry points for checking the later extractions.

## Delivered changes

| Area | Implementation |
| --- | --- |
| Campaign rules | `AwakeningGuide` advances from the campaign tick. `GameState` owns role and faith actions and manual and conquest pause. |
| UI | Build, Colony, Faith, Diplomacy, and Tribal Command have their own drawer views. The unit inspector and campaign overlays own their own controls. Drawer refreshes retain focus by stable identity. |
| Sessions and persistence | `CampaignSession` owns the mounted scene. `CampaignStorage` handles file access and staging writes. Entity restore methods sit beside serialization. |
| Simulation | `UnitStats` owns stat math, `UnitAIRoutines` owns civilian threat response, and `WorldLayout` describes the existing world extents. |

An independent review found a stale Colony roster after maturation, an unvalidated save reference, and a suspended coroutine in the Quit probe. The roster refreshes when a unit's role, class, or eligibility changes. The first pass added a saved leader ID and validation to `v3`. Unmarked saves retained support for legitimate leaderless states. The Quit probe ends its coroutine before shutdown.

## Second extraction pass (22 November 2026)

A follow-up modularization pass split the three largest remaining runtime scripts into preloaded static-function helper modules without `class_name`, adhering to Godot 4.3 strict typing (`Variant` annotations, no `bool(null)`):

| Module | Owner | Extracted Responsibilities & Compatibility |
| --- | --- | --- |
| [UnitCombatAI](../../../scripts/entities/unit_combat_ai.gd) | [HumanUnit](../../../scripts/entities/human_unit.gd) | Wild wanderer, feral caveman, rebel, player-warrior, and AI-warrior decision ticks, rival leader blessing casts, reach checks, target/building engagement, attack execution, arrow/javelin firing, and unarmed self-defense. `HumanUnit` retains navigation, HP/damage/death, serialization, visual presentation, and thin forwarding wrappers (`_process_*`, `_engage_*`, `_execute_attack_on`, `_fire_*`). |
| [DiplomacyConquestRules](../../../scripts/core/diplomacy_conquest_rules.gd) | [GameState](../../../scripts/core/game_state.gd) | Tribute delivery, truce setup, nearby rival leader search, diplomatic state/opinion mutations, opinion breakdown, hostility checks, rebel faction founding, rival leader succession, conquest eligibility/resolution, third-party elimination, and victory/defeat evaluation. `GameState` retains all public/internal method signatures, state dictionaries, and signal emissions (`diplomacy_changed`, `raid_alert`, `conquest_triggered`, `victory_achieved`, `defeat_triggered`). |
| [HUDPanels](../../../scripts/ui/hud_panels.gd) | [HUDController](../../../scripts/ui/hud_controller.gd) | Top bar, Awakening Guide panel, build-mode banner, Valley Radar panel, event log panel, squad bar, drawer container panel, and raid alert panel construction plus live top-bar, clock, objective, tutorial-highlight, and squad-bar updates. `HUDController` keeps all member widget references, drawer/overlay orchestration, shortcut routing, and thin forwarding wrappers expected by UI and tutorial verifiers. |

## Pre-O11 extraction pass

O11 Steps 3–12 build on the following static helpers. The owner scripts keep their state, signals, and existing method signatures, including private methods and fields used by verifiers. The new modules are acyclic preloads without `class_name`. They receive an owner instance where they need live state.

| Owner | Helpers | Responsibility |
| --- | --- | --- |
| [HumanUnit](../../../scripts/entities/human_unit.gd) | [Visuals](../../../scripts/entities/human_unit_visuals.gd), [Serialization](../../../scripts/entities/human_unit_serialization.gd) | Build and update rigs, gear, shadows, wounds, indicators and corpse presentation. Pack and restore the same v5 snapshot fields. The unit retains damage, death and physics ordering. |
| [PlayerController](../../../scripts/entities/player_controller.gd) | [Build mode](../../../scripts/entities/player_build_mode.gd), [Camera rig](../../../scripts/entities/player_camera_rig.gd) | Preview, rotate, validate and place blueprints. Set up and update the orbit, first-person and Arena cameras. The controller still routes input and movement. |
| [WildlifeEntity](../../../scripts/entities/wildlife_entity.gd) | [Husbandry](../../../scripts/entities/wildlife_husbandry.gd) | Handle taming, pen assignment and approach, maturity, feed training, harvest, and mount eligibility and seat setup. The wildlife entity applies motion and rider contact. The pen still owns herd-level feeding, breeding and surplus selection. |
| [ColonySimulation](../../../scripts/core/colony_simulation.gd) | [Abstract combat](../../../scripts/core/colony_abstract_combat.gd) | Measure military strength, dispatch scouts and raids, and resolve casualties, XP and loot. The simulation retains the member ledger, detail transitions and save lifecycle. |
| [ColonyDrawer](../../../scripts/ui/drawers/colony_drawer.gd) | [Fields, herds and outposts](../../../scripts/ui/drawers/colony_drawer_herds.gd), [Arena](../../../scripts/ui/drawers/colony_drawer_arena.gd) | Build and refresh the sections, workforce job readouts and Arena fighter selection. The drawer retains tab selection, widget references and focus handling. |

Use the isolated Forward+ runner with the paths and result checks in the [handoff](HANDOFF_O11_O18.md#verification-on-the-current-checkout). Run `verify_campaign_ui.gd` at 90% and with `--large-ui` at 110%, and use `--crop-jobs` for the workforce and fields UI path in `verify_farming_taming.gd`. The starting distant-colony case recorded `gain_diff=0.084`, `power_diff=0.000`, and `pop_diff=0`. The starting equipment case at 1600×900 originally failed the stale hardcoded `734.0` Inspector bottom-bound assertion (`738.0` vs `734.0`); `verify_equipment_system.gd` now checks live `hud._squad_bar` bounds, closing the verification gate at 221/221 checks (25/25 runs). [Regression case inventory](ROADMAP.md#verification-gate-commands-windows-powershell)

## Implementation verification

Use the roadmap PowerShell launcher from the project root for current campaign save and UI checks. The launcher gives each case a separate scratch data directory. [Verification commands](ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
Invoke-FallowCheck verify_campaign_save.gd -QuitAfter 900
Invoke-FallowCheck verify_campaign_ui.gd -Resolution 1600x900 -QuitAfter 900 -Capture -GameArgs @('--large-ui')
```

Require `CAMPAIGN SAVE VERIFICATION PASSED` and `CAMPAIGN UI VERIFICATION PASSED`, a zero exit code, and no script errors. For responsive checks, repeat at `1280x720` without `--large-ui` and `1920x810` with it. The save probe also exercises the guide reward with the HUD hidden and verifies civilian self-defense, Brute damage to buildings, and projectile attribution after the shooter is gone.

### Original results

- The final save probe passed its v1, v2, and v3 fixtures, corrupt and unsupported saves, signal order, legacy wildlife behavior, and fixed-input combat checks. Removing the recorded leader from a newly written save leaves the live campaign intact.
- The final UI probe passed at 1280×720, 1600×900, and 1920×810. Each run exercised title navigation, recruitment, blueprint controls, Colony maturation and Faith focus, save/load, conquest pause, repeated return to title, and Quit. The quit-time resource warning was absent. Three separate title startup runs with `--quit-after 120` also exited cleanly.
- The Crag-Born, Valley Assets, and strict gameplay-rig verifiers passed in Forward+. The final showcase produced seven PNGs. A scratch copy with a fresh asset cache imported cleanly.

### Simulation measurement

The Forward+ probe used seed `17394` at 1280×720 on the Intel UHD 620. After 15 warm-up physics frames, it sampled 30 physics frames per scenario. The target-search column measures a separate batch of 100 existing `find_enemy_near_point()` calls, with 11 batches per scenario and the median reported.

| Scenario | Unit nodes | Building nodes | Physics median | 100 target searches |
| --- | ---: | ---: | ---: | ---: |
| Opening | 43 | 37 | 36.329 ms | 18.346 ms |
| Developed settlement | 91 | 50 | 61.889 ms | 19.584 ms |
| Raid | 107 | 51 | 69.126 ms | 23.013 ms |

This historical search microbenchmark preceded the spatial index and valley navigation delivered in [Phase 1](ROADMAP.md#phase-1-simulation-performance--navigation-foundation). The measured batches cover isolated queries. Current elapsed-frame and stress results are tracked separately in [Performance review](../../PERFORMANCE.md).

## Baseline checks from the planning audit

- Checked local links and headings across all nine project Markdown files. All 56 lineage multipliers and armor values in the asset plan match `GameData.LINEAGE_DATA`.
- Ran the [agent guide's Forward+ checks](../../../AGENTS.md#verification-on-windows) at 1280×720 with isolated application data. The strict GLB verifier reported `ASSET VERIFICATION PASSED (gameplay rig contract)` and wrote three review images. The asset showcase wrote seven images, including the current Awakening screen and in-game HUD.
- The original direct source launch reported `ObjectDB instances leaked at exit` once under `--quit-after 120`. That result became a lifecycle regression check. See the final startup and Quit results above.
