# Outfit bodies V2: Phase C review

**9 December 2026.** Phase C of the [outfit bodies plan](../design/OUTFIT_BODIES_V2.md) rebuilds the 48 regional bodies of the first four regions in the Prehistoric V2 style. Each kit comes as man, woman and child:

- **Awakening Valley:** Hearth Weave, Meadow Hide, River Clay, Split Antler.
- **Sunbough Forest:** Barkwrap, Feather Stitch, Leaf Fringe, Sun Ochre.
- **Reedwater Shore:** Mud Stripe, Net Stitch, Rush Weave, Shell Cord.
- **Earthroot Highlands:** Fleece Wrap, Flint Clasp, Ochre Seam, Stone Beads.

- **Status: installed on 9 December 2026 with the owner's approval, not committed.** The 48 bodies in `assets/models/characters/regional/<region>/` are byte-identical to the gated files (SHA-256 hashes in `tmp/outfit_v2c/gated.sha`). The main checkout was reimported headless (exit 0), and no `.import` sidecar changed.
- The probe and gates ran on these exact files in a fresh test worktree from `309c1a5`, `%TEMP%/cf-outfit-v2-phc`.
- The generator is `tools/assets/generate_outfit_bodies_v2.py`, extended with a regional-kit table (uncommitted). The Phase A and B paths in it are unchanged (see the last section).

## How the bodies are built

- **Base.** As in Phases A and B: `body`, `head` and `limbs` from `generate_crag_born.py` with `PilotMesh`. `generate_crag_born.py` and `generate_tribesman_rig.py` are unchanged.
- **Heads.** Each region takes the V2 lineage head of the people who wear its kits (`regional_body_path` picks the region from the lineage):

  | Region | Lineage | Head | Limbs |
  | --- | --- | --- | --- |
  | Awakening Valley | Baseline | Bare V2 head with cropped hair, plus each kit's beard, plaits or bun | Plain |
  | Sunbough Forest | Stalker | Stalker headwear and cheek bars | Stalker |
  | Reedwater Shore | Swift-Kin | Swift-Kin headwear | Plain |
  | Earthroot Highlands | Crag-Born | Bare V2 head with a crop; the men's full beard with one chin braid; Fleece Wrap and Flint Clasp women's crown knots | Plain |

