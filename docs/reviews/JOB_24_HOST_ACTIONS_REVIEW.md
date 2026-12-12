# Job 24 · Local host actions and actor-specific interiors

Base `e4cc69559b2dfba3e93a96d992496b90dcbd6e55` (Job 23). Published overhaul remained at `87b6bb76cd38a30ee8bc8daab8dab072fbe1c4cd`. This is an independent solo checkpoint under the current queue. Full Forward+ regression acceptance is open.

## Changes

- GameState resolves actors by persistent slot and handles orders, Rally, interaction, attack intents and blueprint placement. The existing harvest transaction checks both the bound actor and distance in a two-slot campaign. Commands use the slot's own squad. The existing placement and combat implementations remain responsible for resolving actions.
- The host-side `RemoteInputController` binds a local slot-two character without taking the host's camera, mouse or keyboard. Movement intents expire after 250 ms. The adapter supports on-foot motion, melee strikes, guest interaction and torch, nearby placement, gathering, orders and Rally. The harness creates it directly. No transport, RPC, peer trust, replication, invite or reconnect feature is enabled. Full client UI, ranged/ride controls and client camera rendering remain future integration work.
- Interior lookup uses actor coordinates. Hollow Jaw keeps a single expedition at a time. Its entrant owns the offhand loan, traversal, torch and return. The host's camera and map stay outside during a guest expedition. Guest entry temporarily blocks saving because v5 represents a Chieftain expedition. Waking Hollow's story, cutscenes and re-entry stay with the Chieftain. The valley hold checks all present characters in a two-slot session. Simultaneous independent story play is outside this checkpoint.
- Both actors contribute to materialisation, combat detail, collision streaming, landmark effects and wildlife proximity. See [the audit](JOB_24_LEADER_AUDIT.md) for all 86 source references and the host-only decisions.

## Test boundaries

Godot 4.3 stable Linux headless, isolated app data in `scratch/j24`. Main-scene cases used fixed 60 Hz and title-based cases a 180 fps ceiling. A zero exit with no pass marker is inconclusive. Exit 124 indicates timeout. Dummy mesh nulls and resource leaks at shutdown occur in this environment. Windows runner, rendered Forward+, screenshots, GPU measurements, live networking and the two-connection test remain open.

The local guest test used real Crown Ridges terrain and units. It checked guest motion, invalid actions, order isolation, nearest-actor and band distance selection, attack cooldown, a contested pickup, legal and illegal placement, an independent torch, map focus, save refusal and Interact exit. It entered Hollow Jaw through the manager and simulated split positions for the Waking Hollow clock rule. The custom battle gate exercised the actual title entry. The first custom run 7F2n exited 1 after 162 passes because Interact omitted the refusal log. The corrected route reports the existing refusal.

## Gate ledger

