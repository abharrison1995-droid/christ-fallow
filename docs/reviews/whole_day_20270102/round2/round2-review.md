# Christ Fallow · Independent second review

**Decision for Alex** — Accept the completed queue as a set of bounded pilots. Keep default activation, combined promotion and G2 on hold. The new work materially improves the game. A player can inspect a camp safely, see why a move is unavailable, resume a paid order and recall a stranded companion. The remaining risk is strongest when one system changes another system’s conditions during play.

## Three priorities

1. **Prove expeditions notice a blocked road themselves.** The retry works once the group is held. The test explicitly starts the failed path request. Test that missing transition on an actual outward trip and on the return with five Food before expanding raids. See R01.
2. **Protect the same people and paid goods through reassignment and reload.** Fix the reverse civic assignment check, reconcile surplus hunters and align tool receipt validation with collection. Then run a single uninterrupted workday with a lost station, obstructed drop and Continue. See R02 and R04–07.
3. **Finish the player-facing feedback loop.** Clear transient Pack totals on F10, prevent a duplicated danger line and keep the next smith cost visible and current. These are small changes with frequent player impact. See R03 and R08–09.

[Machine-readable findings](round2-findings.csv) · [Source manifest and receipt index](round2-source-manifest.md)

## Baseline and audit result

All source locations below refer to **617daf66d0e872fca05439a53baed5856817b13b** in `little-steve/whole-day-consolidated-handoff`. The only changes after **9237286cbacf901b555dadb74c756a23c5708eda** are the four final handover files. The original review **b343e3b97f76c599a167a6d42cc02dcc7e1aee19** and supplied overhaul **00523c156bde232e680bf77183fc5a41e8b3348e** are ancestors. Dot supplied publication verification. I checked local object history for all 25 registered heads. No fresh remote lookup or unpublished refactor inspection. No inference about Big Steve’s local candidate.

I read the final handover, dispositions, register, 25 batch reports, supporting audit, relevant code and verifier changes, and local run records. I screened 113 directories, including four with Earthroot prefixes. The 83 selected console hashes match the reports. Their command receipts report clean revisions reachable from the handoff. All selected exit files show zero with empty stderr. Summing the relevant final suite footer or PASS lines where there is no footer reproduces **2,416 selected assertions in 79 runs and four additional completed founding routes**. No per-batch arithmetic discrepancy. Repeated checks, controls and predecessor fixtures overlap. The exact execution pin varies by run. A passing ancestor supplies evidence for its scope only.

The command evidence is less portable. 58 selected command hashes match and three Q1 command texts match after whitespace normalization. Another 22 selected commands survive locally but their published command blocks say `System.Object[]`. The manifest recovers their switches and records local hashes. This limits reproducibility without invalidating matching consoles. R16 describes the packaging fix.

The original register remains intact. Its 16 scoped GO, 15 partial and eight held entries count decisions about the original 39. The 18 follow-up findings here use different IDs. High means a gate on the affected combination. Medium means a material usability, reliability or evidence improvement. **Code** identifies a deterministic source path, with runtime consequences labelled where inferred. **Observed** is bounded to a receipt or image. **Risk** requires a targeted reproduction. **Proposal** is an optional design change. I performed no gameplay, hardware, audio or performance tests.

## What earned its scoped pass

