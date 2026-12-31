# Christ Fallow wildlife motion rollout — batch 16

**Review only.** Exact batch flag `--wildlife-rollout-b16`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Alpine Chough | winged_bird | 560 | 2102 | 67acc108229a65201ba208e58f8df1a349689ea3ef5a1254281178c278aeedbe |
| Golden Eagle | winged_bird | 560 | 2438 | 4be76cf24bc9520c37459b49044e68fc6c7e5e7b79f434f7b483cd32675e1753 |
| Highland Kestrel | winged_bird | 560 | 2600 | 7f91c564f9a7a94fa86b0a33eceab92076f15d86201262f1b670ae1fa4800a77 |
| Great Bustard | winged_bird | 560 | 2914 | 7d2021fca45c74b34bf06cfce70ae9ed7685ccd7326a2335d5af7ad8ec4cb16a |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Alpine Chough | 360/360 | 0.000000 | 157.219 | 1.067 | 0 |
| Golden Eagle | 360/360 | 0.000000 | 0.972 | 0.022 | 0 |
| Highland Kestrel | 360/360 | 0.000000 | 0.687 | 0.022 | 0 |
| Great Bustard | 360/360 | 0.000000 | 1.002 | 0.025 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb16bipedregression | 85/85 | 0 | No reported assertion failures |
| wb16birdclips | 138/138 | 0 | No reported assertion failures |
| wb16cleanup_off | 152/225 | 1 | crown_peaks/alpine_chough repeated body zone; crown_peaks/alpine_chough real weak damage; crown_peaks/alpine_chough repeated body zone; crown_peaks/alpine_chough real weak damage; crown_peaks/alpine_chough repeated body zone; crown_peaks/alpine_chough real ... |
| wb16cleanup_on | 153/225 | 1 | crown_peaks/alpine_chough repeated body zone; crown_peaks/alpine_chough real weak damage; crown_peaks/alpine_chough repeated body zone; crown_peaks/alpine_chough real weak damage; crown_peaks/alpine_chough repeated body zone; crown_peaks/alpine_chough real ... |
| wb16combat_off | 188/202 | 1 | alpine_chough melee Body zone; alpine_chough melee Legs_HR zone; golden_eagle melee Body zone; golden_eagle melee Legs_HR zone; golden_eagle melee Miss zone; golden_eagle melee Miss game damage and one per swing; golden_eagle melee Miss knockback; common_ke... |
| wb16combat_on | 191/202 | 1 | alpine_chough melee Body zone; alpine_chough melee Legs_HR zone; golden_eagle melee Body zone; golden_eagle melee Legs_HR zone; common_kestrel melee Body zone; common_kestrel melee Legs_HR zone; great_bustard melee Body zone; great_bustard melee Legs_HR zon... |
| wb16continue_off | 11/11 | 0 | No reported assertion failures |
| wb16continue_on | 11/11 | 0 | No reported assertion failures |
| wb16fit_off | 413/569 | 1 | alpine_chough idle Body correct region; alpine_chough idle Body arrow damage; alpine_chough idle Body shaft follows visible bone; alpine_chough idle Legs_HL correct region; alpine_chough idle Legs_HL arrow damage; alpine_chough idle Legs_HL shaft follows vi... |
| wb16fit_on | 490/653 | 1 | alpine_chough idle Body correct region; alpine_chough idle Body arrow damage; alpine_chough idle Body impact-time actual zone and skin ray; alpine_chough idle Legs_HL correct region; alpine_chough idle Legs_HL arrow damage; alpine_chough idle Legs_HL impact... |
| wb16gate_on | 65/65 | 0 | No reported assertion failures |
| wb16perf_off | 77/77 | 0 | No reported assertion failures |
| wb16perf_on | 77/77 | 0 | No reported assertion failures |
| wb16quadregression | 75/75 | 0 | No reported assertion failures |
| wb16refit | 79/92 | 1 | crown_peaks/alpine_chough Body three-pose dynamic fit; crown_peaks/alpine_chough Legs_HL three-pose dynamic fit; crown_peaks/alpine_chough Legs_HR three-pose dynamic fit; crown_peaks/golden_eagle Body three-pose dynamic fit; crown_peaks/golden_eagle Legs_HL... |
| wb16route_off | 77/77 | 0 | No reported assertion failures |
| wb16route_on | 85/85 | 0 | No reported assertion failures |
| wb16terrain_off | 93/93 | 0 | No reported assertion failures |
| wb16terrain_on | 93/93 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Alpine Chough | 5.386 | 6.449 | +1.063 |
| Golden Eagle | 5.326 | 6.646 | +1.320 |
| Highland Kestrel | 5.403 | 6.660 | +1.257 |
| Great Bustard | 5.703 | 6.585 | +0.882 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.
## Final judgment / Big Steve handover

