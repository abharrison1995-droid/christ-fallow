# Overhaul asset brief

**Status: ready to hand to the asset agent, 24 November 2026.** This brief covers asset batches A1–A8 in the [overhaul plan](../../docs/OVERHAUL_PLAN.md#o8--asset-addition-and-overhaul-gallery-ga), plus the building dressing kits for [O9](../../docs/OVERHAUL_PLAN.md#o9--building-overhaul-gallery-gb). Nothing listed here has been produced yet.

## Branch and ownership

- Work on the `overhaul-assets` branch, cut from `overhaul`. Never commit to `main` or `overhaul` directly, and never push.
- You own `assets/`, `tools/assets/`, `tools/audio/`, and the asset documents ([catalog](CATALOG.md), [overhaul tracker](OVERHAUL.md), [pipeline guide](README.md)).
- Never edit `scripts/`, `scenes/`, `project.godot`, or gameplay data such as `GameData`. If an asset needs a code change to appear in game, write the request in the [overhaul tracker](OVERHAUL.md) for the gameplay agent.
- Owner-approved batches merge into `overhaul` only at phase checkpoint tags. Don't merge anything the owner hasn't approved.
- Follow the repository **O0 Step 6 Plain-Git Size Budget Policy** (`assets/ ≤ 200 MB` hook ceiling / `≤ 100 MB` asset target; no file `> 25 MB`; `.glb ≤ 1.5 MB`; `.png ≤ 512 KB`; 6 km heightmap split into **1.5 km tiles under `assets/terrain/` at `≤ 1.5 MB` each**; new music/ambience as `.ogg`; SFX `.wav ≤ 2 MB` ceiling / `≤ 1.5 MB` target; LFS review past `500 MB` packed history — see [README.md](README.md#delivery-and-verification)), and keep unpromoted staging binaries out of commits until their target phase consumes them.

## Read first

1. [AGENTS.md](../../AGENTS.md), especially the asset toolchain and GLB contract invariants.
2. The [overhaul plan](../../docs/OVERHAUL_PLAN.md): the working rules, approval galleries, O8, and O9.
3. The decision records in [CURRENT_FEATURES.md](../../docs/CURRENT_FEATURES.md#overhaul-discovery): World decisions 13, 14, 19, 24, 31, 34, 36, and 41; Progression decisions 14, 24, and 25; and the Combat decisions on wildlife zones, armour, and wounds.
4. The [pipeline guide](README.md) and [catalog](CATALOG.md) for the existing generators and coverage.

## Toolchain

- Blender 4.5 LTS, run headless through [run_blender.ps1](run_blender.ps1) and [build_assets.ps1](build_assets.ps1). Set `$env:BLENDER_EXE` if Blender isn't in the portable location.
- Extend the existing `generate_*.py` generators, or add new ones in the same style. Each batch gets a verifier run in Godot 4.3 Forward+.
- Audio is generated through [tools/audio/generate_stone_age_audio.py](../audio/generate_stone_age_audio.py) into `assets/audio/`.
- Keep the PSX look: low polygon counts, nearest-filtered textures, and flat, readable silhouettes.

## Owner galleries (required)

The owner wants **many visual examples** at every step. Each batch goes through three galleries, and each gallery is a private, commentable page:

1. **Concept.** Several alternatives per asset family, as sketches, palettes, or rough renders.
2. **Blockout.** Shapes at game scale next to the existing tribesman and buildings for comparison.
3. **Final.** Turntables for creatures and buildings, in-engine captures, and every damage or state stage.

Revisions come back with before-and-after images. A batch is done only when the owner explicitly approves the final gallery and its verifier passes. Keep source captures under `captures/`, which Git ignores.

## Contracts

The overhaul asset contracts (scale, polygon and texture budgets, node names, shrine state nodes, creature hit-zone markers, armour attachment bones, and dressing-kit naming inside `Stage_*` nodes) are published in the [pipeline guide](README.md#overhaul-asset-contracts) and validated by [verify_o0_contracts.py](overhaul/verify_o0_contracts.py).

The existing contracts still apply:

- **Buildings.** A root `Node3D` with `Stage_Intact`, `Stage_Damaged`, `Stage_Critical`, `Stage_Rubble`, and `Collider-convcolonly`, plus `FactionTrim` material slots.
- **Characters and creatures.** Skinned rigs with looping `Idle`, `Walk`, `Work`, and `Wounded` clips and one-shot `Attack`, `Hit`, and `Death` clips. Humanoids use the 17-bone rig.

## Start now (layout-independent)

| Batch | Deliver |
| --- | --- |
| **A4 Map art** | Hide and ochre map textures, the full pictogram list and set (settlements, structures, landmark types, shrine types, caves, fords, passes, apex lairs, outposts, squads, and raid markers), and the smoke-column waypoint. |
| **A6 Combat gear** | Armour pieces whose zone coverage is visible (head, torso, arms, and legs) in each tier, and stuck-projectile meshes for arrows and javelins. |
| **A8 Interface and effects** | Damage-type, zone, wound, and stamina icons. Wound masks for skin, fur, scale, and hide. The smoke column and its Reduced Motion version, shrine activation, and lava embers. |
| **A7 Audio** | Regional ambience loops, swing sounds by force, impacts for each damage type on flesh and armour, guard and parry, exhaustion breathing, shrine stingers, lava, and waterfalls. |
| **A5 Outpost** | The Outpost building with all four damage stages and the standard collider. |

## Style tests before the layout is approved (G1)

These start as concepts and style tests only. The layout sketch (G1) fixes the regions and landmarks, and the vertical slice (GV) feeds back lessons, before these batches are finalised.

- **A1 Regional sets for 7–8 regions.** The player's temperate river valley, the Sun-Stalkers' dense forest, the Earth-Root Tribe's highland ridges, the Crag-Goliaths' volcanic badlands, the Swift-Fang Clan's lakeshore, and two or three wild regions such as deep canyonlands, a central mountain mass, and a lake or marsh basin. Each set needs a ground palette, trees, plants, rocks, distance haze, and its atmosphere effect (forest mist, ash fall, lake fog, or highland wind). Start with the temperate valley and the dense forest, because the vertical slice uses those two.
- **A2 Landmarks and shrines.** One signature landmark per region plus 4–6 smaller ones, about 40–50 in total. Examples include megaliths, giant bones, hot springs, petrified trees, waterfalls, tar pits, and ochre cliffs. Add the bone shrine and pagan ritual site variants, each with **Armed, Dormant, and Spent** states, plus the relocated Antler Beacons and Obsidian Cache.
- **A3 Creatures.** About 6–7 new named apex creatures, one per region that lacks one. Embercrest stays as the volcanic badlands' apex creature, and Sandjaw stays Arena-only. Each region also gets 1–3 new regional species. Creatures need head, body, and legs hit-zone markers, and armoured species need visibly tougher plating or hide.

## After A1 is approved: building dressing kits (O9)

- A dressing kit for each of the six playable lineages (Goliath, Swift-Kin, Stalker, Crag-Born, Ash-Walker, and Fen-Tidal), covering roofs, totems, trims, and decoration. It applies to every building and the Outpost.
- Regional material sets: timber, stone, hide, reed, and volcanic rock.
- Terrain foundation pieces so buildings sit cleanly on uneven ground.
- Dressing goes **inside each `Stage_*` node**. Every kit keeps the building's silhouette, footprint, and collider identical, so navigation doesn't change.
- Gallery GB shows each building family in every kit and material at all four damage stages.

## Reporting

After each batch, update the [catalog](CATALOG.md) and [overhaul tracker](OVERHAUL.md) with the generator command, the verifier command and its result, the gallery link, and the owner's verdict. Keep proposed work and verified results clearly separate.
