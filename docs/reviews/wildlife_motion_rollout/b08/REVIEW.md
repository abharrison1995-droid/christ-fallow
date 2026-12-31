# Christ Fallow wildlife motion rollout — batch 08

**Review only.** Exact batch flag `--wildlife-rollout-b08`. No default enable, no gameplay balance change, no production merge. The game owns travel, damage and attack timing; Big Steve owns the later reaction checkpoint.

## Input and scope

| Species | Family | Source triangles | Approved triangles | Candidate SHA-256 |
|---|---|---:|---:|---|
| Amargasaurus | quad | 1348 | 4865 | 23f88e887842666dcc040fcf6b063669ec81071510196b6727a7782735212233 |
| Kentrosaurus | quad | 1444 | 4494 | da1345465221a033e77b48c2d5630588837aba157ea9c788ced4803076295b52 |
| Forest Mastodon | quad | 1360 | 5060 | 9213ab4f4fa66c6dba2cbbcfd7337c11044252c210ed95db886a917d619e5e31 |
| Fernback Brachiosaurus | quad | 1220 | 4572 | e1f4f3f2a3af923aaadd2c3aace8e6db3f11af115bacf7ce98c3e7cb53505be7 |

Exact source rig, binds, original named track data and marker node transforms checked in asset-contracts.json. Candidate GLBs are from the previously approved higher-detail motion pack. No new generation. Runtime proxies only may have been calibrated, not exported mesh geometry.

## Actual matched movement and terrain

| Species | Active route ticks | Maximum root delta (m) | Maximum p95 planted drift (mm/s) | Maximum p99 anchor error (mm) | Unsupported active ticks |
|---|---:|---:|---:|---:|---:|
| Amargasaurus | 360/360 | 0.000000 | 1.024 | 0.022 | 0 |
| Kentrosaurus | 360/360 | 0.000000 | 1.024 | 0.027 | 0 |
| Forest Mastodon | 360/360 | 0.000000 | 1.024 | 0.026 | 0 |
| Fernback Brachiosaurus | 360/360 | 0.000000 | 1.024 | 0.032 | 0 |

Full deformed mesh samples and terrain-specific measurements are in route/terrain metrics and qualification.json. Matched route and speed compare only the tested case; do not infer performance or contacts for untested species.

## Actual test runs

| Run | Passed / checked | Exit | Findings |
|---|---:|---:|---|
| wb08cleanup_on | 196/196 | 0 | No reported assertion failures |
| wb08combat_off | 157/158 | 1 | american_mastodon melee Legs_FL zone |
| wb08combat_on | 158/158 | 0 | No reported assertion failures |
| wb08continue_off | 11/11 | 0 | No reported assertion failures |
| wb08continue_on | 11/11 | 0 | No reported assertion failures |
| wb08fit_off | 532/540 | 1 | american_mastodon idle Legs_FL correct region; american_mastodon idle Legs_FL arrow damage; american_mastodon idle Legs_FL shaft follows visible bone; american_mastodon stop Head arrow damage; american_mastodon stop Head shaft follows visible bone; american... |
| wb08fit_on | 624/624 | 0 | No reported assertion failures |
| wb08perf_off | 48/48 | 0 | No reported assertion failures |
| wb08perf_on | 48/48 | 0 | No reported assertion failures |
| wb08route_off | 48/48 | 0 | No reported assertion failures |
| wb08route_on | 56/56 | 0 | No reported assertion failures |
| wb08terrain_off | 64/64 | 0 | No reported assertion failures |
| wb08terrain_on | 64/64 | 0 | No reported assertion failures |

## Relative local timing

| Species | 12-actor median physics off (ms) | On (ms) | Delta (ms) |
|---|---:|---:|---:|
| Amargasaurus | 5.750 | 6.883 | +1.133 |
| Kentrosaurus | 5.686 | 7.174 | +1.488 |
| Forest Mastodon | 5.558 | 7.356 | +1.798 |
| Fernback Brachiosaurus | 5.861 | 7.052 | +1.191 |

Godot 4.8 Forward+ fixed 60 Hz, matched local actor counts, fresh isolated saves. Results include full overlay grounding/render cost, not isolated marker cost. No absolute FPS comparison with Big Steve, no crowd-scale guarantee.

## Held boundaries

- The source controller/AI owns movement and attack decisions. The approved clip alternatives are visual studies unless already mapped by the game. A staged target or blade segment is not a player mouse-input replay.
- Hit/death/attack and invalid-terrain states may return to legacy appearance. Preserve the separate contact-reaction work. No exact skinned-mesh collider claim; first-volume semantics can differ on edge/occlusion trajectories.
- No change to source timing, damage, stats, ID, collision capsule or save schema. Any source attack-contact mismatch is held, not repaired by invented timers.

See qualification.json for exact commands/receipts and failure messages in the evidence pack.

## Final judgment / Big Steve handover

Base a715af72fc763344193db7044155adeef6a4d2b3. CONDITIONAL GO for Amargasaurus, Kentrosaurus, American mastodon and fernback Brachiosaurus on --wildlife-rollout-b08. Brachiosaurus's originally missing Stomp is a visual-attack-only HOLD; do not add or guess a new mapping.

- Exact approved 4865/4494/5060/4572-triangle GLBs, original skeleton/rest/binds, marker transforms and source animation tracks preserved. Two previously approved Sunbough files copied into regional_review only; Godot headless import passed. No marker offset or sole changes were necessary.
- Matched flat route 56/56 versus source48/48, all 1440 active ticks, zero unsupported active ticks, exact game travel and speed. Max planted p95 drift1.024mm/s. Terrain64/64 each, zero matched root delta. Relative 1/4/12-actor perf48/48 each; profile the tested extra cost on the main PC. Fresh process Continue11/11 both.
- Source projectile532/540 (eight inherited mastodon FL/Head region, bone attachment and damage discrepancies). Candidate624/624, actual 84 arrows:72 positive,12 deliberate misses. 67 of72 positive actual sampled segments cross posed skin, five same-direction extended rays only, no empty rays. No precise skinned-mesh collider claim. Actual staged contact melee158/158 versus source157/158 (mastodon FL inherited). Cleanup196/196, repeated impact and death.
- Actual attack damage timing and player HP exactly match: Amargasaurus and mastodon Attack tick138; Kentrosaurus FrontRam105; Brachiosaurus source maps Stomp but has no authored Stomp, damage at138 in both. Keep Brachiosaurus attack visuals held rather than guessing a clip or changing damage; Hit/Death and other named clips tested as available. Original hit/attack fallback and separate reaction checkpoint remain Big Steve's work.
- All four locomotion/contact cases pass; opt-in gate56/56, previous flag separation intact. Preserve original game authority, no production overhaul edits or push. No default activation or live encounter performance sign-off.
