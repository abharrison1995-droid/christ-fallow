# Physical gathering and Phase 6R overworld redo

> Tickets R0–R4 and G0–G5, Jobs 1, 2, 5, 16, 17 and 18. Split from the V1 additions plan on 7 Dec 2026. Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> Code references name the file and symbol. They were resolved at baseline `8b9adb0` and point to the modules split out before Job 4 (7 Dec 2026).

## What exists and what's missing

### 1A. Phase 6R quality redo

| Exists | Where |
|---|---|
| Seasonal tree and berry swaps, 8 seasonal deposits, winter mammoth and rhino | `seasonal_surface.gd` `PICKS` `DEPOSITS` `WINTER_TYPES`, `world_generator.gd` `_spawn_seasonal_sites()` `_refresh_season()`, `world_spawners.gd` `spawn_winter_encounters()` |
| Winter encounters placed once per year, 56 m from the ridge and peaks outposts | `world_spawners.gd` `spawn_winter_encounters()` (`winter_encounter_year`) |
| Snow mask and snow footsteps from shared coverage | `overhaul_terrain_appearance.gd`, `terrain_footsteps.gd` (Phase 6 review item 2) |
| Regional ambience beds and crossfades | `regional_ambience.gd` |
| Prop clearance rechecked after construction and restore | `world_generator.gd` `refresh_settlement_props_around()` `refresh_all_settlement_props()`, `settlement_props.gd` |
| Repeatable capture pattern | `capture_hollow_jaw_rollout.gd`, `benchmark_campaign_frames.gd` |

**Missing:** a same-seed overworld audit harness. Nothing captures a settlement, a gather site, a snow boundary and a mounted route in both views and all four seasons, with matched frame times. There is also no keep/rework/remove record for the Phase 6 assets.

### 1B. Physical gathering

| Exists | Where |
|---|---|
| Interact grants yield for TREE, STONE, FLINT and BERRY_BUSH with no depletion, 0.45 s cooldown | `player_interaction.gd` `try_interact_or_harvest()` |
| A nearby resource can block the feral food offer through the `closer_resource` check | `player_interaction.gd` `try_interact_or_harvest()` |
| Shared eligibility for the guide and Interact | `gathering_rules.gd` `HARVESTABLE_NODE_TYPES` `can_harvest()` |
| Resource nodes are anonymous, have no collider, aren't saved and regenerate from the seed | `world_generator.gd` `_spawn_resources_and_caves()`, `_spawn_resource_cluster()` `_dry_spawn_point()` `_spawn_resource_node()` |
| NPC workers, rival factions, colony simulation, wildlife cover and the cave all read the same nodes | `unit_ai_routines.gd` `_run_gatherer_work()`, `find_nearest_resource_node()`, `faction_controller.gd` `_process_caveman_faction()`, `colony_simulation.gd` `_measure_nodes()`, `wildlife_ecology.gd` `is_in_cover()`, `cave_expedition.gd` `_pilot_cave()` |
| Swing sweep inside the contact window, with per-swing `hit_ids`, rock glance and line-of-sight ray | `player_controller.gd` `_update_chieftain_combat()`, `player_combat_sweep.gd` `sweep_chieftain_weapon()` `try_swing_contact()` |
| Seasonal swap shows and hides every child of a resource node | `seasonal_surface.gd` `swap_resource()` (this would un-hide a felled stage) |
| Sleep advances the day through `_on_new_day` | `daily_cycle.gd` `execute_sleep_transition()`, `game_state.gd` |
| Special deposits: one-time signature sample, seasonal claims, obsidian cache | `game_state.gd` `collect_seasonal_deposit()` `collect_signature_sample()` `get_perk_rank()`, `player_interaction.gd` `try_interact_or_harvest()` |

**Missing:**
- Swing-based harvesting
- Player-only nodes with depletion and a respawn clock
- A saved node state
- A rule that NPC-only nodes can't be harvested by the player
- Readable markers telling the two node types apart
- Tool eligibility
- Loose hand-collected starter materials