| Original scope | Independent reading of the evidence |
|---|---|
| F01, F18–21, F32 | Q1 consumes settlement inspection and resolves Set route through disclosed intel at `ui/world_map_overlay:1164–1170`. Q2 centralises endpoint and hostile refusal at `core/personal_party_orders:64–108`. Preserve those checks. Q3 distinguishes storage constraints and observation age. Q4 uses explicit Check then Expand, with live revalidation at `ui/drawers/colony_drawer_herds:354–393`. The extra click buys an actual cost check. Keep the layout stable while checking. |
| F03–04, F23 | S1 preserves work through bench loss on the existing order. S2 recovers the original service at the lost depot. S4 rejects a stale displayed route before payment. See s1smith-recovery01 lines 30–34, s2tool-recovery02 lines 10–26 and s4craft-on01 lines 13–14 and 24. The S1 and S2 verifiers call save and load within the same process (`tools/verify_smith_station_recovery:92–108`, `tools/verify_tool_depot_recovery:62–87`). Their “cold reload” labels do not establish process restart. |
| F08–11 | P1 demonstrates genuine movement after recall and automatic recovery when the fire returns (`tools/verify_party_blocked_return:58–71`). E1 holds raw cargo rather than paying early. E2’s alternate 232 physically delivered the original 30 Food, 10 Hide and 7.5 Bone. E3 crossed a separate cold boundary and delivered 22.5 Food, 7.5 Hide and 5 Bone after selecting a farther fire. Near-fire placement inside a pen was staged. No single run joins both route selectors with live civic work. |
| F13, F15, F25 | M1 uses the mounted envelope when changing rails. M2 is a verifier switch, with the original busy site passing for one configuration. S3 quotes from the edge of an expanded pen. Retain the safety refusal on occupied geometry. Do not blame the earlier mounted Follow variability on these changes. |
| F31, F34–35, F39 | Q5 exposes the roster without enabling equipment, confirmed in q5roster-p1on03 lines 14–18. Q6 fixed the tested founder path using a genuine competing target. Only two runs on seed 424242 needed recovery. Q7 confirms Tab traversal to radar and exact member return, including a safe fallback after death. Q8 confirms the existing consent boundary under synthetic input. It changes no combat behavior. |
| F26–30, F37 | E4 separates credited food, projected daily charges, regular feed and conservative riding reserve. The test checks a stocked day without captives, plus a shortage (`tools/verify_ration_clarity:48–66`). H1 measures resolved night occupancy and short Chief crossings. R2 describes the original receipt for participants only. The victim gets no destination, the unrelated player gets nothing (`core/raid_diplomatic_status_review:8–41`). The diagnostic card is not a live player intelligence feed. |
| F05, F22, F33, F36 | S5 measured one actual hand-work delivery at 28.65 native seconds from a staged near-spent tool and a paid repair at 11.33 seconds from resource availability (s5tools-on03 lines 16–32). This resolves the absence of any fallback example. It cannot establish a sustainable economy. Q9 demonstrates quiet grouping for loose pickups only. No change to solver, damage, prices or yields is warranted. |

### What the failed runs mean

* **Keep the negatives.** R1 cold03 failed before cold04. E2 on01 and on02 failed delivery before alt03. E3 cold02 failed the farther-fire assertion before cold03. The corrected narrower successes stand. The log selection cannot establish how often these scenarios fail in free play.
* **A process exit alone is insufficient.** q5roster-p1on01 exited zero with 147,545 bytes of stderr. The prefixed E3 hold01 also has script-error evidence. Neither is selected. Q2’s initial run failed six assertions. The final two 58-check lanes and 49-check control replace it for the tested cases.
* **Preserve unresolved failures.** m2busy-default-off01 reached the safety refusal after 32 successes. r2-polityind01 ended at startup with exit −1073740940 and no assertions. The clean 22-check retry proves the scenario can complete. It does not explain the crash. Keep that startup incident separate from diplomacy correctness and repeat on the target machine.
* **Treat Q6’s revised success criterion honestly.** The guide run recorded `point_reached=false` with the right native target, unchanged Food and final route completion. That is valid interaction evidence. Do not report it as exact waypoint accuracy or proof of unaided discovery.

### What I could see

I examined reduced previews of six retained frames, listed in the manifest. Q9’s backed receipt sits above the radar and leaves the first-person hand line clear in that frame. Q6 places the alternate instruction beside the real Offer Food action. Q4’s two axes separate maximum size from a payable next step. Q7 puts radar range in the map footer. The S5 shot shows the service explanation reaching below the visible bench area. E4 displays a long explanatory block before the herd actions. These are reasons to improve hierarchy, not proof of clipping across every scale. Retain the existing typography, quiet colours and contrast, title, voices, music and accessibility settings.

