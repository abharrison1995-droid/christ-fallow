# Environment V2: Phase 4 review

**8 December 2026.** Phase 4 of the [environment overhaul](../design/ENVIRONMENT_ASSET_OVERHAUL.md) rebuilds the trees and the hollow log, and the seven seasonal pine swaps. It is ready for the owner's review.

- The 13 candidates are staged in the gitignored `tmp/env_v2_staging/` (the seasonal pines in `tmp/env_v2_staging/seasonal/`) and are **not installed**.
- The 12 Phase 3 rocks the owner approved are installed in `assets/models/environment/`.
- Nothing is committed.

**Owner decision, 8 December.** Phase 4 is approved except for two spring pines. `pine_spring` and `windbent_pine_spring` had odd white shapes on their boughs, and the owner asked for them to change. The other 11 candidates are installed in `assets/models/environment/` (the four seasonal ones in `seasonal/`), byte-identical to the files the gates tested, and the main checkout is reimported. This includes the refit oak, the trunks meeting their solids, and the seasonal pines as the windbent pine in each season's colours. The two spring pines are reworked below and wait for the owner's look. They are staged, not installed.

## The two spring pines, reworked

The first candidates stood pale cones on the outer tufts: thin candles 0.38 m tall on `pine_spring`, and blossom 0.26 m tall on `windbent_pine_spring`. Both read as odd white shapes. I also tried flat flecks lying on the boughs. They read as scattered white and grey triangles, so I dropped them.

In the shipped trees, the pale material is nearly invisible on the boughs, and the one place it shows is a small pale cap at the leader. The reworked pair follows that:
- The boughs carry no extra shapes.
- The tip of the leader takes the season's pale material (`Mat_SeasonAccent` or `Mat_Blossom`) as a single new candle.
- The rest is the windbent pine in the shipped spring greens.

Both keep their five surfaces and material names. Each is now 476 triangles, the same as the base pine.

- Sheet: `tmp/env_v2_review/phase4_spring_rework.png`, shipped on the left and the rework on the right.
- `flora_windbent_pine_spring` keeps its approved pink blossom. The generator still rebuilds it, and the installed base and autumn and winter pines, byte for byte.
- With the rework in the worktree, the Phase 4 probe (151 checks), `verify_glb_assets` (673) and `verify_world_systems` (277) pass again, each exiting 0 with no `FAIL ` line.

**Owner decision, 8 December.** The reworked spring pines are approved. Both are installed in `assets/models/environment/seasonal/`, byte-identical to the files the gates tested, and the main checkout is reimported. All 13 Phase 4 files are now installed.

## What to review

There are two sheets. The shipped model is on the left, the candidate on the right, and a 1.8 m figure stands between them.

- `tmp/env_v2_review/phase4_trees.png`: the canopy giant, oak, alder, windbent pine, understory yew and hollow log.
- `tmp/env_v2_review/phase4_seasonal_pines.png`: the seven seasonal pine swaps.

| Asset | The new model |
| --- | --- |
| `flora_forest_canopy_giant` | A towering broadleaf. A buttressed, mossy-dark foot runs up into a bare bole, which forks into three great limbs under a broad two-tier crown. A lower limb has snapped to a pale stub. |
| `flora_valley_oak` | The approved Phase 0 pilot, with a stouter bole. See "The oak pilot". |
| `flora_valley_forked_alder` | A black alder. Its bole forks into two leaning leaders with the gap open between them, with a rounded crown lobe on each and a lower mass on a side limb. |
| `windbent_pine` | A wind-sheared pine. The trunk leans downwind, and six tiers of drooping needle pads step out to windward, with bare snags on the windward side and a small spire. See "The windbent pine". |
| `flora_forest_understory_yew` | A dark, shade-tolerant yew: a fluted trunk inside four tiers of dense foliage in two greens, under a rounded crown. |
| `flora_forest_hollow_log` | A fallen, hollow trunk. Its bark shell is open at both ends to pale wood inside, and the downhill end splinters. Moss mantles and cushions sit on top, with two snapped branches and three bracket fungi. |
| The seven seasonal pines | The same tree as the new `windbent_pine`, in each season's shipped colours. See "The seasonal pines". |

**The windbent pine.** The shipped pine's trunk is slimmer than the 0.32 m solid the Chieftain bumps into (0.28 m through the body band). The candidate's bole averages 0.30 m and runs straight up through the first 1.3 m. It then leans downwind, so the worked-tree marks wrap it. The shipped pine had root flares sprawling across the ground. The candidate has a flared foot instead, so the tribe stake that marks a worked tree stands clear of the bark.

**The seasonal pines.** The shipped seasonal pines were seven different models, from 816 to 1,520 triangles. All seven are now the windbent pine itself, so a swap changes the season and not the tree. They keep each season's materials and colours:

