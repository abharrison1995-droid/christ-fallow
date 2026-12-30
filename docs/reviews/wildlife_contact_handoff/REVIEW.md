# Earthroot contact review

Isolated branch `little-steve/wildlife-contact-review`. Review only. Keep the default route, all other species, rider work and the regional activation pass separate.

## Provenance

- Fetched `big-steve/wildlife-contact-handoff` at `6fa2e3d25c8d4fb4aea46422dc1d7c73e0011141`, tree `1e2d2520fb946fcf73a5d0ae19b8d9a41c1d64b2`. Verified the remote annotated `overhaul-o0` object `150bd4769884f0f4893150f9d305d8e1b0a690e2`, peeled ancestor `63076d15472ef99bc87475b936bdc1f862772311` with Git replacements disabled. HEAD~2 at checkout was `f0ef915c2a6da20a398dbc99ed978896981e73df`, tree `76e89c7e543a20552365b3ffb0f4d247275841eb`.
- Runtime checkpoint `b3edf9a2c60dc18d67a90a15b861afc021b439e4`, tree `107ad8f01275426b682e069d49051548e58a4473`. Subsequent changes cover QA and reporting. Asset tree unchanged at `f2846233a15894a4aea645b72c57b3287f2c9a4e`. Use `git rev-parse HEAD 'HEAD^{tree}'` and `git diff --binary 6fa2e3d2 HEAD` on the published branch to reproduce the final receipt and patch.
- Both approved files were hashed on disk and verified by the campaign probe. Root directory is `res://assets/models/regional_review/earthroot_highlands/`. Legacy bodies remain under `res://assets/models/wildlife/regional/earthroot_highlands/`.

| GLB | SHA-256 | Idle / travel | Original attack | Roam / chase m/s |
|---|---|---|---|---|
| corsac_fox.glb | df3a137f8497a553ff7e7caa6b876d503fdc290581db16fcc1d48f5b2d316beb | Idle, Walk_Grounded, Run_Grounded | Bite | 3.108 / 7.4 |
| steppe_bison.glb | 07550f1fb6dd3ede9d71cbd5383eaf823cc3c596c217cfc84bbc59efd05b21e7 | Idle, Walk, Run | Attack | 2.604 / 6.2 |

## Changes and test boundaries

The inherited Continue script used viewport event delivery. The player polls `Input.is_key_pressed` for held movement. The replacement submits W to `Input.parse_input_event`, checks the held and released states, steers camera yaw each physics tick and requires both >15 m displacement and arrival within 12 m. The title's actual Continue button loads the untouched disposable campaign in a separate profile each time. No player position writes, forced damage, save modification or movement override on this segment. This remains scripted keyboard input, with the animals placed for QA before saving.

The actor owns travel, time of impact, target, attack clip, damage, knockback and recovery. Only the two exact species and base types enter the existing flag gate. The adapter hides the original skinned surfaces while keeping the original skeleton, hit registry and projectile attachment hierarchy live. It uses a per-player loop library, symmetric heightfield normals, bounded visual turns, staggered fox steps and fallback across unsupported foot targets. The two bison front hoof reference points now come from the lowest imported vertices transformed into foot space. Their previous rest points were 73.2 and 68.7 mm above the sole. No GLB, controller, campaign, save, audio or combat edits. Existing 32 m player/camera proximity and twelve-actor update budget remain. No guarantee of fair scheduling above the cap.

Use the original [handoff](HANDOFF.md), [rollout](LITTLE_STEVE_ROLLOUT.md) and [baseline](OR9_BASELINE.md) for history. The earlier 40 quadruped and 11 experimental biped numerical passes, 11 holds and 8 deferred birds have no change in status.

## Decision for Alex and Big Steve

| Species | Production | Travelling arrow damage at the visible rig's head / body / front-left leg markers, legacy → pilot | Side-on legacy volume misses through pilot markers |
|---|---|---|---|
| Corsac fox | **NO-GO** | 11.25 / 9 / 7.2 → 0 / 9 / 7.2 | 23/72 head, 0/72 body, 34/288 legs |
| Steppe bison | **NO-GO** | 11.25 / 9 / 7.2 → 0 / 9 / 0 | 23/72 head, 0/72 body, 100/288 legs |

