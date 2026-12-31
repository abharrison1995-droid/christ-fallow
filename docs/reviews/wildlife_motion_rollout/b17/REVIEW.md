# Christ Fallow wildlife motion rollout — batch 17

**Review only.** Exact batch flag `--wildlife-rollout-b17`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Bearded Vulture | winged_bird | 576 | 2982 | a4f5890789602d4107360ddf57044e46cc4f367759a9a4c3e21199aa81367060 |
| Canyon Wren | winged_bird | 560 | 2452 | 97591d93893753b565879bb5ea80bc25efadfe931bfe9fba97cd7fb93277b9e1 |
| Microraptor | biped | 1022 | 5484 | e67dedd8d59828a464184551e090e8742ca1715025cc3c5e48fa0340e2ebebba |
| Tawny Owl | winged_bird | 562 | 2610 | 8cdd0cf5402ee65ce42877f4a4de812b0cdde1f3d09fe0e705b13ac3657bc76f |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Bearded Vulture | 360/360 | 0.000000 | 0.875 | 0.020 | 0 |
| Canyon Wren | 360/360 | 0.000000 | 0.069 | 0.019 | 0 |
| Microraptor | 360/360 | 0.000000 | 1.024 | 0.025 | 0 |
| Tawny Owl | 360/360 | 0.000000 | 0.509 | 0.026 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb17birdclips | 137/137 | 0 | No reported assertion failures |
| wb17cleanup_off | 173/229 | 1 | splitstone_canyon/bearded_vulture repeated body zone; splitstone_canyon/bearded_vulture real weak damage; splitstone_canyon/bearded_vulture repeated body zone; splitstone_canyon/bearded_vulture real weak damage; splitstone_canyon/bearded_vulture repeated bo... |
| wb17cleanup_on | 160/229 | 1 | splitstone_canyon/bearded_vulture repeated body zone; splitstone_canyon/bearded_vulture real weak damage; splitstone_canyon/bearded_vulture repeated body zone; splitstone_canyon/bearded_vulture real weak damage; splitstone_canyon/bearded_vulture repeated bo... |
| wb17cleanup_on2 | 168/229 | 1 | splitstone_canyon/bearded_vulture repeated body zone; splitstone_canyon/bearded_vulture real weak damage; splitstone_canyon/bearded_vulture repeated body zone; splitstone_canyon/bearded_vulture real weak damage; splitstone_canyon/bearded_vulture repeated bo... |
| wb17combat_off | 190/201 | 1 | bearded_vulture melee Body zone; bearded_vulture melee Legs_HR zone; bearded_vulture melee Miss zone; bearded_vulture melee Miss game damage and one per swing; bearded_vulture melee Miss knockback; canyon_wren melee Body zone; canyon_wren melee Legs_HR zone... |
| wb17combat_on | 195/201 | 1 | bearded_vulture melee Body zone; bearded_vulture melee Legs_HR zone; canyon_wren melee Body zone; canyon_wren melee Legs_HR zone; tawny_owl melee Body zone; tawny_owl melee Legs_HR zone |
| wb17combat_on2 | 195/201 | 1 | bearded_vulture melee Body zone; bearded_vulture melee Legs_HR zone; canyon_wren melee Body zone; canyon_wren melee Legs_HR zone; tawny_owl melee Body zone; tawny_owl melee Legs_HR zone |
| wb17continue_off | 11/11 | 0 | No reported assertion failures |
| wb17continue_on | 11/11 | 0 | No reported assertion failures |
| wb17dynamic | 73/73 | 0 | No reported assertion failures |
| wb17fit_off | 465/573 | 1 | bearded_vulture idle Body correct region; bearded_vulture idle Body arrow damage; bearded_vulture idle Body shaft follows visible bone; bearded_vulture idle Legs_HL correct region; bearded_vulture idle Legs_HL arrow damage; bearded_vulture idle Legs_HL shaf... |
| wb17fit_on | 516/657 | 1 | bearded_vulture idle Body correct region; bearded_vulture idle Body arrow damage; bearded_vulture idle Body impact-time actual zone and skin ray; bearded_vulture idle Legs_HL correct region; bearded_vulture idle Legs_HL arrow damage; bearded_vulture idle Le... |
| wb17fit_on2 | 543/657 | 1 | bearded_vulture idle Body correct region; bearded_vulture idle Body arrow damage; bearded_vulture idle Body impact-time actual zone and skin ray; bearded_vulture idle Legs_HL correct region; bearded_vulture idle Legs_HL arrow damage; bearded_vulture idle Le... |
| wb17gate_on | 69/69 | 0 | No reported assertion failures |
| wb17perf_off | 81/81 | 0 | No reported assertion failures |
| wb17perf_on | 81/81 | 0 | No reported assertion failures |
| wb17refit | 85/93 | 1 | splitstone_canyon/bearded_vulture Body three-pose dynamic fit; splitstone_canyon/bearded_vulture Legs_HL three-pose dynamic fit; splitstone_canyon/bearded_vulture Legs_HR three-pose dynamic fit; splitstone_canyon/canyon_wren Body three-pose dynamic fit; spl... |
| wb17route_off | 81/81 | 0 | No reported assertion failures |
| wb17route_on | 89/89 | 0 | No reported assertion failures |
| wb17terrain_off | 97/97 | 0 | No reported assertion failures |
| wb17terrain_on | 97/97 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Bearded Vulture | 5.454 | 6.254 | +0.800 |
| Canyon Wren | 5.458 | 6.573 | +1.115 |
| Microraptor | 5.608 | 7.026 | +1.418 |
| Tawny Owl | 5.748 | 6.887 | +1.139 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.
## Final judgment / Big Steve handover

