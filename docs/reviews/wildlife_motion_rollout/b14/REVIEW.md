# Christ Fallow wildlife motion rollout — batch 14

**Review only.** Exact batch flag `--wildlife-rollout-b14`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Coelophysis | biped | 944 | 4756 | d99e36f51f437723fb5b0a765579fd6c1c50d5ced035d7744f7aafafa991eaf0 |
| Dilophosaurus | biped | 1016 | 5322 | 2475ad52daf4cbd9d705fd47aeedfa835c5249d2fe7bc14e4ba17449979cdb06 |
| Therizinosaurus | biped | 1042 | 5972 | a864b3c0bd5882605c598a168a2f5b3fc515697bfee7ea8be9395140de11acd1 |
| Forest Allosaurus | biped | 1086 | 5556 | a1fdd32eb2b56d8311c55969e5e8fb7e3c6107bcd1a9e63d8f41d7cd8bbeb753 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Coelophysis | 360/360 | 0.000000 | 1.024 | 0.025 | 0 |
| Dilophosaurus | 360/360 | 0.000000 | 1.024 | 0.022 | 0 |
| Therizinosaurus | 360/360 | 0.000000 | 0.944 | 0.025 | 0 |
| Forest Allosaurus | 360/360 | 0.000000 | 1.024 | 0.022 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb14cleanup_off | 219/219 | 0 | No reported assertion failures |
| wb14cleanup_on | 165/219 | 1 | splitstone_canyon/coelophysis repeated body zone; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis repeated body zone; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis repeated body zone; splitstone_... |
| wb14cleanup_on2 | 211/219 | 1 | splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis real weak damage; splitstone_canyon... |
| wb14cleanup_on3 | 210/219 | 1 | splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis repeated body zone; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis real weak damage; splitstone_cany... |
| wb14cleanup_on4 | 203/219 | 1 | splitstone_canyon/coelophysis repeated body zone; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis repeated body zone; splitstone_canyon/coelophysis real weak damage; splitstone_canyon/coelophysis repeated body zone; splitstone_... |
| wb14combat_off | 184/187 | 1 | coelophysis melee Legs_HR independent skinned triangle; dilophosaurus melee Legs_HR independent skinned triangle; allosaurus melee Legs_HR independent skinned triangle |
| wb14combat_on | 184/187 | 1 | coelophysis melee Body zone; dilophosaurus melee Body zone; allosaurus melee Body zone |
| wb14combat_on2 | 187/187 | 0 | No reported assertion failures |
| wb14combat_on4 | 187/187 | 0 | No reported assertion failures |
| wb14continue_off | 11/11 | 0 | No reported assertion failures |
| wb14continue_on | 11/11 | 0 | No reported assertion failures |
| wb14dynamic | 74/74 | 0 | No reported assertion failures |
| wb14fit_off | 550/563 | 1 | coelophysis idle Legs_HL visible triangle line; coelophysis idle Legs_HR visible triangle line; coelophysis walk Legs_HR visible triangle line; coelophysis stop Legs_HL visible triangle line; dilophosaurus idle Legs_HL visible triangle line; dilophosaurus i... |
| wb14fit_on | 607/647 | 1 | coelophysis idle Body correct region; coelophysis idle Body arrow damage; coelophysis idle Body impact-time actual zone and skin ray; coelophysis walk Body correct region; coelophysis walk Body arrow damage; coelophysis walk Body impact-time actual zone and... |
| wb14fit_on2 | 641/647 | 1 | coelophysis stop Head shaft follows visible bone; coelophysis stop Body shaft follows visible bone; coelophysis stop Legs_FL shaft follows visible bone; coelophysis stop Legs_FR shaft follows visible bone; coelophysis stop Legs_HL shaft follows visible bone... |
| wb14fit_on3 | 647/647 | 0 | No reported assertion failures |
| wb14fit_on4 | 647/647 | 0 | No reported assertion failures |
| wb14gate_on | 74/74 | 0 | No reported assertion failures |
| wb14perf_off | 71/71 | 0 | No reported assertion failures |
| wb14perf_on | 71/71 | 0 | No reported assertion failures |
| wb14refit | 77/77 | 0 | No reported assertion failures |
| wb14refit4 | 63/63 | 0 | No reported assertion failures |
| wb14route_off | 71/71 | 0 | No reported assertion failures |
| wb14route_on | 79/79 | 0 | No reported assertion failures |
| wb14terrain_off | 87/87 | 0 | No reported assertion failures |
| wb14terrain_on | 87/87 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Coelophysis | 5.392 | 6.595 | +1.203 |
| Dilophosaurus | 5.381 | 6.617 | +1.236 |
| Therizinosaurus | 5.548 | 6.660 | +1.112 |
| Forest Allosaurus | 5.801 | 7.051 | +1.250 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.
## Final judgment / Big Steve handover

