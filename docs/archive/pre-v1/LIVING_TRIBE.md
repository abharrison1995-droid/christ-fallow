# Phase O14 — The Living Tribe (Gameplay Design)

> **Status: Implemented (`O14A–O14E` landed in `f37e0f1`; `O14F` Generations & Household Roster scheduled next)** — Core Living Tribe systems (`DailyCycle`, `DailyReport`, `ActivityRegistry`, `HousingSystem`, `SocialSystem`, `NPCBrain`, procedural occupational & relaxation poses, and `verify_living_tribe.gd`) are shipped and verified on local `overhaul`. Deferred follow-ups: `O14F` Households/Generations/Profile Roster and authored Blender `GA-L` clips.

**Companion specs:** [Living Valley (Phase O15 & O16)](LIVING_VALLEY.md) · [Simulation Architecture](SIMULATION_ARCHITECTURE.md) · [Verification Plan](VERIFICATION_PLAN.md) · [Overhaul Plan](OVERHAUL_PLAN.md)

---

## 1. Creative Vision & Design References

Christ Fallow evolves from a direct-control camp builder into a **living Stone Age civilization RPG**: the player leads a tribe rather than micromanaging every individual. Every tribesperson has an identity, routine, occupation, relationships, and dwelling; the settlement becomes its own reward that players can stand inside and simply observe.

| Reference | Targeted Inspiration (Design Concept Only) |
| :--- | :--- |
| **Medieval Dynasty** | Physical occupations, recognizable tool use and animations, hauling goods, and believable village workdays |
| **Grand Theft Auto** | Autonomous ambient NPC behavior and inhabitants functioning independently around the player |
| **Stardew Valley** | Player-paced daily cycle, exhaustion boundary, anticipation of tomorrow, and morning/sleep checkpoints |
| **RimWorld** | Individual colonist attributes, sparse persistent relationships, personality modifiers, and emergent biographies |
| **Mount & Blade: Bannerlord** | Personal chieftain combat, tribal leadership, conquest, and vassalage |

These serve strictly as creative references, not templates to copy feature-for-feature.

---

## 2. Core Creative Requirements vs. Adjustable Design Proposals

Per planning discipline, **core creative requirements** are fixed commitments, whereas numerical tuning parameters and component shapes remain **adjustable proposals** subject to playtesting.

| Parameter / Decision | Requirement Status | Options Considered | Recommendation & Rationale |
| :--- | :--- | :--- | :--- |
| Autonomous inhabitants, physical work, evening leisure, night sleep, player-controlled day rollover, no forced pass-out, exhaustion gating | **Core Requirement** | — | Non-negotiable pillars of Phase O14. |
| **Playable day length** | **Adjustable Proposal** | **A:** 180 s legacy day (insufficient for leisure/work visibility)<br>**B:** 900–1,200 s (15–20 min) matching O4a (`GameData.DAY_LENGTH_SECONDS = 1200.0`) | **Option B (1,200 s default, configurable in dev/pacing settings).** Aligns directly with the in-progress O4a 1,200 s overhaul day (`DAILY_INTERVAL_MULT = 1200/180`), keeping one timing baseline across progression, world travel, and civilian life. |
| **Daily schedule band boundaries** | **Adjustable Proposal** | **A:** Keep existing 3 `SchedulePhase` buckets (`DAY_WORK`, `DUSK_HEARTH`, `NIGHT_SLEEP`)<br>**B:** Sub-divide into 6 behavioral bands inside `DailyCycle` while keeping 3 broad lighting/UI epochs | **Option B.** Six internal schedule bands (`06:00–08:00`, `08:00–17:00`, `17:00–19:00`, `19:00–22:00`, `22:00–02:00`, `02:00` exhaustion) preserve compatibility with HUD/audio epoch cues while enabling distinct wake/meal, work, haul-home, leisure, and sleep rhythms. |
| **Early sleep handling** | **Adjustable Proposal** | **A:** Sleep advances full day yields unconditionally (exploitable for instant resources/tribute)<br>**B:** Pro-rate eligible passive ticks or disallow overnight resource/tribute windfalls for skipped hours | **Option B.** Sleeping early reconciles work already completed up to sleep time without synthesizing full-day gathering/tribute bonuses for skipped hours, preventing sleep-spam exploits while still allowing players to advance cleanly to Dawn (`06:00`). |
| **Personality & relationship fidelity** | **Adjustable Proposal** | **A:** Full N×N matrix & deep moodlet micromanagement<br>**B:** Sparse affinity map (`-100..+100`) & 1–2 lightweight personality traits per unit | **Option B.** Keeps memory `O(meaningful pairs)` under 80-unit faction caps and avoids micromanagement bloat. |
| **Animation clip rollout** | **Adjustable Proposal** | **A:** Author all 30+ occupational/social clips in one monolithic block<br>**B:** Batch `O14B` (17 occupational clips) first, then `O14D` (13 personal/social clips), reusing the unified 17-bone O5 skinned rig | **Option B.** Delivers immediate visual readability for workers in `O14B` and social village life in `O14D` without stalling upstream simulation slices. |
| **Rival cultural preferences & fidelity radii** | **Adjustable Proposal** | Fixed distances vs. configurable constants coordinated with O4b (`~150 m` / `~400 m`) | Share terrain-agnostic distance thresholds with O4b (`OVERHAUL_PLAN.md` O4b step 5) so distant colony records and O14 settlement routines never diverge. |

