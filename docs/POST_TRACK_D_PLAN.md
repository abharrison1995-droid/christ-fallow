# Post-Track D Roadmap — Mount Polish, Raid Variety, Unarmed Progression & 6-Slot Gear

> **Status: Approved Specification (Ready for Phase 1)** — Follow-on roadmap on local `overhaul` after Track D (`bff4682`, `TrackD-rc1`). Implements owner gameplay notes across four self-contained, review-gated phases.

**Companion specs:** [Agent Guide](../AGENTS.md) · [Handoff](HANDOFF.md) · [Opening Overhaul (O17)](OPENING_OVERHAUL.md) · [Combat Overhaul (O18)](COMBAT_OVERHAUL.md) · [Living Tribe (O14)](LIVING_TRIBE.md) · [Living Valley (O15–O16)](LIVING_VALLEY.md) · [Asset Pipeline](../tools/assets/README.md)

---

## 1. Locked Owner Decisions & Global Guardrails

| Area | Locked Owner Decision |
| :--- | :--- |
| **Mount Gallop Stamina** | Pressing/holding `Shift` (rebindable in `Preferences`) activates gallop and drains `mount_stamina`. Normal mounted walking/trotting uses **0 stamina** and **continuously regenerates `mount_stamina`** while moving, standing still, or viewing UI drawers/map. |
| **Established Tribe Parley Fee** | On arrival, an established rival raid triggers an in-world speech cutscene offering four choices: pay **one specific resource** (chosen/scaled for the raid), **hand over a tribesman**, **hand over a mount**, or **refuse & fight**. |
| **Nomadic Tribe Raids** | Weaker, primitive warbands that **attack on sight** with no speech cutscene. Defeating/breaking the raid opens an immediate post-battle **Recruit Survivors** modal (reusing Track C's portrait/trait picker in `CampaignOverlays`); declined survivors scatter peacefully. |
| **Animal Raids** | Randomly occurring packs of hostile regional predators/beasts spawn nearby and attack the village (units, livestock, and fallback buildings). Defeating them yields meat (`food`), leather (`hide`), and `bone` loot (plus alpha bonus). |
| **Unarmed Start & Pebble Throw** | The Chieftain and newly recruited tribesmen begin **unarmed** (fists). Before crafting a spear/javelin, `F` throws a **weak rock/pebble** (short range, low blunt damage, light flinch). Crafting/equipping spears or javelins restores full Javelin Throw. |
| **Basic Weapon Crafting Station** | Add a Level 1 **Weapon Crafting Station** (`WEAPON_BENCH`) to craft entry-level **Wooden Clubs** and **Basic Spears**, usable directly in-world via `[E]` as well as `[C] Colony -> Crafting`. |
| **6 Equipment Slots & Tribesman Upgrades** | Expand to 6 explicit slots: **Weapon**, **Off-hand**, **Helmet**, **Chest Armor**, **Legs**, and **Foot Wraps**. The Chieftain crafts/equips items into all 6 slots; **levelled-up tribesmen do not require per-villager item crafting**—paying a direct resource cost upgrades their gear immediately. |

### Global Engineering Guardrails (All Phases)
- **Branch & Commit Hygiene:** Work on local `overhaul` (`git merge-base --is-ancestor overhaul-o0 overhaul` exits `0`). Keep commits local, preserve existing CRLF/LF per file, run `git diff --check` and `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\check_binary_budget.ps1 -Staged` before every commit.
- **Asset Budget:** `assets/` starts at `151.25 MB / 200 MB` (`~48.75 MB` headroom). New audio must be `.ogg` (25 MB per-file max). Commit tracked `.import` sidecars alongside new assets.
- **Acyclic GDScript Architecture:** Use `const Helper = preload("res://...")` with stateless static functions and no `class_name`. Use explicit types when reading untyped `Dictionary`/`Array`/`node.get(...)` values. Call `container.remove_child(c)` before `c.queue_free()`.
- **Additive Save v5:** Keep `CampaignSave.VERSION := 5`. Every new save key must be optional with strict validation when present and safe missing-field defaults so pre-existing v5 saves continue loading cleanly.
- **Verification Discipline:** Run one Forward+ Vulkan process at a time via `%TEMP%\cfo10w30\run-case.ps1` with `-QuitFrames 60000`. Require exit `0`, explicit suite pass marker, and zero `FAIL `, `SCRIPT ERROR`, or `Parse Error` lines.

---

## 2. Phase 1 — Mount & Flight Polish

**Goal:** Fix mount gallop stamina drain/regeneration UX and bugs, eliminate weapon clipping into mounts' heads, add distinct seated-idle vs. travel mount audio, and add flight wind particle effects + audio. **Zero Save v5 schema changes.**

### 2.1 Gallop Stamina Drain, Always-On Regen & Responsive HUD
- **Root causes to fix:**
  1. In `scripts/entities/player_controller.gd` (`_physics_process` ~L646–647), when `sim_running` is true and UI/drawers/map block world input while mounted, `_move_leader()` is skipped and `MountedCombat.rest()` is never called—while `scripts/entities/wildlife_entity.gd` (~L774–777) returns early whenever `rider_unit_id > 0`. Stamina freezes completely while drawers/map are open.
  2. In `scripts/entities/player_controller.gd` (`_move_leader` ~L823), `wants_gallop` checks `move_dir != Vector3.ZERO` rather than actual movement, draining stamina while pushed against walls/slopes/water, and hardcodes `KEY_SHIFT` instead of a `Preferences` keybind.
  3. In `scripts/ui/hud_controller.gd` (~L184, L631–635), `_update_squad_bar()` only refreshes every `0.35 s` and `mount_changed` does not trigger a squad-bar refresh. `scripts/ui/hud_panels.gd` (~L1233) omits `[Shift] Gallop` from the mounted action hint and shows no visual distinction between galloping, recovering, and the `< 15%` `GALLOP_RESTART` lockout.
- **Implementation:**
  - Ensure `MountedCombat.rest(_mounted_animal, delta)` runs (and `ride.galloping = false`) whenever `sim_running and is_mounted() and not is_airborne()` and not actively galloping—including during normal riding movement, stationary sitting, auto-travel, and UI-blocked states.
  - Gate gallop drain on actual ground displacement/non-blocked motion so immobile pushing does not burn stamina.
  - Add a rebindable `sprint_gallop` keybind (default `KEY_SHIFT`) in `scripts/ui/preferences.gd` and Settings → Controls, keeping `Input.is_key_pressed(KEY_SHIFT)` fallback compatible with tests.
  - Refresh the mount stamina bar smoothly every frame (or >= 20 Hz) in `HUDController._process()` while mounted, connect `mount_changed` to squad bar sync, display `[Shift] Gallop  ·  [E] Dismount` (using active keybind labels), and tint/label the bar for active gallop (`Galloping`), normal regen (`Gallop`), and `< 15%` exhaustion cooldown (`Tired`).
- **Contract guardrails:** Preserve `verify_mounted_units.gd` (`W` alone keeps `mount_stamina == 1.0`, `W + Shift` drains `< 0.95` and achieves speed `> ridden * 1.25`) and `verify_rival_mounts.gd` (`GALLOP_REFILL_SECONDS = 30.0`).

### 2.2 Mounted Weapon Head-Clearance Pose
- **Root causes to fix:**
  - `scripts/entities/skinned_tribesman_trial.gd` (`apply_riding_pose` ~L95–119) only poses `UpperLeg` and `LowerLeg`, leaving arms in on-foot `IDLE`/`GuardIdle` while `scripts/entities/crag_born_trial.gd` (`WEAPON_MOUNT_TRANSFORMS` ~L45–75) pitches weapons forward (`rot.x` `-0.37..-1.45` / `dir.z = -0.54`) directly into the mount's head/neck/frill.
  - Procedural fallback `scripts/entities/tribesman_animator.gd` (~L174–182) pitches both shoulders forward (`-28°`) when mounted.
  - 3rd-person airborne riders keep hand weapons visible, unlike `scripts/entities/first_person_viewmodel.gd` (~L382–389).
- **Implementation:**
  - Extend `apply_riding_pose(leg_spread, resting_arms := true)` in `skinned_tribesman_trial.gd` (called from `scripts/entities/human_unit_visuals.gd` ~L781–782) so whenever a rider is mounted and **not** actively attacking, aiming ranged, or guarding, `UpperArm.R`, `LowerArm.R`, and `Hand.R` hold a seated cavalry carry pose—canting spears, clubs, javelins, and bows upright and slightly outward to the rider's right side, clear of Deer, Boar, Mammoth, and Triceratops heads/frills.
  - Apply matching mounted arm clearance in `TribesmanAnimator` for procedural fallback rigs.
  - Hide/stow 3rd-person `Weapon` and `Offhand` mounts while `unit.airborne` is true (restoring on touchdown).
  - Do **not** alter `measure_melee_weapon()`, `weapon_segment()`, or `pose_chieftain_weapon()` during active swings/guarding.

### 2.3 Distinct Mount Idle & Travel Audio
- **Files:** `scripts/core/sound_manager.gd`, `scripts/entities/player_controller.gd`, `scripts/entities/flight_controller.gd`, new `.ogg` assets in `assets/audio/sfx/`.
- **Cues to add (all `.ogg`, total `< 1.5 MB`):**
  - **Travel:** `mount_hoof_light` (Deer/Boar walk/trot), `mount_gallop_light` (Deer/Boar gallop), `mount_stomp_heavy` (Mammoth/Triceratops walk/trot), `mount_gallop_heavy` (Mammoth/Triceratops gallop), `mount_wing_flap` (Teratorn/Azhdarchid wingbeat synced to `flight._beat` / `effort`), `mount_takeoff`, `mount_land`.
  - **Seated Idle (stationary while mounted):** `mount_idle_small` (Deer/Boar snort/breath/hoof shift), `mount_idle_large` (Mammoth/Triceratops low rumble/snort), `mount_idle_flyer` (Teratorn/Azhdarchid feather rustle/soft cry), triggered on a randomized `4.5–9.0 s` timer when seated and stationary (`horiz_spd < 0.35`).
- **Integration:**
  - Replace the mounted silence gap in `PlayerController._move_leader()` (~L872–879) with gait-cadence mount step audio scaled to speed and gallop state, plus the seated-idle timer when stationary.
  - Trigger `mount_takeoff`, `mount_land`, and wingbeat cues from `FlightController`.
- **Pool guardrail:** Keep `_ui_pool.size() == 6` and `_sfx_3d_pool.size() == 16`; construct any continuous players during `_build_pools()` at startup so `verify_audio_system.gd` child-count stability assertions remain green.

### 2.4 Flight Wind Particles & Continuous Wind Sound
- **Files:** `scripts/systems/world_generator.gd`, `scripts/core/sound_manager.gd`, `scripts/entities/player_controller.gd`, `assets/audio/flight_wind.ogg`.
- **Particles:**
  - Add a camera-following `GPUParticles3D` (`FlightWindParticles`, modeled on `RainParticles` in `world_generator.gd` ~L157–198 and the `"wind"` streak preset in `scripts/systems/regional_atmosphere.gd` ~L14).
  - Emit soft translucent wind streaks streaming past the camera opposite to flight velocity whenever `player_controller.is_airborne()`. Scale emission density and streak velocity with `flight.speed`, altitude, and dive rate; halve density/speed when `Preferences.get_value("reduced_motion") == true`.
- **Audio:**
  - Add `_flight_wind_player: AudioStreamPlayer` in `SoundManager` (mirroring `_rain_player`, loading `res://assets/audio/flight_wind.ogg` with synthesized wind fallback, respecting SFX/ambience mute and stopped in `shutdown()`).
  - Modulate volume and pitch smoothly with airspeed (`8–14 m/s`), altitude (`12–50 m`), and climb/dive; fade out cleanly on landing, dismount, or pause.
- **FOV guardrail:** Do **not** change base `camera.fov` (`72.0` FP / `58.0` 3P are asserted strictly by `verify_first_person_pov.gd` and `verify_flight_pov.gd`).

### Phase 1 Acceptance & Verification
Run sequentially via `%TEMP%\cfo10w30\run-case.ps1 -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000`:
- `res://scripts/tools/verify_mounted_units.gd` (add checks: gallop regen while moving at walk/trot speed, regen while drawer open, no drain when blocked, mounted weapon-tip clearance behind/outside mount head)
- `res://scripts/tools/verify_flight.gd`
- `res://scripts/tools/verify_flight_pov.gd`
- `res://scripts/tools/verify_first_person_pov.gd`
- `res://scripts/tools/verify_audio_system.gd` (add checks: mount idle/travel cues + flight wind loop registration and pool invariants)

---

## 3. Phase 2 — Three Raid Types (Animal, Nomadic & Established Parley)

**Goal:** Differentiate threats into three distinct raid loops—wild beast attacks for hunting loot, fast weaker nomadic raids with post-battle survivor recruitment, and established rival tribe raids with an arrival speech cutscene and one-time tribute demands.

### 3.1 Phase 2A — Animal Raids
- **New/edited files:** `scripts/core/animal_raid_director.gd`, `scripts/entities/wildlife_entity.gd`, `scripts/core/weather_system.gd`, `scripts/core/game_state.gd`, `scripts/core/campaign_save.gd`, `scripts/ui/hud_controller.gd`.
- **Mechanics:**
  - Fix `WeatherSystem.promote_rare_alpha()` (`scripts/core/weather_system.gd` ~L147–148): update `attack_damage` → `damage` so alpha damage scaling actually takes effect.
  - Add `is_raiding: bool = false`, `raid_target_pos: Vector3 = Vector3.ZERO`, and `is_rare_alpha` serialization to `WildlifeEntity` (validated as optional fields in `CampaignSave`).
  - Add seeded `AnimalRaidDirector` ticked by `GameState`:
    - Respects `GameState.is_raid_grace_active()` (Peace Buffer) and active festival raid override rules.
    - Spawns a hostile pack `55–85 m` from the player camp (outside immediate sight, on walkable terrain) using regional/seasonal species scaled by Tribal Level (early: Wolves / Boars; mid: Sabertooths / Reedjaws / Boars; late: Cave Bears / regional apex predators + chance of a Rare Alpha pack leader).
    - Emits distinct HUD raid banner (`"Wild Beasts Attacking!"`) and plays `"animal_roar"`.
  - Update `WildlifeEntity._physics_process()` for `is_raiding`: bypass `distant_idle` throttling and `WILD_HARMONY` pacifism, march toward `raid_target_pos`, engage nearby villagers/livestock, and if no unit is within aggro reach, attack nearby player buildings/pens (using a lightweight building attack check modeled on `UnitCombatAI.engage_building()`).
  - Do **not** set `shrine_opponent` metadata so `_die()` grants full `food` (meat), `hide` (leather), and `bone` yields; add a `+35%` trophy yield bonus for `is_rare_alpha` kills and log raid victory + total loot summary when the last raiding beast falls.

### 3.2 Phase 2B — Nomadic Tribe Raids & Survivor Recruitment
- **New/edited files:** `scripts/core/nomadic_raid_director.gd`, `scripts/core/travelling_groups.gd`, `scripts/ui/campaign_overlays.gd`, `scripts/core/game_state.gd`, `scripts/core/campaign_save.gd`, `scripts/entities/human_unit.gd`.
- **Mechanics:**
  - Add a periodic seeded **Nomadic Raider** warband event (distinct from settled rival empires and Faction 5 cavemen; respects Peace Buffer).
  - Nomadic raiders spawn with weaker stats (`~0.75×` HP / low rank, primitive clubs/spears/slings, varied regional outfits/names/traits), march to the player's camp, and **attack on sight** with no speech cutscene and a distinct raid alert (`"Nomadic Raiders!"`).
  - When a nomadic raider is reduced to `<= 0` HP (non-overkill, or capped so defeated raiders become recruitable survivors rather than vanishing), track them in the active nomadic raid's survivor roster.
  - Once all active nomadic raiders are downed/defeated (or the warband breaks), if >= 1 surviving nomad remains, pause cleanly and open a **Recruit Nomadic Survivors** modal reusing Track C's `CampaignOverlays._open_recruit_modal()` layout (128×128 portraits, traits, age, role, free-bed cap, up to 3 selectable):
    - Selected survivors heal/stand up and call `convert_to_faction(0, false)` to join the player's tribe.
    - Declined survivors recover and scatter peacefully as roaming ferals (`faction_id = -1`, `feral_state = "roaming"`).
  - Persist active nomadic raid cooldown / pending survivor recruitment list as optional v5 fields.

### 3.3 Phase 2C — Established Tribe Parley Cutscene & One-Time Tribute
- **New/edited files:** `scripts/systems/raid_parley_cutscene.gd`, `scripts/core/travelling_groups.gd`, `scripts/core/diplomacy_conquest_rules.gd`, `scripts/core/rival_colony_rules.gd`, `scripts/entities/human_unit.gd`, `scripts/core/mounted_records.gd`, `scripts/ui/hud_controller.gd`, `scripts/core/game_state.gd`, `scripts/core/campaign_save.gd`.
- **Mechanics:**
  - Add optional `parley_done: bool` / `parley_pending: bool` state to `"raid"` travelling groups targeting player faction `0`.
  - When an established rival tribe's `"raid"` reaches `RAID_ENGAGE_RADIUS_M` (`32 m`) of the player's camp with `parley_done == false`, halt engagement and open `RaidParleyCutscene`:
    - Built directly on `scripts/systems/festival_cutscene.gd`'s proven pattern (`PROCESS_MODE_ALWAYS`, `GameState.set_manual_pause(true)`, temporary `Camera3D` framing the raid spokesperson & warband facing the Chieftain, HUD hidden, `Input.mouse_mode = MOUSE_MODE_VISIBLE`, `reduced_motion` support, `GameState.save_game()` blocked while cutscene active, full camera/HUD/pause restore on close).
    - Displays the rival tribe name, spokesperson portrait/title, and a personality-flavored speech line demanding tribute.
  - Four interactive resolution buttons inside the parley `CanvasLayer`:
    1. **Pay Specific Resource Fee:** One deterministically chosen resource (`food`, `wood`, `stone`, `flint`, `hide`, `bone`, or `faith` weighted by rival personality) at a tier-scaled one-time cost. Disabled with shortfall text if unaffordable; on click, spends from faction `0`, credits the rival (or attaches as `return_cargo`), and seals peace.
    2. **Hand Over a Tribesman:** Opens an inline picker of eligible player colonists (`not is_leader`, `not is_shaman`, `not is_child`, `not is_dead`, `not is_wounded`, `not is_arena_combatant`, `travel_group_id < 0`, `not airborne`, keeping at least the Chieftain). On confirm: clears `ActivityRegistry` lease, housing `bed_slot_index`, and household/partner links cleanly, calls `convert_to_faction(raider_fid)`, and adds the unit to the returning raid group (`live_ids` + `travel_group_id`).
    3. **Hand Over a Mount:** Opens an inline picker of player's trained mounts (`owner_faction == 0`). On confirm: dismounts rider safely if ridden (including Chieftain via `PlayerController.dismount_from()`), calls `GroundRiding.release()` if bonded, clears `pen_position`, transfers `owner_faction = raider_fid`, and either embeds/returns with the raid or credits rival mount stock if the rival is simplified.
    4. **Refuse & Fight (`Esc` / button):** Closes cutscene, restores camera/HUD/pause, marks `parley_done = true`, and immediately engages `raiding_engaged = true` combat.
  - Any paid option marks `parley_done = true`, sets a truce (`GameState.begin_truce(0, raider_fid)`), flips the raid to `leg = "back"` (peaceful withdrawal), and logs an entry in `WorldHistory`.
  - Fix the O15 dynamic-faction gaps uncovered during audit: include emergent factions (`fid >= 7`) in `RivalColonyRules.pick_ai_target()` and allow dynamic faction IDs in `CampaignSave._unpack_unit()` (`original_faction_id` / `downed_by_faction`).

### Phase 2 Acceptance & Verification
- Create `scripts/tools/verify_raid_types.gd` testing:
  - Animal raid spawn, march, building/unit damage, meat/hide/bone loot, rare alpha damage fix & trophy bonus.
  - Nomadic raid attack-on-sight, defeat, Recruit Survivors modal selection & scatter.
  - Established raid parley cutscene pause/camera/restore + all 4 outcomes (specific resource fee, tribesman transfer + cleanup, mount transfer + dismount/pen cleanup, refuse & fight) + Chronicle entries + Save v5 round-trip.
- Regressions: `verify_travelling_groups.gd`, `verify_o4b_pressure.gd`, `verify_living_valley.gd`, `verify_living_wilderness.gd`, `verify_campaign_save.gd`.

---

## 4. Phase 3 — Unarmed Start, Pebble Throw & Basic Weapon Crafting Station

**Goal:** Begin the game unarmed (fists + weak pebble throw) and introduce a Level 1 basic weapon crafting station so players craft Wooden Clubs and Basic Spears to arm up.

### 4.1 Playable Unarmed Fist Combat & Weak Pebble Throw
- **Files:** `scripts/core/game_data.gd`, `scripts/entities/human_unit.gd`, `scripts/entities/unit_stats.gd`, `scripts/entities/chieftain_combat.gd`, `scripts/entities/tactical_combat.gd`, `scripts/entities/player_controller.gd`, `scripts/entities/crag_born_trial.gd`, `scripts/entities/first_person_viewmodel.gd`, `scripts/entities/npc_melee_swing.gd`, `scripts/core/game_state.gd`, `scripts/systems/faction_controller.gd`, `scripts/ui/hud_panels.gd`.
- **Changes:**
  - Add `"UNARMED"` (`"Fists"`, `DamageType.BLUNT`, reach `1.75 m`, fast cooldown `0.62 s`, low damage multiplier `~0.45`, light flinch knockback, no shield/offhand) and `"WOODEN_CLUB"` (`"Wooden Club"`, `DamageType.BLUNT`, reach `2.20 m`, starter tier, `wood`-only recipe) to `GameData.WEAPON_DEFS`.
  - Spawn the player Chieftain and newly recruited tribesmen **unarmed** (`equipped_weapon_id = "UNARMED"`, `equipped_armor_id = "NONE"`, empty initial weapon/armor stockpile in `GameState.start_new_campaign()`). Allow `"UNARMED"` selection in `GameState.equip_unit_weapon()`, `ColonyDrawer`, and `UnitInspector`.
  - Fix `CragBornTrial.equip_gear()` (~L501–539) to remove/free existing `Weapon` and `Offhand` BoneAttachment3D children whenever switching to `"UNARMED"` / `""`.
  - Update `FirstPersonViewmodel`: when unarmed, hide spear/javelin mounts and display bare hands/fists performing a left/right punch swing on attack and raised-forearm guard on `X` (reduced block absorption, no shield parry).
  - Update `ChieftainCombat` and `TacticalCombat`: `has_shield()` returns `false` when unarmed; `NpcMeleeSwing` falls back cleanly to fist reach when no weapon mesh is mounted.
  - **Weak Rock / Pebble Throw (`F`):** In `PlayerController` (~L1325–1357), when the Chieftain has no spear/javelin equipped (e.g., `"UNARMED"` or `"WOODEN_CLUB"`), `F` throws a weak stone pebble (`PEBBLE` projectile reusing `sling_stone.glb`, shorter range `~10 m`, low blunt damage `~6–8`, light flinch, faster cooldown). Once a spear or javelin is crafted/equipped, `F` switches seamlessly to Barbed Javelin. Update `HUDPanels.sync_leader_action_hint()` to display `[F] Throw Rock` vs. `[F] Javelin Ready`.

### 4.2 Basic Weapon Crafting Station (`WEAPON_BENCH`)
- **Files:** `scripts/core/game_data.gd`, `scripts/core/perk_system.gd`, `scripts/ui/drawers/build_drawer.gd`, `scripts/ui/drawers/colony_drawer.gd`, `scripts/entities/player_controller.gd`, `scripts/core/awakening_guide.gd`, `scripts/core/mesh_factory.gd`.
- **Changes:**
  - Add `WEAPON_BENCH` ("Weapon Crafting Station", unlocked at **Tribal Level 1**, cost `wood: 6, stone: 4`) in `GameData.BUILDINGS`, `PerkSystem.BUILDING_LEVELS`, and `BuildDrawer` (`"Craft & faith"` group).
  - Allow crafting **Wooden Club** (`wood: 4`) and **Basic Spear / Stone Spear** (`wood: 5, stone: 3, flint: 2`) at `WEAPON_BENCH` (while `CRAFTING_PIT` handles advanced weapons, bows, slings, and armor).
  - Add direct **`[E]` in-world interaction** on a completed `WEAPON_BENCH` in `PlayerController._try_interact_or_harvest()` (with an overhead world prompt) that opens `Colony -> Crafting` focused on the Weapon Station, allowing the solo Chieftain to craft a Wooden Club or Basic Spear immediately without requiring an assigned Crafter villager first.
  - Update `AwakeningGuide` steps/hints to weave in fist combat, pebble throw, and building the Weapon Crafting Station cleanly.

### Phase 3 Acceptance & Verification
- Update and pass: `verify_opening_tutorial.gd`, `verify_chieftain_combat.gd`, `verify_tactical_combat.gd`, `verify_equipment_system.gd` (update `APPROVED_KNOCKBACK` for `UNARMED` + `WOODEN_CLUB`), `verify_first_person_pov.gd`, `verify_campaign_save.gd`.

---

## 5. Phase 4 — 6-Slot Equipment System & Resource-Cost Tribesman Upgrades

**Goal:** Expand unit equipment from 2 slots to 6 explicit slots (activating zoned `HEAD` and `LEGS` armor), give the Chieftain full 6-slot crafting/equipping, and give levelled-up tribesmen streamlined direct resource-cost gear upgrades without manual per-villager item crafting.

### 5.1 Six Explicit Equipment Slots & Additive Save v5
- **Files:** `scripts/core/game_data.gd`, `scripts/entities/human_unit.gd`, `scripts/entities/unit_stats.gd`, `scripts/entities/human_unit_serialization.gd`, `scripts/core/campaign_save.gd`, `scripts/core/game_state.gd`.
- **Slot definitions:**
  1. **Weapon (`equipped_weapon_id`, `Hand.R`):** Unarmed, Wooden Club, Stone Spear, Great Spear, Flint Dirk, War Club, Hunting Bow, Barbed Javelin, Rawhide Sling, Obsidian Cleaver.
  2. **Off-hand (`equipped_offhand_id`, `Hand.L`):** Decoupled from `WEAPON_DEFS` — `NONE`, `WOOD_SHIELD` (+3 ARM, basic block), `HIDE_BUCKLER` (+5 ARM, parry bonus), `BONE_SHIELD` (+8 ARM, high posture). Two-handed/dual weapons (Bow, Dual Dirks) automatically display their paired off-hand and block manual shield equip.
  3. **Helmet (`equipped_head_id`, `Head`):** `NONE`, `HIDE_HOOD`, `BONE_HELM`, `OBSIDIAN_HELM` — covers **`HitZone.HEAD`** in `UnitStats.zoned_damage()`.
  4. **Chest Armor (`equipped_armor_id`, `Chest`):** `NONE`, `HIDE_TUNIC`, `BONE_GUARD`, `PELT_MANTLE`, `OBSIDIAN_PLATE` — covers `TORSO`/`ARMS` (retains key name `equipped_armor_id` for zero-friction legacy v5 save migration).
  5. **Legs (`equipped_legs_id`, `UpperLeg/LowerLeg`):** `NONE`, `HIDE_LEGGINGS`, `BONE_GREAVES`, `OBSIDIAN_GREAVES` — covers **`HitZone.LEGS`** in `UnitStats.zoned_damage()`.
  6. **Foot Wraps (`equipped_feet_id`, `Foot`):** `NONE`, `HIDE_WRAPS`, `PELT_BOOTS`, `RIDGE_STRIDERS` — light `LEGS` armor + movement speed (`+4%..+8%`), sprint stamina, or marsh-bog resilience bonuses.
- **UnitStats derivation:** Aggregate armor/HP/move-speed/block bonuses across all 6 slots and compute per-zone mitigation (`HEAD`, `TORSO`, `ARMS`, `LEGS`) accurately in `UnitStats.derive()` and `UnitStats.zoned_damage()`.
- **Save v5 fields:** Add optional validated unit fields `equipped_offhand_id`, `equipped_head_id`, `equipped_legs_id`, `equipped_feet_id`, and `gear_upgrade_tier` (default `""` / `0` on legacy v5 saves), plus new stockpile keys in `CampaignSave.OPTIONAL_STOCKPILE_FIELDS`.

### 5.2 Chieftain 6-Slot Crafting vs. Tribesman Direct Resource Upgrades
- **Files:** `scripts/core/game_state.gd`, `scripts/ui/drawers/colony_drawer.gd`, `scripts/ui/drawers/colony_drawer_households.gd`, `scripts/ui/unit_inspector.gd`.
- **Chieftain:** Crafts and swaps individual pieces across all 6 slots via `WEAPON_BENCH`, `CRAFTING_PIT`, `Colony -> Crafting` (updated 6-slot Chieftain Armory section with zoned armor readout), and `UnitInspector`.
- **Tribesmen (Direct Resource Upgrade — No Manual Per-Villager Crafting):**
  - Add `GameState.can_upgrade_tribesman_gear(unit) -> Dictionary` and `GameState.upgrade_tribesman_gear(unit) -> bool` (plus batch `upgrade_all_eligible_tribesmen()`).
  - Progression tiers gated by individual villager level (`unit_level` / combat rank) and tribal tech tier:
    - **Tier 0 -> Tier 1** (unlocked at `unit_level >= 2` or `melee/ranged_rank >= 1`): pays direct resources (e.g., `wood` + `stone` + `hide`) to equip class-appropriate starter Weapon + Off-hand + Hide Chest/Wraps.
    - **Tier 1 -> Tier 2** (`unit_level >= 4` / rank >= 2, Tech Tier >= 2): pays `wood` + `flint` + `bone` + `hide` to upgrade weapon tier + Bone Helm, Chest, Leggings, Pelt Boots, and Buckler.
    - **Tier 2 -> Tier 3** (`unit_level >= 7` / rank >= 4, Tech Tier >= 3): pays `obsidian`/`flint` + `bone` + `hide` to upgrade to Tier 3 Elite/Obsidian kit across all 6 slots.
  - Surface clear **Upgrade Gear** buttons (with exact resource cost + next-tier preview) in `UnitInspector`, `Colony -> Roster`, and `Colony -> Households` profile cards, plus an **Upgrade All Eligible** action.

### 5.3 Blender 4.5 LTS Gear & Weapon Bench Asset Pass
- **Files:** New generator script under `tools/assets/overhaul/gen_post_track_d_gear.py`, promoted GLBs under `assets/models/buildings/` and `assets/models/gear/`, `scripts/entities/crag_born_trial.gd`, `scripts/core/human_mesh_builder.gd`, `scripts/core/mesh_factory.gd`.
- **Assets (`~2–4 MB` total, keeping `assets/` well under `200 MB`):**
  - `building_weapon_bench_o9_stages.glb` (4 O9 construction/damage stages + collider).
  - `wooden_club.glb`, `wood_shield.glb`, `bone_shield.glb`.
  - Helmet GLBs (`hide_hood.glb`, `bone_helm.glb`, `obsidian_helm.glb`), Leg GLBs (`hide_leggings.glb`, `bone_greaves.glb`), and Foot Wrap GLBs (`hide_wraps.glb`, `pelt_boots.glb`), mounted via `BoneAttachment3D` on `Head`, `UpperLeg.L/R` / `LowerLeg.L/R`, and `Foot.L/R` in `CragBornTrial` (with matching procedural geometry fallback in `HumanMeshBuilder`).

### Phase 4 Acceptance & Verification
- Expand `verify_equipment_system.gd` (all 6 slots, zoned `HEAD`/`LEGS` mitigation, Chieftain 6-slot equip, Tribesman level-gated direct resource upgrade + batch upgrade) and `verify_campaign_save.gd` (new v5 slot fields + legacy v5 load).
- Run `verify_glb_assets.gd`, `verify_valley_assets.gd`, `verify_chieftain_combat.gd`, `verify_tactical_combat.gd`, `verify_campaign_ui.gd` (90% & 110%), `verify_long_campaign.gd`, and `.\tools\check_binary_budget.ps1 -Staged`.
