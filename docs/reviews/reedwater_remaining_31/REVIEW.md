# Reedwater remaining routes

Base `dc7e7d518440891c284970eae98b0ef3e506aef8` on
`codex/reedwater-visual-activation-31`. The six earlier Reedwater routes remain
unchanged. Work is limited to the regional visual selector and this review suite.
No assets, gameplay statistics, controllers, save format, dialogue, or audio change.

## Source and runtime checks

`audit_sources.py` verifies the approved original and candidate SHA256 values,
tracked GLBs and import settings, GLB structure, triangle counts, embedded
dependencies, raw clip names, and the regional imported clip contract.
`source_audit.json` records all fourteen sources and master hash references.
The referenced master files are not present in this checkout. Runtime checks
compare the mounted candidate's imported clip names and durations against the
original imported scene. Source motion filtering and instance-local marker
fitting use the existing visual selector. Legacy rollback takes precedence.

## Batch 2

| Route | Disposition | Visible skinned triangles | Source attack |
| --- | --- | ---: | --- |
| baryonyx | Default reviewed GLB | 5,516 | FishStrike, 0.900 s |
| champsosaurus | Default reviewed GLB | 5,250 | Bite, 0.767 s |
| north_american_river_otter | Original retained | 4,310 proposed | Existing Bite fallback, no authored attack |
| painted_turtle | Original retained | 4,036 proposed | Existing Bite fallback, no authored attack |

Paths and exact hashes are in `source_audit.json`. Reviewed files for this
batch are `res://assets/models/review_or8/reedwater/<id>.glb`.

Baryonyx and Champsosaurus passed 380 live checks in the ordinary default
configuration, including idle, walk and stop projectile tests, independent
posed skin rays, impact-time zone, lodged shaft, melee, and chase damage.
Their damage ticks were 100 and 188 in the controlled encounter. The initial
four-route trial had 39 failures, the fitted trial 15, and the last four-route
trial 7. Otter and turtle retained intermittent low-limb arrow damage or
attachment failures despite measured three-pose fitting. Their proposed paths
are absent from both the selector and defaults. Source assets remain intact.
The unmodified legacy four-route visual test had 23 baseline failures, while
its source model selection and combat timing were retained. The legacy
failures are recorded without changing assertions.

All four passed live movement and stop checks, with shallow travel for
Champsosaurus, otter and turtle. Their Swim source clips changed the posed
skeleton in separate previews. Existing movement prefers Walk and blocks deep
water; no new swimming behavior is active. Otter and turtle source attacks
remain procedural fallback behavior.

The same disposable four-species campaign save passed cold Continue under
default and legacy selection, 19 checks each. The route capture also confirmed
the two original fallbacks. See `batch2-receipts.json` for exact case IDs,
exits, pass counts, failure lines and log hashes. Full logs and screenshots
remain in the external `cf-reedwater-activation-evidence-31` directory.

## Batch 3

All four proposed replacements remain held. Their original paths remain selected
under both default and rollback. No candidate selector entries remain.

| Route | Proposed path | Visible skinned triangles | Source attack |
| --- | --- | ---: | --- |
| common_kingfisher | `review_or8/reedwater/common_kingfisher.glb` | 4,626 | Bite fallback |
| common_loon | `review_or8/reedwater/common_loon.glb` | 4,654 | Bite fallback |
| great_crested_grebe | `final_four/shore/great_crested_grebe.glb` | 5,390 | Bite fallback |
| osprey | `final_four/shore/osprey.glb` | 4,830 | Bite fallback |

Paths are relative to `res://assets/models/`. The initial candidate gate
recorded 231 failures across the four routes, including incorrect body or miss
contacts and unaligned visible skin. Seven-pose head and body calibration
could not clear grebe or osprey. Kingfisher and loon cleared head and body
calibration but failed the hind-limb calibration. Their original marker names
also cover wing bones. No replacement was promoted.

