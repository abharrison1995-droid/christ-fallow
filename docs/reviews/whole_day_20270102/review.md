# Christ Fallow · Independent review of 1 January and early 2 January 2027

**For Alex, Little Steve and Big Steve** · Read-only review · Cutoff 01:00 UK on 2 January · 39 decisions, defects and verification gaps

## Alex’s decision

**Keep the pilots available for supervised review. Hold combined activation.** The strongest work is the physical handoff. A hunter can bring home a meal, a smith can deliver the item already paid for, and a named companion can become a resident without spawning a replacement. The weakest moments come after interruption. A missing bench, a blocked road or the loss of a home can leave someone waiting with little indication of what the player can do.

### Three things worth doing first

1. **Protect the player’s intended action.** Inspecting a settlement should leave the route alone. A recruit beside stone should not prevent gathering indefinitely. Give the player one clear verb, a visible alternative and a reason when an order is unavailable. See F01, F18–21 and F31.
2. **Make interrupted work recoverable.** Begin with the paid smith and serviced tool. Show who holds the item, where it stopped and how to resume. Use the existing claim or order through death, reassignment and Continue. Apply the same tests to party returns and expeditions. See F02–05, F08–10 and F29.
3. **Qualify one continuous campaign before widening scope.** Prove that the food and herd coordinators actually exist after a normal start and reload. Then reproduce the busy pen with its original traffic and test the Chief’s direct mount separately. Protect the original save on every rollback. See F06–07 and F12–17.

Little Steve can prepare isolated UI fixes, negative tests and pilot recovery changes now. Big Steve should retain ownership of shared load order, world activation, compatibility and final integration. No recommendation here approves a new economy, global difficulty change, additional tax, expanded physical solver or G2.

## What was reviewed

The supplied **Dot origin snapshot** is the remote reference for this review. Local Git objects were checked against its full IDs and commit ancestry. The original inventory still points modular-pen at M2. The snapshot supersedes that entry. Direct remote verification was unavailable and was not retried on resumption. Later remote changes and the refactor remain unknown. No game process, save, checkout, branch change or gameplay playback was used. Evidence below comes from source, recorded tests, case tables, logs, reports and reduced board previews. The two companion files are [findings.csv](findings.csv) and [source-manifest.md](source-manifest.md).

| Key | Exact revision | Interpretation |
|---|---|---|
| A | `00523c156bde232e680bf77183fc5a41e8b3348e` | Published overhaul baseline. Live here means present in this source, independent of any installed build. |
| M | `b97d433e73f895065093c8c7966572bb3ed901bd` | M3 cumulative candidate and default source for the findings. Runtime matches 5cf7841a across non-tool scripts. |
| G | `1d3fefb7fbc5a01abcd2604869ad331fe672e4be` | Corrected G1R. Non-tool scripts match 50419169. Separate from M2/M3. |
| H | `cc4091f1bab0e7619e50c9c1848dc0af1c9abe51` | Map polish sibling. Both lines contain initial hover 615f0da6. |

**History matters.** A is an ancestor of M and G. Neither is in A. The cumulative route goes through household 422d0a23 → capital 805ba541 → hover 615f0da6 → smaller towns 108d2168 → network 4dcf4264 → hunting, processing, husbandry, appearance, recovery and provisions → F6 c8b1e8b8 → R1–R6 fe8f0089 → S1–S5 a814ec7b → O1–O4 ce674100 → P1–P4 777145ec → M1 53d3d069. M2 01af26fc and M3 follow on one line. G splits at M1. H splits at initial hover. Combat advice 7d3b201b shares A with M and changes review documents only. Splitstone activation a372c47b is separate and shares 42c4f0d6 with M. Review ancestry does not establish visual activation or approval for additional wildlife or combat changes.

The published baseline has native campaign, inventory, crafting, wildlife, UI, combat and save systems. None of the reviewed January pilot tips is in that baseline. Some cumulative changes, including the initial map hover, are present directly in the candidate without a dedicated switch. An all-off M run is therefore a separate control from A. The earlier interface boards are advice, not a shipped HUD redesign.

## Combined candidate and conflict matrix

| Surface | Interaction and status | Safe sequencing |
|---|---|---|
| A and the successor refactor | Both candidates inherit much older work including UI, world, roster and audio differences. A whole-tip replacement risks unrelated regressions. | Pin the actual successor first. Compare its baseline with A. Select changes by authority, carry forward title music, scene audio, preferences, save format and existing visual approvals. Never replay every cumulative tip. |
| H × M | H changes the map overlay and its verifier. M retains initial hover plus later route logic. A whole-file substitution risks losing O4 ownership. | Apply only desired layout and test changes to the selected overlay. Recheck fog, pin, cycle, route, P3 and input priority together. |
| Homes × cities × Earthroot | `--household-homes` covers player claims. `--earthroot-settlement-network` uses explicit owner metadata. Layouts and duties are tool-driven. | First prove owner, household, exterior slot and reachable geometry. Add staffing, growth and animal traffic independently. Never infer that all eight regions run autonomously. |
| Hunting × husbandry | `--earthroot-hunt-review`, `--earthroot-hunt-auto`, `--earthroot-processing-review`, `--earthroot-husbandry-review` and optional safety/lean features need the matching fixture and state. | Confirm the actual coordinator and selected pen, then work through kill, pickup, hearth, delivery and ration. Enable optional breeding last. Require F06–09. |
| R1–R6 | A configured pair and unique active sites constrain dispatch. `--earthroot-empty-raid-review` precedes `--earthroot-raid-loot-review` and `--earthroot-raid-loot-recovery`. Polity needs `--earthroot-polity-review`, `--earthroot-two-camps-review` and network. | Keep two-camp experiments separate from the three-site network. Site numbers in one fixture cannot be reused as jurisdiction in another. R6 is a 17-check static audit. Wider raids, AI tribute routing, territorial change and generic conquest stay held. |
| S1–S5 | `--physical-inventory-review` changes ordinary gathering. `--smith-order-review` supplies service. `--worker-tools-review` can wear a tool without an enabled smith. `--army-upkeep-review` tracks shadow armour and actual building repairs. S5 measured existing behavior. | Demonstrate starter fallback, then staffed service and failure recovery. Include worker-on/smith-off and zero-stock runs. Keep authored rewards, wildlife loot and NPC cargo in their current paths. |
| O1–O4 × P1–P4 | Opening switches are `--opening-shield-lesson-review`, `--opening-transition-review`, `--opening-contextual-lessons-review` and `--opening-wayfinding-review`. P1 `--personal-party-roster-review` gates named companions, orders and equipment. Use `--named-party-companions-review`, `--personal-party-orders-review` and `--personal-party-equipment-review` as separate additions. P3 and P4 do not require each other. | Replay O1 shield, O2 pause/consent, O3 voluntary help and O4 wayfinding in order. Then test P1 alone, add P2, test P3/P4 separately and together. Include Skip and both roster modes. |
| M1 × M2 × M3 | `--deer-saddle-custody-review` and `--boar-saddle-custody-review` are species-specific. New orders need S2. `--modular-pen-review` needs stored player modules. Old pens keep legacy behavior. | Run each species alone, then both with pen off, then new modular pens. Carry the same livestock IDs through fitting, release, death and cold return. Repeat final-runtime rollback. |
| G × M | G edits game state, player controller, command system, title, HUD and arena/custom session. M1→M3 and M1→G non-tool script path sets are disjoint. Shared behavior and a changed integration base remain risks. | Requalify G separately with `--gauntlet-review`. Verify custom session isolation again on any combined candidate. No campaign rewards, auto-activation or G2. |

