# R1 - Held raid route recovery (F02)

Base 88fa967c6666eacbdb8736295272da7c67bcccd3. Runtime c95589cc8b13d06c02e85e5fefa57bf31fc679f4. Final test-only 815a4e8800ae0331e67d87f72055c6386083421d.

CONDITIONAL GO for opt-in two-camp expedition route retry. --whole-day-raid-route-review. Existing marked expedition only; no changes to damage, loot receipt, delivery, diplomacy policies, or global activation. Every five simulation seconds or after nav revision, one native route reproof. Pending path is never duplicated. Native truce can withdraw the held expedition. Cold restore reconstructs transient backoff from existing save state.

## Validation

161/161 selected native Godot checks: 48 blockage/reopen, 48 blocked-truce, 43 flag off, 22 cold Continue. Actual crew [217,218,219] departed, native route obstruction returned failed reply, no movement during backoff, single retry before the revision, proved original route after opening; same crew returned once after truce. Off kept held group, saved original identity; cold ON re-proved and returned once. No phantom resource credits. Real navigation footprint was registered, not a rendered physical wall; explicit reproof requested after departure. Prior runtime and flag-off remain unchanged.

Earlier 35/36 initial fixture failed: wrong obstacle type and sampled revision after registration. Corrected verifier. Cold03 20/22 initially used stale empty event array: native log already demonstrated retry and return, corrected test-only live event read, cold04 22/22. Both failures preserved. No claim of visual route status, loaded inbound cargo, multiple group stress, or actual blocked collision enclosure; hold these for additional testing. No conquest or treaty changes.

## Receipts
- dayreview-r1route-on02: console SHA-256 603183313BD412290AA317588FBB6B3B4C2F46B886A3FB5FED206446B304FAC0; command SHA-256 3F527AD9D6F450AF75F2766820CB8C680244A4C902D92BD9C181E7D99B392AEC
- dayreview-r1route-truce03: console SHA-256 F3FA5790A0BE70AF3C447CCAD9890DD706357D354DA83A43061E54304239BAC7; command SHA-256 49F2B1D21057F93B1866BF0C1B240DE7E61A384FFDA3CAB29F9A37FFB6DC43C9
- earthrootraidcamps_dayreview-r1route-off03: console SHA-256 DB66CDA563D48B1396C55D31CBB9EFBD21CBFB35A66741033F98A63FEC7BF644; command SHA-256 F39EB14ABDE8914CB217C9E070150E4B9C6251A7CC27368AC43F23BC2328DB6F
- dayreview-r1route-cold04: console SHA-256 A4C7CD7A1ACF6D82D43E9B6E9974F4B17CF8813A9D933B61137A6AA7DD8EFB25; command SHA-256 B15B5753759B1C5A05B0B062BA9A45D606BF4B3E6A78BE6E693AB96B011C9195
