# Christ Fallow wildlife motion rollout — batch 10

**Review only.** Exact batch flag `--wildlife-rollout-b10`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Alpine Marmot | quad | 1040 | 4320 | 055c2a7c05ababd36b13d203e7e3dab054e7264dabcfc01613f80bde7e02718e |
| Ground Squirrel | quad | 1028 | 3196 | eb5d7c9cf54f58aac82c033787e8a1d817b9dca1a7db37cd356c1f7d8910a123 |
| Chuckwalla | quad | 1040 | 4778 | fdfb62450ea698fd36edca465b718a8f2ff30c085655c137558299f06e819a8a |
| Leptictidium | quad | 1064 | 4338 | 7c93ec7ac7e0f1bbcda12dfe506b370f84e9cf612fd2dc10b56f54efaa9c5b7e |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Alpine Marmot | 360/360 | 0.000000 | 20.354 | 2.491 | 0 |
| Ground Squirrel | 360/360 | 0.000000 | 1.024 | 0.032 | 0 |
| Chuckwalla | 360/360 | 0.000000 | 1401.676 | 27.781 | 0 |
| Leptictidium | 360/360 | 0.000000 | 0.937 | 0.022 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb10cleanup_off | 204/204 | 0 | No reported assertion failures |
| wb10cleanup_on | 201/204 | 1 | splitstone_canyon/chuckwalla death; splitstone_canyon/chuckwalla death removes all previous shafts; splitstone_canyon/chuckwalla death clears shafts |
| wb10cleanup_on3 | 201/204 | 1 | splitstone_canyon/leptictidium death; splitstone_canyon/leptictidium death removes all previous shafts; splitstone_canyon/leptictidium death clears shafts |
| wb10cleanup_on4 | 201/204 | 1 | splitstone_canyon/chuckwalla death; splitstone_canyon/chuckwalla death removes all previous shafts; splitstone_canyon/chuckwalla death clears shafts |
| wb10combat_off | 161/163 | 1 | leptictidium melee Legs_FL independent skinned triangle; leptictidium melee Legs_HR independent skinned triangle |
| wb10combat_on | 163/163 | 0 | No reported assertion failures |
| wb10combat_on2 | 163/163 | 0 | No reported assertion failures |
| wb10combat_on4 | 163/163 | 0 | No reported assertion failures |
| wb10continue_off | 11/11 | 0 | No reported assertion failures |
| wb10continue_on | 11/11 | 0 | No reported assertion failures |
| wb10dynamic | 51/51 | 0 | No reported assertion failures |
| wb10fit_off | 511/548 | 1 | himalayan_marmot stop Legs_FL arrow damage; himalayan_marmot stop Legs_FL shaft follows visible bone; himalayan_marmot stop Legs_FR arrow damage; himalayan_marmot stop Legs_FR shaft follows visible bone; european_ground_squirrel idle Legs_FL arrow damage; e... |
| wb10fit_on | 599/632 | 1 | himalayan_marmot walk Legs_FR arrow damage; himalayan_marmot walk Legs_FR shaft follows visible bone; himalayan_marmot walk Legs_FR impact-time actual zone and skin ray; himalayan_marmot stop Head shaft follows visible bone; himalayan_marmot stop Body shaft... |
| wb10fit_on2 | 606/632 | 1 | himalayan_marmot stop Head shaft follows visible bone; himalayan_marmot stop Body shaft follows visible bone; himalayan_marmot stop Legs_FL shaft follows visible bone; himalayan_marmot stop Legs_FR shaft follows visible bone; himalayan_marmot stop Legs_HL s... |
| wb10fit_on3 | 630/632 | 1 | european_ground_squirrel walk Legs_FR arrow damage; european_ground_squirrel walk Legs_FR impact-time actual zone and skin ray |
| wb10fit_on4 | 632/632 | 0 | No reported assertion failures |
| wb10gate_on | 59/59 | 0 | No reported assertion failures |
| wb10perf_off | 56/56 | 0 | No reported assertion failures |
| wb10perf_on | 56/56 | 0 | No reported assertion failures |
| wb10refit | 62/62 | 0 | No reported assertion failures |
| wb10refit3 | 48/48 | 0 | No reported assertion failures |
| wb10route_off | 56/56 | 0 | No reported assertion failures |
| wb10route_on | 64/64 | 0 | No reported assertion failures |
| wb10terrain_off | 72/72 | 0 | No reported assertion failures |
| wb10terrain_on | 71/72 | 1 | Near teleport splitstone_canyon/chuckwalla |
| wb10terrain_proof_on | 72/72 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Alpine Marmot | 5.480 | 6.875 | +1.395 |
| Ground Squirrel | 5.385 | 7.104 | +1.719 |
| Chuckwalla | 5.358 | 7.169 | +1.811 |
| Leptictidium | 5.562 | 7.080 | +1.518 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base 8fc5b75541d41b0aaaaf3051421d65e597f6df13. CONDITIONAL GO for Himalayan marmot, European ground squirrel and Leptictidium under --wildlife-rollout-b10. Chuckwalla is diagnostic-only (NO-GO normal activation) under --wildlife-rollout-b10-hold-chuckwalla; its turns show high planted-foot drift and it twice failed the final shot/death cleanup sequence. Preserve original behavior.

