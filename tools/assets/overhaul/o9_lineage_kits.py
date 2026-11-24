"""Handcrafted PSX Lineage Dressing Kit Builders for O9 Buildings (Wave 7B).

Upgrades the minimal placeholder boxes into distinct, recognizable prehistoric architectural
kits for all 6 playable lineages (Goliath, SwiftKin, Stalker, CragBorn, AshWalker, FenTidal)
tailored to building geometry class while staying strictly <= 360 triangles per stage:
  - Goliath   : Multi-segment curved ivory mammoth tusks, heavy fur doorway mantle, skull fetish, FactionTrim sash
  - SwiftKin  : Tall tapered feather standards, sun-cloth eave awnings, bone chimes, FactionTrim forked pennant
  - Stalker   : Forked stag antler corner racks, layered canopy vines/foliage boughs, bone charms, FactionTrim wrap
  - CragBorn  : Stepped dry-stone angular corner plinths & buttresses, monolith rune lintel cap, FactionTrim stone band
  - AshWalker : Canted obsidian/basalt corner spires, twin glowing volcanic ember braziers, FactionTrim ash banner
  - FenTidal  : Curved whalebone corner ribs, coastal teal reed-board fascia, hanging shell garlands, FactionTrim tide cloth

Strict O0 compliance:
  - Zero `trim|faction|banner` substrings in any non-FactionTrim material/object name
  - Preserves walkable passages (Standing-Stone Gate |x| >= 1.25m, Animal Pen interior)
  - Hugging conical roof saddle on `conical_hut` (1.35x Sleeping Hut) with zero floating top box
"""

from __future__ import annotations

import math
import bpy
from mathutils import Vector

from generate_examples import box_part, stone, timber


def _angled_prop(a: tuple[float, float, float], b: tuple[float, float, float], r: float, mat) -> bpy.types.Object:
    """Crisp 6-sided angular prism segment for curved tusks, horns, ribs & poles."""
    return timber(a, b, r, mat)


