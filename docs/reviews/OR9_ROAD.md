# OR9 · The road to the first tainted settlement

Local branch little-steve/or9 from OR8 eca1aa6ddfd9e9237cb6c373d34f5c7be312e399. This patch depends on the cumulative OR8 tree. It excludes the separate LS work. Nothing has been merged or pushed.

## What changed

The exit now previews a worn trail without spawning residents, starting a raid or changing settlement ownership. Candidate sites use the chieftain’s ordinary speed for 60 seconds plus the existing contact radius. A fan of grounded rays tests open terrain. Short bends and paired footprints, flattened grass and scattered baskets and slings mark the walk. The first completed Campfire still authorizes the encounter. The game checks again for new obstructions and buffers, including the player's chosen base. The player can build elsewhere.

The trail has no path collider or objective beacon. Existing optional map tracking and settlement objectives remain available. On restrictive layouts the search tries 83% range and then the existing nearby-fire fallback. The exact minute is a target. Extremely obstructed starts can have a shorter or incomplete trace. Existing v5 camp coordinates are never moved to satisfy this target. Visual samples are regenerated, not serialized. Structures added later may cover part of an old trail.

The six workers retain their jobs, contact sequence and dynamic casualty rules. Household clusters between the work lanes give the possessed site signs of ordinary life. Liberation clears the camp. Survivors start from scratch, then replace those details as they complete the fire, storage pit and lodge independently. Neither companion becomes a worker.

The opening's decorative shell adds layered fractured shelves, hanging formations, cooler reflected light in the waking chamber, mineral greens in the passages and warm iron light in the den. A shader branch varies grit, cracks and seams on the existing floor and walls. No edits to collision generation, cave layout data, threshold positions, combat or AI. The replacement entrance uses the existing mouth plan after collision and camera occlusion are built. The project’s cave props and their sources stay untouched.

The caption component keeps each original text string, separates speaker and dialogue visually and fades the panel in unless reduced motion is active. The new warning angle clears the chieftain’s shoulder in the measured run. The survivor shot suppresses transient combat labels while the simulation is paused. Lesson cards retain focus, controls and actual muted clips. Original title and approved audio are unchanged.

## Evidence and interpretation

One rendered run used creator, cave route, combat look, target lock and physical thrust inputs to defeat both Ash Horn forms. The final line of or9earned records defeated true. No boss HP, guard, AI, position or damage overrides in that attempt. The recording begins near the den. An earlier contact failure in OR8 was not reproduced with this input sequence. The pre-existing valley projectile shield assertion concerns a different encounter and remains outside OR9.

A separate uninterrupted take used a staged boss and captive setup before recording, then walked the exit slope, placed the first fire through Build and approached on foot using W with scripted camera steering. From frame 608 to 2370 the walker covered 376.68 horizontal metres in 58.73 game seconds. Timing excludes founding and paused films. The recording includes them. No sprint, teleport or forced travel during this walk. The final raid uses injected hits in a separate clip. This is not a single earned campaign clear. All recordings are silent viewport captures. The final outcrop silhouette and lighting-budget fix were applied after the main route tests. The final camera comparison and legacy rerun cover those last visual edits.

| Check | Local result |
|---|---|
| Regional default | 316 assertions, six populated regions, three survivors |
| Regional --normal-roster | 317 assertions, five populated regions, last worker protected |
| Continue | Same camp, party IDs, lesson history and nonblocking trail after founding and liberation. 392.02 m and 391.78 m centre lines on the two regression seeds. No duplicate buildings, residents or rewards |
| Ash Horn | 63 checks including locked-input safety, retries, transformation and reward persistence |
| Hollow route | 63 checks including low passage, all seven immediate lessons and protected recovery |
| Skip, F9/F10 and valley start | 49 checks including independent valley entry |
| Rendered controls and accessibility | 35 checks, 640×360, UI 0.9/1.1, live J rebind, loop, pause, replay, freeze, synthetic controller Back and reduced-motion fallback |
| Legacy opening verifier | Failed on both OR8 and OR9, 72 of 308 checks each, exit 1 |

### Legacy failure analysis

The broad opening verifier clears the new story to exercise the older route. A scratch subclass only yields 4 ms while the campaign loads. Both the exact OR8 export and final OR9 failed with identical ordered failure text and identical caller locations. Both logged a null follower assignment in _captive_pen at verify_opening_cavern.gd line 1892. The first failures involved guarding the lion, landing spear hits and persisting the expected enemy defeats. Later assertions assumed a boss kill, cleared gate, loot, follower and settlement that the harness did not obtain. These are unresolved baseline failures. The focused and rendered successes do not turn this suite green. See proof/diagnostics/parentLegacy, currentLegacy and proof/legacy-diff.txt. The earlier diagnostic named legacy had one extra failure from the 23-light prototype. Both the final 20-light limit and seven-per-view checks passed.

The first walking diagnostic placed a fire at the player's feet. A second cut across a tree. The successful take uses an offset placement and closer steering along a trail checked at its vertices and between samples. Different seeds and further player construction may still require local detours.

The regional and phase verifiers deliberately stage positions, damage, deaths and selected shrine outcomes to cover state transitions. Title Continue unloads and remounts each campaign in the same process. Physical controllers, listening tests, every procedural world seed and full main-PC benchmarks are outside the evidence.

## Matched local frame times

Godot 4.8 Forward+ on the same local AMD graphics device, 960×540 window, normal roster, vsync disabled and 30 fixed simulation steps per second. At each local camera station the tour waits 12 frames after capture, then measures 60 wall-clock intervals. One pair of generated worlds is indicative. The exterior vegetation count varies. No comparison with the main PC.

| Station | OR8 median / p95 ms | OR9 median / p95 ms | Draws OR8 → OR9 |
|---|---|---|---|
| Waking chamber | 19.52 / 22.31 | 20.34 / 23.07 | 205 → 206 |
| Low passage | 18.40 / 19.78 | 19.03 / 20.91 | 175 → 176 |
| Gallery | 17.67 / 19.20 | 18.49 / 19.92 | 114 → 115 |
| Arena | 17.88 / 19.03 | 19.13 / 23.98 | 78 → 79 |
| Daylight entrance | 22.88 / 26.46 | 23.74 / 26.44 | 1053 → 1070 |

The shell face-array hashes matched at 257268130 for the floor and 3473609389 for the walls. The first lighting pass exceeded the verifier’s 20-light ceiling by three. The final version retints three existing fills and adds only the den light. The arena’s p95 increase merits a longer sample on the integration machine. The rock mesh spans the whole cave and is a candidate for future per-room culling. See or9before and or9outcrop for the matched logs. The reference export has no .git metadata. Its runner’s commit field is blank because it was populated by checkout-index from the exact OR8 revision.

## Compatibility for Big Steve

The published overhaul reference read 00523c156bde232e680bf77183fc5a41e8b3348e during this review. No combined Big Steve integration tree was available to test. Review any overlapping changes to opening_cavern.gd (exit, restore, lighting and mouth hooks), opening_cavern_layout.gd (visual mount), hollow_story.gd, hollow_lesson.gd, the Splitstone shader and first-camp lifecycle. No shared art files, hunter remains, targets, stake or bindings were regenerated. Apply the OR9-only patch once against the integrated OR8 tree after checking those paths. The external archive contains exact commands, patch validation, asset manifest, measurements and footage. No release packaging.
