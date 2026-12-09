# Outfit bodies V2: Cave-Kin first, then the regional tribes

**Status on 9 December 2026.** All four phases are installed with the owner's approval: see the [Phase A](../reviews/OUTFIT_V2_PHASE_A_REVIEW.md), [Phase B](../reviews/OUTFIT_V2_PHASE_B_REVIEW.md), [Phase C](../reviews/OUTFIT_V2_PHASE_C_REVIEW.md) and [Phase D](../reviews/OUTFIT_V2_PHASE_D_REVIEW.md) reviews. Each phase needs the owner's approval before anything is installed. This plan comes after the [environment overhaul](ENVIRONMENT_ASSET_OVERHAUL.md) and runs alongside the settlement pass Codex is finishing, without touching its files.

## Why

The Prehistoric V2 rollout (`71ee6c2`) rebuilt the player tribe's lineage bodies. It did not touch the outfit bodies that replace a lineage body outright:

| Group | Files | Bytes | Last changed | Who wears them |
| --- | ---: | ---: | --- | --- |
| Cave-Kin (`assets/models/cave/deep_dwellers/`) | 6 | 2,329,484 | 6 Dec, Hollow Jaw | Deeproot Listener, Gloomcap Tender and Gloomcap Child in the Hollow Jaw, and descendants who inherit the outfit |
| Regional kits (`characters/regional/<region>/`) | 96 | 43,369,096 | 4 Dec, Track B | Rival tribes, nomads and unaffiliated people, chosen by lineage and faction |
| Curated kits (`characters/regional/curated/`) | 24 | 8,658,884 | 4 Dec, Track B | Regional people with a named outfit, and their descendants |

So most people the player meets outside their own tribe still wear pre-V2 bodies.

## What the audit found

- **Same rig.** All 126 bodies use the 17-joint V2 tribesman skeleton, so V2 replacements need no rig or animation work.
- **The pre-V2 look.** No vertex colours, so no AO bake, and 13–16 flat materials per body. Their triangle counts run from 1,624 to 5,294; the V2 lineage bodies run from 1,380 to 1,894.
- **Embedded clips are unused.** Outfit bodies take their clips from the fallback lineage body at runtime (`CragBornTrial._ensure_base_clips_from_fallback`), so their embedded clips (1.3 MB over all 126) can be dropped.
- **Children are prebuilt at child scale.** Outfit bodies skip the runtime child scale, so a V2 child body must keep the shipped child proportions and height.
- **A trim bug.** All six Cave-Kin bodies name their trim material `FactionTrim.001`. `merge_and_apply_materials` matches only `FactionTrim` or `Mat_Trim`, so their trim never takes the tribe colour and stays pale cream. It is the large pale area in the review sheet. A recruited Deeproot keeps cream trim instead of the player's colour.
- **Bytes.** V2 bodies carry vertex colours, so a V2 body of about 1,700 triangles weighs roughly what a 3,000-triangle pre-V2 body does. Expect size to stay roughly level, and expect no large space saving from this work.

## Contracts to keep

- Paths and names: `cave/deep_dwellers/{deeproot,gloomcap}_{man,woman,child}.glb`, `characters/regional/<region>/<kit>_<age>.glb` and `characters/regional/curated/<kit>_<age>.glb`. `curated_body_path` and `regional_body_path` must not change.
- The skeleton and its bone names, a `Skeleton3D` found by `find_child`, and the armature node renamed to `TribesmanArmature` at runtime.
- One trim material named exactly `FactionTrim`, so faction colour works.
- Grip points: the deep shiv and gloom club mount on `Hand.R`/`Hand.L` at the shared grip offsets. The hand positions must stay within a few millimetres of the shipped bodies.
- The child bodies' prebuilt scale.
- Identity: each kit keeps its colours and signature pieces, so the ten Cave-Kin portraits in `assets/ui/portraits/round2_cave/` still match. Deeproot keeps antler, mask bone and ochre paint. Gloomcap keeps bat-wing hide and fungus dye.
- The 1,300-triangle settlement cap does not apply to people. The target is the V2 lineage range, at most 1,900 triangles per body.

## Pipeline

A new generator, `tools/assets/generate_outfit_bodies_v2.py` (LF), runs in Blender 4.5:

1. Builds the V2 base body by calling `body`, `head` and `limbs` from `generate_crag_born.py` with `PilotMesh`, with no changes to that file.
2. Adds each kit's dressing as `PilotMesh` parts: wraps, cloaks, masks, antlers, beads and so on, read from a kit table.
3. Bakes AO into vertex colours (`mesh.build(armature, bake_ao=True)`) and keeps one `FactionTrim`.
4. Exports skinned, with no animations.
5. Stages to `tmp/outfit_v2_staging/` and installs on approval only.

The checks for each phase:

- A probe that compares each candidate with the shipped body: the joint list, the `FactionTrim` name, the hand and head bone positions within 5 mm, and the child height.
- A comparison sheet from `render_compare_sheet.py` with the 1.8 m figure, the shipped body on the left and the candidate on the right.
- Gates: `verify_glb_assets`, `verify_cave_expedition`, and `verify_campaign_ui` for portraits and the inspector.
- Phases B–D add the rival and raid suites that spawn regional people.

## Phases

| Phase | Scope | Files | Needs |
| --- | --- | ---: | --- |
| **A. Cave-Kin** | Deeproot and Gloomcap, man, woman and child; fixes the trim name | 6 | Owner approval of the sheet, then install |
| B. Curated kits | Cinder Veil, Deep Delve, Ember Brand, Foam Line, Frost Mane, Magma Scar, Thorn Weave, Tidecaller | 24 | Owner's go-ahead after A |
| C. Regional kits, first half | Awakening Valley, Sunbough Forest, Reedwater Shore, Earthroot Highlands | 48 | Owner's go-ahead |
| D. Regional kits, second half | Splitstone Canyon, Crown Peaks, Embercrest Badlands, Siltfen Marsh | 48 | Owner's go-ahead |

Phase A is the pilot. It settles the base body choice, the dressing style and the probe before the 120-file phases start. The two cave weapons (`gear/deep_dwellers/`, 23,316 bytes, no vertex colours) can join Phase A as a small extra.

## Out of scope

- Portrait repaints. If a V2 kit drifts from its portrait, the portrait job is a separate decision.
- New kits, new regions, and any change to which kit a faction wears.
- Space reclamation. It waits until Codex's settlement pass lands. This work adds nothing to the deletion list, since every file is replaced in place.
