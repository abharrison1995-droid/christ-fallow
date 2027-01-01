# O3 - Contextual lessons and optional help

Base c9c5e51186ec29bcc95abc287c36850e4b9f7b6a (O2, cumulative S1-S5 and OR9). Opt-in --opening-contextual-lessons-review. Current verified overhaul remains 00523c156bde232e680bf77183fc5a41e8b3348e; no live activation.

- The native seven lesson triggers still mark progression exactly once. By default only the guard lesson auto-pauses. The other cues appear in context, including safe optional jump, real gathering, crouch before the low lip and stand when clear. Passing the live lion is allowed; the objective no longer implies a mandatory kill.
- The existing HUD Guide offers all seven original demonstrations on demand with their original clips and bindings. Full help On/Off is a saved preference: On preserves remaining original mandatory lessons. Replays do not grant progress. Library is available during the active opening before boss engagement. No new clips, speech, audio, control changes, resource grants, AI or damage changes.
- Initial native rendered test revealed the third-person view inside a sealed rockfall when the start card was removed. A flag-only camera boom cap in the mouth sector clips inherited outdoor zoom before first control; other cave sectors and first person keep native behavior. Inspected actual before/after views (same route/camera position, not necessarily same randomized avatar).

## Actual rendered qualification

Godot 4.8 Forward+ Vulkan, same machine and isolated QA saves; seven final runs, 792/792 selected assertions, exit zero and empty stderr throughout.

| Case | Checks |
|---|---:|
| o3route-candidate-03 | 82/82 |
| o3route-legacy-03 | 63/63 |
| o3route-fullhelp-03 | 63/63 |
| o3route-normal-k1j-03 | 197/197 |
| o3opening-cross-03 | 75/75 |
| o3liberation-cross-03 | 226/226 |
| o3route-jump-04 | 86/86 |

Actual native bound movement before any modal, voluntary replay of all seven clips, Full help persist/disable, F9/F10, Hold/Follow, authored flint credits once across pack+storage, safe crouch and real W-input lion bypass without a kill. Jump diagnostic actually presses the bound key on clear Waking Hollow ground and observes airborne then safe landing without a modal. O1 both perspectives and K1j, O2 native cinematic and normal roster settlement/liberation gates were exercised cumulatively. Legacy/full-help lanes keep all seven mandatory cards. Final captures include first control and movement, normal/large clip library, crouch, optional jump and lion passage. Some existing broader opening test gates use QA positioning/damage; not a manual victory or comprehension claim.

Diagnostics: first candidate test had GDScript local inferred Variant error, fixed in verifier. Candidate 02 passed 79/79 but the initial camera view was obscured; corrected the flag-only camera cap and text toggle then re-ran final cases. Receipt hashes in cases.csv; raw logs and captures remain outside Git.

Reproduce with existing isolated run-case.ps1, --fixed-fps 60 and actual renderer. All final lanes enable S1-S4 and O1/O2. Use verify_hollow_route.gd (candidate, legacy, full help and jump), verify_opening_shield_lesson.gd (normal and K1j crossover), verify_opening_story.gd and verify_first_liberation.gd. Add O3 flag for candidate, omit for legacy, native full-help preference preset for full-help; jump case adds --o3-jump-check (verifier-only). Exact commands/log receipts preserved in scratch.

Conditional GO for isolated integration review; manual fresh run, comprehension, controller and audio checks, and Big Steve's actual refactor integration remain outstanding. No default switch. O4 addresses explicit wayfinding and native founding on the cumulative branch.
