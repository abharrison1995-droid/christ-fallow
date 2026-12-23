# Q3C · Combat Test Sandbox

## Play and scope

Choose Start → Custom Battle → Combat Test Sandbox. Back or Esc returns to the army editor with the previous selections intact. Start practice opens an isolated Grand Arena. Win or lose to rematch, edit the chosen fighters or leave for the title. A campaign save is unnecessary.

Alternatively, interact with the Arena Master on foot and click Combat Test Sandbox or press 4. Pick a weapon, off-hand, helmet, chest armour, leggings and footwear. Start on foot or borrow a boar, deer, triceratops or mammoth. Flying mounts are available as opponents only. Add up to three opponents in total. Each can be a level 1–10 human with a separate loadout or one of eleven creatures. The human weapon determines the combat class and combat ranks increase every two levels. The player retains their own level. The existing weapon rules govern two-handed grips. Fists remain available.

## Runtime and save boundaries

The builder validates each slot against the existing battle gear catalogue, including two-hand restrictions. CustomBattleSession launches a single Chieftain in the Grand Arena. ArenaRules uses the same encounter logic for either route. The existing movement and physical weapon simulation drive held hand motion, follow-through and impact speed. Removing a sparring partner at knockout prevents further attacks during a mixed bout.

Practice borrows gear, restores the Chieftain’s combat stats and equipment, and removes temporary opponents and the borrowed mount. No arena rewards, ladder changes or new save fields are involved. The campaign keeps simulating while practising. Save, load, sleep and equipment exchange for the practising Chieftain are blocked until teardown. In a live campaign the Arena drawer can forfeit the bout. Results and rematches use the title session only.

## Linux verification

The review folder is `~/Desktop/cf-lab-59175f992d/q3c-sandbox/`. Its gallery uses original Godot captures. Each command uses a unique ID and isolated application data under the shared GPU lock.

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
W="$HOME/Desktop/christ-fallow-wt/q3c-sandbox"
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -Id q3c-$(date +%s%N) -Project '$W' -QuitFrames 60000 -Script res://scripts/tools/verify_q3c.gd"
```

Repeat with `-CaseArgs @('--large-ui')`. The verifier creates a real campaign save, enters through E and the Arena Master by number and click, checks a mounted loan and forfeit, and compares the stockpile and save bytes. It enters through Custom Battle, exercises Back, tests a mixed lineup and the hunting bow’s two-hand constraint, then checks victory, rematch, knockout, title teardown and Continue. It uses damage calls to test bout transitions. Physical contact is covered separately in the Grand Arena and K1j suites. The setup catalogue is validated for every opponent type. The verifier does not play every possible loadout combination.

## Retiring the small arena

The Grand Arena is the only buildable arena. The old model, generated fallback, brazier effects, interaction prompt and tier selection drawer are retired. The map and radar identify the Grand Arena. The scripted tier encounters used by combat verifiers run inside the same rotated shell as the Gauntlet, with locked gates and a 15 m movement limit for combatants, tactical positioning and boss attacks. Fighters return to their entry positions. The production entrance remains the Arena Master.

The old plot was 11.6 m across. Expanding it in place to 43 m could cover homes and roads. After validating a v5 save, the loader removes old plots from live and distant building lists and credits each paid building or blueprint to its faction (24 wood, 20 stone, 8 bone, 2 heartwood). Ruins and destroyed buildings give no credit. The next save has no old plot to refund again. No automatic relocation or new save fields.

`python3 tools/assets/verify_settlement_triangles.py --building assets/models/buildings/grand_arena_stages.glb` passed at 1,269 intact, 1,233 damaged, 1,042 critical and 760 rubble.

## Realtime measurements

Linux Forward+ on the RTX 3060 Ti, 180 samples per scenario. Use the runner above with `-Realtime -Script res://scripts/tools/benchmark_campaign_frames.gd` and either `-CaseArgs @('--scenario=custom-1500')` or `-CaseArgs @('--scenario=chieftain-melee','--k1j')`. All times in ms.

| Scenario | Revision | Median | p95 | p99 | Maximum | Over 16.7 |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Custom 1500 | Q3B | 4.207 | 11.486 | 14.800 | 15.262 | 0 |
| Custom 1500 | Q3C | 4.522 | 11.128 | 16.653 | 18.347 | 1 |
| First-person melee | Q3B | 5.141 | 11.956 | 23.931 | 55.409 | 3 |
| First-person melee | Q3C | 6.214 | 12.266 | 23.988 | 53.886 | 3 |

Both medians rose in this comparison. One run per revision cannot distinguish a sustained change from run-to-run variation. The melee run confirmed first person, K1j and a damaging hit.

## Gate results

All accepted runs exited 0 with an explicit pass or benchmark marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in either log. Use the runner above with each corresponding `verify_<name>.gd`. The lab retains commands, exit codes and both logs under `logs/`. Later runs used an isolated RAM-backed `-QaRoot` with the same shared GPU lock. All results are Linux only.

| Area | Passed |
| --- | --- |
| Sandbox | q3c at 100% and 110%, 89 checks each including legacy refunds and invalid position rejection |
| Arena | q3b 86, arena_trials 129, boss_mechanics 63, warband_rally 50, glb_assets --require-gameplay-rig 736 |
| Combat | custom_battles 182, physical_combat --k1j-only 26 |
| Campaign | campaign_save 423, campaign_ui at both scales, world_prompts 63 |
| Opening | opening_cavern 293, opening_tutorial through role, physical punch, throw, Follow, rewards and Skip |
| Broader regression | equipment_system 473, living_world 45, living_tribe 155, living_valley 31, living_wilderness 56, seasonal_festivals 100, long_campaign 23 |

The broader regression runs began before the small arena was retired. The arena, sandbox, UI, save, physical and Custom Battle gates above ran with the Grand Arena changes. The world prompts run logged one ObjectDB instance at exit. This warning also occurred on Q3B.

The original cave test failed the dodge check on clean Q3B. The cave and boss fixtures now use the configured roll binding. The opening tutorial selects the club recipe in the Weapon Bench, enters first person and drives a held right-hand cross through physics ticks. The dusk save test waits for the schedule change before handing over three stones and checks the cargo before saving. The Grand Arena exhibition checks actual damage within four seconds, allowing time to close 12 m. First damage arrived on tick 67. The remote drawer test verifies the disabled Master button and gate directions. The previous small-arena setup and brazier checks have been replaced by Grand Arena placement, dialogue, shell and gate checks.