| Script | Suffix | Exit | Last marker | PASS lines | Flagged |
|---|---|---:|---|---:|---:|
| arena_trials | MopY | 0 | ARENA TRIALS VERIFICATION PASSED (137 checks) | 137 | 0 |
| audio_system | f4us | 1 | AUDIO SYSTEM VERIFICATION FAILED (6 failed, 294 passed) | 294 | 6 |
| boss_mechanics | ZV5P | 1 | BOSS MECHANICS VERIFICATION FAILED (1 of 56 failed) | 55 | 1 |
| campaign_save | Dh8g | 0 | CAMPAIGN SAVE VERIFICATION PASSED (410 checks) | — | 0 |
| campaign_ui | 3BsU | 1 | CAMPAIGN UI VERIFICATION FAILED | 147 | 9 |
| campaign_ui-large | 4vwT | 1 | CAMPAIGN UI VERIFICATION FAILED | 147 | 9 |
| cave_expedition | rzCu | 1 | No marker | 160 | 1 |
| cave_persistence | EqK5 | 0 | CAVE PERSISTENCE VERIFICATION PASSED (43 checks) | 43 | 0 |
| cave_threshold | RKKz | 0 | CAVE THRESHOLD VERIFICATION PASSED (194 checks) | 194 | 0 |
| chieftain_combat | 4yfc | 0 | CHIEFTAIN COMBAT VERIFICATION PASSED (73 checks) | 73 | 0 |
| colony_upkeep | c59j | 1 | No marker | 26 | 3 |
| combat_feedback | jBse | 124 | No marker | — | 0 |
| combat_mobility | 6cVi | 0 | COMBAT MOBILITY VERIFICATION PASSED (93 checks) | 93 | 0 |
| combat_wounds | J7kd | 0 | COMBAT WOUND VERIFICATION PASSED (32 checks) | 32 | 0 |
| custom_battles | knl7 | 0 | VERIFICATION PASSED (163 checks) | 163 | 0 |
| diplomacy_leaders | ABUZ | 0 | DIPLOMACY LEADERS VERIFICATION PASSED | — | 0 |
| distant_colonies | a70P | 0 | DISTANT COLONIES VERIFICATION PASSED | 40 | 0 |
| downed_combat | 7Unp | 0 | DOWNED COMBAT VERIFICATION PASSED (30 checks) | 30 | 0 |
| equipment_system | sj0f | 1 | EQUIPMENT SYSTEM VERIFICATION FAILED (329 passed, 3 failed) | 329 | 3 |
| farming_taming | nIQi | 0 | FARMING AND TAMING VERIFICATION PASSED (118 checks) | — | 0 |
| first_person_pov | JGRH | 1 | No marker | 158 | 10 |
| fixed_placement | C9KB | 1 | No marker | 30 | 3 |
| flight | w2Xj | 1 | No marker | — | 1 |
| flight_pov | msbC | 1 | No marker | — | 1 |
| host_actions | LWtv | 0 | HOST ACTIONS VERIFICATION PASSED (24 checks, 0 failed) | 24 | 0 |
| living_tribe | iOdm | 1 | LIVING TRIBE VERIFICATION FAILED | 155 | 2 |
| living_valley | bFMW | 0 | ALL 31 LIVING VALLEY CHECKS PASSED | 31 | 0 |
| living_wilderness | PYc0 | 0 | ALL 56 LIVING WILDERNESS CHECKS PASSED | 56 | 0 |
| long_campaign | gqTT | 0 | ALL 23 LONG CAMPAIGN SOAK CHECKS PASSED | 23 | 0 |
| map_fog | fwg2 | 0 | No marker | 6 | 0 |
| mounted_units | bBBk | 1 | No marker | — | 1 |
| npc_melee | 7LEa | 0 | NPC MELEE VERIFICATION PASSED (30 checks) | 30 | 0 |
| o4b_pacing | nWdj | 124 | No marker | — | 0 |
| o4b_pressure | qkDy | 0 | O4B PRESSURE VERIFICATION PASSED | 48 | 0 |
| opening_cavern | rjOB | 1 | OPENING CAVERN VERIFICATION FAILED (10 of 258 failed) | 248 | 11 |
| opening_tutorial | 2PSc | 1 | No marker | 55 | 2 |
| overhaul_grounding | zl4B | 1 | No marker | — | 0 |
| overhaul_progression | 7qdO | 1 | No marker | 32 | 1 |
| perks_leveling | zLBo | 0 | PERKS AND LEVELING VERIFICATION PASSED | 113 | 0 |
| player_gathering | 7H2E | 0 | PLAYER GATHERING VERIFICATION PASSED (88 checks) | 88 | 0 |
| player_slots | 1veH | 0 | PLAYER SLOTS VERIFICATION PASSED (35 checks, 0 failed) | 35 | 0 |
| projectile_impacts | 1h85 | 1 | PROJECTILE IMPACT VERIFICATION FAILED (2 of 13 failed) | 11 | 2 |
| raid_types | EKEq | 1 | No marker | — | 1 |
| rival_mounts | xjRu | 0 | RIVAL MOUNTS VERIFICATION PASSED (90 checks) | 90 | 0 |
| seasonal_festivals | gjAO | 1 | No marker | — | 1 |
| shrine_encounter | UZVF | 0 | SHRINE ENCOUNTER VERIFICATION PASSED (45 checks) | 45 | 0 |
| sky_scouts | GZVt | 1 | No marker | — | 1 |
| solid_props | MypE | 0 | SOLID PROPS VERIFICATION PASSED (51 checks) | 51 | 0 |
| standing_gate | jIQw | 0 | No marker | — | 0 |
| tactical_combat | m0TN | 0 | TACTICAL COMBAT VERIFICATION PASSED (34 checks) | 34 | 0 |
| travelling_groups | W1zD | 0 | TRAVELLING GROUPS VERIFICATION PASSED | 59 | 0 |
| warband_rally | Ayr2 | 124 | No marker | 7 | 0 |
| wild_bands | WyOa | 0 | WILD BANDS VERIFICATION PASSED (87 checks) | 87 | 0 |
| world_economy | pdZM | 0 | WORLD ECONOMY VERIFICATION PASSED | 57 | 0 |
| world_prompts | pdmY | 0 | WORLD PROMPTS VERIFICATION PASSED (63 checks) | — | 0 |
| world_systems | L93u | 1 | No marker | — | 1 |

Flagged counts include FAIL, SCRIPT ERROR, Parse Error and Failed to load script. PASS lines are only a secondary count. Use the marker for suites that print totals. The Linux staged budget checks whitespace, text sizes and unchanged assets. No geometry changed. The historic overhaul-o0 reference was unavailable.

## Exception details

