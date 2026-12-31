# Verification

How to run the Forward+ verifiers on Linux and Windows, what counts as a pass, which suites gate which work, and the known baseline exceptions. The historical phase-by-phase command tables are in the [archived roadmap](archive/pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell).

## Linux Forward+ runner

On the Linux Mint QA desktop, run from the root of the intended worktree after importing assets. The environment script selects the Godot 4.8 wrapper. The shared runner serialises GPU access and gives each case its own application data. This Bash example checks both streams even if the verifier prints a pass marker.

```bash
(
  set -e
  source ~/Godot/4.8-stable/cf-qa-env.sh
  export CF_CASE_ID="q2-$(date +%s%N)"
  export CF_PROJECT="$(git rev-parse --show-toplevel)"
  pwsh -NoProfile -NonInteractive -Command '
    & /tmp/cfo10w30/run-case.ps1 -QaRoot /tmp/cfo10w30 -Id $env:CF_CASE_ID -Project $env:CF_PROJECT -QuitFrames 60000 -Script res://scripts/tools/verify_q2.gd
  '
  run="/tmp/cfo10w30/$CF_CASE_ID"
  echo "$run"
  test "$(cat "$run/exit.txt")" = 0
  grep -F 'Q2 PASSED' "$run/console.log"
  if grep -nE 'FAIL |SCRIPT ERROR|Parse Error' "$run/console.log" "$run/stderr.log"; then
    exit 1
  else
    test "$?" = 1
  fi
)
```

Change the case prefix, script and required marker together. Supply `-CaseArgs @("--large-ui")` inside the PowerShell command for the second campaign UI pass. Use a new ID for every attempt. Preserve the command, both logs, exit file and captures outside the repo. Investigate other diagnostics before accepting the run.

### Performance and audio follow-up

