"""
Christ Fallow - Prehistoric Cave & Shrine Wildlife V2 Full Rebuild (10 GLBs)
================================================================================
Rebuilds all 10 Cave & Shrine wildlife GLBs under `assets/models/cave/wildlife/`
from scratch in Blender 4.5 using full Prehistoric V2 sculpting (`FaunaMesh`,
organic multi-station tubes, articulated limbs, fur/gill/wing detail, matte
PBR + glossy torchlight eyes, BVHTree `COLOR_0` Vertex-AO, transparent
`HitZone_*` / `CaveProbe_*` hulls) and expressive IK-planted / articulated V2
animations.

Group A - 5 Live Hollow Jaw & Waking Hollow GLBs (24 fps, exact runtime contracts):
  - hollow_jaw_brown_bear.glb      (21 joints + 6 HitZones = 27; Swipe=1.5417s exact)
  - hollow_jaw_cave_lion.glb       (19 joints + 6 HitZones + 1 Probe = 26)
  - hollow_jaw_cave_hyena.glb      (19 joints + 6 HitZones + 1 Probe = 26)
  - hollow_jaw_giant_bat.glb       (7 joints + 4 HitZones + 3 Probes = 14)
  - hollow_jaw_cave_salamander.glb (9 joints + 6 HitZones = 15; no Lunge)

Group B - 5 Standalone / Den Cave Wildlife GLBs (30 fps, full V2 rigs & clips):
  - cave_bear_alpha.glb            (21 joints + 6 HitZones)
  - cave_lion_alpha.glb            (21 joints + 6 HitZones; Snarl)
  - cave_hyena_den.glb             (21 joints + 6 HitZones; Snap)
  - giant_cave_bat.glb             (12 joints + 6 HitZones; Swoop w/ WingL/WingR)
  - blind_cave_salamander.glb      (21 joints + 6 HitZones; low-crawler w/ external gills)

Run:
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_cave_wildlife_v2.py
Optional filter:
  .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_cave_wildlife_v2.py '--only=hollow_jaw_brown_bear,cave_lion_alpha'
"""

from __future__ import annotations

import json
import math
import os
import struct
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Euler, Matrix, Quaternion, Vector

sys.dont_write_bytecode = True
SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent.parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import prehistoric_fauna_v2 as fv2  # noqa: E402
import generate_wildlife_v2_all as wv2  # noqa: E402

OUT_DIR = PROJECT_ROOT / "assets" / "models" / "cave" / "wildlife"


def _sm(x: float) -> float:
    x = max(0.0, min(1.0, float(x)))
    return x * x * (3.0 - 2.0 * x)


def _c1_impulse(t: float, peak: float = 0.24) -> float:
    if t <= 0.0 or t >= 1.0:
        return 0.0
    u = t / peak
    return (u * math.exp(1.0 - u)) * ((1.0 - t * t) ** 2)


def _interp_keys(keys: tuple, frame: float):
    for start, end in zip(keys, keys[1:]):
        if frame <= end[0]:
            span = max(1e-6, end[0] - start[0])
            b = _sm((frame - start[0]) / span)
            out = []
            for a, c in zip(start[1:], end[1:]):
                if isinstance(a, tuple):
                    out.append(Vector(a).lerp(Vector(c), b))
                else:
                    out.append(a + (c - a) * b)
            return out
    return [Vector(v) if isinstance(v, tuple) else v for v in keys[-1][1:]]


def _build_cave_materials(palette: dict, extra: dict | None = None) -> dict[str, bpy.types.Material]:
    mats = fv2.build_fauna_materials(palette)
    if extra:
        for k, spec in extra.items():
            mats[k] = fv2.make_fauna_mat(f"Mat_{k.title()}", *spec)
    return mats


def _add_cave_probe_or_hitzone(
    rig: bpy.types.Object,
    name: str,
    bone_name: str,
    center: tuple[float, float, float],
    half_ext: tuple[float, float, float] | None = None,
) -> None:
    _reset_pose(rig)
    inv_mat = fv2.make_fauna_mat("Mat_Invisible_HitZone", (0.5, 0.5, 0.5), 0.95, specular=0.0, alpha=0.0)
    hx, hy, hz = half_ext if half_ext is not None else (0.005, 0.005, 0.005)
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co.x *= hx * 2.0
        v.co.y *= hy * 2.0
        v.co.z *= hz * 2.0
    mesh = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(mesh)
    bm.free()
    mesh.materials.append(inv_mat)

    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    obj.parent = rig
    obj.parent_type = "BONE"
    obj.parent_bone = bone_name
    bpy.context.view_layer.update()
    obj.matrix_world = Matrix.Translation(Vector(center))


def _reset_pose(rig: bpy.types.Object) -> None:
    if rig.animation_data:
        rig.animation_data.action = None
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


def _turn_bone(pbone: bpy.types.PoseBone, pitch: float = 0.0, roll: float = 0.0, yaw: float = 0.0) -> None:
    """Apply unambiguous Blender armature-world Euler (radians: pitch=X, roll=Y, yaw=Z)."""
    pbone.rotation_mode = "QUATERNION"
    rest = pbone.bone.matrix_local.to_quaternion()
    rot = Euler((pitch, roll, yaw), "XYZ").to_quaternion()
    pbone.rotation_quaternion = rest.inverted() @ rot @ rest


def _shift_bone(rig: bpy.types.Object, pbone: bpy.types.PoseBone, delta: tuple[float, float, float]) -> None:
    rest3 = (rig.matrix_world @ pbone.bone.matrix_local).to_3x3()
    pbone.location = rest3.inverted() @ Vector(delta)


def _setup_ik(rig: bpy.types.Object, leg_bones: dict[str, tuple[str, str]]):
    """Create temporary ankle targets & 2-bone IK constraints matching `leg_bones` mapping.

    leg_bones maps short leg key (e.g. 'ForeL') -> (lower_bone_name, foot_bone_name).
    Returns dict[key] = (target_obj, rest_matrix_world, ik_constraint, copy_rot_constraint).
    """
    controls = {}
    for leg, (lower_name, foot_name) in leg_bones.items():
        ankle = rig.data.bones[foot_name]
        rest = rig.matrix_world @ ankle.matrix_local
        target = bpy.data.objects.new(f"_IK_{leg}", None)
        bpy.context.scene.collection.objects.link(target)
        target.matrix_world = rest
        ik = rig.pose.bones[lower_name].constraints.new("IK")
        ik.target = target
        ik.chain_count = 2
        ik.use_stretch = False
        ik.iterations = 80
        rot_c = rig.pose.bones[foot_name].constraints.new("COPY_ROTATION")
        rot_c.target = target
        controls[leg] = (target, rest, ik, rot_c, lower_name, foot_name)
    return controls


def _place_ankle(controls: dict, leg: str, offset_xyz: tuple[float, float, float], pitch_rad: float | Quaternion = 0.0) -> None:
    target, rest, _, _, _, _ = controls[leg]
    target.matrix_world = Matrix.Translation(Vector(offset_xyz)) @ rest
    target.rotation_mode = "QUATERNION"
    rot = pitch_rad if isinstance(pitch_rad, Quaternion) else Quaternion((1.0, 0.0, 0.0), pitch_rad)
    target.rotation_quaternion = rot @ rest.to_quaternion()


def _bake_clip(
    rig: bpy.types.Object,
    clip_name: str,
    frames: int,
    pose_fn,
    fps: int = 24,
    loop: bool = False,
    leg_bones: dict[str, tuple[str, str]] | None = None,
    root_bone: str = "Body",
) -> bpy.types.Action:
    """Bake per-frame transforms (optionally with 2-bone foot IK) into a Blender 4.5 NLA strip."""
    bpy.context.scene.render.fps = fps
    bpy.context.scene.frame_end = frames + 1
    _reset_pose(rig)

    controls = _setup_ik(rig, leg_bones) if leg_bones else {}
    samples: list[dict[str, Matrix]] = []
    for f_idx in range(frames + 1):
        pose_fn(rig, f_idx, frames, controls)
        bpy.context.view_layer.update()
        ev = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        samples.append({pb.name: pb.matrix.copy() for pb in ev.pose.bones})

    for _, (target, _, ik, rot_c, lower_name, foot_name) in controls.items():
        rig.pose.bones[lower_name].constraints.remove(ik)
        rig.pose.bones[foot_name].constraints.remove(rot_c)
        bpy.data.objects.remove(target, do_unlink=True)

    _reset_pose(rig)
    action = bpy.data.actions.new(clip_name)
    data = rig.animation_data
    data.action = action
    action.use_cyclic = loop
    previous: dict[str, Quaternion] = {}

    for f_idx, mats in enumerate(samples):
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            mat = mats[pb.name]
            if pb.parent is None:
                basis = pb.bone.convert_local_to_pose(mat, pb.bone.matrix_local, invert=True)
            else:
                basis = pb.bone.convert_local_to_pose(
                    mat,
                    pb.bone.matrix_local,
                    invert=True,
                    parent_matrix=mats[pb.parent.name],
                    parent_matrix_local=pb.parent.bone.matrix_local,
                )
            loc, rot, scale = basis.decompose()
            if pb.name in previous:
                rot.make_compatible(previous[pb.name])
            previous[pb.name] = rot.copy()
            pb.location = loc if pb.name == root_bone else Vector((0.0, 0.0, 0.0))
            pb.rotation_quaternion = rot
            pb.scale = scale
            if pb.name == root_bone:
                pb.keyframe_insert(data_path="location", frame=f_idx + 1, group=pb.name)
            pb.keyframe_insert(data_path="rotation_quaternion", frame=f_idx + 1, group=pb.name)

    bag = action.layers[0].strips[0].channelbag(action.slots[0])
    for curve in bag.fcurves:
        for kp in curve.keyframe_points:
            kp.interpolation = "LINEAR"

    slot = data.action_slot
    data.action = None
    track = data.nla_tracks.new()
    track.name = clip_name
    strip = track.strips.new(clip_name, 1, action)
    strip.action_slot = slot
    track.mute = True
    _reset_pose(rig)
    return action


def _export_cave_glb(
    out_path: Path,
    rig: bpy.types.Object,
    expected_anims: list[tuple[str, float]],
    expected_hitzones: int,
    expected_probes: list[str] | None = None,
) -> tuple[int, int]:
    """Atomic GLB export + binary contract validation (animations, timings, COLOR_0, HitZones, CaveProbes)."""
    _reset_pose(rig)
    bpy.context.scene.frame_set(1)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    tmp_path = out_path.with_name(out_path.stem + ".tmp.glb")
    bpy.ops.export_scene.gltf(
        filepath=str(tmp_path),
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_materials="EXPORT",
        export_vertex_color="ACTIVE",
        export_all_vertex_colors=False,
        export_texcoords=True,
        export_normals=True,
        export_skins=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_frame_range=False,
        export_image_format="NONE",
        export_optimize_animation_size=False,
    )
    os.replace(tmp_path, out_path)

    raw = out_path.read_bytes()
    magic, version, total_len = struct.unpack("<4sII", raw[:12])
    assert magic == b"glTF" and version == 2 and total_len == len(raw), f"{out_path.name}: bad GLB header!"
    jlen = struct.unpack("<I", raw[12:16])[0]
    g = json.loads(raw[20 : 20 + jlen])

    assert len(g.get("textures", [])) == 0 and len(g.get("images", [])) == 0, f"{out_path.name}: embedded textures!"
    assert len(g.get("skins", [])) >= 1, f"{out_path.name}: missing skin!"

    tris = 0
    has_col = False
    nodes = g.get("nodes", [])
    helper_meshes = {
        n["mesh"] for n in nodes
        if "mesh" in n and n.get("name", "").startswith(("HitZone_", "CaveProbe_"))
    }
    for mi, m in enumerate(g.get("meshes", [])):
        if mi in helper_meshes:
            continue
        for pr in m.get("primitives", []):
            attrs = pr.get("attributes", {})
            if "COLOR_0" in attrs:
                has_col = True
            tris += g["accessors"][pr["indices"]]["count"] // 3 if "indices" in pr else g["accessors"][attrs["POSITION"]]["count"] // 3
    assert has_col, f"{out_path.name}: missing COLOR_0 vertex AO!"

    anim_dur = {}
    for a in g.get("animations", []):
        mx = 0.0
        for s in a.get("samplers", []):
            acc = g["accessors"][s["input"]]
            if "max" in acc:
                mx = max(mx, float(acc["max"][0]))
        anim_dur[a.get("name", "")] = mx

    for ename, exp_dur in expected_anims:
        assert ename in anim_dur, f"{out_path.name}: missing animation '{ename}' in {list(anim_dur)}"
        if exp_dur is not None:
            assert abs(anim_dur[ename] - exp_dur) < 0.002, (
                f"{out_path.name}: clip '{ename}' duration {anim_dur[ename]:.6f}s != expected {exp_dur:.6f}s"
            )

    hz_count = sum(1 for n in nodes if n.get("name", "").startswith("HitZone_"))
    assert hz_count == expected_hitzones, f"{out_path.name}: expected {expected_hitzones} HitZones, got {hz_count}"
    if expected_probes:
        present = {n.get("name", "") for n in nodes}
        for pname in expected_probes:
            assert pname in present, f"{out_path.name}: missing {pname}"
        if "CaveProbe_ClearanceWingL" in present and "CaveProbe_ClearanceWingR" in present:
            # Verify wing probes were parented in un-rotated rest pose (symmetric X, matching Y/Z)
            def _wt_map(idx, pt=(0.0, 0.0, 0.0), pr=(0.0, 0.0, 0.0, 1.0), ps=(1.0, 1.0, 1.0), acc=None):
                if acc is None:
                    acc = {}
                nd = nodes[idx]
                t = nd.get("translation", (0.0, 0.0, 0.0))
                r = nd.get("rotation", (0.0, 0.0, 0.0, 1.0))
                s = nd.get("scale", (1.0, 1.0, 1.0))
                mat_p = Matrix.Translation(pt) @ Quaternion((pr[3], pr[0], pr[1], pr[2])).to_matrix().to_4x4() @ Matrix.Diagonal((ps[0], ps[1], ps[2], 1.0))
                mat_l = Matrix.Translation(t) @ Quaternion((r[3], r[0], r[1], r[2])).to_matrix().to_4x4() @ Matrix.Diagonal((s[0], s[1], s[2], 1.0))
                mat_w = mat_p @ mat_l
                wloc, wrot, wscl = mat_w.decompose()
                acc[nd.get("name", "")] = wloc
                for ch in nd.get("children", []):
                    _wt_map(ch, wloc, (wrot.x, wrot.y, wrot.z, wrot.w), wscl, acc)
                return acc
            wmap = {}
            for ri in g["scenes"][0]["nodes"]:
                _wt_map(ri, acc=wmap)
            wl, wr = wmap["CaveProbe_ClearanceWingL"], wmap["CaveProbe_ClearanceWingR"]
            assert abs(wl.x + wr.x) < 0.02 and abs(wl.y - wr.y) < 0.02 and abs(wl.z - wr.z) < 0.02, (
                f"{out_path.name}: asymmetric wing probes L={tuple(wl)} R={tuple(wr)}"
            )

    return tris, len(raw) // 1024


def _verify_gait_planting_in_blender(
    rig: bpy.types.Object,
    clip_name: str,
    foot_bones: list[str],
    min_lift: float = 0.09,
    min_planted: int = 16,
) -> None:
    """Assert idle/walk foot planting in Blender depsgraph matching Godot's _gait_has_planted_feet."""
    data = rig.animation_data
    saved = {t.name: t.mute for t in data.nla_tracks}
    walk_track = next(t for t in data.nla_tracks if t.name == clip_name)

    _reset_pose(rig)
    rest_z = {b: (rig.matrix_world @ rig.data.bones[b].head_local).z for b in foot_bones}

    for t in data.nla_tracks:
        t.mute = True
    saved_act = data.action
    saved_slot = data.action_slot
    act = walk_track.strips[0].action
    data.action = act
    if len(act.slots) > 0:
        data.action_slot = act.slots[0]
    f0 = int(round(walk_track.strips[0].frame_start))
    f1 = int(round(walk_track.strips[0].frame_end))
    samples = 24
    for b in foot_bones:
        planted = 0
        max_h = 0.0
        min_h = 99.0
        for i in range(samples):
            frame = f0 + int(round((f1 - f0) * (i / float(samples))))
            bpy.context.scene.frame_set(frame)
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            ev = rig.evaluated_get(dg)
            hz = (ev.matrix_world @ ev.pose.bones[b].head).z - rest_z[b]
            min_h = min(min_h, hz)
            max_h = max(max_h, hz)
            if abs(hz) <= 0.032:
                planted += 1
        assert min_h >= -0.025, f"{rig.name} {clip_name} {b}: dipped below floor min_h={min_h:.3f}"
        assert planted >= min_planted, f"{rig.name} {clip_name} {b}: planted={planted}/24 < {min_planted}"
        assert max_h >= min_lift, f"{rig.name} {clip_name} {b}: lift max_h={max_h:.3f} < {min_lift}"

    data.action = saved_act
    if saved_act is not None and saved_slot is not None:
        data.action_slot = saved_slot
    for t in data.nla_tracks:
        t.mute = saved[t.name]
    _reset_pose(rig)


def _evaluate_clip_bone(rig: bpy.types.Object, clip_name: str, frame: float, bone_name: str) -> Vector:
    data = rig.animation_data
    saved = {t.name: t.mute for t in data.nla_tracks}
    tr = next(t for t in data.nla_tracks if t.name == clip_name)
    for t in data.nla_tracks:
        t.mute = True
    saved_act = data.action
    saved_slot = data.action_slot
    act = tr.strips[0].action
    data.action = act
    if len(act.slots) > 0:
        data.action_slot = act.slots[0]
    bpy.context.scene.frame_set(int(round(frame)), subframe=frame - int(round(frame)))
    bpy.context.view_layer.update()
    ev = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
    pos = ev.matrix_world @ ev.pose.bones[bone_name].head
    data.action = saved_act
    if saved_act is not None and saved_slot is not None:
        data.action_slot = saved_slot
    for t in data.nla_tracks:
        t.mute = saved[t.name]
    _reset_pose(rig)
    return pos


# ==============================================================================
# SHARED 19-BONE GROUP A QUADRUPED RIG & GAITS (Chest + Jaw + TailTip!)
# ==============================================================================

