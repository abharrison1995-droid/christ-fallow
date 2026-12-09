# Job 11 owner review: asset space reduction Steps 1–2

Job 11 applies Steps 1 and 2 of the [asset space reduction plan](../design/ASSET_SPACE_REDUCTION.md). The tracked `assets/` tree goes from **124.60 MiB to 112.92 MiB (−11.68 MiB)**, now 87 MiB under the 200 MiB V1 target. Nothing in the game should look or play differently.

The plan estimated −30 MiB at `00cdbb7`. The Prehistoric V2 rebuilds since then replaced most of the GLBs with leaner exports (156.78 MiB of GLBs then, 99.98 MiB before this job), so Step 1 had less to save.

## What changed

| Step | Change | Saving |
| --- | --- | --- |
| 1 | 504 of the 629 GLBs now store skin weights and 0–1 UVs as normalized 16-bit values (core glTF 2.0). The other 125 had nothing to convert. Positions, normals, indices, animation and materials are unchanged. | −7.71 MiB |
| 2 | Deleted the 16 legacy `assets/models/buildings/<type>_stages.glb` files the game never loads (each type loads its `building_<type>_o9_stages.glb`) and the unreferenced `assets/ui/valley_dawn.png`, with their `.import` sidecars. `outpost_stages.glb` stays: the Outpost has no O9 file. | −3.97 MiB |

**Keeping it that way.** Blender exports float weights and UVs, so a re-export would undo Step 1 for that file.
- `check_binary_budget.ps1 -Staged`, which the pre-commit hook runs, now prints a `NOTE:` for each staged GLB that still holds float weights or UVs, with the command to fix it. It is a note, not a failure.
- `quantize_glb.py --list <paths>` prints the GLBs that still need converting.
- `build_assets.ps1` quantizes the base tribesman before it verifies and publishes it.
- The [asset pipeline README](../../tools/assets/README.md#16-bit-weights-and-uvs) documents the step.

**Follow-ups to the deletions.**
- `verify_arena_trials` and `verify_settlement_assets` load the O9 building files.
- `build_assets.ps1` no longer builds the legacy Sleeping Hut and Palisade, which it would otherwise have republished. It now builds only the base tribesman.
- The catalogue's title art link points at `title_mammoth.png`, the art the title screen loads.
- Four older generators still write legacy building files into the folder they are given: `generate_village_building.py`, `generate_settlement_assets.py`, `generate_arena_pit.py` and `generate_wildcard_models.py --weir-stages`. I left them as they are and documented this in the README ([retired building files](../../tools/assets/README.md#retired-building-files)). Their README commands run into a staged copy.

**Left in place.** The five older Hollow Jaw cave animals in `assets/models/cave/wildlife/` (`blind_cave_salamander`, `giant_cave_bat`, `cave_bear_alpha`, `cave_hyena_den` and `cave_lion_alpha`, about 1.8 MiB) are not loaded at runtime; the game uses the `hollow_jaw_*` files. But `generate_cave_wildlife_v2.py` rebuilt them in V2 on 8 Dec, and the `extract_cave_clips.gd` tool reads `giant_cave_bat.glb`. Removing them means changing that generator, so it is your call.

## What the evidence covers

**Importer comparison (Step 1).**
- `compare_glb_import.gd` loaded each of the 629 original GLBs and its quantized copy through Godot 4.3's glTF importer and compared every surface, skeleton and animation. `COMPARE PASS | 629 files | 0 failures`.
- Positions and normals are identical. The largest UV difference is 2.2e-5 and the largest weight difference is 1.5e-5, one 16-bit step.
- The 629 `Parameter "m" is null` messages also appear when the originals are compared with themselves.

**Suites.** Every case ran through `run-case.ps1` with `-QuitFrames 60000`, one Vulkan process at a time, after a clean headless import. The changed tree is `bd19626` plus this job. The baseline is a clean `bd19626` worktree.

| Suite | With Job 11 | On `bd19626` |
| --- | --- | --- |
| `verify_glb_assets --require-gameplay-rig` | PASSED, 709 checks | PASSED, 709 checks |
| `verify_equipment_system` | PASSED, 332 checks | — |
| `verify_cave_expedition` | PASSED, 161 checks | — |
| `verify_shrine_encounter` | PASSED, 45 checks | — |
| `verify_opening_cavern` | PASSED, 188 checks | — |
| `verify_world_systems` | PASSED, 277 checks | — |
| `verify_o9_building_styles` | PASS, 60 checks | — |
| `verify_settlement_assets --batch=settlement` and `--batch=farm` | PASSED | — |
| `verify_skinned_lineages` | fails roster and lineage clip checks | **same failures** |
| `verify_crag_born` | fails 13 rig and role checks | **same failures** |
| `verify_role_kits` | fails weapon mount and attack checks | **same failures** |
| `verify_valley_assets` | fails the Boar and Sabertooth skin and jaw checks | **same failures** |
| `verify_first_person_pov` | fails "Side swing hits wildlife beside the aimed villager" | **same failure** |
| `verify_settlement_assets --batch=warband` | fails "Warrior collects the available rack equipment" | **same failure** |
| `verify_arena_trials` | known baseline: later Arena checks fail and time out | (known) |
| `verify_river_fish_weir` | known baseline: east-bank LMB placement | (known) |

For each failing suite, the failing checks with Job 11 are exactly the set on the baseline. They predate this job and are recorded in [VERIFICATION.md](../VERIFICATION.md#known-baseline-exceptions). Most look like fallout from the V2 body and wildlife re-exports, and are worth a separate look.

**Renders before and after.** I compared `verify_glb_assets` review renders (1600×900) from the baseline and from the changed tree:
- The tribesman render is identical across two baseline runs. With Job 11, 115 of its 1.44 million pixels differ (0.008%), 18 of them by more than 8 levels out of 255. These are sub-pixel edge shifts from the 16-bit weights, and nothing is visible.
- The building renders (Arena, Palisade, Sleeping Hut, Weapon Bench) differ between two baseline runs by as much as by the change (0.01–0.3% of pixels, from animated flames and dressing). Building GLBs carry no skin weights, so Step 1 only touched their UVs.

## Try it

Open any save or start a game. The buildings, villagers, wildlife and cave animals should look exactly as before. The title screen is unchanged: it never used `valley_dawn.png`.
