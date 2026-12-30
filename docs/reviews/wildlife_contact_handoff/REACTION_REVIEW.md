# Big Steve — Earthroot wildlife reaction continuity

## Scope and provenance

Isolated working copy from exact published Little Steve fit candidate
`303b919c08d17fd11e69b2842427e71b52f30f7b` (tree
`4bd0d048a25643216ff19542fff7653544f981e6`). The original main PC
checkout, Little Steve branches, overhaul and production selection are unchanged.
The patch is based on that exact commit, and the entire asset tree is unchanged.

This fixes the visual switch during nonlethal hits on the already active
Corsac fox and Steppe bison opt-in pilot. The existing actor still determines
damage, impulse, position, attack, cooldown, recovery, ecology and saves.
The approved Hit clip plays on its own skin, foot planting is suspended
during reaction, and the new rig remains visible until the original gameplay
state permits reacquisition of the ground anchors. When an original attack
interrupts recovery, the candidate plays the same named clip at the source
clock's normalised position. No new attacks are selected. The existing
attachment pairing remains operative; arrows stay on the visible bone.
The existing wound decal system uses the visible skeleton and keeps authored
vertex RGB rather than treating the GLB alpha as a humanoid wound-surface code.
The shader's preexisting default remains unchanged for all other models.

This is not a general rollout. The original death, riding, distance, special
states and normal attacks outside recovery retain their existing fallbacks.
A hit when the pilot was already inactive is still handled by the old actor.
There is no claim that every pose, off-axis graze or species is qualified.

## Independent main-PC evidence

Godot 4.8 stable, Forward+ Vulkan, RTX 3060 Ti, 960×540, VSync off, fixed 60 Hz
simulation, actual title-launched disposable Valley campaign. No user saves used.
The QA uses real game projectile simulation and stage-set positions, not
manually injected damage. All 36 successful arrows targeted six regions in
three poses; six above-silhouette misses were included. The 327 checks cover
correct damage, visible triangle aim, lodged shaft following, original
Hit flash, new Hit animation, continuous approved skin through nonlethal
reaction, grounded return, and preservation of imported RGB. All 327 passed.

Repeated-hit cleanup: 83/83, actual nine weak shots and finishing shot per
species including eight-projectile cap and clearing on death. Runtime extra:
37/37, terrain, unload/remount, rider, flight/fall fallback, save-load and
actual counterattack. Fox leader damage 19.9 (ticks 86,161), bison 13.9
(ticks 100,175), exactly matching Little Steve's prior report. Projectile
regression 13/13. The first development run passed 291 checks but showed
wound material bleaching; fixed before the final 327-check run and final
video. The earlier parse diagnostic and interrupted provisional suite are
not counted as final evidence.

## Visual evidence
Final reel: 198 captured rendered frames at 24 fps (2.5× slow motion
relative to 60 Hz simulation), H.264 baseline, 960×540. Four staged
examples: fox head/leg then bison head/leg. No audio. Old skin never
reappears during the tested hit reactions; the existing brief red damage
flash is intentional. The companion contact sheet shows pre-impact, flash,
hit pose and recovery. Wound RGB is preserved. No full manual playthrough.

## Handover
The combined branch already includes the reviewed patch on the exact fit revision.
Do not apply the patch a second time. The patch contains four source files and two
new QA scripts; its SHA-256 is 06e2f910b4510a2bfeba9ced6474f8c492483540e1889d5d509bcc855e8cd518.
The accompanying independently verified evidence archive SHA-256 is
3830ec966be64a60188698664a00bba3f87d0c59242b4c1fb6eaabc331ecd4d7; use
REACTION_RESULTS.csv to match final logs to the archived evidence. Check final test receipts, not historical unqualified
reports. Retain opt-in gating, existing fallbacks, no broad species activation
or changes to default branch until owner authorises the reviewed scope.

## Final regression and performance receipt

Every final run exited 0 with its pass marker and no FAIL, script, parse or
engine error lines. Totals: **908/908 checks** across seven runs (327 reaction,
83 repeated hit, 37 runtime, 13 projectile, 430 save, 9+9 matched benchmarks).

Matched live 1/4/12 actor comparison uses identical seed, camera, 50 warmup
ticks, 240 intervals per case, excluding first partial interval. Frame medians
and callback timings are measurements of the fixed-step uncapped renderer,
not a shipping FPS target. First actor x/z matched exactly in all 1,440
paired samples; all pilot actors active in measured spans.

| 12 same-species animals | Median wall frame ms legacy → pilot | Median physics callback ms legacy → pilot | 1% low FPS legacy → pilot |
|---|---:|---:|---:|
| Fox | 5.508 → 6.387 | 2.919 → 3.792 | 109.7 → 80.8 |
| Bison | 5.630 → 6.500 | 2.957 → 3.804 | 100.8 → 88.1 |

The combined grounded pilot adds about 0.85–0.87 ms median physics
callback time for twelve in these one-pair samples. 1% lows worsen;
repeat matched orders and test actual active fights/other hardware before
broader rollout. This is not an isolated measure of the reaction fix cost
and no full-crowd claim. Perf samples are travel, not sustained hits.

**Verdict:** GO to isolated two-species candidate integration review for
the requested visual fix. HOLD all default/global activation pending
remaining animation/terrain/performance and actual manual gameplay gates.
The approved model is continuous through the tested nonlethal hits.
