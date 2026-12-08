# Environment V2: Phase 6 review

**8 December 2026.** Phase 6 of the [environment overhaul](../design/ENVIRONMENT_ASSET_OVERHAUL.md) rebuilds the berry thicket and its six seasons, the eight seasonal deposits and the three pieces of seasonal scenery.

- Phases 0 to 5 are installed and committed (`5a59cfe`, `0a12104`).
- Phase 6 is committed together with this review.

**Owner decision, 8 December.** The owner approved Phase 6, including one bush recoloured for each season, once the floating berries on the thicket bushes were fixed. The fix is below.

All 18 files are now installed: `berry_thicket` in `assets/models/environment/` and the other 17 in `environment/seasonal/`. They are byte-identical to the files the probe and gates tested, and the main checkout is reimported.

## The floating berries, fixed

The first candidates placed each berry on an ideal ellipsoid around its leaf mass. The leaf masses are faceted, with every vertex jittered by up to 30%, so where a facet fell inside that ellipsoid the berry hung in the air beside it.

- Each berry, flower and blossom spray is now seated where a ray from its leaf mass's centre leaves that mass's actual facets, then pulled 1 to 2 cm inside. About half of each berry shows, and none can stand off the leaves.
- The berries grew slightly so the half that shows still reads as fruit: 0.1 m across on the thickets, 0.085 m on the ember berries.
- The same fix applies to all seven thickets, the ember berries and the blossom thicket's loose flowers. Triangle counts are unchanged.
- With the fix in the worktree, the Phase 6 probe (217 checks), `verify_glb_assets` (673), `verify_player_gathering` (88), `verify_living_wilderness` (49) and `verify_solid_props` (51) pass again, each exiting 0 with no `FAIL ` line. The sheets below show the fixed bushes.

## What to review

There are three sheets. The shipped model is on the left, the candidate on the right, and a 1.8 m figure stands between them.

- `tmp/env_v2_review/phase6_berries.png`: the berry thicket and its six seasonal swaps.
- `tmp/env_v2_review/phase6_forage.png`: ember berries, frostcap, fairy ring, fly agaric, blossom thicket and leaf drift line.
- `tmp/env_v2_review/phase6_quarries.png`: flint outcrop, clay pit, ochre seam, salt pan and snow drifts.

| Asset | Where and when | The new model |
| --- | --- | --- |
| `berry_thicket` | The BERRY_BUSH resource, and sparse dressing | A rounded bramble: leaf masses on a crown of woody stems, hung with clusters of red berries on their outer faces, where the Chieftain picks them. |
| The six thicket seasons | Swapped over the thicket by season | The same bush in each season's shipped colours. Spring flowers where the berries hang (pink blossom sprays on the crown of `flora_berry_thicket_spring`). Autumn has bronze leaves and dark berries. `berry_thicket_winter` is frosted white with snow on its upper masses. `berry_thicket_snow`, the usual winter pick, keeps green leaves and red berries under deeper snow. |
| `ember_berries` | Badlands, autumn, food | A low, domed desert shrub on a short twisted trunk, studded with ember-red berry clusters, the ripest fruit glowing orange. |
| `frostcap` | Peaks, winter, food | Frost-split slate slabs crusted with pale reindeer lichen (the food), rimed with ice needles growing out of the cracks. |
| `fairy_ring` | Forest, spring, food | A ring of brown field mushrooms on a mossy patch, with a tall parasol standing inside it. |
| `fly_agaric` | Forest, autumn, no payout | A clutch of fly agarics on a mossy hump: scarlet caps flecked with white warts, from a broad old cap down to a fresh button. |
| `landmark_flint_outcrop` | Ridge, year-round, flint | A worn chalk boulder studded with black flint nodules, some knapped open to glassy edges, with struck flakes in the grass. |
| `clay_pit` | Marsh, year-round, river clay | A shallow pit dug into the bank: a trampled mud rim, a wet clay floor with a seep of water, and cut clay blocks stacked at the lip. |
| `ochre_seam` | Canyon, year-round, red ochre | A dark slate boulder split along a band of red ochre, with an ochre crust on top and crumbly pigment spilled at its foot. |
| `salt_pan` | Shore, year-round, stone | A dried brine flat inside a mud rim: a white crust cracked into raised plates around a last pool of brine, with salt pinnacles. |
| `blossom_thicket` | Forest, spring scenery | A blackthorn in flower: three dark stems lifting a crown of pink and white blossom over a few leaves. |
| `snow_drifts` | Peaks and ridge, winter scenery | Wind-packed drifts, each a long whaleback whose crest leans over to a steep lee face. |
| `leaf_drift_line` | Forest, autumn scenery | Fallen leaves banked by the wind into a low windrow, with loose leaves along its crest. |

