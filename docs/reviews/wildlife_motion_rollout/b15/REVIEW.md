# Christ Fallow wildlife motion rollout — batch 15

**Review only.** Exact batch flag `--wildlife-rollout-b15`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Heterodontosaurus | biped | 982 | 4462 | 23ef2abb7742486b3ce3842763924673beb71e4cd2548be2b2f8b1a5c3d8ac2d |
| Sinosauropteryx | biped | 950 | 4942 | 8e5f0c6c60ccc3b75a12ab09db9f56766287ec73710f0c458753f87ec0945786 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Heterodontosaurus | 360/360 | 0.000000 | 1.024 | 0.021 | 0 |
| Sinosauropteryx | 360/360 | 0.000000 | 1.042 | 0.025 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb15cleanup_off | 136/141 | 1 | sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/sinosauropteryx real weak damage |
| wb15cleanup_on | 112/141 | 1 | sunbough_forest/heterodontosaurus repeated body zone; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus repeated body zone; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus repeated bo... |
| wb15cleanup_on2 | 125/141 | 1 | sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damag... |
| wb15cleanup_on3 | 126/141 | 1 | sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus real weak damag... |
| wb15cleanup_on4 | 118/141 | 1 | sunbough_forest/heterodontosaurus repeated body zone; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus repeated body zone; sunbough_forest/heterodontosaurus real weak damage; sunbough_forest/heterodontosaurus repeated bo... |
| wb15combat_off | 119/121 | 1 | heterodontosaurus melee Legs_HR independent skinned triangle; sinosauropteryx melee Legs_HR independent skinned triangle |
| wb15combat_on | 121/121 | 0 | No reported assertion failures |
| wb15combat_on2 | 121/121 | 0 | No reported assertion failures |
| wb15combat_on4 | 121/121 | 0 | No reported assertion failures |
| wb15continue_off | 9/9 | 0 | No reported assertion failures |
| wb15continue_on | 9/9 | 0 | No reported assertion failures |
| wb15dynamic | 69/69 | 0 | No reported assertion failures |
| wb15fit_off | 299/313 | 1 | heterodontosaurus idle Legs_HR visible triangle line; heterodontosaurus walk Legs_HR visible triangle line; heterodontosaurus walk Miss correct region; heterodontosaurus walk Miss arrow damage; heterodontosaurus walk Miss visible triangle line; heterodontos... |
| wb15fit_on | 309/355 | 1 | heterodontosaurus idle Legs_HL visible triangle line; heterodontosaurus idle Miss arrow damage; heterodontosaurus idle Miss no shaft; heterodontosaurus idle Miss impact-time actual zone and skin ray; heterodontosaurus walk Body correct region; heterodontosa... |
| wb15fit_on2 | 343/355 | 1 | heterodontosaurus stop Head shaft follows visible bone; heterodontosaurus stop Body shaft follows visible bone; heterodontosaurus stop Legs_FL shaft follows visible bone; heterodontosaurus stop Legs_FR shaft follows visible bone; heterodontosaurus stop Legs... |
| wb15fit_on3 | 355/355 | 0 | No reported assertion failures |
| wb15fit_on4 | 355/355 | 0 | No reported assertion failures |
| wb15gate_on | 61/61 | 0 | No reported assertion failures |
| wb15perf_off | 67/67 | 0 | No reported assertion failures |
| wb15perf_on | 67/67 | 0 | No reported assertion failures |
| wb15refit | 73/73 | 0 | No reported assertion failures |
| wb15refit4 | 71/71 | 0 | No reported assertion failures |
| wb15route_off | 67/67 | 0 | No reported assertion failures |
| wb15route_on | 71/71 | 0 | No reported assertion failures |
| wb15terrain_off | 77/77 | 0 | No reported assertion failures |
| wb15terrain_on | 77/77 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Heterodontosaurus | 5.501 | 6.549 | +1.048 |
| Sinosauropteryx | 5.742 | 6.556 | +0.814 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.
## Final judgment / Big Steve handover

Base 49af46bd30c0086ae59e30c90f4f8a4abe95fb80. NO-GO for live activation of both Heterodontosaurus and Sinosauropteryx. Their improved grounded movement is reviewable under separate diagnostic flags --wildlife-rollout-b15-hold-heterodontosaurus and --wildlife-rollout-b15-hold-sinosauropteryx. The primary --wildlife-rollout-b15 activates neither. No production changes.

- Exact approved Sunbough models 4,462 / 4,942 tris copied from verified archive, Godot import passed, existing skeleton/rest/binds/marker geometry and source clip tracks unchanged. B13 two-leg runtime adapter unchanged. Candidate flat route71/71 vs legacy67/67, all720 active ticks zero unsupported, matched game root/speed exact; max planted p95 drift1.042mm/s, p99 anchor0.025mm, full sampled skin minimum -6.165mm Heterodontosaurus roam. Terrain77/77 and perf67/67 each; Continue9/9 each.
- Source fit299/313 (14 inherited hind, overhead miss and Body issues), source melee119/121. Candidate initial fit309/355, melee121/121, cleanup112/141. Diagnostic grids69/69 and73/73 after focused refit. Candidate standard343/355 (12 forty-tick late stop checks); independent stop extension355/355, 12 positive stop cases recovered tick51 without changing reaction. Actual 42 projectile shots:36 damaging (33 exact,3 extension-only,0 empty),6 deliberate misses. Final staged melee121/121.
- Source repeat-impact cleanup136/141, actual Body aim sometimes selected near HL (four Hetero, one Sino). Refitted candidate uninstrumented125/141; instrumented126/141 (eight Hetero, seven Sino weak Body hits intercepted by near HL, game correctly deals 0.8 instead of expected1.0; worse than source). Actual skin intersections exist and terminal kills/caps/cleanup pass but repeated target selection does not match body region. A final limited weighted HL and Body refit grid71/71, actual fit355/355, melee121/121; cleanup118/141, still failed. Restored prior profile with better aggregate test result (fit_on3/combat_on2/cleanup_on3). Neither species qualifies; no mask, shape, multiplier or action-timing adjustment made to hide the fault.
- Both source entries map Bite without authored Bite, fallback contact ticks81/156 and target HP exact match. Jump clips are asset-only, no runtime jump introduced. Preserve Big Steve reaction checkpoint and original gameplay authority.
- Review-only isolated branches; no shared game asset overwrite, no default switch, no overhaul merge/push. Integrator must qualify true repeated contact/occlusion and source attack mapping before any activation.
Actual primary flag gate61/61 passed: both held species excluded, all prior batches denied.
