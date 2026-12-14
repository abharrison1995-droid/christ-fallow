# Christ Fallow V1 queue

> **Status (13 Dec 2026, evening):**
> - **Committed:** Job 29, the reversible Faith deferral (`02732a9`, [review](reviews/JOB_29_FAITH_DEFERRAL_REVIEW.md)). `GameData.FAITH_ENABLED` is off; `--faith-enabled` turns it back on.
> - **Job 30 board and pins** (`9ef8166`): the [refreshed board](design/job30/crown_ridges_job30.html), the four owner-approved route pins and the [A4 handoff](design/job30/A4-handoff.md), plus the [A4 camp 0 review kit](reviews/a4-camp-0/).
> - **First slices of Jobs 32, 33 and 36,** merged from the Codex branches (`2383572`, `a96e240`). Job 32: EmberChief and one Brine recruit behind `--ember-brine --brine-id=<id>`. Job 33: the A4 hearth billet and forked hide at camp 0, the Chieftain facing camp on emergence, and the exit yew fading when it blocks the chase camera. Job 36: the Build menu (larger preview over the ritual ring, exact shortages beside a disabled Place, HUD focus while it is open).
> - **Merge evidence (Windows Forward+):** `verify_ember_brine` and `verify_build_focus` pass; opening cavern 293, player gathering 90, solid props 51, cave threshold 194, campaign save 416, campaign UI at both scales, world systems 277, chieftain look 565, tribal uniform 185, skinned lineages, GLB assets 687, Custom Battles 175. `verify_world_prompts` failed 16/63 once in three merged runs as a cascade after the Weapon Bench drawer step; the other two runs, each branch alone and the base all pass 63.
> - **14 Dec:** Jobs 30, 33 (route dressing), 34 and 35 are committed and pushed (`eda32a1`).
> - **Owner answered** the six [owner decisions](reviews/OWNER_DECISIONS_14_DEC.md) on 14 Dec. **Next:** the Build fixes and the rest of Job 36, then Reedwater (pack step 5). EmberChief, Brine and Glassfin wait on the [asset briefs](design/ASSET_BRIEFS_14_DEC.md).
> - **Reedwater Shore (pack step 5, 14 Dec):** the eight pack 08 props dress the Crafting Pit (rush loom), Forager Lodge (pounding block, herb shelves), Crop Field (seed hampers), Sleeping Hut (water sling), Storage Mound (coil bench, fuel bay) and River Fish Weir (dugout cradle), each turned to face its building and listed after the existing dressing so current layouts and saves keep their props. At the Campfire the fuel bay closed three approach lanes and the Sacred Totem's spot, so it moved to the Storage Mound. In the dense R3 camp two new props find room (Campfire lanes 4/16 against 5/16 before; every prop clears its band, seats, front lane and cells). All eight pass the 1,300 cap (686–1,252). `capture_reedwater_props.gd` lines them up beside the adult Crag-Born.
>
> **Status (12 Dec 2026):**
> - **Committed and pushed:** Job 18 (`88fe41f`), Job 27 K0 (`3edb190`) and Job 28 (`31ed7a3`). K0 is a switchable trial that waits for the owner's verdict in [Session 11](PLAYTESTS.md#11-combat-feel-k0) ([review](reviews/JOB_27_K0_REVIEW.md)).
> - **Job 28** turns the Linux-only evidence for Jobs 20, 21, 23 and 24 into fresh Windows Forward+ evidence ([review](reviews/JOB_28_WINDOWS_CLOSEOUT_REVIEW.md)).
> - **Approved by the owner:** the [solo V1 roadmap](SOLO_V1_ROADMAP.md) adds Jobs 28–36 (P1–P8) and asset side jobs A1–A9.
> - **Next:** Job 29, the reversible Faith deferral.
> - **Deferred until after solo V1:** co-op Jobs 22, 25 and 26.
>
> **Status (11 Dec 2026):** Jobs 1–7, 7a, 7b and 11 are committed and pushed (Job 5 `fc950b1`, Job 7 `99e3862`, Job 7b `92112b6`, Job 11 `a34026b`); the Job 7a post-Job 7 re-check is green on `d60e339`. Job 8 (Wild Bands core) is committed with its gate green apart from recorded baseline exceptions ([review](reviews/JOB_8_WILD_BANDS_CORE_REVIEW.md)). Job 9 (Wild Bands life) is committed with its 60-day soak green ([review](reviews/JOB_9_WILD_BANDS_LIFE_REVIEW.md)). Job 10 (the uniform spike) is committed with approach B as the provisional pick ([review](reviews/JOB_10_UNIFORM_SPIKE_REVIEW.md)). Job 12 (the Peaksmen look and band camps) is committed with its look as a provisional pick and a Peaksman Chieftain through the cave suite ([review](reviews/JOB_12_PEAKSMEN_LOOK_REVIEW.md)). Job 13 (skin, face and portraits) is committed with its look as a provisional pick and a Dark, Ochre Mask Chieftain through the cave suites ([review](reviews/JOB_13_SKIN_FACE_PORTRAITS_REVIEW.md)). Job 14 (cavern Phase 5, art and dressing) is committed with the look as a provisional pick for playtest Session 2; Brok's voice clip moves to Phase 6 ([review](reviews/JOB_14_CAVERN_PHASE_5_REVIEW.md)). Job 15 (cavern Phase 6) is built, with the creator-to-Campfire gate and Brok's local voice take ([review](reviews/JOB_15_CAVERN_PHASE_6_REVIEW.md)). Job 17 (the 6R settlement and mount sample) ran in parallel on its own branch and is committed after Job 15, with the sample as a provisional pick ([review](reviews/JOB_17_6R_SETTLEMENT_MOUNT_SAMPLE_REVIEW.md)). Job 15a adds boss HP phases, attack warnings and specials ([review](reviews/JOB_15A_BOSS_MECHANICS_REVIEW.md)). Job 19 (Battles core: the session mode, points and random fill) ran in parallel on its own branch and is committed after Job 15a, with costs and caps as provisional picks ([review](reviews/JOB_19_BATTLES_CORE_REVIEW.md)). Job 15b adds on-foot dodge rolls, jumps and plunges for the Chieftain and NPC combat AI ([review](reviews/JOB_15B_COMBAT_MOBILITY_REVIEW.md)). Job 16 (the 6R route and winter, R1 and R2) ran in parallel on its own branch and is committed after Job 15b, with its calls as provisional picks for playtest Session 9 ([review](reviews/JOB_16_6R_ROUTE_WINTER_REVIEW.md)). Job 20 adds the battle builder and both playable modes ([review](reviews/JOB_20_BATTLES_PLAYABLE_REVIEW.md)). Job 24 adds local host-action routing with full Windows verification pending. Job 23 adds local two-slot commands on the cloud branch. Job 21 adds results, rematch and a repeatable three-cap benchmark locally. Windows Forward+ verification and the cap decision remain open. **Owner decision (10 Dec):** jobs run one after another without owner gates, each posting its proof in chat, and every playtest and approval moves to the [end-of-queue playtest series](PLAYTESTS.md). Approvals already given: Job 1 gathering defaults, and the Job 6 screen and Voice A/B/C (8 Dec). **One agent job at a time.**
>
> **Scope:** seven V1 additions:
> - Phase 6R overworld redo with physical gathering
> - Create Your Chieftain and the opening
> - In-game text legibility and floating Interact prompt (Job 7b)
> - Multi-phase boss fight mechanics (Job 15a)
> - Wild Bands
> - Custom Battles
> - two-player co-op
>
> **Out of scope:** Hollow Jaw, Phase 7, the cave sign-off and the existing Phase 8 roadmap. The opening cavern's delivery phases belong to [OPENING_CAVERN_DESIGN.md](design/OPENING_CAVERN_DESIGN.md). This plan only sequences them.

