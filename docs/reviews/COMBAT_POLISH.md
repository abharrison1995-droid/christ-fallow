# Combat polish · Getting up after a hit

23 December 2026 · `job/combat-polish` from `overhaul` at `0cb8a3d`. No audio, assets, save or Faith changes.

## What changes

The incoming horizontal impulse distinguishes lateral strikes from forward and backward strikes in the fighter’s local frame. On a lateral fall, compare the four resting leg segments with the first authored get-up pose. If any segment is over 60° off target, apply linear damping of 20 to both legs and ease it back to 1.4 over the existing 0.25 s blend. Forward and backward live falls use angular damping of 10 instead of 5. A live collapse without an explicit hit direction uses the same setting. Death retains 5. Existing code resets the standing values on recovery.

Mouse motion, follow-through, strike velocity, reach, contact, stamina and knockdown thresholds are unchanged. The hit still transfers momentum to the whole body. Limiting the subsequent leg slide keeps the physical response connected through recovery. No new joints or global solver changes. The existing symmetric cones cannot independently limit knee or elbow extension. Replacing them with hinges during a fall would require matching the moving joint frames and restoring motor limits on repeat hits. The current measurements concern anchor separation, not reverse flexion. Defer that change until footage identifies a specific bend to correct.

## Matched falls

The verifier hits the chest from both sides on a fixed physics step. It records maximum hip or knee anchor separation from the start of the get-up blend to frame 74. The effect is subtle in stills. View `~/Desktop/cf-lab-59175f992d/combat-polish/index.html` for the matched renders at frames 54, 58, 66 and 90.

| Version | Left gap (mm) | Right gap (mm) | Frames to stand L / R |
| --- | ---: | ---: | ---: |
| Q5B | 23.752 | 10.403 | 176 / 176 |
| 0.10 s linear acceleration ramp | 24.271 | 10.592 | 176 / 176 |
| Position drive ramp with velocity damping | 24.305 | 10.652 | 176 / 176 |
| Leg torque ramp | 23.860 | 10.948 | 176 / 176 |
| Torso torque cap | 23.752 | 10.403 | 176 / 176 |
| Torso torque ramp | 23.756 | 10.744 | 176 / 176 |
| Angular damping in blend | 23.803 | 10.321 | 176 / 176 |
| 0.30 s blend | 24.262 | 33.441 | 178 / 178 |
| Final | 21.989 | 9.087 | 176 / 176 |

The 0.30 s trial also changed the second starting pose. Each final direction matched its baseline angle. Both final blends released the extra damping and stayed inside the existing 50 mm threshold. The older investigation’s 60.9 mm observation was a different setup.

## Regression findings

The unmodified Q5B worktree reproduced four failures in `polish-original-1798049262238815588`. The spear strike dropped timber. The test now verifies the hit cost, one loose piece and no immediate credit, then taps E and checks exactly one harvest credit. A trace identified the pn:25 flax prompt as the owner of E in the clinch lane. The test now moves both fighters and the camera clear of that prompt. Gameplay Interact priority is unchanged.

The original repeat-hit gap measured 72.4 mm. After the extra pickup frames, the forward fall and repeat hit reached 87.8 and 111.4 mm. The trace placed both peaks before the blend. Increasing global solver position steps did not resolve either. Live fall angular damping of 8 left 66.6 mm on the repeat hit. At 10 the full suite passed with the original 50 mm gate. Early experimental runs, including a verifier naming collision, are excluded from the accepted results.

## Linux checks

Godot 4.8 stable, Forward+ Vulkan, RTX 3060 Ti. Run sequentially with the environment below. The runner supplies isolated app data and capture paths. Logs and expanded commands are in `~/Desktop/cf-lab-59175f992d/combat-polish/logs/<tag>/`. Each accepted case requires exit zero, the marker shown, and zero failure, script error or parse error lines across both streams. No Windows runtime claim.

```bash
source ~/Godot/4.8-stable/cf-qa-env.sh
pwsh -NoProfile -NonInteractive -Command "& /tmp/cfo10w30/run-case.ps1 -QaRoot /tmp/cfo10w30 -Project '$HOME/Desktop/christ-fallow-wt/combat-polish' -Id '$id' -QuitFrames 60000 -Script res://scripts/tools/$script.gd $extra"
```