---

## 3. Slice O14A — Daily Life (`DailyCycle`, Exhaustion, Sleep & Daily Report)

### Current Repository Baseline (`Audit Verified`)
- **Partially implemented (O4a uncommitted):** `GameData.DAY_LENGTH_SECONDS` is being lengthened from `180.0` to `1200.0` (`DAILY_INTERVAL_MULT = 1200.0 / 180.0`), scaling `BANDIT_GRACE_DURATION`, `CHILD_GROWTH_SECONDS`, crop/pen intervals, and healing timers.
- **Gap in [`game_state.gd`](../../../scripts/core/game_state.gd):** `_process()` currently advances `time_of_day` continuously through midnight (`time_of_day >= 24.0`), automatically incrementing `day_count += 1` and firing `_on_new_day()` with only three `SchedulePhase` states (`DAY_WORK`, `DUSK_HEARTH`, `NIGHT_SLEEP`), no exhaustion check, no sleep trigger, and no daily economic report.

### 3.1 Configurable Daily Schedule
`DailyCycle` proposes six structured time windows per campaign day (default `1,200 s` = `20` real minutes across `20` active hours `06:00 -> 02:00`, configurable for playtesting and automated `TimeHarness` runs):

| In-Game Time | Schedule Band | Intended Settlement Behaviour |
| :--- | :--- | :--- |
| **06:00–08:00** | Morning Awakening | Wake from Sleeping Huts, eat morning ration if available, transition cleanly toward assigned workplaces |
| **08:00–17:00** | Productive Workday | Core gathering, farming, fishing, knapping, building, crafting, hunting, shaman rituals, and warrior sparring/patrols |
| **17:00–19:00** | Wind-Down & Supper | Finish or pause active tasks, haul carried resources to storage, gather near hearth/seating for evening meal |
| **19:00–22:00** | Evening Society | Recreation, campfire storytelling, conversations, personal crafting, worship, arena/wrestling, casual strolling |
| **22:00–02:00** | Night & Watch | Return to assigned beds to sleep; night guards patrol/man watchtowers; late settlement ambience |
| **02:00** | Exhaustion Cutoff | Chieftain reaches daily exhaustion (`is_exhausted = true`); automatic midnight rollover is disabled |

### 3.2 Rebalance Checklist Across Systems (For 1,200 s Days)
Lengthening the day requires synchronized retuning (coordinating directly with O4a):
- **Resource gathering & carrying yields:** Verify sustainable Food/Wood/Stone/Flint throughput per worker-day without starvation spikes or idle stagnation.
- **Crop growth & Animal Pen intervals:** Keep multi-stage crops (~1 day cycle) and livestock feeding/breeding aligned with real play sessions.
- **Crafting & construction times:** Ensure blueprints finish smoothly inside a single workday without multi-day deadlocks.
- **XP, raid cadence, tutorial & Peace Buffer:** Keep Awakening tutorial pacing snappy, Peace Buffer protective through early founding, and Tribe Lv.1–12 progression aligned with the ~40-day overhaul curve.

### 3.3 Player Exhaustion (No Forced Pass-Out)
At `02:00`, the Chieftain enters `is_exhausted = true`. **The player never collapses, loses camera control, or is teleported.** Movement, exploration, inspection, dialogue, and defensive emergencies remain fully playable, while economic/progression advancement locks until sleep.