## Track specs

Each job's brief should link its track spec. The specs keep every locked requirement, default and ticket.

| Track | Spec | Tickets | Jobs |
|---|---|---|---|
| Opening cavern | [OPENING_CAVERN_DESIGN.md](design/OPENING_CAVERN_DESIGN.md) | cavern Ph1–Ph6 | 3, 4, 7, 14, 15 |
| Gathering and 6R | [GATHERING_AND_6R.md](design/GATHERING_AND_6R.md), [6R_AUDIT_MATRIX.md](design/6R_AUDIT_MATRIX.md) | G0–G5, R0–R4 | 1, 2, 5, 16, 17, 18 |
| Creator and uniform | [CHIEFTAIN_CREATOR.md](design/CHIEFTAIN_CREATOR.md) | C0–C3 | 6, 10, 13 |
| Text and interact prompts | [TEXT_AND_PROMPTS.md](design/TEXT_AND_PROMPTS.md) | U0–U2 | 7b |
| Boss fight mechanics | [BOSS_MECHANICS.md](design/BOSS_MECHANICS.md) | M0–M2 | 15a |
| Combat mobility & NPC parity | [COMBAT_MOBILITY.md](design/COMBAT_MOBILITY.md) | D0–D2 | 15b |
| Wild Bands | [WILD_BANDS.md](design/WILD_BANDS.md) | W0–W5 | 8, 9, 12 |
| Custom Battles | [CUSTOM_BATTLES.md](design/CUSTOM_BATTLES.md) | B0–B6 | 19, 20, 21 |
| Co-op and combat feel | [COOP_AND_COMBAT_FEEL.md](design/COOP_AND_COMBAT_FEEL.md), [COOP_TRANSPORT_SPIKE.md](design/COOP_TRANSPORT_SPIKE.md) | N0–N6, K0–K1 | 22–27 |
| Asset budget | [ASSET_SPACE_REDUCTION.md](design/ASSET_SPACE_REDUCTION.md) | — | 11 |
| Refactor and downed combat | [REFACTOR.md](REFACTOR.md#v1-refactor-before-wild-bands) | — | 7a |
| Solo V1 roadmap: Windows closeout, Faith deferral, map and route, first-person weapons, Chieftain pilot, dressing and creatures, living world, decision AI, Ochre & Bone UI | [SOLO_V1_ROADMAP.md](SOLO_V1_ROADMAP.md), [Crown Ridges map board](design/crown_ridges_map_board.html) | P1–P8, side jobs A1–A9 | 28–36 |

Job reviews for the owner are in [reviews](reviews/).

The [settlement asset overhaul](design/SETTLEMENT_ASSET_OVERHAUL.md) schedules the 1,300-triangle rollout and the naming reviews by group. Its review of older building fallbacks follows the asset space reduction in Job 11.

## Baseline

- **Plan baseline:** the plan was written at `8b9adb0` (Waking Hollow Phase 1, after `68a9185` added the asset space reduction plan and tools). **Code references in the specs name the file and symbol**, resolved at `8b9adb0` and mapped to the modules split out in Job 7a. `git merge-base --is-ancestor overhaul-o0 overhaul` must return `0`.
- **Opening cavern:** Phase 1 is committed (112 checks) and Phase 2 is built (`7f41d45`). Phase 3 (Job 4) adds Bone-Tooth, his loot and the den checkpoint, and `verify_opening_cavern` passes 188 checks. **Owner playtest A passed (6 Dec):** the layout and flow make sense. Visual polish comes in later phases. The owner's combat feel note is captured as K0–K1 ([combat feel](design/COOP_AND_COMBAT_FEEL.md#combat-feel-owner-note-6-dec)).
  - The cave start skips the Day 1 wanderers and holds all recruiting until the Chieftain leaves (`feral_recruitment.gd` `opening_blocks_recruiting`).
  - `GameState.is_world_held()` (`game_state.gd` `is_world_held()`) freezes the clock, Peace Buffer, raids and rivals.
  - Gathering and Wild Bands must respect all of these.
- **Assets:** Temporarily lifted to **300 MB** during asset overhaul in `check_binary_budget.ps1` (was 181.39 MB / 200 MB at baseline), with explicit intent to trim `assets/` back down to **`<= 200 MB`** before the first functional V1 release (Job 11 applies ~−30 MiB of asset space reduction).
- **Cave baseline to preserve:**
  - Spear contact window from 0.20 to 0.62 with a 55 ms hit-stop (`chieftain_combat.gd` `CONTACT_START` `CONTACT_PEAK` `CONTACT_END`, `register_impact`). Swings stop on rock (`player_combat_sweep.gd` `check_blade_glance()` `strike_obstacle()`).
  - Direct first-person mouse look and the cursor handoff.
  - The Hand.L torch loan (`cave_expedition.gd` `is_hand_l_loaned()`), its handover during succession (`handle_leader_change()`), the v5 `cave_expedition` restore, and the v5 `opening_cavern` restore.
  - Re-run these after any change to the controller, combat or visuals: `verify_chieftain_combat`, `verify_first_person_pov`, `verify_cave_expedition`, `verify_cave_threshold`, `verify_shrine_encounter`, `verify_cave_persistence` and `verify_opening_cavern`.

## Open decisions and owner calls

1. **Gathering:** **approved (8 Dec):** berries and loose pickups stay on Interact, trees/rocks use swing harvesting (fists 1/3 speed, tools full), separate player-node layer, 36 h common / 72 h flint respawn. **New follow-up (8 Dec, folded into Job 5):** fix the spherical first-person fists and detached swinging forearm in `first_person_viewmodel.gd`.
2. **Creator:** **screen and Voice A/B/C approved (8 Dec).** Body choice decided from the four adult bodies per lineage; face presets are paint plus tint, with no shape keys; no screen placeholders needed before Jobs 10/13. The ~0.5 s NPC reply beat on negotiation/food offers is built (Job 6 follow-up, `ChieftainProfile.REPLY_DELAY`); Job 13 gave Goliath more top headroom in the preview. Still open: uniform approach A or B. Job 10 built both and provisionally picks B, the skinned tunic overlay ([review](reviews/JOB_10_UNIFORM_SPIKE_REVIEW.md)); the owner confirms in playtest Session 1.
3. **Opening:** decided in [OPENING_CAVERN_DESIGN.md §8](design/OPENING_CAVERN_DESIGN.md#8-owner-decisions): Bone-Tooth is the boss, the captive in the cave is the companion, and Skip is confirmed. Playtest A passed; Playtests B and C deferred to end-of-queue playtest unless requested earlier.
4. **Battles:** clearing or authored arena? Does the CPU Chieftain upgrade from the shared cap?
5. **Co-op:** P2 can use anything P1 can (decided). Steam eventually, with co-op playtested first (decided): ENet plus UPnP for playtests, the Steam relay for release (N0, N6). Still open: the respawn penalty, and when to register the Steamworks app ID (N6 waits for it).
6. **Wild Bands:** all decided (see the track specs). Fine-tune the counts, spacing and hostility at the Job 8 walk and the Job 9 playtest.
7. **Combat feel:** Half Sword-style weapon manipulation is wanted as a later polish phase (K0–K1, Job 27). To settle at the K0 spike: how far the camera is damped, and whether mounted combat gets it too.
8. **Text legibility and Interact prompt (decided 8 Dec, Job 7b):** move world nameplates and prompts to a crisp 2D screen-space overlay above the PSX pixel filter (`world_prompts_overlay.gd`), with tiered visibility (leaders/bosses/landmarks farther out; regular tribesmen/animals at closer proximity) and a floating Interact keycap that fills/glows with a tiny 1–2 word verb on the single active target when in range.
9. **Boss fight mechanics (decided 8 Dec, Job 15a):** add HP-threshold boss phases (Phase 1/2/3 transitions + HUD boss bar notches) and telegraphed AoE, jump/leap, and ranged boss attacks across Regional Apexes, Winter Rare Alphas, Hollow Jaw Shrine Guardian, Arena champions, and Bone-Tooth phase polish.

## Dependency map and order

```
R0 audit ──► owner keep/rework/remove ──► R1 route ─► R2 winter ─► R3 settlement+mount sample ──► owner ──► R4 scale
G0 nodes+authority ─► G1 swing contact ─► G2 Interact/guide split ─► G3 fell/respawn visuals ─► G4 verifier ─► owner playtest ─► G5 scale
                         │                       │
                         │                       └──────────────► cavern Ph4 (guide step semantics)
                         └─ harvest_player_node() ──────────────► N3 final-yield contention test
C0 uniform spike ─► owner ─► C2 skin/face render ─┐
C1 Create Your Chieftain screen ─────────────────┼─► cavern Ph4 (dialogue, hire, Level 2) ─► Ph5 art ─► Ph6 sign-off ─► owner playtest C
C3 voices ───────────────────────────────────────┘        ▲
cavern Ph1 (committed) ─► owner playtest A (passed) ─► Ph2 rooms 1–4 ─► Ph3 Bone-Tooth ─► Job 7 cavern Ph4 ─► Ph5 art ─► Ph6 sign-off ─► Job 15a boss phases/AoE/jump/ranged ─► Job 15b roll/double-jump/air-attack + NPC parity
B1 points ─► B2 random fill ─┐
B0 session mode ─────────────┼─► B3 builder UI ─► B4 battlefield/AI ─► B5 results/rematch ─► B6 cap benchmark
N0 transport spike (scratch project, any time) ─► owner transport choice ─┐
N1 slots+commander (solo-safe) ─► N2 action seams ─────────────────────────┼─► N3 isolated slice + real internet ─► owner ─► N5 full valley ─► N6 Steam relay
Job 7a refactor (delivered before Job 4) ··· Job 7 cavern Ph4 ─► Job 7a post-Job 7 re-check ─► Job 7b text legibility & floating E ─► Job 8 Wild Bands core
G0 NPC-only nodes ─► W0 records+natives+Peaksmen ─► W1 materialise/LOD ─► W2 schedule+disposition ─► owner walk ─► W3 band life ─► W4 verifier+soak
C1 screen + asset reduction ─► W5 Peaksmen look, then Peaksmen open in the creator ─► C2 skin/face covers Peaksmen
G1 swing harvest + cavern Ph3 boss + Job 15a boss mechanics ─► K0 combat feel spike ─► owner ─► K1 scale-out (re-tune Bone-Tooth and Hollow Jaw guardian)
```

**Shared files.** Only one agent writes to each of these at a time:

| File | Tickets, in order |
|---|---|
| `player_controller.gd` with `player_interaction.gd` (Interact, prompts, inspection) and `player_combat_sweep.gd` (swing contact, cleave, aim) (cave-sensitive) | G1 → cavern Ph2 → Job 7a refactor (delivered before Job 4) → cavern Ph3 → G2 → cavern Ph4 (interior hooks) → U1 (Job 7b target query) → D0–D1 (Job 15b roll, double jump, air attack) → N2 |
| `first_person_viewmodel.gd` | Job 5 (FP fists & detached swinging arm fix) → D0 (Job 15b roll feedback) → K0 |
| `hud_panels.gd` and `world_prompts_overlay.gd` (new) | cavern Ph2 → U0–U1 (Job 7b) → M0 (Job 15a Boss HUD bar) |
| `cave_expedition.gd`, `opening_cavern*.gd` (including `opening_cavern_boss.gd`) and `cave_interior_common.gd` (teleport, safe exterior, rock rays) | Job 7a shared helpers (delivered) → cavern Ph3 (delivered) → cavern Ph4 → U1 (Job 7b) → M1 (Job 15a) → D2 (Job 15b bounds) → N2 (interiors per actor) |
| `wildlife_entity.gd`, `hollow_jaw_bear.gd`, `boss_mechanics.gd` (new) | M0–M1 (Job 15a boss phases, AoE, jump & ranged) |
| `human_unit_visuals.gd`, `crag_born_trial.gd`, `skinned_tribesman_trial.gd` (torch and off-hand baseline) | C0 → W5 (Peaksmen bodies) → C2 → D0–D1 (Job 15b roll, jump, air-attack clips) → R3 (role gear) |
| `campaign_save.gd` (each ticket adds optional v5 keys; re-run `verify_campaign_save` legacy loads every time) | G0 → cavern Ph3 (delivered, `loot_taken`) → C1 → cavern Ph4 → W0 → W3 → N1 |
| `game_state.gd` | G0 → C1 → cavern Ph4 → W0 → W3 → B0 → N1 |
| `awakening_guide.gd` | G2 → cavern Ph4 |
| `world_generator.gd`, `world_spawners.gd` (wildlife, winter encounters, daily wanderers), `solid_props.gd` (footprints), `unit_combat_ai.gd` (roaming AI) | G0 → Job 7a refactor (delivered) → W0–W2 → W3 → D2 (Job 15b NPC roll/jump/air-attack) → R1 |
| `skinned_tribesman_trial.gd` clip tables | C0 → W5 → C2 → D0–D1 (Job 15b) |
| `game_data.gd` lineage table and `awakening_screen.gd` (Peaksmen) | C1 (Job 6) → W0 adds the hidden lineage (Job 8) → W5 opens it in the creator (Job 12) |

## Verification lanes

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes are marked as follows:

- **S** — scripted Forward+ verifier
- **R** — rendered capture or playtest
- **N** — real network test
- **O** — owner approval

- **Scripted (S):** the Forward+ wrapper, one Vulkan process at a time, `-QuitFrames 60000`. Require exit `0`, the pass marker, and zero `FAIL ` / `SCRIPT ERROR` / `Parse Error`. Run the headless import before the first Forward+ run. Add the new verifiers: `verify_player_gathering`, `verify_opening_cavern`, `verify_world_prompts`, `verify_boss_mechanics`, `verify_combat_mobility`, `verify_custom_battles`, `verify_coop_slots` and `verify_wild_bands`.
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

## Serial queue

### Rules

- **One job at a time.** Only one agent job runs. Each job ends with:
  - its verifiers green, one Vulkan process at a time
  - the cave and combat regressions it touches
  - a local checkpoint commit with the required checks and proof recorded
- **Fewer, larger jobs.** Each new agent starts cold, so tickets are bundled into self-contained jobs and every brief carries its own context.
- **Playtests come at the end (owner, 10 Dec).** Jobs run one after another without waiting for owner gates, and each posts its proof in chat: suite pass lines, check counts and captures. Every owner playtest and approval in the "Ends with" and "Waits on" columns moves to the [end-of-queue playtest series](PLAYTESTS.md). Where a job waits on an owner choice, take that file's provisional pick and carry on. Skip its hard stops (Jobs 22, 25, 26 and K1).
- **Fold in fixes.** A finding after a playtest goes into the next job on that track, not a new parallel job.
- **Cavern Phase 1 is committed** (`8b9adb0`), so Job 1 starts from a clean tree.

### Jobs

| # | Job (bundled tickets) | Main files | Ends with | Waits on |
|---|---|---|---|---|
| 1 | **Gathering spike** (G0+G1): one player tree and one rock, swing contact, the harvest authority, the `player_resource_nodes` save key, the first verifier slice | `player_gathering.gd` (new), `player_controller.gd`, `world_generator.gd`, `game_state.gd`, `campaign_save.gd`, `unit_ai_routines.gd` | Owner tries chop and mine, with tools and with fists, and confirms or changes the berry, node-layer and respawn defaults | — (implemented 6 Dec; the owner playtests after a couple more phases) |
| 2 | **6R audit harness** (R0): tools only | `capture_overworld_audit.gd` (new) | Owner keep/rework/remove matrix | — |
| 3 | **Cavern Phase 2**: Rooms 1–4 beats, weapon cache, light foes. Room 1's gatherables follow the hand-collect rule from Job 1 | `opening_cavern*.gd`, `hud_panels.gd` | Every prompt works by button and hotkey | — (playtest A passed 6 Dec) |
| 4 | **Cavern Phase 3**: Bone-Tooth and his loot | `opening_cavern.gd`, `opening_cavern_boss.gd` (new), `opening_cavern_layout.gd`, the boss hooks in `human_unit.gd`, `campaign_save.gd` (`loot_taken`), `verify_opening_cavern.gd`. He uses the human rig, not a wildlife rig | **Owner playtest B** | — (built, deferred to end-of-queue playtest) |
| 5 | **Gathering completion + FP fists/arm fix** (G2+G3+G4): Interact and guide split, loose starter pickups, felling and respawn visuals, sculpted FP fists & elbow/upper-arm extension so swinging never detaches, full `verify_player_gathering` | `player_interaction.gd`, `player_combat_sweep.gd`, `player_gathering.gd`, `solid_props.gd`, `gathering_rules.gd`, `awakening_guide.gd`, `seasonal_surface.gd`, `first_person_viewmodel.gd` | Owner playtest of felling, respawn, and FP unarmed swings | — (built 8 Dec; [review](reviews/JOB_5_GATHERING_AND_FP_FISTS_REVIEW.md)) |
| 6 | **Create Your Chieftain + voices** (C1+C3): keep both "Awaken at…" buttons, add the body choice, the profile plumbing and Voice A/B/C groups | `awakening_screen.gd`, `title_screen.gd`, `campaign_session.gd`, `game_state.gd`, `human_unit*.gd`, `variant_groups.json` | Owner approves the screen and voice groups. A female Chieftain passes the cave and combat suites | — (built 7 Dec; screen & voices approved 8 Dec) |
| 7 | **Cavern Phase 4**: captive dialogue (in the chosen voice, answered after the `ChieftainProfile` reply beat), hiring, command tutorial, Level 2, guide rework on top of Job 5, saves in every room. **Implemented (9 Dec), uncommitted:** 251 opening cavern checks with loads in every room; the new voice clip moves to Phase 5 ([review](reviews/JOB_7_CAVERN_PHASE_4_REVIEW.md)) | `opening_cavern*.gd`, `awakening_guide.gd`, `campaign_save.gd`, `game_state.gd` | Warm and cold loads in every room | Job 5 |
| 7a | **Refactor and downed combat verification**. Mostly delivered before Job 4: deterministic downed combat checks, the PlayerController, WorldGenerator and SolidProps splits, and the shared cave helpers. **Post-Job 7 re-check: green (9 Dec)** on the uncommitted Job 7 tree ([review](reviews/JOB_7_CAVERN_PHASE_4_REVIEW.md#gate-suites)); re-confirm once Job 7 is committed | [Status and remaining work](#job-7a-downed-combat-verification-and-refactor), [refactor scope and checks](REFACTOR.md#v1-refactor-before-wild-bands) | The post-Job 7 gate green, with Job 7's button and hotkey routes and warm and cold loads | Job 7 (remaining re-check only) |
| 7b | **Text legibility & floating Interact prompt** (U0+U1+U2): crisp screen-space projected nameplates above the PSX pass (tiered distance for leaders/bosses/landmarks vs villagers/animals), unified floating Interact keycap (dimmed at approach, glows/fills + tiny verb on the single active target in range). **Implemented (10 Dec), uncommitted:** `verify_world_prompts` passes 63 checks ([review](reviews/JOB_7B_TEXT_AND_PROMPTS_REVIEW.md)) | `world_prompts_overlay.gd` (new), `player_interaction.gd`, `hud_controller.gd`, `hud_panels.gd`, `human_unit_visuals.gd`, `wildlife_husbandry.gd`, `world_generator.gd`, `world_sites.gd`, `opening_cavern.gd`, `cave_expedition.gd`, `tutorial_beacon.gd`, `combat_command_system.gd`, `verify_world_prompts.gd` (new) | Crisp nameplates & glowing Interact keycap verified in TP/FP, caves, 90%/110% UI, custom keybinds | Jobs 5 and 7 (built 10 Dec; awaits owner visual approval) |
| 8 | **Wild Bands core** (W0+W1+W2): Peaksmen lineage (hidden from the creator), band records, 6 scattered sites in every region including small home bands, materialising and LOD, ambient schedule, wary/friendly/hostile, `wild_bands` save key, the first `verify_wild_bands` slice | `wild_bands.gd` (new), `game_data.gd`, `generations_system.gd`, `crag_born_trial.gd`, `world_spawners.gd` (daily wanderers), `world_generator.gd`, `world_placement.gd`, `unit_combat_ai.gd`, `npc_brain.gd`, `feral_recruitment.gd`, `campaign_save.gd`, `human_unit_serialization.gd`, `game_state.gd` | **Done (10 Dec).** All 48 bands seed and stream; `verify_wild_bands` passes 55 checks. The band crossing misses 16.7 ms on 38/180 frames, the same as the `d92ac9e` baseline: a provisional exception for the owner to confirm. [Job 8 review](reviews/JOB_8_WILD_BANDS_CORE_REVIEW.md) · [Owner walk](PLAYTESTS.md#8-wild-bands) | Job 5 (NPC-only nodes), Job 7a's post-Job 7 re-check, Job 7b (text & prompt overlay) |
| 9 | **Wild Bands life** (W3+W4): refill, relevel, rival and band takeovers, re-forming, Chronicle, full `verify_wild_bands` | `wild_bands.gd`, `game_state.gd`, `colony_simulation.gd`, `faction_controller.gd`, `world_history.gd` | 60-day soak (`verify_long_campaign`) keeps each region near 6 bands with population conserved. Owner playtest | Job 8 |
| 10 | **Uniform spike** (C0): approaches A and B, Crag-Born against Goliath, one with role gear, in play and after reload. Include a wild band member joining | `human_unit_visuals.gd`, `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `human_unit.gd` | Owner picks A or B | — |
| 11 | **Asset space reduction Steps 1–2**, about −30 MiB, before any art-heavy job | `tools/assets/space_reduction/*`, GLB re-exports | Zero visual drift (`compare_glb_import.gd`, `verify_glb_assets`) | — (built 9 Dec: −11.68 MiB, `assets/` at 112.92 MiB; [review](reviews/JOB_11_ASSET_SPACE_REDUCTION_REVIEW.md)) |
| 12 | **Peaksmen look and Wild Bands art** (W5): Peaksmen bodies and portraits, Peaksman Chieftain in the creator, gesticulate, recline, squat-forage and scan clips, band camp dressing | `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `villager_portraits.gd`, `awakening_screen.gd`, `wild_bands.gd`, `settlement_props.gd`, Blender generators, `lineages/peaksmen/`, `moves/village/` | Peaksman Chieftain passes the cave suite. Captures per region by day, evening and night. Owner approves the Peaksmen look | Jobs 6, 8 and 11 |
| 13 | **Skin, face and portraits** (C2), covering the Peaksmen bodies too | `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `villager_portraits.gd`, `unit_inspector.gd` | Owner approves the look | Job 10 choice, Job 12 |
| 14 | **Cavern Phase 5**: art and dressing. **Committed** ([review](reviews/JOB_14_CAVERN_PHASE_5_REVIEW.md)) | cavern layout and dressing, GLBs | Captures in both views | Job 11 |
| 15 | **Cavern Phase 6**: integration and sign-off, plus Brok's provisional offline §5 voice clip. **Committed locally** ([review](reviews/JOB_15_CAVERN_PHASE_6_REVIEW.md)) | opening cavern, chase camera, guide, audio, verifier | Creator to Campfire with both views, saves, Skip and refusal. Owner playtest C deferred to [Session 4](PLAYTESTS.md#4-new-game-to-the-campfire-owner-playtest-c). | — |
| 15a | **Boss fight mechanics & HP phases** (M0+M1+M2). **Committed locally.** Shared `100/65/30%` phases, a notched boss HUD bar, and telegraphed slams, leaps, ranged attacks and charges across Regional Apexes, Winter Rare Alphas, the Hollow Jaw Shrine Guardian, Arena champions and Bone-Tooth. [Review](reviews/JOB_15A_BOSS_MECHANICS_REVIEW.md) | `boss_mechanics.gd`, combat VFX and projectile cover, boss HUD, encounter owners and `verify_boss_mechanics.gd` | Overworld, cave and Arena attacks, counterplay and saves. Owner playtests deferred to [Sessions 3 and 7](PLAYTESTS.md). | Jobs 4 and 15 |
| 15b | **Combat mobility & NPC parity** (D0+D1+D2): dodge cooldown with third-person roll animation (and FP feedback), on-foot jump & double jump, air attacks, and NPC combat AI parity for rolling, jumping, and air attacking within nav/cave bounds. **Built** ([review](reviews/JOB_15B_COMBAT_MOBILITY_REVIEW.md)). | `player_controller.gd`, `player_combat_sweep.gd`, `chieftain_combat.gd`, `first_person_viewmodel.gd`, `unit_combat_ai.gd`, `tactical_combat.gd`, `human_unit_visuals.gd`, `skinned_tribesman_trial.gd`, `cave_interior_common.gd`, `moves/village/`, `verify_combat_mobility.gd` (new) | Player & NPC dodge roll, double jump, and air attacks verified in TP/FP and caves | Jobs 13 (clip tables) and 15a |
| 16 | **6R route and winter** (R1+R2). **Committed (11 Dec), provisional pick:** Earthroot snow on the ridge road, a cooler Crown Peaks winter, seasonal broadleaf and ground colour, a winter-only Peaks seasonal bed, and both winter animals on snow beside their roads ([review](reviews/JOB_16_6R_ROUTE_WINTER_REVIEW.md)) | `seasonal_surface.gd`, terrain footsteps and appearance, `regional_ambience.gd`, `world_generator.gd` | Before/after captures and frame times | Job 2 matrix |
| 17 | **6R settlement and mount sample** (R3). **Committed (11 Dec, after Job 15), provisional pick:** worker bands kept clear of dressing, a fitted Deer saddle and the fringe off the Hunter's and Shaman's pelts ([review](reviews/JOB_17_6R_SETTLEMENT_MOUNT_SAMPLE_REVIEW.md)) | `settlement_props.gd`, `wildlife_husbandry.gd`, `human_unit_visuals.gd` | Owner approves the sample | Job 2 matrix |
| 18 | **6R and gathering scale-out** (R4+G5). Boar and Triceratops refits, settlement and band camp clearance, and 16 player nodes at eight roadside sites. [Windows closeout](reviews/JOB_18_6R_GATHERING_REVIEW.md) | dressing, saddles, node counts | Budget check and the full 6R suite list, plus `verify_wild_bands` | Job 17, plus the Job 5 playtest |
| 19 | **Battles core** (B0+B1+B2): session mode, points, random fill. **Committed after Job 15a (11 Dec)**: `verify_custom_battles` passes 98 checks, with costs and caps as provisional picks ([review](reviews/JOB_19_BATTLES_CORE_REVIEW.md)) | `game_state.gd`, `battle_points.gd` (new), `battle_fill.gd` (new), `custom_battle_session.gd` (new), `title_screen.gd`, `world_generator.gd` | Campaign save bytes unchanged, and the random-fill sweep passes | — |
| 20 | **Battles playable** (B3+B4): builder UI, battlefield, AI | battle UI, `arena_rules.gd` pattern, benchmark pattern | Player vs CPU and CPU vs CPU both run | [Built](reviews/JOB_20_BATTLES_PLAYABLE_REVIEW.md); Windows verified in [Job 28](reviews/JOB_28_WINDOWS_CLOSEOUT_REVIEW.md) |
| 21 | **Battles results, rematch and cap benchmark** (B5+B6) | results UI, `benchmark_campaign_frames.gd` | Owner sets default and maximum caps from the numbers | [Built](reviews/JOB_21_BATTLES_RESULTS_REVIEW.md); laptop benchmarks in [Job 28](reviews/JOB_28_WINDOWS_CLOSEOUT_REVIEW.md#2--cap-benchmarks). Target desktop GPU timings still owed |
| 22 | **Co-op transport spike** (N0). [Localhost prototype built and verified](design/COOP_TRANSPORT_SPIKE.md) | scratch project | Complete the two-connection ENet test with UPnP, manual forwarding, or an overlay if needed. The owner confirms playtest connectivity. Steam app 480 is optional | Owner's second connection |
| 23 | **Player slots and commander** (N1) | `combat_command_system.gd`, `human_unit*.gd`, `campaign_save.gd`, Inspector and Roster | Solo two-slot harness passes | [Built](reviews/JOB_23_PLAYER_SLOTS_REVIEW.md); Windows verified in Job 28 (35 checks) |
| 24 | **Host-authority seams** (N2), including the band materialise distance and leader proximity checks, which must consider both players | `game_state.gd`, `player_controller.gd`, `player_interaction.gd`, `cave_interior_common.gd`, plus the 71 `get_faction_leader(0)` call sites | Full solo regression suite unchanged. Interiors routed per actor | [Built](reviews/JOB_24_HOST_ACTIONS_REVIEW.md); Windows verified in Job 28 (24 checks) |
| 25 | **Co-op slice** (N3) on localhost, then the internet | slice scene, network layer | Owner go or no-go for full valley (N5) | Jobs 1, 22, 23 and 24 |
| 26 | **Steam relay and invites** (N6), after the owner's co-op playtest | `addons/` GodotSteam, network layer, host and join UI | The N3 tests pass over the Steam relay; owner signs off | Owner co-op playtest, and a Steamworks app ID |
| 27 | **Combat feel** (K0, then K1 after the owner's verdict): Half Sword-style hold-to-manipulate melee | `player_controller.gd`, `player_combat_sweep.gd`, `chieftain_combat.gd`, `player_camera_rig.gd`, `human_unit_visuals.gd`, Preferences | Owner verdict on the K0 feel, then the full combat and cave suites green after K1 | Jobs 4, 5 and 15a (gathering, Bone-Tooth, and boss mechanics land first). **K0 committed (`3edb190`)**: a switchable comparison for fists and the Stone Spear ([review](reviews/JOB_27_K0_REVIEW.md)). K1 waits on Session 11 |
| 28 | **Windows closeout** for Jobs 20, 21, 23 and 24 (no new features). **Committed (`31ed7a3`)** at `3edb190`, in a clean worktree. Results: Custom Battles 175 checks at both scales, player slots 35, host actions 24, campaign save 410, opening cavern 293, and campaign UI at both scales. The Linux failures around Brok and in the UI don't reproduce on Windows. Cap benchmarks: the 1,500-point battles (52 fighters) are the worst case, about 17 fps median on the laptop's integrated GPU. One `custom-3000` run in three stopped mid-sample. [Review](reviews/JOB_28_WINDOWS_CLOSEOUT_REVIEW.md) | docs and reviews only | Windows evidence for Jobs 20–24, and the numbers for the cap decision | — |
| 29 | **Faith deferral (P8), reversible.** `GameData.FAITH_ENABLED := false` hides the Faith UI, stops Faith income, gives neutral patron god and tenet effects, and drops the Faith condition from consecration. Healing, captive recovery, totems and festivals that don't need Faith stay. Saves keep the `faith` key and patron fields. [Spec](SOLO_V1_ROADMAP.md#job-29-p8-faith-deferral-reversible) | `game_data.gd`, `festival_system.gd`, `blessing_effects.gd`, patron god callers, `hud_panels.gd`, `hud_controller.gd`, `faith_drawer.gd`, drawers, `preferences.gd`, `combat_command_system.gd` | No Faith anywhere in a valley start. A pre-deferral save loads, plays a festival day and re-saves. Turning the switch back on restores Faith | **Committed (`02732a9`, 13 Dec).** Gate set green in both switch states apart from the clean-baseline `verify_colony_upkeep` and `verify_equipment_system` failures; the pilot loads a `3edb190` save, plays the festival day and re-saves. [Review](reviews/JOB_29_FAITH_DEFERRAL_REVIEW.md) |
| 30 | **Map board and first route (P1).** Refresh the owner's [Crown Ridges map board](design/crown_ridges_map_board.html) to the current HEAD. Add the Waking Hollow mouth, band homes and Job 18 nodes from a seeded run. Author the route Waking Hollow exit → first camp → wildlife spot → raider encounter from the owner's exported pins. [Spec](SOLO_V1_ROADMAP.md#job-30-p1-map-board-and-first-route) | `world_sites.gd`, `world_generator.gd`, `world_spawners.gd`, valley layout, the board | The four beats walked on one seed in both views, each visible from the one before | The owner's exported route pins (`crown-ridges-planning-pins.json`). **Board and pins done (`9ef8166`):** the owner approved all four pins on 13 Dec; the seed-3012 survey walked the loop in both views. **Route authored (14 Dec):** `WorldLayout.ROUTE_*` holds the four pins; the camp boar herd keeps to the meadow in view of beat 3, and the first nomadic raid on a camp at camp 0 comes up the east lane. `verify_first_route` walks it on seeds 3012, 147, 793 and 2041 and captures each beat in both views; raid types 77, living wilderness 56, wild bands 87, campaign save 416, world systems 277 and opening cavern 293 pass. [A4 handoff](design/job30/A4-handoff.md) |
| 31 | **First-person hands, arms and weapons (P2):** fists, Stone Spear and shield with matched grips, contact that lines up with the visible hit, and no clipping into cave walls. [Spec](SOLO_V1_ROADMAP.md#job-31-p2-first-person-hands-arms-and-weapons) | `first_person_viewmodel.gd`, third-person rig poses, melee clips | A wall-facing strike in the Waking Hollow and an open-field spar, in both views | The Session 11 verdict (clip work), and side job A1's meshes |
| 32 | **Chieftain and tribespeople pilot (P3):** EmberChief and one Brine recruit on the 17-joint rig. CarryBundle, SetBundleDown and CampfireSit are tracked only. [Spec](SOLO_V1_ROADMAP.md#job-32-p3-chieftain-and-tribespeople-pilot) | `crag_born_trial.gd`, `skinned_tribesman_trial.gd`, `human_unit_visuals.gd`, `unit_look.gd`, `villager_portraits.gd` | Creator look, outfit swap, save and cold load keep skin, face and hair. One Brine recruit joins and takes the uniform | Side job A2's rebuilt GLBs. **Pilot merged (`a96e240`, 13 Dec)** behind `--ember-brine --brine-id=<id>`; `verify_ember_brine` covers the creator look, outfit swap, save and cold load. **Owner (14 Dec):** look approved; budget versions at ≤ 2,200 triangles with skin matched to the Creator and Fen-Tidal swatches come before any rollout, and Job 15b's jump and roll clips stay ([brief](design/ASSET_BRIEFS_14_DEC.md#a2r-emberchief-and-brine-on-budget)) |
| 33 | **Environment and creature assets, first slice (P4):** dress camp 0 and the Job 30 route, then Glassfin as one Sunscute-family encounter. [Spec](SOLO_V1_ROADMAP.md#job-33-p4-environment-and-creature-assets-first-slice) | dressing, `settlement_props.gd`, `wildlife_entity.gd`, `game_data.gd` (species) | The dressed route walked in both views, and one Glassfin encounter with frame times | Job 30, side jobs A4 and A5. **Camp 0 slice merged (`2383572`, 13 Dec):** A4 hearth billet and forked hide, emergence facing camp, exit yew fade. **Route dressing (14 Dec):** ten pieces of valley low cover (`SettlementProps.ROUTE_DRESSING`) frame the three legs, six of them on the long third leg; all stay under 0.75 m and 2.5 m off every walking line and sightline. `verify_first_route` 101, solid props 51, Crown Ridges navigation and player gathering 90 pass. **Glassfin waits** on the owner: the A5 pack (checksums pass, 4,696 triangles, Threat/TailSweep/Stomp/Hit/Death) needs its review approved and the species-or-Sunscute-variant call. **Owner (14 Dec):** its own species, at home in Siltfen Marsh, on the route only behind a QA flag for the benchmark; waits on a ≤ 3,000-triangle mesh ([brief](design/ASSET_BRIEFS_14_DEC.md#a5r-glassfin-on-the-apex-budget)) |
| 34 | **Living-world behaviour (P5):** villagers carry, set down, socialise and go to bed. Animals feed, flee and return. Enemies patrol, rest and warn. Fatigue becomes a soft cap that never forces a collapse. [Spec](SOLO_V1_ROADMAP.md#job-34-p5-living-world-behaviour) | `unit_ai_routines.gd`, `npc_brain.gd`, `daily_cycle.gd`, `activity_registry.gd`, `housing_system.gd`, `social_system.gd` | One afternoon-to-night cycle at the dressed camp, then save at dusk and reload. Guided `o4b_pacing` gets past Day 1 | Jobs 30, 32 and 33, side job A3. **First pass (14 Dec):** fatigue is a soft cap (exhausted: half harvest yield, half stamina refill, no XP; nothing is refused); carried cargo shows as logs, stone, a food basket or a hide bundle in the arms (`carry_load.gd`) until it is set down; a hostile band stands, faces and war-cries at 20–32 m before it attacks inside 20 m. `verify_living_world` 29 (carry, drop-off, tired harvest, prey flight and return, band warning, dusk save), living tribe 155, living valley 31, long campaign 23, wild bands 87, campaign save 416 and player gathering 90 pass; guided `o4b_pacing` gets past Day 1 (it sleeps, and steps around ferals that took Interact), though its idle Chieftain can still fall on Day 2. **Waits on Job 32** for its clips (sit at the fire, bed, carry poses), so socialising and bedtime keep the current animations |
| 35 | **NPC and enemy decision AI (P6):** target choice, readable windups, retreat, stuck-path recovery and clear squad orders. [Spec](SOLO_V1_ROADMAP.md#job-35-p6-npc-and-enemy-decision-ai) | `unit_combat_ai.gd`, `tactical_combat.gd`, `combat_command_system.gd`, path recovery in `overhaul_navigation.gd` | The Job 30 raider encounter in both views, and the battle caps measured against Job 28's numbers | Job 34. **First pass (14 Dec):** warriors spread across foes (a foe with more than two attackers costs 1.6 m per extra attacker) and answer whoever attacks their leader; a chase that makes no headway for 2.5 s gives the target up for 6 s; a heavy smash at the tribe marks its landing strip during the windup; a nomadic band routs once half of it is down and the raid ends when the runners are clear; each warrior calls out a squad order, and Charge is a war cry. The Job 30 first raid against four camp spearmen routs in about 75 game seconds with all four standing (captures in both views). `verify_decision_ai` 22, tactical combat 34, NPC melee 30, downed combat 30, combat mobility 111, warband rally 50, raid types 77, custom battles 175, living world 29, wild bands 87 and campaign save 416 pass. Single `-Realtime` cap runs against Job 28: wall median 19.1 / 47.0 / 31.9 ms (Job 28: 14.5–18.0 / 56–59 / 30.2–30.4), wall p95 34.5 / 70.8 / 50.2 (30–36 / 107–115 / 55–59), physics tick median 5.0 / 9.2 / 7.4 (3.8–4.3 / 7.3 / 6.6) and p95 17.1 / 21.8 / 20.0 (20.6–22.7 / 30.7–30.9 / 23–24). The crowd check costs about 1–2 ms of median tick; the slow-frame tails are shorter at every cap. Rival-tribe raids keep their old retreat rules |
| 36 | **Ochre & Bone UI (P7):** the Build menu first, then Title, Create Your Chieftain and the HUD through one shared Theme. It keeps Custom Battle, the POV toggle and both UI scales. [Spec](SOLO_V1_ROADMAP.md#job-36-p7-ochre--bone-ui) | `hud_panels.gd`, `hud_controller.gd`, `fallow_theme.gd`, `build_drawer.gd`, `title_screen.gd`, `awakening_screen.gd`, `campaign_overlays.gd` | Build by button and the B hotkey, with a short and an affordable item. The HUD is back after Esc. The owner reviews Build before the other screens | Job 29, side job A7. **Build menu merged (`a96e240`, 13 Dec)** with `verify_build_focus`. **Owner (14 Dec):** Build approved with three fixes (Place button style, Large-scale category cutoff, description contrast); the other screens follow. **Fixes (`ab866b2`)** and **Title, Create Your Chieftain and HUD (14 Dec):** the light ledger screens get borderless choice rows (sand wash and a red ochre mark for the chosen row), a red ochre primary action and soot secondary actions; the title loses its double frame for a hand-drawn ochre stroke, fresco corners and a red focused row with a chevron; the creator shows its preview over the dotted ritual ring; on the HUD, Build is the one ochre action on the rail and the other drawers are underlined links, and the Chieftain's HP and stamina take the ochre and sand bars. The opening-tutorial gate was flaky whenever a pickup or the subdued feral landed within 4 m of the Weapon Crafting Station, which takes [E] first by design; the probe now skips a pickup that yields nothing and the test carries the feral clear (six of six passes). The theme also passed its font weights under the bare `wght` tag, which Godot 4.3 ignores, so every face drew at the file's ExtraLight default; it now uses `weight` (450 body, 650 bold), and campaign UI at both scales, Build focus, world prompts, the tutorial, Custom Battle and the opening cavern pass with it. **Next:** the Build menu redone to the v2 mockup in its own worktree, with Barlow Semi Condensed headings, for owner approval |

### Notes

- **Solo V1 order (owner, 12 Dec).** Jobs 28–36 run in number order. The [roadmap](SOLO_V1_ROADMAP.md#3-parallel-lanes-and-file-ownership) sets which job owns each shared file, and its [side jobs](SOLO_V1_ROADMAP.md#6-side-jobs-for-asset-agents) A1–A9 run outside the checkout, with no `.gd` or `.tscn` edits. Jobs 31, 32, 33 and 36 integrate an asset pack only after the owner approves its review. Co-op Jobs 22, 25 and 26 wait until after solo V1.
- **Priority.** The opening and gathering go first, because the cavern is in flight and gathering shapes its guide. The creator and Wild Bands come next, then the uniform and art, then 6R, Battles and co-op.
- **Job 27 can move earlier** once Jobs 4 and 5 are in. The later it lands, the more boss and encounter tuning K1 has to redo, so the owner may want it before cavern Phase 6 sign-off.
- **Job 22's remaining internet test can run whenever a second connection is available.** Use the existing [scratch prototype](design/COOP_TRANSPORT_SPIKE.md).
- **Opening tickets replaced.** C4–C7 are superseded by cavern Phases 2–6, as Jobs 3, 4, 7, 14 and 15.
- **Wild Bands placement.** Job 8 follows Job 7a, after Job 7 settles the opening's day-1 camp wanderers and cavern hire. It comes after Job 5, so foraging can target NPC-only nodes. If gathering slips, Job 8 can forage on the current anonymous nodes and switch over in Job 18. Materialising and LOD are part of Job 8, not a later job, because 48 bands (about 165 people) of live skinned units would break the frame budget. The Peaksmen stay out of the creator until Job 12 gives them their own bodies, so nobody founds a Caveman-looking Chieftain. Job 12's clips are small, but it waits for the Job 11 budget check.
- **Joiners from bands** drop their regional whole-body outfit on joining and wear the tribal uniform on their lineage body, like every other member (Job 10).
- **Rooms 1–4 and Job 1.** Rooms 1–4 use Interact gathers that count toward guide step 1. Job 1 keeps loose pickups on Interact, so the two don't conflict. Job 5 then carries the hand-collect versus swing split through the guide.
- **Who writes each shared file is already serial.** The queue order sets who writes `player_controller.gd` and its helpers, the cave interiors and `cave_interior_common.gd`, `world_generator.gd`, `world_spawners.gd`, `solid_props.gd`, `campaign_save.gd`, `game_state.gd`, `awakening_guide.gd` and the visual rig files.

## Delivered jobs

1. **Job 1, Gathering spike (G0+G1).** Unblocked now that cavern Phase 1 is committed.
   - **Scope:** one player tree and one rock at camp 0, swing harvesting through the contact window, `GameState.harvest_player_node()`, the optional `player_resource_nodes` save key, the NPC-only marking, and the first slice of `verify_player_gathering`.
   - **Must pass:** the cave and combat suites, plus `verify_opening_cavern`. `_spawn_resource_cluster` now has an `opening` flag (`world_generator.gd`), so cave-start resources must stay as they are.
   - **Status (6 Dec): implemented, with the owner's follow-up (solid props and clear building footprints) folded in.** The owner will playtest after a couple more phases, so Job 3 and Job 2 go ahead first. See the delivery notes below.
2. **Job 2, 6R audit harness (R0).** Tools only: same-seed captures in both views and all four seasons, with surface, ambience and frame-time logs, and a draft keep/rework/remove matrix.
   - **Status (7 Dec): harness built; matrix drafted for owner sign-off.** `capture_overworld_audit.gd` writes 78 frames from 12 stations, with `audit_log.csv` and `matrix_evidence.md`. The draft verdicts and findings are in the [6R audit matrix](design/6R_AUDIT_MATRIX.md). One finding changes the plan: Splitstone and Embercrest have no snow biome, so the snow stations moved to the Crown Peaks snowline. The audit also fixed a wildlife hit-zone bug after model unload.
3. **Job 3, Cavern Phase 2.** Rooms 1–4. Unblocked: playtest A passed with no layout changes. Recommended order is Job 1, then Job 3, then Job 2, because the opening goes first.
   - **Status (7 Dec): implemented.** The rooms are built as follows:
     - Room 1: three hand gathers that count toward the harvest goal.
     - Room 2: a whelp for fists, guard and the pebble throw.
     - Room 3: the Fallen Hunter's spear and shield, plus a hide target for the javelin.
     - Room 4: two gallery hyenas.

     Every prompt works by button and by hotkey. Tutorial foes leave no Food or XP. Third-person strikes on foot now pitch down to low animals that a flat swing would miss. `verify_opening_cavern.gd` passes 128 checks. See [Phase 2 as built](design/OPENING_CAVERN_DESIGN.md#phase-2-as-built).

4. **Job 4, Cavern Phase 3.** Bone-Tooth and his loot, following the design's §4: the existing human rig and gear, with O18 combat on his side.
   - **Status (7 Dec): implemented, awaiting Owner playtest B** ([review](reviews/JOB_4_BONE_TOOTH_REVIEW.md)). The work covers:
     - the den threshold checkpoint and its retry
     - his spear-thrust tell and recovery, the shield bash that breaks a guard, and the low-health stagger
     - his non-lethal defeat, flee and unload, the one-time Level 2, the gate, and the bundle of 5 Food and a hide
     - the optional `loot_taken` save key

     Interact still reaches the cavern through `player_interaction.gd` unchanged. Hollow Jaw is untouched, and the captive stays a stand-in for Job 7. `verify_opening_cavern.gd` passes 188 checks. See [Phase 3 as built](design/OPENING_CAVERN_DESIGN.md#phase-3-as-built).

5. **Job 5, Gathering completion and first-person fists (G2, G3 and G4).**
   - **Status (8 Dec): implemented, awaiting the owner playtest** ([review](reviews/JOB_5_GATHERING_AND_FP_FISTS_REVIEW.md)). The work covers:
     - the Interact split: `can_hand_collect` and `can_swing_harvest`, no more Interact harvesting of seeded trees, rocks and flint, and no `closer_resource` steal from a feral
     - five loose pickups at camp 0 (pn:2–pn:6: sticks, stones, a flint nodule), collected by hand through the harvest authority and respawning after 36 or 72 hours
     - the guide's hand-or-swing target, the `[E] Gather` and `[LMB] Swing` prompts and the launch message
     - the tree's shake, notch, topple and stump, the rock's chips and rubble, the regrow, felled art kept through season swaps, and respawn on the clock, at midnight, after sleep and on restore
     - sculpted first-person fists and an upper arm from each elbow back past the camera
     - `verify_player_gathering` at 88 checks, a `verify_campaign_save` round trip for the new ids, fist and arm checks in `verify_first_person_pov`, and the opening verifiers moved to the new gathering

     See the [Job 5 delivery notes](design/GATHERING_AND_6R.md#job-5-delivery-notes-8-dec-g2-g3-and-g4).

6. **Job 6, Create Your Chieftain and voices (C1 and C3).**
   - **Status (8 Dec): committed (`333b115`); the owner approved the screen and the voice groups.** A follow-up commit makes the other party answer 0.5 s after the Chieftain ([review](reviews/JOB_6_CREATE_YOUR_CHIEFTAIN_REVIEW.md)). The work covers:
     - the renamed screen, with lineage, body, voice and Preview Voice, then the names, and the gameplay rig as its preview
     - the `profile` argument from the screen to `start_new_campaign`, and the leader's chosen gender, body and voice
     - the optional `body_variant` and `voice_id` unit save fields
     - the `voice_interact_a`, `_b` and `_c` take groups, and the Chieftain's voice at negotiation and food offers

     Skin tone, face and starter attire came with Jobs 10 and 13 ([Job 13 review](reviews/JOB_13_SKIN_FACE_PORTRAITS_REVIEW.md)), and the first-hire line with Job 7. See [C1 and C3 as built](design/CHIEFTAIN_CREATOR.md#tickets).

Job 1, Job 2 and Job 5 delivery notes are in [GATHERING_AND_6R.md](design/GATHERING_AND_6R.md#delivered).

## Job 7a downed combat verification and refactor

Job 7a ran early, before Job 4, as a behaviour-preserving cleanup. Commits, line counts and the full gate are in [REFACTOR.md](REFACTOR.md#v1-refactor-before-wild-bands).

- **Downed combat verification: done** (`9bd0f19`). The clean-stab and Pelt Mantle flakes came from random spawn stats and the random hit-stun roll, not a gameplay defect. The fixtures now use fixed stats and controlled damage, and the suite passed 3 of 3. [Downed combat follow-up](REFACTOR.md#downed-combat-follow-up)
- **PlayerController refactor: done** (`45da2be`). Interact routing, prompts and inspection are in `player_interaction.gd`; swing contact, cleave and aim are in `player_combat_sweep.gd`.
- **WorldGenerator and SolidProps refactor: done** (`93e0307`). Spawns are in `world_spawners.gd`; SolidProps owns node footprint registration, standing state, clearing and Build checks.
- **Shared cave helpers: done** (`d4d0607`). `cave_interior_common.gd` serves both interiors; the torch loan, room states and v5 fields are unchanged.
- **Post-Job 7 re-check: green (9 Dec).** The full gate passed on the Job 7 tree, with Job 7's button and hotkey routes and warm and cold loads in every room. The captive's Interact enters through `player_interaction.gd`, and `player_controller.gd` is unchanged. One chieftain_combat run flaked 2 of 73 and passed unchanged on re-run. [Results](reviews/JOB_7_CAVERN_PHASE_4_REVIEW.md#gate-suites)
