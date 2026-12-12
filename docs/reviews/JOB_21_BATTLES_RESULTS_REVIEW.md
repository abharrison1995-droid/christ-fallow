# Job 21 · Results, rematch and cap scenarios

Local Linux work on Job 20 `e51e205c5a23bdc02475159622bb65d4c002d0fb`, a direct child of published overhaul `87b6bb76cd38a30ee8bc8daab8dab072fbe1c4cd`. Keep the existing Job 20 handoff. Apply the incremental patch only on Job 20.

## Player flow

Start → Custom Battle → Start. The first fallen Chieftain loses. If both fall together, the screen shows a draw. Each fighter, including a chief, counts once at the first wound that takes them out or at immediate death. Bleeding out later adds no loss. KOs credit the opposing attacker only. Survivors are fighters still standing. The battle session records the totals before teardown. No save version or keys change.

Enter on Rematch disposes the old field and launches the same setup through the title. Army seeds control base health, melee, ranged and morale rolls separately from combat. An early run showed that reusing just the preset lists could reroll fighter stats. The final verifier compares the spawned fighters including each kit, class, level, ranks and base combat stats. Timing and outcomes may differ. Back to Builder restores the setup for editing. Back to Title frees the field and results.

## Linux verification

Godot 4.3 stable, separate QA directories per case under `scratch/j21`. The real title round trip played Player vs CPU, CPU vs CPU and a keyboard spectator rematch through natural endings. It checked the actual field counts against the score, both return routes, blocked commands, save and preference bytes and timestamps, and Continue. The draw rule uses a direct outcome check. The large scale is 1.1. Both headless runs check layout against the logical viewport. They do not establish rendered 1600×900 appearance.

| Case | Suffix | Exit | Marker | Flagged lines |
|---|---|---:|---|---:|
| custom_battles | ML1w | 0 | VERIFICATION PASSED (163 checks) | 0 |
| custom_battles-large | ppbb | 0 | VERIFICATION PASSED (163 checks) | 0 |
| downed_combat | yekk | 0 | DOWNED COMBAT VERIFICATION PASSED (30 checks) | 0 |
| campaign_save | E0e1 | 0 | CAMPAIGN SAVE VERIFICATION PASSED (410 checks) | 0 |
| campaign_ui | f1Ny | 1 | CAMPAIGN UI VERIFICATION FAILED | 9 |
| campaign_ui-large | Rdgk | 1 | CAMPAIGN UI VERIFICATION FAILED | 8 |
| opening_cavern | Xlnt | 1 | OPENING CAVERN VERIFICATION FAILED (10 of 258 failed) | 11 |
| opening_tutorial | oi46 | 1 | OPENING TUTORIAL VERIFICATION FAILED | 1 |
| world_prompts | 0hYU | 0 | WORLD PROMPTS VERIFICATION PASSED (63 checks) | 0 |
| equipment_system | mTzd | 1 | EQUIPMENT SYSTEM VERIFICATION FAILED (329 passed, 3 failed) | 3 |
| living_tribe | 1mrw | 1 | LIVING TRIBE VERIFICATION FAILED | 2 |
| living_valley | iQfl | 0 | ALL 31 LIVING VALLEY CHECKS PASSED | 0 |
| living_wilderness | kJoS | 0 | ALL 56 LIVING WILDERNESS CHECKS PASSED | 0 |
| seasonal_festivals | hJFA | 1 | No marker | 1 |
| long_campaign | xfrX | 0 | ALL 23 LONG CAMPAIGN SOAK CHECKS PASSED | 0 |
| benchmark_campaign_frames custom-caps | TXun | 0 | CAMPAIGN FRAME BENCHMARK COMPLETE | 0 |

Flagged lines include FAIL, SCRIPT ERROR, Parse Error and Failed to load script. Headless dummy mesh errors and shutdown resource warnings occur. An intermediate default run kDgo reported a quaternion normalization error. Neither final custom run reproduced it. The earlier development passes kDgo and V10M had 162 checks before the fighter identity assertion.

## Cap evidence

Run `benchmark_campaign_frames.gd` with `--scenario=custom-caps --samples=180 --warmup=45`. Individual choices are `custom-600`, `custom-1500`, `custom-3000`. This run used Linux `--headless --fixed-fps 60` and script option `--fixed-step`. Seed 17394, Crown Ridges, spectator view. All armies spent the full cap. Each count includes one chief. Times are measured scene physics tick milliseconds on the cloud CPU.

| Cap per side | Fighters | Damaged standing / casualties at end of sample | Median | p95 | p99 | Max |
|---:|---|---|---:|---:|---:|---:|
| 600 | 14 + 7 | 11 / 0 | 2.042 | 3.349 | 4.714 | 5.197 |
| 1,500 | 26 + 26 | 21 / 1 | 4.670 | 6.415 | 7.442 | 9.642 |
| 3,000 | 22 + 19 | 21 / 0 | 3.321 | 4.660 | 7.554 | 29.873 |

The middle tier fielded more fighters than the top tier. One seeded composition per cap samples the opening exchange only. These figures exclude GPU rendering and do not establish worst-case cost or Windows frame rates. Keep the provisional 600 default, 3,000 maximum and 30-warrior limit. Run the Windows wrapper without fixed-step on the target GPU and include full-strength rosters before owner sign-off.

## Exceptions and remaining checks

- Default campaign UI repeated Job 20’s nine failures. Large UI had eight of the nine seen in a fresh Job 20 archive rerun TAeQ (exit 1, 147 passes). The older Job 20 large run had three. These involve guide size, input, portrait, crafting and reload assertions.
- Cavern Xlnt failed 10 checks after Brok’s plea and recruitment and logged a Nil access, matching the published base. Job 20 failed 12. XLuc was interrupted by a cloud disconnect and has no exit code. The opening tutorial again failed compact guide height. Living tribe again failed two portrait checks. Seasonal festivals refused headless execution.
- Equipment kTH5 exited 1 with 328 passes and four failures, including one live-arrow comparison. That comparison passed on both reruns. Job 20 dhSz and Job 21 mTzd each exited 1 with the same three stagger failures and 329 passes. The intermittent arrow result remains unexplained. World prompts OjZ8 exited 0 without a marker at fixed FPS. The paced repeat passed all 63 checks.
- Pacing for title flows used a 180 fps ceiling. Other scripted gates used fixed 60 Hz. See the Job 20 comparison for the remaining Rally and rendering gaps. Windows PowerShell, Forward+, captures, the stock rendered Rally gate and target hardware remain pending. The cloud display could not open Xvfb sockets. No renders are included.
- Linux precommit checks cover whitespace, the staged text limit and unchanged assets. No geometry or generated assets changed. The remote lacks the overhaul-o0 reference, so the historical ancestry check is unavailable.