## Prioritised follow-up findings

Source shorthand expands to `scripts/<path>.gd` at the exact handoff above unless a document is specified. Run names expand to `%LOCALAPPDATA%/Temp/cfo10w30/dayreview-<case>/console.log` unless a filename is shown. Effort denotes approximate focused engineer time, excluding integration and hardware queues. All checks below are prospective.

### R01 · Retry starts too late for a newly blocked road

**High · Code · R1 · 2–3d**

A failed reply can enter hold and recover. The verifier explicitly calls _route_trade_from_carrier after placing the wall. The revision check on an already accepted route covers trade only. A live raid that stalls without a failed reply can miss the new recovery path.

**Change** — Detect changed obstructed segments or bounded lack of travel progress outside combat. Request one native reproof from the real carrier. Keep loot and truce authority unchanged.

**Acceptance** — After departure insert a real obstacle without calling a path helper. Verify hold, bounded retry, truce and clearance on empty outbound and loaded inbound legs. Reload while held. One operation, no projected credit.

**Source** — `core/travelling_groups:209–230,248–302,339–346,704–716` · `tools/verify_raid_route_retry:22–35`  
**Evidence** — r1route-cold04:26–29

### R02 · Civic exclusion still depends on assignment order

**High · Code · P2 · 1–2d**

The civic entry refuses an active smith, service target or hunter. The reverse selectors check personal duty but omit civic tags. An otherwise eligible builder already on civic duty can still be selected for paid work. Whether the composed scheduler does so is untested.

**Change** — Use a read-only existing-duty predicate at both selection and reservation. Keep shelter’s narrow ordinary-load exception. Avoid a new lease registry.

**Acceptance** — Start with an idle builder on a ground duty, then commission with and without a substitute. Repeat for tool and hunt. Reverse the order, release and reload. No payment for unavailable labour, leaked lease or bed reassignment.

**Source** — `tools/capital_civic_eligibility:9–29` · `core/smith_order_review:113–114` · `core/worker_tool_review:51–52` · `core/hunt_review_coordinator:31–32` · `tools/verify_civic_party_exclusion:59–70`  
**Evidence** — p2civic-on01

### R03 · Quickload can mix pickup totals across timelines

**High · Code · Q9 · 0.5d**

The reset runs on game_started. In-session load emits campaign_loaded without game_started. That handler clears visible text but leaves totals, recent warning, timers and tooltip. A new pickup inside three seconds can include discarded gains or restore an obsolete warning.

**Change** — Share a transient display reset across both lifecycle events, including previous line, tooltip, fade and panel styling. Do not serialize it.

**Acceptance** — Save before collecting Wood, collect it, immediately F10 and collect Stone. Show Stone only. Repeat after danger and after a rejected load. Check the actual pack and history separately.

**Source** — `ui/hud_controller:247–249,701–707,950–992,1304–1327` · `core/game_state:2559,2600–2602` · `tools/verify_pack_receipt_hud:35–60`  
**Evidence** — q9receipt-on01:14–22,29–31

### R04 · Repeated obstruction can retain surplus hunters

**High · Risk · E2 · 2–3d**

Reproof releases carriers and appends replacements to the same party. Clearing the pose removes carry metadata only. An original blocked member still belongs to the party and non-carriers stop moving. Repeated changes could occupy the local hunter pool and persist it through Continue.

**Change** — Distinguish necessary participants from released substitutes using existing membership and carrier fields. Return surplus residents to ordinary duty once safe. Preserve original contribution history.

**Acceptance** — Alternate blockers across three volunteers then save mid-pickup. Count tagged workers, leases and restored members. Only required carriers stay occupied, original claim survives and delivers once.

**Source** — `core/hunt_review_coordinator:480–487,622–651,752–770,777–783,824` · `core/hunt_save_envelope:114–128`  
**Evidence** — e2haul-alt03:25–28,41–42

### R05 · A reachable prep point can still leave the cook stranded

**High · Risk · E3 · 2–4d**

