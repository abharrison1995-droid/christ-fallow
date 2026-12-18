# Job 27 K1e | Physical Chieftain

**Approved by the owner on 18 Dec 2026 for local commit on overhaul.** The checkpoint is `da4a867`. A10 remains outstanding. Both orientations still use K1d's provisional reversed falls. No get-up assets or save fields changed.

## Play and controls

Launch with `--k1-combat` in the campaign or use the isolated range below. The classic controls stay available outside the trial until K1f.

| Control | Behaviour |
|---|---|
| W/A/S/D | Steer the centre of mass. The existing capsule still resolves obstacles and navigation. |
| LMB / RMB / both / T | Left arm, right arm, both hands and thrust. K1b's fists and Stone Spear remain the trial weapons. |
| Q / E with fists | Hold left / right. A nearby Interact prompt takes E first. The second hand on the same opponent forms a clinch. Release each key independently. |
| X | Kick along the camera heading with the forward foot. Costs 18 stamina. |
| N | Patron blessing when Faith is enabled. |
| Z | Toggle first person. The chest moves the eye while aim remains under mouse control. |

The trial reuses the existing Q and X binding slots for left grab and kick. Settings labels them for the active layout. Right grab shares Interact. The HUD shows the current bindings, grip, clinch or recovery. Mouse capture loss, a modal, mount, fall or change of leader cancels the grips.

## What to judge

Open `scratch/k1e-review/review.html` locally and use the arrow keys to switch clips. The range uses campaign actors. Walk, attacks and grabs go through input. The camera and knockdown demonstrations inject directional chest hits through `take_damage`. The sparring partner does not time a swing in those shots.

| Clip | Watch for |
|---|---|
| `k1e-walk.webp` | Acceleration, the stop, handoff to the jump and grounded return |
| `k1e-kick.webp` | The front foot reaches the opponent and pushes them back |
| `k1e-clinch.webp` | Left grip, right grip on the weapon, then release |
| `k1e-item.webp` | Lift a loose pickup, then let go without harvesting |
| `k1e-chest.webp` | First-person recoil and recovery with stamina left |
| `k1e-fall.webp` | The exhausted Chieftain falls and rises on the same joints |
| `k1e-spear.webp` | Level 6, both hands driving the Stone Spear |

## Implementation and limits

- The local player has a reserved 12-part Jolt body. The six NPC slots, their hysteresis and their telemetry stay separate. Equipment changes refresh the mass and motor setup. The controller commands velocity, the core accelerates and the capsule follows the projected centre of mass. The lower legs use world contact on foot. Rolls, jumps, plunges, riding and flight use the existing authored motion. A cave transfer releases the previous body before placing the capsule.
- A hit reaches its struck joint once. The player's stamina at impact gates the fall threshold. A sustained loss of footing can also trigger a fall during the short window after a heavy blow at zero stamina. A missed kick alone cannot floor the player. The rise uses the shared K1d recovery. A save restores a standing fighter.
- Both arm motors use the bounded K1b level speed curve for strength and speed. At zero stamina the torque and speed factors drop to 58% and 74%. The existing weapon sweep remains the damage authority, including the level-scaled momentum transfer. The full weapon roster and controller layout remain K1f.
- Grips use a force-limited spring between the player's arm and the opponent's limb or weapon point. Grabbing a weapon restrains it without changing inventory. A clinch interrupts attacks. Loose resource piles can be held by their visual mesh. Releasing restores the pile, and only Interact can collect it. The resource id and harvest position stay fixed.
- The kick follows a chamber, extension, retraction and plant through the joint and ankle drives. The swept foot's forward speed sets the impulse. A shield absorbs the damage and receives the push. Balance is reduced during the kick.
- The eye follows the chest with damped displacement. Reduced Motion softens it. The viewmodel hides during a fall and a grabbing hand follows its simulated wrist.

## Verification

Use the shared GPU lock, fresh application data, Vulkan Forward+ and the explicit project. The focused range also accepts `--k1e-only` for checks or `--play` for manual review.

```powershell
$runner = "$env:TEMP/cfo10w30/run-case.ps1"
$script = 'res://scripts/tools/verify_physical_combat.gd'
& $runner -Project $PWD.Path -QuitFrames 60000 -Id k1e-check-new -Script $script -CaseArgs @('--k1-combat')
& $runner -Project $PWD.Path -QuitFrames 60000 -Id k1e-movie-new -Script $script -CaseArgs @('--k1-combat','--movie-k1e') -GodotExtra @('--write-movie', "$PWD/scratch/k1e-new.avi", '--fixed-fps','60')
```

