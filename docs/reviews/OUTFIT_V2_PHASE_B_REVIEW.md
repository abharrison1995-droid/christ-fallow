# Outfit bodies V2: Phase B review

**9 December 2026.** Phase B of the [outfit bodies plan](../design/OUTFIT_BODIES_V2.md) rebuilds the 24 curated bodies in `assets/models/characters/regional/curated/` in the Prehistoric V2 style: Cinder Veil, Deep Delve, Ember Brand, Foam Line, Frost Mane, Magma Scar, Thorn Weave and Tidecaller, each as man, woman and child.

- **Status: installed on 9 December 2026 with the owner's approval, not committed.** The 24 bodies in `assets/models/characters/regional/curated/` are byte-identical to the gated files (SHA-256 hashes in `tmp/outfit_v2b/gated.sha`). The main checkout was reimported headless (exit 0), and no `.import` sidecar changed.
- The probe and gates ran on these exact files in a fresh test worktree from `583962f`, `%TEMP%/cf-outfit-v2-phb`. `2407668` since then changes only Cave-Kin files and the generator's Cave-Kin path.
- The generator is `tools/assets/generate_outfit_bodies_v2.py`, extended with a curated-kit table. The Phase A path in it is unchanged (see the last section).

## How the bodies are built

- **Base.** As in Phase A: `body`, `head` and `limbs` from `generate_crag_born.py` with `PilotMesh`. `generate_crag_born.py` and `generate_tribesman_rig.py` are unchanged.
- **Heads.** Each kit takes the V2 lineage head that matches its people:

  | Kit | Head | Limbs |
  | --- | --- | --- |
  | Cinder Veil | Ash Walker locks | Ash Walker |
  | Deep Delve, Ember Brand | Bare V2 head with cropped hair (the kit adds it) | Plain |
  | Foam Line | Swift-Kin headwear | Plain |
  | Frost Mane | Cave-Kin mane with jaw tusks | Plain |
  | Magma Scar | Goliath hair; the woman has a bare head with twin knots | Plain |
  | Thorn Weave | Stalker headwear | Plain |
  | Tidecaller | Fen-Tidal fins | Plain |

- **Torso.** The torso keeps the V2 base shape. A kit colour band replaces the pelvis wrap (Frost Mane and Thorn Weave keep hide). The base tabard is drawn in leather, as in the Phase A follow-up, so only the waist band and wrist cuffs are `FactionTrim`.
- **Baldric.** The base baldric is mostly buried in the torso. Each kit draws a new one fitted to the torso surface instead: a flat strap over the figure's right shoulder to the left hip, as on the shipped kits, carried round the back. Beads or discs run down its front.
- **Colours.** Each kit recolours the shared materials in place to its shipped colours and adds its own kit materials, so the trim keeps the exact name `FactionTrim`. Its base colour is a neutral (0.82, 0.69, 0.51); the game always replaces it with the faction or neutral colour.
- **Skeleton.** Each body keeps its shipped armature node scale (0.54–1.38). Children use the Phase A child squash and head lift.
- **Height.** Where a V2 head's hair or crest would miss the shipped top by more than 1.2 cm, the generator stretches or compresses only the head-weighted part above the skull to meet it (`fit_top`). It moved six bodies: Cinder Veil man and child, Foam Line man, Thorn Weave woman and child, Tidecaller man. No skull, face or body vertex moves.
- **AO, export, determinism.** AO baked into `COLOR_0`; skinned, no clips. Builds are byte-identical from run to run.

| Kit | Signature pieces | Colours kept from the shipped body |
| --- | --- | --- |
| Cinder Veil | Ember face veil over the lower face, knotted at the back; ember-dyed baldric with fibre beads; ash skin and pale locks | Ash skin, indigo cloth, ember veil |
| Deep Delve | Cropped hair, ochre headband, sandstone ear spools, the woman's bun; six large sandstone discs on the baldric | Ochre hide, sandstone |
| Ember Brand | Cropped hair with a short tail and clay tie (the child: twin knots); three ember chest stripes | Clay hide, ember paint |
| Foam Line | Bone hair pin; seven shell and cream discs | Reed cloth, sand hide, shell and cream beads |
| Frost Mane | Mane and tusks; seven bone-white discs | Fleece hide, bone white |
| Magma Scar | Ember cheek scar; chest stripes; the woman's twin knots | Ember scar, skin and hair |
| Thorn Weave | Four thorn bars with bone tips hanging from the belt; green skin paint | Forest cloth, thorn spike, skin paint |
| Tidecaller | Fins and gold eyes; six shell discs with one gold | Fin skin, indigo hide, gold |

