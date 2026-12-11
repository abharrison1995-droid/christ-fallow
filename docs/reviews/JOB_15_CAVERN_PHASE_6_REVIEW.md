# Job 15 review — Waking Hollow Phase 6

**Date** 11 Dec 2026 · **Base** `f8850b5` on `overhaul` · [Cavern design](../design/OPENING_CAVERN_DESIGN.md#phase-6-as-built)

## Integration fixes

| Seam | Change |
| --- | --- |
| Cave mouth | The objective card exposes the Enter button when the Interact key can enter. The button clears again when the Chieftain steps out of reach. |
| Bundle and refusal | The ground arrow points to the bundle after the boss. Choosing Leave directs the Chieftain to daylight and keeps Talk available. The card reflects the player's decision and the banner points to founding after the seal. |
| Campfire guidance | The harvest completion log points to lighting a valley Campfire, including when gathering finishes after emergence. Both Build inputs reach the same Campfire action. |
| Brok and saves | A warm reload or Continue keeps Brok holding at his saved post. Once called, he takes the furthest visible point on the Chieftain's trail around corners. He still leaves by the exit beside the Chieftain on Follow, with the same unit ID. |
| Audio | Quiet rooms use the cave rumble on the ambience setting. Surface ambience fades out while inside, and the peace score yields to combat cues. Exiting clears the cavern combat timer so the valley music returns immediately. |
| Level 2 | The existing one-time milestone and notification held through defeat, loot, exit and reload. Skip still grants Level 2, the kit, Brok and the order flag. |

## Room polish

- The low lip keeps its crouch clearance. The ceiling rises over a short transition into the Whelp Nook, where the third-person boom is closer and shallower.
- The den pillars have faceted Splitstone surfaces. Their collision remains axis-aligned at the existing height and footprint. The knockback check still pushes Bone-Tooth against a pillar and waits for him to walk back to his fire.
- The hunter's chamber is paler and the gallery is cooler. The shader changes apply to Waking Hollow stone.

## Brok's plea

The machine can synthesize speech offline through Windows System.Speech and encode Vorbis through Python soundfile/libsndfile. The provisional take uses Microsoft David Desktop at a lower pitch and slightly slower pacing. It is a 3.98-second mono OGG (25,666 bytes), with its Godot import sidecar. Brok answers after the Chieftain's 0.5-second voice beat through the positional voice pool, at Brok's pitch, with the existing Master and SFX controls. The full §5 line stays on screen. No external service was used. Owner playtest C includes judging the delivery alongside the Chieftain takes. [Playtests](../PLAYTESTS.md#4-new-game-to-the-campfire-owner-playtest-c)

## Verification

The primary route uses the title and creator, enters the mouth, walks and crouches through the rooms, gathers, fights the whelp and gallery hyenas, takes the gear, throws at the target, beats Bone-Tooth, opens the gate, takes the bundle, talks to Brok, hires him, orders Follow and Hold, climbs out, and places a Campfire through the Build drawer. The script uses Z to change views, F9 and F10 for warm saves, and Return to Title → Continue for cold saves. It uses controlled combat positioning for the individual tells and contacts and places the Chieftain on safe ground away from the clearing for the Campfire placement check.

The default and capture runs use complementary card and Interact routes. The saved pen also branches into a first-person refusal and a solo Campfire, with a Chronicle entry and the first-follower objective. Skip and Awaken in the Valley each get a fresh New Game.

| Action | Input coverage |
| --- | --- |
| Enter, step back outside, flint, deadwood, spear and shield, bone gate, climb out | Interact in the default run and the objective card's button in the capture run |
| Cave forage | Card button in the default run and Interact in the capture run |
| Challenge Bone-Tooth, take his bundle, talk to Brok | Both Interact and the card button in each run |
| Join, leave, Follow, Hold | Reply buttons and number keys, Esc for Leave, and the order strip's buttons and number keys |
| Skip and Campfire | Skip, Esc to cancel, Skip the cave to confirm. Build through its HUD button on the hire route and its keybind on the refused route, then Place Campfire and a world click. |

On the first development route run, Brok's restored Hold post left him too far behind at the Exit Slope check. The follower now looks ahead along the visible trail, and the check allows up to two seconds for him to catch up after the corner. The first completed capture run recorded a 1.60 m gap before the climb-out action.

The Windows runner serialized the Vulkan processes and isolated each case's saves. The default invocation was:

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id j15-oc1 `
  -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000 `
  -Script res://scripts/tools/verify_opening_cavern.gd
```

Every accepted case requires exit `0`, the pass marker and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` matches across `console.log` and `stderr.log`. Raw commands and logs are in `%TEMP%/cfo10w30/<case>`.

| Suite and options | Case | Exit | Pass marker |
| --- | --- | --- | --- |
| `verify_opening_cavern` default, creator to Campfire | `j15-oc1` | 0 | OPENING CAVERN VERIFICATION PASSED (293 checks) |
| `verify_opening_cavern --capture-review` | `j15-cap1` | 0 | OPENING CAVERN VERIFICATION PASSED (324 checks) |
| `verify_opening_cavern --chieftain-lineage=peaksmen` | `j15-peak1` | 0 | OPENING CAVERN VERIFICATION PASSED (293 checks) |
| `verify_opening_cavern --chieftain-body=braided --chieftain-skin=dark --chieftain-face=ochre_mask` | `j15-fem1` | 0 | OPENING CAVERN VERIFICATION PASSED (293 checks) |
| `verify_opening_tutorial` | `j15-tutorial-1` | 0 | OPENING TUTORIAL VERIFICATION PASSED |
| `verify_cave_expedition` | `j15-cave-expedition-2` | 0 | CAVE EXPEDITION VERIFICATION PASSED (161 checks) |
| `verify_cave_threshold` | `j15-cave-threshold-2` | 0 | CAVE THRESHOLD VERIFICATION PASSED (194 checks) |
| `verify_shrine_encounter` | `j15-shrine-1` | 0 | SHRINE ENCOUNTER VERIFICATION PASSED (45 checks) |
| `verify_cave_persistence` | `j15-cave-persistence-2` | 0 | CAVE PERSISTENCE VERIFICATION PASSED (43 checks) |
| `verify_chieftain_combat` | `j15-combat-1` | 0 | CHIEFTAIN COMBAT VERIFICATION PASSED (73 checks) |
| `verify_first_person_pov` | `j15-first-person-1` | 0 | FIRST PERSON POV VERIFICATION PASSED |
| `verify_world_prompts` | `j15-world-prompts-2` | 0 | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `verify_campaign_save` | `j15-campaign-save-2` | 0 | CAMPAIGN SAVE VERIFICATION PASSED (410 checks) |
| `verify_campaign_ui` default | `j15-campaign-ui-1` | 0 | CAMPAIGN UI VERIFICATION PASSED |
| `verify_campaign_ui --large-ui` | `j15-campaign-ui-large-2` | 0 | CAMPAIGN UI VERIFICATION PASSED |
| `verify_chieftain_look` | `j15-look-1` | 0 | CHIEFTAIN LOOK VERIFICATION PASSED (565 checks) |
| `capture_waking_hollow_rooms -Realtime` before | `j15-before-tour` | 0 | WAKING HOLLOW ROOM TOUR PASSED (10 stations) |
| `capture_waking_hollow_rooms -Realtime` after | `j15-tour-1` | 0 | WAKING HOLLOW ROOM TOUR PASSED (10 stations) |

The capture rerun cleared the shader-cache warning. The world prompts, cave expedition, threshold, persistence, campaign save and large UI also passed their shader-cache reruns, with that warning still present. The opening tutorial passed on its first run. Its one shader-cache rerun, `j15-tutorial-2`, hit the known `FAIL Shaman's Healing Shack built at Level 1` exception and exited 1. [Known baseline exceptions](../VERIFICATION.md#known-baseline-exceptions)

## Captures

- **Before:** `scratch/j15/before/` from `j15-before-tour`, on `f8850b5`.
- **After:** `scratch/j15/after/` from `j15-tour-1`. The matched Whelp Nook chase view clears the roof and shows the Chieftain and the path ahead.
- **Gameplay and playtest saves:** `scratch/j15/gameplay-verified/` from `j15-cap1`, with room pairs and the sealed emergence.
- **Creator and portrait checks:** `scratch/j15/chieftain-look/` from `j15-look-1`.

Both tours used `-Realtime` at 1600×900 and captured ten stations in both views, including the adult Chieftain at gameplay scale. They record 120 measured frames per view after 30 warm-up frames. The interior's mean of the per-view GPU times was 7.46 ms before and 8.31 ms after (ranges 6.24–9.10 and 6.68–9.89 ms). The exterior control also moved from 9.90 to 16.37 ms in third person. `room_tour.json` in each folder has the per-view readings.

## Open items and provisional picks

- Keep the closer chase framing, raised nook ceiling transition, faceted pillars, clearer room tints and audio hand-off for the deferred playtest.
- Keep Brok's local synthetic read until playtest C can judge its performance. The owner plays New Game to the Campfire in the [end-of-queue series](../PLAYTESTS.md#4-new-game-to-the-campfire-owner-playtest-c).
- The measured timing difference needs a matched repeat to establish its cause.
