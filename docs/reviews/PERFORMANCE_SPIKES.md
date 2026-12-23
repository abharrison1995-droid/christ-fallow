# Performance spikes · First-use rendering

23 December 2026 · `job/perf-spikes` from local `overhaul` at `36f5fc8`. Wave 1 audio is present in both builds. The performance changes leave audio, combat mechanics, simulation, AI scheduling, saves and Faith untouched.

## Investigation

- First-person melee showed a 58.42 ms peak in the default run. In the longer control a rival placed a Forager Lodge at swing tick 96, two hits into the test. That frame took 50.93 ms with zero physics ticks, including 48.23 ms from process start to pre-draw. Two mesh and two surface compilations were recorded. The same lodge at tick 96 took 11.52 ms after warming its translucent blueprint, with no new mesh compilation. The blueprint is a visual sample only. It creates no building entity or navigation obstacle.
- Custom 600 no longer reproduced the historical 99 ms maximum on this baseline. A previous Q2 change already warmed several battle effects. The longer control still hit 32.48 ms during a wound and projectile event. Most of that frame preceded process start. The trace also caught recurring surface and specialization compilation with new slash toruses. Retaining one slash template removed those repeated events in the matched run. Each swing duplicates the material so colours and fade tweens remain independent. A 4,200-frame intermediate run still recorded 28.38 ms on a wound, including 22.32 ms in draw with new surface and specialization pipelines. The damage icon ignores depth, while the wound sprite uses depth testing. Staging the depth-tested sprite as well brought the next two observed wounds to 5.17 and 7.85 ms with neither counter changing. This explains a repeatable source of stalls, though the original 99 ms event lacks a trace.
- Custom 1500 exposed a larger stall beyond the default 180 frames. In `perf-nodesc1500-1798056934140511773` the first blood pool appeared on a 903.89 ms frame. In the traced control it reappeared at frame 434, with 864.26 ms between pre- and post-draw out of 913.34 ms total. Eight catch-up ticks followed on the next frame. The pool uses a lit, translucent cylinder, distinct from the existing unlit spurt. Drawing a sample during loading alone left a 43.04 ms first pool in `perf-keep1500-1798057133680763227`. The final version shares the immutable pool material after teardown, while each instance retains its own radius and animation.
- Campaign and Custom Battle both stage the melee effects. Gore off omits both blood visuals. Samples use the existing loading window, without sound, gameplay groups or tweens. The added work can increase loading time. The measurements cover gameplay only.

## How to read the results

Times are wall milliseconds, seed 17394, 1600×900, 45 warm-up frames. Each pair uses matching settings and sample count. The longer comparison uses the optional trace on both builds. The final Custom Battle trace also retains frames with new wound indicators. The ordinary 180-frame runs have tracing off. The control runs preceded the candidate runs. Realtime simulation advances by elapsed time, so the same frame count can include different combat events. The longer controls saw nine melee hits, 12 damaged fighters at 600 and 22 damaged at 1500. The candidate saw eight hits, 15 damaged and 22 damaged respectively. These runs do not establish a permanent frame-time ceiling.

## 1,500 frames with tracing

| Scenario | Build | Median | p95 | p99 | Max | Over 16.7 ms | Sim rate |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Melee | Before | 3.958 | 10.255 | 12.378 | 50.934 | 3/1500 | 1.000 |
| Melee | After | 3.815 | 9.696 | 10.985 | 14.394 | 0/1500 | 1.000 |
| Custom 600 | Before | 2.215 | 4.921 | 6.775 | 32.477 | 1/1500 | 1.000 |
| Custom 600 | After | 2.230 | 5.235 | 6.092 | 8.111 | 0/1500 | 0.998 |
| Custom 1500 | Before | 3.569 | 10.076 | 14.676 | 913.343 | 6/1500 | 0.912 |
| Custom 1500 | After | 3.455 | 9.732 | 11.557 | 15.816 | 0/1500 | 0.999 |

## 180 frames without tracing

| Scenario | Build | Median | p95 | p99 | Max | Over 16.7 ms | Sim rate |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Melee | Before | 6.356 | 12.555 | 23.538 | 58.421 | 3/180 | 1.007 |
| Melee | After | 4.355 | 9.851 | 11.156 | 11.744 | 0/180 | 0.991 |
| Custom 600 | Before | 2.080 | 5.511 | 8.168 | 14.484 | 0/180 | 0.997 |
| Custom 600 | After | 2.856 | 5.780 | 7.356 | 7.391 | 0/180 | 0.991 |
| Custom 1500 | Before | 4.534 | 11.119 | 17.208 | 18.770 | 2/180 | 0.991 |
| Custom 1500 | After | 3.633 | 10.600 | 12.078 | 12.948 | 0/180 | 1.006 |

## Reproduction and checks

