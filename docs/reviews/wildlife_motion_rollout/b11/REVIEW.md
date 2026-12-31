# Christ Fallow wildlife motion rollout — batch 11

**Review only.** Exact batch flag `--wildlife-rollout-b11`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Megalania | quad | 1076 | 5244 | 065b9aa6f37300e472ccca22005b9d2ec952efa978191167eccb6c2fd49f440c |
| Ringtail | quad | 1192 | 4226 | f5fae080bdcc9f907133a9ad2f8bc619bd1931244be6aa538d1442a21a543847 |
| Rock Hyrax | quad | 1028 | 4362 | d71fd12fc21319ab3de30a485f15fbf1b094758f8ec6c57fcc39a7569a7e0a67 |
| Forest Badger | quad | 1104 | 4342 | 2b4b536e4927a1a73956cbd6d293d0c5bbce0c8ceb0c51cb9fce2746d4cb005d |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Megalania | 360/360 | 0.000000 | 1.024 | 11.540 | 0 |
| Ringtail | 360/360 | 0.000000 | 1.024 | 0.019 | 0 |
| Rock Hyrax | 360/360 | 0.000000 | 188.428 | 3.740 | 0 |
| Forest Badger | 360/360 | 0.000000 | 1.149 | 0.024 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb11cleanup_on | 208/208 | 0 | No reported assertion failures |
| wb11cleanup_on3 | 208/208 | 0 | No reported assertion failures |
| wb11cleanup_on4 | 208/208 | 0 | No reported assertion failures |
| wb11combat_off | 171/172 | 1 | ringtail melee Legs_HR independent skinned triangle |
| wb11combat_on | 172/172 | 0 | No reported assertion failures |
| wb11combat_on2 | 172/172 | 0 | No reported assertion failures |
| wb11combat_on4 | 172/172 | 0 | No reported assertion failures |
| wb11continue_off | 11/11 | 0 | No reported assertion failures |
| wb11continue_on | 11/11 | 0 | No reported assertion failures |
| wb11dynamic | 53/53 | 0 | No reported assertion failures |
| wb11fit_off | 547/552 | 1 | ringtail idle Legs_HL visible triangle line; ringtail idle Legs_HR visible triangle line; ringtail walk Legs_HL visible triangle line; ringtail walk Legs_HR visible triangle line; ringtail stop Legs_HL visible triangle line |
| wb11fit_on | 620/636 | 1 | ringtail walk Legs_FR impact-time actual zone and skin ray; ringtail stop Head shaft follows visible bone; ringtail stop Body shaft follows visible bone; ringtail stop Legs_FL shaft follows visible bone; ringtail stop Legs_FR shaft follows visible bone; rin... |
| wb11fit_on2 | 620/636 | 1 | ringtail walk Legs_FR impact-time actual zone and skin ray; ringtail stop Head shaft follows visible bone; ringtail stop Body shaft follows visible bone; ringtail stop Legs_FL shaft follows visible bone; ringtail stop Legs_FR shaft follows visible bone; rin... |
| wb11fit_on3 | 632/636 | 1 | ringtail walk Legs_FR impact-time actual zone and skin ray; european_badger walk Legs_HL arrow damage; european_badger walk Legs_HL shaft follows visible bone; european_badger walk Legs_HL impact-time actual zone and skin ray |
| wb11fit_on4 | 635/636 | 1 | ringtail walk Legs_FR impact-time actual zone and skin ray |
| wb11gate_on | 63/63 | 0 | No reported assertion failures |
| wb11perf_off | 60/60 | 0 | No reported assertion failures |
| wb11perf_on | 60/60 | 0 | No reported assertion failures |
| wb11refit | 56/56 | 0 | No reported assertion failures |
| wb11refit3 | 56/56 | 0 | No reported assertion failures |
| wb11route_off | 60/60 | 0 | No reported assertion failures |
| wb11route_on | 68/68 | 0 | No reported assertion failures |
| wb11terrain_off | 76/76 | 0 | No reported assertion failures |
| wb11terrain_on | 75/76 | 1 | Near teleport splitstone_canyon/megalania |
| wb11terrain_proof_on | 76/76 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Megalania | 5.674 | 7.252 | +1.578 |
| Ringtail | 5.347 | 7.150 | +1.803 |
| Rock Hyrax | 5.391 | 7.051 | +1.660 |
| Forest Badger | 5.570 | 6.862 | +1.292 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base cfbdf1221d5434006d70c6f2d9140be23830a2d3. CONDITIONAL GO: Megalania, rock hyrax and European badger on --wildlife-rollout-b11. Ringtail remains diagnostic-only under --wildlife-rollout-b11-hold-ringtail. Its moving right foreleg repeatedly accepted a hit with no posed-skin intersection despite correct damage and attached marker.

- Exact approved 5244/4226/4362/4342-triangle GLBs. Original skeleton/rest/binds, exact marker nodes and named source animation tracks preserved; only approved European badger copied into regional_review and imported. No initial sole correction. Review camera uses length as well as height for matching low-slung animals, QA only.
- Matched route68/68 vs source60/60, all 1440 active ticks, no unsupported ticks and identical game travel. Rock hyrax quick turn p95 drift188.4mm/s over 35 consecutive planted samples; p99 anchor3.74mm. Megalania recovery route anchor p99 11.54mm, p95 drift1.024mm/s; sampled full-skin minimum -58.7mm during roam (7.8% of body height), source -163.9mm. Improvements are not perfect grounding; closer toe/tail/slope and turn inspection required. Both remain opt-in review-only.
- Source terrain76/76, candidate original75/76 because the near-teleport criterion compared long-bodied Megalania's actual stance radius to its height .754m. Independent anatomical proof76/76, actual root distance .692-1.055m, ideal error .074-.167m within documented measured leg reach, separated from old root >=1.874m. Original receipt retained. Perf60/60 each and cold Continue11/11 each.
- Source projectile547/552 with five ringtail visible-skin ray failures. Dynamic53/53, focused56/56, alternative56/56. Candidate initial620/636, refit620/636, extended recovery632/636, final actual635/636 after the second weighted seed. 84 actual arrows;72 positives,12 deliberate misses,64 exact posed skin segments, seven same-direction extension-only, one wholly empty ringtail walk FR. Badger moving HL corrected by anatomically weighted fit; all other projectile checks pass. No original mesh or hit zone semantics/dimensions changed.
- Twelve ringtail/rock hyrax stop recovery failures at original40 ticks now witnessed returning to candidate overlay at tick51 (~0.85s) in separate extended observation, correctly attached throughout. Preserve legacy reaction behavior and original short-window failures.
- Final melee172/172 vs source171/172 (ringtail HR skin line inherited). Actual source/candidate attack damage timing and HP match: Megalania Bite first visual90, hits100/188 with original .16s windup; badger Bite98/173; ringtail and rock hyrax source Bite mapping without authored animation hits81/156. Hyrax attack visual held, never invent a clip or timing. Final repeat-impact cleanup208/208 (all nine weak shots and terminal deaths on each, eight-arrow cap cleanup); primary gate separately tested.
- Source damage, attack timers, movement, collision and save authority retained. No blanket enable or production asset overwrite; no merge or push to overhaul. Big Steve should qualify exact live contacts and separate reaction transitions, plus the movement caveats above.

Additional probe caveat: several turn/return lines to nominal Body center selected semantic leg zone first (Megalania/rock hyrax/badger and held ringtail); this is not an actual projectile or precise mesh hit. Real arrow proof covers idle/walk/stop, not every oblique turn. Check first-volume occlusion during live turns before integration.