- **audio_system** — FAIL Stronger airflow raises the looping wind volume and pitch / FAIL Flight wind fades before it stops / FAIL The pooled TITLE track plays at startup / FAIL Campaign launch crossfades from title ambience (more in the local log)
- **boss_mechanics** — FAIL Bone-Tooth's encounter shows his phase and active tell on the boss HUD
- **campaign_ui** — FAIL guide keeps its compact height / FAIL LMB places the first Campfire and advances guide / FAIL Crafting tab updates when captives return to zero / FAIL Escape closes UnitInspector without pausing (more in the local log)
- **campaign_ui-large** — FAIL guide keeps its compact height / FAIL LMB places the first Campfire and advances guide / FAIL Crafting tab updates when captives return to zero / FAIL Escape closes UnitInspector without pausing (more in the local log)
- **cave_expedition** — FAIL First-person exit removes the torch and restores the parked shield
- **colony_upkeep** — FAIL Housing alone leaves an unarmed Forager at work / FAIL Creating a Spearman consumes one stockpiled spear / FAIL H mobilises a Shaman with a work kit and no stockpile withdrawal
- **combat_feedback** — No usable pass marker
- **equipment_system** — FAIL Stagger cancels the Chieftain's dash and viewmodel action and blocks new attacks / FAIL Stagger remains active before 0.4 seconds / FAIL The Chieftain is staggered immediately before the save
- **first_person_pov** — FAIL J enables third-person combat look, reticle and direct relative motion / FAIL First-person look responds to mouse motion with no button held / FAIL Closing Build restores the reticle and POV button immediately / FAIL Closing Colony restores the reticle and POV button immediately (more in the local log)
- **fixed_placement** — FAIL Harvest and build the second hut and Storage Mound / FAIL The combat-first chieftain adds both huts and storage / FAIL The Day 1 combat-first settlement unlocks fields and feeds every villager at midnight
- **flight** — FAIL Isolated campaign data and Forward+
- **flight_pov** — FAIL Isolated campaign data and Forward+
- **living_tribe** — FAIL The Chieftain's live portrait renders at 128 px and replaces the stock one / FAIL The live portrait shows the Chieftain's head against the studio backdrop
- **map_fog** — No usable pass marker
- **mounted_units** — FAIL Isolated campaign data and Forward+
- **o4b_pacing** — No usable pass marker
- **opening_cavern** — FAIL Brok's voiced plea plays through the unit voice pool / FAIL Clicking Leave them for the velociraptors closes the dialogue / FAIL Holding the bundle's Food, Join me is enabled / FAIL Join me spends 3 Food and recruits Brok via hotkey (more in the local log)
- **opening_tutorial** — FAIL Guide panel visible with compact height / FAIL Shaman's Healing Shack built at Level 1
- **overhaul_grounding** — Crown Ridges grounding requires baked tiles and Forward+.
- **overhaul_progression** — FAIL Harvest and build the second hut and Storage Mound
- **projectile_impacts** — FAIL Live Slateback shots resolve body, head and legs (21.90, 21.90, 0.00 HP) / FAIL Living wildlife keeps projectile impacts on rig attachments
- **raid_types** — FAIL Isolated campaign data and Forward+
- **seasonal_festivals** — FAIL Isolated Forward+ campaign
- **sky_scouts** — FAIL Isolated campaign data and Forward+
- **standing_gate** — No usable pass marker
- **warband_rally** — No usable pass marker
- **world_systems** — FAIL Isolated campaign data and Forward+

## Comparisons

All comparisons used isolated directories. These are observations on Linux. They do not mark the Windows gate complete.

- A clean archive of Job 23 reproduced both opening tutorial assertions (TQSK, exit 1, 55 passes), Bone-Tooth's HUD failure (suP3, exit 1, 55/56) and both projectile failures (M2qQ, exit 1, 11/13). Chieftain combat initially failed two checks here (Hyww, exit 1, 70 passes) then passed 73 checks on both versions (7i1z and 4yfc, exit 0). The intermittent failures are unexplained.
- Overhaul progression changes with the independently randomised placement seed. First runs here failed three checks in E1rg and two in g8Xw. Job 23 passed 37 on HIur. A scratch copy of the verifier with just the placement generator seeded to 17394 failed the same three settlement checks on both Job 23 (CQZk) and Job 24 (C9KB). The ledger lists that diagnostic separately as fixed_placement. The unchanged verifier's last run still failed the second hut and storage check.
- Job 20 reproduced all three colony-upkeep failures (AkIb, exit 1, 26 passes) and six audio failures (rRIj, exit 1, 294 passes). The first Job 24 audio run Ra4u exited 1 with 293 passes and also missed the combat music transition. No audio or gear changes were made to address those results.
- The earlier Job 20 and Job 21 reports cover the recurrent campaign UI, Brok recruitment and subsequent Nil access, stagger, first-person shield and portrait issues. Stock Rally, map and combat-feedback checks wait for rendered frames. The first standing-gate attempt gtcl exited 1 because it lacked an output directory. The rerun supplied a scratch directory.
- Full co-op remains gated on N0 with a second internet connection, followed by N3. This branch includes no network slice or Steam integration. No changes to combat feel or Job 18.
