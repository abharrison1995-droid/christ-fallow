# Christ Fallow wildlife motion rollout — batch 01

**Review only.** Exact batch flag `--wildlife-rollout-b01`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Irish Elk | quad | 1300 | 4746 | 12d137cff7cab8f6c361c6319effa8e1a89f49529474d90fe573f288e7fee79e |
| Steppe Saiga | quad | 1160 | 5846 | 5e1fda9b46ddf109d15f32f9fe71acfbff1fdf1442dae1315865d3a013932611 |
| Canyon Bighorn | quad | 1172 | 5972 | ec620ef574cfc0e0a4dcdc3ce87089096bdfda1e221accc23e68582d34032a6e |
| Mountain Goat | quad | 1132 | 4788 | a42a4c72f90d6dbbb63cbe10694b3e16e12da3f44bb35ed551000f628bf96a40 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Irish Elk | 360/360 | 0.000000 | 1.024 | 0.021 | 0 |
| Steppe Saiga | 360/360 | 0.000000 | 0.964 | 0.020 | 0 |
| Canyon Bighorn | 360/360 | 0.000000 | 0.944 | 0.019 | 0 |
| Mountain Goat | 360/360 | 0.000000 | 1.369 | 0.021 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb01cleanup_on | 168/168 | 0 | No reported assertion failures |
| wb01combat_off | 125/131 | 1 | irish_elk melee Legs_HR independent skinned triangle; saiga melee Legs_HR independent skinned triangle; earthroot_highlands/saiga actual chase/attack damage; earthroot_highlands/saiga imported Bite; desert_bighorn_sheep melee Legs_HR independent skinned tri... |
| wb01combat_off2 | 126/130 | 1 | irish_elk melee Legs_HR independent skinned triangle; saiga melee Legs_HR independent skinned triangle; desert_bighorn_sheep melee Legs_HR independent skinned triangle; harrington_goat melee Legs_HR independent skinned triangle |
| wb01combat_on | 130/130 | 0 | No reported assertion failures |
| wb01continue_off | 11/11 | 0 | No reported assertion failures |
| wb01continue_on | 11/11 | 0 | No reported assertion failures |
| wb01fit_off | 494/512 | 1 | irish_elk idle Legs_HL visible triangle line; irish_elk idle Legs_HR visible triangle line; irish_elk walk Legs_HL visible triangle line; irish_elk walk Legs_HR visible triangle line; irish_elk stop Legs_HL visible triangle line; saiga idle Legs_HL visible ... |
| wb01fit_on | 511/512 | 1 | saiga stop Legs_FR shaft follows visible bone |
| wb01fit_trial | 499/512 | 1 | irish_elk idle Legs_HL visible triangle line; irish_elk idle Legs_HR visible triangle line; irish_elk walk Legs_HL visible triangle line; irish_elk walk Legs_HR visible triangle line; irish_elk stop Legs_HL visible triangle line; saiga idle Legs_HL visible ... |
| wb01gate_on | 23/23 | 0 | No reported assertion failures |
| wb01impact_on | No complete receipt | 1 | SCRIPT ERROR: Parse Error: Cannot infer the type of "side" variable because the value doesn't have a set type. |
| wb01impact_on2 | 14/15 | 1 | earthroot_highlands/saiga closer intended right fore attachment |
| wb01impact_on3 | 14/18 | 1 | earthroot_highlands/saiga actual aimed leg shot; earthroot_highlands/saiga shaft matches actual impact query; earthroot_highlands/saiga impact-time visible skin on same forward ray; earthroot_highlands/saiga visible-side intended right fore attachment |
| wb01perf_off | 20/20 | 0 | No reported assertion failures |
| wb01perf_on | 20/20 | 0 | No reported assertion failures |
| wb01route_off | 20/20 | 0 | No reported assertion failures |
| wb01route_on | 28/28 | 0 | No reported assertion failures |
| wb01search | 28/28 | 0 | No reported assertion failures |
| wb01terrain_off | 36/36 | 0 | No reported assertion failures |
| wb01terrain_on | 36/36 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Irish Elk | 5.173 | 6.534 | +1.361 |
| Steppe Saiga | 5.343 | 6.572 | +1.229 |
| Canyon Bighorn | 4.845 | 6.795 | +1.950 |
| Mountain Goat | 5.123 | 6.995 | +1.872 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base a770754ee8749a0b680956fdaf4a909373bce29a, prior opt-in fox/bison/mouflon/yak work unchanged. CONDITIONAL GO to review Irish elk, canyon bighorn and Harrington goat under --wildlife-rollout-b01; HOLD saiga from this flag and expose it only through --wildlife-rollout-b01-hold-saiga for deliberate diagnostic use. For exact replay of four-species pre-quarantine comparison, pass both flags. It is not a default switch or a recommendation to integrate all four.

