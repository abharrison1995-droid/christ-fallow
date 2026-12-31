# B4 framework qualification
Base **`45025edf305cd34c8a1dd1ec5308df88846a7d0a`**, an exact descendant of OR9 `f3439aba23666067250afb98ee372f15d541f2c1`. The source branch and overhaul are preserved; this isolated branch changes the presentation framework and its tests only.

## Refinements
- Validate shot authoring *before* acquiring pause, camera, HUD or audio ownership: positive finite duration, target inside the tree and not queued for deletion, finite framing/FOV and optional numeric cue fields. A near-vertical or degenerate interpolated look-at offset is rejected; no unsafe auto-framing or new terrain camera solver. Reject invalid non-Node targets and ignore nonvisual items in a hide list. Shot dictionaries are privately copied so a caller cannot accidentally change active dialogue.
- Protect Skip against an already queued-for-deletion target or a camera takeover. Cancel without firing normal completion. Former camera is restored only if appropriate; another camera taking over remains current. Keep legacy den, warning, awakening and exit-listener actions in their original owners. Do not start a new authored film over an active arena intro, festival or raid parley.
- Keep the existing theme and speaker/textplates. Skip displays the actual rebind (P by default, Esc and pad B still work). Live reduced-motion changes remove zoom/shake/tint/fades and caption fade; no global preference changed outside this runtime. Existing script voice/text strings unchanged.
- A lesson without either its still or video opens as a text-only card with no empty preview panel. Existing muted videos continue looping, replay and pause; switching on reduced motion stops automatic playback and returns to the still. Explicit Play remains available. Dismissing or removing a lesson releases only the pause it owns.
- Approved music state and SFX cues remain unchanged. No new audio assets, voice recordings, title behavior, physical combat, damage, attack timing, saves or story flags. Cue restoration remains pool/state restoration, not sample-perfect audio rewind.

## Migration inventory / order
| Scene | Current owner | Decision and migration gate |
|---|---|---|
| Tainted camp challenge | hollow_story.gd / first_liberation.gd | Two actual pilots already migrated. Preserve meeting→lesson→hostile and no reward before dismissal. |
| Freed settlement survivor promise | hollow_story.gd / liberated_camp.gd | Current pilot; pending flag and rebuilding continue intact. Do not grant resources or advance twice. |
| Kou-ugh camp warning | hollow_story.gd | Next low-risk single migration candidate; owns companion temporary position and mark; test rollback on skip/unload. |
| Exit listener & Barrius release conversation | barrius_rescue.gd / opening_cavern.gd | Next; preserve light, staged release, refusal, promise, free recruitment, exact dialogue and save flags. |
| Opening possession run-in, lava transformation and blackout | hollow_story.gd | Higher-risk; temporary bodies, terrain warmup, cave handoff and no duplicate guide require separate checks. |
| Cave awakening and Kou-ugh speech | hollow_story.gd | Keep exact player text, speaker pauses, party ID, non-dismissability, initial tutorial. |
| Ash Horn reveal, phase-specific pause and ascension | ash_horn_scene.gd / opening_cavern_boss.gd | Boss phase save/music/health bar, guard and actual physical combat intact. Migrate only with separately accepted physical and save tests. |
| Arena intro | arena_intro.gd | Existing independent camera/arena state; retain exact setup/reward boundary. |
| Raid parley | raid_parley_cutscene.gd | Existing choice-bearing interaction; preserve choices and hostility order; separate qualification. |
| Festival | festival_cutscene.gd | Existing spectators, ceremony and grants; no migration until scene unload and reward tests. |
| Nine tutorial demos | hollow_lesson.gd and assets/tutorial | crouch, founding, gather, gear, guard, party, tainted, throw, travel. Existing video and live control labels reusable. Missing media remains text only. |
| Surface shrine fanfare | shrine_fanfare.gd | Effect/fanfare, not narrative shot list. Leave event timing / result UI unchanged. |