Keep the opt-in for review only. The physical projectile still uses the original registry. A player aiming at the new silhouette can miss. In these staged idle shots the aim is the centre of each model's hidden authored marker, with a fresh animal per shot. The centre moves between rigs. The travelling arrow resolves against the same authoritative volumes in both runs. The right column instead counts straight segment queries every five ticks during the movement reel. Neither is a user accuracy rate. High-level verifier exits alone cannot qualify these assets. Resolve the visual registration on the art/pose side and recheck moving shots, turns and attachment fit before any promotion. No registry retargeting or combat widening in this branch.

## Contact and ownership

- Cold title Continue on identical QA save SHA-256 `0a8a6a3766721ff89fde251c30121e073835d7e64420125aba85654dbbd8425b` yielded 36.3513 m actual displacement both ways. The new approved scene paths were seen in-tree with legacy skins hidden and the original paths visible without the flag. Both species IDs survived warm load. Save v5 unchanged.
- Real arrow to the authoritative body cost 9 HP in both versions for each species. A higher shot missed. The fox counterattacked on physics ticks 86 and 161 with 19.9 total leader HP lost, the bison on 100 and 175 with 13.9 lost. Remaining cooldowns matched at 0.21667 and 0.45 s. Original hit reaction, attack fallback, attached projectiles and return from the attack were exercised. The general K1i suite separately verified arrow and javelin blocking on a raised shield. The wildlife probe stages positions and projectile launches, never HP changes.
- The 0.55 m controller radii cleared a registered stone footprint at minimum centre-to-edge distances of about 0.576 and 0.573 m. These are analytic obstacle tests, not a claim of full mesh clearance against decorative rock geometry. Rider suppression uses the rider setter, airborne recovery uses a staged drop, and near teleport and 410 m unload/remount are staged separately. The death path retains its reset. No new model-specific lethal/ragdoll or saddle qualification.
- The original off/on walk tests in the handoff each failed once with zero displacement. During development the initial asymmetric recording introduced a one-tick mismatch. The final flat runs use the same draw barrier. Idle, roam, turn, stop and return each had exactly matching root positions and speeds. Active 360/360 ticks per model. Worst flat-stage persistent stance p95 drift 0.000956 / 0.001060 m/s, p99 anchor error 0.022 / 0.025 mm and p95 reach clamp zero for fox / bison. Worst flat sampled skin depth 5.42 / 0.85 mm versus 130.81 / 254.75 mm legacy. Sampled every tenth tick by baking the current skin and testing every vertex against navigation height. Legacy marker gaps use candidate calibration and are only proxies. Use the baked measurements for cross-model depth.
- Roam stance duty 34.5% / 47.8%, no all-air ticks on straight roam. The bison was entirely airborne by stance flags for 6/65 return ticks, above 5% for that segment. On reversal the visual head diverged from the original head bone by p95 0.385 / 1.194 m. On the 31.13% uphill lane active duty was 162/166 and 166/166. Sampled active skin depth 6.21 / 1.97 mm versus 163.73 / 503.89 mm legacy. Fast pursuit was active 61/80 and 76/95 samples, including fallback intervals in those denominators. On active pursuit samples stance duty 19.3% / 32.2%, persistent drift p95 about 0.001 m/s. No universal terrain, all-frames clearance or streaming guarantee.
- On the final Crown Escarpment approach the controller stopped within 0.05 m of the sampled lip in both versions. Overlay duty was 69/135 and 74/135 ticks before and near fallback. Active persistent drift p95 was 0.01638 / 0.01499 m/s, anchor error p99 0.192 / 0.183 mm, reach clamp p95 zero and skin depth 5.26 / 4.67 mm. Bison all-air fraction reached 9.46% of active cliff ticks. Both species had zero measured root and speed deltas on the paired incline, pursuit, stone and cliff traces. Legacy pose extrema vary between runs even with identical routes. These figures use the final pair only.

## Matched live campaign timing