#### Authoritative Progression Entry-Point Audit (`Verified Call Sites`)
Every entry point capable of granting resources, XP, recruits, or progression must enforce `DailyCycle.can_perform_progression_action()` at the **authoritative rule layer** (`GameState`, `FactionController`, `BuildingEntity`, `UnitAIRoutines`, `ArenaRules`, `DiplomacyConquestRules`), never solely by greying out HUD buttons:

| Gameplay Path | Current Owner / Call Site | Behaviour While Exhausted (`02:00+`) |
| :--- | :--- | :--- |
| Walk, sprint, mount, orbit/FP POV, inspect units/drawers | [`player_controller.gd`](../../../scripts/entities/player_controller.gd), [`hud_controller.gd`](../../../scripts/ui/hud_controller.gd) | **Allowed.** No harsh movement/starvation lockdown unless future playtesting justifies it. |
| Tactical orders (`1–6`, `F1–F6`), Warhorn (`H`), defensive combat, rescue (`E` aid wounded) | [`combat_command_system.gd`](../../../scripts/systems/combat_command_system.gd), `player_controller.gd`, [`unit_combat_ai.gd`](../../../scripts/entities/unit_combat_ai.gd) | **Allowed.** Nighttime raid defense and rescuing wounded tribe members always work. |
| Recruit Wanderers (`E` / proximity) | [`unit_combat_ai.gd`](../../../scripts/entities/unit_combat_ai.gd), `player_controller.gd` | **Restricted.** Blocks conversion and displays clear HUD/world hint: *"Exhausted — rest at camp to recruit tomorrow."* |
| Hire Nomad Villager (`C` Colony) | [`game_state.gd`](../../../scripts/core/game_state.gd) (`hire_nomad_villager()`) | **Restricted.** Authoritative helper returns `null` with HUD explanation. |
| Gain Tribal XP / Unlock Perks (`K`) | `game_state.gd` (`award_xp()`, `unlock_perk()`) | **Restricted for Faction 0 (or capped at exhaustion boundary).** Prevents combat/drop-off/UI perk exploits past `02:00`. |
| Manual Harvest (`E` on bush/tree/stone/flint) & Construction Assist (`E` on blueprint) | `player_controller.gd`, [`building_entity.gd`](../../../scripts/entities/building_entity.gd) | **Restricted.** Rejects harvest/build progress with clear HUD prompt; blueprint placement planning stays inspectable or deferred. |
| Tech Tier Upgrade & Queue Craft | [`faction_controller.gd`](../../../scripts/systems/faction_controller.gd) (`upgrade_stone_age_tier()`, `queue_craft()`) | **Restricted.** Blocked at `FactionController` rule layer for exhausted player. |
| Worker Resource Drop-off & Passive Gathering/Fishing/Crop Ticks | [`unit_ai_routines.gd`](../../../scripts/entities/unit_ai_routines.gd), `building_entity.gd` | **Suspended post-workday / exhaustion.** Workers wind down at `17:00–19:00` and sleep after `22:00`; leftover combat hunting kills during exhaustion grant defense safety, not infinite economic farm/XP loops. |
| Shrines, Obsidian Cache, Arena Bouts, Conquest Rewards | `game_state.gd`, [`arena_rules.gd`](../../../scripts/core/arena_rules.gd), [`diplomacy_conquest_rules.gd`](../../../scripts/core/diplomacy_conquest_rules.gd) | **Audited:** Pending conquest modal stays resolvable (no pause deadlock), while voluntary economic shrine/cache/arena XP rewards require rested chieftain or defer XP credit until sleep reconciliation. |

### 3.4 Sleeping & World-State Transition
- **Physical Sleep Locations:** The Chieftain interacts (`E`) with their assigned `SLEEPING_HUT` bed/sleeping spot, or uses a **Fallback Camp Bedroll** anchored beside the `CAMPFIRE` (or Awakening starting camp mat prior to founding / if all huts are destroyed) so progression can never softlock.
- **No Auto-Rollover Bypass:** Reaching `24:00` / `02:00` stalls progression clock advancement into Day + 1 until the player explicitly sleeps.
- **10-Step Sleep Transition:**
  1. Player interacts with valid sleep location -> 2. Validate sleep permitted (not mid-Arena bout / pending blocking modal) -> 3. Reconcile unfinished NPC jobs & carried resources safely -> 4. Fade to black -> 5. Resolve overnight events (tribute, births/growth, loyalty, migration) -> 6. Compute & freeze Daily Tribal Report -> 7. Increment `day_count` **exactly once** (idempotent guard via `last_settled_day`) -> 8. Reset `is_exhausted = false` & restore Chieftain energy/needs -> 9. Advance clock to `06:00` & seat NPCs at wake state -> 10. Autosave the clean morning state.
