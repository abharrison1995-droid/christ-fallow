# P1 · Movement audio

24 December 2026 · `job/p1-movement-audio` from `overhaul` at `c8df567` · Linux Mint, Godot 4.8 Forward+ Vulkan on RTX 3060 Ti.

## Why ordinary walking sounded busy

The [owner report](OWNER_PLAYTEST_01.md) described intrusive, repetitive steps in foliage. On the grass outside camp, 150 physics ticks of uninterrupted forward input played 13 steps. The interval fell as low as five ticks. The sound timer reset early 20 times during this walk, each time on a frame with no floor contact. A second pass in first person with a follower produced the same 13 steps and 20 resets. The follower did not account for the extra steps. Both extended control runs also caught a final dirt step in the idle window after releasing the key.

The on-foot path resolves grass under the Chieftain via `TerrainFootsteps`. I found no separate walk-triggered foliage cue on that path. The five grass recordings measured within 1 dB of one another in total signal energy at 24 kHz mono, though their loudest 40 ms differed by nearly 4 dB. They were already short, 0.15–0.17 seconds. Outdoors, all surfaces had the same gain and playback could repeat a take immediately. The two 1.64–1.86 second cave echoes intentionally overlap.

## Changes

- `PlayerController` lets the cooldown elapse across missed floor contacts. A step requires grounded motion and a movement direction or roll. Scripted travel supplies the same direction. Stopping clears the timer even while the body settles. Movement physics, camera, stamina, stealth and enemy detection stay unchanged.
- Walking uses 0.42 s between steps, crouching 0.55 s, sprinting 0.28 s and rolling 0.18 s. The pitch range narrows to ±6%. Crouching drops another 5 dB. These are initial mix choices for owner review.
- The variant manifest reduces grass, wood and dirt by 8 dB, mud by 10, snow by 7, shallow water by 5 and the quieter stone group by 3. Only outdoor footstep groups disallow consecutive identical takes. Both interiors retain their alternating echoes at −19 dB walking and −24 dB crouched.
- Existing files, voice and combat levels, bus settings, wildlife and ambience are unchanged. No new assets, dependencies, persistent preferences or save fields. Faith remains hidden with its QA override available.

## Listening and reproduction

The local listening page (`index.html` in the QA folder) pairs the SFX bus WAVs with rendered 1600×900 captures. Compare at the same device volume. Recordings exclude music and ambience. The far third-person camera already attenuates nearby steps strongly, especially crouched. Confirm quiet steps remain audible enough at the preferred zoom. The measured levels below describe signals. Owner listening remains open.

The external QA folder is `~/Desktop/cf-lab-59175f992d/p1-movement-audio/`. `matched.gd` plays existing takes through the positional pool at a fixed camera and interval. It uses sequential playback for both samples and a seeded pitch generator. This isolates the level and pitch changes from the cadence fix. `route.gd` uses normal random selection and actual movement in Crown Ridges, seed 17394. It holds W, S and Shift+D for 150, 120 and 100 ticks, stops after each, repeats in first person with a following warrior, then tests dirt and the forest boundary. The grass starting position was (138, 140.554, −70). The forest starting position can vary slightly as actors settle.

| Input | Before | P1 |
| --- | ---: | ---: |
| Walk on grass, third person | 13 | 6 |
| Walk on grass, first person with follower | 13 | 6 |
| Crouch, each view | 5 | 4 |
| Sprint, each view | 6 | 6 |
| Dirt road during input | 8 | 7 |
| Dirt after release and 15 ticks of settling | 1 | 0 |

None of the nine candidate segments had an early timer reset or an idle step. The six grass segments in the two views ended at the same coordinates as the control, to the printed precision.

| Controlled recording | Before RMS (dBFS) | P1 RMS (dBFS) | Difference (dB) |
| --- | ---: | ---: | ---: |
| Grass | -19.24 | -28.36 | -9.12 |
| Dirt | -17.87 | -26.21 | -8.34 |
| Mud | -15.63 | -25.83 | -10.20 |
| Wood | -17.22 | -25.37 | -8.15 |
| Snow | -17.79 | -25.17 | -7.38 |
| Cave | -17.37 | -24.90 | -7.53 |

The live first-person grass walk recorded −15.99 to −27.60 dBFS RMS. Third person was −39.22 to −49.95 dBFS. Those figures include changes in step count and natural take variation. The far camera crouch was especially quiet at −56.38 dBFS.

## Realtime regression checks

Default 45 warm-up and 180 sampled frames, same seed and desktop. Results in ms. Each pair recorded actual damage. One run per build gives a regression check only.

| Scenario | Build | Median | p95 | p99 | Max | Over 16.7 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| Chieftain melee | Before | 4.947 | 11.623 | 13.015 | 13.755 | 0/180 |
| Chieftain melee | P1 | 4.671 | 10.618 | 12.536 | 17.211 | 1/180 |
| Custom 1500 | Before | 4.426 | 11.290 | 12.847 | 13.719 | 0/180 |
| Custom 1500 | P1 | 3.810 | 10.627 | 11.429 | 12.639 | 0/180 |

## Accepted cases