- **Earthroot hair.** The Crag-Born default head carries a beard and up to two three-strand braids, about 240 triangles each. With them, eight Earthroot adults ran 1,906–2,220 triangles. The bare head with a crop, one light chin braid and knots keeps every body under 1,710 and still reads as Crag-Born at game distance.
- **Sunbough cheek bars.** The Stalker head paints its cheek bars. Barkwrap, Feather Stitch and Leaf Fringe draw them in the body's own darker skin shade, as on the shipped kits; Sun Ochre keeps its yellow. The Sun Ochre woman wears her shipped bun in place of the Stalker braid.
- **Torso.** The V2 base shape, as in Phase B. A kit band replaces the pelvis wrap, and the tabard is leather, so only the waist band and wrist cuffs are `FactionTrim`.
- **Dressing.** New helpers fit pieces to the torso surface: bands, fringes, zigzag trim, suspenders, necklaces, toggles, pouches, a fleece collar and kilt seams. The baldric helper gains a width and a mirrored run (Shell Cord's crossed cords).
- **Colours.** Each body keeps its shipped skin and kit colours. Kit colours are its own materials, so the trim keeps the exact name `FactionTrim`, with the neutral base colour (0.82, 0.69, 0.51) that the game always replaces.
- **Skeleton.** Each body keeps its shipped armature node scale (0.55–1.14). Children use the Phase A child squash and head lift.
- **Height.** `fit_top` moves only the head-weighted part above the skull, and it acted on 32 bodies here:
  - It flattens the tall Stalker crest to the shipped Sunbough heights (k 0.28–0.95).
  - It lifts the hair of the taller shipped children (k up to 1.84 on the Split Antler child).
  - No skull, face or body vertex moves.
- **AO, export, determinism.** AO is baked into `COLOR_0`; skinned, no clips. A second full build was byte-identical to the gated files.

| Kit | Signature pieces |
| --- | --- |
| Hearth Weave | Collar band with cream zigzag and an umber chest stripe; the man's beard, the child's headband |
| Meadow Hide | Suspenders with studs; the woman's pendant, the child's pouches |
| River Clay | Plaits; a clay sash baldric with disc beads (wider on the woman) |
| Split Antler | Antler toggles in brown hide on the man and child; the woman's indigo sash with cream marks; the child's bun |
| Barkwrap | Bark front panel (the woman: a bark baldric); the child's pouch |
| Feather Stitch | Blue collar band; cream feather fringe at the hem, front and back; the woman's beaded baldric |
| Leaf Fringe | Leaf collar band with a dry-leaf fringe |
| Sun Ochre | Bright baldric with dark marks; the woman's bun and amber necklace |
| Mud Stripe | Two dark mud stripes (the woman: headband and baldric) |
| Net Stitch | A wide net baldric with float discs |
| Rush Weave | Rush hem fringe; the man's baldric |
| Shell Cord | The woman's crossed cords, shells and ear shells; shell buttons on the man (three) and child (one) |
| Fleece Wrap | A cream fleece yoke of eleven tufts |
| Flint Clasp | A deep baldric with four flint clasps |
| Ochre Seam | Four beaded kilt seams; the woman's headband |
| Stone Beads | A stone necklace on a cord; the woman's baldric; the child's cap and pouch |

## Per body

Triangles, surfaces and heights are as Godot imports them, counted by the probe. Height is the mesh top at rest, in exported metres.

| Body | Triangles | Surfaces | Height (m) | Bytes |
| --- | ---: | ---: | --- | ---: |
| `hearth_weave_man` | 2,796 → 1,448 | 14 → 14 | 1.891 → 1.892 | 346,720 → 199,628 |
| `hearth_weave_woman` | 2,450 → 1,404 | 13 → 14 | 1.891 → 1.892 | 309,548 → 194,536 |
| `hearth_weave_child` | 3,126 → 1,428 | 15 → 14 | 1.353 → 1.345 | 383,924 → 197,144 |
| `meadow_hide_man` | 3,560 → 1,438 | 14 → 14 | 1.978 → 1.978 | 425,884 → 199,220 |
| `meadow_hide_woman` | 3,892 → 1,458 | 16 → 14 | 1.901 → 1.901 | 465,308 → 201,552 |
| `meadow_hide_child` | 4,320 → 1,450 | 15 → 15 | 1.326 → 1.317 | 510,176 → 202,036 |
| `river_clay_man` | 4,262 → 1,466 | 15 → 15 | 1.940 → 1.930 | 504,328 → 202,916 |
| `river_clay_woman` | 3,914 → 1,610 | 15 → 15 | 1.813 → 1.814 | 467,924 → 221,064 |
| `river_clay_child` | 3,336 → 1,598 | 15 → 15 | 1.361 → 1.366 | 407,724 → 218,988 |
| `split_antler_man` | 3,016 → 1,306 | 14 → 13 | 1.998 → 1.998 | 370,856 → 182,172 |
| `split_antler_woman` | 2,662 → 1,430 | 14 → 14 | 1.794 → 1.795 | 334,016 → 199,216 |
| `split_antler_child` | 3,068 → 1,320 | 15 → 13 | 1.474 → 1.465 | 377,028 → 183,200 |
| `barkwrap_man` | 4,220 → 1,448 | 14 → 14 | 2.236 → 2.249 | 498,532 → 200,292 |
| `barkwrap_woman` | 3,584 → 1,782 | 14 → 15 | 2.020 → 2.033 | 430,736 → 243,236 |
| `barkwrap_child` | 2,946 → 1,726 | 13 → 15 | 1.554 → 1.544 | 360,732 → 236,308 |
| `feather_stitch_man` | 3,822 → 1,504 | 13 → 14 | 2.302 → 2.316 | 453,572 → 208,300 |
| `feather_stitch_woman` | 4,868 → 1,886 | 14 → 15 | 2.051 → 2.064 | 570,140 → 256,924 |
| `feather_stitch_child` | 3,118 → 1,770 | 13 → 15 | 1.462 → 1.471 | 380,360 → 242,884 |
| `leaf_fringe_man` | 3,568 → 1,504 | 13 → 14 | 2.156 → 2.170 | 425,548 → 208,536 |
| `leaf_fringe_woman` | 3,664 → 1,782 | 13 → 15 | 2.041 → 2.054 | 435,224 → 244,184 |
| `leaf_fringe_child` | 4,004 → 1,770 | 14 → 15 | 1.503 → 1.513 | 471,984 → 242,576 |
| `sun_ochre_man` | 3,176 → 1,528 | 13 → 14 | 2.114 → 2.128 | 384,772 → 210,484 |
| `sun_ochre_woman` | 5,566 → 1,724 | 14 → 16 | 2.131 → 2.136 | 639,756 → 237,748 |
| `sun_ochre_child` | 4,088 → 1,794 | 14 → 15 | 1.510 → 1.519 | 484,236 → 244,876 |
| `mud_stripe_man` | 2,900 → 1,398 | 12 → 12 | 1.418 → 1.427 | 354,988 → 190,496 |
| `mud_stripe_woman` | 3,598 → 1,800 | 13 → 15 | 1.521 → 1.512 | 430,020 → 245,596 |
| `mud_stripe_child` | 3,296 → 1,386 | 12 → 12 | 1.055 → 1.060 | 394,172 → 188,872 |
| `net_stitch_man` | 3,754 → 1,502 | 16 → 13 | 1.533 → 1.524 | 449,944 → 205,480 |
| `net_stitch_woman` | 3,672 → 1,780 | 15 → 14 | 1.407 → 1.416 | 442,280 → 241,364 |
| `net_stitch_child` | 4,120 → 1,490 | 18 → 13 | 1.084 → 1.077 | 493,380 → 204,372 |
| `rush_weave_man` | 3,566 → 1,614 | 14 → 14 | 1.535 → 1.537 | 427,856 → 224,192 |
| `rush_weave_woman` | 2,952 → 1,732 | 13 → 13 | 1.448 → 1.449 | 361,544 → 236,996 |
| `rush_weave_child` | 3,160 → 1,442 | 14 → 12 | 1.133 → 1.126 | 383,520 → 199,616 |
| `shell_cord_man` | 2,776 → 1,386 | 15 → 12 | 1.473 → 1.482 | 345,160 → 189,872 |
| `shell_cord_woman` | 4,514 → 1,868 | 16 → 14 | 1.422 → 1.431 | 533,308 → 252,548 |
| `shell_cord_child` | 3,128 → 1,334 | 14 → 12 | 1.052 → 1.058 | 382,108 → 183,764 |
| `fleece_wrap_man` | 6,780 → 1,554 | 16 → 14 | 2.009 → 2.022 | 771,840 → 213,704 |
| `fleece_wrap_woman` | 7,478 → 1,502 | 15 → 14 | 1.938 → 1.928 | 842,464 → 206,892 |
| `fleece_wrap_child` | 5,836 → 1,426 | 16 → 14 | 1.344 → 1.353 | 670,260 → 197,836 |
| `flint_clasp_man` | 3,794 → 1,510 | 16 → 15 | 1.962 → 1.974 | 458,564 → 209,736 |
| `flint_clasp_woman` | 4,574 → 1,458 | 16 → 15 | 1.885 → 1.897 | 539,536 → 203,476 |
| `flint_clasp_child` | 3,320 → 1,382 | 16 → 15 | 1.341 → 1.350 | 407,196 → 194,208 |
| `ochre_seam_man` | 4,132 → 1,706 | 15 → 14 | 1.923 → 1.928 | 489,500 → 229,720 |
| `ochre_seam_woman` | 4,092 → 1,626 | 15 → 14 | 1.856 → 1.868 | 484,764 → 220,272 |
| `ochre_seam_child` | 3,056 → 1,578 | 12 → 14 | 1.371 → 1.380 | 370,324 → 215,012 |
| `stone_beads_man` | 3,426 → 1,628 | 14 → 15 | 1.937 → 1.949 | 414,044 → 222,708 |
| `stone_beads_woman` | 3,858 → 1,708 | 15 → 15 | 1.900 → 1.905 | 461,704 → 232,132 |
| `stone_beads_child` | 2,740 → 1,500 | 16 → 14 | 1.400 → 1.394 | 343,516 → 205,208 |
| **Total** | **181,548 → 74,884** | | | **21,691,020 → 10,292,092** |

- Every body is within the 1,900-triangle target. The tightest are `feather_stitch_woman` at 1,886 and `shell_cord_woman` at 1,868.
- Installing the 48 would shrink the four region folders by 11,398,928 bytes (about 10.9 MB, 53 %).
- **Embedded clips dropped.** Unlike the curated bodies, each shipped regional body embeds `Idle-loop` and `Walk-loop`; the candidates embed none. The game never plays them: for a regional body, `CragBornTrial` creates an `AnimationPlayer` if there is none and always replaces the default library with the fallback body's clips (`_ensure_base_clips_from_fallback`). All gates below pass without them.

## Contracts kept

A scratch probe, `tmp/outfit_v2c/probe_outfit_v2c.gd` (the Phase B probe with the 48 regional slugs), compared each candidate with its shipped body, both imported in the test worktree (the shipped copies under `res://tmp/outfit_shipped/<region>/`). Case `outfitv2phc-probe-1` passed 576 checks:

- **Skeleton.** The same 17 joint names and parenting.
- **Rest positions.** Every joint, armature node scale included, measured 0.00 mm from the shipped body, so held weapons and offhands sit where they did.
- **Height.** Every top within 2 cm of the shipped top; the largest gap is 1.4 cm (`sun_ochre_man`).
- **Trim.** Exactly one trim surface, named `FactionTrim`.
- **COLOR_0** on every surface; at most 1,900 triangles; no clips.
- **Faction colour.** A `CragBornTrial` built with `setup_kit(..., Color(0.18, 0.42, 0.86), ...)` marks the trim surface of all 48 candidates with the test tint.

**A visible change.** As with the curated kits, none of the 48 shipped bodies has a trim material, so rival and regional people have never shown a tribe colour on their clothes. With V2 they wear their faction's colour on the waist band and wrist cuffs; unaffiliated people get the pale neutral.

## Gates

With the 48 candidates in the test worktree, reimported headless (exit 0, no errors), each suite ran through the GPU-locked runner. No run logged an `error -10` line.

| Case | What it covers here | Result |
| --- | --- | --- |
| `outfitv2phc-probe-1` | The contracts above | Passed, 576 checks |
| `outfitv2phc-glb-1` (`verify_glb_assets`) | Every regional body resolves and imports with the 17-bone skinned body | Passed, 673 checks |
| `outfitv2phc-tribe-1` (`verify_living_tribe`) | Lineage people, kit identity through a v5 save and load, families | 149 passed, 1 failed (baseline, below) |
| `outfitv2phc-equip-1` (`verify_equipment_system`) | People holding weapons and offhands | Passed, 332 checks |
| `outfitv2phc-save-1` (`verify_campaign_save`) | Outfits through save and load | Passed, 400 checks |
| `outfitv2phc-ui-1` (`verify_campaign_ui --large-ui`) | Portraits and the unit inspector | Passed |
| `outfitv2phc-raid-1` (`verify_raid_types`) | Rival colonists and raid parties | Passed, 77 checks |
| `outfitv2phc-dipl-1` (`verify_diplomacy_leaders`) | Rival leaders and envoys | Passed |

**The one failure is in the baseline.** `verify_living_tribe` fails "All 64 elder portraits resolve in the shared lookup", exactly as on the shipped bodies in Phase B: the lookup now has 34 kits, so the verifier's expected total of 64 is stale. It does not touch any body.

## Review sheets

- `tmp/outfit_v2c/cmp/sheet_front_{0,1,2,3}.png` and `sheet_back_{0,1,2,3}.png`: one sheet per region (Awakening Valley, Sunbough Forest, Reedwater Shore, Earthroot Highlands), each kit as shipped man, woman and child, then the candidates.
- `tmp/outfit_v2c/cmp/<kit>.png`: each kit on its own, back view above and front below.

## What changed after the first build

The first full build had ten adults over 1,900 triangles. The review sheets also showed four look problems: Earthroot hair too heavy, Sunbough cheek bars in the wrong colour, the Sun Ochre woman's braid, and Split Antler in reed green where the shipped man and child wear brown hide. The fixes:

- The Earthroot hair above.
- Skin-shade cheek bars.
- The Sun Ochre woman's bun without the braid, and four-sided necklace beads.
- Brown hide for Split Antler.
- An umber chest stripe for Hearth Weave.
- Larger, creamer fleece tufts.
- One fewer fringe tab and two fewer baldric beads on the Feather Stitch woman.
- One ear shell a side on the Shell Cord woman.

## The Phase A and B paths are unchanged

The generator still builds the installed Phase A and B bodies byte for byte (checked: `deeproot_man`, `deep_delve_woman`, `foam_line_man`, `tidecaller_child`). The regional additions are new code paths; the only shared helper changed, `baldric`, gained optional arguments whose defaults reproduce the old strap.

## Owner decision (9 December 2026)

1. **Install.** Approved and done. The installed files match the gated hashes.