## Locked requirements and proposed defaults

| Locked (from the brief) | Approved / proposed default (8 Dec) |
|---|---|
| Phase 6R starts with a same-seed audit, then keep, rework or remove | Audit stations: camp 0, its tree and rock cluster, the Splitstone snow edge, and the camp 0 → ridge outpost route |
| Swing chops trees and mines deposits. Interact does not harvest them. **Owner (6 Dec): fists can harvest, but far slower** | **Approved (8 Dec):** Fists deal one-third harvest power (12 punches per tree, 15 per rock; same yield per fell). Clubs, spears and axes harvest at full rate. Berries and loose sticks, stones and flint stay on Interact. The unarmed start can gather from the first minute |
| Loose starter materials are hand-collected | **Approved (8 Dec):** New player-only `LOOSE_STICKS`, `LOOSE_STONES` and `FLINT_NODULE` pickups |
| Player nodes visibly deplete or fell. Common nodes return in 1–2 days, rarer ones later | **Approved (8 Dec):** Tree: 4 tool hits, fells on the last. Rock: 5 tool hits. Common nodes respawn after 36 in-game hours, flint after 72 |
| NPC-only nodes never run out and the player can't use them, and players can tell them apart | **Approved (8 Dec):** Keep the current seeded nodes as they are and mark them NPC-only (tribal stake and ochre mark, no prompt or aim highlight). Spawn player nodes from `"player_nodes"` so existing placement doesn't move |
| Special deposits stay as they are unless a change is planned | Signature, seasonal and obsidian deposits stay on Interact |
| One swing, one credit. Only eligible successful actions grant yield and tutorial progress | Mounted swings don't harvest |

## Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes are marked as follows:

- **S** — scripted Forward+ verifier
- **R** — rendered capture or playtest
- **N** — real network test
- **O** — owner approval

### Phase 6R

**R0 — Same-seed overworld audit harness.**
- **Files:** new `scripts/tools/capture_overworld_audit.gd`, modelled on `capture_hollow_jaw_rollout.gd`, plus `benchmark_campaign_frames.gd` hooks.
- **Stations** (fixed seed and poses, first and third person, seasons 0–3):
  - a working settlement at camp 0
  - a tree and rock gather site
  - a snow boundary in Splitstone and Embercrest
  - one mounted route
  - the winter mammoth and rhino
- **Logged with each capture:** footstep surface, active ambience bed and its weight, and frame times.
- **Output** goes to scratch only.
- **Deliverable:** a keep/rework/remove matrix for foliage, snow placement, footsteps, ambience, both winter animals, dressing, saddles, flyer fit and role-gear layering.
- **Save risk:** none.
- **Acceptance:** R (capture sheet) and O (matrix signed off).

**R1 — One route across four seasons.**
- **Files:** `seasonal_surface.gd`, `overhaul_terrain_appearance.gd`, `terrain_footsteps.gd`, `regional_ambience.gd`, `world_generator.gd` `_refresh_season()`.
- **Preserve:** the Phase 6 review item 2 snow and footstep contact precedence.
- **Save risk:** none.
- **Acceptance:** S `verify_living_wilderness`, `verify_audio_system`, `verify_overhaul_terrain`. R before/after captures, and frame-time difference within noise.

**R2 — Winter encounters review.**
- **Files:** `world_spawners.gd` `spawn_winter_encounters()`, `seasonal_surface.gd` `WINTER_TYPES` `WINTER_REGIONS`, `weather_system.gd` (`promote_rare_alpha`).
- **Scope:** route predictability, scale, readability and approach.
- **Save risk:** low. `winter_encounter_year` stays unchanged, and the Phase 6 review item 5 restore must keep working.
- **Acceptance:** S `verify_living_wilderness` (winter warm and cold restore, no duplicates next winter). R captures.

