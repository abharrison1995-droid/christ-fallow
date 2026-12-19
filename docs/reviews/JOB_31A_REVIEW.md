# Job 31A · First-person arms and recovery

**Approved, 19 Dec 2026.** Local `overhaul`, checkpoint `1e1a4fa`. A10 remains outstanding.

## Phase 1 follow-up · 19 Dec 2026 · awaiting approval

[Long spear](../../scratch/p1arms/wall-dino_tooth_spear.mp4) · [Wooden Club](../../scratch/p1arms/wall-wooden_club.mp4) · [Adult Chieftain for scale](../../scratch/p1arms/wall-side.mp4). Quarter speed. I checked the [spear](../../scratch/p1arms/wall4-dino_tooth_spear.jpg), [club](../../scratch/p1arms/wall4-wooden_club.jpg) and [side](../../scratch/p1arms/wall4-side.jpg) contact sheets. The first-person shots face Splitstone at close range, so the scale view is separate.

Use the runner below with IDs prefixed `p1arms-` and `verify_physical_combat.gd --movie-31a`. Broad profile, 60 fps. Only `wall4` used movie output.

- `wall4 --only=walls` passed 76 checks. Hold RMB, add LMB for a shared grip, use T and push into the wall, then release. All eight frames use their own mesh point, including both dirks. The largest measured tip error at release rounded to 4 mm. The shaft now slides through both palms when rock leaves too little room. Peak Stone Spear wrist travel fell from 6.08 to 2.48 cm in the matched sequence (`main3`, 68 checks). The standalone wall sequence measured 3.70 cm for Stone Spear and peaked at 4.94 cm for War Club.
- `inputs1 --only=interrupts --faith-enabled` used the default profile and passed 11 checks. Three ticks after release, Q and E each cleared the gripping arm’s return and the HUD showed Holding. X drives the legs. N started the blessing cooldown and only lifts the first-person arms. A new RMB tree swing replaced the return and harvested once.
- `trace5` through `trace24` ran `--only=spears --trace-spears` without movie output in the original Great → Dino Tooth → Crude → Stone → Animal-Tooth order. All 20 passed 72 checks each. The 1,040-line [frame logs](../../scratch/p1arms/trace5.log) were identical. Filter `SPEAR` lines by take and nonzero `loss=` for arm, camera, aim, world readiness, stroke, slide, rock memory, tip, HP, bone and landing. Each take starts without a solid arm and creates one on press. One hit per take, none before tick 38 or after release. Animal-Tooth struck Head with the haft at tick 49 and UpperArm.R with the point at tick 42. The original early hits remain unexplained.

**Phase 1 gates.** Use the shared runner below with `verify_<suite>.gd`. All passes had exit 0, the pass marker and no failure, script error or parse error in either log. The [case list](../../scratch/p1arms/gates.ps1) records the arguments.

- Passed `first_person_pov --skinned-tribesman-trial` (179), `physical_combat` (117 and 72 with `--movie-31a --only=spears`), `chieftain_combat` (48), `held_melee` (72 camp, 68 with `--cave`), `opening_cavern` (293), `cave_expedition` (162), `player_gathering` (90), `boss_mechanics` (63), `custom_battles` (179 each default and `--large-ui`) and `world_prompts` (63).
- POV missed the shadow settling after knockback once and passed unchanged on `pov2`. Chieftain missed the diagonal parry on three runs and the live blade and third-person thrust on another. Both `chiefBroad` and default `chief5` passed unchanged. These intermittent results remain unresolved.
- Opening Cavern missed the whelp finish and five dependent save checks three times. Adding forward input also missed. A probe showed subsequent hooks passing high. The verifier now aims the original hook at the posed head, keeping the same distance, attempts and assertions. `wake5` passed through F9/F10, Continue, Brok, founding, Skip and the valley start.
- The only remaining failures matched the saved `1e1a4fa` messages exactly. `cave_threshold` failed 20/194, `shrine_encounter` 4/45 and `downed_combat` 1/30.

**North star.** The visible grip now follows the physical stop and gives way to grabs. Mouse drive, momentum, damage and whole-body motion are unchanged.

