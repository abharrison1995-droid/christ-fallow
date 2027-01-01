# Earthroot fighting grounds - existing native geometry and real route qualification
**CONDITIONAL GO for isolated settlement layout and approaches.** Base 315b7a233ad05f165860231bcfdab9e55fcce487 (published civilian shelter), branch little-steve/earthroot-fighting-grounds-review. No production scripts changed. No new combat/damage, encounter, movement, weapon timing/reach, collision shape, balance or default switch. Dotted colored routes are review-only rendering, not permanent roads or gameplay objects.

## Layout and reproducible sources
The actual previous approved capitalgrowth_final_ridge_04 generated native review fixture, same Earthroot seed 3012, has 120 native defence records (114 PALISADE_WALL, 3 STANDING_STONE_GATE, 3 WATCHTOWER including original internal gate/tower). Geometry-only file ../capitalgrowth_final_ridge_04_geometry.json records exact type/position/rotation, no HP, resident, resource or campaign save data. Original generated source SHA256 66c5749c1a65dc04a81b409668efca3436656a12a7ce192f68d23fb883674be8. EN1 actual independent 3-site fixture SHA256 dc32fe22f8d11d58ee3e405fb442e653fdc986cb577b420b886e97155e649ef8. Use original native assets and default BuildingEntity HP (not previous cosmetic tier3 preview multipliers); 118 new review fixture defence instances and 2 exact reused, same actual seed, no held placements. No original building, site or resident altered except the explicitly refitted single town gate yaw.

Capital: native defended perimeter, existing two intended perimeter gates and flanking towers, controlled approach into open central hearth. Actual gate-to-hearth-edge routes measured 56.20 and 51.20m; actual native chieftain capsule segments 5/5 and 4/4, both original piers block, 12/12 distributed wall sections block native nav and static shape cast. Capital overview and native gate close in board.

Town: original stone gate looked physically open but native path failed (coarse endpoint blocked; terrain flags0, gate clearance true). Instead of changing collision or nav, refit existing gate in place. Actual old yaw 4.77945137 rad -> 1.98785973 rad (equivalent gate axis correction roughly 20 degrees), zero translation, third attempted orientation. Same existing gate instance, original shape resources/offsets, original native HP, exact other buildings and residents/site identity. Actual complete native narrow-to-open route41.99m, all 5/5 chieftain capsule route segments, valid centre and physically blocked pier. No new wall or manufactured damage effect.

Tribal: existing open centre/hearth, no gates invented. Three actual radial approach directions (18.50,18.71,18.67m), native terrain/nav and exact native collider clearance, distinguish open fighting area from gated tiers. Preserve permanent settlement/lore decisions.

## Actual local Godot 4.8 Forward+ validation
| Run | Result | Evidence |
| --- | ---: | --- |
| 01 | 26/28 | Capital and tribal routes pass. Existing town gate physical aperture clear but native span/path blocked. Genuine negative retained. |
| 02 | 33/33 | Actual local existing town gate yaw fit (no movement) gives complete native route and original physical shape control; approved geometry manifest input. |
| 03final | 34/34 | Same native all-tier qualification plus actual isolated layout save; dark review route markers and matched overview/close engine screenshots. |
| 04cold | 27/27 | Actual fresh title Continue from 03final save, exact original native building types/positions/yaw/site identities/resident IDs; exact 114 wall sections retained without reconstructing ring. Same two capital and one town gate route/pier controls, 12 wall negatives, 3 tribe approaches. |

Native path worker plus staged static-space shape casts with actual native Chieftain collider, excluding dynamic actors for structural clearance checks. No claim of actual unaided live fights, group collision, mounted passage, projectile tactics or battle balance; native live physical combat should be separately qualified by Big Steve. No personal or QA campaign saves shipped.

## Run
Use tools/run-case.ps1 shared GPU lock with res://scripts/tools/verify_earthroot_fighting_grounds.gd, opt-in --earthroot-settlement-network --earthroot-fighting-grounds-review --source-save=<generated Earthroot EN1 review save> --ring-source=<geometry manifest absolute path>. For fresh title Continue, add --grounds-cold and use actual 03final generated native save; native route and collider tests rerun without new ring mounting. Gate fit is only within the isolated review tool; integration must explicitly use the yaw and native geometry contract, not activate a default.
