# Outfit bodies V2: Phase D review

**9 December 2026.** Phase D of the [outfit bodies plan](../design/OUTFIT_BODIES_V2.md) rebuilds the 48 regional bodies of the last four regions in the Prehistoric V2 style. Each kit comes as man, woman and child:

- **Splitstone Canyon:** Chert Flakes, Ember Beads, Ochre Lines, Rim Cloak.
- **Crown Peaks:** Bone Toggles, Grey Pelt, White Stitch, Wind Wrap.
- **Embercrest Badlands:** Ash Dust, Obsidian Cord, Red Hide, Tusk Toggle.
- **Siltfen Marsh:** Bog Hide, Reed Cloak, Shell Scale, Silt Paint.

- **Status: installed on 9 December 2026 with the owner's approval, not committed.** The 48 bodies in `assets/models/characters/regional/<region>/` are byte-identical to the gated files (SHA-256 hashes in `tmp/outfit_v2d/gated.sha`). The main checkout was reimported headless (exit 0), and no `.import` sidecar changed.
- The probe and gates ran on these exact files in a test worktree at `599d9d8`, `%TEMP%/cf-outfit-v2-phc`.
- The generator is `tools/assets/generate_outfit_bodies_v2.py`, extended with the Phase D kits (uncommitted). The Phase A, B and C paths in it are unchanged (see the last section).

## How the bodies are built

- **Base.** As in Phases A–C: `body`, `head` and `limbs` from `generate_crag_born.py` with `PilotMesh`. `generate_crag_born.py` and `generate_tribesman_rig.py` are unchanged.
- **Heads.** Each region takes the V2 lineage head of the people who wear its kits (`GenerationsSystem.LINEAGE_KITS` and `CAVEMAN_KITS`):

  | Region | Lineage | Head | Limbs |
  | --- | --- | --- | --- |
  | Splitstone Canyon | Ash Walker (Ash-Born) | Ash Walker head and hair in each kit's grey; the cheek marks in a dull face paint | Ash Walker, with the forearm marks in the canyon's dull red |
  | Crown Peaks | Cave-Kin (the feral cavemen's kits) | Bare V2 head with cropped hair (the women's plait); hoods on the Grey Pelt child and the Wind Wrap woman | Parka: sleeves and trousers in the kit's cloth |
  | Embercrest Badlands | Goliath (Tall Folk) | Bare V2 head with the Goliath topknot (men), a bun (women) or the children's knots and bands | Plain, on the shipped wide-arm rig (below) |
  | Siltfen Marsh | Fen-Tidal | Fen-Tidal head with fins | Plain |

- **Splitstone face paint.** The Ash Walker head paints glowing ember bars on the cheeks. On the canyon kits they read as a red mask, so they are drawn in a dull ash-rose (`Mat_CanyonFaceMark`); the Ochre Lines man keeps red ochre, as on his shipped kit.
- **Crown Peaks parkas.** A parka kit wears its cloth from wrist to ankle: the base body's kilt, flap, sleeves and trousers take the kit colour, with lining stripes on the sleeves. `dress_torso` and the limbs take optional surfaces for this; their defaults are the old ones.
- **Embercrest rig.** The shipped Embercrest bodies are not on the standard rig: their shoulders, elbows, wrists and hips sit further out (shoulder x 0.236 on the Ash Dust adults, 0.251 on the other adults, 0.237 on the children, against 0.220), while the knuckles, knees, feet and spine stay put. The candidates carry the same joints. The generator moves the arm and hip geometry onto them by blending each bone's own move by the skin weights, so the hands still close on held weapons. The first gate run caught this (below).
- **Torso.** The V2 base shape, as in Phases B and C. A kit band replaces the pelvis wrap, and the tabard is leather, so only the waist band and wrist cuffs are `FactionTrim`.
- **Dressing.** New helpers: chipped-flake fringes, hoods with a fur rim, sleeve stripes, hem beads, the Goliath topknot and twin knots, a shoulder fur and a strap panel. The Phase C helpers (bands, fringes, zigzags, baldrics, necklaces, toggles, pouches, the fleece collar) do the rest.
- **Colours.** Each body keeps its shipped skin and kit colours. Kit colours are their own materials, so the trim keeps the exact name `FactionTrim`, with the neutral base colour (0.82, 0.69, 0.51) that the game always replaces.
- **Skeleton.** Each body keeps its shipped armature node scale (0.68–1.41; the Embercrest people are the tallest in the game). Children use the Phase A child squash and head lift.
- **Height.** `fit_top` moves only the head-weighted part above the skull, and it acted on 38 bodies here:
  - It flattens the tall Ash Walker hair to the shipped Splitstone heights (k 0.27–0.91), and lowers the Goliath topknot on some Embercrest bodies (k 0.55–0.65).
  - It lifts the hair, plait or hood where the shipped top sits higher, as on the Crown Peaks parkas (k about 1.24) and the Shell Scale child (k 1.70). The Ash Dust woman's bun is stretched most (k 2.61) to reach her shipped topknot, and reads as a tall bun.
  - No skull, face or body vertex moves.
