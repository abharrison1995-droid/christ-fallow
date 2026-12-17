# Job 27 K1b: solid weapon review

**17 December 2026.** K1b is the first campaign-branch stage of [physical combat](../design/PHYSICAL_COMBAT.md) on Godot 4.8 + Jolt Physics (`velocity_steps=30`). **Status: APPROVED by owner and committed on `overhaul`** (42/42 new K1b checks + all required existing gates green).

## Summary of what landed

1. **Jolt Physics live in `project.godot`:** switched `[physics]` to `3d/physics_engine="Jolt Physics"` with `jolt_physics_3d/simulation/velocity_steps=30`, keeping the K1a solver precision with zero regressions across all 13 existing campaign, combat, cave, UI, and Custom Battle suites.
2. **Per-weapon physical table (`scripts/entities/weapon_geometry.gd`):** stateless spec table defining grip, tip, butt, shaft/head capsules, mass, effective head mass, snappier swing speed caps (Stone Spear `15.5 rad/s`, Fists `17.5 rad/s`), 3-band momentum curves, and gradual bounded Chieftain level scaling (`+5.5%/lv` force cap `+55%`, `+2.5%/lv` speed cap `+25%`, using `maxi(leader.unit_level, PerkSystem.get_level(factions[0]))`).
   - **Compact 1H/2H Stone Spear (`1.74 m` total, `1.16 m` grip-to-tip, `0.58 m` butt, `visual_scale = 0.86`):** feels nimble one-handed without clipping through the Chieftain's ribs, while gripping naturally with both hands (`LMB + RMB`) and lunging cleanly on `[T]`.
3. **Solid physical weapon contact (`scripts/entities/solid_weapon_melee.gd`):**
   - Spherical-arc inertia-driven arm controller paired with a live Jolt `RigidBody3D` CCD proxy (`ChieftainSolidWeaponBody`).
   - Stops cleanly on enemy bodies (`max_penetration_m = 0.000 m`, strictly `< 3 cm`), opponent offhand Wood Shields (visible mesh OBB on `Hand.L`), rock/trees (`pn:<n>` via `GameState.harvest_player_node()`), and **real Waking Hollow Splitstone walls from either side** (`hit_back_faces = true` + Jolt `cast_motion`).
   - Real head-momentum impact strength across three non-saturated bands (`LIGHT`, `BRISK`, `HEAVY`) with deterministic knockback and stagger in `human_unit.gd` (`_apply_hit_push`), preserving K0's one-credit-per-stroke rule, hit-stop, and LOS checks.
4. **Controls, camera, Settings & HUD:**
   - **LMB** drives the left arm; **RMB** drives the right arm; **LMB + RMB** engages the two-hand Stone Spear grip (both hands locked onto the haft with `0.000 m` error in 3rd and 1st person); holding **[T]** (rebindable `"thrust"` in Settings, yielding to Build rotate) locks a straight center-sightline thrust line. View look freezes while either arm button is held and resumes cleanly on release.
   - **Third-person over-the-right-shoulder camera (`+0.85 m` lateral)** activates automatically whenever a solid melee weapon is out, with aim following camera heading instead of the cursor ground point.
   - **Melee aim reticle is OFF by default** (`Preferences.combat_aim_reticle = false`), toggleable in **Settings → Display → Show melee aim reticle**, and rendered as a crisp dark-backed gold crosshair on the HUD only when enabled and aiming.
   - Coexists cleanly behind `--k1-combat` (`PlayerController.physical_melee_enabled`) until K1f retires the classic automatic swing, keeping every existing verifier untouched and green.

## All five K0 findings resolved