- Exact approved 4320/3196/4778/4338 triangle candidates, original rigs, binds, marker transforms and source clip tracks all preserved. Already present in regional_review; no production model change or new generation. No initial sole corrections.
- Matched route64/64 versus source56/56, all active 1440 ticks with no unsupported ticks and exact game travel. Chuckwalla measured turn p95 planted drift1.402m/s, p99 anchor error27.78mm (large relative to 0.207m body height); hold rather than disguise. The other three max20.35mm/s and p99 2.491mm (marmot turn); full skin min -8.85mm (Leptictidium), integration review for soles. Terrain original72/72, candidate71/72 due Chuckwalla near-teleport check comparing stance radius to body height; exact rest sole radii 0.221-0.297m exceed height before any movement. Independent anatomical teleport proof72/72; Chuckwalla actual root radii244-265mm exceed height but ideal errors41-53mm within measured limb-length bound, all anchors 2.50-2.85m from old root. Original failure retained; high turn drift remains genuine. Performance56/56 each; cold Continue11/11 each. Relative local timings above.
- Source projectiles511/548, 37 pre-existing failures. Actual candidate fit599/632 then606/632, extended recovery630/632. Dynamic grids51/51,62/62,48/48; deliberate weighted skin median alternate FR (squirrel) resolves final moving region error. Final actual projectile632/632:84 real shots,72 positive,12 misses;57 exact posed skin segments,15 forward-extension-only,0 wholly empty. No change to shape dimensions, semantic zones, game speed or damage authority.
- All four fast-flee animals failed the original 40-tick stop-recovery assertion although HP, selected bones and skin were correct. Separate extended test up to360 ticks observed candidate restored at tick51 (0.85s); keep original results visible, no claim of 40-tick recovery. Existing reaction fallback unchanged.
- Final melee163/163 versus baseline161/163 (Leptictidium FL and HR source skin misses). Staged source and candidate attacks produce same damage at ticks81/156, all four lack authored mapped Bite: visual attack-only hold, never synthesize/remap or alter AI timing.
- Final repeated weak impacts/cleanup201/204; two Chuckwalla terminal projectile misses (final HP46 unchanged, observer no rendered contact); one earlier Leptictidium final shot predicted posed skin but did not damage, subsequent successful final shot and all visual cleanup. All nine weak body shots were tested on each, death and cap assertions retained. Source repeated cleanup204/204, all four terminal kills, so candidate misses are genuine new observed deviations, not proven inherited. Final primary gate listed in table. Treat remaining terminal-shot sensitivity and extended-only positive contacts as a live qualification boundary. No blanket enable, no overwrite or merge/push to overhaul. Big Steve owns separate reactions.


Visual evidence note: the existing height-scaled QA camera crops the long, low Chuckwalla at some matched moments; treat the clip as foot/contact study, not a full silhouette showcase. Other rig/pose evidence remains in the raw logs.
