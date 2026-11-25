"""Wave 8A — Crown Ridges 5 Signature Resource Nodes & 16 Biome Flora Assets (21 GLBs).

Exports flat-shaded PSX GLBs (zero embedded textures, zero tint substrings):
  - 5 Signature Resources (<= 250 tris each):
      resource_river_clay, resource_heartwood, resource_red_ochre, resource_chert, resource_bog_iron
  - 16 Biome Flora Props (2 per Crown Ridges region; trees <= 450 tris, clutter <= 250 tris):
      Valley:    flora_valley_oak, flora_valley_meadow_tuft
      Forest:    flora_forest_canopy_giant (Base_Trunk + Canopy_Crown), flora_forest_fern_cluster
      Shore:     flora_shore_willow, flora_shore_driftwood
      Highlands: flora_highland_juniper, flora_highland_heather
      Badlands:  flora_badlands_snag, flora_badlands_fumarole
      Canyon:    flora_canyon_cedar, flora_canyon_hoodoo
      Peaks:     flora_peaks_alpine_fir, flora_peaks_ice_talus
      Marsh:     flora_marsh_cypress, flora_marsh_mushrooms

Staged in captures/galleries/ga-wave8/glbs/ and rendered 1:1 with Crag-Born into raw/.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w8a_flora_and_resources.py
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, export_gltf, join_and_rename, reset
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


def _cone(pos, r1: float, r2: float, depth: float, verts: int, mat, rot=(0.0, 0.0, 0.0), scale=(1.0, 1.0, 1.0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=pos)
    obj = bpy.context.active_object
    obj.rotation_euler = rot
    obj.scale = scale
    obj.data.materials.append(mat)
    return obj


def _add_mats(mats: dict) -> None:
    specs = {
        "Bark": (0.20, 0.13, 0.08, 1.0),
        "Bark_Pale": (0.56, 0.53, 0.48, 1.0),
        "Bark_Dark": (0.12, 0.09, 0.07, 1.0),
        "Wood": (0.34, 0.22, 0.13, 1.0),
        "Driftwood": (0.48, 0.44, 0.37, 1.0),
        "Heartwood": (0.76, 0.40, 0.09, 1.0),
        "OakLeaf": (0.18, 0.36, 0.13, 1.0),
        "OakLeaf_Lit": (0.28, 0.46, 0.16, 1.0),
        "Canopy": (0.10, 0.26, 0.11, 1.0),
        "Canopy_Lit": (0.17, 0.35, 0.14, 1.0),
        "Willow": (0.22, 0.38, 0.17, 1.0),
        "Willow_Tip": (0.31, 0.44, 0.21, 1.0),
        "Juniper": (0.15, 0.28, 0.16, 1.0),
        "Cedar": (0.17, 0.27, 0.13, 1.0),
        "Cypress": (0.14, 0.25, 0.14, 1.0),
        "MarshMoss": (0.24, 0.35, 0.16, 1.0),
        "AlpinePine": (0.11, 0.22, 0.14, 1.0),
        "Snow": (0.82, 0.86, 0.90, 1.0),
        "Ice": (0.56, 0.72, 0.80, 1.0),
        "Clay": (0.60, 0.27, 0.15, 1.0),
        "Clay_Wet": (0.42, 0.19, 0.11, 1.0),
        "Silt": (0.26, 0.22, 0.16, 1.0),
        "Ochre": (0.74, 0.19, 0.09, 1.0),
        "Sandstone": (0.64, 0.37, 0.20, 1.0),
        "Sandstone_Dk": (0.46, 0.25, 0.14, 1.0),
        "Chert": (0.76, 0.74, 0.67, 1.0),
        "Chert_Band": (0.52, 0.50, 0.46, 1.0),
        "Slate": (0.28, 0.30, 0.33, 1.0),
        "Basalt": (0.11, 0.11, 0.13, 1.0),
        "Char": (0.06, 0.05, 0.05, 1.0),
        "Sulfur": (0.74, 0.62, 0.14, 1.0),
        "Ember": (0.88, 0.24, 0.04, 1.0),
        "Peat": (0.14, 0.12, 0.09, 1.0),
        "BogIron": (0.46, 0.20, 0.09, 1.0),
        "IronOre": (0.27, 0.22, 0.21, 1.0),
        "Heather": (0.46, 0.24, 0.38, 1.0),
        "Wildflower": (0.86, 0.72, 0.18, 1.0),
        "Meadow": (0.26, 0.42, 0.16, 1.0),
        "Fungus": (0.74, 0.65, 0.44, 1.0),
        "Fungus_Cap": (0.58, 0.34, 0.19, 1.0),
        "Fern": (0.16, 0.36, 0.13, 1.0),
    }
    for k, rgba in specs.items():
        m = make_flat_material(f"Mat_{k}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if k in ("Chert", "Ice", "BogIron", "Clay_Wet"):
            bsdf.inputs["Roughness"].default_value = 0.28
        elif k == "Ember":
            bsdf.inputs["Emission Color"].default_value = (1.0, 0.25, 0.04, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 0.65
        mats[k] = m


# ---------------------------------------------------------------------------
# 5 Missing Signature Resource Nodes (<= 250 tris each)
# ---------------------------------------------------------------------------


def _build_resource_river_clay(mats: dict) -> list[bpy.types.Object]:
    """Awakening Valley: terraced wet riverbank terracotta clay bed (~204 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.18), (2.4, 2.0, 0.45), mats["Silt"], (0.04, -0.03, 0.2)),
        _ico((-0.35, 0.15, 0.38), (1.45, 1.20, 0.56), mats["Clay"], (0.08, 0.04, 0.5)),
        _ico((0.46, -0.22, 0.32), (1.18, 1.02, 0.48), mats["Clay_Wet"], (-0.06, 0.05, 1.1)),
        _ico((0.08, 0.36, 0.52), (0.95, 0.88, 0.52), mats["Clay"], (0.12, -0.08, 0.8)),
        _ico((-0.65, -0.35, 0.24), (0.75, 0.68, 0.38), mats["Clay_Wet"], (0.05, 0.10, 0.3)),
        box_part((-0.10, -0.45, 0.42), (0.54, 0.44, 0.28), mats["Clay"], (0.04, -0.10, 0.25)),
        box_part((0.55, 0.32, 0.34), (0.48, 0.40, 0.26), mats["Clay_Wet"], (-0.05, 0.12, -0.4)),
        box_part((-0.78, 0.28, 0.22), (0.44, 0.36, 0.22), mats["Silt"], (0.10, 0.04, 0.7)),
    ]
    return parts  # 5*20 + 3*12 = 136 tris


