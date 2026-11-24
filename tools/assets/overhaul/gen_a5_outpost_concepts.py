"""Generate Batch A5 Outpost concepts & 3D blockouts (3 architectural alternatives x 4 stages).

Run via Blender 4.5 LTS:
  .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_a5_outpost_concepts.py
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
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, export_gltf, join_and_rename, mesh_part, reset, stone, timber
import blender_render_utils as bru

STAGES = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave1-concept" / "a5"
RAW_DIR = OUT_DIR / "raw"
GLB_DIR = OUT_DIR / "glbs"


def _debris(mats, spread=1.35):
    parts = []
    for i in range(9):
        a = i * 2.25
        r = (0.45 + (i % 4) * 0.32) * spread
        parts.append(
            stone(
                (math.cos(a) * r, math.sin(a) * r, 0.09),
                (0.42 + (i % 3) * 0.12, 0.36, 0.17 + (i % 2) * 0.11),
                mats["stone" if i % 3 else "char"],
                a,
            )
        )
    return parts


def _supply_crate(pos, mats, scale=1.0, rot=0.0):
    x, y, z = pos
    return [
        box_part((x, y, z + 0.19 * scale), (0.52 * scale, 0.44 * scale, 0.38 * scale), mats["oak"], (0, 0, rot)),
        box_part((x, y, z + 0.40 * scale), (0.56 * scale, 0.48 * scale, 0.06 * scale), mats["reed"], (0, 0, rot)),
    ]


def build_alt_a_stockade(stage: int, mats) -> list[bpy.types.Object]:
    """Alt A: Timber Supply Stockade (~5.0 x 4.4 m) with half-palisade, supply deck, brazier & banner."""
    if stage == 3:
        parts = _debris(mats, 1.45)
        parts.append(timber((-1.3, -0.4, 0.10), (1.1, 0.5, 0.14), 0.11, mats["char"], True))
        parts.append(box_part((0.2, 0.1, 0.08), (1.8, 1.5, 0.12), mats["char"], (0, 0, 0.15)))
        return parts

    parts = []
    # Base plinth + loading deck
    parts.append(stone((0.0, 0.0, 0.09), (4.6, 4.0, 0.18), mats["earth"]))
    if stage < 2:
        parts.append(box_part((-0.35, 0.15, 0.24), (2.7, 2.3, 0.14), mats["oak"]))
    else:
        parts.append(box_part((-0.35, 0.15, 0.18), (2.5, 2.1, 0.12), mats["char"], (0.06, -0.09, 0.04)))

    # Corner posts & lean-to shelter roof
    post_h = (2.15, 1.88, 1.05)[stage]
    for sx in (-1.55, 0.85):
        for sy in (-0.95, 1.15):
            if stage == 2 and sx > 0 and sy < 0:
                continue
            h_cur = post_h * (0.85 if (stage == 1 and sx > 0) else 1.0)
            parts.append(timber((sx, sy, 0.14), (sx * 0.96, sy * 0.96, h_cur), 0.11, mats["bark" if stage < 2 else "char"], stage > 0))

    if stage < 2:
        tilt = (0.14, 0.0, 0.0) if stage == 0 else (0.24, 0.12, 0.04)
        parts.append(box_part((-0.35, 0.10, post_h + 0.04), (2.95, 2.55, 0.14), mats["reed"], tilt))
        parts.append(box_part((-0.35, 0.10, post_h + 0.12), (2.55, 1.95, 0.09), mats["skin"], tilt))

    # Half-palisade rear & side stakes
    stake_count = 7 - stage * 2
    for i in range(stake_count):
        px = -1.95 + i * 0.54
        sh = 1.42 - (i % 2) * 0.18 - stage * 0.28
        parts.append(timber((px, 1.58, 0.05), (px + 0.05 * stage, 1.54, max(0.35, sh)), 0.095, mats["oak" if stage < 2 else "char"], True))

    # Supply crates & barrels
    for idx, pos in enumerate([(-1.05, -0.45, 0.31), (-0.40, -0.52, 0.31), (-0.95, 0.45, 0.31)]):
        if stage == 2 and idx > 0:
            continue
        if stage == 1 and idx == 2:
            continue
        parts.extend(_supply_crate(pos, mats, 0.92, idx * 0.25))

    # Signal brazier + faction banner mast (+X/+Z front-right)
    parts.append(stone((1.55, -0.85, 0.22), (0.88, 0.86, 0.44), mats["stone"]))
    if stage < 2:
        parts.append(stone((1.55, -0.85, 0.48), (0.42, 0.40, 0.32), mats["coal"]))
    pole_h = (3.25, 2.65, 1.35)[stage]
    parts.append(timber((1.48, 0.85, 0.10), (1.48 + 0.12 * stage, 0.85, pole_h), 0.085, mats["oak"], stage > 0))
    if stage < 2:
        parts.append(box_part((1.48, 0.36, pole_h - 0.36), (0.12, 0.92, 0.56), mats["trim"], (0.0, 0.08 * stage, 0.0)))
    return parts


def build_alt_b_cairn(stage: int, mats) -> list[bpy.types.Object]:
    """Alt B: Stone-Cairn Waystation (~4.8 x 4.6 m) with dry-stone perimeter, pitched hide awning & tall cairn."""
    if stage == 3:
        parts = _debris(mats, 1.40)
        parts.append(stone((0.0, 0.0, 0.22), (1.35, 1.25, 0.42), mats["stone"]))
        return parts

    parts = []
    # Stone perimeter ring (open front -Y in Blender => +Z in Godot)
    stones_n = 11 - stage * 3
    for i in range(stones_n):
        ang = math.radians(-35 + i * (250.0 / max(1, stones_n - 1)))
        rx = math.cos(ang) * 1.95
        ry = math.sin(ang) * 1.75
        parts.append(stone((rx, ry, 0.28 - stage * 0.06), (0.85, 0.72, 0.62 - stage * 0.12), mats["stone"], ang))

    # Central stone loading plinth
    parts.append(stone((-0.2, 0.05, 0.14), (2.4, 2.0, 0.28), mats["chalk"]))
    # Pitched timber A-frame + hide cover
    ridge_h = (2.35, 1.95, 1.10)[stage]
    if stage < 2:
        for sx in (-1.05, 1.05):
            parts.append(timber((sx, -0.95, 0.18), (sx, 0.0, ridge_h), 0.095, mats["oak"]))
            parts.append(timber((sx, 0.95, 0.18), (sx, 0.0, ridge_h), 0.095, mats["oak"]))
        parts.append(timber((-1.15, 0.0, ridge_h), (1.15, 0.0, ridge_h), 0.09, mats["bark"]))
        for side in (-1, 1):
            verts = [
                (-1.12, side * 1.02, 0.28),
                (1.12, side * 1.02, 0.28),
                (1.12, 0.0, ridge_h + 0.08),
                (-1.12, 0.0, ridge_h + 0.08),
            ]
            parts.append(mesh_part("HideWing", verts, [(0, 1, 2, 3), (3, 2, 1, 0)], mats["skin" if side > 0 else "reed"]))
    else:
        parts.append(timber((-1.0, -0.6, 0.18), (0.6, 0.3, 0.85), 0.10, mats["char"], True))
        parts.append(timber((0.9, 0.7, 0.18), (-0.4, -0.2, 0.65), 0.10, mats["char"], True))

    # Tall landmark stone cairn + faction crest
    cairn_h = (2.95, 2.35, 1.25)[stage]
    parts.append(stone((1.55, 0.65, 0.32), (0.95, 0.90, 0.65), mats["stone"]))
    if stage < 2:
        parts.append(stone((1.55, 0.65, 0.82), (0.68, 0.64, 0.48), mats["chalk"]))
    parts.append(timber((1.55, 0.65, 0.75), (1.55 + 0.08 * stage, 0.65, cairn_h), 0.075, mats["oak"], stage > 0))
    parts.append(box_part((1.55, 0.65, cairn_h - 0.32), (0.62, 0.12, 0.44), mats["trim"], (0, 0, 0.25)))
    if stage < 2:
        parts.extend(_supply_crate((-0.55, 0.05, 0.28), mats, 0.95, 0.1))
        parts.extend(_supply_crate((0.35, 0.10, 0.28), mats, 0.85, -0.2))
    return parts


def build_alt_c_depot(stage: int, mats) -> list[bpy.types.Object]:
    """Alt C: Signal-Frame Depot (~5.2 x 4.0 m) with long porter awning, hitch rail, drying rack & roof totem."""
    if stage == 3:
        parts = _debris(mats, 1.45)
        parts.append(timber((-1.4, 0.3, 0.12), (1.3, -0.4, 0.15), 0.12, mats["char"], True))
        return parts

    parts = []
    parts.append(stone((0.0, 0.0, 0.08), (4.8, 3.6, 0.16), mats["earth"]))
    roof_h = (2.25, 1.95, 0.95)[stage]
    # 4 corner timber uprights + ridge
    for sx in (-1.65, 1.65):
        for sy in (-0.95, 0.95):
            if stage == 2 and sy < 0:
                continue
            parts.append(timber((sx, sy, 0.10), (sx * 0.92, sy * 0.92, roof_h - 0.45), 0.10, mats["oak" if stage < 2 else "char"], stage > 0))

    if stage < 2:
        parts.append(timber((-1.80, 0.0, roof_h), (1.80, 0.0, roof_h), 0.10, mats["bark"]))
        for side in (-1, 1):
            drop = 0.25 if (stage == 1 and side < 0) else 0.0
            verts = [
                (-1.85, side * 1.32, roof_h - 0.55 - drop),
                (1.85, side * 1.32, roof_h - 0.55 - drop),
                (1.78, 0.0, roof_h + 0.06),
                (-1.78, 0.0, roof_h + 0.06),
            ]
            parts.append(mesh_part("DepotRoof", verts, [(0, 1, 2, 3), (3, 2, 1, 0)], mats["reed" if side > 0 else "straw"]))
        # Roof-ridge faction totem & horn tips
        parts.append(box_part((0.0, -0.05, roof_h + 0.34), (0.85, 0.14, 0.52), mats["trim"]))
        for sx in (-1.82, 1.82):
            parts.append(timber((sx, 0.0, roof_h), (sx * 1.15, 0.0, roof_h + 0.48), 0.055, mats["bone"]))

    # Hitching rail on front (-Y)
    if stage < 2:
        for hx in (-1.25, 0.0):
            parts.append(timber((hx, -1.52, 0.05), (hx, -1.52, 0.92), 0.065, mats["oak"]))
        parts.append(timber((-1.32, -1.52, 0.84), (0.08, -1.52, 0.84), 0.055, mats["oak"]))

    # Stacked resource bales (timber logs + stone pile)
    for k in range(3 - stage):
        parts.append(timber((-1.15, 0.35 + k * 0.22, 0.25), (0.05, 0.35 + k * 0.22, 0.25), 0.11, mats["bark"]))
        parts.append(stone((0.85 + k * 0.24, 0.35, 0.26), (0.55, 0.48, 0.38), mats["stone"], k * 0.4))
    parts.extend(_supply_crate((0.95, -0.45, 0.16), mats, 0.95, 0.2))
    return parts


ALTERNATIVES = [
    ("alt_a", "Alt A: Timber Supply Stockade", build_alt_a_stockade),
    ("alt_b", "Alt B: Stone-Cairn Waystation", build_alt_b_cairn),
    ("alt_c", "Alt C: Signal-Frame Depot", build_alt_c_depot),
]


def export_outpost_glb(key: str, builder) -> Path:
    mats = reset()
    stage_objs = []
    for idx, stage_name in enumerate(STAGES):
        parts = builder(idx, mats)
        stage_objs.append(join_and_rename(parts, stage_name))

    collider = box_part((0.0, 0.0, 1.15), (4.8, 4.2, 2.3), mats["stone"])
    collider.name = "Collider-convcolonly"

    out_glb = GLB_DIR / f"outpost_{key}_stages.glb"
    export_gltf(out_glb, animated=False)
    return out_glb


def render_galleries() -> None:
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    GLB_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Export staged blockout GLBs
    for key, _, builder in ALTERNATIVES:
        export_outpost_glb(key, builder)

    # 2. Render scale comparisons (Outpost Intact vs Crag-Born Broad + Sleeping Hut Intact)
    for key, _, builder in ALTERNATIVES:
        mats = reset()
        bru.setup_render(width=640, height=440, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=48.0)
        cam = bru.ensure_camera()

        outpost = join_and_rename(builder(0, mats), "Outpost_Intact")
        outpost.location = Vector((0.0, 0.0, 0.0))

        # Import Crag-Born tribesman & Sleeping Hut for real 1:1 scale comparison
        bru.import_glb_group(
            "assets/models/characters/lineages/crag_born/crag_born_broad.glb",
            "Ref_Tribesman",
            location=(-3.4, -1.6, 0.0),
        )
        bru.import_glb_group(
            "assets/models/buildings/sleeping_hut_stages.glb",
            "Ref_Hut",
            location=(4.8, 1.2, 0.0),
            keep_objects=("Stage_Intact",),
        )
        bru.render_to_file(cam, (0.8, -10.5, 5.2), (0.6, 0.0, 1.1), RAW_DIR / f"{key}_scale.png", lens=36.0)

    # 3. Render turntables (4 views) + 4 damage stages for each alternative
    turntable_views = [
        ("front34", (6.2, -6.2, 4.3), (0.0, 0.0, 0.95)),
        ("side", (8.2, 0.0, 3.2), (0.0, 0.0, 0.95)),
        ("rear34", (-6.2, 6.2, 4.3), (0.0, 0.0, 0.95)),
        ("top", (0.0, -0.6, 9.2), (0.0, 0.0, 0.0)),
    ]
    for key, _, builder in ALTERNATIVES:
        # Turntable on Stage_Intact
        mats = reset()
        bru.setup_render(width=440, height=330, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=36.0)
        cam = bru.ensure_camera()
        join_and_rename(builder(0, mats), "Outpost_Intact")
        for vname, loc, tgt in turntable_views:
            bru.render_to_file(cam, loc, tgt, RAW_DIR / f"{key}_tt_{vname}.png", lens=38.0)

        # 4 damage stages
        for s_idx, s_name in enumerate(STAGES):
            mats = reset()
            bru.setup_render(width=440, height=330, samples=16)
            bru.add_gallery_lights_and_ground(ground_size=36.0)
            cam = bru.ensure_camera()
            join_and_rename(builder(s_idx, mats), s_name)
            bru.render_to_file(cam, (5.8, -5.8, 4.0), (0.0, 0.0, 0.85), RAW_DIR / f"{key}_stage_{s_idx}.png", lens=38.0)


def main() -> None:
    render_galleries()
    print(f"A5 Outpost raw renders & staged GLBs written to {OUT_DIR}")


if __name__ == "__main__":
    main()
