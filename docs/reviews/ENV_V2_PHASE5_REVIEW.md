# Environment V2: Phase 5 review

**8 December 2026.** Phase 5 of the [environment overhaul](../design/ENVIRONMENT_ASSET_OVERHAUL.md) rebuilds the 12 ground-cover assets: the grass, flower, fern, reed and sedge clumps, the turf and cushion mats, the marsh hummocks and root knees, and the lava and sandstone scatters.

- Phases 0 to 4 are installed and committed (`5a59cfe`).
- Nothing from this phase is committed.

**Owner decision, 8 December.** The owner asked for the meadow tuft's base to be less lumpy and to sit lower off the ground, and approved everything else. That includes the stronger wind lean and the budget tool's class fix. The reworked tuft is below.

All 12 files are now installed in `assets/models/environment/`, byte-identical to the files the probe and gates tested. The main checkout is reimported. `check_env_budget.py` now files root knees and willow sedge under Class B, and a strict run over the 12 passes.

## The meadow tuft, reworked

The first candidate stood its blades on a faceted mound 17 cm proud of the ground, with a steep side wall. The rework lays them on a thin eight-sided turf pad about 4 cm above the ground. The pad's skirt runs down to the shipped model's base, so the game's sink and placement stay as they were. The blades, flowers and the 17.2° node turn are unchanged, and the tuft is 105 triangles, 3 more than before (one more side on the pad).

- Sheet: `tmp/env_v2_review/phase5_tuft_rework.png`, shipped on the left and the rework on the right.
- With the rework in the worktree, the Phase 5 probe (257 checks), `verify_glb_assets` (673), `verify_solid_props` (51) and `verify_world_systems` (277) pass again, each exiting 0 with no `FAIL ` line.
- The benchmarks below ran with the first tuft. The rework adds 67,524 instances × triangles (22,508 × 3), under 1% of the phase's total, so they were not rerun.

## What to review

There are two sheets. The shipped model is on the left, the candidate on the right, and a 1.8 m figure stands between them.

- `tmp/env_v2_review/phase5_cover_a.png`: tussock, meadow tuft, fern, reed fans, wind turf and alpine cushion.
- `tmp/env_v2_review/phase5_cover_b.png`: hummocks, root knees, riverbank reeds, willow sedge, cooled lava and sandstone chips.

| Asset | The new model |
| --- | --- |
| `flora_valley_flowering_tussock` | One loose tussock of bent blades, with cup-shaped pale flowers on short stalks and a small offshoot clump beside it. |
| `flora_valley_meadow_tuft` | A tuft of blades rising out of a thin turf pad, with three pale cup flowers (reworked, see above). |
| `flora_forest_fern_cluster` | A crown of arching, drooping fronds around a dark root boss. |
| `flora_shore_reed_fans` | Three reed clumps combed by the shore wind, most blades bent downwind, with pale seed plumes on thin stalks. |
| `flora_highlands_wind_turf` | Two wind-shorn turf pads, with grass combed flat downwind and a stone breaking through. |
| `flora_peaks_alpine_cushion` | Three domed cushions in two greens, studded with pale flowers. |
| `flora_marsh_grass_hummocks` | Three peat-sided tussock mounds on a shared peat apron, each crowned with a grass tuft. |
| `flora_marsh_root_knees` | Cypress knees: blunt, pale-capped root spires standing out of a dark root mat, with arched roots between them. |
| `riverbank_reeds` | A bed of reed blades with slim cattails on tall stalks. |
| `flora_valley_willow_sedge` | Clumps of sedge with drooping blades and ochre seed heads, with two flat stones. |
| `rock_badlands_cooled_lava` | A low pahoehoe sheet: dark, folded lava with rust crests along the folds. |
| `rock_canyon_sandstone_chips` | A scatter of tilted sandstone slabs and chips, trailing away from a larger block. |

## Numbers

| Asset | Class | Triangles, old → new | Draw surfaces | KB, old → new |
| --- | --- | --- | --- | --- |
| Flowering tussock | A cover | 512 → 150 | 4 → 4 | 48 → 17 |
| Meadow tuft (reworked) | A cover | 164 → 105 | 2 → 2 | 14 → 11 |
| Fern cluster | A cover | 116 → 98 | 3 → 3 | 12 → 11 |
| Reed fans | A cover | 720 → 181 | 3 → 3 | 58 → 19 |
| Wind turf | A cover | 860 → 157 | 3 → 3 | 72 → 16 |
| Alpine cushion | A cover | 880 → 168 | 3 → 3 | 91 → 19 |
| Grass hummocks | A cover | 948 → 192 | 4 → 4 | 54 → 19 |
| Root knees | B | 456 → 237 | 3 → 3 | 35 → 20 |
| Riverbank reeds | A cover | 384 → 141 | 4 → 4 | 32 → 17 |
| Willow sedge | B | 680 → 234 | 4 → 4 | 64 → 24 |
| Cooled lava | A cover | 820 → 144 | 2 → 2 | 43 → 17 |
| Sandstone chips | A cover | 672 → 185 | 3 → 3 | 40 → 17 |
| **Total** | | **7,212 → 1,992** | | **563 → 207 (−356)** |