The plan proves cargo to prep and prep to spit. Actual preparation targets a point 0.95 m beyond the cargo and two carriers aim at lateral offsets. A blocked work stance returns a hold. A finite cached positive plan has no age limit while IDs, phase and revision match.

**Change** — Check actual work positions for relevant actors. Invalidate the positive plan on blocked stance or sustained no progress. Bound rescans and retain raw custody.

**Acceptance** — Leave centre clear and block only one working side. Require a truthful wait and alternate stance or hearth after clearance. Reopen the gate during Continue. No remote cooking or double deposit.

**Source** — `core/hunt_review_coordinator:325–349,365–381,411–424,696–707`  
**Evidence** — e3pen-cold03:30–42

### R06 · A replacement building can bury the service bundle

**High · Risk · S2 · 2d**

Recovery steers to the old depot centre and collects within 2 m. It checks neither a reachable pickup point nor a separating wall. A new solid footprint could block forever or permit collection across a rail. The single open-site recovery passed.

**Change** — Keep the original receipt location. Resolve a safe physical contact point with native navigation and require unobstructed interaction. Show a blocked reason rather than moving the item remotely.

**Acceptance** — Replace the depot with a different building, put a wall between worker and bundle, save and reload. No through-wall pickup. Clear approach, collect once, verify serial, party eligibility and prop cleanup.

**Source** — `core/worker_tool_review:91–115,161–199` · `tools/verify_tool_depot_recovery:50–87`  
**Evidence** — s2tool-recovery02:10–26

### R07 · A ready service can pass validation and fail collection

**High · Code · S2 · 1–2d**

For a delivered matching service the validator compares target, ID and recipe but skips the smith serial check used for active work. Collection rejects a different smith serial. A damaged packet with valid ready.serial and only the delivered order serial changed can therefore strand the paid service. No ordinary save corruption was observed.

**Change** — Validate the same linked fields at load and collection for the matching delivered order. Preserve legacy receipts lacking serial and allow a later unrelated smith order. Keep migration with Big Steve.

**Acceptance** — Mutate only delivered tool_serial in a disposable fixture. Reject before world mutation. Accept genuine legacy data and an intervening unrelated order. One collection, no reset or new charge.

**Source** — `core/campaign_save:1087–1099` · `core/worker_tool_review:36–49,169–174,188–199`  
**Evidence** — s2tool-recovery02:14–19

### R08 · Pickup priority can show the same danger twice

**Medium · Code · Q9 · 0.5–1d**

The pickup logs normal info first. That shifts the alert into the visible previous row. The priority branch then restores the same alert to latest without hiding previous. A later warning can also replace a danger. The test checks previous visibility only before danger.

**Change** — Separate full history from collapsed selection. Render priority once, collapse duplicate text, and rank danger above ordinary warnings until expiry.

**Acceptance** — Danger → pickup → warning → piece sweep within three seconds. One urgent line, every event in history, quiet gains resume afterwards. Repeat expanded and collapsed.

**Source** — `entities/player_interaction:740–746,760–765` · `core/game_state:2346–2347` · `ui/hud_controller:1304–1315,1335–1351`  
**Evidence** — q9receipt-on01:15,21–22

### R09 · The displayed service quote can outlive its facts

**Medium · Code · S5 · 1d**

The quote omits the post-cancel retry_after condition. The shown rebuild signature omits uses, eligibility, ready state and service-specific affordability. Collection can leave the same delivered smith row while the old paid-collection text remains. The screenshot requires scrolling to finish the message.

**Change** — Derive the reason from the tick predicate. Update a compact line by service state without rebuilding the whole drawer. Keep detail and costs accessible on focus.

**Acceptance** — Keep the bench open across cancellation, one extraction, last Fiber, worker wound and collection. Check sentence, cost and focus at each transition without reopening.

**Source** — `core/worker_tool_review:125–140,155–157,215–233` · `ui/drawers/weapon_bench:382–390` · `ui/drawers/colony_drawer:846–875`  
**Evidence** — s5tools-on03:18–24,29–32

