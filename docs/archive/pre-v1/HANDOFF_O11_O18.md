# Christ Fallow engineering handoff

## Resume development

**O0–O18 and Post-O16 Tracks A, B, C, and D are complete on local `overhaul`, including Crown Ridges, O11 Mounted Units (`20cf8d1`), O12 Integration & Release (`O12-rc1`), O17 Opening & Feral Recruitment (`4518743`), O18 Tactical Combat (`6af7608`, `O18-rc1`), O14–O16 (`f37e0f1`, `4736b88`, `cc3619a`), Track A (`60f8135`, `ee7f4fe`, `7b4c932`), Track B (`ad0ed8d`), Track C (`bd547ff`, `7cce191`, `f6f8644`), and Track D (`4946f9a`, `bff4682`, packaged as `TrackD-rc1`).** The owner approved Crown Ridges at G2, the GV preview, O10 Candidate B (“Waymarks and Weather”) at G3, O11 GA/GB assets and Q6A on 1 December 2026, and all 8 regions / 256 regional assets, Track B portraits/animations/gear/audio, and Track D Elder Shamans & Seasonal Festivals on 2 December 2026.

[Living Tribe (O14)](LIVING_TRIBE.md) · [Living Valley (O15–O16)](LIVING_VALLEY.md) · [Opening Overhaul (O17)](OPENING_OVERHAUL.md) · [Combat Overhaul (O18)](COMBAT_OVERHAUL.md) · [Overhaul plan](OVERHAUL_PLAN.md) · [Agent guide](../../../AGENTS.md) · [Performance](../../PERFORMANCE.md)

### Next actions

1. **Check the checkout.**
   - Run `git status --short --branch`. `git merge-base --is-ancestor overhaul-o0 overhaul` should exit `0`.
   - In a fresh clone, install the pre-commit hook with `.\tools\install_git_hooks.ps1`, and run `& $godot --headless --editor --path . --import` before any Forward+ run.
2. **O14–O16 & `O16-rc1` are complete (`f37e0f1`, `4736b88`, `cc3619a`).**
   - **O14 — The Living Tribe (`f37e0f1`):** Added `daily_cycle.gd`, `daily_report.gd`, `activity_registry.gd`, `housing_system.gd`, `social_system.gd`, and `npc_brain.gd` with 6-band daily schedule, 02:00 exhaustion gates, physical `[E]` sleep rollover, provenance-tagged daily accounting, TTL activity leases, explicit Sleeping Hut bed slots, sparse relationships with bereavement, deterministic traits, dynamic needs, occupational work & relaxation poses on `SkinnedTribesmanTrial`, and `UnitInspector` readouts. Verified 8/8 suites (`o14-living_tribe-r4` 38/38 + 7 regressions & settlement benchmark).
   - **O15 — The Living Valley (`4736b88`):** Added `faction_registry.gd`, `settlement_registry.gd`, `vassalage_rules.gd`, `migration_system.gd`, and `world_history.gd` with monotonic dynamic faction IDs (`>= 7`), `DISBAND` conquest with selective survivor recruitment & persistent neutral ruins, production-based 5%–50% vassal tribute, 0–100 loyalty & telegraphed Wars of Independence, nomadic ruin resettlement, and Endless Civilization continuation (`victory_achieved_once`). Verified 7/7 suites (`o15-living_valley-r4` 29/29 + 6 regressions).
   - **O16 — The Living Wilderness (`cc3619a`):** Added `wildlife_ecology.gd` with `Ctrl` stealth crouch (`0.58×` speed, `-0.42 m` FP eye dip, `STALK_CROUCH` pose, `0.42×` detection radius + foliage cover + `1.35×` ambush strike), skittish Deer spook/bolt vs stalking, automatic NPC Hunter stalking, passive retaliatory-only grazers (`BOAR`, `SLATEBACK_BOAR`, `MAMMOTH`, `TRICERATOPS`) with `GRAZE`/`REST` poses, stealth-reduced predator detection, and 4-season herd migration & Fish Weir seasonal yield variation. Verified 8/8 suites (`o16-living_wilderness-r3` 17/17 + 7 regressions).
   - **Windows x64 Release Candidate (`O16-rc1`):** Exported from `cc3619a` to `Desktop/christ-fallow-releases/O16-rc1/` and `ChristFallow-windows-x64-O16-rc1.zip` (`48,718,745` B, SHA-256 `1536cd52624c4c7ec27dea2757a079c56db42a2e6671195aba688c272f02975f`; `ChristFallow.pck` `22,952,464` B, 757 files, 0 leaks); passed 3/3 Forward+ Vulkan smoke tests (`EXIT=0`, `0` stderr lines).
3. **Post-O16 Tracks A, B & C are complete (`60f8135`, `ee7f4fe`, `7b4c932`, `ad0ed8d`, `bd547ff`):**
   - **Track A1 (`60f8135` — O14F Generations & Households):** 4-day seasonal aging (`+1 year/season`), Child → Adult (16) → Elder (50, mentorship XP aura + `can_become_shaman()` hook for planned late-game Shaman phase, zero old-age death), individual villager Level/XP, partner bonding, parent-linked births, and `Colony → Households` directory + Profile Cards.
   - **Track A2 (`ee7f4fe` — O16 Weather, Hazards & Rare Alphas):** Seeded random Clear/Overcast/Rain/Storm weather (`WeatherSystem`, Day 1 always Clear), `GPUParticles3D` camera-following rain + sky tint + looping `rain_ambience.ogg`, rain crop (`+18%`) and stealth (`-15%` detection) bonuses, ember/bog hazards, and Rare Regional Alphas.
   - **Track A3 (`7b4c932` — O18 Stone Age Slingers):** `WarriorClass.SLINGER` (default key `8`), `RAWHIDE_SLING` weapon (`DamageType.BLUNT`, `SLING_STONE` projectile with stun bonus), crafting recipe, and stockpile support.
   - **Track B (`ad0ed8d` — Promoted 3D Assets, Portraits, Animations & Audio):** Promoted and wired 96 Blender 128×128 headshot portraits (`assets/ui/portraits/`), 24 authored 17-bone `GA-L`/`GA-C` clips (`ga_living_and_combat_clips.glb`), 5 Slinger gear/projectile GLBs (`sling_fiber`/`sling_rawhide`/`sling_bone`/`sling_pouch`/`sling_stone`), 6 Stone Age OGG audio files (`rain_ambience` + 5 combat SFX), 96 regional tribespeople outfits (8 regions × 12), and all 160 regional wildlife species (`regional_wildlife_catalog.gd`, 8 regions × 20, with 210 m proximity visual streaming keeping Vulkan allocation counts lean and 0/180 benchmark frames over 16.7 ms). `assets/` total `149.33 MB` (`< 200 MB` budget).
   - **Track C1 (`bd547ff` — UI Modals, HUD Pills, Chronicle & Custom Keybinds):** Morning Daily Tribal Report modal with fog-gated Valley News & auto-show toggle, interactive Selective Survivor Recruitment modal on `DISBAND` (with 128×128 portraits, traits, max 3 selectable), compact HUD Status Pills (Season/Weather, Exhaustion/Sleep, Stealth Crouch), `Colony → Chronicle` filterable `WorldHistory` ledger, and **Settings → Controls** interactive custom keybindings with conflict-swap & Reset Defaults persisted in `Preferences`.
   - **Track C2 (`7cce191`, `f6f8644` — Long-Horizon Soak, Zero Asset Drift & Modal Polish):** Added `verify_long_campaign.gd` (60-day / 15-season soak: **17/17 PASS**, Day-61 v5 save/load verified), fixed O9 Watchtower `ArrowOrigin*` height handling in `building_entity.gd`, cleared pre-existing `verify_glb_assets.gd` and `verify_valley_assets.gd` drift to **0 errors / EXIT=0**, and fixed nested `ScrollContainer` height collapse in `campaign_overlays.gd` (`_build_daily_report_modal`, `_build_recruit_modal`) plus unselected Households name contrast (`Look.BONE`) in `colony_drawer_households.gd`.
   - **Track D (`4946f9a`, `bff4682` — Late-Game Elder Shamans & Seasonal Festivals):** Added `festival_system.gd`, `festival_dressing.gd`, `festival_cutscene.gd`, `verify_seasonal_festivals.gd` (**100/100 checks PASS**), `shaman_staff.glb`, 4 modular festival prop GLBs (`shared`, `bones`, `harvest`, `winter`), and 5 OGG cues (`assets/` total `151.25 MB` / `200 MB` cap). Supports consecrating one Elder Shaman at Tribe Level 7 + 60 Faith + completed Sacred Totem (with hearth/combat blessing aura and role-change office release), three annual dawn-to-dawn Stardew Valley-style holidays (*Gathering of the Bones* Spring Day 4, *Harvest Festival* Autumn Day 4, *Winter Mass* Winter Day 4) with all-day leisure + raid defense override, optional Bone Ledger ceremony cutscene (`E` at hearth or HUD `Begin Ceremony`, skippable via `Esc`/`Space`), Chronicle logging, and additive Save v5 persistence.
   - **Windows x64 Release Candidate (`TrackD-rc1`):** Exported from `bff4682` to `Desktop/christ-fallow-releases/TrackD-rc1/` and `ChristFallow-windows-x64-TrackD-rc1.zip` (`75,851,115` B, SHA-256 `6c1fc8cbdb9a644a3263904a2f60d3a1a46552ebf4a546dbfbf1a292c05784d8`; `ChristFallow.exe` SHA-256 `15d0a3fc90cbecc16313016211683aa40a2028a15af78cd41fdbc9e81f1d7765`; `ChristFallow.pck` `51,242,560` B, SHA-256 `d6b2cad22ac07169cfd21b52656554ae933c08a585c21a96b55140981d4a41c8`, `1,524` runtime files, `0` leaks, all 96 portraits / 96 regional outfits / 160 regional wildlife / Track D Shaman & festival GLBs + OGGs verified). Passed 3/3 Forward+ Vulkan smoke tests against the extracted ZIP (`Title launch` exit `0`, `New Game + Track A–D + Modals + F9/F10` **19/19 PASS**, `Cold Restart → Continue` **4/4 PASS**).
