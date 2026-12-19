# Solo V1 roadmap (Jobs 28–36 and asset side jobs)

**Approved by the owner on 12 Dec 2026.** Job 27 K0 is committed (`3edb190`) and Job 28 is done (`31ed7a3`). The jobs, the extended Sessions 4 and 10, and a handoff note are folded into [V1_QUEUE.md](V1_QUEUE.md), [PLAYTESTS.md](PLAYTESTS.md) and [HANDOFF.md](HANDOFF.md). Session 11 came with K0. The queue is now the live status; this page keeps the full job specs, lanes and side jobs.

**Drafted 12 Dec 2026** on local `overhaul` at `88fe41f`. At the time, the working tree held the uncommitted Job 27 K0 edits (`held_melee.gd` plus changes to `player_controller.gd`, `chieftain_combat.gd`, `first_person_viewmodel.gd`, `player_combat_sweep.gd` and `human_unit.gd`).

**Evidence labels.** **[W]** = live Windows Forward+ run in the active checkout. **[L]** = Linux/cloud headless run (no GPU, no renders). **[P]** = standalone preview project outside the checkout (art agent, Linux Godot 4.3 Compatibility on llvmpipe). **[—]** = not yet run.

## 1. Where existing work stands

| Job | Status | Evidence |
|---|---|---|
| 1–17, 15a, 15b, 19 | Done; owner playtests deferred to PLAYTESTS Sessions 1–10 | Reviews in `docs/reviews/` **[W]** |
| 18 | **Done (owner confirmed).** Not reopened | `JOB_18_6R_GATHERING_REVIEW.md` **[W]** at `e222d80`/`cf840e1`/`88fe41f`: 20 of 24 Windows gates pass. The other 4 are already known exceptions: the standing-gate retry, `equipment_system` 329/332, `audio_system` javelin and guided `o4b_pacing`. Wild-bands benchmark 90/180 over 16.7 ms vs 115/180 on the clean tree |
| 20, 21 | Built and kept. **Windows sign-off still open** | Built and verified **[L]**. Job 18's closeout ran `verify_custom_battles` at both scales on Windows, 175 checks each **[W]**, at `e222d80`. The cap benchmark was run headless on the cloud only **[L]**. No rendered timings at 600/1,500/3,000 and no battle captures on the target GPU **[—]** |
| 23, 24 | Built and kept (co-op groundwork) | **[L]** only. Windows: host actions 24 passes **[W]** at `e222d80`. The player-slots run on Windows (35 passes) came from a dirty checkout, so it doesn't count |
| 22, 25, 26 | **Deferred** until after solo V1 and asset polish | Localhost prototype only |
| 27 K0 | **Partly built, uncommitted, paused** (that agent resumes at 19:50) | Held melee for fists and Stone Spear is in place: drag aim, effort-scaled damage and stamina, rock glance, a two-bone third-person arm and a first-person spear grip. It's gated behind `PlayerController.k0_enabled`. **Nothing sets that flag yet**: there is no trial scene or option, no verifier changes, no captures and no review **[—]** |
| K1, wider weapons, boss retune | Waits on your K0 verdict | — |
| Phase 7 cave redo | Not reopened | — |
| Rival human-led tribes | After co-op | — |

**Windows playtests still owed** (to add to PLAYTESTS.md once you approve):
- **Session 4, extended.** New Game → Waking Hollow → Brok → emergence → Campfire → **first valley recruit**, then F9 save, quit to the title, **Continue**, and an F10 load.
- **Session 10, extended.** Battle results → Enter for Rematch → Back to Builder. **Army-size performance**: rendered frame times at caps 600, 1,500 and 3,000 on your GPU, which then sets the cap decision.
- **Session 11.** The K0 trial (fists and Stone Spear, both views, one sparring opponent).

## 2. The ordered queue

New IDs start at **28**, so nothing collides with Jobs 1–27, 7a, 7b, 15a or 15b. The P labels are given for reference.

### Job 27 K0: finish the trial (in flight, other agent)
- **Goal:** a playable K0 trial for fists and Stone Spear, ready for Session 11.
- **Remaining:** a way to switch it on, either a `--k0` QA argument or an isolated trial scene with one sparring tribesman. Then both views, cave wall glance, the `verify_chieftain_combat`/`verify_first_person_pov`/cave/`verify_player_gathering` gates with the flag off (behaviour unchanged) and on, captures in both views, a review, and a local commit.
- **Out of scope:** K1, other weapons, mounted, NPC, boss retune.

