# O11 Mounted Units — Design Brief

**Status: proposed, awaiting owner approval (29 November 2026).** Prepared on `codex/o11-mounted-units` from `84a8a28`. No gameplay code has changed. The owner answered the [O11 interview](O11_INTERVIEW_DRAFT.md#owner-interview) on 29 November 2026. Items marked **Decided** restate those answers. Everything else, including every number marked *(proposed)*, is an agent proposal until the owner approves this brief. Six decisions still block implementation. They are listed under [Open owner questions](#open-owner-questions). [O11 scope](OVERHAUL_PLAN.md#o11--mounted-units) · [Interview findings](O11_INTERVIEW_DRAFT.md#findings) · [P26](CURRENT_FEATURES.md#progression-and-settlement-interview-decisions)

## Owner decisions

| # | Answer | Decision |
| --- | --- | --- |
| 1 | **C** | Two flyers. The chieftain rides a giant azhdarchid pterosaur. Scouts ride a smaller giant bird. The owner accepted roughly double the asset work. |
| 2 | **B** | The Tribal Level cap rises from 12 to 14. Triceratops unlocks at Level 12 and the pterosaur at Level 14. This adds XP steps and reopens the O4b pacing review. |
| 3 | **B** | The chieftain rides all five ground and flying mounts from the original list. Warriors ride Deer and Boar, and can ride Triceratops as heavy shock cavalry, capped at four per tribe. Rivals field cavalry under the same rules. |
| 4 | A | A Spearman or Javelineer at Rank III or above is assigned a trained mount at the pen and completes one day of Barracks riding drill with that animal. Warriors use the chieftain's species levels. |
| 5 | A | Each trained mount joins the midnight ration wherever it is: Deer 2, Boar 3, Mammoth 5, Triceratops 5, flyer 4 Food. Pen feeding continues only for training and breeding. |
| 6 | A | Mounted warriors form a "Riders" squad selection with the existing five orders. Charge becomes a committed run through the target and a wheel back. Follow trails about 8 m behind. Hold and Rally use a wedge with about 3.5 m spacing. |
| 7 | A | Small mounts go wherever foot units go. Large mounts wade to 1.2 m, climb at most 30°, route around standing-stone gates and keep clear of hut rows. The Arena stays on foot. |
| 8 | A | Free flight with a ceiling about 50 m above the ground, at about 14 m/s, limited by flight stamina. |
| 9 | A | Take off from open dry ground under 12° with no building within 6 m. Land on dry walkable ground, but not inside a hostile camp. At zero stamina or low HP the flyer glides to a forced landing. |
| 10 | A | Flight is for scouting. Airborne sight rises from 60 m to about 150 m. The flyer cannot attack. Hostile arrows and javelins can hit it. |
| 11 | A | Riders swing and throw from the saddle. Ground speed adds up to about +60% damage and knockback, most for stab weapons. Hits resolve on human zones and armour. Mounts get head, body and leg zones and can be targeted. A dying mount throws and staggers its rider. Large mounts trample small foes at speed. Triceratops has a horn charge. |
| 12 | A | Ground riders, mounted squads and bonded animals restore exactly after warm and cold loads. Off-camera and travelling riders keep their animal in their record. An airborne flyer restores landed on safe ground below its saved position. Earlier saves load unchanged. |

## Implications of 1C, 2B and 3B

### A second flyer (1C)

Every flight system is built once and parameterised by species. These systems gain a second flying species:

- **Data.** `FarmingRules.MOUNTS` and `TAME_CHANCES`, `GameData.WILDLIFE_DATA`, `GameData.BUILDINGS`, and `PerkSystem.BUILDING_LEVELS` if flyers get their own building ([Q2](#q2-where-does-the-scout-bird-unlock-and-where-do-flyers-live)). Owned flyers must pass `CampaignSave._unpack_livestock()`, which today rejects any owned species missing from `TAME_CHANCES`. [farming_rules.gd](../scripts/core/farming_rules.gd) · [campaign_save.gd:348-375](../scripts/core/campaign_save.gd)
- **World.** Wild nests for both species are seeded through `WorldPlacement` and spawned by `WorldGenerator`. The radar and World Map need nest and airborne markers. [world_placement.gd](../scripts/core/world_placement.gd) · [minimap_widget.gd](../scripts/ui/minimap_widget.gd) · [world_map_overlay.gd](../scripts/ui/world_map_overlay.gd)
- **Flight.** A shared flight helper owns takeoff, the altitude band, stamina, forced landing and landing checks for both species. The chieftain drives the pterosaur through `PlayerController`. Scouts drive the bird through AI. [Q3](#q3-who-rides-the-scout-bird) and [Q4](#q4-how-do-scouts-fly-and-take-orders) decide who scouts are and how they are ordered.
- **Sight and fog.** `MapExploration.update_sight()` uses the fixed `LEADER_SIGHT` 60 m and `TRIBESMAN_SIGHT` 36 m. It needs a per-unit sight radius so any airborne rider reveals about 150 m. [map_exploration.gd:4-7, 132](../scripts/core/map_exploration.gd)
- **Combat filters.** Melee AI, wildlife aggro and trample must ignore airborne units. Projectiles, ranged AI and possibly Watchtowers must be able to target them. [unit_combat_ai.gd](../scripts/entities/unit_combat_ai.gd) · [projectile_3d.gd](../scripts/entities/projectile_3d.gd) · [building_entity.gd](../scripts/entities/building_entity.gd)
- **Off-camera.** Distant and travelling scouts need flight speed and a straight air route that ignores ground barriers. `TravellingGroups` routes only through `OverhaulNavigation` today. [travelling_groups.gd](../scripts/core/travelling_groups.gd)
- **Detail range.** Fast flight crosses the 400 m / 460 m colony hysteresis band in about 4 s. The brief proposes that only the chieftain, and not airborne scouts, triggers materialisation. See [Flight rules](#flight-rules).
- **Assets and audio.** The bird is a second rig with its own flight clips, saddle, nest and calls. See [Asset needs](#asset-needs).

### Levels 13 and 14 (2B)

- **Thresholds.** `PerkSystem.LEVEL_XP` has 11 steps and reaches 4,710 cumulative XP at Level 12. It needs two more steps. [Q5](#q5-how-much-xp-should-levels-13-and-14-cost) sets them. The recommended 880 and 960 give 5,590 and 6,550 cumulative XP. [perk_system.gd:4-5](../scripts/core/perk_system.gd)
- **Code that follows the constant.** `GameState.award_xp()`, `PerkSystem.get_level()`, the Perks drawer, the HUD top bar and `CampaignSave` all read `PerkSystem.MAX_LEVEL`. Changing the constant moves them to 14 with no other edit. [game_state.gd:848-886](../scripts/core/game_state.gd) · [perks_drawer.gd:43, 102](../scripts/ui/drawers/perks_drawer.gd) · [hud_panels.gd:636](../scripts/ui/hud_panels.gd) · [campaign_save.gd:426-442](../scripts/core/campaign_save.gd)
- **Skill points.** Each level grants one point, so a Level 14 tribe has 13. The 13 perks hold 30 ranks, so no tribe runs out of perks. *(Proposed)* Add no new perks. The rival priority lists in `PerkSystem.RIVAL_PRIORITIES` and `DEFAULT_RIVAL_PRIORITY` stay unchanged. Adding a perk would mean adding it to all five lists.
- **Building table.** `BUILDING_LEVELS` ends at the Arena (Level 8). *(Proposed, Q2)* The Sky Roost is added at Level 13. The Perks drawer's "Level N buildings" line already looks up the next unlock. *(Proposed)* It gains a "Level N mounts" line from `FarmingRules.MOUNTS`, because riding unlocks are not buildings.
- **Raid pressure.** `RivalColonyRules.player_pressure_tier()` puts Level 11 and above in the top tier. Levels 13 and 14 stay there. The O4b pressure table row "11–12" becomes "11–14". [rival_colony_rules.gd:20-28](../scripts/core/rival_colony_rules.gd)
- **Shrines.** `ShrineRules.offer()` adds one danger step from Level 7. It has no cap-dependent term. [shrine_rules.gd:107-108](../scripts/core/shrine_rules.gd)
- **Saves at the old cap.** `award_xp()` drops XP at the cap and `CampaignSave` stores `xp = 0` at `MAX_LEVEL`. An existing Level 12 save would resume at 0 XP toward Level 13. *(Proposed)* When `xp_by_source` is present, the validator credits `max(0, sum(xp_by_source) − 4,710)` as Level 13 progress, capped below the next threshold. This only edits the save dictionary, as the existing legacy conversion does. Saves without `xp_by_source` keep 0.
- **Verifiers that assume Level 12.** No verifier asserts `MAX_LEVEL == 12` directly. These change:
  - `verify_o4b_pacing.gd` stores `"level_12": 40` in `MILESTONE_DAYS` and loops over `[2, 5, 8, 12]` at lines 131 and 255. Add `level_13` and `level_14` targets.
  - `verify_o4b_pressure.gd` samples `[1, 12]` and `[1, 3, 5, 8, 11, 12]` at lines 36 and 42. Add Level 14 to both lists.
  - `verify_farming_taming.gd` hard-codes `MOUNT_SPEEDS` and `MOUNT_LEVELS` for three species. Its speed loop asserts each species is faster than the one before, so the new species need an explicit order.
  - `verify_world_systems.gd:370` and `verify_first_person_pov.gd:350, 668` set Levels 12 and 11 as fixtures. They stay valid.
- **Documents.** The finish-line pacing row, O4a step 2, P11 and P12 in CURRENT_FEATURES, and the `Lv.1–12` references in AGENTS.md and README are updated in the implementation change, not now.

### Triceratops cavalry (3B with 7A)

- **Cap.** *(Proposed reading of 3B)* The cap counts warriors bonded to a Triceratops, whether riding, dismounted, travelling or in a simplified colony. The chieftain's own Triceratops does not count. Trained Triceratops beyond the cap can still serve as the chieftain's mount or as herd animals. Rivals use the same cap.
- **Large-mount rules.** Triceratops is a large mount under 7A, with Mammoth and the pterosaur on the ground. Its proposed 0.95 m capsule radius cannot pass the 1.46 m standing-stone gate gap, so its routes treat the whole gate span as solid. The 30° slope limit removes some steep road grades that foot units use. The implementation must prove that every colony pair keeps at least one large-mount route, and report which W7 second routes do not.
- **Hut rows.** Navigation ignores agent radius today. A separate large-agent walkability layer inflates building footprints by about 1 m. Its rules are under [Ground navigation](#ground-navigation).
- **Frame budget.** C6 measured 15.87 ms against the 16.7 ms limit with 60 foot fighters. Each mounted fighter adds a second skinned rig, a wider capsule and, today, the full `move_and_slide()` path, because `HumanUnit` excludes `_mounted` units from the open-ground sweep. Up to eight Triceratops in a two-colony battle are the heaviest rigs. [Q6](#q6-should-the-30-versus-30-gate-include-cavalry) sets the mounted share that the battle gate must carry. [human_unit.gd:1965, 2170](../scripts/entities/human_unit.gd) · [C6](PERFORMANCE.md#o5-engine-frame-breakdown)

## Roster and unlocks

| Species (working ID) | Unlock | Chieftain | Warriors | Class on the ground | Mounted speed | Daily ration |
| --- | ---: | --- | --- | --- | ---: | ---: |
| Deer (`DEER`) | 7 | Yes | Cavalry | Small | ×1.58 | 2 |
| Tusked Boar (`BOAR`) | 9 | Yes | Cavalry | Small | ×1.32 | 3 |
| Woolly Mammoth (`MAMMOTH`) | 11 | Yes | No | Large | ×1.15 | 5 |
| Triceratops (`TRICERATOPS`) | 12 | Yes | Heavy cavalry, at most 4 | Large | ×1.25 *(proposed)* | 5 |
| Scout bird (`TERATORN`, [Q1](#q1-which-giant-bird-should-scouts-ride)) | 13 *(proposed, [Q2](#q2-where-does-the-scout-bird-unlock-and-where-do-flyers-live))* | [Q3](#q3-who-rides-the-scout-bird) | Scouts ([Q3](#q3-who-rides-the-scout-bird)) | Small | ×1.0 walking, 12 m/s flying *(proposed)* | 3 *(proposed)* |
| Azhdarchid pterosaur (`AZHDARCHID`) | 14 | Yes | No | Large | ×1.0 walking, 14 m/s flying | 4 |

The levels, the rider columns for the first four species and the pterosaur, the 14 m/s pterosaur flight speed and every ration except the bird's are **Decided**. The rest is *proposed*.

*Proposed species data* for `GameData.WILDLIFE_DATA`:

| Species | HP | Armour | Capsule radius × height | Tame chance | Habitat |
| --- | ---: | ---: | --- | ---: | --- |
| Triceratops | 480 | 6, with frill resistance on the head zone | 0.95 × 2.1 m | 0.35 | Herds in the Badlands and Ridge plains |
| Azhdarchid | 260 | 2 | 0.90 × 2.6 m | 0.30 | Nests in the Crown Peaks |
| Teratorn | 120 | 0 | 0.55 × 1.5 m | 0.45 | Nests on the canyon cliffs |

- *(Proposed)* Wild flyers are tamed at their nest with `E` and Food as other species are. The nests use the `WorldPlacement` seed and are stored like other wildlife. The pen or Roost question is [Q2](#q2-where-does-the-scout-bird-unlock-and-where-do-flyers-live).
- *(Proposed)* Seat positions and leg spreads are set per species in `FarmingRules.MOUNTS`. Procedural blockouts come first, as with the existing apex table in `WorldMeshBuilder`, until gallery GA approves the GLBs. [world_mesh_builder.gd:15-24](../scripts/core/world_mesh_builder.gd)

## Eligibility and drill

- **Decided (4A).** A warrior can ride when four things hold. They are a Spearman or Javelineer. They hold Rank III or above in their trained skill. A trained, mature mount of a species the tribe's level allows is assigned to them at a pen. They have finished one day of Barracks riding drill with that animal.
- *(Proposed)* "One day of drill" means one game day of daylight drill time, which is 600 simulation seconds at the base rate, matching the Rank I training length. The warrior leads the animal from the pen to the Barracks during daylight work hours, using `UnitAIRoutines.run_train_at_barracks()`. Barracks Drillmasters speeds drill like training. Drill progress is stored per warrior, and it survives reload and is not lost when work is interrupted. [unit_ai_routines.gd:560-600](../scripts/entities/unit_ai_routines.gd)
- *(Proposed)* Assignment is made in the Colony drawer's Fields & Herds view, which lists each trained animal with its bonded rider and an **Assign Rider** control. The bond is one rider per animal and one animal per rider. A role or class change, a Rank below III or the rider's death breaks the bond. A new bond restarts drill.
- **Decided (3B).** Mammoth and the pterosaur carry only the chieftain. Triceratops carries the chieftain or up to four bonded warriors per tribe.
- *(Proposed)* Warhorn volunteers never ride. Children, wounded, out-of-commission and Arena units never ride.
- *(Proposed)* Rivals assign cavalry with the same rules. Rival leaders stay on foot in O11, because the diplomacy `E` card, succession and rival leader AI assume a leader on foot. This keeps rival flying out of scope.

## Upkeep

- **Decided (5A).** Midnight charges each trained mount a ration wherever it is: Deer 2, Boar 3, Mammoth 5, Triceratops 5, pterosaur 4. *(Proposed)* The scout bird costs 3.
- *(Proposed)* `ColonyUpkeep.food_required()` gains a livestock term counting live owned trained mounts and mounts held in travelling and simplified records. People are fed first and mounts after.
- *(Proposed)* A mount that misses two consecutive midnight rations refuses riders until it is fed once at a pen. Training is never lost.
- **Decided (5A).** Pen feeding continues only for training and breeding. *(Proposed)* `BuildingEntity` pen feeding skips trained adult mounts. Juveniles, untrained animals and breeding pairs still cost 2 Food per pen interval. [building_entity.gd:678-682, 965-986](../scripts/entities/building_entity.gd)
- *(Proposed)* The upkeep line appears in the midnight log and in the Colony drawer's herd view.

## Squads and formation

- **Decided (6A).** Mounted warriors form a separate "Riders" selection. The five orders are unchanged.
- *(Proposed)* Key `7` selects Riders on foot and in the World Map. Key `1` (All) includes them. A mounted Spearman leaves the Spearmen selection while bonded, so foot orders stay unchanged. The squad bar and order strip gain a Riders entry in `HUDDrawers.SQUAD_CLASS_SPECS`. [player_controller.gd:460-471](../scripts/entities/player_controller.gd) · [world_map_overlay.gd:502-503](../scripts/ui/world_map_overlay.gd) · [hud_drawers.gd:4](../scripts/ui/hud_drawers.gd)
- **Decided (6A).** *(Proposed details)*
  - **Follow.** Riders take wedge slots trailing about 8 m behind the chieftain, facing the chieftain's heading. When the chieftain rides, the slots keep pace.
  - **Hold and Rally.** Riders form a wedge with 3.5 m spacing, or twice the capsule radius plus 1.5 m for large mounts, facing the direction of the order. Slots snap to walkable ground in the rider's mount class.
  - **Charge.** A rider commits to a target, runs through it to a point about 12 m beyond, wheels at the mount's turn rate and charges again while targets remain. Riders stay within the existing Charge search radius.
  - **Retreat and Guard Base.** Both behave as on foot, with mounted speed and mounted routes.
- *(Proposed)* Mounted steering adds turn rates and acceleration. Turn rates are Deer 240°/s, Boar 200°/s, Triceratops 90°/s and Mammoth 70°/s, with acceleration of about 6 m/s². A shared helper applies them for NPC riders and the ridden chieftain. Foot steering stays instant.
- *(Proposed)* Rally's regroup window and its save behaviour apply to Riders unchanged.

## Ground navigation

- **Decided (7A).** Deer, Boar and the scout bird on the ground use the foot rules, including gates and fords up to 0.8 m. Mammoth, Triceratops and the pterosaur on the ground wade to 1.2 m, climb at most 30°, route around standing-stone gates and keep clear of hut rows. The Arena stays on foot.
- *(Proposed)* `OverhaulWalkability` gains a second, large-agent flag layer on the same 4 m cells. It applies a 30° slope limit and a 1.2 m wade depth, and it erodes walkable space by about 1 m around registered building footprints. `OverhaulPortalGraph` gains cluster labels and border links for that layer. The layer is built off the scene thread the first time the tribe has a large ridden mount, and it is cached for later use. [overhaul_walkability.gd:7-17](../scripts/core/overhaul_walkability.gd) · [overhaul_portal_graph.gd](../scripts/core/overhaul_portal_graph.gd)
- *(Proposed)* `OverhaulNavigation` route requests take an agent class (`"foot"` or `"large"`). `HumanUnit._steer_toward()` passes the class of the current mount. `ValleyNavigation` registers each standing-stone gate as a solid span for the large layer. Building registrations update both layers. [overhaul_navigation.gd](../scripts/core/overhaul_navigation.gd) · [valley_navigation.gd](../scripts/core/valley_navigation.gd) · [standing_stone_gate.gd](../scripts/core/standing_stone_gate.gd)
- *(Proposed)* `OverhaulGroundMotion` reads the mount class for the slope and wade limits on the ridden body. The chieftain on a large mount is held to the same limits, and the Build hint explains a refusal such as "Too steep for a Triceratops". [overhaul_ground_motion.gd](../scripts/core/overhaul_ground_motion.gd)
- *(Proposed)* Arena entry dismounts any rider at the ring edge. The existing Trial dismount covers the chieftain. [arena_rules.gd:354](../scripts/core/arena_rules.gd)
- *(Proposed)* Mounted ETAs on the World Map use the large-agent route when the chieftain rides a large mount. [map_route_planner.gd:177-185](../scripts/core/map_route_planner.gd)

## Flight rules

- **Decided (8A–10A).** Free flight about 50 m above the ground at about 14 m/s, limited by stamina. Takeoff from open, dry ground under 12° with no building within 6 m. Landing on dry walkable ground, but not inside a hostile camp. A forced landing at zero stamina or low HP. Sight about 150 m while airborne. No attacks from the air. Hostile arrows and javelins can hit a flyer.
- *(Proposed controls)* On a landed flyer, `Space` takes off when the ground allows it. Otherwise the HUD names the reason, for example "Too steep to take off". While airborne:
  - `WASD` and the mouse steer.
  - Holding `Space` climbs and holding `Shift` descends.
  - `E` lands when the ground below is valid.
  - Dismounting is possible only on the ground.
  - Flight forces the third-person camera and restores the previous camera mode on landing.
- *(Proposed altitude band)* The flyer keeps between 12 m and 50 m above the sampled heightfield. The 12 m floor keeps it clear of Watchtowers and huts. It looks 2 s ahead so it rises before ridges. Airborne movement is kinematic against `OverhaulHeightfield`, so it does not depend on the two-chunk collider streaming. Landing waits until the collision chunk below has been committed. [overhaul_heightfield.gd](../scripts/core/overhaul_heightfield.gd) · [overhaul_chunked_terrain.gd:13](../scripts/core/overhaul_chunked_terrain.gd)
- *(Proposed stamina)* The pterosaur has 120 s of powered flight and the bird 150 s. Gliding with no climb input drains stamina at a quarter of the cruise rate. Stamina regenerates on the ground at twice the drain rate. The HUD shows a flight stamina bar.
- *(Proposed forced landing)* At zero stamina, or below 25% mount HP, the flyer glides forward and descends at about 6 m/s to the nearest dry walkable cell within 200 m, found through the walkability grid. If the gliding flyer passes over water or lava, it keeps gliding until it reaches dry ground.
- *(Proposed landing rule)* "Inside a hostile camp" means within 80 m of the camp position of a faction at war with the rider's faction. The takeoff and landing checks reuse `BUILD_SLOPE_DEGREES` and the dismount clear-ground test. [overhaul_ground_motion.gd:10, 202](../scripts/core/overhaul_ground_motion.gd) · [player_controller.gd:1774-1797](../scripts/entities/player_controller.gd)
- *(Proposed targeting)* Melee AI, wildlife aggro and trample skip any unit more than 3 m above the ground. Hostile archers and javelineers, and Watchtowers, can target flyers within their normal 3D range, so most hits land near takeoff and landing. Projectiles test the rider first and then the flyer's zones, as for ground mounts.
- *(Proposed sight and detail range)* Any airborne rider reveals fog within 150 m. Only the chieftain, airborne or not, counts as an observer for the 400 m / 460 m colony and traveller hysteresis. Airborne player scouts update fog and the last-known camp records from the abstract colony record without materialising it. This keeps fast flight inside the W30 travel hitch limit and relies on the amortised release in `f5fae58`.
- *(Proposed)* Leader death while airborne places the body on the ground below. The riderless flyer lands and returns to its pen or Roost. Succession proceeds as now.
- *(Proposed)* A map route while flying is a straight line with an ETA at flight speed.

## Mounted combat

- **Decided (11A).** Saddle combat uses the O5 swing and throw. Ground speed adds up to about +60% damage and knockback. Rider hits resolve on human zones. Mounts have zones and can be targeted. A dying mount throws its rider. Large mounts trample at speed. Triceratops has a horn charge.
- *(Proposed chieftain controls)* The chieftain can swing, thrust, guard, parry and throw javelins from the saddle. `Shift` gallops on a ground mount and drains a mount stamina pool, since dash is disabled while mounted. The blessing stays blocked while mounted. The O5 strike force gains the momentum term. [player_controller.gd:740, 1082, 1100-1103, 1292, 1470, 1578](../scripts/entities/player_controller.gd) · [chieftain_combat.gd:110-136](../scripts/entities/chieftain_combat.gd)
- *(Proposed momentum)* The damage and knockback multiplier is `1 + 0.6 × clamp(forward speed ÷ gallop speed, 0, 1) × w`. The weight `w` is 1.0 for stab, 0.8 for blunt and 0.6 for slash. "Forward speed" is the mount's speed along the strike direction, so a strike against the direction of travel gains nothing.
- *(Proposed NPC riders)* Mounted NPCs use the existing class attack paths with the momentum term. They keep their weapon visible, which reverses the current `set_mounted()` hand-mount hiding for NPC riders. Skinned rider poses override the arms during an attack. [human_unit.gd:644-652](../scripts/entities/human_unit.gd)
- *(Proposed hit routing)* The animated NPC sweep and projectiles test the rider's skinned zones and the mount's `HitZone_Head`, `HitZone_Body` and `HitZone_Legs` volumes, and the first contact wins. Procedural mounts use capsule fallbacks, as older wildlife rigs do. Mount hits use the wildlife zone rules: head ×1.25, legs ×0.80, body by species resistance, then armour. [npc_melee_swing.gd:64-105](../scripts/entities/npc_melee_swing.gd) · [projectile_3d.gd:126-177](../scripts/entities/projectile_3d.gd) · [wildlife_hit_zones.gd](../scripts/entities/wildlife_hit_zones.gd)
- *(Proposed mount death)* The rider lands on the nearest clear ground. They take a fall of 8% of their maximum HP and are staggered for 1.5 s. The bond is cleared. An NPC rider rejoins their class squad on foot. The chieftain path reuses `dismount_from()`.
- *(Proposed trample)* A Mammoth or Triceratops above 60% of its gallop speed hits hostile non-leader humans and small wildlife inside a 70° front cone reaching its capsule radius plus 0.6 m. Each victim takes blunt damage and knockback scaled by speed, at most once per 0.5 s. Trample runs only inside the 25 m fidelity radius and uses the spatial index.
- *(Proposed horn charge)* A galloping Triceratops that meets a hostile in a 40° front cone within 3 m plays `HeadCharge`. The charge deals stab damage scaled by momentum with strong knockback, then has a 6 s cooldown. It triggers automatically for NPC riders and the chieftain.
- *(Proposed protection)* Mounts keep the current owner and ally protection. Hostile wildlife can attack a ridden mount.
- *(Proposed off-camera power)* `ColonySimulation.military_power()` adds `0.15 × mount max HP` plus a 30% attack bonus for each mounted warrior. The live and simplified parity check must stay within ±15%. [colony_simulation.gd:101-109](../scripts/core/colony_simulation.gd)

## Rivals and off-camera

- **Decided (3B).** Rivals field cavalry under the player's rules.
- *(Proposed acquisition)* Rivals do not tame wild animals today. `FactionController` gains an abstract acquisition step. A rival with a completed pen, a Food reserve and the species level adds one trained mount at its pen at most once per game day. The mount costs the tame cost plus two pen feedings. The rival then bonds it to an eligible warrior, who drills at the rival Barracks. The faction timer is saved. [faction_controller.gd:8](../scripts/systems/faction_controller.gd)
- *(Proposed)* Simplified rival colonies run the same acquisition and drill against `ColonyMember` records. Rival raids and abstract battles include their cavalry.
- *(Proposed records)* A mounted warrior who leaves full detail carries the mount inside their record, either in a `ColonyMember` snapshot or a travelling-group member. On rematerialisation, the mount respawns under the rider, or at the pen if the rider is on foot. A travelling group moves at the slowest member's mounted speed. [colony_member.gd](../scripts/core/colony_member.gd) · [travelling_groups.gd:792-800](../scripts/core/travelling_groups.gd)

## Saves

All new fields are optional in v5. Each has validation in `CampaignSave` and the default shown. Validation builds ID sets and never touches live nodes.

| Record | Field | Type and rule | Default when missing |
| --- | --- | --- | --- |
| Owned wildlife | `livestock_id` | Positive int, unique across live wildlife and embedded mounts | Assigned in save order during validation |
| Owned wildlife | `rider_unit_id` (extended) | A live unit of the owner faction. The unit is the leader or a bonded eligible warrior. One rider per animal and one animal per rider. | `0` |
| Owned wildlife | `bonded_rider_id` | A unit ID of the owner faction, live or in a record. Triceratops bonds are at most 4 per faction. | `0` |
| Owned wildlife | `missed_rations` | Int 0–2 | `0` |
| Owned wildlife | `mount_stamina` | Float from 0 to the species maximum | Species maximum |
| Owned flyer | `flight_state` | `"grounded"` or `"airborne"`. An airborne flyer restores on safe ground below its position (12A). | `"grounded"` |
| Owned flyer | `flight_stamina` | Float from 0 to the species maximum | Species maximum |
| Unit | `bonded_mount_id` | A `livestock_id` of the same faction, mirroring `bonded_rider_id` | `0` |
| Unit | `riding_drill` | Float from 0 to the drill length | `0.0` |
| Unit (scout) | `scout_task` | Target position, phase and return point ([Q4](#q4-how-do-scouts-fly-and-take-orders)) | Absent |
| `ColonyMember` and travelling member snapshots | `mount` | A wildlife snapshot without a position. Its `livestock_id` must not also exist live. | Absent |
| Faction controller | `mount_acquire_timer` | Float of at least 0 | One game day |
| Faction | `xp` at Level 12 | Credited from `xp_by_source` as above | Existing value |

- *(Proposed)* The single-rider rule in `CampaignSave` becomes a per-faction pairing check. A save from before O11 has one leader rider and no bonds, so it passes unchanged. [campaign_save.gd:181-236](../scripts/core/campaign_save.gd)
- *(Proposed)* Restore pairs every saved rider with their animal after units and wildlife spawn. This generalises `PlayerController.restore_mount_from_save()` for NPC riders. A rider below the riding level still remounts silently, as today.
- *(Proposed)* The conservation ledgers in `verify_travelling_groups.gd` and `verify_distant_colonies.gd` add `livestock_id`, so a mount is never duplicated or lost across a detail change, a reload or a battle.

## Asset needs

The asset lane owns these. Gameplay uses procedural placeholders until gallery GA approves each item.

| Need | Contract | Notes |
| --- | --- | --- |
| Triceratops | Promote one of Ochrefrill, Redshield or Ironfrill, chosen by the owner at GA. `Body` seat bone. `Idle`, `Walk`, `Run`, `HeadCharge`, `Hit` and `Death` clips. `HitZone_Head`, `HitZone_Body` and `HitZone_Legs` markers. A `Seat` marker. | The examples lack `Run`, `Hit`, `Death` and the hit-zone markers. [Examples](../tools/assets/examples/DINOSAURS.md) |
| Azhdarchid pterosaur | Four-limbed walking rig with folded wings and a `Body` seat bone. `Idle`, `Walk`, `TakeOff`, `Flap`, `Glide`, `Bank`, `Land`, `Hit` and `Death` clips. Hit-zone and `Seat` markers. | Juveniles use the 0.68 scale. |
| Scout bird | Biped bird rig with the same clip and marker set as the pterosaur. Its `TakeOff` is a running hop. | The plumage, broad wings and flight must read differently from the flightless Ochre Terrorbird apex. |
| Rider clips | `RideIdle`, `RideGallop`, `RideThrust`, `RideSwing`, `RideThrow`, `RideHit`, `RideFall` and `RideFly` on the 17-bone rig. | `apply_riding_pose()` stays as the fallback. |
| Tack | A saddle for each ridden species: Deer, Boar, Mammoth, Triceratops, pterosaur and bird. Each has a `FactionTrim` slot and a `Seat` marker. | None exist today. |
| Sky Roost ([Q2](#q2-where-does-the-scout-bird-unlock-and-where-do-flyers-live)) | Building contract with `Stage_Intact`, `Stage_Damaged`, `Stage_Critical`, `Stage_Rubble` and `Collider-convcolonly`, plus `Perch_N` markers. | It would be the 18th building family in the O9 lineage kits and regional palettes, so it needs a GB-style review. |
| Nests | Pterosaur nest props for the Crown Peaks and bird nest props for the canyon cliffs. | Scenery GLBs. |
| Audio | Small and large hoof or gallop loops, a wingbeat loop, flight wind, a Triceratops bellow, a pterosaur call, a bird call and a horn impact cue. | Mounts reuse `animal_roar` and `blessing_cast` until then. |

## Implementation steps

All steps are *proposed*. They start only when the owner approves this brief and the lead gives the go-ahead. Each step ends with its focused verifier.

1. **Rules and data.** `farming_rules.gd` gains the three species in `MOUNTS` and `TAME_CHANCES`, mount classes, rider eligibility, rations, drill length, turn rates, gallop and flight parameters. `perk_system.gd` sets `MAX_LEVEL := 14`, adds two `LEVEL_XP` steps and adds `SKY_ROOST` to `BUILDING_LEVELS`. `game_data.gd` gains `WILDLIFE_DATA` entries and the `SKY_ROOST` building.
2. **Levels 13 and 14.** `campaign_save.gd` adds the Level 12 XP credit. `perks_drawer.gd` gains the next-mount line. The level-12 verifiers are updated.
3. **Species in the world.** `world_placement.gd` gains Triceratops herds and the two nest types. `world_generator.gd` spawns them. `world_mesh_builder.gd` adds procedural blockouts with seats and hit-zone fallbacks. `wildlife_entity.gd` gains species profiles, `livestock_id`, the new snapshot fields and flight state.
4. **Bonds, drill and upkeep.** `human_unit.gd` gains NPC rider mode, visible weapons while mounted and bond and drill fields. `unit_ai_routines.gd` gains riding drill, collecting the mount from the pen and returning it at dusk. `colony_drawer.gd` gains Assign Rider. `colony_upkeep.gd` charges mount rations. `building_entity.gd` exempts trained mounts from pen feeding.
5. **Riders squad.** `combat_command_system.gd` adds the Riders selection and wedge slots. `unit_combat_ai.gd` adds the Charge run-through and wheel. `player_controller.gd`, `hud_drawers.gd`, `hud_panels.gd` and `world_map_overlay.gd` add key `7` and the squad entry. A new preloaded helper, `scripts/entities/mounted_steering.gd`, applies turn rates.
6. **Large-mount navigation.** `overhaul_walkability.gd`, `overhaul_portal_graph.gd`, `overhaul_navigation.gd`, `valley_navigation.gd` and `standing_stone_gate.gd` add the large-agent layer and gate span. `overhaul_ground_motion.gd` applies the slope and wade limits per class. `map_route_planner.gd` uses large-mount ETAs.
7. **Mounted combat.** `player_controller.gd` lifts the saddle exclusions and adds gallop. `chieftain_combat.gd` adds momentum. `npc_melee_swing.gd`, `projectile_3d.gd` and `wildlife_hit_zones.gd` route hits to mount zones. `human_unit.gd` and `wildlife_entity.gd` handle mount death, trample and the horn charge. `skinned_tribesman_trial.gd` and `first_person_viewmodel.gd` add saddle arm poses.
8. **Flight.** A new preloaded helper, `scripts/entities/flight_controller.gd`, holds the flight state machine. `player_controller.gd` adds the flight controls and camera. `map_exploration.gd` adds per-unit sight. `game_state.gd` adds the observer rule for the detail range. `hud_panels.gd` adds the stamina bar and refusal hints. `minimap_widget.gd` and `world_map_overlay.gd` add airborne markers.
9. **Scouts.** This step follows [Q3](#q3-who-rides-the-scout-bird) and [Q4](#q4-how-do-scouts-fly-and-take-orders). The Roost and bird drill use `building_entity.gd` and `unit_ai_routines.gd`. `world_map_overlay.gd` adds the scout order. `travelling_groups.gd` adds air routes for abstract scouts. `faction_controller.gd` handles rival scouts.
10. **Rivals and off-camera.** `faction_controller.gd` adds acquisition and cavalry assignment. `colony_simulation.gd`, `colony_member.gd` and `rival_colony_rules.gd` add simplified mounts, mounted power, upkeep and abstract battles. `travelling_groups.gd` adds mounted members and speed.
11. **Saves.** `campaign_save.gd` adds every field above, the pairing and cap checks and the conservation checks. `world_generator.gd` restores riders.
12. **Performance and docs.** `benchmark_campaign_frames.gd` gains a mounted `battle-30` composition ([Q6](#q6-should-the-30-versus-30-gate-include-cavalry)). `AGENTS.md`, `OVERHAUL_PLAN.md`, `CURRENT_FEATURES.md`, `HANDOFF.md` and `README.md` are updated in the same changes.

## Shared files

The lead is changing these files for O10 or settlement performance. O11 edits them only after the lead's changes land or by agreement. Each edit is listed so the merge can be planned.

| File | O11 edits |
| --- | --- |
| `scripts/core/colony_simulation.gd` | Adds a `mount` sub-snapshot for mounted members on simplify and restore, the mounted term in `military_power()` and `resolve_abstract_battle()`, mount rations in simplified upkeep, rival acquisition and drill while simplified, and mounted travelling members. It also applies the observer rule, under which airborne scouts do not trigger materialisation. |
| `scripts/systems/world_generator.gd` | Spawns Triceratops herds and both nest types from `WorldPlacement`. Replaces the single `restore_mount_from_save()` call with restoring every rider pair. Places restored airborne flyers on safe ground. Restores mounts embedded in records when units rematerialise. |
| `scripts/entities/human_unit.gd` | Adds NPC rider mode through `set_mounted()` for any unit, keeps weapons visible for NPC riders, and adds mounted steering through `mounted_steering.gd` in `_steer_toward()` with the agent class for routes. Lets mounted NPCs use the open-ground sweep where the capsule fits, because the `_mounted` exclusions are at lines 1965 and 2170. Adds the bond, drill and scout fields to `serialize()` and `restore_snapshot()`, mount-death throw and stagger, trample, the horn charge and an airborne skip in hostile scans. |
| `scripts/entities/unit_ai_routines.gd` | Adds riding drill beside `run_train_at_barracks()`, collecting the bonded mount from the pen and returning it at dusk, the scout routine, and an airborne skip in `find_enemy_near_point()` and the related scanners. |
| `scripts/entities/wildlife_entity.gd` | Adds the three species profiles, `livestock_id`, `bonded_rider_id`, `missed_rations`, `mount_stamina` and flight fields in `serialize()` and `restore_snapshot()`. Extends `can_mount()` and `is_trained_mount()` to NPC riders and eligibility. Makes `sync_ridden_transform()` follow any rider. Adds mount hit zones while ridden, flight animation and state, and a pen-feeding exemption flag. |
| `scripts/core/overhaul_ground_motion.gd` | Adds slope and wade limits per mount class and takeoff and landing ground checks. This file has an uncommitted edit in the main checkout, so it needs coordination as well. |
| `scripts/core/travelling_groups.gd` | Adds mounted member snapshots, mounted speed in `_compute_speed()`, straight air routes for abstract scouts, and `livestock_id` in the conservation ledger. |

These O11 files are not currently shared: `farming_rules.gd`, `perk_system.gd`, `game_data.gd`, `campaign_save.gd`, `colony_upkeep.gd`, `colony_member.gd`, `rival_colony_rules.gd`, `world_placement.gd`, `map_exploration.gd`, `map_route_planner.gd`, `overhaul_walkability.gd`, `overhaul_portal_graph.gd`, `overhaul_navigation.gd`, `valley_navigation.gd`, `standing_stone_gate.gd`, `game_state.gd`, `player_controller.gd`, `chieftain_combat.gd`, `unit_combat_ai.gd`, `npc_melee_swing.gd`, `projectile_3d.gd`, `wildlife_hit_zones.gd`, `building_entity.gd`, `world_mesh_builder.gd`, `skinned_tribesman_trial.gd`, `first_person_viewmodel.gd`, `faction_controller.gd`, `combat_command_system.gd`, `arena_rules.gd`, the HUD and drawer scripts, `minimap_widget.gd`, `world_map_overlay.gd`, and `benchmark_campaign_frames.gd`. O11 adds `mounted_steering.gd`, `flight_controller.gd` and the new verifiers. The lead confirms the list before each step starts.

## Verification

Every run uses Godot 4.3 Forward+ on Vulkan through the shared GPU lock (`%TEMP%\cfo10w30\run-case.ps1` with `-Project` and a fresh `-Id`), an isolated `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`, and the 16-tile Crown Ridges bake. Gameplay checks run at 1600×900. UI checks also run at 90% and 110% UI scale. Each result records the command, log path and exit code.

*Proposed new verifiers:*

| Verifier | Covers |
| --- | --- |
| `verify_mounted_units.gd` | Unlock order for the chieftain and warriors at Levels 7, 9, 11 and 12. Class, rank and drill gates. The Triceratops cap across live, travelling and simplified records. Midnight mount rations and the pen-feeding exemption. Riders on key `7` and in the order strip. Follow trail, wedge slots, and Charge run-through and wheel. Large-mount gate avoidance, slope and wade limits. Momentum damage by type. Mount zones from melee and projectiles. Mount-death throw, trample and horn charge. Warm and cold reloads of riders and mounted squads. A pre-O11 save with a mounted leader. |
| `verify_flight.gd` | Takeoff refusals for slope, water, nearby buildings and hostile camps. The 12–50 m band over a ridge. Stamina drain, glide and regeneration. Forced landing at zero stamina and low HP, including over water. 150 m sight. No attacks from the air. Hits from arrows and javelins. Airborne warm and cold reloads restore the flyer landed. A timed flight between two regions with no frame over 50 ms. Colony detail hysteresis while flying. |
| `verify_sky_scouts.gd` | Bird eligibility and drill, the scout order, autopilot, rival scouts, abstract air routes and their reloads. The exact cases follow Q3 and Q4. |

*Updated verifiers:* `verify_farming_taming` (six-species tables), `verify_perks_leveling` (Levels 13–14, skill points, drawers), `verify_campaign_save` (every new field and its invalid cases), `verify_o4b_pacing` (`level_13` and `level_14`), `verify_o4b_pressure` (Level 14), `verify_overhaul_navigation` (a large-agent route between every colony pair), `verify_overhaul_grounding` (large-mount slope), `verify_first_person_pov` (saddle combat in first person), `verify_distant_colonies` (mounted parity within ±15%), `verify_travelling_groups` (mounted ledger), `verify_warband_rally` (Riders), `verify_arena_trials` (dismount at the ring), `verify_npc_melee` and `verify_projectile_impacts` (mount zones), `verify_map_fog` (airborne sight), `verify_campaign_ui` (key `7`, HUD at both UI scales) and `verify_audio_system` (new cues).

*Gates:*

- **Battle.** The mounted battle case from [Q6](#q6-should-the-30-versus-30-gate-include-cavalry) at 1600×900, default settings, 60 fps on the AMD host.
- **World.** W30 travel at a gallop and in flight, with no hitch over 50 ms.
- **Pacing.** A full campaign-clock rerun reopens the O4b review. It measures the first ride around Day 10, which was missed through Day 10 before, the first cavalry, Level 12 around Day 40, and Levels 13 and 14 against [Q5](#q5-how-much-xp-should-levels-13-and-14-cost).
- **Owner.** Gallery GA for each mount asset, a GB-style review for the Roost if it is built, and O11 exit approval.

## Open risks

1. **Frame budget.** C6 had 0.8 ms of headroom. Mounted rigs, wider capsules and trample may need the mount-render work in step 12 before cavalry counts can be raised.
2. **Large-agent routes.** The 30° limit may cut some W7 second routes for Triceratops. The navigation verifier will list them for the owner.
3. **Shared files.** Seven O11 files overlap the lead's O10 and settlement work. Steps 3, 4, 10 and 11 wait for those merges.
4. **Pacing.** Levels 13 and 14 extend the campaign past the approved Day 40 target, and the first-ride target is still unmeasured after the hiring change.
5. **Assets.** Two new flyer rigs, a promoted Triceratops, rider clips, six saddles and possibly a Roost family are a large GA and GB load. Placeholders carry gameplay until then.
6. **Not verified.** This brief comes from reading the code. No Godot run was made.

## Open owner questions

Each question stands on its own. The recommended option is marked.

### Q1. Which giant bird should scouts ride?

The chieftain's flyer is a giant azhdarchid pterosaur with membrane wings that walks on four limbs. Scouts ride a smaller giant bird. The world already has the Ochre Terrorbird, a flightless apex bird in the canyon.

- **A. A teratorn, similar to Argentavis (Recommended).** It is a giant soaring land bird with broad, fingered wings, dark plumage and a bare head, and it nests on the canyon cliffs. *Reason: it is the giant bird the interview described, and it suits inland scouting. Its dark feathered wings and flight separate it from both the pterosaur and the flightless ochre terrorbird.*
- B. A pelagornithid, similar to Pelagornis. It is a giant seabird with very long, narrow wings and a toothed beak, and it nests by the shore. Its silhouette is the most distinct from the terrorbird, but it belongs to the coast.
- C. A giant eagle, similar to the Haast's eagle but scaled up. It is a compact forest and mountain raptor with heavy talons, and it reads as a hunter rather than a lookout.

### Q2. Where does the scout bird unlock, and where do flyers live?

Triceratops unlocks at Level 12 and the pterosaur at Level 14. Level 13 has no unlock yet. Animal Pens hold ground herds within a 4 m radius.

- **A. The bird unlocks at Level 13 with a new Sky Roost building, also at Level 13. The Roost houses and trains both flyers, and wild flyers are tamed at their nests (Recommended).** *Reason: Level 13 gets a reward. Flyers need perches and open takeoff ground that pens do not have. Scouting arrives one level before the chieftain's own flight.*
- B. Both flyers unlock at Level 14 with the Roost, and Level 13 grants only a Skill Point.
- C. The bird unlocks earlier, at Level 10, with the Roost, for mid-game scouting. The pterosaur stays at Level 14.
- D. No new building. Both flyers live in Animal Pens, with the bird at Level 13.

### Q3. Who rides the scout bird?

Cavalry are Spearmen or Javelineers at Rank III with one day of drill. Nothing yet defines a scout.

- **A. An Archer or Javelineer at Rank II or above, bonded to a trained bird after one day of drill at the Roost. At most two scouts per tribe. The chieftain does not ride the bird (Recommended).** *Reason: light ranged classes read as lookouts. A cap of two bounds the fog reveal, the Food cost and the frame cost. The chieftain's flight stays the Level 14 reward.*
- B. As A, and the chieftain can also ride the bird from its unlock level, which gives an earlier, shorter flight.
- C. A new "Scout" role for any adult civilian, outside the warrior ranks and rations, with at most two per tribe.
- D. No riders. A trained bird flies alone from the Roost as a scouting animal.

### Q4. How do scouts fly and take orders?

Flight for the chieftain is free, about 50 m above the ground at about 14 m/s, limited by stamina, with no attacks and with arrows able to hit.

- **A. Scouts fly under the same flight rules on autopilot. The player sends a scout with a "Scout" click on the World Map. The scout flies a straight line over terrain and barriers, circles the point for about 20 s and flies home, landing to rest if its stamina runs out. Rivals send flying scouts through their existing scout dispatch. Off-camera scouts move along the same straight line (Recommended).** *Reason: one flight model serves both flyers. A map order reuses the waypoint and Rally input, and a straight air route is cheap for distant scouts.*
- B. As A, but scouts follow the ground road network in the air and never cross mountains or lakes.
- C. Scouts never fly live. A Roost "Send Scout" action reveals fog along a line after a timer, and nothing can intercept it.
- D. The player takes direct control of a scout for the flight, then returns to the chieftain.

### Q5. How much XP should Levels 13 and 14 cost?

Level 12 needs 4,710 XP in total, and the last step costs 800. The pacing targets place Level 8 around Day 20 and Level 12 around Day 40, which implies about 140 XP per game day late in the campaign. These estimates come from the targets, not from measurement.

- **A. 880 XP to Level 13 and 960 to Level 14, for totals of 5,590 and 6,550. Targets: Level 13 around Day 46 and Level 14 around Day 53, or about 18 hours (Recommended).** *Reason: it continues the approved curve's step of about 75 XP and keeps every earlier threshold and the Level 12 target unchanged.*
- B. 600 and 650 XP, for totals of 5,310 and 5,960. Level 14 arrives around Day 48.
- C. Rescale the whole curve so Level 14 lands around Day 40. Every earlier level and unlock moves earlier, which changes the approved O4b values.
- D. 1,100 and 1,300 XP, for totals of 5,810 and 7,110. Level 14 becomes an endgame prestige goal around Day 57.

### Q6. Should the 30-versus-30 gate include cavalry?

The C6 gate needs a 60 fps battle of 30 against 30. The foot-only case measured 15.87 ms against the 16.7 ms limit. Each rider adds a second animated body. Triceratops is capped at four per tribe, but Deer and Boar cavalry have no cap beyond drill, rank and Food.

- **A. Add a mounted case to the gate. Each side fields 4 Triceratops and 6 Deer or Boar riders among its 30, and the battle must still hold 60 fps. O11 includes the optimisation work this needs (Recommended).** *Reason: the gate covers battles as players will fight them, and it sets a realistic upper mix.*
- B. Keep C6 on foot and add a separate mounted gate at a lower target, such as 50 fps, or a smaller 20-versus-20 battle.
- C. Cap Deer and Boar cavalry at eight per tribe as well, and run the mounted case with each tribe's full cap.
