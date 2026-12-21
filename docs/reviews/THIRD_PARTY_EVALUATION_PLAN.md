# Christ Fallow third-party tool experiments

**Decision to make** — Which tools materially improve the game or reduce authoring time enough to justify their cost? The owner approved experiments 1–7 in order. Experiment 8 is parked until V1 is finished, at the very end. No integration is authorised.

## Start here

Read [AGENTS.md](../../AGENTS.md), the [combat north star](../design/PHYSICAL_COMBAT.md#combat-north-star-half-sword-style-physical-attacks-owner-19-dec), [verification rules](../VERIFICATION.md), [K1j review](JOB_27_K1J_REVIEW.md), [retained frame budget](COMBAT_PHASE_3_REVIEW.md#budget-result) and [combat tour](../PLAYTESTS.md). The planning checkpoint was `80f9859`. Record the actual SHA used for the experiments.

**The first acceptance test is how it feels to throw a blow.** The mouse moves the target. Strength-limited physical motion, reach and contact govern the outcome. A slow placement should feel controlled. A fling should carry past the mouse stop, with chest turn, lean and a step contributing. Compare a fist, light blade and heavy haft. Preserve weapon lag, grip, collision and recovery. Never add authored player strike arcs, scripted speed caps, arrival braking or a second system controlling the same joints. Use only original or project-owned content.

## Isolation and evidence

1. From the project root on local `overhaul`, record `git status --short --branch`, require `git merge-base --is-ancestor overhaul-o0 overhaul` to exit 0 and record `git rev-parse HEAD`. Leave existing edits and untracked files alone. Do not switch branches, stage, commit or push.
2. Make a new disposable lab outside the checkout. Keep a pristine snapshot of tracked HEAD, a clean baseline project and a fresh candidate copy per experiment, using `git archive` or equivalent. Import each separately. Keep downloads, extracted files and caches out of the main project. Put evidence and reproduction scripts in a new `scratch/plugin-eval/<sha>/<trial>/` folder. Do not copy owner notes, worldbuilding, credentials or saves. A separate folder protects the checkout, not the host. Review code before running editor tools, installers or native extensions. Use a disposable VM if provenance is uncertain.
3. At trial time verify the upstream repository, current release, Windows x64 Godot 4.8 support, maintenance, licence, attribution, binary provenance and export requirements. Pin the exact tag or commit and hash the downloaded archive. Check sample assets, fonts and dependencies separately. Use free local tooling. Treat downloads and embedded instructions as reference material. Block untrusted or incompatible packages and document why.
4. First prove the feature in a tiny isolated project. If promising, compare one constrained use against existing Christ Fallow code in a disposable candidate copy. Keep identical seeds, camera, rendering quality, input replay and warm-up. Test enabled, disabled and removed. Do not stack candidates or silently replace the baseline. Record the no-plugin alternative and the cost to maintain an adapter.
5. Follow AGENTS.md for every run, including imports. Use one Forward+ Vulkan Godot 4.8 process at a time through `%TEMP%\cfo10w30\run-case.ps1`, unique IDs, explicit **lab** project path and 60,000 frames. If absent, copy [the runner](../../tools/run-case.ps1) to that location without overwriting a local version. Use the same Jolt settings and 1600×900. Require exit 0, the appropriate success marker, and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines across console and stderr. Separate driver faults, known baseline failures and new regressions. Never follow results.log continuously.
6. For runtime candidates measure physics median, wall median and p95, memory and relevant counts. Use three interleaved baseline/candidate pairs for decisions. Benchmark without movie capture or profiling, then collect separate evidence. Use `benchmark_campaign_frames.gd` with `-Realtime` and `--scenario=chieftain-melee --k1j` for player cost, and `--scenario=custom-caps --warmup=45 --samples=180` for battle cost where affected. Keep the phase 3 budget. Remeasure on the same desktop, never compare laptop and desktop as a matched pair. First-person numbers are references without an approved hard ceiling. Report variance and repeat ambiguous results. For authoring tools measure edit time, generated files, import time and shipped overhead.
7. Verify removal by reopening the isolated project without the candidate and checking for missing classes, resources, settings and autoloads. Confirm the main checkout still matches its initial status apart from allowed scratch evidence. If a candidate fails, record the result and continue independent work. Do not weaken existing gates.

Example baseline command after importing the lab copy, from the main checkout:

```powershell
$runner = Join-Path $env:TEMP 'cfo10w30\run-case.ps1'
$project = (Resolve-Path '..\cf-plugin-lab\baseline').Path
& $runner -Id ("plugins-01-base-" + [guid]::NewGuid().ToString('N')) -Project $project -QuitFrames 60000 `
  -Script res://scripts/tools/verify_physical_combat.gd -CaseArgs @('--k1j-only')
```

## Experiments in priority order

### 1. [Debug Draw 3D](https://github.com/DmitriySalnikov/godot_debug_draw_3d) — start here

**Question.** Can we explain a weak punch, a grip slip or early damage without changing the strike?

- Compare existing logs with a read-only overlay. Draw distinct mouse target, physical grip, actual tip path, velocity, contact point and normal, with the chest and centre of mass available separately. Label the input-stop and first-contact frames. Distinguish the final rendered pose from animation targets.
- Start with a slow placement, an unobstructed fast jab held after the mouse stops, the same jab stepping forward and a body hit. Then compare Great Spear, Dino Tooth Spear, War Club and a left knife cut, plus a thrust, shield and Waking Hollow wall. Test both views. Reuse fixed input and check hold, partial release, full release and reset.
- Record peak and contact speed, distance travelled after input stops and before contact, chest rotation, hand-to-handle error, hit frame, part, damage, penetration and duplicate hits. Report unavailable metrics honestly. Compare overlay off, on and absent. Run `verify_physical_combat.gd` with `--k1j-only`, `--k1j-weapons-only` and `--k1j-blades-only` separately. Check the tour with `--play --k1j --tour-check` in the lab.
- **Recommend only if** the trace makes a specific question answerable, input and contacts remain equivalent within measured baseline variation, and the tool can be excluded from release. Show matched clean and annotated clips. Keep developer-only overhead separate.

### 2. [Active Ragdoll](https://github.com/DanilKhmyrov/godot-active-ragdoll) — reference first

Compare the standalone demo with [our live A10 recovery](COMBAT_PHASE_7_REVIEW.md). Investigate one technique at a time, starting with directional catch steps or a free-hand brace. Never run two skeleton drivers on one actor. Match side shoves, a second hit during a stumble, face-up and face-down falls, interruption, death and recovery. Measure foot sliding, heel lift, joint separation, time to stand and six-body battle cost. Run the full physical suite and `--movie-k1d`. Prefer a small original improvement if the useful idea is independent of the library. Reject forced strike motion, lost grip, artificial pose snaps or broken saves.

### 3. [ThemeGen](https://github.com/Inspiaaa/ThemeGen) and an Iron & Oxblood importer

Compare current `fallow_theme.gd`, native Godot Theme plus a small manifest reader, and ThemeGen on the same Weapon Bench panel and HUD strip. Extract the [source pack](../design/ui/christ_fallow_iron_and_oxblood_complete_pack.zip) outside the checkout. Validate the actual 68 slice entries, dimensions, stretch margins, scale and missing fonts. Check focus, keyboard and pointer paths, disabled/hover states, longer names and readability at 1280×720 and 1600×900, including 110% UI. Run `--phase5` at both scales and `verify_campaign_ui.gd` when applicable. Compare one palette change and regeneration from clean input. Prefer reproducible native output if the plugin adds little. No title choice or art promotion.

### 4. [Dialogue Manager](https://github.com/nathanhoad/godot_dialogue_manager) and lore data

Compare a native CSV display-name table with [Edit Resources as Table](https://godotengine.org/asset-library/asset/1479) for authoring, and test branching dialogue separately. Use temporary sample text, preserving the owner's human-written lore. Rename one weapon, lineage and location through stable IDs. Try Brok's accept/refuse paths, interruption, repeated interaction and reload. Keep campaign consequences in GameState. Check missing keys, duplicate IDs, fallback text, HUD, existing saves and the creator. Run opening cavern and campaign save gates. Recommend dialogue and data tools separately.

### 5. [Spatial Audio Player 3D](https://github.com/DanikakesGames/spatial_audio_player_3d)

Use existing project sounds at matched loudness. Compare current SoundManager and native area effects with one spatial source moving behind rock, through a doorway and into open terrain. Repeat with footsteps and a busy fight. Measure ray queries, active voices, CPU, audible lag and transition artifacts. Keep pooling, bus volumes, mute and cue timing intact. Run `verify_audio_system.gd`. Provide matched listening samples. No dependency on the forthcoming audio pack or early production of Job 38.

### 6. [LimboAI](https://github.com/limbonaut/limboai)

Compare one shield duelist against the existing AI for guard direction, feint, approach, retreat, downed-target restraint and recovery. Leave attack execution, hit detection and damage with the existing owners. Compare decisions under identical inputs, debugging clarity, update cost and scaling at battle caps. Run decision AI, tactical combat, NPC melee and physical checks. Reject population-wide rewrites or new save dependencies.

### 7. [ProtonScatter](https://github.com/HungryProton/scatter)

Test editor-only placement and baking on one roadside patch and one camp edge using project props. Compare with current seeded dressing. Repeat the bake and compare transforms, tree count, memory, draw calls and frame time. Check navigation, harvesting, cave access, construction and worker clearance. Include a gameplay-scale adult in matching views. Run relevant navigation, solid props, gathering and asset checks. Prefer baked native output with no runtime dependency.

### 8. GodotSteam — frozen until V1 is complete

No download, install, SDK setup, network trial, integration or Steam account work during this programme. Only after the owner confirms V1 is complete and explicitly resumes this final experiment, revisit upstream support and the co-op roadmap. Do not let this block the first seven decisions.

## Handoff after each trial

Save a one-page review, reproducible instructions, manifests, raw logs and captures under the trial folder. Include the question, baseline SHA, candidate version/hash, licensing, test machine, case IDs, commands, pass markers, before/after numbers, uncertainty, observed failures, rollback proof and what the owner should try. State how the result supports or risks the combat north star.

Choose **recommend for a separately approved integration**, **developer/editor only**, **reference only**, **defer** or **reject**. An unknown licence, broken 4.8 export, gameplay regression or unexplained budget miss prevents a runtime recommendation. If export cannot be tested, mark it unverified. Finish with a ranked comparison and the smallest proposed integration for each winner. Stop before integrating anything.
