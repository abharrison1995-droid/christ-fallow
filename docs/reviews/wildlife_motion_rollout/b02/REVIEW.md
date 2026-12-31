# Christ Fallow wildlife motion rollout — batch 02

**Review only.** Exact batch flag `--wildlife-rollout-b02`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Broad-Fronted Moose | quad | 1228 | 5005 | e48b5cbd4027c98d390ed37ad810c680db2abc803757e862fb4e7d7f3505d93d |
| Highland Zebra | quad | 1284 | 4596 | e4b535b9c9cd51c3bead8912f863b166fe5ca9f858987a2eaaf9c563e6b7f664 |
| Macrauchenia | quad | 1130 | 4472 | 105ce004d85bad9c0bd715ef1eab8376bb3d38816657f4c590472ba2e0b3b176 |
| Roe Deer | quad | 1304 | 4654 | a5fd50d85ca9c94f3e4df3e8feef135726835ab9b2697891110cc97b157b7096 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Broad-Fronted Moose | 360/360 | 0.000000 | 1.096 | 0.021 | 0 |
| Highland Zebra | 360/360 | 0.000000 | 1.024 | 0.022 | 0 |
| Macrauchenia | 360/360 | 0.000000 | 1.024 | 0.021 | 0 |
| Roe Deer | 360/360 | 0.000000 | 1.024 | 0.021 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb02cleanup_on | 172/172 | 0 | No reported assertion failures |
| wb02combat_off | 128/132 | 1 | broad_fronted_moose melee Legs_HR independent skinned triangle; plains_zebra melee Legs_HR independent skinned triangle; macrauchenia melee Legs_HR independent skinned triangle; roe_deer melee Legs_HR independent skinned triangle |
| wb02combat_on | 132/132 | 0 | No reported assertion failures |
| wb02combat_on2 | 132/132 | 0 | No reported assertion failures |
| wb02continue_off | 11/11 | 0 | No reported assertion failures |
| wb02continue_on | 11/11 | 0 | No reported assertion failures |
| wb02dynamic | No complete receipt | 1 | SCRIPT ERROR: Parse Error: Cannot infer the type of "uid" variable because the value doesn't have a set type. |
| wb02dynamic2 | 15/15 | 0 | SCRIPT ERROR: Trying to assign value of type 'BoneAttachment3D' to a variable of type 'MeshInstance3D'.; SCRIPT ERROR: Trying to assign value of type 'BoneAttachment3D' to a variable of type 'MeshInstance3D'.; SCRIPT ERROR: Trying to assign value of type 'B... |
| wb02dynamic3 | 26/26 | 0 | No reported assertion failures |
| wb02fit_off | 495/516 | 1 | broad_fronted_moose idle Legs_HL visible triangle line; broad_fronted_moose idle Legs_HR visible triangle line; broad_fronted_moose walk Legs_HL visible triangle line; broad_fronted_moose stop Legs_HL visible triangle line; broad_fronted_moose stop Legs_HR ... |
| wb02fit_on | 583/600 | 1 | plains_zebra idle Legs_HL impact-time actual zone and skin ray; plains_zebra idle Legs_HR impact-time actual zone and skin ray; plains_zebra walk Legs_HR impact-time actual zone and skin ray; plains_zebra stop Legs_HL impact-time actual zone and skin ray; m... |
| wb02fit_on2 | 599/600 | 1 | macrauchenia walk Legs_FL impact-time actual zone and skin ray |
| wb02gate_on | 27/27 | 0 | No reported assertion failures |
| wb02perf_off | 24/24 | 0 | No reported assertion failures |
| wb02perf_on | 24/24 | 0 | No reported assertion failures |
| wb02route_off | 24/24 | 0 | No reported assertion failures |
| wb02route_on | 29/30 | 1 | active |
| wb02route_on2 | 32/32 | 0 | No reported assertion failures |
| wb02search | 27/32 | 1 | sunbough_forest/roe_deer active calibration; sunbough_forest/roe_deer active calibration; sunbough_forest/roe_deer active calibration; sunbough_forest/roe_deer Legs_HL three-pose visible calibration; sunbough_forest/roe_deer Legs_HR three-pose visible calib... |
| wb02search_roe | 17/17 | 0 | No reported assertion failures |
| wb02terrain_off | 40/40 | 0 | No reported assertion failures |
| wb02terrain_on | 40/40 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Broad-Fronted Moose | 5.752 | 6.974 | +1.222 |
| Highland Zebra | 5.491 | 6.995 | +1.504 |
| Macrauchenia | 5.952 | 7.157 | +1.205 |
| Roe Deer | 5.831 | 7.115 | +1.284 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base 1bafb4ae0ebb8183bd5edc0a18e8625ff9fad615. CONDITIONAL GO for broad-fronted moose, plains zebra and roe deer under `--wildlife-rollout-b02`, with zebra/roe authored attack visuals held. HOLD macrauchenia from the primary flag, retaining its isolated `--wildlife-rollout-b02-hold-macrauchenia` diagnostic. Use both flags for the four-species evidence. Prior four pilots and batch 01 flags unchanged; no default enable, no production source, save, movement, attack timing, damage, or collision-dimension edits.

