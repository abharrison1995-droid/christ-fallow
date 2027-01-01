# S5 | Measured early economy – selected native qualification

Pinned game base: ff20c8cdd04a184c077c140fef1b4ae0db8e4293 (S4); actual review is measurement-only. No changed costs, yields, timers, food charges or damage. Native Godot 4.8 Forward+, headless and fixed 60 physics frames/s. All six selected normal-time autonomous trials exit 0 with 104/104 harness assertions, empty stderr. Three native days (3 × 1,200 seconds) per case; one seed 424242. Not manual freeplay. The opening route is separately measured below.

## Final stocks after 60 native minutes

| Initial pop | Lane | Final pop/housing | Food | Wood | Stone | Food produced/spent | Tracked tool cycles/services/fallback |
|---:|---|---:|---:|---:|---:|---:|---|
| 6 | baseline | 11/12 | 3,942.0 | 1,308 | 398 | 3,985.0/78 | n/a |
| 6 | candidate | 12/12 | 4,165.0 | 1,294 | 396 | 4,220.0/90 | 255/5/0 |
| 12 | baseline | 20/20 | 9,974.0 | 2,513 | 983 | 10,075.1/136 | n/a |
| 12 | candidate | 20/20 | 9,924.0 | 2,474 | 996 | 10,025.1/136 | 240/5/0 |
| 30 | baseline | 36/36 | 19,448.5 | 6,168 | 2,188 | 19,587.5/174 | n/a |
| 30 | candidate | 36/36 | 19,523.5 | 6,125 | 2,197 | 19,662.6/174 | 199/4/0 |

All cases had zero hungry residents at every recorded checkpoint. All 36 checkpoint stock balances (nine resource keys each) reconciled within 0.1 unit, from initial stock + recorded production − recorded spending. The 30-resident baseline initial attempt was orphaned after its 5-minute checkpoint without an engine exit code; this is a tooling interruption not a gameplay failure. Its partial result is retained and excluded; the unique retry finished 21/21. The first 1/5-minute baseline checkpoints matched on retry.

## How to interpret this

- Each fixture begins with the same native treasury, prebuilt intact campfire, mound, bench, huts; 12/30 also lodge. The harness spawns residents with fixed starting roles and uses real native gather nodes and resource accounting. Rivals were paused for initial throughput isolation, bandit grace extended; actual ledger still contains some external spending. This setting measures post-foundation autonomous throughput, **not** the real player-driven opening, survival or route time.
- Candidate flags compound S1 physical inventory, S2 smith orders, S3 one tracked work tool, S4 upkeep; unflagged is same revision without pilots. Tool service prices and lifetime are trial hypotheses. Eligible worker completes actual extraction, repairs/replaces through paid order and collection. 694 tracked productive cycles across the three candidate cases, 14 paid services, zero fallback; no conclusion about all workers or all role families.
- Food spent includes more than rations; do not attribute the entire spending column to feeding. Births, path/availability, source reaching, work roles and inherent nondeterministic behavior diverged at 15 minutes. This is one seed and combined flags, not a causal estimate of the individual tool effect. Do not infer that the difference in final stock comes entirely from the new features.
- Starting W28/S18/Fiber6/Hide8/Food35 plus other actual starter stores. Campfire W8/S6; sleeping hut W14/Fiber3/Hide4; weapon bench W6/S4: combined W28/S10/Fiber3/Hide4. The first three buildings are already affordable at start. In this controlled fixture even the 6-person economy generates > 3,900 food and > 1,200 wood over three native days. An arbitrary blanket increase in costs or generic yield cut would mix early founder and later settlement problems.

## Recommendation after route evidence

Keep native base prices and yields. The selected founder route demonstrates real personal pack/depot and native construction without teleportation; full human-paced opening remains unqualified. Make early progression earned through real travel and delivery; keep one clear objective and affordable starter camp. Measure production vs eligible demand at larger settlements before scaling the single-worker service test beyond one worker. No across-the-board balance changes until a real manual playthrough and additional population/terrain seeds, or a justified separately tested adjustment.

## Held cases and next gate

Actual unassisted start including cutscenes, human decision time, first contact and recruitment, starvation or defended raids, weather/terrain seeds beyond the controlled single seed, multi-worker condition and seller/buyer routes, first actual gear condition and inventory handoff under normal gameplay, and opening-plus-party integration remain held. Run further matched controlled populations/terrain seeds if qualifying a balance decision. Keep the full planned matrix distinguished from selected runs.

## Reproducibility

