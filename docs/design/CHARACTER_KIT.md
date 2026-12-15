# Character kit: everyone built from the same parts

**Status on 15 December 2026.** This track was proposed after Job 32 and is **not yet scheduled**. The owner decides where it sits relative to solo V1. Nothing here changes the game until its jobs are approved and run.

## Why

The owner wants every person in the game made the same way, so customisation is broad and consistent. Today each person is one whole body file, picked by lineage, build, age or outfit:

| Group | Files | Made by | Who wears them |
|---|---:|---|---|
| Lineage bodies (`characters/lineages/<lineage>/`) | 48 | `generate_tribesman_rig.py` | The player's tribe: 8 lineages × Broad, Cropped, Braided, Twin Knots, boy and child |
| Regional kits (`characters/regional/<region>/`) | 96 | `generate_regional_<region>_v2.py` | Rival tribes, nomads and unaffiliated people: 32 kits × man, woman and child |
| Curated kits (`characters/regional/curated/`) | 24 | Track B | Named regional outfits and their descendants: 8 kits × 3 |
| Cave-Kin (`cave/deep_dwellers/`) | 6 | Hollow Jaw | Deeproot and Gloomcap people |
| Tribal uniform (`characters/uniform/`) | 2 | `generate_tribal_uniform.py` | A skinned overlay worn **over** a body, not a body |
| Job 32 pilots (`characters/pilot/`) | 2 | Side job A2r, hand-made | EmberChief and Brine, behind `--ember-brine` only |

Replacing those with hand-made whole bodies would take about 176 of them, and every new outfit or lineage would multiply the count again. A new hair style or a new tunic can't be shared: it has to be baked into every body that should have it.

Job 32 proved the pieces this track needs: a hand-made mesh on the shared 17-joint rig keeps the live clips, gear, uniform overlay, skin tone, face paint and saves (`verify_ember_brine`). Job 10 proved a skinned garment worn over a body (the tribal uniform).

## The kit

Every person is assembled at spawn from a few parts on the one shared skeleton, then merged into a single mesh, so a crowd costs what it does today.

| Part | First set | Varies by | Notes |
|---|---:|---|---|
| **Base body** | 4: man, woman, boy, girl | Build sliders and lineage scale | EmberChief and Brine, split into parts, become the man and woman. Bare skin and a loincloth or wrap so a body is never naked under a missing outfit |
| **Head** | 6–10 (3–5 a sex) | Picked or seeded | Face, ears and brow. Carries the face-paint band, so paint works on every head |
| **Hair and beard** | 8–12 | Picked or seeded | Separate pieces; Broad, Cropped, Braided and Twin Knots become hair choices. Recoloured by the existing hair tint |
| **Outfit layers** | 30–40 at first | Region, role, rank | Torso, legs, and cloak or pelt layers worn over the body, as the uniform is. Today's 32 regional and 8 curated kits are rebuilt as layers |
| **Skin tone and face paint** | Already in game | Picked or seeded | `UnitLook` palettes on the merged mesh; no new art |

That is about 50–65 hand-made parts in place of about 176 bodies, and every part fits every person: a new hair or tunic suits all eight lineages at once.

### How the parts fit together

- **One skeleton.** The 17-joint V2 rig, its bone names, rest pose and a 17-bind skin, exactly as today. No clip changes.
- **Lineages are proportions, not meshes.** Lineage height and width already come from `GameData.LINEAGE_DATA` through `set_rig_scale()`. The kit keeps that and adds two or three build blend shapes on the base body (lean ↔ heavy, and shoulder width) so Goliath, Swift-Kin and the others read differently in silhouette, not just in scale.
- **Seams.** Head and body meet at a fixed neck ring; hair sits on the head's skull shell; every outfit layer is built on the base body with the same weights so it moves with it.
- **No body showing through clothes.** The base body is cut into hide zones (torso, upper arms, forearms, hips, thighs, shins, feet). Each outfit layer lists the zones it covers, and the assembler drops those body triangles before merging. This keeps clipping away and pays for the clothing out of the body's own budget.
- **One merge.** `merge_and_apply_materials()` already merges a person into one mesh with palette ranges for skin, hair, paint and faction trim. The kit assembles the parts, removes hidden zones, then hands one mesh to the same merge, keyed by the chosen parts so identical people share the cached result.
- **Material names stay the contract.** Skin, hair, `FactionTrim` and the outfit materials keep the names the palette code reads today, so skin tone, face paint and tribe colours work on every part without new code per part.