def _build_resource_heartwood(mats: dict) -> list[bpy.types.Object]:
    """Sunbough Forest: massive fallen amber-cored ancient trunk (~176 tris)."""
    parts = [
        _cone((-0.55, 0.0, 0.46), 0.52, 0.44, 1.55, 6, mats["Bark"], (0.0, math.radians(82), 0.15)),
        _cone((0.68, 0.12, 0.42), 0.44, 0.34, 1.42, 6, mats["Bark_Dark"], (0.04, math.radians(86), -0.1)),
        # Exposed glowing amber heartwood core at split break
        _cone((0.08, 0.05, 0.46), 0.36, 0.30, 0.62, 6, mats["Heartwood"], (0.0, math.radians(84), 0.05)),
        box_part((-1.25, -0.25, 0.34), (0.45, 0.18, 0.62), mats["Bark"], (0.35, -0.25, 0.4)),
        box_part((-1.20, 0.32, 0.32), (0.42, 0.18, 0.58), mats["Wood"], (-0.30, -0.22, -0.3)),
        _ico((0.25, -0.46, 0.20), (0.65, 0.52, 0.34), mats["MarshMoss"], (0.0, 0.0, 0.4)),
        _ico((-0.38, 0.48, 0.22), (0.72, 0.56, 0.38), mats["MarshMoss"], (0.0, 0.0, 1.2)),
        box_part((0.10, 0.04, 0.78), (0.58, 0.22, 0.18), mats["Heartwood"], (0.10, 0.12, 0.3)),
    ]
    return parts


