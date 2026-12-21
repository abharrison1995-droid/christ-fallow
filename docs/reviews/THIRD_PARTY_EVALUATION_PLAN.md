# Christ Fallow third-party tool experiments — Revision 2

[Independent assessment of Revision 1](THIRD_PARTY_EVALUATION_ASSESSMENT.md) · [Desktop readiness](#phase-0-desktop-readiness) · [Experiments](#experiments-in-priority-order)

**Decision to make** — Which tools materially improve the game or reduce authoring time enough to justify their cost? The owner approved experiments 1–7 in order. Experiment 8 is parked until V1 is finished, at the very end. No integration is authorised.

## Start here

Read [AGENTS.md](../../AGENTS.md), the [combat north star](../design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec), [verification rules](../VERIFICATION.md), [K1j review](JOB_27_K1J_REVIEW.md), [retained frame budget](COMBAT_PHASE_3_REVIEW.md#budget-result) and [combat tour](../PLAYTESTS.md). Revision 1 was published at `625441a`. Record the actual SHA used for the experiments.

**The first acceptance test is how it feels to throw a blow.** The mouse moves the target. Strength-limited physical motion, reach and contact govern the outcome. A slow placement should feel controlled. A fling should carry past the mouse stop, with chest turn, lean and a step contributing. Compare a fist, light blade and heavy haft. Preserve weapon lag, grip, collision and recovery. Never add authored player strike arcs, scripted speed caps, arrival braking or a second system controlling the same joints. Use only original or project-owned content.

## Phase 0 desktop readiness

Spend the first 30 minutes on triage. Record a seven-row readiness table before running any candidate. Mark each **ready**, **blocked** or **uncertain** with evidence and the next check. Time limits guide spending. Record unresolved questions instead of assuming a pass.

1. Check upstream releases, last maintenance, licence and attribution for code, dependencies and example assets, Windows x64 support on the actual Godot 4.8 build, export needs and available binaries. Check both native extensions (Debug Draw 3D and LimboAI) early. Record URLs, pinned tags or commits, archive hashes before execution, size per binary, total addon size, Git growth and shipped footprint. Apply the 25 MB file limit and account separately for `assets/` (300 MB temporary, 200 MB before V1). A separate directory does not isolate the host. Review downloads before running code. Skip untrusted packages. Use free local tools.
2. Record engine build, Jolt settings, OS, GPU, driver, matching Windows export templates and terrain tile availability. Compare the installed runner with [tools/run-case.ps1](../../tools/run-case.ps1), including height tile handling. Copy it into `%TEMP%\cfo10w30` if absent. Preserve any installed version. Confirm it targets the requested lab and uses the same terrain source in both arms. Record missing templates as an export blocker. They need to be visible in the effective isolated environment.
3. Establish a clean, imported baseline and a passing combat smoke test. Verify the actual viewport in captures. For 1280×720 try `-GodotExtra @('--resolution','1280x720')`, then verify dimensions because the runner already supplies 1600×900. If ignored, use a lab-only window size setting before UI construction and verify again. Never claim a resolution from command arguments alone.
4. Save the table, baseline SHA, runner hashes, smoke result and unresolved blockers in `scratch/plugin-eval/<sha>/00-readiness/`. A missing export template need not block a diagnostic study. Hold runtime adoption decisions until export is proven.

## Reproducible lab

Start in the main checkout on `overhaul`. Record status and preserve all existing work. This PowerShell example creates independent local clones of tracked files, with no lab commits or connection back to the working repository. Keep the recorded SHA constant throughout the programme. Use a new candidate directory for each experiment.

```powershell
$ErrorActionPreference = 'Stop'
$source = (Get-Location).Path
git status --short --branch
if ((git branch --show-current) -ne 'overhaul') { throw 'Expected overhaul' }
git merge-base --is-ancestor overhaul-o0 overhaul
if ($LASTEXITCODE -ne 0) { throw 'Unexpected ancestry' }
$sha = git rev-parse --verify HEAD
if ($LASTEXITCODE -ne 0) { throw 'Missing HEAD' }
$lab = Join-Path (Split-Path $source -Parent) ("cf-lab-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $lab | Out-Null
function New-FallowLabCopy([string]$Name) {
    $dest = Join-Path $lab $Name
    git clone --no-local --single-branch --branch overhaul $source $dest
    if ($LASTEXITCODE -ne 0) { throw 'Clone failed' }
    git -C $dest remote remove origin
    if ($LASTEXITCODE -ne 0) { throw 'Could not disconnect clone' }
    if ((git -C $dest rev-parse HEAD) -ne $sha) { throw 'Source moved' }
    if (git -C $dest status --porcelain) { throw 'Unexpected lab changes' }
}
New-FallowLabCopy 'baseline'
$project = Join-Path $lab 'baseline'
$runner = Join-Path $env:TEMP 'cfo10w30\run-case.ps1'
```

Import each fresh copy separately following [Verification](../VERIFICATION.md#rules) with `--headless --editor --path <lab> --import`, fresh lab-only application data and no other Godot process. Keep imports separate from scripted cases because the runner always adds `--script`. Check import logs and status. Preserve the clean baseline. After the standalone proof, use e.g. `New-FallowLabCopy '01-debug'` in the same session. Never open the owner project with a candidate installed.

### Rendered cases

Run one Godot 4.8 Forward+ Vulkan process at a time through the shared runner with a unique ID, explicit lab path and 60,000 frames. Run each command separately and inspect its result before continuing. Restore both application data variables after each invocation or use a fresh PowerShell process. The tour writes smoke notes inside the lab.

```powershell
& $runner -Id ("plugins-fist-" + [guid]::NewGuid().ToString('N')) -Project $project -QuitFrames 60000 `
  -Script res://scripts/tools/verify_physical_combat.gd -CaseArgs @('--k1j-only')

& $runner -Id ("plugins-tour-" + [guid]::NewGuid().ToString('N')) -Project $project -QuitFrames 60000 `
  -Script res://scripts/tools/combat_playtest.gd -CaseArgs @('--play','--k1j','--tour-check')
```

Require `exit.txt` equal to 0, the suite marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines across both `console.log` and `stderr.log`. The examples require `PHYSICAL COMBAT VERIFICATION PASSED` and `COMBAT TOUR VERIFICATION PASSED` respectively. Keep command.txt and case IDs. Never follow results.log continuously. Separate AMD `error -10` followed by exit `-1073741819` from gameplay failures.

Recheck [known exceptions](../VERIFICATION.md) on the pinned SHA. Historical reports include the audio KEY_F javelin cue (1/295), intermittent voices, the first-person standing shadow and Chieftain parry. Repeat unchanged baseline and candidate cases and report every outcome. Historical failures never count as passes.

## Decision gates for each experiment

1. **Standalone proof** — Spend up to an hour on the smallest relevant feature in a separate minimal project with the same engine and physics. Record its source and hash. Stop early for incompatible binaries, unclear rights, duplicated functionality with no plausible gain, a required core rewrite or a second joint driver. Defer unresolved issues and proceed to independent trials. No plugin stacking.
2. **Matched comparison** — For promising candidates test one use in a fresh clone against the existing system and the smallest native alternative. Match seeds, input, camera, quality and warm-up. Compare absent, enabled, disabled and removed. Use the same desktop throughout. Exercise buttons and hotkeys through state and HUD. Measure authoring time, regeneration, migration effort and maintenance for editor tools.
3. **Performance** — For runtime decisions run three interleaved baseline/candidate pairs without capture or profiling. Use `scripts/tools/benchmark_campaign_frames.gd` with `-Realtime`, `--warmup=45 --samples=180` and either `--scenario=chieftain-melee --k1j` or `--scenario=custom-caps` as applicable. Require the benchmark completion marker, contact at each cap and positive first-person hits and damage with K1j active. Retain the phase 3 budget. First-person figures are comparative. Record physics median, wall median and p95, draw calls and counts. Sample the Godot process working set at the same intervals in separate matched runs and report median and peak MiB. Record cold-cache spikes and repeat ambiguous results. Use `-SeedCachesFrom` only for separate matched diagnostics with the same seed cache.
4. **Removal and export** — Remove the addon, reopen cold and rerun the affected checks. Inspect missing classes, autoloads, resources, stale imports and settings. Compare lab status and diffs. For developer tools build from a clean lab without the addon, inspect Windows package contents and confirm startup without its DLLs, debug scripts or scratch evidence. Editor disablement alone proves nothing about export. For runtime candidates test an enabled Windows export as well. Record missing tests as unverified.
5. **Review** — Save evidence under `scratch/plugin-eval/<sha>/<trial>/`. Keep all downloads and working projects outside the checkout. Compare source status with the start. Leave owner notes, worldbuilding and saves untouched. No staging, commits, pushes or production integration during experiments.

## Experiments in priority order

### 1. [Debug Draw 3D](https://github.com/DmitriySalnikov/godot_debug_draw_3d) — start here

**Question.** Can we explain a weak punch, a grip slip or early damage without changing the strike?

- Compare existing logs with a read-only overlay. Draw distinct mouse target, physical grip, actual tip path, velocity, contact point and normal, with the chest and centre of mass available separately. Label the input-stop and first-contact frames. Distinguish the final rendered pose from animation targets.
- Start with a slow placement, an unobstructed fast jab held after the mouse stops, the same jab stepping forward and a body hit. Then compare Great Spear, Dino Tooth Spear, War Club and a left knife cut, plus a thrust, shield and Waking Hollow wall. Test both views. Reuse fixed input and check hold, partial release, full release and reset.
- Record peak and contact speed, distance travelled after input stops and before contact, chest rotation, hand-to-handle error, hit frame, part, damage, penetration and duplicate hits. Report unavailable metrics honestly. Compare overlay off, on and absent. Run `verify_physical_combat.gd` with `--k1j-only`, `--k1j-weapons-only` and `--k1j-blades-only` separately. Check the tour separately via `scripts/tools/combat_playtest.gd` with `--play --k1j --tour-check` in the lab.
- **Recommend only if** the trace makes a specific question answerable, input and contacts remain equivalent within measured baseline variation, and the tool can be excluded from release. Show matched clean and annotated clips. Keep developer-only overhead separate.

Use an optional, late-bound observer with no addon symbols in gameplay code. Verify the extension’s actual API before binding. Sample final bones via `Skeleton3D.skeleton_updated` without forcing a flush. Label physics and visual samples by frame. Check thin lines and labels with the PSX effect active. Show whether a weak hit came from the input, physical motion, contact or rendered grip.

### 2. [Active Ragdoll](https://github.com/DanilKhmyrov/godot-active-ragdoll) — reference first

Compare the standalone demo with [our live A10 recovery](COMBAT_PHASE_7_REVIEW.md). Investigate one technique at a time, starting with directional catch steps or a free-hand brace. Never run two skeleton drivers on one actor. Match side shoves, a second hit during a stumble, face-up and face-down falls, interruption, death and recovery. Measure foot sliding, heel lift, joint separation, time to stand and six-body battle cost. Run the full physical suite and `--movie-k1d`. Prefer a small original improvement if the useful idea is independent of the library. Reject forced strike motion, lost grip, artificial pose snaps or broken saves.

Audit `physical_body.gd` first. Document existing capture steps, Jolt motors and the 12-bone rig. Compare lateral and backward shoves, weight transfer after a miss, weapon mass, foot planting, free-hand bracing and secondary impacts. Inspect backward collapse through A10 heel lift frame by frame. Keep the demo standalone. Only prototype a small original technique in the lab if it addresses a measured deficit without changing the player's drive. Require a visible improvement in the selected behaviour without degrading the other cases.

### 3. [ThemeGen](https://github.com/Inspiaaa/ThemeGen) and an Iron & Oxblood importer

Compare current `fallow_theme.gd`, native Godot Theme plus a small manifest reader, and ThemeGen on the same Weapon Bench panel and HUD strip. Extract the [source pack](../design/ui/christ_fallow_iron_and_oxblood_complete_pack.zip) outside the checkout. Validate the actual 68 slice entries, dimensions, stretch margins, scale and missing fonts. Check focus, keyboard and pointer paths, disabled/hover states, longer names and readability at 1280×720 and 1600×900, including 110% UI. Run `--phase5` at both scales and `verify_campaign_ui.gd` when applicable. Compare one palette change and regeneration from clean input. Prefer reproducible native output if the plugin adds little. No title choice or art promotion.

Inventory per-node overrides in `weapon_bench.gd` before timing. Count edits needed to move them into theme variations for both alternatives. Compare the brief with the slice manifest, installed fonts and final import sizes. Test existing fonts before considering Cinzel and account for lossless imports, mipmaps and the V1 budget. Require regeneration without hand repairs, interaction parity at both scales and a measured authoring benefit.

### 4. [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) and lore data

Compare a native CSV display-name table with [Edit Resources as Table](https://godotengine.org/asset-library/asset/1479) for authoring, and test branching dialogue separately. Use temporary sample text, preserving the owner's human-written lore. Rename one weapon, lineage and location through stable IDs. Try Brok's accept/refuse paths, interruption, repeated interaction and reload. Keep campaign consequences in GameState. Check missing keys, duplicate IDs, fallback text, HUD, existing saves and the creator. Run opening cavern and campaign save gates. Recommend dialogue and data tools separately.

Use Godot CSV translations with stable keys and `tr()` as the native control. Compare a small custom table and a resource editor, including the cost of converting display fields from `GameData` dictionaries to `.tres`. Keep internal identifiers and save keys unchanged. Require portrait, disabled-reason, mouse, 1–4, Esc, world-input blocking and `ChieftainProfile.REPLY_DELAY` parity. A naming tool must round-trip edits without changing gameplay. A dialogue tool must earn its cost against the existing dialogue box.

### 5. [Spatial Audio Player 3D](https://github.com/DanikakesGames/spatial_audio_player_3d)

Use existing project sounds at matched loudness. Compare current SoundManager and native area effects with one spatial source moving behind rock, through a doorway and into open terrain. Repeat with footsteps and a busy fight. Measure ray queries, active voices, CPU, audible lag and transition artifacts. Keep pooling, bus volumes, mute and cue timing intact. Run `verify_audio_system.gd`. Provide matched listening samples. No dependency on the forthcoming audio pack or early production of Job 38.

Build a lab-only native control with an area reverb bus and one occlusion ray. Force rapid reuse of pooled effects and voice players between cave and outdoors. Log filter resets, bus growth and stale tails. Compare terrain and rock on layer 1 with streamed props on layer 5, including streaming boundaries. Test default, `--combat-cues` and `--voices` separately. Reject stale acoustics, lost cues, runaway buses or unexplained cost under load.

### 6. [LimboAI](https://github.com/limbonaut/limboai)

Compare one shield duelist against the existing AI for guard direction, feint, approach, retreat, downed-target restraint and recovery. Leave attack execution, hit detection and damage with the existing owners. Compare decisions under identical inputs, debugging clarity, update cost and scaling at battle caps. Run decision AI, tactical combat, NPC melee and physical checks. Reject population-wide rewrites or new save dependencies.

Require repeatable seeded decisions on identical input, including weighted tasks. If the duel passes, run `custom-1500` with a decision instance and blackboard for each eligible melee fighter in the lab. Record actual participating counts, nodes, memory and tick cost before checking all caps. Require a concrete decision or authoring gain within budget. A single duel cannot prove scaling.

### 7. [ProtonScatter](https://github.com/HungryProton/scatter)

Test editor-only placement and baking on one roadside patch and one camp edge using project props. Compare with current seeded dressing. Repeat the bake and compare transforms, tree count, memory, draw calls and frame time. Check navigation, harvesting, cave access, construction and worker clearance. Include a gameplay-scale adult in matching views. Run relevant navigation, solid props, gathering and asset checks. Prefer baked native output with no runtime dependency.

Use a small editor heightfield proxy for a fixed site. Export deterministic transform data into a lab adapter for `SettlementProps` or `RegionalDressing`. Keep runtime MultiMesh batching, seasonal colour, streamed solid footprints, walker-grid blocking and dynamic clearance. Do not bake scene nodes into `main.tscn`. Require repeatable placements, intact seasonal and collision behaviour and a measurable authoring benefit. Retain the settlement triangle limits.

### 8. GodotSteam — frozen until V1 is complete

No download, install, SDK setup, network trial, integration or Steam account work during this programme. Only after the owner confirms V1 is complete and explicitly resumes this final experiment, revisit upstream support and the co-op roadmap. Do not let this block the first seven decisions.

## Handoff after each trial

Save a one-page review, reproducible instructions, manifests, raw logs and captures under the trial folder. Include the question, baseline SHA, candidate version/hash, licensing, test machine, case IDs, commands, pass markers, before/after numbers, uncertainty, observed failures, rollback proof and what the owner should try. State how the result supports or risks the combat north star.

Choose **recommend for a separately approved integration**, **developer/editor only**, **reference only**, **defer** or **reject**. An unknown licence, broken 4.8 export, gameplay regression or unexplained budget miss prevents a runtime recommendation. If export cannot be tested, mark it unverified. Finish with a ranked comparison and the smallest proposed integration for each winner. Stop before integrating anything.