Base 5b93ed96e078dc234f760c67f45a6cf4e4fbd3fa. CONDITIONAL GO Dilophosaurus, Therizinosaurus and Forest Allosaurus under --wildlife-rollout-b14. Coelophysis is diagnostic-only under --wildlife-rollout-b14-hold-coelophysis because repeated nominal Body projectiles are intercepted by the left hind marker, giving leg damage despite clear expected Body aim. Do not activate it in the primary batch.

- Exact previously approved GLBs, 4,756 / 5,322 / 5,972 / 5,556 tris; same source rigs/binds/clips and marker geometry. Forest Allosaurus copied from verified approved archive and two sole anchors moved to actual lower weighted skin vertices. All other source assets unchanged. Two-leg adapter from B13 reused unchanged.
- Candidate flat route79/79 vs baseline71/71; all 1,440 active ticks, zero unsupported, exact root/speed; maximum p95 planted drift1.024mm/s and p99 anchor0.026mm. Full skin minimum -6.699mm Dilophosaurus. Terrain87/87 both, 0.458mm maximum matched root deviation; perf71/71 both, fresh Continue11/11 both.
- Source fit550/563 (13 inherited hind line misses) and melee184/187. Initial candidate fit607/647, melee184/187, cleanup165/219. Dynamic74/74 and focused77/77 refit fixed initial Body overlap, two false Head misses and Coelo moving HR line. Refitted actual fit641/647 except six Coelo late recovery checks, final extended fit647/647: 72 damaging and12 deliberate misses,68 exact/4 extension-only/0 empty. Coelo stop resumes naturally at tick51 (0.85s), original 40-tick failure retained; walk resumes at tick50. Final actual melee187/187.
- Source cleanup219/219. Refitted candidate cleanup211/219 uninstrumented, 210/219 instrumented. Repeated eight Coelo weak Body aims, actual impact accepted by Legs_HL with 0.8 instead of 1.0 HP; cap and terminal death still pass, but not equivalent contact. Last separate Body center alternative63/63 diagnostic, arrows647/647 and melee187/187, repeated cleanup203/219 still fails eight Body zone and eight weak damage checks. Restored the earlier better tested Coelo profile (fit_on3/combat_on2/cleanup_on3) and excluded from primary. Other three pass all final cleanup checks. No zone multiplier, shape, capsule or damage authority altered.
- Original attacks Bite (Coelo damage ticks81/156, Dilo and Allo76/151), ClawSwipe (Therizinosaurus105) and target HP identical baseline/candidate. Coelo Jump/Pounce/JumpAttack and Dilo Jump are approved asset-only clips; no controller jump, new attack or timing. Legacy Hit/Death/attack fallback retained; Big Steve's visual-reaction checkpoint remains separate.
- No default switch, production model overwrite or merge/push to overhaul. Actual local relative timing only. Broader scene seed, occlusion and manual player-input confirmation still needed.
Primary flag actual route/gate74/74, Coelophysis excluded; all other batches denied. Reel marks Coelophysis HELD and uses restored profile comparisons.
