# Job 19 review: Battles core (B0–B2)

> Branch `job19`, from `e5a98e3`. Spec: [Custom Battles](../design/CUSTOM_BATTLES.md#b0b2-as-built-job-19). Costs and caps are provisional picks for [playtest Session 10](../PLAYTESTS.md#10-custom-battles).

## What changed

**B0, the session mode.**
- `game_state.gd`:
  - `session_kind` (`"campaign"` or `"custom_battle"`), `custom_battle` (the setup), `is_custom_battle()` and `custom_battle_refusal()`.
  - `start_custom_battle(setup)` refuses over a live campaign. It initializes the factions without the opening, then suspends the Chronicle and the daily report, skips the guide, zeroes the Peace Buffer, holds the clock at 12:00, marks the obsidian cache as taken so it isn't drawn, and populates the placeholder field.
  - `save_game()`, `load_game()`, `sleep_until_dawn()` and `start_new_campaign()` refuse first and post the event-log line "Custom battles are never saved, loaded or slept through." F9, F10, the Pause menu and the sleep autosave all pass through these four calls, so the refusal lives in one place.
  - In a battle `_process()` only refreshes map sight and music, so the clock, midnight, raids, the Peace Buffer, colony simulation, travelling groups and festivals never tick. Conquest and victory checks return early.
  - `end_campaign()` now also resets the session, the setup, the guide skip, the Peace Buffer, the clock and the day.
  - `can_upgrade_tribesman_gear()` reads its tier kit from `BattlePoints.tier_kit()`, so the shop and the battle presets cannot drift apart. The kit is unchanged, which `verify_custom_battles` checks against the old literals.
- `daily_cycle.gd`: `can_sleep_now()` returns the battle refusal, so a bed shows the reason.
- `world_history.gd` and `daily_report.gd`: a `suspended` flag drops records (for example combat deaths through `social_system`). `reset()` clears it.
- `faction_controller.gd`: rival AI skips a battle.
- `world_generator.gd`: `populate_custom_battle(center)` clears both caves and the opening, loads the terrain, creates the controllers and spawns only the player's Chieftain. There is no wildlife, wanderers, bands, sites or rivals.
- `campaign_overlays.gd`: the Pause menu's Save Campaign and Load Campaign buttons are disabled in a battle.
- `title_screen.gd`: a **Custom Battle** button between Load Game and Settings, reachable by click and by arrow keys and Enter. It runs `_begin_custom_battle()`, which mirrors `_begin_campaign()`.
- `custom_battle_session.gd` (new) mirrors `campaign_session.gd`:
  - It mounts `scenes/main.tscn`, random-fills both sides at the default cap with a random seed (the CPU side uses seed + 7919), and starts the battle.
  - It tears down on `title_requested`.
  - It shows a placeholder ledger card naming both armies and their spend.
  - It hides the campaign objective bar ("place your Tribal Campfire", "Raiders Active"), even after a HUD toggle, without editing the HUD.

**B1, points.** `battle_points.gd` (new), pure static, with no `class_name` and only `GameData` reads. It has the gear costs, class costs, legal kits, presets, Chieftain costs and army cost.

**B2, random fill.** `battle_fill.gd` (new), pure static: `random_fill()`, `reroll()`, `best_spend()` and `summary()`.

**Verifier.** `verify_custom_battles.gd` (new): the headless points tables, a brute-force check and a fill sweep, then a rendered session flow.

None of the Job 15a overlap files are edited.

## Cost table

Unit cost = round₅(class base × level and rank factor) + the six slots' gear costs.

- **Factor:** 100% + 10% for each level above 1 + 10% for each rank. Levels are clamped to 1–10 and ranks to 0–5.
- **Gear cost:** round₅ of the item's crafting recipe, weighted by material, with a minimum of 5.
  - obsidian 8
  - bone 2
  - hide and flint 1.5
  - wood, stone and food 1
- **Not for sale:** the torch, fists and rival-only gear with no recipe (such as `DEEP_SHIV`).

| Slot | Items (points) |
|---|---|
| Weapon | Wooden Club 5 (any class), Flint Dirk 5, Rawhide Sling 5, Stone Spear 10, Hunting Bow 10, War Club 10, Barbed Javelin 10, Great-Spear 15, Obsidian Cleaver 25 |
| Off-hand | none 0, Wood Shield 5, Hide Buckler 10, Bone Shield 20 |
| Head | none 0, Hide Hood 5, Bone Helm 10, Obsidian Helm 25 |
| Body | none 0, Hide Tunic 5, Bone Guard 10, Pelt Mantle 15, Obsidian Plate 30 |
| Legs | none 0, Hide Leggings 5, Bone Greaves 15, Obsidian Greaves 25 |
| Feet | none 0, Hide Wraps 5, Pelt Boots 10, Ridge-Striders 15 |

**Class base costs.**

| Class | Base cost |
|---|---|
| Spearman | 30 |
| Knife-Raider | 30 |
| Javelineer | 30 |
| Archer | 35 |
| Brute | 35 |
| Slinger | 25 |

The Archer and the Brute cost more for range and mass; the Slinger is the cheap filler.

**Kit legality.** A warrior's weapon must be his class's or the classless Wooden Club. Two-handed weapons take no off-hand.

**Presets** (level and rank T0 1/0, T1 2/1, T2 4/2, T3 7/4, so factors 100/120/150/200%):
- T0 is the class's default weapon and its default off-hand.
- T1–T3 are exactly the tribesman upgrade kits.

| Preset | T0 | T1 | T2 | T3 |
|---|---|---|---|---|
| Spearman | 50 | 60 | 100 | 190 |
| Knife-Raider | 35 | 50 | 85 | 160 |
| Archer | 45 | 60 | 100 | 175 |
| Brute | 45 | 55 | 100 | 190 |
| Javelineer | 50 | 60 | 100 | 185 |
| Slinger | 30 | 45 | 80 | 150 |
| Chieftain | **0** | 20 | 55 | 155 |

The Brute's T0 carries his default War Club (10). His T1 upgrade kit swaps it for the Wooden Club (5) and adds the Hide Tunic and Wraps.

**The Chieftain.**
- The basic Chieftain, at level 1 with the Great-Spear and Hide Buckler, is free on both sides.
- Levels cost 40 × the factor's excess, so level 2 costs 5.
- Only slots that differ from the basic kit pay their gear cost.
- The Chieftain T1–T3 presets keep the Great-Spear and take the Spearman tier's armour. T3 adds the Bone Shield.

**Caps (provisional).**
- The default cap is 600 points a side and the maximum is 3,000.
- An army is at most 30 warriors plus the Chieftain, matching the battle-30 benchmark.
- Job 21's benchmark replaces the cap picks.

At 600 a side, the fills in these runs fielded 3 to 11 warriors. One seed gives Chieftain T3 with Archer T3, Brute T3 and Slinger T2; another gives Chieftain T0 with 11 warriors.

## Random fill and its proof

**Problem.** Pick one Chieftain preset c₀ and counts x₁…x₂₄ ≥ 0 of the warrior presets. They must satisfy Σxᵢ ≤ N (30) and cost(c₀) + Σxᵢ·wᵢ ≤ cap. The goal is to maximise the spend, and then to choose uniformly, by a seeded RNG, among the walks that reach it. Every cost is a multiple of 5, so the DP works in steps of 5.

**DP.** The base layer is L₀[n][s] = #{Chieftains with cost s} when n = 0, and 0 otherwise. For each warrior preset i with weight w, Lᵢ starts as a copy of Lᵢ₋₁. Then, for n = 1…N and s = w…S in increasing order, Lᵢ[n][s] += Lᵢ[n−1][s−w]. Because the update reads the current layer, it allows any number of copies of preset i, and that number is bounded by N through the n index. Every entry saturates at 2.

**Claim 1.** Lᵢ[n][s] > 0 exactly when an army exists that uses presets 1…i, has n warriors and costs s. Lᵢ[n][s] ≥ 2 exactly when at least two such armies exist.

*Proof.* By induction on i and then n. Without saturation, the recurrence Lᵢ[n][s] = Lᵢ₋₁[n][s] + Lᵢ[n−1][s−w] counts armies by the number of copies of preset i. The first term counts armies with none. The second counts armies with at least one, by removing one copy, and that is a bijection. Saturating at 2 is the map min(2, ·). Applied to a sum of non-negative terms, min(2, a + b) = min(2, min(2, a) + min(2, b)), so the saturated values are exactly min(2, true count). ∎

**Claim 2.** best = the largest s ≤ S with Σₙ L₂₄[n][s] > 0. This is the maximum achievable spend. *Proof:* it follows directly from Claim 1, since n runs over 0…N. If no s qualifies, nothing is legal and the result has `ok = false`. With the real roster that never happens, because the free Chieftain fits under any cap. ∎

**Claim 3.** The walk returns a legal army that costs exactly best.

*Proof.*
1. The walk starts at a size n with L₂₄[n][best] > 0.
2. At state (i, n, s), with Lᵢ[n][s] > 0, there are two moves. "Stop" moves to i−1 and needs Lᵢ₋₁[n][s] > 0. "Take" records one more copy of i and moves to (i, n−1, s−w), and needs Lᵢ[n−1][s−w] > 0.
3. By the recurrence at least one move is valid. Each move keeps the invariant and makes i + n strictly smaller, so the walk ends in L₀. There n = 0 and s is the cost of at least one Chieftain, and the walk picks one of those.
4. The counts it recorded add up to best − cost(c₀), with at most N warriors. ∎

**Claim 4.** Every optimal army has exactly one walk, and different walks give different armies. A choice at a branch point, where both moves or several sizes or Chieftains are valid, therefore makes every optimal army reachable by some sequence of RNG picks. *Proof:* an army fixes n, the take and stop sequence for each preset (its counts), and c₀. At a branch, the two options lead to different counts for preset i, a different n, or a different Chieftain. ∎

**Reroll.** `reroll(previous)` uses seed + 1.
1. It replays the previous army's walk to count its branch points, B.
2. If B = 0, there is exactly one optimal army, `alternatives` is false, and the same army returns.
3. Otherwise it picks a random branch k < B, follows the previous army up to k, takes a different valid option at k, and continues at random.
4. By Claim 4 the result is a different optimal army.

So the reroll always changes the army when an alternative exists, it is deterministic for the same previous army, and it reaches every other optimal army that diverges at some branch, which is all of them.

**Cost.** The table holds 25 layers × 31 sizes × 601 steps at the maximum cap. One fill at the 3,000 cap takes about 44 ms on the development PC, and the whole sweep below takes about 5 s.

## What the verifier checks

`scripts/tools/verify_custom_battles.gd` (Forward+, isolated APPDATA, empty campaign slot). It loads the points and fill scripts at run time, after the autoloads.

**Points (B1).**
- Every legal item's cost in all six slots.
- The not-for-sale items.
- Class legality.
- The factor.
- The class costs.
- All 24 presets, including that each preset's cost equals its class cost plus its kit cost.
- T1–T3 kits identical to a copy of the pre-Job 19 upgrade literals.
- The Chieftain presets, the free basic Chieftain and the Chieftain upgrade pricing.
- Illegal kits.
- Army cost and its 30-warrior limit.
- The cap constants.

**Random fill (B2), brute force.** 220 random small problems: 0–5 presets of cost 1–12, 1–3 Chieftains of cost 0–6, at most 0–5 warriors, and caps 0–32. Exhaustive enumeration of every army gives the optimum and the number of optimal armies. The fill must:
- stay within the cap and the warrior limit
- equal the optimum
- report its own cost
- be deterministic per seed
- flag `alternatives` exactly when two or more optimal armies exist
- give a reroll that differs every time one does

An independent reference agrees with brute force on all 220. That reference is a one-dimensional min-warriors-per-spend DP that tries each Chieftain.

**Random fill (B2), sweep.** 31 caps from 0 to 3,000, including 1, 4, 29, 31, 599 and 601, times 2 seeds, with 30 and with 3 warriors a side: 110 fills. Each must:
- stay within the cap
- equal the reference optimum
- price to its spend through `BattlePoints.army_cost()`
- repeat for the same seed
- give a reroll that keeps the spend, takes seed + 1, repeats for the same army, and changes the army exactly when `alternatives` is set

**Session (B0), rendered.**
1. Write the Preferences file.
2. New Game → Awaken in the Valley, then F9 writes a real save.
3. Return to Title. Record the bytes and modification times of `user://christ_fallow_save.json` and `user://ui_preferences.cfg`, and the `user://` listing.
4. Battle 1 by keyboard: focus Load Game, press Down to reach Custom Battle, then Enter.
   - Check the state, the setup filled to 600 on both sides with different seeds, the banner, and that only the Chieftain is on the field.
   - API refusals: `save_game()` with and without a path, `load_game()`, `sleep_until_dawn()` with and without the autosave path, `can_sleep_now()` and `start_new_campaign()`. Nothing is written and the reason is posted.
   - Hotkeys: F9 and F10 are refused and the battle carries on.
   - Interact at a Campfire bedroll while exhausted: no sleep and no new day.
   - Mid-battle, the save and Preferences bytes are unchanged.
   - 900 frames at 23:57: no clock, no midnight, no raids or Peace Buffer, no ferals, scouts or beasts, no colonies, no festivals, no guide, no daily-report events, gains or reports, and no Chronicle entries.
   - The objective bar stays hidden through a HUD toggle.
   - The Pause menu shows Save and Load disabled.
5. Return to Title. The teardown must be clean, and the bytes unchanged.
6. Battle 2 by mouse click, then Return to Title.
   - The bytes, the modification times and the `user://` listing are unchanged.
7. Continue loads QA Untouched at its saved day, time and leader. Return to Title.
8. Battle 3, then Return to Title, then New Game. The fresh campaign's signature must equal the first one's: session, setup, morning clock, day, guide step and panel, Peace Buffer, fog, cache, suspension flags, pause and objective bar.
   - The clock and Peace Buffer run.
   - The Chronicle and daily report record.
   - `start_custom_battle()` refuses over the live campaign.
   - F9 saves again.

## Verification

All cases ran through `run-case.ps1` against this worktree with a 60,000-frame limit, one at a time. Each has zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines.

| Case | Suite | Exit | Pass marker |
|---|---|---|---|
| `j19-g-cb` | `verify_custom_battles` | 0 | `VERIFICATION PASSED (98 checks)` |
| `j19-cb-05` | `verify_custom_battles --out-dir=…\scratch\j19` (captures) | 0 | `VERIFICATION PASSED (98 checks)` |
| `j19-g-save` | `verify_campaign_save` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED (410 checks)` |
| `j19-g-ui` | `verify_campaign_ui` | 0 | `CAMPAIGN UI VERIFICATION PASSED` (177 PASS lines) |
| `j19-g-uil` | `verify_campaign_ui --large-ui` | 0 | `CAMPAIGN UI VERIFICATION PASSED` (177 PASS lines) |
| `j19-g-cave` | `verify_opening_cavern` | 0 | `OPENING CAVERN VERIFICATION PASSED (293 checks)` |
| `j19-g-tut` | `verify_opening_tutorial` | 0 | `OPENING TUTORIAL VERIFICATION PASSED` (101 PASS lines), first run |
| `j19-g-prompts` | `verify_world_prompts` | 0 | `WORLD PROMPTS VERIFICATION PASSED (63 checks)` |
| `j19-g-tribe` | `verify_living_tribe` | 0 | `ALL 157 LIVING TRIBE CHECKS PASSED` |
| `j19-g-long` | `verify_long_campaign` | 0 | `ALL 23 LONG CAMPAIGN SOAK CHECKS PASSED` |
| `j19-g-equip` | `verify_equipment_system` (shared tier kits) | 0 | `EQUIPMENT SYSTEM VERIFICATION PASSED (332 checks)` |
| `j19-g-fest` | `verify_seasonal_festivals` (daily report and Chronicle flags) | 0 | `SEASONAL FESTIVALS VERIFICATION PASSED (100 checks)` |
| `j19-g-world` | `verify_world_systems` (FactionController guard) | 0 | `O7 WORLD SYSTEMS VERIFICATION PASSED (277 checks)` |

No existing verifier needed changing. Earlier `verify_custom_battles` runs (`j19-cb-01` to `-04`) found:
- a typed-inference parse error in the verifier
- a fill bug, where a Chieftain-only army was treated as "no previous army" so the reroll couldn't steer away from it, now fixed with a null sentinel
- a too-tight Continue time comparison
- the campaign objective bar still showing in the battle, now hidden

The exit lines carry only the known baseline noise: the `Parameter "material" is null` lines and the exit-time leak lines.

## Captures

Written by `verify_custom_battles --out-dir=…\scratch\j19` and kept out of Git:

- `scratch/j19/01-title-custom-battle.png`: the title with Custom Battle between Load Game and Settings.
- `scratch/j19/02-placeholder-battle.png`: the placeholder field at 12:00. It shows the Chieftain, the ledger card with both armies ("Spent 600 of 600 · 0 left") and no campaign objective bar.
- `scratch/j19/03-battle-pause.png`: the battle's Pause menu with Save Campaign and Load Campaign disabled.

## Left for Job 20

- **The builder UI (B3):** manual picks per preset and the Chieftain tier, random fill and reroll buttons with the spend and remainder (`BattleFill.summary()`), the CPU side as manual or random, and a cap field clamped by `BattlePoints.clamp_cap()`.
- **Spawning the armies:**
  - Each preset's class, level, rank and kit go to `FactionController.spawn_colonist()`.
  - The CPU Chieftain spawns on faction 1.
  - Two formations.
  - The AI uses the battle-30 pattern.
  - CPU vs CPU uses `set_arena_spectate`.
  - The setup already carries both armies in `GameState.custom_battle["player"]` and `["cpu"]`.
- **Battle-only state:** the placeholder still shows campaign HUD parts that mean little in a battle, such as stockpile counts, the Colony, Faith and Diplomacy buttons, and the Build button. Job 20 should give the battle its own HUD state. Build mode is not blocked on the field (not exercised here); anything placed would be dropped at Return to Title with the rest of the scene, but Job 20 should block it.

## Departures and open items

- **Placeholder field.** It reuses the campaign scene and the HUD, so the hotkeys run through the real refusal paths. The armies are random-filled and shown but not spawned, because that is B4.
- **Brute T0 and T1.** T0 uses the Brute's default War Club, while the existing T1 upgrade kit uses the cheaper Wooden Club. The presets follow the upgrade kits as they are; changing them was out of scope.
- **Wooden Club.** It is legal for any warrior, because it has no `warrior_class`. This is what lets the Brute's T1 kit pass.
- **Rival-only weapons.** `DEEP_SHIV` and others without recipes are not in the points model.
- **Shared tier kit.** `can_upgrade_tribesman_gear()` now calls `BattlePoints.tier_kit()`. `verify_equipment_system` and `verify_campaign_save`, which exercise the upgrade, pass.
- **Not verified here:** real combat in a battle (no armies yet), and a controller or gamepad route to the title button. The title has no gamepad navigation beyond the keyboard focus path.