- **State Preserved vs. Refreshed:** Preserves all stable `unit_id`s, sparse relationships, injuries/wounds/recovery timers, equipment, carried resources in inventory/cargo, building HP & construction progress, stockpiles, diplomacy, faction identity, territory, and `WorldHistory`. Refreshes daily transient counters (`dusk_eaten_today`, exhaustion lock, daily production/consumption accumulators). All accounting operations must be strictly idempotent across interrupted transitions and warm/cold save reloads.

### 3.5 Daily Tribal Report
Displayed upon waking (and inspectable from the Event Log / Colony summary for the prior settled day), distinguishing **Produced**, **Consumed**, and **Net Change**:
- **Demographics:** Total population, births, deaths (with names/causes), new recruits, departures/defections.
- **Economy (Net = Produced − Consumed):** Food, Wood, Stone, Flint, Hide, Bone, Faith; crafted weapons/armor output; completed buildings.
- **Community:** Average morale, housing surplus/shortage (`population vs. bed slots`), notable new friendships/rivalries/partnerships.
- **Security, Diplomacy & Valley:** Raids repelled/suffered, casualties, trade/tribute received or paid, diplomatic state/truce changes, and distant valley news **strictly gated by `MapExploration` fog visibility** (never leaking unseen faction secrets when Fog of War is enabled).

---

## 4. Slice O14B — Medieval Dynasty Workforce (`ActivityRegistry` & Occupational Animations)

### Current Repository Baseline (`Audit Verified`)
- **Partially implemented:** Phase `10A-2` added single-worker leases on `CROP_FIELD` (`crop_worker`, `_crop_retry_remaining`) and `10A-4` added `RIVER_FISH_WEIR` (`fishing_worker`). Phase `10B-4` added soft claim metadata (`GATHER_CLAIMS`, `GATHER_CLAIM_COST`) and stalled-approach blacklisting (`_gather_blocked_until`) in `UnitAIRoutines` / `HumanUnit`.
- **Gaps:** Builders, crafters, shamans, barracks trainees, campfires, and huts have no unified reservation framework; workers all map to generic `"Work"` clips on [`skinned_tribesman_trial.gd`](../../../scripts/entities/skinned_tribesman_trial.gd) line 168.

### 4.1 Unified `ActivityRegistry` Reservation Framework
Generalizes `CropField`/`FishWeir`/`GATHER_CLAIMS` into one lightweight, queryable slot manager:
- **Tracked Slot Targets:** Resource nodes (`TREE`, `STONE`, `FLINT`, `BERRY_BUSH`), construction blueprints, `CROP_FIELD` plots, `CRAFTING_PIT` work positions, `RIVER_FISH_WEIR` banks, storage drop-off spots (`CAMPFIRE`, `STORAGE_PIT`, `FORAGER_LODGE`), campfire/hearth seating, recreational gathering slots, `SLEEPING_HUT` beds, and guard/patrol posts.
- **Mandatory Safe-Release Triggers (All 7 Required):**
  1. Activity reaches completion -> 2. NPC dies or enters wounded/KO incapacitation -> 3. Target node/building is destroyed or depleted -> 4. NPC changes profession/role -> 5. Combat, Warhorn (`H`), or Arena call interrupts the NPC -> 6. Navigation repeatedly stalls (`_gather_approach_stalled` / portal failure) -> 7. Lease TTL expires.
- **Carry Preservation:** Evening wind-down (`17:00–19:00`) lets workers finish or deposit current carried cargo (`_carry_type`, `_carry_amount`) instead of deleting mid-trip yield.

### 4.2 Recognizable Physical Occupations
Players walking through a village should identify every worker's occupation visually without opening a panel:

| Role | Physical Loop & Tool Cues |
| :--- | :--- |
| **Lumberjack** | Reserves uncrowded `TREE` slot -> approaches work ring -> equips stone axe -> `ChopWood` -> harvests Wood -> `CarryLogs` to drop-off -> `DepositResources` |
| **Stoneknapper** | Balances lowest of `STONE`/`FLINT` -> reserves rock slot -> `MineStone` / `FlintKnapping` with hammerstone/pick -> `CarryStone` -> delivers to storage |
| **Farmer** | Reserves `CROP_FIELD` -> `HoeSoil` -> `SowSeeds` -> `TendCrops` -> `HarvestCrops` -> `CarryBasket` -> deposits Food |
| **Builder / Crafter** | Reserves blueprint construction slot (`CarryStone`/`CarryLogs` -> `HammerBuild` / rope-binding) or `CRAFTING_PIT` bench slot (`FlintKnapping` / crafting tool -> stocks finished gear) |
| **Hunter** | Stalks non-domesticated prey (`DEER`, `BOAR`) outside dangerous megafauna packs -> fires bow -> recovers Meat/Hide/Bone -> hauls back to camp |
| **Forager** | Reserves `BERRY_BUSH` (`PickBerries`) or `RIVER_FISH_WEIR` bank slot -> carries yield in `CarryBasket` -> delivers Food |
| **Shaman** | Rescues wounded allies (`RESCUE` to `SHAMAN_SHACK`), tends injured/sick villagers, prays at `SACRED_TOTEM` (`Prayer`), leads communal dusk rites |
| **Warrior** | Trains at `BARRACKS` (`WeaponTraining`), holds/patrols assigned posts (`GuardPatrol` / `GuardIdle`), responds to `CombatCommandSystem` & emergencies, rests/socializes off-duty |

### 4.3 Occupational & Personal Animation Pipeline (`Gallery GA-L`)
Extends the Blender 4.5 LTS -> Godot 4.3 17-bone `Skeleton3D` pipeline ([`CragBornTrial`](../../../scripts/entities/crag_born_trial.gd); `--procedural-roster` is scheduled for retirement in O5).
- **Motion-Quality Bar (Owner Direction, 1 Dec 2026):** Worker tribesmen must display **convincing, weight-shifted occupational animations** while working (clear tool arcs, torso twist, foot planting, and load weight) and transition smoothly into **convincing relaxation animations** whenever they are not actively working—both during evening leisure (`17:00–22:00`) and during daytime idle gaps between jobs—rather than standing rigid in a generic idle loop. `Gallery GA-L` must review motion clips from multiple angles before promotion.
- **O14B Occupational Inventory (17 clips):** `ChopWood`, `MineStone`, `FlintKnapping`, `HammerBuild`, `HoeSoil`, `SowSeeds`, `TendCrops`, `HarvestCrops`, `PickBerries`, `CarryBasket`, `CarryLogs`, `CarryStone`, `DepositResources`, `WeaponTraining`, `GuardIdle`, `GuardPatrol`, `Prayer`.
- **O14D Personal & Relaxation Inventory (13+ clips):** `SitDown`, `SitIdle`, `StandUp`, `TalkGesture`, `Listen`, `Eat`, `Drink`, `Laugh`, `Stretch`, `RestLean`, `LieDown`, `SleepIdle`, `WakeUp`, `CasualWalk`.
- **Off-Duty & Between-Task Relaxation:** When a worker has no queued job, is waiting for a reserved slot, or enters wind-down/leisure hours, `NPCBrain` routes them to nearby seating, hearth edges, shaded spots, or social groups to play relaxation clips (`SitIdle`, `Stretch`, `RestLean`, `Eat`, `Drink`, `TalkGesture`/`Listen`, `CasualWalk`) with clean entry/exit transitions (`SitDown`/`StandUp`).
- **Later Additions (Post-O14D / O14F):** `Dancing`, `Drumming`, `Wrestling`, `Storytelling`, `ChildPlay`, `CommunalRitual`, `OrnamentCraft`.
- **Decoupling Invariant:** Animation callbacks may trigger footsteps, axe chops, or cloth/dust SFX/VFX, but **authoritative resource yield and crafting progress never depend on whether an animation is currently sampled**, preserving Phase 10B-2's 20 Hz off-camera pose cadence and headless test parity.

---

## 5. Slice O14C — NPC Autonomy (`NPCNeeds` & `NPCBrain`)