### Evidence register and inherited exceptions

References under `docs/reviews/` are read at M unless marked G or H. Short raw case names resolve under the corresponding review folder’s `raw/` directory. A selected test total only describes the author's selected runs. No totals are combined across suites.

* **Homes, towns and map.** HOUSEHOLD_HOMES_REVIEW.md and housing_system lines 24–40 and 93–110 describe accessible exterior resting slots, duplicate-claim repair and household grouping. CAPITAL_GROWTH_REVIEW.md reports 392/392 regional and 30/30 cold checks. regional_town_growth/REVIEW.md reports 292/292 selected, with two growth pilots. Earthroot town reached 13 people and 20 places. The network's Day 12 exception and subsequent ordinary night are both material (F27). earthroot_fighting_grounds_review/REVIEW.md retains the initial gate failure. settlement_map_hover/REVIEW.md records 58+58 and 123 fog checks. H’s verifier lines 138–163 explicitly check retained stale intelligence. These do not prove combined O4 and H behavior.
* **Hunt to supper.** earthroot_hunt_review/REVIEW.md and earthroothunt_13boarauto record native selection and deferred credit. earthroot_recoverable_hunt_review records route/daylight negatives. earthrootbrokenhaul_10woundedcold recorded 10/10. earthroothunt_food05stationcold/console.log line 28 records 14/14 for station Continue. The processing report gives 22.5 Food, 7.5 Hide, 5 Bone. earthrootstocks_03final/console.log line 41 records 32 checks. The corresponding report distinguishes zero in transit from 30 credited against 34 due. Shelter 03 final was 18/18 for one carrier, with 10 cold and 7 off per the shelter review. These results do not cover simultaneous civilian evacuation.
* **Herd and reserves.** earthrootmixed_01 recorded 33/33 on staged stock, with no cross-species birth. The mixed review records 16/16 cold before birth. F5 cancellation reached 22/22 and paid cold 7/7. Its 8/8 eligibility preview explicitly withholds true release. The first F6 check sampled too early. earthrootlean_02final recorded 30/30. Two mandatory feeds cost 2 each, optional birth costing 6 waited and midnight paid only 20.4 of 34. Raw preparation reset and resumed. Preserve this distinction between hunger and a promise of future food. The corruption final recorded 74/74 and liberatedsupper_04owned 13/13. The initial supper arrival failure was addressed by choosing accessible places. No new preservation, dairy or release mechanism is authorised.
* **Rivals.** R1 earthrootraidcamps_04final recorded 31/31. R2 turnback final recorded 40/40 and the empty raid report records 21/21 truce. R3 05coldcarried console line 39 reports 25/25 after the cold prelude. The R3 report retains early failures and 194 selected passes. R4 03reverseheld failed delivery, while 06resumedmidnight console lines 35 and 44 show 0→5 at 3.145 m with production unchanged and 28/28. R5 02cold/polity-result.json line 328 retains an advisory decision. Opinion, diplomatic relation and nomination confer no demonstrated player tax, territorial title or working vice administration. Keep the wider gates in earthroot_wider_raid_gates/REVIEW.md.
* **S1–S5.** Local console footers under little-steve-smithing-baseline confirm 44 S1 and 74 legacy, 23 smith and 17 UI, 21 tool, 32 upkeep and 26 K1j checks in the sampled cases. IMPLEMENTATION_PROGRESS.md and smith_order_review/REVIEW.md record the 2.52 m approach failure against the old 2.4 m limit and revised 2.75 m reach. Treat that as corrected in the pilot. The six founder routes used scripted travel and story bypass. Four completed the gathering route, all six built the three structures. Existing Wood 28 and Stone 18 cover 28 and 10 respectively. No evidence here justifies global repricing.

| S5 starters | Final people baseline / candidate | Food remaining baseline / candidate | Candidate tool cycles / services / fallback |
|---|---|---|---|
| 6 | 11 / 12 | 3,942 / 4,165 | 255 / 5 / 0 |
| 12 | 20 / 20 | 9,974 / 9,924 | 240 / 5 / 0 |
| 30 | 36 / 36 | 19,448.5 / 19,523.5 | 199 / 4 / 0 |

Source is early_economy_measured/REVIEW.md lines 5–31 and economy_checkpoints.csv. These are 60 native minutes at seed 424242 with prebuilt stations and chosen roles. Population differs in one pair. Food spent includes more than rations. Both 12-person runs and the 30-person candidate carry a small −0.1 Food residual at displayed precision. Retain precision in a repeat before diagnosing leakage.

