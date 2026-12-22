# Active Ragdoll Investigation & Native Prototype Review

**22 December 2026 · Linux Forward+ Vulkan (merged onto `overhaul` at `fddf480`)** · Godot 4.8 (`4.8.stable.official.6b1d9928d`), Jolt Physics (`velocity_steps=30`), Ryzen 5 5600 + RTX 3060 Ti.

---

## 1. Executive Summary & Architectural Decision

Following Experiment 02 (`godot-active-ragdoll` v0.5.0) and the integration of `--combat-debug` (Debug Draw 3D 1.7.3), we audited Christ Fallow's existing 12-bone Jolt active ragdoll (`physical_body.gd`, `physical_recovery.gd`, `physical_chieftain.gd`, `physical_tier_manager.gd`) against the [Half Sword combat north star](../design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec) and measured live behavior under controlled diagnostic probes.

### Decision: **Reject direct adoption of `godot-active-ragdoll`; adopt native surgical upgrades inside `PhysicalBody` / `PhysicalRecovery` / `PhysicalChieftain`.**

| Option | Verdict | Rationale |
|---|---|---|
| **A. Adopt `godot-active-ragdoll` v0.5.0 directly** | **Rejected** | Uses 15 `PhysicalBone3D` nodes under `PhysicalBoneSimulator3D` with 60 Hz full world + self-collision broadphase and GDScript velocity-pinning. Fundamentally conflicts with Christ Fallow's 12-part `RigidBody3D` + `Generic6DOFJoint3D` Jolt velocity motors, zero-broadphase upright budget, staggered 30 Hz 6-NPC Tier A cap, K1j `PhysicalFist`/`PhysicalHaft`, `PhysicalChieftain` grabs/kicks, and `PhysicalArmour`. |
| **B. Keep baseline `af99094` unchanged** | **Insufficient** | Leaves four empirically measured defects unaddressed: a pre-existing catch-up step foot-axis sign bug (`21.5 mm` hip/knee stretch on straight shoves), unbraced alive falls (`0–16.7 ms` hand lead), `110°` sideways get-up corkscrewing (`7.0–7.9 cm/frame` foot drag), and K1j spine counter-twist (`-13.4°` fighting `+13.9°` chest). |
| **C. Native upgrades inside existing 12-bone Jolt rig** | **Recommended & Prototyped** | Transfers the proven biomechanical ideas (alive directional fall bracing, progressive leg-first fatal collapse, resting-heading get-up alignment, lateral-safe stepping, and Spine+Chest co-rotation) using **zero new rigid bodies, zero new joints, zero new addons, and zero broadphase expansion**. |

---

## 2. Combat North Star Alignment

Per [PHYSICAL_COMBAT.md](../design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec):
- **Whole-body participation:** Stepping the single reserved Chieftain body at 60 Hz (`process_physics_priority = 10`, after `PlayerController`), adding a Jolt velocity motor on `Spine`, and splitting K1j twist and lean across `Spine` (36%) and `Chest` (100% world target) completely eliminates spine counter-twist (`-13.4° → +9.5°` on fists, `-27.4° → +14.1°` on War Club) and doubles achieved chest twist (`+13.9° → +27.1°` on fists; `27.6°` adding `+0.64 m/s` in `--k1j-only`). Matching `apply_arm_ik()` to `_pose_arm` at full `weight = 1.0` with exact solved wrist targets and 1-step velocity feedforward cuts peak K1j elbow lag in half (`-49%` on fists, `-52%` on War Club) while keeping slow guard placement calm (`0.41 m/s`).
- **Anatomically convincing reactions & falls:** Alive knockdowns now reflexively brace with direction-appropriate bent-elbow arm reaches and head protection (forward face-catch, side-splayed backward ukemi breakfall with chin tuck, sideways arm reach) before relaxing cleanly on the floor, while fatal knockdowns buckle knees-first and slump progressively instead of dropping like a rigid plank.
- **No balance or control distortion:** No scripted speed caps, arrival braking, damage retuning, or stamina rule changes were added. All K1j fist, haft, blade, armour, and stamina rules remain intact.

---

## 3. Baseline Findings vs. Prototype Measurements

