# Christ Fallow wildlife motion rollout — batch 03

**Review only.** Exact batch flag `--wildlife-rollout-b03`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Cave Hyena | quad | 1168 | 4538 | 2be0112ee5c74fba42ff1907f1c1cfd40dc238270bb0245d46a172b2bd38ba6d |
| Canyon Jackal | quad | 1064 | 4274 | 0ddc703939aa1529614654eb887bac156e432248c5707c372984360a5a76980b |
| Bear-Dog | quad | 1144 | 4466 | 4e8df8935c768c50a517ccd26ccfa8052f4c66563993eb16b8225f5ef7898f21 |
| Cave Lion | quad | 1064 | 4414 | 61d83f86dc8925d28c49cde951dc5bf614faea741471d7bd87eb8383c4948a61 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Cave Hyena | 360/360 | 0.000000 | 1.024 | 0.031 | 0 |
| Canyon Jackal | 360/360 | 0.000000 | 1.016 | 0.021 | 0 |
| Bear-Dog | 360/360 | 0.000000 | 1.044 | 0.021 | 0 |
| Cave Lion | 360/360 | 0.000000 | 1.024 | 0.029 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb03cleanup_on | 176/176 | 0 | No reported assertion failures |
| wb03combat_off | 140/145 | 1 | cave_hyena melee Legs_FL independent skinned triangle; cave_hyena melee Legs_HR independent skinned triangle; golden_jackal melee Legs_HR independent skinned triangle; amphicyon melee Legs_HR independent skinned triangle; cave_lion melee Legs_HR independent... |
| wb03combat_on | 145/145 | 0 | No reported assertion failures |
| wb03combat_on2 | 145/145 | 0 | No reported assertion failures |
| wb03continue_off | 11/11 | 0 | No reported assertion failures |
| wb03continue_on | 11/11 | 0 | No reported assertion failures |
| wb03dynamic | 38/38 | 0 | No reported assertion failures |
| wb03fit_off | 448/472 | 1 | cave_hyena idle Legs_FL rig; cave_hyena idle Legs_FR rig; cave_hyena idle Legs_HL rig; cave_hyena idle Legs_HR rig; cave_hyena walk Legs_FL rig; cave_hyena walk Legs_FR rig; cave_hyena walk Legs_HL rig; cave_hyena walk Legs_HR rig; cave_hyena stop Legs_FL r... |
| wb03fit_off2 | 499/520 | 1 | cave_hyena idle Legs_FL visible triangle line; cave_hyena idle Legs_FR visible triangle line; cave_hyena idle Legs_HL visible triangle line; cave_hyena idle Legs_HR visible triangle line; cave_hyena walk Legs_FL visible triangle line; cave_hyena walk Legs_F... |
| wb03fit_on | 594/604 | 1 | cave_hyena idle Miss correct region; cave_hyena idle Miss arrow damage; cave_hyena idle Miss visible triangle line; cave_hyena idle Miss no shaft; cave_hyena idle Miss impact-time actual zone and skin ray; cave_hyena stop Miss arrow damage; cave_hyena stop ... |
| wb03fit_on2 | 604/604 | 0 | No reported assertion failures |
| wb03perf_off | 28/28 | 0 | No reported assertion failures |
| wb03perf_on | 28/28 | 0 | No reported assertion failures |
| wb03refit | 28/28 | 0 | No reported assertion failures |
| wb03route_off | 28/28 | 0 | No reported assertion failures |
| wb03route_on | 36/36 | 0 | No reported assertion failures |
| wb03terrain_off | 44/44 | 0 | No reported assertion failures |
| wb03terrain_on | 44/44 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Cave Hyena | 5.721 | 6.907 | +1.186 |
| Canyon Jackal | 5.725 | 7.015 | +1.290 |
| Bear-Dog | 5.791 | 7.086 | +1.295 |
| Cave Lion | 5.785 | 7.492 | +1.707 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base 3f7d7b609d7b6effb1cfa75e7c7b6b907ff1c500. CONDITIONAL GO for all four under --wildlife-rollout-b03 (cave hyena and canyon jackal in Splitstone, bear-dog/amphicyon in Sunbough, cave lion in Crown Peaks). Each remains opt-in only, no blanket default switch. Earlier flags and held species retained. No change to source game models, gameplay authority, attack/damage stats, save schema or Big Steve's separate reaction checkpoint.

