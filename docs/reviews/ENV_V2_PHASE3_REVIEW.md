# Environment V2: Phase 3 review

**8 December 2026.** Phase 3 of the [environment overhaul](../design/ENVIRONMENT_ASSET_OVERHAUL.md) rebuilds the rocks, `moss_limestone`, the two Hollow Jaw crags and the crossing mat. It is ready for the owner's review.

- The 12 candidates are staged in the gitignored `tmp/env_v2_staging/` and are **not installed**.
- The six Phase 2 shrines and ritual sites the owner approved are now installed in `assets/models/environment/`.
- Nothing is committed.

**Owner decision, 8 December.** Phase 3 is approved. The 12 candidates are installed in `assets/models/environment/`, byte-identical to the files the gates tested, and reimported. This includes the dense-forest outcrop's larger block and the 6 × 3.2 m crossing mat. The outcrops keep their extra 5 triangles, since Class A still falls overall.

## What to review

There are two sheets. The shipped model is on the left, the candidate on the right, and a 1.8 m figure stands between them.

- `tmp/env_v2_review/phase3_rocks.png`: the eight rocks and `moss_limestone`.
- `tmp/env_v2_review/phase3_crags_mat.png`: the crown and shoulder crags and the crossing mat.

| Asset | The new model |
| --- | --- |
| `rock_badlands_broken_basalt` | A cluster of hexagonal basalt columns of different heights, with fallen drums at their feet. |
| `rock_canyon_layered_ochre` | Three wind-cut sandstone beds, each narrower than the one below and set further back, with a darker ochre middle bed and blocks broken from the edge. |
| `rock_forest_split_boulder` | One rounded erratic, frost-split into two halves that lean apart, with moss on their crowns, a wedge stone in the crack and two fallen chips. |
| `rock_highlands_flint_scree` | A walkable spill of flint nodules. Each is split open to show a broad black fracture face above its pale cortex, with sharp shards between. |
| `rock_outcrop_dense_forest` | Four bedrock beds tilted up out of the ground. Each dips back, with its broken edge facing out and moss on top. Two slabs have fallen from it. |
| `rock_outcrop_temperate_valley` | The same build in pale limestone, with moss on the fallen slabs. |
| `rock_shore_cobble_shelf` | A low silt shelf on the shore, with worn and wet cobbles bedded in it. It stays walkable. |
| `moss_limestone` | A weathered limestone boulder: three chalky clints split by grikes, moss across their tops and slate bands at the base. |
| `rock_peaks_frost_chert` | The approved Phase 0 pilot, refitted to the shipped size. See "A Phase 0 correction". |
| `hollow_jaw_crag_crown` | The crag behind and above the cave mouth. One massive sandstone body is banded with ochre, rust and grey strata, and a tower, a buttress and a riven spire rise from it. Bleached caps sit on top, with blocks fallen at its foot. |
| `hollow_jaw_crag_shoulder` | The crags flanking the mouth: one tall banded buttress with a slab split away and leaning against its side. |
| `world_crossing_shingle_mat` | A 6 × 3.2 m tile of river shingle. See "The crossing mat". |

**The crags.** Each crag body is one prism of beds that share an outline, so its walls run continuous and the strata read as colour, not as stacked plates. The region palettes recolour the crags by material name in the forest, ridge and peaks caves. The candidates keep all six names, so every surface takes the local stone.

## The crossing mat

The owner asked for a mat that can be laid repeatedly to make paths, including paths through shallow walkable water.

- **Size.** The mat is a 6 × 3.2 m tile. Its sand bed sits from 0.06 m above to 0.2 m below its origin, with sloped skirts, so it reads on dry ground and on a riverbed under shallow water.
- **Seamless ends.** The bed's edges and swells repeat whole waves along its length, so both ends have the same cross-section and no stone crosses them. Tiles join end to end, or turned through 180°, without a seam.
- **Stones.** Four flat stepping slabs run down the middle. Twelve cobbles and 44 flat pebbles are set into the bed around them.
- **Palette.** The mat keeps the `chalk stone`, `slate` and `warm stone` materials and colours that `FordShingle` samples, so the fords look the same.

Today the game loads this file only for its palette. Laying it along roads and fords is code work for a later job, and the mat is ready for it.

## Numbers