GROUP_A_LEGS = {
    "ForeL": ("Lower_ForeL", "Foot_ForeL"),
    "ForeR": ("Lower_ForeR", "Foot_ForeR"),
    "HindL": ("Lower_HindL", "Foot_HindL"),
    "HindR": ("Lower_HindR", "Foot_HindR"),
}

GROUP_B_LEGS = {
    "ForeL": ("LowerFore.L", "FootFore.L"),
    "ForeR": ("LowerFore.R", "FootFore.R"),
    "HindL": ("LowerHind.L", "FootHind.L"),
    "HindR": ("LowerHind.R", "FootHind.R"),
}


def _quadruped_bones_19_cave(
    hip_head: tuple[float, float, float],
    hip_tail: tuple[float, float, float],
    chest_tail: tuple[float, float, float],
    neck_tail: tuple[float, float, float],
    head_tail: tuple[float, float, float],
    jaw_head: tuple[float, float, float],
    jaw_tail: tuple[float, float, float],
    tail_pts: list[tuple[float, float, float]],  # 3 pts -> Tail, TailTip
    fore_pts: list[tuple[float, float, float]],  # (+X shoulder, elbow, ankle, toe)
    hind_pts: list[tuple[float, float, float]],  # (+X hip, knee, ankle, toe)
):
    defs = [
        ("Body", None, hip_head, hip_tail),
        ("Chest", "Body", hip_tail, chest_tail),
        ("Neck", "Chest", chest_tail, neck_tail),
        ("Head", "Neck", neck_tail, head_tail),
        ("Jaw", "Head", jaw_head, jaw_tail),
        ("Tail", "Body", tail_pts[0], tail_pts[1]),
        ("TailTip", "Tail", tail_pts[1], tail_pts[2]),
    ]
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        f0, f1, f2, f3 = [(sx * p[0], p[1], p[2]) for p in fore_pts]
        defs.extend([
            (f"Upper_Fore{side}", "Chest", f0, f1),
            (f"Lower_Fore{side}", f"Upper_Fore{side}", f1, f2),
            (f"Foot_Fore{side}", f"Lower_Fore{side}", f2, f3),
        ])
        h0, h1, h2, h3 = [(sx * p[0], p[1], p[2]) for p in hind_pts]
        defs.extend([
            (f"Upper_Hind{side}", "Body", h0, h1),
            (f"Lower_Hind{side}", f"Upper_Hind{side}", h1, h2),
            (f"Foot_Hind{side}", f"Lower_Hind{side}", h2, h3),
        ])
    return defs


def _make_ik_quad_idle(
    amp_breath: float = 0.018,
    scan_yaw: float = 0.09,
    jaw_open: float = -0.05,
    tail_wag: float = 0.16,
    has_ears: bool = False,
    has_tail_tip: bool = True,
    tail_prefix: str = "Tail",
):
    def pose(rig, frame, frames, controls):
        ph = (frame / float(frames)) * math.tau
        br = math.sin(ph)
        scan = math.sin(ph * 0.5)
        body = rig.pose.bones["Body"]
        _shift_bone(rig, body, (0.012 * br, 0.0, -0.016 + 0.015 * br))
        _turn_bone(body, roll=0.016 * br, yaw=0.018 * scan)
        _turn_bone(rig.pose.bones["Chest"], pitch=0.032 * br, yaw=0.03 * scan)
        _turn_bone(rig.pose.bones["Neck"], pitch=-0.035 * br, roll=0.025 * scan, yaw=scan_yaw * 0.65 * scan)
        _turn_bone(rig.pose.bones["Head"], pitch=0.04 * br, roll=-0.02 * scan, yaw=scan_yaw * scan)
        _turn_bone(rig.pose.bones["Jaw"], pitch=jaw_open * max(0.0, br))
        _turn_bone(rig.pose.bones[tail_prefix], pitch=-0.05 * br, yaw=tail_wag * math.sin(ph + 0.8))
        if has_tail_tip:
            t2 = "Tail2" if "Tail2" in rig.pose.bones else "TailTip"
            _turn_bone(rig.pose.bones[t2], pitch=-0.04 * br, yaw=tail_wag * 1.35 * math.sin(ph + 0.2))
        if has_ears:
            _turn_bone(rig.pose.bones["Ear.L"], pitch=0.08 * max(0.0, math.sin(ph * 2.0)), yaw=0.05 * br)
            _turn_bone(rig.pose.bones["Ear.R"], pitch=0.08 * max(0.0, math.sin(ph * 2.0 + 1.1)), yaw=-0.05 * br)
        for leg in controls:
            _place_ankle(controls, leg, (0.0, 0.0, 0.0), 0.0)

    return pose


def _make_ik_quad_gait(
    stride: float,
    lift: float,
    stance: float = 0.70,
    heavy: bool = False,
    fast: bool = False,
    z_drop: float | None = None,
    has_ears: bool = False,
    has_tail_tip: bool = True,
    tail_prefix: str = "Tail",
    phases: dict[str, float] | None = None,
):
    if phases is None:
        if fast:
            phases = {"HindL": 0.0, "HindR": 0.16, "ForeL": 0.48, "ForeR": 0.64}
        else:
            phases = {"HindL": 0.0, "ForeL": 0.22, "HindR": 0.50, "ForeR": 0.72}
    drop = z_drop if z_drop is not None else ((-0.13 if fast else -0.10) if heavy else (-0.11 if fast else -0.075))

    def pose(rig, frame, frames, controls):
        cy = frame / float(frames)
        w = math.sin(cy * math.tau)
        b = math.cos(cy * 2.0 * math.tau)
        body = rig.pose.bones["Body"]
        z_bob = (0.036 if fast else 0.018) * b
        body_pitch = (0.12 * math.sin(cy * math.tau) if fast else 0.04 * b)
        chest_pitch = (-0.14 * math.sin(cy * math.tau) if fast else -0.045 * b)
        _shift_bone(rig, body, (w * (0.026 if heavy else 0.018), (0.040 if fast else 0.014) * math.cos(cy * math.tau), drop + z_bob))
        _turn_bone(body, pitch=body_pitch, roll=0.045 * w, yaw=0.055 * w)
        _turn_bone(rig.pose.bones["Chest"], pitch=chest_pitch, roll=-0.055 * w, yaw=-0.065 * w)
        _turn_bone(rig.pose.bones["Neck"], pitch=(0.02 if fast else -0.03) + 0.04 * b, yaw=-0.05 * w)
        _turn_bone(rig.pose.bones["Head"], pitch=(-0.02 if fast else 0.03) - 0.04 * b, yaw=0.04 * w)
        if fast:
            _turn_bone(rig.pose.bones["Jaw"], pitch=-0.12)
        _turn_bone(rig.pose.bones[tail_prefix], pitch=(-0.18 if fast else -0.06), yaw=(0.18 if not fast else 0.12) * math.sin(cy * math.tau - 0.7))
        if has_tail_tip:
            t2 = "Tail2" if "Tail2" in rig.pose.bones else "TailTip"
            _turn_bone(rig.pose.bones[t2], pitch=(-0.12 if fast else -0.04), yaw=0.24 * math.sin(cy * math.tau - 1.3))
        if has_ears:
            ear_p = -0.22 if fast else 0.02 * w
            _turn_bone(rig.pose.bones["Ear.L"], pitch=ear_p, yaw=0.06 * w)
            _turn_bone(rig.pose.bones["Ear.R"], pitch=ear_p, yaw=-0.06 * w)

        for leg, off in phases.items():
            ph = (cy + off) % 1.0
            if ph < stance:
                y_pos = stride * (0.5 - ph / stance)
                _place_ankle(controls, leg, (0.0, y_pos, 0.0), 0.0)
            else:
                sw = (ph - stance) / (1.0 - stance)
                adv = _sm(sw)
                air = math.sin(math.pi * sw)
                _place_ankle(controls, leg, (0.0, stride * (adv - 0.5), lift * air), -0.30 * air)

    return pose


def _make_ik_quad_hit(scale: float = 1.0, heavy: bool = False, has_ears: bool = False, has_tail_tip: bool = True):
    def pose(rig, frame, frames, controls):
        t = frame / float(frames)
        e = _c1_impulse(t, 0.24) * (0.80 if heavy else 1.0)
        body = rig.pose.bones["Body"]
        _shift_bone(rig, body, (-0.055 * scale * e, -0.105 * scale * e, -0.052 * scale * e))
        _turn_bone(body, pitch=-0.08 * e, roll=0.07 * e, yaw=0.09 * e)
        _turn_bone(rig.pose.bones["Chest"], pitch=-0.10 * e, roll=0.05 * e, yaw=-0.08 * e)
        _turn_bone(rig.pose.bones["Neck"], pitch=-0.16 * e, yaw=0.14 * e)
        _turn_bone(rig.pose.bones["Head"], pitch=-0.20 * e, roll=-0.08 * e, yaw=0.18 * e)
        _turn_bone(rig.pose.bones["Jaw"], pitch=-0.28 * e)
        _turn_bone(rig.pose.bones["Tail"], pitch=0.18 * e, yaw=-0.18 * e)
        if has_tail_tip:
            t2 = "Tail2" if "Tail2" in rig.pose.bones else "TailTip"
            _turn_bone(rig.pose.bones[t2], pitch=0.12 * e, yaw=-0.22 * e)
        if has_ears:
            _turn_bone(rig.pose.bones["Ear.L"], pitch=-0.34 * e, yaw=0.08 * e)
            _turn_bone(rig.pose.bones["Ear.R"], pitch=-0.34 * e, yaw=-0.08 * e)
        for leg in controls:
            _place_ankle(controls, leg, (0.0, 0.0, 0.0), 0.0)

    return pose


def _make_ik_quad_death(
    drop_z: float,
    side_shift_x: float = -0.28,
    back_shift_y: float = -0.06,
    upper_leg_z: float = 0.42,
    lower_leg_z: float = 0.12,
    has_ears: bool = False,
    has_tail_tip: bool = True,
):
    """Two-stage buckle then roll onto left flank (-Y roll in XYZ) with upper legs draped down cleanly."""
    def pose(rig, frame, frames, controls):
        t = frame / float(frames)
        sag = _sm(min(1.0, t / 0.36))
        fall = _sm(max(0.0, (t - 0.18) / 0.68))
        settle = math.sin(math.pi * _sm(max(0.0, (t - 0.80) / 0.20))) * 0.03

        body = rig.pose.bones["Body"]
        disp = Vector((side_shift_x * fall, back_shift_y * sag, -drop_z * 0.22 * sag - drop_z * 0.78 * fall))
        roll_rad = -1.46 * fall - settle
        tilt = Quaternion((0.0, 1.0, 0.0), roll_rad)
        pivot = rig.matrix_world @ body.bone.head_local

        _shift_bone(rig, body, (disp.x, disp.y, disp.z))
        _turn_bone(body, pitch=0.14 * sag * (1.0 - 0.5 * fall), roll=roll_rad, yaw=0.05 * fall)
        _turn_bone(rig.pose.bones["Chest"], pitch=0.12 * sag * (1.0 - 0.5 * fall), roll=0.08 * fall, yaw=-0.06 * fall)
        _turn_bone(rig.pose.bones["Neck"], pitch=0.22 * fall, roll=0.14 * fall, yaw=-0.10 * fall)
        _turn_bone(rig.pose.bones["Head"], pitch=0.18 * fall, roll=0.18 * fall, yaw=-0.12 * fall)
        _turn_bone(rig.pose.bones["Jaw"], pitch=-0.22 * fall)
        _turn_bone(rig.pose.bones["Tail"], pitch=0.12 * fall, roll=0.18 * fall, yaw=0.20 * fall)
        if has_tail_tip:
            t2 = "Tail2" if "Tail2" in rig.pose.bones else "TailTip"
            _turn_bone(rig.pose.bones[t2], pitch=0.08 * fall, roll=0.14 * fall, yaw=0.24 * fall)
        if has_ears:
            _turn_bone(rig.pose.bones["Ear.L"], pitch=-0.28 * fall, roll=0.15 * fall)
            _turn_bone(rig.pose.bones["Ear.R"], pitch=-0.28 * fall, roll=-0.15 * fall)

        for leg, (_, rest, _, _, _, _) in controls.items():
            anchored = rest.translation.copy()
            rotated = pivot + disp + tilt @ (anchored - pivot) * (1.0 - 0.22 * fall)
            # Lower (.L) rests flat on floor; upper (.R) droops under gravity below upper_leg_z toward floor
            target_z = lower_leg_z if leg.endswith("L") else upper_leg_z
            rotated.z = anchored.z + (target_z - anchored.z) * fall - 0.05 * sag * (1.0 - fall)
            if leg.endswith("R"):
                # Tuck slightly closer to torso horizontally so legs lie naturally rather than jutting straight up
                rotated.x = anchored.x + (pivot.x + disp.x - anchored.x) * 0.25 * fall
            rotated.z = max(0.08, rotated.z)
            foot_rot = tilt @ Quaternion((1.0, 0.0, 0.0), (0.45 if "Fore" in leg else -0.35) * fall)
            _place_ankle(controls, leg, rotated - anchored, foot_rot)

    return pose


# ==============================================================================
# 1. HOLLOW_JAW_BROWN_BEAR.GLB (24 fps Shrine Guardian Boss)
# ==============================================================================

