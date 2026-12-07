# Asset Pipeline Improvement Plan

**Completed.** This is the original tooling, building integration, and single-leader pilot record. The current pipeline guide covers the production roster and stage contracts. Phase 10C contains the queued campaign integrations. [Asset commands](README.md) · [Asset rollout](OVERHAUL.md) · [Phase 10C](../../docs/archive/pre-v1/ROADMAP.md#slice-10c--staged-3d-assets--release-packaging)

## Objective

Build an unattended Blender-to-Godot pipeline, correct the original hut and palisade integration, and verify the imported character on one playable unit before expanding its use.

## Completed implementation sequence

| Pass | Scope | Completion criteria |
| --- | --- | --- |
| 1. Generation | Propagate Blender Python errors, document the tested version, and build into a clean staging directory. Publish the three GLBs after verification succeeds. | A failing generator exits with an error and preserves the previous assets. A successful build imports and validates both buildings and the character before publishing. |
| 2. Verification | Check the exact building stage hierarchy, faction trim through the production loader, character skin bindings, and required animations. Render the current assets using Forward+. | Invalid stages, missing skin binding, and missing required clips fail the applicable check. A successful run produces one review image for each asset. |
| 3. Building integration | Keep blueprints visually intact during construction, preserve damage feedback, and match the finished hut's local forward to the preview. Use a rectangular palisade collision shape owned by the building entity. | Unfinished and damaged buildings survive save/load with the expected visuals. Rotated huts face the preview direction. Units can pass alongside palisades, and rubble no longer blocks movement. |
| 4. Building art | Give the damaged hut a torn roof and the critical hut visibly broken rafters. Shorten or break a fence stake in the damaged stage and bring its faction marker forward. | All four states read distinctly at gameplay zoom with the PSX filter enabled. The revised assets pass the generation and runtime checks. |
| 5. Character trial | Close the limb gaps, add UVs and face material assignments, and export looping Idle and Walk clips. Try the imported rig on one opt-in unit with a hand-mounted weapon. | The character walks and turns without visible gaps. The weapon tracks the hand, and faction colors are readable. Verify the trial before replacing the procedural rig on other units. |

## Verification used for the rollout

- The first batch completed passes 1–3. The second batch used the same generation and verification path for passes 4 and 5.
- The pilot's prototype gate required Idle. Its gameplay gate added Walk, UVs, and faction trim. The current gameplay gate also checks Work, Wounded, Attack, Hit, and Death. [Current rig contract](README.md#character-contract)
- Use the normal asset import and gameplay loading paths. Keep saves and captures in temporary directories. Check both imported buildings and a procedural fallback.
- Record the Blender and Godot versions, output paths, and verification result when handing off each batch.

## First batch results

Passes 1–3 were completed with Blender 4.5.16 LTS and Godot 4.3 Forward+. The staged build imported all three GLBs, saved three review PNGs, and published the corrected hut model. The generation failure test returned exit code 1 and preserved the prior GLBs.

The verifier rejected an incorrectly named damage stage and a character mesh with a missing skin binding. The original tribesman passed the prototype check and failed the gameplay check. The building checks covered doorway alignment at two yaws, collision beside and through joined palisades, and rubble collision removal. A campaign save/load round trip preserved an untouched blueprint, a damaged wall, and a critical hut.

## Second batch results

Passes 4 and 5 were completed with Blender 4.5.16 LTS and Godot 4.3 Forward+. The damaged hut has torn thatch and exposed rafters. Its critical stage leaves broken timbers and scraps. The damaged palisade has a snapped stake, and the faction marker wraps the beam on the intact and damaged stages. All four stages were reviewed at gameplay zoom with the PSX filter enabled.

`build_assets.ps1 -RequireGameplayRig` verified and published the three regenerated GLBs. The pilot passed bone, weight, UV, faction material, and looping animation checks. The opt-in leader passed movement, turning, spear grip, and save/load. At that stage, attacks and the default roster still used procedural animation. Later batches added the skeletal action clips and promoted the full lineage roster.

The plan closed with the single-leader trial. See the [launch instructions](README.md#play-the-leader-trial) and the later [Crag-Born pilot review](README.md#crag-born-pilot).