* **Opening and party.** The older opening boards show proposals. O1 rendered candidate and normal K1j logs each end at 178 passed. O2 candidate and legacy logs show 75 and 59. The guarded card now updates its hint, O2 separates pause and skip, O3 exposes seven voluntary clips and saved Full help. O4 repaired lost tracking and the wrong T objective, with o4liberation-normal-05 at 250/250. The stone conflict remains. P1’s 249/250 cross-run failure after F10 had no captured cause. Matched household baseline and candidate subsequently passed 250 each. P2 addressed protected indexing and duplicate ordering. Its named release uses the original actors after founding, with Kou-ugh additionally waiting for the warning or Skip (named_party_companions lines 69–125). Check wounded retention, succession and lasting death separately. P3 corrected Cancel below the fold and reports 621 selected checks and deliberately drops tactical modes with P3 off. P4_JOINT_CASES.csv rows 2–15 record 1,184 selected checks including 290/281 joint runs. Row 16 retains the early zero-key comparison failure. Corrected tests compare actual quantities through death (verify_party_equipment_review lines 205–211).
* **Mounts.** M1’s last receipt lines 716–727 cover real pen return, repeat refusal, re-bond, rider death and animal loss. M2 records separate species and mixed qualification. M3 pilot05 passed 42 before the envelope change. Two 7-check rollback runs also predate it. Pilot08 on the hardened runtime cleared the gate but stopped before busy expansion. The 24-check expansion was a different setup. F13–15 are the outstanding gates. Review boards demonstrate framing only.
* **Combat context and G1R.** The independent G1 review raised launch-result injection, abnormal exits, ranged escape, pause and XP/readability. The corrected report and gauntlet_review lines 21–37 plus adversarial verifier show tightened setup, session ownership and exit tests. G reports 343 selected checks, a natural stationary-player loss at tick 5385 and a 12-check cold run on feea9e5a. Keep F38 open. The short frame sample and unmatched impact values do not establish parity. The contact advisor distinguishes an accepted hit from a visually convincing one. Preserve Half Sword intent, native contact and damage, existing drives and approved visual work. No hit tuning follows from this review.

## Implementation batches and release gates

The letters below group independent work, in recommended order. Effort in each finding is a rough single-engineer estimate including focused checks, excluding shared integration and machine queues. Costs overlap. These are proposals for Little Steve to judge.

| Batch | Little Steve can do in isolation | Hold for Big Steve or a design decision |
|---|---|---|
| Q · action feedback | Start with F01, F18, F19, F21, F32. Reuse the action refusal in the preview. Add F20, F31, F33–35 and F39 as separate input and layout passes. | Changes to global input priority, alternate interaction binding, HUD defaults or shared overlay lifecycle. |
| I · compatibility | Document per-packet load, re-save and rollback expectations. Create negative fixtures for F16–17 before adding more state. | Common save version, migration, validation and restore order. |
| S · custody | F03–05 first. Show blocked phase and recover the same paid work. Then F22–25 and F36. | Automatic spending policy, global durability, prices or production changes. |
| P · people | F10 recall, then F11 bidirectional duty tests with real party and tool states. | Global staffing, succession or mortality policy. |
| E · settlements | F06 startup probe, F08–09 interruption probes and F27–28 journey evidence. F07, F26 and F37 can start with explanation only. | Campaign boot, shared-owner policy, player reserve override and new animal products. |
| M · livestock | F14 matched baseline before F13 and F15. Preserve occupied-site negatives. Demonstrate F12 direct riding as its own lane. | Chief fitting policy, widespread nav changes and default pen migration. |
| R · expeditions | F02 blocked-route reproduction, F29 status, F30 suspended-contract fixtures on the original pair. | New rights, tribute dispatch, capital/town raids, generic conquest or automatic escalation. |
| G · Ochre Ring | F38 supervised rematch evidence and session-isolation regressions only. | G2, rewards, ladder progression and any changes to the physical solver. |

**Suggested in-game wording** should fit the existing visual language. Use one verb, the destination and one reason. For example, “Stone ×2 · In pack”, “Smith waiting · Rebuild a bench”, “Move closer · Orders reach 30 m” and “Gate occupied · Let the boar pass”. Keep the full record in the existing log. Let the player inspect more detail on demand. Never claim a deposit before the relevant native handoff.

### Big Steve’s acceptance checklist

1. **Pin the actual candidate.** Record full SHA, clean state, baseline ancestry, selected paths and switches, engine and roster. Compare A and the refactor before adding pilots. Run the repository’s own isolated baseline and binary/asset checks when applicable. Record inherited failures beside candidate failures. Never infer success from exit code alone. P3 pilot01 exited zero with parse errors.
2. **Check all-off first.** Reproduce title and existing music singleton, dialogue timing, Pause, New Game, Skip, ordinary opening, Continue, F10, old campaign and custom battle isolation. Keep preferences separate. Use fresh disposable data and one Forward+ process at a time per VERIFICATION.md. Do not use a live slot.
3. **Expose only the minimum switches per lane.** Record whether each coordinator, owner, resident and pen exists. Repeat with one dependency removed and with flags restored. Compare unit, household, site, group, livestock, item and receipt IDs and balances before and after. Never infer identity from a display name or position alone.
4. **Complete the joined journey.** Follow one founder through pause, optional clips, recruitment conflict, first depot, guide tracking, deliberate encounter and named release. Commission gear, interrupt one delivery, change duty, return home and Continue. Repeat on normal and default rosters. Preserve the story’s original voice, subtitles, timing and choice to back away.
5. **Reconcile every material handoff.** Log native starting balance, debits, earned credits, transfers and outstanding custody. Test empty stock, cancellation, death, destruction, truce and repeated cold Continue. A held object remains non-spendable. Every terminal delivery occurs once. No duplicate ledger, phantom worker, unmatched claim or implicit loan.
6. **Watch real movement.** Require timestamped entry, work, handoff and exit for a household, hunter pair, cook, breeder, smith, party return, rider and expedition. Include obstructed and restored routes, festival and ordinary nights. Stage positions only for fixture setup and identify them. Do not count repositioning or a static prop as a completed journey.
7. **Check human usability.** Test keyboard, pointer and actual controller, remapped keys, held inputs, focus loss and both camera perspectives. Capture standard and large UI at the three F33 sizes. Inspect text bounds, contrast, focus order, scroll-to-selection, HUD overlap and passive motion. Verify that map C never leaks into roll, Escape closes one layer and the player can name the next action without explanation.
8. **Stop promotion on unsafe outcomes.** Any duplicate credit, lost identity, unintended encounter, destructive save mismatch, command passing through a modal or unrecoverable route blocks its feature. Keep the last known good candidate and untouched QA input. Re-run the specific negative first, then the joined journey. Publish failures and evidence hashes with the exact runtime and test revisions.

