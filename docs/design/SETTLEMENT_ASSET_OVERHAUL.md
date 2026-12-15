# Settlement asset overhaul

**Status on 9 December 2026.** The owner set a maximum of 1,300 triangles for settlement and building assets after reviewing the 1,282-triangle hide-drying rack. Each batch pairs an art review with a naming review.

**Batch 1 accepted.** The Sleeping Hut peaks at 1,158 triangles, the Storage Mound at 1,150 and the Tribal Campfire at 841. The owner selected Sleeping Hut and Storage Mound and kept Tribal Campfire. The Storage Mound received 22 cm of additional height in its upper structure within the existing placement footprint. All nine starter props pass the cap.

**Batch 2 preview.** The staged Forager & Hunter Lodge peaks at 940 authored triangles, the Crop Field at 616, the Animal Pen at 1,084 and the River Fish Weir at 784. All seven companion props pass the cap. The review includes an adult Crag-Born at gameplay scale.

**Batch 2 accepted.** The four food and husbandry buildings use the approved models at their existing production paths. The owner also approved four species-specific ground pens and both Roosts with raised perches. The mount housing models are staged for gameplay integration.

**Batch 3 accepted.** The owner approved the four revised models and the names Crafting Pit, Gear Rack, Weapon Bench and Training Hall. All four models and ten companion props passed the 1,300-triangle cap. The review includes an adult Crag-Born at gameplay scale.

**Batch 4 accepted.** The owner approved the four revised models and the names Palisade, Stone Gate, Watchtower and Outpost. The promoted models pass the 1,300-triangle cap in every state, including lineage and stock combinations.

**Batch 5 accepted.** The owner approved Sacred Totem, Healing Shack, Trial Arena and Sky Roost. The revised ritual buildings, both Arena exports, the Roost trough and the lighter water surface are installed.

**Batch 6 accepted.** The owner approved the five revised modules and the twelve catalogue names. The Harvest and Winter packs are installed and all four packs meet the module cap, including ambient embers and smoke. The Wild Bands layout remains a W5 preview.

**Audit on 15 December 2026.** The owner allows up to 10% over the cap (1,430). All 62 settlement files pass 1,300. The six bone-shrine and ritual-site props hold 2,298–2,928 triangles per file, but each shows one state at a time and peaks at 1,115–1,253. The Hollow Bark Cave landmark (1,312) is the only natural-world prop within the 10% band. Nothing needs a rebuild.

**Batch 7 complete.** All 69 production GLBs pass the strict budget audit. The highest assembled production building reaches 1,296 triangles. The final sweep also applies the approved Sleeping Hut and Storage Mound names.

## Budget and starting inventory

