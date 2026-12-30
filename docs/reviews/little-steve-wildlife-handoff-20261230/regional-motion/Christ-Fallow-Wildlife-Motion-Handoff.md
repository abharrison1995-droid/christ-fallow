# Christ Fallow - wildlife motion review handoff

## Scope and base
- Assigned 50 species: 20 Earthroot Highlands, 20 Splitstone Canyon, 10 Crown Peaks. No Sunbough, Eden, Reedwater, shared/core, cave variants, mounts or saddle changes.
- Exact source base `00523c156bde232e680bf77183fc5a41e8b3348e`; assignment tip `87750a9050c62b0bae98b0b907102fdedc26e02c`. Source is the previous *review-candidate* regional visual pack at those pinned baselines, not a live game checkout. Each immutable visual source SHA is in manifest.
- 189 new clips, 307 original clips preserved for all three LODs. Walk: 33 new / 17 retained. Run: 17 new / 28 retained / 5 non-applicable. Jump/Hop: 26; Pounce: 7; JumpAttack/TalonStrike: 9; Attack: 40. Additional foraging, threat, land, flight, stalk and bask motions are explicitly named. 49 separate grounded gait alternatives were added after audit, never overwriting the old gait names.

## How to review
- Extract all ten region ZIPs into an isolated folder. They contain `preview/new`, `preview/lod1`, `preview/lod2`, and per-pack `manifest.json` (keep each manifest separately if combining packs). Extract the source/preview ZIP in the same folder. `preview/original` is optional: populate with the preceding visual LOD0 handoff to compare original motion. Do not overwrite live project files.
- Godot 4.8: `godot --headless --path preview --editor --import --quit`, then `godot --path preview --script res://inspect_motion.gd`. Choose species, LOD, and animation. Preview-only UI; startup checked headlessly, actual render reel built with separate tested `render_motion.gd`.
- Clip names ending `-loop` in the GLBs import as looping animations without that suffix in Godot. Check import name and flags rather than assume from name; map explicit named clips, never choose the first special animation.
- The GLBs are editable via glTF import in Blender. They contain appended 24fps keyed local rotation and translation tracks. Reproduction: place the previous exact `assets/new`, `assets/lod1`, `assets/lod2` in the isolated source tree, install NumPy/SciPy, run `python sources/author_motion.py --all`. The coverage JSON preserves all authoring choices. Original buffers, nodes, skin and mesh data remain unmodified.

## Integration order, after visual approval
1. Verify expected filename and hash, glTF clip duration/loop, skeleton and marker transforms. Preserve original assets/versioning.
2. Compare existing Walk/Run with `Walk_Grounded`/`Run_Grounded` where present at matching controller speed. Test actual terrain, foot plants, transitions and stable speed matching. The latter candidates are conservative fast gaits or trots, not guaranteed full sprint replacements.
3. Prototype one small predator with Jump, Pounce and JumpAttack. Keep controller ownership of world travel and physical contact; visual root Y must not double controller jump/vertical trajectories.
4. Prototype one heavy grazer's explicitly named grounded reaction or attack; proposed contact marks are visual estimates, not gameplay damage events.
5. Verify birds' wing clearance and flight control separately. The approved source meshes use folded single-bone wings and do not support production-quality spreading without a future rig/mesh change. Treat the new flight clips as review candidates only.
6. Verify terrain, hit shapes, live target contact, AI/behavior selection, small-to-large encounter performance and visual/angular blend quality in the actual game prior to rollout. No AI, damage, spawn, equipment, weapon, movement controller or game code changes are included in this pack.

## Tested
- Actual Godot 4.8 isolated import; 50 models x 3 exported LODs, plus reference LOD0; 1,795 clip instances and 439,491 bone pose samples. No failures, no sampled loop endpoint seams. Source mesh and triangle totals exact: LOD0 226,982; LOD1 128,628; LOD2 59,197 inclusive of markers.
- Existing gait mesh-ground audit is 32 instants per source clip, relative to the rest minimum Y. Flagged when more than 35% Walk samples or 80% Run samples were above 5% hip height, or more than 25% penetrated deeper than 5% hip height. A conservative Y correction keeps the new grounded gait sample minimum at the rest-floor threshold. This is not physics foot-contact proof or world slip measurement.
- Full isolated real engine reel at 18 fps. See review PDF and index for actual shot times/poses. User's live-game review and sign-off remain outstanding.
