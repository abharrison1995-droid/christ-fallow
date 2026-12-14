# Asset briefs · 14 Dec 2026

These are requests to the asset agent, following the [owner decisions of 14 Dec](../reviews/OWNER_DECISIONS_14_DEC.md). Deliver each one as a hashed pack outside the checkout, as before. Don't edit `.gd` or `.tscn` files in the game. Build against `overhaul` at `879053c` or later.

## A2r · EmberChief and Brine on budget

**Owner decision:** the look is approved. Before any rollout, both bodies must fit the lineage body budget, and their skin must match the Creator and Fen-Tidal swatches. Job 15b's Jump, DoubleJump and DodgeRoll stay, so don't deliver locomotion clips.

**What the game does with them:** `CragBornTrial._apply_pilot_mesh()` keeps the live rig, clips, gear and uniform, and swaps only the mesh of the `TribesmanMesh` node. It refuses a donor mesh whose skin bind count differs from the live rig.

| | Delivered | Budget | Today's body |
|---|---:|---:|---:|
| EmberChief (Crag-Born Broad) | 4,442 | **≤ 2,200** | `crag_born_broad.glb` 1,894 |
| Brine (Fen-Tidal Twin Knots) | 5,052 | **≤ 2,200** | `fen_tidal_twin_knots.glb` 1,906 |

The counts are whole-file triangles, as in the [budget table](../../tools/assets/README.md#triangle-budgets).

**Keep:**
- The 17-joint rig, the `TribesmanMesh` node name, a 17-bind skin and today's bone names and rest pose.
- The face's readability: eyes, brows, beard and Brine's fin crest. Spend the cut on the torso, limbs and the back of the head first. Face paint lands on the face's skin triangles between 1.58 m and 1.84 m, facing forward, so keep enough of them.

**Skin and hair materials:** the Creator's tones scale the base skin colour's HSV, so the base must match the lineage body exactly. Use these names and linear base colours:

| Body | Material | Linear base colour (sRGB) | Today's pilot |
|---|---|---|---|
| EmberChief | `Mat_Skin` | 0.52, 0.28, 0.15 (`#bf906c`) | 0.593, 0.249, 0.123: redder |
| EmberChief | `Mat_SkinShade` | 0.41, 0.21, 0.11 (`#ac7e5d`) | 0.408, 0.126, 0.07 |
| EmberChief | `Mat_Hair` | 0.09, 0.052, 0.036 (`#554035`) | 0.101, 0.04, 0.04 |
| Brine | `Mat_FenSkin` | 0.19, 0.34, 0.27 (`#799e8e`) | `Mat_Skin` 0.169, 0.408, 0.377: teal |
| Brine | `Mat_FenSkinShade` | 0.14, 0.25, 0.2 (`#69897c`) | `Mat_SkinShade` 0.093, 0.264, 0.26 |
| Brine | `Mat_FinSkin` (fins and crest) | 0.18, 0.45, 0.33 (`#76b39b`) | none |
| Brine | `Mat_KelpHair`, `Mat_DeepKelpHair` | 0.033, 0.13, 0.084 · 0.049, 0.19, 0.12 | `Mat_Hair`, `Mat_HairLight`: blue |

Brine's skin names must start with `Mat_` and end in `Skin` or `SkinShade` so that the tone and face paint find them. Fins stay `Mat_FinSkin`, which the tone skips.

**Evidence to include:**
- Triangle counts.
- Material names and colours read back from the exported files.
- Front, side and face renders beside today's bodies at the same scale, with an adult tribesman.

The game side reruns `verify_ember_brine` and the Creator look checks.

## A5r · Glassfin on the apex budget

**Owner decision:** Glassfin becomes its own species, a territorial creature at home in Siltfen Marsh. It appears on the Job 30 route only behind a QA flag, for the frame-time benchmark. The mesh must come down to the apex allowance.

| | Delivered | Budget | Comparison |
|---|---:|---:|---|
| Glassfin | 4,708 | **≤ 3,000** whole file, helpers included | Mossplate Stegosaurus 1,352 |

**Keep:**
- The size: about 7 m nose to tail. The owner didn't ask to change it.
- The silhouette: the violet hide and teal crystal plates.
- The eight clip names: Idle, Walk, Run, Threat, TailSweep, Stomp, Hit and Death.
- The bone names that the hurt and contact boxes follow: Root, Body, Head, Neck, Tail0, Tail2, Tail4, Tail5, LowerFore.L/.R, LowerHind.L/.R and FootFore.L/.R.

**Plates:** these are the most expensive part. Merge plate facets before thinning the legs or the head, because the hurt volumes and Stomp contact depend on them.

**Re-measure and report:**
- The TailSweep and Stomp contact windows (today 0.692–1.004 s and 0.733–0.804 s).
- The box margins.

Rebuild `Pilot/proxies/BodyAndHurt.tscn` if the boxes shift. Keep each hit-zone marker at 32 vertices or fewer.

**Evidence to include:** checksums, the triangle count, the contact windows, and renders beside the Mossplate Stegosaurus and an adult tribesman at true scale.
