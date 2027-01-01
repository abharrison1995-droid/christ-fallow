# Consolidated settlement food, husbandry and raids handoff

All eleven isolated checkpoints are cumulative. Review a precise stage, not a blanket opt-in. 1,350/1,350 selected assertions across the chain (includes repeated cold and parser gates, not 1,350 separate playthroughs). Failed diagnostics and held behaviour remain in the individual reviews. R6 has 17 read-only source anchors, no new gameplay.

## F1 | 84/84 selected
- Branch: [little-steve/earthroot-provisions-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-provisions-review)
- Base: 68778dd65a899b184ec5cbb5839a385b04bfcb0b
- Final and independently reverified remote: 5cc08941e28ca6a8fc2b3bfa96fbe5f034eb727d
- Changed source/test files (3), plus 66 evidence/docs:
  - scripts/core/husbandry_review_coordinator.gd
  - scripts/entities/building_entity.gd
  - scripts/tools/verify_earthroot_provisions_review.gd

## F2 | 136/136 selected
- Branch: [little-steve/earthroot-recoverable-hunt-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-recoverable-hunt-review)
- Base: 5cc08941e28ca6a8fc2b3bfa96fbe5f034eb727d
- Final and independently reverified remote: b747a2bd0a1625d824ce4d2eafca822d3172f453
- Changed source/test files (2), plus 87 evidence/docs:
  - scripts/core/hunt_review_coordinator.gd
  - scripts/tools/verify_earthroot_recoverable_hunt.gd

## F3 | 73/73 selected
- Branch: [little-steve/earthroot-broken-haul-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-broken-haul-review)
- Base: b747a2bd0a1625d824ce4d2eafca822d3172f453
- Final and independently reverified remote: f54fd4c509f001610f0e6ef9afcc556daa56c531
- Changed source/test files (6), plus 112 evidence/docs:
  - scripts/core/game_state.gd
  - scripts/core/hunt_review_coordinator.gd
  - scripts/tools/verify_earthroot_broken_haul.gd
  - scripts/tools/verify_earthroot_broken_melee.gd
  - scripts/tools/verify_earthroot_broken_wounded_cold.gd
  - scripts/tools/verify_earthroot_recoverable_hunt.gd

## F4 | 111/111 selected
- Branch: [little-steve/earthroot-mixed-herd-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-mixed-herd-review)
- Base: f54fd4c509f001610f0e6ef9afcc556daa56c531
- Final and independently reverified remote: 049649863d39f30bb4db91577779f42ddd697230
- Changed source/test files (5), plus 54 evidence/docs:
  - scripts/core/campaign_save.gd
  - scripts/core/hunt_review_coordinator.gd
  - scripts/core/husbandry_review_coordinator.gd
  - scripts/entities/building_entity.gd
  - scripts/tools/verify_earthroot_mixed_herd.gd

## F5 | 73/73 selected
- Branch: [little-steve/earthroot-safe-capture-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-safe-capture-review)
- Base: 049649863d39f30bb4db91577779f42ddd697230
- Final and independently reverified remote: 0ba1f46ef9b5fa6241ff84b3a52fe433842d8dba
- Changed source/test files (4), plus 50 evidence/docs:
  - scripts/core/husbandry_review_coordinator.gd
  - scripts/entities/unit_ai_routines.gd
  - scripts/tools/verify_earthroot_mixed_herd.gd
  - scripts/tools/verify_earthroot_safe_capture.gd

## F6 | 83/83 selected
- Branch: [little-steve/earthroot-lean-days-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-lean-days-review)
- Base: 0ba1f46ef9b5fa6241ff84b3a52fe433842d8dba
- Final and independently reverified remote: c8b1e8b897c7a852e3c4c1db4229c48c2c6e3563
- Changed source/test files (4), plus 55 evidence/docs:
  - scripts/core/game_state.gd
  - scripts/core/hunt_review_coordinator.gd
  - scripts/core/husbandry_review_coordinator.gd
  - scripts/tools/verify_earthroot_lean_days.gd

