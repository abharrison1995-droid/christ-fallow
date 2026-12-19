# Christ Fallow agent guide

Christ Fallow is a Stone Age 3D civilization game built with Godot 4.8, Forward+ Vulkan and GDScript. The base viewport is 1600×900 with canvas_items stretch and expand aspect. Blender 4.5 LTS generates the imported GLBs.

## Working in this project

- Work on the local `overhaul` branch. Check `git status --short --branch` and require `git merge-base --is-ancestor overhaul-o0 overhaul` to exit `0`. Keep commits local.
- Preserve each file's CRLF or LF ([.gitattributes](.gitattributes) records them). Checkpoint before multi-file refactors.
- Before committing, run `git diff --check` and `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\check_binary_budget.ps1 -Staged`.
- Binaries stay in plain Git: at most 25 MB a file, music and ambience as OGG, heightmap tiles at most 1.5 MB, and `assets/` at most 300 MB (temporary overhaul cap; trim back to 200 MB before the first functional V1 release). Install the budget hook in a fresh clone with `.\tools\install_git_hooks.ps1`. Commit `.import` sidecars with their assets. Keep test saves, probes, logs and captures in scratch.
- Settlement and building assets have a maximum of **1,300 triangles** per prop or visible building state at the highest detail. The owner allows up to 10% over (1,430) on 15 Dec 2026; anything beyond that is rebuilt. Include the heaviest compatible dressing and stock variants in each state. Check new and reworked exports with `tools/assets/verify_settlement_triangles.py` before promotion. The [settlement overhaul plan](docs/design/SETTLEMENT_ASSET_OVERHAUL.md) tracks existing over-budget assets.
- Include an adult tribesman at gameplay scale in settlement asset review images. Keep the same scale reference for before and after views.
- Follow an affected action from player input through state and HUD updates, and check both the button and the hotkey where both exist. Record the command, the exercised flow and the outcome. Update this router when an entry point or responsibility moves.

## Planning files

- [Handoff](docs/HANDOFF.md) · [V1 queue](docs/V1_QUEUE.md) · [Playtests](docs/PLAYTESTS.md) · [Verification](docs/VERIFICATION.md) · [Refactor patterns](docs/REFACTOR.md) · [Performance](docs/PERFORMANCE.md)
- Track specs are under [docs/design](docs/design/); the queue's track table says which spec each job uses.
- [Player controls](README.md) · [Asset pipeline](tools/assets/README.md) · [Asset catalogue](tools/assets/CATALOG.md) · [Job reviews](docs/reviews/) · [Pre-V1 archive](docs/archive/pre-v1/) · [Older archive](docs/archive/)

## Runtime flow

1. The title owns New Game, Continue, Load, the Custom Battle builder and Settings. `CampaignSession` mounts `scenes/main.tscn` and clears campaign references on Return to Title. The world, command system, player controller and HUD register with `GameState` in `_ready()`.
2. `GameState.start_new_campaign()` attaches the heightfield and navigation, then initializes factions, diplomacy, the clock, the guide and exploration. `game_started` fires before entity population, so wait for population before using live buildings or the leader. The default "Awaken at the Waking Hollow" then runs `OpeningCavern.begin_new_campaign()`; `GameState.is_world_held()` freezes the clock, Peace Buffer, raids and rivals until the player leaves the cave.
3. `GameState` owns campaign pause, conquest, progression and player actions. The HUD routes shortcuts and drawer focus. `PlayerController` consults `blocks_world_input()` before consuming world input. `Preferences` persists settings apart from the campaign.
4. Custom Battle mounts the same scene through `CustomBattleSession` and `GameState.start_custom_battle()`, which sets `session_kind` to `"custom_battle"`. `save_game()`, `load_game()`, `sleep_until_dawn()` and `start_new_campaign()` refuse in that mode, so F9, F10, the Pause buttons, sleep and its autosave never touch the campaign slot. The clock, raids, rivals, colonies, the guide, daily reports, festivals and the Chronicle stay off. Return to Title runs `end_campaign()`, which restores the campaign session.
5. Continue, Load, F10 and Pause → Load Campaign all use `GameState.load_game()`. `CampaignSave` validates before live state changes. Restore layout and exploration, then terrain, entities, leader and rider, then the optional v5 `cave_expedition` and `opening_cavern` states. Rebuild spatial state and live sight and restore combat commands before `campaign_loaded`; open pending conquest after it.

## File router

Paths are under `scripts/` unless shown. Verifier-facing methods stay on the owner even where a helper does the work.

### Campaign and rules (`core/`, plus the named `systems/` and `ui/` files)

