# O11 Mounted Units — Findings and Owner Interview (Draft)

**Status: answered by the owner on 29 November 2026.** Prepared on `codex/o11-mounted-units` from `84a8a28`. No code has changed. Everything under "Findings" describes the current code. The owner's answers are recorded below and under each question. The [O11 design brief](O11_DESIGN.md) turns them into a proposed design and lists six follow-up questions. [O11 scope](OVERHAUL_PLAN.md#o11--mounted-units) · [Riding review decision](../HANDOFF_PRE_O11.md#visual-review-decisions-26-november-2026)

## Owner answers (29 November 2026)

| Question | Answer |
| --- | --- |
| 1. Flying mount | **C.** Both: a giant azhdarchid pterosaur for the chieftain and a smaller giant bird for scouts. The owner accepted roughly doubling the asset work. |
| 2. Unlock levels | **B.** Raise the Tribal Level cap from 12 to 14, with Triceratops at Level 12 and the flyer at Level 14. This adds XP steps and reopens the O4b pacing review. |
| 3. Riders | **B.** The chieftain rides all five. Warriors ride Deer and Boar, and can also ride Triceratops as heavy shock cavalry, capped at four per tribe. Rivals field cavalry under the same rules. |
| 4–12 | **A**, the recommended option, for each question. |

## Findings

### 1. Riding today

- **Rules.** `FarmingRules` sets two feedings to train an adult (`MOUNT_TRAINING`), 8 Food to tame, and tame chances of Deer 0.82, Boar 0.62 and Mammoth 0.40. The mount table lists the minimum level, speed multiplier, seat and leg spread for each species: Mammoth L11 ×1.15, Boar L9 ×1.32, Deer L7 ×1.58. [farming_rules.gd:21-28](../../../scripts/core/farming_rules.gd)
- **Levels.** The maximum level is 12, and Levels 2–12 need `LEVEL_XP` (`MAX_LEVEL`, `LEVEL_XP`). The Animal Pen unlocks at L5. Warrior Lords at L9 opens Rank V. [perk_system.gd:4-5, 131-159](../../../scripts/core/perk_system.gd)
- **Species data.** Deer has 55 HP, Boar 85 HP, and Mammoth 520 HP. The Mammoth uses `is_boss`, which gives it the boss capsule with a 1.15 m radius and 2.4 m height. Smaller species default to a 0.55 m radius and 1.4 m height. [game_data.gd:1153-1235](../../../scripts/core/game_data.gd) · [wildlife_entity.gd:146-150](../../../scripts/entities/wildlife_entity.gd)
- **Livestock state.** `owner_faction`, `maturity_remaining`, `training_feeds` and `rider_unit_id` are stored on the animal. `can_mount()` checks training, maturity, a free seat and the tribal level. `set_rider()` disables the animal's own collider. When ridden, `_physics_process` returns early. [wildlife_entity.gd:36-42, 283-299, 366-374, 722](../../../scripts/entities/wildlife_entity.gd)
- **Mounting.** `E` mounts a trained animal, or reports the level it needs, or tries to tame it. `_mount_livestock()` moves the leader onto the animal and replaces the leader's foot capsule with the mount's capsule through `HumanUnit.set_mounted()`. Each frame the mount follows the leader in `sync_ridden_transform()`, and lava contact damages the mount through `ridden_contact()`. `E` dismounts when one of four nearby points has clear ground. [player_controller.gd:1735-1809](../../../scripts/entities/player_controller.gd) · [human_unit.gd:644-652](../../../scripts/entities/human_unit.gd) · [wildlife_entity.gd:396-411](../../../scripts/entities/wildlife_entity.gd) · [overhaul_ground_motion.gd:171-186](../../../scripts/core/overhaul_ground_motion.gd)
- **Speed.** Mounted speed is the leader's walk speed × `speed_mult`. The O10 run measured Deer 9.85, Boar 8.23 and Mammoth 7.17 m/s. Sprint and dash are disabled while mounted. The map route ETA uses the mount multiplier. [player_controller.gd:790-795, 1082](../../../scripts/entities/player_controller.gd) · [map_route_planner.gd:177-185](../../../scripts/core/map_route_planner.gd) · [verify_farming_taming.gd:5-6, 516-525](../../../scripts/tools/verify_farming_taming.gd)
- **Rider pose.** The rider pose is procedural. `apply_riding_pose(leg_spread)` bends the leg bones, and the seat follows the animal's `Body` bone, or a pivot offset for procedural meshes. No rider clips exist. [skinned_tribesman_trial.gd:86-100, 279](../../../scripts/entities/skinned_tribesman_trial.gd) · [wildlife_entity.gd:380-393](../../../scripts/entities/wildlife_entity.gd)
- **Forced dismounts.** These events dismount the chieftain: succession and leader reattachment, the mount's death, and the start of a Chieftain's Trial. [player_controller.gd:121-123](../../../scripts/entities/player_controller.gd) · [wildlife_entity.gd:590-591](../../../scripts/entities/wildlife_entity.gd) · [arena_rules.gd:354](../../../scripts/core/arena_rules.gd)

