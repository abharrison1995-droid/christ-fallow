# Job 27 K1a: physics spike review

**16 December 2026.** K1a is the throwaway physics spike for [physical combat](../design/PHYSICAL_COMBAT.md). It runs on Godot 4.8 ([Job 37](JOB_37_GODOT_48_REVIEW.md), `2dfa30c`). **Status: paused on aim control.** The owner approved Jolt and the direction. After step 3 they found the weapon still doesn't go where they aim, so that problem comes first. Nothing is committed.

## Where the work is

- **Worktree:** `C:\Users\Typhoon v1\Desktop\christ-fallow-k1a`, branch `k1a-trial` at `2dfa30c`. Its five files are **untracked** and exist only there:
  - `scripts/entities/physical_body.gd` builds the 16-body tier-A body: muscles, motors, balance, hand and foot drives, strikes and knockdowns.
  - `scripts/entities/physical_body_pose.gd` is the SkeletonModifier3D that reads the animated pose and writes back the physical one.
  - `scripts/tools/k1a_trial.gd` runs the scripted trial.
  - `scripts/tools/k1a_motor_probe.gd` and `scripts/tools/k1a_probe.gd` are throwaway probes; delete them before any commit.
- **Run tools,** kept in the main checkout's untracked `scratch/k1a-review/tools/`:
  - `k1a_runs.ps1 -Runs "<id>:<jolt|godot>:<camp|cave>[:<scenarios>[:<debug flags>]]" [-Settings @('jolt_physics_3d/simulation/velocity_steps=30')] [-Movie]`. It writes a temporary `override.cfg` for Jolt and calls run-case. Separate scenarios and flags with commas: `walk,stand,wall,arm,swing,club,knock,fighters`.
  - `k1a_cut.py <raw.avi> <console.log> <out dir>` cuts a `-Movie` run into animated WebP clips and posters at the trial's `CLIP START/END` frames. Godot's MJPEG frames are `00db` chunks.
- **Debug flags** (`--k1-debug=`): `nomotors` (the old script PD arm), `nolead` (no torso lead), `leadmax<rad>`, `strikes` (prints every strike), and the older `pin`, `flip`, `gconly` and `nogc`.
- **Hands-on:** add `--play` to the trial for live control.
- **Notes and clips:** `scratch/k1a-review/` has `K1A_RESULTS.md`, the research prompt, the prototype zip sent to the two research agents, and the step 3 clips in `step3/`.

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

## Open questions for the owner

- **What the mouse controls:**
  - the weapon's striking point (the club head, the spear tip);
  - the hand, with the weapon trailing its motion as in Half Sword;
  - or the hand, with a key to turn the weapon.
- **Which frame the aim lives in:** the screen and camera, or the body.
- **Whether the war club should rest with its head forward** rather than upright.
- **Walking:** whether the capsule or the body leads (step 6).

## Before any commit

- Delete `k1a_probe.gd` and `k1a_motor_probe.gd`, the `K1STRIKE` debug print and the debug flags the job doesn't need.
- Add `velocity_steps=30` to `project.godot` only with the owner's go.
- 232 `Parameter "material" is null` errors in stderr come from `crag_born_trial.gd:298` and were there before K1a.
- Run `git diff --check` and `tools/check_binary_budget.ps1 -Staged`. Commit only on the owner's approval of clips.
