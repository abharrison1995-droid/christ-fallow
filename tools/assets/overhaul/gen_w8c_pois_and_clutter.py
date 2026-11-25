"""Wave 8C — Territory Border Totems, Roadside Micro-POIs & Settlement Clutter (18 GLBs).

Exports flat-shaded PSX GLBs (zero embedded textures, zero manual LOD_Far, clean tint hygiene):
  - 6 Lineage Territory Border Totems (<= 350 tris each, Collider-convcolonly, FactionTrim):
      poi_totem_goliath, poi_totem_swift_kin, poi_totem_stalker,
      poi_totem_crag_born, poi_totem_ash_walker, poi_totem_fen_tidal
  - 6 Roadside Micro-POIs (<= 500 tris each, Collider-convcolonly, zero tint substrings):
      poi_trail_cairn, poi_warning_pike, poi_petroglyph_slab (+ Interact),
      poi_abandoned_camp, poi_overturned_sled, poi_mammoth_ribcage
  - 6 Settlement Life & Camp Clutter Props (<= 260 tris each, decorative, zero tint substrings):
      clutter_tanning_rack, clutter_drying_rack, clutter_firewood_stack,
      clutter_clay_pots, clutter_knapping_anvil, clutter_camp_brazier (+ FX_Ember + CampfireLight)

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w8c_pois_and_clutter.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, export_gltf, join_and_rename, reset, timber
from generate_village_building import make_flat_material
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave8"


def _ico(pos, dims, mat, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1.0, location=pos)
    obj = bpy.context.active_object
    obj.scale = (dims[0] * 0.5, dims[1] * 0.5, dims[2] * 0.5)
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    return obj


def _cone(pos, r1: float, r2: float, depth: float, verts: int, mat, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=pos)
    obj = bpy.context.active_object
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    return obj


def _add_mats(mats: dict) -> None:
    specs = {
        "Wood": (0.31, 0.19, 0.10, 1.0),
        "Bark": (0.18, 0.12, 0.07, 1.0),
        "Bone": (0.76, 0.67, 0.46, 1.0),
        "Bone_Old": (0.60, 0.54, 0.40, 1.0),
        "Stone": (0.35, 0.36, 0.37, 1.0),
        "Slate": (0.20, 0.22, 0.25, 1.0),
        "Basalt": (0.12, 0.12, 0.14, 1.0),
        "Sandstone": (0.60, 0.36, 0.20, 1.0),
        "Hide": (0.38, 0.21, 0.11, 1.0),
        "Leather": (0.26, 0.14, 0.07, 1.0),
        "Straw": (0.68, 0.54, 0.27, 1.0),
        "Clay": (0.58, 0.28, 0.16, 1.0),
        "Ochre": (0.76, 0.22, 0.09, 1.0),
        "Ash": (0.42, 0.41, 0.40, 1.0),
        "Char": (0.07, 0.06, 0.06, 1.0),
        "Ember": (0.90, 0.26, 0.04, 1.0),
        "Kelp": (0.17, 0.34, 0.26, 1.0),
        "Flint": (0.09, 0.10, 0.13, 1.0),
        "FactionTrim": (0.67, 0.14, 0.05, 1.0),
    }
    for k, rgba in specs.items():
        name = "FactionTrim" if k == "FactionTrim" else f"Mat_{k}"
        m = make_flat_material(name, rgba)
        if k == "Ember":
            bsdf = m.node_tree.nodes.get("Principled BSDF")
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.28, 0.04, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 0.85
        mats[k] = m


def _make_empty(name: str, loc: tuple[float, float, float]) -> bpy.types.Object:
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "PLAIN_AXES"
    e.empty_display_size = 0.4
    e.location = Vector(loc)
    bpy.context.scene.collection.objects.link(e)
    return e


def _make_box_collider(center: tuple[float, float, float], dims: tuple[float, float, float]) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cube_add(size=1.0, location=center)
    col = bpy.context.active_object
    col.name = "Collider-convcolonly"
    col.scale = dims
    return col


def _totem_base(mats: dict) -> list[bpy.types.Object]:
    return [
        _ico((0.0, 0.0, 0.20), (1.05, 0.95, 0.42), mats["Stone"], (0.0, 0.0, 0.3)),
        _cone((0.0, 0.0, 1.55), 0.18, 0.13, 2.75, 6, mats["Wood"], (0.02, -0.02, 0.1)),
        box_part((0.0, 0.0, 1.95), (0.38, 0.22, 0.32), mats["FactionTrim"]),
    ]


def _build_totem_goliath(mats: dict) -> list[bpy.types.Object]:
    parts = _totem_base(mats)
    parts += [
        _ico((0.0, 0.0, 2.72), (0.58, 0.52, 0.58), mats["Basalt"], (0.0, 0.0, 0.2)),
        _cone((-0.26, 0.05, 2.95), 0.10, 0.02, 0.72, 5, mats["Bone"], (0.2, 0.45, 0.0)),
        _cone((0.26, 0.05, 2.95), 0.10, 0.02, 0.72, 5, mats["Bone"], (0.2, -0.45, 0.0)),
    ]
    return parts


def _build_totem_swift_kin(mats: dict) -> list[bpy.types.Object]:
    parts = _totem_base(mats)
    parts += [
        box_part((0.0, 0.0, 2.45), (0.95, 0.08, 0.10), mats["Bone"]),
        box_part((-0.38, 0.0, 2.22), (0.14, 0.05, 0.42), mats["FactionTrim"]),
        box_part((0.38, 0.0, 2.22), (0.14, 0.05, 0.42), mats["FactionTrim"]),
        _cone((0.0, 0.0, 3.05), 0.14, 0.02, 0.58, 5, mats["Bone"]),
    ]
    return parts


def _build_totem_stalker(mats: dict) -> list[bpy.types.Object]:
    parts = _totem_base(mats)
    parts += [
        _ico((0.0, 0.06, 2.75), (0.38, 0.44, 0.42), mats["Bone"]),
        _cone((-0.24, 0.0, 3.12), 0.06, 0.015, 0.78, 5, mats["Bone"], (0.0, -0.42, 0.0)),
        _cone((0.24, 0.0, 3.12), 0.06, 0.015, 0.78, 5, mats["Bone"], (0.0, 0.42, 0.0)),
        box_part((0.0, 0.0, 1.45), (0.48, 0.08, 0.65), mats["Hide"]),
    ]
    return parts


def _build_totem_crag_born(mats: dict) -> list[bpy.types.Object]:
    parts = _totem_base(mats)
    parts += [
        _ico((0.0, 0.0, 2.58), (0.56, 0.48, 0.46), mats["Stone"], (0.1, 0.0, 0.4)),
        _ico((0.0, 0.0, 3.02), (0.42, 0.36, 0.36), mats["Slate"], (-0.1, 0.1, 0.8)),
        box_part((-0.32, 0.0, 2.28), (0.28, 0.12, 0.14), mats["Bone"]),
        box_part((0.32, 0.0, 2.28), (0.28, 0.12, 0.14), mats["Bone"]),
    ]
    return parts


def _build_totem_ash_walker(mats: dict) -> list[bpy.types.Object]:
    parts = _totem_base(mats)
    parts += [
        box_part((0.0, 0.0, 2.75), (0.48, 0.48, 0.36), mats["Basalt"]),
        _ico((0.0, 0.0, 2.95), (0.34, 0.34, 0.24), mats["Ember"]),
        _cone((0.0, 0.0, 3.22), 0.16, 0.02, 0.48, 4, mats["Flint"]),
    ]
    return parts


def _build_totem_fen_tidal(mats: dict) -> list[bpy.types.Object]:
    parts = _totem_base(mats)
    parts += [
        _cone((-0.18, 0.0, 2.78), 0.09, 0.02, 0.88, 5, mats["Bone"], (0.0, -0.22, 0.0)),
        _cone((0.18, 0.0, 2.78), 0.09, 0.02, 0.88, 5, mats["Bone"], (0.0, 0.22, 0.0)),
        box_part((0.0, 0.0, 2.38), (0.42, 0.14, 0.38), mats["Kelp"]),
    ]
    return parts


# ---------------------------------------------------------------------------
# 6 Roadside Micro-POIs (<= 500 tris, Collider-convcolonly, zero tint substrings)
# ---------------------------------------------------------------------------


def _build_poi_trail_cairn(mats: dict) -> list[bpy.types.Object]:
    return [
        _ico((0.0, 0.0, 0.24), (1.35, 1.25, 0.52), mats["Stone"], (0.04, -0.02, 0.2)),
        _ico((0.02, -0.02, 0.62), (0.98, 0.90, 0.42), mats["Slate"], (-0.05, 0.04, 0.7)),
        _ico((-0.02, 0.03, 0.94), (0.70, 0.65, 0.34), mats["Stone"], (0.04, 0.05, 1.2)),
        _ico((0.0, 0.0, 1.20), (0.44, 0.40, 0.28), mats["Ochre"], (0.0, 0.0, 0.4)),
        _cone((0.18, -0.10, 1.15), 0.04, 0.02, 0.95, 5, mats["Wood"], (0.20, 0.12, 0.0)),
    ]


def _build_poi_warning_pike(mats: dict) -> list[bpy.types.Object]:
    return [
        _ico((0.0, 0.0, 0.16), (1.05, 0.95, 0.34), mats["Stone"], (0.0, 0.0, 0.3)),
        _cone((0.0, 0.0, 1.35), 0.09, 0.04, 2.65, 5, mats["Wood"], (0.06, -0.08, 0.1)),
        _ico((0.08, -0.10, 2.52), (0.58, 0.44, 0.42), mats["Bone"], (0.15, 0.0, 0.2)),
        _cone((-0.24, -0.12, 2.68), 0.07, 0.015, 0.65, 5, mats["Bone_Old"], (0.2, -0.45, 0.0)),
        _cone((0.36, -0.10, 2.65), 0.07, 0.015, 0.65, 5, mats["Bone_Old"], (0.2, 0.45, 0.0)),
        box_part((0.04, -0.04, 1.95), (0.44, 0.08, 0.12), mats["Hide"], (0.1, 0.1, 0.3)),
    ]


def _build_poi_petroglyph_slab(mats: dict) -> list[bpy.types.Object]:
    return [
        _ico((0.0, 0.0, 0.20), (2.05, 1.35, 0.44), mats["Slate"], (0.0, 0.0, 0.2)),
        box_part((0.0, 0.0, 1.15), (1.45, 0.42, 1.85), mats["Sandstone"], (0.06, -0.03, 0.05)),
        box_part((0.0, -0.22, 1.25), (0.85, 0.05, 0.10), mats["Ochre"], (0.06, 0.0, 0.1)),
        box_part((-0.25, -0.22, 1.48), (0.10, 0.05, 0.45), mats["Ochre"], (0.06, 0.0, 0.2)),
        box_part((0.25, -0.22, 1.48), (0.10, 0.05, 0.45), mats["Ochre"], (0.06, 0.0, -0.2)),
        _ico((0.0, -0.22, 0.92), (0.38, 0.08, 0.38), mats["Ochre"]),
    ]


def _build_poi_abandoned_camp(mats: dict) -> list[bpy.types.Object]:
    parts = [
        _ico((0.0, 0.0, 0.08), (1.05, 0.95, 0.18), mats["Ash"]),
        _ico((0.0, 0.0, 0.14), (0.48, 0.44, 0.18), mats["Char"]),
    ]
    for i in range(6):
        a = i * math.tau / 6.0
        parts.append(_ico((math.cos(a) * 0.48, math.sin(a) * 0.48, 0.14), (0.28, 0.24, 0.20), mats["Stone"], (0.0, 0.0, a)))
    parts += [
        box_part((-0.95, 0.45, 0.14), (0.78, 0.56, 0.22), mats["Hide"], (0.05, 0.04, 0.4)),
        timber((-0.65, -0.55, 0.08), (0.45, -0.75, 0.12), 0.07, mats["Wood"]),
        _cone((0.88, 0.35, 0.22), 0.16, 0.12, 0.36, 6, mats["Clay"], (0.45, 0.25, 0.5)),
    ]
    return parts


def _build_poi_overturned_sled(mats: dict) -> list[bpy.types.Object]:
    return [
        timber((-1.05, -0.45, 0.28), (1.05, -0.45, 0.36), 0.07, mats["Bone"]),
        timber((-1.05, 0.45, 0.18), (1.05, 0.45, 0.26), 0.07, mats["Bone"]),
        box_part((0.0, 0.0, 0.32), (1.65, 0.88, 0.14), mats["Hide"], (0.32, 0.05, 0.1)),
        _ico((-0.55, 0.55, 0.22), (0.55, 0.48, 0.36), mats["Stone"]),
        _ico((0.55, 0.48, 0.20), (0.48, 0.42, 0.32), mats["Clay"]),
    ]


def _build_poi_mammoth_ribcage(mats: dict) -> list[bpy.types.Object]:
    parts = [_ico((0.0, 0.0, 0.12), (2.4, 2.0, 0.26), mats["Slate"])]
    for side in (-1, 1):
        for i in range(4):
            y = -0.68 + i * 0.45
            parts.append(timber((side * 0.12, y, 0.18), (side * 0.85, y, 0.95), 0.075, mats["Bone"], True))
            parts.append(timber((side * 0.85, y, 0.95), (side * 0.42, y, 1.52), 0.060, mats["Bone_Old"], True))
    parts.append(_ico((0.0, 1.05, 0.42), (0.85, 0.92, 0.68), mats["Bone"], (0.15, 0.0, 0.1)))
    return parts


# ---------------------------------------------------------------------------
# 6 Settlement Life & Camp Clutter Props (<= 260 tris, decorative)
# ---------------------------------------------------------------------------


def _build_clutter_tanning_rack(mats: dict) -> list[bpy.types.Object]:
    return [
        timber((-0.65, 0.0, 0.0), (-0.65, 0.0, 1.45), 0.06, mats["Wood"]),
        timber((0.65, 0.0, 0.0), (0.65, 0.0, 1.45), 0.06, mats["Wood"]),
        timber((-0.78, 0.0, 1.32), (0.78, 0.0, 1.32), 0.05, mats["Wood"]),
        timber((-0.74, 0.0, 0.28), (0.74, 0.0, 0.28), 0.045, mats["Wood"]),
        box_part((0.0, 0.0, 0.82), (0.98, 0.06, 0.88), mats["Hide"], (0.04, 0.0, 0.0)),
    ]


def _build_clutter_drying_rack(mats: dict) -> list[bpy.types.Object]:
    parts = [
        timber((-0.72, -0.28, 0.0), (-0.52, 0.0, 1.38), 0.05, mats["Wood"]),
        timber((-0.72, 0.28, 0.0), (-0.52, 0.0, 1.38), 0.05, mats["Wood"]),
        timber((0.72, -0.28, 0.0), (0.52, 0.0, 1.38), 0.05, mats["Wood"]),
        timber((0.72, 0.28, 0.0), (0.52, 0.0, 1.38), 0.05, mats["Wood"]),
        timber((-0.68, 0.0, 1.28), (0.68, 0.0, 1.28), 0.045, mats["Bone"]),
    ]
    for x in (-0.36, -0.12, 0.12, 0.36):
        parts.append(box_part((x, 0.0, 0.96), (0.14, 0.06, 0.44), mats["Ochre" if x < 0 else "Leather"], (0.05, 0.08, 0.1)))
    return parts


def _build_clutter_firewood_stack(mats: dict) -> list[bpy.types.Object]:
    parts = []
    for row, count in ((0.14, 4), (0.34, 3), (0.52, 2)):
        for i in range(count):
            y = (i - (count - 1) * 0.5) * 0.24
            parts.append(_cone((0.0, y, row), 0.11, 0.10, 1.15, 6, mats["Bark" if i % 2 else "Wood"], (0.0, math.radians(90), 0.04 * i)))
    return parts


def _build_clutter_clay_pots(mats: dict) -> list[bpy.types.Object]:
    return [
        _cone((-0.26, -0.10, 0.28), 0.24, 0.16, 0.56, 7, mats["Clay"]),
        _cone((0.24, 0.12, 0.22), 0.20, 0.14, 0.44, 7, mats["Ochre"]),
        _cone((0.04, 0.32, 0.16), 0.15, 0.11, 0.32, 6, mats["Clay"]),
        box_part((0.18, -0.28, 0.14), (0.34, 0.28, 0.24), mats["Straw"], (0.0, 0.0, 0.4)),
    ]


def _build_clutter_knapping_anvil(mats: dict) -> list[bpy.types.Object]:
    return [
        _ico((0.0, 0.0, 0.32), (0.95, 0.85, 0.64), mats["Slate"], (0.02, -0.03, 0.2)),
        _ico((0.0, 0.0, 0.52), (0.65, 0.55, 0.28), mats["Stone"], (0.0, 0.0, 0.5)),
        _cone((0.12, -0.06, 0.72), 0.14, 0.02, 0.32, 4, mats["Flint"], (0.3, -0.2, 0.5)),
        _ico((-0.55, -0.25, 0.14), (0.42, 0.35, 0.26), mats["Flint"]),
    ]


def _build_clutter_camp_brazier(mats: dict) -> list[bpy.types.Object]:
    return [
        _ico((0.0, 0.0, 0.18), (0.85, 0.85, 0.36), mats["Basalt"]),
        timber((-0.28, -0.28, 0.06), (0.0, 0.0, 1.05), 0.055, mats["Wood"]),
        timber((0.28, -0.28, 0.06), (0.0, 0.0, 1.05), 0.055, mats["Wood"]),
        timber((0.0, 0.34, 0.06), (0.0, 0.0, 1.05), 0.055, mats["Wood"]),
        _cone((0.0, 0.0, 0.98), 0.36, 0.16, 0.38, 6, mats["Basalt"]),
        _ico((0.0, 0.0, 1.15), (0.36, 0.36, 0.24), mats["Ember"]),
    ]


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    totem_specs = [
        ("poi_totem_goliath", _build_totem_goliath),
        ("poi_totem_swift_kin", _build_totem_swift_kin),
        ("poi_totem_stalker", _build_totem_stalker),
        ("poi_totem_crag_born", _build_totem_crag_born),
        ("poi_totem_ash_walker", _build_totem_ash_walker),
        ("poi_totem_fen_tidal", _build_totem_fen_tidal),
    ]
    poi_specs = [
        ("poi_trail_cairn", _build_poi_trail_cairn, (0.0, 0.0, 0.7), (1.3, 1.2, 1.4), False),
        ("poi_warning_pike", _build_poi_warning_pike, (0.0, 0.0, 1.4), (0.9, 0.9, 2.8), False),
        ("poi_petroglyph_slab", _build_poi_petroglyph_slab, (0.0, 0.0, 1.05), (1.6, 0.8, 2.1), True),
        ("poi_abandoned_camp", _build_poi_abandoned_camp, (0.0, 0.0, 0.25), (2.2, 1.8, 0.5), False),
        ("poi_overturned_sled", _build_poi_overturned_sled, (0.0, 0.0, 0.30), (2.1, 1.4, 0.6), False),
        ("poi_mammoth_ribcage", _build_poi_mammoth_ribcage, (0.0, 0.2, 0.75), (2.0, 2.6, 1.5), False),
    ]
    clutter_specs = [
        ("clutter_tanning_rack", _build_clutter_tanning_rack, False),
        ("clutter_drying_rack", _build_clutter_drying_rack, False),
        ("clutter_firewood_stack", _build_clutter_firewood_stack, False),
        ("clutter_clay_pots", _build_clutter_clay_pots, False),
        ("clutter_knapping_anvil", _build_clutter_knapping_anvil, False),
        ("clutter_camp_brazier", _build_clutter_camp_brazier, True),
    ]

    for stem, fn in totem_specs:
        mats = reset()
        _add_mats(mats)
        join_and_rename(fn(mats), "Stage_Main")
        _make_box_collider((0.0, 0.0, 1.5), (0.95, 0.95, 3.0))
        export_gltf(glbs / f"{stem}.glb", animated=False)

        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=400, height=300, samples=8)
        bru.add_gallery_lights_and_ground(ground_size=30.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats), f"Prev_{stem}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-1.4, -0.7, 0.0))
        bru.render_to_file(cam, (3.8, -4.6, 2.3), (-0.2, 0.0, 1.45), raw / f"w8c_{stem}.png", lens=36.0)

    for stem, fn, c_cen, c_dim, has_interact in poi_specs:
        mats = reset()
        _add_mats(mats)
        join_and_rename(fn(mats), "Stage_Main")
        _make_box_collider(c_cen, c_dim)
        if has_interact:
            _make_empty("Interact", (0.0, -0.5, 1.1))
        export_gltf(glbs / f"{stem}.glb", animated=False)

        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=400, height=300, samples=8)
        bru.add_gallery_lights_and_ground(ground_size=30.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats), f"Prev_{stem}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-1.6, -0.8, 0.0))
        bru.render_to_file(cam, (4.2, -4.8, 2.3), (-0.2, 0.0, 0.95), raw / f"w8c_{stem}.png", lens=35.0)

    for stem, fn, has_fire in clutter_specs:
        mats = reset()
        _add_mats(mats)
        join_and_rename(fn(mats), "Stage_Main")
        if has_fire:
            _make_empty("FX_Ember", (0.0, 0.0, 1.25))
            _make_empty("CampfireLight", (0.0, 0.0, 1.35))
        export_gltf(glbs / f"{stem}.glb", animated=False)

        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=400, height=300, samples=8)
        bru.add_gallery_lights_and_ground(ground_size=24.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats), f"Prev_{stem}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-1.35, -0.65, 0.0))
        bru.render_to_file(cam, (3.2, -3.8, 1.85), (-0.2, 0.0, 0.72), raw / f"w8c_{stem}.png", lens=36.0)

    total = len(totem_specs) + len(poi_specs) + len(clutter_specs)
    print(f"WAVE 8C OK: {total} GLBs written to {glbs}")


if __name__ == "__main__":
    main()