def build_hollow_jaw_brown_bear(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.24
    palette = {
        "coat": (0.34, 0.22, 0.15),
        "back": (0.19, 0.12, 0.085),
        "belly": (0.48, 0.34, 0.23),
        "accent": (0.68, 0.52, 0.36),
        "dark": (0.11, 0.085, 0.075),
        "bone": (0.91, 0.86, 0.74),
        "nose": (0.06, 0.05, 0.05),
        "inner_ear": (0.44, 0.27, 0.22),
        "brow": (0.22, 0.14, 0.10),
        "eye": (0.95, 0.58, 0.08),
    }
    mats = _build_cave_materials(palette)

    def _s(p):
        return (p[0] * sc, p[1] * sc, p[2] * sc)

    # Exact Shrine Guardian anchor positions (world meters, +Y forward, Z=0 floor)
    # Foot_Fore/Hind heads sit at Z=0.22m (matching rest ankle height <= 0.32m)
    bone_defs = [
        ("Body", None, (0.0, -0.72 * sc, 1.05 * sc), (0.0, 0.0, 1.08 * sc)),
        ("Chest", "Body", (0.0, 0.0, 1.08 * sc), (0.0, 0.54 * sc, 1.18 * sc)),
        ("Neck", "Chest", (0.0, 0.54 * sc, 1.18 * sc), (0.0, 0.86 * sc, 1.29 * sc)),
        ("Head", "Neck", (0.0, 0.86 * sc, 1.29 * sc), (0.0, 1.26 * sc, 1.21 * sc)),
        ("Jaw", "Head", (0.0, 0.91 * sc, 1.13 * sc), (0.0, 1.22 * sc, 1.07 * sc)),
        ("Ear.L", "Head", (0.21 * sc, 0.84 * sc, 1.42 * sc), (0.31 * sc, 0.80 * sc, 1.56 * sc)),
        ("Ear.R", "Head", (-0.21 * sc, 0.84 * sc, 1.42 * sc), (-0.31 * sc, 0.80 * sc, 1.56 * sc)),
        ("Tail", "Body", (0.0, -0.96 * sc, 1.09 * sc), (0.0, -1.16 * sc, 1.00 * sc)),
        ("Tail2", "Tail", (0.0, -1.16 * sc, 1.00 * sc), (0.0, -1.26 * sc, 0.90 * sc)),
    ]
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        bone_defs.extend([
            (f"Upper_Fore{side}", "Chest", (sx * 0.35 * sc, 0.48 * sc, 1.06 * sc), (sx * 0.36 * sc, 0.41 * sc, 0.58 * sc)),
            (f"Lower_Fore{side}", f"Upper_Fore{side}", (sx * 0.36 * sc, 0.41 * sc, 0.58 * sc), (sx * 0.35 * sc, 0.47 * sc, 0.22)),
            (f"Foot_Fore{side}", f"Lower_Fore{side}", (sx * 0.35 * sc, 0.47 * sc, 0.22), (sx * 0.35 * sc, 0.62 * sc, 0.03)),
            (f"Upper_Hind{side}", "Body", (sx * 0.30 * sc, -0.72 * sc, 1.01 * sc), (sx * 0.31 * sc, -0.58 * sc, 0.58 * sc)),
            (f"Lower_Hind{side}", f"Upper_Hind{side}", (sx * 0.31 * sc, -0.58 * sc, 0.58 * sc), (sx * 0.30 * sc, -0.76 * sc, 0.22)),
            (f"Foot_Hind{side}", f"Lower_Hind{side}", (sx * 0.30 * sc, -0.76 * sc, 0.22), (sx * 0.30 * sc, -0.60 * sc, 0.03)),
        ])

    rig = fv2.build_quadruped_rig("HollowJawBrownBear", bone_defs)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -1.00 * sc, 1.04 * sc, 0.25 * sc, 0.27 * sc),
        (0.0, -0.70 * sc, 1.08 * sc, 0.42 * sc, 0.46 * sc),
        (0.0, -0.24 * sc, 1.09 * sc, 0.48 * sc, 0.52 * sc),
        (0.0, 0.22 * sc, 1.15 * sc, 0.52 * sc, 0.58 * sc),
        (0.0, 0.56 * sc, 1.26 * sc, 0.50 * sc, 0.57 * sc),
        (0.0, 0.80 * sc, 1.29 * sc, 0.34 * sc, 0.38 * sc),
        (0.0, 0.98 * sc, 1.28 * sc, 0.29 * sc, 0.30 * sc),
        (0.0, 1.16 * sc, 1.22 * sc, 0.18 * sc, 0.17 * sc),
        (0.0, 1.32 * sc, 1.18 * sc, 0.125 * sc, 0.115 * sc),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.72, "Chest": 0.28},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.075, belly_drop=0.095, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    # Pale snout blaze, wet obsidian nose, articulated roaring jaw, broad shaggy chest beard
    fm.sculpt_tube([(0.0, 1.14 * sc, 1.22 * sc, 0.17 * sc, 0.12 * sc), (0.0, 1.32 * sc, 1.18 * sc, 0.12 * sc, 0.10 * sc)], "accent", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 1.31 * sc, 1.21 * sc, 0.09 * sc, 0.08 * sc), (0.0, 1.40 * sc, 1.18 * sc, 0.068 * sc, 0.058 * sc)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 0.92 * sc, 1.12 * sc, 0.18 * sc, 0.09 * sc), (0.0, 1.26 * sc, 1.08 * sc, 0.10 * sc, 0.06 * sc)], "accent", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)
    fm.sculpt_fur_tuft((0.0, 0.64 * sc, 0.94 * sc), (0.0, 0.56 * sc, 0.62 * sc), 0.28, "accent", {"Chest": 0.8, "Neck": 0.2}, thick=0.095)
    fm.sculpt_fur_tuft((0.0, 0.52 * sc, 1.72 * sc), (0.0, 0.34 * sc, 1.88 * sc), 0.18, "back", {"Chest": 0.85, "Neck": 0.15}, thick=0.08)

    # Stubby bear tail
    fm.sculpt_tube([(0.0, -0.96 * sc, 1.09 * sc, 0.10, 0.10), (0.0, -1.16 * sc, 1.00 * sc, 0.08, 0.08), (0.0, -1.26 * sc, 0.90 * sc, 0.04, 0.04)], "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6)

    # Shaggy shoulder/cheek mane blades + pale battle scars
    for sx_s in (-1.0, 1.0):
        for dy, dz in [(0.36, 1.22), (0.24, 1.16), (0.12, 1.10)]:
            fm.sculpt_tube(
                [
                    (sx_s * 0.42 * sc, (dy + 0.09) * sc, (dz + 0.05) * sc, 0.032, 0.018),
                    (sx_s * 0.48 * sc, dy * sc, dz * sc, 0.036, 0.022),
                    (sx_s * 0.44 * sc, (dy - 0.10) * sc, (dz - 0.05) * sc, 0.028, 0.016),
                ],
                "accent", [{"Chest": 1.0}] * 3, segs=6,
            )

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Upper + lower canines
        fm.sculpt_curved_horn([(sx * 0.082 * sc, 1.22 * sc, 1.14 * sc), (sx * 0.080 * sc, 1.23 * sc, 1.04 * sc)], [0.024, 0.005], "bone", "Head", segs=5)
        fm.sculpt_curved_horn([(sx * 0.072 * sc, 1.18 * sc, 1.08 * sc), (sx * 0.070 * sc, 1.19 * sc, 1.15 * sc)], [0.018, 0.004], "bone", "Jaw", segs=5)
        fm.sculpt_ear((sx * 0.21 * sc, 0.84 * sc, 1.41 * sc), (sx * 0.32 * sc, 0.80 * sc, 1.56 * sc), 0.11, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.04)
        fm.sculpt_eye((sx * 0.195 * sc, 1.08 * sc, 1.30 * sc), 0.048, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_fur_tuft((sx * 0.25 * sc, 0.74 * sc, 1.20 * sc), (sx * 0.42 * sc, 0.50 * sc, 0.94 * sc), 0.16, "back", {"Neck": 0.5, "Chest": 0.5}, thick=0.07)

        fm.sculpt_limb(
            (sx * 0.35 * sc, 0.48 * sc, 1.06 * sc), (sx * 0.36 * sc, 0.41 * sc, 0.58 * sc),
            (sx * 0.35 * sc, 0.47 * sc, 0.22), (sx * 0.35 * sc, 0.58 * sc, 0.04),
            (0.24 * sc, 0.175 * sc, 0.15 * sc, 0.175 * sc), "coat", "back", "dark",
            f"Upper_Fore{side}", f"Lower_Fore{side}", f"Foot_Fore{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.30 * sc, -0.72 * sc, 1.01 * sc), (sx * 0.31 * sc, -0.58 * sc, 0.58 * sc),
            (sx * 0.30 * sc, -0.76 * sc, 0.22), (sx * 0.30 * sc, -0.64 * sc, 0.04),
            (0.26 * sc, 0.175 * sc, 0.15 * sc, 0.175 * sc), "coat", "back", "dark",
            f"Upper_Hind{side}", f"Lower_Hind{side}", f"Foot_Hind{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("HollowJawBrownBearMesh", rig, max_ao_dist=0.98, ground_ao_height=0.40)

    # Swipe animation (36 intervals @ 24 fps -> 37/24 = 1.541667s exact!)
    # Hybrid rig: IK locks both hind feet flat on the floor while ForeL/ForeR use natural articulated FK.
    HIND_ONLY_LEGS = {
        "HindL": ("Lower_HindL", "Foot_HindL"),
        "HindR": ("Lower_HindR", "Foot_HindR"),
    }
    swipe_keys = (
        # f, body_d(x,y,z),   body(p,r,y),       chest(p,r,y),      neck_p, head(p,y),    jaw,   uL(p,r,y),         lL_p,  uR(p,r,y),         lR_p,  fR_p
        (0,  (0.0, 0.0, 0.0),    (0.0, 0.0, 0.0),    (0.0, 0.0, 0.0),    0.0,   (0.0, 0.0),    0.0,   (0.0, 0.0, 0.0),    0.0,   (0.0, 0.0, 0.0),    0.0,   0.0),
        (5,  (-0.02, -0.05, -0.04), (0.15, 0.03, 0.10), (0.06, 0.03, 0.08), -0.10, (-0.03, -0.08), -0.28, (0.24, 0.04, -0.06), -0.34, (0.46, -0.10, 0.12), -0.36, -0.10),
        (12, (-0.04, -0.09, -0.09), (0.36, 0.06, 0.20), (0.15, 0.05, 0.16), -0.22, (-0.08, -0.16), -0.54, (0.52, 0.08, -0.12), -0.74, (1.08, -0.18, 0.26), -0.72, -0.22),
        (15, (-0.05, -0.10, -0.10), (0.38, 0.06, 0.22), (0.16, 0.06, 0.18), -0.24, (-0.08, -0.18), -0.58, (0.56, 0.08, -0.14), -0.78, (1.14, -0.20, 0.28), -0.74, -0.24),
        (18, (0.01, 0.08, -0.06),   (0.10, 0.00, 0.00), (0.04, 0.00, 0.02), -0.06, (0.00, 0.02),  -0.44, (0.34, 0.04, -0.08), -0.54, (1.16, -0.06, 0.08), -0.34, -0.04),
        (20, (0.04, 0.22, -0.10),   (-0.04, -0.08, -0.20), (-0.04, -0.06, -0.24), 0.05, (0.04, 0.20), -0.20, (0.06, 0.00, 0.00), -0.18, (1.08, 0.10, -0.44), -0.16, 0.10),
        (22, (0.03, 0.20, -0.10),   (-0.05, -0.09, -0.24), (-0.04, -0.06, -0.26), 0.04, (0.03, 0.22), -0.14, (0.02, 0.00, 0.00), -0.06, (0.76, 0.08, -0.54), -0.36, 0.04),
        (28, (0.01, 0.08, -0.04),   (-0.02, -0.04, -0.10), (-0.01, -0.02, -0.10), 0.02, (0.01, 0.08), -0.06, (0.04, 0.00, 0.00), -0.08, (0.32, 0.04, -0.24), -0.24, 0.00),
        (36, (0.0, 0.0, 0.0),       (0.0, 0.0, 0.0),    (0.0, 0.0, 0.0),    0.0,   (0.0, 0.0),    0.0,   (0.0, 0.0, 0.0),    0.0,   (0.0, 0.0, 0.0),    0.0,   0.0),
    )

    def _bear_swipe(rig_o, frame, frames, controls):
        body_d, bp, cp, neck_p, hp, jaw, uL, lLp, uR, lRp, fRp = _interp_keys(swipe_keys, frame)
        rear = max(0.0, bp.x / 0.38)
        body = rig_o.pose.bones["Body"]
        _shift_bone(rig_o, body, (body_d.x, body_d.y, body_d.z))
        _turn_bone(body, pitch=bp.x, roll=bp.y, yaw=bp.z)
        _turn_bone(rig_o.pose.bones["Chest"], pitch=cp.x, roll=cp.y, yaw=cp.z)
        _turn_bone(rig_o.pose.bones["Neck"], pitch=neck_p, yaw=hp.y * 0.7)
        _turn_bone(rig_o.pose.bones["Head"], pitch=hp.x, yaw=hp.y)
        _turn_bone(rig_o.pose.bones["Jaw"], pitch=jaw)
        _turn_bone(rig_o.pose.bones["Ear.L"], pitch=-0.28 * rear)
        _turn_bone(rig_o.pose.bones["Ear.R"], pitch=-0.28 * rear)
        _turn_bone(rig_o.pose.bones["Tail"], pitch=-0.18 * rear, yaw=-bp.z * 0.7)
        _turn_bone(rig_o.pose.bones["Upper_ForeL"], pitch=uL.x, roll=uL.y, yaw=uL.z)
        _turn_bone(rig_o.pose.bones["Lower_ForeL"], pitch=lLp)
        _turn_bone(rig_o.pose.bones["Foot_ForeL"], pitch=lLp * 0.25)
        _turn_bone(rig_o.pose.bones["Upper_ForeR"], pitch=uR.x, roll=uR.y, yaw=uR.z)
        _turn_bone(rig_o.pose.bones["Lower_ForeR"], pitch=lRp)
        _turn_bone(rig_o.pose.bones["Foot_ForeR"], pitch=fRp)
        for leg in controls:
            _place_ankle(controls, leg, (0.0, 0.0, 0.0), 0.0)

    _bake_clip(rig, "Idle", 48, _make_ik_quad_idle(amp_breath=0.02, scan_yaw=0.08, jaw_open=-0.06, tail_wag=0.08, has_ears=True), fps=24, loop=True, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "GroundedWalk", 24, _make_ik_quad_gait(stride=1.08, lift=0.22, stance=0.68, heavy=True, z_drop=-0.14, has_ears=True), fps=24, loop=True, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "Swipe", 36, _bear_swipe, fps=24, loop=False, leg_bones=HIND_ONLY_LEGS)
    _bake_clip(rig, "Hit", 10, _make_ik_quad_hit(scale=1.22, heavy=True, has_ears=True), fps=24, loop=False, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "Death", 20, _make_ik_quad_death(drop_z=0.78 * sc, side_shift_x=-0.34, upper_leg_z=0.52, lower_leg_z=0.13, has_ears=True), fps=24, loop=False, leg_bones=GROUP_A_LEGS)

    _verify_gait_planting_in_blender(rig, "GroundedWalk", ["Foot_ForeL", "Foot_ForeR", "Foot_HindL", "Foot_HindR"], min_lift=0.12, min_planted=15)
    idle_head = _evaluate_clip_bone(rig, "Idle", 1.0, "Head")
    wind_head = _evaluate_clip_bone(rig, "Swipe", 16.0, "Head")
    idle_paw = _evaluate_clip_bone(rig, "Idle", 1.0, "Foot_ForeR") + Vector((0.0, 0.26, -0.13))
    wind_paw = _evaluate_clip_bone(rig, "Swipe", 16.0, "Foot_ForeR") + Vector((0.0, 0.26, -0.13))
    cont_paw = _evaluate_clip_bone(rig, "Swipe", 20.5, "Foot_ForeR") + Vector((0.0, 0.26, -0.13))
    rec_paw = _evaluate_clip_bone(rig, "Swipe", 29.0, "Foot_ForeR") + Vector((0.0, 0.26, -0.13))
    end_paw = _evaluate_clip_bone(rig, "Swipe", 37.0, "Foot_ForeR") + Vector((0.0, 0.26, -0.13))
    for f_chk in range(1, 38, 3):
        for hb in ("Foot_HindL", "Foot_HindR"):
            hp_pos = _evaluate_clip_bone(rig, "Swipe", float(f_chk), hb)
            assert 0.16 <= hp_pos.z <= 0.30, f"Bear Swipe {hb} frame {f_chk} lifted z={hp_pos.z:.3f}"
    print(
        f"  Bear Swipe metrics: rear={wind_head.z - idle_head.z:.3f} paw_raise={wind_paw.z - idle_paw.z:.3f} "
        f"contact=({cont_paw.x:.3f}, {cont_paw.y:.3f}, {cont_paw.z:.3f}) end_err={(end_paw - idle_paw).length:.3f}"
    )
    assert wind_head.z - idle_head.z >= 0.20, f"Bear Swipe rear too low: {wind_head.z - idle_head.z:.3f}"
    assert wind_paw.z - idle_paw.z >= 0.60, f"Bear Swipe paw raise too low: {wind_paw.z - idle_paw.z:.3f}"
    assert cont_paw.y >= 1.25 and 0.40 <= cont_paw.z <= 1.45, f"Bear Swipe contact off target: {cont_paw}"
    assert rec_paw.z < cont_paw.z and (rec_paw - idle_paw).length < (cont_paw - idle_paw).length, "Bear Swipe recovery failed"
    assert (end_paw - idle_paw).length <= 0.05, f"Bear Swipe did not settle: {(end_paw - idle_paw).length:.3f}"
    fv2.verify_death_grounding(rig, mesh_obj, "hollow_jaw_brown_bear", max_foot_z=0.65)

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", (0.0, -0.05 * sc, 1.12 * sc), (0.58 * sc, 1.06 * sc, 0.58 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.08 * sc, 1.24 * sc), (0.34 * sc, 0.42 * sc, 0.34 * sc)),
        ("HitZone_Legs_ForeL", "Lower_ForeL", (0.36 * sc, 0.44 * sc, 0.40), (0.20, 0.22, 0.46)),
        ("HitZone_Legs_ForeR", "Lower_ForeR", (-0.36 * sc, 0.44 * sc, 0.40), (0.20, 0.22, 0.46)),
        ("HitZone_Legs_HindL", "Lower_HindL", (0.31 * sc, -0.68 * sc, 0.40), (0.20, 0.24, 0.46)),
        ("HitZone_Legs_HindR", "Lower_HindR", (-0.31 * sc, -0.68 * sc, 0.40), (0.20, 0.24, 0.46)),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)

    return _export_cave_glb(
        out_path, rig,
        [("Idle", 49 / 24.0), ("GroundedWalk", 25 / 24.0), ("Swipe", 37 / 24.0), ("Hit", 11 / 24.0), ("Death", 21 / 24.0)],
        expected_hitzones=6,
    )


# ==============================================================================
# 2. HOLLOW_JAW_CAVE_LION.GLB (24 fps, 19 joints + 6 HitZones + 1 Probe = 26)
# ==============================================================================

def _build_cave_lion_geometry(rig_name: str, sc: float, palette: dict, is_alpha: bool = False):
    fv2.reset_scene()
    mats = _build_cave_materials(palette)

    def _s(p):
        return (p[0] * sc, p[1] * sc, p[2] * sc)

    if is_alpha:
        bone_defs = wv2._quadruped_bones_21(
            hip_z=1.02 * sc, chest_z=1.10 * sc,
            neck_base=_s((0.0, 0.54, 1.12)), head_base=_s((0.0, 0.88, 1.24)), muzzle=_s((0.0, 1.28, 1.18)),
            jaw_head=_s((0.0, 0.92, 1.09)), jaw_tail=_s((0.0, 1.24, 1.04)),
            ear_base=_s((0.16, 0.86, 1.34)), ear_tip=_s((0.25, 0.82, 1.48)),
            tail_pts=[_s((0.0, -0.78, 1.04)), _s((0.0, -1.22, 0.88)), _s((0.0, -1.64, 0.72))],
            fore_pts=[_s((0.29, 0.50, 1.04)), _s((0.31, 0.44, 0.58)), _s((0.30, 0.50, 0.18)), _s((0.31, 0.60, 0.0))],
            hind_pts=[_s((0.27, -0.68, 1.00)), _s((0.29, -0.50, 0.56)), _s((0.29, -0.78, 0.20)), _s((0.29, -0.66, 0.0))],
        )
    else:
        bone_defs = _quadruped_bones_19_cave(
            hip_head=_s((0.0, -0.62, 1.02)), hip_tail=_s((0.0, 0.02, 1.04)),
            chest_tail=_s((0.0, 0.54, 1.10)), neck_tail=_s((0.0, 0.88, 1.24)), head_tail=_s((0.0, 1.28, 1.18)),
            jaw_head=_s((0.0, 0.92, 1.09)), jaw_tail=_s((0.0, 1.24, 1.04)),
            tail_pts=[_s((0.0, -0.78, 1.04)), _s((0.0, -1.22, 0.88)), _s((0.0, -1.64, 0.72))],
            fore_pts=[(0.29 * sc, 0.50 * sc, 1.04 * sc), (0.31 * sc, 0.44 * sc, 0.58 * sc), (0.30 * sc, 0.50 * sc, 0.20), (0.31 * sc, 0.62 * sc, 0.03)],
            hind_pts=[(0.27 * sc, -0.68 * sc, 1.00 * sc), (0.29 * sc, -0.50 * sc, 0.56 * sc), (0.29 * sc, -0.78 * sc, 0.20), (0.29 * sc, -0.66 * sc, 0.03)],
        )

    rig = fv2.build_quadruped_rig(rig_name, bone_defs)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -0.82 * sc, 1.02 * sc, 0.16 * sc, 0.19 * sc),
        (0.0, -0.56 * sc, 1.02 * sc, 0.28 * sc, 0.31 * sc),
        (0.0, -0.18 * sc, 1.02 * sc, 0.27 * sc, 0.31 * sc),
        (0.0, 0.22 * sc, 1.07 * sc, 0.33 * sc, 0.38 * sc),
        (0.0, 0.54 * sc, 1.13 * sc, 0.35 * sc, 0.40 * sc),
        (0.0, 0.78 * sc, 1.20 * sc, 0.27 * sc, 0.30 * sc),
        (0.0, 0.96 * sc, 1.24 * sc, 0.25 * sc, 0.25 * sc),
        (0.0, 1.14 * sc, 1.20 * sc, 0.165 * sc, 0.155 * sc),
        (0.0, 1.32 * sc, 1.16 * sc, 0.115 * sc, 0.105 * sc),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.72, "Chest": 0.28},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.045, belly_drop=0.05, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    # Muzzle, wet nose, lower jaw, heavy cave-lion scruff mane & chest ruff, long tufted tail
    fm.sculpt_tube([(0.0, 1.26 * sc, 1.19 * sc, 0.08 * sc, 0.068 * sc), (0.0, 1.36 * sc, 1.17 * sc, 0.056 * sc, 0.048 * sc)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 0.92 * sc, 1.09 * sc, 0.15 * sc, 0.075 * sc), (0.0, 1.24 * sc, 1.05 * sc, 0.088 * sc, 0.05 * sc)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)
    fm.sculpt_fur_tuft((0.0, 0.78 * sc, 1.04 * sc), (0.0, 0.70 * sc, 0.70 * sc), 0.24, "accent", {"Neck": 0.45, "Chest": 0.55}, thick=0.09)
    fm.sculpt_fur_tuft((0.0, 0.76 * sc, 1.44 * sc), (0.0, 0.54 * sc, 1.56 * sc), 0.24, "accent", {"Neck": 0.65, "Chest": 0.35}, thick=0.08)

    t2_name = "Tail2" if is_alpha else "TailTip"
    fm.sculpt_tube(
        [(0.0, -0.78 * sc, 1.04 * sc, 0.068, 0.068), (0.0, -1.22 * sc, 0.88 * sc, 0.052, 0.052), (0.0, -1.64 * sc, 0.72 * sc, 0.042, 0.042)],
        "coat", [{"Tail": 1.0}, {"Tail": 0.5, t2_name: 0.5}, {t2_name: 1.0}], segs=6, mat_top="back",
    )
    fm.sculpt_fur_tuft((0.0, -1.60 * sc, 0.72 * sc), (0.0, -1.86 * sc, 0.64 * sc), 0.075, "dark", {t2_name: 1.0}, thick=0.05)

    # Flank scars baked cleanly into the skinned mesh
    for sx_s in (-1.0, 1.0):
        for dy, dz in [(0.34, 1.12), (0.24, 1.06), (-0.42, 1.04)]:
            fm.sculpt_tube(
                [
                    (sx_s * 0.28 * sc, (dy + 0.07) * sc, (dz + 0.04) * sc, 0.022, 0.012),
                    (sx_s * 0.32 * sc, dy * sc, dz * sc, 0.025, 0.014),
                    (sx_s * 0.29 * sc, (dy - 0.08) * sc, (dz - 0.04) * sc, 0.020, 0.011),
                ],
                "belly", [{"Chest" if dy > 0 else "Body": 1.0}] * 3, segs=5,
            )

    ear_b_l, ear_b_r = ("Ear.L", "Ear.R") if is_alpha else ("Head", "Head")
    u_pref, l_pref, f_pref = ("Fore", "LowerFore", "FootFore") if is_alpha else ("Upper_Fore", "Lower_Fore", "Foot_Fore")
    hu_pref, hl_pref, hf_pref = ("Hind", "LowerHind", "FootHind") if is_alpha else ("Upper_Hind", "Lower_Hind", "Foot_Hind")

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Sculpted fangs, ear, eye, cheek/neck mane blades
        fm.sculpt_curved_horn([(sx * 0.082 * sc, 1.24 * sc, 1.13 * sc), (sx * 0.080 * sc, 1.25 * sc, 1.03 * sc)], [0.022, 0.004], "bone", "Head", segs=5)
        fm.sculpt_curved_horn([(sx * 0.072 * sc, 1.21 * sc, 1.08 * sc), (sx * 0.070 * sc, 1.22 * sc, 1.14 * sc)], [0.017, 0.004], "bone", "Jaw", segs=5)
        fm.sculpt_ear((sx * 0.16 * sc, 0.86 * sc, 1.34 * sc), (sx * 0.25 * sc, 0.82 * sc, 1.48 * sc), 0.085, "back", "inner_ear", ear_b_l if sx > 0 else ear_b_r, fwd_bias=0.04)
        fm.sculpt_eye((sx * 0.165 * sc, 1.08 * sc, 1.26 * sc), 0.044, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_fur_tuft((sx * 0.18 * sc, 0.84 * sc, 1.20 * sc), (sx * 0.34 * sc, 0.62 * sc, 0.98 * sc), 0.14, "accent", {"Neck": 0.6, "Head": 0.4}, thick=0.06)
        fm.sculpt_fur_tuft((sx * 0.22 * sc, 0.68 * sc, 1.24 * sc), (sx * 0.36 * sc, 0.46 * sc, 1.06 * sc), 0.13, "back", {"Neck": 0.4, "Chest": 0.6}, thick=0.05)

        b_ul = f"{u_pref}.{side}" if is_alpha else f"{u_pref}{side}"
        b_ll = f"{l_pref}.{side}" if is_alpha else f"{l_pref}{side}"
        b_fl = f"{f_pref}.{side}" if is_alpha else f"{f_pref}{side}"
        b_hu = f"{hu_pref}.{side}" if is_alpha else f"{hu_pref}{side}"
        b_hl = f"{hl_pref}.{side}" if is_alpha else f"{hl_pref}{side}"
        b_hf = f"{hf_pref}.{side}" if is_alpha else f"{hf_pref}{side}"

        fm.sculpt_limb(
            (sx * 0.29 * sc, 0.50 * sc, 1.04 * sc), (sx * 0.31 * sc, 0.44 * sc, 0.58 * sc),
            (sx * 0.30 * sc, 0.50 * sc, 0.20 if not is_alpha else 0.18 * sc), (sx * 0.31 * sc, 0.60 * sc, 0.04),
            (0.16 * sc, 0.11 * sc, 0.082 * sc, 0.095 * sc), "coat", "back", "dark",
            b_ul, b_ll, b_fl, b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.27 * sc, -0.68 * sc, 1.00 * sc), (sx * 0.29 * sc, -0.50 * sc, 0.56 * sc),
            (sx * 0.29 * sc, -0.78 * sc, 0.20 if not is_alpha else 0.20 * sc), (sx * 0.29 * sc, -0.66 * sc, 0.04),
            (0.17 * sc, 0.108 * sc, 0.078 * sc, 0.088 * sc), "coat", "back", "dark",
            b_hu, b_hl, b_hf, b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.85, ground_ao_height=0.34)
    return rig, mesh_obj


