# Christ Fallow wildcard models

Six Blender review models. Phase 10A-4 promoted the River Fish Weir, and 10C-2 promoted the Antler Beacon and Obsidian Cache. The sheets use the game's lighting and PSX filter. [Gameplay-scale sheet](previews/wildcard-gameplay.png) · [Close views](previews/wildcard-close.png)

| Pick | Model | Gameplay use | Integration status |
| --- | --- | --- | --- |
| 1 | **Antler Beacon** | A carved ward suspended between split antlers marks each dry bank of a northern ford. | Promoted in 10C-2 with solid bases and a clear route through the ford. [Prototype GLB](models/wildcard/antler_beacon.glb) · [Production GLB](../../../assets/models/environment/antler_beacon.glb) |
| 2 | **River Fish Weir** | A shallow-water food source. Woven walls funnel fish into a reed basket. | Promoted in 10A-4 with bank placement, ford clearance, and Forager hauling. [Prototype GLB](models/wildcard/river_fish_weir.glb) · [Production asset](../README.md#river-fish-weir) |
| 3 | **Mossback Ibex** | A wary herd animal for rocky slopes and the valley rim. Swept horns distinguish it from the deer. | Add a quadruped rig, bounding gait, slope-aware routes, and a body-sized hit volume. [GLB](models/wildcard/mossback_ibex.glb) |
| 4 | **Obsidian Cache** | A low, cloth-marked stone deposit on the northwestern cave approach. | Promoted in 10C-2 as a one-use Flint reward with a proximity prompt and v4 persistence. [Prototype GLB](models/wildcard/obsidian_cache.glb) · [Production GLB](../../../assets/models/environment/obsidian_cache.glb) |
| 5 | **Shell Courier Kit** | A roll pack with a shell-marked flap for a trader, messenger, or diplomatic escort. | Fit the pack to the shared chest mount and check the gait, crest clearance, and faction trim. [GLB](models/wildcard/shell_courier_kit.glb) |
| 6 | **Mammoth-Bone Sled** | A load platform with bone runners for hauling stone, timber, or a large carcass. | Add a tow attachment, a turning envelope, and loaded and unloaded movement checks. [GLB](models/wildcard/bone_sled.glb) |

[Production plan](../OVERHAUL.md#wildcard-model-round) · [10C-2 decision and gameplay checks](../../../docs/archive/pre-v1/ROADMAP.md#10c-2-wildcard-landmarks)

## Regenerate and verify

Create the staged source copy and load the verifier launcher. To verify the checked-in GLBs, copy `tools/assets/examples/models/wildcard/` to `assets/models/wildcard/` in that staged project and run the import and verifier below. Run Blender when regenerating the models. [Staging setup](../README.md#stage-a-source-copy)

```powershell
.\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\generate_wildcard_models.py -ScriptArgs @('--out-dir', (Join-Path $staged 'assets/models'))
& $godot --headless --editor --path $staged --import
Invoke-FallowCheck verify_wildcard_models.gd -Source $staged -Resolution 1600x900 -QuitAfter 1800 -FixedFps 0 -Capture
```

`WILDCARD MODEL VERIFICATION PASSED` confirms all six scenes imported with visible geometry and both PSX sheets were written. Review the sheets at gameplay scale and close range before replacing the published previews. [Verifier](../../../scripts/tools/verify_wildcard_models.gd)