Use [the Linux runner](../VERIFICATION.md#linux-forward-runner) with a fresh case ID, explicit worktree and 60,000-frame limit. Scripts below are in `res://scripts/tools/` except the external recording scripts. The game and probes used isolated data and one Vulkan process at a time. Each listed case exited 0, printed the indicated marker and had no `FAIL `, `SCRIPT ERROR` or `Parse Error` lines in either stream. The external folder retains commands, logs and captures by ID. No Windows execution.

| Case | Script and flags | Marker |
| --- | --- | --- |
| `p1-baseline-1798122849086488446` | `verify_audio_system.gd` | AUDIO SYSTEM VERIFICATION PASSED (305 checks) |
| `p1-prior-1798122955342626781` | `matched.gd -Realtime --max-fps 60` | MATCHED SFX PASSED |
| `p1-oldwalk-1798122986863931706` | `walk.gd -Realtime --max-fps 60` | P1 WALK PASSED |
| `p1-oldmelee-1798123220093053085` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p1-oldcap-1798123259469636692` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p1-after-1798123295096167187` | `matched.gd -Realtime --max-fps 60` | MATCHED SFX PASSED |
| `p1-route-1798124488525189437` | `route.gd -Realtime --max-fps 60` | P1 WALK PASSED |
| `p1-audio-1798124558387828611` | `verify_audio_system.gd` | AUDIO SYSTEM VERIFICATION PASSED (316 checks) |
| `p1-combatcues-1798124654507406710` | `verify_audio_system.gd --combat-cues` | COMBAT CUE VERIFICATION PASSED (25 checks) |
| `p1-open-1798124694890892131` | `verify_opening_cavern.gd` | OPENING CAVERN VERIFICATION PASSED (293 checks) |
| `p1-cave-1798124864697103658` | `verify_cave_expedition.gd` | CAVE EXPEDITION VERIFICATION PASSED (162 checks) |
| `p1-physical-1798124937449137140` | `verify_physical_combat.gd --k1j-only` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `p1-ui-1798123756114994541` | `verify_campaign_ui.gd` | CAMPAIGN UI VERIFICATION PASSED |
| `p1-ui110-1798123808109232568` | `verify_campaign_ui.gd --large-ui` | CAMPAIGN UI VERIFICATION PASSED |
| `p1-prompts-1798123861070999902` | `verify_world_prompts.gd` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `p1-wild-1798123907882453561` | `verify_wild_bands.gd` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `p1-save-1798123972227089304` | `verify_campaign_save.gd` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `p1-custom-1798124057681263433` | `verify_custom_battles.gd` | VERIFICATION PASSED (182 checks) |
| `p1-melee-1798124981248514773` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p1-cap-1798125019242981319` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p1-grove-1798124432801600066` | `grove.gd -Realtime --max-fps 60` | P1 WALK PASSED |

## Excluded attempts

- `p1-before-1798122915174455831` ended with exit 0 but no completion marker during the uncapped recording. The accepted pair uses a 60 FPS cap to fit the recording within 60,000 frames.
- `p1-fieldbase-1798123068924418617` and `p1-oldroute-1798123148573209883` both returned 1 with `FAIL road` on the original build. Both caught the extra step after stopping. The latter supplies the field control clips. The P1 route passed the same idle assertion.
- `p1-oldgrove-1798124234400486417` ran on the clean sign-off worktree at the same revision and failed the three woodland idle checks. The control retained those failures. No P1 case failed those assertions.

## Woodland and nearby effects

The additional `grove.gd` control starts at (−1642, −655) in the forest, facing uphill. It holds forward for 245 physics ticks alone, then with a warrior following. A third 320-tick segment triggers an existing follower interaction voice, animal call and melee swing through their usual audio paths. The cues are deliberately requested for the mix check. There is no authored encounter at this location.

| Woodland pass | Original steps | P1 steps | Original early resets | P1 early resets |
| --- | ---: | ---: | ---: | ---: |
| Alone | 37 | 10 | 72 | 0 |
| With follower | 36 | 10 | 74 | 0 |
| Nearby cues | 48 | 13 | 93 | 0 |

The original played one further step during each idle check. P1 played none. The solo walk reached almost the same endpoint (within 0.1 m). The follower can take a different path across runs. Actual contact still gates footsteps on sloped ground.

The first mix pass reduced the bursts but left quiet gaps uphill. The diagnostic run `p1-hill-1798124359888781271` showed a climbing actor with no active jump, an expired timer and no floor collision for more than a second. P1 now uses the same terrain and cave contact test as on-foot jumping. The two 245-tick walks each produced ten steps exactly 26 ticks apart. The on-foot audio verifier covers both sampled ground and active jump exclusion. The normal and large UI, prompt, Wild Bands, Save and Custom Battle suites ran before this final adjustment. The controlled clips invoke the cue path directly, bypassing ground checks. Both live routes were recorded again with the final contact check.

## Existing mobility diagnostic

An extra run of `verify_combat_mobility.gd` on the clean `c8df567` sign-off worktree (`p1-oldmobility-1798125055295157103`) and two P1 runs (`p1-mobility-1798124597622963140`, `p1-mobility-1798125111632518940`) each exited 0 with the 111-check pass marker. All three logged a Godot `remove_child` parent mismatch after the valley NPC landing check. These runs are excluded from the clean set above. Investigate NPC cleanup separately. P1 leaves that code unchanged.
