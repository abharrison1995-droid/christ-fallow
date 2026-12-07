# Christ Fallow V1 additions plan

> **Status:** plan, 6 Dec 2026. The owner's decisions so far are recorded in §2 and §6. **One agent job at a time** (§8).
>
> **Scope:** five additions:
> - Phase 6R overworld redo with physical gathering
> - Create Your Chieftain and the opening
> - Wild Bands
> - Custom Battles
> - two-player co-op
>
> **Out of scope:** Hollow Jaw, Phase 7, the cave sign-off and the existing Phase 8 roadmap. The opening cavern's delivery phases belong to [OPENING_CAVERN_DESIGN.md](OPENING_CAVERN_DESIGN.md). This plan only sequences them.

## 0. Baseline

- **Checkout:** local `overhaul` at `8b9adb0`, 2 commits ahead of `origin/overhaul`:
  - `68a9185` added the asset space reduction plan and tools.
  - `8b9adb0` added the Waking Hollow Phase 1.
  - The tree is clean apart from the untracked `notebooklm_export/`. `git merge-base --is-ancestor overhaul-o0 overhaul` returns `0`. **Line references in this plan are at `8b9adb0`.**
- **Opening cavern:** Phase 1 is committed and `verify_opening_cavern` passes 112 checks. **Owner playtest A passed (6 Dec):** the layout and flow make sense. Visual polish comes in later phases. The owner's combat feel note is captured as K0–K1 (§4).
  - The cave start skips the Day 1 wanderers and holds all recruiting until the Chieftain leaves (`feral_recruitment.gd:161` `opening_blocks_recruiting`).
  - `GameState.is_world_held()` (`game_state.gd:325`) freezes the clock, Peace Buffer, raids and rivals.
  - Gathering and Wild Bands must respect all of these.
- **Assets:** 181.39 MB of the 200 MB cap at HEAD (`check_binary_budget.ps1`), so about 18.6 MB of headroom. The asset space reduction (about −30 MiB) is planned but not yet applied; it is Job 11.
- **Cave baseline to preserve:**
  - Spear contact window from 0.20 to 0.62 with a 55 ms hit-stop (`chieftain_combat.gd:21-27`, `register_impact` `:235`). Swings stop on rock (`player_controller.gd:1427-1449`).
  - Direct first-person mouse look and the cursor handoff.
  - The Hand.L torch loan (`cave_expedition.gd:149`), its handover during succession (`:191`), the v5 `cave_expedition` restore, and the v5 `opening_cavern` restore.
  - Re-run these after any change to the controller, combat or visuals: `verify_chieftain_combat`, `verify_first_person_pov`, `verify_cave_expedition`, `verify_cave_threshold`, `verify_shrine_encounter`, `verify_cave_persistence` and `verify_opening_cavern`.

## 1. What exists and what's missing

### 1A. Phase 6R quality redo

| Exists | Where |
|---|---|
| Seasonal tree and berry swaps, 8 seasonal deposits, winter mammoth and rhino | `seasonal_surface.gd:5-29`, `world_generator.gd:628-679`, `:715-734` |
| Winter encounters placed once per year, 56 m from the ridge and peaks outposts | `world_generator.gd:715-734` (`winter_encounter_year`) |
| Snow mask and snow footsteps from shared coverage | `overhaul_terrain_appearance.gd`, `terrain_footsteps.gd` (Phase 6 review item 2) |
| Regional ambience beds and crossfades | `regional_ambience.gd` |
| Prop clearance rechecked after construction and restore | `world_generator.gd:682-712`, `settlement_props.gd` |
| Repeatable capture pattern | `capture_hollow_jaw_rollout.gd`, `benchmark_campaign_frames.gd` |

**Missing:** a same-seed overworld audit harness. Nothing captures a settlement, a gather site, a snow boundary and a mounted route in both views and all four seasons, with matched frame times. There is also no keep/rework/remove record for the Phase 6 assets.

### 1B. Physical gathering

| Exists | Where |
|---|---|
| Interact grants yield for TREE, STONE, FLINT and BERRY_BUSH with no depletion, 0.45 s cooldown | `player_controller.gd:2064-2114` |
| A nearby resource can block the feral food offer through the `closer_resource` check | `player_controller.gd:2049-2056` |
| Shared eligibility for the guide and Interact | `gathering_rules.gd:5-23` |
| Resource nodes are anonymous, have no collider, aren't saved and regenerate from the seed | `world_generator.gd:587-614`, `:783-822` |
| NPC workers, rival factions, colony simulation, wildlife cover and the cave all read the same nodes | `unit_ai_routines.gd:470-506`, `:745-766`, `faction_controller.gd:263`, `colony_simulation.gd:1318`, `wildlife_ecology.gd:63-76`, `cave_expedition.gd:1657` |
| Swing sweep inside the contact window, with per-swing `hit_ids`, rock glance and line-of-sight ray | `player_controller.gd:1390-1396`, `:1452-1506` |
| Seasonal swap shows and hides every child of a resource node | `seasonal_surface.gd:55-57` (this would un-hide a felled stage) |
| Sleep advances the day through `_on_new_day` | `daily_cycle.gd:137-148`, `game_state.gd:677` |
| Special deposits: one-time signature sample, seasonal claims, obsidian cache | `game_state.gd:1149-1199`, `player_controller.gd:1944` |

**Missing:**
- Swing-based harvesting
- Player-only nodes with depletion and a respawn clock
- A saved node state
- A rule that NPC-only nodes can't be harvested by the player
- Readable markers telling the two node types apart
- Tool eligibility
- Loose hand-collected starter materials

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

### 1D. Custom Battles

| Exists | Where |
|---|---|
| Arena bouts spawn opponents, leash them, resolve, and offer an exhibition spectator camera | `arena_rules.gd:344-411`, `:432-484`, `player_controller.gd:239` |
| O18 tactical combat, squad orders, 30-a-side benchmark (foot and mounted) | `tactical_combat.gd`, `combat_command_system.gd:131`, `benchmark_campaign_frames.gd:268-345` |
| Gear tiers already defined for the tribesman upgrade | `game_state.gd` upgrade API (Phase 4.2) |

**Missing:**
- A session that can't touch campaign saves. GameState is a single autoload with save, F9/F10, sleep autosave and the clock all active.
- Points costs, the army builder, random fill and rerolls
- A battlefield and a CPU-side Chieftain
- CPU vs CPU
- Results and rematch
- A cap benchmark

### 1E. Two-player co-op

**Exists:** nothing for networking. The code has no `multiplayer`, `@rpc`, ENet or synchronizer use.

**Single-player coupling:**
- 71 calls to `get_faction_leader(0)` across 36 files, not counting verifiers
- 80 references to `player_controller`
- 38 uses of `is_player_controlled`
- About 118 checks for faction 0

Every squad command selects from all faction-0 warriors (`combat_command_system.gd:90-96`), and Follow, Hold and Rally all anchor on the one leader.

**Missing:** everything. That covers transport, player slots, a commander on each unit, host-authoritative actions, replication, reconnect, and co-op rules.

### 1F. Wild Bands (regional untamed tribespeople)

**What exists:**
- **Wild tribespeople already work end to end.** They are faction `-1` units with `feral_state` `"roaming"` (`feral_recruitment.gd:15`, `:57`). Food offers (`:168`), subdue (`:231`), captives and joining (`:445`) all work, and v5 saves them (`campaign_save.gd:883`).
- **Spawner:** `world_generator.gd:916` `spawn_daily_wanderers(day)`.
  - Day 1 places 6 near camp 0 on the valley start. The Waking Hollow start skips them.
  - Each later day adds 2 in an outward ring (`world_placement.gd:109`, up to 2450 m), at least 90 m from colonies.
  - The day-2+ lineage is a uniform random pick from `PLAYABLE_LINEAGES` (`:928`). It ignores the region.
  - Spawning stops when `get_faction_units(-1)` reaches 24 (`:925`).
- **Regional looks already exist,** but they are tied to lineage, not location.
  - Faction `-1` gets a regional whole-body outfit (`human_unit_visuals.gd:96`).
  - `outfit_kit` comes from `LINEAGE_KITS[lineage]` (`generations_system.gd:33-42`, `:71`, `:84`). Each lineage's four kits map to one region slug (`crag_born_trial.gd:9-18`): Stalker→Sunbough forest, Swift-Kin→Reedwater shore, Crag-Born→Earthroot highlands, Ash Walker→Splitstone canyon, Goliath→Embercrest badlands, Fen Tidal→Siltfen marsh, `CAVEMAN_KITS`→Crown peaks, `BASELINE_KITS`→Awakening valley.
  - A third of spawns also get a region-aware curated outfit from their spawn point (`generations_system.gd:24-27`, `:88-93`).
  - Region IDs come from `overhaul_world_layout.gd:54` `region_at`: `home`, `forest`, `shore`, `ridge`, `canyon`, `peaks`, `badlands`, `marsh`.
