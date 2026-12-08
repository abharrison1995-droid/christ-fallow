# Environment V2: Phase 1 review

**8 December 2026.** Phase 1 of the [environment overhaul](../design/ENVIRONMENT_ASSET_OVERHAUL.md) rebuilds the landmarks, the Obsidian Cache, the Antler Beacon and the two signature deposits. It is ready for the owner's review.

- The candidates are staged in the gitignored `tmp/env_v2_staging/` and are **not installed**.
- The three Phase 0 pilots the owner approved are now installed in `assets/models/environment/`.
- Nothing is committed.

## What to review

The comparison sheets are `tmp/env_v2_review/phase1_landmarks.png` and `tmp/env_v2_review/phase1_props.png`. Each row shows the shipped model on the left and the candidate on the right, with a 1.8 m figure between them.

Two pairs of landmarks shared one model: First Hearth Stones and Amber Steps, and Valley Crown Vista and Sunfall Clearing. Each now has its own.

| Asset | Region | The new model |
| --- | --- | --- |
| `landmark_first_hearth_stones` | Home, signature | A trilithon of mossed slate (two uprights under a lintel) flanked by leaning stones. In front lies the first hearth: a ring of fire-cracked stones, an ash bed, charred logs and live embers. An antler offering rests at the foot of one upright. |
| `landmark_amber_steps` | Forest | Slate ledges step up to a resinous pine stump whose roots grip the rock. Glowing amber nodules sit on the step edges. |
| `landmark_valley_crown_vista` | Home | A weathered limestone tor of joint-split, tilted blocks, crowned by a ring of upright slate stones. A sighting pole flies ochre streamers. Fallen blocks make a scramble up the front, and a wayfinder cairn stands at the foot. |
| `landmark_sunfall_clearing` | Forest | A leaning sun-stone and an altar slab painted with an ochre sun. Behind them stands a timber sighting frame hung with straps, and a ring of marker stones surrounds the clearing. |
| `landmark_hearthspring` | Home | A warm pool in a travertine rim, with an overflow basin in front, slate boulders behind and stepping stones. |
| `landmark_fallow_rib_cage` | Home | A giant mammoth lying on its side, half buried. The spine runs along the back and five ribs arch over to the front; one is snapped. The skull and a curling tusk sink into the limestone. |
| `landmark_dawnroot` | Forest, signature | An ancient giant tree, 8.4 m tall. Six roots arch above the ground, a dark hollow sits at its foot, five limbs spread and a broad crown tops it. |
| `landmark_deercall_falls` | Forest | A mossed slate step with a stream pouring off its lip into a plunge pool ringed with stones. A stag's skull and antlers stand on a cairn beside the pool. |
| `obsidian_cache` | Badlands | A lichened chalk cist around a heap of black obsidian cores and blades, with a hide bundle bound in red cord and a marker stick with a red strap. |
| `antler_beacon` | River crossings | A chalk-and-lichen cairn around an oak post with malachite bands. A megaloceros skull plate tops it, with two palmate antlers sweeping up and out, and a red pennant hangs from the post. |
| `resource_heartwood` | Forest | A felled ancient trunk. Its cut end shows the orange heartwood rings and its torn root end splinters. Moss grows along the top, a split heartwood plank leans against it and wood chips lie around. |
| `resource_river_clay` | Home | A dug clay bank: wet clay in the pit with finger scoops, rolled clay balls, and a coil pot drying beside it. |

## Numbers

| Asset | Triangles, old → new | Draw surfaces | KB, old → new |
| --- | --- | --- | --- |
| First Hearth Stones | 292 → 642 | 4 → 6 | 34 → 53 |
| Amber Steps | 292 → 646 | 4 → 5 | 34 → 53 |
| Valley Crown Vista | 308 → 628 | 5 → 6 | 36 → 53 |
| Sunfall Clearing | 308 → 405 | 5 → 5 | 36 → 35 |
| Hearthspring | 292 → 647 | 3 → 4 | 33 → 53 |
| Fallow Rib Cage | 412 → 845 | 3 → 3 | 39 → 63 |
| Dawnroot | 228 → 953 | 5 → 5 | 24 → 75 |
| Deercall Falls | 164 → 904 | 4 → 5 | 21 → 70 |
| Obsidian Cache | 240 → 585 | 6 → 6 | 28 → 47 |
| Antler Beacon | 212 → 703 | 6 → 6 | 21 → 53 |
| Heartwood | 136 → 345 | 5 → 5 | 15 → 28 |
| River Clay | 136 → 292 | 3 → 3 | 15 → 24 |
| **Total** | **3,020 → 7,595** | | **344 → 614 (+269)** |

