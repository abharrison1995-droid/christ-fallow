# Christ Fallow performance plan and handover

23 November 2026

Phase 10B is complete. The overhaul's O0 spikes are recorded in the [performance review](archive/PERFORMANCE_PRE_O11.md#o0-legacy-baseline), and the engineering handoff tracks the current overhaul task. [Engineering handoff](HANDOFF.md#resume-development) · [Phase 10B](ROADMAP.md#slice-10b--performance-optimization-trials)

## Starting point

The Phase 10A gameplay checkpoint is `b31218a`. Its stock fixed-step off-camera battle completed at 28.449 ms median, 39.645 ms p95 and 49.160 ms p99 scene tick time on AMD Radeon Graphics. Both navigation suites passed on the same revision. The measurements use the checked-in benchmark and give a starting reference. Take matched controls on the machine running the trial with the same instrumentation in both variants. [Current control and reproduction](archive/PERFORMANCE_PRE_O11.md#phase-10b-starting-control)

The 21–22 November Intel render and movement experiments used scratch snapshots. Their profiles inform the trial scope. They used different source and hardware from the current AMD control. The off-camera damage-popup change was rolled back after the matched run. The two-slide cap increased scene callback time and changed the seeded battle outcome. [Directional shadow attribution](archive/PERFORMANCE_PRE_O11.md#directional-shadow-attribution) · [Popup rollback](archive/PERFORMANCE_PRE_O11.md#off-camera-human-damage-numbers) · [Two-slide screen](archive/PERFORMANCE_PRE_O11.md#two-slide-cap-screen)

## Experiment order

### Crowded NPC movement

**10B-1, rolled back.** The original Intel probe attributed 3.63–4.04 ms per tick to NPC `move_and_slide()` within 32 m of camp and found opposing ally contact on 2,421 of 2,424 stalled direct Guard Base approaches. The matched AMD trial reproduced the stall through both F6 and the HUD Guard button. Its candidate passed live gameplay checks and reduced the number of failed movement requests in battle. Native slide and scene tick improvements failed to repeat across both run orders. Use the recorded scratch diff and instrumented run commands for follow-up. [Historical contact trace](archive/PERFORMANCE_PRE_O11.md#guard-base-contact-follow-up) · [10B-1 decision](archive/PERFORMANCE_PRE_O11.md#10b-1-lateral-guard-base-approach)

### Imported pose sampling

**10B-2, retained.** Native animation sampling averaged 3.52 ms per tick in the original Intel profile. The matched AMD trial used a staggered 20 Hz cadence for distant off-camera idle and walk poses with immediate camera return and action transitions. Native pose sampling and off-camera frame gains repeated. On-camera frame timing was mixed. The focused playback, visual, and roster checks passed. [Matched results and visuals](archive/PERFORMANCE_PRE_O11.md#10b-2-distant-off-camera-pose-cadence) · [Camera-return correction](archive/PERFORMANCE_PRE_O11.md#camera-return-blend-correction)

### Directional shadows and worker allocation

- **10B-3, directional shadows (kept stock).** Both variants missed the off-camera frame-time gate. The 75 m cap removed a visible distant shadow. Two cascades showed detached, blocky silhouettes during camera movement. [Matched results and captures](archive/PERFORMANCE_PRE_O11.md#10b-3-directional-shadow-distance-and-cascades)
- **10B-4, gatherers (retained).** The largest active group fell from 30 workers to seven, and deliveries rose from 10 to 35 Wood and from 0 to 12.5 Food. [Matched results and commands](archive/PERFORMANCE_PRE_O11.md#10b-4-settlement-gatherer-target-allocation)

## Benchmark commands

Run the Godot 4.3 source project on the same machine, one launch at a time. The battle uses seed `17394`, `valley_expanded_760`, 171 initial units, and the existing on- and off-camera positions. Keep the same graphics and fixtures within each comparison. Rendered runs use 1280×720, VSync off, 3D scale 1.0, 2× MSAA, and the stock shadows and PSX settings. Use a fresh, short scratch `APPDATA` per launch. [Test conditions](archive/PERFORMANCE_PRE_O11.md#test-conditions) · [Battle setup](../scripts/tools/benchmark_campaign_frames.gd)

Load the launcher from the project root. Import the source once before using a fresh copy. Point `-Source` at the matching control or candidate for each run and preserve the active-campaign and fixture checks. Use the same launcher for the rendered pair after a candidate clears the fixed-step screen. [Fresh checkout](HANDOFF.md#new-device-setup-powershell--bash) · [Frame benchmark](../scripts/tools/benchmark_campaign_frames.gd)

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
