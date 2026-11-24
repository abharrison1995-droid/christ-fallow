"""Wave 3 Phase O9 (Gallery GB Pilot): 6 Lineage Dressing Kits, 5 Regional Material Sets & Terrain Plinths.

Demonstrates P24 contract: dressing sits inside each Stage_* node while building silhouette, footprint & Collider-convcolonly stay identical.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w3_o9_gb_pilot.py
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

from generate_examples import box_part, export_gltf, join_and_rename, reset, stone, timber
from generate_village_building import make_flat_material
import gen_w2_a5_a6_blockouts as w2_a5
import blender_render_utils as bru

O9_OUT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave3-world-and-gb" / "o9"

LINEAGES = ("goliath", "swift_kin", "stalker", "crag_born", "ash_walker", "fen_tidal")
REG_MATS = ("timber", "stone", "hide", "reed", "volcanic_rock")


def _add_o9_mats(mats: dict) -> None:
    extra = {
        "fur_pelt": (0.38, 0.25, 0.14),
        "swift_feather": (0.85, 0.78, 0.62),
        "stalker_leaf": (0.16, 0.34, 0.18),
        "crag_stone": (0.48, 0.47, 0.44),
        "ash_ember": (0.94, 0.28, 0.05),
        "fen_shell": (0.76, 0.78, 0.72),
        "fen_teal": (0.16, 0.42, 0.36),
        "volc_rock": (0.16, 0.14, 0.15),
    }
    for k, rgb in extra.items():
        mats[k] = make_flat_material(f"Mat_{k.title()}", (*rgb, 1.0))
    sh = mats["ash_ember"].node_tree.nodes.get("Principled BSDF")
    sh.inputs["Emission Color"].default_value = (1.0, 0.24, 0.03, 1.0)
    sh.inputs["Emission Strength"].default_value = 1.2


def _lineage_dressing_parts(lineage: str, mats: dict) -> list[bpy.types.Object]:
    """Dressing attached INSIDE Stage_* on the Outpost Stockade without altering its 4.8x4.2m footprint."""
    parts = []
    if lineage == "goliath":
        # Heavy fur pelt canopy drape + twin mammoth tusks flanking entry
        parts.append(box_part((-0.38, -0.60, 2.26), (2.4, 1.1, 0.09), mats["fur_pelt"], (0.14, 0, 0)))
        for sx in (-1.52, 0.78):
            parts.append(timber((sx, -1.04, 1.85), (sx + (0.25 if sx > 0 else -0.25), -1.38, 2.35), 0.075, mats["bone"]))
    elif lineage == "swift_kin":
        # Tall feathered wind-totems on roof corners + bone chimes
        for sx in (-1.62, 0.88):
            parts.append(timber((sx, -0.96, 2.15), (sx, -0.96, 3.15), 0.045, mats["oak"]))
            parts.append(box_part((sx, -1.16, 2.95), (0.08, 0.42, 0.28), mats["swift_feather"]))
    elif lineage == "stalker":
        # Leafy canopy boughs + carved green-ochre hunter totem
        for x in (-1.3, -0.4, 0.5):
            parts.append(stone((x, -0.4, 2.38), (1.05, 0.95, 0.28), mats["stalker_leaf"], x))
        parts.append(timber((-1.78, -0.96, 0.2), (-1.78, -0.96, 2.55), 0.08, mats["stalker_leaf"]))
    elif lineage == "crag_born":
        # Dressed limestone plinth trim + carved round shields on eaves
        for sx in (-1.35, -0.38, 0.58):
            parts.append(stone((sx, -1.08, 1.98), (0.52, 0.14, 0.52), mats["crag_stone"]))
        parts.append(stone((0.0, 0.0, 0.14), (4.65, 4.05, 0.20), mats["crag_stone"]))
    elif lineage == "ash_walker":
        # Charred basalt corner spikes + obsidian crest + glowing ember trim
        for sx in (-1.62, 0.88):
            parts.append(stone((sx, -0.98, 2.28), (0.34, 0.34, 0.55), mats["volc_rock"]))
        parts.append(box_part((-0.38, -1.18, 2.12), (2.2, 0.08, 0.10), mats["ash_ember"], (0.14, 0, 0)))
    else:  # fen_tidal
        # Woven reed eaves skirt + shell garlands + teal trim banner
        parts.append(box_part((-0.38, -1.12, 1.96), (2.8, 0.16, 0.22), mats["fen_teal"], (0.14, 0, 0)))
        for i in range(5):
            parts.append(stone((-1.45 + i * 0.54, -1.16, 1.82), (0.16, 0.12, 0.16), mats["fen_shell"]))
    return parts


def _sleeping_hut_material(reg_mat: str, stage: int, mats: dict) -> list[bpy.types.Object]:
    """Identical conical Sleeping Hut silhouette rendered across all 5 regional materials & 4 damage stages."""
    wall_mat = {
        "timber": mats["oak"],
        "stone": mats["crag_stone"],
        "hide": mats["skin"],
        "reed": mats["reed"],
        "volcanic_rock": mats["volc_rock"],
    }[reg_mat]
    roof_mat = {
        "timber": mats["bark"],
        "stone": mats["slate"] if "slate" in mats else mats["stone"],
        "hide": mats["fur_pelt"],
        "reed": mats["straw"],
        "volcanic_rock": mats["char"],
    }[reg_mat]

    if stage == 3:
        parts = []
        for i in range(8):
            a = i * 2.2
            r = 0.4 + (i % 3) * 0.42
            parts.append(stone((math.cos(a) * r, math.sin(a) * r, 0.10), (0.45, 0.40, 0.18), wall_mat if i % 2 else mats["char"], a))
        return parts

    parts = []
    # Lower conical hut base + upper conical roof (identical 3.2m diameter silhouette)
    if stage < 2:
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=1.65, radius2=1.05, depth=1.25, location=(0, 0, 0.625))
        b = bpy.context.active_object
        b.data.materials.append(wall_mat)
        parts.append(b)

        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=1.25 if stage == 0 else 1.15, radius2=0.12, depth=1.35 if stage == 0 else 1.05, location=(0, 0, 1.85 if stage == 0 else 1.65))
        r = bpy.context.active_object
        r.data.materials.append(roof_mat)
        parts.append(r)
        # Door flap & top FactionTrim pennant
        parts.append(box_part((0, -1.42, 0.56), (0.68, 0.16, 0.92), mats["char" if reg_mat == "volcanic_rock" else "oak"]))
        parts.append(box_part((0, 0.0, 2.55 if stage == 0 else 2.25), (0.42, 0.10, 0.34), mats["trim"]))
    else:
        bpy.ops.mesh.primitive_cone_add(vertices=8, radius1=1.55, radius2=0.85, depth=0.85, location=(0, 0, 0.42))
        b = bpy.context.active_object
        b.data.materials.append(mats["char"] if reg_mat != "stone" else wall_mat)
        parts.append(b)
        parts.append(timber((-1.1, -0.4, 0.12), (0.9, 0.5, 0.48), 0.10, mats["char"], True))
    return parts


def main() -> None:
    raw, glbs = O9_OUT / "raw", O9_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # 1. Six Playable Lineage Kits on Outpost Stockade (export GLBs + render Front 3/4 & Top-Down footprint check)
    for lin in LINEAGES:
        mats = reset()
        _add_o9_mats(mats)
        st = join_and_rename(w2_a5._build_refined_stockade(0, mats) + _lineage_dressing_parts(lin, mats), f"Stage_Intact_Dressing_{lin}")
        col = box_part((0, 0, 1.15), (4.8, 4.2, 2.3), mats["stone"])
        col.name = "Collider-convcolonly"
        export_gltf(glbs / f"outpost_kit_{lin}.glb", animated=False)

        mats = reset()
        _add_o9_mats(mats)
        bru.setup_render(width=440, height=340, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=36.0)
        cam = bru.ensure_camera()
        join_and_rename(w2_a5._build_refined_stockade(0, mats) + _lineage_dressing_parts(lin, mats), f"Kit_{lin}")
        bru.render_to_file(cam, (5.8, -5.8, 4.1), (0.0, 0.0, 1.05), raw / f"kit_{lin}_front.png", lens=38.0)
        bru.render_to_file(cam, (0.0, -0.4, 9.2), (0.0, 0.0, 0.0), raw / f"kit_{lin}_top.png", lens=38.0)

    # 2. Five Regional Materials on Sleeping Hut + 4 Damage Stages on Stone Hut
    for rmat in REG_MATS:
        mats = reset()
        _add_o9_mats(mats)
        for idx, sname in enumerate(("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")):
            join_and_rename(_sleeping_hut_material(rmat, idx, mats), sname)
        col = box_part((0, 0, 1.25), (3.4, 3.4, 2.5), mats["stone"])
        col.name = "Collider-convcolonly"
        export_gltf(glbs / f"hut_mat_{rmat}_stages.glb", animated=False)

        mats = reset()
        _add_o9_mats(mats)
        bru.setup_render(width=420, height=320, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=30.0)
        cam = bru.ensure_camera()
        join_and_rename(_sleeping_hut_material(rmat, 0, mats), f"Hut_{rmat}")
        bru.render_to_file(cam, (4.2, -4.6, 3.0), (0.0, 0.0, 1.0), raw / f"mat_{rmat}_intact.png", lens=38.0)

    for idx in range(4):
        mats = reset()
        _add_o9_mats(mats)
        bru.setup_render(width=400, height=300, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=30.0)
        cam = bru.ensure_camera()
        join_and_rename(_sleeping_hut_material("stone", idx, mats), f"Hut_Stone_{idx}")
        bru.render_to_file(cam, (4.2, -4.6, 3.0), (0.0, 0.0, 0.9), raw / f"mat_stone_stage_{idx}.png", lens=38.0)

    # 3. Terrain Foundation Plinth + Entry Steps on 15-degree hillside slope
    mats = reset()
    _add_o9_mats(mats)
    bru.setup_render(width=640, height=400, samples=14)
    bru.add_gallery_lights_and_ground(ground_size=40.0)
    # Replace flat ground with 15-deg sloped hillside mesh
    g = bpy.data.objects.get("GalleryGround")
    if g:
        g.rotation_euler = (0.0, math.radians(15), 0.0)
        g.location = (0.0, 0.0, -0.35)
    cam = bru.ensure_camera()
    # Outpost + deep stone plinth + 3 entry steps
    plinth = [
        stone((0.0, 0.0, -0.45), (5.2, 4.6, 1.15), mats["crag_stone"]),
        box_part((0.0, -2.55, -0.15), (1.8, 0.55, 0.35), mats["crag_stone"]),
        box_part((0.0, -3.05, -0.38), (1.8, 0.55, 0.35), mats["crag_stone"]),
    ]
    join_and_rename(w2_a5._build_refined_stockade(0, mats) + plinth, "Outpost_With_Plinth")
    bru.render_to_file(cam, (6.2, -7.2, 3.6), (0.0, -0.3, 0.8), raw / "plinth_slope_check.png", lens=36.0)

    print(f"Wave 3 O9 GB Pilot (11 GLBs + 22 renders) written to {O9_OUT}")


if __name__ == "__main__":
    main()
