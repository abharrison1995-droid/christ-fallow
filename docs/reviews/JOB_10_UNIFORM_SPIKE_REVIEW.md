# Job 10 uniform spike

Job 10 delivers ticket C0 from the [creator spec](../design/CHIEFTAIN_CREATOR.md): one shared tribal uniform on every lineage, built two ways so the owner can pick. The owner decides in [playtest Session 1](../PLAYTESTS.md#1-create-your-chieftain). **Provisional pick: approach B**, the skinned tunic overlay. `GameData.UNIFORM_APPROACH` selects it, so switching to A is a one-line change.

## The two approaches

- **A: palette remap (0 bytes, 0 triangles).** The lineage body's own clothing slots take the attire colours at merge time: `Mat_Hide` becomes the tunic colour, `Mat_FurDark` the hide, `Mat_Leather` the leather and `Mat_Fur` the fur. `FactionTrim` keeps the faction colour.
- **B: skinned overlay (160 triangles, about 30 KB per gender).** `tools/assets/generate_tribal_uniform.py` lofts a tunic, belt and knee-length kilt from the shared torso rings and exports `assets/models/characters/uniform/tribal_tunic_{man,woman}.glb`, skinned to the 17-joint rig.
  - At runtime its `TribalUniform` mesh moves under the body's own `Skeleton3D`, so it follows every clip.
  - Its slots `Mat_UniformTunic`, `Mat_UniformKilt` and `Mat_UniformBelt` take the attire colours. The trim takes the faction colour.
  - The body underneath keeps its own colours.
  - Children have no garment, so under B they fall back to A's palette.
- **Attires.** `GameData.TRIBAL_ATTIRES` holds three presets: Hearth Ochre (the default), Ash Grey and Moss Wrap. Each preset sets the tunic, hide, leather and fur colours.

## Who wears it

- **Members.** Every faction-0 member wears the tribe's attire on their lineage body, Chieftain included. `GameState.tribal_attire_for(unit)` is the single rule, and the HUD, rig and drawer all ask it.
  - Two kinds of unit are excluded: Cave-Kin, because their body carries their lineage look, and archetypes such as the Flintmask scout.
  - A member's curated whole-body outfit gives way to the uniform. `curated_outfit_id` stays on record, so the outfit returns if the unit leaves the tribe.
- **Joining.** `HumanUnit.convert_to_faction(0)` clears `curated_outfit_id` and the `use_regional_outfit` meta, so a joining band member gets their lineage head and hair back in the uniform.
  - Cave-Kin keep their curated identity.
  - Captives stay faction −3 and keep their own clothes until they join.
- **Outsiders.** Rivals, nomads and wild bands keep their regional and curated bodies.
- **The cache.** The merge cache key gains the approach and attire (`"B:hearth_ochre"`), so members in one attire share a merged mesh and each attire merges its own.
- **The drawer.** The Households Attire line shows the attire name for members.
- **Changing attire.** `GameState.set_tribal_attire()` validates the attire, stores it and redresses every live member. No screen calls it yet: the starter-attire picker arrives with C1/C2 (Job 13).
- **The save.** Faction 0 gains an optional `tribal_attire` string, set at New Game. A non-string value rejects the save. An unknown value is dropped and the default applies. Saves without the key load in the default attire. There is no per-unit field.

## Captures

`verify_tribal_uniform` writes three sheets. All use Ash Grey, the attire after the in-suite change, and gold faction trim.

1. **`tribal-uniform-a-b.png`, at the 12 m gameplay camera with the PSX filter.**
   - Rows: A before reload, A after, B before, B after.
   - Columns: the Crag-Born Spearman (spear, buckler, bone guard) and the Goliath Hunter (bow, quiver, pelt capelet) from the front, the same two from the back, then the Crag-Born in its own clothes for reference.
2. **`tribal-uniform-a-b-close.png`**: rows A and B after reload, at 7.5 m.
3. **`tribal-uniform-attires.png`**: the Goliath Hunter in each attire, A on top and B below.

**Both views.** In first person the Chieftain's tunic follows the body: it casts its shadow only. In third person it shows again. The suite checks both states.

**Why B is the pick:**
- **A barely reads.** It recolours only the loincloth, wraps and boots, because the lineage bodies are mostly bare skin. At gameplay distance the role gear covers most of what A changes.
- **B reads as one tribe.** It gives every lineage the same chest-and-kilt silhouette and a clear attire colour, and the role gear still sits on top.

## Triangle budget

The suite measures each live rig as mounted, with appearance seed 14 so the result is the same every run. Seed 14 gives the unarmoured Hunter the lineage fringe, its heaviest compatible state. The gear breakdown:
- **Spearman:** bone guard 76 and spear 72.
- **Hunter:** quiver 164, arrow 40, bow 126, fringe 272 and pelt capelet 96.


| Approach | Figure | Body | Overlay | Role gear | Overlay + gear | Total |
|---|---|---|---|---|---|---|
| A | Crag-Born Spearman | 1,894 | 0 | 148 | 148 | 2,042 |
| A | Goliath Hunter | 1,556 | 0 | 698 | 698 | 2,254 |
| B | Crag-Born Spearman | 1,894 | 160 | 148 | 308 | 2,202 |
| B | Goliath Hunter | 1,556 | 160 | 698 | 858 | 2,414 |

The 1,300-triangle cap in AGENTS.md applies to settlement props and buildings, and the lineage bodies already exceed it. The test applied here is what the uniform adds: the overlay plus the heaviest role gear stays within 1,300 under both approaches. B adds 160 triangles to an adult and A adds none.

## Departures and trade-offs

- **Every member wears the uniform, not only joiners.** The spec covers joining. The shared look only works if colonists born or spawned with a curated outfit also wear it, so the rule applies to all of faction 0.
- **Under B the tunic covers torso wounds.** Wounds painted on the body's chest are hidden. The tunic itself is woundable, through its trim surface.
- **Children use A under B**, until a child garment exists.
- **Portraits** still render the body without the uniform. Job 13 (C2) brings portraits and the starter-attire picker.
- **The creator preview** shows the default attire.
- **The live Spearman shows no buckler with a Stone Spear equipped.** That is existing role-kit behaviour; the staged captures mount it.
- **Peaksmen** still render on the Cave-Kin body, so a joined Peaksman wears the tunic over that body until Job 12 (W5) brings their own bodies. `verify_wild_bands` checks that a joined Peaksman drops the band's outfit and wears the uniform.

## Verification

All runs used `%TEMP%\cfo10w30\run-case.ps1` at 1600×900 Forward+ Vulkan with a 60,000-frame limit, on the Job 10 working tree over `8e60393`.

| Case | Exit | Evidence |
|---|---|---|
| `j10g-uniform-pin1`, `-pin2` `verify_tribal_uniform` | 0, 0 | `TRIBAL UNIFORM VERIFICATION PASSED (159 checks)` twice, with identical triangle lines |
| `j10g-skinned` `verify_skinned_lineages` | 0 | `SKINNED LINEAGES VERIFICATION PASSED` |
| `j10g-rolekits` `verify_role_kits` | 0 | `ROLE KIT VERIFICATION PASSED` |
| `j10g-equip-2` `verify_equipment_system` | 0 | `EQUIPMENT SYSTEM VERIFICATION PASSED (332 checks)`. The first run failed one check: the curated elder still expected the curated body. The check now expects the uniform on the lineage body, with the fringe and insignia. |
| `j10g-tribe` `verify_living_tribe` | 0 | `ALL 150 LIVING TRIBE CHECKS PASSED` |
| `j10g-crag`, `j10g-crag-roster` `verify_crag_born` (sheet, `--check-default-roster`) | 0, 0 | `CRAG-BORN PILOT PASSED`, `DEFAULT ROSTER CHECK PASSED` |
| `j10g-save` `verify_campaign_save` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED (400 checks)` |
| `j10g-ui`, `j10g-ui-large` `verify_campaign_ui` | 0, 0 | `CAMPAIGN UI VERIFICATION PASSED` for both |
| `j10g-bands` `verify_wild_bands` | 0 | `WILD BANDS VERIFICATION PASSED (80 checks)`, including the new check that a joined Peaksman wears the uniform |
| `j10g-cavern` `verify_opening_cavern` | 0 | `OPENING CAVERN VERIFICATION PASSED (251 checks)` |
| `j10g-prompts` `verify_world_prompts` | 0 | `WORLD PROMPTS VERIFICATION PASSED (63 checks)` |
| `j10g-cave` `verify_cave_expedition` | 0 | `CAVE EXPEDITION VERIFICATION PASSED (161 checks)`; Cave-Kin recruits keep their curated bodies |
| `j10g-glb` `verify_glb_assets --require-gameplay-rig` | 0 | `ASSET VERIFICATION PASSED (712 checks, gameplay rig contract)` |
| `j10g-fp` `verify_first_person_pov` | 0 | `FIRST PERSON POV VERIFICATION PASSED` |

Every case had zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines. The usual `Parameter "material" is null` and exit-leak lines appear, as in earlier suites.

The verifier changes:
- `verify_crag_born` and `verify_living_tribe` now expect members with a curated outfit to wear the uniform on their lineage body. The curated family stays on record, and outsiders still show the curated body.
- `verify_tribal_uniform` is new. It covers:
  - A and B on the Chieftain, a Crag-Born Spearman, a Goliath Hunter and a child: merged vertex colours, overlay binding, role gear, hit flash and triangles.
  - The shared and per-attire cache entries, and first person.
  - An outsider joining, a captive, Cave-Kin, and redressing.
  - The save: a warm load, a cold load into a fresh world, a non-string and an unknown attire, and a save without the key.
