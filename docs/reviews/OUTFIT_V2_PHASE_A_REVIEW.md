# Outfit bodies V2: Phase A review

**9 December 2026.** Phase A of the [outfit bodies plan](../design/OUTFIT_BODIES_V2.md) rebuilds the six Cave-Kin bodies in `assets/models/cave/deep_dwellers/` in the Prehistoric V2 style and fixes their trim name.

- **Status: installed on 9 December 2026 with the owner's approval, not committed.** The six bodies in `assets/models/cave/deep_dwellers/` are byte-identical to the gated files. The main checkout was reimported headless (exit 0), and the `.import` sidecars did not change.
- The probe and gates ran on these exact files in a test worktree. Their SHA-256 hashes are in `tmp/outfit_v2/gated.sha`.
- The generator is `tools/assets/generate_outfit_bodies_v2.py`. It installs nothing: `--out` names the folder to write.

## How the bodies are built

- **Base.** Each body calls `body`, `head` and `limbs` from `generate_crag_born.py` with `PilotMesh`. `generate_crag_born.py` and `generate_tribesman_rig.py` are unchanged.
  - Man uses the `broad` variant, woman `braided`, child `child`.
  - The head uses the Cave-Kin mane, a swept-back mane with bone jaw tusks. It matches the swept hair in the portraits better than the Crag-Born braids do.
- **Kit table.** Each kit recolours the shared materials in place to the shipped linear colours, read from the old GLBs. It also adds three kit materials. Recolouring in place keeps the trim named exactly `FactionTrim`.
- **AO.** The AO is baked into COLOR_0 (`mesh.build(armature, bake_ao=True)`), as for the V2 lineage bodies.
- **Export.** The bodies are skinned with no clips (`export_animations=False`). The game takes clips from the fallback lineage body.
- **Deterministic.** A second build into another folder gave byte-identical files.

| Kit | Signature pieces | Colours kept from the shipped body |
| --- | --- | --- |
| Deeproot | Short antler beams with a forward tine; bone brow band and nasal bar (the mask); bone jaw tusks; ochre cheek stripes and upper-arm bands; fur and hide cowl with three bone plaques | Skin, hair, hair highlights, base hide, boots, antler, mask bone, ochre paint |
| Gloomcap | Bat-wing hide cowl and scalloped back cape with bone wing spars; bone jaw mask; fungus-dye collar, kilt band and sash (man: the shared baldric); one ochre brow mark | Skin, hair, hair highlights, base hide, boots, bat wing, fungus dye, mask bone, ochre paint |

### Matching the shipped skeleton

The shipped bodies do not sit on the plain V2 rig. Each has a scaled armature node: 1.06 for the man, 0.9964 for the woman and 0.7632 for the child. The child's joints are also squashed to 0.91 of their height, except the neck, which keeps a 0.1202 m rise. The generator reproduces this exactly.

The child head is enlarged about the Head joint (1.12 across, 1.23 tall before the squash), so the prebuilt child keeps the shipped height and its large-headed proportions.

## Per body

Triangles and surfaces are as Godot imports them, counted by the probe.

| Body | Triangles | Surfaces | Bytes | Height (m) | Clips | COLOR_0 | Trim material |
| --- | ---: | ---: | ---: | --- | --- | --- | --- |
| `deeproot_man` | 2,916 → 1,684 | 14 → 14 | 441,876 → 229,688 | 2.141 → 2.142 | 9 → 0 | no → yes | `FactionTrim.001` → `FactionTrim` |
| `deeproot_woman` | 3,314 → 1,894 | 14 → 14 | 485,104 → 255,736 | 2.013 → 2.014 | 9 → 0 | no → yes | `FactionTrim.001` → `FactionTrim` |
| `deeproot_child` | 2,916 → 1,604 | 14 → 14 | 441,796 → 219,560 | 1.487 → 1.489 | 9 → 0 | no → yes | `FactionTrim.001` → `FactionTrim` |
| `gloomcap_man` | 1,624 → 1,604 | 14 → 14 | 305,840 → 218,740 | 2.043 → 2.043 | 9 → 0 | no → yes | `FactionTrim.001` → `FactionTrim` |
| `gloomcap_woman` | 2,022 → 1,882 | 14 → 14 | 349,088 → 253,128 | 1.920 → 1.920 | 9 → 0 | no → yes | `FactionTrim.001` → `FactionTrim` |
| `gloomcap_child` | 1,624 → 1,592 | 14 → 14 | 305,780 → 216,952 | 1.448 → 1.445 | 9 → 0 | no → yes | `FactionTrim.001` → `FactionTrim` |
| **Total** | **14,416 → 10,260** | **84 → 84** | **2,329,484 → 1,393,804** | | | | |