## Finding register

**High** means a release gate for the affected feature, including required evidence. **Medium** means a consequential usability, policy or reliability issue. **Code** identifies a branch in the inspected source. **Receipt** records an observed run or explicit measurement gap. **Risk** means a plausible combination requiring reproduction. **Boundary** identifies a deliberate limit or decision. **Proposal** is a design recommendation. None of these labels implies new gameplay testing.

Paths use the exact M revision above unless prefixed A or G. Raw cases and earlier reviews are mapped in the manifest. Each acceptance test is prospective. Keep an all-off control and a fresh-process Continue for all stateful work.

### High priority

#### F01 · Inspecting a camp changes the journey

**High · Code · Batch Q** · 1d · retain squad, rally and scout priority

A settlement click pins the card and falls through to set_waypoint. That clears the tracked objective and writes false to the O4 choice. A player checking stores can redirect travel or P3 movement.

**Recommendation** — Consume inspection clicks. Offer a separate Set route action and keep clear-route ownership explicit.

**Acceptance** — Track the warning camp, inspect a second site, close, save and Continue. The first route survives. Explicit routing replaces it exactly once.

**Evidence** — `scripts/ui/world_map_overlay.gd:597–616,1010–20` · `scripts/core/first_liberation.gd:73–120`

#### F02 · An unreachable expedition can freeze in place

**High · Code · Batch R** · 2–4d · native path queue, no projected payout

A failed path away from home sets review_route_hold and assigns each actor their own position. Later ticks skip even the restore request. Successful loot recovery clears the bit but an empty returning party may never do that.

**Recommendation** — Reprove on navigation revision or bounded backoff. Keep treaty withdrawal reachable and expose Waiting for path. Preserve the original group and load.

**Acceptance** — Block outbound after departure and inbound with cargo. Save held, load, declare truce, then clear obstacle. One request at a time, no frozen crew, duplicate receipt or warp.

**Evidence** — `scripts/core/travelling_groups.gd:215–229,262–269,754–760` · `scripts/core/raid_loot_review.gd:291`

#### F03 · A lost bench can monopolise the smith

**High · Code · Batch S** · 2–3d · retain paid phase, worker and material provenance

The station must be within 0.15 m of the original point. With inputs collected a missing bench returns busy forever unless replaced there. Cancellation is fetching-only and pending blocks the next commission.

**Recommendation** — Report missing bench. Allow a safe replacement at a finished bench through the original order and physical carry. No post-pickup refund button.

**Acceptance** — Destroy before pickup, en route and halfway through work. Rebuild elsewhere and reload. One refund only before pickup or one eventual output, never both.

**Evidence** — `scripts/core/smith_order_review.gd:108–125,159–174,233–249,298–326`

#### F04 · Serviced tools can strand a resident outside the party

**High · Code · Batch S** · 2–3d · no remote reset or second smith job

Ready service stores depot coordinates. Removal before pickup leaves service_id positive. The worker cannot collect elsewhere, request service or join the party while the tool pilot is on.

**Recommendation** — Show the original drop site and permit local recovery of the same service by the matching worker. Reuse existing serial and service ID.

**Acceptance** — Remove depot after delivery. Save, build a different depot, recover physically, then invite. Wrong worker, changed serial and second collection must fail.

**Evidence** — `scripts/core/worker_tool_review.gd:96–116,127–159` · `scripts/core/personal_party_review.gd:47–52`

#### F05 · Death can retire the whole tool pilot

**High · Code · Batch S** · 2–4d · depends on native death versus unloaded or away identity

Only an empty row selects a worker. A permanently missing owner leaves the row populated. Temporary reassignment and permanent death have no distinct replacement path here.

**Recommendation** — Keep wounds and leave reversible. On confirmed permanent removal settle outstanding custody explicitly before offering another worker a paid issue.

**Acceptance** — Wound, send away, change role and reload without renewal. Kill permanently during each phase. No ghost service, free refill or indefinite block.

**Evidence** — `scripts/core/worker_tool_review.gd:45–55,70–74,86–109` · `scripts/core/smith_order_review.gd:191–206`

#### F06 · Starting with flags is insufficient to run the food loop

**High · Boundary · Batch E** · 3–5d · hold production wiring for campaign owner

The verifier creates both coordinators. Load removes both and reconstructs a hunt packet, with no corresponding herd installation found in ordinary scripts. Native feeding can continue without the selected capture and reserve policy.

**Recommendation** — Document fixture-only startup. Add an isolated lifecycle adapter resolving the existing active site and pen on fresh start and Continue. Reject ambiguity visibly.

**Acceptance** — Launch without verifier injection and compare before and after F10. One coordinator per intended scope, zero on legacy. Missing or multiple sites must not pick a random pen.

**Evidence** — `scripts/tools/verify_earthroot_husbandry_review.gd:39–40` · `scripts/core/game_state.gd:397–400,2564–83` · `scripts/entities/unit_ai_routines.gd:144–149`

#### F07 · Manual taming can spend the food the handler protects

**High · Boundary · Batch E** · 1–2d · preserve intentional risk and native randomness

The handler forecasts rations and threat. Player tame goes straight from pen selection to spending Food before the random roll. A failed attempt can consume the buffer. F5 only qualified the NPC.

**Recommendation** — Decide whether deliberate player override is allowed. Quote remaining meals and danger against the actual pen before committing, enforce any agreed policy at spend.

**Acceptance** — With only the tame cost, compare NPC and player. A refusal costs zero, deliberate allowed failure pays once. Interrupt before commit and repeat flags off.

**Evidence** — `scripts/entities/player_interaction.gd:760–767` · `scripts/entities/wildlife_husbandry.gd:40–58` · `scripts/core/husbandry_review_coordinator.gd:71–88,111–124,235–241`

#### F08 · A pending meal can block breeding after its route fails

**High · Risk · Batch E** · 2–4d · preserve F6 priority and mandatory feed

Below two daily costs the pending test does not check progress. Missing hearth returns busy. The spit location is cached once and an invalid target also returns busy. A stranded meal could suppress optional births indefinitely.

**Recommendation** — Explain the blocking phase and recompute on hearth or navigation change. Reassign locally within the same claim. Never count raw cargo as Food.

**Acceptance** — Remove hearth at prep, obstruct spit, reload, restore safe site. Verify resumed work and one delivery. No site means visible hold, no ghost Food.

