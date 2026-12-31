# Settlement hover card refinement

Base 615f0da6bc780a49c63aae023b6004b30a4cdd31 (first map hover). Separate visual-only review branch little-steve/settlement-map-hover-polish. **GO for isolated visual review; conditional on independent integration.**

Alex accepted the first pass and asked for a little refining. Use the incumbent Iron/Ochre & Bone tokens, existing fonts and native map controls. The Cinzel title and explicit sight/last-observed status are now separated from the chief identity. One outlined metric surface gives population, level and wealth a clear three-column hierarchy. Wealth explicitly means faction raw material units, not currency/site balances. Secondary diplomacy action, passive hover hint and discoverable C key preserve the existing input behaviour. Neutral brass/gold outline and textual state prevent faction red from looking like diplomatic hostility. Existing marker colors remain. Passive hover stays click-through; only pin enables card controls.

## Actual native verification

Final Godot 4.8 Forward+ Vulkan isolated fixtures: normal UI 1600×900 64/64, large UI 1600×900 64/64, large UI at 1280×720 64/64, untouched existing M25 fog verifier 123/123. **315/315 selected assertions, all exit 0.** Includes exact separate level/population/wealth values, layout bounds for every metric, keyboard hint, native hover/click pin/waypoint/armed scout/rally, title Continue, malformed and older v5 records, stale and unscouted disclosure. Actual images at both scale settings and compact resolution were inspected. First visual iteration had all tests green, but the bright faction red border could imply hostility and captions were small; final contrast and type pass retested all four gates. No new fonts or assets.

Only runtime changed file: scripts/ui/world_map_overlay.gd. Dedicated targeted verifier updated to assert actual separated values rather than the old combined label. SettlementIntel, map exploration cache, save schema, economy, map tier/site data, quests and gameplay remain byte-identical to the published map first pass. Controller navigation remains future manual qualification; multiple towns under a faction still need site-scoped intel and economy before exact local population/wealth can be shown.

Comparison board is composed from actual matched large-UI captures: first pass maphover_targeted_large_02; final maphoverpolish_large_02. Full-resolution captures and exact command/console receipts retained. No overhaul merge, default activation or live personal save changes.
