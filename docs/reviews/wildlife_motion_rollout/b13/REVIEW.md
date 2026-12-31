# Christ Fallow wildlife motion rollout — batch 13

**Review only.** Exact batch flag `--wildlife-rollout-b13`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Cryolophosaurus | biped | 1006 | 5088 | 8dcb633d60d32dccd7f913f04bc6980754de4601f67deed067af86fa20761c96 |
| Albertosaurus | biped | 998 | 5454 | 335f0a15bd979964816312ab5657ecdcefbff828a6249d1ff00ba447ef594551 |
| Pachycephalosaurus | biped | 958 | 4640 | 3bb0aa37f3327ffeebdb2849913d5e228227d31f506e7103af9f15543f339ba3 |
| Acrocanthosaurus | biped | 1014 | 4732 | 23f4159acda7a550c2dbc9bde62d142eae33df79b03cdf76ac3c913ca648ced8 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Cryolophosaurus | 360/360 | 0.000000 | 1.144 | 0.020 | 0 |
| Albertosaurus | 360/360 | 0.000000 | 1.144 | 0.021 | 0 |
| Pachycephalosaurus | 360/360 | 0.000000 | 1.156 | 0.019 | 0 |
| Acrocanthosaurus | 360/360 | 0.000000 | 1.132 | 0.025 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb13cleanup_off | 215/215 | 0 | No reported assertion failures |
| wb13cleanup_on | 152/215 | 1 | crown_peaks/cryolophosaurus repeated body zone; crown_peaks/cryolophosaurus real weak damage; crown_peaks/cryolophosaurus repeated body zone; crown_peaks/cryolophosaurus real weak damage; crown_peaks/cryolophosaurus repeated body zone; crown_peaks/cryolopho... |
| wb13cleanup_on2 | 215/215 | 0 | No reported assertion failures |
| wb13combat_off | 176/180 | 1 | cryolophosaurus melee Legs_HR independent skinned triangle; albertosaurus melee Legs_HR independent skinned triangle; pachycephalosaurus melee Legs_HR independent skinned triangle; acrocanthosaurus melee Legs_HR independent skinned triangle |
| wb13combat_on | 176/180 | 1 | cryolophosaurus melee Body zone; albertosaurus melee Body zone; pachycephalosaurus melee Body zone; acrocanthosaurus melee Body zone |
| wb13combat_on2 | 180/180 | 0 | No reported assertion failures |
| wb13continue_off | 11/11 | 0 | No reported assertion failures |
| wb13continue_on | 11/11 | 0 | No reported assertion failures |
| wb13dynamic | 75/75 | 0 | No reported assertion failures |
| wb13fit_off | 542/559 | 1 | cryolophosaurus idle Legs_HL visible triangle line; cryolophosaurus idle Legs_HR visible triangle line; cryolophosaurus walk Legs_HR visible triangle line; cryolophosaurus stop Legs_HL visible triangle line; cryolophosaurus stop Legs_HR visible triangle lin... |
| wb13fit_on | 594/643 | 1 | cryolophosaurus idle Body correct region; cryolophosaurus idle Body arrow damage; cryolophosaurus idle Body impact-time actual zone and skin ray; cryolophosaurus walk Body correct region; cryolophosaurus walk Body arrow damage; cryolophosaurus walk Body imp... |
| wb13fit_on2 | 643/643 | 0 | No reported assertion failures |
| wb13perf_off | 67/67 | 0 | No reported assertion failures |
| wb13perf_on | 67/67 | 0 | No reported assertion failures |
| wb13quadregression | 65/65 | 0 | No reported assertion failures |
| wb13refit | 72/72 | 0 | No reported assertion failures |
| wb13route_off | 67/67 | 0 | No reported assertion failures |
| wb13route_on | 75/75 | 0 | No reported assertion failures |
| wb13terrain_off | 83/83 | 0 | No reported assertion failures |
| wb13terrain_on | 83/83 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Cryolophosaurus | 5.626 | 6.484 | +0.858 |
| Albertosaurus | 5.670 | 6.500 | +0.830 |
| Pachycephalosaurus | 5.368 | 6.359 | +0.991 |
| Acrocanthosaurus | 5.498 | 6.637 | +1.139 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.
## Final judgment / Big Steve handover

Base 30dd06ebcb82d25714c8461c829331128dd79200. CONDITIONAL GO Cryolophosaurus, Albertosaurus, Pachycephalosaurus and Acrocanthosaurus under --wildlife-rollout-b13. First grounded biped batch; no new gameplay actions or new assets.

- All four exact previously approved GLBs, 5,088 / 5,454 / 4,640 / 4,732 tris, same source rig/rest/inverse binds/original tracks and six named markers. No new joint, no changed mesh or collision. Adapter accepts exactly two existing hind chains, 0.5 stride phase offset and small smooth lateral stance balance; forearm marker names and bones preserved. Regression of prior quadruped B12 on this code: 65/65 (includes B13 exclusions).
- Candidate route75/75 versus legacy67/67; all 1,440 active ticks and zero unsupported active ticks, exact matched root and speed. Maximum p95 planted drift1.156mm/s and p99 anchor0.025mm. Worst full skin sample -7.584mm Albertosaurus turn. Terrain83/83 each, matched root delta <=0.458mm. Performance67/67 each; 12-actor median physics delta +0.830 to +1.139ms locally. Continue11/11 each.
- Source fit542/559 and melee176/180 with inherited hind misses. Initial weighted hind/75/75 grid repaired hind rays but displaced first-volume selection into hind legs for Body aims; candidate fit594/643, melee176/180 and cleanup152/215. Focused Body and Albertosaurus Head center refit72/72; no changes to marker sizes, shape, semantic zone, game capsule, damage or stats. Final actual arrows643/643 (84 total,72 damaging and12 deliberate misses;71 exact visible posed-skin segments,1 extension-only,0 empty). Final staged melee180/180 and repeated cleanup215/215, terminal deaths and shaft release.
- Actual attacks use unchanged named Bite (Cryolophosaurus, Albertosaurus, Acrocanthosaurus) and HeadButt (Pachycephalosaurus). Source and candidate identical contact ticks 76/151 or 105 respectively, and target HP. Existing zero source windup retained; not a new animation-driven attack, source visual fallback remains. Pachy Jump clip is asset-only, no controller-driven jump introduced. Prior separate visual-reaction checkpoint still required.
- Primary gate from actual matched route denies other batches/pilots. No default enable, production replacement, gameplay change, direct merge/push to overhaul. Further varied terrain, camera/manual player-input contacts and integration with Big Steve reaction checkpoint remain required. Wide marker extents and local center shifts need gameplay review before promotion.
Matched source repeat-impact cleanup215/215; final candidate215/215, so initial 63 failures were candidate-specific and are genuinely resolved.
