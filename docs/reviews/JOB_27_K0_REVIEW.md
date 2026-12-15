# Job 27 K0 · Held melee comparison

## Play the trial

On the Windows QA machine run one of these commands from the project root. Close the game window before starting the second location. Each launch takes the shared GPU lock and uses a fresh scratch profile for up to 60,000 frames.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\play_k0.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\play_k0.ps1 -Cave
```

The first command starts at camp 0. The second starts in the first room of the Waking Hollow. Both use seed 91723, the same standing warrior, the same gear and a starting distance of 1.32 metres. The warrior stays still so the comparison is repeatable.

| Input | Effect |
|---|---|
| Hold left mouse, sweep left | Move the right arm through the opponent. Move up or down for a diagonal. Release to lower the arm. |
| F6 | Switch between K0 and classic, restoring the starting positions. In classic, click and release for a thrust. |
| F7 | Switch between the Stone Spear and fists and reset. |
| F8 | Restore positions, target health, mouse look and cooldowns in the current mode and view. |
| Z | Change view. |
| J | Resume captured look after switching windows, or toggle the cursor. Cursor play keeps the classic attack. |

Try a slow push and a sharp sweep, then hold still past contact. For a second stroke, swing well clear, let the cooldown finish and reverse. A tree or rock ends the stroke until release. Try both weapons in both views. Record whether the grip, contact, camera resistance and recovery feel right in each. Session 11 ends with the owner's **go, change or drop** decision. K1 remains pending.

## Tuning

`scripts/entities/held_melee.gd` dampens look to 18%. A 148-pixel radius controls a cone of about 55° horizontally and 40° vertically. The arm starts to the right and follows at up to nine cone radii per second. The first-person viewmodel keeps its connected elbow. The world rig reuses the bow's two-bone reach and rotates Hand.R to aim the spear.

The sweep samples the existing 1.75 m fist and 2.55 m spear gameplay reaches at the physics step. Both endpoints use the same facing and chest position, so movement and turning alone cannot cause damage. Tip speeds below 0.8 m/s do no damage. Force rises from 0.12 to 1.4 at 13 m/s before stamina scaling. An actual stroke spends stamina and starts the weapon cooldown. The standard damage, defense, hit-stop, tutorial and harvest paths handle contact.

A return stroke needs 0.85 cone radii of travel, 0.65 clearance from the last contact and a 0.22 reversal after cooldown. The ordinary campaign keeps classic controls. K0 is temporary, on foot and limited to the local Chieftain in this trial. It adds no preference or save field.

## Verification on Windows

The scratch root is `C:\workspace\cf-job27-k0-88fe41f2`. Each case contains the exact invocation in `command.txt`, the exit code, logs and a `cap` folder. The following runs use Godot 4.3 Vulkan Forward+ at 1600×900 with a fixed 60 fps step, fresh application data and a 60,000-frame limit.

```powershell
$runner = Join-Path $env:TEMP 'cfo10w30\run-case.ps1'
$project = (Get-Location).Path
$id = 'k0-' + [guid]::NewGuid().ToString('N').Substring(0,8)
& $runner -Id "$id-camp" -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_held_melee.gd
& $runner -Id "$id-cave" -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_held_melee.gd -CaseArgs @('--cave')
```

The same runner tested each `res://scripts/tools/verify_<suite>.gd` with `-TimeoutSec 2400`, adding `--skinned-tribesman-trial` to the first-person case. The unmodified baseline at `88fe41f2` used `base-<suite>`. The K0 runs on top of `2b52d1b` used `final-<suite>` except for `k0-tactical_combat`. Both passed all 11 suites, 1,177 checks each.

| Controller and combat | Checks | Caves and gathering | Checks |
|---|---:|---|---:|
| chieftain_combat | 73 | opening_cavern | 293 |
| first_person_pov | 181 | cave_expedition | 161 |
| downed_combat | 30 | cave_threshold | 194 |
| tactical_combat | 34 | shrine_encounter | 45 |
| combat_feedback | 33 | cave_persistence | 43 |
| | | player_gathering | 90 |

The first camp fixture failed eight checks around first-person spear and bow input. Holding nearby bystanders outside the lane made the range repeatable. The Waking Hollow fixture enters the room without skipping the story, since Skip awards an armed follower. The standing target's physics tick is off, so the fixture advances its hit flash separately. The earlier `held2-camp` run passed 76 checks before this presentation fix.

The comparison uses window key signals for F6, F7 and F8 and viewport mouse events for both views and weapons. It checks classic windup and release, motionless holds, 18% look, hand travel, contact before release, hit-stop, one credit through overlap, rearming on return, speed-dependent push, focus and capture loss, wall blockage and bow release. The camp run also checks the tree's strike count and guide credit, then enters Hollow Jaw to check the Hand.L torch and restored shield. The Waking Hollow is lit and has no torch loan.

The final `held3-camp` run passed 76 checks and `held2-cave` passed 72. Both exited 0 with the pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines. The logs include renderer null-material and shutdown resource diagnostics also seen on the unmodified baseline.

Review the classic, raised and impact frames in each case's `cap` folder. Filenames follow `<camp|hollow>-<fp|tp>-<unarmed|stone_spear>-<classic|pose|held>.png`. The additional `camp-fp-torch.png` shows the Hollow Jaw loan. These are scripted comparisons. The live feel still needs the owner's playtest.

## Owner verdict

**Go (15 Dec).** The owner couldn't playtest, so a review pack was recorded from the game: 18 clips comparing classic and K0 with fists and the Stone Spear, in both views, at camp 0 and in the Waking Hollow, with live readouts of hits, force, tip speed and camera turn. The pack is scratch output (about 216 MB, not in Git): `scratch/k0-review/index.html`, recorded with `scripts/tools/capture_k0_clips.gd` and the movie maker (`--write-movie`); the conversion scripts are in `scratch/k0-review/tools/`.

Held melee is the Chieftain's way of fighting; NPCs keep authored attacks. The owner wants active ragdoll and physical bodies in K1.

What the recordings surfaced, for K1 and Job 31:

- **Room walls.** The Waking Hollow's room walls stop neither mode: their collision faces point into the rock, and the blade test ignores back faces. The verifier's wall check uses a test box, so it never saw this. Free-standing rock does stop both modes.
- **Early contact in first person.** A slow push registers while the fist or spear is still at the lower right of the screen. Sharp sweeps line up better.
- **Force saturates.** The arm's follow speed is above the full-force tip speed, so any sweep faster than about 790 px/s with the spear (about 1,150 px/s with fists) hits at 1.40. A classic click hits at 0.78.
- **Third person hides contact** behind the Chieftain's back, and classic in third person aims at the ground under the crosshair (23–25° off the camera heading in the cave).
- **Weapons sink into the opponent** instead of stopping on him.
