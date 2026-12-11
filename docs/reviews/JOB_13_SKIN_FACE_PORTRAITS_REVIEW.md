# Job 13 skin, face and portraits

Job 13 delivers ticket C2 from the [Chieftain creator spec](../design/CHIEFTAIN_CREATOR.md): skin tone, face presets and starter attire on Create Your Chieftain, the look on the merged gameplay mesh for every lineage (Peaksmen included), the per-unit save fields, and a cached live portrait of the player's Chieftain. The owner was unavailable, so the look is a **provisional pick** for [playtest Session 1](../PLAYTESTS.md#1-create-your-chieftain).

## What changed

- **Look rules.** [`scripts/entities/unit_look.gd`](../../scripts/entities/unit_look.gd) is new and stateless.
  - **Skin tones:** Pale, Light, Natural, Deep and Dark. Each scales the HSV value and saturation of the lineage's own skin colour (value 1.30, 1.14, 1, 0.78, 0.58). The hue stays, so a Fen-Tidal stays green and an Ash-Walker grey.
  - **Face presets:** Bare, Ochre Mask (a red-ochre band across the eyes), Ash Brow (white ash over the brow and forehead), Charcoal Jaw (soot across the jaw), Clay Split (pale clay on one half of the face). Each adds paint plus a small hair and skin tint. There are no shape keys; the body still comes from `body_variant`.
  - Natural and Bare are the defaults. They key to `""` and share the lineage's own merged mesh.
- **Render on the merged mesh** (`skinned_tribesman_trial.gd`, `crag_born_trial.gd`).
  - `UnitLook.palette_for()` maps the body's skin materials (`Mat_Skin`, `Mat_SkinShade`, each lineage's own such as `Mat_FenSkin` and `Mat_PeakSkin`, and regional skins; not `Mat_FinSkin` or painted skin) and hair materials to the look's colours. These join the attire palette in the existing merge, which already overrides each source surface's base colour.
  - **Face paint:** `UnitLook.paint_face()` picks the skin triangles on the front of the head inside the preset's height and side bands, then gives each its own three vertex copies in the paint colour times the baked shade. The index buffer points at the copies. The paint keeps hard facet edges and the eyes and brows stay visible, because they are separate materials.
  - The merge cache key is now `uniform:attire:look`. The painted triangle count is stored as `face_paint_triangles` metadata on the merged mesh.
  - Any body takes a look except the Flintmask scout, whose mask covers the face.
- **Creator screen** (`awakening_screen.gd`, now 1240×720 in three columns).
  - Left: Lineage, Body, then **Skin Tone** with colour swatches that follow the chosen lineage.
  - Middle: **Face**, **Starter Attire** (Hearth Ochre, Ash Grey, Moss Wrap, with tunic swatches), Voice and Preview Voice, then the fog toggle, which moved here so the preview column keeps its height.
  - Right: the live preview rig in the chosen look and attire, the name line, a new look line ("Dark skin · Ochre Mask · Moss Wrap"), the lineage text, stats and names.
  - **Goliath headroom (Creator note):** Goliath frame wider and lower (`TALL_RIG_ZOOM` 1.08, `TALL_RIG_LIFT` 0.12, from 0.98 and 0.16).
  - The screen has no hotkeys except Esc, so the verifier presses each button through focus and Enter.
- **Plumbing.**
  - `ChieftainProfile.normalize()` keeps `skin_tone`, `face_preset` and `tribal_attire`. New QA arguments: `--chieftain-skin=<tone>`, `--chieftain-face=<preset>` and `--chieftain-attire=<id>`. The `QA Chieftain` line now names skin, face and attire.
  - `GameState.start_new_campaign()` sets `factions[0].tribal_attire` from the starter attire before the world populates, so the tribe is dressed from the first spawn.
  - `world_generator.gd` copies `skin_tone` and `face_preset` to the leader's spawn. `HumanUnit` holds both and takes them from its setup parameters, which serve spawns and restores alike.
  - **Succession:** the look belongs to the unit. A successor leads with their own look (an ordinary colonist has the lineage look); the fallen Chieftain's look is not inherited.
  - **First person:** the forearms take the leader's skin tone and face tint, and rebuild when the look changes (`first_person_viewmodel.gd` `has_stale_gear`).
- **Save v5.** Per-unit `skin_tone` and `face_preset` are optional fields, written only when set (`human_unit_serialization.gd`). `campaign_save.gd` rejects a non-string value and drops an unknown one, so the unit keeps the lineage look. `colony_simulation.gd` strips both from abstract snapshots like the other visual fields.
- **Live leader portrait.** [`scripts/ui/live_portrait.gd`](../../scripts/ui/live_portrait.gd) is new: a one-shot 128 px `SubViewport` studio with its own world, a warm key light and a backdrop tinted by the faction trim. It builds the unit's own rig (kit, lineage, body, age, attire and look; the Chieftain mirrored as in play, unarmed), frames the Head bone from the front three-quarter, captures after three frames, adds a gold border and frees itself.
  - `VillagerPortraits.get_portrait()` returns the live render for the player's living Chieftain (`wants_live_portrait()`), cached by `live_portrait_key()`: unit, lineage, gender, age, body, attire and look. The first call starts the render and the stock portrait shows until it is ready. The inspector, Colony drawer, dialogue and overlays all go through `get_portrait()`, so they pick it up on their next refresh.
  - Headless runs return the stock portrait.

