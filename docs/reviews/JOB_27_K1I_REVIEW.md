# Job 27 · K1i ranged weapons in physical combat

**Owner approved K1i on local `overhaul`** · 18 Dec 2026 · based on `05a18f5`. The owner accepted the performance overrun for now. [Phase 7](COMBAT_PHASE_7_REVIEW.md) installs both approved A10 clips.

[Open the twelve local clips](../../scratch/k1i-review/review.html). The viewer plays the footage at two-thirds speed. Use the arrow keys to compare the first three throws. Review files stay in scratch.

## What to compare

- **F, held fast and held slow** use the same dino-tooth javelin and 5 m lane. F keeps a fixed horizontal launch speed. Hold middle mouse or Y, pull back, then sweep forward and release. The speed comes from forward displacement of the simulated hand over time with a 3.65 leverage factor. The physical wrist supplies the origin when available. The throw uses the driven arm trajectory, so it does not measure a free Jolt wrist after collision. A weak or unchambered release cancels.
- **Side views** show the same input path with Y and an observer camera. The target is on the shoulder camera's ground ray. On foot the bow, javelin and sling aim 1.10 m above the selected ground point. At the old 0.80 m height a thin ray could pass between the thighs. The mounted offset stays unchanged.
- **Bow** keeps draw and release. The rig follows the existing A8 arrow, feather-end nock and two string segments during draw. The constrained pose remains visible while the physical arms track it. Damage interrupts an aiming NPC.
- **Sling** uses left mouse, middle mouse or Y. Aim first and circle in either direction. Angular speed sets power. The HUD indicates the forward release window (±0.20 radians). Outside that window the stone departs along the offset tangent. Right-click cancels a held shot.
- **Shield, deflection and armour** use controlled incoming trajectories. Both shafts remain on the raised wood shield for zero HP loss. The spear intercepts an arrow only when their paths intersect, per the owner's Q9 decision. The second arrow passes a metre above. A shallow arrow glances off the bone helm. Deflected projectiles remain visible briefly and cannot hit again.

## Equipment and physics

Five javelins follow the spear ladder. Thrown masses are 0.43, 0.57, 0.72, 0.87 and 1.04 kg. Leaf, hide and reinforced hide slings throw 0.30, 0.48 and 0.68 kg stones. Arrows weigh 0.085 kg. These are gameplay tuning values. The original `BARBED_JAVELIN` and `RAWHIDE_SLING` IDs keep their existing stocks. Six optional integer stocks default to zero in older v5 saves. Recipes use bone for the tooth grades. Existing javelin and sling models are reused. The K1h weapon art, knife clearance and bench work, Job 31 arms and K1g helmet art remain open.

Shots stay ray-stepped. The closest physical capsule, raised shield or held weapon determines contact. A hit applies mass × impact speed at the struck part, reduced by armour transfer, with K1d balance and stamina deciding the fall. Embedded shafts on physical bodies follow the struck part. Tier B/C keep zone testing. Engaged ranged NPCs can use spare Tier A slots behind melee within the same cap of six. Mounted combat, wildlife bodies and boss-specific shots retain their separate rules.

## Verification

```powershell
& "$env:TEMP/cfo10w30/run-case.ps1" -Id $id -Project $PWD.Path -QuitFrames 60000 -Script "res://scripts/tools/$script" -CaseArgs @($argument)
```

Omit `-CaseArgs` for an empty argument. The film adds `-GodotExtra @("--write-movie","$PWD/scratch/k1i-film.avi")`. Each passing case has exit 0, a suite pass marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines across console.log and stderr.log. First-person counts use individual PASS lines. The existing material and shutdown resource messages remain.

