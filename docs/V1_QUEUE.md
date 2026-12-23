# Christ Fallow active V1 queue

**Last updated:** 23 December 2026 · **local `overhaul` after Performance Spikes**

All 37 numbered V1 jobs (**Jobs 1–37**, asset side jobs **A1–A10**) and the 22 Dec 2026 stabilisation, diagnostics, controls, Iron & Oxblood UI, and Active Ragdoll / Option B combat passes are **complete and merged on `overhaul`**. The full historical ledger for Jobs 1–37 is archived in [V1_QUEUE_JOBS_1_37.md](archive/v1-completed/V1_QUEUE_JOBS_1_37.md) alongside [SOLO_V1_ROADMAP.md](archive/v1-completed/SOLO_V1_ROADMAP.md) and [COMBAT_K1_31A_PLAN.md](archive/v1-completed/COMBAT_K1_31A_PLAN.md).

This document tracks **only what remains open** for Solo V1 and what is deferred to post-V1.

---

## 1. Active Solo V1 open work

| Priority / ID | Work item | Spec / reference | Current status & acceptance |
| --- | --- | --- | --- |
| **Q1 — Battle Readability & Enemy Scaling** | Distinct tribe colors, nameplate styles, and overhead battle side pips/chevrons for clear side identification in large fights; unified enemy `Lv. X` levels and scaling difficulty across Wild Bands, Nomadic Raids, Rival Tribes, Wildlife, and Arena (scaling stats, gear tier, and tactical AI skill) | [TEXT_AND_PROMPTS.md](design/TEXT_AND_PROMPTS.md), [WILD_BANDS.md](design/WILD_BANDS.md), [CUSTOM_BATTLES.md](design/CUSTOM_BATTLES.md) | **[Q1 approved, 23 Dec 2026](reviews/Q1_READABILITY_SCALING.md).** Future art pass — replace the orange gem and red triangle with custom tribe emblems. Explore a bone, dinosaur head, arrowhead, thunderbolt and Christian cross. Keep the silhouettes easy to distinguish in a 30v30 fight at 720p. |
| **Q2 — Ranged Debris/Animations & Smarter Combat AI** | Capped/pooled ground projectile debris (stuck arrows, planted javelins, resting sling stones + impact dust) and smoother slinger/bow/javelin animations; smarter melee AI using rank-scaled dodge-rolls, jump-strikes, wider engagement arcs, and flank-orbit spacing so large fights stay dynamic rather than clumping | [PHYSICAL_COMBAT.md](design/PHYSICAL_COMBAT.md), [COMBAT_MOBILITY.md](design/COMBAT_MOBILITY.md) | **[Q2 approved, 23 Dec](reviews/Q2_RANGED_AI.md).** Rally passed all 50 checks. Four rendered 3,000-point runs peaked at 16.09–18.43 ms after loading-screen warmup. Ranked decisions are staggered inside 25 m. |
| **Q3 — Grand Settlement Arena & Combat Test Sandbox** | Grand Arena with a 32 m clear fighting floor and ten-stage single-player Gauntlet (1v1–1v3, bosses at 3, 6, 9 and 10). Solid walls and two lockable gates within the 1,300-triangle budget. **Arena Master NPC** dialogue (`DialogueBox`) to enter **Participate** (locked inside until bout ends) or **Spectate**; non-lethal friendly exhibitions (any tribesman vs. tribesman or tamed mount, or Chieftain vs. either, awarding fun/XP without permanent death); **Combat Test Sandbox** reachable both from the Arena Master NPC in-campaign and directly from the Title / Custom Battle menu to spawn exact opponents/mounts/loadouts for solo testing | [CUSTOM_BATTLES.md](design/CUSTOM_BATTLES.md), [SETTLEMENT_ASSET_OVERHAUL.md](design/SETTLEMENT_ASSET_OVERHAUL.md) | **[Q3A approved](design/GRAND_ARENA.md).** [Q3B gameplay merged](reviews/Q3B_GRAND_ARENA.md). [Q3C sandbox merged](reviews/Q3C_COMBAT_SANDBOX.md). Promotion requires `verify_settlement_triangles.py`, `verify_arena_trials`, and containment/non-lethal KO checks; zero campaign save pollution from Title sandbox entry. |
| **Q4 — Pre-Fight Arena Cinematic** | Boss entrances include flying mount arrivals, dismounts, poses and overhead names. [Squad introductions](design/GRAND_ARENA.md) show both teams with their leads in front. Pan across Team A then Team B with Iron & Oxblood announcement banners while each lead performs `v2/Emote_WarCry` (or `animal_roar` for mounts) and teammates cheer/ready weapons, then close the gates and hand over control (`Esc`/`Space` skip, respects `reduced_motion`) | [CUSTOM_BATTLES.md](design/CUSTOM_BATTLES.md), `festival_cutscene.gd` | **[Q4 merged at `0c5bcd3`](reviews/Q4_ARENA_INTRO.md).** Clean camera/input/HUD restoration on normal finish, skip, and teardown. |
| **Q5A — Resource Roster (incl. Fiber & Obsidian) & Physical Gathering** | Finalise canonical resource roster (`Food`, `Wood`, `Stone`, `Flint`, `Hide`, `Bone`, **`Fiber`** for clothing/cordage/building roofs, and **`Obsidian`** for late-tier gear) with matching Iron & Oxblood HUD icons and one unified crafting/building cost pass; add swing-minable `PLAYER_FLINT` outcrops and harvestable Fiber plants; breaking down trees, boulders, and flint veins drops **physical ground pieces** picked up via **tap `[E]`** (single) or **hold `[E]`** (sweep nearby pieces), paired with dedicated 3P/1P chop, mine/chip, forage, and pickup animations | [GATHERING_AND_6R.md](design/GATHERING_AND_6R.md), `player_gathering.gd`, `game_data.gd` | **[Q5A merged at `39107f6`](reviews/Q5A_GATHERING.md).** Up to 64 loose pieces persist in optional v5 data. Inventory remains in Q5B. |
| **Q5B — Chieftain Personal Inventory (Stacks, Gear, Consumables & Loot)** | Personal Chieftain inventory UI in the Iron & Oxblood theme (accessible in the unified `[Tab]` Hub / quick key) storing stacked resources, weapons, armour, consumables, and cave/hunt/raid loot; supports direct equip/consume, stack split/drop, and fast **Deposit to Tribe / Storage Mound** transfer into shared settlement stockpiles | [IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md](reviews/IRON_OXBLOOD_UI_AND_CONTROLS_REVIEW.md), `equipment_controls.gd`, `campaign_save.gd` | **[Q5B merged at `0cb8a3d`](reviews/Q5B_PACK.md).** Optional `chieftain_inventory` v5 save key (legacy saves load cleanly); tested across `1280×720`, `1600×900`, and `1920×1080` (`100%`/`110%`) plus menu stuck-state guards. |
| **Combat Polish** | Hands-on playtest of merged `fddf480` build (Option B fists/rig + Active Ragdoll + Iron & Oxblood UI + Controls); tune weapons/grips if needed; Active Ragdoll follow-ups (soften sideways folded-leg recovery blend pull; evaluate optional asymmetric knee/elbow fall limits) | [PHYSICAL_COMBAT.md](design/PHYSICAL_COMBAT.md), [ACTIVE_RAGDOLL_INVESTIGATION_REVIEW.md](reviews/ACTIVE_RAGDOLL_INVESTIGATION_REVIEW.md) | Core K1a–K1j + Active Ragdoll + Option B fists merged (`1,179` combined checks pass). [Sideways recovery merged at `d772605`](reviews/COMBAT_POLISH.md). Ready for owner playtest (`tools/Play Combat.cmd` or live campaign) to guide next tuning pass. |
| **Perf Spikes** | Investigate occasional `58–105 ms` single-frame spikes observed in Linux desktop runs (`custom-600`, `chieftain-melee`) | [LINUX_BASELINE_2026_12_22.md](reviews/LINUX_BASELINE_2026_12_22.md), [PERFORMANCE.md](PERFORMANCE.md) | [First-use stalls · merged locally](reviews/PERFORMANCE_SPIKES.md). Compare default runs with long samples through first contact and casualties. |
| **Playtest Sign-Off** | Run [PLAYTESTS.md](PLAYTESTS.md) sessions and confirm or change provisional picks (Uniform B, 6R audit matrix, band-life rates, desktop Custom Battle army caps, Brok voice take) | [PLAYTESTS.md](PLAYTESTS.md), [6R_AUDIT_MATRIX.md](design/6R_AUDIT_MATRIX.md) | Open for owner playtest; fold findings into one focused fix pass. |
| **Art & Lore** *(owner-prioritized)* | Modular [Character Kit](design/CHARACTER_KIT.md) (C0–C5 proposed); remaining legacy >1,300-triangle buildings ([SETTLEMENT_ASSET_OVERHAUL.md](design/SETTLEMENT_ASSET_OVERHAUL.md)); held creature packs (Cinderjaw); owner's human-written lore and display names (preserving internal IDs and Save v5) | [CHARACTER_KIT.md](design/CHARACTER_KIT.md), [SETTLEMENT_ASSET_OVERHAUL.md](design/SETTLEMENT_ASSET_OVERHAUL.md) | Unscheduled until prioritized by owner. New/reworked settlement props must pass `verify_settlement_triangles.py` (≤ 1,300 triangles; +10% tolerance max). |
| **Job 38 (LAST)** | **Music and sound overhaul:** full cue audit on a listening page, replace placeholder WAV music with OGG, rename agent-named cues, and add physical K1 impact/shield/rock/wall/grab/kick/fall sounds | [AUDIO_PIPELINE.md](design/AUDIO_PIPELINE.md) | Intentionally held until combat, world, and UI stop changing so audio is scored once. Must pass `verify_audio_system` and keep music/ambience as OGG. |
| **Windows & Release** | Windows Forward+ verification pass for 22 Dec Linux-verified commits (`819c227..fddf480`), packaged Windows x64 RC build, and 3/3 packaged smoke tests | [VERIFICATION.md](VERIFICATION.md) | Linux suites are green; Windows execution evidence is still required before claiming Windows parity or tagging Solo V1 RC. |

