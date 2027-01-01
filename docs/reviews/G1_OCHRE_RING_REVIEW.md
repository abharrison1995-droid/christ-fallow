# G1 — The Ochre Ring implementation and qualification

**Candidate for independent review only.** One disposable unarmed 1v1 in native Grand Arena, not campaign tournament, not ladder. Isolated branch from exact M1 `53d3d0695e211d176ce38529c46cdabdb0cd91e0`; origin overhaul `00523c156bde232e680bf77183fc5a41e8b3348e`. No Big Steve refactor branch found under matching remote pattern; integrated compatibility held. Genuine `overhaul-o0` ancestry required before publication. Launch with `--gauntlet-review` and normal/default roster as desired. No changes to native physical controller, damage, timing, weapons, AI or campaign progression; native Custom Battles and Grand Arena preserved.

## What is implemented
- Separate Gauntlet entry beside Custom Battle; native Iron & Oxblood intro and Ash bout information. Native title sandbox only, explicit one level-one human, both fists and five empty gear slots, no mount, constant setup seed, native local rival stat rolls. Reject armed/invalid/flag-off launch.
- Native loading/warmup completes before release. Retry mounts a fresh disposable sandbox and increments attempt, retaining chosen POV, not campaign data. Native knockout animation and sound; reduced motion does not force finish camera rotation. Win, loss, simultaneous draw and void distinct. Result row has one exclusive action, Retry and Leave, and hides unrelated HUD; no progression or rewards.
- On leave/rematch native session teardown; no shared save write, XP, stock or gear conversion. Campaign Continue resumes exact prior progression/stock after native optional-zero migration.

## Evidence (selected local runs)
| Run | Result | Actual evidence |
|---|---:|---|
| g1-lifecycle-02 | 57/57 | normal roster, original UI, native title, warmup, win/loss/draw/void fixtures, duplicate result action, retry stats, POV, campaign bytes/time/Continue |
| g1-lifecycle-03-large | 57/57 | default roster, polished tile/entry/results, large UI 1280x720, reduced motion; same lifecycle |
| g1-flagoff-01 | 5/5 | original title and rejection of G1 launch without flag |
| g1-q3c-cross-01 | 92/92 | original campaign master and title practice, existing weapons/mounts and mixed sandbox rematch, Continue and native kit regression |
| g1-contact-05 | 32/32 | actual native mouse input, controlled stationary rival; still hold/miss/contact/release both POV |
| g1-contact-baseline-02 | 30/30 | ordinary native title sandbox, same input and distance fixture; hold/miss/contact/release both views |
| g1-capture-01 | 32/32 | diagnostic real native sampled frames, both hits and misses repeated with capture active |
| **Total** | **305/305** | qualifying selected runs; pending additional early-exit test not counted |

The terminal cases deliberately supply controlled native terminal states, not natural AI playthroughs. Contact evidence separately uses actual input through unchanged native solid controller (no `take_damage` call or hit injection). In G1: both 4 m trials 0 accepted hits/0 damage, both stationary holds 0 damage; near at measured .7404 m: FP jab one accepted BODY, 4.5732 HP; TP input one accepted BODY, 19.2391 HP. Ordinary native title sandbox same FP 4.5732 HP, one BODY, both misses zero, TP one BODY 10.9812 HP (ordinary rival random stats; not a damage equivalence claim). Actual realignment of the FP fixture using existing `_mouse_boxing` path and view angle, not a change to its solvers. Earlier FP lateral input at .74/.88 m missed in both G1 and ordinary native sandbox; demonstrably not specific to the new route, not evidence of a positive hit. Previous lazy arm controller assertion was an invalid fixture; stock equality originally omitted native zero-filled optional keys, corrected to validate existing saved quantities incl explicit nonzero 3 wooden clubs/1 deer saddle. No error suppression. All listed final runs zero exits and empty stderr.

120 rendered-frame local elapsed intervals (fixed 60 simulated frames, stationary target, no capture during sample): ordinary median 9.953ms/p95 11.708ms; G1 9.924ms/11.161ms. Approx -0.3% median; limited single paired local sample, not a full benchmark nor main-PC qualification.

## Held before broader progression
Manual full uncontrolled duel natural KO and sustained AI match balance, physical head/torso reactions and controller key remap, local relative long-run/different settings, full accessibility and audio, actual post-refactor compatibility. The two terminal fixture paths and one input hit/miss per view do not qualify all strikes or arm keys. No weapon ladder, permanent unlocks, three marks or persistence introduced. After the independent Astra review, fix real defects and present to Alex before wider ladder. No merge/push overhaul.


Capture: actual 45 frames sampled across four contact/miss clips, silent MP4 with native UI stills and explicit terminal fixture labels; SHA-256 3ff158244778fb7550473b8ebcab8e0a8808014bfb36ec2da4ae309478f8855d. This diagnostic repeated 1 accepted BODY contact in each view and zero on both misses; actual capture timing differs, not used for the performance sample. Screenshot sheet demonstrates large UI. Supplemental fresh normal-roster lifecycle04 with an early pause-to-title exit is queued at time of commit; add separate evidence afterwards, do not assume its outcome. Existing normal and large result Leave/Retry/Continue are qualified. No advancement to G2 before independent Astra review and any corrective retest.

## SHA-256 receipts
- g1-lifecycle-02 console: ed2ab52a5aca30cc8434b222ffbb68f40572bc9d260b6d3e7c3973ebc3a9dbb2
- g1-lifecycle-03-large console: 0f37b028590b7bbf41b856625c3bedbc86389eebaf736da65172d1e87e15d02d
- g1-flagoff-01 console: 5159e048ca6f0d6bcaadc279b766ba5f6574c3dcc8976d5f4e905faab1061ede
- g1-q3c-cross-01 console: e327ee72c4072148f707a372dc739f1ee4a61ea8a8c73604d58f9f1277337884
- g1-contact-05 console: 648e4e9fb1bb3ead02f6b8a124ba2a36c83c93dd4037759cd640b9dcb8b8abdd
- g1-contact-baseline-02 console: 091c1425e6e30c78c0a7c8a8d7a21cab5704ad416bebd4442b9e0700fe3d0657
- g1-capture-01 console: 6ca9bb19f39a0c432bd7568f806c0396f495838cd06250886d50ac8dd61a91b1
