# Job 27 K1a: physics spike review

**16 December 2026.** K1a is the throwaway physics spike for [physical combat](../design/PHYSICAL_COMBAT.md). It runs on Godot 4.8 ([Job 37](JOB_37_GODOT_48_REVIEW.md), `2dfa30c`). **Status: K1a COMPLETE — all 7 steps approved and committed on `k1a-trial`** (`84a059d` aim control, `d3eca34` step 4 two-hand grip, `b0d040a` step 5 keep-out + self-collision, `addde38` step 6 CoM walking, `efcfe7d` step 7 stance push, catch-up steps, balance falls & cave cost). Ready to move into **K1b** on `overhaul` once `velocity_steps=30` is confirmed.

## Where the work is

- **Worktree:** `C:\Users\Typhoon v1\Desktop\christ-fallow-k1a`, branch `k1a-trial` at `efcfe7d` (clean working tree; WIP spike, not for `overhaul`). Its five files exist only on `k1a-trial`:
  - `scripts/entities/physical_body.gd` builds the 16-body tier-A body: muscles, motors, balance, whole-arm aim solver, reachable fixed two-hand grip, CoM locomotion, stance push, capture-point catch-up steps, balance-loss falls, strikes and knockdowns.
  - `scripts/entities/physical_body_pose.gd` is the SkeletonModifier3D that reads the animated pose and writes back the physical one.
  - `scripts/tools/k1a_trial.gd` runs the scripted trial (all 12 scenarios including `walk`, `balance`, `aim`, `grip`, `selfcol`, and `fighters` in both camp 0 and Waking Hollow cave).
  - `scripts/tools/k1a_motor_probe.gd` and `scripts/tools/k1a_probe.gd` are throwaway probes; delete them before any commit meant for `overhaul`.
- **Run tools,** kept in the main checkout's untracked `scratch/k1a-review/tools/`:
  - `k1a_runs.ps1 -Runs "<id>:<jolt|godot>:<camp|cave>[:<scenarios>[:<debug flags>]]" [-Settings @('jolt_physics_3d/simulation/velocity_steps=30')] [-Movie]`. It writes a temporary `override.cfg` for Jolt and calls run-case. Separate scenarios and flags with commas: `walk,stand,wall,balance,arm,aim,grip,selfcol,swing,club,knock,fighters`.
  - `k1a_cut.py <raw.avi> <console.log> <out dir>` cuts a `-Movie` run into animated WebP clips and posters at the trial's `CLIP START/END` frames. Godot's MJPEG frames are `00db` chunks.
- **Debug flags** (`--k1-debug=`): `aim_tip` (default — mouse aims the striking point directly), `aim_trail` (mouse moves the hand; weapon trails its motion like Half Sword), `aim_key` (mouse moves the hand; hold `R` to turn the weapon), `club_upright` (opts out of the default `-0.48 rad` forward pitch on the war club in `Hand.R`), `walk_body` / `walk_capsule` / `walk_legacy` (selects body-leading CoM, capsule-leading CoM, or legacy hips-tow walking), `nobalance` (step 7 opt-out), `nokeepout` / `noselfcol` (step 5 opt-outs), `nomotors` (the old script PD arm), `nolead` (no torso lead), `leadmax<rad>`, `strikes` (prints every strike), and the older `pin`, `flip`, `gconly` and `nogc`.
- **Hands-on:** add `--play` to the trial for live control (`F6` cycles `aim_tip` / `aim_trail` / `aim_key`; hold `R` to turn the weapon in `aim_key`).
- **Notes and clips:** `scratch/k1a-review/` has `K1A_RESULTS.md`, the research prompt, the prototype zip sent to the two research agents, the step 3 clips in `step3/`, aim-control clips in `aim/`, step 4 two-hand grip clips in `step4/`, step 5 keep-out & self-collision clips in `step5/`, step 6 side-by-side walking clips in `step6/`, and step 7 stance-push, catch-up-step, balance-fall, and Waking Hollow cave clips in `step7/`.

## Owner decisions, 16 Dec

- **Engine: Jolt.** It replaces Godot Physics for K1. K1a ran both: equal cost, and Jolt had no blow-ups among six fighters where Godot Physics had one.
- **Notes on the first clips:**
  - The walk looks towed: the head and arms flap back as he moves.
  - The arms look loose and weightless, and pass through his own body.
  - The owner wants Half Sword's sense of limb weight.
- **Knockdown rule:** an impact of 19.8 or more knocks a tribesman down whatever his stamina. Later, some weapons may stun more for more stamina. The threshold may become a share of the victim's maximum HP.
- **Plan:** the owner approved a seven-step plan built from two outside research reports:
  1. Hit detection and test gates.
  2. A Jolt arm motor spike.
  3. Arm weight.
  4. A reachable fixed two-hand grip.
  5. Aim keep-out, then selective self-collision.
  6. A walk driven by the centre of mass. Test the capsule leading against the body leading and recommend one; the owner is undecided.
  7. Stance push, catch-up steps, falls from lost balance, and the cave's cost.

## Steps 1–3

- **Step 1:** only the weapon hand sweeps its haft. In the six-fighter audit, 78 hits came by direct contact, 1 by sweep and none from the wrong hand. A teleport no longer counts as a swing.
- **Step 2:** Jolt's `Generic6DOFJoint3D` angular motors now drive the shoulder, elbow and wrist. The `ConeTwistJoint3D` stays for the limits. Each tick the script sets the joint speed and the force cap. Facts the next agent needs:
  - The target speed is in the child body's joint frame (the joint basis is the identity, and the child basis is stored at build), with sign −1.
  - The motors need `physics/jolt_physics_3d/simulation/velocity_steps=30` (the default is 10). With 10 the three arm joints fight under a heavy club: 22° sag against 0.8°. The 30 steps are only in the run's `override.cfg` so far; `project.godot` needs the owner's go.
  - Speed asked per radian of error: upper arm 5.5, forearm 6.5, hand 8 per second. Speed is also capped by what the joint can brake in time.
  - Cost in the six-fighter scene: frame p50 33 ms at 30 steps against 33 ms at 10, within noise.

  One-arm probe, motors against today's script PD and hand drive:

  | | Motors, club | Script PD, club | Motors, spear | Script PD, spear |
  |---|---|---|---|---|
  | Sag while held | 0.8° | 24.7° | 3.2° | 22.4° |
  | Lag behind a 40-tick sweep | 8.5° | 47° | 7.1° | 69° |
  | Shove: peak / ticks to recover | 4.3° / 3 | 44° / never | 9.0° / 6 | 104° / never |

