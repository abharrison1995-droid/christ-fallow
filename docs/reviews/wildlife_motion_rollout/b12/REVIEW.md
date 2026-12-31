# Christ Fallow wildlife motion rollout — batch 12

**Review only.** Exact batch flag `--wildlife-rollout-b12`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Canopy Monkey | quad | 1064 | 4562 | 3e5e786200a679cd9d142d8892bead7c5ea5302a8306b2ba02026b9440f86494 |
| Pine Marten | quad | 1092 | 4222 | e0a8d5bd11138b984f26db13da85fd49ba119963fe908675e3e9f9330debbd3b |
| Red Squirrel | quad | 1104 | 4346 | 6bd5b6802a1a467afc2d1be9784135c579711ec4fc5d309db128adad33ed2e7d |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Canopy Monkey | 360/360 | 0.000000 | 1.250 | 0.022 | 0 |
| Pine Marten | 360/360 | 0.000000 | 1.381 | 1.465 | 0 |
| Red Squirrel | 360/360 | 0.000000 | 9.580 | 0.753 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb12cleanup_on | 171/171 | 0 | No reported assertion failures |
| wb12cleanup_on3 | 171/171 | 0 | No reported assertion failures |
| wb12cleanup_on4 | 171/171 | 0 | No reported assertion failures |
| wb12combat_off | 142/143 | 1 | mesopithecus melee Legs_HR independent skinned triangle |
| wb12combat_on | 142/143 | 1 | pine_marten melee Legs_HR independent skinned triangle |
| wb12combat_on2 | 143/143 | 0 | No reported assertion failures |
| wb12combat_on4 | 143/143 | 0 | No reported assertion failures |
| wb12continue_off | 10/10 | 0 | No reported assertion failures |
| wb12continue_on | 10/10 | 0 | No reported assertion failures |
| wb12dynamic | 60/60 | 0 | No reported assertion failures |
| wb12fit_off | 419/429 | 1 | mesopithecus idle Legs_HL visible triangle line; mesopithecus idle Legs_HR visible triangle line; mesopithecus walk Legs_HL visible triangle line; mesopithecus walk Legs_HR visible triangle line; mesopithecus stop Legs_HL visible triangle line; pine_marten ... |
| wb12fit_on | 469/492 | 1 | mesopithecus walk Legs_FR impact-time actual zone and skin ray; mesopithecus stop Head shaft follows visible bone; mesopithecus stop Body shaft follows visible bone; mesopithecus stop Legs_FL shaft follows visible bone; mesopithecus stop Legs_FR shaft follo... |
| wb12fit_on2 | 473/492 | 1 | mesopithecus walk Legs_FR impact-time actual zone and skin ray; mesopithecus stop Head shaft follows visible bone; mesopithecus stop Body shaft follows visible bone; mesopithecus stop Legs_FL shaft follows visible bone; mesopithecus stop Legs_FR shaft follo... |
| wb12fit_on3 | 491/492 | 1 | mesopithecus walk Legs_FR impact-time actual zone and skin ray |
| wb12fit_on4 | 491/492 | 1 | mesopithecus walk Legs_FR impact-time actual zone and skin ray |
| wb12gate_on | 61/61 | 0 | No reported assertion failures |
| wb12perf_off | 60/60 | 0 | No reported assertion failures |
| wb12perf_on | 60/60 | 0 | No reported assertion failures |
| wb12refit | 59/59 | 0 | No reported assertion failures |
| wb12refit3 | 55/55 | 0 | No reported assertion failures |
| wb12route_off | 60/60 | 0 | No reported assertion failures |
| wb12route_on | 66/66 | 0 | No reported assertion failures |
| wb12terrain_off | 73/73 | 0 | No reported assertion failures |
| wb12terrain_on | 73/73 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Canopy Monkey | 5.480 | 6.807 | +1.327 |
| Pine Marten | 5.667 | 6.648 | +0.981 |
| Red Squirrel | 5.740 | 6.784 | +1.044 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base c7058995f3b6b8557fd961bef349b5de0b1b2df5. CONDITIONAL GO pine marten and red squirrel under --wildlife-rollout-b12. Mesopithecus is diagnostic-only under --wildlife-rollout-b12-hold-mesopithecus due a persistent moving fore-right hit volume accepting damage despite no actual posed-skin segment intersection.

- Exact approved 4562/4222/4346 triangle GLBs, original rigs, binds, marker transformations and source clip tracks preserved. Copied three previous approved Sunbough files into regional_review only; Godot import passed. No sole calibration required.
- Candidate flat route66/66 versus baseline60/60, 1080/1080 active ticks and zero unsupported active ticks; exact game travel. Maximum planted p95 drift9.58mm/s (red squirrel return); maximum p99 anchor1.47mm (pine marten turn). Full sampled skin minimum -9.40mm pine marten during turn; close sole review remains. Terrain73/73 both, max matched root difference0.443mm, perf60/60 each, fresh Continue10/10 both.
- Source projectile419/429 with ten inherited failures, candidate initial469/492, refit473/492 and extended491/492. Dynamic60/60, focused59/59 and alternative grid55/55. Final actual491/492:63 arrows,54 damaging,9 deliberate misses. 42 of54 positive posed-skin exact segments,11 extension-only, one actual Meso FR ray wholly empty. Meso remains held; pine marten and red squirrel real projectile checks pass. Exact source marker geometry/scale/semantic zone preserved; only runtime centers fitted.
- All 18 positive stop recovery checks exceeded original40-tick observation and now separately prove overlay resumes at tick51 (~0.85s) with shafts still attached. Keep original receipts and legacy visual reaction transition; no change in actual reaction or damage. Do not claim 40-tick pass.
- Final staged melee143/143 vs source142/143 (Meso HR inherited). Original damage timing and HP exact match for all three, hits81/156. Source maps Bite but lacks authored Bite clip on all three, visual attack-only hold on pine marten/red squirrel; no new attacks, clips or timing. Final repeat-impact cleanup171/171 (all three terminal kills, nine weak shots each and eight-visual cap); primary opt-in gate61/61 with held Meso excluded.
- No default/blanket enable, no production model overwrite, no direct merge/push to overhaul. Existing game AI/travel/damage and save authority remain unchanged; Big Steve owns separate contact reaction checkpoint. Actual live testing with more scene seeds, turn occlusion and impacts is required before broader promotion.
