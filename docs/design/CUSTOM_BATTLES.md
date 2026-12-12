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

## B0–B2 as built (Job 19)

[Job 19 review](../reviews/JOB_19_BATTLES_CORE_REVIEW.md) has the cost table, the fill proof and the verification.

**B0, the session.**
- `GameState.session_kind` is `"campaign"` or `"custom_battle"`, with `custom_battle` holding the setup (cap, seed, both random-filled armies). `start_custom_battle()` sets them; `end_campaign()` puts back the campaign session.
- `save_game()`, `load_game()`, `sleep_until_dawn()` (and so its autosave) and `start_new_campaign()` refuse first, with the event-log line "Custom battles are never saved, loaded or slept through." `DailyCycle.can_sleep_now()` gives the same reason at a bed. F9, F10 and the Pause menu go through these calls; the Pause menu's Save and Load buttons are disabled too.
- `GameState._process()` runs only map sight and music in a battle, so the clock (held at 12:00), midnight, raids, the Peace Buffer, colony simulation, travelling groups and festivals never tick. `FactionController` skips rival AI. The guide is skipped, `WorldHistory.suspended` and `DailyReport.suspended` drop records, and conquest and victory checks return early.
- `CustomBattleSession` (`scripts/systems/custom_battle_session.gd`) mirrors `CampaignSession`: it mounts `scenes/main.tscn`, calls `start_custom_battle()` and tears down on `title_requested`. The title lists **Custom Battle** between Load Game and Settings.
- The placeholder field: `world_generator.populate_custom_battle()` loads the Crown Ridges terrain around camp 0 and spawns only the player's Chieftain, with no wildlife, wanderers, bands, sites or rivals. A ledger card names both armies and their spend, and the campaign objective bar is hidden.

**B1, points.** `scripts/core/battle_points.gd`, pure static, no `class_name`.
- Unit cost = round to 5 of (class base × (100% + 10% a level above 1 + 10% a rank)) + the six slots' gear costs. Gear cost is the item's crafting recipe weighted by material (obsidian 8, bone 2, hide and flint 1.5, wood, stone and food 1), rounded to 5 with a minimum of 5. The torch, fists and uncraftable rival gear are not for sale.
- A warrior's weapon must be his class's or the classless Wooden Club; two-handed weapons take no off-hand.
- Presets `<CLASS>_T0`–`T3`: T0 is level 1 with the class's default weapon and off-hand; T1–T3 are levels 2/4/7, ranks 1/2/4 and exactly the tribesman upgrade kits, which `GameState.can_upgrade_tribesman_gear()` now reads from `BattlePoints.tier_kit()`.
- The basic Chieftain (level 1, Great-Spear and Hide Buckler) is free. Levels cost 40 × the factor's excess, and only slots changed from the basic kit pay.

**B2, random fill.** `scripts/core/battle_fill.gd`: a bounded knapsack in 5-point steps over the roster, a Chieftain tier and at most 30 warriors. A layered DP counts armies per (warriors, spend) with saturation at 2; the best spend is the largest reachable one. A seeded walk back through the layers picks uniformly among the valid moves, so every optimal army can come up. `reroll()` takes the next seed and leaves the previous army's walk at a random branch point, so it always differs when another optimal army exists. Results carry `spent`, `remaining`, `counts`, the Chieftain tier and `alternatives`, and `summary()` gives "Spent 600 of 600 · 0 left".

## B3–B4 as built (Job 20)

The builder and field replace the placeholder. The title opens two scrollable army lists, initially filled. Each has a tier selector, preset counts, spend and remainder. The builder reprices manual edits and caps each side at 30 warriors. Start checks both armies again.

On Crown Ridges, BattleField places centered ranks of up to ten with a Chieftain behind each. The two sides start at war. Raid objectives follow the opposing Chieftain every half second without starting campaign travel or parley. The ordinary warrior AI owns target selection, attacks, rolls, jumps and plunges. Player orders and map Rally remain available. In spectator mode the camera looks across midfield while both Chieftains fight under AI control.

A Chieftain fall ends combat before campaign succession. The in-memory setup records `winner` (0, 1 or −1 for a draw). Back to Builder drops that field and retains the setup. See the [Job 20 review](../reviews/JOB_20_BATTLES_PLAYABLE_REVIEW.md) for tests and remaining work.

## B5–B6 as built (Job 21)

The session tracks first incapacitations by fighter instance. A wound or immediate death counts once. A later bleed-out adds nothing. Enemy credit requires the opposing faction as attacker. Survivors are the remaining fighters including any standing Chieftain. The session snapshots both rows and the winner before showing results and discards its data on exit. No save fields change.

Rematch uses a deep copy of the original setup through the title launch path. The seed, cap, mode, kits and roster counts persist. Combat timing and outcomes can change. Back to Builder opens that same setup for edits.

The cap scenarios mount seeded spectator battles through the same session and measure the opening exchange. See the [review](../reviews/JOB_21_BATTLES_RESULTS_REVIEW.md) for limits and measurements.