- Every body is within the 1,900-triangle target. The tightest is `deeproot_woman` at 1,894: the braided variant's braids cost about 200 triangles.
- Installing the six would shrink `assets/models/cave/deep_dwellers/` by 935,680 bytes (about 914 KB, 40 %). The plan expected size to stay level. Most of the saving comes from dropping the nine unused embedded clips.
- Height is the top of the mesh at rest: the antler tips for Deeproot and the hair for Gloomcap.
- The sheet labels count 80 more triangles than Godot, for the shipped and candidate bodies alike. The table uses Godot's count.

## Contracts kept

A scratch probe, `tmp/outfit_v2/probe_outfit_v2.gd`, compared each candidate with its shipped body. Both were imported in the same test worktree (the shipped copies under `res://tmp/outfit_shipped/`). It passed 72 checks:

- **Skeleton.** Each body has the same 17 joint names and the same parenting.
- **Rest positions.** Every joint's rest position, armature node scale included, is within 5 mm of the shipped body. All six measured 0.00 mm, including Hand.L, Hand.R and Head, so the deep shiv and gloom club grips do not move.
- **Height.** Each child is within 1.1 cm of its shipped height (the tolerance was 2 cm). Each adult is within 1 mm.
- **Trim.** Each body has exactly one trim-like surface material, named `FactionTrim`.
- **COLOR_0** is present on every surface.
- **Size.** Each body has at most 1,900 triangles and no embedded clips.
- **Faction colour.** The probe built a `CragBornTrial` with `setup_kit(..., Color(0.18, 0.42, 0.86), ..., regional_body_override)` for each shipped and each candidate body. It then read the body's merged surfaces.

### Gates

