"""Generate Batch A6 Combat Gear concepts & 3D blockouts (zone armour x 3 materials x 3 tiers + stuck projectiles).

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_a6_gear_concepts.py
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

from generate_crag_born import PilotMesh, body, buckler, head, limbs
from generate_tribesman_rig import joint, make_armature, material
from generate_examples import export_gltf
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave1-concept" / "a6"
RAW_DIR = OUT_DIR / "raw"
GLB_DIR = OUT_DIR / "glbs"

MATERIALS = ("padded_hide", "layered_leather", "bone_wood")
TIERS = (1, 2, 3)


def _setup_armour_materials(mesh: PilotMesh) -> None:
    extra = {
        "pad_main": material("Mat_PaddedHide", (0.44, 0.31, 0.19), 0.96),
        "pad_trim": material("Mat_PaddedFur", (0.58, 0.45, 0.28), 0.98),
        "lth_main": material("Mat_LayeredLeather", (0.31, 0.15, 0.075), 0.91),
        "lth_dark": material("Mat_BoiledLeather", (0.19, 0.095, 0.052), 0.89),
        "plate_bone": material("Mat_PlateBone", (0.76, 0.66, 0.45), 0.90),
        "plate_wood": material("Mat_PlateWood", (0.27, 0.14, 0.06), 0.94),
        "obsidian": material("Mat_ObsidianAccent", (0.075, 0.068, 0.090), 0.85),
        "blood_ring": material("Mat_EntryRing", (0.36, 0.045, 0.035), 0.88),
    }
    mesh.materials.update(extra)


def add_head_armour(mesh: PilotMesh, mat_type: str, tier: int) -> None:
    if mat_type == "padded_hide":
        # Thick quilted fur/hide cap + cheek flaps at T2/T3 + fur crest at T3
        mesh.tube([
            ((0.0, -0.015, 1.72), 0.168, 0.162, "Head"),
            ((0.0, -0.012, 1.81), 0.172, 0.166, "Head"),
            ((0.0, -0.018, 1.89), 0.132, 0.136, "Head"),
            ((0.0, -0.025, 1.93), 0.072, 0.078, "Head"),
        ], ["pad_main", "pad_trim", "pad_main"], sides=10)
        if tier >= 2:
            for side in (-1, 1):
                mesh.tube([
                    (joint(side, 0.142, 0.015, 1.74), 0.044, 0.068, "Head"),
                    (joint(side, 0.132, 0.028, 1.59), 0.038, 0.056, "Head"),
                ], ["pad_trim"], sides=7)
        if tier >= 3:
            mesh.tube([
                ((0.0, 0.02, 1.91), 0.060, 0.125, "Head"),
                ((0.0, -0.04, 1.97), 0.052, 0.135, "Head"),
            ], ["trim"], sides=8)
    elif mat_type == "layered_leather":
        # Rawhide helm with overlapping lames & neck curtain
        mesh.tube([
            ((0.0, -0.020, 1.73), 0.162, 0.155, "Head"),
            ((0.0, -0.010, 1.82), 0.166, 0.158, "Head"),
            ((0.0, -0.008, 1.90), 0.118, 0.122, "Head"),
        ], ["lth_main", "lth_dark"], sides=10)
        mesh.bar((-0.148, 0.055, 1.74), (0.148, 0.055, 1.74), 0.026, "trim", "Head")
        if tier >= 2:
            # Rear neck guard lames
            for k in range(2):
                z = 1.69 - k * 0.065
                mesh.tube([
                    ((0.0, -0.095, z), 0.150, 0.052, "Head"),
                    ((0.0, -0.105, z - 0.05), 0.156, 0.050, "Head"),
                ], ["lth_dark" if k else "lth_main"], sides=8)
        if tier >= 3:
            # Nasal bar + brow ridge plate
            mesh.bar((0.0, 0.165, 1.77), (0.0, 0.175, 1.65), 0.020, "lth_dark", "Head")
            mesh.bar((-0.095, 0.145, 1.77), (0.095, 0.145, 1.77), 0.022, "trim", "Head")
    else:  # bone_wood
        # Boar-rib / hardwood skullcap + bone brow crest + horns at T3
        mesh.tube([
            ((0.0, -0.010, 1.74), 0.162, 0.154, "Head"),
            ((0.0, -0.008, 1.83), 0.165, 0.158, "Head"),
            ((0.0, -0.010, 1.91), 0.105, 0.112, "Head"),
        ], ["plate_wood", "plate_bone"], sides=9)
        mesh.plate([(-0.12, 0.08, 1.74), (0.0, 0.12, 1.78), (0.12, 0.08, 1.74), (0.0, 0.10, 1.85)], 0.024, "plate_bone", "trim", "Head")
        if tier >= 2:
            for side in (-1, 1):
                mesh.bar(joint(side, 0.135, 0.045, 1.78), joint(side, 0.125, 0.065, 1.59), 0.026, "plate_bone", "Head")
        if tier >= 3:
            for side in (-1, 1):
                mesh.tube([
                    (joint(side, 0.125, 0.01, 1.84), 0.032, 0.032, "Head"),
                    (joint(side, 0.215, 0.03, 1.93), 0.020, 0.020, "Head"),
                    (joint(side, 0.235, 0.07, 2.02), 0.006, 0.006, "Head"),
                ], ["plate_bone", "obsidian"], sides=6)


def add_torso_armour(mesh: PilotMesh, mat_type: str, tier: int) -> None:
    if mat_type == "padded_hide":
        # Quilted heavy hide jerkin + fur collar + shoulder mantle at T2/T3
        mesh.tube([
            ((0.0, 0.010, 1.01), 0.252, 0.160, {"Hips": 0.55, "Spine": 0.45}),
            ((0.0, 0.005, 1.15), 0.264, 0.172, "Spine"),
            ((0.0, 0.008, 1.32), 0.335, 0.205, {"Spine": 0.30, "Chest": 0.70}),
            ((0.0, -0.002, 1.45), 0.352, 0.184, "Chest"),
        ], ["pad_main", "pad_trim", "pad_main"], sides=10)
        mesh.bar((-0.24, 0.175, 1.14), (0.24, 0.175, 1.14), 0.028, "trim", "Spine")
        if tier >= 2:
            # Padded fur collar / mantle
            mesh.tube([
                ((0.0, 0.0, 1.43), 0.365, 0.195, "Chest"),
                ((0.0, 0.0, 1.52), 0.245, 0.155, "Chest"),
            ], ["pad_trim"], sides=10)
        if tier >= 3:
            # Heavy fur pauldrons over shoulders
            for side in (-1, 1):
                mesh.tube([
                    (joint(side, 0.24, 0.0, 1.49), 0.125, 0.135, "Chest"),
                    (joint(side, 0.33, 0.0, 1.40), 0.135, 0.142, f"UpperArm.{ 'L' if side > 0 else 'R' }"),
                ], ["pad_trim"], sides=8)
    elif mat_type == "layered_leather":
        # Overlapping lamellar leather cuirass + cross straps
        for band, z0, z1, r_w, r_d, surf in [
            (0, 1.00, 1.13, 0.246, 0.152, "lth_dark"),
            (1, 1.13, 1.29, 0.278, 0.174, "lth_main"),
            (2, 1.29, 1.46, 0.346, 0.184, "lth_dark" if tier >= 2 else "lth_main"),
        ]:
            bone_w = {"Hips": 0.6, "Spine": 0.4} if band == 0 else ("Spine" if band == 1 else "Chest")
            mesh.tube([
                ((0.0, 0.004, z0), r_w, r_d, bone_w),
                ((0.0, 0.004, z1), r_w + 0.014, r_d + 0.010, bone_w),
            ], [surf], sides=10)
        mesh.bar((-0.24, 0.172, 1.28), (0.24, 0.172, 1.28), 0.022, "trim", "Chest")
        if tier >= 2:
            for side in (-1, 1):
                mesh.plate([
                    (side * 0.22, 0.0, 1.48),
                    (side * 0.39, 0.0, 1.42),
                    (side * 0.35, 0.0, 1.31),
                    (side * 0.20, 0.0, 1.36),
                ], 0.085, "lth_dark", "trim", "Chest")
        if tier >= 3:
            # Chest crest buckle & twin waist tassets
            mesh.bar((-0.14, 0.185, 1.36), (0.14, 0.185, 1.36), 0.032, "trim", "Chest")
            for side in (-1, 1):
                mesh.plate([
                    (side * 0.10, 0.15, 1.04),
                    (side * 0.24, 0.12, 1.04),
                    (side * 0.26, 0.13, 0.85),
                    (side * 0.11, 0.16, 0.85),
                ], 0.024, "lth_main", "trim", "Hips")
    else:  # bone_wood
        # Hardwood & rib-bone slat cuirass
        mesh.tube([
            ((0.0, 0.006, 1.05), 0.244, 0.152, "Spine"),
            ((0.0, 0.004, 1.44), 0.342, 0.180, "Chest"),
        ], ["plate_wood"], sides=10)
        ribs = 3 + tier
        for i in range(ribs):
            rz = 1.12 + i * (0.28 / max(1, ribs - 1))
            rw = 0.21 + i * 0.022
            mesh.bar((-rw, 0.175, rz), (rw, 0.175, rz + 0.02), 0.021, "plate_bone", "Chest")
            mesh.bar((-rw, -0.165, rz), (rw, -0.165, rz + 0.02), 0.021, "plate_bone", "Chest")
        if tier >= 2:
            for side in (-1, 1):
                mesh.bar(joint(side, 0.23, 0.06, 1.49), joint(side, 0.36, 0.02, 1.38), 0.045, "plate_bone", "Chest")
        if tier >= 3:
            # Obsidian & bone breastplate spike crest
            mesh.plate([(-0.08, 0.18, 1.32), (0.08, 0.18, 1.32), (0.0, 0.21, 1.46)], 0.026, "obsidian", "trim", "Chest")


def add_arm_armour(mesh: PilotMesh, mat_type: str, tier: int) -> None:
    surf = {"padded_hide": "pad_main", "layered_leather": "lth_main", "bone_wood": "plate_wood"}[mat_type]
    acc = {"padded_hide": "pad_trim", "layered_leather": "lth_dark", "bone_wood": "plate_bone"}[mat_type]
    for side, label in [(1, "L"), (-1, "R")]:
        arm, forearm = f"UpperArm.{label}", f"LowerArm.{label}"
        # Forearm bracer (all tiers)
        mesh.tube([
            (joint(side, 0.398, 0.010, 1.12), 0.116, 0.110, forearm),
            (joint(side, 0.436, 0.018, 0.99), 0.092, 0.086, forearm),
        ], [surf], sides=8)
        if mat_type == "bone_wood":
            mesh.bar(joint(side, 0.445, 0.055, 1.11), joint(side, 0.478, 0.055, 1.00), 0.022, acc, forearm)
        elif mat_type == "layered_leather":
            mesh.bar(joint(side, 0.370, 0.015, 1.05), joint(side, 0.465, 0.015, 1.05), 0.024, "trim", forearm)
        # Upper-arm guard at T2+
        if tier >= 2:
            mesh.tube([
                (joint(side, 0.285, 0.0, 1.38), 0.128, 0.126, arm),
                (joint(side, 0.345, 0.0, 1.25), 0.106, 0.104, arm),
            ], [acc], sides=8)
        # Elbow cop / spike at T3
        if tier >= 3:
            mesh.bar(joint(side, 0.375, -0.04, 1.20), joint(side, 0.445, -0.07, 1.19), 0.036, "obsidian" if mat_type == "bone_wood" else "trim", arm)


def add_leg_armour(mesh: PilotMesh, mat_type: str, tier: int) -> None:
    surf = {"padded_hide": "pad_main", "layered_leather": "lth_main", "bone_wood": "plate_wood"}[mat_type]
    acc = {"padded_hide": "pad_trim", "layered_leather": "lth_dark", "bone_wood": "plate_bone"}[mat_type]
    for side, label in [(1, "L"), (-1, "R")]:
        thigh, calf = f"UpperLeg.{label}", f"LowerLeg.{label}"
        # Shin greaves (all tiers)
        mesh.tube([
            (joint(side, 0.148, 0.002, 0.42), 0.114, 0.106, calf),
            (joint(side, 0.148, -0.012, 0.21), 0.088, 0.084, calf),
        ], [surf], sides=8)
        if mat_type == "bone_wood":
            mesh.bar(joint(side, 0.148, 0.085, 0.42), joint(side, 0.148, 0.075, 0.21), 0.028, acc, calf)
        elif mat_type == "padded_hide":
            mesh.tube([
                (joint(side, 0.148, 0.0, 0.44), 0.122, 0.114, calf),
                (joint(side, 0.148, 0.0, 0.36), 0.120, 0.112, calf),
            ], [acc], sides=8)
        # Thigh cuisses at T2+
        if tier >= 2:
            mesh.tube([
                (joint(side, 0.130, 0.0, 0.86), 0.138, 0.138, thigh),
                (joint(side, 0.140, 0.012, 0.62), 0.112, 0.110, thigh),
            ], [acc], sides=8)
        # Knee plate at T3
        if tier >= 3:
            mesh.bar(joint(side, 0.11, 0.095, 0.52), joint(side, 0.19, 0.095, 0.52), 0.036, "trim" if mat_type != "bone_wood" else "obsidian", thigh)


def build_armour_mesh(armature, zones: set[str], mat_type: str, tier: int, include_body: bool = True) -> None:
    mesh = PilotMesh("crag_born")
    _setup_armour_materials(mesh)
    if include_body:
        body(mesh, "broad", "crag_born")
        head(mesh, "broad", "crag_born")
        limbs(mesh, "broad", "crag_born")
    if "head" in zones:
        add_head_armour(mesh, mat_type, tier)
    if "torso" in zones:
        add_torso_armour(mesh, mat_type, tier)
    if "arms" in zones:
        add_arm_armour(mesh, mat_type, tier)
    if "legs" in zones:
        add_leg_armour(mesh, mat_type, tier)
    mesh.build(armature)


def build_stuck_projectile_mesh(kind: str) -> PilotMesh:
    """Build a standalone stuck arrow or stuck javelin prop (origin = entry point, +Z = outward shaft)."""
    mesh = PilotMesh("crag_born")
    _setup_armour_materials(mesh)
    if kind == "arrow":
        mesh.bar((0, 0, -0.02), (0, 0, 0.02), 0.028, "blood_ring", "Chest")
        mesh.bar((0, 0, 0.0), (0, 0, 0.52), 0.015, "wood", "Chest")
        mesh.plate([(-0.048, 0, 0.42), (0.048, 0, 0.42), (0.030, 0, 0.55), (-0.034, 0, 0.54)], 0.010, "straw", "bone", "Chest")
    else:  # javelin
        mesh.bar((0, 0, -0.02), (0, 0, 0.03), 0.044, "blood_ring", "Chest")
        mesh.bar((0, 0, 0.0), (0, 0, 0.92), 0.026, "wood", "Chest")
        mesh.bar((0, 0, 0.48), (0, 0, 0.68), 0.034, "leather", "Chest")
        mesh.bar((0, 0, 0.68), (0, 0, 0.76), 0.030, "trim", "Chest")
    return mesh


def _render_char(cam, out_path: Path, front=True, dist=2.8, height=1.18, lens=42.0) -> None:
    if front:
        loc = (dist * 0.48, dist * 0.88, height + 0.35)
    else:
        loc = (-dist * 0.52, -dist * 0.85, height + 0.42)
    bru.render_to_file(cam, loc, (0.0, 0.0, height), out_path, lens=lens)


def export_zone_glb(zone: str, mat_type: str, tier: int) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = make_armature()
    build_armour_mesh(armature, {zone}, mat_type, tier, include_body=False)
    export_gltf(GLB_DIR / f"armour_{zone}_{mat_type}_t{tier}.glb", animated=False)


def main() -> None:
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    GLB_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Export representative blockout GLBs (all 4 zones for each material at T1..T3)
    for mat_type in MATERIALS:
        for tier in TIERS:
            for zone in ("head", "torso", "arms", "legs"):
                export_zone_glb(zone, mat_type, tier)

    # Export stuck projectile GLBs
    for proj in ("arrow", "javelin"):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        armature = make_armature()
        pm = build_stuck_projectile_mesh(proj)
        pm.build(armature)
        export_gltf(GLB_DIR / f"stuck_{proj}.glb", animated=False)

    # 2. Render 3x3 Armour Matrix (Front & Rear 3/4)
    for mat_type in MATERIALS:
        for tier in TIERS:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            bru.setup_render(width=360, height=440, samples=16)
            bru.add_gallery_lights_and_ground(ground_size=24.0)
            cam = bru.ensure_camera()
            armature = make_armature()
            build_armour_mesh(armature, {"head", "torso", "arms", "legs"}, mat_type, tier, include_body=True)
            _render_char(cam, RAW_DIR / f"mat_{mat_type}_t{tier}_front.png", front=True)
            _render_char(cam, RAW_DIR / f"mat_{mat_type}_t{tier}_rear.png", front=False)

    # 3. Render Zone Coverage Breakdown (Close + 12m Gameplay Zoom)
    zone_cases = [
        ("none", set(), "padded_hide", 1),
        ("head", {"head"}, "bone_wood", 2),
        ("torso", {"torso"}, "layered_leather", 2),
        ("arms", {"arms"}, "padded_hide", 2),
        ("legs", {"legs"}, "bone_wood", 2),
        ("mixed", {"head", "torso", "arms", "legs"}, "mixed", 3),
    ]
    for cname, zset, mtype, tier in zone_cases:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bru.setup_render(width=360, height=440, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=30.0)
        cam = bru.ensure_camera()
        armature = make_armature()
        if mtype == "mixed":
            mesh = PilotMesh("crag_born")
            _setup_armour_materials(mesh)
            body(mesh, "broad", "crag_born")
            head(mesh, "broad", "crag_born")
            limbs(mesh, "broad", "crag_born")
            add_head_armour(mesh, "bone_wood", 3)
            add_torso_armour(mesh, "layered_leather", 2)
            add_arm_armour(mesh, "padded_hide", 2)
            add_leg_armour(mesh, "bone_wood", 2)
            mesh.build(armature)
        else:
            build_armour_mesh(armature, zset, mtype, tier, include_body=True)
        _render_char(cam, RAW_DIR / f"zone_{cname}_close.png", front=True, dist=2.8, height=1.12)
        # 12m gameplay zoom camera (58 deg FOV ~= 31mm lens on 36mm sensor)
        bru.render_to_file(cam, (3.2, 10.6, 5.4), (0.0, 0.0, 1.0), RAW_DIR / f"zone_{cname}_12m.png", lens=31.0)

    # 4. Render Stuck Projectiles (standalone closeups + embedded in body & buckler)
    for proj in ("arrow", "javelin"):
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bru.setup_render(width=420, height=360, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=16.0)
        cam = bru.ensure_camera()
        armature = make_armature()
        pm = build_stuck_projectile_mesh(proj)
        obj = pm.build_mesh(f"Stuck_{proj}")
        obj.rotation_euler = (math.radians(65), 0.0, math.radians(25))
        obj.location = (0.0, 0.0, 0.28)
        bru.render_to_file(cam, (0.85, 0.95, 0.65), (0.0, 0.0, 0.38), RAW_DIR / f"proj_{proj}_solo.png", lens=44.0)

    # Embedded showcase on warrior w/ buckler
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bru.setup_render(width=540, height=480, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=24.0)
    cam = bru.ensure_camera()
    armature = make_armature()
    build_armour_mesh(armature, {"torso", "arms"}, "layered_leather", 2, include_body=True)
    # Buckler on L hand
    bmesh = PilotMesh("crag_born")
    _setup_armour_materials(bmesh)
    buckler(bmesh)
    bobj = bmesh.build_mesh("Buckler")
    bobj.location = (0.48, 0.10, 0.96)
    bobj.rotation_euler = (0.0, 0.0, math.radians(-22))
    # Stuck arrows in torso, shoulder, and buckler + javelin in chest
    for idx, (kind, pos, rot) in enumerate([
        ("arrow", (-0.12, 0.16, 1.38), (math.radians(-68), 0.0, math.radians(-14))),
        ("arrow", (0.52, 0.24, 1.02), (math.radians(-78), 0.0, math.radians(-24))),
        ("javelin", (0.14, 0.17, 1.24), (math.radians(-58), 0.0, math.radians(18))),
    ]):
        pm = build_stuck_projectile_mesh(kind)
        pobj = pm.build_mesh(f"Embedded_{idx}")
        pobj.location = pos
        pobj.rotation_euler = rot
    _render_char(cam, RAW_DIR / "proj_embedded_showcase.png", front=True, dist=2.3, height=1.18, lens=42.0)
    print(f"A6 Combat Gear raw renders & GLBs written to {OUT_DIR}")


if __name__ == "__main__":
    main()