### Job 28: Windows closeout for battles and co-op seams (no new features)
- **Goal:** turn Jobs 20, 21, 23 and 24 from Linux evidence into Windows evidence, and record the owed playtests.
- **Pilot:** one PvCPU and one CPU-vs-CPU battle at each cap on Forward+ with captures, plus a clean `verify_player_slots`.
- **Checks:**
  - `verify_custom_battles` at default and `--large-ui` with `--out-dir`.
  - `benchmark_campaign_frames --scenario=custom-600/1500/3000` with `-Realtime` (no `--fixed-step`) and full-strength rosters.
  - `verify_player_slots` and `verify_host_actions` on a clean tree.
  - Saves and UI.
  - `verify_opening_cavern` (its Linux run failed 10–12 checks around Brok, so this needs a Windows answer).
- **Out of scope:** the cap decision itself (yours, from the numbers), and any network work.
- **Files:** docs and reviews only. GPU time only, so it can run between other jobs.

### Job 29 (P8): Faith deferral, reversible
- **Goal:** Faith is gone from the active solo game: no counter, drawer, hotkey, bonuses or gates. Saves still load, and one switch brings it back.
- **What exists:**
  - A `faith` resource with save type checks.
  - `faith_drawer.gd`, and Faith in `hud_panels.gd`, `hud_controller.gd`, `preferences.gd`, `build_drawer.gd`, `command_drawer.gd` and `colony_drawer.gd`.
  - `festival_system.gd`: consecration needs 60 Faith; blessings add Faith.
  - Patron gods across about 20 runtime files: SOL_KAR +20% day damage, VALK_TOR spear knockback, `blessing_effects.gd`.
  - The Shaman and Totem descriptions that mention Faith.
- **Approach:** a `GameData.FAITH_ENABLED := false` switch.
  - Hide the UI and stop Faith income.
  - Patron god and tenet effects return neutral values.
  - Remove the Faith condition from consecration (keep its Tribe Level condition) and keep festivals that don't need Faith.
  - Keep healing, captive recovery and decorative totems.
  - Saves keep loading and writing the `faith` key and patron fields unchanged, so turning Faith back on restores everything.
- **Pilot:** a valley start with no Faith anywhere in the HUD or drawers; a pre-deferral save loads, plays a festival day and re-saves.
- **Checks:** `verify_campaign_save` (legacy loads), `verify_campaign_ui` at both scales, `verify_seasonal_festivals`, `verify_perks_leveling`, `verify_colony_upkeep`, `verify_world_economy`, `verify_living_tribe`, `verify_custom_battles`. Update any verifier that asserts Faith, behind the switch.
- **Out of scope:** deleting Faith code or data; rival AI religion (later).