- 1440 matched flat-ground ticks across four animals: 100% active, zero unsupported, root/speed trace exactly matched. Worst stage planted drift 1.369 mm/s, max anchor error 0.031 mm. Four full-skin minimum flat-ground gaps -0.214 to -0.443 mm (legacy: -180 to -223 mm); no asset geometry changes. Terrain tests 36/36 each, 31.1% slope, stone/cliff refusal, airborne/replant, teleport, actual save/load. Three stone traces differed by at most 0.443 mm root height; all other tested terrain root data identical. Cliff overlay deliberately relinquishes on discontinuities. Fresh-process Continue flag off/on 11/11, same disposable v5 save, held-W 36.3512878417969 m exact; all correct model paths observed before quarantine. Relative 12-actor benchmark in receipts, 20/20 each including 1/4/12.
- Initial source projectile suite 494/512 (18 inherited hind proxy centreline misses). First candidate after median calibration 499/512; actual 3-pose grid search 28/28; choose nearest 3/3 points on skin and same first marker, preserving bone/shape/zone. Eight runtime-only hind marker centres; candidate four-species final 511/512: all 84 actual arrows, 72 hits with selected semantic zone and observed launch skin intersections, 12 deliberate misses; exactly one intended marker vs actual impact bone confirmation failed (saiga FR at stop). Every damage expectation matched legacy. No new damage, timers, collision dimensions or asset edits.
- Focused actual impact-time audit: at 1.75m and 0.85m oblique standoff, saiga intended FR at launch but the projectile truly selected FL on impact (same semantic LEGS, 7.2 HP). A preceding QA sibling independently sampled exact next projectile segment: long ray crossed 2 real posed triangles; short ray crossed 0 in exact segment, 2 on the following 0.45m extension. In both cases actual projectile attached to the actual selected FL bone; not an attachment remapping bug. Separate visible-side 0.65m diagnostic shot missed after launch even though its launch line crossed 2 triangles. Keep exact stop/right-fore aim and near-edge volume timing HOLD, no claim of perfect skin contact. These are real failed diagnostics, not hidden or removed; see all original receipts and chosen quarantine distinction.
- Corrected legacy melee/source-clip suite 126/130 (four inherited source rear-right empty-triangle probes); candidate 130/130. 16 actual game-sweep hits and 4 misses across four species; each hit registered once with original damage/knockback and a visible skin ray, all misses zero. Repeated weak actual arrows/death cleanup 168/168: nine weak arrows plus lethal on each species, eight visual cap, bone following, death cleanup; after natural five-second flee the same actor was re-staged if necessary, HP/shafts retained. No new attacks or AI behavior. Staged source chase tests preserve zero-windup, 1.25 s cooldown, damage ticks 81/156 on each model, but actual head contact can lag. Saiga has no authored Bite; source timer 0.36 remains and original Idle runs instead of a visible attack. This is inherited and held, not a new attack to add. Other exact approved named animations played in isolated asset study: Idle/Walk or Walk_Grounded/Run, source mapped attack where present, Hit/Death, Jump where present. Source attack/Hit/Death/terrain fallback still shows original rig; Big Steve owns the later reaction fix. Treat no authored jump/pounce/attack as a new runtime rule.
- Candidate primary review flags are isolated, source fox/bison and pilot2 flags unchanged. Actual no-cross-pilot and no default activation. No production activation, no merge or push to overhaul. Rollback is drop candidate branch/flag (no save schema changes), original visual and gameplay remain.

The 46.27s actual comparison MP4 includes matched normal-camera route, real arrow impacts, staged chase/attack and separately labelled source reaction/jump poses. Exact SHA and raw logs, scripts, visual capture index, metrics and patch are preserved in the review branch/evidence pack. Big Steve should review and integrate these flags separately, preserve the withheld saiga diagnostic state and perform main-PC qualification before enabling anything.


Final three-species primary gate wb01gate_on 23/23: actual three routes active, saiga denied without its separate held diagnostic flag, all prior flags denied; no source/default change.
