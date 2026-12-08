# Environment V2: Phase 7 review

**8 December 2026.** Phase 7 of the [environment overhaul](../design/ENVIRONMENT_ASSET_OVERHAUL.md) covers the cave dressing in two parts. 7a rebuilds the 13 light, lore and floor pieces that the Hollow Jaw loads. 7b keeps five Shrine Cavern pieces' shapes exactly and merges their draw surfaces.

- Phases 0 to 6 are installed and committed (`5a59cfe`, `0a12104`, `bbeaf91`).
- **7a is approved and installed** (owner, 8 December). Its 13 files are byte-identical to the files the probe and gates tested, and the main checkout is reimported.
- **7b is approved and installed** (owner, 8 December). Its five files are byte-identical to the files the probe and gates tested, and the main checkout is reimported.
- Phase 7 is committed together with this review.
- The generator is `tools/assets/generate_environment_v2.py`. It installs these pieces into `assets/models/cave/<group>/`.

## Scope

The plan counted 36 cave pieces. An audit of what the game actually loads splits them up:

| Group | Pieces | This phase |
| --- | --- | --- |
| Light and lore pieces placed by `CaveExpedition` and `HollowJawDressing` | 13 | **Rebuilt (7a)** |
| Shrine pieces (`shrine_altar`, `_painted_panel`, `_return_gate`, `_splitstone_ledge`, `_wall_strata`, `_wet_patch`) | 6 | Proposed as 7b, see below |
| Painted lore walls (`lore_*.glb`) | 6 | Not rebuilt: never loaded. Each is a two-triangle card embedding its painting. The Hollow Jaw murals load four of the matching PNGs instead (handprints, founding hearth, great flood, deep dwellers). So the six GLBs (389,464 bytes) and the mammoth-hunt and star-pattern PNGs nothing loads (111,017 bytes) are deletion candidates |
| Flood state tiles (`flood_*_12/16`) | 8 | Kept. They are 2 to 12 triangle water planes the flood states swap |
| `torch_hide_wrap`, `torch_pine_resin`, `rockfall_scatter` | 3 | Not rebuilt: never loaded. Deletion candidates for the reclamation |

The deep-dweller tribe and the cave wildlife are outside this overhaul.

## The 13 pieces

All 13 already fitted the 1,300-triangle Class C budget. The gain is the look and fewer draw surfaces: the mushrooms drew one surface per stem and per cap.

| Asset | Was | Now | Triangles | Surfaces | KB |
| --- | --- | --- | ---: | ---: | ---: |
| `cave_light_ember_pit` | Pale stones round a white-glowing heap | Split slate hearth ring, some chalk-capped, round pale ash, burnt sticks with glowing ends and live coals | 655 → 480 | 3 → 3 | 52 → 39 |
| `cave_light_glow_fungus` | Six white parasols | Slender bonnet mushrooms on a wet chalk stone, bell caps glowing sea-green | 420 → 288 | 2 → 2 | 34 → 25 |
| `cave_light_glow_worm_patch` | Glowing white cones | Glow-worm larvae crawling in three trails, with beads of glowing silk | 500 → 440 | 1 → 1 | 39 → 35 |
| `cave_light_wall_sconce` | A glass-topped side table | A slate shelf on two bone pegs driven into the wall, carrying a hollowed stone fat lamp with a low flame | 81 → 129 | 3 → 3 | 8 → 12 |
| `torch_bone_handle` | Plain stick torch | Deer femur handle, knuckle down, bound to split pine sticks with a resin-packed, charred head. The flame is still its own node | 148 → 260 | 5 → 5 | 14 → 23 |
| `cave_cavein_debris` | A smooth checkered dome | A rubble dome of grit and chalk dust with broken ceiling slabs lying tilted on it, boulders and gravel at its foot | 1,180 → 836 | 2 → 2 | 88 → 64 |
| `cave_flint_vein` | A pile of grey and black pebbles | A chalk boss split along a seam of black flint nodules, some knapped open to glassy faces, flakes below | 515 → 400 | 3 → 3 | 41 → 33 |
| `cave_ochre_vein` | A pile of orange plates | A sandstone boss split along a deep red ochre seam, pigment crumbs and spalls below | 420 → 260 | 3 → 3 | 34 → 22 |
| `cave_stalagmite_small` | A faceted cone | A calcite stalagmite with flowstone collars over a dark pool rim, two younger ones beside it | 112 → 140 | 2 → 2 | 10 → 12 |
| `shroom_inkcap` | Grey caps on white sticks | Shaggy ink caps in a hump of dark litter, the older rims melting into black ink | 308 → 457 | **14 → 4** | 36 → 39 |
| `shroom_ochre_bracket` | Four tan toadstools | A rotten log end tiered with ochre bracket fungi, young ones on the floor beside it | 176 → 276 | **8 → 3** | 21 → 26 |
| `shroom_shelf_fungus` | Five pale toadstools | A damp stone tiered with pale shelf fungi | 220 → 210 | **10 → 3** | 26 → 20 |
| `tipped_pot` | A clay ball | A round-bellied pot tipped on its side, mouth out, its sooted inside showing, a sherd beside it | 220 → 164 | 1 → 2 | 13 → 14 |
| **Total** | | | **4,955 → 4,340** | **57 → 36** | **432,388 → 379,732 bytes** |

