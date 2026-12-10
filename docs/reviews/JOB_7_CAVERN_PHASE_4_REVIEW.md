# Job 7 review: Waking Hollow Phase 4

**Date:** 9 Dec 2026 · **Base:** `455c9f9` on `overhaul` · **State:** implemented, uncommitted, awaiting the owner's word · **Spec:** [OPENING_CAVERN_DESIGN.md](../design/OPENING_CAVERN_DESIGN.md) §5–§7

## What was built

- **The captive (`scripts/systems/opening_cavern_captive.gd`, new, stateless).**
  - Bone-Tooth's captive is **Brok**: a real `HumanUnit` on the shared rig (Crag-born, bone-toggle kit, unarmed), tied to a new stake in the Captive Pen. He replaces the Phase 1 stand-in marker.
  - He is a child of the cavern interior with faction -1 and no collision, and he is kept out of the spatial index. No valley unit query ever sees him, and he is never written as a valley unit.
  - `HumanUnit` hands his frames to the cavern through the `opening_captive` meta, the same pattern as Bone-Tooth's `opening_boss`. He turns to face the Chieftain when the Chieftain is within 9 m.
- **The dialogue (`scripts/ui/dialogue_box.gd`, new; hosted by `campaign_overlays.gd` and `hud_controller.gd`).**
  - Talk to the captive by the card's **Talk to the captive** button, or by Interact beside him. His label reads "Brok, a captive · [E] talk" with the live key.
  - The box shows his portrait, his name and his line: "Christ chap, you've caught me in a bit of a predicament." It blocks world input while open, and the valley clock is already held.
  - **The voiced beat:**
    - The Chieftain speaks first in the chosen voice (A, B or C) through `ChieftainProfile.chieftain_speaks()`.
    - Brok answers after the 0.5 s `ChieftainProfile.reply()` beat.
    - A Chieftain with no chosen voice stays quiet, and Brok answers at once.
  - **Replies:**
    - **Join me (3 Food):** choose it with `1`, or click it. It is disabled, with the reason shown under it, until it can be paid. The reason names Bone-Tooth's bundle until the bundle is taken, then "You hold N".
    - **Leave them for the velociraptors:** choose it with `2`, Esc or a click. Esc picks this reply and never opens the pause menu.
- **Hiring.**
  - Join me spends 3 Food. Brok joins Faction 0 as a **warrior**, on the spot where he was tied, and the stake is left bare.
  - The card ticks "Take in a tribesman", and the Chronicle records the hire.
  - Before the exit, Brok's frames still come from the cavern (the `opening_follower` meta):
    - On **Follow** or **Charge**, he walks at heel. Behind a corner he follows a breadcrumb trail, and he snaps behind the Chieftain after a stall or a 24 m gap.
    - Every other order makes him stand facing the Chieftain.
  - On the climb out, or on Skip, he steps outside beside the Chieftain on Follow, and the meta is removed. From then on he is an ordinary colonist. No second follower is spawned.
- **Refusing.** Refusing leaves Brok bound, and the card says he can be asked again. Climbing out without him seals the cave as before. The Chronicle and the log note that he was left, and the guide's follower step reads "Win your first follower".
- **Command tutorial** (in the objective card, after the hire):
  1. **Follow:** the card names his inspection by click, then the live keys (`[G] then [1]`, or `[F1]` under `--combat-layout-a`) and the order strip's Follow button.
  2. **Hold Position:** the live keys (`[G] then [2]` or `[F2]`) and the Hold button, then walk away to see it.
  3. **Done:** `GameState.tutorial_ordered` is set. The log then describes Charge, Retreat and Guard Base with their live keys, points to `[C]` Colony for roles, and ends with the §6 note on wary ferals.

  Orders arrive through `GameState.note_awakening_order()`, which both the strip and the layout A F-keys already call. If the lesson is unfinished at the exit, the card keeps showing it outside.
- **Level 2.** No change was needed. Bone-Tooth's one-time milestone already grants Level 2, and Skip grants it too.
- **Guide rework (`awakening_guide.gd`, `hud_panels.gd`).** These changes apply on the Waking Hollow route only. The valley route is unchanged.
  - Steps 1–3 have their own logs. Step 3's log names the Weapon Bench as the next build, for arming future followers.
  - Step 4's goal becomes 2 recruits ("Win a second follower") when Brok was hired, or 1 ("Win your first follower") when he was left. Its hint explains Food offerings and subduing. The HUD progress line shows the count against the goal.
  - `tutorial_step` keeps its numbering.
- **Saves.** The optional v5 `opening_cavern` block adds three keys. Each is validated in `CampaignSave._unpack_opening_cavern`, and a missing key reads as its default:

  | Key | Accepts | Falls back to |
  | --- | --- | --- |
  | `captive_unit_id` | a whole number, 0 to 2³¹−1, as an int or an integral float | 0 |
  | `refused` | a bool | false |
  | `command_tutorial` | 0 to 3 | 0 |

  - Restore keeps the id only when the tribesman was taken, and the refusal only when he was not.
  - An older block with a taken tribesman reads the lesson as done.
  - A follower saved inside the cave is placed at the mouth by the world restore. The cavern then moves him back to the Chieftain's heel and returns his frames to the cave.
- **Skip.** Skip still grants the spear, shield, Level 2 and the follower (now Brok, a warrior outside), but not the bundle. It marks the command tutorial done. A skip after the hire moves the existing Brok out instead of spawning a second follower.

