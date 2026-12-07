# Create Your Chieftain, uniform and the opening

> Tickets C0–C3 plus the opening-cavern requirements, Jobs 6, 10 and 13. The cavern phases themselves are in [OPENING_CAVERN_DESIGN.md](OPENING_CAVERN_DESIGN.md). Split from the V1 additions plan on 7 Dec 2026. Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> Line references such as `file.gd:123` were taken at baseline `8b9adb0` and have drifted; search for the named function or constant.

## What exists and what's missing

### 1C. Create Your Chieftain and the opening

| Exists | Where |
|---|---|
| "Awakening" screen with leader name, tribe name, lineage (with stats), fog toggle and a procedural male preview | `awakening_screen.gd:20-123` (preview at `:104` doesn't match the in-game rig) |
| Title → session → `start_new_campaign(leader, tribe, lineage, layout, fog, seed)` | `title_screen.gd:312-366`, `campaign_session.gd:17-28`, `game_state.gd:471-496` |
| Lineage bodies are one merged `TribesmanMesh` on a 17-joint `TribesmanArmature`, with named materials (`Mat_Skin`, `Mat_Hair`, `Mat_Hide`, `FactionTrim`, …) and no morph targets | `assets/models/characters/lineages/*` |
| Body variant (hair and build) chosen from the unit-ID bit | `crag_born_trial.gd:283-290` |
| Regional and curated outfits replace the whole body, including head and hair. Player members only get them through `use_regional_outfit` or a curated ID | `crag_born_trial.gd:410-412`, `human_unit_visuals.gd:94-104`, `generations_system.gd:84-94` |
| Every join goes through `convert_to_faction`, which resets the loadout to UNARMED | `human_unit.gd:1523-1563`, called from `feral_recruitment.gd:454`, `game_state.gd:1206`, `diplomacy_conquest_rules.gd:568`, `:593` |
| Voices: one `voice_interact` pool of 32 takes, varied by per-unit pitch | `variant_groups.json`, `sound_manager.gd:21`, `human_unit.gd:685-705` |
| Five-step Awakening Guide | `awakening_guide.gd:11-58` |
| Level 2 at 100 XP, one-time milestone XP, Skip | `perk_system.gd:5`, `game_state.gd:1216`, `:964-974` |
| Daily wanderers. The cave start skips the Day 1 batch | `world_generator.gd:916`, `opening_cavern.gd` |
| Cave isolation pattern | `cave_expedition.gd:15` (`INTERIOR_ORIGIN`), with 11 hooks in the controller, 2 in the camera and 6 in GameState |
| Stale launch message: "press E to recruit them" | `game_state.gd:495` |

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
| Screen name "Create Your Chieftain". Keep lineage. Add skin tone, a few face presets, starter attire, Voice A/B/C with previews, then names. No new stat-bearing class. **Owner (6 Dec): offer a body choice** | **Body:** pick one of the lineage's four adult bodies. Each lineage ships `broad` and `cropped` (male) and `braided` and `twin_knots` (female), and each body bakes its own build and hair. Today the leader is always male (`world_generator.gd:908`), and the body comes from a unit-ID bit (`crag_born_trial.gd` `select_body_variant`).<br>**Skin:** six swatches.<br>**Face preset:** face paint plus hair and skin tint. Hair shape comes with the body, so no shape keys or re-exports are needed |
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
- **Cache:** the merge cache key at `skinned_tribesman_trial.gd:938-940` must include attire.
- **Files:** `human_unit_visuals.gd:89-116`, `crag_born_trial.gd:395-502`, `skinned_tribesman_trial.gd:917`, `human_unit.gd:1523`.
- **Save risk: low to medium.** Adds an optional faction key `tribal_attire`. A unit's look is derived from it, so there's no per-unit field unless approach B needs one.
- **Acceptance:**
  - R Crag-Born and Goliath side by side, both views, before and after reload, one with Spearman or Hunter gear
  - S `verify_skinned_lineages`, `verify_role_kits`, `verify_equipment_system`, `verify_living_tribe`
  - O picks A or B

**C1 — Create Your Chieftain screen.**
- **Rename:** change `awakening_screen.gd:20` and the start button at `:72` to "Create Your Chieftain".
- **Sections, in order:** lineage, body (four adult bodies, two male and two female), skin tone, face, starter attire, voice (with a Preview button), then names.
- **Leader body:** pass `gender` and `body_variant` into the leader spawn at `world_generator.gd:908`, which is hard-coded `MALE` today. `select_body_variant` uses the saved `body_variant` for the leader in place of the unit-ID bit.
- **Female Chieftain proof:** run the cave and combat suites with a female leader: swing poses and contact, the Hand.L torch, Hunting Bow anchors, the first-person viewmodel, the mount seat, portraits and nameplates. Also check log text for hard-coded "he" or "his".
- **Preview:** build it from `CragBornTrial` (the gameplay rig), not the procedural mesh.
- **Profile plumbing:**
  - Pass `profile: Dictionary` through `campaign_selected` → `title_screen.gd:315` → `CampaignSession.launch` → `start_new_campaign(..., profile := {})`.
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
- **Playback:** `play_voice` and `get_voice_pitch` (`human_unit.gd:685-705`) honour `voice_id`.
- **Where it plays:** negotiation (`player_controller.gd:1961`), food offers and the first hire.
- **Acceptance:** S `verify_audio_system`. O approves the take groups.

**C4–C7 — Opening cavern.** Superseded by the approved [OPENING_CAVERN_DESIGN.md](OPENING_CAVERN_DESIGN.md) and its delivery Phases 2–6 (Jobs 3, 4, 7, 14 and 15). Phase 1 is committed (`8b9adb0`). This plan carries only the cross-track requirements:
- **Room 1's gatherables** follow the hand-collect rule from G0/G1.
- **Phase 4** builds the guide rework on top of G2. It voices the captive in the Chieftain's chosen Voice (C3), grants Level 2, and saves in every room.
- **The cave start's hold on recruiting** (`feral_recruitment.gd:161`) also covers Wild Bands.