def _build_resource_red_ochre(mats: dict) -> list[bpy.types.Object]:
    """Splitstone Canyon: stratified red sandstone outcrop with crimson ochre veins (~176 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.48), (2.1, 1.6, 1.05), mats["Sandstone"], (0.04, -0.05, 0.3)),
        _ico((-0.62, 0.26, 0.38), (1.15, 0.95, 0.80), mats["Sandstone_Dk"], (-0.08, 0.10, 1.0)),
        _ico((0.68, -0.18, 0.34), (1.05, 0.88, 0.72), mats["Sandstone"], (0.10, -0.06, -0.6)),
        _cone((0.05, 0.02, 0.86), 0.68, 0.24, 0.96, 5, mats["Ochre"], (0.08, -0.12, 0.4)),
        box_part((-0.26, -0.48, 0.52), (0.82, 0.26, 0.54), mats["Ochre"], (0.14, 0.05, 0.2)),
        box_part((0.36, 0.44, 0.46), (0.74, 0.24, 0.48), mats["Ochre"], (-0.12, -0.08, -0.35)),
        box_part((0.12, -0.22, 0.95), (0.48, 0.36, 0.36), mats["Sandstone_Dk"], (0.20, 0.10, 0.8)),
    ]
    return parts


def _build_resource_chert(mats: dict) -> list[bpy.types.Object]:
    """Crown Peaks: pale banded alpine chert seam in dark slate (~172 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.36), (2.2, 1.7, 0.78), mats["Slate"], (0.05, -0.04, 0.15)),
        _ico((-0.58, -0.20, 0.42), (1.10, 0.92, 0.86), mats["Slate"], (-0.06, 0.12, 0.9)),
        _cone((0.02, 0.04, 0.72), 0.54, 0.08, 1.18, 5, mats["Chert"], (0.06, -0.16, 0.3), (1.15, 0.68, 1.0)),
        _cone((-0.34, 0.30, 0.62), 0.38, 0.05, 0.94, 5, mats["Chert_Band"], (-0.18, 0.14, 1.1), (1.1, 0.65, 1.0)),
        _cone((0.46, -0.16, 0.58), 0.40, 0.05, 0.92, 5, mats["Chert"], (0.14, -0.24, -0.5), (1.1, 0.62, 1.0)),
        _ico((0.32, 0.38, 0.52), (0.68, 0.56, 0.44), mats["Snow"], (0.04, 0.06, 0.4)),
    ]
    return parts


