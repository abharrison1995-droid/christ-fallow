# P4 · Ammunition and spear recovery

25 December 2026 · `job/p4-ammo` on local P3 `c197ac3` · [Owner feedback](OWNER_PLAYTEST_01.md#4-limited-ammunition-and-the-combat-hud)

P3 is committed locally. P2 remains in its own worktree. Play the combined controls, engagement and ammunition at P8. This pass uses the P1 input model with P3 enemy movement.

## What the Chieftain carries

- **Four shafts shared across the spear and javelin families.** One in hand, up to three visible on the back while selected in third person. The player rig hides its old fixed bundle. At zero the selected gear stays in the loadout and the active hand uses fists. Recovering the first shaft readies it. Swapping gear never refills the reserve.
- **Twelve stones shared by sling and quick pebbles.** A loose stone pickup adds four. Loose sticks supply one replacement shaft. Both grants are capped and accompany normal gathering yields. This is a trial balance choice. Arrows, NPCs and guest supplies are outside this change.
- **One card above the Chieftain strip.** The selected weapon name moves out of the strip. Spears, javelins and slings show a total with a warm red zero. Other weapons show their names. The Warband panel sits above it. A top-up hint replaces the unavailable throw hint.
- **Recover a gold-bound shaft on foot within 2.25 m** using Interact (default E). Only successful local throws produce pickups. Landings use a common model and replenish the selected family, with no transfer of equipment tiers. Spent enemy projectiles stay cosmetic. The newest sixteen fallen shafts are retained. On steep terrain or behind an obstacle a landing may be inaccessible. Loose sticks provide a replacement route.

## Engineering and scope

`player_controller.gd` gates F, gamepad and held throws and spends only after a projectile spawns. Slow or cancelled gestures cost nothing. Empty spear selection blocks the pebble fallback. An empty hand uses the existing physical fist path. K1i hand motion, launch speed, collision, deflection, impulses, armour and damage stay in charge of the result. A paid spear leaves a single pickup instead of a second cosmetic shaft. The nearest eligible item drives both the floating prompt and collection. Custom Battle allows that interaction while keeping campaign actions blocked.

`GameState.ammo` owns `chieftain_ammo.gd`. The optional v5 `ammunition` dictionary stores bounded integer counts and up to sixteen numeric XYZ arrays. An absent section starts full. Validation runs before applying a snapshot. A saved shot still in flight becomes a pickup at its launch site on load because the game does not restore projectile trajectories. The Arena and practice lend a fresh bundle for the bout. An Arena save records the campaign bundle. Practice and Custom Battle keep their save restrictions. No new dependency, audio, Faith or format version change.

## Rendered review

Open `~/Desktop/cf-lab-59175f992d/p4-ammo/index.html` or extract `P4-review.zip`. The gallery includes reserve close-ups, exhausted and replenished states, a club, recovery, both types of bout, a P3/P4 battle comparison and 720p, 900p and 1080p at 100% and 110%. The P3 battle frame comes from `p3-mass-1798156147450808509`. Positions can diverge between runs.

## Three or four

The P3 verifier starts 30v30 plus chiefs, removes remaining friendly warriors after contact, then measures standing, retreat and six quick-throw inputs. The Chieftain has test HP and stun resistance. A started windup may be interrupted before release. Landings and the final count measure paid throws. Both limits must reach zero, create exactly the expected number of drops and restore one with E. Four keeps one more throw before retrieval. These tests establish functionality. P8 should judge risk and pacing with normal HP.

| Capacity | Windups | Paid throws | Enemy starts during throws | Longest gap (s) | Restored by E |
| --- | ---: | ---: | ---: | ---: | ---: |
| 3 | 4 | 3 | 28 | 0.95 | 1 |
| 4 | 4 | 4 | 35 | 0.65 | 1 |

## Realtime Linux samples

Each comparison uses a 45-frame warmup and 180 wall frames. K1j must register damage and both spectator loads must reach contact. These samples cannot rule out longer-session spikes.

| Scenario | Build | Median ms | p95 | p99 | Max | Over 16.7 ms | Simulation speed |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: |
| chieftain-melee | P3 | 4.918 | 11.559 | 12.973 | 13.221 | 0/180 | 0.993 |
| chieftain-melee | P4 | 4.893 | 11.272 | 13.152 | 13.428 | 0/180 | 1.001 |
| custom-1500 | P3 | 4.735 | 12.375 | 14.498 | 17.234 | 1/180 | 0.991 |
| custom-1500 | P4 | 3.936 | 11.576 | 12.718 | 14.175 | 0/180 | 1.007 |
| custom-3000 | P3 | 3.830 | 10.226 | 13.097 | 14.922 | 0/180 | 1.007 |
| custom-3000 | P4 | 3.772 | 9.879 | 12.726 | 13.622 | 0/180 | 1.027 |

## Accepted cases

Godot 4.8 stable, Linux Forward+ Vulkan, RTX 3060 Ti. The [runner](../VERIFICATION.md#linux-forward-runner) used `pwsh -NoProfile -NonInteractive`, a unique ID, explicit project and `-QuitFrames 60000`, one process at a time. Each listed run exited 0 with its marker. Neither log contained `FAIL `, `SCRIPT ERROR`, `Parse Error` or engine error lines. Commands, captures and both logs are stored under each case ID in the external review folder. No Windows execution.

| ID | Script and arguments | Marker |
| --- | --- | --- |
| `p4-final-1798195171442478336` | `verify_p4.gd` | P4 AMMUNITION VERIFICATION PASSED (109 checks) |
| `p4-mass-1798194809127274333` | `verify_p3.gd --mass` | P3 ENGAGEMENT VERIFICATION PASSED |
| `p4-light-1798194853361816527` | `verify_p3.gd --mass --three` | P3 ENGAGEMENT VERIFICATION PASSED |
| `p4-save-1798194346437947470` | `verify_campaign_save.gd` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `p4-cave-1798194433403674957` | `verify_opening_cavern.gd` | OPENING CAVERN VERIFICATION PASSED (293 checks) |
| `p4-custom-1798194654767404547` | `verify_custom_battles.gd` | VERIFICATION PASSED (182 checks) |
| `p4-arena-1798194762348423708` | `verify_q3b.gd` | Q3B GRAND ARENA PASSED (86 checks) |
| `p4-practice-1798194897725949202` | `verify_q3c.gd` | Q3C SANDBOX VERIFICATION PASSED (89 checks) |
| `p4-ui-1798194949044031328` | `verify_campaign_ui.gd` | CAMPAIGN UI VERIFICATION PASSED |
| `p4-ui110-1798195002468529658` | `verify_campaign_ui.gd --large-ui` | CAMPAIGN UI VERIFICATION PASSED |
| `p4-prompts-1798195055923940709` | `verify_world_prompts.gd` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `p4-wild-1798195104565155084` | `verify_wild_bands.gd` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `p4-bench-1798195218257979381` | `verify_physical_combat.gd --phase5` | PHYSICAL COMBAT VERIFICATION PASSED (105 checks) |
| `p4-controls-1798195263035909696` | `verify_controls_and_menu_safety.gd` | CONTROLS AND MENU SAFETY VERIFICATION PASSED (127 checks) |
| `p4-melee-1798195304395982944` | `verify_physical_combat.gd --k1j-only` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `p4-held-1798195349600693218` | `verify_physical_combat.gd --k1i-only` | PHYSICAL COMBAT VERIFICATION PASSED (77 checks) |
| `p4-old-chieftain-melee-1798193850037516075` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p4-new-chieftain-melee-1798195403779141707` | `benchmark_campaign_frames.gd -Realtime --scenario=chieftain-melee --k1j` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p4-old-custom-1500-1798193889281765962` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p4-new-custom-1500-1798195443525483199` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-1500` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p4-old-custom-3000-1798193925124585277` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `p4-new-custom-3000-1798195479587785986` | `benchmark_campaign_frames.gd -Realtime --scenario=custom-3000` | CAMPAIGN FRAME BENCHMARK COMPLETE |

## Development checks

The first K1i run had no shaft for the independent arrow deflection fixture after four throws. The test now asserts depletion and resets that fixture before testing interception. The first P4 verifier measured logical viewport dimensions and assumed the oldest drop was nearest. It now checks rendered pixel dimensions and the actual nearest item. Inspection of the first passing matrix showed the fixed leader prop under the reserves. The final verifier also checks visible shaft counts, including first person and zero.
