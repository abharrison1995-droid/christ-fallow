# Simulation Architecture — Phases O14–O16

> **Status: Proposed** — Cross-system architectural blueprint for [Living Tribe (Phase O14)](LIVING_TRIBE.md), [Living Valley (Phase O15)](LIVING_VALLEY.md), and [Living Wilderness (Phase O16)](LIVING_VALLEY.md#10-phase-o16--the-living-wilderness-deferred--proposed). Built explicitly onto the verified Godot 4.3 (Forward+) module structure and preloaded helper conventions in [AGENTS.md](../../../AGENTS.md).

---

## 1. Existing Foundations Reused vs. Architectural Gaps (`Audit Verified`)

| Existing System / File | Current Verified Capability (Reuse Directly) | Architectural Gap for O14–O16 |
| :--- | :--- | :--- |
| [`game_state.gd`](../../../scripts/core/game_state.gd) | Campaign lifecycle, `allocate_unit_id()`, `spatial_index`, `valley_nav`, `map_exploration`, signals, `save_game()`/`load_game()`. Currently holds **uncommitted O4a `1,200 s` day edits**. | Auto-advances `day_count` at midnight (`24:00`) with no exhaustion gate or sleep checkpoint; `add_resource()`/`spend_resources()` lack source/provenance tags; assumes fixed factions `0..6`. |
| [`diplomacy_conquest_rules.gd`](../../../scripts/core/diplomacy_conquest_rules.gd) | Opinion breakdown math, truce expiry, succession helper (`ensure_rival_leader()`), conquest trigger/resolve hooks. | Hardcodes `[1, 2, 3, 4, 6]` & Faction `6` single-rebel founding; caps tribute at fixed `8 Food / 3 Flint`; sets `campaign_finished = true` permanently on victory; offers `ASSIMILATE`/`TRIBUTARY`/`RAZE`. |
| [`campaign_save.gd`](../../../scripts/core/campaign_save.gd) | Strict `v5` schema validator (`OLDEST_LOADABLE_VERSION = 5`), Crown Ridges validation, 90,000-sector packed fog bitset, legacy `180 s -> 1200 s` clock migration (O4a uncommitted). | Rejects dynamic `faction_id > 6`; lacks fields for exhaustion, daily ledger, needs/personality/relationships, bed slots, settlements, ruins, vassal loyalty, migration groups, or world history. |
| [`spatial_index.gd`](../../../scripts/core/spatial_index.gd) & [`overhaul_navigation.gd`](../../../scripts/core/overhaul_navigation.gd) | `20 m` XZ cell hash, per-faction unit/building/leader caches (`get_faction_*`), 576-cluster 6 km portal navigator & gate pier clearance. | Directly reusable for arbitrary integer `faction_id` keys once `GameState`/`DiplomacyConquestRules`/`CampaignSave` drop `0..6` loops! |
| [`human_unit.gd`](../../../scripts/entities/human_unit.gd) & [`unit_ai_routines.gd`](../../../scripts/entities/unit_ai_routines.gd) | Monotonic `unit_id`, `dusk_eaten_today`/`night_morale_today` idempotency flags, `_carry_type`/`_carry_amount`, `GATHER_CLAIMS` soft claim & blocked-approach retry. | `huts[unit_id % huts.size()]` sleeping modulo; no needs/personality/relationships/bed IDs; three fragmented reservation mechanisms (`CROP_FIELD`, `RIVER_FISH_WEIR`, `GATHER_CLAIMS`). |
| [`building_entity.gd`](../../../scripts/entities/building_entity.gd) | Four visual damage stages, construction progress, `CROP_FIELD`/`ANIMAL_PEN`/`RIVER_FISH_WEIR` leases, `_try_reproduce()`. | Rubble sinks and `queue_free()`s after `8.0 s` (`_sink_timer`), erasing abandoned settlements; huts lack individual bed-slot tracking. |
| [`crag_born_trial.gd`](../../../scripts/entities/crag_born_trial.gd) & [`skinned_tribesman_trial.gd`](../../../scripts/entities/skinned_tribesman_trial.gd) | 17-bone shared skeleton across 7 lineages, role kits, 20 Hz distant off-camera loop pose sampling (Phase `10B-2`). | Collapses all `WORK_*` states into single `&"Work"` clip (`_resolve_clip()`); needs occupational/personal clips + library expansion. |
| **O4b / Spike S3 Design** (`OVERHAUL_PLAN.md`) | Validated simplified distant-colony record simulation & route-agent `TravellingGroups` with strict per-ID conservation ledger (staying on branch `spike/s3-colony` until O4b lands). | Needs to integrate O14 needs/housing/daily ledger fields cleanly so toggling Near <-> Far simulation preserves every villager's identity, needs, and production without duplication. |
| **O4a Steps 2–7 *(Queued in progress)*** (`OVERHAUL_PLAN.md`) | Once completed, supplies daily Food upkeep, per-source XP logging, warrior bed & weapon prerequisites, 5-rank training cadence, and activity-based rival XP. | Upstream foundation: `O14A`–`O14E` reuse O4a upkeep/XP/bed rules directly; do not implement duplicate O14 upkeep loops until O4a lands. |

---

## 2. Component Ownership & Module Boundaries

Christ Fallow enforces strict Godot 4.3 conventions ([`AGENTS.md`](../../../AGENTS.md)): helper modules are preloaded (`const Helper = preload(...)`) without `class_name`, typed explicitly on `Variant` reads, with no circular dependencies. Rather than mechanically creating 14 standalone files where existing owners already fit, responsibilities divide as follows:

| Concept from Brief §32 | Recommended Home in Repo | Ownership Rationale |
| :--- | :--- | :--- |
| **`DailyCycle`** | New preloaded helper `scripts/core/daily_cycle.gd` (owned by `GameState`) | Owns 6-band schedule clock, `is_exhausted`, sleep validation, exhaustion gate checks (`can_perform_progression_action()`), and orchestrates the 12-step sleep boundary cleanly without bloating `game_state.gd`. |
| **`DailyReport`** | New preloaded helper `scripts/core/daily_report.gd` (owned by `GameState`) | Tracks source-tagged resource deltas (`PRODUCTION`, `CONSUMPTION`, `TRIBUTE`, `LOOT`, etc.) and builds the settled morning snapshot without polluting entity scripts. |
| **`ActivityRegistry`** | New preloaded helper `scripts/core/activity_registry.gd` (owned by `GameState`, queried by `UnitAIRoutines` / `NPCBrain`) | Unifies `CROP_FIELD`, `RIVER_FISH_WEIR`, `GATHER_CLAIMS`, builder, crafter, hearth seating, recreation, and guard-post slots under one leak-proof lease table. |
| **`NPCNeeds` & `NPCBrain`** | New preloaded helpers `scripts/entities/npc_needs.gd` & `scripts/entities/npc_brain.gd` (called by `HumanUnit` / `UnitAIRoutines`) | Separates utility scoring & priority hierarchy from physical movement/rendering inside `human_unit.gd` (mirroring the `UnitCombatAI` split). |
| **`HousingSystem`** | New preloaded helper `scripts/core/housing_system.gd` (or co-owned with `BuildingEntity` bed metadata) | Owns dwelling capacity, explicit `unit_id <-> bed_slot` mapping, destruction displacement, and homeless fallback. |
| **`SocialSystem`** | New preloaded helper `scripts/core/social_system.gd` | Owns sparse `minId_maxId` affinity records (`-100..+100`), group conversation formation, and bereavement/friendship events. |
| **`FactionRegistry` & `SettlementRegistry`** | New preloaded helpers `scripts/core/faction_registry.gd` & `scripts/core/settlement_registry.gd` (**`O15A-0`**) | Decouples monotonic `faction_id >= 7` lifecycles and geographic `settlement_id` ruins/sites from legacy hardcoded `0..6` arrays. |
| **`VassalageSystem`, `TributeSystem`, `RebellionSystem`** | Extend [`diplomacy_conquest_rules.gd`](../../../scripts/core/diplomacy_conquest_rules.gd) + extract `scripts/core/vassalage_rules.gd` if >500 lines | Keeps all treaty/tribute/loyalty/ultimatum rules cohesive alongside `DiplomacyConquestRules` without splitting tightly coupled political state. |
| **`MigrationSystem`** | New preloaded helper `scripts/systems/migration_system.gd` (or inside `FactionController` coordinator) | Manages non-feral nomadic bands, ruin site scoring, camp establishment, and emergent faction creation (`O15D`). |
| **`WorldHistory`** | Lightweight capped log inside `scripts/core/world_history.gd` | Records major valley milestones (conquests, rebellions, foundings, deaths) with fog-safe filtering for reports & post-victory continuity. |

---

## 3. Dependency Map & Reordered Critical Path

```mermaid
flowchart TD
    O4a["O4a: 1200s Day & Balance (In Progress)"] --> O4b["O4b: S3 Colony Fidelity & Outposts"]
    O5["O5: Skinned Rig Unification"] --> O14B["O14B: ActivityRegistry & Work Clips"]
    O4a --> O14A["O14A: DailyCycle, Exhaustion, Sleep & Report"]
    O14A --> O14B
    O14A --> O14C["O14C: NPCNeeds & NPCBrain Utility AI"]
    O14B --> O14C
    O14B --> O14D["O14D: SocialSystem & HousingSystem"]
    O14C --> O14D
    O4b --> O14E["O14E: Living Rival Settlements"]
    O14D --> O14E
    O14D --> O14F["O14F: Households & Generations"]
    O14E --> O14F

    O14A --> O15A0["O15A-0: FactionRegistry & SettlementRegistry (Pulled Forward)"]
    O14E --> O15A["O15A: Disband, Selective Recruit & Ruins"]
    O15A0 --> O15A
    O14A --> O15B["O15B: Autonomous Vassals & % Tribute"]
    O15A --> O15B
    O15B --> O15C["O15C: Loyalty & Rebellions"]
    O15A0 --> O15D["O15D: Nomad Migration & Resettlement"]
    O15A --> O15D
    O15C --> O15E["O15E: Dynamic Rival Politics"]
    O15D --> O15E
    O15C --> O15F["O15F: Endless Post-Victory Sandbox"]
    O15D --> O15F
    O15F --> O16["O16: Living Wilderness (Deferred)"]
```

### Mandatory Ordering Justifications (Brief §42)
1. **Daily Accounting (`O14A`) -> Production Tribute (`O15B`):** Percentage tribute requires provenance-tagged daily gross production vs. stockpile transfers so stockpiles and refunds are never double-taxed.
2. **Stable IDs (`unit_id`, `Housing` / `O14B`–`O14D`) -> Relationships & Households (`O14D`, `O14F`):** Sparse relationship pairs key off immutable `unit_id`; households require explicit sleeping slots.
3. **`ActivityRegistry` (`O14B`) -> Social Gatherings (`O14D`):** Campfire storytelling and conversations need slot reservations to prevent 30-NPC stacking.
4. **Faction & Settlement Registries (`O15A-0`) -> Ruins, Vassals, Rebellions (`O15A`–`O15D`):** **Reordered ahead of brief's 12D placement** because persistent ruins need `settlement_id` independent of faction ownership in `O15A`, and multiple concurrent rebellions cannot share Faction `6` in `O15C`.
5. **Performance Budgets -> Scale Expansion:** Distant simulation tiers (`O4b` / `O14E`) must run before multiplying valley faction/social workloads.

---

## 4. The 12-Step Sleep & Daily Accounting Boundary

All daily economic, demographic, and political reconciliation executes through **one idempotent pipeline** when the player sleeps (`last_settled_day < day_count`):

1. **Finalize eligible daily production** — Flush pending resource-ledger totals for Day `D` across settled factions.
2. **Reconcile worker activities & carried loads** — Credit/preserve completed worker cargo cleanly; release transient work reservations (`ActivityRegistry`).
3. **Resolve daily consumption** — Deduct subsistence food/upkeep rations; update starvation/morale deltas.
4. **Resolve percentage tribute (`O15B`)** — Compute payable tribute strictly from Day `D`'s `PRODUCTION` ledger minus survival reserves; transfer once.
5. **Update vassal loyalty (`O15C`)** — Apply tribute fairness, prosperity, protection, and opinion deltas.
6. **Evaluate political events (`O15C` / `O15E`)** — Process ultimatum triggers, truce decrements, envoy proposals, and cooldowns.
7. **Resolve migration & resettlement (`O15D`)** — Advance off-screen migration progress, ruin claims, and emergent tribe checks within world caps.
8. **Process demographic events (`O14D` / `O14F`)** — Evaluate eligible hut births (requiring vacant beds + food surplus), maturation/aging steps.
9. **Update social outcomes & `WorldHistory`** — Flush notable friendships, rivalries, and landmark events.
10. **Generate Daily Tribal Report** — Build immutable morning report filtered by `MapExploration` fog state.
11. **Advance `day_count` & reset morning clock (`06:00`)** — Clear `is_exhausted`, restore player energy, reset `DailyCycle` accumulators, stamp `last_settled_day = day_count`.
12. **Autosave (`CampaignStorage`)** — Write crash-safe snapshot only after all 11 prior steps succeed.

> **Live vs. Checkpoint Rule:** Physical gathering, hauling, combat, raids, visible construction, recreation, and travelling groups continue simulating *in real time* during the day. The sleep boundary exists for deterministic daily accounting, never as a shortcut to delete daytime gameplay.

---

## 5. Performance Architecture & Three-Tier Simulation Fidelity

### Observed Hardware Baseline (`Measured Facts Only`, [PERFORMANCE.md](../../PERFORMANCE.md))
- **AMD Ryzen 7 5700U / Radeon Graphics (Godot 4.3 Forward+ Vulkan):**
  - **O0 Legacy 760 m Valley (1280×720):** Opening `19.42 ms` median; Settlement `299.62 ms` median (`27.02 ms` fixed tick, 8 ticks/frame); 171-unit Battle-on `246.20 ms` / Battle-off `257.89 ms`.
  - **O2 Crown Ridges 6 km + Portal Traffic (1600×900):** `9.65 ms` median / `12.05 ms` p95 / `17.51 ms` max (`0` hitches `> 50 ms`).
  - **O3 Crown Ridges Opening (1600×900):** `68.44 ms` median wall (`10.97 ms` physics tick) — already above `16.7 ms` (60 fps) budget before O14/O15 load!
  - **O13 171-Unit Battle (1280×720, fixed 60 Hz):** `65.4–67.5 ms` wall, `31.5–32.6 ms` physics tick, `~2,790` visible / `~5,680` shadow draws.

### Simulation Fidelity Tiers & Mitigation Strategy

| Tier | Range / Condition | Simulation & Presentation Behaviour | Conservation Invariant |
| :--- | :--- | :--- | :--- |
| **Tier 1 — Nearby Physical** | Inside full-detail range around Chieftain / active focus (`~150 m`, matching O4b/S3) | Full `CharacterBody3D` movement, `OverhaulNavigation`, per-unit `NPCBrain`, full bone clips, dynamic recreation & combat contact (`25 m` C6 zone fidelity). | Canonical owner of live HP, carry cargo, reservations, and needs. |
| **Tier 2 — Distant Visible** | In camera/region visibility outside near ring (`~150–400 m`) | Staggered `NPCBrain` decisions (`1–2 Hz`), **Phase `10B-2` 20 Hz skeletal loop pose sampling** (already retained), simplified combat resolution when out of `25 m` duel focus. | Immediate promotion to Tier 1 upon camera/chieftain approach without resetting needs or cargo. |
| **Tier 3 — Faraway Abstract** | Beyond O4b detail threshold (`> ~400 m`, outside Watchtower/player army range) | Uses **O4b/Spike S3 colony record abstraction** extended with O14 needs/housing/daily ledger + O4b `TravellingGroup` route agents along portal paths. | **Zero duplicate units or double production:** Every `unit_id` lives in *exactly one* state (Live node, Colony record, or Travelling group) per S3 ledger invariant. |

**Mandatory Engineering Guardrails:** Bounded async pathfinding queue (`OverhaulNavigation`), `SpatialIndex` radius queries only (zero tree scans), pooled `CombatVFX`, sparse relationship storage, staggered utility AI ticks, and matched before/after benchmarks on `benchmark_campaign_frames.gd` for every heavy slice.

---

## 6. Save/Load & Schema Migration Strategy (`v5 -> v6`)

- **During Phase O14 (`v5` Additive Compatibility):** Current Crown Ridges saves use `CampaignSave.VERSION = 5` (`OLDEST_LOADABLE_VERSION = 5`). O14 fields (`is_exhausted`, `last_settled_day`, `daily_report_history`, unit `needs`/`personality`/`bed_slot_id`/`home_hut_id`, sparse `social_relationships`, `housing_assignments`) can be added to `v5` using optional validated schemas and deterministic missing-field defaults (exactly as `campaign_save.gd` already handles equipment, Arena, and exploration fields).
- **At Prerequisite Slice `O15A-0` (Recommended Bump to `v6`):** Introducing dynamic monotonic `faction_id` (`>= 7`), immutable `settlement_id`s, persistent ruin structs, vassal loyalty maps, and migration groups breaks `campaign_save.gd`'s hardcoded `range(7)` contract. Recommend bumping `VERSION := 6` while keeping `OLDEST_LOADABLE_VERSION := 5` so existing Crown Ridges `v5` campaigns migrate cleanly upward (`0..6 -> dynamic registry`, generating deterministic `settlement_id`s for founded camps).
- **Required Persistence Fields (Brief §33):** `time_of_day`, `is_exhausted`, `last_settled_day`, daily ledger accumulators & latest `DailyReport`, per-unit `unit_id`/needs/personality/occupational XP/carried cargo/`bed_slot`, sparse relationship pairs, building `settlement_id`/ruin ownership/`salvage_claimed`, `FactionRegistry` (`next_faction_id`, active/collapsed records), `SettlementRegistry`, vassal agreements & tribute rates/carries, loyalty & rebellion cooldown/ultimatum states, migrating bands, and capped `WorldHistory`.
- **No Transient Node References:** Reservations (`ActivityRegistry` pointers to live nodes) are **never serialized as raw Godot `Node` pointers**; on load, entities persist logical IDs (`assigned_hut_id`, `assigned_field_id`, `_carry_type`) and rebuild clean transient leases on tick 1.

---

## 7. Multi-Agent Development Workflow & Review Gates

Because active development runs across multiple specialized agents/sessions:
1. **Planner:** Scopes one bounded slice (contract, affected files, save fields, acceptance assertions) before edits begin.
2. **Implementer:** Modifies only the slice's owned files, preserving Godot 4.3 strictness rules and sibling agents' branches (`overhaul` gameplay vs `overhaul-assets` assets/audio).
3. **Reviewer:** Independently audits invariants, exhaustion bypasses, reservation leaks, `v5/v6` save edge cases, and diff cleanliness.
4. **Verifier:** Executes targeted & regression Forward+/headless suites in isolated `APPDATA` / `CHRIST_FALLOW_QA_APPDATA` temp directories and records exact commands, hashes/logs, and pass/fail counts in [`HANDOFF.md`](../../HANDOFF.md).
5. **Single Source of Truth:** Only committed checkpoints with recorded verification outputs advance the slice status in [`OVERHAUL_PLAN.md`](OVERHAUL_PLAN.md) and [`HANDOFF.md`](../../HANDOFF.md).
