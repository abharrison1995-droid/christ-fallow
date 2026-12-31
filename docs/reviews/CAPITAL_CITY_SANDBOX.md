# Capital city sandbox (opt-in review)
Base `80e3feacd6cdba0ebd89f24231d1a92f768efe70`, verified successor of wildlife-motion-pilot2 and B3. One developed Awakening Valley test settlement, not a permanent capital site, name, tribal lore or campaign map addition. The ordinary project never loads these two tool scripts.

## What's in the city
A fixed plan of 28 genuine constructed gameplay buildings is shared by the 30-, 45- and 60-resident runs: one campfire, one designated chief-house hut and 14 other sleeping huts (60 nominal beds), two storage depots, one food lodge, three crop fields, one barracks, one healing shack, gear rack, weapon bench, crafting pit and sacred totem. The actual source has no separate Chief Residence or Tavern building type. The central hearth/social area and designated sleeping hut are explicit functional/visual proxies, not claims of implemented tavern service or chief-only residence. Ten seeded NPC gathering-node fixtures (three trees, two stone, two flint, three berry) are the same actual resource-node pipeline, and native resource routines select targets for themselves. The sandbox uses existing terrain/dry-ground and obstruction clearance, local footprint spacing and real terrain heights. Preview-only paths depict the two main connecting axes; they carry no collision, AI road preference or save authority. Rally placement uses the actual combat command system.

Residents are spawned once through the real faction controller. The first 30 count includes the chieftain; no cosmetic extras. Roles include food foragers/farmers/hunters, woodcutters, stoneknappers, craft/build workers, healers, trainees and guards. Every starting resident receives a real housing bed assignment. The initial stock and crafted recipe queue are recorded as debug provisions. Building placement, terrain and roster seed are matched across the population comparisons, no blanket asset switches or balance edits.

## Method and boundaries
- Godot 4.8 actual campaign from seed 3012, dedicated appdata (no writes to player saves), ordinary roster; existing world streamed normally. Suppress external raid arrivals with a long sandbox peace buffer and disable remote faction formation directors for the local workload comparison. Do not interpret this as a war or campaign-difficulty test.
- Day/night qualification uses the real game clock, schedule dispatch and midnight event, but reduces the test-only day duration to 300 seconds (4x clock relative to the 1,200-second default; physical simulation stays at 60Hz). This exercises every band, actual gathered/delivered materials, training/rally and native bed/social routines without claiming normal-day economy or population growth projection. No cargo or production is injected after the initial fixture setup. Carry→SetBundleDown observations are conservative physical delivery samples, not a complete economy ledger.
- Relative local rendered benchmarks: fixed camera, seed, population-independent geometry, 300-frame warm-up, 600 wall-frame samples at 60Hz simulation, JPEG capture **after** timing samples. Timing reports are wall intervals, engine physics/process time and draw calls from the same machine; no absolute FPS main-PC gate.
- Separate rendered day/evening/night view explicitly stages clock bands and allows the actual AI to respond; it is visual evidence, not a recording of every frame of the headless compressed day.
- No permanent game branch edits, default enable, terrain authoring, new game map placement or save schema changes. Further capitals will follow only once this independent branch is published for integration review.

## Reproduction
Run on an imported isolated review worktree with fresh QA APPDATA / CHRIST_FALLOW_QA_APPDATA, never an actual save. Use the same procedural height tiles and Godot 4.8 Forward+ benchmark harness as earlier reviews:
- `--script res://scripts/tools/capital_city_sandbox.gd -- --capital-mode=cycle --population=30 --day-seconds=300 --out-dir=<scratch>` (headless, fixed-fps 60).
- `--script res://scripts/tools/capital_city_sandbox.gd -- --capital-mode=benchmark --population=30|45|60 --out-dir=<scratch>` (Forward+, fixed-fps 60, 960x540).
- `--script res://scripts/tools/capital_city_sandbox.gd -- --capital-mode=preview --population=30 --out-dir=<scratch>` (Forward+, fixed-fps 60, 960x540).
- Initial smoke ran 14/15; one fixture used nonexistent uppercase recipe key SPEAR, corrected to actual `spears`. This was a test setup issue, not a gameplay regression. The failed smoke remains archived.