- Installing the 13 would shrink `assets/models/cave/` by 52,656 bytes (about 51 KB).
- The tipped pot gains a sooted-inside surface. Set pieces may add a surface where it earns its place.
- The glow materials (ember, fungus, glow-worm, sconce flame) shipped emitting plain white, which reads as white blobs. They now glow in their own colours at the same strengths.

Sheets, one row per asset, shipped on the left and the candidate on the right, with the 1.8 m figure between them: `tmp/env_v2_review/phase7_light.png` and `tmp/env_v2_review/phase7_lore.png`.

## Contracts kept

- **Placement.** Each candidate is fitted to its shipped bounds, so every `_add_asset` position, scale and yaw lands as before. That includes the hearth lights over the ember pits and the flint and ochre seams' interact sites.
- **Wall sconce.** Its back stays at local z 0, against the wall, and it juts 0.3 m into the chamber, so `_add_sconce`'s wall offset and lamp light still line up.
- **Torch.** The handle and the flame stay two nodes named `torch_bone_handle` and `torch_bone_handle_flame`, the flame second. `scenes/gear/cave_torch.tscn` still hides the flame by that index, the handle still runs through the 0.20 m grip, and both nodes keep their extents to within 1 cm. `CaveExpedition` and the first-person view model find the flame by name.
- **Cave-in debris.** `HollowJawDressing` builds its collision from its mesh, so the dome keeps the shipped profile and placed peak (0.48 m). The steepest rise between neighbouring 0.3 m cells of the placed mound is 0.24 m, against 0.17 m before: slabs now lie on it.
- **Collision.** None of the 13 carries its own collision, as before.
- No script reads these pieces' material names, so the mushrooms' 32 per-part materials were merged.

## Gates

A scratch probe, `tmp/claude_env_v2_p7_probe.gd`, recorded the shipped pieces in the test worktree, then compared the swapped-in candidates after a fresh reimport. It passed 126 checks: budgets, bytes, surfaces, collision, footprint, height, base, position, the sconce's wall back, the torch nodes and scene, and the debris peak and step.

With the candidates in the worktree, each suite exited 0 with no `FAIL `, `SCRIPT ERROR` or `Parse Error` line:

| Suite | What it covers here | Result |
| --- | --- | --- |
| `verify_glb_assets` | Every imported model, including the shrine nodes | 673 passed |
| `verify_valley_assets` | Regional and site models | 139 passed |
| `verify_cave_expedition` | The Hollow Jaw run: torch loan and flame, seams, dressing, rooms, wildlife and v5 restore | 161 passed |
| `verify_cave_threshold` | Cave mouths and the camera at the threshold | 194 passed |

The flood-state tiles and `verify_cave_persistence` are untouched by this phase, so it was not rerun.

## 7b: the shrine pieces

The six Shrine Cavern pieces come from `tools/assets/overhaul/gen_hollow_jaw_shrine.py`. Their shapes carry contracts beyond placement:

- `HollowJawDressing` repaints the `Pale strata` surface of `painted_panel_face*` meshes with the lore murals, keeps `panel_foot*` and hides the rest.
- The colliders round the altar, gate and ledges are boxes sized by hand to these shapes, and the fallen ledges' collision is built from their mesh.
- The wall strata and painted panel are stretched to wall widths from their authored 8 m and 3.2 m.
- The gate's `Seal` and the altar's `OfferingFlint` are hidden at runtime when the seal opens and the offering is taken; `verify_glb_assets` requires both.