## Numbers

| Asset | Class | Triangles, old → new | Draw surfaces | KB, old → new |
| --- | --- | --- | --- | --- |
| Berry thicket | B | 2,056 → 629 | 6 → 6 | 141 → 67 |
| `berry_thicket_spring` | B (seasonal) | 2,056 → 565 | 6 → 6 | 141 → 61 |
| `flora_berry_thicket_spring` | B (seasonal) | 2,276 → 665 | 7 → 7 | 157 → 72 |
| `berry_thicket_autumn` | B (seasonal) | 2,056 → 629 | 6 → 6 | 141 → 68 |
| `flora_berry_thicket_autumn` | B (seasonal) | 2,056 → 629 | 6 → 6 | 141 → 68 |
| `berry_thicket_winter` | B (seasonal) | 2,212 → 769 | 7 → 7 | 152 → 82 |
| `berry_thicket_snow` | B (seasonal) | 2,164 → 769 | 9 → 7 | 152 → 82 |
| Ember berries | C | 2,180 → 482 | 5 → 5 | 147 → 51 |
| Frostcap | C | 804 → 228 | 3 → 3 | 52 → 21 |
| Fairy ring | C | 1,012 → 492 | 3 → 3 | 67 → 42 |
| Fly agaric | C | 1,852 → 300 | 4 → 4 | 124 → 29 |
| Flint outcrop | C | 200 → 280 | 4 → 4 | 17 → 26 |
| Clay pit | C | 524 → 181 | 3 → 3 | 37 → 16 |
| Ochre seam | C | 712 → 300 | 2 → 2 | 48 → 24 |
| Salt pan | C | 324 → 280 | 3 → 3 | 23 → 24 |
| Blossom thicket | C | 352 → 225 | 4 → 4 | 27 → 25 |
| Snow drifts | C | 240 → 132 | 3 → 1 | 25 → 11 |
| Leaf drift line | C | 56 → 90 | 3 → 3 | 6 → 10 |
| **Total** | | **23,132 → 7,645** | | **1,609 → 789 (−821)** |

Installing the 18 shrank `assets/models/environment/` (with `seasonal/`) by 840,528 bytes (about 821 KB), from 5,998,687 to 5,158,159 bytes.

Each candidate carries vertex AO, has no textures, keeps its material names and draws no more surfaces than before. All 18 pass `check_env_budget.py --strict`. The tool files the six thicket seasons under Class C because they sit in `seasonal/`; the probe holds them to the base thicket's Class B, as the plan's rule for seasonal variants requires, and all are within 1,300.

- **Before, nine files broke their budget.** The thicket and its seasons were 2,056 to 2,276 triangles against Class B's 1,300, and ember berries and fly agaric were over Class C's 1,300. Most of it was berries: 1,332 triangles of berries on each thicket, and 1,320 of warts on the fly agaric.
- **Three set pieces grow a little.** The flint outcrop (200 → 280) gains its flint nodules and flakes, the leaf drift line (56 → 90) its loose leaves, and the salt pan's file is 1 KB larger. Set pieces are drawn once each, and all three are far inside Class C.
- **`berry_thicket_snow` and `snow_drifts` draw fewer surfaces.** The shipped snow caps and drifts were separate nodes, each drawing its own `Mat_Snow` surface; the candidates draw the snow as one surface.

**Performance.** The thicket is the only dressing in this phase: 78 placements, so its instances × triangles falls from 160,368 to 49,062. Each BERRY_BUSH resource node draws one thicket at a time (the season layer hides the base), so each costs 565 to 769 triangles instead of 2,056 to 2,276. The deposits and scenery are one copy each. The plan asks for no benchmark in this phase.

## Contracts and fit

The probe `tmp/claude_env_v2_p6_probe.gd` first recorded the installed models in the worktree, after clearing their import caches. It then ran again with the candidates and passed all 217 checks. It loads each model as the game does: `SeasonalSurface.model` from `seasonal/`, and the base thicket through `MeshBuilder.build_environment_mesh` and `RegionalDressing._mesh_parts`.