| K0 finding | K1b fix | Verified result (`k1b-phys-8`) |
|---|---|---|
| Room walls in the Waking Hollow stop no strike | Backface-enabled rock rays (`hit_back_faces = true`) + Jolt `cast_motion` in `solid_weapon_melee.gd` and `player_combat_sweep.gd` | West wall stop at `tip_x = -2.45` vs `-2.50` (3P); East wall stop at `tip_x = +2.52` vs `+2.50` (1P) on real `HollowStoneCollision` |
| Early contact in first person on slow pushes | Contact runs on the visible first-person weapon segment (`fp_tip_local` synced to `_spear_mount` scale `0.74`) | Slow push out of reach produces 0 phantom hits; true contact lands cleanly at visible tip (`depth = 0.000 m`) |
| Force saturates at `1.40` on any brisk sweep | Momentum-based 3-band evaluator (`WeaponGeometry.evaluate_impact`) | Slow `0.46×` (Band 1) < Brisk `1.10×` (Band 2) < Full 2H `1.38×` (Band 3) |
| Third person hides contact behind the Chieftain | Right-shoulder camera offset (`+0.85 m`) + camera-heading `_combat_facing()` | Confirmed in `k1b-phys-8` (`lateral = 0.85 m`) and all 3rd-person review clips |
| Weapons sink into bodies | Contact clamps grip/tip to surface hit point + zero-penetration body/shield stop | `max_penetration_m = 0.000 m` across all sweeps, thrusts, and FP hits (`< 3 cm` limit) |

## Measured metrics (`k1b-phys-8`, Jolt `velocity_steps=30`)

### Three strength bands (Stone Spear, Chieftain Lv.1)

| Sweep | Band | Tip speed | Head momentum | Force mult | Damage | Knockback | Stagger | Penetration depth |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| Slow 1H sweep | Band 1 (`LIGHT`) | `2.34 m/s` | `3.39` | `0.46×` | `4.9` | `1.72 m/s` | `0.00 s` | `0.000 m` |
| Brisk 1H sweep | Band 2 (`BRISK`) | `10.20 m/s` | `14.79` | `1.10×` | `17.5` | `4.23 m/s` | `0.00 s` | `0.000 m` |
| Full 2H sweep | Band 3 (`HEAVY`) | `10.47 m/s` | `18.83` | `1.38×` | `23.0` | `5.60 m/s` | `0.43 s` | `0.000 m` |

### Chieftain level scaling (identical full 2H Stone Spear sweep)

| Chieftain level | Head momentum | Force mult | Damage | Knockback |
|---|---:|---:|---:|---:|
| Lv.1 | `18.83` | `1.38×` | `23.0` | `5.60 m/s` |
| Lv.6 | `26.99` (`+43%`) | `1.69×` (`+22%`) | `29.1` (`+27%`) | `7.75 m/s` (`+38%`) |

### Contact, grip, controls & shield checks

- **Independent arm isolation (Fists):**
  - 3P LMB moves left only (`L=0.701 m`, `R=0.039 m`); RMB moves right only (`L=0.001 m`, `R=0.659 m`); LMB + RMB drives both.
  - 1P LMB moves left only (`L=0.620 m`, `R=0.001 m`); RMB moves right only (`L=0.001 m`, `R=0.607 m`); LMB + RMB drives both.
- **Two-hand Stone Spear haft grip (`LMB + RMB`):** `err = 0.000 m` in both 3rd person (`Hand.L` locked to forward haft with spearman torso twist) and 1st person.
- **Thrust line (`[T]` + rebound `[U]`):** default `T` lands a straight stab (`dmg = 6.8`, `depth = 0.000 m`); after rebinding to `U`, `T` stays inactive and `U` lands a straight stab (`dmg = 28.9`).
- **Offhand Wood Shield physical stop:** `stops = 1`, `last_stop_kind = "SHIELD"`, `hp_lost = 0.0`.
- **One credit per stroke & harvest parity:** `4312.5 -> 4290.9 -> 4290.9` on continuous overlap; camp tree `pn:0` harvests via `GameState.harvest_player_node()` (`hits 12 -> 9`).
- **Aim reticle preference & Settings UI:** default `false` (hidden while aiming), toggles cleanly ON/OFF in Settings → Display (`Show melee aim reticle`), Settings fits cleanly inside `1280×720` at `--large-ui` (`750 × 620`).

## Verification gates (Godot 4.8 Forward+ Vulkan, Jolt `velocity_steps=30`)