### R10 · The busy-pen comparison changes two variables

**Medium · Observed · M2 · 1–2d**

Normal roster with clearance passed 47. Default roster without clearance stopped at 32/33 when an actor remained near the perimeter. This is a valid safety refusal. The two runs cannot isolate roster, clearance or traffic as cause.

**Change** — Complete both missing combinations with matched starts and repeated natural traffic. Show the obstructed edge and actor type when locally visible. Never auto-pay on clearance.

**Acceptance** — Cross each roster with clearance on/off, retry manually after natural passage, exercise both axes and cold reload. Report blocked duration and all failures. No weaker envelope or forced animal movement.

**Source** — `tools/verify_modular_pen_review:144–155,189–222,229–252` · `core/modular_pen_review:179–206,224–227`  
**Evidence** — m2busy-on01:35–62 and m2busy-default-off01:45–48

### R11 · Pen repair checks other rails but not general obstruction

**Medium · Code · S3 · 1d**

The side-specific quote calls has_pen_clearance which checks registered pens only. Reach and finite terrain alone do not exclude a separate wall or solid object between actor and rail. Actual placement may limit reproduction.

**Change** — Test a legal obstructed side and use the existing world contact check up to the same-side approach. Continue to avoid requiring the actor to enter a blocked rail cell.

**Acceptance** — Compare clear side, adjacent wall, gate gap, far corner and combat. Disabled preview and commit agree, no spend on obstruction, old buildings unchanged.

**Source** — `core/army_upkeep_review:119–149` · `core/valley_navigation:181–184`  
**Evidence** — s3penrepair-on01

### R12 · Home occupancy has stronger evidence than a full day’s routine

**Medium · Observed · H1 · 1–2d**

All 49 eligible residents were in sleep activity near resolved rest points at sample second 16. The test sets 23.99, steps midnight, sets 6.1 then 22. The final check recomputes eligibility and accepts bed_world_position which can fall back to camp. Earlier usable claims help but do not rule out later fallback or disappearance.

**Change** — Keep the fast probe. Add a fixed starting cohort, reconcile births and absences, assert live hut and unique finite slot at arrival, and follow a working family through an uninterrupted dusk.

**Acceptance** — Record start, duty, meal, arrival, sleep dwell and dawn departure over two nights. Remove a hut and send one member away. Explicitly account for every ID without counting camp fallback.

**Source** — `tools/verify_earthroot_network_continue:60–72,230–272` · `core/housing_system:268–281`  
**Evidence** — h1-homes01:26–33

### R13 · The gate result is a local crossing with a sampling gap

**Medium · Observed · H1 · 1–2d**

The Chief crosses three gates both ways with W and automatic camera steering. Each leg gets a staged start. Four preparation frames and ten release frames are outside the per-step loop. Final projected progress includes the release motion, explaining why it can exceed sampled path length.

**Change** — Track all physics steps through rest, label the staged segments and add a real worker carrying something between two destinations. Keep the Chief test as a geometry control.

**Acceptance** — For each gate require sampled path at least endpoint displacement within tolerance. Repeat under opposing traffic, after growth and on return. A closed negative must prevent crossing without fictional delivery.

**Source** — `tools/verify_earthroot_fighting_grounds:31,185–192,240–272`  
**Evidence** — h1-gates01:16,22,30,35

### R14 · The founder solution depends on finding a clear angle

**Medium · Observed · Q6 · 1d**

The scripted walker reached the right verb and completed the route even with point_reached false. It searches candidate approaches. The player sees Move clear to gather without a direction. The gather check tests eligibility, not available Pack space.

**Change** — When conflict persists identify the nearby resource and show the actual capacity reason first if full. Keep Offer Food primary. Avoid a new global key or automated path.

**Acceptance** — A first-time player obtains stone without spending Food with guide on/off and a remapped interaction. Repeat with full pack, rescue and no viable angle. Distinguish target success from geometric precision.

