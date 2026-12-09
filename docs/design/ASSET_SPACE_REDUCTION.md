# Asset space reduction plan

> **Status: Steps 1 and 2 applied in Job 11 (9 Dec 2026).** By then the V2 rebuilds had already cut the GLBs to 99.98 MiB, so the steps saved 11.68 MiB, not the 30 MiB estimated below: Step 1 saved 7.71 MiB on 504 GLBs and Step 2 saved 3.97 MiB. `assets/` went from 124.60 to 112.92 MiB. The older cave wildlife files were left in place. [Job 11 review](../reviews/JOB_11_ASSET_SPACE_REDUCTION_REVIEW.md)
>
> The figures below are from the 6 Dec 2026 review at `00cdbb7`.

## Baseline

`assets/` holds 181.39 MiB, leaving 18.61 MiB under the cap.

| Content | Size | Files |
| --- | --- | --- |
| GLB models | 156.78 MiB | 619 |
| WAV audio | 8.45 MiB | 34 |
| OGG audio | 7.99 MiB | 145 |
| PNG images | 6.31 MiB | 179 |
| Import sidecars, fonts, resources, and other files | 1.86 MiB | 1,049 |

Inside the GLBs, 129 MiB is vertex data and 21 MiB is the JSON header. Animation takes 6 MiB, and embedded images take less than 0.4 MiB. The models are flat-shaded, with about two vertices per triangle, so welding vertices or cutting polygons would change the look.

The vertex data breaks down as follows:

| Attribute | Size | Storage |
| --- | --- | --- |
| Weights | 32.9 MiB | 32-bit float |
| Positions | 30.3 MiB | 32-bit float |
| Normals | 30.3 MiB | 32-bit float |
| UVs | 19.9 MiB | 32-bit float |
| Joints | 8.2 MiB | 8-bit |
| Indices | 7.4 MiB | 16-bit |

A Windows export ships Godot's imported copies, which already use 16-bit weights and compressed attributes. The steps below therefore mostly shrink the repository and its budget, while the release download barely changes.

## Step 1 — Store weights and UVs at 16 bits (−26.2 MiB, no visible change)

- Rewrite every `WEIGHTS_n` accessor, and every `TEXCOORD_n` accessor whose values lie in 0–1, as normalized `UNSIGNED_SHORT`. Each weight set keeps its sum at exactly 65535. This is core glTF 2.0, so no extension is needed.
- Positions, normals, indices, animation, materials, and images stay byte-for-byte identical.
- Godot stores imported bone weights at 16 bits. With mesh compression on (`meshes/force_disable_compression=false`), it also stores UVs at 16 bits. The game already renders at this precision.
- UVs are still needed. `psx_unit_skinned.gdshader` and the building shader sample textures through them, so they must not be dropped.
- **Evidence:** [`quantize_glb.py`](../../tools/assets/space_reduction/quantize_glb.py) reduced all 619 GLBs from 156.78 to 130.60 MiB. [`compare_glb_import.gd`](../../tools/assets/space_reduction/compare_glb_import.gd) loaded each original and its rewritten copy through Godot 4.3's glTF importer and compared every surface:
  - All 619 files passed with no failures.
  - Positions and normals were identical.
  - The largest UV difference was 2.2e-5, and the largest weight difference was 1.5e-5, which is one 16-bit step.
  - The same 620 headless `Parameter "m" is null` messages appear when the originals are loaded on their own.
- **Costs:**
  - The one-time rewrite of all 619 GLBs adds about 28 MiB to the Git history.
  - Blender's exporter cannot write normalized weights. Regenerated assets therefore need a post-export pass: run it from `build_assets.ps1` or the shared export helpers, and have `check_binary_budget.ps1` or `verify_glb_assets.gd` warn about staged GLBs that still use float weights.
- **Apply:**
  1. Checkpoint the tree.
  2. Run `python -I tools/assets/space_reduction/quantize_glb.py assets/models`.
  3. Run the headless import.
  4. Run the GLB assets (`--require-gameplay-rig`), Skinned lineages, Equipment, First-person POV, Cave expedition, Shrine encounter, and World systems suites.
  5. Compare a few skinned characters and wildlife captures before and after.

## Step 2 — Remove files the game never loads (−4.4 MiB)

- **16 legacy building stages (2.0 MiB):** `assets/models/buildings/<type>_stages.glb` for animal pen, arena pit, barracks, campfire, crafting pit, crop field, forager lodge, palisade wall, river fish weir, sacred totem, shaman shack, sleeping hut, standing stone gate, storage pit, watchtower, and weapon rack. `WorldMeshBuilder.building_scene_path()` tries `building_<type>_o9_stages.glb` first, and every one of these types has that file. Keep `outpost_stages.glb`, because Outpost has no O9 version.
- **`assets/ui/valley_dawn.png` (2.3 MiB):** No script, scene, or resource references it. Only `tools/assets/CATALOG.md` mentions it.
- **Follow-ups:** Point `verify_arena_trials.gd` at the O9 arena only, and remove the matching catalogue and README rows. Generators that still write the legacy files, such as `generate_arena_pit.py` and the `gen_w*` building scripts, should stop exporting them.
- **Also worth checking:** the older cave wildlife GLBs in `assets/models/cave/wildlife/`. These are `blind_cave_salamander`, `giant_cave_bat`, `cave_bear_alpha`, `cave_hyena_den` and `cave_lion_alpha`, about 1.9 MiB together. The runtime catalogue now loads the `hollow_jaw_*` versions, so confirm which verifiers still use the older files.
- **Before deleting anything:** Confirm the result with a resource-load trace or a full suite run. A wider scan flagged 249 files with no literal path reference, but most of them are built from runtime patterns: regional outfits, lineages, Deep Dwellers, portraits, landmarks, and flood states. Only the files above have been confirmed unreachable.

## Options considered and set aside

| Option | Saving | Why not now |
| --- | --- | --- |
| Convert the music and title ambience WAVs to OGG | about 6.5 MiB | Lossy. The 12-second loops use WAV loop detection (`edit/loop_mode=0`), and switching to OGG loop flags could change the seams. Keep the short SFX as WAV for low playback latency. |
| Store weights at 8 bits instead of 16 | about 8 MiB more | Slight precision loss: the maximum weight error is 0.0039 (88% of skinned vertices are rigid). |
| Share duplicate animation clips across GLBs | 3.9 MiB | 606 identical copies, mostly `Walk`, `Idle`, `Guard*`, `Death`, `Work`, and `Attack`. Sharing them needs `AnimationLibrary` loading changes in the rig code. |
| Quantize positions and normals (`KHR_mesh_quantization`) | about 30 MiB | Needs extension support confirmed in Godot 4.3. Blender cannot write it either. |
| Lossless PNG optimisation | under 1 MiB | Small gain. Revisit only alongside Step 2. |