### 2. Combat while mounted

- **The mounted chieftain cannot fight.** `_can_use_melee()` excludes the rider, so swing, guard, parry and deflect are blocked. Cleave, javelin, blessing, dash and all `E` interactions except dismount are also blocked. The HUD shows "Dismount to throw". [player_controller.gd:740, 1082, 1100-1103, 1292, 1470, 1578, 1825](../../../scripts/entities/player_controller.gd) · [hud_panels.gd:789-793](../../../scripts/ui/hud_panels.gd)
- **Momentum.** The O5c swing force depends only on mouse flick speed and the stamina paid. Body or ground velocity is not part of it. [chieftain_combat.gd:110-136](../../../scripts/entities/chieftain_combat.gd)
- **Hits on the rider.** NPC melee targets units and aims at the rider's posed bones, and the rider's collider is the mount's capsule. Human zone armour, wounds and the O13 knockback chance apply to the rider as on foot. Knockback ignores the mount's mass. Hostile arrows and javelins test the rider's sphere first. If they miss it, they can hit the ridden animal, which stays in the wildlife index with `projectile_contact()`. Own and allied factions never damage the mount. Hostile wildlife and melee do not target a ridden mount. [npc_melee_swing.gd:64-105](../../../scripts/entities/npc_melee_swing.gd) · [human_unit.gd:1357-1454, 1537-1554](../../../scripts/entities/human_unit.gd) · [projectile_3d.gd:126-177](../../../scripts/entities/projectile_3d.gd) · [wildlife_entity.gd:302-304, 510-560](../../../scripts/entities/wildlife_entity.gd) · [diplomacy_conquest_rules.gd:113-115](../../../scripts/core/diplomacy_conquest_rules.gd)
- **Leader deaths.** A leader is never downed. Their death triggers succession, which dismounts the rider. Wildlife zones resolve as head ×1.25, legs ×0.80, and body by the species' resistance to each damage type, followed by armour. [human_unit.gd:1460-1470](../../../scripts/entities/human_unit.gd) · [wildlife_entity.gd:512-522](../../../scripts/entities/wildlife_entity.gd)

### 3. Squads and ground movement

- **Squads.** Squads are selected by `WarriorClass` (five classes). The orders are Follow, Hold, Charge, Retreat and Guard Base. There are no formations. Hold scatters warriors ±3 m around the leader, Rally uses 1.8 m grid slots, and Follow keeps a 4.5 m ring. [combat_command_system.gd:89-139, 217-234](../../../scripts/systems/combat_command_system.gd) · [unit_combat_ai.gd:231-249](../../../scripts/entities/unit_combat_ai.gd)
- **Steering.** `_steer_toward()` sets the velocity straight toward the next waypoint. There is no turn rate or acceleration. Melee approaches use 1.2 m lanes and 0.75 m ally clearance. A Follow warrior on foot (about 5.8 m/s) cannot keep up with a mounted chieftain. [human_unit.gd:2498-2526](../../../scripts/entities/human_unit.gd) · [melee_approach.gd:4-9](../../../scripts/entities/melee_approach.gd)
- **Terrain.** Walkability uses 4 m cells with a 40° slope limit and 0.8 m wade depth, and it ignores agent radius. Lava deals 8 HP every 0.4 s. [overhaul_walkability.gd:7-17](../../../scripts/core/overhaul_walkability.gd) · [overhaul_ground_motion.gd:6-11, 113-169](../../../scripts/core/overhaul_ground_motion.gd)
- **Standing-stone gate.** The gap between the gate piers is about 1.46 m, and the clearance check is fixed at 0.40 m for all units. A Mammoth capsule is 2.3 m wide and cannot physically pass. [standing_stone_gate.gd:4-11](../../../scripts/core/standing_stone_gate.gd)
- **NPC guards.** `HumanUnit` already skips its open-ground NPC sweep and staggered ticks for `_mounted` units. Mounted NPCs would therefore use the full `move_and_slide()` path. [human_unit.gd:1965, 2170](../../../scripts/entities/human_unit.gd)