**Source** — `entities/player_interaction:122–154,411–419` · `ui/world_prompts_overlay:206,877–889` · `tools/measure_first_founding_native_route:242–295`  
**Evidence** — q6gather-424242-guide03:18,33 and q6gather-424242-noguide03

### R15 · Keyboard access changes an existing map shortcut

**Medium · Code · Q7 · 1–2d**

With the flag, Tab no longer invokes the default command drawer while the map is open. This enables traversal but changes learned behavior. The verifier directly focuses roster actions and consent choices. Synthetic pad B and focus notifications do not establish a complete hardware route.

**Change** — Teach Tab navigation in the map footer and ensure an explicit Tribe path survives rebinding. Keep safe Back focus. Exercise controller navigation from the world without programmatic focus.

**Acceptance** — Traverse range, map, roster, third member, Back, death fallback and consent using keyboard then a real pad. Hold Accept across focus loss. No unintended fight, roll, drawer or world input.

**Source** — `ui/hud_controller:331–340,1173–1198` · `tools/verify_accessible_return:23–35,52–82` · `tools/verify_consent_input:34–57`  
**Evidence** — q7access-on02:7–10,21 and q8consent-on01:8–14

### R16 · Twenty-two selected commands are missing from published reports

**Medium · Code · Q2 · 0.5d**

The report generator printed System.Object[] in 27 blocks including superseded cases. The 22 selected consoles still match. A reader of Git alone cannot reproduce those invocations from the command sections.

**Change** — Publish normalized argument arrays and their hashes with fixture references and tested code SHA. Fail packaging when a command is empty or contains a type placeholder.

**Acceptance** — Regenerate metadata from retained receipts. Round-trip paths with spaces and compare all argument vectors. A placeholder must fail the packaging check.

**Source** — `docs/reviews/whole_day_20270102/Q2_PARTY.md:13` · `Q3_FEEDBACK.md, Q4_PEN.md, S1_SMITH_RECOVERY.md, S2_TOOL_RECOVERY.md and P1_RETURN.md command blocks`  
**Evidence** — q2party-on03/command.txt and 21 other manifest entries marked local

### R17 · A management screen can repeat work every refresh

**Medium · Risk · Q4 · 1–2d**

The signature requests gate refusal per pen, scanning actor containers and potentially mounted clearance. Forecasting also enumerates mounts and pen occupants. Correct separate runs give no combined frame-time bound. Frequent changes may disrupt a two-step preview.

**Change** — Measure call count and rebuild cost first. Reuse one read-only forecast per refresh and derive nearby occupancy from existing spatial queries if needed. Always recheck on commit.

**Acceptance** — Compare closed versus open Herds at 6, 12 and 30 residents with several pens. Record p95 frame time, focus stability and stale previews. An entering rider must still prevent payment.

**Source** — `ui/drawers/colony_drawer_herds:155–224,315–325` · `core/modular_pen_review:167–206` · `core/food_forecast_review:11–35` · `ui/hud_panels:1631–1634`  
**Evidence** — q4pen-on02 and e4ration-on02

### R18 · The herd screen explains the test more than the next decision

**Medium · Proposal · E4 · 1d**

The rendered text combines stores, midnight, pen costs, disclaimers and optional reserve. The line about evening gatherings belongs in help. Trial recipe and repeated depot instructions compete with the actual action. The midnight estimate can be read as projected remaining stock.

**Change** — Lead with Stored and Due at midnight, separate next pen feed and optional buffer. Give one local next action and a focusable explanation of exclusions. Retain exact native amounts and the Stone Age theme.

**Acceptance** — At 960×540 and large text read current Food, next obligation, saddle cost and blocking reason without hover. Include zero stock, uncredited cargo, no pen and mixed mounts.

**Source** — `core/food_forecast_review:27–36` · `ui/drawers/colony_drawer_herds:155–190,400–416` · `ui/drawers/colony_drawer:542–549`  
**Evidence** — e4ration-on02/e4-ration-clarity.png and s5tools-on03/s5-tool-quote.png

## Isolated work and integration order

**Little Steve can do now, in separate review batches**

