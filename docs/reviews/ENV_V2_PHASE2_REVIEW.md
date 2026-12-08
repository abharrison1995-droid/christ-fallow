# Environment V2: Phase 2 review

**8 December 2026.** Phase 2 of the [environment overhaul](../design/ENVIRONMENT_ASSET_OVERHAUL.md) rebuilds the three bone shrines, the three ritual sites and the ford palette. It is ready for the owner's review.

- The candidates are staged in the gitignored `tmp/env_v2_staging/` and are **not installed**.
- The 12 Phase 1 assets the owner approved are now installed in `assets/models/environment/`.
- Nothing is committed.

**Owner decision, 8 December.** The six shrines and ritual sites are approved and installed. Deleting the unused causeway and timber deck during space reclamation is also approved. The ford palette swatch was **not** approved. `world_crossing_shingle_mat` must stay a large mat that can be laid repeatedly to make paths, including paths through shallow walkable water. It moves to Phase 3, where it gets a full rebuild, and the shipped file stays in place until then.

## What to review

There are two sheets: `tmp/env_v2_review/phase2_bone_shrines.png` and `tmp/env_v2_review/phase2_ritual_sites.png`. Each shrine gets three rows, Armed, Dormant and Spent. The shipped model is on the left, the candidate on the right, and a 1.8 m figure stands between them. The last row is the ford palette swatch.

Each shrine shows three states in the game:

- **Armed:** the encounter is ready. Fire burns, signs and skull eyes glow, and one to three tier marks show how many times it has been cleared.
- **Dormant:** it is recharging. The same monument stands with a cold hearth and dull red-ochre signs.
- **Spent:** cleared for good. The monument lies in ruins.

| Asset | The new model |
| --- | --- |
| `bone_shrine_cairn` | A corbelled limestone cairn on a broad plinth. Two mammoth tusks bound in red hide curl up from the plinth to frame an altar ledge with an ember basin. A horned skull and two smaller skulls stare from the cairn's face above a painted panel, and hide streamers hang from the capstone. **Spent:** the cairn has tumbled to its plinth. One tusk is snapped and the other lies on the ground among the fallen skulls and ribs. |
| `bone_shrine_rib_arch` | Two pairs of mammoth ribs rise from mossed stone sockets and meet in a hide-bound arch. A great horned skull hangs from the apex over an altar piled with skulls, and an ember basin stands before the altar. Bone charms dangle from the ribs. **Spent:** the front ribs lie collapsed, only stumps of the back pair stand, and the altar is split in two. |
| `bone_shrine_skull_pole` | A dark timber pole on a two-step basalt dais, ringed by leaning basalt teeth. Two skulls are impaled up the pole and a horned skull crowns it. A crossbar carries bone charms and hide cords, and an ember basin stands at the foot. **Spent:** the pole has snapped and its upper half lies across the dais. The crossbar and skulls are on the ground and three teeth have fallen. |
| `ritual_site_hearth_monolith` | A tall basalt monolith with a dressed slate face carved with a spiral. Slate ward slabs lean against its sides, and it stands on flagstones behind a great hearth ring. Two flanking ward stones carry trident signs. Hide-streamered stakes, an antler and a skull lie as offerings. **Spent:** the monolith has toppled and broken in two, and the hearth stones are scattered. |
| `ritual_site_ring` | Eight standing stones in two arcs. One pair carries a lintel, two inner faces carry signs, and a skull rests on an offering slab at the back. The central hearth sits flush with the ground, so the centre stays walkable as before. **Spent:** four stones and the lintel have fallen and the hearth is scattered. |
| `ritual_site_timber_gate` | Two dark timber posts with ochre bands rise from scorched ochre-stone footings, each crowned with an antler. A lashed lintel carries a horned skull. Red hide banners hang inside the gateway, which stays open to walk through, and ember basins burn on the footings. **Spent:** the lintel lies across the threshold. One post is a splintered stump and the other leans out of its scattered footing. |
| `world_crossing_shingle_mat` | A small river-sand swatch with chalk, slate and warm-stone pebbles. See "The ford palette" below. |

**Tier marks.** `TierMark_1` and `TierMark_2` are slate marker stones at the front corners, each with a glowing sign. `TierMark_3` is a flame crowning the monument; on the ring it is a tall bonfire rising from the hearth.

**Scale.** The shipped states hang on a tilted, offset node, so their rubble spreads 6.6–9.9 m wide and dips up to 1.4 m below ground. Each candidate stands upright on the ground. Its Armed state spans 4.1–6.2 m, close to its collider boxes, and stands 3.8–5.9 m tall. The shrines therefore look tighter than before: what you see now matches what blocks you.

## Numbers

Triangles count every mesh drawn in a state, including its tier marks.