def _build_resource_bog_iron(mats: dict) -> list[bpy.types.Object]:
    """Siltfen Marsh: rust-crusted bog iron nodules rising from dark peat (~184 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.14), (2.3, 1.9, 0.34), mats["Peat"], (0.0, 0.0, 0.25)),
        _ico((-0.42, 0.18, 0.34), (0.98, 0.84, 0.62), mats["BogIron"], (0.10, -0.08, 0.6)),
        _ico((0.40, -0.16, 0.32), (0.92, 0.80, 0.58), mats["IronOre"], (-0.08, 0.12, 1.3)),
        _ico((0.02, -0.44, 0.28), (0.76, 0.68, 0.48), mats["BogIron"], (0.05, 0.06, 0.1)),
        _ico((0.10, 0.36, 0.36), (0.84, 0.72, 0.54), mats["IronOre"], (-0.10, -0.05, 0.9)),
        box_part((-0.08, 0.0, 0.46), (0.56, 0.46, 0.38), mats["BogIron"], (0.20, -0.15, 0.4)),
        box_part((0.62, 0.28, 0.26), (0.42, 0.38, 0.30), mats["BogIron"], (-0.15, 0.22, -0.3)),
        _ico((-0.72, -0.30, 0.20), (0.55, 0.48, 0.28), mats["MarshMoss"], (0.0, 0.0, 0.7)),
    ]
    return parts


# ---------------------------------------------------------------------------
# 16 Biome Flora Assets (2 per Crown Ridges Region)
# ---------------------------------------------------------------------------


def _build_flora_valley_oak(mats: dict) -> list[bpy.types.Object]:
    """Awakening Valley: broad-crown temperate oak (~248 tris)."""
    parts = [
        box_part((-0.40, -0.15, 0.16), (0.75, 0.26, 0.32), mats["Bark"], (0.0, 0.24, 0.3)),
        box_part((0.32, 0.25, 0.15), (0.68, 0.24, 0.30), mats["Bark"], (0.18, -0.16, -0.6)),
        _cone((0.0, 0.0, 1.25), 0.38, 0.26, 2.50, 6, mats["Bark"], (0.02, -0.04, 0.1)),
        _cone((-0.42, 0.08, 2.55), 0.18, 0.10, 1.25, 5, mats["Wood"], (0.12, -0.52, 0.2)),
        _cone((0.40, -0.10, 2.60), 0.18, 0.10, 1.20, 5, mats["Wood"], (-0.15, 0.48, -0.3)),
        _ico((0.0, 0.0, 3.65), (3.1, 2.9, 1.95), mats["OakLeaf"], (0.04, -0.05, 0.3)),
        _ico((-1.05, 0.35, 3.25), (1.85, 1.75, 1.35), mats["OakLeaf_Lit"], (0.10, 0.08, 0.9)),
        _ico((1.05, -0.30, 3.30), (1.80, 1.70, 1.30), mats["OakLeaf"], (-0.08, -0.10, 1.4)),
        _ico((0.15, 0.88, 3.45), (1.65, 1.55, 1.22), mats["OakLeaf_Lit"], (0.05, 0.04, 0.2)),
        _ico((-0.18, -0.82, 3.38), (1.60, 1.50, 1.18), mats["OakLeaf"], (-0.06, 0.08, 0.7)),
    ]
    return parts


def _build_flora_valley_meadow_tuft(mats: dict) -> list[bpy.types.Object]:
    """Awakening Valley: low meadow grass blades + wildflower blooms (~152 tris)."""
    rng = random.Random(801)
    parts = [_ico((0.0, 0.0, 0.06), (1.15, 1.05, 0.16), mats["Meadow"], (0.0, 0.0, 0.3))]
    for i in range(9):
        a = i * math.tau / 9.0 + rng.uniform(-0.15, 0.15)
        r = rng.uniform(0.15, 0.42)
        h = rng.uniform(0.45, 0.78)
        px, py = math.cos(a) * r, math.sin(a) * r
        parts.append(_cone((px, py, h * 0.45), 0.07, 0.01, h, 4, mats["Meadow"], (math.sin(a) * 0.28, -math.cos(a) * 0.28, a)))
        if i % 3 == 0:
            parts.append(box_part((px * 1.15, py * 1.15, h * 0.85), (0.11, 0.11, 0.11), mats["Wildflower"], (0.2, 0.3, a)))
    return parts


def _build_flora_forest_canopy_giant(mats: dict) -> tuple[list[bpy.types.Object], list[bpy.types.Object]]:
    """Sunbough Forest: massive tree split into Base_Trunk + Canopy_Crown for command-zoom cut-away (<= 360 tris total)."""
    trunk = [
        box_part((-0.65, -0.25, 0.24), (1.25, 0.36, 0.48), mats["Bark_Dark"], (0.0, 0.28, 0.35)),
        box_part((0.55, -0.35, 0.22), (1.15, 0.34, 0.44), mats["Bark"], (0.0, -0.26, -0.55)),
        box_part((0.06, 0.62, 0.22), (1.10, 0.34, 0.44), mats["Bark_Dark"], (0.26, 0.0, 1.45)),
        _cone((0.0, 0.0, 1.75), 0.62, 0.42, 3.55, 6, mats["Bark_Dark"], (0.02, -0.02, 0.1)),
        _cone((0.04, -0.02, 4.15), 0.42, 0.28, 2.35, 6, mats["Bark"], (-0.02, 0.03, 0.4)),
        _cone((-0.58, 0.12, 4.95), 0.20, 0.10, 1.45, 5, mats["Wood"], (0.10, -0.56, 0.2)),
        _cone((0.58, -0.10, 5.05), 0.20, 0.10, 1.45, 5, mats["Wood"], (-0.12, 0.56, -0.2)),
    ]
    crown = [
        _ico((0.0, 0.0, 6.20), (4.5, 4.3, 2.3), mats["Canopy"], (0.02, 0.03, 0.2)),
        _ico((-1.45, 0.45, 5.65), (2.6, 2.4, 1.6), mats["Canopy_Lit"], (0.08, 0.10, 0.8)),
        _ico((1.45, -0.40, 5.75), (2.5, 2.3, 1.5), mats["Canopy"], (-0.08, -0.06, 1.4)),
        _ico((0.20, 1.35, 5.85), (2.4, 2.2, 1.5), mats["Canopy_Lit"], (0.06, -0.05, 0.5)),
        _ico((-0.25, -1.35, 5.75), (2.3, 2.1, 1.45), mats["Canopy"], (-0.05, 0.07, 1.1)),
        _ico((0.0, 0.0, 7.15), (2.7, 2.5, 1.35), mats["Canopy_Lit"], (0.0, 0.0, 0.7)),
    ]
    return trunk, crown


def _build_flora_forest_fern_cluster(mats: dict) -> list[bpy.types.Object]:
    """Sunbough Forest: radiating ancient woodland fern rosette (~140 tris)."""
    parts = [_ico((0.0, 0.0, 0.12), (0.65, 0.65, 0.24), mats["Bark_Dark"], (0.0, 0.0, 0.0))]
    for i in range(8):
        a = i * math.tau / 8.0
        tilt = 0.82 if i % 2 == 0 else 0.58
        px, py = math.cos(a) * 0.42, math.sin(a) * 0.42
        parts.append(_cone((px, py, 0.34 if i % 2 == 0 else 0.50), 0.18, 0.02, 1.05, 4, mats["Fern" if i % 2 == 0 else "Canopy_Lit"],
                           (-math.sin(a) * tilt, math.cos(a) * tilt, a), (0.55, 1.4, 1.0)))
    return parts


def _build_flora_shore_willow(mats: dict) -> list[bpy.types.Object]:
    """Reedwater Shore: leaning weeping willow with drooping frond cones (~252 tris)."""
    parts = [
        _cone((-0.10, 0.0, 1.05), 0.38, 0.24, 2.15, 6, mats["Bark"], (0.08, -0.14, 0.2)),
        _cone((-0.34, 0.08, 2.35), 0.24, 0.14, 1.45, 5, mats["Wood"], (0.12, -0.22, 0.5)),
        _ico((-0.42, 0.10, 3.35), (2.9, 2.7, 1.65), mats["Willow"], (0.06, -0.12, 0.3)),
    ]
    for i in range(8):
        a = i * math.tau / 8.0
        rad = 1.05 if i % 2 == 0 else 0.85
        px, py = -0.42 + math.cos(a) * rad, 0.10 + math.sin(a) * rad
        parts.append(_cone((px, py, 2.15), 0.34, 0.04, 1.85, 5, mats["Willow_Tip" if i % 2 == 0 else "Willow"],
                           (0.05 * math.sin(a), -0.05 * math.cos(a), a)))
    return parts


def _build_flora_shore_driftwood(mats: dict) -> list[bpy.types.Object]:
    """Reedwater Shore: bleached tangled shore driftwood log (~128 tris)."""
    parts = [
        _cone((0.0, 0.0, 0.26), 0.26, 0.18, 2.35, 6, mats["Driftwood"], (0.04, math.radians(82), 0.25)),
        _cone((0.55, 0.22, 0.34), 0.14, 0.05, 1.05, 5, mats["Driftwood"], (0.28, math.radians(65), 0.8)),
        _cone((-0.68, -0.18, 0.32), 0.16, 0.06, 0.95, 5, mats["Silt"], (-0.24, math.radians(-68), -0.4)),
        _ico((-0.18, -0.26, 0.14), (0.72, 0.52, 0.26), mats["Silt"], (0.0, 0.0, 0.5)),
        _ico((0.42, -0.15, 0.16), (0.58, 0.44, 0.24), mats["MarshMoss"], (0.0, 0.0, 1.1)),
    ]
    return parts


def _build_flora_highland_juniper(mats: dict) -> list[bpy.types.Object]:
    """Earthroot Highlands: gnarled low highland scrub juniper (~196 tris)."""
    parts = [
        _cone((0.0, 0.0, 0.65), 0.24, 0.14, 1.35, 5, mats["Bark"], (0.14, -0.24, 0.3)),
        _cone((-0.34, 0.12, 1.35), 0.14, 0.08, 0.95, 5, mats["Wood"], (-0.28, -0.35, 0.6)),
        _ico((-0.24, 0.12, 1.85), (1.75, 1.55, 1.05), mats["Juniper"], (0.10, -0.15, 0.4)),
        _ico((0.52, -0.22, 1.48), (1.28, 1.15, 0.85), mats["Canopy_Lit"], (-0.08, 0.12, 1.2)),
        _ico((-0.78, -0.18, 1.65), (1.18, 1.08, 0.78), mats["Juniper"], (0.14, -0.20, 0.8)),
        _ico((0.0, 0.48, 1.32), (1.05, 0.98, 0.72), mats["Juniper"], (0.0, 0.0, 0.2)),
    ]
    return parts


def _build_flora_highland_heather(mats: dict) -> list[bpy.types.Object]:
    """Earthroot Highlands: rocky highland mound with purple heather tufts (~152 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.18), (1.45, 1.25, 0.42), mats["Slate"], (0.05, -0.04, 0.3)),
        _ico((-0.28, 0.16, 0.40), (0.85, 0.78, 0.56), mats["Juniper"], (0.08, 0.05, 0.8)),
        _ico((0.32, -0.18, 0.38), (0.80, 0.72, 0.52), mats["Juniper"], (-0.06, -0.08, 0.2)),
        _ico((-0.32, 0.18, 0.60), (0.58, 0.52, 0.38), mats["Heather"], (0.0, 0.0, 0.5)),
        _ico((0.34, -0.16, 0.56), (0.54, 0.48, 0.34), mats["Heather"], (0.0, 0.0, 1.2)),
        _ico((0.04, 0.26, 0.52), (0.48, 0.44, 0.32), mats["Heather"], (0.0, 0.0, 0.9)),
    ]
    return parts