- [project.godot](project.godot) — Autoloads, renderer, viewport and title entry.
- `ui/title_screen.gd` · `ui/awakening_screen.gd` · `chieftain_profile.gd` · `entities/unit_look.gd` · `systems/campaign_session.gd` — Title menus; Create Your Chieftain (Peaksmen behind `GameData.SHOW_PEAKSMEN_IN_CREATOR`) and its body, skin tone, face, starter attire and voice rules, plus the QA `--chieftain-lineage=`, `--chieftain-skin=`, `--chieftain-face=` and `--chieftain-attire=` args; skin tones and face paint on the merged mesh; campaign mount and teardown.
- `ui/battle_builder.gd` · `systems/battle_field.gd` · `systems/custom_battle_session.gd` · `battle_points.gd` · `battle_fill.gd` — Two army editors, formation and raid targets, the Custom Battle session (mount, Chieftain fall, loss tracking through HumanUnit.battle_casualty, frozen results, rematch, teardown), the points model (class × level and rank factor plus the six gear slots, T0–T3 presets, the free basic Chieftain) and the optimal seeded random fill with rerolls. The session guards are on `GameState`.
- `game_state.gd` · `game_data.gd` — Campaign actions and signals; enums, balance and content.
- `GameData.FAITH_ENABLED` · `patron_of()` · `tenets_of()` · `active_resource_keys()` — The Job 29 Faith switch, off for solo V1. Read patron gods and tenets through these helpers, never `faction["patron_god"]` or `faction["tenets"]` directly, so their effects stay neutral while the stored fields keep saving. `GameState.add_resource()` ignores Faith while it is off. `--faith-enabled` turns it on for a QA run.
- `GameState.actor_slot()` · `active_interior(actor)` · `entities/remote_input_controller.gd` · `verify_host_actions.gd` — N2 host-side input adapter. Guest melee uses attack to hold the right hand, drag to move it and release to let go. Never accept an actor or slot from the wire. The host binds its own unit. Keep movement, combat and placement in the existing controller and build paths.
- `GameState.register_second_player()` · `combat_command_system.gd` · `verify_player_slots.gd` — Slot 1 follows the Chieftain. Use `for_slot(2)` for the guest command context. Transfer through `GameState.transfer_warrior()`. Campaign data stores only the guest token hash.
- `campaign_save.gd` · `campaign_storage.gd` — v5 validation and normalization; atomic save I/O.
- `perk_system.gd` · `progression_rules.gd` · `colony_upkeep.gd` · `feral_recruitment.gd` — Levels, perks, rations, feral and captive recruiting.
- `farming_rules.gd` · `outpost_rules.gd` — Crops, livestock, mounts and regional storage.
- `diplomacy_conquest_rules.gd` · `vassalage_rules.gd` · `faction_registry.gd` · `settlement_registry.gd` · `systems/migration_system.gd` · `world_history.gd` — Relations, conquest, dynamic factions, tribute, ruins and the chronicle.
- `daily_cycle.gd` · `daily_report.gd` · `activity_registry.gd` · `housing_system.gd` · `social_system.gd` · `generations_system.gd` · `weather_system.gd` — Schedule, sleep, ledger, beds, bonds, aging and weather.
- `animal_raid_director.gd` · `nomadic_raid_director.gd` · `raid_parley_rules.gd` · `festival_system.gd` · `arena_rules.gd` · `shrine_rules.gd` — Raids, parley tribute, festivals, bouts and rituals.
- `sound_manager.gd` · `systems/regional_ambience.gd` · `ui/preferences.gd` · `terrain_footsteps.gd` · `overhaul_terrain_appearance.gd` — Cues, ambience beds (Crown Peaks keeps only the winter seasonal bed), settings and keybinds, footfalls, the snow mask with its per-region snowline drop, and the seasonal ground tint.
- `gathering_rules.gd` · `player_gathering.gd` — Hand-collect and swing eligibility; player nodes (`pn:<n>`: swing trees and rocks, hand pickups at camp and eight roadside resource sites). `GameState.harvest_player_node()` is the single harvest authority.
- `wild_bands.gd` · `wild_band_placement.gd` · `wild_band_life.gd` · `entities/wild_band_activity.gd` — Campaign band records, seeded homes and reserves, distance streaming (members and the `WildBandCamps` camp dressing), disposition, the midnight band life (refill, relevel, takeovers, re-forming) and the exterior feral schedule. `world_generator.gd` restores linked actors and places the NPC-only forage patches.
- `systems/solid_props.gd` — The Chieftain-only solid layer (16), streamed dressing bodies, the walker grid (`steer`, `clearance`), node body registration and standing state, and Build footprint checks (`footprint_obstruction`).