## Face paint approach and cost

The cheapest approach that reads at the gameplay camera is recolouring the face's existing triangles inside the one merged surface:

- **0 added triangles, 0 meshes, 0 draw calls and 0 materials.** The only cost is a few vertex copies: 4 to 22 painted triangles, so 12 to 66 extra vertices per look, merged once per look and shared by every unit in it.
- A decal or overlay mesh would add a draw call per unit and z-fight on the low-poly faces. A texture would break the vertex-colour PSX pipeline that every body uses.
- At the 12 m gameplay camera the skin tones read clearly; the Ochre Mask and Ash Brow read as a coloured band; Charcoal Jaw shows on shaven faces and hides under beards, which is fair for a jaw paint. At the close and portrait views every preset reads.

Painted triangles per adult body (from `verify_chieftain_look`): Ochre Mask 14 (Peaksmen 12), Ash Brow 10 (Peaksmen 12), Clay Split 18 (Peaksmen 22), Charcoal Jaw 4. Children paint the same counts. Triangle totals are unchanged on all 24 bodies checked (8 lineages × broad, braided and child).

## Departures from the spec

- **Static portrait sets not re-rendered.** Job 12 said Job 13 would re-render the Peaksmen portraits with the other lineages. NPCs carry no look, so a re-rendered stock set would be identical. The live render covers every lineage instead, Peaksmen included, and is what the Chieftain shows. The portrait sheet compares the stock and live portraits for all eight lineages.
- **Only the player's Chieftain gets a live portrait.** The spec asks for the leader's portrait. Rival leaders and villagers keep the stock portraits, which avoids a render per unit; `live_portrait()` works for any unit if that changes.
- **Skin tone is relative** to each lineage's own skin rather than one absolute palette, to keep the lineage identities (green Fen-Tidal, grey Ash-Walker).
- **The fog toggle moved** to the middle column under Preview Voice, so the right column no longer scrolls.

## Captures