### Budgets (proposed, owner to confirm)

The assembled person must stay inside the **2,200-triangle** body budget used for the A2r pilots, at the highest detail and with the heaviest outfit:

| Part | Budget |
|---|---:|
| Base body (all zones) | ≤ 1,300 |
| Head | ≤ 400 |
| Hair and beard | ≤ 250 |
| Outfit layers worn together | ≤ 250 plus whatever the hidden zones remove from the body |
| **Assembled person** | **≤ 2,200** |

A part that breaks its own budget is rebuilt, as for settlement assets. Children use the same parts at the shipped child proportions (Outfit V2 found child bodies are built at child scale, not scaled at runtime; the kit keeps that).

## What the player gets

- **Create Your Chieftain** offers lineage, build sliders, head, hair, skin tone, face paint, voice and starting outfit as separate choices. Today it offers lineage, four bodies, skin, face, attire and voice.
- **Villagers, rivals and nomads** are rolled from the same parts with seeded picks weighted by lineage and region, so a Fen-Tidal village still looks like Fen-Tidal people without a body file per combination.
- **Descendants** inherit head and hair picks from their parents (the generations system already passes outfits down).
- **Outfits** become equipment-like: the tribal uniform, regional dress and future armour all use the same layer rule.

## Saves

Save v5 keeps working. The new look fields are optional and validated like every other v5 addition:

- `look_parts`: `{head, hair, build: [lean_heavy, shoulders], outfit: [layer ids]}` on the Chieftain profile and on each unit snapshot.
- A save without `look_parts` derives them from today's fields (`body_variant`, lineage, outfit kit, unit ID) the same way every load, so old saves keep the same faces.
- Stable IDs for every part, never reused, so a removed part falls back to a named default instead of failing the load.

## Jobs

Each step ends with before and after captures beside an adult tribesman at gameplay scale and waits for owner approval, like Jobs 32 and 34.

| Step | Work | Who | Done when |
|---|---|---|---|
| **C0** | Approve this spec and its budgets | Owner | Budgets and the first part list are signed off |
| **C1** | Kit pack 1: EmberChief and Brine split into base body, head and hair; boy and girl bodies; hide zones; two build blend shapes | Asset side job (outside the checkout) | Parts pass `verify_glb_assets --require-gameplay-rig` and the budgets; a review sheet shows them reassembled |
| **C2** | The assembler: build a person from parts, drop hidden zones, merge once and cache by part set; behind a `--character-kit` flag | Engine job (`crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `human_unit_visuals.gd`, `unit_look.gd`) | Kit people match today's frame times in the Job 28 cap benchmarks; uniform, gear, wounds, face paint and the corpse squash work on them |
| **C3** | Create Your Chieftain choices and save fields | Engine job (`awakening_screen.gd`, `chieftain_profile.gd`, `campaign_save.gd`, `human_unit_serialization.gd`) | Creator picks survive outfit swap, save and warm and cold load; old saves load with stable faces |
| **C4** | Kit pack 2: more heads and hair, then the regional and curated outfits rebuilt as layers, a few regions per pack | Asset side jobs | Each region's people look like their region in review captures |
| **C5** | Turn the kit on for everyone; retire the lineage, regional, curated and pilot bodies | Engine job | All people are kit-built, the flag is gone and `assets/` shrinks by the retired bodies |

C1 and C2 can overlap: the assembler can be built against EmberChief and Brine split by hand in Blender while the pack is made.

## Risks

- **Crowd cost.** Assembly happens once per unique part set and is cached; the merged mesh is the same size as today's body. C2 must show the Job 28 cap numbers don't get worse.
- **Seams and clipping** at the neck and under outfits. Hide zones and the shared weights handle most of it; review captures in motion (walk, carry, sit, combat) catch the rest.
- **Face paint.** Each head must carry enough forward-facing skin triangles in the paint band (the pilot needed its own band, `pilot_bands`; heads in the kit carry the band in their own metadata instead).
- **Scope.** C4 is the largest step. Regions can switch over one at a time behind the flag, so nothing waits on all of them.

## Owner decisions

1. Where the track sits: before solo V1 ships, or straight after it.
2. The budgets above.
3. How many heads and hair styles in pack 1.
4. Whether villagers can have build sliders, or only the Chieftain.