Measured with `/home/alex/Desktop/cf-lab-59175f992d/active-ragdoll/probe_active_ragdoll.gd` (`--play --k1j --combat-debug`) on unmodified `af99094` (`ar-baseline-probe-db12e418-a825-486b-b8b6-5d27611d2dbf`) versus the final prototype (`ar-proto-final-6328117f-e1f3-4cc5-8727-c075c6d49151`):

### 3.1 Shoves & Catch-Up Stepping (`physical_body.gd`, `physical_chieftain.gd`)

Live telemetry exposed a **pre-existing sign bug** in `PhysicalBody._update_balance_and_step()`: hardcoded `facing.x * (-0.14 if chosen == 0 else 0.14)` disagreed with the `CragBornTrial` rig's idle lateral foot orientation (`idle_sep_x_m = -0.346 m`), targeting left steps to the right side and vice versa. Deriving `lat_right` directly from animated foot targets (`(t_fr - t_fl).dot(facing.x) >= 0.0`), preserving lead-foot selection on lateral shoves (`absf(push_dir.dot(lat_right)) > 0.65`) with a velocity-scaled `0.44 m` cap, and accelerating quiet-time/instability decay on counter-impulses yielded:

| Scenario | Metric | Baseline (`af99094`) | Prototype (`final`) | Delta |
|---|---|---:|---:|---|
| Forward shove (`17.0` mom) | Settled frame | `52` | `44` | **-8 frames** faster |
| Forward shove (`17.0` mom) | Crossed feet | Yes (inverted target) | **No** (`min_sep = +0.29 m`) | Fixed |
| Lateral shove (`Vector3.RIGHT`) | Settled frame | `50` | `46` | **-4 frames** faster |
| Lateral shove (`Vector3.RIGHT`) | Crossed feet | Yes (inverted target) | **No** (`min_sep = +0.21 m`) | Fixed |
| Counter-reversal shove | Max joint stretch | `20.4 mm` | **`13.2 mm`** | **-35%** |
| Counter-reversal shove | Settled frame | `58` | **`42`** | **-16 frames** faster |

*(Note: when `first_step_side == 0` under aligned `lat_right`, forward shove max stretch dropped as low as `2.2 mm` and tilt to `13.5°` in `proto-probe-v2` / `v7`.)*

### 3.2 Alive Falls, Fatal Collapse & Get-Up Recovery (`physical_recovery.gd`)

Using only the existing `Generic6DOFJoint3D` motors (`UpperArm.L/R`, `LowerArm.L/R`, `Head`, `Chest`), we added:
1. **Directional alive breakfall reflex** (`_apply_alive_brace`): shoulder-wide forward catch (`0.42` arm tone), side-splayed backward ukemi breakfall (`0.20` arm tone + chin tuck), and sideways brace, with smooth floor compliance and full release upon landing before `REST = 0.9 s`.
2. **Progressive fatal collapse** (`_apply_death_slump`): legs go limp immediately so knees buckle first, while trunk/head (`0.30 s`) and arms (`0.44 s`) fade smoothly from impact pose.
3. **Resting-heading yaw alignment** (`advance()` at `resting.is_empty()`): aligns `unit.rotation.y` and `body.body_yaw` to the lying torso axis (`hips → chest`) before launching `GetUpFaceUp` / `GetUpFaceDown`.

| Scenario | Metric | Baseline (`af99094`) | Prototype (`final`) | Delta |
|---|---|---:|---:|---|
| **Forward fall** (`GetUpFaceDown`) | Arm reach alignment (`arm_reach_dot`) | `-0.72` | **`+0.60`** | Reaches forward/down |
| **Forward fall** | Hand-before-head lead | `16.7 ms` (1 frame) | **`116.7 ms`** (7 frames) | **7× more lead** |
| **Forward fall** | Max joint gap (`probe` / `K1d suite`) | `3.54 cm` / `3.57 cm` | **`0.77 cm` / `0.68 cm`** | **-78% to -81%** |
| **Backward fall** (`GetUpFaceUp`) | Arm reach alignment (`arm_reach_dot`) | `-0.74` | **`+0.08`** (wide splay) | Clear of head/spine |
| **Backward fall** | Hand-before-head lead | `0.0 ms` (0 frames) | **`116.7 ms`** (7 frames) | Hands break fall first |
| **Backward fall** | Max joint gap (`probe` / `K1d suite`) | `1.90 cm` / `2.17 cm` | **`1.47 cm` / `2.16 cm`** | Improved / within budget |
| **Mid-rise second hit** (`K1d suite`) | Max joint gap | `2.16 cm` | **`2.09 cm`** | Improved |
| **Sideways fall** (`Vector3.RIGHT`) | Blend yaw spin (`blend_max_yaw_step_deg`) | `4.6°/frame` | **`2.0°/frame`** | **-57% corkscrew** |
| **Sideways fall** | Blend left-foot drag (`blend_foot_l_cm`) | `7.02 cm/frame` | **`1.99 cm/frame`** | **-72%** |
| **Sideways fall** | Hand-before-head lead | None (`-999`) | **`366.7 ms`** (22 frames) | Hands catch side fall |
| **Fatal collapse** | Max joint gap | `2.70 cm` | **`1.20 cm`** | **-56%** |