## Spear sweeps and thrusts

[Review ten spear clips](../../scratch/31a-spear-motion/review.html). The club, cleaver and knife swings and the [palms-down spear grips](../../scratch/31a-spear/review.html) have owner approval. The owner approved the spear sweeps and thrusts with the rest of Job 31A.

The Crafted Flint and Dino-Tooth spears share one shaft transform for both hands. The right hand sits at the rear. The left stays 29 cm forward through windup, contact, release and recovery. A full draw slides the closed grip along the shaft with the physical motor. The other three spears start with the left hand free. Their optional two-hand hold and shield controls remain available. The changes are confined to first-person presentation and verification. A10 remains outstanding.

Use the shared Vulkan runner with `scripts/tools/verify_physical_combat.gd --movie-31a --only=spears --chieftain-body=broad --chieftain-skin=deep --chieftain-attire=hearth_ochre` and 60 fps movie output. Each take starts at rest. RMB holds the spear, with LMB added for long spears. Drag out and across for a sweep, or hold T and pull back then drive forward for a thrust. Contact marks the first HP loss. Release marks button-up.

The final capture (`j31a-spears2`) passed 72 checks. All five sweeps landed with the shaft and all five thrusts with the point. Palm centres stayed in frame and the largest shaft or spacing error was below 0.02 mm. After take-up, the displayed tip stayed within 2.3 mm of the physical tip before button-up. The initial full run (`j31a-spears1`) recorded early hits and later HP changes in the two Animal-Tooth takes. With the same distances, a fresh run with that weapon first and explicit button and thrust checks did not reproduce those hits. The cause is unconfirmed. Combat and damage rules are unchanged.

The first-person suite (`verify_first_person_pov.gd --skinned-tribesman-trial`, `j31a-spearpov1`) passed 179 checks. In the first recovery run (`j31a-spearmain1`), a cave wall deflected the returning short spear by 11.86 cm at the wrist in one frame. The first adjustment missed a bounce that cleared the rock before release. The viewmodel now remembers the stop through the hold and allows more time for this return. The final recovery run (`j31a-spearmain3`, same command without `--only=spears` or movie output) passed 68 checks, including the shield, both orders of staggered button release on both long spears, and the cave wall. The largest wrist step on wall recovery fell to 6.08 cm. The three successful suites exited 0 with pass markers and no failure, script error or parse error lines. The gallery test exercised 1,040 frames, contact, release, single steps and quarter speed.

## Earlier static grip decisions and swing review

[Watch the on-foot swings](../../scratch/31a-swings/review.html) or [compare the five spear grips](../../scratch/31a-spear/review.html). The club, cleaver and knife ready poses, swings and spear stills were approved. The spear study turns both palms down over long shafts and the right palm down on short shafts. These stills were captured in scratch before implementation.

The first-person pose follows the physical tip. Each palm has a fixed position and orientation on its own handle. The leading right hand and rear left hand move together on the heavier weapons. At close range the wrists fold around the stopped head to make room for the hands. Release ends contact immediately and eases back to ready over 0.28 seconds. The cleavers still use the shared maul model, so the intended cutting face has no distinct blade.

Run `scripts/tools/verify_physical_combat.gd` with `--movie-31a --only=swings --chieftain-body=broad --chieftain-skin=deep --chieftain-attire=hearth_ochre` through the shared Vulkan runner, with movie output at 60 fps. The review equips each weapon, raises it with RMB (both buttons on heavy weapons), draws outward, sweeps inward toward a sparring partner, releases and waits for the ready pose. A separate LMB take covers the left Flint Dirk. Contact jumps to the first HP loss. Release jumps to button-up. Use the arrow keys to inspect either transition.

The recorded run (`j31a-swingall`) passed 140 checks across 18 takes and 1,728 frames. Maximum movement within a handle was 0.075 mm and maximum twist was 0.056 degrees. From frame 34 until release the displayed strike point stayed within 4.2 mm of the physical tip. These measurements cover the recorded on-foot attacks. The gallery playback test exercised all frames, contact, release, single stepping and quarter speed.

