"""Wave 7A Phase O0 Contract Alignment — Upgrade 10 Existing Live Wildlife GLBs:
  - Assets read from assets/models/wildlife/*.glb:
      cave_bear, deer, dire_wolf, mammoth, reedjaw, sabertooth, slateback_boar, tusked_boar,
      tyrannosaurus_sandjaw, velociraptor_embercrest
  - Outputs staged in captures/galleries/ga-wave6-o0-contracts/glbs/ (0 B added to assets/):
      * Preserves 100% of existing skeleton bone names & existing NLA clips (Bite/Swipe/Stomp/Pounce/etc.)
      * Auto-fits rigid unskinned 8-vert HitZone_Head, HitZone_Body, HitZone_Legs_* meshes (<= 32 verts, NO -col)
        from vertex-group bounds and parents directly to published bones (parent_type='BONE')
      * Synthesizes any missing Idle-loop, Walk-loop, Run-loop, Hit, and Death clips cleanly via NLA

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w7a_o0_live_wildlife.py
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

from generate_examples import box_part, export_gltf, reset, set_frames
import generate_tribesman_rig as human
import gen_w6_o0_a3_creatures_hitzones as w6_a3
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"
LIVE_DIR = bru.REPO_ROOT / "assets" / "models" / "wildlife"

LIVE_WILDLIFE = [
    "cave_bear",
    "deer",
    "dire_wolf",
    "mammoth",
    "reedjaw",
    "sabertooth",
    "slateback_boar",
    "tusked_boar",
    "tyrannosaurus_sandjaw",
    "velociraptor_embercrest",
]


def _vertex_bounds_for_bones(mesh_obj: bpy.types.Object, rig: bpy.types.Object, group_names: list[str], fallback_bones: list[str]) -> tuple[Vector, Vector]:
    vg_indices = {mesh_obj.vertex_groups[g].index for g in group_names if g in mesh_obj.vertex_groups}
    mw = mesh_obj.matrix_world
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    hits = 0
    for v in mesh_obj.data.vertices:
        wsum = sum(g.weight for g in v.groups if g.group in vg_indices)
        if wsum >= 0.25:
            wc = mw @ v.co
            mn.x, mn.y, mn.z = min(mn.x, wc.x), min(mn.y, wc.y), min(mn.z, wc.z)
            mx.x, mx.y, mx.z = max(mx.x, wc.x), max(mx.y, wc.y), max(mx.z, wc.z)
            hits += 1
    if hits == 0:
        rmw = rig.matrix_world
        for bname in fallback_bones:
            if bname in rig.data.bones:
                b = rig.data.bones[bname]
                for pt in (rmw @ b.head_local, rmw @ b.tail_local):
                    mn.x, mn.y, mn.z = min(mn.x, pt.x), min(mn.y, pt.y), min(mn.z, pt.z)
                    mx.x, mx.y, mx.z = max(mx.x, pt.x), max(mx.y, pt.y), max(mx.z, pt.z)
    if mn.x > 1e8:
        mn, mx = Vector((-0.25, -0.25, 0.0)), Vector((0.25, 0.25, 0.5))
    return mn, mx


def _bounds_to_box(mn: Vector, mx: Vector, pad: float = 0.06, min_dim: float = 0.18) -> tuple[tuple[float, float, float], tuple[float, float, float]]:
    ctr = (mn + mx) * 0.5
    sx = max(min_dim, (mx.x - mn.x) + pad)
    sy = max(min_dim, (mx.y - mn.y) + pad)
    sz = max(min_dim, (mx.z - mn.z) + pad)
    return (ctr.x, ctr.y, ctr.z), (sx, sy, sz)


def _clear_pose(rig: bpy.types.Object) -> None:
    if rig.animation_data:
        rig.animation_data.action = None
        rig.animation_data.use_nla = False
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)
        pb.scale = (1.0, 1.0, 1.0)
    bpy.context.view_layer.update()


def _pose_sample(clip_name: str, t: float, is_dino: bool, drop_h: float) -> tuple[dict[str, tuple[float, float, float]], float]:
    turns: dict[str, tuple[float, float, float]] = {}
    rise = 0.0
    if clip_name == "Idle-loop":
        ph = math.sin(t * math.tau)
        turns["Body"] = (0.03 * ph, 0.0, 0.02 * ph)
        turns["Head"] = (-0.05 * ph, 0.0, 0.06 * ph)
        turns["Tail"] = (0.04 * ph, 0.0, 0.12 * math.sin(t * math.tau))
        if is_dino:
            turns["Neck"] = (-0.04 * ph, 0.0, 0.0)
            turns["TailTip"] = (0.0, 0.0, -0.14 * math.sin(t * math.tau))
        rise = 0.02 * ph
    elif clip_name in ("Walk-loop", "Run-loop"):
        is_run = clip_name == "Run-loop"
        amp = 0.62 if is_run else 0.38
        ph = t * math.tau
        s = math.sin(ph)
        c = math.cos(ph)
        if is_dino:
            turns["Body"] = (0.10 if is_run else 0.04, 0.04 * s, 0.06 * c)
            turns["Neck"] = (-0.08 if is_run else -0.02, 0.0, -0.05 * c)
            turns["Head"] = (0.06, 0.0, 0.04 * c)
            turns["Tail"] = (-0.05, 0.0, -0.16 * s)
            turns["UpperHind.L"] = (amp * s, 0.0, 0.0)
            turns["UpperHind.R"] = (-amp * s, 0.0, 0.0)
            turns["LowerHind.L"] = (-0.35 * max(0.0, -c), 0.0, 0.0)
            turns["LowerHind.R"] = (-0.35 * max(0.0, c), 0.0, 0.0)
            rise = abs(s) * (0.12 if is_run else 0.06)
        else:
            turns["Body"] = (0.08 * s if is_run else 0.02 * s, 0.03 * c, 0.05 * c)
            turns["Head"] = (-0.08 * s, 0.0, -0.04 * c)
            turns["Tail"] = (0.08 * c, 0.0, 0.14 * s)
            turns["Fore.L"] = (amp * s, 0.0, 0.0)
            turns["Fore.R"] = (amp * (math.sin(ph + (0.35 if is_run else math.pi))), 0.0, 0.0)
            turns["Hind.L"] = (-amp * s if not is_run else -amp * math.sin(ph + 0.35), 0.0, 0.0)
            turns["Hind.R"] = (amp * s if not is_run else -amp * math.sin(ph + 0.7), 0.0, 0.0)
            rise = max(0.0, -c) * (0.14 if is_run else 0.05)
    elif clip_name == "Hit":
        fl = math.sin(min(1.0, t) * math.pi)
        turns["Body"] = (-0.24 * fl, 0.18 * fl, 0.12 * fl)
        turns["Head"] = (-0.36 * fl, 0.0, 0.24 * fl)
        turns["Jaw"] = (-0.28 * fl, 0.0, 0.0)
        turns["Tail"] = (0.20 * fl, 0.0, -0.28 * fl)
        for ln in ("Fore.L", "Fore.R", "Hind.L", "Hind.R", "UpperHind.L", "UpperHind.R"):
            turns[ln] = (-0.18 * fl, 0.0, 0.0)
        rise = 0.04 * fl
    elif clip_name == "Death":
        ease = 1.0 - (1.0 - min(1.0, t)) ** 2
        turns["Body"] = (0.12 * ease, 1.38 * ease, 0.15 * ease)
        turns["Head"] = (0.20 * ease, 0.38 * ease, -0.22 * ease)
        turns["Jaw"] = (-0.32 * ease, 0.0, 0.0)
        turns["Tail"] = (0.14 * ease, 0.22 * ease, -0.40 * ease)
        for ln in ("Fore.L", "Hind.L", "UpperHind.L"):
            turns[ln] = (-0.48 * ease, 0.42 * ease, 0.0)
        for ln in ("Fore.R", "Hind.R", "UpperHind.R"):
            turns[ln] = (-0.48 * ease, -0.42 * ease, 0.0)
        rise = -max(0.18, drop_h * 0.58) * ease
    return turns, rise


def _push_clip(rig: bpy.types.Object, clip_name: str, frames: int, loop: bool, is_dino: bool, drop_h: float) -> None:
    if rig.animation_data is None:
        rig.animation_data_create()
    action = bpy.data.actions.new(clip_name)
    action.use_cyclic = loop
    rig.animation_data.action = action
    step = 2 if frames >= 16 else 1
    for f in range(0, frames + 1, step):
        t = f / float(max(1, frames))
        turns, rise = _pose_sample(clip_name, t, is_dino, drop_h)
        for pb in rig.pose.bones:
            pb.rotation_mode = "QUATERNION"
            human.pose_rotation(pb, *turns.get(pb.name, (0.0, 0.0, 0.0)))
            pb.keyframe_insert(data_path="rotation_quaternion", frame=f + 1)
        if "Body" in rig.pose.bones:
            body = rig.pose.bones["Body"]
            body.location = body.bone.matrix_local.to_quaternion().inverted() @ Vector((0.0, 0.0, rise))
            body.keyframe_insert(data_path="location", frame=f + 1)
    human._finalize_action(rig, action)


def _upgrade_live_creature(stem: str, raw: Path, glbs: Path) -> None:
    reset()
    src_path = LIVE_DIR / f"{stem}.glb"
    bpy.ops.import_scene.gltf(filepath=str(src_path))
    bpy.context.view_layer.update()

    rig = next(o for o in bpy.data.objects if o.type == "ARMATURE")
    meshes = [o for o in bpy.data.objects if o.type == "MESH"]
    main_mesh = max(meshes, key=lambda m: len(m.data.vertices))
    bone_names = {b.name for b in rig.data.bones}
    is_dino = "UpperHind.L" in bone_names

    # Record existing NLA/Action clip names cleanly and clear any active override before measuring rest pose
    existing_clips: set[str] = set()
    if rig.animation_data:
        if rig.animation_data.action:
            existing_clips.add(rig.animation_data.action.name.split(".")[0])
        for trk in rig.animation_data.nla_tracks:
            for st in trk.strips:
                if st.action:
                    existing_clips.add(st.action.name.split(".")[0])
            trk.mute = True

    _clear_pose(rig)

    # Measure overall height for Death sink amplitude
    full_mn, full_mx = _vertex_bounds_for_bones(main_mesh, rig, list(bone_names), list(bone_names))
    drop_h = max(0.35, full_mx.z - full_mn.z)

    # Auto-fit HitZone_Head, HitZone_Body, and HitZone_Legs_* directly from vertex weights
    zm_head = w6_a3._make_zone_mat("Mat_HitZone_Head", (0.95, 0.74, 0.18, 0.42))
    zm_body = w6_a3._make_zone_mat("Mat_HitZone_Body", (0.24, 0.80, 0.38, 0.36))
    zm_legs = w6_a3._make_zone_mat("Mat_HitZone_Legs", (0.90, 0.22, 0.18, 0.40))

    h_mn, h_mx = _vertex_bounds_for_bones(main_mesh, rig, ["Head", "Jaw"], ["Head"])
    b_groups = ["Body", "Neck", "NeckTip"] if is_dino else ["Body"]
    b_mn, b_mx = _vertex_bounds_for_bones(main_mesh, rig, b_groups, ["Body"])

    hz_objs = []
    h_loc, h_sz = _bounds_to_box(h_mn, h_mx, pad=0.08, min_dim=0.22)
    b_loc, b_sz = _bounds_to_box(b_mn, b_mx, pad=0.08, min_dim=0.28)
    hz_objs.append(w6_a3._spawn_bone_hitzone("HitZone_Head", rig, "Head", h_loc, h_sz, zm_head))
    hz_objs.append(w6_a3._spawn_bone_hitzone("HitZone_Body", rig, "Body", b_loc, b_sz, zm_body))

    if is_dino:
        leg_specs = [
            ("HitZone_Legs_L", "UpperHind.L", ["UpperHind.L", "LowerHind.L", "FootHind.L"]),
            ("HitZone_Legs_R", "UpperHind.R", ["UpperHind.R", "LowerHind.R", "FootHind.R"]),
        ]
    else:
        leg_specs = [
            ("HitZone_Legs_FL", "Fore.L", ["Fore.L"]),
            ("HitZone_Legs_FR", "Fore.R", ["Fore.R"]),
            ("HitZone_Legs_HL", "Hind.L", ["Hind.L"]),
            ("HitZone_Legs_HR", "Hind.R", ["Hind.R"]),
        ]
    for hz_name, parent_bone, vg_list in leg_specs:
        l_mn, l_mx = _vertex_bounds_for_bones(main_mesh, rig, vg_list, [parent_bone])
        l_loc, l_sz = _bounds_to_box(l_mn, l_mx, pad=0.05, min_dim=0.16)
        hz_objs.append(w6_a3._spawn_bone_hitzone(hz_name, rig, parent_bone, l_loc, l_sz, zm_legs))

    # Synthesize any missing O0 clips cleanly while preserving existing clips
    set_frames()
    missing_specs = [
        ("Idle-loop", 48, True),
        ("Walk-loop", 24, True),
        ("Run-loop", 16, True),
        ("Hit", 12, False),
        ("Death", 24, False),
    ]
    for cname, frames, loop in missing_specs:
        if cname not in existing_clips:
            _push_clip(rig, cname, frames, loop, is_dino, drop_h)

    if rig.animation_data:
        for trk in rig.animation_data.nla_tracks:
            trk.mute = False
        rig.animation_data.use_nla = True
        rig.animation_data.action = None

    export_gltf(glbs / f"{stem}.glb", animated=True)

    # Verification renders: Idle HitZones, Action Pose Bone-Track, Death Pose (clean mesh)
    span = max(full_mx.x - full_mn.x, full_mx.y - full_mn.y, full_mx.z - full_mn.z, 1.4)
    tgt_z = max(0.32, (full_mn.z + full_mx.z) * 0.48)
    dist = span * 1.48
    bru.setup_render(width=420, height=315, samples=12)
    bru.add_gallery_lights_and_ground(ground_size=48.0)
    cam = bru.ensure_camera()

    # 1. Idle HitZones
    if rig.animation_data:
        for trk in rig.animation_data.nla_tracks:
            trk.mute = True
    _clear_pose(rig)
    bru.render_to_file(cam, (dist * 0.95, dist * 0.85, tgt_z + span * 0.45), (0.0, 0.0, tgt_z), raw / f"w7a_{stem}_hz_idle.png", lens=36.0)

    # 2. Action Pose Bone-Track (evaluate Walk-loop / Attack / Run-loop peak frame)
    atk_trk = None
    if rig.animation_data:
        for trk in rig.animation_data.nla_tracks:
            if any(k in trk.name for k in ("Bite", "Swipe", "Stomp", "Pounce", "Attack")):
                atk_trk = trk
                break
        if atk_trk:
            atk_trk.mute = False
            rig.animation_data.use_nla = True
            mid_f = int(max(2, (atk_trk.strips[0].frame_start + atk_trk.strips[0].frame_end) * 0.5))
            bpy.context.scene.frame_set(mid_f)
            bpy.context.view_layer.update()
        else:
            # Deer or fallback: evaluate Hit pose via direct sample
            _clear_pose(rig)
            turns, rise = _pose_sample("Hit", 0.5, is_dino, drop_h)
            for pb in rig.pose.bones:
                pb.rotation_mode = "QUATERNION"
                human.pose_rotation(pb, *turns.get(pb.name, (0.0, 0.0, 0.0)))
            if "Body" in rig.pose.bones:
                b = rig.pose.bones["Body"]
                b.location = b.bone.matrix_local.to_quaternion().inverted() @ Vector((0, 0, rise))
    bru.render_to_file(cam, (dist * 0.95, dist * 0.85, tgt_z + span * 0.45), (0.0, 0.0, tgt_z), raw / f"w7a_{stem}_hz_action.png", lens=36.0)

    # 3. Death Pose (clean mesh with HitZones hidden)
    for hz in hz_objs:
        hz.hide_render = True
    if rig.animation_data:
        for trk in rig.animation_data.nla_tracks:
            trk.mute = True
    _clear_pose(rig)
    turns, rise = _pose_sample("Death", 1.0, is_dino, drop_h)
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        human.pose_rotation(pb, *turns.get(pb.name, (0.0, 0.0, 0.0)))
    if "Body" in rig.pose.bones:
        b = rig.pose.bones["Body"]
        b.location = b.bone.matrix_local.to_quaternion().inverted() @ Vector((0, 0, rise))
    bru.render_to_file(cam, (dist * 1.0, dist * 1.0, tgt_z + span * 0.72), (0.0, 0.0, tgt_z * 0.45), raw / f"w7a_{stem}_death.png", lens=36.0)


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)
    for stem in LIVE_WILDLIFE:
        _upgrade_live_creature(stem, raw, glbs)
    print(f"Wave 7A (10 upgraded live wildlife GLBs with bone-parented HitZones) written to {glbs}")


if __name__ == "__main__":
    main()