1. **One-day feedback pass.** Start with R03, R08 and the report generator in R16. Preserve the original log and activation switches. Reuse a single presentation reset and a single priority choice. Follow with R09 and R18 as a separate drawer change.
2. **Two-way eligibility and custody.** Write the reverse-order fixtures in R02, then reproduce R04–07 one at a time using the current claim, worker serial and activity registry. A missing worker is not evidence of permanent death. Keep unrecoverable goods visibly held. Do not add compensation or another inventory.
3. **Movement qualification.** Start R01 without the direct helper call. Run the matched pen grid and worker trips in R10–13. Record traffic, dwell and progress before altering movement. Stop at diagnostic evidence if a change would affect the global navigation or physical solver.
4. **Human usability.** Test R14–15 and R17–18 on the target display and controller. Let someone unfamiliar with the fixtures find the pickup, issue a local order, recover a paid service and identify the next task without coaching. Keep full detail in the drawer and brief, diegetic feedback in play.

**Big Steve’s integration gates**

Pin the actual successor first and compare its baseline to the supplied overhaul. Diff the consolidated runtime by authority. Do not independently merge the 25 nested heads. Across the review queue the non-tool script diff alone changes 27 files with 995 insertions and 78 deletions. Keep the per-batch diagnostic switches until their separate negatives pass. For repeatability, use named QA launch profiles that expand to the existing switches, log the resolved set and warn on missing prerequisites. Do not introduce an all-on runtime switch. Q1–Q4 share one interaction switch. P1 and P2 share one recovery switch. M2 and H1 walking are verifier controls. Q8 tests existing controls. R2 is a diagnostic helper.

### Proposed acceptance matrix

Every group below is additive within a row. The manifest lists observed per-run flags, sources and exact revisions. These proposed combinations are **untested** unless a corresponding receipt is listed. Use only disposable native QA data. Repeat with no new switches, remove one prerequisite at a time and compare both roster modes with and without `--normal-roster`. A flag-off launch on a fresh world is a control, not a safe rollback of every existing packet.