def build_handcrafted_dressing(
    lineage: str,
    mn: Vector,
    mx: Vector,
    mats: dict,
    shape: str = "standard",
) -> list[bpy.types.Object]:
    """Return modular mesh parts (120-290 tris) tailored to `shape` and `lineage`."""
    parts: list[bpy.types.Object] = []
    cx, cy = (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5
    w = max(1.5, mx.x - mn.x)
    d = max(1.5, mx.y - mn.y)
    h = max(0.8, mx.z - mn.z)

    # Determine safe corner anchor points & eave heights per building shape
    if shape == "split_gate":
        flanks = [(min(-1.32, mn.x + 0.16), mn.y + 0.18), (max(1.32, mx.x - 0.16), mn.y + 0.18)]
        eave_z = min(mx.z * 0.86, 2.35)
        span_beam = False
    elif shape == "conical_hut":
        flanks = [(mn.x + 0.25, mn.y + 0.28), (mx.x - 0.25, mn.y + 0.28)]
        eave_z = min(h * 0.52, 1.55)
        span_beam = False
    elif shape == "tall_tower":
        flanks = [(mn.x + 0.14, mn.y + 0.14), (mx.x - 0.14, mn.y + 0.14)]
        eave_z = min(mx.z * 0.72, 2.35)
        span_beam = True
    elif shape in ("walkable_pen", "hearth_ring", "weir_dock"):
        flanks = [(mn.x + 0.12, mn.y + 0.12), (mx.x - 0.12, mn.y + 0.12)]
        eave_z = min(max(1.05, h * 0.78), 1.65)
        span_beam = False
    else:
        flanks = [(mn.x + 0.14, mn.y + 0.12), (mx.x - 0.14, mn.y + 0.12)]
        eave_z = min(max(1.05, h * 0.76), 2.15)
        span_beam = (h > 1.25 and shape not in ("totem_post", "wall_line"))

    for ax, ay in flanks:
        sign = -1.0 if ax < cx else 1.0

        if lineage == "goliath":
            # Two-segment curved ivory mammoth tusk curving forward & up
            p0 = (ax, ay, 0.08)
            p1 = (ax + sign * 0.22, ay - 0.34, eave_z * 0.52)
            p2 = (ax + sign * 0.10, ay - 0.22, eave_z * 1.05)
            parts.append(_angled_prop(p0, p1, 0.085, mats["bone"]))
            parts.append(_angled_prop(p1, p2, 0.055, mats["bone"]))
            # Heavy fur mantle wrap / post guard
            parts.append(box_part((ax, ay, 0.28), (0.30, 0.28, 0.48), mats["fur_pelt"]))
            # Carved skull charm
            parts.append(stone((ax + sign * 0.08, ay - 0.20, eave_z * 0.85), (0.20, 0.20, 0.18), mats["bone"], sign))

        elif lineage == "swift_kin":
            # Tapered tall banner mast + 3 fanned upright feathers
            mast_top = eave_z + 0.68
            parts.append(_angled_prop((ax, ay, 0.05), (ax, ay, mast_top), 0.048, mats["oak"]))
            for fi, ang in enumerate((-0.24, 0.0, 0.24)):
                parts.append(box_part(
                    (ax + sign * 0.14, ay - 0.10, mast_top - 0.18 + fi * 0.08),
                    (0.06, 0.28, 0.32),
                    mats["swift_feather"],
                    (ang, sign * 0.15, sign * 0.2),
                ))
            parts.append(box_part((ax, ay, 0.20), (0.24, 0.24, 0.32), mats["Mat_Cover"]))

        elif lineage == "stalker":
            # Timber corner post + forked branching deer antlers
            post_top = eave_z + 0.35
            parts.append(_angled_prop((ax, ay, 0.05), (ax, ay, post_top), 0.055, mats["oak"]))
            parts.append(_angled_prop((ax, ay, post_top * 0.82), (ax + sign * 0.28, ay - 0.22, post_top + 0.34), 0.036, mats["bone"]))
            parts.append(_angled_prop((ax + sign * 0.14, ay - 0.11, post_top + 0.05), (ax + sign * 0.08, ay - 0.30, post_top + 0.32), 0.028, mats["bone"]))
            parts.append(stone((ax + sign * 0.08, ay - 0.08, eave_z * 0.68), (0.36, 0.32, 0.28), mats["stalker_leaf"], sign))

        elif lineage == "crag_born":
            # Stepped dry-stone angular corner buttress cairn (base plinth + battered mid pier + cap stone)
            parts.append(stone((ax, ay, 0.22), (0.54, 0.50, 0.44), mats["slate_dark"], sign * 0.4))
            parts.append(stone((ax, ay + 0.02, 0.62), (0.40, 0.38, 0.42), mats["crag_stone"], -sign * 0.3))
            parts.append(box_part((ax, ay - 0.06, 0.96), (0.30, 0.26, 0.24), mats["crag_stone"]))

        elif lineage == "ash_walker":
            # Canted jagged obsidian crag spire + glowing volcanic ember brazier bowl
            parts.append(_angled_prop((ax, ay, 0.04), (ax + sign * 0.10, ay - 0.08, eave_z + 0.48), 0.11, mats["volc_rock"]))
            parts.append(box_part((ax + sign * 0.16, ay - 0.22, 0.52), (0.28, 0.28, 0.24), mats["volc_rock"]))
            parts.append(stone((ax + sign * 0.16, ay - 0.22, 0.68), (0.20, 0.20, 0.18), mats["ash_ember"], sign))

        else:  # fen_tidal
            # Curved driftwood / whalebone rib arch post + shell & reed shield plate
            parts.append(_angled_prop((ax, ay, 0.05), (ax + sign * 0.14, ay - 0.18, eave_z * 0.62), 0.068, mats["bone"]))
            parts.append(_angled_prop((ax + sign * 0.14, ay - 0.18, eave_z * 0.62), (ax + sign * 0.02, ay - 0.06, eave_z * 1.05), 0.048, mats["bone"]))
            parts.append(box_part((ax, ay - 0.14, eave_z * 0.52), (0.26, 0.08, 0.38), mats["fen_teal"]))
            parts.append(stone((ax + sign * 0.05, ay - 0.18, eave_z * 0.72), (0.14, 0.12, 0.14), mats["fen_shell"], sign))

    # Shape-appropriate lintel / mantle / saddle (never floats above cone peak!)
    if shape == "conical_hut":
        # Hug the front eave entrance & sloped lower cone skirt tightly
        eave_y = mn.y + 0.32
        if lineage == "goliath":
            parts.append(box_part((cx, eave_y - 0.14, 1.08), (w * 0.34, 0.22, 0.44), mats["fur_pelt"], (-0.48, 0.0, 0.0)))
            parts.append(box_part((cx, eave_y - 0.18, 1.24), (w * 0.36, 0.08, 0.18), mats["FactionTrim"], (-0.48, 0.0, 0.0)))
        elif lineage == "swift_kin":
            parts.append(box_part((cx, eave_y - 0.12, 1.15), (w * 0.38, 0.06, 0.30), mats["FactionTrim"], (-0.35, 0.0, 0.0)))
        elif lineage == "stalker":
            parts.append(stone((cx, eave_y - 0.12, 1.18), (w * 0.42, 0.24, 0.20), mats["stalker_leaf"], 0.2))
            parts.append(box_part((cx, eave_y - 0.20, 1.06), (w * 0.26, 0.06, 0.22), mats["FactionTrim"]))
        elif lineage == "crag_born":
            parts.append(box_part((cx, eave_y - 0.14, 1.22), (w * 0.38, 0.22, 0.18), mats["crag_stone"]))
            parts.append(box_part((cx, eave_y - 0.24, 1.10), (w * 0.24, 0.06, 0.24), mats["FactionTrim"]))
        elif lineage == "ash_walker":
            parts.append(box_part((cx, eave_y - 0.16, 1.20), (w * 0.36, 0.12, 0.18), mats["ash_ember"], (-0.3, 0.0, 0.0)))
            parts.append(box_part((cx, eave_y - 0.22, 1.04), (w * 0.24, 0.06, 0.22), mats["FactionTrim"]))
        else:  # fen_tidal
            parts.append(box_part((cx, eave_y - 0.14, 1.16), (w * 0.40, 0.10, 0.22), mats["fen_teal"], (-0.35, 0.0, 0.0)))
            parts.append(box_part((cx, eave_y - 0.22, 1.04), (w * 0.24, 0.06, 0.22), mats["FactionTrim"]))
    else:
        # FactionTrim banner/pennant anchored cleanly on left corner flank (always preserves doorway/gap)
        fx = flanks[0][0] + (0.14 if flanks[0][0] < cx else -0.14)
        fy = flanks[0][1] - 0.16
        fz = max(0.55, min(eave_z * 0.78, 1.55))
        parts.append(box_part((fx, fy, fz), (0.24, 0.05, 0.34), mats["FactionTrim"]))
        if span_beam:
            crest_mat = {
                "goliath": "fur_pelt",
                "swift_kin": "swift_feather",
                "stalker": "stalker_leaf",
                "crag_born": "slate_dark",
                "ash_walker": "ash_ember",
                "fen_tidal": "fen_teal",
            }[lineage]
            parts.append(box_part((cx, flanks[0][1] - 0.08, eave_z), (min(w * 0.48, 1.55), 0.12, 0.16), mats[crest_mat]))
            parts.append(box_part((cx, flanks[0][1] - 0.15, eave_z - 0.14), (min(w * 0.24, 0.72), 0.05, 0.18), mats["FactionTrim"]))

    return parts
