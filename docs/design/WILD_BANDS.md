# Wild Bands

> Regional untamed tribespeople: tickets W0–W5, Jobs 8, 9 and 12. Split from the V1 additions plan on 7 Dec 2026. Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> Code references name the file and symbol. They were resolved at baseline `8b9adb0` and point to the modules split out before Job 4 (7 Dec 2026).

## What exists and what's missing

### 1F. Wild Bands (regional untamed tribespeople)

**What exists:**
- **Wild tribespeople already work end to end.** They are faction `-1` units with `feral_state` `"roaming"` (`feral_recruitment.gd` `VALID_STATES`, `is_wild_feral()`). Food offers (`offer_food()`), subdue (`subdue_feral()`), captives and joining (`_complete_join()`) all work, and v5 saves them (`campaign_save.gd` `_unpack_unit()`).
- **Spawner:** `world_spawners.gd` `spawn_daily_wanderers(day)`.
  - Day 1 places 6 near camp 0 on the valley start. The Waking Hollow start skips them.
  - Each later day adds 2 in an outward ring (`world_placement.gd` `wanderer_range()`, up to 2450 m), at least 90 m from colonies.
  - The day-2+ lineage is a uniform random pick from `PLAYABLE_LINEAGES`. It ignores the region.
  - Spawning stops when `get_faction_units(-1)` reaches 24.
- **Regional looks already exist,** but they are tied to lineage, not location.
  - Faction `-1` gets a regional whole-body outfit (`human_unit_visuals.gd` `_rebuild_visual()`).
  - `outfit_kit` comes from `LINEAGE_KITS[lineage]` (`generations_system.gd` `LINEAGE_KITS`, `pick_outfit_kit()`, `initialize_profile()`). Each lineage's four kits map to one region slug (`crag_born_trial.gd` `KIT_TO_REGION_SLUG`): Stalker→Sunbough forest, Swift-Kin→Reedwater shore, Crag-Born→Earthroot highlands, Ash Walker→Splitstone canyon, Goliath→Embercrest badlands, Fen Tidal→Siltfen marsh, `CAVEMAN_KITS`→Crown peaks, `BASELINE_KITS`→Awakening valley.
  - A third of spawns also get a region-aware curated outfit from their spawn point (`generations_system.gd` `CURATED_BY_REGION`, `initialize_profile()`).
  - Region IDs come from `overhaul_world_layout.gd` `region_at`: `home`, `forest`, `shore`, `ridge`, `canyon`, `peaks`, `badlands`, `marsh`.
- **Ambient clips already exist.** `relax_activity` drives the animation (`human_unit_visuals.gd` `update_procedural_animation()`).
  - GA clips: `Relax_Chat`, `Relax_SitFire`, `Relax_Sleep`, `Relax_Eat`, `Relax_Stretch`, `Work_Harvest`, `Stealth_CrouchIdle` (`skinned_tribesman_trial.gd` `_resolve_clip()`).
  - Village clips: `emote_cheer`, `shelter_rain`, `shiver_cold` (`skinned_tribesman_trial.gd` `VILLAGE_CLIPS`).
  - `NPCBrain` already picks and pairs `RELAX_TALK/LISTEN/SIT/EAT/STRETCH` for faction units (`npc_brain.gd` `tick_needs()` `choose_relax_activity()` `run_relaxation_routine()`).
- **Proximity streaming exists for wildlife** (`wildlife_entity.gd` `REGIONAL_VISUAL_LOAD_DIST_SQ`, 210 m).

**What's missing:**
- **Behaviour is unnatural.** A roaming wild unit only circles its home point 3.85 m out at 42% speed (`unit_combat_ai.gd` `process_wild_wanderer()`). It stops and faces the leader inside 14 m. It never forages, sits, sleeps, talks or reacts to weather, and never uses `NPCBrain`.
- **No regional natives.** There is no region→lineage table, no Peaksmen lineage, and no seeded per-region band placement.
- **No group identity.** There is no `band_id`, band home, band fire or member pairing.
- **The cap counts every faction `-1` unit.** Persistent bands would fill it and stop the daily wanderers entirely.
- **Missing clips:** a standing gesticulate or point, a lounge (reclining on an elbow), a squatting forage or dig, and a scan of the horizon. `Relax_Chat` may be seated, so check it in a capture.
- **No distance LOD for human units.** Each wild unit is a full skinned `CharacterBody3D` with half-rate animation. Unlike wildlife, they never stop updating or unload their rig when far away.

## Locked requirements and proposed defaults

| Locked (from the brief) | Proposed default (needs owner sign-off) |
|---|---|
| Wild Bands: untamed tribespeople across the regions, each region with its own people, who gesture, forage and lounge naturally. **Owner decisions (6 Dec):**<br>- The **Peaksmen** live in the peaks, have **their own look**, and can be chosen as the **Chieftain**.<br>- **6 bands in every region**, the home valley included. Some will be taken over by others.<br>- Home-valley bands are **small** and **scattered, not packed**, so they have room to grow.<br>- Most bands are wary or friendly, and **20% are hostile**.<br>- Bands **refill and relevel gradually** | **Natives:** forest→Stalker, shore→Swift-Kin, ridge→Crag-Born, canyon→Ash Walker, badlands→Goliath, marsh→Fen Tidal, peaks→Peaksmen. The home valley gets a mix of the player's lineage and the baseline kits.<br>**Peaksmen** are `Lineage.PEAKSMEN`, appended after `CAVEMAN` so saved lineage numbers don't move.<br>**Band sizes:** outer bands start at 2–5 and home bands at 2–3. All grow toward 5 as they level. 48 bands make about 165 people at the start.<br>**Spacing:** one site per sector of each region, at least 150 m apart, with 40 m around each home kept clear.<br>**Live units:** bands are records. Only bands near the player have live units.<br>**Disposition:** seeded per band, 50% wary, 30% friendly, 20% hostile. Home bands are never hostile. Hostile bands never act during the Peace Buffer, while the world is held, or within 150 m of camp 0.<br>**Takeovers and re-forming:** takeovers come from rival tribes and stronger bands. A lost band re-forms in its region after about 7 days.<br>**Recruiting:** the existing food, subdue and captive rules, held until the Waking Hollow is left |

## Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes are marked as follows:

- **S** — scripted Forward+ verifier
- **R** — rendered capture or playtest
- **N** — real network test
- **O** — owner approval

### Wild Bands

**W0 — Band records, natives, Peaksmen and placement.**
- **Native table:** a new stateless `wild_bands.gd` (preload, no `class_name`) holding the region→lineage and region→kit-pool table.
- **Peaksmen:** append `Lineage.PEAKSMEN` to `GameData.Lineage` and `PLAYABLE_LINEAGES`, with a lineage entry (name "Peaksmen", stats near Crag-Born, cold-hardy). Saved lineage numbers don't move.
  - `LINEAGE_KITS` uses `CAVEMAN_KITS`, the Crown peaks outfits.
  - W5 (Job 12) delivered the Peaksmen bodies: `LINEAGE_KEYS` now points at `peaksmen`. Before that it pointed at the `caveman` bodies.
  - It is not `is_caveman`, so it uses the wanderer AI, not the feral-caveman AI.
  - `GameData.SHOW_PEAKSMEN_IN_CREATOR` kept Peaksmen out of the creator list until W5; Job 12 turned it on. The day-2 wanderer draws already range over `PLAYABLE_LINEAGES` (`world_spawners.gd` `spawn_daily_wanderers()`). Adding an entry changes only the lineage drawn, not the number of draws, and W0 overrides it by region anyway.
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

**W4 — `verify_wild_bands.gd` (new).**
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