def build_hollow_jaw_cave_lion(out_path: Path) -> tuple[int, int]:
    sc = 1.14
    palette = {
        "coat": (0.62, 0.43, 0.23),
        "back": (0.35, 0.22, 0.11),
        "belly": (0.84, 0.74, 0.55),
        "accent": (0.44, 0.29, 0.15),
        "dark": (0.10, 0.08, 0.07),
        "bone": (0.94, 0.90, 0.78),
        "nose": (0.12, 0.08, 0.08),
        "inner_ear": (0.50, 0.32, 0.26),
        "brow": (0.26, 0.16, 0.08),
        "eye": (0.96, 0.60, 0.09),
    }
    rig, mesh_obj = _build_cave_lion_geometry("HollowJawCaveLion", sc, palette, is_alpha=False)

    # Pounce (37 frames @ 24 fps -> 1.5833s; LION = {windup: 14, begin: 18, end: 22})
    pounce_keys = (
        (0,  (0.0, 0.0, 0.0),    (0.0, 0.0, 0.0),      0.0,  0.0,   0.0,   0.0,  0.0),
        (8,  (0.03, -0.18, -0.18), (-0.04, -0.16, 0.14), -0.10, 0.0,   0.0,  -0.12, -0.35),
        (14, (0.06, -0.24, -0.22), (-0.06, -0.18, 0.32), -0.14, -0.05, -0.08, -0.18, -0.58),
        (18, (0.04, 0.34, -0.14),  (0.10, 0.64, 0.66),  0.12,  0.02,  0.04,  0.14, -0.40),
        (20, (-0.01, 0.60, -0.16), (0.24, 0.96, 0.74),  0.08,  0.08,  0.12,  0.12, -0.12),
        (22, (-0.04, 0.54, -0.18), (0.42, 0.88, 0.50),  -0.08, 0.10,  0.14,  0.02, -0.04),
        (30, (-0.02, 0.16, -0.14), (0.08, 0.22, 0.08),  -0.10, 0.03,  0.04,  0.02, 0.0),
        (37, (0.0, 0.0, 0.0),    (0.0, 0.0, 0.0),      0.0,  0.0,   0.0,   0.0,  0.0),
    )

    def _lion_pounce(rig_o, frame, frames, controls):
        body_d, paw, p, r, y, hp, jaw = _interp_keys(pounce_keys, frame)
        body = rig_o.pose.bones["Body"]
        _shift_bone(rig_o, body, (body_d.x, body_d.y, body_d.z))
        _turn_bone(body, pitch=p, roll=r - 0.18 * paw.x, yaw=y + 0.22 * paw.x)
        _turn_bone(rig_o.pose.bones["Chest"], pitch=-p * 0.6, roll=-0.12 * paw.x, yaw=0.16 * paw.x)
        _turn_bone(rig_o.pose.bones["Neck"], pitch=hp * 0.5, yaw=-y * 0.4)
        _turn_bone(rig_o.pose.bones["Head"], pitch=hp, yaw=-y * 0.4)
        _turn_bone(rig_o.pose.bones["Jaw"], pitch=jaw)
        _turn_bone(rig_o.pose.bones["Tail"], pitch=-p * 1.4, yaw=0.35 * paw.x)
        _turn_bone(rig_o.pose.bones["TailTip"], pitch=-p * 0.8, yaw=0.45 * paw.x)
        for leg in controls:
            _place_ankle(controls, leg, (0.0, 0.0, 0.0), 0.0)
        _place_ankle(controls, "ForeR", (paw.x, paw.y, paw.z), p * 1.6)
        _place_ankle(controls, "ForeL", (0.0, max(0.0, body_d.y) * 0.55, max(0.0, paw.z) * 0.30), 0.0)

    _bake_clip(rig, "Idle", 48, _make_ik_quad_idle(amp_breath=0.018, scan_yaw=0.11, jaw_open=-0.06, tail_wag=0.18, has_ears=False), fps=24, loop=True, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "GroundedWalk", 24, _make_ik_quad_gait(stride=0.78, lift=0.15, stance=0.70, heavy=False, z_drop=-0.11, has_ears=False), fps=24, loop=True, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "GroundedRun", 18, _make_ik_quad_gait(stride=1.08, lift=0.24, stance=0.58, heavy=False, fast=True, z_drop=-0.15, has_ears=False), fps=24, loop=True, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "Pounce", 37, _lion_pounce, fps=24, loop=False, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "Hit", 10, _make_ik_quad_hit(scale=1.05, heavy=False, has_ears=False), fps=24, loop=False, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "Death", 20, _make_ik_quad_death(drop_z=0.74 * sc, side_shift_x=-0.28, upper_leg_z=0.36, lower_leg_z=0.11, has_ears=False), fps=24, loop=False, leg_bones=GROUP_A_LEGS)

    _verify_gait_planting_in_blender(rig, "GroundedWalk", ["Foot_ForeL", "Foot_ForeR", "Foot_HindL", "Foot_HindR"], min_lift=0.09, min_planted=15)
    fv2.verify_death_grounding(rig, mesh_obj, "hollow_jaw_cave_lion")

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", (0.0, -0.04 * sc, 1.04 * sc), (0.38 * sc, 0.96 * sc, 0.40 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.08 * sc, 1.20 * sc), (0.28 * sc, 0.36 * sc, 0.32 * sc)),
        ("HitZone_Legs_ForeL", "Lower_ForeL", (0.30 * sc, 0.47 * sc, 0.36), (0.15, 0.17, 0.40)),
        ("HitZone_Legs_ForeR", "Lower_ForeR", (-0.30 * sc, 0.47 * sc, 0.36), (0.15, 0.17, 0.40)),
        ("HitZone_Legs_HindL", "Lower_HindL", (0.29 * sc, -0.64 * sc, 0.36), (0.15, 0.18, 0.40)),
        ("HitZone_Legs_HindR", "Lower_HindR", (-0.29 * sc, -0.64 * sc, 0.36), (0.15, 0.18, 0.40)),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)
    _add_cave_probe_or_hitzone(rig, "CaveProbe_StrikeTip", "Foot_ForeR", (-0.31 * sc, 0.74 * sc, 0.10))

    return _export_cave_glb(
        out_path, rig,
        [("Idle", 49 / 24.0), ("GroundedWalk", 25 / 24.0), ("GroundedRun", 19 / 24.0), ("Pounce", 38 / 24.0), ("Hit", 11 / 24.0), ("Death", 21 / 24.0)],
        expected_hitzones=6, expected_probes=["CaveProbe_StrikeTip"],
    )


# ==============================================================================
# 3. HOLLOW_JAW_CAVE_HYENA.GLB (24 fps, 19 joints + 6 HitZones + 1 Probe = 26)
# ==============================================================================

def _build_cave_hyena_geometry(rig_name: str, sc: float, palette: dict, is_den: bool = False):
    fv2.reset_scene()
    mats = _build_cave_materials(palette)

    def _s(p):
        return (p[0] * sc, p[1] * sc, p[2] * sc)

    # Sloped hyena silhouette (high shoulders, sloping rump)
    if is_den:
        bone_defs = wv2._quadruped_bones_21(
            hip_z=0.72 * sc, chest_z=0.88 * sc,
            neck_base=_s((0.0, 0.40, 0.90)), head_base=_s((0.0, 0.68, 0.98)), muzzle=_s((0.0, 1.00, 0.91)),
            jaw_head=_s((0.0, 0.72, 0.85)), jaw_tail=_s((0.0, 0.98, 0.80)),
            ear_base=_s((0.13, 0.68, 1.08)), ear_tip=_s((0.20, 0.65, 1.24)),
            tail_pts=[_s((0.0, -0.60, 0.70)), _s((0.0, -0.84, 0.54)), _s((0.0, -1.04, 0.36))],
            fore_pts=[_s((0.20, 0.38, 0.86)), _s((0.21, 0.32, 0.48)), _s((0.20, 0.38, 0.14)), _s((0.20, 0.48, 0.0))],
            hind_pts=[_s((0.17, -0.52, 0.70)), _s((0.18, -0.40, 0.40)), _s((0.17, -0.58, 0.14)), _s((0.17, -0.48, 0.0))],
        )
    else:
        bone_defs = _quadruped_bones_19_cave(
            hip_head=_s((0.0, -0.44, 0.72)), hip_tail=_s((0.0, 0.04, 0.80)),
            chest_tail=_s((0.0, 0.40, 0.88)), neck_tail=_s((0.0, 0.68, 0.98)), head_tail=_s((0.0, 1.02, 0.91)),
            jaw_head=_s((0.0, 0.72, 0.85)), jaw_tail=_s((0.0, 0.98, 0.80)),
            tail_pts=[_s((0.0, -0.60, 0.70)), _s((0.0, -0.84, 0.54)), _s((0.0, -1.04, 0.36))],
            fore_pts=[(0.20 * sc, 0.38 * sc, 0.86 * sc), (0.21 * sc, 0.32 * sc, 0.48 * sc), (0.20 * sc, 0.38 * sc, 0.14), (0.20 * sc, 0.49 * sc, 0.02)],
            hind_pts=[(0.17 * sc, -0.52 * sc, 0.70 * sc), (0.18 * sc, -0.40 * sc, 0.40 * sc), (0.17 * sc, -0.58 * sc, 0.14), (0.17 * sc, -0.48 * sc, 0.02)],
        )

    rig = fv2.build_quadruped_rig(rig_name, bone_defs)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -0.62 * sc, 0.69 * sc, 0.13 * sc, 0.15 * sc),
        (0.0, -0.42 * sc, 0.73 * sc, 0.21 * sc, 0.24 * sc),
        (0.0, -0.10 * sc, 0.78 * sc, 0.22 * sc, 0.26 * sc),
        (0.0, 0.20 * sc, 0.85 * sc, 0.25 * sc, 0.30 * sc),
        (0.0, 0.44 * sc, 0.91 * sc, 0.26 * sc, 0.32 * sc),
        (0.0, 0.64 * sc, 0.96 * sc, 0.21 * sc, 0.24 * sc),
        (0.0, 0.78 * sc, 0.98 * sc, 0.19 * sc, 0.20 * sc),
        (0.0, 0.92 * sc, 0.94 * sc, 0.13 * sc, 0.125 * sc),
        (0.0, 1.06 * sc, 0.90 * sc, 0.092 * sc, 0.088 * sc),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.48, "Chest": 0.52},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.72, "Chest": 0.28},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.048, belly_drop=0.04, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    # Heavy hyena snout, dark muzzle mask, jaw, bristled dorsal mane ridge, bushy dark tail
    fm.sculpt_tube([(0.0, 0.98 * sc, 0.92 * sc, 0.068 * sc, 0.056 * sc), (0.0, 1.08 * sc, 0.90 * sc, 0.046 * sc, 0.040 * sc)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 0.72 * sc, 0.85 * sc, 0.125 * sc, 0.064 * sc), (0.0, 0.98 * sc, 0.81 * sc, 0.075 * sc, 0.044 * sc)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)
    for cy_m, h_m, b in [(0.62, 0.14, "Neck"), (0.44, 0.16, "Chest"), (0.20, 0.14, "Chest"), (-0.08, 0.11, "Body"), (-0.34, 0.09, "Body")]:
        cz_m = (0.94 + (cy_m * 0.24)) * sc
        fm.sculpt_fur_tuft((0.0, cy_m * sc, cz_m + 0.08), (0.0, (cy_m - 0.15) * sc, cz_m + 0.08 + h_m), 0.065, "back", {b: 1.0}, thick=0.036)

    t2_name = "Tail2" if is_den else "TailTip"
    fm.sculpt_tube(
        [(0.0, -0.60 * sc, 0.70 * sc, 0.058, 0.058), (0.0, -0.84 * sc, 0.54 * sc, 0.055, 0.055), (0.0, -1.04 * sc, 0.36 * sc, 0.042, 0.042)],
        "dark", [{"Tail": 1.0}, {"Tail": 0.5, t2_name: 0.5}, {t2_name: 1.0}], segs=6,
    )
    fm.sculpt_fur_tuft((0.0, -1.00 * sc, 0.38 * sc), (0.0, -1.20 * sc, 0.24 * sc), 0.068, "dark", {t2_name: 1.0}, thick=0.042)

    # Dark hyena spots + healed shoulder battle scars directly on skinned body
    for sx_s in (-1.0, 1.0):
        for dy, dz, rad in [(0.16, 0.92, 0.045), (-0.04, 0.86, 0.052), (-0.26, 0.78, 0.048), (-0.42, 0.74, 0.042)]:
            b = "Chest" if dy > 0.0 else "Body"
            fm.sculpt_tube([(sx_s * 0.21 * sc, (dy + 0.03) * sc, dz * sc, rad, rad * 0.7), (sx_s * 0.22 * sc, (dy - 0.03) * sc, dz * sc, rad * 0.8, rad * 0.6)], "dark", [{b: 1.0}, {b: 1.0}], segs=6)
        # Integrated healed flank/shoulder scars
        for dy, dz in [(0.34, 0.90), (0.25, 0.85)]:
            fm.sculpt_tube([(sx_s * 0.23 * sc, (dy + 0.05) * sc, (dz + 0.03) * sc, 0.018, 0.010), (sx_s * 0.25 * sc, (dy - 0.05) * sc, (dz - 0.03) * sc, 0.016, 0.009)], "accent", [{"Chest": 1.0}, {"Chest": 1.0}], segs=5)

    ear_b_l, ear_b_r = ("Ear.L", "Ear.R") if is_den else ("Head", "Head")
    u_pref, l_pref, f_pref = ("Fore", "LowerFore", "FootFore") if is_den else ("Upper_Fore", "Lower_Fore", "Foot_Fore")
    hu_pref, hl_pref, hf_pref = ("Hind", "LowerHind", "FootHind") if is_den else ("Upper_Hind", "Lower_Hind", "Foot_Hind")

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Bone-cracker teeth
        fm.sculpt_curved_horn([(sx * 0.062 * sc, 0.98 * sc, 0.88 * sc), (sx * 0.060 * sc, 0.99 * sc, 0.81 * sc)], [0.016, 0.004], "bone", "Head", segs=4)
        fm.sculpt_curved_horn([(sx * 0.055 * sc, 0.95 * sc, 0.84 * sc), (sx * 0.054 * sc, 0.96 * sc, 0.90 * sc)], [0.014, 0.004], "bone", "Jaw", segs=4)
        fm.sculpt_ear((sx * 0.13 * sc, 0.68 * sc, 1.07 * sc), (sx * 0.21 * sc, 0.65 * sc, 1.24 * sc), 0.082, "back", "inner_ear", ear_b_l if sx > 0 else ear_b_r, fwd_bias=0.04)
        fm.sculpt_eye((sx * 0.13 * sc, 0.86 * sc, 1.00 * sc), 0.038, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_fur_tuft((sx * 0.15 * sc, 0.66 * sc, 0.94 * sc), (sx * 0.25 * sc, 0.48 * sc, 0.78 * sc), 0.085, "accent", {"Neck": 0.6, "Chest": 0.4}, thick=0.04)

        b_ul = f"{u_pref}.{side}" if is_den else f"{u_pref}{side}"
        b_ll = f"{l_pref}.{side}" if is_den else f"{l_pref}{side}"
        b_fl = f"{f_pref}.{side}" if is_den else f"{f_pref}{side}"
        b_hu = f"{hu_pref}.{side}" if is_den else f"{hu_pref}{side}"
        b_hl = f"{hl_pref}.{side}" if is_den else f"{hl_pref}{side}"
        b_hf = f"{hf_pref}.{side}" if is_den else f"{hf_pref}{side}"

        fm.sculpt_limb(
            (sx * 0.20 * sc, 0.38 * sc, 0.86 * sc), (sx * 0.21 * sc, 0.32 * sc, 0.48 * sc),
            (sx * 0.20 * sc, 0.38 * sc, 0.14), (sx * 0.20 * sc, 0.48 * sc, 0.03),
            (0.125 * sc, 0.085 * sc, 0.062 * sc, 0.072 * sc), "coat", "back", "dark",
            b_ul, b_ll, b_fl, b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.17 * sc, -0.52 * sc, 0.70 * sc), (sx * 0.18 * sc, -0.40 * sc, 0.40 * sc),
            (sx * 0.17 * sc, -0.58 * sc, 0.14), (sx * 0.17 * sc, -0.48 * sc, 0.03),
            (0.128 * sc, 0.082 * sc, 0.058 * sc, 0.068 * sc), "coat", "back", "dark",
            b_hu, b_hl, b_hf, b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.72, ground_ao_height=0.28)
    return rig, mesh_obj


