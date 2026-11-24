"""Wave 3 Batch A3: Five Remaining Regional Apex Creatures (Skinned GLBs + Hit-Zone Overlays + Scale Lineup).

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w3_a3_five_apex.py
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

from generate_examples import box_part, creature_bones, export_gltf, join_and_rename, reset, set_frames
from generate_village_building import make_flat_material
import generate_tribesman_rig as human
import generate_wildlife_lineup as wl
import blender_render_utils as bru

A3_OUT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave3-world-and-gb" / "a3"


def _add_mats(mats: dict) -> None:
    extra = {
        "aurochs_hide": (0.28, 0.21, 0.17),
        "aurochs_plate": (0.48, 0.45, 0.42),
        "mire_scale": (0.16, 0.30, 0.26),
        "mire_belly": (0.44, 0.50, 0.34),
        "terror_plumage": (0.58, 0.25, 0.13),
        "terror_beak": (0.78, 0.62, 0.26),
        "frost_fur": (0.62, 0.65, 0.69),
        "frost_mane": (0.84, 0.87, 0.90),
        "bog_shell": (0.21, 0.29, 0.17),
        "bog_moss": (0.34, 0.44, 0.22),
    }
    for k, rgb in extra.items():
        mats[k] = make_flat_material(f"Mat_{k.title()}", (*rgb, 1.0))


def _make_zone_material(name: str, rgba: tuple[float, float, float, float]):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.blend_method = "BLEND"
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Alpha"].default_value = rgba[3]
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


def _iron_aurochs(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.18, 1.38), (1.18, 2.55, 1.24), m["aurochs_hide"])
    wl.poly(parts, "Body", (0, 0.56, 1.58), (1.36, 1.15, 1.42), m["aurochs_hide"])
    wl.poly(parts, "Head", (0, 1.18, 1.42), (0.86, 0.98, 0.88), m["aurochs_plate"])
    wl.poly(parts, "Head", (0, 1.56, 1.24), (0.56, 0.58, 0.44), m["black"])
    wl.tapered_tail(parts, (0, -1.35, 1.32), (0.08, -1.92, 0.72), 0.08, m)
    for sign in (-1, 1):
        wl.rod(parts, "Head", (sign * 0.32, 1.22, 1.66), (sign * 0.84, 1.38, 1.72), 0.11, m["bone"])
        wl.rod(parts, "Head", (sign * 0.84, 1.38, 1.72), (sign * 0.78, 1.78, 2.02), 0.065, m["bone"])
        wl.poly(parts, "Head", (sign * 0.36, 1.32, 1.50), (0.10, 0.12, 0.09), m["eye"], detail=0)
    return parts


def _mire_leviathan(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.10, 0.62), (1.02, 2.65, 0.66), m["mire_scale"])
    wl.poly(parts, "Body", (0, -0.10, 0.44), (0.86, 2.25, 0.36), m["mire_belly"])
    for y in (0.72, 0.25, -0.22, -0.68):
        wl.poly(parts, "Body", (0, y, 0.98), (0.28, 0.38, 0.28), m["mire_belly"], 0.1, 0)
    wl.poly(parts, "Head", (0, 1.25, 0.70), (0.68, 1.15, 0.42), m["mire_scale"])
    wl.poly(parts, "Jaw", (0, 1.22, 0.50), (0.62, 1.08, 0.22), m["mire_belly"])
    wl.tapered_tail(parts, (0, -1.32, 0.62), (0.12, -2.85, 0.36), 0.22, m)
    for sign in (-1, 1):
        wl.poly(parts, "Head", (sign * 0.26, 1.12, 0.88), (0.12, 0.14, 0.10), m["eye"], detail=0)
        wl.rod(parts, "Head", (sign * 0.24, 1.62, 0.64), (sign * 0.24, 1.64, 0.48), 0.032, m["bone"])
    return parts


def _ochre_terrorbird(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.12, 1.48), (0.94, 1.56, 1.06), m["terror_plumage"])
    wl.poly(parts, "Body", (0, -0.82, 1.56), (0.58, 0.72, 0.48), m["terror_beak"])
    wl.rod(parts, "Head", (0, 0.48, 1.68), (0, 0.88, 2.38), 0.20, m["terror_plumage"])
    wl.poly(parts, "Head", (0, 0.96, 2.48), (0.48, 0.68, 0.48), m["terror_plumage"])
    wl.poly(parts, "Head", (0, 1.38, 2.46), (0.28, 0.66, 0.36), m["terror_beak"])
    wl.poly(parts, "Jaw", (0, 1.30, 2.24), (0.22, 0.52, 0.18), m["terror_beak"])
    wl.poly(parts, "Tail", (0, -1.05, 1.58), (0.42, 0.65, 0.28), m["terror_plumage"], detail=0)
    for sign in (-1, 1):
        wl.poly(parts, "Head", (sign * 0.20, 1.08, 2.56), (0.09, 0.11, 0.09), m["eye"], detail=0)
    return parts


def _frost_megacerops(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.22, 1.52), (1.42, 2.75, 1.52), m["frost_fur"])
    wl.poly(parts, "Body", (0, 0.55, 1.82), (1.52, 1.35, 1.68), m["frost_mane"])
    wl.poly(parts, "Head", (0, 1.18, 1.62), (0.98, 1.24, 0.98), m["frost_fur"])
    # Twin blunt battering-ram nasal horns
    for sign in (-1, 1):
        wl.rod(parts, "Head", (sign * 0.22, 1.58, 1.58), (sign * 0.36, 1.98, 2.15), 0.14, m["bone"])
        wl.poly(parts, "Head", (sign * 0.38, 1.34, 1.72), (0.11, 0.13, 0.10), m["black"], detail=0)
    wl.tapered_tail(parts, (0, -1.45, 1.48), (0.05, -2.02, 0.85), 0.09, m)
    return parts


def _bog_snapper(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.05, 0.74), (1.48, 2.15, 0.86), m["bog_shell"])
    wl.poly(parts, "Body", (0, 0.0, 1.04), (1.28, 1.75, 0.42), m["bog_moss"])
    wl.poly(parts, "Head", (0, 1.15, 0.80), (0.76, 0.96, 0.56), m["bog_shell"])
    wl.poly(parts, "Head", (0, 1.58, 0.78), (0.48, 0.52, 0.36), m["bone"])
    wl.poly(parts, "Jaw", (0, 1.42, 0.58), (0.44, 0.54, 0.20), m["bog_moss"])
    wl.tapered_tail(parts, (0, -1.05, 0.68), (0.0, -2.05, 0.42), 0.18, m)
    for sign in (-1, 1):
        wl.poly(parts, "Head", (sign * 0.28, 1.28, 0.96), (0.11, 0.12, 0.10), m["eye"], detail=0)
    return parts


SPECS = [
    ("apex_iron_aurochs_w3", "TrampleCharge",
     (0.38, 0.72, -0.78, 1.30, (0, 0.78, 1.42), (0, 1.58, 1.26), (0, -1.25, 1.30), (0, -1.85, 0.75), 0.06),
     _iron_aurochs, False,
     {"Head": ((0, 1.28, 1.52), (1.35, 1.10, 1.10)), "Body": ((0, -0.15, 1.45), (1.38, 2.45, 1.28)), "Legs": ((0, -0.05, 0.62), (1.10, 2.15, 1.15))}),
    ("apex_mire_leviathan_w3", "TailSlam",
     (0.42, 0.68, -0.78, 0.52, (0, 0.82, 0.68), (0, 1.72, 0.60), (0, -1.25, 0.62), (0, -2.75, 0.38), 0.08),
     _mire_leviathan, False,
     {"Head": ((0, 1.32, 0.68), (0.85, 1.25, 0.62)), "Body": ((0, -0.15, 0.66), (1.15, 2.55, 0.72)), "Legs": ((0, -0.05, 0.26), (1.20, 2.05, 0.52))}),
    ("apex_ochre_terrorbird_w3", "BeakCleave",
     (0.28, 0.12, -0.18, 1.18, (0, 0.62, 1.92), (0, 1.42, 2.42), (0, -0.88, 1.56), (0, -1.35, 1.58), 0.04),
     _ochre_terrorbird, True,
     {"Head": ((0, 1.05, 2.38), (0.72, 1.05, 0.78)), "Body": ((0, -0.12, 1.48), (1.02, 1.65, 1.08)), "Legs": ((0, -0.05, 0.62), (0.85, 0.95, 1.18))}),
    ("apex_frost_megacerops_w3", "HornToss",
     (0.48, 0.82, -0.88, 1.42, (0, 0.85, 1.64), (0, 1.72, 1.68), (0, -1.35, 1.48), (0, -1.92, 0.88), 0.09),
     _frost_megacerops, False,
     {"Head": ((0, 1.38, 1.74), (1.12, 1.35, 1.12)), "Body": ((0, -0.15, 1.62), (1.55, 2.75, 1.58)), "Legs": ((0, -0.05, 0.68), (1.35, 2.35, 1.28))}),
    ("apex_bog_snapper_w3", "CrushClamp",
     (0.56, 0.64, -0.72, 0.56, (0, 0.88, 0.78), (0, 1.64, 0.72), (0, -1.02, 0.68), (0, -1.95, 0.42), 0.10),
     _bog_snapper, False,
     {"Head": ((0, 1.32, 0.76), (0.88, 1.08, 0.66)), "Body": ((0, -0.05, 0.78), (1.56, 2.15, 0.92)), "Legs": ((0, -0.05, 0.28), (1.42, 1.85, 0.56))}),
]


def main() -> None:
    raw, glbs = A3_OUT / "raw", A3_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    for name, atk, props, sculpt, biped, hzs in SPECS:
        mats = reset()
        _add_mats(mats)
        for label, col in wl.PALETTES["cave_bear"].items():
            mats[label] = human.material("Mat_" + label.title(), color=col, roughness=0.95) if False else make_flat_material("Mat_" + label.title(), (*col, 1.0))
        width, fore, hind, height, head_p, muzzle, tail_p, tail_tip, spread = props
        if biped:
            legs = [(f"Hind.{label}", (sign * width, 0.0, height), (sign * (width + spread), 0.05, 0.10))
                    for sign, label in [(1, "L"), (-1, "R")]]
        else:
            legs = [(f"{pair}.{label}", (sign * width, y, height), (sign * (width + spread), y + 0.06, 0.11))
                    for pair, y in [("Fore", fore), ("Hind", hind)] for sign, label in [(1, "L"), (-1, "R")]]

        rig = creature_bones(height, legs, (head_p, muzzle), (tail_p, tail_tip), (head_p, muzzle))
        parts = sculpt(mats)
        for bone, origin, end in legs:
            mid = Vector(origin).lerp(Vector(end), 0.54)
            mid.y += 0.10 if bone.startswith("Hind") else -0.02
            radius = width * (0.45 if not biped else 0.36)
            wl.rod(parts, bone, origin, mid, radius, mats["black"])
            wl.rod(parts, bone, mid, end, radius * 0.62, mats["bone"])
            wl.poly(parts, bone, end, (radius * 2.0, radius * 2.4, end[2] * 2.0), mats["black"], detail=0)

        model = join_and_rename(parts, "WildlifeMesh")
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        model.parent = rig
        model.modifiers.new("SkeletonDeform", "ARMATURE").object = rig
        set_frames()
        rig.animation_data_create()
        wl.add_clip(rig, "Idle", 60, lambda t: wl.gait(t, legs, 0.0, False), True)
        wl.add_clip(rig, "Walk", 28, lambda t: wl.gait(t, legs, 0.42, False), True)
        wl.add_clip(rig, "Run", 18, lambda t: wl.gait(t, legs, 0.72, True), True)
        wl.add_clip(rig, atk, 16, lambda t: wl.attack(t, "Bite"))
        export_gltf(glbs / f"{name}.glb", animated=True)

        bru.setup_render(width=420, height=320, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=36.0)
        cam = bru.ensure_camera()
        tgt = (0.0, 0.1, 1.15)
        bru.render_to_file(cam, (3.9, 4.1, 2.5), tgt, raw / f"{name}_front34.png", lens=38.0)
        bru.render_to_file(cam, (5.2, 0.0, 1.8), tgt, raw / f"{name}_side.png", lens=38.0)

        turns, rise = wl.attack(0.15, "Bite")
        for b in rig.pose.bones:
            b.rotation_mode = "QUATERNION"
            human.pose_rotation(b, *turns.get(b.name, (0.0, 0.0, 0.0)))
        rig.pose.bones["Body"].location = rig.pose.bones["Body"].bone.matrix_local.to_quaternion().inverted() @ Vector((0, 0, rise))
        bru.render_to_file(cam, (3.9, 4.1, 2.4), tgt, raw / f"{name}_attack.png", lens=38.0)

        for b in rig.pose.bones:
            b.rotation_quaternion = (1, 0, 0, 0)
            b.location = (0, 0, 0)
        zmats = {
            "Head": _make_zone_material("HZ_Head", (0.95, 0.74, 0.18, 0.42)),
            "Body": _make_zone_material("HZ_Body", (0.24, 0.80, 0.38, 0.36)),
            "Legs": _make_zone_material("HZ_Legs", (0.90, 0.22, 0.18, 0.40)),
        }
        for zn, (loc, sz) in hzs.items():
            box_part(loc, sz, zmats[zn]).name = f"HitZone_{zn}"
        bru.render_to_file(cam, (4.6, 2.3, 2.1), tgt, raw / f"{name}_hitzones.png", lens=38.0)

    # All-Apex 1:1 Scale Lineup vs Crag-Born & Mammoth
    mats = reset()
    bru.setup_render(width=900, height=400, samples=14)
    bru.add_gallery_lights_and_ground(ground_size=70.0)
    cam = bru.ensure_camera()
    lineup = [
        ("assets/models/characters/lineages/crag_born/crag_born_broad.glb", -7.5),
        ("assets/models/wildlife/mammoth.glb", -4.8),
        ("captures/galleries/ga-wave3-world-and-gb/a3/glbs/apex_iron_aurochs_w3.glb", -1.8),
        ("captures/galleries/ga-wave3-world-and-gb/a3/glbs/apex_mire_leviathan_w3.glb", 1.1),
        ("captures/galleries/ga-wave3-world-and-gb/a3/glbs/apex_ochre_terrorbird_w3.glb", 3.5),
        ("captures/galleries/ga-wave3-world-and-gb/a3/glbs/apex_frost_megacerops_w3.glb", 6.2),
        ("captures/galleries/ga-wave3-world-and-gb/a3/glbs/apex_bog_snapper_w3.glb", 9.0),
    ]
    for idx, (path, xpos) in enumerate(lineup):
        bru.import_glb_group(path, f"Scale_{idx}", location=(xpos, 0.0, 0.0))
    bru.render_to_file(cam, (2.4, 20.5, 6.0), (0.8, 0.0, 1.30), raw / "a3_all_apex_lineup.png", lens=35.0)
    print(f"Wave 3 A3 (5 Apex GLBs + 21 renders) written to {A3_OUT}")


if __name__ == "__main__":
    main()