- Approved exact GLBs four; actual assay verifies source rig/rest/bind, original animation tracks, all six marker transforms. Amphicyon GLB copied from approved prior release into review-only path using established naming_version=1, embedded_image_handling=3, texture_map_mode=0. The audit now correctly counts indexed and non-indexed primitives (strip/fan mode supported), not just indexed primitives. No new geometry. Hyena authentic source and candidate markers use Fore_L/Fore_R/Hind_L/Hind_R, so QA canonical part lookup was fixed rather than renaming assets. Initial legacy QA alias failure is preserved in receipts.
- Actual route 36/36 (legacy 28/28): all four active for 360 ticks each; no unsupported active ticks, exact root/speed on neutral route, maximum p95 planted drift 1.044mm/s, full deformed skin minimum -7.935mm (within 8mm, return stride). Terrain 44/44 on both modes, maximum root difference 0.458mm. Relative performance 28/28 each (1/4/12 actors), table above. Both cold Continue gates 11/11, same disposable save and exact held-W distance 36.3512878417969m with all correct review assets. Neutral probe staging postpones incidental prey scans and keeps shooter outside aggro range for isolated arrow/cleanup tests; no production AI changes, actual dedicated chase tests use a live controlled hero target.
- Corrected legacy projectile 499/520 (21 inherited visible-skinned triangle line misses; no damage mismatch). Source stat expectation checks zone/body resistance/armor independently from the damage routine; QA standing hero excludes ambush. Weighted median of ten bone-local centers followed by live posed flight grid 38/38, original marker orientation/dimensions/semantics intact. First full impact-time candidate 594/604 revealed two hyena above-skin false head contacts and two moving foreleg ray misses on jackal and lion; focused refit grid 28/28 and named exact receipt. Applied only verified 3/3 center translations (hyena Head lower 66.58mm, jackal FL higher 53.64mm, cave lion FR higher 86.62mm).
- Final actual projectile 604/604: 84 real arrows, 72 hits and 12 deliberate misses. Actual selected bone follows embedded shaft, damage and misses passed. 56 hits intersected at least one real skinned triangle in exact impact segment; 16 had no exact segment triangle but an intersection along the same forward ray extension, not exact mesh contact. No false overhead damages in the final run and no entirely empty forward ray. Preserve these scope limitations; do not substitute for a real skinned collision system or claim all projectiles will hit reliably in all contexts.
- Actual staged melee/source clip candidate 145/145 before and after final fit, legacy 140/145 (5 source triangle ray failures). Four regions per creature plus deliberate misses, expected same zone, one damage per swing, visible skin and knockback. Repeated real weak body arrows/death 176/176; body centers untouched by final three marker corrections; observed eight visual cap and death cleanup.
- All four original Bite attacks mapped and tested in chase. Same legacy vs candidate damage ticks [82,157] for hyena/jackal/amphicyon, [76,151] lion, identical hero HP in both (hero 0 on final predator in this cumulative staged fixture). Exact original cooldown 1.25s, source windup 0.0; attack/reaction overlay relinquishes to source, no change to timing. Local run overlay active 82/82/82/76 ticks before attacks. Separate approved jump/pounce/jump attack clips on applicable assets sampled in the reel; they are not newly mapped gameplay. Some source contact visuals can lead/lag and original hit/death or invalid terrain may fallback; Big Steve owns reaction integration.
- All 4 reviewed flags actual gate checked (36/36, no cross-activation). All later modifications are marker center-only. Rollback via dropping candidate branch or flag. No production integration or push to overhaul.