## Interaction routes

- Interact still enters through `player_interaction.gd`, which calls the active interior's `interact()`. Its "captive" target opens the dialogue. `player_controller.gd` is untouched.
- The dialogue's keys are handled in the HUD's captured-input branch, before the Esc dismiss.
- A small fix to `ChieftainProfile.reply()`: the beat's timer now holds the speaker's instance id instead of the node. Before, an unload during the beat (a load from the pen) logged "Lambda capture at index 0 was freed".

## Decisions and deviations

- **Food gate.** No separate stash of food was added. Join me needs the bundle taken (`loot_taken`) and 3 Food in stock, so the starting 35 Food cannot buy Brok before Bone-Tooth's bundle is taken.
- **No new voice clip.** This job had no way to record or generate a new OGG read. Brok answers from the shared `voice_interact` cue at his own pitch, and the line stays on screen. The §5 clip is an **asset gap for Phase 5**.
- **Tutorial completion.** The card completes when the Follow and Hold orders are issued. The 8 m heel walk and the walk-away are checked by the verifier, but not required of the player. Charge, Retreat, Guard Base and Roles are described in the closing log, not taught as card steps.
- **Brok is a warrior,** because squad orders reach only warriors (`_command_class`).

## Verification

Every case ran through `%TEMP%\cfo10w30\run-case.ps1` with `-QuitFrames 60000`, one Vulkan process at a time.

### `verify_opening_cavern.gd`: 251 checks (188 before this job)

**Loads in every room.** Each load runs F9, a warm F10 and a cold Continue, and is checked against the saved spot and that room's state:

- the Waking Hollow, after the gathers
- the Whelp Nook, after the whelp
- the Fallen Hunter, after the gear and the target
- Bone-Tooth's Den: before his defeat, before the loot and after it (existing)
- the Captive Pen:
  - before talking
  - after a refusal (warm only)
  - mid-lesson
  - after the lesson (warm only)
- the Exit Slope, with Brok at heel

**Dialogue:**

- **Card button:**
  - Opened by the card's button with the bundle untaken and voice B: the log records "chieftain:B" then "captive:0.50".
  - Join me is disabled with the bundle reason, and `1` is ignored.
  - Esc refuses without opening the pause menu.
- **Interact key:**
  - Opened by the Interact key with 1 Food: the reason reads "You hold 1", and a silent Chieftain gets an immediate answer.
  - A click on Leave closes the dialogue.
- **The hire:** Interact, then `1`, spends 3 Food and makes Brok a warrior with a matching id. The bound captive is gone, the stake is bare, the card ticks, the hint shows `[G] then [1]`, and the Chronicle has the entry.

**Command tutorial:**

- **Follow** by `[G]` and the strip's Follow button: the card moves on to Hold, and Brok stays within 3.6 m across an 8 m walk.
- **Hold** by `[G]` then `2`: the lesson completes with `tutorial_ordered` and the note. Brok stays within 0.3 m while the Chieftain walks away.
- **Follow** by `[G]` then `1` before the climb.

**Exit and Skip:**

- At the exit, Brok climbs at heel. Outside he stands beside the Chieftain on Follow, with no meta and no extra unit. This holds after a cold Continue.
- The guide asks for a second follower.
- Skip's follower is Brok, a warrior outside, with the order flag set.

**Save rules:** legacy defaults, valid keys including a float id, and malformed keys (a negative or fractional id, a string bool, an out-of-range or string step).

**Not exercised:** the layout A F-key route (`--combat-layout-a`). It goes through the same `note_awakening_order()` as the strip, and the hint's `[F1]`/`[F2]` text comes from `HUDDrawers.TACTICAL_ORDER_SPECS`.

### Gate suites

Each run exited 0 with its pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines. The only `ERROR:` lines in `stderr.log` were the same exit-time leak reports every earlier run of these suites has shown.

| Case | Result |
| --- | --- |
| `j7-oc-2` opening_cavern | 251 checks passed |
| `j7g1-*` campaign_save | 400 checks passed |
| opening_tutorial, first_person_pov | passed |
| cave_expedition, cave_threshold | 161 and 194 checks passed |
| shrine_encounter, cave_persistence | 45 and 43 checks passed |
| chieftain_combat | `j7g1` failed 2 of 73 (the out-of-reach thrust's stamina, and the first-person spear's draw-back timing). `j7g2`, re-run unchanged, passed 73. Job 7 touches no combat code, so this is recorded as a timing flake. |

**Job 7a post-Job 7 re-check.** This is the full gate from [REFACTOR.md](../REFACTOR.md#v1-refactor-before-wild-bands), together with the suites above:

| Case | Result |
| --- | --- |
| `j7a1-*` player_gathering | 88 checks passed |
| solid_props | 51 checks passed |
| standing_gate | passed |
| downed_combat | 30 checks passed |
| campaign_ui, and campaign_ui with `--large-ui` | passed |
| mounted_units | 216 checks passed |
| world_systems | 277 checks passed |

No new interaction code went into `player_controller.gd`.

## For the owner

- **Playtest:** the Captive Pen: talk, refuse, come back, hire, Follow, Hold, then the climb out with Brok, in both views.
- **Asset:** the §5 voice clip is still owed. Brok uses the shared grunt for now.
