# Phases O15 & O16 — The Living Valley & The Living Wilderness (Gameplay Design)

> **Status: Implemented (`O15` landed in `4736b88`, `O16` core landed in `cc3619a`, packaged as `O16-rc1`)** — Dynamic `FactionRegistry` & `SettlementRegistry`, `DISBAND` + selective recruitment + persistent ruins, production-based % vassal tribute, loyalty & telegraphed Wars of Independence, nomadic resettlement, endless post-victory sandbox (`verify_living_valley.gd`), plus O16 skittish prey, `Ctrl` stealth crouch & ambush hunting, passive retaliatory grazers, and seasonal migration/fishing (`verify_living_wilderness.gd`) are shipped and verified on local `overhaul`. Follow-ups: random Rain weather, regional prototype wildlife/tribespeople promotion, UI polish modals, and 30–60 day soak testing.

**Companion specs:** [Living Tribe (Phase O14)](LIVING_TRIBE.md) · [Simulation Architecture](SIMULATION_ARCHITECTURE.md) · [Verification Plan](VERIFICATION_PLAN.md) · [Overhaul Plan](OVERHAUL_PLAN.md)

---

## 1. Strategic Objective (Phase O15 — The Living Valley)

Conquering rival tribes must **never empty the world of story or simulation**. Instead, Crown Ridges sustains recurring cycles of tribal growth, conquest, submission, loyalty drift, rebellion, collapse, nomadic migration, resettlement of ruins, reconstruction, and continued post-victory sandbox play.

---

## 2. Audit of Current Conquest & Faction Foundations (`Verified in Source`)

Inspecting [`scripts/core/diplomacy_conquest_rules.gd`](../../../scripts/core/diplomacy_conquest_rules.gd), [`scripts/core/game_state.gd`](../../../scripts/core/game_state.gd), and [`scripts/core/campaign_save.gd`](../../../scripts/core/campaign_save.gd) established the current live rules:
- **Three conquest choices (`resolve_conquest()`, lines 371–425):**
  - `ASSIMILATE`: Converts all surviving units to Faction `0` directly (`convert_to_faction(0, true)`), transfers all enemy buildings to player control, grants 50% of enemy Food/Wood/Flint.
  - `TRIBUTARY`: Appoints a living adult successor (`ensure_rival_leader()`), sets `DiplomaticState.TRIBUTARY`, grants `+60` opinion, and delivers **fixed flat tribute capped at `8.0` Food and `3.0` Flint per day** (`deliver_tribute()`, lines 66–75).
  - `RAZE`: Frees all survivor units and all buildings immediately (`queue_free()`), awards enemy stockpiles + bonus resources/weapons.
- **Victory termination (`check_victory_conditions()`, lines 427–476):** Permanently sets `state.campaign_finished = true` when all tribes `1..4` (and founded Rebel `6`) are defeated or `ALLIED`/`TRIBUTARY`, halting physics simulation.
- **Hardcoded `0..6` Faction Assumptions (`Verified Across 7+ Files`):**
  - [`campaign_save.gd`](../../../scripts/core/campaign_save.gd) (`range(7)`, line 130; `id in [1, 2, 3, 4, 6]`, line 142; `range(-3, 7)`, line 329)
  - [`diplomacy_conquest_rules.gd`](../../../scripts/core/diplomacy_conquest_rules.gd) (`[1, 2, 3, 4, 6]`, lines 57, 122, 128, 352; `range(1, 5)`, lines 250, 445, 461; single Rebel slot `6`, line 235)
  - [`faction_controller.gd`](../../../scripts/systems/faction_controller.gd) (`range(7)`, line 392)
  - [`world_generator.gd`](../../../scripts/systems/world_generator.gd) (`range(7)`, line 326; `range(1, 5)`, line 436)
  - [`diplomacy_drawer.gd`](../../../scripts/ui/drawers/diplomacy_drawer.gd) (`range(1, 5)`, line 158; fallback `1`, line 48)
  - [`world_map_overlay.gd`](../../../scripts/ui/world_map_overlay.gd) (iterates faction IDs directly against `GameState.factions[id]`)

---

## 3. Dependency Reorder Alert: `O15A-0` Dynamic Registry Prerequisite

