# Christ Fallow — Master Roadmap & Stabilization Plan

> Unified engineering, UI/UX, gameplay, and 3D asset roadmap following the [20 November 2026 refactor](REFACTOR.md) and [22 November 2026 second pass](REFACTOR.md#second-extraction-pass-22-november-2026). The [agent guide](../AGENTS.md) maps the code, the [engineering handoff](HANDOFF.md) records the baseline, and the [performance review](PERFORMANCE.md) & [performance handover](PERFORMANCE_HANDOVER.md) track rendered and fixed-step stress scenarios.

## Current progress snapshot (22 November 2026)

### Shipped & verified
- **Core Stone Age campaign loop**. Title and Awakening, six playable lineages, a 210 s Peace Buffer, the five-step Awakening Guide, Tribal Levels 1–12 and 12 perks (`K`), gathering, hunting, crafting, three gear tiers, religion, work schedules, training, Tribal Warhorn, diplomacy, conquest, and succession. The campaign writes `v4` JSON saves and accepts versions 1–4.
- **Refactored runtime boundaries**: `CampaignSession` lifecycle ownership, `GameState` campaign rules, `DiplomacyConquestRules`, `CampaignSave`/`CampaignStorage`, `AwakeningGuide`, `PerkSystem`, `UnitStats`, `UnitAIRoutines`, `UnitCombatAI`, `BlessingEffects`, `WorldLayout`, `HUDPanels`, `FeatureDrawer` views, `UnitInspector`, `CampaignOverlays`, and `Preferences`.
- **Phase 0 stabilization (`Slices 0A`–`0E`, Completed 20 Nov 2026)**: Fixed conquest/wounded/pause lifecycle leaks (`0A`), wildlife defense/economy/Warhorn/tech-tier/bounds/combat parity (`0B`), save/load state isolation, cooldown/buff/timer persistence, live `KRAG_UL` HP scaling, and synchronous leader succession (`0C`), HUD focus/layout/diplomacy/radar/control polish (`0D`), and `DUAL_SHEATH`/GLB blueprint hologram/PSX material/trial rig alignment (`0E`). 
- **Phase 1 simulation performance & navigation (Completed 20 Nov 2026)**: `SpatialIndex` (XZ hash grid plus per-faction caches) replaced per-frame container scans, `ValleyNavigation` (`AStarGrid2D`) routes units around constructed buildings and across river fords, and `WorldLayout` now owns the river, ford, camera and scan constants. See [Phase 1](#phase-1-simulation-performance--navigation-foundation) for the benchmark table.
- **Phase 2A playable opening tutorial (Completed 20 Nov 2026)**: Single-source `AwakeningGuide.get_objective_target()`, 3D `TutorialBeacon` with proximity prompts (`[E] Recruit`, `[E] Harvest`, `[E] Help Build`), HUD step checklists and `Build`/`Colony` highlights, `BuildDrawer` recommendations, Valley Radar pulsing rings, and Sleeping Hut construction completion for Step 4.
- **Phase 2B skinned rig action clips & Crag-Born promotion (Completed 20 Nov 2026)**: Added `Attack`, `Work`, `Hit`, `Death`, and `Wounded` skeletal clips across `tribesman_base.glb` and `crag_born_{broad,braided,child}.glb`, replaced procedural fallback swaps with zero-swap shader hit-flash/death handling, and promoted Crag-Born Foragers and adult Spearmen to default-enabled (`--procedural-roster` opts out).
- **Phase 5: Taming, Crop Farming, Husbandry & Mounts** — completed 21 Nov 2026. See [Phase 5](#phase-5-taming-crop-farming-husbandry--mounts).
- **Phase 6 & Refactor Pass 2 (Completed 22 Nov 2026)**: Added [PerkSystem](../scripts/core/perk_system.gd), [PerksDrawer](../scripts/ui/drawers/perks_drawer.gd) (`K`), Lv.1–12 progression, building unlock gating, Nomad Villager hiring, Rank VI–VIII Barracks training, rival perk scaling, tutorial directional ground pointer & drawer action highlights, plus Pass 2 extractions (`UnitCombatAI`, `DiplomacyConquestRules`, `HUDPanels`).
- **Automated baselines passing**:
  - `scripts/tools/verify_perks_leveling.gd` (`1600×900`): `PERKS AND LEVELING VERIFICATION PASSED` (exit `0`, `0` script errors/warnings).
  - `scripts/tools/verify_opening_tutorial.gd` (`1600×900`): `OPENING TUTORIAL VERIFICATION PASSED` (exit `0`, `0` script errors/warnings).
  - `scripts/tools/verify_campaign_save.gd`: `CAMPAIGN SAVE VERIFICATION PASSED` (exit `0`, `0` script errors/warnings).
  - `scripts/tools/verify_campaign_ui.gd` (`1280×720`, `1600×900 --large-ui`, `1920×810 --large-ui`): `CAMPAIGN UI VERIFICATION PASSED` + `PASS action Quit` (exit `0`, `0` script errors/warnings).
  - `scripts/tools/verify_phase1_nav.gd`: `PHASE 1 NAV & SPATIAL VERIFICATION PASSED` (exit `0`; index vs container parity across spawn, cell moves, faction conversion, death, construction, rubble and save/load; palisade detour and rubble reopening; ford crossing).
  - `scripts/tools/benchmark_simulation.gd` (seed `17394`) completes with `SIMULATION BENCHMARK COMPLETE`; see the Phase 1 table.
  - `scripts/tools/verify_glb_assets.gd --require-gameplay-rig`, `verify_crag_born.gd` (default promoted mode, `--check-default-roster`, and `--procedural-roster` opt-out), `verify_valley_assets.gd`, and `scenes/asset_showcase.tscn` (7 PNGs) passed in Forward+.

### Partially delivered (3D assets)
- **Buildings**. Fourteen buildings use imported four-stage models. The Blood-Pit Arena uses procedural stages. Blueprints and placement ghosts use tinted intact stages. Standing-Stone Gate has separate pier collision and verified traversal. [Asset catalog](../tools/assets/CATALOG.md#live-assets-by-type)
- **Characters & gear**. All seven lineages have six skinned bodies. Fourteen shared kits cover warriors, adult workforce, leaders, and nomads. Farmers reuse the Forager kit. `--procedural-roster` switches the roster to procedural models. `--skinned-tribesman-trial` enables the base skinned rig for the player leader. [Asset catalog](../tools/assets/CATALOG.md#skinned-lineage-bodies-and-gear)
- **Environment & wildlife**. Four scenery props and all eight wildlife species use imported models. Mammoth and Cave Bear have skeletal attacks for their existing area damage. [Asset catalog](../tools/assets/CATALOG.md#valley-scenery-and-wildlife)
- **Asset rollout complete**. All seven six-body lineages, fourteen shared kits, Flintmask Scout, fifteen building models, and eight wildlife models are verified in Forward+. Six wildcard prototypes have individual GLBs and two Forward+ review sheets. [Production batches](../tools/assets/OVERHAUL.md#production-batches) · [Wildcard review](../tools/assets/examples/WILDCARD.md)

### Key architectural & hygiene bottlenecks
- **Navigation**. The active layout defines river crossings and common scan distances. `HumanUnit` steering uses cached paths beyond 6 m from the target. [Valley navigation](../scripts/core/valley_navigation.gd)
- **Repo hygiene**. Keep editor caches, launch artifacts, and test outputs local. Run the project through `project.godot`.

---

## Phase 0: Mechanics, UI & Asset Stabilization (Bug-Fix Plan)

> **Status: Completed (20 Nov 2026)** — Slices `0A`–`0E` are implemented and verified. ([Phase 1](#phase-1-simulation-performance--navigation-foundation) and [Slices 2A–2B](#phase-2-playable-opening-tutorial--asset-rig-promotion) are also complete.)

### Slice 0A — Campaign Lifecycle, Conquest, Wounded Softlocks & Pause Guards

> **Completed (20 Nov 2026)**

1. **RAZE conquest spares living enemy leader (`High`)** — [game_state.gd](../scripts/core/game_state.gd#L699-L713) (`resolve_conquest`).
   - *Root cause*: `if not u.is_leader: u.queue_free()` spares the enemy leader after `RAZE`, leaving an undefeated-acting leader on a defeated faction.
   - *Fix*: Free all `survivor_units` when `RAZE` is chosen.
2. **Conquest softlock when non-allied AI, Cavemen, or Wildlife eliminate a rival (`High`)** — [game_state.gd](../scripts/core/game_state.gd#L652-L665) (`trigger_conquest_if_eligible`), [game_state.gd](../scripts/core/game_state.gd#L741-L755) (`check_victory_conditions`).
   - *Root cause*: Non-player / non-allied attackers return early from `trigger_conquest_if_eligible()`, leaving a wiped rival with `is_defeated == false` so `check_victory_conditions()` never completes.
   - *Fix*: Mark eliminated rivals defeated when their Campfire/Totem and Leader (or all living units/buildings) are destroyed by third parties, and re-run `check_victory_conditions()`.
3. **Wounded `being_rescued` permanent limbo & defeat softlock (`High`)** — [player_controller.gd](../scripts/entities/player_controller.gd#L492-L494), [unit_ai_routines.gd](../scripts/entities/unit_ai_routines.gd#L112), [human_unit.gd](../scripts/entities/human_unit.gd#L801-L806), [game_state.gd](../scripts/core/game_state.gd#L729-L738).
   - *Root cause*: Field aid without a Shaman Shack sets `being_rescued = true` permanently, Shamans claim `being_rescued = true` before arriving and never clear it if interrupted, and `found_rebel_faction(self)` does not re-check defeat while `wounded_player_units > 0` blocks defeat.
   - *Fix*: Only mark `being_rescued` via an active rescuer/lease (never permanently without a shack), clear stale claims when the Shaman stops rescuing, and call `GameState.check_victory_conditions()` after defection.
4. **Post-game-over & paused simulation leaks (`High`)** — [human_unit.gd](../scripts/entities/human_unit.gd#L740), [building_entity.gd](../scripts/entities/building_entity.gd#L460-L470), [wildlife_entity.gd](../scripts/entities/wildlife_entity.gd#L263), [player_controller.gd](../scripts/entities/player_controller.gd#L210-L231).
   - *Root cause*: Entities omit `GameState.campaign_finished` checks, `BuildingEntity` ticks `_sink_timer` before the pause check, and `PlayerController` ticks `_blessing_cd`/`_dash_cd`/`_javelin_cd`/`_attack_cd`/`_harvest_cd` while paused or finished.
   - *Fix*: Guard all entity `_physics_process` logic (including rubble sinking) and `PlayerController` cooldown ticks with `not GameState.game_active or GameState.is_paused or GameState.campaign_finished`.
5. **`promote_to_player_leader()` missing ring, armor & state cleanup (`Medium`)** — [human_unit.gd](../scripts/entities/human_unit.gd#L682-L693).
   - *Root cause*: Promoted successor lacks `_selection_ring` (only built in `_create_hp_bar` at spawn), keeps unarmored civilian `has_armor`, and does not clear `is_raiding`.
   - *Fix*: Ensure `_selection_ring` is created, grant leader gear/armor, and clear `is_raiding` / `_retreating_to_heal`.
6. **Stale `camp_position` if original Campfire is destroyed (`Medium`)** — [player_controller.gd](../scripts/entities/player_controller.gd#L338-L342), [building_entity.gd](../scripts/entities/building_entity.gd#L382-L385).
   - *Root cause*: `factions[0]["camp_position"]` is only written while `not is_founded`, never refreshed when a replacement Campfire is built after the first is destroyed.
   - *Fix*: Update `camp_position` when a new `CAMPFIRE` completes if no prior living Campfire exists.

**Verification criteria (0A)**: Extend `verify_campaign_save.gd` / a `SceneTree` probe to verify: (a) `RAZE` frees the enemy leader; (b) third-party rival wipe marks `is_defeated` and allows victory; (c) field-aided wounded units still defect and trigger defeat if no healthy units remain; (d) entity AI, rubble sinking, and `PlayerController` cooldowns freeze when paused or `campaign_finished`.

### Slice 0B — Combat, AI Schedules, Economy & World Bounds

> **Completed (20 Nov 2026)**

1. **Warriors & Watchtowers ignore hostile Wildlife (`High`)** — [human_unit.gd](../scripts/entities/human_unit.gd#L903-L910), [unit_ai_routines.gd](../scripts/entities/unit_ai_routines.gd#L338-L371), [building_entity.gd](../scripts/entities/building_entity.gd#L570-L587).
   - *Fix*: Fall back to `find_nearest_hostile_wildlife` in warrior target acquisition and scan hostile wildlife in Watchtower `_find_nearest_hostile()`.
2. **Stoneknappers lock onto Stone or Flint forever (`High`)** — [unit_ai_routines.gd](../scripts/entities/unit_ai_routines.gd#L164-L201).
   - *Fix*: Alternate `FLINT` vs `STONE` target selection by unit parity or lowest faction resource stockpile, or clear `_target_node` after drop-off.
3. **Warhorn arms children & gives militia Archers melee range (`High`)** — [human_unit.gd](../scripts/entities/human_unit.gd), [unit_stats.gd](../scripts/entities/unit_stats.gd#L62-L75).
   - *Fix*: Guard `_get_class_key()`, `_refresh_gear_visual()`, and `_process_tribal_ai()` with `not is_child`, and keep Warhorn militia stats aligned with their visual/weapon class (or enforce `SPEARMAN` militia).
4. **Tech Tier upgrade grants free gear tiers to living units (`High`)** — [faction_controller.gd](../scripts/systems/faction_controller.gd#L131-L133), [human_unit.gd](../scripts/entities/human_unit.gd#L715).
   - *Fix*: Advance `fdata["tech_tier"]` for future crafts and let `try_equip_from_stockpile()` upgrade existing units when weapons/armor are actually crafted (optionally keeping Leader auto-scaled).
5. **AI & Wildlife walk off `380×380 m` world edge (`High`)** — [human_unit.gd](../scripts/entities/human_unit.gd#L839), [wildlife_entity.gd](../scripts/entities/wildlife_entity.gd#L321), [world_generator.gd](../scripts/systems/world_generator.gd).
   - *Fix*: Clamp `HumanUnit` and `WildlifeEntity` XZ positions inside `Layout` bounds or add perimeter rim colliders.
6. **Civilians attack post-truce targets; `ANCESTRAL_STONE` discount leaks (`Medium`)** — [unit_ai_routines.gd](../scripts/entities/unit_ai_routines.gd#L394), [game_state.gd](../scripts/core/game_state.gd#L552-L571).
   - *Fix*: Re-check `GameState.is_hostile()` on `_self_defense_target` before punching; scope `ANCESTRAL_STONE` `-20%` wood/stone discount to building placement only.
7. **Projectile vertical `look_at` error & low-FPS tunneling (`Medium`)** — [projectile_3d.gd](../scripts/entities/projectile_3d.gd).
   - *Fix*: Guard `look_at` against near-vertical velocity vectors and perform swept segment checks from `prev_pos` to `next_pos`.
8. **Combat/economy formula & propagation mismatches (`Medium`–`Low`)**:
   - Leader javelin scales off melee `attack_damage` instead of `ranged_attack_damage` ([player_controller.gd](../scripts/entities/player_controller.gd#L449)) — decide explicitly per [OVERHAUL.md](../tools/assets/OVERHAUL.md#proposed-damage-review).
   - `FORAGER_LODGE` omits Hunter animal yields ([wildlife_entity.gd](../scripts/entities/wildlife_entity.gd#L162-L169)); `_try_hunter_work` hardcodes `18.0` arrow damage ([unit_ai_routines.gd](../scripts/entities/unit_ai_routines.gd#L154)).
   - `VALK_TOR` omits spear knockback bonus ([human_unit.gd](../scripts/entities/human_unit.gd#L497)) and `aoe_damage` takes first 5 in tree order instead of nearest 5 ([blessing_effects.gd](../scripts/systems/blessing_effects.gd#L49-L66)).
   - `toggle_fire_at_will()` misses newly assigned warriors and `CHARGE`/`GUARD_BASE` ([combat_command_system.gd](../scripts/systems/combat_command_system.gd#L64-L70)); `preach_religion()` does not recalculate converted rival unit stats (`line 135`).
   - `Campfire` aura heals 24/7 and stacks across multiple campfires ([building_entity.gd](../scripts/entities/building_entity.gd#L484-L505)).
   - Crafting hardcodes `3.2 s` ignoring `CRAFT_RECIPES[k]["craft_time"]` and builders/shamans/trainees always pick building index `[0]` instead of nearest ([unit_ai_routines.gd](../scripts/entities/unit_ai_routines.gd)); warriors skip Dusk/Night eat & sleep routines ([human_unit.gd](../scripts/entities/human_unit.gd#L905-L922)); Cavemen march exclusively on player camp ([human_unit.gd](../scripts/entities/human_unit.gd#L865-L872)).

**Verification criteria (0B)**: Extend fixed-input combat/economy checks in `verify_campaign_save.gd` (or a dedicated simulation probe) for Watchtower/warrior wildlife defense, Stoneknapper Flint+Stone balance, Warhorn child exclusion, tech-tier stockpile consumption, and XZ boundary clamping.

### Slice 0C — Save/Load Fidelity & State Isolation

> **Completed (20 Nov 2026)**

1. **Unserialized / un-reset cooldowns, buffs, carry & AI timers (`Medium`)** — [player_controller.gd](../scripts/entities/player_controller.gd), [human_unit.gd](../scripts/entities/human_unit.gd#L1261-L1298), [faction_controller.gd](../scripts/systems/faction_controller.gd#L4-L16).
   - *Fix*: Reset `PlayerController` cooldowns on `setup()`/`attach_leader()`, serialize remaining unit/faction/player cooldowns and daily flags (`_dusk_eaten_today`, `_night_morale_today`, `_buff_*`, `_carry_*`), and validate in [campaign_save.gd](../scripts/core/campaign_save.gd).
2. **Legacy `v1`/`v2` in-session reload wildlife leak (`Medium`)** — [world_generator.gd](../scripts/systems/world_generator.gd#L471-L473).
   - *Root cause*: `wildlife_container` is not cleared on in-session load when `save` lacks `"wildlife"`.
   - *Fix*: Clear and respawn baseline wildlife (or require explicit snapshot handling) consistently without leaking previous-session animals.
3. **Building `hp` clamp & live `KRAG_UL` max HP update (`Medium`)** — [building_entity.gd](../scripts/entities/building_entity.gd#L604-L608), [game_state.gd](../scripts/core/game_state.gd#L514-L521).
   - *Fix*: Update existing building `max_hp` (and scale `hp`) on `select_player_patron()`, and clamp restored `hp <= max_hp`.
4. **1-frame leaderless save window during succession (`Medium`)** — [human_unit.gd](../scripts/entities/human_unit.gd#L551-L554).
   - *Fix*: Guard or finalize succession synchronously / handle `player_leader_id`-less mid-succession recovery cleanly on load.
5. **Expand `verify_campaign_save.gd` coverage (`Medium`)**: Assert rubble exclusion (`damage_stage == 3`), multi-faction + faction-6 `pending_conquests`, `captured_cavemen`, `craft_queue`, `blessing_cooldown`, wounded/healing/revolting units, mismatched `player_leader_id`, and `PatronGod`/`Tenet` + `AwakeningGuide` steps `1/2/4/skip`.

**Verification criteria (0C)**: `verify_campaign_save.gd` passes with all new assertions and `0` script errors across `v1`/`v2`/`v3` fixtures and in-session reloads.

### Slice 0D — UI Focus, Layout, Controls & Visual Accuracy

> **Completed (20 Nov 2026)**

1. **Persistent HUD & Inspector controls steal `Space` (Dodge) & `Arrows` (`High`)** — [hud_controller.gd](../scripts/ui/hud_controller.gd), [unit_inspector.gd](../scripts/ui/unit_inspector.gd#L79-L115).
   - *Fix*: Call `release_focus()` on HUD/inspector click handlers while preserving `FOCUS_ALL` for keyboard navigation.
2. **`DiplomacyDrawer` opinion breakdown mismatch, stale `_selected_faction` & double refresh (`High`/`Medium`)** — [diplomacy_drawer.gd](../scripts/ui/drawers/diplomacy_drawer.gd), [game_state.gd](../scripts/core/game_state.gd#L342-L384).
   - *Fix*: Share an opinion-breakdown helper from `GameState` (including `PEACEFUL_OFFERING` `+15` and state clamps), reset/validate `_selected_faction` across reloads, remove redundant `refresh()` calls, and add inline ally-raid target feedback.
3. **`_drawer_panel` overlaps `_minimap_panel` & `_squad_bar` at `ui_scale = 1.1` (`High`)** — [hud_controller.gd](../scripts/ui/hud_controller.gd).
   - *Fix*: Compute `_drawer_panel` horizontal and bottom offsets dynamically in `_align_upper_hud()` clear of `_minimap_panel` and `_squad_bar`.
4. **`HUDController._input` intercepts `Esc` before open `OptionButton` popups (`Medium`)** — [hud_controller.gd](../scripts/ui/hud_controller.gd#L124-L144).
   - *Fix*: Check for active popup menus (or move non-overlay `Esc` handling to `_unhandled_key_input()`).
5. **`BuildDrawer` unbuffed costs/HP & procedural-only preview (`Medium`/`Low`)** — [build_drawer.gd](../scripts/ui/drawers/build_drawer.gd#L59-L89).
   - *Fix*: Display effective `ANCESTRAL_STONE` cost & `KRAG_UL` HP and preview `Stage_Intact` from `build_building_stages()`.
6. **`ColonyDrawer` Crafting tab stale `captured_cavemen` / `CRAFTING_PIT` (`Medium`)** — [colony_drawer.gd](../scripts/ui/drawers/colony_drawer.gd).
   - *Fix*: Include `captured_cavemen`, `tech_tier`, and `has_building(0, "CRAFTING_PIT", true)` in Crafting live refresh.
7. **`_raid_panel` overlap/z-order & `UnitInspector` wildlife-cleave hijack (`Medium`)** — [hud_controller.gd](../scripts/ui/hud_controller.gd), [player_controller.gd](../scripts/entities/player_controller.gd).
   - *Fix*: Reorder `_raid_panel` above `_drawer_panel` and clear of `_build_banner`; check `wildlife_container` in `_try_inspect_clicked_unit()`'s nearby-combat guard.
8. **Silent `F10` pause failure & wheel zoom over non-scroll HUD (`Medium`)** — [hud_controller.gd](../scripts/ui/hud_controller.gd#L147-L148), [player_controller.gd](../scripts/entities/player_controller.gd#L112-L115).
   - *Fix*: Surface `F10` error to `_overlays._pause_status` when pause is visible; guard wheel zoom with `not _is_pointer_over_ui()`.
9. **Mirrored Valley Radar river & missing Controls entries (`Low`)** — [minimap_widget.gd](../scripts/ui/minimap_widget.gd#L44-L47) vs [world_generator.gd](../scripts/systems/world_generator.gd#L189-L202), [settings_screen.gd](../scripts/ui/settings_screen.gd#L24-L33).
   - *Fix*: Update river endpoints to `(+21, -155)` → `(-117, +155)` and document `LMB` inspect, `Shift + LMB` continuous build, and `R` build-mode exclusion in Settings.
10. **Expand `verify_campaign_ui.gd` coverage**: Add assertions for `Space` Dodge after HUD button clicks, `M`/`H`/`F5`/`1–6`/`F1–F6`/`Q`/`F`/`RMB` parity, `UnitInspector`, Colony `Workforce` & `Crafting`, `DiplomacyDrawer` faction-6 & opinion breakdown, `Event Log +/-`, `Pause -> Settings`, `Defeat`, and non-overlap geometry bounds at `1600×900 --large-ui`.

**Verification criteria (0D)**: `verify_campaign_ui.gd` passes at `1280×720`, `1600×900 --large-ui`, and `1920×810 --large-ui` with zero overlap failures and zero script errors.

### Slice 0E — 3D Asset Pipeline & Trial Rig Parity

> **Completed (20 Nov 2026)**

1. **Missing `DUAL_SHEATH` back gear (`Medium`)** — [game_data.gd](../scripts/core/game_data.gd#L366), [human_mesh_builder.gd](../scripts/core/human_mesh_builder.gd#L480-L536).
   - *Fix*: Add `"DUAL_SHEATH"` mesh geometry to `_build_class_kit()` for `KNIFE_RAIDER`.
2. **Blueprint / ghost GLB parity (`Medium`)** — [world_mesh_builder.gd](../scripts/core/world_mesh_builder.gd#L20-L32), [player_controller.gd](../scripts/entities/player_controller.gd#L101).
   - *Fix*: Clone/tint `Stage_Intact` when an imported `*_stages.glb` exists so blueprints and placement ghosts match finished `SLEEPING_HUT` and `PALISADE_WALL` dimensions.
3. **Scenery & wildlife GLBs bypass PSX material rules (`Low`)** — [world_mesh_builder.gd](../scripts/core/world_mesh_builder.gd).
   - *Fix*: Enforce `TEXTURE_FILTER_NEAREST` and `SPECULAR_DISABLED` on imported scenery and wildlife materials.
4. **`SkinnedTribesmanTrial` vs `CragBornTrial` shader/material parity (`Medium`)** — [skinned_tribesman_trial.gd](../scripts/entities/skinned_tribesman_trial.gd#L32-L89), [crag_born_trial.gd](../scripts/entities/crag_born_trial.gd#L50-L55), [human_unit.gd](../scripts/entities/human_unit.gd), [psx_unit_skinned.gdshader](../scripts/shaders/psx_unit_skinned.gdshader#L10-L43).
   - *Fix*: Align `snap_resolution` / `jitter_intensity`, respect `is_psx_filter_enabled()` on leader spawn (`human_unit.gd:226`), map `Mat_Wood`/`Mat_Flint`/`Mat_Hair` etc. to matching gritty textures, apply `psx_unit_skinned` (or consistent snapping) to `TrialSpear`, keep Crag-Born Foragers in Forager kit when Warhorn militia triggers (`human_unit.gd:230-231`), and audit unused uniforms / NDC snap scaling in `psx_unit_skinned.gdshader`.
5. **Showcase & verifier hygiene (`Low`)** — [asset_showcase.gd](../scripts/tools/asset_showcase.gd), [verify_crag_born.gd](../scripts/tools/verify_crag_born.gd#L173).
   - *Fix*: Remove hardcoded personal UUID default path, add `remove_child(c)` before `queue_free()` in `_clear_stage()`, and replace positional `get_child(2)` lookup with a named or metadata lookup.

**Verification criteria (0E)**: `verify_glb_assets.gd --require-gameplay-rig`, `verify_crag_born.gd --crag-born-trial`, `verify_crag_born.gd --check-default-roster`, `verify_valley_assets.gd`, and `asset_showcase.tscn` (7 PNGs) all pass in Forward+ with 0 errors.

---

## Phase 1: Simulation Performance & Navigation Foundation

> **Status: Completed (20 Nov 2026)** — Prerequisite for [Larger valley and accessible world map](FUTURE.md#larger-valley-and-accessible-world-map) (`760×760 m`). **Active next phase: [Phase 2](#phase-2-playable-opening-tutorial--asset-rig-promotion).**

### Delivered
1. **Spatial index & cached rosters** — [spatial_index.gd](../scripts/core/spatial_index.gd): `20 m` XZ hash grid for units, wildlife and buildings plus per-faction unit/building/leader caches. Entities register in `setup()`, update their cell each physics frame (dictionary writes only when the cell changes) and unregister on death, destruction or `_exit_tree`. `faction_id` and `is_leader` setters on `HumanUnit` (and `faction_id` on `BuildingEntity`) keep the caches correct. `GameState.get_faction_units/get_faction_buildings/get_faction_leader` read the index and fall back to container scans while it is empty. `GameState.rebuild_spatial_systems()` runs after `populate_new_world()` and `restore_from_save()`; `end_campaign()` and world clears empty it.
2. **Staggered scans** — `HumanUnit` caches enemy/wildlife/building scan results with `0.18–0.28 s` jitter, `WildlifeEntity` and Watchtowers scan on the same cadence, idle units and animals skip `move_and_slide()`, and `Projectile3D` queries the index around the swept segment.
3. **WorldLayout parameterization** — [world_layout.gd](../scripts/core/world_layout.gd) holds `RIVER_*`, `RIVER_FORD_*`, `river_crossings()`, `CAMERA_FAR`, `CAMERA_RAY_LENGTH`, `MOUNTAIN_RIM_RADIUS`, `SCATTER_HALF_EXTENT`, `REBEL_CAMP_CLAMP` and `SCAN_RANGE_*`; `world_generator.gd`, `player_controller.gd`, `game_state.gd`, `minimap_widget.gd`, `human_unit.gd` and `unit_ai_routines.gd` use them.
4. **Navigation & river fords** — [valley_navigation.gd](../scripts/core/valley_navigation.gd): `AStarGrid2D` (`4 m` cells, diagonals only without obstacles) with a line-of-sight fast path. Deep river cells are solid except at `3` ford crossings. Constructed buildings register ref-counted obstacle cells and clear them at rubble or free. `HumanUnit._steer_toward()` follows cached paths (repath every `~0.5 s` or when the target moves `> 4 m`). The generator builds flat stone-and-log fords and the minimap marks them.
5. **Verification** — [verify_phase1_nav.gd](../scripts/tools/verify_phase1_nav.gd) and [benchmark_simulation.gd](../scripts/tools/benchmark_simulation.gd).

### Benchmark (seed `17394`, `1280×720`, Intel UHD 620, Forward+, isolated `APPDATA`)

| Scenario | Units / Buildings | Physics median BEFORE | Physics median AFTER | Delta | 100 searches BEFORE | 100 searches AFTER | Delta |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Opening | 43 / 37 | 61.872 ms | 23.943 ms | -61.3% | 14.857 ms | 9.594 ms | -35.4% |
| Developed settlement | 91 / 54 | 104.408 ms | 45.300 ms | -56.6% | 25.954 ms | 20.656 ms | -20.4% |
| Raid | 107 / 55 | 123.930 ms | 41.956 ms | -66.1% | 34.224 ms | 32.440 ms | -5.2% |

Verification status: `verify_phase1_nav.gd`, `verify_campaign_save.gd`, `verify_campaign_ui.gd` (three layouts), `verify_crag_born.gd` (both modes) and `verify_valley_assets.gd` all passed with exit `0`.

---

## Phase 2: Playable Opening Tutorial & Asset Rig Promotion

### Slice 2A — Playable Opening Tutorial

> **Completed (20 Nov 2026)**

- **Single-source objective targeting** ([awakening_guide.gd](../scripts/core/awakening_guide.gd)): Added `AwakeningGuide.get_objective_target(state)` and `find_pending_building()`, and updated Step 4 to guide placing and finishing a constructed `SLEEPING_HUT`.
- **3D beacon & world prompts** ([tutorial_beacon.gd](../scripts/core/tutorial_beacon.gd), [player_controller.gd](../scripts/entities/player_controller.gd)): Added unshaded ground ring + bobbing diamond/chevron marker with proximity `[E] Recruit`, `[E] Harvest`, and `[E] Help Build` prompts, respecting `reduced_motion` and hiding on pause/skip/completion.
- **HUD, Build & Radar guidance** ([hud_controller.gd](../scripts/ui/hud_controller.gd), [build_drawer.gd](../scripts/ui/drawers/build_drawer.gd), [minimap_widget.gd](../scripts/ui/minimap_widget.gd)): Added compact `[x]`/`[ ]` step checklists, gold `Build [B]` / `Colony [C]` button highlights, `RECOMMENDED` building tag + auto-select (`CAMPFIRE` on Step 2, `SLEEPING_HUT` on Step 4), and pulsing golden Valley Radar objective rings.
- **Verification**: [verify_opening_tutorial.gd](../scripts/tools/verify_opening_tutorial.gd) and [verify_campaign_save.gd](../scripts/tools/verify_campaign_save.gd) passed under Forward+ with mid-tutorial save/load, once-only reward, and `Skip` + Peace Buffer assertions.

### Slice 2B — Skinned Rig Action Clips & Crag-Born Rig Promotion

> **Completed (20 Nov 2026)**

- **Skeletal action clips** ([generate_tribesman_rig.py](../tools/assets/generate_tribesman_rig.py), [generate_crag_born.py](../tools/assets/generate_crag_born.py)): Added `Work`, `Wounded`, `Attack`, `Hit`, and `Death` clips alongside `Idle`, `Walk`, `GuardIdle`, and `GuardWalk` across `tribesman_base.glb` and `crag_born_{broad,braided,child}.glb`.
- **Zero-swap animation & shader hit flash** ([skinned_tribesman_trial.gd](../scripts/entities/skinned_tribesman_trial.gd), [human_unit.gd](../scripts/entities/human_unit.gd)): Kept `_skinned_trial` visible across all states (idle, walk, work, attack, hit, hit-flash, wounded, and death) without swapping back to procedural blocks.
- **Default Crag-Born promotion** ([crag_born_trial.gd](../scripts/entities/crag_born_trial.gd)): Promoted `CragBornTrial.enabled()` to `true` by default for Crag-Born Foragers and adult Spearmen outside the leader slot, with `--procedural-roster` opt-out (`--crag-born-trial` retained as a compatibility no-op).
- **Verification**: [verify_glb_assets.gd](../scripts/tools/verify_glb_assets.gd) (`--require-gameplay-rig`) and [verify_crag_born.gd](../scripts/tools/verify_crag_born.gd) (default promoted, `--check-default-roster`, and `--procedural-roster` opt-out) passed under Forward+.

### Slice 2C — Pass 3–5 Expansion Assets & Damage Review

> **Completed 21 Nov 2026**. [Asset rollout](../tools/assets/OVERHAUL.md#asset-rollout) · [Handoff](HANDOFF.md#track-a--slice-2c-pass-35-expansion-assets--damage-review)

- **Slice 2C-1 (Lineage scale extremes), completed 21 Nov 2026.** Six Goliath and Swift-Kin GLBs share the 17-bone Crag-Born rig, nine clips, and role kits. The shared loader applies lineage and age scale, including gear and corpse height. Verified live spawn, work and combat playback, save/load, gear fit and scale, and the roster opt-out. [Forward+ lineage verifier](../scripts/tools/verify_skinned_lineages.gd)
- **Slice 2C-2 (Buildings, wildlife & damage review), completed 21 Nov 2026.** Reed Granary and Ridge Signal Tower have four-stage models and matching colliders. Tower arrows use the active deck marker. New campaigns include a Slateback Boar with eight armor and a Reedjaw with a dodgeable bite. The campaign verifier locks down cleave, ranged, unarmed, Brute, and blessing damage. The later asset rollout promoted Standing-Stone Gate after traversal checks at all eight rotations. [Damage cases](../scripts/tools/verify_campaign_save.gd) · [Forward+ asset checks](../scripts/tools/verify_valley_assets.gd) · [Gate review](../tools/assets/README.md#standing-stone-gate)

---

## Phase 3: Larger 760×760 m Valley & Full-Screen World Map

> **Completed 21 Nov 2026.** [Future work](FUTURE.md#larger-valley-and-accessible-world-map) · [Handoff](HANDOFF.md#track-b--phase-3-larger-760760-m-valley--full-screen-world-map)

- **Slice 3A (Expanded layout & `v4` saves), completed 21 Nov 2026.** New Game uses `valley_expanded_760`, with five fords, at least 170 m between settled starting camps, a 62 m growth radius, and a 190×190 navigation grid. Layout-specific rivers, cave sites, camps, wildlife territories, and bounds are shared across terrain, movement, camera, and radar. `v4` stores the layout ID, and prior versions restore `valley_classic_380` with their saved coordinates. [Layout data](../scripts/core/world_layout.gd) · [Expanded valley verifier](../scripts/tools/verify_expanded_valley.gd)
- **Slice 3B (Full-screen World Map), completed 21 Nov 2026.** Open with `M` or a Valley Radar click, pan with right mouse, zoom with the wheel, and left-click for a waypoint. `Tab` still opens Tribal Command. Verified all three UI sizes, input capture, layout projection, and waypoint placement. [World Map overlay](../scripts/ui/world_map_overlay.gd) · [UI verifier](../scripts/tools/verify_campaign_ui.gd)

### Slice 3A benchmark

Seed `17394`, 1280×720, Godot Forward+, Intel UHD 620, isolated `APPDATA`. The developed settlement has 91 units and 54 buildings. All scenarios had matching unit and building counts in the final layout pair.

| Scenario | Pre-expansion checkpoint physics median | Final classic median | Expanded median |
| --- | ---: | ---: | ---: |
| Opening | 25.016 ms | 27.027 ms | 23.560 ms |
| Developed settlement | 65.336 ms | 43.979 ms | 46.899 ms |
| Raid | 67.547 ms | 51.360 ms | 48.617 ms |

Both layouts completed 40/40 ford routes. Median query time was 0.123 ms in classic and 0.085 ms in expanded. Short physics samples showed intermittent tail spikes. Units now reuse their paths while progressing and replan when their target moves, a building changes the grid, or their movement stalls. Wider starting building spacing keeps expanded rival camps connected to the valley. [Benchmark](../scripts/tools/benchmark_simulation.gd) · [Routes and saves verifier](../scripts/tools/verify_expanded_valley.gd)

---

## Phase 4: Tribal Leaders, Diplomacy & Conquest Integration

> **Completed 21 Nov 2026.** [Diplomacy plan](FUTURE.md#tribal-leaders-and-diplomacy) · [Handoff](HANDOFF.md#track-c--phase-4-tribal-leaders-diplomacy--conquest-integration)

- Settled leaders have distinct nameplates. Approach with `E` to open the live representative’s Diplomacy card. Peace blocks strikes, raids and declarations through two day changes. Tributaries send up to eight Food and three Flint from their stock each day. Third-party kills can trigger succession, and unresolved player conquest choices persist through reload. [Campaign rules](../scripts/core/game_state.gd) · [Diplomacy verifier](../scripts/tools/verify_diplomacy_leaders.gd)

---

## Phase 5: Taming, Crop Farming, Husbandry & Mounts

> **Completed 21 Nov 2026.** [Player flow](FUTURE.md#taming-farming-and-mounts) · [Handoff](HANDOFF.md#track-d--phase-5-taming-crop-farming-husbandry--mounts)

- Crop Fields support planting, tending, ripening, harvesting, and delivery to storage by Farmers. Animal Pens accept tamed Deer, Tusked Boars, and Woolly Mammoths, feed them from the faction stockpile, and breed juveniles when there is room. The Colony drawer shows field and herd progress and offers surplus harvest. [Economy rules](../scripts/core/farming_rules.gd) · [Colony drawer](../scripts/ui/drawers/colony_drawer.gd)
- The leader uses `E` to tame, mount a trained adult, and dismount. Woolly Mammoths, Tusked Boars, and Deer have distinct movement speeds and riding poses. `v4` saves retain crops, pen and wildlife state, and the rider link. The farming probe exercises all three mounts and checks that an invalid rider leaves the live campaign intact. [Campaign validator](../scripts/core/campaign_save.gd) · [Forward+ verifier](../scripts/tools/verify_farming_taming.gd)

---

## Phase 6: Tribal Level, Perks & Skills System & Opening Tutorial Polish (Completed 22 Nov 2026)

> **Completed 22 Nov 2026.** [Future work](FUTURE.md#tribal-leveling-perks-and-skills) · [Handoff](HANDOFF.md#track-e--phase-6-tribal-level-perks--skills-system--tutorial-polish) · [Refactor Pass 2](REFACTOR.md#second-extraction-pass-22-november-2026)

- **Tribal Leveling & Perks (`K`)** ([perk_system.gd](../scripts/core/perk_system.gd), [perks_drawer.gd](../scripts/ui/drawers/perks_drawer.gd), [game_state.gd](../scripts/core/game_state.gd)): Tribes earn XP from recruiting, constructing buildings, drop-offs, crafting, hunting, taming, tech-tier upgrades, and alliances across `Lv.1..12` (`xp_for_next_level = 80 + (lvl - 1) * 55`). Level-ups grant `+1` Skill Point and heal the faction leader `+30 HP`. `PerksDrawer` exposes 12 perks across 3 branches (*Masonry & Settlement*, *Chieftain & Lineage Might*, *Kinship & Warband Mastery*). At Lv.1 with 0 perks, all multipliers are `1.0`, preserving legacy saves and baseline unit tests.
- **Unlock Gating, Nomad Hiring, Training & Rival Scaling** ([build_drawer.gd](../scripts/ui/drawers/build_drawer.gd), [colony_drawer.gd](../scripts/ui/drawers/colony_drawer.gd), [faction_controller.gd](../scripts/systems/faction_controller.gd), [unit_ai_routines.gd](../scripts/entities/unit_ai_routines.gd)): `BuildDrawer` and rival AI enforce `BUILDING_UNLOCK_RULES` (`STORAGE_PIT`, `CROP_FIELD`, `BARRACKS`, `SHAMAN_SHACK`, `STANDING_STONE_GATE`, `ANIMAL_PEN`, `WATCHTOWER`) while `PlayerController.enter_build_mode()` stays directly callable by low-level tests. *Call of the Hearth* unlocks `Hire Nomad Villager` in `ColonyDrawer` and raises the max population cap (`32 -> 40/48/56`). *Barracks Drillmasters* raises max training rank past V to VI/VII/VIII and lets idle Warriors spar at Barracks; *Battle-Hardened Veterans* awards Training XP on live strikes and auto-equips stockpile gear. Settled rival tribes earn XP and auto-spend Skill Points via personality priority tables.
- **Opening Tutorial Polish** ([tutorial_beacon.gd](../scripts/core/tutorial_beacon.gd), [awakening_guide.gd](../scripts/core/awakening_guide.gd), [build_drawer.gd](../scripts/ui/drawers/build_drawer.gd), [colony_drawer.gd](../scripts/ui/drawers/colony_drawer.gd)): Added the 3D directional ground pointer (`_leader_pointer`, visible beyond `3.2 m`), `[LMB] Place Here` build-mode proximity prompt (Steps 2 & 4 within `8.0 m`), gold `Place` button highlight in `BuildDrawer`, and Step 3 `Builder / Crafter` role dropdown & Workforce `+` button highlights in `ColonyDrawer`.
- **Codebase Refactor Pass 2** ([unit_combat_ai.gd](../scripts/entities/unit_combat_ai.gd), [diplomacy_conquest_rules.gd](../scripts/core/diplomacy_conquest_rules.gd), [hud_panels.gd](../scripts/ui/hud_panels.gd)): Extracted combat/AI decision logic from `human_unit.gd`, diplomacy/tribute/rebel/succession/conquest/victory rules from `game_state.gd`, and HUD panel building/live updates from `hud_controller.gd` into preloaded static helper modules without `class_name`, keeping thin forwarding wrappers and 100% API/test compatibility.
- **Verification**: [verify_perks_leveling.gd](../scripts/tools/verify_perks_leveling.gd) and [verify_opening_tutorial.gd](../scripts/tools/verify_opening_tutorial.gd) verify progression, unlocks, hiring, training, rival perks, save/load, pointer, and drawer highlights.

---

## First-person POV stabilization

First-person POV landed on `main` in `328f7e8`. [Controls](../README.md#controls) · [POV verifier](../scripts/tools/verify_first_person_pov.gd)

| Work | Acceptance criteria | Status |
| --- | --- | --- |
| Align combat and inspection to the reticle | At −65° and +70°, cleave and javelin reach targets along the look direction. A hostile in the swing takes precedence over inspection. | Implemented and verified |
| Stabilize camera, meshes, and mount transitions | Succession and in-campaign loads retain POV. Continue and New Game begin in third person. Body shadows, accessories, and rider health bars restore correctly. | Implemented and verified |
| Settle the idle pose and maintain floor contact | Stationary knockback, support removal, and Reduced Motion recover correctly. First-person mesh caches are built on demand. | Implemented and verified |
| Block POV input under panels | Drawers, World Map, Pause, and Conquest block world actions and hide the reticle. Closing the panel restores the reticle immediately. | Implemented and verified |
| Cancel a world right-click when a HUD panel takes input | Press RMB in the world, open and close Build, World Map, or Pause in the same frame, and release RMB. The interrupted press produces no throw. | Implemented and verified |
| Update the mount prompt with rider state | `E` immediately swaps the blessing hint for the mount name and dismount control. Dismount or mount death immediately brings back the blessing hint. Reload shows the restored rider’s prompt. | Implemented and verified |

The two follow-up checks reproduced the stale right-click gesture and the delayed mount prompt before the repair. The HUD now cancels the gesture as soon as a panel blocks input, and the mount signal refreshes the single action hint. [HUD controller](../scripts/ui/hud_controller.gd) · [Player controller](../scripts/entities/player_controller.gd)

Run the four suites below serially in Godot 4.3 Forward+ on a display. Use `--rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 --fixed-fps 60` and a fresh temporary directory for both `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` on every launch. Restore the environment and remove that directory in `finally`. For the POV and campaign UI suites, pass a separate writable `--out-dir` for captures.

The follow-up run on Intel UHD 620 produced exit code `0`, the explicit pass marker, and zero errors and warnings for each suite.

| Script in `res://scripts/tools/` | `--quit-after` | User argument | Gameplay path | Result |
| --- | ---: | --- | --- | --- |
| `verify_first_person_pov.gd` | 1400 | | Input blocking, aiming, shadows, succession, mounted load and dismount, title return | Pass |
| `verify_campaign_ui.gd` | 900 | `--large-ui` | Drawers, map, pause, HUD layout, load, conquest | Pass |
| `verify_farming_taming.gd` | 1200 | | `E` taming, mounting, dismount, mount death, rider recovery | Pass |
| `verify_campaign_save.gd` | 900 | | Live and legacy save validation and load | Pass |

Run the POV suite with `--procedural-roster` and `--skinned-tribesman-trial` when changing the body pose or gear. Verify each run by its explicit pass marker and diagnostics. The original POV repair passed both variants. Frame-time measurements use the separate [performance review protocol](PERFORMANCE.md#reproduce-the-measurements).

---

## Phases 7–9 and verification gates

> **Completed 22 Nov 2026 (`main`)** — Delivered in strict succession with dedicated review and Forward+ verification gates between every phase. All 7 final sequential Forward+ suites passed on 22 Nov 2026 (`EXIT_CODE:0`, 0 script/parse/shader errors).

1. **Phase 7 (Plan 1) — Custom Weapons & Armor System (`[Completed 22 Nov 2026]`)**:
   - **Scope**: Structured `GameData.WEAPON_DEFS` and `ARMOR_DEFS` catalogs; expanded Crafting Pit recipes; Leader and individual Tribesman weapon/offhand/armor equipping (`HumanUnit.equip_loadout()`, `GameState.equip_unit_weapon()`/`equip_unit_armor()`, `UnitStats`, `CampaignSave`); dynamic 3D mesh/rig attachment updates across `CragBornTrial`, `HumanMeshBuilder`, and `FirstPersonViewmodel`; Leader attack dispatch by equipped weapon; and `UnitInspector` + `ColonyDrawer` loadout UI.
   - **Review Gate 1**: Verified by [verify_equipment_system.gd](../scripts/tools/verify_equipment_system.gd) (`130` checks) + `verify_first_person_pov.gd` + `verify_campaign_ui.gd -- --large-ui` + `verify_campaign_save.gd`.
2. **Phase 8 (Plan 2) — Stone Age SFX & Dynamic Background Music (`[Completed 22 Nov 2026]`)**:
   - **Scope**: Offline audio generator ([generate_stone_age_audio.py](../tools/audio/generate_stone_age_audio.py)) creating Stone Age foley & ambient/music loops in `assets/audio/`; pooled `SoundManager` autoload ([sound_manager.gd](../scripts/core/sound_manager.gd), `Master`, `Music`, `SFX` buses, 16 throttled 2D/3D SFX cues, clean shutdown, adaptive `TITLE`/`PEACE_DAY`/`NIGHT`/`COMBAT`/`ARENA` crossfades); `Preferences` + `SettingsScreen` Audio volume sliders; and gameplay hooks across combat, harvesting, building, wildlife, leveling, and UI.
   - **Review Gate 2**: Verified by [verify_audio_system.gd](../scripts/tools/verify_audio_system.gd) (`86` checks) + `verify_campaign_ui.gd -- --large-ui`.
3. **Phase 9 (Plan 3) — Blood-Pit Trial Arena (`[Completed 22 Nov 2026]`)**:
   - **Scope**: Unlockable `ARENA_PIT` settlement building (`Lv.3`, `BARRACKS_DRILLMASTERS` Rank 1 in `BuildDrawer` → `Defences`, 4 visual stages, walkable fighting floor, pulsing braziers); [arena_rules.gd](../scripts/core/arena_rules.gd) five-tier encounter tables and bout state machine (`Chieftain's Trial` in 1st/3rd-person POV + spectated `Warband Exhibition`); bout combatant isolation (no outside Watchtower/guard/wildlife interference or mid-bout save leaks); non-lethal knockout & `"Out of Commission"` convalescence recovery routing to `SHAMAN_SHACK`/`CAMPFIRE` at `1.75x` speed (`arena_recovery_remaining`); `is_arena_champion` veteran bonus (`+15` Max HP, `1.10x` DMG); resource, Tribal XP, Training XP, and Plan 1 gear rewards; Plan 2 `"ARENA"`/`"PEACE_DAY"` music & `"warhorn"`/`"level_up"` cues; `[E]` Arena interaction; and `ColonyDrawer` Arena controls + `Spectate Ring` + `UnitInspector` badges.
   - **Review Gate 3**: Verified by [verify_arena_trials.gd](../scripts/tools/verify_arena_trials.gd) (`91` checks) + doc sync (`AGENTS.md`, `README.md`, `docs/HANDOFF.md`, `docs/ROADMAP.md`, `docs/FUTURE.md`) + full 7-suite sequential Forward+ regression gate (`verify_arena_trials.gd`, `verify_equipment_system.gd`, `verify_audio_system.gd`, `verify_first_person_pov.gd`, `verify_perks_leveling.gd`, `verify_campaign_ui.gd -- --large-ui`, `verify_campaign_save.gd`).

### First-person and Phases 7–9 audit

The audit started from `main` at `0f6d6de`. The Arena, skinned equipment, and campaign save suites printed pass markers alongside Forward+ `material` errors. Clearing surface overrides before destroying imported rigs and gear slots resolved the errors on Godot 4.3. [Skinned rig cleanup](../scripts/entities/skinned_tribesman_trial.gd) · [Godot issue #85817](https://github.com/godotengine/godot/issues/85817)

- The armory checks faction tier and stock before changing the loadout. Role changes and Warhorn preserve assigned gear, and hit cues use the equipped offhand. Entering first person refreshes the mesh cache after third-person swaps. [Stockpile actions](../scripts/core/game_state.gd) · [Gear and mesh state](../scripts/entities/human_unit.gd)
- The title uses the pooled music crossfade and retains the Title ambience slider as a gain control for `TITLE`. [SoundManager](../scripts/core/sound_manager.gd)
- Arena targeting and impacts share the same bout boundary. Forfeit clears cached targets and arena projectiles. F9/F10 during an exhibition preserves HP and recovery, clears temporary combatants and spectating, and selects music from the restored time. [Arena rules](../scripts/core/arena_rules.gd) · [Arena verifier](../scripts/tools/verify_arena_trials.gd)

Run the cases in order with the Godot 4.3 console, Forward+ Vulkan, and `--fixed-fps 60`. Use the listed resolution and `--quit-after` for each script under `res://scripts/tools/`. Pass a scratch `--out-dir` to the POV and campaign UI suites. The campaign save case uses the default project resolution. All eleven cases printed their pass markers, exited `0`, and logged zero engine diagnostics on Intel UHD 620.

| Script | Resolution | Frame limit | User argument | Gameplay path | Checks passed |
| --- | --- | ---: | --- | --- | ---: |
| `verify_arena_trials.gd` | `1600x900` | 1400 | | Trial, Exhibition, knockout, forfeit, F9/F10, recovery | 112 |
| `verify_equipment_system.gd` | `1600x900` | 1000 | | Crafting, stockpile, roles, Warhorn, imported gear and POV | 144 |
| `verify_equipment_system.gd` | `1600x900` | 1000 | `--procedural-roster` | Same loadout changes on procedural rigs | 137 |
| `verify_audio_system.gd` | `1600x900` | 900 | | WAV imports, settings, pooled cues, music transitions and shutdown | 93 |
| `verify_first_person_pov.gd` | `1600x900` | 1400 | | Input, reticle, shadows, mounts and succession | 147 |
| `verify_perks_leveling.gd` | `1600x900` | 900 | | Progression, unlocks, recruitment and training | 68 |
| `verify_campaign_ui.gd` | `1600x900` | 900 | `--large-ui` | Drawers, loadouts, focus, settings, load and Quit | 136 |
| `verify_campaign_save.gd` | Default | 900 | | Legacy saves, live restore and combat regressions | 209 |
| `verify_campaign_ui.gd` | `1280x720` | 900 | `--large-ui` | Arena drawer and inspector bounds at the smaller resolution | 136 |
| `verify_first_person_pov.gd` | `1600x900` | 1400 | `--procedural-roster` | POV and mount checks on procedural rigs | 147 |
| `verify_first_person_pov.gd` | `1600x900` | 1400 | `--skinned-tribesman-trial` | POV and mount checks on the original leader rig | 147 |

Set `$env:GODOT_EXE` to the console executable and repeat this block with each row's values. Check the pass marker, exit code and engine diagnostics together.

```powershell
$suite = 'verify_arena_trials.gd'
$resolution = '1600x900'
$frameLimit = 1400
$gameArgs = @()
$qaRoot = (Resolve-Path -LiteralPath ([IO.Path]::GetTempPath())).ProviderPath.TrimEnd('\')
$qa = Join-Path $qaRoot ('cf-audit-' + [guid]::NewGuid().ToString('N'))
$oldAppData = $env:APPDATA
$oldQaAppData = $env:CHRIST_FALLOW_QA_APPDATA
New-Item -ItemType Directory -Path $qa -ErrorAction Stop | Out-Null
try {
    $env:APPDATA = $qa
    $env:CHRIST_FALLOW_QA_APPDATA = $qa
    $engineArgs = @('--path', (Get-Location).Path, '--rendering-method', 'forward_plus',
        '--rendering-driver', 'vulkan', '--fixed-fps', '60', '--quit-after', $frameLimit,
        '-s', "res://scripts/tools/$suite")
    if ($resolution) { $engineArgs += @('--resolution', $resolution) }
    if ($suite -in @('verify_first_person_pov.gd', 'verify_campaign_ui.gd')) {
        $gameArgs += @("--out-dir=$qa/captures")
    }
    if ($gameArgs.Count) { $engineArgs += @('--') + $gameArgs }
    & $env:GODOT_EXE @engineArgs
    "EXIT_CODE=$LASTEXITCODE"
} finally {
    $env:APPDATA = $oldAppData
    $env:CHRIST_FALLOW_QA_APPDATA = $oldQaAppData
    $resolved = (Resolve-Path -LiteralPath $qa -ErrorAction Stop).ProviderPath
    if ($resolved -eq $qa -and (Split-Path -Parent $resolved) -eq $qaRoot) {
        Remove-Item -LiteralPath $resolved -Recurse -Force -ErrorAction Stop
    }
}
```

---

## Phase 10: Next Execution Queue (Slices 10A–10C)

> **In progress.** Slice 10A is complete. The next trial is 10B-1, Lateral Guard Base Approach for Stalled Melee Allies. See [docs/FUTURE.md](FUTURE.md#phase-10a-gameplay--world-map-follow-ups) for the delivered gameplay and [docs/PERFORMANCE_HANDOVER.md](PERFORMANCE_HANDOVER.md#crowded-npc-movement) for the next experiment and benchmark protocol.

### Slice 10A — Gameplay & World-Map Follow-ups

1. **`10A-1` — Warband Rally Marker (Completed 22 Nov 2026)** ([Player flow](FUTURE.md#10a-1-warband-rally-marker)):
   - Select a squad with `1`–`6`, open the World Map with `M` or Valley Radar, and click **Rally Squad** before choosing walkable ground. The command assigns Hold positions near a single 3D marker with a warhorn confirmation cue.
   - Warriors follow ford- and gate-aware routes for up to 45 seconds of unpaused regrouping. Arrival or a replacement order releases the affected warriors from regrouping. Reload restores the Hold positions and resets the marker and regroup window.
   - [`verify_warband_rally.gd`](../scripts/tools/verify_warband_rally.gd) passed live ford and rotated gate traversal, truce protection, `F1` and HUD order replacement, pause, expiry and reload. Navigation, Expanded Valley, Audio and Campaign UI at both interface scales passed with Godot 4.3 Forward+ Vulkan at `1280×720` on AMD Radeon graphics. [Verification commands](#verification-gate-commands-windows-powershell)

2. **`10A-2` — Colony Job Visibility & Crop Reservations (Completed 22 Nov 2026)** ([Player flow](FUTURE.md#10a-2-colony-job-visibility--crop-reservations)):
   - Farmers claim one completed field at a time, with one Farmer per field. Movement or crop work renews the short claim. Finishing work, role changes, destruction, and expiry release it. A blocked Farmer falls back to other work and retries after a short delay.
   - Colony → Fields & Herds shows crop jobs and field assignments. Colony → Workforce shows each worker's current job, wait, or load in transit.
   - The [crop job verifier](../scripts/tools/verify_farming_taming.gd) passed distribution across two fields, reassignment after role change and destruction, physical obstruction and timer expiry, and a reload that preserved both crop progress and Food in transit. The focused test passed at both interface scales. The full Farming and Taming and large Campaign UI suites passed at `1280×720` on Forward+ Vulkan. [Verification commands](#verification-gate-commands-windows-powershell)
   - Campaign Save passed all 209 assertions. The Radeon Vulkan run logged buffer allocation errors on the starting revision and on this slice. The Direct3D 12 run logged a renderer shutdown error after the assertions passed.

3. **`10A-3` — Large-Battle Command-Zoom Readability (Completed 22 Nov 2026)** ([Player flow](FUTURE.md#10a-3-large-battle-command-zoom-readability)):
   - Bows release a single mint streak and javelins a double gold streak. Landed heavy hits from clubs and Obsidian Cleavers add an orange ring at the target. The three positional sounds reach command zoom through the existing throttled voice pool.
   - Combat cues share four visual slots per kind. Reduced Motion keeps rings and swing arcs fixed as they fade. Reload clears the active cues.
   - The four-faction cue verifier passed 25 checks at near and command zoom, including leader `LMB`, `F`, and quick `RMB`, truce protection, Reduced Motion, and reload. The audio (93 checks), equipment (144 checks), and arena (112 checks) suites passed in Godot 4.3 Forward+ Vulkan at `1280×720`. [Verification commands](#verification-gate-commands-windows-powershell) · [Battle frame comparison](PERFORMANCE.md#command-zoom-combat-cues)

4. **`10A-4` — River Fish Weir Promotion (Completed 23 Nov 2026)** ([Player flow](FUTURE.md#10a-4-river-fish-weir-promotion) · [Asset pipeline](../tools/assets/README.md#river-fish-weir)):
   - Build → Settlement offers the River Fish Weir after founding a Campfire. The rotated footprint must straddle the shore and keep ford approaches clear. Builders and Foragers approach from dry ground. One Forager at a time uses the harvest pose and hauls the catch to storage.
   - The GLB includes intact, damaged, critical, and rubble stages with an authored collider. Campaign `v4` retains a blueprint's rotation, completed building damage, and Food in transit.
   - The [weir verifier](../scripts/tools/verify_river_fish_weir.gd) passed 35 checks, including 45° and 90° placement on opposite banks, rejection at a ford, five unchanged ford routes, harvest animation, storage delivery after reload, stalled job release, and rubble cleanup. Navigation, Valley Assets, large Campaign UI, and Crop Jobs also passed in Godot 4.3 Forward+ Vulkan at `1280×720`. [Verification commands](#verification-gate-commands-windows-powershell)
   - Campaign Save passed all 209 assertions. Radeon Vulkan reported buffer allocation errors on the starting revision `39f94ca` and on 10A-4. Direct3D 12 reported an allocator diagnostic at shutdown after the assertions passed. The focused weir reload completed with a clean Vulkan log.

5. **`10A-5` — Optional World Map Fog of War (Completed 23 Nov 2026)** ([Player flow](FUTURE.md#10a-5-optional-world-map-fog-of-war)):
   - Awakening sets fog for the new campaign. Title Settings stores the starting default, and Pause Settings toggles the active campaign. Fog starts off by default.
   - Leader (60 m), tribespeople (36 m), and completed Watchtowers (80 m) survey the same 20 m sector grid used by the World Map and Valley Radar. Known camps, caves, and fords stay visible. Live contacts follow current sight. Players can place waypoints across the whole map.
   - Campaign `v4` saves the mode and explored sectors. Older saves open with fog off. Quick Load and Continue rebuild current sight from restored scouts.
   - The [fog verifier](../scripts/tools/verify_map_fog.gd) passed 66 checks at both 90% and 110% interface scale at `1280×720` in Godot 4.3 Forward+ Vulkan. Captures at `1920×810` passed the visual checks before Vulkan logged buffer allocation errors on reload. Expanded Valley, large Campaign UI, and Warband Rally passed. Campaign Save passed all 209 assertions on Forward+ Direct3D 12, with the allocator diagnostic at shutdown also recorded in 10A-4. [Verification commands](#verification-gate-commands-windows-powershell)

### Slice 10B — Performance Optimization Trials

> **Reference:** Follow the matched-control protocol and scratch-log handover rules in [docs/PERFORMANCE_HANDOVER.md](PERFORMANCE_HANDOVER.md) and [docs/PERFORMANCE.md](PERFORMANCE.md).

1. **`10B-1` — Lateral Guard Base Approach for Stalled Melee Allies** ([PERFORMANCE_HANDOVER](PERFORMANCE_HANDOVER.md#crowded-npc-movement)):
   - **Scope**: Prototype a short engagement-scoped lateral approach offset in `UnitCombatAI` / `HumanUnit` when a melee Guard Base warrior reports repeated low-progress ally contact (`2,421/2,424` stalled approaches in baseline capture) toward a live hostile outside attack range; release cleanly on reaching range, target change, or order replacement.
   - **Owned files**: `scripts/entities/unit_combat_ai.gd`, `scripts/entities/human_unit.gd`.
   - **Acceptance & Gate**: Measure failed movement requests, time-to-attack, native `move_and_slide()` ms, and scene callback ms on `battle-off --fixed-step --samples=600` + rendered `battle` pair; verify `verify_phase1_nav.gd` and `verify_expanded_valley.gd` (for Retreat, knockback, fords, `STANDING_STONE_GATE`, and solid building routing).

2. **`10B-2` — Distant Off-Camera `AnimationPlayer` Pose Cadence Sampling** ([PERFORMANCE_HANDOVER](PERFORMANCE_HANDOVER.md#imported-pose-sampling)):
   - **Scope**: Reduce `AnimationPlayer.advance()` / `seek()` sampling cadence for distant off-camera imported locomotion (`3.52 ms/tick` baseline) with accumulated delta and immediate resampling on camera return or one-shot clip transitions (`Attack`, `Hit`, `Wounded`, `Death`).
   - **Owned files**: `scripts/entities/skinned_tribesman_trial.gd`, `scripts/entities/crag_born_trial.gd`, `scripts/entities/human_unit.gd`.
   - **Acceptance & Gate**: Confirm improvements on `battle-off --fixed-step` and rendered `battle`, plus clean visual poses and shadow silhouettes across default rig, mounted POV (`verify_farming_taming.gd`), `verify_skinned_lineages.gd`, and `verify_first_person_pov.gd`.

3. **`10B-3` — Directional Shadow Distance & Cascade Comparison** ([PERFORMANCE_HANDOVER](PERFORMANCE_HANDOVER.md#directional-shadows-and-worker-allocation)):
   - **Scope**: Compare one shorter `DirectionalLight3D` shadow distance against the stock sun (`59%–73%` of total draw submissions) and evaluate a separate cascade-count reduction as an isolated trial using matched `benchmark_campaign_frames.gd` runs.
   - **Owned files**: `scripts/systems/world_generator.gd` (or `Preferences` if exposed as a quality tier).
   - **Acceptance & Gate**: Inspect dawn/dusk/night, close and command zoom, weapon silhouettes, and camera-motion cascade transitions; retain only if GPU/wall times improve without unacceptable silhouette loss.

4. **`10B-4` — Settlement Gatherer Target Allocation** ([PERFORMANCE_HANDOVER](PERFORMANCE_HANDOVER.md#directional-shadows-and-worker-allocation)):
   - **Scope**: Break up the 30-worker pileup on a single gather node observed in `--scenario=settlement --fixed-step --samples=540` by spreading gather target selection, handling blocked approaches explicitly, and avoiding redundant crowding around depleted or blocked nodes.
   - **Owned files**: `scripts/entities/unit_ai_routines.gd`, `scripts/entities/human_unit.gd`.
   - **Acceptance & Gate**: Compare largest shared gather target count, active haulers, and Wood/Food delivered over 540 fixed ticks in `settlement` while keeping `verify_opening_tutorial.gd`, `verify_expanded_valley.gd`, and `verify_campaign_save.gd` green.

### Slice 10C — Staged 3D Assets & Release Packaging

1. **`10C-1` — Dinosaur Lineup Campaign / Arena Integration** ([DINOSAURS](../tools/assets/examples/DINOSAURS.md)):
   - **Scope**: Promote selected rigged dinosaur GLBs from the 18-model lineup (`Velociraptor`, `Parasaurolophus`, `Stegosaurus`, `Triceratops`, `Tyrannosaurus`, `Brachiosaurus`; each with `Idle`, `Walk`, and a signature one-shot clip) into `GameData.WILDLIFE_DATA`, `WorldMeshBuilder`, `WildlifeEntity`, and/or Blood-Pit Arena high-tier encounters (`ArenaRules`) with tuned colliders, hit volumes, and save IDs.
   - **Owned files**: `scripts/core/game_data.gd`, `scripts/core/world_layout.gd`, `scripts/core/world_mesh_builder.gd`, `scripts/entities/wildlife_entity.gd`, `scripts/core/arena_rules.gd`, `tools/assets/CATALOG.md`, `tools/assets/OVERHAUL.md`.
   - **Acceptance & Gate**: Run `--headless --editor --path . --import`, `verify_dinosaur_lineup.gd`, `verify_valley_assets.gd`, `verify_arena_trials.gd`, and `verify_campaign_save.gd` (`EXIT_CODE=0`, 0 errors).

2. **`10C-2` — Selected Wildcard Prototype Promotions** ([WILDCARD](../tools/assets/examples/WILDCARD.md)):
   - **Scope**: Integrate selected remaining prototypes from the 6-model wildcard round (`Antler Beacon` warded trail/ford marker, `Mossback Ibex` rim herd animal, `Obsidian Cache` one-use cave reward, `Shell Courier Kit` diplomatic/trader pack, `Mammoth-Bone Sled` heavy hauler) once chosen for gameplay.
   - **Owned files**: Respective asset generators/GLBs under `tools/assets/` & `assets/models/`, `scripts/core/game_data.gd`, `scripts/core/world_mesh_builder.gd`, entity/UI hooks per pick, and `tools/assets/CATALOG.md`.
   - **Acceptance & Gate**: Run `verify_wildcard_models.gd`, `--headless --editor --path . --import`, `verify_valley_assets.gd`, and feature-specific Forward+ regression checks.

3. **`10C-3` — Blender-Exported 4-Stage `arena_pit_stages.glb` for `ARENA_PIT`**:
   - **Scope**: Replace the procedural fallback meshes on `ARENA_PIT` (`WorldMeshBuilder` / `BuildingEntity`) with a Blender 4.5 LTS exported `assets/models/buildings/arena_pit_stages.glb` conforming to the 4-stage building contract (`Stage_Intact`, `Stage_Damaged`, `Stage_Critical`, `Stage_Rubble`, `Collider-convcolonly`, `FactionTrim`, and preserved walkable floor + pulsing brazier mounts).
   - **Owned files**: `tools/assets/` building generator script, `assets/models/buildings/arena_pit_stages.glb` (+ `.import`), `scripts/core/world_mesh_builder.gd`, `scripts/entities/building_entity.gd`, `tools/assets/CATALOG.md`.
   - **Acceptance & Gate**: Run `--headless --editor --path . --import`, `verify_glb_assets.gd --require-gameplay-rig`, `verify_arena_trials.gd` (checking walkable pit floor, braziers, and 4 stages), and `verify_campaign_save.gd`.

4. **`10C-4` — Refresh Exported `ChristFallow.exe` Release Binary**:
   - **Scope**: Export a fresh Windows release executable (`ChristFallow.exe`) from Godot 4.3 once Phase 10A–10C targets stabilize and update `AGENTS.md`, `README.md`, and `docs/HANDOFF.md` with the verified export date and full 11-case Forward+ gate pass.
   - **Owned files**: Export configuration (`export_presets.cfg` if tracked), `ChristFallow.exe`, `AGENTS.md`, `README.md`, `docs/HANDOFF.md`, `docs/ROADMAP.md`.
   - **Acceptance & Gate**: Full sequential Forward+ verification suite passes (`EXIT_CODE=0`, 0 errors) and smoke-launching the exported `ChristFallow.exe` reaches the Title Screen, New Game, and Save/Load cleanly.

---

## Agentic Continuation Protocol

### Repo hygiene pre-flight
- **Local Git**: Local Git is initialized on `main` with `.gitignore` excluding `.godot/`, `*.lnk`, `*.tmp`, and local capture/save directories; checkpoint cleanly between slices for diff clarity and rollback safety.
- **Source launch**. Run `project.godot` through the Godot console. [Windows release plan](#slice-10c--staged-3d-assets--release-packaging)
- **Keep paths portable**: Never commit personal home paths (`%USERPROFILE%\...`, `$HOME/...`) or `.lnk` shortcuts into scripts, docs, or test defaults; use `$env:GODOT_EXE`, `$env:BLENDER_EXE`, `[IO.Path]::GetTempPath()`, and `--out-dir`.

### Standard autonomous slice loop
1. **Pick one slice.** The queue through Phase 9 is complete. Pick one slice from [Phase 10](#phase-10-next-execution-queue-slices-10a10c), reviewing the stress results, ordered optimization experiments, and ranked playable proposals first. [Performance review](PERFORMANCE.md) · [Performance handover](PERFORMANCE_HANDOVER.md) · [Gameplay proposals](FUTURE.md#ranked-gameplay-and-asset-proposals)
2. **Run baseline verifiers** in an isolated temp `APPDATA` directory before editing.
3. **Implement minimal, localized changes** following [AGENTS.md](../AGENTS.md#godot-43--repo-engineering-conventions) (no `class_name` in preloaded helpers, explicit typing on `Variant` indexing, `remove_child` before `queue_free`).
4. **Expand and run verifiers** under Forward+ and confirm explicit `PASSED` markers + zero `SCRIPT ERROR` / `Parse Error` / `SHADER ERROR` lines.
5. **Update docs in the same change**: Mark completed items in `docs/ROADMAP.md`, update `AGENTS.md` if entry points or invariants changed, and commit/checkpoint cleanly.

### Verification gate commands (Windows PowerShell)

Run each Godot command sequentially. Repeat the `$qa` setup before each invocation so it starts with fresh preferences and saves. The benchmark reports `SIMULATION BENCHMARK COMPLETE`, and the showcase gate requires seven PNGs with successful capture messages.

```powershell
# Portable Godot 4.3 console lookup (Windows PowerShell; on Linux/macOS export GODOT_EXE or use godot4 / /Applications/Godot.app/Contents/MacOS/Godot)
$godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:LOCALAPPDATA 'Godot\Godot_v4.3-stable_win64_console.exe' }
$project = (Get-Location).Path
$qa = Join-Path ([IO.Path]::GetTempPath()) ('cf-qa-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
New-Item -ItemType Directory -Path $qa -Force | Out-Null
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa

# 1. Opening tutorial, perks, equipment, audio, arena, POV, campaign save & simulation baseline
& $godot --path $project --resolution 1600x900 --fixed-fps 60 --quit-after 1400 -s res://scripts/tools/verify_arena_trials.gd
& $godot --path $project --resolution 1600x900 --fixed-fps 60 --quit-after 1000 -s res://scripts/tools/verify_equipment_system.gd
& $godot --path $project --resolution 1600x900 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_audio_system.gd
& $godot --path $project --resolution 1600x900 --fixed-fps 60 --quit-after 1400 -s res://scripts/tools/verify_first_person_pov.gd
& $godot --path $project --resolution 1600x900 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_perks_leveling.gd
& $godot --path $project --resolution 1600x900 --fixed-fps 60 --quit-after 1200 -s res://scripts/tools/verify_opening_tutorial.gd
& $godot --path $project --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_campaign_save.gd

# 2. Campaign UI baseline
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_campaign_ui.gd -- "--out-dir=$qa/captures"
& $godot --path $project --resolution 1600x900 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_campaign_ui.gd -- "--out-dir=$qa/captures" --large-ui
& $godot --path $project --resolution 1920x810 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_campaign_ui.gd -- "--out-dir=$qa/captures" --large-ui

# 3. Spatial index, navigation, Rally and benchmark gates
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_phase1_nav.gd
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 2300 -s res://scripts/tools/verify_warband_rally.gd -- "--out-dir=$qa/captures"
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/benchmark_simulation.gd
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/benchmark_simulation.gd -- --expanded-valley
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_expanded_valley.gd
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_diplomacy_leaders.gd

# 4. Farming, crop jobs, taming, husbandry and mounted saves
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_farming_taming.gd -- "--out-dir=$qa/captures"
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 1100 -s res://scripts/tools/verify_farming_taming.gd -- --crop-jobs "--out-dir=$qa/crop-jobs"
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 1100 -s res://scripts/tools/verify_farming_taming.gd -- --crop-jobs --large-ui "--out-dir=$qa/crop-jobs-large"
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_farming_taming.gd -- "--out-dir=$qa/captures" --skinned-tribesman-trial
& $godot --path $project --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_farming_taming.gd -- "--out-dir=$qa/captures" --procedural-roster

# 5. Asset & skinned rig gates (Forward+ display required)
& $godot --path $project --quit-after 600 -s res://scripts/tools/verify_glb_assets.gd -- "--out-dir=$qa/glb" --require-gameplay-rig
& $godot --path $project --resolution 1600x900 --quit-after 1800 -s res://scripts/tools/verify_crag_born.gd -- "--out-dir=$qa/crag"
& $godot --path $project --quit-after 1800 -s res://scripts/tools/verify_crag_born.gd -- --check-default-roster
& $godot --path $project --quit-after 1800 -s res://scripts/tools/verify_crag_born.gd -- --check-default-roster --procedural-roster
& $godot --path $project --resolution 1600x900 --quit-after 1800 -s res://scripts/tools/verify_skinned_lineages.gd -- "--out-dir=$qa/lineages"
& $godot --path $project --quit-after 1800 -s res://scripts/tools/verify_skinned_lineages.gd -- --procedural-roster
& $godot --path $project --resolution 1600x900 --quit-after 900 -s res://scripts/tools/verify_valley_assets.gd -- "--out-dir=$qa/valley"
& $godot --path $project --quit-after 600 res://scenes/asset_showcase.tscn -- "--out-dir=$qa/showcase"

# 6. Command-zoom combat cues and matched battle frames
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_audio_system.gd -- --combat-cues "--out-dir=$qa/combat-cues"
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 900 -s res://scripts/tools/verify_audio_system.gd
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 1000 -s res://scripts/tools/verify_equipment_system.gd
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 1400 -s res://scripts/tools/verify_arena_trials.gd
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --disable-vsync --quit-after 650 -s res://scripts/tools/benchmark_campaign_frames.gd -- --scenario=battle --warmup=45 --samples=100

# 7. River Fish Weir placement, work, and damage stages
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 2350 -s res://scripts/tools/verify_river_fish_weir.gd -- "--out-dir=$qa/weir"
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 1100 -s res://scripts/tools/verify_valley_assets.gd -- "--out-dir=$qa/valley"
& $godot --path $project --rendering-method forward_plus --rendering-driver d3d12 --resolution 1280x720 --fixed-fps 60 --quit-after 1100 -s res://scripts/tools/verify_campaign_save.gd

# 8. Map fog appearance, options, scouting and reload at both interface scales
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 1400 -s res://scripts/tools/verify_map_fog.gd -- "--out-dir=$qa/fog-small"
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 1400 -s res://scripts/tools/verify_map_fog.gd -- --large-ui "--out-dir=$qa/fog-large"
```