### 5.1 Individual Tribesperson Identity & Needs
Expands [`human_unit.gd`](../../../scripts/entities/human_unit.gd) beyond bare combat/role fields:
- **Identity & Life Stage:** Stable `unit_id`, `unit_name`, `lineage`, `life_stage` (`CHILD`, `ADULT`, later `ELDER`), `role` + per-profession occupational experience multiplier, `home_hut_id` + `bed_slot_index`, `personal_history` ring buffer (significant events).
- **Dynamic Needs (`0–100` floats):** `hunger`, `energy`, `social`, alongside existing `morale`.
- **Lightweight Personality Traits (1–2 per unit):** e.g., `Industrious`, `Sociable`, `Reserved`, `Brave`, `Cautious`, `Loyal`, `Ambitious`, `Devout`, `ShortTempered`. Traits bias utility weights by modest multipliers (`±15–25%`) so villagers act distinctively without turning the game into a trait-micromanagement chore.

### 5.2 Hybrid Schedule + Utility AI (`NPCBrain`)
- **Zero Runtime LLM Dependencies:** Pure deterministic GDScript utility scoring seeded by `campaign_seed + unit_id + day_tick` where tie-breaking is needed.
- **Commitment & Hysteresis:** Selected activities enforce a minimum commitment duration (e.g., 8–15 sim-seconds unless overridden) to eliminate target thrashing; staggered update intervals (`0.35–0.75 s` per unit) prevent per-frame scans.
- **8-Step Activity Lifecycle:** Identify candidates -> Reserve slot in `ActivityRegistry` -> Navigate via `OverhaulNavigation` -> Enter animation state -> Execute timed action -> Apply gameplay/need outcome -> Release reservation -> Re-evaluate.

### 5.3 Authoritative 8-Level Behaviour Priority Hierarchy
Higher levels immediately preempt lower levels and release any lower-priority slot cleanly:
1. **Death, Wounding & Incapacitation** (`is_dead`, `is_wounded`, `is_out_of_commission()` Arena recovery)
2. **Immediate Danger & Emergency Response** (active nearby hostile threat, cornered self-defense, burning/under-attack shelter)
3. **Military Commands & Active Combat** (`is_arena_combatant`, active raid, Warhorn `H` mobilization, `SquadOrder` CHARGE/HOLD/RETREAT/FOLLOW/GUARD_BASE)
4. **Rescue & Essential Settlement Security** (Shaman rescuing wounded, active night Watchtower/camp guard post)
5. **Urgent Physiological Needs** (critical hunger starvation threshold, severe exhaustion forcing return to hearth/bed)
6. **Scheduled Occupation Work** (`08:00–17:00` role work + hauls; `17:00–19:00` graceful finish/drop-off)
7. **Recreation & Social Behaviour** (`19:00–22:00` communal leisure, worship, meals, conversations)
8. **Idle / Ambient Wander** (strolling settlement paths, stretching, observing)

*Cross-system checks:* Priority #3 preserves Arena bout isolation (`ArenaRules.is_in_bout()`) and Warhorn tool-fighter rules (`_is_warhorn_militia()`); Priority #1 preserves Shaman shack routing and Tribal Succession triggers.

---

## 6. Slice O14D — Tribal Society (`SocialSystem` & `HousingSystem`)

### 6.1 Evening Village Transformation & Recreation
Between `19:00` and `22:00`, workers lay down haul loads, shift into leisure behaviors, and spread naturally across available communal slots (staggered schedules + personality preferences prevent 30 villagers clapping around one point):

| Activity | Primary Location(s) |
| :--- | :--- |
| Storytelling / Music & Dancing / Communal Eating | `CAMPFIRE` hearth & communal seating rings |
| Conversations & Casual Wandering | Settlement paths, outside `SLEEPING_HUT`s |
| Worship / Communal Rituals | `SACRED_TOTEM` |
| Friendly Wrestling / Sparring | `ARENA_PIT` / `BARRACKS` |
| Relaxing / Personal Ornament Crafting / Child Play | Riverbanks, safe hut porches, cleared village greens |

Social groups reserve 2–4 local conversation points, orient toward the group center, alternate `TalkGesture` and `Listen` clips with O13-style ambient voice murmurs (`voice_interact` cooldown-safe), and disperse cleanly on expiry or alarm.

