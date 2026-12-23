# Campaign performance review

## Diagnosing combat spikes

Use `-Realtime` and add `--trace-hitches` to a Custom Battle cap or the first-person melee benchmark. For example, pass `-CaseArgs @('--scenario=chieftain-melee','--k1j','--samples=1500','--trace-hitches')`. Keep the default 45-frame warm-up. Repeat the 180-frame benchmark without tracing to check overhead. A 180-frame run may end before the first casualty.

The optional trace buffers lines until sampling ends. Each line covers a wall interval over 16.67 ms, a compilation counter change or the appearance of a blood pool or wound indicator. Times are measured from the previous post-draw signal to process start (including physics and scheduling), then to pre-draw, then to post-draw. The draw interval is CPU wall time and can include driver waits. Compilation deltas and selected scene additions indicate correlation. Compare against a fresh run with the relevant warm-up changed before attributing a stall. The rolling physics monitor can report nonzero time on a frame with zero ticks. See the [Linux comparison](reviews/PERFORMANCE_SPIKES.md).

## Reproduce the measurements

Use `%TEMP%\cfo10w30\run-case.ps1` from the active project. It serializes Godot 4.8 Forward+ Vulkan runs with the shared GPU lock and isolates both application data variables. Use unique case IDs so the launcher preserves each run. For matched comparisons, alternate run order and use the same hardware, renderer, seed, terrain, dimensions, settings, warm-up, sample count and instrumentation. Use `-Realtime` for uncapped wall-frame results and `--fixed-step` in the fixed-FPS launch for scene-tick comparisons.

```powershell
$runner = "$env:TEMP\cfo10w30\run-case.ps1"
$project = "C:\Users\Typhoon v1\Desktop\christ-fallow"
$script = 'res://scripts/tools/benchmark_campaign_frames.gd'
& $runner -Id w30-settlement -Project $project -QuitFrames 60000 -Script $script -Realtime -CaseArgs @('--scenario=settlement', '--warmup=45', '--samples=180')
& $runner -Id w30-battle -Project $project -QuitFrames 60000 -Script $script -Realtime -CaseArgs @('--scenario=battle-30', '--warmup=45', '--samples=300')
& $runner -Id w30-travel -Project $project -QuitFrames 60000 -Script $script -Realtime -CaseArgs @('--scenario=travel', '--warmup=45', '--samples=20000', '--travel-speed=24')
& $runner -Id w30-settlement-fixed -Project $project -QuitFrames 60000 -Script $script -CaseArgs @('--scenario=settlement', '--warmup=45', '--samples=180', '--fixed-step')
```