**Evidence** — `scripts/core/hunt_review_coordinator.gd:181–191,289–314` · `scripts/core/husbandry_review_coordinator.gd:80–88`

#### F09 · Replacement hunters qualify by distance alone

**High · Risk · Batch E** · 2–3d · share native path budget

A ready navigation service and 100 m camp and 55 m cargo limits do not prove pickup access. The closest replacement may be across a closed gate. The interrupted claim correctly remains unpaid.

**Recommendation** — Probe a walkable approach for each required carrier after a drop. Retry only when conditions change and identify the missing partner.

**Acceptance** — Wound one carrier, put nearest substitute behind a wall and another on a valid route. Cold load. No solo pickup of a paired load, no new carcass or payment until deposit.

**Evidence** — `scripts/core/hunt_review_coordinator.gd:378–405` · `docs/reviews/earthroot_broken_haul_review/raw/earthrootbrokenhaul_10woundedcold/wounded-cold-results.json`

#### F10 · Return home can become impossible to cancel

**High · Code · Batch P** · 1–2d · preserve wounded, locked and succession restrictions

A target is required at issue. Lose both hut and last fire during travel and the returning member stops. Returning excludes normal orders and another Send home. The slot stays occupied.

**Recommendation** — Display No home available and let the player recall to Follow when safe. Re-evaluate a rebuilt home without re-invitation.

**Acceptance** — Destroy both sites after issue, Continue, recall and rebuild. Exactly one member, one bed claim at most, no remote duty release.

**Evidence** — `scripts/core/personal_party_review.gd:106–128,140–150` · `scripts/core/personal_party_orders.gd:11–15,64–69`

#### F11 · Party and civic jobs check exclusions in only one direction

**High · Risk · Batch P** · 2–3d · fixture caller may already filter, prove both directions

Inviting a guard or paid smith is blocked. Ground assignment checks guard, ground and carried load but lacks equivalent checks for personal duty or paid work. Combining the fixtures could double-book a resident.

**Recommendation** — Use one read-only eligibility query over existing assignments at selection and commit. Keep explicit rescue and shelter exceptions.

**Acceptance** — Invite then assign, reverse order, interrupt with shelter, wound and reload. Only one active job and lease. No orphaned cargo or lost household.

**Evidence** — `scripts/core/personal_party_review.gd:35–52` · `scripts/tools/capital_ground_duties.gd:30–36` · `scripts/core/smith_order_review.gd:74–93`

#### F12 · A direct ride bypasses NPC saddle conditions

**High · Boundary · Batch M** · 2–3d · preserve grandfathered mounts and unaffected species

Eligible Chief rides call set_rider without prepare_bond. The visible saddle can appear via rider ID without a paid fitting. M1 explicitly held this route, so it is a scope difference with economic consequences.

**Recommendation** — Decide bareback versus fitted Chief rides before describing universal custody. Either identify the ride as temporary or share the same issue check. Never debit on restore.

**Acceptance** — Ride each species with zero stock, one stock, already fitted and legacy save. Dismount, reload and return. Only a real fitting can return one item.

**Evidence** — `scripts/entities/wildlife_husbandry.gd:21–29,133–141` · `scripts/entities/player_interaction.gd:760–764` · `scripts/entities/player_controller.gd:2233–47` · `scripts/core/game_state.gd:1470–78`

#### F13 · Busy pen expansion is still unqualified

**High · Receipt · Batch M** · 1–3d · same occupied site required

Pilot08 stopped at 30/31. The separate 24/24 success used a vacant site and domesticated fixtures. A correct safety refusal still leaves the player unable to finish while traffic persists.

**Recommendation** — Highlight the occupied edge, suggest moving livestock clear and offer a manual retry. Keep payment after revalidation. Never shrink clearance to pass.

**Acceptance** — Repeat capture, gate return and both paid axes at that site on hardened runtime. Refusal keeps costs and size. Natural clearance permits exactly one charge per axis and survives Continue.

**Evidence** — `docs/reviews/M3_PEN_TEST_RECEIPTS.txt:285–286,338–339,391–392,410,453` · `scripts/tools/verify_modular_pen_review.gd:120–217` · `scripts/tools/verify_modular_pen_expansion.gd:40–62`

#### F14 · Mounted Follow has an intermittent baseline failure

**High · Receipt · Batch M** · 1–2d · diagnostic only, hold solver changes

Boar passed 52 then 51/52 with M3 off. Deer previously missed a composite travel check and later moved just over 3 m. Attribution to the new rails is unsupported.

**Recommendation** — Log starting pose, route, elapsed physics ticks, travel and rider separation separately. Compare identical seed runs before changing motion.

**Acceptance** — Repeat M2 and final M3 off/on with both species and both rosters. Publish all runs. No doubled motion, identity drift or relaxed thresholds.

**Evidence** — `docs/reviews/M3_PEN_TEST_RECEIPTS.txt:521,655–656,727` · `docs/reviews/M2_BOAR_MIXED_SADDLE_CUSTODY_REVIEW.md:16–20`

#### F15 · A new wall may be closer than the mounted clearance

**High · Risk · Batch M** · 1–2d · avoid excessive refusal for small actors

Expansion tests actor centres at 1 m while mounted movement reserves at least 1.45 m. Gate checks also use fixed strips. A stationary rider could start inside the visual clearance after construction.

**Recommendation** — Share a pen-only footprint query for gate leaves and new rails using actual mounted bounds. Allow safe movement away.

**Acceptance** — Park a boar 1.2 m from a proposed span and rotate the pen. Reject unsafe changes before charging. Test on foot, at corners and moving away.

**Evidence** — `scripts/core/modular_pen_review.gd:72–82,167–176,213–219` · `scripts/core/overhaul_ground_motion.gd:178,387`

#### F16 · Rollback has three different meanings

**High · Code · Batch I** · 2–3d · native CampaignSave stays authoritative

Missing hunt or raid flags can reject Continue. P1 off omits duty on re-save and P3 off drops modes. Pen fields can persist dormant. A single promise of reversible flags would mislead testers.

**Recommendation** — Add a read-only preflight listing required switches and fields dropped on re-save. Preserve the original QA slot separately and reject incompatible writes explicitly.