- **Ambient clips already exist.** `relax_activity` drives the animation (`human_unit_visuals.gd:830`).
  - GA clips: `Relax_Chat`, `Relax_SitFire`, `Relax_Sleep`, `Relax_Eat`, `Relax_Stretch`, `Work_Harvest`, `Stealth_CrouchIdle` (`skinned_tribesman_trial.gd:649-677`).
  - Village clips: `emote_cheer`, `shelter_rain`, `shiver_cold` (`:34-40`).
  - `NPCBrain` already picks and pairs `RELAX_TALK/LISTEN/SIT/EAT/STRETCH` for faction units (`npc_brain.gd:67-200`).
- **Proximity streaming exists for wildlife** (`wildlife_entity.gd:77`, 210 m).

**What's missing:**
- **Behaviour is unnatural.** A roaming wild unit only circles its home point 3.85 m out at 42% speed (`unit_combat_ai.gd:83-94`). It stops and faces the leader inside 14 m. It never forages, sits, sleeps, talks or reacts to weather, and never uses `NPCBrain`.
- **No regional natives.** There is no region→lineage table, no Peaksmen lineage, and no seeded per-region band placement.
- **No group identity.** There is no `band_id`, band home, band fire or member pairing.
- **The cap counts every faction `-1` unit.** Persistent bands would fill it and stop the daily wanderers entirely.
- **Missing clips:** a standing gesticulate or point, a lounge (reclining on an elbow), a squatting forage or dig, and a scan of the horizon. `Relax_Chat` may be seated, so check it in a capture.
- **No distance LOD for human units.** Each wild unit is a full skinned `CharacterBody3D` with half-rate animation. Unlike wildlife, they never stop updating or unload their rig when far away.

## 2. Locked requirements and proposed defaults

| Locked (from the brief) | Proposed default (needs owner sign-off) |
|---|---|
| Phase 6R starts with a same-seed audit, then keep, rework or remove | Audit stations: camp 0, its tree and rock cluster, the Splitstone snow edge, and the camp 0 → ridge outpost route |
| Swing chops trees and mines deposits. Interact does not harvest them. **Owner (6 Dec): fists can harvest, but far slower** | Fists deal one-third harvest power: a tree takes 12 punches against 4 tool swings, and a rock 15 against 5. Same yield per fell, tuned at the Job 1 playtest. Clubs, spears and axes harvest at full rate. Berries and loose sticks, stones and flint stay on Interact. The unarmed start (Post-Track D Phase 3) can therefore gather from the first minute |
| Loose starter materials are hand-collected | New player-only `LOOSE_STICKS`, `LOOSE_STONES` and `FLINT_NODULE` pickups |
| Player nodes visibly deplete or fell. Common nodes return in 1–2 days, rarer ones later | Tree: 4 hits, fells on the last. Rock: 5 hits. Common nodes respawn after 36 in-game hours, flint after 72 |
| NPC-only nodes never run out and the player can't use them, and players can tell them apart | Keep the current seeded nodes exactly as they are and mark them NPC-only (tribal stake and ochre mark, no prompt or aim highlight). Spawn player nodes from a new `"player_nodes"` random stream so existing placement doesn't move |
| Special deposits stay as they are unless a change is planned | Signature, seasonal and obsidian deposits stay on Interact |
| One swing, one credit. Only eligible successful actions grant yield and tutorial progress | Mounted swings don't harvest |
| Screen name "Create Your Chieftain". Keep lineage. Add skin tone, a few face presets, starter attire, Voice A/B/C with previews, then names. No new stat-bearing class. **Owner (6 Dec): offer a body choice** | **Body:** pick one of the lineage's four adult bodies. Each lineage ships `broad` and `cropped` (male) and `braided` and `twin_knots` (female), and each body bakes its own build and hair. Today the leader is always male (`world_generator.gd:908`), and the body comes from a unit-ID bit (`crag_born_trial.gd` `select_body_variant`).<br>**Skin:** six swatches.<br>**Face preset:** face paint plus hair and skin tint. Hair shape comes with the body, so no shape keys or re-exports are needed |
| On joining, members wear the tribal base clothing but keep lineage, complexion, face and hair. Armour and role gear layer on top. Captives and outsiders don't change | Clear curated or regional whole-body overrides when someone joins faction 0 |
| Prove the shared uniform on two different lineages, in play and after reload, before commissioning presets | Spike Crag-Born against Goliath, plus one Spearman or Hunter with role gear |
| Opening cavern separate from Hollow Jaw: learn combat → first weapon → intro boss → level up → first hire → valley | One guaranteed weapon with an equip prompt. A checkpoint before the boss. A one-time reward that tops XP up to Level 2. The valley clock and Peace Buffer start at the exit. A short Campfire beat, then an explicit guaranteed hire. Skip ends in the same state |
| Food offers and captive recruitment come later. No forced duplicate bench crafting | Remove the bench and weapon requirement from guide step 3 for new-opening saves |
| Custom Battles never change campaign saves. Equal cap per side. Basic Chieftain free. Class, level and gear set cost. Random fill spends as much as possible without going over. Rerolls. Player vs CPU and CPU vs CPU | One battlefield is a cleared Crown Ridges clearing. Foot units only. Presets come from the upgrade tiers T0–T3. Cap defaults come from the benchmark |
| Co-op: one tribe, P1 hosts as Chieftain, P2 has a persistent character, gear and squad. One commander per warrior, explicit transfer. No order silently reaches the other player's units. Host-owned state and saves. Slots independent of connection IDs. Prove on an isolated slice, then two real internet connections. Separate tribes and PvP come after V1. Don't block solo work | **Owner (6 Dec): P2 can use anything P1 can.** That covers Hollow Jaw, the Waking Hollow, building, recruiting, crafting, mounts, flight and diplomacy. Proposed defaults:<br>- Save, load, manual pause and quitting stay with the host, as hosting functions.<br>- Menus don't pause.<br>- Sleep needs both players at a bed or the host's consent.<br>- A co-op New Game starts both players in the Waking Hollow, and the world stays held until both have left.<br>- Interiors are shared. Either player can be inside Hollow Jaw while the other is outside.<br>- P2 goes down and can be rescued. On death P2 respawns at the Campfire with their gear. Any respawn penalty is still open |
| Wild Bands: untamed tribespeople across the regions, each region with its own people, who gesture, forage and lounge naturally. **Owner decisions (6 Dec):**<br>- The **Peaksmen** live in the peaks, have **their own look**, and can be chosen as the **Chieftain**.<br>- **6 bands in every region**, the home valley included. Some will be taken over by others.<br>- Home-valley bands are **small** and **scattered, not packed**, so they have room to grow.<br>- Most bands are wary or friendly, and **20% are hostile**.<br>- Bands **refill and relevel gradually** | **Natives:** forest→Stalker, shore→Swift-Kin, ridge→Crag-Born, canyon→Ash Walker, badlands→Goliath, marsh→Fen Tidal, peaks→Peaksmen. The home valley gets a mix of the player's lineage and the baseline kits.<br>**Peaksmen** are `Lineage.PEAKSMEN`, appended after `CAVEMAN` so saved lineage numbers don't move.<br>**Band sizes:** outer bands start at 2–5 and home bands at 2–3. All grow toward 5 as they level. 48 bands make about 165 people at the start.<br>**Spacing:** one site per sector of each region, at least 150 m apart, with 40 m around each home kept clear.<br>**Live units:** bands are records. Only bands near the player have live units.<br>**Disposition:** seeded per band, 50% wary, 30% friendly, 20% hostile. Home bands are never hostile. Hostile bands never act during the Peace Buffer, while the world is held, or within 150 m of camp 0.<br>**Takeovers and re-forming:** takeovers come from rival tribes and stronger bands. A lost band re-forms in its region after about 7 days.<br>**Recruiting:** the existing food, subdue and captive rules, held until the Waking Hollow is left |

## 3. Dependency map and order