All under `%TEMP%\j13-caps\final\` (scratch, not committed):

| File | What it shows |
|---|---|
| `look\looks-gameplay-12m.png` | Every lineage (rows: Crag-Born, Goliath, Swift-Kin, Stalker, Ash-Walker, Fen-Tidal, Cave-Kin, Peaksmen) in five looks (columns: Natural/Bare, Pale/Ochre Mask, Light/Ash Brow, Deep/Clay Split, Dark/Charcoal Jaw) at the 12 m gameplay camera, PSX on; men in odd columns, women in even |
| `look\looks-heads.png` | The same grid at head height |
| `look\chieftain-in-play-third.png`, `look\chieftain-in-play-third-close.png` | A Dark, Ochre Mask Goliath Chieftain in Ash Grey, in play from the gameplay camera, and a close crop |
| `look\chieftain-in-play-first.png`, `look\chieftain-in-play-first-no-hud.png` | The same Chieftain after **Z**, in first person, with and without the HUD. At the unarmed rest pose the forearms sit below the frame, so these shots do not show the tint; the verifier checks the forearm albedo against the look instead |
| `look\live-portrait-Chieftain.png`, `look\live-portrait-successor.png` | The live portraits of the Chieftain and of her Light, Ash Brow Peaksman successor |
| `look\portraits-stock-live.png` | Stock portraits (top) and live renders (bottom) for one member of each lineage in a non-default look |
| `ui\04-awakening.png` | Create Your Chieftain with Goliath, Braided, Dark, Ochre Mask, Moss Wrap and Voice B |
| `ui\07c-chieftain-inspector.png` | The Unit Inspector showing that Chieftain's live portrait |

## Verification

All cases ran through `run-case.ps1` (Forward+, 60,000-frame limit). Zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines unless noted; only the baseline exit-time leak and `Parameter "material" is null` lines otherwise.

The `j13g` batch ran every gate; `j13r`, `j13s`, `j13t` and `j13u` reran the cases touched by two late fixes (see the last paragraph). The table gives the latest run of each suite.

| Case | Suite and args | Exit | Pass marker |
|---|---|---|---|
| j13t-look | `verify_chieftain_look --out-dir=<dir>` | 0 | CHIEFTAIN LOOK VERIFICATION PASSED (565 checks) |
| j13t-lt | `verify_living_tribe` | 0 | ALL 157 LIVING TRIBE CHECKS PASSED |
| j13g-sl | `verify_skinned_lineages` | 0 | SKINNED LINEAGES VERIFICATION PASSED |
| j13g-cb | `verify_crag_born --out-dir=<dir>` | 0 | CRAG-BORN PILOT PASSED |
| j13s-cbroster | `verify_crag_born --check-default-roster` | 0 | DEFAULT ROSTER CHECK PASSED (one baseline `f.is_null()` shader-cache line, in all three runs) |
| j13g-glb | `verify_glb_assets --require-gameplay-rig` | 0 | ASSET VERIFICATION PASSED (719 checks, gameplay rig contract) |
| j13g-rk | `verify_role_kits` | 0 | ROLE KIT VERIFICATION PASSED (the recorded `leader_fell` baseline line) |
| j13g-tu | `verify_tribal_uniform --out-dir=<dir>` | 0 | TRIBAL UNIFORM VERIFICATION PASSED (185 checks) |
| j13t-cs | `verify_campaign_save` | 0 | CAMPAIGN SAVE VERIFICATION PASSED (410 checks) |
| j13t-ui | `verify_campaign_ui --out-dir=<dir>` | 0 | CAMPAIGN UI VERIFICATION PASSED (177 PASS lines) |
| j13u-uilarge | `verify_campaign_ui --large-ui` | 0 | CAMPAIGN UI VERIFICATION PASSED (177 PASS lines) |
| j13u-ot | `verify_opening_tutorial` | 0 | OPENING TUTORIAL VERIFICATION PASSED (101 PASS lines) |
| j13u-fp | `verify_first_person_pov` | 0 | FIRST PERSON POV VERIFICATION PASSED (181 PASS lines) |
| j13g-eq | `verify_equipment_system` | 0 | EQUIPMENT SYSTEM VERIFICATION PASSED (332 checks) |
| j13t-ce | `verify_cave_expedition --chieftain-skin=dark --chieftain-face=ochre_mask` | 0 | CAVE EXPEDITION VERIFICATION PASSED (161 checks) |
| j13u-oc | `verify_opening_cavern --chieftain-skin=dark --chieftain-face=ochre_mask` | 0 | OPENING CAVERN VERIFICATION PASSED (251 checks) |
| j13t-wb | `verify_wild_bands` | 0 | WILD BANDS VERIFICATION PASSED (87 checks) |
| j13g-lv | `verify_living_valley` | 0 | ALL 31 LIVING VALLEY CHECKS PASSED |
| j13g-lw | `verify_living_wilderness` | 0 | ALL 49 LIVING WILDERNESS CHECKS PASSED |
| j13g-sf | `verify_seasonal_festivals` | 0 | SEASONAL FESTIVALS VERIFICATION PASSED (100 checks) |
| j13g-lc | `verify_long_campaign` | 0 | ALL 23 LONG CAMPAIGN SOAK CHECKS PASSED |
| j13g-va | `verify_valley_assets` | 0 | VALLEY ASSETS PASSED (153 checks) |

Both QA cases logged `QA Chieftain from the command line: ... skin dark, face ochre_mask, attire hearth_ochre`.

Late fixes. The first batch's `verify_cave_expedition` and `verify_wild_bands` passed but logged `SCRIPT ERROR: Compile Error: Identifier not found: GameData`, and then `MeshFactory`. Both verifiers preload `villager_portraits.gd` from the main loop, before autoloads exist. `villager_portraits.gd` now reaches `GameData.resolve_effective_lineage` through the scene tree and loads `live_portrait.gd` on first use, so the studio's autoload calls stay out of compile time. Every suite that loads `villager_portraits.gd` (look, living tribe, campaign UI, cave expedition, wild bands) reran clean on the final code, along with the save, opening and first-person suites. `j13g-ot` failed once at "Shaman's Healing Shack built at Level 1", the intermittent stop recorded in VERIFICATION.md; its reruns are in the table.

New and extended checks:

- `verify_chieftain_look` (new, extends `verify_crag_born.gd`): the look values; on 8 lineages × 3 bodies, exact skin and hair vertex colours, the paint colour, painted triangles > 0 with an unchanged triangle count, and cache sharing and separation; the Flintmask exclusion; a profile Chieftain in play with the look and attire on the rig; villagers on the lineage look; first-person forearm tint and rebuild; the live portrait (render, cache, studio freed); succession to a Peaksman with their own look and portrait key; the captures.
- `verify_campaign_save`: a Deep, Ash Brow profile Chieftain; the writer saves both fields and units without a look write neither; warm and cold loads restore them on the rig; a non-string value rejects the save; an unknown value is dropped; a save without the fields keeps the lineage look; a successor keeps their own look across succession and a warm load.
- `verify_campaign_ui`: the creator's defaults, swatches, Dark, Ochre Mask and Moss Wrap buttons and the look line; the look and attire on the live Chieftain and tribe; F10 restores them; the next campaign starts on the defaults; the inspector shows the live portrait.
- `verify_living_tribe`: the live portrait for the Chieftain (128 px, replaces the stock, cached, studio freed, keyed by skin tone) and none for villagers.

## Open issues

- No capture shows the first-person forearms: they rest below the frame when unarmed. Their tint is checked by value only.
- The owner has not seen the look. It is a provisional pick for playtest Session 1.
- Charcoal Jaw sits under beards on the bearded bodies; it reads on shaven and female faces.
- The live portrait renders once per look. A unit whose attire changes renders a new portrait and the old texture stays cached for the session (a few KB each).