| Script | Case argument | Runner ID | Passed |
|---|---|---|---:|
| `verify_chieftain_combat.gd` |  | k1i-g1 | 43 |
| `verify_held_melee.gd` |  | k1i-g2 | 72 |
| `verify_held_melee.gd` | --cave | k1i-g3b | 68 |
| `verify_first_person_pov.gd` | --skinned-tribesman-trial | k1i-g4 | 178 |
| `verify_opening_cavern.gd` |  | k1i-g5 | 293 |
| `verify_cave_expedition.gd` |  | k1i-g6 | 162 |
| `verify_player_gathering.gd` |  | k1i-g7 | 90 |
| `verify_boss_mechanics.gd` |  | k1i-g8 | 63 |
| `verify_custom_battles.gd` |  | k1i-g9b | 179 |
| `verify_custom_battles.gd` | --large-ui | k1i-g10 | 179 |
| `verify_world_prompts.gd` |  | k1i-g11 | 63 |
| `verify_physical_combat.gd` |  | k1i-full | 117 |
| `verify_physical_combat.gd` | --movie-k1i | k1i-film | 68 |
| `verify_projectile_impacts.gd` |  | k1i-proj2 | 13 |
| `verify_tactical_combat.gd` |  | k1i-tact | 34 |
| `verify_physical_combat.gd` | --k1h-only | k1i-bench-ui | 134 |

The film sends presses, drags and releases through the controller and checks the HUD, launch and HP change. It also checks Y rebound to F4, a weak release, right-click cancellation, a mistimed sling, arrow attachment after movement, a near miss over the weapon and a spoiled NPC draw. Four stationary unobstructed NPC attacks landed at 4, 7, 10 and 12 m using the existing attack routine. These are controlled range checks. They do not estimate accuracy against moving targets in a crowd.