### 6.2 Persistent Sparse Relationships (`SocialSystem`)
- **Sparse Storage:** Stored as a dictionary keyed by ordered pair `"minId_maxId"` containing `{affinity: float (-100..+100), tag: enum, last_event_day: int}`—only created once two individuals meaningfully interact (no dense `N×N` matrix).
- **Relationship Tiers:** `STRANGER` (absent), `ACQUAINTANCE` (`>= 10`), `FRIEND` (`>= 30`), `CLOSE_FRIEND` (`>= 65`), `PARTNER` (household pair), `FAMILY`, `RIVAL` (`<= -35`).
- **Affinity Drivers:** Working side-by-side, sharing campfire meals, conversations, evening recreation, fighting side-by-side, rescuing/healing a wounded comrade (+major boost), shared Patron worship, compatible/clashing traits.
- **Surfacing:** Significant transitions (`New Friendship`, `Rivalry Formed`, `Bereavement Morale Hit`) appear in `UnitInspector` and the **Daily Tribal Report**, ensuring individual losses carry emotional weight.

### 6.3 Individual Housing & Sleeping (`HousingSystem`)
Replaces [`unit_ai_routines.gd`](../../../scripts/entities/unit_ai_routines.gd) line 67 (`huts[u.unit_id % huts.size()]`) with explicit bed-slot ownership:
- Each constructed `SLEEPING_HUT` (and fallback hearth shelter) exposes a fixed capacity of interior sleeping slots (`bed_slots`).
- Villagers walk to their assigned hut -> claim their physical slot -> play `LieDown` / `SleepIdle` -> rest until `06:00` (`WakeUp`).
- **Handled Edge Cases:**
  - *Homeless / Overcrowded:* Explicitly flagged in `ColonyDrawer` & Daily Report; sleep outdoors by `CAMPFIRE` with minor morale/energy recovery penalty instead of overlapping inside another unit's bed.
  - *Destroyed Huts:* Immediately unassigns displaced residents into homeless queue for automatic reassignment or new hut priority.
  - *New Recruits / Captives / Families:* Auto-assigned vacant slots or grouped with partners/children (`O14F`).
  - *Injured / Children / Night Guards:* Injured recover in `SHAMAN_SHACK` recovery mats; children co-locate with parents when space exists; assigned night guards rotate daytime sleep slots after night duty.
  - *Emergency Evacuation:* Raids/fires immediately wake sleepers via Hierarchy Priority #2–3 (`WakeUp` abort -> combat/flee).

---

## 7. Slice O14E — Living Rival Settlements

- **Unified Civilian Engine:** Rival settled tribes (and later emergent factions in O15) reuse `ActivityRegistry`, `HousingSystem`, `NPCBrain`, and `SocialSystem` rather than running separate simplistic loops.
- **Cultural Variation (Optional Design Proposals):** Faction personalities (`GameData.AIPersonality`) flavor leisure weights (e.g., *Crag-Goliaths* favor wrestling/sparring, *Sun-Stalkers* favor totem ceremonies/dancing, *Swift-Fang Clan* favors hunting/scouting, *Earth-Root Tribe* favors crop tending/hearth storytelling, *Nomadic Cave-Kin* keeps austere camp routines).
- **Three-Tier Fidelity Integration:** Coordinates with O4b/S3 colony records (`Near` physical / `Distant Visible` throttled poses / `Far` daily abstract accounting) as detailed in [SIMULATION_ARCHITECTURE.md](SIMULATION_ARCHITECTURE.md#5-performance-architecture--three-tier-simulation-fidelity).

---

## 8. Slice O14F — Generations (Deferred Until O14A–O14E Stabilize)

Builds long-horizon continuity onto verified O14A–O14E primitives:
- **Households & Family Trees:** Shared hut dwellings, partner bonding (`PARTNER`), birth attribution to real parents (`parent_ids` replacing random male/female selection in [`building_entity.gd`](../../../scripts/entities/building_entity.gd) lines 937–950), and sibling/lineage links.
- **Aging & Life Stages:** Extends O4a's `3`-day child maturation into multi-stage aging (`Child -> Adult -> Elder`), with elder mentorship bonuses transferring occupational XP to apprentices/children and clean generational succession when leaders die of age or battle.
- **Personal Biographies:** Compact milestone log per villager (births, battles survived, rescues, championships, friendships) viewable in `UnitInspector`.