### 4. Economy and off-camera

- **Pen feeding.** Every 120 s, each animal inside the pen radius costs 2 Food, or about 20 Food per animal per game day. Ridden animals and animals away from the pen are not fed. Trained status never decays. [farming_rules.gd:16-19](../../../scripts/core/farming_rules.gd) · [building_entity.gd:678-682, 965-986](../../../scripts/entities/building_entity.gd)
- **Rations.** Midnight rations are 1 Food per civilian and 2 per warrior, reduced by Call of the Hearth. There is no livestock term. Members who are travelling or in a distant colony are included. [colony_upkeep.gd:4-21, 24-53](../../../scripts/core/colony_upkeep.gd)
- **Rivals.** Rivals build pens but never tame animals. [faction_controller.gd:8](../../../scripts/systems/faction_controller.gd)
- **Distant colonies.** Simplified colony members (`ColonyMember`) have no mount fields. Military power is `max_hp*0.4 + attack*3` for each warrior, and abstract battles use the same formula. Travelling group speed is the slowest member's `travel_move_speed`. Wildlife has no per-instance ID, so a mount that goes off-camera must be stored inside its rider's record. [colony_member.gd:11-50](../../../scripts/core/colony_member.gd) · [colony_simulation.gd:102-109, 1039-1080](../../../scripts/core/colony_simulation.gd) · [travelling_groups.gd:10-11, 92, 110, 792-800](../../../scripts/core/travelling_groups.gd)

### 5. Saves (v5)

- **Livestock fields.** A wildlife snapshot stores `owner_faction`, `maturity_remaining`, `training_feeds`, `rider_unit_id` and `pen_position` for owned animals. `_unpack_livestock()` checks their types and ranges. [wildlife_entity.gd:226-243, 263-280](../../../scripts/entities/wildlife_entity.gd) · [campaign_save.gd:348-375](../../../scripts/core/campaign_save.gd)
- **Rider check.** The validator allows one rider in the whole save. It must be `player_leader_id`, with HP above zero, riding a trained, mature mount owned by faction 0. Otherwise the save is rejected. Restore calls `PlayerController.restore_mount_from_save()` from the world generator, which remounts silently even below the riding level. [campaign_save.gd:181-200, 227-236](../../../scripts/core/campaign_save.gd) · [player_controller.gd:1812-1822](../../../scripts/entities/player_controller.gd) · [world_generator.gd:730](../../../scripts/systems/world_generator.gd)
- **Fields O11 would need.** All fields are optional with missing-field defaults:
  - Wildlife: generalise `rider_unit_id` to any live owned warrior, with one rider per animal and one animal per rider. Add `mount_role` (default `""`), `bonded_rider_id` (default `0`), and for flyers `flight_state` (default `"grounded"`) and `flight_stamina`.
  - Units: `riding_drill` / mounted-rank progress (default `0`).
  - Off-camera: a `mount` sub-snapshot inside `ColonyMember` snapshots and travelling-group members (default absent).

  Validation stays pure: it builds sets of IDs and does not touch live nodes.

### 6. Asset needs