| Asset | Class | Triangles, old → new | Draw surfaces | KB, old → new |
| --- | --- | --- | --- | --- |
| Basalt | A rock | 390 → 260 | 2 → 2 | 36 → 21 |
| Ochre ledges | A rock | 246 → 180 | 3 → 3 | 15 → 16 |
| Split boulder | B | 500 → 205 | 3 → 3 | 52 → 18 |
| Flint scree | A rock | 320 → 250 | 3 → 3 | 31 → 21 |
| Dense forest outcrop | A rock | 220 → 225 | 3 → 3 | 27 → 21 |
| Temperate outcrop | A rock | 220 → 225 | 3 → 3 | 27 → 21 |
| Cobble shelf | B | 998 → 485 | 4 → 4 | 101 → 40 |
| `moss_limestone` | B | 420 → 330 | 3 → 3 | 30 → 27 |
| Frost chert (refit) | A rock | 290 → 290 | 3 → 3 | 24 → 24 |
| Crag crown | C | 616 → 593 | 60 → 6 | 78 → 48 |
| Crag shoulder | C | 336 → 283 | 33 → 6 | 43 → 26 |
| Crossing mat | C | 2,100 → 1,082 | 4 → 4 | 213 → 85 |
| **Total** | | | | **677 → 368 (−309)** |

All 12 pass `check_env_budget.py --strict`: each is within its class budget, carries vertex AO, has no textures, and keeps its old surface count and material names. Each crag drew 33 to 60 surfaces, one per piece. Each now draws 6, one per material.

**Performance.** Across the rocks, instances × triangles falls from about 5.24 million to 4.10 million (−21.7%), using the placement counts from the 30 November dressing audit:

| Asset | Placements | Instances × triangles, old → new |
| --- | ---: | --- |
| Basalt | 4,356 | 1,698,840 → 1,132,560 |
| Ochre ledges | 2,002 | 492,492 → 360,360 |
| Split boulder | 147 | 73,500 → 30,135 |
| Flint scree | 2,449 | 783,680 → 612,250 |
| Dense forest outcrop | 1,573 | 346,060 → 353,925 |
| Temperate outcrop | 1,519 | 334,180 → 341,775 |
| Cobble shelf | 412 | 411,176 → 199,820 |
| `moss_limestone` | 326 | 136,920 → 107,580 |
| Frost chert | 3,329 | 965,410 → 965,410 |

The two outcrops each gained 5 triangles (+15,460 instance-triangles together). Class A as a whole still falls by about 854,000, so the plan's rule holds class-wide. If the rule should hold for every asset, I can take 5 triangles off each outcrop.

**Travel benchmark.** `benchmark_campaign_frames --scenario=travel` ran in real time in the same worktree, once with the installed models and once with the candidates:

| Measure (median) | Before | After |
| --- | ---: | ---: |
| Viewport GPU | 21.83 ms | 21.70 ms |
| Wall frame | 30.79 ms | 31.36 ms |
| Visible primitives | 224,261 | 220,252 |
| Shadow primitives | 100,688 | 93,429 |
| Visible draw calls | 114 | 114 |

GPU time is within the plan's 0.5 ms guard and slightly faster. The wall-frame median moved by 0.6 ms. That is CPU and frame-pacing noise, not rendering: the GPU, primitive and draw-call numbers all fell or held, and the p95 to max wall times are the same.

## Contracts and fit

The probe `tmp/claude_env_v2_p3_probe.gd` first recorded the installed models in a throwaway worktree, after clearing their import caches. It then ran again with the candidates and passed all 81 checks:

- **Solid blocks.** Each blocking rock keeps the box `RegionalDressing` fits below knee height, within 3 cm, read through the game's own `_mesh_parts` and `_solid_profile`. Each also keeps its base and footprint radius. The scree and the cobble shelf stay walkable.
- **The STONE node.** `moss_limestone` is also the gatherable STONE resource node. Its block matches the `SolidProps.NODE_BODIES["STONE"]` body exactly: 1.18 × 0.86 m, 1.58 m tall, offset (−0.09, 0.02).
- **The crags.** Built through `WorldSites.build_cave_landmark`, the crown and both shoulders keep their footprints, heights and collider boxes, within 1 cm at the Hollow Jaw and in the forest cave. Every surface takes the forest palette.
- **The crossing mat.** The palette `FordShingle` reads is unchanged. The tile is 6.00 m long and centred, both ends share one cross-section, and nothing but the sand bed reaches the last 3 cm of either end.

Gate results in the same worktree:

| Gate | Result | Time |
| --- | --- | ---: |
| Phase 3 probe | Passed, 81 checks | 16 s |
| `verify_solid_props` | Passed, 51 checks | 176 s |
| `verify_glb_assets` | Passed, 673 checks | 12 s |
| `verify_cave_threshold` | Passed, 194 checks | 152 s |
| `verify_world_systems` | Passed, 277 checks | 158 s |
| `verify_o10_crossings` | Passed, 50 checks | 260 s |

