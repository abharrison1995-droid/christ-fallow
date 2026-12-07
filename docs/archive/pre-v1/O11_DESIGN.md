# O11 Mounted Units — Design Brief

**Status: approved by the owner on 30 November 2026; Steps 1–12 implemented, with the owner gates open.** The owner approved the brief at `dda30dd` as proposed, with the eight points it listed and a ninth about forced landings. They are decisions [C1–C9](#confirmed-points). Prepared on `codex/o11-mounted-units` from `84a8a28`. The owner answered the [O11 interview](O11_INTERVIEW_DRAFT.md#owner-interview) on 29 November 2026 and the six follow-up questions on 30 November 2026. Items marked **Decided** restate the owner's answers. Items marked *(proposed)* began as agent proposals and were approved with the brief. The label is kept to show where each came from. O10 (`overhaul-o10`), the Day 2 wipe-out fix (`373044e`), and UI/UX v2 (`7e79aab`) are now merged on `overhaul`, along with [steps 1 and 2](#implementation-steps) (`18d9766`), and Step 3 adds the live species and blockouts on `overhaul`. [O11 scope](OVERHAUL_PLAN.md#o11--mounted-units) · [Interview findings](O11_INTERVIEW_DRAFT.md#findings) · [P26](CURRENT_FEATURES.md#progression-and-settlement-interview-decisions)

## Owner decisions

| # | Answer | Decision |
| --- | --- | --- |
| 1 | **C** | Two flyers. The chieftain rides a giant azhdarchid pterosaur. Scouts ride a smaller giant bird. The owner accepted roughly double the asset work. |
| 2 | **B** | The Tribal Level cap rises from 12 to 14. Triceratops unlocks at Level 12 and the pterosaur at Level 14. This adds XP steps and reopens the O4b pacing review. |
| 3 | **B** | The chieftain rides every mount. With the bird from the Q3 answer, that is six species. Warriors ride Deer and Boar, and can ride Triceratops as heavy shock cavalry, capped at four per tribe. Rivals field cavalry under the same rules. |
| 4 | A | A Spearman or Javelineer at Rank III or above is assigned a trained mount at the pen and completes one day of Barracks riding drill with that animal. Warriors use the chieftain's species levels. |
| 5 | A | Each trained mount joins the midnight ration wherever it is: Deer 2, Boar 3, Mammoth 5, Triceratops 5, flyer 4 Food. Pen feeding continues only for training and breeding. |
| 6 | A | Mounted warriors form a "Riders" squad selection with the existing five orders. Charge becomes a committed run through the target and a wheel back. Follow trails about 8 m behind. Hold and Rally use a wedge with about 3.5 m spacing. |
| 7 | A | Small mounts go wherever foot units go. Large mounts wade to 1.2 m, climb at most 30°, route around standing-stone gates and keep clear of hut rows. The Arena stays on foot. |
| 8 | A | Free flight with a ceiling about 50 m above the ground, at about 14 m/s, limited by flight stamina. |
| 9 | A | Take off from open dry ground under 12° with no building within 6 m. Land on dry walkable ground, but not inside a hostile camp. At zero stamina or low HP the flyer glides to a forced landing. C9 allows one exception to the hostile camp rule. |
| 10 | A | Flight is for scouting. Airborne sight rises from 60 m to about 150 m. The flyer cannot attack. Hostile arrows and javelins can hit it. |
| 11 | A | Riders swing and throw from the saddle. Ground speed adds up to about +60% damage and knockback, most for stab weapons. Hits resolve on human zones and armour. Mounts get head, body and leg zones and can be targeted. A dying mount throws and staggers its rider. Large mounts trample small foes at speed. Triceratops has a horn charge. |
| 12 | A | Ground riders, mounted squads and bonded animals restore exactly after warm and cold loads. Off-camera and travelling riders keep their animal in their record. An airborne flyer restores landed on safe ground below its saved position. Earlier saves load unchanged. |
| Q1 | A | Scouts ride a teratorn. The owner added "But top level chieftan can ride a pterodactyl", which restates 1C and 2B: the Level 14 chieftain rides the giant azhdarchid pterosaur. |
| Q2 | A | The scout bird unlocks at Level 13 with a new Sky Roost, also Level 13. The Roost houses and trains both flyers. Wild flyers are tamed at their nests. |
| Q3 | **B, changed** | Scouts are Archers or Javelineers at Rank II or above after one day of Roost drill, at most two per tribe. The chieftain can also ride the bird. Option B gave the chieftain a shorter flight. The owner replaced that with "but chieftan can fly for longer and 1st person". |
| Q4 | A | Scouts fly on autopilot under the same flight rules. A World Map Scout click sends one in a straight line. It circles the point for about 20 s and flies home, landing to rest if stamina runs out. Rivals send flying scouts through their existing dispatch. Off-camera scouts follow the same line. |
| Q5 | A | 880 XP to Level 13 and 960 XP to Level 14, for totals of 5,590 and 6,550. |
| Q6 | A | The 30-versus-30 gate gains a mounted case. Each side fields 4 Triceratops and 6 Deer or Boar riders among its 30, and the battle holds 60 fps. |
| C1–C9 | Approved | The [confirmed points](#confirmed-points), including the forced-landing exception to 9A. |
| C10–C13 | Approved | The Step 7 gallop, stamina and large-mount damage values, and the Step 8 flyer eye offset. Answered on 1 December 2026. |
| C14–C17 | Approved | The Sky Roost price and build, the flyer descent speed, the Triceratops frill and mount healing. Answered on 1 December 2026. |

The owner's follow-up reply, verbatim: "q1.A But top level chieftan can ride a pterodactyl. / Q2.A / Q3.B, but chieftan can fly for longer and 1st person. / Q4.A / Q5.A / Q6.A". The options are under [Answered follow-up questions](#answered-follow-up-questions).

## Implications of 1C, 2B and 3B

### A second flyer (1C)

Every flight system is built once and parameterised by species. These systems gain a second flying species:

- **Data.** `FarmingRules.MOUNTS` and `TAME_CHANCES`, `GameData.WILDLIFE_DATA`, and the `SKY_ROOST` entries in `GameData.BUILDINGS` and `PerkSystem.BUILDING_LEVELS`. Owned flyers must pass `CampaignSave._unpack_livestock()`, which today rejects any owned species missing from `TAME_CHANCES`. [farming_rules.gd](../../../scripts/core/farming_rules.gd) · [campaign_save.gd:348-375](../../../scripts/core/campaign_save.gd)
- **World.** Wild nests for both species are seeded through `WorldPlacement` and spawned by `WorldGenerator`. The radar and World Map need nest and airborne markers. [world_placement.gd](../../../scripts/core/world_placement.gd) · [minimap_widget.gd](../../../scripts/ui/minimap_widget.gd) · [world_map_overlay.gd](../../../scripts/ui/world_map_overlay.gd)
- **Flight.** A shared flight helper owns takeoff, the altitude band, stamina, forced landing and landing checks for both species. The chieftain drives either flyer through `PlayerController`. Scouts drive the bird through autopilot.
- **Sight and fog.** `MapExploration.update_sight()` uses the fixed `LEADER_SIGHT` 60 m and `TRIBESMAN_SIGHT` 36 m. It needs a per-unit sight radius so any airborne rider reveals about 150 m. [map_exploration.gd:4-7, 132](../../../scripts/core/map_exploration.gd)
- **Combat filters.** `SpatialIndex` queries measure XZ distance only, so a unit 50 m up appears in every ground scan beneath it. Melee AI, wildlife aggro, trample, NPC separation and interaction scans must skip airborne units. Projectiles, ranged AI and Watchtowers must be able to target them. [spatial_index.gd:111-156](../../../scripts/core/spatial_index.gd) · [unit_combat_ai.gd](../../../scripts/entities/unit_combat_ai.gd) · [projectile_3d.gd](../../../scripts/entities/projectile_3d.gd) · [building_entity.gd](../../../scripts/entities/building_entity.gd)
- **Off-camera.** Distant and travelling scouts need flight speed and a straight air route that ignores ground barriers. `TravellingGroups` routes only through `OverhaulNavigation` today. [travelling_groups.gd](../../../scripts/core/travelling_groups.gd)
- **Detail range.** `ColonySimulation` and `TravellingGroups` each have a `_detail_sources()` that lists every live player unit for the 400 m / 460 m hysteresis. At 14 m/s a flyer crosses the 60 m between the two thresholds in about 4 s. The brief proposes leaving airborne player scouts out of both lists. [colony_simulation.gd:1243](../../../scripts/core/colony_simulation.gd) · [travelling_groups.gd:710](../../../scripts/core/travelling_groups.gd) · [Sight and detail range](#sight-targeting-and-detail-range)
- **Pen rules.** `can_interact()`, `_nearest_available_pen()` (used by `attempt_tame()`), `get_herd()` and the pen feeding clock all name `ANIMAL_PEN`. Flyers need the same paths for `SKY_ROOST`, or they can never be tamed, housed or trained. [wildlife_entity.gd:283-340, 418](../../../scripts/entities/wildlife_entity.gd) · [building_entity.gd:678, 954-986](../../../scripts/entities/building_entity.gd)
- **Seats.** Procedural mounts look up `procedural_heights`, which holds only Mammoth, Boar and Deer. A new species without a `Body` bone fails there, so each needs an entry or a fallback. [wildlife_entity.gd:391](../../../scripts/entities/wildlife_entity.gd)
- **Assets and audio.** The bird is a second rig with its own flight clips, saddle, nest and calls. See [Asset needs](#asset-needs).

### Levels 13 and 14 (2B)

- **Thresholds.** `PerkSystem.LEVEL_XP` has 11 steps and reaches 4,710 cumulative XP at Level 12. **Decided (Q5A):** two more steps of 880 and 960, for 5,590 and 6,550 cumulative XP. The array must grow with the cap, because `xp_for_next_level()` clamps to its last entry. [perk_system.gd:4-5](../../../scripts/core/perk_system.gd)
- **Code that follows the constant.** `GameState.award_xp()`, `PerkSystem.get_level()`, the Perks drawer, the HUD top bar and `CampaignSave` all read `PerkSystem.MAX_LEVEL`. They follow the constant once `LEVEL_XP` has 13 entries. [game_state.gd:848-886](../../../scripts/core/game_state.gd) · [perks_drawer.gd:43, 102](../../../scripts/ui/drawers/perks_drawer.gd) · [hud_panels.gd:636](../../../scripts/ui/hud_panels.gd) · [campaign_save.gd:426-442](../../../scripts/core/campaign_save.gd)
- **Skill points.** Each level grants one point, so a Level 14 tribe has 13. The 13 perks hold 30 ranks, so no tribe runs out of perks. *(Proposed)* Add no new perks. The rival priority lists in `PerkSystem.RIVAL_PRIORITIES` and `DEFAULT_RIVAL_PRIORITY` stay unchanged. Adding a perk would mean adding it to all five lists.
- **Building table.** `BUILDING_LEVELS` ends at the Arena (Level 8). **Decided (Q2A):** the Sky Roost is added at Level 13. The Perks drawer's "Level N buildings" line already looks up the next unlock. *(Proposed)* It gains a "Level N mounts" line from `FarmingRules.MOUNTS`, because riding unlocks are not buildings.
- **Raid pressure.** `RivalColonyRules.player_pressure_tier()` puts Level 11 and above in the top tier. Levels 13 and 14 stay there. The O4b pressure table row "11–12" becomes "11–14". [rival_colony_rules.gd:20-28](../../../scripts/core/rival_colony_rules.gd)
- **Shrines.** `ShrineRules.offer()` adds one danger step from Level 7. It has no cap-dependent term. [shrine_rules.gd:107-108](../../../scripts/core/shrine_rules.gd)
- **Saves at the old cap.** `award_xp()` drops XP at the cap and `CampaignSave` stores `xp = 0` at `MAX_LEVEL`. An existing Level 12 save would resume at 0 XP toward Level 13. *(Proposed)* When `xp_by_source` is present, the validator credits `max(0, sum(xp_by_source) − 4,710)` as Level 13 progress, capped below the next threshold. This only edits the save dictionary, as the existing legacy conversion does. Saves without `xp_by_source` keep 0.
- **Verifiers that assume Level 12.** No verifier asserts `MAX_LEVEL == 12` directly. These change:
  - `verify_o4b_pacing.gd` stores `"level_12": 40` in `MILESTONE_DAYS` and loops over `[2, 5, 8, 12]` at lines 131 and 255. Add `level_13` and `level_14` targets.
  - `verify_o4b_pressure.gd` samples `[1, 12]` and `[1, 3, 5, 8, 11, 12]` at lines 36 and 42. Add Level 14 to both lists.
  - `verify_farming_taming.gd` hard-codes `MOUNT_SPEEDS` and `MOUNT_LEVELS` for three species. Its speed loop asserts each species is faster than the one before, so the new species need an explicit order.
  - `verify_world_systems.gd:370` and `verify_first_person_pov.gd:350, 668` set Levels 12 and 11 as fixtures. They stay valid.
- **Documents.** The finish-line pacing row, O4a step 2, P11 and P12 in CURRENT_FEATURES, and the `Lv.1–12` references in AGENTS.md and README are updated in the implementation change, not now.

### Triceratops cavalry (3B with 7A)

- **Cap.** **Decided (C7).** The cap counts warriors bonded to a Triceratops, whether riding, dismounted, travelling or in a simplified colony. The chieftain's own Triceratops does not count. Trained Triceratops beyond the cap can still serve as the chieftain's mount or as herd animals. Rivals use the same cap.
- **Large-mount rules.** Triceratops is a large mount under 7A, with Mammoth and the pterosaur on the ground. Its proposed 0.95 m capsule radius cannot pass the 1.46 m standing-stone gate gap, so its routes treat the whole gate span as solid. The 30° slope limit removes some steep road grades that foot units use. The implementation must prove that every colony pair keeps at least one large-mount route, and report which W7 second routes do not.
- **Hut rows.** Navigation ignores agent radius today. A separate large-agent walkability layer inflates building footprints by about 1 m. Its rules are under [Ground navigation](#ground-navigation).
- **Frame budget.** C6 measured 15.87 ms against the 16.7 ms limit with 60 foot fighters at O5. The later W30 battle case misses that limit. Each mounted fighter adds a second skinned rig, a wider capsule and, today, the full `move_and_slide()` path, because `HumanUnit` excludes `_mounted` units from the open-ground sweep. Up to eight Triceratops in a two-colony battle are the heaviest rigs. **Decided (Q6A):** the gate carries 4 Triceratops and 6 Deer or Boar riders per side, which is 20 more animated bodies. The case starts over budget. See [risk 1](#open-risks). [human_unit.gd:1965, 2170](../../../scripts/entities/human_unit.gd) · [C6](../../PERFORMANCE.md#o5-engine-frame-breakdown)

## Roster and unlocks

| Species (working ID) | Unlock | Chieftain | Warriors | Class on the ground | Mounted speed | Daily ration |
| --- | ---: | --- | --- | --- | ---: | ---: |
| Deer (`DEER`) | 7 | Yes | Cavalry | Small | ×1.58 | 2 |
| Tusked Boar (`BOAR`) | 9 | Yes | Cavalry | Small | ×1.32 | 3 |
| Woolly Mammoth (`MAMMOTH`) | 11 | Yes | No | Large | ×1.15 | 5 |
| Triceratops (`TRICERATOPS`) | 12 | Yes | Heavy cavalry, at most 4 | Large | ×1.25 *(proposed)* | 5 |
| Teratorn scout bird (`TERATORN`) | 13 | Yes | Scouts, at most 2 | Small | ×1.0 walking *(proposed)*, 14 m/s flying | 3 *(proposed)* |
| Azhdarchid pterosaur (`AZHDARCHID`) | 14 | Yes | No | Large | ×1.0 walking, 14 m/s flying | 4 |

The levels, the rider columns, both flight speeds and every ration except the bird's are **Decided**. The rest is *proposed*.

*Proposed species data* for `GameData.WILDLIFE_DATA`:

| Species | HP | Armour | Capsule radius × height | Tame chance | Habitat |
| --- | ---: | ---: | --- | ---: | --- |
| Triceratops | 480 | 6, with frill resistance on the head zone | 0.95 × 2.1 m | 0.35 | Herds in the Badlands and Ridge plains |
| Azhdarchid | 260 | 2 | 0.90 × 2.6 m | 0.30 | Nests in the Crown Peaks |
| Teratorn | 120 | 0 | 0.55 × 1.5 m | 0.45 | Nests on the canyon cliffs |

- *(Proposed)* Wild flyers are tamed at their nest with `E` and Food as other species are. Taming at the nest is **Decided (Q2A)**. The chieftain tames on foot within `SCAN_RANGE_LIVESTOCK` (4.2 m), so every nest needs a ground route and walkable ground beside it. Nests use the `WorldPlacement` seed and are stored like other wildlife.
- *(Proposed)* A tamed flyer flies itself to the Roost in a straight line, because ground travel could strand it on a cliff. The Roost has four perches and trains a flyer with the same two feedings as a pen. Flyers do not breed in O11. Replacements come from nests.
- **Approved for the Step 3 blockouts.** Seat offsets in actor-local metres and leg spreads are Triceratops `(0, 1.82, 0.22)` and 50°, azhdarchid `(0, 1.72, 0.15)` and 38°, and teratorn `(0, 1.25, 0.10)` and 28°. The Step 8 flyer profiles will use the approved spreads. The procedural mounts carry `Seat` and head, body and leg hit volumes until Gallery GA approves the GLBs. [Rules](../../../scripts/core/farming_rules.gd) · [Blockouts](../../../scripts/core/world_mesh_builder.gd)
- **Approved for Step 3.** Each ground habitat has a Triceratops herd of three with Mammoth roam, retaliation and harvest defaults. Each flyer region has two seeded nests with one grounded, non-attacking animal per nest and Deer harvest yields. Existing v5 campaigns retain their saved wildlife roster.

## Eligibility and drill

- **Decided (4A).** A warrior can ride when four things hold. They are a Spearman or Javelineer. They hold Rank III or above in their trained skill. A trained, mature mount of a species the tribe's level allows is assigned to them at a pen. They have finished one day of Barracks riding drill with that animal.
- *(Proposed)* "One day of drill" means one game day of daylight drill time, which is 600 simulation seconds at the base rate, matching the Rank I training length. The warrior leads the animal from the pen to the Barracks during daylight work hours, using `UnitAIRoutines.run_train_at_barracks()`. Barracks Drillmasters speeds drill like training. Drill progress is stored per warrior, and it survives reload and is not lost when work is interrupted. [unit_ai_routines.gd:560-600](../../../scripts/entities/unit_ai_routines.gd)
- *(Proposed)* Assignment is made in the Colony drawer's Fields & Herds view, which lists each trained animal with its bonded rider and an **Assign Rider** control. The bond is one rider per animal and one animal per rider. A role or class change, a Rank below III or the rider's death breaks the bond. A new bond restarts drill.
- **Decided (Q3B, changed).** A scout is an Archer or Javelineer at Rank II or above who has finished one day of Roost drill with a trained, mature bird. A tribe has at most two scouts. The chieftain can also ride the bird.
- *(Proposed)* Rank II uses the warrior's `ranged_rank`. Roost drill takes the same 600 simulation seconds, at the Roost, and Barracks Drillmasters does not shorten it. The bond follows the cavalry bond rules, and a Javelineer who qualifies for both holds one bond. The two-scout cap counts bonds across live, travelling and simplified records.
- **Decided (C4).** The chieftain needs no drill, as with every other mount, and rides any trained bird that has no bonded scout. The chieftain's bird does not use one of the two scout places.
- **Decided (3B).** Mammoth and the pterosaur carry only the chieftain. Triceratops carries the chieftain or up to four bonded warriors per tribe.
- *(Proposed)* Warhorn volunteers never ride. Children, wounded, out-of-commission and Arena units never ride.
- **Decided (C8).** Rivals assign cavalry with the same rules. Rival leaders stay on foot in O11, because the diplomacy `E` card, succession and rival leader AI assume a leader on foot. Rival scouts do fly (**Decided, Q4A**). Only rival leaders' riding and flight are out of scope.

## Upkeep

- **Decided (5A).** Midnight charges each trained mount a ration wherever it is: Deer 2, Boar 3, Mammoth 5, Triceratops 5, pterosaur 4. *(Proposed)* The scout bird costs 3.
- *(Proposed)* `ColonyUpkeep.food_required()` gains a livestock term counting live owned trained mounts and mounts held in travelling and simplified records. People are fed first and mounts after.
- *(Proposed)* A mount that misses two consecutive midnight rations refuses riders until it is fed once at a pen. Training is never lost.
- **Decided (5A).** Pen feeding continues only for training and breeding. *(Proposed)* `BuildingEntity` pen feeding skips trained adult mounts. Juveniles, untrained animals and breeding pairs still cost 2 Food per pen interval. [building_entity.gd:678-682, 965-986](../../../scripts/entities/building_entity.gd)
- *(Proposed)* The upkeep line appears in the midnight log and in the Colony drawer's herd view.

## Squads and formation

- **Decided (6A).** Mounted warriors form a separate "Riders" selection. The five orders are unchanged.
- *(Proposed)* Key `7` selects Riders on foot and in the World Map. Key `1` (All) includes them. A mounted Spearman leaves the Spearmen selection while bonded, so foot orders stay unchanged. The squad bar and order strip gain a Riders entry in `HUDDrawers.SQUAD_CLASS_SPECS`. [player_controller.gd:460-471](../../../scripts/entities/player_controller.gd) · [world_map_overlay.gd:502-503](../../../scripts/ui/world_map_overlay.gd) · [hud_drawers.gd:4](../../../scripts/ui/hud_drawers.gd)
- **Decided (6A).** *(Proposed details)*
  - **Follow.** Riders take wedge slots trailing about 8 m behind the chieftain, facing the chieftain's heading. When the chieftain rides, the slots keep pace.
  - **Hold and Rally.** Riders form a wedge with 3.5 m spacing, or twice the capsule radius plus 1.5 m for large mounts, facing the direction of the order. Slots snap to walkable ground in the rider's mount class.
  - **Charge.** A rider commits to a target, runs through it to a point about 12 m beyond, wheels at the mount's turn rate and charges again while targets remain. Riders stay within the existing Charge search radius.
  - **Retreat and Guard Base.** Both behave as on foot, with mounted speed and mounted routes.
- *(Proposed)* Mounted steering adds turn rates and acceleration. Turn rates are Deer 240°/s, Boar 200°/s, Triceratops 90°/s and Mammoth 70°/s, with acceleration of about 6 m/s². A shared helper applies them for NPC riders and the ridden chieftain. Foot steering stays instant.
- *(Proposed)* Rally's regroup window and its save behaviour apply to Riders unchanged.

## Ground navigation

- **Decided (7A).** Deer, Boar and the scout bird on the ground use the foot rules, including gates and fords up to 0.8 m. Mammoth, Triceratops and the pterosaur on the ground wade to 1.2 m, climb at most 30°, route around standing-stone gates and keep clear of hut rows. The Arena stays on foot.
- *(Proposed)* `OverhaulWalkability` gains a second, large-agent flag layer on the same 4 m cells. It applies a 30° slope limit and a 1.2 m wade depth, and it erodes walkable space by about 1 m around registered building footprints. `OverhaulPortalGraph` gains cluster labels and border links for that layer. The layer is built off the scene thread the first time the tribe has a large ridden mount, and it is cached for later use. [overhaul_walkability.gd:7-17](../../../scripts/core/overhaul_walkability.gd) · [overhaul_portal_graph.gd](../../../scripts/core/overhaul_portal_graph.gd)
- *(Proposed)* `OverhaulNavigation` route requests take an agent class (`"foot"` or `"large"`). `HumanUnit._steer_toward()` passes the class of the current mount. `ValleyNavigation` registers each standing-stone gate as a solid span for the large layer. Building registrations update both layers. [overhaul_navigation.gd](../../../scripts/core/overhaul_navigation.gd) · [valley_navigation.gd](../../../scripts/core/valley_navigation.gd) · [standing_stone_gate.gd](../../../scripts/core/standing_stone_gate.gd)
- *(Proposed)* `OverhaulGroundMotion` reads the mount class for the slope and wade limits on the ridden body. The chieftain on a large mount is held to the same limits, and the Build hint explains a refusal such as "Too steep for a Triceratops". [overhaul_ground_motion.gd](../../../scripts/core/overhaul_ground_motion.gd)
- *(Proposed)* Arena entry dismounts any rider at the ring edge. The existing Trial dismount covers the chieftain. [arena_rules.gd:354](../../../scripts/core/arena_rules.gd)
- *(Proposed)* Mounted ETAs on the World Map use the large-agent route when the chieftain rides a large mount. [map_route_planner.gd:177-185](../../../scripts/core/map_route_planner.gd)

## Flight rules

- **Decided (8A–10A).** Free flight about 50 m above the ground at about 14 m/s, limited by stamina. Takeoff from open, dry ground under 12° with no building within 6 m. Landing on dry walkable ground, but not inside a hostile camp, apart from the forced-landing exception in C9. A forced landing at zero stamina or low HP. Sight about 150 m while airborne. No attacks from the air. Hostile arrows and javelins can hit a flyer.
- **Decided (Q3B, changed).** The chieftain flies both species, flies for longer, and flies in first person.

### Endurance

**Decided (C1).** "Longer" means longer than a warrior scout on the same bird. The pterosaur then flies longer again, so Level 14 stays a real reward.

| Rider and flyer *(all values proposed)* | Level | Cruise time | Range at 14 m/s | Reach from Awakening Camp |
| --- | ---: | ---: | ---: | --- |
| Scout on the teratorn | 13 | 240 s | 3.4 km | One way to any colony. The 3.6 km round trip to Forest or Shore needs a rest. |
| Chieftain on the teratorn | 13 | 360 s (×1.5) | 5.0 km | Forest or Shore (1.8 km) and back. Ridge (2.6 km) and Badlands (2.7 km) need a landing. |
| Chieftain on the pterosaur | 14 | 480 s | 6.7 km | Any colony and back without landing, at most 5.4 km. |

Reach is straight-line distance between the colony sites in [Crown Ridges](../../../data/world/crown_ridges.tres). It leaves out the extra cost of climbing.

| Flight value *(all proposed)* | Teratorn | Pterosaur |
| --- | ---: | ---: |
| Cruise speed | 14 m/s | 14 m/s |
| Climb rate | 3.5 m/s | 5 m/s |
| Turn rate | 80°/s | 60°/s |
| Glide, with no move input | 8 m/s at half the cruise drain | 8 m/s at a quarter of the cruise drain |
| HP and armour | 120 and 0 | 260 and 2 |

- *(Proposed)* Climbing drains stamina at 1.5 times the cruise rate. Stamina returns on the ground at twice the cruise drain, so a full rest takes 120 s for a scout, 180 s for the chieftain's bird and 240 s for the pterosaur. It is stored as a fraction from 0 to 1, so a bird that changes rider keeps the same share of its time.
- **Decided (C3).** Both flyers cruise at 14 m/s, because 8A and Q4A give one set of flight rules. The first draft of this brief had the bird at 12 m/s. The pterosaur is worth reaching for its range, faster climb, longer glide and more than twice the HP.

### Controls and flight movement

- *(Proposed controls)* On a landed flyer, `Space` takes off when the ground allows it. Otherwise the HUD names the reason, for example "Too steep to take off". `Space` is dash on foot, which already refuses while mounted. While airborne:
  - `WASD` picks a heading relative to the camera, as on the ground, and the flyer turns to it at its turn rate. Releasing the keys glides straight ahead. A flyer never hovers.
  - Holding `Space` climbs and holding `Shift` descends. Sprint already ignores `Shift` while mounted.
  - `E` lands when the ground below is valid. `_try_interact_or_harvest()` sends every mounted `E` to `_try_dismount()` today, so it needs an airborne branch. Dismounting is possible only on the ground.
  - `Z`, the POV button and the scroll wheel switch between first and third person at any time, on either flyer.
  - Build placement, world `E` actions, blessing, melee, guard and javelins are unavailable.
- *(Proposed altitude band)* The flyer keeps between 12 m and 50 m above the sampled heightfield. The 12 m floor keeps it clear of Watchtowers and huts. It looks 2 s ahead so it rises before ridges. Airborne movement is kinematic against `OverhaulHeightfield`. It replaces the gravity and `move_on_ground()` steps of `_move_leader()`, and it skips the landmark speed bonus, hazard contact in `ridden_contact()`, stagger stops and knockback. The map edge clamp still applies. [player_controller.gd:745-841](../../../scripts/entities/player_controller.gd) · [wildlife_entity.gd:396-411](../../../scripts/entities/wildlife_entity.gd) · [overhaul_heightfield.gd](../../../scripts/core/overhaul_heightfield.gd)
- **Panels.** `_move_leader()` does not run while a drawer or the World Map blocks input, unless auto-travel is active, but the simulation keeps running. A flyer would hang in the air. *(Proposed)* The flight step runs on every simulation tick. Without input the flyer glides on its heading, rises over terrain and drains stamina. Pause and conquest still stop it. [player_controller.gd:703-727](../../../scripts/entities/player_controller.gd)
- *(Proposed)* A map route and auto-travel in flight use a straight line and an ETA at flight speed. The flyer circles on arrival. Auto-travel stops when stamina falls below 15%.
- *(Proposed landing rule)* "Inside a hostile camp" means within 80 m of the camp position of a faction at war with the rider's faction. The takeoff and landing checks reuse `BUILD_SLOPE_DEGREES` and the dismount clear-ground test. [overhaul_ground_motion.gd:10](../../../scripts/core/overhaul_ground_motion.gd) · [player_controller.gd:1774-1797](../../../scripts/entities/player_controller.gd)
- *(Proposed forced landing)* At zero stamina, or below 25% mount HP, the flyer glides forward and descends at about 6 m/s to the nearest dry walkable cell within 200 m that is outside hostile camps, found through the walkability grid. Over water or lava it keeps gliding. **Decided (C9).** If no other dry walkable cell exists, it may come down inside a hostile camp. This is the one exception to 9A, and it means the glide always ends.
- **Decided (C6).** A flyer cannot die in the air. Damage that would kill it leaves 1 HP and starts a steep forced landing at 12 m/s. It dies on touchdown, and the ground [mount death](#mounted-combat) rule throws the rider. A scout who is downed in the air stays in the saddle until the bird lands. This closes a gap: `WildlifeEntity._die()` calls `dismount_from()`, which only clears the link, so an airborne rider would fall without fall damage or a landing spot. [wildlife_entity.gd:586-591](../../../scripts/entities/wildlife_entity.gd) · [player_controller.gd:1799](../../../scripts/entities/player_controller.gd)

### First-person flight

First person already works on a ground mount. `can_toggle_first_person()` has no mounted check, and `_update_camera()` has a mounted branch with no head bob, an eye offset of −0.24 m, pitch limits of −65° and 70°, and a 72° field of view. `verify_first_person_pov` covers Deer, Boar and Mammoth. **Decided (C2):** first person works on both flyers, and the player can switch POV in flight. Flight changes the following, all *(proposed)*.

- **Heading.** First person sets `leader_unit.rotation.y` from `cam_yaw` in both `_move_leader()` and `_update_camera()`. In flight the look direction stays instant and the body turns toward its heading at the turn rate, so both assignments need an airborne branch. [player_controller.gd:819, 850](../../../scripts/entities/player_controller.gd)
- **Eye.** Each flyer gets a first-person eye offset in `FarmingRules.MOUNTS`, because `set_first_person_view()` hides the rider's body but not the mount. The neck and wing roots stay in view as a cockpit. The head and neck must leave the centre of a 1600×900 view clear at the default pitch, and looking down to −65° must show the ground beside the neck. Both are checked at GA.
- **Roll.** The camera uses `look_at(..., Vector3.UP)` and has no roll. Flight adds at most 8° of roll in a turn. Reduced Motion sets it to zero and stops the wingbeat sway.
- **Viewmodel.** `update_viewmodel()` only shifts the arms while mounted, and it keeps the weapon and javelin in view. An airborne state hides them, shows the forearms holding the saddle strap, and turns off motion driven by `speed_ratio`, which is about 2.4 at 14 m/s. [first_person_viewmodel.gd](../../../scripts/entities/first_person_viewmodel.gd)
- **Reticle.** The aim reticle hides in the air, because there are no attacks. `sync_pov_state()` shows it whenever first person is active. [hud_panels.gd:611-621](../../../scripts/ui/hud_panels.gd)
- **Third person.** The mounted distance and pivot rules stay. The terrain ray and 0.65 m pivot clamp already handle height.
- **Continuity.** Takeoff and landing keep the current POV. POV follows succession and in-campaign reload as now, and a fresh campaign session opens in third person.

### HUD and input

- *(Proposed)* The combat dock gains a flight stamina bar with height above ground, shown on any flyer. `sync_leader_action_hint()` shows "[Space] Take off" on the ground, "[E] Land" in the air, and the refusal reason when landing is invalid. These replace "[E] Dismount" and "Dismount to throw" in flight. [hud_panels.gd:783-793](../../../scripts/ui/hud_panels.gd)
- *(Proposed)* A low-stamina warning appears at 25%, and a forced-landing banner names the cause. Both use text and a shape as well as colour. The bar and prompts are checked at 90% and 110% UI scale in both POVs.
- *(Proposed)* The World Map toolbar gains **Scout** beside **Rally Squad**, armed by its button or `F` while the map is open, with the same toggle, click and Trial-block behaviour. The click ignores ground walkability. The nearest free scout takes the order. An error names the reason when no scout is ready. [world_map_overlay.gd:194-200, 493-505, 654-695, 737](../../../scripts/ui/world_map_overlay.gd)

### Scouts

- **Decided (Q4A).** One Scout click sends one scout in a straight line. It circles for about 20 s and flies home. It lands to rest when its stamina runs out.
- *(Proposed)* A scout lands on valid ground before zero stamina, rests to full and continues. **Decided (C5).** It climbs to 40 m for the journey. At the target it descends to 14 m and flies one lap of about 44 m radius, which takes 20 s at 14 m/s. The 22 m Watchtower range and the 17.5 m bow range reach it at 14 m. Neither reaches it at 40 m.
- *(Proposed)* A scout whose bird falls below 50% HP turns for home. A new order replaces the current one. Orders are accepted at any hour and refused during a Chieftain's Trial. Fog, last-known camps and alerts work as for any scout.
- *(Proposed)* Player scouts stay live units, as player travelling groups do, with kinematic flight and no physics sweep.
- **Decided (Q4A).** Rivals send flying scouts through the existing scout dispatch. *(Proposed)* `FactionController._try_dispatch_rival_scout()` and `ColonySimulation._launch_scout()` choose a bonded scout first and fall back to a foot scout. The travelling group holds the bird and a straight air route. [faction_controller.gd:452](../../../scripts/systems/faction_controller.gd) · [colony_simulation.gd:1016](../../../scripts/core/colony_simulation.gd)
- **Decided (C5).** A simplified hostile colony has no live defenders to shoot. While a player scout circles within 60 m of one, each 2 s of the lap applies one volley from its recorded Archers, Javelineers and Watchtowers, using the same reach at 14 m height.

### Sight, targeting and detail range

- *(Proposed targeting)* Melee AI, wildlife aggro, trample and separation skip any unit more than 3 m above the ground. Hostile archers, javelineers and Watchtowers target flyers within their normal 3D range, so a flyer well above 22 m is out of reach unless a perk extends the tower. Projectiles test the rider first and then the flyer's zones, as for ground mounts. [building_entity.gd:764-775, 1056-1077](../../../scripts/entities/building_entity.gd)
- *(Proposed sight and detail range)* Any airborne rider reveals fog within 150 m. The chieftain still counts in `_detail_sources()` in the air. Airborne player scouts are left out of both functions, so they update fog and last-known camps without materialising colonies. `update_last_known_camps()` already reads `colony_simulation.get_buildings()` for simplified colonies. [map_exploration.gd:238-280](../../../scripts/core/map_exploration.gd)
- *(Proposed)* Region and landmark discovery keep using the chieftain's XZ position, so flight discovers them early. Their XP is one-time, and the pacing rerun measures it. [progression_rules.gd:28-38](../../../scripts/core/progression_rules.gd)

### Terrain streaming in flight

- The terrain streams 64 m collider chunks in a five-by-five square around the chieftain (320 m). At 14 m/s a new row of five is due every 4.6 s, and the render LOD is reselected about 4.7 times a second. [overhaul_chunked_terrain.gd:13](../../../scripts/core/overhaul_chunked_terrain.gd)
- The W30 travel benchmark moves the chieftain at 24 m/s on the ground. The O10 branch records 11.3 / 16.2 / 35.7 ms with no hitch over 50 ms (`w4-tr`). On `84a8a28`, where this branch starts, the matched runs had 3 and 4 hitches. Flight speed alone is inside the measured range. The view from 50 m is not measured. It shows more terrain, more dressing batches, and shadows and haze from above.
- *(Proposed)* Airborne movement needs no colliders, so only landing does. The final descent waits until `collision_covers()` is true for the landing cell. A forced landing uses the same wait while holding the glide.
- *(Proposed)* A flight case joins `--scenario=travel` at 14 m/s and 50 m height, in both POVs. It runs after the O10 branch merges.

### Leader death and succession in flight

- *(Proposed)* When the chieftain dies in the air, the body is placed on the nearest dry ground below before `_die()` runs succession. `_process_dead_corpse()` has no movement, so a body left in the air would hang there. The riderless flyer finishes its landing and returns to the Roost on its own. [human_unit.gd:1557-1598, 1674](../../../scripts/entities/human_unit.gd)
- Succession runs synchronously inside `_die()`, and `attach_leader()` first clears the old mount. `handle_player_leader_death()` takes the first adult warrior it finds, which can be a flying scout or riding cavalry. *(Proposed)* Units on the ground are preferred. If only an airborne scout is left, they become chieftain in the air and keep the bird. The bond becomes the chieftain's ride, which frees a scout place. Riding cavalry promoted the same way keep their mount. POV follows as it does now. [faction_controller.gd:93-121](../../../scripts/systems/faction_controller.gd)

## Mounted combat

- **Decided (11A).** Saddle combat uses the O5 swing and throw. Ground speed adds up to about +60% damage and knockback. Rider hits resolve on human zones. Mounts have zones and can be targeted. A dying mount throws its rider. Large mounts trample at speed. Triceratops has a horn charge.
- *(Proposed chieftain controls)* The chieftain can swing, thrust, guard, parry and throw javelins from the saddle. `Shift` gallops on a ground mount and drains a mount stamina pool, since dash is disabled while mounted. The blessing stays blocked while mounted. The O5 strike force gains the momentum term. [player_controller.gd:740, 1082, 1100-1103, 1292, 1470, 1825](../../../scripts/entities/player_controller.gd) · [chieftain_combat.gd:110-136](../../../scripts/entities/chieftain_combat.gd)
- *(Proposed momentum)* The damage and knockback multiplier is `1 + 0.6 × clamp(forward speed ÷ gallop speed, 0, 1) × w`. The weight `w` is 1.0 for stab, 0.8 for blunt and 0.6 for slash. "Forward speed" is the mount's speed along the strike direction, so a strike against the direction of travel gains nothing.
- *(Proposed NPC riders)* Mounted NPCs use the existing class attack paths with the momentum term. They keep their weapon visible, which reverses the current `set_mounted()` hand-mount hiding for NPC riders. Skinned rider poses override the arms during an attack. [human_unit.gd:644-652](../../../scripts/entities/human_unit.gd)
- *(Proposed hit routing)* The animated NPC sweep and projectiles test the rider's skinned zones and the mount's `HitZone_Head`, `HitZone_Body` and `HitZone_Legs` volumes, and the first contact wins. Procedural mounts use capsule fallbacks, as older wildlife rigs do. Mount hits use the wildlife zone rules: head ×1.25, legs ×0.80, body by species resistance, then armour. [npc_melee_swing.gd:64-105](../../../scripts/entities/npc_melee_swing.gd) · [projectile_3d.gd:126-177](../../../scripts/entities/projectile_3d.gd) · [wildlife_hit_zones.gd](../../../scripts/entities/wildlife_hit_zones.gd)
- *(Proposed mount death)* The rider lands on the nearest clear ground. They take a fall of 8% of their maximum HP and are staggered for 1.5 s. The bond is cleared. An NPC rider rejoins their class squad on foot. The chieftain path places the rider and then calls `dismount_from()`, which only clears the link.
- *(Proposed trample)* A Mammoth or Triceratops above 60% of its gallop speed hits hostile non-leader humans and small wildlife inside a 70° front cone reaching its capsule radius plus 0.6 m. Each victim takes blunt damage and knockback scaled by speed, at most once per 0.5 s. Trample runs only inside the 25 m fidelity radius and uses the spatial index.
- *(Proposed horn charge)* A galloping Triceratops that meets a hostile in a 40° front cone within 3 m plays `HeadCharge`. The charge deals stab damage scaled by momentum with strong knockback, then has a 6 s cooldown. It triggers automatically for NPC riders and the chieftain.
- *(Proposed protection)* Mounts keep the current owner and ally protection. Hostile wildlife can attack a ridden mount.
- *(Proposed off-camera power)* `ColonySimulation.military_power()` adds `0.15 × mount max HP` plus a 30% attack bonus for each mounted warrior. The live and simplified parity check must stay within ±15%. [colony_simulation.gd:101-109](../../../scripts/core/colony_simulation.gd)

## Rivals and off-camera

- **Decided (3B).** Rivals field cavalry under the player's rules.
- *(Proposed acquisition)* Rivals do not tame wild animals today. `FactionController` gains an abstract acquisition step. A rival with a completed pen, a Food reserve and the species level adds one trained mount at its pen at most once per game day. The mount costs the tame cost plus two pen feedings. The rival then bonds it to an eligible warrior, who drills at the rival Barracks. The faction timer is saved. [faction_controller.gd:8](../../../scripts/systems/faction_controller.gd)
- *(Proposed)* `SKY_ROOST` joins `COLONY_PROJECTS` in both `faction_controller.gd` and `rival_colony_rules.gd`, behind its Level 13 gate. Rivals were at Levels 2–4 on Day 10 in the O4b trials, so flying rival scouts are a late-game feature and the verifier uses a Level 13 fixture. [rival_colony_rules.gd:8-11](../../../scripts/core/rival_colony_rules.gd)
- *(Proposed)* Simplified rival colonies run the same acquisition and drill against `ColonyMember` records. Rival raids and abstract battles include their cavalry.
- *(Proposed records)* A mounted warrior who leaves full detail carries the mount inside their record, either in a `ColonyMember` snapshot or a travelling-group member. On rematerialisation, the mount respawns under the rider, or at the pen if the rider is on foot. A travelling group moves at the slowest member's mounted speed. [colony_member.gd](../../../scripts/core/colony_member.gd) · [travelling_groups.gd:792-800](../../../scripts/core/travelling_groups.gd)

## Saves

All new fields are optional in v5. Each has validation in `CampaignSave` and the default shown. Validation builds ID sets and never touches live nodes.

| Record | Field | Type and rule | Default when missing |
| --- | --- | --- | --- |
| Owned wildlife | `livestock_id` | Positive int, unique across live wildlife and embedded mounts | Assigned in save order during validation |
| Owned wildlife | `rider_unit_id` (extended) | A live unit of the owner faction. The unit is the leader or a bonded eligible warrior. One rider per animal and one animal per rider. | `0` |
| Owned wildlife | `bonded_rider_id` | A unit ID of the owner faction, live or in a record. Triceratops bonds are at most 4 and teratorn bonds at most 2 per faction. | `0` |
| Owned wildlife | `missed_rations` | Int 0–2 | `0` |
| Owned wildlife | `mount_stamina` | Float from 0 to 1, a fraction of the species stamina budget | `1.0` |
| Owned flyer | `flight_state` | `"grounded"` or `"airborne"`. An airborne flyer restores on safe ground below its position (12A). | `"grounded"` |
| Owned flyer | `flight_stamina` | Float from 0 to 1, a fraction of the rider's cruise time | `1.0` |
| Unit | `bonded_mount_id` | A `livestock_id` of the same faction, mirroring `bonded_rider_id` | `0` |
| Unit | `riding_drill` | Float from 0 to the drill length, for the bonded animal | `0.0` |
| Unit (scout) | `scout_task` | Target position, a phase of `"outbound"`, `"circling"`, `"resting"` or `"returning"`, remaining circle time, and home point | Absent |
| Travelling group | `air_route` | Bool. `true` uses the straight line and flight speed. Valid only for kind `"scout"` with a flyer `mount`. | `false` |
| Travelling group on an air route | `air_lap`, `air_rest` | Seconds of the lap left, 0–20, and seconds of rest left. Present only with `air_route`. | Absent |
| `ColonyMember` and travelling member snapshots | `mount` | A wildlife snapshot without a position. Its `livestock_id` must not also exist live. | Absent |
| Faction controller and simplified colony | `mount_acquire_timer` | Float of at least 0 | One game day |
| Faction | `xp` at Level 12 | Credited from `xp_by_source` as above | Existing value |

- *(Proposed)* The single-rider rule in `CampaignSave` becomes a per-faction pairing check. A save from before O11 has one leader rider and no bonds, so it passes unchanged. [campaign_save.gd:181-236](../../../scripts/core/campaign_save.gd)
- *(Proposed)* Restoring an airborne flyer (12A). `HumanUnit.setup()` and `WildlifeEntity.setup()` already snap a saved position to the ground, but the ground straight below may be water, lava or a cliff. `WorldGenerator.restore_from_save()` takes `focus` from the saved leader position and calls `_ensure_terrain(focus)` first, so the safe cell must be found before that call. It must also avoid saved building footprints, because `rebuild_spatial_systems()` registers them later. A scout in flight restores the same way and resumes from `"resting"`. The POV is not saved, as now. [world_generator.gd:648-730](../../../scripts/systems/world_generator.gd)
- *(Proposed)* Restore pairs every saved rider with their animal after units and wildlife spawn. This generalises `PlayerController.restore_mount_from_save()` for NPC riders. A rider below the riding level still remounts silently, as today.
- *(Proposed)* The conservation ledgers in `verify_travelling_groups.gd` and `verify_distant_colonies.gd` add `livestock_id`, so a mount is never duplicated or lost across a detail change, a reload or a battle.

## Asset needs

The asset lane owns these. Gameplay uses procedural placeholders until gallery GA approves each item.

| Need | Contract | Notes |
| --- | --- | --- |
| Triceratops | **Model & locomotion overhaul required** (do not promote the current example rig as-is). Rebuild rig, skin weights and gait on the GA-chosen design (Ochrefrill, Redshield or Ironfrill) so all four legs articulate naturally (hip/thigh, knee, shin, ankle/foot stride arcs with grounded foot contacts, shoulder/pelvis counter-motion, and head/frill/tail weight sway). `Body` seat bone. `Idle`, `Walk`, `Run`, `HeadCharge`, `Hit` and `Death` clips. `HitZone_Head`, `HitZone_Body` and `HitZone_Legs` markers. A `Seat` marker. | Owner review (1 December 2026): current examples have stiff legs and poor movement, and also lack `Run`, `Hit`, `Death` and hit-zone markers. GA must include close-up side, front and three-quarter motion captures/clips verifying believable walk, gallop and charge gaits before promotion. [Examples](../../../tools/assets/examples/DINOSAURS.md) |
| Azhdarchid pterosaur (Level 14) | Four-limbed walking rig with folded wings and a `Body` seat bone. `Idle`, `Walk`, `TakeOff`, `Flap`, `Glide`, `Bank`, `Land`, `Hit` and `Death` clips. Hit-zone, `Seat` and `FpEye` markers. | Juveniles use the 0.68 scale. GA includes first-person views at 1600×900 showing the neck, crest and wing roots in glide, bank and dive. |
| Teratorn scout bird (Level 13) | Biped bird rig with the same clip and marker set as the pterosaur. Its `TakeOff` is a running hop. | The plumage, broad wings and flight must read differently from the flightless Ochre Terrorbird apex. The same first-person GA views apply. |
| First-person strap pose | Forearms holding the saddle strap in the existing viewmodel. | A procedural pose comes first. |
| Rider clips | `RideIdle`, `RideGallop`, `RideThrust`, `RideSwing`, `RideThrow`, `RideHit`, `RideFall` and `RideFly` on the 17-bone rig. | `apply_riding_pose()` stays as the fallback. |
| Tack | A saddle for each ridden species: Deer, Boar, Mammoth, Triceratops, pterosaur and bird. Each has a `FactionTrim` slot and a `Seat` marker. | None exist today. |
| Sky Roost (Level 13) | Building contract with `Stage_Intact`, `Stage_Damaged`, `Stage_Critical`, `Stage_Rubble` and `Collider-convcolonly`, plus four `Perch_N` markers. | It is the 18th building family in the O9 lineage kits and regional palettes, so it needs a GB-style review. |
| Nests | Pterosaur nest props for the Crown Peaks and bird nest props for the canyon cliffs. | Scenery GLBs. Each placement needs a ground route and a walkable spot within 4.2 m. |
| Audio | Small and large hoof or gallop loops, a wingbeat loop, flight wind, a Triceratops bellow, a pterosaur call, a bird call and a horn impact cue. | Mounts reuse `animal_roar` and `blessing_cast` until then. |

## Implementation steps

The owner approved the steps on 30 November 2026. Steps 1 and 2 landed in `overhaul` at `18d9766`, O10 is merged (`overhaul-o10`), and Steps 3–12 proceed directly on `overhaul`. Each step ends with its focused verifier. [Step 3](HANDOFF_O11_O18.md#o11-step-3-checks), [Step 4](HANDOFF_O11_O18.md#o11-step-4-checks), [Step 5](HANDOFF_O11_O18.md#o11-step-5-checks), [Step 6](HANDOFF_O11_O18.md#o11-step-6-checks), [Step 7](HANDOFF_O11_O18.md#o11-step-7-checks), [Step 8](HANDOFF_O11_O18.md#o11-step-8-checks), [Step 9](HANDOFF_O11_O18.md#o11-step-9-checks), [Step 10](HANDOFF_O11_O18.md#o11-step-10-checks), [Step 11](HANDOFF_O11_O18.md#o11-step-11-checks) and [Step 12](HANDOFF_O11_O18.md#o11-step-12-checks) verification

1. **Rules and data.** `farming_rules.gd` gains `MOUNT_RULES` for all six species, with levels, mount classes, rider eligibility, bond caps, rations and turn rates. It also gains the drill length, flight parameters and the chieftain's ×1.5 endurance on the bird. The new species and the Roost are registered in the live tables with steps 3 and 8, so that nothing is advertised before it exists. Step 3 sets the approved blockout seats and normalized stamina field. The owner approved the Step 7 gallop and stamina values and the Step 8 eye offset as [C10–C13](#confirmed-points).
2. **Levels 13 and 14.** `perk_system.gd` sets `MAX_LEVEL := 14` and adds two `LEVEL_XP` steps. `campaign_save.gd` adds the Level 12 XP credit. `perks_drawer.gd` gains the next-mount line. The level-12 verifiers are updated.
3. **Species in the world.** `game_data.gd` gains the three `WILDLIFE_DATA` entries. `farming_rules.gd` adds Triceratops to `MOUNTS` and `TAME_CHANCES`, which shows it in the Perks drawer. The two flyers join those tables with step 8. `world_placement.gd` gains Triceratops herds and the two nest types. `world_generator.gd` spawns them. `world_mesh_builder.gd` adds procedural blockouts with seats and hit-zone fallbacks. `wildlife_entity.gd` gains species profiles, `livestock_id`, the new snapshot fields and flight state.
4. **Bonds, drill and upkeep.** `human_unit.gd` gains NPC rider mode, visible weapons while mounted and bond and drill fields. `unit_ai_routines.gd` gains riding drill, collecting the mount from the pen and returning it at dusk. `colony_drawer.gd` gains Assign Rider. `colony_upkeep.gd` charges mount rations. `building_entity.gd` exempts trained mounts from pen feeding.
5. **Riders squad.** `combat_command_system.gd` adds the Riders selection and wedge slots. `unit_combat_ai.gd` adds the Charge run-through and wheel. `player_controller.gd`, `hud_drawers.gd`, `hud_panels.gd` and `world_map_overlay.gd` add key `7` and the squad entry. A new preloaded helper, `scripts/entities/mounted_steering.gd`, applies turn rates.
6. **Large-mount navigation.** `overhaul_walkability.gd`, `overhaul_portal_graph.gd`, `overhaul_navigation.gd`, `valley_navigation.gd` and `standing_stone_gate.gd` add the large-agent layer and gate span. `overhaul_ground_motion.gd` applies the slope and wade limits per class. `map_route_planner.gd` uses large-mount ETAs.
7. **Mounted combat.** `player_controller.gd` lifts the saddle exclusions and adds gallop. `chieftain_combat.gd` adds momentum. `npc_melee_swing.gd`, `projectile_3d.gd` and `wildlife_hit_zones.gd` route hits to mount zones. `human_unit.gd` and `wildlife_entity.gd` handle mount death, trample and the horn charge. `skinned_tribesman_trial.gd` and `first_person_viewmodel.gd` add saddle arm poses.
8. **Flight and the Roost.** `perk_system.gd` adds `SKY_ROOST` to `BUILDING_LEVELS`. A new preloaded helper, `scripts/entities/flight_controller.gd`, holds the flight state machine for the chieftain and scouts. `building_entity.gd`, `wildlife_entity.gd`, `game_data.gd` and the Build and Colony drawers gain `SKY_ROOST` housing, taming, training and drill. `player_controller.gd` adds the flight step that runs on every simulation tick, the controls, the airborne heading, the first-person eye and roll, and landing. `first_person_viewmodel.gd` adds the airborne pose. `human_unit.gd` and `faction_controller.gd` handle leader death and succession in the air. `map_exploration.gd` adds per-unit sight. `hud_panels.gd` adds the stamina bar, hints, warnings and the hidden reticle. `minimap_widget.gd` and `world_map_overlay.gd` add airborne markers.
9. **Scouts.** `unit_ai_routines.gd` and `flight_controller.gd` add Roost drill and the Scout autopilot. `world_map_overlay.gd`, `hud_controller.gd` and `combat_command_system.gd` add the Scout order. `colony_simulation.gd` and `travelling_groups.gd` leave airborne player scouts out of `_detail_sources()`. `travelling_groups.gd` adds air routes. `colony_simulation.gd` adds the distant volley. `faction_controller.gd` and `colony_simulation.gd` send bonded rival scouts.
10. **Rivals and off-camera.** `faction_controller.gd` adds acquisition and cavalry assignment. `colony_simulation.gd`, `colony_member.gd` and `rival_colony_rules.gd` add simplified mounts, mounted power, upkeep and abstract battles. `travelling_groups.gd` adds mounted members and speed.
11. **Saves.** `campaign_save.gd` adds every field above, the pairing and cap checks and the conservation checks. `world_generator.gd` restores riders.
12. **Performance and docs.** `benchmark_campaign_frames.gd` gains the mounted `battle-30` case from Q6A and a flight travel case. `AGENTS.md`, `OVERHAUL_PLAN.md`, `CURRENT_FEATURES.md`, `HANDOFF.md` and `README.md` are updated in the same changes.

## Shared files

> **Post-merge update (30 November 2026):** O10 (`overhaul-o10`), O11 Steps 1–2 (`18d9766`), the Day 2 wipe-out fix (`373044e`), and UI/UX v2 (`7e79aab`, updating `hud_panels.gd`, `hud_controller.gd`, and `minimap_widget.gd`) are now merged into `overhaul`. Steps 3–12 build directly on top of these files on `overhaul`.

The historical pre-O10 coordination table from `e085871` is kept below for reference.

| File | O11 edits |
| --- | --- |
| `scripts/core/colony_simulation.gd` | Adds a `mount` sub-snapshot for mounted members on simplify and restore, the mounted term in `military_power()` and `resolve_abstract_battle()`, mount rations in simplified upkeep, rival acquisition and drill while simplified, mounted travelling members, the Roost in simplified building, bonded rival scouts in `_launch_scout()`, and the distant volley. It leaves airborne player scouts out of `_detail_sources()`. The O10 branch restructures capture and release here. |
| `scripts/systems/world_generator.gd` | Spawns Triceratops herds and both nest types from `WorldPlacement`. Replaces the single `restore_mount_from_save()` call with restoring every rider pair. Finds safe ground for airborne flyers before `_ensure_terrain(focus)`. Restores mounts embedded in records when units rematerialise. |
| `scripts/entities/human_unit.gd` | Adds NPC rider mode through `set_mounted()` for any unit, keeps weapons visible for NPC riders, and adds mounted steering through `mounted_steering.gd` in `_steer_toward()` with the agent class for routes. Lets mounted NPCs use the open-ground sweep where the capsule fits, because the `_mounted` exclusions are at lines 1965 and 2170. Adds the bond, drill and scout fields to `serialize()` and `restore_snapshot()`, mount-death throw and stagger, trample, the horn charge, an airborne skip in hostile scans, and placing a leader who dies in the air on the ground. |
| `scripts/entities/unit_ai_routines.gd` | Adds riding drill beside `run_train_at_barracks()`, collecting the bonded mount from the pen and returning it at dusk, Roost drill, the scout routine, and an airborne skip in `find_enemy_near_point()` and the related scanners. |
| `scripts/entities/wildlife_entity.gd` | Adds the three species profiles, `livestock_id`, `bonded_rider_id`, `missed_rations`, `mount_stamina` and flight fields in `serialize()` and `restore_snapshot()`. Extends `can_mount()` and `is_trained_mount()` to NPC riders and eligibility. Makes `sync_ridden_transform()` follow any rider. Adds mount hit zones while ridden, flight animation and state, the no-death-in-the-air rule, Roost taming and housing, `procedural_heights` for new species, no `ridden_contact()` damage in the air, and a pen-feeding exemption flag. |
| `scripts/core/overhaul_ground_motion.gd` | Adds slope and wade limits per mount class and takeoff and landing ground checks. The O10 branch changes this file and the main checkout has an uncommitted edit to it, so it needs coordination twice. |
| `scripts/core/travelling_groups.gd` | Adds mounted member snapshots, mounted speed in `_compute_speed()`, straight air routes for abstract scouts, `livestock_id` in the conservation ledger, and the airborne-scout rule in `_detail_sources()`. |
| `game_state.gd`, `spatial_index.gd`, `building_entity.gd`, `world_mesh_builder.gd`, `overhaul_walkability.gd`, `overhaul_navigation.gd`, `skinned_tribesman_trial.gd`, `minimap_widget.gd`, `world_map_overlay.gd`, `benchmark_campaign_frames.gd` | The steps above edit these. `git diff --name-only 84a8a28 codex/o10-candidate-b` at `e085871` shows the O10 branch changes them too, so O11 waits for that merge. |

At `e085871` the O10 branch has no changes yet to `world_generator.gd`, `wildlife_entity.gd` or `travelling_groups.gd`. They stay in the table as shared. The O10 branch also changes `overhaul_chunked_terrain.gd`, which O11 reads for landing but does not plan to edit.

These O11 files are unchanged on the O10 branch at `e085871`: `farming_rules.gd`, `perk_system.gd`, `game_data.gd`, `campaign_save.gd`, `colony_upkeep.gd`, `colony_member.gd`, `rival_colony_rules.gd`, `world_placement.gd`, `map_exploration.gd`, `map_route_planner.gd`, `overhaul_portal_graph.gd`, `valley_navigation.gd`, `standing_stone_gate.gd`, `player_controller.gd`, `chieftain_combat.gd`, `unit_combat_ai.gd`, `npc_melee_swing.gd`, `projectile_3d.gd`, `wildlife_hit_zones.gd`, `first_person_viewmodel.gd`, `faction_controller.gd`, `combat_command_system.gd`, `arena_rules.gd`, and the HUD and drawer scripts. O11 adds `mounted_steering.gd`, `flight_controller.gd` and the new verifiers. The lead confirms the list before each step starts.

## Verification

Every run uses Godot 4.3 Forward+ on Vulkan through the shared GPU lock (`%TEMP%\cfo10w30\run-case.ps1` with `-Project` and a fresh `-Id`), an isolated `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`, and the 16-tile Crown Ridges bake. Gameplay checks run at 1600×900. UI checks also run at 90% and 110% UI scale. Each result records the command, log path and exit code.

*Proposed new verifiers:*

| Verifier | Covers |
| --- | --- |
| `verify_mounted_units.gd` | Unlock order for the chieftain and warriors at Levels 7, 9, 11 and 12. Class, rank and drill gates. The Triceratops cap across live, travelling and simplified records. Midnight mount rations and the pen-feeding exemption. Riders on key `7` and in the order strip. Follow trail, wedge slots, and Charge run-through and wheel. Large-mount gate avoidance, slope and wade limits. Momentum damage by type. Mount zones from melee and projectiles. Mount-death throw, trample and horn charge. Warm and cold reloads of riders and mounted squads. A pre-O11 save with a mounted leader. |
| `verify_flight.gd` | Takeoff refusals for slope, water, nearby buildings and hostile camps. The 12–50 m band over a ridge. The three endurance values, with the chieftain outlasting a scout on the same bird. Drain, glide and regeneration. Forced landing at zero stamina and low HP, over water, and inside a hostile camp only when no other dry walkable cell exists (C9). A flyer reduced to zero HP lands first. 150 m sight. No attacks from the air. Arrow and javelin hits at 14 m and none at 40 m. Opening a drawer and the World Map in flight. Leader death and succession in the air, including a scout as the only successor. Airborne warm and cold reloads over land, water, lava and a building restore the flyer landed. A timed flight between two regions with no frame over 50 ms. Colony detail hysteresis while flying. |
| `verify_flight_pov.gd` | First person on both flyers: `Z`, button and scroll on the ground and in the air, heading turn rate, roll and zero roll under Reduced Motion, hidden reticle and weapons, the stamina bar and hints in both POVs at 90% and 110% UI scale, POV through succession and reload, and captures of the neck and wings in glide, bank and dive. |
| `verify_sky_scouts.gd` | Level 13 and Roost gates, nest taming, class and Rank II gates, Roost drill, the two-scout cap across records, the chieftain on a bird outside the cap, the Scout click and its refusals, the straight line, 20 s circle, rest and return, the low-HP return, no colony materialised by an airborne scout, the distant volley, rival scouts at a Level 13 fixture, abstract air routes, and a reload in each phase. |

*Updated verifiers:* `verify_farming_taming` (six-species tables), `verify_perks_leveling` (Levels 13–14, skill points, drawers), `verify_campaign_save` (every new field and its invalid cases), `verify_o4b_pacing` (`level_13` and `level_14`), `verify_o4b_pressure` (Level 14), `verify_overhaul_navigation` (a large-agent route between every colony pair), `verify_overhaul_grounding` (large-mount slope), `verify_first_person_pov` (saddle combat in first person, ground mounts otherwise unchanged), `verify_distant_colonies` (mounted parity within ±15%), `verify_travelling_groups` (mounted ledger), `verify_warband_rally` (Riders), `verify_arena_trials` (dismount at the ring), `verify_npc_melee` and `verify_projectile_impacts` (mount zones), `verify_map_fog` (airborne sight), `verify_campaign_ui` (key `7`, HUD at both UI scales) and `verify_audio_system` (new cues).

*Gates:*

- **Battle.** **Decided (Q6A).** 30 against 30, with 4 Triceratops and 6 Deer or Boar riders per side, at 1600×900 and default settings, 60 fps on the AMD host. The foot-only W30 battle runs beside it as the control.
- **World.** W30 travel at a gallop and in flight at 50 m in both POVs, with no hitch over 50 ms.
- **Pacing.** A full campaign-clock rerun reopens the O4b review. It measures the first ride around Day 10, which was missed through Day 10 before, the first cavalry, Level 12 around Day 40, Level 13 around Day 46 and Level 14 around Day 53.
- **Owner.** Gallery GA for each mount asset, a GB-style review for the Roost, and O11 exit approval.

## Open risks

1. **Frame budget.** Even after the O10 settlement pass, merged `overhaul` measures `29.0–31.1 ms` wall median in grown settlement and `17.5–18.0 ms` in foot-only 30-versus-30 battle against `16.7 ms` (owner-accepted W30 exception). The mounted gate case adds 20 animated bodies, wider capsules and trample, so `Q6A` still requires dedicated mounted optimisation work during O11. **Step 12 result:** the mounted case fell from 44.8 ms to about 33 ms and still misses 16.7 ms. The owner has not accepted this miss. [Measurements](../../PERFORMANCE.md#o11-step-12-mounted-battles-and-travel)
2. **Flight frames.** Travel passes W30 at 24 m/s on the O10 branch but not on `84a8a28`. The view from 50 m was unmeasured, and distant dressing and shadows could cost more than speed does. **Step 12 result:** flight at 50 m passes in both views. [Measurements](../../PERFORMANCE.md#o11-step-12-mounted-battles-and-travel)
3. **First-person obstruction.** The mount's neck, crest and wings stay in view and could cover the ground ahead. The GA first-person views must pass before the rigs are approved.
4. **Height.** With the 12–50 m band and today's ranges, a flyer well above 22 m cannot be hit. Interception depends on low flight, takeoff and landing. The scout lap at 14 m keeps 10A meaningful.
5. **Large-agent routes.** The 30° limit may cut some W7 second routes for Triceratops. The navigation verifier will list them for the owner.
6. **Shared files (resolved).** O10 (`ca1e266`), the Day 2 wipe-out fix (`373044e`), and UI/UX v2 (`7e79aab`) are now merged on `overhaul`; rebase/apply Steps 3–12 directly against `overhaul`.
7. **Pacing.** Levels 13 and 14 extend the campaign past the approved Day 40 target, flight discovers regions and landmarks faster, and the first-ride target is still unmeasured after the hiring change.
8. **Assets.** Two new flyer rigs, a promoted Triceratops, rider clips, six saddles and a Roost family are a large GA and GB load. Placeholders carry gameplay until then.
9. **Not verified.** This brief comes from reading the code and the recorded results. No Godot run was made.

## Confirmed points

The owner confirmed these on 30 November 2026, along with every number marked *(proposed)*. C9 was put to the owner with the brief.

- **C1. "Longer" (Q3).** It means longer than a scout on the same bird: 240 s for a scout, 360 s for the chieftain on the bird, and 480 s on the Level 14 pterosaur, which also climbs faster, glides further and has more than twice the HP.
- **C2. First person (Q3).** It applies to the pterosaur as well as the bird, and the player can switch POV in flight.
- **C3. Speed.** Both flyers cruise at 14 m/s under one set of rules.
- **C4. The chieftain's bird.** It does not count toward the two-scout cap, needs no drill, and must be a bird without a bonded scout.
- **C5. Scout lap height.** Scouts travel at 40 m and circle at 14 m, so defenders can shoot at them only while they are low. Distant defenders are resolved by a simple volley.
- **C6. No deaths in the air.** A flyer at zero HP lands and then dies, so a rider never falls from height.
- **C7. Triceratops cap (3B).** The cap of four counts warriors' bonds. The chieftain's own Triceratops is extra.
- **C8. Rival leaders stay on foot.** Rival cavalry and rival flying scouts are in. Rival leaders riding or flying are out.
- **C9. Forced landings (exception to 9A).** A forced landing avoids hostile camps where it can, and may come down inside one when no other dry walkable cell exists.

The owner answered these on 1 December 2026, before Step 7.

- **C10. Gallop speed.** A gallop is 1.40 times the riding speed. At a 6 m/s walk that is Deer 13.3, Boar 11.1, Triceratops 10.5 and Mammoth 9.7 m/s.
- **C11. Mount stamina.** A full pool lasts 20 s of gallop for Deer, 16 s for Boar, 14 s for Triceratops and 12 s for Mammoth. An empty pool refills in 30 s away from a gallop, and a new gallop needs 15%. NPC riders gallop on Charge orders with the same pool.
- **C12. Large-mount damage.** At full gallop a trample deals 10 with knockback 5, and the horn charge deals 40 with knockback 11, before armour.
- **C13. Flyer eye.** Both flyers place the first-person eye 0.10 m above the seated eye and 0.10 m back, checked again at GA.

The owner answered these on 1 December 2026, during Step 8.

- **C14. Sky Roost.** 48 Wood, 30 Stone, 12 Bone and 4 Heartwood. 520 HP, a 14 s build and a solid 3.4 m radius.
- **C15. Descent.** Holding `Shift` brings either flyer down at 6 m/s.
- **C16. Frill.** Head hits on a Triceratops do 0.75 times the damage, whatever the damage type.
- **C17. Mount healing.** Asked after Step 8, for Step 9. A tamed mount at its pen or Roost with no rider heals from 0 to full over one game day (1,200 s).

## Answered follow-up questions

The owner answered on 30 November 2026. The options are kept so each answer can be read in context. "Recommended" marks the agent's suggestion at the time. The [Owner decisions](#owner-decisions) table is authoritative.

### Q1. Which giant bird should scouts ride?

The chieftain's flyer is a giant azhdarchid pterosaur with membrane wings that walks on four limbs. Scouts ride a smaller giant bird. The world already has the Ochre Terrorbird, a flightless apex bird in the canyon.

- **A. A teratorn, similar to Argentavis (Recommended).** It is a giant soaring land bird with broad, fingered wings, dark plumage and a bare head, and it nests on the canyon cliffs. *Reason: it is the giant bird the interview described, and it suits inland scouting. Its dark feathered wings and flight separate it from both the pterosaur and the flightless ochre terrorbird.*
- B. A pelagornithid, similar to Pelagornis. It is a giant seabird with very long, narrow wings and a toothed beak, and it nests by the shore. Its silhouette is the most distinct from the terrorbird, but it belongs to the coast.
- C. A giant eagle, similar to the Haast's eagle but scaled up. It is a compact forest and mountain raptor with heavy talons, and it reads as a hunter rather than a lookout.

**Owner answer: A.** The owner added "But top level chieftan can ride a pterodactyl", recorded as a restatement of 1C and 2B.

### Q2. Where does the scout bird unlock, and where do flyers live?

Triceratops unlocks at Level 12 and the pterosaur at Level 14. Level 13 has no unlock yet. Animal Pens hold ground herds within a 4 m radius.

- **A. The bird unlocks at Level 13 with a new Sky Roost building, also at Level 13. The Roost houses and trains both flyers, and wild flyers are tamed at their nests (Recommended).** *Reason: Level 13 gets a reward. Flyers need perches and open takeoff ground that pens do not have. Scouting arrives one level before the chieftain's own flight.*
- B. Both flyers unlock at Level 14 with the Roost, and Level 13 grants only a Skill Point.
- C. The bird unlocks earlier, at Level 10, with the Roost, for mid-game scouting. The pterosaur stays at Level 14.
- D. No new building. Both flyers live in Animal Pens, with the bird at Level 13.

**Owner answer: A.**

### Q3. Who rides the scout bird?

Cavalry are Spearmen or Javelineers at Rank III with one day of drill. Nothing yet defines a scout.

- **A. An Archer or Javelineer at Rank II or above, bonded to a trained bird after one day of drill at the Roost. At most two scouts per tribe. The chieftain does not ride the bird (Recommended).** *Reason: light ranged classes read as lookouts. A cap of two bounds the fog reveal, the Food cost and the frame cost. The chieftain's flight stays the Level 14 reward.*
- B. As A, and the chieftain can also ride the bird from its unlock level, which gives an earlier, shorter flight.
- C. A new "Scout" role for any adult civilian, outside the warrior ranks and rations, with at most two per tribe.
- D. No riders. A trained bird flies alone from the Roost as a scouting animal.

**Owner answer: B, changed.** "but chieftan can fly for longer and 1st person". See [Endurance](#endurance) and [First-person flight](#first-person-flight).

### Q4. How do scouts fly and take orders?

Flight for the chieftain is free, about 50 m above the ground at about 14 m/s, limited by stamina, with no attacks and with arrows able to hit.

- **A. Scouts fly under the same flight rules on autopilot. The player sends a scout with a "Scout" click on the World Map. The scout flies a straight line over terrain and barriers, circles the point for about 20 s and flies home, landing to rest if its stamina runs out. Rivals send flying scouts through their existing scout dispatch. Off-camera scouts move along the same straight line (Recommended).** *Reason: one flight model serves both flyers. A map order reuses the waypoint and Rally input, and a straight air route is cheap for distant scouts.*
- B. As A, but scouts follow the ground road network in the air and never cross mountains or lakes.
- C. Scouts never fly live. A Roost "Send Scout" action reveals fog along a line after a timer, and nothing can intercept it.
- D. The player takes direct control of a scout for the flight, then returns to the chieftain.

**Owner answer: A.**

### Q5. How much XP should Levels 13 and 14 cost?

Level 12 needs 4,710 XP in total, and the last step costs 800. The pacing targets place Level 8 around Day 20 and Level 12 around Day 40, which implies about 140 XP per game day late in the campaign. These estimates come from the targets, not from measurement.

- **A. 880 XP to Level 13 and 960 to Level 14, for totals of 5,590 and 6,550. Targets: Level 13 around Day 46 and Level 14 around Day 53, or about 18 hours (Recommended).** *Reason: the curve's last two steps rose by 75 and 65 XP, and these rise by 80 each. Every earlier threshold and the Level 12 target stay unchanged.*
- B. 600 and 650 XP, for totals of 5,310 and 5,960. Level 14 arrives around Day 48.
- C. Rescale the whole curve so Level 14 lands around Day 40. Every earlier level and unlock moves earlier, which changes the approved O4b values.
- D. 1,100 and 1,300 XP, for totals of 5,810 and 7,110. Level 14 becomes an endgame prestige goal around Day 57.

**Owner answer: A.**

### Q6. Should the 30-versus-30 gate include cavalry?

The C6 gate needs a 60 fps battle of 30 against 30. The foot-only case measured 15.87 ms against the 16.7 ms limit. Each rider adds a second animated body. Triceratops is capped at four per tribe, but Deer and Boar cavalry have no cap beyond drill, rank and Food.

- **A. Add a mounted case to the gate. Each side fields 4 Triceratops and 6 Deer or Boar riders among its 30, and the battle must still hold 60 fps. O11 includes the optimisation work this needs (Recommended).** *Reason: the gate covers battles as players will fight them, and it sets a realistic upper mix.*
- B. Keep C6 on foot and add a separate mounted gate at a lower target, such as 50 fps, or a smaller 20-versus-20 battle.
- C. Cap Deer and Boar cavalry at eight per tribe as well, and run the mounted case with each tribe's full cap.

**Owner answer: A.**
