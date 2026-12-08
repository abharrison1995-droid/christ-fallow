# Job 5 owner review: gathering completion and first-person fists

Gathering is now split between Interact and swinging (G2). The player tree and rock fell, wear and regrow with full visuals (G3). The first-person bare hands are sculpted fists on arms that lead back out of view (G3). `verify_player_gathering` covers the whole layer (G4). [Job 5 delivery notes](../design/GATHERING_AND_6R.md#job-5-delivery-notes-8-dec-g2-g3-and-g4)

## Try it

Run the project and choose **Start → New Game → Awaken in the Valley**, so you start at camp 0 with no cave. [Controls](../../README.md#controls)

1. **Loose pickups.** Two stick piles, two stone piles and a flint nodule lie 6–18 m from camp. Walk to one and press **E**: it pays +4 wood, +4 stone or +3 flint, counts toward the guide's 3 gathers and shrinks away. You walk straight over the piles, and Build ignores them. Berries still come by **E**.
2. **The guide.** Step 1 points at the nearest pickup or berry bush and shows **[E] Gather**. Once nothing is within reach by hand, it points at the blazed tree or chalk-marked rock and shows **[LMB] Swing**. The hint names both ways.
3. **Felling a tree.** Equip nothing (fists) and **LMB** at the blazed player tree 12–20 m from camp. Each punch shakes it, and a notch deepens in the trunk. Every third punch pays 5 wood. The twelfth topples the trunk, which bounces, lies a moment, sinks away and leaves a stump you can walk through. A club or spear does it in four swings for the same 20 wood.
4. **Breaking the rock.** Swing at the chalk-marked rock. Chips spread with each yield, the rock wears down, and the fifth spear swing (or fifteenth punch) breaks it to rubble for 25 stone.
5. **Seeded nodes.** The ochre-staked trees, rocks and flint belong to the tribe's workers. **E** beside them does nothing, and a feral standing near a tree or bush now always takes **E**.
6. **Respawn.** Felled and picked-up nodes come back after 36 game hours (flint 72). Sleep twice (**E** at a bed when exhausted) or let the days run: at dawn or midnight the node grows back in, solid again, in the current season's art.
7. **Seasons.** Fell the tree, then let a season turn (or play into Winter). The stump stays a stump in every season, and the tree regrows in the season's art with its blaze.
8. **First-person fists.** Press **Z** with nothing equipped. Each hand is a clenched fist with knuckles and a folded thumb, and an upper arm runs from the elbow back past the edge of the screen. Punch with **LMB** (flick left or right), guard with **X**, and chop the tree: the forearm never floats free. Equip a spear or club and the gripping hand is the same fist.
9. **Saves.** With the tree half-chopped, the rock broken and a pile picked up, press **F9** then **F10**, or return to the title and **Continue**. Everything comes back as you left it.

## Acceptance and feedback

- **Feel of felling.** Is the shake, topple and sink readable from both views? Is about 2.8 s from the last hit to the stump right?
- **Fists and arms.** Do the fists read as hands in guard, mid-punch and while chopping? (At rest they sit just below the frame, as before.) Is the upper arm thickness and angle right? [Captures](#what-the-evidence-covers)
- **Economy.** The Chieftain no longer gets unlimited wood, stone and flint by pressing E at seeded nodes. A fresh camp has 28 starting wood, plus 20 wood and 25 stone from the player tree and rock and 8 wood, 8 stone and 3 flint from the pickups, all respawning. After that, workers bring materials. Say if the early camp feels too tight; G5 adds more player nodes.
- **Pickup yields and respawn.** Are +4/+4/+3 and 36 h/72 h right?

## What the evidence covers

The Job 5 commit on `overhaul`, the first after `fbf0a4c`, contains the work. Every case ran through `run-case.ps1` with `-QuitFrames 60000`, one Vulkan process at a time. Results and captures are under `%TEMP%\cfo10w30\<case>\` (captures in `cap\`). A pass means exit `0`, the suite's pass marker, and no `FAIL `, `SCRIPT ERROR` or `Parse Error` line in `console.log` or `stderr.log`.

**Asset changes during the gate.** The owner's character and gear re-export (78 GLBs and four `tools/assets/generate_*.py` scripts) landed in the working tree at 02:17–02:19 on 8 Dec, during this gate. Runs that started before then used the old assets. `job5-o4b_pacing-1`, `job5-cave_expedition-2` and `job5-opening_cavern-2` ran with the new ones. The re-export is not part of the Job 5 commit.

| Case | Result |
|---|---|
| `job5-player_gathering-5` | **Passed, 88 checks** (`PLAYER GATHERING VERIFICATION PASSED (88 checks)`). Runs 1–4 found test bugs. Fixed: three untyped `:=` bools, a `MountedCombat` preload that compiled before the autoloads, a facing-away punch that passed `PI` to a camera yaw in degrees, a second claim made from out of reach, and ferals beside the piles taking Interact as they do in play |
| `job5-solid_props-2` | **Passed, 51 checks**, after updating the player-node count from 2 to `PlayerGathering.NODES.size()` |
| `job5-living_wilderness-1` | **Passed, 49 checks** (`ALL 49 LIVING WILDERNESS CHECKS PASSED`) |
| `job5-opening_tutorial-3` | **Passed, 101 checks** (`OPENING TUTORIAL VERIFICATION PASSED`). The known Shaman Shack stop no longer reproduces: the probe now gathers wood from the player tree and pickups. Step 1 now gathers by hand, re-targeting after each pickup. Run 1 failed step 1 when a roaming feral took E beside a pile, so the verifier now steps nearby ferals aside. Run 2 failed "F throws a rock" because F came 3 frames into an LMB swing, so F now waits for the swing to end |
| `job5-campaign_save-2` | **Passed, 400 checks**. New: a worn pn:0 and picked-up pn:5 and pn:6 survive a cold load, and an unknown pn:7 or an oversized pickup refuses the file |
| `job5-campaign_ui-1` (90% UI) | **Passed, 164 checks** (`PASS action Quit`). Manual harvesting now uses a berry bush |
| `job5-campaign_ui-large-1` (`--large-ui`) | **Passed, 164 checks** |
| `job5-world_economy-1` | **Passed, 57 checks** |
| `job5-chieftain_combat-1` | **Passed, 73 checks** |
| `job5-first_person_pov-1` | **Passed, 181 checks**, including the new fist and arm checks below |
| `job5-shrine_encounter-1` | **Passed, 45 checks** |
| `job5-cave_expedition-1` | 158 of 161. Fails "The live armory rebuild keeps the left-hand flame when swapping to a club", then "POV returns to third person…" and the bone-hall first-person eye-height check after it. This run predates the asset re-export, and Job 5 does not touch the torch path. The rerun below passed |
| `job5-cave_expedition-2` | **Passed, 161 checks** (new assets) |
| `job5-opening_cavern-1` | 185 of 188. Fails the known "A strike in his thrust recovery lands" flake ([baseline exceptions](../VERIFICATION.md#known-baseline-exceptions)) and "He stays in the spatial index while he fights", which needs that strike to land. It also fails "The valley start shows the Awakening Guide and still asks for wanderers": that check read the stale launch message Job 5 replaced, and it now reads the new one |
| `job5-opening_cavern-2` | **Passed, 188 checks** (`OPENING CAVERN VERIFICATION PASSED (188 checks)`, new assets) |
| `job5-o4b_pacing-1` (`--opening=guided --through-day=3 --time-scale=32`) | **Not passed.** It stopped paused at day 2, 11:41 (reason "campaign paused or over"; the pacing save failed then, which a raid parley causes). The Peace Buffer had ended at 07:30. Population stayed at 1 and Level 2 was missed. Day 1 built the Campfire at 07:46 and both huts by 19:58. The last Job 1-era run (`p1r-pacing`, 6 Dec) also ended day 1 at population 1 with only the Campfire, so the guided pacing shape predates Job 5. Job 5 does cap the solo Chieftain's wood and stone, though (see Economy above), so this needs an owner look. The harness now gathers the player's way |
| `verify_glb_assets` | Not run: Job 5 adds no asset. The fist, upper arm, pickups, notch and chips are procedural |

**First-person fists and arm.** `verify_first_person_pov` now checks the following:

- The bare fist is an `ArrayMesh` of at least 324 triangle vertices with shadows off, not a sphere.
- Each upper arm's lower end meets `elbow_position()` within 1 cm.
- Each upper arm's far end lies behind the camera (z ≥ 0.08), at rest, in guard and in a full punch.

The captures:

- **`fp_00b_fist_punch_pov.png`:** the extended left fist shows knuckle ridges and finger gaps, and its arm runs unbroken off the bottom-left of the frame. No forearm floats.
- **`fp_00a_fists_rest_pov.png`:** at rest the fists sit just below the frame, where they sat before Job 5 (rest pose unchanged).
- **`fp_02_melee_cleave_pov.png`:** the spear arm also leads off-screen at the bottom right.

Captures: `%TEMP%\cfo10w30\job5-first_person_pov-1\cap\`.