The first close-range test showed that the second hand could move abruptly on an early shoulder stop. The final limiter considers both grip positions. Replacing `--only=swings` with `--only=swing-close` (`j31a-closew2`) moved the partner 27 cm closer and passed 34 checks with the Wooden Club, Bone Club, both Flint Dirks and Obsidian Cleaver. At this distance a physical hit can occur on the outward draw, including haft contact with the knives. This remains possible under the existing combat rules. The test checks grip, clearance, tracking from frame 34, and release. It does not require a clear draw at this distance.

The first-person suite (`verify_first_person_pov.gd --skinned-tribesman-trial`, `j31a-gpovw`) passed 179 checks. The static proposal (`scratch/spear31.gd`, `j31a-pose9`) passed five poses. The final replay after the close-range adjustment (same inputs without movie output, `j31a-swingcheck`) passed 140 checks. All 18 sets of reported hand and tip measurements matched the recording. These successful cases exited 0 with pass markers and no failure, script error or parse error lines. Earlier suite exceptions below remain outstanding. Each gallery links to local captures. The spear viewer includes 30 images across five weapons.

## Earlier weapon fit and long spear ready pose

[Watch six before-and-after grip comparisons](../../scratch/j31a-grips/review.html). The first two clips use Crafted Flint and Dino Tooth. Each starts with 20 frames of rest, followed by both buttons and T, a full draw, a thrust and release. The remaining clips cover the short Flint-Tipped Wooden Spear with a shield, a Wooden Club, paired Flint Dirks and the Obsidian Cleaver.

The approved first-person hand shapes are unchanged, as are the punch controls. The comparison on the left uses that submission. The previous two-hand example used an optionally paired short spear. The right pane now shows the long spears held with both hands on equip, during the thrust, through recovery and at rest when the offhand is free. The existing single-button weak hold, shield and grab rules remain. The arm pose starts at the palm, with the wrist behind the hand and the forearm angled away from the shaft. First-person models are scaled across their width to fit the hand. This can also narrow the head. The source GLBs, third-person models and combat reach are unchanged.

Use the runner below with the Broad profile and `--movie-31a --only=grips`. The prior take (`priorgrips`, six checks, `--before-31a`) and final take (`grips3`, 26 checks) each cover 624 frames. The final take measured 24 cm between palms on both long spears. The visible point tracked the physical tip to within 2.5 mm. The minimum estimated clearance across the six takes was 7 mm, sampled at four forearm sections against a 25 mm shaft radius. These are geometric checks on the recorded motions. They do not cover every possible swing angle. The short spear check measures the weapon hand only. An initial parse error on the paired flag was fixed by typing it explicitly.

The first POV run (`gpov`) caught a blessing that lifted from the previous stance and an idle check tied to the old one-hand pose. The blessing now lifts from the equipped stance. Reduced Motion verifies both the two-handed position and zero sway. The rerun (`gpov2`, `verify_first_person_pov.gd --skinned-tribesman-trial`) passed 179 checks. The Broad `--movie-31a` regression run without movie output (`garms`) passed 64 checks including both release orders and the cave. All four successful runs above exited 0 with pass markers and no failure, script error or parse error lines. Earlier outstanding cases were not rerun for this grip pass.

## Previous review of hands and punching

[Watch the revised comparisons](../../scratch/j31a-revised/review.html). The left pane shows the first 31A submission. The right pane shows the revision. The remaining work from the first submission has owner approval.

- **Two-hand thrust.** With the offhand free, hold both mouse buttons and T, pull back, push and release. Watch the front palm as the shaft turns back toward the body. Both hands now use the final shaft axis during the thrust, the 0.28-second return and the two-handed ready pose. A fresh solo input, a grab or a gear change can free the hand. Holding one button briefly after releasing the other keeps the visual grip until a solo drag. Hit detection still ends for each released arm. The change to the resting spear pose is first-person only.
- **Mouse controls.** Hold either mouse button to raise that fist. Push to jab, pull to retract. Draw outward and drag across for a hook. The mouse sets a target and the existing strength, speed, stamina and collision limits drive the arm in both views. T remains available. The boxing clip uses the same mouse movements for both recordings. The sparring clips stop on contact and align at release, so the wind-up timing can differ.
- **Hands.** Compare the closed fist with the shaft grip. The new meshes use curved sections for the palm, individual knuckles, curled fingers and folded thumb. Skin grain is filtered at camera distance. The bindings follow the forearm more closely. The creator palette and build variations still apply.

