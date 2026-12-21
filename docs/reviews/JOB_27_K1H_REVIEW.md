# Job 27 · K1h weapon making and attack styles

**Owner approved K1h on local `overhaul` and accepted the performance overrun for now.** Checkpoint `097f0ce`. [Phase 6](COMBAT_PHASE_6_REVIEW.md) covers helmet art. [Phase 4](COMBAT_PHASE_4_REVIEW.md) and [phase 5](COMBAT_PHASE_5_REVIEW.md) cover weapon models, the left cut and the bench. [Phase 7](COMBAT_PHASE_7_REVIEW.md) installs both approved A10 clips.

[Open the local clip gallery](../../scratch/k1h-review/review.html) · [Physical combat plan](../design/PHYSICAL_COMBAT.md#k1h-weapon-making-and-attack-styles)

## Owner feedback

The left-hand knife cut looked awkward and the tip entered the wielder's body. The owner also requested new weapon models and a redesigned Weapon Bench with weapon previews and resource icons alongside costs. These [visual and handling follow-ups](../design/PHYSICAL_COMBAT.md#k1h-follow-ups) remain open.

## Reviewed clips

Compare the thrust and sweep with the same flint spear, the light and heavy clubs, the left knife cut and right knife jab, then the two cleaver contacts. The clips run at two-thirds speed against a stationary adult. Damage numbers include impact speed and the target's resistance. A separate test rotates only the blade at fixed velocity to isolate the effect of alignment.

| Family | Bench order | NPC attacks |
|---|---|---|
| Spear | Crude wooden, flint-tipped wooden, crafted flint-tipped wooden, animal-tooth, dino-tooth | High and low thrusts and a right sweep |
| Club | Crude wooden, wooden, stone, bone, barbed bone | Overhead and both sides |
| Paired knives | Crude stone, flint, crafted flint, bone, obsidian | Jab, left and right cuts and a low cut |
| Cleaver | Crude stone, flint, crafted flint, bone, obsidian | Committed overhead and diagonal chops and a low cut |

- **Controls.** Use the existing arm buttons. Both knives can strike independently. A forward point stabs. A sideways spear applies blunt resistance. Knives and cleavers slash edge-first. A flat blade deals 48% blunt damage before resistance. This fraction is a tuning choice.
- **Long grip.** Hold both arms and thrust, then pull all the way back to shorten reach by 29 cm. Push through the thrust with that grip. Releasing T or R3 returns the hands to full reach. The clip shows mouse then gamepad.
- **Progression.** Twenty fixed recipes share four ladders. The first three grades unlock at gear tier I, bone blades and the animal-tooth spear at II, obsidian blades, the dino-tooth spear and the barbed bone club at III. The existing Bone Club stays at I for compatibility. Tooth recipes use bone. The Crafting Pit still takes queued orders. The bench makes one item at a time. Recipe tooltips show mass, length and grip.
- **Compatibility.** Stone Spear, Great Spear and War Club keep their IDs as the flint-tipped spear, crafted flint-tipped spear and Bone Club. Flint Dirk Pair and Obsidian Cleaver keep their existing slots. Gloom Club and Deep Shiv remain cave gear. No parts picker, save version change or durability. The fourteen new stock keys are optional. Level scaling uses the existing Chieftain strength and speed curves. Custom Battle uses recipe costs and class restrictions.
- **Art.** The grades reuse scaled family models and animation clips. Materials and silhouettes are shared, including the existing maul model for cleavers. Attack timing, physical reach, inertia and contact behaviour vary. The blade edge uses a grip-relative axis, so model detail is an approximation.

## Verification

```powershell
& "$env:TEMP/cfo10w30/run-case.ps1" -Id $id -Project $PWD.Path -QuitFrames 60000 -Script "res://scripts/tools/$script" -CaseArgs @($argument)
```

Omit `-CaseArgs` for a blank argument. For the review add `-GodotExtra @("--write-movie","$PWD/scratch/k1h-film.avi")`. The runner serializes Forward+ Vulkan sessions with isolated application data. Each passing row requires exit 0, a pass marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines in console.log and stderr.log. First-person count uses individual PASS lines. The existing warmup material and shutdown resource warnings remain.

| Script | Case argument | Runner ID | Passed |
|---|---|---|---:|
| `verify_chieftain_combat.gd` |  | k1h-g1 | 43 |
| `verify_held_melee.gd` |  | k1h-g2 | 72 |
| `verify_held_melee.gd` | --cave | k1h-g3 | 68 |
| `verify_first_person_pov.gd` | --skinned-tribesman-trial | k1h-g4 | 178 |
| `verify_opening_cavern.gd` |  | k1h-g5b | 293 |
| `verify_cave_expedition.gd` |  | k1h-g6 | 162 |
| `verify_player_gathering.gd` |  | k1h-g7 | 90 |
| `verify_boss_mechanics.gd` |  | k1h-g8 | 63 |
| `verify_custom_battles.gd` |  | k1h-g9b | 179 |
| `verify_custom_battles.gd` | --large-ui | k1h-g10b | 179 |
| `verify_world_prompts.gd` |  | k1h-g11 | 63 |
| `verify_physical_combat.gd` |  | k1h-fullb | 117 |
| `verify_physical_combat.gd` | --movie-k1h | k1h-film | 118 |

### What the runs exercised

- `k1h-test` with `--k1h-only` and `k1h-film` with `--movie-k1h` each passed 118 checks. The bench test used the drawer Craft buttons and Armory selector for each grade and checked stock and equipment. It also tested tier refusal, NPC attack choices, level 1 versus 11 force and push, fixed-motion edge alignment, mouse and gamepad grip. Head mass alone changed the speed cap from 11.52 to 10.20 rad/s. Added haft length alone changed forward reach from 0.84 to 1.00 m.
- The clip harness sends mouse button, drag and release events against a stationary sparring partner. The grip clip sends both mouse + T and triggers + R3. The second camera pass moves closer to the knives. The bench clip scrolls the recipe list and ends at the equipped weapon. The same older models can be hard to distinguish, particularly a heavy club versus a cleaver.
- The first Waking Hollow run failed in the gallery and subsequent progression checks. Removing a provisional 25% haft penalty kept the blunt classification and restored the encounter. The rerun passed with the original swing limit, including F9, F10 and cold Continue.
- The first large-UI run tested Pause after a combat interval in which the results card can already have hidden the HUD. The verifier now checks live visibility before Charge at both scales. It still checks the 15-second clock hold and the HUD disappearing at results.
- **Separate equipment suite remains red.** `verify_equipment_system.gd` in `k1h-equip2` exited 1 with 400 passes and five failures. All fourteen new counts survived warm and cold loads. Missing counts were accepted and a fractional count was rejected. The baseline `k1h-baseline-equip` on an exported `097f0ce` exited 1 with 328 passes and the same five failures. In both views the world bow fails arrow alignment and hand placement. The legacy War Club tap test measures 0 instead of 6.63 m/s. These checks remain in place.

| Review strike | Landing | Speed (m/s) | Momentum (N s) | HP lost |
|---|---|---:|---:|---:|
| Flint-tipped spear | Stab | 4.91 | 10.15 | 17.5 |
| Flint-tipped spear | Haft | 8.50 | 12.33 | 15.2 |
| Crude wooden club | Blunt | 4.86 | 6.51 | 5.0 |
| Barbed bone club | Blunt | 7.78 | 28.20 | 38.8 |
| Bone knife, left | Slash | 3.88 | 3.14 | 8.1 |
| Obsidian knife, right | Stab | 5.01 | 4.84 | 20.1 |
| Crafted flint cleaver | Slash | 4.95 | 14.13 | 17.4 |
| Crafted flint cleaver | Flat | 4.67 | 13.33 | 12.6 |

All eight contacts measured below the 3 cm penetration limit.

## Cost

Three runs before and after on this laptop with the same runner and `-Realtime -Script res://scripts/tools/benchmark_campaign_frames.gd -CaseArgs @('--scenario=custom-caps','--warmup=45','--samples=180')`. IDs `k1h-ab-pre-1` through `-3` and `k1h-ab-post-1` through `-3`. The original reference logs are `j37fix-48-bench{points}-r{run}`. Compare the median of three runs to Job 37 physics median plus 0.5 ms and observed wall median and p95 ranges. The spectator benchmark measures battles without player input.

**Missed all nine Job 37 limits.** Before K1h all three physics medians were within budget and all six wall measurements were outside their ranges. Physics medians increased by 0.319–0.396 ms, exceeding the ceilings by 0.313, 0.219 and 0.293 ms respectively. At 1,500 points the wall median rose 3.412 ms and p95 rose 11.978 ms. Individual post-change 1,500-point wall p95s ranged from 52.181 to 73.768 ms. The runs do not isolate how much of the change is due to weapons. The owner accepted this overrun for K1h only. The Job 37 limits remain unchanged.

| Points | ms | Job 37 | Before | After | Change | Job 37 limit | Result |
|---:|---|---:|---:|---:|---:|---:|---|
| 600 | Physics median | 3.580 | 4.059 | 4.393 | +0.334 | ≤ 4.080 | Miss |
| 600 | Wall median | 14.022 | 16.626 | 16.517 | -0.109 | 13.880–14.069 | Miss |
| 600 | Wall p95 | 21.193 | 24.766 | 26.755 | +1.989 | 20.378–22.482 | Miss |
| 1500 | Physics median | 7.682 | 8.005 | 8.401 | +0.396 | ≤ 8.182 | Miss |
| 1500 | Wall median | 26.072 | 33.483 | 36.895 | +3.412 | 25.422–27.782 | Miss |
| 1500 | Wall p95 | 40.083 | 52.280 | 64.258 | +11.978 | 39.151–45.360 | Miss |
| 3000 | Physics median | 5.883 | 6.357 | 6.676 | +0.319 | ≤ 6.383 | Miss |
| 3000 | Wall median | 21.242 | 28.044 | 30.005 | +1.961 | 20.492–22.455 | Miss |
| 3000 | Wall p95 | 31.675 | 41.755 | 41.145 | -0.610 | 30.734–32.972 | Miss |

Each run lists physics median / physics p95 / wall median / wall p95 in ms.

| Points | Build | Run 1 | Run 2 | Run 3 |
|---:|---|---|---|---|
| 600 | Job 37 | 3.580 / 12.354 / 14.069 / 22.482 | 3.558 / 12.251 / 13.880 / 21.193 | 3.666 / 11.676 / 14.022 / 20.378 |
| 600 | K1g | 4.059 / 13.042 / 16.626 / 24.766 | 4.175 / 12.531 / 16.650 / 26.072 | 4.017 / 12.611 / 15.137 / 21.548 |
| 600 | K1h | 4.845 / 18.207 / 20.317 / 43.269 | 4.393 / 13.050 / 16.482 / 24.998 | 4.372 / 13.659 / 16.517 / 26.755 |
| 1500 | Job 37 | 7.521 / 16.801 / 25.422 / 39.151 | 7.835 / 16.524 / 27.782 / 40.083 | 7.682 / 16.080 / 26.072 / 45.360 |
| 1500 | K1g | 8.287 / 16.570 / 33.758 / 52.280 | 7.999 / 16.523 / 33.483 / 52.566 | 8.005 / 14.035 / 31.514 / 50.208 |
| 1500 | K1h | 8.401 / 18.719 / 36.895 / 64.258 | 8.127 / 16.859 / 34.091 / 52.181 | 8.740 / 21.924 / 44.632 / 73.768 |
| 3000 | Job 37 | 5.534 / 12.475 / 20.492 / 30.734 | 5.898 / 13.870 / 22.455 / 32.972 | 5.883 / 12.932 / 21.242 / 31.675 |
| 3000 | K1g | 6.750 / 15.460 / 29.509 / 45.174 | 6.243 / 14.009 / 28.044 / 38.707 | 6.357 / 13.787 / 27.620 / 41.755 |
| 3000 | K1h | 6.659 / 14.662 / 29.635 / 41.145 | 6.869 / 18.318 / 35.118 / 59.591 | 6.676 / 14.534 / 30.005 / 38.215 |
