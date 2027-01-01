# O2 — Cinematic controls and explicit first-camp consent

Base a0dccee4be8bbab1fa91730f4a0c3ebc1e5c2f32 (O1 cumulative S1-S5 and OR9 review); opt-in --opening-transition-review. No change to the live overhaul or the separate combat review/refactor. Existing dialogue, typography, title, story assets, animations, audio, native encounter, attack timing, damage and reward authorities retained.

## Native changes

The actual opening films have Pause/Resume scene (live pause binding or Escape), Next line (advances only to an existing authored caption boundary, including the native boss reveal), and explicit Skip scene. No forward advancement while paused except deliberate Next/Skip. No synthetic line in the silent prologue/rise; Next is disabled at the final line. The native den scene retains its stopped state/remaining rise timer and native music/reveal. Cold Continue restores the existing saved story beat, not a fabricated mid-caption time. No audio asset or dialogue text edited. The warning restores the original gameplay camera and companion transform.

First camp uses the same encounter authority, but a generic dismissal no longer makes it hostile. Actual positive Begin fight is separate from Back away (default focus); Esc, default Enter, or replacement without a choice defer safely. The optional saved deferred state persists across Continue. Leave the 16 m approach boundary (original contact 13 m + 3 m hysteresis) before the offer becomes available again. No damage or grant before explicit acceptance, no duplicate after; hostile retry remains the native saved state. With the flag off, legacy behavior is intact; a saved deferred state on this branch normalizes to the existing lesson when the flag is omitted (source reviewed; cross-process flag-off loading that specific save held). No balance changes.

## Final native checks

Godot 4.8 Forward+ Vulkan on Windows, same isolated QA input helpers, rendered. All runs enable S1-S4 and O1; O2 is withheld in legacy lanes. The normal roster additionally selects its actual avatar; the O1 crossover uses --k1j.

| Actual case | Checks | Exit | Stderr |
|---|---:|---:|---|
| o2opening-candidate-03 | 75/75 | 0 | empty |
| o2opening-legacy-03 | 59/59 | 0 | empty |
| o2liberation-candidate-03 | 217/217 | 0 | empty |
| o2liberation-normal-03 | 226/226 | 0 | empty |
| o2liberation-legacy-03 | 184/184 | 0 | empty |
| o2o1-cross-03, normal K1j | 178/178 | 0 | empty |
| o2liberation-firstperson-05 | 222/222 | 0 | empty |
| Total final selected | 1,161/1,161 | clean | empty |

Native title/creator, film pause/held Escape, exact wake dialogue including ellipses, den reveal, rescue listening, warning, first meeting and survivor lines, real Skip vs natural completion, manual/scene pause separation, old camera/HUD restoration, Continue, legacy routes, and real first-person warning with rebindable pause. Actual 1280x720 110% and 1600x900 normal UI captures inspected: controls fit, boss name/phase/Shockwave remain visible, clip and confirmation controls fit, safe retreat hint visible. Both candidate liberation roster routes exercise real modal Back, Escape, default Enter, replacement; each does not start combat, even after save/Continue. Retreat/re-entry (QA reposition, not proof of manual traversal), deliberate mouse/keyboard confirmation, native hostile retry, casualties/finish, no duplicate reward, live rebuild, companion identity and resource conservation checks pass. The existing suite uses scripted body positioning and some synthetic QA damage to exercise later gates; these are not a claim of unassisted combat or player timing.

Diagnostic failures retained: opening candidates 01/02 both 66/70 because new test expectations used ASCII apostrophe/period instead of the source's exact curly apostrophe and ellipsis. Actual runtime printed correct authored text at each boundary, pause remained true; corrected test literals without editing game dialogue. First-person diagnostic 04 219/221 because fixture attempted a POV switch after the real warning already held world/control; moved that test input before the warning and asserted real intended POV during its deliberate avatar reveal and after restoration. 05 passes 222/222. Full native evidence receipt hashes in cases.csv, raw evidence outside Git.

## Reproduction and integration

Existing Windows isolated run-case.ps1, real Forward+ Vulkan, 60Hz, one GPU, scratch APPDATA and height/out dirs. Use res://scripts/tools/verify_opening_story.gd (35000 frames), verify_first_liberation.gd (55000), verify_opening_shield_lesson.gd (25000). Case flags S1-S4 (--physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review), --opening-shield-lesson-review; O2 lane adds --opening-transition-review; normal candidate adds --normal-roster; crossover adds --normal-roster --k1j; firstperson-05 also --o2-first-person-check (verifier only). This final test-only addition does not change production runtime.

GO for isolated review; conditional integration after Big Steve's actual refactor checkpoint qualification. No default switch. No real human comprehension session, physical controller focus/disconnect or audio listening/mixing claim; named dialogue exact and native calls preserved. No new persistent scene timing. Keep existing boss mechanics and verify full manual opening/real inputs and flag-off save rollback before promotion. Remove O2 flag to retain legacy path. O3 contextual tutorial flow follows on this cumulative branch; O4 addresses one objective and wayfinding separately.