Godot 4.8 stable 6b1d9928d, Windows Forward+ Vulkan 1.3.260 on AMD Radeon(TM) Graphics, 960×540, VSync disabled. These are second-device comparisons only. Runner default fixed 60 Hz simulation step, measured elapsed wall time without a presentation cap. No renderer draw limit, idle freeze or headless measurement. New campaigns seeded via 3719, campaign 595168218. Same camera per lane, 50 warm-up ticks, 240 frames each, first partial interval discarded. Four passes in legacy / pilot / pilot / legacy order (`wc30perfA-D`). First actor x/z traces match across all passes. Pilot active 100% of measured actor frames. The physics and idle columns bracket scene callbacks by priority and exclude work outside them, including rendering and the native physics step outside callbacks. Wall intervals include the full frame. Lows use 1000 divided by mean duration of the five slowest intervals per pooled 478 samples. Heights are average adapter heightfield lookups per tick across the group, excluding flag checks, original controller work and QA sampling. Zero adapter physics rays. Draws are observed engine totals.

| Species, count and mode | Wall median/p95 ms | Idle median/p95 ms | Physics median/p95 ms | 1% low FPS | Heights | Draws |
|---|---:|---:|---:|---:|---:|---:|
| corsac_fox 1 legacy | 13.46/19.06 | 1.63/4.60 | 4.58/7.80 | 34.2 | 0.0 | 1052.1 |
| corsac_fox 1 pilot | 12.95/16.38 | 1.62/5.02 | 4.58/7.41 | 51.4 | 8.1 | 1049.4 |
| corsac_fox 4 legacy | 13.88/18.16 | 1.68/4.09 | 4.60/7.58 | 46.3 | 0.0 | 1105.5 |
| corsac_fox 4 pilot | 13.27/17.16 | 1.56/3.65 | 4.82/7.48 | 46.9 | 32.3 | 1092.7 |
| corsac_fox 12 legacy | 15.26/21.81 | 1.59/3.51 | 5.75/9.38 | 28.4 | 0.0 | 1244.4 |
| corsac_fox 12 pilot | 15.86/20.90 | 1.38/3.91 | 7.08/10.31 | 33.5 | 96.8 | 1220.0 |
| steppe_bison 1 legacy | 13.01/17.40 | 1.70/3.75 | 4.28/7.29 | 46.0 | 0.0 | 1034.2 |
| steppe_bison 1 pilot | 12.98/16.79 | 1.65/4.05 | 4.34/7.34 | 41.6 | 7.3 | 1040.6 |
| steppe_bison 4 legacy | 13.57/17.86 | 1.64/3.67 | 4.79/7.60 | 45.8 | 0.0 | 1088.5 |
| steppe_bison 4 pilot | 14.33/18.47 | 1.56/4.08 | 5.48/8.47 | 44.6 | 29.3 | 1079.3 |
| steppe_bison 12 legacy | 14.75/19.31 | 1.52/3.52 | 5.64/8.75 | 45.4 | 0.0 | 1236.3 |
| steppe_bison 12 pilot | 15.66/19.12 | 1.33/3.24 | 7.26/10.02 | 46.4 | 88.0 | 1204.9 |

Median physics increased by 1.33 / 1.62 ms at twelve actors. Wall and low timings varied considerably across runs. The first legacy pass also overlapped a short headless QA script check. Keep the separate run results and repeat on the main machine before making performance decisions.

## Reproduction and verifier record

Windows runner at `$env:TEMP/cfo10w30/run-case.ps1`, unique case ID, explicit project, isolated application data, 60,000 frame ceiling. The runner adds the terrain directory and capture directory. After a separate headless editor import the first no-flag `--extra` case generated a disposable save. Only shader and Vulkan caches were reused in later runs. Sample commands from the worktree root follow. Substitute unused case IDs on replay.

```powershell
$r = "$env:TEMP/cfo10w30"
$qa = 'res://docs/reviews/wildlife_contact_handoff/qa'
$base = @{Project=$PWD.Path; QuitFrames=60000; GodotExtra=@('--resolution','960x540')}
& "$r/run-case.ps1" @base -Id testEarthA -Script "$qa/inspect.gd" -CaseArgs @('--extra')
$save = "$r/testEarthA/Godot/app_userdata/Christ Fallow/christ_fallow_save.json"
& "$r/run-case.ps1" @base -Id testEarthB -Script "$qa/continue.gd" -CaseArgs @('--wildlife-contact',$save)
& "$r/run-case.ps1" @base -Id testEarthC -Script "$qa/inspect.gd" -CaseArgs @('--wildlife-contact','--film')
& "$r/run-case.ps1" @base -Id testEarthD -Script "$qa/inspect.gd" -CaseArgs @('--wildlife-contact','--bench')
& "$r/run-case.ps1" @base -Id testEarthE -Script res://scripts/tools/verify_regional_liberation.gd -CaseArgs @('--wildlife-contact','--normal-roster')
```

