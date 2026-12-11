# Create Your Chieftain, uniform and the opening

> Tickets C0–C3 plus the opening-cavern requirements, Jobs 6, 10 and 13. The cavern phases themselves are in [OPENING_CAVERN_DESIGN.md](OPENING_CAVERN_DESIGN.md). Split from the V1 additions plan on 7 Dec 2026. Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> Code references name the file and symbol. They were resolved at baseline `8b9adb0` and point to the modules split out before Job 4 (7 Dec 2026).

## What exists and what's missing

### 1C. Create Your Chieftain and the opening

| Exists | Where |
|---|---|
| "Awakening" screen with leader name, tribe name, lineage (with stats), fog toggle and a procedural male preview | `awakening_screen.gd` `_ready()` `_name_field()` `_select_lineage()` (the preview built in `_select_lineage()` doesn't match the in-game rig) |
| Title → session → `start_new_campaign(leader, tribe, lineage, layout, fog, seed)` | `title_screen.gd` `_show_awakening()` `_show_settings()` `_show_load()`, `campaign_session.gd` `launch()`, `game_state.gd` |
| Lineage bodies are one merged `TribesmanMesh` on a 17-joint `TribesmanArmature`, with named materials (`Mat_Skin`, `Mat_Hair`, `Mat_Hide`, `FactionTrim`, …) and no morph targets | `assets/models/characters/lineages/*` |
| Body variant (hair and build) chosen from the unit-ID bit | `crag_born_trial.gd` `select_body_variant()` |
| Regional and curated outfits replace the whole body, including head and hair. Player members only get them through `use_regional_outfit` or a curated ID | `crag_born_trial.gd` `setup_kit()`, `human_unit_visuals.gd` `_rebuild_visual()`, `generations_system.gd` `initialize_profile()` |
| Every join goes through `convert_to_faction`, which resets the loadout to UNARMED | `human_unit.gd`, called from `feral_recruitment.gd` `_complete_join()`, `game_state.gd` `recruit_wanderer()`, `diplomacy_conquest_rules.gd` `resolve_conquest()` |
| Voices: one `voice_interact` pool of 32 takes, varied by per-unit pitch | `variant_groups.json`, `sound_manager.gd` `VOICE_CUES`, `human_unit.gd` `get_voice_pitch()` `play_voice()` |
| Five-step Awakening Guide | `awakening_guide.gd` `STEP_LOGS` `advance()` `_reached()` |
| Level 2 at 100 XP, one-time milestone XP, Skip | `perk_system.gd` `LEVEL_XP`, `game_state.gd` `award_milestone_xp()`, `skip_awakening_guide()` |
| Daily wanderers. The cave start skips the Day 1 batch | `world_spawners.gd` `spawn_daily_wanderers()`, `opening_cavern.gd` |
| Cave isolation pattern | `cave_expedition.gd` (`INTERIOR_ORIGIN`), with 11 hooks in the controller, 2 in the camera and 6 in GameState |
| Stale launch message: "press E to recruit them" | `game_state.gd` `start_new_campaign()` |

**Missing:**
- The locked screen name, skin tone, face presets, starter attire, Voice A/B/C with previews, and a preview built from the gameplay rig
- A tribal base attire that keeps the member's lineage, face and hair
- Saved appearance and voice
- Opening cavern Phases 2–6 (Phase 1, with its state machine, frozen clock and Skip, is built)
- A checkpoint, a one-time weapon grant, a one-time boss reward
- A guaranteed first hire
- A Skip that ends in the same state as playing through

## Locked requirements and proposed defaults

| Locked (from the brief) | Proposed default (needs owner sign-off) |
|---|---|
| Screen name "Create Your Chieftain". Keep lineage. Add skin tone, a few face presets, starter attire, Voice A/B/C with previews, then names. No new stat-bearing class. **Owner (6 Dec): offer a body choice** | **Body:** pick one of the lineage's four adult bodies. Each lineage ships `broad` and `cropped` (male) and `braided` and `twin_knots` (female), and each body bakes its own build and hair. Today the leader is always male (`world_generator.gd` `_spawn_player_awakening()`), and the body comes from a unit-ID bit (`crag_born_trial.gd` `select_body_variant`).<br>**Skin:** six swatches.<br>**Face preset:** face paint plus hair and skin tint. Hair shape comes with the body, so no shape keys or re-exports are needed |
| On joining, members wear the tribal base clothing but keep lineage, complexion, face and hair. Armour and role gear layer on top. Captives and outsiders don't change | Clear curated or regional whole-body overrides when someone joins faction 0 |
| Prove the shared uniform on two different lineages, in play and after reload, before commissioning presets | Spike Crag-Born against Goliath, plus one Spearman or Hunter with role gear |
| Opening cavern separate from Hollow Jaw: learn combat → first weapon → intro boss → level up → first hire → valley | One guaranteed weapon with an equip prompt. A checkpoint before the boss. A one-time reward that tops XP up to Level 2. The valley clock and Peace Buffer start at the exit. A short Campfire beat, then an explicit guaranteed hire. Skip ends in the same state |
| Food offers and captive recruitment come later. No forced duplicate bench crafting | Remove the bench and weapon requirement from guide step 3 for new-opening saves |

## Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes are marked as follows:

- **S** — scripted Forward+ verifier
- **R** — rendered capture or playtest
- **N** — real network test
- **O** — owner approval

### Create Your Chieftain and the opening

**C0 — Shared uniform spike (gates the preset set).**
- **Approaches, cheapest first:**
  - **(A)** Remap the attire material slots on the lineage bodies to a tribal palette. Slots are `Mat_Hide`, `Mat_Leather`, `Mat_Fur` and `FactionTrim`. Costs 0 bytes.
  - **(B)** One skinned garment overlay bound to the shared 17-joint armature. About 100–150 KB per gender.
  - **(C)** Bake a body per lineage and attire. About 25 MB, which is too much for the budget.
- **Joining:** when someone joins faction 0, clear `curated_outfit_id` and `use_regional_outfit` so the lineage head and hair return. Captives keep their current look.
- **Cache:** the merge cache key at `skinned_tribesman_trial.gd` `merge_and_apply_materials()` must include attire.
- **Files:** `human_unit_visuals.gd` `_rebuild_visual()`, `crag_born_trial.gd` `setup_kit()`, `skinned_tribesman_trial.gd` `merge_and_apply_materials()`, `human_unit.gd` `convert_to_faction()`.
- **Save risk: low to medium.** Adds an optional faction key `tribal_attire`. A unit's look is derived from it, so there's no per-unit field unless approach B needs one.
- **Acceptance:**
  - R Crag-Born and Goliath side by side, both views, before and after reload, one with Spearman or Hunter gear
  - S `verify_skinned_lineages`, `verify_role_kits`, `verify_equipment_system`, `verify_living_tribe`
  - O picks A or B

**C1 — Create Your Chieftain screen.**
- **Rename:** change the screen title and its start button in `awakening_screen.gd` `_ready()` to "Create Your Chieftain".
- **Sections, in order:** lineage, body (four adult bodies, two male and two female), skin tone, face, starter attire, voice (with a Preview button), then names.
- **Leader body:** pass `gender` and `body_variant` into the leader spawn at `world_generator.gd` `_spawn_player_awakening()`, which is hard-coded `MALE` today. `select_body_variant` uses the saved `body_variant` for the leader in place of the unit-ID bit.
- **Female Chieftain proof:** run the cave and combat suites with a female leader: swing poses and contact, the Hand.L torch, Hunting Bow anchors, the first-person viewmodel, the mount seat, portraits and nameplates. Also check log text for hard-coded "he" or "his".
- **Preview:** build it from `CragBornTrial` (the gameplay rig), not the procedural mesh.
- **Profile plumbing:**
  - Pass `profile: Dictionary` through `campaign_selected` → `title_screen.gd` `_show_awakening()` → `CampaignSession.launch` → `start_new_campaign(..., profile := {})`.
  - Add `profile` as the last argument so existing verifier calls don't break.
- **Save risk: medium.** Adds optional leader-unit fields `body_variant`, `skin_tone`, `face_preset` and `voice_id` in `human_unit_serialization.gd`, plus faction `tribal_attire`. Validate them; when missing, use today's look.
- **Acceptance:** S `verify_campaign_ui` (90% and 110%, plus large UI), `verify_campaign_save` legacy load. O approves the screen.

**C2 — Render skin and face.**
- **Skin:** override the base colour of the `Mat_Skin` / `Skin` surface.
- **Face:**
  - The body comes from C1's `body_variant`. The face preset adds face paint and a hair and skin tint.
  - The leader's portrait comes from a cached live render (`villager_portraits.gd`, `unit_inspector.gd`).
- **Succession:** the look belongs to that unit, so a successor keeps their own.
- **Acceptance:** R and S `verify_living_tribe` portrait checks.

**C3 — Voice A/B/C.**
- **Groups:** split the existing takes into `voice_interact_a/b/c` groups in `variant_groups.json`, with no new audio.
- **Playback:** `play_voice` and `get_voice_pitch` (`human_unit.gd`) honour `voice_id`.
- **Where it plays:** negotiation (`player_interaction.gd` `try_interact_or_harvest()`), food offers and the first hire.
- **Acceptance:** S `verify_audio_system`. O approves the take groups.

**C1 and C3 as built (Job 6, 7 Dec 2026).** Owner review: [JOB_6_CREATE_YOUR_CHIEFTAIN_REVIEW.md](../reviews/JOB_6_CREATE_YOUR_CHIEFTAIN_REVIEW.md).
- **Screen:** the title reads "Create Your Chieftain". The left column holds Lineage, Body and Voice (with Preview Voice). The right column holds the live preview, the lineage text, then the Chieftain and tribe names and the fog toggle. Both "Awaken at…" buttons stay as the start buttons, as the queue asks. Skin tone, face and starter attire arrived with C2 (Job 13) between Body and Voice; see C2 as built.
- **Rules:** `core/chieftain_profile.gd` holds the bodies, voices, pitch and profile normalisation. A body decides gender: `broad` and `cropped` are male, `braided` and `twin_knots` female.
- **Preview:** a `CragBornTrial` LEADER rig on the chosen lineage body, mirrored like the player's rig, playing its idle clip live (`mesh_preview.gd` `show_model(..., live)`).
- **Plumbing:** `profile` runs from `campaign_selected` through `_begin_campaign`, `CampaignSession.launch` and `start_new_campaign(..., profile)`, as the last argument each time. `GameState.new_leader_profile` carries it to `_spawn_player_awakening()`. For scripted runs, `--chieftain-body=<id>` and `--chieftain-voice=<A|B|C>` replace the body or voice, even one chosen on the screen.
- **Save:** `body_variant` and `voice_id` are written only when set. A non-string value rejects the save. An unknown body, a body of the wrong gender, a body on a child, or an unknown voice is dropped, and the unit falls back to the ID-picked body and the shared pool. C2 (Job 13) added `skin_tone` and `face_preset` on the same rules, and the starter-attire picker that sets C0's faction-level `tribal_attire` key.
- **Voices:** `voice_interact_a` holds the 8 original WAVs, `_b` the 7 MiniMax takes and `_c` the 9 Muse Spark takes. The 8 OpenCode takes stay only in the shared pool. A unit with a `voice_id` speaks its group for every interaction voice. Pitch is unchanged (`ChieftainProfile.base_pitch`). The Chieftain speaks when opening negotiation and on each food offer, and the other party answers a 0.5 s beat later (`ChieftainProfile.REPLY_DELAY`, owner decision 8 Dec). The first hire is Job 7. A leader with no `voice_id` stays silent as before, so older saves and scripted starts sound the same.

**C2 as built (Job 13, 11 Dec 2026).** Review: [JOB_13_SKIN_FACE_PORTRAITS_REVIEW.md](../reviews/JOB_13_SKIN_FACE_PORTRAITS_REVIEW.md).
- **Look rules:** `entities/unit_look.gd` (stateless) holds five skin tones (Pale, Light, Natural, Deep, Dark) and five face presets (Bare, Ochre Mask, Ash Brow, Charcoal Jaw, Clay Split). A tone scales the HSV value and saturation of the lineage's own skin, so a Fen-Tidal stays green and an Ash-Walker grey. A face adds paint plus a small hair and skin tint. There are no shape keys. Natural and Bare are the defaults and share the lineage's own mesh.
- **Render:** the look rides the merged-mesh palette. The skin ranges (`Mat_Skin`, `Mat_SkinShade` and each lineage's or region's own skin, but not fins or painted skin) and the hair ranges take the new colours. The paint gives the face's own skin triangles their own vertex copies in the paint colour (`UnitLook.paint_face()`), so it adds **0 triangles**, no meshes and no draw calls, and keeps hard PSX facet edges. The merge cache key carries the look (`uniform:attire:look`), and `face_paint_triangles` is stored on the merged mesh. Any body takes a look except the Flintmask scout.
- **Screen:** Skin Tone (left column, with swatches that follow the lineage), Face and Starter Attire (middle column, the attire with tunic swatches) sit between Body and Voice. The fog toggle moved under Preview Voice so the preview keeps its height. The preview rig wears the chosen look and attire. Goliath frame wider and lower (`TALL_RIG_ZOOM` 1.08, `TALL_RIG_LIFT` 0.12) for more headroom.
- **Plumbing:** the profile carries `skin_tone`, `face_preset` and `tribal_attire`. The attire sets `factions[0].tribal_attire` before the world populates. The leader's `HumanUnit` holds `skin_tone` and `face_preset`, and setup takes them from the spawn or restore parameters, so a successor keeps their own look. The first-person forearms take the leader's skin and rebuild when the look changes. QA overrides: `--chieftain-skin=<tone>`, `--chieftain-face=<preset>` and `--chieftain-attire=<id>`.
- **Save:** per-unit `skin_tone` and `face_preset` are optional v5 fields, written only when set. A non-string value rejects the save; an unknown value is dropped and the unit keeps the lineage look. Saves without them load as before.
- **Portrait:** the player's living Chieftain gets a 128 px live render of their own rig (`ui/live_portrait.gd`, a one-shot studio that frees itself), cached by unit, lineage, body, age, attire and look in `VillagerPortraits`. The stock portrait shows until it is ready, and in headless runs. Other units keep the stock portraits.

**C4–C7 — Opening cavern.** Superseded by the approved [OPENING_CAVERN_DESIGN.md](OPENING_CAVERN_DESIGN.md) and its delivery Phases 2–6 (Jobs 3, 4, 7, 14 and 15). Phase 1 is committed (`8b9adb0`). This plan carries only the cross-track requirements:
- **Room 1's gatherables** follow the hand-collect rule from G0/G1.
- **Phase 4** builds the guide rework on top of G2. It voices the captive in the Chieftain's chosen Voice (C3), grants Level 2, and saves in every room.
- **The cave start's hold on recruiting** (`feral_recruitment.gd` `opening_blocks_recruiting()`) also covers Wild Bands.