## Actual local verification
- B4 exact baseline: existing controls 61/61; default-roster full pilot route 194/194, including cold Continue and story flags. Both 30 fps pilot recordings captured from baseline.
- Candidate controls: 88/88 (61 inherited scoped assertions + 27 new checks). Invalid authoring leaves pause/camera untouched, second player denied, caller changes do not overwrite text, rebound hint fits, dynamic reduced motion, missing media text-only, explicit playback, prior manual pause, same-frame queued target loss, external camera takeover and subsequent normal completion. First attempt failed to parse a test fixture's inferred type, fixed and rerun. No candidate runtime failures in final controls.
- Separate pilot/alternate-roster receipts are captured after the candidate control gate; see final results below. No new claim of unaided victory; the route verifier stages travel and damage to exercise story boundaries.
- Existing historical OR8/OR9 legacy suite 72/308 failures and valley shield-block check remain inherited, not silently reclassified or changed. No blanket migration or physical combat qualification. Actual in-person audio listening and controller hardware remain a human review gate; synthetic pad events and music-state checks are not listening evidence. Additional terrain seeds, unusual outfits, B0/B1 combined candidate integration and extreme aspect ratios remain unqualified.

## Final receipts and integration verdict
**CONDITIONAL GO** for the two migrated pilots and reusable presentation framework on the exact OR9-derived B4 base. Do not migrate the remaining scenes without their scoped gates.

| Local case | Passed |
|---|---:|
| b4q_base_controls | 61/61 |
| b4q_base_pilots (default) | 194/194 |
| b4q_candidate_controls_r2 | 88/88 |
| b4q_candidate_pilots (default) | 194/194 |
| b4q_candidate_normal (normal roster, reduced motion and alternate input) | 202/202 |
| b4q_seeded_base | 194/194 |
| b4q_seeded_candidate | 194/194 |

Total final receipts 1,127/1,127 across seven qualified runs, of which 678 are candidate assertions (some deliberately repeated). Exit 0, explicit pass markers, no SCRIPT ERROR, Parse Error or FAIL in console/stderr. Both final footage runs use actual campaign seed 1286644817; 162 challenge + 375 survivor frames per side at 30 fps, 17.90 s. Same seed and story beats, not an absolute FPS or balance benchmark. Visual review confirms the dialogue/title layout retained, while the updated Skip hint includes the current binding. No sound in the review reel; existing project audio unchanged.

Changed files: scripts/systems/cinematic_player.gd, scripts/ui/hollow_lesson.gd, scripts/ui/story_caption.gd, scripts/tools/verify_b4_qualification.gd, scripts/tools/verify_b4_seeded.gd, this report and compact receipt manifest. No other gameplay/source assets, title, audio, story, save or damage file changed.

Reproduction (isolated appdata, Godot 4.8 Forward+, original B4 runner configuration documented in B4_CINEMATICS.md): run verify_b4_qualification.gd at 640x360; verify_b4.gd at 960x540 with and without --normal-roster; verify_b4_seeded.gd at 960x540 with --b4-movie for matched evidence. The seeded harness seeds the existing placement RNG only in the test. Base comparison uses the same temporary capture-only harness, removed afterward.

### Combined main-PC qualification — 31 December
Exact reviewed source 36dec83c5fc4a9494ede683c98fc4c621ec53deb; candidate cherry-picks a4a3823, 593b16f, 4e96acc, with OR9 already present (do not replay). All seven runs exited 0, no parse/script errors: framework 88/88, campaign 196/196 default and 203/203 normal, seeded pilots 196/196, Ash Horn 64/64, opening 61/61, save 430/430. Matched in-game rendered pilot review: textplates/Skip readable, survivor composition clear; challenge foreground character/basket partly dominates shot. Conditional GO for the two migrated pilots in isolated candidate; improve framing and conduct physical controller and human listening review before wider migration. No global migration, title/dialogue/audio/combat/rules changed by this qualification.
