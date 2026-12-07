# Christ Fallow — Engineering Handoff (30 November 2026)
Historical snapshot from `659a9a5`. [Active document](../HANDOFF.md)


Read the resume section first. Then read the overhaul plan for the current phase, and the engineering guide for runtime rules. [Overhaul plan](pre-v1/OVERHAUL_PLAN.md) · [Agent guide](../../AGENTS.md) · [Roadmap](pre-v1/ROADMAP.md)

---

## Resume development

**Gate G2 is approved. O5, O6, and O7 are complete at their local checkpoint tags.** On 25 November 2026, the owner accepted the Crown Ridges playable blockout (`overhaul-o3`). O0, O1, O2, O13, and O4a (`overhaul-o4a`) are complete. The owner accepted O4b on 26 November 2026 (`overhaul-o4b`). On 27 November 2026, Phase O5 (`C6` 30-versus-30 60 fps battle gate, `--procedural-roster` retirement, and full O5 verification sweep) closed cleanly and was tagged `overhaul-o5`. On 28 November 2026, Phase O6 (`M1–M26`, `W22`, `W38` — hide-and-ochre World Map with Valley/District/Close zoom bands, 3-state fog and persistent `last_known_camps`, `MapRoutePlanner` with dotted unknown stretches and foot/mounted ETA, 3D smoke-column `WaypointBeacon` + auto-travel, `MapAlerts`, `80 m` / `150 m` Valley Radar with edge arrows, keyboard controls, legend preference, Diplomacy jump, Reduced Motion, and Arena rules) passed the full M25 Forward+ Vulkan matrix and O6 regressions ([O6 ledger](#o6-map-ui-verification)). The owner approved the zoom-band captures and `overhaul-o6` points to `a33c33a`. On 28 November O7 completed seeded placements, shrines, landmark effects, and eight regional apexes. [O7 verification](#o7-world-systems-verification) On 24 November the owner approved Crown Ridges at G1, all 13 GA-V voice takes, and the knockback table. The WAVs, import metadata, and manifest from `510aec3` are integrated.

- On 28 November 2026, the owner approved the Gate GV staged preview at `20ff98d` and requested future improvements for water crossings, shrine fanfare, and terrain object variation. [GV follow-up work](OVERHAUL_O0_O10.md#gv-follow-up-work)
- The qualified GV runtime package landed on local `overhaul-assets` at `a7029e5`. Applying that commit’s exact change to `overhaul` passed the integration preflight. [Promotion qualification](#gv-promotion-qualification)
- The owner approved the first O8 crossing and terrain prototypes on 28 November 2026. O8 must supply extra terrain props for each of the eight Crown Ridges environments, and O10 must show them in the G3 region captures. [O8 review](#gv-promotion-and-o8-follow-up) · [G3 review criteria](pre-v1/OVERHAUL_PLAN.md#o10--world-dressing-gate-g3)
- The owner also approved the remaining six O8 environment sets. The asset lane committed all 18 supplemental terrain props and three crossing meshes at `c0049e0`. [Six-environment review](#o8-six-environment-terrain-prototypes)
- The owner approved the four revised O9 families and closed Gate GB visual review. The complete 17-building set and import sidecars are committed on local `overhaul-assets` at `794f85a`. [Art revisions](#gate-gb-art-revisions)
- The owner confirmed the five technology choices.
- `overhaul-assets` was merged in `09b6d5b`, which brought in the published asset contracts.
- **Post-overhaul roadmap (O14–O16) documented as Proposed:** Phases [O14 (Living Tribe)](pre-v1/LIVING_TRIBE.md), [O15 (Living Valley)](pre-v1/LIVING_VALLEY.md), and O16 (Living Wilderness, deferred) are formalized at the end of [OVERHAUL_PLAN.md](pre-v1/OVERHAUL_PLAN.md#o14--the-living-tribe-proposed) with architecture and verification specs; queued on the post-overhaul roadmap after O5–O12 (owner noted interest in keeping O14–O16 on the roadmap).

[O0 steps](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes) · [O0 exit](OVERHAUL_O0_O10.md#o0-exit)

### O0 status

| Step | Status on 24 November 2026 (all done) | Record |
| --- | --- | --- |
| 1. Release baseline | Done. `main` is tagged `pre-overhaul` at `2b29ca4`, and RC2 is parked. | [Pre-O0 decisions](OVERHAUL_O0_O10.md#before-o0-starts) |
| 2. Legacy baseline | Done. Every benchmark and verifier passed on the 760 m valley. | [Results](PERFORMANCE_PRE_O11.md#o0-legacy-baseline) |
| 3. Save version 5 | Done. O0 introduced v5 and the read-only incompatible-save label. O3 raised the compatibility floor to v5 Crown Ridges. | [CampaignSave](../../scripts/core/campaign_save.gd) |
| 4. Test time harness | Done. Verifiers can jump or simulate game days and estimate travel times. | [TimeHarness](../../scripts/tools/time_harness.gd) · [TravelTime](../../scripts/tools/travel_time.gd) |
| 5. Asset contracts | Done. The asset agent published them on `overhaul-assets`, which was merged into `overhaul` in `09b6d5b`. The contract validator passes 88 of 88 staged exports. | [Gameplay review](OVERHAUL_O0_O10.md#o0-step-5--gameplay-review-of-the-draft-asset-contracts) |
| 6. Binary policy | Done. The owner chose a size budget in plain Git. A pre-commit hook enforces it. | [Budget rules](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes) · [Checker](../../tools/check_binary_budget.ps1) |
| 7. Spike S1, terrain | Done. Build custom chunked terrain in O2. | [Results](PERFORMANCE_PRE_O11.md#o0-spike-s1--terrain) |
| 8. Spike S2, navigation | Done. Build a hierarchical portal navigator with 256 m clusters in O2. | [Results](PERFORMANCE_PRE_O11.md#o0-spike-s2--navigation) |
| 9. Spike S3, distant colonies | Done. Build colony records driven by the live rules, and travelling groups as route agents. | [Results](PERFORMANCE_PRE_O11.md#o0-spike-s3--simplified-colonies-and-travelling-groups) |
| 10. Spike S4, combat physics | Done. Keep GodotPhysics3D, with lazy hit zones and world-only ragdolls. | [Results](PERFORMANCE_PRE_O11.md#o0-spike-s4--combat-physics) |
| 11. Spike S5, wound visuals | Done. Place wounds in eight rest-space slots per unit. | [Results](PERFORMANCE_PRE_O11.md#o0-spike-s5--wound-visuals) |

### Visual review decisions (26 November 2026)

- **Arena controls.** The owner selected layout B. O5e uses left click to attack, `I` to inspect, right-drag to look, `F` for javelins, and `G` then `1–5` to issue warband orders. Run the planned Arena trials with A as the baseline and teach B in the opening tutorial. [Control spec](pre-v1/CURRENT_FEATURES.md#binding-alternatives-to-prototype)
- **Map and world art.** The owner liked the map and radar preview, Awakening Valley and Sunbough Forest blockouts, and all eight G3 dressing references. Use the reviewed references. The owner approved the final map zoom-band captures. On 29 November 2026 the owner selected Candidate B for G3 and approved its captures on 30 November 2026. W30 passes for travel. On 30 November 2026 the owner accepted the settlement and battle misses as an exception. [W30 status](#o10-w30-profiling-and-fixes) [O6](pre-v1/OVERHAUL_PLAN.md#o6--map-ui) · [G3](pre-v1/OVERHAUL_PLAN.md#o10--world-dressing-gate-g3)
- **Riding.** The owner liked the current Deer, Boar, and Mammoth rides and asked for Triceratops after Mammoth, then a flying mount. The approved [O11 design](pre-v1/O11_DESIGN.md) settles the unlocks, flying species, and rider eligibility. [O11](pre-v1/OVERHAUL_PLAN.md#o11--mounted-units)

### Next actions

1. **Check the checkout.**
   - Run `git status --short --branch`. `git merge-base --is-ancestor overhaul-o0 overhaul` should exit `0`.
   - In a fresh clone, install the pre-commit hook with `.\tools\install_git_hooks.ps1`, and run `& $godot --headless --editor --path . --import` before any Forward+ run.
2. **GV, O8 and O9 runtime assets are integrated.** Commits `a7029e5`, `c0049e0` and `794f85a` came into `overhaul` with the O10 merge. [GV qualification](#gv-promotion-qualification) · [O9 approval](#gate-gb-art-revisions)

3. **O10 is complete and merged.** Candidate B, "Waymarks and Weather", is in `overhaul` (fast-forward from `codex/o10-candidate-b` at `a533860`), with the settlement work from `codex/o10-settlement`. The owner approved G3 and the W30 exception on 30 November 2026. The owner approved the local `overhaul-o10` tag on 30 November 2026 with Rally's driver errors as a known issue. Nothing is pushed. [Overhaul sweep](#overhaul-sweep-after-the-o10-merge)
   - **Travel passes W30.** The merged build (`mg1-tr`, 20,000 samples) measured 11.4 / 16.0 / 42.4 ms (median / p95 / max) with no hitch over 50 ms and 649 samples over 16.7 ms. [Travel hitches](#travel-hitches)
   - **Settlement and battle miss W30, and the owner accepted both misses as an exception on 30 November 2026.** On the merged build, settlement wall medians are 29.0, 31.1 and 29.0 ms, and battle wall medians are 18.0, 17.9 and 17.5 ms, against 16.7 ms (`mg1` to `mg3`). [Merged build](#merged-build) · [Remaining misses](#remaining-misses)
   - **Next:** continue O11 from step 3. Its first two steps are merged. [O11 merge checks](#o11-merge-checks)
   - Keep O14–O16 queued after O12. [Candidate B review](#o10-gate-g3-candidate-b) · [Combined verification](#o10-candidate-b-with-staged-colony-release) · [Crossing review](#o10-crossing-readability)
4. **Continue O11 Mounted Units.** The owner approved the design on 30 November 2026. [Design](pre-v1/O11_DESIGN.md) Steps 1 and 2 (mount rules and data at `7199690`, Levels 13 and 14 at `483dee6`) merged into `overhaul` at `18d9766`. The later steps are not built and no agent is assigned. Run only one Godot Vulkan job at a time across the worktrees. [Checks](#o11-merge-checks) · [O11 scope and exit](pre-v1/OVERHAUL_PLAN.md#o11--mounted-units) · [Mount rules](../../scripts/core/farming_rules.gd) · [Current riding verifier](../../scripts/tools/verify_farming_taming.gd)
5. **Day 2 wipe-out fix and UI/UX v2 landed on `overhaul` (30 November 2026).** Commit `373044e` resolved the Day 2 raid timer, return-leg disengage, ranged kite speed, and guided pacing defense bugs (3/3 Day 2 probe survival, Day 5 guided pacing `pop=64` / `level=5`, and 6/6 regression suites passing). Commit `7e79aab` implemented `Bone Ledger v2` and `War Drum Obsidian v2`, fixing the `campaign_ui --large-ui` Inspector/squad-bar overlap and passing all 11 UI/gameplay suites (`verify_campaign_ui` at 90%, 110%, and 1366×768, `opening_tutorial`, `map_fog` at 90%/110%, `warband_rally`, `first_person_pov`, `combat_feedback`, `farming_taming`, `world_systems`). [Details](#o11-merge-checks)

### GV promotion and O8 follow-up

The GV archive contains the 32 reviewed resources and their 32 Godot import sidecars. Every resource matches the reviewed SHA-256 and the bytes in the staged preview. The four existing wildlife imports retain identical sidecar settings and UIDs. The package projects 29.96 MiB under `assets/` against the 200 MiB budget. The isolated candidate passed qualification and the identical package landed on local `overhaul-assets` at `a7029e5`. Gameplay integration remains open.

On 28 November 2026, the owner approved the shingle shoal, stone causeway, and timber deck, plus a forked alder, willow and sedge, flowering tussocks, understory yew, a hollow log, and a split boulder. Blender 4.5 exported nine GLBs. Godot 4.3 loaded and instantiated all nine as meshes under Forward+ Vulkan in an isolated fixture. The shrine audition pairs the Wave 9 activation sprite and static variant with two activation takes and two victory takes from Wave 10. The victory ring and reward display are prototypes for O10. Open `%TEMP%\cf-o8\review\index.html` for the gallery. The review and Blender generator are also in `%TEMP%\cf-o8\O8-follow-up-review.zip`.

The ford audit samples each of seven authored crossings at 1 m intervals on three lanes. All 21 lanes are navigable in a straight line. Peak sampled depth is 0.346 m against the 0.8 m wading limit. Contact flags match across 1,153 wet samples. The other 18 samples are shoreline films within two height quantization units. The navigation regression also checks that deep river is blocked, Antler Ford is wadeable, and closing a ford reroutes to the next one.

```powershell
$gv = Join-Path $env:TEMP 'cf-gv'
$out = Join-Path $env:TEMP 'cf-o8-rerun'
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
$godot = $env:GODOT_EXE
New-Item -ItemType Directory -Force -Path "$out\ford", "$out\nav" | Out-Null
python -B .\tools\world_layout\package_gv_promotion.py "$gv\gallery\asset-manifest.json" "$gv\preview" "$out\GV-promotion.zip"
$env:APPDATA = "$out\ford"
$env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
& $godot --headless --path . --script res://scripts/tools/audit_river_fords.gd --log-file "$out\ford-audit.log" -- "--height-dir=$tiles"
$env:APPDATA = "$out\nav"
$env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
& $godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync --resolution 1600x900 --script res://scripts/tools/verify_overhaul_navigation.gd --log-file "$out\navigation.log" -- "--height-dir=$tiles"
```

| Check | Exit | Evidence in `%TEMP%\cf-o8` |
| --- | --- | --- |
| GV asset SHA-256, ZIP readback, and projected tree budget | `0` | `GV-promotion.zip` (`promotion-manifest.json`) |
| Ford depth, terrain flags, and straight-line navigation audit | `0` | `ford-audit.log` |
| Crown Ridges Forward+ Vulkan navigation regression (45 checks) | `0` | `navigation.log` |
| Blender exports and Godot Forward+ Vulkan fixture (nine GLBs) | `0` | `blender.log`, `godot-import-console.log`, `godot-models.log` |

### GV promotion qualification

The promotion preflight applies the ZIP to a fresh archive of the committed project in `%TEMP%`. The staging galleries are unnecessary for this run. The assembler validates the exact destinations, sidecars, archive hashes, and reviewed resource hashes before writing the candidate. In Godot, `--require-promotion` checks the 32 original resource hashes on disk, instantiates each imported GLB as a scene with a mesh, checks both OGG streams, and checks live scenery placement and looping ambience in the campaign.

```powershell
$qa = Join-Path $env:TEMP 'cfgvp-rerun'
$project = Join-Path $qa 'p'
$zip = Join-Path $env:TEMP 'cf-o8\GV-promotion.zip'
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
$godot = $env:GODOT_EXE
python -B .\tools\world_layout\prepare_gv_preview.py $project --promotion $zip
if ($LASTEXITCODE -ne 0) { throw 'Promotion assembly failed.' }
New-Item -ItemType Directory -Path "$qa\i", "$qa\g", "$qa\g\cap", "$qa\b", "$qa\b\cap" | Out-Null
$env:APPDATA = "$qa\i"
$env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
& $godot --headless --editor --path $project --import --quit --log-file "$qa\i\godot.log"
if ($LASTEXITCODE -ne 0) { throw 'Promotion import failed.' }
$env:APPDATA = "$qa\g"
$env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync --resolution 1600x900 --script res://scripts/tools/build_gv_review.gd --log-file "$qa\g\godot.log" -- "--height-dir=$tiles" "--out-dir=$qa\g\cap" --require-promotion --gallery-only
if ($LASTEXITCODE -ne 0) { throw 'Promotion gallery failed.' }
$env:APPDATA = "$qa\b"
$env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
& $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync --resolution 1280x720 --script res://scripts/tools/build_gv_review.gd --log-file "$qa\b\godot.log" -- "--height-dir=$tiles" "--out-dir=$qa\b\cap" --require-promotion
if ($LASTEXITCODE -ne 0) { throw 'Promotion playthrough failed.' }
```

The 28 November 2026 run used committed gameplay from `8060fc5` with the updated review verifier. The gallery loaded six dressing models, placed 20,321 instances, and mounted both regional audio loops. The playthrough completed Awakening, walked 1,180 m into Sunbough Forest in 189.02 simulated seconds, earned first contact, won Beast Onslaught, and landed a hit on the patrol.

| Check | Result | Evidence in `%TEMP%\cfgvp` |
| --- | --- | --- |
| ZIP assembly and negative cases | Exactly 32 resources and 32 sidecars applied. Extra entries, byte drift, and review-manifest drift were rejected before project creation. | `archive.log`, `p\gv-assets.json` |
| Fresh Godot 4.3 editor import | Exit `0` | `i\godot.log`, `i\console.log` |
| Forward+ Vulkan gallery | Exit `0`, 57 checks, 12 captures at 1600×900 | `g\godot.log`, `g\cap`, `g\contact.jpg` |
| Forward+ Vulkan playthrough | Exit `0`, 67 checks, 10 captures at 1280×720 | `b\godot.log`, `b\cap` |

The asset lane verified all 64 resource and import blobs in `a7029e5` against the ZIP. There are 56 added files and four replaced wildlife GLBs. Their existing sidecars retain their bytes and UIDs. The staged and full-tree budgets passed. `git merge-tree --write-tree --no-messages --merge-base a7029e5^ overhaul a7029e5` exited `0` and yielded exactly the 60 intended changed paths. The checkout was left on `overhaul`. The preflight log is `%TEMP%\cf-o8-biomes\gv-integration-preflight.log`.

### O8 six-environment terrain prototypes

The owner approved two supplemental props for each of the six remaining environments. The paired Blender renders show both models at local grade, with scaled repeats to show grouping. The gallery includes the approved Wave 10D references, 12 individual views, and six paired renders. Open `%TEMP%\cf-o8-biomes\review\index.html`. The portable archive is `%TEMP%\cf-o8-biomes\O8-six-environment-props.zip`.

Blender 4.5 exported all 12 GLBs at 246–998 triangles each, totaling 7,668 triangles. A Godot 4.3 Forward+ Vulkan fixture loaded all 12, checked two unique entries per environment, matched exported triangle counts and dimensions to within 2.5 cm, and verified the ground reference and visual-only nodes. The final fresh import and fixture exited `0`. The archive verified all 47 entries and includes the Blender generator, fixture, and logs. O10 will verify placements and route clearance in the campaign.

| Check | Evidence in `%TEMP%\cf-o8-biomes` |
| --- | --- |
| Blender 4.5 LTS exports and 18 renders | `blender.log`, `review\generate_o8_biome_props.py`, `review\models.json` |
| Godot 4.3 fresh import and Forward+ Vulkan fixture | `godot-import.log`, `godot-models.log`, `review\model-qa` |
| Gallery links and archive readback | `package.log`, `review\SHA256SUMS.txt` |

To reproduce the models, run `& $blender -b --factory-startup --python-exit-code 1 --python "$review\generate_o8_biome_props.py" -- "$out"` from PowerShell with `glbs` and `renders` created under `$out`. To run the fixture, copy `review\model-qa` to a new project directory, copy `models.json` to its root and the GLBs to `prototypes`, then run `& $godot --headless --editor --path $fixture --import --quit` and `& $godot --path $fixture --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync --resolution 640x430 --script res://verify_biome_props.gd`. Use separate fresh `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` paths for the two runs.

The asset lane promoted the approved 21 GLBs and 21 fresh sidecars at `c0049e0`, on top of the GV asset commit. Source hashes, import paths, UID uniqueness, and both binary budget checks passed. The asset tree is 31.30 MiB. Logs and blob hashes are in `%TEMP%\cfo8a-m6n_gq0g`. The three crossing meshes are visual prototypes for O10 placement.

### O9 building review

Open `%TEMP%\cfo9\review\index.html` for six lineage kits on all 17 building families, the eight regional palettes, and a four-stage damage example. The review uses 16 Wave 6 building exports and the Wave 10 Outpost in `%TEMP%\cfo9\p`. The asset-lane import and raw contract audit passed all 22 staged GLBs, including five optional plinth references. The gameplay foundation is terrain-sampled and visual only. Building collisions, pathing footprints, and v5 save fields are preserved. Builds without the staged O9 files continue to use their existing assets.

`verify_o9_building_styles.gd` passed 56 checks across 816 kit and region combinations, with 19 renders at 1600×900. It checks exact `FactionTrim` slots, Cave-Kin fallback, outpost construction stock, crop growth meshes, flat and sloping foundations, drawer and placement previews, building and navigation registration, and warm v5 damage and orientation recovery. `verify_glb_assets.gd --require-gameplay-rig` passed with the existing assets. The staged settlement, warband, farm, and standing gate checks passed. The first warband run used a prayer interval from the old campaign clock, which also failed with the existing assets. The corrected fixture passed. Logs are under `%TEMP%\cfo9\r04`, `lg1`, `s01`, `swfix`, `s03`, and `g01`.

```powershell
$qa = Join-Path $env:TEMP 'cfo9'
$project = Join-Path $qa 'p'
$run = Join-Path $qa 'rerun'
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
New-Item -ItemType Directory -Path $run,"$run\cap" | Out-Null
$env:APPDATA = $run
$env:CHRIST_FALLOW_QA_APPDATA = $run
& $env:GODOT_EXE --path $project --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync --resolution 1600x900 --script res://scripts/tools/verify_o9_building_styles.gd --log-file "$run\godot.log" -- "--height-dir=$tiles" "--out-dir=$run\cap"
```

### Gate GB art revisions

The owner accepted 13 of the 17 building families and asked for a spookier Shaman Shack, more weapons on racks, and stronger lineage variation on Watchtowers and Blood-Pit Arenas. The revised exports are staged in `%TEMP%\cfo9b\glbs`. The comparison stills are in `%TEMP%\cfo9b\review`. The staged project is `%TEMP%\cfo9b\p`. The four GLBs, source generators, and SHA-256 manifest are packaged in `%TEMP%\cfo9b\O9-GB-art-revisions.zip`.

- Shaman Shack adds an antlered skull, bone pendants, and an amethyst charm. A dim violet light and darker cloth reveal the decoration above the entry.
- Weapon Rack displays more distinct axes, javelins, clubs, flint blades, and hide shields. Its optional displayed weapon varies by lineage.
- Watchtower adds six upper-deck profiles with distinct crests and reduces brazier glare.
- Blood-Pit Arena adds rough gates and rear-flank silhouettes specific to each lineage, darker wood and earth, and ochre scarring. The authored floor, approach, and brazier mounts are preserved.

Run `python -B .\tools\assets\overhaul\verify_o0_contracts.py --dir "$qa\glbs"` with `$qa = Join-Path $env:TEMP 'cfo9b'`. `geometry.log` and `revision-manifest.json` record raw geometry comparisons and SHA-256s. For Godot, use the Gate GB commands above with `$project = "$qa\p"` and separate app data for each run. Run `verify_o9_building_styles.gd`, `verify_settlement_assets.gd -- --batch=warband`, and `verify_arena_trials.gd`, keeping the same Forward+ options and height tiles. The Arena verifier checks the imported O9 path when present and the existing asset path otherwise.

The final O0 contract audit passed all four GLBs, including triangle limits. The raw comparison preserved 53 base, collider, and gameplay-marker nodes. The new raised Arena details leave a 4.22 m clear centre approach. The fresh Godot import and all three sequential Forward+ runs exited `0`. Logs are `%TEMP%\cfo9b\i02\godot.log`, `r02\godot.log` (56 checks, 816 combinations), `war02\godot.log`, and `arena02\godot.log` (135 checks, including a rotated walk-through and warm and cold save reloads). The owner approved all four revised families. The asset lane committed all 17 approved GLBs and 17 import sidecars at `794f85a`. Hashes, UIDs, and budget passed. The asset tree totals 37.39 MiB. Evidence is `%TEMP%\cfo9gb\promotion.log`, `promotion-manifest.json`, `budget-staged.log`, and `budget-tree.log`.

### O10 crossing readability

The river and lake water shader reconstructs the opaque bed in world space. It shows submerged terrain and pebbles through a blue-green tint in the shallows and becomes opaque at the 0.8 m wading limit. Static ripple highlights work with Reduced Motion. The owner approved this water treatment and asked for the shingle to look like one natural path. The revised fords share a gently curving gravel bed with muted colour, soft edges, and a taper onto each bank. Small embedded stones follow the bed, with sparser stones just outside its edges. The stone palette uses the approved `world_crossing_shingle_mat.glb` materials when available. The approved stone causeway and timber deck are reserved for future routes that need support over deeper water.

The revised test project is `%TEMP%\cfo10s\p`. Assemble a new scratch copy using `git merge-tree --write-tree --no-messages --merge-base b120df1 overhaul 794f85a`, then archive the returned tree. The merge-tree preflight found the 136 exact paths from the three approved asset commits and no conflicts. The test run used the crossing changes overlaid onto that tree in scratch. The initial project and its tree log are `%TEMP%\cfo10\p` and `%TEMP%\cfo10\assets.log`. Use a fresh isolated import and the baked Crown Ridges tiles.

```powershell
$qa = Join-Path $env:TEMP 'cfo10s'
$project = Join-Path $qa 'p'
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
foreach ($case in @('verify_o10_crossings', 'verify_warband_rally', 'verify_overhaul_grounding')) {
    $run = New-Item -ItemType Directory -Path (Join-Path $qa ("rerun-" + $case))
    $cap = New-Item -ItemType Directory -Path (Join-Path $run.FullName 'cap')
    $env:APPDATA = $run.FullName
    $env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
    & $env:GODOT_EXE --path $project --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync --resolution 1600x900 --script "res://scripts/tools/$case.gd" --log-file "$env:APPDATA\godot.log" -- "--height-dir=$tiles" "--out-dir=$($cap.FullName)"
    if ($LASTEXITCODE -ne 0) { throw "$case failed." }
}
```

The initial crossing pass passed 29 checks. The chieftain walked 1,180 m across Antler Ford into Sunbough Forest, then crossed Antler Ford on a trained deer and dismounted on the opposite bank. Adjacent deep water still blocks travel. The 11 captures in `r4\cap` show the initial gravel placement at all seven fords, Antler Ford at eye level, deep river, and Lake Reedwater.

| Forward+ check | Result | Evidence in `%TEMP%\cfo10` |
| --- | --- | --- |
| O10 live crossing and captures | Exit `0`, 29 checks and 11 captures | `r4\godot.log`, `r4\cap` |
| Warband Rally with the same shingle placements | Exit `0`, 50 checks including three spearmen through a ford | `wr\godot.log` |
| Terrain grounding with the same shingle placements | Exit `0`, 20 checks including first-person and mounted grounding | `gr\godot.log` |

The revised gravel run passed 50 checks in `%TEMP%\cfo10s\r2\godot.log`. All seven beds have continuous gravel and 407–426 embedded stones, with coverage in all 14 shallow intervals and three open wading lanes per ford. The run checks pebble grounding, rejects stones in deep water, and repeats the full chieftain walk and the mounted crossing. The 12 captures are in `%TEMP%\cfo10s\r2\cap`. Use `ford_01-command.png` from each run for the previous and revised gravel comparison. The water shader is identical to the owner-approved version.

### O10 Gate G3 Candidate B

**Status.** The owner selected Candidate B for O10 art direction on 29 November 2026. The playable commit is `0b410d7` on local `codex/o10-candidate-b`, with worktree `C:\Users\Typhoon v1\Desktop\christ-fallow-o10-b`. It starts from gameplay commit `d9b1b1b` with the three approved asset commits `a7029e5`, `c0049e0` and `794f85a`, matching the shared O10 baseline `1896619`. The owner approved G3 on 30 November 2026 and the build is merged into `overhaul`. W30 passes for travel, and the owner accepted the settlement and battle misses as an exception. [W30 status](#o10-w30-profiling-and-fixes)

#### Art direction: "Waymarks and Weather"

Candidate B reads the valley as a travelled land. Roads carry the strongest dressing, and weather and wind shape how the props group.

- **Roads and verges.** Each region lines its roads with its own verge kit. Fine cover sits close to the road and larger silhouettes stand further back. Props gather into clumps with open ground between them, so nothing fills the view evenly. Every roadside POI has a backdrop behind it: one tall prop, one rock and four cover props. Vista POIs also get a stacked waymark cairn.
- **Camp approaches.** Every road into a colony has paired gateway groups on both sides, 72 m and 99 m out from the camp, with a waymark cairn between them. The player sees the settlement coming before reaching its buildings.
- **Landmarks and shrines.** Each landmark has a framed vignette sized to its kind, with the side that faces the road left open. Vistas also get a cairn. Shrines sit in a looser ring of regional stones, 9–12.5 m out, which keeps the approach and the interaction area clear. Non-signature landmarks have their grey blockouts re-skinned with regional props. The Splitstone Arch keeps its three colliders.
- **Regional character.** Each region uses its approved A1–A3 kit and its approved O8 extra props, all of which are placed in the world.

  | Region | Extra props | Grouping and atmosphere |
  | --- | --- | --- |
  | Awakening Valley | forked alder, flowering tussock, willow sedge | Oak groves, alder pairs on the verge, sedge along the river. Drifting pollen. |
  | Sunbough Forest | understory yew, hollow log, split boulder | Dense canopy, logs laid along the road, ferns on the riverbank. Light motes. |
  | Reedwater Shore | reed fans, cobble shelf | Wind-turned reed fans and cobble shelves on the lake margin. Spray. |
  | Earthroot Highlands | wind turf, flint scree | Wind-bent pine stands with scree fanned down the slopes. Blowing wind streaks. |
  | Embercrest Badlands | broken basalt, cooled lava | Basalt clusters and cooled flows beside the lava, with charred alders. Rising ash. |
  | Splitstone Canyon | layered ochre, sandstone chips | Stacked ochre slabs, ochre-tinted outcrops and chips at the cliff foot. Blowing dust. |
  | Crown Peaks | frost chert, alpine cushion | Frosted pines, wind-turned chert and cushion plants. Falling snow. |
  | Siltfen Marsh | root knees, grass hummocks | Drowned alders ringed by root knees, with hummock fields. Low mist. |

- **Ambience.** Valley and Forest play their approved OGG loops. The other six regions use seamless generated loops until their assets are promoted: shore swell and birds, ridge gusts and whistles, badlands rumble and crackle, canyon draft and hawk, peaks wind and settling rock, and marsh insects and frogs. A promoted OGG with the expected name replaces a generated loop without code changes. Ambience crossfades by the chieftain's region and follows the Ambience setting.
- **Shrine fanfare.** Approaching a shrine and cancelling its card stay quiet. Activation plays a short rising cue with a column of light and a ground ring. Victory plays a separate, brighter payoff with a stronger flash and an expanding ring. A failed or abandoned shrine plays no victory cue. Both cues use the SFX bus, so the Master and SFX volumes apply. Reduced Motion replaces the expanding ring and column with a static glow. The cues use procedural fallbacks that a promoted WAV replaces. The shrine lifecycle and the v5 save record are unchanged. A warm reload replays nothing.
- **Crossings.** The approved shallow and deep water treatment and the continuous gravel at all seven fords are unchanged. No route sample lies in deep water. Wherever a route passes through water, it is one of the seven fords or a marsh or lake shallow below the 0.8 m wading limit, and the same shader shows the bed. No route needed a bridge or causeway, so none was added.

#### G3 recheck after W30

On `28847fa`, the G3 review passed 91 checks (`g3w-checks`) and the gallery passed 58 checks and wrote 48 captures (`g3w-gallery`), both in `%TEMP%\cfo10w30`. Compared with the 29 November captures, I saw no change in terrain or dressing in the contact sheet. The four most different pairs showed changed mist, particles, unit positions and the home camp. The scripted opening places the home campfire differently in every gallery run, so the camp differs between runs. The contact sheet is `%TEMP%\cfo10w30\o10-g3-contact-sheet-28847fa.jpg`. The owner approved these captures on 30 November 2026.

#### Captures, clip and package

The [G3 manifest](../../scripts/tools/o10_g3_manifest.json) defines six views for each region: command, first person, vista, dusk or night, road or camp approach, and landmark. Both candidates used the approved GV camera coordinates and times of day for Awakening Valley and Sunbough Forest. Each worker set up the other six regions independently.

| Item | Location |
| --- | --- |
| Review page, contact sheet and mobile overview | `%TEMP%\cfo10b\review\index.html`, `g3-candidate-b-contact-sheet.jpg`, `g3-candidate-b-mobile-overview.jpg` |
| 48 manifest captures | `%TEMP%\cfo10b\review\captures` (from `%TEMP%\cfo10b\g3-gallery2\cap`) |
| Shrine clip with audio | `%TEMP%\cfo10b\review\g3-candidate-b-shrine-clip.mp4`, 16.8 s, H.264 with AAC audio. The 1600×900 source with PCM audio is `%TEMP%\cfo10b\g3-clip\shrine-clip.avi`. |
| Shrine activation and victory stills | `%TEMP%\cfo10b\g3-final3\cap\shrine-activate.png`, `shrine-victory.png` |

#### Commands

Use the baked tiles from `%TEMP%\cf-o4b-tiles` and a fresh isolated `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` for each run. Run Vulkan jobs one at a time. Both candidate workers share the GPU lock file `%TEMP%\cf-vulkan-gpu.lock`.

```powershell
$project = 'C:\Users\Typhoon v1\Desktop\christ-fallow-o10-b'
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
$run = New-Item -ItemType Directory -Force -Path (Join-Path $env:TEMP 'cfo10b\g3-checks')
$env:APPDATA = $run.FullName
$env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
$fw = @('--rendering-method', 'forward_plus', '--rendering-driver', 'vulkan', '--resolution', '1600x900', '--disable-vsync')
# G3 checks: dressing, clearance, POI cadence, ambience, atmosphere, shrine fanfare, crossings.
& $env:GODOT_EXE --path $project @fw --fixed-fps 60 --script res://scripts/tools/build_g3_review.gd --log-file "$run\godot.log" -- "--height-dir=$tiles" "--out-dir=$run\cap"
# 48 manifest captures.
& $env:GODOT_EXE --path $project @fw --fixed-fps 60 --script res://scripts/tools/build_g3_review.gd -- "--height-dir=$tiles" "--out-dir=$run\cap" --gallery-only
# Shrine clip with audio.
& $env:GODOT_EXE --path $project @fw --fixed-fps 30 --write-movie "$run\shrine-clip.avi" --script res://scripts/tools/build_g3_review.gd -- "--height-dir=$tiles" "--out-dir=$run\cap" --clip
# W30 travel case at default settings (no --fixed-fps). Each case uses a fresh APPDATA.
# Settlement: --quit-after 4000 ... --scenario=settlement --warmup=45 --samples=180
# Battle:     --quit-after 2000 ... --scenario=battle-30 --warmup=45 --samples=300
& $env:GODOT_EXE --path $project --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 --disable-vsync --max-fps 0 --quit-after 8000 --script res://scripts/tools/benchmark_campaign_frames.gd -- "--height-dir=$tiles" "--out-dir=$run\cap" --scenario=travel --travel-speed=24 --warmup=45 --samples=6000
```

Play the candidate from the title screen with `& $env:GODOT_EXE --path 'C:\Users\Typhoon v1\Desktop\christ-fallow-o10-b'`. A fresh checkout needs `& $env:GODOT_EXE --headless --editor --path . --import` first.

#### Results

All runs are in `%TEMP%\cfo10b\<run>`, with `console.log`, `stderr.log`, `godot.log` and `exit.txt`. The final code is the committed candidate. Each verifier below ran on it.

| Check on the final code | Result | Run |
| --- | --- | --- |
| G3 review: dressing, clearance, POI cadence, ambience, atmosphere, shrine fanfare, v5 save and crossings | Exit `0`, 91 checks, 0 failures | `g3-final3` |
| G3 gallery | Exit `0`, 58 checks, 48 captures | `g3-gallery3` |
| G3 shrine clip | Exit `0`, 5 checks, 16.8 s with audio at −19.5 dB RMS | `g3-clip` |
| O10 crossings | Exit `0`, 50 checks | `reg4-verify_o10_crossings` |
| O7 world systems, including POI walks at 48.7–49.9 s | Exit `0`, 134 checks | `reg4-verify_world_systems` |
| Map fog | Exit `0`, 123 checks | `reg4-verify_map_fog` |
| Warband Rally | Exit `0`, 50 checks | `reg4-verify_warband_rally` |
| Gameplay grounding | Exit `0`, all checks passed | `reg4-verify_overhaul_grounding` |
| Audio system | Exit `0`, 93 checks | `reg4-verify_audio_system` |
| GV review gallery | Exit `0`, 21 checks | `reg4-build_gv_review` |

The G3 review checks these points:

- Every region places its extra props.
- No dressing has collision except the Splitstone Arch.
- Nothing stands on a road, ford lane, site or blocking ground.
- Each roadside feature is within 6.1 m of its road.
- The main-road POI cadence stays in the 45–60 s window.
- Each region's ambience and atmosphere switch on in it, follow the Ambience setting and Reduced Motion, and recover.
- Approaching a shrine and cancelling its card play nothing.
- Confirming plays the activation cue.
- Winning plays the victory cue alongside the XP and reward.
- Leaving the 60 m area fails the trial without a victory cue.
- With SFX or Master at zero, no cue plays and the visuals remain.
- Reduced Motion gives a static glow.
- A v5 save adds no new fields, and a warm reload replays nothing.
- At each of the seven fords, the visible bed, the collider and the map route agree.
- The chieftain wades across on foot and rides across on a trained deer, and a three-spearman Rally crosses.
- Adjacent deep water blocks travel.
- No route sample lies in deep water.

**W30 at 1600×900, default settings.** Each case ran with Forward+ Vulkan, vsync off and no frame cap. The AMD Ryzen 7 5700U integrated GPU varied by up to 35% between runs, so each candidate run is shown beside a matched baseline run from the same session. The baseline is the shared commit `1896619` in a scratch worktree.

| Case | Candidate B, wall median / p95 / max ms | Matched baseline, wall median / p95 / max ms | Runs |
| --- | --- | --- | --- |
| Settlement | 93.2 / 151.0 / 229.1 (536k visible primitives) | 124.5 / 164.0 / 200.6 (403k) | `w30-final5-settlement`, `w30-base2-settlement` |
| Battle between two colonies (30 v 30) | 31.1 / 52.0 / 135.4 | 23.7 / 49.2 / 117.6 | `w30-final2-battle30`, `w30-base2-battle30` |
| Travel between regions at 24 m/s, home → peaks → ridge → home | 13.6 / 19.1 / 344.6 over 2,011 m | 12.8 / 18.2 / 385.2 over 2,190 m | `w30-final4-travel`, `w30-base3-travel7000` |

Earlier candidate samples on near-final code:

- Settlement: 88.7 / 144.7 / 158.2 ms (`w30-dress3-settlement`).
- Battle: 23.9 / 42.2 / 71.4 and 26.2 / 65.3 / 146.9 ms (`w30-dress3-battle30`, `w30-final-battle30`).

The first baseline runs, from the start of the session, gave:

- Settlement: 92.1 / 153.3 / 166.1 ms (`w30-base-settlement-234809`).
- Battle: 23.7 / 37.6 / 89.7 ms (`w30-base-battle30`).
- Travel: 11.8 / 16.5 / 387.4 ms over 1,702 m, without the return leg (`w30-base24-travel`).

**Travel hitches over 50 ms.** Candidate B had three and the baseline had six over the same route.

- **Ridge colony release.** Both builds hitch near (180, −2364), at 345 ms in the candidate and 385 ms in the baseline. Here the chieftain comes within 400 m of the ridge colony, and `ColonySimulation.release()` spawns its buildings and units in one frame. The benchmark's per-frame `TRAVEL HITCH` log locates each one.
- **Return to the home camp.** Both builds also hitch near (111, −85): 93 and 58 ms in the candidate, and 62, 98, 50 and 54 ms in the baseline. The cause was not investigated.

Candidate B removed two hitches of its own during the run:

- **Shader compilation on the road.** A 291 ms hitch came from compiling the dressing and particle shaders the first time they were seen. The dressing now draws each mesh and emitter once in front of the camera while loading.
- **Particle preprocess.** Hitches of up to 144 ms came from atmosphere emitters preprocessing their whole lifetime when a region changed. Emitters now fade in without preprocess. The gallery tool prewarms only the emitter for the shot, so the captures show the steady state.

#### Failed and unverified criteria

- **60 fps is not met.** Settlement and battle miss 60 fps in both builds on this host. The candidate's travel p95 is 19.1 ms against the 16.7 ms budget, and the baseline's p95 over the same route is 18.2 ms. The extra dressing costs about 0.8 ms of median travel frame time and about 0.9 ms at p95.
- **The 50 ms hitch limit is not met.** The ridge colony release and the home-return hitch exceed it in both builds. Neither comes from the dressing.
- The prototype on `codex/colony-release-amortize` is checkpointed at `f7ad357`. Its 7,000-frame travel sample peaked at 68.4 ms in `%TEMP%\cfo10b\cr-staged7-travel\console.log`. The separate gameplay worktree was the test base for that run. [Combined verification](#o10-candidate-b-with-staged-colony-release)
- **One intermittent check.** One of three runs of the G3 review failed `ford_05: the chieftain wades across`. Two later runs passed, the second with walk diagnostics. That message now records the walked distance and the end position.
- **Exit crash, fixed.** The first two world systems runs passed all 134 checks but crashed at exit. A reload during the pipeline warm-up left a suspended coroutine holding 68 meshes and 126 materials. The warm-up now uses a frame counter. The world systems run on the final code exits `0` without leaks, matching the baseline.
- **Weak views.** The Peaks road approach faces a gully wall, and the Badlands and Canyon views are sparser than Valley and Forest. In the activation still, the flash briefly washes out the shrine stones.
- **Not run.** Neither the full Windows release suite nor the RC2 cases were run.

#### Missing shared inputs

- **G3 QA manifest.** None was shared, so this candidate added `o10_g3_manifest.json`.
- **Shrine fanfare audio and effects.** No WAVs or effect assets were promoted. The cues are generated at runtime and registered as fallbacks, so a promoted `shrine_activate` or `shrine_victory` WAV replaces them.
- **Regional ambience.** Only Valley and Forest have approved OGG loops. The other six regions use generated loops.
- **Landmark models.** Only Valley and Forest have landmark GLBs. Landmarks elsewhere keep their blockout shapes, re-skinned with regional props.
- **Apex models.** Only two apex GLBs exist.

### O10 Candidate B with staged colony release

The combined build is `f5fae58` on `codex/o10-candidate-b`. The colony simulation brings buildings and members into live play across multiple frames and requests their rig scenes ahead of time. Saving during a release finishes it before writing the v5 snapshot. The source commit `f7ad357` remains on `codex/colony-release-amortize`. The benchmark scripts in both builds are identical.

The Windows Forward+ Vulkan runs used 1600×900, disabled vsync, `--height-dir=$env:TEMP\cf-o4b-tiles`, and a fresh short directory for both `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` per run. The verifiers used `--fixed-fps 60`. Each run folder under `%TEMP%\cfo10m-e9a575` contains the exact launch arguments in `command.txt` and the output in `console.log`, `stderr.log`, and `godot.log`.

| Verifier | Result | Run folder |
| --- | --- | --- |
| `verify_distant_colonies.gd` | Exit `0`. A nine-member, eleven-building colony released over seven steps. Each step preserved the unit ledger and housing. Mid-release save and warm and cold reload passed. | `d` |
| `verify_travelling_groups.gd` | Exit `0`. Arrival, truce, trade, tribute, and warm and cold reload passed with one unit ledger entry per ID. | `tg` |
| `verify_campaign_save.gd` | Exit `0`, 190 checks. | `sv` |
| `verify_world_systems.gd` | Exit `0`, 134 checks. | `ws` |
| `verify_farming_taming.gd` | Exit `0`. The existing Deer, Tusked Boar, and Woolly Mammoth riding paths passed. Measured speeds were 9.85, 8.23, and 7.17 m/s respectively. | `mt` |

The W30 benchmarks used `--max-fps 0` and measured real wall frames at default settings. All three benchmark processes exited `0`.

| W30 case | Wall median / p95 / max | Run folder |
| --- | --- | --- |
| Grown home settlement, 180 samples | 91.744 / 144.731 / 153.611 ms | `st` |
| Colony battle, 30 versus 30, 300 samples | 23.632 / 40.689 / 87.925 ms | `bt` |
| Regional travel at 24 m/s, 10,000 samples | 13.003 / 18.155 / 59.086 ms | `tr` |

W30 remains open. Settlement and battle miss 60 fps. The 3,199.7 m travel run crossed home, peaks, ridge, home again, and canyon. Its one frame over 50 ms occurred near the ridge colony at (185, −2377). The staged binary budget check passed with `BINARY BUDGET OK`. The selection and combined build remain local on `codex/o10-candidate-b`.

### O10 W30 profiling and fixes

**Status: travel passes. Settlement and battle still miss 16.7 ms, and the owner accepted both misses as an exception on 30 November 2026.** Each case was profiled before it was changed. The changes stay on `codex/o10-candidate-b` after `84a8a28`. Settlement frame time halved and battle dropped by about 4 ms. Neither reaches 60 fps on the AMD 5700U host. Travel passes: it holds 60 fps at the median and p95, and the final run's worst travel frame is 35.7 ms with no hitch over 50 ms. The baseline's worst frame was 75–105 ms. The final code passes every verifier in the sweep except the asset-lane checks that also fail on `84a8a28`. `overhaul-o10` is not tagged.

#### Method

- **Matched runs.** A clean `84a8a28` worktree at `%TEMP%\cfo10w30\base-84a8a28` ran the same benchmark script as the candidate. Each pair ran back to back, alternating baseline and candidate. `%TEMP%\cfo10w30\run-case.ps1` runs one Godot process at a time behind a shared GPU lock, so the O11 worktree never overlapped a benchmark.
- **Launch.** Forward+ Vulkan at `--resolution 1600x900` with default settings, `--disable-vsync` and `--max-fps 0`. `--height-dir=$env:TEMP\cf-o4b-tiles`. Each run had a fresh `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. Verifiers used `--fixed-fps 60`, and the benchmarks ran uncapped on the wall clock.
- **Records.** Each run folder under `%TEMP%\cfo10w30` holds `command.txt` (the full launch and the commit), `godot.log` and `exit.txt`. `w30-trio.ps1 -Tag <t> -Cases st,bt,tr` repeats the three W30 cases. `regress.ps1 -Tag <t>` repeats the 22-verifier sweep.
- **Profiles.** Settlement and battle used the GDScript profiler and `--engine-breakdown` (`prof-st1`, `prof-st2`, `prof-bt1`, `eb-st1`). `bt-diag-*` switched the HUD and radar off for battle.

#### Matched W30 results

| Case | `84a8a28` wall median / p95 / max | Candidate wall median / p95 / max | Run folders |
| --- | --- | --- | --- |
| Settlement, 180 samples | 98.4 / 143.1 / 167.6 ms; 90.1 / 131.8 / 159.8 ms | 49.9 / 80.5 / 93.8 ms; 48.6 / 74.7 / 123.7 ms; 49.2 / 99.7 / 145.6 ms; final 45.9 / 90.4 / 109.1 ms | `ab1a-st`, `ab2a-st`; `ab1b-st`, `w1-st`, `w3-st`, `w4-st` |
| Battle, 30 versus 30, 300 samples | 25.5 / 42.5 / 98.8 ms; 23.5 / 41.9 / 84.1 ms | 21.7 / 32.9 / 90.9 ms; 20.0 / 33.4 / 69.0 ms; 18.3 / 29.8 / 43.2 ms; final 17.8 / 29.7 / 74.9 ms | `ab1a-bt`, `ab2a-bt`; `ab1b-bt`, `w1-bt`, `w3-bt`, `w4-bt` |
| Travel at 24 m/s, 20,000 samples | 10.9 / 16.2 / 75.2 ms, 4 hitches over 50 ms (`r5-tr`); 10.9 / 16.1 / 105.3 ms, 3 hitches (`r9-tr`) | 10.9 / 16.0 / 66.5 ms, 3 hitches over 50 ms; 11.1 / 16.3 / 52.8 ms, 2 hitches; 11.2 / 16.1 / 56.5 ms, 3 hitches; final 11.3 / 16.2 / 35.7 ms, no hitches | `w1-tr`, `w2-tr`, `w3-tr`, `w4-tr` |

The `w3-*` runs used the code with the last warm-up and the beacon fix. The final runs (`w4-*`) add the travel hitch fixes below. From `w4-tr` on, the travel case leaves out the frames that settle each route change (see [Travel hitches](#travel-hitches)), so its maximum is not directly comparable with the earlier rows. Those frames peaked at 14.6, 45.3 and 42.2 ms in `w4-tr`. `ab2b-st` measured 61.0 / 114.7 / 144.4 ms for settlement with a GPU p95 of 40.2 ms. In the same period the baseline GPU p95 also ranged from 17.2 to 28.5 ms. The host was noisy then, so that run is listed but not used as the comparison.

The final settlement frame (`w3-st`) spends 12.1 ms in each physics tick, 15.8 ms in process and 13.0 ms on the GPU, over 2,461 draw calls. Battle (`w3-bt`) spends 7.3, 14.1 and 9.7 ms over 1,986 draw calls. The baseline spent 13.0, 19.0 and 14.0 ms over 6,228 draw calls. The settlement wall median is still about three times the process time. At this frame rate each frame runs two or three physics ticks of about 12 ms each.

#### Changes

- **Radar strokes.** `HideMapRenderer` batches the Valley Radar's hachure and contour strokes into one polyline call per style. Draw calls fell from about 5,600 to about 2,000 in battle and from 6,200 to 2,450 in settlement. The radar matches the earlier drawing. In the amplified differences in `mapfog-diff1`, between the `mapfog-before` and `mapfog-after1` captures, only wanderers who moved between runs differ.
- **Pipeline warm-up.** [PipelineWarmup](../../scripts/systems/pipeline_warmup.gd) draws one copy of each distinct material and mesh format 0.6 m in front of the camera for four frames after start and load. Vulkan compiles those pipelines behind the loading screen. The copies reuse the source meshes and materials. MultiMesh batches and building GLB copies are left out because a cold reload already runs close to the driver's object limit (see the world systems crash below). Collection waits four frames, so the old world's buffers are freed first. The title screen waits for it to finish. Headless runs skip it. Run `warm-fix1` started and stopped a campaign with no engine errors.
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

#### Battle bisect

Battle frame cost rose across several phases. Each commit was run twice with the same benchmark (`bis-*`, `%TEMP%\cfo10w30\bisect-battle.ps1`).

| Commit | Wall median (ms) | Process (ms) | GPU (ms) | Draw calls |
| --- | --- | --- | --- | --- |
| O5 `e2d57bc` | 15.0, 15.6 | 13.6, 12.9 | 7.8 | 1,425 |
| O6 `a33c33a` | 18.2, 17.1 | 15.1, 14.9 | 8.0 | 5,300 |
| O7 `d341b2e` | 18.4, 18.6 | 14.6, 14.6 | 7.8 | 5,320 |
| GV `20ff98d` | 16.7, 17.6 | 14.2, 14.5 | 7.8 | 5,300 |
| O9 `8cef025` | 18.7, 24.0 | 16.7, 19.8 | 8.1 | 5,305 |
| `84a8a28` | 25.5, 23.5 | 17.1, 16.8 | 10.2, 10.0 | 5,600 |

- **O6** added the radar's 3,900 draw calls. The batching above removes them.
- **O9** added heavier building trees, which raised process time.
- **Candidate B's regional dressing** added about 2 ms of GPU time and about 490,000 visible primitives. The dressing is approved art and is unchanged.

#### Distant colony parity

`verify_distant_colonies.gd` compared full and simplified colonies at a 16× time scale. Each frame then ran 16 physics ticks while route replies came back from the worker thread pool, so the result depended on wall-clock timing. `OverhaulNavigation.finish_routes_in_poll` is a test-only flag. When it is set, `poll()` answers every queued route before it returns. The verifier sets it only during the scaled run. Gameplay keeps the asynchronous worker. Three runs now give the same gain, 207.25 against 189.75 (difference 0.084), and the full verifier passed 35 checks (`par-D1`–`par-D3`, `par-E1`).

#### Regression sweep

Run `rg8` used the final code with the full 22-verifier set (`regress.ps1 -Tag rg8`). It matched the earlier `rg7` sweep, except that distant colonies now runs 37 checks. No verifier crashed.

| Verifier | Result |
| --- | --- |
| World systems | 134 checks passed, no Vulkan error -10, exit 0 |
| Map fog | 123 passed |
| Campaign save | 190 passed |
| Campaign UI | 143 passed |
| Arena trials | 135 passed |
| Opening tutorial | 94 passed |
| O9 building styles | 56 passed, 19 renders |
| Travelling groups | 55 passed |
| Wildcard promotions | 54 passed |
| Warband rally | 50 passed |
| O10 crossings | 50 passed |
| Distant colonies | 37 passed |
| River fish weir | 34 passed |
| Combat feedback | 33 passed |
| NPC melee | 30 passed |
| Distance rings | 21 passed |
| Overhaul grounding | 20 passed |
| Farming and taming, skinned lineages, Crag-Born | Passed |
| GLB assets | Exit 1: the two Sleeping Hut doorway checks, as on `84a8a28` |
| Valley assets | Exit 1: the same Watchtower and wildlife checks as `rg4` and `rg7`, three fewer than on `84a8a28` |

`regress.ps1` reads a marker line. The O9 and O10 verifiers print `PASS | <n> checks` instead, so its summary shows their marker as empty.

- **Cold reload object limit.** The world systems verifier reloads a cold save six times. On the AMD driver, each reload logs Vulkan error -10 (`VK_ERROR_TOO_MANY_OBJECTS`) while the old world's GPU buffers wait to be freed and the new world allocates about 4,300 regional dressing batches. The scratch probe `%TEMP%\cfo10w30\probes\probe_reload_mem.gd` counted the errors over six cold reloads:

  | Build | Error -10 lines | Exit |
  | --- | --- | --- |
  | `84a8a28` | 43,487 | 0 |
  | Candidate, first warm-up | 15,419 | 0 |
  | Candidate, warm-up off | 5,897 | 0 |
  | Candidate, final warm-up | 6,095 | 0 |

  Memory stayed level across the reloads, at about 221–226 MB. The first warm-up copied MultiMesh batches and tinted building GLBs. In the full verifier, those extra objects pushed the first cold load over the limit, and Godot crashed at check 119 (`rg51`, `rg52`). The final warm-up adds no buffers and collects four frames late. `rg7-world_systems` and `rg8-world_systems` passed all 134 checks and exited 0. The driver errors are older than this candidate and remain an asset-lane and renderer item.
- **Opening tutorial.** Three causes made `verify_opening_tutorial.gd` fail different checks from run to run:
  - `PlayerController` updates the beacon every sixth physics frame. The verifier read it after fewer frames. It now waits seven physics frames (`beacon_sync()`) before each beacon read.
  - `E` recruits every wanderer in range. The XP check assumed one recruit per press and now uses the recruit count.
  - The new 0.2 s target cache in `TutorialBeacon` could keep a target with no position. On a fresh campaign the first lookup can run before the wanderers spawn. The beacon now looks the target up again whenever the last one was inactive or had no position. This was a regression in the candidate and is fixed.
- **Arena ring crossing.** One `verify_arena_trials.gd` run failed the ring crossing check. The rerun passed all 135 checks. It failed once more on 30 November 2026 (`rdk-arena_trials`), then passed four reruns, two with the radar batch and two without (`arn1`, `arn2`, `aro1`, `aro2`). The cause is unknown.

#### O10 W30 settlement pass (`codex/o10-settlement`)

Work on `codex/o10-settlement` (branched from `e085871` in `C:\Users\Typhoon v1\Desktop\christ-fallow-o10-st`) attributed both process/GPU and deterministic physics costs before running one-change-at-a-time 3× alternating A/B trials at 1600×900 default settings (`--max-fps 0`).

- **Process and GPU attribution (`stl-attr-*` on `e085871`):**
  - Un-debugged `_process` + `_draw` GDScript timers (`stl-attr-proc`, `--fixed-fps 60`) totaled `1.88 ms/frame` amortized: `MinimapWidget._draw` `0.724 ms` avg (`5.011 ms/call` every 6th frame — primary `_draw` p95 spike), `WorldGenerator._process` `0.514 ms`, `GameState._process` `0.444 ms`, `HUDController` `0.171 ms`, `FactionController` `0.024 ms`.
  - Rendered 1-tick/frame `--debug --engine-breakdown` (`stl-attr-ctl`): `process including rendering` `6.112 ms` (`draw signal` `4.528 ms`, `outside draw` `1.401 ms`), `render CPU` `2.636 ms`, `one-tick physics outside scene` `1.331 ms` (`0.787 ms` without animation = `0.54 ms` C++ `Skeleton3D`), draw calls `2,481` (`-479` without radar, `-1,167` without HUD), and **`viewport GPU` `12.647 ms`** (`12.6–15.2 ms` across uncapped runs; `-2.49 ms` with hidden units, `-1.29 ms` without regional dressing). Godot's `TIME_PROCESS` monitor (`14.2–15.3 ms` on `e085871`) includes GPU/frame-sync wait.
- **Deterministic physics breakdown (`stl-phys-base` on `e085871`, `--fixed-step`, `11.986 ms` median):**
  - Active humans (`59.36/tick`): `10.255 ms/tick` — AI `4.150 ms` (enemy scan `0.891 ms` with `7.18` cache misses scanning friendlies, uncached 7.5 m wildlife threat `0.645 ms`, day schedules `2.255 ms`), open-ground move `2.244 ms` (`51.84` calls), **`move_and_slide` fallback `1.286 ms` for only `7.52` calls/tick (`93%` failed `_near_building_collider` and set `_force_full_tick = true`, doubling those units to 60 Hz)**, animation `1.581 ms`, pre-timers `0.489 ms`, index/yaw/sfx `0.220 ms`, skipped humans `0.193 ms`.
  - Wildlife: `0.736 ms/tick` (`0.400 ms` on `47.29` skipped distant animals calling `focus_distance_squared()` + `terrain_flags()` before the `% 6` gate); player `0.245 ms`; buildings `0.063 ms`.
- **Root cause of the earlier rejected `ai_stride.patch` (`stl-phys-base` vs `stl-phys-stride`, from the settlement agent's counters):** `human_unit.gd` resets `_work_activity = IDLE` before AI runs and clears `_target_node = null` whenever `_work_activity != GATHER`. Skipping `_process_tribal_ai()` wiped gatherers' `_target_node` `2,663` times (vs `1` in base), forcing `2,657` full 356-node `find_nearest_resource_node()` scans (`0.029 → 2.634 ms/tick`) on every un-skipped tick and erasing real savings in the other roles.

| Trial & commit | Change | 3× alternating A/B (Base → Change, means) | Decision |
| --- | --- | --- | --- |
| Baseline (`e085871`, `stl-base1..3`) | `e085871` baseline (3 runs) | Wall `49.52 ms` (`42.8–58.5`), p95 `82.9 ms`, tick `11.81 ms`, proc `14.86 ms`, GPU `14.00 ms`, draws `2,485`, SIM `0.992–1.005×` | Base |
| Trial 1 (reverted) | `skinned_tribesman_trial.gd`: `& 2` animation cadence + alloc cleanup | Tick `11.90 → 11.82 ms` (`-0.08 ms`), wall `51.18 → 49.72 ms` (within noise) | **Reverted** |
| Trial 2 (`8f3f624`) | `spatial_index.gd`: inline XZ `floori()`, zero temp `Vector3`, direct fields + lazy prune | Tick `11.86 → 10.83 ms` (`-1.03 ms`), wall `46.02 → 34.81 ms` (`-11.21 ms`), p95 `89.8 → 52.3 ms` (`-42%`), SIM `1.002–1.011×` | **Kept** |
| Trial 3 (`b951741`) | `minimap_widget.gd`: batched unit octagons + building quads in one `triangle_array`, cached cave nodes | Proc `14.14 → 11.30 ms` (`-2.84 ms`), draws `2,471 → 2,221` (`-250`), wall `37.07 → 35.50 ms` (min `32.26`), p95 `56.3 → 50.0 ms`, SIM `1.000–1.005×` | **Kept** |
| Trial 4 (`3063739`) | `spatial_index.gd` + `overhaul_ground_motion.gd`: zero-alloc building clearance & analytical cylinder/OBB pushout | Tick `11.67 → 10.82 ms` (`-0.85 ms`), wall `41.32 → 32.42 ms` (`-8.90 ms`), p95 `60.59 → 47.94 ms`, ticks/180f `463 → 360`, SIM `1.002–1.005×` | **Kept** |
| Trial 5 (reverted) | `wildlife_entity.gd`: gate cached `distant_idle` ahead of distance & terrain checks | Tick `10.88 → 10.70 ms` (`-0.18 ms`), wall `32.99 → 32.91 ms` (within noise; Base `a1` fastest at `31.62 ms`) | **Reverted** |
| Trial 6 (`0fe48c9`) | `spatial_index.gd` + `unit_ai_routines.gd`: hostile-only scan, cached civilian wildlife threat, zero-alloc blueprint/dropoff/building lookups | Tick `10.82 → 10.38 ms` (`-0.44 ms`, `b2` `9.93 ms`), wall `32.22 → 32.00 ms`, SIM `1.001–1.004×` | **Kept** |
| Trial 7 (`781e18b`, reverted to `0fe48c9`) | `human_unit.gd` + `unit_ai_routines.gd`: peaceful AI stride + prey cache | Tick `10.44 → 10.10 ms` (`-0.34 ms`), wall `32.21 → 29.82 ms` (`-2.39 ms`), p95 `48.38 → 40.35 ms`; shifted Faction 2 parity (`gain_diff` `0.084 → 0.280`) in `verify_distant_colonies.gd` even after removing prey cache and excluding `Role.HUNTER` | **Reverted** |

- **Final `0fe48c9` trio (`stl-final4..6`, `0` script errors):**
  - Settlement (`stl-final4-st`, `stl-final5-st`, `stl-final6-st`): wall medians `27.310`, `33.245`, `33.335 ms` (mean `31.30 ms`), p95 `33.484`, `51.282`, `49.311 ms`, ticks `9.704`, `10.665`, `10.540 ms`, GPU `12.277`, `13.354`, `13.082 ms`, draws `2,210–2,247`, SIM `1.001–1.008×`.
  - Battle (`stl-final4-bt`): wall `17.437 ms` (p95 `30.820 ms`), tick `7.380 ms`, proc `12.374 ms`, GPU `9.912 ms`, draws `1,859`, SIM `0.998×`.
  - Travel (`stl-final4-tr`, 20,000 samples, `5,311.3 m`): wall `10.606 ms` (p95 `15.179 ms`, max `35.410 ms`), `budget over 16.7 ms: 340/20000`, **`hitches over 50 ms=0`**, SIM `1.000×`.
- **Full regression sweep (`stl-rg2` on `0fe48c9` vs `rg8`):** All 20 gameplay verifiers passed with `0` failures and `0` script errors (`world_systems` 134, `map_fog` 123, `warband_rally` 50, `campaign_save` 190, `wildcard_promotions` 54, `distance_rings` 21, `distant_colonies` 37 with bit-exact `PARITY LIVE=207.25 SIM=189.75 gain_diff=0.084`, `overhaul_grounding` 20, `arena_trials` 135, `travelling_groups` 55, `o9_building_styles` 56, `farming_taming`, `skinned_lineages`, `crag_born`, `combat_feedback` 33, `river_fish_weir` 34, `o10_crossings` 50, `npc_melee` 30, `opening_tutorial` 94, `campaign_ui` 143). Only the two pre-existing asset-lane checks (`glb_assets`, `valley_assets`) exited `1`, matching `rg8`. (`human_unit.gd` and `wildlife_entity.gd` remain untouched relative to `e085871` for O11 merge cleanliness.)

#### Merged build

The merge of `codex/o10-settlement` takes its spatial index, ground motion and routine changes. The radar keeps the `cb5f01d` MultiMesh dots, which matched the old radar pixel for pixel, and takes the cave cache with a rescan on a layout change, count change or freed cave. The octagon and quad batching in `b951741` was left out because it changes how the radar looks.

| Case | Runs | Wall median | Other |
| --- | --- | --- | --- |
| Settlement | `mg1` to `mg3` | 29.0, 31.1, 29.0 ms | tick 10.0-10.3 ms |
| Battle | `mg1` to `mg3` | 18.0, 17.9, 17.5 ms | tick 7.2 ms, GPU 9.9-11.1 ms, draws 1,878-1,903 |
| Travel | `mg1-tr` | 11.4 ms | p95 16.0, max 42.4, no hitch over 50 ms |

These runs have no matched control of their own. The settlement and earlier battle comparisons are in the sections around this one.

In the `mgr` sweep, 20 of 23 verifiers passed. `glb_assets` and `valley_assets` report the same errors as `rg8`. `skinned_lineages` failed "Both adults spawn in the nomadic pack". It passed four reruns unchanged (`sk1` to `sk4`). Below Level 3 a nomad pack can be one male, so two small packs can hold no female. That is the likely cause, but the failing run did not log the pack. The verifier now spawns its pack at Level 3, where packs hold at least two, and passes twice (`skf1`, `skf2`).

#### Overhaul sweep after the O10 merge

The `ov` sweep ran 23 verifiers on `overhaul` at `a533860` after a clean import. 21 passed, including `world_systems` 134, `campaign_save` 190, `campaign_ui` 143, `arena_trials` 135 and `overhaul_progression` 28. `glb_assets` logged the same errors as `mgr`. `valley_assets` logged one fewer (a boar Bite check). Both exit 1, the known asset-lane drift. The import marked 66 `.import` files as changed, but their contents match the commit.

**Driver errors in `warband_rally`.** It exits 0 with all 50 checks, but logs 10,509 engine errors, 2,058 of them failed buffer creations (error -10). They start at its save and reload step. They appear on `cb5f01d`, `mgr` and `a533860`. `84a8a28` and `f989457` log three engine errors each with no error -10 (`rm1-*`), and `db0e980` logs none (`rm2`). Restoring the pre-batch radar on the merged build clears them (`rm3`). The verifier turns the render loop off around that step. With the loop left on, the same build logs none (`rlon`). Six warm and six cold reloads with rendering on also log none with either radar (`wr-*`). The radar change triggers the errors, but the mechanism is not proven. The owner accepted this as a known issue for the O10 tag on 30 November 2026. No code or verifier change was kept for this. `regress.ps1` counts only script errors, which is why earlier sweeps did not show it.

A count of every `ov` log found no other Vulkan errors. Ten other verifiers log `f.is_null()` from `_save_to_cache` in `shader_rd.cpp`, up to 34 lines each. Earlier builds, including `base`, log the same line. `valley_assets` logs its asset failures.

#### O11 merge checks

`18d9766` merges `codex/o11-mounted-units` into `overhaul` with no conflicts. The `o11m-*` runs in `%TEMP%\cfo10w30` used that build and the launcher above. `regress.ps1` now also counts engine and GPU errors. No run logged a script error.

- **O11 checks pass.** `overhaul_progression` 37, `perks_leveling` 108, `farming_taming`, `campaign_save` 190, `o4b_pressure` 48, `colony_upkeep` 29, `equipment_system` 221 and `world_economy` 57.
- **Perks captures.** A scratch probe opened the drawer with `K` at 90% and 110% for Levels 1, 8, 12, 13 and 14. All 41 checks pass (`o11m-perkscaps`).
- **Sweep.** The other gameplay checks pass apart from the items below. `glb_assets` and `valley_assets` still fail. Rally passes its 50 checks and still logs 10,428 engine errors.
- **`opening_tutorial`, fixed.** It failed 3 of 4 merged runs. Pre-merge code failed 0 of 3 plain runs and 2 of 6 instrumented runs, and the merged code 0 of 6 instrumented. A wanderer within 4.5 m of the chieftain joins without a key press, after the check had saved its recruit count. It now counts when it checks the XP (`2848662`). Six reruns pass 94 checks (`tf1` to `tf6`).
- **`arena_trials`, intermittent.** "A leader capsule can cross the rotated ring between both entrances" failed 1 of 4 merged runs and 0 of 3 old-build runs. It also failed in `rdk` and `rg4` before O11. The cause was not investigated.
- **`campaign_ui --large-ui`, fixed in UI/UX v2 (30 November 2026).** Earlier builds failed 3 of 3 merged and 2 of 2 old because the leader's Inspector covered 61×14 px of the centered squad bar at 110% at 1600×900. Fixed alongside UI/UX v2 by moving Valley Radar to bottom-left, anchoring the slim resource/clock pill to top-right, docking the command bar to bottom-right, and deriving `UnitInspector._fit_panel_bounds()` from live HUD bounds.
- **UI/UX v2 (`Bone Ledger v2` + `War Drum Obsidian v2`, 30 November 2026).** Implemented the finalized UI/UX v2 spec on `overhaul`:
  - Pre-campaign (`Bone Ledger v2`): cropped `assets/ui/title_mammoth.png` (`688×595`) inside a `7:6` sunken mat on warm limestone `#E3D5BA` (`assets/ui/fonts/Cinzel-Variable.ttf` + `SourceSans3-Variable.ttf` with `tnum`, `create_bone_ledger()` in `scripts/ui/fallow_theme.gd`, inverted dark-soot keyboard focus in `title_screen.gd`).
  - Campaign (`War Drum Obsidian v2`): non-overlapping 3-row top HUD (`_top_bar` slim clock/pop/7 carved `assets/ui/icons/res_*.svg` chips + Stockpile & Production popover; left collapsible Whisper Objective + Awakening Guide below Row 1; centered Row 3 stack for O10 `shrine_rules.gd` Victory Ribbon, O6 Waypoint/Auto-Travel pill, Build Banner, and Raid Alert), bottom-left circular bronze-bezel `MinimapWidget` (preserving O10 MultiMesh batching and cave cache) with auto-fading 2-line Event Log above it, bottom-right dock with progressive `Warband · ... [G] ▾` disclosure pill and 6 carved `drawer_*.svg` links, and War Drum styling on in-campaign `MenuOverlay` modals (`Pause`, `Settings`, `Conquest`, `Results`).
  - **Verification (all exit `0`, `-QuitFrames 60000`, `0` fails, `0` script/parse errors):** `verify_campaign_ui.gd` at 90% (`ui2v3-cui90`, 143 checks), `110% --large-ui` (`ui2v3-cui110`, 143 checks), and `1366×768` (`ui2v2-cui1366`, 143 checks); `verify_opening_tutorial.gd` (`ui2v2-tut`, 94 checks); `verify_map_fog.gd` at 90% (`ui2v2-fog`, 123 checks) and `110% --large-ui` (`ui2v2-fog110`, 123 checks); `verify_warband_rally.gd` (`ui2v2-rally`, 50 checks); `verify_first_person_pov.gd` (`ui2v2-pov`, 148 checks); `verify_combat_feedback.gd` (`ui2v2-cf`, 33 checks); `verify_farming_taming.gd` (`ui2v2-farm`); and `verify_world_systems.gd` (`ui2v2-ws`, 134 checks). Captured screenshots visually verified across title, menu focus, Settings, Awakening, opening HUD (`90%`, `110%`, `1366×768`), Build drawer, Raid alert, Pause, and Conquest.

- **Pacing campaign, not measured past Day 2.** The guided run to Day 53 (`o11m-pace-guided`) ended at Day 2 22.26 with the player tribe wiped out. Level 2 came at Day 1 09.55 and six armed warriors at Day 2 08.42. Levels 5 to 14, the first ride and the army of 30 are unmeasured. The settlement-first and combat-first openings were not run. Its four script errors are the opening probe moving a chieftain who no longer exists.
- **The wipe-out is older than O11.** A scratch copy of the pacing script logged deaths and nearby enemies from one shared Day 2 save (`probes\day2.json`), through Day 3. The tribe was wiped out in 3 of 3 runs on `be10d62` (`pan1` to `pan3`), 3 of 3 on `a533860` (`pao1` to `pao3`) and 2 of 3 on `84a8a28` (`pab1` to `pab3`). The survivor lost 19 people. In the runs read in detail, two faction 3 units reached camp at about Day 2 17.6 and losses followed. The sample is too small to rule out that O10 made it worse. The scripted player issues no defensive orders during a raid. The O4b guided continuation (`cf-o4b-pace-guided-victoryfix-f0c24a`) reached Day 10 with 80 people, before the daily hiring limit. The cause is not known.
- **Day 2 wipe-out root causes diagnosed and fixed (30 November 2026).** Three interacting issues caused the wipe-out:
  1. `scripts/core/travelling_groups.gd` only started `raiding_engaged` (and the 45 s `RAID_MAX_DURATION_S` timer) when `_all_live_near_xz(..., 7.5 m)` passed, while `human_unit.gd` let outbound warriors stop and fight at `20 m`; ranged raiders stopped at `17.5 m` and kited away, fighting indefinitely (`173+ s` in `pan1` with `raid_elapsed == 0.0`). Outbound raids now engage when `_any_live_near_xz(..., 32.0 m)` holds (`RAID_ENGAGE_RADIUS_M := 32.0`).
  2. `scripts/entities/human_unit.gd` allowed return-leg (`leg == "back"`) raid units to keep stopping for enemies within `20 m`; returning raid warbands now march straight home once `RAID_MAX_DURATION_S` expires or a truce turns them back.
  3. `scripts/entities/unit_combat_ai.gd` kited at `eff_speed * 0.80`, making Swift-Kin Archers (`7.54 m/s`) backpedal faster (`6.03 m/s`) than Crag-Born and Goliath melee run forward (`4.76–5.57 m/s`). Ranged kite speed is now `RANGED_KITE_SPEED_MULT := 0.55` (`verify_downed_combat.gd` updated to reference the constant). In addition, `scripts/tools/verify_o4b_pacing.gd` now switches Day-2+ warriors from default `FOLLOW` to `GUARD_BASE` after tutorial completion so `_hunt()` does not pull camp defenders away, and null-guards a dead leader in `_play_day()`.
  - **Verification:** Unmodified Day 2 probe (`probes\day2.json` via `probes\pace_probe.gd`, with no `GUARD_BASE` order) survived 3 of 3 runs to Day `4@00.00` (`d2fix-p1` pop 24, `d2fix-p2` pop 32, `d2fix-p3` pop 22; exit `0`, zero script/parse errors). Full guided pacing through Day 5 (`d2fix-pace5-full`, `--through-day=5 --time-scale=32`) exited `0` at `6@00.00` with `pop=64`, `level=5`, `armed_6` at `2@09.53`, `level_5` at `5@09.21`, and zero script/parse errors (Day 6–53 remain unmeasured in this run). All six affected regression suites passed (`d2fix-tg`, `d2fix-dc` 30 checks, `d2fix-nm` 30 checks, `d2fix-pr`, `d2fix-col` `gain_diff=0.084` / `power_diff=0.000` / `pop_diff=0`, `d2fix-dip`; all exit `0`).

#### Battle pass on the merged build

None of these trials was kept. All are wall medians in ms for the 30-versus-30 case at 1600×900 defaults. Repeated runs of one build vary by about 0.7 ms or more.

| Trial | Base | Trial | Result |
| --- | --- | --- | --- |
| Radar unit loop, 0.2 s guide cache, ambience volume and camp alert changes (`pfa1-3`, `pfb1-3`) | 18.8, 17.5, 19.1 | 18.1, 18.5, 17.9 | Within noise. Direct timing of the radar draw fell from 3.2 to 2.6 ms (`mgrt-bt`, `pfrt-bt`), about 0.1 ms per frame. |
| Whole HUD at zero alpha, scripts still running (`hda1-3`, `hdb1-3`) | 18.1, 17.9, 17.6 | 17.5, 16.4, 16.9 | Upper bound for HUD drawing work, about 0.9 ms. Draws 1,890 to 905. |
| Physics at 30 ticks per second (`p30_1`, `p30_2`) | 18.0, 17.9, 17.5 (`mg1` to `mg3`) | 17.6, 18.0 | No battle gain. Settlement 23.6 and 25.2, against 29.0, 31.1 and 29.0, still over 16.7. The tick itself rises to 16.4-17.8 ms in settlement and 11.1-11.3 ms in battle, so it does not halve the physics work. Not a matched run. |

Per-frame script time in steady battle (debug timers, `pt3-bt`, not committed) is about 1.4 ms: radar draw 0.57, `GameState._process` 0.45, `WorldGenerator._process` 0.22 and HUD 0.15. Physics per frame is still the largest measured share.

#### Remaining misses

- **Settlement and battle are over 16.7 ms (accepted as an exception on 30 November 2026).** On `codex/o10-settlement` (`0fe48c9`), before the merge, grown settlement measured `27.3–33.3 ms` wall median (`9.7–10.7 ms` physics tick, `12.3–13.4 ms` viewport GPU, `2,210–2,247` draw calls). The settlement agent's view is that script-only changes are unlikely to reach `16.7 ms` on this host without changing behaviour. This has not been tested. The reasons given are: (1) the ~10 ms physics tick still exceeds a 1-tick/frame budget and triggers two ticks on many frames, and (2) viewport GPU alone costs `12.6–13.6 ms` at `1600×900` (`~3–4 ms` headroom under `16.7 ms`), so hitting `16.7 ms` would need physics below about 4–5 ms by its estimate (e.g. a lower civilian simulation rate with smoothed visuals, or GDExtension/C# native hot loops) plus GPU/draw work.
- **Earlier settlement baseline on `e085871` (pre-`8f3f624`):** Temporary section timers and earlier rejected trials are retained below for provenance.
- **Settlement profile (29 November 2026).** Temporary section timers in `HumanUnit._physics_process` (`diag-st3` to `diag-st6`, not committed) split the 12 ms settlement tick. About 56 of the 112 humans update on each tick:

  | Section | ms per tick |
  | --- | --- |
  | AI decisions | 4.2 |
  | Open-ground and fallback movement | 2.4–2.9 |
  | Rig animation | 1.8 |
  | Bookkeeping and spatial index | 0.7 |

  Inside the AI section, the civilian enemy scan and the wildlife threat check each cost about 0.7 ms per tick. The day-work routines cost about 2.4 ms, spread across Builders, Hunters, gatherers and trainees at 30–60 µs per call. No single search dominates.

  These are single runs with timers on, and the timers add their own cost.

  The frame budget is an estimate. The process monitor read 14.5-15.8 ms, but the `TIME_*` monitors are unreliable per frame and may include rendering. The debug engine breakdown (`eb-st2`) put process including rendering at 12.0 ms. GPU time was 12.8 ms. On those figures, a 60 fps frame leaves about 2-5 ms for one physics tick, against the current 12 ms. The work inside process has not been attributed.
- **Civilian decision stride, trialled and rejected.** Steady civilians made a decision on every other update and passed the skipped time to the next one. A skip counter (`diag-st6`) read about 26 of 53 decisions per tick were skipped. Matched runs `as0a`/`as1a`/`as0b`/`as1b` showed no gain:

  | Case | Base a | Stride a | Base b | Stride b |
  | --- | --- | --- | --- | --- |
  | Settlement tick median | 11.7 ms | 12.5 ms | 12.1 ms | 12.4 ms |
  | Settlement wall median | 49.3 ms | 52.6 ms | 52.9 ms | 54.2 ms |
  | Battle wall median | 18.7 ms | 19.2 ms | 21.0 ms | 18.1 ms |

  The settlement wall p95 was worse with the stride: 95.5 and 113.4 ms against 68.7 and 68.2 ms. Base always ran first in each pair. In single instrumented runs, AI time per tick read 4.25 ms without the stride (`diag-st4`) and 4.97 ms with it (`diag-st5`). The cause is unknown. Work driven by simulation time, costlier decisions with a longer step, and different villager behaviour between runs are all untested. The skip count comes from one 300-tick window. The change was reverted.
- **Battle HUD isolation (30 November 2026).** One clean round (`bh0-*`) hid parts of the HUD. Draw calls include the 3D scene:

  | Variant | Wall median | Draw calls |
  | --- | --- | --- |
  | Control | 18.76 ms | 1,986 |
  | No HUD | 17.55 ms | 913 |
  | No radar | 17.26 ms | 1,581 |

  Each variant ran once. A second round was contaminated by other GPU load. Battle missed 16.7 ms in every variant.
- **Radar unit dots, batched.** `minimap_widget.gd` draws the dots as one MultiMesh per uninterrupted run, in the original paint order. A frozen-moment comparison of the old and new widgets (46 units in crowded, overlapping spots, with threat rings and arena markers, `radarab2`) was pixel identical. Redrawing the dots in an isolated probe (400 dots, `dots1`) fell from 7.26 to 0.92 ms and from 801 to 2 draw calls, with one pixel different. In the real radar, unit timing fell from about 2.3 to 1.3 ms in battle (`rt-bt` and `rt2-bt`, then `rdt-bt`). The whole redraw is 3.4-3.5 ms in battle and 2.5-2.6 ms in settlement, at 10 Hz (`rdt-st`). Matched battle runs, alternating order:

  | Pair | Old wall median / p95 | New wall median / p95 | Old / new draw calls |
  | --- | --- | --- | --- |
  | 1 | 21.89 / 32.5 ms | 19.30 / 31.5 ms | 1,953 / 1,908 |
  | 2 | 19.86 / 34.3 ms | 18.43 / 31.2 ms | 1,994 / 1,898 |
  | 3 | 21.82 / 35.3 ms | 18.83 / 31.8 ms | 1,992 / 1,878 |

  The GPU p95 was 12.0-12.8 ms in these runs, against about 10.7 ms in the quiet runs, so compare within a pair only. The physics tick was unchanged. The new code won all three pairs by 1.4-3.0 ms. The saved redraw time is only about 0.2-0.3 ms per frame on average and the draw-call saving is 45-114, so part of that gap may be host noise. Treat the direction as reliable and the size as unproven. Battle still misses. `verify_campaign_ui` (143), `verify_warband_rally` (50), `verify_world_systems` (134) and `verify_map_fog` (123) pass with the batch (`rdk-*`, `rdn-map_fog`).
- **Wildlife early skip, trialled and rejected.** Resting distant animals returned early from their tick. Across six runs (`wi0a` to `wi1c`) the battle tick averaged 7.55 ms without and 7.39 ms with, inside the run-to-run noise. Reverted.
- **Remaining radar costs.** Terrain 0.6 ms, guide lookup 0.6 ms (the guide is still active in the benchmark), bone caves 0.4 ms, camps 0.2 ms per redraw.
- **Travel hitches are fixed.** `w3-tr` had three: 53.2 ms in the badlands at (−491, 2293), and 51.4 and 56.5 ms at the ridge at (337, −2716). The badlands frame was a radar tile, and the ridge frames followed the benchmark's 5.3 km route change. `w4-tr` has no travel frame over 40 ms. [Travel hitches](#travel-hitches)
- **Physics step cap, trialled and rejected.** The owner asked for a trial of `Engine.max_physics_steps_per_frame` (default 8). `benchmark_campaign_frames.gd` now takes `--max-physics-steps=N` and prints a `SIM RATE` line with simulation speed against the wall clock. Each case ran three times back to back with no cap, a cap of 3 and a cap of 2 (`cap0-*`, `cap3-*`, `cap2-*`):

  | Case | No cap | Cap 3 | Cap 2 |
  | --- | --- | --- | --- |
  | Travel, hitches over 50 ms / max | 2 / 55.1 ms | 4 / 52.9 ms | 2 / 52.2 ms |
  | Settlement wall median / sim speed | 43.0 ms / 1.00× | 47.1 ms / 0.97× | 39.6 ms / 0.77× |
  | Battle wall median / sim speed | 18.4 ms / 1.00× | 18.5 ms / 1.00× | 18.1 ms / 1.00× |

  The cap does not remove the travel hitches. Most of them run one or two physics ticks, so they come from a single heavy frame rather than from catching up on ticks. A cap of 2 slows the grown settlement to 77% speed. The default is kept. The travel hitches were then profiled and fixed.
- **Progression verifier, fixed.** `verify_overhaul_progression.gd` also failed on `84a8a28`, because it looked for a live leader in a rival camp that is now simplified at a distance. It releases the colony first, as three other verifiers do, and passes 28 checks (`rdp-overhaul_progression`). The O11 merge (`18d9766`) keeps this fix and passes 37 checks.
- **Asset lane contract drift.** These checks also fail on `84a8a28`:
  - **Sleeping Hut doorway.** `verify_glb_assets.gd` fails two doorway checks because the O9 hut has no `Mat_DarkWood`.
  - **Watchtower.** `verify_valley_assets.gd` expects `SignalLight*`, but the O9 tower has `TowerBrazierLight` and `FlameMesh_Intact`. Its `ArrowOrigin_Main` also sits at y = 0.
  - **Wildlife.** The Boar and Sabertooth bite animations, the Slateback check and the wildlife population check fail.

  These belong to the asset lane.

### Gate GV review

The Awakening Valley and Sunbough Forest review uses the approved Wave 6 and Wave 8 exports. The preview project lives in `%TEMP%\cf-gv\preview` with 32 copied assets and a manifest of their sources and SHA-256 hashes. Regional dressing uses terrain-grounded batches and fades the Valley and Forest ambience at the biome boundary. The preview uses the current runtime huts, combat animations and map art.

```powershell
$gv = Join-Path $env:TEMP 'cf-gv-reproduce'
$preview = Join-Path $gv 'preview'
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
$checkout = (Get-Location).Path
$godot = $env:GODOT_EXE
python .\tools\world_layout\prepare_gv_preview.py $preview
$env:APPDATA = Join-Path $gv 'import'
$env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
New-Item -ItemType Directory -Force -Path $env:APPDATA | Out-Null
& $godot --headless --editor --path $preview --import --quit
foreach ($variant in @('before', 'after', 'beats')) {
    $project = if ($variant -eq 'before') { $checkout } else { $preview }
    $env:APPDATA = Join-Path $gv $variant
    $env:CHRIST_FALLOW_QA_APPDATA = $env:APPDATA
    $out = Join-Path "$gv\review" $variant
    New-Item -ItemType Directory -Force -Path $env:APPDATA,$out | Out-Null
    $engineArgs = @('--resolution', '1600x900')
    $reviewArgs = @('--gallery-only')
    if ($variant -eq 'beats') {
        $engineArgs = @('--resolution', '1280x720', '--write-movie', "$gv\playthrough.avi")
        $reviewArgs = @()
    }
    & $godot --path $project --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync @engineArgs --script res://scripts/tools/build_gv_review.gd --log-file "$env:APPDATA\godot.log" -- "--height-dir=$tiles" "--out-dir=$out" @reviewArgs
    if ($LASTEXITCODE -ne 0) { throw "$variant capture failed." }
}
```

Convert the AVI with `ffmpeg -i "$gv\playthrough.avi" -vf "fps=30,format=yuv420p" -c:v libx264 -preset veryfast -crf 20 -c:a aac -b:a 160k -movflags +faststart "$gv\review\playthrough.mp4"`. Copy `preview/gv-assets.json` to `review/asset-manifest.json` and the staged Wave 10D Awakening Valley and Sunbough Forest mood images to `review/references/home.png` and `review/references/forest.png`. Run `python .\tools\world_layout\render_gv_gallery.py "$gv\review"` to compile the matched gallery and recording.

| Run | Result | Log |
| --- | --- | --- |
| O7 live assets, matched views | Exit `0`, 21 checks and 12 captures at 1600×900 | `%TEMP%\cf-gv\gallery-before\godot.log` |
| GV staged assets, matched views | Exit `0`, 21 checks and 12 captures at 1600×900. Six dressing models produced 20,321 placements and both ambience loops loaded. | `%TEMP%\cf-gv\gallery-after\godot.log` |
| GV recorded playthrough | Exit `0`, 31 checks and 10 captures. Completed all five Awakening steps, walked 1,180 m across the ford into Sunbough Forest in 189.02 simulated seconds, met the Sun-Stalkers, won a Beast Onslaught and landed a live hit against a three-person patrol. Godot logged an ObjectDB cleanup warning on movie exit. | `%TEMP%\cf-gv\p4\godot.log` |
| O7 live-world regression | Exit `0`, 134 checks, including the new live wildlife tick assertion. Godot logged the existing Vulkan shader-cache diagnostic. | `%TEMP%\cf-gv\shrine-regression\godot.log` |

The 43.37-second recording time-compresses the road walk and cuts to the camp approach. It uses scripted positioning for the shrine and patrol, with live inputs and combat resolution. A longer automated centreline attempt stalled 1.33 km along the route. The preview exposed a shrine tick that treated wildlife as wounded humans. It now checks the optional wound state and the O7 verifier ticks an active Beast Onslaught before killing its enemies.

Open `%TEMP%\cf-gv\gallery\index.html` for six matched views per region, the mood references, the review notes, and the recording. The owner approved the staged review on 28 November 2026. The verified asset commit is `a7029e5` on `overhaul-assets`. [Planned follow-up work](OVERHAUL_O0_O10.md#gv-follow-up-work)

### O6 Map UI verification

Phase O6 (`M1–M26`, `W22`, `W38`) passed the full M25 `(90%, 110%) × (1280×720, 1600×900, 1920×810)` Forward+ Vulkan readability matrix (`verify_map_fog.gd` and `verify_warband_rally.gd`) plus all five O6 regression suites sequentially on Forward+ Vulkan (`--path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync`, isolated `%TEMP%\cfo6_*` as `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`, `--height-dir=%TEMP%\cf-o4b-tiles`). The owner approved the zoom-band captures and `overhaul-o6` marks `a33c33a`.

| Script | Engine / extra args | Game args | Outcome & assertions | Log |
| --- | --- | --- | --- | --- |
| `verify_map_fog` (1280×720, 90%) | `--resolution 1280x720` | `--out-dir=<scratch>` | Exit `0` (`123` checks PASS) | `%TEMP%\cfo6_logs\verify_map_fog_1280x720_90.log` |
| `verify_map_fog` (1280×720, 110%) | `--resolution 1280x720` | `--large-ui` | Exit `0` (`123` checks PASS) | `%TEMP%\cfo6_logs\verify_map_fog_1280x720_110.log` |
| `verify_map_fog` (1600×900, 90%) | `--resolution 1600x900` | — | Exit `0` (`123` checks PASS) | `%TEMP%\cfo6_logs\verify_map_fog_1600x900.log` |
| `verify_map_fog` (1600×900, 110%) | `--resolution 1600x900` | `--large-ui` | Exit `0` (`123` checks PASS) | `%TEMP%\cfo6_logs\verify_map_fog_1600x900_110.log` |
| `verify_map_fog` (1920×810, 90%) | `--resolution 1920x810` | — | Exit `0` (`123` checks PASS) | `%TEMP%\cfo6_logs\verify_map_fog_1920x810.log` |
| `verify_map_fog` (1920×810, 110%) | `--resolution 1920x810` | `--large-ui` | Exit `0` (`123` checks PASS) | `%TEMP%\cfo6_logs\verify_map_fog_1920x810_110.log` |
| `verify_warband_rally` | `--resolution 1280x720` | `--out-dir=<scratch>` | Exit `0` (`50` checks PASS) | `%TEMP%\cfo6_logs\verify_warband_rally_1280x720.log` |
| `verify_campaign_ui` | `--resolution 1280x720` | — | Exit `0` (`126` PASS, `CAMPAIGN UI VERIFICATION PASSED`) | `%TEMP%\cfo6_logs\verify_campaign_ui_1280x720.log` |
| `verify_campaign_save` | `--disable-render-loop` | — | Exit `0` (`190` checks PASS) | `%TEMP%\cfo6_logs\verify_campaign_save.log` |
| `verify_arena_trials` | `--disable-render-loop` | — | Exit `0` (`135` checks PASS) | `%TEMP%\cfo6_logs\verify_arena_trials.log` |
| `verify_first_person_pov` | — | — | Exit `0` (`140` PASS, `FIRST PERSON POV VERIFICATION PASSED`) | `%TEMP%\cfo6_logs\verify_first_person_pov.log` |
| `verify_overhaul_grounding` | — | — | Exit `0` (`18` PASS, `CROWN RIDGES GAMEPLAY GROUNDING PASSED`) | `%TEMP%\cfo6_logs\verify_overhaul_grounding.log` |

### O7 World systems verification

Use Windows PowerShell 5.1 and run each Godot case to completion before starting the next. The verified 4.3 console executable ran Forward+ Vulkan on AMD Radeon Graphics. Each case had fresh `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` and a pre-created capture directory. The runs reused the baked tiles in `%TEMP%\cf-o4b-tiles`.

```powershell
$godot = $env:GODOT_EXE
if (-not $godot) { $godot = Join-Path $env:LOCALAPPDATA 'Godot\Godot_v4.3-stable_win64_console.exe' }
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
if (-not (Test-Path $tiles)) {
    New-Item -ItemType Directory -Path $tiles | Out-Null
    & $godot --headless --path . --script res://scripts/tools/bake_overhaul_heightfield.gd -- "--out-dir=$tiles"
    if ($LASTEXITCODE -ne 0) { throw 'Crown Ridges heightfield bake failed.' }
}
$logRoot = Join-Path $env:TEMP 'cfo7-reproduce'
$cases = @('world_systems', 'map_fog', 'warband_rally', 'campaign_save', 'wildcard_promotions',
    'distance_rings', 'distant_colonies', 'overhaul_grounding', 'arena_trials')
foreach ($name in $cases) {
    $run = Join-Path $logRoot $name
    if (Test-Path $run) { throw "Use a fresh directory for $name." }
    New-Item -ItemType Directory -Force -Path "$run\cap" | Out-Null
    $env:APPDATA = $run
    $env:CHRIST_FALLOW_QA_APPDATA = $run
    $resolution = if ($name -eq 'world_systems') { '1600x900' } else { '1280x720' }
    $flags = @()
    if ($name -in @('campaign_save', 'distance_rings', 'distant_colonies', 'arena_trials')) {
        $flags += '--disable-render-loop'
    }
    & $godot --path . --rendering-method forward_plus --rendering-driver vulkan --fixed-fps 60 --disable-vsync --resolution $resolution @flags --script "res://scripts/tools/verify_$name.gd" --log-file "$run\godot.log" -- "--height-dir=$tiles" "--out-dir=$run\cap"
    if ($LASTEXITCODE -ne 0) { throw "$name failed with exit $LASTEXITCODE." }
}
powershell -NoProfile -ExecutionPolicy Bypass -File .\tools\check_binary_budget.ps1 -Staged
```

| Script | Assertions | Log |
| --- | --- | --- |
| `verify_world_systems` | 133 checks for seeded placements, shrine confirmation and all four encounters, warband combat, reward and failure rules, dormant and spent states, v5 reloads, landmark effects, and eight apexes. Two intervals on each main road took 48.67–49.88 s on foot. | `%TEMP%\cfo7-regression\world_systems\godot.log` |
| `verify_map_fog` | 123 checks for 3-state fog, scouting and map input, and warm and cold v5 restores | `%TEMP%\cfo7-regression\map_fog\godot.log` |
| `verify_warband_rally` | 50 checks for squad selection and orders, ford and gate traversal, truce, reload, and Arena map rules | `%TEMP%\cfo7-regression\warband_rally\godot.log` |
| `verify_campaign_save` | 190 checks for campaign entry points, snapshot validation, compatibility, and persistence | `%TEMP%\cfo7-regression\campaign_save\godot.log` |
| `verify_wildcard_promotions` | 54 checks for solid beacon bases and open fords, cache prompts and rewards, blueprints, and quickload and Continue | `%TEMP%\cfo7-regression\wildcard_promotions\godot.log` |
| `verify_distance_rings` | 21 checks for rival, wildlife, and nomad scaling and idempotent warm and cold restore | `%TEMP%\cfo7-regression\distance_rings\godot.log` |
| `verify_distant_colonies` | 25 checks for colony hysteresis, combat, conservation, and v5 restore. Live and simplified resources differed by 7.8%, with matching power, population, and raid target. | `%TEMP%\cfo7-regression\distant_colonies\godot.log` |
| `verify_overhaul_grounding` | 20 checks for terrain contact, camera and chieftain movement, lava, wildlife, and NPC routing | `%TEMP%\cfo7-regression\overhaul_grounding\godot.log` |
| `verify_arena_trials` | 135 checks for Arena controls, combat isolation, Sandjaw's separate head volume, and bout cleanup on reload | `%TEMP%\cfo7-regression\arena_trials\godot.log` |
| `check_binary_budget.ps1 -Staged` | `BINARY BUDGET OK` | `%TEMP%\cfo7-regression\binary-budget.log` |

All nine Godot runs and the staged binary budget exited `0`. The Vulkan logs include the shader-cache write diagnostic also seen in O6. The dedicated verifier captured the confirmation card at `%TEMP%\cfo7-regression\world_systems\cap\shrine-confirmation.png`.

### O5 exit verification

Phase O5 closed with `--procedural-roster` retired from [CragBornTrial](../../scripts/entities/crag_born_trial.gd), [HumanUnit](../../scripts/entities/human_unit.gd), and all unit verifiers (`HumanMeshBuilder` stays only for Awakening character preview and the showcase scene), two passing `1600×900` default Forward+ Vulkan `battle-30` runs (`15.869 ms` and `14.919 ms` median wall frame, `<= 16.7 ms`), and zero failures across the post-edit sequential sweep on AMD Radeon Graphics with isolated `%TEMP%` app data and `--height-dir=%TEMP%/cf-o4b-tiles`.

| Script | Engine flags | Game args | Outcome & assertions | Log |
| --- | --- | --- | --- | --- |
| `benchmark_campaign_frames` (#1) | `--resolution 1600x900 --disable-vsync --max-fps 0 --quit-after 500` | `--scenario=battle-30 --warmup=45 --samples=100` | Exit 0: wall `15.869 ms` median (`29.722 ms` p95), phys `7.431 ms`, GPU `8.115 ms`, render CPU `2.131 ms`, `1427` draws, standing `[30, 30]`, swings `[10, 4]` | `%TEMP%/c6-final-bench-01/godot.log` |
| `benchmark_campaign_frames` (#2) | `--resolution 1600x900 --disable-vsync --max-fps 0 --quit-after 500` | `--scenario=battle-30 --warmup=45 --samples=100` | Exit 0: wall `14.919 ms` median (`19.988 ms` p95), phys `7.119 ms`, GPU `7.675 ms`, render CPU `2.055 ms`, `1427` draws, standing `[30, 30]`, swings `[6, 7]` | `%TEMP%/c6-final-bench-02/godot.log` |
| `verify_npc_melee` | `--fixed-fps 60 --disable-vsync --disable-render-loop --quit-after 3500` | `--rank-duels` | Exit 0 (`NPC MELEE VERIFICATION PASSED (31 checks)`) | `%TEMP%/o5-final-01-npc-melee/godot.log` |
| `verify_chieftain_combat` | `--fixed-fps 60 --disable-vsync --quit-after 1800` | — | Exit 0 (`CHIEFTAIN COMBAT VERIFICATION PASSED (35 checks)`) | `%TEMP%/o5-final-02-chieftain/godot.log` |
| `verify_downed_combat` | `--fixed-fps 60 --disable-vsync --quit-after 2000` | — | Exit 0 (`DOWNED COMBAT VERIFICATION PASSED (30 checks)`) | `%TEMP%/o5-final-03-downed/godot.log` |
| `verify_combat_wounds` | `--fixed-fps 60 --disable-vsync --quit-after 2000` | — | Exit 0 (`COMBAT WOUND VERIFICATION PASSED (32 checks)`) | `%TEMP%/o5-final-04-wounds/godot.log` |
| `verify_combat_feedback` | `--fixed-fps 60 --disable-vsync --quit-after 2500` | `--out-dir=<scratch>` | Exit 0 (`COMBAT FEEDBACK PASSED (33/33 checks)`) | `%TEMP%/o5-final-05-feedback/godot.log` |
| `verify_projectile_impacts` | `--fixed-fps 60 --disable-vsync --quit-after 2000` | — | Exit 0 (`PROJECTILE IMPACT VERIFICATION PASSED (13 checks)`) | `%TEMP%/o5-final-06-proj/godot.log` |
| `verify_o5e_arena_controls` (UI) | `--fixed-fps 60 --disable-vsync --quit-after 3000` | `--out-dir=<scratch> --controls-only --capture` | Exit 0 (`O5E ARENA CONTROLS PASSED layout=B checks_failed=0`, 22 PASS) | `%TEMP%/o5-final-07-o5e-ctrl/godot.log` |
| `verify_o5e_arena_controls` (Matrix) | `--fixed-fps 60 --disable-vsync --disable-render-loop --quit-after 34000` | `--out-dir=<scratch>` | Exit 0 (`O5E ARENA CONTROLS PASSED layout=B checks_failed=0`, 38 PASS) | `%TEMP%/o5-s3b-07-o5e-matrix/godot.log` |
| `verify_arena_trials` | `--fixed-fps 60 --disable-vsync --disable-render-loop --quit-after 10000` | — | Exit 0 (`ARENA TRIALS VERIFICATION PASSED (135 checks)`) | `%TEMP%/o5-s3b-08-arena/godot.log` |
| `verify_equipment_system` | `--fixed-fps 60 --disable-vsync --quit-after 10000` | — | Exit 0 (`EQUIPMENT SYSTEM VERIFICATION PASSED (221 checks)`) | `%TEMP%/o5-final-09-equip/godot.log` |
| `verify_first_person_pov` | `--fixed-fps 60 --disable-vsync --quit-after 10000` | `--out-dir=<scratch>` | Exit 0 (`FIRST PERSON POV VERIFICATION PASSED`, 148 PASS) | `%TEMP%/o5-final-10-fp-pov/godot.log` |
| `verify_audio_system` | `--fixed-fps 60 --disable-vsync --quit-after 10000` | `--combat-cues` | Exit 0 (`COMBAT CUE VERIFICATION PASSED (22 checks)`) | `%TEMP%/o5-final-11-audio/godot.log` |
| `verify_warband_rally` | `--fixed-fps 60 --disable-vsync --quit-after 12000` | `--out-dir=<scratch>` | Exit 0 (`WARBAND RALLY VERIFICATION PASSED`, 28 PASS) | `%TEMP%/o5-final-12-rally/godot.log` |
| `verify_overhaul_terrain` | `--fixed-fps 60 --disable-vsync --quit-after 12000` | `--walk` | Exit 0 (`CROWN RIDGES FORWARD+ TERRAIN PASSED`, 33 PASS) | `%TEMP%/o5-final-14-terrain-walk/godot.log` |
| `verify_overhaul_grounding` | `--fixed-fps 60 --disable-vsync --quit-after 8500` | `--out-dir=<scratch>` | Exit 0 (`CROWN RIDGES GAMEPLAY GROUNDING PASSED`, 20 PASS) | `%TEMP%/o5-final-15-grounding/godot.log` |
| `verify_crag_born` | `--fixed-fps 60 --disable-vsync --quit-after 3500` | `--out-dir=<scratch>` | Exit 0 (`CRAG-BORN PILOT PASSED`) | `%TEMP%/o5-s3c-16-crag-full/godot.log` |
| `verify_skinned_lineages` | `--fixed-fps 60 --disable-vsync --quit-after 3500` | `--out-dir=<scratch>` | Exit 0 (`SKINNED LINEAGES VERIFICATION PASSED`) | `%TEMP%/o5-s3c-17-lineages/godot.log` |
| `verify_role_kits` | `--fixed-fps 60 --disable-vsync --quit-after 3500` | `--out-dir=<scratch>` | Exit 0 (`ROLE KIT VERIFICATION PASSED`) | `%TEMP%/o5-s3b-18-role-kits/godot.log` |
| `verify_flintmask_scout` | `--fixed-fps 60 --disable-vsync --quit-after 3500` | `--out-dir=<scratch>` | Exit 0 (`FLINTMASK SCOUT VERIFICATION PASSED`) | `%TEMP%/o5-s3c-19-scout/godot.log` |
| `verify_campaign_save` | `--fixed-fps 60 --disable-vsync --disable-render-loop --quit-after 10000` | — | Exit 0 (`CAMPAIGN SAVE VERIFICATION PASSED (190 checks)`) | `%TEMP%/o5-final-20-save/godot.log` |
| `verify_distant_colonies` | `--fixed-fps 60 --disable-vsync --quit-after 10000` | — | Exit 0 (`DISTANT COLONIES VERIFICATION PASSED`, 25 PASS, `gain_diff=0.078`) | `%TEMP%/o5-final-21-distant/godot.log` |

### O5a damage model checkpoint

The seven weapon definitions have a primary damage type. Human weapon damage uses head, torso, arms and legs, with armour coverage and a resistance for each type. Bone Guard, for example, covers the torso and arms and reduces stab damage there by 30%. Head damage is weighted at 1.35×, torso at 1.0× and limbs at 0.80×. Arrows and javelins use the earliest swept contact with the current human hit volume, classified in body-local space. Existing broad melee strikes use the torso until posed bone contacts are in place. [Damage calculation](../../scripts/entities/unit_stats.gd) · [Projectile routing](../../scripts/entities/projectile_3d.gd)

For the focused gameplay checks, use the isolated launcher below with engine arguments `--fixed-fps 60 --quit-after 10000` and no additional game arguments. `verify_equipment_system` exited 0 with 217 assertions in `%TEMP%/cf-o5a-equipment-d81742/godot.log`. The new checks cover the four body zones, equal-force melee hits with each damage type, and live arrows to the head and torso with and without Bone Guard. The suite also passed its approved knockback and equipment save/load cases. The log includes a Vulkan shader-cache diagnostic.

The Arena suite exited 0 with 135 assertions using the same Vulkan command plus `--disable-render-loop`. It covered Trial, Exhibition, knockouts, save handling, and the Tier V ranged cases. See `%TEMP%/cf-o5a-arena-sim-83cace/godot.log`. Render-enabled launches logged Vulkan buffer allocation errors and were stopped before completion. See `%TEMP%/cf-o5a-verify_arena_trials-dafde4/godot.log` and `%TEMP%/cf-o5a-arena-da71e0/godot.log`. The passing Arena run verifies gameplay and scene state with rendering disabled.

#### O5a posed projectile verification

Arrows and javelins use the first posed bone volume along the projectile direction to select the damage zone on a skinned human. The existing swept sphere still selects the target. If the probe crosses no bone volume or the unit uses the procedural roster, it uses the upright zone estimate. The bone volumes follow the rig scale and use its current pose. Broad melee still resolves to the torso. [Projectile routing](../../scripts/entities/projectile_3d.gd) · [Bone volumes](../../scripts/entities/skinned_tribesman_trial.gd)

Use the Forward+ Vulkan launcher under [O4b final review verification](#o4b-final-review-verification). Set `$engineArgs = @('--fixed-fps', '60', '--quit-after', '10000')`, then append the engine argument in the table when present. Set `$gameArgs` from each row. Each launch uses a fresh directory for both app data variables.

| Script | Extra engine arguments | Game arguments | Exit and log |
| --- | --- | --- | --- |
| `verify_equipment_system` | — | — | Exit 0, 221 checks. The live arrow delivered 37.80 damage to the head after it moved outside the upright head zone and to the head in the original pose. `%TEMP%/cf-o5a-posed-final-d6e9db/godot.log`. |
| `verify_equipment_system` | — | `--procedural-roster` | Exit 0, 210 checks. The procedural zone estimate and equipment paths passed. The log includes a shader-cache diagnostic. `%TEMP%/cf-o5a-posed-procedural-071f2a/godot.log`. |
| `verify_arena_trials` | `--disable-render-loop` | — | Exit 0, 135 checks. Trial and Exhibition gameplay, isolation, reload and Sandjaw projectile checks passed. Rendering was disabled and startup logged null-material diagnostics. `%TEMP%/cf-o5a-posed-arena-cdb3b0/godot.log`. |

The initial moved-head test failed while the probe read Godot's sphere result as a single vector. The final probe reads the contact point from the returned packed array. `%TEMP%/cf-o5a-posed-equipment-924e9a/godot.log` records the initial exit 1.

#### O5a combat wounds verification

Typed hits that deal at least 12% of max HP after mitigation can cause bleeding, limb injury, or daze. Bleeding drains 0.45 HP/s and bottoms out at 1 HP. Campfire care reaches 10 m, Shaman care 3 m, and Healing Shack care 6.5 m. Healing blessings also stop bleeding. Arm injuries give 0.75× damage and 1.25× attack cooldown. Leg injuries give 0.75× movement speed. Limbs recover in two campaign days at the standard rate, with 4× recovery by a Healing Shack. Blunt head hits daze for one second or three seconds from 25% of max HP. Active Arena bouts use the bout’s injury rules and suspend regular wound timers. Distant colonies apply home camp care at dusk for members based at home. Abstract travellers advance untreated wounds and regain route speed when a leg heals. [Rules](../../scripts/core/wound_rules.gd) · [Verifier](../../scripts/tools/verify_combat_wounds.gd)

Use the Forward+ Vulkan launcher under [O4b final review verification](#o4b-final-review-verification) at 1280×720, with `$gameArgs = @()` and the engine arguments below. Each row uses fresh isolated app data. Logs are relative to `%TEMP%`.

| Script | Engine arguments | Exit and log |
| --- | --- | --- |
| `verify_combat_wounds` | `--fixed-fps 60 --quit-after 10000` | Exit 0, 29 checks. Live physics drained 0.240 HP in about half a second. Warm and cold v5 loads restored 88.661 HP, bleeding, and both limb injuries. The suite staged placements for treatment, passed elapsed campaign time into the wound update for recovery, and verified abstract travel and saved wound validation. `cf-o5a-wounds-final-3ee4ab/godot.log`. |
| `verify_combat_wounds` | `--fixed-fps 60 --quit-after 10000 --disable-render-loop` | Exit 0, 30 checks, including a new hit that leaves 0.50 HP. Applying its arm penalty preserves that exact HP. Rendering was disabled and the log includes shader-cache diagnostics. `cf-o5a-wounds-hp-edge-229214/godot.log`. |
| `verify_equipment_system` | `--fixed-fps 60 --quit-after 10000` | Exit 0, 221 checks, including typed damage, posed projectile zones, knockback, gear, and v5 reloads. The log includes a shader-cache diagnostic. `cf-o5a-wounds-equipment-cf6a2b/godot.log`. |
| `verify_campaign_save` | `--fixed-fps 60 --quit-after 10000` | Exit 0, 190 checks. Campaign v5 validation and complete reload regression. `cf-o5a-wounds-save-d22b56/godot.log`. |
| `verify_distant_colonies` | `--fixed-fps 60 --quit-after 10000` | Exit 0, 25 checks. Resource gain differed by 8.6%, with matching population, military power and raid target. Warm and cold loads preserved the ID ledger. The log includes shader-cache diagnostics. `cf-o5a-wounds-distant-e25060/godot.log`. |
| `verify_arena_trials` | `--fixed-fps 60 --quit-after 10000 --disable-render-loop` | Exit 0, 135 checks. Bout isolation, knockouts and reloads passed. Rendering was disabled and the log includes null-material diagnostics. `cf-o5a-wounds-arena-18282f/godot.log`. |
| `verify_travelling_groups` | `--max-fps 60 --quit-after 15000` | Exit 0, 55 checks. Routes, trade and casualty accounting, and cold reload conservation passed. The log includes shader-cache diagnostics. `cf-o5a-wounds-traffic-05b439/godot.log`. |

The first focused run used exact dictionary equality across JSON and failed both reload assertions. The verified run compares individual timers within floating-point precision and checks the actual wound keys and bleeding flag. `cf-o5a-wounds-focused-31dd39/godot.log` records the initial exit 1.

#### O5a projectile impacts and wildlife verification

Arrows and javelins attach to the struck bone or visible shield and follow its pose. Each target carries up to eight impacts. Healing, treatment and death clear the visuals. Shields select the surface for an impact, and damage uses the existing armour calculation. Embedded visuals live in the scene and reset on reload or a visual rebuild. [Projectile routing](../../scripts/entities/projectile_3d.gd) · [Impact visuals](../../scripts/entities/projectile_impact.gd)

Wildlife uses animated `HitZone_*` marker bounds when an authored model provides them. Older models use the existing body volume, a head volume and a low leg band. Typed damage weights the head at 1.25× and legs at 0.80×. The Slateback body reduces blunt, slash and stab by 10%, 20% and 15% before species armour. Sandjaw uses 10%, 15% and 10%. At 30 raw stab damage, live Slateback shots dealt 21.90 HP to the body, 33.90 HP to the head and 20.40 HP to a leg. Broad melee applies typed damage to the body. [Wildlife zones](../../scripts/entities/wildlife_hit_zones.gd)

The asset agent owns promotion of the snapped projectile GLBs and updated wildlife. The current project uses procedural snapped shafts and earlier wildlife models. The verifier loads staged GLBs directly to test marker hiding, all three zones, bone attachment and the two rigid projectile scenes. [Verifier](../../scripts/tools/verify_projectile_impacts.gd)

Use the [isolated Forward+ Vulkan launcher](#o4b-final-review-verification) with `$engineArgs = @('--fixed-fps', '60', '--quit-after', '10000')`. Append any extra engine flag in the table. For the staged row set `$gameArgs` as follows.

```powershell
$staged = Join-Path (Get-Location).Path 'captures/galleries'
$gameArgs = @(
    "--staged-wildlife=$(Join-Path $staged 'ga-wave6-o0-contracts/glbs/slateback_boar.glb')",
    "--staged-arrow=$(Join-Path $staged 'ga-wave9/glbs/stuck_arrow_snapped.glb')",
    "--staged-javelin=$(Join-Path $staged 'ga-wave9/glbs/stuck_javelin_snapped.glb')"
)
```

| Script | Extra engine and game args | Exit and log |
| --- | --- | --- |
| `verify_projectile_impacts` | Staged game args above | Exit 0, 21 checks. Animated human bone, shield, healing and death cleanup, eight-impact limit, live wildlife damage and staged GLBs. The log includes shader-cache diagnostics. `%TEMP%/cf-o5a-impact-markers-75bcee/godot.log`. |
| `verify_projectile_impacts` | `--procedural-roster` | Exit 0, 11 checks. Procedural human attachment, shield contact, cleanup and live wildlife damage. `%TEMP%/cf-o5a-impact-procedural-ab447a/godot.log`. |
| `verify_equipment_system` | None | Exit 0, 221 checks, including posed zone damage, equipment and warm/cold reloads. `%TEMP%/cf-o5a-impact-equipment-final-b0896a/godot.log`. |
| `verify_arena_trials` | `--disable-render-loop` | Exit 0, 135 checks, including Sandjaw head contact and bout isolation. Rendering was disabled and startup recorded null-material diagnostics. `%TEMP%/cf-o5a-impact-arena-f0321c/godot.log`. |

The initial verifier preloaded a projectile script that references campaign autoloads before startup. It now loads the script after campaign services are available. `%TEMP%/cf-o5a-impact-focused-e510f2/godot.log` records the compile error.

#### O5a downed combat and hit reaction verification

Ordinary combat at 0 HP incapacitates non-leaders in a faction for up to 60 seconds. Allied field aid and Shaman rescue use the existing paths. An untreated combat casualty dies and credits the attacker who downed them. The elapsed timer for a subdued rebel still uses defection. A typed hit can finish an exposed hostile casualty. Truces, allied ownership and Healing Shack treatment protect downed units. The v5 record stores their original faction and source of downing, with a legacy default for subdued rebels. Downed members still count towards faction survival.

An overkill hit exceeds remaining HP by at least half of max HP. Overkill and finishers use the S4 twelve-body ragdoll for skinned units within 25 m of the chieftain or camera. Each physical body collides with world geometry, with at most one rig built per physics frame. Distant or procedural deaths use the death animation. Leader succession and conquest use the existing death paths. Arena combatant knockouts use the bout recovery path.

The secondary blunt stagger uses damage after armour and lineage resistance. From 25% of max HP by that measure it lasts 0.30–0.60 s, and the approved knockback retains its own timing when its roll succeeds. Stabs dealing at least 8% of max HP after armour pin movement to 65% for 0.20–0.45 s, including ranged kiting and knife flanking. Slashes use the light flinch in the absence of heavy knockback or a boss or brute reaction. Arm and leg injuries use the persistent wound rules above. [Ragdoll](../../scripts/entities/human_ragdoll.gd) · [Damage path](../../scripts/entities/human_unit.gd)

Use the [isolated Forward+ Vulkan launcher](#o4b-final-review-verification) at 1280×720 with the engine and game arguments below. Each row uses a new directory for both app data variables. The focused verifier uses live weapon damage, the chieftain cleave and interaction handlers, projectile physics, and the same v5 snapshot for warm and cold loads. The fixture stages opponents and advances the casualty and treatment timers directly.

| Script | Engine arguments | Game arguments | Exit and log |
| --- | --- | --- | --- |
| `verify_downed_combat` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 30 checks. Warm and cold restore kept the original factions and downing factions. Finisher and overkill bodies stayed within 3 m after 32 physics frames. The unarmoured Crag-Born stagger measured 0.37 s, and the same hit in Pelt Mantle caused no stagger. `%TEMP%/cf-o5a-down-checkpoint-2b7948/godot.log`. |
| `verify_downed_combat` | `--fixed-fps 60 --quit-after 10000` | `--procedural-roster` | Exit 0, 27 checks. Death animation fallback, rescue, reactions, and reloads. `%TEMP%/cf-o5a-down-checkpoint-procedural-0a670a/godot.log`. |
| `verify_equipment_system` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 221 checks. Approved War Club timing, lineage resistance, armour, and gear persistence. `%TEMP%/cf-o5a-down-resolved-equipment-e02c3f/godot.log`. |
| `verify_campaign_save` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 190 checks. General v5 save and reload. `%TEMP%/cf-o5a-down-save-cec777/godot.log`. |
| `verify_arena_trials` | `--fixed-fps 60 --quit-after 10000 --disable-render-loop` | None | Exit 0, 135 checks. Bout knockout, isolation, and persistence. Rendering was disabled and startup emitted null-material diagnostics. `%TEMP%/cf-o5a-down-arena-1cf336/godot.log`. |
| `verify_combat_wounds` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 30 checks. Wounds, care, and reloads. `%TEMP%/cf-o5a-down-wounds-78a512/godot.log`. |
| `verify_projectile_impacts` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 13 checks. Bone and shield attachment, cleanup, and live wildlife hits. `%TEMP%/cf-o5a-down-impacts-99a9eb/godot.log`. |
| `verify_travelling_groups` | `--max-fps 60 --quit-after 15000` | None | Exit 0, 55 checks. Casualty and cargo accounting, and cold reload conservation. `%TEMP%/cf-o5a-down-traffic-c0c90b/godot.log`. |
| `verify_diplomacy_leaders` | `--max-fps 60 --quit-after 15000` | None | Exit 0. Truce, succession, and conquest paths. `%TEMP%/cf-o5a-down-diplomacy-4d208a/godot.log`. |
| `verify_first_person_pov` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 140 checks. Cleave, succession, conquest modal input, and mounted reloads. `%TEMP%/cf-o5a-down-pov-final-98f214/godot.log`. |
| `verify_audio_system` | `--fixed-fps 60 --quit-after 10000` | `--combat-cues` | Exit 0, 22 checks. Ranged release, shield and heavy impact audio and visuals. `%TEMP%/cf-o5a-down-audio-0b83c3/godot.log`. |

Two equipment runs exited 1. The first measured 0.60 s after successful War Club knockback, and the second measured an extra 0.33 s of blunt stagger through Goliath resistance. See `%TEMP%/cf-o5a-down-equipment-7bc678/godot.log` and `%TEMP%/cf-o5a-down-equipment-final-9d4566/godot.log`. The final equipment run verified both approved outcomes. Two focused runs exited 1 when their Crag-Born fixture fell short of the asserted duration after resistance. The updated fixture strikes with 48% of unarmoured max HP and checks the 0.30 s minimum, then repeats the same force with Pelt Mantle. See `%TEMP%/cf-o5a-down-resolved-dd447f/godot.log` and `%TEMP%/cf-o5a-down-resolved-procedural-56c457/godot.log`. Several passing logs also include Vulkan shader-cache diagnostics.

The first POV run reported exit 0 after a script error skipped the conquest checks. The fixture now brings its abstract rival into live simulation and asserts the leader is present before the lethal hit. The final run reached the modal, verified blocked input, and resumed the reticle after resolving conquest. `%TEMP%/cf-o5a-down-pov-560689/godot.log` records the original error.

### O5b NPC melee contact verification

When the attacker or its intended target is within 25 m of the camera or chieftain, an armed skinned NPC commits to its current target and aim point. The attack uses the equipped model's shaft from the animated hand pose. It samples shaft and endpoint movement during the active strike and resolves against four posed human body zones or the wildlife volumes. The hit can deal damage and award Training XP once. If the target escapes, the swing can miss. Truce, stagger, Retreat and Rally cancel pending damage. Contact stances range from roughly 0.8 m for knives to 1.3 m for spears before scaling for the rig. The existing range-based path applies outside the detail radius, to the procedural roster, and to unarmed self-defence, Warhorn militia and building attacks. [Swing rules](../../scripts/entities/npc_melee_swing.gd) · [Combat routing](../../scripts/entities/unit_combat_ai.gd)

Use the [isolated Forward+ Vulkan launcher](#o4b-final-review-verification) on Godot 4.3 at 1280×720. The focused verifier uses staged starts and normal physics after initiating attacks. The fixture holds its targets at a known range and moves one target during windup.

| Script | Engine arguments | Game arguments | Exit and log |
| --- | --- | --- | --- |
| `verify_npc_melee` | `--fixed-fps 60 --quit-after 1800` | None | Exit 0, 15 checks. Six armed attacks connected after windup. The moving target escaped, truce blocked damage and the distant strike used the range-based path. `%TEMP%/cf-o5b-contact-compile-59a590/godot.log`. |
| `verify_audio_system` | `--fixed-fps 60 --quit-after 10000` | `--combat-cues` | Exit 0, 22 checks. The Club Brute cue follows contact in both camera views. `%TEMP%/cf-o5b-audio-contact-544f1f/godot.log`. |
| `verify_arena_trials` | `--fixed-fps 60 --quit-after 10000 --disable-render-loop` | None | Exit 0, 135 gameplay checks, including bout isolation, knockout and reload. Rendering was disabled. `%TEMP%/cf-o5b-arena-contact-7b7e5a/godot.log`. |
| `verify_perks_leveling` | `--fixed-fps 60 --quit-after 10000 --disable-render-loop` | None | Exit 0, 95 checks. The delayed hit awarded the exact 50% Battle-Hardened Veterans training bonus. Rendering was disabled. `%TEMP%/cf-o5b-perks-sim-f31957/godot.log`. |

The scratch pose probe measured the weapon endpoints over each authored clip. The default spear clip lasts 0.60 s and its forward endpoint reaches 1.32 m at 0.36 s on the measured Crag-Born rig. The Club Smash and Knife Slash clips last 0.47 s and 0.43 s. `%TEMP%/cf-o5b-profile-ddf897/godot.log` contains the samples. The first focused launch found an inferred reach type error and was superseded. See `%TEMP%/cf-o5b-contact-initial-6d04ac/godot.log`.

The render-enabled perks run passed its 50% combat Training XP assertion, then hit Vulkan buffer allocation errors. It was stopped before suite completion. See `%TEMP%/cf-o5b-perks-contact-cb752b/godot.log`.

#### O5b rank-dependent aim and defense

Ranks I–V interpolate from a 6% to 62% chance to aim above torso armour. The aim is chosen at windup and damage uses the zone the weapon reaches. Eligible melee NPCs facing an incoming windup guard 14% to 34% of the time and parry another 4% to 18%. A guard scales the incoming force to 78% at Rank I and 50% at Rank V. A parry cancels the damage and staggers the attacker for 0.20–0.42 s. A successful defense opens a counter in at most 0.24 s at Rank I and 0.04 s at Rank V. Defense is available to both the player warband and rival NPCs during nearby contact combat.

Using the same launcher at 1280×720, `verify_npc_melee` exited 0 with 20 checks at `--fixed-fps 60 --quit-after 1800`. The live Rank V guard took 2.00 HP and opened a 0.04 s counter, and the parry caused 0.42 s of stagger and awarded zero attacker Training XP. An NPC overkill contact created the existing ragdoll, and deleting a target during windup cleanly cancelled the swing. The fixture selects deterministic rolls to exercise both defense outcomes. `%TEMP%/cf-o5b-rank-counter-focused-08852f/godot.log`.

The same launcher and arguments passed 22 checks after adding both Retreat inputs. F4 and the HUD button each cancelled a committed NPC attack during windup. `%TEMP%/cf-o5b-contact-inputs-8d19e5/godot.log`.

The final combat cue regression exited 0 with 22 checks. Use `verify_audio_system` with `--fixed-fps 60 --quit-after 10000` and game argument `--combat-cues`. `%TEMP%/cf-o5b-rank-audio-e81ea6/godot.log`. The final `verify_arena_trials` rerun exited 0 with 135 checks using the same engine arguments plus `--disable-render-loop` and no game arguments. `%TEMP%/cf-o5b-rank-arena-a3a9dc/godot.log`.

The same script with `--fixed-fps 60 --quit-after 3500 --disable-render-loop` and game argument `--rank-duels` exited 0 with 21 checks. Two spear duels and two club duels started with matched HP and attack damage, with the veteran on each side once per weapon. At five seconds Rank V led in all four. The Rank I / V remaining HP pairs were 51.14 / 68.08, 39.69 / 104.86, 31.48 / 70.25 and 13.24 / 112.40. The setup equalizes patron and home-camp position. These are seeded gameplay trials with rendering disabled. `%TEMP%/cf-o5b-rank-counter-duels-8084bf/godot.log`.

The previous equal-starting-HP run led in two of four duels. The final version adds rank-dependent counter timing and controls for faction patron and retreat distance. `%TEMP%/cf-o5b-rank-duels-final-2feb1f/godot.log` records the exit 1.

#### O5b 30-versus-30 performance

Run the isolated launcher above with `--resolution 1600x900`, `$script = 'benchmark_campaign_frames'`, and `$engineArgs = @('--max-fps', '0', '--quit-after', '500')`. Use `$gameArgs = @('--scenario=battle-30', '--warmup=45', '--samples=150')` for the initial valid measurement. The benchmark uses AMD Radeon Graphics, Forward+ Vulkan, 100% 3D scale, default 2× MSAA, and sun shadows. It enters through the Crown Ridges campaign with two 30-warrior groups, with the rival side registered as a live travelling raid. The warmup and samples run with active combat.

The initial fixture lost its rival group to normal distant-colony abstraction before sampling. The benchmark now rejects that state and the swing validates its target before using the Arena filter. See `%TEMP%/cf-o5b-battle-30-f5b82b/godot.log` for the invalid measurement. The first valid run exited 0 at 242.04 ms median frame time and 269.74 ms p95. All 150 frames exceeded 16.7 ms. There were 30 and 26 standing at the start of sampling, and 21 and 14 at the end. `%TEMP%/cf-o5b-battle-30-live-a38b62/godot.log`.

The final combat code used the same command with `--samples=100` and exited 0. Median frame time was 251.15 ms, p95 was 280.67 ms, and all 100 frames exceeded 16.7 ms. Median scene physics tick and measured viewport GPU time were 24.88 ms and 65.14 ms. The sampled battle began with 30 and 27 standing and ended with 24 and 16. The 60 fps gate remains open. `%TEMP%/cf-o5b-battle-30-counter-194bc8/godot.log`.

### O5c chieftain combat

Layout B uses hold and flick on left mouse for a directional melee swing. A tap thrusts. Horizontal motion chooses the side, downward motion chooses an overhead swing, and upward motion chooses a rising swing. The camera keeps its angle during windup. First-person strikes use the view direction, and command-zoom strikes use the ground cursor at windup. A flick can release after 66 ms without further motion, or on mouse release. F throws the javelin, I inspects the unit under the pointer or reticle, and right drag looks or orbits. Hold X and move the mouse to aim the guard. X is the chosen guard binding for this implementation. Building keeps its own mouse controls. The layout A comparison flag is `--combat-layout-a`. It retains the contextual click and quick right-click javelin with the same motion swing available when attacking. The command strip and scored Arena input comparison are scheduled in O5e. [Player controls](../../scripts/entities/player_controller.gd) · [Stamina and strike trajectory](../../scripts/entities/chieftain_combat.gd)

The sweep uses a weapon-length segment for each strike and probes human posed zones, wildlife volumes, and building collision. The held javelin reaches 2.60 m in melee. The resolver checks intervening collision and records each target once per swing. The skinned weapon and first-person viewmodel follow the strike direction. Intersecting active blades within 0.14 m cancel the strikes and stagger both fighters. A frontal guard reduces incoming raw weapon damage from NPC melee to 35%. Guard within 0.16 s of contact to parry for 0.48 s of attacker stagger. Side or rear hits can pass outside the guard, depending on its aim.

The chieftain has 100 stamina. Swings cost 12–26 according to flick speed, sprint costs 18 per second, and dash costs 26. Guard costs 10 per second plus 8 for a block or 12 for a parry. Stamina recovers at 24 per second after 0.70 s without exertion. A fully rested tap uses 0.78× force and 0.54 s, and a full-speed flick uses 1.40× force and 0.31 s. An empty-stamina tap uses about 0.35× force and 0.74 s. Nearby and distant melee NPCs use a 100-point reserve. Standard and heavy strikes cost 13 and 17, and nearby guards and parries cost 7 and 11. Recovery is 13 per second after 0.50 s of rest. At zero stamina the NPC strike uses 50% damage and a 65% animation rate, with the nearby clip and contact window scaled together. Player stamina persists in v5 and defaults to full in earlier v5 saves. Gestures, guard, and NPC effort reset on reload.

Use the [isolated Forward+ Vulkan launcher](#o4b-final-review-verification) on Godot 4.3 at 1280×720. The strike and stamina checks use live physics and campaign inputs. The blade-versus-blade check pairs an active chieftain strike with staged separated and crossing segments. The timed parry also runs against a live NPC's animated attack. The later O5e Arena trials cover human input timing and command accuracy.

| Script | Engine arguments | Game arguments | Exit and log |
| --- | --- | --- | --- |
| `verify_chieftain_combat` | `--fixed-fps 60 --quit-after 1800` | None | Exit 0, 35 checks. Command and first-person strikes, timed parry, NPC exhaustion, sprint and dash, camera lock, layout B, and warm/cold v5 stamina. A fully charged flick dealt 34.05 damage once. A downward thrust finished a prone enemy, and a javelin thrust missed a target 5 m away. `%TEMP%/cf-o5c-published-537df5/godot.log`. |
| `verify_first_person_pov` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 140 checks. The side swing moved the viewmodel across the viewport. Pitched and elevated contacts, the reticle Inspector, suppression by modal UI, succession, and riding reloads passed. `%TEMP%/cf-o5c-pov-final-ea7b08/godot.log`. |
| `verify_opening_tutorial` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 83 checks. The guide completes with a real left-mouse flick and F javelin. `%TEMP%/cf-o5c-opening-48bc0c/godot.log`. |
| `verify_campaign_save` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 190 checks. The guard attack fixture waits for the live warrior to close on the wolf and land the animated hit. `%TEMP%/cf-o5c-save-final-1996f7/godot.log`. |
| `verify_arena_trials` | `--fixed-fps 60 --quit-after 10000 --disable-render-loop` | None | Exit 0, 135 checks. Real first-person attacks defeated the Tier I trial, and Exhibition, isolation and reload passed. `%TEMP%/cf-o5c-arena-final-f1d055/godot.log`. |
| `verify_npc_melee` | `--fixed-fps 60 --quit-after 3500 --disable-render-loop` | `--rank-duels` | Exit 0, 23 checks. With the NPC stamina budget, Rank V led three of four matched duels and incapacitated the Rank I Club Brute in the last duel. `%TEMP%/cf-o5c-rank-duels-32cc9b/godot.log`. |
| `verify_audio_system` | `--fixed-fps 60 --quit-after 10000` | `--combat-cues` | Exit 0, 22 checks. Layout B keeps its F and bow release sounds, and the late Obsidian Cleaver contact gives the heavy cue. `%TEMP%/cf-o5c-audio-isolated-b-ba9af2/godot.log`. |
| `verify_audio_system` | `--fixed-fps 60 --quit-after 10000` | `--combat-cues --combat-layout-a` | Exit 0, 22 checks. Layout A retains the quick right-click javelin and the shared melee contact cue. `%TEMP%/cf-o5c-audio-isolated-a-11678a/godot.log`. |
| `verify_equipment_system` | `--fixed-fps 60 --quit-after 10000` | None | Exit 0, 221 checks. Exact O13 impulses use the distant NPC path, and the live player War Club thrust applied 6.630 m/s with a 0.40 s stagger. `%TEMP%/cf-o5c-equipment-isolated-3f9290/godot.log`. |

The earlier rendered runs found that reticle inspection stopped at the human capsule ahead of the posed volume. The Inspector now accepts that visible collider and also checks posed volumes on rays that pass above it. The first Arena review still checked damage two frames after click. The updated fixture aims at the beast and waits through the contact window. See `%TEMP%/cf-o5c-focused-4d0924/godot.log`, `%TEMP%/cf-o5c-pov-b60af6/godot.log` and `%TEMP%/cf-o5c-arena-a3a412/godot.log` for the initial errors.

The initial combat audio fixtures reused the bow and javelin shots and a space occupied by another fighter before testing the cleaver. The final fixture clears the shots and stages the chieftain's melee contact in a separate part of the field. See `%TEMP%/cf-o5c-audio-b-final-552e1f/godot.log` and `%TEMP%/cf-o5c-audio-release-b-055a7f/godot.log` for the exit 1 runs.

The first equipment run drove immediate NPC strikes against nearby targets, which now require animated contact. The updated fixture checks the exact O13 table through the distant NPC path and stages a separate live chieftain swing away from the NPC attacker. The earlier equipment failures are in `%TEMP%/cf-o5c-equipment-85fd41/godot.log` and `%TEMP%/cf-o5c-equipment-release-ac56ec/godot.log`.

### O5e Arena controls

Layout B opens Orders with G or the dock button. The five numbered buttons issue Follow, Hold, Charge, Retreat, and Guard Base. Escape closes the strip and numbers return to squad selection. Right drag still controls the camera while Orders is visible. Fire at Will stays on F5 and Warhorn stays on H. Layout A retains its direct order keys under `--combat-layout-a`. Both layouts show live recipients and order state using the same rules as dispatch.

The final guide step practices the directional attack, javelin, and an order. A player with an empty squad can practice Follow and see the recipient message. The guide still pays the same bonus. The optional v5 `tutorial_ordered` field defaults to false for earlier saves. Completed guides keep their completion and reward.

#### Matched Arena and field trials

The verifier opens and resolves a live chieftain bout for each combination of camera, opponent setup, melee damage type, and armour. It stages a Spearman, a Club Brute, or three Knife-Raiders through the Arena spawner. Both sides wear either Bone & Hide Guard or no armour. The chieftain uses the Bone War-Club, Obsidian Cleaver, or Stone Spear. The Knife-Raiders use the production Flint Dirk Pair with its slash animation and stab damage. Incoming slash damage from Knife-Raiders was unmeasured. Movement, swing, guard, stamina, contact, and bout cleanup run on ordinary 60 Hz steps. The driver supplies aim and input events.

| Layout and camera | Victories / attempts | Time limits | Median first accepted swing | Median first landed hit | Median bout duration | Wrong actions |
| --- | --- | --- | --- | --- | --- | --- |
| A, command zoom | 15 / 18 | 3 | 0.30 s | 0.40 s | 7.45 s | 0 |
| A, first person | 18 / 18 | 0 | 0.30 s | 0.40 s | 6.35 s | 0 |
| B, command zoom | 15 / 18 | 3 | 0.30 s | 0.40 s | 7.55 s | 0 |
| B, first person | 17 / 18 | 1 | 0.30 s | 0.40 s | 6.70 s | 0 |

Every bout landed a hit and returned to campaign controls after the result or the 12-second limit. Both layouts hit that limit in all three armoured command-zoom spear cases. B also reached it against three unarmoured Knife-Raiders in first person with the spear. Outcomes matched in 35 of 36 paired cases.

The field fixture measured Retreat and Guard Base with a mixed squad in both cameras. Each order reached both eligible fighters and excluded the recovering one. A used one keypress and resolved on the same simulation tick. B used G plus a number, one scripted tick apart (0.017 s). When attacking through a friendly under the command-zoom pointer, A opened the Inspector once and B started the swing. Both layouts swung when a friendly and hostile were in first-person reach. These are scripted timings and input errors. Human decision time and reading speed remain unmeasured.

Run from the root with Godot 4.3. Keep both app data variables pointed at a fresh directory for every row. The field probes and visual checks keep the render loop on.

```powershell
$qa = Join-Path $env:TEMP ('cf-o5e-' + (New-Guid).ToString().Substring(0,6))
New-Item -ItemType Directory -Path $qa -Force | Out-Null
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
& $env:GODOT_EXE --path . --rendering-method forward_plus --rendering-driver vulkan --resolution $resolution --disable-vsync --fixed-fps 60 --quit-after $frames @engineArgs --log-file "$qa/godot.log" --script "res://scripts/tools/$script.gd" -- "--height-dir=$tiles" "--out-dir=$qa" @gameArgs
$LASTEXITCODE
```

Both matrices used 1280×720, `verify_o5e_arena_controls`, `$frames = 34000` and `$engineArgs = @('--disable-render-loop')`. A used `$gameArgs = @('--combat-layout-a')`. B used `$gameArgs = @()`. Both exited 0. Raw `arena-results.json` and `godot.log` are in `%TEMP%/cf-o5e-ma-13731b` and `%TEMP%/cf-o5e-mb-517060` respectively.

The following runs used `$frames = 10000`. Use 1280×720 and empty engine and game arguments where the table leaves those values unspecified.

| Script | Resolution and extra arguments | Exit and log |
| --- | --- | --- |
| `verify_o5e_arena_controls` | `--controls-only --capture --combat-layout-a` | Exit 0, 14 checks. `%TEMP%/cf-o5e-af-184521/godot.log`. |
| `verify_o5e_arena_controls` | `--controls-only --capture` | Exit 0, 22 checks. `%TEMP%/cf-o5e-bf-61ec92/godot.log`. |
| `verify_o5e_arena_controls` | 1600×900, `--controls-only --capture --large-ui` | Exit 0, 22 checks at 110%. `%TEMP%/cf-o5e-large-a20218/godot.log`. |
| `verify_o5e_arena_controls` | 1920×810, `--controls-only --capture --small-ui` | Exit 0, 22 checks at 90%. `%TEMP%/cf-o5e-wide-a4b1c3/godot.log`. |
| `verify_opening_tutorial` | None | Exit 0, 94 passes including captures. Real LMB flick, F, and G then 1 complete the guide. Day 1 settlement and the Peace Buffer passed. `%TEMP%/cf-o5e-guide2-97569b/godot.log`. |
| `verify_arena_trials` | Engine `--disable-render-loop` | Exit 0, 135 checks. `%TEMP%/cf-o5e-arena-8bca82/godot.log`. |
| `verify_campaign_ui` | None | Exit 0, 143 passes including captures. The campaign uses the strip from keyboard and mouse. `%TEMP%/cf-o5e-ui-769f87/godot.log`. |
| `verify_campaign_save` | Engine `--disable-render-loop` | Exit 0, 190 checks. `%TEMP%/cf-o5e-save-718b6b/godot.log`. |
| `verify_npc_melee` | Engine `--disable-render-loop` | Exit 0, 22 checks. G then 4 and the Retreat button cancel a committed friendly strike. `%TEMP%/cf-o5e-npc-dc34a9/godot.log`. |
| `verify_warband_rally` | None | Exit 0, 28 checks. Three Spearmen crossed a ford under truce and navigated a rotated gate. Rally replacement, expiry and v5 reload passed. `%TEMP%/cf-o5e-rbf-731c8f/godot.log`. |
| `verify_warband_rally` | `--combat-layout-a` | Exit 0, 28 checks. The same Rally cases passed with F1 as the Follow input. `%TEMP%/cf-o5e-raf-bfa8e0/godot.log`. |

The field runs save `orders.png` alongside their logs. The 1600×900 and ultrawide runs used the earlier command-zoom friendly arrangement, which put a hostile near the clicked friendly. The final 1280×720 fixture places the hostile beyond the old contextual click's suppression radius for that probe, then brings it into first-person reach for the next probe.

#### O5 battle performance recheck

With the same isolated app-data setup as above, run the default rendered battle case without a fixed render delta.

```powershell
& $env:GODOT_EXE --path . --rendering-method forward_plus --rendering-driver vulkan --resolution 1600x900 --disable-vsync --max-fps 0 --quit-after 500 --log-file "$qa/godot.log" --script res://scripts/tools/benchmark_campaign_frames.gd -- "--height-dir=$tiles" --scenario=battle-30 --warmup=45 --samples=100
$LASTEXITCODE
```

The benchmark exited 0 with active combat at 1600×900, 100% render scale, 2× MSAA, and sun shadows on AMD Radeon Graphics. It spawned 30 per side, sampled from 30 vs. 27 standing, and ended at 25 vs. 19. Median wall frame time was 242.77 ms, p95 was 264.34 ms, and 100 of 100 frames exceeded 16.7 ms. Median scene physics tick was 23.96 ms, and measured viewport GPU time was 11.60 ms. The slowest sampled frames had eight physics ticks. The 60 fps gate remains open. The engine logged one quaternion normalization diagnostic during sampling. The campaign UI regression separately logged the previously observed Vulkan buffer allocation diagnostics during reload. `%TEMP%/cf-o5e-perf-ecbc4c/godot.log`.

The next slice profiled the active battle and reduced redundant stationary NPC ground sweeps, enemy candidate checks, and health-bar transform updates. The 1600×900 rendered recheck exited 0 at 229.94 ms median and 259.87 ms p95. It began and ended sampling with the same standing counts as the preceding run. All 100 sampled frames still exceeded 16.7 ms. [Fixed-step attribution, diagnostic runs, and regression logs](PERFORMANCE_PRE_O11.md#o5-crowded-battle-profile)

The allied-contact screen used fresh isolated app data for every run, with Godot 4.3 Forward+ Vulkan at a fixed 60 Hz and rendering disabled. Reusing one blocked motion tick saved 0.4–0.7 ms in repeated tests. The best run still took 21.47 ms per scene tick. In paired native queries, excluding allied NPCs changed first contact in 397 of 539 motions. All runs exited 0. The screen restored its temporary runtime changes. [Exact launch command, exits, and log locations](PERFORMANCE_PRE_O11.md#o5-allied-contact-screen)

Two follow-up prototypes yielded briefly or sidestepped after a live ally blocked a melee approach. A Spearman landed a posed hit at tick 66 with the sidestep under both layout B Charge inputs. The stock fighter stayed blocked for 240 ticks with the ally in place. In the 30-versus-30 case the sidestep raised median scene tick time from 22.05–22.06 ms to 24.62 ms. Yield lowered the median to 21.43 ms and raised p95 to 26.07 ms. Both temporary changes were restored. [Battle and input fixtures, commands, exits, and logs](PERFORMANCE_PRE_O11.md#o5-blocked-melee-approaches)

Terrain interpolation now decodes each triangle's vertices from one tile. It returned identical values at 107,225 sampled interior, seam, and boundary positions and took about 56% less time in isolation. The rendered terrain and live grounding suites passed. The fixed-step battle showed no overall improvement. The default rendered battle exited 0 at 231.33 ms median and 252.08 ms p95. All 100 frames exceeded 16.7 ms. [Sampler comparison, regression commands, and logs](PERFORMANCE_PRE_O11.md#o5-heightfield-sampling)

Wider melee approaches are active for player Charge and AI melee. Across two matched fixed-step repeats, allied blocks fell from 5,479 to 4,249 per 240-tick sample and damaging posed hits rose from 45 to 56. The player side dealt more hits and the rival side dealt fewer. Both Charge inputs passed the 30-assertion melee suite with native capsule clearance. The 28-check Rally suite passed, including save/reload. The rendered median moved from 233.55 to 230.71 ms, while p95 rose from 254.79 to 264.97 ms. All 100 frames remained over budget. [Vulkan commands, exits, and evidence](PERFORMANCE_PRE_O11.md#o5-wider-melee-approaches)

The benchmark now supports an opt-in engine frame breakdown. The instrumented normal-clock battle had eight physics ticks per frame. Scene physics accounted for 201.49 ms per frame at median and the draw interval was 9.95 ms. A one-tick native capture found 13.07 ms in ground movements and 0.38 ms in the reported solver and query flush. The largest GPU passes were opaque rendering (4.02 ms) and shadows (2.21 ms). The latest unprofiled recheck sampled 221.04 ms median, 245.68 ms p95, and all 100 frames above 16.7 ms. Gameplay code was identical in the two unprofiled controls. [Vulkan commands, exits, and raw captures](../PERFORMANCE.md#o5-engine-frame-breakdown)

The 2 m terrain triangles now use a static concave collider per streamed chunk. Matched fixed-step screens measured 11.68–13.97 ms per tick in shared ground sweeps with heightmaps and 8.35–8.38 ms with triangle meshes. The default rendered case moved from 226.46 to 204.58 ms at median and 256.18 to 227.75 ms p95. All 100 frames still exceeded 16.7 ms. The Forest and Ridge walks, 216 rendered rays, 30 melee checks, 28 Rally checks, and 20 campaign grounding checks passed. The 8,357 m stream sweep measured 9.23 ms median and 19.20 ms max with continuous coverage. Peak collision commit work during travel was 4.30 ms. [Collider sweep evidence, commands, and logs](PERFORMANCE_PRE_O11.md#o5-terrain-collider-sweep-cost)

### O5d combat feedback

Typed contacts project bruises, cuts, and punctures onto the struck surface in mesh rest space. Skinned rigs retain the marks through animation. Procedural bodies use their articulated mesh parts. The runtime keeps eight recent marks per actor, with a fade from 42 to 60 seconds of active campaign time. A v5 load reconstructs representative marks from persistent injuries. Exact impact locations and cosmetic effects stay within the scene. Wildlife uses fur, scale, and hide color responses.

Settings → Display offers Gore Off, Reduced (default), and Full. Off suppresses blood and retains dark marks. Reduced uses 62% of the Full blood effect size and 40% of the wound stain intensity. Reduce interface motion keeps spurts fixed at the impact point as they fade. Damage popups carry type and zone pictograms. The same wound icons appear overhead, in the Inspector and Colony roster, and beside the chieftain's HP and stamina in both camera modes.

Run Godot 4.3 Forward+ Vulkan from the project root. Use a fresh directory for both app data variables on each launch. The terrain path points to the existing Crown Ridges tile cache.

```powershell
$qa = Join-Path $env:TEMP ('cf-o5d-' + (New-Guid).ToString().Substring(0,6))
New-Item -ItemType Directory -Path $qa -Force | Out-Null
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
$frames = if ($script -eq 'verify_campaign_ui') { 10000 } else { 2200 }
& $env:GODOT_EXE --path . --rendering-method forward_plus --rendering-driver vulkan --resolution $resolution --disable-vsync --fixed-fps 60 --quit-after $frames --log-file "$qa/godot.log" --script "res://scripts/tools/$script.gd" -- "--height-dir=$tiles" "--out-dir=$qa" @gameArgs
$LASTEXITCODE
```

| Script | Resolution and extra game arguments | Exit and log |
| --- | --- | --- |
| `verify_combat_feedback` | 1280×720, none | Exit 0, 33 checks. Three damage masks, rest coordinates through pose changes, Slateback hide, popup marks, all three Gore settings, static Full and moving Reduced spurts, and 74 stamina after a normal dash. `%TEMP%/cf-o5d-r0-3271b5/godot.log`. |
| `verify_combat_feedback` | 1600×900, `--large-ui` | Exit 0, 33 checks at 110% UI scale. Both camera views keep stamina and wounds visible, with long names, bottom margin, and Colony roster clearance checked. `%TEMP%/cf-o5d-r1-cf4832/godot.log`. |
| `verify_combat_wounds` | 1280×720, none | Exit 0, 32 checks. Warm load and a freshly mounted campaign both restored HP, wound penalties, masks, and overhead indicators from the same v5 snapshot. `%TEMP%/cf-o5d-wounds-final-c3864b/godot.log`. |
| `verify_projectile_impacts` | 1280×720, none | Exit 0, 13 checks. Live arrows and javelins retained human, shield, and wildlife contact and attachment behavior. `%TEMP%/cf-o5d-projectile-final-51c72f/godot.log`. |
| `verify_chieftain_combat` | 1280×720, none | Exit 0, 35 checks. Real command-zoom and first-person strikes, guard, parry, stamina, and warm and cold reload passed. `%TEMP%/cf-o5d-chieftain-final-7c17e6/godot.log`. |
| `verify_campaign_ui` | 1280×720, none | Exit 0, completion marker present. Title Settings, Awakening, drawer placement, pause, and return to title passed. The AMD renderer logged buffer allocation and null vertex arrays during the reload sequence. `%TEMP%/cf-o5d-ui-final-df8614/godot.log`. |

The two feedback directories contain the before and after surface captures, HUD in both cameras, Inspector, roster, and Settings. The verifier stages stations and hit contacts so the pictures are repeatable. It uses a real dash and checks the live update paths. The rendered wildlife example is the Slateback Boar. Cold wound verification remounts the campaign in the same process. The import check used fresh isolated app data and `& $env:GODOT_EXE --headless --editor --path . --import --quit-after 600 --log-file "$qa/godot.log"`. It exited 0 in `%TEMP%/cf-o5d-import-9a511e/godot.log`. Some fresh Vulkan launches reproduced the shader-cache `f.is_null()` diagnostic. A separate campaign UI launch hit the 2,200-frame cap during Awakening. Its exit 0 lacked the verifier's completion marker (`%TEMP%/cf-o5d-campaign-ui-49e199/godot.log`).

### O4b final review verification

The two reproduction logs are `%TEMP%/cf-82d839/godot.log` and `%TEMP%/cf-2a9c28/godot.log`. The player porter stopped around 1,414 of 1,580 m at XZ `(-56.3, -84.1)`. The route was clear and the sampled grade was about 28°. A focused probe recorded repeated steep contacts with a streamed terrain RID. Uniform collider scaling kept ray heights aligned but the porter still stalled. Adding a vertical component matching the sampled walkable rise let the capsule move past the same point. The focused before/after logs are `cf-o4b-stall-probe/godot.log` and `cf-o4b-stall-tangent-5413c8/godot.log` (exit 0 for the latter). The shared-save round trips are tracked separately.

Use Godot 4.3 Forward+ on Vulkan with the Crown Ridges bake in `%TEMP%/cf-o4b-tiles`. Run each row from the repository root with a new temporary directory. Logs below are relative to `%TEMP%`.

```powershell
$godot = $env:GODOT_EXE
$tiles = Join-Path $env:TEMP 'cf-o4b-tiles'
$qa = Join-Path $env:TEMP ('cf-o4b-' + [guid]::NewGuid().ToString('N').Substring(0,6))
New-Item -ItemType Directory -Path $qa | Out-Null
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
& $godot --path . --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --disable-vsync @engineArgs --log-file (Join-Path $qa 'godot.log') --script "res://scripts/tools/$script.gd" -- "--height-dir=$tiles" @gameArgs
$LASTEXITCODE
```

| Script | Engine arguments | Game arguments after `--height-dir` | Result |
| --- | --- | --- | --- |
| `verify_overhaul_terrain` | `--fixed-fps 60 --quit-after 5000` | `--walk --time-scale=16` | Exit 0. 216 collider rays matched the heightfield within the printed precision. The Forest and Ridge physics walks covered 108 m and 192 m. `cf-o4b-terrain-final-026953/godot.log`. |
| `verify_travelling_groups` | `--quit-after 7000` | None | Exit 0. In-person `E` and Trade button, exact debit and credit, outbound and return ambushes, hostile cancellation across an older v5 save, both unreachable legs, and staged warm and cold deliveries. `cf-o4b-traffic-complete-31141a/godot.log`. Shorter worker waits initially failed the unreachable assertion in `cf-o4b-traffic-final-6d11b8/godot.log`. |
| `verify_travelling_groups` | `--max-fps 60 --quit-after 15000` | None | Exit 0 after adding the warrior-carrier case. An available warrior on Retreat follows the trade route while assigned and retains the order for later. `cf-o4b-final-verify_travelling_groups-3385d9/godot.log`. |
| `verify_farming_taming` | `--max-fps 60 --quit-after 15000` | None | Exit 0. Mounted movement and load persistence passed. Measured Deer 9.85 m/s, Boar 8.23 m/s, Mammoth 7.17 m/s. This was the focused mount regression. `cf-o4b-final-verify_farming_taming-1f2014/godot.log`. |
| `verify_diplomacy_leaders` | `--max-fps 60 --quit-after 15000` | None | Exit 0. Leader interaction and treaty regression passed. `cf-o4b-final-verify_diplomacy_leaders-f8ba72/godot.log`. |
| `verify_overhaul_progression` | `--fixed-fps 60 --quit-after 7000` | None | Exit 0. All Day 1 openings still reach Level 2 after completing the settlement. First Campfire and hut pay 60 XP. Three staged wolf encounters and the first Campfire pay 64 XP. Both partial openings remain at Level 1. `cf-o4b-progression-final-2bb763/godot.log`. |
| `verify_opening_tutorial` | `--max-fps 60 --quit-after 12000` | None | Exit 0. Title through the new campaign, tutorial input, skip, and the full Peace Buffer. The first three recruits, Campfire and hut pay 75 XP. The full Day 1 settlement pays 110 XP. `cf-o4b-opening-title-0104bd/godot.log`. A fixed-FPS launch hit its frame cap awaiting startup with exit 0 and no success marker. `cf-o4b-opening-final-a75272/godot.log`. |
| `verify_o4b_pressure` | `--fixed-fps 60 --quit-after 7000` | None | Exit 0. The full opening buffer suppressed raiders. Opportunists waited 88.00 s at player Level 1 and 35.75 s at Level 12, including after a warband returned, in both live and distant simulation. Caveman pack and interval checks passed at all five tiers. `cf-o4b-pressure-final-5e0296/godot.log`. |
| `verify_distant_colonies` | `--fixed-fps 60 --quit-after 7000` | None | Exit 0. Live vs distant parity, colony capture and release, casualties, tributary travel and v5 validation. `cf-o4b-distant-final-e87bc9/godot.log`. |
| `verify_world_economy` | `--fixed-fps 60 --quit-after 7000` | None | Exit 0. Signature stocks, Outposts, assignment and v5 persistence. `cf-o4b-verify_world_economy-a21aba/godot.log`. |
| `verify_distance_rings` | `--fixed-fps 60 --quit-after 7000` | None | Exit 0. Starting bonuses, earned rival XP, wildlife and Caveman ring scaling. `cf-o4b-verify_distance_rings-9b20e3/godot.log`. |
| `verify_campaign_save` | `--fixed-fps 60 --quit-after 7000` | None | Exit 0. 190 assertions passed. `cf-o4b-verify_campaign_save-1bc1b6/godot.log`. |
| `verify_distant_colonies` | `--fixed-fps 60 --quit-after 8000` | None | Exit 0 after the victory fix. Active simplified rivals and a rival with only an abstract traveller remained in the campaign. A genuinely empty rival was marked defeated. Parity and the rest of the distant-colony suite passed. `cf-o4b-distant-victory-cc4de9/godot.log`. |
| `verify_o4b_reload_navigation` | `--disable-render-loop --fixed-fps 60 --quit-after 3100` | `--time-scale=32` | Warm reload and snapshot producer. `cf-o4b-nav-final-warm-2180ec/godot.log`. |
| `verify_o4b_reload_navigation` | `--disable-render-loop --fixed-fps 60 --quit-after 3100` | `--time-scale=32 "--navigation-save=$sharedSave"` | Fresh process and fresh APPDATA. Set `$sharedSave` to the warm run's `Godot/app_userdata/Christ Fallow/o4b-real-nav-reload.json`. `cf-o4b-nav-final-cold-43e166/godot.log`. |
| `verify_o4b_reload_navigation` | `--disable-render-loop --fixed-fps 60 --quit-after 3100` | `--time-scale=32 "--navigation-save=$sharedSave" --warm-reload` | Exit 0. Corrected return observation after loading the shared snapshot into the mounted campaign twice. 2,333 render frames, 616.3 s wall time. `cf-o4b-nav-observed-warm-b88953/godot.log`. |
| `verify_o4b_reload_navigation` | `--disable-render-loop --fixed-fps 60 --quit-after 3100` | `--time-scale=32 "--navigation-save=$sharedSave"` | Exit 0. Corrected return observation in a fresh process. 2,333 render frames, 613.8 s wall time. `cf-o4b-nav-observed-cold-1e50c8/godot.log`. |

The initial warm and cold runs delivered both outpost loads and both trade legs and returned the raid after 2,332 and 2,333 render frames. Both exited 1 because their final station assertions sampled the workers after they had started their next porter trips. The verifier now observes each unit as its original travel group disbands and reconciles later membership via the final ledger. The shared v5 snapshot has SHA-256 `68D30A776AE59A3199F5DF54B673FEF8ED34A427ED1F764D0057578AEF14D45D`.

The corrected replays passed all four real navigation round trips from that snapshot. Player Outpost porter #48 delivered 6 Heartwood and resumed `forest_outpost`. Rival porter #24 delivered 6 Chert and resumed `peaks_outpost` in the distant colony. Trade porter #49 delivered 15 Food and 15 Wood outbound and 2 Heartwood home, each exactly once. Raid survivors #38–40 returned. Attacker losses #41–42 and defender losses #31–32 matched the battle report. Both final ledgers had zero duplicate IDs. Initial staging positioned the chieftain for negotiation and the starting worker at the Outpost. The travel legs after dispatch and both replays used production movement throughout.

Some fresh Vulkan launches logged a shader-cache `f.is_null()` diagnostic. Review assertion markers and engine diagnostics separately. The paced navigation and long campaign runs disable the render loop while retaining the Vulkan device and 60 Hz simulation step.

The final O4b adjustment gives each tribe eight paid nomad hires per game day. The Roster shows the remaining allowance. It resets at midnight and survives v5 save/load. The old campaign-clock trials predate the change. Run `verify_colony_upkeep` with engine arguments `--fixed-fps 60 --quit-after 7000` and no extra game arguments. Exit 0 in `%TEMP%/cf-o4b-hire-a06190/godot.log`. This covers hiring from Colony, payment and XP, denial after the eighth hire, reload, older v5 saves, and midnight refresh.

The pacing command uses the same launcher with engine arguments `--disable-render-loop --fixed-fps 60`, no frame cap, and game arguments `--time-scale=32 --opening=guided --through-day=40`. Substitute `settlement` or `combat`. A run writes a normal v5 checkpoint at midnight, plus a QA sidecar with recorded milestones. Resume using `"--pacing-save=$snapshot"`. Keep each preceding log when resuming. For a bounded run, add `--wall-seconds=N`. A wall-limit stop saves progress and exits 1 with a `PACING_END` reason. Full Day 1 took about seven minutes wall time per concurrent run on this host.

| Opening | Opening through Day 1 | Day 2 continuation on the victory fix |
| --- | --- | --- |
| Guided | `cf-o4b-pace-guided-74de0d/godot.log` | `cf-o4b-pace-guided-victoryfix-f0c24a/godot.log` |
| Settlement-first | `cf-o4b-pace-settlement-d0d0a0/godot.log` | `cf-o4b-pace-settlement-victoryfix-d4b381/godot.log` |
| Combat-first | `cf-o4b-pace-combat-earned-8bca51/godot.log` | `cf-o4b-pace-combat-victoryfix-5e21bc/godot.log` |

For each continuation, point `$snapshot` to the corresponding Day 1 run's `Godot/app_userdata/Christ Fallow/o4b-pacing-<opening>.json`. Its clock is Day 2 00:00 with 374.9 s of Peace Buffer remaining. The earlier combat pilot `cf-o4b-pace-combat-7a5a38/godot.log` is excluded. The earned combat opener recorded 2 hunting XP before the Campfire.

Before the victory fix, the Guided and Combat-first continuations stopped at Day 2 clocks 20.98 and 19.77 (exit 1). The Guided save still held a living player tribe and intact distant colonies, but all four rivals were marked defeated. Victory evaluation had counted only live entities. It now also checks simplified members, surviving stored buildings and active abstract travellers. The corresponding before-fix logs are `cf-o4b-pace-guided-final-d97902/godot.log`, `cf-o4b-pace-combat-final-44b66e/godot.log`, and the separately stopped Settlement-first continuation (exit −1) `cf-o4b-pace-settlement-final-93a267/godot.log`. Keep those files for the pre-failure measurements. The new runs started from the earlier unaffected v5 checkpoints.

The opening, first contacts and Peace Buffer expiry have measured rows in the plan. All three trials completed the Day 1 settlement and reached six equipped warriors on Day 2 again after the victory fix. The earlier continuations logged six equipped warriors at the end of Days 3 and 4, Level 5 on Day 5 in all three openings, and real Day 10 rival snapshots in Guided and Settlement-first. Combat-first ended on Day 8. Those runs predate the final daily hiring allowance. If a run ends, use its latest midnight checkpoint or the Day 2 source save referenced above. The final verifier syntax check used `& $godot --headless --path . --check-only --log-file (Join-Path $qa 'godot.log') --script res://scripts/tools/verify_o4b_pacing.gd` with isolated data, exit 0, `cf-o4b-script-check-85ccc7/godot.log`.

### O4b Step 6 pacing and exit verification

All runs executed sequentially after the final code edit using `--height-dir=$terrainTiles` at 1280×720, `--fixed-fps 60 --disable-vsync --quit-after 7000`, Forward+ Vulkan, with fresh isolated scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` per run.

| Script | Result and scratch log |
| --- | --- |
| `verify_o4b_pacing` | Historical exit 0 (17 assertions). The script injected XP and advanced selected systems for the trajectory. Its Day 10 row was sampled after Day 25 and its round trips staged arrivals. See the final review runs for campaign-clock and real-navigation evidence. `cf-625a2e/godot.log` |
| `verify_distant_colonies` | Exit 0 (21 PASS, 0 errors). 3.0 h parity check, hysteresis (400 m / 460 m), player & > 1 km Outpost immunity, off-camera abstract battle, simplified tributary porter, duplicate-ID rejection, and warm/cold v5 reloads passed. `cf-ac184a/godot.log` |
| `verify_travelling_groups` | Exit 0 (32 PASS, 0 errors). Portal-routed traffic, hysteresis, ambush permanent ID loss, truce turn-back, and strict conservation ledger passed. `cf-b3d9a3/godot.log` |
| `verify_distance_rings` | Exit 0 (21 PASS, 0 errors). Outer rival `1.5×` XP, larger outer starts, `1.0×`/`1.15×`/`1.35×` wildlife/apex/nomad scaling, shrine tiers `1`/`2`/`3`, and v5 reload passed. `cf-13f0c1/godot.log` |
| `verify_world_economy` | Exit 0 (57 PASS, 0 errors). Signature resource samples, Level 5 Outposts, porters, raid destruction, rival outposts, and v5 persistence passed. `cf-7b449e/godot.log` |
| `verify_overhaul_progression` | Exit 0 (28 PASS, 0 errors). Guided/settlement/combat openings and outer rival `1.5×` XP passed. `cf-de3c8e/godot.log` |
| `verify_campaign_save` | Exit 0 (190 checks, 0 errors). Full v5 save/load validation passed. `cf-2ea7ed/godot.log` |

### O4b Step 5 distant colonies verification

All runs used `--height-dir=$terrainTiles` at 1280×720, `--fixed-fps 60 --disable-vsync --quit-after 7000`, Forward+ Vulkan, with fresh isolated scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` per run.

| Script | Result and scratch log |
| --- | --- |
| `verify_distant_colonies` | Exit 0 (21 PASS, 0 errors). Matched 3.0 h Crown Ridges Faction 2 parity (`gain_diff=0.078`, `power_diff=0.000`, `pop_diff=0`, identical raid target `3`), player & > 1 km player Outpost immunity, 400 m / 460 m hysteresis (chieftain & Watchtower), capture/advance/release ID fidelity, abstract off-camera battle casualties/XP/loot, simplified tributary midnight porter launch, duplicate-ID save rejection, and warm/cold v5 reloads passed. `cf-2221aa/godot.log` |
| `verify_travelling_groups` | Exit 0 (32 PASS, 0 errors). Portal-routed traffic, hysteresis, ambush loss, truce turn-back, and strict conservation ledger passed. `cf-67fc7a/godot.log` |
| `verify_world_economy` | Exit 0 (57 PASS, 0 errors). Signature samples, Level 5 Outposts, porters, and v5 persistence passed. `cf-8d7fe0/godot.log` |
| `verify_campaign_save` | Exit 0, clean log. Full v5 save/load suite passed. `cf-a4a60b/godot.log` |
| `verify_overhaul_progression` | Exit 0 (28 PASS, 0 errors). Openings, XP rules, and outer rival `1.5×` XP scaling passed. `cf-9f3b23/godot.log` |

### O4b Step 4 distance rings verification

All runs used `--height-dir=$terrainTiles` at 1280×720, `--fixed-fps 60 --disable-vsync --quit-after 7000`, Forward+ Vulkan, with fresh isolated scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` per run.

| Script | Result and scratch log |
| --- | --- |
| `verify_distance_rings` | Exit 0 (21 PASS, 0 errors). Crown Ridges ring mapping, shrine tiers `1`/`2`/`3`, `1.5×` outer rival XP (`30` vs `20`), `11` vs `9` pop / `3` vs `2` huts outer starts, `1.0×`/`1.15×`/`1.35×` wildlife & apex scaling without double-scaling across warm/cold reloads, out-of-range `ring_scale` rejection, and nomad cave stat scaling passed. `cf-84ccad/godot.log` |
| `verify_overhaul_progression` | Exit 0 (28 PASS, 0 errors). Guided/settlement/combat openings and outer rival `1.5×` XP scaling passed. `cf-3f619d/godot.log` |
| `verify_crown_ridges` | Exit 0 (48 PASS, 0 errors). Crown Ridges layout, spawn protection, routes, map, wildlife, and reload passed. `cf-859ffd/godot.log` |
| `verify_colony_upkeep` | Exit 0 (23 PASS, 0 errors). Daily upkeep, Warhorn, births, and hiring passed. `cf-c94d48/godot.log` |
| `verify_campaign_save` | Exit 0, clean log. Full v5 save/load suite passed. `cf-369c78/godot.log` |

### O4b Step 3 travelling groups verification

All runs used `--height-dir=$terrainTiles` at 1280×720, `--fixed-fps 60 --disable-vsync --quit-after 7000`, Forward+ Vulkan, with fresh isolated scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` per run.

| Script | Result and scratch log |
| --- | --- |
| `verify_travelling_groups` | Exit 0 (31 PASS, 0 errors). Portal-routed rival raids/tribute/scouts, 400 m materialize / 460 m dematerialize hysteresis (units & Watchtower), player Outpost porter staying live > 460 m, truce turn-back, ambush permanent ID drop and cargo loss, duplicate-ID save rejection, `_next_unit_id` advance, and single-delivery warm & cold v5 reloads passed. `cf-d2763a/godot.log` |
| `verify_world_economy` | Exit 0 (57 PASS, 0 errors). Regional stocks, Level 5 Outposts, live player & abstract rival `TravellingGroups` porter batches, and v5 round trips passed. `cf-6bb5f4/godot.log` |
| `verify_diplomacy_leaders` | Exit 0, clean log. Leader encounters, truces, and midnight tributary deductions + `TravellingGroups` porter delivery passed. `cf-baff9d/godot.log` |
| `verify_warband_rally` | Exit 0 (24 PASS, 0 errors). Rally orders, ford/gate traversal, truce protection, and reload passed. `cf-92a751/godot.log` |
| `verify_campaign_save` | Exit 0, clean log. Full v5 save/load validation passed. `cf-695071/godot.log` |

### O4b Step 2 outposts verification

All runs used `--height-dir=$terrainTiles` at 1280×720, `--fixed-fps 60 --disable-vsync --quit-after 7000`, Forward+ Vulkan, with fresh isolated scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` per run.

| Script | Result and scratch log |
| --- | --- |
| `verify_world_economy` | Exit 0, clean log. Level 5 `OUTPOST` gate, site snap/uniqueness, `Stock_Empty`/`Half`/`Full`, `[E]` Outposts drawer, worker harvest, porter batch delivery, raider storage wipe, Level 5 rival outpost & porter, and warm/cold v5 round trips + invalid save rejection passed. `cf-21df0a/godot.log` |
| `verify_perks_leveling` | Exit 0, clean log. `OUTPOST` Level 5 gate and perks/training regression passed. `cf-07bf54/godot.log` |
| `verify_campaign_save` | Exit 0 (190 checks), clean log. Full v5 save/load suite passed. `cf-2b20ae/godot.log` |
| `verify_overhaul_progression` | Exit 0, clean log. Guided/settlement/combat openings and rival XP rules passed. `cf-05d830/godot.log` |

### O4b Step 1 signature resources verification

All runs used the 16-tile Crown Ridges bake (`--height-dir=$terrainTiles`, baked in `cf-bake-*/bake.log`, 28.40 s) at 1280×720, `--fixed-fps 60 --disable-vsync --quit-after 7000`, Forward+ Vulkan, with fresh isolated scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` per run.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_world_economy` | — | Exit 0. All 8 regional deposits grounded in region, `[E]` once-only Heartwood sample, `ColonyDrawer` stock readout, warm/cold v5 save, and schema checks passed. `cf-1a1381/godot.log` |
| `verify_perks_leveling` | — | Exit 0. Building gates, regional affordability in `BuildDrawer`, perks, and Rank V checks passed. `cf-1eee55/godot.log` |
| `verify_equipment_system` | — | Exit 0 (210 checks). Tier 3 `obsidian_cleavers` and `obsidian_plate` regional Obsidian costs and equipment checks passed. `cf-45ae9e/godot.log` |
| `verify_arena_trials` | `--build-only` | Exit 0. Level 8 gate, `heartwood: 2` Arena cost, and walkable floor passed. `cf-49a207/godot.log` |
| `verify_arena_trials` | — | 131 `PASS` checks (0 failures, 0 script errors) through Sandjaw Tier V; stopped during AMD host Vulkan buffer allocation log loop. `cf-b9e2d9/godot.log` |
| `verify_farming_taming` | — | Exit 0. `ANIMAL_PEN` (`fish_reeds: 1`) and full farming/taming/riding suite passed. `cf-c20d3d/godot.log` |
| `verify_standing_gate` | `--out-dir=$qa/captures` | Exit 0. `STANDING_STONE_GATE` (`highland_stone: 1`) placement and traversal passed. `cf-a87a9f/godot.log` |
| `verify_settlement_assets` | `--batch=farm`, `--out-dir=$qa/captures` | Exit 0. `CROP_FIELD` and `ANIMAL_PEN` placement, stages, and reload passed. `cf-2b3e46/godot.log` |
| `verify_campaign_save` | — | Exit 0 (190 checks). Full v5 save/load suite passed. `cf-b58150/godot.log` |
| `verify_colony_upkeep` | — | Exit 0. Daily Food upkeep, housing, Warhorn, and Nomad hiring passed. `cf-1a54a0/godot.log` |
| `verify_overhaul_progression` | — | Exit 0. Guided/settlement/combat openings and rival XP rules passed. `cf-3124ef/godot.log` |
| `verify_campaign_ui` | — | Exit 0. Campaign UI suite passed (35,011 AMD Vulkan buffer diagnostic lines, 0 script errors). `cf-b0e6f1/godot.log` |

### O4a clock verification

The clock starts at 07:30 with 1,200 seconds of opening raid protection. An older Crown Ridges v5 file uses the short calendar to convert its outstanding Peace Buffer, blessing, and farm timer fractions when read. Re-saving writes the 1,200-second calendar. [Time rules](pre-v1/OVERHAUL_PLAN.md#o4a--progression-rules)

Run each case with a fresh short temporary directory as `$qa`. Point `$terrainTiles` at the 16-tile Crown Ridges bake. The following launcher uses Godot 4.3 Forward+ on Vulkan.

```powershell
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
& $godot --path . --rendering-method forward_plus --rendering-driver vulkan --resolution 1280x720 --disable-vsync --fixed-fps 60 --quit-after $frames --log-file (Join-Path $qa 'godot.log') --script "res://scripts/tools/$script.gd" -- "--height-dir=$terrainTiles" @gameArgs
```

| Script | Frame limit | Extra game args | Result and scratch log |
| --- | ---: | --- | --- |
| `verify_opening_tutorial` | 7,000 | — | Pass. The title starts Crown Ridges with the 20-minute countdown. The five guide steps, reload, and Skip passed. `cf-de5b7e/godot.log` |
| `verify_farming_taming` | 7,000 | — | Pass. Tending, pause, harvest, pen feeding, juvenile growth, riding, and current and earlier v5 farm saves passed. `cf-cfac0c/godot.log` |
| `verify_farming_taming` | 7,000 | `--crop-jobs` | Pass. Claims, blocked approach, and Food in transit across reload passed. `cf-634101/godot.log` |
| `verify_campaign_save` | 7,000 | — | Pass. 189 checks including invalid day length, cold load of the shorter calendar, prayer and hearth timing, child growth, and current v5 round trips. `cf-a9e7ec/godot.log` |
| `verify_diplomacy_leaders` | 7,000 | — | Pass. Tribute pays from stock at midnight and the truce expires on its second day change. `cf-39ce1d/godot.log` |
| `verify_perks_leveling` | 7,000 | — | Pass. Divine Conduit reduces the longer blessing cooldown and the progression regression passes. `cf-6aa0f4/godot.log` |
| `verify_time_harness` | 9,500 | `--time-scale=32` | Pass. One full game day took 72,037 physics steps. The warning and raid protection expired on schedule. Both ford timings passed. `cf-113b1e/godot.log` |
| `verify_crown_ridges` | 7,000 | — | Pass. Spawn protection, grounded sites, routes, map, wildlife, and reload passed. `cf-8056eb/godot.log` |
| `verify_time_harness` | 13,000 | `--time-scale=8` | Both ford timings passed. The run ended before the full-day completion marker. The rendering-loop retry logged Vulkan buffer errors and was stopped. `cf-6e95b3/godot.log`, `cf-33dd49/godot.log` |

The pre-change 180-second baseline used the same launcher and limits. Opening, Farming, and Crop Jobs passed with scratch logs under `cf-o4a-clock-baseline-da3707/`. Its `verify_time_harness --time-scale=32` run exited 1 because the sprint frame count included partial frames at input boundaries. The current verifier accounts for those frames and separately checks the physics step length. The nested baseline scratch directories also logged Vulkan shader-cache writes. The short candidate directories had clean logs.

With the same isolated environment, `& $godot --headless --path . --fixed-fps 60 --quit-after 13000 --log-file (Join-Path $qa 'godot.log') --script res://scripts/tools/verify_time_harness.gd -- "--height-dir=$terrainTiles" --time-scale=8` completed the day in 72,013 physics steps, exit 0. The dummy renderer logged null-mesh diagnostics. `cf-o4a-clock-headless-830787/godot.log`

### O4a XP verification

Use the [clock launcher](#o4a-clock-verification) at 1280×720 with `$frames = 7000` and an empty `@gameArgs` for each case.

| Script | Result and scratch log |
| --- | --- |
| `verify_overhaul_progression` | Pass. Settlement-first reached Level 2 on the first Campfire and hut and recorded 80 construction XP and 30 recruitment XP with seven people. Combat-first reached Level 2 with 30 wolf XP and 34 construction XP. Rebuilds and alliances paid their milestone once. Region, landmark, and rival contact XP passed with fog off, including warm reload. `cf-89c39b/godot.log` |
| `verify_opening_tutorial` | First pass exited 1 at the new XP assertion. Instant Campfire placement used its own completion path. It now uses the same construction award as a completed blueprint. `cf-86aab5/godot.log` |
| `verify_opening_tutorial` | Pass on the repeat after the Campfire fix. Level 2 on Day 1 with 60 construction XP and 15 recruitment XP. `cf-0cf1e9/godot.log` |
| `verify_perks_leveling` | Pass. Level and skill-point targets, Perks and Build drawers, and runtime effects passed with the new XP curve. `cf-0e094b/godot.log` |
| `verify_diplomacy_leaders` | Pass. The leader interaction and diplomacy actions still work with the milestone ledger. `cf-09be87/godot.log` |
| `verify_campaign_save` | Pass. The save and reload suite remained green after adding the XP fields. `cf-a61e86/godot.log` |
| `verify_farming_taming` | Pass. Crop, animal, and mounted campaign flows passed with the smaller XP awards. `cf-541838/godot.log` |
| `verify_wildcard_promotions` | Pass. The Obsidian Cache claim and landmark save state passed. `cf-f27d85/godot.log` |

### O4a building level verification

Use the clock launcher at 1280×720 with `$frames = 7000`. Set `@gameArgs` to the flag shown for the Arena build case.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_perks_leveling` | — | Pass. Fixed Tribal Level gates, the six starter buildings, the next building in Perks, and the Masonry benefits passed. `cf-ab3d3f/godot.log` |
| `verify_arena_trials` | `--build-only` | Pass. The Arena is locked at Level 1 and can be placed and constructed at Level 8 with unspent points. The rotated floor stays walkable. `cf-c7bc2d/godot.log` |
| `verify_river_fish_weir` | — | Pass. Level 2 unlock, rotated placement, dry-bank work, storage, and reload passed. `cf-a23956/godot.log` |
| `verify_farming_taming` | — | Pass. Pen and crop gameplay passed after moving extra pen capacity to Great Lodges. `cf-238374/godot.log` |

### O4a upkeep verification

Use the clock launcher at 1280×720 with `$frames = 7000`. Each run used separate scratch campaign data.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_colony_upkeep` | — | Pass. Housing and equipment, both Warhorn controls, tool strikes, pro-rated Food, two shortage stages, the HP floor, and warm reload passed. `cf-98ba4c/godot.log` |
| `verify_equipment_system` | — | Pass. The Warhorn switches to tools and standing down restores the chosen bow and pelt visuals. Knockback and equipment checks passed. `cf-8ff11f/godot.log` |
| `verify_perks_leveling` | — | Pass. Colony hiring, warrior assignment, perks and training passed. `cf-df0b0a/godot.log` |
| `verify_campaign_save` | — | Pass. Warhorn work kits, class selection, and campaign persistence passed. `cf-0b6ede/godot.log` |
| `verify_diplomacy_leaders` | — | Pass. Tribute and Food upkeep both charge on the day change and the truce survives its first rollover. `cf-fae5b5/godot.log` |
| `verify_opening_tutorial` | — | Pass. Guided XP and normal Awakening recruitment passed. `cf-aef1e1/godot.log` |
| `verify_overhaul_progression` | — | Pass. Recruitment, regular hauling, early XP and warm progression reload passed. `cf-5638d9/godot.log` |
| `verify_crag_born` | `--check-default-roster` | Pass on the repeat with the three-day maturity fixture. `cf-798e43/godot.log` |
| `verify_campaign_ui` | `--large-ui` | Pass. Maturing refreshes the live roster at 110% UI scale. The run logged the AMD host's Vulkan allocation errors. `cf-8a492b/godot.log` |

The initial upkeep and equipment launches had script compilation errors in the militia stats and rig paths. The latter changes were corrected before the repeats. Their original logs are `cf-8e32ce/godot.log` and `cf-04712c/godot.log`. The first Crag-Born run exited 1 because its age fixture used the shorter calendar. `cf-dd0400/godot.log`

### O4a warrior ranks and gear verification

Use the clock launcher at 1280×720 with `$frames = 7000`. Use a fresh `$qa` for each run. The settlement case also takes `"--out-dir=$(Join-Path $qa 'captures')"`.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_perks_leveling` | — | The first retry passed the new rank and training checks and exited 1 on the retreat path with two fixture Barracks. The rank test now removes its Barracks before that path. `cf-62b9dd/godot.log` |
| `verify_perks_leveling` | — | Exit 0 on repeat. Barracks timing, the Rank IV and Rank V gates, the combat bonus, Rank V reload, and retreat all passed. `cf-0a984c/godot.log` |
| `verify_equipment_system` | — | Exit 0, 208 checks. Tier II and III level gates, Obsidian cost, and Training XP at projectile contact passed along with the equipment and knockback cases. `cf-2fbc74/godot.log` |
| `verify_wildcard_promotions` | — | Exit 0, 51 checks. The cache grants the stone once, an earlier claimed save receives it during migration, and F10 and Continue preserve the reward. `cf-f3754a/godot.log` |
| `verify_campaign_save` | — | Exit 0, 190 checks. Old ranks migrate to the Rank V ceiling. `cf-c5e953/godot.log` |
| `verify_first_person_pov` | — | Exit 0. Tier II equipment refresh and the first-person controls and save paths passed. `cf-71140b/godot.log` |
| `verify_arena_trials` | — | Tier III gear, the Trial, the Exhibition rank reward, forfeit, and the warm reload checks passed. Stopped after Vulkan buffer allocation failed, exit -1. `cf-6d40c6/godot.log` |
| `verify_settlement_assets` | `--batch=settlement` | Exit 1 on startup because the command omitted the capture directory. `cf-15b2cd/godot.log` |
| `verify_settlement_assets` | `--batch=settlement`, `--out-dir` | Exit 0 on repeat. Dusk healing, Crafting Pit upgrade, construction, damage stages, and reload passed. `cf-09e20a/godot.log` |

Early Perks, Equipment, Cache and Save runs had missing script preloads. The Save attempt was stopped and its repeat passed. The invalid logs are `cf-91762f/godot.log`, `cf-be900e/godot.log`, `cf-44faaa/godot.log`, and `cf-5b229e/godot.log`.

### O4a growth and riding verification

Use the clock launcher at 1280×720 with `$frames = 7000` and fresh scratch campaign data for each case.

| Script | Extra game args | Result and scratch log |
| --- | --- | --- |
| `verify_colony_upkeep` | — | Exit 0. Level 2 refuses a hire with Kinship. Level 3 hires for 14 Food with no perk. The hut waits until the store can cover the birth and all rations, including the newborn's. `cf-159b75/godot.log` |
| `verify_farming_taming` | — | Exit 0. Level 5 herds breed and train. Deer, Boar, and Mammoth refuse early rides and accept them at Levels 7, 9, and 11. An earlier mounted Boar save remains mounted. `cf-f647a1/godot.log` |
| `verify_farming_taming` | `--crop-jobs` | Exit 0. Crop work, claims, stalled approaches, and carry state pass. `cf-543338/godot.log` |
| `verify_perks_leveling` | — | Exit 0. The Colony button hires at the discounted price and applies the recruit perks. `cf-b86322/godot.log` |
| `verify_first_person_pov` | — | First run exited 1. The Tier II fixture had reset the level to 4 before testing mount reloads. The mount fixture now sets its own level. `cf-32f85f/godot.log` |
| `verify_first_person_pov` | — | Exit 0 on repeat. The chieftain mounts, dismounts, and restores the different species across warm and cold loads. `cf-8e9349/godot.log` |
| `verify_overhaul_grounding` | — | Exit 0. E riding and dismounting on a slope and mounted hazard damage pass. `cf-ecf79d/godot.log` |
| `verify_audio_system` | `--voices` | Exit 0, 36 voice checks. The O13 manifest and live interaction and hit cues pass. `cf-20578a/godot.log` |
| `verify_audio_system` | — | Exit 0, 93 checks. A saved boar rider mounts silently below the riding unlock. `cf-e2720b/godot.log` |

### O4a opening and rival verification

Use the clock launcher at 1280×720 with `$frames = 7000`, fresh scratch campaign data, and no extra game args.

| Script | Result and scratch log |
| --- | --- |
| `verify_overhaul_progression` | Exit 0. The settlement-first and combat-first openings build and feed their starter colonies. A rival pays midnight Food, gains 18 XP from completing its first Lodge and 1 XP from crafting, and receives zero XP from the day change or an idle AI tick. Warm save and milestone checks also pass. `cf-055c6b/godot.log` |
| `verify_opening_tutorial` | Exit 0. The title starts the guided opening. The guide, mid-build reload, completed starter colony, first midnight, and Skip pass. `cf-e8f228/godot.log` |
| `verify_diplomacy_leaders` | Exit 0. Tribute and truce rollover pass with the rival XP changes. `cf-d80137/godot.log` |
| `verify_crown_ridges` | Exit 0. Crown Ridges campaign entry, terrain, routes, spawn protection, map, wildlife, and reload pass. `cf-f9b498/godot.log` |
| `verify_colony_upkeep` | Exit 0 on the final rules. Warhorn, midnight charges, birth rations, and Nomad hiring pass. `cf-6c6557/godot.log` |

| Day 1 opening | Villagers | Food before midnight | Rations | Tribal XP by source |
| --- | ---: | ---: | ---: | --- |
| Guided | 7 | 45 | 7 | 80 first construction, 30 recruitment |
| Settlement-first | 7 | 39 | 7 | 80 first construction, 30 recruitment |
| Combat-first | 7 | 71 | 7 | 30 hunted wildlife, 80 first construction, 30 recruitment |

All three reached Level 2 and completed a Campfire, two Sleeping Huts, and a Storage Mound on Day 1. Each unlocked fields and paid all seven rations at the first midnight. The verifiers stage travel and the wolf encounters, use the campaign's harvest, placement, assist, and recruitment handlers, and advance the clock to verify payment. Longer playthroughs and the owner pacing review are part of O4b.

### O3 verification

Fresh campaign entry builds the heightfield under `user://terrain` when a validated cache is absent. For a paired check, `--height-dir` can point to the same 16 baked tiles from O2. Every Forward+ launch uses separate scratch data. [O3 commands and logs](OVERHAUL_O0_O10.md#o3-verification)

The owner approved the G2 gallery on 25 November 2026. It includes top-down and eye-level views of eight regions and nine roads, plus an overview. All 27 timed road trials passed within 8.8% after the Highlands-to-Shore retry. [Timed roads](OVERHAUL_O0_O10.md#g2-timed-roads) · [First captures](../../captures/galleries/g2/review-01/index.html) · [Review gallery](../../captures/galleries/g2/crown-ridges/index.html)

Run the commands below from the project root. Give each row a fresh scratch directory as `$qa` and set both environment variables to it for that launch. Set `$terrainTiles` to the verified 16-tile bake and `$gallery` to `captures/galleries/g2/crown-ridges`. Use `1600x900` for `$resolution` in the first table and the resolution shown in the regression table for its rows.

```powershell
$env:APPDATA = $qa
$env:CHRIST_FALLOW_QA_APPDATA = $qa
& $godot --path . --rendering-method forward_plus --rendering-driver vulkan --resolution $resolution @engineArgs --log-file (Join-Path $qa 'godot.log') --script "res://scripts/tools/$script.gd" -- @gameArgs
```

| Script | Engine args | Game args | Result and scratch log |
| --- | --- | --- | --- |
| `verify_opening_tutorial` | Default | `"--out-dir=$qa/captures"` | Exit 0. All five steps and warm tutorial reload passed from a cold bake. Shader-cache write diagnostic at launch and Vulkan buffer errors after reload. `cf-o3-opening-10d309/godot.log` |
| `verify_opening_tutorial` | Default | `"--height-dir=$terrainTiles" "--out-dir=$qa/captures"` | Exit 0. Opening assertions passed. The buffer errors repeated after reload on the pre-baked path. `cf-o3-opening-0832b4/godot.log` |
| `build_g2_gallery` | Default | `"--height-dir=$terrainTiles" "--out-dir=$gallery" --capture-only` | First pass exited 1 because the overview capture timed out waiting for the full mesh queue. The repeat with a longer wait rendered all 35 images and exited 0. The repeat logged a parse error while reading the absent timing file, which the gallery builder now checks for. `cf-o3-g2-captures-a22397/godot.log`, `cf-o3-g2-gallery-4b53cf/godot.log` |
| `build_g2_gallery` | `--fixed-fps 60 --disable-vsync --quit-after 65000` | `"--height-dir=$terrainTiles" "--out-dir=$gallery" --timed-only --time-scale=32` | Exit 1 with 26 of 27 timed routes passing and a stall on the Highlands-to-Shore walk. `cf-o3-g2-travel-1fb14d/godot.log` |
| `build_g2_gallery` | `--fixed-fps 60 --disable-vsync --quit-after 28000` | `"--height-dir=$terrainTiles" "--out-dir=$gallery" --time-scale=32 --road=ridge_shore_rim` | Exit 0. The revised gallery rendered all 35 images before the timing run. All three Highlands-to-Shore modes passed. Vulkan reported buffer allocation errors during the last timed leg. The timing mode now streams collision without committing render meshes. `cf-o3-g2-reviewed-131c7c/godot.log` |

The 1280×720 cold-start repeat completed the five Awakening steps, v5 reload and Skip with a clean renderer log. Its 16 generated R16 tiles matched the O2 bake file for file by SHA-256. The current gallery renders the darker volcanic ground and the riverbank reeds. [Previous gallery](../../captures/galleries/g2/review-02/index.html) · [Current gallery](../../captures/galleries/g2/crown-ridges/index.html)

The 1600×900 opening benchmark recorded a 68.44 ms median wall frame, 84.78 ms p95 and 95.49 ms maximum over 120 frames. The median scene physics tick was 10.97 ms. The opening sample exceeded the 16.7 ms frame budget. The W30 gate measures a grown settlement, a colony battle, and regional travel. [Performance targets](pre-v1/OVERHAUL_PLAN.md#finish-line)

The source-project gameplay and asset verifiers passed on Crown Ridges after the targeted rechecks. Campaign UI and Arena Trials logged native Vulkan buffer errors on this AMD host. The renderer qualification remains in the parked RC2 work. The dinosaur and wildcard model verifiers use staged generator output. [Renderer qualification](pre-v1/ROADMAP.md#10c-4-rc2-template-and-renderer-qualification) · [Staged verifier scope](PERFORMANCE_PRE_O11.md#o0-legacy-baseline)

### O3 data and navigation probes

The headless probes use the same scratch environment and the same tile directory.

| Command | Result |
| --- | --- |
| `& $godot --headless --path . --max-fps 120 --quit-after 20000 --log-file $log -s res://scripts/tools/verify_overhaul_navigation.gd -- "--height-dir=$terrainTiles"` | First run caught an obsolete travel-helper call. After updating the call, the portal, obstacle, ford, and 90,000-sector checks passed. `cf-o3-portal-final-57d1bc/godot.log`, `cf-o3-portal-final-dd3252/godot.log` |
| `& $godot --headless --path . --log-file $log -s res://scripts/tools/verify_overhaul_terrain.gd -- "--height-dir=$terrainTiles" --data-only` | Exit 0. Terrain and road grade checks passed. `cf-o3-terrain-data-final-64847c/godot.log` |
| `& $godot --headless --path . --log-file $log -s res://scripts/tools/build_g1_gallery.gd -- "--height-dir=$terrainTiles" --check-only` | Exit 0. The G1 layouts still pass their authored data checks. `cf-o3-g1-final-f8c1f4/godot.log` |

### O3 Forward+ regression runs

Each row uses a separate scratch directory for both `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. A pass means exit 0 and the expected completion marker. Engine defaults in this table are `--resolution 1280x720 --fixed-fps 60 --disable-vsync --quit-after 7000`. Game arguments include `"--height-dir=$terrainTiles"` unless marked cold. Wall-frame mode omits the fixed FPS flag. VSync on omits the disable flag. The capture option adds `"--out-dir=$qa/captures"`. Use the invocation in the previous table with the listed resolution and flags.

| Script | Options | Result | Scratch log |
| --- | --- | --- | --- |
| `verify_opening_tutorial` | Cold, Capture | Incomplete. The frame limit expired during cold preparation. | `cf-124986/godot.log` |
| `verify_crown_ridges` | Default | Pass. | `cf-520c9a/godot.log` |
| `verify_campaign_save` | Default | Pass. 181 checks. | `cf-dff9be/godot.log` |
| `verify_map_fog` | Capture | Exit 1. The radar sample landed on its west compass glyph. | `cf-66edd2/godot.log` |
| `verify_wildcard_promotions` | Capture | Exit 1. The cache check reached a slope rejection before the reserved-footprint message. | `cf-3c3f90/godot.log` |
| `verify_river_fish_weir` | Capture | Pass. 34 checks. | `cf-a2c761/godot.log` |
| `verify_phase1_nav` | Default | Pass. | `cf-e5ec28/godot.log` |
| `verify_warband_rally` | Capture | Pass. | `cf-9f362d/godot.log` |
| `verify_standing_gate` | Capture | Pass. | `cf-6455b3/godot.log` |
| `verify_time_harness` | `--time-scale=8` | Pass. | `cf-0b0fb9/godot.log` |
| `verify_campaign_ui` | Default | Pass. Engine diagnostics in log. | `cf-514267/godot.log` |
| `verify_audio_system` | Default | Pass. 93 checks. | `cf-7cf322/godot.log` |
| `verify_audio_system` | `--voices` | Pass. 36 checks. | `cf-29320d/godot.log` |
| `verify_audio_system` | `--combat-cues` | Pass. 22 checks. | `cf-abbc6c/godot.log` |
| `verify_equipment_system` | Default | Pass. 197 checks. | `cf-b98b2e/godot.log` |
| `verify_arena_trials` | Default | Pass. 136 checks. Engine diagnostics in log. | `cf-f0e17d/godot.log` |
| `verify_first_person_pov` | Default | Exit 1. Two checks still expected a flat ground plane. | `cf-a783a2/godot.log` |
| `verify_perks_leveling` | Default | Pass. | `cf-78d507/godot.log` |
| `verify_diplomacy_leaders` | Default | Pass. | `cf-0f77b9/godot.log` |
| `verify_farming_taming` | Default | Pass. | `cf-8d0535/godot.log` |
| `verify_farming_taming` | `--crop-jobs` | Exit 1. The physical obstruction fixture sat below the terrain. | `cf-cf7d7f/godot.log` |
| `verify_valley_assets` | Capture | Exit 1. Two Sabertooths could not spawn on the escarpment. | `cf-65cacf/godot.log` |
| `verify_glb_assets` | Capture, `--require-gameplay-rig` | Pass. | `cf-1e7a2f/godot.log` |
| `verify_crag_born` | Capture, `--check-default-roster` | Pass. | `cf-e1b1ea/godot.log` |
| `verify_skinned_lineages` | Capture | Pass. | `cf-68af33/godot.log` |
| `verify_wildlife_lineup` | Capture, `--batch=woodland` | Pass. | `cf-893e17/godot.log` |
| `verify_wildlife_lineup` | Capture, `--batch=megafauna` | Pass. | `cf-45e53f/godot.log` |
| `verify_role_kits` | Capture | Pass. | `cf-90714b/godot.log` |
| `verify_flintmask_scout` | Capture | Pass. | `cf-085733/godot.log` |
| `verify_settlement_assets` | Capture, `--batch=settlement` | Pass. | `cf-457a2f/godot.log` |
| `verify_settlement_assets` | Capture, `--batch=warband` | Pass. | `cf-3afcf5/godot.log` |
| `verify_settlement_assets` | Capture, `--batch=farm` | Pass. | `cf-7da5e6/godot.log` |
| `build_g2_gallery` | 1600x900, `--quit-after 20000`, Wall-frame mode, VSync on, `--out-dir=$gallery`, `--capture-only` | Pass. | `cf-e5f650/godot.log` |
| `verify_opening_tutorial` | `--quit-after 14000`, VSync on, Cold, Capture | Pass. | `cf-775968/godot.log` |
| `verify_map_fog` | Capture | Pass. 67 checks. | `cf-3268e7/godot.log` |
| `verify_wildcard_promotions` | Capture | Pass. 53 checks. | `cf-ea77d6/godot.log` |
| `build_g2_gallery` | 1600x900, `--quit-after 28000`, `--out-dir=$gallery`, `--timed-only`, `--time-scale=32`, `--road=ridge_shore_rim` | Pass. | `cf-d47dd2/godot.log` |
| `benchmark_campaign_frames` | 1600x900, Wall-frame mode, `--scenario=opening`, `--samples=120`, `--warmup=60` | Pass. | `cf-4b21cf/godot.log` |
| `benchmark_simulation` | Default | Pass. | `cf-fa2b9d/godot.log` |
| `verify_overhaul_grounding` | Capture | Pass. | `cf-4b61cc/godot.log` |
| `verify_farming_taming` | Capture, `--crop-jobs` | Pass. | `cf-7ea226/godot.log` |
| `verify_valley_assets` | Capture | Pass. | `cf-1d51a0/godot.log` |
| `verify_first_person_pov` | Capture | Exit 1. The moving combat fixture could interrupt the chieftain during the camera-aligned cleave checks. | `cf-00ebb1/godot.log` |
| `verify_first_person_pov` | `--skinned-tribesman-trial` | Pass. | `cf-01a1d2/godot.log` |
| `verify_map_fog` | Capture, `--large-ui` | Pass. 67 checks. | `cf-0603c3/godot.log` |
| `verify_audio_system` | `--voices`, `--voice-test-tones` | Pass. 36 checks. | `cf-6f725d/godot.log` |
| `verify_first_person_pov` | Capture | Pass. | `cf-5c0747/godot.log` |
| `verify_first_person_pov` | Capture, `--skinned-tribesman-trial` | Pass. | `cf-4a3ddc/godot.log` |
| `benchmark_campaign_frames` | `--scenario=battle-off`, `--samples=40`, `--warmup=25`, `--fixed-step`, `--diagnostic=freeze-sky` | Pass. | `cf-3cfcb8/godot.log` |
| `verify_campaign_ui` | `--large-ui` | Pass. Engine diagnostics in log. | `cf-4c7b9c/godot.log` |
| `verify_farming_taming` | `--skinned-tribesman-trial` | Pass. | `cf-3fb162/godot.log` |
| `verify_farming_taming` | `--procedural-roster` | Pass. | `cf-24b3c7/godot.log` |
| `verify_farming_taming` | `--crop-jobs`, `--large-ui` | Pass. | `cf-3675be/godot.log` |
| `verify_crag_born` | `--check-default-roster`, `--procedural-roster` | Pass. | `cf-9790d5/godot.log` |
| `verify_skinned_lineages` | `--procedural-roster` | Pass. | `cf-d5fb16/godot.log` |
| `verify_campaign_save` | Default | Pass. 181 checks. | `cf-b5c280/godot.log` |

### O2 navigation and gameplay verification

The 6 km grid builds 576 portal clusters. Grounded route estimates for all ten colony pairs matched G1 within 10%, and all ten physics walks met the same limit. Their worst deviation was 8.9%, with no collision gaps or hazard damage. Blocking Antler Ford 1 redirected the home-to-forest journey through Antler Ford 2. The campaign-controls fixture verified slope movement, both POV controls, Build placement hints, mounting and dismounting, lava contact, and the cached AI route. [Details and walk times](OVERHAUL_O0_O10.md#o2-navigation-and-movement-verification)

Use the terrain bake's `$terrainTiles` directory. The headless run uses fresh scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. The Forward+ launcher isolates them for each render. [Launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

| Command | Result and scratch log |
| --- | --- |
| `& $godot --headless --path $project --log-file $navLog --quit-after 9000 -s res://scripts/tools/verify_overhaul_navigation.gd -- "--height-dir=$terrainTiles"` | Pass twice. Hazards, all colony estimates, alternate ford, two-cluster rebuild, stale route retry, gate, and 90,000 fog flags. `cf-o2-nav-8e5c91/navigation.log`, `cf-o2-nav-c2f036/navigation.log` |
| `Invoke-FallowCheck verify_overhaul_grounding.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 8500 -Capture -GameArgs @("--height-dir=$terrainTiles")` | Pass. Live player, HUD, Campfire, mount, wildlife, and AI. `cf-ef3cb3/godot.log` |
| `Invoke-FallowCheck verify_overhaul_terrain.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 20000 -GameArgs @("--height-dir=$terrainTiles", "--journeys", "--time-scale=32")` | Pass. All ten colony walks at 6 m/s and 216 terrain collision probes. `cf-914046/godot.log` |
| `Invoke-FallowCheck verify_overhaul_terrain.gd -Resolution 1600x900 -FixedFps 0 -DisableVsync -QuitAfter 30000 -GameArgs @("--height-dir=$terrainTiles", "--travel", "--portal-traffic")` | Pass. The 8.36 km sweep had continuous terrain and collision coverage and returned 556 portal routes. Median 9.65 ms, p95 12.05 ms, and max 17.51 ms. `cf-fdf5eb/godot.log` |
| `Invoke-FallowCheck verify_phase1_nav.gd -Resolution 1280x720 -QuitAfter 1200` | Pass. Index and navigation across build, rubble, river, and save/load. `cf-6c096a/godot.log` |
| `Invoke-FallowCheck verify_standing_gate.gd -Resolution 1280x720 -QuitAfter 1100 -Capture` | Pass. Rotated gate, offsets, live walking, and damage/restore. `cf-bcae95/godot.log` |
| `Invoke-FallowCheck verify_map_fog.gd -Resolution 1280x720 -QuitAfter 1400 -Capture` | 84 checks passed. `cf-e6eb65/godot.log` |
| `Invoke-FallowCheck verify_first_person_pov.gd -Resolution 1280x720 -QuitAfter 1500 -Capture` | Pass. POV, mount controls, reload, and succession. `cf-796432/godot.log` |
| `Invoke-FallowCheck verify_warband_rally.gd -Resolution 1280x720 -QuitAfter 1200 -Capture` | Pass. Rally, ford and gate traversal, and reload. `cf-03768b/godot.log` |

### O2 terrain verification

Crown Ridges has a reproducible R16 bake and a Forward+ terrain scene with streamed quadtree meshes, collision, 2 m detail near the camera, and regional depth haze. All 16 tiles matched on their shared edges. Road grades stayed under 36°, and 3D centerline times were within 8% of the G1 estimates. The live capsule walked 108 m at Antler Ford in 18.07 s and 192 m at Crown Pass in 32.07 s. All 216 surface rays matched the heightfield within 1 mm. [Terrain details](OVERHAUL_O0_O10.md#o2-terrain-verification)

The headless commands use fresh scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA` directories. The Forward+ launcher isolates both automatically. Logs are under the system temp directory. [Launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

| Command | Result and log |
| --- | --- |
| `& $godot --headless --path $project --log-file $bakeLog --quit-after 300 -s res://scripts/tools/bake_overhaul_heightfield.gd -- "--out-dir=$terrainTiles"` | Exit 0 twice. Identical hashes for all 16 tiles. `cf-o2-bake-6a7076/bake.log`, `cf-o2-bake-e1ee21/bake.log` |
| `& $godot --headless --path $project --log-file $dataLog --quit-after 300 -s res://scripts/tools/verify_overhaul_terrain.gd -- "--height-dir=$terrainTiles" --data-only` | Exit 0. All geography and road grades passed. `cf-o2-data-c02115/data.log`. A scratch copy with a changed shared edge was rejected with exit 1 in `cf-o2-corrupt-b40a4d/corrupt.log`. |
| `Invoke-FallowCheck verify_overhaul_terrain.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 6500 -Capture -GameArgs @("--height-dir=$terrainTiles", "--walk")` | Exit 0 twice. Both crossings, 216 rays, and six captures in each run. `cf-3cfa0b/godot.log`, `cf-b9f26b/godot.log` |
| `Invoke-FallowCheck verify_overhaul_terrain.gd -Resolution 1600x900 -FixedFps 0 -DisableVsync -QuitAfter 30000 -GameArgs @("--height-dir=$terrainTiles", "--travel")` | Both exited 0 with continuous stream coverage. Final 8.36 km sweep measured 8.58 ms median, 10.69 ms p95 and 16.40 ms max in `cf-d864bd/godot.log`. The first sweep logged 11.60 ms median and 42.69 ms max in `cf-84e809/godot.log`. |
| `& $godot --headless --path $project --log-file $g1Log --quit-after 360 -s res://scripts/tools/build_g1_gallery.gd -- --check-only` | Exit 0. The approved sketch and alternatives still pass. `cf-g1-regression-09d134/g1.log` |

### O1 verification

Gate G1 has 55 rendered maps and three draft Godot resources. Each draft passes ten colony-pair route checks and the shrine, landmark, POI, region and height-input checks. Estimated primary walks across the drafts are 4.97–5.15 minutes to the near rivals and 7.68–7.84 to the far rivals. The largest fallback is 1.55× the primary route. [Gate G1 gallery](../../captures/galleries/g1/index.html) · [Full O1 results and commands](OVERHAUL_O0_O10.md#g1-review-and-verification)

Run the headless command with fresh scratch `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. `Invoke-FallowCheck` isolates both for every rendered launch. [PowerShell launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

```powershell
$gallery = Join-Path $project 'captures/galleries/g1'
$art = Join-Path $project 'captures/galleries/ga-wave2-blockout/a4/pack'
$reviewOut = Join-Path $env:TEMP ('cf-g1-review-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$fogOut = Join-Path $env:TEMP ('cf-g1-fog-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$rallyOut = Join-Path $env:TEMP ('cf-g1-rally-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
& $godot --headless --path $project --quit-after 360 -s res://scripts/tools/build_g1_gallery.gd -- --check-only
Invoke-FallowCheck build_g1_gallery.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 500 -GameArgs @("--out-dir=$gallery", "--map-art=$art")
Invoke-FallowCheck build_g1_gallery.gd -Resolution 1280x720 -FixedFps 60 -DisableVsync -QuitAfter 500 -GameArgs @("--out-dir=$reviewOut", "--map-art=$art")
Invoke-FallowCheck verify_map_fog.gd -Resolution 1280x720 -QuitAfter 1200 -GameArgs @("--out-dir=$fogOut")
Invoke-FallowCheck verify_warband_rally.gd -Resolution 1280x720 -QuitAfter 1200 -GameArgs @("--out-dir=$rallyOut")
```

The checker and gallery passed with clean logs in `cf-g1-122ba1/check.log` and `cf-beb7d3/godot.log`. The live map passed Map Fog (84 checks, `cf-77cc7e/godot.log`) and Warband Rally (27 checks, `cf-9788e4/godot.log`) at 1280×720 on Forward+ Vulkan.

After approval, the headless checker validated the tracked Crown Ridges resource in `cf-g1-approval-a7f5b9/check.log`. The Forward+ gallery rerun with `$reviewOut` loaded that same file and rendered all 55 maps in `cf-fc65d8/godot.log`. Both exited 0 with clean logs.

### O13 verification

The commands below use `Invoke-FallowCheck` from the project root with the default fixed 60 FPS. Each launch used Godot 4.3 stable, Forward+ Vulkan on AMD Radeon Graphics, and a fresh scratch directory for both `APPDATA` and `CHRIST_FALLOW_QA_APPDATA`. Every row exited 0, printed its pass marker, and logged zero errors or warnings. Logs are under `$env:TEMP\<directory>\godot.log`. [PowerShell launcher](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

The approved WAVs imported with exit 0 and a clean log at `cf-e78e07\import.log`. The command was `& $godot --headless --editor --path $project --log-file $importLog --import` with both user data environment variables set to the isolated directory.

```powershell
$openingOut = Join-Path $env:TEMP ('cf-o13-opening-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$povOut = Join-Path $env:TEMP ('cf-o13-pov-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
```

| Arguments to `Invoke-FallowCheck` | Result | Log directory |
| --- | --- | --- |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--voices')` | 36 checks with all 13 approved WAVs | `cf-e55162` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--voices','--voice-test-tones')` | 36 checks with tones, including both gain clamps | `cf-002feb` |
| `verify_equipment_system.gd -Resolution 1600x900 -QuitAfter 1200` | 197 checks with the confirmed values. War Club 325/1,000 | `cf-9d0fe5` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 900` | 93 audio regression checks with the production manifest loaded | `cf-0f75c3` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--voices')` | 35 checks with tones at `e390400` | `cf-2bd71a` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--voices','--procedural-roster')` | 35 checks with tones and procedural rigs at `e390400` | `cf-b14b2c` |
| `verify_equipment_system.gd -Resolution 1600x900 -QuitAfter 1200` | 197 checks. War Club 325/1,000 | `cf-b1abcc` |
| `verify_equipment_system.gd -Resolution 1600x900 -QuitAfter 1200 -GameArgs @('--procedural-roster')` | 190 checks. War Club 325/1,000 | `cf-135e6f` |
| `verify_opening_tutorial.gd -Resolution 1280x720 -QuitAfter 1200 -GameArgs @("--out-dir=$openingOut")` | Tutorial passed with captures | `cf-7d11ef` |
| `verify_arena_trials.gd -Resolution 1280x720 -QuitAfter 1400` | 136 checks | `cf-e7632d` |
| `verify_campaign_save.gd -Resolution 1280x720 -QuitAfter 1200` | 219 checks | `cf-fb4dc3` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 900` | 93 checks | `cf-80aa2a` |
| `verify_audio_system.gd -Resolution 1280x720 -QuitAfter 1100 -GameArgs @('--combat-cues')` | 22 checks | `cf-cffb0d` |
| `verify_first_person_pov.gd -Resolution 1280x720 -QuitAfter 1400 -GameArgs @("--out-dir=$povOut")` | First-Person POV passed with captures | `cf-087463` |

The voice verifier checks the `E` and Inspector rescue paths, both world inspections, pitches, reload, and the four nearest lines in a 30-versus-30 burst. It uses the approved GA-V clips by default and generated tones in `--voice-test-tones` mode. The equipment verifier checks weapon pushes through melee and projectile contact, the 0.4 s stagger, Valk-Tor and lineage modifiers, and knockback percentages in all three equipment views. [O13 steps](pre-v1/OVERHAUL_PLAN.md#o13--caveman-voices-and-weapon-knockback) · [GA-V listening gallery](../../captures/galleries/ga-v/index.html)

The Windows export pack contained the exact approved manifest and nonempty imported audio for all 13 WAVs. `& $godot --headless --path $project --log-file $packLog --export-pack 'Windows Desktop' $zipPath` exited 0 with a clean log at `cf-12be52\export.log`. The ZIP and both user data environment variables used the isolated directory.

An isolated export probe copied the Windows preset into a scratch project with a placeholder manifest. `& $godot --headless --path $probe --export-pack 'Windows Desktop' $zipPath` exited 0, and the resulting ZIP contained `assets/audio/sfx/variant_groups.json`. The probe log is in `cf-7d4463\export.log`.

```powershell
foreach ($mode in @('control', 'production', 'production', 'control')) {
    Invoke-FallowCheck benchmark_campaign_frames.gd -Resolution 1280x720 -FixedFps 60 -QuitAfter 1100 -DisableVsync `
      -GameArgs @('--scenario=battle', '--warmup=75', '--samples=240', "--battle-voices=$mode")
}
```

All four launches exited 0 with clean logs. Each production run played 154 sampled grunts on-camera and zero off-camera. The on-camera wall median rose by 1.403 ms and 1.740 ms in the paired runs. The on-camera p95 shifted by −1.023 ms and +0.596 ms. Logs in launch order are `cf-0abbb5`, `cf-347a27`, `cf-a0a783`, and `cf-d6ff78`. [Full production timings](OVERHAUL_O0_O10.md#approved-clips)

```powershell
foreach ($mode in @('control', 'tones', 'tones', 'control')) {
    Invoke-FallowCheck benchmark_campaign_frames.gd -Resolution 1280x720 -FixedFps 60 -QuitAfter 1100 -DisableVsync `
      -GameArgs @('--scenario=battle', '--warmup=75', '--samples=240', "--battle-voices=$mode")
}
```

All four launches completed cleanly. The on-camera control medians were 66.044 ms and 65.430 ms. The tone medians were 65.573 ms and 67.163 ms, with 105 and 110 played grunts and zero off-camera. The pairwise changes varied in direction. Logs in launch order are `cf-910466`, `cf-ac5bab`, `cf-d97246`, and `cf-e729f3`. [Full battle timings](OVERHAUL_O0_O10.md#o13-battle-frame-benchmark)

An earlier `Invoke-FallowCheck benchmark_campaign_frames.gd -Resolution 1280x720 -FixedFps 0 -QuitAfter 1100 -DisableVsync -GameArgs @('--scenario=battle','--warmup=45','--samples=180','--battle-voices=tones')` run completed cleanly in `cf-ec9314`, with 201 sampled grunts on-camera and zero off-camera. Its first launch, `cf-e37a24`, exposed a GDScript parameter name collision that was corrected. Early `--voices` development runs in `cf-c42ac9`, `cf-558a9d`, and `cf-57f7b4` exposed an incorrect wanderer count in the fixture, a first-person physics timing issue in the fixture, and third-person clicks reading the system cursor position. The final run checks the click event's position. The initial equipment run in `cf-0b13f1` exposed an unsupported `PackedStringArray` method in the test helper.

### Branches and ownership

- **Gameplay branch.** O13 gameplay was committed directly to the local `overhaul` branch. The earlier `claude/asset-contract-review-3b8068` worktree remains at the O13 plan commit `56ca8fb`.
- **Asset agent.** It works on `overhaul-assets` and owns `assets/`, `tools/assets/`, `tools/audio/` and the asset documents. [Asset brief](../../tools/assets/OVERHAUL_ASSET_BRIEF.md)
- **Spike branches.** These stay local and are never merged: `spike/s1-terrain` (`d2eafe6`), `spike/s2-nav` (`f203ebf`), `spike/s3-colony` (`3a61da1`), `spike/s4-combat` (`2ccb816`) and `spike/s5-wounds` (`17995e3`). Each has a README with its reproduction steps.
- **Remote.** GitHub holds only `main` at `7cc148e`. Nothing from the overhaul has been pushed. Push only when the owner asks.
- **Commit check.** Every commit runs the binary budget check through the pre-commit hook. It refuses files over 25 MB, music or ambience WAVs, sound effects over 2 MB, and heightmap tiles over 1.5 MB.

### State before the overhaul

`main` and `pre-overhaul` (`2b29ca4`) contain Phases 0–9, Refactor Pass 2, all five Phase 10A slices, the Phase 10B decisions and the Phase 10C promotions. [10B-1 decision](PERFORMANCE_PRE_O11.md#10b-1-lateral-guard-base-approach) · [10B-2 decision](PERFORMANCE_PRE_O11.md#10b-2-distant-off-camera-pose-cadence) · [Camera-return correction](PERFORMANCE_PRE_O11.md#camera-return-blend-correction) · [10B-3 decision](PERFORMANCE_PRE_O11.md#10b-3-directional-shadow-distance-and-cascades) · [10B-4 decision](PERFORMANCE_PRE_O11.md#10b-4-settlement-gatherer-target-allocation)

**10C-4 RC2 is parked** by the owner as of 24 November 2026. It is built from `507f335` with a Godot 4.3 template built with LTO disabled. The native skeleton probe and the packaged save, quick load, Return to Title and Continue checks passed cleanly. Five 1600×900 Vulkan checks at default graphics settings remain outstanding. On this AMD host, those five passed with the optional MSAA override. [RC2 package, override, and commands](pre-v1/ROADMAP.md#10c-4-rc2-template-and-renderer-qualification)

## Overhaul design interviews

**Complete.** The four interviews ran on 24 November 2026:

- Map UI: 26 decisions.
- World and environment: 41 decisions.
- Progression and settlement: 27 decisions.
- Combat: 19 decisions.

The [overhaul plan](pre-v1/OVERHAUL_PLAN.md) turns them into phases O0–O12, together with the building, asset and mounted-unit requirements. O13 was added later at the owner's request. [Overhaul brief](pre-v1/CURRENT_FEATURES.md#overhaul-discovery) · [Map UI decisions](pre-v1/CURRENT_FEATURES.md#map-ui-interview-decisions) · [World decisions](pre-v1/CURRENT_FEATURES.md#world-and-environment-interview-decisions) · [Progression decisions](pre-v1/CURRENT_FEATURES.md#progression-and-settlement-interview-decisions) · [Combat decisions](pre-v1/CURRENT_FEATURES.md#combat-interview-decisions)

**O11 mounted units** has its own interview and an approved design. [O11 design](pre-v1/O11_DESIGN.md)

- The owner's `/grillme` request refers to Matt Pocock's `grill-me` skill, which delegates the interview to `grilling`.
- Both are installed in the local Codex skill directory and, for Claude Code, in `~/.claude/skills`.
- On another profile or machine, use Codex's `skill-installer` to install any missing skill from `mattpocock/skills` at revision `abeeaf95660ba9e8b7c753eb38f441ca707a8823`. The paths are `skills/productivity/grill-me` and `skills/productivity/grilling`.
- After the interview, record the decisions, reasons and open points in the brief.

[Grill Me source](https://github.com/mattpocock/skills/blob/abeeaf95660ba9e8b7c753eb38f441ca707a8823/skills/productivity/grill-me/SKILL.md) · [Grilling source](https://github.com/mattpocock/skills/blob/abeeaf95660ba9e8b7c753eb38f441ca707a8823/skills/productivity/grilling/SKILL.md)

## Continuing on Another Device & Plan Map

### New-Device Setup (PowerShell / Bash)

1. Open or transfer the current checkout, including its Git history, for Phase 10 work. The public clone below starts at the last published revision. Confirm it includes the gameplay and documentation checkpoints, the Phase 10B decisions, the Phase 10C asset promotions, and the Windows export preset before rebuilding the candidate.
   ```shell
   git clone https://github.com/abharrison1995-droid/christ-fallow.git
   cd christ-fallow
   ```
2. **Install Godot 4.3 console** (required) and **Blender 4.5 LTS** (optional, only needed to regenerate `.glb` assets):
   - **Windows (PowerShell):** Set `$env:GODOT_EXE` (default: `$env:LOCALAPPDATA\Godot\Godot_v4.3-stable_win64_console.exe`) and optionally `$env:BLENDER_EXE` (default: `$env:LOCALAPPDATA\Blender\blender-4.5.16-windows-x64\blender.exe`).
   - **Linux / macOS (Bash):** Export `GODOT_EXE` (e.g. `godot4` in `$PATH` on Linux, `/Applications/Godot.app/Contents/MacOS/Godot` on macOS) and optionally `BLENDER_EXE` (`blender` 4.5 LTS).
3. **Populate `.godot/` on a fresh checkout** before running Forward+ verification suites or opening the editor:
   ```powershell
   # PowerShell (from <repo-root>)
   $godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:LOCALAPPDATA 'Godot\Godot_v4.3-stable_win64_console.exe' }
   & $godot --headless --editor --path . --import
   ```
   ```bash
   # Bash (from <repo-root>)
   "${GODOT_EXE:-godot4}" --headless --editor --path . --import
   ```
4. Launch the game from `project.godot` with `& $godot --path .` in PowerShell or `"${GODOT_EXE:-godot4}" --path .` in Bash. [Windows release plan](pre-v1/ROADMAP.md#slice-10c--staged-3d-assets--release-packaging)
5. **Repository hygiene:** `.gitignore` excludes `.godot/`, `captures/`, `qa_out/`, `tmp/`, `*.lnk`, and temp/cache files (`*.tmp`, `*.bak`, `*.log`, `__pycache__/`) while tracked `.import` files and `assets/` travel cleanly in Git. Keep test `APPDATA` / `CHRIST_FALLOW_QA_APPDATA` and `--out-dir` captures in OS temp directories outside `<repo-root>`.

### Master Document & Plan Directory

| Document | Scope & When to Read |
| :--- | :--- |
| [AGENTS.md](../../AGENTS.md) | Runtime flow, Quick File Router, game invariants, Godot 4.3 GDScript strictness rules, and verification commands. |
| [README.md](../../README.md) | Player-facing overview, controls, implemented systems, fresh-checkout setup, and project guide links. |
| [docs/HANDOFF.md](#resume-development) | Current overhaul status, next actions, branches, verified baseline, and cross-device setup. |
| [docs/OVERHAUL_PLAN.md](pre-v1/OVERHAUL_PLAN.md) | Overhaul phases O0–O13 plus proposed post-overhaul phases O14–O16, owner gates and galleries, per-step status, and save schema evolution. Read the current phase before starting work. |
| [docs/LIVING_TRIBE.md](pre-v1/LIVING_TRIBE.md) | **Proposed (O14):** Daily cycle, player exhaustion, sleep report, unified workforce reservations, occupational clips, autonomous NPC needs/personality, recreation, relationships, housing slots, and generations. |
| [docs/LIVING_VALLEY.md](pre-v1/LIVING_VALLEY.md) | **Proposed (O15) / Deferred (O16):** Dynamic `O15A-0` registries, Disband vs. Vassal conquest, selective recruitment, persistent ruins, production tribute, rebellions, nomadic resettlement, post-victory sandbox, and O16 wilderness ecology. |
| [docs/SIMULATION_ARCHITECTURE.md](pre-v1/SIMULATION_ARCHITECTURE.md) | **Proposed (O14–O16):** Component ownership, `O15A-0` dependency reorder, 12-step sleep boundary, 3-tier simulation fidelity, `v5 -> v6` save migration, and multi-agent review gates. |
| [docs/VERIFICATION_PLAN.md](pre-v1/VERIFICATION_PLAN.md) | **Proposed (O14–O16):** Acceptance criteria, existing verifier regression map, 13 proposed test suites, benchmark protocol, and recommended starter slice (`O14A-1`). |
| [tools/assets/OVERHAUL_ASSET_BRIEF.md](../../tools/assets/OVERHAUL_ASSET_BRIEF.md) | The asset agent's brief, batches and branch ownership for the overhaul. |
| [docs/ROADMAP.md](pre-v1/ROADMAP.md) | Phase-by-phase engineering history (Phases 0–9), First-Person/Phases 7–9 audit table, formalized Phase 10A–10C slices, and sequential Forward+ verification commands. |
| [docs/CURRENT_FEATURES.md](pre-v1/CURRENT_FEATURES.md) | Current feature inventory, the overhaul brief with all four interview decision sets, combat controls comparison, and levelling baseline. |
| [docs/FUTURE.md](pre-v1/FUTURE.md) | Gameplay design specs for completed Phases 2–9 and Phase 10A (`10A-1` through `10A-5`). |
| [docs/PERFORMANCE.md](../PERFORMANCE.md) | The O0 legacy baseline and Spike S1–S5 reports, then Forward+ rendered and fixed-step frame-time telemetry, bottleneck attribution, and rolled-back or screened experiments. |
| [docs/PERFORMANCE_HANDOVER.md](pre-v1/PERFORMANCE_HANDOVER.md) | Ordered Phase 10B performance experiments, benchmark protocol, and pass/rollback criteria. |
| [docs/REFACTOR.md](../REFACTOR.md) | Architecture extraction boundaries from Pass 1 (20 Nov 2026) and Pass 2 (22 Nov 2026). |
| [tools/assets/OVERHAUL.md](../../tools/assets/OVERHAUL.md) | Blender 4.5 LTS production batches (1–17), asset overhaul design, and combat balance notes. |
| [tools/assets/CATALOG.md](../../tools/assets/CATALOG.md) | Live `.glb` asset inventory across seven lineages, fourteen kits, sixteen buildings, ten wildlife species, and scenery. |
| [tools/assets/README.md](../../tools/assets/README.md) | Blender generation scripts, GLB node/material contracts, and asset verification commands. |
| [tools/assets/PLAN.md](../../tools/assets/PLAN.md) | Completed staged pipeline and player leader rig pilot. |
| [tools/assets/examples/WILDCARD.md](../../tools/assets/examples/WILDCARD.md) | Six reviewed wildcard GLBs with the River Fish Weir, Antler Beacon and Obsidian Cache in production. |
| [tools/assets/examples/DINOSAURS.md](../../tools/assets/examples/DINOSAURS.md) | Staged 18-model rigged dinosaur lineup (6 types × 3 sizes) with two live selections from `10C-1`. |

---

## 1. Current Repository & Environment State

- **Workspace:** `<repo-root>` (portable checkout; no machine-specific paths in tracked code or docs).
- **Engine / Tooling:**
  - Godot 4.3 console: `$env:GODOT_EXE` (Windows default `$env:LOCALAPPDATA\Godot\Godot_v4.3-stable_win64_console.exe`; Linux `godot4`; macOS `/Applications/Godot.app/Contents/MacOS/Godot`).
  - Portable Blender 4.5 LTS (optional, asset pipeline only): `$env:BLENDER_EXE` (Windows default `$env:LOCALAPPDATA\Blender\blender-4.5.16-windows-x64\blender.exe`).
  - Run the source with the Godot console executable. Slice `10C-4` covers the Windows release export.
- **Git history on `main`:**
  - `5a80538` — Baseline: pre-Phase 0 snapshot (`.gitignore` excludes `.godot/`, temp outputs, `__pycache__/`).
  - `c201020` — **Phase 0A:** Fixed `RAZE` leader leak, third-party rival-wipe conquest softlock, wounded `being_rescued` limbo & defection defeat checks, paused/`campaign_finished` entity/rubble/cooldown leaks, `promote_to_player_leader()` ring/armor cleanup, replacement Campfire `camp_position`, shared `get_diplomatic_opinion_breakdown()`.
  - `30ce2e3` — **Phase 0D:** Fixed HUD/Inspector `Space`/Arrow focus hijack, `DiplomacyDrawer` opinion breakdown (`PEACEFUL_OFFERING` + state bounds) & unfunded faction-6 recovery, `--large-ui` drawer overlap, `Esc` vs open `OptionButton` popup, `BuildDrawer` discounted costs/`KRAG_UL` HP/GLB preview, `ColonyDrawer` Crafting refresh, `_raid_panel` z-order, silent `F10` pause error, mirrored Valley Radar river, Settings controls list.
  - `20a1353` — **Phase 0E:** Added `DUAL_SHEATH` back gear, GLB `Stage_Intact` blueprint & ghost holograms, PSX nearest/no-specular materials on scenery/wildlife GLBs, aligned `SkinnedTribesmanTrial` & `CragBornTrial` shaders/textures/spear snapping, cleaned up `asset_showcase.gd` & `verify_crag_born.gd`.
  - `033189d` — **Phase 0B:** Fixed warrior & Watchtower defense against hostile wildlife, Stoneknapper `STONE`/`FLINT` balance, Warhorn child exclusion & militia/Crag-Born Forager parity, tech-tier stockpile consumption, AI/wildlife XZ clamping, scoped `ANCESTRAL_STONE` `-20%` discount to buildings only, swept projectile hits & vertical `look_at` guard, `FORAGER_LODGE` hunter yields, `VALK_TOR` knockback & nearest-N AoE, `fire_at_will` propagation, `preach_religion` stat recalc, Dusk-only non-stacking Campfire heal, recipe craft times, nearest-building lookup.
  - `76e6543` — **Phase 0C + Docs:** Reset/persisted `PlayerController` cooldowns, unit daily/buff/carry fields, faction AI timers, eliminated legacy `v1`/`v2` reload wildlife leaks, added live `KRAG_UL` building `max_hp` scaling & HP clamp, made leader succession synchronous, expanded `verify_campaign_save.gd`.
  - `19ebf54` & `b939303` — **Phase 1:** Added [spatial_index.gd](../../scripts/core/spatial_index.gd), [valley_navigation.gd](../../scripts/core/valley_navigation.gd), parameterized [world_layout.gd](../../scripts/core/world_layout.gd), added 3 visual & navigable river fords, staggered AI/tower/wildlife scans, added [verify_phase1_nav.gd](../../scripts/tools/verify_phase1_nav.gd) and [benchmark_simulation.gd](../../scripts/tools/benchmark_simulation.gd) (**−56.6% to −66.1% physics median speedup** on seed `17394`).
  - `d786b8e` — **Phase 2A:** Playable Opening Tutorial ([awakening_guide.gd](../../scripts/core/awakening_guide.gd) `get_objective_target()`, [tutorial_beacon.gd](../../scripts/core/tutorial_beacon.gd), HUD `[x]`/`[ ]` checklist & gold `Build`/`Colony` highlights, `BuildDrawer` `[RECOMMENDED]` auto-select, Valley Radar pulsing target ping, Step 4 constructed `SLEEPING_HUT`, [verify_opening_tutorial.gd](../../scripts/tools/verify_opening_tutorial.gd)).
  - `baeaf06` — **Phase 2B:** Baked `Work`, `Wounded`, `Attack`, `Hit`, and `Death` skeletal clips in [generate_tribesman_rig.py](../../tools/assets/generate_tribesman_rig.py) & [generate_crag_born.py](../../tools/assets/generate_crag_born.py), zero-swap animation & shader hit-flash in [skinned_tribesman_trial.gd](../../scripts/entities/skinned_tribesman_trial.gd) & [human_unit.gd](../../scripts/entities/human_unit.gd), promoted [crag_born_trial.gd](../../scripts/entities/crag_born_trial.gd) to **default-enabled** (`--procedural-roster` opt-out).
  - `9d83547` — **Docs Sync:** Updated `ROADMAP.md`, `FUTURE.md`, `AGENTS.md`, `README.md`, `OVERHAUL.md`, `tools/assets/README.md`.
  - `d6afedf` — **Slice 2C-1.** Promoted Goliath and Swift-Kin skinned Foragers and adult Spearmen.
  - `809c7e0` — **Slice 2C-2.** Promoted Reed Granary, Ridge Signal Tower, Slateback Boar, and Reedjaw. Added golden damage fixtures.
  - `9cc52ab` — **Slice 3A.** Added the expanded valley, classic-compatible v4 saves, and paired layout benchmarks.
  - `7d2742a` — **Slice 3B.** Added the World Map, waypoint projection, and updated controls.
  - `0ce07b5` — **Phase 4.** Added named rival leaders, approach negotiation, truces, tribute, and succession.
  - `abe0fe0` — **Phase 5.** Added crop cycles, animal husbandry, mounting, and `v4` crop, herd, and rider persistence.
  - `1c15eac` through `3f1706c` — Promoted the gate, Flintmask Scout, settlement buildings, and additional skinned wildlife. [Production batches](../../tools/assets/OVERHAUL.md#production-batches)
  - `5116026` and `c76cf55` — Added [six wildcard prototypes](../../tools/assets/examples/WILDCARD.md) and [eighteen standalone dinosaur models](../../tools/assets/examples/DINOSAURS.md) for asset review.
  - `328f7e8` — First-person POV, Phase 6 perks and tutorial polish, and Refactor Pass 2.
  - `ea441c1` — Phase 7 custom weapons and armor.
  - `95e1c00` — Phase 8 Stone Age SFX and dynamic music.
  - `0f6d6de` — Phase 9 Blood-Pit Trial Arena.
  - `2a24e60` — First-person and Phases 7–9 audit fixes and expanded Forward+ coverage.
  - `7cc148e` — Public source checkout documentation. Phase 10A follows in the local history below.
  - `4896e58`, `c4715b8`, `39f94ca`, `e7640d6`, `b31218a` — Phase 10A Rally, Colony jobs, command-zoom combat cues, River Fish Weir, and optional map fog, in order.
  - `b0f5c66` — Phase 10A documentation checkpoint and Guard Base trial handoff.
  - `bc8270b` — Windows x64 export preset and source revision for 10C-4 RC1.
  - `507f335` — Paced Save verifier, RC1 audit record, and game source revision for RC2.
  - `2b29ca4` — Tagged `pre-overhaul`. The overhaul branch starts here.
- **Overhaul history on `overhaul`** (local only):
  - `d30743d` — Amended overhaul plan and the asset brief.
  - `1f8ecbc` through `d24f98f` — Asset concepts, blockout round 1, the owner's picks, the draft asset contracts and the gameplay review of them. `f7a1319` merged them from `overhaul-assets-concepts`.
  - `a7183e5` and `24f9010` — O0 step 2 legacy baseline, and the Crag-Born role-change check updated to the Phase 7 gear rule.
  - `0de1b38` — O0 step 4 time harness and travel-time calculator.
  - `4be8afe` — O0 step 3 save version 5 and incompatible-save handling.
  - `e47d21b`, `3d3672b`, `4f73c81`, `45670c5`, `42c2da6` — Spike S1–S5 results and decisions.
  - `e21c3c3` and `f363c9e` — O0 step 6 binary size budget, its checker and the pre-commit hook.

---

## 2. Verified Baseline

### Current checkout

On `overhaul`, O0 step 2 reran every benchmark and verifier on the 760 m valley, and all passed after the Crag-Born check was updated. Step 3 passed Campaign Save (219 checks), Map Fog (84) and five other campaign suites on Forward+ Vulkan. Step 4 passed `verify_time_harness.gd`. The five spikes ran on their own branches and changed no game code. [Legacy baseline](PERFORMANCE_PRE_O11.md#o0-legacy-baseline) · [Step 3 and 4 checks](pre-v1/OVERHAUL_PLAN.md#o0--foundations-and-spikes)

The paragraphs below describe the pre-overhaul release checkout.

10C-4 RC2 qualified the local Godot 4.3 release template and passed the 1280×720 packaged smoke flow with clean logs. All eleven source audit cases have clean runs. The five affected cases passed cleanly at 1600×900 with 3D MSAA disabled, and their clean default-settings rerun remains open. The Campaign Save verifier passed all 210 checks at default resolution after spacing its fixtures across frames. [RC2 qualification](pre-v1/ROADMAP.md#10c-4-rc2-template-and-renderer-qualification) · [Earlier audit results](pre-v1/ROADMAP.md#10c-4-windows-release-candidate)

10C-3 promoted the four-stage Blood-Pit Arena. The strict GLB verifier and all 136 Arena Trials checks passed cleanly in Forward+ Vulkan. The Arena checks cover rotated placement, bout lighting, and a damaged ring that stays open to navigation after warm and cold load. Phase 1 Navigation and Crop Jobs also passed cleanly. The full Campaign Save suite passed 210 checks on Direct3D 12 and reproduced the known pipeline-cache warning and allocator teardown error. [10C-3 results and commands](pre-v1/ROADMAP.md#10c-3-blood-pit-arena)

10C-2 added the Antler Beacon and Obsidian Cache. The staged wildcard model suite and live landmark regression passed in Godot 4.3 Forward+ Vulkan. The live suite covers solid beacon footprints, the open crossing, cache access and reward, v4 validation, F9/F10, and Continue. Valley Assets, Expanded Valley, Phase 1 Navigation, Warband Rally, and River Fish Weir also passed. [10C-2 checks and reproduction](pre-v1/ROADMAP.md#10c-2-wildcard-landmarks)

10C-1 passed the staged dinosaur lineup, Valley Assets, Expanded Valley and Arena Trials suites in Godot 4.3 Forward+ Vulkan with clean logs. The 127 Arena checks include starting Tier V from the HUD, taking and dodging Sandjaw's bite, the projectile head volume, and temporary opponent cleanup. The expanded valley check covers Embercrest's live pounce and v4 reload. The full Campaign Save suite passed 210 checks on both drivers. On this AMD host, Vulkan reproduced the native buffer allocation errors, and Direct3D 12 reproduced the PSO-cache warning and allocator teardown error. [Commands and encounter details](pre-v1/ROADMAP.md#10c-1-dinosaur-encounters)

The retained 10B-2 source passed the default and procedural lineage suites, farming and mounts, first-person POV, and the focused camera-return and shadow review. Opening and settlement benchmarks completed on the uninstrumented source. [Matched results and commands](PERFORMANCE_PRE_O11.md#10b-2-distant-off-camera-pose-cadence)

On 23 November 2026 at `b31218a`, Godot 4.3 Forward+ Vulkan at 1280×720 completed the 600-tick off-camera battle control, `verify_phase1_nav.gd`, and `verify_expanded_valley.gd`. Each launch used separate temporary data and exited `0` with its completion marker and a clean engine log. [Control results and commands](PERFORMANCE_PRE_O11.md#phase-10b-starting-control)

The documented launcher also passed the large-interface Campaign UI suite at 1280×720 with a clean log and 16 captures. Both F6 and the HUD Guard button issued Guard Base to the same live warrior. [Verification commands](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

A fresh scratch import and the strict GLB gameplay rig verifier also passed with clean logs and three review captures. The asset staging workflow used the checked-in models. [Asset pipeline](../../tools/assets/README.md#stage-a-source-copy)

Phase 10A recorded a passing Rally suite, the crop job suite at both interface scales, 25 combat cue checks, 35 Fish Weir checks, and 66 map fog checks at each of 90% and 110% scale. See each slice for the exact commands, tested checkpoints, and captures. The latest full Save runs on this AMD host reached 209 passing assertions. Vulkan reported buffer allocation diagnostics, while Direct3D 12 exited `0` with an allocator teardown diagnostic and a pipeline-cache warning. The 1920×810 fog capture and assertions also passed, with Vulkan allocation diagnostics during reload. Use the clean 1280×720 focused gates for day-to-day changes and track native diagnostics when assessing release readiness. [Phase 10A verification](pre-v1/ROADMAP.md#slice-10a--gameplay--world-map-follow-ups)

### Earlier suite coverage

The eleven-case follow-up audit at `2a24e60` passed on Intel UHD 620 with isolated campaign data and clean Forward+ logs. The table also records suites from earlier slices. [Audit results and commands](pre-v1/ROADMAP.md#first-person-and-phases-79-audit)

| Suite | Scope Verified |
| :--- | :--- |
| [verify_arena_trials.gd](../../scripts/tools/verify_arena_trials.gd) | Arena build gating and stages, Chieftain's Trial and Exhibition, Watchtower and save isolation, knockout and recovery, loot, forfeit and reload (112 audit checks). |
| [verify_equipment_system.gd](../../scripts/tools/verify_equipment_system.gd) | Crafting Pit, equip/refund math and stats, bow projectiles, imported gear, first-person viewmodel, loadout UI and warm/cold reload (144 default rig and 137 procedural audit checks). |
| [verify_audio_system.gd](../../scripts/tools/verify_audio_system.gd) | Master/Music/SFX buses, persisted sliders, pooled audio, music states, shutdown, and mount restore (93 audit checks). |
| [verify_first_person_pov.gd](../../scripts/tools/verify_first_person_pov.gd) | First-person controls, camera-aligned combat/inspection, HUD blocking, body shadows, succession, and mounted warm/cold loads (`EXIT_CODE:0`). |
| [verify_perks_leveling.gd](../../scripts/tools/verify_perks_leveling.gd) | Tribal Lv.1–12 XP curve, `K` `PerksDrawer`, Masonry/Might/Kinship perks, building unlock gating, Nomad Villager hiring, Rank VI+ Barracks training, combat XP & stockpile auto-equip, rival auto-perks, and save/load persistence (`EXIT_CODE:0`). |
| [verify_campaign_ui.gd](../../scripts/tools/verify_campaign_ui.gd) | Title and Awakening, input focus, panel layout, Diplomacy, crafting, inspector, pause, conquest and Quit (136 audit checks at both `1280×720` and `1600×900` with `--large-ui`). Earlier wide-window tests covered `1920×810 --large-ui`. |
| [verify_campaign_save.gd](../../scripts/tools/verify_campaign_save.gd) | Legacy and v4 saves, corrupt/mismatched-leader rejection, signal order, combat formulas, and all Phase 0A/0B/0C regression suites (`EXIT_CODE:0`). |
| [verify_crown_ridges.gd](../../scripts/tools/verify_crown_ridges.gd) | Authored settlements, terrain, ford and colony routes, map input, and v5 warm restore. |
| [verify_diplomacy_leaders.gd](../../scripts/tools/verify_diplomacy_leaders.gd) | Named leaders, approach negotiation, raid and attack truce guards, tribute, successor identity, and pending-conquest reload. |
| [verify_farming_taming.gd](../../scripts/tools/verify_farming_taming.gd) | Crop work and hauling, taming success and failure, pen travel, feeding, breeding, surplus harvest, and movement, dismounting, and save recovery for all three mounts. Runs with the default leader, `--skinned-tribesman-trial`, or `--procedural-roster`. |
| [verify_phase1_nav.gd](../../scripts/tools/verify_phase1_nav.gd) | SpatialIndex parity across spawn/move/convert/death/rubble/save-load; palisade detour & rubble reopening; river ford crossing (`38/38`). |
| [benchmark_campaign_frames.gd](../../scripts/tools/benchmark_campaign_frames.gd) | Rendered frame intervals and fixed-step simulation timings for seed `17394` across `opening`, `settlement`, `battle-on`, and `battle-off` (`CAMPAIGN FRAME BENCHMARK COMPLETE`). |
| [benchmark_simulation.gd](../../scripts/tools/benchmark_simulation.gd) | Seed `17394` physics median: Opening `23.943 ms`, Developed `45.300 ms`, Raid `41.956 ms` (down from `61.872 / 104.408 / 123.930 ms`). |
| [verify_glb_assets.gd](../../scripts/tools/verify_glb_assets.gd) (`--require-gameplay-rig`) | Building 4-stage + collider contracts; `tribesman_base.glb` 17-bone rig + `Idle`/`Walk`/`Work`/`Wounded`/`Attack`/`Hit`/`Death`. |
| [verify_crag_born.gd](../../scripts/tools/verify_crag_born.gd) | Default promoted Crag-Born roster + zero-swap action/hit/death playback, `--check-default-roster`, and `--procedural-roster` opt-out. |
| [verify_skinned_lineages.gd](../../scripts/tools/verify_skinned_lineages.gd) | Seven six-body lineups, shared bones and clips, gear fit, combat, child growth, nomad capture and enlightenment, save/load, and roster opt-out. |
| [verify_valley_assets.gd](../../scripts/tools/verify_valley_assets.gd) | Four scenery GLBs, wildlife attack and hit volumes, Slateback armor, and four-stage Granary and Tower builds with collider and rubble checks. |

---

## 3. Completed Execution Queue

All gameplay slices through Phase 10A and Codebase Refactor Pass 2 are complete. The asset rollout promoted Standing-Stone Gate in Batch 8 after traversal verification. [Roadmap](pre-v1/ROADMAP.md) · [Engineering conventions](../../AGENTS.md)

Batches 1–14 delivered seven six-body lineups, fourteen kits, Flintmask Scout, fourteen buildings, and eight imported wildlife models. Batch 15 delivered six review GLBs. Gameplay slice 10A-4 promoted the River Fish Weir to the fifteenth imported building. [Production batches](../../tools/assets/OVERHAUL.md#production-batches) · [Wildcard review](../../tools/assets/examples/WILDCARD.md)

### Track A — Slice 2C: Pass 3–5 Expansion Assets & Damage Review
Reference: [tools/assets/OVERHAUL.md](../../tools/assets/OVERHAUL.md) · [tools/assets/CATALOG.md](../../tools/assets/CATALOG.md) · [tools/assets/README.md](../../tools/assets/README.md)
1. **Slice 2C-1 completed.** Goliath and Swift-Kin share the 17-bone Crag-Born rig and gear kits for Foragers and adult Spearmen. [Runtime loader](../../scripts/entities/crag_born_trial.gd) · [Generation and review](../../tools/assets/README.md#goliath-and-swift-kin)
2. **Slice 2C-2 completed.** Reed Granary, Ridge Signal Tower, Reedjaw, and Slateback Boar are live. Golden damage fixtures passed before the Slateback armor rule was enabled. Standing-Stone Gate passed navigation traversal in the later asset rollout. [Generation and verification](../../tools/assets/README.md#reed-granary-ridge-signal-tower-and-new-wildlife)

### Track B — Phase 3: Larger `760×760 m` Valley & Full-Screen World Map
Reference: [docs/FUTURE.md](pre-v1/FUTURE.md#larger-valley-and-accessible-world-map)
1. **Slice 3A completed.** `WorldLayout` now defines `valley_classic_380` and `valley_expanded_760`. New Game uses the expanded layout, and `v4` stores the selected layout ID. `v1` through `v3` load as classic. Compare benchmarks with `--expanded-valley`. [Layout data](../../scripts/core/world_layout.gd) · [Benchmark commands](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)
2. **Slice 3B completed.** `M` and Valley Radar open the World Map, with pan, zoom, landmarks, and waypoint placement. `Tab` remains Tribal Command. [Map overlay](../../scripts/ui/world_map_overlay.gd) · [Phase 3 baseline](PERFORMANCE_PRE_O11.md#o0-legacy-baseline)

### Track C — Phase 4: Tribal Leaders, Diplomacy & Conquest Integration
Reference: [docs/FUTURE.md](pre-v1/FUTURE.md#tribal-leaders-and-diplomacy)
Completed. Each settled tribe has a live nameplate and title. `E` opens negotiation with the approached representative. Truces bar renewed combat through two day changes. Conquest can create a tributary with its own leader and daily delivery. Third-party leader deaths can trigger succession, and pending conquest choices take priority on reload. [Campaign rules](../../scripts/core/game_state.gd) · [Diplomacy verifier](../../scripts/tools/verify_diplomacy_leaders.gd)

### Track D — Phase 5: Taming, Crop Farming, Husbandry & Mounts
Reference: [docs/FUTURE.md](pre-v1/FUTURE.md#taming-farming-and-mounts)

Completed. Farmers use `CROP_FIELD` to plant, tend, harvest, and haul food. `ANIMAL_PEN` shelters tamed Deer, Tusked Boars, and Woolly Mammoths, feeds them from the stockpile, and supports breeding and surplus harvest. `E` handles taming, mounting trained adults at species-specific speeds, and dismounting. Saves restore crops, ownership, herd and training state, and a mounted player leader. [Shared rules](../../scripts/core/farming_rules.gd) · [Farming verifier](../../scripts/tools/verify_farming_taming.gd)

Forward+ verification measured 7.17 m/s for the Woolly Mammoth, 8.23 m/s for the Tusked Boar, and 9.85 m/s for the Deer with a Crag-Born leader. The default, trial, and procedural runs each exercised the `E` interaction, `W` movement, in-session load, and Continue from the title screen. [Regression commands](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell)

### Track E — Phase 6: Tribal Level, Perks & Skills System & Tutorial Polish
Reference: [docs/FUTURE.md](pre-v1/FUTURE.md#tribal-leveling-perks-and-skills) · [Perk rules](../../scripts/core/perk_system.gd) · [Perks drawer](../../scripts/ui/drawers/perks_drawer.gd)

Completed. Tribes advance from Level 1 to 12 (`80 + (lvl - 1) * 55` XP per level) via economy, building, hunting, taming, combat, tech-tier, and alliance actions, earning Skill Points spent across three branches (*Masonry & Settlement*, *Chieftain & Lineage Might*, *Kinship & Warband Mastery* — 12 perks). Perks gate advanced buildings in `BuildDrawer` and rival AI (while direct `PlayerController.enter_build_mode()` remains bypassable by low-level tests), unlock `Hire Nomad Villager` in `ColonyDrawer`, raise Barracks training above Rank V up to Rank VIII, grant combat Training XP and stockpile auto-equip, and scale settled rival tribes via personality priority tables. At Lv.1 with 0 perks, all multipliers are `1.0` so legacy saves and tests remain invariant. Opening tutorial polish adds the 3D directional ground pointer (`_leader_pointer`), `[LMB] Place Here` build-mode proximity prompt, and `BuildDrawer` / `ColonyDrawer` in-drawer action highlights. [Perks verifier](../../scripts/tools/verify_perks_leveling.gd) · [Tutorial verifier](../../scripts/tools/verify_opening_tutorial.gd)

### Track F — Codebase Refactor Pass 2 (`UnitCombatAI`, `DiplomacyConquestRules`, `HUDPanels`)
Reference: [docs/REFACTOR.md](pre-v1/REFACTOR_NOV_2026.md#second-extraction-pass-22-november-2026)

Completed. Extracted combat and faction-AI routines from `human_unit.gd` into [unit_combat_ai.gd](../../scripts/entities/unit_combat_ai.gd), diplomacy/tribute/rebel/succession/conquest/victory rules from `game_state.gd` into [diplomacy_conquest_rules.gd](../../scripts/core/diplomacy_conquest_rules.gd), and HUD panel builders/live refreshers from `hud_controller.gd` into [hud_panels.gd](../../scripts/ui/hud_panels.gd). All three are preloaded static-function helpers without `class_name`, with thin forwarding wrappers and preserved properties/signals on the owning classes so existing callers and test suites run unchanged.

### Track G — Phase 7: Custom Weapons & Armor System
Reference: [Roadmap](pre-v1/ROADMAP.md#phases-79-and-verification-gates) · [Equipment verifier](../../scripts/tools/verify_equipment_system.gd)

Completed. Added `GameData.WEAPON_DEFS` (`GREAT_SPEAR`, `STONE_SPEAR`, `FLINT_DIRK`, `HUNTING_BOW`, `WAR_CLUB`, `BARBED_JAVELIN`, `OBSIDIAN_CLEAVER`) and `ARMOR_DEFS` (`HIDE_TUNIC`, `BONE_GUARD`, `PELT_MANTLE`, `OBSIDIAN_PLATE`), expanded `CRAFT_RECIPES`, wired `HumanUnit.equip_loadout()` / `GameState.equip_unit_weapon()` / `equip_unit_armor()` / `UnitStats` / `CampaignSave`, added live 3rd-person & 1st-person gear swaps (`CragBornTrial`, `HumanMeshBuilder`, `FirstPersonViewmodel`), `PlayerController` weapon-driven attacks, and `ColonyDrawer` + `UnitInspector` loadout UI.

### Track H — Phase 8: Stone Age SFX & Dynamic Music
Reference: [Roadmap](pre-v1/ROADMAP.md#phases-79-and-verification-gates) · [Audio verifier](../../scripts/tools/verify_audio_system.gd)

Completed. Added [generate_stone_age_audio.py](../../tools/audio/generate_stone_age_audio.py) generating Stone Age foley & music loops in `assets/audio/`, pooled `SoundManager` autoload ([sound_manager.gd](../../scripts/core/sound_manager.gd)) with `Master`/`Music`/`SFX` buses, 16 throttled SFX cues, and adaptive `TITLE`/`PEACE_DAY`/`NIGHT`/`COMBAT`/`ARENA` music transitions, `Preferences` & `SettingsScreen` Audio sliders, and gameplay audio hooks.

### Track I — Phase 9: Blood-Pit Trial Arena
Reference: [Roadmap](pre-v1/ROADMAP.md#phases-79-and-verification-gates) · [Arena verifier](../../scripts/tools/verify_arena_trials.gd)

Completed. Added `ARENA_PIT` (`Lv.3` + `BARRACKS_DRILLMASTERS` Rank 1 in `BuildDrawer`, 4 visual stages, walkable interior, pulsing braziers), [arena_rules.gd](../../scripts/core/arena_rules.gd) 5-tier bout system (`CHIEFTAIN` in 1st/3rd-person POV & `EXHIBITION` with `Spectate Ring`), `[E]` Arena tab opening, strict bout isolation from Watchtowers/outside units/mid-bout saves, non-lethal KO & `1.75x` `SHAMAN_SHACK`/`CAMPFIRE` convalescence (`arena_recovery_remaining`), `is_arena_champion` (`+15` HP, `1.10x` DMG), Plan 1 gear drops, and `ColonyDrawer` + `UnitInspector` Arena controls/badges.

### Campaign performance review

Imported human rigs skip hidden procedural poses, Guard Base reuses camp-centered target scans, and Peace invalidates cached hostiles. Lighting submits its palette on phase transitions and uses a smaller sky radiance map. The stress runs improved while remaining above the 16.7 ms rendered-frame budget. Draw and shadow passes, crowded movement, and worker job allocation are the next measured areas. [Results and reproduction](../PERFORMANCE.md) · [Performance plan and handover](pre-v1/PERFORMANCE_HANDOVER.md) · [Ranked gameplay and asset proposals](pre-v1/FUTURE.md#ranked-gameplay-and-asset-proposals)

---

## 4. Next Execution Queue: Phase 10 (Slices 10A–10C)

**Closed.** The overhaul plan is now the execution queue. This section records how Phase 10 ended. [Resume development](#resume-development)

Full scope, owned files, acceptance criteria, and verification gates live in [docs/ROADMAP.md](pre-v1/ROADMAP.md#phase-10-next-execution-queue-slices-10a10c), [docs/FUTURE.md](pre-v1/FUTURE.md#phase-10a-gameplay--world-map-follow-ups), and [docs/PERFORMANCE_HANDOVER.md](pre-v1/PERFORMANCE_HANDOVER.md).

Phase 10A, the Phase 10B trials, and the Phase 10C asset promotions are complete. The Windows candidate exists. The 10C-4 sign-off still requires a clean release gate. [Phase 10C](pre-v1/ROADMAP.md#slice-10c--staged-3d-assets--release-packaging)

| Track | Slice | Summary | Primary Spec |
| :--- | :--- | :--- | :--- |
| **10A** | `10A-1` | **Completed.** **Rally Squad** on the World Map assigns Hold destinations and a temporary regroup window. Live traversal, truce, replacement, and save/load checks passed. | [Roadmap](pre-v1/ROADMAP.md#slice-10a--gameplay--world-map-follow-ups) · [Rally verifier](../../scripts/tools/verify_warband_rally.gd) |
| **10A** | `10A-2` | **Completed.** Fields & Herds shows assignments and blocked approaches. Workforce shows current jobs, waits, and cargo. Farmers take expiring claims, and Food in transit survives reload. | [Roadmap](pre-v1/ROADMAP.md#slice-10a--gameplay--world-map-follow-ups) · [Crop job verifier](../../scripts/tools/verify_farming_taming.gd) |
| **10A** | `10A-3` | **Completed.** Bows and javelins have distinct release streaks. Landed heavy strikes show a ground ring. The cues are audible at command zoom. | [Roadmap](pre-v1/ROADMAP.md#slice-10a--gameplay--world-map-follow-ups) · [Battle frame comparison](PERFORMANCE_PRE_O11.md#command-zoom-combat-cues) |
| **10A** | `10A-4` | **Completed.** Place the weir across either riverbank with ford clearance. Builders and Foragers work from dry ground. Food hauls and weir damage survive reload. | [Roadmap](pre-v1/ROADMAP.md#slice-10a--gameplay--world-map-follow-ups) · [Weir verifier](../../scripts/tools/verify_river_fish_weir.gd) |
| **10A** | `10A-5` | **Completed.** Optional scouting shroud covers the World Map and Valley Radar. Awakening and Pause Settings control it. Discoveries persist across quick load and Continue. | [Roadmap](pre-v1/ROADMAP.md#slice-10a--gameplay--world-map-follow-ups) · [Fog verifier](../../scripts/tools/verify_map_fog.gd) |
| **10B** | `10B-1` | **Rolled back.** The lateral approach reduced failed requests and passed the focused gameplay checks. Native movement and scene tick gains failed to repeat. | [Matched results](PERFORMANCE_PRE_O11.md#10b-1-lateral-guard-base-approach) |
| **10B** | `10B-2` | **Retained.** Distant off-camera `AnimationPlayer` pose cadence trial. Native pose sampling and off-camera frame gains repeated. On-camera frame timing was mixed. The focused playback, visual, and roster checks passed. | [Matched results](PERFORMANCE_PRE_O11.md#10b-2-distant-off-camera-pose-cadence) |
| **10B** | `10B-3` | **Kept stock.** Both variants missed the off-camera frame-time gate. The 75 m cap removed a visible distant shadow. Two cascades showed detached, blocky silhouettes during camera movement. | [Matched results](PERFORMANCE_PRE_O11.md#10b-3-directional-shadow-distance-and-cascades) |
| **10B** | `10B-4` | **Retained.** The largest active group fell from 30 workers to seven, and deliveries rose from 10 to 35 Wood and from 0 to 12.5 Food. | [Matched results](PERFORMANCE_PRE_O11.md#10b-4-settlement-gatherer-target-allocation) |
| **10C** | `10C-1` | **Completed.** Embercrest Velociraptor hunts in the expanded valley and Sandjaw Tyrannosaurus is the Tier V Arena opponent. | [Decision and verification](pre-v1/ROADMAP.md#10c-1-dinosaur-encounters) |
| **10C** | `10C-2` | **Completed.** Antler Beacons mark a ford and the Obsidian Cache grants a one-time reward of 16 Flint on the northwestern cave approach. | [Decision and verification](pre-v1/ROADMAP.md#10c-2-wildcard-landmarks) |
| **10C** | `10C-3` | **Completed.** Use the imported four-stage Arena, mounted brazier effects, and open navigation through the ring after reload. | [Decision and verification](pre-v1/ROADMAP.md#10c-3-blood-pit-arena) |
| **10C** | `10C-4` | **RC2 smoke passed.** The local template cleared skeleton teardown. Five clean 1600×900 reruns at default graphics settings remain open. | [RC2 and release gate](pre-v1/ROADMAP.md#10c-4-rc2-template-and-renderer-qualification) |

---

## 5. Non-Negotiable Engineering & Verification Rules

1. **Godot 4.3 strictness ([AGENTS.md](../../AGENTS.md)):**
   - Never add `class_name` to preloaded helper modules (`SpatialIndex`, `ValleyNavigation`, `TutorialBeacon`, `AwakeningGuide`, `PerkSystem`, `ArenaRules`, `DiplomacyConquestRules`, `UnitStats`, `UnitAIRoutines`, `UnitCombatAI`, `BlessingEffects`, `HUDPanels`, etc.).
   - Never use `:=` on untyped `Dictionary`/`Array` indexing or `node.get("prop")` (`Variant`); always annotate explicit types.
   - Never call `bool(null)` — use `== true` or `!= null`.
   - Always call `container.remove_child(c)` before `c.queue_free()` when replacing container children.
2. **SpatialIndex & ValleyNavigation invariants:**
   - Every living `HumanUnit`, `WildlifeEntity`, and `BuildingEntity` registers in `setup()` and unregisters on death/rubble/`_exit_tree()`.
   - Direct test teleports (`unit.global_position = ...`) must call `GameState.spatial_index.update_unit(unit)` before immediate same-frame spatial queries.
   - Every constructed solid building registers in `valley_nav` and clears on Stage 3 rubble or `_exit_tree()`.
3. **Verification gates:**
   - Always run Godot Forward+ probes with a **fresh isolated temp directory** for `$env:APPDATA` and `$env:CHRIST_FALLOW_QA_APPDATA` (never pollute real user `APPDATA` or write temp files into the repo).
   - Never run multiple Forward+ Godot instances simultaneously on Intel UHD 620 (run sequentially to prevent GPU timeouts/flakes).
   - After modifying any `.glb` or Blender script, run `& $godot --headless --editor --path (Get-Location).Path --import` before running Forward+ checks.
   - Run the applicable [roadmap verification commands](pre-v1/ROADMAP.md#verification-gate-commands-windows-powershell). Require exit `0`, explicit pass or completion markers, and zero script, parse or shader errors. Record renderer or teardown diagnostics with the applicable host, driver, and case.
4. **Documentation sync:**
   - Keep `docs/ROADMAP.md`, `docs/FUTURE.md`, `AGENTS.md`, `README.md`, `tools/assets/OVERHAUL.md`, and `tools/assets/CATALOG.md` updated in the same commit as the slice they describe, and verify `0` broken local links or `#heading` anchors.
