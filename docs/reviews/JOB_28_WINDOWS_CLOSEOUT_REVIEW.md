# Job 28 · Windows closeout for Custom Battles and the co-op seams

QA only. No gameplay, verifier, cap or asset changes. K0 and K1 untouched. Run on 12 Dec 2026.

## What was tested

- **Commit:** `3edb1906273b9671daa5fd494b7f72247b3adfc6` (`3edb190`, overhaul HEAD). It contains Job 20 `d497d5f`, Job 21 `8026c17`, Job 23 `0057c5c` and Job 24 `334282f`, plus the later Job 18 work, the roadmap, the map board and the K0 trial. K0 is off by default (`PlayerController.k0_enabled := false`), so every suite ran with classic controls.
- **Active checkout:** `C:\Users\Typhoon v1\Desktop\christ-fallow` on `overhaul` at `3edb190`. Its only change is untracked `scratch/`. `git merge-base --is-ancestor overhaul-o0 overhaul` exited `0`. The checkout was not reset, patched or used for runs. At the start, `git status` showed `ahead 1` of `origin/overhaul`. At the end it showed none. This job pushed nothing.
- **Worktree:** a clean detached worktree at `C:\Users\Typhoon v1\AppData\Local\Temp\cf-j28-3edb190` (`git worktree add --detach … 3edb190`). It was clean before import. The headless import exited `0` in 134 s, with no `ERROR`, `SCRIPT ERROR` or `Parse Error`. Afterwards Git listed 1,022 modified `.import` sidecars. All of them are CRLF-to-LF rewrites: `git diff --ignore-cr-at-eol` is empty. The runner's `command.txt` therefore records `dirty=1022`. No script, scene or asset differs from the commit.
- **Engine:** official Godot `4.3.stable.official.77dcf97d8` (`%LOCALAPPDATA%\Godot\Godot_v4.3-stable_win64_console.exe`), Forward+ on Vulkan 1.3.260.
- **Hardware:** AMD Ryzen 7 5700U laptop (8 cores, 16 threads), integrated AMD Radeon Graphics, driver 31.0.21927.6001, 31.4 GB RAM, Windows 11 IoT Enterprise. Desktop 1920×1080 at 60 Hz. The game window was 1600×900.
- **Runner:** `%TEMP%\cfo10w30\run-case.ps1`, which takes the shared `cf-vulkan-gpu.lock`, runs one Vulkan process at a time, and gives each case fresh `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. So every save in these runs was disposable. Each case ran with `-QuitFrames 60000` and the runner's `--out-dir=<run>\cap`. Run folders are `%TEMP%\cfo10w30\<id>\`.

Command shape (every case used the worktree as `-Project`):

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id <id> -Project "C:\Users\Typhoon v1\AppData\Local\Temp\cf-j28-3edb190" `
  -QuitFrames 60000 -Script res://scripts/tools/<suite>.gd -CaseArgs @(<args>) -TimeoutSec 1800