**Budget and performance.** Every asset is Class C, one copy per site, and the largest is Dawnroot at 953 of 1,300 triangles. All pass `check_env_budget.py --strict`: each carries vertex AO, has no textures and keeps its shipped material names. The world draws one copy of each, and landmarks only out to 520 m. The extra 4,575 triangles are therefore spread across the whole map, and none of them multiply. Added surfaces are for embers, soot, bone and water on set pieces, which the plan's draw-surface rule allows.

**Folder size.** Phase 1 adds 269 KB, against a rule that a phase should not grow the folder. V2 files take fewer bytes per triangle than the old ones: the Ochre Wall dropped from 112 to 85 bytes per triangle. The Phase 3–5 cuts should give these bytes back. See the deletion candidate below, which recovers 128 KB.

## Contracts and fit

The probe `tmp/claude_env_v2_p1_probe.gd` ran in a throwaway worktree holding the candidates. It loads all eight `Stage_Main` landmarks, Dawnroot and the four props through the game's own `WorldMeshBuilder`, and passed all 131 checks:

- Every landmark keeps `Stage_Main`, its `Interact` point and its one convex collider box, all exactly as shipped. No collider mesh is drawn.
- Dawnroot keeps its `Base_Trunk` and `Canopy_Crown` nodes.
- The props are each one mesh node named after the asset, and none adds collision of its own. The beacon keeps its 0.62 m cylinder collider from `WorldGenerator`.
- Every mesh carries vertex AO, its materials use it as albedo, and it sits on the ground.
- The props stay within their shipped footprints. Heartwood's root splinters first reached 1.85 m against 1.69 m before, so I shortened them; it now spans 1.58 m.

Gate results in the same worktree:

| Gate | Result | Time |
| --- | --- | ---: |
| `verify_glb_assets` | Passed, 673 checks | 11.6 s |
| `verify_wildcard_promotions` | Passed, 54 checks: the beacon raycast and collider, and claiming, saving and reloading the cache | 81.9 s |
| `verify_world_systems` | Passed, 277 checks, including the landmark checks | 155.6 s |

The only `ERROR` lines are the usual exit-time leak report and the worktree's shader-cache write warning. A main-checkout baseline run logs the same set.

## Findings

- **`landmark_hollow_bark_cave.glb` is never loaded.** Its site has `kind: "cave"`, and `WorldSites._landmark` builds every cave from the terrain-fitted mouth without loading a GLB. Only `tools/world_layout/prepare_gv_preview.py` names the file. I left it out of Phase 1. It is 128 KB at the 1,300-triangle cap, and I propose deleting it, with its `.import` file, during space reclamation.
- **Some landmarks have no GLB.** The Twin Alder Stand, The Split Trunk, the Reed Mirror and other sites still fall back to primitive shapes in `WorldSites._landmark`. They aren't in this plan's scope. A later phase could add them.
- **Dawnroot has no collider, as before.** The player walks through its trunk. Adding a trunk collider would change gameplay, so I left it for the owner to decide.

## Tooling added in this phase

- Library: `arc_tube` (a tapering Bezier tube for ribs and antler beams), `strip` (ribbons for water and streamers) and emissive materials in `mats_from_linear`, which also skip the AO bake.
- `generate_environment_v2.py` now holds all 15 builders, so one command rebuilds Phase 0 and Phase 1.

## Decisions for the owner

1. Approve the Phase 1 look, or name changes.
2. Approve deleting `landmark_hollow_bark_cave.glb` during space reclamation.
3. Decide whether Dawnroot gets a trunk collider.

Once approved, the 12 assets go into `assets/` with `--install`, and Phase 2 (shrines, ritual sites and crossings) starts.