- Four originally approved GLBs, weighted rig/rest/bind/clip/marker contracts intact. Roe deer was absent from the review branch and copied from the approved source (exact SHA in asset audit); only review-path asset and its identical embedded texture copies. The first import used Godot's newer default settings and failed activation. Reimport using established naming_version=1 and embedded_image_handling=3/texture_map_mode=0 restored all four. The failed initial route remains listed. No replacement art or changed production asset.
- Final four-species route 32/32, 1440 active physics ticks, 100% activation, zero unsupported active ticks, exact root/speed preservation. Worst stage p95 planted drift 1.096 mm/s; sampled active full-skin minimum -0.641 mm. Terrain 40/40 both, identical matched root data; actual save and fresh-process Continue 11/11 both, identical input approach 36.3512878417969m, all four asset paths seen before quarantine. Performance 24/24 both, local medians in table. These are movement/terrain timing checks before the final marker-centre-only correction; leg locomotion math unchanged by marker fitting.
- Baseline legacy projectiles 495/516; 21 source visible triangle line misses. First full candidate with more stringent impact-time observer 583/600. There were six real contact trajectory/skin discrepancies plus three false head contacts in macrauchenia on deliberate 5 cm overhead misses. Static three-pose calibration and actual dynamic grid three-pose search located runtime offset candidates; original marker dimensions, skeleton, zone and source collision unchanged. Initial dynamic grid parse and typed-node errors were genuine diagnostic failures, not valid passes. Corrected grid 26/26; exact calibrated shifts and logs retained. On two forelegs closest distinct 3/3 alternatives were selected after zero-distance failed real shots.
- Actual full final projectile rerun 599/600 (84 actual arrows, 72 hits and 12 deliberate misses). All 84 damage expectations and actual selected-bone attachments/miss absence pass; all three macrauchenia above-skin misses now clear correctly. Exactly 11 of 72 hit segments did not intersect a visible triangle before the proxy registered. Ten had a same-direction skin crossing on the forward extension; only one (macrauchenia walk left-front) had **no** skin intersection even on the extension. It still registered actual Legs_FL damage, so macrauchenia is diagnostic-only; do not hide this failure or describe the other 10 as exact skinned mesh contact. All primary species had the expected hit/miss, actual proxy bone and skin on the tested forward path. More varied real encounters remain for Big Steve.
- Candidate actual staged melee 132/132 initial and 132/132 after final marker fitting (legacy 128/132, inherited rear-right empty triangle probes). 16 hits, four misses, actual original damage/knockback and one per swing. Repeated weak body arrows/death cleanup 172/172 before final correction (body marker and cleanup code unchanged): nine weak arrows plus lethal per species; eight visual cap, bone following and cleanup. No new damage or damage events.
- Original game contact damage ticks 81/156 on staged chase, zero source windup and 1.25s cooldown. Moose mapped AntlerGore; macrauchenia mapped Attack; zebra and roe source mapped Bite is absent, procedural/source Idle remains with timer 0.36. Do not invent or substitute attacks. Zebra and roe visual attack qualification remains held, only locomotion/visible incoming contact in conditional GO. Hit/death/attack/unsupported terrain visual fallback remains original; Big Steve owns the separate reaction checkpoint. Named clip studies are separate evidence, not newly wired gameplay.
- Four-species candidate evidence and comparisons are from before primary quarantine. Runtime primary gate separates the one held animal; exact flag matrix is in batch_specs.json. Rollback is dropping branch/flags; original gameplay and models are retained. No commits or pushes to overhaul.

Final primary gate wb02gate_on 27/27 after quarantine: actual three selected routes active, macrauchenia denied unless explicitly diagnostic-enabled, all previous flags denied. 46.27-second matched Godot MP4 and full evidence pack available separately.