def _build_flora_badlands_snag(mats: dict) -> list[bpy.types.Object]:
    """Embercrest Badlands: charred lightning-split volcanic deadwood snag (~152 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.18), (1.55, 1.35, 0.42), mats["Basalt"], (0.04, -0.04, 0.3)),
        _cone((0.0, 0.0, 1.35), 0.34, 0.16, 2.75, 5, mats["Char"], (0.08, -0.14, 0.2)),
        _cone((-0.44, 0.12, 2.65), 0.15, 0.03, 1.45, 5, mats["Char"], (0.18, -0.58, 0.4)),
        _cone((0.42, -0.14, 2.45), 0.14, 0.03, 1.25, 5, mats["Bark_Dark"], (-0.20, 0.54, -0.2)),
        _cone((0.08, 0.26, 2.95), 0.11, 0.02, 1.15, 5, mats["Char"], (0.45, 0.15, 0.8)),
        box_part((0.02, -0.12, 0.55), (0.28, 0.22, 0.45), mats["Ember"], (0.1, 0.1, 0.3)),
    ]
    return parts


def _build_flora_badlands_fumarole(mats: dict) -> list[bpy.types.Object]:
    """Embercrest Badlands: smoking sulfur volcanic vent cone (~160 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.24), (2.1, 1.85, 0.52), mats["Basalt"], (0.02, -0.04, 0.4)),
        _cone((0.0, 0.0, 0.72), 0.78, 0.34, 0.95, 7, mats["Basalt"], (0.04, 0.02, 0.1)),
        _cone((0.0, 0.0, 0.84), 0.38, 0.26, 0.45, 7, mats["Sulfur"], (0.04, 0.02, 0.1)),
        _ico((0.0, 0.0, 0.74), (0.46, 0.44, 0.26), mats["Ember"], (0.0, 0.0, 0.0)),
        _ico((-0.62, -0.38, 0.34), (0.68, 0.56, 0.42), mats["Char"], (0.1, 0.1, 0.8)),
        _ico((0.66, 0.26, 0.32), (0.64, 0.54, 0.38), mats["Sulfur"], (-0.1, 0.08, 0.3)),
    ]
    return parts


