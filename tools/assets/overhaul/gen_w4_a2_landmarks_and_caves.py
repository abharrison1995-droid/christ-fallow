"""Wave 4 Batch A2 Completion: 8 Signature Landmarks, 8 Smaller Landmark Archetypes & 4 Regional Bone Caves.

Every GLB follows the O0/O4 pre-contract structure:
  - Stage_Main (full low-poly detail)
  - LOD_Far (ultra-low-poly distance silhouette)
  - Collider-convcolonly (convex block collider)

Exports 20 GLBs + Stage_Main (with 1:1 Crag-Born ref) and LOD_Far preview renders.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w4_a2_landmarks_and_caves.py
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

A2_OUT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "a2"


def _add_mats(mats: dict) -> dict:
    extra = {
        "oak_leaf": (0.20, 0.36, 0.14, 1.0),
        "moss": (0.15, 0.32, 0.14, 1.0),
        "slate": (0.34, 0.37, 0.41, 1.0),
        "basalt": (0.14, 0.13, 0.15, 1.0),
        "lava_core": (0.98, 0.34, 0.04, 1.0),
        "ochre": (0.68, 0.32, 0.15, 1.0),
        "ochre_band": (0.48, 0.22, 0.11, 1.0),
        "ochre_bright": (0.82, 0.30, 0.12, 1.0),
        "snow": (0.84, 0.88, 0.92, 1.0),
        "tar": (0.04, 0.04, 0.05, 1.0),
        "water": (0.22, 0.54, 0.62, 0.78),
        "petrified": (0.58, 0.44, 0.34, 1.0),
        "bog_peat": (0.20, 0.19, 0.14, 1.0),
    }
    for k, rgba in extra.items():
        m = make_flat_material(f"Mat_A2_{k.title()}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if rgba[3] < 0.99:
            m.blend_method = "BLEND"
            bsdf.inputs["Alpha"].default_value = rgba[3]
        if k == "lava_core":
            bsdf.inputs["Emission Color"].default_value = rgba
            bsdf.inputs["Emission Strength"].default_value = 1.8
        mats[k] = m
    return mats


def _cone(loc, r1: float, r2: float, depth: float, verts: int, mat):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=loc)
    o = bpy.context.active_object
    o.data.materials.append(mat)
    return o


# --- 8 Regional Signature Landmarks ---
def _sig_twin_oak_ford(mats, lod=False):
    if lod:
        return [
            timber((-2.1, 0, 0), (-1.2, 0, 4.4), 0.38, mats["oak"]),
            timber((2.1, 0, 0), (1.2, 0, 4.4), 0.38, mats["oak"]),
            stone((0.0, 0, 4.6), (5.2, 3.0, 2.2), mats["oak_leaf"], 0.0, detail=0),
        ]
    parts = [
        timber((-2.2, 0, 0.0), (-1.4, 0.1, 3.6), 0.42, mats["oak"]),
        timber((2.2, 0, 0.0), (1.4, -0.1, 3.6), 0.42, mats["oak"]),
        timber((-1.4, 0.1, 3.3), (0.0, 0.0, 4.2), 0.24, mats["oak"]),
        timber((1.4, -0.1, 3.3), (0.0, 0.0, 4.2), 0.24, mats["oak"]),
        stone((-1.8, 0.2, 4.2), (3.1, 2.6, 1.9), mats["oak_leaf"], 0.3, detail=1),
        stone((1.8, -0.2, 4.3), (3.2, 2.6, 2.0), mats["oak_leaf"], -0.2, detail=1),
        stone((0.0, 0.0, 4.8), (2.5, 2.2, 1.5), mats["oak_leaf"], 0.1, detail=1),
        stone((-2.6, -1.1, 0.55), (0.9, 0.8, 1.2), mats["stone"], 0.2),
        stone((2.6, -1.1, 0.55), (0.9, 0.8, 1.2), mats["stone"], -0.3),
        box_part((0.0, 0.0, 0.08), (3.4, 2.8, 0.12), mats["water"]),
    ]
    return parts


def _sig_elder_megalith(mats, lod=False):
    if lod:
        return [
            box_part((-1.2, 0, 1.8), (0.9, 0.8, 3.6), mats["moss"]),
            box_part((1.2, 0, 1.8), (0.9, 0.8, 3.6), mats["moss"]),
            box_part((0, 0, 3.8), (3.6, 1.1, 0.8), mats["stone"]),
        ]
    parts = [
        stone((0, 0, 0.22), (4.6, 4.2, 0.48), mats["moss"]),
        box_part((-1.25, 0.0, 1.85), (0.95, 0.85, 3.6), mats["stone"], (0.04, -0.05, 0.1)),
        box_part((1.25, 0.0, 1.85), (0.95, 0.85, 3.6), mats["stone"], (-0.04, 0.05, -0.1)),
        box_part((0.0, 0.0, 3.85), (3.8, 1.15, 0.78), mats["moss"], (0.0, 0.03, 0.0)),
    ]
    for i in range(4):
        a = i * math.tau / 4.0 + 0.5
        parts.append(timber((math.cos(a) * 1.4, math.sin(a) * 1.4, 2.8), (math.cos(a) * 2.2, math.sin(a) * 2.2, 0.2), 0.16, mats["oak"]))
    return parts


def _sig_skyspine_stones(mats, lod=False):
    if lod:
        return [box_part((math.cos(a) * 2.1, math.sin(a) * 1.8, 1.7), (0.7, 0.6, 3.4), mats["slate"]) for a in (-0.8, 0.0, 0.8)]
    parts = [stone((0, 0, 0.24), (5.2, 4.6, 0.52), mats["slate"])]
    for idx, a in enumerate((-1.1, -0.55, 0.0, 0.55, 1.1)):
        h = 3.9 if idx == 2 else 3.1 - abs(idx - 2) * 0.4
        parts.append(box_part((math.sin(a) * 2.2, math.cos(a) * 1.8, h * 0.5 + 0.2), (0.68, 0.52, h), mats["slate"], (0.05 * (idx - 2), 0.0, -a)))
    parts.append(box_part((0.0, 1.8, 3.95), (2.4, 0.65, 0.55), mats["stone"]))
    return parts


def _sig_caldera_vent(mats, lod=False):
    if lod:
        return [_cone((0, 0, 2.3), 2.3, 0.6, 4.6, 6, mats["basalt"]), stone((0, 0, 4.5), (1.1, 1.1, 0.5), mats["lava_core"])]
    parts = [
        _cone((0, 0, 2.2), 2.4, 0.72, 4.4, 8, mats["basalt"]),
        stone((0, 0, 0.35), (4.8, 4.4, 0.8), mats["char"], 0.2),
        stone((0, 0, 4.35), (1.35, 1.30, 0.55), mats["lava_core"], 0.0),
    ]
    for a in (0.2, 1.9, 3.6, 5.1):
        parts.append(timber((math.cos(a) * 0.6, math.sin(a) * 0.6, 4.1), (math.cos(a) * 1.8, math.sin(a) * 1.8, 0.4), 0.16, mats["lava_core"], True))
        parts.append(stone((math.cos(a + 0.5) * 2.1, math.sin(a + 0.5) * 2.1, 0.65), (0.7, 0.7, 1.3), mats["black"], a))
    return parts


def _sig_whalebone_jetty(mats, lod=False):
    if lod:
        return [box_part((0, 0, 0.45), (2.2, 4.8, 0.8), mats["oak"]), stone((0, 0.4, 2.3), (2.6, 2.4, 2.8), mats["bone"], detail=0)]
    parts = [box_part((0, 0.0, 0.10), (5.2, 5.4, 0.16), mats["water"]), box_part((0, -0.2, 0.48), (1.85, 4.8, 0.22), mats["oak"])]
    for y in (-2.0, -0.4, 1.2):
        for sx in (-0.75, 0.75):
            parts.append(timber((sx, y, 0.0), (sx, y, 0.85), 0.12, mats["bark"]))
    for y in (-0.8, 0.2, 1.2):
        for sx in (-1, 1):
            parts.append(timber((sx * 1.15, y, 0.45), (sx * 1.35, y, 2.05), 0.11, mats["bone"]))
            parts.append(timber((sx * 1.35, y, 2.05), (0.0, y, 3.05), 0.08, mats["bone"]))
    return parts


def _sig_ochre_amphitheatre(mats, lod=False):
    if lod:
        return [box_part((0, 0.8, 1.8), (4.8, 2.4, 3.6), mats["ochre"])]
    parts = [stone((0, -0.4, 0.18), (5.2, 4.6, 0.42), mats["ochre_band"])]
    for step, r, h in [(0, 2.4, 1.1), (1, 2.8, 2.1), (2, 3.2, 3.4)]:
        for i in range(-2, 3):
            a = i * 0.48
            parts.append(box_part((math.sin(a) * r, math.cos(a) * r * 0.75, h * 0.5), (1.25, 0.85, h), mats["ochre" if step % 2 == 0 else "ochre_band"], (0, 0, -a)))
    parts.append(box_part((0.0, 1.45, 2.1), (1.8, 0.12, 1.1), mats["ochre_bright"]))
    parts.append(stone((0.0, -0.5, 0.48), (1.1, 1.0, 0.65), mats["chalk"]))
    return parts


def _sig_mammoth_rib_pass(mats, lod=False):
    if lod:
        return [stone((-1.8, 0, 1.2), (1.6, 1.6, 2.4), mats["snow"]), stone((1.8, 0, 1.2), (1.6, 1.6, 2.4), mats["snow"]),
                box_part((0, 0, 3.2), (3.4, 0.8, 0.8), mats["bone"])]
    parts = [stone((-1.9, 0, 1.1), (1.8, 2.1, 2.2), mats["slate"]), stone((1.9, 0, 1.1), (1.8, 2.1, 2.2), mats["slate"]),
             stone((-1.9, 0, 2.05), (1.4, 1.6, 0.55), mats["snow"]), stone((1.9, 0, 2.05), (1.4, 1.6, 0.55), mats["snow"])]
    for sx in (-1, 1):
        parts.append(timber((sx * 1.45, 0, 1.2), (sx * 1.55, 0, 2.75), 0.16, mats["bone"]))
        parts.append(timber((sx * 1.55, 0, 2.75), (sx * 0.18, 0, 3.65), 0.12, mats["bone"]))
    return parts


def _sig_tarpit_graveyard(mats, lod=False):
    if lod:
        return [box_part((0, 0, 0.25), (4.6, 4.2, 0.45), mats["tar"]),
                timber((-1.4, 0, 0.2), (-0.4, 0, 2.4), 0.16, mats["bone"])]
    parts = [box_part((0, 0, 0.14), (4.6, 4.2, 0.24), mats["tar"]), stone((0, 0, 0.10), (5.4, 5.0, 0.20), mats["bog_peat"])]
    for a in (-0.9, -0.3, 0.4, 1.1, 2.5):
        parts.append(timber((math.cos(a) * 1.6, math.sin(a) * 1.4, 0.1), (math.cos(a) * 0.7, math.sin(a) * 0.6, 2.2), 0.12, mats["bone"]))
    parts.append(stone((0.35, -0.35, 0.42), (0.95, 1.05, 0.72), mats["bone"], 0.3))
    return parts


# --- 8 Smaller Landmark Category Archetypes ---
def _cat_megalith(mats, lod=False):
    if lod:
        return [box_part((0, 0, 1.6), (1.2, 0.9, 3.2), mats["stone"])]
    return [stone((0, 0, 0.2), (2.2, 2.0, 0.4), mats["moss"]),
            box_part((0, 0, 1.6), (1.15, 0.85, 3.1), mats["stone"], (0.06, -0.08, 0.2)),
            box_part((0, -0.42, 1.7), (0.55, 0.08, 0.75), mats["ochre_bright"])]


def _cat_giant_bones(mats, lod=False):
    if lod:
        return [stone((0, 0, 0.8), (2.4, 2.2, 1.5), mats["bone"], detail=0)]
    parts = [stone((0, 0, 0.45), (1.1, 1.25, 0.85), mats["bone"])]
    for y in (-0.5, 0.1, 0.7):
        for sx in (-1, 1):
            parts.append(timber((sx * 0.85, y, 0.1), (sx * 0.55, y, 1.55), 0.09, mats["bone"]))
    return parts


def _cat_hot_spring(mats, lod=False):
    if lod:
        return [box_part((0, 0, 0.25), (3.2, 3.0, 0.45), mats["water"])]
    parts = [box_part((0, 0, 0.18), (2.8, 2.6, 0.24), mats["water"])]
    for i in range(8):
        a = i * math.tau / 8.0
        parts.append(stone((math.cos(a) * 1.45, math.sin(a) * 1.35, 0.28), (0.85, 0.72, 0.48), mats["chalk"], a))
    return parts


def _cat_petrified_tree(mats, lod=False):
    if lod:
        return [timber((0, 0, 0), (0.2, 0, 3.2), 0.42, mats["petrified"])]
    return [stone((0, 0, 0.25), (1.9, 1.8, 0.55), mats["petrified"]),
            timber((0, 0, 0.2), (0.25, 0.1, 3.3), 0.44, mats["petrified"]),
            timber((0.1, 0, 2.1), (1.1, 0.2, 2.8), 0.18, mats["stone"])]


def _cat_waterfall_ledge(mats, lod=False):
    if lod:
        return [stone((0, 0.6, 1.5), (2.8, 1.8, 3.0), mats["stone"]), box_part((0, -0.4, 1.4), (1.2, 0.2, 2.6), mats["water"])]
    return [stone((0, 0.7, 1.4), (3.1, 1.8, 2.8), mats["stone"]),
            box_part((0, -0.25, 1.35), (1.15, 0.22, 2.6), mats["water"], (-0.15, 0, 0)),
            box_part((0, -1.1, 0.10), (2.4, 1.6, 0.14), mats["water"])]


def _cat_tar_pit(mats, lod=False):
    if lod:
        return [box_part((0, 0, 0.16), (2.8, 2.6, 0.25), mats["tar"])]
    return [stone((0, 0, 0.10), (3.2, 3.0, 0.20), mats["bog_peat"]),
            box_part((0, 0, 0.18), (2.5, 2.3, 0.14), mats["tar"]),
            timber((-0.6, 0.2, 0.1), (-0.2, 0.1, 1.15), 0.08, mats["bone"])]


def _cat_ochre_cliff(mats, lod=False):
    if lod:
        return [box_part((0, 0, 1.6), (3.2, 1.4, 3.2), mats["ochre"])]
    return [box_part((0, 0.2, 1.6), (3.2, 1.3, 3.2), mats["ochre"]),
            box_part((0, -0.48, 1.6), (1.6, 0.10, 1.2), mats["ochre_bright"]),
            stone((-1.2, -0.5, 0.4), (1.2, 1.0, 0.8), mats["ochre_band"])]


def _cat_vista_cairn(mats, lod=False):
    if lod:
        return [_cone((0, 0, 1.1), 1.0, 0.2, 2.2, 5, mats["slate"])]
    return [stone((0, 0, 0.25), (2.0, 1.9, 0.55), mats["slate"]),
            stone((0, 0, 0.85), (1.3, 1.2, 0.55), mats["stone"]),
            stone((0, 0, 1.45), (0.8, 0.75, 0.55), mats["chalk"]),
            timber((0, 0, 1.5), (0, 0, 2.55), 0.05, mats["oak"]),
            box_part((0.28, 0, 2.35), (0.55, 0.06, 0.35), mats["trim"])]


# --- 4 Regional Bone Caves ---
def _bone_cave(variant: str, mats, lod=False):
    wall_mat = {"temperate": mats["stone"], "highland": mats["slate"], "volcanic": mats["basalt"], "canyon_marsh": mats["ochre"]}[variant]
    trim_mat = {"temperate": mats["moss"], "highland": mats["snow"], "volcanic": mats["lava_core"], "canyon_marsh": mats["bog_peat"]}[variant]
    if lod:
        return [stone((0, 0.4, 1.45), (4.6, 3.4, 2.9), wall_mat, detail=0),
                box_part((0, -1.1, 0.9), (1.8, 0.4, 1.8), mats["tar"])]
    parts = [
        stone((-1.45, 0.3, 1.3), (2.2, 3.2, 2.6), wall_mat, 0.2),
        stone((1.45, 0.3, 1.3), (2.2, 3.2, 2.6), wall_mat, -0.2),
        stone((0.0, 0.55, 2.55), (4.2, 3.0, 1.4), trim_mat, 0.0),
        box_part((0.0, 0.2, 1.0), (1.85, 2.6, 2.0), mats["tar"]),
    ]
    # Guarding jaw/rib bone fangs flanking entrance
    for sx in (-1, 1):
        parts.append(timber((sx * 1.02, -0.95, 0.1), (sx * 0.72, -1.05, 1.95), 0.12, mats["bone"]))
        parts.append(stone((sx * 1.45, -1.15, 0.35), (0.85, 0.75, 0.65), mats["bone"]))
    return parts


SPECS = (
    [
        ("landmark_sig_twin_oak_ford_w4", _sig_twin_oak_ford, (5.8, 4.0, 5.2), True),
        ("landmark_sig_elder_megalith_w4", _sig_elder_megalith, (4.8, 4.4, 4.4), True),
        ("landmark_sig_skyspine_stones_w4", _sig_skyspine_stones, (5.2, 4.6, 4.4), True),
        ("landmark_sig_caldera_vent_w4", _sig_caldera_vent, (5.0, 4.8, 4.8), True),
        ("landmark_sig_whalebone_jetty_w4", _sig_whalebone_jetty, (5.2, 5.4, 3.2), True),
        ("landmark_sig_ochre_amphitheatre_w4", _sig_ochre_amphitheatre, (5.4, 4.8, 3.6), True),
        ("landmark_sig_mammoth_rib_pass_w4", _sig_mammoth_rib_pass, (5.4, 3.2, 3.8), True),
        ("landmark_sig_tarpit_graveyard_w4", _sig_tarpit_graveyard, (5.4, 5.0, 2.5), True),
    ]
    + [
        ("landmark_cat_megalith_w4", _cat_megalith, (2.4, 2.2, 3.3), False),
        ("landmark_cat_giant_bones_w4", _cat_giant_bones, (2.6, 2.4, 1.7), False),
        ("landmark_cat_hot_spring_w4", _cat_hot_spring, (3.6, 3.4, 0.8), False),
        ("landmark_cat_petrified_tree_w4", _cat_petrified_tree, (2.4, 2.2, 3.4), False),
        ("landmark_cat_waterfall_ledge_w4", _cat_waterfall_ledge, (3.2, 3.0, 3.0), False),
        ("landmark_cat_tar_pit_w4", _cat_tar_pit, (3.4, 3.2, 1.3), False),
        ("landmark_cat_ochre_cliff_w4", _cat_ochre_cliff, (3.6, 2.2, 3.3), False),
        ("landmark_cat_vista_cairn_w4", _cat_vista_cairn, (2.2, 2.0, 2.6), False),
    ]
    + [
        ("bone_cave_temperate_w4", lambda m, lod=False: _bone_cave("temperate", m, lod), (5.0, 3.8, 3.2), True),
        ("bone_cave_highland_w4", lambda m, lod=False: _bone_cave("highland", m, lod), (5.0, 3.8, 3.2), True),
        ("bone_cave_volcanic_w4", lambda m, lod=False: _bone_cave("volcanic", m, lod), (5.0, 3.8, 3.2), True),
        ("bone_cave_canyon_marsh_w4", lambda m, lod=False: _bone_cave("canyon_marsh", m, lod), (5.0, 3.8, 3.2), True),
    ]
)


def main() -> None:
    raw, glbs = A2_OUT / "raw", A2_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    for name, fn, col_sz, add_ref in SPECS:
        mats = reset()
        _add_mats(mats)
        join_and_rename(fn(mats, lod=False), "Stage_Main")
        join_and_rename(fn(mats, lod=True), "LOD_Far")
        c = box_part((0, 0, col_sz[2] * 0.5), col_sz, mats["stone"])
        c.name = "Collider-convcolonly"
        export_gltf(glbs / f"{name}.glb", animated=False)

        cam_dist = 7.4 if add_ref else 5.2
        cam_z = 3.6 if add_ref else 2.6
        tgt_z = 1.6 if add_ref else 1.15
        for sub, is_lod in [("main", False), ("lod", True)]:
            mats = reset()
            _add_mats(mats)
            bru.setup_render(width=400, height=300, samples=12)
            bru.add_gallery_lights_and_ground(ground_size=48.0)
            cam = bru.ensure_camera()
            join_and_rename(fn(mats, lod=is_lod), f"Prev_{sub}")
            if add_ref and not is_lod:
                bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.4, -2.1, 0.0))
            bru.render_to_file(cam, (cam_dist * 0.72, -cam_dist, cam_z), (0.0, 0.0, tgt_z), raw / f"{name}_{sub}.png", lens=36.0)

    print(f"Wave 4 A2 (20 GLBs + 40 renders) written to {A2_OUT}")


if __name__ == "__main__":
    main()