3. **O17 (Opening & Feral Recruitment Overhaul) is complete (`4518743`).**
   - Solo-first 5-step `AwakeningGuide` (3 manual harvests -> Campfire -> Sleeping Hut + Level 1 `SHAMAN_SHACK` -> Level 2 -> roaming feral discovery -> role/combat/order handover), non-fleeing & non-auto-joining roaming ferals, Path A (`[E]` Food Offering with escalating `%` join chance & cooldown) and Path B (Hostile -> Subdue -> Carry to Healing Shack -> Heal -> RimWorld-style Captive Resistance loop via `[E]` feeding & midnight rations -> Join, plus Manual Release & Shack Destruction edge handling), `v5` save round-trip & malformed-save refusals.
   - Verified 10/10 Forward+ Vulkan suites (`o17-opening_tutorial-r5` 87 checks, `o17-campaign_save-r4` 327 checks, `o17-campaign_ui-r3` 90% & 110%, `o17-perks_leveling-r2`, `o17-overhaul_progression-r3`, `o17-audio_system-r2` 93 checks, `o17-world_systems-r2` 272 checks, `o17-colony_upkeep-r2`, and guided pacing through Day 4 with 0 errors).
4. **O18 (Tactical Combat Overhaul) is complete.**
   - Added [`tactical_combat.gd`](../../../scripts/entities/tactical_combat.gd) with 25 m fidelity radius: active class/rank-weighted blocking & posture drain with Guard Break stun, parry counter-stun, radial engagement slots (O(1) slot indexing, zero-alloc), staggered 5 Hz lateral footwork/reach spacing respecting `HOLD` and Arena bounds, blunt/heavy/head stun chances with `4.5 s` anti-stunlock immunity, and ranged firing-lane sidestepping, cover-biased diagonal skirmishing, and `0.28 s` legible draw telegraphs.
   - Verified 9/9 combat suites (`o18-tactical_combat-r3` 24 checks, `o18-npc_melee-r2` 30, `o18-chieftain_combat-r2` 35, `o18-downed_combat` 30, `o18-combat_feedback` 33, `o18-combat_wounds-r3` 32, `o18-projectile_impacts` 13, `o18-arena_trials` 135, `o18-mounted_units` 140) plus matched realtime `battle-30` foot (`20.14 ms`, tick `8.57 ms`, GPU `9.87 ms`, `SIM 1.004`) and mounted (`33.32 ms`, tick `10.01 ms`, GPU `11.49 ms`, `SIM 1.001`) benchmarks.
