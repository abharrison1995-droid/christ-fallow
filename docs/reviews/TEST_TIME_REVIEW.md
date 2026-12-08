# Verification time review

**Date.** 8 December 2026. **Status.** Proposals for the owner to approve; nothing below is implemented yet.

## What the time goes on

**Volume.** In the 14 days to 8 December, `%TEMP%\cfo10w30` holds 2,177 finished runs totalling 50.4 hours. All of them ran one at a time behind the shared GPU lock, so every agent's runs queue behind everyone else's.

| Suite | Runs | Median | Total | Non-zero exits |
| --- | ---: | ---: | ---: | ---: |
| `verify_mounted_units` | 204 | 2.7 min | 8.6 h | 67 |
| `benchmark_campaign_frames` | 315 | 0.6 min | 6.6 h | 9 |
| `verify_distant_colonies` | 64 | 2.5 min | 3.1 h | 30 |
| `verify_o4b_pacing` | 18 | 8.5 min | 2.9 h | 15 |
| `verify_opening_cavern` | 54 | 3.7 min | 2.9 h | 15 |
| `verify_campaign_save` | 77 | 1.4 min | 2.2 h | 14 |

**Fixed start-up cost.** A boot probe (`claude-boot-v2`, `claude-boot-pre`) timed each step on a clean checkout:

| Step | Before V2 (`fc950b1`) | V2 (`71ee6c2`) |
| --- | ---: | ---: |
| Load `main.tscn` | 8.1 s | 8.2 s |
| `start_new_campaign()` | 22.7 s | 28.5 s |
| Frame time at the start position, fixed 60 fps | 23.5 ms | 26.4 ms |
| `save_game()` | 0.03 s | 0.03 s |
| `load_game()` of that save, warm | 0.7 s | 1.8 s |

A campaign-based suite therefore spends about 37 s before its first check, and `verify_campaign_save` starts 9 campaigns. The fixed 60 fps step runs at about 38 frames a second, so every in-game second costs about 1.6 s of wall time.

**V2 cost.** The same verifier on clean worktrees took 129 and 128 s before V2, and 166 and 161 s on V2, an increase of 27% (`claude-ab2-*`). Campaign start rose 26% and frame time 12%, which is also a game performance signal. In the main checkout, with the uncommitted wildlife regeneration present, `verify_world_systems` took 278 s and `verify_campaign_save` 552 s. Measure again once that work lands.

**Ruled out by measurement.**
- **Seeding the shader and pipeline caches** (`-SeedCachesFrom`, fixed to copy long paths) made no difference: 161 and 164 s against 161 and 166 s cold.
- **Headless runs** fail immediately, because the 28 suites that require Forward+ refuse to start without it. Several suites also need real draws, so headless would need a per-suite review for little gain.

## Proposals

Ordered by expected saving for the effort involved.

1. **Restore fixtures instead of regenerating campaigns.** Where a suite starts a second or later campaign only to get a fresh world, it can load a save taken right after its first start: 1.8 s instead of 28.5 s. `verify_campaign_save` alone would drop by roughly 4 minutes a run. Keep a real `start_new_campaign()` where the start itself is being tested. Audit the suites that start more than one campaign; `verify_campaign_save` has 9 starts and four other suites have 2.
2. **Speed up `start_new_campaign()` and the `main.tscn` load.** Together they take 37 s on every campaign suite, and a player waits for the same work on New Game. Profile the 28.5 s, of which regional dressing is 4.6 s, and the 8.2 s scene load, which probably preloads GLBs. This one change helps both testing and play.
3. **Fix the suites that fail on a clean checkout.** `verify_o4b_pacing` (15 of 18 runs non-zero, 8.5 min each), `verify_settlement_assets` and `verify_farming_taming` (failing at `71ee6c2`), and the flaky `verify_mounted_units` and `verify_distant_colonies` cost reruns. A known failure also has to be re-diagnosed by each agent that meets it.
4. **One failure format.** 11 base verifiers report failures without the `FAIL ` prefix: `verify_crag_born` (and `verify_settlement_assets`, which extends it), `verify_farming_taming`, `verify_valley_assets`, `verify_crown_ridges`, `verify_diplomacy_leaders`, `verify_o10_crossings`, `verify_o4b_pacing`, `verify_o4b_pressure`, `verify_overhaul_terrain`, `verify_phase1_nav` and `verify_time_harness`. A runner that greps for `FAIL ` reports them as clean. Move their `_check` to `verify_harness`, so every suite logs `FAIL <description>` and a pass marker.
5. **One gate runner in the repo.** The runner and about 28 one-off chain scripts live in `%TEMP%\cfo10w30`, where a temp clean-up would delete them, and each agent writes its own summary script. Add `tools/run_gate.ps1 -Area <gate set>`. It would run a VERIFICATION.md gate set through the lock and print one table of exit, pass marker, failure lines and time, checked against the baseline-exception list.
6. **Tiered gates.**
   - **Asset only:** `verify_glb_assets` (16 s) plus a probe for the changed asset.
   - **Area:** the existing gate set.
   - **Full sweep:** at the end of a phase or job.

   Today asset changes often pull in campaign suites unrelated to the change.
7. **Shorter lock polling.** `run-case.ps1` polls the lock every 20 s, so a queued run waits an average of 10 s after the lock frees. Polling every 2 s recovers most of that across about 150 runs a day.

**Deferred.** Running several logic suites in one process after a single boot would save about 37 s per extra suite. It needs a reset contract between suites and risks state leaking from one to the next. Revisit it after proposals 1 and 2.