```

Benchmarks added `-Realtime`, which passes `--max-fps 0` and `--disable-vsync`, with no `--fixed-fps` and no `--fixed-step`.

**What counts as a pass:** exit `0`, the suite's pass marker, and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines in `console.log` and `stderr.log`. The cases' `stderr.log` files hold only engine noise:

- 230–270 `Parameter "material" is null` lines from `material_storage.cpp`. Earlier Windows runs log them too, for example 160–244 in `warm-world`, `w1-*` and `tide-v8`.
- Shutdown leak warnings.
- At most one baseline shader-cache line (`shader_rd.cpp:474`).
- One quaternion normalisation error in the default custom battle run, which Job 21 also saw once on Linux.

`godot.log` has no `error -10` driver lines in any case.

## Results (all fresh Windows runs)

| # | Case ID | Suite and args | Exit | Marker | PASS | Flagged |
|---|---|---|---:|---|---:|---:|
| 1 | `j28-cb-default` | `verify_custom_battles` | 0 | VERIFICATION PASSED (175 checks) | 175 | 0 |
| 1 | `j28-cb-large` | `verify_custom_battles --large-ui` | 0 | VERIFICATION PASSED (175 checks) | 175 | 0 |
| 2 | `j28-bench-600` | `benchmark_campaign_frames --scenario=custom-600 --warmup=45 --samples=180`, `-Realtime` | 0 | CAMPAIGN FRAME BENCHMARK COMPLETE | — | 0 |
| 2 | `j28-bench-600b` | same, repeat | 0 | CAMPAIGN FRAME BENCHMARK COMPLETE | — | 0 |
| 2 | `j28-bench-1500` | `--scenario=custom-1500`, same options | 0 | CAMPAIGN FRAME BENCHMARK COMPLETE | — | 0 |
| 2 | `j28-bench-1500b` | same, repeat | 0 | CAMPAIGN FRAME BENCHMARK COMPLETE | — | 0 |
| 2 | `j28-bench-3000` | `--scenario=custom-3000`, same options | **1** | none: `ERROR: Campaign paused or ended while sampling custom-3000.` | — | 0 |
| 2 | `j28-bench-3000b` | same, repeat | 0 | CAMPAIGN FRAME BENCHMARK COMPLETE | — | 0 |
| 2 | `j28-bench-3000c` | same, repeat | 0 | CAMPAIGN FRAME BENCHMARK COMPLETE | — | 0 |
| 3 | `j28-slots` | `verify_player_slots` | 0 | PLAYER SLOTS VERIFICATION PASSED (35 checks, 0 failed) | 35 | 0 |
| 3 | `j28-host` | `verify_host_actions` | 0 | HOST ACTIONS VERIFICATION PASSED (24 checks, 0 failed) | 24 | 0 |
| 4 | `j28-save` | `verify_campaign_save` | 0 | CAMPAIGN SAVE VERIFICATION PASSED (410 checks) | — | 0 |
| 4 | `j28-cavern` | `verify_opening_cavern` (classic controls) | 0 | OPENING CAVERN VERIFICATION PASSED (293 checks) | 293 | 0 |
| 4 | `j28-ui` | `verify_campaign_ui` | 0 | CAMPAIGN UI VERIFICATION PASSED | 177 | 0 |
| 4 | `j28-ui-large` | `verify_campaign_ui --large-ui` | 0 | CAMPAIGN UI VERIFICATION PASSED | 177 | 0 |

The wall times in `results.log` run from 44 s (benchmarks) to 563 s (cavern).

## 1 · Custom Battles

Both scales pass all 175 checks.

The suite is unchanged since Job 21, where Linux reported 163 checks. The difference is the 12 `capture …` checks, which run only with a display and `--out-dir`. On Windows every assertion Linux ran passed, and so did every capture.

What the run covers:

- **Title, builder and launch:**
  - The title lists Custom Battle after Load Game, and Enter opens the builder at 600.
  - Random fill spends 600 of 600 on each side.
  - The builder fits the viewport at both scales.
- **Player vs CPU:**
  - Orders, Rally from the map, Charge, POV and pause all work.
  - Save, Load, sleep, the sleep autosave and campaign start are refused, and the pause menu greys out Save and Load Campaign.
  - The battle runs to a natural Chieftain fall. The result names the fallen side, and both sides' casualties and survivors match the live field, Chieftain included.
  - The capture shows CPU WINS. Player: 16 casualties, 0 survivors, 1 KO. CPU: 1 casualty, 3 survivors, 16 KOs.
- **Back to Builder:** keeps both armies.
- **CPU vs CPU (spectating):**
  - The keyboard selects CPU vs CPU, and the battle runs to a natural fall with matching counts.
  - Simultaneous falls draw, and a single fall names the opposing winner.
- **Rematch:**
  - Rematch has keyboard focus. It replaces the field and clears earlier losses.
  - It spawns identical fighters, matching ranks, stats and equipment.
  - It keeps the seed, cap, rosters and spectator mode.
- **Campaign save bytes:**
  - F9 writes a real 248,119-byte save, and Preferences are 728 bytes.
  - Both keep their bytes and modification times through battle 1, the rematch and battle 2.
  - No file appears in or leaves `user://`. The only two files are `christ_fallow_save.json` and `ui_preferences.cfg`.
- **Return to Title → Continue:** loads the untouched campaign ("QA Untouched", Day 1, 7.52 h, leader Enoch, live leader), and loading leaves the save's bytes alone. A third battle also leaves the bytes alone. F9 then writes the fresh campaign again.

**Captures**

Each scale has 11 captures, copied to `scratch/j28/j28-cb-default/` and `scratch/j28/j28-cb-large/`:

- `01-title-custom-battle`
- `02-builder` (`02-builder-large` at the large scale)
- `03-filled`, `03-battle-pause`
- `04-field`, `05-first`, `06-melee`, `07-melee-first`
- `08-end`, `09-spectator`, `10-end`

They show adult models at gameplay scale, a readable results panel and a builder that fits at 110%.

`06-melee` is lit for night and shows a "Night · Rest at Hut [E]" chip. The verifier causes this: it sets `time_of_day = 23.95` to prove midnight can't advance during a battle. It is not a finding.

The suite's own 90-frame probe (fixed 60 fps runner, 600 points) printed `Windows mean wall ms/frame 27.63`.

## 2 · Cap benchmarks

These are points-budget scenarios at seed 17394 on Crown Ridges camp 0, spectating from the fixed benchmark camera (FOV 58, sun shadows on, scale 1, no MSAA). Each run had 45 warmup frames and 180 rendered samples, in real time, with `max_physics_steps=8`.

Every army spent its full cap. A full-strength roster here means the full spend at full health.

| Cap / run | Side 0 (player) | Side 1 (CPU) | Fighters (incl. chiefs) | Units start → end | Damaged / casualties after sampling |
|---|---|---|---:|---|---|
| 600 a / b | 600 pts, 13 warriors, T0 chief | 600 pts, 6 warriors, T0 chief | 21 | 21 → 21 | 15 / 0 (both runs) |
| 1500 a / b | 1500 pts, 25 warriors, T0 chief | 1500 pts, 25 warriors, T0 chief | 52 | 52 → 47 / 52 → 50 | 25 / 14 · 24 / 13 |
| 3000 b / c | 3000 pts, 21 warriors, T1 chief | 3000 pts, 18 warriors, T3 chief | 41 | 41 → 41 | 25 / 0 · 24 / 0 |

Frame times are in milliseconds. The budget is 16.7 ms.

| Run | Wall median | Wall p95 | Wall p99 | Wall max | Over 16.7 ms | GPU median / p95 | Render CPU median / p95 | Scene physics tick median / p95 / max | Draw calls median | Visible primitives median | Sim speed |
|---|---:|---:|---:|---:|---:|---|---|---|---:|---:|---:|
| 600 a | 18.00 | 36.31 | 56.17 | 61.33 | 109/180 | 8.88 / 10.31 | 2.31 / 3.11 | 4.30 / 22.68 / 41.02 | 1,329 | 370,195 | 1.003 |
| 600 b | 14.46 | 30.23 | 47.79 | 57.40 | 61/180 | 7.96 / 9.09 | 2.12 / 3.01 | 3.76 / 20.62 / 40.89 | 1,314 | 370,225 | 1.003 |
| 1500 a | 56.18 | 107.02 | 132.04 | 195.36 | 180/180 | 10.85 / 27.05 | 2.71 / 3.49 | 7.37 / 30.67 / 90.21 | 1,874 | 436,345 | 0.994 |
| 1500 b | 59.02 | 114.55 | 134.67 | 171.25 | 180/180 | 9.71 / 17.44 | 2.72 / 3.63 | 7.25 / 30.90 / 56.01 | 1,886 | 439,214 | 1.006 |
| 3000 b | 30.24 | 58.81 | 72.90 | 75.12 | 180/180 | 9.60 / 14.71 | 2.97 / 4.01 | 6.58 / 24.36 / 44.63 | 2,262 | 431,150 | 1.008 |
| 3000 c | 30.37 | 55.44 | 63.21 | 71.72 | 180/180 | 9.50 / 14.17 | 2.98 / 3.96 | 6.58 / 23.11 / 42.02 | 2,196 | 431,447 | 1.002 |

**What the numbers say:**

