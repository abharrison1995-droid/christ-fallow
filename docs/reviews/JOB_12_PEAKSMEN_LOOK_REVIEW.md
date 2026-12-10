# Job 12 Peaksmen look and Wild Bands art

Job 12 delivers ticket W5 from the [Wild Bands spec](../design/WILD_BANDS.md): the Peaksmen's own bodies and portraits, a Peaksman Chieftain in Create Your Chieftain, four new village clips for band idles, and walkable band camps. The owner was unavailable. The look is a **provisional pick** for [playtest Session 1](../PLAYTESTS.md#1-create-your-chieftain). The camps and clips are a provisional pick for [Session 8](../PLAYTESTS.md#8-wild-bands).

## What changed

- **Six Peaksmen bodies.** [`tools/assets/generate_peaksmen.py`](../../tools/assets/generate_peaksmen.py) is new. It writes `assets/models/characters/lineages/peaksmen/peaksmen_{broad,cropped,braided,twin_knots,boy,child}.glb` on the shared 17-joint `TribesmanArmature` with the shared material names. It imports the Crag-Born and rig helpers; `generate_crag_born.py` and `generate_tribesman_rig.py` are unchanged.
  - The Peaksmen use the shared Crag-Born torso, so the Job 10 tunic fits unchanged.
  - Triangles: broad 1,670, cropped 1,668, braided 2,074, twin knots 1,622, boy 1,518, girl 1,796. The Cave-Kin set is 1,380 to 1,670. The bodies were run through `quantize_glb.py` (16-bit weights and UVs) and total 2.2 MiB.
- **How they differ from the Caveman foes.**
  - **Stature:** tall and upright, with no spine hunch. The Cave-Kin bake a 16° hunch into every clip.
  - **Face:** a long, narrow face with high cheekbones and a flat brow, against the Cave-Kin's heavy brow, tusks and mane.
  - **Hair:** slate hair with frost streaks under a white fur headband on every adult.
    - The broad man has a beard and tail; the crested man has a short beard and bone plugs.
    - The women have long braids or fur-bound knots.
    - The children wear fur caps with ear flaps, and the girl also has a braid.
  - **Palette:** ruddy grey-brown skin with pale frost cheek marks, ice-grey eyes, a snow-pelt ruff and boots, and slate and grey hides.
- **Lineage data.**
  - `CragBornTrial.LINEAGE_KEYS[PEAKSMEN]` is now `"peaksmen"`.
  - The Peaksmen `GameData` entry has height 1.06, width 1.10, shoulders 1.08 and no hunch, with a new `visual_summary`.
  - `SHOW_PEAKSMEN_IN_CREATOR` is now `true`.
- **Fringe.** `assets/models/gear/curated/peaksmen_fringe.glb` is a recolour of `crag_born_fringe.glb`, made by `--fringe`. `verify_glb_assets` requires a `<lineage>_fringe.glb` for every key.
- **Portraits.** `assets/ui/portraits/09-peaksmen/peaksmen_{man,woman,child,elder_man,elder_woman}.png` come from `--portraits` (Cycles, 128 px), framed to match the existing sets. The manifest gains five entries, 101 in all.
  - For a Peaksman who is not Cave-Kin, `villager_portraits.gd` looks in this folder first.
  - It also adds Peaksmen skin (`9a6a52`) and hair (`2a2b2e`) tints for the fallback.
- **Peaksman Chieftain.** Peaksmen appear in the creator's lineage list with their six bodies. `ChieftainProfile` gains a QA argument, `--chieftain-lineage=<key>`, which accepts only `PLAYABLE_LINEAGES`. `GameState.start_new_campaign()` applies it, and the `QA Chieftain` line now names the lineage. That is how the cave suites ran with a Peaksman leader.
- **Four village clips.** `--clips` bakes `emote_gesticulate` (3.2 s), `lounge_recline` (4.0 s), `forage_squat` (2.4 s) and `scan_horizon` (5.0 s) on the 17-bone rig. [`scripts/tools/extract_village_clips.gd`](../../scripts/tools/extract_village_clips.gd) is new: it keeps only the skeleton tracks and saves looping `.res` clips under `moves/village/`.
  - `skinned_tribesman_trial.gd` maps them to four states: `RELAX_GESTURE`, `RELAX_LOUNGE`, `WORK_FORAGE_SQUAT` and `RELAX_SCAN`.
  - The fallbacks are Chat, SitFire and Work_Harvest.