---

## 2. Frozen / deferred until after Solo V1

| ID / System | Scope | Spec / review |
| --- | --- | --- |
| **Jobs 22, 25, 26 — Co-op & GodotSteam** | Real two-connection ENet transport test (N0), co-op vertical slice (N3), full valley co-op (N5), Steam relay & invites (N6) | [COOP_AND_COMBAT_FEEL.md](design/COOP_AND_COMBAT_FEEL.md), [COOP_TRANSPORT_SPIKE.md](design/COOP_TRANSPORT_SPIKE.md) |
| **Faith System** | Re-enable `GameData.FAITH_ENABLED` and finish Faith progression/UI once designed (currently cleanly hidden; saves preserve fields) | [JOB_29_FAITH_DEFERRAL_REVIEW.md](reviews/JOB_29_FAITH_DEFERRAL_REVIEW.md) |
| **Dialogue Manager** | Deferred until narrative branching complexity outgrows native `dialogue_box.gd` | [THIRD_PARTY_EVALUATION_PLAN.md](archive/v1-completed/THIRD_PARTY_EVALUATION_PLAN.md) |
| **Rival Human-Led Tribes** | Post-co-op expansion | — |

---

## 3. Active design specs

Living technical and design specs under `docs/design/`:

| Area | Spec |
| --- | --- |
| Physical combat & K1 north star | [PHYSICAL_COMBAT.md](design/PHYSICAL_COMBAT.md) |
| Combat mobility & boss mechanics | [COMBAT_MOBILITY.md](design/COMBAT_MOBILITY.md), [BOSS_MECHANICS.md](design/BOSS_MECHANICS.md) |
| Opening cavern (The Waking Hollow) | [OPENING_CAVERN_DESIGN.md](design/OPENING_CAVERN_DESIGN.md) |
| Gathering, 6R overworld & Wild Bands | [GATHERING_AND_6R.md](design/GATHERING_AND_6R.md), [6R_AUDIT_MATRIX.md](design/6R_AUDIT_MATRIX.md), [WILD_BANDS.md](design/WILD_BANDS.md) |
| Chieftain creator, outfits & character kit | [CHIEFTAIN_CREATOR.md](design/CHIEFTAIN_CREATOR.md), [OUTFIT_BODIES_V2.md](design/OUTFIT_BODIES_V2.md), [CHARACTER_KIT.md](design/CHARACTER_KIT.md) |
| Custom Battles | [CUSTOM_BATTLES.md](design/CUSTOM_BATTLES.md) |
| Text legibility & prompts | [TEXT_AND_PROMPTS.md](design/TEXT_AND_PROMPTS.md) |
| UI source pack (Iron & Oxblood) | [christ_fallow_iron_and_oxblood_complete_pack.zip](design/ui/christ_fallow_iron_and_oxblood_complete_pack.zip) |
| Asset budgets & overhauls | [SETTLEMENT_ASSET_OVERHAUL.md](design/SETTLEMENT_ASSET_OVERHAUL.md), [ENVIRONMENT_ASSET_OVERHAUL.md](design/ENVIRONMENT_ASSET_OVERHAUL.md), [ASSET_SPACE_REDUCTION.md](design/ASSET_SPACE_REDUCTION.md) |
| Music & sound (Job 38) | [AUDIO_PIPELINE.md](design/AUDIO_PIPELINE.md) |
| Co-op (post-Solo-V1) | [COOP_AND_COMBAT_FEEL.md](design/COOP_AND_COMBAT_FEEL.md), [COOP_TRANSPORT_SPIKE.md](design/COOP_TRANSPORT_SPIKE.md) |