Installing the 12 shrank `assets/models/environment/` by 364,284 bytes (about 356 KB), from 6,362,971 to 5,998,687 bytes.

Each candidate carries vertex AO, has no textures, and keeps its old surface count and material names. The ten Class A assets are within the 200-triangle ground-cover budget. Root knees and willow sedge are sparse dressing (538 and 590 placements), Class B in the plan, and are within its 1,300.

`check_env_budget.py --strict` reports those two as failing, because it files every `flora_` and cover asset under "A-cover" by name. The plan, and the Phase 5 probe, hold them to Class B. The tool's class table should learn them before a strict run gates an install; see Decisions.

**Performance.** This phase carries most of the dressing's instances. Using the placement counts from the 30 November dressing audit, instances × triangles across the 12 falls from about 22.16 million to 7.77 million (−65.0%):

| Asset | Placements | Instances × triangles, old → new |
| --- | ---: | --- |
| Meadow tuft | 22,508 | 3,691,312 → 2,363,340 |
| Fern cluster | 16,145 | 1,872,820 → 1,582,210 |
| Grass hummocks | 4,167 | 3,950,316 → 800,064 |
| Wind turf | 4,076 | 3,505,360 → 639,932 |
| Reed fans | 4,037 | 2,906,640 → 730,697 |
| Sandstone chips | 2,628 | 1,766,016 → 486,180 |
| Flowering tussock | 1,969 | 1,008,128 → 295,350 |
| Alpine cushion | 1,664 | 1,464,320 → 279,552 |
| Riverbank reeds | 1,182 | 453,888 → 166,662 |
| Cooled lava | 1,097 | 899,540 → 157,968 |
| Willow sedge | 590 | 401,200 → 138,060 |
| Root knees | 538 | 245,328 → 127,506 |

Across Phases 3 to 5 (rocks, trees and cover), the dressing's instances × triangles falls from about 38.3 million to 20.4 million (−47%). That is about 18 million triangles fewer per full placement, against the 0.7 million the Phase 0 oak added. Measured cumulatively, as Phase 0 recommended, the guard holds with a wide margin.

**Benchmarks.** `benchmark_campaign_frames` ran in real time in the same worktree, three runs of each scenario with the installed models and three with the candidates, after clearing the import caches each time.

Travel:

| Run | GPU before | GPU after | Visible primitives, before / after |
| --- | ---: | ---: | --- |
| 1 | 20.86 ms | 19.11 ms | 220,937 / 187,683 |
| 2 | 20.39 ms | 20.21 ms | 220,937 / 187,641 |
| 3 | 20.51 ms | 20.45 ms | 220,937 / 187,641 |
| **Median of runs** | **20.51 ms** | **20.21 ms** | |

Settlement:

| Run | GPU before | GPU after | Visible draw calls, before / after | Visible primitives, before / after |
| --- | ---: | ---: | --- | --- |
| 1 | 42.21 ms | 38.48 ms | 985 / 976 | 715,210 / 638,108 |
| 2 | 41.62 ms | 42.99 ms | 980 / 977 | 702,201 / 640,353 |
| 3 | 42.46 ms | 41.19 ms | 971 / 970 | 708,278 / 639,367 |
| **Median of runs** | **42.21 ms** | **41.19 ms** | | |

Both scenarios pass the plan's 0.5 ms GPU guard, and both get faster: travel by 0.30 ms and settlement by 1.02 ms. Visible primitives fall by 15% in travel (220,937 → 187,641) and by about 10% at the settlement. Draw calls do not change, because no asset gained or lost a surface. Shadow primitives hold, since cover casts no shadow.

The settlement runs spread by up to 4.5 ms within one side, as in Phase 4, because the camp is simulated and the scene changes from run to run. The 1 ms gain is inside that noise, so read it as "no worse", not as a measured speed-up. The travel gain sits on a steady 15% drop in visible primitives. In both scenarios the median wall frame is the same with either set of models (travel 25.3 ms before and 25.5 ms after, settlement 140 ms before and 139 ms after).

## Contracts and fit

The probe `tmp/claude_env_v2_p5_probe.gd` first recorded the installed models in the worktree, after clearing their import caches. It then ran again with the candidates and passed all 257 checks. Every measurement is read through the game's own loaders: `MeshBuilder.build_environment_mesh`, `RegionalDressing._mesh_parts` and `WorldSites.build_cave_landmark`.