- **Names.** Every file keeps its name, so `SeasonalSurface.PICKS` and `DEPOSITS`, `WorldMeshBuilder.RESOURCE_MODELS` and the scenery list in `WorldGenerator` load them unchanged. Every file keeps its material names, including the snow thicket's `.001_snow` set, so tint and frost reach them as before.
- **Harvest payouts.** Payouts live in `SeasonalSurface.DEPOSITS` and `PlayerInteraction`, not in the models; no script changes.
- **The season overlay.** `SeasonalSurface.swap_resource` puts a season's thicket in the base thicket's transform and hides the base. Every season is the same bush fitted to the base thicket's bounds, so the season layer covers it exactly; only snow caps and the spring blossom sprays rise above it (to 1.41 m and 1.34 m, as the shipped ones did).
- **Placement and prompts.** Every candidate keeps its shipped footprint, height, base and centre within the probe's tolerances (it is fitted to the shipped bounds). Deposits keep their 1.6 m build clearance, and every deposit stays below its gather prompt at 1.55 m.
- **The flint outcrop's Interact point** stays at the origin.
- **Walkable thickets.** No candidate has collision, as before. The base thicket keeps its dressing radius, height and base within 1 mm, and stays outside `LOW_COVER` with no solid profile, as shipped.

Gate results in the worktree `%TEMP%\cf-envv2-p0`, with the candidates in on fresh imports:

| Gate | What it covers here | Result | Time |
| --- | --- | --- | ---: |
| Phase 6 probe | The contracts above | Passed, 217 checks | — |
| `verify_glb_assets` | Every GLB loads, all 24 seasonal files found | Passed, 673 checks | 27 s |
| `verify_valley_assets` | The valley's model set | Passed, 139 checks | 140 s |
| `verify_player_gathering` | Foraging a berry bush for 5 Food, deposits paying out, season art hidden on felled nodes | Passed, 88 checks | 487 s |
| `verify_seasonal_festivals` | The plan's extra gate: a campaign run through the year's seasons and festivals | Passed, 100 checks | 178 s |
| `verify_living_wilderness` | `berry_thicket_snow` as the winter default; all 8 deposits and 4 scenery props in the live world | Passed, 49 checks | 67 s |
| `verify_solid_props` | Berry bushes stay walkable | Passed, 51 checks | 159 s |
| `verify_campaign_save` | Gathering the frostcap, and keeping it exhausted and the snow thicket shown across save and load | Passed, 400 checks | 246 s |

Every run exited 0 with no `FAIL `, `SCRIPT ERROR` or `Parse Error` line in `console.log` or `stderr.log`.

## Findings

- **The thicket's berries were most of its triangles.** The shipped thicket spent 1,332 of its 2,056 triangles on berries. The candidate draws 16 clusters of three faceted berries in 384, large enough to read as the harvest from the Chieftain's camera, each seated on the leaves (see the fix above).
- **Snow surfaces merged.** As noted above, `berry_thicket_snow` drops from 9 surfaces to 7 and `snow_drifts` from 3 to 1.
- **Stale import caches.** As in earlier phases, every swap deleted the `.godot/imported` entries for the 18 files and reimported before the probe or a gate ran.

## Tooling added in this phase

In `generate_environment_v2.py`:
- `build_berry_thicket(slug)`: builds the base thicket and every season from `BERRY_SEASONS`, the shipped colours of each.
- `fit_map`: `fit_box` that also returns its mapping, so the snow caps and blossom sprays are placed on the fitted bush.
- `mushroom` (a stem, domed cap and gill underside), `wart`, `leaf` (a fallen leaf of 2 triangles) and `on_clump`.
- The 18 builders, registered under `# Phase 6`, with `PHASE6` listing them and `SUBDIR` sending all but the base thicket to `seasonal/`.

## Decisions for the owner

All settled on 8 December: the look (with the berries seated on the leaves), and the seasons as one bush in each season's colours.

## Open items carried forward

- Whether the plan's instances × triangles guard is measured per phase or cumulatively (unanswered since Phase 0).
- Deleting `landmark_hollow_bark_cave.glb`, `world_crossing_stone_causeway.glb` and `world_crossing_timber_deck.glb` during reclamation (the last two approved in Phase 2).
- A trunk collider for the Dawnroot.
- The optional 5-triangle trim on the dense-forest outcrop.
- Phase 7, cave dressing, is optional in the plan and waits for the owner's word.
