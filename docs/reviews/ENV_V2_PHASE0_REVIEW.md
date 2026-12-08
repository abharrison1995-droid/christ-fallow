# Environment V2: Phase 0 review

**8 December 2026.** Phase 0 of the [environment overhaul](../design/ENVIRONMENT_ASSET_OVERHAUL.md) builds three pilots and the tooling. It is ready for the owner's review. The candidate GLBs are staged in the gitignored `tmp/env_v2_staging/` and are **not installed**: `assets/models/environment/` is unchanged and nothing is committed.

## What to review

The comparison sheet is `tmp/env_v2_review/phase0_sheet.png`. Each row shows the shipped model on the left, the candidate on the right and a 1.8 m figure between them.

| Pilot | Class | What changed |
| --- | --- | --- |
| `landmark_ochre_wall` | C, set piece | The old wall stacks rounded boulders around a plain board. The new one is a banded sandstone bluff with a dressed painting face under an overhanging ledge, framed by slate buttresses. The face carries three negative hand stencils (pigment sprayed around a hand, which leaves bare rock), two red deer and a fawn, a sun ring and a soot tally. At its foot sit a grinding slab with ochre cakes and a hand stone, and a soot-blackened lamp hearth. |
| `flora_valley_oak` | A, mass tree | A stout bole with root buttresses and a snapped branch stub showing pale heartwood. It forks low into four limbs under a broad, two-tier canopy. Each leaf clump now has its own orientation, so neighbouring clumps don't repeat one facet pattern. |
| `rock_peaks_frost_chert` | A, mass rock | A banded chert block split by frost. Two sharp halves lean apart, each a dark bed under a pale rind, with frosted cleaved tops. Ice is wedged in the crack, a spalled flake leans on the front and shards lie around it, with a wind-packed snow wedge in the lee. |

## Numbers

| Asset | Triangles, old → new | Budget | Draw surfaces | KB, old → new | Placements | Instances × triangles |
| --- | --- | --- | --- | --- | ---: | ---: |
| `landmark_ochre_wall` | 392 → 1,096 | 1,300 | 3 → 5 | 44 → 93 | 1 | — |
| `flora_valley_oak` | 176 → 370 | 600 | 4 → 4 | 19 → 33 | 4,754 | +922,276 |
| `rock_peaks_frost_chert` | 358 → 290 | 400 | 3 → 3 | 34 → 24 | 3,329 | −226,372 |
| **Total** | | | | **97 → 150 (+53)** | | **+695,904 (+1.7% of 41.5 M)** |

All three pass `check_env_budget.py --strict`: each is within its class budget, carries `COLOR_0` vertex AO and embeds no textures. Every material keeps its shipped name and linear colour, so regional tint and frost apply as before. The wall keeps its four materials and adds `Mat_Charred` for soot. That is allowed for set pieces, which are drawn once (see the new draw-surface rule in the plan).

**Two numbers break the plan's guards:**

- **Instances × triangles.** The guard says a phase may not raise the instances × triangles total. Phase 0 raises it by about 0.7 million, all from the oak: 4,754 placements × 194 extra triangles. The chert gives a third of it back. An oak that kept the total flat would need about 220 triangles, and the trunk and canopy would lose most of what the sheet shows. The plan's own targets later reclaim far more: Phase 5 alone brings marsh hummocks (948 × 4,167), wind turf (860 × 4,076) and reed fans (720 × 4,037) down to 200, which removes about 7.9 million. **Recommendation:** measure the guard cumulatively over Phases 0–5, and require each benchmark phase (3–5) to stay within 0.5 ms GPU of the pre-overhaul baseline.
- **Folder size.** The three files grow by 53 KB. That comes from the vertex-AO colour channel and flat-shaded corners, which every V2 asset carries. Phase 3–5 files will shrink where their triangle counts fall. A 53 KB rise against the 200 MB cap is noise, but the plan's rule says a phase should not grow the folder.

## Fit and contracts

The game's own loader (`WorldMeshBuilder.build_environment_mesh`) and the dressing path (`RegionalDressing._mesh_parts`, with a tint and frost applied) were checked in a throwaway worktree holding the candidate files. The probe `tmp/claude_env_v2_probe.gd` passed all 28 checks:

- Each dressing model is one mesh node named after its asset, with the same surface count and vertex AO. Every material uses vertex colour as albedo, and the dressing builds one tinted part.
- The oak is 3.56 × 4.76 × 2.86 m (old 3.60 × 4.71 × 3.03) and stands on the ground. The bole is 0.2–0.31 m in radius, inside the 0.38 m solid trunk radius. The root buttresses flare to about 0.55 m, so the Chieftain can brush their tips. The old model's root stubs reached about as far.
- The chert is 2.42 × 1.48 × 1.55 m (old 2.24 × 1.25 × 1.35), about 15% larger. It isn't a solid block, so collision is unaffected. If the owner prefers, it can be scaled back to the old size at no cost.
- The Ochre Wall keeps `Stage_Main`, `Interact` at (0, 0.95, 1.65) and one convex collider spanning (−2, 0, −1.2) to (2, 3.8, 1.2). It draws one mesh and never the collider. Its visual is 6.3 m wide; the old one was 6.0. As before, the slate buttresses stand outside the 4 m collider. Phase 1 can add a `Collider_2` for them if the owner wants them solid.

`verify_glb_assets` passed 673 checks in the same worktree. The probe ran in 5.7 s and the gate in 9.8 s. The worktree's first run took 230 s, almost all of it shader compilation.

The worktree logged one `USER ERROR: Condition "f.is_null()"` line. It comes from `shader_rd.cpp` `_save_to_cache`: the engine failed to write the copied shader cache. It isn't asset-related, and runs in the main checkout don't show it.

## Tooling added

- `tools/assets/prehistoric_env_v2.py` builds on `prehistoric_arch_v2` and adds these primitives:
  - `faceted_chunk`, with `jag` and `top_tilt` for split stone.
  - `strata_stack`.
  - `flared_trunk`.
  - `leaf_clump`, with a random spin per clump.
  - `grass_fan`.
  - `flat_panel`, a dressed rock face.
  - `decal`, a closed near-flat paint mark of 2n − 2 triangles.
  - Marker empties and `-convcolonly` collider boxes.
- `tools/assets/generate_environment_v2.py` holds the three builders. It writes to `tmp/env_v2_staging/` by default; `--install` writes into `assets/`, and slugs filter which assets are built.
- `tools/assets/check_env_budget.py` reads the glTF JSON only. Its class budgets are per visible `State_*` or `Stage_*` node. It also reads `--baseline` and `--instances` from a `review.json`, and `--strict` turns warnings into failures.
- `tools/assets/render_compare_sheet.py` renders old and new side by side in Blender Cycles. It adds a scale figure, triangle and surface labels, multiplies vertex AO into the colour, hides colliders, and stitches the rows into one PNG.

Run on the shipped folder, the checker lists the 14 files over their class budgets today. Phases 3–6 work through them.

## Decisions for the owner

1. Approve the look of the three pilots, or name changes.
2. Approve measuring the instances × triangles guard over Phases 0–5 together rather than per phase.
3. Keep the chert's slightly larger size, or scale it back.

Once the look is approved, the pilots go into `assets/` with `--install`, and Phase 1 (landmarks and caches) starts in the same style.