| Need | Current state | Prototype meanwhile |
| --- | --- | --- |
| Triceratops | The asset lane has three example GLBs (Ochrefrill, Redshield, Ironfrill) with a `Body` bone, `Idle`, `Walk` and `HeadCharge`. They lack `HitZone_*` markers, `Hit` and `Death` clips, and promotion to `assets/models/wildlife/`. | A procedural blockout entry like the apex table in [world_mesh_builder.gd:15-24](../../../scripts/core/world_mesh_builder.gd), with a seat offset |
| Flying mount | None | A procedural body with wing boxes, and a pivot seat |
| Flyer clips | — | Procedural pivot bob and bank |
| Rider poses | Procedural leg bend only | Keep `apply_riding_pose()`, plus arm overrides for a lance thrust or throw |
| Saddles and tack | None | Procedural hide box with a `FactionTrim` tint |
| Audio | Mounts reuse `animal_roar` and `blessing_cast` | Reuse existing cues |

The flying mount needs ground `Idle` and `Walk`, `TakeOff`, `Flap`, `Glide`, `Land`, `Hit` and `Death` clips, plus `HitZone_*` markers and a seat bone. Rider poses need `RideIdle`, `RideGallop`, `RideThrust`, `RideThrow`, `RideHit` and `RideFall` on the 17-bone rig. Tack needs a saddle per species, with a `Seat` marker as an optional contract node. New audio needs gallop or hoof loops, wingbeat and wind, a Triceratops bellow, and a flyer call. The asset lane delivers all of these through batch GA.

## Owner interview

Each question stands on its own. The recommended option is marked, and the owner's answer follows each question.

### Roster and progression

**1. Which flying mount should the tribe tame?**
- **A. A giant azhdarchid pterosaur, similar to Quetzalcoatlus (Recommended).** It is tall, walks on four limbs with folded wings, and launches from the ground. The working name is yours to choose. *Reason: the world already mixes megafauna with the Sandjaw tyrannosaur and Embercrest raptors. The asset lane's dinosaur generator already produces four-legged rigs with a `Body` seat bone, so the pterosaur reuses the landed-riding path.*
- B. A giant teratorn-type bird, similar to Argentavis. It is a soaring raptor that needs a ridge or a running start to take off.
- C. Both: a pterosaur for the chieftain and a smaller bird for scouts. This roughly doubles the asset work.

Note: a giant bird would sit close to the existing flightless Ochre Terrorbird apex in silhouette and colour family.

**Owner answer: C.** Both flyers. The pterosaur carries the chieftain and the smaller bird carries scouts. The bird's species is [Q1 in the brief](O11_DESIGN.md#q1-which-giant-bird-should-scouts-ride).

**2. Where do the Triceratops and the flyer unlock?** Today Deer unlocks at L7, Boar at L9 and Mammoth at L11, and the maximum Tribal Level is 12.
- **A. Triceratops at L12. The flyer at L12 plus a one-time milestone: build a new Sky Roost and tame a wild flyer from a Crown Peaks nest (Recommended).** *Reason: this keeps the approved 12-level XP curve, the Level 12 ≈ Day 40 pacing gate, and the existing ride levels and verifier. The milestone uses the existing once-only progression ledger.*
- B. Raise the cap to 14: Triceratops at L12 and the flyer at L14. This adds XP steps and reopens the O4b pacing review.
- C. Re-space within 12: Deer 6, Boar 8, Mammoth 10, Triceratops 11, flyer 12. This would help the first ride, which O4b trials missed through Day 10, but it changes approved values.

