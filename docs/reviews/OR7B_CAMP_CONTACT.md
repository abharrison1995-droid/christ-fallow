# OR7B | First tainted camp

Local branch `little-steve/or7b` starts at OR7A `c9eedf6fb2d2999c76d2a591719009681e43d06e`. OR1–7A remain cumulative. No LS patches or changes to the publishing branch.

## Play through

Found the first Campfire on the story route. After Kou-ugh’s warning, track the camp and watch the six workers and the patrolling chieftain. The 24 m scouting boundary leaves room to prepare. Crossing the provisional 13 m radius starts a paused exchange. The possessed chieftain calls “UGH!”, the camera cuts to the player for “...”, then back for “WE CAN SMELL OUR OWN”. Reduced motion holds the final camera still. Skip takes you to the same required lesson.

The Tainted camps card explains the influence of Nameless over the legion, regrouping, guarding and dodging. Its silent five-second 640×360 Theora loop shows how to identify the camp by its residents. The source is the approved local OR7A rendered patrol take, frames 360–509 at 30 fps with the review camera. The WebP fallback uses frame 380. Reduced motion starts on the still with playback on request.

Dismiss the card to face the seven residents at their work positions. They switch from local work rigs to equipped shrine combatants, retaining body variants and face paint. Equipment and camp dressing change at this handoff. The chieftain uses the existing encounter scaling and each worker uses half base stats for this first pass. Normal movement, melee and javelin AI handle pursuit. The objective is the possessed chieftain. This replaces the first camp’s old manual raid confirmation and demon/guard/victim setup. Regional shrines keep their own encounter.

## Continuity and limits

Optional v5 `first_camp.contact` records meeting, lesson or hostile. Missing or invalid values use the original peaceful approach. An interrupted shot restarts the short exchange. A saved lesson reopens directly. Raid participants remain transient. Continue near the site or return after withdrawal to face a fresh group without repeating the card. Individual combat HP is not checkpointed. The prior chieftain victory gate, camp reward, pressure relief and one-time completion remain. No changes to regional unlocks.

OR7C still owns dynamic casualties, at least one guaranteed first-camp survivor, the floor speech and rebuilding. No casualty allocation or survivor story is simulated here. The inherited shield-block issue remains outside this change. No new voice, soundtrack, roster default, title or input mapping.

## Reproduction and evidence

Godot 4.8 stable on DESKTOP-UI50OLH, isolated application data, fixed 60 Hz headless. From the dedicated worktree use the repository runner with a fresh case ID per script, explicit project path and QuitFrames 60000. The external handoff includes the exact invocations, per-run logs, two scratch harnesses and capture settings. The route mounts the real title, New Game and creator. It uses scripted inputs and teleports between checkpoints, scripted boss damage, zero-food rescue, a real Campfire placement and a staged position near the camp.

- Matched OR7A and OR7B baseline through founding, `baseline.gd`, both 39/39.
- `res://scripts/tools/verify_first_liberation.gd` on both default (158/158) and `--normal-roster` (166/166). The former waits for each caption and presses Enter. The latter uses reduced motion, skips the scene, checks still and Play, then clicks Continue after reload. Both verify route, worker shifts, no premature hostility, pending saves, seven opponents, withdrawal, F10, succession, retry, pressure and reward persistence. The test injects leader death and lethal worker and chieftain damage. This is a progression test, not combat balance qualification.
- `res://scripts/tools/verify_opening_story.gd` (49/49) for v5 compatibility, opening skip, F9/F10 and independent valley start.
- Vulkan Forward+ `movie.gd --normal-roster`, 960×540 at 30 fps. After staging 15.5 m from the camp, the script holds W with a fixed heading, waits through all captions and over one tutorial loop, presses Enter and holds position for the attack. The first successful take passed 42/42 checks. Review caught a clipped objective at this resolution. The only change after the two roster runs was a shorter scouting objective. The recording contains the continuous game viewport with dummy audio. No simulated casualties or staged victory are shown.
- Keyboard and UI button tests only. No physical controller, broad terrain or UI scale sweep, full regional playthrough or large battle benchmark. The footage covers one approach and camera direction. The trigger uses distance, not an occlusion ray.
