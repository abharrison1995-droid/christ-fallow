# M1 — Deer saddle custody review

**CONDITIONAL GO for isolated integration review, not blanket activation.** Exact base `777145ec9b65cfe61b10d391d21341c58af94f28` (P4); includes food/hunting/husbandry/raid checkpoint `fe8f0089466874c2a4417e69308c70f87835e3d3`. At qualification origin/overhaul = `00523c156bde232e680bf77183fc5a41e8b3348e`; genuine overhaul-o0 ancestor confirmed. Big Steve's refactor not qualified here.

Opt in with `--deer-saddle-custody-review` plus the prior dependent flags in the recorded commands. Only native non-regional owned DEER, NPC rider; native capture/pen, rider bond/movement, smith orders, equipment depot, and save authority. No new model, damage, timing, balance or default change. One actual `deer_saddles` stock receipt per eligible animal; requires local safe owned pen/depot, two healthy free adult breeders, daily and pen feed reserve, trained healthy adult deer and eligible free rider. Candidate recipe 3 Hide/2 Fiber/2 Wood, paid native bench order and delivery; not final economic balance. Fitted animal cannot be harvested/bred; rider death retains tack for replacement, animal death loses it, only locally returned unbonded tack credits stock once. Existing legacy direct chief mounting and other species unchanged. Actual Animals drawer gives stock, order, refusal, and return controls.

## Qualification (Godot 4.8 Vulkan Forward+, isolated QA saves)
| Run | Passing | Scope |
|---|---:|---|
| m1deer-pilot-07 | 50 | normal roster native capture, training feeds, paid delivery, party conflicts, mount, warm/cold Continue, death, receipt conservation, malformed save |
| m1deer-default-01 | 50 | default roster same scenario |
| m1deer-rollback-01 | 9 | flag off, existing mounted save, re-save exact receipt |
| m1deer-s2-cross-01 | 23 | smith order and interrupted delivery regression |
| m1deer-p4-cross-01 | 54 | native party/gear/return regression |
| m1deer-k1j-cross-01 | 197 | opening/physical combat regression |
| m1deer-extra-gates-01 | 17 | wrong saddle, juvenile, injury/rations/rank, distance, real hostile, native paid breeding, exact recipe cancellation |
| m1deer-capture-01 | 7 | actual mounted snapshot, native movement, four close camera angles |
| **Total** | **407** | 400 functional + 7 capture checks; all final exits 0 and empty stderr |

Fixture caveats: test supplies two reserve adults, completes rider drill intentionally, and uses an isolated earlier native save for additional gates. Actual tame, training feed, breeding birth, smith material debit/cancel/delivery, local assignment, movement, return, and death paths use native functionality. Negative conditions use controlled fixtures. Previous failed attempts: wrong spatial index for wildlife fixture; party test did not await physical return; Follow alone did not request mounting; obsolete C binding; UI header metadata errors (fixed); malformed string receipt type check (fixed). All final selected runs clean. Native capture shows mounted rider and visible saddle in existing pen; debug/selection icons remain visible and capture is not a clean cinematic or exhaustive geometry clearance test.

Held: fully simulated rider training and full campaign progression, sale/animal trade, exact saddle fit across terrain and gear sets, obstructed route recovery, direct chief path, other regional/mount families, manual controls/accessibility/main-PC performance and post-refactor compatibility. No claim of live game integration. Revert by not enabling the flag; flag-off retains existing fitted receipt without minting stock. Big Steve qualifies independently.

## Test receipt hashes (SHA-256)
- m1deer-pilot-07 console: 390b65e895b3d85f49663fab354c501b50e5c909cd2179ee7b997ba4a5178720
- m1deer-default-01 console: 6f3284bd949ee99c0c9cfa8a3573728c5f9a095e67175268624721769792beba
- m1deer-rollback-01 console: 9d118264f92fb969c02e83d06e98750982b75167c2587d45222a5e0a491bf637
- m1deer-s2-cross-01 console: 370a13b74bfbb8f1090edd552a8ae64c6694601de512202fa50a342f7cb490cf
- m1deer-p4-cross-01 console: 7910ceb28ec472bdcbb856ba9d5c3f0c14a2e241cfe625775013835bfbc68d94
- m1deer-k1j-cross-01 console: 7140e02fb5083a3d2e18ee09547df180dae189641a4f7c69012139c8e20d2b46
- m1deer-extra-gates-01 console: 659eecd38453b31019cbfb936e2317c9d276d55ef7a01da69f3b304aaf4435b9
- m1deer-capture-01 console: bfd06327ae83b7240fedd298644e46ffef9f326f5865cff6b6c04170b331bc56
- Native silent capture MP4: 5fbae7b74681b90d4ee1908b3f113ab5528861d254d40fc52e010b3f6db65075