- **Walkable low cover.** All 12 stay in `RegionalDressing.LOW_COVER`, load with no collision, and get an empty solid profile, so nothing new blocks the Chieftain or a walker. `verify_solid_props` checks the six of them it lists as walkable.
- **Placement bounds.** `RegionalDressing` spaces, sinks, stacks and clears roads by each model's game radius, height and base. Every candidate is fitted to the shipped model's bounds, so all three match within 1 mm, and the world places the same instances in the same spots. The visible sizes match within 12% (the meadow tuft is 10% narrower in z and 2% wider in x; the rest match exactly).
- **The meadow tuft's rotated node.** The shipped tuft's mesh sits in a node turned 17.2° about up, which inflates its game radius to 0.623 m against 0.49 m of visible tuft. The candidate keeps that node turn, so its radius, and with it the spacing of 22,508 tufts, is unchanged.
- **Wind yaw.** Reed fans in shore fields and wind turf are turned to the regional wind. Both keep their lean on the same side in model space, so they still bend downwind:

  | Asset | Lean (x, z), shipped | Lean (x, z), candidate |
  | --- | --- | --- |
  | Reed fans | (0.077, 0.064) | (0.137, 0.131), 4° apart |
  | Wind turf | (−0.036, 0.013) | (−0.287, 0.032), 13° apart |

  The candidates lean more than the shipped models, which barely leaned at all. That is the look the wind yaw was written for.
- **Long axis.** Sandstone chips (slope-turned), cooled lava and reed fans keep their long axis on x, at the same x/z ratio.
- **View ranges and shadows.** Neither changes: the range comes from each region's profile, and cover draws no shadow. The candidates add no material, so tint and frost reach them as before.
- **The cave mouths.** The scree and turf pieces `WorldSites` places at cave landmarks are fitted by the model's widest footprint. In all nine cave regions every piece built from the candidates keeps its footprint and height within 1 mm.
- **Riverbank reeds** still line the fords through `WorldGenerator._add_riverbank_reeds`, and `verify_valley_assets` still finds them.

Gate results in the worktree `%TEMP%\cf-envv2-p0`, with the candidates in on fresh imports:

| Gate | Result | Time |
| --- | --- | ---: |
| Phase 5 probe | Passed, 257 checks | — |
| `verify_glb_assets` | Passed, 673 checks | 13 s |
| `verify_valley_assets` | Passed, 139 checks | 48 s |
| `verify_solid_props` | Passed, 51 checks (low cover stays walkable) | 151 s |
| `verify_player_gathering` | Passed, 88 checks | 221 s |
| `verify_cave_threshold` | Passed, 194 checks | 147 s |
| `verify_world_systems` | Passed, 277 checks | 136 s |
| `verify_o10_crossings` | Passed, 50 checks | 239 s |

Every run exited 0 with no `FAIL `, `SCRIPT ERROR` or `Parse Error` line in `console.log` or `stderr.log`.

## Findings

- **Soft vertex AO for cover.** The shared AO bake darkens a model's base to 0.58 of full brightness so rocks sit in the ground. On grass and reeds that left a dark stain at every clump's foot, repeated tens of thousands of times. Cover is now baked with a short ray reach and its AO pulled halfway back to white (`cover_object` in the generator). Stone cover (lava and chips) keeps a firmer bake.
- **Fitting to the shipped bounds.** Every builder ends with `fit_box`, which scales the model into the shipped glTF bounds. This is what keeps placement unchanged without touching `RegionalDressing`.
- **Budget tool class table.** As noted above, `check_env_budget.py` misfiles the two Class B cover assets.
- **Stale import caches.** As in earlier phases, every swap deleted the `.godot/imported` entries for the 12 files and reimported before a probe or gate ran.

## Tooling added in this phase

In `generate_environment_v2.py`:
- `cover_object`: builds a cover model with the soft AO described above.
- `blade` and `tuft`: grass blades of 3 triangles each, curled at the tip, gathered into clumps that can lean toward the wind.
- `mound` and `on_mound`: low faceted mounds for turf, cushions and hummocks, and points on their surface to root blades in.
- `stalk`, `bipyramid` and `capsule`: stems, buds and cup flowers, and cattail heads.
- `frond`: an arching, drooping fern frond of 8 triangles.
- The 12 builders, registered under `# Phase 5`, with `PHASE5` listing them.

## Decisions for the owner

All settled on 8 December: the look (with the reworked tuft), the stronger wind lean on the reed fans and wind turf, and filing root knees and willow sedge under Class B in `check_env_budget.py`.

## Open items carried forward

- Whether the plan's instances × triangles guard is measured per phase or cumulatively (unanswered since Phase 0).
- Deleting `landmark_hollow_bark_cave.glb`, `world_crossing_stone_causeway.glb` and `world_crossing_timber_deck.glb` during reclamation (the last two approved in Phase 2).
- A trunk collider for the Dawnroot.
- The optional 5-triangle trim on the dense-forest outcrop.
