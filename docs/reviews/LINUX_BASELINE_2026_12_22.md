# Linux baseline stabilisation · 22 Dec 2026

Based on `59175f9` in the isolated `job/baseline-stabilisation` worktree. Linux Mint 22.3, Ryzen 5 5600, RTX 3060 Ti, NVIDIA 580.196.07 and Godot 4.8 stable Forward+ Vulkan at 1600×900. No plugin was added.

## What changed

- **Title entry.** The cold fixed-step audio reproduction reached frame 58,000 in 22 seconds during terrain preparation. Godot returned 0 at the frame cap without a pass marker. The UI and audio verifiers now pause 4 ms between launch polls and explicitly fail after 120 seconds. The live title and the 60,000-frame cap are unchanged.
- **Audio.** Test LMB with an equipped hunting bow, let the javelin reach release through physics and observe the first stationary boar timer before checking its range.
- **Combat.** Trigger a club overhead and fire the ranged weapons at contact so both releases are visible together. Separate the F and right-click samples. The cleaver fixture uses both buttons and a held K1j stroke. A brisk strike caused damage without a heavy cue. The assertion requires a heavy impact, health loss and a single visible cue.
- **Lifetime.** Retain material references while freeing temporary regional bodies. Free both sets of detached resource templates on world exit. The seeded copies include collision bodies and stakes. Earlier runs leaked three bodies per world.
- **Valley assets.** Campaign checks and captures each exited normally on their own. Running the campaign first repeatedly hung after the pass marker, even after script finalisation. Capture the standalone sheets first, yield a frame, then run the campaign and end it explicitly. This avoids the observed hang without establishing its engine-level cause. Both PNGs matched the previous order byte for byte with the same version label. The Tusked Boar and Sabertooth still appear washed out in the review sheet.
- **Guard regression.** Fix the Slice 0B placement and AI seeds to 48119, log the guard and wolf positions on failure, and preserve the 100-tick damage check. This controls test variation. The original intermittent miss has no confirmed root cause.

## Reproduction and evidence

Use the [shared runner](../VERIFICATION.md) with a fresh ID per row, explicit project path, 60,000 frames, isolated user data and the default 60 Hz fixed step. Use the script under `res://scripts/tools/` with the listed flags. The save, physical combat, cue and Valley asset checks used pre-baked Crown Ridges tiles via `--height-dir`. The cold title cases and benchmarks used fresh user data without that flag. Each accepted row requires exit 0, the suite marker and no failure, script or parse errors in console or stderr.

| Script and flags | Result | Runner ID |
|---|---|---|
| `combat_playtest.gd --play --k1j --tour-check` | COMBAT TOUR PASSED (71 checks) | `combat-tour-f8b17cabd9094db289c9eac563fbd812` |
| `verify_campaign_ui.gd --large-ui` | Passed (175 checks) | `stab-ui2-8061af93-f657-4297-8e7e-71121d8416bb` |
| `verify_audio_system.gd` | AUDIO SYSTEM PASSED (300 checks) | `stab-audio2-5978d55a-c19a-4f0b-9d98-be3e5cd62cd3` |
| `verify_audio_system.gd --combat-cues` | COMBAT CUE PASSED (25 checks) | `stab-cues5-1bab2b95-4755-4c1c-b315-c95f14933760` |
| `verify_valley_assets.gd` | VALLEY ASSETS PASSED (186 checks) | `stab-assets7-626cd225-819c-4d9b-a0c3-e4fc6e71d72a` |
| `verify_campaign_save.gd` | CAMPAIGN SAVE PASSED (417 checks) | `stab-save2-bc7fafd0-4eda-438f-adf5-1991a3405c4f` |
| `verify_physical_combat.gd --k1j-only` | PHYSICAL COMBAT PASSED (26 checks) | `stab-phys-ac4bcb93-2c6c-4ecf-9259-c499598d76d8` |
| `benchmark_campaign_frames.gd --scenario=custom-caps` | Complete | `stab-caps-e51230d5-43b5-4785-b2a5-5dd53ae48c23` |
| `benchmark_campaign_frames.gd --scenario=chieftain-melee --k1j` | Complete | `stab-fp-67430924-cf0a-4591-975d-f1ff8d9e523a` |

The tour ran through `pwsh -NoProfile -File tools/play_combat.ps1 -Check`. The earlier unseeded save run also passed (`stab-save1-dad31439-032b-4235-9784-ec136dad9aeb`). A repeat of the cue suite passed all 25 checks (`stab-cues6-9edbacc7-3635-44d6-9c44-0da80815776c`). The Valley repeat passed 186 checks and exited cleanly (`stab-assets8-83910cb8-a52e-4ef8-88ea-cd0b99101ff9`). The large-UI run completed two campaign launches and returned to title without the earlier resource warnings.

## Desktop frame times

Both benchmarks ran with `-Realtime`, `--warmup=45 --samples=180`, full scale, MSAA setting 1 and sun shadows. These are single runs for local comparison. The [laptop budgets](COMBAT_PHASE_3_REVIEW.md) still apply on their original hardware.

| Scenario | Median wall (ms) | p95 (ms) | Max (ms) | Frames over 16.7 ms | Sample evidence |
|---|---:|---:|---:|---:|---|
| 600 points | 3.187 | 6.626 | 99.313 | 3/180 | 7 damaged |
| 1,500 points | 4.279 | 11.802 | 35.201 | 4/180 | 15 damaged |
| 3,000 points | 3.868 | 9.655 | 21.426 | 2/180 | 10 damaged |
| First-person K1j | 5.479 | 11.718 | 50.127 | 3/180 | 1 hit, 12.75 HP lost |

The highest p95 was under 16.7 ms, but all four runs had slower frames. First-person sampling lasted 1.34 seconds. Longer repeated runs would be needed to attribute hitches or judge sustained performance.