**R1 as built (Job 16, 11 Dec).** These are provisional picks; the owner is away ([review](../reviews/JOB_16_6R_ROUTE_WINTER_REVIEW.md)).
- **Snow.** The snow mask's green channel lowers the Earthroot snowline by 130 m, to 250–365 m (`OverhaulTerrainAppearance.SNOWLINE_DROP_M`). The end of `home_ridge_main` and the ridge camp turn white in winter. Crown Peaks keeps 380–495 m, and Splitstone and Embercrest stay bare (Phase 6 item 2). The shader and `snow_coverage_at()` read the same mask.
- **Whiteout.** The winter snow is cooler and darker, with more grit variation. Rock shows only past the 40° walking limit. The winter haze over the snow biomes is a darker blue-grey.
- **Green ground.** `season_ground` and `season_rime` tint green walkable ground: autumn is warm, and winter is desaturated with patchy grey rime. The rime is colour only, so footfalls stay grass.
- **Broadleaf.** `RegionalDressing.apply_season()` recolours the broadleaf and green ground-cover materials. Autumn is russet and amber, and winter is dull brown, never pale. Pines and berry bushes keep their existing art swaps.
- **Footsteps.** Unchanged, and contact precedence is kept.
- **Ambience.** Crown Peaks plays only the winter seasonal bed (`RegionalAmbience.WINTER_ONLY_REGIONS`).
- **Entry point.** `WorldGenerator._refresh_season()` drives the appearance, the terrain material and the dressing.

**R2 as built (Job 16, 11 Dec).** This is a provisional pick.
- **Placement.** `WorldSpawners.winter_encounter_ground(p, index)` walks each encounter's road (`Seasonal.WINTER_ROUTES`: `home_ridge_main` for the mammoth, `forest_ridge_rim` for the rhino) through its region, from the highest point down. It takes the first spot 12 to 36 m off the road that meets all of these:
  - gentle: at most 1.05 m of rise within 4 m
  - dry
  - clear of dressing (a 4.5 m footprint)
  - at least 120 m from any outpost or camp
  - on visible snow (coverage 0.75 or more)
- **Result.** On seed 17394 the mammoth waits about 36 m off its road at about 360 m, and the rhino about 18 m off its road at about 485 m.
- **Unchanged.** `winter_encounter_year`, the duplicate check and the single 1.2× alpha scale.

**R3 — One settlement and one ground-mount sample.**
- **Files:** `settlement_props.gd`, `building_entity.gd` (`refresh_settlement_props`), `wildlife_husbandry.gd` (saddle reconstruction), `human_unit_visuals.gd` (`_sync_profession_gear`).
- **Scope:** keep worker approaches clear, check flyer fit and role-gear layering, and keep Phase 6 review items 3 and 4 (Hunter capelet, props after later construction).
- **Save risk:** low.
- **Acceptance:** S `verify_settlement_assets`, `verify_mounted_units`, `verify_flight`, `verify_farming_taming`, `verify_equipment_system`. R and O approve the sample before R4.

**R3 as built (Job 17, 11 Dec).** The sample is camp 0's working settlement (Campfire, Storage Mound, Forager Lodge, Crafting Pit, two Sleeping Huts, Crop Field) and the Deer, with the Azhdarchid and Teratorn for flyer fit. The owner is away, so it is a provisional pick ([review](../reviews/JOB_17_6R_SETTLEMENT_MOUNT_SAMPLE_REVIEW.md)).
- **Worker approaches.** `SettlementProps.WORK_REACH` records where workers stop at each building: 3.2 m for the drop-offs, 3.0 m at the Crafting Pit, 3.4 m at the Training Hall. The Campfire's 3.1 m hearth seats sit inside that band. A prop's whole footprint, plus a 0.45 m worker body, must stay outside the band on every side, not only in the front lane. Before the change, 7 of 13 props broke the band, including all three of the Campfire's, which sat on the hearth seats. After it, none do, and two more props fit.
- **Saddle.** `saddle_deer.glb` is rebuilt by `tools/assets/generate_mount_saddle_r3.py` from the Deer's own rest-pose mesh. It has a felt pad and skirts, a leather seat with a pommel and cantle, and a girth round the barrel: 472 triangles, against 124 for the old flat disc. The seat anchor and material names are unchanged.
- **Role gear.** The village fringe no longer hangs over the Hunter's capelet or the Shaman's trophy pelt, as armour already did. The capelet still follows the tech tier (Phase 6 item 3), and props after later construction still pass `verify_campaign_save` (item 4).
- **Capture.** `scripts/tools/capture_r3_sample.gd --capture-review` writes the sample's stills, `approach_report.csv`, `frame_times.csv` and the role lineup.

