# Job 27 K1f | Physical melee scale-out

**Partially approved on 18 Dec 2026 for local commit on overhaul.** The owner accepted the wall-time overrun for now. First-person arm recovery and appearance remain open under [Job 31](../SOLO_V1_ROADMAP.md#job-31-p2-first-person-hands-arms-and-weapons). Starting revision `132bcf9`. **A10 remains outstanding** for both get-up orientations. The provisional reversed falls remain in use. No new animation assets or save fields.

## Owner review

Open [the local gallery](../../scratch/k1f-review/review.html) and use the arrow keys to change clips. The [alternate gameplay cameras](../../scratch/k1f-gameplay/review.html) show the earlier range take. All captures stay in scratch.

On a normal launch, use J for mouse look or Z for first person. Hold an arm and move the mouse to strike. Release to let go. The arm, weapon or shield must intersect the incoming strike to guard. There is no automatic ground swing. Saddle and plunge attacks still use their clips on deliberate release. The host guest adapter takes a right-arm press, movement and release.

| Input | Mouse and keyboard defaults | Gamepad |
|---|---|---|
| Left and right arm | LMB / RMB or U / O in Settings | LT / RT |
| Aim, then pull back and push to thrust | Mouse with T held for depth | Right stick with R3 held |
| Grab left / right | Q / E, with Interact taking priority on E | LB / RB |
| Kick / interact | X / E | Y / X |
| Jump / roll | Alt / Space | A / B |
| Throw / switch view | F / Z | D-pad up / down |

The controller checks inject Godot joypad events. A hands-on controller feel check remains for the owner. Blessing moves to N with Faith enabled. Existing preference IDs retain saved bindings.

## Weapon range

A held arm at rest must cause no damage. Each profile then lands a stroke at its own reach. The Great Spear uses trigger and stick events. The Deep Shiv, Barbed Javelin and Gloom Club use the first-person view. Damage here describes a single contact, including the hit zone. It is not a DPS ranking.

| Weapon | Damage | Speed (m/s) | Momentum (N s) | Depth (m) |
|---|---:|---:|---:|---:|
| Unarmed | 2.00 | 2.66 | 2.40 | 0.000 |
| Stone Spear | 15.18 | 8.50 | 12.33 | 0.000 |
| Wooden Club | 12.09 | 5.59 | 11.47 | 0.000 |
| War Club | 31.09 | 6.57 | 22.03 | 0.000 |
| Great Spear | 40.68 | 12.36 | 33.23 | 0.000 |
| Flint Dirk | 5.84 | 3.55 | 3.02 | 0.000 |
| Deep Shiv | 2.38 | 1.24 | 1.00 | 0.000 |
| Gloom Club | 14.60 | 4.81 | 10.83 | 0.000 |
| Obsidian Cleaver | 27.59 | 5.77 | 17.66 | 0.000 |
| Barbed Javelin | 11.30 | 6.17 | 8.34 | 0.000 |

Each level adds 2.5% to arm speed and 5.5% to force through level 11. A fixed 5 m/s comparison checks that force and push increase for every profile. One hand on the Great Spear, War Club or Obsidian Cleaver gives 56% effective mass and 68% speed. Use both grips for full power. A shield or loaned torch occupies the left hand. Thrust multipliers are 0.78 for clubs and the cleaver and 1.15 for pointed weapons.

## Cave encounters

The gallery pairs the same Stone Spear input at levels 1 and 11. AI is suspended during these takes so the target stays in position. The cave suites exercise active encounters separately.

| Boss | Level | Damage | Speed (m/s) | Force | Push |
|---|---:|---:|---:|---:|---:|
| Bone-Tooth | 1 | 9.86 | 3.15 | 0.569 | 2.36 |
| Bone-Tooth | 11 | 15.48 | 3.27 | 0.799 | 4.17 |
| Guardian | 1 | 17.39 | 3.15 | 0.569 | 1.42 |
| Guardian | 11 | 24.42 | 3.27 | 0.799 | 2.50 |

Bone-Tooth has 180 HP and takes 70% of push and 80% of stagger. The guardian has 480 HP and takes 42% of push and 55% of stagger. Above 1.56 force, Bone-Tooth takes 75% of the excess and the guardian takes 50%. This preserves weaker hits and limits high-level displacement.

## Verification

Run one Vulkan Forward+ case at a time with the project GPU lock, fresh application data and a 60,000-frame ceiling. For each row, substitute the runner ID and script below. Omit `-CaseArgs` for a blank argument. The two recording runs also use `-GodotExtra @('--write-movie', "$PWD/scratch/$id.avi")`.

```powershell
& "$env:TEMP/cfo10w30/run-case.ps1" -Id $id -Project $PWD.Path -QuitFrames 60000 -Script "res://scripts/tools/$script" -CaseArgs @($argument)
```

| Script | Case argument | Runner ID | Passed |
|---|---|---|---:|
| `verify_chieftain_combat.gd` |  | k1f-g1d | 43 |
| `verify_held_melee.gd` |  | k1f-g2 | 72 |
| `verify_held_melee.gd` | --cave | k1f-g3 | 68 |
| `verify_first_person_pov.gd` | --skinned-tribesman-trial | k1f-g4e | 178 |
| `verify_opening_cavern.gd` |  | k1f-g5d | 293 |
| `verify_cave_expedition.gd` |  | k1f-g6d | 162 |
| `verify_player_gathering.gd` |  | k1f-g7c | 90 |
| `verify_boss_mechanics.gd` |  | k1f-g8b | 63 |
| `verify_custom_battles.gd` |  | k1f-g9 | 179 |
| `verify_custom_battles.gd` | --large-ui | k1f-g10 | 179 |
| `verify_world_prompts.gd` |  | k1f-g11 | 63 |
| `verify_physical_combat.gd` |  | k1f-full3 | 117 |
| `verify_physical_combat.gd` | --movie-k1f | k1f-side2 | 45 |
| `verify_physical_combat.gd` | --movie-k1f-bosses | k1f-boss4 | 4 |
| `verify_host_actions.gd` |  | k1f-host | 27 |

Each passing case requires exit 0, the verifier pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in console.log or stderr.log. The renderer still reports resource leaks at shutdown.

The full physical suite covers real wall contact, a Wood Shield stop, first-person reach, strength bands, NPC tier limits, falls and Chieftain recovery. The scale-out case covers both rebound arm shortcuts, triggers, right stick, thrust, clinch, release, kick and all ten profiles. Hollow Jaw registered torch-and-spear contact on frames 7 and 6 in third and first person, rock stops in both views and 0.45 m of open-floor knockback versus 0.08 m against the wall. The two held-melee runs retain the historical K0 comparison. The two Custom Battle runs cover both UI scales.

The first-person verifier reports a pass marker without a total, so the count comes from its PASS lines. An earlier run at the initial spawn recorded zero strafe displacement. In the open lane used for the other weapon checks, the same A input averaged 2.65 m/s with no camera yaw error. The original obstruction or cause is unconfirmed.

The five secondary scripts for campaign saves, mounted units, pacing, perks and downed combat loaded and compiled in `k1f-load`. Their full scenarios were not rerun.

## Job 28 cost rule

For each of the three before and three after runs, use the same laptop and the same runner as above with `-Realtime -Script res://scripts/tools/benchmark_campaign_frames.gd -CaseArgs @('--scenario=custom-caps','--warmup=45','--samples=180')`. IDs are `k1f-ab-pre-1` through `-3` and `k1f-ab-post-1` through `-3`. Compare medians of three runs against the original Godot 4.8 `j37fix-48-bench{points}-r{run}` logs. The physics allowance is 0.5 ms over the Job 37 median. Wall median and p95 must each stay in their original three-run range. These spectator battles measure army cost. They do not exercise the local Chieftain.

**Cost rule missed.** Physics passed at all three sizes. Wall median and p95 exceeded every historical range both before and after K1f. The 1,500-point median improved by 4.935 ms from K1e while its p95 rose by 1.544 ms. Run-to-run variation is large, particularly in the pre-change 1,500-point sample. The figures do not establish a causal speedup. The temporary acceptance leaves the Job 37 limits unchanged.

| Points | ms | Job 37 | Before | After | Change | Job 37 limit | Result |
|---:|---|---:|---:|---:|---:|---:|---|
| 600 | Physics median | 3.580 | 4.001 | 4.065 | +0.064 | ≤ 4.080 | Pass |
| 600 | Wall median | 14.022 | 15.515 | 15.543 | +0.028 | 13.880–14.069 | Miss |
| 600 | Wall p95 | 21.193 | 24.372 | 23.385 | -0.987 | 20.378–22.482 | Miss |
| 1500 | Physics median | 7.682 | 8.411 | 7.914 | -0.497 | ≤ 8.182 | Pass |
| 1500 | Wall median | 26.072 | 37.254 | 32.319 | -4.935 | 25.422–27.782 | Miss |
| 1500 | Wall p95 | 40.083 | 50.402 | 51.946 | +1.544 | 39.151–45.360 | Miss |
| 3000 | Physics median | 5.883 | 6.497 | 6.273 | -0.224 | ≤ 6.383 | Pass |
| 3000 | Wall median | 21.242 | 30.393 | 28.584 | -1.809 | 20.492–22.455 | Miss |
| 3000 | Wall p95 | 31.675 | 42.684 | 37.788 | -4.896 | 30.734–32.972 | Miss |

Each run lists physics median / physics p95 / wall median / wall p95 in ms.

| Points | Build | Run 1 | Run 2 | Run 3 |
|---:|---|---|---|---|
| 600 | Job 37 | 3.580 / 12.354 / 14.069 / 22.482 | 3.558 / 12.251 / 13.880 / 21.193 | 3.666 / 11.676 / 14.022 / 20.378 |
| 600 | K1e | 4.001 / 13.490 / 15.515 / 24.372 | 3.957 / 13.193 / 15.406 / 23.635 | 4.055 / 11.947 / 15.954 / 26.076 |
| 600 | K1f | 4.112 / 11.264 / 15.214 / 23.155 | 4.014 / 12.347 / 15.586 / 23.385 | 4.065 / 11.866 / 15.543 / 25.510 |
| 1500 | Job 37 | 7.521 / 16.801 / 25.422 / 39.151 | 7.835 / 16.524 / 27.782 / 40.083 | 7.682 / 16.080 / 26.072 / 45.360 |
| 1500 | K1e | 8.040 / 16.971 / 32.841 / 50.402 | 8.411 / 17.237 / 37.254 / 49.826 | 8.494 / 29.075 / 51.456 / 102.172 |
| 1500 | K1f | 7.883 / 16.959 / 32.319 / 51.946 | 7.914 / 16.887 / 31.563 / 47.663 | 8.132 / 17.073 / 32.682 / 58.702 |
| 3000 | Job 37 | 5.534 / 12.475 / 20.492 / 30.734 | 5.898 / 13.870 / 22.455 / 32.972 | 5.883 / 12.932 / 21.242 / 31.675 |
| 3000 | K1e | 6.158 / 14.326 / 29.841 / 41.259 | 6.497 / 15.815 / 30.393 / 48.923 | 6.825 / 14.115 / 30.802 / 42.684 |
| 3000 | K1f | 6.195 / 13.551 / 26.785 / 35.037 | 6.328 / 14.808 / 28.584 / 40.361 | 6.273 / 14.695 / 28.665 / 37.788 |