**Owner answer: B.** The cap rises to 14, with Triceratops at Level 12 and the pterosaur at Level 14. The XP steps are [Q5 in the brief](O11_DESIGN.md#q5-how-much-xp-should-levels-13-and-14-cost).

**3. Which mounts can carry the chieftain, and which can carry warriors?**
- **A. The chieftain rides all five. Warriors ride Deer and Boar only. Rivals field cavalry under the same rules (Recommended).** *Reason: small mounts have a 0.55 m capsule radius and fit gates, fords and the tight 30-versus-30 frame budget. The Mammoth's 2.3 m capsule cannot pass a standing-stone gate. The game's rule so far is that rivals follow the player's rules.*
- B. As A, but warriors can also ride Triceratops as heavy shock cavalry, capped at four per tribe.
- C. As A, but cavalry is player-only. Rivals never ride.
- D. All mounts for both the chieftain and warriors.

**Owner answer: B.** Warriors can also ride Triceratops, with at most four per tribe. Rivals field cavalry under the same rules.

**4. What does a warrior need before riding?**
- **A. A Spearman or Javelineer at Rank III or above, assigned a trained mount at the pen, completes one day of Barracks riding drill with that animal. Warriors use the same species levels as the chieftain (Recommended).** *Reason: their spear-shaft weapons read as a lance or a thrown spear from the saddle. Rank III plus a drill places the first cavalry after the Barracks (L5) and Deer riding (L7), near the "first mount around Day 10" target.*
- B. Any warrior class at Rank II or above, with no drill.
- C. A new Rider warrior class with its own Ranks I–V and its own squad hotkey.

**Owner answer: A.**

**5. How should mounts be fed?** Today an animal in the pen eats 2 Food every 2 minutes, about 20 Food per game day. An animal being ridden or away from the pen eats nothing, and the daily ration has no livestock cost.
- **A. Each trained mount joins the midnight ration at a fixed cost per day, wherever it is: Deer 2, Boar 3, Mammoth 5, Triceratops 5, flyer 4. Pen feeding continues only for training and breeding (Recommended).** *Reason: the ration code already counts travelling and distant members. At the current pen rate, ten cavalry mounts would cost about 200 Food per day.*
- B. Keep the current pen feeding. Mounts in the field are free.
- C. A midnight ration as in A, but halved for animals resting in the pen during the day.

**Owner answer: A.** With two flyers, the pterosaur keeps the flyer cost of 4. The brief proposes 3 for the scout bird.

### Squads and movement

**6. How should cavalry take orders and hold formation?**
- **A. Mounted warriors form their own "Riders" squad selection with the existing five orders. Charge becomes a committed run through the target, followed by a wheel round to charge again. Follow trails about 8 m behind the chieftain. Hold and Rally use a wedge with about 3.5 m spacing (Recommended).** *Reason: squads are chosen by warrior class today. Steering turns instantly, and Rally slots are only 1.8 m apart. A separate selection keeps the foot orders unchanged.*
- B. The same orders and slots as foot squads, with wider spacing.
- C. Add new formation orders (Wedge, Line, Skirmish) to the order strip.

**Owner answer: A.**

**7. Where can mounts go on the ground?** Today every unit shares a 40° slope limit and a 0.8 m wading limit, and navigation ignores body size.
- **A. Small mounts (Deer and Boar) go wherever foot units go, including standing-stone gates and fords up to 0.8 m. Large mounts (Mammoth and Triceratops) wade up to 1.2 m, climb at most 30°, route around standing-stone gates and keep clear of hut rows. The Arena stays on foot (Recommended).** *Reason: the gate's 1.46 m gap cannot fit a large capsule. Approved O9 building footprints must stay unchanged, so the gate cannot be widened.*
- B. All mounts follow the foot rules, and large mounts simply get stuck at gates.
- C. Large mounts cannot enter your own settlement at all, so riders dismount at the camp edge.

**Owner answer: A.** Triceratops follows the large-mount rules.

### Flight

**8. How much flight do you want?**
- **A. Free flight with a low ceiling of about 50 m above the ground, at about 14 m/s, limited by flight stamina (Recommended).** *Reason: terrain collision streams only two chunks around the chieftain, and colonies switch detail at 400 and 460 m. A low, moderate-speed flight stays within what the engine can stream at 60 fps.*
- B. Free flight with a high ceiling of about 150 m and faster travel.
- C. Glide and hop only: launch, climb briefly, then glide down.
- D. Roost-to-roost travel only: the flyer carries the chieftain along a visible flight between known roosts.

Note: at 14 m/s a flyer crosses near rivals in about 2 minutes, compared with about 5 on foot.

**Owner answer: A.**

**9. What are the takeoff and landing rules, and what happens when the flyer is hurt?**
- **A. Take off from open, dry ground with a slope under 12° and no building within 6 m. Land on dry walkable ground with a short landing, but not within a hostile camp's radius. At zero stamina or low HP the flyer glides down to a forced landing (Recommended).** *Reason: this reuses the 12° build-slope check and the existing dismount clear-ground test.*
- B. Take off only from cliffs and high ground, and land anywhere dry.
- C. Take off and land anywhere, and a hurt flyer stays airborne.

**Owner answer: A.**

**10. Does the flyer fight, and how does it affect fog?**
- **A. Scouting only: while airborne, sight rises from 60 m to about 150 m. The flyer cannot attack, but hostile arrows and javelins can hit it (Recommended).** *Reason: O5 contact combat and the 30-versus-30 gate are ground-based. Scouting adds value without a new air-combat model.*
- B. As A, and the chieftain can also throw javelins from the air.
- C. The flyer dives and strikes with its talons or beak.

**Owner answer: A.**

### Mounted combat

**11. How should mounted charges work, and who takes the hits?** Today the mounted chieftain cannot attack at all. Melee always hits the rider, and stray arrows can hit the mount.
- **A. Riders use the O5 swing and throw from the saddle. Ground speed adds up to about +60% damage and knockback at full gallop, with stab weapons gaining most. Hits still resolve on human zones and armour. The mount gets its own head, body and leg hit zones, and enemies can target it. A dying mount throws its rider, who is staggered on the ground. Large mounts trample small foes at speed. The Triceratops has a dedicated horn charge (Recommended).** *Reason: this builds on the O5 zones, armour and O13 knockback, and on the existing mount-death dismount path.*
- B. Riders fight exactly as on foot, with no momentum bonus. Only the rider can be hit.
- C. Only the mount attacks, and the rider steers.

**Owner answer: A.**

### Saves

**12. What should a save and reload restore?**
- **A. Ground riders, mounted squads and their bonded animals come back exactly, after both a warm and a cold load. Mounted warriors who are off-camera or travelling keep their animal inside their record. An airborne flyer is restored landed on safe ground below its saved position. Earlier saves load unchanged (Recommended).** *Reason: terrain colliders stream in after load, so restoring in mid-air risks a fall or a stuck body. The new fields stay optional in v5, with defaults.*
- B. As A, but an airborne flyer is restored in the air at its saved height.
- C. As A, but saving is blocked while airborne.

**Owner answer: A.**

## Open risks

1. **Combat from the saddle touches many gates.** The rider exclusions in `PlayerController` cover melee, guard, parry, deflect, javelin, blessing and dash. Mounted first-person viewmodel poses also need work.
2. **Hits do not route consistently.** Melee hits the rider through the mount's capsule, while projectiles can hit the mount. Mounts need hit zones and their own targeting. Only the player has a mount-death dismount path.
3. **Navigation ignores agent radius.** Large capsules will snag on buildings and gate piers.
4. **The 30-versus-30 budget is tight.** C6 measured 15.87 ms against a 16.7 ms limit. Each rider adds a second skinned rig and a larger capsule on the full `move_and_slide()` path.
5. **Flight against streaming.** Two-chunk collider streaming, the 400/460 m colony hysteresis and fog updates all come under pressure. The lead is qualifying W30 in `colony_simulation.gd` and `world_generator.gd`. O11 will need both files, for mounted members and mount restore, so the edits must be coordinated.
6. **Food pressure.** Pen feeding at about 20 Food per animal per day becomes unaffordable with cavalry unless Q5 changes it.
7. **Save model.** Wildlife has no per-instance ID, the rider link runs only from animal to unit, and the validator assumes the single rider is the leader. Generalising this must keep validation free of live changes and keep older v5 saves loading.
8. **Pacing.** The first-ride target was missed through Day 10, and no full campaign-clock rerun exists after the hiring change. Cavalry and the flyer shift travel times: the flyer undercuts the P9 and W7 targets of 5–10 minute travel.
9. **Asset dependency.** The Triceratops examples are not contract-complete, and the flyer, rider clips and tack do not exist. Procedural placeholders cover gameplay until gallery GA approves the assets.
10. **Not verified.** No Godot run was made in this phase. The findings come from reading the code.