```
R0 audit ──► owner keep/rework/remove ──► R1 route ─► R2 winter ─► R3 settlement+mount sample ──► owner ──► R4 scale
G0 nodes+authority ─► G1 swing contact ─► G2 Interact/guide split ─► G3 fell/respawn visuals ─► G4 verifier ─► owner playtest ─► G5 scale
                         │                       │
                         │                       └──────────────► cavern Ph4 (guide step semantics)
                         └─ harvest_player_node() ──────────────► N3 final-yield contention test
C0 uniform spike ─► owner ─► C2 skin/face render ─┐
C1 Create Your Chieftain screen ─────────────────┼─► cavern Ph4 (dialogue, hire, Level 2) ─► Ph5 art ─► Ph6 sign-off ─► owner playtest C
C3 voices ───────────────────────────────────────┘        ▲
cavern Ph1 (committed) ─► owner playtest A (passed) ─► Ph2 rooms 1–4 ─► Ph3 Bone-Tooth ─► owner playtest B
B1 points ─► B2 random fill ─┐
B0 session mode ─────────────┼─► B3 builder UI ─► B4 battlefield/AI ─► B5 results/rematch ─► B6 cap benchmark
N0 transport spike (scratch project, any time) ─► owner transport choice ─┐
N1 slots+commander (solo-safe) ─► N2 action seams ─────────────────────────┼─► N3 isolated slice + real internet ─► owner ─► N5 full valley ─► N6 Steam relay
G0 NPC-only nodes ─► W0 records+natives+Peaksmen ─► W1 materialise/LOD ─► W2 schedule+disposition ─► owner walk ─► W3 band life ─► W4 verifier+soak
C1 screen + asset reduction ─► W5 Peaksmen look, then Peaksmen open in the creator ─► C2 skin/face covers Peaksmen
G1 swing harvest + cavern Ph3 boss ─► K0 combat feel spike ─► owner ─► K1 scale-out (re-tune Bone-Tooth and Hollow Jaw guardian)
```

**Shared files.** Only one agent writes to each of these at a time:

| File | Tickets, in order |
|---|---|
| `player_controller.gd` (cave-sensitive) | G1 → G2 → cavern Ph2–Ph4 (interior hooks) → N2 |
| `human_unit_visuals.gd`, `crag_born_trial.gd`, `skinned_tribesman_trial.gd` (torch and off-hand baseline) | C0 → W5 (Peaksmen bodies) → C2 → R3 (role gear) |
| `campaign_save.gd` (each ticket adds optional v5 keys; re-run `verify_campaign_save` legacy loads every time) | G0 → C1 → cavern Ph4 → W0 → W3 → N1 |
| `game_state.gd` | G0 → C1 → cavern Ph4 → W0 → W3 → B0 → N1 |
| `awakening_guide.gd` | G2 → cavern Ph4 |
| `world_generator.gd`, `unit_combat_ai.gd` (wild spawner and roaming AI) | G0 → W0–W2 → W3 → R1 |
| `skinned_tribesman_trial.gd` clip tables | C0 → W5 → C2 |
| `game_data.gd` lineage table and `awakening_screen.gd` (Peaksmen) | C1 (Job 6) → W0 adds the hidden lineage (Job 8) → W5 opens it in the creator (Job 12) |

The serial order is in §8.

## 4. Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes are marked as follows:

- **S** — scripted Forward+ verifier
- **R** — rendered capture or playtest
- **N** — real network test
- **O** — owner approval

### Phase 6R

**R0 — Same-seed overworld audit harness.**
- **Files:** new `scripts/tools/capture_overworld_audit.gd`, modelled on `capture_hollow_jaw_rollout.gd`, plus `benchmark_campaign_frames.gd` hooks.
- **Stations** (fixed seed and poses, first and third person, seasons 0–3):
  - a working settlement at camp 0
  - a tree and rock gather site
  - a snow boundary in Splitstone and Embercrest
  - one mounted route
  - the winter mammoth and rhino
- **Logged with each capture:** footstep surface, active ambience bed and its weight, and frame times.
- **Output** goes to scratch only.
- **Deliverable:** a keep/rework/remove matrix for foliage, snow placement, footsteps, ambience, both winter animals, dressing, saddles, flyer fit and role-gear layering.
- **Save risk:** none.
- **Acceptance:** R (capture sheet) and O (matrix signed off).

**R1 — One route across four seasons.**
- **Files:** `seasonal_surface.gd`, `overhaul_terrain_appearance.gd`, `terrain_footsteps.gd`, `regional_ambience.gd`, `world_generator.gd:667-679`.
- **Preserve:** the Phase 6 review item 2 snow and footstep contact precedence.
- **Save risk:** none.
- **Acceptance:** S `verify_living_wilderness`, `verify_audio_system`, `verify_overhaul_terrain`. R before/after captures, and frame-time difference within noise.

**R2 — Winter encounters review.**
- **Files:** `world_generator.gd:715-734`, `seasonal_surface.gd:28-29`, `weather_system.gd` (`promote_rare_alpha`).
- **Scope:** route predictability, scale, readability and approach.
- **Save risk:** low. `winter_encounter_year` stays unchanged, and the Phase 6 review item 5 restore must keep working.
- **Acceptance:** S `verify_living_wilderness` (winter warm and cold restore, no duplicates next winter). R captures.

**R3 — One settlement and one ground-mount sample.**
- **Files:** `settlement_props.gd`, `building_entity.gd` (`refresh_settlement_props`), `wildlife_husbandry.gd` (saddle reconstruction), `human_unit_visuals.gd` (`_sync_profession_gear`).
- **Scope:** keep worker approaches clear, check flyer fit and role-gear layering, and keep Phase 6 review items 3 and 4 (Hunter capelet, props after later construction).
- **Save risk:** low.
- **Acceptance:** S `verify_settlement_assets`, `verify_mounted_units`, `verify_flight`, `verify_farming_taming`, `verify_equipment_system`. R and O approve the sample before R4.

**R4 — Scale dressing and saddles.** Only after R3 is approved. Count removed assets as reclaimed budget. S `verify_glb_assets`, `verify_valley_assets` and `check_binary_budget.ps1`.

### Physical gathering

**G0 — Player node layer and harvest authority (logic first).**
- **New file:** `scripts/core/player_gathering.gd`, a stateless helper. It defines node classes, hits, yields, respawn hours and stable IDs `"pn:<n>"` from the dedicated random stream.
- **New authority:** `GameState.harvest_player_node(node_id, harvester, tool_id) -> Dictionary`. It decrements and grants atomically, so a second claim on the last yield returns nothing. The co-op slice reuses it later.
- **World generator:** spawns exactly one player tree and one player rock near camp 0 for the spike, and marks every existing node `npc_only`.
- **NPC-side exclusions:** player nodes are left out of `unit_ai_routines.gd:745`, `faction_controller.gd:263` and `colony_simulation.gd:1318`. Felled nodes no longer count as cover in `wildlife_ecology.gd:63`.
- **Save risk: medium.** Adds an optional v5 key `player_resource_nodes` of the form `{id: {hits_left:int, respawn_at_hour:float}}`.
  - Validate ID format and known IDs, and require finite, non-negative numbers.
  - A missing key means every node is full.
  - Legacy-seed campaigns get the same deterministic set.
  - Use absolute game hours, `(day_count-1)*24 + time_of_day`, so midnight and sleep behave the same.
- **Acceptance:** S new checks in `verify_campaign_save` (legacy file loads, malformed key refused).

**G1 — Swing contact for harvesting.**
- **Hook:** add `_sweep_harvest_nodes(origin, before, blade)` as a sibling pass inside `_sweep_chieftain_weapon` (`player_controller.gd:1452`).
  - Skip it for arena combatants, while the cave is active, and while mounted.
  - Hit-test proxies with Geometry3D: a trunk cylinder for trees and a sphere for rocks. Add no physics bodies and no nav changes.
  - Cast a line-of-sight ray on mask 1 from the chest.
  - Guard with the existing per-swing `hit_ids`, so one swing gives one credit.
  - Call `register_impact("ROCK")` or a new `"WOOD"` kind for recoil and hit-stop.
- **Never** route through `UnitCombatAI.apply_melee_damage`.
- **Tools:** fists harvest at one-third power (12 punches to fell a tree, 15 to break a rock), with a lighter impact and recoil. Clubs, spears and axes harvest at full power.
- **Gating:** check exhaustion with `DailyCycle.can_perform_progression_action`. Raise `tutorial_harvest_count` and the solo harvest XP only on a granted yield.
- **Inspect fix:** in layout A first person, `_begin_directional_attack` (`:1245`) inspects a unit when it finds no cleave target. An aimed player node must count as a target there.
- **Save risk:** none beyond G0.
- **Acceptance:** S (in G4). Re-run `verify_chieftain_combat`, `verify_first_person_pov`, `verify_cave_expedition` and `verify_shrine_encounter`.