Linux Mint, Godot 4.8 stable, Forward+ Vulkan, RTX 3060 Ti. One GPU process, fresh application data per run. Each listed case exited 0 with its marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines in either stream. Exact commands and logs are under `~/Desktop/cf-lab-59175f992d/perf-spikes/logs/<tag>/`. The gallery in `index.html` pairs the seeded 30v30 and projectile captures. No Windows execution.

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -QaRoot /tmp/cfo10w30 -Project '$HOME/Desktop/christ-fallow-wt/perf-spikes' -Id '$id' -QuitFrames 60000 -Script res://scripts/tools/$script.gd $extra"
```

| Case | Script and options | Result |
| --- | --- | --- |
| `perf-priormelee-1798057243683784422` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=chieftain-melee','--k1j','--trace-hitches','--samples=1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-aftermelee-1798057361715119043` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=chieftain-melee','--k1j','--trace-hitches','--samples=1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-priorc600-1798057324626221249` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-600','--trace-hitches','--samples=1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-newc600-1798058399569868303` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-600','--trace-hitches','--samples=1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-priorc1500-1798057201644396545` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-1500','--trace-hitches','--samples=1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-newc1500-1798058436593439465` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-1500','--trace-hitches','--samples=1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-basemelee-1798052381730710789` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=chieftain-melee','--k1j')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-finalmelee-1798057485650706074` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=chieftain-melee','--k1j')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-basec600-1798052419625302388` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-600')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-checkc600-1798058478035635702` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-600')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-basec1500-1798052453444125768` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-checkc1500-1798058511797409241` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-priorq2-1798057287473620704` | `verify_q2` | Q2 PASSED |
| `perf-checkq2-1798058736535063597` | `verify_q2` | Q2 PASSED |
| `perf-standing-1798057592297786690` | `verify_standing_gate` | STANDING STONE GATE VERIFICATION PASSED |
| `perf-physical-1798057631482155206` | `verify_physical_combat -CaseArgs @('--k1j-only')` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `perf-save-1798057712428641935` | `verify_campaign_save` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `perf-ui-1798057835676259877` | `verify_campaign_ui` | CAMPAIGN UI VERIFICATION PASSED |
| `perf-ui110-1798057891853328775` | `verify_campaign_ui -CaseArgs @('--large-ui')` | CAMPAIGN UI VERIFICATION PASSED |
| `perf-prompts-1798057944604487274` | `verify_world_prompts` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `perf-checkcustom-1798058638404094883` | `verify_custom_battles` | VERIFICATION PASSED (182 checks) |
| `perf-wild-1798058091474279607` | `verify_wild_bands` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `perf-audio-1798058156553083659` | `verify_audio_system` | AUDIO SYSTEM VERIFICATION PASSED (305 checks) |
| `perf-soak1500-1798058196149517228` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-1500','--trace-hitches','--samples=4200')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-soak600-1798058250267875288` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-600','--trace-hitches','--samples=4200')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-wound600-1798058345617589959` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-600','--trace-hitches','--samples=5200')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-long1500-1798058580705328127` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-1500','--trace-hitches','--samples=5200')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `perf-checkc3000-1798058546671924845` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-3000')` | CAMPAIGN FRAME BENCHMARK COMPLETE |

## Additional checks

- Custom 3000 recorded ten damaged fighters. The 180-frame untraced run peaked at 14.864 ms with a 9.412 ms p95. This is a regression check only. No army cap or quality settings changed.
- Intermediate 4,200-frame checks before warming the wound sprite recorded one frame over budget at 600 and five at 1500. At 1500 the first pool appeared at frame 2,041 in 9.74 ms. The second took 17.65 ms and the third 7.75 ms. None triggered a pipeline compilation.
- Custom 600 ran 5,200 frames with the final warm-up, peaking at 11.806 ms with no frames over 16.7 ms. Its matched 1,500-frame p95 increased from 4.921 to 5.235 ms. The benefit is in the peak, with no demonstrated improvement in typical frame cost.
- Custom 1500 recorded five blood pools over 5,200 frames on the final build. The first arrived at frame 2,097 in 10.24 ms and the full range was 7.84–11.26 ms, with no pipeline changes. Frame 692 reached 17.836 ms, the only frame over 16.7 ms. It contained one physics tick, 8.78 ms of process time and 4.27 ms of draw time with no tracked visual addition or compilation. Its cause remains open. Both 5,200-frame runs sustained 1.000 simulation speed.
- The Custom Battles verifier covers army editing, the map Rally click, battle results and rematch. The Q2 verifier checks the three gore settings, pool material reuse, independent slash colours and 30v30 rendering. A first attempt printed a pass despite an early script load error. That run was rejected. Loading the effects script after the autoloads initialized fixed the test. Save, UI, prompts, standing gate, physical combat, audio and wild bands ran before the final Custom Battle-only sprite addition. The two battle suites and Custom Battle benchmarks ran again afterwards.
- Physical hand motion, momentum, hit detection and recovery remain unchanged. Preparing the first visual effects before play reduces interruptions to mouse-driven swings. Loading cost and Windows runtime behaviour remain unmeasured.
