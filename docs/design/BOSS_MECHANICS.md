# Multi-phase boss fight mechanics

> Tickets M0–M2, Job 15a. Added 8 Dec 2026 to run after Cavern Phase 6 sign-off (Job 15) and before Phase 6R polish (Job 16) and Combat Feel (Job 27). Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> Code references name the file and symbol at `333b115`.

## Locked requirements (owner, 8 Dec 2026)

1. **Dedicated boss attack mechanics:** bosses need distinct, telegraphed special moves beyond basic swings/bites — specifically **AoE attacks** (slams/shockwaves/cleaves), **jump/leap attacks** (airborne pounce/slam), and **ranged attacks** (hurled rock/debris, spine/bone volleys, or spear throws), alongside charges/guard breaks.
2. **HP-threshold phases:** boss encounters transition through **HP-gated phases** (e.g. Phase 1 `100%–65%`, Phase 2 `65%–30%`, Phase 3 `< 30%`) with clear transition cues (roar/stagger/visual burst), escalating cadence, and newly unlocked moves per phase.
3. **Readable counterplay & fair tells:** every special move uses clear visual/audio windups and ground danger telegraphs (rings, cones, or lanes) so the player can dash out, block/parry, or use terrain cover, followed by punishable recovery windows.

## Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes: **S** scripted Forward+ verifier, **R** rendered capture or playtest, **O** owner approval.

**M0 — Shared boss phase and telegraph framework (`scripts/core/boss_mechanics.gd` (new)).**
- **New stateless helper:** `scripts/core/boss_mechanics.gd` (`extends RefCounted`, no `class_name`) managing HP-threshold phase resolution, phase-transition triggers, special-attack cooldowns, and telegraph timing/damage geometry.
- **Ground & HUD telegraphs:**
  - Reusable ground warning markers (expanding ring for AoE/leap landing, directional lane/cone for charges and ranged throws) in `combat_vfx.gd` that respect both overworld terrain height and isolated cave floors (`CaveInteriorCommon`).
  - HUD Boss Health Bar in `hud_panels.gd` anchored at the **top of the screen** (Dark Souls style), showing the active boss name, current phase label/state, and **HP-threshold notch ticks** (e.g. `65%`, `30%`) when engaging an active boss.
- **Attack archetypes:**
  - **AoE slam / shockwave:** radial windup telegraph → circular hit check (`Geometry3D` / ground ring) with knockback, guardable/dashable.
  - **Jump / leap slam:** crouched windup → parabolic leap arc toward target with a visible landing ring telegraph → ground impact + brief recovery window.
  - **Ranged boss attack:** windup pose + projectile or spread volley (`Projectile3D` / rock/spine throw) that respects solid rock/pillar line-of-sight and shield blocking.
  - **Charge / lunge:** directional lane telegraph with committed forward rush and wall/stumble recovery.
- **Save risk:** low. Boss phase state derives cleanly from live `hp / max_hp` on load without requiring brittle mid-animation save fields.
- **Acceptance:** S (in M2) and R captures of each telegraph shape.

**M1 — Boss encounter rollout.**
- **Files:** `wildlife_entity.gd`, `hollow_jaw_bear.gd`, `arena_rules.gd`, `opening_cavern_boss.gd`, `weather_system.gd` (`promote_rare_alpha`), `world_placement.gd` (`APEXES`).
- **Targets:**
  - **Regional Apexes & Winter Rare Alphas:** assign species-appropriate phase profiles (e.g. Mammoth/Rhino AoE stomp & charge; Raptor/Sabertooth leap pounce; Spitter/Giant Ape/Tyrant-class rock/spine ranged attack + Phase 2/3 enrage).
  - **Hollow Jaw Shrine Guardian (`hollow_jaw_bear.gd`):** upgrade with HP phases — adding an AoE ground slam and a Phase 2/3 leap pounce inside the cavern bounds (preserving `CaveExpedition` rock rays, room bounds, and existing Shrine Cavern checkpoints).
  - **Arena champions (`arena_rules.gd`):** wire boss phase moves cleanly into Arena boss trials without breaking ring-boundary checks.
  - **Bone-Tooth (`opening_cavern_boss.gd`):** polish/align his Phase 2/3 transitions (`< 65%` / `< 33%`) with the shared Boss Health Bar & telegraph language (adding e.g. a telegraphed thrown spear or leap slam in Phase 2/3 while keeping the Room 5 opening tutorial readable and winnable with Level 1 starter spear & shield).
- **Save risk:** low (preserve all existing `cave_expedition`, `opening_cavern`, and `wildlife` v5 keys).
- **Acceptance:** S (in M2), R captures in overworld + Hollow Jaw + Waking Hollow, and O playtest.

**M2 — `verify_boss_mechanics.gd` (new).**
- **Cases it covers:**
  - HP-threshold phase transitions fire cleanly once per threshold crossing (`100% → 65% → 30%`) and update the Boss HUD bar/notches.
  - Phase-locked attacks stay unavailable before their HP threshold and unlock once crossed.
  - **AoE slam**, **Jump/leap slam**, and **Ranged attack** each emit their ground/projectile telegraph, damage a stationary target inside the zone, and are cleanly avoided by dashing/stepping out or blocked behind cover.
  - Interior bounds safety (Hollow Jaw bear and Bone-Tooth never leap/clip out of cave rock or sectors).
  - Warm F9/F10 and cold Continue preserve boss HP and correct active phase.
- **Regressions:** `verify_shrine_encounter`, `verify_cave_expedition`, `verify_opening_cavern`, `verify_arena_trials`, `verify_chieftain_combat`, `verify_tactical_combat`, `verify_downed_combat`, `verify_living_wilderness`, `verify_campaign_save`.
- **Acceptance:** S, R, and O playtest.

## Job 15a as built

- Active encounters use one HP bar below the top HUD, with notches at 65% and 30%. Phase transitions announce the new phase with a roar and a popup. Subsequent specials come sooner at lower HP, with recovery after every attack.
- Ground slams and shockwaves expand across a projected ring. Leap slams lock a landing ring before the actor leaves the ground. Charges lock a lane and sweep to their reached endpoint. Rocks, spines and spears use live projectiles along the warned lane, with cover and guarded impacts. Arena attacks observe the pit leash, and cave attackers stay in their own rooms.
- Ranked wildlife uses its existing spawn and ownership records. The winter mammoth is promoted through the existing winter path. The shrine guardian introduces its authored swipe first, then adds a slam, leap and late charge. Arena champions gain shared moves during the bout. Bone-Tooth retains spear thrust, guard-breaking bash and the third-phase stagger, with a ranged spear in Phase 2 and a leap in Phase 3 when the Chieftain keeps their distance.
- v5 saves derive phase from live HP. Bone-Tooth gains optional `boss_hp`, which restores a waiting boss with the saved health. Earlier saves start him at full health, and retrying the den still resets the fight. Arena opponents retain their existing temporary lifecycle.
- Provisional tuning and owner playtests are in [Sessions 3 and 7](../PLAYTESTS.md). [Implementation review](../reviews/JOB_15A_BOSS_MECHANICS_REVIEW.md)
