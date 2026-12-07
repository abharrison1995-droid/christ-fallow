# Verification Plan — Phases O14–O16

> **Status: Proposed** — Acceptance gates, existing-suite regression mappings, proposed test scripts, and matched benchmark protocols for [Living Tribe (Phase O14)](LIVING_TRIBE.md), [Living Valley (Phase O15)](LIVING_VALLEY.md), and [Living Wilderness (Phase O16)](LIVING_VALLEY.md#10-phase-o16--the-living-wilderness-deferred--proposed). Do not report any test below as passing until executed cleanly in an isolated environment after implementation.

---

## 1. Measurable Acceptance Criteria by System

### Daily Cycle & Exhaustion (`O14A`)
- Multiple consecutive campaign days complete via physical player sleep without timing stalls or softlocks.
- Chieftain never auto-collapses or loses movement/UI control upon reaching `02:00` exhaustion.
- Every progression-generating entry point (`recruit`, `hire_nomad_villager`, `award_xp`, `unlock_perk`, manual harvest, build assist, `upgrade_stone_age_tier`, `queue_craft`) is authoritatively blocked while exhausted with clear HUD explanation.
- Nighttime raids, Warhorn defense, rescue (`E`), unit inspection, and camera/POV controls remain playable while exhausted.
- Sleeping increments `day_count` **exactly once**, resets exhaustion at `06:00`, never duplicates daily income/tribute across early sleep or reload, and triggers autosave cleanly.
- Missing/destroyed Sleeping Huts fall back cleanly to the Campfire/Awakening bedroll so sleep progression never softlocks.
- Awakening Opening Tutorial (`verify_opening_tutorial.gd`) remains 100% completable under the new daily cycle.

### Intelligent Workforce & Animations (`O14B`)
- Workers distribute across available trees, rocks, bushes, fields, weirs, and construction sites via `ActivityRegistry` slots without multi-worker node pileups.
- All 7 lease-release conditions cleanly free slots (completion, death/KO, target destroyed, role change, combat interrupt, nav stall, timeout).
- Evening wind-down preserves `_carry_type`/`_carry_amount` across dusk, combat interrupts, and save/load.
- Destroyed workplaces or depleted nodes never trap NPCs in stuck pathing loops.
- All 17 occupational states render distinct, readable clips (`GA-L`) without tying authoritative yields to frame sampling.

### Social Behaviour & Housing (`O14C`, `O14D`)
- Autonomous NPCs transition cleanly from `DAY_WORK` to evening leisure (`19:00–22:00`) without player micro-commands.
- Multiple staggered social groups form concurrently across campfires, totems, benches, and paths rather than clumping identically.
- Sparse relationship affinities (`-100..+100`) and trait attributes persist faithfully across warm and cold save/load.
- Threat alerts (`Hierarchy #2–#3`) interrupt leisure/sleep immediately and release recreation/bed slots.
- `HousingSystem` strictly enforces bed capacity; overcrowded/destroyed-hut villagers behave deterministically without corrupting occupancy counts.

### Autonomous Vassalage & Rebellion (`O15B`, `O15C`)
- Conquered vassals keep valid adult leadership, autonomous economy/tech/military progression, and living civilian routines (`O14E`).
- Percentage tribute calculates strictly from newly generated `PRODUCTION` ledger totals minus protected food/survival reserves—never double-taxing stockpiles, incoming gifts, or refunds.
- Loyalty (`0–100`) responds traceably to tribute changes, starvation, defense, gifts, and diplomatic state.
- Rebellions fire through telegraphed ultimatum stages and field **only** the vassal's actual existing population, weapons, armor, and perks (zero fabricated armies).

### Conquest, Ruins & Resettlement (`O15A`, `O15D`)
- Selective recruits move into Faction `0` once with original `unit_id`, lineage, appearance, rank, equipment, traits, and sparse history intact.
- Disbanded villages become `ABANDONED` `SettlementRegistry` sites with persistent damaged ruins that block repeat salvage/loot exploits.
- Nomadic bands discover abandoned sites, establish temporary camps, construct essentials, and organically found new unique dynamic factions (`faction_id >= 7`, never aliasing defunct IDs) capable of full diplomacy and combat.
- Repeated conquest/disband/resettle cycles produce zero orphaned spatial index entries, portal nav leaks, or duplicate unit IDs.

### Long-Term Endless Simulation (`O15E`, `O15F`)
- Valley unification fires the victory summary milestone once without blocking **Continue Sandbox** gameplay; subsequent days do not re-trigger victory every frame/day.
- Seeded multi-day headless soak tests (e.g., 30–60 simulated days via `TimeHarness`) run without unbounded population/faction explosion, save bloat, or entity/ID corruption.
- Frame times and physics tick costs remain inside agreed hardware budgets compared against matched controls.

---

## 2. Existing Verifier Regression Mapping

Existing [`scripts/tools/`](../../../scripts/tools) suites must stay green or be updated explicitly when contracts intentionally evolve:

| Existing Verifier / Tool | Existing Coverage | Required O14–O16 Maintenance / Impact |
| :--- | :--- | :--- |
| [`time_harness.gd`](../../../scripts/tools/time_harness.gd) & [`verify_time_harness.gd`](../../../scripts/tools/verify_time_harness.gd) | Fast day jumping (`jump_days()`), full simulation (`run_days()`), `--time-scale=N` | **Key Test Engine:** Update `jump_days()` / `run_days()` for `DailyCycle` exhaustion & sleep settlement parity so multi-day O14/O15 tests don't stall at `02:00`. |
| [`verify_opening_tutorial.gd`](../../../scripts/tools/verify_opening_tutorial.gd) | 5-step Awakening tutorial, Peace Buffer, Skip, Step 4 reload | Verify `DAY_LENGTH_SECONDS`, fallback sleep location, and tutorial action eligibility before exhaustion. |
| [`verify_campaign_save.gd`](../../../scripts/tools/verify_campaign_save.gd) | Schema validation, legacy rejection, in-session/cold reload, signal order | Extend with O14 additive `v5` checks and `O15A-0` `v5 -> v6` migration fixtures + corrupt dynamic-registry rejection cases. |
| [`verify_diplomacy_leaders.gd`](../../../scripts/tools/verify_diplomacy_leaders.gd) | Negotiation, gifts, alliances, truces, tribute, succession, conquest | Update conquest assertions when `ASSIMILATE`/`RAZE` transition to Disband/Selective Recruit/Vassal in `O15A`. |
| [`verify_farming_taming.gd`](../../../scripts/tools/verify_farming_taming.gd) (`--crop-jobs`) | Crop worker reservations, blocked retries, Livestock, Mounts | Regression-check unified `ActivityRegistry` slot compatibility with `CROP_FIELD` leases. |
| [`verify_river_fish_weir.gd`](../../../scripts/tools/verify_river_fish_weir.gd) | Fish Weir placement, single-Forager reservation, hauling, reload | Regression-check unified `ActivityRegistry` bank reservation & cargo retention across dusk/sleep. |
| [`verify_crag_born.gd`](../../../scripts/tools/verify_crag_born.gd) & [`verify_skinned_lineages.gd`](../../../scripts/tools/verify_skinned_lineages.gd) | 17-bone rigs, kits, clip playback, 20 Hz distant cadence | Extend to verify `O14B`/`O14D` clip playback without breaking combat/hit/death priorities. |
| [`verify_campaign_ui.gd`](../../../scripts/tools/verify_campaign_ui.gd) & [`verify_map_fog.gd`](../../../scripts/tools/verify_map_fog.gd) | 1280×720 / 1600×900 / 1920×810 UI & `--large-ui`, Fog shroud | Verify Exhaustion HUD warnings, Daily Report modal, Selective Recruitment cards, Vassal UI, and fog-gated Valley News. |
| [`benchmark_campaign_frames.gd`](../../../scripts/tools/benchmark_campaign_frames.gd) | Matched `opening`, `settlement`, `battle-on`, `battle-off` timings | Mandatory before/after gate for `O14C`, `O14D`, `O14E`, and `O15D`. |

---

## 3. Proposed New Verification Scripts (`To Be Built Per Slice`)

All new suites live in `scripts/tools/`, run deterministically with fixed seeds and isolated temp `APPDATA` / `CHRIST_FALLOW_QA_APPDATA`, and preserve user campaign saves:

| Proposed Script | Target Slice | Core Assertions |
| :--- | :--- | :--- |
| `verify_daily_cycle.gd` | `O14A` | Clock stops progression past `02:00`, sleep increments `day_count` once, early-sleep anti-exploit check, destroyed-hut Campfire bedroll fallback, `06:00` wake state. |
| `verify_player_exhaustion.gd` | `O14A` | Exercises *every* restricted rule call site directly (`award_xp`, `unlock_perk`, hire nomad, recruit wanderer, harvest, build assist, craft/tier) + verifies combat/Warhorn/rescue still work at `02:00` + warm/cold save preserves `is_exhausted`. |
| `verify_daily_accounting.gd` | `O14A` | Compares source-tagged `PRODUCTION` vs `CONSUMPTION` vs `TRIBUTE`/`LOOT` net deltas; verifies idempotency across interrupted sleep & multiple reload cycles; verifies Fog of War redacts unseen rival events. |
| `verify_activity_reservations.gd` | `O14B` | Multi-worker contention across trees/rocks/fields/weirs/pits/builders; enforces exclusive slot counts, nav-stall fallback, death/role-swap/combat release, and cargo survival at dusk/reload. |
| `verify_npc_autonomy.gd` | `O14C` | Deterministic seeded utility AI selection across `06:00 -> 22:00`, commitment hysteresis (no thrashing), and 8-tier override checks (Warhorn, Arena, raid threat preempting work/leisure). |
| `verify_social_system.gd` | `O14D` | Evening `19:00–22:00` group formation, `TalkGesture`/`Listen` orientation, sparse relationship creation & affinity accumulation across shared work/meals, friendship/rivalry save/load round-trip. |
| `verify_housing_system.gd` | `O14D` | Explicit hut/bed slot assignment, capacity bounds, homeless fallback, hut destruction reassignment, night-guard day shift, and reload restoration. |
| `verify_dynamic_factions.gd` | `O15A-0` | `FactionRegistry` & `SettlementRegistry` lifecycle: monotonic `faction_id >= 7`, non-recycling on defeat, `SpatialIndex` parity, `v5 -> v6` migration, and UI/map/diplomacy dynamic iteration. |
| `verify_vassalage.gd` | `O15A`, `O15B` | Disband vs. Vassal modal choices, <=3 selective recruitment preserving identity/gear/housing limits, persistent abandoned ruins (`salvage_claimed` exploit block), autonomous vassal building/training. |
| `verify_tribute_accounting.gd` | `O15B` | Provenance-only taxation (verifies existing stockpiles, incoming gifts, and refunds remain untaxed), minimum survival reserve clamp, fractional remainder/shortfall rules, and 5–50% rate changes affecting loyalty. |
| `verify_rebellion.gd` | `O15C` | Loyalty decay -> grievance -> tribute withhold -> ultimatum choices -> War of Independence using real army/stockpile -> reconquest & cooldown against instant repeat loops. |
| `verify_settlement_resettlement.gd` | `O15D` | Full 9-stage cycle: active rival -> disbanded ruin -> nomad discovery -> camp setup -> emergent dynamic faction (`>= 7`) -> growth & diplomacy within max-faction caps. |
| `verify_long_campaign.gd` | `O15E`, `O15F` | Seeded 30–60 day headless soak via `TimeHarness`: post-victory **Continue Sandbox**, multiple rebellions & resettlements, bounded population/save size, zero orphan IDs, and `O4b/S3` near/far parity spot checks. |

---

## 4. Test Execution, Benchmarks & Visual/Playtest Gates

- **Isolated Forward+ Protocol ([ROADMAP.md](ROADMAP.md#verification-gate-commands-windows-powershell)):** Run Godot 4.3 suites sequentially using isolated `$env:APPDATA` & `$env:CHRIST_FALLOW_QA_APPDATA` temp directories (`1280×720` for functional checks; `1600×900` & `1920×810 --large-ui` for UI/layout checks). Require `exit 0`, completion markers, and zero script/parse/shader errors.
- **Matched Benchmarks (`O14C`, `O14D`, `O14E`, `O15D`):** Run paired `control` vs `candidate` launches (`--scenario=settlement`, `--scenario=battle`, `--fixed-step`) on identical hardware and record median / p95 / p99 timings honestly in [`PERFORMANCE.md`](../../PERFORMANCE.md).
- **Animation & Visual Gallery (`GA-L`):** Export new Blender 4.5 clips, import headless (`--import`), capture contact/turntable sheets in `captures/galleries/`, and secure owner review before promoting to `assets/`.
- **Manual Playtest Scenarios:** Dedicated 20-minute "observe the village" evening walkthrough covering dawn wakeup, bustling daytime occupations, dusk hearth meal, evening campfire storytelling, exhaustion lock at `02:00`, physical sleep & morning report.

---

## 5. Recommended First Implementation Task (Bounded Starter Slice)

> **Active Queue Note & Prerequisite Gate:** The immediate active task on `overhaul` right now is **verifying/committing O4a Step 1 (17 uncommitted files in `scripts/`) and completing O4a Steps 2–8** ([Resume checklist](../../HANDOFF.md#next-actions)). **`O14A-1`** below is the recommended starter slice **once Phase O14 opens** (post-O12 or by explicit owner sign-off). Never implement O14 concurrently inside uncommitted O4a files.

### Starter Slice: **`O14A-1` — DailyCycle Exhaustion Gate, Physical Sleep & Morning Reset**
- **Why First:** Smallest cleanly bounded root prerequisite (`O14A` foundation). Delivers immediate testable player pacing control with minimal file footprint and zero dependency on new Blender animations, social graphs, or dynamic faction IDs.
- **Exact Scope:**
  1. Introduce preloaded `scripts/core/daily_cycle.gd` *(new proposed helper)* owning `DAILY_SCHEDULE` bands (`06:00–02:00`), `is_exhausted: bool`, `last_settled_day: int`, and `can_perform_progression_action(faction_id, action_kind)`.
  2. Wire [`scripts/core/game_state.gd`](../../../scripts/core/game_state.gd): stop automatic `time_of_day >= 24.0 -> day_count += 1` clock rollover; set `is_exhausted = true` at `02:00`; expose `request_player_sleep(sleep_source)` executing idempotent morning reset (`06:00`, `day_count += 1`, save-safe lock).
  3. Enforce authoritative exhaustion guards at entry points in `game_state.gd` (`award_xp`, `unlock_perk`, `hire_nomad_villager`), `faction_controller.gd` (`queue_craft`, `upgrade_stone_age_tier`), `player_controller.gd` (manual harvest/build assist, `[E]` sleep interaction on `SLEEPING_HUT` or fallback `CAMPFIRE`/start-camp bedroll), and `unit_combat_ai.gd` (wanderer recruitment).
  4. Persist additive optional `v5` fields (`is_exhausted`, `last_settled_day`, `clock_stalled_for_sleep`) in [`scripts/core/campaign_save.gd`](../../../scripts/core/campaign_save.gd) with missing-field defaults.
  5. Display exhaustion banner/sleep prompt + action denial messages in HUD (`hud_controller.gd`).
- **Acceptance Criteria & Verification:** Build `verify_daily_cycle.gd` & `verify_player_exhaustion.gd`, plus re-run `verify_time_harness.gd`, `verify_opening_tutorial.gd`, `verify_campaign_save.gd`, and `verify_campaign_ui.gd` in isolated Forward+ Vulkan (`1280×720` & `1600×900 --large-ui`) with exit `0` and clean logs.