The cap applies at the highest imported detail to each settlement prop, each separately spawned festival module and every visible configuration of a building. For a building, count the active damage stage, shared visible geometry, the heaviest compatible lineage dressing and the heaviest compatible stock state. Count visible meshes even when they also supply collision. Collision-only geometry and empty sockets contribute zero. Compare the full GLB counts and bytes as well, since the game loads geometry for inactive stages and alternative kits when it loads the asset. [Pipeline rule and checker](../../tools/assets/README.md#settlement-triangle-cap)

| Inventory | At or below 1,300 | Over 1,300 |
| --- | ---: | --- |
| 19 primary building GLBs | 7 | 12, with Sleeping Hut highest at 2,396 |
| 16 older building fallback GLBs | 14 | Crop Field at 1,372 and Blood-Pit Arena at 1,332 |
| 30 standard settlement props | 30 | 0, with Fish Drying Rack highest at 1,076 |
| 12 festival modules in four packs | 7 | 5, with Harvest Baskets highest at 3,424 |

Measure the V2 library with `python tools/assets/verify_settlement_triangles.py --audit`. Use the strict checker on staged exports as each phase ships. The final library must pass across all shipping files. Align retention of the 16 fallback GLBs with the existing Job 11 reference and removal review. Any retained fallback must meet the same cap. Keep the Outpost export, which is the primary model. [Asset space reduction](ASSET_SPACE_REDUCTION.md)

## Phases

Keep the Prehistoric V2 palette, irregular timber, layered hide and thatch, and baked vertex shading. Use the hide-rack example as a guide for simplifying narrow cords, repeated slats and tiny bevels. Preserve silhouettes, recognizable materials and interaction cues at gameplay camera distance. Use fewer material surfaces where the palette can share a vertex-colored material. Preserve regional and faction tint slots and any separate emissive materials that the game reads. Include an adult tribesman at gameplay scale in model comparisons and settlement reference images.

| Phase | Buildings and their baseline peak triangles | Settlement objects | Review and gameplay checks |
| --- | --- | --- | --- |
| **0. Baseline and pilot setup** | Capture the current starter settlement at ground and command distance. Record peak and full-file counts before re-export. | Use the 1,282-triangle hide-drying rack as the style sample. Review its Wild Bands role alongside the existing Crafting Pit hide-tanning frame. | Establish a repeatable same-seed density scene. Present the first label options with the pilot captures. |
| **1. Starter settlement** | Tribal Campfire 1,152, Sleeping Hut 2,396, Storage Mound 2,296 | Feast table, feast bench, roast spit, hide lean-to, windbreak, clothesline, stilt granary, honey rack, grinding quern | Start with the hut to prove the largest required cut. Verify the Build drawer, placement and rotation, hut doorway and sleep access, campfire light and healing, storage access, damage stages and save/load. |
| **2. Food and husbandry** | Forager & Hunter Lodge 1,396, Crop Field 1,468, Animal Pen 1,984, River Fish Weir 876 | Beehive row, bake oven, scarecrow, wattle hurdle, pen feed trough, water bucket, fish drying rack | Check crop growth visibility and harvest, walkable fields and pens, feeding and taming, and weir snap, flow and fishing. Check water and feed fill in their heaviest visible states. Check the shared bucket once for both Pen and Roost. |
| **3. Crafting and training** | Flint-Knapping & Crafting Pit 2,088, Weapon & Armor Rack 1,772, Weapon Crafting Station 1,548, Tribal Barracks 1,352 | Paint table, pattern board, tattoo kit, hide-tanning frame, knapping station, bowyer bench, bow rack, fletcher bench, arrow rack, practice mask | Verify Build, crafting and training menus, equipment access, training, and prop clearance. Give the storage rack and crafting station clearly distinct names. |
| **4. Defences and outposts** | Log Palisade 824, Standing-Stone Gate 760, Lookout Watchtower 1,340, Regional Outpost 748 | Outpost gate, platform and brazier | Check adjoining walls, split gate colliders and passage, tower firing and brazier anchors, regional placement, and Outpost empty, half-full and full stock states. Verify rival and distant settlement visuals as well. |
| **5. Ritual, arena and flight** | Sacred Totem 698, Shaman's Healing Shack 2,136, Blood-Pit Arena 1,480, Sky Roost 904 | Roost feed trough and the previously reviewed shared water bucket | Check healing and ritual effects, walkable arena and bout flow, all four brazier mounts, and Roost perch and mount access. Compare emissive cues and silhouettes after dark. |
| **6. Festival and camp variants** | Reuse the approved camp structures and props in their group layouts. | Review all 12 modules in Shared, Bones, Harvest and Winter. Cut Feast Platter, Harvest Baskets, Grain Sheaf, Evergreen Boughs and Vigil Candles first. Review Wild Bands camp dressing with W5 when that runtime is ready. | Check celebration modules across day, dusk and night, festival start and cleanup, and camp approach clearance. Verify the label choices in the festival text and catalogue wherever they appear. |
| **7. Full settlement sweep** | All 19 primaries and every retained fallback | All 30 standard props, all festival modules and any promoted band-camp props | Run the strict library audit and the dense-settlement comparison. Play from a fresh campaign and a pre-overhaul save. Check approved names, active stages, density metrics and visual consistency. |

## Naming review with the owner

For each batch, put the current name, the object in its gameplay setting, and one plain and one more setting-specific label on the same review sheet. Record the owner's selected name or decision to keep the current one before changing labels. Building labels come from `GameData.BUILDINGS[key]["name"]`. Update authored tutorial, HUD, build hints, map or event copy where it uses the old name. Use catalogue labels for props with no player-facing name. Preserve the saved building type keys, prop IDs, resource paths and runtime node contracts. The save loader uses those keys to restore existing campaigns. [Building definitions](../../scripts/core/game_data.gd#L1259) · [Save validation](../../scripts/core/campaign_save.gd#L279)

The first naming review recorded these decisions.

| Original name | Approved name | Saved key |
| --- | --- | --- |
| Tribal Campfire | Tribal Campfire | `CAMPFIRE` |
| Living Hut | Sleeping Hut | `SLEEPING_HUT` |
| Storage Shack | Storage Mound | `STORAGE_PIT` |

## Batch 3 crafting and training review

| Current name | Approved name | Setting-specific option | Peak triangles before → after | Triangles across all stages before → after |
| --- | --- | --- | ---: | ---: |
| Flint-Knapping & Crafting Pit | Crafting Pit | Flint Workshop | 2,088 → 1,076 | 7,518 → 5,514 |
| Weapon & Armor Rack | Gear Rack | War Gear Rack | 1,772 → 1,068 | 7,498 → 6,090 |
| Weapon Crafting Station | Weapon Bench | Flint & Hide Bench | 1,548 → 656 | 4,244 → 2,460 |
| Tribal Barracks | Training Hall | Warband Hall | 1,352 → 950 | 5,912 → 5,108 |

The Crafting Pit has an open hide canopy over stone work surfaces and a low hearth. The Gear Rack shows finished gear on an open lashed frame. The Weapon Bench has a clear working surface with materials and a tool rail. The Barracks uses a front-facing thatch gable with ochre entrance panels.

The previews retain the existing V2 paint table, pattern board, tattoo kit, hide-tanning frame, knapping station, bowyer bench, bow rack, fletcher bench, arrow rack and practice mask. These range from 132 to 650 triangles per prop. All four staged building GLBs together contain 19,172 triangles across all damage states and lineage alternatives, down from 25,172. The original scene paths, stage and dressing names, marker transforms and collision nodes passed the contract comparison. The authored budget check used `verify_settlement_triangles.py` with four `--building` and ten `--prop` inputs. The approved GLBs use the existing primary campaign paths and building type keys.

An isolated Godot 4.3 campaign passed 66 checks with `--headless --path <review-project> --fixed-fps 60 --script res://scripts/tools/verify_crafting_review_headless.gd`. The check exercised the Build button and B shortcut, rotation and mouse placement for all four buildings, crafting and equipment, training XP, damage and warm reload.

After promotion, `run-case.ps1 -Id b3-approved -Project <review-project> -QuitFrames 60000 -Script res://scripts/tools/verify_crafting_approval.gd` passed 74 Forward+ checks with the promoted models and approved labels. The check covered the Build button and B shortcut, all four placements, the Weapon Bench prompt and E shortcut, the recipe button, damage and warm reload. Godot logged rendering resource cleanup warnings on shutdown.

## Batch 4 defences and outposts review

| Original name | Approved name | Setting-specific option | Peak triangles before → after | Triangles across all stages before → after |
| --- | --- | --- | ---: | ---: |
| Log Palisade | Palisade | Timber Palisade | 824 → 666 | 4,268 → 3,952 |
| Standing-Stone Gate | Stone Gate | Megalith Gate | 760 → 564 | 4,078 → 3,686 |
| Lookout Watchtower | Watchtower | Beacon Tower | 1,340 → 1,148 | 7,268 → 6,884 |
| Regional Outpost | Outpost | Waypost | 748 → 870 | 4,128 → 4,404 |

The palisade uses a 3.2 m span with paired rails at consistent heights. The gate retains two independent pier colliders and a stone lintel. The watchtower exposes its brazier and uses a side ladder in its visual design. Its firing markers now sit above each surviving deck and its brazier lights follow the corresponding flame meshes. The outpost adds a sheltered stock area and a marked loading entrance. Its three existing companion props pass the cap at 344, 408 and 296 triangles for the gate, platform and brazier respectively.

The four promoted buildings contain 18,926 triangles across all damage states, lineage kits and stock alternatives, down from 19,742. The four files together increase in size from 2,050,288 to 2,107,992 bytes. All existing collision nodes, stock nodes, damage-stage roots and lineage kit names passed the export contract check. The tower firing and brazier-light positions are the documented transform changes. A separate Blender check tested 1,008 points through the visible gate across six lineage kits and the three standing stages. The approved GLBs use the existing campaign paths and building type keys.

The final draft passed `run-case.ps1 -Id b4-final -Project <review-project> -QuitFrames 60000 -Script res://scripts/tools/verify_defence_review.gd` in Godot 4.3 Forward+. The check opened Build by button and B, placed and rotated all four models, checked the palisade joint, exercised the gate at eight rotations and through damage and reload, verified tower firing and brazier positions, and cycled the stocking states at the authored forest outpost. The run exited 0 with its pass marker. Godot logged rendering resource cleanup warnings at shutdown.

The promoted batch passed `run-case.ps1 -Id b4-approved -Project <review-project> -QuitFrames 60000 -Script res://scripts/tools/verify_defence_approval.gd`. This reran placement and the defence checks with the four approved labels and confirmed the Outposts panel text. The run exited 0 with its pass marker. Renderer cleanup warnings repeated at shutdown.

## Batch 5 ritual, arena and flight review

| Original name | Approved name | Setting-specific option | Highest imported stage before → after | Triangles across all GLB stages before → after |
| --- | --- | --- | ---: | ---: |
| Sacred Totem | Sacred Totem | Ancestor Totem | 698 → 657 | 3,994 → 3,868 |
| Shaman's Healing Shack | Healing Shack | Boneweaver's Hut | 2,136 → 758 | 7,286 → 4,720 |
| Blood-Pit Arena | Trial Arena | Blood Ring | 1,480 → 1,228 | 5,379 → 4,471 |
| Sky Roost | Sky Roost | Windwatch Roost | 904 → 904 | 6,892 → 6,892 |

The Totem has a carved face above the ember offering. The Healing Shack has an open treatment bay with two visible pallets. Its three existing lamp nodes move to the medicine bowl in the corresponding stage. The Arena retains both entries and its four brazier anchors while using continuous stone bowls and simpler split rails. The fitting and naming review shows an adult Crag-Born at game scale in every view.

The four primary GLBs contain 19,951 triangles across all stages and lineage alternatives, down from 23,551. Their combined size drops from 2,464,496 to 2,179,468 bytes. The Arena's retained fallback drops from 1,332 to 1,080 authored triangles at peak. Runtime flames raise the preferred Arena to 1,260 and the fallback to 1,112. The filled trough drops from 380 to 132 triangles. The water surface matches the bucket's ten-sided rim and reduces the filled bucket from 1,068 to 340 triangles. With both filled props present, the intact Sky Roost and its dressing drop from 2,352 to 1,376 triangles before any terrain skirt.

The existing four-perch Sky Roost remains the campaign model. The promoted assets retain their original import paths and stable building type keys. The approved Teratorn and Azhdarchid Roosts are shown at their distinct sizes and retain their raised decks, ramps and gate clearance. They remain staged for species selection, occupancy, ground routing and save integration.

The strict export audit and the hierarchy and marker comparisons passed. The six-lineage Godot assembly probe counted Arena flames, critical smoke and collapse debris. The maximum with those effects was 916 for the Totem, 982 for the Healing Shack, 1,260 for the Arena and 1,000 for the Sky Roost, before optional ground skirts and separately placed props.

The Forward+ import and rig check `verify_glb_assets.gd` passed 673 checks. The O9 suite `verify_o9_building_styles.gd` passed 60 checks across 912 lineage and region combinations and 21 renders. The live flight suite `verify_sky_scouts.gd` passed 157 checks, including taming, mounting, Roost use, return and reload. The older Arena verifier hit the existing post-placement baseline failure recorded in [Verification](../VERIFICATION.md#known-baseline-exceptions).

The Batch 5 campaign fixture passed `run-case.ps1 -Id b5-review-verified -Project <review-project> -QuitFrames 60000 -Script res://scripts/tools/verify_ritual_arena_and_flight.gd`. It exercised the Build button and B shortcut, rotation and placement, the Faith button and R shortcut, patron selection, healing, Arena passage and E interaction, bout start and completion, brazier intensity, the furnished Roost with clear prop slots, and damage and warm reload. Godot logged resource cleanup errors on exit.

The promoted batch passed `run-case.ps1 -Id b5-approved-final -Project <review-project> -QuitFrames 60000 -Script res://scripts/tools/verify_batch5_approval.gd`. The fixture verified the four approved labels in Build, the Healing Shack objective, Arena access through Colony and E, bout start and completion, healing, filled Roost props, damage and warm reload. The installed GLBs matched the review hashes and the import settings retained their original contents. Godot reported null material and resource cleanup diagnostics.

## Batch 6 festivals and camp review

| Pack | Original module | Approved name | Setting-specific option | Imported triangles before → after |
| --- | --- | --- | --- | ---: |
| Shared | Banner | Painted Banner | Ochre Standard | 206 → 206 |
| Shared | Garland | Shell Garland | Offering Garland | 1,008 → 1,008 |
| Shared | Hearth Brazier | Hearth Brazier | Gathering Fire | 336 → 336 |
| Bones | Ancestor Pole | Ancestor Post | Lineage Pillar | 384 → 384 |
| Bones | Bone Cairn | Bone Cairn | Cairn of Kin | 848 → 848 |
| Bones | Incense Bowl | Incense Bowl | Ancestor Smoke Bowl | 288 → 288 |
| Harvest | Feast Platter | Feast Tray | Offering Platter | 1,936 → 900 |
| Harvest | Harvest Baskets | Harvest Baskets | Gatherers' Baskets | 3,424 → 1,114 |
| Harvest | Grain Sheaf | Grain Bundle | First Sheaf | 2,520 → 961 |
| Winter | Evergreen Boughs | Fir Boughs | Solstice Greens | 2,620 → 737 |
| Winter | Vigil Candles | Vigil Candles | Longest Night Lights | 1,400 → 715 |
| Winter | Antler Chimes | Antler Chimes | Frost Chimes | 328 → 328 |

The Prehistoric V2 revision gives the feast tray a carved rim and visible portions, the baskets continuous woven bands, and the grain bundle an uneven crown and rawhide tie. Fir boughs use layered sprays with frosted tips. Seven individual stone cups carry the winter candles. The two revised pack files preserve the scene roots, child mesh names, pivots and one mesh per module. Shared and Bones are byte-identical to the current packs. The approved catalogue names use the existing runtime module IDs.

All four installed packs passed the strict triangle audit. Across the four pack files, total authored geometry drops from 15,298 to 7,825 triangles, and size drops from 1,451,940 to 635,604 bytes. The largest assembled module is Harvest Baskets at 1,114 triangles. A fully populated Harvest ring goes from 17,780 to 7,970 triangles and Winter goes from 11,244 to 6,108. These counts include ambient ember and smoke draws at their maximum simultaneous particle count. The camp buildings, residents and one-shot ceremony effects add to the rendered scene.

The reference views reuse the approved campfire, hut and settlement props in the game's festival slots, with an adult Crag-Born at game scale in each view. The Wild Bands layout shows the 1,282-triangle drying rack beside the campfire, hide lean-to and windbreak. The camp layout is a concept for W5. [Wild Bands design](WILD_BANDS.md)

The Batch 6 review passed 188 Forward+ checks with `run-case.ps1 -Id b6-festival-review -Project <review-project> -QuitFrames 60000 -Script res://scripts/tools/verify_festival_pack_review.gd`. It exercised all twelve module imports, the three festival dates, clear approaches, hearth interaction and the Begin Ceremony button, both skip keys, active and completed festivals through warm and cold reload, and dressing removal at dawn and on campaign teardown. It recorded 6,020, 7,970 and 6,108 triangles for the fully populated Bones, Harvest and Winter rings with ambient effects. The run exited 0. Godot reported resource cleanup errors on exit.

The installed GLBs match the reviewed hashes. A clean Blender 4.5 build via `generate_festival_kits.py --props-out <directory>` reproduced the approved module counts and scene hierarchy. The installed Winter GLB comes from the review export, which retains the imported Antler Chimes mesh.

## Batch 7 final settlement sweep

| Asset | Imported peak before → after | Assembled production peak |
| --- | ---: | ---: |
| Forager & Hunter Lodge | 1,396 → 940 | 966 |
| Crop Field | 1,468 → 616 | 970 |
| Animal Pen | 1,984 → 1,084 | 1,086 |
| River Fish Weir | 876 → 784 | 786 |
| Retained Crop Field fallback | 1,372 → 1,019 | — |

The four production names follow the existing Build catalogue. The replacement assets preserve the stage, kit, collision and interaction contracts. The Crop Field's intact stage renders at 940 triangles with ripe rows. The critical stage peaks at 970 with smoke and the status bar. Two instanced meshes render the stalks and grain heads where the intact field previously used 40 individual meshes. Critical smoke uses seven low-poly puffs. The fallback keeps its authored crop nodes and original stage, collision and interaction transforms.

`python tools/assets/verify_settlement_triangles.py` passed all 19 primary building GLBs, 16 retained building fallbacks, 30 regular props and four festival packs with 12 modules. The sweep reduced authored geometry across all stages and kits from 160,851 to 132,109 triangles (17.9%) and GLB payload from 15,661,768 to 13,685,788 bytes (12.6%). The Godot assembly probe counted each production stage across the six playable lineage kits, full compatible stock, procedural crops and Arena flames. It also allowed for the maximum terrain skirt, status bar and overlapping smoke and collapse debris. The highest result was the critical Sleeping Hut at 1,296 triangles. Separately spawned props and festival modules have their own budgets and contribute to the scene totals below.

### Crowded settlement performance

Both Forward+ comparisons used Crown Ridges seed 17394, the same overhead camera, 1600×900 and 112 units. The standard case ran 18 buildings for 100 sampled frames after 45 warmup frames. The dense case ran 28 buildings, 31 companion props and ten active Harvest modules for 125 sampled frames after 65 warmup frames. Each used one run per version on the same AMD Radeon device.

| Metric | 18 buildings before → after | 28 buildings with Harvest before → after |
| --- | ---: | ---: |
| Median frame time | 182.5 → 165.7 ms | 157.4 → 114.9 ms |
| 95th-percentile frame time | 300.7 → 197.4 ms | 245.7 → 142.9 ms |
| Median draw calls | 2,609 → 2,495 | 3,256 → 3,074 |
| Median visible primitives | 628,831 → 613,812 | 673,827 → 649,669 |
| Median shadow primitives | 476,887 → 462,653 | 560,850 → 539,098 |
| Reported video resource bytes | 278,087,698 → 277,354,046 | 284,547,902 → 282,027,038 |

The dense runs exceeded 16.7 ms on every sampled frame. The timing differences describe these captures on the verification host. Godot emitted renderer cleanup diagnostics in both versions and shader-cache diagnostics in some runs.

The separate first-view probe assembled the four food and husbandry buildings in a fresh process and then repeated assembly three times. First assembly took 583 → 277 ms and the elapsed time from assembly to the first drawn frame took 329 → 299 ms. Repeated assembly ranged from 4.2–5.1 → 1.2–2.4 ms. The repeated first frames ranged from 14.2–50.2 → 14.2–21.4 ms.

The performance and first-view cases used `run-case.ps1 -Id <case> -Project <before-or-after> -QuitFrames 60000 -Script res://scripts/tools/benchmark_settlement_sweep.gd` with the benchmark flags preserved in the case logs.

### Campaign and save checks

`run-case.ps1 -Id b7-assembled-final -Project <after> -QuitFrames 60000 -Script res://scripts/tools/verify_assembled_settlement_cap.gd` exited 0 with the assembled budget pass marker for all 19 production buildings.

`run-case.ps1 -Id b7-gameplay-shore -Project <after> -QuitFrames 60000 -Script res://scripts/tools/verify_final_settlement_sweep.gd -CaseArgs @("--old-save=<historical-v5>")` exited 0 with the gameplay pass marker. The fresh Crown Ridges campaign confirmed Sleeping Hut, Storage Mound and Tribal Campfire in Build. It opened Build from the HUD and with B, rotated and placed all four food and husbandry buildings using T and a world click, and exercised the Lodge bonus, sowing, tending, harvest, E taming, feeding, the Fields & Herds summary and dry-bank fishing. Warm reload restored all four damaged buildings and the replanted crop rows. A separate fresh campaign scene loaded a 30 November v5 save and matched all 39 saved buildings by faction, type and position. Godot reported rendering resource cleanup diagnostics at shutdown.

## Mount housing

Use the accepted pen's lashed timber and stone palette for four distinct ground pens. Teratorn and Azhdarchid get separate open Roosts with room to walk through the gate before taking off. The dimensions describe clear interior space and the clear opening, in metres. Use the adult animal even when the first occupant is young. Measure the largest regional model as part of the species.

| Mount | Clear interior | Gate opening |
| --- | ---: | ---: |
| Deer | 5.4 × 6.0 m | 3.2 m |
| Boar | 5.6 × 5.6 m | 3.2 m |
| Triceratops | 8.4 × 9.4 m | 4.8 m |
| Mammoth | 9.8 × 11.2 m | 5.8 m |
| Teratorn | 7.6 × 8.6 m | 5.8 m |
| Azhdarchid | 10.2 × 11.6 m | 7.8 m |

The prototypes measure the adult models over the grounded idle and walk clips, then verify a conservative body shape through the rotated opening and around a full turn in Godot. The check covers one adult and its passage. Slot spacing and movement around other occupants need a separate live check.

Both Roosts now have a raised perch beyond the rear edge of the ground court. An open 11.3° timber ramp connects the two levels while the original front gate remains the route in and out of the enclosure.

| Roost | Perch height | Clear deck | Ramp run × width | Peak triangles | Triangles across all stages |
| --- | ---: | ---: | ---: | ---: | ---: |
| Teratorn | 1.10 m | 6.0 × 5.8 m | 5.5 × 5.8 m | 1,264 | 3,496 |
| Azhdarchid | 1.50 m | 8.4 × 8.2 m | 7.5 × 7.8 m | 1,272 | 3,572 |

Each export contains four damage stages. Ground pens import five fence colliders. The Roosts import six fence segments around the gate and ramp openings, plus two support shapes for the ramp and deck. An isolated Godot 4.3 check of the rotated exports confirmed continuous support, room for a full adult turn on each deck, and clearance up and down both ramps. The revised reference renders include an adult Crag-Born at ground level and the corresponding adult mount on its perch.

The two GLBs passed the pipeline checker with `verify_settlement_triangles.py --building <export>`. In the scratch Godot project, `--headless --editor --path <fixture> --import` succeeded and `--headless --path <fixture> --fixed-fps 60 --script res://verify_raised_roosts.gd` reported `RAISED ROOST CLEARANCE PASSED` with no errors.

For the gameplay rollout, select the species before placement and show that footprint in the blueprint. Reserve the gate approach and the full rear ramp and deck footprint for each Roost. Use the named rest point and inner and outer gate markers for the ground route. Connect the Roost route to PerchRampFoot, PerchRampTop and PerchAdult for walking and perching and check takeoff clearance. Keep both approaches clear of props and remove the fence and perch collision on rubble. Preserve the existing pen and Roost type keys. Save the chosen species as an optional v5 building field and continue reading older pens without that field.

Check the Build button and B shortcut, preview and rotation, assignment and return through the gate, player and bonded riders leaving through the opening, damage and destruction, and warm and cold loads. Verify an adult of each species uses its home without contact at the gate, including the Triceratops horns, Mammoth tusks and the flyers' folded wings. Verify that both adult flyers return to their own perch and can turn, descend and leave from it in a live campaign.

## Verification for each batch

1. Stage exports and run `verify_settlement_triangles.py` with `--building`, `--prop` or `--pack`. Check all four states, the heaviest kit and stock combination, and separately placed props. Compare source file totals and bytes with the baseline.
2. Import into Godot 4.3 in scratch and run `verify_glb_assets`, `verify_o9_building_styles` and `verify_settlement_assets`. Add the relevant farm, weir, gate, arena, flight or festival verifier for the phase. Preserve axes, footprints, collision and navigation, original marker names, placement offsets, and warm and cold save behavior. [Verification runner and gate sets](../VERIFICATION.md)
3. In Forward+, exercise the affected flow from Build button and `B` hotkey through preview, rotate, place, construct and inspect. Verify the label reaches the relevant HUD panel and that loading an older save restores the same type and state. Record the command, flow and outcome beside matched captures for owner review.
4. Use the settlement scenario in `benchmark_campaign_frames.gd` and repeat a fixed crowded view with common props duplicated at plausible camp counts and with festival dressing active. Compare frame-time percentiles, visible and shadow primitives, draw calls, and available resource or video memory readings. Separately compare cold first placement and first view against repeated warm placement and view. Keep camera, resolution, seed and settings fixed across before and after runs. [Performance guide](../PERFORMANCE.md)