**R4 — Scale dressing and saddles.** Only after R3 is approved. Count removed assets as reclaimed budget. S `verify_glb_assets`, `verify_valley_assets` and `check_binary_budget.ps1`.

### Physical gathering

**G0 — Player node layer and harvest authority (logic first).**
- **New file:** `scripts/core/player_gathering.gd`, a stateless helper. It defines node classes, hits, yields, respawn hours and stable IDs `"pn:<n>"` from the dedicated random stream.
- **New authority:** `GameState.harvest_player_node(node_id, harvester, tool_id) -> Dictionary`. It decrements and grants atomically, so a second claim on the last yield returns nothing. The co-op slice reuses it later.
- **World generator:** spawns exactly one player tree and one player rock near camp 0 for the spike, and marks every existing node `npc_only`.
- **NPC-side exclusions:** player nodes are left out of `unit_ai_routines.gd` `find_nearest_resource_node()`, `faction_controller.gd` `_process_caveman_faction()` and `colony_simulation.gd` `_measure_nodes()`. Felled nodes no longer count as cover in `wildlife_ecology.gd` `is_in_cover()`.
- **Save risk: medium.** Adds an optional v5 key `player_resource_nodes` of the form `{id: {hits_left:int, respawn_at_hour:float}}`.
  - Validate ID format and known IDs, and require finite, non-negative numbers.
  - A missing key means every node is full.
  - Legacy-seed campaigns get the same deterministic set.
  - Use absolute game hours, `(day_count-1)*24 + time_of_day`, so midnight and sleep behave the same.
- **Acceptance:** S new checks in `verify_campaign_save` (legacy file loads, malformed key refused).

**G1 — Swing contact for harvesting.**
- **Hook:** add `_sweep_harvest_nodes(origin, before, blade)` as a sibling pass inside `_sweep_chieftain_weapon` (`player_combat_sweep.gd`).
  - Skip it for arena combatants, while the cave is active, and while mounted.
  - Hit-test proxies with Geometry3D: a trunk cylinder for trees and a sphere for rocks. Add no physics bodies and no nav changes.
  - Cast a line-of-sight ray on mask 1 from the chest.
  - Guard with the existing per-swing `hit_ids`, so one swing gives one credit.
  - Call `register_impact("ROCK")` or a new `"WOOD"` kind for recoil and hit-stop.
- **Never** route through `UnitCombatAI.apply_melee_damage`.
- **Tools:** fists harvest at one-third power (12 punches to fell a tree, 15 to break a rock), with a lighter impact and recoil. Clubs, spears and axes harvest at full power.
- **Gating:** check exhaustion with `DailyCycle.can_perform_progression_action`. Raise `tutorial_harvest_count` and the solo harvest XP only on a granted yield.
- **Inspect fix:** in layout A first person, `_begin_directional_attack` (`player_controller.gd`) inspects a unit when it finds no cleave target. An aimed player node must count as a target there.
- **Save risk:** none beyond G0.
- **Acceptance:** S (in G4). Re-run `verify_chieftain_combat`, `verify_first_person_pov`, `verify_cave_expedition` and `verify_shrine_encounter`.

**G2 — Split Interact and the guide.**
- **Interact:** remove TREE, STONE and FLINT harvesting from the Interact path and drop the `closer_resource` check in `player_interaction.gd` `try_interact_or_harvest()`, so a tree can't take Interact away from an NPC.
- **Eligibility:** split `Gathering.can_harvest` into `can_hand_collect` (berries, loose pickups, signature and seasonal deposits) and `can_swing_harvest`.
- **Guide:** update `awakening_guide.gd` `get_objective_target()` targets and hints, for example "Swing at a tree with a club or spear".
- **Prompts:** update the HUD prompts and fix the stale launch message at `game_state.gd` `start_new_campaign()`.
- **Save risk:** low. Old `tutorial_harvest_count` values are still valid.
- **Acceptance:** S `verify_opening_tutorial`, `verify_living_wilderness` (eligibility cases), and `verify_campaign_ui`.

