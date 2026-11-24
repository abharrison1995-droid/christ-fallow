"""Wave 4 Batch A1: Water/Shallows/Ford, Waterfall, Lava Pool/Crust, Volcano & 1.5 km Horizon Silhouettes.

Generates 8 Blender GLBs + 1:1 / LOD_Far / 1.5 km distant horizon renders:
  1. water_shallows_ford_w4.glb
  2. water_waterfall_w4.glb
  3. lava_pool_crust_w4.glb
  4. volcano_landmark_w4.glb        (Stage_Main + LOD_Far + Collider-convcolonly)
  5. distant_mountains_ridge_w4.glb (1.5 km horizon ridge)
  6. distant_mountains_peaks_w4.glb (1.5 km snow peak massif)
  7. distant_mesa_horizon_w4.glb    (1.5 km canyonlands mesa horizon)
  8. distant_volcano_range_w4.glb   (1.5 km smoking volcanic range)

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w4_a1_world_features.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, export_gltf, join_and_rename, reset, stone, timber
from generate_village_building import make_flat_material
import blender_render_utils as bru

A1_OUT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "a1"


def _add_mats(mats: dict) -> dict:
    extra = {
        "water_deep": (0.10, 0.28, 0.42, 0.88),
        "water_shallow": (0.24, 0.50, 0.56, 0.72),
        "foam": (0.84, 0.90, 0.92, 0.92),
        "wet_sand": (0.48, 0.41, 0.30, 1.0),
        "lava_core": (0.98, 0.34, 0.04, 1.0),
        "lava_hot": (1.0, 0.68, 0.14, 1.0),
        "basalt": (0.14, 0.13, 0.14, 1.0),
        "ash_slope": (0.28, 0.25, 0.25, 1.0),
        "granite": (0.38, 0.40, 0.44, 1.0),
        "snow_cap": (0.82, 0.86, 0.90, 1.0),
        "ochre_mesa": (0.64, 0.32, 0.16, 1.0),
        "ochre_band": (0.48, 0.22, 0.11, 1.0),
    }
    for k, rgba in extra.items():
        m = make_flat_material(f"Mat_W4_{k.title()}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if rgba[3] < 0.99:
            m.blend_method = "BLEND"
            bsdf.inputs["Alpha"].default_value = rgba[3]
        if k in ("lava_core", "lava_hot"):
            bsdf.inputs["Emission Color"].default_value = rgba
            bsdf.inputs["Emission Strength"].default_value = 2.2 if k == "lava_hot" else 1.5
        mats[k] = m
    return mats


def _build_water_ford(mats: dict) -> list[bpy.types.Object]:
    parts = [
        # Wet gravel/sand riverbed + banks
        box_part((0.0, 0.0, 0.04), (10.5, 6.4, 0.12), mats["wet_sand"]),
        # Shallow turquoise strip & deeper flanking water planes
        box_part((0.0, 0.0, 0.14), (4.6, 6.2, 0.06), mats["water_shallow"]),
        box_part((-3.6, 0.0, 0.12), (2.8, 6.2, 0.08), mats["water_deep"]),
        box_part((3.6, 0.0, 0.12), (2.8, 6.2, 0.08), mats["water_deep"]),
    ]
    # Stepped ford-edge cobble cairns & stepping stones guiding unit crossing
    for x in (-1.8, -0.9, 0.0, 0.9, 1.8):
        for sy in (-1.75, 1.75):
            parts.append(stone((x, sy, 0.22), (0.68, 0.56, 0.24), mats["stone"], x * 0.6))
    for i in range(6):
        ang = -2.2 + i * 0.85
        parts.append(stone((ang, -0.35 + (i % 2) * 0.72, 0.16), (0.85, 0.72, 0.16), mats["wet_sand"], i))
    # Riffle foam lines along ford edges
    for sy in (-1.35, 1.35):
        parts.append(box_part((0.0, sy, 0.18), (4.8, 0.22, 0.04), mats["foam"]))
    return parts


def _build_waterfall(mats: dict) -> list[bpy.types.Object]:
    parts = [
        # Cliff ledge & flanking gorge walls
        stone((0.0, 1.5, 2.2), (6.4, 2.8, 4.4), mats["granite"], 0.1),
        stone((-2.6, 0.6, 2.5), (2.4, 2.4, 5.0), mats["stone"], 0.4),
        stone((2.6, 0.6, 2.5), (2.4, 2.4, 5.0), mats["stone"], -0.3),
        # Upper stream lip + angled falling water sheet + plunge foam pool
        box_part((0.0, 1.2, 4.42), (2.3, 1.8, 0.14), mats["water_shallow"]),
        box_part((0.0, -0.15, 2.25), (2.1, 0.28, 4.35), mats["water_shallow"], (-0.18, 0.0, 0.0)),
        box_part((-0.55, -0.18, 2.25), (0.36, 0.34, 4.30), mats["foam"], (-0.18, 0.0, 0.0)),
        box_part((0.55, -0.18, 2.25), (0.32, 0.34, 4.30), mats["foam"], (-0.18, 0.0, 0.0)),
        box_part((0.0, -1.65, 0.12), (5.8, 3.8, 0.16), mats["water_deep"]),
        stone((0.0, -0.55, 0.24), (3.2, 1.4, 0.38), mats["foam"], 0.0),
    ]
    return parts


def _build_lava_pool(mats: dict) -> list[bpy.types.Object]:
    parts = [
        # Molten glow pool
        box_part((0.0, 0.0, 0.08), (5.6, 5.2, 0.14), mats["lava_core"]),
        box_part((0.2, -0.1, 0.16), (3.4, 3.0, 0.06), mats["lava_hot"]),
    ]
    # Scorched jagged pool rim segments + cooled basalt crust rafts
    for i in range(10):
        a = i * math.tau / 10.0
        parts.append(stone((math.cos(a) * 2.75, math.sin(a) * 2.55, 0.26), (1.35, 1.15, 0.56), mats["basalt"], a))
    for rx, ry, rs in [(-1.05, 0.65, 1.1), (0.85, -0.72, 1.25), (-0.35, -1.15, 0.85)]:
        parts.append(stone((rx, ry, 0.20), (rs, rs * 0.78, 0.18), mats["char"], rx))
    return parts


def _cone(name: str, loc, r1: float, r2: float, depth: float, verts: int, mat):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc)
    obj = bpy.context.active_object
    obj.name = name
    obj.data.materials.append(mat)
    return obj


def _build_volcano(mats: dict, lod_far: bool = False) -> list[bpy.types.Object]:
    if lod_far:
        return [
            _cone("Volc_LOD_Cone", (0.0, 0.0, 5.2), 11.5, 2.6, 10.4, 7, mats["basalt"]),
            stone((0.0, 0.0, 10.3), (4.6, 4.4, 0.8), mats["lava_core"], 0.0),
        ]
    parts = [
        _cone("Volc_Main", (0.0, 0.0, 5.2), 11.5, 2.7, 10.4, 10, mats["ash_slope"]),
        _cone("Volc_FlankL", (-5.2, 1.4, 2.6), 5.6, 1.4, 5.2, 7, mats["basalt"]),
        _cone("Volc_FlankR", (5.6, -1.6, 2.4), 5.2, 1.2, 4.8, 7, mats["basalt"]),
        stone((0.0, 0.0, 10.32), (4.8, 4.6, 0.6), mats["lava_core"], 0.0),
        stone((0.0, 0.0, 10.45), (2.6, 2.4, 0.5), mats["lava_hot"], 0.4),
    ]
    # Crater rim teeth + cooling lava fissures down flank
    for i in range(8):
        a = i * math.tau / 8.0
        parts.append(stone((math.cos(a) * 2.55, math.sin(a) * 2.55, 10.55), (1.35, 1.15, 0.95), mats["basalt"], a))
    parts.append(timber((0.2, -2.5, 10.1), (0.8, -8.2, 2.2), 0.35, mats["lava_core"], True))
    return parts


def _build_horizon(kind: str, mats: dict) -> list[bpy.types.Object]:
    parts = []
    if kind == "ridge":
        peaks = [(-16, 4.8, 6.2), (-8, 6.2, 8.4), (0, 5.4, 7.6), (9, 6.8, 9.0), (17, 4.5, 6.4)]
        for idx, (x, h, w) in enumerate(peaks):
            parts.append(_cone(f"Ridge_{idx}", (x, 0.0, h * 0.5), w, 1.4, h, 6, mats["granite"] if idx % 2 else mats["stone"]))
    elif kind == "peaks":
        peaks = [(-15, 7.8, 6.0), (-6, 11.8, 7.4), (3, 13.4, 8.0), (12, 9.6, 6.6)]
        for idx, (x, h, w) in enumerate(peaks):
            parts.append(_cone(f"Peak_{idx}", (x, 0.0, h * 0.5), w, 0.35, h, 5, mats["granite"]))
            parts.append(_cone(f"Snow_{idx}", (x, 0.0, h * 0.80), w * 0.38, 0.25, h * 0.38, 5, mats["snow_cap"]))
    elif kind == "mesa":
        mesas = [(-14, 5.6, 6.8), (-2, 7.8, 9.2), (12, 6.2, 7.2)]
        for idx, (x, h, w) in enumerate(mesas):
            parts.append(_cone(f"MesaBase_{idx}", (x, 0.0, h * 0.35), w, w * 0.72, h * 0.7, 6, mats["ochre_band"]))
            parts.append(_cone(f"MesaCap_{idx}", (x, 0.0, h * 0.82), w * 0.72, w * 0.62, h * 0.32, 6, mats["ochre_mesa"]))
    else:  # volcano_range
        peaks = [(-15, 7.2, 6.4), (-3, 11.2, 8.8), (11, 8.4, 6.8)]
        for idx, (x, h, w) in enumerate(peaks):
            parts.append(_cone(f"VolcRange_{idx}", (x, 0.0, h * 0.5), w, 1.6 if idx == 1 else 0.9, h, 7, mats["basalt"]))
        parts.append(stone((-3.0, 0.0, 11.1), (3.1, 2.8, 0.7), mats["lava_core"]))
    return parts


def main() -> None:
    raw, glbs = A1_OUT / "raw", A1_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # 1. Water Ford, Waterfall, Lava Pool
    for name, fn, col_sz, cam_loc, tgt in [
        ("water_shallows_ford_w4", _build_water_ford, (10.5, 6.4, 1.0), (6.5, -7.8, 4.4), (0.0, 0.0, 0.3)),
        ("water_waterfall_w4", _build_waterfall, (7.0, 5.2, 4.6), (5.8, -8.2, 3.6), (0.0, -0.2, 2.0)),
        ("lava_pool_crust_w4", _build_lava_pool, (6.2, 5.8, 1.0), (5.2, -5.8, 3.8), (0.0, 0.0, 0.25)),
    ]:
        mats = reset()
        _add_mats(mats)
        join_and_rename(fn(mats), "Stage_Main")
        c = box_part((0, 0, col_sz[2] * 0.5), col_sz, mats["stone"])
        c.name = "Collider-convcolonly"
        export_gltf(glbs / f"{name}.glb", animated=False)

        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=480, height=340, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=48.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats), "Preview")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Unit", location=(-2.4, -2.5, 0.0))
        bru.render_to_file(cam, cam_loc, tgt, raw / f"{name}.png", lens=36.0)

    # 2. Volcano Landmark (Stage_Main + LOD_Far + Collider)
    mats = reset()
    _add_mats(mats)
    join_and_rename(_build_volcano(mats, lod_far=False), "Stage_Main")
    join_and_rename(_build_volcano(mats, lod_far=True), "LOD_Far")
    col = box_part((0, 0, 5.2), (18.0, 18.0, 10.4), mats["basalt"])
    col.name = "Collider-convcolonly"
    export_gltf(glbs / "volcano_landmark_w4.glb", animated=False)

    for suffix, is_lod in [("main", False), ("lod", True)]:
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=480, height=340, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=90.0)
        cam = bru.ensure_camera()
        join_and_rename(_build_volcano(mats, lod_far=is_lod), f"Volc_{suffix}")
        bru.render_to_file(cam, (18.0, -24.0, 11.0), (0.0, 0.0, 4.6), raw / f"volcano_{suffix}.png", lens=38.0)

    # 3. Four 1.5 km Horizon Silhouette GLBs
    horizons = [
        ("distant_mountains_ridge_w4", "ridge"),
        ("distant_mountains_peaks_w4", "peaks"),
        ("distant_mesa_horizon_w4", "mesa"),
        ("distant_volcano_range_w4", "volcano_range"),
    ]
    for name, kind in horizons:
        mats = reset()
        _add_mats(mats)
        join_and_rename(_build_horizon(kind, mats), "Stage_Main")
        export_gltf(glbs / f"{name}.glb", animated=False)

        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=560, height=280, samples=14, bg_rgb=(0.56, 0.62, 0.68))
        bru.add_gallery_lights_and_ground(ground_size=120.0)
        cam = bru.ensure_camera()
        join_and_rename(_build_horizon(kind, mats), "Horizon")
        bru.render_to_file(cam, (0.0, -34.0, 5.2), (0.0, 0.0, 5.0), raw / f"{name}.png", lens=42.0)

    # 4. 1.5 km Distant Horizon Readability Strip (All silhouettes lined along misty horizon)
    mats = reset()
    _add_mats(mats)
    bru.setup_render(width=960, height=320, samples=14, bg_rgb=(0.64, 0.69, 0.74))
    bru.add_gallery_lights_and_ground(ground_size=260.0)
    cam = bru.ensure_camera()
    for path, pos in [
        ("distant_mesa_horizon_w4.glb", (-42.0, 48.0, 0.0)),
        ("distant_mountains_peaks_w4.glb", (-12.0, 55.0, 0.0)),
        ("volcano_landmark_w4.glb", (18.0, 52.0, 0.0)),
        ("distant_mountains_ridge_w4.glb", (46.0, 48.0, 0.0)),
    ]:
        bru.import_glb_group(f"captures/galleries/ga-wave4-expansion/a1/glbs/{path}", f"H_{path}", location=pos,
                             keep_objects=("Stage_Main",) if "volcano_landmark" in path else None)
    bru.render_to_file(cam, (2.0, -28.0, 4.5), (2.0, 48.0, 6.2), raw / "a1_1500m_horizon_strip.png", lens=45.0)
    print(f"Wave 4 A1 (8 world-feature GLBs + 10 renders) written to {A1_OUT}")


if __name__ == "__main__":
    main()
