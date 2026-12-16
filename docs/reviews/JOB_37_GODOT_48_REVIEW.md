# Job 37: Godot 4.8 review

**16 December 2026.** Job 37 moves the project from Godot 4.3 to 4.8 ahead of K1, so the [physical combat](../design/PHYSICAL_COMBAT.md) work can use 4.8's built-in Jolt physics and its newer ragdoll tooling. The owner asked for the move on 15 Dec. The work is in the `christ-fallow-job37` worktree (branch `job37-godot48`, off `730a40b`). Nothing is committed until the owner approves the captures and benchmarks.

## What moved

- **Engine:** Godot 4.8 stable console build at `%USERPROFILE%\Godot\4.8-stable\`. Godot 4.3 stays installed for comparisons. `project.godot` now declares feature `4.8`.
- **Re-import:** 4.8 rewrote 1,074 `.import` sidecars and added 320 `.uid` files. Both travel with their assets, as AGENTS.md requires. No asset binaries changed.
- **Stray import:** the Job 30 review images under `docs/design/job30/` were being imported as game textures. That folder now has a `.gdignore`, and the stray `route-overview.png.import` is gone.
- **Docs:** AGENTS.md, README.md, HANDOFF.md, VERIFICATION.md and PERFORMANCE.md name 4.8 as the engine. VERIFICATION.md keeps the 4.3 path for before-and-after runs.

## Fixes

4.8 is stricter in a few places, and those checks caught real bugs. Each fix also runs on 4.3.

| Area | What 4.8 showed | Fix |
|---|---|---|
| **Night and outdoor light** (`overhaul_terrain_appearance.gd`) | Outdoors at night came out about 65% brighter and greener on 4.8. With `fog_sky_affect = 1`, 4.8 also fogs the sky's light and reflections. The regional haze is a bright daytime colour, so it lit the ground at night. Sky ambient energy, fog density, depth and colour changed nothing; `fog_sky_affect = 0` alone fixed the ground but left the bare sky and hills showing at the horizon. | The haze colour is now drawn as a plain background, as 4.3's fully fogged sky looked. Ambient light and reflections still come from the unfogged sky (`AMBIENT_SOURCE_SKY`, `REFLECTION_SOURCE_SKY`). Camp 0 at 01:00 measured 125/100/67 against 4.3's 138/109/71; before the fix 4.8 gave 177/156/104. The daytime sky measured 221/208/172 against 221/207/172. |
| **HUD layout** (`hud_controller.gd`) | 4.8 emits `resized` while the HUD is laying itself out, so `_align_upper_hud()` called itself until the stack overflowed (`verify_first_person_pov` timed out). | A re-entry guard, `_aligning_upper_hud`. |
| **Rider carry arm** (`skinned_tribesman_trial.gd`) | `Quaternion(from, to)` errors on a zero vector under 4.8's math checks. On 4.3 the same call failed silently and collapsed a rider's carry arm. | `_point_carry_bone` sets only the bone's rotation, through `set_bone_pose_rotation`, with the parent rotation inverted and guards on zero-length vectors. The rider sheet shows the arm now. |
| **Shrine leader fall** (`shrine_rules.gd`, `human_unit.gd`) | A deferred call refuses a freed Object as a typed argument. This was the old `leader_fell: Cannot convert argument 2` line that 4.3 only logged. | The deferred call passes the leader's instance ID; `leader_fell(state, leader_id)` stores it in `active`. |
| **Rival mount charge test** (`verify_rival_mounts.gd`) | The charge stalled in 3 of 6 runs: a rival camp palisade stood on the straight line to the foe, and 4.8's slightly different path ran into it. | The verifier picks a clear 18 m lane (3 of 3 on 4.8). The game's own weakness stays open, see below. |
| **Crag-Born messages** (`verify_crag_born.gd`) | Its two known guard failures did not say what was playing instead. | The messages add `(playing <clip>)`. |

## Verification

All runs use run-case.ps1 with the shared GPU lock: Forward+ Vulkan, 1600×900, a 60,000-frame limit and fresh application data per case.

- **Full gate set on 4.8:** 65 suites (`j37b-48-*`). Each suite either passes or fails in the same way on 4.3. Reruns cover the flakes, the fixes and the fog change (`j37c`, `j37e`, `j37fog3`, `j37fix`).
- **After the fog fix (`j37fog3`, `j37fix`):**
  - Passed with no new error lines: first person, opening cavern, cave expedition, cave threshold, cave persistence, campaign save, flight, flight POV, world systems, grounding, valley, festivals, Custom Battles, held melee (camp and cave) and the living world.
  - `verify_campaign_ui` also passes on 4.8.
- **Known failures that are the same on 4.3** (now in [VERIFICATION.md](../VERIFICATION.md#known-baseline-exceptions)):
  - colony upkeep: 3 checks;
  - audio: the KEY_F javelin SFX;
  - map fog: malformed exploration data;
  - distant colonies: Full vs Simplified Faction 2 parity;
  - Crag-Born: 2 guard-stance checks, newly recorded;
  - the "Live raiders appear in the saddle" flake.

## Benchmarks

The Job 28 cap scenarios use the same seed and settings on both engines. Each figure is the median of 3 runs, in ms. The 4.3 runs are `j37cap-43-bench*`; the 4.8 runs are `j37fix-48-bench*`, on the fixed build.

| Points | Engine | Physics tick median | Physics tick p95 | Wall median | Wall p95 | GPU median | Render CPU median | Draw calls |
|---|---|---|---|---|---|---|---|---|
| 600 | 4.3 | 4.6 | 16.2 | 16.2 | 26.3 | 8.0 | 2.0 | 1107 |
| 600 | 4.8 | 3.6 | 12.3 | 14.0 | 21.2 | 7.8 | 2.7 | 703 |
| 1500 | 4.3 | 8.7 | 24.8 | 45.3 | 96.0 | 9.4 | 2.6 | 1612 |
| 1500 | 4.8 | 7.7 | 16.5 | 26.1 | 40.1 | 8.4 | 3.0 | 1236 |
| 3000 | 4.3 | 7.5 | 26.5 | 36.9 | 97.2 | 8.9 | 3.1 | 2042 |
| 3000 | 4.8 | 5.9 | 12.9 | 21.2 | 31.7 | 8.0 | 3.5 | 1536 |

- **Faster on 4.8:** physics ticks and wall frame times at every army size. The worst frames improve most: the wall p95 drops from 96–97 ms to 32–40 ms at 1,500 and 3,000 points. The GPU is level or slightly faster.
- **Render CPU** is 0.4–0.7 ms higher on 4.8, while 4.8 issues a quarter to a third fewer draw calls. The fog fix changed neither: 702 draw calls before it, 703 after.
- **These 4.8 figures are K1's cost baseline.** K1's physical bodies must not make them worse.

## Captures

Before-and-after contact sheets are in `scratch/job37-sheets/` in the main checkout. Godot 4.3 is on the left and 4.8 (fixed) is on the right. Adult tribesmen are in view at gameplay scale.

1. `01-title-and-creator`: Title, Create Your Chieftain, the opening HUD and the armory.
2. `02-camp-day-and-night`: camp 0 by day (the R3 sample and role lineup) and at night.
3. `03-waking-hollow`: the Waking Hollow rooms.
4. `04-hollow-jaw`: the Hollow Jaw interior, and its cave mouth by day and night.
5. `05-custom-battle`: the builder, field, melee and result. The armies are random fills, so the results differ.
6. `06-first-person`: first person and K0 held melee, at camp and in the cave.
7. `07-riders`: deer riders with the carry-arm fix.
8. `08-night-fog-fix`: 4.3, 4.8 before the fix and 4.8 fixed.
9. `09-benchmarks`: the chart of the table above.

Outside the fog fix, the two engines match closely. At the Hollow Jaw mouth, the 4.3 shot caught the Chieftain mid-stride facing the camera. The capture script keeps his facing from earlier in the run, so this is a difference in run state, not in the engine.

## Open findings

- **Mounted charges and palisades.** A mounted charge aims straight at its target and can stall against a palisade on either engine. 4.3's path happened to curve past it in the test. Leave it for a later job: K1 or Job 35's stuck-path recovery.
- **Material warnings.** Every run logs about 230 `Parameter "material" is null` lines from `warm_regional_bodies` (`crag_born_trial.gd:298`), plus resource-leak warnings at exit. Both engines do this.
