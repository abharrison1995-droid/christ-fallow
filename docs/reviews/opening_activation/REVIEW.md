# Opening activation A1–A2 — Big Steve
30 December 2026. Isolated candidate. No live branch, production build, save,
identity, dialogue, title, combat stat or asset source changes.

## What the candidate actually loads
- Opening Cave Lion `waking_whelp`: reviewed
  `assets/models/wildlife/review30/hollow_jaw_cave_lion.scn`
  SHA-256 ca2f87b4b9c88f771e9ce67b2c2db8bcd79c11ca4517d9fc57588d432958767f.
- Two Gallery Hyenas `waking_gallery_a/b`: reviewed
  `assets/models/wildlife/review30/hollow_jaw_cave_hyena.scn`
  SHA-256 57672a55e308b8fbb79ed3ed6380bd38f8c013f874059120c1ef75ad2d580951.
- Existing exact actor IDs, 98/44/44 HP, .92/.8/.8 scales,
  original 26-bone gameplay rig, six hit zones, Pounce/Snap source clip
  timing, authored strike probe, collision and AI remain. The two
  scenes are restricted to the opening three actors; separate Cave
  Expedition alpha/den actors remain legacy until explicitly qualified.
- 26 approved opening prop families, 74 actual instantiated pieces
  per wake/save restore. Their source-to-reviewed paths are explicitly
  mapped in opening_cavern_dressing.gd; the loader is opening-only.
  All 31 staged props were read-only inspected; manifest SHA-256 matches,
  source and replacement import zero embedded collision shapes and
  transformed mesh bounds match within floating-point round-off.
  Only 26 are used here; five unrelated shrine props are not activated.
  Existing row placements/scale, post collision, lantern/glow logic,
  forage/resource IDs, hide target, captive stakes and gate remain.
- `--legacy-opening-art` uses original assets for matched QA or rollback;
  no flag selects the approved opening replacements.

## Discovered and corrected hidden fit defect
Before enabling the final candidate, actual-rendered independent skinned
triangle centre-ray audit measured 216 samples per animal (six regions,
idle/walk/run/strike, three poses and three side angles). Both legacy
sets had no empty centreline samples. New approved body silhouettes had
60 newly empty lion and 52 hyena samples, entirely hind legs. Both
original full routes had passed: a normal high-level verifier alone
was insufficient.

The imported candidate skeleton/marker animation remains close to the
legacy source, though not exactly identical: max marker centre error
1.55 mm, max basis delta .0021, max strike probe error 1.19 mm across
813 compared poses; the original overly tight .1 mm exploratory diagnostic
flagged that quantisation. Marker dimensions were identical. This does
not amount to collision/pose equivalence to every point on a mesh.
Only the four candidate rear-leg marker centres are recentered using
bone-local medians of 108 vertices each with >55% combined weight to
the corresponding Lower_Hind bone. Exact fitted marker-local origins:
lion L(0.007467,0.076726,0.144956), R(0.006699,0.083274,0.149715);
hyena L(0.007129,0.031883,0.079384), R(0.004882,0.033571,0.079004).
No GLB/SCN modification; marker dimensions, bone, semantic zone, source
attack probe, time, damage, save IDs and legacy fallback unchanged.

Final rendered audit calls actual production fit helper and returns
432/432 nonempty centreline intersections, zero newly empty. An early
headless skin-bake attempt was invalid because the rendering skeleton
was not registered and is excluded. Real live arrow tests stage
stationary actors (disposable campaign, physics disabled to isolate aim),
then launch genuine projectiles at both hind markers from the side.
The normal real route and full opening suite independently exercise
gameplay and save flow. No claim of all off-axis grazes, all attacks,
actual manual playthrough, or performance under a large battle.

## Scope still open
Characters, player arms, weapons, wearables, broader buildings/environment,
non-opening cave wildlife/cave-kin, Ash Horn replacements and their actual
animation wiring remain for the next activation families. No preview
of these is a claim that they are active. The combined opt-in fox/bison
contact pilot remains unchanged. No B2 destructive removal.

## Final receipt and verdict
Final exact-source runs on the main PC, Godot 4.8 Forward+ Vulkan,
disposable application data, owner machine RTX 3060 Ti, 960x540,
fixed 60-Hz simulation: all six exit 0, no FAIL, SCRIPT ERROR,
Parse Error or engine error. Final functional 801/801 plus 432/432
rendered centreline samples:
- fit_route_on: 169/169, actual approved paths for all 3 actors and 26
  prop families/74 instances at wake and save restore, exact hidden markers.
- fit_route_off: 169/169, original paths and unmodified original markers.
- hind_arrows_on/off: 48/48 each; 6 shots each, all leg zone=2,
  HP deduction exactly 0.8 on both, lodged arrows. All 12 results match.
- fit_opening_on: 367/367, actual spear, shield, boss, gate, rescue,
  loot, emergence, and saves across opening route and legacy entry fixtures.
- hind_fit_final: 432/432 newly fitted model centreline samples.
Earlier A1 new/old route 100/100 each, full route 367/367 each. Preliminary
A2 before invisible marker correction: both route 163/163, full capture
436/436. These are historical stage checks, not counted in final exact-source
total. Screenshot review captured in that preliminary A2; only hidden
marker positions were subsequently changed, visible art is unchanged.
No exact matched full-game damage equivalence claim (staged spear test
changes HP by varying amounts in separately seeded campaigns), but the
controlled six rear-leg strike results match exactly and original attack
probe/guard damage unchanged within tests.

**GO for this isolated opening asset family.** Continue other families
in a descendant candidate; do not promote whole game or remove fallbacks.
User's full genuine opening-to-liberation playthrough still pending.