def build_hollow_jaw_cave_hyena(out_path: Path) -> tuple[int, int]:
    sc = 1.0
    palette = {
        "coat": (0.48, 0.34, 0.22),
        "back": (0.18, 0.12, 0.09),
        "belly": (0.68, 0.56, 0.40),
        "accent": (0.58, 0.36, 0.24),
        "dark": (0.11, 0.085, 0.07),
        "bone": (0.93, 0.88, 0.75),
        "nose": (0.06, 0.05, 0.05),
        "inner_ear": (0.42, 0.24, 0.20),
        "brow": (0.16, 0.11, 0.08),
        "eye": (0.95, 0.54, 0.08),
    }
    rig, mesh_obj = _build_cave_hyena_geometry("HollowJawCaveHyena", sc, palette, is_den=False)

    # Snap (29 frames @ 24 fps -> 1.2500s; HYENA = {windup: 11, begin: 14, end: 17})
    snap_keys = (
        (0,  (0.0, 0.0, 0.0),    0.0,   0.0,   0.0,   (0.0, 0.0, 0.0)),
        (7,  (0.0, -0.10, -0.10), 0.12,  0.22, -0.44, (0.0, 0.0, 0.0)),
        (11, (0.0, -0.18, -0.14), 0.18,  0.30, -0.64, (0.0, 0.0, 0.0)),
        (14, (0.0, 0.34, -0.06),  -0.08, 0.05, -0.45, (0.0, 0.14, 0.08)),
        (16, (0.0, 0.48, -0.09),  -0.12, 0.08, -0.04, (0.0, 0.22, 0.10)),
        (18, (0.0, 0.36, -0.12),  -0.06, 0.12, -0.02, (0.0, 0.16, 0.05)),
        (23, (0.0, -0.04, -0.06), 0.04,  0.08, 0.0,   (0.0, 0.0, 0.0)),
        (29, (0.0, 0.0, 0.0),     0.0,   0.0,  0.0,   (0.0, 0.0, 0.0)),
    )

    def _hyena_snap(rig_o, frame, frames, controls):
        body_d, p, hp, jaw, paw = _interp_keys(snap_keys, frame)
        body = rig_o.pose.bones["Body"]
        _shift_bone(rig_o, body, (body_d.x, body_d.y, body_d.z))
        _turn_bone(body, pitch=p)
        _turn_bone(rig_o.pose.bones["Chest"], pitch=-p * 0.5)
        _turn_bone(rig_o.pose.bones["Neck"], pitch=hp * 0.55)
        _turn_bone(rig_o.pose.bones["Head"], pitch=hp)
        _turn_bone(rig_o.pose.bones["Jaw"], pitch=jaw)
        _turn_bone(rig_o.pose.bones["Tail"], pitch=-p * 1.3, yaw=0.22 * math.sin(frame * 0.4))
        _turn_bone(rig_o.pose.bones["TailTip"], pitch=-p * 0.8, yaw=0.30 * math.sin(frame * 0.4 - 0.5))
        for leg in controls:
            _place_ankle(controls, leg, (0.0, 0.0, 0.0), 0.0)
        _place_ankle(controls, "ForeR", (paw.x, paw.y, paw.z), p)
        _place_ankle(controls, "ForeL", (0.0, paw.y * 0.5, paw.z * 0.5), 0.0)

    _bake_clip(rig, "Idle", 48, _make_ik_quad_idle(amp_breath=0.016, scan_yaw=0.14, jaw_open=-0.08, tail_wag=0.20, has_ears=False), fps=24, loop=True, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "GroundedWalk", 24, _make_ik_quad_gait(stride=0.58, lift=0.13, stance=0.70, heavy=False, z_drop=-0.085, has_ears=False), fps=24, loop=True, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "GroundedRun", 18, _make_ik_quad_gait(stride=0.78, lift=0.19, stance=0.56, heavy=False, fast=True, z_drop=-0.085, has_ears=False), fps=24, loop=True, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "Snap", 29, _hyena_snap, fps=24, loop=False, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "Hit", 10, _make_ik_quad_hit(scale=0.90, heavy=False, has_ears=False), fps=24, loop=False, leg_bones=GROUP_A_LEGS)
    _bake_clip(rig, "Death", 20, _make_ik_quad_death(drop_z=0.56, side_shift_x=-0.22, upper_leg_z=0.28, lower_leg_z=0.09, has_ears=False), fps=24, loop=False, leg_bones=GROUP_A_LEGS)

    _verify_gait_planting_in_blender(rig, "GroundedWalk", ["Foot_ForeL", "Foot_ForeR", "Foot_HindL", "Foot_HindR"], min_lift=0.08, min_planted=15)
    fv2.verify_death_grounding(rig, mesh_obj, "hollow_jaw_cave_hyena")

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", (0.0, 0.01, 0.70), (0.295, 0.585, 0.33)),
        ("HitZone_Head", "Head", (0.0, 0.72, 1.00), (0.22, 0.36, 0.29)),
        ("HitZone_Legs_ForeL", "Lower_ForeL", (0.20, 0.36, 0.28), (0.125, 0.145, 0.32)),
        ("HitZone_Legs_ForeR", "Lower_ForeR", (-0.20, 0.36, 0.28), (0.125, 0.145, 0.32)),
        ("HitZone_Legs_HindL", "Lower_HindL", (0.17, -0.50, 0.26), (0.125, 0.145, 0.30)),
        ("HitZone_Legs_HindR", "Lower_HindR", (-0.17, -0.50, 0.26), (0.125, 0.145, 0.30)),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)
    _add_cave_probe_or_hitzone(rig, "CaveProbe_StrikeTip", "Head", (0.0, 1.05, 0.89))

    return _export_cave_glb(
        out_path, rig,
        [("Idle", 49 / 24.0), ("GroundedWalk", 25 / 24.0), ("GroundedRun", 19 / 24.0), ("Snap", 30 / 24.0), ("Hit", 11 / 24.0), ("Death", 21 / 24.0)],
        expected_hitzones=6, expected_probes=["CaveProbe_StrikeTip"],
    )


# ==============================================================================
# 4. HOLLOW_JAW_GIANT_BAT.GLB (24 fps, 7 joints + 4 HitZones + 3 Probes = 14)
# ==============================================================================