> **Architectural Revision from Brief §42:** The original draft placed dynamic faction IDs and settlement registries in `12D` (Migration & Resettlement), *after* conquest ruins (`12A`), vassalage (`12B`), and rebellions (`12C`). Our repository audit confirms this creates two hard blockers:
> 1. **Persistent abandoned ruins (`O15A`)** cannot safely belong to a defunct `faction_id` nor rely on building nodes owned by `0..6` without risking ownership leaks or ID collisions upon resettlement.
> 2. **Multiple independent vassal rebellions (`O15C`)** cannot function if all rebellions share the single hardcoded Rebel ID `6`.
>
> **Resolution:** Promote `FactionRegistry` & `SettlementRegistry` to prerequisite slice **`O15A-0`** at the start of Phase `O15`.

### 3.1 Reserved Special IDs vs. Monotonic Dynamic IDs
- **Reserved Fixed Sentinel IDs:** `-3` (Wounded), `-2` (Legacy/Ad-hoc Hostile Rebel tag during transition), `-1` (Wild Wanderers), `0` (Player Tribe), `5` (Feral Nomadic Cavemen — non-settled wilderness raiders).
- **Dynamic Settled Factions (`faction_id >= 7` or migrated `1..4, 6` -> dynamic records):** Initialized via monotonic `_next_faction_id` counter. **Defeated faction IDs are never recycled** so sparse relationships, `WorldHistory`, conquest records, and map discoveries never alias a dead civilization.
- **Decoupled Settlement Sites (`settlement_id`):** Every village pad / founded settlement owns an immutable `settlement_id` independent of `current_owner_faction_id` (`-1` when abandoned/ruined).

---

## 4. Slice O15A — Conquest Reformation, Selective Recruitment & Persistent Ruins

When a settled tribe is defeated (`CAMPFIRE` & `SACRED_TOTEM` lost, leader fallen without succession, or surrender threshold reached), the Conquest Resolution Modal offers **two primary strategic outcomes**:

### 4.1 Primary Conquest Outcomes

| Choice | Outcome | Strategic Trade-offs |
| :--- | :--- | :--- |
| **Option A — Disband the Tribe** | Dissolves the rival tribal government; grants a **percentage of remaining stockpiles**, opens **Selective Survivor Recruitment**, leaves **persistent damaged buildings/ruins** at the `settlement_id`, and scatters unrecruited survivors as nomads/migrants. | **Pros:** Immediate loot, hand-picked skilled recruits, removes an organized political threat.<br>**Cons:** Zero recurring tribute; ruins become salvageable/resettlable by nomads; displaced survivors can fuel future border unrest. |
| **Option B — Establish a Vassal Tribe** | Preserves the civilization intact under its own surviving/appointed leader (`loyalty` initialized from war trauma vs. mercy + opinion); pays **percentage-based daily tribute** (`O15B`) and develops autonomously. | **Pros:** Ongoing resource income, developing regional economy, potential military ally.<br>**Cons:** Long-term rebellion risk (`O15C`), defensive obligations, subject can eventually outgrow the player. |

### 4.2 Documented Disposition of Legacy Choices (`ASSIMILATE` & `RAZE`)

| Legacy Choice | Disposition Options | Recommendation & Rationale |
| :--- | :--- | :--- |
| `ASSIMILATE` | **A:** Retire completely; Disband selectively recruits survivors while player builds new colonies via Outposts (O4b).<br>**B:** Retire by default at conquest, optionally unlock late-game peaceful/kinship annexation of high-loyalty vassals. | **Option A + Optional Future Annexation Note.** Instant full-city annexation bypasses housing limits, floods the UI with distant multi-base micro-management, and contradicts the "lead one living tribe" vision. Selective Recruitment preserves the gratifying part of assimilation without breaking population caps. Update [`verify_diplomacy_leaders.gd`](../../../scripts/tools/verify_diplomacy_leaders.gd) & [`verify_campaign_save.gd`](../../../scripts/tools/verify_campaign_save.gd) when transitioning. |
| `RAZE` | **A:** Superseded by **Disband** (which leaves persistent ruins instead of `queue_free()`ing every mesh immediately).<br>**B:** Allow post-disband manual demolition of unwanted ruins cleanly if desired. | **Option A (with ruin decay/salvage).** Preserving ruined shells feeds `O15D` nomadic resettlement directly. |

### 4.3 Selective Recruitment Modal
- Lists surviving non-hostile-locked inhabitants from the defeated settlement with: **Name, Lineage, Life Stage, Profession & Experience, Combat Rank, Equipment, HP/Wounds, Personality, Key Family/Social Links**.
- **Provisional Capacity Rule (Adjustable):** Select up to **3 recruits** per conquest by default (modifiable by housing/perks), enforcing actual player housing capacity unless an explicitly documented temporary shelter grace applies.
- **Identity & Family Integrity:** Recruits move cleanly via existing `unit_id` (zero duplication, preserving gear, ranks, and personal history), start with a brief integration loyalty/morale adjustment (`integration_days`), and surface family ties in the modal so players see dependants or separated kin. Unrecruited survivors transition into wandering nomads/refugees or relocate to friendly neighbors.

