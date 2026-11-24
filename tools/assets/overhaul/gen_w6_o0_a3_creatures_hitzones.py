"""Wave 6 Phase O0 Contract Alignment — Batch A3 (15 Skinned GLBs):
  - 7 Apex Creatures (apex_*): Idle-loop, Walk-loop, Run-loop, Attack, Hit, Death + Signature Attack (7 clips), <= 3,000 tris
  - 8 Regional Wildlife (wildlife_*): Idle-loop, Walk-loop, Run-loop, Attack, Hit, Death (6 clips), <= 1,600 tris
  - Rigid, unskinned convex HitZone_Head, HitZone_Body, HitZone_Legs[_FL/FR/HL/HR or _L/R] meshes (8 verts <= 32, NO -col suffix)
    bone-parented directly to Head, Body, Fore.L/R, Hind.L/R bones so they track poses dynamically.

Also renders Idle + Attack bone-tracking verification images showing HitZone_* following Head, Body & Leg bones.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w6_o0_a3_creatures_hitzones.py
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
import generate_wildlife_lineup as wl
import gen_w2_vs_a1_a2_a3 as w2_vs
import gen_w3_a3_five_apex as w3_a3
import gen_w4_a3_apex_clips_and_wildlife as w4_a3
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"


def _make_zone_mat(name: str, rgba: tuple[float, float, float, float]):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.blend_method = "BLEND"
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Alpha"].default_value = rgba[3]
    bsdf.inputs["Roughness"].default_value = 0.85
    return mat


def _spawn_bone_hitzone(name: str, rig, bone_name: str, loc: tuple[float, float, float], size: tuple[float, float, float], mat) -> bpy.types.Object:
    """Create a rigid 8-vert convex box mesh (<= 32 verts, NO -col suffix) parented directly to `bone_name`."""
    obj = box_part(loc, size, mat)
    obj.name = name
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    obj.select_set(False)
    mw = obj.matrix_world.copy()
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    bpy.context.view_layer.update()
    obj.matrix_world = mw
    return obj


def _attach_rigid_bone_hitzones(rig, legs: list, hzs: dict, mats: dict, width: float) -> list[bpy.types.Object]:
    """Attach rigid unskinned HitZone_Head, HitZone_Body, and per-bone HitZone_Legs_* boxes directly to skeleton bones."""
    zm_head = _make_zone_mat("Mat_HitZone_Head", (0.95, 0.74, 0.18, 0.42))
    zm_body = _make_zone_mat("Mat_HitZone_Body", (0.24, 0.80, 0.38, 0.36))
    zm_legs = _make_zone_mat("Mat_HitZone_Legs", (0.90, 0.22, 0.18, 0.40))

    created = []
    h_loc, h_sz = hzs["Head"]
    b_loc, b_sz = hzs["Body"]
    created.append(_spawn_bone_hitzone("HitZone_Head", rig, "Head", h_loc, h_sz, zm_head))
    created.append(_spawn_bone_hitzone("HitZone_Body", rig, "Body", b_loc, b_sz, zm_body))

    suffix_map = {
        "Fore.L": "FL",
        "Fore.R": "FR",
        "Hind.L": "HL" if len(legs) == 4 else "L",
        "Hind.R": "HR" if len(legs) == 4 else "R",
    }
    for bname, origin, end in legs:
        mid = (Vector(origin) + Vector(end)) * 0.5
        span_z = max(0.22, abs(origin[2] - end[2]) * 1.05)
        lw = max(0.16, width * 0.75)
        ld = max(0.18, abs(origin[1] - end[1]) + lw)
        suf = suffix_map.get(bname, bname.replace(".", ""))
        created.append(_spawn_bone_hitzone(f"HitZone_Legs_{suf}", rig, bname, (mid.x, mid.y, mid.z), (lw, ld, span_z), zm_legs))
    return created


def _export_and_render_creature(name: str, props, sculpt, biped: bool, hzs: dict, sig_attack: str | None, coat_mat_key: str, raw: Path, glbs: Path) -> None:
    mats = reset()
    w4_a3._add_w4_mats(mats)
    for label, col in wl.PALETTES["cave_bear"].items():
        mats[label] = make_flat_material(f"Mat_W6_Base_{label.title()}", (*col, 1.0))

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

    hz_objs = _attach_rigid_bone_hitzones(rig, legs, hzs, mats, width)

    set_frames()
    rig.animation_data_create()
    w4_a3._add_clip_safe(rig, "Idle", 60, lambda t: wl.gait(t, legs, 0.0, False), True)
    w4_a3._add_clip_safe(rig, "Walk", 28, lambda t: wl.gait(t, legs, 0.42, False), True)
    w4_a3._add_clip_safe(rig, "Run", 18, lambda t: wl.gait(t, legs, 0.72, True), True)
    w4_a3._add_clip_safe(rig, "Attack", 16, lambda t: wl.attack(t, "Bite"), False)
    w4_a3._add_clip_safe(rig, "Hit", 12, lambda t: w4_a3._pose_hit(t, legs), False)
    w4_a3._add_clip_safe(rig, "Death", 24, lambda t: w4_a3._pose_death(t, legs, height), False)
    if sig_attack:
        w4_a3._add_clip_safe(rig, sig_attack, 16, lambda t: wl.attack(t, "Bite"), False)

    export_gltf(glbs / f"{name}.glb", animated=True)

    # Disable NLA / active action before taking rest-pose & Attack pose renders showing bone-tracked HitZones
    if rig.animation_data:
        rig.animation_data.action = None
        rig.animation_data.use_nla = False

    is_small = height < 0.45
    dist = 2.6 if is_small else (4.5 if height > 1.0 else 3.2)
    tgt_z = max(0.32, height * 0.88)
    bru.setup_render(width=400, height=300, samples=12)
    bru.add_gallery_lights_and_ground(ground_size=36.0)
    cam = bru.ensure_camera()

    w4_a3._reset_pose(rig)
    bru.render_to_file(cam, (dist * 1.12, dist * 0.65, tgt_z * 1.55), (0.0, 0.06, tgt_z), raw / f"{name}_hz_idle.png", lens=38.0)

    w4_a3._apply_pose_snapshot(rig, wl.attack(0.25, "Bite"))
    bru.render_to_file(cam, (dist * 1.12, dist * 0.65, tgt_z * 1.55), (0.0, 0.06, tgt_z), raw / f"{name}_hz_attack.png", lens=38.0)

    # Render clean mesh without hit-zone overlay too for visual check
    for hz in hz_objs:
        hz.hide_render = True
    w4_a3._reset_pose(rig)
    bru.render_to_file(cam, (dist * 0.95, dist, tgt_z * 1.65), (0.0, 0.06, tgt_z), raw / f"{name}_clean.png", lens=38.0)


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # 1. Seven Regional Apex Creatures
    apex_specs = [
        ("apex_crowned_stag", "AntlerCharge",
         (0.25, 0.68, -0.74, 1.25, (0, 0.66, 1.42), (0, 1.42, 1.88), (0, -1.16, 1.28), (0, -1.46, 1.44), 0.04),
         lambda m: w2_vs._crowned_stag_parts(m), False, "stag_coat",
         {"Head": ((0.0, 1.28, 2.05), (0.95, 0.95, 1.35)), "Body": ((0.0, -0.05, 1.35), (0.95, 2.15, 1.05))}),
        ("apex_shadow_stalker", "ShadowPounce",
         (0.26, 0.58, -0.64, 0.88, (0, 0.68, 1.02), (0, 1.48, 0.98), (0, -0.92, 0.94), (0, -1.85, 0.48), 0.04),
         lambda m: w2_vs._shadow_stalker_parts(m), False, "stalker_coat",
         {"Head": ((0.0, 1.24, 1.06), (0.72, 0.95, 0.76)), "Body": ((0.0, -0.10, 1.00), (0.86, 1.95, 0.85))}),
    ]
    for old_name, atk, props, sculpt, biped, hzs in w3_a3.SPECS:
        new_name = old_name.replace("_w3", "")
        coat_key = {
            "apex_iron_aurochs": "aurochs_hide",
            "apex_mire_leviathan": "mire_scale",
            "apex_ochre_terrorbird": "terror_plumage",
            "apex_frost_megacerops": "frost_fur",
            "apex_bog_snapper": "bog_shell",
        }[new_name]
        apex_specs.append((new_name, atk, props, sculpt, biped, coat_key, hzs))

    for name, atk, props, sculpt, biped, coat_key, hzs in apex_specs:
        _export_and_render_creature(name, props, sculpt, biped, hzs, atk, coat_key, raw, glbs)

    # 2. Eight Regional Wildlife Species
    coat_map = {
        "wildlife_river_otter": "otter_coat",
        "wildlife_forest_lynx": "lynx_coat",
        "wildlife_highland_ibex": "ibex_coat",
        "wildlife_cinder_hyena": "hyena_coat",
        "wildlife_great_heron": "heron_slate",
        "wildlife_canyon_jackal": "jackal_ochre",
        "wildlife_alpine_wolf": "alpine_coat",
        "wildlife_marsh_toad": "toad_moss",
    }
    for old_name, props, sculpt, biped, hzs in w4_a3.WILDLIFE_SPECS:
        name = old_name.replace("_w4", "")
        _export_and_render_creature(name, props, sculpt, biped, hzs, None, coat_map[name], raw, glbs)

    print(f"Wave 6 A3 (15 skinned GLBs with bone-parented rigid HitZones) written to {glbs}")


if __name__ == "__main__":
    main()