**G2 — Split Interact and the guide.**
- **Interact:** remove TREE, STONE and FLINT harvesting from the Interact path (`:2063-2113`) and drop the `closer_resource` check (`:2048-2055`), so a tree can't take Interact away from an NPC.
- **Eligibility:** split `Gathering.can_harvest` into `can_hand_collect` (berries, loose pickups, signature and seasonal deposits) and `can_swing_harvest`.
- **Guide:** update `awakening_guide.gd:158-181` targets and hints, for example "Swing at a tree with a club or spear".
- **Prompts:** update the HUD prompts and fix the stale launch message at `game_state.gd:494`.
- **Save risk:** low. Old `tutorial_harvest_count` values are still valid.
- **Acceptance:** S `verify_opening_tutorial`, `verify_living_wilderness` (eligibility cases), and `verify_campaign_ui`.

**G3 — Felling, depletion and respawn presentation.**
- **Stages:** a tree shakes, topples and leaves a stump. A rock shrinks through its stages.
- **Season swap:** `swap_resource` (`seasonal_surface.gd:37-66`) must respect the depleted state, because it currently un-hides children.
- **Respawn timing:** run respawn on the clock tick, on midnight, after `sleep_until_dawn` and on restore.
- **NPC-only marker:** use the stake and ochre mark, pending the owner's pick.
- **Assets:** reuse the existing pine and rock GLBs plus one small stump mesh, under 0.3 MiB.
- **Acceptance:** R (fell and respawn in both views) and S (in G4).

**G4 — `verify_player_gathering.gd`.**
- **Cases it covers:**
  - a miss, and a swing obstructed by rock
  - fists harvest at one-third power, with the same total yield
  - no double credit from one swing, or from a hit-stop frame
  - depletion and felling
  - respawn across midnight and across a sleep
  - warm F9/F10 and cold Continue while a node is partly depleted
  - two harvesters calling the authority in the same frame for the last yield (exactly one wins)
  - NPC Interact next to a tree still reaches the feral
  - NPC workers never take player nodes
  - player nodes count no NPC claims
  - signature, seasonal and obsidian deposits unchanged
- **Regressions:** `verify_o4b_pacing` and `verify_world_economy` (economy), `verify_campaign_save`.
- **Acceptance:** S, then an R and O playtest before G5.

**G5 — Scale out.** Add more player nodes and rarer types after the playtest. Rare nodes take longer to respawn.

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

### Custom Battles

**B0 — Session mode.**
- **GameState:** add `session_kind` (`"campaign"` or `"custom_battle"`). Custom battles refuse save and load, F9/F10, sleep and autosave. They also turn off:
  - the clock
  - raids
  - colony simulation
  - the guide
  - daily reports
  - festivals
  - the Chronicle
- **Session and title:** add a `CustomBattleSession` that mirrors `campaign_session.gd`, and a "Custom Battle" entry on the title.
- **Acceptance:** S compares the bytes of `user://christ_fallow_save.json` and the Preferences file before and after a battle. Continue then loads the untouched campaign.

**B1 — Points model.**
- **New file:** `scripts/core/battle_points.gd`, pure and static.
- **Costs:** class base cost × level/rank factor, plus the cost of each of the six gear slots, taken from existing definitions.
- **Presets:** per class, from tiers T0–T3.
- **Free Chieftain:** the basic Chieftain costs nothing on both sides; only upgrades cost.
- **Acceptance:** S headless table checks.

**B2 — Random fill.**
- **Algorithm:** bounded knapsack over the legal roster up to the cap. It finds the largest possible spend, then breaks ties with a seeded random pick. Rerolling changes the seed. Show the amount spent and left over.
- **Acceptance:** S property sweep over caps and seeds: never over the cap, always equal to the best possible spend.

**B3 — Builder UI.** Both sides, manual or random for the opponent, Chieftain choice. Reuse the C1 widgets later.

**B4 — Battlefield and AI.**
- **Battlefield:** a cleared Crown Ridges clearing with population skipped.
- **Formations:** two.
- **CPU side:** an AI Chieftain, driven by the raid pattern behind battle-30 (`benchmark_campaign_frames.gd:268`).
- **Player-led battles:** use `PlayerController` and `combat_command_system`.
- **CPU vs CPU:** uses `set_arena_spectate`.

**B5 — Results and rematch.** Casualties, survivors and KOs. Rematch runs the same armies with the same seed. Back to the builder, or to the title.

**B6 — Cap benchmark.** Add custom-battle caps to `benchmark_campaign_frames.gd`, then set the default and maximum cap from measured frame times. Make no promises about size in advance.

### Combat feel (owner note, 6 Dec)

**Owner note, from playtest A:** combat needs more of a Half Sword feel. Once you've clicked, the camera shouldn't move as much, and the mouse should manipulate the weapon or fist directly. This is a later combat polish phase, not a blocker.

**K0 — Weapon manipulation spike.**
- **Hold to manipulate:** holding the attack button enters a manipulation stance. Camera look is damped hard (start at about 15–20% of normal sensitivity, tuned with the owner), and mouse movement drives the weapon tip or fist instead.
- **Arm drive:** a target point inside a reach cone in front of the Chieftain, solved onto the right arm with two-bone IK (SkeletonIK3D or a small custom solver; confirm in the spike). It works in both first-person (viewmodel) and third-person.
- **Hits come from motion:** damage and knockback scale with the tip or fist speed at contact, so a fast, committed sweep hits hard and a slow push barely registers. Releasing the button returns to normal look.
- **Keep:** the hit-stop, swings stopping on rock, per-swing `hit_ids` (one swing, one credit, so harvesting from Job 1 still grants once per stroke), the Hand.L torch loan, and line-of-sight checks. The Hunting Bow keeps its own draw and release. Mounted combat and NPC combat (O18 AI) are unchanged in K0.
- **Scope:** Chieftain with fists and one weapon (Stone Spear) at the camp 0 training spot and in one cave room.
- **Save risk:** none; it is input and presentation only.
- **Acceptance:** S (`verify_chieftain_combat`, `verify_first_person_pov`, the cave suite and `verify_player_gathering` unchanged or updated with the new input), R captures in both views, and O decides whether it feels right before K1.

**K1 — Scale-out.** All melee weapons and fists, a Preferences toggle between the classic swing and manipulation, controller fallback, and re-tuning of Bone-Tooth and the Hollow Jaw guardian against the new hits. Active ragdoll and full physics bodies stay out of scope unless the owner asks.

### Co-op

**N0 — Transport spike.**
- **Status (6 Dec 2026): localhost prototype built and verified on Godot 4.3.** Reuse the scratch project for the remaining two-connection test. [Prototype, results, and internet test](COOP_TRANSPORT_SPIKE.md)
- **Setup:** a scratch Godot 4.3 project only.
- **Build on Godot's high-level multiplayer** (`MultiplayerAPI`, RPCs and synchronizers over a `MultiplayerPeer`), so the transport can be swapped without touching game code.
- **Candidates, in the order to test:**
  1. **ENet plus Godot's built-in `UPNP`.** No dependencies. It works when the host's router allows UPnP or a manual port forward. It fails behind CGNAT, which many mobile and some fibre connections use.
  2. **Steam relay via GodotSteam's multiplayer peer (GDExtension).** It gets through NAT and CGNAT and comes with friend invites. It needs Steam distribution and an app ID (app 480 works for testing), and a GDExtension binary checked against the binary budget. Confirm a Godot 4.3 build.
  3. **WebRTC with STUN and TURN.** Only needed off Steam, and it needs a hosted signalling and TURN server, which is an ongoing cost. Not pursued (see below).
- **Decided (owner, 6 Dec):** the game goes to Steam eventually, but co-op is playtested before that. So the transport comes in two stages:
  - **Playtests: ENet plus UPnP**, with join-by-IP and a manual port-forward fallback in the host screen. If either connection is behind CGNAT, the owner runs a free overlay network (Tailscale or ZeroTier) for the playtest. That needs no game code, because ENet just sees a reachable address.
  - **Release: the Steam relay** (N6), swapped in under the same `MultiplayerAPI` once a Steamworks app ID exists. ENet stays as the LAN and direct-IP option.
  - WebRTC with TURN is dropped.
- **Measure** across two real internet connections, at least one behind NAT or CGNAT: connect success, RTT and reconnect. Record which connections needed UPnP, a port forward or the overlay. Optionally repeat one session on the Steam relay with test app 480, to confirm the GodotSteam peer builds against Godot 4.3 before N6.
- **Acceptance:** N, and O confirms playtest connectivity is good enough to start N1.

**N1 — Player slots and commander (safe in solo).**
- **Unit field:** `commander_slot`, default 1.
- **Faction slots:** faction 0 gets `player_slots`, where slot 2 holds `{unit_id, token_hash, name}`. The client keeps its token in its own Preferences; slots never key on a connection ID.
- **Commands:** `_selected_squad()` (`combat_command_system.gd:90`) filters by slot. Follow, Hold and Rally anchor on that commander. Warhorn militia stays with slot 1.
- **Transfer:** an explicit Transfer action in the Inspector and Roster.
- **Save risk:** medium. Optional fields; when missing, everything belongs to slot 1.
- **Acceptance:** S two-slot solo harness where orders from one slot never reach the other's units.