def _sculpt_bat_body_and_wings(fm: fv2.FaunaMesh, sc: float, z0: float, has_extra_bones: bool = False) -> None:
    """Sculpt Prehistoric V2 Giant Bat anatomy: furry torso, radar ears, fangs, 2-segment veined wings."""
    # Muscular furry bat torso (sloping chest -> pelvis)
    stations = [
        (0.0, -0.32 * sc, z0 - 0.04 * sc, 0.06 * sc, 0.06 * sc),
        (0.0, -0.14 * sc, z0 - 0.01 * sc, 0.14 * sc, 0.15 * sc),
        (0.0, 0.06 * sc, z0 + 0.02 * sc, 0.18 * sc, 0.19 * sc),
        (0.0, 0.22 * sc, z0 + 0.04 * sc, 0.13 * sc, 0.14 * sc),
        (0.0, 0.36 * sc, z0 + 0.05 * sc, 0.125 * sc, 0.135 * sc),
        (0.0, 0.50 * sc, z0 + 0.03 * sc, 0.08 * sc, 0.08 * sc),
    ]
    weights = [
        {"Tail": 0.4, "Body": 0.6},
        {"Body": 1.0},
        {"Body": 0.9, "Head": 0.1},
        {"Head": 0.85, "Body": 0.15},
        {"Head": 1.0},
        {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=12, ridge=0.025, belly_drop=0.02, mat_top="back", mat_bot="belly", zone_stations=(0, 4))

    # Leaf-nose bat muzzle crest + nose pad + lower jaw
    jaw_w = {"Jaw": 1.0} if has_extra_bones else {"Head": 1.0}
    fm.sculpt_tube([(0.0, 0.44 * sc, z0 + 0.03 * sc, 0.068 * sc, 0.052 * sc), (0.0, 0.54 * sc, z0 + 0.03 * sc, 0.045 * sc, 0.038 * sc)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=7)
    fm.sculpt_fur_tuft((0.0, 0.52 * sc, z0 + 0.07 * sc), (0.0, 0.55 * sc, z0 + 0.16 * sc), 0.035, "nose", {"Head": 1.0}, thick=0.02)
    fm.sculpt_tube([(0.0, 0.34 * sc, z0 - 0.04 * sc, 0.095 * sc, 0.042 * sc), (0.0, 0.52 * sc, z0 - 0.04 * sc, 0.05 * sc, 0.03 * sc)], "belly", [jaw_w, jaw_w], segs=7)
    fm.sculpt_fur_tuft((0.0, 0.14 * sc, z0 - 0.12 * sc), (0.0, -0.08 * sc, z0 - 0.22 * sc), 0.13, "accent", {"Body": 1.0}, thick=0.045)

    # Tail membrane (uropatagium) & hind claw legs
    leg_l = {"LegL": 1.0} if has_extra_bones else {"Tail": 0.6, "Body": 0.4}
    leg_r = {"LegR": 1.0} if has_extra_bones else {"Tail": 0.6, "Body": 0.4}
    fm.sculpt_tube([(0.0, -0.26 * sc, z0 - 0.04 * sc, 0.06 * sc, 0.03 * sc), (0.0, -0.50 * sc, z0 - 0.10 * sc, 0.02 * sc, 0.02 * sc)], "wing", [{"Tail": 1.0}, {"Tail": 1.0}], segs=6)

    ear_l_b = "Ear.L" if has_extra_bones else "Head"
    ear_r_b = "Ear.R" if has_extra_bones else "Head"
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        ebone = ear_l_b if sx > 0 else ear_r_b
        lw = leg_l if sx > 0 else leg_r
        # Big scalloped bat sonar ears, twin sharp fangs, amber torch-reflecting eyes
        fm.sculpt_ear((sx * 0.085 * sc, 0.34 * sc, z0 + 0.14 * sc), (sx * 0.22 * sc, 0.28 * sc, z0 + 0.38 * sc), 0.095 * sc, "back", "inner_ear", ebone, fwd_bias=0.05)
        fm.sculpt_curved_horn([(sx * 0.042 * sc, 0.50 * sc, z0 + 0.01 * sc), (sx * 0.040 * sc, 0.51 * sc, z0 - 0.065 * sc)], [0.013, 0.003], "bone", "Head", segs=4)
        fm.sculpt_eye((sx * 0.082 * sc, 0.42 * sc, z0 + 0.07 * sc), 0.026 * sc, sx, "eye", "glint", "brow", "Head", brow=True)

        # Hind grasping claw leg
        l_pts = [
            (sx * 0.08 * sc, -0.22 * sc, z0 - 0.05 * sc, 0.045 * sc, 0.045 * sc),
            (sx * 0.10 * sc, -0.36 * sc, z0 - 0.11 * sc, 0.032 * sc, 0.032 * sc),
            (sx * 0.09 * sc, -0.46 * sc, z0 - 0.14 * sc, 0.026 * sc, 0.026 * sc),
        ]
        fm.sculpt_tube(l_pts, "coat", [lw, lw, lw], segs=6)
        fm.sculpt_curved_horn([(sx * 0.09 * sc, -0.46 * sc, z0 - 0.14 * sc), (sx * 0.09 * sc, -0.55 * sc, z0 - 0.19 * sc)], [0.014, 0.003], "bone", lw, segs=4)

        # Articulated 2-joint wing armature + thumb hook + finger spars + double-sided membrane panels
        wu = f"Wing{side}"
        wt = f"WingTip{side}"
        p_sh = Vector((sx * 0.14 * sc, 0.08 * sc, z0 + 0.03 * sc))
        p_wr = Vector((sx * 0.46 * sc, 0.14 * sc, z0 + 0.08 * sc))
        p_tp = Vector((sx * 0.86 * sc, -0.02 * sc, z0 + 0.04 * sc))
        p_f1 = Vector((sx * 0.68 * sc, -0.24 * sc, z0 + 0.01 * sc))
        p_f2 = Vector((sx * 0.42 * sc, -0.28 * sc, z0 - 0.01 * sc))
        p_hip = Vector((sx * 0.10 * sc, -0.24 * sc, z0 - 0.04 * sc))

        # Wing leading-edge spar & thumb hook
        fm.sculpt_tube(
            [
                (p_sh.x, p_sh.y, p_sh.z, 0.040 * sc, 0.036 * sc),
                (p_wr.x, p_wr.y, p_wr.z, 0.030 * sc, 0.028 * sc),
                (p_tp.x, p_tp.y, p_tp.z, 0.014 * sc, 0.014 * sc),
            ],
            "back", [{wu: 1.0}, {wu: 0.55, wt: 0.45}, {wt: 1.0}], segs=6,
        )
        fm.sculpt_curved_horn([(p_wr.x, p_wr.y, p_wr.z), (p_wr.x + sx * 0.04 * sc, p_wr.y + 0.11 * sc, p_wr.z + 0.05 * sc)], [0.018, 0.004], "bone", {wu: 0.7, wt: 0.3}, segs=4)
        # Radiating wing finger spars
        for fp in (p_f1, p_f2):
            fm.sculpt_curved_horn([(p_wr.x, p_wr.y, p_wr.z), (fp.x, fp.y, fp.z)], [0.016 * sc, 0.007 * sc], "back", {wt: 0.85, wu: 0.15}, segs=4)

        # Thin sculpted leathery wing membrane (thickened slight top/bot for solid two-sided shading without culling)
        w_sh = {wu: 0.7, "Body": 0.3}
        w_wr = {wu: 0.6, wt: 0.4}
        w_tp = {wt: 1.0}
        w_f1 = {wt: 0.85, wu: 0.15}
        w_f2 = {wu: 0.65, wt: 0.35}
        w_hp = {wu: 0.25, "Body": 0.75}
        up_off = Vector((0.0, 0.0, 0.007 * sc))
        tris_wing = [
            ((p_sh, w_sh), (p_wr, w_wr), (p_f2, w_f2)),
            ((p_sh, w_sh), (p_f2, w_f2), (p_hip, w_hp)),
            ((p_wr, w_wr), (p_f1, w_f1), (p_f2, w_f2)),
            ((p_wr, w_wr), (p_tp, w_tp), (p_f1, w_f1)),
        ]
        mi_wing = fm._midx("wing")
        for (a_p, a_w), (b_p, b_w), (c_p, c_w) in tris_wing:
            va_t = fm._add_v(a_p + up_off, a_w)
            vb_t = fm._add_v(b_p + up_off, b_w)
            vc_t = fm._add_v(c_p + up_off, c_w)
            va_b = fm._add_v(a_p - up_off, a_w)
            vb_b = fm._add_v(b_p - up_off, b_w)
            vc_b = fm._add_v(c_p - up_off, c_w)
            if sx > 0:
                fm._add_f([va_t, vb_t, vc_t], mi_wing, smooth=True)
                fm._add_f([va_b, vc_b, vb_b], mi_wing, smooth=True)
            else:
                fm._add_f([va_t, vc_t, vb_t], mi_wing, smooth=True)
                fm._add_f([va_b, vb_b, vc_b], mi_wing, smooth=True)


def _animate_bat(
    rig: bpy.types.Object,
    clip_name: str,
    frames: int,
    pose_fn,
    fps: int,
    loop: bool,
    has_extra_bones: bool = False,
) -> None:
    def _pose(rig_o, frame, total, _controls):
        pitch, roll, stroke, sweep, tip_fold, tip_flap, claws, dz, yaw = pose_fn(frame, total)
        _shift_bone(rig_o, rig_o.pose.bones["Body"], (0.0, 0.0, dz))
        _turn_bone(rig_o.pose.bones["Body"], pitch=pitch, roll=roll, yaw=yaw)
        _turn_bone(rig_o.pose.bones["Head"], pitch=-pitch * 0.60, roll=-roll * 0.35)
        _turn_bone(rig_o.pose.bones["WingL"], roll=-stroke, yaw=-sweep)
        _turn_bone(rig_o.pose.bones["WingR"], roll=stroke, yaw=sweep)
        _turn_bone(rig_o.pose.bones["WingTipL"], roll=-tip_flap, yaw=-tip_fold)
        _turn_bone(rig_o.pose.bones["WingTipR"], roll=tip_flap, yaw=tip_fold)
        _turn_bone(rig_o.pose.bones["Tail"], pitch=claws * 0.5)
        if has_extra_bones:
            _turn_bone(rig_o.pose.bones["Jaw"], pitch=-abs(claws) * 0.5)
            _turn_bone(rig_o.pose.bones["LegL"], pitch=claws)
            _turn_bone(rig_o.pose.bones["LegR"], pitch=claws)

    _bake_clip(rig, clip_name, frames, _pose, fps=fps, loop=loop, leg_bones=None, root_bone="Body")


def build_hollow_jaw_giant_bat(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.05
    z0 = 0.15
    palette = {
        "coat": (0.28, 0.22, 0.20),
        "back": (0.14, 0.11, 0.12),
        "belly": (0.44, 0.35, 0.30),
        "accent": (0.56, 0.44, 0.36),
        "dark": (0.09, 0.08, 0.08),
        "bone": (0.94, 0.89, 0.78),
        "nose": (0.26, 0.16, 0.17),
        "inner_ear": (0.48, 0.26, 0.26),
        "brow": (0.14, 0.11, 0.11),
        "eye": (0.96, 0.54, 0.08),
    }
    mats = _build_cave_materials(palette, {"wing": ((0.22, 0.14, 0.16), 0.74, 0.08)})

    # 7 joints -> + 4 HitZones + 3 CaveProbes = EXACTLY 14 Godot bones
    bone_defs = [
        ("Body", None, (0.0, -0.14 * sc, z0), (0.0, 0.20 * sc, z0 + 0.02)),
        ("Head", "Body", (0.0, 0.22 * sc, z0 + 0.03), (0.0, 0.52 * sc, z0 + 0.02)),
        ("WingL", "Body", (0.14 * sc, 0.08 * sc, z0 + 0.03), (0.46 * sc, 0.14 * sc, z0 + 0.08)),
        ("WingTipL", "WingL", (0.46 * sc, 0.14 * sc, z0 + 0.08), (0.86 * sc, -0.02 * sc, z0 + 0.04)),
        ("WingR", "Body", (-0.14 * sc, 0.08 * sc, z0 + 0.03), (-0.46 * sc, 0.14 * sc, z0 + 0.08)),
        ("WingTipR", "WingR", (-0.46 * sc, 0.14 * sc, z0 + 0.08), (-0.86 * sc, -0.02 * sc, z0 + 0.04)),
        ("Tail", "Body", (0.0, -0.24 * sc, z0 - 0.03), (0.0, -0.50 * sc, z0 - 0.10)),
    ]
    rig = fv2.build_quadruped_rig("HollowJawGiantBat", bone_defs)
    fm = fv2.FaunaMesh(mats)
    _sculpt_bat_body_and_wings(fm, sc, z0, has_extra_bones=False)
    # Sky-weighted AO so ventral membrane stays crisp under torchlight
    fm.build_skinned_mesh("HollowJawGiantBatMesh", rig, max_ao_dist=0.55, ground_ao_height=0.05)

    def _flight(f, n):
        ph = (f / float(n)) * math.tau
        beat = math.sin(ph)
        up = math.cos(ph)
        return (
            math.radians(5.0 * beat), 0.0,
            math.radians(38.0 * beat), math.radians(10.0 + 9.0 * up),
            math.radians(14.0 - 24.0 * max(0.0, -beat)), math.radians(16.0 * math.sin(ph - 0.4)),
            math.radians(14.0), -0.045 * up, 0.0,
        )

    swoop_keys = (
        # f, pitch_d, stroke_d, sweep_d, tipfold_d, tipflap_d, claws_d, dz
        (0,  0.0,   0.0,   10.0, 0.0,   0.0,   10.0, 0.0),
        (4,  12.0, -30.0,  8.0,  8.0,  -14.0,  18.0, 0.05),
        (8,  22.0,  62.0,  14.0, 6.0,   20.0,  26.0, 0.08),
        (12, -26.0, -16.0, 44.0, 38.0, -12.0, -10.0, -0.06),
        (16, -16.0,  16.0, 38.0, 24.0,  14.0, -24.0, -0.10),
        (19, -4.0,   28.0, 22.0, 12.0,  18.0, -20.0, -0.08),
        (25, 18.0,  -24.0, 12.0, 4.0,  -12.0,  14.0, 0.04),
        (30, 0.0,    0.0,  10.0, 0.0,   0.0,   10.0, 0.0),
    )

    def _swoop(f, n):
        p, st, sw, tf, tp, cl, dz = _interp_keys(swoop_keys, f)
        return math.radians(p), 0.0, math.radians(st), math.radians(sw), math.radians(tf), math.radians(tp), math.radians(cl), dz, 0.0

    def _ward(f, n):
        w = math.sin(math.pi * (f / float(n))) ** 2
        b = math.sin((f / float(n)) * math.tau * 2.0)
        return (
            math.radians(28.0 * w), math.radians(22.0 * w),
            math.radians(56.0 * b * w), math.radians(28.0 * w),
            math.radians(22.0 * w), math.radians(26.0 * b * w),
            math.radians(24.0 * w), 0.04 * w, math.radians(-14.0 * w),
        )

    def _bat_hit(f, n):
        e = _c1_impulse(f / float(n), 0.25)
        return (
            math.radians(14.0 * e), math.radians(-24.0 * e),
            math.radians(-34.0 * e), math.radians(24.0 * e),
            math.radians(32.0 * e), math.radians(-18.0 * e),
            math.radians(10.0 * e), -0.06 * e, math.radians(16.0 * e),
        )

    def _bat_death(f, n):
        t = f / float(n)
        u = _sm(t)
        beat = math.sin(t * math.tau * 1.5) * (1.0 - u)
        return (
            math.radians(8.0 * u), math.radians(74.0 * u),
            math.radians(52.0 * beat - 22.0 * u), math.radians(54.0 * u),
            math.radians(65.0 * u), math.radians(-24.0 * u),
            math.radians(-12.0 * u), -0.14 * u, math.radians(20.0 * u),
        )

    _animate_bat(rig, "FlightLoop", 18, _flight, fps=24, loop=True, has_extra_bones=False)
    _animate_bat(rig, "Swoop", 30, _swoop, fps=24, loop=False, has_extra_bones=False)
    _animate_bat(rig, "TorchRecoil", 20, _ward, fps=24, loop=False, has_extra_bones=False)
    _animate_bat(rig, "Hit", 10, _bat_hit, fps=24, loop=False, has_extra_bones=False)
    _animate_bat(rig, "Death", 20, _bat_death, fps=24, loop=False, has_extra_bones=False)

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", (0.0, 0.0, z0), (0.20, 0.34, 0.20)),
        ("HitZone_Head", "Head", (0.0, 0.38 * sc, z0 + 0.02), (0.14, 0.18, 0.15)),
        ("HitZone_Legs_WingL", "WingL", (0.48 * sc, 0.04, z0 + 0.04), (0.34, 0.24, 0.10)),
        ("HitZone_Legs_WingR", "WingR", (-0.48 * sc, 0.04, z0 + 0.04), (0.34, 0.24, 0.10)),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)
    _add_cave_probe_or_hitzone(rig, "CaveProbe_StrikeTip", "Head", (0.0, 0.72, 0.07))
    _add_cave_probe_or_hitzone(rig, "CaveProbe_ClearanceWingL", "WingTipL", (0.86 * sc, -0.02 * sc, z0 + 0.04))
    _add_cave_probe_or_hitzone(rig, "CaveProbe_ClearanceWingR", "WingTipR", (-0.86 * sc, -0.02 * sc, z0 + 0.04))

    return _export_cave_glb(
        out_path, rig,
        [("FlightLoop", 19 / 24.0), ("Swoop", 31 / 24.0), ("TorchRecoil", 21 / 24.0), ("Hit", 11 / 24.0), ("Death", 21 / 24.0)],
        expected_hitzones=4,
        expected_probes=["CaveProbe_StrikeTip", "CaveProbe_ClearanceWingL", "CaveProbe_ClearanceWingR"],
    )


# ==============================================================================
# 5. HOLLOW_JAW_CAVE_SALAMANDER.GLB (24 fps, 9 joints + 6 HitZones = 15; NO Lunge)
# ==============================================================================

def _sculpt_salamander_mesh(
    fm: fv2.FaunaMesh,
    sc: float,
    has_21_bones: bool = False,
) -> None:
    """Sculpt damp blind subterranean cave salamander with 3-pair crimson gill plumes & dorsal fin."""
    stations = [
        (0.0, -0.58 * sc, 0.22 * sc, 0.12 * sc, 0.10 * sc),
        (0.0, -0.26 * sc, 0.24 * sc, 0.19 * sc, 0.14 * sc),
        (0.0, 0.12 * sc, 0.26 * sc, 0.21 * sc, 0.15 * sc),
        (0.0, 0.42 * sc, 0.27 * sc, 0.17 * sc, 0.13 * sc),
        (0.0, 0.62 * sc, 0.28 * sc, 0.15 * sc, 0.11 * sc),
        (0.0, 0.78 * sc, 0.27 * sc, 0.19 * sc, 0.095 * sc),
        (0.0, 0.96 * sc, 0.24 * sc, 0.15 * sc, 0.072 * sc),
        (0.0, 1.08 * sc, 0.21 * sc, 0.095 * sc, 0.048 * sc),
    ]
    if has_21_bones:
        weights = [
            {"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.85, "Body": 0.15},
            {"Neck": 0.8, "Chest": 0.2}, {"Neck": 0.35, "Head": 0.65},
            {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
        ]
    else:
        weights = [
            {"Body": 1.0}, {"Body": 1.0}, {"Body": 0.75, "Neck": 0.25},
            {"Neck": 1.0}, {"Neck": 0.4, "Head": 0.6},
            {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
        ]
    fm.sculpt_tube(stations, "coat", weights, segs=12, ridge=0.025, belly_drop=0.015, mat_top="back", mat_bot="belly", zone_stations=(0, 5))

    if has_21_bones:
        fm.sculpt_tube([(0.0, 0.64 * sc, 0.22 * sc, 0.15 * sc, 0.055 * sc), (0.0, 1.02 * sc, 0.19 * sc, 0.08 * sc, 0.036 * sc)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=7)

    # Flattened deep paddle tail flowing smoothly from body
    t2 = "Tail2" if has_21_bones else "TailTip"
    t3 = "Tail3" if has_21_bones else "TailTip"
    tail_st = [
        (0.0, -0.56 * sc, 0.22 * sc, 0.115 * sc, 0.11 * sc),
        (0.0, -0.86 * sc, 0.20 * sc, 0.072 * sc, 0.13 * sc),
        (0.0, -1.14 * sc, 0.19 * sc, 0.040 * sc, 0.12 * sc),
        (0.0, -1.42 * sc, 0.18 * sc, 0.018 * sc, 0.075 * sc),
    ]
    tail_w = [{"Tail": 1.0}, {"Tail": 0.5, t2: 0.5}, {t2: 0.5, t3: 0.5}, {t3: 1.0}]
    fm.sculpt_tube(tail_st, "coat", tail_w, segs=8, mat_top="back", mat_bot="belly")

    # Continuous translucent dorsal fin ridge along spine & tail
    fin_spots = [
        (0.20, 0.40, 0.12, "Chest" if has_21_bones else "Body"),
        (-0.14, 0.37, 0.12, "Body"),
        (-0.48, 0.34, 0.13, "Tail"),
        (-0.82, 0.33, 0.14, t2),
        (-1.12, 0.31, 0.13, t3),
    ]
    for fy, fz, fh, fb in fin_spots:
        fm.sculpt_fur_tuft((0.0, fy * sc, fz * sc), (0.0, (fy - 0.18) * sc, (fz + fh) * sc), 0.025, "fin", {fb: 1.0}, thick=0.018)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Vestigial blind eye spots + dark brow swell + sensory nostrils
        fm.sculpt_eye((sx * 0.11 * sc, 0.84 * sc, 0.31 * sc), 0.020 * sc, sx, "nose", "brow", "brow", "Head", brow=False)
        fm.sculpt_tube([(sx * 0.045 * sc, 1.02 * sc, 0.25 * sc, 0.016, 0.012), (sx * 0.045 * sc, 1.06 * sc, 0.23 * sc, 0.012, 0.010)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=5)

        # 3 pairs of feathered crimson external gill stalks (signature blind cave olm/axolotl feature!)
        for gi, (gy, gz, ang) in enumerate([(0.56, 0.33, 0.35), (0.50, 0.28, 0.12), (0.44, 0.24, -0.10)]):
            b0 = (sx * 0.14 * sc, gy * sc, gz * sc)
            b1 = (sx * (0.28 + gi * 0.01) * sc, (gy - 0.09) * sc, (gz + ang * 0.22) * sc)
            fm.sculpt_curved_horn([b0, b1], [0.022 * sc, 0.008 * sc], "gill", {"Neck": 0.65, "Head": 0.35}, segs=5)
            fm.sculpt_fur_tuft(b0, (b1[0] + sx * 0.05 * sc, b1[1] - 0.04 * sc, b1[2] + 0.02 * sc), 0.036 * sc, "gill", {"Neck": 0.65, "Head": 0.35}, thick=0.022)

        # Sprawling muscular salamander limbs + 4 webbed digits grounded at Z=0
        if has_21_bones:
            fm.sculpt_limb(
                (sx * 0.18 * sc, 0.36 * sc, 0.22 * sc), (sx * 0.32 * sc, 0.38 * sc, 0.14 * sc),
                (sx * 0.34 * sc, 0.44 * sc, 0.06 * sc), (sx * 0.37 * sc, 0.52 * sc, 0.02),
                (0.082 * sc, 0.062 * sc, 0.048 * sc, 0.062 * sc), "coat", "back", "belly",
                f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=7, foot_style="paw",
            )
            fm.sculpt_limb(
                (sx * 0.17 * sc, -0.32 * sc, 0.21 * sc), (sx * 0.32 * sc, -0.28 * sc, 0.13 * sc),
                (sx * 0.34 * sc, -0.34 * sc, 0.06 * sc), (sx * 0.37 * sc, -0.26 * sc, 0.02),
                (0.088 * sc, 0.064 * sc, 0.048 * sc, 0.062 * sc), "coat", "back", "belly",
                f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw",
            )
        else:
            f_w = {f"Fore{side}": 1.0}
            h_w = {f"Hind{side}": 1.0}
            fm.sculpt_tube(
                [
                    (sx * 0.14 * sc, 0.36 * sc, 0.22 * sc, 0.085 * sc, 0.075 * sc),
                    (sx * 0.28 * sc, 0.38 * sc, 0.15 * sc, 0.065 * sc, 0.060 * sc),
                    (sx * 0.34 * sc, 0.44 * sc, 0.07 * sc, 0.052 * sc, 0.050 * sc),
                    (sx * 0.37 * sc, 0.52 * sc, 0.025, 0.072 * sc, 0.030 * sc),
                ],
                "coat", [{"Body": 0.4, f"Fore{side}": 0.6}, f_w, f_w, f_w], segs=7, flat_bottom_z=0.0,
            )
            fm.sculpt_tube(
                [
                    (sx * 0.14 * sc, -0.28 * sc, 0.21 * sc, 0.090 * sc, 0.078 * sc),
                    (sx * 0.28 * sc, -0.26 * sc, 0.14 * sc, 0.068 * sc, 0.060 * sc),
                    (sx * 0.34 * sc, -0.32 * sc, 0.07 * sc, 0.052 * sc, 0.050 * sc),
                    (sx * 0.37 * sc, -0.24 * sc, 0.025, 0.072 * sc, 0.030 * sc),
                ],
                "coat", [{"Body": 0.4, f"Hind{side}": 0.6}, h_w, h_w, h_w], segs=7, flat_bottom_z=0.0,
            )
            for toe_a in (-0.4, 0.0, 0.4):
                fm.sculpt_curved_horn([(sx * 0.37 * sc, 0.51 * sc, 0.025), (sx * (0.37 + 0.07 * math.sin(toe_a)) * sc, 0.58 * sc, 0.012)], [0.016, 0.006], "belly", f_w, segs=4)
                fm.sculpt_curved_horn([(sx * 0.37 * sc, -0.24 * sc, 0.025), (sx * (0.37 + 0.07 * math.sin(toe_a)) * sc, -0.17 * sc, 0.012)], [0.016, 0.006], "belly", h_w, segs=4)


def _salamander_palette_and_mats():
    palette = {
        "coat": (0.76, 0.66, 0.60),
        "back": (0.48, 0.39, 0.42),
        "belly": (0.87, 0.79, 0.73),
        "accent": (0.64, 0.50, 0.52),
        "dark": (0.30, 0.24, 0.26),
        "bone": (0.90, 0.85, 0.76),
        "nose": (0.34, 0.25, 0.27),
        "inner_ear": (0.65, 0.35, 0.36),
        "brow": (0.42, 0.33, 0.36),
        "eye": (0.28, 0.20, 0.22),
    }
    mats = _build_cave_materials(
        palette,
        {
            "gill": ((0.80, 0.24, 0.26), 0.72, 0.14),
            "fin": ((0.60, 0.50, 0.54), 0.52, 0.25),
        },
    )
    # Give wet subterranean salamander skin damp specular highlight
    for key in ("coat", "back", "belly"):
        bsdf = next(n for n in mats[key].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        bsdf.inputs["Roughness"].default_value = 0.54
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.26
    return mats


def build_hollow_jaw_cave_salamander(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.0
    mats = _salamander_palette_and_mats()

    # 9 joints + 6 HitZones = EXACTLY 15 Godot bones
    bone_defs = [
        ("Body", None, (0.0, -0.32 * sc, 0.24 * sc), (0.0, 0.34 * sc, 0.27 * sc)),
        ("Neck", "Body", (0.0, 0.34 * sc, 0.27 * sc), (0.0, 0.64 * sc, 0.28 * sc)),
        ("Head", "Neck", (0.0, 0.64 * sc, 0.28 * sc), (0.0, 1.04 * sc, 0.23 * sc)),
        ("Tail", "Body", (0.0, -0.44 * sc, 0.23 * sc), (0.0, -0.92 * sc, 0.20 * sc)),
        ("TailTip", "Tail", (0.0, -0.92 * sc, 0.20 * sc), (0.0, -1.42 * sc, 0.18 * sc)),
        ("ForeL", "Body", (0.16 * sc, 0.36 * sc, 0.22 * sc), (0.37 * sc, 0.50 * sc, 0.03)),
        ("ForeR", "Body", (-0.16 * sc, 0.36 * sc, 0.22 * sc), (-0.37 * sc, 0.50 * sc, 0.03)),
        ("HindL", "Body", (0.16 * sc, -0.28 * sc, 0.21 * sc), (0.37 * sc, -0.24 * sc, 0.03)),
        ("HindR", "Body", (-0.16 * sc, -0.28 * sc, 0.21 * sc), (-0.37 * sc, -0.24 * sc, 0.03)),
    ]
    rig = fv2.build_quadruped_rig("HollowJawSalamander", bone_defs)
    fm = fv2.FaunaMesh(mats)
    _sculpt_salamander_mesh(fm, sc, has_21_bones=False)
    fm.build_skinned_mesh("HollowJawSalamanderMesh", rig, max_ao_dist=0.55, ground_ao_height=0.16)

    def _sal_idle(rig_o, f, n, _c):
        ph = (f / float(n)) * math.tau
        w = math.sin(ph)
        _shift_bone(rig_o, rig_o.pose.bones["Body"], (0.012 * w, 0.0, 0.008 * math.cos(ph)))
        _turn_bone(rig_o.pose.bones["Body"], yaw=0.045 * w)
        _turn_bone(rig_o.pose.bones["Neck"], yaw=0.06 * math.sin(ph + 0.5))
        _turn_bone(rig_o.pose.bones["Head"], pitch=0.05 * math.cos(ph), yaw=0.12 * math.sin(ph + 0.8))
        _turn_bone(rig_o.pose.bones["Tail"], yaw=-0.16 * math.sin(ph - 0.8))
        _turn_bone(rig_o.pose.bones["TailTip"], yaw=-0.24 * math.sin(ph - 1.5))

    def _sal_crawl(rig_o, f, n, _c):
        ph = (f / float(n)) * math.tau
        w = math.sin(ph)
        _shift_bone(rig_o, rig_o.pose.bones["Body"], (0.025 * w, 0.0, 0.010 * abs(math.cos(ph))))
        _turn_bone(rig_o.pose.bones["Body"], yaw=0.13 * w, roll=0.035 * math.cos(ph))
        _turn_bone(rig_o.pose.bones["Neck"], yaw=-0.16 * w)
        _turn_bone(rig_o.pose.bones["Head"], pitch=0.06 * math.cos(ph), yaw=-0.18 * math.sin(ph - 0.3))
        _turn_bone(rig_o.pose.bones["Tail"], yaw=-0.28 * math.sin(ph - 1.1))
        _turn_bone(rig_o.pose.bones["TailTip"], yaw=-0.38 * math.sin(ph - 1.8))
        for leg, off in (("ForeL", 0.0), ("HindR", 0.35), ("ForeR", math.pi), ("HindL", math.pi + 0.35)):
            sw = math.sin(ph + off)
            lift = max(0.0, math.cos(ph + off))
            s = -1.0 if leg.endswith("L") else 1.0
            _turn_bone(rig_o.pose.bones[leg], roll=s * 0.22 * lift, yaw=-0.42 * sw * (1.0 if leg.endswith("L") else -1.0))

    def _sal_hit(rig_o, f, n, _c):
        e = _c1_impulse(f / float(n), 0.24)
        _shift_bone(rig_o, rig_o.pose.bones["Body"], (-0.035 * e, -0.04 * e, -0.015 * e))
        _turn_bone(rig_o.pose.bones["Body"], yaw=0.18 * e, roll=0.08 * e)
        _turn_bone(rig_o.pose.bones["Head"], pitch=0.14 * e, yaw=-0.26 * e)
        _turn_bone(rig_o.pose.bones["Tail"], yaw=-0.35 * e)
        _turn_bone(rig_o.pose.bones["TailTip"], yaw=-0.42 * e)

    def _sal_death(rig_o, f, n, _c):
        u = _sm(f / float(n))
        _shift_bone(rig_o, rig_o.pose.bones["Body"], (0.03 * u, 0.0, -0.075 * u))
        _turn_bone(rig_o.pose.bones["Body"], roll=0.22 * u, yaw=0.08 * u)
        _turn_bone(rig_o.pose.bones["Neck"], pitch=0.06 * u, yaw=0.14 * u)
        _turn_bone(rig_o.pose.bones["Head"], pitch=0.08 * u, roll=-0.12 * u, yaw=0.18 * u)
        _turn_bone(rig_o.pose.bones["Tail"], yaw=0.38 * u)
        _turn_bone(rig_o.pose.bones["TailTip"], yaw=0.44 * u)
        for leg, sr in (("ForeL", -0.25), ("HindL", -0.25), ("ForeR", 0.20), ("HindR", 0.20)):
            _turn_bone(rig_o.pose.bones[leg], roll=sr * u)

    _bake_clip(rig, "Idle", 48, _sal_idle, fps=24, loop=True)
    _bake_clip(rig, "Crawl", 28, _sal_crawl, fps=24, loop=True)
    _bake_clip(rig, "Hit", 10, _sal_hit, fps=24, loop=False)
    _bake_clip(rig, "Death", 18, _sal_death, fps=24, loop=False)

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", (0.0, -0.02, 0.24), (0.24, 0.66, 0.21)),
        ("HitZone_Head", "Head", (0.0, 0.78, 0.26), (0.19, 0.29, 0.17)),
        ("HitZone_Legs_ForeL", "ForeL", (0.26, 0.42, 0.12), (0.09, 0.13, 0.14)),
        ("HitZone_Legs_ForeR", "ForeR", (-0.26, 0.42, 0.12), (0.09, 0.13, 0.14)),
        ("HitZone_Legs_HindL", "HindL", (0.26, -0.26, 0.12), (0.09, 0.13, 0.14)),
        ("HitZone_Legs_HindR", "HindR", (-0.26, -0.26, 0.12), (0.09, 0.13, 0.14)),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)

    return _export_cave_glb(
        out_path, rig,
        [("Idle", 49 / 24.0), ("Crawl", 29 / 24.0), ("Hit", 11 / 24.0), ("Death", 19 / 24.0)],
        expected_hitzones=6,
    )


# ==============================================================================
# GROUP B (6-10): 30 FPS FULL PREHISTORIC V2 STANDALONE / DEN CAVE WILDLIFE
# ==============================================================================

def build_cave_bear_alpha(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.07
    palette = {
        "coat": (0.36, 0.24, 0.17),
        "back": (0.22, 0.14, 0.10),
        "belly": (0.48, 0.34, 0.24),
        "accent": (0.68, 0.52, 0.37),
        "dark": (0.16, 0.12, 0.10),
        "bone": (0.90, 0.85, 0.74),
        "nose": (0.09, 0.08, 0.08),
        "inner_ear": (0.46, 0.28, 0.23),
        "brow": (0.26, 0.17, 0.12),
        "eye": (0.94, 0.56, 0.08),
    }
    mats = _build_cave_materials(palette)

    def _s(p):
        return (p[0] * sc, p[1] * sc, p[2] * sc)

    bones = wv2._quadruped_bones_21(
        hip_z=1.08 * sc, chest_z=1.20 * sc,
        neck_base=_s((0.0, 0.64, 1.24)), head_base=_s((0.0, 0.96, 1.32)), muzzle=_s((0.0, 1.42, 1.24)),
        jaw_head=_s((0.0, 1.00, 1.16)), jaw_tail=_s((0.0, 1.36, 1.11)),
        ear_base=_s((0.24, 0.94, 1.46)), ear_tip=_s((0.35, 0.90, 1.60)),
        tail_pts=[_s((0.0, -1.04, 1.14)), _s((0.0, -1.24, 1.04)), _s((0.0, -1.32, 0.94))],
        fore_pts=[_s((0.39, 0.56, 1.10)), _s((0.41, 0.50, 0.62)), _s((0.41, 0.56, 0.24)), _s((0.42, 0.68, 0.0))],
        hind_pts=[_s((0.37, -0.72, 1.06)), _s((0.39, -0.58, 0.60)), _s((0.39, -0.78, 0.24)), _s((0.40, -0.68, 0.0))],
    )
    rig = fv2.build_quadruped_rig("CaveBearAlpha", bones)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -1.06 * sc, 1.08 * sc, 0.27 * sc, 0.29 * sc),
        (0.0, -0.72 * sc, 1.12 * sc, 0.45 * sc, 0.49 * sc),
        (0.0, -0.25 * sc, 1.12 * sc, 0.51 * sc, 0.55 * sc),
        (0.0, 0.24 * sc, 1.18 * sc, 0.55 * sc, 0.62 * sc),
        (0.0, 0.62 * sc, 1.29 * sc, 0.54 * sc, 0.61 * sc),
        (0.0, 0.88 * sc, 1.32 * sc, 0.37 * sc, 0.41 * sc),
        (0.0, 1.08 * sc, 1.32 * sc, 0.32 * sc, 0.33 * sc),
        (0.0, 1.28 * sc, 1.26 * sc, 0.20 * sc, 0.19 * sc),
        (0.0, 1.46 * sc, 1.22 * sc, 0.135 * sc, 0.125 * sc),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.7, "Chest": 0.3},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.072, belly_drop=0.09, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    fm.sculpt_tube([_s((0.0, 1.24, 1.26)) + (0.18, 0.13), _s((0.0, 1.44, 1.22)) + (0.13, 0.11)], "accent", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([_s((0.0, 1.44, 1.25)) + (0.095, 0.085), _s((0.0, 1.54, 1.22)) + (0.07, 0.06)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([_s((0.0, 1.02, 1.15)) + (0.19, 0.095), _s((0.0, 1.38, 1.12)) + (0.11, 0.065)], "accent", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)
    fm.sculpt_fur_tuft(_s((0.0, 0.72, 0.96)), _s((0.0, 0.62, 0.66)), 0.26, "accent", {"Chest": 0.8, "Neck": 0.2}, thick=0.09)
    fm.sculpt_fur_tuft(_s((0.0, 0.58, 1.88)), _s((0.0, 0.40, 2.06)), 0.18, "back", {"Chest": 0.85, "Neck": 0.15}, thick=0.08)

    for sx_scar in (-1.0, 1.0):
        for dy, dz in [(0.42, 1.26), (0.30, 1.20), (0.18, 1.14)]:
            fm.sculpt_tube(
                [
                    _s((sx_scar * 0.44, dy + 0.10, dz + 0.06)) + (0.032, 0.018),
                    _s((sx_scar * 0.50, dy, dz)) + (0.036, 0.022),
                    _s((sx_scar * 0.46, dy - 0.12, dz - 0.06)) + (0.028, 0.016),
                ],
                "accent", [{"Chest": 1.0}] * 3, segs=6,
            )

    fm.sculpt_tube([_s((0.0, -1.04, 1.14)) + (0.105, 0.105), _s((0.0, -1.24, 1.04)) + (0.08, 0.08), _s((0.0, -1.32, 0.94)) + (0.038, 0.038)], "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_curved_horn([_s((sx * 0.085, 1.34, 1.18)), _s((sx * 0.082, 1.35, 1.08))], [0.024, 0.005], "bone", "Head", segs=5)
        fm.sculpt_ear(_s((sx * 0.23, 0.94, 1.44)), _s((sx * 0.35, 0.90, 1.60)), 0.105, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.04)
        fm.sculpt_eye(_s((sx * 0.21, 1.18, 1.34)), 0.046, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_fur_tuft(_s((sx * 0.28, 0.76, 1.24)), _s((sx * 0.45, 0.52, 0.98)), 0.15, "back", {"Neck": 0.5, "Chest": 0.5}, thick=0.065)

        fm.sculpt_limb(
            _s((sx * 0.39, 0.56, 1.10)), _s((sx * 0.41, 0.50, 0.62)), _s((sx * 0.41, 0.56, 0.24)), _s((sx * 0.42, 0.68, 0.05)),
            (0.255, 0.19, 0.16, 0.185), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            _s((sx * 0.37, -0.72, 1.06)), _s((sx * 0.39, -0.58, 0.60)), _s((sx * 0.39, -0.78, 0.24)), _s((sx * 0.40, -0.68, 0.05)),
            (0.275, 0.19, 0.16, 0.185), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("CaveBearAlphaMesh", rig, max_ao_dist=0.95, ground_ao_height=0.38)
    _bake_clip(rig, "Idle-loop", 64, _make_ik_quad_idle(amp_breath=0.02, scan_yaw=0.08, jaw_open=-0.06, tail_wag=0.08, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    _bake_clip(rig, "Walk-loop", 36, _make_ik_quad_gait(stride=0.94, lift=0.20, stance=0.68, heavy=True, z_drop=-0.13, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    _bake_clip(rig, "Run-loop", 24, _make_ik_quad_gait(stride=1.22, lift=0.26, stance=0.56, heavy=True, fast=True, z_drop=-0.16, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    fv2.add_action(rig, "Swipe", 22, wv2._bear_anim_swipe, loop=False)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.20, heavy=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.12 * sc, half_width=0.55 * sc, leg_len=1.10 * sc)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "cave_bear_alpha")

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", _s((0.0, -0.05, 1.16)), _s((0.58, 1.06, 0.60))),
        ("HitZone_Head", "Head", _s((0.0, 1.18, 1.26)), _s((0.35, 0.43, 0.35))),
        ("HitZone_Legs_FL", "Fore.L", _s((0.41, 0.56, 0.56)), _s((0.23, 0.25, 0.58))),
        ("HitZone_Legs_FR", "Fore.R", _s((-0.41, 0.56, 0.56)), _s((0.23, 0.25, 0.58))),
        ("HitZone_Legs_HL", "Hind.L", _s((0.39, -0.70, 0.54)), _s((0.23, 0.27, 0.56))),
        ("HitZone_Legs_HR", "Hind.R", _s((-0.39, -0.70, 0.54)), _s((0.23, 0.27, 0.56))),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)

    return _export_cave_glb(
        out_path, rig,
        [("Idle-loop", None), ("Walk-loop", None), ("Run-loop", None), ("Swipe", None), ("Hit", None), ("Death", None)],
        expected_hitzones=6,
    )


def build_cave_lion_alpha(out_path: Path) -> tuple[int, int]:
    sc = 1.14
    palette = {
        "coat": (0.60, 0.41, 0.21),
        "back": (0.31, 0.19, 0.095),
        "belly": (0.82, 0.72, 0.53),
        "accent": (0.42, 0.27, 0.14),
        "dark": (0.09, 0.075, 0.065),
        "bone": (0.94, 0.90, 0.78),
        "nose": (0.12, 0.08, 0.08),
        "inner_ear": (0.48, 0.30, 0.24),
        "brow": (0.24, 0.14, 0.07),
        "eye": (0.96, 0.58, 0.08),
    }
    rig, mesh_obj = _build_cave_lion_geometry("CaveLionAlpha", sc, palette, is_alpha=True)

    def _snarl(t: float):
        if t < 0.32:
            u = _sm(t / 0.32)
            coil, strike, jaw = u, 0.0, -0.74 * u
        elif t < 0.62:
            u = _sm((t - 0.32) / 0.30)
            coil, strike, jaw = 1.0 - 0.7 * u, u, -0.74 + 0.42 * u
        else:
            u = _sm((t - 0.62) / 0.38)
            coil, strike, jaw = 0.3 * (1.0 - u), 1.0 - u, -0.32 * (1.0 - u)
        turns = {
            "Body": (-0.22 * coil + 0.12 * strike, 0.0, -0.14 * strike),
            "Chest": (0.28 * coil - 0.14 * strike, 0.0, -0.18 * strike),
            "Neck": (-0.18 * coil + 0.16 * strike, 0.0, 0.14 * strike),
            "Head": (0.20 * coil + 0.06 * strike, 0.0, 0.16 * strike),
            "Jaw": (jaw, 0.0, 0.0),
            "Ear.L": (-0.48 * max(coil, strike), 0.0, 0.08),
            "Ear.R": (-0.48 * max(coil, strike), 0.0, -0.08),
            "Fore.R": (0.85 * strike - 0.32 * coil, 0.0, 0.42 * strike),
            "LowerFore.R": (-0.52 * coil - 0.20 * strike, 0.0, 0.0),
            "Fore.L": (-0.30 * coil + 0.18 * strike, 0.0, 0.0),
            "LowerFore.L": (-0.42 * coil, 0.0, 0.0),
            "Hind.L": (-0.32 * strike, 0.0, 0.0),
            "Hind.R": (-0.32 * strike, 0.0, 0.0),
            "Tail": (-0.24 * max(coil, strike), 0.0, 0.35 * math.sin(t * math.tau)),
            "Tail2": (-0.18 * max(coil, strike), 0.0, 0.42 * math.sin(t * math.tau - 0.6)),
        }
        return turns, (0.0, -0.14 * coil + 0.36 * strike, -0.16 * coil + 0.10 * math.sin(strike * math.pi))

    _bake_clip(rig, "Idle-loop", 60, _make_ik_quad_idle(amp_breath=0.018, scan_yaw=0.11, jaw_open=-0.06, tail_wag=0.18, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    _bake_clip(rig, "Walk-loop", 32, _make_ik_quad_gait(stride=0.76, lift=0.15, stance=0.70, heavy=False, z_drop=-0.11, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    _bake_clip(rig, "Run-loop", 20, _make_ik_quad_gait(stride=1.06, lift=0.24, stance=0.58, heavy=False, fast=True, z_drop=-0.15, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    fv2.add_action(rig, "Snarl", 26, _snarl, loop=False)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.08, heavy=False)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.02 * sc, half_width=0.36 * sc, leg_len=1.02 * sc)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "cave_lion_alpha")

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", (0.0, -0.04 * sc, 1.04 * sc), (0.38 * sc, 0.96 * sc, 0.40 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.08 * sc, 1.20 * sc), (0.28 * sc, 0.36 * sc, 0.32 * sc)),
        ("HitZone_Legs_FL", "Fore.L", (0.30 * sc, 0.50 * sc, 0.52 * sc), (0.16, 0.18, 0.54 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.30 * sc, 0.50 * sc, 0.52 * sc), (0.16, 0.18, 0.54 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.28 * sc, -0.66 * sc, 0.50 * sc), (0.16, 0.20, 0.52 * sc)),
        ("HitZone_Legs_HR", "Hind.R", (-0.28 * sc, -0.66 * sc, 0.50 * sc), (0.16, 0.20, 0.52 * sc)),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)

    return _export_cave_glb(
        out_path, rig,
        [("Idle-loop", None), ("Walk-loop", None), ("Run-loop", None), ("Snarl", None), ("Hit", None), ("Death", None)],
        expected_hitzones=6,
    )


def build_cave_hyena_den(out_path: Path) -> tuple[int, int]:
    sc = 1.06
    palette = {
        "coat": (0.46, 0.32, 0.20),
        "back": (0.16, 0.11, 0.08),
        "belly": (0.66, 0.54, 0.38),
        "accent": (0.60, 0.36, 0.24),
        "dark": (0.10, 0.075, 0.065),
        "bone": (0.93, 0.88, 0.75),
        "nose": (0.05, 0.045, 0.045),
        "inner_ear": (0.40, 0.22, 0.19),
        "brow": (0.14, 0.10, 0.07),
        "eye": (0.94, 0.52, 0.08),
    }
    rig, mesh_obj = _build_cave_hyena_geometry("CaveHyenaDen", sc, palette, is_den=True)

    def _den_snap(t: float):
        if t < 0.32:
            u = _sm(t / 0.32)
            crouch, lunge, jaw = u, 0.0, -0.66 * u
        elif t < 0.56:
            u = _sm((t - 0.32) / 0.24)
            crouch, lunge, jaw = 1.0 - 0.8 * u, u, -0.66 + 0.62 * u
        else:
            u = _sm((t - 0.56) / 0.44)
            crouch, lunge, jaw = 0.2 * (1.0 - u), 1.0 - u, -0.04 * (1.0 - u)
        turns = {
            "Body": (-0.12 * crouch + 0.10 * lunge, 0.0, 0.0),
            "Chest": (0.18 * crouch - 0.16 * lunge, 0.0, 0.0),
            "Neck": (-0.10 * crouch + 0.22 * lunge, 0.0, 0.0),
            "Head": (0.18 * crouch - 0.14 * lunge, 0.0, 0.0),
            "Jaw": (jaw, 0.0, 0.0),
            "Ear.L": (-0.36 * max(crouch, lunge), 0.0, 0.06),
            "Ear.R": (-0.36 * max(crouch, lunge), 0.0, -0.06),
            "Fore.L": (0.42 * lunge - 0.22 * crouch, 0.0, 0.0),
            "LowerFore.L": (-0.42 * crouch, 0.0, 0.0),
            "Fore.R": (0.40 * lunge - 0.22 * crouch, 0.0, 0.0),
            "LowerFore.R": (-0.42 * crouch, 0.0, 0.0),
            "Hind.L": (-0.28 * lunge, 0.0, 0.0),
            "Hind.R": (-0.28 * lunge, 0.0, 0.0),
            "Tail": (-0.20 * lunge, 0.0, 0.16 * math.sin(t * math.tau)),
        }
        return turns, (0.0, -0.14 * crouch + 0.36 * lunge, -0.09 * crouch + 0.06 * math.sin(lunge * math.pi))

    _bake_clip(rig, "Idle-loop", 60, _make_ik_quad_idle(amp_breath=0.016, scan_yaw=0.14, jaw_open=-0.08, tail_wag=0.20, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    _bake_clip(rig, "Walk-loop", 32, _make_ik_quad_gait(stride=0.58, lift=0.13, stance=0.70, heavy=False, z_drop=-0.085, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    _bake_clip(rig, "Run-loop", 20, _make_ik_quad_gait(stride=0.82, lift=0.19, stance=0.56, heavy=False, fast=True, z_drop=-0.125, has_ears=True), fps=30, loop=True, leg_bones=GROUP_B_LEGS)
    fv2.add_action(rig, "Snap", 20, _den_snap, loop=False)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=0.95, heavy=False)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.76 * sc, half_width=0.26 * sc, leg_len=0.78 * sc)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "cave_hyena_den")

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", (0.0, -0.02 * sc, 0.80 * sc), (0.30 * sc, 0.62 * sc, 0.35 * sc)),
        ("HitZone_Head", "Head", (0.0, 0.86 * sc, 0.94 * sc), (0.22 * sc, 0.30 * sc, 0.24 * sc)),
        ("HitZone_Legs_FL", "Fore.L", (0.20 * sc, 0.40 * sc, 0.43 * sc), (0.13, 0.15, 0.45 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.20 * sc, 0.40 * sc, 0.43 * sc), (0.13, 0.15, 0.45 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.17 * sc, -0.52 * sc, 0.35 * sc), (0.13, 0.16, 0.37 * sc)),
        ("HitZone_Legs_HR", "Hind.R", (-0.17 * sc, -0.52 * sc, 0.35 * sc), (0.13, 0.16, 0.37 * sc)),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)

    return _export_cave_glb(
        out_path, rig,
        [("Idle-loop", None), ("Walk-loop", None), ("Run-loop", None), ("Snap", None), ("Hit", None), ("Death", None)],
        expected_hitzones=6,
    )


def build_giant_cave_bat(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.05
    z0 = 0.95
    palette = {
        "coat": (0.26, 0.20, 0.19),
        "back": (0.13, 0.10, 0.11),
        "belly": (0.42, 0.34, 0.29),
        "accent": (0.54, 0.42, 0.35),
        "dark": (0.08, 0.07, 0.08),
        "bone": (0.94, 0.89, 0.78),
        "nose": (0.26, 0.16, 0.17),
        "inner_ear": (0.48, 0.26, 0.26),
        "brow": (0.14, 0.11, 0.11),
        "eye": (0.96, 0.54, 0.08),
    }
    mats = _build_cave_materials(palette, {"wing": ((0.20, 0.13, 0.15), 0.74, 0.08)})

    bone_defs = [
        ("Body", None, (0.0, -0.14 * sc, z0), (0.0, 0.20 * sc, z0 + 0.02)),
        ("Head", "Body", (0.0, 0.22 * sc, z0 + 0.03), (0.0, 0.52 * sc, z0 + 0.02)),
        ("Jaw", "Head", (0.0, 0.34 * sc, z0 - 0.04), (0.0, 0.52 * sc, z0 - 0.04)),
        ("Ear.L", "Head", (0.085 * sc, 0.34 * sc, z0 + 0.14), (0.22 * sc, 0.28 * sc, z0 + 0.38)),
        ("Ear.R", "Head", (-0.085 * sc, 0.34 * sc, z0 + 0.14), (-0.22 * sc, 0.28 * sc, z0 + 0.38)),
        ("WingL", "Body", (0.14 * sc, 0.08 * sc, z0 + 0.03), (0.46 * sc, 0.14 * sc, z0 + 0.08)),
        ("WingTipL", "WingL", (0.46 * sc, 0.14 * sc, z0 + 0.08), (0.86 * sc, -0.02 * sc, z0 + 0.04)),
        ("WingR", "Body", (-0.14 * sc, 0.08 * sc, z0 + 0.03), (-0.46 * sc, 0.14 * sc, z0 + 0.08)),
        ("WingTipR", "WingR", (-0.46 * sc, 0.14 * sc, z0 + 0.08), (-0.86 * sc, -0.02 * sc, z0 + 0.04)),
        ("LegL", "Body", (0.08 * sc, -0.22 * sc, z0 - 0.05), (0.09 * sc, -0.46 * sc, z0 - 0.14)),
        ("LegR", "Body", (-0.08 * sc, -0.22 * sc, z0 - 0.05), (-0.09 * sc, -0.46 * sc, z0 - 0.14)),
        ("Tail", "Body", (0.0, -0.26 * sc, z0 - 0.04), (0.0, -0.50 * sc, z0 - 0.10)),
    ]
    rig = fv2.build_quadruped_rig("GiantCaveBat", bone_defs)
    fm = fv2.FaunaMesh(mats)
    _sculpt_bat_body_and_wings(fm, sc, z0, has_extra_bones=True)
    fm.build_skinned_mesh("GiantCaveBatMesh", rig, max_ao_dist=0.55, ground_ao_height=0.05)

    def _bat_idle(f, n):
        ph = (f / float(n)) * math.tau
        beat = math.sin(ph)
        up = math.cos(ph)
        return (
            math.radians(5.0 * beat), 0.0,
            math.radians(38.0 * beat), math.radians(10.0 + 9.0 * up),
            math.radians(14.0 - 24.0 * max(0.0, -beat)), math.radians(16.0 * math.sin(ph - 0.4)),
            math.radians(14.0), -0.06 * up, 0.0,
        )

    def _bat_swoop(f, n):
        t = f / float(n)
        # WingL/WingR track preserves rhythmic beat for extract_cave_clips.gd while diving forward
        ph = t * math.tau
        if t < 0.30:
            u = _sm(t / 0.30)
            return math.radians(18 * u), 0.0, math.radians(-48 * u), math.radians(12 * u), math.radians(8 * u), math.radians(-16 * u), math.radians(20 * u), 0.08 * u, 0.0
        if t < 0.62:
            u = _sm((t - 0.30) / 0.32)
            return math.radians(18 - 40 * u), 0.0, math.radians(-48 + 78 * u), math.radians(12 + 32 * u), math.radians(8 + 26 * u), math.radians(-16 + 34 * u), math.radians(-22 * u), -0.18 * u, 0.0
        u = _sm((t - 0.62) / 0.38)
        return math.radians(-22 * (1 - u)), 0.0, math.radians(30 * (1 - u)), math.radians(44 * (1 - u)), math.radians(34 * (1 - u)), math.radians(18 * (1 - u)), math.radians(-22 * (1 - u)), -0.18 * (1 - u), 0.0

    def _bat_hit(f, n):
        e = _c1_impulse(f / float(n), 0.25)
        return math.radians(16 * e), math.radians(-26 * e), math.radians(-38 * e), math.radians(26 * e), math.radians(30 * e), math.radians(-18 * e), math.radians(14 * e), -0.08 * e, math.radians(18 * e)

    def _bat_death(f, n):
        t = f / float(n)
        u = _sm(t)
        beat = math.sin(t * math.tau * 1.5) * (1.0 - u)
        return math.radians(8 * u), math.radians(76 * u), math.radians(52 * beat - 22 * u), math.radians(54 * u), math.radians(66 * u), math.radians(-24 * u), math.radians(-10 * u), -0.74 * u, math.radians(22 * u)

    _animate_bat(rig, "Idle-loop", 24, _bat_idle, fps=30, loop=True, has_extra_bones=True)
    _animate_bat(rig, "Swoop", 24, _bat_swoop, fps=30, loop=False, has_extra_bones=True)
    _animate_bat(rig, "Hit", 16, _bat_hit, fps=30, loop=False, has_extra_bones=True)
    _animate_bat(rig, "Death", 28, _bat_death, fps=30, loop=False, has_extra_bones=True)

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", (0.0, 0.0, z0), (0.20, 0.34, 0.20)),
        ("HitZone_Head", "Head", (0.0, 0.38 * sc, z0 + 0.02), (0.14, 0.18, 0.15)),
        ("HitZone_Legs_WL", "WingL", (0.48 * sc, 0.04, z0 + 0.04), (0.34, 0.24, 0.10)),
        ("HitZone_Legs_WR", "WingR", (-0.48 * sc, 0.04, z0 + 0.04), (0.34, 0.24, 0.10)),
        ("HitZone_Legs_HL", "LegL", (0.09 * sc, -0.34 * sc, z0 - 0.10), (0.09, 0.14, 0.10)),
        ("HitZone_Legs_HR", "LegR", (-0.09 * sc, -0.34 * sc, z0 - 0.10), (0.09, 0.14, 0.10)),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)

    return _export_cave_glb(
        out_path, rig,
        [("Idle-loop", None), ("Swoop", None), ("Hit", None), ("Death", None)],
        expected_hitzones=6,
    )


def build_blind_cave_salamander(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.04
    mats = _salamander_palette_and_mats()

    def _s(p):
        return (p[0] * sc, p[1] * sc, p[2] * sc)

    bone_defs = [
        ("Body", None, _s((0.0, -0.34, 0.24)), _s((0.0, -0.02, 0.25))),
        ("Chest", "Body", _s((0.0, -0.02, 0.25)), _s((0.0, 0.42, 0.27))),
        ("Neck", "Chest", _s((0.0, 0.42, 0.27)), _s((0.0, 0.64, 0.28))),
        ("Head", "Neck", _s((0.0, 0.64, 0.28)), _s((0.0, 1.04, 0.23))),
        ("Jaw", "Head", _s((0.0, 0.64, 0.22)), _s((0.0, 1.00, 0.19))),
        ("Tail", "Body", _s((0.0, -0.54, 0.22)), _s((0.0, -0.88, 0.20))),
        ("Tail2", "Tail", _s((0.0, -0.88, 0.20)), _s((0.0, -1.18, 0.19))),
        ("Tail3", "Tail2", _s((0.0, -1.18, 0.19)), _s((0.0, -1.44, 0.18))),
    ]
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        bone_defs.extend([
            (f"Fore.{side}", "Chest", _s((sx * 0.18, 0.36, 0.22)), _s((sx * 0.32, 0.38, 0.14))),
            (f"LowerFore.{side}", f"Fore.{side}", _s((sx * 0.32, 0.38, 0.14)), _s((sx * 0.34, 0.44, 0.06))),
            (f"FootFore.{side}", f"LowerFore.{side}", _s((sx * 0.34, 0.44, 0.06)), _s((sx * 0.37, 0.52, 0.01))),
            (f"Hind.{side}", "Body", _s((sx * 0.17, -0.32, 0.21)), _s((sx * 0.32, -0.28, 0.13))),
            (f"LowerHind.{side}", f"Hind.{side}", _s((sx * 0.32, -0.28, 0.13)), _s((sx * 0.34, -0.34, 0.06))),
            (f"FootHind.{side}", f"LowerHind.{side}", _s((sx * 0.34, -0.34, 0.06)), _s((sx * 0.37, -0.26, 0.01))),
        ])

    rig = fv2.build_quadruped_rig("BlindCaveSalamander", bone_defs)
    fm = fv2.FaunaMesh(mats)
    _sculpt_salamander_mesh(fm, sc, has_21_bones=True)
    mesh_obj = fm.build_skinned_mesh("BlindCaveSalamanderMesh", rig, max_ao_dist=0.55, ground_ao_height=0.16)

    s_idle, s_walk, _ = wv2._make_gaits(walk_amp=0.42, run_amp=0.65, heavy=False, gallop=False, crawler=True, neck_nod=0.02)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=0.65, heavy=False, low_crawler=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.33 * sc, half_width=0.22 * sc, leg_len=0.28 * sc, has_tail3=True, low_crawler=True)
    fv2.add_action(rig, "Idle", 64, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 32, s_walk, loop=True)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "blind_cave_salamander", low_crawler=True)

    for hz, bname, pos, ext in [
        ("HitZone_Body", "Body", _s((0.0, -0.02, 0.24)), _s((0.24, 0.66, 0.21))),
        ("HitZone_Head", "Head", _s((0.0, 0.80, 0.26)), _s((0.20, 0.30, 0.17))),
        ("HitZone_Legs_FL", "Fore.L", _s((0.27, 0.42, 0.12)), _s((0.10, 0.14, 0.14))),
        ("HitZone_Legs_FR", "Fore.R", _s((-0.27, 0.42, 0.12)), _s((0.10, 0.14, 0.14))),
        ("HitZone_Legs_HL", "Hind.L", _s((0.27, -0.28, 0.12)), _s((0.10, 0.14, 0.14))),
        ("HitZone_Legs_HR", "Hind.R", _s((-0.27, -0.28, 0.12)), _s((0.10, 0.14, 0.14))),
    ]:
        _add_cave_probe_or_hitzone(rig, hz, bname, pos, ext)

    return _export_cave_glb(
        out_path, rig,
        [("Idle-loop", None), ("Walk-loop", None), ("Hit", None), ("Death", None)],
        expected_hitzones=6,
    )


# ==============================================================================
# DRIVER
# ==============================================================================

BUILDERS = [
    ("hollow_jaw_brown_bear", "hollow_jaw_brown_bear.glb", build_hollow_jaw_brown_bear),
    ("hollow_jaw_cave_lion", "hollow_jaw_cave_lion.glb", build_hollow_jaw_cave_lion),
    ("hollow_jaw_cave_hyena", "hollow_jaw_cave_hyena.glb", build_hollow_jaw_cave_hyena),
    ("hollow_jaw_giant_bat", "hollow_jaw_giant_bat.glb", build_hollow_jaw_giant_bat),
    ("hollow_jaw_cave_salamander", "hollow_jaw_cave_salamander.glb", build_hollow_jaw_cave_salamander),
    ("cave_bear_alpha", "cave_bear_alpha.glb", build_cave_bear_alpha),
    ("cave_lion_alpha", "cave_lion_alpha.glb", build_cave_lion_alpha),
    ("cave_hyena_den", "cave_hyena_den.glb", build_cave_hyena_den),
    ("giant_cave_bat", "giant_cave_bat.glb", build_giant_cave_bat),
    ("blind_cave_salamander", "blind_cave_salamander.glb", build_blind_cave_salamander),
]


def main() -> None:
    only = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}

    print("=== Generating Prehistoric V2 Cave & Shrine Wildlife (10 GLBs) ===")
    total_kb = 0
    for slug, rel, fn in BUILDERS:
        if only is not None and slug not in only:
            continue
        out = OUT_DIR / rel
        tris, kb = fn(out)
        total_kb += kb
        print(f"  [OK] {rel:34s} | {tris:5d} tris | {kb:4d} KB")
    print(f"=== Completed Cave & Shrine V2 batch ({total_kb / 1024.0:.2f} MB) ===")


if __name__ == "__main__":
    main()