- **The CPU is the bottleneck, not the GPU.** GPU medians stay between 8 and 11 ms, and render CPU stays between 2 and 3 ms. Look at the p95 frames in each `console.log` (`p95+ frames`): a slow frame runs 2 to 8 physics ticks of up to 30–65 ms each. Slow ticks make the next frame catch up with more ticks, so delays compound.
- **Fighter count and melee load drive the cost, not points.** At 1,500 points the armies field the most fighters (52) and the most actual melee: 13–14 casualties within the 180 samples. That is the worst case, about 17 fps median. At 3,000 points the armies field 41 pricier fighters and suffer no casualties in the window, and the median is about 33 fps. Linux also saw the middle tier field more fighters than the top tier.
- **Even the 600 default misses 60 fps on this laptop.** It runs at a 14–18 ms median, with 61 and 109 of 180 frames over budget.
- **Linux comparison (earlier evidence, not like for like).** Job 21's headless Linux medians for scene physics ticks were 2.04 / 4.67 / 3.32 ms. This run measured 3.8–4.3 / 7.3 / 6.6 ms. The Linux runs had different rosters at 600 and 3000, and only 26 + 26 fighters at 1500. Linux measured fixed-step ticks with no rendering, so it can't predict Windows frame rates.

**Intermittent benchmark abort, reproduced once in three.** `j28-bench-3000` exited `1` partway through sampling, with `Campaign paused or ended while sampling custom-3000.` The two identical reruns completed.

- **Repro:** the command above with `--scenario=custom-3000 --warmup=45 --samples=180` and `-Realtime`.
- **Likely cause, inferred from the code but not confirmed:** `_measure()` aborts when `game_active`, `is_paused` or `campaign_finished` changes, and the battle session sets `campaign_finished` when a Chieftain falls. The 3000 sides field a T1 and a T3 Chieftain, so in real time an early Chieftain kill inside the sampling window is plausible. The log doesn't record which condition tripped.
- **Not fixed.** Possible fixes, for a later job: log the condition that stopped sampling, or hold the battle open while the benchmark samples.

**Recommendation.** Keep 600 as the default, 3,000 as the maximum and 30 warriors as the limit for now, as asked. The limit that matters for performance is fighters, not points. Measured cost follows the fighter count in contact, and 1,500 points (about 50 fighters) is already the worst case of the three. Raising the points cap above 3,000 would not, on its own, cost more than 1,500 does today. Raising the 30-warrior limit would.

On this integrated-GPU laptop, no cap holds 60 fps once the armies meet. Before you decide:

- Get a matched run on your target desktop.
- Treat Job 35's combat AI work (the physics tick) as what moves these numbers.
- If you want a hard ceiling before then, try about 20 warriors a side in the builder next. That puts both 1,500 and 3,000 battles near the 3000 runs' 41 fighters, about 30 fps median here.

This is a measurement-based suggestion, not a decision.

## 3 · Player slots and host actions

Both pass on the clean tree: `verify_player_slots` 35/35 and `verify_host_actions` 24/24, identical totals to Linux Jobs 23 and 24.

`verify_player_slots` covers:

- **Separate squad orders:**
  - All-warrior selection partitions the two armies, and class filters stay local.
  - P1 Charge stays isolated, and P2 Hold anchors on the guest.
  - Fire discipline is separate, and P2 Retreat stays local.
  - Each slot has its own Rally marker, and Follow cancels only the issuing slot's Rally.
  - Follow steers toward P2, not P1.
  - The guest can't sound the Warhorn, and the militia belongs to P1.
- **Transfers:** by Inspector and by Roster, which releases the old Rally and adopts the new fire rules.
- **Persistence through save/load:**
  - The saved campaign holds only the token hash.
  - A two-slot campaign restores, and the guest survives the load with ownership and fire discipline intact.
  - Duplicate commanders are rejected without touching live state.
  - A legacy v5 save returns every warrior to P1.

`verify_host_actions` covers:

- **Guest actions:** binding, movement intent with no host camera, refusal of an invalid actor, P2 orders with the host squad untouched, and host-resolved pickups.
- **Blueprints:** guest placement with validation.
- **Hollow Jaw:** the guest takes the Hollow Jaw loan while the host stays outside, and owns the torch.
- **World state:** the map anchors split, the v5 save is protected, and the valley hold rules apply with one and with both inside.
- **Unbind:** returns the unit to NPC control.

No internet test, Steam work or co-op slice was attempted.

## 4 · Opening cavern, campaign UI and saves

**`verify_opening_cavern`** passes all 293 checks with classic controls.