- **AO, export, determinism.** AO is baked into `COLOR_0`; skinned, no clips. A second full build was byte-identical to the gated files.

| Kit | Signature pieces |
| --- | --- |
| Chert Flakes | The man's dark belt with chert flakes; the woman's flake skirt fringe front and back; the child's dark necklace |
| Ember Beads | An obsidian and red bead necklace (red on the child) and a pouch |
| Ochre Lines | A red chest band and an edge fringe at the hem; the woman's light plait, red baldric and beads; the man's red ochre face marks |
| Rim Cloak | A chert-flake cape across the back; an edge baldric with pale beads; the woman's bun, the child's headband |
| Bone Toggles | An oxide parka with a weave collar and sleeve stripes; bone toggles (the man's crossed straps); a pouch |
| Grey Pelt | A grey pelt parka with a two-tone fleece collar and a bone disc; the child's hood |
| White Stitch | White zigzag stitching across the chest (twice on the adults), stitched sleeves and hem beads |
| Wind Wrap | A slate parka with a wide charcoal baldric and beads; the woman's fur-rimmed hood, the child's toggle |
| Ash Dust | Ash linen; the man's topknot and pouch; the woman's bun and ash baldric; the child's twin knots and dark zigzags |
| Obsidian Cord | The man's crossed rust cords with a glass disc; the woman's bun and rust front panel; the child's rust necklace |
| Red Hide | A russet front panel, bone disc and a fringe cape at the back; the man's beard, the woman's bun |
| Tusk Toggle | A pale strap panel with sable toggles and a shoulder fur; the man's topknot, the woman's bun, the child's band and tusk pin |
| Bog Hide | A peat fringe cape; the man's crossed scute straps, the woman's baldric with clay discs and a pouch, the child's clay necklace |
| Reed Cloak | A reed fleece collar; the man's cord baldric, the woman's plait and shell necklace, the child's clay disc |
| Shell Scale | The man's seven shell scales; shell necklaces and the woman's shell hem beads |
| Silt Paint | Two moss zigzag bands; the man's pouch, the woman's cord baldric |

## Per body

Triangles, surfaces and heights are as Godot imports them, counted by the probe. Height is the mesh top at rest, in exported metres; bytes are the GLB file sizes.

| Body | Triangles | Surfaces | Height (m) | Bytes |
| --- | ---: | ---: | --- | ---: |
| `chert_flakes_man` | 2,694 → 1,518 | 16 → 17 | 2.040 → 2.053 | 341,088 → 212,308 |
| `chert_flakes_woman` | 2,774 → 1,784 | 18 → 16 | 1.959 → 1.971 | 353,672 → 245,944 |
| `chert_flakes_child` | 2,850 → 1,516 | 16 → 16 | 1.421 → 1.430 | 357,164 → 210,872 |
| `ember_beads_man` | 3,454 → 1,632 | 16 → 16 | 2.049 → 2.062 | 419,688 → 223,948 |
| `ember_beads_woman` | 4,308 → 1,878 | 16 → 16 | 1.955 → 1.967 | 509,912 → 254,712 |
| `ember_beads_child` | 2,514 → 1,564 | 15 → 17 | 1.464 → 1.473 | 319,244 → 218,652 |
| `ochre_lines_man` | 2,828 → 1,590 | 15 → 16 | 2.015 → 2.028 | 350,564 → 221,188 |
| `ochre_lines_woman` | 2,852 → 1,778 | 15 → 16 | 1.950 → 1.962 | 354,748 → 245,032 |
| `ochre_lines_child` | 2,598 → 1,578 | 14 → 15 | 1.423 → 1.432 | 325,344 → 218,140 |
| `rim_cloak_man` | 2,888 → 1,630 | 17 → 17 | 1.992 → 2.005 | 361,964 → 227,636 |
| `rim_cloak_woman` | 3,458 → 1,636 | 17 → 17 | 2.029 → 2.017 | 422,720 → 228,364 |
| `rim_cloak_child` | 2,834 → 1,654 | 17 → 18 | 1.427 → 1.429 | 356,540 → 231,340 |
| `bone_toggles_man` | 5,214 → 1,562 | 15 → 16 | 2.100 → 2.087 | 602,612 → 217,452 |
| `bone_toggles_woman` | 4,142 → 1,494 | 15 → 16 | 2.029 → 2.017 | 488,160 → 208,800 |
| `bone_toggles_child` | 3,822 → 1,386 | 14 → 16 | 1.462 → 1.453 | 453,776 → 195,412 |
| `grey_pelt_man` | 3,720 → 1,502 | 15 → 16 | 2.156 → 2.143 | 444,532 → 209,296 |
| `grey_pelt_woman` | 4,210 → 1,574 | 15 → 16 | 2.061 → 2.048 | 497,708 → 218,344 |
| `grey_pelt_child` | 4,322 → 1,542 | 14 → 16 | 1.469 → 1.478 | 503,160 → 214,252 |
| `white_stitch_man` | 3,664 → 1,534 | 14 → 15 | 2.142 → 2.128 | 435,100 → 213,824 |
| `white_stitch_woman` | 3,556 → 1,606 | 14 → 15 | 2.048 → 2.036 | 425,080 → 222,460 |
| `white_stitch_child` | 4,272 → 1,460 | 14 → 15 | 1.464 → 1.455 | 496,700 → 204,136 |
| `wind_wrap_man` | 3,614 → 1,498 | 14 → 16 | 2.065 → 2.052 | 432,864 → 210,272 |
| `wind_wrap_woman` | 4,128 → 1,550 | 14 → 16 | 2.080 → 2.068 | 483,984 → 216,464 |
| `wind_wrap_child` | 4,278 → 1,498 | 15 → 16 | 1.446 → 1.437 | 506,812 → 210,040 |
| `ash_dust_man` | 2,752 → 1,290 | 15 → 12 | 2.686 → 2.702 | 342,684 → 178,424 |
| `ash_dust_woman` | 4,128 → 1,424 | 15 → 14 | 2.895 → 2.878 | 488,500 → 198,412 |
| `ash_dust_child` | 4,020 → 1,402 | 14 → 13 | 1.890 → 1.878 | 474,540 → 193,972 |
| `obsidian_cord_man` | 3,308 → 1,510 | 14 → 13 | 2.915 → 2.898 | 401,524 → 207,232 |
| `obsidian_cord_woman` | 3,162 → 1,356 | 14 → 14 | 2.636 → 2.627 | 387,396 → 189,452 |
| `obsidian_cord_child` | 3,328 → 1,424 | 15 → 14 | 1.930 → 1.924 | 404,796 → 198,524 |
| `red_hide_man` | 3,246 → 1,466 | 14 → 14 | 2.765 → 2.782 | 395,692 → 203,648 |
| `red_hide_woman` | 3,414 → 1,408 | 14 → 15 | 2.673 → 2.664 | 412,772 → 197,900 |
| `red_hide_child` | 3,322 → 1,434 | 14 → 15 | 1.852 → 1.864 | 403,000 → 201,464 |
| `tusk_toggle_man` | 3,410 → 1,346 | 14 → 12 | 2.725 → 2.742 | 412,072 → 185,644 |
| `tusk_toggle_woman` | 4,064 → 1,332 | 14 → 13 | 2.657 → 2.648 | 481,380 → 184,924 |
| `tusk_toggle_child` | 3,696 → 1,318 | 15 → 12 | 1.872 → 1.860 | 438,788 → 181,436 |
| `bog_hide_man` | 4,912 → 1,598 | 16 → 15 | 2.000 → 1.992 | 577,348 → 221,488 |
| `bog_hide_woman` | 5,140 → 1,820 | 16 → 15 | 1.944 → 1.932 | 601,464 → 248,188 |
| `bog_hide_child` | 3,986 → 1,726 | 16 → 15 | 1.328 → 1.333 | 476,808 → 237,096 |
| `reed_cloak_man` | 3,386 → 1,666 | 17 → 15 | 2.019 → 2.007 | 413,812 → 229,168 |
| `reed_cloak_woman` | 4,832 → 1,758 | 19 → 16 | 1.886 → 1.879 | 573,024 → 239,532 |
| `reed_cloak_child` | 2,956 → 1,792 | 17 → 16 | 1.349 → 1.341 | 368,504 → 245,596 |
| `shell_scale_man` | 5,922 → 1,490 | 15 → 14 | 2.012 → 2.004 | 678,604 → 204,176 |
| `shell_scale_woman` | 7,008 → 1,822 | 15 → 15 | 1.934 → 1.923 | 796,836 → 249,108 |
| `shell_scale_child` | 4,246 → 1,702 | 16 → 15 | 1.367 → 1.359 | 503,932 → 233,688 |
| `silt_paint_man` | 3,174 → 1,462 | 18 → 14 | 1.917 → 1.928 | 390,544 → 203,080 |
| `silt_paint_woman` | 4,618 → 1,888 | 18 → 16 | 1.964 → 1.953 | 546,104 → 259,096 |
| `silt_paint_child` | 3,894 → 1,716 | 16 → 14 | 1.300 → 1.306 | 464,816 → 234,312 |
| **Total** | **180,918 → 75,114** | | | **21,678,076 → 10,404,448** |

- Every body is within the 1,900-triangle target. The tightest are `silt_paint_woman` at 1,888, `ember_beads_woman` at 1,878 and `shell_scale_woman` at 1,822.
- Installing the 48 would shrink the four region folders by 11,273,628 bytes (about 10.8 MB, 52 %).
- **Embedded clips dropped.** As in Phase C, each shipped regional body embeds `Idle-loop` and `Walk-loop`; the candidates embed none. The game never plays them: for a regional body, `CragBornTrial` creates an `AnimationPlayer` if there is none and always replaces the default library with the fallback body's clips (`_ensure_base_clips_from_fallback`). All gates below pass without them.

## Contracts kept

A scratch probe, `tmp/outfit_v2d/probe_outfit_v2d.gd` (the Phase C probe with the 48 Phase D slugs), compared each candidate with its shipped body, both imported in the test worktree (the shipped copies under `res://tmp/outfit_shipped/<region>/`). Case `outfitv2phd-probe-2` passed 576 checks:

- **Skeleton.** The same 17 joint names and parenting.
- **Rest positions.** Every joint, armature node scale included, measured 0.00 mm from the shipped body, so held weapons and offhands sit where they did. This includes the wide Embercrest arms.
- **Height.** Every top within 2 cm of the shipped top; the largest gap is 1.7 cm (`tusk_toggle_man`).
- **Trim.** Exactly one trim surface, named `FactionTrim`.
- **COLOR_0** on every surface; at most 1,900 triangles; no clips.
- **Faction colour.** A `CragBornTrial` built with `setup_kit(..., Color(0.18, 0.42, 0.86), ...)` marks the trim surface of all 48 candidates with the test tint.

**A visible change.** As in Phases B and C, none of the 48 shipped bodies has a trim material. With V2, people in these regions wear their faction's colour on the waist band and wrist cuffs; unaffiliated people get the pale neutral.

## Gates

With the 48 candidates in the test worktree, reimported headless (exit 0, no errors), each suite ran through the GPU-locked runner. No run logged an `error -10` line.

| Case | What it covers here | Result |
| --- | --- | --- |
| `outfitv2phd-probe-2` | The contracts above | Passed, 576 checks |
| `outfitv2phd-glb-2` (`verify_glb_assets`) | Every regional body resolves and imports with the 17-bone skinned body | Passed, 673 checks |
| `outfitv2phd-tribe-2` (`verify_living_tribe`) | Lineage people, kit identity through a v5 save and load, families | 149 passed, 1 failed (baseline, below) |
| `outfitv2phd-equip-2` (`verify_equipment_system`) | People holding weapons and offhands | Passed, 332 checks |
| `outfitv2phd-save-2` (`verify_campaign_save`) | Outfits through save and load | Passed, 400 checks |
| `outfitv2phd-ui-2` (`verify_campaign_ui --large-ui`) | Portraits and the unit inspector | Passed |
| `outfitv2phd-raid-2` (`verify_raid_types`) | Rival colonists and raid parties | Passed, 77 checks |
| `outfitv2phd-dipl-2` (`verify_diplomacy_leaders`) | Rival leaders and envoys | Passed |

**The one failure is in the baseline.** `verify_living_tribe` fails "All 64 elder portraits resolve in the shared lookup", exactly as in Phases B and C: the lookup has 34 kits, so the verifier's expected total of 64 is stale. It does not touch any body.

**The first run (`-1` cases) caught the Embercrest rig.** On the first build the probe failed 12 checks: every Embercrest body had its arm joints 16–73 mm from the shipped ones (worst `red_hide_man`, `LowerArm.L` 73.29 mm), because the shipped Embercrest rig is wider than the standard one. The other suites passed on that build too. After the rig fix above, the whole set ran again as the `-2` cases on the final files.

## Review sheets

- `tmp/outfit_v2d/cmp/sheet_front_{0,1,2,3}.png` and `sheet_back_{0,1,2,3}.png`: one sheet per region (Splitstone Canyon, Crown Peaks, Embercrest Badlands, Siltfen Marsh), each kit as shipped man, woman and child, then the candidates.
- `tmp/outfit_v2d/cmp/<kit>.png`: each kit on its own, back view above and front below.

## What changed after the first build

The first full build had two adults over 1,900 triangles (`ochre_lines_woman` 1,984, `reed_cloak_woman` 1,964). The review sheets also showed look problems. The fixes:

- The Ochre Lines and Reed Cloak women wear a light plait in place of the lineage braid (now 1,778 and 1,758). The Rim Cloak woman wears her bun without the braid.
- The Ash Walker cheek embers, which read as a red mask on the canyon kits, are drawn in the dull face paint.
- The Crown Peaks parkas were broken by brown leather at the kilt and flap; the parka cloth now runs unbroken from collar to ankle.
- Larger Ember Beads necklace beads; an edge-coloured Rim Cloak baldric; a weave collar on Bone Toggles; the Grey Pelt band in dark pelt; larger shell scales on the Shell Scale man; a necklace for the Reed Cloak woman.
- The Tusk Toggle panel and shoulder fur moved to the shipped side, with the panel in pale bone.
- The Embercrest rig, after the first gate run.

**Still close to the shipped look, by choice.** The Bone Toggles oxide parka is near the skin tone, as on the shipped kit.

## The Phase A, B and C paths are unchanged

The generator still builds the installed Phase A, B and C bodies byte for byte (checked: `deeproot_man`, `deep_delve_woman`, `foam_line_man`, `tidecaller_child`, `hearth_weave_man`, `barkwrap_child`, `shell_cord_woman`, `fleece_wrap_woman`). The Phase D additions are new code paths. The shared helpers that changed, `dress_torso`, `_kit` and `build_body`, gained optional arguments or kit fields whose defaults reproduce the old output.

## Owner decision (9 December 2026)

1. **Install.** Approved and done. The installed files match the gated hashes.
