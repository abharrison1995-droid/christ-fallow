"""Wave 5 Tier 1A: Monumental Multi-Rock Overhaul of 8 Signature Landmarks + Antler Beacon & Obsidian Cache.

Matches Wave 4b Caves & Wave 4c Shrines monumental multi-rock eerie style:
  - 18-34+ layered angular boulders per monument, cantilevered overhangs, bone/skull/rune accents
  - Walkable split colliders preserved on Twin-Oak Ford & Mammoth Rib-Pass
  - Emissive point lights (VentLight, BeaconLight, CacheLight) exported inside Stage_Main / Stage_Active

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w5_tier1_landmarks_and_anchors.py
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

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave5-monumental-overhaul" / "t1_landmarks"


def _add_mats(mats: dict) -> None:
    w4c._add_shrine_mats(mats)
    extra = {
        "oak_leaf": (0.16, 0.30, 0.12, 1.0),
        "water_shallow": (0.20, 0.48, 0.56, 0.78),
        "obsidian_glow": (0.48, 0.22, 0.90, 1.0),
        "obsidian_dark": (0.05, 0.04, 0.08, 1.0),
        "ochre_bright": (0.82, 0.28, 0.10, 1.0),
        "tar": (0.03, 0.03, 0.04, 1.0),
        "marsh_root": (0.15, 0.11, 0.07, 1.0),
    }
    for k, rgba in extra.items():
        m = make_flat_material(f"Mat_W5L_{k.title()}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if rgba[3] < 0.99:
            m.blend_method = "BLEND"
            bsdf.inputs["Alpha"].default_value = rgba[3]
        if k == "obsidian_glow":
            bsdf.inputs["Emission Color"].default_value = rgba
            bsdf.inputs["Emission Strength"].default_value = 1.8
        mats[k] = m


def _pt_light(name: str, parent: bpy.types.Object, loc, color, energy: float = 28.0, cutoff: float = 6.5) -> None:
    ld = bpy.data.lights.new(name, type="POINT")
    ld.color = color
    ld.energy = energy
    ld.use_custom_distance = True
    ld.cutoff_distance = cutoff
    lo = bpy.data.objects.new(name, ld)
    lo.parent = parent
    lo.matrix_world = Matrix.Translation(Vector(loc))
    bpy.context.scene.collection.objects.link(lo)


def _sig_twin_oak_ford(mats, lod=False):
    rng = random.Random(501)
    if lod:
        return [
            w4b._rock((-2.8, 0, 1.1), (2.2, 2.8, 2.2), mats["lime_dark"]),
            w4b._rock((2.8, 0, 1.1), (2.2, 2.8, 2.2), mats["lime_dark"]),
            timber((-2.4, 0, 0.8), (-1.2, 0, 4.8), 0.42, mats["dark_timber"]),
            timber((2.4, 0, 0.8), (1.2, 0, 4.8), 0.42, mats["dark_timber"]),
            w4b._rock((0, 0, 5.1), (6.0, 3.4, 2.4), mats["oak_leaf"]),
        ]
    parts = [box_part((0, 0, 0.06), (4.6, 5.2, 0.12), mats["water_shallow"])]
    for sx in (-1.0, 1.0):
        # 12 boulders per flanking mossy river cliff bank
        for bx, by, bz, sw, sd, sh, drk in [
            (2.8, -1.6, 0.55, 1.6, 1.8, 1.2, True), (3.1, 0.0, 0.85, 1.9, 2.2, 1.7, False),
            (2.9, 1.6, 0.70, 1.7, 1.9, 1.5, True), (3.8, -0.7, 0.50, 1.8, 1.7, 1.0, False),
            (3.7, 0.9, 0.60, 1.8, 1.8, 1.3, True), (2.5, -0.8, 1.45, 1.4, 1.6, 1.1, False),
            (2.6, 0.8, 1.40, 1.4, 1.5, 1.1, True), (2.2, -2.2, 0.35, 1.1, 1.1, 0.7, False),
        ]:
            m = mats["moss_cap"] if bz > 1.3 else (mats["lime_dark"] if drk else mats["lime_light"])
            parts.append(w4b._rock((sx * bx, by, bz), (sw, sd, sh), m, (rng.uniform(-0.2, 0.2), 0.1, rng.uniform(-0.8, 0.8)), detail=1))
        # Gnarled twisted oak trunk arching across stream + hanging roots
        parts.append(timber((sx * 2.75, 0.1, 0.8), (sx * 1.65, 0.05, 4.25), 0.42, mats["dark_timber"]))
        parts.append(timber((sx * 1.65, 0.05, 4.15), (sx * 0.2, 0.0, 5.05), 0.24, mats["dark_timber"]))
        parts.append(w4b._rock((sx * 2.15, -1.95, 0.40), (0.55, 0.62, 0.48), mats["bone_aged"], (0.1, 0.2 * sx, 0.4 * sx), detail=1))
    # Layered canopy + stepped cobble ford stones
    for cx, cy, cz, cs in [(-2.1, 0.2, 4.8, 3.2), (2.1, -0.2, 4.9, 3.3), (0.0, 0.0, 5.5, 3.0), (0.0, 0.9, 5.0, 2.4)]:
        parts.append(w4b._rock((cx, cy, cz), (cs * 1.2, cs, cs * 0.65), mats["oak_leaf"], (0.1, -0.1, cx), detail=1))
    for i in range(6):
        parts.append(w4b._rock((-1.4 + i * 0.56, -0.4 + (i % 2) * 0.8, 0.10), (0.78, 0.68, 0.18), mats["lime_light"], (0, 0, i)))
    return parts


def _sig_elder_megalith(mats, lod=False):
    rng = random.Random(502)
    if lod:
        return [box_part((-1.6, 0, 2.3), (1.3, 1.2, 4.6), mats["slate_light"]),
                box_part((1.6, 0, 2.3), (1.3, 1.2, 4.6), mats["slate_light"]),
                w4b._rock((0, 0, 4.8), (5.2, 2.2, 1.2), mats["moss_cap"])]
    parts = w4c._base_scree_ring(3.2, 2.7, 14, mats["lime_light"], mats["lime_dark"], rng)
    for sx in (-1.0, 1.0):
        for z, sz in [(0.9, (1.8, 1.7, 1.8)), (2.3, (1.45, 1.35, 1.6)), (3.6, (1.35, 1.35, 1.4))]:
            parts.append(w4b._rock((sx * 1.65, 0.0, z), sz, mats["slate_dark"] if z > 2 else mats["slate_light"], (0.08 * sx, -0.08, sx * 0.4), detail=1))
        for ry in (-1.3, 1.3):
            parts.append(timber((sx * 1.75, 0.2 * ry, 4.2), (sx * 2.55, 1.2 * ry, 0.25), 0.15, mats["dark_timber"]))
        parts.extend(w4b._curved_rib((sx * 2.1, -1.65, 0.2), (sx * 2.35, -1.75, 1.6), (sx * 1.55, -1.55, 2.5), 0.11, mats["bone_aged"]))
    # Cantilevered multi-stone brow lintel
    for lx, lsz, m in [(-1.3, (2.2, 1.9, 1.1), mats["slate_light"]), (1.3, (2.2, 1.9, 1.1), mats["slate_light"]), (0.0, (3.2, 2.3, 1.35), mats["moss_cap"])]:
        parts.append(w4b._rock((lx, 0.0, 4.75), lsz, m, (0.05, 0.0, lx * 0.2), detail=1))
    # Shadowy center hearth + glowing blood runes
    parts.append(w4b._rock((0.0, -0.3, 0.45), (1.45, 1.25, 0.72), mats["lime_dark"]))
    parts.extend(w4c._flame_cluster((0.0, -0.3, 0.78), mats, 1.15))
    parts.append(box_part((0.0, -1.15, 4.65), (1.1, 0.12, 0.48), mats["rune_glow"]))
    return parts


def _sig_skyspine_stones(mats, lod=False):
    rng = random.Random(503)
    if lod:
        parts = [w4b._rock((0, 0, 0.35), (6.8, 6.2, 0.7), mats["slate_dark"])]
        for a in (-1.2, -0.4, 0.4, 1.2):
            parts.append(box_part((math.sin(a) * 2.8, math.cos(a) * 2.4, 2.4), (0.9, 0.8, 4.8), mats["slate_light"], (0, 0, -a)))
        return parts
    parts = w4c._base_scree_ring(3.6, 3.2, 16, mats["slate_light"], mats["slate_dark"], rng)
    parts.append(w4b._rock((0.0, 0.0, 0.22), (6.0, 5.4, 0.44), mats["slate_dark"]))
    for i, a in enumerate((-1.25, -0.75, -0.25, 0.25, 0.75, 1.25, 2.6)):
        h = 4.9 if i in (2, 3) else (3.9 if i in (1, 4) else 3.1)
        px, py = math.sin(a) * 2.75, math.cos(a) * 2.35
        for st, zf in enumerate((0.22, 0.55, 0.86)):
            parts.append(w4b._rock((px, py, h * zf), (1.25 - st * 0.15, 1.10 - st * 0.12, h * 0.44),
                                   mats["snow_cap"] if st == 2 else (mats["slate_dark"] if st == 0 else mats["slate_light"]),
                                   (0.08 * (i - 3), -0.08, -a + st * 0.3), detail=1))
        if i in (1, 2, 3, 4):
            parts.append(box_part((math.sin(a) * 2.22, math.cos(a) * 1.90, h * 0.50), (0.38, 0.08, 0.58), mats["rune_glow"], (0, 0, -a)))
    # Top archway capstone spanning the central two spires
    parts.append(w4b._rock((0.0, 2.35, 5.25), (3.4, 1.6, 1.05), mats["snow_cap"], (0.04, 0.0, 0.0), detail=1))
    parts.append(w4b._rock((0.0, -0.4, 0.52), (1.7, 1.5, 0.78), mats["slate_dark"]))
    parts.extend(w4c._flame_cluster((0.0, -0.4, 0.88), mats, 1.15))
    return parts


def _sig_caldera_vent(mats, lod=False):
    rng = random.Random(504)
    if lod:
        return [w4b._rock((0, 0, 2.6), (5.6, 5.4, 5.2), mats["basalt_dark"]),
                w4b._rock((0, 0, 5.1), (1.8, 1.7, 0.8), mats["shrine_ember"])]
    parts = w4c._base_scree_ring(3.2, 3.0, 14, mats["basalt_mid"], mats["basalt_dark"], rng)
    # 18 stacked columnar basalt spire rocks tapering up to a cracked molten chimney
    for layer, (rad, z, sc, n) in enumerate([(2.1, 1.1, 1.6, 8), (1.45, 2.5, 1.45, 6), (0.95, 3.9, 1.25, 5)]):
        for i in range(n):
            a = i * math.tau / n + layer * 0.4
            parts.append(w4b._rock((math.cos(a) * rad, math.sin(a) * rad, z), (sc, sc * 0.95, sc * 1.35),
                                   mats["basalt_dark"] if i % 2 else mats["basalt_mid"], (0.15, -0.1, a), detail=1))
    parts.append(w4b._rock((0.0, 0.0, 4.95), (2.1, 2.0, 0.75), mats["shrine_ember"], detail=0))
    parts.extend(w4c._flame_cluster((0.0, 0.0, 5.15), mats, 1.3))
    for i in range(6):
        a = i * math.tau / 6.0 + 0.25
        parts.append(w4b._stalactite((math.cos(a) * 1.15, math.sin(a) * 1.15, 5.35), 0.34, 1.55, mats["obsidian_dark"], up=True))
    for i in range(3):
        a = -2.2 + i * 1.4
        parts.append(timber((math.cos(a) * 0.9, math.sin(a) * 0.9, 4.6), (math.cos(a) * 2.6, math.sin(a) * 2.6, 0.45), 0.22, mats["shrine_ember"], True))
    return parts


def _sig_whalebone_jetty(mats, lod=False):
    rng = random.Random(505)
    if lod:
        return [w4b._rock((0, 0.8, 0.9), (6.4, 5.6, 1.6), mats["slate_dark"]),
                w4b._rock((0, -0.4, 2.8), (3.6, 4.2, 2.6), mats["bone_aged"])]
    parts = [box_part((0, -0.4, 0.08), (7.0, 6.8, 0.14), mats["water_shallow"])]
    # Layered rocky coastal breakwater & tide-washed scree (18 boulders)
    for sx in (-1.0, 1.0):
        for bx, by, bz, sw, sd, sh in [
            (2.2, -1.8, 0.45, 1.7, 1.8, 0.95), (2.6, 0.2, 0.75, 2.1, 2.2, 1.5),
            (2.3, 1.8, 1.05, 2.2, 2.0, 2.1), (3.4, -0.4, 0.50, 1.8, 2.1, 1.0),
            (1.6, 2.4, 1.35, 2.0, 1.9, 2.4),
        ]:
            parts.append(w4b._rock((sx * bx, by, bz), (sw, sd, sh), mats["moss_cap"] if bz > 1.2 else mats["slate_dark"], (0.1, 0.2 * sx, bx), detail=1))
    parts.append(box_part((0.0, -0.3, 0.62), (2.4, 5.6, 0.26), mats["dark_timber"]))
    for y in (-2.4, -1.0, 0.4, 1.8):
        for sx in (-0.95, 0.95):
            parts.append(timber((sx, y, 0.0), (sx, y, 1.05), 0.14, mats["dark_timber"]))
    for y in (-1.2, 0.0, 1.2):
        for sx in (-1, 1):
            parts.extend(w4b._curved_rib((sx * 1.45, y, 0.6), (sx * 1.75, y, 2.55), (sx * 0.12, y, 3.85), 0.13, mats["bone_aged"]))
    parts.append(w4b._rock((0.0, 2.1, 1.0), (1.35, 1.25, 0.85), mats["slate_light"]))
    parts.extend(w4c._flame_cluster((0.0, 2.1, 1.38), mats, 1.05))
    return parts


def _sig_ochre_amphitheatre(mats, lod=False):
    rng = random.Random(506)
    if lod:
        return [w4b._rock((0, 1.2, 2.2), (6.6, 3.6, 4.4), mats["ochre_light"]),
                w4b._rock((0, -0.6, 0.4), (5.2, 4.4, 0.8), mats["ochre_dark"])]
    parts = w4c._base_scree_ring(3.6, 3.2, 14, mats["ochre_light"], mats["ochre_dark"], rng)
    # Stratified red-ochre horseshoe cliff walls (18 boulders)
    for tier, (rad, h_base, sz_z) in enumerate([(2.6, 0.85, 1.7), (3.1, 2.05, 2.1), (3.5, 3.35, 2.2)]):
        for i in range(-3, 4):
            a = i * 0.36
            m = mats["ochre_dark"] if (tier + i) % 2 else mats["ochre_light"]
            parts.append(w4b._rock((math.sin(a) * rad, math.cos(a) * rad * 0.78 + 0.5, h_base), (1.75, 1.45, sz_z), m, (0.08, -0.05, -a), detail=1))
    parts.append(box_part((0.0, 1.85, 2.55), (2.4, 0.14, 1.35), mats["ochre_bright"]))
    parts.append(w4b._rock((0.0, -0.65, 0.52), (1.85, 1.55, 0.88), mats["ochre_dark"]))
    parts.extend(w4c._flame_cluster((0.0, -0.65, 0.92), mats, 1.2))
    for sx in (-1.35, 1.35):
        parts.append(w4b._rock((sx, -1.65, 0.40), (0.62, 0.72, 0.52), mats["bone_aged"], (0.1, 0.2 * sx, 0.4 * sx), detail=1))
    return parts


def _sig_mammoth_rib_pass(mats, lod=False):
    rng = random.Random(507)
    if lod:
        return [w4b._rock((-2.8, 0, 2.1), (2.8, 3.2, 4.2), mats["snow_cap"]),
                w4b._rock((2.8, 0, 2.1), (2.8, 3.2, 4.2), mats["snow_cap"]),
                box_part((0, 0, 4.3), (5.2, 1.2, 1.1), mats["bone_aged"])]
    parts = []
    # Twin snow-capped alpine granite crag towers (14 boulders per side) flanking walkable 3.4m pass
    for sx in (-1.0, 1.0):
        for bx, by, bz, sw, sd, sh, drk in [
            (2.8, -1.5, 0.85, 2.0, 2.0, 1.7, True), (3.1, 0.1, 1.25, 2.4, 2.6, 2.5, False),
            (2.9, 1.7, 1.05, 2.1, 2.2, 2.1, True), (4.2, 0.0, 0.85, 2.2, 2.6, 1.7, True),
            (2.7, -0.3, 2.65, 2.1, 2.3, 1.9, False), (2.9, 0.8, 3.55, 2.2, 2.2, 1.6, False),
            (2.4, -0.2, 4.35, 1.8, 1.8, 1.2, True),
        ]:
            m = mats["snow_cap"] if bz > 3.2 else (mats["slate_dark"] if drk else mats["slate_light"])
            parts.append(w4b._rock((sx * bx, by, bz), (sw, sd, sh), m, (rng.uniform(-0.2, 0.2), 0.1, rng.uniform(-0.5, 0.5)), detail=1))
        # Twin sweeping giant mammoth tusks spanning above walkable pass
        for ry in (-0.85, 0.85):
            parts.extend(w4b._curved_rib((sx * 2.1, ry, 2.2), (sx * 2.35, ry, 4.25), (sx * 0.22, ry, 5.25), 0.17, mats["bone_aged"]))
        parts.append(box_part((sx * 1.95, -2.15, 0.85), (0.55, 0.45, 1.7), mats["slate_ward"], (0.08, -0.1 * sx, 0.2 * sx)))
    return parts


def _sig_tarpit_graveyard(mats, lod=False):
    rng = random.Random(508)
    if lod:
        return [box_part((0, 0, 0.2), (6.0, 5.6, 0.36), mats["tar"]),
                w4b._rock((-2.4, 0.8, 1.1), (2.2, 2.6, 2.2), mats["mire_cap"]),
                timber((-1.8, 0, 0.2), (-0.4, 0, 3.2), 0.18, mats["bone_aged"])]
    parts = [box_part((0, 0, 0.14), (6.2, 5.8, 0.26), mats["tar"])]
    parts.extend(_base_scree_ring_tar := w4c._base_scree_ring(3.2, 3.0, 18, mats["mire_cap"], mats["tar"], rng))
    # Jutting half-sunken giant mammoth ribs, skull island & gnarled bog deadwood
    for a in (-1.2, -0.45, 0.35, 1.15, 2.1, 2.85):
        parts.extend(w4b._curved_rib(
            (math.cos(a) * 2.25, math.sin(a) * 2.05, 0.08),
            (math.cos(a) * 1.85, math.sin(a) * 1.65, 1.65),
            (math.cos(a) * 0.75, math.sin(a) * 0.65, 2.95),
            0.135, mats["bone_aged"],
        ))
    parts.append(w4b._rock((0.4, -0.3, 0.65), (1.35, 1.55, 1.15), mats["bone_aged"], (0.15, 0.2, -0.4), detail=1))
    for rx in (-2.4, 2.5):
        parts.append(timber((rx, 1.8, 0.2), (rx * 0.85, 1.1, 2.85), 0.14, mats["marsh_root"]))
    return parts


# --- Tier 1A Anchors: Antler Beacon & Obsidian Cache ---
def _antler_beacon_w5(mats, lod=False):
    rng = random.Random(509)
    if lod:
        return [w4b._rock((0, 0, 0.85), (2.8, 2.6, 1.7), mats["lime_dark"]),
                timber((0, 0, 0.8), (0, 0, 4.1), 0.22, mats["dark_timber"]),
                box_part((0, 0, 3.8), (2.4, 0.4, 1.1), mats["bone_aged"])]
    parts = w4c._base_scree_ring(1.65, 1.55, 10, mats["lime_light"], mats["lime_dark"], rng)
    for layer, (rad, z, sc, n) in enumerate([(0.95, 0.75, 1.05, 5), (0.45, 1.35, 0.95, 3)]):
        for i in range(n):
            a = i * math.tau / n + layer * 0.5
            parts.append(w4b._rock((math.cos(a) * rad, math.sin(a) * rad, z), (sc, sc * 0.95, sc * 0.85), mats["slate_dark"] if i % 2 else mats["lime_light"], (0.1, -0.1, a), detail=1))
    parts.append(timber((0, 0, 0.7), (0.04, 0.0, 3.95), 0.18, mats["dark_timber"]))
    parts.append(w4b._rock((0.0, -0.12, 3.25), (0.72, 0.78, 0.65), mats["bone_aged"], (0.12, 0.0, 0.0), detail=1))
    for sx in (-1.0, 1.0):
        parts.extend(w4b._curved_rib((sx * 0.16, -0.05, 3.55), (sx * 0.95, 0.0, 4.15), (sx * 1.45, -0.1, 4.75), 0.075, mats["bone_aged"]))
        parts.append(timber((sx * 0.68, 0.0, 3.95), (sx * 0.82, 0.18, 4.55), 0.048, mats["bone_aged"]))
    parts.append(box_part((0.0, -0.28, 2.35), (0.55, 0.10, 0.82), mats["trim"]))
    parts.append(w4b._rock((0.0, -1.35, 0.35), (0.95, 0.85, 0.52), mats["slate_dark"]))
    parts.extend(w4c._flame_cluster((0.0, -1.35, 0.58), mats, 0.85))
    return parts


def _obsidian_cache_w5(state: str, mats, lod=False):
    rng = random.Random(510)
    if lod:
        if state == "spent":
            return [w4b._rock((0, 0, 0.35), (3.4, 3.2, 0.7), mats["basalt_dark"])]
        return [w4b._rock((0, 0, 1.0), (3.6, 3.4, 2.0), mats["obsidian_dark"]),
                w4b._stalactite((0, 0, 1.7), 0.45, 2.1, mats["obsidian_glow"], up=True)]
    parts = w4c._base_scree_ring(1.95, 1.85, 12, mats["basalt_mid"], mats["basalt_dark"], rng)
    # Cracked jagged basalt outcrop crater (8 rocks)
    for i in range(8):
        a = i * math.tau / 8.0
        parts.append(w4b._rock((math.cos(a) * 1.25, math.sin(a) * 1.15, 0.72), (1.15, 1.05, 1.25),
                               mats["basalt_dark"] if i % 2 else mats["basalt_mid"], (0.15, -0.2, a), detail=1))
    if state == "spent":
        parts.append(w4b._rock((0, 0, 0.34), (1.75, 1.65, 0.44), mats["char_wood"]))
        for i in range(5):
            a = i * 1.25
            parts.append(w4b._rock((math.cos(a) * 0.75, math.sin(a) * 0.65, 0.38), (0.36, 0.32, 0.24), mats["obsidian_dark"], (0.2, 0.2, a)))
        return parts
    # Jagged glowing purple-obsidian crystal cluster erupting from center fissure
    parts.append(w4c._spire((0.0, 0.0, 1.25), 0.48, 2.25, mats["obsidian_glow"], up=True))
    parts.append(w4c._spire((-0.48, 0.28, 0.95), 0.34, 1.65, mats["obsidian_dark"], up=True))
    parts.append(w4c._spire((0.52, -0.24, 0.92), 0.32, 1.55, mats["obsidian_glow"], up=True))
    parts.append(w4c._spire((-0.24, -0.45, 0.80), 0.28, 1.35, mats["obsidian_dark"], up=True))
    return parts


SIG_SPECS = [
    ("landmark_sig_twin_oak_ford_w5", _sig_twin_oak_ford, (7.4, 5.6, 5.8), True, None),
    ("landmark_sig_elder_megalith_w5", _sig_elder_megalith, (6.2, 5.2, 5.4), False, ("ElderLight", (0.0, -0.3, 1.6), (1.0, 0.45, 0.14))),
    ("landmark_sig_skyspine_stones_w5", _sig_skyspine_stones, (7.0, 6.2, 5.6), False, ("SkyspineLight", (0.0, -0.4, 1.6), (1.0, 0.45, 0.14))),
    ("landmark_sig_caldera_vent_w5", _sig_caldera_vent, (6.4, 6.0, 6.0), False, ("VentLight", (0.0, 0.0, 5.8), (1.0, 0.35, 0.08))),
    ("landmark_sig_whalebone_jetty_w5", _sig_whalebone_jetty, (6.8, 6.6, 4.0), False, ("JettyLight", (0.0, 2.1, 2.1), (1.0, 0.50, 0.16))),
    ("landmark_sig_ochre_amphitheatre_w5", _sig_ochre_amphitheatre, (7.0, 6.2, 4.6), False, ("OchreLight", (0.0, -0.65, 1.7), (1.0, 0.45, 0.12))),
    ("landmark_sig_mammoth_rib_pass_w5", _sig_mammoth_rib_pass, (8.2, 5.2, 5.5), True, None),
    ("landmark_sig_tarpit_graveyard_w5", _sig_tarpit_graveyard, (6.6, 6.2, 3.2), False, None),
]


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    for skey, fn, col_sz, split_walkable, lspec in SIG_SPECS:
        mats = reset()
        _add_mats(mats)
        main_obj = join_and_rename(fn(mats, lod=False), "Stage_Main")
        if lspec:
            _pt_light(lspec[0], main_obj, lspec[1], lspec[2], energy=32.0, cutoff=7.0)
        join_and_rename(fn(mats, lod=True), "LOD_Far")
        if split_walkable:
            # Leave 3.4m center ford/pass open!
            box_part((-3.3, 0, col_sz[2] * 0.5), (2.4, col_sz[1], col_sz[2]), mats["lime_dark"]).name = "Collider_Left-convcolonly"
            box_part((3.3, 0, col_sz[2] * 0.5), (2.4, col_sz[1], col_sz[2]), mats["lime_dark"]).name = "Collider_Right-convcolonly"
        else:
            box_part((0, 0, col_sz[2] * 0.5), col_sz, mats["lime_dark"]).name = "Collider-convcolonly"
        export_gltf(glbs / f"{skey}.glb", animated=False, lights=(lspec is not None))

        for view, cam_loc, tgt, lens in [
            ("main", (8.2, -9.8, 5.2), (-0.3, 0.0, 2.1), 34.0),
            ("fpv", (0.4, -7.8, 1.55), (-0.2, 0.2, 2.2), 28.0),
        ]:
            mats = reset()
            _add_mats(mats)
            bru.setup_render(width=440, height=310, samples=12)
            w4b._setup_eerie_dusk_lighting(ground_size=70.0)
            cam = bru.ensure_camera()
            prev = join_and_rename(fn(mats, lod=False), f"Prev_{view}")
            if lspec:
                _pt_light(lspec[0], prev, lspec[1], lspec[2], energy=32.0, cutoff=7.0)
            bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.9, -2.9, 0.0))
            bru.render_to_file(cam, cam_loc, tgt, raw / f"{skey}_{view}.png", lens=lens)

    # Antler Beacon
    mats = reset()
    _add_mats(mats)
    bobj = join_and_rename(_antler_beacon_w5(mats, lod=False), "Stage_Main")
    _pt_light("BeaconLight", bobj, (0.0, -1.35, 1.4), (1.0, 0.45, 0.14), energy=26.0)
    join_and_rename(_antler_beacon_w5(mats, lod=True), "LOD_Far")
    box_part((0, 0, 2.3), (3.2, 3.0, 4.6), mats["lime_dark"]).name = "Collider-convcolonly"
    export_gltf(glbs / "antler_beacon_w5.glb", animated=False, lights=True)

    mats = reset()
    _add_mats(mats)
    bru.setup_render(width=440, height=310, samples=12)
    w4b._setup_eerie_dusk_lighting(ground_size=50.0)
    cam = bru.ensure_camera()
    prev = join_and_rename(_antler_beacon_w5(mats, lod=False), "Prev_Beacon")
    _pt_light("BeaconLight", prev, (0.0, -1.35, 1.4), (1.0, 0.45, 0.14), energy=26.0)
    bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.1, -1.6, 0.0))
    bru.render_to_file(cam, (5.2, -6.4, 3.6), (-0.2, 0.0, 1.75), raw / "antler_beacon_w5_main.png", lens=34.0)

    # Obsidian Cache (Active / Spent)
    mats = reset()
    _add_mats(mats)
    cact = join_and_rename(_obsidian_cache_w5("active", mats, lod=False), "Stage_Active")
    _pt_light("CacheLight", cact, (0.0, 0.0, 2.1), (0.62, 0.30, 1.0), energy=26.0)
    join_and_rename(_obsidian_cache_w5("spent", mats, lod=False), "Stage_Spent")
    join_and_rename(_obsidian_cache_w5("active", mats, lod=True), "LOD_Far")
    box_part((0, 0, 1.15), (3.6, 3.4, 2.3), mats["basalt_dark"]).name = "Collider-convcolonly"
    export_gltf(glbs / "obsidian_cache_w5_stages.glb", animated=False, lights=True)

    for st in ("active", "spent"):
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=440, height=310, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=50.0)
        cam = bru.ensure_camera()
        prev = join_and_rename(_obsidian_cache_w5(st, mats, lod=False), f"Cache_{st}")
        if st == "active":
            _pt_light("CacheLight", prev, (0.0, 0.0, 2.1), (0.62, 0.30, 1.0), energy=26.0)
            bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.2, -1.5, 0.0))
        bru.render_to_file(cam, (4.8, -5.8, 3.2), (-0.2 if st == "active" else 0.0, 0.0, 0.95), raw / f"obsidian_cache_w5_{st}.png", lens=34.0)

    print(f"Wave 5 Tier 1A (10 GLBs + 19 renders) written to {OUT_DIR}")


if __name__ == "__main__":
    main()
