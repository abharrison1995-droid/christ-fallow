# Combat phase 4 · Weapon models and the left cut

## What to review

The Dino Tooth Spear now carries a single curved, bound tooth on a shaft for a total length of 2.42 m. The 2.28 m Great Spear has a knapped flint point. Compare the grips at rest, under load and through release. The rear hand can leave the first-person frame when the shaft comes close to the eye.

**Combat north star.** The mouse still moves the arm goal. The shoulder, Jolt grip and rotating weapon supply the swing and follow-through. Both views now follow that same physical grip, point and cutting edge on K1j. The changes add no swing animation, speed cap or arrival braking. K1j remains opt-in.

## Asset brief and budget

Use distinct silhouettes, material breaks and a bright bevel for the cutting edge. The palm closes around the wrapped handle at the origin. +Y runs up the shaft and +X marks the cutting edge. Blender and Godot share the assembly lengths in `WeaponGeometry.PARTS`. The generator writes one mesh per item to `assets/models/gear/combat/`. The first-person mesh copy and handle narrowing are gone. Quick and held throws select the corresponding javelin, whose point follows the flight ray.

```powershell
& $blender --background --factory-startup --python tools/assets/generate_combat_weapons.py
```

Blender 4.5 LTS and the imported Godot meshes agree on the 250-triangle ceiling. The 27 GLBs and import sidecars total 598,394 bytes. The largest file is 24,736 bytes.

| Assembly | Length (m) | Triangles |
|---|---:|---:|
| `CRUDE_SPEAR` | 1.46 | 106 |
| `STONE_SPEAR` | 1.74 | 210 |
| `GREAT_SPEAR` | 2.28 | 210 |
| `ANIMAL_TOOTH_SPEAR` | 1.84 | 236 |
| `DINO_TOOTH_SPEAR` | 2.42 | 236 |
| `CRUDE_CLUB` | 0.74 | 154 |
| `WOODEN_CLUB` | 0.88 | 218 |
| `STONE_CLUB` | 0.96 | 218 |
| `WAR_CLUB` | 1.04 | 220 |
| `BARBED_BONE_CLUB` | 1.12 | 248 |
| `GLOOM_CLUB` | 0.92 | 220 |
| `CRUDE_KNIFE` | 0.38 | 146 |
| `CRAFTED_FLINT_KNIFE` | 0.46 | 210 |
| `BONE_KNIFE` | 0.50 | 210 |
| `OBSIDIAN_KNIFE` | 0.54 | 210 |
| `FLINT_DIRK` | 0.42 | 210 |
| `DEEP_SHIV` | 0.40 | 210 |
| `CRUDE_CLEAVER` | 0.82 | 158 |
| `FLINT_CLEAVER` | 0.87 | 222 |
| `CRAFTED_FLINT_CLEAVER` | 0.92 | 222 |
| `BONE_CLEAVER` | 0.97 | 222 |
| `OBSIDIAN_CLEAVER` | 1.02 | 222 |
| `CRUDE_JAVELIN` | 1.40 | 74 |
| `FLINT_JAVELIN` | 1.52 | 178 |
| `ANIMAL_TOOTH_JAVELIN` | 1.68 | 204 |
| `DINO_TOOTH_JAVELIN` | 1.76 | 204 |
| `BARBED_JAVELIN` | 1.62 | 178 |

## Wrist and contact

The old left hand aimed from an Euler offset without the bone’s rest transform. The new solve uses the mounted handle and puts the palm around the purchase. Both hands use the same edge convention. Rebuilding the third axis in the mirrored skeleton keeps the wrist rigid through recovery.

The first range run measured 10.3 cm of penetration on release with the longest knife. The lower arm had already returned to the simulated pose while the wrist still held the old local rotation. Recovery now interpolates from the last physical wrist in skeleton space after the body pose. The shorter dirk also grazed the wielder by 6.6 mm during the live cut. The physical point now resolves against the wielder’s capsules before the sweep is published.

## Captures and measurement

Open `scratch/p4/range5/` locally. I checked the following contact sheets against the range output.