Base 8ba3bfe4687d9ad6b093507a8e4d37bd771e66ec. NO-GO for live activation of Bearded Vulture, Canyon Wren, Microraptor and Tawny Owl. Separate per-species diagnostic flags only. All four have actual named clip evidence; flight and glide are asset-only.

- Approved models 2,982 / 2,452 / 5,484 / 2,610 tris, exact rig/rest/binds/source tracks/marker geometry. Two Sunbough assets copied from independently verified approved release and imported. Three birds use original two-joint hind chains and lower-bone sole endpoints; Microraptor uses the existing two-hind-foot biped adapter. No new assets or stats.
- Current regional controller has no Flight startup; Vulture, Wren and Owl have no authored Run (ground diagnostic uses existing Walk_Grounded). Microraptor named Run_Grounded, Glide, GlideLoop and GlideLand exist, but the current AI does not fly/glide. No new gameplay actions. All map source Bite without authored Bite; forced chase contact ticks81/156 and resulting HP exact baseline match.
- Source route81/81, candidate89/89, 1,440 active ground ticks, no unsupported, exact matched root/speed, max p95 planted drift1.024mm/s and p99 anchor0.026mm. Nevertheless Microraptor full sampled skin min -105.38mm (return tick300 vs legacy worst -71.56mm). Actual matching frame reviewed; specific skin region not identified and must not attribute to tail blindly. Vulture stop -52.15mm, all independent ground clearance concerns. Terrain97/97, perf81/81, fresh Continue11/11 each.
- Source fit465/573 and melee190/201. Initial candidate fit516/657, melee195/201, repeated cleanup160/229. Weighted Microraptor HR grid73/73; mixed additional position-only grid85/93, eight failed Body/hind fits across three birds. Applied only Microraptor's proven Head and Body center offsets (not the failed bird centers). Final actual scoped rerun543/657, melee195/201; all 114 fit failures and six melee failures are the birds, Microraptor's individual probes passed. In the 84-shot matrix,72 positive attempts (45 correct named zone/27 wrong,64 exact posed-skin segments,5 extension-only,3 empty),12 deliberate misses (3 wrongly accepted,9 none). Six Microraptor stop overlays recover naturally at tick51 rather than original40; no gameplay recovery change.
- Final candidate repeat cleanup168/229. Microraptor's first Body shot passes, later eight Body aims accept near HL for0.8 instead of1.0 HP; terminal kill and shaft cleanup pass but equivalence is not proven. It is held for repeated contact and full visible skin clearance even though the individual probes passed. Bird overlap/flight situation still blocked as in B16.
- Actual independent named clip proof137/137, 41 candidate species-clips, 23 matched original durations,1,984 actual source/candidate image frames. Reels show matching original or labelled new named clips, not live flight, gliding, damage or pathing. Preserve Big Steve's reaction work separately. No blanket enable, game repository production replacement, damage/collision shape edits, or merge to overhaul.
Matched source repeat cleanup173/229 (56 failures, only two Microraptor weak damage). Candidate168/229 worsened; Microraptor eight actual weak damage discrepancies. Primary flag gate69/69 excludes all four.