All four passed real ground travel and stop checks. The regional controller
does not instantiate Flight, and Takeoff and Dive are not dispatched as live
flight. Separate paused previews showed the source clips changing bones.
No authored attack clip exists for these birds. Controlled chase and damage
still used the existing fallback timing. The independent legacy visual test
recorded 163 baseline failures. Same-save cold Continue passed 19 checks in
each mode, and route capture confirmed the four source paths. Exact receipts
and retained failure details are in `batch3-receipts.json`.

## Batch 4

| Route | Disposition | Visible skinned triangles | Source attack |
| --- | --- | ---: | --- |
| archaeopteryx | Default reviewed GLB | 4,798 | Bite fallback, no authored attack |
| pterodaustro | Original retained | 4,134 proposed | Bite fallback |
| rhamphorhynchus | Original retained | 4,374 proposed | Bite fallback |

All three proposed paths are under `res://assets/models/final_four/shore/`.
Archaeopteryx passed the full fitted pilot and, after one additional measured
forelimb translation, the ordinary default gate. The first default trial had
one impact-time skin failure. The final default trial passed 190 checks.
Pterodaustro and rhamphorhynchus failed seven-pose body and hind-limb fitting.
Their proposed paths are absent from the selector and defaults.

All three passed live ground movement and stop. Glide, Takeoff, Filter and
Skim were examined as separate source poses where present. The regional
controller has no live Flight instance for these routes. Existing chase and
damage timing is retained, with no authored attack clip. Legacy visual checks
recorded 102 baseline failures. Same-save cold Continue passed 15 checks in
each mode. See `batch4-receipts.json` for exact cases and retained trials.

## Batch 5

All three fish retain their original visuals.

| Route | Proposed path under `res://assets/models/final_four/shore/` | Visible skinned triangles | Reason |
| --- | --- | ---: | --- |
| lake_sturgeon | `lake_sturgeon.glb` | 4,486 | Head fit reached 4 of 7 poses |
| northern_pike | `northern_pike.glb` | 3,410 | Head fit reached 7 of 7 poses but failed live impact and three-pose impact calibration |
| knightia | `knightia.glb` | 3,334 | Head fit reached 4 of 7 poses |

Each candidate retained the original Bite fallback with no authored attack.
The initial candidate test recorded 30 failures, and the pike follow-up
recorded one impact failure. The measured impact search did not establish a
three-pose fit. No fish candidate remains in the selector.

All three passed actual shallow-terrain travel, with Swim selected by the
existing locomotion controller, and returned to Idle. The controller still
uses terrain navigation and blocks deep water. Free swimming remains future
gameplay work. Controlled chase and damage timing stayed unchanged.
The legacy visual run recorded 30 baseline failures. Same-save cold Continue
passed 15 checks in both modes. See `batch5-receipts.json` for exact cases.

## Combined regression

Three of the fourteen new routes are active by default. Together with the six
previously qualified routes, Reedwater now has nine active reviewed visuals.
The eleven held routes retain their source models. Explicit legacy selection
restores source visuals for all nine. No live flight or free-swimming mechanism
was added.

The matched Forward+ Vulkan benchmark used 180 frames per sample, 1, 4 and
12 actors for each newly qualified route, plus 40 actors across all 20
Reedwater routes. The mixed default run measured 6.705 ms p50 and 9.047 ms
p95. Legacy measured 6.260 ms p50 and 8.711 ms p95. These single-run wall
times include rendering and can vary with host load. Both runs passed 99
path checks. The compact in-game contact sheet compares the three newly
qualified default models with legacy under matched framing.

The final combined disposable save included all fourteen new routes.
Cold Continue passed 59 checks under default and 59 under legacy against
the same save. The default and legacy contact captures each passed 25 checks.
Exact case IDs, exits, pass counts and log hashes are in
`final-receipts.json`. Full evidence remains outside Git on the data volume.

Remaining risk is geometric alignment of the original contact markers on
the eleven held proposals. The retained sources preserve current behavior.
Airborne and free-swimming behavior remain outside this visual review.