Base f30711cfc87eef74287a52b3ee4bdb85b0a88240. NO-GO for live activation of Alpine Chough, Golden Eagle, Highland Kestrel and Great Bustard. Separate per-species diagnostics only; the primary flag activates none. The actual named clip review is ready for visual approval.

- All four exact approved bodies (2,102 / 2,438 / 2,600 / 2,914 tris), 11-joint rigs, original bone hierarchy/rest/inverse binds, exact source animation tracks and 6 existing markers. Reuse the actual two-bone hind chain with skin-weighted lower-bone sole endpoint, no synthetic joint, no altered asset/shape. Source/profile adapt only in opt-in contact overlay. Prior B13 biped regression85/85 and B12 quad75/75 passed on this implementation.
- Current regional wildlife catalogue maps these species to DEER; wildlife_entity.gd sets _nests_in_wild only for nonregional entries, so Flight is not instantiated. We cannot claim actual flight, aerial contacts, aerial terrain clearance, or natural airborne AI. Source fallback Bite has no authored Bite for all four. Actual forced chase timing/HP identical (81/156 ticks); no new gameplay attacks introduced. Chough, Eagle and Kestrel have no authored Run; diagnostic uses existing Walk_Grounded at the unchanged ground speed, not a new clip. Bustard has an authored Run.
- Matched ground route85/85 vs77/77, 1,440 active ticks, no unsupported active ticks and exact root/speed. Planted drift for three under1.002mm/s, Chough turn157.219mm/s (p99 anchor1.067mm); full visible skin sample Eagle stop -49.850mm, Bustard stop -44.662mm. These are poor clearance on small bodies even with a planted point. Terrain93/93 both, perf77/77 both, fresh Continue11/11 both. No main-PC FPS claim.
- Source actual fit413/569, source melee188/202. Candidate fit490/653, melee191/202. 84 shots,72 positive attempts (36 correct named zones,36 wrong;64 exact visible segment rays,4 extension-only,4 wholly empty),12 deliberate misses (7 false accepted,5 none). Candidate cleanup153/225. Focused position-only grid79/92, 13 failed; all four Body/HL/HR fail three-pose fit, Bustard Head also fails. No candidate center applied because the all-target grid gate failed; source marker shape/scale/semantic zone and gameplay contact authority intact. A more fundamental small-winged proxy redesign and flight/controller policy is needed; do not mask overlapping volumes via damage changes.
- Actual independent asset-only named-clip preview: 138/138 checks, 45 candidate species-clips including 24 matching original clips with identical duration (2,139 actual source/candidate captured frames at 31 normalized times per clip). Distinct named Takeoff, Glide/Soar/Hover/Display where present, FlightLoop, Land and relevant authored hop/forage/talon studies. No new action mapping, actual flight travel, or damage authority inferred from this reel.
- Keep existing title/audio/IDs/stats/AI/save schema and original reaction fallback; Big Steve's contact-react checkpoint stays separate. No default/blanket enable or merge to overhaul.
Matched source repeat-impact cleanup152/225 (73 failures), candidate153/225 (72); broad inherited contact problem remains, not sufficient to promote. Primary gate65/65, all four excluded.