Use defaults at 1600×900 for W30 and report wall median, p95 and max, draw calls, physics tick and viewport GPU times, and `SIM RATE`. Require `CAMPAIGN FRAME BENCHMARK COMPLETE` in `console.log` and exit `0`. For the CPU/renderer split, add `-GodotExtra @('--debug')` and `--engine-breakdown` to the case arguments. Keep debug and release series comparable within their own runs. Travel reports position and region for frames over 50 ms, detailed timing over 40 ms, and `TRAVEL JOIN` for route-change settling frames outside the sample. [Benchmark script](../scripts/tools/benchmark_campaign_frames.gd) · [Historical Phase 10B launcher](archive/pre-v1/PERFORMANCE_HANDOVER.md#benchmark-commands)

## O10 W30 frame budget

**W30 passes for travel. Settlement and battle miss it, and the owner accepted both misses as an exception on 30 November 2026.** Matched runs compared the clean `84a8a28` worktree with `codex/o10-candidate-b` (`e085871`) and then the settlement optimization branch `codex/o10-settlement` (`0fe48c9`, in `C:\Users\Typhoon v1\Desktop\christ-fallow-o10-st`) at 1600×900 default Forward+ Vulkan settings on the AMD 5700U host, uncapped. [Fixes, attribution, commands and run folders](archive/pre-v1/HANDOFF_O11_O18.md#o10-w30-profiling-and-fixes)

| Case | `84a8a28` wall median | `e085871` wall median | Final `0fe48c9` (`stl-final4..6`) | Final run p95 / max | Draw calls (`84a8a28` → `e085871` → `0fe48c9`) |
| --- | --- | --- | --- | --- | --- |
| Grown settlement (112 units, 18 blds) | 98.4, 90.1 ms | 58.5, 42.8, 47.3 ms (`stl-base1..3`) | **27.3, 33.2, 33.3 ms** (tick `9.7–10.7 ms`) | 33.5–51.3 / 40.5–84.6 ms | 6,228 → 2,485 → **2,210–2,247** |
| Battle, 30 versus 30 | 25.5, 23.5 ms | 17.8 ms (`w4-bt`) | **17.4 ms** (tick `7.38 ms`, GPU `9.91 ms`) | 30.8 / 78.1 ms | 5,593 → 1,977 → **1,859** |
| Travel, 20,000 samples | 10.9 ms, 3–4 hitches > 50 ms, max 75–105 ms | 11.3 ms, 0 hitches (`w4-tr`) | **10.6 ms**, `0` hitches > 50 ms (`stl-final4-tr`) | 15.2 / 35.4 ms | — → — → **961** |

- **Settlement attribution (`codex/o10-settlement`, `0fe48c9`, before the merge).** Attribution separated GPU/frame-sync wait (`viewport GPU` `12.6–13.6 ms` at 1600×900; amortized GDScript `_process`+`_draw` only `1.88 ms/frame`, led by `MinimapWidget._draw` `5.01 ms/call` every 6th frame) from the deterministic `11.99 ms` physics tick (`10.26 ms` active humans, `1.29 ms` fallback `move_and_slide()` on only `7.5` calls/tick due to `_near_building_collider` + `_force_full_tick`). Four kept commits (`8f3f624` zero-alloc `SpatialIndex` queries, `b951741` batched radar dot `triangle_array` & cave cache, `3063739` analytical cylinder/OBB building clearance, `0fe48c9` hostile-only unit scan & cached civilian wildlife threat & zero-alloc routine lookups) cut settlement wall median by `~37%` (`49.5 → 31.3 ms` mean, p95 `82.9 → 44.7 ms`, draws `2,485 → 2,224`, SIM `1.00×`) while passing 20/20 gameplay verifiers (`stl-rg2`). Three trials were reverted: Trial 1 (`skinned_tribesman_trial.gd`, `-0.08 ms/tick`, within noise), Trial 5 (`wildlife_entity.gd` early distant-idle gate, `-0.18 ms/tick` / `-0.08 ms` wall, within noise), and Trial 7 (`human_unit.gd` peaceful AI stride + prey cache: `-0.34 ms/tick` / `-2.39 ms` wall in A/B, but shifted `verify_distant_colonies.gd` Faction 2 parity `gain_diff` from `0.084` to `0.280`). The settlement agent estimates that reaching `16.7 ms` on this host would need physics below about 4–5 ms (lower simulation rate with smoothed visuals or GDExtension/C# hot loops) plus GPU/draw savings below the measured `12.6–13.6 ms` GPU time. The merged build measures 29.0, 31.1 and 29.0 ms in settlement and 18.0, 17.9 and 17.5 ms in battle ([merged build](archive/HANDOFF_PRE_O11.md#merged-build)). See [O10 W30 settlement pass](archive/HANDOFF_PRE_O11.md#o10-w30-settlement-pass-codexo10-settlement).

The final runs (`w4-*`) used the code as committed. Those runs passed W30 for travel and missed it for settlement and battle. From `w4-tr` on, the travel case leaves out the frames that settle each benchmark route change. [Travel hitches](archive/HANDOFF_PRE_O11.md#travel-hitches)

- **Draw calls.** Batching the Valley Radar strokes removed most of the draw calls added in O6.
- **Process time.** Building templates, rig caches, typed building lists and throttled HUD scans cut settlement process time from 19.0 to about 15 ms.
- **Pipeline compiles.** A four-frame pipeline warm-up behind the loading screen moves Vulkan pipeline compiles off the first frames of play. It reuses the live meshes and materials, so it adds no GPU buffers during a reload.
- **Battle against O5.** Battle is slower than O5's 15.0 ms because of the O9 building trees and approved regional dressing. The dressing adds about 2 ms of GPU time.
- **Settlement.** Frames still run two or three physics ticks of about 12 ms each.
- **Physics step cap.** A trial cap of 2 or 3 steps per frame left two to four travel hitches over 50 ms and slowed the grown settlement to 77% speed at a cap of 2. The engine default of 8 is kept. [Cap trial](archive/HANDOFF_PRE_O11.md#remaining-misses)
- **Travel.** Profiling found three causes, and each now has a fix. The terrain streamer sorted its whole request queue after each benchmark route change, so it now picks chunks in one scan. The Valley Radar traced each 500 m hatch tile on the frame it came into view, so the next ring is now traced on worker threads. A rival colony could also be given a second leader during a staged capture, and that is fixed too. The final travel run's worst frame is 35.7 ms.

### Merged build

The merge of `codex/o10-settlement` takes its spatial index, ground motion and routine changes. The radar keeps the `cb5f01d` MultiMesh dots, which matched the old radar pixel for pixel, and takes the cave cache with a rescan on a layout change, count change or freed cave. The octagon and quad batching in `b951741` was left out because it changes how the radar looks.

| Case | Runs | Wall median | Other |
| --- | --- | --- | --- |
| Settlement | `mg1` to `mg3` | 29.0, 31.1, 29.0 ms | tick 10.0-10.3 ms |
| Battle | `mg1` to `mg3` | 18.0, 17.9, 17.5 ms | tick 7.2 ms, GPU 9.9-11.1 ms, draws 1,878-1,903 |
| Travel | `mg1-tr` | 11.4 ms | p95 16.0, max 42.4, no hitch over 50 ms |

These runs have no matched control of their own. The settlement and earlier battle comparisons are in the sections around this one.

### O10 methodology and retained changes

- **Matched runs.** A clean `84a8a28` worktree at `%TEMP%\cfo10w30\base-84a8a28` ran the same benchmark script as the candidate. Each pair ran back to back, alternating baseline and candidate. `%TEMP%\cfo10w30\run-case.ps1` runs one Godot process at a time behind a shared GPU lock, so the O11 worktree never overlapped a benchmark.
- **Launch.** Forward+ Vulkan at `--resolution 1600x900` with default settings, `--disable-vsync` and `--max-fps 0`. The runner supplies the baked tile directory from `%TEMP%\cf-o4b-tiles`. Each run had a fresh `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. Verifiers used `--fixed-fps 60`, and the benchmarks ran uncapped on the wall clock.
- **Records.** Each run folder under `%TEMP%\cfo10w30` holds `command.txt` (the full launch and the commit), `godot.log` and `exit.txt`. `w30-trio.ps1 -Tag <t> -Cases st,bt,tr` repeats the three W30 cases. `regress.ps1 -Tag <t>` accepts an explicit case list.
- **Profiles.** Settlement and battle used the GDScript profiler and `--engine-breakdown` (`prof-st1`, `prof-st2`, `prof-bt1`, `eb-st1`). `bt-diag-*` switched the HUD and radar off for battle.

- **Radar strokes.** `HideMapRenderer` batches the Valley Radar's hachure and contour strokes into one polyline call per style. Draw calls fell from about 5,600 to about 2,000 in battle and from 6,200 to 2,450 in settlement. The radar matches the earlier drawing. In the amplified differences in `mapfog-diff1`, between the `mapfog-before` and `mapfog-after1` captures, only wanderers who moved between runs differ.
- **Pipeline warm-up.** [PipelineWarmup](../scripts/systems/pipeline_warmup.gd) draws one copy of each distinct material and mesh format 0.6 m in front of the camera for four frames after start and load. Vulkan compiles those pipelines behind the loading screen. The copies reuse the source meshes and materials. MultiMesh batches and building GLB copies are left out because a cold reload already runs close to the driver's object limit (see the world systems crash below). Collection waits four frames, so the old world's buffers are freed first. The title screen waits for it to finish. Headless runs skip it. Run `warm-fix1` started and stopped a campaign with no engine errors.
- **Building templates and rig caches.** `WorldMeshBuilder.build_building_stages()` instantiates each building type from a cached packed template. Each instance still reports its source GLB in `scene_file_path`. `SkinnedTribesmanTrial` caches merged lineage geometry. `HumanUnit` requests adult rigs ahead of time.
- **Colony release.** `ColonySimulation` captures and releases distant colonies under one shared 6 ms frame budget, and releases go first.
- **Settlement tick.**
  - `SpatialIndex` keeps per-type building lists, so typed `get_faction_buildings()` calls skip the full faction scan.
  - Workers look up drop-off points through three typed queries.
  - `OverhaulWalkability.line_open()` tests grid cells inline.
  - `MapAlerts` scans the home camp every 0.25 s.
  - `TutorialBeacon` reuses the guide target for 0.2 s, or until the leader moves 1 m.
- **Building contact.** Ground motion checks building colliders only within each building's `physics_reach`.
- **Benchmark.** `benchmark_campaign_frames.gd` waits for each travel route, faces the chieftain along the path, and logs the position, region and physics-tick count for every hitch.

#### Travel hitches

The owner asked for the `w3-tr` hitch frames to be profiled. `benchmark_campaign_frames.gd` now prints a `TRAVEL FRAME` line for each travel frame over 40 ms. It gives the process, physics and GPU times, the object and node changes, the terrain streamer's sub-timers, and the GameState signals and colony state changes in that frame. Frames with an event but no hitch print a `TRAVEL EVENT` line. The profiles (`pf2-tr`, `pf3-tr`) showed three causes:

- **Route changes.** The three travel routes do not join, so the benchmark moves the chieftain 2.6 km and 5.3 km between them. After each move the terrain streamer sorted every requested chunk on each dispatch, which took 19–26 ms of the frame. It now picks the chunks it can start in one scan and drops requests the current LOD pass no longer touches. In matched runs the worst frame after the 5.3 km move fell from 63.8 and 43.1 ms (`fx0a`, `fx0b`) to 26.8 and 29.3 ms (`fx1a`, `fx1b`).
- **Radar tiles.** Frames of 41–56 ms with one physics tick, no streaming and no events recurred at the same places, just after each 500 m line in the direction of travel. The Valley Radar traced each fine 500 m hatch tile on the frame it came into view. `HideMapRenderer` now traces the ring of tiles around the view on the worker pool, up to four at a time. Tiles needed on the first draw are still traced at once, so map captures do not change. The radar and World Map wait for queued tiles when they leave the tree. Without that wait, `verify_distant_colonies.gd` crashed on exit after passing. Matched runs (`rd0a`, `rd0b` against `rd1a`, `rd1b`) cut travel frames over 40 ms from 5 and 5 to 0 and 0, and the worst frame from 43.8 and 48.0 ms to 36.5 and 35.9 ms.
- **Second rival leader.** The ridge profile logged "Milo now leads Crag-Goliaths" while Faction 1 was being captured. The staged capture added in O10 keeps a colony in `ColonySimulation` for several frames. When another colony finished releasing in that time, `restore_rival_leadership()` promoted a live member of the capturing colony, which then returned with two leaders. Colonies the simulation holds are now skipped. `verify_distant_colonies.gd` restores leadership on each capture step and checks that Faction 3 returns with only its original leader. The two new checks fail without the fix (`lead0`) and pass with it (`lead1`).

Discoveries, level-ups, recruitment and colony captures and releases cost 8–30 ms and none reached 40 ms.

**Benchmark change.** A route change is a benchmark teleport, not travel. From `w4-tr` on, the benchmark stops sampling after each route change until the streamer has no pending chunks and no colony is being captured or released, for up to 900 frames. It then prints a `TRAVEL JOIN` line with the frame count and the worst frame. Those frames do not count as travel hitches. Across the matched runs they peaked at 14.6–75.6 ms after the first route start, and 26.6–45.3 ms after the two route changes.


### O11 baseline

The merged W30 figures above are the recorded frame reference entering O11. The Day 2 fix also re-established the pacing baseline through Day 5. [O11 merge and pacing checks](archive/pre-v1/HANDOFF_O11_O18.md#o11-merge-checks)

## O11 Step 12 mounted battles and travel

**The Q6A battle budget is missed, and the owner accepted `26.0–26.8 ms` as an O11 exception on 1 December 2026 (after the `38864b3` optimization pass). Travel passes in its latest runs.** The runs used the AMD host, 1600×900, default settings and uncapped wall frames. They use the launcher variables in [Reproduce the measurements](#reproduce-the-measurements).

```powershell
& $runner -Id q6a-mounted -Project $project -QuitFrames 60000 -Script $script -Realtime -CaseArgs @('--scenario=battle-30', '--warmup=45', '--samples=300', '--mounted')
& $runner -Id o11-flight -Project $project -QuitFrames 60000 -Script $script -Realtime -CaseArgs @('--scenario=travel', '--warmup=45', '--samples=20000', '--travel-mode=flight', '--travel-pov=first')
& $runner -Id o11-gallop -Project $project -QuitFrames 60000 -Script $script -Realtime -CaseArgs @('--scenario=travel', '--warmup=45', '--samples=20000', '--travel-mode=gallop', '--travel-pov=third')
```

### Mounted battle

Each side has 30 fighters. In the mounted case 4 ride Triceratops and 6 ride Deer or Boar. Wall times are median / p95 / max. The other columns are medians.

| Case | Wall ms | Physics tick ms | GPU ms | Draw calls |
| --- | --- | --- | --- | --- |
| Foot control before the optimisation (`s12b1-foot`) | 18.8 / 31.2 / 87.6 | 7.74 | 9.8 | 1,953 |
| Mounted before the optimisation (`s12b1-mounted`) | 44.8 / 119.2 / 183.6 | 11.29 | 11.0 | 2,261 |
| Foot control, final code (`s12v-foot1`) | 18.5 / 30.2 / 82.7 | 7.96 | 9.6 | 1,960 |
| Foot control, final code (`s12v-foot2`) | 19.1 / 30.5 / 83.9 | 8.18 | 9.7 | 1,947 |
| Mounted, final code (`s12v-mounted1`) | 51.9 / 124.8 / 181.9 | 11.11 | 29.4 | 2,233 |
| Mounted, final code (`s12v-mounted2`) | 33.1 / 46.9 / 60.1 | 10.57 | 10.4 | 2,262 |
| Mounted, final code (`s12w-mounted3`) | 34.3 / 52.4 / 108.7 | 10.47 | 10.4 | 2,263 |
| Mounted, Step 12 final (`s12w-mounted4`) | 32.1 / 47.4 / 90.2 | 10.22 | 10.4 | 2,235 |
| Foot control, Q6A pass (`q6a-opt3-foot`) | 17.6 / 26.1 / — | 7.84 | 9.8 | 1,971 |
| Mounted, Q6A baseline (`q6a-base-m1`) | 33.0 / 57.5 / — | 10.46 | 10.9 | 2,243 |
| Mounted, Q6A pass `38864b3` (`q6a-opt5-m1`) | **26.8 / 37.4 / —** | **8.94** | 10.3 | **2,066** |
| Mounted, Q6A pass `38864b3` (`q6a-opt5-m2`) | **26.0 / 36.9 / —** | **9.04** | 10.2 | **2,044** |

`s12v-mounted1` drew about the same number of calls at nearly three times the GPU time. The cause was not found. Every run held a simulation rate of 1.00 to two decimals (`1.005–1.008` in `q6a-opt5-m1..m2`). In `38864b3`, analytical mounted-vs-mounted separation in `move_open_ground_rider()` cut rider `move_and_slide()` fallbacks by 95% (`473 → 23`, 98.7% open-ground steps), grounded NPC riders run a 4-line 60 Hz steering step on off-cadence frames with 30 Hz movement/AI/impacts (`sim_dt = 2 * delta`), `apply_riding_pose()` caches bone indices/quaternions at half-rate pose cadence, `advance_impacts()` / `charge_goal_for()` eliminate per-tick allocations, and the procedural `TRICERATOPS` blockout was consolidated into one cached 3-surface `ArrayMesh` (saving ~200 draw calls). The owner accepted `26.0–26.8 ms` mounted battle as an O11 exception alongside the W30 settlement (`29–31 ms`) and foot-battle (`17.6 ms`) exceptions. All 8/8 regression suites (`mounted_units`, `rival_mounts`, `distant_colonies`, `flight`, `sky_scouts`, `campaign_save`, `overhaul_grounding`, `npc_melee`) passed with zero errors.

### Gallop and flight travel

Each run samples 20,000 frames. Flight runs at 14 m/s and 50 m up on the azhdarchid. The gallop runs at 13.8 m/s on a Deer.

| Case | Wall ms (median / p95 / max) | Frames over 50 ms | Distance |
| --- | --- | --- | --- |
| Flight, first person (`s12v-flight-first`) | 12.4 / 16.4 / 38.2 | 0 | 3,584 m |
| Flight, third person (`s12v-flight-third`) | 13.2 / 16.6 / 31.2 | 0 | 3,725 m |
| Gallop, first person (`s12v-gallop-first`) | 12.6 / 16.8 / 56.3 | 1 | 3,564 m |
| Gallop, first person, repeated (`s12w-gallop-first`) | 12.2 / 16.4 / 31.0 | 0 | 3,457 m |
| Gallop, third person (`s12v-gallop-third`) | 11.3 / 15.5 / 38.0 | 0 | 3,178 m |
| On foot at 24 m/s, W30 (`s12v-travel-foot`) | 11.8 / 16.8 / 34.0 | 0 | 5,856 m |

The 56.3 ms frame had one physics tick, 12.8 ms of GPU time and no new object, terrain mesh or game event. Its cause was not found, and it did not recur in the repeat.

Before the gear warm-up, three first-person flights peaked at 62.9, 46.5 and 53.5 ms, each as the ridge colony finished its staged release. Timing a further run showed its first Hunter and Builder merging three gear meshes for the first time, at 9–30 ms each.

### Changes

- **Riders.** An NPC rider on clear, open ground moves by a swept check in `move_open_ground_rider()`. In a diagnostic battle 82% of rider steps used it. The rest fell back to `move()` near other bodies. Riders and their ground mounts pose on alternate ticks, as foot fighters do. Trample checks for NPC riders also run on alternate ticks.
- **Charge passes.** The bodies a rider rides through are a set, settled every eighth tick.
- **Wounds.** Units that share a merged mesh share its wound copy. Before, each unit's first wound rebuilt it with a 2–15 ms readback.
- **Gear.** `warm_gear()` merges every kit and equipment mesh once per process while a campaign loads. It took 220 ms. Merged meshes now read each source surface once instead of twice.

## O12 release verification benchmarks

Post-promotion O12 matched realtime benchmarks ran on the AMD Radeon host at 1600×900, default Forward+ Vulkan settings, uncapped wall clock (`--disable-vsync --max-fps 0`), with the promoted O11 regional Triceratops, Azhdarchid, Teratorn, and Sky Roost GLBs active (`20cf8d1` + `fc2a932`). All six runs exited `0`, logged `CAMPAIGN FRAME BENCHMARK COMPLETE`, held `SIM RATE` at `1.00`, and recorded **zero travel hitches over 50 ms**.

| Case (`%TEMP%\cfo10w30`) | Wall ms (median / p95 / max) | Physics tick ms | GPU ms | Draw calls | Notes |
| --- | --- | ---: | ---: | ---: | --- |
| Grown settlement (`o12-bench-settlement`) | 32.61 / 38.79 / 50.35 | 10.80 | 12.91 | 2,270 | Matches W30 accepted settlement (`27.3–33.3 ms`); `SIM 1.001` |
| Battle 30v30, foot (`o12-bench-battle`) | 19.92 / 32.12 / 40.33 | 8.44 | 9.90 | 1,948 | Matches W30 accepted foot battle; `SIM 1.000` |
| Battle 30v30, mounted (`o12-bench-battle-mounted`) | 29.68 / 36.64 / 49.52 | 9.26 | 10.57 | 2,137 | Skinned regional Triceratops GLBs; p95 `36.64 ms`, **0 frames > 50 ms**; `SIM 1.002` |
| Travel, foot 24 m/s (`o12-bench-travel-foot`) | 11.07 / 16.13 / 31.05 | 4.09 | 8.51 | 1,021 | 20,000 samples, 5,581.6 m, **0 hitches > 50 ms** (W30 PASS) |
| Travel, gallop 3rd-person (`o12-bench-travel-gallop`) | 10.98 / 15.12 / 27.99 | 4.21 | 8.25 | 1,032 | 20,000 samples, 3,117.2 m, **0 hitches > 50 ms** (W30 PASS) |
| Travel, flight 1st-person (`o12-bench-travel-flight`) | 11.90 / 15.75 / 29.36 | 3.87 | 9.86 | 1,327 | 20,000 samples, 3,474.0 m, Azhdarchid GLB, **0 hitches > 50 ms** (W30 PASS) |

### O18 tactical combat battle checks

Matched 1600×900 realtime `battle-30` benchmarks after O18 tactical blocking, radial engagement slots, staggered 5 Hz footwork, stun immunity, and ranged skirmish tactics:

| Case (`%TEMP%\cfo10w30`) | Wall ms (median / p95 / max) | Physics tick ms | GPU ms | Draw calls | Notes |
| --- | --- | ---: | ---: | ---: | --- |
| Battle 30v30, foot (`o18-bench-battle-r2`) | 20.14 / 33.10 / 43.19 | 8.57 | 9.87 | 1,919 | Matches O12 (`19.92 ms` / `8.44 ms` tick / `9.90 ms` GPU); `SIM 1.004` |
| Battle 30v30, mounted (`o18-bench-battle-mounted-r2`) | 33.32 / 52.80 / 74.18 | 10.01 | 11.49 | 2,148 | Skinned Triceratops + O18 tactical AI; `SIM 1.001` |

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

## O5 C6 60 fps battle qualification

To bring the 30-versus-30 rendered frame time below 16.7 ms without breaking posed melee contact, wider Charge approaches, wound masks, terrain grounding, or save v5 compatibility, the follow-up pass combined scene, shader, navigation, and simulation optimizations across the hot frame path:

- **Skinned rig draw consolidation and pose bounds:** Cached per-variant surface merging into vertex-colored buckets in [skinned_tribesman_trial.gd](../scripts/entities/skinned_tribesman_trial.gd) and [crag_born_trial.gd](../scripts/entities/crag_born_trial.gd) (preserving `stone_tier_surface` and `has_faction_trim` metadata plus pre-baked rest `CUSTOM0` wound coordinates in [wound_visuals.gd](../scripts/entities/wound_visuals.gd)), guarded wound bone transforms when `wound_count == 0` in [psx_unit_skinned.gdshader](../scripts/shaders/psx_unit_skinned.gdshader), disabled shadow casting on unit gear attachments, and added fast local bone/sphere bounds checks ahead of `affine_inverse()` in `resolve_body_contact()`.
- **Post-process and shadow budget:** Replaced per-fragment 4×4 matrix branching and `pow` with a flat Bayer LUT and `sqrt` blend in [psx_diablo_post.gdshader](../scripts/shaders/psx_diablo_post.gdshader); switched directional shadows to `2048` 2-split `70 m` (`fade_start = 0.78`, `soft_shadow_filter_quality = 1`), disabled glow, culled distant trees (`380 m`) and flint/berry nodes (`180 m`), and disabled shadow casting on terrain chunks, flint/berry nodes, reeds, and daytime leader lights across [project.godot](../project.godot), [world_generator.gd](../scripts/systems/world_generator.gd), [world_mesh_builder.gd](../scripts/core/world_mesh_builder.gd), [overhaul_chunked_terrain.gd](../scripts/core/overhaul_chunked_terrain.gd), and [player_controller.gd](../scripts/entities/player_controller.gd).
- **Open-ground kinematic NPC motion and 4 m spatial index:** Added a 4 m unit spatial grid and zero-allocation separation in [spatial_index.gd](../scripts/core/spatial_index.gd), an open-ground kinematic step (`move_open_ground_npc()`) with cached height/cell hazard flags and throttled wall rays in [overhaul_ground_motion.gd](../scripts/core/overhaul_ground_motion.gd) and [overhaul_walkability.gd](../scripts/core/overhaul_walkability.gd), and safe fallback to `move_and_slide()` whenever terrain hazards, buildings, blocks, or wall hits require physics sweep resolution.
- **Simulation cadence and VFX bounds:** Staggered non-contact NPC updates (`30 Hz` active / `20 Hz` idle cooldown, excluding `is_out_of_commission()`, player/arena fighters, mounted units, active melee contact windows, and knockback) in [human_unit.gd](../scripts/entities/human_unit.gd); throttled distant non-hazard wildlife idle to `10 Hz` in [wildlife_entity.gd](../scripts/entities/wildlife_entity.gd); moved distant colony capture startup delay to `0.4 s` in [colony_simulation.gd](../scripts/core/colony_simulation.gd); hoisted combat/melee windup checks in [npc_melee_swing.gd](../scripts/entities/npc_melee_swing.gd), [melee_approach.gd](../scripts/entities/melee_approach.gd), and [unit_combat_ai.gd](../scripts/entities/unit_combat_ai.gd); and shared/capped combat popups (`12`) and slash arcs (`10`) in [combat_vfx.gd](../scripts/core/combat_vfx.gd).

Both final unprofiled 1600×900 default Forward+ Vulkan runs (AMD Radeon Graphics, `--disable-vsync --max-fps 0 --quit-after 500`, `--scenario=battle-30 --warmup=45 --samples=100`, isolated app data and `--height-dir=%TEMP%/cf-o4b-tiles`) ran after all runtime edits and cleared the 16.7 ms (60 fps) median gate:

| Run | Wall median / p95 | Scene physics median | Viewport GPU median | Render CPU median | Draw calls median | Budget > 16.7 ms | Standing / active swings after | Log |
| --- | --- | ---: | ---: | ---: | ---: | ---: | --- | --- |
| Final `battle-30` #1 | 15.869 / 29.722 ms | 7.431 ms | 8.115 ms | 2.131 ms | 1427 | 43 / 100 | `[30, 30]` / `[10, 4]` | `%TEMP%/c6-final-bench-01/godot.log` |
| Final `battle-30` #2 | 14.919 / 19.988 ms | 7.119 ms | 7.675 ms | 2.055 ms | 1427 | 23 / 100 | `[30, 30]` / `[6, 7]` | `%TEMP%/c6-final-bench-02/godot.log` |

Both runs exited `0`, eliminated the multi-tick physics cascade, and passed alongside the full O5 exit verification sweep. See [O5 exit verification](archive/HANDOFF_PRE_O11.md#o5-exit-verification).

## Regression verification

Run the affected gameplay suites through the locked launcher in the [handoff](archive/pre-v1/HANDOFF_O11_O18.md#verification-on-the-current-checkout). Include warm and cold save and load when changing capture/release, mount state or simulation persistence. Keep the same launch flags for baseline and candidate. Track performance improvements together with behavioral checks, especially `gain_diff`, `power_diff` and `pop_diff` from distant colony parity.

## Historical results

- [O0 legacy baseline and S1–S5 spikes](archive/PERFORMANCE_PRE_O11.md#o0-legacy-baseline)
- [Phase 10B starting control and trials](archive/PERFORMANCE_PRE_O11.md#phase-10b-starting-control)
- [O5 battle profiles and qualification history](archive/PERFORMANCE_PRE_O11.md#o5-crowded-battle-profile)
- [O10 matched trials and full profiling record](archive/HANDOFF_PRE_O11.md#o10-w30-profiling-and-fixes)