- Spring: pink blossom on `flora_windbent_pine_spring`, and a pale candle at the leader on the other two (reworked, see above).
- Autumn: the shipped bronze and ochre needles.
- Winter: snow caps on the upper boughs and a windward drift.

## Numbers

| Asset | Class | Triangles, old → new | Draw surfaces | KB, old → new |
| --- | --- | --- | --- | --- |
| Canopy giant | A tree | 228 → 213 | 5 → 5 | 24 → 24 |
| Oak (refit) | A tree | 370 → 370 | 4 → 4 | 33 → 33 |
| Forked alder | A tree | 568 → 293 | 3 → 3 | 50 → 29 |
| Windbent pine | A tree | 816 → 476 | 4 → 4 | 55 → 44 |
| Understory yew | B | 2,104 → 461 | 3 → 3 | 196 → 47 |
| Hollow log | B | 420 → 314 | 3 → 3 | 39 → 27 |
| `pine_spring` (reworked) | A (seasonal) | 992 → 476 | 5 → 5 | 68 → 45 |
| `flora_windbent_pine_spring` | A (seasonal) | 1,520 → 568 | 5 → 5 | 103 → 54 |
| `windbent_pine_spring` (reworked) | A (seasonal) | 1,212 → 476 | 5 → 5 | 82 → 45 |
| `windbent_pine_autumn` | A (seasonal) | 816 → 476 | 4 → 4 | 55 → 44 |
| `flora_windbent_pine_autumn` | A (seasonal) | 816 → 476 | 4 → 4 | 55 → 44 |
| `flora_windbent_pine_winter` | A (seasonal) | 1,344 → 596 | 5 → 5 | 91 → 57 |
| `windbent_pine_winter` | A (seasonal) | 1,076 → 596 | 5 → 5 | 73 → 57 |
| **Total** | | **12,302 → 5,791** | | **924 → 550 (−374)** |

All 13 pass `check_env_budget.py --strict`. Each carries vertex AO, has no textures, and keeps its old surface count and material names. The pine, its seasons, the giant, the oak and the alder are within the 600-triangle Class A budget. The yew and the log are within Class B's 1,300. The budget tool files the seasonal pines under Class C (1,300) because they sit in `seasonal/`. The probe holds them to the pine's 600, as the plan's rule for seasonal variants requires.

**Performance.** Across the trees and the log, instances × triangles falls from about 10.92 million to 8.49 million (−22.2%), using the placement counts from the 30 November dressing audit. Every Class A and Class B asset falls or holds:

| Asset | Placements | Instances × triangles, old → new |
| --- | ---: | --- |
| Canopy giant | 21,144 | 4,820,832 → 4,503,672 |
| Oak | 4,754 | 1,758,980 → 1,758,980 |
| Forked alder | 1,547 | 878,696 → 453,271 |
| Windbent pine | 3,396 | 2,771,136 → 1,616,496 |
| Understory yew | 322 | 677,488 → 148,442 |
| Hollow log | 23 | 9,660 → 7,222 |

The oak holds at 370 triangles, the count the owner approved for the Phase 0 pilot. It is the only Class A asset that does not fall. The seasonal pines are not in the dressing audit: they replace the base pine's visuals while their season lasts, so each one now costs the same as the base pine instead of up to 1.9 times as much.

**Benchmarks.** `benchmark_campaign_frames` ran in real time in the same worktree, with the installed models and with the candidates, after clearing the import caches each time.

Travel, one run each:

| Measure (median) | Before | After |
| --- | ---: | ---: |
| Viewport GPU | 20.48 ms | 20.60 ms |
| Wall frame | 26.68 ms | 26.59 ms |
| Visible primitives | 221,088 | 220,522 |
| Shadow primitives | 98,748 | 94,157 |
| Visible draw calls | 115 | 115 |

Settlement, three runs each:

| Run | GPU before | GPU after | Visible draw calls, before / after | Visible primitives, before / after |
| --- | ---: | ---: | --- | --- |
| 1 | 40.23 ms | 41.17 ms | 976 / 990 | 712,780 / 716,584 |
| 2 | 39.63 ms | 39.37 ms | 964 / 956 | 705,716 / 699,407 |
| 3 | 40.04 ms | 40.26 ms | 953 / 933 | 695,820 / 704,377 |
| **Median of runs** | **40.04 ms** | **40.26 ms** | | |

Both scenarios are within the plan's 0.5 ms GPU guard: travel moved +0.11 ms and settlement +0.22 ms.

The first settlement pair alone read +0.95 ms, which would have failed the guard. I ran it twice more each way before trusting it. The settlement scenario simulates the camp, so the scene drawn changes from run to run: visible draw calls ranged from 933 to 990 though no model changed its surface count, and the three shipped runs alone spread by 0.6 ms. The first candidate run drew the most of any run, and the other two candidate runs sit inside the shipped spread. The trees are a small part of that camp scene. In travel, where they fill the view, shadow primitives fall by 4.6% and GPU time holds.