- **Brok hire checkpoint:**
  - Talking to Brok shows his voiced plea through the unit voice pool, with the Chieftain's voice first.
  - Join me is disabled until Bone-Tooth's bundle is taken. Esc leaves Brok bound.
  - Holding the bundle's Food, Join me is enabled, and the hotkey spends 3 Food and recruits him.
  - The Chronicle records the hire, and the tribe counts one follower.
  - Follow and Hold both work, and he comes out on Follow without a duplicate.
  - F9, warm F10 and cold Continue round trips all pass at every pen step.
- **First-recruit checkpoint:**
  - Recruiting is blocked inside the cave and opens after emergence.
  - With Brok hired, the guide asks for a second follower.
  - On the refusal branch (2 refuses the hire), the guide asks for the first valley recruit.
  - Both branches found the Campfire through Build, by button on the hire branch and by hotkey on the refusal branch.
  - Skip and Awaken in the Valley also pass.

**Compared with the Linux failures (earlier evidence):**

- **What failed on Linux.** Job 20 failed 12 of 258 checks and Job 21 failed 10 of 258, both around Brok's plea, the Leave button, the Join me enable and the hotkey recruit, followed by a Nil access. Job 24 logged the same failures by name.
- **Windows does not reproduce them.** On Windows every one of those named checks passes, no Nil access or script error is logged, and the suite runs to its full 293.
- **Why the totals differ.** The Linux count was 258 because the suite stopped short after the Nil access. The verifier's 293 checks have been in place since Job 15 (`dd4c78b`, an ancestor of the Linux base `87b6bb7`), and Job 16 and the Job 27 review also recorded 293 on Windows.
- **What this shows and doesn't.** The Linux failures look specific to that environment (headless dummy renderer and unpaced title flow), not to the game. This run doesn't isolate their cause on Linux.

**Saves and UI:**

- `verify_campaign_save` passes 410 checks.
- `verify_campaign_ui` passes at default and `--large-ui` scales, with 177 PASS lines and 20 captures each (copied to `scratch/j28/j28-ui*/`).
- The nine default and three to nine large-scale Linux failures from Jobs 20, 21 and 24 do not reproduce on Windows. Those failures covered the compact guide height, LMB Campfire placement, the captives' Crafting tab and Escape on the Inspector.

## Fresh, earlier, reproduced and new

- **Fresh Windows evidence (this job):** every row in the results table.
- **Earlier evidence:** the Linux tables in the [Job 20](JOB_20_BATTLES_PLAYABLE_REVIEW.md), [Job 21](JOB_21_BATTLES_RESULTS_REVIEW.md), [Job 23](JOB_23_PLAYER_SLOTS_REVIEW.md) and [Job 24](JOB_24_HOST_ACTIONS_REVIEW.md) reviews, and the 293-check Windows cavern runs in Jobs 16 and 27. Nothing here reruns those older cases.
- **Reproduced baseline exceptions:**
  - The shader-cache save line (`shader_rd.cpp:474`).
  - The engine's `material is null` and shutdown-leak noise.
  - One quaternion normalisation error, also seen once on Linux in Job 21.
- **New:** the intermittent `custom-3000` benchmark abort (one run in three). It is a benchmark harness stop condition during a live battle, not a gameplay assertion failure. It is not yet listed in `VERIFICATION.md`.
- **Regressions:** none found in the suites run.

## Not covered by automation (owner playtests stay separate)

- Player vs CPU at 1,500 and 3,000 points with captures. The roadmap pilot asks for one Player vs CPU and one CPU vs CPU battle at each cap. Automation played Player vs CPU and CPU vs CPU at 600, with captures, and spectated CPU vs CPU at all three caps, without captures. A hands-on battle at the two higher caps is still owed, in [playtest Session 10](../PLAYTESTS.md#10-custom-battles).
- Feel, readability and camera framing in live play, controller and mouse feel, and whether the provisional caps suit you.
- The frame rate on your target desktop GPU. Every number here is from the integrated-GPU laptop.
- Real two-machine co-op (N0) and anything on the network. The slot and host suites are local solo harnesses.
- The K0 held-melee comparison, which waits on your playtest. Job 28 didn't exercise it.

## Files

- **This review:** the only repo change.
- **Captures and run records:** `scratch/j28/` (untracked).
- **Logs and benchmark output:** `%TEMP%\cfo10w30\j28-*\` (`console.log`, `stderr.log`, `godot.log`, `command.txt`, `exit.txt`).
- **Worktree:** `%TEMP%\cf-j28-3edb190`, kept for follow-up runs.
