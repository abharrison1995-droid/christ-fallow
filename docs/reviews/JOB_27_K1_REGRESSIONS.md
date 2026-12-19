# Job 27 · K1 regression review

## First failing stage

**K1f (`db6465c`) broke all three suites** when it enabled physical combat by default on foot. Counts below are failed checks. K1i is the [31A baseline](JOB_31A_REVIEW.md).

| Revision | Cave threshold / 194 | Shrine encounter / 45 | Downed combat / 30 |
|---|---:|---:|---:|
| K1b `847e305` | 0 | 0 | 0 |
| K1e `132bcf9` | 0 | 0 | 0 |
| K1f `db6465c` | 20 | 4 | 1 |
| K1g `097f0ce` | 20 | 4 | 1 |
| K1i `1e1a4fa` | 20 | 4 | 1 |

Each midpoint used `git archive` under `%TEMP%` with a copy of this checkout's `.godot`. Runner IDs were `p2reg-<revision>-<suite>` with the `verify_` prefix omitted. The exports have been removed.

## What changed

- **Approaches.** W turns and S retreats could leave the core driving into the rock after the capsule stopped. The uphill step still lifted the capsule. The wall now transfers its normal impulse to the core and a blocked climb snaps back to the floor. On reversals the ground motor gets the new direction immediately. Balance measures slip against capsule travel outside the shove window. When a placement clears velocity during a walk, the controller compares the new position with the last position after floor snap and resets the old gait. This prevents a first-person approach from inheriting the preceding retreat. The cave checks and shrine walking checks are unchanged.
- **Shrine guard.** X now kicks and the cave torch occupies the shield hand. The verifier uses combat look, the bound right arm and a diagonal drag to put the spear across the paw. It requires one real GUARD contact and the original damage reduction. A miss cannot pass.
- **Finisher.** K1f kept the 2.1 m cleave setup when it switched to a physical thrust. The tip fell about 35 cm short of the prone chest. The verifier keeps the cleave eligibility check, steps in with W and aims from the new eye position. It still checks the ally, the kill, 18 XP and no second award.
- **Gallery.** Three full runs missed one or both hyenas and failed the three dependent save checks. A scratch trace (`p2reg-gallery1`) showed the tip still 33 cm right of the body at release. The old click completed its swing automatically. K1f switched to a held drag. Releasing the arm ends physical contact. The spear input now holds through centre for 25 frames instead of 22, breaking on damage as before. Fists, distance, aim, attempt count and assertions are unchanged.
- **Projectile cleanup.** `p2reg-final-custom_battles` printed 179 passes but failed the log check. During a wounded rig rebuild K1i passed a freed projectile to a typed helper. The cleanup now checks validity before the call. `p2reg-cleanup` freed the old rig, cleared stale and live attachments twice and verified removal.

**Combat north star.** Footwork brings the weapon within real reach and contact decides the hit. The player's swing and follow-through remain untouched.

**Owner art note for phase 4.** The Dino Tooth Spear reads as two weapons in the 31A wall capture. It shares one `great_spear.glb` with the Great Spear. Check the angled trim and point silhouette when giving it a distinct model.

## Verification

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id "p2reg-$id" -Project $project -QuitFrames 60000 `
  -Script "res://scripts/tools/verify_$suite.gd" -CaseArgs $flags
```

IDs below omit `p2reg-`. For the working tree, `$project` was `C:\Users\Typhoon v1\Desktop\christ-fallow`. Each pass required exit 0, the suite pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in either console or stderr. Godot also reports null materials during model warmup and resources still in use at shutdown, both seen on K1b.

| Flow | Runner ID suffix and result |
|---|---|
| Turns, backpedals, shrine approach, guarded swipe and prone finisher | `confirm-threshold` 194, `confirm-shrine` 45 (3.8 damage vs 20.1), `confirm-down` 30 |
| First person, held attacks and parry | `confirm-pov` with `--skinned-tribesman-trial` passed, `confirm-plain` 117, `confirm-spears` with `--movie-31a --only=spears` without movie output 72, `final-chief2` 48 |
| Held melee in camp and cave | `confirm-camp` 72, `confirm-cave` with `--cave` 68 |
| Waking Hollow through F9, F10, Continue, Brok, founding and Skip | `final-opening2` 293 |
| Expedition, gathering and bosses | `confirm-cave_expedition` 162, `confirm-player_gathering` 90, `confirm-boss_mechanics` 63 |
| Custom battles and prompts | `final-custom2` 179, `final-large` with `--large-ui` 179, `final-world_prompts` 63 |
| Tactics, mobility and physical handoff | `final-tactical_combat` 34, `final-combat_mobility` 111, `final-k1e` with `--k1e-only` 29 including W body lead, jump, plunge, landing, kick, both grips and clinch HUD |

The live diagonal parry missed once in `final-chief`, as it did in phase 1. The unchanged rerun passed. The gallery trace above was diagnostic only. Its early teardown also logged a freed title access. The full 293-check run completed normally.
