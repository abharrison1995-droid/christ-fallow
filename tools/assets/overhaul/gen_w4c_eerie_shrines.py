"""Wave 4c Revision: Eerie Monumental Multi-Rock Shrines Matching Wave 4b Caves Style.

Redoes all 6 Shrines (3 Bone Shrines + 3 Pagan Ritual Sites) with:
  - Rich angular multi-rock masonry (~22-32 faceted boulders per shrine)
  - Monumental sinister scale (~4.4-6.4m wide x 4.0-5.0m tall dwarfing a 1.85m tribesman)
  - Eerie bone arches, stacked skulls, jagged stone teeth, blood-ochre runes & dark hanging wards
  - Moody dusk raking lighting + warm glowing ShrineLight point light inside Stage_Armed
  - Full contract per GLB: Stage_Armed (+ ShrineLight), Stage_Dormant, Stage_Spent, LOD_Far, Collider-convcolonly

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w4c_eerie_shrines.py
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
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave4c-shrines-rev"


def _add_shrine_mats(mats: dict) -> None:
    w4b._add_cave_mats(mats)
    extra = {
        "shrine_ember": (0.95, 0.24, 0.03, 1.0),
        "shrine_flame": (1.0, 0.56, 0.10, 1.0),
        "dark_timber": (0.11, 0.07, 0.045, 1.0),
        "char_wood": (0.05, 0.04, 0.04, 1.0),
        "rune_glow": (0.86, 0.16, 0.06, 1.0),
    }
    for k, rgba in extra.items():
        m = make_flat_material(f"Mat_Shrine_{k.title()}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if k in ("shrine_ember", "shrine_flame"):
            bsdf.inputs["Emission Color"].default_value = rgba
            bsdf.inputs["Emission Strength"].default_value = 2.4 if k == "shrine_flame" else 1.5
        elif k == "rune_glow":
            bsdf.inputs["Emission Color"].default_value = rgba
            bsdf.inputs["Emission Strength"].default_value = 0.65
        mats[k] = m


def _rock(pos, dims, mat, rot=(0.0, 0.0, 0.0), detail=0):
    return w4b._rock(pos, dims, mat, rot, detail=detail)


def _spire(pos, r: float, h: float, mat, up: bool = True):
    return w4b._stalactite(pos, r, h, mat, up=up)


def _flame_cluster(pos, mats: dict, scale: float = 1.0) -> list[bpy.types.Object]:
    cx, cy, cz = pos
    return [
        _rock((cx, cy, cz + 0.14 * scale), (0.58 * scale, 0.56 * scale, 0.34 * scale), mats["shrine_ember"], (0.1, 0.2, 0.4), detail=0),
        _spire((cx, cy, cz + 0.42 * scale), 0.22 * scale, 0.62 * scale, mats["shrine_flame"], up=True),
        _spire((cx - 0.14 * scale, cy + 0.08 * scale, cz + 0.34 * scale), 0.15 * scale, 0.44 * scale, mats["shrine_ember"], up=True),
        _spire((cx + 0.14 * scale, cy - 0.06 * scale, cz + 0.32 * scale), 0.14 * scale, 0.40 * scale, mats["shrine_ember"], up=True),
    ]


def _base_scree_ring(radius_x: float, radius_y: float, count: int, m_pri, m_drk, rng: random.Random) -> list[bpy.types.Object]:
    parts = []
    for i in range(count):
        a = i * math.tau / count + rng.uniform(-0.14, 0.14)
        rx = math.cos(a) * radius_x * rng.uniform(0.85, 1.08)
        ry = math.sin(a) * radius_y * rng.uniform(0.85, 1.08)
        sz = (rng.uniform(0.85, 1.55), rng.uniform(0.80, 1.45), rng.uniform(0.42, 0.95))
        rot = (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), rng.uniform(-1.0, 1.0))
        parts.append(_rock((rx, ry, sz[2] * 0.38), sz, m_drk if i % 2 else m_pri, rot, detail=rng.choice((0, 1))))
    return parts


# ==============================================================================
# 1. Bone Shrine 1: Great Ossuary Cairn (~5.0m x 4.4m)
# ==============================================================================
def _bone_ossuary_cairn(state: str, mats: dict, lod: bool = False):
    rng = random.Random(701)
    if lod:
        if state == "spent":
            return [_rock((0, 0, 0.35), (4.4, 4.0, 0.7), mats["lime_dark"])]
        return [_rock((0, 0.2, 1.6), (4.6, 4.2, 3.2), mats["lime_light"]),
                _rock((0, 0.2, 3.3), (2.2, 2.0, 1.5), mats["bone_aged"])]

    parts = _base_scree_ring(2.35, 2.15, 12, mats["lime_light"], mats["lime_dark"], rng)
    if state == "spent":
        for i in range(7):
            a = i * 0.95
            parts.append(_rock((math.cos(a) * 1.1, math.sin(a) * 0.9, 0.38), (1.35, 1.15, 0.72), mats["char_wood"] if i % 2 else mats["lime_dark"], (0.2, 0.3, a)))
            parts.append(timber((math.cos(a) * 0.8, math.sin(a) * 0.8, 0.14), (math.cos(a + 0.7) * 1.9, math.sin(a + 0.7) * 1.7, 0.28), 0.09, mats["bone_aged"], True))
        return parts

    # Tiered multi-rock ossuary mound (14 stacked boulders)
    for layer, (rad, z, sc, n) in enumerate([(1.45, 0.85, 1.35, 7), (0.85, 1.75, 1.25, 5), (0.30, 2.55, 1.35, 2)]):
        for i in range(n):
            a = i * math.tau / n + layer * 0.45
            m = mats["moss_cap"] if (layer == 2 or i % 3 == 0) else (mats["lime_dark"] if i % 2 else mats["lime_light"])
            parts.append(_rock((math.cos(a) * rad, math.sin(a) * rad + 0.2, z), (sc * 1.2, sc * 1.1, sc * 0.92), m, (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), a), detail=1))

    # Ribcage crown arching above mound (6 giant mammoth ribs + central giant skull)
    for i in range(6):
        a = i * math.tau / 6.0
        parts.extend(w4b._curved_rib(
            (math.cos(a) * 1.15, math.sin(a) * 1.15 + 0.2, 1.4),
            (math.cos(a) * 1.48, math.sin(a) * 1.48 + 0.2, 2.95),
            (math.cos(a) * 0.55, math.sin(a) * 0.55 + 0.2, 4.05),
            0.11, mats["bone_aged"],
        ))
    parts.append(_rock((0.0, -0.05, 3.15), (1.05, 1.25, 0.95), mats["bone_aged"], (0.12, 0.0, 0.0), detail=1))
    # Front stone altar slab + scattered skulls
    parts.append(_rock((0.0, -1.65, 0.52), (1.45, 1.05, 0.82), mats["lime_dark"], (0.05, 0.0, 0.0)))
    for sx in (-1.05, 1.05):
        parts.append(_rock((sx, -1.95, 0.34), (0.56, 0.64, 0.48), mats["bone_aged"], (0.1, 0.2 * sx, 0.4 * sx), detail=1))
    if state == "armed":
        parts.extend(_flame_cluster((0.0, -1.65, 0.88), mats, 1.1))
        parts.append(box_part((0.0, -0.65, 3.35), (0.72, 0.10, 0.72), mats["trim"], (0.0, math.pi / 4, 0.0)))
        parts.append(box_part((0.0, -2.08, 0.56), (0.52, 0.08, 0.36), mats["rune_glow"]))
    else:
        parts.append(_rock((0.0, -1.65, 0.90), (0.65, 0.60, 0.26), mats["char_wood"]))
    return parts


# ==============================================================================
# 2. Bone Shrine 2: Mammoth Rib Sanctum (~5.8m x 4.6m)
# ==============================================================================
def _bone_rib_sanctum(state: str, mats: dict, lod: bool = False):
    rng = random.Random(702)
    if lod:
        if state == "spent":
            return [_rock((0, 0, 0.35), (5.0, 4.0, 0.7), mats["slate_dark"])]
        return [_rock((-2.0, 0, 1.8), (1.8, 3.2, 3.6), mats["slate_light"]),
                _rock((2.0, 0, 1.8), (1.8, 3.2, 3.6), mats["slate_light"]),
                _rock((0, 0, 4.0), (4.6, 2.8, 1.6), mats["bone_aged"])]

    parts = _base_scree_ring(2.75, 2.15, 12, mats["slate_light"], mats["slate_dark"], rng)
    if state == "spent":
        for sx in (-1.8, 1.8):
            parts.append(_rock((sx, 0.2, 0.55), (1.9, 2.4, 1.1), mats["slate_dark"], (0.1, 0.2, sx * 0.4)))
        for i in range(6):
            parts.append(timber((-1.8 + i * 0.65, -0.5, 0.15), (-1.1 + i * 0.55, 0.9, 0.42), 0.12, mats["bone_aged"], True))
        parts.append(_rock((0, 0, 0.32), (1.6, 1.4, 0.55), mats["char_wood"]))
        return parts

    # Twin multi-rock buttress piers (8 boulders each side)
    for sx in (-1.0, 1.0):
        pier_specs = [
            (1.95, -0.95, 0.75, 1.6, 1.5, 1.5, True),
            (2.15, 0.35, 1.05, 1.8, 1.9, 2.1, False),
            (1.95, 1.35, 1.25, 1.7, 1.6, 2.5, True),
            (2.65, -0.15, 0.65, 1.5, 2.0, 1.3, False),
            (1.95, 0.15, 2.25, 1.6, 2.2, 1.4, False),
            (1.65, 0.85, 2.85, 1.4, 1.6, 1.2, True),
        ]
        for bx, by, bz, xw, yw, zw, drk in pier_specs:
            parts.append(_rock((sx * bx, by, bz), (xw, yw, zw), mats["slate_dark"] if drk else mats["slate_light"], (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), rng.uniform(-0.5, 0.5)), detail=1))
        # Vaulted mammoth ribs arching from piers to central apex
        for ry in (-1.05, 0.0, 1.05):
            parts.extend(w4b._curved_rib(
                (sx * 1.95, ry, 1.55),
                (sx * 2.05, ry, 3.45),
                (sx * 0.22, ry, 4.55),
                0.135, mats["bone_aged"],
            ))
    # Rear rock backrest + central stepped stone altar
    parts.append(_rock((0.0, 1.45, 1.35), (3.4, 1.6, 2.7), mats["moss_cap"], (0.08, 0.0, 0.0), detail=1))
    parts.append(_rock((0.0, -0.35, 0.48), (1.75, 1.55, 0.85), mats["slate_dark"], (0.0, 0.0, 0.2)))
    if state == "armed":
        parts.extend(_flame_cluster((0.0, -0.35, 0.86), mats, 1.2))
        parts.append(box_part((0.0, -0.25, 3.65), (0.82, 0.12, 0.82), mats["trim"], (0.0, math.pi / 4, 0.0)))
    else:
        parts.append(_rock((0.0, -0.35, 0.88), (0.72, 0.68, 0.28), mats["char_wood"]))
    return parts


# ==============================================================================
# 3. Bone Shrine 3: Pale Skull-Spire Monolith (~4.4m x 5.0m)
# ==============================================================================
def _bone_skull_spire(state: str, mats: dict, lod: bool = False):
    rng = random.Random(703)
    if lod:
        if state == "spent":
            return [_rock((0, 0, 0.35), (3.8, 3.6, 0.7), mats["basalt_dark"])]
        return [_rock((0, 0, 1.0), (3.4, 3.2, 2.0), mats["basalt_mid"]),
                timber((0, 0, 1.0), (0, 0, 4.9), 0.32, mats["bone_aged"])]

    parts = _base_scree_ring(2.05, 1.95, 11, mats["basalt_mid"], mats["basalt_dark"], rng)
    if state == "spent":
        parts.append(_rock((0, 0, 0.45), (2.2, 2.0, 0.85), mats["basalt_dark"]))
        parts.append(timber((-1.8, -0.4, 0.22), (1.9, 0.6, 0.45), 0.24, mats["char_wood"], True))
        for sx in (-0.8, 0.9):
            parts.append(_rock((sx, -0.8, 0.36), (0.68, 0.74, 0.56), mats["bone_aged"], detail=1))
        return parts

    # Stacked dark basalt crag podium (10 rocks)
    for i in range(8):
        a = i * math.tau / 8.0
        parts.append(_rock((math.cos(a) * 1.15, math.sin(a) * 1.05, 0.95 + (i % 2) * 0.35), (1.35, 1.25, 1.45), mats["basalt_dark"] if i % 2 else mats["basalt_mid"], (0.1, -0.1, a), detail=1))
    parts.append(_rock((0.0, 0.0, 1.65), (1.65, 1.55, 1.35), mats["basalt_mid"]))
    # Towering gnarled central totem spire + 3 giant stacked skulls + sweeping antlers
    parts.append(timber((0.0, 0.0, 0.4), (0.08, -0.05, 4.85), 0.26, mats["dark_timber" if state == "armed" else "char_wood"]))
    for sz_z, sz_s in [(2.65, 0.95), (3.45, 0.82), (4.20, 0.75)]:
        parts.append(_rock((0.04, -0.18, sz_z), (sz_s, sz_s * 1.08, sz_s * 0.88), mats["bone_aged"], (0.12, 0.0, 0.0), detail=1))
    for sx in (-1.0, 1.0):
        parts.extend(w4b._curved_rib((sx * 0.22, -0.1, 4.15), (sx * 1.05, -0.15, 4.65), (sx * 1.42, -0.22, 5.15), 0.085, mats["bone_aged"]))
        parts.extend(w4b._curved_rib((sx * 1.55, -0.95, 0.15), (sx * 1.75, -0.95, 1.35), (sx * 1.25, -0.95, 2.25), 0.09, mats["bone_aged"]))
    # Front hearth pit
    parts.append(_rock((0.0, -1.65, 0.42), (1.25, 0.95, 0.65), mats["basalt_dark"]))
    if state == "armed":
        parts.extend(_flame_cluster((0.0, -1.65, 0.72), mats, 1.05))
        parts.append(box_part((0.02, -0.34, 2.05), (0.68, 0.10, 0.88), mats["trim"]))
        parts.append(box_part((0.04, -0.30, 1.45), (0.42, 0.08, 0.42), mats["rune_glow"]))
    else:
        parts.append(_rock((0.0, -1.65, 0.74), (0.55, 0.50, 0.22), mats["char_wood"]))
    return parts


# ==============================================================================
# 4. Pagan Site 1: Elder Standing-Stone Ring (~6.4m x 4.2m)
# ==============================================================================
def _pagan_elder_ring(state: str, mats: dict, lod: bool = False):
    rng = random.Random(704)
    if lod:
        if state == "spent":
            return [_rock((0, 0, 0.35), (6.0, 5.6, 0.7), mats["slate_dark"])]
        parts = [_rock((0, 0, 0.3), (6.2, 5.8, 0.6), mats["lime_dark"])]
        for a in (-1.1, 0.0, 1.1, 2.4, -2.4):
            parts.append(box_part((math.sin(a) * 2.4, math.cos(a) * 2.4, 1.9), (0.85, 0.75, 3.6), mats["slate_light"], (0, 0, -a)))
        return parts

    parts = _base_scree_ring(3.05, 2.95, 14, mats["lime_light"], mats["lime_dark"], rng)
    parts.append(_rock((0.0, 0.0, 0.18), (5.2, 5.0, 0.38), mats["lime_dark"]))
    angles = (-1.15, -0.45, 0.25, 1.05, 2.05, 3.05, -2.15)
    for i, a in enumerate(angles):
        px, py = math.sin(a) * 2.35, math.cos(a) * 2.35
        if state == "spent" and i in (0, 2, 4, 6):
            parts.append(_rock((px * 0.9, py * 0.9, 0.45), (1.25, 1.85, 0.75), mats["char_wood"] if i % 2 else mats["lime_dark"], (0.1, 0.2, a)))
            continue
        h = 3.95 if i == 2 else (3.35 if i in (1, 3) else 2.65)
        # Stack 3 irregular stone blocks + basal scree to build jagged standing stone
        parts.append(_rock((px, py, 0.45), (1.35, 1.25, 0.95), mats["lime_dark"], (0, 0, a)))
        parts.append(box_part((px, py, h * 0.45), (0.82, 0.68, h * 0.75), mats["slate_light"], (0.06 * (i - 3), -0.05, -a)))
        parts.append(_rock((px, py, h * 0.85), (0.95, 0.82, 1.05), mats["moss_cap"] if i % 2 else mats["slate_dark"], (0.15, -0.1, a), detail=1))
        if state == "armed":
            parts.append(box_part((math.sin(a) * 1.92, math.cos(a) * 1.92, h * 0.52), (0.42, 0.08, 0.56), mats["rune_glow"], (0, 0, -a)))

    # Central sunken stone altar & hearth
    parts.append(_rock((0.0, 0.0, 0.46), (1.85, 1.75, 0.75), mats["slate_dark"]))
    if state == "armed":
        parts.extend(_flame_cluster((0.0, 0.0, 0.80), mats, 1.3))
    else:
        parts.append(_rock((0.0, 0.0, 0.80), (0.95, 0.88, 0.32), mats["char_wood"]))
    return parts


# ==============================================================================
# 5. Pagan Site 2: Hearth-Altar Crag Monolith (~5.2m x 4.8m)
# ==============================================================================
def _pagan_crag_monolith(state: str, mats: dict, lod: bool = False):
    rng = random.Random(705)
    if lod:
        if state == "spent":
            return [_rock((0, 0, 0.45), (4.6, 4.2, 0.9), mats["basalt_dark"])]
        return [_rock((0, 0.6, 2.3), (3.4, 2.8, 4.6), mats["basalt_mid"])]

    parts = _base_scree_ring(2.45, 2.25, 12, mats["basalt_mid"], mats["basalt_dark"], rng)
    if state == "spent":
        parts.append(_rock((0, 0.6, 0.85), (2.4, 2.1, 1.7), mats["basalt_dark"]))
        parts.append(box_part((-0.4, -0.8, 0.42), (1.3, 2.4, 0.78), mats["basalt_mid"], (0.15, 0.25, 0.4)))
        parts.append(_rock((0, -1.3, 0.35), (1.4, 1.2, 0.48), mats["char_wood"]))
        return parts

    # Towering canted multi-rock cliff-tooth overhanging the altar hearth (14 boulders)
    tooth_specs = [
        (0.0, 0.85, 1.15, 2.8, 2.4, 2.3, True),
        (-1.15, 0.75, 0.95, 1.8, 1.9, 1.9, False),
        (1.15, 0.75, 0.95, 1.8, 1.9, 1.9, False),
        (0.0, 0.55, 2.45, 2.4, 2.1, 2.2, False),
        (-0.85, 0.45, 2.25, 1.5, 1.6, 1.9, True),
        (0.85, 0.45, 2.25, 1.5, 1.6, 1.9, True),
        (0.0, 0.15, 3.65, 2.1, 1.9, 1.9, True),   # leaning forward brow!
        (0.0, 0.05, 4.55, 1.4, 1.4, 1.4, False),  # jagged tooth tip
    ]
    for bx, by, bz, xw, yw, zw, drk in tooth_specs:
        parts.append(_rock((bx, by, bz), (xw, yw, zw), mats["basalt_dark"] if drk else mats["basalt_mid"], (0.12, rng.uniform(-0.15, 0.15), rng.uniform(-0.4, 0.4)), detail=1))
    # Flanking crooked ward-stones + front stepped hearth
    for sx in (-1.0, 1.0):
        parts.append(box_part((sx * 1.75, -0.85, 1.25), (0.58, 0.46, 2.45), mats["slate_ward"], (0.06, -0.14 * sx, 0.25 * sx)))
    parts.append(_rock((0.0, -1.25, 0.52), (1.95, 1.35, 0.85), mats["basalt_dark"]))
    if state == "armed":
        parts.extend(_flame_cluster((0.0, -1.25, 0.90), mats, 1.25))
        parts.append(box_part((0.0, -0.52, 2.35), (0.85, 0.12, 1.35), mats["rune_glow"]))
        parts.append(box_part((0.0, 0.25, 3.35), (1.35, 0.14, 0.36), mats["shrine_ember"]))
    else:
        parts.append(_rock((0.0, -1.25, 0.92), (0.85, 0.78, 0.30), mats["char_wood"]))
    return parts


# ==============================================================================
# 6. Pagan Site 3: Painted Ritual Trilithon Gate (~5.8m x 4.5m)
# ==============================================================================
def _pagan_ritual_gate(state: str, mats: dict, lod: bool = False):
    rng = random.Random(706)
    if lod:
        if state == "spent":
            return [_rock((0, 0, 0.4), (5.0, 3.8, 0.8), mats["ochre_dark"])]
        return [_rock((-2.0, 0, 1.6), (1.8, 2.4, 3.2), mats["ochre_light"]),
                _rock((2.0, 0, 1.6), (1.8, 2.4, 3.2), mats["ochre_light"]),
                box_part((0, 0, 3.4), (4.6, 0.8, 0.7), mats["dark_timber"])]

    parts = _base_scree_ring(2.85, 2.05, 12, mats["ochre_light"], mats["ochre_dark"], rng)
    if state == "spent":
        for sx in (-1.8, 1.8):
            parts.append(_rock((sx, 0, 0.65), (1.8, 1.8, 1.3), mats["ochre_dark"]))
        parts.append(timber((-1.9, -0.3, 0.25), (1.7, 0.4, 0.45), 0.24, mats["char_wood"], True))
        parts.append(_rock((0, -0.6, 0.32), (1.5, 1.2, 0.5), mats["char_wood"]))
        return parts

    # Massive stacked ochre-rock buttress mounds anchoring twin gnarled posts & double lintels
    for sx in (-1.0, 1.0):
        for z, sc in [(0.65, 1.7), (1.45, 1.4), (2.25, 1.1)]:
            parts.append(_rock((sx * 1.95, 0.15, z), (sc * 1.15, sc * 1.25, sc * 0.9), mats["ochre_dark"] if z > 1 else mats["ochre_light"], (0.1, 0.1 * sx, sx * 0.4), detail=1))
        parts.append(timber((sx * 1.55, 0.0, 0.2), (sx * 1.42, 0.0, 3.85), 0.25, mats["dark_timber" if state == "armed" else "char_wood"]))
        parts.extend(w4b._curved_rib((sx * 1.35, 0.0, 3.75), (sx * 1.75, 0.0, 4.35), (sx * 2.05, 0.0, 4.75), 0.09, mats["bone_aged"]))
    parts.append(timber((-2.35, 0.0, 3.35), (2.35, 0.0, 3.35), 0.22, mats["dark_timber" if state == "armed" else "char_wood"]))
    parts.append(timber((-2.05, 0.0, 3.75), (2.05, 0.0, 3.75), 0.16, mats["ochre_dark"]))
    parts.append(_rock((0.0, -0.85, 0.42), (1.85, 1.25, 0.72), mats["ochre_dark"]))
    if state == "armed":
        parts.extend(_flame_cluster((0.0, -0.85, 0.74), mats, 1.15))
        parts.append(box_part((0.0, -0.22, 2.75), (0.85, 0.12, 0.95), mats["rune_glow"]))
        for sx in (-1.45, 1.45):
            parts.append(box_part((sx, -0.28, 2.55), (0.48, 0.08, 0.95), mats["trim"]))
    else:
        parts.append(_rock((0.0, -0.85, 0.76), (0.78, 0.72, 0.28), mats["char_wood"]))
    return parts


SHRINES = [
    ("bone_shrine_cairn_w4c", "Bone Shrine 1: Great Ossuary Cairn", _bone_ossuary_cairn, (4.8, 4.4, 4.2)),
    ("bone_shrine_rib_arch_w4c", "Bone Shrine 2: Mammoth Rib Sanctum", _bone_rib_sanctum, (5.6, 4.4, 4.6)),
    ("bone_shrine_skull_pole_w4c", "Bone Shrine 3: Pale Skull-Spire", _bone_skull_spire, (4.4, 4.2, 5.0)),
    ("ritual_site_ring_w4c", "Pagan Site 1: Elder Standing-Stone Ring", _pagan_elder_ring, (6.2, 6.0, 4.1)),
    ("ritual_site_hearth_monolith_w4c", "Pagan Site 2: Hearth-Altar Crag Monolith", _pagan_crag_monolith, (5.0, 4.6, 4.8)),
    ("ritual_site_timber_gate_w4c", "Pagan Site 3: Painted Ritual Trilithon Gate", _pagan_ritual_gate, (5.6, 4.2, 4.6)),
]


def _add_shrine_light(parent: bpy.types.Object, loc=(0.0, -1.2, 1.65)) -> None:
    ldata = bpy.data.lights.new("ShrineLight", type="POINT")
    ldata.color = (1.0, 0.42, 0.12)
    ldata.energy = 32.0
    ldata.use_custom_distance = True
    ldata.cutoff_distance = 6.5
    lobj = bpy.data.objects.new("ShrineLight", ldata)
    lobj.parent = parent
    lobj.matrix_world = Matrix.Translation(Vector(loc))
    bpy.context.scene.collection.objects.link(lobj)


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    for skey, title, fn, csize in SHRINES:
        # 1. Export full 3-State + LOD_Far + Collider GLB (with ShrineLight inside Stage_Armed)
        mats = reset()
        _add_shrine_mats(mats)
        for st_n, st_a in [("Stage_Armed", "armed"), ("Stage_Dormant", "dormant"), ("Stage_Spent", "spent")]:
            st_obj = join_and_rename(fn(st_a, mats, lod=False), st_n)
            if st_a == "armed":
                _add_shrine_light(st_obj, (0.0, -1.1, 1.65))
        join_and_rename(fn("armed", mats, lod=True), "LOD_Far")
        col = box_part((0, 0, csize[2] * 0.5), csize, mats["lime_dark"])
        col.name = "Collider-convcolonly"
        export_gltf(glbs / f"{skey}_stages.glb", animated=False, lights=True)

        # 2. Render Armed (1:1 Human + ShrineLight), Low FPV Eerie Approach, Dormant, Spent under dusk lighting
        for sub, st_a, add_ref in [
            ("armed", "armed", True),
            ("fpv", "armed", True),
            ("dormant", "dormant", False),
            ("spent", "spent", False),
        ]:
            mats = reset()
            _add_shrine_mats(mats)
            bru.setup_render(width=480, height=340, samples=14)
            w4b._setup_eerie_dusk_lighting(ground_size=60.0)
            cam = bru.ensure_camera()
            st_obj = join_and_rename(fn(st_a, mats, lod=False), f"Prev_{sub}")
            if st_a == "armed":
                _add_shrine_light(st_obj, (0.0, -1.1, 1.65))
            if add_ref:
                bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.7, -2.55, 0.0))
            if sub == "fpv":
                bru.render_to_file(cam, (0.45, -7.2, 1.55), (-0.3, 0.0, 2.05), raw / f"{skey}_fpv.png", lens=28.0)
            else:
                bru.render_to_file(cam, (6.4, -7.6, 4.4), (-0.3 if add_ref else 0.0, 0.0, 1.65), raw / f"{skey}_{sub}.png", lens=34.0)

    # 3. 1:1 Scale Lineup: Crag-Born + All 6 Shrines + Wave 4b Temperate Bone Cave
    mats = reset()
    bru.setup_render(width=1160, height=380, samples=14)
    w4b._setup_eerie_dusk_lighting(ground_size=140.0)
    cam = bru.ensure_camera()
    lineup = [
        ("assets/models/characters/lineages/crag_born/crag_born_broad.glb", -25.0, None),
        ("captures/galleries/ga-wave4c-shrines-rev/glbs/bone_shrine_cairn_w4c_stages.glb", -20.5, ("Stage_Armed",)),
        ("captures/galleries/ga-wave4c-shrines-rev/glbs/bone_shrine_rib_arch_w4c_stages.glb", -14.0, ("Stage_Armed",)),
        ("captures/galleries/ga-wave4c-shrines-rev/glbs/bone_shrine_skull_pole_w4c_stages.glb", -7.5, ("Stage_Armed",)),
        ("captures/galleries/ga-wave4c-shrines-rev/glbs/ritual_site_ring_w4c_stages.glb", -0.5, ("Stage_Armed",)),
        ("captures/galleries/ga-wave4c-shrines-rev/glbs/ritual_site_hearth_monolith_w4c_stages.glb", 6.8, ("Stage_Armed",)),
        ("captures/galleries/ga-wave4c-shrines-rev/glbs/ritual_site_timber_gate_w4c_stages.glb", 13.5, ("Stage_Armed",)),
        ("captures/galleries/ga-wave4-caves-rev/glbs/bone_cave_temperate_w4b.glb", 23.5, ("Stage_Main", "InnerVoidOccluder")),
    ]
    for idx, (rel, xpos, keep) in enumerate(lineup):
        bru.import_glb_group(rel, f"Scale_{idx}", location=(xpos, 0.0, 0.0), keep_objects=keep)
    bru.render_to_file(cam, (2.0, -56.0, 11.5), (2.0, 0.0, 2.35), raw / "shrines_v2_scale_lineup.png", lens=32.0)

    print(f"Wave 4c Eerie Multi-Rock Shrines (6 GLBs + 25 renders) written to {OUT_DIR}")


if __name__ == "__main__":
    main()
