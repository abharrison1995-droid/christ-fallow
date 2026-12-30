# Earthroot wildlife contact fit - Little Steve personal follow-up

**Review only; no global activation.** Continues the previous clean published wildlife review at e3e6587e3e3701946bf09f62c701e27326c5c785 (initial Big Steve base 6fa2e3d25c8d4fb4aea46422dc1d7c73e0011141; genuine O0 ancestry verified). The Astra worker hit usage while the targeted fit QA was failing an incorrect typed node lookup. Its incomplete runtime work and exact original QA were preserved before personal changes. The active checkout and overhaul remain untouched.

## Scope and implementation

- Exact reviewed GLBs: corsac fox SHA-256 df3a137f8497a553ff7e7caa6b876d503fdc290581db16fcc1d48f5b2d316beb; steppe bison SHA-256 07550f1fb6dd3ede9d71cbd5383eaf823cc3c596c217cfc84bbc59efd05b21e7. No mesh/GLB, rig, source clip, save schema or stats edits.
- The prior agent now binds all six visible-rig markers under the existing opt-in pilot. Pair using matching marker name and BoneAttachment name/bone, not import order. When the visible model is active, queries use its actual animated markers rather than the hidden legacy rig. When not active, existing legacy hit queries remain authoritative. Damage multipliers, contact timing, controller, current attack selection, enemy AI, player mechanics and saves are unchanged.
- The agent's QA originally matched a non-mesh BoneAttachment3D instead of a MeshInstance3D. I corrected the typed lookup and tested genuine game-launched arrows. The initial 40-tick recovery expectation was too short after moving contact; the actual original movement/recovery ran naturally, until the existing pilot gate reopened. No runtime timing or recovery logic was changed.
- Expanding the test from head/body/front legs to both hind legs uncovered an inherited fox hind marker centerline offset (the unchanged legacy test has five visible-triangle failures). Fox's two **opt-in runtime marker centres only** are now fitted to the inverse-bind bone local median of vertices with >55% total Hind.L/R weight, 204 and 210 points. Local centres (m): L=(0.0178,0.0925,-0.0109), R=(-0.0256,0.0701,0.0245). Marker dimensions, rotations, bone names, hit-zone classes and the original GLB markers remain intact. Bison marker positions remain unmodified.
- Transfer projectile attachment using the paired bone-local coordinate frame at actual impact, not the old offset of an approximation box. This keeps original reaction and projectile ownership, limit and cleanup semantics. During hit, the original reaction rig is intentionally visible; the approved pilot model returns when eligible. This is a visible fallback rather than a single continuous new-skin reaction.
- A contact returns the existing zone, no new damage/timing. The fitted markers are oriented approximate hit volumes, **not exact animated mesh collision**, and can still be broader than fur/skin in untested edge cases. The verified independent visible triangle ray tests are centerline aim samples plus clear above-silhouette misses, not exhaustive geometry intersection. Wider weapon/projectile trajectories, every pose, dense battle and all other species still require qualification.

## Actual contact
Live wildlife QA used existing game projectile simulation, isolated disposable campaign save and fixed 60-Hz Godot Forward+ with actual clips/frames, rather than calling damage directly. 42 test shots (36 hits plus six deliberate misses), six named regions in three poses, from side or oblique angles. All 255 checks passed. Actual hit deltas unchanged: head 11.25 HP, body 9 HP, legs 7.2 HP, miss 0 HP. Independent deformed-skin triangle crossing checked at launch, and arrow shaft ownership, original hit reaction, reactivation, frame-local marker envelope and bone-local transform observed through movement. Maximum fitted marker boundary discrepancy 0.0111 mm. Moving hits naturally restored the pilot at first ticks 124 fox (~2.07 s) and 151 bison (~2.52 s); the unchanged source reaction remains authoritative in the meantime.

Separate repeated-hit test: 83/83, nine real weak body shots and a real finishing shot per species; all arrows follow the active visible rig, eight-visual cap confirmed, death clears all previous embedded shafts. Legacy focused original 183/183 for head/body/front legs/misses, expanded legacy 250/255 because its hind centreline checks include five visible-triangle misses inherited from before this change. No changes to legacy rig markers or default behavior. The fitted candidate full 255/255 is the corrected result.

## Reproduce / review
Use an isolated user data profile and existing QA runner. See exact command receipts and logs in the evidence ZIP. The final test scripts are:
- qa/fit_boneframe.gd (six regions, three poses; optional --film for recorded head/front-leg sequences; --wildlife-contact is the candidate flag)
- qa/fit_cleanup.gd (capacity and removal)
- qa/calibrate_fox_hind.py (read-only GLB-derived positions and SHA-256 validation; accepts path to approved fox GLB)
- qa/inspect.gd --extra and qa/continue.gd (contact and load/approach).
QA projectile regression, boss, wildlife and save runs are listed in test-results.csv. Measurements are local Radeon PC fixed-step/render comparison, not Big Steve performance or crowd scale. See final performance section and captured reel.

## Decision
Use the opt-in review branch and exact candidate only; Big Steve owns integration. No default activation, no merge, no push without Alex's separate approval. Do not promote all 62 grounded wildlife or birds from these two species. Broader terrain, moving hit selection across all attack poses, higher zoom/camera fit, melee edge cases, production performance and the intentional reaction-model fallback need integration approval.

## Final validation receipt (20:47 UK, 30 Dec 2026)

| Run | Outcome |
|---|---|
| lsfitfinal_on - actual six-region aim, near misses, visual triangle, attached arrows and recovery | 255/255 |
| lsfitcleanup_final - repeated actual weak shots, limit, death and removed shafts | 83/83 |
| lsfitreg_projectiles | 13/13 |
| lsfitreg_wildlife | 56/56 |
| lsfitreg_boss | 64/64 |
| lsfitreg_save | 430/430 |
| lsfitperf_off / lsfitperf_on | 9/9 each |
| lsfitcontact_final - extra terrain / stone / cliff refusal / actual campaign save-load | 37/37 |
| lsfitcontinue_on / lsfitcontinue_off - cold Continue and held-key approach | 9/9 each; identical 36.3513 m player path |
| lsfitreg_k1i / lsfitreg_k1j - physical combat | 77/77 + 26/26 |

Post-fit matched one-pair local performance recorded 239 samples per count and species after warmup:
- 12 foxes, median physics 5.463 ms legacy -> 7.158 ms fitted (+1.695 ms).
- 12 bison, median physics 5.564 ms legacy -> 7.526 ms fitted (+1.962 ms).
These include the existing pilot's grounding work; they are not an isolated measurement of the marker changes. No absolute FPS or scale claim, and no full battle/large-crowd qualification.

The previous review's head/body/front-leg test blocker is resolved; the expanded six-region centreline sample set also passes. The old unshifted legacy marker geometry still has five inherited empty-centreline probe cases: legacy remained unchanged by design. The candidate marker boxes are not an exact skinned mesh collision surface. Do not claim every off-axis graze or all production conditions are resolved.

**Recommendation:** GO for Big Steve to review the opt-in two-model fit; HOLD default activation and broader wildlife rollout pending his actual production review. The source pause/reaction fallback still switches to the legacy visual, restored to the fitted model when the original state becomes eligible. This is intentional in the inherited pilot and remains a separate visual polish opportunity. All test saves were isolated.