### Revision verification

Use the runner and profile arguments below. The first-review runtime was reconstructed in a separate local export from the uncommitted checkpoint patch. The Broad control (`prior2`, 23 checks) used `--movie-31a --before-31a`. The Braided control uses the original `after-alt` footage. The initial boxing recording used the wrong camera and checked a cached combat reference from before the first press. Both issues were fixed in the capture harness and the takes were replaced.

The revised Broad take (`rev3`, 61 checks) measured a 24.5 cm jab, a return within 4.5 cm of guard, a left hook across the body, stationary yaw and pitch, no damage on a stationary hold and a live left jab without T. The two-handed Stone Spear test measured the rendered palms against the shaft and 17.6 cm separation during draw, drive, recovery and rest. The peak error rounded to 0.0000 m. The Braided run (`rev3alt`, 35 checks) included the subsequent change for staggered releases. It passed with either button released three frames early and confirmed a fresh solo drag frees the offhand. Both runs used `--movie-31a` and their respective creator arguments. The local viewer has eight synchronized comparisons with 856 frame pairs.

After the staggered release change, `verify_first_person_pov.gd --skinned-tribesman-trial` (`revpov`) passed 179 checks and `verify_physical_combat.gd` (`revfull`) passed 117. The five revision runs listed above exited 0 with their pass markers and no failure, script error or parse error lines. The earlier outstanding cases below were not rerun for this revision. A10 remains outstanding.

## First submission

[Open the original synchronized review viewer](../../scratch/j31a-review/review.html). Both panes use 60 fps Godot footage aligned to button release. Select a take, change playback speed, or jump to release and use the left and right arrows to step. The reload section has full-size grip captures with an adult tribesman for scale. Files stay in scratch.

## Review points

- Compare the punch, spear sweep, shield and two-handed thrust. Each released hand eases for 0.28 s from the last displayed pose toward its moving rest target. Releasing ends the strike immediately. A new press takes control before the return is finished. Third-person shoulder, elbow and wrist targets ease before the physical body captures them. The two-hand sweep has a side camera.
- Compare Broad with Deep skin and Hearth Ochre against Braided with Light skin and Moss Wrap. The tapered procedural arm sections use the proportions of the character generator, including its slimmer adult build and Stalker adjustment. The hands have rounded low-poly fingers, fuller palms and overlapping wrists. The viewmodel reads the rig's skin colour before the material merge, uses the creator attire palette for bindings and keeps armour-specific cuffs. Existing weapon assets remain in place. No separate A1 arm meshes were present in the tracked project.
- In the Waking Hollow, compare the spear tip at the east wall in first person and the wrist at the west wall from the side. A newly lifted weapon could begin with its tip beyond rock, so wall normals now face the wielder's anchor. During return the Stone Spear point and hand ease separately. The shaft can slide through the grip to keep its tip clear of rock without jerking the wrist.
- The first-person camera framing and meshes are shared with other activities. Bow, javelin, torch and mounted actions retain their own poses. Weapon model replacement, left knife clearance, the Weapon Bench, helmets and A10 remain outside this pass.

## Motion measurements

Largest movement of the right hand between adjacent physics frames in the first 36 ticks after release. First-person measurements are camera-space pivot distances. Side views measure the world-space wrist. These are comparative motion checks, not frame-time benchmarks.

| Capture | Before (cm) | After (cm) |
|---|---:|---:|
| Broad / sweep | 37.4 | 3.1 |
| Broad / fists | 47.0 | 3.3 |
| Broad / shield | 41.0 | 2.9 |
| Broad / thrust | 31.1 | 2.7 |
| Broad / spar | 49.5 | 10.0 |
| Broad / wall | 54.7 | 4.9 |
| Broad / wall side | 85.2 | 9.2 |
| Braided / fists | 47.0 | 3.3 |
| Braided / shield | 41.0 | 2.9 |
| Braided / spar | 49.5 | 10.0 |