## R1 | 44/44 selected
- Branch: [little-steve/earthroot-raid-camps-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-raid-camps-review)
- Base: c8b1e8b897c7a852e3c4c1db4229c48c2c6e3563
- Final and independently reverified remote: b2c9cdc707c09e634094365c91fcbcc3f07f291a
- Changed source/test files (1), plus 60 evidence/docs:
  - scripts/tools/verify_earthroot_raid_camps.gd

## R2 | 186/186 selected
- Branch: [little-steve/earthroot-empty-raid-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-empty-raid-review)
- Base: b2c9cdc707c09e634094365c91fcbcc3f07f291a
- Final and independently reverified remote: bce4f5e630082b186622a8d8a9b76cc13e00159d
- Changed source/test files (7), plus 99 evidence/docs:
  - scripts/core/campaign_save.gd
  - scripts/core/raid_review_rules.gd
  - scripts/core/rival_colony_rules.gd
  - scripts/core/travelling_groups.gd
  - scripts/systems/faction_controller.gd
  - scripts/tools/verify_earthroot_empty_raid.gd
  - scripts/tools/verify_earthroot_raid_save_gate.gd

## R3 | 194/194 selected
- Branch: [little-steve/earthroot-raid-loot-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-raid-loot-review)
- Base: bce4f5e630082b186622a8d8a9b76cc13e00159d
- Final and independently reverified remote: 3bd5cde6eae48df86b745e18ffda226999111c4a
- Changed source/test files (13), plus 110 evidence/docs:
  - scripts/core/campaign_save.gd
  - scripts/core/game_state.gd
  - scripts/core/raid_loot_envelope.gd
  - scripts/core/raid_loot_review.gd
  - scripts/core/settlement_registry.gd
  - scripts/core/travelling_groups.gd
  - scripts/entities/building_entity.gd
  - scripts/entities/human_unit.gd
  - scripts/entities/human_unit_visuals.gd
  - scripts/tools/verify_earthroot_empty_raid.gd
  - scripts/tools/verify_earthroot_raid_loot.gd
  - scripts/tools/verify_earthroot_raid_loot_save_gate.gd
  - scripts/tools/verify_earthroot_raid_loot_terminal.gd

## R4 | 252/252 selected
- Branch: [little-steve/earthroot-raid-recovery-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-raid-recovery-review)
- Base: 3bd5cde6eae48df86b745e18ffda226999111c4a
- Final and independently reverified remote: 2f2241180e20f9033fa20b9461c0aeb72940aa1a
- Changed source/test files (9), plus 126 evidence/docs:
  - scripts/core/raid_loot_envelope.gd
  - scripts/core/raid_loot_review.gd
  - scripts/core/travelling_groups.gd
  - scripts/tools/verify_earthroot_raid_loot_terminal.gd
  - scripts/tools/verify_earthroot_raid_outbound_midnight.gd
  - scripts/tools/verify_earthroot_raid_recovery.gd
  - scripts/tools/verify_earthroot_raid_recovery_gate.gd
  - scripts/tools/verify_earthroot_raid_recovery_off.gd
  - scripts/tools/verify_earthroot_raid_recovery_stranded.gd

## R5 | 114/114 selected
- Branch: [little-steve/earthroot-polity-review](https://github.com/abharrison1995-droid/christ-fallow/tree/little-steve/earthroot-polity-review)
- Base: 2f2241180e20f9033fa20b9461c0aeb72940aa1a
- Final and independently reverified remote: dc9e476bb8ba1f55ef5ff8f07d6e4a887e44e1e0
- Changed source/test files (5), plus 83 evidence/docs:
  - scripts/core/campaign_save.gd
  - scripts/core/earthroot_polity_envelope.gd
  - scripts/core/earthroot_polity_review.gd
  - scripts/core/game_state.gd
  - scripts/tools/verify_earthroot_polity.gd

## R6
Docs-only branch from R5. Actual authority and independent local site inventory prerequisites are open; no town/capital/player raid activation. See REVIEW.md and audit.json for the 17 verified source anchors and acceptance order.

PDF SHA-256: 246ac82ee2661c76688029677d0a5933e3ddc3980111765f699fbed53a9683c5
PDF bytes: 4116162

No changes to overhaul. Big Steve qualifies against the main-device candidate; none of these isolated checks is campaign-wide qualification.