**Acceptance** — For each packet try correct flags, missing dependency and on→off→save copy→on. Compare identities, stock and mode to stated policy. Failed loads leave running session and source bytes intact.

**Evidence** — `scripts/core/campaign_save.gd:498–512,854–858,1530–35` · `scripts/core/raid_loot_envelope.gd:36–49` · `scripts/entities/human_unit_serialization.gd:14–22,212–218` · `scripts/tools/verify_party_orders_rollback.gd:26–31`

#### F17 · Late hunt restore failure follows world replacement

**High · Risk · Batch I** · 2–4d · Big Steve owns load order

The load path clears coordinators and applies world state before restore_snapshot can return false. Earlier validation may exclude every such input. Atomicity has not been established for a late failure.

**Recommendation** — Prove validator and restore equivalence or stage checks before mutation. Keep a clear reason when rejecting a damaged packet.

**Acceptance** — Use inconsistent claim ownership and carrier references plus a controlled late failure in a disposable session. Reject before mutation or restore the prior world, pack, pause and focus exactly.

**Evidence** — `scripts/core/game_state.gd:2552–85` · `scripts/core/hunt_review_coordinator.gd:627–652`

#### F31 · A recruit can keep the founder from picking up stone

**High · Receipt · Batch Q** · 1–2d · do not change gathering yield or silently recruit

Seed 424242 exited 1 in both lanes. Lyra and Bram took priority. O4 now explains the conflict but the milestone remained held. All three buildings were completed from starter stock, which can mask the problem.

**Recommendation** — Show the active verb and a reachable alternative node or a deliberate alternate interaction when safe. Keep food offers explicit and rescue first.

**Acceptance** — Replay 424242 with guide on and off using normal controls. Reach stone without spending Food or teleporting. Repeat 424243 and 424244, full pack and recruit leaving range.

**Evidence** — `scripts/entities/player_interaction.gd:122–145,385–386` · `docs/reviews/early_economy_measured/founding_routes.csv:2–7` · `docs/reviews/opening_wayfinding/REVIEW.md:16–23`

#### F38 · The Ochre Ring still lacks a natural player victory

**High · Receipt · Batch G** · 1–2d · independent session only, no campaign progression

Four contacts lowered rival HP from 159.8048 to 132.6661. The 65-attempt automation did not win. A native loss and a forced finish-path win establish different facts. Neither establishes learnability.

**Recommendation** — Keep G1R supervised. Collect human first-attempt comprehension, contact recognition and a real clean win, loss and retry. Keep G2 held and leave physical response alone.

**Acceptance** — Use ordinary inputs and active AI, both views, pause, remap, disconnect, restart and abandon. Require a real win, single result, unchanged campaign bytes and XP after cold Continue.

**Evidence** — `G scripts/tools/verify_gauntlet_g1_live_player.gd:19–55` · `G scripts/tools/verify_gauntlet_g1_adversarial.gd:104–135` · `G docs/reviews/G1R_OCHRE_RING_CORRECTED_REVIEW.md:21–30`

### Medium priority

#### F18 · The movement button promises orders that must fail

**Medium · Code · Batch Q** · 0.5–1d · endpoint validity is distinct from path proof

Any Vector3 pin enables Move for ready members. Dispatch rejects beyond 30 m, unready navigation and blocked cells. A valid long-distance map destination is a common invalid local order.

**Recommendation** — Expose a shared read-only refusal and distance in the button area. Recheck on press. Keep the strategic waypoint intact.

**Acceptance** — Check 29 m, 31 m, blocked and nav-loading pins. Change the pin while the panel is open. No false success or partial group order.

**Evidence** — `scripts/ui/unit_inspector.gd:943–958` · `scripts/core/personal_party_orders.gd:5,64–79`

#### F19 · The target chooser can become a dead end

**Medium · Code · Batch Q** · 1d · preserve explicit attack consent

An empty list hides Hold and Regroup. Confirm can stay enabled for a freed target because it only checks index and readiness. The handler silently skips an invalid object. Cancel hides the focused row without explicit focus restoration.

**Recommendation** — Keep commands on empty, revalidate identity and hostility, explain lost targets and return focus to Choose. Check sight policy before revealing names.

**Acceptance** — Open empty, then remove a selected target, make peace or move it outside range. Pad and keyboard can cancel and regroup. No substitute target or attack.

**Evidence** — `scripts/ui/unit_inspector.gd:880–928,954–956` · `scripts/core/personal_party_orders.gd:35–53,73–74`

#### F20 · The camp card obscures what stores mean

**Medium · Code · Batch Q** · 0.5–1d · port compact polish selectively, protect fog

Wealth totals eight unlike resources. A well-stocked settlement can still be starving. A refreshed marker may retain older intel. Separate dates already exist but can be easy to miss.

**Recommendation** — Use Total supplies and attach the observation day to the values. Show food coverage only when already disclosed, otherwise unknown. Retain approximate bands.

**Acceptance** — Scout, leave sight, spend all food offscreen, then refresh marker without observation. No new count, chief or starvation leak. Reobserve to update.

**Evidence** — `scripts/core/settlement_map_intel.gd:4–42,67–89` · `scripts/core/map_exploration.gd:323–334` · `scripts/ui/world_map_overlay.gd:1097–1110`

#### F21 · Pen controls hide the actual reason until after clicking

**Medium · Code · Batch Q** · 1–2d · avoid per-frame world scans and focus churn

Expand checks local availability and maximum in the drawer. Cost, terrain and new perimeter are only generic tooltip text. The signature includes gate refusal but lacks the axis result.

**Recommendation** — Show size, next capacity, price and one current reason per axis. Refresh expensive queries on relevant change or explicit preview and always recheck on commit.

**Acceptance** — With 9 Wood, occupied edge, obstacle, remote Chief and max size, explain each refusal without hover. Resolve it with drawer open. No stale payment.

**Evidence** — `scripts/ui/drawers/colony_drawer_herds.gd:206–218,315–331` · `scripts/core/modular_pen_review.gd:194–225`

#### F22 · Automatic tool service competes with deliberate orders

**Medium · Code · Batch S** · 1–2d · existing automatic policy needs owner choice before changing

A worn tool can immediately spend affordable materials and take the sole smith slot. After pickup the player cannot cancel. A planned saddle may become impossible with no advance explanation.

**Recommendation** — Show the next cost and automatic priority at warning. Offer defer before reservation in the pilot and show the actual owner of the busy slot.

