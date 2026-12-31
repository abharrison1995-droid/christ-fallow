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
