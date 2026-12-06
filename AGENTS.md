# Christ Fallow agent guide

Christ Fallow is a Stone Age 3D civilization game built with Godot 4.3, Forward+ Vulkan, and GDScript. The base viewport is 1600×900 with canvas_items stretch and expand aspect. Blender 4.5 LTS generates the imported GLBs.

## Working in this project

Work on the local `overhaul` branch. **O0–O18 and Post-O16 Tracks A, B, C, and D are complete**, including Crown Ridges, GV, G3, `overhaul-o10`, O11 Mounted Units (`20cf8d1`), **O12 Integration and Release** (`O12-rc1`), **O17** (`4518743`), **O18** (`6af7608`, packaged as `O18-rc1`), **O14 Living Tribe** (`f37e0f1`), **O15 Living Valley** (`4736b88`), **O16 Living Wilderness** (`cc3619a`), **Track A** (`60f8135`, `ee7f4fe`, `7b4c932` — O14F Generations/Households, O16 Dynamic Weather/Alphas, O18 Slingers), **Track B** (`ad0ed8d` — 96 headshot portraits, 24 GA-L/GA-C clips, 5 Slinger GLBs, 6 Stone Age OGGs, 96 regional outfits, 160 regional wildlife GLBs), **Track C** (`bd547ff`, `7cce191`, `f6f8644` — Daily Report & Disband Recruitment modals, HUD status pills, Chronicle, Custom Keybinds, 60-day soak, UI polish, and zero asset-lane drift), and **Track D** (`4946f9a`, `bff4682` — Late-Game Elder Shamans & Seasonal Festivals: *Gathering of the Bones*, *Harvest Festival*, and *Winter Mass*). [Resume handoff](docs/HANDOFF.md#resume-development) · [O12 release candidate](docs/ROADMAP.md#o12-windows-release-candidate-o12-rc1)

- Check `git status --short --branch` and require `git merge-base --is-ancestor overhaul-o0 overhaul` to exit `0`. Keep commits local, preserve existing CRLF or LF, and checkpoint before multi-file refactors. Run `git diff --check` and `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\check_binary_budget.ps1 -Staged` before committing.
- Binaries stay in plain Git. Limit each file to 25 MB, new music and ambience to OGG, heightmap tiles to 1.5 MB, and `assets/` to 200 MB. Install the budget hook in a fresh clone with `.\tools\install_git_hooks.ps1`. Commit tracked import sidecars alongside their assets. Keep test saves, probes, logs and captures in scratch. [O0 binary policy](docs/OVERHAUL_PLAN.md#o0--foundations-and-spikes)
- Follow an affected action from player input through state and HUD updates. Check both button and hotkey where both exist. Record the exact command, exercised flow, and outcome. Update this router when a player entry point or responsibility moves.

## Planning files

- [Handoff](docs/HANDOFF.md) · [Overhaul plan](docs/OVERHAUL_PLAN.md) · [O11 approved design](docs/O11_DESIGN.md) · [Release and regression commands](docs/ROADMAP.md#verification-gate-commands-windows-powershell)
- [Performance baseline](docs/PERFORMANCE.md) · [Asset space reduction](docs/design/ASSET_SPACE_REDUCTION.md) · [Refactor patterns](docs/REFACTOR.md) · [Historical archive](docs/archive/)
- [Opening Overhaul (O17)](docs/OPENING_OVERHAUL.md) · [Combat Overhaul (O18)](docs/COMBAT_OVERHAUL.md) · [Living Tribe (O14)](docs/LIVING_TRIBE.md) · [Living Valley (O15–O16)](docs/LIVING_VALLEY.md) · [Simulation architecture](docs/SIMULATION_ARCHITECTURE.md) · [Verification plan](docs/VERIFICATION_PLAN.md)
- [Player controls](README.md) · [Feature decisions](docs/CURRENT_FEATURES.md) · [Implemented gameplay](docs/FUTURE.md) · [Asset pipeline](tools/assets/README.md) · [Asset catalogue](tools/assets/CATALOG.md)

## Runtime flow

1. The title owns New Game, Continue, Load and Settings. `CampaignSession` mounts `scenes/main.tscn` and clears campaign references on Return to Title. The world, command system, player controller and HUD register with `GameState` in `_ready()`.
2. `GameState.start_new_campaign()` attaches the heightfield and navigation before initializing factions, diplomacy, the clock, the guide and exploration. `game_started` fires before entity population. Wait for population before using live buildings or the leader. Sight and guide refresh precede HUD activation.
3. `GameState` owns campaign pause, conquest, progression and player actions. The HUD routes shortcuts and drawer focus. `PlayerController` consults `blocks_world_input()` before consuming world input. `Preferences` persists settings independently of the campaign.
4. Continue, Load, F10 and Pause → Load Campaign all use `GameState.load_game()`. `CampaignSave` validates before live state changes. Restore layout and exploration, then terrain, entities, leader and rider. Restore the optional v5 `cave_expedition` state after the chieftain and mount; an active cave load prepares terrain and live sight at the exterior cave anchor, then safely restores or resnaps the interior arrival. Rebuild spatial state and live sight and restore combat commands before `campaign_loaded`. Open pending conquest after the signal.

## Quick file router

### Campaign and rules

- [project.godot](project.godot) — Autoloads, renderer, viewport and title entry.
- [TitleScreen](scripts/ui/title_screen.gd) · [CampaignSession](scripts/systems/campaign_session.gd) — Title menus and campaign mount/teardown.
- [GameState](scripts/core/game_state.gd) · [GameData](scripts/core/game_data.gd) — Campaign actions/signals and shared enums, balance and content.
- [CampaignSave](scripts/core/campaign_save.gd) · [CampaignStorage](scripts/core/campaign_storage.gd) — v5 validation and atomic save I/O, including optional seasonal deposit, winter encounter, and Cave Expedition state.
- [PerkSystem](scripts/core/perk_system.gd) · [ProgressionRules](scripts/core/progression_rules.gd) · [ColonyUpkeep](scripts/core/colony_upkeep.gd) · [FeralRecruitment](scripts/core/feral_recruitment.gd) — Tribal levels, milestones, perks, midnight rations, and O17 roaming feral & captive recruitment.
- [FarmingRules](scripts/core/farming_rules.gd) · [OutpostRules](scripts/core/outpost_rules.gd) — Crops, livestock, mounts and regional storage.
- [DiplomacyConquestRules](scripts/core/diplomacy_conquest_rules.gd) · [VassalageRules](scripts/core/vassalage_rules.gd) · [FactionRegistry](scripts/core/faction_registry.gd) · [SettlementRegistry](scripts/core/settlement_registry.gd) · [MigrationSystem](scripts/systems/migration_system.gd) · [WorldHistory](scripts/core/world_history.gd) — Relations, conquest/disband, persistent ruins, O15 dynamic factions, production % tribute, loyalty rebellions, resettlement and chronicle.
- [DailyCycle](scripts/core/daily_cycle.gd) · [DailyReport](scripts/core/daily_report.gd) · [ActivityRegistry](scripts/core/activity_registry.gd) · [HousingSystem](scripts/core/housing_system.gd) · [SocialSystem](scripts/core/social_system.gd) · [GenerationsSystem](scripts/core/generations_system.gd) · [WeatherSystem](scripts/core/weather_system.gd) — O14 6-band schedule, exhaustion sleep, provenance ledger, slot leases, explicit bed slots, sparse social bonds, O14F 4-day seasonal aging/Elders/Households, and O16 dynamic weather & rare alphas.
- [AnimalRaidDirector](scripts/core/animal_raid_director.gd) · [NomadicRaidDirector](scripts/core/nomadic_raid_director.gd) · [RaidParleyRules](scripts/core/raid_parley_rules.gd) — Pack movement and hunt rewards, nomadic survivor state, and one-time tribute for arriving settled raids.
- [FestivalSystem](scripts/core/festival_system.gd) — Track D dawn-to-dawn festivals, one consecrated Elder Shaman, raid override, and v5 festival state and boons.
- [ArenaRules](scripts/core/arena_rules.gd) · [ShrineRules](scripts/core/shrine_rules.gd) — Bouts and ritual encounters.
- [SoundManager](scripts/core/sound_manager.gd) · [Regional ambience](scripts/systems/regional_ambience.gd) · [Preferences](scripts/ui/preferences.gd) — Pooled action and order voices, eight crossfading region beds, cave beds and one-shots, calendar ambience and winter storms, and audio, UI, display and accessibility settings.
- [Terrain footsteps](scripts/core/terrain_footsteps.gd) · [Terrain appearance](scripts/core/overhaul_terrain_appearance.gd) — Chieftain footfall cues from physical decking, wading, roads and the visible winter snow mask.
- [Gathering rules](scripts/core/gathering_rules.gd) — Shared resource eligibility for Chieftain Interact and Awakening Guide targets.

### World and actors

- [FestivalDressing](scripts/systems/festival_dressing.gd) · [FestivalCutscene](scripts/systems/festival_cutscene.gd) — Temporary walkable hearth props and the ceremony camera. The HUD starts the same optional scene from Begin Ceremony or the Interact key at the hearth. Esc and Space complete the rite and restore the campaign.
- [WorldGenerator](scripts/systems/world_generator.gd) · [WorldPlacement](scripts/core/world_placement.gd) · [CaveExpedition](scripts/systems/cave_expedition.gd) — World population, teardown, terrain and seeded sites; the Hollow Jaw expedition and its [walkable layout](scripts/systems/hollow_jaw_layout.gd), isolated interior movement, camera and projectile collision, Hand.L torch loan, safe return, ambience and additive v5 restore. [Shrine guardian](scripts/systems/hollow_jaw_bear.gd) drives the brown bear's distance-matched gait and its swipe through a tracking windup, a committed line, a contact window with hit-stop, and recovery. [Cave dressing](scripts/systems/hollow_jaw_dressing.gd) fits Splitstone strata, pigment panels, seeps and lights around the room routes. [Cave wildlife](scripts/systems/hollow_jaw_fauna.gd) drives the lion, hyenas, bat and salamander. [WorldSites](scripts/systems/world_sites.gd) fits all four regional cave mouths, approaches and camera occluders.
- [Seasonal surface](scripts/systems/seasonal_surface.gd) · [Settlement props](scripts/systems/settlement_props.gd) — Calendar-swapped harvest art, seeded gathering landmarks and winter encounters, and dressing clearance after construction and restore.
- [SpatialIndex](scripts/core/spatial_index.gd) · [ValleyNavigation](scripts/core/valley_navigation.gd) — Spatial caches, obstacles and route queries.
- [Overhaul navigation](scripts/core/overhaul_navigation.gd) · [Ground motion](scripts/core/overhaul_ground_motion.gd) — Foot and large-mount route layers, slope and wade limits.
- [FactionController](scripts/systems/faction_controller.gd) · [ColonySimulation](scripts/core/colony_simulation.gd) · [TravellingGroups](scripts/core/travelling_groups.gd) — Live and distant rivals, physical raids, trade and scouts.
- [Colony abstract combat](scripts/core/colony_abstract_combat.gd) — Distant military power, raids, scouts and battle outcomes.
- [HumanUnit](scripts/entities/human_unit.gd) · [UnitCombatAI](scripts/entities/unit_combat_ai.gd) · [TacticalCombat](scripts/entities/tactical_combat.gd) · [UnitAIRoutines](scripts/entities/unit_ai_routines.gd) · [UnitStats](scripts/entities/unit_stats.gd) — Unit lifecycle, O18 tactical combat (blocking, slots, footwork, stun, ranged lanes), work and derived stats.
- [Equipment controls](scripts/ui/equipment_controls.gd) — Chieftain six-slot armory and tribesman resource upgrades shared by the Inspector, Colony Roster, and Households.
- [Phase 4 gear generator](tools/assets/overhaul/gen_post_track_d_gear.py) — Blender exports for rigid gear attachments and Weapon Crafting Station stages.
- [Human unit visuals](scripts/entities/human_unit_visuals.gd) · [Human unit serialization](scripts/entities/human_unit_serialization.gd) — Rigs, gear, age and household presentation, wounds, death and v5 snapshots.
- [PlayerController](scripts/entities/player_controller.gd) — Chieftain input, overworld movement, isolated cave movement and interactions, fists, and the equipment-dependent rock or javelin throw. With Hunting Bow equipped, hold the attack button to draw, release to shoot, or right-click to cancel. [Hunting Bow pose](scripts/entities/hunting_bow_pose.gd) shares the string and nock anchors between the world rig and camera viewmodel. Interact at a completed Weapon Crafting Station to open Colony → Crafting and handcraft Wooden Clubs or Stone Spears. In the cave, Interact and Torch follow the live Preferences bindings and preserve the borrowed Hand.L slot.
- [Player build mode](scripts/entities/player_build_mode.gd) · [Player camera rig](scripts/entities/player_camera_rig.gd) — Cursor-targeted blueprints, settlement orbit, direct first-person mouse look, rebindable third-person combat look (the overworld boom also stops at Hollow Jaw and cave-mouth landmark rock), menu and focus handoff, and Arena spectating; the cave bypasses overworld floor snaps and camera clamps while staying inside its chamber.
- [WildlifeEntity](scripts/entities/wildlife_entity.gd) · [WildlifeEcology](scripts/entities/wildlife_ecology.gd) · [RegionalWildlifeCatalog](scripts/core/regional_wildlife_catalog.gd) · [BuildingEntity](scripts/entities/building_entity.gd) — Seeded wildlife, O16 skittish/stealth/grazing/seasonal ecology, 160-species regional wildlife catalog with proximity visual streaming, livestock identity, construction and damage stages.
- [NPCBrain](scripts/entities/npc_brain.gd) — O14 deterministic traits, dynamic needs, evening society and off-duty relaxation.
- [Wildlife husbandry](scripts/entities/wildlife_husbandry.gd) — Taming, pen routing, training, harvest, mount eligibility and saddle reconstruction from the live seat anchor.
- [Ground riding](scripts/entities/ground_riding.gd) — Warrior bond eligibility, caps, links and saddle transitions.
- [Mounted steering](scripts/entities/mounted_steering.gd) — Turn rates, acceleration, Charge runs and wedge slots.
- [Mounted combat](scripts/entities/mounted_combat.gd) — Gallop, momentum, rider and mount hits, trample, horn charge and mount death.
- [Flight controller](scripts/entities/flight_controller.gd) — Takeoff, height band, flight stamina, landings and the flight home.
- [Scout autopilot](scripts/entities/scout_autopilot.gd) — The Scout order, lap, rests and return.
- [Mounted records](scripts/core/mounted_records.gd) · [Air routes](scripts/core/air_routes.gd) — Mounts inside rider records and straight scout routes off camera.
- [Rival mounts](scripts/core/rival_mounts.gd) — Rival acquisition, recorded drill, rest and care, and mounted power and speed.
- [CombatVFX](scripts/core/combat_vfx.gd) · [MeshFactory](scripts/core/mesh_factory.gd) — Hit feedback and imported/procedural meshes.

### UI

- [HUDController](scripts/ui/hud_controller.gd) · [HUDPanels](scripts/ui/hud_panels.gd) — HUD input, panels, guide and world-input blocking.
- [RaidParleyCutscene](scripts/systems/raid_parley_cutscene.gd) — Settled raid arrival camera and four choices. Escape and Refuse & Fight resolve through the same action. The nomadic survivor picker opens through CampaignOverlays.
- [CampaignOverlays](scripts/ui/campaign_overlays.gd) · [FallowTheme](scripts/ui/fallow_theme.gd) — Pause, conquest, results and Bone Ledger / War Drum presentation.
- [BuildDrawer](scripts/ui/drawers/build_drawer.gd) · [ColonyDrawer](scripts/ui/drawers/colony_drawer.gd) — Building catalogue and Colony navigation, roster and crafting.
- [Colony herds and outposts](scripts/ui/drawers/colony_drawer_herds.gd) · [Colony Arena](scripts/ui/drawers/colony_drawer_arena.gd) · [Colony Households](scripts/ui/drawers/colony_drawer_households.gd) · [Colony Chronicle](scripts/ui/drawers/colony_drawer_chronicle.gd) · [VillagerPortraits](scripts/ui/villager_portraits.gd) — Section builders, households/profiles/portraits, chronicle ledger, workforce readouts and bout controls.
- [UnitInspector](scripts/ui/unit_inspector.gd) · [World Map](scripts/ui/world_map_overlay.gd) · [Valley Radar](scripts/ui/minimap_widget.gd) — Unit status, routes, fog, Rally and live sight; cave visits keep the leader marker, route origin and map focus at the safe exterior anchor.

### Verification entry points

- [Raid Types](scripts/tools/verify_raid_types.gd) — Animal attacks and alpha rewards, nomadic recruitment and dispersal, settled parley outcomes and v5 round-trips.
- [Seasonal Festivals](scripts/tools/verify_seasonal_festivals.gd) — Track D calendar, consecration via Households and Inspector, aura, raid safety, both ceremony inputs and hosts, camera restoration, and legacy v5 reload.
- [Campaign UI](scripts/tools/verify_campaign_ui.gd) · [Opening](scripts/tools/verify_opening_tutorial.gd) · [Save](scripts/tools/verify_campaign_save.gd) — Title, HUD, guide, reload and v5 state.
- [Map Fog](scripts/tools/verify_map_fog.gd) · [Rally](scripts/tools/verify_warband_rally.gd) · [Grounding](scripts/tools/verify_overhaul_grounding.gd) — Navigation, exploration and tactical input.
- [POV](scripts/tools/verify_first_person_pov.gd) · [Chieftain combat](scripts/tools/verify_chieftain_combat.gd) · [Tactical combat](scripts/tools/verify_tactical_combat.gd) · [Downed combat](scripts/tools/verify_downed_combat.gd) · [Combat feedback](scripts/tools/verify_combat_feedback.gd) — Camera/input, O18 tactical combat, contact, casualties and wounds.
- [Farming and mounts](scripts/tools/verify_farming_taming.gd) · [Mounted units](scripts/tools/verify_mounted_units.gd) · [Flight](scripts/tools/verify_flight.gd) · [Flight POV](scripts/tools/verify_flight_pov.gd) · [Sky scouts](scripts/tools/verify_sky_scouts.gd) · [Rival mounts](scripts/tools/verify_rival_mounts.gd) · [Fish Weir](scripts/tools/verify_river_fish_weir.gd) · [Arena](scripts/tools/verify_arena_trials.gd) · [Equipment](scripts/tools/verify_equipment_system.gd) — Colony features through live entry points.
- [Distant colonies](scripts/tools/verify_distant_colonies.gd) · [Travelling groups](scripts/tools/verify_travelling_groups.gd) · [Raid pressure](scripts/tools/verify_o4b_pressure.gd) · [Pacing](scripts/tools/verify_o4b_pacing.gd) — Simulation parity, conservation and campaign timing.
- [World systems](scripts/tools/verify_world_systems.gd) · [Progression](scripts/tools/verify_overhaul_progression.gd) · [Skinned lineages](scripts/tools/verify_skinned_lineages.gd) · [Frame benchmark](scripts/tools/benchmark_campaign_frames.gd) — Seeded world, XP, rigs and rendered/fixed-step timings.
- [Cave Expedition](scripts/tools/verify_cave_expedition.gd) · [Cave threshold](scripts/tools/verify_cave_threshold.gd) · [Shrine encounter](scripts/tools/verify_shrine_encounter.gd) · [Cave persistence](scripts/tools/verify_cave_persistence.gd) — Hollow Jaw entry, Hand.L torch loan, safe chamber edges, audio/light, traversal and encounters, torch-and-spear combat against cave walls and knockback, save fallbacks, F9/F10 and cold Continue; all four regional mouths and landmarks, with approach and retreat in both views on representative slopes; the Shrine Cavern sample lit and unlit, collision against the visible stone, and the guardian's clips, circling, dodging, guarding, javelin flinch, death, offering and lit shortcut; and a real expedition's guardian defeat, offering, Chronicle entries and open shortcut across warm F9/F10 and cold Continue, both inside the cave and outside after retreat, with no repeated rewards. [Rollout capture](scripts/tools/capture_hollow_jaw_rollout.gd) records matched first- and third-person views of each exterior and interior, the wildlife poses and the interior rock fit.
- [Living Tribe](scripts/tools/verify_living_tribe.gd) · [Living Valley](scripts/tools/verify_living_valley.gd) · [Living Wilderness](scripts/tools/verify_living_wilderness.gd) · [Long Campaign Soak](scripts/tools/verify_long_campaign.gd) — O14/O14F daily cycle/generations/portraits/UI, O15 dynamic factions/vassals/ruins/disband recruitment, O16 stealth/weather/regional wildlife, and 60-day multi-season soak.

## Godot 4.3 & repo engineering conventions

- Keep the dependency graph acyclic. Use `const Helper = preload("res://...")` with stateless static functions and no `class_name`. An untyped owner argument avoids a cyclic preload. Keep caller signatures, verifier-read properties, signals, and lifecycle on the owning script.
- Use explicit types when reading from untyped `Dictionary` or `Array` entries, dynamic owner members, or `node.get("prop")`. Use `== true` or `!= null` for nullable flags. When replacing container children, call `container.remove_child(c)` before `c.queue_free()`.
- `GameState` rebuilds `spatial_index` and `valley_nav` after population or restore and clears both on teardown. Live entities register in setup and unregister on death, rubble or exit. Update XZ cells on movement and keep faction/leader setters wired to cached queries. Test teleports must update the index before a same-frame query.
- Constructed solid buildings register ref-counted navigation obstacles. Rubble and exit remove them. Crop Fields, Animal Pens and the Arena stay walkable. Deep water is solid outside authored crossings. Routed units replan on target movement, obstacle revisions or stalls.
- Use `get_faction_units()` and `get_faction_buildings()` for faction queries and `FactionController` for standard spawns. Use `get_faction_buildings(faction_id, "", true)` for all completed building types.
- Save v5 supports Crown Ridges only. Preserve keys, defaults, stable IDs, spawn/restore order, and warm and cold load behavior. Normalize numeric JSON IDs and counters, and encode positions as numeric arrays. Validate every approved new field and handle its absence. Rebuild live fog from actors. Old v5 files without exploration default to fog on.
- Manual pause is a `GameState` action. Pending conquest owns its pause until resolved. World input and timers must respect campaign start, pause, and campaign end.
- The 1,200-second day and Peace Buffer start at 07:30. Festival schedules, dressing, and boon expiry change at 06:00 dawn. Midnight advances the date, rations, tribute and truces. Skip hides the Awakening Guide while the Peace Buffer continues. Work and crop claims are transient. Save cargo and progress through their existing fields.

## Verification on Windows

Use the Godot 4.3 console executable from `GODOT_EXE` or the default under `%LOCALAPPDATA%\Godot\Godot_v4.3-stable_win64_console.exe`. In a fresh checkout populate imports with `& $godot --headless --editor --path . --import` before launching Forward+.

Use `%TEMP%\cfo10w30\run-case.ps1` or `regress.ps1` for Forward+ verification. Both use the shared `%TEMP%\cf-vulkan-gpu.lock` and fresh `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` per case. Run one Vulkan process at a time. Target the active project explicitly and use a 60,000-frame limit so title-entry cases can prepare Crown Ridges.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id <unique-id> `
  -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000 `
  -Script res://scripts/tools/verify_campaign_ui.gd -CaseArgs @('--large-ui')
```

Read `exit.txt` and `console.log`. Require exit `0`, the suite's explicit pass marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines. Log driver diagnostics separately. `verify_glb_assets.gd` and `verify_valley_assets.gd` now pass cleanly with zero drift. Rally passes 50 checks and may log known O10 Vulkan buffer errors during its disabled render-loop reload. [Baseline and exceptions](docs/HANDOFF.md#2-verified-baseline)