5. **O12 Integration and Release (`fc2a932`, `92b0253`, `dc30c91`) & `O12-rc1` remain verified.** See [O12 Integration and Release](#o12-integration-and-release) below.

## O12 Integration and Release

Completed on 1 December 2026 on local `overhaul`:

- **Regression fix caught by O12 sweep (`fc2a932`).** `o12-travelling_groups` uncovered a narrow tick window introduced by `38864b3` where ineligible mounted Faction 4 raiders could be serialized before `GroundRiding.maintain()` ran. Reverted the 16-tick `eligible()` throttle in [`ground_riding.gd`](../../../scripts/entities/ground_riding.gd) and moved `GroundRiding.maintain(self)` above the 30 Hz cadence return in [`human_unit.gd`](../../../scripts/entities/human_unit.gd); `o12-travelling_groups-fix2` passed cleanly (`exit=0`, `0` fails).
- **Export preset hygiene fix (`92b0253`).** Excluded local scratch/capture directories (`captures/*,tmp/*,notebooklm_export/*,.claude/*`) in [`export_presets.cfg`](../../../export_presets.cfg), reducing `ChristFallow.pck` from `228.5 MB` (3,989 files) to **`22.8 MB` (729 clean runtime files)** and the release ZIP from `250.5 MB` to **`48.6 MB`**.
- **Full 1600×900 Forward+ Vulkan sweep — 42/42 suites PASS (exit `0`, zero `FAIL`, `SCRIPT ERROR`, or `Parse Error`):**
  - O11 post-promotion + core (`o11-ga*`): `world_systems` (272), `mounted_units` (140), `flight_pov` (89), `flight` (169), `sky_scouts` (157), `rival_mounts` (90), `farming_taming`, `campaign_save` (314).
  - UI, POV, economy & diplomacy (`o12-*`): `campaign_ui` (90%), `campaign_ui-large` (110%), `opening_tutorial`, `map_fog` (123), `warband_rally` (50), `first_person_pov`, `first_person_pov-skinned` (`--skinned-tribesman-trial`), `perks_leveling`, `colony_upkeep`, `diplomacy_leaders`, `equipment_system` (221), `audio_system` (93), `world_economy`.
  - Combat, rigs & landmarks (`o12-*`): `arena_trials-r2` (135; passed on rerun after one occurrence of the known intermittent ring-crossing check), `npc_melee` (30), `chieftain_combat` (35), `downed_combat` (30), `combat_feedback` (33), `combat_wounds` (32), `projectile_impacts` (13), `skinned_lineages`, `role_kits`, `crag_born`, `river_fish_weir` (34), `o10_crossings` (50), `o9_building_styles` (58 checks / 864 kit-region combos), `wildcard_promotions` (54).
  - Simulation, pacing & navigation (`o12-*`): `o4b_pressure`, `o4b_reload_navigation`, `overhaul_grounding`, `overhaul_navigation`, `overhaul_progression`, `distance_rings`, `distant_colonies`, `travelling_groups-fix2`.
- **RC2 five default-settings 1600×900 Vulkan checks — 5/5 PASS with zero `VK_ERROR_TOO_MANY_OBJECTS` / `Can't create buffer`:** `o12-arena_trials-r2`, `o12-first_person_pov`, `o12-perks_leveling`, `o12-campaign_ui-large`, and `o12-first_person_pov-skinned` all passed at default Forward+ Vulkan settings on AMD Radeon Graphics (`stderr.log` contained only fresh-`APPDATA` `_save_to_cache` lines, `0` buffer/object errors).
- **Multi-resolution UI & POV sweep — 10/10 PASS (exit `0`, zero fails):**
  - `1280×720` (`o12-720-*`): `campaign_ui` (90%), `campaign_ui-large` (110%), `map_fog` (123), `first_person_pov`, `flight_pov` (89 at 110%).
  - `1920×810` (`o12-1920x810-*`): `campaign_ui` (90%), `campaign_ui-large` (110%), `map_fog` (123), `first_person_pov`, `flight_pov` (89 at 110%).
- **Matched realtime benchmarks — 6/6 PASS (`o12-bench-*`).** Zero travel hitches > 50 ms across foot (`11.07 / 16.13 / 31.05 ms`), gallop (`10.98 / 15.12 / 27.99 ms`), and first-person Azhdarchid flight (`11.90 / 15.75 / 29.36 ms`); mounted battle with real skinned regional Triceratops GLBs measured `29.68 / 36.64 / 49.52 ms` (zero frames > 50 ms). [Full O12 benchmark table](../../PERFORMANCE.md#o12-release-verification-benchmarks)
- **Windows x64 Release Candidate (`O12-rc1`) — Exported, manifest-verified, and smoke-tested:**
  - Source commit: `92b0253c276c483541e07422019cb5c37c9641c6` (rebuilt with the verified RC2 Godot `4.3-stable` MinGW GCC 13.2.0 `lto=none` release template, `ChristFallow.exe` SHA-256 `15d0a3fc90cbecc16313016211683aa40a2028a15af78cd41fdbc9e81f1d7765`).
  - Archive: `Desktop/christ-fallow-releases/ChristFallow-windows-x64-O12-rc1.zip` (`48,588,325` bytes, SHA-256 `d3a3d29bfa4c49a7bbb515bde85f22713691a811761fd93938c0d226478ddc4e`); unpacked folder `Desktop/christ-fallow-releases/O12-rc1/`.
  - `ChristFallow.pck`: `22,818,016` bytes, 729 runtime files (`SHA-256 92379904f3631a81807e1a1853aa1c81a8c161f48a59932a7f3845db531a1c95`), verified to include `crown_ridges.tres`, `variant_groups.json`, all 3 regional Triceratops GLBs, `azhdarchid.glb`, `teratorn.glb`, and `building_sky_roost_o9_stages.glb`.
  - **Packaged smoke tests (from extracted ZIP outside repo, isolated short `APPDATA`, Forward+ Vulkan at 1280×720):**
    1. Unmodified title launch (`--quit-after 180`): exit `0`, **`0` stderr lines**.
    2. Packaged `new-game` flow (Start → New Game → Fen-Tidal → Crown Ridges bake → all 6 O11 GLBs loaded from PCK → wanderer recruited → F9 save → F10 quick-load → Pause → Return to Title): exit `0`, **`0` stderr lines**.
    3. Packaged `continue` flow after restart (Start → Continue → restores Fen-Tidal leader, tribe size 2, explored fog): exit `0`, **`0` stderr lines**.

## O11 Step 12 checks

[`benchmark_campaign_frames.gd`](../../../scripts/tools/benchmark_campaign_frames.gd) gains `--mounted` for `battle-30` and `--travel-mode=foot|gallop|flight` with `--travel-pov=third|first`. The mounted battle builds the large route layer first and refuses to sample unless at least eight riders per side are in the saddle. The travel case stops if the chieftain leaves the saddle, the air or the chosen view. [Commands and measurements](../../PERFORMANCE.md#o11-step-12-mounted-battles-and-travel)

### O11 gate closure

All O11 owner gates closed on 1 December 2026:

- **Battle (Q6A) — Accepted exception (`38864b3`).** Mounted 30v30 battle dropped from `33.0 / 57.5 ms` (`q6a-base-m1`) to **`26.0–26.8 / 36.9–37.4 ms`** (`q6a-opt5-m1..m2`, tick `8.94–9.04 ms`, GPU `10.2–10.3 ms`, draws `2,044–2,066`, `SIM RATE 1.005–1.008`), against the matched foot control at `17.6 ms` (`q6a-opt3-foot`). The owner accepted `26.0–26.8 ms` as an O11 exception alongside W30 settlement and foot battle; 8/8 regression suites passed (`q6a-opt5-reg-*`, `q6a-opt3-reg-*`). [Measurements](../../PERFORMANCE.md#o11-step-12-mounted-battles-and-travel)
- **World — Passed.** Gallop and flight travel pass in first and third person with 0 hitches > 50 ms.
- **Pacing — Day 10 verified (`o11-pacing-d1..d4`, exit `0`).** Resumable guided pacing through Day 10 (`clock=11@00.00`, `reason=configured day reached`, zero errors) measured `level_2` at `1@09.63`, `armed_6` at `2@08.16`, `level_5` at `6@09.71`, Animal Pen built Day 6, wildlife tamed Day 8, and Player Level 7 (`xp=1479`, `pop=47`, `food=3,054`) at Day 10 end (`first_ride` missed target day as informational telemetry); Day 10 rival snapshot recorded (F1 Lv 2, F2 Lv 3, F3 Lv 9, F4 Lv 2). Full 53-day Level 14 soak deferred to O12 / overnight run.
- **GA & GB assets — Owner-approved, promoted, wired and verified.** Generated via Blender 4.5 LTS (`tools/assets/overhaul/gen_o11_mounts_and_roost.py`, verified by `compose_o11_review_sheets.py`):
  - **Overhauled Triceratops (all 3 regional palettes approved):** `triceratops_ochrefrill.glb` (`home`/`forest`/`shore`/`marsh`/default), `triceratops_redshield.glb` (`badlands`/`canyon`), `triceratops_ironfrill.glb` (`ridge`/`peaks`) — articulated quadruped rig, 2,162 tris, 6 clips, 6 rigid HitZones, 387 KB each.
  - **Azhdarchid (`azhdarchid.glb`):** 5.6 m spread-wing soaring rig, 904 tris, 10 clips, 4 rigid HitZones, `Seat`/`FpEye`, 286 KB.
  - **Teratorn (`teratorn.glb`):** 3.9 m soaring condor rig with 5 splayed primaries, 1,112 tris, 10 clips, 4 rigid HitZones, revised head-visible FP cockpit (`TERATORN_EYE`), 303 KB.
  - **Sky Roost (`building_sky_roost_o9_stages.glb`):** 4 O9 stages, 6 strongly differentiated full-height lineage kits (`Intact+1=904`, `All4+1=2,812`, `MaxDress=356 <= 400`, `Perch_0..3`, `FX_Smoke_1`, `FX_Ember_1`, `Collider-convcolonly`, 574 KB).
  - **Post-promotion verification (all exit `0`, zero `FAIL`/`SCRIPT ERROR`/`Parse Error`/`!v.is_finite()`):** `o11-ga3-world_systems` (272 checks), `o11-ga3-mounted_units` (140 checks), `o11-ga3-flight_pov` (89 checks + live FP screenshots), `o11-ga2-flight` (169 checks), `o11-ga2-sky_scouts` (157 checks), `o11-ga-rival_mounts` (90 checks), `o11-ga-farming_taming`, and `o11-ga-campaign_save` (314 checks).
- **Reload navigation fix (`2cac190`).** Fixed pre-existing `verify_o4b_reload_navigation.gd` failure (added `can_start_leg()` and foot-layer building-obstacle `route_start()` in `overhaul_navigation.gd` + `overhaul_route_follower.gd`); passed 3 consecutive runs (`o4breload-fix-r1..r3`) plus 4 regressions.

### Step 12 runs

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s12v-mounted_units`, `s12f1` to `s12f5` (the last at 110% UI scale) | Passed 140 checks each |
| `s12v-flight`, `s12r3-flight_pov`, `s12r2-sky_scouts`, `s12v-rival_mounts` | Passed 169, 89, 157 and 90 checks |
| `s12v-skinned_lineages`, `s12v-role_kits`, `s12v-equipment_system`, `s12v-combat_wounds` | Passed |
| `s12v-npc_melee`, `s12v-chieftain_combat`, `s12v-downed_combat`, `s12v-combat_feedback`, `s12r2-projectile_impacts`, `s12v-arena_trials` | Passed |
| `s12v-distant_colonies`, `s12v-travelling_groups`, `s12v-campaign_save` | Passed, with 314 save checks |
| `s12v-campaign_ui`, `s12r3-campaign_ui-largeui`, `s12v-opening_tutorial`, `s12r3-map_fog` | Passed |
| `s12v-first_person_pov`, `s12r3-farming_taming`, `s12r3-warband_rally`, `s12r3-overhaul_grounding`, `s12r3-overhaul_navigation`, `s12r3-world_systems` | Passed |

Each run in the table exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. The `s12r2` and `s12r3` runs came before the gear warm-up, and the `s12v` runs after it. The known shader-cache and Vulkan buffer diagnostics recorded at [Step 8](#o11-step-8-checks) also appear.

Some `mounted_units` runs failed before the fixture was fixed. `s12r2-mounted_units-largeui`, `s12d1` and `s12d3` failed "A shot at the body hits the TRICERATOPS", as `s7a` and `s9r7` had, and `s12e1` failed it for both species. The tribe's own Javelineers were throwing at the target rider. `s12r3-mounted_units` failed "Shift gallops the MAMMOTH" because the mammoth stood still. That run did not record what blocked it. Wild Deer wander into the field, and the failure has not recurred since they are cleared. The fixture now freezes the Javelineers and clears the wild herd.

Not run: the full campaign-clock pacing gate, and the GA and GB reviews.

## O11 Step 11 checks

Steps 4–10 added each mounted field with its validation and restore. Step 11 checks them together in [`verify_campaign_save.gd`](../../../scripts/tools/verify_campaign_save.gd) and closes one gap: `campaign_save.gd` accepted a negative `mount_acquire_timer` in a faction or a simplified colony and now refuses it.

- **Fixture.** One campaign holds a rider in the saddle, a rider partway through drill, a wounded rider, a scout, a rider in a simplified colony and a rider in a travelling raid. A warm and a cold load restore every bond, saddle, drill, ration, stamina and wait. The livestock ledger matches before and after, and new livestock IDs follow the recorded ones.
- **Refusals.** 63 broken saves are refused. They cover pairing, eligibility, caps, the saddle, stamina, drill, scout tasks, recorded mounts, conservation, air routes and waits. Saves at the cap of four Triceratops riders and two scouts are accepted.
- **Earlier saves.** With every mounted field removed, the save loads with the default values.

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s11r1-campaign_save` | Passed 314 checks |
| `s11r2-rival_mounts`, `s11r2-sky_scouts`, `s11r2-mounted_units` | Passed 90, 157 and 140 checks |
| `s11r2-flight`, `s11r3-flight_pov` | Passed 169 and 89 checks |
| `s11r2-travelling_groups`, `s11r2-distant_colonies` | Passed |
| `s11r3-world_systems` | Passed 272 checks, with the known Vulkan buffer errors |
| `s11r3-campaign_ui`, `s11r3-campaign_ui-largeui` | Passed at 90% and 110% UI scale |
| `s11r3-opening_tutorial`, `s11r3-colony_upkeep`, `s11r3-perks_leveling`, `s11r3-farming_taming`, `s11r3-overhaul_progression` | Passed |
| `s11r3-warband_rally`, `s11r3-map_fog`, `s11r3-first_person_pov` | Passed, with 50 and 123 checks for Rally and map |

Each run exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. The known shader-cache and Vulkan buffer diagnostics recorded at [Step 8](#o11-step-8-checks) also appear.

## O11 Step 10 checks

[`rival_mounts.gd`](../../../scripts/core/rival_mounts.gd) runs one rule set for live and simplified rival colonies. [`mounted_records.gd`](../../../scripts/core/mounted_records.gd) still owns the move between a live mount and its rider's record. These are the implementation choices:

- **Acquisition.** Each planning step takes the best species the level, cap and a free warrior allow, in the order teratorn, Triceratops, Boar, Deer. The warrior with the highest rank goes first. An idle trained mount is bonded again at no cost. A new mount costs 12 Food, needs a place in a completed pen or Roost, and must leave 30 Food or two days of rations, whichever is more. It starts a 1,200 s wait, saved as `mount_acquire_timer`.
- **Breeding.** Rival pens feed their herd but do not breed. Their herds grow only through acquisition, so live and simplified colonies agree.
- **Drill.** A live rider leads the mount to the rival Barracks. A recorded rider drills in daylight with a Barracks, or with a Roost for a scout, in place of rank training. A mount pressed against a building has no route, so a mount within 12 m of its handler now walks straight to them. This also applies to the player's riders.
- **Care.** Midnight rations, the daily Food cost and the two-ration limit include recorded mounts. Simplified colonies feed a neglected mount for the pen price. Recorded mounts heal at home under C17 and refill gallop and flight stamina. A drilled ground mount is out with its rider in daylight and heals at night.
- **Power.** A drilled, fed ground rider adds 15% of the mount's maximum HP and 30% of attack. Live, simplified and travelling riders use the same formula, as do both sides of an abstract battle. Scouts add nothing.
- **Battle.** Rival riders charge through their enemies as mounted warriors do on a Charge order. A rider on foot within 40 m of the mount fetches it before marching. A casualty's mount goes home without a bond.
- **Travel.** A group moves at its slowest member's mounted speed. Drilled ground riders appear in the saddle. Scouts and their birds stay out of raids, foot scouting and tribute. A player scout in the air is not chosen as a trade porter.
- **Conquest.** Assimilation brings the herd in without bonds. Razing, or elimination by a third tribe, loses it.
- **Births.** A child's record was copied from its father's, including the mount. The copy now drops the mount, bond and drill.
- **Ledger.** `TravellingGroups.build_ledger()` also lists every livestock ID, live or recorded, and reports duplicates.
- **Parity measure.** `verify_distant_colonies` counts what buildings cost, Outposts hold and porters carry as part of a colony's income. A Level 12 colony spends most of its income within the window, and the remainder alone was too small to compare.

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s10r12-rival_mounts`, `s10r12-rival_mounts-largeui` | Passed 90 checks at 90% and 110% UI scale: gates, cost, caps, drill, charge, parity, rations, healing, births, battles, travel, raids, scouts, reloads and conquest |
| `s10r12-distant_colonies`, `s10r12-travelling_groups` | Passed, with the mounted parity pass and the livestock ledger |
| `s10r12-sky_scouts`, `s10r12-flight`, `s10r12-flight_pov` | Passed 157, 169 and 89 checks |
| `s10r12-mounted_units`, `s10r12-mounted_units-largeui` | Passed 140 checks at 90% and 110% UI scale |
| `s10r12-campaign_save` | Passed 214 checks |
| `s10r12-farming_taming`, `s10r12-farming_taming-largeui`, `s10r12-campaign_ui`, `s10r12-campaign_ui-largeui` | Passed at 90% and 110% UI scale |
| `s10r12-colony_upkeep`, `s10r12-diplomacy_leaders`, `s10r12-o4b_pressure`, `s10r12-opening_tutorial`, `s10r12-perks_leveling` | Passed |
| `s10r12-npc_melee`, `s10r13-projectile_impacts`, `s10r13-chieftain_combat`, `s10r13-downed_combat`, `s10r13-combat_feedback` | Passed 30, 13, 35, 30 and 33 checks |
| `s10r13-world_systems`, `s10r13-world_economy`, `s10r13-overhaul_progression`, `s10r13-overhaul_grounding` | Passed, `world_systems` with 272 checks |
| `s10r13-map_fog`, `s10r13-warband_rally`, `s10r13-first_person_pov`, `s10r13-equipment_system` | Passed, with 123, 50 and 221 checks for map, Rally and equipment |
| `s10r14-arena_trials` to `s10r16-arena_trials` | Passed 135 checks, three times |

Measured in `s10r11-distant_colonies`, over three game hours at Faction 2: resources differ by 7.0% and power by 0.0% between live and simplified, both without mounts and at Level 12 with four riders.

Each passing run exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. The known shader-cache and Vulkan buffer diagnostics recorded at [Step 8](#o11-step-8-checks) also appear.

`s10r13-arena_trials` failed two checks, the known intermittent ring crossing and "Sandjaw's bite hits a fighter who stays in front". The second was not seen before. The same code then passed three times in a row. Step 10 changed no Arena code, and the cause of the second failure was not found. A pacing run through Day 3 (`s10r18-o4b_pacing`) timed out on Day 3 without failures. It was not repeated, because rivals hold no mounts that early.

## O11 Step 9 checks

[`scout_autopilot.gd`](../../../scripts/entities/scout_autopilot.gd) flies a bonded scout. [`mounted_records.gd`](../../../scripts/core/mounted_records.gd) keeps a recorded rider's mount inside the rider's snapshot, and [`air_routes.gd`](../../../scripts/core/air_routes.gd) moves a travelling scout along its straight line. These are the implementation choices:

- **Duties.** Scouts drill beside their bird at the Roost for 600 s of daylight on Guard Base or Retreat, then wait on foot. They stay in their own class squad on foot and leave it while a scout is under way. Only riders of ground mounts join the Riders squad.
- **Order.** The nearest free scout goes. A busy scout is replaced only when none is free. A refusal names the first scout's drill, missed rations, injury or bird below 50% HP.
- **Flight.** Travel height settles at 40–44 m over rolling ground. The measured course stays within 4.2 m of its line and the lap takes 20.0 s. The bird comes down from travel height while it enters the lap, so the first few seconds are above 14 m.
- **Rest.** A scout lands at 20% stamina on the nearest ground that allows both landing and takeoff within 200 m, outside hostile camps. It ignores enemies in the air. On the ground it answers enemies within 12 m while it rests. A new order during a rest starts when the rest is over.
- **Distant volley.** Every 2 s of the lap within 60 m of a simplified hostile camp, each recorded Archer, Javelineer and Watchtower in reach hits once, without a miss chance. A hit lands on the bird with the small-mount share, otherwise on the rider.
- **Rivals.** Dispatch prefers a drilled scout on a healthy, fed bird and falls back to a foot scout. The route starts at the Roost. A scout who loses the bird walks home.
- **Records.** A mount is either live wildlife or inside its rider's record. The scout cap, v5 livestock IDs and bond counts include both. `air_lap` and `air_rest` are two new group fields.
- **Archer records.** `ColonyMember.recalculate_stats()` read a key that `UnitStats` never returns, so recorded Archers and Javelineers lost their ranged flag on every recalculation and trained melee ranks. It now reads `is_ranged`. The distant volley needs it.
- **Healing.** C17 applies to every tamed mount at its pen or Roost with no rider. Recorded mounts heal under the same rule from Step 10.

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s9r6-sky_scouts`, `s9r7-sky_scouts-largeui` | Passed 157 checks at 90% and 110% UI scale: gates, drill, order, course, rest, injury, healing, distant volley, rivals and reloads |
| `s9r6-flight`, `s9r6-flight_pov` | Passed 169 and 89 checks |
| `s9r8-mounted_units`, `s9r9-mounted_units`, `s9r7-mounted_units-largeui` | Passed 140 checks, twice at 90% and once at 110% UI scale |
| `s9r7-campaign_save` | Passed 214 checks |
| `s9r7-travelling_groups`, `s9r10-distant_colonies` | Passed |
| `s9r10-campaign_ui`, `s9r10-campaign_ui-largeui` | Passed at 90% and 110% UI scale |
| `s9r10-map_fog`, `s9r7-warband_rally` | Passed 123 and 50 checks |
| `s9r10-farming_taming`, `s9r10-perks_leveling`, `s9r10-first_person_pov` | Passed |
| `s9r10-world_systems` | Passed 272 checks, with Vulkan buffer errors |
| `s9r11-overhaul_navigation`, `s9r11-overhaul_grounding` | Passed |
| `s9r11-chieftain_combat`, `s9r11-downed_combat`, `s9r11-combat_feedback` | Passed 35, 30 and 33 checks |
| `s9r11-npc_melee`, `s9r11-projectile_impacts` | Passed 30 and 13 checks |
| `s9r11-equipment_system`, `s9r11-arena_trials` | Passed 221 and 135 checks |
| `s9r11-opening_tutorial`, `s9r11-colony_upkeep`, `s9r11-diplomacy_leaders`, `s9r11-o4b_pressure` | Passed |

Measured in `s9r6-sky_scouts`: the 1,510 m abstract route takes 128.0 s out and 331.8 s in all, with one rest. A Watchtower volley at 17.5 m does 10.6 damage to a circling scout.

Each passing run exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. `stderr.log` holds the known shader-cache `f.is_null()` diagnostic. `chieftain_combat` (4,802 error lines) and `world_systems` (15,042) also log the Vulkan buffer errors recorded at [Step 8](#o11-step-8-checks), in similar numbers.

`s9r7-mounted_units` failed "A shot at the body hits the TRICERATOPS" because a tribesman nearby also hit the test rider. The same code passed in `s9r8`, `s9r9` and the large-UI run, so the check is intermittent.

## O11 Step 8 checks

[`flight_controller.gd`](../../../scripts/entities/flight_controller.gd) holds one flyer's takeoff, height band, stamina, landing and flight home. It uses the owner's C13–C16 values. These are the implementation choices:

- **Takeoff.** The flyer climbs out at 45° until it reaches 12 m. Building clearance is measured to the building's centre. Takeoff is allowed inside a hostile camp.
- **Height band.** The flyer rises early for the ground 2 s ahead at any rate it needs, and never goes below 12 m. Above 50 m it comes down by itself. Climbing faster than 0.5 m/s drains stamina at the 1.5 times rate.
- **Roost.** Perches are four ground spots 6.8 m from the centre. Feeding and the bond reach 8 m. A riderless flyer waits 4 s after a dismount, rests until it has the stamina for the trip and flies to its perch.
- **Refusals in the air.** Arena entry, bond release and role changes need the rider on the ground. The pterosaur does not trample.
- **Auto-travel.** The chieftain has arrived within 20 m and then circles.
- **Reload.** A flyer saved over water, lava or a building restores on the nearest dry ground outside hostile camps. Over the middle of Lake Reedwater that is 521 m away.
- **Reach.** A Watchtower reaches 22 m and an archer 17.5 m, so both hit a flyer at 14 m. A javelineer's 11.5 m reaches only a flyer that is landing or taking off. Nothing reaches 40 m.
- **Cockpit.** The body banks and pitches about the saddle. The pterosaur stretches its neck 44° forward in the air, because the upright blockout head covered the horizon in first person.
- **Detail range.** Airborne player scouts are already left out of both `_detail_sources()` lists, as Step 9 asks.
- **Healing.** Mount HP does not regenerate yet, so a flyer below 25% HP cannot carry a rider again. The owner chose healing at the pen or Roost (C17), which Step 9 adds.

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s8r1-flight` | Passed 169 checks: Roost, taming, takeoff, height band, stamina, landings, refusals, sight, combat and airborne reload |
| `s8r1-flight_pov-screens`, `s8r1-flight_pov-largeuiscreens` | Passed 89 checks at 90% and 110% UI scale, with captures of both flyers in both views |
| `s8r2-mounted_units`, `s8r2-mounted_units-largeui` | Passed 140 checks at 90% and 110% UI scale |
| `s8r3-farming_taming`, `s8r3-perks_leveling` | Passed, with the flyers in the mount, taming and Perks rows |
| `s8r2-first_person_pov` | Passed |
| `s8r2-campaign_save` | Passed 214 checks |
| `s8r2-campaign_ui`, `s8r2-campaign_ui-largeui` | Passed at 90% and 110% UI scale |
| `s8r2-world_systems` | Passed 272 checks, with Vulkan buffer errors |
| `s8r2-map_fog`, `s8r2-warband_rally` | Passed 123 and 50 checks |
| `s8r2-equipment_system`, `s8r2-arena_trials` | Passed 221 and 135 checks |
| `s8r2-overhaul_navigation`, `s8r2-overhaul_grounding` | Passed |
| `s8r2-chieftain_combat`, `s8r2-downed_combat`, `s8r2-combat_feedback` | Passed 35, 30 and 33 checks |
| `s8r2-npc_melee`, `s8r2-projectile_impacts` | Passed 30 and 13 checks |
| `s8r2-distant_colonies`, `s8r2-travelling_groups`, `s8r2-opening_tutorial` | Passed |

`s8timed1` ran `verify_flight.gd --timed` with `-Realtime` on the AMD Radeon integrated GPU.

| Pass | Distance | Frames | p50 | p95 | p99 | Max |
| --- | --- | --- | --- | --- | --- | --- |
| Third person | 637 m | 3,196 | 14.0 ms | 18.7 ms | 19.6 ms | 31.0 ms |
| First person | 634 m | 3,683 | 12.3 ms | 16.7 ms | 17.7 ms | 25.9 ms |

Each passing run exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. `stderr.log` holds only the known shader-cache `f.is_null()` diagnostic, except in two suites. `chieftain_combat` logs 4,796 error lines, mostly Vulkan buffer errors, against 4,529 in Step 7. `world_systems` logs about 15,100, from the Vulkan buffer failure in its last cold load (`s8r2` and `s8r4`). The Step 7 commit logs 13,796 in the same place (`s7base-world_systems`, run from a copy of `4bd19e5`), so Step 8 is not the cause. Neither is diagnosed.

`s8r2-farming_taming` and `s8r2-perks_leveling` failed on assertions that the flyers were still wild-only. The suites now expect the flyer mounts, taming chances, home building and the Level 13 and 14 Perks lines. `verify_building_interactions.gd` does not exist, so `s8r2-building_interactions` is not a result.

## O11 Step 7 checks

[`mounted_combat.gd`](../../../scripts/entities/mounted_combat.gd) holds the rules and the owner's C10–C12 values. Damage and knockback gain up to 60% from the mount's speed along the strike, weighted 1.0 for stab, 0.8 for blunt and 0.6 for slash. The gain applies to chieftain swings, NPC sweeps, arrows and javelins.

- **Hits.** Animated sweeps and projectiles test the rider's posed bones and the mount's zones, and the nearer surface wins. Riders too far away for a posed rig use chest and head spheres. Attacks with no swept contact (wolf bites, punches and fallback strikes) always hit a large mount. On a small mount they choose rider or mount evenly. That even split is an implementation choice.
- **Gallop.** The chieftain holds `Shift`. NPC riders gallop on Charge. Both use the mount's saved stamina pool, shown in the dock as a Gallop bar.
- **Charge.** A run also passes through its own foot soldiers, because a stationary ally could stop a heavy mount for the whole order.
- **Mount death.** The rider is set on clear ground, loses 8% of maximum HP and is staggered for 1.5 s. The bond and drill are cleared.
- **Armour.** The C12 damage values apply before armour. The rival Crag-Born spearman in the verifier takes 2.0 from a full trample.
- **Wounds.** Painting a wound on a procedural body part failed with `surface_get_format` on a primitive mesh. `wound_visuals.gd` now handles those parts.
- **Frill.** Step 8 adds the frill resistance with the owner's C16 value.

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s7k-mounted_units`, `s7k-mounted_units-largeui` | Passed 140 checks at 90% and 110% UI scale |
| `s7j-first_person_pov` | Passed, with saddle strikes and throws from Deer, Boar and Mammoth |
| `s7n-farming_taming` | Passed |
| `s7k-npc_melee`, `s7k-projectile_impacts` | Passed 30 and 13 checks |
| `s7k-chieftain_combat` | Passed 35 checks |
| `s7k-campaign_ui`, `s7k-campaign_ui-largeui` | Passed at 90% and 110% UI scale |
| `s7k-combat_feedback`, `s7k-downed_combat` | Passed 33 and 30 checks |
| `s7l-arena_trials` | Passed 135 checks |
| `s7k-campaign_save` | Passed 214 checks |
| `s7k-overhaul_grounding` | Passed |
| `s7k-equipment_system` | Passed 221 checks |

Each passing run exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. `stderr.log` holds only the known shader-cache `f.is_null()` diagnostic, except in `chieftain_combat`. That suite logs Vulkan buffer errors (`Can't create buffer`, error -10), as it did before O11 Step 3 (`preo11-base-chieftain_combat`). The count rose from 2,379 lines to 4,529, and the cause of the rise is not diagnosed.

`s7k-farming_taming` and `s7l-farming_taming` failed on Triceratops speed, because the suite kills the previous mount under the chieftain and the fall now staggers for 1.5 s. The suite waits for the stagger. `s7k-arena_trials` failed once at "A leader capsule can cross the rotated ring between both entrances", and the rerun `s7l-arena_trials` passed on the same code. The same check failed intermittently before Step 3 (`rdk`, `rg4` and `o11m`).

## O11 Step 6 checks

`OverhaulNavigation.agent(true)` returns the large-mount route layer. The first mounted Mammoth or Triceratops starts its build on a worker thread, and those riders use foot routes until it is ready. The layer shares the heightfield and feature footprints, refuses slopes over 30°, opens water to 1.2 m, adds 1 m around registered buildings and treats a Standing-Stone Gate as one solid span. It survives a campaign teardown and is cleared with the world. Building changes update both layers. A large mount standing in a tight spot leaves over foot ground within 8 m, and never through a gate. A route to a goal the mount cannot stand on ends at the closest open point.

`OverhaulGroundMotion` applies the same slope and wade limits to the ridden body. The combat dock names a refusal, for example "Too steep for a Triceratops". Charge runs, Riders wedges, auto-travel and World Map ETAs use the rider's layer. A rider who dismounts in water too deep for a person is placed on the nearest bank.

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s6a-overhaul_navigation` | Passed, with large routes between all 10 colony pairs at 0.97–1.09 of the foot time |
| `s6c-overhaul_grounding` | Passed, with slope and wade limits on the ridden body |
| `s6a-mounted_units`, `s6d-mounted_units-largeui` | Passed 65 checks at 90% and 110% UI scale |
| `s6d-farming_taming` | Passed |
| `s6d-warband_rally` | Passed 50 checks |
| `s6d-map_fog` | Passed 123 checks |
| `s6d-campaign_ui`, `s6e-campaign_ui-largeui` | Passed at 90% and 110% UI scale |
| `s6e-standing_gate`, `s6e-phase1_nav` | Passed |
| `s6e-campaign_save` | Passed 214 checks |
| `s6e-travelling_groups`, `s6e-first_person_pov` | Passed |
| `s6e-npc_melee` | Passed 30 checks |
| `s6e-o4b_reload_navigation` | **Failed**, as it did before O11 Step 3 |

Each passing run exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. `stderr.log` holds only the known shader-cache `f.is_null()` diagnostic. `s6a-overhaul_grounding` and `s6b-overhaul_grounding` failed because the test found no steep approach. Its site search was rewritten and passed as `s6c`.

`o4b_reload_navigation` exits 1 at "All 4 groups resolved real routes and moved >= 30m mid-outbound". The player porter stays at 1.5 m of 1,580.5 m while the other three groups travel. `base6-o4b_reload_navigation` on `f71ad13` and `pre11b-o4b_reload` on `4874982` fail at the same check with the same porter position. The cause is not diagnosed.

## O11 Step 5 checks

Key `7` selects Riders on foot and on the World Map, and the squad bar and order strip list them. A bonded warrior belongs to Riders instead of their class squad. Key `1` still includes them. `7` does nothing while the order strip is open. Riders in the saddle follow in a wedge 8 m behind the chieftain. Hold and Rally use a wedge facing the order's direction, with 3.5 m spacing or twice the widest capsule radius plus 1.5 m for large mounts. A Charge runs through the target to about 12 m beyond, wheels and runs again. Hostile people do not stop a charging mount. Riders attack from the saddle with their class weapon once the mount faces the target. Turn rates come from `MOUNT_RULES`, and acceleration is 6 m/s² for NPC riders and the ridden chieftain. v5 accepts the Riders selection.

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s5d-mounted_units`, `s5b-mounted_units-largeui` | Passed 61 checks at 90% and 110% UI scale |
| `s5d-farming_taming` | Passed |
| `s5b-warband_rally` | Passed 50 checks |
| `s5b-campaign_ui`, `s5b-campaign_ui-largeui` | Passed at 90% and 110% UI scale |
| `s5b-map_fog` | Passed 123 checks |
| `s5b-first_person_pov`, `s5b-overhaul_grounding` | Passed |
| `s5b-campaign_save` | Passed 214 checks |
| `s5b-npc_melee` | Passed 30 checks |
| `s5b-equipment_system` | Passed 221 checks |
| `s5b-o5e_arena_controls` | Passed |
| `s5b-arena_trials` | Passed 135 checks |

Each listed run exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. `stderr.log` holds only the known shader-cache `f.is_null()` diagnostic. The `s5b` runs predate a whitespace fix in `mounted_steering.gd` that the `s5d` runs include. `s5b-farming_taming` failed because its mounted-movement wait was shorter than the new acceleration needs.

## O11 Step 4 checks

Colony → Fields & Herds lists each trained mount with **Assign Rider** or **Release Rider**. A bonded Spearman or Javelineer at Rank III drills for 600 simulation seconds under Guard Base or Retreat in daylight. They lead the animal from its pen to the Barracks on foot. Other orders interrupt drill and keep its progress. A drilled rider collects the mount by day and returns it to the pen from dusk. The Triceratops cap is four warrior bonds, and the chieftain can ride any unbonded mount. Role or class change, conversion, promotion and either death end the bond. A wounded or Arena warrior dismounts and keeps it. Midnight feeds people first, then mounts by livestock ID. Two missed rations stop riding until one pen feeding. Trained adults skip routine pen feeding, but a breeding pair still pays for both feeds. v5 stores `bonded_rider_id`, `bonded_mount_id` and `riding_drill`, and validation requires reciprocal, eligible, capped pairs. Rival and off-camera bonds follow the same rules from Step 10.

| Run (`%TEMP%\cfo10w30`) | Result |
| --- | --- |
| `s4a-mounted_units`, `s4a-mounted_units-largeui` | Passed 40 checks at 90% and 110% UI scale |
| `s4a-farming_taming`, `s4a-farming_taming-cropjobs` | Passed |
| `s4a-colony_upkeep` | Passed |
| `s4a-campaign_save` | Passed 214 checks |
| `s4a-campaign_ui`, `s4a-campaign_ui-largeui` | Passed at 90% and 110% UI scale |
| `s4a-arena_trials` | Passed 135 checks |
| `s4a-downed_combat` | Passed 30 checks |

Each run exited 0 with its pass marker and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. `stderr.log` holds only the known shader-cache `f.is_null()` diagnostic, 3 lines in `s4a-mounted_units-largeui`, 8 in `s4a-farming_taming-cropjobs` and 2 in `s4a-campaign_ui-largeui`.

## O11 Step 3 checks

New Crown Ridges campaigns place three Triceratops each in the Badlands and Ridge, two azhdarchids in the Crown Peaks, and two teratorns on the canyon cliffs. Each flyer has a dry approach connected to a rim road. Triceratops uses the Animal Pen and the chieftain's existing `E` interaction at Level 12. The Perks drawer lists it before the unlock. The flyer nests hold grounded wildlife until Step 8 introduces the Sky Roost. Current and older v5 saves retain their wildlife rosters. The validator assigns stable livestock IDs in save order where the ID was absent.

The runs below used Godot 4.3 Forward+ at 1600×900 on the AMD host. The runner stores each exact Godot command and its results under `%TEMP%\cfo10w30\<id>`.

```powershell
$runner = "$env:TEMP\cfo10w30\run-case.ps1"
$project = "C:\Users\Typhoon v1\Desktop\christ-fallow"
powershell -NoProfile -ExecutionPolicy Bypass -File $runner -Id o11s3-farm-final -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_farming_taming.gd
powershell -NoProfile -ExecutionPolicy Bypass -File $runner -Id o11s3-save-legacy -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_campaign_save.gd
powershell -NoProfile -ExecutionPolicy Bypass -File $runner -Id o11s3-perks90-final -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_perks_leveling.gd
powershell -NoProfile -ExecutionPolicy Bypass -Command "& `"$runner`" -Id o11s3-perks110-final -Project `"$project`" -QuitFrames 60000 -Script res://scripts/tools/verify_perks_leveling.gd -CaseArgs @('--large-ui')"
powershell -NoProfile -ExecutionPolicy Bypass -File $runner -Id o11s3-ui90 -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_campaign_ui.gd
powershell -NoProfile -ExecutionPolicy Bypass -Command "& `"$runner`" -Id o11s3-ui110-final -Project `"$project`" -QuitFrames 60000 -Script res://scripts/tools/verify_campaign_ui.gd -CaseArgs @('--large-ui')"
powershell -NoProfile -ExecutionPolicy Bypass -File $runner -Id o11s3-world-final -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_world_systems.gd
```

| Run | Exercised flow |
| --- | --- |
| `o11s3-farm-final` | Tame with `E`, feed twice, check the Tribal Level gate, ride with the correct speed and capsule, save and reload mounted, dismount and restore the HUD. |
| `o11s3-save-legacy` | Cold load current and pre-O11 wildlife rosters, assign missing IDs in order, keep IDs stable through reload, and reject malformed or duplicate livestock fields. |
| `o11s3-perks90-final`, `o11s3-perks110-final` | Open Perks using `K` and the HUD button. Check the Level 12 Triceratops line and progression through Levels 13 and 14 at both UI scales. |
| `o11s3-ui90`, `o11s3-ui110-final` | Campaign UI regression at 90% and 110% UI scale. |
| `o11s3-world-final` | Seeded herds and nest populations, complete ground routes from Awakening, dry taming spots within 4.2 m, blockout seat and projectile zones, and the established world-systems checks. |

All listed runs exited 0 with their pass markers and zero `FAIL`, `SCRIPT ERROR` or `Parse Error` lines. Campaign Save passed 214 checks and World Systems passed 272. The full World Systems run also logged Vulkan buffer allocation and uniform binding errors after repeated loads. The Perks runs logged renderer shader-cache diagnostics. Both are recorded separately in the corresponding `stderr.log` files.

## O11 merge checks

`18d9766` merges `codex/o11-mounted-units` into `overhaul` with no conflicts. The `o11m-*` runs in `%TEMP%\cfo10w30` used that build and the locked launcher. `regress.ps1` now also counts engine and GPU errors. No run logged a script error.

- **O11 checks pass.** `overhaul_progression` 37, `perks_leveling` 108, `farming_taming`, `campaign_save` 190, `o4b_pressure` 48, `colony_upkeep` 29, `equipment_system` 221 and `world_economy` 57.
- **Perks captures.** A scratch probe opened the drawer with `K` at 90% and 110% for Levels 1, 8, 12, 13 and 14. All 41 checks pass (`o11m-perkscaps`).
- **Sweep.** The other gameplay checks pass apart from the items below. `glb_assets` and `valley_assets` still fail. Rally passes its 50 checks and still logs 10,428 engine errors.
- **`opening_tutorial`, fixed.** It failed 3 of 4 merged runs. Pre-merge code failed 0 of 3 plain runs and 2 of 6 instrumented runs, and the merged code 0 of 6 instrumented. A wanderer within 4.5 m of the chieftain joins without a key press, after the check had saved its recruit count. It now counts when it checks the XP (`2848662`). Six reruns pass 94 checks (`tf1` to `tf6`).
- **`arena_trials`, intermittent.** "A leader capsule can cross the rotated ring between both entrances" failed 1 of 4 merged runs and 0 of 3 old-build runs. It also failed in `rdk` and `rg4` before O11. The cause was not investigated.
- **`campaign_ui --large-ui`, fixed in UI/UX v2 (30 November 2026).** Earlier builds failed 3 of 3 merged and 2 of 2 old because the leader's Inspector covered 61×14 px of the centered squad bar at 110% at 1600×900. Fixed alongside UI/UX v2 by moving Valley Radar to bottom-left, anchoring the slim resource/clock pill to top-right, docking the command bar to bottom-right, and deriving `UnitInspector._fit_panel_bounds()` from live HUD bounds.
- **UI/UX v2 (`Bone Ledger v2` + `War Drum Obsidian v2`, 30 November 2026).** Implemented the finalized UI/UX v2 spec on `overhaul`:
  - Pre-campaign (`Bone Ledger v2`): cropped `assets/ui/title_mammoth.png` (`688×595`) inside a `7:6` sunken mat on warm limestone `#E3D5BA` (`assets/ui/fonts/Cinzel-Variable.ttf` + `SourceSans3-Variable.ttf` with `tnum`, `create_bone_ledger()` in `scripts/ui/fallow_theme.gd`, inverted dark-soot keyboard focus in `title_screen.gd`).
  - Campaign (`War Drum Obsidian v2`): non-overlapping 3-row top HUD (`_top_bar` slim clock/pop/7 carved `assets/ui/icons/res_*.svg` chips + Stockpile & Production popover; left collapsible Whisper Objective + Awakening Guide below Row 1; centered Row 3 stack for O10 `shrine_rules.gd` Victory Ribbon, O6 Waypoint/Auto-Travel pill, Build Banner, and Raid Alert), bottom-left circular bronze-bezel `MinimapWidget` (preserving O10 MultiMesh batching and cave cache) with auto-fading 2-line Event Log above it, bottom-right dock with progressive `Warband · ... [G] ▾` disclosure pill and 6 carved `drawer_*.svg` links, and War Drum styling on in-campaign `MenuOverlay` modals (`Pause`, `Settings`, `Conquest`, `Results`).
  - **Verification (all exit `0`, `-QuitFrames 60000`, `0` fails, `0` script/parse errors):** `verify_campaign_ui.gd` at 90% (`ui2v3-cui90`, 143 checks), `110% --large-ui` (`ui2v3-cui110`, 143 checks), and `1366×768` (`ui2v2-cui1366`, 143 checks); `verify_opening_tutorial.gd` (`ui2v2-tut`, 94 checks); `verify_map_fog.gd` at 90% (`ui2v2-fog`, 123 checks) and `110% --large-ui` (`ui2v2-fog110`, 123 checks); `verify_warband_rally.gd` (`ui2v2-rally`, 50 checks); `verify_first_person_pov.gd` (`ui2v2-pov`, 148 checks); `verify_combat_feedback.gd` (`ui2v2-cf`, 33 checks); `verify_farming_taming.gd` (`ui2v2-farm`); and `verify_world_systems.gd` (`ui2v2-ws`, 134 checks). Captured screenshots visually verified across title, menu focus, Settings, Awakening, opening HUD (`90%`, `110%`, `1366×768`), Build drawer, Raid alert, Pause, and Conquest.

- **Pacing campaign, not measured past Day 2.** The guided run to Day 53 (`o11m-pace-guided`) ended at Day 2 22.26 with the player tribe wiped out. Level 2 came at Day 1 09.55 and six armed warriors at Day 2 08.42. Levels 5 to 14, the first ride and the army of 30 are unmeasured. The settlement-first and combat-first openings were not run. Its four script errors are the opening probe moving a chieftain who no longer exists.
- **The wipe-out is older than O11.** A scratch copy of the pacing script logged deaths and nearby enemies from one shared Day 2 save (`probes\day2.json`), through Day 3. The tribe was wiped out in 3 of 3 runs on `be10d62` (`pan1` to `pan3`), 3 of 3 on `a533860` (`pao1` to `pao3`) and 2 of 3 on `84a8a28` (`pab1` to `pab3`). The survivor lost 19 people. In the runs read in detail, two faction 3 units reached camp at about Day 2 17.6 and losses followed. The sample is too small to rule out that O10 made it worse. The scripted player issues no defensive orders during a raid. The O4b guided continuation (`cf-o4b-pace-guided-victoryfix-f0c24a`) reached Day 10 with 80 people, before the daily hiring limit. The cause is not known.
- **Day 2 wipe-out root causes diagnosed and fixed (30 November 2026).** Three interacting issues caused the wipe-out:
  1. `scripts/core/travelling_groups.gd` only started `raiding_engaged` (and the 45 s `RAID_MAX_DURATION_S` timer) when `_all_live_near_xz(..., 7.5 m)` passed, while `human_unit.gd` let outbound warriors stop and fight at `20 m`; ranged raiders stopped at `17.5 m` and kited away, fighting indefinitely (`173+ s` in `pan1` with `raid_elapsed == 0.0`). Outbound raids now engage when `_any_live_near_xz(..., 32.0 m)` holds (`RAID_ENGAGE_RADIUS_M := 32.0`).
  2. `scripts/entities/human_unit.gd` allowed return-leg (`leg == "back"`) raid units to keep stopping for enemies within `20 m`; returning raid warbands now march straight home once `RAID_MAX_DURATION_S` expires or a truce turns them back.
  3. `scripts/entities/unit_combat_ai.gd` kited at `eff_speed * 0.80`, making Swift-Kin Archers (`7.54 m/s`) backpedal faster (`6.03 m/s`) than Crag-Born and Goliath melee run forward (`4.76–5.57 m/s`). Ranged kite speed is now `RANGED_KITE_SPEED_MULT := 0.55` (`verify_downed_combat.gd` updated to reference the constant). In addition, `scripts/tools/verify_o4b_pacing.gd` now switches Day-2+ warriors from default `FOLLOW` to `GUARD_BASE` after tutorial completion so `_hunt()` does not pull camp defenders away, and null-guards a dead leader in `_play_day()`.
  - **Verification:** Unmodified Day 2 probe (`probes\day2.json` via `probes\pace_probe.gd`, with no `GUARD_BASE` order) survived 3 of 3 runs to Day `4@00.00` (`d2fix-p1` pop 24, `d2fix-p2` pop 32, `d2fix-p3` pop 22; exit `0`, zero script/parse errors). Full guided pacing through Day 5 (`d2fix-pace5-full`, `--through-day=5 --time-scale=32`) exited `0` at `6@00.00` with `pop=64`, `level=5`, `armed_6` at `2@09.53`, `level_5` at `5@09.21`, and zero script/parse errors (Day 6–53 remain unmeasured in this run). All six affected regression suites passed (`d2fix-tg`, `d2fix-dc` 30 checks, `d2fix-nm` 30 checks, `d2fix-pr`, `d2fix-col` `gain_diff=0.084` / `power_diff=0.000` / `pop_diff=0`, `d2fix-dip`; all exit `0`).

## 2. Verified baseline

The merge, Day 2 and UI/UX v2 records above identify the current gameplay baseline. In the post-O10 23-suite sweep, 21 gameplay suites passed. `glb_assets` and `valley_assets` have known asset-lane drift. `warband_rally` exits 0 with all 50 checks and can log Vulkan buffer allocation errors while its render loop is disabled for reload. Record those driver diagnostics separately. The older Arena entrance traversal check has failed intermittently. [Post-O10 sweep](../HANDOFF_PRE_O11.md#overhaul-sweep-after-the-o10-merge)

For the parked Windows RC2, the 1280×720 packaged smoke run passed. All eleven source audit cases have clean runs, including five at 1600×900 with 3D MSAA disabled. The five 1600×900 cases still need clean runs at the default graphics settings. [RC2 qualification](ROADMAP.md#10c-4-rc2-template-and-renderer-qualification)

## O10 W30 profiling and fixes

Merged travel passed with 11.4 ms median, 16.0 ms p95 and 42.4 ms max over 20,000 samples, with no hitch over 50 ms. Settlement medians were 29.0–31.1 ms and 30-versus-30 battle medians were 17.5–18.0 ms. The owner accepted the two frame-budget misses on 30 November 2026. [Active baseline and commands](../../PERFORMANCE.md#o10-w30-frame-budget) · [Detailed O10 comparison](../HANDOFF_PRE_O11.md#o10-w30-profiling-and-fixes)

## Verification on the current checkout

Use a unique run ID and the explicit project path. The locked runner isolates both application data variables. Require exit `0`, the explicit pass marker in `console.log`, and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines. Review `stderr.log` for script and renderer diagnostics.

```powershell
$runner = "$env:TEMP\cfo10w30\run-case.ps1"
$project = "C:\Users\Typhoon v1\Desktop\christ-fallow"
& $runner -Id o11-ui90 -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_campaign_ui.gd
& $runner -Id o11-ui110 -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_campaign_ui.gd -CaseArgs @('--large-ui')
& $runner -Id o11-pace-d3 -Project $project -QuitFrames 60000 -Script res://scripts/tools/verify_o4b_pacing.gd -CaseArgs @('--opening=guided', '--through-day=3', '--time-scale=32') -TimeoutSec 2400
```

The pacing sanity run must reach the requested day boundary and show a surviving tribe. Record day, population and level. The runner writes the revision and arguments to `command.txt` and preserves logs with `exit.txt`. [Verifier inventory](ROADMAP.md#verification-gate-commands-windows-powershell)

## Continuing on Another Device & Plan Map

### New-Device Setup (PowerShell / Bash)

1. Open or transfer the current checkout with its Git history. The public clone below starts at the last published revision. Carry the local `overhaul` history and checkpoint tags to the new machine before resuming O11.
   ```shell
   git clone https://github.com/abharrison1995-droid/christ-fallow.git
   cd christ-fallow
   ```
2. **Install Godot 4.3 console** (required) and **Blender 4.5 LTS** (optional, only needed to regenerate `.glb` assets):
   - **Windows (PowerShell):** Set `$env:GODOT_EXE` (default: `$env:LOCALAPPDATA\Godot\Godot_v4.3-stable_win64_console.exe`) and optionally `$env:BLENDER_EXE` (default: `$env:LOCALAPPDATA\Blender\blender-4.5.16-windows-x64\blender.exe`).
   - **Linux / macOS (Bash):** Export `GODOT_EXE` (e.g. `godot4` in `$PATH` on Linux, `/Applications/Godot.app/Contents/MacOS/Godot` on macOS) and optionally `BLENDER_EXE` (`blender` 4.5 LTS).
3. **Populate `.godot/` on a fresh checkout** before running Forward+ verification suites or opening the editor:
   ```powershell
   # PowerShell (from <repo-root>)
   $godot = if ($env:GODOT_EXE) { $env:GODOT_EXE } else { Join-Path $env:LOCALAPPDATA 'Godot\Godot_v4.3-stable_win64_console.exe' }
   & $godot --headless --editor --path . --import
   ```
   ```bash
   # Bash (from <repo-root>)
   "${GODOT_EXE:-godot4}" --headless --editor --path . --import
   ```
4. Launch the game from `project.godot` with `& $godot --path .` in PowerShell or `"${GODOT_EXE:-godot4}" --path .` in Bash. [Windows release plan](ROADMAP.md#slice-10c--staged-3d-assets--release-packaging)
5. **Repository hygiene:** `.gitignore` excludes `.godot/`, `captures/`, `qa_out/`, `tmp/`, `*.lnk`, and temp/cache files (`*.tmp`, `*.bak`, `*.log`, `__pycache__/`) while tracked `.import` files and `assets/` travel cleanly in Git. Keep test `APPDATA` / `CHRIST_FALLOW_QA_APPDATA` and `--out-dir` captures in OS temp directories outside `<repo-root>`.

## Historical records

- [O0–O10 handoff and review notes](../HANDOFF_PRE_O11.md) cover O0 readiness, G2, GV, O5–O10 review evidence, promotion runs and the legacy release queue.
- [Closed overhaul phases and O13](../OVERHAUL_O0_O10.md) retain phase decisions, per-step instructions and command tables.
- [Historical performance](../PERFORMANCE_PRE_O11.md) retains the O0 spikes, legacy baseline, and Phase 10B and O5 trials.

## 5. Non-Negotiable Engineering & Verification Rules

1. **Godot 4.3 strictness ([AGENTS.md](../../../AGENTS.md)):**
   - Never add `class_name` to preloaded helper modules (`SpatialIndex`, `ValleyNavigation`, `TutorialBeacon`, `AwakeningGuide`, `PerkSystem`, `ArenaRules`, `DiplomacyConquestRules`, `UnitStats`, `UnitAIRoutines`, `UnitCombatAI`, `BlessingEffects`, `HUDPanels`, etc.).
   - Never use `:=` on untyped `Dictionary`/`Array` indexing or `node.get("prop")` (`Variant`); always annotate explicit types.
   - Never call `bool(null)` — use `== true` or `!= null`.
   - Always call `container.remove_child(c)` before `c.queue_free()` when replacing container children.
2. **SpatialIndex & ValleyNavigation invariants:**
   - Every living `HumanUnit`, `WildlifeEntity`, and `BuildingEntity` registers in `setup()` and unregisters on death/rubble/`_exit_tree()`.
   - Direct test teleports (`unit.global_position = ...`) must call `GameState.spatial_index.update_unit(unit)` before immediate same-frame spatial queries.
   - Every constructed solid building registers in `valley_nav` and clears on Stage 3 rubble or `_exit_tree()`.
3. **Verification gates:**
   - Always run Godot Forward+ probes with a **fresh isolated temp directory** for `$env:APPDATA` and `$env:CHRIST_FALLOW_QA_APPDATA` (never pollute real user `APPDATA` or write temp files into the repo).
   - Never run multiple Forward+ Godot instances simultaneously on Intel UHD 620 (run sequentially to prevent GPU timeouts/flakes).
   - After modifying any `.glb` or Blender script, run `& $godot --headless --editor --path (Get-Location).Path --import` before running Forward+ checks.
   - Use the locked runner and consult the [roadmap case inventory](ROADMAP.md#verification-gate-commands-windows-powershell). Require exit `0`, explicit pass or completion markers, and zero script, parse or shader errors. Record renderer or teardown diagnostics with the applicable host, driver, and case.
4. **Documentation sync:**
   - Keep `docs/ROADMAP.md`, `docs/FUTURE.md`, `AGENTS.md`, `README.md`, `tools/assets/OVERHAUL.md`, and `tools/assets/CATALOG.md` updated in the same commit as the slice they describe, and verify `0` broken local links or `#heading` anchors.
