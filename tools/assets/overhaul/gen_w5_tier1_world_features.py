"""Wave 5 Tier 1B: Monumental Multi-Rock World Features (Ford Water, Waterfall, Lava Pool/Crust, Volcano).

Upgrades the 4 Wave 4 A1 world features into the jagged multi-rock dusk style matching Caves & Shrines.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w5_tier1_world_features.py
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, export_gltf, join_and_rename, reset, timber
from generate_village_building import make_flat_material
import gen_w4b_eerie_caves as w4b
import gen_w4c_eerie_shrines as w4c
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave5-monumental-overhaul" / "t1_world"


def _add_mats(mats: dict) -> None:
    w4c._add_shrine_mats(mats)
    extra = {
        "water_deep": (0.08, 0.24, 0.36, 0.88),
        "water_shallow": (0.18, 0.44, 0.52, 0.74),
        "foam": (0.80, 0.88, 0.90, 0.90),
        "wet_sand": (0.36, 0.31, 0.24, 1.0),
        "lava_core": (0.98, 0.30, 0.03, 1.0),
        "lava_hot": (1.0, 0.64, 0.12, 1.0),
        "obsidian_dark": (0.05, 0.04, 0.08, 1.0),
    }
    for k, rgba in extra.items():
        m = make_flat_material(f"Mat_W5W_{k.title()}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if rgba[3] < 0.99:
            m.blend_method = "BLEND"
            bsdf.inputs["Alpha"].default_value = rgba[3]
        if k in ("lava_core", "lava_hot"):
            bsdf.inputs["Emission Color"].default_value = rgba
            bsdf.inputs["Emission Strength"].default_value = 2.1 if k == "lava_hot" else 1.4
        mats[k] = m


def _build_ford(mats, lod=False):
    rng = random.Random(601)
    if lod:
        return [box_part((0, 0, 0.12), (10.8, 6.8, 0.14), mats["water_deep"]),
                w4b._rock((-3.8, 0, 0.6), (3.0, 6.4, 1.2), mats["slate_dark"]),
                w4b._rock((3.8, 0, 0.6), (3.0, 6.4, 1.2), mats["slate_dark"])]
    parts = [
        box_part((0.0, 0.0, 0.04), (11.2, 6.8, 0.10), mats["wet_sand"]),
        box_part((0.0, 0.0, 0.14), (4.8, 6.4, 0.06), mats["water_shallow"]),
        box_part((-3.8, 0.0, 0.12), (3.2, 6.4, 0.08), mats["water_deep"]),
        box_part((3.8, 0.0, 0.12), (3.2, 6.4, 0.08), mats["water_deep"]),
    ]
    # 24 angular boulders lining both banks & forming stepped ford cobble stones + boundary cairns
    for sx in (-1.0, 1.0):
        for y in (-2.4, -1.2, 0.0, 1.2, 2.4):
            parts.append(w4b._rock((sx * (3.2 + rng.uniform(-0.3, 0.4)), y, 0.45), (1.7, 1.5, 0.95),
                                   mats["moss_cap"] if abs(y) > 1.5 else mats["slate_dark"], (0.1, 0.1, y), detail=1))
        for sy in (-1.85, 1.85):
            parts.append(w4b._rock((sx * 2.1, sy, 0.72), (1.2, 1.1, 1.35), mats["lime_light"], (0, 0, sy), detail=1))
        parts.append(box_part((0.0, sx * 1.45, 0.18), (4.8, 0.24, 0.04), mats["foam"]))
    for i in range(7):
        x = -1.6 + i * 0.54
        parts.append(w4b._rock((x, -0.35 + (i % 2) * 0.7, 0.16), (0.82, 0.72, 0.20), mats["lime_light"], (0, 0, i)))
    return parts


def _build_waterfall(mats, lod=False):
    rng = random.Random(602)
    if lod:
        return [w4b._rock((0, 1.8, 2.9), (9.2, 4.4, 5.8), mats["slate_dark"]),
                box_part((0, -0.4, 2.5), (2.4, 0.4, 4.8), mats["water_shallow"]),
                box_part((0, -2.0, 0.12), (7.0, 4.4, 0.16), mats["water_deep"])]
    parts = [
        box_part((0.0, -2.15, 0.12), (7.6, 4.8, 0.16), mats["water_deep"]),
        box_part((0.0, 1.4, 4.85), (2.8, 2.6, 0.16), mats["water_shallow"]),
        box_part((0.0, -0.25, 2.45), (2.25, 0.30, 4.85), mats["water_shallow"], (-0.18, 0, 0)),
        box_part((-0.65, -0.28, 2.45), (0.42, 0.36, 4.75), mats["foam"], (-0.18, 0, 0)),
        box_part((0.65, -0.28, 2.45), (0.38, 0.36, 4.75), mats["foam"], (-0.18, 0, 0)),
        w4b._rock((0.0, -0.72, 0.28), (3.8, 1.7, 0.48), mats["foam"], (0, 0, 0), detail=1),
    ]
    # 30 stacked multi-rock canyon gorge boulders framing the chute & plunge pool
    for sx in (-1.0, 1.0):
        gorge_specs = [
            (2.4, 1.2, 1.1, 2.4, 2.8, 2.2, True), (2.8, 0.6, 2.7, 2.6, 2.8, 2.4, False),
            (2.5, 0.8, 4.3, 2.8, 2.6, 2.2, True), (4.1, 0.2, 1.2, 2.5, 2.9, 2.4, False),
            (3.8, 0.5, 3.1, 2.6, 2.4, 2.1, True), (2.2, -1.5, 0.55, 1.9, 1.8, 1.1, False),
            (3.2, -2.6, 0.45, 1.8, 1.7, 0.95, True), (1.7, 1.4, 5.4, 2.3, 2.2, 1.6, False),
        ]
        for bx, by, bz, sw, sd, sh, drk in gorge_specs:
            m = mats["moss_cap"] if bz > 4.6 else (mats["slate_dark"] if drk else mats["slate_light"])
            parts.append(w4b._rock((sx * bx, by, bz), (sw, sd, sh), m, (rng.uniform(-0.2, 0.2), 0.1, rng.uniform(-0.6, 0.6)), detail=1))
    # Rear dark cavern cliff wall behind cascade
    for z in (1.4, 3.2, 4.6):
        parts.append(w4b._rock((0.0, 2.1, z), (5.2, 2.4, 2.1), mats["slate_dark"], (0.05, 0, 0), detail=1))
    return parts


def _build_lava_pool(mats, lod=False):
    rng = random.Random(603)
    if lod:
        return [w4b._rock((0, 0, 0.45), (7.6, 7.2, 0.9), mats["basalt_dark"]),
                box_part((0, 0, 0.3), (4.8, 4.4, 0.2), mats["lava_core"])]
    parts = [
        box_part((0.0, 0.0, 0.12), (6.4, 6.0, 0.16), mats["lava_core"]),
        box_part((0.2, -0.1, 0.22), (3.8, 3.5, 0.08), mats["lava_hot"]),
    ]
    # 24 jagged stacked basalt & obsidian boulders ringing the magma caldera + cooling crust slabs
    for i in range(16):
        a = i * math.tau / 16.0
        parts.append(w4b._rock((math.cos(a) * 3.1, math.sin(a) * 2.9, 0.48 + (i % 3) * 0.18),
                               (rng.uniform(1.3, 1.8), rng.uniform(1.2, 1.6), rng.uniform(0.65, 1.35)),
                               mats["basalt_dark"] if i % 2 else mats["basalt_mid"], (0.15, -0.15, a), detail=1))
    for i in range(6):
        a = i * math.tau / 6.0 + 0.3
        parts.append(w4b._stalactite((math.cos(a) * 3.25, math.sin(a) * 3.05, 1.05), 0.38, 1.45, mats["obsidian_dark"], up=True))
    for rx, ry, rs in [(-1.1, 0.75, 1.25), (1.05, -0.82, 1.45), (-0.35, -1.35, 0.95), (0.85, 1.1, 0.9)]:
        parts.append(w4b._rock((rx, ry, 0.24), (rs, rs * 0.78, 0.22), mats["char_wood"], (0, 0, rx), detail=0))
    return parts


def _build_volcano(mats, lod=False):
    rng = random.Random(604)
    if lod:
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=12.5, radius2=2.8, depth=11.0, location=(0, 0, 5.5))
        c = bpy.context.active_object
        c.data.materials.append(mats["basalt_dark"])
        return [c, w4b._rock((0, 0, 10.9), (5.0, 4.8, 0.9), mats["lava_core"])]
    bpy.ops.mesh.primitive_cone_add(vertices=10, radius1=12.5, radius2=3.0, depth=11.0, location=(0, 0, 5.5))
    core = bpy.context.active_object
    core.data.materials.append(mats["ash_cap"])
    parts = [
        core,
        w4b._rock((0.0, 0.0, 10.95), (5.2, 5.0, 0.7), mats["lava_core"]),
        w4b._rock((0.0, 0.0, 11.15), (2.9, 2.7, 0.6), mats["lava_hot"]),
    ]
    # 28 stacked flank basalt crags, breached rim spires & glowing lava channels
    for layer, (rad, z, sc, n) in enumerate([(10.5, 1.8, 4.8, 10), (7.6, 5.2, 3.8, 8), (3.1, 11.2, 1.7, 8)]):
        for i in range(n):
            a = i * math.tau / n + layer * 0.35
            parts.append(w4b._rock((math.cos(a) * rad, math.sin(a) * rad, z), (sc, sc * 0.92, sc * 0.85),
                                   mats["basalt_dark"] if i % 2 else mats["basalt_mid"], (0.15, -0.1, a), detail=1))
    parts.append(timber((0.3, -2.8, 10.6), (1.1, -9.4, 2.4), 0.42, mats["lava_core"], True))
    parts.append(timber((-1.4, -2.5, 10.6), (-3.8, -8.8, 2.2), 0.32, mats["lava_core"], True))
    return parts


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    for name, fn, col_sz, add_lava_light, cam_loc, tgt in [
        ("water_shallows_ford_w5", _build_ford, (11.2, 6.8, 1.4), False, (7.4, -8.8, 4.8), (0.0, 0.0, 0.4)),
        ("water_waterfall_w5", _build_waterfall, (9.4, 5.6, 5.8), False, (7.2, -10.8, 4.6), (0.0, -0.2, 2.4)),
        ("lava_pool_crust_w5", _build_lava_pool, (7.8, 7.4, 1.5), True, (6.2, -7.2, 4.6), (0.0, 0.0, 0.45)),
    ]:
        mats = reset()
        _add_mats(mats)
        st = join_and_rename(fn(mats, lod=False), "Stage_Main")
        if add_lava_light:
            ld = bpy.data.lights.new("LavaLight", type="POINT")
            ld.color = (1.0, 0.36, 0.08)
            ld.energy = 36.0
            ld.use_custom_distance = True
            ld.cutoff_distance = 7.5
            lo = bpy.data.objects.new("LavaLight", ld)
            lo.parent = st
            lo.matrix_world = Matrix.Translation(Vector((0.0, 0.0, 1.6)))
            bpy.context.scene.collection.objects.link(lo)
        join_and_rename(fn(mats, lod=True), "LOD_Far")
        box_part((0, 0, col_sz[2] * 0.5), col_sz, mats["basalt_dark"]).name = "Collider-convcolonly"
        export_gltf(glbs / f"{name}.glb", animated=False, lights=add_lava_light)

        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=480, height=340, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=64.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats, lod=False), "Prev")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.9, -2.9, 0.0))
        bru.render_to_file(cam, cam_loc, tgt, raw / f"{name}.png", lens=34.0)

    # Volcano Landmark
    mats = reset()
    _add_mats(mats)
    join_and_rename(_build_volcano(mats, lod=False), "Stage_Main")
    join_and_rename(_build_volcano(mats, lod=True), "LOD_Far")
    box_part((0, 0, 5.5), (20.0, 20.0, 11.0), mats["basalt_dark"]).name = "Collider-convcolonly"
    export_gltf(glbs / "volcano_landmark_w5.glb", animated=False)

    for sub, is_lod in [("main", False), ("lod", True)]:
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=480, height=340, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=100.0)
        cam = bru.ensure_camera()
        join_and_rename(_build_volcano(mats, lod=is_lod), f"Volc_{sub}")
        bru.render_to_file(cam, (20.0, -26.0, 12.0), (0.0, 0.0, 5.0), raw / f"volcano_w5_{sub}.png", lens=36.0)

    print(f"Wave 5 Tier 1B (4 world-feature GLBs + 5 renders) written to {OUT_DIR}")


if __name__ == "__main__":
    main()