### 4.4 Persistent Abandoned Settlement Sites
- [`BuildingEntity`](../../../scripts/entities/building_entity.gd) rubble (`damage_stage == 3`) currently destroys itself after `_sink_timer = 8.0 s`. For `O15A` abandoned sites:
  - Standing & damaged structures remain at `settlement_id` with `faction_id = -1` (neutral ruin ownership), stripped of active craft queues, production ticks, Watchtower hostility, and combat targeting.
  - Persistent ruins retain repairable/salvageable metadata (`salvage_claimed: bool`) to **prevent repeat looting exploits** across saves or visits.
  - Abandoned sites remain visible on the World Map / Radar according to `MapExploration` fog state.

---

## 5. Slice O15B — Autonomous Vassalage & Production-Based Tribute

### 5.1 Autonomous Subject Simulation
Vassal tribes are real `O14E` settlements: they retain independent leadership, succession, housing, economy, perks, tech tiers, gear crafting, warriors, and social life—running through the same near/distant/abstract 3-tier fidelity model as free rivals. They pay tribute; they are not player-owned puppets.

### 5.2 Production-Based Percentage Tribute
Replaces [`diplomacy_conquest_rules.gd`](../../../scripts/core/diplomacy_conquest_rules.gd) line 66's flat 8 Food / 3 Flint cap:
- **Configurable Rate:** Provisional **5%–50%** range (default **20%**), adjustable per vassal treaty.
- **Strict Provenance Rule (`Requires O14A`):** Tribute applies **only to eligible gross production newly earned during that campaign day** (Food, Wood, Stone, Flint — optionally Hide/Bone/Faith if balanced). It **never** taxes accumulated stockpile, incoming gifts/transfers, build/craft refunds, or previously taxed balances.
- **Accounted Edge Rules (Documented Defaults):**
  - **Minimum Survival Reserves:** Vassal retains a protected Food buffer (`>= 1–2` days of population subsistence) plus minimum construction reserve before tribute deduction; player cannot starve a loyal subject to death strictly via percentage rounding.
  - **Rounding:** Floor or carry fractional remainders per-resource (`tribute_carry`) so small daily outputs don't vanish permanently or inflate.
  - **Shortfalls & Arrears (Recommendation):** If stock falls below due tribute due to raids/famine, pay only available surplus above protected reserve with **no compounding debt trap**; instead record a diplomatic notice and mild loyalty/opinion friction.
  - **Timing & Logistics:** Settled once per day inside the [12-Step Sleep Accounting Sequence](SIMULATION_ARCHITECTURE.md#4-the-12-step-sleep--daily-accounting-boundary), logged on the Daily Tribal Report. Integrates with O4b's S3 travelling-group tribute porters (falling back to direct accounting only when abstracted/toggled), avoiding duplicate caravan systems.
  - **Political Impact:** Raising tribute accelerates loyalty decay; lowering tribute or forgiving arrears improves loyalty/opinion.

---

## 6. Slice O15C — Vassal Loyalty & Wars of Independence

### 6.1 Loyalty Scale (`0–100`, Adjustable Proposal)
Separate from diplomatic opinion (a terrified tributary might briefly obey despite low opinion, or an ambitious friend may seek autonomy), while feeding mutual updates:

| Loyalty Band | State | AI Behaviour Tendency |
| :--- | :--- | :--- |
| **80–100** | Loyal | Full tribute delivery, defensive cooperation, rare friction |
| **60–79** | Content | Reliable subject development, normal compliance |
| **40–59** | Discontented | Periodic grievances, requests tribute relief, slower loyalty gain |
| **20–39** | Restless | Withholds partial tribute, arms barracks/warriors, prepares ultimatum |
| **0–19** | Rebellious | Issues Independence Ultimatum or declares War of Independence |

**Drivers:** Tribute rate fairness, food security & living conditions, overlord protection during raids, gifts/emergency relief, shared victories, religious alignment/interference, overlord vs. subject military power ratio, ambitious leader trait.

### 6.2 Telegraphed Rebellion Progression
Rebellions never spawn fake ambush armies out of thin air:
1. Loyalty drops across consecutive days due to visible causes -> 2. Vassal leader voices formal grievance / petition -> 3. Tribute is reduced or withheld -> 4. Vassal trains warriors from real population & crafted stockpile -> 5. **Ultimatum / Independence Declaration** -> 6. Diplomatic submission ends -> 7. Hostilities break out (existing settlement, units, gear, perks) -> 8. Player reconquers (Disband vs. Restore Vassalage) or settles peace. Repeated subjugation applies temporary legitimacy/loyalty penalties and a rebellion cooldown to prevent degenerate 1-day loops.

**Ultimatum Responses:** Lower Tribute % · Send Gifts / Emergency Food · Negotiate Compromise / Truce · Grant Peaceful Independence · Refuse & Fight.

---

## 7. Slice O15D — Nomadic Migration & Resettlement

Abandoned sites allow the valley to repopulate naturally:
1. Defeated tribe disbanded -> `settlement_id` becomes `ABANDONED`.
2. Nomadic groups (distinct non-feral wanderer/migrant bands or displaced survivors, bounded separately from Feral Cave-Kin raids) scout abandoned sites.
3. **Site Scoring:** Intact usable structures/housing, nearby berries/trees/stone/water, route accessibility, safety distance from hostile strongholds, uncontested claim.
4. Temporary nomad camp occupies ruin -> lights/rebuilds Campfire & basic shelter -> forms **New Civilization** under an emergent leader & **new monotonic `faction_id`** (`>= 7`) with synthesized name, mixed/dominant lineage composition, personality, patron inclination, and initial diplomatic stance (**not** a clone respawn of the conquered tribe).
5. **Bounded World Caps:** Hard ceiling on active settled factions (provisional e.g. `<= 6–8` settled factions valley-wide) and total active inhabitants (`<= ~250–350` tiered across nearby/distant/abstract) with documented cooldowns between new foundings to guarantee long-term frame budget and save scalability.

---

## 8. Slice O15E — Dynamic Rival Politics

Once player-vassal and nomadic resettlement gates pass:
- Generalize `O15A–O15C` rules cleanly so settled AI tribes can form alliances, conquer rival camps, take AI vassals, suffer AI-vs-AI rebellions, and collapse into abandoned sites that migrants later resettle.
- Constrained away from bloated 4X grand-strategy complexity: reuse existing `AIPersonality` scoring, cooldowns, and O4b abstract off-camera battle resolution (`S3`).

---

## 9. Slice O15F — Endless Civilization (Post-Victory Sandbox)

- **Separate Milestone from Termination:** Valley unification triggers a commemorative **Victory Screen** (`victory_achieved_once = true` — guaranteed non-repeating across days/reloads) offering **Continue Living in the Valley** alongside **Return to Title**.
- **`campaign_finished` remains `false` in Continue Mode:** Vassal rebellions, nomadic resettlement, migrations, emergent factions, and world history continue ticking cleanly indefinitely.
- **Long-Run Stability:** Bounded `WorldHistory` log pruning/summarization of old minor entries so 100+ day saves stay compact and load fast.

---

## 10. Phase O16 — The Living Wilderness (`Deferred / Proposed`)

Revisited **only after** Phases `O14` and `O15` pass stability, performance, and save/load gates (owner direction added 1 December 2026):
- **Skittish / Flight Wildlife & Stealth Hunting:** Alert prey species (such as Deer and small/medium game) actively monitor sightlines, approach speed, and sound radii—spooking and bolting away when an upright or sprinting human gets close. Adds **stealth hunting** (chieftain crouch/stalk movement with reduced detection and noise radius, bush/terrain cover, ambush range bonuses, and matching NPC Hunter stalking loops) so hunting feels deliberate rather than chasing static targets.
- **Passive Grazing & Retaliatory Wildlife:** Herbivores and herd grazers (such as Boars, Mammoths, Triceratops, and peaceful valley wildlife) roam naturally between pastures with believable grazing, foraging, and resting animations. They ignore nearby humans who give them respectful space and **only retaliate when attacked** (or directly provoked), making the wilderness feel inhabited without turning every encounter into instant aggro.
- **Seasonal Ecology & Migration:** Seasonal resource variation and herd/animal migration across Crown Ridges regions.
- **Predator Territories & Deeper Fishing:** Dynamic predator hunting grounds, expanded hunting ecology, and deeper fishing systems (`RIVER_FISH_WEIR` seasonal/biome nuance).
- **Hazards, Rare Megafauna & Wildcards:** Environmental weather/volcanic hazards, rare alpha wildlife, megafauna ecology, and evaluation of staged wildcard assets (`Mossback Ibex`, `Shell Courier Kit`, `Mammoth-Bone Sled` noted in `tools/assets/OVERHAUL.md`).
