# Job 17 review: 6R settlement and mount sample (R3)

**Date:** 11 Dec 2026 · **Branch:** `job17` · **Base:** `f8850b5` · **Spec:** [GATHERING_AND_6R.md, R3](../design/GATHERING_AND_6R.md) · **Matrix:** [6R audit matrix](../design/6R_AUDIT_MATRIX.md)

R3 is a sample, not a scale-out. It fixes one settlement and one ground mount, checks flyer fit and role-gear layering close up, and writes down the recipe R4 (Job 18) repeats. The owner is away, so the sample is a **provisional pick** for playtest Session 9 ([PLAYTESTS.md](../PLAYTESTS.md#provisional-picks-to-confirm)).

- **Settlement:** camp 0's working settlement on the R0 audit seed (17394): Campfire, Storage Mound, Forager Lodge, Crafting Pit, two Sleeping Huts and a Crop Field.
- **Ground mount:** the Deer, the audit's route mount, with `saddle_deer`.
- **Flyer fit:** the Azhdarchid and the Teratorn, with `saddle_flyer` (unchanged).

## What the close sample found

1. **Dressing sat where workers stop.** Workers drop off within 3.2 m of the Campfire, Storage Mound and Lodge centres, from any side. The crafter stops 3.0 m from the Crafting Pit, and trainees 3.4 m from the Training Hall (`unit_ai_routines.gd`). The Campfire's six hearth seats sit on a 3.1 m ring (`npc_brain.gd`). Props were placed at `radius + half_width + 0.75`, and only the front lane was kept clear. As a result, 7 of the sample's 13 props reached into the band. All three Campfire props (feast table, bench, roast spit) stood on the hearth seats. The props have no colliders, so walkers passed through them.
2. **The Deer saddle was a flat disc.** It was a 124-triangle octagon on four stubs, with no straps, and its lower half was sunk into the coat. Up close it read as a lid, not tack.
3. **The village fringe hung over the pelts.** The fringe (1 member in 7) is a rigid piece on the Chest bone. It drew over the Hunter's capelet (Phase 6 item 3) and the Shaman's trophy pelt, hiding them. Armour already suppressed it, which is why the Spearman's bone guard read cleanly.
4. **Flyer fit holds.** The rider sits on the Azhdarchid's and Teratorn's backs without visible clipping in both close views and both cameras. `saddle_flyer` stays as it is.
5. **Everything else in the lineup layers cleanly over the uniform** at tiers 1 and 2: the tools, the reed basket, the timber pack, the stone satchel, the quiver and bow, the bone guard, the sparring spear and the spirit staff.

## What changed

- **`scripts/systems/settlement_props.gd`.**
  - `WORK_REACH` records each building's stopping distance, and `WORKER_CLEARANCE` (0.45 m) adds a worker's body.
  - `slot_reach()` first tries props past the band.
  - `clears_worker_band()` rejects any slot where the prop's footprint enters the band plus the body clearance, on every side.
  - `max_slot_radius()` follows the new reach, so the neighbour refresh after later construction still covers the props (Phase 6 item 4).
  - `remount()` keeps valid old slots and re-finds blocked ones, as before.
  - Buildings without a band (huts, fields, pens and the rest) are unchanged.
- **`assets/models/gear/mounts/saddle_deer.glb`.** Rebuilt by the new `tools/assets/generate_mount_saddle_r3.py`:
  - a felt pad and skirts draped down the flanks;
  - a leather seat with a wooden pommel and a higher cantle;
  - a leather girth round the barrel ahead of the seat.

  Every band is cut from the Deer's own rest-pose mesh, 6 to 30 mm proud of the coat. The origin, anchor and material names are unchanged, so `wildlife_husbandry.gd` needs no change. The `.import` sidecar keeps its settings.
- **`scripts/entities/human_unit_visuals.gd`.** `_sync_village_adornments` leaves the fringe off the HUNTER and SHAMAN classes, whose pelts drape over the chest. The capelet itself is unchanged and still follows the tech tier.
- **`scripts/tools/verify_settlement_assets.gd`.** After each placement, `_verify_worker_band` checks that every prop of a banded building sits outside the band, and it prints `R3 WORKER BAND <kind> props=N band=X`. It loads `settlement_props.gd` at run time, because a preload compiles before the `GameState` autoload exists.
- **`scripts/tools/capture_r3_sample.gd` (new).** The review harness, run with `--capture-review`; see [Captures](#captures).
- **Docs:**
  - the "R3 as built" section in GATHERING_AND_6R;
  - the Saddles, Flyer fit and Role-gear rows of the audit matrix;
  - queue row 17 and the status line;
  - the HANDOFF active work, the PLAYTESTS pick, the VERIFICATION capture list, the asset README and CATALOG, and the AGENTS router line for `settlement_props.gd`.

## The R4 recipe

R4 runs these steps on every remaining settlement building and ground mount.

1. **Dressing.**
   - For each building with workers, take the stopping distance from `unit_ai_routines.gd` (and any seat ring from `npc_brain.gd` or `activity_registry.gd`) and add it to `SettlementProps.WORK_REACH`.
   - Buildings whose workers stop inside the footprint (fields, pens) need no entry.
   - Check every prop of the batch with `verify_settlement_assets --batch=<batch>`, which prints one `R3 WORKER BAND` line per banded building.
   - Check the placement against `approach_report.csv` from `capture_r3_sample.gd`.
   - For a building that loses a prop because nothing fits outside the band, drop that prop from `PROPS` and count it as reclaimed budget.
2. **Saddles.**
   - Run `capture_r3_sample.gd` to read the mount's `R3 SADDLE ... space=skeleton origin=` line (the seat anchor 8 cm down the Body bone).
   - Run `generate_mount_saddle_r3.py` with the mount's GLB, body mesh name, output path and that origin.
   - Check the result with `verify_settlement_triangles.py --prop`, then run the headless import.
   - Capture it with the bare-saddle and ridden stations, and gate it with `verify_mounted_units` and `verify_first_person_pov`.
   - The Boar and Triceratops are next. The flyers keep `saddle_flyer`.
3. **Role gear.**
   - Run the lineup station at tiers 1 and 2.
   - Any rigid piece that hangs over a role's chestwear must give way to it in `_sync_village_adornments`, as armour does.

## Triangle counts

`verify_settlement_triangles.py --prop` (cap 1,300):

| GLB | Before | After | Bytes after |
|---|---|---|---|
| `gear/mounts/saddle_deer.glb` | 124 | **472** (PASS) | 24,936 |

No settlement building or prop changed. The two props now placed that had no room before (`honey_rack` at the Storage Mound and `pattern_board` at the Crafting Pit) are existing props, already within the cap. The ridden Deer adds 348 triangles. The heaviest visible mount state is DeerMesh at 1,504 triangles plus the saddle; mounts are not under the settlement cap.

## Approaches

`approach_report.csv`, before (`j17-capb2`) and after (`j17-capa2`):

| | Props placed | Clear of the worker band | Clear of the hearth seats | Out of the front lane | Off blocked cells |
|---|---|---|---|---|---|
| Before | 13 | 6 | 13 | 13 | 13 |
| After | 15 | **15** | 15 | 15 | 15 |

The Campfire props now sit 4.6 to 4.7 m out (they were at 3.7 to 3.8 m). Of the 16 headings to the Campfire, 5 are clear (3 before). The rest of the headings at each building are still blocked by its neighbours in the dense audit layout, not by dressing.

## Frame times

Median, p95 and max in ms, over 120 frames at 1600×900, Forward+ Vulkan, on the development PC's AMD integrated GPU:

| View | Before | After |
|---|---|---|
| settlement-third-person | 19.81 / 25.28 / 26.42 | 20.60 / 25.66 / 30.54 |
| settlement-first-person | 16.56 / 21.12 / 22.03 | 16.94 / 21.99 / 22.68 |
| deer-third-person | 15.20 / 19.61 / 23.00 | 15.66 / 20.30 / 23.09 |
| deer-first-person | 15.03 / 18.15 / 20.42 | 15.71 / 20.25 / 21.25 |
| deer-first-person-down | 13.58 / 16.32 / 17.11 | 13.64 / 16.82 / 19.26 |
| azhdarchid-third-person | 17.74 / 23.23 / 24.30 | 20.64 / 28.62 / 51.76 |
| azhdarchid-first-person | 15.83 / 20.65 / 22.45 | 19.19 / 28.46 / 31.25 |
| teratorn-third-person | 16.41 / 21.75 / 26.33 | 19.62 / 26.29 / 30.05 |
| teratorn-first-person | 16.17 / 20.07 / 21.45 | 18.57 / 29.04 / 34.44 |

The settlement and Deer medians are within 0.8 ms. Nothing about the flyers changed. Across four runs of the same unchanged flyer stations, the medians ran 15.4 to 21.1 ms (`j17-capb` 21.1, `j17-capb2` 17.7, `j17-capa` 17.3, `j17-capa2` 20.6 for the Azhdarchid in third person), so that spread is run-to-run noise on the shared machine, not a regression.

## Verification

Every case ran through `run-case.ps1` with `-Project` set to the `job17` worktree and a 60,000-frame limit. "Clean" means no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines and no `ERROR:` lines beyond the recorded baseline: about 236 `Parameter "material" is null` lines, the exit leaks, and the noted lines below.

| Case | Suite | Exit | Pass marker |
|---|---|---|---|
| `j17-bsettle` (base `f8850b5`) | `verify_settlement_assets --batch=settlement` | 0 | `SETTLEMENT ASSET VERIFICATION PASSED` |
| `j17-capb2` (base) | `capture_r3_sample --capture-review` | 0 | `R3 SAMPLE CAPTURE COMPLETE (29 captures)` |
| `j17-capa2` | `capture_r3_sample --capture-review` | 0 | `R3 SAMPLE CAPTURE COMPLETE (29 captures)` |
| `j17-settle2` | `verify_settlement_assets --batch=settlement` | 0 | `SETTLEMENT ASSET VERIFICATION PASSED`; `R3 WORKER BAND` for the Campfire (3 props), Lodge (2) and Crafting Pit (4) |
| `j17-warband` | `verify_settlement_assets --batch=warband` | 0 | `SETTLEMENT ASSET VERIFICATION PASSED`; `R3 WORKER BAND BARRACKS props=1` |
| `j17-farmbatch` | `verify_settlement_assets --batch=farm` | 0 | `SETTLEMENT ASSET VERIFICATION PASSED`; one `f.is_null()` shader-cache line |
| `j17-mount` | `verify_mounted_units` | 0 | `MOUNTED UNITS VERIFICATION PASSED (216 checks)` |
| `j17-flight` | `verify_flight` | 0 | `FLIGHT VERIFICATION PASSED (186 checks)` |
| `j17-farm` | `verify_farming_taming` | 0 | `FARMING AND TAMING VERIFICATION PASSED (132 checks)` |
| `j17-equip` | `verify_equipment_system` | 0 | `EQUIPMENT SYSTEM VERIFICATION PASSED (332 checks)` |
| `j17-campsave` | `verify_campaign_save` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED (410 checks)` (Phase 6 item 4 dressing after later construction) |
| `j17-world` | `verify_world_systems` | 0 | `O7 WORLD SYSTEMS VERIFICATION PASSED (277 checks)` |
| `j17-glb` | `verify_glb_assets --require-gameplay-rig` | 0 | `ASSET VERIFICATION PASSED (719 checks, gameplay rig contract)` |
| `j17-valley` | `verify_valley_assets` | 0 | `VALLEY ASSETS PASSED (153 checks)` |
| `j17-rolekits` | `verify_role_kits` | 0 | `ROLE KIT VERIFICATION PASSED`; the recorded `leader_fell` baseline line |
| `j17-uniform` | `verify_tribal_uniform` | 0 | `TRIBAL UNIFORM VERIFICATION PASSED (185 checks)` |
| `j17-living` | `verify_living_tribe` | 0 | `ALL 157 LIVING TRIBE CHECKS PASSED` |
| `j17-fpov` | `verify_first_person_pov` | 0 | `FIRST PERSON POV VERIFICATION PASSED` (includes the saddle strikes) |

The mount, flight, farm, equipment, save and world cases ran on the new saddle geometry before its colours were darkened. The darker colours changed only the material base colours, and `j17-capa2` and the later cases ran on the final file.

A settlement case on the first verifier edit (`j17-settle`) printed its pass line, but `stderr.log` showed that the verifier failed to compile. It had preloaded `settlement_props.gd`, which compiles before the `GameState` autoload exists. The verifier now loads the script at run time, and `j17-settle2` is the valid run.

The documented baseline failures did not appear. The settlement batch placed every building on `f8850b5` (`j17-bsettle`) and on this branch. `verify_farming_taming` passed its crop-field checks on this branch, but its baseline was not run on `f8850b5`. The settlement batches do not include the Storage Mound, so its band is checked by the capture's `approach_report.csv`.

## Captures

Not committed. The sheets are in `scratch/j17/sheets/`, and the raw frames and logs in `scratch/j17/before/` and `scratch/j17/after/` of the `job17` worktree. Each frame includes the same adult Crag-Born scale reference (male, broad build, appearance seed 14), standing beside the subject.

- `r3-settlement-gameplay.png`: camp 0 at the gameplay camera, third and first person.
- `r3-settlement-approaches.png`: back and top views of the Campfire, Storage Mound, Lodge and Crafting Pit. Each shows the worker band (yellow ring), the hearth seats (cyan) and stand-in workers on the band.
- `r3-deer-gameplay.png`: the ridden Deer in third person, first person and first person looking down.
- `r3-deer-saddle-close.png`: four ridden angles, plus the bare saddle from the side and above.
- `r3-flyer-fit.png`: the Azhdarchid and Teratorn in third and first person, and both fit views.
- `r3-role-lineup-tier1.png` and `r3-role-lineup-tier2.png`: the reference plus Forager, Lumberjack, Stoneknapper, Builder, Farmer, Hunter (with the Hunting Bow), Spearman (with the Stone Spear and Bone Guard), Trainee and Shaman, front and back, over the uniform.

## Departures and open items

- **Props stay walk-through.** They still have no colliders and no SolidProps walker cells. The band only stops dressing from standing where workers stop. Making dressing solid would change routing and the Chieftain-only solid layer for every camp, which is beyond a sample.
- **Unchanged saddles.** The Boar and Triceratops saddles are still the flat pads, and `saddle_flyer` is unchanged. Refitting the Boar and Triceratops is R4's saddle work.
- **Lineup seed.** The lineup uses one appearance seed (14) for every member. Because 14 % 7 == 0, every tile shows the fringe, the worst case. In play, only 1 member in 7 wears it.
- **The rider's lower legs** hang inside the Deer's flank silhouette in the side views, as before, because the riding pose's 18° leg spread is narrower than the barrel. This is unchanged and recorded for the owner. Widening it would touch every Deer rider and `verify_mounted_units`' pose checks.
- **Saddle colour.** The in-game felt reads lighter (tan-orange) than its Blender colour, as the old saddle's did. It still separates from the coat.
- **Import line endings.** The worktree's headless imports rewrote many `.import` files from CRLF to LF without changing their content. Those files are not part of the commit.
- **Not verified here:** owner approval (deferred to Session 9) and a live mouse-and-keyboard playtest.
