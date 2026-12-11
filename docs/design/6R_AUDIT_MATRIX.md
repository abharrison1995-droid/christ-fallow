# Phase 6R audit: keep, rework or remove

> **Status: draft for owner sign-off (7 Dec 2026).** This is the R0 deliverable from the [V1 additions plan](GATHERING_AND_6R.md#phase-6r). The verdicts below are recommendations. Nothing in R1–R4 starts until the owner has marked each row.

## How the evidence was made

[`capture_overworld_audit.gd`](../../scripts/tools/capture_overworld_audit.gd) starts a campaign on seed 17394 at noon. It builds a small working camp at camp 0 with the founding buildings and one colonist for each work role.

It then visits every station in all four seasons and captures both the first- and third-person views. Mounted stations ride a deer. Output goes to the run's scratch folder only:

- PNG captures in one folder per season
- `audit_log.csv`, with one row per capture
- `matrix_evidence.md`, which lists the station positions and findings

Each row of `audit_log.csv` records:

- the region
- the footstep cue under the chieftain
- the regional ambience bed, its source and its weight
- the seasonal bed and its weight
- the weather
- the mount
- the median, p95 and maximum frame time over 90 timed frames, after 30 warm-up frames

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id <unique-id> -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" `
  -QuitFrames 60000 -TimeoutSec 1800 -Script res://scripts/tools/capture_overworld_audit.gd -CaseArgs @('--capture-review')
```

`--seasons=0,3` limits the seasons, and `--hold-frames=<n>` changes the timed sample. The reference run, `j2-aud-full2`, wrote 78 frames from 12 stations in about 4 minutes, with exit 0 and no script errors.

### Stations

| Station | Where | Notes |
| --- | --- | --- |
| `settlement-camp0` | Camp 0 | Campfire, Storage Pit, Forager Lodge, Crafting Pit, two Sleeping Huts, a Crop Field, 16 colonists |
| `gather-tree-rock` | The camp 0 player tree and rock | Viewed from the side away from camp |
| `snow-line-crown-peaks` | Crown Peaks, about 435 m up | Stands on the bare side of the elevation snowline and looks across it |
| `snowfield-line-crown-peaks` | The same line | Stands on the snow and looks back |
| `bare-splitstone`, `bare-embercrest` | Gentle ground near each region's centre | Neither region has a snow biome |
| `route-camp-road`, `route-region-change`, `route-ridge-end` | `home_ridge_main`, the camp 0 to ridge outpost road | Ridden on a deer: 120 m out, the first region change (Crown Peaks), and 60 m before the ridge end |
| `winter-winter-mammoth-alpha`, `winter-woolly-rhinoceros` | Their winter spawns | Winter only, held still, seen from the flattest of eight approaches |
| `flyer-fit` | The camp road | Mounted on an Azhdarchid, in spring only |

## Findings before the matrix

1. **Splitstone and Embercrest have no snow.** The snow mask covers only the highlands and mountain biomes, so the plan's "Splitstone snow edge" does not exist. Both regions stay bare tan in winter.
2. **Earthroot ridge never reaches the snowline.** Its highest road point is about 371 m, and snow starts at 380 m (visible at 0.5 coverage, around 437 m). In practice the ridge has no snow on the ground in winter, apart from the snow-capped pine models.
3. **Crown Peaks snow fades with height before reaching any region border,** so there is no hard biome-mask edge anywhere on this seed.
4. **The winter mammoth stands on bare ground.** Its spawn is 56 m from the ridge outpost, below the snowline.
5. **The woolly rhino spawns on a steep peaks slope** of about 40°, tilted and overlapping a boulder.
6. **Broadleaf dressing trees stay green in autumn and winter** at camp 0. The seeded pines and berry bushes swap to their seasonal art correctly.
7. **Winter on Crown Peaks is a whiteout.** The snow, the white haze and the sky merge in both views.

Separately, while the audit was teleporting across the map it found an existing bug. When a distant animal's model was unloaded, its hit zones kept pointers to the freed skeleton, so target queries on it threw script errors. `WildlifeEntity._unmount_visual()` now clears the hit zones (`WildlifeHitZones.unbind()`).

## Matrix

| Area | Evidence | Draft verdict | Why | Owner |
| --- | --- | --- | --- | --- |
| **Foliage** | Settlement, gather and route captures in all four seasons | **Rework**. **R1: resolved** | The pine and berry swaps read well, including snow-capped pines in winter. Broadleaf dressing trees keep summer green in autumn and winter, so camp 0's winter reads only through the pines (finding 6). **R1 (Job 16):** the broadleaf and green ground-cover materials now turn russet in autumn and dull brown in winter, never pale, and the green ground gets a seasonal tint with winter rime ([review](../reviews/JOB_16_6R_ROUTE_WINTER_REVIEW.md)). | |
| **Snow placement** | Snowline and snowfield captures; bare Splitstone and Embercrest | **Rework**. **R1: resolved** | Snow exists only high on Crown Peaks (findings 1–3), so most players never see winter on the ground. Choose between a lower snowline, a wider snow biome (ridge, and perhaps canyon tops), or a thin seasonal frost layer in the valley. The peaks whiteout also needs more contrast (finding 7). **R1:** the Earthroot snowline drops 130 m (250–365 m), so the end of the camp-to-ridge road is white. Splitstone and Embercrest stay bare (Phase 6 item 2). The winter snow is cooler and darker and sits under a blue-grey winter haze. | **Rework visibility at both Crown Peaks stations.** The amount of white makes the snowline and snowfield hard to see. Snow coverage outside the peaks is still open. |
| **Footsteps** | The `footstep` column against the visible ground | **Keep**. **R1: kept** | Every cue matches its ground: grass in camp, dirt on roads and in Embercrest, stone in Splitstone and the peaks, and snow only on visible snow (the snowfield rows in winter; stone on the bare side). The Phase 6 snow contact precedence holds. **R1:** unchanged; the new Earthroot snow uses the same shared coverage. | |
| **Ambience** | `ambience_bed`, `seasonal_bed` and their weights | **Keep**, with one question. **R1: resolved** | Every station reaches its approved region bed at full weight (0.234, which is 0.36 × the default 65%). The seasonal bed rotates each season at 0.055. Question: should spring birds and summer insects keep playing at 435 m in the snow on Crown Peaks, or should the seasonal bed be gated by region? **R1:** gated by region. Crown Peaks plays only the winter seasonal bed. | |
| **Winter mammoth** | Mammoth captures | **Keep** the model and **rework** the spawn. **R2: resolved** | The model and scale read well in both views. Its spawn sits on bare ground (finding 4). Move it onto snow, or give the ridge snow. **R2:** both. It now waits on full snow about 36 m off `home_ridge_main` below the ridge camp, at the same spot every winter. | |
| **Woolly rhino** | Rhino captures | **Rework** the spawn. **R2: resolved** | It spawns tilted on a steep slope, inside a boulder (finding 5). Pick gentle ground near the anchor. **R2:** it now waits on gentle, clear, snowy ground about 18 m off `forest_ridge_rim` near its Crown Peaks high point. | |
| **Dressing** | Settlement and route captures | **Keep** | Settlement props, rocks and region dressing read well along the route. The frame budget holds (see below). | |
| **Saddles** | Route captures on the deer | **Keep**, owner to check. **R3: reworked the Deer** | The rider sits over the withers in both views. At these distances the strap fit cannot be judged closely, so R3's close sample is the place to look again. **R3 (Job 17):** the close sample showed a flat disc with no straps, half sunk into the coat. The Deer now has a fitted pad, seat and girth (472 triangles). R4 repeats the recipe for the Boar and Triceratops ([review](../reviews/JOB_17_6R_SETTLEMENT_MOUNT_SAMPLE_REVIEW.md)). | |
| **Flyer fit** | Flyer captures | **Keep** | The rider is seated on the Azhdarchid's back without visible clipping. This pose has the highest frame times (34 ms median). **R3:** the close Azhdarchid and Teratorn views confirm the seat. `saddle_flyer` is unchanged. | |
| **Role-gear layering** | Settlement captures; R3's role lineup | **R3: resolved** | The colonists are too small in the camp frames to judge layering, so R3 added a close lineup of 9 roles over the uniform at tiers 1 and 2. The tools, packs and armour sit cleanly. The village fringe hung over the Hunter's capelet and the Shaman's trophy pelt, and now gives way to them. | |

## Frame times

The figures below are per station, across all seasons and both views. They were measured at 1600×900, Forward+ Vulkan, with V-Sync off, on the development PC's AMD integrated GPU. They are the baseline for R1–R4's "within noise" checks.

| Station | Mean of medians (ms) | Worst p95 (ms) |
| --- | --- | --- |
| settlement-camp0 | 23.7 | 37.5 |
| gather-tree-rock | 22.2 | 36.5 |
| route-camp-road | 22.6 | 34.0 |
| route-region-change | 20.7 | 28.5 |
| route-ridge-end | 20.5 | 31.1 |
| snow-line-crown-peaks | 18.5 | 27.0 |
| snowfield-line-crown-peaks | 16.3 | 24.1 |
| bare-splitstone | 17.9 | 26.7 |
| bare-embercrest | 20.8 | 31.9 |
| winter-winter-mammoth-alpha | 18.3 | 26.6 |
| winter-woolly-rhinoceros | 29.5 | 47.7 |
| flyer-fit | 34.0 | 43.9 |

The rhino's single 229 ms maximum came from terrain streaming right after the teleport.

## Limits of this pass

- Every capture is at noon in clear weather on one seed. Evening, night and storm captures are not included.
- The HUD stays on screen, as players see it.
- The colonists keep working during the run, so the camp changes slightly from season to season.