- `models.jpg` shows all five families beside a gameplay-scale adult. `dino-review.jpg` crops the actual three spear heads for comparison. `spear-grips.jpg` compares the flint, crafted and Dino Tooth holds. The full frames are in the same folder.
- `OBSIDIAN_KNIFE0.jpg` and `OBSIDIAN_KNIFE1.jpg` show the 54 cm pair. `FLINT_DIRK0.jpg` and `FLINT_DIRK1.jpg` show the 42 cm pair. Zero is left. Each sheet includes front, side and first-person views of windup, cut, follow-through and return. The front takes deliberately miss so the target leaves the arms visible. `BONE_KNIFE-K1h-hit.jpg` records the original K1h left slash.
- `OBSIDIAN_CLEAVER1.jpg`, `GREAT_SPEAR1.jpg`, `DINO_TOOTH_SPEAR1.jpg` and `STONE_SPEAR1.jpg` show the same input against an adult target. On a lateral sweep the shaft can strike before the point. The side view can show the point beyond the target’s outline.

For K1j, hold LMB for the left knife or RMB for the right and add LMB for a required two-hand purchase. Wind up 55 px outward, then fling twice 103 px inward and 12 px down. Release on frame 56. Each of the 16 side and first-person takes registered one damaging hit. All 20 takes recorded 54 active samples each. The maximum difference from the physical grip or tip was below 0.02 mm, including the support purchase on shared grips. This measures transform agreement with the sweep. The hit test still uses surface padding.

The nearest knife point to any of the wielder’s body capsules across 78 frames per take was 18.2 mm for the dirk and 21.0 mm for obsidian. The K1h bone-knife replay measured 73 active samples, a slash and 36.5 cm minimum clearance. These are scripted samples. Unconstrained mouse movement still needs playtesting.

## Reproduction

Each ID below has the prefix `cfp4-`. Run one case at a time. Use the listed suite name and pass its flags as individual strings.

```powershell
& "$env:TEMP\cfo10w30\run-case.ps1" -Id "cfp4-range-$([guid]::NewGuid().ToString('N'))" `
  -Project "C:\Users\Typhoon v1\Desktop\christ-fallow" -QuitFrames 60000 `
  -Script res://scripts/tools/verify_physical_combat.gd -CaseArgs @('--phase4')
```

A pass requires code 0, the suite pass line and zero `FAIL `, `SCRIPT ERROR` or `Parse Error` matches in console and stderr. Existing renderer material warmup and shutdown noise remains.

| ID | Suite and flags | Result |
|---|---|---|
| range5 | `verify_physical_combat --phase4` | 126 passed |
| base-a | `verify_physical_combat` | 117 passed |
| k1f-a | `verify_physical_combat --k1f-only` | 45 passed, weapon and controller inputs |
| k1h-a | `verify_physical_combat --k1h-only` | 134 passed, grip slide, edge versus flat and bench buttons through materials and stock |
| k1i-b | `verify_physical_combat --k1i-only` | 68 passed, quick F and held mouse and key throws, launch and contact |
| pov-a | `verify_first_person_pov --skinned-tribesman-trial` | Passed, Z, HUD POV button and reticle |
| downed_combat-a | `verify_downed_combat` | 30 passed |
| tactical_combat-a | `verify_tactical_combat` | 34 passed |
| combat_feedback-a | `verify_combat_feedback` | 33 passed |
| chief-b | `verify_chieftain_combat` | 48 passed |
| k1j-weapons-b | `verify_physical_combat --k1j-weapons-only` | 87 passed |
| k1j-blades-b | `verify_physical_combat --k1j-blades-only` | 114 passed |
| equipment_system-a | `verify_equipment_system` | 470 passed, one known failure |

The first weapon pass measured 67.8 cm of War Club reach after a deep wall stop. The contact response now preserves the normal separation and projects the pin along the contact plane within the available arm length. The repeat measured 53.55 cm for the club and 53.59 cm for the Great Spear. Both stopped on Waking Hollow rock with zero measured penetration. The original 56 cm and 3 cm limits remain in place.

The equipment suite reproduced the [K1i exception](JOB_27_K1I_REVIEW.md) exactly. The War Club tap fixture reported no committed attack and 0.000 m/s against 6.630 expected. It calls the old directional tap path on foot. No change to this test or its expectation. The first throw and Chieftain runs encountered script compilation errors during development. Both were corrected and rerun under fresh IDs.

`git diff --check` passed. The unstaged budget check reported 127.32 MB at HEAD, before the 0.57 MB gear addition, and the existing repository history warning. Phase 4 awaits approval.