- **Band schedule** (`wild_band_activity.gd`):
  - The workday idle pool adds lounge and scan.
  - A paired speaker gesticulates.
  - Half the arrivals at a forage spot squat to forage.
  - The morning pool adds scan and the evening pool adds lounge.
  - Members lounge facing home and scan facing away from it.
- **Band camps.**
  - `SettlementProps.mount_band_camp()` sets three pieces at a band's home, each turned to face the fire:
    - the new `band_hearth` (672 triangles): an earth patch, ring stones, embers, charred logs, flame lofts and two sitting logs
    - the existing `shelter_leanto`
    - the existing `hide_tanning_frame` as the drying rack
  - A shadowless `FireLight` (range 7 m, fading out from 70 m) lights the camp.
  - Each piece tries six angles with the same navigation checks as the other settlement dressing.
  - The camp has no colliders and no navigation obstacles.
  - `WildBands.sync_camps()` runs every 15 frames from `tick()`:
    - It mounts one camp per pass for a band with members in load range.
    - It frees a camp whose band is gone, empty, has moved home or is out of range.
  - Camps live under `World/WildBandCamps`.

## Departures from the spec

- **Stature data changed.** The W0 Peaksmen entry borrowed the Cave-Kin scales. The Peaksmen now stand taller and upright. Stats and kits are unchanged.
- **The drying rack** is the existing hide tanning frame, not a new prop. The new prop is the fire, so the settlement prop count goes from 30 to 31 (`verify_glb_assets`).
- **The paired speaker gesticulates** instead of using the shared talk clip. A midnight takeover's talk beat keeps the talk clip.
- **Portraits** use a new numbered folder, `09-peaksmen`, rather than a regional kit folder, because a Peaksman's portrait follows the lineage and not the kit.
- **The fringe** is a palette recolour of the Crag-Born fringe, not a new mesh.
- **QA argument.** `--chieftain-lineage=` is new. It is read only with the other QA Chieftain arguments and never touches saves.
- **Camps are dressing only.** Camps are rebuilt from the band's home whenever it streams in, so nothing new is saved.

## Captures

All captures are in `scratch/j12/` (not committed). Every asset review image includes an adult tribesman at gameplay scale.

- **Camps.** `captures/wild-bands/camp-<region>-<day|evening|night>.png` covers all eight regions (home, forest, shore, ridge, canyon, badlands, marsh, peaks) at 13:00, 19:00 and 23:00: 24 images, checked by `verify_wild_bands --out-dir`. `captures/camps_sheet.png` puts them on one sheet.
- **A joined Peaksman in uniform.** `captures/wild-bands/peaksman-joined-uniform.png`. The suite also writes `peaksmen-band.png` and `peaksmen-eye-level.png`.
- **The bodies.** `captures/skinned-lineages/peaksmen-six-variants.png` at the shared lineage camera, and `captures/peaks_vs_caveman.png` beside the Cave-Kin foes. `preview/bodies.png` and `preview/heads.png` are Workbench stills.
- **The clips.** `preview/clips.png` shows each clip at 0, 25, 50 and 75%.
- **Portraits.** `portrait_sheet.png` shows the five Peaksmen portraits beside the existing sets.
- **Uniform.** `captures/tribal-uniform/` holds the A/B sheets.

## Verification

All runs used `%TEMP%\cfo10w30\run-case.ps1` at 1600×900 Forward+ Vulkan with a 60,000-frame limit, on the Job 12 working tree over `863cb75`, one process at a time. The bodies were quantized after the first pass, so the four asset-facing suites ran again on the final GLBs (the second case ID in each of those rows), with the same pass lines and zero issue lines.