## Verification

```powershell
& "$env:TEMP/cfo10w30/run-case.ps1" -Id "j31a-$case" -Project $PWD.Path -QuitFrames 60000 -Script "res://scripts/tools/$script" -CaseArgs $caseArgs
```

Use an empty argument array for ordinary runs. The movie cases add `-GodotExtra @("--write-movie","$PWD/scratch/j31a-$case.avi")` and `--movie-31a` with the creator arguments below. The original comparison footage used the checkpoint runtime with the recording harness. The Broad take includes the cave, and the Braided take repeats the punch, shield and side-view sweep. The two after takes also check the rebound right arm key, early re-grip, gear palette and skin colour. The spear check compares the visible +Y mesh point with the physical tip.

- Broad uses `--chieftain-body=broad --chieftain-skin=deep --chieftain-attire=hearth_ochre` for base, review, chief2 and reload1.
- Braided uses `--chieftain-body=braided --chieftain-skin=light --chieftain-attire=moss_wrap` for before-alt, after-alt, chief and braid-check.
- The two reload capture runs add `--capture-31a` to the Chieftain suite. They exercise campaign save, warm restore, cold remount, a restored spear and raised shield. The initial Braided capture run (reload0) passed the grip and reload checks but missed the diagonal parry. The second run (braided) missed it too. The unmodified K1i control (parry-base), the first 31A run (chief) and the final rerun (braid-check) passed. The diagonal parry result is intermittent and the cause has not been isolated.
- The POV run uses `--skinned-tribesman-trial`. It checks the left punch during right-arm recovery and checks right-hand rest after the transition. The held melee run uses `--cave`. The first two Waking Hollow runs reached the correct refusal state but missed the objective banner assertion. The verifier now waits up to one 0.35 s top-bar refresh before checking the same card, banner and follower text. The rerun (wake3) passed all 293 checks.

The cases ran as work progressed. The last cave-only adjustment to the returning spear is covered by the review recording. Each passing run below exited 0 with a pass marker and no failure, parse error or script error in console.log or stderr.log. The POV count uses individual pass lines. Existing material warmup and teardown messages are still present.

| Runner suffix | Script | Checks passed |
|---|---|---:|
| base | verify_physical_combat.gd | 17 |
| before-alt | verify_physical_combat.gd | 7 |
| chief | verify_chieftain_combat.gd | 48 |
| pov | verify_first_person_pov.gd | 179 |
| review | verify_physical_combat.gd | 53 |
| after-alt | verify_physical_combat.gd | 25 |
| braid-check | verify_chieftain_combat.gd | 50 |
| reload1 | verify_chieftain_combat.gd | 50 |
| mob | verify_combat_mobility.gd | 111 |
| wake3 | verify_opening_cavern.gd | 293 |
| jaw | verify_cave_expedition.gd | 162 |
| full | verify_physical_combat.gd | 117 |
| cave | verify_held_melee.gd | 68 |
| chief2 | verify_chieftain_combat.gd | 48 |
| cave_persistence | verify_cave_persistence.gd | 43 |
| tactical_combat | verify_tactical_combat.gd | 34 |
| combat_feedback | verify_combat_feedback.gd | 33 |

## Outstanding verification

| Case | Result | Comparison |
|---|---|---|
| `verify_glb_assets --require-gameplay-rig` | Two failed checks | A10's GetUpFaceUp and GetUpFaceDown resources are absent. The verifier still requires both. |
| `verify_cave_threshold` | 20 of 194 failed | Retreats and turns on cave approaches |
| `verify_shrine_encounter` | 4 of 45 failed | Three approach checks and the guarded swipe |
| `verify_downed_combat` | 1 of 30 failed | Aimed thrust finishing an enemy and awarding XP |

For the last three cases, a separate export of `1e1a4fa` used the same assets, Godot import cache, runner and scripts from the checkpoint. The failure messages and counts matched exactly. Runner IDs were `j31a-threshold-base`, `j31a-shrine_encounter-base` and `j31a-downed_combat-base`. The export had no Git metadata, so the runner's Git status probes could not report its revision. No failure was waived or removed.
