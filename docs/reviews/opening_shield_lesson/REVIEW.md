# O1 — Shield and spear lesson, isolated opt-in review

Base: a814ec7bd158f74c257c6ccb08c54dc4f8019923 (S5, cumulative S1-S4, OR9 and reviewed predecessors). Remote overhaul verified 00523c156bde232e680bf77183fc5a41e8b3348e; no public refactor successor identified. No changes to live overhaul, combat, authored dialogue, timing, story triggers, resources, gear, saves, controls, music or original tutorial media.

## Change

Enable only with --opening-shield-lesson-review. The Shield and spear card reads the actual current controller's post-modal Look intent via a read-only getter, not the temporarily visible cursor. If needed it displays the currently bound Look key; otherwise explains the existing mode will resume. Left/right hand keycaps show the actual remapped keyboard key and LMB/RMB. The native original guard.ogv/webp is explicitly labelled first person, with distinct clip playback controls and voluntary playback in reduced motion. The larger card fits all tested resolutions and keeps the world paused during the clip. No forced POV/capture or input ownership change. All other lesson presentation remains unchanged.

## Actual final qualification — Windows Godot 4.8 Forward+ Vulkan

All three final cases used the real creator, Waking Hollow, guide Hold/Follow, F9/F10, cache pickups and native modal, route, crouch, lion cues, story completion and Skip; the unflagged comparison includes S1-S4 enabled exactly as candidate, isolating only O1. The route diagnostic reopens the exact same HUD card with native modal authority to exercise four captured/cursor and first/third person combinations, F6/F7/F8 remaps, real keyboard and mouse arm activation/release, paused/played/replayed clip, and original story lesson credit. Focus recovery calls actual native callbacks in a controlled fixture; not proof of OS device disconnect. No invented damage, timing or movement changes.

| Case | Checks | Fail | Exit / stderr |
|---|---:|---:|---|
| o1rendered-baseline-02 | 172/172 | 0 | 0 / empty |
| o1rendered-candidate-02 | 178/178 | 0 | 0 / empty |
| o1rendered-normal-k1j-02 | 178/178 | 0 | 0 / empty |
| Total final selected | 528/528 | 0 | all clean |

Each produced 10 actual engine PNGs; verified at 1280x720 and 1600x900, 100% and 110% UI scales. Visual inspection of the final screenshots confirms visible clip controls, clear remapped Look hint only when required, first-person clip label, coherent existing Iron & Oxblood style. On all four mode pairs native MouseMode was 2, solid melee ready, spear actually equipped; after closing the card keyboard and mouse arm activation and release worked, with no leaked held inputs or duplicate guard lesson credit. These are activation/release checks, not measures of hit force, new contact or combat quality.

Earlier qualification: untouched UI native 63/63 baseline; first headless diagnostic 134/150 with 16 real-input activation failures (all four modes, both sides and input methods), while card/intent/world checks passed; rendered pair 150/150 and 155/155 disproved a general gameplay regression. First rendered candidate had a partially clipped clip-transport row; corrected card height and text then reran the final triplet above. Headless physical input failures remain documented; don't use the dummy display for real captured input qualification.

Reproduction: existing isolated Windows run-case.ps1 with res://scripts/tools/verify_opening_shield_lesson.gd, --quit-after 25000, actual Forward+ Vulkan rendering, 1600x900 base. All three use --physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review; candidate adds --opening-shield-lesson-review, third adds --normal-roster --k1j too. Keep one GPU process, isolated QA APPDATA and external height/out directories. Raw receipts, logs and captures kept in scratch; no user saves committed. See cases.csv for receipt hashes.

## Handoff

GO for isolated review / conditional integration after Big Steve's refactor compatibility check. Preserve opt-in default and approved input and physical combat authority. Actual unassisted comprehension, manual controller/physical device focus, audio and wider main-PC testing remain held. Rollback: omit --opening-shield-lesson-review, or revert this isolated commit; no save schema changes. Proceed to O2 only after publication; O1 does not fix cinematic pause/skip or explicit liberation consent.
