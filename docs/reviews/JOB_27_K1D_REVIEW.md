# Job 27 K1d · Knockdowns, deaths and getting up

**18 December 2026 · Approved by the owner** on Godot 4.8 Forward+ Vulkan, Jolt Physics, 30 velocity steps. Based on K1c at `f5637a2`, with the later design drafts at `7bfd3a5`. No art installed. **A10 is still owed.** The get-ups shown here are provisional.

## What changed

1. A Tier A fighter falls at 19.8 momentum even at full stamina. `PhysicalBody.should_fall()` also allows lower committed hits to exploit fatigue, a catch-up step or a rise. Band 1 gets no discount. Bands 2 and 3 can lower the threshold by up to 3 and 6 respectively for head and leg hits, with 80% of that reduction elsewhere. These discounts are tuning choices. Armour effects remain out of scope.
2. The same 12 Jolt bodies stay connected. The standing collision mask stays off. A fall enables capsule contact with the world and excludes nearby character capsules, which share the terrain layer. It releases the motor limits, removes standing forces and increases damping. The recovery uses the same 30 Hz drive and 60 Hz solver. No extra joints or slots.
3. After 0.9 s the sign of the chest forward vector's vertical component selects the rise. The character capsule moves toward the resting hips with collision checks and updates the spatial index. A 0.25 s blend leads into the muscle target. The provisional target plays the corresponding village death fall backwards over 1.4 s, then aims for Idle frame zero for 0.15 s. This makes the rise look like a reversed fall, especially the face-up sit-up. It does not demonstrate A10's intended hand and knee support.
4. The fighter drops guard and cancels its swing. Opponents hold attacks and cancel committed melee against the fallen target. Physical contacts can interrupt the recovery and start another fall. AI resumes after recovery with at least 0.15 s before the next attack. The Chieftain remains non-physical. Save v5 has no new fields.
5. Tier A deaths release the current body with no simulator swap. The skeleton retains the settled pose after 2 s, releasing the slot while the normal 8 s corpse timer runs. Tier B and C keep the existing death path. Falls, rises and settling deaths count toward the six-body cap.

## A10 handoff

Neither the container nor the two resources were present. Once the owner approves A10, `scripts/tools/extract_village_clips.gd --set=getup --source=<approved GLB>` maps both names to non-looping `.res` files in `moves/village/`. The rig table and recovery automatically use `GetUpFaceUp` and `GetUpFaceDown` when available. Extraction and final animation quality still need verification with the delivered pack.

## Measurements

| Check | Result in `k1d-phys4` |
|---|---|
| Live LMB + RMB Stone Spear | Band 3, UpperArm.R, impulse 38.41, HP 240 → 213.4, penetration 0.000 m |
| Face-up / face-down / interrupted rise | 161 physics frames (2.68 s) from last impact in each case, standing head above 1.35 m |
| Peak joint anchor gap | 2.14 / 2.95 / 2.11 cm respectively. Zero blowups or 5 cm stretch violations. Solver gaps are nonzero. Rendered limbs use bone rotations and retain their lengths. |
| Control | No swing or guard while down, opponent holds attack, recovered fighter commits a new swing. A 17-momentum follow-up via damage and knockback gives two catch-up steps. |
| Death | Identical chest transform at death, original chest below 0.45 m by frame 100, body freed by frame 142, no simulator |
| Save | Isolated warm save and load at frame 38 restores the same ID standing |
| 1,500 points | 52 fighters, 4 forced knockdowns in the full suite, 6 in the recording, peak 6 slots, no blowups, 0 slots after teardown |

**Tuning and reruns.** The first probe collided with its own capsule. Excluding fighters and damping the fall reduced the worst sampled gap from 6.3 cm in the first film to 2.45 cm in the final film. An intermediate battle run recorded repeated samples of a safety reset. The verifier now counts each reset once, and the exception radius covers fighters entering melee within 12 m. The full suite and movie both passed after that change. An intermediate parry missed. The final full check recorded PARRY, one recoil and unchanged Chieftain HP. The older movie now waits for the first rise before swinging again.

## Job 28 cost rule

Fresh archives of `847e305` and `f5637a2` each received the checkout's `.godot` directory. Three rounds ran in the order K1b, K1c, candidate, using `k1d-ab-{847e305,f5637a2,post}-{1,2,3}` with `-Realtime -Script res://scripts/tools/benchmark_campaign_frames.gd -CaseArgs @('--scenario=custom-caps','--warmup=45','--samples=180')`. Each cell lists the three observations in ms. Deltas compare medians. The physics ceiling is +0.50 ms. Wall median and p95 must stay inside the corresponding reference range.