The shipped Deep Delve, Foam Line, Frost Mane and Tidecaller bodies wear two crossed straps; V2 has one baldric with larger discs, which reads better at game distance and keeps the triangle budget.

## Per body

Triangles, surfaces and heights are as Godot imports them, counted by the probe. Height is the mesh top at rest, in exported metres.

| Body | Triangles | Surfaces | Height (m) | Bytes |
| --- | ---: | ---: | --- | ---: |
| `cinder_veil_man` | 2,840 → 1,646 | 13 → 14 | 2.105 → 2.118 | 318,332 → 224,236 |
| `cinder_veil_woman` | 3,206 → 1,892 | 14 → 14 | 2.023 → 2.023 | 359,568 → 254,892 |
| `cinder_veil_child` | 2,808 → 1,634 | 13 → 14 | 1.480 → 1.471 | 314,788 → 222,512 |
| `deep_delve_man` | 3,690 → 1,542 | 14 → 13 | 1.988 → 1.988 | 410,424 → 209,164 |
| `deep_delve_woman` | 3,690 → 1,580 | 14 → 13 | 1.890 → 1.892 | 410,424 → 213,588 |
| `deep_delve_child` | 3,690 → 1,530 | 14 → 13 | 1.380 → 1.385 | 410,588 → 207,800 |
| `ember_brand_man` | 3,342 → 1,536 | 14 → 14 | 1.949 → 1.949 | 372,504 → 211,340 |
| `ember_brand_woman` | 3,342 → 1,536 | 14 → 14 | 1.881 → 1.882 | 372,768 → 211,620 |
| `ember_brand_child` | 3,910 → 1,536 | 14 → 14 | 1.350 → 1.347 | 433,300 → 211,220 |
| `foam_line_man` | 3,034 → 1,554 | 15 → 13 | 1.506 → 1.497 | 342,504 → 211,508 |
| `foam_line_woman` | 3,416 → 1,832 | 15 → 14 | 1.425 → 1.425 | 384,384 → 247,668 |
| `foam_line_child` | 3,018 → 1,542 | 14 → 13 | 1.040 → 1.038 | 339,568 → 209,988 |
| `frost_mane_man` | 3,294 → 1,608 | 13 → 11 | 2.124 → 2.124 | 367,616 → 214,888 |
| `frost_mane_woman` | 3,692 → 1,886 | 13 → 11 | 2.022 → 2.022 | 410,672 → 249,104 |
| `frost_mane_child` | 3,294 → 1,596 | 13 → 11 | 1.448 → 1.445 | 367,276 → 212,984 |
| `magma_scar_man` | 2,724 → 1,548 | 11 → 13 | 2.783 → 2.783 | 304,408 → 211,800 |
| `magma_scar_woman` | 2,788 → 1,612 | 13 → 14 | 2.686 → 2.686 | 313,104 → 220,324 |
| `magma_scar_child` | 2,680 → 1,492 | 12 → 13 | 1.932 → 1.943 | 300,876 → 204,816 |
| `thorn_weave_man` | 2,758 → 1,556 | 13 → 13 | 2.292 → 2.292 | 310,312 → 214,040 |
| `thorn_weave_woman` | 2,834 → 1,834 | 14 → 14 | 2.106 → 2.119 | 319,324 → 249,920 |
| `thorn_weave_child` | 2,758 → 1,822 | 13 → 14 | 1.552 → 1.543 | 310,076 → 248,204 |
| `tidecaller_man` | 3,252 → 1,546 | 15 → 13 | 1.900 → 1.911 | 365,704 → 210,432 |
| `tidecaller_woman` | 3,650 → 1,824 | 16 → 14 | 1.879 → 1.879 | 410,200 → 246,248 |
| `tidecaller_child` | 3,650 → 1,812 | 16 → 14 | 1.309 → 1.306 | 410,164 → 244,720 |
| **Total** | **77,360 → 39,496** | | | **8,658,884 → 5,363,016** |