**N2 — Host-authority seams.**
- **Interiors per actor:** `GameState.active_interior()` (`game_state.gd:332`) assumes one player. Route per actor through `interior_at()`. The torch loan, cave camera, map focus and `is_world_held()` must handle two players: the world is held only while every player is inside the Waking Hollow.
- **Audit:** sort the 71 `get_faction_leader(0)` calls into "the Chieftain" and "any player character".
- **Routing:** send world actions (harvest, place, interact, attack intent, orders) through GameState functions that take an actor or slot.
- **Remote input:** add a remote-input controller on the host for P2.
- **Acceptance:** S, with solo behaviour unchanged across the full Forward+ regression set.

**N3 — Isolated slice.**
- **Scene:** one camp, one shared node, one warrior per player, with host-authoritative replication.
- **Tests:**
  - simultaneous orders
  - both players competing for the last yield through G0's authority
  - building and fighting
  - reconnecting to the same character and squad
  - restarting from the host save
  - P2 entering an interior while P1 stays outside, both inside, and a save and reload with one player inside
- **Acceptance:** N on localhost first, then across two real internet connections. O gives the go or no-go.

**N4 — Co-op rules document.** Starts from the owner's rule that P2 can use anything P1 can. It covers shared resources, the host-only session controls, sleep, travel and shared interiors, the co-op Waking Hollow, death and the respawn penalty, and squad caps. Owner approves.

**N5 — Full-valley co-op.** Only after N3 and the owner's go.

**N6 — Steam relay and invites.** After the owner's co-op playtest and once a Steamworks app ID exists.
- **Add GodotSteam** as a GDExtension under `addons/`, at a build confirmed for Godot 4.3. Check every binary against the 25 MB per-file limit and the budget hook.
- **Swap the peer** to GodotSteam's multiplayer peer behind the same host and join flow. No game code changes beyond the network layer.
- **Steam flow:** host creates a friends-only lobby, friends join by invite or the overlay, and a rejoin returns P2 to the same slot through N1's token.
- **Keep ENet** for LAN and direct IP. With Steam not running, the game falls back to it with a clear message.
- **Acceptance:** N, with the N3 tests repeated over the Steam relay on two real connections, including one behind CGNAT. O signs off.

### Wild Bands

**W0 — Band records, natives, Peaksmen and placement.**
- **Native table:** a new stateless `wild_bands.gd` (preload, no `class_name`) holding the region→lineage and region→kit-pool table.
- **Peaksmen:** append `Lineage.PEAKSMEN` to `GameData.Lineage` and `PLAYABLE_LINEAGES`, with a lineage entry (name "Peaksmen", stats near Crag-Born, cold-hardy). Saved lineage numbers don't move.
  - `LINEAGE_KITS` uses `CAVEMAN_KITS`, the Crown peaks outfits.
  - Until W5 delivers the Peaksmen bodies, `LINEAGE_KEYS` points at the `caveman` bodies.
  - It is not `is_caveman`, so it uses the wanderer AI, not the feral-caveman AI.
  - A `GameData` flag keeps Peaksmen out of the creator list until W5. The day-2 wanderer draws already range over `PLAYABLE_LINEAGES` (`world_generator.gd:928`). Adding an entry changes only the lineage drawn, not the number of draws, and W0 overrides it by region anyway.
  - Check that portraits and the Inspector fall back cleanly.
- **Band records:** each band is a record in `GameState`: `id`, `region`, `home`, `disposition`, `level`, `target_size`, `members` and `reform_day`.
  - Each member entry holds `unit_id` when live, plus lineage, gender, appearance seed, kit, level and HP.
  - The records are the truth. Live units are a view of them.
- **Placement:** seeded from a new `"wild_bands"` random stream, so existing placement doesn't move.
  - **Six per region, including home:** split each region's outline into 6 sectors of equal area, around its centroid. Take one site per sector with `Placement.dry_point`, so bands scatter across the whole region and never bunch together.
  - **Rules for every site:**
    - traversable
    - at least 150 m between bands
    - at least 90 m from colonies
    - at least 40 m from cave mouths, shrines, landmarks, outposts and roads
    - a clear growth ring of 40 m around each home, kept free of other bands and their dressing
  - **Home valley:** small bands of 2–3. Sites stay at least 150 m from camp 0 and from the Waking Hollow mouth, so the opening and the first Campfire aren't crowded.
  - **Re-forming:** each region also seeds about 4 spare sites.
- **Daily wanderers:** day-2+ wanderers take the region native of their spawn point. Keep the two existing `randi_range` draws so positions don't shift. The 24 cap counts only non-band wanderers.
- **Save:** an optional v5 key `wild_bands` holding the records, plus an optional per-unit `band_id`.
  - An old v5 save without the key creates the bands once on load.
  - An existing save never duplicates them.
- **Files:** `wild_bands.gd` (new), `game_data.gd`, `generations_system.gd`, `crag_born_trial.gd` (`LINEAGE_KEYS`), `world_generator.gd`, `world_placement.gd`, `campaign_save.gd`, `human_unit_serialization.gd`, `game_state.gd`.
- **Lanes:** S, plus R for the band map.

**W1 — Materialise and dematerialise (needed in the core job at about 165 people).**
- **Bring bands in:** within about 250 m of the leader or camera, a band spawns live units from its record through the normal unit setup.
- **Send bands back:** beyond about 300 m, a band writes its members back to the record and frees the units. The gap between 250 m and 300 m prevents flicker.
- **What's never sent back:** hostile members in combat, wary members facing the leader, subdued members, and members being offered food.
- **Spatial index:** units register on materialise and unregister on dematerialise. Follow the existing teleport rule.
- **Benchmark:** 0/180 frames over 16.7 ms in `benchmark_campaign_frames`. Add a case that crosses between bands.
- **Files:** `wild_bands.gd`, `world_generator.gd`, `game_state.gd`.
- **Lanes:** S.

**W2 — Ambient schedule and disposition.**
- **Schedule:** replace the 3.85 m circling in `process_wild_wanderer` with a seeded band schedule tied to the DailyCycle bands:

  | Time | Activity | State and clip |
  |---|---|---|
  | Morning | Forage: walk to an NPC-only bush or tree within about 25 m | `WORK_FORAGE` / `Work_Harvest` |
  | Midday | Lounge, stretch or eat | `RELAX_SIT`, `RELAX_STRETCH`, `RELAX_EAT` |
  | Any time | Pairs face each other and talk | `RELAX_TALK` / `RELAX_LISTEN`, reusing the `NPCBrain` pairing |
  | Evening | Sit at the band fire | `Relax_SitFire` |
  | Night | Sleep | `Relax_Sleep` |
  | Rain or cold | Shelter or shiver | `RAIN_SHELTER` / `SHIVER` |

- **Schedule rules:**
  - Durations are jittered per member, so a band never moves in lockstep. Members stay within about 18 m of home.
  - Foraging touches NPC-only nodes only and never depletes them.
  - Solo ferals use a one-member version.
- **Disposition:**
  - **Wary:** today's stop-and-face at 8.5 m and 14 m.
  - **Home bands** are seeded only as wary or friendly.
  - **Friendly:** members glance and nod at 8.5 m, then carry on, and the first food offer gets a bonus.
  - **Hostile:** the whole band defends about 20 m around home and engages the leader through the existing hostile path. Members can still be subdued and captured. Provoking one member makes its bandmates hostile too.
- **Files:** `unit_combat_ai.gd`, `wild_bands.gd`, `npc_brain.gd` (pairing helper), `feral_recruitment.gd` (friendly bonus and band-wide provoke).
- **Lanes:** S and R.

**W3 — Band life: refill, relevel, takeovers, re-forming (midnight tick and distant simulation).**
- **Refill:** a band below `target_size` gains one native member every 2–3 days. The new member joins at band level −1 and appears on the next materialise.
- **Growth:** `target_size` rises with band level, from its start size up to 5. Small home bands grow into the clear ring set aside at placement.
- **Relevel:** band level rises with the campaign day and its region ring: home 1–3, middle up to 6, outer up to 10 (`MAX_UNIT_LEVEL`). Members climb toward it by one level every few days. A refilled member arrives below the band's level and catches up. Recruits keep their level when they join.
- **Takeovers:**
  - **By rival tribes:** at midnight, a live or distant rival with a band within its sphere, roughly its scout range, may absorb it. The chance scales with rival strength and band disposition. Members join that rival through the live join path, or are added to `ColonySimulation`'s counts when the rival is distant.
  - **By stronger bands:** a stronger band may absorb a weaker neighbour within about 400 m in the same region. Members merge up to a cap of 6. A hostile band can absorb a friendly one.
  - A takeover in sight plays out physically: they walk over, talk, then leave together. Off-screen it's resolved on the record.
  - Each takeover writes a Chronicle entry through `WorldHistory`.
