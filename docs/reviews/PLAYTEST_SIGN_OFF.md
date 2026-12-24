# Playtest sign-off · First sitting

24 December 2026 · `overhaul` at `0a50da3` · Linux Mint, Godot 4.8 Forward+ Vulkan, RTX 3060 Ti, 1600×900

**Owner sessions paused.** Address [first owner notes](OWNER_PLAYTEST_01.md) and [the campaign revision](../design/DEMONIC_INFESTATION.md) before resuming. The first sitting focused on [Custom Battles](../PLAYTESTS.md#10-custom-battles), the title route in [Sandbox](../PLAYTESTS.md#14-combat-test-sandbox) and [combat feel](../PLAYTESTS.md#11-combat-feel-k1j--active-ragdoll--option-b-fists). Return to the campaign route after building the Grand Arena.

| Session | Exercised automatically | Owner decision still needed |
| --- | --- | --- |
| 10 | Keyboard and mouse builder routes, player and spectator battles, map click, results and rematch. Three Spearmen reached Hold positions through the ford and regrouped without breaking a truce. | Can you follow both armies, read the first impact and rally the intended units? Record cap, fighter count and any pauses. |
| 11 | A K1j jab landed, 25 tour setups loaded, Home paused the trial, Save captured a screenshot and Ctrl+Enter appended feedback. | Compare slow placement to a fast fling, the light and heavy clubs, and both recoveries. Record trial, view and what felt wrong or right. |
| 14 | Title and Arena Master routes at 100% and 110% UI scale, borrowed kit, practice, rematch, teardown and Continue. | Judge setup clarity, the handoff into the Grand Arena and whether you can repeat a chosen matchup quickly. |

## Linux evidence

Each case followed the [isolated runner procedure](../VERIFICATION.md#linux-forward-runner), one process at a time with 60,000 frames maximum. All exited 0 with their markers, empty stderr and no failure markers in either stream. The last row tests the external owner launcher opening Start → Custom Battle selection. It uses realtime pacing. The five game checks use the runner’s fixed step.

| Case ID | Script and user flags | Marker |
| --- | --- | --- |
| `signoff-tour-1798104895127155012` | `combat_playtest.gd --play --k1j --tour-check` | COMBAT TOUR VERIFICATION PASSED (71 checks) |
| `signoff-custom-1798104944343750303` | `verify_custom_battles.gd` | VERIFICATION PASSED (182 checks) |
| `signoff-sandbox-1798105044952129468` | `verify_q3c.gd` | Q3C SANDBOX VERIFICATION PASSED (89 checks) |
| `signoff-sandbox110-1798105095844501592` | `verify_q3c.gd --large-ui` | Q3C SANDBOX VERIFICATION PASSED (89 checks) |
| `signoff-rally-1798105147377187065` | `verify_warband_rally.gd` | WARBAND RALLY VERIFICATION PASSED (50 checks) |
| `signoff-owner-check-1798105198869964287` | `title.gd --k1j --check-title` | TITLE ENTRY PASSED |

The local kit in `~/Desktop/cf-lab-59175f992d/playtest-sign-off/` holds the commands, captures and logs by case ID. Open `index.html` for the feedback form. From the kit directory run `bash Play.sh` and choose 1 for the title or 2 for the tour. Each run uses fresh data. Keep campaign progression in a separate persistent playtest profile. The kit depends on the local sign-off worktree and is outside Git.

Collect [feedback](../PLAYTESTS.md#feedback) before deciding changes. Windows verification, longer campaign sessions and final owner approval remain open.