**Acceptance** — At exact shared stock reach warning and order a saddle in the same tick. One reservation only. Defer, cancellation, restart and zero stock cannot double-spend.

**Evidence** — `scripts/core/worker_tool_review.gd:86–109` · `scripts/core/smith_order_review.gd:137–174` · `scripts/core/deer_saddle_review.gd:36–49`

#### F23 · Craft is three different delivery promises

**Medium · Boundary · Batch S** · 1d · preserve starter fallback and saddle exclusion

A staffed bench commissions, missing staff or depot can produce instantly, and a pit queues separately. Saddles require the smith. A staffing change can change the transaction after preview.

**Recommendation** — Name the action Hand craft now, Commission or Queue at pit. If the route changes between preview and press refresh the quote before spending.

**Acceptance** — Remove smith just before commit, switch bench/pit, then exhaust inputs. No surprise payment or instant saddle. Verify one physical delivery.

**Evidence** — `scripts/systems/faction_controller.gd:146–196` · `scripts/ui/drawers/weapon_bench.gd:382–403` · `scripts/ui/drawers/colony_drawer.gd:353`

#### F24 · Armour condition protects only a narrow exchange path

**Medium · Risk · Batch S** · 1–2d · do not infer item identity from armour type

One row binds the first warrior. The worn-return guard applies to party gear. After leaving party a normal exchange may return a worn item to fungible stock without that guard. Paying Hide and Fiber restores shadow condition only.

**Recommendation** — Label the experimental service consequence. Decide the tracked return policy across duty changes before exposing it. Keep native damage untouched.

**Acceptance** — Wear tracked kit, leave party, swap, rejoin and repeat with another warrior. No accidental renewal or transfer of wear, no HP or armour-stat gain.

**Evidence** — `scripts/core/army_upkeep_review.gd:28–40,94–115` · `scripts/core/party_gear_review.gd:58–75` · `scripts/core/game_state.gd:2003–14`

#### F25 · A repair quote ignores the expanded footprint

**Medium · Code · Batch S** · 1d · maintain combat, ownership and ruin exclusions

Maintenance measures distance from centre using the static building radius. Enlarging a pen does not change that threshold. Someone beside a far rail may need to enter before a repair appears.

**Recommendation** — Use closest reachable perimeter point for opted-in pens and identify the quoted structure and HP restored before spending.

**Acceptance** — Compare starter and 16 m rotated pens at each side. Reject remote, ruined, full HP and recently attacked targets without charge. Legacy radius unchanged.

**Evidence** — `scripts/core/army_upkeep_review.gd:118–155` · `scripts/core/modular_pen_review.gd:19–31`

#### F26 · Several ration estimates can disagree

**Medium · Risk · Batch E** · 1–2d · town policy is a fixture and the extra cushion needs design signoff

Growth checks basic member demand. Saddle reserve adds every animal to daily forecast which already includes trained mounts. Routine feeding skips some trained animals. Conservative buffers may be intentional but different actions can give contradictory advice.

**Recommendation** — Derive a common explanatory breakdown of due rations, additional feed and optional buffer. Keep each purpose visible and avoid a second balance.

**Acceptance** — Compare no herd, mixed trained herd, fitted unbonded, away members and missed rations at midnight. Match native debit separately from optional headroom.

**Evidence** — `scripts/tools/town_growth_policy.gd:22–31` · `scripts/core/game_state.gd:1268–79` · `scripts/core/deer_saddle_review.gd:81–88` · `scripts/entities/building_entity.gd:1102–19`

#### F27 · A bed claim does not prove a nightly arrival

**Medium · Receipt · Batch E** · 1–2d · exterior slots only, protect family claims

Growth night recorded capital 0/31 during festival and tribe 5/6 with a late child. Next ordinary night passed. The growth JSON counts 51 checks before final save, console 52. Neither sample proves reliable travel every night.

**Recommendation** — Separate festival, away, sheltered and travelling status from homelessness. Trace the child route and write final counters after save.

**Acceptance** — Run festival to ordinary night with birth, party absence, hut loss and Continue. Unique usable claims, no eviction and every eligible late arrival explained. Match JSON and console.

**Evidence** — `scripts/core/housing_system.gd:24–40,93–110` · `scripts/tools/verify_earthroot_network_continue.gd:220–224,244–273` · `docs/reviews/earthroot_settlement_network/raw/earthrootnet_growth03/console.log:67–71`

#### F28 · A visually open gate may fail an actual trip

**Medium · Receipt · Batch E** · 2–3d · preview geography only, avoid global collision changes

The initial town aperture failed span/path despite physical clearance. Local yaw correction passed. New huts and wider pens can invalidate a route that previously looked clear.

**Recommendation** — Retain the fix and test a complete home–work–store–home trip after each footprint change. Reject plots that sever the only approach.

**Acceptance** — Repeat town and small camp, side and rear approaches, dusk traffic, rotated expansion and cold load. Include one blocked negative with no charged build.

**Evidence** — `docs/reviews/earthroot_fighting_grounds_review/REVIEW.md:16–19` · `scripts/tools/town_growth_policy.gd:32–45` · `scripts/core/housing_system.gd:32–40`

#### F29 · Five stolen Food can be neither available nor recoverable

**Medium · Boundary · Batch R** · 1–2d · protect scout secrecy and original receipt

Seizure pays from real stores. A second casualty left one eligible member and a stranded load. Truce or timeout can also end seeking. Safe non-credit still needs an understandable outcome.

**Recommendation** — Display the original operation as carried, seeking, stranded or delivered with last disclosed location and cause. Hold any new claimant or refund rule.

**Acceptance** — Try victim stock below five, exactly five, carrier wound, escort loss, wipe, truce and two cold loads. Zero premature income, at most one non-production delivery.

**Evidence** — `scripts/core/raid_loot_review.gd:115–164,247–258,307–325` · `docs/reviews/earthroot_raid_recovery_review/raw/earthrootraidcamps_r4_03reverseheld/console.log:46–50`

#### F30 · Suspended office can block later diplomacy

**Medium · Code · Batch R** · 2–3d · no automatic annexation, tax or faction transfer

Any existing packet blocks terms. Changed chief or lost site suspends the contract. Revoke clears candidate and decision only. The pilot cannot treat a vacant office as a new treaty opportunity.