## Contracts and fit

The probe `tmp/claude_env_v2_p4_probe.gd` first recorded the installed models in the worktree, after clearing their import caches. It then ran again with the candidates and passed all 151 checks. Every measurement is read through the game's own loaders: `MeshBuilder.build_environment_mesh`, `RegionalDressing._mesh_parts`, `WorldSites` and `SeasonalSurface`.

- **Trunk radii (rule 1).** Each tree's visible trunk, averaged over five slices from 0.3 to 1.2 m, matches its `SOLID_TRUNKS` radius within 12%, with its centre within 8 cm of the solid's axis:

  | Tree | Solid | Shipped trunk | Candidate trunk |
  | --- | ---: | ---: | ---: |
  | Canopy giant | 0.55 | 0.551 | 0.606 |
  | Oak | 0.38 | 0.301 | 0.404 |
  | Forked alder | 0.28 | 0.228 | 0.297 |
  | Windbent pine | 0.32 | 0.280 | 0.300 |
  | Understory yew | 0.22 | 0.198 | 0.239 |

  The shipped oak and alder were 0.05 to 0.08 m slimmer than their solids, and the pine and yew 0.02 to 0.04 m, so the Chieftain stopped short of their bark. Every candidate now meets its solid. The giant reads 0.606 m because its buttress fins reach into the lowest slice; above them its bole is 0.57 to 0.59 m.
- **The hollow log's block (rule 2).** The log keeps the `SOLID_BLOCKS` profile `RegionalDressing` fits below knee height, within 3 cm: half-size 1.30 × 0.45 m, centred at (0.07, −0.01), 1.17 m tall.
- **The harvest roots (rule 3).** The windbent pine is also the TREE resource node the Chieftain swings at and fells.
  - The `WorkedMark` band (radius 0.27 to 0.29 m, from 0.88 to 1.22 m up) now wraps the trunk. At 0.9, 1.05 and 1.2 m the bark averages 0.25 to 0.26 m from the axis and reaches 0.26 to 0.28 m, centred within 3 mm, so the band sits just outside it all round. On the shipped pine the bark reached 0.39 to 0.43 m, 0.15 to 0.21 m off centre. See Findings.
  - The `ChopNotch` at the front of the trunk, 0.5 m up, meets the bark 0.266 m out, inside the notch's 0.09 to 0.31 m reach (shipped: 0.231 m). The trunk's flat face points at the notch.
  - The `TribeStake` stands 0.335 m clear of the bark and roots (shipped: 0.278 m).
  - `SolidProps.NODE_BODIES["TREE"]` still equals the pine's 0.32 m trunk solid.
- **Skin silhouettes (rule 4).** `WorldSites._regional_skin` replaces the wooden prism at each site's tree blockout with the region's tree: the oak at home, the canopy giant in the forest, the alder on the shore, and the pine on the ridge. For the giant, oak, alder and pine, the cross-section at seven heights, normalised to the visible bounds, stays within 0.2 of the shipped model's (worst: giant 0.17, alder 0.16, pine 0.13, oak 0.06). Built through `_regional_skin`, each skin keeps its height span, its crown stays within 12% of the shipped crown, and its trunk lands inside the prism's collider:

  | Site | Tree | Scale, shipped → candidate | Trunk offset from the collider centre, shipped → candidate |
  | --- | --- | --- | --- |
  | Home | Oak | 1.524 → 1.523 | (−0.06, 0.09) → (−0.03, −0.03) |
  | Forest | Canopy giant | 0.895 → 0.900 | (0.03, 0.00) → (−0.13, 0.05) |
  | Shore | Forked alder | 1.549 → 1.521 | (0.03, −0.27) → (0.05, −0.07) |
  | Ridge | Windbent pine | 1.228 → 1.265 | (0.28, 0.15) → (0.10, 0.11) |

  In the cave landmark plans, the pines and yews keep their fitted heights and trunk origins, and their footprints stay within 15% of the shipped ones (the yews are 5 to 7% wider). The forest cave's hollow log keeps its footprint within 5%.
- **The seasonal swap (rule 5).** `SeasonalSurface` puts the seasonal pine on a `SeasonVisual` layer in the base pine's transform and touches only its `MeshInstance3D` children. Each candidate loads from `environment/seasonal/` with meshes and no collision, keeps its materials and surface count, and has the base pine's trunk within 1 cm, its base and its height. `verify_glb_assets` still finds all 24 seasonal GLBs.

Gate results in the worktree `%TEMP%\cf-envv2-p0`, with fresh imports:

| Gate | Result | Time |
| --- | --- | ---: |
| Phase 4 probe | Passed, 151 checks | — |
| `verify_player_gathering` | Passed, 88 checks | 167 s |
| `verify_solid_props` | Passed, 51 checks | 131 s |
| `verify_glb_assets` | Passed, 673 checks | 10 s |
| `verify_cave_threshold` | Passed, 194 checks | 138 s |
| `verify_world_systems` | Passed, 277 checks | 141 s |
| `verify_o10_crossings` | Passed, 50 checks | 240 s |

Every run exited 0 with no `FAIL `, `SCRIPT ERROR` or `Parse Error` line. The only `ERROR` lines are the usual exit-time leak report and the shader-cache save line earlier baselines also log. The world-systems run logs the same 85 leak warnings as earlier baselines.

The canyon caves keep their dark openings. Every cave mouth sees as many sight lines on the void as in Phase 3:

| Cave | Sight lines on the void |
| --- | ---: |
| Hollow Jaw | 44 |
| Real flat | 43 |
| Real uphill | 43 |
| Real downhill | 47 |
| Real cross-slope | 44 |
| Hollow Bark Cave | 43 |
| Stonehand Cave | 47 |
| High Throat Bone Cave | 39 |

## Findings

- **The oak pilot failed rule 1.** The Phase 0 pilot's bole averaged 0.30 m through the body band, against the 0.38 m solid. The Chieftain stopped 8 cm short of its bark. See "The oak pilot".
- **The shipped canopy giant's rotated nodes inflated its in-game bounds.** As with the dense-forest outcrop in Phase 3, `RegionalDressing._mesh_parts` takes each part's bounds as the transformed AABB. The shipped giant read 5.64 × 8.10 × 5.38 m in game, against 4.94 × 7.99 × 4.61 m of visible tree. The candidate has no rotated nodes, so its game bounds are its visible size: 4.94 × 8.06 × 4.29 m. The forest skin fits a tree to its height, so its scale barely moves (0.895 → 0.900). The forest site's skin bounds shrink from 5.0 × 4.8 m to 4.4 × 3.9 m, but that is the inflation going, not the tree: the visible crown is within 7% of the shipped one. The probe compares visible sizes, from vertices, for this reason.
- **The shipped pine's worked marks floated off its trunk.** `PlayerGathering` puts the `WorkedMark` band at radius 0.27 to 0.29 m around the TREE node's origin. The shipped pine's trunk sits off that axis and is lumpier, so its bark bulged out to 0.39 to 0.43 m on one side, through the band, while the band stood clear of the bark on the other (the trunk's centre sat 0.15 to 0.21 m off the axis). The candidate's trunk is round and centred through that height, so the band wraps it.
- **Stale import caches.** As in Phase 3, every swap deleted the `.godot/imported` entries for the 13 files and reimported before a probe or gate ran.

## The oak pilot

The owner approved `flora_valley_oak` as the Phase 0 pilot. Its crown, limbs, triangle count, materials and colours are unchanged. To pass rule 1, its bole is refit: it starts at 0.45 m instead of 0.31 m, with a gentler root flare, and the snapped stub moves above the body band so the bark the Chieftain meets stays a clean ring. Its visible trunk now averages 0.404 m against the 0.38 m solid, centred within 5 cm. On the sheet, the old model on the left is the pilot as installed.

## Tooling added in this phase

- In `generate_environment_v2.py`:
  - `trunk_rings`: a trunk of horizontal rings, one material per band, with a root flare, buttress fins and fluting. Its axis follows the spine, so the bark the solid sits in stays centred.
  - `limb`: an open-rooted, capped branch.
  - `needle_pad`: a drooping, tufted pine bough with a lit upper face and a shaded rim.
  - `bud`: a 4-triangle cone for spring candles and blossom.
  - `drape`: a moss mantle laid over a log.
  - The seasonal pines are built from the base pine by `build_windbent_pine(slug)` and written to `seasonal/`.
- Scratch measurement scripts (not in the repo): `trunk_profile.py` prints the bark cross-sections in Blender, and `band_profile.py` prints the probe's silhouette bands for a pair of models.

## Decisions for the owner

1. Approve the Phase 4 look, or name changes.
2. Approve the refit oak, with its stouter bole matching the 0.38 m solid.
3. Approve the seasonal pines as the windbent pine in each season's colours, instead of seven separate models.
4. Approve the trunks now meeting their solids. The Chieftain stops at the bark of the oak, alder, pine and yew instead of a few centimetres short of it.

Still open from earlier phases:

- whether to measure the instances × triangles guard cumulatively across phases
- deleting `landmark_hollow_bark_cave.glb`
- a Dawnroot trunk collider
- the optional 5-triangle trim on the two Phase 3 outcrops

Once approved, the 13 files go into `assets/models/environment/` (the seasonal pines into `seasonal/`), byte-identical to the files the gates tested, and the main checkout reimports them. Phase 5 does not start until the owner says so.
