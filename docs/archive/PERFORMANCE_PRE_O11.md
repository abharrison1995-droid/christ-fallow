# Campaign performance review
Historical snapshot from `659a9a5`. [Active document](../PERFORMANCE.md)


## Reproduce the measurements

Use the PowerShell benchmark launcher from the project root. It runs Godot 4.3 with separate temporary campaign data per launch and preserves logs. The measured Phase 10B control below can be reproduced from the checked-in source. [Benchmark launcher](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands)

```powershell
Invoke-FallowBenchmark -Source $project -Name 'all-rendered' -ScenarioArgs @('--scenario=all')
Invoke-FallowBenchmark -Source $project -Name 'all-fixed' -ScenarioArgs @('--scenario=all') -Fixed
Invoke-FallowBenchmark -Source $project -Name 'battle-frames' -ScenarioArgs @('--scenario=battle', '--samples=100')
```

The frame benchmark defaults to 45 warm-up frames or ticks and 180 samples per scenario. Select one scenario with `--scenario=opening`, `settlement`, `battle-on`, or `battle-off`. The `battle` scenario measures both battle cameras in fresh campaigns within one launch. The launcher pairs `--fixed-fps 60` with `--fixed-step`. For the legacy route benchmark use the roadmap commands. [Frame benchmark](../../scripts/tools/benchmark_campaign_frames.gd) · [Legacy benchmark commands](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

## O0 legacy baseline

**Status: recorded on 24 November 2026 for [overhaul O0 step 2](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes).** This is the comparison point for after O3 removes the old layouts. The game code at `b8e2497` matches `overhaul` at `f7a1319`, whose merge changed only `tools/`.

| Condition | Value |
| --- | --- |
| Host | Windows 11, AMD Ryzen 7 5700U with AMD Radeon Graphics |
| Engine | Godot 4.3 stable `77dcf97d8`, Forward+ Vulkan 1.2.188 |
| Project | Freshly imported worktree |
| Isolation | One launch at a time, each with a fresh temporary `APPDATA` |

### Frame benchmark

These runs used the [benchmark launcher](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands) with the conditions below:

- seed `17394` on `valley_expanded_760`
- 1280×720, 3D scale 1.0 and 2× MSAA
- stock shadows and PSX settings
- 45 warm-up frames or ticks

Rendered runs had VSync off. Fixed-step runs used `--fixed-fps 60 --fixed-step`.

Every launch exited 0 with `CAMPAIGN FRAME BENCHMARK COMPLETE` and no engine diagnostics. A guard checked for Blender, Python, and Godot processes outside the launch before and during each run. The first opening and settlement runs overlapped asset-pipeline work, so the guard discarded them and the clean repeats below replace them.

| Case | Samples | Median / p95 / p99 ms | Notes |
| --- | ---: | --- | --- |
| Off-camera battle, fixed-step scene tick | 600 | 25.864 / 36.884 / 44.981 | Repeat run: 25.447 / 34.201 / 40.480. The Phase 10B control at `b31218a` was 28.449 / 39.645 / 49.160. Node counts went from `[171, 37, 26, 145]` to `[156, 45, 26, 145]`. |
| Battle wall frame, on camera | 100 | 246.196 / 316.719 / 339.781 | Render CPU 9.373, viewport GPU 9.431, scene tick 19.823 median. 2,262 visible and 4,535.5 shadow draws. |
| Battle wall frame, off camera | 100 | 257.885 / 311.474 / 334.957 | Render CPU 6.944, viewport GPU 7.667, scene tick 20.239 median. 42 visible and 2,623.5 shadow draws. |
| Opening wall frame | 180 | 19.422 / 54.230 / 81.872 | Viewport GPU 7.161, render CPU 2.250, scene tick 9.587 median. 156 of 180 frames exceeded 16.7 ms. |
| Settlement wall frame | 180 | 299.618 / 312.008 / 322.462 | Scene tick 27.015 median. 29 haulers, at most 8 workers on one target. All frames exceeded 16.7 ms. |

The table uses the column order unit, building, wildlife, and resource node counts. Wildlife now starts at 26, compared with 25 in the Phase 10B runs, after the dinosaur rollout.

Each battle and settlement frame ran eight physics ticks. The rendered battle cases are limited by the simulation, and every sampled frame missed 16.7 ms, as in the earlier matched runs. This is the gap that the overhaul's 30-versus-30 gate at 60 fps has to close.

[`benchmark_simulation.gd`](../../scripts/tools/benchmark_simulation.gd) at 1280×720 completed in both layouts. All 40 ford routes passed in each.

| Layout | Opening / Developed / Raid physics median ms | Median ford route |
| --- | --- | ---: |
| Classic | 26.232 / 23.762 / 32.148 | 0.074 ms |
| `--expanded-valley` | 19.251 / 21.717 / 28.908 | 0.055 ms |

### Verifier suite

The runs used the [verification launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell) arguments, one isolated launch each. Gameplay suites ran at 1280×720 with `--fixed-fps 60`. Asset and rig suites ran at their documented resolutions with `--fixed-fps 0`. Captures stayed in scratch.

**Passed with zero engine diagnostics.** Counts in brackets are the suites' own check totals.

- **Combat and equipment:** Arena Trials (136), Equipment (144), Audio (93), Combat Cues (25), First-Person POV, with the default leader and `--skinned-tribesman-trial`.
- **Progression and campaign:** Perks and Leveling, Opening Tutorial, Campaign Save at the default resolution on Vulkan (210), Campaign UI at 1280×720 with both default and `--large-ui`.
- **World and navigation:** Phase 1 Navigation, Warband Rally, Expanded Valley, Diplomacy Leaders, Map Fog with both default and `--large-ui` (66 each), Wildcard Promotions (29), River Fish Weir (35).
- **Farming:** Farming and Taming with the default, `--skinned-tribesman-trial`, and `--procedural-roster` leaders, plus Crop Jobs with both default and `--large-ui`.
- **Assets and rigs:**
  - strict GLB rig contract (`--require-gameplay-rig`)
  - Crag-Born `--check-default-roster --procedural-roster`
  - Skinned Lineages, default and `--procedural-roster`
  - Valley Assets, Role Kits, and the Settlement, Warband, and Farm building batches
  - Standing-Stone Gate, Flintmask Scout, and Woodland and Megafauna wildlife
- **Showcase:** the asset showcase saved all seven captures.

**Passed with renderer diagnostics.** These match the native diagnostics already recorded for this host, and every assertion passed.

| Case | Result |
| --- | --- |
| Arena Trials at 1600×900, default settings | 136 checks passed. Vulkan reported `Can't create buffer of size: 740, error -10`, followed by about 310,000 `Buffer argument is not a valid buffer` lines. The run took about 14 minutes, so the other gameplay cases moved to 1280×720. The 1600×900 default-settings cases stay open from [RC2](pre-v1/ROADMAP.md#10c-4-rc2-template-and-renderer-qualification). |
| Campaign UI at 1920×810 with `--large-ui` | Passed, with 37,856 renderer diagnostic lines. |
| Campaign Save at 1280×720 on Direct3D 12 | 210 checks passed, with one diagnostic. The driver's pipeline-cache warning is already known. |

**Failed, then resolved.** One check failed in a verifier that was out of date. The game was not at fault.

- `verify_crag_born.gd` failed one check in two modes: the 1600×900 capture run and `--check-default-roster`. The check was "Colony roster returns to Forager and clears the old offhand".
- In the test, a Forager becomes a Spearman in the inspector, which equips a Stone Spear from the stockpile. The Colony drawer then returns the unit to Forager. The rebuilt rig had the Forager basket, but it kept the spear and its hide buckler.
- This is correct. The buckler belongs to the `STONE_SPEAR` weapon definition (`offhand_glb`), and since `2a24e60` (22 November) assigned gear follows a unit through role changes. [Equipment verifier](../../scripts/tools/verify_equipment_system.gd) checks the same rule with "Forager preserves its bow and pelt visually". The Crag-Born verifier was last changed on 21 November.
- On 24 November 2026 the check was updated to expect the basket, the assigned weapon, and that weapon's own offhand. The 1600×900 capture run, `--check-default-roster`, and `--check-default-roster --procedural-roster` each exited `0` with their pass markers and no engine errors. [Crag-Born verifier](../../scripts/tools/verify_crag_born.gd)

**Not run.** `verify_dinosaur_lineup.gd` and `verify_wildcard_models.gd` check generator output in a staged copy. That output, `assets/models/dinosaurs/` and `assets/models/wildcard/`, is not checked in.

## O0 Spike S1 — terrain

**Status: measured on 24 November 2026 for [overhaul O0 step 7](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes). Decision: build the custom chunked terrain in O2.** The spike code is on the local branch `spike/s1-terrain` at `d2eafe6` and is never merged. Its README has the reproduction steps.

### What was compared

Both candidates rendered the same generated 6 × 6 km heightmap. It has 3,073² samples at 2 m spacing, with heights from 0 to 488 m. The map has seven regions: a central mountain mass with two passes, northern highlands, a volcano with a crater, a lake below the 30 m water line, a canyon plateau with near-vertical terraces, western forest hills, and a southern river valley. These are placeholder shapes, not the O1 layout.

- **Custom.** A quadtree of 32 × 32-quad chunks: 64 m chunks at 2 m spacing up to 1,024 m roots at 32 m spacing. A chunk splits when the camera is closer than 2 × its size. That gives 2 m detail to about 128 m and 32 m spacing beyond 2 km.
  - GDScript builds the vertex arrays on `WorkerThreadPool`. The main thread commits them to the `RenderingServer` under a 2 ms per-frame budget. Edge skirts hide the seams between LOD levels.
  - Physics uses 64 m `HeightMapShape3D` chunks within 128 m of the focus, at most two new chunks per frame.
  - The material has PSX screen-space vertex snapping like [the unit shader](../../scripts/shaders/psx_unit_skinned.gdshader), nearest-filtered grit, and height and slope colouring.
- **Terrain3D v1.0.0** for Godot 4.3 (MIT). This is the current release built for 4.3. It uses a GPU geometry clipmap with seven LODs and 48-vertex rings, 512-pixel regions at 2 m spacing (36 regions), and dynamic game collision within 128 m. The material is its auto-shader with one nearest-filtered texture.
- **Shared scene.** Sun with shadows to 150 m, the [PSX post-process](../../scripts/shaders/psx_diablo_post.gdshader) at brightness 1.0, a water plane, and Environment depth fog. The fog lerps to the haze colour, start and end of the region under the camera.
- **Flight.** A 7,025 m route from the river valley through a mountain pass, past the volcano, to the lakeshore. The camera flew 20 m above the ground at 60 m/s, about six times a deer mount, for 117 s with VSync off.
- **Vantages.** Five points 1.3–1.7 km from mountains, the volcano, canyon walls and the lakeshore, viewed 12 m above the ground. Each was captured once streaming had settled.
- **Collision.** At the start and at each vantage, 64 downward rays within 100 m were compared with the heightmap.

Host and engine as in the [O0 legacy baseline](#o0-legacy-baseline). Each case was a separate launch with a fresh `APPDATA`. All eight launches exited 0 with the result line.

- **Shader cache.** Every launch logged 43 shader-cache initialization errors (`shader_rd.cpp`, `_initialize_cache`). This is the same renderer diagnostic as the Expanded Valley run in step 3. Rendering was unaffected, but shaders compiled without a cache, so both load times include shader compilation.
- **Exit.** Terrain3D runs reported renderer RIDs leaked at exit, because the bench quits without freeing its scene.
- **Vulkan.** No other engine errors were logged. The 1600×900 runs did not show the host's known Vulkan buffer diagnostics.

### Results

| Case | Frame median / p95 / p99 / max ms | Frames over 16.7 ms | Hitches over 50 ms | Draw calls avg | Triangles avg |
| --- | --- | ---: | ---: | ---: | ---: |
| Custom, 1600×900 | 9.40 / 12.04 / 13.10 / 38.17 | 6 of 12,214 | 0 | 157 | 350k |
| Terrain3D, 1600×900 | 13.04 / 16.14 / 17.25 / 21.40 | 228 of 9,078 | 0 | 84 | 461k |
| Custom, 1280×720 | 6.98 / 9.26 / 10.01 / 14.96 | 0 of 16,344 | 0 | 157 | 349k |
| Terrain3D, 1280×720 | 9.35 / 12.31 / 13.20 / 17.53 | 3 of 12,504 | 0 | 83 | 461k |
| Custom, 1600×900, no shadows | 7.90 / 10.32 / 10.99 / 15.75 | 0 | 0 | 101 | 230k |
| Terrain3D, 1600×900, terrain casts no shadow | 11.71 / 14.78 / 15.66 / 25.48 | 14 | 0 | 36 | 186k |
| Terrain3D, 1600×900, no shadows | 11.03 / 14.07 / 14.93 / 18.88 | 12 | 0 | 32 | 185k |
| Custom, 1600×900, split at 3 × size | 9.74 / 12.13 / 12.91 / 17.31 | 3 | 0 | 222 | 498k |

| Measure at 1600×900 | Custom | Terrain3D |
| --- | --- | --- |
| Load to first settled frame | 0.81–0.86 s, with 21–23 ms to read the 37.8 MB float heights | 1.56–2.90 s, with 0.73–0.75 s to load 31.2 MB of saved regions. The 2.90 s was the first Terrain3D launch of the matrix |
| One-off import | None. Heights are read raw | 0.59 s with `import_images`, then save the regions |
| Peak working set | 492 MB | 983 MB |
| Static memory after the run | 120 MB | 202 MB |
| Video memory | 143 MB | 384 MB |
| Vantage frame median | 8.3–9.3 ms | 11.0–13.0 ms |
| Vantage settle after a teleport | 0.52–0.64 s | 0.23–0.26 s |
| Collision rays | 384 of 384 hit, all within the local cell's height range | 384 of 384 hit, heights identical to the source |

- **Streaming.** The custom terrain built 2,404 chunks during the flight, at 1.25 ms each on a worker. Commits peaked at 1.8 ms per frame and collision chunks at 0.75 ms. Its single 38 ms frame was not repeated at 1280×720. Terrain3D has no per-chunk build: it keeps all 36 regions in memory and on the GPU.
- **Shadows.** Shadows cost the custom terrain 1.5 ms and Terrain3D 2.0 ms. With shadows off, Terrain3D drew fewer triangles than the custom terrain (185k against 230k) and was still 3.1 ms slower, so the gap is in its shader work, not geometry or shadow casting.
- **Detail.** Splitting at 3 × size gives 2 m detail to about 190 m, past the W29 150 m target. It costs 0.34 ms and slows a teleport settle to 0.9–1.4 s.

### Look and haze (W29)

- Mountain, volcano and canyon silhouettes read clearly at 1.3–1.7 km in both implementations, against each region's haze colour.
  - The haze worked as Environment depth fog that reached at most 82% density, with full haze at 1.6 × each region's `haze_full` (1.8–2.7 km). Fully opaque fog at 1.5 km hid the silhouettes.
  - The game's current exponential fog (density 0.0032 in [WorldGenerator](../../scripts/systems/world_generator.gd)) leaves less than 1% of a 1.5 km silhouette visible, by the exponential falloff `exp(−0.0032 × 1500)`. O2 must replace it with depth fog per region.
- Terrain3D's distant ridgelines are slightly smoother because its clipmap morphs between LODs. The custom terrain has no morphing. Under PSX vertex snapping its LOD changes did not stand out in the captures, but pop-in was not measured.
- A heightmap renders the canyon terraces as near-vertical walls with stretched texture in both implementations. O2 needs triplanar or slope-projected texturing on cliffs, or cliff meshes placed over them. The haze and fog captures stayed in scratch.

### Decision and what O2 inherits

**Build the custom chunked terrain in O2.**

- **Measured headroom.** It used 3.6 ms less per frame at 1600×900 and half the process and video memory, loaded in under a second, and had no hitch over 50 ms at six times mount speed.
  - Terrain alone at 9.4 ms leaves about 7 ms of the W30 16.7 ms budget at 1600×900 for units, buildings and dressing. Terrain3D leaves about 3.7 ms.
  - The custom terrain also needs no GDExtension, so there is no extra binary to pin and check with the Windows export template.
- **What Terrain3D offers instead.** Editor sculpting and painting, texture splatting, holes, a foliage instancer and navmesh source generation. The O1 layout is authored outside Godot, and the PSX look uses few textures, so these don't outweigh the frame and memory cost.
- **What O2 must add to the custom terrain:**
  - LOD morphing, or a check that pop-in is acceptable.
  - Cliff texturing.
  - Region-blended depth haze.
  - Collision built off the main thread when the radius grows for mounts.
  - Heights stored as 16 bits. 800 m in 16 bits gives 1.2 cm steps, 18.9 MB raw or 15.5 MB compressed, which also sets the heightmap's size under the [binary policy](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes).
- **Reversal condition.** Revisit Terrain3D if the custom terrain can't reach W29 detail and morphing within 10 ms at 1600×900 in O2.

### Commands

On `spike/s1-terrain`, with heights generated into scratch. Each case was a separate launch with a fresh `APPDATA`. The Terrain3D cases load the saved regions written by an earlier import run.

```powershell
python spikes/s1_terrain/make_heightmap.py --out $scratch\s1data
& $godot --path $project --rendering-method forward_plus --resolution 1600x900 -s res://spikes/s1_terrain/bench.gd -- `
  --impl=custom --data=$scratch/s1data --out-dir=$scratch/s1out --max-seconds=150
& $godot --path $project --rendering-method forward_plus --resolution 1600x900 -s res://spikes/s1_terrain/bench.gd -- `
  --impl=t3d --data=$scratch/s1data --t3d-cache=$scratch/t3d_cache --out-dir=$scratch/s1out --max-seconds=150
```

The variants add `--no-shadows`, `--t3d-no-cast` or `--split=3.0`. Terrain3D's 512-pixel regions keep the import corner at −3,072 m on a region boundary. With 1,024-pixel regions the same import landed in the wrong place without an error: every collision ray missed and heights were off by up to 367 m. On this host Terrain3D's headless editor import never exited after registering the extension and had to be stopped.

## O0 Spike S2 — navigation

**Status: measured on 24 November 2026 for [overhaul O0 step 8](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes). Decision: build the hierarchical portal navigator in O2, with 64-cell (256 m) clusters.** The spike code is on the local branch `spike/s2-nav` at `f203ebf` and is never merged. Its README has the reproduction steps.

### What was compared

All three navigators routed over the same generated 6 × 6 km test map. It has heights from 0 to 785 m at 2 m spacing and walkability flags on today's 4 m cells (1,536²): 6.8% steep, 1.3% deep water, 0.31% lava and 91.6% open.

- **A cell is steep** when any 2 m step inside it rises more than tan 40°. **A cell is deep** when its centre lies more than 0.8 m below the 30 m water line.
- **Map features.** The map has five camps and a 22 m river with three 40 m fords. A cliff-walled massif has two passes cut through it. There is also a canyon plateau, a volcano with a crater pool, a lava channel and a second pool, and a lake. These are placeholder shapes, not the O1 layout.
- **Hierarchical portals (HPA\*).**
  - The grid is cut into square clusters. Each open run along a shared border gets portal nodes: one for runs under 8 cells, both ends for runs of 8 or more, and the middle as well for runs of 16 or more.
  - An `AStarGrid2D` window over each cluster connects its portals, and the cell paths are stored.
  - A query links the start and goal into their clusters, runs a GDScript A* over the portal graph, expands the stored paths and string-pulls the result with grid line of sight.
  - A building marks its cells, then re-cuts the borders of the clusters it touches and reconnects those clusters and their neighbours.
  - Clusters of 32 and 64 cells were measured.
- **Flat grid.** One `AStarGrid2D` over all 1,536² cells, which is today's [ValleyNavigation](../../scripts/core/valley_navigation.gd) scaled to 6 km. A building fills its cells as solid.
- **Chunked navmeshes.**
  - One `NavigationMesh` per 256 m chunk (576 chunks) on one `NavigationServer3D` map, baked from 4 m terrain triangles with deep-water, lava and building cells left out.
  - Bake settings: cell size 1.0 m, agent radius 0.5 m, maximum slope 40°, maximum climb 0.75 m.
  - Each chunk bakes against `filter_baking_aabb` grown by a 2 m `border_size`.
  - A building rebakes the chunks it touches and forces a map update.
  - A 0.5 m cell was not run, because 1.0 m was already the slowest case.
- **Queries.** The eight camp routes, four probes and 50 random 2.0–2.5 km pairs, run cold and then warm. The probes cross the canyon, skirt the lava, go round the lake, and cross the massif.
- **Buildings.** Ten 24 × 24 m buildings were placed along the player-to-forest line, then a 40 × 40 m palisade over the middle ford. The affected routes were then run again. The navmesh case placed two buildings and the palisade, because each change took over 30 s.
- **Validation.** Every path was sampled every 1 m over the ground and checked against the cell flags.

Host and engine as in the [O0 legacy baseline](#o0-legacy-baseline). Each case was a separate headless launch, and all exited 0 with the result line. The navmesh run logged one map synchronization error about merging an already-merged edge.

### Results

| Case | Build | Memory | Reachable query median / p95 / max ms | Unreachable query ms | Rebuild per building |
| --- | --- | ---: | --- | --- | --- |
| Portals, 64-cell clusters | 7.7 s: 7,132 nodes, 32,786 stored paths | 19 MB | 8.8 / 15.3 / 18.1 | 11–109 | 41 ms median, 76 ms max |
| Portals, 32-cell clusters | 4.4 s: 26,154 nodes, 130,329 stored paths | 60 MB | 15.1 / 30.6 / 55.2 | 2–403 | 9 ms median, 15 ms max |
| Flat grid | 0.45 s | 192 MB | 20.4 / 80.1 / 167 | up to 1,199 | under 0.1 ms |
| Navmeshes, 1 m cells | 101 s: 5.5 s source, 65 s bake (122 ms per chunk), 31 s map sync; 190,685 polygons | 140 MB | 43.9 / 415 / 956 | 13 to 68,432 | 32 s, nearly all map sync |

- **Warm queries.** Warm timings matched cold ones in every case, because no navigator caches routes.
- **Unreachable pairs.** All four cases found the same 11 of the 50 random pairs unreachable. These spots are cut off on the test map, not missed by a navigator. The worst query in every case was an unreachable one, because the search visits everything it can reach before giving up.
- **Navmesh sync.** Godot 4.3 synchronizes the whole navigation map after any region changes. That took 31 s at 190,685 polygons, and 98 s in a first run whose chunks didn't connect.
- **Route length.**
  - The median path was 1.036 times the straight distance with 64-cell portals, 1.048 on the flat grid and 1.068 with navmeshes. The maximum was 1.52–1.58.
  - Portal routes came within about 1% of the flat grid's.
  - No grid-based path crossed a flagged cell. Navmesh paths crossed 99 steep cells, because the bake applies its own slope and climb tests to 1 m voxels.
  - The navmesh's player-to-lakeshore route was 3,231 m, against 2,274 m with portals. This wasn't diagnosed.

### Travel times (W7, P9)

Walking times use the 6 m/s chieftain walk over the ground length of each 64-cell portal route. The flat grid gave the same minutes within 0.2.

| Route | Straight | Path | Walk |
| --- | ---: | ---: | ---: |
| Player – forest | 2,205 m | 2,217 m | 6.2 min |
| Player – lakeshore | 2,255 m | 2,274 m | 6.4 min |
| Player – highlands, over the middle ford | 2,404 m | 2,499 m | 7.0 min |
| Highlands – volcanic | 2,164 m | 2,263 m | 6.3 min |
| Lakeshore – volcanic | 2,062 m | 2,306 m | 6.4 min |
| Player – volcanic | 2,511 m | 3,144 m | 8.8 min |
| Forest – highlands | 2,873 m | 2,941 m | 8.2 min |
| Forest – lakeshore | 4,460 m | 4,505 m | 12.6 min |

- **Targets.** Five camps 2.0–2.5 km apart in a straight line gave walks of 6.2–7.0 minutes when the route was direct. This is within the 5–7 minute target for near rivals. Player-to-volcanic and the massif probe had to go round obstacles, and came out 25% and 42% longer than the straight line.
- **Second routes.** The palisade over the middle ford sent player-to-highlands over a different ford. The route grew from 2,499 to 4,480 m, about 12.5 minutes. So a second route existed but was almost twice as long. The O1 layout tool should check the length of each pair's second route, not just that one exists.
- **Slope cost.** Slope adds ground length here but no extra time. [TravelTime](../../scripts/tools/travel_time.gd) has no slope model yet either.

### Decision and what O2 inherits

**Build the hierarchical portal navigator in O2, with 64-cell (256 m) clusters.**

- **Speed.** It answered 2–2.5 km routes about twice as fast as the flat grid at the median and five to nine times faster at the tail, and its worst unreachable query was eleven times faster. It used a tenth of the flat grid's memory and matched its routes within about 1%.
- **Why not navmeshes.** In Godot 4.3, a building costs a 31 s map sync and an unreachable query can take over a minute. The bake also uses its own slope test, so it disagrees with the 4 m walkability that units, buildings and fords already share.
- **Why 64-cell clusters.** They give a quarter of the nodes and faster queries than 32-cell clusters. In return, the build takes 7.7 s instead of 4.4 s and a rebuild takes 41–76 ms instead of 9–15 ms.

What O2 must add:

- **Connected regions.** Label connected regions within each cluster, so that a query between disconnected regions is rejected without a search. Every worst case measured here was an unreachable query.
- **A per-frame budget.** At 9 ms median in GDScript, a query can't run for many units in one frame. Requests should be queued on `WorkerThreadPool` or sliced within a per-frame budget. A travelling group should share one route.
- **Background rebuilds.** Do a building's cluster rebuild off the main thread, keeping the old graph until the new one is ready. The fill itself is immediate, so local steering already avoids the new building.
- **Load time.** Either save the portal graph with the map or build it while the game loads, because the 7.7 s build happens at startup.
- **Local movement.** Keep the 4 m `AStarGrid2D` windows and [HumanUnit](../../scripts/entities/human_unit.gd)'s cached-route steering for short trips inside the full-detail range.
- **Slope cost.** If W23 travel times need to account for slope, add a slope cost to the cells and to TravelTime.

Not measured: a physics walker following the routes over the S1 terrain collision. O2 should run one when the navigator meets the terrain.

**Reversal condition.** Revisit navmeshes only if an engine upgrade makes map synchronization incremental and an unreachable query returns within the frame budget.

### Commands

On `spike/s2-nav`, with the map generated into scratch. Each case was a separate headless launch under a timeout.

```powershell
python spikes/s2_nav/make_navmap.py --out $scratch\s2data
& $godot --headless --path $project -s res://spikes/s2_nav/nav_bench.gd -- --impl=portal --cluster=64 --data=$scratch/s2data --random=50
& $godot --headless --path $project -s res://spikes/s2_nav/nav_bench.gd -- --impl=portal --cluster=32 --data=$scratch/s2data --random=50
& $godot --headless --path $project -s res://spikes/s2_nav/nav_bench.gd -- --impl=flat --data=$scratch/s2data --random=50
& $godot --headless --path $project -s res://spikes/s2_nav/nav_bench.gd -- --impl=navmesh --cell=1.0 --buildings=3 --data=$scratch/s2data --random=50
```

The navmesh case took about 15 minutes. Two Godot 4.3 limits affected it:

- `NavigationMeshSourceGeometryData3D.set_indices()` compares the index count with the number of floats in the vertex array, so it rejects an ordinary indexed mesh. The bench passes a triangle soup to `add_faces()` instead.
- With `filter_baking_aabb`, the AABB must be grown by `border_size` on each side. Otherwise each tile stops short of its edge, the chunks never connect, and every long route ends after about 250 m.

## O0 Spike S3 — simplified colonies and travelling groups

**Status: measured on 24 November 2026 for [overhaul O0 step 9](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes). Decision: build O4b's distant colony simulation as records driven by the live rules, and build travelling groups as route agents with a per-ID ledger.** The spike code is on the local branch `spike/s3-colony` at `3a61da1` and is never merged. Its README has the reproduction steps.

### What was built

- **Simplified colony (W17).**
  - A rival colony's villagers become member records and its buildings become building records. A member record is the unit's own save snapshot plus its derived stats, and the live nodes are removed.
  - The records run the live day schedule: work trips in the day, one meal at dusk, night morale and hut births, and children growing up in 70 s. Perk changes recalculate stats, and warriors check the stockpile for gear every 3 s, as live units do.
  - The 5 s rival AI tick is a line-for-line port of `FactionController._run_rival_leader_ai()`. It calls the controller's own raid target choice, tier upgrade and craft queue, and GameState's resource, XP, perk and unlock rules. Military power and the defeat check read the records.
  - A gather trip takes the navigation path from the campfire edge to the chosen node and back at the member's speed, plus the 3.2 s of work at its gather rate. Nodes are claimed under the live claim cost. Berry trips are multiplied by a **food-trip factor of 1.25**, calibrated on seed 4. It stands in for time the model does not simulate: hunters chasing prey, and foragers crowding at the bushes and the campfire.
  - `release()` spawns the villagers and buildings back with their saved state, and `capture()` turns them into records again.
- **Travelling groups.**
  - A group is a raid, porter, scout or trader party with its members' unit snapshots, its cargo and its progress along one navigation route.
  - Within 90 m of the chieftain its members become live units that steer along the same route. They turn back into snapshots beyond 115 m. The 90 m radius suits the 760 m test valley; O4b sets the real ranges.
  - Cargo is taken from home once at departure and delivered once on arrival. A member that dies or leaves the faction leaves the group for good. When the group gets home it disbands into its colony, live or simplified.
  - Both the simplified colonies and the groups are saved through hooks in `GameState.save_game()` and `load_game()`. A load relinks live members to their group and moves the next unit ID past every record and group member, since today's load counts only the saved live units.
  - A ledger lists every unit ID by where it is: live, in a colony's records, or in a group's snapshots. Each step of the check requires every ID to be in exactly one place.

The comparison started a campaign on the 760 m valley with the four rivals live (`full`) or all four simplified from the start (`simple`). Raid decisions were recorded but no warriors left, and cave raids were off, so both forms ran the same colonies with no outside losses. Each run sampled every colony every 10 game seconds. Seed 4 over two days was used for calibration, and seeds 1–3 over ten days for validation. Every run was a separate headless launch at `--time-scale=8` with an isolated `APPDATA`. All exited 0 with no script errors, apart from the headless renderer's `Parameter "m" is null` noise.

### Calibration

The first model measured node paths from the campfire centre. That point is inside the campfire's own navigation obstacle, so the routes detoured: a node 16 m away came out at 35 m. Live workers drop off and set out within 3.2 m of the campfire. Measured from that edge, wood and flint matched within about 10% with no extra overhead, but food came out 28% high. A berry-trip factor of 1.25 brought food to 95% of the full run.

Two other gaps were found and fixed:

- Live units recalculate stats when the faction learns a perk, and live warriors re-check the stockpile for better gear every 3 s. The model did neither at first, so its military power was 10% low.
- Building and unit snapshots store positions as arrays, so the records must pass through the save validator's decoding before `restore_snapshot()`.

### Results — ten days, seeds 1–3

Totals for the four rivals at the end of each game day. "Full" is the mean of the three full runs with their range, and "simplified" is the mean of the three simplified runs. The campaign starts on day 1 at 07:30, and the runs ended on day 11 at the same hour.

| All four rivals | Day 2 full (range) | simplified | ratio | Day 3 full (range) | simplified | ratio | Day 10 full (range) | simplified | ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Population | 68 (66–72) | 69 | 1.02 | 78 (75–80) | 79 | 1.01 | 90 (90–90) | 90 | 1.00 |
| Military power | 3,531 (3,421–3,595) | 3,824 | 1.08 | 4,740 (4,537–4,877) | 4,653 | 0.98 | 5,878 (5,777–6,031) | 5,818 | 0.99 |
| Warriors | 25 (24–26) | 28 | 1.12 | 34 (33–35) | 33 | 0.97 | 41 (41–41) | 41 | 1.00 |
| Tribal level (sum) | 27 (26–27) | 27 | 1.02 | 39 (39–39) | 39 | 1.00 | 48 (48–48) | 48 | 1.00 |
| Food | 1,330 (1,212–1,436) | 1,367 | 1.03 | 2,256 (2,077–2,433) | 2,218 | 0.98 | 8,655 (8,018–9,338) | 8,571 | 0.99 |
| Wood | 172 (150–191) | 255 | 1.48 | 444 (352–542) | 713 | 1.60 | 3,309 (2,612–4,281) | 4,525 | 1.37 |
| Flint | 78 (57–92) | 110 | 1.42 | 193 (159–226) | 229 | 1.19 | 1,021 (828–1,197) | 1,225 | 1.20 |
| Faith | 518 (510–523) | 536 | 1.03 | 745 (690–783) | 788 | 1.06 | 2,369 (2,049–2,550) | 2,587 | 1.09 |

- **Raid decisions matched.** In every run only colonies 2 and 3 raided, each other, from day 2.5. Colony 2 made 21 decisions in each full run and 22 in each simplified run, and colony 3 made 29 in both forms. The first decisions came within 0.03 day of each other, the last within 0.3 day, and the mean party size within 0.3 warriors. Colonies 1 and 4 never raided.
- **What the rival AI decides on matched.** From day 3 onwards, population, military power, warriors, tribal level and food were within 3% of the full means, and each colony's population within 1.3 villagers. Hut counts were identical. Tech tier differed by one in colony 3 on the last day, in one run only. On day 2, while the colonies were still growing, power was 8% high and warriors 12% high (three warriors across four colonies).
- **Faith** ran 3–10% high, inside the tolerance.
- **Wood and flint were outside the tolerance.** Wood ran 37–60% high and flint 14–42% high.
  - Both are surplus stockpiles that no rival decision reads within ten days, which is why the raid and power figures still matched.
  - The full simulation is not deterministic, and its wood figure is noisy. The first three full runs of the same seeds stopped after 8.6–9.7 days because of a real-time limit. Against those runs, the simplified wood was only 10–17% high, because their mean wood on day 9 was 25% above the reruns'.
  - The full runs lose time that the model doesn't see, such as civilians stopping for nearby wildlife and congestion on the paths. O4b must measure each role's live throughput instead of relying on one food factor.
- **Population saturates.** Colonies 1–3 reached their housing cap of 20 and colony 4 its cap of 30 by day 5. After that, agreement on population and power mostly reflects the caps. Days 1–4 are the real test of growth.

**Tolerance used:** ±15% on each resource and on military power, ±2 villagers on each colony's population, and raid decisions within one game day. From day 3, population, power, warriors, level, buildings, food, faith and raid decisions met it. Wood and flint did not.

### Raids sent for real

A further full run sent the raids and turned cave raids on (`live_s1`, stopped by its real-time limit after 8.6 days). Colonies 2 and 3 lost 25 and 15 villagers to each other's raids and refilled to their housing caps, and the raid decisions were the same as with raids recorded. A simplified colony cannot fight, so **O4b needs an abstract battle resolver** for a raid between two colonies when neither is in full detail.

### Travelling groups

`group_bench.gd` passed all 63 checks in 180 s of real time:

1. Simplify colonies 1 and 3. Launch a raid of three warriors from simplified colony 1 to the player's camp, two porters with 20 Food and 10 Wood from live colony 2 to simplified colony 3, and a scout from live colony 4 to colony 1 and back.
2. The porters' cargo left colony 2 once.
3. The chieftain waited on the raid's route. The raid materialized 38 m along its 233 m route, and the live raiders walked it.
4. One raider was killed. The group dropped it, and the ID never came back.
5. Save, move the chieftain away, and the raid turned back into snapshots. Load: the ledger matched the save exactly (35 IDs), the raid was live again with the same two members and its group tag, and new IDs cleared every record and group member.
6. The porters materialized near colony 3, delivered exactly once, and turned home.
7. Save and load after the delivery: the delivery flag survived, and nothing was delivered again.
8. All three groups finished. The raiders rejoined colony 1's records, the porters joined live colony 2, and the scout joined live colony 4. Only one delivery happened in the whole run.
9. The chieftain walked into simplified colony 3. Its nine villagers and nine buildings spawned live, its leader led, and the colony kept working for 60 s under the live rules. It was then captured again with the same nine villagers and no live units left.

At every step there were no duplicates, no lost IDs and no resurrected IDs. The ledger moved from 36 IDs to 35 after the kill and to 41 at the end, after births.

### Cost

- With all four rivals simplified, the model took about 300 µs per physics tick for four colonies, ticking at the physics rate. Nothing in it needs more than a few updates a second, so O4b should run it at 2–4 Hz.
- The headless runs were CPU bound, with several runs sharing the processor. A ten-day run took 7.4–7.8 minutes with the rivals simplified, against 39–41 minutes with them live. Run alone, a game day took about 53 s with four simplified rivals and about 114 s with four live ones.

### Decision and what O4b inherits

**Build O4b's distant colony simulation as records driven by the live rules, and build travelling groups as route agents with a per-ID ledger.**

- **Why it works.** Running the live rules and the live AI tick on records gave the same raid decisions and the same population, army and level as the full simulation. The groups kept every member in one place through materialization, death, two save/load cycles, delivery, release and re-capture.
- **Why one set of rules.** W17 asks for both forms to use the same rules. Porting the AI tick line for line worked, but every porting gap showed up as drift, such as the missing perk refresh and the missing gear check. O4b should move the rival rules into functions that take a villager or a record and are called by both forms, rather than keep a second copy.

What O4b must add:

- **Shared rules.** Rival AI, work, dusk, night, births, gear and recruit perks written once against a villager interface, with `HumanUnit` and the record both implementing it. Today `apply_recruit_perks()` and `try_equip_from_stockpile()` take a node.
- **Throughput from measurement.** Replace the single food-trip factor with a measured rate for each role. This is where wood and flint drifted. Measure it over several full runs, because one run's wood total can differ from another's by a quarter.
- **An abstract battle resolver** for raids between two colonies when neither is in full detail.
- **A parity verifier** that runs the comparison above with a tolerance, as O4b step 5 already lists.
- **Unit IDs.** The load must count records and group members when it picks the next unit ID, as the spike's hook does.
- **Group routes from the S2 navigator.** One route per group, shared by its members, with a stored route for the abstract leg.
- **Group combat.** A live group member only follows its route. O4b must decide when a group fights, flees, or turns back, and the chieftain's level-up heal must reach a simplified leader.
- **Detail sources.** The spike used only the chieftain. O4b adds scouts, armies and Watchtowers, with the W17 400 m range and hysteresis.

**Reversal condition.** If O4b's parity verifier cannot hold the tolerance after the rules are shared, simplify fewer things: keep villagers as records but resolve work by sampled trips instead of rates.

### Commands

On `spike/s3-colony`, each case a separate headless launch under a timeout, with an isolated `APPDATA`.

```powershell
& $godot --headless --path $project -s res://spikes/s3_colony/colony_bench.gd -- --mode=full --seed=1 --days=10 --max-real=8400 --out=$scratch/s3out/full_s1.json
& $godot --headless --path $project -s res://spikes/s3_colony/colony_bench.gd -- --mode=simple --seed=1 --days=10 --out=$scratch/s3out/simple_s1.json
& $godot --headless --path $project -s res://spikes/s3_colony/colony_bench.gd -- --mode=full --seed=1 --days=10 --raids=live --cavemen=on --out=$scratch/s3out/live_s1.json
& $godot --headless --path $project -s res://spikes/s3_colony/group_bench.gd -- --save-dir=$scratch/s3save --out=$scratch/s3out/groups.json
```

Seeds 2 and 3 use the same commands. Calibration used `--seed=4 --days=2` in both modes.

## O0 Spike S4 — combat physics

**Status: measured on 24 November 2026 for [overhaul O0 step 10](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes).**

**Decision:**

- Keep Godot's built-in physics engine (GodotPhysics3D).
- Build O5's contact combat on lazily posed zone capsules, swept weapon queries, and ragdolls generated at death that collide with the world but not with other ragdolls.
- Jolt was no faster in rendered frames. It was the only engine whose ragdolls stayed stable when corpses collide.

The spike code is on the local branch `spike/s4-combat` at `2ccb816` and is never merged. Its README has the reproduction steps and the Godot 4.3 pitfalls found along the way.

### What was built

`combat_bench.gd` spawns 60 Crag-Born skinned rigs, 30 against 30, through the game's `CragBornTrial` kits. Spearman, Brute and Knife Raider alternate across four adult bodies, with the PSX skinned materials and the role attack clips. Each fighter is a `CharacterBody3D` that walks to the nearest enemy and attacks it.

- **Attack calibration.** Before the run, each class samples its attack clip at 40 steps.
  - The active window is the stretch around peak weapon speed that stays above 45% of the peak.
  - The standoff is the distance of the strike point at that moment.
  - An aim yaw turns the fighter so the strike point lines up with the target.
- **Hit zones (C3).** Each fighter has eleven capsules: one for the head, two for the torso, four for the arms and four for the legs. Each side has its own collision layer, so a sweep only tests enemy zones. The zones were tried in four forms:
  - `AnimatableBody3D` attached to bones through `BoneAttachment3D`
  - `StaticBody3D` attached the same way
  - monitorable `Area3D` attached the same way
  - **lazy** unattached static bodies. Each physics tick, the bench poses only the enemies within reach of a fighter entering its active window. It sets them directly through `PhysicsServer3D`, and parks every other fighter's zones below the ground.
- **Swept hits (C1).** Every physics tick during the active window, two tests run:
  - a ray from the previous weapon tip to the current tip
  - a weapon-length capsule cast with `cast_motion` from its previous centre to its current one, with `get_rest_info` naming the zone it touched

  The first contact with each enemy per swing deals the class damage times the zone multiplier:
  - Damage: pierce 22, blunt 30, slash 16.
  - Multipliers: head 1.8, torso 1.0, arms 0.6, legs 0.7.
- **Ragdolls (C12).** A fighter killed inside the fidelity radius builds a `PhysicalBoneSimulator3D` with twelve capsule `PhysicalBone3D` bodies.
  - Knees and elbows use hinge joints. Hips, shoulders, spine and head use cone joints.
  - The bodies start at the current animated pose, and the killing blow pushes the struck bone.
  - Corpses return to the rear after 6 s, so the battle keeps going.
- **Fidelity radius (C6).** Every 0.25 s, fighters within 25 m of the camera or the chieftain take the full path, with 2 m of hysteresis. Beyond that, a fighter loses its zones and resolves its swing by distance at mid-window, with a weighted random zone. It dies with the authored `Death` clip instead of a ragdoll.

The Jolt runs used godot-jolt `v0.15.0-stable` (9 March 2025). It is the last extension release that supports Godot 4.3, and later releases target newer engines. Only the Windows x64 libraries and the `.gdextension` file were copied into `addons/`. An untracked `override.cfg` selected `Jolt Physics (Extension)`. Both were removed after the runs, and nothing from the download was committed.

The zip was 27,781,605 bytes, with SHA-256 `08da76a0aa33cad63ffc58fa446148ebfbc791f2104ab0888ffade98a34b32a5`.

### Rendered results — 1600×900

All runs used the AMD Radeon host:

- **Engine and window:** Forward+ on Vulkan 1.2.188, a 1600×900 window, VSync off.
- **Scene:** one shadowed sun, with no terrain, HUD or other campaign systems.
- **Timing:** each run measured 45 s after a 6 s warm-up.
- **Fighters:** health 50, so deaths keep coming.

"Per tick" is the mean time of frames that ran one physics tick, minus the mean time of frames that ran none. Godot's own physics monitor reports a per-second maximum, so it is not used.

| Case (60 units) | Built-in: FPS / mean / p95 / p99 ms | Per tick | Jolt: FPS / mean / p95 / p99 ms | Per tick |
| --- | --- | ---: | --- | ---: |
| Rigs only: no zones, sweeps or ragdolls | 84.4 / 11.85 / 15.55 / 16.82 | 5.69 | 85.0 / 11.77 / 15.60 / 17.12 | 6.28 |
| All within 25 m, lazy zones | 81.2 / 12.31 / 17.30 / 18.63 | 8.82 | 74.0 / 13.53 / 17.86 / 19.33 | 9.24 |
| Same, second seed | 74.0 / 13.51 / 18.18 / 21.71 | 9.19 | 75.2 / 13.29 / 17.76 / 19.16 | 9.17 |
| All within 25 m, bone-attached static zones | 70.5 / 14.19 / 18.82 / 20.36 | 10.44 | 65.7 / 15.24 / 18.81 / 20.28 | 10.64 |
| 45 m front seen from one end, lazy zones (about 42 of 60 in full detail) | 91.4 / 10.94 / 15.95 / 17.31 | 7.72 | 83.7 / 11.95 / 16.72 / 18.79 | 8.66 |
| Lazy zones with 20 deaths in one tick | 72.6 / 13.78 / 18.51 / 23.21 | 9.39 | 75.4 / 13.28 / 17.70 / 19.06 | 9.14 |

- **The engines are within run-to-run noise when rendered.** The same built-in case varied by 1.2 ms between two seeds, which is more than the gap between the engines.
- **Lazy zones were the cheapest.** They cost about 3 ms per tick over the rigs alone, against about 4.5 ms for bone-attached zones.
- **The fidelity radius helped.** The 45 m front, with about 18 fighters beyond the radius, ran 1.4–2.6 ms faster per frame than the all-near case. Its layout also differs.
- **Ragdoll bursts.** Killing 20 fighters in one tick built 20 ragdolls in 9.5–10.7 ms, and the worst frame in the next second was 25.7–36.9 ms. A single ragdoll took 0.6–0.8 ms on average, and at most 1.5 ms.

### CPU split — headless

Headless runs remove rendering, so the frame difference is CPU work. The script timers are per physics tick.

**Zone forms on built-in physics.** Health 100, 30 s each:

| Zones | Per tick ms |
| --- | ---: |
| None (rigs only) | 8.05 |
| Lazy | 9.90 |
| Static, attached | 11.36 |
| Area, attached | 11.68 |
| Animatable body, attached | 12.31 |

Jolt measured 7.55 for rigs only and 11.22–11.81 for the attached forms.

**Engine pairs with lazy zones.** Health 30, with a 20-death burst, two seeds, and ragdoll-to-ragdoll collision both on and off:

| Engine | Per tick ms | `move_and_slide` ms | Fighter script ms |
| --- | ---: | ---: | ---: |
| Built-in | 10.07–10.72 | 2.10–2.23 | 4.06–4.23 |
| Jolt | 9.53–9.73 | 1.47–1.49 | 3.44–3.50 |

The fighter script time includes `move_and_slide`. Jolt saved about 0.8 ms per tick in the CPU work, most of it in `move_and_slide`.

Most of each tick is not physics:

- Animation advance took 1.1–1.3 ms and the fighter script, including movement calls, took 3.4–4.2 ms.
- The rest is engine work that includes 60 skeleton updates.
- The sweeps took 0.13–0.25 ms per tick and lazy posing about 1 ms.

### Ragdoll stability

The table records each ragdoll's hips displacement from its death point while it lay for 6 s. Each cell covers about 40 ragdolls, including a burst of 20.

| Ragdoll collision | Built-in, seed 1 | Built-in, seed 2 | Jolt, seed 1 | Jolt, seed 2 |
| --- | --- | --- | --- | --- |
| World and other ragdolls | max 3.0 m; hips reached 12.7 m high | **13 of 44 over 3 m**; max 44.5 m; hips 27 m high | max 1.34 m | max 1.31 m |
| World only | max 1.25 m | max 1.13 m | max 1.28 m | max 1.28 m |

- **Built-in physics launched piled-up corpses.** When corpses collided with each other, built-in physics threw some into the air. The rendered burst showed a contorted corpse in the air and logged one `quaternion must be normalized` error.
- **Jolt stayed settled.** No hips rose above 1.05 m and no ragdoll moved more than 1.34 m.
- **Ground-only collision fixed it.** With ragdolls colliding with the world only, both engines settled every corpse within 1.3 m.

### Findings for O5

- **Clips are not authored for contact.** The current clips swing past the target line: the Knife Raider's strike point sits 0.36 m to the side and the Spearman's 0.29 m. The Spearman's generic `Attack` strikes at thigh height.
  - Even with the calibrated aim yaw, only 4–8% of full-detail swings connected in rendered runs, and 5–14% headless.
  - O5 needs attack clips authored to reach a target, or aim and IK correction, plus a rule for a swing that misses.
- **Read the weapon and the zones from the same pose.** The bench reads the weapon through its `BoneAttachment3D`, which updates once per rendered frame, while lazy zones read the bone pose each tick. The lower rendered hit rate probably comes from that mismatch.
- **Zone shapes cannot inherit a non-uniform rig scale.** Asset decision 3 says the zone shapes scale with the rig root. Other lineages scale the rig non-uniformly, for example Stalker at about (0.70, 1.10, 0.70). The engines handle that differently:
  - Built-in physics accepted scaled capsules silently.
  - Jolt logged a scaling error for every zone and ragdoll body on every update, about 117,000 in 30 s, and the run stalled.

  O5 must size zone and ragdoll capsules per lineage in world units, on bodies without scale.
- **Ragdoll set-up rules from Godot 4.3:**
  - A `PhysicalBone3D` that isn't simulating stays at its rest position, so it cannot double as a hit zone.
  - Set joint types only after the bone is in the tree. Before, each joint logged an error and a ragdoll took about 30 ms to build; after, about 1 ms.
  - Start each ragdoll from the animated pose.
- **Node transforms reach the physics server late.** They arrive only at the next notification flush, so lazy zones must be posed through `PhysicsServer3D` to be seen by queries in the same tick.
- **Spread ragdoll creation across ticks.** The 20-death burst points to building at most a few ragdolls per tick, or pooling them.

### Decision and what O5 inherits

**Keep GodotPhysics3D.** Build hit zones as lazily posed, unattached capsules, and give ragdolls world-only collision.

- **Why not Jolt now:**
  - Rendered frame times were the same within noise, and the CPU saving was about 0.8 ms per tick.
  - Adopting it would add native libraries for each platform, which waits on the binary policy (O0 step 6), and a full regression of the game's movement under a different solver.
  - The extension release that supports Godot 4.3 is the last of its line.
- **What Jolt is better at.** It was the only engine whose ragdolls stayed settled when corpses collide with each other. With world-only collision, built-in physics was stable too.
- **Against C6.** In this bare scene, 60 rigs with full-detail combat ran at 74–81 FPS mean at 1600×900. The p95 was 17.3–18.2 ms, above the 16.7 ms budget, and the rigs alone already had a 15.6 ms p95.
  - Combat physics added 0.5–1.8 ms to the mean frame and 1.8–2.6 ms to p95.
  - The skinned rigs, their animation and the per-unit script cost more than physics. O5 must budget those, and the full game adds terrain, AI and HUD on top.
- **Reversal condition.** Switch to Jolt if O5 needs corpses to collide with each other, or when the project moves to an engine version with Jolt built in. Either way, the switch needs per-lineage unscaled shapes first.

### Commands

On `spike/s4-combat`, run from the project root. Each run is a separate launch under a timeout, with an isolated `APPDATA`. Rendered runs add `--rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900`. Jolt runs add the untracked `override.cfg` described above.

```powershell
& $godot --path $project -s res://spikes/s4_combat/combat_bench.gd -- --zones=lazy --hp=50 --measure=45 --warm=6 --out=$scratch/s4out/near_lazy.json
& $godot --path $project -s res://spikes/s4_combat/combat_bench.gd -- --zones=lazy --hp=50 --measure=45 --warm=6 --scenario=split --out=$scratch/s4out/split_lazy.json
& $godot --path $project -s res://spikes/s4_combat/combat_bench.gd -- --mode=simple --hp=50 --measure=45 --warm=6 --out=$scratch/s4out/near_simple.json
& $godot --path $project -s res://spikes/s4_combat/combat_bench.gd -- --zones=lazy --hp=50 --burst=20 --burst-at=20 --measure=45 --warm=6 --out=$scratch/s4out/burst.json
& $godot --headless --path $project -s res://spikes/s4_combat/combat_bench.gd -- --zones=lazy --hp=30 --burst=20 --burst-at=10 --measure=40 --warm=4 --ragdoll-self=1 --seed=2 --out=$scratch/s4out/stab.json
```

Zone forms use `--zones=body|static|area|lazy`. The lineage scale check uses `--lineage=STALKER`.

## O0 Spike S5 — wound visuals

**Status: measured on 24 November 2026 for [overhaul O0 step 11](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes).**

**Decision:**

- Draw wounds with a per-unit mask in the rig's rest-pose space.
  - Each body mesh carries its rest-pose vertex position in `CUSTOM0`.
  - Each unit's body materials carry eight wound slots.
  - The wound shader extends `psx_unit_skinned.gdshader`.
- Show the A8-M1 painted overlay cells as decals from those slots. Procedural shapes are the fallback until the atlas exists.
- At 60 units the mask cost nothing measurable on the GPU, and a new wound costs about 10 µs of CPU.

The spike code is on the local branch `spike/s5-wounds` at `17995e3` and is never merged. Its README has the reproduction steps.

### What was built

- **Why not a UV mask.** None of the 42 lineage bodies has a texture. Each part is unwrapped over the full 0–1 UV square, so a mask painted in UV space would repeat one wound on every overlapping part.
- **Rest space.** The imported vertex positions are already in rest pose. `wound_mask.gd` copies them into `CUSTOM0`, once per source mesh, and shares the result between units. Every body surface then has one stable space for wounds: skin, hair, fur, hide and faction trim. It holds under animation and the non-uniform lineage scale.
- **Placing a wound.** A contact point in world space goes back to rest space through the inverse of the hit bone's skinning transform. Each unit keeps the newest eight wounds in a ring.
  - Each slot holds the rest-space centre, the type and severity, a direction, the surface normal and the time it was made.
  - The slots are uniform arrays on the unit's existing per-unit body materials.
- **Shader globals.** `gore_level` (Off, Reduced, Full), `reduced_motion` and `wound_time` are global shader uniforms.
  - `wound_time` is a campaign clock, so bruises stop spreading and blood stops running while the game is paused.
  - The game would declare these in `project.godot` under `[shader_globals]`. The bench adds them at start.
- **Procedural shapes.**
  - A bruise is a purple darkening that spreads over 2 s.
  - A cut is a thin line along the swing, with blood running down over 1.5 s.
  - A puncture is a dark hole with a red rim and a trickle that lengthens over 4 s.
  - The rest position is snapped to a 16 mm grid, so edges stay blocky in the PSX style.
- **Painted decals (A8-M1).** Each slot projects a 64 px cell of the wound overlay atlas onto the surface around its centre. The atlas has columns for bruise, cut and puncture, and rows for Off, Reduced and Full gore. The lower half of the cell, the blood run, is revealed over 3 s. The real atlas is not produced yet, so the bench paints a placeholder at start.
- **Surfaces.** Material names select how a surface shows a wound:
  - Skin bruises and bleeds.
  - Fur hides most of a bruise and mats darker.
  - Scale, tried on Fen-Tidal, dulls to grey and shows pale flesh in cuts.
  - Hide, leather and trim tear and stain without bruising.
  - Hair takes blood only. Bone and eyes show nothing.
- **Gore and motion.** Off keeps bruises and shows cuts and holes as dark marks without red. Reduced shortens the blood. Reduced Motion shows every mark at full size at once.

### Rendered results — 1600×900

The setup matched S4:
- **Host:** the AMD Radeon host, Forward+ on Vulkan 1.2.188, VSync off.
- **Scene:** one shadowed sun.
- **Units:** 60 rigs walking in place, cycling the seven lineages, four adult bodies and six kits.
- **Timing:** each run measured 20 s after a 4 s warm-up.
- **Views:** the wide view is the S4 battle camera. In the close view, the front ranks fill the screen.

GPU time comes from the viewport's measured render time. Each case ran twice, and each cell shows both runs.

| Case (60 units) | Wide: FPS / p95 ms | Wide: GPU mean / p95 ms | Close: FPS / p95 ms | Close: GPU mean / p95 ms |
| --- | --- | --- | --- | --- |
| Current shader and meshes | 81.9, 82.5 / 14.8, 17.4 | 6.78, 6.57 / 8.69, 8.08 | 74.0, 77.3 / 18.9, 18.6 | 7.56, 7.13 / 10.18, 8.81 |
| Wound shader, no wounds | 89.6, 82.7 / 13.0, 17.3 | 6.56, 6.76 / 7.93, 8.20 | 71.5, 77.2 / 19.0, 18.3 | 8.07, 7.14 / 11.85, 8.78 |
| Eight procedural wounds per unit | 85.0, 81.0 / 16.5, 17.3 | 7.03, 6.82 / 9.21, 8.33 | 74.9, 76.6 / 18.6, 18.5 | 7.40, 7.45 / 9.06, 8.99 |
| Eight painted decals per unit | 96.9, 83.3 / 11.7, 17.0 | 6.43, 6.72 / 7.38, 8.25 | 87.4, 77.2 / 13.0, 18.4 | 7.01, 7.33 / 8.07, 8.94 |
| Eight procedural wounds, plus 60 new wounds a second | 82.8 / 17.2 | 6.89 / 8.34 | — | — |

- **No measurable cost.** GPU means stayed within run-to-run noise in both views. Averaged over both runs, no case differed from the current shader by more than about 0.25 ms.
- **Frame rate followed the host.** Otherwise identical runs fell into one of two frame cadences, with a p95 near 12–13 ms or near 17–19 ms. That spread is larger than any shader difference, so GPU time is the measure to use.
- **Unchanged resources.** Draw calls did not change. Video memory rose by at most 0.5 MB.

### CPU and load costs

- **Adding a wound.** The rest-space transform plus three uniform-array updates on the unit's eight body materials took 8–11 µs on average, 30–43 µs at p95 and 190 µs at worst. At 60 new wounds a second the mean was 30 µs (p95 51 µs), about 2 ms of CPU per second of battle.
- **Placement accuracy.** The bench placed wounds at real posed vertices, using full weighted skinning. Mapping back through the hit bone alone landed 1–2 mm from the vertex's rest position on average, 6–12 mm at p95 and at most 33 mm, where a vertex is shared by two bones. That is within the 16 mm grid for nearly every hit.
- **Mesh rebuild.** Copying rest positions for all 28 adult bodies took 460–870 ms in rendered runs and 71–77 ms headless, so the GPU upload is most of the cost.
  - That is 17–31 ms per body. A unit pays it once, the first time its body variant loads.
  - O5 should do this at import or behind a loading screen, not during play.

### Findings for O5

- **No swelling in geometry.** Pushing vertices out along the normal tore the flat-shaded rigs open at every hard edge. Bruises swell in colour only, unless the bodies gain a smoothed normal.
- **Worn gear hides wounds.** Kit meshes such as chestwear, baskets and bone guards don't carry the mask, so a wound under them stays hidden.
  - [Skinned armour](OVERHAUL_O0_O10.md#o0-step-5--gameplay-review-of-the-draft-asset-contracts) (row 5) shares the body's rest pose, so it can take the same `CUSTOM0` copy and show hits on the armour itself.
  - Rigid kit pieces would need their rest position computed through their mount bone.
- **Readability by zoom.** At the S4 battle camera a wound covers a few pixels, so marks read at close zoom and in first person only. At the tactical zoom, the C19 popups and wound icons must carry the information.
- **Wildlife is not on the skinned PSX shader yet.** The ten wildlife GLBs keep their imported materials. C15 cuts and bruises on fur, scale and hide need wildlife moved onto the wound shader, or a variant of it, with the same `CUSTOM0` copy.
- **Saves.** Rest-space centres don't depend on pose, so a saved wound (C11) can store its centre, type, severity and age directly. The body variant already follows from the unit's ID. Eight visible slots is a display limit, not a cap on tracked wounds.
- **Not covered.** The bench ran without the PSX post-process, terrain, HUD and the campaign. The real wound overlay atlas has not been drawn.

### Commands

On `spike/s5-wounds`, run from the project root. Each run is a separate launch under a timeout, with an isolated `APPDATA`. Rendered runs add `--rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900`.

```powershell
& $godot --path $project -s res://spikes/s5_wounds/wound_bench.gd -- --view=wide --mode=base --measure=20 --out=$scratch/s5out/wide_base.json
& $godot --path $project -s res://spikes/s5_wounds/wound_bench.gd -- --view=wide --mode=mask --wounds=8 --measure=20 --out=$scratch/s5out/wide_w8.json
& $godot --path $project -s res://spikes/s5_wounds/wound_bench.gd -- --view=close --mode=mask --wounds=8 --painted=1 --measure=20 --out=$scratch/s5out/close_paint.json
& $godot --path $project -s res://spikes/s5_wounds/wound_bench.gd -- --view=wide --mode=mask --wounds=8 --hits=60 --measure=20 --out=$scratch/s5out/wide_hits60.json
& $godot --path $project -s res://spikes/s5_wounds/wound_bench.gd -- --view=showcase --lineage=CRAG_BORN --focus=KNIFE_RAIDER --wounds=6 --gore=2 --warm=1 --measure=7 --shot=$scratch/s5out/show.png --shot-at=7
```

`--wounds=0` measures the wound shader with no wounds. `--gore=0|1|2`, `--reduced-motion=1` and `--lineage=FEN_TIDAL` give the visual checks.

## Phase 10B starting control

On 23 November 2026, checkpoint `b31218a` ran on Windows with Godot 4.3 stable `77dcf97d8`, Forward+ Vulkan 1.2.188 and AMD Radeon Graphics driver `30.0.13016.3`. All three launches used `--resolution 1280x720 --fixed-fps 60 --quit-after 1100` and fresh temporary campaign data. They exited `0` with their pass markers and zero errors or warnings.

| Case | Result |
| --- | --- |
| `benchmark_campaign_frames.gd -- --scenario=battle-off --fixed-step --warmup=45 --samples=600` | Scene physics tick time was **28.449 ms median**, **39.645 ms p95**, **49.160 ms p99**, and 79.725 ms max. `CAMPAIGN FRAME BENCHMARK COMPLETE`. |
| `verify_phase1_nav.gd` | `PHASE 1 NAV & SPATIAL VERIFICATION PASSED`. |
| `verify_expanded_valley.gd` | `EXPANDED VALLEY VERIFICATION PASSED`. |

The seed was `17394` on `valley_expanded_760`. Unit node counts, including corpses, went from 171 to 157, buildings from 37 to 45, and wildlife and resources stayed at 25 and 145. This stock run measured scene tick time. The later 10B-1 comparison added matched instrumentation for failed requests, time to attack, and native slide timing. The original run's commands and logs are in `cf-handoff-b9b93150` under the local temp directory. [Matched results](#10b-1-lateral-guard-base-approach) · [Benchmark launcher](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands)

## 10B-1 lateral Guard Base approach

**Rolled back, 23 November 2026.** The candidate reduced failed requests and passed the focused gameplay checks. Native slide and scene tick time rose in the first matched comparison and fell in the reverse-order comparison. The trial stopped at the fixed-step gate.

### Reproduction and candidate

Both F6 in `PlayerController` and the HUD Guard button issue Guard Base through `CombatCommandSystem`. `HumanUnit._process_tribal_ai()` routes player warriors to `UnitCombatAI.process_player_warrior()`, which acquires a hostile within 28 m of camp. `engage_target()` sends an out-of-range Spearman to `HumanUnit._steer_toward()`. In the fixture this took the direct branch. The opposing slide normal came from the friendly capsule in front of the guard. [Keyboard input](../../scripts/entities/player_controller.gd) · [Guard button](../../scripts/ui/hud_panels.gd) · [Order dispatch](../../scripts/systems/combat_command_system.gd) · [Combat AI](../../scripts/entities/unit_combat_ai.gd) · [Movement](../../scripts/entities/human_unit.gd)

The expanded-valley fixture used a Spearman at `(94, 0.08, 42)`, a stationary friendly Forager 0.76 m further along +X, and a stationary hostile Spearman 4.4 m from the guard. Under F6 and the HUD button the stock guard reported 177 and 178 low-progress direct requests with friendly contact, respectively. Neither run hit within 180 ticks. The candidate reported four such requests in each case and first hit at tick 38 via F6 and tick 37 via HUD, about 0.63 seconds at 60 Hz.

The candidate chose an in-range side position after four consecutive direct requests advanced less than 25% of the requested step and had a friendly contact opposing travel. Selection used the existing grid, gate clearance, and capsule overlap checks. The position lasted up to 0.65 seconds for the same target. Focused assertions covered attack range, F4 Retreat, loss and replacement of the target, a truce while approaching, archer kiting, and knockback from a landed hit. The Spearman also used ordinary navigation and attacked after crossing the ford, taking the detour around a 45° Standing-Stone Gate pier, and routing around a completed Sleeping Hut. The control fixture and candidate's full fixture exited 0 with `GUARD FIXTURE PASSED` and zero diagnostics.

### Matched off-camera battle

Control was documentation checkpoint `b0f5c66` with gameplay from `b31218a`. The candidate applied the lateral approach patch to that same source. Both carried identical scratch probes. Windows, Godot 4.3 stable `77dcf97d8`, Forward+ Vulkan 1.2.188, AMD Radeon Graphics driver `30.0.13016.3`, 1280×720, VSync off, drawing disabled by the fixed-step benchmark. The battle used seed `17394`, `valley_expanded_760`, 45 warm-up ticks and 600 sampled ticks at `--fixed-fps 60`. Each launch used fresh temporary data and exited 0 with `CAMPAIGN FRAME BENCHMARK COMPLETE` and zero diagnostics.

| Run order | Native NPC slide, median / p95 / p99 ms per tick | Scene tick, median / p95 / p99 ms | Unrendered loop, median / p95 / p99 ms |
| --- | ---: | ---: | ---: |
| Control 1 | 3.950 / 5.052 / 5.359 | 26.671 / 36.331 / 40.528 | 45.414 / 58.425 / 65.121 |
| Candidate 1 | 4.040 / 5.049 / 6.037 | 26.852 / 36.577 / 42.416 | 45.713 / 59.218 / 71.608 |
| Candidate 2 | 3.947 / 4.879 / 5.235 | 26.392 / 34.963 / 39.182 | 45.242 / 57.769 / 66.944 |
| Control 2 | 3.982 / 5.062 / 5.382 | 26.698 / 36.464 / 40.236 | 45.462 / 58.510 / 64.924 |

| Guard Base and battle counters | Both controls | Both candidates |
| --- | ---: | ---: |
| Tagged movement requests outside melee attack range | 5,809 | 5,319 |
| Failed requests | 2,223 (38.3%) | 1,618 (30.4%) |
| Failed direct requests with opposing friendly contact | 1,746 | 1,124 |
| Longest consecutive run of failed direct requests with opposing friendly contact | 66 ticks | 48 ticks |
| NPC `move_and_slide()` calls | 46,524 | 44,857 |
| Melee guards that made a steering request / executed a first attack | 14 / 14 | 17 / 15 |
| Median first attack from battle start, among guards that attacked | 208.5 ticks | 209 ticks |
| Median first attack from first tagged request, among guards that attacked | 188.5 ticks | 173 ticks |

The probe timed each NPC native slide call and read progress and collision contact after that timer. It tagged movement through `_steer_toward()` on melee Guard Base target engagements, including routed requests and candidate offsets. It recorded first attacks from battle start, including warm-up. Of the 12 guards that attacked in both variants, the median paired difference was 0 ticks from battle start.

Both variants ended at `[157, 45, 25, 145]` units including corpses, buildings, wildlife and resources. Live counts for factions 0–3 changed from `[12, 33, 25, 34]` on control to `[10, 32, 22, 31]` on candidate. Player faction HP fell from 1,093 to 998 and faction 1 HP rose from 6,098 to 6,906. The variant changed combat outcomes alongside reducing contact stalls. Native medians were +2.3% and −0.9% in the respective comparisons. Scene tick medians were +0.7% and −1.1%. The rendered pair and full navigation regressions were gated on a repeatable fixed-step gain.

### Commands and source

The local scratch directory is `$env:TEMP\cf-10b1-1f49cd1a`. It holds the instrumented `control` and `candidate` source copies, `instrument.py` and `guard_probe.gd` for the common probes, and the control and extended fixture scripts. The portable candidate patch is `guard-lateral-approach.patch` with SHA-256 `25cd41d4627875e948d02075e2cef75166800472be00eb310f33541672eda8c0`. [Benchmark launcher](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands) · [Check launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

From the project root, use the two documented launchers. The scratch copies have the probe scripts and the imported resource cache staged.

```powershell
$scratch = Join-Path $env:TEMP 'cf-10b1-1f49cd1a'
$control = Join-Path $scratch 'control'
$candidate = Join-Path $scratch 'candidate'

Invoke-FallowCheck guard_fixture.gd -Source $control -Resolution 1280x720 -QuitAfter 640
$offCameraTicks = @('--scenario=battle-off', '--warmup=45', '--samples=600')
Invoke-FallowBenchmark -Source $control -Name 'control-1' -ScenarioArgs $offCameraTicks -Fixed
Invoke-FallowBenchmark -Source $candidate -Name 'candidate-1' -ScenarioArgs $offCameraTicks -Fixed
Invoke-FallowBenchmark -Source $candidate -Name 'candidate-2' -ScenarioArgs $offCameraTicks -Fixed
Invoke-FallowBenchmark -Source $control -Name 'control-2' -ScenarioArgs $offCameraTicks -Fixed
Invoke-FallowCheck guard_fixture.gd -Source $candidate -Resolution 1280x720 -QuitAfter 1900 -GameArgs @('--candidate', '--extra')
```

The four benchmark logs are under `$env:TEMP` in `cf-e88e0c\control-1.log`, `cf-49073a\candidate-1.log`, `cf-b35b8e\candidate-2.log`, and `cf-732503\control-2.log`. The focused logs are `cf-e772a2\godot.log` for control and `cf-83d94f\godot.log` for the extended candidate checks. Copies of these six logs are in the trial scratch directory under `logs/`.


## 10B-2 distant off-camera pose cadence

**Retained, 23 November 2026.** Native pose sampling and off-camera frame gains repeated. On-camera frame timing was mixed. The focused playback, visual, and roster checks passed.

`HumanUnit` passes the NPC unit ID to the imported rig, which uses it to spread pose samples across three physics tick phases. Steady `Idle`, `GuardIdle`, `Walk`, and `GuardWalk` outside a 96-pixel padded viewport, at least 48 m from the camera, sampled at 20 Hz in the 60 Hz simulation. The rig accumulated real time and speed-weighted clip time. Camera return sampled immediately. A clip transition flushed the outgoing pose before blending. Player and mounted poses, ranged kiting, work, and one-shot transitions used full cadence. [Human action selection](../../scripts/entities/human_unit.gd) · [Rig playback](../../scripts/entities/skinned_tribesman_trial.gd)

### Matched fixed-step battle

Control was `fe86cfa`. Both scratch copies used identical timers around imported `AnimationPlayer.advance()` and `seek()`. Windows, Godot 4.3 stable `77dcf97d8`, Forward+ Vulkan 1.2.188, AMD Radeon Graphics driver `30.0.13016.3`, 1280×720 with VSync off. Each isolated run used the same seed (`17394`), `valley_expanded_760`, 45 warm-up ticks and 600 samples at 60 Hz. Godot's fixed-step benchmark disabled the render loop.

| Run order | Native pose, median / p95 / p99 ms per tick | Scene physics, median / p95 / p99 ms per tick | Unrendered loop, median / p95 / p99 ms |
| --- | ---: | ---: | ---: |
| Control 1 | 3.094 / 3.536 / 3.801 | 26.535 / 35.604 / 39.305 | 45.393 / 58.115 / 66.102 |
| Candidate 1 | 2.330 / 2.779 / 3.062 | 25.961 / 35.723 / 40.923 | 44.141 / 57.539 / 67.839 |
| Candidate 2 | 2.294 / 2.779 / 3.068 | 25.858 / 34.978 / 38.456 | 43.936 / 57.022 / 64.338 |
| Control 2 | 3.088 / 3.494 / 3.877 | 26.488 / 36.072 / 40.195 | 45.289 / 58.179 / 68.361 |

The candidate decreased `advance()` calls from 86,399 to 54,882 and both arms made 16,462 `seek()` calls. Native pose medians fell 24.7% and 25.7%. Scene medians fell 2.2% and 2.4%. All four runs ended with the same SHA-256 of ordered unit IDs, factions, HP, death flags, and positions, and the same node counts of `[157, 45, 25, 145]` for units including corpses, buildings, wildlife and resources.

### Matched rendered battle

Each launch sampled 100 frames after 45 warm-up frames in each camera, at 1.0 3D scale, 2× MSAA and stock shadows. Each sample contained eight physics ticks. All eight fixed-step and rendered launches exited 0 with the benchmark completion marker and zero engine diagnostics. All rendered runs went from `[171, 41, 25, 145]` to `[107, 45, 25, 145]` and all 100 intervals in each view exceeded 16.7 ms.

| Run order | View | Wall, median / p95 / p99 ms | Render CPU, median / p95 / p99 ms | Viewport GPU, median / p95 / p99 ms | Median draws visible / shadow |
| --- | --- | ---: | ---: | ---: | ---: |
| Control 1 | On | 242.808 / 326.600 / 340.089 | 9.410 / 13.845 / 14.503 | 9.221 / 12.669 / 16.964 | 2301.500 / 4501.500 |
| Control 1 | Off | 239.649 / 324.516 / 345.633 | 6.229 / 9.257 / 10.011 | 7.242 / 10.013 / 14.606 | 42.000 / 2530.000 |
| Candidate 1 | On | 239.212 / 318.564 / 338.574 | 9.388 / 13.961 / 14.815 | 9.335 / 11.920 / 13.172 | 2301.500 / 4501.500 |
| Candidate 1 | Off | 228.873 / 307.375 / 329.483 | 5.989 / 9.264 / 10.336 | 7.284 / 10.264 / 11.726 | 42.000 / 2530.000 |
| Candidate 2 | On | 241.765 / 323.401 / 339.603 | 9.612 / 13.499 / 14.423 | 9.491 / 12.839 / 20.397 | 2301.500 / 4501.500 |
| Candidate 2 | Off | 230.546 / 304.078 / 322.956 | 5.959 / 9.452 / 10.239 | 7.106 / 8.965 / 9.438 | 42.000 / 2530.000 |
| Control 2 | On | 240.801 / 317.987 / 335.892 | 9.439 / 13.516 / 14.915 | 9.049 / 11.113 / 13.054 | 2301.500 / 4501.500 |
| Control 2 | Off | 240.137 / 313.448 / 333.816 | 6.035 / 9.407 / 9.875 | 7.185 / 9.335 / 10.300 | 42.000 / 2530.000 |

The off-camera wall median improved 4.5% and 4.0%, with lower p95 and p99 in both pairs. The on-camera median moved −1.5% and +0.4%. Draw counts and the final battle digest matched across both cameras and all four runs. The rendered stress case still exceeded its frame budget throughout.

### Gameplay and visual review

The candidate deferred eight of 12 walking updates in the focused fixture. At the sampled ticks, its clip phase matched the full-rate reference with alternating walk speeds. Camera return consumed the pending time on the first update, and the camera edge retained full-rate sampling. Immediate Attack, Attack restart, Hit with emission, Wounded, and Death passed on live units.

For the command-zoom review, a low directional sun cast the shadow of a Spearman 84.8 m from the camera whose body was beyond the padded viewport. The 12-frame control and candidate captures used the same camera and a no-caster reference. The body and narrow spear shadow stayed connected. The step between sampled poses was visible in the enlarged crop. The original-size captures and `shadow-motion-detail.png` document that tradeoff.

`verify_skinned_lineages.gd` passed with the default imported roster and `--procedural-roster`. `verify_farming_taming.gd` and `verify_first_person_pov.gd` passed their mounted paths, including first-person shadows and reload. The two focused launches and four suites exited 0 with their pass markers and zero engine diagnostics at 1280×720.

The opening and settlement smoke checks on the uninstrumented source completed cleanly. Opening wall time was 16.773 / 38.881 / 69.335 ms and settlement was 320.664 / 355.133 / 412.004 ms (median / p95 / p99). These were single-variant checks.

### Commands and source

The local scratch directory `$env:TEMP\cf-10b2-a434616b` holds the instrumented source copies, `instrument.py` for the common timers, the focused verifier, and the portable `distant-pose-cadence.patch` with SHA-256 `459016452dac9f2484763474eda353c658ecb7c1a884e627c811f3a17816a35d`. Run the launchers from the project root. [Benchmarks](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands) · [Checks](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
$scratch = Join-Path $env:TEMP 'cf-10b2-a434616b'
$control = Join-Path $scratch 'control'
$candidate = Join-Path $scratch 'candidate'
. (Join-Path $scratch 'bench.ps1')

foreach ($phase in 'fixed', 'render') {
    foreach ($run in @(@($control, 'control-1'), @($candidate, 'candidate-1'),
                      @($candidate, 'candidate-2'), @($control, 'control-2'))) {
        $name = "$phase-$($run[1])"
        if ($phase -eq 'fixed') {
            Invoke-FallowBenchmark -Source $run[0] -Name $name -ScenarioArgs $offCameraTicks -Fixed
        } else {
            Invoke-FallowBenchmark -Source $run[0] -Name $name -ScenarioArgs $battleFrames
        }
    }
}

. (Join-Path $scratch 'checks.ps1')
Invoke-FallowCheck verify_pose_cadence.gd -Source $control -Resolution 1280x720 -QuitAfter 750 -Capture
Invoke-FallowCheck verify_pose_cadence.gd -Source $candidate -Resolution 1280x720 -QuitAfter 750 -Capture -GameArgs @('--candidate')
& (Join-Path $scratch 'run_regressions.ps1')
Invoke-FallowBenchmark -Source $project -Name 'opening-frames' -ScenarioArgs @('--scenario=opening', '--warmup=45', '--samples=180')
Invoke-FallowBenchmark -Source $project -Name 'settlement-frames' -ScenarioArgs @('--scenario=settlement', '--warmup=45', '--samples=180')
```

The scratch `logs/` folder holds the engine logs. The `*.path` files point to each isolated launch, including the capture folders for the focused shadow, lineage, mount, and first-person checks.

### Camera-return blend correction

The 10B-2 review found that batching updates during an idle-to-walk blend preserved the clip clock while changing the first skeleton pose after camera return. With a Spearman about 75 m away, the `1ff9b4b` pose differed from full-rate playback by up to 5.88° and 11 mm. Godot evaluates incoming and outgoing blend weights at different points during each native advance, so batching steps within the blend changes the pose. The rig now samples every update during the blend and resumes staggered sampling once it finishes. The tracked lineage verifier turns the camera back mid-blend and compares both the clock and the skeleton transform. [Rig playback](../../scripts/entities/skinned_tribesman_trial.gd) · [Lineage verifier](../../scripts/tools/verify_skinned_lineages.gd) · [Godot 4.3 playback code](https://github.com/godotengine/godot/blob/77dcf97d8/scene/animation/animation_player.cpp#L241-L273)

The original trial tables above describe `1ff9b4b`. The correction was retested on Godot 4.3 Forward+ with the same 600-tick off-camera fixture, same native-call timers, and a fresh control → corrected → corrected → control sequence. The full-rate arm used the pre-10B-2 playback code from `fe86cfa`.

| Run | Native pose median / p95 / p99 ms per tick | Scene physics median / p95 / p99 ms per tick | Unrendered loop median / p95 / p99 ms |
| --- | ---: | ---: | ---: |
| Control 1 | 3.105 / 3.548 / 3.862 | 26.575 / 35.542 / 39.738 | 45.447 / 58.012 / 64.717 |
| Corrected 1 | 2.516 / 2.987 / 3.222 | 26.306 / 35.544 / 38.803 | 44.555 / 56.912 / 69.399 |
| Corrected 2 | 2.603 / 3.179 / 3.555 | 26.710 / 36.131 / 38.871 | 45.729 / 58.161 / 67.673 |
| Control 2 | 3.457 / 5.705 / 8.847 | 29.235 / 50.242 / 70.491 | 49.738 / 78.988 / 128.380 |

The corrected rig used 61,540 `advance()` calls per run, down from 86,399 at full rate. All four runs used 16,462 seeks and produced the same battle digest. Native pose time improved in both comparisons. The second control had substantially slower scene ticks and a larger tail, so the scene-wide effect is less certain.

The rendered correction repeats used 45 warm-up frames and 100 samples per camera. Off-camera wall medians improved 3.0% and 1.4%. On-camera medians moved −1.5% and −0.01%. All four rendered runs matched the battle digest and draw counts. All eight benchmark launches completed with their markers and zero engine diagnostics. The tables and logs distinguish this correction from the earlier 10B-2 build.

| Run | On-camera wall median / p95 / p99 ms | Off-camera wall median / p95 / p99 ms |
| --- | ---: | ---: |
| Control 1 | 242.161 / 344.199 / 393.371 | 236.039 / 309.689 / 331.991 |
| Corrected 1 | 238.619 / 321.411 / 336.682 | 229.059 / 304.861 / 330.517 |
| Corrected 2 | 239.495 / 319.588 / 345.952 | 232.019 / 310.275 / 330.123 |
| Control 2 | 239.525 / 315.938 / 333.571 | 235.363 / 312.056 / 330.173 |

The default and procedural lineage suites, the first-person POV suite, and all 144 equipment checks passed on the corrected checkout with zero engine diagnostics. The focused replay matched the full-rate clip phase and skeleton within floating-point tolerance. The 10B-3 review confirmed the stock renderer was kept and checked the archived six benchmarks and three visual runs against the decision.

Scratch logs and the batch launchers are under `$env:TEMP\cf-review-f028c5`. The matched verification uses `Invoke-FallowBenchmark` with `--scenario=battle-off --warmup=45 --samples=600` plus `-Fixed`, and `--scenario=battle --warmup=45 --samples=100` for rendered cameras. Run the tracked regression with `Invoke-FallowCheck verify_skinned_lineages.gd -Resolution 1280x720 -QuitAfter 1800 -FixedFps 0 -Capture`. [Benchmark launcher](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands) · [Verification launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)


## 10B-3 directional shadow distance and cascades

**Kept stock, 23 November 2026.** Both variants missed the off-camera frame-time gate. The 75 m cap removed a visible distant shadow. Two cascades showed detached, blocky silhouettes during camera movement.

The control at `1ff9b4b` used Godot's 100 m, four-cascade directional sun. The distance trial set 75 m and kept four cascades. The cascade trial kept 100 m and set two cascades. All three arms used the stock relative fade start of 0.8 and stock split positions and blending. The 75 m fade therefore began at 60 m of camera depth. [World light setup](../../scripts/systems/world_generator.gd) · [Godot 4.3 directional shadows](https://docs.godotengine.org/en/4.3/classes/class_directionallight3d.html)

### Matched rendered battle

Windows, Godot 4.3 stable `77dcf97d8`, Forward+ Vulkan 1.2.188, AMD Radeon Graphics driver `30.0.13016.3`. Runs used fresh temporary campaign data, 1280×720, VSync off, 1.0 3D scale, 2× MSAA, and the same seed `17394` and `valley_expanded_760` fixture. The shared scratch benchmark changed a single sun property per arm and recorded shadow counters and battle digests. Each camera sampled 100 frames after 45 warm-up frames. The run order brackets both candidates with the same controls.

| Run | Camera | Wall ms median / p95 / p99 | Render CPU ms median / p95 / p99 | Viewport GPU ms median / p95 / p99 | Median visible / shadow draws | Median shadow primitives |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Control 1 | On | 247.708 / 360.423 / 393.302 | 9.655 / 15.869 / 18.767 | 9.453 / 16.231 / 21.850 | 2,301.5 / 4,501.5 | 375,756 |
| Control 1 | Off | 246.584 / 324.100 / 430.457 | 5.943 / 10.055 / 13.392 | 7.461 / 13.752 / 35.612 | 42.0 / 2,530.0 | 173,114 |
| 75 m 1 | On | 240.120 / 334.100 / 347.737 | 8.425 / 13.210 / 13.959 | 8.936 / 13.182 / 25.590 | 2,301.5 / 2,396.0 | 199,572 |
| 75 m 1 | Off | 256.753 / 321.856 / 332.979 | 4.926 / 8.103 / 10.132 | 7.424 / 41.148 / 69.191 | 42.0 / 862.5 | 64,608 |
| Two cascades 1 | On | 243.197 / 352.175 / 397.141 | 8.293 / 13.166 / 16.228 | 9.201 / 15.511 / 49.679 | 2,301.5 / 2,456.0 | 203,834 |
| Two cascades 1 | Off | 264.255 / 371.968 / 389.299 | 6.968 / 11.159 / 13.087 | 11.283 / 43.450 / 46.357 | 42.0 / 2,521.0 | 172,682 |
| Two cascades 2 | On | 242.685 / 343.237 / 370.278 | 8.556 / 13.983 / 15.713 | 9.475 / 45.203 / 53.748 | 2,301.5 / 2,456.0 | 203,834 |
| Two cascades 2 | Off | 233.677 / 303.929 / 357.626 | 5.880 / 9.772 / 10.998 | 7.363 / 35.858 / 42.960 | 42.0 / 2,521.0 | 172,682 |
| 75 m 2 | On | 237.733 / 331.479 / 338.517 | 8.262 / 12.906 / 14.129 | 9.018 / 21.964 / 50.610 | 2,301.5 / 2,396.0 | 199,572 |
| 75 m 2 | Off | 230.257 / 327.269 / 364.597 | 4.731 / 8.245 / 9.539 | 6.826 / 32.693 / 39.124 | 42.0 / 859.0 | 64,391 |
| Control 2 | On | 251.043 / 331.904 / 358.950 | 9.257 / 15.732 / 17.179 | 9.170 / 49.239 / 54.597 | 2,301.5 / 4,501.5 | 375,756 |
| Control 2 | Off | 229.841 / 305.053 / 330.388 | 5.951 / 8.968 / 9.754 | 7.227 / 8.920 / 10.974 | 42.0 / 2,530.0 | 173,114 |

At 75 m, on-camera shadow draws fell 46.8%. On-camera wall medians fell 3.1% and 5.3%, and GPU medians fell 5.5% and 1.7%. Off-camera shadow draws fell 65.9–66.0%, while wall medians rose 4.1% and 0.2%. Off-camera GPU tails varied substantially across the controls and candidates. The stock off-camera wall medians were 246.584 ms and 229.841 ms, a 6.8% difference relative to the first control. Treat the smaller shifts within that spread as inconclusive. The directional shadow coverage and silhouette changes were visible in the matched captures.

Two cascades cut on-camera shadow draws by 45.4% and reduced wall medians by 1.8% and 3.3%. On-camera GPU medians moved −2.7% and +3.3%. Off-camera shadow draws fell 0.4%, and wall medians rose 7.2% and 1.7%. Off-camera GPU medians rose 51.2% and 1.9%.

All six launches completed with exit 0 and zero engine diagnostics. Both cameras ran 800 physics ticks during the measured frames. All runs reached the same battle digest. Node counts for units including corpses, buildings, wildlife, and resources moved from `[171, 41, 25, 145]` to `[107, 45, 25, 145]`. Every measured frame exceeded 16.7 ms. The shadow counter includes all shadow passes reported by the viewport.

### Shadow review

All three visual runs exited 0 with `DIRECTIONAL SHADOW VERIFICATION PASSED` and zero engine diagnostics. The campaign's dawn, dusk, and night palettes were captured at 8 m and 42 m normal camera zoom. The detailed pass used a plain receiver and compared a stock imported Spearman against a reference frame with only the weapon's shadow casting disabled. The zoom and orbit sweep crossed close and middle split regions and bracketed the stock 50 m split at 49.41 m and 52.24 m of caster depth.

The 75 m profile preserved a thin close spear shadow and made the shaft more distinct around the center of command zoom. A Spearman at 77 m of camera depth was still visible near the top of the command view and lost its directional shadow. The two-cascade profile preserved that distant cast, while nearer parts of the camera sweep showed coarse rectangular shadows and detached feet or spear silhouettes after crossing out of the close cascade. The dawn, dusk, and night palette colors stayed consistent. The review sheets are `palette-comparison.png`, `shadow-silhouettes.png`, and `sweep-comparison.png`.

### Commands and evidence

The scratch directory `$env:TEMP\cf-10b3-7d16e2a1` contains the shared source, both reversible one-property patches, instrumentation and capture scripts, run pointers, and logs. The patch SHA-256 values are `792fcfa6c0a18b4fe7a370bbffbd4f254da549c2e03eb9fa1b550fae21daa1b8` for `75m.patch` and `9e590ca0e032eff85d9836293c722b2f579f8325e91b9e9085545e953155ec17` for `two-cascades.patch`. The check launcher provides an isolated capture folder for each run. [Benchmark launcher](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands) · [Gameplay check launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
$scratch = Join-Path $env:TEMP 'cf-10b3-7d16e2a1'
$trialSource = Join-Path $scratch 'source'
. (Join-Path $scratch 'bench.ps1')
$schedule = @(
    @('control-1','shadow-stock'), @('distance-1','shadow-75m'), @('cascades-1','shadow-two-cascades'),
    @('cascades-2','shadow-two-cascades'), @('distance-2','shadow-75m'), @('control-2','shadow-stock')
)
foreach ($trial in $schedule) {
    Invoke-FallowBenchmark -Source $trialSource -Name $trial[0] -ScenarioArgs ($battleFrames + "--diagnostic=$($trial[1])")
}
& (Join-Path $scratch 'run_visuals.ps1')
```

The `logs/` directory has benchmark and visual logs. The `visual-*.path` files point to the individual Forward+ image captures. The scratch comparison sheets show the time-of-day views, isolated silhouette differences, and the camera sweep.

## 10B-4 settlement gatherer target allocation

**Retained, 23 November 2026.** The largest active group fell from 30 workers to seven, and deliveries rose from 10 to 35 Wood and from 0 to 12.5 Food.

Generic gatherers score resources within the existing camp search radius by approach distance, distance to camp, and how many workers are already assigned. Each assignment adds a 7 m cost to subsequent workers. A worker takes the lowest-cost eligible resource, so it can still use a sole reachable node. Stoneknappers retain their stock-based preference and fallback. Crop jobs, fishing, building, and hunting still take their existing priority. [Worker routines](../../scripts/entities/unit_ai_routines.gd) · [Unit assignment](../../scripts/entities/human_unit.gd)

Assignments release on pickup, target removal, other work, Dusk, role or faction changes, death, and teardown. A worker that moves less than 0.45 m horizontally over a 1.15-second approach window releases the target and avoids it for four seconds spent in generic gather work. Approaches use existing valley navigation. Resource nodes are reusable, and assignments and backoff are transient. In-transit cargo still uses the existing save data and delivery path.

### Matched fixed-step settlement

Control was `6eb56c8`. Windows, Godot 4.3 stable `77dcf97d8`, Forward+ Vulkan, AMD Radeon Graphics, 1280×720 with VSync off. Both arms used identical scratch probes, seed `17394`, the 105-worker settlement fixture, 45 warm-up ticks, and 540 samples at 60 Hz. The benchmark disabled the render loop. Both variants went from `[148, 55, 25, 145]` to `[148, 63, 25, 145]` for units, buildings, wildlife and resources. The measured order was control → candidate → candidate → control. All four completed cleanly. The scene tick median fell 4.4% and 5.4% in the two comparisons.

| Counter | Both controls | Both candidates |
| --- | ---: | ---: |
| Active workers sharing one target, median / peak | 28 / 30 | 6 / 7 |
| Active haulers, median / peak / final | 8 / 9 / 9 | 9 / 19 / 14 |
| Food delivered by workers | 0 | 12.5 |
| Wood delivered by workers | 10 | 35 |
| Flint delivered by workers | 0 | 15 |
| Stone delivered by workers | 0 | 0 |

The delivery probe records actual stock drop-offs during the samples. Total stock change also reflects other campaign rules, so the candidate's 42.5 net Food increase is separate from the 12.5 Food hauled.

| Run | Scene tick median / p95 / p99 ms |
| --- | ---: |
| Control 1 | 27.854 / 29.640 / 30.904 |
| Candidate 1 | 26.627 / 28.583 / 29.548 |
| Candidate 2 | 26.480 / 28.735 / 30.828 |
| Control 2 | 27.990 / 30.086 / 32.119 |

### Verification and replay

The focused Forward+ probe split eight Foragers between two bushes, removed targets, exercised role, death, tree exit and Dusk release, switched from a physically blocked bush to a reachable one, and saved with an assignment and Food in transit. Reload cleared the assignment and the restored worker delivered its cargo once. An early probe exposed dereferencing a freed target before validation. The corrected trial handles that state and the tracked campaign-save verifier now covers it. [Campaign save verifier](../../scripts/tools/verify_campaign_save.gd)

Opening tutorial, expanded valley, crop jobs, and the River Fish Weir passed cleanly on the uninstrumented checkout. The save suite passed all 210 assertions under Vulkan, Direct3D 12, and headless, with zero script, parse, or shader errors. The full save suite still produced native Vulkan buffer diagnostics. Direct3D 12 emitted the known pipeline-cache warning and allocator teardown diagnostic. The headless control passed 209 assertions with the same dummy-renderer mesh error as the candidate. The separate focused save/reload probe passed with zero diagnostics. [Existing renderer notes](pre-v1/HANDOFF_O11_O18.md#2-verified-baseline)

The scratch directory `$env:TEMP\cf-10b4-aaa614` holds the instrumented sources, focused verifier, run pointers, and archived logs. `gather-claims.patch` SHA-256 is `11974af320c77a98b469d0777172ba360ba38cc1d9bb41b3e78fe375c60be7e6`. [Benchmark launcher](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands) · [Verification launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
$scratch = Join-Path $env:TEMP 'cf-10b4-aaa614'
. (Join-Path $scratch 'bench.ps1')
$settlementTicks = @('--scenario=settlement', '--warmup=45', '--samples=540')
foreach ($arm in @(@('control','control-1'), @('candidate','candidate-1'), @('candidate','candidate-2'), @('control','control-2'))) {
    Invoke-FallowBenchmark -Source (Join-Path $scratch $arm[0]) -Name $arm[1] -ScenarioArgs $settlementTicks -Fixed
}

. (Join-Path $scratch 'checks.ps1')
Invoke-FallowCheck verify_gather_claims.gd -Source (Join-Path $scratch 'candidate') -Resolution 1280x720 -QuitAfter 1000 -DisableVsync
Invoke-FallowCheck verify_opening_tutorial.gd -Resolution 1280x720 -QuitAfter 1200
Invoke-FallowCheck verify_expanded_valley.gd -Resolution 1280x720 -QuitAfter 1100
Invoke-FallowCheck verify_campaign_save.gd -Resolution 1280x720 -QuitAfter 1100
Invoke-FallowCheck verify_campaign_save.gd -Driver d3d12 -Resolution 1280x720 -QuitAfter 1100
& (Join-Path $scratch 'save_headless.ps1')
Invoke-FallowCheck verify_farming_taming.gd -Resolution 1280x720 -QuitAfter 1100 -Capture -GameArgs @('--crop-jobs')
Invoke-FallowCheck verify_river_fish_weir.gd -Resolution 1280x720 -QuitAfter 2350 -Capture
```

## Test conditions

These conditions apply to the historical Intel measurements through the crowded movement screen. The current AMD control and the command-zoom comparison list their own conditions.

- Intel Core i5-8250U, Intel UHD Graphics 620 driver 31.0.101.2135, Windows, Godot 4.3 stable `77dcf97d8`, Forward+ and Vulkan 1.3.215. Window 1280×720 with logical HUD coordinates of 1600×900. VSync disabled for elapsed-frame sampling, 3D scale 1.0, 2× MSAA, default directional shadows, PSX filter on, brightness 1.25, and UI scale 1.0. The final rendering slice reduced sky radiance from 256 to 128.
- Seed 17394 and `valley_expanded_760` in each scenario. The opening uses the standard campaign setup and player camera with 43 units, 37 starting buildings, 25 wildlife, and 145 resources and caves. The settlement adds 105 workers across seven roles, 14 finished buildings, and four unfinished palisades. The battle adds 128 warriors split equally among the player and three mutually hostile tribes and issues Guard Base to the player squad. Both battle views start a fresh match with the same seed and setup. The player leader stands 90 m clear of the fight, and the off-camera view center is offset by 130 m on X and 55 m on Z from the camp. The benchmark rejects sampled campaigns that pause or finish.
- Wall intervals are elapsed time between consecutive rendered frames. During slow frames Godot queues up to eight simulation steps, so the exact battle state and surviving entity count can differ at the end of a rendered window. The fixed-step probe disables drawing and times each physics callback pass from the physics-frame signal through a late-priority scene node. Godot's built-in physics monitor reports recent maxima and is printed separately for continuity. It is neither a per-tick sample nor an elapsed-frame sample. [Godot 4.3 timing loop](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/main/main.cpp)

## Bottleneck attribution

The instrumented 70-tick fixed-step samples used the same scenario setup with 25 warm-up ticks. Probe timings are averages in milliseconds per simulation tick. Enemy searches and path solves are subsets of unit AI.

| Cost | Settlement | Battle |
| --- | ---: | ---: |
| Unit AI | 18.385 | 80.905 |
| Enemy searches | 4.247 | 70.057 |
| Path solves | 0.017 | 0.070 |
| Procedural poses | 14.424 | 14.389 |
| Imported animation | 6.814 | 7.625 |
| Unit `move_and_slide()` | 10.862 | 7.849 |

The large visible scenarios submitted roughly 8,300 draw calls per frame at median. The opening's median viewport GPU time was 72.6 ms. Short diagnostics measured 58.3 ms with frozen lighting, 42.8 ms with directional shadows disabled, and 48.2 ms at half 3D resolution. Run these separately with `--diagnostic=freeze-sky`, `no-sun-shadows`, or `half-resolution`, plus `--warmup=20 --samples=45`. Render CPU and GPU run asynchronously, so interpret the GPU column across a run. A single GPU timestamp cannot assign a specific frame delay to a script. [Godot 4.3 viewport timing](https://docs.godotengine.org/en/4.3/classes/class_renderingserver.html#class-renderingserver-method-viewport-set-measure-render-time)

The worst frames repeatedly ran all eight physics steps. The independent fixed-step profile locates most battle script time in enemy acquisition. Settlement spikes combined high scene tick cost with costly collisions and animation. The settlement also had isolated render-CPU peaks as high as 630 ms. Those peaks and some elapsed-frame outliers remain unattributed. Human path solves averaged under 0.1 ms per tick in both stress fixtures.

HUD live refreshes run on a 0.35 s cadence, and settled leader negotiation labels only replace their text when the prompt changes. The instrumented resource-signal path had no deliveries during the short fixed-step attribution window. Dense combat still creates world-space damage labels and tweens outside the camera. These paths merit a longer capture where their costs can be timed separately. [HUD](../../scripts/ui/hud_controller.gd) · [Nameplates](../../scripts/entities/human_unit.gd) · [Combat effects](../../scripts/core/combat_vfx.gd)

## Implemented slices

1. Imported rigs advance the procedural attack and hit timers while evaluating only the imported pose. Procedural roster units retain their previous pose path. This includes mounted player animation, hit and death transitions, and wounded animation. [Human unit](../../scripts/entities/human_unit.gd) · [Procedural animator](../../scripts/entities/tribesman_animator.gd)
2. Guard Base reuses staggered camp-centered enemy and wildlife scans, and Retreat skips the scan it never uses. Enemy acquisition checks hostility once per opposing faction during each walk of the spatial results. Cached enemy units and buildings are checked against live allegiance. The Diplomacy regression reproduced the stale enemy cache by pressing Peace while a former enemy was still cached, then passed after the fix. [Unit AI](../../scripts/entities/unit_ai_routines.gd) · [Diplomacy verifier](../../scripts/tools/verify_diplomacy_leaders.gd)
3. Lighting keeps the sun moving continuously. Fixed sky, light, and fog palette values are submitted at phase transitions, and the procedural gradient uses a 128-pixel radiance map. [World generator](../../scripts/systems/world_generator.gd)

### Fixed-step results

Each cell is median / p95 / p99 in ms. The animation and combat slices were each rerun over all four scenarios with 180 ticks per case and one simulation tick per frame. These first fixed-step battle runs started the player leader at camp and retained 171 unit nodes across the short window. The final paired battle runs use the protected leader setup above. Both battle camera modes skip drawing in fixed-step runs.

| Scenario | Before | Animation slice | Combat slice |
| --- | ---: | ---: | ---: |
| Opening | 18.21 / 25.28 / 28.90 | 8.05 / 15.93 / 16.66 | 7.40 / 8.17 / 9.74 |
| Settlement | 59.48 / 90.69 / 100.84 | 33.24 / 55.35 / 58.27 | 31.09 / 38.72 / 48.59 |
| Battle, on camera | 84.03 / 108.99 / 138.89 | 70.06 / 112.38 / 185.60 | 32.48 / 40.86 / 43.73 |
| Battle, off camera | 92.14 / 163.27 / 188.84 | 73.44 / 92.44 / 124.57 | 34.14 / 42.60 / 47.08 |

Final fixed-step comparison after the lighting slice. The battle rows use the corrected, serially run fixture. Each run sampled 180 ticks.

| Scenario | Before | After |
| --- | ---: | ---: |
| Opening | 18.21 / 25.28 / 28.90 | 7.60 / 8.86 / 14.74 |
| Settlement | 59.48 / 90.69 / 100.84 | 31.75 / 34.94 / 39.39 |
| Battle, on camera | 82.16 / 96.66 / 128.52 | 33.94 / 44.11 / 55.06 |
| Battle, off camera | 84.71 / 103.03 / 137.87 | 34.42 / 46.71 / 59.48 |

### Rendered results

Each cell is elapsed median / p95 / p99 in ms. The 60 FPS reference is 16.7 ms. The opening and settlement used 180 frames each. The corrected battles used 100 frames each.

| Scenario | Before | After | Median GPU before → after |
| --- | ---: | ---: | ---: |
| Opening | 159.77 / 201.75 / 236.51 | 62.71 / 80.71 / 215.43 | 72.56 → 42.94 |
| Settlement | 631.03 / 844.69 / 966.79 | 406.05 / 459.36 / 557.90 | 87.16 → 87.85 |
| Battle, on camera | 417.47 / 609.85 / 661.13 | 277.90 / 363.67 / 379.18 | 83.07 → 78.35 |
| Battle, off camera | 422.11 / 609.93 / 658.37 | 272.21 / 360.83 / 382.15 | 76.23 → 64.51 |

The after-run settlement still submitted about 8,325 draw calls at median. Opening frame p95 fell more than p99 because isolated spikes survived the refactor. Every sampled rendered frame remained above 16.7 ms in all four scenarios.

The measurements describe this laptop and these scenarios. Some first-pass baselines overlapped QA or diagnostic processes. The corrected battle comparison ran serially with matching sample counts. Its before build used a scratch source copy with the four changed runtime files restored to their starting content, including the uncommitted mount changes present over HEAD `c76cf55`. Both views sampled 171 unit nodes at the start and 116 at the end before the refactor, then 171 and 106 after it. Fixed-step results measure scene tick time with drawing disabled.

## Directional shadow attribution

The 21 November 2026 baseline used the Intel test machine's scratch snapshot `3abde8c`. The benchmark reports Godot's visible 3D and shadow draw counts and primitive counts separately. Shadow counts include repeated submissions across cascades. The total draw counter also includes work outside those two counters. [Frame benchmark](../../scripts/tools/benchmark_campaign_frames.gd) · [Godot 4.3 viewport counters](https://docs.godotengine.org/en/4.3/classes/class_viewport.html#enum-viewport-renderinfotype)

The block records the original commands. The `checkpoint-stock` tree and snapshot are absent from the current checkout. Recreate comparable current-source runs from the checked-in benchmark. [Current launcher](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands)

```powershell
$review = Join-Path ([IO.Path]::GetTempPath()) 'cf-render-15a8a1aa'
$stock = Join-Path $review 'checkpoint-stock'
$render = @('--path', $stock, '--rendering-method', 'forward_plus', '--rendering-driver', 'vulkan', '--resolution', '1280x720', '--disable-vsync', '--quit-after', '1100', '-s', 'res://scripts/tools/benchmark_campaign_frames.gd')
& $godot @render -- --scenario=battle --warmup=45 --samples=100
& $godot @render -- --scenario=battle --warmup=45 --samples=100 --diagnostic=no-sun-shadows
& $godot @render -- --scenario=opening --warmup=45 --samples=180
& $godot @render -- --scenario=settlement --warmup=45 --samples=180
```

Each battle launch ran the on-camera scenario and then the off-camera scenario in fresh campaigns. The camera positions were `(0, 50, 72)` and `(130, 50, 127)` with the same 75° field of view and downward angle. Both launches used 45 warm-up frames and 100 samples per view, seed `17394`, and the 1280×720 Forward+ settings above. Each view went from `[171, 41, 25, 145]` to `[106, 50, 25, 145]` in unit, building, wildlife, and resource node counts. The benchmark's active-campaign check passed throughout every completed sample.

Timing cells are median / p95 / p99 in ms. Draw counts are medians.

| Sun shadows | View | Elapsed | Render CPU | Viewport GPU | Visible draws | Shadow draws | Total draws |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Default | Battle on | 297.27 / 500.33 / 556.44 | 8.11 / 13.88 / 17.52 | 49.12 / 56.33 / 59.34 | 2,348.5 | 4,795 | 8,087 |
| Default | Battle off | 277.40 / 430.91 / 513.98 | 5.76 / 10.69 / 11.98 | 63.64 / 88.28 / 101.96 | 54 | 2,675 | 3,681.5 |
| Disabled | Battle on | 273.66 / 365.83 / 376.76 | 6.41 / 10.96 / 12.89 | 70.09 / 81.69 / 85.05 | 2,348.5 | 0 | 3,293.5 |
| Disabled | Battle off | 264.27 / 354.59 / 388.78 | 3.33 / 6.32 / 6.66 | 33.96 / 36.67 / 38.21 | 54 | 0 | 1,005.5 |

The directional light accounted for about 59% of total draw submissions on camera and 73% off camera, with identical visible draw and primitive distributions across the toggle. Turning the sun shadows off reduced median render CPU by 1.70 ms on camera and 2.43 ms off camera. The off-camera viewport GPU median fell by 29.68 ms. The on-camera GPU median rose in the comparison, and the first default run had high elapsed and process tails. Use the pass counts for submission attribution and the repeat runs below for timing. [Godot 4.3 viewport timing](https://docs.godotengine.org/en/4.3/classes/class_renderingserver.html#class-renderingserver-method-viewport-set-measure-render-time)

### Spearman command-zoom trial

The battle explicitly adds 28 Spearmen among its 128 warriors. The first trial built shadow-only proxies for their spear and buckler. It passed the small visual fixture, then exited with native status `0xc0000005` during the first dense battle. The second trial kept the body and spear casting and dropped buckler and chestwear shadows at 34 m from the camera. Full casts resumed below 30 m. Both levels used the shipped skinned mesh, trim materials, and bone attachments for the visible pass. [Imported kits](../../scripts/entities/crag_born_trial.gd)

The second trial used a single-file patch in the original run folder. The `--full-spearman-shadows` control came from that patch. The original commands below used two matching source trees and fresh campaign data per launch.

```powershell
$trial = Join-Path $review 'checkpoint-project'
$trialRender = $render.Clone()
$trialRender[1] = $trial
& $godot @trialRender -- --scenario=battle --warmup=45 --samples=100 --full-spearman-shadows
& $godot @trialRender -- --scenario=battle --warmup=45 --samples=100
& $godot @trialRender -- --scenario=battle --warmup=45 --samples=100
```

The full-shadow control preceded the concurrent perk and combat edits in the shared workspace. Both command-shadow repeats ran from the isolated checkpoint with the trial patch. The first two trial measurements in the shared workspace were discarded because they loaded different gameplay code. The three rows for each camera below share the entity counts in the attribution table and the same visible draw and primitive distributions.

| Run | View | Elapsed ms | Render CPU ms | Viewport GPU ms | Median visible draws | Median shadow draws |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Full-shadow repeat | Battle on | 275.72 / 369.07 / 388.20 | 8.62 / 12.52 / 16.05 | 78.06 / 93.07 / 100.22 | 2,348.5 | 4,795 |
| Full-shadow repeat | Battle off | 274.12 / 354.49 / 375.42 | 5.48 / 9.06 / 9.41 | 64.70 / 71.72 / 74.16 | 54 | 2,675 |
| Command shadows 1 | Battle on | 293.84 / 379.08 / 401.15 | 8.61 / 13.86 / 14.91 | 83.04 / 98.21 / 103.37 | 2,348.5 | 4,278 |
| Command shadows 1 | Battle off | 269.49 / 361.00 / 403.61 | 5.25 / 9.21 / 9.95 | 64.99 / 71.94 / 74.63 | 54 | 2,416.5 |
| Command shadows 2 | Battle on | 279.62 / 361.51 / 382.98 | 8.37 / 12.62 / 16.45 | 79.44 / 92.06 / 99.25 | 2,348.5 | 4,278 |
| Command shadows 2 | Battle off | 273.36 / 353.21 / 372.08 | 5.36 / 9.09 / 9.77 | 65.15 / 71.46 / 72.91 | 54 | 2,416.5 |

The command-distance cast reduction saved 517 median shadow draws on camera (10.8%) and 258.5 off camera (9.7%) in both repeats. The on-camera median shadow primitive count fell from 389,859 to 377,451 (3.2%). Both on-camera elapsed medians were higher than the full-shadow repeat. Viewport GPU medians were also higher in each trial view. Off-camera elapsed p99 moved in both directions. The trial was removed from the runtime after the comparison.

The gameplay review used mouse-wheel zoom from 5.5 m to 42 m, back through 33.2 m, and down to 5.5 m. The caster assertions passed at each point, including the return through the transition band. Both faction trims, spear and buckler silhouettes, and the imported thrust pose held up in the captures. The attack damaged the opposing Spearman and played the imported `Attack` clip. Full-shadow, trial, and `--procedural-roster` runs each printed `SPEARMAN SHADOW REVIEW PASSED`. Captures and the probe are in the local run folder.

```powershell
$visual = @('--path', $trial, '--rendering-method', 'forward_plus', '--resolution', '1280x720', '--disable-vsync', '--fixed-fps', '60', '--quit-after', '180', '-s', "$review/verify_spearman_shadows.gd")
& $godot @visual -- "--out-dir=$review/cast-detail-visual-full" --full-spearman-shadows
& $godot @visual -- "--out-dir=$review/cast-detail-visual-command"
& $godot @visual -- "--out-dir=$review/cast-detail-visual-procedural" --procedural-roster
```

### GPU pass timings at one tick per rendered frame

A separate full-shadow diagnostic forced one simulation tick per rendered frame. This kept all 171 units in both sample windows and reduced the variation from physics catch-up. With the same seed, camera positions, warm-up and sample counts, Godot's profiler reported the following medians of its approximately one-second aggregates, including warm-up. The shadow pass label excludes the preceding atlas setup. The no-sun run above establishes that directional lighting supplied the shadow submissions in this fixture. [Godot 4.3 Forward+ pass markers](https://github.com/godotengine/godot/blob/77dcf97d8/servers/rendering/renderer_rd/forward_clustered/render_forward_clustered.cpp#L1272-L1338)

| View | Aggregates | Shadow pass GPU ms | Depth prepass GPU ms | Opaque pass GPU ms |
| --- | ---: | ---: | ---: | ---: |
| Battle on | 13 | 8.90 | 3.88 | 15.04 |
| Battle off | 12 | 6.42 | 0.72 | 8.23 |

```powershell
& $godot --path $trial --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --disable-vsync --profile-gpu --fixed-fps 60 --quit-after 1100 -s res://scripts/tools/benchmark_campaign_frames.gd -- --scenario=battle --warmup=45 --samples=100 --full-spearman-shadows
```

### Stock renderer confirmation

The final rerun used the checkpoint's stock renderer and the updated benchmark. The opening and working settlement had initial elapsed medians of 62.46 and 411.16 ms before the trial. The first settlement launch logged shader cache write errors. The confirmation set used short, isolated `APPDATA` paths and completed without script or renderer errors.

```powershell
& $godot @render -- --scenario=battle --warmup=45 --samples=100
& $godot @render -- --scenario=opening --warmup=45 --samples=180
& $godot @render -- --scenario=settlement --warmup=45 --samples=180
```

Timing cells are median / p95 / p99 in ms. Draw counts are medians in visible / shadow / total order.

| Scenario | Elapsed | Render CPU | Viewport GPU | Draws |
| --- | ---: | ---: | ---: | ---: |
| Opening | 63.83 / 112.04 / 159.30 | 2.06 / 2.67 / 3.01 | 44.00 / 49.77 / 51.13 | 217 / 907 / 1,915 |
| Settlement | 403.05 / 435.30 / 484.96 | 7.62 / 8.80 / 9.53 | 86.04 / 97.30 / 100.47 | 2,420 / 4,919 / 8,325 |
| Battle on | 280.26 / 367.33 / 379.79 | 8.45 / 13.25 / 15.37 | 78.57 / 88.91 / 95.87 | 2,348.5 / 4,795 / 8,087 |
| Battle off | 271.51 / 353.46 / 370.11 | 5.33 / 8.83 / 9.63 | 64.59 / 72.05 / 76.89 | 54 / 2,675 / 3,681.5 |

Opening counts changed from `[43, 39, 25, 145]` to `[43, 49, 25, 145]`. Settlement counts changed from `[148, 59, 25, 145]` to `[148, 68, 22, 145]`. Settlement workers delivered 315 Food and 15 Wood, with 16 hauling when sampling ended. Both battle views matched the counts in the first pair. All 560 sampled frames exceeded 16.7 ms. Each median viewport GPU time also exceeded the budget. The worst opening and settlement frames reached 207.51 and 618.10 ms. Both ran eight physics steps, as did every flagged p95-and-higher frame in the final battle pair. The isolated elapsed spikes still need attribution.

## Fixed-step follow-up

The checkpoint control sampled 180 simulation ticks after 45 warm-up ticks in each scenario. Forward+ initialized with a display and the benchmark disabled drawing before warm-up. Both battle views kept 171 unit nodes, went from 37 to 41 building nodes, and held 25 wildlife and 145 resource nodes. The time below is the scene physics callback pass.

```powershell
& $godot --path $stock --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --fixed-fps 60 --quit-after 1100 -s res://scripts/tools/benchmark_campaign_frames.gd -- --scenario=all --fixed-step --warmup=45 --samples=180
```

| Scenario | Median ms | p95 ms | p99 ms | Max ms |
| --- | ---: | ---: | ---: | ---: |
| Opening | 7.43 | 8.50 | 15.12 | 16.91 |
| Settlement | 31.08 | 34.57 | 45.71 | 48.33 |
| Battle on | 36.29 | 59.89 | 88.79 | 89.07 |
| Battle off | 34.31 | 44.30 | 59.63 | 64.04 |

### Off-camera movement, animation and damage effects

The scratch probe timed the native `HumanUnit` movement calls, native imported `AnimationPlayer.advance()` and `seek()` calls, and creation of three damage effects on the same off-camera fixture. Dense movement is the subset within 32 m of camp. Each run sampled 600 ticks after 45 warm-up ticks and went from `[171, 37, 25, 145]` to `[157, 45, 25, 145]`. The suppression runs skipped the popup, blood pool, and slash arc nodes and tweens while consuming the same two random draws for each popup. Movement and animation call counts matched in both run orders. [Unit movement](../../scripts/entities/human_unit.gd) · [Imported animation](../../scripts/entities/skinned_tribesman_trial.gd) · [Combat effects](../../scripts/core/combat_vfx.gd)

```powershell
$profile = & "$review/prepare-fixed-profile.ps1" -Project $stock
$fixed = @('--path', $profile, '--rendering-method', 'forward_plus', '--rendering-driver', 'vulkan', '--resolution', '1280x720', '--fixed-fps', '60', '--quit-after', '1100', '-s', 'res://scripts/tools/benchmark_campaign_frames.gd')
& $godot @fixed -- --scenario=battle-off --fixed-step --warmup=45 --samples=600
& $godot @fixed -- --scenario=battle-off --fixed-step --warmup=45 --samples=600 --no-bench-damage-effects
& $godot @fixed -- --scenario=battle-off --fixed-step --warmup=45 --samples=600 --no-bench-damage-effects
& $godot @fixed -- --scenario=battle-off --fixed-step --warmup=45 --samples=600
```

Per-tick timings from the first run with effects active. Times cover the synchronous calls and their work on the calling thread.

| Timed work | Mean ms | Median ms | p95 ms | p99 ms | Calls |
| --- | ---: | ---: | ---: | ---: | ---: |
| NPC `move_and_slide()` | 5.179 | 5.232 | 6.699 | 7.489 | 43,390 |
| Within 32 m of camp | 3.445 | 3.673 | 4.793 | 5.416 | 24,922 |
| Imported `advance()` and `seek()` | 3.516 | 3.460 | 4.307 | 4.985 | 102,872 |
| Damage popup creation | 0.076 | 0.064 | 0.215 | 0.292 | 632 |
| Blood pool creation | 0.019 | 0.000 | 0.177 | 0.286 | 62 |
| Slash arc creation | 0.126 | 0.000 | 0.472 | 0.652 | 282 |
| All three effects | 0.221 | 0.102 | 0.698 | 1.028 | 976 |

The loop timer spans consecutive physics signals with drawing disabled and includes the idle and engine work between them. Timing cells are median / p95 / p99 in ms. Rows are in the order run.

| Effects | Scene physics callback | Unrendered loop |
| --- | ---: | ---: |
| Active | 31.05 / 41.68 / 47.76 | 54.48 / 71.26 / 109.88 |
| Suppressed | 29.43 / 39.28 / 46.31 | 41.15 / 57.63 / 77.66 |
| Suppressed, repeat | 30.41 / 38.47 / 41.77 | 42.41 / 55.23 / 66.11 |
| Active, repeat | 29.58 / 39.11 / 53.41 | 51.10 / 68.35 / 115.66 |

Suppressing the group reduced the loop median by 8.69–13.33 ms. Scene physics medians varied by less than 2 ms, and the timed constructors averaged 0.205–0.221 ms. The loop difference points to work outside those constructors, with individual effect attribution still open. Loop maxima ranged from 742 ms to 1,335 ms and remain unattributed. The settlement and both battles exceeded 16.7 ms at median in the standard fixed-step control. Even with all three effects suppressed, the off-camera scene tick exceeded 16.7 ms at median.

Scratch guard checks forced manual pause and campaign finish separately as sampling began. Both returned exit code 1 with `Campaign paused or ended while sampling opening.` and no completion marker.

## Off-camera human damage numbers

22 November 2026. **Rolled back.** The candidate skipped all eligible numbers in the off-camera fixtures. The fixed-step result was mixed, and both off-camera rendered runs had higher wall medians, p95s, and p99s than their neighboring controls. The focused gameplay checks passed.

The original control used scratch commit `af1725476e20ba8b443db23f2777010362c42980` over `c76cf55`. That scratch commit is absent from the current checkout. Both variants used the same gameplay snapshot and identical instrumentation. The candidate checked the jittered number against the anchor viewport's active camera before allocating a label or tween. It bounded the outlined number along its full rise, accounted for Reduced Motion, and consumed both jitter draws on every valid request. The original diff was recorded as `popup-candidate.patch` in the scratch run folder. [Human damage path](../../scripts/entities/human_unit.gd) · [Popup helper](../../scripts/core/combat_vfx.gd) · [Godot 4.3 camera projection](https://docs.godotengine.org/en/4.3/classes/class_camera3d.html#class-camera3d-method-unproject-position)

### Commands

Godot 4.3 stable `77dcf97d8` used Forward+ and Vulkan 1.3.215 on Intel UHD Graphics 620. The launcher uses `--rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --quit-after 1100` with the scratch copy of `benchmark_campaign_frames.gd`. Each group runs `--scenario=battle-off --warmup=45 --samples=600 --fixed-step` with `--fixed-fps 60`, then `--scenario=battle-on` and `--scenario=battle-off` with `--disable-vsync --warmup=45 --samples=100`. The timed windows use seed `17394`, the expanded valley, stock shadows and PSX, 3D scale 1.0, and 2× MSAA. [Benchmark protocol](pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands)

The first `--scenario=battle` launch exited with native status `0xc0000005` during its second view. A subsequent launch with nested `APPDATA` logged a shader-cache write error. Both attempts were excluded. The measured series used a fresh process per view and a new short `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` for each launch. All 12 accepted launches passed the active-campaign guard and printed `CAMPAIGN FRAME BENCHMARK COMPLETE` without script or renderer errors.

```powershell
$review = Join-Path ([IO.Path]::GetTempPath()) 'cf-pop-2f0340'
& "$review\run-benchmark.ps1" -Variant control -Repeat 1
& "$review\run-benchmark.ps1" -Variant candidate -Repeat 1
& "$review\run-benchmark.ps1" -Variant candidate -Repeat 2
& "$review\run-benchmark.ps1" -Variant control -Repeat 2
```

Logs are relative to `$review`. Each log folder also records the isolated data directory in `appdata.txt`.

| Run | Fixed step | Battle on | Battle off |
| --- | --- | --- | --- |
| Control 1 | `fixed-con1-2c7c/fixed-con1.log` | `on-con1-894e/on-con1.log` | `off-con1-bc05/off-con1.log` |
| Candidate 1 | `fixed-can1-bd2d/fixed-can1.log` | `on-can1-807c/on-can1.log` | `off-can1-ff2e/off-can1.log` |
| Candidate 2 | `fixed-can2-1a9a/fixed-can2.log` | `on-can2-d76a/on-can2.log` | `off-can2-3277/off-can2.log` |
| Control 2 | `fixed-con2-3b69/fixed-con2.log` | `on-con2-e800/on-con2.log` | `off-con2-1c62/off-con2.log` |

### Fixed step, off camera

Timing triples are median / p95 / p99. The scene timer brackets the physics callbacks. The unrendered loop timer spans consecutive physics-frame signals with drawing disabled and includes the idle and engine work between them.

| Run | Human numbers requested / emitted / skipped | Other popups / blood pools / slash arcs | Scene callback ms | Unrendered loop ms | Loop max ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Control 1 | 576 / 576 / 0 | 56 / 55 / 269 | 32.483 / 54.637 / 66.421 | 55.614 / 91.675 / 135.040 | 1433.500 |
| Candidate 1 | 576 / 0 / 576 | 56 / 55 / 269 | 44.686 / 78.413 / 91.944 | 63.674 / 111.416 / 139.439 | 956.105 |
| Candidate 2 | 576 / 0 / 576 | 56 / 55 / 269 | 32.344 / 51.625 / 75.021 | 47.041 / 76.129 / 105.665 | 810.471 |
| Control 2 | 576 / 576 / 0 | 56 / 55 / 269 | 37.521 / 58.082 / 72.147 | 64.350 / 96.007 / 134.280 | 1613.173 |

All four windows covered exactly 600 ticks. The entity counts (units / buildings / wildlife / resources) went from `[171, 37, 25, 145]` to `[159, 45, 25, 145]`. The combat snapshot digest `1d4d23b44a40` and next RNG value `2055058797` matched across all four runs. The snapshot includes unit HP, position, faction, death and wound state, training XP, faction progression, diplomacy, and building and wildlife HP. Each end state held 115 living units, 44 corpses and zero wounded unit nodes.

The loop median rose **8.060 ms** in the first comparison and fell **17.309 ms** in the reverse comparison. Both loop percentiles moved in the same direction as their median. The longest control intervals occurred at sample 499, with scene callbacks of 28.895 and 41.783 ms within 1.43 and 1.61 s loop intervals. The longest candidate intervals occurred at sample 122 and reached 0.81–0.96 s. Their scene callbacks took 32.736 and 66.734 ms. The rest of those intervals remains unattributed.

### Active rendered battle

Timing triples are median / p95 / p99. Draw counts are medians.

| Run | View | Human numbers requested / emitted / skipped | Wall ms | Render CPU ms | Viewport GPU ms | Visible / shadow / total draws | Frames > 16.7 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Control 1 | On | 458 / 458 / 0 | 382.184 / 633.332 / 683.341 | 11.558 / 21.566 / 23.352 | 85.553 / 104.418 / 108.921 | 2,350 / 4,721 / 8,037 | 100/100 |
| Control 1 | Off | 458 / 458 / 0 | 297.353 / 410.247 / 429.702 | 5.415 / 8.442 / 9.034 | 65.743 / 74.980 / 78.457 | 48 / 2,687 / 3,701 | 100/100 |
| Candidate 1 | On | 458 / 458 / 0 | 365.340 / 463.634 / 501.453 | 10.860 / 17.354 / 19.164 | 81.819 / 93.082 / 94.672 | 2,350 / 4,721 / 8,037 | 100/100 |
| Candidate 1 | Off | 458 / 0 / 458 | 394.327 / 630.192 / 811.643 | 5.893 / 10.312 / 12.581 | 70.076 / 86.669 / 104.722 | 48 / 2,687 / 3,701 | 100/100 |
| Candidate 2 | On | 458 / 458 / 0 | 331.640 / 632.310 / 802.835 | 10.479 / 17.433 / 22.079 | 84.028 / 97.387 / 106.236 | 2,350 / 4,721 / 8,037 | 100/100 |
| Candidate 2 | Off | 458 / 0 / 458 | 469.743 / 693.995 / 766.746 | 7.063 / 13.178 / 19.286 | 61.203 / 86.043 / 112.332 | 48 / 2,687 / 3,701 | 100/100 |
| Control 2 | On | 458 / 458 / 0 | 329.363 / 434.571 / 522.211 | 9.723 / 15.823 / 18.113 | 81.282 / 101.445 / 107.233 | 2,350 / 4,721 / 8,037 | 100/100 |
| Control 2 | Off | 458 / 458 / 0 | 300.411 / 389.839 / 433.858 | 5.257 / 8.751 / 8.913 | 66.067 / 72.700 / 75.484 | 48 / 2,687 / 3,701 | 100/100 |

Each view sampled 100 frames and advanced 800 physics ticks. Counts went from `[171, 41, 25, 145]` to `[109, 45, 25, 145]` in all eight windows, ending with 89 living units, 20 corpses and zero wounded unit nodes. Other popups, blood pools, and slash arcs totaled 50, 49, and 147 per view. The combat snapshot digest `f0f483c89cae` and next RNG value `2354937981` matched across the eight launches.

Off-camera wall medians rose **96.974 ms** and **169.332 ms** against the adjacent controls. Both candidate off-camera p99s exceeded 766 ms. The on-camera comparison moved in different directions across the repeats, with identical popup and draw counts. All 800 frames exceeded 16.7 ms. Every flagged p95-and-higher interval included eight physics steps. The longest control intervals reached 700.451 ms on camera and 534.331 ms off camera. The candidate reached 984.592 ms on camera and 852.180 ms off camera. These spikes need further attribution.

### Gameplay review

The scratch verifier ran the uninstrumented control and candidate on the same campaign path. The third run used a 1280×600 window with a 1920×900 logical viewport. Each run printed `POPUP GAMEPLAY REVIEW PASSED` and produced an identical seeded HP, XP, and RNG trace.

```powershell
& "$review\run-qa.ps1" -Variant control -Resolution 1280x720
& "$review\run-qa.ps1" -Variant candidate -Resolution 1280x720
& "$review\run-qa.ps1" -Variant candidate -Resolution 1280x600
```

- LMB cleave dealt 21.67 damage after armor at 5.5 m and 42 m zoom in both versions. The tests verified the yellow rival number, red player number, imported hit clip and hit flash, and zero nonlethal XP. A fatal hit awarded 18 tribal XP. Subduing a rebel left 5 HP and played the wounded clip. `INCAPACITATED!` and `SLAIN!` appeared in the visible captures and were emitted on the off-camera hits.
- Hits at all four edges kept their numbers 17 logical pixels inside and 9 pixels beyond the boundary. The 1280×720 edge captures matched the control, including the partial clipping on the outer edge. A number starting 70 pixels below the viewport rose into frame. Reduced Motion held the near-edge numbers in place and allowed the candidate to skip that farther hit.
- Within 0.1 simulated second of turning back, the candidate showed the previously visible label and the first new hit. It had skipped the hit behind the active replacement camera. Two jitter draws and the hit damage matched in each case. The no-camera case emitted the number.
- The `E` harvest added five Food and displayed its feedback. Wildlife damage still emitted an off-camera number. Campaign teardown freed a visible label and removed its bound tween.

Logs and captures are in `qa-control-1280x720-3b86`, `qa-candidate-1280x720-c688`, and `qa-candidate-1280x600-64c4`. The captures include `close-cleave.png`, `command-cleave.png`, `edges-*.png`, `rise-into-frame.png`, `camera-return-*.png`, `incapacitated.png`, and `slain.png`. The scratch source was restored to the checkpoint after verification. The patch, probes, and measurements remain in `$review`.

## Crowded NPC movement

22 November 2026. Profiled a fresh control and screened a lower collision slide limit in scratch. The cap raised scene callback medians in both comparisons and changed the battle outcome. That profile motivated the separate Guard Base lateral approach trial. [Matched results](#10b-1-lateral-guard-base-approach)

The scratch checkpoint was `c45e76abd1036d54af0c4cff2afe6e94f48930a4` over `c76cf55` with the first-person work present at the time. All seven launches used Godot 4.3 stable `77dcf97d8`, Forward+ and Vulkan 1.3.215 on Intel UHD Graphics 620 at 1280×720. They used the active 171-unit `battle-off` fixture, seed `17394`, 45 warm-up ticks, and 600 samples at one physics tick per frame with drawing disabled. All returned `CAMPAIGN FRAME BENCHMARK COMPLETE` with the active-campaign checks in place.

### Native movement profile

The probe brackets `HumanUnit.move_and_slide()` with a timer. It reads the reported collision slide count and horizontal progress after the timer. Inside camp means an XZ distance of at most 32 m from the player camp. The timing of each bucket covers the complete calls in that bucket. [Human movement](../../scripts/entities/human_unit.gd) · [Godot 4.3 collision slide API](https://docs.godotengine.org/en/4.3/classes/class_characterbody3d.html#class-characterbody3d-method-get-slide-collision-count)

| Scope | Calls in each control | Calls with 1 / 2 / 3+ slides | Mean native ms per tick, control 1 / 2 |
| --- | ---: | ---: | ---: |
| All NPCs | 44,658 | 35,744 / 7,749 / 1,165 | 5.868 / 5.294 |
| Within 32 m | 26,782 | 18,718 / 6,933 / 1,131 | 4.035 / 3.633 |
| Outside 32 m | 17,876 | 17,026 / 816 / 34 | 1.833 / 1.661 |

All calls within 32 m came from adult NPC foot warriors. Calls with two or more slides accounted for 54.0–54.4% of the native time there and 95.8–96.1% of calls at or above the per-call p95. Calls with three or more slides accounted for 0.435–0.464 ms per tick. Among 22,633 horizontal requests within 32 m, 5,880 (26.0%) advanced at most 10% of the requested distance, with a 1 mm tolerance. Each of those calls reported a wall contact.

### Two-slide cap screen

The common scratch harness temporarily set `max_slides` from the stock six to two around each eligible warrior's NPC movement call. It restored the property afterward. The native timer excludes these assignments. The scene timer includes them and the trace collection. The fixed-step loop spans physics-frame signals and includes idle and engine work. Timing triples are median / p95 / p99 in ms.

| Run | Native movement calls | Native movement per tick | Scene physics callback | Unrendered loop |
| --- | ---: | ---: | ---: | ---: |
| Stock 1 | 44,658 | 6.218 / 10.004 / 12.817 | 43.087 / 74.798 / 94.093 | 71.642 / 126.564 / 168.585 |
| Two slides 1 | 42,079 | 6.201 / 11.701 / 13.365 | 45.516 / 88.307 / 100.103 | 78.937 / 145.041 / 182.754 |
| Two slides 2 | 42,079 | 6.011 / 10.658 / 11.698 | 44.911 / 82.363 / 96.000 | 73.649 / 138.988 / 180.355 |
| Stock 2 | 44,658 | 5.468 / 10.041 / 14.410 | 36.475 / 75.036 / 102.385 | 62.900 / 122.525 / 228.521 |

Mean native cost rose from 6.732 to 6.899 ms per tick in the first pairing and from 6.160 to 6.632 ms in the reverse pairing. The cap removed all 3+ slide calls from the near-camp bucket. Near camp, low-progress requests rose from 26.0% to 28.9%, and forward travel as a share of requested distance fell from 66.0% to 63.3%. The stock repeats ended with 115 living units and 44 corpse nodes. Both capped runs ended with 108 living units and 48 corpse nodes. The deterministic snapshot and next RNG value matched within each variant. The fixed-step result screened the cap out before rendered and navigation verification. The longest loop intervals still reached 1.45–1.93 s across this screen.

### Guard Base contact follow-up

A separate stock capture tagged each Guard Base request with its combat intent and steering path. It inspected contacts that opposed the requested horizontal motion during low-progress calls. The 3,073 sampled calls all came from engaging a target. Of the 2,424 direct approaches, 2,423 started outside the actor's attack range and 2,421 reported an opposing contact with an ally. One warrior had 162 consecutive low-progress ticks, about 2.7 simulated seconds. The trace reproduced the stock combat digest and RNG value. [Guard Base and target engagement](../../scripts/entities/unit_combat_ai.gd) · [Direct steering](../../scripts/entities/human_unit.gd) · [Godot 4.3 contact data](https://docs.godotengine.org/en/4.3/classes/class_kinematiccollision3d.html)

The later AMD trial reproduced the stall from both Guard Base inputs and tested the lateral approach against the fixed-step battle and live gameplay paths. [Matched results](#10b-1-lateral-guard-base-approach)

### Reproduce

The original scratch root was `cf-move-d757b8` in the temp directory. That folder and its Git checkpoint are absent from the current checkout. The historical launcher used the same fixed-step scenario and engine arguments as the current control. Use the checked-in benchmark and matching scratch instrumentation for new experiments. [Current control](#phase-10b-starting-control)

The original runs used one patch and one probe for both arms of each comparison. The probe was installed at `source/scripts/tools/npc_movement_probe.gd`. Each run directory held `profile.log` and `movement.csv`.

| Capture | Scratch patch and probe | Launcher and recorded labels in run order |
| --- | --- | --- |
| Movement attribution | `movement-instrumentation.patch` and `npc_movement_probe.gd` | `run-profile.ps1 -Label` with `control-1`, `control-2` |
| Matched cap screen | `movement-slide-trial.patch` and `npc_movement_probe_trial.gd` | `run-slide-trial.ps1 -Label` with `slide-control-1`, `slide-candidate-1`, `slide-candidate-2`, `slide-control-2`. Pass `-SlideCap 2` for the candidates. |
| Guard contacts | `movement-contact-instrumentation.patch` and `npc_movement_probe_contacts.gd` | `run-slide-trial.ps1 -Label guard-contacts` at the default stock cap. Includes `movement.csv.contacts.csv`. |

The original summary scripts were `summarize-movement.cjs` for native times and progress and `summarize-guard-contacts.cjs` for contact counts.

## AI follow-up

- **Warbands.** Phase 10A-1 delivered the World Map Rally Squad order, Hold destinations, and the bounded regroup window. Its regression suite covers ford and rotated gate traversal, a mid-route truce, and order replacement. 10B-1 focuses on melee movement during individual Guard Base engagements. [Rally flow](pre-v1/FUTURE.md#10a-1-warband-rally-marker) · [Rally verifier](../../scripts/tools/verify_warband_rally.gd)
- **Workers.** In the historical 540-tick settlement sample, 30 workers shared a gather target, eight workers were hauling, and 15 Wood reached stock. Phase 10A-2 added job visibility and expiring field claims, and Phase 10A-4 added single-worker Fish Weir jobs. 10B-4 revisits generic resource allocation and blocked approaches. Use `--scenario=settlement --fixed-step --warmup=45 --samples=540` to start a matched current-source comparison. [Worker routines](../../scripts/entities/unit_ai_routines.gd) · [Crop job flow](pre-v1/FUTURE.md#10a-2-colony-job-visibility--crop-reservations) · [Gatherer trial](pre-v1/PERFORMANCE_HANDOVER.md#directional-shadows-and-worker-allocation)

## Command-zoom combat cues

22 November 2026. Compared control `c4715b8` with the 10A-3 source on Godot 4.3 stable `77dcf97d8`, Forward+ Vulkan 1.2.188, and AMD Radeon Graphics driver `30.0.13016.3`. Each view used the stock 171-unit battle, seed `17394`, 45 warm-up frames, and 100 measured frames at 1280×720 with VSync off. Both versions recorded the same start and end counts for units, buildings, wildlife, and resources. Median visible and shadow draw calls were 2,301.5 and 4,501.5 on camera, and 42 and 2,530 off camera. Every sampled frame exceeded 16.7 ms. [Launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell) · [Battle fixture](../../scripts/tools/benchmark_campaign_frames.gd)

The first combined control launch logged two shader-cache write errors and was excluded. The split runs used `--scenario=battle-on` and `--scenario=battle-off` in fresh processes, control first. The repeat used `--scenario=battle`, candidate first, then a freshly imported archive of the control. Each recorded run completed without renderer or script errors.

Times below are median / p95 / p99 in milliseconds.

| Run | View | Wall frame | Render CPU | Viewport GPU |
| --- | --- | ---: | ---: | ---: |
| Split control | On | 296.358 / 482.177 / 548.206 | 12.100 / 20.509 / 23.059 | 53.018 / 96.256 / 102.895 |
| Split control | Off | 277.264 / 357.149 / 373.058 | 6.829 / 10.480 / 11.661 | 43.370 / 68.921 / 74.014 |
| Split candidate | On | 240.784 / 317.759 / 341.196 | 9.093 / 13.535 / 14.210 | 9.117 / 10.683 / 11.039 |
| Split candidate | Off | 234.738 / 324.712 / 339.558 | 5.611 / 8.918 / 9.574 | 7.097 / 8.364 / 8.762 |
| Repeat candidate | On | 241.908 / 319.935 / 336.640 | 9.135 / 13.261 / 13.565 | 9.045 / 11.243 / 12.883 |
| Repeat candidate | Off | 240.587 / 331.057 / 339.190 | 6.299 / 9.589 / 10.132 | 7.031 / 8.810 / 12.811 |
| Repeat control | On | 241.111 / 318.683 / 340.948 | 9.140 / 13.314 / 13.851 | 9.312 / 12.126 / 16.232 |
| Repeat control | Off | 237.084 / 326.461 / 336.536 | 6.043 / 9.548 / 10.069 | 7.169 / 9.346 / 11.646 |

The reverse-order repeat measured wall-frame medians 0.3% higher on camera and 1.5% higher off camera for the candidate. The initial split comparison moved in the other direction, with much higher GPU times in the control. The repeat provides the closer timing comparison. The slice retained the cues after the four-faction gameplay, audio, equipment, and arena gates passed. [Gameplay and verification](pre-v1/ROADMAP.md#slice-10a--gameplay--world-map-follow-ups)

The original machine's scratch directories under `$env:TEMP` contain the commands and metrics in `verification.txt`, plus per-launch logs. Use `cf-combat-baseline-6890d33c` and `cf-combat-verified-c997878a` for the split comparison, `cf-combat-verified-a61cdb02` for the combined repeat, and `cf-combat-verified-a14e5940` for the arena regression. The cue assertions and two PNGs, `captures/combat-near.png` and `captures/combat-command.png`, are in `cf-combat-focused-6c921704`.

## O5 crowded battle profile

Control `04e5b71` and the retained candidate ran on AMD Ryzen 7 5700U with Radeon Graphics, Godot 4.3 stable `77dcf97d8`, Forward+ Vulkan 1.2.188. Both used the Crown Ridges battle-30 fixture at seed `17394`. The 1600×900 rendered case used 100% scale, default 2× MSAA, sun shadows, and VSync disabled. Every benchmark had active contact swings on both sides before sampling and reached its completion marker.

### CPU attribution

Scratch instrumentation wrapped the existing runtime methods and was removed after sampling. The instrumented run used 90 warm-up ticks and 450 measured ticks at 60 Hz with rendering disabled. Inclusive costs overlap. Human ticks averaged 28.18 ms, shared ground movement 16.84 ms, and native `move_and_slide()` alone 13.60 ms across 113 calls per tick. Tribal AI averaged 5.70 ms, human animation 3.10 ms, and melee contact advancement 0.59 ms. Cached enemy lookup averaged 2.08 ms, including 1.39 ms in actual searches. The instrumented median scene tick was 33.80 ms, compared with 30.73 ms uninstrumented. Probe source and originals are in `%TEMP%/c6-probe.py` and `%TEMP%/c6-instrument`. Exit 0, `%TEMP%/c6-probe-12ffc6/godot.log`.

Collision diagnostics used 360 warm-up and 240 measured ticks so distant colonies had already simplified. With the first stationary movement patch active, the late control took 22.62 ms at median. Disabling native terrain colliders cost 17.29 ms per tick and ended with 27 vs. 21 fighters standing. Suppressing actor-to-actor collision cost 9.96 ms and ended with 7 vs. 22 standing, compared with 27 vs. 24 in the control. The lower actor counts and different fight outcomes limit exact cost attribution. The diagnostic edits were restored. Exit 0 in `%TEMP%/c6-late-0cd451/godot.log`, `%TEMP%/c6-nofloor-3f38a7/godot.log`, and `%TEMP%/c6-noactors-712df9/godot.log`.

The retained candidate reran that late control with all collisions. Two temporary collision-mask variants then kept world, wildlife, and chieftain contact and isolated contact within or between warrior factions. Alive counts diverged before the first sample. The masked times are directional evidence for where to profile next, with different workloads in each row.

| Late fixed-step diagnostic | Median | p95 | Standing before → after | Log |
| --- | --- | --- | --- | --- |
| All contacts | 22.15 ms | 25.92 ms | 30 vs. 26 → 27 vs. 23 | `%TEMP%/c6-lateopt-eae59a/godot.log` |
| Opposing contacts only | 13.31 ms | 16.87 ms | 29 vs. 22 → 29 vs. 11 | `%TEMP%/c6-oppos-605855/godot.log` |
| Allied contacts only | 17.36 ms | 19.76 ms | 22 vs. 26 → 18 vs. 25 | `%TEMP%/c6-allies-a903c2/godot.log` |

All three exited 0. To reproduce the two masked probes in scratch, insert `%TEMP%/c6-contact-categories.gd.txt` before the `freeze-sky` branch in the frame benchmark's scenario runner. Use the late fixed-step arguments below and add `--diagnostic=opponents-only` or `--diagnostic=allies-only`. The earlier floor diagnostic set streamed terrain collision layer to 0. The earlier actor diagnostic moved all units and wildlife to layer 2 after spawning and kept their world-only masks. Production retains the full collision masks.

### Retained changes

NPCs can reuse a stationary, dry ground contact when a native sweep confirmed the exact position, static support, and clearance. Movement, position changes, and a navigation revision wake the full sweep immediately. Staggered refreshes reconcile resting bodies within eight physics ticks. World bounds assign a new transform only when a position crosses the limits. Enemy acquisition checks cached faction hostility before the individual Arena protection rules. Human HP boxes billboard in the renderer and skip shadow submission. They retain their fills, colors, and first-person visibility behavior. The patch retains actor contacts and the 25 m animated weapon fidelity.

| Run | Median | p95 | Standing after sample | Log |
| --- | --- | --- | --- | --- |
| Fixed-step control | 30.73 ms | 34.24 ms | 26 vs. 25 | `%TEMP%/c6-stock-34e306/godot.log` |
| Fixed-step with stationary movement only | 29.37 ms | 32.84 ms | 27 vs. 24 | `%TEMP%/c6-rest-f514a1/godot.log` |
| Fixed-step retained candidate | 28.53 ms | 31.75 ms | 27 vs. 24 | `%TEMP%/c6-optfix-e9fc0d/godot.log` |
| Rendered control | 242.77 ms | 264.34 ms | 25 vs. 19 | `%TEMP%/cf-o5e-perf-ecbc4c/godot.log` |
| Rendered retained candidate | 229.94 ms | 259.87 ms | 25 vs. 19 | `%TEMP%/c6-optr-b9007c/godot.log` |

All runs exited 0 with the benchmark completion marker. The fixed-step comparison started sampling at 30 vs. 30 standing. The rendered comparison started at 30 vs. 27. At the first rendered sample the candidate still had distant colony nodes before simplification, with 107 unit nodes and 43 buildings versus the control's 67 and zero. Median shadow draws fell from 4,088 to 3,983 in the rendered pair. Median viewport GPU time was 11.60 ms on control and 11.62 ms on candidate. The candidate's first sampled rendered frame took 533.73 ms. Both runs exceeded 16.7 ms on all 100 frames. O5 remains open.

Two additional diagnostics kept rendering on and forced one 60 Hz physics tick per render frame. Both began and ended with 30 vs. 30 standing. With default sun shadows, median wall time was 56.15 ms and scene tick time was 33.08 ms. Disabling the sun's shadows reduced those medians to 49.91 ms and 32.17 ms. Every sampled frame exceeded 16.7 ms in both cases. The fixed render delta and shadow change isolate costs for diagnosis. Qualification uses the ordinary render loop and default lighting. Both exited 0 in `%TEMP%/c6-onetick-9397d4/godot.log` and `%TEMP%/c6-onenoshadow-2cedb4/godot.log`.

### Commands

Repeat each case in a fresh directory for both app-data variables. Use `$resolution = '1600x900'` and `$script = 'benchmark_campaign_frames'` for the performance cases.

```powershell
$qa = Join-Path $env:TEMP ('c6-' + (New-Guid).ToString().Substring(0,6))
New-Item -ItemType Directory -Path $qa -Force | Out-Null
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
& $env:GODOT_EXE --path . --rendering-method forward_plus --rendering-driver vulkan --resolution $resolution --disable-vsync @engineArgs --quit-after $frames --log-file "$qa/godot.log" --script "res://scripts/tools/$script.gd" -- "--height-dir=$tiles" "--out-dir=$qa" @gameArgs
$LASTEXITCODE
```

The fixed-step screening used `$frames = 950`, `$engineArgs = @('--fixed-fps','60')`, and `$gameArgs = @('--scenario=battle-30','--fixed-step','--warmup=90','--samples=450')`. The late diagnostics changed warm-up and sample counts to 360 and 240. The retained rendered run used `$frames = 500`, `$engineArgs = @('--max-fps','0')`, and `$gameArgs = @('--scenario=battle-30','--warmup=45','--samples=100')`.

The one-tick rendered diagnostics used `$frames = 600`, `$engineArgs = @('--fixed-fps','60')`, and `$gameArgs = @('--scenario=battle-30','--warmup=90','--samples=120')`. Add `--diagnostic=no-sun-shadows` for the second run.

### Gameplay checks

Each check used the same isolated launcher at 1280×720 with `$engineArgs = @('--fixed-fps','60')` and `$gameArgs = @()`. The health-bar captures show the existing colored fill and wound readouts in both camera modes.

| Script | Frame cap | Result |
| --- | --- | --- |
| `verify_combat_feedback` | 950 | Exit 0, 33 checks. Rendered close-ups and HUD captures alongside `%TEMP%/c6-hp-188c99/godot.log`. |
| `verify_npc_melee` | 950 | Exit 0, 22 checks. Actual posed hit, guard, truce, and retreat paths. `%TEMP%/c6-melee-fcc3bc/godot.log`. |
| `verify_warband_rally` | 6000 | Exit 0, 28 checks. Standing warriors resumed movement at the ford and rotated gate. Rally replacement, truce, and v5 load passed. `%TEMP%/c6-rally-ebf985/godot.log`. |
| `verify_overhaul_grounding` | 8500 | Exit 0, 20 checks. Live slope and hazard behavior, terrain collision and the AI route handoff passed. `%TEMP%/c6-ground-59753f/godot.log`. |

## O5 allied contact screen

The screen used checkpoint `6538047`, the same AMD host and Godot 4.3 Forward+ Vulkan, and the Crown Ridges 30-versus-30 case at seed `17394`. The warm-up let distant colonies simplify before sampling. The screen disabled the render loop. Qualification uses the normal rendered case. [Default rendered benchmark](#o5-crowded-battle-profile)

Run from the project root. Create a fresh directory per case.

```powershell
$qa = Join-Path $env:TEMP ('c6-' + (New-Guid).ToString().Substring(0,6))
New-Item -ItemType Directory -Path $qa -Force | Out-Null
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
& $env:GODOT_EXE --path . --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 --disable-vsync --fixed-fps 60 --quit-after 950 --log-file "$qa/godot.log" --script res://scripts/tools/benchmark_campaign_frames.gd -- "--height-dir=$tiles" "--out-dir=$qa" --scenario=battle-30 --fixed-step --warmup=360 --samples=240
$LASTEXITCODE
```

### Contact trace

The trace timed the native sweep and classified contacts afterward. NPC humans averaged 52.43 native sweeps and 11.85 ms per sample tick after the stationary fast path. Moving requests that reported a same-faction hit accounted for 32.57 sweeps and 9.13 ms. The 22.83 allied-contact sweeps that advanced at most 5 mm horizontally and 3 mm vertically accounted for 6.75 ms per tick. The grounded subset took 3.94 ms. Repeated, near-head-on input against a stable blocker accounted for only 0.57 ms. These categories are subsets of the same time. The probe and setup are in `%TEMP%/crowd-contact-probe.gd` and `%TEMP%/crowd-contact-probe.ps1`. Exit 0, `%TEMP%/c6-crowdprobe-34cb90/godot.log`.

Godot's grounded movement can repeat native motion tests for slides and floor snap. The native query resolves initial overlap before testing the requested travel. [Godot 4.3 character movement](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/scene/3d/physics/character_body_3d.cpp) · [Godot 4.3 motion test](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/servers/physics_3d/godot_space_3d.cpp)

### Paired motion queries

For 539 sampled live NPC motions, the probe ran `PhysicsServer3D.body_test_motion()` twice at the same transform and velocity. One query excluded same-faction NPC RIDs. The probe alternated query order, then normal movement ran with all contacts. The median cost of one query fell from 55 to 36 µs and its p95 fell from 82 to 66 µs. Excluding allies changed the first contact in 397 of 539 pairs. The median difference in returned travel was 92.42 mm across all pairs and the p95 was 126.24 mm. These figures cover one native query and do not represent the cost of a full character sweep or a frame. Probe source and launcher are `%TEMP%/crowd-motion-replay.gd` and `%TEMP%/crowd-motion-replay.ps1`. Exit 0, `%TEMP%/c6-crowdreplay-0a8b32/godot.log`.

### Fixed-step screens

The native settings variants changed NPC humans only. The chieftain kept his stock settings. The blocked-motion probe reused a native result for one tick when input and allied contact positions still matched, then ran a full native solve again. It reused 700 of the blocked motions over 240 sampled ticks. All rows completed with exit 0.

| Run | Scene tick median | p95 | Standing before → after | Log |
| --- | --- | --- | --- | --- |
| Control before | 22.02 ms | 23.90 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-crowdstock1-3a6de9/godot.log` |
| Skip following floor platforms | 22.07 ms | 24.31 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-platform-2e8110/godot.log` |
| Floor snap 0.18 m | 23.06 ms | 27.68 ms | 30 vs. 28 → 27 vs. 24 | `%TEMP%/c6-shortsnap-d4ba06/godot.log` |
| Disable floor blocking at a wall | 24.82 ms | 27.09 ms | 30 vs. 26 → 27 vs. 22 | `%TEMP%/c6-wallslide-17cf5c/godot.log` |
| Control after | 21.89 ms | 25.07 ms | 30 vs. 26 → 27 vs. 23 | `%TEMP%/c6-crowdstock2-6ad62e/godot.log` |
| Reuse one blocked tick | 21.48 ms | 23.60 ms | 30 vs. 26 → 27 vs. 23 | `%TEMP%/c6-reuse-f2ee49/godot.log` |
| Skip redundant facing transforms | 22.27 ms | 24.55 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-facing-ba819c/godot.log` |
| Collision margin 0.5 mm | 22.22 ms | 24.71 ms | 30 vs. 27 → 29 vs. 23 | `%TEMP%/c6-margin-a608c1/godot.log` |
| Reuse one blocked tick, repeat | 21.47 ms | 23.48 ms | 30 vs. 26 → 27 vs. 23 | `%TEMP%/c6-reuserepeat-b62e80/godot.log` |
| Control after repeat | 22.18 ms | 24.01 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-crowdstock3-a7698b/godot.log` |

The native settings runner is `%TEMP%/crowd-native-screen.ps1`. The other temporary source variants are `%TEMP%/crowd-reuse.py` and `%TEMP%/crowd-facing.py`. Apply each only for its screen and use its `restore` argument afterward. The margin screen set `safe_margin = 0.0005` when creating an NPC human's ground-motion helper.

The blocked-motion repeat again skipped 700 native solves. It saved 0.4–0.7 ms at median against the controls and still took 21.47 ms per scene tick with rendering off. The cache reused positions after up to 3 mm of native recovery and required tracking contact bodies between ticks. The temporary variants were restored. The next candidate should reduce the number of warrior approaches that drive into an occupied space while retaining capsule collision. Compare attack contact and movement with the fixed-step control before the full rendered recheck.

## O5 blocked melee approaches

Two temporary candidates extended the shared NPC melee approach in `engage_target()`. Each acted on a previous native movement of at most 5 mm in XZ and 3 mm in Y with an opposing allied slide contact. The yield paused for up to eight frames while the blocker remained ahead and within 0.80 m. The sidestep tried a point 0.72 m along the contact tangent and 0.16 m away from the blocker for up to 14 frames following a navigation clearance check. Both candidates kept native capsule collision, normal attack ranges, and the animated contact path.

At 1600×900 with Godot 4.3 Forward+ Vulkan, fresh isolated app data, fixed 60 Hz and rendering off, the 30-versus-30 case measured the 240 ticks after 360 warm-up ticks. The controls bracketed the candidates. All four runs exited 0 with active contact swings at both ends of sampling. Both controls logged the prior shader cache save diagnostic at startup.

| Run | Scene tick median | p95 | Standing before → after | Log |
| --- | --- | --- | --- | --- |
| Control before | 22.05 ms | 23.98 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-lane-control1-e10259/godot.log` |
| Yield | 21.43 ms | 26.07 ms | 30 vs. 26 → 26 vs. 23 | `%TEMP%/c6-lane-yield-817819/godot.log` |
| Sidestep | 24.62 ms | 26.96 ms | 30 vs. 27 → 28 vs. 23 | `%TEMP%/c6-lane-detour-d0dbde/godot.log` |
| Control after | 22.06 ms | 24.95 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-lane-control-f73cbe/godot.log` |

Yield lowered the fixed-step median by 0.62–0.63 ms and raised p95 by 1.11–2.09 ms. The sidestep raised both. Standing counts varied between candidates, which limits direct cost attribution. Both variants were restored after the screen.

The focused fixture issued Charge through `G` then `3` and through the HUD. A stationary friendly Forager was 0.79 m ahead of the Spearman with the target 4.4 m away. On the HUD case the fixture moved the blocker aside at tick 120 if the fighter was still approaching. The position, damage, and training XP came from normal movement and posed weapon contact. The first launch used a 0.70 m minimum gap assertion and failed at the control's normal 0.697 m separation. The rerun used a 0.68 m lower bound to allow native overlap recovery. Every variant recorded the same minimum separation and passed seven assertions with exit 0.

| Fixture | Standing ally, first hit | HUD with ally moved at tick 120, first hit | Log |
| --- | --- | --- | --- |
| Control | No hit in 240 ticks | Tick 173 | `%TEMP%/c6-lane-fixture-control-e30671/godot.log` |
| Yield | No hit in 240 ticks | Tick 173 | `%TEMP%/c6-lane-fixture-yield-7d9dd3/godot.log` |
| Sidestep | Tick 66 | Tick 66 | `%TEMP%/c6-lane-fixture-detour-a3c7db/godot.log` |

Reproduce from checkpoint `799dae1` using the [isolated battle command](#o5-allied-contact-screen) and the scratch script `%TEMP%/cf-o5-crowd-lane/candidate.py` with `yield` or `detour`. The scratch setup restores original bytes after each batch. Use the same command for the fixtures at 1280×720 with `res://scripts/tools/scratch_o5_lane_fixture.gd` and only the height and output directory game arguments. `%TEMP%/cf-o5-crowd-lane/fixture.ps1` builds that script from the existing melee verifier, runs all three versions, and removes the scratch script.

## O5 heightfield sampling

`height_at()` reads all three triangle vertices from the tile that owns the cell. Loading R16 tiles validates their duplicated east and south sample edges. The interpolation uses the same decoded values and operation order at interior, seam, and clamped boundary coordinates. [Heightfield sampler](../../scripts/core/overhaul_heightfield.gd)

The scratch comparison sampled 100,000 seeded positions and 7,225 positions around tile vertices and world edges. Every height matched the previous calculation exactly. Two passes per implementation used the same points with drawing disabled in Godot 4.3 Forward+ Vulkan. The old sampler took 205.53 and 205.06 ms. The tile-local sampler took 91.12 and 91.21 ms. The total sampled height matched in all four runs. Exit 0, `%TEMP%/c6-tile-parity-d4094f/godot.log`.

| Late fixed-step battle | Scene tick median | p95 | Standing before → after | Log |
| --- | --- | --- | --- | --- |
| Tile-local sampler 1 | 22.18 ms | 26.04 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-tile-sample1-003238/godot.log` |
| Tile-local sampler 2 | 22.16 ms | 25.41 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-tile-sample2-7cd454/godot.log` |
| Stock sampler | 21.78 ms | 23.91 ms | 30 vs. 26 → 27 vs. 23 | `%TEMP%/c6-tile-stock-9efae1/godot.log` |

The late battle used the [same isolated fixed-step command](#o5-allied-contact-screen) and all three runs exited 0. Each sampled the same node counts. Standing and active swings varied by a few fighters across runs. Both sampler runs logged the shader cache save diagnostic. The isolated height lookup takes about 56% less wall time. The full fixed-step battle shows no overall improvement.

The exact-compare scratch verifier is `%TEMP%/cf-o5-crowd-lane/height_parity.gd`. The setup in `%TEMP%/cf-o5-crowd-lane/parity.ps1` stages it as `res://scripts/tools/scratch_o5_height_parity.gd`, uses the same isolated fixed-step command at 1280×720 with the height and output directory arguments, and removes the scratch file.

The default rendered battle sampled 100 frames at 1600×900 with 100% render scale, 2× MSAA, and directional shadows. Median frame time was 231.33 ms and p95 was 252.08 ms. All 100 frames exceeded 16.7 ms. Sampled standing counts went from 29 vs. 26 to 25 vs. 20. This recheck used the normal render clock and timed a different stretch of the fight from the previous rendered run. Exit 0 with the shader cache save diagnostic, `%TEMP%/c6-tile-rendered-2adf4d/godot.log`. Add `"--out-dir=$qa"` after the height directory in the default rendered launch command. [Default rendered launch command](HANDOFF_PRE_O11.md#o5-battle-performance-recheck)

For each terrain check, use the [isolated fixed-step command](#o5-allied-contact-screen) at 1280×720, with the script and frame cap below. Keep the `--height-dir` and `--out-dir` arguments.

| Check script | Frame cap | Evidence |
| --- | ---: | --- |
| `res://scripts/tools/verify_overhaul_terrain.gd` | 4500 | 37 pass lines, including six rendered vantages and 216 collider rays across tile and world edges. Exit 0 with the shader cache save diagnostic, `%TEMP%/c6-tile-terrain-b077c8/godot.log`. |
| `res://scripts/tools/verify_overhaul_grounding.gd` | 60000 | 20 passes, including slope movement, camera/build clearance, mounted travel, lava damage, and AI route handoff. Exit 0 with the shader cache save diagnostic, `%TEMP%/c6-tile-grounding-retry-59095b/godot.log`. |

The initial grounding run used a frame cap of 8500. It exited 0 before any assertions or completion marker and reported resources in use at teardown. The higher cap let the retry finish. Initial log `%TEMP%/c6-tile-grounding-7eaac9/godot.log`.

## O5 wider melee approaches

Player melee warriors under Charge and AI melee warriors outside the Arena can check for an ally in the next 2.4 m when approaching a human target from 1.55–8 m away. If the direct route is occupied, they consider ground points 1.2 m to either side. They check navigation clearance and prefer the path with fewer nearby capsules and reserved destinations. Each fighter refreshes a chosen lane after 17–22 physics ticks, or sooner if the target changes, moves more than 1.2 m, or navigation changes. A fighter in weapon range uses the normal attack path. Native ground and capsule movement still run through the shared motion code. [Approach planner](../../scripts/entities/melee_approach.gd) · [Melee engagement](../../scripts/entities/unit_combat_ai.gd)

### Instrumented battle

Two copies of the prototype ran between two controls from checkpoint `4ca4eb8`. The same probe in both arms counted faction 0 and 1 warrior movements with more than 0.5 m/s requested horizontal speed, at most 5 mm horizontal and 3 mm vertical progress, and a native same-faction capsule contact. It also counted posed swings, weapon contacts, damaging contacts, and distinct attackers. The prototype applied lane planning to all player melee orders during the screen. The retained version limits player planning to Charge. The battle sets Charge for the player side and uses a live rival raiding group.

| Fixed-step run | Scene tick median | p95 | Standing before → after | Log |
| --- | --- | --- | --- | --- |
| Control 1 | 23.24 ms | 25.32 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-space-control1-c56a7b/godot.log` |
| Wider approach 1 | 21.88 ms | 24.67 ms | 30 vs. 28 → 28 vs. 23 | `%TEMP%/c6-space-lanes1-ec231d/godot.log` |
| Wider approach 2 | 21.82 ms | 24.94 ms | 30 vs. 28 → 28 vs. 23 | `%TEMP%/c6-space-lanes2-231adf/godot.log` |
| Control 2 | 23.32 ms | 26.56 ms | 30 vs. 26 → 27 vs. 24 | `%TEMP%/c6-space-control2-6b63ac/godot.log` |

| Window | Largely blocked allied movements | Posed weapon contacts | Damaging posed contacts (player / rival) | Distinct fighters with a posed contact |
| --- | --- | --- | --- | --- |
| Opening, 360 ticks | 7,333 → 5,263 | 116 → 122 | 65 / 43 → 79 / 31 | 22 → 26 |
| Sample, 240 ticks | 5,479 → 4,249 | 49 → 59 | 22 / 23 → 36 / 20 | 18 → 20 |

The counts repeated exactly within each arm. The sampled allied block count fell by 22.4%. Native character sweep time fell from 11.82 to 10.58–10.59 ms per tick. The Godot physics monitor measured 37.13–37.25 ms median on control and 40.42–42.07 ms on the candidate. These are instrumented runs. Differences in casualties, attacker participation, and the physics monitor limit attribution of scene tick changes to any single operation.

All four runs exited 0 with the benchmark completion marker. Both candidate logs include the shader cache save diagnostic. Run the [isolated fixed-step command](#o5-allied-contact-screen) with the same game arguments. On checkpoint `4ca4eb8`, the scratch launcher `%TEMP%/cf-c6-approaches-ef7163/run.ps1` stages the two variants and restores the original source. The same directory holds `candidate.py`, `trace.gd`, and `approach.gd`.

### Retained gameplay and rendered battle

The ordinary rendered runs used the default 1600×900 settings, 45 warm-up frames, and 100 sampled frames at the normal campaign clock. Each launched 30 per side and began sampling with 30 vs. 27 standing. Both exited 0 with the benchmark completion marker. All 100 frames in both cases exceeded 16.7 ms. The render timing stayed around 4.3 fps and p95 rose on the wider approach. Standing counts and engine timing diverged. The control logged one shader cache save diagnostic and the retained version logged 38. [Rendered command](HANDOFF_PRE_O11.md#o5-battle-performance-recheck)

| Default rendered run | Wall frame median | p95 | Standing after sample | Log |
| --- | ---: | ---: | --- | --- |
| Control | 233.55 ms | 254.79 ms | 25 vs. 19 | `%TEMP%/c6-space-render-control-383df4/godot.log` |
| Wider approach | 230.71 ms | 264.97 ms | 27 vs. 17 | `%TEMP%/c6-space-render-lanes-d6c7ee/godot.log` |

The rendered launch also passed `"--out-dir=$qa"` after the height directory. The retained code reran the fixed-step battle without the probe using the same fixed-step command. It sampled 29 vs. 27 to 28 vs. 21 standing at 22.93 ms scene tick median and 24.70 ms p95. Exit 0, `%TEMP%/c6-space-clean-fixed-87d6f4/godot.log`.

The live melee suite kept a Forager in front of a Spearman, confirmed the fighter began moving laterally before closing on the allied capsule, then measured posed damage and training XP. `G` then `3` hit on tick 61. The HUD Charge button hit on tick 60. The minimum horizontal separation was 0.840 m in both cases. The suite's 30 assertions also covered weapon and rank behavior, missed swings, Retreat, truce cancellation, and distant resolution. Exit 0 with the shader cache save diagnostic, `%TEMP%/c6-space-verify-melee-8670ec/godot.log`.

For live checks, use the isolated fixed-step launch at 1280×720. Keep `--height-dir` and `--out-dir` as the game arguments. Run `res://scripts/tools/verify_npc_melee.gd` with `--quit-after 2500`. Run `res://scripts/tools/verify_warband_rally.gd` with `--quit-after 12000`. The Rally suite passed 28 checks, including movement through the ford and rotated gate, holding a truce, and save/reload during a regroup. Exit 0, `%TEMP%/c6-space-rally-211f79/godot.log`.

## O5 engine frame breakdown

The frame benchmark can collect per-iteration timing from Godot's `EngineProfiler` with the opt-in `--engine-breakdown` argument. It sums the scene physics samples belonging to each finished iteration, then records time before the process phase outside those scene samples. It records the draw signal interval and the surrounding process work for the default renderer. A one-tick iteration also reports the physics time outside the scene sample directly. The first partial iteration is excluded. Physics and render measurements here use different scopes and clocks. For example, `TIME_PHYSICS_PROCESS` publishes the largest physics tick from a recent window. The viewport GPU interval can overlap CPU work. [Godot 4.3 main loop](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/main/main.cpp#L3746-L3864) · [Scene callbacks](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/scene/main/scene_tree.cpp#L450-L503) · [Draw signals](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/servers/rendering/rendering_server_default.cpp#L172-L186)

### Iteration costs

Godot 4.3 stable, Forward+ Vulkan, 1600×900, AMD Radeon Graphics, same Crown Ridges fixture at seed 17394. The one-tick diagnostics warmed up for 360 frames and sampled 240. The normal-clock diagnostic warmed up for 45 frames and sampled 100. The debugger makes existing script warnings visible and adds overhead. The logs carry the active fighter counts. The cases are useful for attribution, with differences in the sampled combat and rendering workload.

| Debugger case | Complete iterations | Physics ticks per frame | Main iteration median | Scene physics per frame | Outside scene before process | Process including draw | Draw signal interval | Log |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| One tick, rendering off | 239 | 1 | 32.92 ms | 26.46 ms | 3.55 ms | 1.64 ms | — | `%TEMP%/c6-parts-nodraw-bcedcd/godot.log` |
| One tick, rendering on | 239 | 1 | 45.52 ms | 29.33 ms | 4.69 ms | 11.63 ms | 8.95 ms | `%TEMP%/c6-parts-one-draw-111bb5/godot.log` |
| Normal clock, rendering on | 99 | 8 | 254.86 ms | 201.49 ms | 29.29 ms | 23.50 ms | 9.95 ms | `%TEMP%/c6-parts-default-profile-a7d33e/godot.log` |

All three exits were 0. The rows show separate medians of paired observations, so the displayed medians do not sum exactly. The confirmed physics-only remainder in each one-tick diagnostic was 3.54 ms with drawing off and 4.68 ms with drawing on. It includes work before and after the timed scene callbacks.

### Native server and GPU passes

A local debugger capture took 180 one-tick samples with drawing enabled after the 360-frame warm-up. It used the native `servers` and `visual` profilers, with temporary timing around `move_and_slide()` in the shared Crown Ridges ground-motion path. It captured 179 native 3D steps, 180 distinct visual profile frames, and 178 frames with the listed render pass markers. The 3D server reports its previous step phases at the next query flush. Script profiling and timestamp capture add overhead. Scene physics was 29.11 ms median and the physics remainder was 3.69 ms. The renderer's viewport GPU median was 12.52 ms. [Native physics profiler](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/servers/physics_3d/godot_physics_server_3d.cpp#L1535-L1579) · [Godot server and visual profilers](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/servers/debugger/servers_debugger.cpp#L264-L365)

| Cost | Median | p95 |
| --- | ---: | ---: |
| Shared ground motion `move_and_slide()` inside scene physics | 13.07 ms | 14.36 ms |
| 3D server step phases and query flush | 0.38 ms | 0.54 ms |
| GPU opaque pass | 4.02 ms | 4.95 ms |
| GPU shadows | 2.21 ms | 2.60 ms |
| GPU resolve | 1.22 ms | 1.30 ms |
| GPU canvas | 0.91 ms | 1.41 ms |

The native server total includes force integration, island generation, constraint setup and solving, velocity integration, and query flushing. The shared ground-motion helper issued a median of 78 native calls per frame. The renderer's largest CPU marker intervals were Prepare Render Frame (1.54 ms median) and Render Shadows (1.37 ms median). The draw signal interval is a CPU wall interval and can include submission and waits. Prioritize character movement and the rest of the per-unit work inside scene callbacks.

### Default qualification recheck

Without the debugger or the profile switch, the same gameplay code measured 235.90 ms median and 280.88 ms p95 before the tooling change and 221.04 ms median and 245.68 ms p95 afterward. The runs sampled different standing counts and shader-cache activity. The change only adds diagnostic tooling, so the difference does not establish a runtime speedup. Every sampled frame exceeded 16.7 ms in both runs. Both exited 0. Logs `%TEMP%/c6-parts-default-before-be3bb8/godot.log` and `%TEMP%/c6-parts-default-final-865213/godot.log`.

### Reproduce

Run from the project root with a fresh directory for each launch.

```powershell
$qa = Join-Path $env:TEMP ('c6-' + (New-Guid).ToString().Substring(0,6))
New-Item -ItemType Directory -Path $qa | Out-Null
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
& $env:GODOT_EXE --path . --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 --disable-vsync @engineArgs --quit-after $frameCap --log-file "$qa/godot.log" --script res://scripts/tools/benchmark_campaign_frames.gd -- "--height-dir=$tiles" "--out-dir=$qa" @gameArgs
$LASTEXITCODE
```

- Both one-tick cases used `$engineArgs = @('--debug','--skip-breakpoints','--fixed-fps','60')`, `$frameCap = 950`, and `$gameArgs = @('--scenario=battle-30','--warmup=360','--samples=240','--engine-breakdown')`. The no-draw case adds `--fixed-step` to game arguments. The recorded draw launch also passed `--gpu-profile` as printed by this Godot build's help. The argument parser recognizes `--profile-gpu`, so the recorded capture here has no GPU pass lines. Use the native visual capture for per-pass timings. [Godot 4.3 argument parser](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/main/main.cpp#L1572-L1578)
- The normal-clock debugger case used `$engineArgs = @('--debug','--skip-breakpoints','--max-fps','0')`, `$frameCap = 500`, and `$gameArgs = @('--scenario=battle-30','--warmup=45','--samples=100','--engine-breakdown')`.
- The two unprofiled qualification runs used the same normal-render arguments with the debugger flags and `--engine-breakdown` omitted.
- The native diagnostic used `%TEMP%/cf-c6-engine-3af840/native_patch.py` and `native.py`. The patch stages and restores the temporary probes. The runner binds its own loopback debugger collector and launches Godot with fresh isolated app data. Exit 0. The exact command array is in `%TEMP%/c6-parts-native-739788/argv.json`. That folder holds `godot.log`, `native-frames.json`, and `visual-frames.json`.
- Omitting the debugger while requesting the profile exits 1 with a setup error. Log `%TEMP%/c6-parts-missing-debug-1706e5/godot.log`. The first development pilot exited 1 at the duplicate profiler-name check. Log `%TEMP%/c6-parts-pilot-e07951/godot.log`.

## O5 terrain collider sweep cost

Crown Ridges now gives each streamed collision chunk to GodotPhysics3D as a static concave triangle mesh. It uses the same 2 m samples, diagonal, winding, uniform scale, and shared chunk edges as the heightfield. The collision worker builds the face data. The streamer installs the static body and shape on the existing world collision layer. Characters still call the native capsule movement code. The triangle hierarchy reduces the number of terrain faces considered for short sweeps. [Collider data](../../scripts/core/overhaul_terrain_mesh.gd) · [Chunk installation](../../scripts/core/overhaul_chunked_terrain.gd) · [GodotPhysics3D shape culling](https://raw.githubusercontent.com/godotengine/godot/77dcf97d8/servers/physics_3d/godot_shape_3d.cpp#L1334-L1399)

### Active 30-versus-30 battle

Control `8653fb0` and the triangle-mesh candidate ran in Godot 4.3 Forward+ Vulkan on the AMD host. Use the [isolated fixed-step command](#o5-allied-contact-screen) at 1600×900 with a 950-frame cap, 360 warm-up ticks, and 240 measured ticks. The same scratch instrumentation measured every native `move_and_slide()` in the Crown Ridges ground-motion helper during sampling. Both implementations kept collision layers, character capsules, and weapon contact. Two controls bracketed the two candidate launches. All four exited 0.

| Run | Sweep median / p95 per tick | Scene tick median / p95 | Median sweeps per tick | Standing before → after | Log |
| --- | --- | --- | ---: | --- | --- |
| Heightmap 1 | 13.97 / 15.39 ms | 24.58 / 27.05 ms | 78 | 30 vs. 27 → 29 vs. 23 | `%TEMP%/c6-shape-control1-49e3ae/godot.log` |
| Triangle mesh 1 | 8.38 / 8.97 ms | 18.78 / 20.93 ms | 78 | 29 vs. 28 → 29 vs. 24 | `%TEMP%/c6-shape-trimesh1-97f369/godot.log` |
| Triangle mesh 2 | 8.35 / 9.20 ms | 18.87 / 21.55 ms | 76 | 30 vs. 27 → 29 vs. 19 | `%TEMP%/c6-shape-trimesh2-56fe80/godot.log` |
| Heightmap 2 | 11.68 / 13.03 ms | 22.41 / 26.70 ms | 78 | 29 vs. 28 → 29 vs. 22 | `%TEMP%/c6-shape-control2-aab78f/godot.log` |

The median sweep cost fell by 3.30–5.62 ms. The scene was still above the 16.7 ms frame budget before drawing. Standing and swing counts varied. The candidate's maximum streamed collision commit time rose from 0.16 ms to 1.81–2.25 ms. The streamer reported 25 loaded colliders in each case. On a scratch copy of `8653fb0`, `%TEMP%/cf-c6-ground-70a980/compare.ps1` runs the four launches with `triangles.py` and restores source.

### Shape comparison and terrain

The scratch verifier put the two representations of the same terrain in separate physics spaces and sent the same rays and capsule motions to both. It used 400 pairs each at the battle seam, world edge, Forest Ford, and Ridge Pass. All 1,600 vertical rays reported the same heights. The measured median native test cost was 20 to 14 µs at the battle seam, 19 to 13 µs at the world edge, 19 to 14 µs at Forest Ford, and 36 to 18 µs at Ridge Pass.

One Ridge Pass capsule motion differed by 69.84 mm in returned travel. The old query reported a walkable ground normal with a 0.904 upward component and returned part of the horizontal step. The mesh query advanced farther. Both recovered about 29 mm vertically. The other 1,599 pairs stayed within 5 mm. The retained collider passed the full 192 m Ridge crossing in 32.07 s with zero off-floor ticks, the 108 m Forest crossing in 18.07 s, and all 216 rendered collider rays.

To reproduce the pairs, copy `%TEMP%/cf-c6-ground-70a980/verify_shape_pairs.gd` to `scripts/tools/scratch_shape_pairs.gd` in a scratch copy of `8653fb0`. Use the isolated launcher at 1600×900 with `--fixed-fps 60 --quit-after 1200`, the scratch script, and the height and output-directory arguments only. The verifier disables rendering. Both captures exited 0. The second records the differing contact with the exact origin and motion. Logs `%TEMP%/c6-shape-pairs-03fd99/godot.log` and `%TEMP%/c6-shape-pairs-detail-c6c08c/godot.log`.

The live verifiers use the [isolated fixed-step launcher](#o5-allied-contact-screen) at 1280×720 with the height and output-directory arguments. Append the listed arguments and use the corresponding script and frame cap. All four exited 0. The terrain walk logged the shader-cache save diagnostic.

| Script | Frame cap | Extra game arguments | Result |
| --- | ---: | --- | --- |
| `verify_overhaul_terrain.gd` | 12000 | `--walk` | 39 passes including the Forest and Ridge crossings and 216 collider rays. `%TEMP%/c6-shape-terrain-6dfa53/godot.log`. |
| `verify_npc_melee.gd` | 2500 | — | 30 passes including both Charge inputs, capsule separation, posed hits, guard and parry, and truce cancellation. `%TEMP%/c6-shape-melee-0f89ec/godot.log`. |
| `verify_warband_rally.gd` | 12000 | — | 28 passes including the ford, rotated gate, and v5 Rally reload. `%TEMP%/c6-shape-rally-3a9c8d/godot.log`. |
| `verify_overhaul_grounding.gd` | 60000 | — | 20 passes including POV, placement, mounted travel, lava, and AI route handoff. `%TEMP%/c6-shape-grounding-676529/godot.log`. |

The 8,357 m streaming sweep ran at 60 m/s with zero uncovered frames and zero hitches over 50 ms. It measured 9.23 ms median, 11.50 ms p95 and 19.20 ms maximum across 14,982 frames. Maximum collision commit work in a stream call was 4.30 ms and the streamer installed 1,006 chunks. Use the isolated launch at 1600×900 with `--max-fps 0 --quit-after 30000 --script res://scripts/tools/verify_overhaul_terrain.gd` and the height and output directory arguments plus `--travel`. This is the terrain-only sweep. Exit 0, `%TEMP%/c6-shape-travel-f11cba/godot.log`.

### Default rendered battle

Both runs used the ordinary campaign clock, 1600×900, 100% render scale, 2× MSAA and sun shadows. They launched 30 per side and sampled 100 frames after a 45-frame warm-up. Standing counts and shader-cache activity differed between launches. Both logged the shader-cache save diagnostic and exited 0. Use the [default rendered launch command](HANDOFF_PRE_O11.md#o5-battle-performance-recheck) with `"--out-dir=$qa"` after the height directory argument.

| Run | Wall median / p95 | Scene tick median / p95 | Standing before → after | Log |
| --- | --- | --- | --- | --- |
| Heightmap | 226.46 / 256.18 ms | 21.27 / 26.03 ms | 30 vs. 26 → 28 vs. 13 | `%TEMP%/c6-shape-render-control-5a80e5/godot.log` |
| Triangle mesh | 204.58 / 227.75 ms | 19.00 / 22.73 ms | 29 vs. 27 → 27 vs. 15 | `%TEMP%/c6-shape-render-final-95d9ac/godot.log` |

All 100 frames exceeded 16.7 ms in both cases before the C6 optimization pass.

The retained collider also passed the [one-tick rendered frame breakdown](#o5-engine-frame-breakdown) using `--debug --skip-breakpoints --fixed-fps 60 --quit-after 950` and `--scenario=battle-30 --warmup=360 --samples=240 --engine-breakdown`. Across 239 complete iterations, the median scene cost was 24.68 ms, the remaining physics time was 3.87 ms, and the draw signal interval was 8.67 ms. The earlier heightmap run in the same mode measured 29.33, 4.68, and 8.95 ms respectively. Exit 0 with the debugger's script warnings and shader-cache diagnostic, `%TEMP%/c6-shape-engine-final-cce2fd/godot.log`.

## O5 C6 60 fps battle qualification

To bring the 30-versus-30 rendered frame time below 16.7 ms without breaking posed melee contact, wider Charge approaches, wound masks, terrain grounding, or save v5 compatibility, the follow-up pass combined scene, shader, navigation, and simulation optimizations across the hot frame path:

- **Skinned rig draw consolidation and pose bounds:** Cached per-variant surface merging into vertex-colored buckets in [skinned_tribesman_trial.gd](../../scripts/entities/skinned_tribesman_trial.gd) and [crag_born_trial.gd](../../scripts/entities/crag_born_trial.gd) (preserving `stone_tier_surface` and `has_faction_trim` metadata plus pre-baked rest `CUSTOM0` wound coordinates in [wound_visuals.gd](../../scripts/entities/wound_visuals.gd)), guarded wound bone transforms when `wound_count == 0` in [psx_unit_skinned.gdshader](../../scripts/shaders/psx_unit_skinned.gdshader), disabled shadow casting on unit gear attachments, and added fast local bone/sphere bounds checks ahead of `affine_inverse()` in `resolve_body_contact()`.
- **Post-process and shadow budget:** Replaced per-fragment 4×4 matrix branching and `pow` with a flat Bayer LUT and `sqrt` blend in [psx_diablo_post.gdshader](../../scripts/shaders/psx_diablo_post.gdshader); switched directional shadows to `2048` 2-split `70 m` (`fade_start = 0.78`, `soft_shadow_filter_quality = 1`), disabled glow, culled distant trees (`380 m`) and flint/berry nodes (`180 m`), and disabled shadow casting on terrain chunks, flint/berry nodes, reeds, and daytime leader lights across [project.godot](../../project.godot), [world_generator.gd](../../scripts/systems/world_generator.gd), [world_mesh_builder.gd](../../scripts/core/world_mesh_builder.gd), [overhaul_chunked_terrain.gd](../../scripts/core/overhaul_chunked_terrain.gd), and [player_controller.gd](../../scripts/entities/player_controller.gd).
- **Open-ground kinematic NPC motion and 4 m spatial index:** Added a 4 m unit spatial grid and zero-allocation separation in [spatial_index.gd](../../scripts/core/spatial_index.gd), an open-ground kinematic step (`move_open_ground_npc()`) with cached height/cell hazard flags and throttled wall rays in [overhaul_ground_motion.gd](../../scripts/core/overhaul_ground_motion.gd) and [overhaul_walkability.gd](../../scripts/core/overhaul_walkability.gd), and safe fallback to `move_and_slide()` whenever terrain hazards, buildings, blocks, or wall hits require physics sweep resolution.
- **Simulation cadence and VFX bounds:** Staggered non-contact NPC updates (`30 Hz` active / `20 Hz` idle cooldown, excluding `is_out_of_commission()`, player/arena fighters, mounted units, active melee contact windows, and knockback) in [human_unit.gd](../../scripts/entities/human_unit.gd); throttled distant non-hazard wildlife idle to `10 Hz` in [wildlife_entity.gd](../../scripts/entities/wildlife_entity.gd); moved distant colony capture startup delay to `0.4 s` in [colony_simulation.gd](../../scripts/core/colony_simulation.gd); hoisted combat/melee windup checks in [npc_melee_swing.gd](../../scripts/entities/npc_melee_swing.gd), [melee_approach.gd](../../scripts/entities/melee_approach.gd), and [unit_combat_ai.gd](../../scripts/entities/unit_combat_ai.gd); and shared/capped combat popups (`12`) and slash arcs (`10`) in [combat_vfx.gd](../../scripts/core/combat_vfx.gd).

Both final unprofiled 1600×900 default Forward+ Vulkan runs (AMD Radeon Graphics, `--disable-vsync --max-fps 0 --quit-after 500`, `--scenario=battle-30 --warmup=45 --samples=100`, isolated app data and `--height-dir=%TEMP%/cf-o4b-tiles`) ran after all runtime edits and cleared the 16.7 ms (60 fps) median gate:

| Run | Wall median / p95 | Scene physics median | Viewport GPU median | Render CPU median | Draw calls median | Budget > 16.7 ms | Standing / active swings after | Log |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- | --- |
| Final `battle-30` #1 | 15.869 / 29.722 ms | 7.431 ms | 8.115 ms | 2.131 ms | 1427 | 43 / 100 | `[30, 30]` / `[10, 4]` | `%TEMP%/c6-final-bench-01/godot.log` |
| Final `battle-30` #2 | 14.919 / 19.988 ms | 7.119 ms | 7.675 ms | 2.055 ms | 1427 | 23 / 100 | `[30, 30]` / `[6, 7]` | `%TEMP%/c6-final-bench-02/godot.log` |

Both runs exited `0`, eliminated the multi-tick physics cascade, and passed alongside the full O5 exit verification sweep. See [O5 exit verification](HANDOFF_PRE_O11.md#o5-exit-verification).

## O10 W30 frame budget

**W30 passes for travel. Settlement and battle miss it, and the owner accepted both misses as an exception on 30 November 2026.** Matched runs compared the clean `84a8a28` worktree with `codex/o10-candidate-b` (`e085871`) and then the settlement optimization branch `codex/o10-settlement` (`0fe48c9`, in `C:\Users\Typhoon v1\Desktop\christ-fallow-o10-st`) at 1600×900 default Forward+ Vulkan settings on the AMD 5700U host, uncapped. [Fixes, attribution, commands and run folders](pre-v1/HANDOFF_O11_O18.md#o10-w30-profiling-and-fixes)

| Case | `84a8a28` wall median | `e085871` wall median | Final `0fe48c9` (`stl-final4..6`) | Final run p95 / max | Draw calls (`84a8a28` → `e085871` → `0fe48c9`) |
| --- | --- | --- | --- | --- | --- |
| Grown settlement (112 units, 18 blds) | 98.4, 90.1 ms | 58.5, 42.8, 47.3 ms (`stl-base1..3`) | **27.3, 33.2, 33.3 ms** (tick `9.7–10.7 ms`) | 33.5–51.3 / 40.5–84.6 ms | 6,228 → 2,485 → **2,210–2,247** |
| Battle, 30 versus 30 | 25.5, 23.5 ms | 17.8 ms (`w4-bt`) | **17.4 ms** (tick `7.38 ms`, GPU `9.91 ms`) | 30.8 / 78.1 ms | 5,593 → 1,977 → **1,859** |
| Travel, 20,000 samples | 10.9 ms, 3–4 hitches > 50 ms, max 75–105 ms | 11.3 ms, 0 hitches (`w4-tr`) | **10.6 ms**, `0` hitches > 50 ms (`stl-final4-tr`) | 15.2 / 35.4 ms | — → — → **961** |

- **Settlement attribution (`codex/o10-settlement`, `0fe48c9`, before the merge).** Attribution separated GPU/frame-sync wait (`viewport GPU` `12.6–13.6 ms` at 1600×900; amortized GDScript `_process`+`_draw` only `1.88 ms/frame`, led by `MinimapWidget._draw` `5.01 ms/call` every 6th frame) from the deterministic `11.99 ms` physics tick (`10.26 ms` active humans, `1.29 ms` fallback `move_and_slide()` on only `7.5` calls/tick due to `_near_building_collider` + `_force_full_tick`). Four kept commits (`8f3f624` zero-alloc `SpatialIndex` queries, `b951741` batched radar dot `triangle_array` & cave cache, `3063739` analytical cylinder/OBB building clearance, `0fe48c9` hostile-only unit scan & cached civilian wildlife threat & zero-alloc routine lookups) cut settlement wall median by `~37%` (`49.5 → 31.3 ms` mean, p95 `82.9 → 44.7 ms`, draws `2,485 → 2,224`, SIM `1.00×`) while passing 20/20 gameplay verifiers (`stl-rg2`). Three trials were reverted: Trial 1 (`skinned_tribesman_trial.gd`, `-0.08 ms/tick`, within noise), Trial 5 (`wildlife_entity.gd` early distant-idle gate, `-0.18 ms/tick` / `-0.08 ms` wall, within noise), and Trial 7 (`human_unit.gd` peaceful AI stride + prey cache: `-0.34 ms/tick` / `-2.39 ms` wall in A/B, but shifted `verify_distant_colonies.gd` Faction 2 parity `gain_diff` from `0.084` to `0.280`). The settlement agent estimates that reaching `16.7 ms` on this host would need physics below about 4–5 ms (lower simulation rate with smoothed visuals or GDExtension/C# hot loops) plus GPU/draw savings below the measured `12.6–13.6 ms` GPU time. The merged build measures 29.0, 31.1 and 29.0 ms in settlement and 18.0, 17.9 and 17.5 ms in battle ([merged build](HANDOFF_PRE_O11.md#merged-build)). See [O10 W30 settlement pass](HANDOFF_PRE_O11.md#o10-w30-settlement-pass-codexo10-settlement).

The final runs (`w4-*`) used the code as committed. Those runs passed W30 for travel and missed it for settlement and battle. From `w4-tr` on, the travel case leaves out the frames that settle each benchmark route change. [Travel hitches](HANDOFF_PRE_O11.md#travel-hitches)

- **Draw calls.** Batching the Valley Radar strokes removed most of the draw calls added in O6.
- **Process time.** Building templates, rig caches, typed building lists and throttled HUD scans cut settlement process time from 19.0 to about 15 ms.
- **Pipeline compiles.** A four-frame pipeline warm-up behind the loading screen moves Vulkan pipeline compiles off the first frames of play. It reuses the live meshes and materials, so it adds no GPU buffers during a reload.
- **Battle against O5.** Battle is slower than O5's 15.0 ms because of the O9 building trees and approved regional dressing. The dressing adds about 2 ms of GPU time.
- **Settlement.** Frames still run two or three physics ticks of about 12 ms each.
- **Physics step cap.** A trial cap of 2 or 3 steps per frame left two to four travel hitches over 50 ms and slowed the grown settlement to 77% speed at a cap of 2. The engine default of 8 is kept. [Cap trial](HANDOFF_PRE_O11.md#remaining-misses)
- **Travel.** Profiling found three causes, and each now has a fix. The terrain streamer sorted its whole request queue after each benchmark route change, so it now picks chunks in one scan. The Valley Radar traced each 500 m hatch tile on the frame it came into view, so the next ring is now traced on worker threads. A rival colony could also be given a second leader during a staged capture, and that is fixed too. The final travel run's worst frame is 35.7 ms.

## Next queued slice

Phase 10B is complete. See the engineering handoff for the current overhaul task. [Resume development](../HANDOFF.md#resume-development)

## Regression verification

Use the [roadmap PowerShell launcher and isolation setup](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell). Run at 1280×720 with `--fixed-fps 60` and a fresh scratch directory for each command. The recorded suite checks use the normal source project with Forward+. For save, navigation, expanded valley, and diplomacy assertions, add `--disable-render-loop` if only the gameplay assertions are needed.

The historical Intel runs below returned exit code 0 with explicit pass markers, including `PASS action Quit` for the UI suite and `CRAG-BORN PILOT PASSED` for the rig. Godot reported startup shader cache initialization errors in that environment. Script, parse, and shader compilation checks remained clear. The legacy expanded benchmark completed with 40/40 ford routes and a 0.081 ms median route query. Use the per-tick and rendered timings above for the stress comparison. [Current verification status](pre-v1/HANDOFF_O11_O18.md#2-verified-baseline)

| Suite | Gameplay path |
| --- | --- |
| `verify_campaign_ui.gd` | Title → New Game, F6 and Guard button on a live warrior, Hold and Follow, pause, F9/F10, map, cold load, conquest, Settings, and Quit. Inspected the dawn and night captures. |
| `verify_campaign_save.gd` | v1–v4 restoration, invalid save isolation, warm and cold campaign load paths, combat and pause checks. |
| `verify_phase1_nav.gd` and `verify_expanded_valley.gd` | Index parity, blocked and reopened routes, ford crossings, distant hauling and construction, raid movement, and classic layout recovery. |
| `verify_opening_tutorial.gd` | E recruitment and harvest, B Campfire and Sleeping Hut, C role assignment, combat, skip, and reload. |
| `verify_diplomacy_leaders.gd` | E negotiation and Peace, cached target rejection, gifts, alliances, raid and strike protection, tribute, and succession/conquest reload. |
| `verify_farming_taming.gd` | C Fields & Herds, crops and hauling, E taming/riding/dismounting, rider saves and Continue. Default, `--procedural-roster`, and `--skinned-tribesman-trial` variants. |
| `verify_crag_born.gd` | Imported locomotion, work, attacks, hit flashes, wounds and death. |
