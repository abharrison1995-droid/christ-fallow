# Job 29 · Faith deferral (P8), reversible

Faith is out of the active solo game behind one switch. With `GameData.FAITH_ENABLED` off, the game has no Faith counter, drawer, hotkey, bonuses or Faith gates. Saves still load and write the `faith` resource, `patron_god` and `tenets` unchanged. Turn the switch on, or pass `--faith-enabled`, and Faith comes back as it was. Nothing was deleted, and rival AI religion was not touched. Spec: [SOLO_V1_ROADMAP.md](../SOLO_V1_ROADMAP.md#job-29-p8-faith-deferral-reversible). Run on 13 Dec 2026, on top of `536fe47`.

## The switch

- `scripts/core/game_data.gd` adds `static var FAITH_ENABLED := false`. It is a static var, so preloaded copies (`const Data = preload(...)`) and the autoload share one value, and a fixture can flip it at runtime. `_init()` sets it to true when `--faith-enabled` is among the user args.
- The helpers route every caller:
  - `patron_of(faction)` returns `PatronGod.NONE` while Faith is off.
  - `tenets_of(faction)` returns `[]` while Faith is off.
  - `active_resource_keys()` is `ALL_RESOURCE_KEYS` without `"faith"`.
  - `without_deferred_costs(costs)` drops a `faith` cost.
  - `craft_group_label()` gives "Craft & ritual" instead of "Craft & faith".
  - `building_desc(key)` gives the Sacred Totem a description without Faith.
- **Engineering note:** scripts that compile before the autoloads register can't use `GameData.<static member>`. That covers core helpers that verifiers preload and the `verify_*.gd` scripts themselves. Constants and enums are fine. The first gate run failed 9 of 23 cases on this ("Identifier not found: GameData"). Every edited caller now reaches the switch and helpers through `const Data = preload("res://scripts/core/game_data.gd")`.

## What changes while Faith is off

| Area | Behaviour with the switch off | Files |
|---|---|---|
| Faith income | `GameState.add_resource()` ignores `faith` in both directions, so festivals, blessings, Shaman prayer, the totem, arena rewards and raids can't change the stored value. | `game_state.gd` |
| Patron gods | Each patron effect sees `NONE`: Krag-Ul wall HP and the Ancestral Stone discount, Sol-Kar daylight speed and javelin damage, Valk-Tor knockback and javelin damage, Gaia-Mar, and colony and wildlife patron effects. `select_player_patron()` refuses. | `colony_member.gd`, `colony_simulation.gd`, `building_entity.gd`, `human_unit.gd`, `player_controller.gd`, `unit_ai_routines.gd`, `unit_combat_ai.gd`, `wildlife_entity.gd`, `blessing_effects.gd`, `build_drawer.gd` |
| Tenets | `has_tenet()` reads `tenets_of()`, so Peaceful Offering, Kinship and the rest apply nothing. `set_player_tenet()` refuses. | `game_state.gd`, `diplomacy_conquest_rules.gd` |
| Diplomacy | Shared god, rival god, tenets and Peaceful Offering add no opinion. The rival card shows no God or Tenets lines, and Preach is hidden; `preach_religion()` returns early. | `diplomacy_conquest_rules.gd`, `diplomacy_drawer.gd`, `combat_command_system.gd` |
| Consecration | `consecration_reason()` checks only Tribe Level ("Requires Tribe Level %d."). Festivals and ceremonies run without Faith. | `festival_system.gd` |
| Captive enlightenment | Still needs the Sacred Totem, with no Faith cost; the message and colony label no longer mention Faith. | `combat_command_system.gd`, `colony_drawer.gd` |
| Raid parley | Rivals don't demand Faith as tribute. | `raid_parley_rules.gd` |
| HUD | No Faith resource chip and no Faith entry in the resource popover. The rail has no Faith link. The Patron objective step is skipped. R does nothing, and `toggle_drawer("RELIGION")` refuses. | `hud_panels.gd`, `hud_controller.gd` |
| Drawers and menus | The Tab Command drawer has no Faith entry. The Build group is "Craft & ritual", with the new Sacred Totem text. The Settings keybind list has no Faith drawer row. The economy overlay and arena rewards leave Faith out. | `command_drawer.gd`, `build_drawer.gd`, `awakening_guide.gd`, `preferences.gd`, `settings_screen.gd`, `campaign_overlays.gd`, `colony_drawer_arena.gd` |

**Kept on purpose:**

- Healing and the Shaman Shack. Shaman prayer still gives morale and its animation.
- Captive recovery, decorative totems, and festivals that don't need Faith.
- The Q blessing, which falls back to "Leader's Rally" with a neutral patron.
- The starting `faith` values, every save key, the daily report's tracked list, and `faith_drawer.gd` itself.

## Verifier changes

Each verifier that asserted Faith now branches on the switch, so the same suite proves both states.

- `verify_campaign_save`:
  - New `_check_faith_deferral()` fixture. With Faith off and a stored Faith 42 / Krag-Ul / two tenets, it checks:
    - Patrons and tenets apply nothing.
    - `add_resource` leaves Faith at 42.
    - Patron and tenet choices are refused.
    - There is no Ancestral Stone discount, enlightenment drops its Faith cost, and walls keep base HP.
    - God, tenets and offering add no opinion.
    - None of 40 Zealot parley offers asks for Faith.
    - All three stored fields survive save and load.
  - The patron-maths fixture (`_check_leader_damage`) turns the switch on for itself and restores it afterwards.
  - The opinion breakdown, Ancestral Stone, prayer and Krag-Ul sections each branch on the switch.
- `verify_campaign_ui`: the R drawer block asserts there is no drawer, link, chip, popover entry or Command entry, and captures `08-no-faith`. Earth-Root diplomacy asserts no religious terms and a hidden Preach.
- `verify_seasonal_festivals`: consecration tooltip, hearth blessing and harvest Faith.
- `verify_settlement_assets`: the totem Faith bonus.
- `verify_equipment_system`: Valk-Tor full push.
- `verify_first_person_pov`: KEY_R.
- `verify_combat_wounds`: its blessing fixture turns the switch on for itself.

These suites were not edited. Their Faith lines still hold in both states: `verify_colony_upkeep`, `verify_perks_leveling`, `verify_world_economy`, `verify_custom_battles`, `verify_living_tribe`, `verify_skinned_lineages`, `verify_arena_trials`, `verify_raid_types` and `verify_opening_tutorial`.

## Verification

Each case ran through `%TEMP%\cfo10w30\run-case.ps1` with `-QuitFrames 60000`, on Forward+ Vulkan 1.3.260 (AMD Radeon integrated, driver 31.0.21927.6001), at 1600×900. Every case got fresh application data. The pass rule is exit `0`, the suite's pass marker, and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` lines. No `godot.log` had `error -10` lines. The stderr noise was the usual `Parameter "material" is null` lines and at most one `shader_rd.cpp:474` line.

Final runs on the Job 29 tree (cases `j29b-*`, `j29c-*`, `j29d-*`):

| Suite | Faith off (default) | `--faith-enabled` |
|---|---|---|
| `verify_campaign_save` | **PASSED (416 checks)** | **PASSED (411 checks)** |
| `verify_campaign_ui` | **PASSED**, 175 checks | **PASSED**, 177 checks |
| `verify_campaign_ui --large-ui` | **PASSED**, 175 checks | — |
| `verify_seasonal_festivals` | **PASSED (100 checks)** | **PASSED (100 checks)** |
| `verify_perks_leveling` | **PASSED**, 113 checks | — |
| `verify_colony_upkeep` | 26 passed, 3 failed: **same as clean baseline** | — |
| `verify_world_economy` | **PASSED**, 57 checks | — |
| `verify_living_tribe` | **ALL 157 CHECKS PASSED** | — |
| `verify_custom_battles` | **PASSED (175 checks)** | — |
| `verify_settlement_assets --batch=warband` | **PASSED** | **PASSED** |
| `verify_equipment_system` | 329 passed, 3 failed: **same as clean baseline** | 329 passed, 3 failed: same |
| `verify_combat_wounds` | **PASSED (32 checks)** | **PASSED (32 checks)** |
| `verify_first_person_pov` | **PASSED**, 178 checks | — |
| `verify_skinned_lineages` | **PASSED** | — |
| `verify_raid_types` | **PASSED (77 checks)** | — |
| `verify_arena_trials` | **PASSED (137 checks)** | — |
| `verify_opening_tutorial` | **PASSED**, 101 checks | — |

Clean baseline runs of `verify_colony_upkeep`, `verify_equipment_system` and `verify_settlement_assets --batch=warband` used the pre-deferral worktree `%TEMP%\cf-j28-3edb190` at `3edb190`. Since `536fe47` only changed docs, `3edb190` has the same game code.

- **`verify_colony_upkeep`** fails three checks on both trees and stops without its pass marker:
  - "Housing alone leaves an unarmed Forager at work"
  - "Creating a Spearman consumes one stockpiled spear"
  - "H mobilises a Shaman with a work kit and no stockpile withdrawal"

  None of them involve Faith. They are now listed in [VERIFICATION.md](../VERIFICATION.md#known-baseline-exceptions).
- **`verify_equipment_system`** fails its three documented stagger checks (329/332) on both trees, in both switch states.
- **One flake.** One Faith-off equipment run (`j29b-equip`) also failed three knockback pushes, with the defender pushed 0 m/s. The rerun (`j29c-equip`) matched the baseline, and none of those code paths read the switch.

### Pilot: a pre-deferral save through a festival day

The scratch script `scratch/j29/pilot_faith_save.gd` ran in two steps.

1. **Write, on the clean `3edb190` worktree** (`j29-pilot-write`): it starts a Crown Ridges campaign with a Campfire, a Sacred Totem and two colonists, sets Faith 42, picks Sol-Kar, takes Peaceful Offering and Kinship, and saves on Day 3 at 21:00.
2. **Replay, on the Job 29 tree** (`j29c-pilot`, **PILOT PASSED, 14 checks**):
   - The save loads with Faith 42, Sol-Kar and both tenets intact, and none of them has an effect.
   - The HUD has no Faith chip or drawer link.
   - Sleeping to dawn opens Gathering of the Bones. After the Morning Report closes, Begin Ceremony starts the cutscene, and Esc finishes it. The ceremony completes and Faith stays at 42.
   - The campaign re-saves with the `faith` key, `patron_god` and both tenets still written, and the re-save loads unchanged.

An earlier replay pressed Begin Ceremony while the Morning Report still paused the game. That was a problem in the pilot script, which now closes the report the same way `verify_seasonal_festivals` does.

### Captures

Kept in `scratch/j29/captures/` (not committed):

- `05-opening-hud.png` and `01-loaded-hud.png`: six resource chips (food, wood, stone, flint, hide, bone) with no Faith.
- `08-no-faith.png`: the Tribal Command drawer shows Build B, Colony C, Perks K and Diplomacy V, with no Faith R.
- `09-diplomacy.png`: the rival card has no God or Tenets line and no Preach.
- `02-morning-report.png`, `03-festival-ceremony.png` and `04-after-ceremony.png`: the festival day from the pre-deferral save.

## Turning Faith back on

Set `static var FAITH_ENABLED := true` in `game_data.gd`, or launch with `--faith-enabled`. The `--faith-enabled` runs above show that the drawer, R hotkey, chip, patron and tenet effects, Faith income and costs, and the consecration Faith gate all come back, and that both saves and the restored maths pass.

## Left for the owner

- The objective line still points at building a Sacred Totem, which now only marks the sacred ground and unlocks enlightenment. The Settings keybind label "Cast Patron Blessing" and the perk name "Patron Blessing" are unchanged, because the Q blessing still works as Leader's Rally. Session 12 in [PLAYTESTS.md](../PLAYTESTS.md) asks whether these labels read right without Faith.