| Asset | Armed, old → new | Dormant | Spent | Draw surfaces (Armed, Dormant, Spent) | KB, old → new |
| --- | --- | --- | --- | --- | --- |
| Cairn | 1,000 → 1,229 | 812 → 997 | 492 → 702 | 14 → 16, 5 → 9, 4 → 6 | 226 → 164 |
| Rib Arch | 908 → 1,241 | 732 → 985 | 396 → 661 | 13 → 16, 5 → 8, 4 → 5 | 200 → 157 |
| Skull Pole | 832 → 1,132 | 644 → 876 | 296 → 672 | 14 → 15, 4 → 7, 4 → 5 | 180 → 151 |
| Hearth Monolith | 652 → 1,190 | 464 → 874 | 292 → 525 | 12 → 18, 4 → 10, 3 → 8 | 151 → 156 |
| Ring | 952 → 1,091 | 704 → 735 | 576 → 472 | 14 → 16, 6 → 8, 6 → 7 | 230 → 143 |
| Timber Gate | 728 → 1,171 | 528 → 951 | 316 → 639 | 14 → 15, 4 → 8, 3 → 6 | 163 → 152 |
| Ford palette | 2,100 → 265 | | | 4 → 4 | 213 → 24 |
| **Total** | | | | | **1,362 → 945 (−417)** |

**Budget and performance.** Every shrine is a Class C set piece and only one state shows at a time. The heaviest state is the Rib Arch's Armed state at 1,241 of 1,300 triangles. All seven files pass `check_env_budget.py --strict`: each carries vertex AO, has no textures, and is under 250 KB. The game places only a handful of shrines, so the extra triangles don't multiply. The added surfaces are for fire, glowing signs and dull signs on one-off set pieces, which the plan's draw-surface rule allows.

**Folder size.** Phase 2 gives back 417 KB, more than Phase 1 added (269 KB). Two changes do it:

- Armed and Dormant now draw the same structure mesh, so each file stores it once. Each state's own details live in small child meshes: `Armed_Fire` holds the fire, glowing signs and eyes, and `Dormant_Ash` holds the cold logs and dull signs.
- The ford palette shrinks to a swatch.

## Contracts and fit

The probe `tmp/claude_env_v2_p2_probe.gd` ran in a throwaway worktree holding the candidates. It loads every shrine through the game's own `WorldMeshBuilder` and passed all 291 checks:

- Each shrine passes `WorldSites._has_shrine_contract`, so the game uses the model and not the primitive blockout.
- The `Interact` and `FX_Activate` points and every convex collider box are exactly as shipped. This includes the ring's and the gate's two side colliders, which keep their centres walkable. No collider mesh is drawn.
- `State_Armed`, `State_Dormant` and `State_Spent` sit at the top level. `TierMark_1` to `TierMark_3` and the 6.5 m `ShrineLight` sit under `State_Armed`, with the same colour, power and position as before.
- The tier marks stack cumulatively at ranks 1 to 3, as `update_shrines` shows them.
- Each state is within 1,300 triangles, sits on the ground, carries vertex AO and uses it as albedo. Only the Armed state has emissive materials.
- The Ember and Flame materials keep their emissive strengths of 1.425 and 2.4.

Gate results in the same worktree:

| Gate | Result | Time |
| --- | --- | ---: |
| `verify_glb_assets` | Passed, 673 checks | 10.5 s |
| `verify_o10_crossings` | Passed, 50 checks: all seven fords, the shingle and the mounted crossing | 237.5 s |
| `verify_world_systems` | Passed, 277 checks, including "Live World Map and model report Dormant" and the cumulative tier markers at tiers 1–3 | 146.1 s |
| `verify_shrine_encounter` | Passed, 45 checks. The plan lists this gate, but it tests the Hollow Jaw cave shrine, which uses its own models and none of these | 79.4 s |

The only `ERROR` lines are the usual exit-time leak report. The world-systems run logs the same 85 leak warnings as the Phase 1 run and earlier baselines.

## The ford palette

Only `FordShingle._palette()` loads `world_crossing_shingle_mat.glb`. It instantiates the file, reads the albedo of the `chalk stone`, `slate` and `warm stone` materials, and blends them into the colours of its procedural ford stones. The shipped file's 2,100 triangles are never drawn. The swatch keeps those material names and their shipped colours, so the fords look the same. The probe compared the palette before and after: each channel matches to within 0.0004, which is float rounding.

## Findings

- **`world_crossing_stone_causeway.glb` (38 KB) and `world_crossing_timber_deck.glb` (33 KB) are never loaded.** No script, scene, tool or resource names them. I did not rebuild them, and I propose deleting them with their `.import` files during space reclamation.
- **There are no ford deck heights to preserve.** The plan named them as a Phase 2 contract, but the fords are procedural shingle and the deck model is never loaded.
- **The shipped shrine states were exported on a tilted transform.** This is why their rubble dipped below ground. The candidates fix it, and nothing in the game reads those transforms.

## Tooling added in this phase

- Shrine library in `generate_environment_v2.py`:
  - `skull`, with optional horns, a muzzle and eye sockets.
  - `glyph`, which draws signs from strokes: trident, chevrons, zigzag, spiral and eye.
  - `flame`, `embers`, `char_logs`, `hanging_charm` and `lying_stone`.
  - `assemble_shrine`, which builds the whole contract from five small builders.
- `mats_from_linear` now carries an emissive strength.
- `render_compare_sheet.py` accepts `slug@State_Name` to render one state of a multi-state GLB.

## Decisions for the owner

1. Approve the Phase 2 look, or name changes.
2. Approve replacing the 213 KB ford palette file with the 24 KB swatch. Nothing in the game changes.
3. Approve deleting the unused causeway and timber deck GLBs during space reclamation.

Still open from earlier phases: whether to measure the instances × triangles guard cumulatively, deleting `landmark_hollow_bark_cave.glb`, and a Dawnroot trunk collider.

Once approved, the seven assets go into `assets/` with `--install`, and Phase 3 starts.
