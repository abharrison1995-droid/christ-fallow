# F26 / F37 ration and presentation audit

Source pinned to 2024fe09a0e4a7d8f23320f493f5a8fd9c26644d via git show/grep. Findings read from findings.csv. Static inspection only. Paths below are under scripts/.

## F26 — distinguish estimates

- core/game_state.gd:1268–79 get_daily_food_cost gathers live, simplified and unfinished travelling members belonging to the home faction, then calls ColonyUpkeep.campaign_food_required with trained mounts. core/colony_upkeep.gd:19–51 defines role rates, hearth perk, player militia and harvest festival reduction, and mount rations including recorded mounts. This is a forecast.
- Actual midnight charge_day (core/colony_upkeep.gd:54–94, called by core/game_state.gd:1095) collects live, simulated and travelling members; clamps payment to available Food, applies the same fed/shortage boolean to live and simulated members. _charge_mounts :96–115 separately sorts and charges each mount, increments missed_rations on failure, resets only below the limit on payment. Captive upkeep is separate (:93). human_unit.gd under entities :1131–39 applies hungry days, morale and HP effects on shortage.
- Pen _feed_and_breed (entities/building_entity.gd:1099–1148, called on pen interval :820–831) checks actual herd/pen/rider, skips fitted trained mounts already fed, charges feed and separate breeding costs. core/deer_saddle_review.gd:81–83 reserve adds all pen animals plus a breeding buffer to the daily estimate, which already includes trained mounts. tools/town_growth_policy.gd:22–31 is an isolated fixture using food_required on live units plus 2, not the full campaign forecast.
- Show native daily estimate, additional pen feed estimate and optional reserve separately, with assumptions and unknowns. Do not claim an exact total for all future charges or silently change spending. If a per-pen forecast cannot determine eligible animals or timing, label it estimated. Preserve actual paid/shortage feedback from the native debit.

## F37 — visuals and credited stock

- tools/food_stock_review.gd:6–18 snapshot uses faction resources.food and get_daily_food_cost only for one active site per owner, else invalid. :41–52 sync hides invalid/disabled/damaged props and maps stock bands to 0/1/3/6 bundles. entities/building_entity.gd:809–810 syncs periodically. This is faction stock presentation, not proof of a local transfer or meal. Shared ownership remains unknown.
- entities/unit_ai_routines.gd:53–63 dusk routine marks once per day near home camp and adjusts hunger, health and morale; :197–201 handles outpost dusk. No Food debit occurs there. core/colony_simulation.gd:611–617 similarly marks and heals simulated members. A meal animation is not proof of a paid ration.
- systems/liberated_camp.gd:150–158,217–255 gates the optional supper on completed rebuild and dusk and moves visual residents to eat/talk poses. No resource credit or debit there. tools/settlement_corruption_art.gd:3–39 is reversible presentation. Actual porter delivery is entities/unit_ai_routines.gd:159–176: add_resource only on arrival, then clear cargo. Keep atmosphere independent of food availability.
- Smallest UI is read-only labels for credited owner Food, estimated daily demand, optional buffer and cargo still in transit where observable. Never count cargo as stock or imply individual meals from poses. Suppress site-specific claims when ownership is ambiguous. Refresh after native deposit, dusk/midnight and load, clear stale display on ownership change.

## Proposed tests

| Case | Check |
|---|---|
| Empty / in transit | Empty credited Food stays empty while a real carrier holds cargo. No stock bundle or paid-meal claim. |
| Deposit | On native arrival stock changes once and cargo clears; refresh visual band. Repeated sync does not change stock. |
| Dusk / midnight | Dusk pose alone changes no Food. Compare native before/after debit, paid and required, hungry_days and mount misses at midnight. Test shortage, mixed fitted/unfitted herd, travelling members, festival and optional buffer. |
| Continue | Save mid-cargo and after deposit separately; cold load and check ownership, cargo, credited Food and no double delivery or meal. Repeat with second owner/shared site and stale props. |

## F27 / F28 journey fixture limits

- scripts/tools/verify_earthroot_network_continue.gd:16–19,73–74 requires isolated generated source and --earthroot-settlement-network; --network-growth 1 and --network-postgrowth-sleep 1 select growth and ordinary-night checks. :226–272 records actual assigned-bed arrivals and missing units, with accelerated clock setup. It excludes leaders, wounded and warriors; it does not prove every home–work–store–home leg.
- scripts/tools/verify_overhaul_terrain.gd:126–129,378–430 offers --journeys and optional --pair=<from>-<to>. _walk_colony_pair drives a capsule RouteWalker over terrain/navigation with time limits; it does not exercise a live resident's job or building collision. --height-dir supplies terrain input. Use native live trips after each rotated footprint change, including side/rear, dusk and cold Continue; reject blocked placement without debit. A clear preview alone is insufficient.

No engine runs or new receipts. Source establishes behavior and available test hooks, not runtime pass results.