- **Step 3, arm weight:**
  - Speed caps by weapon: spear 12, war club 9, wooden club 10, bare hand 13 rad/s; the wrist 15.
  - The torso leads the swing.
  - Wrist strength raised from 70 to 130 N·m.
  - The hand's pull towards its aim drops from 380 to 90 N.
  - A stale hand speed is cleared after a teleport.

  Results from the trial's `arm` scenario:

  | | Spear, motors | Spear, today | Club, motors | Club, today |
  |---|---|---|---|---|
  | Haft off its aim while held (mean / max) | 5° / 6° | 38° / 52° | 4° / 6° | 52° / 65° |
  | Hand wobble while held | 0.17 rad/s | 1.9 rad/s | 0.18 rad/s | 3.0 rad/s |
  | Four shoves on the weapon: recovered | 4/4, ≤ 20 ticks | 0/4 | 4/4, ≤ 34 ticks | 0/4 |
  | Four 75° aim jumps: recovered | 4/4, ≤ 33 ticks | 1/4 | 4/4, ≤ 40 ticks | 0/4 |
  | Peak shoulder speed, against the cap | 13.4 against 12 | 16.5 | 10.1 against 9 | 20.8 |

  - **Two goal fixes made the shoves and jumps recover:**
    - Arm goals are clamped inside each joint's range, at 95% of it, so a motor never pushes against a stop.
    - The forearm's goal is built from the upper arm's goal and keeps the animation's elbow twist. It had been asked to twist 60–130° past its range.
  - **Torso lead:** even with no lead the swing twists the chest 28–43° against the hips. The lead cap is 0.3 rad (the chest peaks at 39–55°); 0.6 gave 54–64°.
  - **Full trial with motors:** 0 failures. Six fighters: 71 hits and 4 knockdowns, against 12 hits and 2 knockdowns with the old arm.
  - **Flaky checks:** the kick passes about two runs in three, with or without motors. The two-hand grip check fails some runs, which is step 4's job.

## Owner verdict on step 3: no control over the aim

On the step 3 clips the owner said it still doesn't look as if the player controls where the weapon is aimed. The measurements show why. **The arm now reaches its goal; the goal itself is wrong.** The hand sits 1–2 cm and the haft 4–6° from where they are asked to be, but the mouse does not set where the weapon goes.

How the aim works today (`physical_body.gd`: `arm_press`, `arm_move` and `_arm_goal`):

1. **The mouse moves a hand point, not the weapon.**
   - Holding a button and moving the mouse turns a yaw and a pitch at 0.0065 rad per pixel.
   - These place the hand on a sphere around the shoulder at 0.78 of arm reach (0.99 while T is held).
   - The sphere turns with the body's heading (`body_yaw`), not the camera. Seen from the third-person camera, a sideways mouse move doesn't move the weapon sideways on screen.
2. **Nothing aims the weapon itself.**
   - The wrist keeps the animation's hand pose against the forearm, so the war club stands nearly upright.
   - The club's head, about 0.6 m beyond the hand, goes wherever that wrist pose points.
   - The test's level swing at chest height passes 1.1–1.2 m above the hips, over the tribesman's head, and hits 1 time in 3. The old sagging arm only connected because the club drooped about 50° into him.
3. **Each press resets the aim.** The first press of RMB sets yaw 0.2 and pitch 0.35, so the weapon jumps to a fixed guard instead of starting where it is.
4. **There's no marker.** Nothing on screen shows where the hand or the weapon is being sent.
5. **The aim moves under the player.**
   - The torso lead turns the chest, which carries the shoulder and with it the whole aim sphere.
   - Yaw is clamped at ±1.9 rad and pitch at −1.3 to 1.45, so mouse travel past a clamp does nothing.
6. **Tried and removed:** turning the haft to point out along the arm, using the wrist alone.
   - The wrist's range (70° swing, 60° twist) can't reach that.
   - The goal fought the clamp: the haft sat 17–19° off, shoves stopped recovering and swings flew wild.
   - A person turns a club with the forearm's twist and the shoulder's rotation as well as the wrist, so the weapon's direction has to be solved over the whole arm.

## Aim control prototype (16 Dec)

Motors and joint limits were kept untouched; only how player input becomes the arm's goals changed (`physical_body.gd`: `arm_press`, `arm_move`, `_aim_basis`, `_aim_origin`, `_seed_aim_from_current`, `_arm_goal`, `_solve_arm_analytical`, `_apply_club_forward_tilt`):

1. **Camera-frame aim:** mouse X/Y drives azimuth and elevation in the active third-person camera's basis (`0.0055 rad/px`, clamped at `±1.25 rad` yaw and `−0.85..+0.95 rad` pitch). Moving the mouse right moves the striking point right on screen; moving it up moves it up.
2. **Start from current & persist:** first RMB press seeds aim angles from the weapon's live world position instead of resetting to `(0.2, 0.35)`. Releasing and re-pressing RMB preserves the last aim.
3. **Torso-lead-decoupled aim center:** `_compute_goals()` updates `goals[Chest]` and `goals[Spine]` before `_arm_goal()`, while `_aim_origin()` stays anchored to the un-twisted Hips target plus shoulder height. Torso lead turns the chest into swings without dragging the aim target (`marker_drift 10–22 mm`, purely breathing/root sway).
4. **Single-pass whole-arm solver:** places the hand at `0.74 × arm_reach` (`0.90` on thrust) via smooth two-bone IK with an outward-and-slightly-down elbow pole anchored to the planned shoulder pivot on `goals[Chest]` (zero dynamic recoil feedback). Weapon direction is distributed continuously across shoulder axial twist, forearm pronation/supination (`±62°`) and wrist swing/twist, each clamped inside 95% of its `ConeTwistJoint3D` range. A small open-loop downward pitch trim (`0.17` spear / `0.13` club × `cos²`) cancels the steady-state backward chest lean caused by holding a 1.6–2.4 kg weapon horizontally.
5. **Visible aim marker & third-person framing:** `k1a_trial.gd` renders a gold crosshair reticle at `aim_marker_world(1)`, a translucent 3D gold bead in the world, a cyan dot at `weapon_tip_world()`, a hand ring in hand-driven modes, and a square-trace trail from an over-the-right-shoulder third-person camera with an adult tribesman at gameplay scale in view.
6. **Three mouse-control variants + forward club rest:**
   - **Variant A (`aim_tip`, default):** mouse aims the weapon's striking point (spear tip / club head) directly; the whole arm solves to put the tip on the gold reticle.
   - **Variant B (`aim_trail`):** mouse moves the hand; the weapon trails behind hand velocity in the swing plane (Half Sword style) and relaxes to its rest angle when held still.
   - **Variant C (`aim_key`):** mouse moves the hand; holding `R` parks the hand and turns the weapon's direction independently.
   - **`club_fwd`:** tilts the War Club `-0.48 rad` forward in `Hand.R` (neutral shaft-to-forearm angle drops from `65.5°` upright to `~38°` forward).

### Measured comparison (Jolt, `velocity_steps=30`)

