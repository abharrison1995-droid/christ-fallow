# Christ Fallow wildlife motion rollout — batch 05

**Review only.** Exact batch flag `--wildlife-rollout-b05`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Daeodon | quad | 1180 | 5042 | 0cbdbbd1d7289579438abd8eed41dd328404c3a325a671c42462ef05b5e63c62 |
| Brown Bear | quad | 1132 | 4730 | 331b619dd883c4f067b376e6f637c07814b8481fb8bc20b036b5e6feb851ce47 |
| Helmeted Muskox | quad | 1156 | 5464 | 5d6555d6e570b3dd3317e9ab24145a28c2a8576b00595fc06951ec83b4a6cf0a |
| Titanohyrax | quad | 1084 | 4438 | e39dd632a0780a8a20e14d305e90a5ba62e0b5983ede7cdcfbcde681a79401ea |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Daeodon | 360/360 | 0.000000 | 1.024 | 0.029 | 0 |
| Brown Bear | 360/360 | 0.000000 | 1.024 | 0.022 | 0 |
| Helmeted Muskox | 360/360 | 0.000000 | 1.233 | 0.022 | 0 |
| Titanohyrax | 360/360 | 0.000000 | 1.024 | 0.023 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb05cleanup_on | 184/184 | 0 | No reported assertion failures |
| wb05combat_off | 148/148 | 0 | No reported assertion failures |
| wb05combat_on | 148/148 | 0 | No reported assertion failures |
| wb05combat_on2 | 148/148 | 0 | No reported assertion failures |
| wb05continue_off | 11/11 | 0 | No reported assertion failures |
| wb05continue_on | 11/11 | 0 | No reported assertion failures |
| wb05dynamic | 28/28 | 0 | No reported assertion failures |
| wb05fit_off | 527/528 | 1 | daeodon walk Legs_HL visible triangle line |
| wb05fit_on | 611/612 | 1 | daeodon walk Legs_FL impact-time actual zone and skin ray |
| wb05fit_on2 | 612/612 | 0 | No reported assertion failures |
| wb05perf_off | 36/36 | 0 | No reported assertion failures |
| wb05perf_on | 36/36 | 0 | No reported assertion failures |
| wb05refit | 28/28 | 0 | No reported assertion failures |
| wb05route_off | 36/36 | 0 | No reported assertion failures |
| wb05route_on | 44/44 | 0 | No reported assertion failures |
| wb05terrain_off | 52/52 | 0 | No reported assertion failures |
| wb05terrain_on | 52/52 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Daeodon | 5.729 | 7.086 | +1.357 |
| Brown Bear | 5.463 | 7.121 | +1.658 |
| Helmeted Muskox | 5.501 | 7.106 | +1.605 |
| Titanohyrax | 5.761 | 7.576 | +1.815 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base 3edf7ee5132f1b68323f19d2e6acc3b2ae4334d8. CONDITIONAL GO all four heavy ground quadrupeds via --wildlife-rollout-b05: Daeodon, forest brown bear, Bootherium and Titanohyrax. Earlier flags and holds remain isolated, no default game changes, no game integration or rebalancing.

- Exact approved candidate GLBs (5042/4730/5464/4438 triangles) verified preserving rig/rest/bind, existing animation tracks and six marker node transforms. Forest bear approved source copied only into regional_review with established import settings. Actual weighted sole fit initially corrected four Daeodon foot sole points below the previous neutral reference by 68–75mm, and Bootherium four by 24–39mm (prepared.json). These are authored skin-aware runtime IK profile changes, not GLB geometry/root/controller edits.
- Actual matched flat route candidate 44/44 (legacy36/36), all four 360 ticks/100% active, zero unsupported active ticks, exact game root/speed. Maximum planted drift p95 1.233mm/s, minimum sampled actual skinned terrain gap -7.355mm. Terrain 52/52 each and root matched exactly. Performance relative 36/36 each, table above (1/4/12 actors). Actual disposable cold Continue 11/11 both, same movement and verified correct candidate paths.
- Original armoured SLATEBACK_BOAR base (armor8, body STAB resistance .15, cd1.6), original CAVE_BEAR unarmoured. Independent QA source-derived raw arrow expectation 7.65 Head,4.05 Body,3.6 Legs for armored species, raw weak arrow floors at 2. Original damage rule untouched. Baseline 527/528 (one inherited Daeodon walking HL skin ray). Weighted median plus dynamic grid 28/28 selected 3/3 runtime HL centre. Initial actual candidate 611/612 (single walking FL forward skin miss on Daeodon). Focused grid28/28, select closest independent 3/3 FL translation [0.07574576,0.11361864,0]m. All real final projectiles **612/612**, 84 real arrows (72 hits and 12 deliberate misses). 69 of 72 positives intersected actual posed skin in exact impact segment, 3 crossed only on same forward extension; no entirely empty forward ray. Not a perfect mesh collider but valid proxy fit on tested cases.
- Candidate final melee and original named clips **148/148**, matched legacy 148/148. Four hit regions and deliberate miss each, actual game damage and knockback, one per swing. Repeated weak body arrow/death cleanup 184/184, armored expected 2 HP damage on weak shot and enough lethal amount, all eight shaft cap and removal correct; body marker unchanged by final foreleg adjustment.
- Original mapped Bite (Daeodon/Titanohyrax), ClawSwipe (forest bear), HornCharge (Bootherium). Actual preserved source cooldown1.6 (armored)/1.25 (bear), zero windup, same matched chase damage timing/HP (one contact at tick105 for SLATEBACK family,117 bear). Each staged hero encounter starts living/full HP; no intervention during chase. Source control and physical contact/damage kept; jump/other named poses where present are played as asset-only proof. Original hit/death/attack visual fallback remains pending separate integration from Big Steve. No new encounters or behaviours activated.
- Core review flag tested 44/44; prior flags off unless explicitly enabled. No merge or push to overhaul. Rollback by dropping review flags/branch; the original game is untouched.
