# Job 14 review: Cavern Phase 5, art and dressing

**Date:** 11 Dec 2026 · **Branch:** `overhaul` · **Base:** `dfdca76` · **Spec:** [Opening cavern design](../design/OPENING_CAVERN_DESIGN.md#phase-5-as-built)

The Waking Hollow now has a look of its own in each room, at the gameplay camera in both views. Every room has its own dressing, light and stone colour. Every route, prompt and collider the verifiers use is unchanged or checked. The owner is away, so the look is a **provisional pick** for playtest Session 2 ([PLAYTESTS.md](../PLAYTESTS.md#provisional-picks-to-confirm)).

## What changed

- **`scripts/systems/opening_cavern_dressing.gd` (new).** A stateless helper, called from `opening_cavern.gd`'s `_add_lights()`. It does the following:
  - places 45 floor pieces from data tables;
  - fits three wall veins, five torches and three glow-worm patches to the Splitstone shell with segment rays;
  - adds the 14 room lights (the old set, retuned) and four additive daylight shafts.

  It returns the fire and torch lights, which `opening_cavern.gd` flickers in `_process` while the interior is live.
- **`scripts/systems/opening_cavern.gd`.** The gameplay props keep their node names, roots and verifier-read references. Only their visuals changed:
  - The gatherables show an inkcap cluster with glow fungus, a flint nodule and a deadwood limb.
  - The Fallen Hunter is a skeleton on his hide. His gear is the real `spear.glb` and `wood_shield.glb`, still under `_hunter_gear`.
  - The hide target is a lashed frame with an ochre ring. Its box collider is unchanged.
  - The chasm fence is five lashed bone sections, and the bone gate is four tall sections inside a tusk frame that stays after the gate opens. The colliders are unchanged.
  - The loot bundle is a GLB.
  - The captive's post, bowl and mat (`CaptivePost`) stay. The bindings are the hideable `CaptiveStake`, so the verifier's hide-on-hire check still holds.
  - The den pillars and the chasm lip take the Splitstone material.
  - The box ember pit is gone; the ember-pit GLB replaces it.
- **`scripts/shaders/splitstone_cave.gdshader`.** A new `hollow_surface` switch, set by `Layout.hollow_material()` on both shells. In the Waking Hollow, it replaces Hollow Jaw's flood-gallery damp, which was tinting the Hunter's chamber and gallery by accident. It adds zone tints instead: damp green-grey for the crawl and nook, pale limestone for the hunter's chamber, cold blue-grey for the gallery, iron-red for the den, ochre for the pen and bleached stone for the exit. Soot climbs above the ember pit and both den fires, and bone dust pales the den and pen floors. Hollow Jaw is unchanged.
- **`scripts/shaders/light_shaft.gdshader` (new).** An additive, unshaded, double-sided cone that fades at both ends, toward its silhouette and within 2 to 7 m of the camera. Standing in a shaft does not wash out the view.
- **12 new GLBs** in `assets/models/cave/waking_hollow/`, built by `tools/assets/generate_waking_hollow_dressing.py` (Blender 4.5, `prehistoric_arch_v2` CampMesh, vertex-colour AO, no textures).
- **`scripts/tools/capture_waking_hollow_rooms.gd` (new).** It tours the cave mouth and nine interior stations in both views. At each one it records wall, GPU and render-CPU ms, draw calls, primitives and the lights reaching the station, and saves the images and `room_tour.json`.
- **`scripts/tools/verify_opening_cavern.gd`.** It now has seven Phase 5 checks (see below).

## Props

New props (`verify_settlement_triangles.py --prop`, all PASS, cap 1,300):

| GLB | Triangles | Bytes | Use |
|---|---|---|---|
| `hollow_hunter_remains` | 880 | 65,068 | The Fallen Hunter |
| `hollow_gate_tusks` | 716 | 58,304 | The bone gate's frame (stays after it opens) |
| `hollow_bone_pile` | 664 | 48,348 | Whelp Nook, gallery, den ×2, pen |
| `hollow_bone_fence` | 636 | 49,768 | The chasm fence (5 sections) and the bone gate (4 tall sections) |
| `hollow_skull_totem` | 464 | 38,872 | Den Approach ×2, den, pen |
| `hollow_hide_target` | 456 | 37,280 | The hide target |
| `hollow_loot_bundle` | 316 | 28,520 | Bone-Tooth's bundle |
| `hollow_captive_stake` | 314 | 30,464 | The captive's post, bowl and mat |
| `hollow_captive_bindings` | 260 | 18,432 | His bindings (hidden on hire) |
| `hollow_deadwood` | 148 | 11,756 | The deadwood gatherable |
| `hollow_sleeping_pelt` | 143 | 15,844 | The Chieftain's bed, Bone-Tooth's bed |
| `hollow_flint_nodule` | 64 | 8,152 | The flint gatherable |
| **Total** | | **410,808 (0.39 MiB)** | The 16-bit quantizer found no float weights or UVs to shrink |

Reused GLBs, with their triangle counts: ember pit 480, glow fungus 288 (×11), glow-worm patch 440 (×3), wall sconce 129 (×5), stalagmite 140 (×9), flint vein 400, ochre vein 260 (×2), inkcap 457, ochre bracket 276, shelf fungus 210 (×2), tipped pot 164, rockfall scatter 240 (×3), cave-in debris 836 (×2), band hearth 672, roast spit 714, hide tanning frame 584 and outpost brazier 296. The spear (72) and Wood Shield (132) are reused too. `bones.glb` (1,520) is over the cap and is not used.

Prop review sheet (Blender, with a 1.8 m column for scale): `scratch/j14/props_grid.png`. The in-game captures have the adult Chieftain in every frame.

## Lights

There are 19 shadowless OmniLights in the interior; the verifier's budget is 20. Before, there were 14.

| Light | Where | Flickers |
|---|---|---|
| MouthDaylight, ExitDaylight | Mouth Tunnel, Exit Slope (energy 2.2→1.8 and 3.2→2.6) | — |
| HollowEmbers, HollowFill | Waking Hollow | Embers |
| CrawlGlow, LipGlow, NookGlow | Crawl Run, Low Lip, Whelp Nook | — |
| HunterCrack, ApproachGlow | Fallen Hunter, Gallery Approach | — |
| GalleryFill, ChasmGlow | Trial Gallery | — |
| DenFireA, DenFireB | The hearth and the roast spit | Yes |
| PenBrazierLight (was PenGlow) | The brazier in the Captive Pen | Yes |
| ApproachSconceLight, DenSconceELight, DenSconceWLight, GateSconceLight, PenSconceLight | The new torches | Yes |

The tour's per-station counts, a light reaching within its range plus 6 m: mouth tunnel 3, Waking Hollow 3, Crawl Run 3, Whelp Nook 3, Fallen Hunter 2, gallery 3, den 4, pen 3 and exit 4. The verifier allows at most 7 at any station.

## Frame times

`capture_waking_hollow_rooms.gd` was run with `-Realtime` (uncapped, vsync off, 1600×900, 30 warm-up frames and 120 measured frames per view). The before run is `j14-base-tour` on clean `dfdca76`, and the after run is `j14-after-tour3`. Each pair is before → after.

| Station | View | Wall avg / p95 ms (before → after) | GPU ms | Render CPU ms | Draw calls | Primitives | Lights reaching |
|---|---|---|---|---|---|---|---|
| 00-cave-mouth | third-person | 29.05/35.73 → 28.47/34.81 | 10.41 → 10.62 | 1.76 → 1.70 | 2085 → 2017 | 780911 → 808908 | - |
| 00-cave-mouth | first-person | 21.29/30.48 → 22.11/31.14 | 9.07 → 9.07 | 1.81 → 1.78 | 2102 → 2028 | 878420 → 919900 | - |
| 01-mouth-tunnel | third-person | 13.12/18.13 → 14.47/19.62 | 6.79 → 7.78 | 0.79 → 0.95 | 1000 → 1080 | 32546 → 58542 | 3 |
| 01-mouth-tunnel | first-person | 12.07/17.70 → 14.78/20.03 | 5.33 → 7.49 | 0.72 → 0.92 | 953 → 1137 | 25614 → 52174 | 3 |
| 02-waking-hollow | third-person | 13.33/19.67 → 14.10/19.10 | 6.67 → 7.00 | 0.70 → 0.71 | 960 → 973 | 28458 → 30746 | 3 |
| 02-waking-hollow | first-person | 13.13/18.10 → 13.68/19.24 | 6.33 → 6.95 | 0.72 → 0.76 | 991 → 1016 | 22696 → 25436 | 3 |
| 03-crawl-run | third-person | 13.61/18.98 → 14.28/18.82 | 6.94 → 7.40 | 0.77 → 0.92 | 1010 → 1082 | 32756 → 56128 | 3 |
| 03-crawl-run | first-person | 13.63/18.62 → 14.53/19.64 | 6.93 → 7.25 | 0.77 → 0.90 | 1011 → 1084 | 26604 → 49222 | 3 |
| 04-whelp-nook | third-person | 12.09/17.33 → 14.04/19.26 | 5.79 → 6.99 | 0.81 → 0.90 | 961 → 1035 | 32158 → 53056 | 3 |
| 04-whelp-nook | first-person | 12.80/17.96 → 13.88/19.34 | 6.51 → 6.82 | 0.78 → 0.89 | 970 → 1039 | 26202 → 47574 | 3 |
| 05-fallen-hunter | third-person | 13.82/19.15 → 14.67/20.27 | 6.79 → 7.18 | 0.80 → 0.91 | 1032 → 1102 | 32800 → 53304 | 2 |
| 05-fallen-hunter | first-person | 14.36/19.95 → 15.87/21.55 | 7.34 → 7.95 | 0.79 → 0.91 | 1122 → 1190 | 29893 → 49429 | 2 |
| 06-trial-gallery | third-person | 13.67/19.10 → 14.74/19.63 | 6.79 → 7.35 | 0.76 → 0.83 | 969 → 1010 | 30872 → 44577 | 3 |
| 06-trial-gallery | first-person | 14.28/18.90 → 15.71/20.30 | 7.71 → 8.28 | 0.77 → 0.85 | 979 → 1016 | 28739 → 42171 | 3 |
| 07-bone-tooth-den | third-person | 13.69/19.07 → 15.18/19.94 | 6.54 → 7.38 | 0.72 → 0.85 | 1055 → 1108 | 31024 → 40123 | 4 |
| 07-bone-tooth-den | first-person | 14.43/19.59 → 16.07/20.81 | 6.53 → 7.76 | 0.75 → 0.82 | 1119 → 1171 | 25295 → 33800 | 4 |
| 08-captive-pen | third-person | 13.93/18.66 → 14.47/19.14 | 6.65 → 6.79 | 0.73 → 0.82 | 1004 → 1034 | 31122 → 38285 | 3 |
| 08-captive-pen | first-person | 13.68/19.22 → 14.29/19.28 | 6.48 → 6.91 | 0.70 → 0.78 | 1005 → 1029 | 26706 → 33425 | 3 |
| 09-exit-slope | third-person | 13.77/18.66 → 14.34/19.11 | 6.74 → 7.23 | 0.70 → 0.75 | 927 → 945 | 27962 → 29148 | 4 |
| 09-exit-slope | first-person | 13.47/19.53 → 13.82/19.08 | 5.78 → 6.23 | 0.67 → 0.70 | 969 → 984 | 22176 → 22697 | 4 |

The interior costs 0.1 to 1.2 ms more GPU time per room, and up to 2.2 ms in the mouth tunnel, where the shaft and the most dressing are in view. The extra primitives come from the dressing (up to about 26,000 more where the most pieces are in view), and render CPU is up by 0.1 to 0.2 ms. Every interior station stays under 9 ms GPU. Wall time in an uncapped scripted run is dominated by the main loop and is noisy (±1.5 ms between identical runs); it is reported for completeness. The cave mouth (station 00) is outside and unchanged by this job. The Whelp Nook row is not like for like. The before station (13.5, 27.5) put the chase camera in the rock, and the after station is (16.5, 26.0) with a 3 m camera.

## Departures

- **Brok's voice clip moves to Phase 6.** The Phase 4 voice takes (`r1_minimax_voice_*`) came from an external prototype voice service, and the repository has no local generator. This machine has no ffmpeg, oggenc or sox to build a matching OGG either. Brok keeps answering from the shared `voice_interact` cue. The gap is recorded in the design doc, the queue (Job 15) and PLAYTESTS.
- **The den pillars stay axis-aligned boxes.** Turning them for a less blocky look broke Bone-Tooth's walk home around a pillar after knockback (`verify_opening_cavern`: "Knocked into a pillar … home false"). They keep the box shape and take the Splitstone material.
- **Light shafts are a mesh, not volumetric fog.** The shared cave environment (`world_generator.set_cave_lighting()`) also serves Hollow Jaw, so it is unchanged. The shafts are additive cones.
- **Most dressing can be walked through.** Only the 9 stalagmites, 3 of the 4 totems and the brazier have small cylinder colliders, on the world layer only, so rock rays and sight pass. Each stands at least 1.4 m off the walking route and every prompt; the closest is a Den Approach totem at 2.42 m.
- **Gatherable roots share their names with their labels.** The labels are added first, so the roots get generated names. This predates Job 14. The new check reads the roots from `_gather_props` instead.

## Verification

Every case ran through `%TEMP%\cfo10w30\run-case.ps1` with `-QuitFrames 60000`. Each passing case had exit 0, its pass marker, and zero `FAIL `, `SCRIPT ERROR` and `Parse Error` lines in `console.log` and `stderr.log`.

New Phase 5 checks in `verify_opening_cavern` (they run on every pass):

- Every dressing piece (56) loads as GLB art.
- The gameplay props use the new art: the remains, spear, shield, target, post, bindings, tusks, bundle, gatherables, fence (≥5 sections) and gate (≥4).
- There are 14 to 20 shadowless lights, with at least 4 flickering.
- No room station is reached by more than 7 lights.
- All four daylight shafts are present.
- Solid dressing has a collider exactly when its radius says so, and stands at least 1.4 m off the route and prompts.
- Every floor piece stands inside a cavern room.

The full route walk, the fights, the javelin throw, the gate and the escort also walk through the dressed cave.

| Case | Suite and options | Exit | Pass marker |
|---|---|---|---|
| `j14-base-oc` | `verify_opening_cavern --capture-review` on clean `dfdca76` (before) | 0 | OPENING CAVERN VERIFICATION PASSED (278 checks) |
| `j14-base-tour` | `capture_waking_hollow_rooms` `-Realtime` on clean `dfdca76` (before) | 0 | WAKING HOLLOW ROOM TOUR PASSED (10 stations) |
| `j14-oc-1`, `j14-oc-2` | `verify_opening_cavern --capture-review` (development runs) | 1 | Failed on the turned den pillars and a check that read the gatherables' labels; both fixed |
| `j14-oc-3` | `verify_opening_cavern --capture-review` | 0 | OPENING CAVERN VERIFICATION PASSED (285 checks) |
| `j14-g1-oc-peak` | `verify_opening_cavern --chieftain-lineage=peaksmen` | 0 | OPENING CAVERN VERIFICATION PASSED (258 checks) |
| `j14-g1-oc-fem` | `verify_opening_cavern --chieftain-body=braided --chieftain-skin=dark --chieftain-face=ochre_mask` (female) | 0 | OPENING CAVERN VERIFICATION PASSED (258 checks) |
| `j14-g1-tut` | `verify_opening_tutorial` | 1 | `FAIL Shaman's Healing Shack built at Level 1`, the known intermittent step ([VERIFICATION.md](../VERIFICATION.md#known-baseline-exceptions)) |
| `j14-g2-tut` | `verify_opening_tutorial` (rerun) | 0 | OPENING TUTORIAL VERIFICATION PASSED |
| `j14-g1-cexp` | `verify_cave_expedition` | 0 | CAVE EXPEDITION VERIFICATION PASSED (161 checks) |
| `j14-g1-cthr` | `verify_cave_threshold` | 0 | CAVE THRESHOLD VERIFICATION PASSED (194 checks) |
| `j14-g1-shrine` | `verify_shrine_encounter` | 0 | SHRINE ENCOUNTER VERIFICATION PASSED (45 checks) |
| `j14-g1-cpers` | `verify_cave_persistence` | 0 | CAVE PERSISTENCE VERIFICATION PASSED (43 checks) |
| `j14-g1-combat` | `verify_chieftain_combat` | 0 | CHIEFTAIN COMBAT VERIFICATION PASSED (73 checks) |
| `j14-g1-fpov` | `verify_first_person_pov` | 0 | FIRST PERSON POV VERIFICATION PASSED |
| `j14-g1-glb` | `verify_glb_assets --require-gameplay-rig` | 0 | ASSET VERIFICATION PASSED (719 checks, gameplay rig contract) |
| `j14-g1-valley` | `verify_valley_assets` | 0 | VALLEY ASSETS PASSED (153 checks) |
| `j14-g1-save` | `verify_campaign_save` | 0 | CAMPAIGN SAVE VERIFICATION PASSED (410 checks) |
| `j14-g1-ui` | `verify_campaign_ui` | 0 | CAMPAIGN UI VERIFICATION PASSED |
| `j14-g1-uil` | `verify_campaign_ui --large-ui` | 0 | CAMPAIGN UI VERIFICATION PASSED |
| `j14-after-tour3` | `capture_waking_hollow_rooms` `-Realtime` (after) | 0 | WAKING HOLLOW ROOM TOUR PASSED (10 stations) |
| — | `python tools/assets/verify_settlement_triangles.py --prop` on each of the 12 new GLBs | 0 | 12 × PASS, 0 over 1300, 0 invalid |

The 285 checks are the 278 before plus the 7 Phase 5 checks. Without `--capture-review` the suite runs 258. Exits and markers come from each case's `exit.txt` and `console.log` under `%TEMP%/cfo10w30/<case>`.

## Captures

- **Before and after, both views:**
  - Sheets from the room tours: `scratch/j14/before_after_third-person.png` and `scratch/j14/before_after_first-person.png`.
  - Per-room images: `scratch/j14/before_tour/` (dfdca76) and `scratch/j14/after_tour_final/`.
- **The verifier's capture review** (gameplay camera, both views):
  - `scratch/j14/before_review/` (`j14-base-oc`, dfdca76) and `scratch/j14/after_review/` (`j14-oc-3`).
  - The images are: 01 cave mouth, 02 Waking Hollow, 03 crawl run and lip, 04 Fallen Hunter, 05 Trial Gallery and chasm, 06 Bone-Tooth's den (and staggered, and the bundle), 07 Captive Pen, 08 Exit Slope, and 09 sealed emergence.
- **Prop sheet:** `scratch/j14/props_grid.png`.
- **Tour data:** `room_tour.json` in each tour folder.

## Open issues

- The Whelp Nook's old tour station put the chase camera in the rock. The final tour moves that station into the nook (see the frame-time note). The low nook still crowds the third-person camera there; first person reads well.
- The hunter's chamber and the gallery tint changes are subtle at the gameplay camera. The daylight shaft, the remains and the target carry the hunter's chamber; the fence, the chasm glow and the stalagmites carry the gallery.
- Brok's voice clip (Phase 6).
