# P7A · Before owner playtesting

Local review on `job/p7a-preplay`. The worktree starts from P6 `d1b7457` with the P7 working files and P2 gameplay and verifier changes that were reviewed together. The earlier worktrees remain separate. No new art, audio, dependencies, Faith setting or save version. The P2 audio document remains outside this tree.

## What changed

- **The Waking Hollow.** Skip still asks before granting the starter package while the valley is held. Outside, Hide dismisses the guide. The completed fight, Barrius decision and Chronicle stay intact. The first Campfire still activates two regions with the extra night. Players who choose an early skip still start at pressure 1. Existing saves already marked skipped are left as stored.
- **Ash Horn.** Returning to checkpoint while the mask breaks starts the Ascendant at full health. Reloading a mid-transformation save still plays the remaining transition. The boss bar carries phase and attack tells. The duplicate phase popup, active boss nameplate and den title no longer compete for that space. The route arrow fades away during combat and returns for navigation. Reduced motion hides it immediately.
- **Ammunition.** Empty-handed players get recovery advice and can skip the hide target. A nearby unobstructed gold-bound shaft gets a marker up to 14 m away. The existing pickup range stays 2.25 m. Camera transitions immediately sync the rack, including the HUD button and the rebound view key. Save v5 retains the newest 16 recoveries in order, including paid throws restored at their launch points. No optional fields were added.
- **Colony and map.** Foragers recorded as UNARMED now require the same default weapon exchange as a blank slot. A Spearman costs one spear. Warhorn remains independent of that exchange. The two nearest qualifying regions are selected as before. Higher pressure wins for tracking and equal pressure uses the stable site ID. The scout report names the same target as the map.
- **Physical control.** A diagonal downward stroke was bringing the point straight back before the manual thrust lock, which missed a short animal in third person. To begin a straight draw, downward movement must exceed four times sideways movement. Forward thrusts and ongoing guidance keep the previous tolerance. This gives the player a downward aiming gesture while preserving a mouse-only draw and push. The mouse still drives a physical weapon through its own momentum and contact constraints. No magnetism, hit-volume, impact speed, damage or knockback tuning.

## Verification

Linux Mint, Godot 4.8 Forward+ Vulkan on RTX 3060 Ti. Use the [Linux runner](../VERIFICATION.md#linux-forward-runner) from the intended worktree. After sourcing `~/Godot/4.8-stable/cf-qa-env.sh`, a representative opening run is

```bash
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -QaRoot /tmp/cfo10w30 -Project '$PWD' -Id 'p7a-opening-$(date +%s%N)' -QuitFrames 60000 -Script res://scripts/tools/verify_opening_cavern.gd -CaseArgs @('--capture-review')"
```

One GPU process at a time. Each accepted run requires exit 0, its own marker and clean console and stderr streams. The first large UI run stopped without an exit file and was repeated in fresh application data. The first Hollow Jaw run failed five connected thrust and knockback assertions. The unchanged cave test passed all 162 checks after the aiming correction. Contact occurred on frames 7 and 6 in third and first person, respectively. The hyena moved 0.45 m on open ground and stopped 0.55 m from the wall. P2 and K1j passed again after that change.

- `verify_opening_cavern --capture-review` covers both Barrius outcomes, guide dismissal, save and reload, early Skip, the first Campfire, pressure, the empty bundle, recovery reach, the mask break, checkpoint and active encounter HUD.
- `verify_p4` and `--large-ui` exercise the rack, quick throws, E recovery, the equipped card, campaign reload, practice and Arena loans. The camera test leaves the screenshot callback before sending input, then checks the rack in the same input event. A separate round trip verifies drop identity at capacity and the next eviction.
- `verify_colony_upkeep` exercises overcrowding, zero and one spear in stock and H mobilisation. `verify_p7` exercises both patrol controls, sorted save keys, higher pressure, conquest and reload. Campaign UI and fog ran at both scales.
- Other coverage includes the P1 audio suite, P3 last-survivor pressure, physical combat (`--p2-only`, `--k1j-only`, `--k1i-only`), first-person POV, world prompts, campaign save, Custom Battle, Wild Bands, Arena, bosses, cave expedition, threshold, persistence, shrine encounter, world systems, economy, wildlife, Chieftain, tactical and downed combat.

## What still needs a player

Check how easy it is to lower the spear toward a short animal and then make a straight thrust, especially with a shield. Test repeated camera changes after a throw, the clarity of the empty-bundle prompt, and the transition from the duel to finding the loot. Keep the P8 hands-on verdict open. No Windows run was performed.

## Linux results

The audit accepted 35 verifier runs across 26 verifier scripts and four realtime benchmark runs. Repeat runs are counted separately. The final opening run passed 436 checks. Other passes include 119 ammunition checks with large UI, 66 infestation checks, 430 campaign save checks and 182 Custom Battle checks. The gallery, original frames, run IDs, exact commands and logs are in the external `p7a-preplay` QA folder. The final mask and Ascendant captures show a clear boss bar and no ground arrow during combat.

The comparison used `benchmark_campaign_frames.gd` with `-Realtime` and 1,500 samples per case on the combined review tree before P7A and the P7A worktree after. Times are wall-frame milliseconds.

| Scenario | p95 before → after | p99 before → after | Peak before → after | Frames over 16.7 ms before → after |
|---|---:|---:|---:|---:|
| `--scenario=custom-1500` | 12.52 → 11.26 | 15.21 → 12.89 | 19.45 → 17.64 | 7 → 1 |
| `--scenario=chieftain-melee --k1j` | 11.84 → 10.60 | 14.36 → 12.16 | 23.02 → 14.71 | 3 → 0 |

Both samples stayed below 16.7 ms at p99. Treat these as individual observations. The melee runs landed 11 and 10 hits respectively, and the benchmark does not establish a repeatable speedup.
