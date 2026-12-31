# Christ Fallow wildlife motion rollout — batch 09

**Review only.** Exact batch flag `--wildlife-rollout-b09`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Chalicotherium | quad | 1212 | 5608 | 067a710798009edd2762bb66f3becba9eb8d9b2611e69dca2f651e7df9daca52 |
| Gigantopithecus | quad | 1132 | 5214 | d639b87da17c4bbbb4768d06a121bdfcdad554f9aa26aaf9db9a7e8426c7d858 |
| Mossplate Stegosaurus | quad | 1352 | 5206 | 008b5ca90afb45f7d900f27eeb9ba30e1438e30fd6fada1d086c6034e5df912b |
| Giant Pika | quad | 1028 | 4346 | 6e881027651046d868ffb4e5a9bf0b013a83bbfea962e54c8edf81363e09c030 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Chalicotherium | 360/360 | 0.000000 | 1.024 | 0.021 | 0 |
| Gigantopithecus | 360/360 | 0.000000 | 1.144 | 0.023 | 0 |
| Mossplate Stegosaurus | 360/360 | 0.000000 | 0.944 | 0.027 | 0 |
| Giant Pika | 360/360 | 0.000000 | 0.981 | 0.020 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb09cleanup_on | 200/200 | 0 | No reported assertion failures |
| wb09cleanup_on3 | 199/200 | 1 | crown_peaks/giant_pika real weak damage |
| wb09cleanup_on4 | 200/200 | 0 | No reported assertion failures |
| wb09combat_off | 159/161 | 1 | chalicotherium melee Legs_HR independent skinned triangle; stegosaurus_mossplate melee Head independent skinned triangle |
| wb09combat_on | 158/161 | 1 | stegosaurus_mossplate melee Head independent skinned triangle; stegosaurus_mossplate melee Legs_FL independent skinned triangle; stegosaurus_mossplate melee Legs_HR independent skinned triangle |
| wb09combat_on2 | 161/161 | 0 | No reported assertion failures |
| wb09combat_on3 | 161/161 | 0 | No reported assertion failures |
| wb09continue_off | 11/11 | 0 | No reported assertion failures |
| wb09continue_on | 11/11 | 0 | No reported assertion failures |
| wb09dynamic | 49/49 | 0 | No reported assertion failures |
| wb09fit_off | 534/544 | 1 | chalicotherium idle Legs_HR visible triangle line; chalicotherium walk Legs_HL visible triangle line; stegosaurus_mossplate idle Head visible triangle line; stegosaurus_mossplate walk Head visible triangle line; stegosaurus_mossplate stop Head visible trian... |
| wb09fit_on | 595/628 | 1 | chalicotherium walk Legs_FL arrow damage; chalicotherium walk Legs_FL shaft follows visible bone; chalicotherium walk Legs_FL impact-time actual zone and skin ray; chalicotherium walk Legs_HR impact-time actual zone and skin ray; gigantopithecus walk Legs_F... |
| wb09fit_on2 | 617/628 | 1 | chalicotherium walk Legs_HR impact-time actual zone and skin ray; gigantopithecus walk Body correct region; giant_pika walk Legs_FR arrow damage; giant_pika walk Legs_FR shaft follows visible bone; giant_pika walk Legs_FR impact-time actual zone and skin ra... |
| wb09fit_on3 | 627/628 | 1 | chalicotherium walk Legs_HR impact-time actual zone and skin ray |
| wb09gate_on | 55/55 | 0 | No reported assertion failures |
| wb09perf_off | 52/52 | 0 | No reported assertion failures |
| wb09perf_on | 52/52 | 0 | No reported assertion failures |
| wb09recovery_on | 623/628 | 1 | chalicotherium walk Legs_HR impact-time actual zone and skin ray; gigantopithecus walk Body correct region; giant_pika walk Legs_FR arrow damage; giant_pika walk Legs_FR shaft follows visible bone; giant_pika walk Legs_FR impact-time actual zone and skin ray |
| wb09refit | 60/60 | 0 | No reported assertion failures |
| wb09refit3 | 53/53 | 0 | No reported assertion failures |
| wb09route_off | 52/52 | 0 | No reported assertion failures |
| wb09route_on | 60/60 | 0 | No reported assertion failures |
| wb09terrain_off | 68/68 | 0 | No reported assertion failures |
| wb09terrain_on | 68/68 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Chalicotherium | 5.365 | 7.063 | +1.698 |
| Gigantopithecus | 5.537 | 7.027 | +1.490 |
| Mossplate Stegosaurus | 5.467 | 7.581 | +2.114 |
| Giant Pika | 5.252 | 7.324 | +2.072 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base f5fa1ad0578250b25f4683588041b3e8b1dbad0f. CONDITIONAL GO: Gigantopithecus, mossplate Stegosaurus, giant pika on --wildlife-rollout-b09. Chalicotherium is NO-GO for general activation, separate --wildlife-rollout-b09-hold-chalicotherium diagnostic only. Its moving right hind volume repeatedly accepts damage on a skin-empty actual projectile trajectory, despite correct damage and bone. Retain chassis and data for later fit; do not turn it on.