So 7b changes no shape. `generate_environment_v2.py` runs the shipped shrine builder unchanged, then joins each piece's meshes per group, moves every rock facet's colour into the vertex colours over one rock material, and bakes the V2 AO at half strength (the blocks interpenetrate, so a full bake reads as soot). The paint, ember, water and silt keep their own materials.

| Asset | Meshes now | Triangles | Surfaces | Bytes |
| --- | --- | ---: | ---: | ---: |
| `shrine_altar` | `Painted outcrop`, `Altar paint`, `OfferingFlint/Offering blades` | 953 → 953 | **134 → 5** | 143,324 → 89,192 |
| `shrine_painted_panel` | `Painted panel face` (keeps `Pale strata`), `Panel foot`, `Panel paint` | 239 → 239 | **72 → 6** | 55,152 → 24,176 |
| `shrine_return_gate` | `Return gate` (with the marker coals), `Seal/Wedged seal` | 476 → 476 | **63 → 3** | 72,820 → 47,212 |
| `shrine_splitstone_ledge` | `Splitstone ledge` | 264 → 264 | **36 → 1** | 41,616 → 25,804 |
| `shrine_wall_strata` | `Strata courses` | 240 → 240 | **50 → 1** | 48,596 → 24,140 |
| **Total** | | **2,172 → 2,172** | **355 → 16** | **361,508 → 210,524** |

- `shrine_wet_patch` stays as shipped. It already draws two surfaces, and `verify_shrine_encounter` reads its glossy water as the first surface of its own mesh, which a merged pool broke.
- Installing the five shrank `assets/models/cave/` by a further 150,984 bytes (about 147 KB).
- The rock keeps the shipped materials' default specular sheen, so the stone reads as before.
- The sheet `tmp/env_v2_review/phase7_shrine.png` shows the shipped pieces beside the candidates.

### 7b gates

A scratch probe, `tmp/claude_env_v2_p7b_probe.gd`, recorded the shipped pieces and compared the candidates. It passed 40 checks (the shipped wet patch included, compared with itself):

- Every piece has the same triangles and no more surfaces, and still carries no collision of its own.
- Every vertex lies within 1.4 mm of a shipped vertex and the other way round. That is the probe's millimetre rounding: the geometry is the shipped geometry.
- The `Seal` and `OfferingFlint` groups keep their shapes.
- The painted panel face keeps its `Pale strata` surface and the panel keeps a `panel_foot` mesh.

With the five candidates in the worktree, each suite exited 0 with no `FAIL `, `SCRIPT ERROR` or `Parse Error` line:

| Suite | What it covers here | Result |
| --- | --- | --- |
| `verify_glb_assets` | The `Seal` and `OfferingFlint` nodes and the no-collision rule | 673 passed |
| `verify_cave_expedition` | The Hollow Jaw run, including the lore murals painted on the panels | 161 passed |
| `verify_shrine_encounter` | The shrine fight: wall fitting, colliders against the altar, panels and ledges, the seal opening and the offering | 45 passed |
| `verify_cave_persistence` | Seal and offering state through save and load | 43 passed |

The shrine encounter suite first failed on a merged wet patch (its water was no longer surface 0); with the wet patch left as shipped it passes.

`generate_environment_v2.py` rebuilds the five byte for byte. Its `--out` option, which had treated the folder as a slug, is fixed.

## The review sheets were too dark

While checking 7b I found that `tools/assets/render_compare_sheet.py` multiplied each model's vertex colours in a second time. Blender's glTF importer already applies them, so every V2 candidate on every sheet since Phase 0 showed its AO squared: darker than the game draws it. Godot applies the vertex colours once. The fix skips the extra multiply. The three Phase 7 sheets are re-rendered with it; the AO-only V2 assets of Phases 0 to 6 are a little lighter in the game than on their sheets.

## Decisions for the owner

1. Confirm that the six `lore_*.glb` cards, the unused mammoth-hunt and star-pattern PNGs, `torch_hide_wrap`, `torch_pine_resin` and `rockfall_scatter` go on the reclamation deletion list (579,821 bytes).

7a's look and its coloured glows, and 7b's merged shrine surfaces, were approved on 8 December.