---

## 4. Solo V1 release checklist

- [x] Jobs 1–37, A1–A10, Linux baseline (`819c227`), optional Debug Draw 3D (`af99094`), Controls overhaul & unified Tribe Hub (`28749c9`), Iron & Oxblood UI (`189c0df`), and Active Ragdoll + Option B combat (`fddf480`) merged on `overhaul`.
- [x] Faith cleanly deferred (`GameData.FAITH_ENABLED := false`), legacy saves loading, and Faith restorable via `--faith-enabled`.
- [x] `assets/` under 200 MB release target (`130.34 MB`) and `check_binary_budget.ps1` clean.
- [ ] **Q1–Q5 Solo V1 feature tracks** completed and verified (Battle Readability & Enemy Scaling, Ranged Debris/Animations & Smarter Combat AI, Grand Settlement Arena & Combat Test Sandbox, Pre-Fight Arena Cinematic, Resource/Fiber Overhaul & Physical Gathering, Chieftain Personal Inventory).
- [ ] Owner combat & campaign playtests complete ([PLAYTESTS.md](PLAYTESTS.md)), provisional picks confirmed, and fix pass landed.
- [ ] Single-frame spike investigation resolved or accepted.
- [ ] Job 38 (Music & sound overhaul) completed with OGG music/ambience and `verify_audio_system` green.
- [ ] Windows Forward+ verification pass green across gate sets (including Save v5 legacy/cold loads and Custom Battle caps).
- [ ] Packaged Windows x64 RC build with 3/3 smoke tests passed, SHA-256 recorded, and `overhaul` tagged as RC.