| Points | Metric | K1b | K1c | K1d | Δ vs K1b | Δ vs K1c |
|---|---|---|---|---|---|---|
| 600 | Physics median | 3.381 / 3.601 / 3.484 | 4.113 / 3.965 / 4.070 | 4.069 / 3.959 / 3.945 | +0.475 pass | -0.111 pass |
| 600 | Wall median | 13.835 / 14.111 / 14.372 | 15.299 / 15.588 / 14.991 | 15.100 / 15.581 / 15.206 | +1.095 outside | -0.093 pass |
| 600 | Wall p95 | 20.282 / 22.169 / 20.295 | 22.203 / 22.932 / 23.241 | 22.507 / 23.039 / 23.665 | +2.744 outside | +0.107 pass |
| 1500 | Physics median | 7.526 / 7.338 / 7.534 | 8.056 / 8.014 / 7.858 | 8.094 / 7.947 / 7.771 | +0.421 pass | -0.067 pass |
| 1500 | Wall median | 29.851 / 28.096 / 28.785 | 30.344 / 33.816 / 31.416 | 32.906 / 33.481 / 30.974 | +4.121 outside | +1.490 pass |
| 1500 | Wall p95 | 52.397 / 40.817 / 40.017 | 44.744 / 57.167 / 42.704 | 46.558 / 62.388 / 42.621 | +5.741 pass | +1.814 pass |
| 3000 | Physics median | 5.777 / 5.673 / 5.400 | 6.232 / 6.192 / 6.211 | 6.002 / 6.426 / 6.298 | +0.625 outside | +0.087 pass |
| 3000 | Wall median | 25.267 / 24.590 / 22.621 | 27.165 / 27.694 / 27.119 | 26.546 / 26.665 / 28.046 | +2.075 outside | -0.500 outside |
| 3000 | Wall p95 | 36.080 / 34.507 / 32.759 | 35.448 / 37.069 / 36.403 | 36.946 / 36.908 / 37.851 | +2.439 outside | +0.543 pass |

All nine cases exited 0 with the benchmark completion marker and clean script checks. **The owner accepted the overrun for now on 18 December 2026.** Relative to K1c the largest physics increase is 0.087 ms. The only K1c wall result outside the range is the faster 3,000-point median. Against K1b the 3,000-point physics median exceeds the limit by 0.125 ms. Wall medians exceed the K1b range at all caps, as do wall p95s at 600 and 3,000. The cumulative cost rule is unmet.

## Verification gates

The isolated runner used the following PowerShell command with the case IDs, scripts and arguments below. Each pass required exit 0, a pass marker and no `FAIL `, `SCRIPT ERROR` or `Parse Error` in either console or stderr. Runs produced existing material warnings and exit RID noise.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id $id -QuitFrames 60000 `
  -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" `
  -Script "res://scripts/tools/$script.gd" -CaseArgs $caseArgs
```

| ID | Script and arguments | Outcome |
|---|---|---|
| k1d-phys4 | `verify_physical_combat` | PASS 86/86 |
| k1d-film3 | `verify_physical_combat --movie-k1d` | PASS 19/19 |
| k1d-parry2 | `verify_physical_combat --movie-k1c` | PASS 2/2, PARRY with 1 recoil and d=0.004 |
| k1d-g0 | `verify_npc_melee ` | PASS 30 |
| k1d-g1 | `verify_chieftain_combat ` | PASS 73 |
| k1d-g2 | `verify_held_melee ` | PASS 76 |
| k1d-g3 | `verify_held_melee --cave` | PASS 72 |
| k1d-g4 | `verify_first_person_pov --skinned-tribesman-trial` | PASS  |
| k1d-g5 | `verify_opening_cavern ` | PASS 293 |
| k1d-g6 | `verify_cave_expedition ` | PASS 161 |
| k1d-g7 | `verify_player_gathering ` | PASS 90 |
| k1d-g8 | `verify_boss_mechanics ` | PASS 63 |
| k1d-g9 | `verify_custom_battles ` | PASS 179 |
| k1d-g10 | `verify_custom_battles --large-ui` | PASS 179 |
| k1d-g11 | `verify_world_prompts ` | PASS 63 |
| k1d-g12 | `verify_campaign_ui --large-ui` | PASS  |
| k1d-g13 | `verify_audio_system --large-ui` | Exit 1, only known `KEY_F triggers javelin_throw SFX` failure. Settings fit 750×620 inside 1280×720. |

The regression batch ran during development, before the last fall damping adjustment. The physical suite and film exercise the adjusted drive. The physical suite checks two-button spear input through hit, HP and penetration, plus the existing thrust and rebind flows. K1d adds no button, hotkey or HUD control.

## Review clips

The owner set in `scratch/k1d-review/` comes from `k1d-film3` with `-GodotExtra @('--write-movie', $avi, '--fixed-fps', '60')`. Captured at 1600×900, cut with `scratch/k1-tools/k1a_cut.py` to 960×540 animated WebP at 30 fps. Reviewed the five rows of `contact-sheet.jpg`. The first four use scripted directional damage with the Chieftain standing alongside for scale. The battle injects simultaneous chest impulses into active bodies during live play.

| File | Duration | What to watch |
|---|---:|---|
| `k1d-face-up.webp` | 3.2 s | Back landing, provisional sit-up, stance |
| `k1d-face-down.webp` | 3.2 s | Front landing and rise |
| `k1d-second-hit.webp` | 5.1 s | Second impact at frame 110 of recovery |
| `k1d-death.webp` | 2.7 s | Live fall through the 2 s pose handoff |
| `k1d-custom.webp` | 4.0 s | Six falls among 52 combatants |

## Files

- `scripts/entities/` — `physical_body.gd`, new `physical_recovery.gd`, `physical_tier_manager.gd`, `human_unit.gd`, `human_unit_visuals.gd`, `unit_combat_ai.gd`, `solid_weapon_melee.gd` and `skinned_tribesman_trial.gd`.
- `scripts/tools/` — `verify_physical_combat.gd` and `extract_village_clips.gd`.
- `AGENTS.md`, [physical combat design](../design/PHYSICAL_COMBAT.md) and this review.