def _build_flora_canyon_cedar(mats: dict) -> list[bpy.types.Object]:
    """Splitstone Canyon: twisted arid red-rock cedar (~184 tris)."""
    parts = [
        _cone((0.0, 0.0, 0.88), 0.28, 0.18, 1.78, 5, mats["Bark_Pale"], (0.10, -0.18, 0.3)),
        _cone((-0.26, 0.08, 1.92), 0.18, 0.10, 1.15, 5, mats["Wood"], (-0.12, -0.28, 0.8)),
        _cone((0.36, -0.10, 1.75), 0.14, 0.07, 1.05, 5, mats["Bark_Pale"], (0.14, 0.44, -0.3)),
        _ico((-0.44, 0.12, 2.52), (1.75, 1.55, 0.72), mats["Cedar"], (0.05, -0.10, 0.4)),
        _ico((0.55, -0.14, 2.18), (1.35, 1.22, 0.58), mats["Juniper"], (-0.04, 0.08, 1.1)),
        _ico((-0.05, -0.35, 2.75), (1.18, 1.05, 0.52), mats["Cedar"], (0.08, 0.06, 0.2)),
    ]
    return parts


def _build_flora_canyon_hoodoo(mats: dict) -> list[bpy.types.Object]:
    """Splitstone Canyon: layered eroded sandstone hoodoo spire + dry scrub (~152 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.26), (1.75, 1.50, 0.56), mats["Sandstone_Dk"], (0.02, -0.03, 0.3)),
        _cone((0.0, 0.0, 1.05), 0.58, 0.36, 1.45, 6, mats["Sandstone"], (0.03, 0.02, 0.2)),
        _cone((0.02, 0.0, 1.95), 0.32, 0.44, 0.78, 6, mats["Sandstone_Dk"], (0.02, -0.02, 0.6)),
        _ico((0.02, 0.0, 2.48), (1.12, 0.98, 0.52), mats["Sandstone"], (0.0, 0.0, 0.4)),
        _ico((-0.68, -0.42, 0.38), (0.65, 0.58, 0.46), mats["Cedar"], (0.0, 0.0, 0.9)),
    ]
    return parts


def _build_flora_peaks_alpine_fir(mats: dict) -> list[bpy.types.Object]:
    """Crown Peaks: narrow snow-laden alpine fir (~196 tris)."""
    parts = [
        _cone((0.0, 0.0, 1.15), 0.28, 0.14, 2.35, 5, mats["Bark_Dark"], (0.02, -0.03, 0.2)),
        _cone((0.0, 0.0, 1.95), 1.32, 0.18, 1.25, 6, mats["AlpinePine"], (0.0, 0.0, 0.1)),
        _cone((0.0, 0.0, 2.25), 1.08, 0.20, 0.75, 6, mats["Snow"], (0.0, 0.0, 0.3)),
        _cone((0.0, 0.0, 2.95), 1.02, 0.14, 1.15, 6, mats["AlpinePine"], (0.0, 0.0, 0.5)),
        _cone((0.0, 0.0, 3.22), 0.82, 0.16, 0.68, 6, mats["Snow"], (0.0, 0.0, 0.7)),
        _cone((0.0, 0.0, 3.92), 0.72, 0.08, 1.05, 6, mats["AlpinePine"], (0.0, 0.0, 0.2)),
        _cone((0.0, 0.0, 4.18), 0.54, 0.02, 0.68, 6, mats["Snow"], (0.0, 0.0, 0.4)),
    ]
    return parts


def _build_flora_peaks_ice_talus(mats: dict) -> list[bpy.types.Object]:
    """Crown Peaks: frost-shattered alpine slate & blue-ice scree (~140 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.34), (1.95, 1.55, 0.74), mats["Slate"], (0.08, -0.06, 0.2)),
        _ico((-0.64, -0.26, 0.28), (1.05, 0.88, 0.64), mats["Slate"], (-0.12, 0.10, 0.9)),
        _ico((0.62, 0.24, 0.26), (0.98, 0.82, 0.58), mats["Snow"], (0.10, -0.08, 0.5)),
        _cone((0.08, -0.10, 0.72), 0.42, 0.06, 1.08, 4, mats["Ice"], (0.14, -0.20, 0.4)),
        _cone((-0.32, 0.26, 0.64), 0.32, 0.04, 0.88, 4, mats["Ice"], (-0.18, 0.16, 1.1)),
        _ico((0.10, 0.04, 0.66), (0.88, 0.76, 0.34), mats["Snow"], (0.04, 0.04, 0.2)),
    ]
    return parts


