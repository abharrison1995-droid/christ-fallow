"""Wave 4 Batch A3 Completion: Upgrade all 7 Apex Rigs to Full 7-Clip Contract + 8 New Regional Wildlife Species.

Every GLB includes:
  - Skinned WildlifeMesh parented to creature_bones rig facing Godot -Z
  - HitZone_Head / HitZone_Body / HitZone_Legs Empty CUBE volume markers parented to rig
  - Full animation clips:
      * 7 Apex GLBs: Idle, Walk, Run, Attack, Hit, Death + Signature Attack clip (7 clips)
      * 8 Regional Wildlife GLBs: Idle, Walk, Run, Attack, Hit, Death (6 clips)

Outputs 15 GLBs + Hit/Death poses, Wildlife turntables/attacks/hit-zones & 1:1 Scale Lineup.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w4_a3_apex_clips_and_wildlife.py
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
import gen_w2_vs_a1_a2_a3 as w2_vs
import gen_w3_a3_five_apex as w3_a3
import blender_render_utils as bru

A3_OUT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "a3"


def _add_w4_mats(mats: dict) -> None:
    w2_vs._add_vs_materials(mats)
    w3_a3._add_mats(mats)
    extra = {
        "otter_coat": (0.28, 0.19, 0.12),
        "otter_belly": (0.58, 0.48, 0.36),
        "lynx_coat": (0.64, 0.45, 0.26),
        "lynx_spot": (0.24, 0.16, 0.10),
        "ibex_coat": (0.48, 0.41, 0.32),
        "ibex_horn": (0.24, 0.20, 0.16),
        "hyena_coat": (0.32, 0.24, 0.20),
        "hyena_ash": (0.54, 0.44, 0.36),
        "heron_slate": (0.42, 0.48, 0.56),
        "heron_white": (0.86, 0.87, 0.85),
        "heron_bill": (0.82, 0.56, 0.18),
        "jackal_ochre": (0.68, 0.40, 0.20),
        "alpine_coat": (0.76, 0.79, 0.82),
        "alpine_belly": (0.90, 0.92, 0.94),
        "toad_moss": (0.24, 0.36, 0.18),
        "toad_throat": (0.68, 0.64, 0.38),
    }
    for k, rgb in extra.items():
        mats[k] = make_flat_material(f"Mat_W4_{k.title()}", (*rgb, 1.0))


def _make_zone_material(name: str, rgba: tuple[float, float, float, float]):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.blend_method = "BLEND"
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Alpha"].default_value = rgba[3]
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


def _pose_hit(t: float, legs: list) -> tuple[dict, float]:
    """12-frame recoil flinch: chest & head snap back and roll right."""
    flinch = math.sin(min(1.0, t) * math.pi)
    turns = {
        "Body": (-0.28 * flinch, 0.22 * flinch, 0.14 * flinch),
        "Head": (-0.42 * flinch, 0.0, 0.28 * flinch),
        "Tail": (0.24 * flinch, 0.0, -0.35 * flinch),
    }
    if "Jaw" in ("Jaw",):
        turns["Jaw"] = (-0.32 * flinch, 0.0, 0.0)
    for bname, _, _ in legs:
        turns[bname] = (-0.20 * flinch if bname.startswith("Fore") else 0.18 * flinch, 0.0, 0.0)
    return turns, 0.04 * flinch


def _pose_death(t: float, legs: list, drop_h: float) -> tuple[dict, float]:
    """24-frame collapse onto right side with legs splayed & grounded."""
    ease = 1.0 - (1.0 - min(1.0, t)) ** 2
    turns = {
        "Body": (0.14 * ease, 1.42 * ease, 0.18 * ease),
        "Head": (0.22 * ease, 0.45 * ease, -0.25 * ease),
        "Jaw": (-0.35 * ease, 0.0, 0.0),
        "Tail": (0.15 * ease, 0.25 * ease, -0.45 * ease),
    }
    for bname, _, _ in legs:
        sign = 1.0 if bname.endswith(".L") else -1.0
        turns[bname] = (-0.52 * ease, 0.45 * sign * ease, 0.0)
    return turns, -max(0.18, drop_h * 0.62) * ease


def _add_clip_safe(rig, name: str, frames: int, sample, loop: bool = False) -> None:
    data = rig.animation_data
    action = bpy.data.actions.new(name + ("-loop" if loop else ""))
    data.action = action
    action.use_cyclic = loop
    for i in range(0, frames + 1, 2):
        turns, rise = sample(i / frames)
        for bone in rig.pose.bones:
            bone.rotation_mode = "QUATERNION"
            human.pose_rotation(bone, *turns.get(bone.name, (0.0, 0.0, 0.0)))
            bone.keyframe_insert(data_path="rotation_quaternion", frame=i + 1)
        body = rig.pose.bones["Body"]
        body.location = body.bone.matrix_local.to_quaternion().inverted() @ Vector((0, 0, rise))
        body.keyframe_insert(data_path="location", frame=i + 1)
    human._finalize_action(rig, action)


def _apply_pose_snapshot(rig, sample_tuple) -> None:
    turns, rise = sample_tuple
    for b in rig.pose.bones:
        b.rotation_mode = "QUATERNION"
        human.pose_rotation(b, *turns.get(b.name, (0.0, 0.0, 0.0)))
    body = rig.pose.bones["Body"]
    body.location = body.bone.matrix_local.to_quaternion().inverted() @ Vector((0, 0, rise))


def _reset_pose(rig) -> None:
    for b in rig.pose.bones:
        b.rotation_quaternion = (1, 0, 0, 0)
        b.location = (0, 0, 0)


def _attach_hitzone_empties(rig, hzs: dict) -> None:
    """Create Godot-compatible HitZone_{Head,Body,Legs} Empty CUBE markers parented to rig."""
    for zn, (loc, sz) in hzs.items():
        empty = bpy.data.objects.new(f"HitZone_{zn}", None)
        empty.empty_display_type = "CUBE"
        empty.empty_display_size = 0.5
        empty.location = Vector(loc)
        empty.scale = Vector(sz)
        empty.parent = rig
        bpy.context.scene.collection.objects.link(empty)


# --- 8 New Regional Wildlife Species Sculpts ---
def _river_otter(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.05, 0.34), (0.36, 0.98, 0.30), m["otter_coat"])
    wl.poly(parts, "Body", (0, 0.02, 0.25), (0.28, 0.78, 0.16), m["otter_belly"])
    wl.poly(parts, "Head", (0, 0.52, 0.38), (0.26, 0.34, 0.22), m["otter_coat"])
    wl.poly(parts, "Head", (0, 0.68, 0.35), (0.16, 0.18, 0.12), m["otter_belly"])
    wl.poly(parts, "Jaw", (0, 0.62, 0.29), (0.14, 0.16, 0.08), m["otter_belly"])
    wl.tapered_tail(parts, (0, -0.50, 0.32), (0.04, -1.10, 0.16), 0.10, {"coat": m["otter_coat"], "back": m["black"]})
    for sign in (-1, 1):
        wl.poly(parts, "Head", (sign * 0.10, 0.62, 0.42), (0.05, 0.06, 0.05), m["eye"], detail=0)
    return parts


def _forest_lynx(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.05, 0.62), (0.38, 1.04, 0.44), m["lynx_coat"])
    wl.poly(parts, "Body", (0, 0.28, 0.66), (0.42, 0.44, 0.48), m["lynx_coat"])
    wl.poly(parts, "Head", (0, 0.56, 0.72), (0.34, 0.38, 0.32), m["lynx_coat"])
    wl.poly(parts, "Head", (0, 0.74, 0.66), (0.22, 0.22, 0.18), m["belly"])
    wl.poly(parts, "Jaw", (0, 0.68, 0.58), (0.18, 0.20, 0.10), m["belly"])
    wl.poly(parts, "Tail", (0, -0.58, 0.68), (0.12, 0.24, 0.14), m["lynx_spot"], detail=0)
    for sign in (-1, 1):
        wl.rod(parts, "Head", (sign * 0.11, 0.52, 0.84), (sign * 0.16, 0.48, 1.06), 0.045, m["lynx_spot"])
        wl.poly(parts, "Head", (sign * 0.14, 0.68, 0.75), (0.06, 0.07, 0.06), m["eye"], detail=0)
    return parts


def _highland_ibex(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.06, 0.88), (0.52, 1.38, 0.64), m["ibex_coat"])
    wl.poly(parts, "Body", (0, 0.36, 0.98), (0.56, 0.56, 0.68), m["ibex_coat"])
    wl.poly(parts, "Head", (0, 0.66, 1.12), (0.34, 0.48, 0.44), m["ibex_coat"])
    wl.poly(parts, "Head", (0, 0.92, 1.24), (0.28, 0.44, 0.28), m["ibex_coat"])
    wl.poly(parts, "Jaw", (0, 0.92, 1.02), (0.14, 0.18, 0.24), m["ibex_horn"])  # beard
    wl.poly(parts, "Tail", (0, -0.76, 0.92), (0.16, 0.22, 0.14), m["black"], detail=0)
    for sign in (-1, 1):
        wl.rod(parts, "Head", (sign * 0.10, 0.86, 1.36), (sign * 0.22, 0.64, 1.72), 0.055, m["ibex_horn"])
        wl.rod(parts, "Head", (sign * 0.22, 0.64, 1.72), (sign * 0.28, 0.28, 1.54), 0.042, m["ibex_horn"])
        wl.poly(parts, "Head", (sign * 0.14, 0.90, 1.28), (0.06, 0.07, 0.06), m["eye"], detail=0)
    return parts


def _cinder_hyena(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.08, 0.72), (0.48, 1.28, 0.56), m["hyena_coat"])
    wl.poly(parts, "Body", (0, 0.38, 0.88), (0.56, 0.58, 0.68), m["hyena_ash"])
    wl.poly(parts, "Head", (0, 0.72, 0.94), (0.42, 0.54, 0.42), m["hyena_coat"])
    wl.poly(parts, "Head", (0, 0.98, 0.88), (0.28, 0.34, 0.24), m["black"])
    wl.poly(parts, "Jaw", (0, 0.90, 0.74), (0.26, 0.34, 0.16), m["hyena_ash"])
    wl.tapered_tail(parts, (0, -0.68, 0.70), (0.06, -1.16, 0.34), 0.09, {"coat": m["hyena_coat"], "back": m["black"]})
    for sign in (-1, 1):
        wl.poly(parts, "Head", (sign * 0.16, 0.64, 1.16), (0.14, 0.10, 0.18), m["hyena_ash"], detail=0)
        wl.poly(parts, "Head", (sign * 0.18, 0.88, 0.98), (0.07, 0.08, 0.06), m["eye"], detail=0)
    return parts


def _great_heron(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.05, 0.88), (0.36, 0.78, 0.42), m["heron_slate"])
    wl.poly(parts, "Body", (0, -0.05, 0.94), (0.44, 0.62, 0.26), m["heron_white"])
    wl.rod(parts, "Head", (0, 0.28, 1.02), (0, 0.38, 1.54), 0.075, m["heron_white"])
    wl.poly(parts, "Head", (0, 0.42, 1.58), (0.18, 0.28, 0.18), m["heron_slate"])
    wl.rod(parts, "Head", (0, 0.52, 1.56), (0, 0.96, 1.48), 0.04, m["heron_bill"])
    wl.rod(parts, "Jaw", (0, 0.50, 1.50), (0, 0.90, 1.44), 0.025, m["heron_bill"])
    wl.poly(parts, "Tail", (0, -0.48, 0.86), (0.20, 0.34, 0.14), m["heron_slate"], detail=0)
    for sign in (-1, 1):
        wl.poly(parts, "Head", (sign * 0.08, 0.46, 1.60), (0.05, 0.06, 0.05), m["eye"], detail=0)
    return parts


def _canyon_jackal(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.06, 0.58), (0.36, 1.08, 0.40), m["jackal_ochre"])
    wl.poly(parts, "Head", (0, 0.52, 0.72), (0.28, 0.42, 0.28), m["jackal_ochre"])
    wl.poly(parts, "Head", (0, 0.76, 0.68), (0.16, 0.32, 0.14), m["belly"])
    wl.poly(parts, "Jaw", (0, 0.72, 0.60), (0.14, 0.28, 0.09), m["belly"])
    wl.tapered_tail(parts, (0, -0.54, 0.58), (0.05, -1.04, 0.26), 0.08, {"coat": m["jackal_ochre"], "back": m["black"]})
    for sign in (-1, 1):
        wl.rod(parts, "Head", (sign * 0.09, 0.48, 0.84), (sign * 0.14, 0.44, 1.12), 0.05, m["jackal_ochre"])
        wl.poly(parts, "Head", (sign * 0.12, 0.64, 0.75), (0.05, 0.06, 0.05), m["eye"], detail=0)
    return parts


def _alpine_wolf(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.10, 0.82), (0.64, 1.58, 0.60), m["alpine_coat"])
    wl.poly(parts, "Body", (0, 0.42, 0.94), (0.74, 0.72, 0.74), m["alpine_belly"])
    wl.poly(parts, "Head", (0, 0.78, 0.96), (0.50, 0.70, 0.48), m["alpine_coat"])
    wl.poly(parts, "Head", (0, 1.16, 0.86), (0.32, 0.54, 0.24), m["alpine_belly"])
    wl.poly(parts, "Jaw", (0, 1.08, 0.72), (0.28, 0.52, 0.14), m["alpine_belly"])
    wl.tapered_tail(parts, (0, -0.76, 0.84), (0.10, -1.48, 0.38), 0.13, {"coat": m["alpine_coat"], "back": m["alpine_belly"]})
    for sign in (-1, 1):
        wl.rod(parts, "Head", (sign * 0.15, 0.72, 1.12), (sign * 0.24, 0.68, 1.36), 0.08, m["alpine_coat"])
        wl.poly(parts, "Head", (sign * 0.21, 0.96, 1.00), (0.07, 0.09, 0.07), m["eye"], detail=0)
    return parts


def _marsh_toad(m):
    parts = []
    wl.poly(parts, "Body", (0, -0.02, 0.34), (0.88, 1.06, 0.48), m["toad_moss"])
    wl.poly(parts, "Head", (0, 0.48, 0.42), (0.72, 0.54, 0.34), m["toad_moss"])
    wl.poly(parts, "Jaw", (0, 0.52, 0.24), (0.66, 0.48, 0.22), m["toad_throat"])
    wl.poly(parts, "Tail", (0, -0.52, 0.26), (0.22, 0.22, 0.14), m["toad_moss"], detail=0)
    for sign in (-1, 1):
        wl.poly(parts, "Head", (sign * 0.26, 0.50, 0.58), (0.16, 0.18, 0.16), m["eye"], detail=0)
    return parts


WILDLIFE_SPECS = [
    ("wildlife_river_otter_w4", (0.14, 0.32, -0.34, 0.26, (0, 0.42, 0.34), (0, 0.72, 0.34), (0, -0.48, 0.30), (0, -1.02, 0.18), 0.03), _river_otter, False,
     {"Head": ((0, 0.56, 0.35), (0.34, 0.42, 0.28)), "Body": ((0, -0.05, 0.32), (0.42, 0.98, 0.34)), "Legs": ((0, -0.02, 0.14), (0.38, 0.82, 0.26))}),
    ("wildlife_forest_lynx_w4", (0.16, 0.36, -0.38, 0.56, (0, 0.46, 0.68), (0, 0.80, 0.66), (0, -0.52, 0.66), (0, -0.68, 0.68), 0.03), _forest_lynx, False,
     {"Head": ((0, 0.60, 0.72), (0.40, 0.44, 0.42)), "Body": ((0, -0.04, 0.62), (0.46, 1.04, 0.48)), "Legs": ((0, -0.02, 0.28), (0.42, 0.90, 0.54))}),
    ("wildlife_highland_ibex_w4", (0.20, 0.44, -0.48, 0.80, (0, 0.56, 1.02), (0, 0.98, 1.22), (0, -0.68, 0.88), (0, -0.84, 0.92), 0.03), _highland_ibex, False,
     {"Head": ((0, 0.76, 1.26), (0.56, 0.72, 0.72)), "Body": ((0, -0.06, 0.88), (0.58, 1.38, 0.68)), "Legs": ((0, -0.04, 0.38), (0.52, 1.12, 0.76))}),
    ("wildlife_cinder_hyena_w4", (0.20, 0.44, -0.46, 0.68, (0, 0.58, 0.88), (0, 1.04, 0.86), (0, -0.62, 0.68), (0, -1.10, 0.36), 0.04), _cinder_hyena, False,
     {"Head": ((0, 0.82, 0.92), (0.48, 0.62, 0.48)), "Body": ((0, -0.04, 0.76), (0.56, 1.28, 0.64)), "Legs": ((0, -0.02, 0.32), (0.52, 1.08, 0.64))}),
    ("wildlife_great_heron_w4", (0.14, 0.08, -0.08, 0.76, (0, 0.28, 1.12), (0, 0.88, 1.48), (0, -0.42, 0.86), (0, -0.64, 0.84), 0.03), _great_heron, True,
     {"Head": ((0, 0.54, 1.44), (0.34, 0.78, 0.46)), "Body": ((0, -0.05, 0.88), (0.46, 0.82, 0.46)), "Legs": ((0, -0.02, 0.38), (0.36, 0.44, 0.72))}),
    ("wildlife_canyon_jackal_w4", (0.16, 0.36, -0.40, 0.54, (0, 0.46, 0.68), (0, 0.82, 0.66), (0, -0.50, 0.56), (0, -0.98, 0.28), 0.03), _canyon_jackal, False,
     {"Head": ((0, 0.60, 0.74), (0.36, 0.52, 0.48)), "Body": ((0, -0.06, 0.58), (0.42, 1.08, 0.44)), "Legs": ((0, -0.04, 0.26), (0.40, 0.92, 0.52))}),
    ("wildlife_alpine_wolf_w4", (0.22, 0.46, -0.50, 0.76, (0, 0.50, 0.88), (0, 1.22, 0.86), (0, -0.74, 0.82), (0, -1.40, 0.40), 0.04), _alpine_wolf, False,
     {"Head": ((0, 0.92, 0.92), (0.56, 0.76, 0.54)), "Body": ((0, -0.08, 0.84), (0.72, 1.58, 0.68)), "Legs": ((0, -0.02, 0.36), (0.58, 1.18, 0.72))}),
    ("wildlife_marsh_toad_w4", (0.34, 0.28, -0.34, 0.24, (0, 0.40, 0.38), (0, 0.68, 0.32), (0, -0.48, 0.24), (0, -0.64, 0.22), 0.08), _marsh_toad, False,
     {"Head": ((0, 0.52, 0.38), (0.76, 0.62, 0.42)), "Body": ((0, -0.04, 0.34), (0.94, 1.08, 0.52)), "Legs": ((0, -0.04, 0.14), (0.88, 0.88, 0.28))}),
]


def _build_creature_w4(name: str, props, sculpt, biped: bool, hzs: dict, sig_attack: str | None, coat_mat_key: str, raw: Path, glbs: Path) -> None:
    mats = reset()
    _add_w4_mats(mats)
    for label, col in wl.PALETTES["cave_bear"].items():
        mats[label] = make_flat_material(f"Mat_Base_{label.title()}", (*col, 1.0))

    width, fore, hind, height, head_p, muzzle, tail_p, tail_tip, spread = props
    if biped:
        legs = [(f"Hind.{label}", (sign * width, 0.0, height), (sign * (width + spread), 0.05, 0.08))
                for sign, label in [(1, "L"), (-1, "R")]]
    else:
        legs = [(f"{pair}.{label}", (sign * width, y, height), (sign * (width + spread), y + 0.06, 0.09))
                for pair, y in [("Fore", fore), ("Hind", hind)] for sign, label in [(1, "L"), (-1, "R")]]

    rig = creature_bones(height, legs, (head_p, muzzle), (tail_p, tail_tip), (head_p, muzzle))
    parts = sculpt(mats)
    leg_mat = mats[coat_mat_key]
    for bone, origin, end in legs:
        mid = Vector(origin).lerp(Vector(end), 0.54)
        mid.y += 0.08 if bone.startswith("Hind") else -0.02
        radius = max(0.032, width * (0.38 if not biped else 0.32))
        wl.rod(parts, bone, origin, mid, radius, leg_mat)
        wl.rod(parts, bone, mid, end, radius * 0.60, mats["black"])
        wl.poly(parts, bone, end, (radius * 2.0, radius * 2.3, max(0.05, end[2] * 2.0)), mats["black"], detail=0)

    model = join_and_rename(parts, "WildlifeMesh")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    model.parent = rig
    model.modifiers.new("SkeletonDeform", "ARMATURE").object = rig
    _attach_hitzone_empties(rig, hzs)

    set_frames()
    rig.animation_data_create()
    _add_clip_safe(rig, "Idle", 60, lambda t: wl.gait(t, legs, 0.0, False), True)
    _add_clip_safe(rig, "Walk", 28, lambda t: wl.gait(t, legs, 0.42, False), True)
    _add_clip_safe(rig, "Run", 18, lambda t: wl.gait(t, legs, 0.72, True), True)
    _add_clip_safe(rig, "Attack", 16, lambda t: wl.attack(t, "Bite"), False)
    _add_clip_safe(rig, "Hit", 12, lambda t: _pose_hit(t, legs), False)
    _add_clip_safe(rig, "Death", 24, lambda t: _pose_death(t, legs, height), False)
    if sig_attack:
        _add_clip_safe(rig, sig_attack, 16, lambda t: wl.attack(t, "Bite"), False)

    export_gltf(glbs / f"{name}.glb", animated=True)
    # Clear active action & disable NLA before rendering static pose snapshots so frame 1 strips don't overwrite them
    if rig.animation_data:
        rig.animation_data.action = None
        rig.animation_data.use_nla = False

    # Render poses for gallery verification
    is_small = height < 0.45
    dist = 2.6 if is_small else (4.4 if height > 1.0 else 3.2)
    tgt_z = max(0.32, height * 0.88)
    bru.setup_render(width=400, height=300, samples=12)
    bru.add_gallery_lights_and_ground(ground_size=36.0)
    cam = bru.ensure_camera()

    if sig_attack is None:
        bru.render_to_file(cam, (dist * 0.95, dist, tgt_z * 1.65), (0.0, 0.06, tgt_z), raw / f"{name}_front34.png", lens=38.0)
        bru.render_to_file(cam, (dist * 1.32, 0.0, tgt_z * 1.3), (0.0, 0.06, tgt_z), raw / f"{name}_side.png", lens=38.0)
        _apply_pose_snapshot(rig, wl.attack(0.15, "Bite"))
        bru.render_to_file(cam, (dist * 0.95, dist, tgt_z * 1.65), (0.0, 0.06, tgt_z), raw / f"{name}_attack.png", lens=38.0)

    _apply_pose_snapshot(rig, _pose_hit(0.5, legs))
    bru.render_to_file(cam, (dist * 0.95, dist, tgt_z * 1.65), (0.0, 0.06, tgt_z), raw / f"{name}_hit.png", lens=38.0)

    _apply_pose_snapshot(rig, _pose_death(1.0, legs, height))
    bru.render_to_file(cam, (dist * 1.05, dist * 1.05, tgt_z * 1.85), (0.0, 0.0, tgt_z * 0.55), raw / f"{name}_death.png", lens=38.0)

    if sig_attack is None:
        _reset_pose(rig)
        zmats = {
            "Head": _make_zone_material("HZ_Head", (0.95, 0.74, 0.18, 0.42)),
            "Body": _make_zone_material("HZ_Body", (0.24, 0.80, 0.38, 0.36)),
            "Legs": _make_zone_material("HZ_Legs", (0.90, 0.22, 0.18, 0.40)),
        }
        for zn, (loc, sz) in hzs.items():
            box_part(loc, sz, zmats[zn]).name = f"PreviewHZ_{zn}"
        bru.render_to_file(cam, (dist * 1.15, dist * 0.55, tgt_z * 1.5), (0.0, 0.06, tgt_z), raw / f"{name}_hitzones.png", lens=38.0)


def main() -> None:
    raw, glbs = A3_OUT / "raw", A3_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # 1. Upgrade all 7 Regional Apex Creatures to full 7-clip contract + HitZone markers
    apex_upgrade = [
        ("apex_crowned_stag_w4", "AntlerCharge",
         (0.25, 0.68, -0.74, 1.25, (0, 0.66, 1.42), (0, 1.42, 1.88), (0, -1.16, 1.28), (0, -1.46, 1.44), 0.04),
         lambda m: w2_vs._crowned_stag_parts(m), False, "stag_coat",
         {"Head": ((0.0, 1.28, 2.05), (0.95, 0.95, 1.35)), "Body": ((0.0, -0.05, 1.35), (0.95, 2.15, 1.05)), "Legs": ((0.0, -0.05, 0.55), (0.85, 1.95, 1.05))}),
        ("apex_shadow_stalker_w4", "ShadowPounce",
         (0.26, 0.58, -0.64, 0.88, (0, 0.68, 1.02), (0, 1.48, 0.98), (0, -0.92, 0.94), (0, -1.85, 0.48), 0.04),
         lambda m: w2_vs._shadow_stalker_parts(m), False, "stalker_coat",
         {"Head": ((0.0, 1.24, 1.06), (0.72, 0.95, 0.76)), "Body": ((0.0, -0.10, 1.00), (0.86, 1.95, 0.85)), "Legs": ((0.0, -0.05, 0.42), (0.78, 1.65, 0.78))}),
    ]
    for old_name, atk, props, sculpt, biped, hzs in w3_a3.SPECS:
        new_name = old_name.replace("_w3", "_w4")
        coat_key = {
            "apex_iron_aurochs_w4": "aurochs_hide",
            "apex_mire_leviathan_w4": "mire_scale",
            "apex_ochre_terrorbird_w4": "terror_plumage",
            "apex_frost_megacerops_w4": "frost_fur",
            "apex_bog_snapper_w4": "bog_shell",
        }[new_name]
        apex_upgrade.append((new_name, atk, props, sculpt, biped, coat_key, hzs))

    for name, atk, props, sculpt, biped, coat_key, hzs in apex_upgrade:
        _build_creature_w4(name, props, sculpt, biped, hzs, atk, coat_key, raw, glbs)

    # 2. Build all 8 New Regional Wildlife Species (6 clips + HitZone markers)
    coat_map = {
        "wildlife_river_otter_w4": "otter_coat",
        "wildlife_forest_lynx_w4": "lynx_coat",
        "wildlife_highland_ibex_w4": "ibex_coat",
        "wildlife_cinder_hyena_w4": "hyena_coat",
        "wildlife_great_heron_w4": "heron_slate",
        "wildlife_canyon_jackal_w4": "jackal_ochre",
        "wildlife_alpine_wolf_w4": "alpine_coat",
        "wildlife_marsh_toad_w4": "toad_moss",
    }
    for name, props, sculpt, biped, hzs in WILDLIFE_SPECS:
        _build_creature_w4(name, props, sculpt, biped, hzs, None, coat_map[name], raw, glbs)

    # 3. 1:1 Scale Lineup vs Crag-Born, Deer & Dire Wolf
    mats = reset()
    bru.setup_render(width=960, height=380, samples=12)
    bru.add_gallery_lights_and_ground(ground_size=80.0)
    cam = bru.ensure_camera()
    lineup = [
        ("assets/models/characters/lineages/crag_born/crag_born_broad.glb", -8.0),
        ("assets/models/wildlife/deer.glb", -6.2),
        ("assets/models/wildlife/dire_wolf.glb", -4.6),
        ("captures/galleries/ga-wave4-expansion/a3/glbs/wildlife_river_otter_w4.glb", -3.1),
        ("captures/galleries/ga-wave4-expansion/a3/glbs/wildlife_forest_lynx_w4.glb", -1.8),
        ("captures/galleries/ga-wave4-expansion/a3/glbs/wildlife_highland_ibex_w4.glb", -0.2),
        ("captures/galleries/ga-wave4-expansion/a3/glbs/wildlife_cinder_hyena_w4.glb", 1.5),
        ("captures/galleries/ga-wave4-expansion/a3/glbs/wildlife_great_heron_w4.glb", 3.1),
        ("captures/galleries/ga-wave4-expansion/a3/glbs/wildlife_canyon_jackal_w4.glb", 4.6),
        ("captures/galleries/ga-wave4-expansion/a3/glbs/wildlife_alpine_wolf_w4.glb", 6.3),
        ("captures/galleries/ga-wave4-expansion/a3/glbs/wildlife_marsh_toad_w4.glb", 8.0),
    ]
    for idx, (p, xpos) in enumerate(lineup):
        bru.import_glb_group(p, f"WLineup_{idx}", location=(xpos, 0.0, 0.0))
    bru.render_to_file(cam, (0.0, 17.5, 4.4), (0.0, 0.0, 0.82), raw / "a3_wildlife_lineup.png", lens=36.0)
    print(f"Wave 4 A3 (15 skinned GLBs + Hit/Death + 8 wildlife renders) written to {A3_OUT}")


if __name__ == "__main__":
    main()
