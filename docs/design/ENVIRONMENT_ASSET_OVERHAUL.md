# Environment asset overhaul

**Status on 8 December 2026.** Planned. The owner assigned the environment assets to Claude, while another agent overhauls the settlement and building assets ([settlement overhaul](SETTLEMENT_ASSET_OVERHAUL.md)). Every phase ends in its own review, and no phase starts until the owner approves the one before it. The jobs list resumes after both overhauls and the [asset space reduction](ASSET_SPACE_REDUCTION.md).

## Scope

The scope covers 114 GLBs: 54 in `assets/models/environment/`, 24 in `environment/seasonal/` and 36 cave dressing pieces. The 30 settlement props are excluded because the settlement overhaul owns them. Cave creatures and the deep-dweller tribe are also excluded.

| Group | Count | Triangles today | Where it appears |
| --- | ---: | --- | --- |
| Regional dressing | 28 | 116–2,104 | `RegionalDressing` places about 108,000 instances as MultiMesh batches |
| Landmarks, caches and resource props | 14 | 136–1,360 | `WorldSites` and `WorldGenerator`, one copy each |
| Shrines and ritual sites | 6 | 1,420–2,316 | `WorldSites`, with the `State_*` contract |
| River crossings | 3 | 408–2,100 | Authored fords |
| Seasonal swaps and deposits | 24 | 56–2,276 | `SeasonalSurface` |
| Hollow Jaw crags | 3 | 280–616 | The Hollow Jaw landmark |
| Cave dressing (optional final phase) | 36 | not yet audited | Cave interiors |

## Triangle budget

**Decision.** The budget applies to each visible state, matching the settlement rule. Only the active `State_*` or `Stage_*` node is drawn, so hidden states cost file bytes and memory but no frame time. Each review also reports the whole-file triangles and bytes.

A single cap does not fit the environment. Regional dressing is drawn by the thousand, so its triangles are multiplied. The meadow tuft alone is placed 22,508 times. The budget is therefore set by how many copies the world places:

| Class | Members | Budget per visible state | Today |
| --- | --- | --- | --- |
| **A. Mass dressing** (over 1,000 placements) | Ground cover, scree, outcrops, canopy giant, oak, alder, windbent pine | Ground cover ≤ 200, rocks ≤ 400, trees ≤ 600 | Marsh hummocks 948 × 4,167, wind turf 860 × 4,076, reed fans 720 × 4,037 |
| **B. Sparse dressing** (under 1,000 placements) | Understory yew, berry thicket, cobble shelf, willow sedge, root knees, split boulder, moss limestone, hollow log | ≤ 1,300 | Yew 2,104, berry thicket 2,056 |
| **C. Set pieces** (one copy per site) | Landmarks, shrines, ritual sites, crossings, crags, seasonal deposits | ≤ 1,300 per state, and ≤ 250 KB per file | Shrine cairn 2,316 over three states |

**Performance guard.** Across all regional dressing, instances × triangles is about 41.5 million today. A phase may not raise that total, and Classes A and B must lower it. Phases 3–5 run the travel and settlement frame benchmarks before and after. Each must stay within 0.5 ms of its baseline median GPU time.

**Headroom.** The V2 character, building and prop rollout (`71ee6c2`) already raised campaign start by 26% and frame time at the start position by 12% ([test time review](../reviews/TEST_TIME_REVIEW.md)). The environment pass should give some of that back, not add to it.

**Draw surfaces.** `RegionalDressing` draws every material surface of a dressing model once per MultiMesh batch, and there are about 4,265 batches. A Class A or B model may therefore never have more material surfaces than the model it replaces, and its material names stay the same so the regional tint and frost rules still apply. Set pieces are drawn once each and may add a surface where it earns its place.

**Seasonal variants** share their base item's class. Every season of an item must fit the same budget.

## Phases

Each phase is sized for one sitting of review. It covers at most about 15 GLBs and produces one comparison sheet.