All runs below used the same solver and third-person camera. `tip_hold` is mean distance from striking point to the gold marker over 50 held frames; `sweep_end` is immediately after each 26-frame square edge; `corner` is after 30 frames of corner settle; `screen` is screen-space direction agreement across Right/Up/Left/Down and mean cosine alignment; `hit rate` is across slow (40f), brisk (16f) and full (7f) sweeps.

| Variant | Weapon | `start_err` | `tip_hold` (mean / max) | `sweep_end` (mean) | `corner` (mean) | Screen agree (cos) | 3-speed hit rate | Arm weight (hold / shoves / jumps) |
|---|---|---:|---:|---:|---:|---:|---:|---|
| Baseline (step 3) | Spear | — | — | — | — | — | 3/3 | 2.0 cm · 4/4 (20) · 4/4 (33) |
| Baseline (step 3) | Club (upright) | — | — | — | — | — | **1/3** | 1.1 cm · 4/4 (34) · 4/4 (40) |
| **A: `aim_tip` (default)** | Spear | 2.6 cm | **6.0 / 10.7 cm** | **20.9 cm** | **13.9 cm** | **4/4 (0.99)** | **3/3** | 2.2 cm · 4/4 (22) · 4/4 (32) |
| **A: `aim_tip` (default)** | Club (upright) | 13.5 cm | **5.9 / 11.2 cm** | **21.7 cm** | **7.5 cm** | **4/4 (1.00)** | **3/3** | 2.0 cm · 4/4 (26) · 4/4 (33) |
| **A: `aim_tip` + `club_fwd`** | Club (forward) | **1.0 cm** | **6.4 / 10.4 cm** | **21.6 cm** | **7.6 cm** | **4/4 (1.00)** | **3/3** | 2.0 cm · 4/4 (26) · 4/4 (33) |
| **B: `aim_trail`** | Spear | 2.8 cm | 11.6 / 17.1 cm | 52.9 cm | 18.9 cm | 4/4 (0.98) | **3/3** | 2.0 cm · 4/4 (21) · 4/4 (45) |
| **B: `aim_trail`** | Club (upright) | 13.3 cm | 98.8 / 101.6 cm | 81.3 cm | 98.1 cm | 4/4 (0.97) | **3/3** | 1.7 cm · 4/4 (27) · 4/4 (26) |
| **B: `aim_trail` + `club_fwd`** | Club (forward) | **0.8 cm** | **10.6 / 16.1 cm** | 50.3 cm | **11.6 cm** | **4/4 (1.00)** | 2/3 (1/3 mov) | 2.0 cm · 4/4 (26) · 3/4 (1 at 8 cm) |
| **C: `aim_key`** | Spear | 19.1 cm | **5.5 / 8.3 cm** | 69.5 cm | 15.6 cm | 4/4 (0.95) | **3/3** | 2.1 cm · 4/4 (22) · 3/4 (chest 8°) |
| **C: `aim_key`** | Club (upright) | 20.3 cm | **3.4 / 8.8 cm** | 30.0 cm | 13.3 cm | 4/4 (0.87) | 2/3 (3/3 mov) | 2.0 cm · 4/4 (26) · 4/4 (37) |
| **C: `aim_key` + `club_fwd`** | Club (forward) | 18.8 cm | **3.5 / 8.9 cm** | 37.8 cm | 13.7 cm | 4/4 (0.89) | 2/3 | 2.0 cm · 4/4 (26) · 4/4 (39) |

- **Full 9-scenario Jolt trial with approved defaults (`k1aim-final-1`, `aim_tip` + `club_fwd=true`, `velocity_steps=30`):** **0 failures** across all scenarios (`walk`, `stand`, `wall`, `arm`, `aim`, `swing`, `club`, `knock`, `fighters`, `hit-audit`). Club aim: `start_err 0.3 cm`, `tip_hold 6.2 cm`, `tip_corner 7.8 cm`, `screen 4/4 (0.99)`, `hit-rate 3/3` (`7.0 / 9.5 / 13.9`).
- **Six-fighter cost (`fighters-6`, 7 bodies, `k1aim-final-1`):** `frame_p50 38.57 ms`, `phys_worst_med 15.22 ms`, `script_us_total 1627 µs`, `script_us_per_body 232 µs`, `resets 0`, `70 hits / 4 knockdowns` — within noise of the step 3 baseline (`37.3–37.8 ms`, `13.51–15.75 ms`, `1428–1549 µs`, `204–221 µs/body`, `69–71 hits / 4 knockdowns`).
- **Third-person review clips** (`scratch/k1a-review/aim/`, each with `jolt-aim-spear`, `jolt-aim-club`, `jolt-spear-swings`, `jolt-club-swings` `.webp` + `-poster.jpg`):
  - `var-a/` (`k1aim-mov-a`, `aim_tip`), `var-b/` (`k1aim-mov-b`, `aim_trail`), `var-c/` (`k1aim-mov-c`, `aim_key`), `var-a-club-fwd/` (`k1aim-mov-af`, `aim_tip,club_fwd`), `var-b-club-fwd/` (`k1aim-mov-bf`, `aim_trail,club_fwd`).

### Decision (16 Dec)

- **Owner approved Variant A (`aim_tip`) + `club_fwd` in camera frame.** Both are now the defaults on `k1a-trial` (`84a059d`, with `club_upright` to opt out):
  - It is the only variant where the weapon's striking point sits reliably on the player's marker while held (`6 cm`), traces a clean square (`7.8 cm` club / `13.9 cm` spear corners, `0.99` screen cosine), passes every arm-weight disturbance check (`4/4` shoves and `4/4` jumps for both weapons), and connects **3/3** across slow, brisk and full swings for both spear and war club (up from 1/3 on the war club).
  - `club_fwd` eliminates the awkward upright club start (`start_err` drops from `13.5 cm` to `0.3–1.0 cm` in Variant A, and `tip_hold` drops 9× from `98.8 cm` to `10.6 cm` in Variant B) while keeping level chest-height swings with clean rising impacts (`7.0 / 9.5 / 13.9`).
  - Variant B (`aim_trail`) gives a noticeable Half Sword trailing whip on full-speed swings, but the lag (`50–81 cm` at sweep end) makes slow/brisk sweeps overshoot or rise over the target (`1/3–2/3` on `club_fwd`) and leaves an upright club standing `~99 cm` above the reticle at rest.
  - Variant C (`aim_key`) holds tightly when stationary (`3.4–5.5 cm`), but locking the weapon angle during hand sweeps causes large mid-sweep lag (`30–70 cm`) and requires holding a second key (`R`) mid-fight just to angle a strike.