| Suite | Case ID | Exit | Result |
|---|---|---:|---|
| `verify_physical_combat.gd` | `k1b-phys-8` | `0` | **42/42 PASS** (`PHYSICAL COMBAT VERIFICATION PASSED`) |
| `verify_chieftain_combat.gd` | `k1b-g1-combat` | `0` | **73/73 PASS** |
| `verify_held_melee.gd` (camp) | `k1b-held-post` | `0` | **76/76 PASS** |
| `verify_held_melee.gd --cave` | `k1b-g1-held-cave` | `0` | **72/72 PASS** |
| `verify_first_person_pov.gd --skinned-tribesman-trial` | `k1b-g1-fppov` | `0` | **PASS** |
| `verify_opening_cavern.gd` | `k1b-g2-hollow` | `0` | **293/293 PASS** |
| `verify_cave_expedition.gd` | `k1b-g2-jaw` | `0` | **161/161 PASS** |
| `verify_player_gathering.gd` | `k1b-g2-gather` | `0` | **90/90 PASS** |
| `verify_boss_mechanics.gd` | `k1b-g2-boss` | `0` | **63/63 PASS** |
| `verify_custom_battles.gd` | `k1b-g2-battle` | `0` | **179/179 PASS** |
| `verify_custom_battles.gd --large-ui` | `k1b-g2-battle-lg` | `0` | **179/179 PASS** |
| `verify_world_prompts.gd` | `k1b-g1-prompts` | `0` | **63/63 PASS** |
| `verify_campaign_ui.gd --large-ui` | `k1b-g1-ui` | `0` | **PASS** |
| `verify_audio_system.gd --large-ui` | `k1b-g2-audio` | `0` | **Settings fit PASS (`750×620` inside `1280×720`)** (*only pre-existing baseline `FAIL KEY_F triggers javelin_throw SFX`, `docs/VERIFICATION.md:201`) |

## Review clips (`scratch/k1b-review/`, recorded on `k1b-movie-5` at 1600×900 → 960×540 @ 30 fps WebP)

All four clips include an adult tribesman at gameplay scale in view:

1. `scratch/k1b-review/k1b-tp-spear.webp` (`5.9 s`) — Third-person over-the-right-shoulder Stone Spear: Band 1 slow tap, Band 2 brisk sweep, Band 3 full 2H sweep (both hands on haft, heavy knockback/stagger), and 2H `[T]` straight thrust.
2. `scratch/k1b-review/k1b-tp-fists-shield.webp` (`3.2 s`) — Third-person Fists (LMB left arm only, RMB right arm only) followed by the solid Stone Spear stopping cleanly against the tribesman's raised Wood Shield, with the optional Settings aim reticle toggled ON.
3. `scratch/k1b-review/k1b-fp-combat.webp` (`3.6 s`) — First-person Stone Spear 1H sweep stopping on chest surface, 2H `[T]` thrust at Chieftain Lv.6 (left arm on forward haft, strong knockback), and First-person Fists (LMB left, RMB right).
4. `scratch/k1b-review/k1b-cave-wall.webp` (`2.4 s`) — Real Waking Hollow Room 1 Splitstone west wall stopping the solid Stone Spear in both 3rd person (adult tribesman standing beside the Chieftain for scale) and 1st person (tip pressed cleanly against rock with zero pass-through).

## Hands-on playtest

To try K1b live with isolated application data:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\cfo10w30\run-case.ps1" `
  -Id k1b-play-1 -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 0 `
  -Script res://scripts/tools/verify_physical_combat.gd -CaseArgs @('--play')
```

Or launch the regular campaign with `--k1-combat`.

## Files changed

- **New:** `scripts/entities/weapon_geometry.gd`, `scripts/entities/solid_weapon_melee.gd`, `scripts/tools/verify_physical_combat.gd`, `docs/reviews/JOB_27_K1B_REVIEW.md`
- **Edited:** `project.godot`, `AGENTS.md`, `scripts/core/game_state.gd`, `scripts/entities/chieftain_combat.gd`, `scripts/entities/crag_born_trial.gd`, `scripts/entities/first_person_viewmodel.gd`, `scripts/entities/human_unit.gd`, `scripts/entities/human_unit_visuals.gd`, `scripts/entities/player_camera_rig.gd`, `scripts/entities/player_combat_sweep.gd`, `scripts/entities/player_controller.gd`, `scripts/ui/hud_controller.gd`, `scripts/ui/hud_panels.gd`, `scripts/ui/preferences.gd`, `scripts/ui/settings_screen.gd` (plus the K1a closeout doc updates in `docs/design/PHYSICAL_COMBAT.md` and `docs/reviews/JOB_27_K1A_REVIEW.md`).
- **Save format:** Save v5 untouched (zero new campaign save fields).