- **Re-forming:** a band emptied by recruiting, a takeover or death re-forms at a spare site in its region after about 7 days. This keeps each region near 6 bands over the campaign.
- **Files:** `wild_bands.gd`, `game_state.gd` (`_on_new_day`), `colony_simulation.gd`, `faction_controller.gd`, `world_history.gd`.
- **Lanes:** S, plus R for a takeover in sight.

**W4 — `verify_wild_bands.gd`.**
- **Placement:** the same seed gives the same sites, natives, kits and dispositions. Every region, home included, has 6 bands at least 150 m apart, one per sector. Home bands have 2–3 members and stay clear of camp 0 and the Waking Hollow mouth. The peaks have Peaksmen. About 20% of the outer bands are hostile across seeds, and no home band is.
- **Spacing:** placement keeps clear of colonies, sites and deep water.
- **Materialising:** bands come and go with distance, never duplicate a member, and never send back someone in combat or being offered food.
- **Variety:** over one simulated day each band shows at least 3 distinct anim states, and never all members in the same state.
- **Disposition:** the wary, friendly and hostile paths work. Hostile bands are inert during the Peace Buffer and while the world is held.
- **Recruitment:** food offer, subdue and captive work on band members. They stay blocked while the Waking Hollow holds the world. A Peaksman joins and renders.
- **Band life:** refill, relevel, rival and band takeovers, re-forming and Chronicle entries all work.
- **Saves:** F9/F10 and cold Continue keep IDs, levels and counts, both near a band and far from all bands. A legacy v5 save creates the bands once.
- **Regressions:** `verify_living_wilderness`, `verify_raid_types`, `verify_living_valley`, `verify_distant_colonies`, `verify_opening_tutorial`, `verify_opening_cavern`, `verify_campaign_save`, `verify_world_systems`, `verify_skinned_lineages`.

**W5 — Peaksmen look, new ambient clips and band camps.**
- **Peaksmen bodies:** a `peaksmen` lineage set on the 17-joint `TribesmanArmature` with the shared material names. Like the other lineages it has four adult bodies (two male, two female) and two child bodies, about 1.7 MiB per lineage. The body choice in Create Your Chieftain works for Peaksmen too.
  - The bodies must read clearly differently from the Caveman foes: stature, heads and hair, and a cold-weather palette.
  - Add Peaksmen portraits, and point `LINEAGE_KEYS` at the new set.