| Lane and source batches | Exact switch group | Required negatives and acceptance |
|---|---|---|
| Baseline and O1–O4 · Q1, Q6, Q8 | Start empty. Add `--opening-shield-lesson-review --opening-transition-review --opening-contextual-lessons-review --opening-wayfinding-review --whole-day-interaction-review --whole-day-gather-conflict-review --physical-inventory-review` | Run actual opening and Skip, guide on/off, seeds 424242–424244. Inspect map without replacing a route. Rebind, lose focus, reconnect pad, back out and Continue before consent. No combat, payment or voice interruption from inspection. |
| Party and command · P1/P2, Q2/Q5/Q7 | `--household-homes --personal-party-roster-review --whole-day-party-roster-review --whole-day-party-recovery-review --whole-day-interaction-review --whole-day-accessible-return-review`. Add `--named-party-companions-review --personal-party-orders-review --personal-party-equipment-review` separately then together. | Invite before and after civic assignment, wound, lose home, recall, remove an inspected member, change target allegiance. One existing actor and bed, one action per press, no hidden equipment issue. Test vanished and last surviving member. |
| Paid work · S1/S2/S4/S5, Q3/Q9 | `--physical-inventory-review --smith-order-review --worker-tools-review --whole-day-custody-review --whole-day-craft-quote-review --whole-day-tool-service-clarity-review --whole-day-interaction-review --whole-day-pack-receipt-review` | Destroy bench and depot at every custody boundary. Cancel before pickup, deplete Fiber, reassign, collect, quickload and restart the process. Test delivered serial mismatch, overlapping old and new orders, full Pack and injury during pickup. Exactly one debit and one valid result or documented hold. |
| Food and herd · E1–E4 | `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-recoverable-hunt-review --earthroot-broken-haul-review --whole-day-hearth-recovery-review --whole-day-haul-route-review --whole-day-hearth-route-review --whole-day-ration-clarity-review --modular-pen-review` | Require real configured owner, hunt coordinator, pen and claim before starting. Test a blocked paired load and a later hearth change in the same session. Verify no fallback to another owner, unpaid meal or orphaned helpers. Separately gate `--earthroot-husbandry-review --earthroot-provisions-review --earthroot-lean-days-review` with their actual fixture. Startup remains F06. |
| Pen and repair · M1/M2, Q4, S3, E4 | `--modular-pen-review --whole-day-interaction-review --army-upkeep-review --whole-day-pen-repair-review --whole-day-ration-clarity-review`. Cross `--whole-day-pen-clearance-review` on/off. Add `--whole-day-busy-pen-review` only for its verifier. Add `--smith-order-review --deer-saddle-custody-review --boar-saddle-custody-review` for a separate paid pair. | Approach from each side and with rider. Move an actor in after Check. Verify correct refusal without payment and natural retry. Check occupancy, fitted identities, costs, width/length and damaged rails after a true restart. Never infer saddle qualification from the busy-only run. |
| Journeys · H1 | `--earthroot-settlement-network --network-postgrowth-sleep` with grown fixture. Separately `--earthroot-settlement-network --earthroot-fighting-grounds-review --grounds-cold --whole-day-native-gate-review` with gate fixture and ring geometry. | Repeat without clock jumps or staged starts for the workday check. Include family, guard, wounded, away and newly born cases. Distinguish occupancy from travel and pay for supplies only on native handoff. |
| Raid and polity · R1/R2 | Base `--earthroot-settlement-network --earthroot-hunt-review --earthroot-processing-review --earthroot-two-camps-review`. Add `--earthroot-empty-raid-review --whole-day-raid-route-review` then `--earthroot-raid-loot-review --earthroot-raid-loot-recovery`. Test `--earthroot-polity-review` separately on the pair. | No injected retry. Exercise empty stock, outbound obstruction, five Food in transit, carrier death, truce, loss of both escorts, changed chief, unrelated viewer and two cold loads. Reject leaked intelligence or duplicate payment. Do not approve new claimants or fiscal authority. |
| Combat isolation · prior G1R | Run the successor’s ordinary K1j and existing contact checks first. Test `--gauntlet-review` only where G1R is independently present. | No evidence here of a new natural win or G2. Verify native accepted contact, visible response, loss, manual win, retry and abandonment with campaign bytes and XP unchanged. Test a real guard or hit alongside Pack feedback, both cameras and mounted. Preserve Half Sword input and follow-through. |

Across UI lanes capture 960×540, 1280×720 and 1600×900 at normal and large text, reduced motion, keyboard-only and real controller. Inspect reachable controls, scrolling, clipping, contrast, focus after removal and whether the player can see the imminent contact. Collect matched frame-time distributions before optimising. Re-run save validation on the actual integration candidate before allowing any re-save of a migrated QA copy.

## Decisions still open, ranked by dependency

1. **Integration owner first** — F06, F16 and F17. Establish who creates and restores coordinators, which switch combinations reject saves and what happens if restoration fails after validation. One failed load must leave the current world and source slot intact. No blanket rollback assurance.
2. **Alex’s custody policy** — F05, F07, F12, F22 and F24. Choose whether deliberate manual taming may spend protected food, whether the Chief rides bareback or needs a paid fitting, who may defer automatic tool work, what happens after confirmed permanent death and whether shadow armour ever affects an exchange. Keep existing prices and combat effects pending decisions.
3. **Qualification before wider systems** — F14 and F38. Resolve matched mounted Follow variation, human controller use and a natural G1R victory before progression or broad mount rollout. Do not treat an automated verdict as a human win.
4. **Lower immediate payoff** — F29–30 and generic conquest. Keep unclaimed loot, office retirement, changed jurisdiction and wider territorial or tribute policy held until authority, survivor rights, debit provenance and recovery behavior are explicit.

**Release recommendation** — Preserve the 16 scoped approvals with their original boundaries. The 15 partials still need their named evidence or policy. Leave the eight holds in place. Do not infer a production release from the aggregate count.

