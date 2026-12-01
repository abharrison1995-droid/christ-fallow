"""Phase O11 Gallery GA (Mounts) & Gallery GB (Sky Roost) Blender 4.5 Generator.

Generates O0-contract-compliant GLBs and multi-angle / motion-strip / 1600x900 first-person
cockpit review captures under captures/galleries/ga-o11-mounts/:

  1. Overhauled Triceratops (triceratops_ochrefrill.glb, triceratops_redshield.glb, triceratops_ironfrill.glb)
     - Rebuilt multi-joint quadruped rig with anatomically accurate backward-bending fore elbows,
       forward-bending hind knees, ankle/foot roll-off, shoulder/pelvis counter-motion,
       smooth joint weighting, and 6 clips: Idle-loop, Walk-loop, Run-loop, HeadCharge, Hit, Death.
     - Rigid bone-parented HitZone_Head, HitZone_Body, HitZone_Legs_{FL,FR,HL,HR} + Seat marker.
  2. Azhdarchid Pterosaur (azhdarchid.glb)
     - Quadruped-walking & 8.6 m soaring membrane-wing rig with 9 clips:
       Idle-loop, Walk-loop, TakeOff, Flap-loop, Glide-loop, Bank-loop, Land, Hit, Death.
     - HitZone_*, Seat, and FpEye markers (plus 1600x900 FP cockpit views in Glide, Bank, Dive).
  3. Teratorn Scout Bird (teratorn.glb)
     - Biped soaring giant land bird (5.2 m span, dark plumage, fingered primaries) with 9 clips:
       Idle-loop, Walk-loop, TakeOff, Flap-loop, Glide-loop, Bank-loop, Land, Hit, Death.
     - HitZone_*, Seat, and FpEye markers (plus 1600x900 FP cockpit views in Glide, Bank, Dive).
  4. Sky Roost (building_sky_roost_o9_stages.glb)
     - O9 4-stage building (Stage_Intact, Stage_Damaged, Stage_Critical, Stage_Rubble),
       6 Dress_<Lineage>_Perimeter kits, FX_Smoke_1 / FX_Ember_1, Collider-convcolonly,
       Perch_0..3 markers, and shared Mat_Frame / Mat_Cover / Mat_Stone / FactionTrim materials.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\tools\assets\run_blender.ps1 -ScriptPath .\tools\assets\overhaul\gen_o11_mounts_and_roost.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Matrix, Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, export_gltf, human, join_and_rename, mesh_part, reset, set_frames, stone, timber, weight
import generate_dinosaur_lineup as dl
import gen_w6_o0_a3_creatures_hitzones as w6_a3
import gen_w6_o0_o9_dressing_and_plinths as w6_o9
import gen_w6b_o0_o9_remaining_buildings as w6b_o9
import o9_lineage_kits as okits
import blender_render_utils as bru

LINEAGE_PASCAL = {
    "goliath": "Goliath",
    "swift_kin": "SwiftKin",
    "stalker": "Stalker",
    "crag_born": "CragBorn",
    "ash_walker": "AshWalker",
    "fen_tidal": "FenTidal",
}

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-o11-mounts"
GLB_DIR = OUT_DIR / "glbs"
RAW_DIR = OUT_DIR / "raw"

TRICERATOPS_PALETTES = {
    "ochrefrill": ("A6804B", "D2BC91", "6D553D", "BC913C", "E1C178"),
    "redshield": ("856A55", "D9B38D", "554A43", "A94338", "DB8465"),
    "ironfrill": ("626C75", "B0BDAD", "3E4D58", "537C83", "A6C8BE"),
}


def _rgb(hex_value: str) -> tuple[float, float, float]:
    channels = [int(hex_value[i:i + 2], 16) / 255.0 for i in (0, 2, 4)]
    return tuple(v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in channels)


def _spawn_empty_marker(name: str, rig, bone_name: str, loc: tuple[float, float, float]) -> bpy.types.Object:
    empty = bpy.data.objects.new(name, None)
    empty.empty_display_type = "PLAIN_AXES"
    empty.empty_display_size = 0.25
    empty.location = Vector(loc)
    bpy.context.scene.collection.objects.link(empty)
    if rig is not None and bone_name:
        bpy.context.view_layer.update()
        mw = empty.matrix_world.copy()
        empty.parent = rig
        empty.parent_type = "BONE"
        empty.parent_bone = bone_name
        bpy.context.view_layer.update()
        empty.matrix_world = mw
    return empty


def _make_rig(name: str, bones: list[tuple[str, tuple, tuple, str | None]]) -> bpy.types.Object:
    data = bpy.data.armatures.new(name + "Skeleton")
    armature = bpy.data.objects.new(name + "Rig", data)
    bpy.context.scene.collection.objects.link(armature)
    bpy.context.view_layer.objects.active = armature
    armature.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    for bname, start, end, parent in bones:
        joint = data.edit_bones.new(bname)
        joint.head = Vector(start)
        joint.tail = Vector(end)
        if parent:
            joint.parent = data.edit_bones[parent]
    bpy.ops.object.mode_set(mode="OBJECT")
    armature.select_set(False)
    return armature


def _add_clip_full(rig: bpy.types.Object, name: str, frames: int, sample, loop: bool = False, step: int = 2) -> None:
    """Keyframe rotations + optional Body translation (x, y, z) on rig."""
    data = rig.animation_data
    action = bpy.data.actions.new(name + ("-loop" if loop else ""))
    data.action = action
    action.use_cyclic = loop
    for i in range(0, frames + 1, step):
        res = sample(i / float(frames))
        turns, body_shift = res[0], res[1]
        if isinstance(body_shift, (int, float)):
            shift_vec = Vector((0.0, 0.0, float(body_shift)))
        else:
            shift_vec = Vector(body_shift)
        for bone in rig.pose.bones:
            bone.rotation_mode = "QUATERNION"
            human.pose_rotation(bone, *turns.get(bone.name, (0.0, 0.0, 0.0)))
            bone.keyframe_insert(data_path="rotation_quaternion", frame=i + 1)
        body = rig.pose.bones["Body"]
        body.location = body.bone.matrix_local.to_quaternion().inverted() @ shift_vec
        body.keyframe_insert(data_path="location", frame=i + 1)
    human._finalize_action(rig, action)


def _set_pose_at(rig: bpy.types.Object, clip_name: str, norm_t: float) -> None:
    action = bpy.data.actions.get(clip_name) or bpy.data.actions.get(clip_name + "-loop")
    if action is None:
        return
    rig.animation_data.action = action
    start, end = action.frame_range
    frame = start + (end - start) * max(0.0, min(1.0, norm_t))
    bpy.context.scene.frame_set(int(round(frame)))
    bpy.context.view_layer.update()


def _render_creature_angles(rig: bpy.types.Object, base_name: str, cam_dist: float, target_z: float,
                            clips: list[tuple[str, float, str]], hide_zones: bool = True) -> None:
    bru.setup_render(width=512, height=384, samples=14, bg_rgb=(0.24, 0.23, 0.19))
    ground = bru.add_gallery_lights_and_ground(ground_size=40.0)
    cam = bru.ensure_camera("GalleryCam", lens=40.0)

    hz_objs = [o for o in bpy.data.objects if o.name.startswith("HitZone_")]
    if hide_zones:
        for o in hz_objs:
            o.hide_render = True

    for clip_name, t_val, tag in clips:
        _set_pose_at(rig, clip_name, t_val)
        if tag.startswith("side"):
            loc = (cam_dist, 0.0, target_z + 0.15)
        elif tag.startswith("front"):
            loc = (0.25 * cam_dist, cam_dist * 0.95, target_z + 0.35)
        elif tag.startswith("top"):
            loc = (cam_dist * 0.72, cam_dist * 0.65, target_z + cam_dist * 0.65)
        else:
            loc = (cam_dist * 0.78, cam_dist * 0.68, target_z + 0.55)
        bru.render_to_file(cam, loc, (0.0, 0.05, target_z), RAW_DIR / f"{base_name}_{tag}.png", lens=40.0)

    # Show HitZones in one verification frame
    for o in hz_objs:
        o.hide_render = False
    _set_pose_at(rig, clips[0][0], 0.0)
    bru.render_to_file(cam, (cam_dist * 0.85, cam_dist * 0.58, target_z + 0.55),
                       (0.0, 0.05, target_z), RAW_DIR / f"{base_name}_hitzones.png", lens=40.0)
    for o in hz_objs:
        o.hide_render = True
    bpy.data.objects.remove(ground, do_unlink=True)


# =============================================================================
# 1. OVERHAULED TRICERATOPS (Articulated Quadruped Rig & Natural Gait)
# =============================================================================

def _tri_limb_loft(parts: list, group: str, side: str, sign: float, mats: dict) -> list[tuple[str, tuple, tuple, str]]:
    """Build a muscular, multi-jointed ceratopsian limb with true elbow/knee angles & smooth joint blending."""
    upper = f"Upper{group}.{side}"
    lower = f"Lower{group}.{side}"
    foot = f"Foot{group}.{side}"
    parent = "Chest" if group == "Fore" else "Body"

    if group == "Fore":
        # Ceratopsian forelimb: sprawling-semi-erect shoulder -> BACKWARD elbow -> sturdy forearm -> broad 4-toed hand
        hip = (sign * 0.58, 0.88, 1.32)
        elbow = (sign * 0.72, 0.62, 0.72)     # visibly angled BACKWARD at elbow!
        wrist = (sign * 0.66, 0.86, 0.20)     # angles forward/down to grounded wrist
        toe = (sign * 0.66, 1.12, 0.07)
        w = 0.29
    else:
        # Ceratopsian hindlimb: powerful thigh angling FORWARD to knee -> shin angling BACK to hock -> broad foot
        hip = (sign * 0.56, -0.92, 1.46)
        elbow = (sign * 0.66, -0.58, 0.84)    # visibly angled FORWARD at knee!
        wrist = (sign * 0.62, -0.94, 0.24)    # tibia sweeps back to hock/ankle
        toe = (sign * 0.62, -0.66, 0.08)
        w = 0.34

    v_hip, v_mid, v_ank, v_toe = Vector(hip), Vector(elbow), Vector(wrist), Vector(toe)
    u_mid = v_hip.lerp(v_mid, 0.45)
    u_pre = v_hip.lerp(v_mid, 0.82)
    l_post = v_mid.lerp(v_ank, 0.22)
    l_mid = v_mid.lerp(v_ank, 0.62)
    a_pre = v_mid.lerp(v_ank, 0.88)

    # Smooth multi-ring blend weights across hip/knee/ankle prevent rigid cylinder pinching
    sections = [
        (hip, w * 1.12, w * 1.24, {parent: 0.35, upper: 0.65}),
        (tuple(u_mid), w * 0.98, w * 1.08, upper),
        (tuple(u_pre), w * 0.76, w * 0.84, {upper: 0.78, lower: 0.22}),
        (elbow, w * 0.66, w * 0.72, {upper: 0.50, lower: 0.50}),
        (tuple(l_post), w * 0.64, w * 0.66, {upper: 0.18, lower: 0.82}),
        (tuple(l_mid), w * 0.56, w * 0.58, lower),
        (tuple(a_pre), w * 0.48, w * 0.50, {lower: 0.72, foot: 0.28}),
        (wrist, w * 0.48, w * 0.48, {lower: 0.35, foot: 0.65}),
        (toe, w * 0.68, w * 0.36, foot),
    ]
    dl.loft(parts, sections, mats, sides=8)

    # 4 broad weight-bearing hooves/toes anchored to foot bone
    for i in range(4):
        off = (i - 1.5) * w * 0.46
        x, y, z = toe
        tip = (x + off * 1.18, y + 0.19 - abs(off) * 0.28, 0.032)
        dl.taper(parts, [(x + off * 0.65, y - 0.09, z + 0.02), tip], [w * 0.30, w * 0.16],
                 foot, mats, "under", depth=0.72, sides=5)
        dl.taper(parts, [tip, (tip[0], tip[1] + 0.055, 0.014)], [w * 0.15, w * 0.04],
                 foot, mats, "ridge", depth=0.65, sides=5)

    return [
        (upper, hip, elbow, parent),
        (lower, elbow, wrist, upper),
        (foot, wrist, toe, lower),
    ]


def _tri_gait(t: float, mode: str) -> tuple[dict, tuple[float, float, float]]:
    """Anatomically articulated Triceratops walk/run/idle with distinct fore-elbow & hind-knee flexion."""
    clock = math.tau * t
    if mode == "idle":
        breath = math.sin(clock)
        sway = math.sin(clock * 0.5)
        turns = {
            "Body": (0.012 * breath, 0.015 * sway, 0.0),
            "Chest": (0.020 * breath, -0.018 * sway, 0.010 * sway),
            "Neck": (0.035 * math.sin(clock - 0.4), 0.0, 0.045 * sway),
            "NeckTip": (0.025 * math.sin(clock - 0.8), 0.0, -0.025 * sway),
            "Head": (-0.028 * breath, 0.0, 0.035 * sway),
            "Tail": (0.02 * breath, 0.0, 0.08 * math.sin(clock)),
            "TailTip": (0.0, 0.0, 0.11 * math.sin(clock - 0.6)),
        }
        return turns, (0.0, 0.0, 0.018 * breath)

    is_run = (mode == "run")
    # Lateral-sequence walk (HL 0 -> FL 0.25 -> HR 0.50 -> FR 0.75) vs heavy bounding canter/gallop
    if not is_run:
        phases = {
            ("Hind", "L"): 0.00,
            ("Fore", "L"): 0.25,
            ("Hind", "R"): 0.50,
            ("Fore", "R"): 0.75,
        }
        u_fore_amp, u_hind_amp = 0.48, 0.54     # ~28-31 deg hip/shoulder sweep!
        l_fore_swing, l_hind_swing = 0.68, 0.74 # ~39-42 deg elbow/knee fold in swing!
        stance_flex = 0.18
        bob = 0.065
        roll = 0.068
        yaw = 0.055
    else:
        phases = {
            ("Hind", "L"): 0.00,
            ("Hind", "R"): 0.14,
            ("Fore", "L"): 0.52,
            ("Fore", "R"): 0.66,
        }
        u_fore_amp, u_hind_amp = 0.72, 0.78     # ~41-45 deg heavy gallop stride!
        l_fore_swing, l_hind_swing = 0.92, 0.96 # deep ~54 deg tucked fold!
        stance_flex = 0.24
        bob = 0.145
        roll = 0.045
        yaw = 0.032

    s1 = math.sin(clock)
    c1 = math.cos(clock)
    s2 = math.sin(2.0 * clock)
    c2 = math.cos(2.0 * clock)

    turns = {
        "Body": ((0.085 * c1 if is_run else 0.032 * c2), roll * s1, yaw * c1),
        "Chest": ((-0.095 * c1 if is_run else -0.028 * c2), -roll * 1.15 * s1, -yaw * 1.25 * c1),
        "Neck": ((-0.10 * s1 if is_run else 0.055 * s2), 0.0, -yaw * 0.75 * s1),
        "NeckTip": ((-0.07 * math.sin(clock - 0.5) if is_run else 0.04 * math.sin(2.0 * clock - 0.5)), 0.0, yaw * 0.55 * s1),
        "Head": ((0.11 * s1 if is_run else -0.045 * s2), -roll * 0.45 * s1, 0.03 * s1),
        "Tail": ((-0.11 * c1 if is_run else 0.035 * c2), 0.0, (0.14 if is_run else 0.22) * s1),
        "TailTip": ((-0.14 * math.sin(clock - 0.5) if is_run else 0.03 * s2), 0.0, (0.18 if is_run else 0.28) * math.sin(clock - 0.6)),
    }

    for (group, side), ph_off in phases.items():
        # Normalized cycle phase u in [0, 1): 0.0..0.58 = stance (foot on ground pushing back), 0.58..1.0 = swing (foot lifted swinging forward)
        u = (t + ph_off) % 1.0
        upper = f"Upper{group}.{side}"
        lower = f"Lower{group}.{side}"
        foot = f"Foot{group}.{side}"
        sign = 1.0 if side == "L" else -1.0

        if u < 0.58:
            # STANCE: foot moves smoothly from forward plant (+amp) to rear push-off (-amp)
            p = u / 0.58
            stride = math.cos(math.pi * p)  # +1 at heel strike -> -1 at toe-off
            # Mid-stance load compression peaks around p=0.45
            load = math.sin(math.pi * p)
            if group == "Fore":
                u_x = u_fore_amp * stride
                # Fore elbow bends BACKWARD (+X in Blender local bend increases elbow flexion)
                l_x = stance_flex * load - 0.14 * stride
                # Keep foot flat on ground during stance by counter-rotating wrist
                f_x = -(u_x + l_x) * 0.82 - (0.28 * max(0.0, p - 0.68) / 0.32)
                u_y = sign * 0.05 * load  # subtle elbow outward flare under load
            else:
                u_x = u_hind_amp * stride
                # Hind knee flexes oppositely (-X folds shin back/up under femur)
                l_x = -stance_flex * load + 0.16 * max(0.0, -stride)
                f_x = -(u_x + l_x) * 0.80 - (0.32 * max(0.0, p - 0.65) / 0.35)
                u_y = sign * 0.03 * load
        else:
            # SWING: foot lifts cleanly off ground, folds knee/elbow, swings forward to reach
            p = (u - 0.58) / 0.42
            stride = -math.cos(math.pi * p)  # -1 at lift-off -> +1 at forward reach
            arc = math.sin(math.pi * p)      # 0 -> 1 -> 0 lift bell curve
            lead_arc = math.sin(math.pi * min(1.0, p * 1.25))  # early fold peak
            if group == "Fore":
                u_x = u_fore_amp * stride + 0.14 * arc
                # Strong backward elbow fold clears ground, then extends smoothly for plant
                l_x = l_fore_swing * lead_arc - 0.18 * max(0.0, p - 0.55) / 0.45
                f_x = -0.35 * lead_arc - 0.25 * max(0.0, p - 0.6) / 0.4
                u_y = sign * 0.08 * arc
            else:
                u_x = u_hind_amp * stride + 0.18 * arc
                # Strong knee/hock fold on hind lift, then kicks forward into plant
                l_x = -l_hind_swing * lead_arc + 0.20 * max(0.0, p - 0.55) / 0.45
                f_x = 0.32 * lead_arc - 0.28 * max(0.0, p - 0.6) / 0.4
                u_y = sign * 0.05 * arc

        turns[upper] = (u_x, u_y, 0.0)
        turns[lower] = (l_x, 0.0, 0.0)
        turns[foot] = (f_x, 0.0, 0.0)

    z_shift = (bob * (0.5 - 0.5 * c1) if is_run else bob * (0.5 - 0.5 * c2))
    y_shift = (0.04 * s1 if is_run else 0.0)
    return turns, (0.0, y_shift, z_shift)


def _tri_action(t: float, kind: str) -> tuple[dict, tuple[float, float, float]]:
    if kind == "HeadCharge":
        # 0..0.32 lower horns & crouch, 0.32..0.72 explosive upward gore & foreleg lunge, 0.72..1.0 recover
        if t < 0.32:
            p = math.sin(math.pi * 0.5 * (t / 0.32))
            return ({
                "Body": (0.09 * p, 0.0, 0.0), "Chest": (0.14 * p, 0.0, 0.0),
                "Neck": (0.34 * p, 0.0, 0.0), "NeckTip": (0.22 * p, 0.0, 0.0),
                "Head": (0.28 * p, 0.0, 0.0), "Tail": (-0.18 * p, 0.0, 0.0),
                "UpperFore.L": (-0.28 * p, 0.08 * p, 0.0), "LowerFore.L": (0.36 * p, 0.0, 0.0),
                "UpperFore.R": (-0.28 * p, -0.08 * p, 0.0), "LowerFore.R": (0.36 * p, 0.0, 0.0),
                "UpperHind.L": (0.24 * p, 0.0, 0.0), "LowerHind.L": (-0.28 * p, 0.0, 0.0),
                "UpperHind.R": (0.24 * p, 0.0, 0.0), "LowerHind.R": (-0.28 * p, 0.0, 0.0),
            }, (0.0, -0.06 * p, -0.14 * p))
        elif t < 0.72:
            p = (t - 0.32) / 0.40
            thrust = math.sin(math.pi * p)
            return ({
                "Body": (-0.12 * thrust, 0.04 * thrust, 0.0), "Chest": (-0.18 * thrust, -0.05 * thrust, 0.0),
                "Neck": (-0.42 * thrust, 0.0, 0.08 * thrust), "NeckTip": (-0.28 * thrust, 0.0, -0.06 * thrust),
                "Head": (-0.38 * thrust, 0.0, 0.10 * thrust), "Jaw": (0.22 * thrust, 0.0, 0.0),
                "Tail": (0.22 * thrust, 0.0, -0.14 * thrust),
                "UpperFore.L": (0.48 * thrust, 0.05 * thrust, 0.0), "LowerFore.L": (0.32 * thrust, 0.0, 0.0),
                "UpperFore.R": (-0.32 * thrust, -0.05 * thrust, 0.0), "LowerFore.R": (0.20 * thrust, 0.0, 0.0),
                "UpperHind.L": (-0.38 * thrust, 0.0, 0.0), "LowerHind.L": (0.18 * thrust, 0.0, 0.0),
                "UpperHind.R": (-0.38 * thrust, 0.0, 0.0), "LowerHind.R": (0.18 * thrust, 0.0, 0.0),
            }, (0.0, 0.24 * thrust, 0.10 * thrust))
        else:
            p = 1.0 - (t - 0.72) / 0.28
            return ({"Neck": (-0.10 * p, 0.0, 0.0), "Head": (-0.12 * p, 0.0, 0.0)}, (0.0, 0.0, 0.0))

    if kind == "Hit":
        k = math.sin(math.pi * t) ** 1.4
        return ({
            "Body": (-0.08 * k, 0.07 * k, 0.0), "Chest": (-0.10 * k, -0.09 * k, 0.06 * k),
            "Neck": (-0.22 * k, 0.0, 0.18 * k), "Head": (-0.18 * k, 0.12 * k, 0.22 * k),
            "Tail": (0.15 * k, 0.0, -0.20 * k),
            "UpperFore.L": (0.18 * k, 0.0, 0.0), "LowerFore.L": (0.22 * k, 0.0, 0.0),
        }, (0.0, -0.12 * k, -0.06 * k))

    # Death: stagger then roll/collapse onto side
    p = min(1.0, t / 0.85)
    ease = p * p * (3.0 - 2.0 * p)
    return ({
        "Body": (0.14 * ease, 1.38 * ease, 0.08 * ease),
        "Chest": (0.10 * ease, 0.15 * ease, -0.12 * ease),
        "Neck": (0.32 * ease, 0.20 * ease, -0.28 * ease),
        "Head": (0.28 * ease, 0.18 * ease, -0.22 * ease),
        "Jaw": (0.35 * ease, 0.0, 0.0),
        "Tail": (-0.22 * ease, -0.25 * ease, 0.30 * ease),
        "UpperFore.L": (0.45 * ease, 0.35 * ease, 0.0), "LowerFore.L": (0.65 * ease, 0.0, 0.0),
        "UpperFore.R": (-0.25 * ease, -0.20 * ease, 0.0), "LowerFore.R": (0.40 * ease, 0.0, 0.0),
        "UpperHind.L": (0.50 * ease, 0.30 * ease, 0.0), "LowerHind.L": (-0.65 * ease, 0.0, 0.0),
        "UpperHind.R": (-0.20 * ease, -0.15 * ease, 0.0), "LowerHind.R": (-0.35 * ease, 0.0, 0.0),
    }, (0.0, 0.0, -0.82 * ease))


def build_triceratops(variant_name: str, render_motion_strip: bool = False) -> Path:
    mats = reset()
    for label, tint in zip(("hide", "under", "ridge", "display", "mark"), TRICERATOPS_PALETTES[variant_name]):
        mats[label] = human.material(f"Tri_{variant_name}_{label.title()}", _rgb(tint), 0.90)

    # Torso split smoothly between Body (pelvis/mid-back) and Chest (front shoulder girdle)
    torso = [
        ((0.0, -1.46, 1.48), 0.24, 0.26, {"Body": 0.65, "Tail": 0.35}),
        ((0.0, -1.12, 1.50), 0.64, 0.66, "Body"),
        ((0.0, -0.54, 1.52), 0.82, 0.78, "Body"),
        ((0.0, 0.05, 1.54), 0.85, 0.78, {"Body": 0.55, "Chest": 0.45}),
        ((0.0, 0.68, 1.50), 0.78, 0.70, "Chest"),
        ((0.0, 1.12, 1.48), 0.58, 0.54, {"Chest": 0.72, "Neck": 0.28}),
        ((0.0, 1.38, 1.48), 0.44, 0.42, {"Chest": 0.25, "Neck": 0.75}),
    ]
    parts: list[bpy.types.Object] = []
    dl.loft(parts, torso, mats, sides=10, bands=(1, 3))

    # Tail (Body -> Tail -> TailTip)
    tail_sections = [
        ((0.0, -1.24, 1.48), 0.48, 0.46, {"Body": 0.55, "Tail": 0.45}),
        ((0.0, -1.66, 1.34), 0.36, 0.34, "Tail"),
        ((0.0, -2.06, 1.16), 0.25, 0.23, {"Tail": 0.55, "TailTip": 0.45}),
        ((0.0, -2.52, 0.88), 0.14, 0.12, "TailTip"),
        ((0.0, -2.92, 0.62), 0.045, 0.055, "TailTip"),
    ]
    dl.loft(parts, tail_sections, mats, sides=8, bands=(2,))

    # Neck, Head, Frill, Horns, Beak
    dl.loft(parts, [
        ((0.0, 1.16, 1.49), 0.46, 0.43, {"Chest": 0.35, "Neck": 0.65}),
        ((0.0, 1.48, 1.48), 0.50, 0.42, {"Neck": 0.65, "NeckTip": 0.35}),
        ((0.0, 1.74, 1.44), 0.44, 0.39, {"NeckTip": 0.65, "Head": 0.35}),
    ], mats, sides=8)
    dl.axis_loft(parts, [(1.46, 1.50, 0.42, 0.38), (1.84, 1.48, 0.52, 0.36), (2.10, 1.35, 0.40, 0.28),
                         (2.34, 1.24, 0.25, 0.22), (2.58, 1.14, 0.09, 0.10)], "Head", mats, sides=8)
    dl.axis_loft(parts, [(1.64, 1.24, 0.29, 0.15), (2.22, 1.04, 0.24, 0.13), (2.52, 1.05, 0.10, 0.07)],
                 "Jaw", mats, "under", sides=8)
    dl.axis_loft(parts, [(2.34, 1.21, 0.18, 0.14), (2.59, 1.12, 0.072, 0.102), (2.63, 1.02, 0.031, 0.040)],
                 "Head", mats, "ridge", sides=7)

    # Flared scalloped frill + epoccipitals + sweeping brow horns + nose horn
    outline = [(-0.39, 1.32), (-0.78, 1.56), (-0.94, 1.94), (-0.82, 2.24), (-0.58, 2.44),
               (-0.29, 2.52), (0.0, 2.56), (0.29, 2.52), (0.58, 2.44), (0.82, 2.24), (0.94, 1.94), (0.78, 1.56), (0.39, 1.32)]
    rim = [(x, 1.42 - (z - 1.32) * 0.30, 1.42 + (z - 1.42)) for x, z in outline]
    center = Vector((0.0, 1.50, 1.80))
    inner = [center.lerp(Vector(p), 0.72) for p in rim]
    rear = [(x, y - 0.13, z) for x, y, z in rim]
    n = len(rim)
    front_idx = 3 * n
    faces = [tuple(reversed(range(2 * n, 3 * n)))]
    for i in range(n):
        j = (i + 1) % n
        faces += [(i, j, n + j, n + i), (i, 2 * n + i, 2 * n + j, j), (n + i, n + j, front_idx)]
    shield = mesh_part("FrillShield", [*rim, *inner, *rear, center], faces, mats["display"])
    shield.data.materials.append(mats["mark"])
    for i, poly in enumerate(shield.data.polygons):
        if i % 3 == 1:
            poly.material_index = 1
    parts.append(weight(shield, "Head"))
    for i, (x, y, z) in enumerate(rim[2:-2]):
        dl.taper(parts, [(x, y, z), (x * 1.08, y - 0.04, z + 0.11 + 0.025 * (i % 2))],
                 [0.078, 0.014], "Head", mats, "bone", sides=5)
    for sign in (-1, 1):
        dl.taper(parts, [(sign * 0.32, 1.88, 1.70), (sign * 0.43, 2.18, 1.98), (sign * 0.47, 2.66, 2.24)],
                 [0.18, 0.118, 0.009], "Head", mats, "bone", sides=6)
    dl.taper(parts, [(0.0, 2.29, 1.36), (0.0, 2.43, 1.64), (0.0, 2.58, 1.82)],
             [0.136, 0.076, 0.006], "Head", mats, "bone", sides=6)
    dl.eye(parts, (0.47, 1.98, 1.59), 0.060, mats)

    # Articulated 4 limbs
    bones = [
        ("Body", (0.0, -0.35, 1.50), (0.0, 0.18, 1.52), None),
        ("Chest", (0.0, 0.18, 1.52), (0.0, 1.05, 1.49), "Body"),
        ("Tail", (0.0, -1.24, 1.48), (0.0, -2.06, 1.16), "Body"),
        ("TailTip", (0.0, -2.06, 1.16), (0.0, -2.92, 0.62), "Tail"),
        ("Neck", (0.0, 1.05, 1.49), (0.0, 1.48, 1.48), "Chest"),
        ("NeckTip", (0.0, 1.48, 1.48), (0.0, 1.74, 1.44), "Neck"),
        ("Head", (0.0, 1.74, 1.44), (0.0, 2.56, 1.14), "NeckTip"),
        ("Jaw", (0.0, 1.76, 1.30), (0.0, 2.52, 1.05), "Head"),
    ]
    for side, sign in (("L", 1.0), ("R", -1.0)):
        bones.extend(_tri_limb_loft(parts, "Fore", side, sign, mats))
        bones.extend(_tri_limb_loft(parts, "Hind", side, sign, mats))

    model = join_and_rename(parts, "TriceratopsMesh")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    # Uniformly scale slightly (~0.88) so seated back height matches BLOCKOUT_SEATS["TRICERATOPS"] (~1.96 m)
    s = 0.88
    floor = min(v.co.z for v in model.data.vertices)
    placement = Matrix.Translation(Vector((0.0, 0.0, -floor * s))) @ Matrix.Diagonal((s, s, s, 1.0))
    model.data.transform(placement)
    placed_bones = [(b, tuple(placement @ Vector(a)), tuple(placement @ Vector(e)), p) for b, a, e, p in bones]
    rig = _make_rig("Triceratops", placed_bones)
    model.parent = rig
    model.modifiers.new("SkeletonDeform", "ARMATURE").object = rig

    # Rigid bone-parented HitZones + Seat marker
    zm_h = w6_a3._make_zone_mat("Mat_HitZone_Head", (0.95, 0.74, 0.18, 0.42))
    zm_b = w6_a3._make_zone_mat("Mat_HitZone_Body", (0.24, 0.80, 0.38, 0.36))
    zm_l = w6_a3._make_zone_mat("Mat_HitZone_Legs", (0.90, 0.22, 0.18, 0.40))
    p_pt = lambda x, y, z: tuple(placement @ Vector((x, y, z)))
    w6_a3._spawn_bone_hitzone("HitZone_Head", rig, "Head", p_pt(0.0, 1.92, 1.62), (1.35 * s, 1.25 * s, 1.15 * s), zm_h)
    w6_a3._spawn_bone_hitzone("HitZone_Body", rig, "Body", p_pt(0.0, -0.05, 1.50), (1.65 * s, 2.45 * s, 1.45 * s), zm_b)
    w6_a3._spawn_bone_hitzone("HitZone_Legs_FL", rig, "UpperFore.L", p_pt(0.66, 0.82, 0.68), (0.52 * s, 0.60 * s, 1.28 * s), zm_l)
    w6_a3._spawn_bone_hitzone("HitZone_Legs_FR", rig, "UpperFore.R", p_pt(-0.66, 0.82, 0.68), (0.52 * s, 0.60 * s, 1.28 * s), zm_l)
    w6_a3._spawn_bone_hitzone("HitZone_Legs_HL", rig, "UpperHind.L", p_pt(0.62, -0.82, 0.74), (0.58 * s, 0.68 * s, 1.42 * s), zm_l)
    w6_a3._spawn_bone_hitzone("HitZone_Legs_HR", rig, "UpperHind.R", p_pt(-0.62, -0.82, 0.74), (0.58 * s, 0.68 * s, 1.42 * s), zm_l)
    _spawn_empty_marker("Seat", rig, "Body", p_pt(0.0, 0.08, 2.26))

    set_frames()
    rig.animation_data_create()
    _add_clip_full(rig, "Idle", 60, lambda t: _tri_gait(t, "idle"), loop=True)
    _add_clip_full(rig, "Walk", 40, lambda t: _tri_gait(t, "walk"), loop=True)
    _add_clip_full(rig, "Run", 24, lambda t: _tri_gait(t, "run"), loop=True)
    _add_clip_full(rig, "HeadCharge", 36, lambda t: _tri_action(t, "HeadCharge"), loop=False)
    _add_clip_full(rig, "Hit", 18, lambda t: _tri_action(t, "Hit"), loop=False)
    _add_clip_full(rig, "Death", 34, lambda t: _tri_action(t, "Death"), loop=False)

    out_glb = GLB_DIR / f"triceratops_{variant_name}.glb"
    export_gltf(out_glb, animated=True)

    # Render turntable & gait-cycle motion captures for GA review
    clips = [
        ("Idle", 0.0, "threequarter"),
        ("Walk", 0.15, "side_walk"),
        ("HeadCharge", 0.50, "front_charge"),
    ]
    if render_motion_strip:
        # 4-phase Walk + 4-phase Run side-profile strips to prove natural articulated leg stride!
        clips += [
            ("Walk", 0.00, "side_w0"),
            ("Walk", 0.25, "side_w1"),
            ("Walk", 0.50, "side_w2"),
            ("Walk", 0.75, "side_w3"),
            ("Run", 0.00, "side_r0"),
            ("Run", 0.25, "side_r1"),
            ("Run", 0.50, "side_r2"),
            ("Run", 0.75, "side_r3"),
        ]
    _render_creature_angles(rig, f"triceratops_{variant_name}", cam_dist=6.2, target_z=1.18, clips=clips)
    return out_glb


# =============================================================================
# 2. AZHDARCHID PTEROSAUR (Level 14 Flyer — 4-Limb Walk + 5.6 m Soaring Wings)
# =============================================================================

def _azh_pose(t: float, clip: str) -> tuple[dict, tuple[float, float, float]]:
    c = math.tau * t
    s1, c1 = math.sin(c), math.cos(c)

    # Rest pose has wings SPREAD wide along +/-X for clean soaring/flapping with zero membrane twist.
    # Ground clips (Idle/Walk/Run) fold wings neatly beside/behind the torso into a grounded quadruped stance.
    def _folded_wings(stride_l: float = 0.0, stride_r: float = 0.0) -> dict:
        return {
            "WingUpper.L": (0.28 + stride_l, 0.92, -1.18),
            "WingFore.L": (-0.18, 0.42, -0.58),
            "WingTip.L": (0.35, -0.55, -0.82),
            "WingUpper.R": (0.28 + stride_r, -0.92, 1.18),
            "WingFore.R": (-0.18, -0.42, 0.58),
            "WingTip.R": (0.35, 0.55, 0.82),
        }

    if clip == "Idle":
        p = {
            "Body": (-0.22 + 0.02 * s1, 0.0, 0.0),
            "Neck": (0.14 - 0.04 * s1, 0.0, 0.05 * math.sin(c * 0.5)),
            "NeckTip": (0.10, 0.0, -0.04 * math.sin(c * 0.5)),
            "Head": (-0.22 + 0.04 * s1, 0.0, 0.04 * s1),
        }
        p.update(_folded_wings())
        return (p, (0.0, 0.0, 0.02 * s1))

    if clip in ("Walk", "Run"):
        amp = 1.35 if clip == "Run" else 1.0
        s2 = math.sin(2.0 * c)
        p = {
            "Body": (-0.20 + 0.03 * amp * s2, 0.05 * amp * s1, 0.04 * c1),
            "Neck": (0.12 + 0.05 * s2, 0.0, -0.05 * s1),
            "Head": (-0.18 - 0.05 * s2, 0.0, 0.04 * s1),
            "UpperHind.L": (-0.42 * amp * c1, 0.0, 0.0), "LowerHind.L": (-0.48 * amp * max(0.0, -s1), 0.0, 0.0),
            "UpperHind.R": (0.42 * amp * c1, 0.0, 0.0), "LowerHind.R": (-0.48 * amp * max(0.0, s1), 0.0, 0.0),
        }
        p.update(_folded_wings(0.32 * amp * c1, -0.32 * amp * c1))
        return (p, (0.0, 0.0, 0.05 * amp * abs(s1)))

    # Airborne base pose: wings spread FULL 5.6 m along +/-X, neck stretched horizontally forward below FP horizon!
    def _air_pose(flap: float, wrist_lag: float, bank: float = 0.0, pitch: float = 0.0, leg_tuck: float = 1.0):
        return ({
            "Body": (pitch, bank, 0.0),
            "Neck": (-0.90, 0.0, 0.0),       # stretches long neck forward & slightly below shoulder line!
            "NeckTip": (-0.16, 0.0, 0.0),
            "Head": (0.82, 0.0, 0.0),        # levels spear beak & swept crest horizontally along flight axis!
            "WingUpper.L": (0.0, -flap, 0.04),
            "WingFore.L": (0.0, -wrist_lag, -0.06),
            "WingTip.L": (0.0, -wrist_lag * 0.75 - 0.05, -0.10),
            "WingUpper.R": (0.0, flap, -0.04),
            "WingFore.R": (0.0, wrist_lag, 0.06),
            "WingTip.R": (0.0, wrist_lag * 0.75 + 0.05, 0.10),
            "UpperHind.L": (-0.88 * leg_tuck, 0.0, 0.0), "LowerHind.L": (0.38 * leg_tuck, 0.0, 0.0),
            "UpperHind.R": (-0.88 * leg_tuck, 0.0, 0.0), "LowerHind.R": (0.38 * leg_tuck, 0.0, 0.0),
        }, (0.0, 0.0, 0.16 * math.sin(c + math.pi) if abs(flap) > 0.08 else 0.0))

    if clip == "TakeOff":
        u = math.sin(math.pi * min(1.0, t * 1.1))
        flap = -0.58 * math.sin(math.tau * t * 1.5) * u
        return _air_pose(flap, flap * 0.45, pitch=0.22 * u, leg_tuck=t)
    if clip == "Flap":
        flap = 0.52 * s1
        lag = 0.36 * math.sin(c - 0.75)
        return _air_pose(flap, lag, pitch=-0.05 * c1)
    if clip == "Glide":
        return _air_pose(0.06 + 0.04 * s1, 0.03 * math.sin(c - 0.5), pitch=0.0)
    if clip == "Bank":
        return _air_pose(0.06 + 0.04 * s1, 0.03 * s1, bank=0.40, pitch=-0.04)
    if clip == "Land":
        u = 1.0 - t
        flap = 0.46 * math.sin(math.tau * t * 1.5) * u
        return _air_pose(flap, flap * 0.3, pitch=0.28 * u, leg_tuck=u * 0.4)
    if clip == "Hit":
        k = math.sin(math.pi * t)
        return ({"Body": (-0.18 * k, 0.14 * k, 0.0), "Neck": (-0.35 * k, 0.0, 0.22 * k), "Head": (0.18 * k, 0.0, 0.20 * k)}, (0.0, -0.10 * k, 0.0))
    # Death
    ease = min(1.0, t / 0.85)
    ease = ease * ease * (3.0 - 2.0 * ease)
    return ({
        "Body": (0.20 * ease, 1.35 * ease, 0.0),
        "Neck": (0.45 * ease, 0.25 * ease, -0.45 * ease),
        "Head": (0.30 * ease, 0.20 * ease, -0.35 * ease),
        "WingUpper.L": (0.20 * ease, 0.45 * ease, -0.6 * ease),
        "WingUpper.R": (-0.20 * ease, -0.35 * ease, 0.6 * ease),
    }, (0.0, 0.0, -0.78 * ease))


def build_azhdarchid() -> Path:
    mats = reset()
    mats["hide"] = human.material("Azh_Hide", _rgb("876654"), 0.88)
    mats["under"] = human.material("Azh_Under", _rgb("C9B093"), 0.90)
    mats["ridge"] = human.material("Azh_Crest", _rgb("463633"), 0.86)
    mats["display"] = human.material("Azh_Membrane", _rgb("6B4F41"), 0.84)
    mats["mark"] = human.material("Azh_Stripe", _rgb("B87E4C"), 0.86)

    parts: list[bpy.types.Object] = []
    # Compact deep-chested pterosaur torso
    dl.loft(parts, [
        ((0.0, -0.82, 1.06), 0.16, 0.16, "Body"),
        ((0.0, -0.42, 1.16), 0.42, 0.40, "Body"),
        ((0.0, 0.12, 1.24), 0.54, 0.48, "Body"),
        ((0.0, 0.64, 1.30), 0.44, 0.40, {"Body": 0.65, "Neck": 0.35}),
    ], mats, sides=10)
    # Stub tail
    dl.taper(parts, [(0.0, -0.78, 1.06), (0.0, -1.16, 0.96)], [0.16, 0.03], "Tail", mats, "ridge", sides=6)
    # Long graceful azhdarchid neck (angles up on ground, stretches forward horizontally in flight!)
    dl.loft(parts, [
        ((0.0, 0.56, 1.32), 0.24, 0.24, {"Body": 0.35, "Neck": 0.65}),
        ((0.0, 0.72, 1.72), 0.19, 0.20, "Neck"),
        ((0.0, 0.84, 2.12), 0.16, 0.17, {"Neck": 0.45, "NeckTip": 0.55}),
        ((0.0, 0.92, 2.48), 0.14, 0.15, {"NeckTip": 0.60, "Head": 0.40}),
    ], mats, sides=8)
    # Keeled head, long spear beak, swept cranial crest
    dl.axis_loft(parts, [(0.82, 2.50, 0.16, 0.18), (1.06, 2.54, 0.18, 0.20), (1.42, 2.48, 0.11, 0.13), (2.06, 2.38, 0.032, 0.042)],
                 "Head", mats, "bone", sides=7)
    dl.axis_loft(parts, [(0.92, 2.40, 0.13, 0.07), (1.40, 2.38, 0.08, 0.05), (2.00, 2.36, 0.024, 0.022)],
                 "Jaw", mats, "under", sides=6)
    dl.taper(parts, [(0.0, 0.90, 2.60), (0.0, 0.56, 2.80), (0.0, 0.30, 2.86)], [0.11, 0.07, 0.015], "Head", mats, "mark", depth=1.35, sides=6)
    dl.eye(parts, (0.16, 1.06, 2.58), 0.036, mats)

    # Wings built in SPREAD soaring rest pose (5.6 m full wingspan!) for clean soaring & flapping!
    bones = [
        ("Body", (0.0, -0.35, 1.18), (0.0, 0.45, 1.28), None),
        ("Tail", (0.0, -0.78, 1.06), (0.0, -1.16, 0.96), "Body"),
        ("Neck", (0.0, 0.56, 1.32), (0.0, 0.84, 2.12), "Body"),
        ("NeckTip", (0.0, 0.84, 2.12), (0.0, 0.92, 2.48), "Neck"),
        ("Head", (0.0, 0.92, 2.48), (0.0, 2.02, 2.38), "NeckTip"),
        ("Jaw", (0.0, 0.96, 2.40), (0.0, 1.98, 2.36), "Head"),
    ]
    for side, sign in (("L", 1.0), ("R", -1.0)):
        wu, wf, wt = f"WingUpper.{side}", f"WingFore.{side}", f"WingTip.{side}"
        sh = (sign * 0.46, 0.36, 1.26)
        el = (sign * 1.15, 0.24, 1.30)
        wr = (sign * 1.84, 0.42, 1.34)
        tip = (sign * 2.82, 0.08, 1.38)
        # Leading-edge muscular wing arm + elongated pterosaur wing-finger spar
        dl.loft(parts, [
            (sh, 0.14, 0.14, {"Body": 0.30, wu: 0.70}),
            (el, 0.11, 0.11, {wu: 0.50, wf: 0.50}),
            (wr, 0.085, 0.085, {wf: 0.55, wt: 0.45}),
        ], mats, "hide", sides=7)
        dl.taper(parts, [wr, (sign * 2.38, 0.28, 1.36), tip], [0.072, 0.048, 0.016], wt, mats, "ridge", sides=6)
        # Crisp curved pterosaur leathery patagium membrane (double-sided) spanning leading arm to flank
        m_verts = [
            Vector((sign * 0.42, -0.62, 1.12)),   # 0: rear flank anchor
            Vector((sign * 0.46, 0.36, 1.26)),    # 1: shoulder
            Vector((sign * 1.15, 0.24, 1.30)),    # 2: elbow
            Vector((sign * 1.84, 0.42, 1.34)),    # 3: wrist
            Vector((sign * 2.38, 0.28, 1.36)),    # 4: mid finger
            Vector((sign * 2.82, 0.08, 1.38)),    # 5: wingtip
            Vector((sign * 1.10, -0.46, 1.20)),   # 6: inner trailing edge
            Vector((sign * 1.78, -0.26, 1.26)),   # 7: mid trailing edge
            Vector((sign * 2.34, -0.10, 1.32)),   # 8: outer trailing edge
        ]
        m_faces = [
            (0, 1, 2, 6),
            (6, 2, 3, 7),
            (7, 3, 4, 8),
            (8, 4, 5),
        ]
        m_verts_b = [v + Vector((0.0, 0.0, -0.032)) for v in m_verts]
        n_m = len(m_verts)
        all_f = list(m_faces) + [tuple(reversed([idx + n_m for idx in f])) for f in m_faces]
        mpart = mesh_part(f"AzhWingMembrane_{side}", [*m_verts, *m_verts_b], all_f, mats["display"])
        w_map = {
            "Body": ([0, n_m], 1.0),
            wu: ([1, 2, 6, 1 + n_m, 2 + n_m, 6 + n_m], 1.0),
            wf: ([3, 7, 3 + n_m, 7 + n_m], 1.0),
            wt: ([4, 5, 8, 4 + n_m, 5 + n_m, 8 + n_m], 1.0),
        }
        for bname, (idxs, val) in w_map.items():
            g = mpart.vertex_groups.new(name=bname)
            g.add(idxs, val, "REPLACE")
        parts.append(mpart)

        # Hindlimbs
        uh, lh, fh = f"UpperHind.{side}", f"LowerHind.{side}", f"FootHind.{side}"
        h0 = (sign * 0.34, -0.58, 1.04)
        h1 = (sign * 0.38, -0.42, 0.54)
        h2 = (sign * 0.36, -0.62, 0.08)
        h3 = (sign * 0.36, -0.36, 0.03)
        dl.loft(parts, [
            (h0, 0.15, 0.16, {"Body": 0.3, uh: 0.7}),
            (h1, 0.10, 0.11, {uh: 0.5, lh: 0.5}),
            (h2, 0.065, 0.07, {lh: 0.5, fh: 0.5}),
            (h3, 0.11, 0.045, fh),
        ], mats, "hide", sides=7)
        bones += [
            (wu, sh, el, "Body"), (wf, el, wr, wu), (wt, wr, tip, wf),
            (uh, h0, h1, "Body"), (lh, h1, h2, uh), (fh, h2, h3, lh),
        ]

    model = join_and_rename(parts, "AzhdarchidMesh")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    floor = min(v.co.z for v in model.data.vertices)
    placement = Matrix.Translation(Vector((0.0, 0.0, -floor)))
    model.data.transform(placement)
    placed_bones = [(b, tuple(placement @ Vector(a)), tuple(placement @ Vector(e)), p) for b, a, e, p in bones]
    rig = _make_rig("Azhdarchid", placed_bones)
    model.parent = rig
    model.modifiers.new("SkeletonDeform", "ARMATURE").object = rig

    zm_h = w6_a3._make_zone_mat("Mat_HitZone_Head", (0.95, 0.74, 0.18, 0.42))
    zm_b = w6_a3._make_zone_mat("Mat_HitZone_Body", (0.24, 0.80, 0.38, 0.36))
    zm_l = w6_a3._make_zone_mat("Mat_HitZone_Legs", (0.90, 0.22, 0.18, 0.40))
    p_pt = lambda x, y, z: tuple(placement @ Vector((x, y, z)))
    w6_a3._spawn_bone_hitzone("HitZone_Head", rig, "Head", p_pt(0.0, 1.30, 2.48), (0.42, 1.10, 0.48), zm_h)
    w6_a3._spawn_bone_hitzone("HitZone_Body", rig, "Body", p_pt(0.0, 0.05, 1.22), (1.10, 1.55, 0.92), zm_b)
    w6_a3._spawn_bone_hitzone("HitZone_Legs_L", rig, "UpperHind.L", p_pt(0.36, -0.52, 0.54), (0.30, 0.42, 0.96), zm_l)
    w6_a3._spawn_bone_hitzone("HitZone_Legs_R", rig, "UpperHind.R", p_pt(-0.36, -0.52, 0.54), (0.30, 0.42, 0.96), zm_l)
    _spawn_empty_marker("Seat", rig, "Body", p_pt(0.0, 0.10, 1.72))
    # C13 First-person eye: seated above shoulder crest for crisp horizon + wingtip framing & dive visibility
    fp_eye = _spawn_empty_marker("FpEye", rig, "Body", p_pt(0.0, 0.28, 2.52))

    set_frames()
    rig.animation_data_create()
    _add_clip_full(rig, "Idle", 56, lambda t: _azh_pose(t, "Idle"), loop=True)
    _add_clip_full(rig, "Walk", 36, lambda t: _azh_pose(t, "Walk"), loop=True)
    _add_clip_full(rig, "Run", 26, lambda t: _azh_pose(t, "Run"), loop=True)
    _add_clip_full(rig, "TakeOff", 28, lambda t: _azh_pose(t, "TakeOff"), loop=False)
    _add_clip_full(rig, "Flap", 28, lambda t: _azh_pose(t, "Flap"), loop=True)
    _add_clip_full(rig, "Glide", 40, lambda t: _azh_pose(t, "Glide"), loop=True)
    _add_clip_full(rig, "Bank", 40, lambda t: _azh_pose(t, "Bank"), loop=True)
    _add_clip_full(rig, "Land", 28, lambda t: _azh_pose(t, "Land"), loop=False)
    _add_clip_full(rig, "Hit", 16, lambda t: _azh_pose(t, "Hit"), loop=False)
    _add_clip_full(rig, "Death", 30, lambda t: _azh_pose(t, "Death"), loop=False)

    out_glb = GLB_DIR / "azhdarchid.glb"
    export_gltf(out_glb, animated=True)

    _render_creature_angles(rig, "azhdarchid", cam_dist=7.6, target_z=1.35, clips=[
        ("Idle", 0.0, "threequarter"),
        ("Walk", 0.25, "side_walk"),
        ("Flap", 0.25, "front_flap"),
        ("Glide", 0.0, "top_glide"),
    ])
    _render_fp_cockpit(rig, fp_eye, "azhdarchid", [
        ("Glide", 0.0, 0.0, 0.0, "glide"),
        ("Bank", 0.25, 0.0, 12.0, "bank"),
        ("Glide", 0.0, -52.0, 0.0, "dive"),
    ])
    return out_glb


# =============================================================================
# 3. TERATORN SCOUT BIRD (Level 13 Flyer — Biped Giant Soaring Land Bird)
# =============================================================================

def _ter_pose(t: float, clip: str) -> tuple[dict, tuple[float, float, float]]:
    c = math.tau * t
    s1, c1 = math.sin(c), math.cos(c)

    # Rest pose has broad condor wings SPREAD along +/-X (3.9 m wingspan); ground clips fold them neatly back.
    def _folded_wings() -> dict:
        return {
            "WingUpper.L": (0.24, 0.62, -1.24),
            "WingFore.L": (0.05, 0.14, -0.26),
            "WingTip.L": (0.0, 0.08, -0.14),
            "WingUpper.R": (0.24, -0.62, 1.24),
            "WingFore.R": (0.05, -0.14, 0.26),
            "WingTip.R": (0.0, -0.08, 0.14),
        }

    if clip == "Idle":
        p = {
            "Body": (-0.16 + 0.02 * s1, 0.0, 0.0),
            "Neck": (0.12 - 0.03 * s1, 0.0, 0.06 * math.sin(c * 0.5)),
            "Head": (-0.10, 0.0, 0.08 * math.sin(c * 0.5)),
            "Tail": (0.04 * s1, 0.0, 0.0),
        }
        p.update(_folded_wings())
        return (p, (0.0, 0.0, 0.018 * s1))

    if clip in ("Walk", "Run"):
        amp = 1.35 if clip == "Run" else 1.0
        s2 = math.sin(2.0 * c)
        p = {
            "Body": (-0.14 + 0.04 * amp * s2, 0.07 * amp * s1, 0.06 * c1),
            "Neck": (0.10 - 0.06 * s2, 0.0, -0.05 * s1),
            "Head": (-0.08 + 0.05 * s2, 0.0, 0.04 * s1),
            "Tail": (-0.06 * s2, 0.0, -0.09 * s1),
            "UpperHind.L": (0.50 * amp * c1, 0.0, 0.0), "LowerHind.L": (-0.64 * amp * max(0.0, s1), 0.0, 0.0), "FootHind.L": (0.28 * max(0.0, s1), 0.0, 0.0),
            "UpperHind.R": (-0.50 * amp * c1, 0.0, 0.0), "LowerHind.R": (-0.64 * amp * max(0.0, -s1), 0.0, 0.0), "FootHind.R": (0.28 * max(0.0, -s1), 0.0, 0.0),
        }
        p.update(_folded_wings())
        return (p, (0.0, 0.0, 0.065 * amp * abs(s1)))

    def _air_pose(flap: float, lag: float, bank: float = 0.0, pitch: float = 0.0, tuck: float = 1.0):
        return ({
            "Body": (pitch, bank, 0.0),
            "Neck": (-0.08, 0.0, 0.0),
            "Head": (0.04, 0.0, 0.0),
            "Tail": (-0.08 - 0.05 * pitch, 0.0, 0.0),
            "WingUpper.L": (0.0, -flap, 0.05),
            "WingFore.L": (0.0, -lag, -0.06),
            "WingTip.L": (0.0, -lag * 0.8 - 0.10, -0.08),
            "WingUpper.R": (0.0, flap, -0.05),
            "WingFore.R": (0.0, lag, 0.06),
            "WingTip.R": (0.0, lag * 0.8 + 0.10, 0.08),
            "UpperHind.L": (-0.88 * tuck, 0.0, 0.0), "LowerHind.L": (0.42 * tuck, 0.0, 0.0),
            "UpperHind.R": (-0.88 * tuck, 0.0, 0.0), "LowerHind.R": (0.42 * tuck, 0.0, 0.0),
        }, (0.0, 0.0, 0.14 * math.sin(c + math.pi) if abs(flap) > 0.08 else 0.0))

    if clip == "TakeOff":
        if t < 0.35:
            p = t / 0.35
            return ({
                "Body": (0.22 * p, 0.0, 0.0),
                "WingUpper.L": (0.0, -0.45 * p, -0.8 * (1.0 - p)), "WingUpper.R": (0.0, 0.45 * p, 0.8 * (1.0 - p)),
                "UpperHind.L": (0.55 * math.sin(math.pi * p * 2.0), 0.0, 0.0),
                "UpperHind.R": (-0.55 * math.sin(math.pi * p * 2.0), 0.0, 0.0),
            }, (0.0, 0.0, 0.25 * math.sin(math.pi * p)))
        u = (t - 0.35) / 0.65
        flap = -0.52 * math.sin(math.tau * u * 1.4)
        return _air_pose(flap, flap * 0.4, pitch=0.18 * (1.0 - u * 0.4), tuck=u)
    if clip == "Flap":
        return _air_pose(0.48 * s1, 0.34 * math.sin(c - 0.7), pitch=-0.05 * c1)
    if clip == "Glide":
        return _air_pose(0.05 + 0.03 * s1, 0.03 * s1)
    if clip == "Bank":
        return _air_pose(0.05 + 0.03 * s1, 0.03 * s1, bank=0.38, pitch=-0.04)
    if clip == "Land":
        u = 1.0 - t
        return _air_pose(0.45 * math.sin(math.tau * t * 1.4) * u, 0.20 * u, pitch=0.28 * u, tuck=u * 0.4)
    if clip == "Hit":
        k = math.sin(math.pi * t)
        return ({"Body": (-0.16 * k, 0.15 * k, 0.0), "Neck": (-0.20 * k, 0.0, 0.20 * k), "Head": (0.16 * k, 0.0, 0.18 * k)}, (0.0, -0.08 * k, 0.0))
    ease = min(1.0, t / 0.85)
    ease = ease * ease * (3.0 - 2.0 * ease)
    return ({
        "Body": (0.18 * ease, 1.32 * ease, 0.0),
        "Neck": (0.35 * ease, 0.20 * ease, -0.35 * ease),
        "WingUpper.L": (0.20 * ease, 0.35 * ease, -0.5 * ease),
        "WingUpper.R": (-0.20 * ease, -0.30 * ease, 0.5 * ease),
    }, (0.0, 0.0, -0.58 * ease))


def build_teratorn() -> Path:
    mats = reset()
    mats["hide"] = human.material("Ter_Plumage", _rgb("373333"), 0.92)       # dark charcoal-umber body
    mats["under"] = human.material("Ter_Ruff", _rgb("A79D8F"), 0.94)         # pale collar ruff
    mats["ridge"] = human.material("Ter_Primary", _rgb("221F20"), 0.90)      # jet-black primary feathers
    mats["display"] = human.material("Ter_Head", _rgb("8C4A3A"), 0.86)       # bare crimson-ochre teratorn head
    mats["mark"] = human.material("Ter_Covert", _rgb("635B54"), 0.90)        # warm grey wing coverts

    parts: list[bpy.types.Object] = []
    # Broad soaring avian torso
    dl.loft(parts, [
        ((0.0, -0.78, 0.78), 0.18, 0.16, "Body"),
        ((0.0, -0.34, 0.88), 0.40, 0.36, "Body"),
        ((0.0, 0.18, 0.94), 0.44, 0.40, "Body"),
        ((0.0, 0.58, 1.02), 0.34, 0.32, {"Body": 0.55, "Neck": 0.45}),
    ], mats, sides=10)
    # Pale feathered ruff + bare head + hooked raptor beak
    dl.loft(parts, [
        ((0.0, 0.52, 1.04), 0.25, 0.24, "Neck"),
        ((0.0, 0.64, 1.24), 0.21, 0.20, "Neck"),
    ], mats, "under", sides=8)
    dl.axis_loft(parts, [(0.58, 1.26, 0.15, 0.16), (0.76, 1.34, 0.16, 0.17), (0.94, 1.31, 0.11, 0.11)],
                 "Head", mats, "display", sides=8)
    # Hooked bone-ivory raptor beak
    dl.axis_loft(parts, [(0.88, 1.32, 0.085, 0.095), (1.10, 1.28, 0.055, 0.075), (1.20, 1.18, 0.022, 0.032)],
                 "Head", mats, "bone", sides=6)
    dl.axis_loft(parts, [(0.86, 1.24, 0.068, 0.040), (1.08, 1.23, 0.036, 0.025)], "Jaw", mats, "bone", sides=6)
    dl.eye(parts, (0.145, 0.82, 1.36), 0.032, mats)

    # Broad fanned tail feathers
    for i in range(-2, 3):
        ang = i * 0.14
        dl.taper(parts, [(i * 0.07, -0.70, 0.78), (i * 0.18, -1.26, 0.74 - abs(ang) * 0.04)],
                 [0.09, 0.055], "Tail", mats, "ridge", depth=0.22, sides=5)

    bones = [
        ("Body", (0.0, -0.32, 0.88), (0.0, 0.36, 0.96), None),
        ("Tail", (0.0, -0.72, 0.78), (0.0, -1.24, 0.74), "Body"),
        ("Neck", (0.0, 0.52, 1.04), (0.0, 0.66, 1.30), "Body"),
        ("Head", (0.0, 0.66, 1.30), (0.0, 1.16, 1.26), "Neck"),
        ("Jaw", (0.0, 0.78, 1.24), (0.0, 1.08, 1.23), "Head"),
    ]
    for side, sign in (("L", 1.0), ("R", -1.0)):
        wu, wf, wt = f"WingUpper.{side}", f"WingFore.{side}", f"WingTip.{side}"
        sh = (sign * 0.40, 0.24, 0.96)
        el = (sign * 0.96, 0.18, 1.00)
        wr = (sign * 1.48, 0.26, 1.02)
        tip = (sign * 1.98, 0.12, 1.05)
        # Broad soaring condor wing panels built SPREAD along +/-X
        dl.loft(parts, [
            (sh, 0.13, 0.16, {"Body": 0.25, wu: 0.75}),
            (el, 0.10, 0.14, {wu: 0.45, wf: 0.55}),
            (wr, 0.08, 0.11, {wf: 0.55, wt: 0.45}),
            (tip, 0.045, 0.06, wt),
        ], mats, "mark", sides=6)
        w_verts = [
            Vector((sign * 0.36, -0.44, 0.88)),   # 0: inner trailing
            Vector((sign * 0.40, 0.28, 0.98)),    # 1: shoulder leading
            Vector((sign * 0.96, 0.24, 1.02)),    # 2: elbow leading
            Vector((sign * 1.48, 0.30, 1.04)),    # 3: wrist leading
            Vector((sign * 1.88, 0.18, 1.06)),    # 4: outer leading
            Vector((sign * 0.96, -0.44, 0.94)),   # 5: mid-inner trailing
            Vector((sign * 1.46, -0.34, 0.97)),   # 6: mid-outer trailing
            Vector((sign * 1.82, -0.18, 1.00)),   # 7: outer trailing
        ]
        w_faces = [(0, 1, 2, 5), (5, 2, 3, 6), (6, 3, 4, 7)]
        w_verts_b = [v + Vector((0.0, 0.0, -0.055)) for v in w_verts]
        n_w = len(w_verts)
        all_wf = list(w_faces) + [tuple(reversed([idx + n_w for idx in f])) for f in w_faces]
        wpart = mesh_part(f"TerWingFeathers_{side}", [*w_verts, *w_verts_b], all_wf, mats["hide"])
        for bname, idxs in [
            ("Body", [0, n_w]),
            (wu, [1, 2, 5, 1 + n_w, 2 + n_w, 5 + n_w]),
            (wf, [3, 6, 3 + n_w, 6 + n_w]),
            (wt, [4, 7, 4 + n_w, 7 + n_w]),
        ]:
            g = wpart.vertex_groups.new(name=bname)
            g.add(idxs, 1.0, "REPLACE")
        parts.append(wpart)
        # 5 splayed fingered black primary feathers radiating off the wingtip!
        for p_idx in range(5):
            p_base = Vector((sign * 1.66, 0.12 - p_idx * 0.075, 1.01))
            p_end = p_base + Vector((sign * (0.58 - abs(p_idx - 1.5) * 0.05), -0.08 - p_idx * 0.11, 0.08 + p_idx * 0.015))
            dl.taper(parts, [tuple(p_base), tuple(p_end)], [0.062, 0.014], wt, mats, "ridge", depth=0.26, sides=5)

        # Biped raptor legs + splayed talons
        uh, lh, fh = f"UpperHind.{side}", f"LowerHind.{side}", f"FootHind.{side}"
        h0 = (sign * 0.24, -0.08, 0.78)
        h1 = (sign * 0.25, 0.06, 0.44)
        h2 = (sign * 0.24, -0.08, 0.12)
        h3 = (sign * 0.24, 0.14, 0.04)
        dl.loft(parts, [
            (h0, 0.14, 0.15, {"Body": 0.3, uh: 0.7}),
            (h1, 0.09, 0.10, {uh: 0.5, lh: 0.5}),
            (h2, 0.055, 0.06, {lh: 0.5, fh: 0.5}),
            (h3, 0.07, 0.04, fh),
        ], mats, "mark", sides=7)
        for toe_i in (-1, 0, 1):
            t_end = (h3[0] + toe_i * 0.085, h3[1] + 0.16 - abs(toe_i) * 0.03, 0.015)
            dl.taper(parts, [h2, t_end], [0.034, 0.010], fh, mats, "bone", sides=5)
        bones += [
            (wu, sh, el, "Body"), (wf, el, wr, wu), (wt, wr, tip, wf),
            (uh, h0, h1, "Body"), (lh, h1, h2, uh), (fh, h2, h3, lh),
        ]

    model = join_and_rename(parts, "TeratornMesh")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    floor = min(v.co.z for v in model.data.vertices)
    placement = Matrix.Translation(Vector((0.0, 0.0, -floor)))
    model.data.transform(placement)
    placed_bones = [(b, tuple(placement @ Vector(a)), tuple(placement @ Vector(e)), p) for b, a, e, p in bones]
    rig = _make_rig("Teratorn", placed_bones)
    model.parent = rig
    model.modifiers.new("SkeletonDeform", "ARMATURE").object = rig

    zm_h = w6_a3._make_zone_mat("Mat_HitZone_Head", (0.95, 0.74, 0.18, 0.42))
    zm_b = w6_a3._make_zone_mat("Mat_HitZone_Body", (0.24, 0.80, 0.38, 0.36))
    zm_l = w6_a3._make_zone_mat("Mat_HitZone_Legs", (0.90, 0.22, 0.18, 0.40))
    p_pt = lambda x, y, z: tuple(placement @ Vector((x, y, z)))
    w6_a3._spawn_bone_hitzone("HitZone_Head", rig, "Head", p_pt(0.0, 0.88, 1.31), (0.36, 0.62, 0.36), zm_h)
    w6_a3._spawn_bone_hitzone("HitZone_Body", rig, "Body", p_pt(0.0, -0.02, 0.90), (0.92, 1.32, 0.76), zm_b)
    w6_a3._spawn_bone_hitzone("HitZone_Legs_L", rig, "UpperHind.L", p_pt(0.24, 0.0, 0.42), (0.24, 0.34, 0.74), zm_l)
    w6_a3._spawn_bone_hitzone("HitZone_Legs_R", rig, "UpperHind.R", p_pt(-0.24, 0.0, 0.42), (0.24, 0.34, 0.74), zm_l)
    _spawn_empty_marker("Seat", rig, "Body", p_pt(0.0, 0.02, 1.32))
    # First-person eye positioned behind collar ruff so pale ruff + crimson head + hooked beak frame lower center cleanly!
    fp_eye = _spawn_empty_marker("FpEye", rig, "Body", p_pt(0.0, -0.06, 1.62))

    set_frames()
    rig.animation_data_create()
    _add_clip_full(rig, "Idle", 56, lambda t: _ter_pose(t, "Idle"), loop=True)
    _add_clip_full(rig, "Walk", 34, lambda t: _ter_pose(t, "Walk"), loop=True)
    _add_clip_full(rig, "Run", 24, lambda t: _ter_pose(t, "Run"), loop=True)
    _add_clip_full(rig, "TakeOff", 28, lambda t: _ter_pose(t, "TakeOff"), loop=False)
    _add_clip_full(rig, "Flap", 26, lambda t: _ter_pose(t, "Flap"), loop=True)
    _add_clip_full(rig, "Glide", 40, lambda t: _ter_pose(t, "Glide"), loop=True)
    _add_clip_full(rig, "Bank", 40, lambda t: _ter_pose(t, "Bank"), loop=True)
    _add_clip_full(rig, "Land", 28, lambda t: _ter_pose(t, "Land"), loop=False)
    _add_clip_full(rig, "Hit", 16, lambda t: _ter_pose(t, "Hit"), loop=False)
    _add_clip_full(rig, "Death", 30, lambda t: _ter_pose(t, "Death"), loop=False)

    out_glb = GLB_DIR / "teratorn.glb"
    export_gltf(out_glb, animated=True)

    _render_creature_angles(rig, "teratorn", cam_dist=6.2, target_z=0.92, clips=[
        ("Idle", 0.0, "threequarter"),
        ("Walk", 0.25, "side_walk"),
        ("Flap", 0.25, "front_flap"),
        ("Glide", 0.0, "top_glide"),
    ])
    _render_fp_cockpit(rig, fp_eye, "teratorn", [
        ("Glide", 0.0, 0.0, 0.0, "glide"),
        ("Bank", 0.25, 0.0, 12.0, "bank"),
        ("Glide", 0.0, -52.0, 0.0, "dive"),
    ])
    return out_glb


def _render_fp_cockpit(rig: bpy.types.Object, fp_eye: bpy.types.Object, base_name: str,
                       views: list[tuple[str, float, float, float, str]]) -> None:
    """Render 16:9 first-person cockpit views (78 deg FOV) verifying clear horizon, wings & -65 deg steep dive sight."""
    bru.setup_render(width=800, height=450, samples=12, bg_rgb=(0.45, 0.56, 0.68))
    ground = bru.add_gallery_lights_and_ground(ground_size=180.0, ground_rgb=(0.30, 0.34, 0.24))
    ground.location.z = -18.0  # simulate 18 m flight altitude over valley floor
    cam = bru.ensure_camera("FPCockpitCam", lens=24.0)
    cam.data.lens_unit = "FOV"
    cam.data.angle = math.radians(78.0)

    hz_objs = [o for o in bpy.data.objects if o.name.startswith("HitZone_")]
    for o in hz_objs:
        o.hide_render = True

    orig_rot = rig.rotation_euler.copy()
    for clip_name, t_val, body_pitch_deg, cam_roll_deg, tag in views:
        _set_pose_at(rig, clip_name, t_val)
        # Pitch the flyer into a real dive on the steep-dive shot (body pitches -52 deg, eye looks -65 deg down!)
        rig.rotation_euler = (math.radians(body_pitch_deg), 0.0, 0.0)
        bpy.context.view_layer.update()
        eye_pos = fp_eye.matrix_world.translation.copy()
        look_pitch_deg = -65.0 if body_pitch_deg < -10.0 else -6.0
        pitch_rad = math.radians(look_pitch_deg)
        fwd = Vector((0.0, math.cos(pitch_rad), math.sin(pitch_rad)))
        cam.location = eye_pos
        direction = (eye_pos + fwd * 14.0) - eye_pos
        q = direction.to_track_quat("-Z", "Y")
        if abs(cam_roll_deg) > 0.1:
            q = q @ Matrix.Rotation(math.radians(cam_roll_deg), 3, "Z").to_quaternion()
        cam.rotation_euler = q.to_euler()
        bpy.context.scene.camera = cam
        bpy.context.scene.render.filepath = str(RAW_DIR / f"{base_name}_fp_{tag}.png")
        bpy.ops.render.render(write_still=True)

    rig.rotation_euler = orig_rot
    bpy.context.view_layer.update()
    bpy.data.objects.remove(ground, do_unlink=True)


# =============================================================================
# 4. SKY ROOST (18th O9 Building Family — 4 Stages + 6 Lineages + Perch_0..3)
# =============================================================================

def _cyl_mesh(loc: tuple, r_top: float, r_bot: float, height: float, segs: int, mat, rot=(0.0, 0.0, 0.0)) -> bpy.types.Object:
    bpy.ops.mesh.primitive_cylinder_add(vertices=segs, radius=1.0, depth=height, location=loc, rotation=rot)
    obj = bpy.context.active_object
    for v in obj.data.vertices:
        r = r_top if v.co.z > 0.0 else r_bot
        v.co.x *= r
        v.co.y *= r
    obj.data.materials.append(mat)
    return obj


def _build_sky_roost_stage_parts(stage: int, mats: dict) -> list[bpy.types.Object]:
    """Build authentic Stone Age Sky Roost base geometry for stage 0..3."""
    parts: list[bpy.types.Object] = []
    # Stepped dry-stone cairn foundation (radius 2.6 m)
    h_base = 0.38 if stage == 3 else 0.52
    parts.append(_cyl_mesh((0.0, 0.0, h_base * 0.5), 2.15, 2.60, h_base, 9, mats["Mat_Stone"]))
    if stage < 3:
        parts.append(_cyl_mesh((0.0, 0.0, 0.64), 1.55, 1.85, 0.28, 8, mats["Mat_Stone"]))
    # Perimeter cairn boulders
    for i in range(6 if stage < 3 else 4):
        ang = math.tau * i / 6.0 + 0.22
        parts.append(stone((math.cos(ang) * 2.25, math.sin(ang) * 2.25, 0.28), (0.62, 0.52, 0.44), mats["Mat_Stone"], ang, detail=0))

    # Central lashed mast
    mast_h = 1.45 if stage == 3 else (4.20 if stage == 2 else 5.30)
    mast_tilt = (0.14, -0.09, 0.0) if stage == 2 else ((0.05, 0.03, 0.0) if stage == 1 else (0.0, 0.0, 0.0))
    parts.append(_cyl_mesh((0.0, 0.0, 0.50 + mast_h * 0.5), 0.20, 0.42, mast_h, 7, mats["Mat_Frame"], mast_tilt))

    if stage == 3:
        # Rubble: fallen broken mast + snapped perch beams + scattered thatch
        parts.append(box_part((0.95, 0.72, 0.44), (3.4, 0.28, 0.26), mats["Mat_Frame"], (0.06, 0.14, 0.55)))
        parts.append(box_part((-1.05, -0.65, 0.36), (2.2, 0.22, 0.22), mats["Mat_Frame"], (-0.08, -0.10, -0.70)))
        parts.append(box_part((0.40, -1.10, 0.26), (1.4, 0.95, 0.22), mats["Mat_Cover"], (0.0, 0.0, 0.30)))
        return parts

    # Radiating timber perch arms, angled braces, woven landing pads
    arm_count = 4 if stage < 2 else 2
    for i in range(arm_count):
        ang = math.tau * (i + 0.5) / 4.0
        ox, oy = math.sin(ang), math.cos(ang)
        lvl = 2.65 + 0.65 * (i % 2)
        sag = -0.14 if stage >= 1 and i % 2 == 1 else 0.0
        # Horizontal beam outward from mast
        parts.append(timber((ox * 0.28, oy * 0.28, lvl), (ox * 2.85, oy * 2.85, lvl + sag), 0.14, mats["Mat_Frame"]))
        # Diagonal bracing strut
        parts.append(timber((ox * 0.30, oy * 0.30, lvl - 1.35), (ox * 2.05, oy * 2.05, lvl - 0.08 + sag), 0.10, mats["Mat_Frame"]))
        # Crossbar perch rail
        px, py = math.cos(ang), -math.sin(ang)
        parts.append(timber((ox * 2.75 - px * 0.78, oy * 2.75 - py * 0.78, lvl + 0.06 + sag),
                            (ox * 2.75 + px * 0.78, oy * 2.75 + py * 0.78, lvl + 0.06 + sag), 0.11, mats["Mat_Frame"]))
        # Woven reed/thatch landing nest pad on plinth edge
        parts.append(_cyl_mesh((ox * 1.65, oy * 1.65, 0.68), 0.72, 0.82, 0.20, 8, mats["Mat_Cover"]))

    # Top woven shelter crown + bone/antler wind-vane + FactionTrim banner
    if stage < 2:
        parts.append(_cyl_mesh((0.0, 0.0, 5.75), 0.12, 0.95, 0.92, 8, mats["Mat_Cover"]))
        parts.append(box_part((0.0, 0.58, 4.55), (0.08, 0.78, 1.25), mats["FactionTrim"]))
    else:
        parts.append(box_part((0.0, 0.52, 3.65), (0.08, 0.55, 0.85), mats["FactionTrim"], (0.18, 0.0, 0.25)))
    return parts


def _build_sky_roost_lineage_dressing(lineage: str, st_idx: int, mats: dict) -> list[bpy.types.Object]:
    """Bold, unmistakable silhouette-level lineage architecture for Sky Roost (<= 340 tris per stage).
    Dresses BOTH the stone terrace perimeter AND the upper perch tower / arms so each of the 6 lineages
    reads distinctly from 40 m away while strictly honoring O9 budgets and tint hygiene.
    """
    parts: list[bpy.types.Object] = []
    # Scale down upper-tower dressing cleanly across damage stages (0=Intact, 1=Damaged, 2=Critical, 3=Rubble)
    has_upper = st_idx <= 1
    has_mid = st_idx <= 2
    r_base = 2.08
    z_plinth = 0.42 if st_idx < 3 else 0.14
    corners = [(-1.55, -1.55), (1.55, -1.55), (1.55, 1.55), (-1.55, 1.55)]
    front_two = [(-1.55, -1.55), (1.55, -1.55)]

    if lineage == "goliath":
        # 4 sweeping curved ivory mammoth tusks around the terrace + heavy fur-pelt canopy collar & skull crest
        for cx, cy in corners:
            sx = -1.0 if cx < 0 else 1.0
            sy = -1.0 if cy < 0 else 1.0
            h_scale = 0.55 if st_idx == 3 else (0.85 if st_idx == 2 else 1.0)
            p0 = (cx * 0.88, cy * 0.88, z_plinth)
            p1 = (cx * 1.18, cy * 1.18, z_plinth + 1.15 * h_scale)
            p2 = (cx * 0.86, cy * 0.86, z_plinth + 2.30 * h_scale)
            parts.append(timber(p0, p1, 0.13, mats["bone"]))
            if st_idx < 3:
                parts.append(timber(p1, p2, 0.085, mats["bone"]))
        # Heavy fur-pelt collar skirt around tower & canopy eaves + skull fetish + FactionTrim war-sash
        if has_mid:
            parts.append(_cyl_mesh((0.0, 0.0, 2.35), 0.72, 0.92, 0.58, 7, mats["fur_pelt"]))
            parts.append(stone((0.0, -0.78, 2.52), (0.58, 0.42, 0.52), mats["bone"], 0.1))
        if has_upper:
            parts.append(_cyl_mesh((0.0, 0.0, 4.92), 0.98, 1.18, 0.46, 8, mats["fur_pelt"]))
            parts.append(box_part((0.0, -0.82, 3.85), (0.72, 0.10, 1.15), mats["FactionTrim"]))
        else:
            parts.append(box_part((-1.25, -1.55, 0.72), (0.55, 0.10, 0.65), mats["FactionTrim"]))

    elif lineage == "swift_kin":
        # 4 tall feathered wind-standards soaring above the perch deck + sun-cloth sails + forked FactionTrim pennants
        for idx, (cx, cy) in enumerate(corners):
            if st_idx == 3 and idx >= 2:
                continue
            sx = -1.0 if cx < 0 else 1.0
            top_z = 1.25 if st_idx == 3 else (3.65 if st_idx == 2 else 5.05)
            lean_x = cx * 1.16 if st_idx < 3 else cx * 0.85
            parts.append(timber((cx * 0.90, cy * 0.90, z_plinth), (lean_x, cy * 1.10, top_z), 0.062, mats["oak"]))
            # Fanned cream-gold feather plumes at mast top
            for fi in (-1, 0, 1):
                parts.append(box_part(
                    (lean_x + sx * 0.16, cy * 1.10 - 0.10, top_z - 0.25 + fi * 0.22),
                    (0.08, 0.52, 0.48), mats["swift_feather"], (fi * 0.22, sx * 0.18, sx * 0.35)
                ))
        if has_upper:
            # Diagonal sun-cloth wind sails slung beneath the perch arms + bright FactionTrim tail banner
            parts.append(box_part((-1.35, -0.25, 2.95), (1.75, 0.06, 0.78), mats["swift_feather"], (0.0, 0.22, 0.15)))
            parts.append(box_part((1.35, 0.25, 2.95), (1.75, 0.06, 0.78), mats["swift_feather"], (0.0, -0.22, 0.15)))
            parts.append(box_part((0.0, -1.15, 4.35), (0.10, 1.15, 1.35), mats["FactionTrim"], (0.0, 0.0, 0.22)))
        else:
            parts.append(box_part((-1.25, -1.55, 0.82), (0.48, 0.08, 0.72), mats["FactionTrim"]))

    elif lineage == "stalker":
        # Giant branching stag-antler crown racks + layered lush dark-green canopy foliage wraps around tower & base
        for idx, (cx, cy) in enumerate(front_two if st_idx >= 2 else corners):
            sx = -1.0 if cx < 0 else 1.0
            sy = -1.0 if cy < 0 else 1.0
            h_top = 1.10 if st_idx == 3 else 2.55
            parts.append(timber((cx * 0.90, cy * 0.90, z_plinth), (cx * 0.95, cy * 0.95, h_top), 0.075, mats["oak"]))
            # Forked ivory antlers branching wide & high
            parts.append(timber((cx * 0.95, cy * 0.95, h_top * 0.85), (cx * 1.48, cy * 1.25, h_top + 0.95), 0.052, mats["bone"]))
            parts.append(timber((cx * 1.20, cy * 1.10, h_top + 0.35), (cx * 1.18, cy * 1.50, h_top + 1.02), 0.040, mats["bone"]))
            parts.append(stone((cx * 0.95, cy * 0.95, h_top * 0.55), (0.72, 0.68, 0.58), mats["stalker_leaf"], sx))
        if has_mid:
            # Forest bough canopy crown hugging perch hub & roof eaves
            parts.append(stone((0.0, 0.0, 2.85), (1.75, 1.75, 0.62), mats["stalker_leaf"], 0.3))
        if has_upper:
            parts.append(stone((0.0, 0.0, 5.45), (1.85, 1.85, 0.68), mats["stalker_leaf"], -0.4))
            parts.append(timber((0.0, -0.30, 5.65), (-1.15, -0.55, 6.45), 0.060, mats["bone"]))
            parts.append(timber((0.0, -0.30, 5.65), (1.15, -0.55, 6.45), 0.060, mats["bone"]))
            parts.append(box_part((0.0, -0.95, 3.75), (0.62, 0.08, 1.05), mats["FactionTrim"]))
        else:
            parts.append(box_part((-1.25, -1.55, 0.72), (0.50, 0.08, 0.62), mats["FactionTrim"]))

    elif lineage == "crag_born":
        # Heavy monolithic stepped dry-stone corner piers + stone parapet collar & chiseled rune-monolith tower buttresses
        for cx, cy in corners:
            h_m = 0.45 if st_idx == 3 else 1.0
            parts.append(stone((cx * 0.92, cy * 0.92, z_plinth + 0.35 * h_m), (0.98, 0.92, 0.85 * h_m), mats["slate_dark"], 0.4))
            if st_idx < 3:
                parts.append(stone((cx * 0.88, cy * 0.88, z_plinth + 1.15 * h_m), (0.72, 0.70, 0.92 * h_m), mats["crag_stone"], -0.3))
                parts.append(box_part((cx * 0.88, cy * 0.88, z_plinth + 1.78 * h_m), (0.56, 0.54, 0.42), mats["slate_dark"]))
        if has_mid:
            # Heavy octagonal dry-stone masonry jacket reinforcing central tower shaft
            parts.append(_cyl_mesh((0.0, 0.0, 1.65), 0.78, 1.18, 2.35, 6, mats["crag_stone"]))
            parts.append(_cyl_mesh((0.0, 0.0, 2.85), 1.05, 0.82, 0.42, 6, mats["slate_dark"]))
        if has_upper:
            # Stepped stone monolith cap crowning the lookout roof
            parts.append(box_part((0.0, 0.0, 5.38), (1.52, 1.52, 0.44), mats["slate_dark"]))
            parts.append(box_part((0.0, 0.0, 5.82), (0.92, 0.92, 0.48), mats["crag_stone"]))
            parts.append(box_part((0.0, -1.05, 2.25), (0.85, 0.12, 0.95), mats["FactionTrim"]))
        else:
            parts.append(box_part((-1.25, -1.55, 0.75), (0.55, 0.10, 0.60), mats["FactionTrim"]))

    elif lineage == "ash_walker":
        # 4 tall dramatic canted black obsidian/basalt spires + glowing orange volcanic ember braziers on plinth & perch deck!
        for idx, (cx, cy) in enumerate(corners):
            h_top = 1.35 if st_idx == 3 else (3.10 if st_idx == 2 else 4.25)
            # Jagged canted volcanic basalt spire thrusting outward
            parts.append(timber((cx * 0.86, cy * 0.86, z_plinth), (cx * 1.34, cy * 1.34, h_top), 0.19, mats["volc_rock"]))
            # Glowing volcanic ember brazier bowl at plinth corner
            parts.append(box_part((cx * 1.08, cy * 1.08, z_plinth + 0.55), (0.48, 0.48, 0.42), mats["volc_rock"]))
            parts.append(stone((cx * 1.08, cy * 1.08, z_plinth + 0.92), (0.38, 0.38, 0.36), mats["ash_ember"], idx * 0.4))
        if has_mid:
            # Obsidian spike crown + glowing upper hearth brazier beside the perch arms
            parts.append(_cyl_mesh((0.0, 0.0, 2.55), 0.65, 0.82, 0.55, 6, mats["volc_rock"]))
            parts.append(stone((0.0, -0.78, 2.95), (0.56, 0.44, 0.48), mats["ash_ember"], 0.2))
        if has_upper:
            parts.append(timber((0.0, 0.0, 5.25), (0.0, 0.0, 6.75), 0.16, mats["volc_rock"]))
            parts.append(box_part((0.0, -0.92, 4.15), (0.68, 0.10, 1.15), mats["FactionTrim"]))
        else:
            parts.append(box_part((-1.25, -1.55, 0.75), (0.52, 0.10, 0.62), mats["FactionTrim"]))

    else:  # fen_tidal
        # Sweeping arched ivory whalebone ribcage framing the tower + bright coastal teal reed-board windshields!
        for cx, cy in corners:
            h_m = 0.45 if st_idx == 3 else (0.78 if st_idx == 2 else 1.0)
            p0 = (cx * 1.02, cy * 1.02, z_plinth)
            p1 = (cx * 1.30, cy * 1.30, z_plinth + 1.85 * h_m)
            p2 = (cx * 0.55, cy * 0.55, z_plinth + 3.55 * h_m)
            parts.append(timber(p0, p1, 0.11, mats["bone"]))
            if st_idx < 3:
                parts.append(timber(p1, p2, 0.085, mats["bone"]))
        # Bold coastal teal reed-board fascia shields on terrace & perch deck + shell garlands
        for sx in (-1.0, 1.0):
            parts.append(box_part((sx * 1.52, -1.52, z_plinth + 0.85 if st_idx < 3 else z_plinth + 0.35),
                                  (0.75, 0.12, 0.92 if st_idx < 3 else 0.42), mats["fen_teal"], (0.0, 0.0, sx * 0.52)))
            parts.append(stone((sx * 1.52, -1.62, z_plinth + 1.15 if st_idx < 3 else z_plinth + 0.50),
                               (0.32, 0.24, 0.32), mats["fen_shell"], sx))
        if has_upper:
            parts.append(_cyl_mesh((0.0, 0.0, 5.18), 0.92, 1.48, 0.52, 8, mats["fen_teal"]))
            parts.append(box_part((0.0, -1.10, 3.72), (0.95, 0.10, 0.92), mats["fen_teal"]))
            parts.append(box_part((0.0, -1.18, 3.52), (0.48, 0.08, 0.98), mats["FactionTrim"]))
        else:
            parts.append(box_part((-1.25, -1.55, 0.72), (0.48, 0.08, 0.62), mats["FactionTrim"]))

    return parts


def build_sky_roost() -> Path:
    mats = reset()
    w6_o9._add_o9_contract_mats(mats)

    stage_names = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
    stage_empties = {}
    for st_idx, st_name in enumerate(stage_names):
        st_empty = bpy.data.objects.new(st_name, None)
        bpy.context.scene.collection.objects.link(st_empty)
        stage_empties[st_name] = st_empty

        parts = _build_sky_roost_stage_parts(st_idx, mats)
        base_obj = join_and_rename(parts, f"Base_SkyRoost_{st_idx}")
        base_obj.parent = st_empty

        mn, mx = w6b_o9._bbox_of_meshes([base_obj])
        for lin_key, lin_pascal in LINEAGE_PASCAL.items():
            d_parts = _build_sky_roost_lineage_dressing(lin_key, st_idx, mats)
            d_obj = join_and_rename(d_parts, f"Dress_{lin_pascal}_Perimeter_{st_idx}")
            d_obj.name = f"Dress_{lin_pascal}_Perimeter"
            d_obj.parent = st_empty

        if st_name in ("Stage_Damaged", "Stage_Critical"):
            smoke = bpy.data.objects.new("FX_Smoke_1", None)
            smoke.location = Vector((0.0, 0.0, mx.z * 0.72))
            bpy.context.scene.collection.objects.link(smoke)
            smoke.parent = st_empty
        if st_name == "Stage_Critical":
            ember = bpy.data.objects.new("FX_Ember_1", None)
            ember.location = Vector((0.35, -0.35, 1.15))
            bpy.context.scene.collection.objects.link(ember)
            ember.parent = st_empty

    # Solid 3.4 m radius convex collider (C14)
    col = _cyl_mesh((0.0, 0.0, 2.2), 3.1, 3.4, 4.4, 10, mats["Mat_Stone"])
    col.name = "Collider-convcolonly"

    # Four Perch_0..3 markers matching C14 / flight_controller.gd PERCH_RADIUS (~6.8 m outer perches + visual arm perches)
    for i in range(4):
        ang = math.tau * (i + 0.5) / 4.0
        lvl = 2.65 + 0.65 * (i % 2) + 0.14
        _spawn_empty_marker(f"Perch_{i}", None, "", (math.sin(ang) * 2.75, math.cos(ang) * 2.75, lvl))

    out_glb = GLB_DIR / "building_sky_roost_o9_stages.glb"
    export_gltf(out_glb, animated=False)

    # Render GB review sheets: all 4 stages (CragBorn) + 6 lineage variants (Intact)
    bru.setup_render(width=512, height=384, samples=14, bg_rgb=(0.24, 0.23, 0.19))
    ground = bru.add_gallery_lights_and_ground(ground_size=40.0)
    cam = bru.ensure_camera("RoostCam", lens=36.0)
    col.hide_render = True

    def _show_stage(active_stage: str, active_lineage: str) -> None:
        for s_name, s_emp in stage_empties.items():
            vis = (s_name == active_stage)
            for child in s_emp.children:
                if child.name.startswith("Dress_"):
                    child.hide_render = not (vis and child.name.startswith(f"Dress_{active_lineage}_"))
                else:
                    child.hide_render = not vis

    for st_name in stage_names:
        _show_stage(st_name, "CragBorn")
        bru.render_to_file(cam, (7.4, -7.4, 5.2), (0.0, 0.0, 2.4), RAW_DIR / f"sky_roost_{st_name}.png", lens=36.0)

    for lin_pascal in LINEAGE_PASCAL.values():
        _show_stage("Stage_Intact", lin_pascal)
        bru.render_to_file(cam, (7.4, -7.4, 5.2), (0.0, 0.0, 2.4), RAW_DIR / f"sky_roost_lin_{lin_pascal}.png", lens=36.0)

    bpy.data.objects.remove(ground, do_unlink=True)
    return out_glb


def main() -> None:
    GLB_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    only = ""
    if "--" in sys.argv:
        for arg in sys.argv[sys.argv.index("--") + 1 :]:
            if arg.startswith("--only="):
                only = arg.split("=", 1)[1].strip().lower()
    print("=== O11 GA/GB Asset Build Start ===", only or "all")
    if only in ("", "all", "triceratops"):
        build_triceratops("ochrefrill", render_motion_strip=True)
        build_triceratops("redshield", render_motion_strip=False)
        build_triceratops("ironfrill", render_motion_strip=False)
    if only in ("", "all", "azhdarchid", "flyers"):
        build_azhdarchid()
    if only in ("", "all", "teratorn", "flyers"):
        build_teratorn()
    if only in ("", "all", "roost", "sky_roost"):
        build_sky_roost()
    print("=== O11 GA/GB Asset Build Complete ===", GLB_DIR)


if __name__ == "__main__":
    main()