**Recommendation** — Distinguish office vacancy from invalid treaty. Show why suspended and add an explicit native revalidation or retirement decision before renegotiation.

**Acceptance** — Replace a chief, revoke nomination and reload. No phantom authority. Only explicit lawful settlement can reopen terms. Keep native relations consistent.

**Evidence** — `scripts/core/earthroot_polity_review.gd:32–52,61–100`

#### F32 · A full pack can mean two different limits

**Medium · Code · Batch Q** · 0.5–1d · keep authored rewards and ordinary claims distinct

Material quantity and stack count share one full message. Credited and uncredited material cannot merge. Sweep stops at the first refusal, so space on the visible meter can be misleading.

**Recommendation** — Show the limiting factor and destination in the receipt. Identify carried versus banked stock and preserve provenance through split, drop and recovery.

**Acceptance** — Exhaust slots below field cap and cap below slot limit. Refused pieces stay in world. Split, reload, recover and deposit twice, production rises only once.

**Evidence** — `scripts/core/chieftain_inventory.gd:45–72,155–168,259–275` · `scripts/core/harvest_pieces.gd:134–148` · `scripts/ui/drawers/pack_drawer.gd:176–220`

#### F33 · Receipts and urgent prompts compete with the play area

**Medium · Proposal · Batch Q** · 1–2d · theme, contrast, large text and reduced motion remain available

The prior review measured a crowded top row and first-person Home card close to centre. The cumulative candidate also includes a household peek and party status. The combined obstruction is unmeasured.

**Recommendation** — Give danger and the current interaction priority. Group gains by destination in a quiet backed line near the log, keep the history, fade repeated routine cues and move Home away from the hand line.

**Acceptance** — Capture 960×540, 1280×720 and 1600×900 at normal and large scales in both views and mounted. Simultaneous gain, injury and bench prompt must preserve target, verb and warning.

**Evidence** — `A scripts/ui/hud_panels.gd:94,818–849,922` · `A scripts/ui/hud_controller.gd:1267–72` · `live-ui-ux-review.md and boards 01–03`

#### F34 · Drawer focus and radar range need a non-pointer route

**Medium · Code · Batch Q** · 1–2d · avoid stealing gameplay focus or adding global keys

Range is explicitly non-focusable. Drawer transitions grab Close and Inspect / equip may open an extra subpanel. A complete return path to the same member on pad is unproven.

**Recommendation** — Provide a focusable range command within map controls. Restore focus by existing unit ID and action tag after inspect. Fall back safely when the member dies.

**Acceptance** — Use keyboard and pad only. Toggle range, inspect third member, equip, back twice, remove member during refresh. No lost focus, accidental world action or duplicate close.

**Evidence** — `A scripts/ui/hud_panels.gd:874–884` · `scripts/ui/hud_controller.gd:571–577,1006–31,1147–55` · `live-ui-ux-review.md board 04`

#### F35 · Safe first contact needs a release and focus-loss test

**Medium · Risk · Batch Q** · 0.5–1d · keep film controls, dialogue, title and audio intact

Back is focused, Escape and pad B back away and keyboard confirmation checks focus. These fixes address the earlier unsafe default. Modal changes during held input, remapping and focus loss remain human-use risks.

**Recommendation** — Retain explicit Begin fight and immediate Continue for ordinary help. Require a fresh activation after modal changes if repeated input crosses the boundary. Use live binding labels.

**Acceptance** — Hold Accept through clip return, Alt-Tab and reconnect pad. B or Escape never begins combat. Confirm explicitly once, F10 before and after. Paused scene resumes at the same speaker and time.

**Evidence** — `scripts/ui/hollow_lesson.gd:158–169,307–361` · `scripts/systems/hollow_story.gd:353–375` · `docs/reviews/opening_transition/REVIEW.md:28–34`

#### F36 · The measured economy never needed emergency hand work

**Medium · Receipt · Batch S** · 1–2d · separate fixture abundance from campaign balance

All three candidate runs had zero fallback cycles. With 30 starting residents Food ended at 19,523.5 despite four services. This says little about a founder losing a smith or whether the 0.35 speed and 0.4 yield fallback can recover.

**Recommendation** — Measure time to replace a tool, meals remaining and productive trips with empty stores and a missing smith before adding any sink. Display existing costs and services first.

**Acceptance** — Run matched staffed, no smith, depleted inputs and interrupted delivery cases. Reconcile production and spending, record first recovery and any lock. Keep baseline prices fixed.

**Evidence** — `docs/reviews/early_economy_measured/REVIEW.md:5–31` · `docs/reviews/early_economy_measured/economy_checkpoints.csv:1–37` · `scripts/core/worker_tool_review.gd:51–68`

#### F37 · A supper scene can imply food that nobody received

**Medium · Boundary · Batch E** · 1d · authored liberation only, no generic conquest

Reversible corruption and liberated dusk gathering are presentation. The credited rack correctly remained empty during transit. Generic ownership or meal security cannot be inferred from people around a fire.

**Recommendation** — Keep atmosphere independent. Use credited stock only for provision cues, show unknown under shared ownership, and distinguish gathering from a paid meal. Avoid new food payouts.

**Acceptance** — Observe empty, in-transit and deposited cargo through dusk, liberation, reload and a second owner. Only native deposit changes stored Food. No stale tint or duplicate meal.

**Evidence** — `scripts/tools/settlement_corruption_art.gd:3–41` · `scripts/systems/liberated_camp.gd:153–165` · `docs/reviews/earthroot_food_stock_review/REVIEW.md:8–9`

#### F39 · The party roster disappears when equipment is disabled

**Medium · Code · Batch Q** · 1d · deliberate pilot packaging today, keep default untouched

The strip and tab depend on P4 equipment even if P1 and P3 are running. An existing member still takes a duty slot while a tester may see only Warband or the story strip.

**Recommendation** — Offer a read-only roster link when P1 has members. Gate gear and orders individually and distinguish protected story companions from controllable residents.

**Acceptance** — Run P1 only, P1+P2, P1+P3 and P1+P4. Open and return to the correct member without unavailable actions. Empty and custom battle hide the strip.

**Evidence** — `scripts/ui/hud_panels.gd:2132–57` · `scripts/ui/hud_controller.gd:1006–31` · `scripts/ui/drawers/party_drawer.gd:54–87`