| Phase | Assets | Contract to preserve | Extra checks |
| --- | --- | --- | --- |
| **0. Pilot and tooling** | One rock (`rock_peaks_frost_chert`), one tree (`flora_valley_oak`) and one landmark (`landmark_ochre_wall`) | Names, scale and footprint | Agree on the look before scaling up |
| **1. Landmarks and caches** | 10 `landmark_*` pieces, `obsidian_cache`, `antler_beacon`, `resource_heartwood`, `resource_river_clay` | `landmark_<id>` names, approach clearance and the cache interact point | `verify_world_systems` landmark checks |
| **2. Shrines, ritual sites and crossings** | 3 bone-shrine and 3 ritual-site variants, 3 `world_crossing_*` pieces | `State_Armed`, `State_Dormant`, `State_Spent`, `TierMark_1–3`, `Interact`, `FX_Activate`, `Collider_1/2`, and the ford deck heights | `verify_shrine_encounter`, `verify_o10_crossings` |
| **3. Rocks and the crossing mat** | 8 `rock_*` pieces, `moss_limestone` and the 3 Hollow Jaw crags (cooled lava and sandstone chips are low cover, in Phase 5). Also `world_crossing_shingle_mat`, moved from Phase 2: a large mat that can be laid repeatedly as paths, including through shallow walkable water, which keeps the FordShingle palette materials | The `SolidProps` footprint below knee height for each blocking rock | `verify_solid_props`, plus the travel benchmark |
| **4. Trees and logs** | Canopy giant, oak, alder, windbent pine, understory yew, hollow log, and the 7 seasonal pine swaps | Trunk radii in `SOLID_TRUNKS`, the harvest roots for the swing and fell, and the silhouette of every `WorldSites.REGIONAL_SKIN` tree (it skins the wooden site blockouts) | `verify_player_gathering`, `verify_solid_props`, plus the travel and settlement benchmarks |
| **5. Ground cover** | Tussock, meadow tuft, fern cluster, reed fans, wind turf, alpine cushion, marsh hummocks, root knees, riverbank reeds, willow sedge, cooled lava, sandstone chips | Walkable low cover, wind yaw and view ranges | The travel benchmark. This phase carries most of the performance risk |
| **6. Seasonal deposits and harvestables** | 7 berry thickets (the base and its 6 seasonal variants), ember berries, frostcap, fairy ring, fly agaric, flint outcrop, clay pit, ochre seam, salt pan, blossom thicket, snow drifts, leaf drift line | `SeasonalSurface.PICKS` and `DEPOSITS` names, harvest payouts | `verify_player_gathering`, `verify_seasonal_festivals` |
| **7. Cave dressing (optional)** | Cave entry and light, sound and lore, traversal and shrine pieces | Torch sockets, lore-wall IDs and the Hollow Jaw layout | `verify_cave_expedition`, `verify_cave_threshold` |

**Order.** The set pieces come first because they show the most change for the least performance risk. Ground cover comes last among the dressing classes because it multiplies the most.

## Tooling (Phase 0)

- **Library.** `prehistoric_arch_v2.py` has stone, timber, lashing, horn and thatch primitives but no foliage. Phase 0 adds `prehistoric_env_v2.py` alongside it, with a leaf clump, grass fan, layered rock strata and root flare. It keeps the same palette, vertex AO bake and export rules.
- **Generators.** Most environment GLBs came from prototype agents and have no generator in this repository. Each phase adds a generator under `tools/assets/` that rebuilds its whole group, so later edits are reproducible.
- **Budget checker.** Phase 0 adds an environment checker that reads the glTF JSON. It reports triangles for each `State_*` node and the whole file, the bytes, `COLOR_0`, embedded textures and colliders. It also reports instances × triangles for Class A and B from the dressing's own counts.
- **Review sheet.** A Blender render shows the old and new versions side by side with identical lighting, labels and a scale figure. In-game captures are added when the capture path works; on 8 December every Forward+ capture on the development PC came back garbled.

## Review package for each phase

1. A before/after sheet, one row per asset.
2. A table with each asset's old and new triangles per state, whole-file triangles, bytes, and for dressing the instances × triangles.
3. The environment folder's byte change. A phase should not grow the folder overall.
4. The gate results: `verify_glb_assets`, `verify_valley_assets` and the phase's extra checks. Phases 3–5 add the benchmark medians.
5. Anything deferred to a later phase.
