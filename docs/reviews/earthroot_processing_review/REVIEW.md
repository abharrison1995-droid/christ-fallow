# Earthroot hearth food cycle — EN3
**Conditional GO** for the isolated opt-in review, not production activation. Base `0b17d447ab0009ab01b8871566f2b52302f97eeb` (published EN2), branch `little-steve/earthroot-processing-review`. No merge to overhaul, no personal saves, no campaign default or damage, timing, mount or food-balance changes.

## Real workflow
1. Actual native hunting party brings the selected carcass to its owner's completed campfire. A dry, walkable prep point avoids the physical hearth and existing decoration; two boar handlers carry the raw carcass there.
2. A real available hunter approaches and works for at least three seconds beside the raw carcass, then uses native movement and generic native crafting pose at the existing roasting spit for the remainder of six seconds actual work. Native night/dusk or interruption pauses work; a long interruption restarts the incomplete preparation, not the ledger material. Existing roast-spit meat dressing is decorative; the prototype does not pretend to have bespoke butcher or spit-turn IK.
3. Exactly one validated identity conversion (raw claim input to prepared claim output, 1:1; no new food-balance values) creates the existing native wrapped bundle visual. One villager picks it up, walks to the actual own storage pit, and only then commits the terminal credit. The original food/hide/bone amounts are conserved. No normal worker carry amount is set, avoiding native automatic credit.
4. Real natives choose and perform the existing RELAX_EAT hearth activity at dusk. One actual midnight ration charge per owner applies via original ColonyUpkeep rules: capital 34, town 13, tribal camp 6. No second resource debit for a visual social meal. This does not create a tracked individual meal item or food provenance by eater; stock remains faction-level generic food.
5. Native STATION and READY snapshots are permitted only with the added opt-in processing flag. The atomic game save stores stock and claim; a cold station save restarts unfinished work; a cold ready save restarts physical delivery without cooking again. Final strict identity validator rejects a forged marked nonidentity output (previous pure ledger intentionally supports caller-specified conversions, not authorized here).

## Actual qualification
Godot 4.8 Forward+ Vulkan, generated EN1 settlement seed 3012, same weak Windows test machine; native movement and actual combat, native storage, native dusk and actual midnight transition. Case 03 uses the final two-stage cooking implementation and explicit native schedule interruption. No QA-injected HP or direct stock credit.

| Case | Result | Evidence |
|---|---:|---|
| food01 | 29/29 | initial timed preparation, delivery, real meal and exact native ration; raw prop overlapped roast spit, subsequently corrected |
| food02 | 31/31 | clear prep location and native dusk interruption, exact delivery and ration; initial shell wrapper failed before launching and was corrected |
| food03final | 31/31 | final real raw preparation and roast-spit work separately, interruption reset, exact 30 food / 10 hide / 7.5 bone, native meal and one charge each |
| food04station | 13/13 | real deer native hunt; actual STATION save while preparing |
| food05stationcold | 14/14 | actual cold Title Continue, single resumed cook, exact 22.5 / 7.5 / 5 credit and terminal save |
| food06ready | 13/13 | real native BOAR cooked and moving prepared bundle; actual READY save |
| food07readycold | 14/14 | actual cold Title Continue, ready cargo delivered once, no recook, duplicate rejected, terminal save |
| food08off | 18/18 | processing disabled; existing EN2 direct raw haul |
| Luna initial unit fixture | 61/61 | characterized original conversion trust gap; not proof of rejection |
| Strict adopted unit fixture | 59/59 | new opt-in states, phase compatibility, intermediate/conservation negatives, forged nonidentity rejection |

Final 31/31 full chain, 54/54 across two intermediate native save/Continue pairs, 18/18 existing EN2 regression with processing disabled, 59/59 strict unit (initial 61 separate characterization). Earlier 60/60 native iterations retained and not passed off as final. All raw logs, actual screenshots (including earlier visual fault), tests and SHA-256 in the manifest. No user save is shipped.

## Reproduce
Use generated EN1 source from `docs/reviews/earthroot_settlement_network/REVIEW.md` and EN2 harness instructions. In this worktree use unique case IDs and `tools/run-case.ps1` with `res://scripts/tools/verify_earthroot_hunt_review.gd`. Flags: `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-hunt-auto --hunt-kind=BOAR --hunt-food-cycle --hunt-interrupt-cook` plus the generated `--source-save=<isolated EN1 save>`. use separate `--hunt-kind=DEER --hunt-save-phase=station` or BOAR `--hunt-save-phase=ready` (omit food-cycle and interruption flags); cold Continue from the just-generated intermediate save with `--hunt-resume=active`, no auto flag. For EN2 regression omit the processing flag. Unit ZIPs are minimal headless projects with exact test source; acquire the shared lock, then `godot --headless --path . --script res://test_processing_save.gd`.

## Conditional gates for Big Steve
- Canonical deer and boar at one actual capital, with independent rations for three distinct owners: no general cross-region capture/hunt/food network rollout, economy tuning, permanent settlement placement or all wildlife enable. No absolute FPS comparison; actual concurrent cooking many claims, hostile interruptions, severe injured carrier/rescue and every regional dressing not qualified.
- Visuals: existing craft pose and spit dressing plus wrapped bundle, rough work-area clearance in one seed. Not a fully authored butcher/turning/serving animation; no IK hand-to-spit contact claim, and crowded shot occludes the cook. More cooking/meal art and improved camera angles are later polish. Raw/prepared distinction is a validated review cargo state only, not new globally spendable raw/cooked resource or a recipe tree. Native social meals consume the existing daily provisioned ration, not separate units of this batch.
- Full production save schema migration and multi-owner processing require independent integration review. Existing branch protected; no required changes to combat or other agent work. EN4 native pen/capture/feeding/breeding/harvest next; actual milk/lactation support absent and will be reported as a design gap, never faked.