**Equipment exception.** `verify_equipment_system.gd` (`k1i-equip2`) exited 1 with 470 passes. All six new stocks survived warm and cold reloads. The four world bow alignment and hand checks that failed in K1h passed. The pre-existing War Club tap test still measured 0.000 m/s against 6.630 expected. See the [K1h baseline](JOB_27_K1H_REVIEW.md#what-the-runs-exercised). The test is unchanged.

The first standard Custom Battle price check encountered recipe dictionaries in the verifier where integer point totals belonged. The corrected checks use 5, 5, 15 and 30 points for the four new javelins and 5 and 15 for the two new slings. The game’s pricing formula is unchanged.

## Recorded shots

| Clip | Speed (m/s) | Part | Impulse (N s) | HP lost |
|---|---:|---|---:|---:|
| [bow](../../scratch/k1i-review/k1i-bow.webp) | 34.0 | Hips | 2.91 | 15.6 |
| [bow-key](../../scratch/k1i-review/k1i-bow-key.webp) | 34.0 | Hips | 2.90 | 15.6 |
| [quick](../../scratch/k1i-review/k1i-quick.webp) | 32.1 | Hips | 33.68 | 20.6 |
| [held](../../scratch/k1i-review/k1i-held.webp) | 36.4 | Hips | 37.87 | 26.9 |
| [slow](../../scratch/k1i-review/k1i-slow.webp) | 11.3 | Hips | 11.74 | 5.0 |
| [held-key](../../scratch/k1i-review/k1i-held-key.webp) | 36.4 | Spine | 20.90 | 18.4 |
| [sling](../../scratch/k1i-review/k1i-sling.webp) | 31.8 | Hips | 21.61 | 17.8 |
| [sling-key](../../scratch/k1i-review/k1i-sling-key.webp) | 24.1 | Hips | 11.73 | 9.3 |

## Cost

```powershell
1..3 | ForEach-Object {
    & "$env:TEMP/cfo10w30/run-case.ps1" -Id "k1i-ab-$phase-$_" -Project $PWD.Path -QuitFrames 60000 -Realtime -Script res://scripts/tools/benchmark_campaign_frames.gd -CaseArgs @('--scenario=custom-caps','--warmup=45','--samples=180')
}
```

Run with `$phase` set to `pre` on K1h and `post` on K1i. Each row compares medians across three runs on this laptop. Change is relative to K1h. The limits use Job 37's Godot 4.8 physics median plus 0.5 ms and the observed spread of its wall runs.

**All nine Job 37 limits were exceeded.** Before K1i, all six wall measures were already outside their historical spreads. The largest change against K1h is the 1,500-point wall p95, up 12.728 ms. Individual K1i runs there ranged from 50.007 to 84.343 ms. At 3,000 points even the incremental physics change exceeds 0.5 ms. These measurements do not isolate the cause. The owner accepted this overrun for now on 18 Dec 2026. The performance limits remain unchanged.

| Points | ms | Job 37 | Before | After | Change | Job 37 limit | Result |
|---:|---|---:|---:|---:|---:|---:|---|
| 600 | Physics median | 3.580 | 4.026 | 4.327 | +0.301 | ≤ 4.080 | Miss |
| 600 | Wall median | 14.022 | 15.674 | 17.090 | +1.416 | 13.880–14.069 | Miss |
| 600 | Wall p95 | 21.193 | 24.182 | 27.307 | +3.125 | 20.378–22.482 | Miss |
| 1500 | Physics median | 7.682 | 8.138 | 8.201 | +0.063 | ≤ 8.182 | Miss |
| 1500 | Wall median | 26.072 | 33.853 | 36.185 | +2.332 | 25.422–27.782 | Miss |
| 1500 | Wall p95 | 40.083 | 51.460 | 64.188 | +12.728 | 39.151–45.360 | Miss |
| 3000 | Physics median | 5.883 | 6.307 | 6.885 | +0.578 | ≤ 6.383 | Miss |
| 3000 | Wall median | 21.242 | 29.058 | 30.514 | +1.456 | 20.492–22.455 | Miss |
| 3000 | Wall p95 | 31.675 | 40.860 | 42.702 | +1.842 | 30.734–32.972 | Miss |

Each run lists physics median / physics p95 / wall median / wall p95 in ms.

| Points | Build | Run 1 | Run 2 | Run 3 |
|---:|---|---|---|---|
| 600 | Job 37 | 3.580 / 12.354 / 14.069 / 22.482 | 3.558 / 12.251 / 13.880 / 21.193 | 3.666 / 11.676 / 14.022 / 20.378 |
| 600 | K1h | 4.243 / 13.598 / 16.197 / 28.841 | 4.026 / 12.843 / 15.578 / 23.448 | 3.974 / 12.852 / 15.674 / 24.182 |
| 600 | K1i | 4.400 / 17.202 / 18.111 / 33.285 | 4.318 / 13.547 / 17.090 / 27.307 | 4.327 / 13.115 / 16.511 / 26.588 |
| 1500 | Job 37 | 7.521 / 16.801 / 25.422 / 39.151 | 7.835 / 16.524 / 27.782 / 40.083 | 7.682 / 16.080 / 26.072 / 45.360 |
| 1500 | K1h | 8.208 / 16.588 / 32.844 / 51.460 | 8.088 / 16.472 / 33.924 / 51.824 | 8.138 / 17.274 / 33.853 / 50.407 |
| 1500 | K1i | 8.303 / 15.795 / 31.410 / 50.007 | 8.201 / 19.475 / 36.185 / 64.188 | 8.031 / 22.178 / 39.242 / 84.343 |
| 3000 | Job 37 | 5.534 / 12.475 / 20.492 / 30.734 | 5.898 / 13.870 / 22.455 / 32.972 | 5.883 / 12.932 / 21.242 / 31.675 |
| 3000 | K1h | 6.307 / 14.414 / 28.127 / 40.860 | 6.275 / 13.544 / 29.058 / 38.907 | 6.452 / 18.900 / 32.182 / 63.925 |
| 3000 | K1i | 6.545 / 14.125 / 29.817 / 39.170 | 6.937 / 16.241 / 33.597 / 55.898 | 6.885 / 15.006 / 30.514 / 42.702 |
