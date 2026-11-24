"""Wave 2 Stage 2 3D Blockouts for Batch A5 (Refined Outpost Alt A) and Batch A6 (Refined Gear + Cross-Lineage Fit).

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w2_a5_a6_blockouts.py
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

from generate_examples import box_part, export_gltf, join_and_rename, mesh_part, reset, stone, timber
from generate_crag_born import PilotMesh, body, buckler, head, limbs
from generate_tribesman_rig import joint, make_armature, material
import gen_a6_gear_concepts as a6_c
import blender_render_utils as bru

W2_ROOT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave2-blockout"
A5_OUT = W2_ROOT / "a5"
A6_OUT = W2_ROOT / "a6"
STAGES = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")


def _build_refined_stockade(stage: int, mats) -> list[bpy.types.Object]:
    """Refined Alt A: Timber Supply Stockade (~5.0 x 4.4 m) with rafters, lashings, crates, sacks & brazier."""
    if stage == 3:
        parts = []
        for i in range(10):
            a = i * 2.15
            r = 0.5 + (i % 4) * 0.42
            parts.append(stone((math.cos(a) * r, math.sin(a) * r, 0.08), (0.44, 0.38, 0.16 + (i % 2) * 0.10), mats["stone" if i % 3 else "char"], a))
        parts.append(timber((-1.4, -0.3, 0.10), (1.1, 0.4, 0.14), 0.11, mats["char"], True))
        parts.append(box_part((0.1, 0.1, 0.08), (2.1, 1.7, 0.11), mats["char"], (0, 0, 0.12)))
        return parts

    parts = []
    # Earth plinth + raised timber supply deck
    parts.append(stone((0.0, 0.0, 0.09), (4.8, 4.2, 0.18), mats["earth"]))
    if stage < 2:
        parts.append(box_part((-0.38, 0.12, 0.24), (2.8, 2.4, 0.14), mats["oak"]))
        # Deck border trim beams
        parts.append(timber((-1.78, -1.06, 0.28), (1.02, -1.06, 0.28), 0.065, mats["bark"]))
    else:
        parts.append(box_part((-0.38, 0.12, 0.18), (2.5, 2.1, 0.12), mats["char"], (0.05, -0.08, 0.03)))

    # 4 corner posts + lashing collars + diagonal brace
    post_h = (2.22, 1.92, 1.05)[stage]
    for sx in (-1.62, 0.88):
        for sy in (-0.98, 1.18):
            if stage == 2 and sx > 0 and sy < 0:
                continue
            hc = post_h * (0.86 if (stage == 1 and sx > 0) else 1.0)
            parts.append(timber((sx, sy, 0.14), (sx * 0.96, sy * 0.96, hc), 0.115, mats["oak" if stage < 2 else "char"], stage > 0))
            if stage < 2:
                parts.append(timber((sx * 0.96, sy * 0.96, hc - 0.18), (sx * 0.96, sy * 0.96, hc - 0.06), 0.145, mats["reed"]))

    if stage < 2:
        # Cross rafters & pitched hide-and-thatch roof
        tilt = (0.14, 0.0, 0.0) if stage == 0 else (0.23, 0.11, 0.04)
        for rx in (-1.45, -0.38, 0.70):
            parts.append(timber((rx, -1.05, post_h - 0.14), (rx, 1.25, post_h + 0.16), 0.068, mats["bark"]))
        parts.append(box_part((-0.38, 0.10, post_h + 0.08), (3.05, 2.65, 0.13), mats["reed"], tilt))
        parts.append(box_part((-0.38, 0.12, post_h + 0.16), (2.60, 2.05, 0.08), mats["skin"], tilt))
        # Front eaves trim strip
        parts.append(box_part((-0.38, -1.16, post_h - 0.10), (2.85, 0.10, 0.22), mats["trim"], tilt))

    # Rear & left half-palisade stakes w/ horizontal rail
    stake_n = 8 - stage * 2
    for i in range(stake_n):
        px = -2.05 + i * 0.50
        sh = 1.48 - (i % 2) * 0.16 - stage * 0.28
        parts.append(timber((px, 1.62, 0.05), (px + 0.04 * stage, 1.58, max(0.35, sh)), 0.095, mats["oak" if stage < 2 else "char"], True))
    if stage < 2:
        parts.append(timber((-2.08, 1.52, 0.95), (1.35, 1.52, 0.95), 0.055, mats["bark"]))

    # Supply crates, grain sacks & stacked timber
    for idx, (cx, cy, cz, sc, rot) in enumerate([
        (-1.12, -0.46, 0.31, 0.95, 0.08),
        (-0.44, -0.52, 0.31, 0.88, -0.22),
        (-1.02, 0.42, 0.31, 0.92, 0.35),
    ]):
        if stage == 2 and idx > 0:
            continue
        if stage == 1 and idx == 2:
            continue
        parts.append(box_part((cx, cy, cz + 0.19 * sc), (0.54 * sc, 0.46 * sc, 0.38 * sc), mats["oak"], (0, 0, rot)))
        parts.append(box_part((cx, cy, cz + 0.40 * sc), (0.58 * sc, 0.50 * sc, 0.06 * sc), mats["reed"], (0, 0, rot)))
    if stage < 2:
        # Grain sacks & log bundle
        parts.append(stone((0.28, 0.36, 0.46), (0.55, 0.42, 0.36), mats["straw"], 0.25))
        parts.append(stone((0.54, 0.12, 0.42), (0.48, 0.38, 0.32), mats["reed"], -0.35))
        for k in range(2):
            parts.append(timber((-0.15, -0.68 - k * 0.16, 0.36), (0.68, -0.68 - k * 0.16, 0.36), 0.085, mats["bark"]))

    # Corner stone brazier + tall banner mast
    parts.append(stone((1.58, -0.82, 0.24), (0.94, 0.90, 0.48), mats["stone"]))
    if stage < 2:
        parts.append(stone((1.58, -0.82, 0.52), (0.46, 0.44, 0.34), mats["coal"]))
    pole_h = (3.35, 2.75, 1.38)[stage]
    parts.append(timber((1.54, 0.82, 0.10), (1.54 + 0.10 * stage, 0.82, pole_h), 0.088, mats["oak"], stage > 0))
    if stage < 2:
        parts.append(timber((1.54, 0.82, pole_h - 0.14), (1.54, 0.04, pole_h - 0.14), 0.048, mats["bone"]))
        parts.append(box_part((1.54, 0.38, pole_h - 0.46), (0.12, 0.82, 0.62), mats["trim"], (0.0, 0.06 * stage, 0.0)))
    return parts


def _add_outpost_anchors(stage_obj, stage_idx: int, mats) -> list[bpy.types.Object]:
    created = []
    if stage_idx < 3:
        bpy.context.view_layer.update()
        flame_mat = mats["coal"].copy()
        sh = flame_mat.node_tree.nodes.get("Principled BSDF")
        sh.inputs["Emission Color"].default_value = (1.0, 0.26, 0.03, 1.0)
        sh.inputs["Emission Strength"].default_value = (1.4, 0.9, 0.45)[stage_idx]
        tips = [stone((x, 0.0, h * 0.35), (0.16, 0.18, h), flame_mat, x * 2) for x, h in [(-0.08, 0.24), (0.04, 0.36), (0.10, 0.18)]]
        flame = join_and_rename(tips, f"FlameMesh_{stage_idx}")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        flame.parent = stage_obj
        flame.matrix_world = Vector((1.58, -0.82, 0.56)) and __import__("mathutils").Matrix.Translation(Vector((1.58, -0.82, 0.56)))
        created.append(flame)

        lamp = bpy.data.lights.new(f"OutpostBrazierLight_{stage_idx}", "POINT")
        lamp.color = (1.0, 0.46, 0.14)
        lamp.energy = (0.9, 0.55, 0.25)[stage_idx]
        lobj = bpy.data.objects.new(f"OutpostBrazierLight_{stage_idx}", lamp)
        bpy.context.scene.collection.objects.link(lobj)
        lobj.parent = stage_obj
        lobj.matrix_world = __import__("mathutils").Matrix.Translation(Vector((1.58, -0.82, 0.88)))
        created.append(lobj)
    return created


def build_a5() -> None:
    raw = A5_OUT / "raw"
    glbs = A5_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # 1. Export refined GLB
    mats = reset()
    stage_objs = []
    for idx, sname in enumerate(STAGES):
        st = join_and_rename(_build_refined_stockade(idx, mats), sname)
        _add_outpost_anchors(st, idx, mats)
        stage_objs.append(st)
    col = box_part((0.0, 0.0, 1.15), (4.8, 4.2, 2.3), mats["stone"])
    col.name = "Collider-convcolonly"
    export_gltf(glbs / "outpost_stockade_w2_stages.glb", animated=False, lights=True)

    # 2. 1:1 Camp Context Lineup (Crag-Born + Outpost + Sleeping Hut + Watchtower)
    mats = reset()
    bru.setup_render(width=760, height=440, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=56.0)
    cam = bru.ensure_camera()
    outpost = join_and_rename(_build_refined_stockade(0, mats), "Outpost_Intact")
    _add_outpost_anchors(outpost, 0, mats)
    bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Tribesman", location=(-3.4, -1.7, 0.0))
    bru.import_glb_group("assets/models/buildings/sleeping_hut_stages.glb", "Ref_Hut", location=(4.7, 0.8, 0.0), keep_objects=("Stage_Intact",))
    bru.import_glb_group("assets/models/buildings/watchtower_stages.glb", "Ref_Tower", location=(-4.6, 2.6, 0.0), keep_objects=("Stage_Intact",))
    bru.render_to_file(cam, (0.4, -12.2, 5.8), (0.2, 0.3, 1.15), raw / "a5_camp_context.png", lens=35.0)

    # 3. 4 Turntable views
    mats = reset()
    bru.setup_render(width=440, height=330, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=36.0)
    cam = bru.ensure_camera()
    st0 = join_and_rename(_build_refined_stockade(0, mats), "Outpost_Intact")
    _add_outpost_anchors(st0, 0, mats)
    for vname, loc, tgt in [
        ("front34", (6.2, -6.2, 4.3), (0.0, 0.0, 0.95)),
        ("side", (8.2, 0.0, 3.2), (0.0, 0.0, 0.95)),
        ("rear34", (-6.2, 6.2, 4.3), (0.0, 0.0, 0.95)),
        ("top", (0.0, -0.5, 9.4), (0.0, 0.0, 0.0)),
    ]:
        bru.render_to_file(cam, loc, tgt, raw / f"a5_tt_{vname}.png", lens=38.0)

    # 4. 4 Damage Stages
    for idx, sname in enumerate(STAGES):
        mats = reset()
        bru.setup_render(width=440, height=330, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=36.0)
        cam = bru.ensure_camera()
        st = join_and_rename(_build_refined_stockade(idx, mats), sname)
        _add_outpost_anchors(st, idx, mats)
        bru.render_to_file(cam, (5.8, -5.8, 4.0), (0.0, 0.0, 0.85), raw / f"a5_stage_{idx}.png", lens=38.0)


def _add_refined_collar_and_crest(mesh: PilotMesh, mat_type: str, tier: int) -> None:
    """Extra 12m silhouette enhancement for Wave 2 A6."""
    if tier >= 2:
        # High-visibility FactionTrim chest sash + shoulder trim lip
        mesh.bar((-0.26, 0.175, 1.38), (0.26, 0.175, 1.22), 0.024, "trim", "Chest")
    if tier == 3 and mat_type == "padded_hide":
        # Heavy fur shoulder cowl
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.22, 0.02, 1.50), 0.135, 0.145, "Chest"),
                (joint(side, 0.35, 0.01, 1.39), 0.148, 0.155, f"UpperArm.{'L' if side > 0 else 'R'}"),
            ], ["pad_trim"], sides=8)


def build_a6() -> None:
    raw = A6_OUT / "raw"
    glbs = A6_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # Export refined T3 showcase GLB
    for mat_type in ("padded_hide", "layered_leather", "bone_wood"):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        armature = make_armature()
        mesh = PilotMesh("crag_born")
        a6_c._setup_armour_materials(mesh)
        a6_c.add_head_armour(mesh, mat_type, 3)
        a6_c.add_torso_armour(mesh, mat_type, 3)
        a6_c.add_arm_armour(mesh, mat_type, 3)
        a6_c.add_leg_armour(mesh, mat_type, 3)
        _add_refined_collar_and_crest(mesh, mat_type, 3)
        mesh.build(armature)
        export_gltf(glbs / f"armour_full_{mat_type}_t3_w2.glb", animated=False)

    # Cross-lineage fit checks: Crag-Born, Goliath, Stalker wearing Mixed T2/T3 & Bone T3
    lineage_specs = [
        ("crag_born", (1.00, 1.00, 1.00)),
        ("goliath", (1.10, 1.10, 1.15)),
        ("stalker", (0.94, 0.94, 1.08)),
    ]
    for lin, scale in lineage_specs:
        for load_key, m_fn in [
            ("mixed", lambda m: (a6_c.add_head_armour(m, "bone_wood", 3), a6_c.add_torso_armour(m, "layered_leather", 2), a6_c.add_arm_armour(m, "padded_hide", 2), a6_c.add_leg_armour(m, "bone_wood", 2), _add_refined_collar_and_crest(m, "layered_leather", 2))),
            ("hide_t3", lambda m: (a6_c.add_head_armour(m, "padded_hide", 3), a6_c.add_torso_armour(m, "padded_hide", 3), a6_c.add_arm_armour(m, "padded_hide", 3), a6_c.add_leg_armour(m, "padded_hide", 3), _add_refined_collar_and_crest(m, "padded_hide", 3))),
        ]:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bru.setup_render(width=360, height=440, samples=16)
            bru.add_gallery_lights_and_ground(ground_size=30.0)
            cam = bru.ensure_camera()
            armature = make_armature()
            mesh = PilotMesh(lin)
            a6_c._setup_armour_materials(mesh)
            body(mesh, "broad", lin)
            head(mesh, "broad", lin)
            limbs(mesh, "broad", lin)
            m_fn(mesh)
            mesh.build(armature)
            armature.scale = scale
            bru.render_to_file(cam, (1.4, 2.5, 1.65), (0.0, 0.0, 1.15), raw / f"fit_{lin}_{load_key}_close.png", lens=42.0)
            bru.render_to_file(cam, (3.2, 10.6, 5.4), (0.0, 0.0, 1.0), raw / f"fit_{lin}_{load_key}_12m.png", lens=31.0)

    # Refined embedded stuck projectiles showcase
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bru.setup_render(width=540, height=480, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=24.0)
    cam = bru.ensure_camera()
    armature = make_armature()
    mesh = PilotMesh("crag_born")
    a6_c._setup_armour_materials(mesh)
    body(mesh, "broad", "crag_born")
    head(mesh, "broad", "crag_born")
    limbs(mesh, "broad", "crag_born")
    a6_c.add_torso_armour(mesh, "layered_leather", 2)
    a6_c.add_arm_armour(mesh, "padded_hide", 2)
    _add_refined_collar_and_crest(mesh, "layered_leather", 2)
    mesh.build(armature)
    bmesh = PilotMesh("crag_born")
    a6_c._setup_armour_materials(bmesh)
    buckler(bmesh)
    bobj = bmesh.build_mesh("Buckler")
    bobj.location = (0.48, 0.10, 0.96)
    bobj.rotation_euler = (0.0, 0.0, math.radians(-22))
    for idx, (kind, pos, rot) in enumerate([
        ("arrow", (-0.14, 0.17, 1.38), (math.radians(-68), 0.0, math.radians(-14))),
        ("arrow", (0.52, 0.24, 1.02), (math.radians(-78), 0.0, math.radians(-24))),
        ("javelin", (0.14, 0.18, 1.24), (math.radians(-58), 0.0, math.radians(18))),
    ]):
        pm = a6_c.build_stuck_projectile_mesh(kind)
        pobj = pm.build_mesh(f"Embedded_{idx}")
        pobj.location = pos
        pobj.rotation_euler = rot
    bru.render_to_file(cam, (1.15, 2.05, 1.55), (0.0, 0.0, 1.18), raw / "a6_w2_embedded.png", lens=42.0)


def main() -> None:
    build_a5()
    build_a6()
    print(f"Wave 2 A5 & A6 3D blockouts written to {W2_ROOT}")


if __name__ == "__main__":
    main()