### Job 30 (P1): map board and first route
- **Goal:** bring the owner's Crown Ridges map board up to the current HEAD and use it to plan the first authored route: **Waking Hollow exit → first camp → wildlife spot → raider encounter**.
- **Board (supplied by the owner, 12 Dec):** [crown_ridges_map_board.html](design/crown_ridges_map_board.html). It is a 6 × 6 km atlas of the authored layout at `87b6bb7`, north up. It has layers for regions, roads, settlements, crossings, landmarks, outposts, route markers and shrine candidates. Planning pins (Add, Rework, Remove, Investigate) show world X/Z in metres, are kept in browser storage, and export to `crown-ridges-planning-pins.json`. The Awakening Camp anchor is at X 110, Z −90.
  - **Gaps Job 30 fills first:** the board has no Waking Hollow mouth (it's placed at runtime, from `opening_cavern.gd` `mouth_position`), no Wild Band homes, no Job 18 player nodes, and nothing from after `87b6bb7`. Job 30 reads these from a seeded run, adds them as a layer, and refreshes the layout to the current HEAD.
  - **Hand-off:** you mark the route on the board and export the pins JSON. Job 30 commits it next to the board and works from it. Side job A4 waits for those coordinates.
- **Each change records:** its coordinate, and what it does for the player. For example: "ford at (x, z) lets the player see camp smoke from the cave exit", "ridge sightline frames the wildlife spot before the raider approach".
- **Note:** the cave mouth position is chosen at runtime (`opening_cavern.gd` `mouth_position`, emergence offset `(6.5, 0, 4.5)`), so the board reads it from a seeded run, not from a constant.
- **Pilot:** walk the four beats on one seed in both views. Each beat is visible from the one before, with no dead time.
- **Checks:**
  - `verify_opening_cavern`, `verify_opening_tutorial`, `verify_world_systems`, `verify_crown_ridges`, `verify_overhaul_navigation`, `verify_o10_crossings`.
  - `verify_wild_bands`, because band homes must stay clear.
  - `verify_player_gathering`, because the Job 18 nodes must hold.
  - Before and after `capture_overworld_audit --stations-file` frames.
- **Out of scope:** other regions, new art (that's Job 33), AI behaviour.
- **Files it owns:** `world_sites.gd`, `world_generator.gd`, `world_spawners.gd` (the raider placement), `valley_layout`.

### Job 31 (P2): first-person hands, arms and weapons

**31A · 19 Dec 2026 · [First-person arms and recovery](reviews/JOB_31A_REVIEW.md) is approved.** This includes the hand and fist shapes, club, cleaver and knife swings, and palms-down spear sweeps and thrusts. The on-foot pilot uses procedural arm geometry and the creator rig's skin and clothing palette. Weapon model replacement, the Weapon Bench and helmet art remain separate. A10 is still outstanding.

- **Goal:** fists, Stone Spear and shield read correctly in first person: matched grips, contact that lines up with the visible hit, no clipping into cave walls, and matching third-person poses.
- **Now (parallel, standalone):** the art agent prototypes hand, forearm, spear and shield meshes and grip sockets in a preview project **[P]**. No repo edits.
- **K1f review follow-up (18 Dec).** Integrate the new arms and grips with held physical melee in `first_person_viewmodel.gd` and the third-person rig.
  - On release, ease each arm and its weapon from the last visible pose back to rest. End hit detection immediately. Keep the other hand under live control and allow a new input to interrupt recovery. Check single and two-handed swings, thrusts and wall stops at normal speed and in slow motion.
  - Give the arms a slightly fuller silhouette with a natural taper from elbow to wrist and a continuous hand grip. Match the individual Chieftain's body proportions, skin tone and visible attire from Create Your Chieftain. Compare contrasting creator builds in first and third person, including after reload.
- **Pilot:** a wall-facing strike in the Waking Hollow and an open-field spar, in both views.
- **Checks:** `verify_first_person_pov`, `verify_chieftain_combat`, `verify_combat_mobility`, the cave set, `verify_glb_assets --require-gameplay-rig`, and grip captures in both views beside an adult tribesman.
- **Out of scope:** bow, javelin, torch (beyond keeping the Hand.L loan), and mounted weapons.
- K0 was approved on 15 Dec. Coordinate integration with K1 changes to the shared viewmodel.

### Job 32 (P3): Chieftain and tribespeople pilot
- **Goal:** EmberChief and one Brine recruit on the shared 17-joint rig. Skin, face and hair survive tribal outfit swaps, and creator choices, gear and saves are preserved.
- **What exists [P]:**
  - `Christ-Fallow-Integration-Pack.zip` has EmberChief.glb with 15 clips, SaltRecruit.glb, the Cinderjaw and Sunscute dinosaurs, and hashes.
  - The `asset dot 3` Fen pack has Brine.glb and Glassfin.glb.
  - All of it was checked only on Linux llvmpipe and built from `87b6bb7`, which is behind the current HEAD.
- **Conflicts to settle first:**
  - EmberChief carries its own Jump, DoubleJump and DodgeRoll clips. The game already has Job 15b's authored mobility clips. Pick one source per clip.
  - Woodcut and Extract have to fit the existing harvest contact timing.
  - Grips and attachment ownership stay with the game.
- **Standalone clips (tracked only, not wired in):** CarryBundle, SetBundleDown, CampfireSit. They're promoted in Job 34 once tested.
- **Pilot:**
  - The creator picks EmberChief's look; then outfit swap → save → cold load, with skin, face and hair intact.
  - One Brine recruit joins and takes the uniform.
- **Checks:** `verify_chieftain_look`, `verify_tribal_uniform`, `verify_skinned_lineages`, `verify_crag_born`, `verify_role_kits`, `verify_glb_assets --require-gameplay-rig`, the Caves set with `--chieftain-*` arguments, `verify_campaign_save`, and the 1,300-triangle and asset budget checks.
- **Out of scope:** replacing the whole roster, and new lineages.
- **Files it owns:** `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `human_unit_visuals.gd`, `unit_look.gd`, `villager_portraits.gd`.

### Job 33 (P4): environment and creature assets, first slice
- **Goal:** dress camp 0 and the Job 30 route. Then **Glassfin** as one Sunscute-family test encounter. Creature, mount and boss art then expands one family at a time.
- **Pilot:** the dressed route walked in both views. One Glassfin encounter on the route with explicit attack mapping (the pack warns that a generic first-special lookup can pick Death for Sunscute), working hurt volumes and collision, and frame times.
- **Checks:**
  - `verify_valley_assets`, `verify_glb_assets`, `verify_solid_props`, `verify_living_wilderness`, `verify_boss_mechanics` if the encounter uses specials.
  - Paths: `verify_overhaul_navigation`.
  - The route benchmark, the triangle and asset budgets, and captures with an adult tribesman for scale.
- **Out of scope:** regional kits beyond the route, Cinderjaw as an apex (next family), and the cave kit.
- **Waits on:** Job 30's route. Creature staging can start earlier as standalone work **[P]**.

### Job 34 (P5): living-world behaviour
- **Goal:** the world reads as alive, built on the existing systems.
  - **Villagers:** visibly work, carry and set down resources, socialise and go to bed. Today `_carry_type` and `_carry_amount` exist but nothing is shown in hand.
  - **Animals:** feed, flee and return.
  - **Enemies:** patrol, rest and give warnings.
- **Fatigue:** today `daily_cycle.gd` marks the Chieftain exhausted at 20 hours awake and refuses actions. Change that to a soft cap: lower yields, slower stamina recovery and lost XP gain. It limits progression without forcing a collapse. This also fixes the guided-pacing harness stall.
- **Pilot:** one afternoon-to-night cycle at the dressed camp: carry, drop off, socialise at the fire (CampfireSit), go to bed. Animals graze and flee and come back; a patrol rests and growls. Then save at dusk and reload.
- **Checks:** `verify_living_tribe`, `verify_living_valley`, `verify_living_wilderness`, `verify_long_campaign`, `verify_o4b_pacing --opening=guided` (should now get past Day 1), `verify_campaign_save`, `verify_wild_bands`, and the camp benchmark.
- **Out of scope:** combat decision-making (Job 35) and new buildings.
- **Waits on:** Jobs 30 and 33 (the camp), and Job 32's clips.
- **Files it owns:** `unit_ai_routines.gd`, `npc_brain.gd` (routine part), `daily_cycle.gd`, `activity_registry.gd`, `housing_system.gd`, `social_system.gd`, and wildlife idle behaviour.

### Job 35 (P6): NPC and enemy decision AI
- **Goal:** better target choice, readable attack windups, retreating when losing, recovering from stuck paths, and squad orders that read clearly. Kept separate from the daily routines.
- **Pilot:** the Job 30 raider encounter: one small raid against your camp with a few warriors on each side, in both views.
- **Checks:** `verify_tactical_combat`, `verify_npc_melee`, `verify_downed_combat`, `verify_combat_mobility`, `verify_warband_rally`, `verify_raid_types`, `verify_custom_battles` (the same AI drives battles), `benchmark_campaign_frames --scenario=battle`, and the cap scenarios against Job 28's numbers.
- **Out of scope:** K1 boss retuning and rival-tribe strategy.
- **Waits on:** Job 34, and the Job 28 performance baseline.
- **Files it owns:** `unit_combat_ai.gd`, `tactical_combat.gd`, `combat_command_system.gd`, and the path-recovery code in `overhaul_navigation.gd`.

### Job 36 (P7): Ochre & Bone UI
- **Source:** `Downloads/christ_fallow_ochre_and_bone_ui_pack-v2.zip`: tokens, a 9-slice manifest, four mockups and sliced PNGs.
- **Build menu first:**
  - A bigger 3D preview over the ritual ring.
  - Unrelated HUD hidden while it's open, keeping the urgent strip and resource bar.
  - An exact shortage message beside Place (`Short: 2 Stone (4/6)`), with the button disabled while short.
  - The normal HUD comes back on close.
- **After your review:** the same pattern for Title, Create Your Chieftain and the HUD, all through one shared `ochre_and_bone.tres` Theme.
- **Keep what the mockups leave out:** Custom Battle on the title, the POV toggle (settled: it stays, overriding the pack), Hunting Bow and roll cooldown readouts, the boss bar, world prompts, and both UI scales.
- **Pilot:** open Build from a fresh valley start: a short item and an affordable item, by button and by the B hotkey, then close with Esc and check the HUD is back.
- **Checks:** `verify_campaign_ui` at default and `--large-ui`, also at 1280×720 and 1920×810; `verify_world_prompts`; `verify_custom_battles` (title path); `verify_opening_cavern` (creator path); captures at each scale.
- **Out of scope:** Colony, Perks and Diplomacy restyles until they inherit the theme, and fonts that can't be bundled.
- **Waits on:** Job 29 (Faith UI removed). Otherwise independent of the world track.
- **Files it owns:** `hud_panels.gd`, `hud_controller.gd`, `fallow_theme.gd`, `build_drawer.gd`, `title_screen.gd`, `awakening_screen.gd`, `campaign_overlays.gd`.

## 3. Parallel lanes and file ownership

```
Lane A world   : 30 map ─► 33 dress route + Glassfin ─► 34 living world ─► 35 decision AI
Lane B combat  : 27 K0 (now) ─► Session 11 verdict ─► 31 FP integration ─► K1 (later)
Lane C art     : standalone [P] only, outside the checkout: P2 meshes, P3 clips, P4 creatures
Lane D UI      : 29 Faith off ─► 36 Build menu ─► review ─► Title / Creator / HUD
Lane E Windows : 28 closeout (GPU time only, slots between jobs)
Lane F rig     : 32 Chieftain + Brine pilot (can run alongside K0; no controller edits)
```

Only one agent writes each file at a time. Handoff order:

| File(s) | Order |
|---|---|
| `player_controller.gd`, `player_combat_sweep.gd`, `chieftain_combat.gd`, `first_person_viewmodel.gd` | 27 K0 → 31 → K1 |
| `human_unit.gd` | 27 K0 (`push_scale`) → 32 → 34 → 35 |
| `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `human_unit_visuals.gd`, `unit_look.gd` | 32 → 34 (carry props) → 31 (third-person grips) |
| `world_generator.gd`, `world_sites.gd`, `world_spawners.gd`, `solid_props.gd`, `settlement_props.gd`, regional dressing | 30 → 33 → 34 |
| `wildlife_entity.gd` | 33 (Glassfin) → 34 (feed, flee, return) → 35 |
| `unit_ai_routines.gd`, `npc_brain.gd`, `daily_cycle.gd` | 34 → 35 (npc_brain combat hooks only) |
| `unit_combat_ai.gd`, `tactical_combat.gd`, `combat_command_system.gd` | 35 (29 touches `combat_command_system.gd` first for Faith) |
| `game_state.gd`, `campaign_save.gd` | 29 → 32 → 34 (each adds only optional keys; run legacy loads each time) |
| `hud_panels.gd`, `hud_controller.gd`, drawers, `preferences.gd` | 29 → 36 |
| `game_data.gd` | 29 → 33 (species) → 34 |
| Scenes (`main.tscn`, title, creator) | 36 only. Preview scenes stay outside the checkout |

The **one agent at a time** memory note still applies to the usage budget: the lanes show what *can* run together, not a demand to fan out. Never verify merged work in the main checkout while another agent is editing it; use a clean detached worktree, as in Jobs 19 and 16.

## 4. What to start now, and what waits for your playtest

- **Running now:** 27 K0, until the trial is switchable and committed.
- **Can start now without clashing with K0:**
  - **29** Faith deferral.
  - **30** map board and route.
  - **28** Windows closeout (GPU lock, between K0's runs).
  - **Lane C** standalone art.
- **Can start once K0 is committed:** 32 (it edits `human_unit.gd` after K0).
- **Waits on your playtest:** Session 11 K0 verdict → 31 clip work and K1. Session 10 numbers → caps. Session 4 extended → opening fixes. The Job 36 Build-menu review → Title, Creator and HUD.

## 5. Solo V1 release checklist

1. Jobs 27 K0 and 28–36 committed with reviews. K1 done or explicitly deferred by you.
2. Every PLAYTESTS session played, including the extended Sessions 4, 10 and 11, with the single fix plan done.
3. Provisional picks confirmed or changed: uniform B, caps, band-life rates, 6R matrix and the others.
4. Faith off, legacy saves loading, and Faith restorable.
5. All Windows Forward+ gate sets green, with each known exception either fixed or accepted by you. That includes:
   - `o4b_pacing` guided, which Job 34 should fix.
   - `o4b_reload_navigation` WARM.
   - `overhaul_progression` second hut.
   - `equipment_system` 3 stagger checks.
   - The audio javelin cue.
   - The wild-bands frame miss.
6. Performance: route, camp and band crossings, plus battles at the chosen caps, on your GPU.
7. Assets: `assets/` trimmed to 200 MB or less, every settlement and building state at 1,300 triangles or fewer, and `check_binary_budget.ps1` clean.
8. Save v5: legacy and cold loads, Continue, F9/F10 and Custom Battle byte identity.
9. A packaged Windows x64 build (like `TrackD-rc1`) with 3/3 packaged smoke tests, plus hashes.
10. Local `overhaul` tagged as the RC. Pushing only on your word.
11. Then: co-op (22 → 25 → 26), then rival human-led tribes.

## 6. Side jobs for asset agents

These run **outside the checkout** while the main jobs proceed. Each one ends in a hashed pack plus a preview project, a review sheet with an adult tribesman for scale, and a short report. The main job that owns the files does the integration. IDs **A1–A9** are separate from the numbered queue.

**Rules for every side job:**
- Build from the current rig and generators at `88fe41f` or later, not `87b6bb7`. Name the base commit.
- Never ship a `project.godot` or `.import` files with preview-only paths or UIDs.
- Name clips explicitly; never rely on "the first special".
- Follow your art rules:
  - fruit sits on the leaves
  - flat bases for ground cover
  - nothing pale on pine boughs
  - paths are large repeating tiles
  - the hide tanning rack is the quality bar
- Budgets:
  - Settlement and building props: 1,300 triangles per visible state.
  - Dressing: ground cover 200, rocks 400, trees 600, sparse pieces 1,300.
  - At most 25 MB per file. `assets/` is about 122 MB now against the 300 MB temporary cap and the 200 MB release target.
- Nothing is installed until you approve the review.

| Side job | Work | Feeds | Can start | Conflicts to watch |
|---|---|---|---|---|
| **A1** First-person hands, forearms, Stone Spear and shield | Meshes, grip sockets and a first-person and third-person preview. **No melee clips yet** | Job 31 | Now | **K0 is live in the same area.** K0 places the spear by `_HAND_GRIP` along an aim axis in `first_person_viewmodel.gd`, and poses the third-person arm by two-bone IK on `UpperArm.R`/`LowerArm.R`/`Hand.R`. A1 must keep those bone names, the Hand.R mount and spear shaft orientation, or K0's grip breaks. The Hand.L torch loan must stay free. The final clips wait on your K0 verdict |
| **A2** EmberChief and Brine rebuilt on the current rig | Rebuild both against today's 17-joint rig and lineage generators, with triangle and size figures against the V2 bodies (1,380–1,894 triangles; EmberChief.glb is 1.6 MB) | Job 32 | Now | **Clip duplicates:** EmberChief's Jump, DoubleJump and DodgeRoll overlap Job 15b's authored clips. Woodcut and Extract must match the gathering contact window. Skin tone and face paint are recoloured on the merged mesh (`unit_look.gd`), so the face material layout must match. Uniform B overlays on top, so outfits must not fight the tunic |
| **A3** CarryBundle, SetBundleDown, CampfireSit plus bundle props | The three clips, and small bundle props for wood, stone, hide, meat and flint | Job 34 (via Job 32's clip tables) | Now | **Overlap:** the Job 12 village clips (recline, squat-forage) and the Round 1 "Carry Child" pick. Decide whether CampfireSit replaces recline at hearths. Bundles held in Hand.L collide with the torch loan, so carry two-handed or on the back. `skinned_tribesman_trial.gd` clip tables belong to Job 32, then Job 34 |
| **A4** Camp 0 and route dressing kit | Dressing for camp 0 and the four route beats | Job 33 | **After Job 30 posts the board coordinates** | Needs Job 30's coordinates and sightlines first, or it dresses the wrong places. It must keep the Job 17 worker bands, the Job 18 roadside nodes (2.5 m clearance) and the Wild Band activity rings clear. It replaces ENV V2 approved pieces only through review. Cave-mouth skins are camera occluders (`verify_cave_threshold` needs 40 void sight lines) |
| **A5** Glassfin encounter readiness | Final Glassfin GLB with named Threat, Attack, Hit and Death clips, hurt-volume and collision proxies, contact timing notes | Job 33 | Now | Glassfin is built from the Sunscute generator. Settle whether it's its own species or a Sunscute variant in the wildlife catalogue before anyone writes `game_data.gd`. Damage windows must be mapped by name. Boss specials, if any, go through `boss_mechanics.gd` (Job 15a's API) |
| **A6** Next creature family: Cinderjaw | Bring the pack's Cinderjaw up to the current HEAD and the apex rules | After Job 33's Glassfin result | After Job 33 | It would replace or join a Regional Apex that already has Job 15a phases and specials, and boss retuning waits on K1. **Hold it as an asset until K1 is settled** |
| **A7** Ochre & Bone gaps | The slices the mockups leave out: **POV toggle**, Custom Battle entry, roll cooldown, bow draw, the boss bar frame, a Colony/Perks/Diplomacy panel header. Also downsized textures | Job 36 | Now | The pack PNGs are large (the limestone 9-slice is 980 KB, the compass 637 KB); downsize to the 1080p size used. Fonts must be OFL and bundled; a font download needs your OK. **Faith icons: none.** Job 36 alone owns the theme and scenes |
| **A8** Hunting Bow draw | Arrow pulled through the bow, a matching nock and string | [Job 27 K1i](reviews/JOB_27_K1I_REVIEW.md) | Approved with K1i | The existing shaft, nock and string follow the constrained draw pose on the physical rig. |
| **A9** Cave mouths that meet the floor (Round 2 rejects) | Mouths that touch the terrain | — | **Hold** | Clashes with "don't reopen the Phase 7 cave redo". Only if Job 30's route shows the Waking Hollow exit mouth reads badly; then limit it to that one mouth, keeping its occluder hull |
| **A10** Getting up after a knockdown | Get-up clips from the back and from the front on the 17-joint rig, which physical bodies follow as muscle targets ([brief](design/ASSET_BRIEFS_15_DEC.md#a10--getting-up-after-a-knockdown)) | K1d | Now | The bodies are physical in K1, so the clips are muscle targets, not playback: a resting ragdoll blends into their plain lying first frames, and a hand or knee must carry the body until the hips are up |

**Conflicts across the side jobs:**
- **A1, A2 and A3 all touch the same 17-joint rig and the hand bones.** Agree one bone, socket and clip-name sheet up front, and deliver them as one combined clip table for Job 32 to merge, not three.
- **The art agents' preview packs replace whole GLBs** (EmberChief carries 15 clips). If two packs ship the same clip name, Job 32 keeps the game's existing clip unless you pick otherwise.
- **Main-job ownership still applies.** An art agent never edits `.gd` or `.tscn` files in the checkout. The integrating main job does.
- **Usage budget.** Side jobs run alongside a main job, so each turn costs two agents. Run them only while one main job is active.

## Settled (12 Dec)

- **The Crown Ridges board:** the owner supplied it on 12 Dec ([crown_ridges_map_board.html](design/crown_ridges_map_board.html)). Job 30 refreshes it to the current HEAD and adds the missing layers.
- **The POV toggle stays** on the HUD (Job 36, A7).
- **Job order:** 28–36 as numbered (owner, 12 Dec).