- **Owner weapon note (16 Dec, Stone Spear):** the test Stone Spear (`2.03 m`, `1.29 m` past `Hand.R`) feels too long for one-handed use and currently mostly smacks/sweeps instead of thrusting cleanly. Follow up in K1b / K1f / Job 31 (`weapon_geometry.gd` and spear handling): consider shortening the one-handed spear (or separating short one-handed spear vs two-handed long spear), adjusting the grip point along the haft, and making thrusts/stabs easier and more natural to execute.
- **Owner enemy AI combat note (16 Dec):** in addition to physicalising NPC bodies in K1c, the owner wants enemy tribesmen's melee attacks upgraded for physical combat — multi-angle attacks, weapon-specific strikes (spear thrusts vs club overhead/side strikes), active directional blocking/parrying against the Chieftain's weapon, and reactive spacing/feints.

## Step 4: reachable fixed two-hand grip (16 Dec)

Before step 4, `_second_grip_world()` re-projected the left shoulder onto the shaft every tick (sliding along the haft) and `_take_grip()` snapped `PinJoint3D` as soon as `Hand.L` got within `15 cm`, welding the hand `13 cm` off the haft and drifting to `21.3 cm` (`grip-held max_gap`) during sweeps.

### What changed (`physical_body.gd` & `k1a_trial.gd`)

1. **Fixed local haft grip (`second_grip_local`):** computed once in `build()` right on the weapon shaft centerline — `+18 cm` ahead of `Hand.R` for Stone Spear (rear right hand, forward left guide hand) and `-18 cm` behind `Hand.R` for War Club (upper right hand, lower pommel left hand).
2. **Two-sphere reachability projection (`_clamp_two_hand_target`):** whenever both mouse buttons are held, `Hand.R`'s target is projected into the intersection of both arms' comfortable reach spheres (`80%` of arm reach, `~43 cm`, leaving margin for physical chest lean), and two-handed spear guard pulls the rear right hand back (`0.40` standoff, `0.64` on thrust) so the forward left hand stays comfortably inside reach across every aim angle and sweep.
3. **Tight snap and cooperative closed-loop drive:** `Hand.L` approaches the live fixed haft point with `140 N` assist until within `3.2 cm` (`GRIP_SNAP_DIST`), then latches `PinJoint3D`. Once latched, `Hand.L`'s shoulder/elbow IK tracks `Hand.R`'s **planned** future grip point (`hand_aim[1] + goals[Hand.R] * second_grip_local`) in unison so the two arms pull together instead of fighting, `Hand.L`'s separate Cartesian pull turns off, and `Hand.L`'s wrist torque softens to `0.35×` so it never torques against the haft.
4. **Hard gate and new `grip` scenario:** `grip-held` in `_arm_moves` is now gated at `<= 5 cm`, and a new `grip` scenario exercises both Stone Spear and War Club across acquisition (`<= 45` ticks), full right/left/up/down sweeps + `[T]` thrust, clean release & re-grip, screen-space agreement (`4/4`), and live brisk + full two-handed strikes against the adult tribesman.

### Step 4 results (Jolt, `velocity_steps=30`)

| Check / Metric | Before Step 4 (`k1aim-final-1`) | After Step 4 (`k1s4-3` / `k1s4-full-2`) | Gate |
|---|---:|---:|---|
| `_arm_moves` `grip-held max_gap` (spear) | `21.3 cm` | **`2.3–3.2 cm`** (snap `2.1–3.1 cm`) | `<= 5.0 cm` (**PASS**) |
| `two-hand-spear` take / re-grip ticks | — | **27–28f / 33–34f** (`released=true`) | `<= 45f` (**PASS**) |
| `two-hand-spear` max gap (sweeps+thrust / combat) | — | **`3.2–3.4 cm` / `3.3–3.5 cm`** (`held_all=true`) | `<= 5.0 cm` (**PASS**) |
| `two-hand-spear` screen agree / tip hold / hits | — | **`4/4` · `9.8–11.9 cm` · `2–3` hits (up to `8.1`)** | `4/4`, `>= 1` (**PASS**) |
| `two-hand-club` take / re-grip ticks | — | **30–31f / 26f** (`released=true`) | `<= 45f` (**PASS**) |
| `two-hand-club` max gap (sweeps+thrust / combat) | — | **`3.2 cm` / `4.0–4.1 cm`** (`held_all=true`) | `<= 5.0 cm` (**PASS**) |
| `two-hand-club` screen agree / tip hold / hits | — | **`4/4` · `14.4–14.7 cm` · `4` hits (up to `13.7`)** | `4/4`, `>= 1` (**PASS**) |
| Six-fighter cost (`fighters-6`, 7 bodies) | `38.57 ms` · `232 µs/body` · `70 hits / 4 downs` | **`37.15 ms` · `213 µs/body` · `77 hits / 4 downs` · `0` resets** | within noise (**PASS**) |

- `k1s4-3` and `k1s4-mov-1` (`grip,swing`): **0 failures**.
- `k1s4-full-2` (all 10 scenarios): every aim, arm-weight, wall, two-hand grip, swing, knockdown, and audit check passed (`kick` hit its known ~2/3 flake once at `0.23 m`; passed at `0.11 m` in `k1s4-3` and `k1s4-mov-1`).
- **Step 4 third-person clips** (`scratch/k1a-review/step4/`, `k1s4-mov-1`, emerald ring marks the fixed haft grip point): `jolt-grip-spear.webp`, `jolt-grip-club.webp`, `jolt-arms.webp`, `jolt-spear-swings.webp` (+ `-poster.jpg`).
- **Owner verdict on Step 4 (16 Dec):** approved and committed on `k1a-trial` (`d3eca34`): *"its great and a lot better. only the spear handle goes through our body."*

## Step 5: aim keep-out and selective self-collision (16 Dec)