| Case | Exit | Evidence |
|---|---|---|
| `j12-wb-5`, `j12-wb-7` `verify_wild_bands --capture-review --out-dir=<dir>` | 0, 0 | `WILD BANDS VERIFICATION PASSED (91 checks)`. It adds checks for:<br>- each camp: three pieces at ground level, no colliders or obstacles, unblocked cells and a firelight<br>- camps freed after despawn<br>- the four village clips resolving<br>- a joined Peaksman on a `peaksmen_` body<br>- 24 camp images |
| `j12-wb-6` `verify_wild_bands` | 0 | `WILD BANDS VERIFICATION PASSED (87 checks)`. The four capture checks run only with `--out-dir` |
| `j12-bm-1`, `j12-bm-2` `benchmark_campaign_frames --scenario=wild-bands --samples=180` | 1, 1 | `budget over 16.7 ms: 51/180` (wall median 15.3 ms) and `46/180` (median 14.9 ms), the only error being the frame-budget line. This is the recorded Job 8 baseline exception: Job 8 measured 27 to 46 and Job 9 measured 56. GPU time stays at a 6.6 ms median, so the camp lights are not the cost |
| `j12-sl-1`, `j12-sl-2` `verify_skinned_lineages --out-dir=<dir>` | 0, 0 | `SKINNED LINEAGES VERIFICATION PASSED`, now with Peaksmen |
| `j12-glb-1`, `j12-glb-2` `verify_glb_assets --require-gameplay-rig` | 0, 0 | `ASSET VERIFICATION PASSED (719 checks, gameplay rig contract)` |
| `j12-va-1` `verify_valley_assets` | 0 | `VALLEY ASSETS PASSED (153 checks)` |
| `j12-rk-1` `verify_role_kits` | 0 | `ROLE KIT VERIFICATION PASSED`; only the recorded `leader_fell` baseline line |
| `j12-tu-2`, `j12-tu-3` `verify_tribal_uniform --out-dir=<dir>` | 0, 0 | `TRIBAL UNIFORM VERIFICATION PASSED (185 checks)`. The suite now dresses a Peaksman, a Peakswoman and a Peaksmen child under both approaches (159 checks before) |
| `j12-cb-1` `verify_crag_born --out-dir=<dir>`, `j12-cb-2` `--check-default-roster` | 0, 0 | `CRAG-BORN PILOT PASSED`, `DEFAULT ROSTER CHECK PASSED` |
| `j12-ot-1` `verify_opening_tutorial` | 0 | `OPENING TUTORIAL VERIFICATION PASSED` |
| `j12-cs-1` `verify_campaign_save` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED (400 checks)` |
| `j12-ui-1`, `j12-ui-2` `verify_campaign_ui` (default, `--large-ui`) | 0, 0 | `CAMPAIGN UI VERIFICATION PASSED` twice. The creator picks Peaksmen and shows `peaksmen_broad.glb` |
| `j12-lt-1` `verify_living_tribe` | 0 | `ALL 150 LIVING TRIBE CHECKS PASSED` |
| `j12-fp-1` `verify_first_person_pov` | 0 | `FIRST PERSON POV VERIFICATION PASSED` |
| `j12-pk-verify_cave_expedition --chieftain-lineage=peaksmen` | 0 | `CAVE EXPEDITION VERIFICATION PASSED (161 checks)`; `QA Chieftain ... lineage PEAKSMEN` |
| `j12-pk-thr-2` `verify_cave_threshold --chieftain-lineage=peaksmen` | 0 | `CAVE THRESHOLD VERIFICATION PASSED (194 checks)` |
| `j12-sh3` `verify_shrine_encounter --chieftain-lineage=peaksmen` | 0 | `SHRINE ENCOUNTER VERIFICATION PASSED (45 checks)` |
| `j12-cp3` `verify_cave_persistence --chieftain-lineage=peaksmen` | 0 | `CAVE PERSISTENCE VERIFICATION PASSED (43 checks)` |
| `j12-pk2-verify_opening_cavern --chieftain-lineage=peaksmen` | 0 | `OPENING CAVERN VERIFICATION PASSED (251 checks)`; `QA Chieftain ... body broad, gender 0, voice A, lineage PEAKSMEN` |

**Shader-cache errors.** The first Peaksman pass of four cave suites passed but logged three engine lines each, `ERROR: Condition "f.is_null()" is true.` at `shader_rd.cpp:474 _save_to_cache`. Each was rerun:

- The Peaksman threshold rerun was clean.
- A default-leader threshold run (`j12-def-thr-1`) logged the same line.

So this is a transient engine failure to write the shader cache, not game code and not lineage-specific. The ENV_V2 reviews log the same line. It is now a [known baseline exception](../VERIFICATION.md#known-baseline-exceptions). Every cave case in the table is a clean rerun with zero issue lines.

**The Peaksman Chieftain flow.** Together the cave suites cover:

- New Game with the Peaksman leader
- both opening starts: `verify_opening_cavern` plays the Waking Hollow through (campaign A) and skips it from inside the cave (campaign B), and the other four suites start through Skip
- the leader rig and gear
- the Hollow Jaw torch loan in `verify_cave_expedition`
- both caves
- warm F9/F10 and cold Continue loads in `verify_cave_persistence` and `verify_opening_cavern`

Brok, the captive, stays Crag-Born whatever the leader's lineage.

## Open issues

- The owner has not seen the look. It stays provisional until playtest Sessions 1 and 8.
- Job 13 (C2, skin, face and portraits) will re-render the Peaksmen portraits with the other lineages.
- The camp fire is lit at all hours. Day-night fire behaviour is left for the Session 8 decision.