### 3.3 K1j Whole-Body Co-Rotation, 60 Hz Chieftain & Elbow Lag Fix (`physical_body.gd`, `physical_chieftain.gd`, `crag_born_trial.gd`, `combat_diagnostics.gd`)

Measured on `Skeleton3D.skeleton_updated` (true post-`SkeletonModifier3D` rendered pose; `CombatDiagnostics._measure_body()` was also moved into `_process()` so HUD `align` never reads pre-modifier animation targets). Unmodified baseline `af99094` (`ar-base-true-probe-fcc1d432-8510-490d-a426-02e373b58e73`) vs. `elbow60-v4` (`ar-elbow60-v4-probe-cba0ee93-9ed8-47df-b8f2-d8938fdce629`):

| Scenario | Metric | Baseline (`af99094`, `skeleton_updated`) | Prototype (`elbow60-v4`) | Delta |
|---|---|---:|---:|---|
| **K1j Fist Jab** | Peak elbow lag (`peak_la_r_mm`) | `238.9 mm` | **`122.5 mm`** | **-48.7%** |
| **K1j Fist Jab** | Impact-frame alignment (`sk_to_phys_mm`) | `193.1 mm` | **`86.3 mm`** (`85.3 mm` HUD) | **-55.3%** |
| **K1j Fist Jab** | Idle elbow alignment (`idle_la_r_mm`) | `14.5 mm` | **`9.2 mm`** | **-36.6%** |
| **K1j Fist Jab** | `spine_twist_deg` / `chest_twist_deg` | `-13.4°` / `+13.9°` | **`+9.5°` / `+27.1°`** | Counter-twist gone; chest twist **2×** |
| **K1j Fist Jab** | Max joint gap (`max_stretch_mm`) | `13.8 mm` | `24.0 mm` | Well under `50 mm` cap |
| **K1j War Club Sweep** | Peak elbow lag (`peak_la_r_mm`) | `293.4 mm` | **`142.0 mm`** | **-51.6%** |
| **K1j War Club Sweep** | `spine_twist_deg` / `chest_twist_deg` | `-27.4°` / `-17.9°` | **`+14.1°` / `+33.7°`** | Full co-rotation; speed `5.61 → 8.84 m/s` |
| **K1j Fists Gate (`--k1j-only`)** | Slow placement / twist / max gap | Pass | **`0.41 m/s` / `27.6°` (`+0.64 m/s`) / `26.5 mm`** | **26/26 PASS** |

---

## 4. Verification Matrix (Final `elbow60-v4` Code, 900+ Checks)

All runs executed sequentially (one Forward+ Vulkan process at a time) via `/tmp/cfo10w30/run-case.ps1` with `source ~/Godot/4.8-stable/cf-qa-env.sh`, `-QuitFrames 60000`, isolated user data, exit `0`, explicit pass markers, and **zero** `FAIL `, `SCRIPT ERROR`, or `Parse Error` lines in both `console.log` and `stderr.log`:

| Suite & Flags | Result | Case ID |
|---|---|---|
| `verify_physical_combat.gd` (full K1b–K1e + Custom Battle) | **PASSED (119 checks)** | `ar-e60-full-3a915c06-f539-45ec-852c-673b7b95d505` |
| `verify_physical_combat.gd --movie-k1d` (baseline control) | **PASSED (21 checks)** | `ar-base-k1d-53c697ca-7baf-4978-baec-8b9964fe3652` |
| `verify_physical_combat.gd --movie-k1d` (`elbow60-v4`) | **PASSED (21 checks)** | `ar-e60-k1d-ade509da-1c38-4e41-adb9-41735c04303d` |
| `verify_physical_combat.gd --k1e-only` (baseline control) | **PASSED (29 checks)** | `ar-base-k1e-a60d70e7-74d8-4c0d-b083-8706de8d7a73` |
| `verify_physical_combat.gd --k1f-only` | **PASSED (45 checks)** | `ar-e60-k1f-2881e466-d431-475a-8f8b-c374d0e24cde` |
| `verify_physical_combat.gd --k1j-only` | **PASSED (26 checks)** | `ar-elbow60-v4-k1j-396bbb57-230a-4b29-b4bf-79e5f5ab52f1` |
| `verify_physical_combat.gd --k1j-weapons-only` | **PASSED (87 checks)** | `ar-e60-hafts-411badb8-fd94-4b91-9af2-853c05431219` |
| `verify_physical_combat.gd --k1j-blades-only` | **PASSED (114 checks)** | `ar-e60-blades-33a6371c-8279-4590-a5e9-476645a2c5a4` |
| `combat_playtest.gd --play --k1j --tour-check` | **PASSED (71 checks)** | `ar-e60-tour-9549d57e-c57b-4172-bca4-94107472db70` |
| `verify_first_person_pov.gd --skinned-tribesman-trial` | **PASSED** | `ar-e60-fp-pov-ece87f86-d08d-4606-b53d-588fc79cb2c4` |
| `verify_audio_system.gd --combat-cues` (prior pass, unchanged audio) | **PASSED (25 checks)** | `ar-gate-cues-e9b6c1e6-5e99-43e5-b7c3-e3eddf83fa63` |
| `verify_campaign_save.gd` | **PASSED (417 checks)** | `ar-e60-save-4be4e0c9-ef0c-4d83-b00e-bbde0614aebf` |

---

## 5. Performance Measurements (`-Realtime`)

Matched `-Realtime` runs (`--warmup=45 --samples=180`, 1600×900 Forward+ Vulkan, MSAA 1, sun shadows, diagnostics disabled) on final `elbow60-v4` (Chieftain at 60 Hz + Spine motor, 6 NPCs at staggered 30 Hz) compared against unmodified `af99094` from [DEBUG_DRAW_3D_DIAGNOSTICS_REVIEW.md](DEBUG_DRAW_3D_DIAGNOSTICS_REVIEW.md):

| Scenario | Baseline `af99094` (wall median / p95 / draws) | Final `elbow60-v4` (wall median / p95 / physics median / draws) | Assessment |
|---|---|---|---|
| `custom-600` (r1, r2) | `3.093, 3.205 ms` / `6.925, 6.670 ms` / `645, 642` | `2.667, 3.316 ms` / `6.753, 7.047 ms` / `2.064, 2.001 ms` / `645, 642` | Neutral (identical draws) |
| `custom-1500` (r1, r2) | `4.918, 4.735 ms` / `11.813, 12.237 ms` / `1156, 1158` | `4.658, 4.537 ms` / `12.286, 11.700 ms` / `4.309, 4.562 ms` / `1154, 1156` | Neutral (slightly faster wall median) |
| `custom-3000` (r1, r2) | `4.516, 3.802 ms` / `10.450, 9.525 ms` / `1382, 1356` | `4.063, 4.417 ms` / `10.494, 10.384 ms` / `3.077, 3.275 ms` / `1356, 1379.5` | Neutral (inside baseline spread) |
| `chieftain-melee --k1j` (r1, r2) | `8.328, 5.796 ms` / `13.444, 12.154 ms` / `1196, 1187` | `5.931, 8.582 ms` / `12.505, 13.206 ms` / `4.828, 5.024 ms` / `1194.5, 1196` | Neutral (`0.00 ms` physics delta vs 30 Hz Chieftain) |

Benchmark Case IDs:
- `ar-e60-bench-fp-r1-9397f03f-90a1-4ca9-9056-c2b1491cc16c`, `ar-e60-bench-fp-r2-4a53bec3-0ee7-4b5c-9f10-63aa77d539a9`
- `ar-e60-bench-caps-r1-6f2d8fcb-ba07-4468-a1a3-abea5daf35ba`, `ar-e60-bench-caps-r2-483e4033-0402-45f4-b44d-9cf162493377`

---

## 6. Visual Evidence (Stored Outside Repository)

