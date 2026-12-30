# LS-A3 | Regional motion compatibility: integration review
30 December 2026 | Pinned source 00523c156bde232e680bf77183fc5a41e8b3348e

**Do not bulk-switch playback yet.** This is a read-only integration aid, not a project modification or a claim of live game testing.

## Confirmed inventory
- 70 species (20 Sunbough Forest, 20 Earthroot Highlands, 20 Splitstone Canyon, 10 Crown Peaks); 424 preserved + 282 added = 706 named clip rows. Compared the actual prior Godot 4.8 import logs across original, LOD0, LOD1 and LOD2 (280 matching name sets); verified 70 final LOD0 GLB SHA-256 hashes. Each new clip is listed with actual imported name, source raw name, length, loop flag, authored visual contact proposal, and exact rig features.
- Source contracts: scripts/entities/wildlife_entity.gd lines 99-105, 320-336, 879-905, 1040-1100, 1290-1329; scripts/core/regional_wildlife_catalog.gd (regional identity, tier and base archetype); GameData.WILDLIFE_DATA (speed, attack windup and defaults). Prior import logs and manifests included in this pack.
- Existing LOD inventory not a promise runtime LOD swaps are wired or qualified. All proposed clips are opt-in visual candidates. No live world, save, AI, damage or runtime physics tests were run for LS-A3. Prior isolated Godot playback/skin validation remains the evidence.

## Issue 1: arbitrary attack clip selection
At base _mount_visual() takes alphabetically first clip not in REGIONAL_NON_ATTACK_CLIPS. This currently picks 27 newly introduced clips in place of the existing selector (all 27 previously lacked their fallback clip). Of these 20 are not strike animations, e.g. Alpine Chough FlightLoop, Giant Pika Jump, Fernback Brachiosaurus Run_Grounded, Heterodontosaurus EvadeHop, Microraptor GlideLand. The other seven are newly possible defensive/special strikes, not authority to enable behaviour. This is a static prediction if assets are imported under the same selector and an attack path is invoked, **not a report that passive/ambient animals presently initiate combat**. In particular a looping selected clip may remain as current attack and block ordinary locomotion updates until stopped.

**Integration rule:** explicit region/species and state map; preserve source selector fallback for live legacy mode; no arbitrary first clip. Use exact names and verified looping flags, validate missing name to safe existing state/fallback. Do not promote ambient or skittish prey to attackers, or passive grazers to territorial predators. Keep Death and Hit separate. Jump, Pounce, JumpAttack, TalonStrike, FlightLoop, Glide and ecological motions each remain opt-in preview until their own locomotion/AI gate. Regional actors inherit base type but _nests_in_wild requires a non-regional entry: do not assume new flight loops activate real flight. No new mount profiles.

## Issue 2: locomotion selection and speed
Existing code chooses Idle at <=0.3 m/s, otherwise Walk/Slither/Swim, then Run only if actual horizontal speed >= 0.72*archetype speed and exact Run exists. Crossfade 0.09s, and locomotion playback rate clamp(v/(0.75*archetype_speed), 0.5, 1.5). New Grounded names are not automatically selected. Controller owns world translation.

134 local pose-speed estimates attempted; 131 usable (70 walk / 61 run). Column rates assume a unit-scale GLB and ordinary roam 0.42*base speed / chase 1.0*base speed, NOT a measured game-world velocity. 66 walk and 50 run proposed clip comparisons exceed legacy 0.5–1.5 rate bounds at those target speeds; do not try to fix by simply playing at 5x–12x. First measure actual world-space mesh scale and foot velocity per controller physics tick. Match gait stride or speed by authoring a species-appropriate visual cycle or using the currently proven gait. Do not change balance here.

Use the local median and middle 50% range in the matrix as a seed, not a physical contact measurement; lower-leg proxies where rig lacks foot bones are more uncertain. Preview an initial range of 0.75–1.25 times the local seed, match actual velocity and cadence, compare in-world foot drift at identical speed. Keep original 0.09s blend as comparison, optionally try 0.12–0.18s phase-matched blend in sandbox. Test idle -> walk -> run -> walk -> idle, turns, slopes, stop, Hit/Death interruption and LOD transitions. World pose and source collision unchanged until approved.

## Two-species sandbox (not implementation)
| Species | Proposed visual names | Local walk/run seeds | Inherited controller speed | Proposed contact cue |
|:--|:--|:--|:--|:--|
| Corsac Fox | Idle, Walk_Grounded, Run_Grounded, Bite_Grounded | 0.251 / 0.782 m/s; 3.108 roam / 7.4 chase at unit scale would require 12.38x / 9.46x | WOLF 7.4 m/s | Bite_Grounded visual contact ~0.499s of 1.04s |
| Steppe Bison | Idle, Walk, Run, HornCharge_Grounded | 1.138 / 5.373 m/s; 2.604 roam / 6.2 chase at unit scale 2.29x / 1.15x | BOAR 6.2 m/s | HornCharge_Grounded visual contact ~0.653s of 1.36s |

Fox is the useful stress test: maintain existing movement, begin with exact old vs new trace, record world drift/cadence and avoid high rate. Bison is the useful heavy control: retain current Run, test grounded horn animation on existing defensive trigger only. Both inherit 0s attack windup at base; current damage can precede the visible contact cue. Do not change damage timing or bind visual contact as damage events in this pass. Capture at minimum 10 identical flat-ground and slope repetitions per state, both perspectives, explicit clip/report, root world displacement, planted foot drift, perceived motion, hit/recovery + existing health outcomes. Only after the two pass and Alex approves, expand by rig/ecology family. Per-species jaw, wing, foot and lower-limb names are in species CSV; verify actual body/contact/wing terrain clearance by species.

## Pack
- Species matrix CSV: one row per 70 animals, identity, exact clip selection, inherited rates/timing, pose seed ranges, LOD SHA, rig limitations.
- Clip matrix CSV: 706 rows, imports/loops/durations, source vs new, visual contact proposals only.
- Selector risks CSV: 27 newly selected clips (20 noncombat + 7 defensive or special).
- Summary JSON, exact pinned source snapshots, prior motion manifests/import logs, seed values, matrix and seed scripts. No GLB files duplicated and no repository writes. Matrix reproduction uses the verified prior art GLBs if available; rows themselves are fully self-contained.