The only `ERROR` lines are the usual exit-time leak report. The world-systems run logs the same 85 leak warnings as earlier baselines.

## Findings

- **Five of these rocks also skin the cave mouths and the site blockouts.** `WorldSites._regional_skin` replaces the stone prisms at each site with the region's rock:
  - home: the temperate outcrop
  - forest: the split boulder
  - shore, ridge and marsh: `moss_limestone`
  - badlands: basalt
  - canyon: the ochre ledges
  - peaks: chert

  At a cave mouth, the convex hull of that skin becomes the camera occluder of the shoulders and lintel. The plan did not list this contract.

  My first ochre filled more of its box near the top than the shipped one, and it failed `verify_cave_threshold`. The canyon caves need at least 40 of 96 sight lines to land on the dark opening; the "real uphill" site dropped from 40 to 34. I rebuilt the ochre so each bed steps back like the shipped ledges. Its hull now follows the shipped one, and the gate passes:

  | Cave | Sight lines on the void, shipped | Candidate |
  | --- | ---: | ---: |
  | Hollow Jaw | 43 | 44 |
  | Real flat | 41 | 43 |
  | Real uphill | 40 | 43 |
  | Real downhill | 43 | 47 |
  | Real cross-slope | 42 | 44 |
  | Hollow Bark Cave | 43 | 43 |
  | Stonehand Cave | 37 | 47 |
  | High Throat Bone Cave | 39 | 39 |

  Phases 4 and 5 should treat this hull as a contract for any model in `REGIONAL_SKIN`. That includes the oak, alder, canopy giant and windbent pine, which skin the wooden blockouts.
- **The shipped dense-forest outcrop blocked less than it showed.** Its mesh node is rotated. `RegionalDressing._mesh_parts` takes each part's bounds as the transformed mesh AABB, which inflates under rotation. As a result, the game's bounds for that rock started 0.63 m below its real base, and its knee-band block covered about 62% of the visible rock instead of the 85% every other boulder gets. The Chieftain could walk about 0.4 m into it. The candidate has no rotation, so its block covers 85% of the visible rock like the rest: half-size 1.54 × 1.52 m against 1.12 × 1.23 m before. This is a small gameplay change, and `verify_solid_props` passes with it. The same inflation would hit any future model with rotated nodes. Fitting the bounds from vertices would remove it, but that is code work outside this phase.
- **Stale import caches mislead probes.** The first probe recorded the shipped outcrops from a copied cache. Each record and gate run here deleted the `.godot/imported` entries for the swapped files and reimported first.

## A Phase 0 correction

The Phase 0 review said the frost chert "isn't a solid block". That was wrong: `RegionalDressing.SOLID_BLOCKS` has listed it since c126110 (7 December). The installed Phase 0 pilot measures a block of half-size 1.03 × 0.66 m, 1.31 m tall. The chert shipped before the pilot measured 0.95 × 0.57 m, 1.13 m tall, so the pilot blocks about a quarter more ground than the shipped rock did.

The Phase 3 candidate is the same approved pilot, refitted below knee height to the pre-pilot block. Its look, its 290 triangles and its materials are unchanged. The probe checks it against the pre-pilot profile.

## Tooling added in this phase

- In `generate_environment_v2.py`:
  - `fit_solid`: fits a model's knee band to a shipped solid profile, and its height to the shipped base and top.
  - `fit_box`: fits a model to shipped bounds.
  - `scatter`: spaced random placement.
  - `crag_column`: a banded crag body whose beds share one outline.
  - The bed and the stones of the crossing mat are baked separately and then joined, so a bed vertex under a pebble doesn't bake black.
- Two scratch measurement scripts (not in the repo): `rock_metrics.py` prints the solid profile in Blender, and `hull_profile.py` prints the normalised convex-hull cross-sections.

## Decisions for the owner

1. Approve the Phase 3 look, or name changes.
2. Approve the larger dense-forest outcrop block: 85% of the visible rock, as every other boulder gets.
3. Approve the crossing mat as a 6 × 3.2 m repeatable tile. Laying it along roads and fords would be a later code job.
4. Whether to take 5 triangles off each outcrop so no single asset rises.

Still open from earlier phases: whether to measure the instances × triangles guard cumulatively, deleting `landmark_hollow_bark_cave.glb`, and a Dawnroot trunk collider.

Once approved, the 12 assets go into `assets/` with `--install`, and Phase 4 starts.