- Run [P4](reviews/P4_AMMUNITION.md) with `verify_p4.gd` for supply, recovery, six HUD sizes, campaign save and Arena loans. Require `P4 AMMUNITION VERIFICATION PASSED`. Compare `verify_p3.gd --mass` with `--mass --three`, and use `verify_physical_combat.gd --k1i-only` for actual release, rebound controls, cancellation and impacts.
- Run [P3](reviews/P3_ENGAGEMENT.md) with `verify_p3.gd` for Follow stops, a cached pursuit and last-survivor pressure. Repeat with `--short` for knives and `--mass` for a seeded 30v30 casualty transition. Require `P3 ENGAGEMENT VERIFICATION PASSED`. Pair with tactical combat, warband rally, navigation and opening cavern checks.
- Run `verify_q2.gd` for the seeded 30v30, projectile captures, gore settings, pool material reuse and independent slash colours. Compare against [the Linux review](reviews/PERFORMANCE_SPIKES.md).
- Use `benchmark_campaign_frames.gd` with `-Realtime`, 45 warm-up frames and 180 samples for `custom-600`, `custom-1500`, `custom-3000` and `chieftain-melee` with `--k1j`. Require contact or actual hits and damage plus `CAMPAIGN FRAME BENCHMARK COMPLETE`. Repeat affected scenarios with [hitch tracing](PERFORMANCE.md#diagnosing-combat-spikes) for 1,500 frames and extend through the event under investigation. Record whether the effect actually appeared, the peak, p95, frames over 16.7 ms and simulation speed.
- For [movement audio](reviews/P1_MOVEMENT_AUDIO.md), run `verify_audio_system.gd` for surface selection, repeat prevention and interrupted ground contact. Pair it with `--combat-cues`, `verify_opening_cavern.gd` and `verify_cave_expedition.gd`. Check sustained movement and stops in both views. Compare the same route with and without a follower at the same bus levels.
- For Wave 1 run `verify_audio_system.gd` and require `AUDIO SYSTEM VERIFICATION PASSED`. Check music transitions and weather controls in [session 16](PLAYTESTS.md#16-enemy-levels-and-wave-1-audio). The automated run cannot judge the mix.

## Sideways get-up

Run `verify_physical_combat.gd --side-recovery` with the runner’s capture directory. Two opposing chest hits exercise live Tier A falls, a folded-leg blend and recovery within three seconds. Check the two `SIDE` lines for maximum hip or knee anchor separation in millimetres. Compare the captures at frames 54, 58, 66 and 90. Require `PHYSICAL COMBAT VERIFICATION PASSED` and run the full physical suite for face-up, face-down, second-hit, lethal and save cases.

## Chieftain’s Pack

Run `verify_q5b.gd` in isolated campaign data. It exercises Tab → Pack, K, E and Esc, stack actions, reward routing, equipment, full capacity, bundle recovery, transfers and optional v5 data. It captures the drawer at 720p, 900p and 1080p at both UI scales. Require `Q5B PACK VERIFICATION PASSED`. Pair with `verify_controls_and_menu_safety.gd`, `verify_campaign_ui.gd` at both scales, `verify_campaign_save.gd`, `verify_player_gathering.gd`, `verify_world_economy.gd` and `verify_cave_expedition.gd`.

## Rules

- Use the Godot 4.8 console executable from `GODOT_EXE`, or `%USERPROFILE%\Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe`. Godot 4.3 stays at `%LOCALAPPDATA%\Godot\Godot_v4.3-stable_win64_console.exe` for before-and-after comparisons ([Job 37](reviews/JOB_37_GODOT_48_REVIEW.md)).
- In a fresh checkout, or after changing a `.glb` or a Blender generator, import first: `& $godot --headless --editor --path . --import`.
- Run **one Vulkan Forward+ process at a time**. Give every case fresh `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` folders outside the repo, and keep captures, saves and logs in scratch.
- Use a 60,000-frame limit so title-entry cases can prepare Crown Ridges.
- **Pass:** exit `0`, the suite's explicit pass marker (`... VERIFICATION PASSED`, `BENCHMARK COMPLETE`), and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines. Failure lines go to `stderr.log`, so read it as well as `console.log`.
- Record the command, case ID and result with the change. Log renderer or driver diagnostics separately from gameplay failures.

## Windows runner

The combat launcher installs [the Windows runner](../tools/run-case.ps1) at `%TEMP%\cfo10w30\run-case.ps1` if absent. It leaves an existing runner alone. For a first run without opening the interactive tour, use `powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\play_combat.ps1 -Check`. Without local `cf-o4b-tiles`, the campaign bakes terrain in the isolated case folder. Always pass `-Project` explicitly.

The local runner operates outside the repo. It waits on the shared `%TEMP%\cf-vulkan-gpu.lock`, isolates both application data variables, runs at 1600×900 with a fixed 60 fps step, and writes `command.txt`, `console.log`, `stderr.log`, `godot.log` and `exit.txt` to `%TEMP%\cfo10w30\<id>\`. Case IDs must be unique.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id <unique-id> `
  -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000 `
  -Script res://scripts/tools/verify_campaign_ui.gd -CaseArgs @('--large-ui')
```

Long cases take `-TimeoutSec`, for example the pacing sanity run:

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id pace-d3 -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000 `
  -Script res://scripts/tools/verify_o4b_pacing.gd -CaseArgs @('--opening=guided', '--through-day=3', '--time-scale=32') -TimeoutSec 2400
```

The pacing run must reach the requested day boundary with a surviving tribe. Record the day, population and level.

## Portable launcher

On another machine, define this launcher in a PowerShell session at the project root. It isolates application data per case but does not take the GPU lock, so run cases one after another.

```powershell
$godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:USERPROFILE 'Godot\4.8-stable\Godot_v4.8-stable_win64_console.exe' }
$project = (Get-Location).Path

function Invoke-FallowCheck {
    param(
        [Parameter(Mandatory)] [string] $Target,
        [int] $QuitAfter = 60000,
        [string] $Source = $project,
        [string] $Resolution = '1600x900',
        [int] $FixedFps = 60,
        [string] $Driver = 'vulkan',
        [switch] $DisableVsync,
        [switch] $Capture,
        [string[]] $GameArgs = @()
    )

    $qa = Join-Path ([IO.Path]::GetTempPath()) ('cf-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
    New-Item -ItemType Directory -Path $qa -ErrorAction Stop | Out-Null
    $log = Join-Path $qa 'godot.log'
    $previousAppData = $env:APPDATA
    $previousQaAppData = $env:CHRIST_FALLOW_QA_APPDATA
    $engineArgs = @('--path', $Source, '--rendering-method', 'forward_plus',
        '--rendering-driver', $Driver, '--quit-after', $QuitAfter, '--log-file', $log)
    if ($Resolution) { $engineArgs += @('--resolution', $Resolution) }
    if ($FixedFps) { $engineArgs += @('--fixed-fps', $FixedFps) }
    if ($DisableVsync) { $engineArgs += '--disable-vsync' }
    if ($Target.EndsWith('.gd')) {
        $engineArgs += @('-s', "res://scripts/tools/$Target")
    } else {
        $engineArgs += $Target
    }
    if ($Capture) { $GameArgs += "--out-dir=$qa/captures" }
    if ($GameArgs.Count) { $engineArgs += @('--') + $GameArgs }

    try {
        $env:APPDATA = $qa
        $env:CHRIST_FALLOW_QA_APPDATA = $qa
        & $godot @engineArgs *> $null
        $exitCode = $LASTEXITCODE
    } finally {
        $env:APPDATA = $previousAppData
        $env:CHRIST_FALLOW_QA_APPDATA = $previousQaAppData
    }

    if (-not (Test-Path -LiteralPath $log)) {
        "EXIT_CODE=$exitCode ENGINE_DIAGNOSTICS=unknown LOG_MISSING=$log"
        return
    }
    $diagnostics = 0
    foreach ($line in [IO.File]::ReadLines($log)) {
        if ($line -match 'PASSED|BENCHMARK COMPLETE|PASS action Quit') { $line }
        if ($line -match '^\s*((USER |SCRIPT |SHADER )?ERROR|WARNING):|Parse Error') { $diagnostics++ }
    }
    "EXIT_CODE=$exitCode ENGINE_DIAGNOSTICS=$diagnostics LOG=$log"
}
```

```powershell
Invoke-FallowCheck verify_campaign_save.gd
Invoke-FallowCheck verify_campaign_ui.gd -Capture -GameArgs @('--large-ui')
```

## Gate sets

Run the set for every area a change touches. Each name is `scripts/tools/<name>.gd`.

| Area | Suites |
|---|---|
| Controller, combat or Chieftain visuals (`player_controller.gd`, `player_interaction.gd`, `player_combat_sweep.gd`) | `verify_chieftain_combat`, `verify_first_person_pov`, `verify_downed_combat`, `verify_tactical_combat`, `verify_combat_feedback` |
| K0 held melee | `verify_held_melee` (default camp and `--cave`, both with `--out-dir` for matched captures), Controller, Caves and `verify_player_gathering`. The [interactive comparison](reviews/JOB_27_K0_REVIEW.md) adds `--play` and runs in real time. |
| Caves (Hollow Jaw, the Waking Hollow, `cave_interior_common.gd`) | `verify_cave_expedition`, `verify_cave_threshold`, `verify_shrine_encounter`, `verify_cave_persistence`, `verify_opening_cavern` |
| Boss mechanics and HP phases | `verify_boss_mechanics`, `verify_shrine_encounter`, `verify_cave_expedition`, `verify_opening_cavern`, `verify_arena_trials`, `verify_chieftain_combat`, `verify_tactical_combat`, `verify_downed_combat`, `verify_living_wilderness`, `verify_campaign_save`. Changes to the boss HUD also exercise Campaign UI at both scales. |
| Glassfin (Job 33: `glassfin_strikes.gd`, the `GLASSFIN` species, `world_spawners.gd` marsh and route spawns) | `verify_glassfin --glassfin-route --benchmark --out-dir=<dir>` (model, lair placement, strike windows, hurt volumes, territory, save and load, death, captures, route frame times), `verify_boss_mechanics`, `verify_living_wilderness`, `verify_world_systems`, `verify_first_route`, `verify_campaign_save`, `verify_glb_assets --require-gameplay-rig` |
| Q2 ranged impacts and melee reactions | `verify_q2` records a seeded mixed 30v30 plus chiefs and a ground impact lane, checks two volleys through the pool and exercises rank-dependent responses. Use `--baseline` with the same verifier on the pre-Q2 tree for comparison. Pair with `verify_projectile_impacts`, `verify_physical_combat --k1i-only`, `--k1j-only` and the Decision AI gates below. |
| Decision AI (Job 35: target pressure, chase stalls, heavy windup marks, the nomadic rout, order calls in `tactical_combat.gd`, `unit_combat_ai.gd`, `nomadic_raid_director.gd`, `combat_command_system.gd`) | `verify_decision_ai --out-dir=<dir>`, `verify_tactical_combat`, `verify_npc_melee`, `verify_downed_combat`, `verify_combat_mobility`, `verify_warband_rally`, `verify_raid_types`, `verify_custom_battles`, then `benchmark_campaign_frames --scenario=custom-600`, `custom-1500` and `custom-3000` with `-Realtime` against Job 28 |
| Combat mobility and NPC parity | `verify_combat_mobility`, `verify_chieftain_combat`, `verify_tactical_combat`, `verify_downed_combat`, `verify_first_person_pov`, `verify_opening_cavern`, `verify_cave_expedition`, `verify_boss_mechanics` |
| P7A pre-playtest | Follow [the review](reviews/P7A_PREPLAY.md). Run `verify_opening_cavern --capture-review` for recovery hints, transformation retries and post-exit guide dismissal. Use `verify_p4` for both camera controls and saved shaft order, `verify_colony_upkeep` for role costs and Warhorn, and `verify_p7` for equal-pressure reloads. Compare the boss HUD with the captures before P7A. |
| P7 infestation | `verify_p7` checks the scout report, patrol through the map controls, protected reserves, withdrawal, warm and cold saves, conquest and the report. Include `verify_opening_cavern`, `verify_map_fog` at both scales, `verify_world_systems`, `verify_world_economy`, `verify_colony_upkeep`, `verify_arena_trials`, Saves and UI. [Review](reviews/P7_INFESTATION.md) |
| Waking Hollow integration | `verify_opening_cavern` (default, `--capture-review`, `--chieftain-lineage=peaksmen`, and `--chieftain-body=braided --chieftain-skin=dark --chieftain-face=ochre_mask`), the other Caves suites, `verify_opening_tutorial`, `verify_chieftain_combat`, `verify_first_person_pov`, `verify_world_prompts`, Saves and UI, `verify_chieftain_look`, and matched `capture_waking_hollow_rooms` tours with `-Realtime`. [P5](reviews/P5_WAKING_HOLLOW.md) adds paused lessons at three resolutions and both scales with `--capture-review`, partial cache reload, shield-first pickup, rebound Interact, lion contact and deliberate shrine activation. [P6](reviews/P6_ASH_HORN.md) checks the two rigs, physical strikes, transformation, warm and cold restore, one reward, rescue and companion migration. Check `verify_p4`, `verify_boss_mechanics` and `verify_combat_mobility` too |
| Gathering, scenery and placement (`player_gathering.gd`, `solid_props.gd`, `world_generator.gd`, `world_spawners.gd`) | `verify_player_gathering`, `verify_solid_props`, `verify_standing_gate`, plus `verify_world_systems` for spawns |
| Q4 pre-fight cinematic | `verify_q4` with screenshots, default and `--large-ui`. Add `--film` at 60 fixed FPS for 30 FPS image sequences of squads and stages 6 and 10. Require `Q4 ARENA INTRO PASSED`. Repeat Q3B gates and `verify_q3c` for immediate practice. [Review](reviews/Q4_ARENA_INTRO.md) |
| Q3C Combat Test Sandbox | `verify_q3c` at default scale and with `--large-ui` (require `Q3C SANDBOX VERIFICATION PASSED`), Q3B and Custom Battles checks. [Review](reviews/Q3C_COMBAT_SANDBOX.md) |
| Q3B Grand Arena gameplay | `verify_q3b` with runner captures, `verify_arena_trials`, `verify_campaign_save`, `verify_campaign_ui` at both scales, `verify_world_prompts`, `verify_physical_combat --k1j-only`. Require `Q3B GRAND ARENA PASSED` and inspect both logs. [Review](reviews/Q3B_GRAND_ARENA.md) |
| Q3A Grand Arena fitting | Generate the [external model](design/GRAND_ARENA.md), run `verify_settlement_triangles.py --building <GLB>`, then `verify_q3a` at 1600×900 with `--arena=<absolute GLB path>` and runner captures. Require `Q3A FITTING VERIFICATION PASSED`. Run `verify_arena_trials` against the live Grand Arena. |
| Q1 battle readability and enemy levels | `verify_q1` (rendered, external `--out-dir`), `verify_world_prompts`, `verify_custom_battles`, `verify_wild_bands`, `verify_distance_rings`, `verify_raid_types`, `verify_arena_trials`, `verify_distant_colonies`, Saves and UI at both UI scales, `verify_physical_combat --k1j-only`. Compare realtime `custom-1500` and `chieftain-melee --k1j`. |
| Wild Bands (band records, life, camps and village clips) | `verify_wild_bands`, `benchmark_campaign_frames --scenario=wild-bands --samples=180`, `verify_opening_tutorial`, `verify_glb_assets --require-gameplay-rig`, plus Gathering, Saves and UI, World and simulation, Living systems and the cave or combat gates touched by the change |
| Saves and UI | `verify_campaign_save`, `verify_campaign_ui` (default and `--large-ui`) |
| Faith deferral (`GameData.FAITH_ENABLED`, `patron_of()`, `tenets_of()`, Faith income, costs and UI) | Saves and UI, `verify_seasonal_festivals`, `verify_perks_leveling`, `verify_colony_upkeep`, `verify_world_economy`, `verify_living_tribe`, `verify_custom_battles`, then `verify_campaign_save`, `verify_campaign_ui` and `verify_seasonal_festivals` again with `--faith-enabled` |
| Seasons, snow and winter encounters (`seasonal_surface.gd`, `overhaul_terrain_appearance.gd`, the terrain shader, `regional_dressing.gd` seasons, `regional_ambience.gd`, `world_spawners.gd` winter spots) | `verify_living_wilderness`, `verify_audio_system`, `verify_overhaul_terrain`, `verify_campaign_save`, `verify_seasonal_festivals`, `verify_long_campaign`, plus before/after `capture_overworld_audit --capture-review` runs (the after run with `--stations-file=<before run's cap/stations.json>`) |
| Custom Battles (`custom_battle_session.gd`, `battle_points.gd`, `battle_fill.gd`, the `GameState` session guards) | `verify_custom_battles` (with `--out-dir=<absolute dir>` for builder, both views, spectating and end captures), Saves and UI, `verify_opening_cavern`, `verify_opening_tutorial`, `verify_world_prompts`, `verify_equipment_system` (the shared tier kits), and Living systems |
| Mounts and flight | `verify_mounted_units`, `verify_farming_taming`, `verify_flight`, `verify_flight_pov`, `verify_sky_scouts`, `verify_rival_mounts` |
| World and simulation | `verify_world_systems`, `verify_world_economy`, `verify_travelling_groups`, `verify_distant_colonies`, `verify_raid_types`, `verify_o4b_pacing`, `verify_first_route` (add `--out-dir=` for beat captures) |
| Living systems | `verify_living_world --out-dir=<dir>` (Job 34: the A3 clip table, pick-up, carry and set-down, hearth talk, the tired soft cap, prey flight, the band warning, the dusk save, bedtime), `verify_living_tribe`, `verify_living_valley`, `verify_living_wilderness`, `verify_seasonal_festivals`, `verify_long_campaign` |
| Assets and rigs | `verify_glb_assets --require-gameplay-rig`, `verify_valley_assets`, `verify_skinned_lineages`, `verify_crag_born` |
| Lineage bodies and the creator (a new lineage set, `LINEAGE_KEYS`, portraits, `SHOW_PEAKSMEN_IN_CREATOR`) | `verify_skinned_lineages`, `verify_crag_born`, `verify_tribal_uniform --out-dir=<dir>`, `verify_glb_assets --require-gameplay-rig`, `verify_campaign_ui` (default and `--large-ui`), and the Caves set with `--chieftain-lineage=<key>` for the new lineage |
| Skin, face and portraits (`unit_look.gd`, the merged-mesh palette, `live_portrait.gd`, `villager_portraits.gd`, the creator's look controls) | `verify_chieftain_look --out-dir=<dir>`, `verify_living_tribe`, `verify_skinned_lineages`, `verify_crag_born` (with `--out-dir` and `--check-default-roster`), `verify_tribal_uniform --out-dir=<dir>`, `verify_role_kits`, `verify_glb_assets --require-gameplay-rig`, `verify_first_person_pov`, `verify_equipment_system`, `verify_opening_tutorial`, `verify_wild_bands`, Saves and UI, Living systems, `verify_valley_assets`, and `verify_cave_expedition` and `verify_opening_cavern` with `--chieftain-skin=dark --chieftain-face=ochre_mask` |
| Tribal uniform and attire (`crag_born_trial.gd` uniform, `GameState.tribal_attire_for()`, `convert_to_faction()`) | `verify_tribal_uniform --out-dir=<dir>`, `verify_skinned_lineages`, `verify_role_kits`, `verify_equipment_system`, `verify_living_tribe`, `verify_crag_born`, `verify_wild_bands`, plus Saves and UI |

### Suite options

| Suite | Options |
|---|---|
| `verify_campaign_ui` | `--large-ui` (110% scale); repeat at 1280×720 and 1920×810 for layout work |
| `verify_farming_taming` | `--crop-jobs`, `--large-ui`, `--skinned-tribesman-trial`, `--procedural-roster` |
| `verify_first_person_pov` | `--skinned-tribesman-trial` |
| `verify_physical_combat` | `--phase5` runs the Weapon Bench with pointer input at 90%. Repeat with `--phase5 --large-ui` for 110%. Both cases capture locked, short, craft and equip states and test all bench recipes. Use `--k1h-only` separately for ladder and Armory selector coverage. |
| `verify_physical_combat` | `--phase4` checks all 27 imports and captures physical grips, paired knife cuts and the normal K1h left cut. The runner supplies `--out-dir` for JPEGs. Use `--k1j-blades-only`, `--k1j-weapons-only`, `--k1h-only` and `--k1i-only` separately for motion, crafting and throws. |
| `verify_crag_born` | `--check-default-roster`, `--procedural-roster` |
| `verify_skinned_lineages` | `--procedural-roster` |
| `verify_map_fog` | `--large-ui` |
| `verify_audio_system` | `--combat-cues` |
| `verify_opening_cavern` | All runs drive New Game through the creator, room lessons, F9/F10/Continue, hire and orders, emergence and the Campfire via Build. The script resumes the saved pen to refuse Barrius of Ugh and found without him, and starts fresh campaigns for Skip and the Valley choice. `--capture-review` records both views and alternates the contextual button and key routes. |
| `verify_boss_mechanics` | With the runner's `--out-dir`, captures the boss bar, rings and lanes using live overworld, Hollow Jaw, Waking Hollow and Arena actors. Checks phase gates, guard, dash, terrain cover, encounter bounds, F9/F10 and title Continue. |
| `verify_combat_mobility` | The runner’s `--out-dir` writes the player roll, double jump and plunge in both views, plus NPC poses in the valley and Waking Hollow. The suite drives input, damage, cooldown, bounds and landing checks. |
| `capture_waking_hollow_rooms` | Run with `-Realtime`. `--frames=N` (default 120) measured frames per view at each of the ten stations; writes `<room>-<view>.png` and `room_tour.json` (wall, GPU and render-CPU ms, draw calls, primitives, near lights) to the run's `cap` folder |
| `capture_overworld_audit` | `--capture-review`, plus `--seasons=0,3`, `--hold-frames=<n>`, and `--stations-file=<path>`, which replays the stand and aim poses from an earlier run's `cap/stations.json` so before and after frames match (Job 16). Each run writes `audit_log.csv`, `stations.json` and `matrix_evidence.md` |
| `capture_r3_sample` | `--capture-review`. The 6R R3 sample (Job 17) on seed 17394 at noon: camp 0 at the gameplay camera in both views, close worker-band views of the Campfire, Storage Mound, Lodge and Crafting Pit, the Deer saddle close up (ridden and bare, third and first person), Azhdarchid and Teratorn fit, and a 9-role lineup over the uniform at tiers 1 and 2. All beside a fixed adult Crag-Born scale reference. Writes `approach_report.csv`, `frame_times.csv` and the `R3 APPROACH`, `R3 SADDLE`, `R3 LINEUP` and `R3 FRAMES` lines. Pass marker `R3 SAMPLE CAPTURE COMPLETE (29 captures)` |
| `verify_wild_bands` | `--capture-review` records a Peaksmen encounter and exports the seeded site data; with `--out-dir=<absolute dir>` it also writes a joined Peaksman in uniform and every region's first band camp by day, evening and night (24 images) |
| Any New Game suite | `--chieftain-lineage=<key>` (for example `peaksmen`) sets the QA Chieftain's lineage; only `PLAYABLE_LINEAGES` are accepted, and the `QA Chieftain` line names it. `--chieftain-skin=<tone>`, `--chieftain-face=<preset>` and `--chieftain-attire=<id>` set the Chieftain's look and the starter attire the same way |
| `verify_chieftain_look` | `--out-dir=<absolute dir>` (required) writes the lineage look sheets at 12 m and head height, the in-play Chieftain in both views, the live portraits and the stock-and-live portrait sheet |
| `verify_tribal_uniform` | `--out-dir=<absolute dir>` (required) writes the A/B gameplay, close and attire sheets |
| `benchmark_campaign_frames` | Run `--scenario=custom-caps` or `custom-600`, `custom-1500`, `custom-3000` individually. Use 45 warmup and 180 samples. Require contact for each and `CAMPAIGN FRAME BENCHMARK COMPLETE`. Headless needs `--fixed-step` plus engine `--fixed-fps 60`. Use rendered wall frames for cap decisions. For a separate first-person run use `-Realtime` with `--scenario=chieftain-melee --k1j --warmup=45 --samples=180`. Require `MELEE first-person=true k1j=true`, positive hits and damage during sampling, and the same completion marker. The on-foot Stone Spear faces a stationary hostile warrior at camp. This run has no Job 37 ceiling. |
| `verify_host_actions` | Isolated Crown Ridges solo host and local guest controller. Require `HOST ACTIONS VERIFICATION PASSED`, then the N1 gates and full solo regression set on Forward+. |
| `verify_player_slots` | Fresh isolated QA data. Mounts solo Crown Ridges, exercises both Transfer buttons, two local command contexts, simultaneous Rally, Follow, Warhorn, saved guest identity and legacy v5. Require `PLAYER SLOTS VERIFICATION PASSED` and repeat `verify_campaign_save`. |
| `verify_custom_battles` | Needs an empty campaign slot (run-case's fresh data). Run default and `--large-ui` with separate `--out-dir=<absolute dir>` folders. Check title → builder → both natural endings, results against live unit counts, keyboard rematch with identical setup, orders, Rally, blocked drawers and Build, teardown, Continue and byte identity. Pass marker `VERIFICATION PASSED (N checks)` |
| `verify_o4b_pacing` | `--opening=guided`, `--through-day=N`, `--time-scale=N` |
| Any suite | `--faith-enabled` turns the Job 29 Faith switch back on for the run, so the Faith drawer, income, patrons and tenets are live again. Suites that assert Faith branch on the switch; the patron-maths fixtures in `verify_campaign_save` and `verify_combat_wounds` turn it on for themselves |
| Any suite | `--combat-debug` enables optional K1j physical combat & Tier A body diagnostics (`scripts/debug/combat_diagnostics.gd`), loading `addons/debug_draw_3d/` on demand if installed (default off; excluded from release exports). Optional sub-flags: `--combat-debug-side=right\|left`, `--combat-debug-layers=weapon,trail,contact,limits,body`, `--combat-debug-hud=full\|compact\|off`, `--combat-debug-xray`, `--combat-debug-trace`. See [Debug Draw 3D review](reviews/DEBUG_DRAW_3D_DIAGNOSTICS_REVIEW.md). |
| `verify_time_harness` | `--time-scale=8` |
| `benchmark_campaign_frames` | `--scenario=battle`, `battle-30`, `battle-off`, `wild-bands`, `--fixed-step`, `--warmup=N`, `--samples=N`; run with `-FixedFps 0 -DisableVsync` (or `-Realtime`) for frame times |

## Script catalogue

Every script in [scripts/tools](../scripts/tools/), by how it is used. Names drop the `.gd` suffix.

**Active V1 and core gates.** Run the matching gate set above on every change in their area.

| Area | Scripts |
|---|---|
| Gathering and scenery | `verify_q5a` (campaign captures, six HUD sizes, cap and gamepad X), `verify_player_gathering`, `verify_solid_props`, `verify_standing_gate`, `verify_world_economy` |
| Chieftain and combat | `verify_combat_mobility`, `verify_boss_mechanics`, `verify_chieftain_combat`, `verify_downed_combat`, `verify_tactical_combat`, `verify_combat_feedback`, `verify_combat_wounds`, `verify_npc_melee`, `verify_projectile_impacts`, `verify_first_person_pov`, `verify_equipment_system`, `verify_arena_trials` |
| Caves | `verify_opening_cavern`, `verify_cave_expedition`, `verify_cave_threshold`, `verify_shrine_encounter`, `verify_cave_persistence` |
| Campaign, saves and UI | `verify_campaign_save`, `verify_campaign_ui`, `verify_custom_battles`, `verify_opening_tutorial` (valley start), `verify_perks_leveling`, `verify_overhaul_progression`, `verify_colony_upkeep`, `verify_diplomacy_leaders`, `verify_audio_system`, `verify_map_fog`, `verify_warband_rally` |
| Mounts and flight | `verify_mounted_units`, `verify_farming_taming`, `verify_flight`, `verify_flight_pov`, `verify_sky_scouts`, `verify_rival_mounts` |
| World and simulation | `verify_world_systems`, `verify_travelling_groups`, `verify_distant_colonies`, `verify_raid_types`, `verify_o4b_pacing`, `verify_o4b_pressure`, `verify_overhaul_grounding` |
| Living systems | `verify_living_tribe`, `verify_living_valley`, `verify_living_wilderness`, `verify_seasonal_festivals`, `verify_long_campaign` |

**Specialized and asset gates.** Run when their system or assets change, or for a release sweep.

| Area | Scripts |
|---|---|
| Assets and rigs | `verify_glb_assets`, `verify_valley_assets`, `verify_skinned_lineages`, `verify_crag_born`, `verify_flintmask_scout`, `verify_settlement_assets`, `verify_role_kits`, `verify_o9_building_styles`, `verify_wildcard_promotions`, `verify_tribal_uniform`, `verify_chieftain_look` |
| Terrain, routes and navigation | `verify_crown_ridges`, `verify_phase1_nav`, `verify_overhaul_navigation`, `verify_overhaul_terrain`, `verify_overhaul_layout`, `verify_o4b_reload_navigation`, `verify_o10_crossings`, `verify_river_fish_weir`, `verify_distance_rings` |
| Input and timing | `verify_o5e_arena_controls`, `verify_time_harness` |
| Performance and captures | `benchmark_campaign_frames`, `benchmark_simulation`, `capture_overworld_audit`, `capture_hollow_jaw_rollout`, `capture_waking_hollow_rooms`, `capture_r3_sample` |

**Legacy one-off probes and generators.** Kept for reproducing earlier gates; not part of any regression set. `asset_showcase` (scene capture), `audit_river_fords`, `bake_overhaul_heightfield`, `build_g1_gallery`, `build_g2_gallery`, `build_g3_review` (with `o10_g3_manifest.json`), `build_gv_review`, `extract_cave_clips`, `overhaul_layout_drafts`, `overhaul_opening_probe`, and the staged-project lineups `verify_dinosaur_lineup`, `verify_wildcard_models` and `verify_wildlife_lineup`.

**Shared helpers.** Loaded by other scripts and not run directly: `verify_harness` (isolated data check, focus-safe held keys, unit placement and lookup, fixed reaction targets), `time_harness`, `travel_time` and `voice_test_tones`.

## Known baseline exceptions

The [22 Dec Linux review](reviews/LINUX_BASELINE_2026_12_22.md) records current coverage for the historical audio, title and asset issues below. On fixed-step runs, use `Harness.wait_for_launch` for the asynchronous title transition. It yields wall time to terrain preparation and fails explicitly after 120 seconds. Keep the frame cap and require the pass marker.

These failures reproduce on a clean baseline and are not regressions unless their behaviour changes.

- **Shader-cache save line.** Godot 4.3 sometimes logs `ERROR: Condition "f.is_null()" is true.` at `shader_rd.cpp:474 _save_to_cache` when it fails to write a shader to the run's fresh cache folder. The count varies from run to run (0 to 11 in Job 12), a default-leader `verify_cave_threshold` logs it too, and the ENV_V2 reviews record it. It is engine noise, not a game failure. Rerun a case if you want a clean log.

- **Job 8 Wild Bands frame target.** The matched Crown Peaks result is a provisional Job 8 baseline exception, for the owner to confirm in [playtest Session 8](PLAYTESTS.md#8-wild-bands). At 1600×900 Forward+ Vulkan, both clean `d92ac9e` and Job 8 exceeded 16.7 ms on 38/180 frames. Job 8's own runs ranged from 27 to 46, and Job 9 measured 56 with a wall median of 14.9 ms ([Job 9 review](reviews/JOB_9_WILD_BANDS_LIFE_REVIEW.md#verification)). Job 12, with band camps, measured 51 and 46 (wall medians 15.3 and 14.9 ms) ([Job 12 review](reviews/JOB_12_PEAKSMEN_LOOK_REVIEW.md#verification)). The benchmark retains its 0/180 threshold and raw exit status. [Job 8 review](reviews/JOB_8_WILD_BANDS_CORE_REVIEW.md#verification)
- **Driver crashes.** Runs that exit `-1073741819` after `error -10` lines in `godot.log` came from the development PC's 2021 AMD Vulkan driver. It was updated on 7 Dec 2026 (31.0.21927.6001, Vulkan 1.3.260). If they return, check the driver before the game code and rerun.
- **`verify_warband_rally`** exits `0` with all 50 checks and can log Vulkan buffer allocation errors while its render loop is disabled for reload.
- **`verify_downed_combat`** flaked on its clean-stab movement pin and Pelt Mantle stagger thresholds (3 of 8 runs on `c1c28de`, 2 of 3 on `2c97a60`) because of random spawn stats and the random hit-stun roll. Fixed in the verifier at `9bd0f19`; it passed 3 of 3 since. See the [downed combat follow-up](REFACTOR.md#downed-combat-follow-up).
- **`verify_world_systems`** "A chieftain Charge order lets the live warband hit a shrine raider" fails intermittently on the clean `c1c28de` baseline.
- **`verify_projectile_impacts`** failed its Slateback leg shot (0 HP) from `dfba8df` (14 Dec) until 15 Dec 2026: once the hit-zone attachments snapped onto their bones, a fixed drop under the body centre passed between the legs. The shot now aims at the posed leg marker (13 checks pass).
- **`verify_living_tribe`** on `d92ac9e` expected 64 elder portraits after the catalog grew to 68. Job 8 verifies both genders for every catalog entry and derives the expected total from that catalog.
- **`verify_opening_tutorial`** stopped at the Shaman Shack step up to Job 4. Job 5 rewrote the wood gathering in `overhaul_opening_probe.gd`, which builds the Shack, and let the verifier's F press wait for the swing to finish. The old stop's exact cause was not isolated, and it still happens. On 10 Dec "Shaman's Healing Shack built at Level 1" failed in 1 of 3 runs on clean `d92ac9e`, 3 of 11 on Job 8 and 3 of 5 on Job 9, always on Day 1 before any midnight; a probe showed no Shack blueprint was placed at all. A full pass is 101 checks. Job 8 also failed once, in 1 of 11 runs, at "Pressing [E] near subdued feral delivers them to Healing Shack" with every earlier check passing. It did not recur in 8 probe runs that would have dumped the scene, and its cause is unknown.
- **`verify_audio_system`** fails "KEY_F triggers javelin_throw SFX" (1 of 295 checks) on the clean `f562dfa` checkout and in all three Job 6 runs (7 Dec 2026).
- **`verify_equipment_system`** failed three stagger checks from Job 15b (11 Dec) until 15 Dec 2026: the test hit the Chieftain inside his roll's 0.24 s dodge frames, which ignore the hit by design. It now lands the hit after them and also checks that a hit inside them is evaded (333 checks pass).
- **`verify_opening_cavern`** Bone-Tooth checks failed at random from Job 4 to Job 7b (10 Dec). Two causes, both fixed in the verifier:
  - "The guard key turns the thrust" (7.1 of 12 lands; 5 of 40 recorded runs, clustered in time). In third person a raised guard faces the ground point under the real mouse cursor, and mouse motion swings its aim. A cursor resting on the wrong side of the test window turned the guard away, so the full thrust landed. A probe that turned the guard away reproduced 7.1 exactly. `_pin_guard` now faces a raised guard at him. This is also the likely cause of the 8 Dec run where every parry delay was a HIT.
  - "A strike in his thrust recovery lands" (he kept 160 health; 5 of 40 recorded runs, and 2 of 11 after Job 6). Each player swing lets a facing warrior roll an open, guard or parry stance in `UnitCombatAI.prepare_melee_defense`, apart from his scripted guard. A parry roll blocked the strike, and "He stays in the spatial index while he fights" then failed with it, because it also needs him hurt. `_strike_boss` now holds his stamina at zero while his guard is held off. The two Job 6 failures used the Braided body, but the default Chieftain failed the same way. See the [Job 6 review](reviews/JOB_6_CREATE_YOUR_CHIEFTAIN_REVIEW.md#what-the-evidence-covers).
- **`verify_audio_system --voices`** intermittently fails the third-person inspection clicks and the Inspector's "Send to Shaman Shack" button (4 December at `5860b96`, 8 Dec); the reruns passed.
- **`verify_cave_expedition`** intermittently fails "Raised shelf crest is reachable" and "Shelf has stable height" for one water stage (8 Dec, DAMP); the rerun passed 161 checks.
- **Screenshot stalls.** A capture run can wait on `frame_post_draw` until the frame limit and exit `0` without its pass marker (seen in `verify_campaign_ui` on 30 Nov and 7 Dec, and `verify_first_person_pov` on 7 Dec). Treat a missing pass marker as a failed run, and rerun it.
- **`verify_overhaul_grounding`** fails intermittently.
- **`verify_settlement_assets`** places only the first building of each batch at `71ee6c2` (8 Dec, clean worktree): "FORAGER_LODGE/CRAFTING_PIT can be placed" (settlement) and "SHAMAN_SHACK/WEAPON_RACK/BARRACKS can be placed" (warband). **`verify_farming_taming`** fails its seven crop-field checks, from "Farmer sows an empty field" to "The Farmer hauls the crop to camp". Both suites log these without the `FAIL ` prefix, so grep `stderr.log` for `^ERROR`.
- **Garbled captures.** On 8 Dec every Forward+ capture came back as scrambled blocks, in the wildlife lineup and in a settlement-prop probe alike, while the checks themselves passed. Treat such a capture as a machine fault, not an asset fault.
- **Rig and kit suites at `bd19626`** (9 Dec): `verify_skinned_lineages`, `verify_crag_born`, `verify_role_kits`, `verify_valley_assets`, `verify_first_person_pov` and `verify_settlement_assets --batch=warband` failed because the verifiers predated later game changes. Their checks now follow the game, and the six suites pass. The causes, by commit:
  - `e000ba1` (unarmed start): new warriors start `UNARMED` with an empty stockpile, so the verifiers stock gear and equip it through `GameState.equip_unit_weapon`/`equip_unit_armor`. A villager armed this way keeps offhand `NONE`: no buckler, since only the leader can equip an offhand. Unarmed workers carry their trade tool (`sync_profession_gear`). This commit also made an unarmed Shaman's cast play the fist `Attack` clip; that was fixed in `crag_born_trial.gd`, which now keeps `specialist/ShamanCast`.
  - `ad0ed8d` (GA work clips): work states play `ga/Work_*` clips.
  - `08858f5`: casualties play `village/downed_crawl` and `village/death_fall_back`. A third of colonists wear curated outfit bodies, and curated children are modelled at child height (age scale 1.0). The roster check keeps spawning until all six lineage bodies appear, and it frees repeated bodies to stay under the 80-person ceiling.
  - O18 (`6af7608`): Archers and Javelineers hold a 0.28 s draw or aim (`ga/Combat_BowDraw`, `v2/RangedThrow`) before they release.
  - `d093fe1` (V2 wildlife): bodies use species-named skinned meshes and 0.63 s Bite clips. The V2 Reedjaw's hit zones stay below 0.64 m, under a chest-high first-person swing, so the side-swing check uses a deer.
  - `verify_crag_born` "Hit reaction" and "Thrust applies normal human armor mitigation" also failed at random. The thrust's random hit-stun swapped `Hit` for STUNNED, and `NpcMeleeSwing.aimed_bone` aimed at the head 6% of the time, which changes the damage. The test enemy now has stun immunity, and the verifier seeds the RNG before the thrust.
- **Owner review (9 Dec, not failures):**
  - V2 wildlife bite timing: Boar, Slateback and Sabertooth deal damage on the frame their Bite starts, but their jaws open widest at 0.43 s, 0.43 s and 0.23 s. Reedjaw's 0.16 s `attack_windup` lands before its widest point at 0.23 s.
  - Unarmed Builders, Shamans and Trainees no longer show their mallet, adze, ritual charm or buckler offhands.
  - The Gear Rack (`WEAPON_RACK`) description says warriors visit it to equip crafted gear, but no unit behaviour uses the rack. Gear comes from the armory and `try_equip_from_stockpile`.
  - `verify_role_kits` logged `shrine_rules.gd::leader_fell: Cannot convert argument 2` (a deferred call) and still passed. Fixed in Job 37: the deferred call passes the leader's instance ID.
- **`verify_colony_upkeep`** fails "Housing alone leaves an unarmed Forager at work", "Creating a Spearman consumes one stockpiled spear" and "H mobilises a Shaman with a work kit and no stockpile withdrawal" (26 passed) and stops without its pass marker, on clean `3edb190` and on Job 29 alike (13 Dec). Cause not traced.
- **`verify_river_fish_weir`** fails its east-bank LMB placement. **`verify_map_fog`** fails its malformed exploration data case.
- **`verify_arena_trials`** previously timed out after "T and LMB" placement. Job 15a aligns the click with a clear footprint and uses the placed pit for the later checks. The full suite passed 137 checks. [Run record](reviews/JOB_15A_BOSS_MECHANICS_REVIEW.md#verification)
- **Found 10 Dec at `d60e339`, cause not yet traced.** Each fails the same way with and without `41e8ffb`. The suites were not run between their last pass on 1 Dec and 10 Dec, so the breaking commit is somewhere in that range.
  - **`verify_o4b_reload_navigation`** fails 8 WARM checks: "four groups finished via production movement and campaign updates", group 1's return leg and delivery by leg, defenders #30 and #36 reconciled, survivor #48 returned and its outpost work resumed, and survivor #49 returned. It last passed at `20cf8d1`.
  - **`verify_overhaul_progression`** fails "Harvest and build the second hut and Storage Mound". It last passed at `6af7608`.
  - **`verify_world_systems`** sometimes stalls a "Walked <road> POI gap" check at the 61 s cap: forest on 29 Nov, ridge twice on 30 Nov, badlands on 10 Dec, about 1 run in 20. A rerun passes.
- **`verify_o4b_pacing --opening=guided`** no longer stalls after Day 1 (Job 34, 14 Dec). Exhaustion is a soft cap, and the guided player sleeps at 23:54 once the day is sampled. The stall had a second cause: the harness always stood south of a pickup, and on some seeds (1545921681) a roaming feral stood in reach there. A feral in reach always takes Interact, so the Level 1 food-offer refusal swallowed every press. The harness now stands on the side away from the nearest feral. It still never fights: on 14 Dec a run built a Campfire and two huts, reached 78 XP, then lost its idle Chieftain at 18:17 on Day 2, so its save was refused. Read milestones as unmeasured until the harness defends itself.
- **Found in Job 37 (16 Dec), the same on Godot 4.3 and 4.8:**
  - **`verify_crag_born`** fails "The same colonist walks in the guard stance after the role change" and "Imported guard resumes GuardIdle after thrust": the guard is playing `village/set_bundle_down`. Cause not traced.
  - **`verify_distant_colonies`** fails "Full vs Simplified Faction 2 parity".
  - Every run logs about 230 `Parameter "material" is null` lines from `warm_regional_bodies` (`crag_born_trial.gd:298`), and resource leak warnings at exit.
- **`verify_rival_mounts`** stalled its charge on Godot 4.8 in 3 of 6 runs (Job 37): a palisade of the rival camp stood on the straight line to the foe spawned 12 m east, and on 4.3 the rider's arc happened to curve past it. The verifier now picks a clear 18 m lane (3 of 3 on 4.8). The game's own weakness stays open: a mounted charge aims straight at its target and can stall on a palisade.
- **`benchmark_campaign_frames --scenario=battle-30`** stops before sampling ("no contact attacks").

## Isolated household homes candidate (31 December, Little Steve)

Use Godot 4.8 and isolated QA APPDATA, never the normal campaign slot. The candidate is opt-in using `--household-homes`. The native fixture `verify_household_homes.gd` supports 30/45/60 residents; `--ui=1 --load=1` exercises native interaction and save/load. Use `verify_household_continue.gd` with the prior isolated 30_02 save and its household-results.json for cold title Continue, and `--lifecycle=1` for native wanderer recruitment and death/slot release. `regional_capital_preview.gd --region=home --fortify=1 --defence-tier=2 --household-homes` qualifies the native expanded model capital. Legacy K1i/K1j checks use no household flag. See [household review](reviews/HOUSEHOLD_HOMES_REVIEW.md) for actual receipts, the retained initial UI scale failure and corrected cold Continue, exact source checksums and limits. Outdoor resting anchors only (solid huts); other seven expanded regional layouts are not qualified. No campaign default switch.