Directly addresses the Step 4 feedback (the `0.744 m` rear spear handle passing through the Chieftain's torso) and forearm/hand self-clipping during cross-body reaches and impacts.

### What changed (`physical_body.gd` & `k1a_trial.gd`)

1. **Torso and rear-butt aim keep-out (`_keep_out_torso`, opt out with `--k1-debug=nokeepout`):**
   - Projects `Hand.R` (and `Hand.L` when two-handed) into the shoulder reach sphere(s), then pushes both hands and the **entire weapon shaft segment** (`[Hand.R - want_dir * weapon_butt_len, Hand.R + want_dir * tip_dist]`) clear of both the trunk+head capsule (`KEEPOUT_HAND_RADIUS = 0.215`, `KEEPOUT_HAFT_RADIUS = 0.215`) and a rotated back-pelt clearance pillar (`16 cm` behind the rotated chest, `25.5 cm` for long-butt spears, `21 cm` for clubs).
   - Two-handed War Club (`second_grip_offset < 0`) pushes forward-and-outward in front of the chest (`standoff = 0.80`) so `Hand.L` always clears the front of the chest; one-handed `aim_tip` re-aims `want_dir` onto the un-shifted gold reticle after shifting and runs a second keep-out verification pass so re-aiming never pivots a long spear butt back into the torso/back-pelt.
   - Two-handed Stone Spear (`second_grip_offset = +0.16`) pivots hips (`0.42×`), spine (`0.72×`), and chest (`1.0×`) into right/left wind-ups (`lead_goal = clampf(-yaw * 0.65 - 0.16, -0.58, 0.35)`) while pushing continuously along an outward-right/forward normal in the rotated chest frame (`body_yaw + torso_lead`), keeping the rear spear butt outside the rotated right ribs and back-pelt without any discontinuity or back-crossing.
   - **Forward cross-body elbow pole (`_solve_arm_analytical`):** swings the elbow pole forward around the chest (`pole_z = 0.35 - 0.95 * cross_w`) whenever an arm reaches across the body, preventing `LowerArm.L` from slicing through `Chest`.
2. **Selective non-adjacent self-collision (opt out with `--k1-debug=noselfcol`):**
   - Drops collision exceptions between distal arm parts (`LowerArm.L`, `LowerArm.R`, `Hand.L`, `Hand.R` — which carries the solid weapon capsule) and trunk/head (`Hips`, `Spine`, `Chest`, `Head`), while keeping all adjacent joint pairs and hand-to-hand pairs excepted.
   - Gives distal arm parts low friction (`0.2`) and `continuous_cd = true` so self-contacts glide smoothly off the torso without snagging or tunneling. `Striker._integrate_forces` / `_sweep_shaft` already exclude `owner_body`, so self-contacts never score self-hits.
3. **Self-penetration metrics and new `selfcol` torture scenario (`measure_self_penetration`, `_self_collision_test`):**
   - Measures exact physical capsule-capsule penetration for distal arms and the held weapon shaft against `Hips`, `Spine`, `Chest`, `Head`, and the actual physical rotated back-pelt zone.
   - Hard gates: `<= 25 mm` on `aim-spear`, `aim-club`, `grip-spear`, and `grip-club`; `<= 35 mm` on the dedicated `selfcol` scenario (1H spear wide sweeps with mass-scaled inward chest shoves, 2H spear wide right/left sweeps, and LMB left-arm inward chest shove).

### Step 5 results (Jolt, `velocity_steps=30`)

Apples-to-apples comparison under the same `measure_self_penetration()` (including the rotated back-pelt zone): `k1s5-base-2` (`nokeepout,noselfcol`) vs `k1s5-full-2` (full 11-scenario suite, **0 failures**).

| Scenario | Arm max pen (before -> after) | Haft max pen (before -> after) | Haft ticks > 10 mm (before -> after) | Gate |
|---|---:|---:|---:|---|
| `aim-spear` (1H square) | `0.0 -> 0.0 mm` | `114.8 -> 0.0 mm` | `169/224 -> 0/224` | `<= 25 mm` (**PASS**) |
| `aim-club` (1H square) | `0.0 -> 0.0 mm` | `164.9 -> 0.0 mm` | `122/224 -> 0/224` | `<= 25 mm` (**PASS**) |
| `grip-spear` (2H sweeps + thrust) | `88.0 -> 0.0 mm` | `157.7 -> 3.0 mm` | `280/280 -> 0/280` | `<= 25 mm` (**PASS**) |
| `grip-club` (2H sweeps + thrust) | `61.1 -> 0.0 mm` | `115.9 -> 0.0 mm` | `250/280 -> 0/280` | `<= 25 mm` (**PASS**) |
| `selfcol-spear` (shoves + 2H) | `140.6 -> 0.0 mm` | `159.7 -> 19.4 mm` | `316/349 -> 12/351` | `<= 35 mm` (**PASS**) |

- **Full 11-scenario Jolt suite (`k1s5-full-2`, `velocity_steps=30`):** **0 failures** across all 11 scenarios (`walk`, `stand`, `wall`, `arm`, `aim`, `grip`, `selfcol`, `swing`, `club`, `knock`, `fighters`, `hit-audit`).
  - Aim & swings preserved: `aim-spear` `tip_hold 5.1 cm / corner 12.3 cm / 4/4 (1.00)`, `aim-club` `tip_hold 4.0 cm / corner 7.0 cm / 4/4 (1.00)`, `hit-rate-spear 3/3` (up to `15.2`), `hit-rate-club 3/3` (up to `9.7`), `arm-weight` shoves `4/4` and jumps `4/4` for both weapons.
  - Two-hand grips preserved: `grip-held 2.8 cm`, `two-hand-spear` `take 28f / regrip 28f / max gap 3.6 cm / 4/4 / 4 hits`, `two-hand-club` `take 38f / regrip 36f / max gap 3.1 cm / 4/4 / 3 hits`, `kick` PASS.
  - **Six-fighter cost (`fighters-6`, 7 bodies, selective self-collision active on all 7):** `frame_p50 35.92 ms`, `frame_p95 41.40 ms`, `phys_worst_med 12.90 ms`, `script_us_total 1505 µs`, `script_us_per_body 215 µs`, `window_stretch 0.0293`, `resets 0`, `56 hits / 4 knockdowns` — zero measurable cost increase over Step 4 (`37.15 ms`, `213 µs/body`).
- **Step 5 third-person clips** (`scratch/k1a-review/step5/`, `k1s5-mov-2`, `0 failures`): `jolt-selfcol-spear.webp`, `jolt-grip-spear.webp`, `jolt-grip-club.webp`, `jolt-spear-swings.webp`, `jolt-club-swings.webp`, `jolt-arms.webp` (+ `-poster.jpg`). Note on visual reading of `jolt-grip-spear.webp`: on the wide right two-hand sweep, the Chieftain twists his chest `~38°` right and holds the `0.744 m` rear spear butt `~3–6 cm` clear in open air outside his rotated right ribs and behind his back-pelt (`haft_pen = 3.0 mm`); from the over-the-right-shoulder camera, that protruding tail still passes across the back silhouette in foreground air (which will shorten further when the Stone Spear's 1H/2H length and grip are revisited in K1b/K1f).
- **Owner verdict on Step 5 (16 Dec):** approved ("approved i like it") and committed on `k1a-trial` (`b0d040a`).

## Step 6: centre-of-mass-driven walking — capsule-leading vs. body-leading (16 Dec)

Before step 6, `_apply_root()` yanked only `Hips` (`parts[0]`) with up to `40 m/s²` (`~2,400 N`) toward a movement capsule that jumped instantaneously from `0 → 6.2 m/s`. That caused pelvis-tow whiplash on start: the head whipped at `11.9 rad/s`, the trunk snapped backward (`-3.5°`) and then folded forward into a `55.8°` stoop while lagging `63 cm` behind the capsule, and 90° turns flung the torso sideways at `32.4°`.

### What changed (`physical_body.gd` & `k1a_trial.gd`)

1. **Whole-body Centre of Mass propulsion (`_apply_root_com`, opt out with `--k1-debug=walk_legacy`):**
   - Computes true core-body CoM position & velocity (all 16 parts while walking; excludes mouse-aimed arm+weapon while aiming so raising a `2.4 kg` war club never drags the pelvis backward, with a `_last_core_mask` guard to avoid one-tick velocity spikes when toggling aim).
   - Blends smoothly (`loco_blend`) from Step 5 hips-anchored standing combat (`loco_blend = 0`, zero disturbance to standing aim/grip/club checks) to mass-proportional whole-body horizontal propulsion as soon as locomotion starts (`loco_blend = 1` on tick 0): trunk and legs carry `1.05×` mass share, head and relaxed arms carry `0.85×` (subtle organic inertia with zero backward flapping), and mouse-aimed arms stay `0.0×` (pure weapon inertia).
   - **Acceleration lean & turn banking (`_compute_goals`):** smoothed horizontal CoM acceleration pitches `Spine`/`Chest` forward into starts (`+0.24 rad` max) and banks inward into turns (`±0.17 rad` max), while `Head` counter-pitches to stay level on the horizon and the chest-over-hips balance couple tracks `hips.global_position + chest_rel + lean_shift` so it assists lean-in instead of fighting it.
   - **Hip-anchored, ground-aware foot drive (`_apply_drives`):** anchors horizontal foot targets under the physical hips (keeping ground height from `targets[foot]`) so trailing behind a fast capsule never yanks the feet into the air ("water-skiing"), and softens foot haul (`0.35×`) while planted so real ground friction anchors stance before driving crisply (`1.0×`) during swing.
2. **Two locomotion architectures built behind flags for side-by-side review:**
   - **Variant 1 — Capsule-Leading CoM (`--k1-debug=walk_capsule`):** the `CharacterBody3D` capsule leads unconditionally; `PhysicalBody` drives the core CoM (`COM_ACCEL_CAPSULE = 34 m/s²`) mass-proportionally to follow it.
   - **Variant 2 — Body-Leading CoM (`--k1-debug=walk_body`, default for `is_chieftain`; NPCs default to `capsule_com`):** `PhysicalBody` reads desired velocity from `PlayerController`'s ground-clipped step, ramps smoothly at human acceleration/braking (`20 / 34 m/s²`), drives the physical CoM directly, and syncs the `CharacterBody3D` capsule underneath the predicted next-tick CoM through `move_on_ground()` / `move_and_slide()` (preserving `PlayerController`'s own velocity so external shoves never feed back into input, with a 4-tick `_teleport_grace` window for external teleports).
3. **New walk-quality metrics, checks & `walk_cmp` comparison (`measure_walk_state`, `_walk_course`, `_walk_compare`):**
   - Exercises identical start (`0 → 6.2 m/s`), cruise, mid-walk `2.6 m/s` lateral shove, 90° left turn, braking stop, and solid wall bump (`K1Wall`) across `legacy`, `capsule_com`, and `body_lead` side by side with a carried adult tribesman at gameplay scale.
   - Hard gates: no backward torso whip or deep stoop (`-6°..+24°`), controlled head flutter (`mean <= 3.5`, `max <= 8.5 rad/s`), mid-walk lateral shove recovery (`stretch < 0.08`, `0` resets), solid wall stop (`clip <= 12 cm`, `0` resets), and standing idle drift (`<= 20 mm`).

### Side-by-side results (Jolt, `velocity_steps=30`, `k1s6-mov-2`)

| Metric | Legacy (hips tow) | Variant 1: `capsule_com` | Variant 2: `body_lead` | Gate |
|---|---:|---:|---:|---|
| Standing idle drift | 5.0 mm | 2.7 mm | **2.4 mm** | `<= 20 mm` (**PASS**) |
| Start lag max (`0 → 6.2 m/s`) | 63.4 cm | 64.3 cm | **0.9 cm (9 mm)** | — |
| Cruise lag mean / 90° turn lag max | 3.2 / 30.6 cm | 2.3 / 19.1 cm | **0.4 / 0.7 cm** | — |
| Start trunk pitch (`min → max`, world) | `-3.5° → +55.8°` | **`+7.3° → +19.2°`** | **`+7.5° → +20.3°`** | `-6°..+24°` (**PASS**) |
| Head flutter (`mean / max`, rad/s) | 2.42 / **11.92** | 0.92 / **3.02** | **0.68 / 2.77** | `<= 3.5 / 8.5` (**PASS**) |
| Arm flutter (`mean / max`, rad/s) | 0.22 / 0.64 | 0.32 / 1.25 | **0.24 / 0.90** | — |
| 90° left turn inward bank | 32.4° (thrown) | **5.1°** | **4.8°** | — |
| Braking stop overshoot / max pitch | 0.99 m / 13.9° | **0.84 m** / 13.1° | 1.10 m / 13.3° | — |
| Mid-walk lateral shove (`disp → path shift`) | 14.9 → `-4.4 cm` (rebound) | 10.8 → `-2.0 cm` (rebound) | **26.5 → `+25.4 cm` (yields path)** | `stretch < 0.08`, `0` resets (**PASS**) |
| Solid wall bump (`wall_clip / resets`) | 0.000 m / 0 | **0.000 m / 0** | **0.000 m / 0** | `<= 12 cm`, `0` resets (**PASS**) |

- **Full 11-scenario Jolt verification (`k1s6-final-check`, default `body_lead` Chieftain + `capsule_com` NPCs, `velocity_steps=30`):** **0 failures** across all 11 scenarios (`walk`, `stand`, `wall`, `arm`, `aim`, `grip`, `selfcol`, `swing`, `club`, `knock`, `fighters`, `hit-audit`).
  - `stand-physical`: `lead_err_mean 3 mm`, `hip_wobble 10.3 mm`, `resets 0`.
  - `walk-body_lead`: `idle_drift 2.5 mm`, `start_lag 9 mm`, `cruise_lag 4 mm`, `head_flutter 0.68 / 2.53 rad/s`, `shove +25.4 cm`, `wall_clip 0.000 m`, `resets 0`.
  - All Step 1–5 combat gates preserved: `wall` `0` hits through, `arm-disturb` `4/4` on both weapons, `aim` `4/4` and `0.0 mm` pen, `two-hand-spear / club` `2.7–3.6 cm`, `selfcol-spear` `0.0 / 21.4 mm`, `hit-rate-spear` & `hit-rate-club` `3/3`, `kick` PASS.
  - **Six-fighter cost (`fighters-6`, 7 bodies):** `frame_p50 36.71 ms`, `phys_worst_med 12.83 ms`, `script_us_per_body 244 µs`, `resets 0`, `45 hits / 2 knockdowns` — within noise of Step 5 (`35.92 ms`, `215 µs/body`, `37.15 ms` Step 4).
- **Step 6 side-by-side walk clips** (`scratch/k1a-review/step6/`, `k1s6-mov-2`, `0 failures`, each alongside a carried adult tribesman at gameplay scale): `jolt-walk-legacy.webp`, `jolt-walk-capsule.webp`, `jolt-walk-body.webp` (+ `-poster.jpg`).

### Recommendation for the owner (capsule-leading vs. body-leading)

- **Recommend Variant 2 (`body_lead`) for the Chieftain on foot, paired with `capsule_com` for NPCs (and explicit capsule hand-off during non-walk moves: rolls, jumps, plunge, mounts, flight, cave teleports).**
  - **Why `body_lead` wins for the Chieftain:** it is the only mode that completely removes the 64 cm capsule-runaway lag on sprint starts (`9 mm` vs `643 mm`), keeps the Chieftain centered in his selection ring from tick 1, gives the calmest head and arm motion (`0.68 / 2.77 rad/s` head flutter, 4.3× lower than legacy), and genuinely yields his walking line (`+25.4 cm`) when shoved sideways instead of rubber-banding back to an invisible capsule — which directly enables Step 7 (stance push, catch-up steps, and balance falls).
  - **Why `capsule_com` fits NPCs (and is the low-risk fallback for the Chieftain):** keeping NPCs on `capsule_com` removes all pelvis-tow whipping (`19.2°` lean, `3.02 rad/s` head flutter, zero water-skiing) while keeping NPC nav-grid routing (`OverhaulRoute`), `SolidProps`, and melee spacing 100% deterministic with zero extra `move_on_ground()` cost. If you prefer minimal K1e integration risk over genuine shove deflection, `capsule_com` + adding a `~20 m/s²` acceleration ramp in `PlayerController` in K1e is a clean fallback.

- **Owner verdict on Step 6 (16 Dec):** approved recommendations (`body_lead` for the Chieftain on foot, `capsule_com` for NPCs) and committed on `k1a-trial` (`addde38`).

## Step 7: stance push, catch-up steps, falls from lost balance, and the cave's cost (16 Dec)

Before step 7, a standing fighter's hips snapped rigidly back to `targets[0]` after a shove, feet never stepped procedurally to catch lost momentum, knockdowns happened only through direct `take_hit()` calls (never from physically losing balance), and the full updated trial had not yet been benchmarked inside the Waking Hollow cave.

### What changed (`physical_body.gd` & `k1a_trial.gd`)

1. **Stance push & capture-point catch-up steps (`_update_balance_and_step`, `_apply_step_leg_ik`, opt out with `--k1-debug=nobalance`):**
   - Computes core-body CoM position & uncommanded horizontal velocity (`excess_v = com_vel_xz - cmd_v_xz`) on tick 0 so intentional walking (`6.2 m/s`) never looks like a stumble while standing or lateral shoves trigger immediately.
   - Evaluates the Linear Inverted Pendulum capture point (`cp = com_xz + excess_v * 0.26 s`) against the physical two-foot support segment `[Foot.L, Foot.R]`. Once `cp` leaves support past `26 cm` under an external shove (`> 1.00 m/s`, or `> 1.25 m/s` while actively swinging a weapon so internal swing recoil never fires a spurious step), enters `_stance_pushed`, yields `_stand_anchor` / `CharacterBody3D` through real ground/wall collision (`move_on_ground()` / `move_and_slide()`), and launches a grounded procedural catch-up step (`STEP_LIFT = 11 cm`, max stride `46 cm`, axis-agnostic two-bone leg IK bending the knee forward cleanly) onto the capture point, followed by a gather step on the trailing foot to square up the stance.
   - Floor friction anchors the stance foot (`0.25×` gentle centering pull, no backward tug to the old start mark) while the stepping leg catches up, then `_stand_anchor` transfers cleanly onto the newly planted foot midpoint so the fighter stays solidly planted on the new spot.
   - Unified `_teleport_grace` pose snapping across both `body_lead` and `capsule_com` so scripted teleports (`_place_target()`) never register as physical shoves.
2. **Physical falls from lost balance (honoring the Chieftain's stamina rule):**
   - Tracks continuous physical instability from trunk tilt (`> 24°`), capture-point overshoot (`> 52 cm`), and hip drop (`> 14 cm`), softening `balance` and `support` progressively as a fighter loses their footing (stronger bracing while `stamina > EXHAUSTED`, weaker when exhausted).
   - Sustained critical unbalance (`trunk_tilt > 38°`, `cp_dist > 80 cm` with speed `> 1.8 m/s`, or `hip_drop > 26 cm` for `0.14 s`) triggers a real physical `knock_down()` (`balance_falls += 1`) with zero weapon hit required for NPCs, and for the Chieftain **only when out of stamina (`stamina <= EXHAUSTED`)**. While the Chieftain has stamina, heavy toppling shoves burn recovery stamina (`~16.5` stamina on a `4.8 m/s` shove) and drive vigorous catch-up steps to keep him on his feet.
   - While knocked down in `body_lead`, the capsule drifts gently under the fallen hips so recovery stands up where he landed; finishing knockdown restores breathing stamina (`>= 27`) and grants a `1.0 s` `_standup_grace` so getting up never triggers a phantom second fall.
3. **New `balance` scenario & Waking Hollow cave support (`_balance_test`, cave-safe `_walk_course`):**
   - Exercises four beats in full third-person view with an adult tribesman at gameplay scale: (1) medium standing shove on Chieftain -> stance yield + catch-up steps, stays up; (2) heavy toppling shove on Chieftain with full stamina -> spends stamina + steps, stays up; (3) same heavy toppling shove on Chieftain out of stamina -> physical balance fall + clean recovery; (4) adult tribesman (NPC) medium shove -> catch-up steps, then heavy toppling shove -> physical balance fall without weapon hit + clean recovery.
   - Keeps `_walk_course` and `walk-baseline` inside Waking Hollow Room 1 (`19 × 20 m`, starting at local `(2.5, 51)`) and aligns `site.y` to the leader's settled `HollowFloor` height so placed NPCs stand flush on the cave floor.

### Step 7 balance & catch-up step results (Jolt, `velocity_steps=30`)

| Check / Beat | Camp 0 (`k1s7-camp-full-4`) | Waking Hollow (`k1s7-cave-full-4`) | Gate |
|---|---|---|---|
| Chieftain medium shove (`3.2 m/s`, 50/50) | `disp 36.1 cm` · **2 steps** · lift `14.8 cm` · tilt `13.5°` · `0` downs | `disp 37.0 cm` · **2 steps** · lift `15.1 cm` · tilt `13.6°` · `0` downs | `>= 20 cm`, `>= 1` step, `0` downs (**PASS**) |
| Chieftain heavy topple, full stamina (`4.8 m/s`, 30/70) | `disp 45.9 cm` · **2 steps** · tilt `26.9°` · `16.5` stam · `0` downs | `disp 47.0 cm` · **2 steps** · tilt `27.1°` · `16.5` stam · `0` downs | `>= 1` step, `0` downs, stam spent (**PASS**) |
| Chieftain heavy topple, out of stamina (`0`) | **`1` balance fall** · tilt `83.2°` · recovered (`1.0 cm` err) | **`1` balance fall** · tilt `93.9°` · recovered (`1.8 cm` err) | `>= 1` fall, clean recovery (**PASS**) |
| Adult tribesman medium shove (`3.0 m/s`, 50/50) | `disp 51.7 cm` · **2 steps** · lift `10.8 cm` · `0` downs | `disp 54.0 cm` · **2 steps** · lift `10.1 cm` · `0` downs | `>= 1` step, `0` downs (**PASS**) |
| Adult tribesman heavy topple (`4.8 m/s`, no weapon hit) | **`1` balance fall** · tilt `35.7°` · recovered (`0.4 cm` err) | **`1` balance fall** · tilt `32.9°` · recovered (`0.8 cm` err) | `>= 1` fall, clean recovery (**PASS**) |

### Camp 0 vs. Waking Hollow cave cost (Jolt, `velocity_steps=30`, full 12-scenario suites)

Both suites ran every scenario (`stand`, `walk`, `wall`, `balance`, `arm`, `aim`, `grip`, `selfcol`, `swing`, `club`, `knock`, `fighters`, `hit-audit`) with **0 failures** and **0 unsolicited resets**.

| Scenario | Bodies | Camp 0 (`k1s7-camp-full-4`): `frame_p50` / `p95` | Camp 0: `phys_worst_med` / `script µs/body` | Waking Hollow (`k1s7-cave-full-4`): `frame_p50` / `p95` | Waking Hollow: `phys_worst_med` / `script µs/body` | Resets (camp / cave) |
|---|---:|---:|---:|---:|---:|---:|
| `baseline` (no bodies) | 0 | `28.47 / 39.20 ms` (`23.5 ms` typical) | `12.42 ms` (`8.7 ms` typical) / `0 µs` | **`15.61 / 20.45 ms`** | `11.01 ms` / `0 µs` | `0 / 0` |
| `stand-physical` | 1 | `22.88 / 26.80 ms` | `11.86 ms` / `394 µs` | **`13.56 / 18.88 ms`** | `10.27 ms` / `368 µs` | `0 / 0` |
| `walk-straight` | 2 | `28.24 / 34.70 ms` | `12.85 ms` / `364 µs` | **`17.06 / 22.20 ms`** | `14.48 ms` / `265 µs` | `0 / 0` |
| `swings-spear` | 2 | `27.36 / 33.76 ms` | `16.73 ms` / `375 µs` | **`15.86 / 22.62 ms`** | `16.86 ms` / `314 µs` | `0 / 0` |
| `swings-club` | 2 | `26.33 / 32.47 ms` | `20.31 ms` / `370 µs` | **`15.95 / 19.99 ms`** | `15.02 ms` / `317 µs` | `0 / 0` |
| **`fighters-6` (6 foes + Chieftain)** | **7** | **`36.43 / 41.70 ms`** (`28 hits / 3 downs`) | **`13.41 ms` / `260 µs`** | **`18.57 / 23.56 ms`** (`~54 fps`, `32 hits / 3 downs`) | **`15.53 ms` / `249 µs`** | **`0 / 0`** |

- **Cave cost takeaway:** Inside the Waking Hollow, the Splitstone concave trimesh adds **`~2.1 ms`** to worst-tick physics with 7 physical bodies (`15.53 ms` vs `13.41 ms` in camp 0, `0` catchup frames, `0` resets), while total rendered frame time is **nearly 2× faster** (`18.57 ms` / `~54 fps` vs `36.43 ms` / `~27 fps` in camp 0) because the cave renders none of the valley's 107,951 exterior dressing instances. Adding Step 7's balance & stepping logic added only `~16 µs/body` (`260 µs` vs `244 µs` in Step 6) and stayed flat within noise of the Step 3–6 `fighters-6` wall-time baseline (`35.9–38.6 ms`).
- **All Step 1–6 gates preserved (0 failures in both camp 0 and Waking Hollow):** `walk` (5/5 checks, `0.000 m` wall clip), `wall` (`0` hits through), `arm-disturb` (`4/4` shoves & `4/4` jumps for spear & club in both camp and cave), `aim` (`4/4` screen agreement, `0.0 mm` self-pen), `grip` (`3.0–3.4 cm` max gap), `selfcol` (PASS), `hit-rate-spear` (`3/3` in both), `hit-rate-club` (`3/3` camp, `2/3` cave), `kick` (PASS in both), `knock` (PASS in both), `hit-audit` (`0` wrong sweeps).
- **Step 7 review clips** (`scratch/k1a-review/step7/`, `0 failures` in `k1s7-mov-camp-2` & `k1s7-mov-cave-2`, all action frames visually inspected):
  - Camp 0: `jolt-balance.webp` (+ `-poster.jpg`) — Chieftain + adult tribesman side by side across all four shove/step/fall/recovery beats.
  - Waking Hollow cave: `jolt-cave-walk.webp`, `jolt-cave-balance.webp`, `jolt-cave-fighters-6.webp` (+ `-poster.jpg`) — physical walking, stance push / catch-up steps / balance falls, and the 7-body (6 fighters + Chieftain) brawl inside Waking Hollow Room 1.

- **Owner verdict on Step 7 & K1a closeout (17 Dec):** approved and committed on `k1a-trial` (`efcfe7d`).
  - **Jolt `velocity_steps=30` in `project.godot`:** approved for K1b on `overhaul`.
  - **Aim reticle in gameplay:** off by default, toggleable on in Settings (`Preferences`).
  - **Swing speed, impact feel & level-based force scaling (owner request, 17 Dec):** raise swing speeds slightly so attacks feel snappier while keeping real weight differences, strengthen recipient impact response (stagger/knockback/body reaction on hit), and scale the Chieftain's hit force / arm strength gradually with Chieftain level (planned into K1b / K1c / K1e / K1f).

## Ready for K1b

- All 7 steps and open questions of K1a are resolved. Next stage is **K1b (the solid weapon)** on `overhaul`: switch `project.godot` to Jolt with `velocity_steps=30`, implement solid weapon stopping on bodies, shields, rock and real Waking Hollow walls (with the five K0 fixes), add the Settings toggle for the aim reticle (off by default), tune faster swing speed caps and gradual level-based hit-force scaling, and revisit Stone Spear 1H/2H length & thrusting.

## Before any commit

- Keep K1a commits local on `k1a-trial`; delete `k1a_probe.gd`, `k1a_motor_probe.gd`, `K1STRIKE` debug print, and throwaway debug flags before any production commit meant for `overhaul`.
- Add `velocity_steps=30` to `project.godot` only with the owner's go.
- 232 `Parameter "material" is null` errors in stderr come from `crag_born_trial.gd:298` and were there before K1a.
- Run `git diff --check` and `tools/check_binary_budget.ps1 -Staged`. Commit only on the owner's approval of clips.
