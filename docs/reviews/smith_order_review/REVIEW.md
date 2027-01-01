# S2 | Visible paid smith order — isolated review

Base: S1 34bffc75380a2d36160390f2ae0c36189ceb5ac9. Use --smith-order-review together with --physical-inventory-review. No default behavior, original recipes, native pit queue, equipment mechanics, combat or balance changes.

## What works
- One paid recipe at the completed player bench. A real eligible adult Builder/Crafter is reserved by stable ID, collects reserved materials at an actual owned finished depot, walks to the station, performs native WorkCraft and physically carries one completed result to an actual owned depot. Stock is credited only on delivery.
- Commissioning while an order is active refuses without payment; a solo/unsettled opening retains manual native craft. Cancellation before material pickup refunds once. No new order in the native already-paid pit queue.
- Role interruption while a finished item is in transit leaves the same physical bundle; eligible replacement retrieves and delivers it. Same order identity and paid result survive actual title Continue. Malformed receipts are rejected.
- Live bench status, disabled pending action, keyboard focus and commission button. Temporary low work surface near the bench aligns with native kneeling animation substantially better than working in empty space; wrapped cargo follows native pose. Does not change the table mesh, collision or animation geometry.

## Actual native Windows Godot 4.8 Forward+ verification
- smithorderreview04: 23/23 (exit 0, blank stderr), real route, reservation, cancellation, actual output carrying, role change, recovery and terminal cleanup.
- smithordercontinue02: 13/13 (exit 0, blank stderr), fresh isolated title Continue with genuine held output, exact ID/provenance/no duplicate credit and actual physical delivery.
- smithorderui02: 17/17 (exit 0, blank stderr), native E and keyboard UI including commission, duplicate disabled, screenshots at 1280×720, work surface present, actual rendered cargo and cleanup.
- smithorderlegacy01: 104/104 unflagged opening tutorial (exit 0, blank stderr), native manual first bench unchanged. This ran before the final opt-in-only work-surface visual addition; the added visual is gated by the same flag.
- Total 157/157 selected final-stage checks. Earlier real smithorderreview01 failed because workers stopped 2.52m from station, just outside 2.4m gate. Revised station reach 2.75m; subsequent genuine routing passed. Reported route failure is retained in the handoff, not hidden.
- QA seeded a small settlement/workers and ran the native AI, not a full real campaign. No exact hand/prop contact timing claim. Current work surface is a temporary visual review asset; genuine tool-specific hand fit and higher-poly roster need later integration checks. The screenshot uses the native default roster.

## Handoff
Conditional GO for opt-in one-order review, not blanket activation. Remaining: actual wound/death interruption, repeated orders at multiple stations, destroyed bench/input recovery and manual refund after physical pickup, cross-site jurisdiction, rate balancing, final hand-tool/bench fitting. Preserve all existing campaign authority. On a combined integration branch re-run matching suites after Big Steve's refactor. Next: S3 one worker tool instance with wear counted only at successful work completion, repair and replacement delivered through physical smith workflow.