def _build_flora_marsh_cypress(mats: dict) -> list[bpy.types.Object]:
    """Siltfen Marsh: buttress-rooted swamp cypress with hanging moss (~244 tris)."""
    parts = [
        _cone((0.0, 0.0, 0.62), 0.78, 0.26, 1.25, 6, mats["Bark_Dark"], (0.0, 0.0, 0.2)),
        _cone((0.0, 0.0, 2.05), 0.26, 0.16, 2.15, 6, mats["Bark"], (0.04, -0.06, 0.5)),
        _ico((0.0, 0.0, 3.55), (3.1, 2.8, 1.15), mats["Cypress"], (0.04, -0.04, 0.3)),
        _ico((-1.05, 0.35, 3.30), (1.65, 1.55, 0.82), mats["MarshMoss"], (0.06, 0.08, 0.9)),
        _ico((1.05, -0.35, 3.35), (1.60, 1.50, 0.80), mats["Cypress"], (-0.05, -0.06, 1.4)),
    ]
    for i in range(6):
        a = i * math.tau / 6.0
        px, py = math.cos(a) * 1.12, math.sin(a) * 1.12
        parts.append(_cone((px, py, 2.48), 0.16, 0.02, 1.25, 4, mats["MarshMoss"], (0.0, 0.0, a)))
    return parts