### World and actors (`systems/`, `core/`, `entities/`)

- `systems/world_generator.gd` · `systems/world_spawners.gd` · `core/world_placement.gd` · `systems/world_sites.gd` — Population, teardown, terrain, seeded sites and cave mouths; wildlife, apex, winter and daily-wanderer spawns.
- `systems/cave_expedition.gd` and `systems/hollow_jaw_{layout,bear,dressing,fauna}.gd` — Hollow Jaw: isolated interior, Hand.L torch loan, guardian, dressing, wildlife and v5 restore.
- `systems/opening_cavern.gd`, `systems/opening_cavern_{layout,foes,boss,dressing}.gd` · `systems/cave_shell.gd` — The Waking Hollow, Bone-Tooth (frames handed over by `HumanUnit`), its room dressing, lights and daylight shafts (`tools/capture_waking_hollow_rooms.gd` tours the rooms for captures and frame times) and the shared Splitstone shell. `GameState.active_interior()` routes queries to the live interior.
- `systems/cave_interior_common.gd` — Both interiors' teleport and spatial sync, safe exterior search, rock rays and ground aim.
- `systems/festival_dressing.gd` · `systems/festival_cutscene.gd` · `systems/seasonal_surface.gd` · `systems/settlement_props.gd` — Festival props and camera, seasonal art, landmarks, winter encounters (`WorldSpawners.winter_encounter_ground()` picks their snowy spot beside a road), dressing clearance (the front lane and each building's worker band, `WORK_REACH`) and the walkable band camp (`mount_band_camp`).
- `core/spatial_index.gd` · `core/valley_navigation.gd` · `core/overhaul_navigation.gd` · `core/overhaul_ground_motion.gd` — Spatial caches, obstacles, routes and ground movers.
- `systems/faction_controller.gd` · `core/colony_simulation.gd` · `core/colony_abstract_combat.gd` · `core/travelling_groups.gd` — Live and distant rivals, raids, trade and scouts.
- `entities/human_unit.gd` and `unit_combat_ai.gd`, `tactical_combat.gd`, `unit_ai_routines.gd`, `unit_stats.gd`, `npc_brain.gd`, `human_unit_visuals.gd`, `human_unit_serialization.gd`, `carry_load.gd` — Unit lifecycle, combat, work, stats, needs, rigs, snapshots and the carried-cargo prop.
- `entities/crag_born_trial.gd` · `entities/skinned_tribesman_trial.gd` — The shared skinned rig: lineage, curated and regional bodies, role gear, merged materials and the tribal uniform overlay. `GameState.tribal_attire_for()` decides who wears the uniform; `tools/assets/generate_tribal_uniform.py` builds it.
- `entities/player_controller.gd` · `entities/combat_mobility.gd` — Chieftain input, movement, cave movement, mounts, flight, throws and the Hunting Bow (`hunting_bow_pose.gd`). The controller owns foot roll and jump input. The shared helper provides timing, ground contact and the plunge arc. `tactical_combat.gd` checks NPC mobility bounds.
- `entities/physical_throw.gd` · `entities/projectile_3d.gd` · `entities/projectile_impact.gd` — K1i held javelin and sling motion, ray travel, physical part contacts, raised shields and weapon deflection. `player_controller.gd` routes held shots (middle mouse or Y, also left mouse for bow and sling) and F quick throw. `hud_panels.gd` shows release cues. `human_unit_visuals.gd` attaches embedded shafts. Use `verify_physical_combat.gd --k1i-only` or `--movie-k1i` for checks and review clips.
- `entities/player_interaction.gd` · `entities/player_combat_sweep.gd` — Interact routing, prompts and unit inspection; melee and harvest sweep contact, cleave targets and the first-person aim point.
- `entities/held_melee.gd` · `entities/chieftain_combat.gd` · `entities/first_person_viewmodel.gd` · `entities/crag_born_trial.gd` — K0 held melee in the historical trial. The held stroke drives both the sweep and the right arm. `tools/play_k0.ps1` launches `scripts/tools/verify_held_melee.gd --play` with isolated application data; `tools/capture_k0_clips.gd` records the review clips.
- `entities/first_person_viewmodel.gd` · `entities/first_person_arms.gd` · `entities/first_person_weapon_pose.gd` · `entities/crag_born_trial.gd` — Job 31A camera-space arm geometry, creator skin and attire, separate hand and weapon returns, and third-person joint recovery. `player_camera_rig.gd` keeps the returning Stone Spear clear of cave rock. The free offhand supports long spears from equip through recovery. `first_person_arms.gd` aligns palms and wrists to the rendered handle. Add `--only=grips` to the 31A movie for six grip comparisons. `solid_weapon_melee.gd` maps unarmed drags to guard, jab and hook targets and ends contact on release. `tools/verify_physical_combat.gd --movie-31a` records the comparison takes. Add `--only=swings` for on-foot club, cleaver and knife grips through contact and recovery, `--only=swing-close` for close contact, or `--only=spears` for all five spear sweeps and thrusts.
- `entities/weapon_geometry.gd` · `entities/solid_weapon_melee.gd` · `tools/verify_physical_combat.gd` — K1b solid physical weapon melee (Jolt Physics with `velocity_steps=30`, Fists and compact `1.74 m` Stone Spear, LMB/RMB/2H + rebindable `T` thrust, momentum-driven 3-band hits + Chieftain level scaling, `< 3 cm` surface stops on bodies, offhand shields and real Waking Hollow walls, optional Settings aim reticle off by default). K1f uses physical melee by default for all ten on-foot melee loadouts. `verify_physical_combat.gd --play` opens live playtesting and `--movie-k1c` records K1c review clips.
- `core/game_data.gd` · `entities/weapon_geometry.gd` · `entities/npc_duel_ai.gd` · `ui/drawers/colony_drawer.gd` — K1h named recipes, assembled melee presets, edge and point contact, long spear grip and NPC attack sets. The physical sweep and NPC swing resolve a per-contact copy before armour. `verify_physical_combat.gd --k1h-only` checks all four ladders and the bench. Use `--movie-k1h` for review clips.
- `entities/physical_armour.gd` · `entities/physical_body.gd` · `entities/skinned_tribesman_trial.gd` — K1g part coverage, glancing angle, impact transfer and swing stamina for the Chieftain and Tier A. The solid weapon and NPC sweeps use capsule or posed skin normals. `human_unit.gd` applies the impulse reduction separately from HP resistance. `verify_physical_combat.gd --movie-k1g` checks armour and records matched helmet strikes.
- `entities/physical_chieftain.gd` · `entities/player_controller.gd` · `entities/player_camera_rig.gd` — K1e local Chieftain and K1f mouse, keyboard and gamepad input. The player has a reserved body outside the six NPCs. Its centre of mass leads ground movement. The capsule takes over for rolls, jumps, plunges, riding and flight. Cave teleports rebuild the body. Q/E hold grabs (E prefers an Interact prompt), X kicks and N casts a blessing with Faith enabled. `verify_physical_combat.gd --k1e-only` runs the focused checks and `--movie-k1e` records review clips. Use `--k1f-only` for the weapon and controller checks and `--movie-k1f` for the review. Saddle and plunge attacks keep their clip clock. Use `--movie-k1f-bosses` for the matched boss strikes. A10 remains outstanding.
- `entities/physical_body.gd` · `entities/physical_body_pose.gd` · `entities/physical_tier_manager.gd` · `entities/procedural_hit_reaction.gd` · `entities/npc_duel_ai.gd` — K1c physical NPCs and upgraded melee AI: Tier A live 12-bone Jolt ragdoll bodies (up to 6 active combat NPCs within 25 m, melee first, 1 build per build window, 2.0 s hysteresis, Chieftain opponents prioritized, zero-flush local pose capture, Jolt angular velocity motors on arms, head and chest, staggered 30 Hz implicit PD for spine and legs), Tier B lightweight damped bone hit spring (`0.3–0.6 s` settle), Tier C untouched beyond 25 m, and weapon-appropriate multi-angle enemy attacks, directional shield guard tracking the Chieftain's live weapon, and rank 3+ readable feints.
- `entities/physical_recovery.gd` · `entities/physical_body.gd` · `entities/human_unit.gd` — K1d Tier A hit threshold (`should_fall`), transient loss of attack and guard, limp ground contact, chest-selected rise and live-body death. Falling and dead bodies occupy their slot through recovery or corpse pose capture. `tools/extract_village_clips.gd --set=getup` accepts approved A10 clips. Until then the rig uses provisional reversed falls. `tools/verify_physical_combat.gd --movie-k1d` records the review.
- `entities/human_ragdoll.gd` · `entities/npc_melee_swing.gd` — Tier B/C death ragdoll (`PhysicalBoneSimulator3D`, within 25 m of the Chieftain or camera, one build per physics frame) and solid NPC melee sweeps (stop on first body, raised heavy shield, wall, or Chieftain solid weapon parry with Tier A attacker arm recoil and shield brace impulse).
- `entities/player_build_mode.gd` · `entities/player_camera_rig.gd` · `ui/equipment_controls.gd` — Blueprints and footprint refusal; cameras; the six-slot armory.
- `entities/wildlife_entity.gd` · `wildlife_ecology.gd` · `wildlife_husbandry.gd` · `core/regional_wildlife_catalog.gd` · `entities/building_entity.gd` — Wildlife, taming, the species catalogue, and building stages.
- `entities/ground_riding.gd` · `mounted_steering.gd` · `mounted_combat.gd` · `flight_controller.gd` · `scout_autopilot.gd` · `core/mounted_records.gd` · `core/air_routes.gd` · `core/rival_mounts.gd` — Saddles, steering, mounted hits, flight, scouting and off-camera mounts.
- `core/boss_mechanics.gd` · `core/combat_vfx.gd` · `core/mesh_factory.gd` — Boss HP phases, committed attacks, terrain-shaped warnings, projectile cover, hit feedback and meshes. Wildlife, the shrine bear, Bone-Tooth and Arena champions keep their encounter rules and tick the shared attacks.

### UI (`ui/`)

- `hud_controller.gd` · `hud_panels.gd` · `boss_health_bar.gd` · `ui/world_prompts_overlay.gd` — HUD input, panels, guide, encounter health and phase display, world-input blocking, and crisp 2D projected world nameplates + floating Interact keycap (layer 2, above PSX and below `UILayer` layer 3).
- `campaign_overlays.gd` · `fallow_theme.gd` · `ochre_hud.gd` · `systems/raid_parley_cutscene.gd` — Pause, conquest, results, the Ochre & Bone theme (built in code) and its HUD kit, and raid parley.
- `ui/drawers/build_drawer.gd` · `ui/drawers/build_skin.gd` · `ui/drawers/colony_drawer.gd` and its `_herds`, `_arena`, `_households` and `_chronicle` sections · `villager_portraits.gd` · `ui/live_portrait.gd` — Drawers; stock portraits and the Chieftain's cached live render.
- `unit_inspector.gd` · `world_map_overlay.gd` · `minimap_widget.gd` — Unit status, map, fog, Rally and radar.

### Verification

Verifiers live in `tools/`; `tools/verify_harness.gd` holds their shared static helpers. `tools/verify_opening_cavern.gd` covers New Game through the Campfire, save and reload, Skip and refusing Brok. [VERIFICATION.md](docs/VERIFICATION.md) lists the gate set for each area, suite options and known baseline exceptions.

## Godot 4.8 & repo engineering conventions

- Keep the dependency graph acyclic. Use `const Helper = preload("res://...")` with stateless static functions and no `class_name`. An untyped owner argument avoids a cyclic preload. Keep caller signatures, verifier-read properties, signals and lifecycle on the owning script. [Refactor patterns](docs/REFACTOR.md)
- Use explicit types when reading untyped `Dictionary` or `Array` entries, dynamic owner members, or `node.get("prop")`. Use `== true` or `!= null` for nullable flags. Call `container.remove_child(c)` before `c.queue_free()`.
- `GameState` rebuilds `spatial_index` and `valley_nav` after population or restore and clears both on teardown. Live entities register in setup and unregister on death, rubble or exit. Test teleports must update the index before a same-frame query.
- Constructed solid buildings register ref-counted navigation obstacles. Crop Fields, Animal Pens and the Arena stay walkable. Deep water is solid outside authored crossings. Routed units replan on target movement, obstacle revisions or stalls.
- Use `get_faction_units()` and `get_faction_buildings()` for faction queries, and `FactionController` for standard spawns.
- Save v5 supports Crown Ridges only. Preserve keys, defaults, stable IDs, spawn and restore order, and warm and cold loads. Validate every new optional field and handle its absence. Encode positions as numeric arrays.
- Manual pause is a `GameState` action. World input and timers respect campaign start, pause and end.
- The 1,200-second day and Peace Buffer start at 07:30. Festivals change at 06:00. Midnight advances the date, rations, tribute and truces.

## Verification on Windows

Run one Vulkan Forward+ process at a time through `%TEMP%\cfo10w30\run-case.ps1`, which takes the shared GPU lock and gives each case fresh application data. Use a 60,000-frame limit and target the project explicitly.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id <unique-id> `
  -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000 `
  -Script res://scripts/tools/verify_campaign_ui.gd -CaseArgs @('--large-ui')
```

Require exit `0`, the suite's pass marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines in `console.log` and `stderr.log`. Verifier input keeps working when the test window loses desktop focus (`PlayerController.follow_window_focus` is off under a scripted main loop). An exit of `-1073741819` after `error -10` lines in `godot.log` points to the GPU driver first. [Runner, gate sets and baseline exceptions](docs/VERIFICATION.md)
