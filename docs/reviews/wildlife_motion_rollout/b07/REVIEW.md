# Christ Fallow wildlife motion rollout — batch 07

**Review only.** Exact batch flag `--wildlife-rollout-b07`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Highland Diplodocus | quad | 1148 | 4726 | c551b0951a5f8ae062f81d26903a4508bcf257b230100826826132309ef9242a |
| Iguanodon | quad | 1140 | 4408 | ec91bb163186ef092e6f555f1b51f6e2e1ce71fdad80aa28564e72fe1cf1cd4f |
| Paraceratherium | quad | 1136 | 4474 | 40b910128c2241eab32275e6af109e16b066b47b6dd34fe8fbd29ced593be655 |
| Styracosaurus | quad | 1406 | 5696 | dab41fb3e1986773dee3a011e68cdffcdbd12931ba5838211e7b706c19811a21 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Highland Diplodocus | 360/360 | 0.000000 | 1.024 | 0.031 | 0 |
| Iguanodon | 360/360 | 0.000000 | 1.024 | 0.031 | 0 |
| Paraceratherium | 360/360 | 0.000000 | 1.024 | 0.032 | 0 |
| Styracosaurus | 360/360 | 0.000000 | 1.144 | 0.023 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb07cleanup_on | 192/192 | 0 | No reported assertion failures |
| wb07combat_off | 155/156 | 1 | iguanodon melee Legs_HR independent skinned triangle |
| wb07combat_on | 156/156 | 0 | No reported assertion failures |
| wb07combat_on2 | 156/156 | 0 | No reported assertion failures |
| wb07continue_off | 11/11 | 0 | No reported assertion failures |
| wb07continue_on | 11/11 | 0 | No reported assertion failures |
| wb07dynamic | 37/37 | 0 | No reported assertion failures |
| wb07fit_off | 533/536 | 1 | iguanodon idle Legs_HL visible triangle line; iguanodon idle Legs_HR visible triangle line; iguanodon walk Legs_HL visible triangle line |
| wb07fit_on | 619/620 | 1 | iguanodon walk Legs_FL impact-time actual zone and skin ray |
| wb07fit_on2 | 620/620 | 0 | No reported assertion failures |
| wb07perf_off | 44/44 | 0 | No reported assertion failures |
| wb07perf_on | 44/44 | 0 | No reported assertion failures |
| wb07refit | 36/36 | 0 | No reported assertion failures |
| wb07route_off | 44/44 | 0 | No reported assertion failures |
| wb07route_on | 52/52 | 0 | No reported assertion failures |
| wb07terrain_off | 60/60 | 0 | No reported assertion failures |
| wb07terrain_on | 60/60 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Highland Diplodocus | 5.271 | 6.932 | +1.661 |
| Iguanodon | 5.599 | 6.952 | +1.353 |
| Paraceratherium | 5.577 | 7.024 | +1.447 |
| Styracosaurus | 5.356 | 7.361 | +2.005 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base 028783336253c66a8533858a81ccd8cf71b2d029. CONDITIONAL GO all four Earthroot megafauna: Diplodocus, Iguanodon, Paraceratherium and Styracosaurus under --wildlife-rollout-b07. Previous opt-in flags and holds are isolated; original game retains all authority and no default change.

- Previously approved exact 4726/4408/4474/5696-triangle GLBs, exact original skeleton/rest/binds and marker transforms, source animation tracks preserved. No copied/reworked art, all already in review path, no initial sole corrections.
- Actual matched flat route candidate52/52 vs legacy44/44, 1440 active ticks, all four 100% supported, exact root/speed. Max planted p95 drift1.144mm/s, full posed skin minimum -1.129mm. Actual terrain60/60 each, maximum matched root difference0.137mm. Local 1/4/12 actor perf44/44 each, measured medians above. Fresh-process Continue11/11 both same disposable save and actual input approach, correct review paths.
- Source projectile533/536, three inherited Iguanodon rear marker line misses. Two observed weighted medians and dynamic grid37/37 applied nearest 3/3 centers. Initial actual candidate 619/620, one moving fore-left Iguanodon true impact skin-empty ray. Focused grid36/36 with nearest valid candidate moved FL by [0.0721715,0.1082573,0]m. No hitbox size, orientation, semantic zone, damage or GLB edits.
- Full actual final projectile **620/620**, 84 real shots,72 positives,12 deliberate misses; correct source damage, actual selected bone follows visible shaft, no false damage. 61 of72 positive exact impact segments crossed actual posed skin, 11 on same forward extension only, none entirely empty. Not perfect exact mesh contact in every trajectory, live integration required. Original armor and resistance unchanged.
- Actual final melee/attack/clip156/156, source155/156 (one Iguanodon inherited HR skin ray failure). 16 staged actual hits/four misses, original damage and knockback, one per swing. Repeated weak body arrow/death cleanup192/192 before final foreleg-only refit; body marker unaffected, eight visual cap and death removal proven.
- Actual source and candidate staged chase/attack timings and HP match, all original animations mapped: Diplodocus and Paraceratherium Attack at138, Iguanodon Attack at98/173, Styracosaurus HornCharge105 (original1.25s/1.6s cooldown, source zero windup). Actual game contact and motion authority preserved. Existing jump/other named clips as applicable are separate asset studies, no new gameplay mappings. Original reactions, attack visuals and invalid-terrain fallback still separate integration work; Big Steve should qualify full real encounters.
- Opt-in gate52/52, no prior cross-activation. All four pass tested cases, no whole-animal holds. Rollback by dropping flag/branch; no production overwrite, no merge and no push to overhaul.
