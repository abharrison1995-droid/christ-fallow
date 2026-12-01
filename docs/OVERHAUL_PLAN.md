# Christ Fallow — Overhaul Implementation Plan

**Status: drafted and reviewed with the owner on 24 November 2026, then amended after a read-only review. The [pre-O0 questions and review decisions](archive/OVERHAUL_O0_O10.md#before-o0-starts) are answered.** **Progress on 30 November 2026:** O0 (`overhaul-o0`), [O1](#o1--world-layout-sketch-gate-g1), [O2](#o2--terrain-navigation-and-camera-engine), [O3](#o3--playable-blockout-gate-g2) (`overhaul-o3`, Gate G2 approved), [O13](#o13--caveman-voices-and-weapon-knockback), [O4a](#o4a--progression-rules) (`overhaul-o4a`), [O4b](#o4b--world-economy) (`overhaul-o4b`), [O5](#o5--combat-overhaul) (`overhaul-o5`, `C6` 60 fps battle gate), [O6](#o6--map-ui) (`overhaul-o6`), [O7](#o7--world-systems-and-content) (`overhaul-o7`), [VS](#vs--vertical-slice-gate-gv), [O8](#o8--asset-addition-and-overhaul-gallery-ga), [O9](#o9--building-overhaul-gallery-gb), and [O10](#o10--world-dressing-gate-g3) (`overhaul-o10`, Gate G3 approved with owner-accepted W30 exception) are complete on `overhaul`. [O11](#o11--mounted-units) Steps 1–2 (`18d9766`), the Day 2 wipe-out fix (`373044e`), and UI/UX v2 (`7e79aab`) are also landed on `overhaul`, Step 3 adds the new wildlife. Steps 4–8 add bonded riders, the Riders squad, large-mount navigation, mounted combat and chieftain flight. Step 9 adds sky scouts. Step 10 adds rival cavalry. Step 11 checks mounted saves. Step 12 measures mounted battles and travel. This leaves the O11 owner gates and [O12](#o12--integration-and-release) ahead of the proposed post-overhaul phases. Post-overhaul **Phases O17–O18** ([Opening & Feral Recruitment Overhaul](OPENING_OVERHAUL.md), [Tactical Combat Overhaul](COMBAT_OVERHAUL.md)) are prioritized immediately after O12, followed by **Phases O14–O16** ([Living Tribe](LIVING_TRIBE.md), [Living Valley](LIVING_VALLEY.md), Living Wilderness), all formalized at the end of this plan as **Proposed / Deferred** pending owner review. Record progress against each step here and in the [engineering handoff](HANDOFF.md#resume-development).

The plan turns the four confirmed interviews and three added phase requirements into ordered, verifiable work. [Overhaul brief](CURRENT_FEATURES.md#overhaul-discovery) · [Agent guide](../AGENTS.md) · [Roadmap](ROADMAP.md)

## Decision references

Decisions are cited by topic letter and number from the brief.

| Prefix | Source | Count |
| --- | --- | ---: |
| **M** | [Map UI decisions](CURRENT_FEATURES.md#map-ui-interview-decisions) | 26 |
| **W** | [World and environment decisions](CURRENT_FEATURES.md#world-and-environment-interview-decisions) | 41 |
| **P** | [Progression and settlement decisions](CURRENT_FEATURES.md#progression-and-settlement-interview-decisions) | 27 |
| **C** | [Combat decisions](CURRENT_FEATURES.md#combat-interview-decisions) | 19 |

The owner also required a building overhaul phase (P24), an asset addition and overhaul phase (P25), and a dedicated mounted-units phase (P26). These are listed under [plan requirements](CURRENT_FEATURES.md#overhaul-discovery).

## Finish line

The overhaul is complete when every gate below passes and the owner has approved every gallery.

| Gate | Measure | Source |
| --- | --- | --- |
| World performance | 60 fps at 1600×900, default settings, AMD host. Measured in a fully grown home settlement, a battle between two colonies, and travel between regions with no hitch over 50 ms. | W30 |
| Battle performance | A 30-versus-30 battle at 60 fps, with full contact fidelity within about 25 m of the camera or chieftain. | C6 |
| Travel | Near rivals about 5 minutes away on foot, far rivals about 8, and rival neighbours 8–10 minutes apart. At least two distinct routes between every pair of colonies. | P9, W7, W18 |
| Pacing | A starting settlement by the end of day 1, a small warband by days 3–4, the first mount around day 10, and a large army around day 25. Level 12 after about 40 game days (12–15 hours), and with O11 Level 14 after about 53 (18 hours). | P1, P11 |
| Map readability | Three timed tasks: find a route, tell explored from unexplored and last-known from live, and tell a waypoint from a rally. Each runs at 90% and 110% UI scale and at 1280×720, 1600×900, and 1920×810. | M25 |
| Owner approval | Every layout, blockout, dressing, asset, and building gallery has been approved. | W26, W28, P25 |

## Working rules

- Follow the [continuation protocol](ROADMAP.md#agentic-continuation-protocol) and the [engineering conventions](../AGENTS.md#godot-43--repo-engineering-conventions). Use preloaded helpers without `class_name`, explicit types on `Variant` reads, and `remove_child` before `queue_free`.
- Each phase ends with a committed checkpoint, a recorded verification command, and its result. Throwaway spikes stay on their own branches. Only the measured outcome and the decision are recorded in [PERFORMANCE.md](PERFORMANCE.md).
- Keep proposed work and verified results visibly separate in every plan document. When a phase changes a player entry point or moves a responsibility, update [AGENTS.md](../AGENTS.md) in the same change.
- Use the new save version only. Each new persistent field gets validation in [CampaignSave](../scripts/core/campaign_save.gd) and a missing-field default, so saves taken during the overhaul keep loading as fields are added. The expected fields are listed under [version 5 save fields](#version-5-save-fields).
- **Branch ownership.** Gameplay work lands on `overhaul`. A parallel asset agent works on `overhaul-assets`, cut from `overhaul`, and owns `assets/`, `tools/assets/`, `tools/audio/`, and the asset documents. It never edits `scripts/`, scenes, or gameplay data. Owner-approved asset batches merge into `overhaul` at phase checkpoint tags. [Asset brief](../tools/assets/OVERHAUL_ASSET_BRIEF.md)
- **Test time.** The 20-minute day and long walks make real-time waiting impractical. Verifiers use the O0 time harness to advance game days, and they derive route times from navigation path length. Only a few sample walks run in real time.

### Approval galleries

Agents give the owner **many visual examples** at every approval point (W26, W28, P25). Each gallery is a private, commentable page that the owner can open and annotate. The repository keeps the source captures under `captures/` (ignored by Git), and the agent records the gallery link and the owner's verdict in this plan.

| Gallery | Required contents |
| --- | --- |
| **G1 — Layout sketch** | 3–4 alternative layouts drawn as top-down maps in the hide-and-ochre style, with route and travel-time overlays and close-ups of each region. |
| **G2 — Playable blockout** | Top-down and eye-level captures of every region and main route, timed walk results, and before-and-after images for every revision. |
| **G3 — Dressing** | Reference or mood images for each region before dressing starts. Afterwards, at least six in-game captures per region: command zoom, first person, a long vista, and dusk or night. |
| **GA — Asset batches** | Concept, blockout, and final images for each asset batch, with turntables for creatures and buildings. |
| **GA-V — Voices** | Every "uga", "booga" and hit-grunt take, playable on the page and also heard at each body pitch. The owner picks the takes to keep. |
| **GB — Buildings** | Each building family in every lineage dressing kit and regional material, at all four damage stages. |

A gallery passes only on the owner's explicit approval. Requested changes go back as a new revision with before-and-after images.

## Phase overview

```mermaid
flowchart LR
  O0[O0 Foundations and spikes] --> O1[O1 Layout sketch G1]
  O1 --> O2[O2 Terrain and navigation engine]
  O2 --> O3[O3 Playable blockout G2]
  O3 --> VS[VS Vertical slice GV]
  O4a --> VS
  O5 --> VS
  O8 --> VS
  VS --> O10
  O1 --> O6
  O0 --> O4a[O4a Progression rules]
  O3 --> O4b[O4b World economy]
  O4a --> O4b
  O0 --> O5[O5 Combat overhaul]
  O3 --> O6[O6 Map UI]
  O3 --> O7[O7 World systems and content]
  O1 --> O8[O8 Assets GA]
  O8 --> O9[O9 Building overhaul GB]
  O7 --> O10[O10 World dressing G3]
  O8 --> O10
  O9 --> O10
  O5 --> O11[O11 Mounted units]
  O0 --> O13[O13 Caveman voices and knockback]
  O13 -.-> O5
  O4b --> O11
  O6 --> O12[O12 Integration and release]
  O10 --> O12
  O11 --> O12
  O12 --> O17["O17 Opening & Feral Recruitment (Proposed)"]
  O12 --> O18["O18 Tactical Combat Overhaul (Proposed)"]
  O17 --> O14["O14 The Living Tribe (Proposed)"]
  O18 --> O14
  O14 --> O15["O15 The Living Valley (Proposed)"]
  O15 --> O16["O16 The Living Wilderness (Deferred)"]
```

| Phase | Depends on | Can run alongside | Owner gate |
| --- | --- | --- | --- |
| O0 Foundations and spikes | — | — | Technology choices |
| O1 Layout sketch | O0 | O4a, O5 | **G1** |
| O2 Terrain and navigation engine | O1 | O4a, O5, O8 concept work | — |
| O3 Playable blockout | O2 | O4a, O5, O8 | **G2** |
| VS Vertical slice | O3, plus the slice's parts of O4a, O5, O6, and O8 | O4b, O7 | **GV** |
| O4a Progression rules | O0 | O1–O3, O5 | Pacing review |
| O4b World economy | O3, O4a | O6, O7 | Pacing review |
| O5 Combat overhaul | O0 | O1–O4 | Layout B approved and C6 passed. |
| O6 Map UI | O1 renderer, O3 terrain | O4b, O7, O8 | Map acceptance tasks |
| O7 World systems and content | O3 | O4b, O6, O8 | — |
| O8 Asset addition and overhaul | O0 contracts for layout-independent batches. G1 for region-specific batches. | All phases | **GA** per batch |
| O9 Building overhaul | O8 kit conventions, O2 placement | O6, O7 | **GB** |
| O10 World dressing | O7, O8, O9 | O11 | **G3** |
| O11 Mounted units | O5, O4b, and its own interview | O10 | Mounted design approval |
| O12 Integration and release | All O0–O11, O13 | — | Release approval |
| O13 Caveman voices and knockback | O0. Lands before O5. | O1–O4a, O8 | **GA-V** voice takes, knockback table |
| O17 Opening & feral recruitment *(Proposed)* | O12 (prioritized ahead of O14) | O18 | Opening pacing & feral recruitment review |
| O18 Tactical combat overhaul *(Proposed)* | O12 (prioritized ahead of O14) | O17, Asset batch `GA-C` clips | Combat feel & 30v30 budget gate |
| O14 The Living Tribe *(Proposed)* | O4a, O4b, O5, O9, O13, O17–O18 | Asset batch `GA-L` clips | Living Tribe design & slice gates |
| O15 The Living Valley *(Proposed)* | O14A, O14E, O4b, `O15A-0` registries | Post-O14 UI/map polish | Vassalage & Endless Valley gates |
| O16 The Living Wilderness *(Deferred / Proposed)* | O15 stability & performance gates | — | Wilderness ecology scope review |

The critical path through O12 runs O0 → O1 → O2 → O3 → VS → O7 → O10 → O12. Post-overhaul expansion prioritizes **O17 & O18** ([Opening & Feral Recruitment](OPENING_OVERHAUL.md), [Tactical Combat Overhaul](COMBAT_OVERHAUL.md)) immediately after O12 so the opening experience and core battles feel great before continuing on **O14 → O15 → O16** as documented in [Living Tribe](LIVING_TRIBE.md), [Living Valley](LIVING_VALLEY.md), [Simulation Architecture](SIMULATION_ARCHITECTURE.md), and [Verification Plan](VERIFICATION_PLAN.md). Combat (O5) and progression rules (O4a) start immediately after O0 on the current development valley. That keeps them off the critical path. The asset agent starts its layout-independent batches as soon as the O0 contracts are published. O13, caveman voices and weapon knockback, is also off the critical path. It runs after O0 and lands before O5.

---

## O0 — Foundations and spikes

Established the v5 save boundary, time harness, asset contracts, binary budget and five technology spikes. [Phase record](archive/OVERHAUL_O0_O10.md#o0--foundations-and-spikes)

## O1 — World layout sketch (Gate G1)

Approved Crown Ridges at G1 with authored regions, roads, sites and multiple routes. [Phase record](archive/OVERHAUL_O0_O10.md#o1--world-layout-sketch-gate-g1)

## O2 — Terrain, navigation and camera engine

Delivered the baked heightfield, streamed terrain, portal navigation and live grounding. [Phase record](archive/OVERHAUL_O0_O10.md#o2--terrain-navigation-and-camera-engine)

## O3 — Playable blockout (Gate G2)

Approved the playable Crown Ridges blockout at G2 and measured the timed roads. [Phase record](archive/OVERHAUL_O0_O10.md#o3--playable-blockout-gate-g2)

## VS — Vertical slice (Gate GV)

Approved the staged GV review and integrated the qualified runtime assets. [Phase record](archive/OVERHAUL_O0_O10.md#vs--vertical-slice-gate-gv)

## O4a — Progression rules

Shipped the campaign clock, XP, building gates, upkeep, growth and riding progression. [Phase record](archive/OVERHAUL_O0_O10.md#o4a--progression-rules)

## O4b — World economy

Shipped regional resources, outposts, travelling groups, distance rings and distant colony simulation. [Phase record](archive/OVERHAUL_O0_O10.md#o4b--world-economy)

## O5 — Combat overhaul

Shipped the combat model, wound feedback and Layout B controls and passed the C6 battle gate. [Phase record](archive/OVERHAUL_O0_O10.md#o5--combat-overhaul)

## O6 — Map UI

Shipped the World Map, Valley Radar, fog, routes, waypoint, auto-travel and Rally integration. [Phase record](archive/OVERHAUL_O0_O10.md#o6--map-ui)

## O7 — World systems and content

Shipped seeded placements, shrines, landmarks, apexes and road effects. [Phase record](archive/OVERHAUL_O0_O10.md#o7--world-systems-and-content)

## O8 — Asset addition and overhaul (Gallery GA)

Approved the O8 terrain prop sets and crossings and integrated them into the eight environments. [Phase record](archive/OVERHAUL_O0_O10.md#o8--asset-addition-and-overhaul-gallery-ga)

## O9 — Building overhaul (Gallery GB)

Approved the lineage and region variants across all 17 building families at Gate GB. [Phase record](archive/OVERHAUL_O0_O10.md#o9--building-overhaul-gallery-gb)

## O10 — World dressing (Gate G3)

Approved “Waymarks and Weather” at G3. Travel passed W30, with owner exceptions for settlement and battle. [Phase record](archive/OVERHAUL_O0_O10.md#o10--world-dressing-gate-g3)

## O11 — Mounted units

**Goal.** Add mounted warriors and extend the player’s riding progression (P26).

**Owner direction (26 November 2026; Triceratops update 1 December 2026).** Build on the current Deer, Tusked Boar, and Woolly Mammoth rides. Add a Triceratops as the next ground mount after Mammoth, followed by a flying mount. The [Triceratops model examples](../tools/assets/examples/DINOSAURS.md) provide visual reference only—the Triceratops rig, skin weights, and leg articulation must be overhauled for Gallery GA to fix its stiff legs and poor movement.

1. Run a short `/grillme` interview with the owner first. Set the two unlock milestones, choose the flying species, and decide which mounts can carry the chieftain or warriors. Cover training and rank, Food upkeep, squad orders and formation, ground navigation, takeoff and landing, and how charges interact with momentum, zones, and armour.
2. Implement on top of the O5 combat model and the O4b economy. Record the decisions in the brief.

**Status (30 November 2026).** The owner answered the interview and approved the [design](O11_DESIGN.md). Steps 1 and 2 are merged into `overhaul` at `18d9766`. Step 3 adds Triceratops as a Level 12 ground mount, two wild flyer species and v5 livestock IDs. Step 4 adds warrior bonds, riding drill and midnight mount rations. Step 5 adds the Riders squad on key `7`, wedge formations, Charge runs and mounted steering. Step 6 adds the large-mount route layer and its slope, wade and gate limits. Step 7 adds saddle combat, gallop, mount hits, mount death, trample and the horn charge. Step 8 adds the Sky Roost and chieftain flight in both points of view. Step 9 adds sky scouts, rival air scouts and mount healing. Step 10 adds rival and off-camera cavalry. Step 11 checks every mounted record on save and load. Step 12 adds the mounted battle and travel benchmarks and the mounted optimisation. Travel passes. The mounted battle misses 60 fps. The owner still decides on that miss, the pacing rerun, the GA and GB reviews and exit approval. [Step 3 checks](HANDOFF.md#o11-step-3-checks) · [Step 4 checks](HANDOFF.md#o11-step-4-checks) · [Step 5 checks](HANDOFF.md#o11-step-5-checks) · [Step 6 checks](HANDOFF.md#o11-step-6-checks) · [Step 7 checks](HANDOFF.md#o11-step-7-checks) · [Step 8 checks](HANDOFF.md#o11-step-8-checks) · [Step 9 checks](HANDOFF.md#o11-step-9-checks) · [Step 10 checks](HANDOFF.md#o11-step-10-checks) · [Step 11 checks](HANDOFF.md#o11-step-11-checks) · [Step 12 checks](HANDOFF.md#o11-step-12-checks)

**Exit.** The owner approves the mounted design. Verify the new unlock order, ground riding and flight, and warm and cold load of riders and mounted squads.

## O12 — Integration and release

1. Run the complete verifier suite on the new world in an isolated `APPDATA`, under Forward+, at 1280×720, 1600×900, and 1920×810.
2. Run every finish-line gate, and record the results in [HANDOFF.md](HANDOFF.md#2-verified-baseline) and [PERFORMANCE.md](PERFORMANCE.md).
3. Update [README.md](../README.md) controls, [AGENTS.md](../AGENTS.md) routes and invariants, and [FUTURE.md](FUTURE.md).
4. Build and qualify a new Windows release candidate with the process used for RC2. [RC2 process](ROADMAP.md#10c-4-rc2-template-and-renderer-qualification)

## O13 — Caveman voices and weapon knockback

Approved the 13 Caveman voice takes and implemented the knockback table. [Phase record](archive/OVERHAUL_O0_O10.md#o13--caveman-voices-and-weapon-knockback)

## O17 — Opening & Feral Recruitment Overhaul *(Proposed — Prioritized after O12)*

**Goal.** Overhaul the opening/tutorial phase so the Chieftain starts solo—walking around, gathering manually (`[E]`), establishing a base, and reaching Level 1–2 before discovering a roaming **feral tribesman** who holds ground (never bolts like wildlife) and can be recruited either by **offering Food (% join chance)** or by **subduing them in combat, bringing them to a healing tent to heal, and keeping them captive & fed RimWorld-style until they agree to join**. *(See [Opening & Feral Recruitment Overhaul](OPENING_OVERHAUL.md).)*

## O18 — Tactical Combat Overhaul *(Proposed — Prioritized after O12)*

**Goal.** Upgrade melee and ranged combat so battles read as physical, reactive fights rather than characters walking straight at each other: add **active NPC blocking/parrying & guard breaks**, **tactical footwork/spacing & engagement slots**, **small stun/daze chances** with anti-stunlock protection, and **smarter ranged troops** (back-line firing lanes, lateral skirmishing, and readable volley cadences) while keeping full choreography inside the 25 m fidelity radius to protect the 30v30 battle budget. *(See [Tactical Combat Overhaul](COMBAT_OVERHAUL.md).)*

## O14 — The Living Tribe *(Proposed)*

> **Scope boundary for active O4a–O12 work:** Do not change O4a's automatic 1,200 s day rollover, O4b–O12 rules, or pre-O14 save contracts ahead of schedule; post-overhaul phases (`O17`–`O18`, then `O14`–`O16`) begin only after O12 (or explicit owner sign-off).

**Goal.** Transform the settlement into a self-sustaining Stone Age community with believable daily routines, player exhaustion and sleep pacing, distinct physical occupations with **convincing worker animations** and **convincing off-duty/idle relaxation animations**, social bonds, and living rival villages. *(Mapped from Brief Phase 11; see [Living Tribe](LIVING_TRIBE.md), [Simulation Architecture](SIMULATION_ARCHITECTURE.md), and [Verification Plan](VERIFICATION_PLAN.md).)*

1. **O14A — Daily Life (`DailyCycle`, Exhaustion & Daily Report).** Add the 6-band daily cycle on the 1,200 s O4a clock, `02:00` player exhaustion without forced collapse, authoritative progression locks across every reward/build/recruit/XP path, physical hut or fallback-campfire sleep transition (`10`-step checkpoint), idempotent morning reset, and fog-safe Daily Tribal Report.
2. **O14B — Medieval Dynasty Workforce (`ActivityRegistry` & Clips `GA-L`).** Unify crop, fishing, and gather leases into `ActivityRegistry` with 7 leak-free release rules across 8 physical occupations, graceful evening cargo preservation, and 17 occupational clips on the unified 17-bone rig.
3. **O14C — NPC Autonomy (`NPCNeeds` & `NPCBrain`).** Track per-unit hunger, energy, social needs, lightweight personality traits, and staggered utility AI governed by the 8-level priority hierarchy (combat/Warhorn/Arena overrides intact).
4. **O14D — Tribal Society (`SocialSystem` & `HousingSystem`).** Evening settlement leisure, staggered social conversation groups (`13` personal/social clips), sparse `-100..+100` affinities, and explicit dwelling bed slots replacing `unit_id % huts.size()`.
5. **O14E — Living Rival Settlements.** Extend unified civilian simulation and cultural flavor across settled rivals synchronized with O4b/S3 near/distant/abstract fidelity tiers.
6. **O14F — Generations *(Deferred until O14A–O14E pass)*.** Households, parent-linked reproduction, multi-stage aging, elder mentorship, and villager biographies.

**Exit.** Multi-day sleep transitions and exhaustion guards pass (`verify_daily_cycle.gd`, `verify_player_exhaustion.gd`, `verify_daily_accounting.gd`), `ActivityRegistry` and housing suites pass, and matched settlement frame benchmarks meet budget.

## O15 — The Living Valley *(Proposed)*

**Goal.** Keep Crown Ridges politically alive through conquest, vassalage, rebellion, nomadic resettlement of persistent ruins, and endless post-victory sandbox play. *(Mapped from Brief Phase 12; see [Living Valley](LIVING_VALLEY.md).)*

1. **O15A-0 — Dynamic `FactionRegistry` & `SettlementRegistry` *(Prerequisite Reorder)*.** Replace hardcoded `0..6` / `[1, 2, 3, 4, 6]` loops across campaign, save, UI, and map scripts with monotonic `faction_id >= 7` (never recycled) and independent `settlement_id` site records. Bumps save schema to `v6` with deterministic `v5 -> v6` upgrader.
2. **O15A — Conquest Reformation, Selective Recruitment & Persistent Ruins.** Replace `ASSIMILATE`/`RAZE` with **Disband** (selective <=3 survivor recruitment preserving identities/housing, persistent non-sinking ruins with one-time salvage guard) vs. **Establish Vassal**.
3. **O15B — Autonomous Vassalage & Production-Based Tribute.** Vassals develop under real constraints; configurable percentage tribute (`5–50%`, `20%` default) taxes only O14A provenance-tagged daily production above protected survival reserves.
4. **O15C — Vassal Loyalty & Wars of Independence.** Track `0–100` loyalty and drive telegraphed grievance/withhold/ultimatum rebellions using real vassal populations, gear, and buildings.
5. **O15D — Nomadic Migration & Resettlement.** Non-feral nomads and displaced refugees scout abandoned `settlement_id` ruins, establish camps, and organically birth new civilizations under bounded faction/population limits.
6. **O15E — Dynamic Rival Politics.** Generalize vassalage, conquest, alliances, and collapse across settled AI civilizations.
7. **O15F — Endless Civilization.** Decouple valley-unification milestone display (`victory_achieved_once`) from permanent simulation stop (`campaign_finished`), letting campaigns continue indefinitely with bounded `WorldHistory`.

**Exit.** All `verify_dynamic_factions.gd`, `verify_vassalage.gd`, `verify_tribute_accounting.gd`, `verify_rebellion.gd`, `verify_settlement_resettlement.gd`, and 30–60 day `verify_long_campaign.gd` soak gates pass.

## O16 — The Living Wilderness *(Deferred / Proposed)*

**Goal.** Make the wilderness feel alive once O14 and O15 stabilize: add **skittish/flight wildlife requiring stealth hunting**, **passive grazing wildlife that only retaliates when attacked**, seasonal resource shifts, animal migration, predator territories, deeper fishing/hunting ecology, weather/volcanic hazards, rare megafauna, and staged wildcard assets. *(Mapped from Brief Phase 13; see [Living Valley §10](LIVING_VALLEY.md#10-phase-o16--the-living-wilderness-deferred--proposed).)*

---

## Main risks

| Risk | Mitigation |
| --- | --- |
| Terrain or navigation can't reach 6 km at 60 fps | The O0 spikes decide the technology before any production work. If neither approach passes, the scale goes back to the owner before O1. |
| Physics combat costs too much in large battles | Full fidelity only within 25 m, measured in S4 and again at the O5 exit. |
| Retiring layouts and old saves breaks many verifiers | Old layouts stay available for development until O3. O3 explicitly rewrites or removes the dependent verifiers. |
| The asset volume delays the critical path | Placeholder art keeps O3–O7 playable. Asset batches run in parallel and are ordered by the phase that needs them. |
| Pacing misses after the 20-minute day | Per-source XP logging in O4a, and measured playtests with an owner review in O4b. |
| Third-party extensions break on Godot 4.3 export | Pin a vetted release, and test the Windows export template in O0. |
| Voices turn large battles into noise | O13 caps voices at four at once, adds cooldowns for each unit, and limits command-zoom grunts to about 25 m from the camera focus. |
| The repository grows too large with new binaries | The O0 binary policy is a size budget in plain Git, checked by `tools/check_binary_budget.ps1`, with a switch to Git LFS past 500 MB of packed history. |
| Two agents overwrite each other's work | Branch ownership rules. The asset agent never edits `scripts/`, and batches merge only at checkpoint tags. |
| Travelling groups break at the boundary of the full-detail range | The S3 spike proves conversion and save and load before O4b builds on it. |
| Art direction is wrong at scale | The vertical slice (GV) is approved before the remaining regions are produced. |
| O14/O15 autonomous AI & multi-faction scale exceeds 16.7 ms frame budget | Maintain 3-tier O4b/S3 simulation fidelity, 20 Hz distant animation sampling, `ActivityRegistry` slots, sparse relationships, world faction/pop caps, and matched benchmarks per slice. |
| Production tribute double-taxes stockpiles or exhaustion gets bypassed | Authoritative `DailyCycle` rule guards + resource-ledger provenance tagging settled idempotently once per sleep (`last_settled_day`). |

## Version 5 save fields

These are the fields expected to be added through the phases. Each needs validation and a missing-field default. (Phases `O14` adds optional fields onto `v5`; `O15A-0` bumps to `v6` with automatic `v5 -> v6` migration.)

| Field group | Phase |
| --- | --- |
| World layout ID and campaign placement seed (shrine draw, wanderers, herds, and resource scatter) | O0, O3, O7 |
| Explored fog sectors as a packed bitset (done) | O0 |
| Day length and time of day. Existing Crown Ridges saves without `day_length_seconds` use the former 180-second calendar to convert timer progress. | O4a step 1 |
| Per-source XP totals and completed XP milestones | O4a step 2 |
| Consecutive days of hunger per unit and pending militia Food for the current day | O4a step 4 |
| Obsidian stock. Earlier saves with a claimed cache and gear below Tier III receive one stone. Earlier warrior ranks carry forward up to Rank V. | O4a step 5 |
| Signature resource stocks and sample claims, outposts and their storage, travelling groups with members and cargo, distant colony simulation snapshots (`colony_simulation`), and wildlife `ring_scale` | O4b |
| Wounds per unit, with type, zone, and remaining healing | O5 |
| Last-known rival camp records (day seen, structures, and strength band) | O6 |
| Shrine and ritual-site states (armed, dormant, or spent, tier, and re-arm timer) and landmark effect cooldowns | O7 |
| Mounted squads and their mounts | O11 |
| Feral recruitment state, subdued/captive tent link, resistance progress and food-offer cooldown | O17 (`v5` additive) |
| Daily exhaustion, sleep settle day, daily ledger & report, unit needs/personality/`bed_slot`, sparse social affinities | O14 (`v5` additive) |
| Dynamic `FactionRegistry` (`>= 7`), `SettlementRegistry`, ruins/`salvage_claimed`, vassal loyalty/rates/rebellion state, migrating nomads, `WorldHistory` | O15 (`v6` migration) |

## O12 qualification sequence

1. Compare the settlement, battle and travel cases to the merged O10 W30 reference with matched settings. Record the current result and the owner's existing exceptions. Revisit the 20-minute campaign pacing with the new Level 13–14 unlocks. [Performance baseline](PERFORMANCE.md#o10-w30-frame-budget) · [O11 verification](O11_DESIGN.md#verification)
2. Exercise New Game, Continue, Load Game, F9/F10 and Pause → Load Campaign at the release resolutions. Cover pre-mount Crown Ridges v5 saves and warm and cold loads with mounted squads and flyer recovery. Keep the active save intact on an invalid load. Use the HUD entry points and shortcuts for building, arena, scouting and orders. [Verification inventory](ROADMAP.md#verification-gate-commands-windows-powershell)
3. Verify the campaign scenarios and both UI scales before the Windows package. Qualify the release template and retest the five open default-settings RC2 cases. Record case, revision, command, exit, success marker and diagnostics in the handoff. [RC2 qualification](ROADMAP.md#10c-4-rc2-template-and-renderer-qualification)

[Pre-O0 decisions and completed phase records](archive/OVERHAUL_O0_O10.md#before-o0-starts)
