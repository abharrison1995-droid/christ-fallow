# Christ Fallow · Solo V1 queue

23 December 2026 · Gameplay baseline `487d5f5` on local `overhaul`

**Next up is owner playtest sign-off.** The [numbered job ledger](archive/v1-completed/V1_QUEUE_JOBS_1_37.md) and [Solo track record](archive/v1-completed/SOLO_TRACKS.md) hold the completed work and its verification evidence. Co-op and Faith remain deferred.

## 1. Active Solo V1 open work

1. **Playtest and fix pass.** Run [sessions 1–16](PLAYTESTS.md#sessions) on the current build. Record owner decisions on Uniform B, the [6R matrix](design/6R_AUDIT_MATRIX.md), band rates, army caps and Brok’s voice. Include the new Arena and Pack flows. Group findings into one owner-reviewed fix plan, retest affected sessions and record the verdicts.
2. **Art and lore as selected by the owner.** Keep the current side markers until replacement art reads clearly at 720p in a 30v30 battle. Explore a bone, dinosaur head, arrowhead, thunderbolt and Christian cross in place of the orange gem and red triangle. Other options include the [character kit](design/CHARACTER_KIT.md), [legacy building budgets](design/SETTLEMENT_ASSET_OVERHAUL.md), Cinderjaw and [Crown Ridges lore](design/worldbuilding/WORLDBUILDING_PLAN.md). Preserve stable IDs and Save v5 when changing display names.
3. **Job 38, final content pass.** Wave 1 is integrated. Complete the [audio review](design/AUDIO_PIPELINE.md), listening page, remaining physical cues, names and provenance. Verify OGG music and ambience, in-game transitions, audio tests and size budget.
4. **Windows and release.** Run the [Forward+ gates](VERIFICATION.md) against the release candidate including all changes since the last Windows evidence. Package Windows x64, run all three smoke tests and record the hash before RC tagging.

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
| Grand Arena and Sandbox | [GRAND_ARENA.md](design/GRAND_ARENA.md), [Sandbox](reviews/Q3C_COMBAT_SANDBOX.md) |
| Gathering and inventory | [Q5A](reviews/Q5A_GATHERING.md), [Q5B](reviews/Q5B_PACK.md) |
| Worldbuilding | [Crown Ridges atlas and worksheets](design/worldbuilding/WORLDBUILDING_PLAN.md) |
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
- [x] `assets/` under 200 MB release target (146.02 MB at `487d5f5`) and `check_binary_budget.ps1` clean.
- [x] **Q1–Q5 Solo V1 feature tracks** completed and verified (Battle Readability & Enemy Scaling, Ranged Debris/Animations & Smarter Combat AI, Grand Settlement Arena & Combat Test Sandbox, Pre-Fight Arena Cinematic, Resource/Fiber Overhaul & Physical Gathering, Chieftain Personal Inventory).
- [ ] Owner combat & campaign playtests complete ([PLAYTESTS.md](PLAYTESTS.md)), provisional picks confirmed, and fix pass landed.
- [x] [Combat Polish](reviews/COMBAT_POLISH.md) and [Performance Spikes](reviews/PERFORMANCE_SPIKES.md) merged. Monitor first-use stalls during playtests.
- [x] Minimal Wave 1 audio integrated separately at `36f5fc8`.
- [ ] Job 38 (Music & sound overhaul) completed with OGG music/ambience and `verify_audio_system` green.
- [ ] Windows Forward+ verification pass green across gate sets (including Save v5 legacy/cold loads and Custom Battle caps).
- [ ] Packaged Windows x64 RC build with 3/3 smoke tests passed, SHA-256 recorded, and `overhaul` tagged as RC.
