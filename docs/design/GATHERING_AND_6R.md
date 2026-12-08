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

**R3 — One settlement and one ground-mount sample.**
- **Files:** `settlement_props.gd`, `building_entity.gd` (`refresh_settlement_props`), `wildlife_husbandry.gd` (saddle reconstruction), `human_unit_visuals.gd` (`_sync_profession_gear`).
- **Scope:** keep worker approaches clear, check flyer fit and role-gear layering, and keep Phase 6 review items 3 and 4 (Hunter capelet, props after later construction).
- **Save risk:** low.
- **Acceptance:** S `verify_settlement_assets`, `verify_mounted_units`, `verify_flight`, `verify_farming_taming`, `verify_equipment_system`. R and O approve the sample before R4.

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