def _build_flora_marsh_mushrooms(mats: dict) -> list[bpy.types.Object]:
    """Siltfen Marsh: rotting bog log + giant pale swamp mushrooms (~180 tris)."""
    parts = [
        _ico((0.0, 0.0, 0.18), (1.55, 0.72, 0.42), mats["Bark_Dark"], (0.02, 0.05, 0.3)),
        _ico((-0.35, 0.12, 0.28), (0.65, 0.52, 0.24), mats["MarshMoss"], (0.0, 0.0, 0.8)),
    ]
    shrooms = [
        ((0.05, 0.04, 0.48), 0.08, 0.46, 0.34, 0.18),
        ((-0.42, -0.14, 0.40), 0.06, 0.34, 0.26, 0.14),
        ((0.46, 0.16, 0.36), 0.05, 0.28, 0.22, 0.12),
        ((0.18, -0.22, 0.34), 0.04, 0.24, 0.18, 0.10),
    ]
    for pos, sr, sh, cr, ch in shrooms:
        parts.append(_cone(pos, sr, sr * 0.75, sh, 5, mats["Fungus"], (0.05, -0.06, 0.2)))
        parts.append(_cone((pos[0], pos[1], pos[2] + sh * 0.5 + ch * 0.25), cr, cr * 0.22, ch, 6, mats["Fungus_Cap"], (0.05, -0.06, 0.2)))
    return parts


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    specs = [
        # 5 Signature Resources
        ("resource_river_clay", _build_resource_river_clay, False, (3.8, -4.4, 2.2), (0.0, 0.0, 0.4), (-1.55, -0.8, 0.0)),
        ("resource_heartwood", _build_resource_heartwood, False, (4.0, -4.6, 2.3), (0.0, 0.0, 0.5), (-1.75, -0.9, 0.0)),
        ("resource_red_ochre", _build_resource_red_ochre, False, (3.8, -4.4, 2.3), (0.0, 0.0, 0.55), (-1.55, -0.8, 0.0)),
        ("resource_chert", _build_resource_chert, False, (3.8, -4.4, 2.3), (0.0, 0.0, 0.55), (-1.55, -0.8, 0.0)),
        ("resource_bog_iron", _build_resource_bog_iron, False, (3.8, -4.4, 2.2), (0.0, 0.0, 0.4), (-1.55, -0.8, 0.0)),
        # 16 Biome Flora (2 per region)
        ("flora_valley_oak", _build_flora_valley_oak, False, (6.2, -7.4, 3.2), (0.0, 0.0, 2.2), (-2.1, -1.2, 0.0)),
        ("flora_valley_meadow_tuft", _build_flora_valley_meadow_tuft, False, (3.0, -3.4, 1.8), (0.0, 0.0, 0.4), (-1.2, -0.6, 0.0)),
        ("flora_forest_canopy_giant", _build_flora_forest_canopy_giant, True, (8.5, -10.2, 4.4), (0.0, 0.0, 3.6), (-2.5, -1.5, 0.0)),
        ("flora_forest_fern_cluster", _build_flora_forest_fern_cluster, False, (3.2, -3.6, 1.8), (0.0, 0.0, 0.4), (-1.3, -0.6, 0.0)),
        ("flora_shore_willow", _build_flora_shore_willow, False, (5.8, -7.0, 3.0), (-0.2, 0.0, 2.0), (-2.0, -1.2, 0.0)),
        ("flora_shore_driftwood", _build_flora_shore_driftwood, False, (3.6, -4.2, 2.0), (0.0, 0.0, 0.35), (-1.6, -0.8, 0.0)),
        ("flora_highland_juniper", _build_flora_highland_juniper, False, (4.4, -5.2, 2.4), (-0.1, 0.0, 1.2), (-1.7, -0.9, 0.0)),
        ("flora_highland_heather", _build_flora_highland_heather, False, (3.2, -3.6, 1.9), (0.0, 0.0, 0.45), (-1.3, -0.7, 0.0)),
        ("flora_badlands_snag", _build_flora_badlands_snag, False, (5.0, -6.0, 2.6), (0.0, 0.0, 1.5), (-1.8, -1.0, 0.0)),
        ("flora_badlands_fumarole", _build_flora_badlands_fumarole, False, (3.8, -4.4, 2.2), (0.0, 0.0, 0.5), (-1.6, -0.8, 0.0)),
        ("flora_canyon_cedar", _build_flora_canyon_cedar, False, (4.8, -5.6, 2.6), (0.0, 0.0, 1.5), (-1.8, -1.0, 0.0)),
        ("flora_canyon_hoodoo", _build_flora_canyon_hoodoo, False, (4.6, -5.4, 2.5), (0.0, 0.0, 1.3), (-1.7, -0.9, 0.0)),
        ("flora_peaks_alpine_fir", _build_flora_peaks_alpine_fir, False, (6.0, -7.2, 3.2), (0.0, 0.0, 2.2), (-2.0, -1.1, 0.0)),
        ("flora_peaks_ice_talus", _build_flora_peaks_ice_talus, False, (3.8, -4.4, 2.2), (0.0, 0.0, 0.5), (-1.6, -0.8, 0.0)),
        ("flora_marsh_cypress", _build_flora_marsh_cypress, False, (5.8, -7.0, 3.0), (0.0, 0.0, 2.0), (-2.0, -1.2, 0.0)),
        ("flora_marsh_mushrooms", _build_flora_marsh_mushrooms, False, (3.2, -3.6, 1.9), (0.0, 0.0, 0.45), (-1.3, -0.7, 0.0)),
    ]

    for stem, fn, is_split, cloc, ctgt, hloc in specs:
        mats = reset()
        _add_mats(mats)
        if is_split:
            trunk_parts, crown_parts = fn(mats)
            join_and_rename(trunk_parts, "Base_Trunk")
            join_and_rename(crown_parts, "Canopy_Crown")
        else:
            join_and_rename(fn(mats), stem)
        export_gltf(glbs / f"{stem}.glb", animated=False)

        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=400, height=300, samples=8)
        bru.add_gallery_lights_and_ground(ground_size=40.0)
        cam = bru.ensure_camera()
        if is_split:
            trunk_parts, crown_parts = fn(mats)
            join_and_rename(trunk_parts, f"Prev_{stem}_trunk")
            join_and_rename(crown_parts, f"Prev_{stem}_crown")
        else:
            join_and_rename(fn(mats), f"Prev_{stem}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=hloc)
        bru.render_to_file(cam, cloc, ctgt, raw / f"w8a_{stem}.png", lens=34.0)

    print(f"WAVE 8A OK: {len(specs)} GLBs written to {glbs}")


if __name__ == "__main__":
    main()
