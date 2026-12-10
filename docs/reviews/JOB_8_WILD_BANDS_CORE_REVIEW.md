# Job 8 Wild Bands core

**Frame-time exception (provisional).** Job 8 matches the `d92ac9e` baseline miss: both builds exceeded 16.7 ms on 38 of 180 frames of the band crossing. The owner confirms or rejects this exception in [playtest Session 8](../PLAYTESTS.md#8-wild-bands). The benchmark still reports the raw result and exits 1 when any sample exceeds the target.

## What changed

- Crown Ridges seeds six bands and four reserve sites in each of its eight regions. Homes follow equal-area sectors, with clearance from settlements, roads and landmarks. Home bands start with two or three members and the Waking Hollow opening keeps exterior recruiting on hold.
- Peaksmen have an appended lineage ID and use the existing Crown Peaks models and portraits. Their creator entry stays hidden until Job 12 supplies their own bodies.
- The campaign materialises members within 250 m of the Chieftain or camera and releases them beyond 300 m. Active combat, a nearby wary reaction, a pending food offer and a subdued member keep their live actors. Regional mesh merging runs during campaign loading, rig files prefetch before approach, and rig creation and removal are paced across frames. The v5 band records retain stable IDs, health, levels and appearances across streaming and reloads. A legacy v5 save seeds the records on its first load with this build.
- Bands forage at NPC-only patches, rest, converse, react to weather and sleep. Wary bands face the Chieftain, friendly members nod and get a first-offer recruitment bonus, and hostile bands defend their home after the Peace Buffer expires. Recruiting or delivering a member to a Healing Shack removes that member from their band.

## Verification

Run from the project checkout with the Windows Forward+ runner. Use `-QuitFrames 60000` for both cases.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id job8-core -Project (Get-Location).Path -QuitFrames 60000 -Script res://scripts/tools/verify_wild_bands.gd -CaseArgs @('--capture-review')
& "$env:TEMP\cfo10w30\run-case.ps1" -Id job8-crossing -Project (Get-Location).Path -QuitFrames 60000 -Script res://scripts/tools/benchmark_campaign_frames.gd -Realtime -CaseArgs @('--scenario=wild-bands','--samples=180','--warmup=180')
```

| Case | Exit | Evidence |
|---|---|---|
| `job8-wip-6816-core` | 0 | `WILD BANDS VERIFICATION PASSED (54 checks)`. Drove Interact recruitment, F9, F10 and title Continue. Checked the held opening, distance and camera streaming, disposition, regional rosters and v5 migration. |
| `job8-wip-6816-crossing` | 1 | All 48 bands recorded. `peaks:4` streamed out and all five `peaks:5` members streamed in during the 49.0 m traversal. The frame budget was missed on 46/180 frames. Wall median 14.763 ms, p95 20.805 ms, max 80.684 ms. |
| `job8-d92-crossing-control` | 0 | `CAMPAIGN FRAME BENCHMARK COMPLETE`. Replayed the same 49.0 m segment with the original `d92ac9e` campaign. The route exceeded 16.7 ms on 38/180 frames. Wall median 14.841 ms, p95 18.426 ms, max 21.570 ms. |
| `job8-prefetch-crossing` | 1 | Rig file prefetch reduced the longest frame to 53.009 ms. The threshold was exceeded on 27/180 frames. Wall median 14.547 ms and p95 18.222 ms. |
| `job8-warm-body-crossing` | 1 | The same band crossing with regional mesh merging moved into campaign loading. The threshold was exceeded on 38/180 frames. Wall median 14.531 ms, p95 19.974 ms, max 24.589 ms. |
| `job8-warm-body-core` | 0 | `WILD BANDS VERIFICATION PASSED (55 checks)` after rig prefetch and mesh warm-up. Includes the normal camera capture and an eye-level capture with the Chieftain for scale. |
| `job8-final-verify_campaign_save` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED (400 checks)`. |
| `job8-final-verify_skinned_lineages` | 0 | `SKINNED LINEAGES VERIFICATION PASSED`. The suite does not emit a count. |
| `job8-final-verify_opening_tutorial` | 0 | `OPENING TUTORIAL VERIFICATION PASSED` (101 `PASS` lines). |

A separate placement probe seeded 24 campaigns. Each produced all 48 homes and 190 of 1,008 outer bands were hostile (18.8%).

The first candidate World Systems run exposed an ordering difference for the new forage patches after v5 reload. New campaigns now create those patches in saved ID order. The isolated seed 147 probe preserved all 423 resource positions and rotations on both warm and cold restore. The full rerun `job8-world-after-forage-order` exited 0 with `O7 WORLD SYSTEMS VERIFICATION PASSED (277 checks)`.

The first candidate Solid Props run missed the felled-stump walk once. Both the unchanged baseline `job8-control-solids-2` and the candidate retry `job8-retry-solids-2` exited 0 with `SOLID PROPS VERIFICATION PASSED (51 checks)`. The candidate diagnostic also passed 51 checks and recorded zero body contacts during the stump walk. The initial miss did not reproduce.

The baseline checkout ran the following suites before the matched crossing control. Counts come from the suite marker or its individual `PASS` lines.

| Baseline suite | Exit | Pass marker | Checks |
|---|---:|---|---:|
| `verify_player_gathering` | 0 | `PLAYER GATHERING VERIFICATION PASSED` | 88 |
| `verify_solid_props` | 0 | `SOLID PROPS VERIFICATION PASSED` | 51 |
| `verify_standing_gate` | 0 | `STANDING STONE GATE VERIFICATION PASSED` | Unreported |
| `verify_world_systems` | 0 | `O7 WORLD SYSTEMS VERIFICATION PASSED` | 277 |
| `verify_campaign_save` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED` | 400 |
| `verify_campaign_ui` | 0 | `CAMPAIGN UI VERIFICATION PASSED` | 164 |
| `verify_campaign_ui --large-ui` | 0 | `CAMPAIGN UI VERIFICATION PASSED` | 164 |
| `verify_world_economy` | 0 | `WORLD ECONOMY VERIFICATION PASSED` | 57 |
| `verify_travelling_groups` | 0 | `TRAVELLING GROUPS VERIFICATION PASSED` | 59 |
| `verify_distant_colonies` | 0 | `DISTANT COLONIES VERIFICATION PASSED` | 40 |
| `verify_raid_types` | 0 | `RAID TYPES VERIFICATION PASSED` | 77 |
| `verify_living_wilderness` | 0 | `ALL 49 LIVING WILDERNESS CHECKS PASSED` | 49 |
| `verify_living_valley` | 0 | `ALL 31 LIVING VALLEY CHECKS PASSED` | 31 |

The 40-day baseline pacing invocation was stopped because its requested span exceeds the 60,000-frame limit.

### Final tree reruns (10 Dec)

These ran on the committed tree after the last verifier fixes. `verify_crag_born` now passes explicit fixture appearances, and `verify_living_tribe` checks both genders for every elder-portrait catalog entry.

| Case | Exit | Evidence |
|---|---:|---|
| `job8-fin-verify_campaign_save` | 0 | `CAMPAIGN SAVE VERIFICATION PASSED (400 checks)` |
| `job8-fin-verify_skinned_lineages` | 0 | `SKINNED LINEAGES VERIFICATION PASSED` |
| `job8-fin2-verify_living_tribe` | 0 | `ALL 150 LIVING TRIBE CHECKS PASSED`, including all 68 elder portraits |
| `job8-crag-born-fixed-fixture` | 0 | `verify_crag_born` with the explicit fixture appearances |
| `verify_opening_tutorial` (11 runs) | 0 on 7 | 3 runs stopped at "Shaman's Healing Shack built at Level 1", which also failed 1 of 3 runs on clean `d92ac9e`. One run failed from the subdued-feral delivery onward. Neither is fixed; [VERIFICATION.md](../VERIFICATION.md#known-baseline-exceptions) records both. |

### The guided pacing run (`verify_o4b_pacing`)

The 3-day guided pacing run ended on Day 2 or 3 with the Chieftain dead on Job 8, but reached Day 4 on `d92ac9e`. A trace (`scratch/job8_pacing_trace.gd`) logged every Chieftain hit and every harness Interact. The cause is older than Job 8:

- The guided harness never sleeps. By the afternoon of Day 1 the Chieftain is exhausted (`hours_awake` 24), so every gather after that is refused. The harness keeps teleporting the Chieftain to the same loose-stones pickup and pressing Interact, and the tribe stays at Level 1 with 98 XP and one member on every build.
- On Day 2 an animal raid reaches the camp. The idle Chieftain stands at the pickup and takes about 10 HP a hit from a wolf and two boars until they die.
- On seed 1071741608 the same thing kills the Chieftain on `d92ac9e` (`job8-fix-trace-base`, dead at 15:00 on Day 2) and on Job 8 (`job8-fix-trace-1`, dead at 15:51). No band lives within 770 m of the camp, and no feral or band member touched the Chieftain.

Whether the run exits `0` depends only on whether the raid finds the idle Chieftain. [VERIFICATION.md](../VERIFICATION.md#known-baseline-exceptions) records it as a baseline exception.

## Try it in Session 8

After leaving the Waking Hollow, find a home-valley band and a Peaksmen band. Revisit the same members after leaving the area. Offer food with Interact after founding the tribe and reaching Tribal Level 2. Meet a hostile band after the Peace Buffer, then save and reload near a member. The full sequence is in the [end-of-queue playtests](../PLAYTESTS.md#8-wild-bands).