- **Peaksman Chieftain:** turn on Peaksmen in Create Your Chieftain. Prove a Peaksman Chieftain through New Game, both opening starts, the leader rig and gear, the torch loan, both caves, and warm and cold loads.
- **Clips:** four 17-bone `.res` clips in the village library: `emote_gesticulate`, `lounge_recline`, `forage_squat` and `scan_horizon`.
- **Band camps:** dressing from settlement props (fire, hide lean-to, drying rack). It is walkable, with no nav obstacles.
- **Files:** `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `villager_portraits.gd`, `awakening_screen.gd`, `game_data.gd`, `wild_bands.gd`, `settlement_props.gd`, the Blender generators, `assets/models/characters/lineages/peaksmen/`, `moves/village/`.
- **Lanes:** S (`verify_skinned_lineages` and the cave suite with a Peaksman leader), R and O.

## 5. Verification lanes

- **Scripted (S):** the Forward+ wrapper, one Vulkan process at a time, `-QuitFrames 60000`. Require exit `0`, the pass marker, and zero `FAIL ` / `SCRIPT ERROR` / `Parse Error`. Run the headless import before the first Forward+ run. Add the new verifiers: `verify_player_gathering`, `verify_opening_cavern`, `verify_custom_battles`, `verify_coop_slots` and `verify_wild_bands`.
- **Rendered (R):** R0 audit sheets, gathering in both views, the uniform comparison, cavern blockout and boss, a Wild Band per region by day, evening and night, the Peaksmen look, battle spectating. Report frame times next to each.
- **Network (N):** N0 and N3 only, on two real internet connections, with captured RTT and reconnect logs.
- **Owner (O):**
  - the R0 matrix and the R3 sample
  - gathering defaults
  - uniform approach A or B
  - body choice, face, voice groups and the screen
  - cavern playtests A, B and C
  - the Wild Bands walk (Job 8) and playtest (Job 9), and the Peaksmen look
  - cap defaults
  - transport and co-op rules
  - combat feel (K0 spike)

## 6. Open decisions for the owner

1. **Gathering:** fists harvest, far slower (decided). Unanswered, so the proposed defaults stand until the Job 1 playtest: berries stay on Interact, a separate player node layer, and respawns after 36 in-game hours (72 for flint).
2. **Creator:** a body choice (decided), from the four adult bodies per lineage. Face presets are paint plus tint, with no shape keys. Still open: uniform approach A or B (Job 10).
3. **Opening:** decided in [OPENING_CAVERN_DESIGN.md §8](OPENING_CAVERN_DESIGN.md#8-owner-decisions): Bone-Tooth is the boss, the captive in the cave is the companion, and Skip is confirmed. Playtests A–C remain.
4. **Battles:** clearing or authored arena? Does the CPU Chieftain upgrade from the shared cap?
5. **Co-op:** P2 can use anything P1 can (decided). Steam eventually, with co-op playtested first (decided): ENet plus UPnP for playtests, the Steam relay for release (N0, N6). Still open: the respawn penalty, and when to register the Steamworks app ID (N6 waits for it).
6. **Wild Bands:** all decided (§2). Fine-tune the counts, spacing and hostility at the Job 8 walk and the Job 9 playtest.
7. **Combat feel:** Half Sword-style weapon manipulation is wanted as a later polish phase (K0–K1, Job 27). To settle at the K0 spike: how far the camera is damped, and whether mounted combat gets it too.

## 7. Next three agent jobs

1. **Job 1, Gathering spike (G0+G1).** Unblocked now that cavern Phase 1 is committed.
   - **Scope:** one player tree and one rock at camp 0, swing harvesting through the contact window, `GameState.harvest_player_node()`, the optional `player_resource_nodes` save key, the NPC-only marking, and the first slice of `verify_player_gathering`.
   - **Must pass:** the cave and combat suites, plus `verify_opening_cavern`. `_spawn_resource_cluster` now has an `opening` flag (`world_generator.gd:783`), so cave-start resources must stay as they are.
   - **Status (6 Dec): implemented, with the owner's follow-up (solid props and clear building footprints) folded in.** The owner will playtest after a couple more phases, so Job 3 and Job 2 go ahead first. See the delivery notes below.
2. **Job 2, 6R audit harness (R0).** Tools only: same-seed captures in both views and all four seasons, with surface, ambience and frame-time logs, and a draft keep/rework/remove matrix.
   - **Status (7 Dec): harness built; matrix drafted for owner sign-off.** `capture_overworld_audit.gd` writes 78 frames from 12 stations, with `audit_log.csv` and `matrix_evidence.md`. The draft verdicts and findings are in the [6R audit matrix](6R_AUDIT_MATRIX.md). One finding changes the plan: Splitstone and Embercrest have no snow biome, so the snow stations moved to the Crown Peaks snowline. The audit also fixed a wildlife hit-zone bug after model unload.
3. **Job 3, Cavern Phase 2.** Rooms 1–4. Unblocked: playtest A passed with no layout changes. Recommended order is Job 1, then Job 3, then Job 2, because the opening goes first.
   - **Status (7 Dec): implemented.** The rooms are built as follows:
     - Room 1: three hand gathers that count toward the harvest goal.
     - Room 2: a whelp for fists, guard and the pebble throw.
     - Room 3: the Fallen Hunter's spear and shield, plus a hide target for the javelin.
     - Room 4: two gallery hyenas.

     Every prompt works by button and by hotkey. Tutorial foes leave no Food or XP. Third-person strikes on foot now pitch down to low animals that a flat swing would miss. `verify_opening_cavern.gd` passes 128 checks. See [Phase 2 as built](OPENING_CAVERN_DESIGN.md#phase-2-as-built).

### Job 1 delivery notes (6 Dec)

- **Layer:** `scripts/core/player_gathering.gd` (stateless). Player nodes use their own node types, `PLAYER_TREE` and `PLAYER_STONE`. That keeps them out of `Gathering.can_harvest`, the guide, `find_nearest_resource_node`, the colony node census and the seasonal swap without editing those files. Seeded TREE, STONE and FLINT nodes carry `npc_only` meta. Interact on seeded nodes is unchanged until G2.
- **Strength:** each node's strength is counted in fist strikes. A tree has 12 and a rock 15. A tool removes 3, and every 3 removed pays 5 wood or stone. Tools pay every swing and fists every third punch, so a fell pays the same either way: 20 wood or 25 stone. Respawn is 36 absolute game hours.
- **Placement:** pn:0 is the tree and pn:1 the rock, 12–20 m from camp 0, from the `player_nodes` stream. A Waking Hollow start re-places them clear of the cleared mouth approach. Every load re-places them from the save's mouth, so positions match across warm and cold loads.
- **Authority:** `GameState.harvest_player_node(id, harvester, tool_id)` refuses claims while the world is held, beyond 4.5 m, while exhausted, and on a felled node. It removes the strike's power and grants the yield together, then syncs the visual.
- **Contact:** `_sweep_harvest_nodes` is a sibling of the combat sweep and is skipped in arena bouts, interiors and saddles. The tree's hit proxy is a trunk cylinder and the rock's is a sphere. A rock wears down to 80% visually, but its hit proxy stays full size until it breaks, so level swings still land. Each node takes one credit per stroke through `hit_ids`, plus a line-of-sight ray. `register_impact` adds a `WOOD` kind and a strength (fists 0.55). In first person, aiming at a standing node chops instead of inspecting.
- **Visuals (spike level, G3 refines):** a pale bark blaze on the player tree and a chalk scar on the rock. A strike shakes the node. The tree topples to a stump and the rock breaks into rubble. Felled player trees stop counting as stealth cover. The player tree wears the seeded trees' seasonal art through `Seasonal.swap_resource(visual, season, "TREE")`, and its blaze stays on every variant. Seeded TREE, STONE and FLINT nodes carry an ochre-banded `TribeStake` that stays visible through the seasons.
- **Solid world (owner follow-up, 6 Dec):** the owner found they could walk through trees and rocks. `scripts/systems/solid_props.gd` adds layer 16 (`SolidProps.LAYER`), which only the Chieftain's mask includes, on foot and mounted. The regional dressing reports a trunk cylinder for each tree and a box for each boulder and log, about 31,000 trunks and 13,000 boxes, fitted below knee height. Low cover, scree, chips and shelves stay walkable. Those records stream into StaticBody3D cells (16 m, a 5 × 5 window) around the Chieftain, and none stream inside a cave interior. Seeded trees, rocks and flint, and standing player nodes, carry their own small bodies. Berry bushes stay walkable, and a felled player node is walkable until it regrows. Weapon strikes (layers 1 and 2) and the camera boom are unchanged.
- **Villagers and animals go around too (owner follow-up, 6 Dec):** the owner asked that NPCs no longer walk through scenery. Routes stay on the 4 m navigation grid, which is too coarse for trunks, so walkers steer locally. `SolidProps` keeps a static 4 m walker grid over the same footprints plus the seeded trees, rocks and flint, and the two player nodes while they stand. It answers two questions. `steer` keeps a walker's speed but turns it onto the nearest heading that is clear ahead, fanning out 15° at a time on the side away from the blocker, so it rounds a trunk, slides along a boulder and backs out of a pocket. `clearance` pushes a body back out of any footprint. `OverhaulGroundMotion` applies both in its villager, rider and fallback movers, so animals are covered, and idle distant animals use them directly. A goal inside a footprint moves to its edge, and footprints beyond the walker's current goal are ignored, so gatherers and roaming animals still arrive. The Chieftain keeps the physical bodies. Settlement fixed-step benchmark: physics tick median 13.2 ms with the walkers on and 12.8 ms off, a gap within run-to-run noise (an earlier off run measured 11.7 ms). The `battle-30` benchmark stops before sampling ("no contact attacks") on the clean `c1c28de` baseline too.
- **Walker verification (6 Dec):** `verify_solid_props` passes 51/51. Re-runs: `verify_tactical_combat` 34, `verify_living_wilderness` 49, `verify_living_valley` 31, `verify_mounted_units` 216, `verify_warband_rally` 50, `verify_world_systems` 277, `verify_raid_types` 77, `verify_world_economy` 57, `verify_combat_feedback` 33, `verify_travelling_groups` 59, `verify_player_gathering` 43, `verify_chieftain_combat` 73, `verify_cave_expedition` 161 and `verify_standing_gate` all pass. `verify_living_tribe` fails "All 64 elder portraits resolve" on the baseline too. `verify_downed_combat` flakes on its stab and Pelt Mantle stagger thresholds, which depend on random unit stats: the baseline failed 3 of 8 runs. `verify_overhaul_grounding` and `verify_farming_taming` fail as before.
- **Building footprints (owner follow-up, 6 Dec):** Build now refuses a footprint that overlaps another building of any tribe. The rule is 0.85 of the two radii, with a 2.6 m minimum, and walls and gates keep their old 2.6 m chaining. It also refuses a footprint over a dressing tree or rock, a resource node, a deposit or a player node. Outposts keep their authored sites.
- **Verification:** `verify_player_gathering` 43/43. Regressions: `verify_chieftain_combat` 73, `verify_first_person_pov`, `verify_cave_expedition` 161, `verify_shrine_encounter` 45, `verify_opening_cavern` 92, `verify_campaign_save` 388, `verify_living_wilderness` 49 all pass. `verify_opening_tutorial` stops at the known baseline Shaman Shack step. `verify_world_systems` passed 277 checks in 2 of 3 runs. The one failure, "A chieftain Charge order lets the live warband hit a shrine raider", also passes on the clean `c1c28de` baseline, so it is flaky, not a regression.
- **Follow-up verification (6 Dec):** the new `verify_solid_props` passes 38/38. Re-runs: `verify_player_gathering` 43, `verify_chieftain_combat` 73, `verify_first_person_pov` 175, `verify_mounted_units` 216, `verify_flight` 186, `verify_world_economy` 57, `verify_cave_threshold` 194, `verify_cave_expedition` 161, `verify_shrine_encounter` 45, `verify_opening_cavern` 92, `verify_campaign_save`, `verify_living_wilderness` 49, `verify_world_systems` 277, `verify_wildcard_promotions` 54, `verify_overhaul_grounding` 33 and `verify_standing_gate` all pass. `verify_standing_gate` (5 runs in a row) now probes its pier collision on the world layer alone and ignores villagers and wildlife that wander through the opening beside camp, which had made it fail intermittently. Also, `verify_arena_trials` stands its Campfire 16 m south of the Arena click, because Build refuses overlapping footprints. Its "T and LMB" placement passes, and its later Arena checks fail and time out exactly as on the clean `c1c28de` baseline. Failures that are the same on that baseline: `verify_river_fish_weir` (east-bank LMB), `verify_farming_taming` (Animal Pen availability), `verify_map_fog` (malformed exploration data), and `verify_overhaul_grounding`, which fails intermittently on both.

## 8. Serial queue (one agent at a time)

### Rules

- **One job at a time.** Only one agent job runs. Each job ends with:
  - its verifiers green, one Vulkan process at a time
  - the cave and combat regressions it touches
  - a diff ready for a local checkpoint commit once the owner approves
- **Fewer, larger jobs.** Each new agent starts cold, so tickets are bundled into self-contained jobs and every brief carries its own context.
- **Owner time is free.** Playtests and approvals happen while the next agent job runs. When a job is waiting on an owner gate, run the next job that doesn't depend on it. The "Waits on" column shows which jobs are gated.
- **Fold in fixes.** A finding after a playtest goes into the next job on that track, not a new parallel job.
- **Cavern Phase 1 is committed** (`8b9adb0`), so Job 1 starts from a clean tree.

### Jobs

| # | Job (bundled tickets) | Main files | Ends with | Waits on |
|---|---|---|---|---|
| 1 | **Gathering spike** (G0+G1): one player tree and one rock, swing contact, the harvest authority, the `player_resource_nodes` save key, the first verifier slice | `player_gathering.gd` (new), `player_controller.gd`, `world_generator.gd`, `game_state.gd`, `campaign_save.gd`, `unit_ai_routines.gd` | Owner tries chop and mine, with tools and with fists, and confirms or changes the berry, node-layer and respawn defaults | — (implemented 6 Dec; the owner playtests after a couple more phases) |
| 2 | **6R audit harness** (R0): tools only | `capture_overworld_audit.gd` (new) | Owner keep/rework/remove matrix | — |
| 3 | **Cavern Phase 2**: Rooms 1–4 beats, weapon cache, light foes. Room 1's gatherables follow the hand-collect rule from Job 1 | `opening_cavern*.gd`, `hud_panels.gd` | Every prompt works by button and hotkey | — (playtest A passed 6 Dec) |
| 4 | **Cavern Phase 3**: Bone-Tooth and his loot | `opening_cavern*.gd`, wildlife rig | **Owner playtest B** | — |
| 5 | **Gathering completion** (G2+G3+G4): Interact and guide split, felling and respawn visuals (the player tree's season swap, the tribe stakes and the placement block landed with Job 1), full `verify_player_gathering` | `player_controller.gd`, `gathering_rules.gd`, `awakening_guide.gd`, `seasonal_surface.gd` | Owner playtest of felling and respawn | Job 1 decisions |
| 6 | **Create Your Chieftain + voices** (C1+C3): keep both "Awaken at…" buttons, add the body choice, the profile plumbing and Voice A/B/C groups | `awakening_screen.gd`, `title_screen.gd`, `campaign_session.gd`, `game_state.gd`, `human_unit*.gd`, `variant_groups.json` | Owner approves the screen and voice groups. A female Chieftain passes the cave and combat suites | — |
| 7 | **Cavern Phase 4**: captive dialogue (in the chosen voice), hiring, command tutorial, Level 2, guide rework on top of Job 5, saves in every room | `opening_cavern*.gd`, `awakening_guide.gd`, `campaign_save.gd`, `game_state.gd` | Warm and cold loads in every room | Jobs 5 and 6 |
| 8 | **Wild Bands core** (W0+W1+W2): Peaksmen lineage (hidden from the creator), band records, 6 scattered sites in every region including small home bands, materialising and LOD, ambient schedule, wary/friendly/hostile, `wild_bands` save key, the first `verify_wild_bands` slice | `wild_bands.gd` (new), `game_data.gd`, `generations_system.gd`, `crag_born_trial.gd`, `world_generator.gd`, `world_placement.gd`, `unit_combat_ai.gd`, `npc_brain.gd`, `feral_recruitment.gd`, `campaign_save.gd`, `human_unit_serialization.gd`, `game_state.gd` | Benchmark clean with all 48 bands. Owner walks the regions, the home valley included | Job 5 (NPC-only nodes), Job 7 (day-1 wanderers and the cavern hire settled) |
| 9 | **Wild Bands life** (W3+W4): refill, relevel, rival and band takeovers, re-forming, Chronicle, full `verify_wild_bands` | `wild_bands.gd`, `game_state.gd`, `colony_simulation.gd`, `faction_controller.gd`, `world_history.gd` | 60-day soak (`verify_long_campaign`) keeps each region near 6 bands with population conserved. Owner playtest | Job 8 |
| 10 | **Uniform spike** (C0): approaches A and B, Crag-Born against Goliath, one with role gear, in play and after reload. Include a wild band member joining | `human_unit_visuals.gd`, `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `human_unit.gd` | Owner picks A or B | — |
| 11 | **Asset space reduction Steps 1–2**, about −30 MiB, before any art-heavy job | `tools/assets/space_reduction/*`, GLB re-exports | Zero visual drift (`compare_glb_import.gd`, `verify_glb_assets`) | — |
| 12 | **Peaksmen look and Wild Bands art** (W5): Peaksmen bodies and portraits, Peaksman Chieftain in the creator, gesticulate, recline, squat-forage and scan clips, band camp dressing | `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `villager_portraits.gd`, `awakening_screen.gd`, `wild_bands.gd`, `settlement_props.gd`, Blender generators, `lineages/peaksmen/`, `moves/village/` | Peaksman Chieftain passes the cave suite. Captures per region by day, evening and night. Owner approves the Peaksmen look | Jobs 6, 8 and 11 |
| 13 | **Skin, face and portraits** (C2), covering the Peaksmen bodies too | `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `villager_portraits.gd`, `unit_inspector.gd` | Owner approves the look | Job 10 choice, Job 12 |
| 14 | **Cavern Phase 5**: art and dressing | cavern layout and dressing, GLBs | Captures in both views | Job 11 |
| 15 | **Cavern Phase 6**: integration and sign-off | verifiers | **Owner playtest C**: New Game to the Campfire | — |
| 16 | **6R route and winter** (R1+R2) | `seasonal_surface.gd`, terrain footsteps and appearance, `regional_ambience.gd`, `world_generator.gd` | Before/after captures and frame times | Job 2 matrix |
| 17 | **6R settlement and mount sample** (R3) | `settlement_props.gd`, `wildlife_husbandry.gd`, `human_unit_visuals.gd` | Owner approves the sample | Job 2 matrix |
| 18 | **6R and gathering scale-out** (R4+G5). Include band camps in the dressing pass | dressing, saddles, node counts | Budget check and the full 6R suite list, plus `verify_wild_bands` | Job 17, plus the Job 5 playtest |
| 19 | **Battles core** (B0+B1+B2): session mode, points, random fill | `game_state.gd`, `battle_points.gd` (new), custom battle session (new) | Campaign save bytes unchanged, and the random-fill sweep passes | — |
| 20 | **Battles playable** (B3+B4): builder UI, battlefield, AI | battle UI, `arena_rules.gd` pattern, benchmark pattern | Player vs CPU and CPU vs CPU both run | — |
| 21 | **Battles results, rematch and cap benchmark** (B5+B6) | results UI, `benchmark_campaign_frames.gd` | Owner sets default and maximum caps from the numbers | — |
| 22 | **Co-op transport spike** (N0). [Localhost prototype built and verified](COOP_TRANSPORT_SPIKE.md) | scratch project | Complete the two-connection ENet test with UPnP, manual forwarding, or an overlay if needed. The owner confirms playtest connectivity. Steam app 480 is optional | Owner's second connection |
| 23 | **Player slots and commander** (N1) | `combat_command_system.gd`, `human_unit*.gd`, `campaign_save.gd`, Inspector and Roster | Solo two-slot harness passes | — |
| 24 | **Host-authority seams** (N2), including the band materialise distance and leader proximity checks, which must consider both players | `game_state.gd`, `player_controller.gd`, plus the 71 `get_faction_leader(0)` call sites | Full solo regression suite unchanged. Interiors routed per actor | — |
| 25 | **Co-op slice** (N3) on localhost, then the internet | slice scene, network layer | Owner go or no-go for full valley (N5) | Jobs 1, 22, 23 and 24 |
| 26 | **Steam relay and invites** (N6), after the owner's co-op playtest | `addons/` GodotSteam, network layer, host and join UI | The N3 tests pass over the Steam relay; owner signs off | Owner co-op playtest, and a Steamworks app ID |
| 27 | **Combat feel** (K0, then K1 after the owner's verdict): Half Sword-style hold-to-manipulate melee | `player_controller.gd`, `chieftain_combat.gd`, `player_camera_rig.gd`, `human_unit_visuals.gd`, Preferences | Owner verdict on the K0 feel, then the full combat and cave suites green after K1 | Jobs 5 and 4 (gathering and the Bone-Tooth fight land first) |

### Notes

- **Priority.** The opening and gathering go first, because the cavern is in flight and gathering shapes its guide. The creator and Wild Bands come next, then the uniform and art, then 6R, Battles and co-op.
- **Job 27 can move earlier** once Jobs 4 and 5 are in. The later it lands, the more boss and encounter tuning K1 has to redo, so the owner may want it before cavern Phase 6 sign-off.
- **Job 22's remaining internet test can run whenever a second connection is available.** Use the existing [scratch prototype](COOP_TRANSPORT_SPIKE.md).
- **Opening tickets replaced.** C4–C7 are superseded by cavern Phases 2–6, as Jobs 3, 4, 7, 14 and 15.
- **Wild Bands placement.** Job 8 comes after Job 7, so the opening's day-1 camp wanderers and cavern hire are settled before the spawner changes. It comes after Job 5, so foraging can target NPC-only nodes. If gathering slips, Job 8 can forage on the current anonymous nodes and switch over in Job 18. Materialising and LOD are part of Job 8, not a later job, because 48 bands (about 165 people) of live skinned units would break the frame budget. The Peaksmen stay out of the creator until Job 12 gives them their own bodies, so nobody founds a Caveman-looking Chieftain. Job 12's clips are small, but it waits for the Job 11 budget check.
- **Joiners from bands** keep their regional whole-body outfit until the uniform approach (Job 10) lands. After that they follow the base-clothing rule like any other joiner.
- **Rooms 1–4 and Job 1.** Rooms 1–4 use Interact gathers that count toward guide step 1. Job 1 keeps loose pickups on Interact, so the two don't conflict. Job 5 then carries the hand-collect versus swing split through the guide.
- **Who writes each shared file is already serial.** The queue order sets who writes `player_controller.gd`, `campaign_save.gd`, `game_state.gd`, `awakening_guide.gd` and the visual rig files.