Repeat with and without the wildlife flag. Only the Continue probe takes the disposable save as its last argument. For paired traces set `$env:D=$r`, then use `python .\docs\reviews\wildlife_contact_handoff\qa\compare.py <legacy-id> <pilot-id>`. Use `stats.py` with benchmark IDs for individual timings. Capture both flat runs at the same render barrier. Frame sequences stay in scratch. Encode two 60 Hz takes in order at 24 fps with H.264, TV-range yuv420p and faststart. The review MP4 has 288 frames, 960×540, no audio, 2,402,271 bytes and SHA-256 `b15dd8367272fffad5a26b2dc27fe05413c9148ced4f1724db0261ff09cf6131`.

Case suffixes below share prefix `wc30`. Original suites use `res://scripts/tools/verify_<suite>.gd` with the wildlife flag. A pass requires exit 0, the suite marker and zero FAIL, SCRIPT ERROR or Parse Error lines across both streams. The compiled review preserves commands, exit codes and both streams. Gameplay cases are staged QA from the title or the original suite's campaign setup. No full unassisted opening, physical controller, mounted playthrough, ad hoc combat playthrough or main-PC performance claim.

| Case | Suite / options | Outcome |
|---|---|---|
| regional / normal | regional_liberation, then --normal-roster | 334/334 and 341/341 |
| story / hollow | opening_story, hollow_route | 59/59 and 63/63 |
| ash | ash_horn_scene | 63/63 |
| wildlife / save | living_wilderness, campaign_save | 56/56 and 430/430 |
| boss | boss_mechanics | 64/64 including Leviathan shield |
| k1i / k1j | physical_combat --k1i-only, --k1j-only | 77/77 and 26/26 including shielded zero damage for arrow and javelin |
| road | road_review | 18 models, 504 seams, 0 failures |
| ref / film | inspect, then --wildlife-contact --film | 9/9 and 13/13 |
| perfA–D | inspect --bench | 9/9 per pass |
| ashNormal / legacy | ash_horn_scene --normal-roster, opening_cavern | 65/65 and 367/367 |
| projectiles2 | projectile_impacts | 13/13 |
| mixed | variant_save --mixed-roster | 6/6 |
| approach / fallback | continue, pilot then legacy | 9/9 each |
| edgeB / edgeA | inspect --extra, pilot then legacy | 37/37 each, aimed-shot diagnostics held separately above |

The tested harness checkpoint is `0d1170239b0c07e4cb5837b3716a0ed2f2bc7ca3`, tree `a1bd6def4dcd4a0c19cb8cf1987e82dcd793b267`. The run commands reflect the then-current dirty checkout during iteration. The early boss and projectile checks started before the runtime commit was recorded. Projectile checks were repeated. Later changes to the verifier concerned the obstacle and aimed-shot cases.

### Failures and exclusions

- The archived baseline includes one intermittent Valley projectile guard failure in 64 checks and a separate machine's 72/308 opening failures. Neither reproduced in the final Windows checks. No fix claimed.
- Initial combined editor/script import was stopped after autoload errors. Standalone headless editor import succeeded. A scratch skin probe ran before binding and two preliminary QA type errors were corrected before use. These are setup diagnostics.
- `plus` and `minus` each failed 1/29 because the initial selector found no cliff approach. `cliffB/A` then returned success but a transverse slope sent both versions downhill with zero active overlay ticks. Excluded those cliff results. Final selector samples both gradients and requires arrival and actual pilot duty. The shared slide on that steep face is still possible.
- `variants` failed 1/6 when launched without --mixed-roster. Both warm and cold identity checks passed even in that run. The corrected invocation above exercises all three sets. No roster defaults changed.
- `new` and `old` were preliminary captures before hoof calibration and matched draw timing. `off/on` and `oldextra` establish the initial Continue fix and disposable save. They are excluded from final movement and performance numbers. All evidence is local scratch, with no personal saves included.