**G3 — Felling, depletion, respawn presentation, and first-person fists/arm fix.**
- **Stages:** a tree shakes, topples and leaves a stump. A rock shrinks through its stages.
- **Season swap:** `swap_resource` (`seasonal_surface.gd`) must respect the depleted state, because it currently un-hides children.
- **Respawn timing:** run respawn on the clock tick, on midnight, after `sleep_until_dawn` and on restore.
- **NPC-only marker:** use the stake and ochre mark, pending the owner's pick.
- **Assets:** reuse the existing pine and rock GLBs plus one small stump mesh, under 0.3 MiB.
- **First-person fists & swinging arm fix (owner playtest, 8 Dec):** in `first_person_viewmodel.gd` (`_build_forearm()`), replace the 8-segment `SphereMesh` ball fist with a shaped low-poly clenched fist (palm block, curled finger/knuckle ridge, folded thumb, tapered wrist, using the Chieftain's skin material), and add an elbow joint + upper-arm segment extending back past the camera frustum so forward punches, chops, and wide swings never expose a detached floating forearm.
- **Acceptance:** R (fell and respawn in both views, plus FP fist/arm swings in `verify_first_person_pov`) and S (in G4).

**G4 — `verify_player_gathering.gd`.**
- **Cases it covers:**
  - a miss, and a swing obstructed by rock
  - fists harvest at one-third power, with the same total yield
  - no double credit from one swing, or from a hit-stop frame
  - depletion and felling
  - respawn across midnight and across a sleep
  - warm F9/F10 and cold Continue while a node is partly depleted
  - two harvesters calling the authority in the same frame for the last yield (exactly one wins)
  - NPC Interact next to a tree still reaches the feral
  - NPC workers never take player nodes
  - player nodes count no NPC claims
  - signature, seasonal and obsidian deposits unchanged
- **Regressions:** `verify_o4b_pacing` and `verify_world_economy` (economy), `verify_campaign_save`.
- **Acceptance:** S, then an R and O playtest before G5.

**G5 — Scale out.** Add more player nodes and rarer types after the playtest. Rare nodes take longer to respawn.

## Delivered

### Job 5 delivery notes (8 Dec): G2, G3 and G4

- **Interact split (G2):** `Gathering.can_hand_collect` covers berries, loose pickups, and signature and seasonal deposits. `can_swing_harvest` covers the standing player tree and rock. `can_harvest` stays as a wrapper for `can_hand_collect`. Interact no longer harvests seeded TREE, STONE or FLINT nodes, and the `closer_resource` check is gone from `try_interact_or_harvest()`, so a roaming feral in reach always takes Interact, even with a tree or berry bush closer.
- **Loose pickups:** pn:2 and pn:3 are loose sticks (+4 wood), pn:4 and pn:5 loose stones (+4 stone), and pn:6 a flint nodule (+3 flint). They lie 6–18 m from camp 0, drawn from the `player_nodes` stream after pn:0 and pn:1, so the Job 1 tree and rock never move. Each has strength 1: one Interact takes it all through `GameState.harvest_player_node(id, leader, PlayerGathering.HAND_TOOL)`. The authority refuses a hand on a tree and a swing at a pickup (`"method"`). Pickups have no body, stay walkable and never block a Build footprint. They respawn after 36 game hours (flint after 72) and are recorded in `player_resource_nodes` like the tree and rock. Their meshes are procedural, so no asset was added.
- **Guide and prompts:** `AwakeningGuide.find_gather_target()` picks a hand pickup within 40 m, or one nearer than the swing node, and sets `gather_mode`. The step 1 hint, the beacon prompt (`[E] Gather` or `[LMB] Swing`), the HUD progress line and the launch message now name both ways. The launch message reads the Interact key from Preferences.
- **Felling and depletion (G3):** a strike shakes the tree about its base, and a chop notch deepens in the trunk as it is worked. The twelfth punch or fourth tool swing topples the trunk 86° with a small bounce. It lies a moment, sinks away and leaves the stump, about 2.8 s in all. The rock's chips grow with each yield removed, it wears to 80% scale, then breaks into rubble. The stump and rubble reuse the procedural remains, so no stump asset was needed. A respawn grows the node back in over 0.9 s and restores its body, mark and seasonal art.
- **Season swap:** a felled tree carries `Seasonal.FELLED_META`. `Seasonal.swap_resource()` and the new `Seasonal.apply_visibility()` keep a felled tree's art hidden through a season change, keep `season_keep` children (blaze and notch) under their own visibility, and skip collision bodies.
- **Respawn timing:** `GameState.refresh_player_nodes()` restores due nodes and syncs their visuals with the regrow animation. It runs on the world's one-second clock tick, at midnight (`_on_new_day`), after `sleep_until_dawn()` before the dawn autosave, and inside every harvest claim. A restore re-syncs every node from the save.
- **First-person fists and arm:** `first_person_viewmodel.gd` replaces the sphere fist with a merged low-poly clenched fist (`fist_mesh(side_sign)`, cached per side). It has a palm block, four curled fingers with a pinky set lower, diamond knuckle ridges, a thumb pad, a folded thumb tip across the front and a tapered wrist, in the Chieftain's skin material with shadows off. Each forearm gains an elbow sphere, and an upper arm (`RightUpperArm`, `LeftUpperArm`) runs from that elbow to a shoulder behind the camera (z +0.12). The upper arm is skin when bare-chested and the armour cuff colour when armoured. `_sync_upper_arms()` re-fits both arms after every pose update and bow pose, so punches, chops, guards and wide swings always show an arm leading back out of view. A held weapon's grip uses the same fist shape. The anchors, methods and PSX and shadow rules are unchanged.
- **Verifier (G4):** `verify_player_gathering` grew from 43 to 88 checks. It covers a short punch, a punch facing away and a swing blocked by a rock face, and fists at one-third power for the same yield. It checks one credit per stroke, with the sweep re-run three times during hit-stop. It covers felling, the notch, chips, topple and stump, felled art through four season swaps and a season change, and the regrow. Respawn is tested on the clock, across midnight and across sleep. Saves are tested warm (F9/F10) and cold (Continue) with nodes part-worn, felled and picked up. It also covers same-frame contention for a pile and for the last strike, ferals winning Interact beside a seeded tree, and Interact no longer harvesting seeded nodes. Loose pickups, deposits, NPC worker exclusion and the claim census are covered too.
- **Verification (8 Dec):** passed: `verify_player_gathering` 88, `verify_solid_props` 51, `verify_living_wilderness` 49, `verify_opening_tutorial` 101 (the Shaman Shack stop is gone), `verify_campaign_save` 400, `verify_campaign_ui` 164 at 90% and 110%, `verify_world_economy` 57, `verify_chieftain_combat` 73, `verify_first_person_pov` 181, `verify_shrine_encounter` 45, `verify_cave_expedition` 161 (on the rerun) and `verify_opening_cavern` 188 (on the rerun). `verify_o4b_pacing` (guided, 3 days) stopped paused on day 2 at population 1, as the last Job 1-era run also stood at population 1. Case IDs and details are in the [Job 5 review](../reviews/JOB_5_GATHERING_AND_FP_FISTS_REVIEW.md#what-the-evidence-covers).
- **Economy note:** the Chieftain no longer has unlimited wood, stone and flint from seeded nodes. A fresh camp holds the starting stock plus 20 wood and 25 stone from the player tree and rock, and 8 wood, 8 stone and 3 flint from the pickups, all respawning. After that, tribe workers supply the rest. `verify_o4b_pacing` and `overhaul_opening_probe.gd` now gather the player's way: pickups by Interact, then the tree or rock by the authority with the equipped weapon.

### Job 2 status (7 Dec)

**Status (7 Dec): harness built; matrix drafted for owner sign-off.** `capture_overworld_audit.gd` writes 78 frames from 12 stations, with `audit_log.csv` and `matrix_evidence.md`. The draft verdicts and findings are in the [6R audit matrix](6R_AUDIT_MATRIX.md). One finding changes the plan: Splitstone and Embercrest have no snow biome, so the snow stations moved to the Crown Peaks snowline. The audit also fixed a wildlife hit-zone bug after model unload.

### Job 1 delivery notes (6 Dec)

- **Layer:** `scripts/core/player_gathering.gd` (stateless). Player nodes use their own node types, `PLAYER_TREE` and `PLAYER_STONE`. That keeps them out of `Gathering.can_harvest`, the guide, `find_nearest_resource_node`, the colony node census and the seasonal swap without editing those files. Seeded TREE, STONE and FLINT nodes carry `npc_only` meta. Interact on seeded nodes is unchanged until G2.
- **Strength:** each node's strength is counted in fist strikes. A tree has 12 and a rock 15. A tool removes 3, and every 3 removed pays 5 wood or stone. Tools pay every swing and fists every third punch, so a fell pays the same either way: 20 wood or 25 stone. Respawn is 36 absolute game hours.
- **Placement:** pn:0 is the tree and pn:1 the rock, 12–20 m from camp 0, from the `player_nodes` stream. A Waking Hollow start re-places them clear of the cleared mouth approach. Every load re-places them from the save's mouth, so positions match across warm and cold loads.
- **Authority:** `GameState.harvest_player_node(id, harvester, tool_id)` refuses claims while the world is held, beyond 4.5 m, while exhausted, and on a felled node. It removes the strike's power and grants the yield together, then syncs the visual.
- **Contact:** `_sweep_harvest_nodes` is a sibling of the combat sweep and is skipped in arena bouts, interiors and saddles. The tree's hit proxy is a trunk cylinder and the rock's is a sphere. A rock wears down to 80% visually, but its hit proxy stays full size until it breaks, so level swings still land. Each node takes one credit per stroke through `hit_ids`, plus a line-of-sight ray. `register_impact` adds a `WOOD` kind and a strength (fists 0.55). In first person, aiming at a standing node chops instead of inspecting.
- **Visuals (spike level, G3 refines):** a pale bark blaze on the player tree and a chalk scar on the rock. A strike shakes the node. The tree topples to a stump and the rock breaks into rubble. Felled player trees stop counting as stealth cover. The player tree wears the seeded trees' seasonal art through `Seasonal.swap_resource(visual, season, "TREE")`, and its blaze stays on every variant. Seeded TREE, STONE and FLINT nodes carry an ochre-banded `TribeStake` that stays visible through the seasons.
- **Solid world (owner follow-up, 6 Dec):** the owner found they could walk through trees and rocks. `scripts/systems/solid_props.gd` adds layer 16 (`SolidProps.LAYER`), which only the Chieftain's mask includes, on foot and mounted. The regional dressing reports a trunk cylinder for each tree and a box for each boulder and log, about 31,000 trunks and 13,000 boxes, fitted below knee height. Low cover, scree, chips and shelves stay walkable. Those records stream into StaticBody3D cells (16 m, a 5 × 5 window) around the Chieftain, and none stream inside a cave interior. Seeded trees, rocks and flint, and standing player nodes, carry their own small bodies. Berry bushes stay walkable, and a felled player node is walkable until it regrows. Weapon strikes (layers 1 and 2) and the camera boom are unchanged.
- **Villagers and animals go around too (owner follow-up, 6 Dec):** the owner asked that NPCs no longer walk through scenery. Routes stay on the 4 m navigation grid, which is too coarse for trunks, so walkers steer locally. `SolidProps` keeps a static 4 m walker grid over the same footprints plus the seeded trees, rocks and flint, and the two player nodes while they stand. It answers two questions. `steer` keeps a walker's speed but turns it onto the nearest heading that is clear ahead, fanning out 15° at a time on the side away from the blocker, so it rounds a trunk, slides along a boulder and backs out of a pocket. `clearance` pushes a body back out of any footprint. `OverhaulGroundMotion` applies both in its villager, rider and fallback movers, so animals are covered, and idle distant animals use them directly. A goal inside a footprint moves to its edge, and footprints beyond the walker's current goal are ignored, so gatherers and roaming animals still arrive. The Chieftain keeps the physical bodies. Settlement fixed-step benchmark: physics tick median 13.2 ms with the walkers on and 12.8 ms off, a gap within run-to-run noise (an earlier off run measured 11.7 ms). The `battle-30` benchmark stops before sampling ("no contact attacks") on the clean `c1c28de` baseline too.
- **Walker verification (6 Dec):** `verify_solid_props` passes 51/51. Re-runs: `verify_tactical_combat` 34, `verify_living_wilderness` 49, `verify_living_valley` 31, `verify_mounted_units` 216, `verify_warband_rally` 50, `verify_world_systems` 277, `verify_raid_types` 77, `verify_world_economy` 57, `verify_combat_feedback` 33, `verify_travelling_groups` 59, `verify_player_gathering` 43, `verify_chieftain_combat` 73, `verify_cave_expedition` 161 and `verify_standing_gate` all pass. `verify_living_tribe` fails "All 64 elder portraits resolve" on the baseline too. `verify_downed_combat` flakes on its stab and Pelt Mantle stagger thresholds, which depend on random unit stats: the baseline failed 3 of 8 runs. `verify_overhaul_grounding` and `verify_farming_taming` fail as before.
- **Building footprints (owner follow-up, 6 Dec):** Build now refuses a footprint that overlaps another building of any tribe. The rule is 0.85 of the two radii, with a 2.6 m minimum, and walls and gates keep their old 2.6 m chaining. It also refuses a footprint over a dressing tree or rock, a resource node, a deposit or a player node. Outposts keep their authored sites.
- **Verification:** `verify_player_gathering` 43/43. Regressions: `verify_chieftain_combat` 73, `verify_first_person_pov`, `verify_cave_expedition` 161, `verify_shrine_encounter` 45, `verify_opening_cavern` 92, `verify_campaign_save` 388, `verify_living_wilderness` 49 all pass. `verify_opening_tutorial` stops at the known baseline Shaman Shack step. `verify_world_systems` passed 277 checks in 2 of 3 runs. The one failure, "A chieftain Charge order lets the live warband hit a shrine raider", also passes on the clean `c1c28de` baseline, so it is flaky, not a regression.
- **Follow-up verification (6 Dec):** the new `verify_solid_props` passes 38/38. Re-runs: `verify_player_gathering` 43, `verify_chieftain_combat` 73, `verify_first_person_pov` 175, `verify_mounted_units` 216, `verify_flight` 186, `verify_world_economy` 57, `verify_cave_threshold` 194, `verify_cave_expedition` 161, `verify_shrine_encounter` 45, `verify_opening_cavern` 92, `verify_campaign_save`, `verify_living_wilderness` 49, `verify_world_systems` 277, `verify_wildcard_promotions` 54, `verify_overhaul_grounding` 33 and `verify_standing_gate` all pass. `verify_standing_gate` (5 runs in a row) now probes its pier collision on the world layer alone and ignores villagers and wildlife that wander through the opening beside camp, which had made it fail intermittently. Also, `verify_arena_trials` stands its Campfire 16 m south of the Arena click, because Build refuses overlapping footprints. Its "T and LMB" placement passes, and its later Arena checks fail and time out exactly as on the clean `c1c28de` baseline. Failures that are the same on that baseline: `verify_river_fish_weir` (east-bank LMB), `verify_farming_taming` (Animal Pen availability), `verify_map_fog` (malformed exploration data), and `verify_overhaul_grounding`, which fails intermittently on both.
