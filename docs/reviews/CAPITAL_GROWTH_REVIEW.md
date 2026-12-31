# Regional capital growth review

Base: `422d0a236870d8e0ed86d6325d58261ffefd1d6a`. Isolated branch `little-steve/capital-growth`. CONDITIONAL GO for opt-in review only.

Eight regional candidates passed 392/392 executed checks; three cold Continue probes passed 30/30. All eight started with 30 people. Each recorded both nights at 25/25 eligible civilians, exact original household claims, and valid current claims. New residents were zero in these selected runs; prior longer failed shoreline took births and proved the need to compare original residents separately. The 45-person plus nine-space figure is a tested capacity target, not an actual long-duration population run.

| Region | Run | Homes | Usable beds | Vacant homes | Reserve plots | Civic props | Checks |
|---|---|---:|---:|---:|---:|---:|---:|
| Awakening Valley | capitalgrowth_final_home_05 | 18 | 64 | 4 | 3 | 3/4 | 49/49 |
| Sunbough Forest | capitalgrowth_final_forest_04 | 18 | 56 | 5 | 3 | 4/4 | 49/49 |
| Reedwater Shore | capitalgrowth_final_shore_05 | 21 | 59 | 8 | 3 | 3/4 | 49/49 |
| Earthroot Highlands | capitalgrowth_final_ridge_04 | 18 | 59 | 5 | 3 | 3/4 | 49/49 |
| Embercrest Badlands | capitalgrowth_final_badlands_06 | 18 | 57 | 5 | 3 | 3/4 | 49/49 |
| Splitstone Canyon | capitalgrowth_final_canyon_04 | 18 | 63 | 5 | 3 | 2/4 | 49/49 |
| Crown Peaks | capitalgrowth_final_peaks_06 | 18 | 62 | 6 | 3 | 4/4 | 49/49 |
| Siltfen Marsh | capitalgrowth_final_marsh_04 | 18 | 63 | 4 | 3 | 3/4 | 49/49 |

Props omitted because a safe verge did not exist:
- Awakening Valley: feast_bench
- Sunbough Forest: none
- Reedwater Shore: fish_drying_rack
- Earthroot Highlands: fuel_bay
- Embercrest Badlands: feast_bench
- Splitstone Canyon: coil_bench, water_sling
- Crown Peaks: none
- Siltfen Marsh: rush_loom

## Persistence
Home, Reedwater and Sunbough each loaded through the actual title Continue; all 30 resident identities, coordinates and bed indices matched their serialized save, capacity and vacancy preserved, third night 25/25. V1 had 9/10 in each due to exact-ID verifier discrepancy; v2 normalized the numeric identifiers and yielded 10/10, zero mismatches. No personal saves used.

## Reproducibility and limits
- Native QA scene uses scripts/tools/regional_capital_preview.gd with --region, --camera-variant, --fortify=1, --defence-tier, --defence-anchor, --household-homes, --household-night-probe=1, --capital-civic-polish=1, --capital-civic-landmarks=1. Shore uses --shore-household-fit; Badlands uses --badlands-household-fit. The exact region commands and receipts accompany the report; 04/05/06 source was dirty against the same base, with later region-local changes only. Main-PC requalification on immutable branch required.
- The three title cold Continue routes use scripts/tools/verify_regional_household_continue.gd, --household-homes, --source-save and --expected. Read the fixture details in evidence, not any real campaign save.
- Earlier shore wall-fringe, Badlands berry terrace and safe prop placement attempts remained genuine failures. Corrected native preview layout and requalified. Original assets, IDs, combat, economy and default world behavior remain untouched. No blanket campaign activation, no permanent lore or map placement; no new building-function claims. Outdoor rest slots rather than enterable homes; full raids/operable doors and prolonged growth/manually controlled play remain future work.
- Capital distinction: multi-district hub, regional civic spaces, defensive ring and reserve housing. Future towns smaller regional service centres, basic settlements chieftain/hearth/bed/gathering and organic growth. No implementation of those tiers in live campaign yet.
- Evidence: docs/reviews/capital_growth_evidence/manifest.json plus eleven native JSON receipts. The previously tested guard/civic systems remain inherited; no new guard combat features were added.