The [cost rule](../design/PHYSICAL_COMBAT.md#checks) schedules the next three-run cap comparison for K1f. Job 28's custom cap scenarios use spectator mode and do not exercise the local body. The [K1d cost overrun](JOB_27_K1D_REVIEW.md#job-28-cost-rule) remains open under the owner's temporary acceptance.

The final recording, `k1e-film3`, passed 17/17 with exit 0 and clean script checks. Captured at 1600×900 and 60 fps, then cut to 960×540 animated WebP at 30 fps with `scratch/k1-tools/k1a_cut.py`. I reviewed all seven sequences on the contact sheet.

### Regression runs

Each case used the same runner, project and 60,000-frame limit above, with the named script in `res://scripts/tools/`. Each exited 0 with its pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in either console stream. These ran during development, before the final separation of the player and NPC update phases.

| Run | Script and arguments | Outcome |
|---|---|---|
| k1e-g1 | `verify_chieftain_combat.gd` | 73 passed |
| k1e-g2 | `verify_held_melee.gd` | 76 passed |
| k1e-g3 | `verify_held_melee.gd --cave` | 72 passed |
| k1e-g4 | `verify_first_person_pov.gd --skinned-tribesman-trial` | Passed |
| k1e-g5 | `verify_opening_cavern.gd` | 293 passed |
| k1e-g6 | `verify_cave_expedition.gd` | 161 passed |
| k1e-g7 | `verify_player_gathering.gd` | 90 passed |
| k1e-g8 | `verify_boss_mechanics.gd` | 63 passed |
| k1e-g9 | `verify_custom_battles.gd` | 179 passed |
| k1e-g10 | `verify_custom_battles.gd --large-ui` | 179 passed |
| k1e-g11 | `verify_world_prompts.gd` | 63 passed |
| k1e-g12 | `verify_campaign_ui.gd --large-ui` | Passed |

### Tuning and reruns

The initial idle sample moved 4.27 cm. A stronger standing correction reduced that drift. An early shield setup pulled the capsule back toward the previous stance after a short teleport. The drive now resets for those placements. A close rising kick also passed under the shield, so the shield check uses 1.13 m to meet the face at extension. The body check remains at 0.98 m.

The combined suite exposed timing variation in the K1c parry and K1d catch-up step. The player no longer advances the NPC alternating update phase on each equipment change. The parry uses the K1c film approach with the attacker facing the lane, and the standing shove waits 45 frames after recovery for the stance to settle. Both retain their original pass criteria.

### Physical suite observations

`k1e-full5` ran `verify_physical_combat.gd --k1-combat` and passed 117/117 with exit 0 and no failure, script or parse markers. The 1,500-point Custom Battle had 52 fighters, peaked at six NPC bodies and recorded zero safety resets. The engine still logged null-material errors during regional model warm-up and resource leaks at teardown.

| Flow in `k1e-full5` | Outcome |
|---|---|
| Idle, W, jump, LMB plunge, roll, mount, flight, dismount | 3.3 cm maximum idle hip displacement and 3.52 m walked through acceleration and braking. Each handoff and return passed. The flight fixture seats the rider and calls takeoff directly. |
| Waking Hollow teleport, W into east wall | Exterior body released. At the wall the hips stopped at local x 2.19 m and the capsule at 2.17 m. |
| X into a fighter | The forward foot reached 5.45 m/s and removed 7.29 HP. |
| Settings binding button, U, HUD, shield | The HUD changed to U. The kick pushed the shield bearer 12.1 cm with no HP loss. |
| Q and E, then U and O | Held the limb and weapon, displayed Clinch and released both grips. Both rebound keys also formed the clinch. |
| Hand pickup and first-person wrist | The visual followed the hand, the resource location stayed fixed, release restored it and E gathered through the existing prompt. |
| Chest hit with stamina | Two catch-up steps, no fall, maximum eye displacement 11.9 cm. |
| Empty stamina | A light hit left the player standing. A big hit knocked the player down. Recovery completed within three seconds, with no safety resets and 3.1 cm maximum sampled joint gap. |
| Earlier combat checks | The parry stopped the spear, preserved 265.8 HP and produced one recoil. The recovered NPC took two catch-up steps under the subthreshold strike. |
