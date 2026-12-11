# Job 16 review: 6R route and winter (R1 and R2)

> **Status (11 Dec 2026):** built on branch `job16` from `63abf51`, committed locally, not pushed. The owner is away, so every call below is a provisional pick for [playtest Session 9](../PLAYTESTS.md#9-the-overworld-redo-6r). The [audit matrix](../design/6R_AUDIT_MATRIX.md) verdicts were treated as recommendations.

R1 makes one route, camp 0 to the Earthroot ridge on `home_ridge_main`, read differently in each of the four seasons. R2 moves the two winter encounters onto snow beside a road, at the same spot every winter. Every change is a material, shader or placement change. There are no new GLBs, and the save format is unchanged.

## What changed, per matrix finding

| Finding (matrix) | Call | What changed |
|---|---|---|
| 1. Splitstone and Embercrest have no snow | **Keep them bare** | Both stay snow-free. Phase 6 review item 2 asks for bare winter ground in both, and `verify_audio_system` still checks their centres for stone and dirt footfalls. Their winter now reads through the cooler haze and the seasonal ground only where green ground exists. |
| 2. The Earthroot ridge never reaches the snowline | **Lower the snowline on the highlands** | The snow mask's green channel now carries a per-region snowline drop (`OverhaulTerrainAppearance.SNOWLINE_DROP_M`): 130 m on the highlands, 0 m on Crown Peaks. Earthroot snow starts at 250 m and is full at 365 m, so the last 450 m of `home_ridge_main` and the ridge camp (372 m) are white in winter. The shader and `snow_coverage_at()` read the same mask, so footfalls follow the drawn snow. |
| 3. Crown Peaks snow never meets a region border | Unchanged | The Peaks snowline stays at 380 to 495 m. The point 400 to 500 m from the Peaks centre that `verify_audio_system` checks stays bare. |
| 4. The mammoth stands on bare ground 56 m from the ridge outpost | **Move it onto snow beside the road** | `WorldSpawners.winter_encounter_ground()` walks the region's stretch of its road from the highest point down. It takes the first spot 12 to 36 m off the road that is gentle, dry, clear of dressing, at least 120 m from any outpost or camp and on visible snow (coverage 0.75 or more). The mammoth now waits about 36 m off `home_ridge_main` at about 360 m, below the ridge camp. |
| 5. The rhino spawns on a 40° slope inside a boulder | **Same rule on `forest_ridge_rim`** | The rhino now waits about 18 m off the road near its Crown Peaks high point (about 485 m), on full snow. Gentle means the ground within 4 m varies by at most 1.05 m (about 15°), and the 4.5 m footprint check refuses boulders, trees and props. |
| 6. Broadleaf dressing trees stay green in autumn and winter | **Recolour by material** | `RegionalDressing` duplicates the broadleaf and green ground-cover materials (22 on seed 17394) and recolours them per season (`SEASON_LEAVES`, `SEASON_HUES`). Spring is a fresher green, summer is the shipped art, autumn turns oak, alder and canopy leaves russet and amber with straw grass, and winter keeps dull brown dead leaves. Per the owner's art rules, nothing pale goes on the boughs. Pines, yews and berry bushes keep their existing seasonal art swaps. |
| 6b. The green valley has no winter of its own | **Seasonal ground and rime** | The terrain shader gains `season_ground` and `season_rime`. On green, walkable ground only, autumn warms and slightly desaturates the grass, and winter desaturates it further and adds patchy grey rime. Rime is a colour, not snow, so footfalls stay grass. |
| 7. Winter on Crown Peaks is a whiteout | **More contrast** | Winter snow is cooler and darker (0.57 to 0.85 grey-blue), with stronger grit and coarse variation. Rock shows only past the 40° walking limit, so every walkable cell keeps the shared coverage. In winter, the haze over the snow biomes switches to a darker blue-grey (`WINTER_SNOW_HAZE`), so the ground, the haze and the sky separate. |
| Footsteps: keep | **Kept** | `terrain_footsteps.gd` is unchanged. Precedence is still wood, shallows, winter snow, mud, dirt, stone, grass, and snow still uses the shared `snow_coverage_at()` (Phase 6 item 2). The after audit logs snow only on the snowfield, the ridge end and both winter spots. |
| Ambience question: spring birds and summer insects in the snow | **Winter bed only on Crown Peaks** | `RegionalAmbience.WINTER_ONLY_REGIONS = ["peaks"]`. In Crown Peaks the seasonal bed plays only in winter, so the birds and insects fall silent there. The region bed is unchanged. |
| Winter mammoth and rhino: scale and readability | Unchanged | The mammoth keeps the single 1.2× `promote_rare_alpha` scale, and `winter_encounter_year` is unchanged. On the white ground the dark mammoth and the brown rhino read clearly in both views. |

## Departures

- **Earthroot rather than a wider snow biome.** The matrix offered a lower snowline, a wider biome (ridge, and perhaps canyon tops) or a valley frost layer. The ridge already had the snow biome, so a per-region drop was the smallest change that puts snow on the route. Canyon tops stay bare because Phase 6 item 2 requires it.
- **The Crown Peaks ambience gate is by region, not height.** Low Crown Peaks valleys also lose the spring birds. A height gate would need a new per-frame elevation lookup in the mixer, so the region gate is the provisional pick.
- **The winter spot search replaced the outpost anchor.** `Seasonal._seasonal_anchor(..., 56)` remains as the last fallback if a road has no gentle spot. On seed 17394 both animals find snowy spots on the first pass.
- **Verifier changes.** These add checks; no existing expectation was loosened.
  - `verify_living_wilderness` adds the R2 spot checks (repeatable, in region, on snow, within 40 m of the road, clear of dressing, restored near the spot) and the R1 calendar checks (ground, rime, snow, dressing season, oak colours, ridge-end snow).
  - `verify_audio_system` adds the Crown Peaks seasonal-bed check.
  - `verify_campaign_save`'s winter restore check now also requires the winter ground and the winter dressing after warm and cold loads.
- **The audit tool.** `capture_overworld_audit.gd` gained `--stations-file=<stations.json>`, which replays an earlier run's poses so before and after frames match. Runs now also write `stations.json`. Stations whose planned pose moved more than 3 m are added again as `<id>-moved`. Because Earthroot now has a snowline, the after run also plans two new stations, `snow-line-earthroot` and `snowfield-line-earthroot`. The winter stations follow the animals, so they are not pinned.

## Frame times

Before is `63abf51` in a frozen copy of the project. After is this branch, with the same seed and the same stations replayed from the before run's `stations.json`. Both were measured at 1600×900, Forward+ Vulkan and V-Sync off, on the AMD integrated GPU while another job's suites shared the machine. Each figure is the median of the per-capture medians, over both views and all four seasons, across two runs per side.

| Station | Before median (ms) | After median (ms) | Change | Before worst p95 | After worst p95 |
| --- | --- | --- | --- | --- | --- |
| settlement-camp0 | 23.1 | 22.7 | -2% | 35.6 | 33.7 |
| gather-tree-rock | 21.4 | 21.0 | -2% | 31.3 | 33.4 |
| snow-line-crown-peaks | 20.1 | 19.2 | -4% | 29.5 | 32.6 |
| snowfield-line-crown-peaks | 17.2 | 16.6 | -4% | 24.6 | 24.8 |
| bare-splitstone | 20.1 | 18.6 | -7% | 31.8 | 28.9 |
| bare-embercrest | 20.3 | 19.6 | -4% | 29.8 | 29.1 |
| route-camp-road | 19.4 | 19.7 | +1% | 29.3 | 28.1 |
| route-region-change | 18.2 | 18.1 | -1% | 24.8 | 25.8 |
| route-ridge-end | 18.8 | 18.3 | -2% | 57.8 | 61.1 |
| winter-winter-mammoth-alpha | 21.0 | 19.3 | -8% | 33.8 | 26.1 |
| winter-woolly-rhinoceros | 21.2 | 18.7 | -12% | 30.1 | 28.3 |
| flyer-fit | 20.9 | 21.2 | +2% | 31.6 | 32.4 |
| snow-line-earthroot | - | 19.1 |  | - | 31.2 |
| snowfield-line-earthroot | - | 18.8 |  | - | 67.2 |
| all captures | 19.3 | 19.1 | -1% | | |

Across all captures the median moved from 19.3 ms to 19.1 ms (−1%), which is within noise. No station rose by more than 2%. The winter stations are quicker after the change, probably because the new spots are open snow and the old ones were against boulders and dressing. The ridge end's worst p95 (57.8 ms before, 61.1 ms after) and the new Earthroot snowfield's 67.2 ms are single streaming spikes right after the teleport. Their medians are 18.3 ms and 18.8 ms.

## Verification

All cases ran through `run-case.ps1` with `-QuitFrames 60000`. Pass means exit 0, the pass marker, and no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines in `console.log` or `stderr.log`, apart from the noted baseline exceptions.

| Case | Suite | Exit | Pass marker |
|---|---|---|---|
| `j16-lw1` | `verify_living_wilderness` | 1 | The first run found no snowy spot for the rhino within 0.85 m of rise. The rule was relaxed to 1.05 m within 4 m (about 15°) and two 12 m offsets were added. |
| `j16-lw2` | `verify_living_wilderness` | 0 | `ALL 56 LIVING WILDERNESS CHECKS PASSED`. It covers the R2 spot checks, the R1 calendar checks, the winter warm and cold restore, and no duplicates the next winter. |
| `j16-audio1` | `verify_audio_system` | 1 | 298 of 300. Two failures: the known `KEY_F triggers javelin_throw SFX` baseline exception, and "A seated Boar schedules its first idle cue", which passed on the rerun. |
| `j16-audio2` | `verify_audio_system` | 1 | 299 of 300. The only failure is the known `KEY_F triggers javelin_throw SFX` baseline exception ([VERIFICATION.md](../VERIFICATION.md)). "Crown Peaks keeps only the winter seasonal bed" passes, and the Splitstone and Embercrest bare-ground checks pass. |
| `j16-terrain1` | `verify_overhaul_terrain` | 0 | `CROWN RIDGES FORWARD+ TERRAIN PASSED` |
| `j16-save1` | `verify_campaign_save` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED (410 checks)`. Warm and cold restore now also require the winter ground and dressing. |
| `j16-world2` | `verify_world_systems` | 0 | `O7 WORLD SYSTEMS VERIFICATION PASSED (277 checks)`. Run `j16-world1` was killed from outside before its first check: the Godot process and the queue both vanished at the same moment. It was rerun. |
| `j16-fest1` | `verify_seasonal_festivals` | 0 | `SEASONAL FESTIVALS VERIFICATION PASSED (100 checks)` |
| `j16-long1` | `verify_long_campaign` | 0 | `ALL 23 LONG CAMPAIGN SOAK CHECKS PASSED` |
| `j16-valley1` | `verify_valley_assets` | 0 | `VALLEY ASSETS PASSED (153 checks)` |
| `j16-glb1` | `verify_glb_assets --require-gameplay-rig` | 0 | `ASSET VERIFICATION PASSED (719 checks, gameplay rig contract)` |
| `j16-bands1` | `verify_wild_bands` | 0 | `WILD BANDS VERIFICATION PASSED (87 checks)` |
| `j16-oc1` | `verify_opening_cavern` | 0 | `OPENING CAVERN VERIFICATION PASSED (293 checks)` |
| `j16-solid1` | `verify_solid_props` (it reads `RegionalDressing`) | 0 | `SOLID PROPS VERIFICATION PASSED (51 checks)` |
| `j16-o10-1` | `verify_o10_crossings` (it reads `RegionalDressing`) | 0 | `O10 CROSSINGS PASS \| 50 checks \| 0 failures` |
| `j16-before1`, `j16-before2` (base `63abf51`) | `capture_overworld_audit --capture-review` | 0 | 78 captures each. Both runs log the exit-time `projectile_impact.gd:66` script error on unchanged code. |
| `j16-after1`, `j16-after2` | `capture_overworld_audit --capture-review --stations-file=<j16-before1 stations.json>` | 0 | 94 captures each: the 78 pinned captures plus 16 from the two new Earthroot snowline stations. `j16-after2` logs the same exit-time `projectile_impact.gd` line as the base runs. |

The two scratch probes (`j16-probe1`, `j16-probe2`) measured route elevations, slopes and snow cover, and the candidate rhino spots. No new GLBs were made, so `verify_settlement_triangles.py` had nothing to check.

## Captures

These are in the worktree's `scratch/j16/` and are not committed.

- `sheets/sheet-<station>.png`: 14 before/after sheets, from `before2` and `after2`. Each has rows for spring, summer, autumn and winter, and columns for before third person, before first person, after third person and after first person. The Chieftain in each third-person frame is the gameplay-scale tribesman.
- `before1/`, `before2/`, `after1/`, `after2/`: the raw captures, `audit_log.csv` (footstep, ambience and frame times per capture), `stations.json` and `matrix_evidence.md`.
- `frames.md`: the frame table above.

## Open issues

- The mammoth's spot is about 130 m from the rival ridge camp. Nothing in the gates shows the ridge colony engaging it, but a long campaign could. Watch for this in Session 9.
- `snow_coverage_at()` counts 0.5 coverage as snow for footfalls, while the drawn snow fades in between 0.5 and 0.75. A strip about 16 m wide at each snowline therefore sounds like snow but looks faint. This is the existing Phase 6 contract and is unchanged.
- `capture_overworld_audit` sometimes logs an exit-time `projectile_impact.gd:66` `_remove` script error, a teardown after a thrown spear. It appears in both runs on clean `63abf51` and in `j16-after2`, so it is not caused by this job. The gate suites are clean.
