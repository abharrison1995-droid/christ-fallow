# Earthroot six reversible settlement appearances
**CONDITIONAL GO for art; NO-GO for default gameplay activation.** Base `416fcaf764f2096caa5e1a0029bc7cc993d16cbf` (published EN4), branch `little-steve/earthroot-corruption-review`. Godot 4.8 Windows Forward+ Vulkan, native generated EN1 Earthroot fixture. No live checkout, personal saves, gameplay balance, combat or overhaul changes.

## Art contract
Three existing layouts (capital, minor town, tribal camp), each with healthy, tainted, possessed and visually restored presentation. Taint uses subdued dusty grey-green, a single pale bound hide; possession uses muted dark plum/charcoal, tattered edges/crossed binding. Same building assets, textures, transforms, collision, owner and inhabitants. Standards are removable render-only geometry on hearths, selected houses, gate/tower/totem. Each standard is under 200 triangles, no new colliders; no replacement GLBs. Two cycles per site at noon/dusk, actual camera overview and gameplay-close. The initial motif was too small; larger shaped hide improved legibility. A narrow edge-on viewing angle can still conceal a banner; roof/material cues remain. Material copies are scoped local; reuse by original material identity, no shared original mutation. On restore, remove exact nodes and restore exact previous override refs, clear cache. Final per-stage capital 1367 surface overrides/764 unique copies/7 ornaments, town 450/348/4, tribal 200/166/3; no claim of runtime performance qualification across 8 regions. Native building stage rebuild/stream-in must be wired to refresh the adapter in future.

## Actual source authority
Ordinary `settlement_registry.gd` tracks ACTIVE/ABANDONED only; shrine `infestation.gd` tracks shrine IDs, not settlement possession; authored `first_liberation.gd` is a single encounter with reported/scouted/free stage, stable survivor lanes, guarded reward, rebuilt neutral site. No generic site taint/possession field on this pinned base. Do not infer state from ownership, pressure zero, ruins or resource shortage. Review adapter accepts the explicit presentation selector only and does not create alternate save, combat, clearing, or conquest logic. Generic state transitions are preview tests, not independently qualified live conquests. Big Steve must connect the adapter to a genuine per-settlement authoritative state and reapply on stream-in/cold Continue; explicit NONE restores palette. Native authored first-camp regression proves existing real native victory/recovery authority separately, not that authored camp uses this adapter.

## Verification
| Case | Result | Evidence |
| --- | ---: | --- |
| 01tribe | 24/24 | Initial actual native tribe at both times; exact restoration; visual critique small marker. |
| 02tribe | 24/24 | Refined irregular hide cloth and matched close photos. |
| 03all | 62/62 | All six visuals; two cycles; same collision, materials, identities and adjacent isolation. |
| 04native | 184/184 | Existing authored first-liberation verifier, actual native victory path with staged enemy damage (not unassisted play), cold Continue, 3 stable survivors, exact once victory 4 Food faction 0, rebuilt campfire/store/lodge, no duplicate reward. |
| 05final | 74/74 | Optimized source material identity cache and reverse binding; exact restoration and adjacent isolation; 48 final native renders. |
| 06cold | exit 1 | Verifier-only inference parse errors (exact/positions booleans), retained. |
| 07cold | 16/16 | Fresh true title Continue from 05final restored saved campaign; exact three settlement owners/site IDs, unit IDs/names/lineages/appearance seeds/outfits/bed position, constructed type/position; no saved review ornament. |

Final art 74/74; restored cold 16/16; existing native first-camp 184/184, all exit 0, no stderr. Earlier genuine failure preserved. Cold normal visuals do not prove persisted generic corruption: no general gameplay state exists. Real source approval needed before all-tier conquest and first-supper mechanics; no synthetic positive result. No campaign save files in branch.

## Reproduce
Use shared `tools/run-case.ps1`, script `res://scripts/tools/verify_earthroot_corruption_review.gd`, flags `--earthroot-settlement-network --earthroot-corruption-review --source-save=<isolated generated EN1 save>`; add `--tribal-only` for initial pilot. Fresh true Continue uses `verify_earthroot_corruption_cold.gd` and generated actual 05final save from prior run (fixture path validated). Native `verify_first_liberation.gd --capture-review` runs separately; replay staged damage as in original verifier, no changes to it. Use exact branch, unique runner case IDs, shared GPU lock. See PDF and raw logs/screenshots. Raw manifest SHA-256 of exact staged bytes.
