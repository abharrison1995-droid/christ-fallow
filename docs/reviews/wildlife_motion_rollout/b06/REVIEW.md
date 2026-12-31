# Christ Fallow wildlife motion rollout — batch 06

**Review only.** Exact batch flag `--wildlife-rollout-b06`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Toxodon | quad | 1100 | 4552 | 68c8dbb68cf287f31a06fe13b6fa7045b4e7d0e6d36143aa007da9d8b7673432 |
| Sivatherium | quad | 1268 | 4946 | 7c82df1d682bf7e6d21c9842d801ae4a24416a746c637028f13b5f56be5a6445 |
| Edmontosaurus | quad | 1124 | 4580 | e17ec2923d79f35b628069848bf9e0cc576165a8f90444bf2c1443d7c7cdb532 |
| Ankylosaurus | quad | 1492 | 4916 | 850fe2c6e6daf0f33f05875ce801e243b087bc213c3228511222273e71be9f25 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Toxodon | 360/360 | 0.000000 | 1.030 | 0.022 | 0 |
| Sivatherium | 360/360 | 0.000000 | 1.024 | 0.029 | 0 |
| Edmontosaurus | 360/360 | 0.000000 | 1.024 | 0.021 | 0 |
| Ankylosaurus | 360/360 | 0.000000 | 1.144 | 0.031 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb06attack_off | 47/47 | 0 | No reported assertion failures |
| wb06cleanup_on | 188/188 | 0 | No reported assertion failures |
| wb06cleanup_on2 | 188/188 | 0 | No reported assertion failures |
| wb06combat_off | 147/149 | 1 | earthroot_highlands/toxodon actual chase/attack damage; sivatherium melee Legs_HR independent skinned triangle |
| wb06combat_on | 149/150 | 1 | edmontosaurus melee Legs_HR independent skinned triangle |
| wb06combat_on2 | 150/150 | 0 | No reported assertion failures |
| wb06continue_off | 11/11 | 0 | No reported assertion failures |
| wb06continue_on | 11/11 | 0 | No reported assertion failures |
| wb06dynamic | 37/37 | 0 | No reported assertion failures |
| wb06fit_off | 525/532 | 1 | sivatherium idle Legs_HL visible triangle line; sivatherium idle Legs_HR visible triangle line; sivatherium walk Legs_HL visible triangle line; sivatherium walk Legs_HR visible triangle line; sivatherium stop Legs_HL visible triangle line; sivatherium stop ... |
| wb06fit_on | 606/616 | 1 | sivatherium walk Legs_FL visible triangle line; sivatherium walk Legs_FL impact-time actual zone and skin ray; edmontosaurus idle Legs_HR visible triangle line; edmontosaurus idle Legs_HR impact-time actual zone and skin ray; edmontosaurus walk Legs_FL impa... |
| wb06fit_on2 | 616/616 | 0 | No reported assertion failures |
| wb06perf_off | 40/40 | 0 | No reported assertion failures |
| wb06perf_on | 40/40 | 0 | No reported assertion failures |
| wb06refit | 41/41 | 0 | No reported assertion failures |
| wb06route_off | 40/40 | 0 | No reported assertion failures |
| wb06route_on | 48/48 | 0 | No reported assertion failures |
| wb06terrain_off | 56/56 | 0 | No reported assertion failures |
| wb06terrain_on | 56/56 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Toxodon | 5.529 | 7.184 | +1.655 |
| Sivatherium | 5.801 | 7.399 | +1.598 |
| Edmontosaurus | 5.720 | 7.185 | +1.465 |
| Ankylosaurus | 5.545 | 6.993 | +1.448 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base 0e7d49e0d866863bbfb5d6af4fee8f2240629c55. CONDITIONAL GO for Toxodon, Sivatherium, Edmontosaurus and Ankylosaurus under --wildlife-rollout-b06. Explicitly HOLD Sivatherium's missing authored source attack visual; locomotion and incoming contact qualify only. Prior opt-in flags, all prior held species, and the original game remain unchanged. No default switching.

- Four approved higher-detail GLBs 4552/4946/4580/4916 tris respectively, all rig/rest/bind, source clip tracks and six marker node transforms exact. Sivatherium approved local prior release copied to isolated review path with established import settings. No asset geometry changes or new production models.
- Actual matched route candidate48/48 (legacy40/40), 1440 flat physics ticks, all four 100% active with planted support and exact root/speed, worst p95 planted drift1.144mm/s, full posed skin minimum -1.053mm. Terrain56/56 both, exact root positions across measured terrain. Relative 1/4/12 actor tests40/40 both, local timing in table. Fresh-process cold Continue11/11 both with shared disposable save, same actual player input path and correct review assets.
- Source projectile525/532 (Sivatherium two rear legs three poses each, Edmontosaurus left-hind walk). Three observed marker weighted-median fit and dynamic grid37/37. Initial full candidate606/616: Sivatherium walk FL, Edmontosaurus HR and FL mobile skin ray cases, Ankylosaurus body true impact-time forward ray empty in three poses. Focused grid41/41 and explicit nearest verified score3 case. Sivatherium fore-left centre up 0.497m (~18% body height: substantial, requires broader real encounter coverage); Edmontosaurus hind-right z -0.0888m and fore-left y +0.2368m; Ankylosaurus Body down0.1495m. Positions only, exact marker sizes, semantics, original collision/damage unchanged.
- Final real projectile **616/616**: all 84 actual arrows, 72 expected hits and 12 deliberate misses, correct damage, contact zone and actual attached bone/absence; 69 actual hit segments intersect the visibly posed skin exactly, three on the forward extension only, none with empty same-direction forward path. Not a skinned collider. Original source resistance and armor retained. In particular, after moving Ankylosaurus Body, **actual repeated arrow/death cleanup was rerun** 188/188 (same initial188/188), body region and original weak/final damage, eight visual shaft cap, recovery and death removal.
- Initial baseline melee/attack147/149 (one Sivatherium inherited rear-right skin line and one controlled Toxodon approach failed to reach attack); initial candidate149/150 (Edmontosaurus hind-right melee skin ray); final candidate150/150 after refit. 16 real staged blade hits and four deliberate misses, one damage per swing and original knockback. Separate actual source attack-only baseline47/47 confirms Toxodon source 105 damage tick, matching final. Final source-vs-candidate staged attack ticks and hero HP match: Toxodon Attack, Ankylosaurus FrontRam at105; Edmontosaurus Attack and Sivatherium source fallback at98/173. Initial Edmontosaurus one tick shift remains logged; final matches. Original cooldowns1.6 or1.25sec, zero windup. Sivatherium has no original mapped Bite; preserve source procedural attack/Idle, do not fabricate attack. Independent staged living target refreshed between encounters only, no HP adjustment during each chase. New named species-specific asset poses only demonstrate approval assets, no invented gameplay attacks. Hit/death/attack and invalid terrain may still render legacy source; Big Steve owns independent reaction integration.
- Same scoped four-species flag verified by route48/48 plus all final candidate checks. Larger offset cases especially require integration review across diverse interactions. Rollback simply drop review branch/flag; original game, save and gameplay remain untouched. No push or merge to overhaul.
