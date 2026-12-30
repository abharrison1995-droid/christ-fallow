# Ash Horn: phase-locked combat motion

**Base:** `bf01ee226b96f1e7bec97918c1e08d9f4fd5f0e2` (qualified art activation).
**Scope:** isolated presentation integration of both already-approved Ash Horn form models. Not a rebalance, global demon AI rollout, or production promotion.

## Animation binding

The existing den controller and BossMechanics retain sole authority for warnings, targeting, cooldowns, phase thresholds, collision, damage, dodge/parry, retry, rewards, and save continuity. A visual sampler takes the existing phase clocks and resolves authored clips from the actual approved scenes. Masked spear/shield arms are fitted to the unchanged live source combat rig on every tick; the first slash drives the body, and its unused second slash is blended to the approved neutral stance instead of falsely indicating a second spear hit. Actual hit timing, including parry/deflection, selects the strike pose; recovery begins from the preceding pose or the strike key. Instant shared moves select the impact pose on entry to recovery; travelling moves advance from tell through travel to the impact key. Interrupted specials without commitment recover toward the tell start. No clip events apply damage.

| Form | Existing gameplay attack | Approved authored clip |
| --- | --- | --- |
| Masked | Vow shockwave | Ultimate_Ash_Eruption |
| Masked | Physical spear thrust | Attack_Slash_Combo (first slash only; actual spear follows the live grip) |
| Masked | Shield bash | Special_Horn_Gore_Lunge |
| Masked | Ranged spear special | Heavy_Magma_Cleave (body only; original projectile and hand pose retained) |
| Masked | Leap special | Special_Horn_Gore_Lunge |
| Ascendant | Ground slam and shockwave | Heavy_Magma_Ground_Slam |
| Ascendant | Charge | Special_Wing_Vortex_Rush |
| Ascendant | Leap slam | Ultimate_Infernal_Dive_Cataclysm |

Idle, stalk, guard, heavy stagger, prowl and lope are routed through the appropriate approved clips. The den's real movement owns horizontal travel and airborne arc: authored pelvis horizontal translation is removed; small vertical body weight shifts are retained, with positive rise limited to 0.24m so leap animation does not add a second jump above the actual trajectory.

The `--legacy-ash-motion` option restores the previous motion on the same activated art; `--legacy-ash-art` continues to restore the previous models and motion. If the new packed scene cannot be found, the original scene retains the original motion path.

## Scope boundaries

Claw-rend, roll, separate double-jump, autonomous evasive repositioning, additional demon attack identities and new damage patterns are not enabled by this pass. They need the subsequent demon combat AI pilot and balancing/telegraph review. The original cinematic transformation, rewards, encounter ownership, approved audio, player physical controls and other bosses stay as they were. No new audio has been introduced. The player continues to use the real physical source for weapon contact; the authored enemy presentation does not impose a scripted arc on player controls.

## Verification

Run the new `scripts/tools/verify_ash_horn_motion.gd` on the native Vulkan runner in isolated application data: stage masked thrust, bash, spear, leap; transform via the existing owner; stage ascendant slam, leap, shockwave, charge and a deliberate missed slam outside the ring. Confirm the approved model, matching clip, no early damage, real impact/hit or escape, root travel, phase clock and one live actor. With `--capture-motion` and an external `--out-dir`, the staged test also generates compact rendered frames and a CSV timeline; it is **not** a genuine uninterrupted player-input playthrough.

Pair with `verify_opening_cavern.gd` (physical guard/parry/dodge, opening route, transition, rewards, saves), `verify_ash_horn_scene.gd` (cinematic/skip/continue/actual approved skins), and `verify_boss_mechanics.gd` (shared systems and other bosses).

### Results (main PC, native Forward+, isolated data)

Runtime commit `5a4637d34985542dbfd0c6a7f5ffb2c5b04718f4`, tree `a7822ddfe47a6ee0545ce551080f59eaff5f5737`. Genuine O0 ancestry passes; no asset bytes changed. The final staged motion run passed 64/64, final Ash Horn scene passed 78/78, and final shared boss mechanics passed 64/64, all with zero runtime errors. The full opening suite passed 367/367 on the immediately preceding visual implementation, before the final masked recovery-entry/scene-fallback refinement; final focused motion and scene tests exercise that refinement. Guarded spear, parry, shield break, dodge/whiff, recovery, retry, defeat and saving passed that full run.

The final staged trace recorded exactly one HP drop for each of eight attacks (7.05/3.05/6.984/12.392 masked, 9.35/10/11.196/9.792 ascendant) and zero drops in the deliberate missed slam. These are measured fixture results, not a claim that animation damage was newly added or that health values are universal. The earlier staged thrust miss at 2.0m exceeded the established test's 1.7m contact stand; use the matched existing fight stand for the intended exposed-hit lane. No damage/collision rules were changed to make the fixture pass.

The 21.17-second review reel is a compact silent montage of rendered gameplay QA frames with attack labels (H.264 Constrained Baseline, 800x480, under 2 MiB). It uses the approved deployed models and actual warning/attack tick, but not human input. Human visual/feel, controller and uninterrupted playthrough remain outstanding.

Same-art rollback (`--legacy-ash-motion`) also passed 78/78, exit 0, no runtime errors. **GO for isolated Ash Horn motion activation** within the qualified candidate. Do not interpret this as approval of extra demon AI attacks or a release/production merge. The actual human campaign playthrough remains pending.