All before/after screenshots with adult tribesmen at gameplay scale live under `/home/alex/Desktop/cf-lab-59175f992d/active-ragdoll/media/`:

- **K1j Fist & Club side-views (60 Hz + Spine motor + velocity feedforward):** `baseline_01_k1j_fist_side.png` vs `elbow60v4_01_k1j_fist_side.png`; `baseline_02_k1j_club_side.png` vs `elbow60v4_02_k1j_club_side.png`
- **Lateral shove catch-up step:** `proto2_03_lateral_shove.png` / `final_03_lateral_shove.png`
- **Forward fall bracing:** `baseline_04_fall_fwd_mid.png` vs `final_04_fall_fwd_mid.png`
- **Backward fall ukemi breakfall:** `baseline_05_fall_back_mid.png` vs `final_05_fall_back_mid.png`
- **Sideways get-up alignment:** `baseline_06_sideways_getup_blend.png` vs `final_06_sideways_getup_blend.png`
- **Progressive fatal collapse:** `baseline_07_death_collapse_mid.png` vs `final_07_death_collapse_mid.png`

---

## 7. Remaining Gaps & Next-Phase Recommendations

1. **Sideways folded-leg recovery stretch (`6.09 cm` on `UpperLeg.R` at frame 58):** When a fighter lands sideways with one thigh folded sharply across the other, `GetUpFaceUp` pulls the folded leg straight during the 0.25 s blend (well below `BLOW_STRETCH = 14 cm`, 0 blowups). Softening the initial 0.10 s leg linear acceleration ramp when resting leg angle exceeds 60° from target is a clean follow-up polish item.
2. **Knee/elbow hyperextension limits & selective self-collision during falls:** All 11 joints remain symmetric `ConeTwistJoint3D` without self-collision. Testing directional hinge/asymmetric limits on knees/elbows during limp falls only (without altering standing animation fidelity) is a low-priority anatomical polish pass.
3. **Windows runtime & owner hands-on feel:** All measurements here are on Linux Mint 22.3; Windows runtime parity requires Windows execution evidence, and live K1j/fall feel should be confirmed in the owner combat tour (`tools/play_combat.ps1 -CombatDebug`).
4. **Pre-existing single-frame spikes (`58–105 ms` max in `600`-point and first-person runs):** Unchanged by this prototype and remain a separate performance investigation.

---

## 8. Modified Files & Integration Status

All changes were merged onto `overhaul` at **`fddf480`** (together with the Option B rig/fist shaping pass across `physical_fist.gd`, `physical_haft.gd`, `solid_weapon_melee.gd`, `weapon_geometry.gd`, `human_unit.gd`, the 4 Blender rig generators, and 182 rebuilt character GLBs, verified with `1,179` combined checks on `fddf480`):
- `scripts/entities/physical_body.gd` — 60 Hz step, `process_physics_priority = 10`, `dt0 = 1/60` PD gains, and Jolt `Spine` motor for the single Chieftain (6 NPCs remain staggered 30 Hz); `lat_right` target-derived lateral axis, lateral-safe catch-up stepping, velocity-scaled lateral reach cap, faster quiet-time recovery; `apply_arm_ik()` matched to `_pose_arm` with active K1j motor tracking boost.
- `scripts/entities/physical_chieftain.gd` — Spine + Chest K1j co-rotation, live K1j physical arm tracking with exact solved wrist targets and contact-gated 1-step velocity feedforward, and faster `_unstable` decay after counter-impulse arrest.
- `scripts/entities/physical_recovery.gd` — Alive directional fall bracing (`_apply_alive_brace`), progressive leg-first fatal collapse (`_apply_death_slump`, including `Spine` motor release/fade), resting-heading yaw alignment on get-up, and `_goal_rel_fresh` reset at blend entry.
- `scripts/entities/crag_born_trial.gd` — Publishes `last_solid_wrist_world` / `last_solid_wrist_tick` from `_pose_driven_weapon()` for exact hafted-weapon physical wrist tracking.
- `scripts/debug/combat_diagnostics.gd` — Moves `_measure_body()` skeleton alignment check into `_process()` so `align` reads post-`SkeletonModifier3D` rendered bones instead of pre-modifier animation targets.
- `docs/reviews/ACTIVE_RAGDOLL_INVESTIGATION_REVIEW.md` — This review.