## Final results and verdict
**CONDITIONAL GO** as a functional sandbox and visual starting point; not a production capital design or the main-PC frame budget.

| Case | All checks | Median wall ms | p95 wall ms | Median physics ms | Median draw calls |
|---|---:|---:|---:|---:|---:|
| Compressed full dawn-to-dawn (30 start) | 20/20 | Not timed | Not timed | Not timed | Not timed |
| 30 residents | 15/15 | 18.787 | 21.402 | 12.848 | 1587 |
| 45 residents | 15/15 | 19.383 | 21.551 | 13.087 | 1679 |
| 60 residents | 15/15 | 21.750 | 27.027 | 15.109 | 1761 |
| Day/evening/night render | 13/13 | Not timed | Not timed | Not timed | Not timed |

78/78 final checks (five actual Godot runs, explicit exit 0 and no script/parse errors); initial setup smoke 14/15 retained separately. All three benchmark runs kept exact starting population throughout the sample, same seed and 28 building positions/type list verified identical across all three. 600 wall frame samples per case; view captures separate. Relative to 30, 45 median wall +3.2%, 60 +15.8%; 60 p95 +26.3%, median sampled physics +17.6%, median draw calls +11.0%. The physics/process monitors update periodically, so wall frame intervals are the primary comparison. One 95.5ms worst frame at 30, 25.38ms at 45, 59.69ms at 60; do not read a single max as a monotonic population trend. No comparison with main-PC FPS.

### Actual full-schedule behaviour (headless, 300-second clock, unchanged physical step)
- 30 initial residents and 30 assigned distinct bed slots; 36 residents / 36 assigned beds after the actual midnight/day progression (population increase observed, no assumption about cause). Peak 31 sleeping across the grown roster; at 22:48 on Day 1, 25 of 30 sleeping.
- 20 distinct residents observed gathering, hauling and putting down a native load. Conservative confirmed set-down quantities: food 893.75, wood 270, stone 105, flint 130. Food stock rose from 535 to 1,833.5 after the day's production and midnight consumption; stock includes other game paths and does not equal sampled deliveries. No injected cargo.
- 24 distinct settlement residents observed in leisure/social activities; peak simultaneous 22. 32 global affinity records during cycle (not attributed entirely to player residents); local social activity directly sampled.
- Four non-chief squad warriors reached within 8m of their real rally position; seven residents observed actual training/rank progress. The real crafting queue completed, two craft workers seen. No staged combat/damage. Healing Shack and staff present; no deliberately injured patient in this scenario. Crop harvest across normal 1,200s maturation remains unqualified by the 300s clock.
- Maximum simultaneous shared gather target: four in 30, five in 45 and 60. Maximum stationary-seek count in benchmark rises 4→6→8; maximum no-gather-target count 1→0→1. This does not establish actual stuck navigation: the stationary sample could be steering delay or temporary queue. Recommend wider entrance/through lanes and distributed depot/target sites in larger/region-specific layouts, then test delivery latency and crowd stalls using per-unit route traces.
- Cross-axis preview paths are interrupted where buildings/fixtures intersect them. They show intended connecting directions, not a connected navigation road network. Regional capitals should use explicit lanes between rows rather than a cross through structures. Lighting and all buildings from existing base; no claim of a new dedicated tavern or chief structure.
- 36 seconds of actual footage at 30 fps: three matched resident views plus separately staged day/evening/night live AI. See layout.png for actual placed centres and resource/rally positions. Reproducible results and receipt hashes are in capital_city_sandbox/.

### Main-PC combined candidate reproduction — 31 December
Exact source 34547dccfee39771fe501626e6e3ebf48e7df778, 78/78 across five isolated Godot runs: 30/45/60 residents 15/15 each, compressed dawn-to-dawn cycle 20/20, preview 13/13; all exit 0. Main PC controlled 600-frame median wall intervals 7.087/8.086/10.286ms (about 141/124/97 FPS), p95 9.208/9.594/12.663ms. Native AI work, social and sleep reproduced; not a production-city benchmark or proof of siege defence. Owner approved proof of concept only; more sophisticated capital design, walls/gates, climbable watchtowers and life/defence model pilot are separately specified in [capital defences and life](../design/worldbuilding/CAPITAL_DEFENCES_AND_LIFE.md).