- Every body is within the 1,900-triangle target. The tightest is `cinder_veil_woman` at 1,892.
- Installing the 24 would shrink `characters/regional/curated/` by 3,295,868 bytes (about 3.1 MB, 38 %). As in Phase A, the shipped bodies carry no clips here, so the saving comes from the halved geometry.

## Contracts kept

A scratch probe, `tmp/outfit_v2b/probe_outfit_v2b.gd` (the Phase A probe with the curated slugs), compared each candidate with its shipped body, both imported in the test worktree (the shipped copies under `res://tmp/outfit_shipped/`). Case `outfitv2phb-probe-2` passed 288 checks:

- **Skeleton.** The same 17 joint names and parenting.
- **Rest positions.** Every joint, armature node scale included, measured 0.00 mm from the shipped body, so held weapons and offhands sit where they did.
- **Height.** Every top within 2 cm of the shipped top. The first run failed six bodies on this (by 2.2–8.0 cm, all hair or crest); `fit_top` fixed them.
- **Trim.** Exactly one trim surface, named `FactionTrim`.
- **COLOR_0** on every surface; at most 1,900 triangles; no clips.
- **Faction colour.** A `CragBornTrial` built with `setup_kit(..., Color(0.18, 0.42, 0.86), ...)` marks the trim surface of all 24 candidates with the test tint.

**A visible change.** None of the 24 shipped bodies has any trim material, so curated people have never shown a tribe colour. With V2, a curated person wears their faction's colour on the waist band and wrist cuffs; unaffiliated people get the pale neutral, as in Phase A.

## Gates

With the 24 candidates in the test worktree, reimported headless (exit 0, no errors; only the 24 GLBs changed in content), each suite ran through the GPU-locked runner. No run logged an `error -10` line.

| Case | What it covers here | Result |
| --- | --- | --- |
| `outfitv2phb-probe-2` | The contracts above | Passed, 288 checks |
| `outfitv2phb-glb-1` (`verify_glb_assets`) | Every curated body resolves and imports with the 17-bone skinned body | Passed, 673 checks |
| `outfitv2phb-tribe-1` (`verify_living_tribe`) | Tidecaller people, curated kit identity through a v5 save and load, families | 149 passed, 1 failed (baseline, below) |
| `outfitv2phb-equip-1` (`verify_equipment_system`) | Cinder Veil people holding weapons and offhands | Passed, 332 checks |
| `outfitv2phb-save-1` (`verify_campaign_save`) | Curated outfits through save and load | Passed, 400 checks |
| `outfitv2phb-ui-1` (`verify_campaign_ui --large-ui`) | Portraits and the unit inspector | Passed |

**The one failure is in the baseline.** `verify_living_tribe` fails "All 64 elder portraits resolve in the shared lookup". All 68 per-kit elder checks before it pass: the lookup now has 34 kits, so the verifier's expected total of 64 is stale. The same suite on the shipped curated bodies (`outfitv2phb-tribe-base-1`, worktree `%TEMP%/cf-outfit-v2b` at `583962f`) fails the same check and passes the same 149. It does not touch any body.

## Review sheets

- `tmp/outfit_v2b_review/curated_compare_cinder_veil.png` and `curated_compare_frost_mane.png`: the standard sheets from `render_compare_sheet.py`, four kits each, shipped on the left, candidate on the right, with the 1.8 m figure. This camera sees the bodies from behind (the baldric's back run, the knots and fins).
- `tmp/outfit_v2b_review/curated_compare_front_*.png`: the same from the front (`tmp/outfit_v2/render_front_sheet.py`); in this view the candidate is on the left.
- A `_<slug>.png` file beside each sheet holds each row on its own.
- The sheet labels count 80 more triangles than Godot, for shipped and candidate alike, as in Phase A. The table uses Godot's count.
- `tmp/outfit_v2b/cmp/sheet_front_{0,1}.png` and `sheet_back_{0,1}.png`: quick lineups, shipped man, woman and child, then the candidates.

## The Phase A path is unchanged

The quieter Cave-Kin tabard and the two cave weapons are installed and committed (`2407668`). The Phase B generator still builds those eight files byte for byte as installed, so the curated-kit additions do not touch the Cave-Kin path.

## Owner decision (9 December 2026)

1. **Install.** Approved and done. The installed files match the gated hashes.