With the six candidates in a fresh test worktree from `HEAD` (`d316af4`), reimported headless, each suite ran through the GPU-locked runner. Each exited 0 with its pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` line in `console.log` or `stderr.log`. No run logged an `error -10` line.

| Suite | What it covers here | Result |
| --- | --- | --- |
| Probe (`outfitv2a-probe-2`) | The contracts above | 72 passed |
| `verify_glb_assets` (`outfitv2a-glb-1`) | Every curated outfit body resolves and imports with the 17-bone skinned body | 673 passed |
| `verify_cave_expedition` (`outfitv2a-cave-1`) | The Hollow Jaw run: the three dwellers spawn with their weapons and portraits, retreat, the food-offer recruit and v5 restore | 161 passed |
| `verify_campaign_ui --large-ui` (`outfitv2a-ui-1`) | Portraits and the unit inspector | Passed |

No suite failed, so no unmodified-`HEAD` baseline run was needed. The six `.import` sidecars did not change on reimport.

## The trim fix

The shipped bodies named their trim `FactionTrim.001`. `merge_and_apply_materials` in `scripts/entities/skinned_tribesman_trial.gd` tints only `FactionTrim` or `Mat_Trim`, so their trim never took a faction colour.

- **Before.** In the probe, none of the six shipped bodies had a surface marked `has_faction_trim`, so a recruited Deeproot kept cream trim.
- **After.** All six candidates mark their trim surface with the test tint.
- **Why it happened.** The name collision came from creating a second material called `FactionTrim` in a scene that already had one. The generator recolours and renames the existing materials instead of creating new ones.
- **What players see.** Unrecruited dwellers (faction −1) get the neutral colour `HumanUnitVisuals` assigns, (0.75, 0.72, 0.65), so their trim stays pale, near the old cream. Recruits now wear the tribe colour on the waist band and tabard.

## Review sheets

Each sheet shows the shipped body on the left and the candidate on the right, with the 1.8 m figure between them, at the same scale and lighting.

- `tmp/outfit_v2_review/cave_kin_compare.png`: the standard sheet from `render_compare_sheet.py`. Its camera sees the bodies from behind, so it shows the cape, cowl and antlers.
- `tmp/outfit_v2_review/cave_kin_compare_front.png`: the same sheet from the front, for the masks, plaques and paint. It was rendered by a scratch copy of the sheet script with the view direction mirrored (`tmp/outfit_v2/render_front_sheet.py`); the tracked script is unchanged. In this view the candidate is on the left.
- `tmp/outfit_v2_review/style_reference_crag_born_broad.png`: the V2 lineage body `crag_born_broad` at the same scale, as the style reference.
- A `_<slug>.png` file beside each sheet holds each row on its own.

## Owner decisions (9 December 2026)

1. **Install.** Approved and done. The installed files match the gated hashes.
2. **Head.** Keep the Cave-Kin mane head for now.
3. **Unrecruited trim colour.** The pale neutral trim is accepted, as long as it stays quiet on an unrecruited dweller rather than reading as a faction colour.
4. **Cave weapons.** Approved for a V2 rebuild: `gear/deep_dwellers/deep_shiv.glb` and `gloom_club.glb`, keeping their grip origins. It gets its own staging and review before install.
5. **Phase B.** Not started. When it goes ahead, the 24 curated kits can reuse this generator's base, skeleton matching and probe, each with its own table entry and child measurements.

## Follow-up: quieter trim and the cave weapons

**Status: installed on 9 December 2026 with the owner's approval, not committed.** The six bodies in `assets/models/cave/deep_dwellers/` and the two weapons in `assets/models/gear/deep_dwellers/` match the gated SHA-256 hashes in `tmp/outfit_v2/gated2.sha`. The main checkout was reimported headless (exit 0) with no errors, and the `.import` sidecars did not change.

- **Quieter trim.** The V2 base draws its front tabard and rear flap all in trim. That made `FactionTrim` about 5.5% of each body's surface, against about 1.2% on the old bodies. The generator now draws that panel in the kit's dark boot leather. Only the waist band and wrist cuffs keep `FactionTrim`, so the trim falls to 1.9–2.2% of the surface. An unrecruited dweller's pale trim stays small, and a recruit still shows the tribe colour. Triangles, surfaces, skeletons and heights are unchanged.
- **Cave weapons.** `generate_outfit_bodies_v2.py` now also builds `gear/deep_dwellers/deep_shiv.glb` and `gloom_club.glb` in the V2 style, with AO in `COLOR_0`. Each keeps the grip at the origin with its length up the same axis, so the mount rotations in `crag_born_trial.gd` still apply. Each also keeps its stone surface (`Mat_Obsidian` and `Mat_Flint`), which the obsidian weapon tier lightens.

| Weapon | Triangles (old → new) | Surfaces | Bytes (old → new) | Look |
| --- | --- | ---: | --- | --- |
| deep_shiv | 80 → 104 | 4 | 9,392 → 13,744 | Obsidian leaf blade with an edge rim, bone handle and pommel, sinew wraps |
| gloom_club | 164 → 202 | 5 | 13,924 → 23,016 | Knotted gloom-wood shaft swelling to a heavy head with two burls, four flat flint shards wedged in, leather grip, sinew lashing and a bone butt knob |

Gates ran on these eight files in a fresh test worktree from `583962f` (`%TEMP%/cf-outfit-v2b`):

| Case | Result |
| --- | --- |
| `outfitv2b-probe-1` | Outfit probe passed, 72 checks; rest worst 0.00 mm, tint on all six |
| `outfitv2b-glb-1` | `verify_glb_assets` passed, 673 checks |
| `outfitv2b-cave-1` | `verify_cave_expedition` passed, 161 checks, including the held shiv and club |
| `outfitv2b-equip-1` | `verify_equipment_system` passed, 332 checks |
| `outfitv2b-ui-1` | `verify_campaign_ui --large-ui` passed |

All five exited 0 with no `FAIL`, `SCRIPT ERROR`, `Parse Error` or `error -10` lines. Sheets: `tmp/outfit_v2_review2/cave_weapons_compare.png` and `cave_kin_quiet_trim_front.png` (new on the left).

**Gloom club, second pass.** The owner found the first club odd. Its jawbone floated beside the head like a separate stick, and its two head bands made the head look like a canister. The club was redrawn as above, without the jawbone. The rebuilt file was gated again in the same worktree: `outfitv2c-glb-1` (673 checks), `outfitv2c-cave-1` (161) and `outfitv2c-equip-1` (332) all passed, exited 0 and had no failure lines. The bodies and the shiv did not change, and a rebuild reproduces all three files byte for byte. Close-up: `tmp/outfit_v2_review2/club_closeup_v3.png` (old on top, new below, three angles).
