# Christ Fallow wildlife motion rollout — batch 18

**Review only.** Exact batch flag `--wildlife-rollout-b18`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Wild Turkey | winged_bird | 600 | 3608 | 2fff1093147e49c3729bea48dd91adcbbef06878dcfc6f5d5dbdbb0c1402f8c0 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Wild Turkey | 360/360 | 0.000000 | 0.892 | 0.019 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb18birdclips | 89/89 | 0 | No reported assertion failures |
| wb18cleanup_off | 92/110 | 1 | sunbough_forest/wild_turkey repeated body zone; sunbough_forest/wild_turkey real weak damage; sunbough_forest/wild_turkey repeated body zone; sunbough_forest/wild_turkey real weak damage; sunbough_forest/wild_turkey repeated body zone; sunbough_forest/wild_... |
| wb18cleanup_on | 92/110 | 1 | sunbough_forest/wild_turkey repeated body zone; sunbough_forest/wild_turkey real weak damage; sunbough_forest/wild_turkey repeated body zone; sunbough_forest/wild_turkey real weak damage; sunbough_forest/wild_turkey repeated body zone; sunbough_forest/wild_... |
| wb18combat_off | 103/105 | 1 | wild_turkey melee Body zone; wild_turkey melee Legs_HR zone |
| wb18combat_on | 103/105 | 1 | wild_turkey melee Body zone; wild_turkey melee Legs_HR zone |
| wb18continue_off | 8/8 | 0 | No reported assertion failures |
| wb18continue_on | 8/8 | 0 | No reported assertion failures |
| wb18fit_off | 169/196 | 1 | wild_turkey idle Body correct region; wild_turkey idle Body arrow damage; wild_turkey idle Body shaft follows visible bone; wild_turkey idle Legs_HL correct region; wild_turkey idle Legs_HL arrow damage; wild_turkey idle Legs_HL shaft follows visible bone; ... |
| wb18fit_on | 184/217 | 1 | wild_turkey idle Body correct region; wild_turkey idle Body arrow damage; wild_turkey idle Body impact-time actual zone and skin ray; wild_turkey idle Legs_HL correct region; wild_turkey idle Legs_HL arrow damage; wild_turkey idle Legs_HL impact-time actual... |
| wb18gate_on | 70/70 | 0 | No reported assertion failures |
| wb18perf_off | 73/73 | 0 | No reported assertion failures |
| wb18perf_on | 73/73 | 0 | No reported assertion failures |
| wb18refit | 74/76 | 1 | sunbough_forest/wild_turkey Legs_HL three-pose dynamic fit; sunbough_forest/wild_turkey Legs_HR three-pose dynamic fit |
| wb18route_off | 73/73 | 0 | No reported assertion failures |
| wb18route_on | 75/75 | 0 | No reported assertion failures |
| wb18terrain_off | 80/80 | 0 | No reported assertion failures |
| wb18terrain_on | 80/80 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Wild Turkey | 5.802 | 6.843 | +1.041 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.
## Final judgment / Big Steve handover

Base cb6681b7137279a0ce24703ac456995b171a0b65. NO-GO for live activation of Sunbough wild turkey; diagnostic-only --wildlife-rollout-b18-hold-wild-turkey. Exact approved 3,608-triangle model copied from previous verified release and imported. Original 11-joint rig/rest/inverse binds, all six marker transforms, source tracks and existing named clips preserved.

- Ground route75/75 vs source73/73, 360/360 active, exact game root/speed, zero unsupported ticks, max p95 planted drift0.892mm/s and p99 anchor0.019mm. Full skin min -57.388mm in Stop despite anchored lowest weighted point. Terrain80/80 both, relative perf73/73 both, fresh Continue8/8 both.
- Source fit169/196 and melee103/105; candidate184/217 and melee103/105. Actual 21 arrow attempts:18 positive,18 exact skin segments but nine correct named zones and nine incorrect; all three deliberate misses pass. Candidate repeat cleanup92/110; existing overlapping Body/hind marker semantics persist. Focused position-only grid74/76, both hind fits failed, hence no grid edits applied. No masks, sizes, shape, capsule or damage edits were introduced. Retain original damage authority and hold actual contact integration.
- Regional entry uses DEER and Flight is not instantiated by the existing regional game path. Run and flight clips are authored separately; visual playback is not live flight or airborne contact. Existing source Bite is mapped but missing, fallback contact ticks81/156 and resulting target HP unchanged. No new gameplay attacks.
- Actual paired asset-only named clip review89/89, twelve candidate clips, six exact matched original clip durations,558 rendered frames. Includes named Run, Takeoff, FlightLoop, Land, Hop, Display and ForagePeck. Visual-only demonstration, not gameplay flight. No new assets, default switch, gameplay changes, or merge to overhaul.
- Source cleanup also 92/110 (18 inherited failures); the initial nine Body-aim arrows hit Wing FL for 0.8 HP instead of 1.0 on the source. Final primary-flag isolation gate 70/70, no live candidate activated.