See economy_checkpoints.csv and cases.json for source case counts, cumulative production/spending, stock, sampled working/blocked states, hash and exact number of checks. Rebuild with summarize_economy_cases.py from the selected native case outputs. The Godot harness is scripts/tools/measure_early_economy_review.gd; use the repo Windows runner, isolated APPDATA, shared GPU lock, same source and specified flags. Use actual completed logs rather than summing cumulative checkpoints. All wall times are headless local throughput, not gameplay FPS or player time.
## Native founder-route comparison (three seeds, two lanes)

Every route begins with one founder, unchanged starter stores, and a fresh seeded campaign with the story bypassed. Native auto-travel and scripted W movement provide repeatable approaches; actual interaction target preflight, E gathering, native costs, building placement and construction are exercised. No forced positions, cheats or resource injection. S1 only is enabled in candidate, not all S1-S4. Baseline walks the same return route even though resource credit occurs on pickup. Seconds below are simulation time, not human play or cinematic elapsed time.

| Seed | Lane | Campfire s | Hut s | Bench s | Travel m | Gather steps | Exit |
|---|---|---:|---:|---:|---:|---:|---:|
| 424242 | baseline | 7.33 | 47.90 | 51.23 | 263.64 | 2/3 | 1 |
| 424242 | S1 | 7.33 | 48.00 | 51.33 | 263.88 | 2/3 | 1 |
| 424243 | baseline | 7.17 | 65.30 | 68.63 | 366.03 | 3/3 | 0 |
| 424243 | S1 | 7.17 | 65.62 | 68.95 | 367.46 | 3/3 | 0 |
| 424244 | baseline | 7.17 | 58.05 | 61.38 | 313.95 | 3/3 | 0 |
| 424244 | S1 | 7.17 | 57.77 | 61.10 | 314.81 | 3/3 | 0 |

All 18 planned buildings constructed across six routes; zero teleports, zero stderr. Four complete gathering routes observed to five native minutes. Candidate physically deposited all credited material (8/12/12 units by seed, 32 total); native base directly credited the same quantities. Seed 424242 was held in BOTH lanes because Lyra and Bram's feral recruiting interaction took precedence at the two targeted loose-stone nodes. Both buildings still affordable and constructed. Seed 424243's first wood target was similarly blocked by Rhea but an alternative succeeded. This is a genuine inherited interaction-selection limitation of these routes, not evidence of bad resource price or a regression in inventory. Two earlier route drafts exited nonzero, including a harness approach-tolerance defect corrected before this final paired matrix; they are excluded, not silently counted as passes. All cases used same final test script and source.

This is not a replay of the story/tutorial route, not a manual timing benchmark, and not evidence that the entire valley has no alternative resource nodes. Starting stock already buys the three buildings. Matched route completion times differ by under 0.4 native seconds with the forced matching returns; this does not estimate the human inconvenience of walking back versus legacy direct credit.

## Handoff decision

GO for measurement report and gated S1-S4 prototypes already reviewed; CONDITIONAL GO for separately qualified opening flow. NO-GO for global price, yield, durability or maintenance rebalance from these selected data. Prioritize revealing and selecting overlapping interaction targets (e.g. Offer Food versus Gather) in the opening UX; preserve existing native target authority until a separately reviewed design passes. Later calibrate progression with manual founding and multi-seed, multi-role population/season scarcity trials, with earned delivery/sinks rather than arbitrary cost multipliers. No production behavior or default changes in this branch.

## Exact invocation

Use isolated APPDATA/LOCALAPPDATA and scratch out-dir/height-dir, one Godot process at a time; headless 4.8 60Hz physics, unlimited render FPS. The selected economy fixture takes --seed=424242 --population=6,12,30 (one per case) --minutes=60, plus --out-dir and --height-dir. Candidate economy flags: --physical-inventory-review --smith-order-review --worker-tools-review --army-upkeep-review. Use --fixed-fps 60, --rendering-method forward_plus --rendering-driver vulkan and --quit-after 250000 for economy, 45000 for founder. Founder fixture: --seed=424242,424243,424244 (one per case) --minutes=5, --out-dir, --height-dir; candidate adds --physical-inventory-review. Invoke each via --headless --max-fps 0 --path <isolated checkout> --script res://scripts/tools/measure_early_economy_review.gd (or measure_first_founding_native_route.gd) -- <case arguments>. Full native console, exact commands, exit receipts and raw outputs retained outside Git, case hashes and compact measurements included here. 'draft' in the route JSON denotes the diagnostic fixture rather than an approved gameplay mode. No commit modifies runtime.