- Exact approved 5608/5214/5206/4346-triangle GLBs. Original rig, bind, marker node and named source track contracts exact. Three previously approved Sunbough models copied only to regional_review, headless import successful. Weighted sole correction only Chalicotherium FL/FR and Gigantopithecus HL; rendered skin minimum -9.293mm (Gigantopithecus return; a small toe/skin penetration remains), max planted p95 drift1.145mm/s.
- All four initially matched route60/60 (1440 active ticks, no unsupported ticks, exact game travel), paired terrain68/68, max matched root delta0.443mm, 1/4/12 actor perf52/52 each; Continue11/11 both. No change to speed, terrain collision or save schema.
- Source actual projectile534/544, 10 inherited checks failed; candidate initial595/628, refit617/628, extended recovery623/628. The dynamic grids 49/49,60/60,53/53 proposed targeted center updates only using weighted skin and three posed trajectories. Third actual fit 627/628 after real contact verification: 84 real shots,72 damaged targets,12 deliberate misses. 62 of72 positives exact current-skin segments, nine extended-only, one wholly empty (Chalicotherium walk HR). All other species actual fit checks pass. No mesh/marker-node edits, sizes and semantics unchanged.
- Giant pika: original 40-tick recovery fixture failed at stop for all six struck zones although exact skin and attached bone were correct. Explicit extended observation (up to360 ticks; original receipt preserved) showed all six re-enable the candidate overlay at tick51 (0.85s) while fleeing; all shafts stay attached. Final alternate weighted FR fit yields an exact actual skin segment and correct damage/attachment. Flag slower visual recovery as integration condition, not a 40-tick pass.
- Final staged melee/attack161/161, source159/161 due Chalicotherium HR and mossplate Head skin line failures; third candidate matches exact source timings and HP: Chalicotherium Bite ticks98/173, Gigantopithecus GroundSlam117, mossplate FrontRam105, giant pika Bite81/156. Both Chalicotherium and giant pika lack original authored Bite; visual hold for pika even where locomotion/contact qualified, no invented clip. Original reactions/attack fallback untouched.
- Final repeated body-arrow cleanup initially 199/200: one pika weak Body damage discrepancy on shot 5. Independent instrumented rerun at identical profile 200/200 with all nine pika shots actual Body, exact deformed-skin segments, HP=1 as expected, reaction true and all shafts/death cleanup present. Intermittent earlier result remains a live integration condition; not erased. Primary opt-in gate results listed in final test table. Original damage/timing, IDs, scale and game movement authority preserved. No default enable, no production overwrite, no merge/push to overhaul. Integration agent must independently test live terrain, Pika fleeing after impacts and reactions.
