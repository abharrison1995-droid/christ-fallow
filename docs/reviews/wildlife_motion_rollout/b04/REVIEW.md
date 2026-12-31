# Christ Fallow wildlife motion rollout — batch 04

**Review only.** Exact batch flag `--wildlife-rollout-b04`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Scimitar Cat | quad | 1092 | 4878 | 394498c39f7a232e6c6d4aed492b4070470bf260bf951d4f73c8711b0272a166 |
| Canyon Cougar | quad | 1064 | 4346 | 924b069cc4cddaf0886efdf862211758e600a6f81f0f204ca595af11b3bab4f6 |
| Forest Lynx | quad | 1180 | 4772 | a4c049857c63158bc9e9e5bc883bda3709e7f2aabad6b9e206408d50d15d6c7b |
| Short-Faced Bear | quad | 1052 | 4706 | efca76858ff116e7aa588cb3055cfddf8b4bc807e4322a5742e5c736a3f854a9 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Scimitar Cat | 360/360 | 0.000000 | 1.144 | 0.029 | 0 |
| Canyon Cougar | 360/360 | 0.000000 | 1.188 | 0.024 | 0 |
| Forest Lynx | 360/360 | 0.000000 | 1.024 | 0.022 | 0 |
| Short-Faced Bear | 360/360 | 0.000000 | 1.108 | 0.022 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb04cleanup_on | 180/180 | 0 | No reported assertion failures |
| wb04combat_off | 150/153 | 1 | homotherium melee Legs_HR independent skinned triangle; cougar melee Legs_HR independent skinned triangle; eurasian_lynx melee Legs_HR independent skinned triangle |
| wb04combat_on | 153/153 | 0 | No reported assertion failures |
| wb04combat_on2 | 153/153 | 0 | No reported assertion failures |
| wb04continue_off | 11/11 | 0 | No reported assertion failures |
| wb04continue_on | 11/11 | 0 | No reported assertion failures |
| wb04dynamic | 35/35 | 0 | No reported assertion failures |
| wb04fit_off | 511/524 | 1 | homotherium idle Legs_HL visible triangle line; homotherium idle Legs_HR visible triangle line; homotherium walk Legs_HL visible triangle line; homotherium stop Legs_HL visible triangle line; cougar idle Legs_HL visible triangle line; cougar idle Legs_HR vi... |
| wb04fit_on | 607/608 | 1 | cougar walk Legs_FR impact-time actual zone and skin ray |
| wb04fit_on2 | 608/608 | 0 | No reported assertion failures |
| wb04perf_off | 32/32 | 0 | No reported assertion failures |
| wb04perf_on | 32/32 | 0 | No reported assertion failures |
| wb04refit | 24/24 | 0 | No reported assertion failures |
| wb04route_off | 32/32 | 0 | No reported assertion failures |
| wb04route_on | 40/40 | 0 | No reported assertion failures |
| wb04terrain_off | 48/48 | 0 | No reported assertion failures |
| wb04terrain_on | 48/48 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Scimitar Cat | 5.248 | 7.125 | +1.877 |
| Canyon Cougar | 5.581 | 7.336 | +1.755 |
| Forest Lynx | 5.376 | 6.860 | +1.484 |
| Short-Faced Bear | 5.506 | 7.235 | +1.729 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base c0aabc0204c349b2980c4eab938523545d1b09c4. CONDITIONAL GO all four via --wildlife-rollout-b04: Homotherium, cougar, Eurasian lynx and Arctodus. Prior flags and held species remain separate. No default change, no production asset replacement, no altered gameplay authority or reaction checkpoint.

- Exact approved 4878/4346/4772/4706-triangle GLBs with original rig/rest/bind, clip and marker contracts. Eurasian lynx approved prior-release GLB copied only into regional_review and imported using the established naming and embedded textures configuration. No original game assets edited. Each species has six original marker nodes.
- Actual route candidate 40/40 (legacy 32/32), 1440 flat-ground physics ticks, 100% active; zero unsupported and exact root/speed in matched flat route. Worst stage p95 planted drift 1.188mm/s; minimum sampled active skin -6.287mm. Actual terrain 48/48 both, maximum root difference 0.443mm. Cold Continue 11/11 both with exact shared disposable save and same player approach, review paths verified. Relative local benchmark 32/32 on each mode (1/4/12 actors); table above.
- Legacy projectile 511/524 (13 genuine inherited skin line misses at rear markers on three cats). Six measured bone-local medians, then dynamic same-trajectory grid 35/35 and nearest score-3 centers; actual original marker dimensions/orientation/semantics unchanged. First actual new fit 607/608; only cougar walking FR actual proxy registered with empty skin ray. Focused grid 24/24 and nearest distinct 3/3 candidate moved FR [0.0421774,0.0632661,0]m. Exact evidence receipts retained. Full real projectile rerun 608/608: 84 actual shots, 72 hits, 12 deliberate misses; all source damage and actual selected-bone attachment/miss checks passed. 71 of 72 real positive impact segments crossed visible triangles in the actual posed skin, one hit certified only on same forward extension rather than exact segment, none wholly empty. No exact mesh collider claim, but this is a measurable substantial improvement.
- Actual live melee/attack/source clips candidate 153/153 before and after final fit (legacy 150/153 three inherited rear-right misses). 16 actual staged blade hits and four deliberate misses; original one-hit-per-swing, damage and knockback. Body-only repeated weak arrow/death cleanup 180/180 before final foreleg-only correction, no relevant body/cleanup changes; eight shaft cap and removal on death.
- Original Bite on three cats and mapped ClawSwipe on bear. Dedicated independent staged chase starts with living hero full HP between species, never alters hero HP during each encounter; both modes same staging and observed source damage/cooldown time. Actual mapped timings and HP in logs: cats contact ticks 76/151 (homotherium, lynx) and 90/165 (cougar), bear tick 117. Preserve original 1.25s attack cooldown/zero source windup and reaction fallback, no invented attacks. Named Jump/Pounce/JumpAttack poses as present are asset-only evidence, not newly wired gameplay. Big Steve to review original visible contact/attack/reaction timing at integration.
- Current primary gate 40/40 all four selected and isolated; no new holds. Rollback by dropping flags/branch; original game and assets remain. No merge to overhaul.
