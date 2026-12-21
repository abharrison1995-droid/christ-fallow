# Combat phase 7 · A10 recovery

The owner approved the A10 GLB on local `overhaul` after phase 6 (`b722602`). Both extracted resources are in `assets/models/characters/moves/village/`. Each has 18 skeleton tracks, runs for 1.60 s and does not loop. The existing village library and chest selection picked both clips without a runtime code change. The verifier now checks the active recovery clip and rejects fallback use. Checking `last_get_up` alone would also pass with a missing asset.

**Combat north star.** A hit determines the physical landing. The same Jolt bodies recover from that resting pose and can fall again when struck mid-rise. No changes to mouse-driven strikes, momentum, reach, stamina, weapon contact or follow-through.

## Backward transition

See `scratch/p7/live/K1d.mp4` (back, front, interruption, death, 1,500-point battle), `backward-slow.mp4` (quarter speed), `back.png` (whole rise) and `blend.png` (every frame from 52 to 75). I reviewed the contact sheets. The right foot differed by 90.4 cm between the old authored death pose and the proposed start in the asset overlay. Here the live ragdoll settled with its legs extended. I saw no sudden leg straightening. Both heels lift briefly as the torso curls up. The War Club passes close to the ground during the sit-up. Check weight and ground contact in the slow take.

The verifier samples `Skeleton3D.skeleton_updated` after the physical pose modifier, since the ordinary physics-frame bone read sees the unmodified target. In `cf7-film2`, all 35 rendered samples from frames 48 through 82 were present for each tracked joint. The 0.9 s rest and 0.25 s blend put the transition around frames 54–69 at 60 Hz. Peak motion in one frame across frames 54–71, including the edges, was 0.60 cm at the hips, 0.78 cm at the chest, 1.36 cm at the head, 1.46 cm at the left foot and 1.84 cm at the right. This measures one backward landing on the test lane. Other fall orientations and slopes can yield different poses.

## Reproduction

Use the Windows runner from AGENTS.md in the project root, one case at a time with a unique ID, explicit project and `-QuitFrames 60000`. Scripts below live under `res://scripts/tools/`. The approved source SHA-256 was `b5207eb3001b57419a6c54177d0057718bdd440a652d13885f80ff0cab37b4ad`.

- `cf7-extract1` ran `extract_village_clips.gd` with `--set=getup` and `--source=<absolute path to ../CF-A10-review/Clips/getup_clips.glb>`. Exit 0 and both VILLAGE_CLIP success records.
- `cf7-film1` and `cf7-film2` ran `verify_physical_combat.gd --movie-k1d` with `-GodotExtra @('--write-movie','<absolute output>.avi')`. Both passed 21/21. Use the second recording and trace. The first logged target positions before the modifier. The harness applies a controlled 24 momentum chest hit and observes knockdown, loss of attack and guard, rise and interruption. Face-up took 176 ticks and face-down 175. Peak joint gaps were 2.17 and 3.57 cm respectively. The second hit grounded the fighter again. Lethal contact retained the same body through settling. Six knockdowns occurred in the battle with six active slots at peak and zero physical resets.
- `cf7-rig1` ran `verify_glb_assets.gd --require-gameplay-rig` and passed 758/758.
- `cf7-full1` ran `verify_physical_combat.gd` without filters and passed 119/119. The full path includes the fallen-target attack hold, a fresh swing after recovery, the catch-up step on a lesser hit and warm save/load while down. The Chieftain stood in under three seconds. The Settings button and rebound kick key updated the HUD and triggered the kick.

All runs exited 0 with the listed success markers and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in console or stderr. Godot still logged resource leaks on shutdown. The integration adds no new player binding or HUD control.
