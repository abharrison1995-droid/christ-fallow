# Christ Fallow — Master Roadmap & Stabilization Plan

> Unified engineering, UI/UX, gameplay, and 3D asset roadmap following the [20 November 2026 refactor](../../REFACTOR.md) and [22 November 2026 second pass](REFACTOR_NOV_2026.md#second-extraction-pass-22-november-2026). The [agent guide](../../../AGENTS.md) maps the code, the [engineering handoff](../../HANDOFF.md) records the baseline, and the [performance review](../../PERFORMANCE.md) & [performance handover](PERFORMANCE_HANDOVER.md) track rendered and fixed-step stress scenarios.

## Current progress snapshot (27 November 2026)

### Shipped & verified
- **Overhaul.** Work is on the local `overhaul` branch, which starts from `pre-overhaul` (`2b29ca4`). O0 (`overhaul-o0`), O1, O2, O3 (`overhaul-o3`, Gate G2 approved), O13, and O4a (`overhaul-o4a`) are complete. O4b is accepted at `overhaul-o4b`, including trade, reload navigation and the final daily nomad hiring allowance. O5a–O5e (damage zones, wounds, ragdolls, posed NPC melee, Layout B chieftain combat, rendered combat feedback, and Arena controls) are implemented and verified; O5 remains open on the 30-versus-30 60 fps performance gate (204.58 ms median after streamed triangle colliders), retiring `--procedural-roster`, and the final O5 verification sweep. The sections below record the pre-overhaul game. [Overhaul plan](OVERHAUL_PLAN.md) · [O2 verification](../OVERHAUL_O0_O10.md#o2-navigation-and-movement-verification) · [Resume development](../../HANDOFF.md#resume-development)
- **Current checkpoint.** Phases 0–9, Refactor Pass 2, Phase 10A, the Phase 10B trials, and Phase 10C asset promotions are complete on local `main`. The 10C-4 Windows candidate is packaged and the clean-log release gate remains open. [Resume development](../../HANDOFF.md#resume-development)
- **Core Stone Age campaign loop**. Title and Awakening, six playable lineages, a 210 s Peace Buffer, the five-step Awakening Guide, Tribal Levels 1–12 and 12 perks (`K`), gathering, hunting, crafting, three gear tiers, religion, work schedules, training, Tribal Warhorn, diplomacy, conquest, and succession. The campaign writes `v4` JSON saves and accepts versions 1–4. The `overhaul` branch writes and loads Crown Ridges `v5` saves only (older versions and retired valleys are labelled incompatible).
- **Refactored runtime boundaries**: `CampaignSession` lifecycle ownership, `GameState` campaign rules, `DiplomacyConquestRules`, `CampaignSave`/`CampaignStorage`, `AwakeningGuide`, `PerkSystem`, `UnitStats`, `UnitAIRoutines`, `UnitCombatAI`, `BlessingEffects`, `WorldLayout`, `HUDPanels`, `FeatureDrawer` views, `UnitInspector`, `CampaignOverlays`, and `Preferences`.
- **Phase 0 stabilization (`Slices 0A`–`0E`, Completed 20 Nov 2026)**: Fixed conquest/wounded/pause lifecycle leaks (`0A`), wildlife defense/economy/Warhorn/tech-tier/bounds/combat parity (`0B`), save/load state isolation, cooldown/buff/timer persistence, live `KRAG_UL` HP scaling, and synchronous leader succession (`0C`), HUD focus/layout/diplomacy/radar/control polish (`0D`), and `DUAL_SHEATH`/GLB blueprint hologram/PSX material/trial rig alignment (`0E`). 
- **Phase 1 simulation performance & navigation (Completed 20 Nov 2026)**: `SpatialIndex` (XZ hash grid plus per-faction caches) replaced per-frame container scans, `ValleyNavigation` (`AStarGrid2D`) routes units around constructed buildings and across river fords, and `WorldLayout` now owns the river, ford, camera and scan constants. See [Phase 1](#phase-1-simulation-performance--navigation-foundation) for the benchmark table.
- **Phase 2A playable opening tutorial (Completed 20 Nov 2026)**: Single-source `AwakeningGuide.get_objective_target()`, 3D `TutorialBeacon` with proximity prompts (`[E] Recruit`, `[E] Harvest`, `[E] Help Build`), HUD step checklists and `Build`/`Colony` highlights, `BuildDrawer` recommendations, Valley Radar pulsing rings, and Sleeping Hut construction completion for Step 4.
- **Phase 2B skinned rig action clips & Crag-Born promotion (Completed 20 Nov 2026)**: Added `Attack`, `Work`, `Hit`, `Death`, and `Wounded` skeletal clips across `tribesman_base.glb` and `crag_born_{broad,braided,child}.glb`, replaced procedural fallback swaps with zero-swap shader hit-flash/death handling, and promoted Crag-Born Foragers and adult Spearmen to default-enabled (`--procedural-roster` opts out).
- **Phases 3 and 4.** New Game uses the Crown Ridges blockout and full-screen World Map. Settled tribes have named leaders, approach negotiation, truce, tribute, and succession. [Valley and map](#phase-3-larger-760760-m-valley--full-screen-world-map) · [Diplomacy](#phase-4-tribal-leaders-diplomacy--conquest-integration)
- **Phase 5: Taming, Crop Farming, Husbandry & Mounts** — completed 21 Nov 2026. See [Phase 5](#phase-5-taming-crop-farming-husbandry--mounts).
- **Phase 6 & Refactor Pass 2 (Completed 22 Nov 2026)**: Added [PerkSystem](../../../scripts/core/perk_system.gd), [PerksDrawer](../../../scripts/ui/drawers/perks_drawer.gd) (`K`), Lv.1–12 progression, building unlock gating, Nomad Villager hiring, Rank VI–VIII Barracks training, rival perk scaling, tutorial directional ground pointer & drawer action highlights, plus Pass 2 extractions (`UnitCombatAI`, `DiplomacyConquestRules`, `HUDPanels`).
- **First person and Phases 7–9.** First-person movement, combat, and inspection are stable across mounts and reload. Crafting and equipped gear, positional audio and adaptive music, and Blood-Pit Arena bouts passed the follow-up Forward+ audit. [First-person controls](#first-person-pov-stabilization) · [Audit](#first-person-and-phases-79-audit)
- **Phase 10A.** Rally Squad, Colony jobs and crop claims, command-zoom combat cues, River Fish Weir, and optional map fog are live. The current handoff records focused checks and renderer diagnostics by host and case. [Phase 10A](#slice-10a--gameplay--world-map-follow-ups) · [Verified baseline](HANDOFF_O11_O18.md#2-verified-baseline)

### Post-Overhaul Expansion Queue *(Proposed — Phases O17–O18, then O14–O16)*
- **Phase O17 — Opening & Feral Recruitment Overhaul *(Proposed — Prioritized after O12)*:** Solo exploration, manual gathering, base founding, and Lv. 1–2 progression before encountering non-fleeing roaming feral tribesmen recruitable via Food offering (% join chance) or combat subdue -> Healing Tent recovery -> RimWorld-style captive feeding & recruitment. [Opening Overhaul](OPENING_OVERHAUL.md)
- **Phase O18 — Tactical Combat Overhaul *(Proposed — Prioritized after O12)*:** Active NPC blocking/parrying & guard breaks, engagement-slot footwork & spacing, small stun/daze chances with anti-stunlock protection, and smarter ranged troop firing lanes/skirmishing within the 25 m fidelity radius. [Combat Overhaul](COMBAT_OVERHAUL.md)
- **Phase O14 — The Living Tribe *(Proposed)*:** Daily 6-band cycle, `02:00` exhaustion gating (no forced collapse), physical sleep & Daily Tribal Report (`O14A`), unified `ActivityRegistry` workforce & convincing occupational clips (`O14B`), `NPCNeeds`/`NPCBrain` (`O14C`), evening & idle relaxation animations/sparse relationships/`HousingSystem` bed slots (`O14D`), shared rival settlement simulation (`O14E`), and households/generations (`O14F`). [Living Tribe](LIVING_TRIBE.md)
- **Phase O15 — The Living Valley *(Proposed)*:** Prerequisite dynamic `FactionRegistry` & `SettlementRegistry` (`O15A-0`), conquest Disband/Selective Recruit/Ruins (`O15A`), autonomous vassals & production-based percentage tribute (`O15B`), loyalty & telegraphed rebellions (`O15C`), nomadic resettlement (`O15D`), rival politics (`O15E`), and post-victory endless sandbox (`O15F`). [Living Valley](LIVING_VALLEY.md)
- **Phase O16 — The Living Wilderness *(Deferred / Proposed)*:** Skittish wildlife & stealth hunting, passive grazing/retaliatory wildlife, ecological migration, predator territories, seasonal resources, and environmental hazards after `O14`–`O15` stabilize. [Simulation Architecture](SIMULATION_ARCHITECTURE.md) · [Verification Plan](VERIFICATION_PLAN.md)

### Production and staged 3D assets
- **Buildings**. Sixteen buildings use imported four-stage models, including the River Fish Weir and Blood-Pit Arena. Blueprints and placement ghosts use tinted intact stages. Standing-Stone Gate has separate pier collision and verified traversal. [Asset catalog](../../../tools/assets/CATALOG.md#live-assets-by-type)
- **Characters & gear**. All seven lineages have six skinned bodies. Fourteen shared kits cover warriors, adult workforce, leaders, and nomads. Farmers reuse the Forager kit. `--procedural-roster` switches the roster to procedural models. `--skinned-tribesman-trial` enables the base skinned rig for the player leader. [Asset catalog](../../../tools/assets/CATALOG.md#skinned-lineage-bodies-and-gear)
- **Environment & wildlife**. Six scenery props and ten wildlife species use imported models. Crown Ridges has Antler Beacons, a one-use Obsidian Cache, and Embercrest. Sandjaw appears in Tier V of the Blood-Pit Arena. [Asset catalog](../../../tools/assets/CATALOG.md#valley-scenery-and-wildlife)
- **Release packaging.** Windows x64 RC1 exports `ChristFallow.exe` with a separate pack file. [Candidate and verification](#10c-4-windows-release-candidate)

### Key architectural & hygiene bottlenecks
- **Navigation**. The active layout defines river crossings and common scan distances. `HumanUnit` steering uses cached paths beyond 6 m, for explicit path-follow requests, or when a gate obstructs the direct line. The Guard Base trial reproduced stalls against friendly units and kept the existing steering after timing gains failed to repeat. [Valley navigation](../../../scripts/core/valley_navigation.gd) · [Guard Base trial](../PERFORMANCE_PRE_O11.md#10b-1-lateral-guard-base-approach)
- **Repo hygiene**. Keep editor caches, launch artifacts, and test outputs local. Run the project through `project.godot`.

---

## Phase 0: Mechanics, UI & Asset Stabilization (Bug-Fix Plan)

> **Status: Completed (20 Nov 2026)** — Slices `0A`–`0E` are implemented and verified. ([Phase 1](#phase-1-simulation-performance--navigation-foundation) and [Slices 2A–2B](#phase-2-playable-opening-tutorial--asset-rig-promotion) are also complete.)

The symptoms and proposed fixes in this section describe the original stabilization record. Source links point to the current owners after later refactors.

### Slice 0A — Campaign Lifecycle, Conquest, Wounded Softlocks & Pause Guards

> **Completed (20 Nov 2026)**

1. **RAZE conquest spares living enemy leader (`High`)** — [DiplomacyConquestRules](../../../scripts/core/diplomacy_conquest_rules.gd) (`resolve_conquest`).
   - *Root cause*: `if not u.is_leader: u.queue_free()` spares the enemy leader after `RAZE`, leaving an undefeated-acting leader on a defeated faction.
   - *Fix*: Free all `survivor_units` when `RAZE` is chosen.
2. **Conquest softlock when non-allied AI, Cavemen, or Wildlife eliminate a rival (`High`)** — [DiplomacyConquestRules](../../../scripts/core/diplomacy_conquest_rules.gd) (`trigger_conquest_if_eligible`, `check_victory_conditions`).
   - *Root cause*: Non-player / non-allied attackers return early from `trigger_conquest_if_eligible()`, leaving a wiped rival with `is_defeated == false` so `check_victory_conditions()` never completes.
   - *Fix*: Mark eliminated rivals defeated when their Campfire/Totem and Leader (or all living units/buildings) are destroyed by third parties, and re-run `check_victory_conditions()`.
3. **Wounded `being_rescued` permanent limbo & defeat softlock (`High`)** — [player_controller.gd](../../../scripts/entities/player_controller.gd), [unit_ai_routines.gd](../../../scripts/entities/unit_ai_routines.gd), [human_unit.gd](../../../scripts/entities/human_unit.gd), [game_state.gd](../../../scripts/core/game_state.gd).
   - *Root cause*: Field aid without a Shaman Shack sets `being_rescued = true` permanently, Shamans claim `being_rescued = true` before arriving and never clear it if interrupted, and `found_rebel_faction(self)` does not re-check defeat while `wounded_player_units > 0` blocks defeat.
   - *Fix*: Only mark `being_rescued` via an active rescuer/lease (never permanently without a shack), clear stale claims when the Shaman stops rescuing, and call `GameState.check_victory_conditions()` after defection.
4. **Post-game-over & paused simulation leaks (`High`)** — [human_unit.gd](../../../scripts/entities/human_unit.gd), [building_entity.gd](../../../scripts/entities/building_entity.gd), [wildlife_entity.gd](../../../scripts/entities/wildlife_entity.gd), [player_controller.gd](../../../scripts/entities/player_controller.gd).
   - *Root cause*: Entities omit `GameState.campaign_finished` checks, `BuildingEntity` ticks `_sink_timer` before the pause check, and `PlayerController` ticks `_blessing_cd`/`_dash_cd`/`_javelin_cd`/`_attack_cd`/`_harvest_cd` while paused or finished.
   - *Fix*: Guard all entity `_physics_process` logic (including rubble sinking) and `PlayerController` cooldown ticks with `not GameState.game_active or GameState.is_paused or GameState.campaign_finished`.
5. **`promote_to_player_leader()` missing ring, armor & state cleanup (`Medium`)** — [human_unit.gd](../../../scripts/entities/human_unit.gd).
   - *Root cause*: Promoted successor lacks `_selection_ring` (only built in `_create_hp_bar` at spawn), keeps unarmored civilian `has_armor`, and does not clear `is_raiding`.
   - *Fix*: Ensure `_selection_ring` is created, grant leader gear/armor, and clear `is_raiding` / `_retreating_to_heal`.
6. **Stale `camp_position` if original Campfire is destroyed (`Medium`)** — [player_controller.gd](../../../scripts/entities/player_controller.gd), [building_entity.gd](../../../scripts/entities/building_entity.gd).
   - *Root cause*: `factions[0]["camp_position"]` is only written while `not is_founded`, never refreshed when a replacement Campfire is built after the first is destroyed.
   - *Fix*: Update `camp_position` when a new `CAMPFIRE` completes if no prior living Campfire exists.

**Verification criteria (0A)**: Extend `verify_campaign_save.gd` / a `SceneTree` probe to verify: (a) `RAZE` frees the enemy leader; (b) third-party rival wipe marks `is_defeated` and allows victory; (c) field-aided wounded units still defect and trigger defeat if no healthy units remain; (d) entity AI, rubble sinking, and `PlayerController` cooldowns freeze when paused or `campaign_finished`.

### Slice 0B — Combat, AI Schedules, Economy & World Bounds

> **Completed (20 Nov 2026)**

1. **Warriors & Watchtowers ignore hostile Wildlife (`High`)** — [human_unit.gd](../../../scripts/entities/human_unit.gd), [unit_ai_routines.gd](../../../scripts/entities/unit_ai_routines.gd), [building_entity.gd](../../../scripts/entities/building_entity.gd).
   - *Fix*: Fall back to `find_nearest_hostile_wildlife` in warrior target acquisition and scan hostile wildlife in Watchtower `_find_nearest_hostile()`.
2. **Stoneknappers lock onto Stone or Flint forever (`High`)** — [unit_ai_routines.gd](../../../scripts/entities/unit_ai_routines.gd).
   - *Fix*: Alternate `FLINT` vs `STONE` target selection by unit parity or lowest faction resource stockpile, or clear `_target_node` after drop-off.
3. **Warhorn arms children & gives militia Archers melee range (`High`)** — [human_unit.gd](../../../scripts/entities/human_unit.gd), [unit_stats.gd](../../../scripts/entities/unit_stats.gd).
   - *Fix*: Guard `_get_class_key()`, `_refresh_gear_visual()`, and `_process_tribal_ai()` with `not is_child`, and keep Warhorn militia stats aligned with their visual/weapon class (or enforce `SPEARMAN` militia).
4. **Tech Tier upgrade grants free gear tiers to living units (`High`)** — [faction_controller.gd](../../../scripts/systems/faction_controller.gd), [human_unit.gd](../../../scripts/entities/human_unit.gd).
   - *Fix*: Advance `fdata["tech_tier"]` for future crafts and let `try_equip_from_stockpile()` upgrade existing units when weapons/armor are actually crafted (optionally keeping Leader auto-scaled).
5. **AI & Wildlife walk off `380×380 m` world edge (`High`)** — [human_unit.gd](../../../scripts/entities/human_unit.gd), [wildlife_entity.gd](../../../scripts/entities/wildlife_entity.gd), [world_generator.gd](../../../scripts/systems/world_generator.gd).
   - *Fix*: Clamp `HumanUnit` and `WildlifeEntity` XZ positions inside `Layout` bounds or add perimeter rim colliders.
6. **Civilians attack post-truce targets; `ANCESTRAL_STONE` discount leaks (`Medium`)** — [unit_ai_routines.gd](../../../scripts/entities/unit_ai_routines.gd), [game_state.gd](../../../scripts/core/game_state.gd).
   - *Fix*: Re-check `GameState.is_hostile()` on `_self_defense_target` before punching; scope `ANCESTRAL_STONE` `-20%` wood/stone discount to building placement only.
7. **Projectile vertical `look_at` error & low-FPS tunneling (`Medium`)** — [projectile_3d.gd](../../../scripts/entities/projectile_3d.gd).
   - *Fix*: Guard `look_at` against near-vertical velocity vectors and perform swept segment checks from `prev_pos` to `next_pos`.
8. **Combat/economy formula & propagation mismatches (`Medium`–`Low`)**:
   - Leader javelin scales off melee `attack_damage` instead of `ranged_attack_damage` ([player_controller.gd](../../../scripts/entities/player_controller.gd)) — decide explicitly per [OVERHAUL.md](../../../tools/assets/OVERHAUL.md#proposed-damage-review).
   - `FORAGER_LODGE` omits Hunter animal yields ([wildlife_entity.gd](../../../scripts/entities/wildlife_entity.gd)); `_try_hunter_work` hardcodes `18.0` arrow damage ([unit_ai_routines.gd](../../../scripts/entities/unit_ai_routines.gd)).
   - `VALK_TOR` omits spear knockback bonus ([human_unit.gd](../../../scripts/entities/human_unit.gd)) and `aoe_damage` takes first 5 in tree order instead of nearest 5 ([blessing_effects.gd](../../../scripts/systems/blessing_effects.gd)).
   - `toggle_fire_at_will()` missed newly assigned warriors and `CHARGE`/`GUARD_BASE`. `preach_religion()` skipped stat recalculation for converted rivals. [Combat commands](../../../scripts/systems/combat_command_system.gd)
   - `Campfire` aura heals 24/7 and stacks across multiple campfires ([building_entity.gd](../../../scripts/entities/building_entity.gd)).
   - Crafting hardcodes `3.2 s` ignoring `CRAFT_RECIPES[k]["craft_time"]` and builders/shamans/trainees always pick building index `[0]` instead of nearest ([unit_ai_routines.gd](../../../scripts/entities/unit_ai_routines.gd)); warriors skip Dusk/Night eat & sleep routines ([human_unit.gd](../../../scripts/entities/human_unit.gd)); Cavemen march exclusively on player camp ([human_unit.gd](../../../scripts/entities/human_unit.gd)).

**Verification criteria (0B)**: Extend fixed-input combat/economy checks in `verify_campaign_save.gd` (or a dedicated simulation probe) for Watchtower/warrior wildlife defense, Stoneknapper Flint+Stone balance, Warhorn child exclusion, tech-tier stockpile consumption, and XZ boundary clamping.

### Slice 0C — Save/Load Fidelity & State Isolation

> **Completed (20 Nov 2026)**

1. **Unserialized / un-reset cooldowns, buffs, carry & AI timers (`Medium`)** — [player_controller.gd](../../../scripts/entities/player_controller.gd), [human_unit.gd](../../../scripts/entities/human_unit.gd), [faction_controller.gd](../../../scripts/systems/faction_controller.gd).
   - *Fix*: Reset `PlayerController` cooldowns on `setup()`/`attach_leader()`, serialize remaining unit/faction/player cooldowns and daily flags (`_dusk_eaten_today`, `_night_morale_today`, `_buff_*`, `_carry_*`), and validate in [campaign_save.gd](../../../scripts/core/campaign_save.gd).
2. **Legacy `v1`/`v2` in-session reload wildlife leak (`Medium`)** — [world_generator.gd](../../../scripts/systems/world_generator.gd).
   - *Root cause*: `wildlife_container` is not cleared on in-session load when `save` lacks `"wildlife"`.
   - *Fix*: Clear and respawn baseline wildlife (or require explicit snapshot handling) consistently without leaking previous-session animals.
3. **Building `hp` clamp & live `KRAG_UL` max HP update (`Medium`)** — [building_entity.gd](../../../scripts/entities/building_entity.gd), [game_state.gd](../../../scripts/core/game_state.gd).
   - *Fix*: Update existing building `max_hp` (and scale `hp`) on `select_player_patron()`, and clamp restored `hp <= max_hp`.
4. **1-frame leaderless save window during succession (`Medium`)** — [human_unit.gd](../../../scripts/entities/human_unit.gd).
   - *Fix*: Guard or finalize succession synchronously / handle `player_leader_id`-less mid-succession recovery cleanly on load.
5. **Expand `verify_campaign_save.gd` coverage (`Medium`)**: Assert rubble exclusion (`damage_stage == 3`), multi-faction + faction-6 `pending_conquests`, `captured_cavemen`, `craft_queue`, `blessing_cooldown`, wounded/healing/revolting units, mismatched `player_leader_id`, and `PatronGod`/`Tenet` + `AwakeningGuide` steps `1/2/4/skip`.

**Verification criteria (0C)**: `verify_campaign_save.gd` passes with all new assertions and `0` script errors across `v1`/`v2`/`v3` fixtures and in-session reloads.

### Slice 0D — UI Focus, Layout, Controls & Visual Accuracy

> **Completed (20 Nov 2026)**

1. **Persistent HUD & Inspector controls steal `Space` (Dodge) & `Arrows` (`High`)** — [hud_controller.gd](../../../scripts/ui/hud_controller.gd), [unit_inspector.gd](../../../scripts/ui/unit_inspector.gd).
   - *Fix*: Call `release_focus()` on HUD/inspector click handlers while preserving `FOCUS_ALL` for keyboard navigation.
2. **`DiplomacyDrawer` opinion breakdown mismatch, stale `_selected_faction` & double refresh (`High`/`Medium`)** — [Diplomacy drawer](../../../scripts/ui/drawers/diplomacy_drawer.gd) · [Diplomacy rules](../../../scripts/core/diplomacy_conquest_rules.gd).
   - *Fix*: Share an opinion-breakdown helper from `GameState` (including `PEACEFUL_OFFERING` `+15` and state clamps), reset/validate `_selected_faction` across reloads, remove redundant `refresh()` calls, and add inline ally-raid target feedback.
3. **`_drawer_panel` overlaps `_minimap_panel` & `_squad_bar` at `ui_scale = 1.1` (`High`)** — [hud_controller.gd](../../../scripts/ui/hud_controller.gd).
   - *Fix*: Compute `_drawer_panel` horizontal and bottom offsets dynamically in `_align_upper_hud()` clear of `_minimap_panel` and `_squad_bar`.
4. **`HUDController._input` intercepts `Esc` before open `OptionButton` popups (`Medium`)** — [hud_controller.gd](../../../scripts/ui/hud_controller.gd).
   - *Fix*: Check for active popup menus (or move non-overlay `Esc` handling to `_unhandled_key_input()`).
5. **`BuildDrawer` unbuffed costs/HP & procedural-only preview (`Medium`/`Low`)** — [build_drawer.gd](../../../scripts/ui/drawers/build_drawer.gd).
   - *Fix*: Display effective `ANCESTRAL_STONE` cost & `KRAG_UL` HP and preview `Stage_Intact` from `build_building_stages()`.
6. **`ColonyDrawer` Crafting tab stale `captured_cavemen` / `CRAFTING_PIT` (`Medium`)** — [colony_drawer.gd](../../../scripts/ui/drawers/colony_drawer.gd).
   - *Fix*: Include `captured_cavemen`, `tech_tier`, and `has_building(0, "CRAFTING_PIT", true)` in Crafting live refresh.
7. **`_raid_panel` overlap/z-order & `UnitInspector` wildlife-cleave hijack (`Medium`)** — [hud_controller.gd](../../../scripts/ui/hud_controller.gd), [player_controller.gd](../../../scripts/entities/player_controller.gd).
   - *Fix*: Reorder `_raid_panel` above `_drawer_panel` and clear of `_build_banner`; check `wildlife_container` in `_try_inspect_clicked_unit()`'s nearby-combat guard.
8. **Silent `F10` pause failure & wheel zoom over non-scroll HUD (`Medium`)** — [hud_controller.gd](../../../scripts/ui/hud_controller.gd), [player_controller.gd](../../../scripts/entities/player_controller.gd).
   - *Fix*: Surface `F10` errors through `CampaignOverlays.set_pause_status()` when pause is visible and block wheel zoom over the HUD.
9. **Mirrored Valley Radar river & missing Controls entries (`Low`)** — [Valley Radar](../../../scripts/ui/minimap_widget.gd) · [Shared geography](../../../scripts/core/world_layout.gd) · [Settings](../../../scripts/ui/settings_screen.gd).
   - *Fix*: Align the radar river with terrain. Both now read the active layout's `river_start()` and `river_end()`. Settings lists inspect, continuous build, and the build-mode restriction on `R`.
10. **Expand `verify_campaign_ui.gd` coverage**: Add assertions for `Space` Dodge after HUD button clicks, `M`/`H`/`F5`/`1–6`/`F1–F6`/`Q`/`F`/`RMB` parity, `UnitInspector`, Colony `Workforce` & `Crafting`, `DiplomacyDrawer` faction-6 & opinion breakdown, `Event Log +/-`, `Pause -> Settings`, `Defeat`, and non-overlap geometry bounds at `1600×900 --large-ui`.

**Verification criteria (0D)**: `verify_campaign_ui.gd` passes at `1280×720`, `1600×900 --large-ui`, and `1920×810 --large-ui` with zero overlap failures and zero script errors.

### Slice 0E — 3D Asset Pipeline & Trial Rig Parity

> **Completed (20 Nov 2026)**

1. **Missing `DUAL_SHEATH` back gear (`Medium`)** — [game_data.gd](../../../scripts/core/game_data.gd), [human_mesh_builder.gd](../../../scripts/core/human_mesh_builder.gd).
   - *Fix*: Add `"DUAL_SHEATH"` mesh geometry to `_build_class_kit()` for `KNIFE_RAIDER`.
2. **Blueprint / ghost GLB parity (`Medium`)** — [world_mesh_builder.gd](../../../scripts/core/world_mesh_builder.gd), [player_controller.gd](../../../scripts/entities/player_controller.gd).
   - *Fix*: Clone/tint `Stage_Intact` when an imported `*_stages.glb` exists so blueprints and placement ghosts match finished `SLEEPING_HUT` and `PALISADE_WALL` dimensions.
3. **Scenery & wildlife GLBs bypass PSX material rules (`Low`)** — [world_mesh_builder.gd](../../../scripts/core/world_mesh_builder.gd).
   - *Fix*: Enforce `TEXTURE_FILTER_NEAREST` and `SPECULAR_DISABLED` on imported scenery and wildlife materials.
4. **`SkinnedTribesmanTrial` vs `CragBornTrial` shader/material parity (`Medium`)** — [skinned_tribesman_trial.gd](../../../scripts/entities/skinned_tribesman_trial.gd), [crag_born_trial.gd](../../../scripts/entities/crag_born_trial.gd), [human_unit.gd](../../../scripts/entities/human_unit.gd), [psx_unit_skinned.gdshader](../../../scripts/shaders/psx_unit_skinned.gdshader).
   - *Fix*: Align snap parameters and PSX preference handling, map material slots to matching gritty textures, use consistent snapping on the trial spear, and retain the Forager kit during militia activation.
5. **Showcase & verifier hygiene (`Low`)** — [asset_showcase.gd](../../../scripts/tools/asset_showcase.gd), [verify_crag_born.gd](../../../scripts/tools/verify_crag_born.gd).
   - *Fix*: Remove hardcoded personal UUID default path, add `remove_child(c)` before `queue_free()` in `_clear_stage()`, and replace positional `get_child(2)` lookup with a named or metadata lookup.

**Verification criteria (0E)**: `verify_glb_assets.gd --require-gameplay-rig`, `verify_crag_born.gd` with the default and `--check-default-roster` paths, `verify_valley_assets.gd`, and `asset_showcase.tscn` (7 PNGs) pass in Forward+ with clean logs.

---

## Phase 1: Simulation Performance & Navigation Foundation

> **Completed 20 Nov 2026.** This work provided the navigation foundation for the [expanded valley and map](FUTURE.md#larger-valley-and-accessible-world-map).

### Delivered
1. **Spatial index & cached rosters** — [spatial_index.gd](../../../scripts/core/spatial_index.gd): `20 m` XZ hash grid for units, wildlife and buildings plus per-faction unit/building/leader caches. Entities register in `setup()`, update their cell each physics frame (dictionary writes only when the cell changes) and unregister on death, destruction or `_exit_tree`. `faction_id` and `is_leader` setters on `HumanUnit` (and `faction_id` on `BuildingEntity`) keep the caches correct. `GameState.get_faction_units/get_faction_buildings/get_faction_leader` read the index and fall back to container scans while it is empty. `GameState.rebuild_spatial_systems()` runs after `populate_new_world()` and `restore_from_save()`; `end_campaign()` and world clears empty it.
2. **Staggered scans** — `HumanUnit` caches enemy/wildlife/building scan results with `0.18–0.28 s` jitter, `WildlifeEntity` and Watchtowers scan on the same cadence, idle units and animals skip `move_and_slide()`, and `Projectile3D` queries the index around the swept segment.
3. **WorldLayout parameterization** — [world_layout.gd](../../../scripts/core/world_layout.gd) holds `RIVER_*`, `RIVER_FORD_*`, `river_crossings()`, `CAMERA_FAR`, `CAMERA_RAY_LENGTH`, `MOUNTAIN_RIM_RADIUS`, `SCATTER_HALF_EXTENT`, `REBEL_CAMP_CLAMP` and `SCAN_RANGE_*`; `world_generator.gd`, `player_controller.gd`, `game_state.gd`, `minimap_widget.gd`, `human_unit.gd` and `unit_ai_routines.gd` use them.
4. **Navigation & river fords** — [valley_navigation.gd](../../../scripts/core/valley_navigation.gd): `AStarGrid2D` (`4 m` cells, diagonals only without obstacles) with a line-of-sight fast path. Deep river cells are solid except at `3` ford crossings. Constructed buildings register ref-counted obstacle cells and clear them at rubble or free. `HumanUnit._steer_toward()` follows cached paths (repath every `~0.5 s` or when the target moves `> 4 m`). The generator builds flat stone-and-log fords and the minimap marks them.
5. **Verification** — [verify_phase1_nav.gd](../../../scripts/tools/verify_phase1_nav.gd) and [benchmark_simulation.gd](../../../scripts/tools/benchmark_simulation.gd).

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

- **Single-source objective targeting** ([awakening_guide.gd](../../../scripts/core/awakening_guide.gd)): Added `AwakeningGuide.get_objective_target(state)` and `find_pending_building()`, and updated Step 4 to guide placing and finishing a constructed `SLEEPING_HUT`.
- **3D beacon & world prompts** ([tutorial_beacon.gd](../../../scripts/core/tutorial_beacon.gd), [player_controller.gd](../../../scripts/entities/player_controller.gd)): Added unshaded ground ring + bobbing diamond/chevron marker with proximity `[E] Recruit`, `[E] Harvest`, and `[E] Help Build` prompts, respecting `reduced_motion` and hiding on pause/skip/completion.
- **HUD, Build & Radar guidance** ([hud_controller.gd](../../../scripts/ui/hud_controller.gd), [build_drawer.gd](../../../scripts/ui/drawers/build_drawer.gd), [minimap_widget.gd](../../../scripts/ui/minimap_widget.gd)): Added compact `[x]`/`[ ]` step checklists, gold `Build [B]` / `Colony [C]` button highlights, `RECOMMENDED` building tag + auto-select (`CAMPFIRE` on Step 2, `SLEEPING_HUT` on Step 4), and pulsing golden Valley Radar objective rings.
- **Verification**: [verify_opening_tutorial.gd](../../../scripts/tools/verify_opening_tutorial.gd) and [verify_campaign_save.gd](../../../scripts/tools/verify_campaign_save.gd) passed under Forward+ with mid-tutorial save/load, once-only reward, and `Skip` + Peace Buffer assertions.

### Slice 2B — Skinned Rig Action Clips & Crag-Born Rig Promotion

> **Completed (20 Nov 2026)**

- **Skeletal action clips** ([generate_tribesman_rig.py](../../../tools/assets/generate_tribesman_rig.py), [generate_crag_born.py](../../../tools/assets/generate_crag_born.py)): Added `Work`, `Wounded`, `Attack`, `Hit`, and `Death` clips alongside `Idle`, `Walk`, `GuardIdle`, and `GuardWalk` across `tribesman_base.glb` and `crag_born_{broad,braided,child}.glb`.
- **Zero-swap animation & shader hit flash** ([skinned_tribesman_trial.gd](../../../scripts/entities/skinned_tribesman_trial.gd), [human_unit.gd](../../../scripts/entities/human_unit.gd)): Kept `_skinned_trial` visible across all states (idle, walk, work, attack, hit, hit-flash, wounded, and death) without swapping back to procedural blocks.
- **Default Crag-Born promotion** ([crag_born_trial.gd](../../../scripts/entities/crag_born_trial.gd)): Promoted `CragBornTrial.enabled()` to `true` by default for Crag-Born Foragers and adult Spearmen outside the leader slot, with `--procedural-roster` opt-out (`--crag-born-trial` retained as a compatibility no-op).
- **Verification**: [verify_glb_assets.gd](../../../scripts/tools/verify_glb_assets.gd) (`--require-gameplay-rig`) and [verify_crag_born.gd](../../../scripts/tools/verify_crag_born.gd) (default promoted, `--check-default-roster`, and `--procedural-roster` opt-out) passed under Forward+.

### Slice 2C — Pass 3–5 Expansion Assets & Damage Review

> **Completed 21 Nov 2026**. [Asset rollout](../../../tools/assets/OVERHAUL.md#asset-rollout) · [Handoff](../HANDOFF_PRE_O11.md#track-a--slice-2c-pass-35-expansion-assets--damage-review)

- **Slice 2C-1 (Lineage scale extremes), completed 21 Nov 2026.** Six Goliath and Swift-Kin GLBs share the 17-bone Crag-Born rig, nine clips, and role kits. The shared loader applies lineage and age scale, including gear and corpse height. Verified live spawn, work and combat playback, save/load, gear fit and scale, and the roster opt-out. [Forward+ lineage verifier](../../../scripts/tools/verify_skinned_lineages.gd)
- **Slice 2C-2 (Buildings, wildlife & damage review), completed 21 Nov 2026.** Reed Granary and Ridge Signal Tower have four-stage models and matching colliders. Tower arrows use the active deck marker. New campaigns include a Slateback Boar with eight armor and a Reedjaw with a dodgeable bite. The campaign verifier locks down cleave, ranged, unarmed, Brute, and blessing damage. The later asset rollout promoted Standing-Stone Gate after traversal checks at all eight rotations. [Damage cases](../../../scripts/tools/verify_campaign_save.gd) · [Forward+ asset checks](../../../scripts/tools/verify_valley_assets.gd) · [Gate review](../../../tools/assets/README.md#standing-stone-gate)

---

## Phase 3: Larger 760×760 m Valley & Full-Screen World Map

> **Completed 21 Nov 2026.** [Gameplay design](FUTURE.md#larger-valley-and-accessible-world-map) · [Handoff](../HANDOFF_PRE_O11.md#track-b--phase-3-larger-760760-m-valley--full-screen-world-map)

- **Slice 3A (Expanded layout & `v4` saves), completed 21 Nov 2026.** New Game uses `valley_expanded_760`, with five fords, at least 170 m between settled starting camps, a 62 m growth radius, and a 190×190 navigation grid. Layout-specific rivers, cave sites, camps, wildlife territories, and bounds are shared across terrain, movement, camera, and radar. `v4` stores the layout ID, and prior versions restore `valley_classic_380` with their saved coordinates. [Layout data](../../../scripts/core/world_layout.gd) · [Recorded baseline](../PERFORMANCE_PRE_O11.md#o0-legacy-baseline)
- **Slice 3B (Full-screen World Map), completed 21 Nov 2026.** Open with `M` or a Valley Radar click, pan with right mouse, zoom with the wheel, and left-click for a waypoint. `Tab` still opens Tribal Command. Verified all three UI sizes, input capture, layout projection, and waypoint placement. [World Map overlay](../../../scripts/ui/world_map_overlay.gd) · [UI verifier](../../../scripts/tools/verify_campaign_ui.gd)

### Slice 3A benchmark

Seed `17394`, 1280×720, Godot Forward+, Intel UHD 620, isolated `APPDATA`. The developed settlement has 91 units and 54 buildings. All scenarios had matching unit and building counts in the final layout pair.

| Scenario | Pre-expansion checkpoint physics median | Final classic median | Expanded median |
| --- | ---: | ---: | ---: |
| Opening | 25.016 ms | 27.027 ms | 23.560 ms |
| Developed settlement | 65.336 ms | 43.979 ms | 46.899 ms |
| Raid | 67.547 ms | 51.360 ms | 48.617 ms |

Both layouts completed 40/40 ford routes. Median query time was 0.123 ms in classic and 0.085 ms in expanded. Short physics samples showed intermittent tail spikes. Units now reuse their paths while progressing and replan when their target moves, a building changes the grid, or their movement stalls. Wider starting building spacing keeps expanded rival camps connected to the valley. [Benchmark](../../../scripts/tools/benchmark_simulation.gd) · [Recorded baseline](../PERFORMANCE_PRE_O11.md#o0-legacy-baseline)

---

## Phase 4: Tribal Leaders, Diplomacy & Conquest Integration

> **Completed 21 Nov 2026.** [Diplomacy plan](FUTURE.md#tribal-leaders-and-diplomacy) · [Handoff](../HANDOFF_PRE_O11.md#track-c--phase-4-tribal-leaders-diplomacy--conquest-integration)

- Settled leaders have distinct nameplates. Approach with `E` to open the live representative’s Diplomacy card. Peace blocks strikes, raids and declarations through two day changes. Tributaries send up to eight Food and three Flint from their stock each day. Third-party kills can trigger succession, and unresolved player conquest choices persist through reload. [Campaign rules](../../../scripts/core/game_state.gd) · [Diplomacy verifier](../../../scripts/tools/verify_diplomacy_leaders.gd)

---

## Phase 5: Taming, Crop Farming, Husbandry & Mounts

> **Completed 21 Nov 2026.** [Player flow](FUTURE.md#taming-farming-and-mounts) · [Handoff](../HANDOFF_PRE_O11.md#track-d--phase-5-taming-crop-farming-husbandry--mounts)

- Crop Fields support planting, tending, ripening, harvesting, and delivery to storage by Farmers. Animal Pens accept tamed Deer, Tusked Boars, and Woolly Mammoths, feed them from the faction stockpile, and breed juveniles when there is room. The Colony drawer shows field and herd progress and offers surplus harvest. [Economy rules](../../../scripts/core/farming_rules.gd) · [Colony drawer](../../../scripts/ui/drawers/colony_drawer.gd)
- The leader uses `E` to tame, mount a trained adult, and dismount. Woolly Mammoths, Tusked Boars, and Deer have distinct movement speeds and riding poses. `v4` saves retain crops, pen and wildlife state, and the rider link. The farming probe exercises all three mounts and checks that an invalid rider leaves the live campaign intact. [Campaign validator](../../../scripts/core/campaign_save.gd) · [Forward+ verifier](../../../scripts/tools/verify_farming_taming.gd)

---

## Phase 6: Tribal Level, Perks & Skills System & Opening Tutorial Polish (Completed 22 Nov 2026)

> **Completed 22 Nov 2026.** [Future work](FUTURE.md#tribal-leveling-perks-and-skills) · [Handoff](../HANDOFF_PRE_O11.md#track-e--phase-6-tribal-level-perks--skills-system--tutorial-polish) · [Refactor Pass 2](REFACTOR_NOV_2026.md#second-extraction-pass-22-november-2026)

- **Tribal Leveling & Perks (`K`)** ([perk_system.gd](../../../scripts/core/perk_system.gd), [perks_drawer.gd](../../../scripts/ui/drawers/perks_drawer.gd), [game_state.gd](../../../scripts/core/game_state.gd)): Tribes earn XP from recruiting, constructing buildings, drop-offs, crafting, hunting, taming, tech-tier upgrades, and alliances across `Lv.1..12` (`xp_for_next_level = 80 + (lvl - 1) * 55`). Level-ups grant `+1` Skill Point and heal the faction leader `+30 HP`. `PerksDrawer` exposes 12 perks across 3 branches (*Masonry & Settlement*, *Chieftain & Lineage Might*, *Kinship & Warband Mastery*). At Lv.1 with 0 perks, all multipliers are `1.0`, preserving legacy saves and baseline unit tests.
- **Unlock Gating, Nomad Hiring, Training & Rival Scaling** ([build_drawer.gd](../../../scripts/ui/drawers/build_drawer.gd), [colony_drawer.gd](../../../scripts/ui/drawers/colony_drawer.gd), [faction_controller.gd](../../../scripts/systems/faction_controller.gd), [unit_ai_routines.gd](../../../scripts/entities/unit_ai_routines.gd)): `BuildDrawer` and rival AI enforce `BUILDING_UNLOCK_RULES` (`STORAGE_PIT`, `CROP_FIELD`, `BARRACKS`, `SHAMAN_SHACK`, `STANDING_STONE_GATE`, `ANIMAL_PEN`, `WATCHTOWER`) while `PlayerController.enter_build_mode()` stays directly callable by low-level tests. *Call of the Hearth* unlocks `Hire Nomad Villager` in `ColonyDrawer` and raises the max population cap (`32 -> 40/48/56`). *Barracks Drillmasters* raises max training rank past V to VI/VII/VIII and lets idle Warriors spar at Barracks; *Battle-Hardened Veterans* awards Training XP on live strikes and auto-equips stockpile gear. Settled rival tribes earn XP and auto-spend Skill Points via personality priority tables.
- **Opening Tutorial Polish** ([tutorial_beacon.gd](../../../scripts/core/tutorial_beacon.gd), [awakening_guide.gd](../../../scripts/core/awakening_guide.gd), [build_drawer.gd](../../../scripts/ui/drawers/build_drawer.gd), [colony_drawer.gd](../../../scripts/ui/drawers/colony_drawer.gd)): Added the 3D directional ground pointer (`_leader_pointer`, visible beyond `3.2 m`), `[LMB] Place Here` build-mode proximity prompt (Steps 2 & 4 within `8.0 m`), gold `Place` button highlight in `BuildDrawer`, and Step 3 `Builder / Crafter` role dropdown & Workforce `+` button highlights in `ColonyDrawer`.
- **Codebase Refactor Pass 2** ([unit_combat_ai.gd](../../../scripts/entities/unit_combat_ai.gd), [diplomacy_conquest_rules.gd](../../../scripts/core/diplomacy_conquest_rules.gd), [hud_panels.gd](../../../scripts/ui/hud_panels.gd)): Extracted combat/AI decision logic from `human_unit.gd`, diplomacy/tribute/rebel/succession/conquest/victory rules from `game_state.gd`, and HUD panel building/live updates from `hud_controller.gd` into preloaded static helper modules without `class_name`, keeping thin forwarding wrappers and 100% API/test compatibility.
- **Verification**: [verify_perks_leveling.gd](../../../scripts/tools/verify_perks_leveling.gd) and [verify_opening_tutorial.gd](../../../scripts/tools/verify_opening_tutorial.gd) verify progression, unlocks, hiring, training, rival perks, save/load, pointer, and drawer highlights.

---

## First-person POV stabilization

First-person POV landed on `main` in `328f7e8`. [Controls](../../../README.md#controls) · [POV verifier](../../../scripts/tools/verify_first_person_pov.gd)

| Work | Acceptance criteria | Status |
| --- | --- | --- |
| Align combat and inspection to the reticle | At −65° and +70°, cleave and javelin reach targets along the look direction. A hostile in the swing takes precedence over inspection. | Implemented and verified |
| Stabilize camera, meshes, and mount transitions | Succession and in-campaign loads retain POV. Continue and New Game begin in third person. Body shadows, accessories, and rider health bars restore correctly. | Implemented and verified |
| Settle the idle pose and maintain floor contact | Stationary knockback, support removal, and Reduced Motion recover correctly. First-person mesh caches are built on demand. | Implemented and verified |
| Block POV input under panels | Drawers, World Map, Pause, and Conquest block world actions and hide the reticle. Closing the panel restores the reticle immediately. | Implemented and verified |
| Cancel a world right-click when a HUD panel takes input | Press RMB in the world, open and close Build, World Map, or Pause in the same frame, and release RMB. The interrupted press produces no throw. | Implemented and verified |
| Update the mount prompt with rider state | `E` immediately swaps the blessing hint for the mount name and dismount control. Dismount or mount death immediately brings back the blessing hint. Reload shows the restored rider’s prompt. | Implemented and verified |

The two follow-up checks reproduced the stale right-click gesture and the delayed mount prompt before the repair. The HUD now cancels the gesture as soon as a panel blocks input, and the mount signal refreshes the single action hint. [HUD controller](../../../scripts/ui/hud_controller.gd) · [Player controller](../../../scripts/entities/player_controller.gd)

Run the four suites below serially in Godot 4.3 Forward+ on a display. Use `--rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 --fixed-fps 60` and a fresh temporary directory for both `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` on every launch. Restore the environment and remove that directory in `finally`. For the POV and campaign UI suites, pass a separate writable `--out-dir` for captures.

The follow-up run on Intel UHD 620 produced exit code `0`, the explicit pass marker, and zero errors and warnings for each suite.

| Script in `res://scripts/tools/` | `--quit-after` | User argument | Gameplay path | Result |
| --- | ---: | --- | --- | --- |
| `verify_first_person_pov.gd` | 1400 | | Input blocking, aiming, shadows, succession, mounted load and dismount, title return | Pass |
| `verify_campaign_ui.gd` | 900 | `--large-ui` | Drawers, map, pause, HUD layout, load, conquest | Pass |
| `verify_farming_taming.gd` | 1200 | | `E` taming, mounting, dismount, mount death, rider recovery | Pass |
| `verify_campaign_save.gd` | 900 | | Live and legacy save validation and load | Pass |

Run the POV suite with `--procedural-roster` and `--skinned-tribesman-trial` when changing the body pose or gear. Verify each run by its explicit pass marker and diagnostics. The original POV repair passed both variants. Frame-time measurements use the separate [performance review protocol](../../PERFORMANCE.md#reproduce-the-measurements).

---

## Phases 7–9 and verification gates

> **Completed 22 Nov 2026 (`main`)** — Delivered in strict succession with dedicated review and Forward+ verification gates between every phase. All 7 final sequential Forward+ suites passed on 22 Nov 2026 (`EXIT_CODE:0`, 0 script/parse/shader errors).

1. **Phase 7 (Plan 1) — Custom Weapons & Armor System (`[Completed 22 Nov 2026]`)**:
   - **Scope**: Structured `GameData.WEAPON_DEFS` and `ARMOR_DEFS` catalogs; expanded Crafting Pit recipes; Leader and individual Tribesman weapon/offhand/armor equipping (`HumanUnit.equip_loadout()`, `GameState.equip_unit_weapon()`/`equip_unit_armor()`, `UnitStats`, `CampaignSave`); dynamic 3D mesh/rig attachment updates across `CragBornTrial`, `HumanMeshBuilder`, and `FirstPersonViewmodel`; Leader attack dispatch by equipped weapon; and `UnitInspector` + `ColonyDrawer` loadout UI.
   - **Review Gate 1**: Verified by [verify_equipment_system.gd](../../../scripts/tools/verify_equipment_system.gd) (`130` checks) + `verify_first_person_pov.gd` + `verify_campaign_ui.gd -- --large-ui` + `verify_campaign_save.gd`.
2. **Phase 8 (Plan 2) — Stone Age SFX & Dynamic Background Music (`[Completed 22 Nov 2026]`)**:
   - **Scope**: Offline audio generator ([generate_stone_age_audio.py](../../../tools/audio/generate_stone_age_audio.py)) creating Stone Age foley & ambient/music loops in `assets/audio/`; pooled `SoundManager` autoload ([sound_manager.gd](../../../scripts/core/sound_manager.gd), `Master`, `Music`, `SFX` buses, 16 throttled 2D/3D SFX cues, clean shutdown, adaptive `TITLE`/`PEACE_DAY`/`NIGHT`/`COMBAT`/`ARENA` crossfades); `Preferences` + `SettingsScreen` Audio volume sliders; and gameplay hooks across combat, harvesting, building, wildlife, leveling, and UI.
   - **Review Gate 2**: Verified by [verify_audio_system.gd](../../../scripts/tools/verify_audio_system.gd) (`86` checks) + `verify_campaign_ui.gd -- --large-ui`.
3. **Phase 9 (Plan 3) — Blood-Pit Trial Arena (`[Completed 22 Nov 2026]`)**:
   - **Scope**: Unlockable `ARENA_PIT` settlement building (`Lv.3`, `BARRACKS_DRILLMASTERS` Rank 1 in `BuildDrawer` → `Defences`, 4 visual stages, walkable fighting floor, pulsing braziers); [arena_rules.gd](../../../scripts/core/arena_rules.gd) five-tier encounter tables and bout state machine (`Chieftain's Trial` in 1st/3rd-person POV + spectated `Warband Exhibition`); bout combatant isolation (no outside Watchtower/guard/wildlife interference or mid-bout save leaks); non-lethal knockout & `"Out of Commission"` convalescence recovery routing to `SHAMAN_SHACK`/`CAMPFIRE` at `1.75x` speed (`arena_recovery_remaining`); `is_arena_champion` veteran bonus (`+15` Max HP, `1.10x` DMG); resource, Tribal XP, Training XP, and Plan 1 gear rewards; Plan 2 `"ARENA"`/`"PEACE_DAY"` music & `"warhorn"`/`"level_up"` cues; `[E]` Arena interaction; and `ColonyDrawer` Arena controls + `Spectate Ring` + `UnitInspector` badges.
   - **Review Gate 3**: Verified by [verify_arena_trials.gd](../../../scripts/tools/verify_arena_trials.gd) (`91` checks) + doc sync (`AGENTS.md`, `README.md`, `docs/HANDOFF.md`, `docs/ROADMAP.md`, `docs/FUTURE.md`) + full 7-suite sequential Forward+ regression gate (`verify_arena_trials.gd`, `verify_equipment_system.gd`, `verify_audio_system.gd`, `verify_first_person_pov.gd`, `verify_perks_leveling.gd`, `verify_campaign_ui.gd -- --large-ui`, `verify_campaign_save.gd`).

### First-person and Phases 7–9 audit

The audit started from `main` at `0f6d6de`. The Arena, skinned equipment, and campaign save suites printed pass markers alongside Forward+ `material` errors. Clearing surface overrides before destroying imported rigs and gear slots resolved the errors on Godot 4.3. [Skinned rig cleanup](../../../scripts/entities/skinned_tribesman_trial.gd) · [Godot issue #85817](https://github.com/godotengine/godot/issues/85817)

- The armory checks faction tier and stock before changing the loadout. Role changes and Warhorn preserve assigned gear, and hit cues use the equipped offhand. Entering first person refreshes the mesh cache after third-person swaps. [Stockpile actions](../../../scripts/core/game_state.gd) · [Gear and mesh state](../../../scripts/entities/human_unit.gd)
- The title uses the pooled music crossfade and retains the Title ambience slider as a gain control for `TITLE`. [SoundManager](../../../scripts/core/sound_manager.gd)
- Arena targeting and impacts share the same bout boundary. Forfeit clears cached targets and arena projectiles. F9/F10 during an exhibition preserves HP and recovery, clears temporary combatants and spectating, and selects music from the restored time. [Arena rules](../../../scripts/core/arena_rules.gd) · [Arena verifier](../../../scripts/tools/verify_arena_trials.gd)

All eleven cases printed their pass markers, exited `0`, and logged zero engine diagnostics on Intel UHD 620 at the end of the audit in `2a24e60`. To rerun the matrix, use the listed arguments with the roadmap launcher, in order, with Godot 4.3, Forward+ Vulkan, and `--fixed-fps 60`. Set `-Capture` for the POV and campaign UI suites. The campaign save case uses the default resolution. [Launcher](#verification-gate-commands-windows-powershell)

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

For example, these commands run the wide-scale UI row at the smaller resolution and the save row at the default resolution. The current AMD save diagnostics are recorded in the handoff.

```powershell
Invoke-FallowCheck verify_campaign_ui.gd -Resolution 1280x720 -QuitAfter 900 -Capture -GameArgs @('--large-ui')
Invoke-FallowCheck verify_campaign_save.gd -QuitAfter 900
```

---

## Phase 10: Next Execution Queue (Slices 10A–10C)

> **10A complete.** 10B-1 was rolled back at the fixed-step gate and 10B-2 was retained. 10B-3 kept stock and 10B-4 was retained. The Phase 10C asset promotions are complete, and Windows RC1 awaits clean-log sign-off. [Resume development](../../HANDOFF.md#resume-development)

### Slice 10A — Gameplay & World-Map Follow-ups

1. **`10A-1` — Warband Rally Marker (Completed 22 Nov 2026)** ([Player flow](FUTURE.md#10a-1-warband-rally-marker)):
   - Select a squad with `1`–`6`, open the World Map with `M` or Valley Radar, and click **Rally Squad** before choosing walkable ground. The command assigns Hold positions near a single 3D marker with a warhorn confirmation cue.
   - Warriors follow ford- and gate-aware routes for up to 45 seconds of unpaused regrouping. Arrival or a replacement order releases the affected warriors from regrouping. Reload restores the Hold positions and resets the marker and regroup window.
   - [`verify_warband_rally.gd`](../../../scripts/tools/verify_warband_rally.gd) passed live ford and rotated gate traversal, truce protection, `F1` and HUD order replacement, pause, expiry and reload. Navigation, Expanded Valley, Audio and Campaign UI at both interface scales passed with Godot 4.3 Forward+ Vulkan at `1280×720` on AMD Radeon graphics. [Verification commands](#verification-gate-commands-windows-powershell)

2. **`10A-2` — Colony Job Visibility & Crop Reservations (Completed 22 Nov 2026)** ([Player flow](FUTURE.md#10a-2-colony-job-visibility--crop-reservations)):
   - Farmers claim one completed field at a time, with one Farmer per field. Movement or crop work renews the short claim. Finishing work, role changes, destruction, and expiry release it. A blocked Farmer falls back to other work and retries after a short delay.
   - Colony → Fields & Herds shows crop jobs and field assignments. Colony → Workforce shows each worker's current job, wait, or load in transit.
   - The [crop job verifier](../../../scripts/tools/verify_farming_taming.gd) passed distribution across two fields, reassignment after role change and destruction, physical obstruction and timer expiry, and a reload that preserved both crop progress and Food in transit. The focused test passed at both interface scales. The full Farming and Taming and large Campaign UI suites passed at `1280×720` on Forward+ Vulkan. [Verification commands](#verification-gate-commands-windows-powershell)
   - Campaign Save passed all 209 assertions. The Radeon Vulkan run logged buffer allocation errors on the starting revision and on this slice. The Direct3D 12 run logged a renderer shutdown error after the assertions passed.

3. **`10A-3` — Large-Battle Command-Zoom Readability (Completed 22 Nov 2026)** ([Player flow](FUTURE.md#10a-3-large-battle-command-zoom-readability)):
   - Bows release a single mint streak and javelins a double gold streak. Landed heavy hits from clubs and Obsidian Cleavers add an orange ring at the target. The three positional sounds reach command zoom through the existing throttled voice pool.
   - Combat cues share four visual slots per kind. Reduced Motion keeps rings and swing arcs fixed as they fade. Reload clears the active cues.
   - The four-faction cue verifier passed 25 checks at near and command zoom, including leader `LMB`, `F`, and quick `RMB`, truce protection, Reduced Motion, and reload. The audio (93 checks), equipment (144 checks), and arena (112 checks) suites passed in Godot 4.3 Forward+ Vulkan at `1280×720`. [Verification commands](#verification-gate-commands-windows-powershell) · [Battle frame comparison](../PERFORMANCE_PRE_O11.md#command-zoom-combat-cues)

4. **`10A-4` — River Fish Weir Promotion (Completed 23 Nov 2026)** ([Player flow](FUTURE.md#10a-4-river-fish-weir-promotion) · [Asset pipeline](../../../tools/assets/README.md#river-fish-weir)):
   - Build → Settlement offers the River Fish Weir after founding a Campfire. The rotated footprint must straddle the shore and keep ford approaches clear. Builders and Foragers approach from dry ground. One Forager at a time uses the harvest pose and hauls the catch to storage.
   - The GLB includes intact, damaged, critical, and rubble stages with an authored collider. Campaign `v4` retains a blueprint's rotation, completed building damage, and Food in transit.
   - The [weir verifier](../../../scripts/tools/verify_river_fish_weir.gd) passed 35 checks, including 45° and 90° placement on opposite banks, rejection at a ford, five unchanged ford routes, harvest animation, storage delivery after reload, stalled job release, and rubble cleanup. Navigation, Valley Assets, large Campaign UI, and Crop Jobs also passed in Godot 4.3 Forward+ Vulkan at `1280×720`. [Verification commands](#verification-gate-commands-windows-powershell)
   - Campaign Save passed all 209 assertions. Radeon Vulkan reported buffer allocation errors on the starting revision `39f94ca` and on 10A-4. Direct3D 12 reported an allocator diagnostic at shutdown after the assertions passed. The focused weir reload completed with a clean Vulkan log.

5. **`10A-5` — Optional World Map Fog of War (Completed 23 Nov 2026)** ([Player flow](FUTURE.md#10a-5-optional-world-map-fog-of-war)):
   - Awakening sets fog for the new campaign. Title Settings stores the starting default, and Pause Settings toggles the active campaign. Fog starts off by default.
   - Leader (60 m), tribespeople (36 m), and completed Watchtowers (80 m) survey the same 20 m sector grid used by the World Map and Valley Radar. Known camps, caves, and fords stay visible. Live contacts follow current sight. Players can place waypoints across the whole map.
   - Campaign `v4` saves the mode and explored sectors. Older saves open with fog off. Quick Load and Continue rebuild current sight from restored scouts.
   - The [fog verifier](../../../scripts/tools/verify_map_fog.gd) passed 66 checks at both 90% and 110% interface scale at `1280×720` in Godot 4.3 Forward+ Vulkan. Captures at `1920×810` passed the visual checks before Vulkan logged buffer allocation errors on reload. Expanded Valley, large Campaign UI, and Warband Rally passed. Campaign Save passed all 209 assertions on Forward+ Direct3D 12, with the allocator diagnostic at shutdown also recorded in 10A-4. [Verification commands](#verification-gate-commands-windows-powershell)

### Slice 10B — Performance Optimization Trials

> **Reference:** Follow the matched-control protocol and scratch-log handover rules in [docs/PERFORMANCE_HANDOVER.md](PERFORMANCE_HANDOVER.md) and [docs/PERFORMANCE.md](../../PERFORMANCE.md).

1. **`10B-1` — Lateral Guard Base Approach for Stalled Melee Allies (rolled back).**
   - The F6 and HUD Guard fixtures reproduced the stall and the candidate landed an attack in 37–38 ticks. Retreat, target loss and replacement, truce, archer kiting, knockback, and live ford, rotated gate, and solid-building routes passed.
   - The candidate cut failed battle movement requests by 27.2%. Native slide and scene tick times moved in opposite directions across the two matched comparisons. The trial stopped at the fixed-step gate. [Matched results and commands](../PERFORMANCE_PRE_O11.md#10b-1-lateral-guard-base-approach)

2. **`10B-2` — Distant Off-Camera `AnimationPlayer` Pose Cadence Sampling (retained).**
   - Trialed staggered sampling for distant off-camera idle and walk loops with immediate resampling on camera return. Benchmarked the fixed-step and rendered battles and checked action poses, off-camera shadows, and both roster paths.
   - Native pose sampling and off-camera frame gains repeated. On-camera frame timing was mixed. The focused playback, visual, and roster checks passed. [Matched results and commands](../PERFORMANCE_PRE_O11.md#10b-2-distant-off-camera-pose-cadence)

3. **`10B-3` — Directional Shadow Distance & Cascade Comparison (kept stock).**
   - Compared 75 m with four cascades and 100 m with two cascades independently against the stock sun using the matched rendered battle cameras. Reviewed time-of-day palettes, both zooms, spear silhouettes, and camera movement.
   - Both variants missed the off-camera frame-time gate. The 75 m cap removed a visible distant shadow. Two cascades showed detached, blocky silhouettes during camera movement. [Matched results and commands](../PERFORMANCE_PRE_O11.md#10b-3-directional-shadow-distance-and-cascades)

4. **`10B-4` — Settlement Gatherer Target Allocation (retained).**
   - Generic resource selection scores worker distance and active claims. Blocked approaches release their assignments and briefly avoid the affected resource. Cargo remains on the existing save and delivery path.
   - The largest active group fell from 30 workers to seven, and deliveries rose from 10 to 35 Wood and from 0 to 12.5 Food. Opening, expanded valley, campaign save, and specialist work verification are recorded with the matched runs. [Results and verification](../PERFORMANCE_PRE_O11.md#10b-4-settlement-gatherer-target-allocation)

### Slice 10C — Staged 3D Assets & Release Packaging

1. **`10C-1` — Dinosaur encounters (completed).** Embercrest Velociraptor in the expanded valley and Sandjaw Tyrannosaurus in Tier V of the Blood-Pit Arena. [Decision and verification](#10c-1-dinosaur-encounters)

2. **`10C-2` — Wildcard landmarks (completed).** Antler Beacons and Obsidian Cache in the expanded valley. [Decision and verification](#10c-2-wildcard-landmarks)

3. **`10C-3` — Blood-Pit Arena model (completed).** Four imported stages with walkable entrances, faction bindings, and brazier mounts. [Decision and verification](#10c-3-blood-pit-arena)

4. **`10C-4` — Windows release candidate packaged, release gate open.**
   - **Scope.** Prepare a Windows preset and export with Godot 4.3 once the Phase 10 targets stabilize. Store `ChristFallow.exe` and any companion files as release artifacts outside the source tree. Record the source revision, engine version, artifact location, and test results in the roadmap and handoff.
   - **Owned files.** `export_presets.cfg`, `AGENTS.md`, `README.md`, `docs/HANDOFF.md`, `docs/ROADMAP.md`, and the affected QA verifier.
   - **Acceptance.** Rerun the eleven-case Forward+ audit and regressions for the retained Phase 10 features on the release candidate. Require passing markers, exit `0`, and clean engine logs. Smoke-test Title → New Game → Save → Continue using the exported executable and isolated campaign data. [Audit matrix](#first-person-and-phases-79-audit)

#### 10C-1 Dinosaur encounters

Promoted two GLBs from the eighteen-model lineup. One Embercrest Velociraptor (`EMBERCREST_RAPTOR`) spawns in the northeast of a new expanded-valley campaign, around `(136, 0, -102)`. Its 0.50 s frontal `Pounce` uses a 1.85 m reach. `v4` saves restore its species, home and HP. Classic campaigns retain their original roster. [Wildlife territories](../../../scripts/core/world_layout.gd) · [Wildlife definitions](../../../scripts/core/game_data.gd) · [Staged lineup](../../../tools/assets/examples/DINOSAURS.md)

The compact Sandjaw Tyrannosaurus (`SANDJAW_TYRANNOSAURUS`) replaces the bear and mammoth in Tier V, **Titan of the Valley**, using the existing reward table and both bout modes. Sandjaw starts 1.55 m from the pit centre to give its tail room. Its 0.55 s frontal `Bite` reaches 3.10 m. A separate head volume accepts swept projectiles from bout participants. The temporary opponent is excluded from saves. [Bout catalog](../../../scripts/core/arena_rules.gd) · [Live asset catalog](../../../tools/assets/CATALOG.md#valley-scenery-and-wildlife)

Godot 4.3 imported the source and staged models cleanly. On Forward+ Vulkan at 1280×720, the Valley Assets, Expanded Valley, and Arena Trials (127 checks) suites passed with exit `0` and clean logs. The staged lineup passed at 1600×900, and scratch gameplay captures showed the raptor pounce, Sandjaw's opening placement, and its bite in the ring. The full Campaign Save suite passed 210 checks with exit `0` on both drivers. On this AMD host, Vulkan reproduced the native buffer allocation errors, and Direct3D 12 reproduced the PSO-cache warning and allocator teardown error. The focused dinosaur save checks passed on Vulkan with clean logs. The full save run still needs a clean engine log for the Windows release gate. [Commands](#verification-gate-commands-windows-powershell) · [Staged lineup command](../../../tools/assets/examples/DINOSAURS.md#regenerate-and-verify)

#### 10C-2 Wildcard landmarks

Promoted the original Antler Beacon and Obsidian Cache GLBs. On the expanded valley's ford at river-local Z `−142`, a beacon stands on each dry bank beside the crossing. Its solid base occupies the cells it overlaps, and the approach stays open. The cache lies inland on the route to the northwest bone cave at `(-270, 0, -187)`. Within 3.2 m, a leader can press `E` to claim 16 Flint. The reward updates the HUD and clears the cache and its blueprint footprint. [Layout](../../../scripts/core/world_layout.gd) · [Asset catalog](../../../tools/assets/CATALOG.md#valley-scenery-and-wildlife)

The optional `v4` field `obsidian_cache_claimed` keeps the cache collected after F10 or Continue. Earlier expanded saves without the field show an available cache. Classic layouts retain their original terrain and resource routes. Mossback Ibex, Shell Courier Kit, and Mammoth-Bone Sled remain staged for their dedicated animal rig, diplomatic attachment, and towing work. [Campaign validation](../../../scripts/core/campaign_save.gd) · [Staged models](../../../tools/assets/examples/WILDCARD.md)

The Godot 4.3 source and staged imports completed cleanly. Forward+ Vulkan verified all six staged models at 1600×900 and passed the 29 live landmark checks at 1280×720, with in-game captures of both the marked ford and the cache prompt. Valley Assets, Expanded Valley, Phase 1 Navigation, Warband Rally, and River Fish Weir (35 checks) passed with clean logs. The full Campaign Save suite passed 210 checks with exit `0` on Direct3D 12 and reproduced the previously recorded PSO-cache warning and allocator teardown error on this AMD host. [PowerShell commands](#verification-gate-commands-windows-powershell) · [Staged verifier setup](../../../tools/assets/examples/WILDCARD.md#regenerate-and-verify)

#### 10C-3 Blood-Pit Arena

Promoted `arena_pit_stages.glb` for all `ARENA_PIT` instances, including existing saves. The 10.5 m ring has a packed sand floor, two opposite entrances, faction-colored bindings, missing rails and scorched inlay through damage, and a low rubble silhouette. The GLB's shallow `Collider-convcolonly` disk records the footprint. The gameplay loader strips it and uses the terrain for foot contact and open movement. The three standing stages each supply four brazier mounts to the existing flicker and bout pulse. Critical damage leaves embers, and rubble extinguishes the braziers. [Asset and generator](../../../tools/assets/README.md#blood-pit-arena) · [Building stage loader](../../../scripts/core/world_mesh_builder.gd)

The new Arena reload assertions reproduced a pre-existing discrepancy. After warm and cold loads, the physical floor was open and the rebuilt navigation grid blocked its centre. Physics and the navigation rebuild now share `GameData.WALKABLE_BUILDINGS`, allowing the damaged ring to remain open on reload alongside Crop Fields and Animal Pens. [Arena verifier](../../../scripts/tools/verify_arena_trials.gd) · [Navigation](../../../scripts/core/valley_navigation.gd)

Two Blender 4.5.16 exports matched byte for byte and Godot 4.3 imported the result cleanly. The strict GLB verifier passed in Forward+ Vulkan at 1600×900 and wrote `arena_pit.png` showing all four stages. The 136 Arena Trials checks, Phase 1 Navigation, and Crop Jobs passed at 1280×720 with clean logs. The full Campaign Save suite passed 210 checks and exited `0` on Direct3D 12. It reproduced the AMD host's known pipeline-cache warning and allocator teardown error. The clean-log requirement carries into the Windows release gate. [Export and review](../../../tools/assets/README.md#blood-pit-arena) · [PowerShell commands](#verification-gate-commands-windows-powershell)

#### 10C-4 Windows release candidate

RC1 uses source `bc8270bdb936daa36544c2ed48bf81b17e45ed33` and the official Godot `4.3.stable.official.77dcf97d8` Windows x64 release template. It is unsigned and uses Forward+ Vulkan. The local archive is `Desktop/christ-fallow-releases/ChristFallow-windows-x64-10C4-rc1.zip`. It contains `ChristFallow.exe`, `ChristFallow.pck`, the Godot license and third-party notices, and a checksum manifest. The unpacked candidate sits beside it in `10C-4-rc1`. The archive SHA-256 is `916d8726bffc778cbefd217a1aee7d420fdc7eb0dffd361c99a0e4475258381a`. The replay from the committed preset matched the executable bytes and all 398 resource paths. Compiled GDScript payload bytes differed between packs. [Export preset](../../../export_presets.cfg) · [Godot 4.3 templates](https://godotengine.org/download/archive/4.3-stable/) · [Windows export documentation](https://docs.godotengine.org/en/4.3/tutorials/export/exporting_for_windows.html)

With fresh temporary campaign data, the packaged title opened New Game, started a Fen-Tidal leader with World Map Fog of War, recruited a wanderer, saved with F9, returned to title, and quit. After restarting the executable, Continue restored the leader, population of two, and explored map sectors. Both runs used Vulkan and the packaged files outside the repository. The official release template emitted `skeleton_updated` disconnect errors. A standalone probe with one `Skeleton3D` and three `BoneAttachment3D` nodes logged three such errors on the release template and ran cleanly on the matching debug template. [Related Godot release-template issue](https://github.com/godotengine/godot/issues/95512)

To reproduce the template check, mount a `Skeleton3D` with one bone named `Root` and three child `BoneAttachment3D` nodes targeting that bone. After one `process_frame`, detach the skeleton with `remove_child()`, call `queue_free()`, and quit after the next frame. Run the same imported probe with each Windows x64 template.

The eleven-case audit ran on AMD Radeon Graphics with driver `30.0.13016.3`. A case counted as clean once it printed its pass marker, exited `0`, and logged zero diagnostics. The audit used an isolated campaign directory per launch. Cases with a diagnostic flood were stopped after their logs exceeded 48 MiB. [Original audit matrix](#first-person-and-phases-79-audit)

| Cases | Recorded settings | 1280×720 retest |
| --- | --- | --- |
| Equipment with both rosters, Audio, Campaign UI small, POV procedural roster | Clean | |
| Arena Trials, default POV, Perks, original skinned-leader POV | Vulkan buffer creation errors stopped the runs at 1600×900 | All four passed cleanly |
| Campaign UI large | Passed at 1600×900 with Vulkan buffer creation errors | Passed cleanly |
| Campaign Save before fixture pacing | Passed 210 checks with Vulkan buffer creation errors at default resolution | Passed 210 checks with the same diagnostics |

The Save verifier now gives independent fixtures four paused frames to retire old world nodes and GPU buffers. The tracked verifier rerun passed all 210 checks at default resolution in Forward+ Vulkan with exit `0` and zero diagnostics. The earlier Direct3D 12 comparison passed the assertions and logged an allocator teardown error. [Save verifier](../../../scripts/tools/verify_campaign_save.gd)

Retained Phase 10 regressions also passed cleanly in Vulkan. These covered Rally, Crop Jobs, Combat Cues, River Fish Weir, Map Fog at both UI scales, skinned lineage pose playback, Phase 1 Navigation, Expanded Valley, Wildcard Landmarks, and the strict GLB gate. All eleven source audit cases had a clean run on this host. RC1 left release sign-off open for the five 1600×900 cases and the packaged teardown. [Audit rerun commands](#verification-gate-commands-windows-powershell) · [RC2 follow-up](#10c-4-rc2-template-and-renderer-qualification)

Install the Godot 4.3 Standard export templates and build into an existing external directory. Unpack the executable and pack into the same directory, then run them from a fresh `APPDATA` session for smoke testing. [Godot export command](https://docs.godotengine.org/en/4.3/tutorials/export/exporting_projects.html)

```powershell
$godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:LOCALAPPDATA 'Godot/Godot_v4.3-stable_win64_console.exe' }
$outside = Join-Path ([Environment]::GetFolderPath('DesktopDirectory')) 'christ-fallow-releases/rebuild'
New-Item -ItemType Directory -Path $outside -Force | Out-Null
& $godot --headless --editor --path . --import
& $godot --headless --path . --export-release 'Windows Desktop' (Join-Path $outside 'ChristFallow.exe')
```

Use the same short scratch profile for both smoke launches. On the first run, create a campaign, recruit the wanderer, press F9 to save and F10 to load, then quit through the title. On the second run, use Continue and confirm the restored roster and explored map before quitting.

```powershell
$smokeData = Join-Path ([IO.Path]::GetTempPath()) ('cf-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
New-Item -ItemType Directory -Path $smokeData -ErrorAction Stop | Out-Null
$previousAppData = $env:APPDATA
$previousQaAppData = $env:CHRIST_FALLOW_QA_APPDATA
try {
    $env:APPDATA = $smokeData
    $env:CHRIST_FALLOW_QA_APPDATA = $smokeData
    foreach ($run in 'new-game', 'continue') {
        $log = Join-Path $smokeData "$run.log"
        Start-Process (Join-Path $outside 'ChristFallow.exe') -WorkingDirectory $outside -Wait `
            -ArgumentList @('--resolution', '1280x720', '--log-file', ('"{0}"' -f $log))
    }
} finally {
    $env:APPDATA = $previousAppData
    $env:CHRIST_FALLOW_QA_APPDATA = $previousQaAppData
}
```

#### 10C-4 RC2 template and renderer qualification

RC2 uses game source `507f335635b9f58be90a740ef4e867cc62b4d513` and a local Windows x64 release template built from the unmodified Godot `4.3-stable` tag at `77dcf97d82cbfe4e4615475fa52ca03da645dbd8`. The build used WinLibs MinGW GCC 13.2.0, SCons 4.9.1, and `lto=none`. It passed the native three-attachment probe with exit `0` and zero diagnostics. The exported EXE matched the template hash, and the PCK retained all 398 resource paths and matching non-script payloads from RC1. [Godot Windows build guide](https://docs.godotengine.org/en/4.3/contributing/development/compiling/compiling_for_windows.html) · [Compiler release](https://github.com/brechtsanders/winlibs_mingw/releases/tag/13.2.0posix-18.1.5-11.0.1-ucrt-r8) · [Mesa NIR 23.1.9](https://github.com/godotengine/godot-nir-static/releases/tag/23.1.9)

The unsigned ZIP is `Desktop/christ-fallow-releases/ChristFallow-windows-x64-10C4-rc2.zip`. Its SHA-256 is `c1e1b3a154ca5013eba07c86d510a314b91581ed24ed67faaea99543c0c4d3b7`. Archive verification checked each payload against the included manifest. The two packaged 1280×720 launches with a short temporary profile passed New Game, recruitment, F9 save, F10 quick load, Return to Title, Quit, and Continue after restart. Continue restored the Fen-Tidal leader, a tribe of two, and 28 discovered fog sectors. Both logs were clean. The first pair using a deeper scratch profile passed the same gameplay steps and logged one native shader-cache write error per launch.

The five outstanding 1600×900 cases are Arena Trials, default first-person POV, Perks, Campaign UI at large scale, and first-person POV with the original skinned leader. On AMD Radeon Graphics driver `30.0.13016.3`, all five stock Vulkan runs reproduced `VK_ERROR_TOO_MANY_OBJECTS` during buffer creation. Direct3D 12 passed every verifier and exited `0`, with a pipeline-cache warning and an allocator teardown error in each run. In an isolated source copy with 3D MSAA disabled through `override.cfg`, all five unmodified verifiers passed under Vulkan at 1600×900 with exit `0` and zero diagnostics. The same result held when setting the viewport option in scratch copies of the verifiers.

The rebuilt RC2 template also ran the unmodified Arena verifier directly from source. The stock 1600×900 run reproduced the Vulkan buffer errors and exited with a Windows access violation before the pass marker. With the MSAA override, the same template passed all 136 checks with exit `0` and zero diagnostics.

Players can opt in on the AMD host by creating `override.cfg` alongside `ChristFallow.pck`. A packaged configuration probe confirmed the default value of `1` (2× MSAA) and the override value of `0` (disabled). The release ZIP uses the default. Release sign-off still requires five clean 1600×900 runs at default graphics settings on a suitable Vulkan renderer and driver. [Wide audit commands](#verification-gate-commands-windows-powershell)

```ini
[rendering]
anti_aliasing/quality/msaa_3d=0
```

To reproduce the source comparison, put the same override beside `project.godot` in a fresh scratch copy of the game source, import that copy, and pass its path as `-Source` to the five wide audit commands.

For a template rebuild, set `$engineSource` to the Godot source checkout, `$mingw` to the verified GCC 13.2.0 installation, and `$mesa` to the extracted Mesa NIR library folder. Put the resulting executable at `Godot/export_templates/4.3.stable/windows_release_x86_64.exe` under the isolated export profile's `APPDATA`, alongside the official debug template, then run the Windows export above.

```powershell
$env:Path = (Join-Path $mingw 'bin') + ';' + $env:Path
python -m SCons -C $engineSource -j 12 platform=windows target=template_release arch=x86_64 use_mingw=yes "mingw_prefix=$mingw" production=yes lto=none debug_symbols=no d3d12=yes "mesa_libs=$mesa" use_pix=no
```

#### O12 Windows release candidate (`O12-rc1`)

`O12-rc1` packages the completed Crown Ridges overhaul (`O0`–`O13`, including mounted units, flyers, Sky Roost, regional Triceratops palettes, and UI/UX v2) from source `92b0253c276c483541e07422019cb5c37c9641c6` using the verified RC2 Godot `4.3-stable` MinGW GCC 13.2.0 `lto=none` Windows x64 release template (`ChristFallow.exe` SHA-256 `15d0a3fc90cbecc16313016211683aa40a2028a15af78cd41fdbc9e81f1d7765`).

- **Archive:** `Desktop/christ-fallow-releases/ChristFallow-windows-x64-O12-rc1.zip` (`48,588,325` bytes, SHA-256 `d3a3d29bfa4c49a7bbb515bde85f22713691a811761fd93938c0d226478ddc4e`); unpacked candidate in `Desktop/christ-fallow-releases/O12-rc1/`.
- **Payload:** `ChristFallow.pck` (`22,818,016` bytes, 729 runtime files, SHA-256 `92379904f3631a81807e1a1853aa1c81a8c161f48a59932a7f3845db531a1c95`) excludes local scratch/capture directories via `export_presets.cfg` and bundles `crown_ridges.tres`, `variant_groups.json`, and all promoted O8/O9/O11 assets.
- **Default-settings 1600×900 Vulkan qualification:** All five previously open RC2 cases (`arena_trials`, `first_person_pov`, `perks_leveling`, `campaign_ui --large-ui`, and `first_person_pov --skinned-tribesman-trial`) now pass at 1600×900 default Forward+ Vulkan on the AMD Radeon host with exit `0` and zero `VK_ERROR_TOO_MANY_OBJECTS` / `Can't create buffer` errors.
- **Packaged smoke tests (from extracted ZIP outside repo, isolated short `APPDATA`, 1280×720 Forward+ Vulkan):** Unmodified Title launch (`--quit-after 180`), end-to-end `new-game` flow (Awaken in Crown Ridges, PCK load of all 6 O11 GLBs, wanderer recruit, F9 save, F10 quick-load, Return to Title), and `continue` restart flow all exited `0` with `0` stderr lines. [Full O12 verification summary](HANDOFF_O11_O18.md#o12-integration-and-release)

---

## Agentic Continuation Protocol

### Repo hygiene pre-flight
- **Local Git**: Local Git is initialized on `main` with `.gitignore` excluding `.godot/`, `*.lnk`, `*.tmp`, and local capture/save directories; checkpoint cleanly between slices for diff clarity and rollback safety.
- **Source launch**. Run `project.godot` through the Godot console. [Windows release plan](#slice-10c--staged-3d-assets--release-packaging)
- **Keep paths portable**: Never commit personal home paths (`%USERPROFILE%\...`, `$HOME/...`) or `.lnk` shortcuts into scripts, docs, or test defaults; use `$env:GODOT_EXE`, `$env:BLENDER_EXE`, `[IO.Path]::GetTempPath()`, and `--out-dir`.

### Standard autonomous slice loop
1. **Resume the next slice.** Follow the task listed in the engineering handoff and continue through the queue in order. [Resume development](../../HANDOFF.md#resume-development)
2. **Run baseline verifiers** in an isolated temp `APPDATA` directory before editing.
3. **Implement minimal, localized changes** following [AGENTS.md](../../../AGENTS.md#godot-43--repo-engineering-conventions) (no `class_name` in preloaded helpers, explicit typing on `Variant` indexing, `remove_child` before `queue_free`).
4. **Run the affected verification paths** under Forward+. Confirm pass markers, exit codes, and clean script, parse, and shader checks. Record native renderer diagnostics with the host, driver, and case.
5. **Update docs in the same change**: Mark completed items in `docs/ROADMAP.md`, update `AGENTS.md` if entry points or invariants changed, and commit/checkpoint cleanly.

### Verification gate commands (Windows PowerShell)

Define the launcher in a PowerShell session at the project root. Run the lines for the affected gameplay paths sequentially. Each launch gets separate temporary campaign data and a log. Check the expected pass marker and exit code alongside diagnostics. For the showcase, also check the seven captured PNGs and their capture messages. [Latest verification and renderer notes](HANDOFF_O11_O18.md#2-verified-baseline)

```powershell
$godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:LOCALAPPDATA 'Godot\Godot_v4.3-stable_win64_console.exe' }
$project = (Get-Location).Path

function Invoke-FallowCheck {
    param(
        [Parameter(Mandatory)] [string] $Target,
        [Parameter(Mandatory)] [int] $QuitAfter,
        [string] $Source = $project,
        [string] $Resolution,
        [int] $FixedFps = 60,
        [string] $Driver = 'vulkan',
        [switch] $DisableVsync,
        [switch] $Capture,
        [string[]] $GameArgs = @()
    )

    $qa = Join-Path ([IO.Path]::GetTempPath()) ('cf-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
    New-Item -ItemType Directory -Path $qa -ErrorAction Stop | Out-Null
    $log = Join-Path $qa 'godot.log'
    $previousAppData = $env:APPDATA
    $previousQaAppData = $env:CHRIST_FALLOW_QA_APPDATA
    $engineArgs = @('--path', $Source, '--rendering-method', 'forward_plus',
        '--rendering-driver', $Driver, '--quit-after', $QuitAfter, '--log-file', $log)
    if ($Resolution) { $engineArgs += @('--resolution', $Resolution) }
    if ($FixedFps) { $engineArgs += @('--fixed-fps', $FixedFps) }
    if ($DisableVsync) { $engineArgs += '--disable-vsync' }
    if ($Target.EndsWith('.gd')) {
        $engineArgs += @('-s', "res://scripts/tools/$Target")
    } else {
        $engineArgs += $Target
    }
    if ($Capture) { $GameArgs += "--out-dir=$qa/captures" }
    if ($GameArgs.Count) { $engineArgs += @('--') + $GameArgs }

    try {
        $env:APPDATA = $qa
        $env:CHRIST_FALLOW_QA_APPDATA = $qa
        & $godot @engineArgs *> $null
        $exitCode = $LASTEXITCODE
    } finally {
        $env:APPDATA = $previousAppData
        $env:CHRIST_FALLOW_QA_APPDATA = $previousQaAppData
    }

    if (-not (Test-Path -LiteralPath $log)) {
        "EXIT_CODE=$exitCode ENGINE_DIAGNOSTICS=unknown LOG_MISSING=$log"
        return
    }
    $diagnostics = 0
    foreach ($line in [IO.File]::ReadLines($log)) {
        if ($line -match 'PASSED|BENCHMARK COMPLETE|PASS action Quit') { $line }
        if ($line -match '^\s*((USER |SCRIPT |SHADER )?ERROR|WARNING):|Parse Error') { $diagnostics++ }
    }
    "EXIT_CODE=$exitCode ENGINE_DIAGNOSTICS=$diagnostics LOG=$log"
}
```

```powershell
# 1. Opening tutorial, perks, equipment, audio, arena, POV, campaign save & simulation baseline
Invoke-FallowCheck verify_arena_trials.gd -Resolution 1600x900 -QuitAfter 1400
Invoke-FallowCheck verify_equipment_system.gd -Resolution 1600x900 -QuitAfter 1000
Invoke-FallowCheck verify_audio_system.gd -Resolution 1600x900 -QuitAfter 900
Invoke-FallowCheck verify_first_person_pov.gd -Resolution 1600x900 -QuitAfter 1400
Invoke-FallowCheck verify_perks_leveling.gd -Resolution 1600x900 -QuitAfter 900
Invoke-FallowCheck verify_opening_tutorial.gd -Resolution 1600x900 -QuitAfter 1200
Invoke-FallowCheck verify_campaign_save.gd -QuitAfter 900

# 2. Campaign UI baseline
Invoke-FallowCheck verify_campaign_ui.gd -Resolution 1280x720 -QuitAfter 900 -Capture
Invoke-FallowCheck verify_campaign_ui.gd -Resolution 1600x900 -QuitAfter 900 -Capture -GameArgs @('--large-ui')
Invoke-FallowCheck verify_campaign_ui.gd -Resolution 1920x810 -QuitAfter 900 -Capture -GameArgs @('--large-ui')

# 3. Spatial index, navigation, Rally and benchmark gates
Invoke-FallowCheck verify_phase1_nav.gd -Resolution 1280x720 -QuitAfter 900
Invoke-FallowCheck verify_warband_rally.gd -Resolution 1280x720 -QuitAfter 2300 -Capture
Invoke-FallowCheck benchmark_simulation.gd -Resolution 1280x720 -QuitAfter 900
Invoke-FallowCheck verify_crown_ridges.gd -Resolution 1280x720 -QuitAfter 4500
Invoke-FallowCheck verify_time_harness.gd -Resolution 1280x720 -QuitAfter 4000 -GameArgs @('--time-scale=8')
Invoke-FallowCheck verify_diplomacy_leaders.gd -Resolution 1280x720 -QuitAfter 900

# 4. Farming, crop jobs, taming, husbandry and mounted saves
Invoke-FallowCheck verify_farming_taming.gd -Resolution 1280x720 -QuitAfter 900 -Capture
Invoke-FallowCheck verify_farming_taming.gd -Resolution 1280x720 -QuitAfter 1100 -Capture -GameArgs @('--crop-jobs')
Invoke-FallowCheck verify_farming_taming.gd -Resolution 1280x720 -QuitAfter 1100 -Capture -GameArgs @('--crop-jobs', '--large-ui')
Invoke-FallowCheck verify_farming_taming.gd -Resolution 1280x720 -QuitAfter 900 -Capture -GameArgs @('--skinned-tribesman-trial')
Invoke-FallowCheck verify_farming_taming.gd -Resolution 1280x720 -QuitAfter 900 -Capture -GameArgs @('--procedural-roster')

# 5. Asset & skinned rig gates (Forward+ display required)
Invoke-FallowCheck verify_glb_assets.gd -QuitAfter 600 -FixedFps 0 -Capture -GameArgs @('--require-gameplay-rig')
Invoke-FallowCheck verify_crag_born.gd -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture
Invoke-FallowCheck verify_crag_born.gd -QuitAfter 1800 -FixedFps 0 -GameArgs @('--check-default-roster')
Invoke-FallowCheck verify_crag_born.gd -QuitAfter 1800 -FixedFps 0 -GameArgs @('--check-default-roster', '--procedural-roster')
Invoke-FallowCheck verify_skinned_lineages.gd -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture
Invoke-FallowCheck verify_skinned_lineages.gd -QuitAfter 1800 -FixedFps 0 -GameArgs @('--procedural-roster')
Invoke-FallowCheck verify_valley_assets.gd -Resolution 1600x900 -QuitAfter 900 -FixedFps 0 -Capture
Invoke-FallowCheck res://scenes/asset_showcase.tscn -QuitAfter 600 -FixedFps 0 -Capture

# 6. Command-zoom combat cues and matched battle frames
Invoke-FallowCheck verify_audio_system.gd -Resolution 1280x720 -QuitAfter 900 -Capture -GameArgs @('--combat-cues')
Invoke-FallowCheck verify_audio_system.gd -Resolution 1280x720 -QuitAfter 900
Invoke-FallowCheck verify_equipment_system.gd -Resolution 1280x720 -QuitAfter 1000
Invoke-FallowCheck verify_arena_trials.gd -Resolution 1280x720 -QuitAfter 1400
Invoke-FallowCheck benchmark_campaign_frames.gd -Resolution 1280x720 -QuitAfter 650 -FixedFps 0 -DisableVsync -GameArgs @('--scenario=battle', '--warmup=45', '--samples=100')

# 7. River Fish Weir placement, work, and damage stages
Invoke-FallowCheck verify_river_fish_weir.gd -Resolution 1280x720 -QuitAfter 2350 -Capture
Invoke-FallowCheck verify_valley_assets.gd -Resolution 1280x720 -QuitAfter 1100 -Capture
Invoke-FallowCheck verify_campaign_save.gd -Resolution 1280x720 -QuitAfter 1100 -Driver d3d12

# 8. Map fog appearance, options, scouting and reload at both interface scales
Invoke-FallowCheck verify_map_fog.gd -Resolution 1280x720 -QuitAfter 1400 -Capture
Invoke-FallowCheck verify_map_fog.gd -Resolution 1280x720 -QuitAfter 1400 -Capture -GameArgs @('--large-ui')

# 9. Phase 10B Guard Base starting control
Invoke-FallowCheck benchmark_campaign_frames.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--scenario=battle-off', '--fixed-step', '--warmup=45', '--samples=600')
Invoke-FallowCheck verify_phase1_nav.gd -Resolution 1280x720 -QuitAfter 1100
Invoke-FallowCheck verify_crown_ridges.gd -Resolution 1280x720 -QuitAfter 4500

# 10. Phase 10C-1 dinosaur encounters (run the staged lineup command separately)
& $godot --headless --editor --path . --import
Invoke-FallowCheck verify_crown_ridges.gd -Resolution 1280x720 -QuitAfter 4500
Invoke-FallowCheck verify_valley_assets.gd -Resolution 1280x720 -QuitAfter 1100 -Capture
Invoke-FallowCheck verify_arena_trials.gd -Resolution 1280x720 -QuitAfter 1800
Invoke-FallowCheck verify_campaign_save.gd -Resolution 1280x720 -QuitAfter 1100 -Driver d3d12
Invoke-FallowCheck verify_campaign_save.gd -Resolution 960x540 -QuitAfter 1100

# 11. Phase 10C-2 wildcard landmarks (run the staged wildcard command separately)
& $godot --headless --editor --path . --import
Invoke-FallowCheck verify_wildcard_promotions.gd -Resolution 1280x720 -QuitAfter 1100 -Capture
Invoke-FallowCheck verify_crown_ridges.gd -Resolution 1280x720 -QuitAfter 4500
Invoke-FallowCheck verify_phase1_nav.gd -Resolution 1280x720 -QuitAfter 1100
Invoke-FallowCheck verify_warband_rally.gd -Resolution 1280x720 -QuitAfter 1600
Invoke-FallowCheck verify_valley_assets.gd -Resolution 1280x720 -QuitAfter 1100 -Capture
Invoke-FallowCheck verify_river_fish_weir.gd -Resolution 1280x720 -QuitAfter 2350 -Capture
Invoke-FallowCheck verify_campaign_save.gd -Resolution 1280x720 -QuitAfter 1100 -Driver d3d12

# 12. Phase 10C-3 Blood-Pit Arena (generate in a staged project first)
& $godot --headless --editor --path . --import
Invoke-FallowCheck verify_glb_assets.gd -Resolution 1600x900 -QuitAfter 950 -Capture -GameArgs @('--require-gameplay-rig')
Invoke-FallowCheck verify_arena_trials.gd -Resolution 1280x720 -QuitAfter 1800
Invoke-FallowCheck verify_phase1_nav.gd -Resolution 1280x720 -QuitAfter 1100
Invoke-FallowCheck verify_farming_taming.gd -Resolution 1280x720 -QuitAfter 1900 -GameArgs @('--crop-jobs')
Invoke-FallowCheck verify_campaign_save.gd -Resolution 1280x720 -QuitAfter 1100 -Driver d3d12

# 13. Phase 10C-4 audit reruns and retained Phase 10 checks
Invoke-FallowCheck verify_arena_trials.gd -Resolution 1280x720 -QuitAfter 1400
Invoke-FallowCheck verify_first_person_pov.gd -Resolution 1280x720 -QuitAfter 1400 -Capture
Invoke-FallowCheck verify_perks_leveling.gd -Resolution 1280x720 -QuitAfter 900
Invoke-FallowCheck verify_campaign_ui.gd -Resolution 1280x720 -QuitAfter 900 -Capture -GameArgs @('--large-ui')
Invoke-FallowCheck verify_first_person_pov.gd -Resolution 1280x720 -QuitAfter 1400 -Capture -GameArgs @('--skinned-tribesman-trial')
Invoke-FallowCheck verify_campaign_save.gd -QuitAfter 900
Invoke-FallowCheck verify_skinned_lineages.gd -Resolution 1280x720 -QuitAfter 1800 -Capture

# 14. Outstanding 1600×900 release checks at default graphics settings
Invoke-FallowCheck verify_arena_trials.gd -Resolution 1600x900 -QuitAfter 1400
Invoke-FallowCheck verify_first_person_pov.gd -Resolution 1600x900 -QuitAfter 1400 -Capture
Invoke-FallowCheck verify_perks_leveling.gd -Resolution 1600x900 -QuitAfter 900
Invoke-FallowCheck verify_campaign_ui.gd -Resolution 1600x900 -QuitAfter 900 -Capture -GameArgs @('--large-ui')
Invoke-FallowCheck verify_first_person_pov.gd -Resolution 1600x900 -QuitAfter 1400 -Capture -GameArgs @('--skinned-tribesman-trial')
```