| ID | Script and options | Result |
| --- | --- | --- |
| `polish-baseline-1798048622542647738` | `verify_physical_combat -CaseArgs @('--side-recovery')` | PHYSICAL COMBAT VERIFICATION PASSED (12 checks) |
| `polish-shots-1798050261355761685` | `verify_physical_combat -CaseArgs @('--side-recovery')` | PHYSICAL COMBAT VERIFICATION PASSED (14 checks) |
| `polish-full-1798049941130603348` | `verify_physical_combat` | PHYSICAL COMBAT VERIFICATION PASSED (120 checks) |
| `polish-movie-1798050016602685923` | `verify_physical_combat -CaseArgs @('--movie-k1d')` | PHYSICAL COMBAT VERIFICATION PASSED (21 checks) |
| `polish-chief-1798050067374063860` | `verify_physical_combat -CaseArgs @('--k1e-only')` | PHYSICAL COMBAT VERIFICATION PASSED (29 checks) |
| `polish-pad-1798050119669458876` | `verify_physical_combat -CaseArgs @('--k1f-only')` | PHYSICAL COMBAT VERIFICATION PASSED (45 checks) |
| `polish-physical-1798050163502681717` | `verify_physical_combat -CaseArgs @('--k1j-only')` | PHYSICAL COMBAT VERIFICATION PASSED (26 checks) |
| `polish-hafts-1798050207144947912` | `verify_physical_combat -CaseArgs @('--k1j-weapons-only')` | PHYSICAL COMBAT VERIFICATION PASSED (87 checks) |
| `polish-blades-1798050301742345417` | `verify_physical_combat -CaseArgs @('--k1j-blades-only')` | PHYSICAL COMBAT VERIFICATION PASSED (114 checks) |
| `polish-controls-1798050371983280680` | `verify_controls_and_menu_safety` | CONTROLS AND MENU SAFETY VERIFICATION PASSED (127 checks) |
| `polish-save-1798050410701109012` | `verify_campaign_save` | CAMPAIGN SAVE VERIFICATION PASSED (430 checks) |
| `polish-ui-1798050494830539090` | `verify_campaign_ui` | CAMPAIGN UI VERIFICATION PASSED |
| `polish-ui110-1798050546606318756` | `verify_campaign_ui -CaseArgs @('--large-ui')` | CAMPAIGN UI VERIFICATION PASSED |
| `polish-prompts-1798050598619818764` | `verify_world_prompts` | WORLD PROMPTS VERIFICATION PASSED (63 checks) |
| `polish-custom-1798050644554166876` | `verify_custom_battles` | VERIFICATION PASSED (182 checks) |
| `polish-wild-1798050749368242243` | `verify_wild_bands` | WILD BANDS VERIFICATION PASSED (88 checks) |
| `polish-custom1500-1798050813800507497` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=custom-1500')` | CAMPAIGN FRAME BENCHMARK COMPLETE |
| `polish-melee-1798050848228136937` | `benchmark_campaign_frames -Realtime -CaseArgs @('--scenario=chieftain-melee','--k1j')` | CAMPAIGN FRAME BENCHMARK COMPLETE |

## Realtime wall frame times in ms

| Scenario | Build | Median | p95 | p99 | Max | Over 16.7 ms |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| custom1500 | q5b | 4.185 | 10.068 | 17.295 | 17.569 | 2/180 |
| custom1500 | combat-polish | 4.305 | 10.856 | 13.748 | 17.362 | 1/180 |
| melee | q5b | 6.568 | 11.912 | 25.323 | 54.212 | 3/180 |
| melee | combat-polish | 5.178 | 11.621 | 23.725 | 56.559 | 4/180 |

Custom 1500 had one frame over 16.7 ms. Melee still showed isolated stalls up to 56.56 ms. Neither sample establishes a sustained performance change. Profiling spikes remains a separate queue item.

## Review notes

- The final full run measured peak gaps of 8.8 mm face-up, 4.8 mm face-down and 26.0 mm on a second hit. The movie sequence measured 7.8, 6.0 and 12.2 mm respectively. Both passed the same 50 mm limit.
- World prompts reported two ObjectDB instances at shutdown. No failure marker was emitted.
- Whitespace and staged binary budget checks used an isolated Git index. Changes are uncommitted. Owner playtesting of combat feel, grips and recovery remains open. No weapon tuning was indicated by the automated checks.
- The haft and blade tests each emitted 12 null-material renderer errors. An unchanged Q5B comparison (`polish-basehafts-1798050886834246099`, same haft flags, 87 checks passed) produced byte-identical stderr. The rendering issue remains unresolved.
