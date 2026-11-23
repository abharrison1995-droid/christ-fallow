# Christ Fallow performance plan and handover

23 November 2026

Start with 10B-1, a short lateral approach for Guard Base melee warriors blocked by allies. Phase 10A is complete. Run each remaining trial independently in roadmap order. [Engineering handoff](HANDOFF.md#resume-with-10b-1) · [Phase 10B](ROADMAP.md#slice-10b--performance-optimization-trials)

## Starting point

The current gameplay checkpoint is `b31218a`. The fixed-step off-camera battle completed at 28.449 ms median, 39.645 ms p95 and 49.160 ms p99 scene tick time on AMD Radeon Graphics. Both navigation suites passed on the same revision. The measurements use the checked-in benchmark and give a starting reference. Take matched controls on the machine running the trial with the same instrumentation in both variants. [Current control and reproduction](PERFORMANCE.md#phase-10b-starting-control)

The 21–22 November Intel render and movement experiments used scratch snapshots. Their profiles inform the trial scope. They used different source and hardware from the current AMD control. The off-camera damage-popup change was rolled back after the matched run. The two-slide cap increased scene callback time and changed the seeded battle outcome. [Directional shadow attribution](PERFORMANCE.md#directional-shadow-attribution) · [Popup rollback](PERFORMANCE.md#off-camera-human-damage-numbers) · [Two-slide screen](PERFORMANCE.md#two-slide-cap-screen)

## Experiment order

### Crowded NPC movement

**10B-1.** The original Intel probe attributed 3.63–4.04 ms per tick to NPC `move_and_slide()` within 32 m of camp and found opposing ally contact on 2,421 of 2,424 stalled direct Guard Base approaches. Use those counts as a hypothesis to check on the current source. [Contact trace](PERFORMANCE.md#guard-base-contact-follow-up)

1. Place one melee guard, one friendly blocker, and one hostile outside attack range. Issue Guard Base through F6 and the HUD. Trace `process_player_warrior()` → `engage_target()` → `HumanUnit._steer_toward()` and the resulting slide collisions. Capture progress only when the guard actually requested direct melee movement. [Order dispatch](../scripts/systems/combat_command_system.gd) · [Combat routines](../scripts/entities/unit_combat_ai.gd) · [NPC steering](../scripts/entities/human_unit.gd) · [F6 and HUD regression](../scripts/tools/verify_campaign_ui.gd)
2. Try a short engagement-scoped lateral position when repeated low progress coincides with opposing friendly contact. Reuse the spatial queries and navigation clearance to select a reachable position within attack range. Release the offset when the target leaves the engagement, the guard reaches attack range, or the order changes. Exercise target loss, truce, Retreat, ranged engagement, knockback, a ford, a rotated Standing-Stone Gate, and routing around a solid building. [Navigation rules](../scripts/core/valley_navigation.gd) · [Navigation verifier](../scripts/tools/verify_phase1_nav.gd) · [Expanded valley verifier](../scripts/tools/verify_expanded_valley.gd)
3. Compare failed movement requests, time to first attack, native slide time, and scene physics tick time. Run the off-camera fixed-step battle in control → candidate → candidate → control order with identical probes. Review end states and investigate any change in targeting, damage, or navigation. For a candidate that clears the fixture and improves matched timings, run the rendered battle camera pair and confirm the existing navigation regressions. Record the result and the retained or reverted revision. [Benchmark commands](#benchmark-commands)

Record progress and slide contact outside the timed native call so both variants measure the same work. The stock benchmark reports scene time. For per-call or unrendered-loop time, add identical scratch instrumentation to both copies. [Earlier movement probe](PERFORMANCE.md#native-movement-profile)

### Imported pose sampling

**10B-2.** Native animation sampling averaged 3.52 ms per tick in the original Intel profile. Inspect how `update_action()` advances clip time and restarts one-shot actions. Trial a lower sampling cadence for distant imported NPC locomotion, with accumulated delta and prompt resampling on camera return. Preserve immediate clip transitions and validate attack, hit, wounded, and death poses. Off-camera units can still cast visible shadows, so inspect their motion and weapon silhouettes at command zoom. Check the default rig, mounted player pose, and `--procedural-roster` path. Retain the slice when the matched sampling and frame timings improve and the poses pass review. [Imported controller](../scripts/entities/skinned_tribesman_trial.gd) · [Lineage verifier](../scripts/tools/verify_skinned_lineages.gd) · [Mount verifier](../scripts/tools/verify_farming_taming.gd)

### Directional shadows and worker allocation

- **10B-3, directional shadows.** Compare one shorter directional shadow distance against the stock sun. Treat a cascade-count change as a separate trial. Use the existing shadow counters and matched render runs. Review dawn and night, close and command zoom, weapon silhouettes, and shadow transitions while moving the camera. [Shadow measurements](PERFORMANCE.md#directional-shadow-attribution) · [World lighting](../scripts/systems/world_generator.gd) · [Godot 4.3 directional shadows](https://docs.godotengine.org/en/4.3/classes/class_directionallight3d.html)
- **10B-4, gatherers.** Reproduce the historical 30-worker pileup on a single resource with `--scenario=settlement --fixed-step --warmup=45 --samples=540` and `--fixed-fps 60`. Compare the largest shared resource target, active haulers, and delivered stock. Phase 10A already added field claims, job feedback, and Fish Weir work. Scope this trial to generic resource gatherers. [Worker follow-up](PERFORMANCE.md#ai-follow-up) · [Worker routines](../scripts/entities/unit_ai_routines.gd)

## Benchmark commands

Run the Godot 4.3 source project on the same machine, one launch at a time. The battle uses seed `17394`, `valley_expanded_760`, 171 initial units, and the existing on- and off-camera positions. Keep the same graphics and fixtures within each comparison. Rendered runs use 1280×720, VSync off, 3D scale 1.0, 2× MSAA, and the stock shadows and PSX settings. Use a fresh, short scratch `APPDATA` per launch. [Test conditions](PERFORMANCE.md#test-conditions) · [Battle setup](../scripts/tools/benchmark_campaign_frames.gd)

Load the launcher from the project root. Import the source once before using a fresh copy. Point `-Source` at the matching control or candidate for each run and preserve the active-campaign and fixture checks. The same launcher measures the rendered pair after the fixed-step trial. [Fresh checkout](HANDOFF.md#new-device-setup-powershell--bash) · [Frame benchmark](../scripts/tools/benchmark_campaign_frames.gd)

```powershell
$godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:LOCALAPPDATA 'Godot\Godot_v4.3-stable_win64_console.exe' }
$project = (Get-Location).Path

function Invoke-FallowBenchmark {
    param(
        [Parameter(Mandatory)] [string] $Source,
        [Parameter(Mandatory)] [string] $Name,
        [Parameter(Mandatory)] [string[]] $ScenarioArgs,
        [switch] $Fixed
    )

    $scratch = Join-Path ([IO.Path]::GetTempPath()) ('cf-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
    New-Item -ItemType Directory -Path $scratch -ErrorAction Stop | Out-Null
    $log = Join-Path $scratch "$Name.log"
    $previousAppData = $env:APPDATA
    $previousQaAppData = $env:CHRIST_FALLOW_QA_APPDATA
    $engineArgs = @('--disable-vsync')
    if ($Fixed) {
        $engineArgs = @('--fixed-fps', '60')
        $ScenarioArgs += '--fixed-step'
    }

    try {
        $env:APPDATA = $scratch
        $env:CHRIST_FALLOW_QA_APPDATA = $scratch
        & $godot --path $Source --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 @engineArgs --quit-after 1100 -s res://scripts/tools/benchmark_campaign_frames.gd -- @ScenarioArgs *> $log
        $exitCode = $LASTEXITCODE
    } finally {
        $env:APPDATA = $previousAppData
        $env:CHRIST_FALLOW_QA_APPDATA = $previousQaAppData
    }

    $complete = Select-String -LiteralPath $log -Pattern '^CAMPAIGN FRAME BENCHMARK COMPLETE$' -Quiet
    $errors = Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|Parse Error|SHADER ERROR|^ERROR:' -Quiet
    if ($exitCode -ne 0 -or -not $complete -or $errors) {
        throw "Benchmark failed. Inspect $log"
    }
    $log
}

$offCameraTicks = @('--scenario=battle-off', '--warmup=45', '--samples=600')
$battleFrames = @('--scenario=battle', '--warmup=45', '--samples=100')

# From the project root. Point -Source at the matching source copy for each run.
Invoke-FallowBenchmark -Source $project -Name 'off-camera-ticks' -ScenarioArgs $offCameraTicks -Fixed
Invoke-FallowBenchmark -Source $project -Name 'battle-frames' -ScenarioArgs $battleFrames

# Confirmation on retained source.
Invoke-FallowBenchmark -Source $project -Name 'opening-frames' -ScenarioArgs @('--scenario=opening', '--warmup=45', '--samples=180')
Invoke-FallowBenchmark -Source $project -Name 'settlement-frames' -ScenarioArgs @('--scenario=settlement', '--warmup=45', '--samples=180')
```

## Results to hand over after each experiment

- Record the exact control and candidate revisions or checkpoint, engine and GPU, run order, commands, and scratch log locations. Confirm the battle stayed active through every sample. The benchmark rejects paused or finished campaigns and requires its completion marker.
- Record median, p95, and p99 for the rendered wall, render CPU and viewport GPU times, with visible and shadow draw counts, entity counts, and the number of frames above 16.7 ms. For fixed-step runs, record scene callback timing and the counters for the code being tested. Include the unrendered-loop series when both arms measured it. Compare end states at the same fixed tick and record changes in entity counts during rendered runs.
- Attach the focused gameplay path, verification markers, and the visual captures needed to review the change. Update the performance review with the decision, the remaining spikes, and the next experiment to take up. Keep probes, saves, and captures in scratch, and identify the exact candidate diff for rollback. [Performance review](PERFORMANCE.md) · [Engineering handoff](HANDOFF.md)
