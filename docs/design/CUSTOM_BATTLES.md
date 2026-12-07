# Custom Battles

> Tickets B0–B6, Jobs 19, 20 and 21. Split from the V1 additions plan on 7 Dec 2026. Order, owners and gates live in the [V1 queue](../V1_QUEUE.md).
>
> Code references name the file and symbol. They were resolved at baseline `8b9adb0` and point to the modules split out before Job 4 (7 Dec 2026).

## What exists and what's missing

### 1D. Custom Battles

| Exists | Where |
|---|---|
| Arena bouts spawn opponents, leash them, resolve, and offer an exhibition spectator camera | `arena_rules.gd` `start_bout()`, `_spawn_opponent()`, `player_controller.gd` `set_arena_spectate()` |
| O18 tactical combat, squad orders, 30-a-side benchmark (foot and mounted) | `tactical_combat.gd`, `combat_command_system.gd` `issue_order()`, `benchmark_campaign_frames.gd` `_setup_battle_30()` `_build_large_layer()` `_saddle_fighter()` |
| Gear tiers already defined for the tribesman upgrade | `game_state.gd` upgrade API (Phase 4.2) |

**Missing:**
- A session that can't touch campaign saves. GameState is a single autoload with save, F9/F10, sleep autosave and the clock all active.
- Points costs, the army builder, random fill and rerolls
- A battlefield and a CPU-side Chieftain
- CPU vs CPU
- Results and rematch
- A cap benchmark

## Locked requirements and proposed defaults

| Locked (from the brief) | Proposed default (needs owner sign-off) |
|---|---|
| Custom Battles never change campaign saves. Equal cap per side. Basic Chieftain free. Class, level and gear set cost. Random fill spends as much as possible without going over. Rerolls. Player vs CPU and CPU vs CPU | One battlefield is a cleared Crown Ridges clearing. Foot units only. Presets come from the upgrade tiers T0–T3. Cap defaults come from the benchmark |

## Tickets

Each ticket lists its likely files, save risk and acceptance checks. Acceptance lanes are marked as follows:

- **S** — scripted Forward+ verifier
- **R** — rendered capture or playtest
- **N** — real network test
- **O** — owner approval

### Custom Battles

**B0 — Session mode.**
- **GameState:** add `session_kind` (`"campaign"` or `"custom_battle"`). Custom battles refuse save and load, F9/F10, sleep and autosave. They also turn off:
  - the clock
  - raids
  - colony simulation
  - the guide
  - daily reports
  - festivals
  - the Chronicle
- **Session and title:** add a `CustomBattleSession` that mirrors `campaign_session.gd`, and a "Custom Battle" entry on the title.
- **Acceptance:** S compares the bytes of `user://christ_fallow_save.json` and the Preferences file before and after a battle. Continue then loads the untouched campaign.

**B1 — Points model.**
- **New file:** `scripts/core/battle_points.gd`, pure and static.
- **Costs:** class base cost × level/rank factor, plus the cost of each of the six gear slots, taken from existing definitions.
- **Presets:** per class, from tiers T0–T3.
- **Free Chieftain:** the basic Chieftain costs nothing on both sides; only upgrades cost.
- **Acceptance:** S headless table checks.

**B2 — Random fill.**
- **Algorithm:** bounded knapsack over the legal roster up to the cap. It finds the largest possible spend, then breaks ties with a seeded random pick. Rerolling changes the seed. Show the amount spent and left over.
- **Acceptance:** S property sweep over caps and seeds: never over the cap, always equal to the best possible spend.

**B3 — Builder UI.** Both sides, manual or random for the opponent, Chieftain choice. Reuse the C1 widgets later.

**B4 — Battlefield and AI.**
- **Battlefield:** a cleared Crown Ridges clearing with population skipped.
- **Formations:** two.
- **CPU side:** an AI Chieftain, driven by the raid pattern behind battle-30 (`benchmark_campaign_frames.gd` `_setup_battle_30()`).
- **Player-led battles:** use `PlayerController` and `combat_command_system`.
- **CPU vs CPU:** uses `set_arena_spectate`.

**B5 — Results and rematch.** Casualties, survivors and KOs. Rematch runs the same armies with the same seed. Back to the builder, or to the title.

**B6 — Cap benchmark.** Add custom-battle caps to `benchmark_campaign_frames.gd`, then set the default and maximum cap from measured frame times. Make no promises about size in advance.
