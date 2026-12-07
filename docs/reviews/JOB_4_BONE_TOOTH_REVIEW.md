# Job 4 owner review — Bone-Tooth and his loot

Phase 3 is built and ready for **Owner playtest B**, the boss fight. Bone-Tooth replaces the Room 5 stand-in: he's a feral exile on the shared human rig, with a Stone Spear and Wood Shield. Your judgement of how his attacks read, how fair the fight feels, and how the defeat, gate and loot flow is needed before Phase 4 adds the captive. [Phase 3 as built](../design/OPENING_CAVERN_DESIGN.md#phase-3-as-built)

## Start and play

Run the project, choose **Start → New Game**, then the default **Awaken at the Waking Hollow**, and follow the card through Rooms 1–4 to the Den Approach. The valley clock stays held until you leave the cave. [Opening design](../design/OPENING_CAVERN_DESIGN.md#2-the-opening) · [Controls](../../README.md#controls)

Default controls are WASD to move, left mouse to attack, hold X to guard, Space to dash, E to interact and Z to change view. The card's action button does the same as E. Bindings can be changed in Settings, and the prompts follow them. [Controls](../../README.md#controls) · [Preferences](../../scripts/ui/preferences.gd)

1. **The threshold.** Entering the den area sets the checkpoint at the den threshold, and the log says so. Bone-Tooth waits by his fires. Step into the den, or press E or the card's **Challenge Bone-Tooth** at the threshold. [Phase 3 details](../design/OPENING_CAVERN_DESIGN.md#phase-3-as-built)
2. **Spear thrust.** He plants and draws the spear back to his shoulder ("Spear thrust!"), then thrusts slowly. Hold X to guard it (about a third of its 12 damage lands), or raise X just as it strikes to parry: he reels for 1.6 s. Strike him while he recovers.
3. **Shield bash.** After two thrusts he crouches behind his shield ("Shield bash!") and lunges. A held guard breaks: you stagger and lose stamina. Instead, turn aside and dash with Space (the dash goes the way you face), or step out of his line, and he stumbles into a long recovery.
4. **His guard.** He raises his shield against swings he can see coming, so strike during his recoveries rather than into his face.
5. **Stagger.** Below about a third of his health he staggers for 2.6 s ("STAGGERED!"). Afterwards he alternates thrust and bash with shorter gaps.
6. **Retry.** A blow that would fell you wakes you at the threshold instead, with Bone-Tooth back at full health. Pause → **Return to Last Checkpoint** does the same.
7. **Defeat.** When he is downed he kneels ("SUBDUED!"), the tribe reaches Level 2 with the level-up toast, and the bone gate opens. He then flees through a crack in the east wall. His bundle waits by the south fire: E or **Take Bone-Tooth's bundle** gives 5 Food and a hide. At the open gate, **Go through the bone gate** steps you toward the Captive Pen.

Try the fight in both views. F9 saves and F10 loads with default bindings. The normal campaign uses a single save path, so try saves on a throwaway campaign. With `--capture-review` the verifier also writes three playtest saves: at the den, after his defeat, and after the loot. [Verifier](../../scripts/tools/verify_opening_cavern.gd)

## Acceptance and feedback

Please decide whether the fight is readable and fair enough to proceed to Phase 4. Note the view and the beat for any issue, and share feedback on these points. [Opening design](../design/OPENING_CAVERN_DESIGN.md#4-the-alpha-bone-tooth)

- Are the thrust tell (spear drawn back) and the bash tell (crouch behind the shield) easy to tell apart and early enough to react to?
- Do guard, parry, guard break and dodge each feel distinct, and is the punish window long enough?
- Is the tuning right? He has 160 HP; the thrust does 12 with a 0.6 s tell, and the bash does 8 (3 through a broken guard) with a 0.75 s tell.
- Do the retry, the defeat beat, the flee, the gate and the bundle read clearly?

## What the evidence covers

The Job 4 commit on `overhaul`, the first after `16dc8db`, contains Phase 3. Every case below ran through `run-case.ps1` with `-QuitFrames 60000`, one Vulkan process at a time. Each exited 0 with its pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines. [Verifier](../../scripts/tools/verify_opening_cavern.gd) · Reference console: `%TEMP%\cfo10w30\j4g-opening_cavern\console.log`

| Case | Result |
|---|---|
| `j4g-opening_cavern` | 188 checks |
| `j4g-cap-opening_cavern` (`--capture-review`) | 215 checks, with captures and saves in scratch |
| `j4g-chieftain_combat` | 73 checks |
| `j4g-tactical_combat` | 34 checks |
| `j4g-downed_combat` | 30 checks |
| `j4g-first_person_pov` | 175 PASS lines |
| `j4g-cave_expedition` | 161 checks |
| `j4g-cave_threshold` | 194 checks |
| `j4g-shrine_encounter` | 45 checks |
| `j4g-cave_persistence` | 43 checks |
| `j4g-campaign_save` | 388 checks |
| `j4g-campaign_ui` | 153 PASS lines |
| `j4g-large-campaign_ui` (`--large-ui`) | 153 PASS lines |

The opening verifier covers these beats:
- the threshold checkpoint, the Challenge button and the Interact key
- the pillars against rock rays, his sight and knockback
- a guarded thrust with hit-stop and its punish, and his shield against a seen swing
- a first-person parry, a guard-breaking bash and a first-person dash that makes the bash whiff
- the stagger, and both kinds of retry
- his defeat, flee and unload with no corpse, Food or XP, and Level 2 with one toast
- the gate, and the bundle by button and by key, once each
- F9, warm F10 and cold Continue before his defeat, before the loot and after it, with exactly one or zero Bone-Tooth and no duplicate loot or level
- an older v5 block without `loot_taken`

The capture run wrote matched first- and third-person frames of the den (`06-bone-tooth-den`), the stagger (`06b-bone-tooth-staggered`) and the bundle (`06c-bone-tooth-bundle`). It also wrote the playtest saves `03-bone-tooth-den`, `04-bone-tooth-defeated` and `05-bone-tooth-looted`. They're in the run's `--out-dir`, not the repository.

Bone-Tooth is placeholder-dressed: the rig, a regional pelt kit and his gear. The art and dressing pass is Phase 5. The captive is still the Phase 1 stand-in: dialogue, voice, hiring, the command tutorial and the guide rework belong to Phase 4 (Job 7). Skip still grants the spear, shield, Level 2 and the follower, but not his bundle. [Delivery phases](../design/OPENING_CAVERN_DESIGN.md#delivery-phases)
