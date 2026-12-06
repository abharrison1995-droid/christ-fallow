"""Bake the Hollow Jaw boss gait, swipe, flinch and death onto the approved brown bear skin."""

import argparse
import math
from pathlib import Path
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector


FPS = 24
LEGS = {"HindL": 0.0, "ForeL": 0.22, "HindR": 0.5, "ForeR": 0.72}
STANCE = 0.68
STRIDE = 1.16
BOSS_SCALE = 1.25
# Each row is frame, striking ankle offset, body offset, body roll, body yaw, body pitch (nose up).
# The swipe follows the chieftain's spear sequence: a readable windup that rears back and raises the paw
# (frames 0-15, held at the peak), a committed sweep (15-18), contact as the paw crosses the centerline
# (frames 18-21 in the cave controller), and a heavy recovery back to the planted stance (21-36).
SWIPE_FRAMES = 36
SWIPE = (
    (0, (0, 0, 0), (0, 0, 0), 0, 0, 0),
    (6, (-0.24, 0.02, 0.42), (0.05, -0.14, 0.10), -3, 5, 6),
    (12, (-0.44, 0.22, 1.18), (0.08, -0.24, 0.24), -7, 11, 15),
    (15, (-0.46, 0.26, 1.24), (0.08, -0.24, 0.26), -8, 12, 16),
    (18, (-0.14, 0.70, 0.86), (0.03, 0.10, 0.04), -2, 4, 4),
    (20, (0.34, 0.92, 0.58), (-0.03, 0.28, -0.14), 6, -7, -3),
    (22, (0.60, 0.70, 0.40), (0.0, 0.22, -0.16), 10, -13, -4),
    (28, (0.30, 0.34, 0.18), (0.03, 0.10, -0.10), 5, -6, -1),
    (SWIPE_FRAMES, (0, 0, 0), (0, 0, 0), 0, 0, 0),
)
# A short flinch: body offset, roll and yaw. The feet stay planted.
HIT_FRAMES = 10
HIT = (
    (0, (0, 0, 0), 0, 0),
    (3, (0.03, -0.14, 0.05), 5, -6),
    (6, (0.0, -0.06, -0.03), -2, 2),
    (HIT_FRAMES, (0, 0, 0), 0, 0),
)
# The collapse fits inside the cave's 0.9 s authored death window and holds its last pose.
DEATH_FRAMES = 20
REST = {}


def args():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", required=True, type=Path)
    return parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])


def load_bear():
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    root = Path(__file__).resolve().parents[3]
    source = root / "assets/models/wildlife/regional/sunbough_forest/brown_bear.glb"
    bpy.ops.import_scene.gltf(filepath=str(source))
    rig = next(obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE")
    skin = next(obj for obj in rig.children if obj.type == "MESH")
    idle = bpy.data.actions["Idle"]
    rig.animation_data.action = None
    for track in list(rig.animation_data.nla_tracks):
        rig.animation_data.nla_tracks.remove(track)
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
        bone.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    return rig, skin, idle


def make_controls(rig):
    controls = {}
    for leg in LEGS:
        ankle = rig.data.bones[f"Foot_{leg}"]
        # Scale is applied to the entire creature after baking the poses.
        rest = rig.matrix_world @ ankle.matrix_local
        target = bpy.data.objects.new(f"Ankle target {leg}", None)
        bpy.context.collection.objects.link(target)
        target.matrix_world = rest
        ik = rig.pose.bones[f"Lower_{leg}"].constraints.new("IK")
        ik.target = target
        ik.chain_count = 2
        ik.use_stretch = False
        ik.iterations = 80
        paw = rig.pose.bones[f"Foot_{leg}"].constraints.new("COPY_ROTATION")
        paw.target = target
        controls[leg] = (target, rest, ik, paw)
    return controls


def gait(frame):
    cycle = frame / FPS
    feet = {}
    for leg, offset in LEGS.items():
        phase = (cycle + offset) % 1.0
        if phase < STANCE:
            feet[leg] = (Vector((0, STRIDE * (0.5 - phase / STANCE), 0)), 0.0)
        else:
            swing = (phase - STANCE) / (1.0 - STANCE)
            advance = swing * swing * (3.0 - 2.0 * swing)
            lift = math.sin(math.pi * swing)
            feet[leg] = (Vector((0, STRIDE * (advance - 0.5), 0.215 * lift)), -0.16 * lift)
    bob = math.cos(cycle * 4.0 * math.pi)
    body = Vector((0.026 * math.sin(cycle * math.tau), 0, -0.143 + 0.018 * bob))
    return body, 2.25 * math.sin(cycle * math.tau), 1.35 * math.cos(cycle * math.tau), feet


def swipe(frame):
    for start, end in zip(SWIPE, SWIPE[1:]):
        if frame <= end[0]:
            blend = (frame - start[0]) / (end[0] - start[0])
            blend = blend * blend * (3.0 - 2.0 * blend)
            paw = Vector(start[1]).lerp(Vector(end[1]), blend)
            body = Vector(start[2]).lerp(Vector(end[2]), blend)
            roll = start[3] + (end[3] - start[3]) * blend
            yaw = start[4] + (end[4] - start[4]) * blend
            pitch = start[5] + (end[5] - start[5]) * blend
            feet = {leg: (Vector((0, 0, 0)), 0.0) for leg in LEGS}
            feet["ForeR"] = (paw, -0.45 * math.sin(min(1, frame / 26) * math.pi))
            # Rearing lifts the planted fore paw a little so the front of the body can rise.
            feet["ForeL"] = (Vector((0, 0.05, 0.16)) * (pitch / 16.0 if pitch > 0 else 0.0), 0.0)
            return body, roll, yaw, feet, pitch
    raise ValueError(frame)


def flinch(frame):
    for start, end in zip(HIT, HIT[1:]):
        if frame <= end[0]:
            blend = (frame - start[0]) / (end[0] - start[0])
            blend = blend * blend * (3.0 - 2.0 * blend)
            body = Vector(start[1]).lerp(Vector(end[1]), blend)
            return body, start[2] + (end[2] - start[2]) * blend, start[3] + (end[3] - start[3]) * blend,                 {leg: (Vector((0, 0, 0)), 0.0) for leg in LEGS}
    raise ValueError(frame)


def death(frame):
    """Sag, then roll onto the left flank. The legs travel with the body and fold toward it."""
    t = min(1.0, frame / DEATH_FRAMES)
    sag = min(1.0, t / 0.35)
    fall = max(0.0, (t - 0.25) / 0.75)
    fall = fall * fall * (3.0 - 2.0 * fall)
    roll = -84.0 * fall
    body = Vector((-0.30 * fall, -0.05 * sag, -0.16 * sag - 0.50 * fall))
    turn = Quaternion((0, 1, 0), math.radians(roll))
    pivot = REST["pivot"]
    feet = {}
    for leg in LEGS:
        rest = REST[leg]
        moved = pivot + body + turn @ (rest - pivot)
        folded = moved.lerp(pivot + body, 0.22 * fall + 0.10 * sag)
        feet[leg] = (folded - rest, turn @ Quaternion((1, 0, 0), 0.5 * fall))
    return body, roll, 0.0, feet


def bake(rig, name, frames, pose):
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    rig.animation_data.action = None
    bpy.context.view_layer.update()
    controls = make_controls(rig)
    body = rig.pose.bones["Body"]
    rest_basis = body.bone.matrix_local.to_quaternion()
    samples = []
    for frame in range(frames + 1):
        displacement, roll, yaw, feet, *extra = pose(frame)
        body.location = rest_basis.inverted() @ displacement
        tilt = Quaternion((0, 1, 0), math.radians(roll))
        turn = Quaternion((0, 0, 1), math.radians(yaw))
        nod = Quaternion((1, 0, 0), math.radians(extra[0] if extra else 0.0))
        body.rotation_quaternion = rest_basis.inverted() @ turn @ tilt @ nod @ rest_basis
        if name == "Swipe":
            # The jaw opens through the windup and roars at the commit.
            mouth = math.sin(math.pi * min(1.0, frame / 22)) ** 2
            rig.pose.bones["Jaw"].rotation_quaternion = Quaternion((1, 0, 0), -0.30 * mouth)
        elif name == "Death":
            rig.pose.bones["Jaw"].rotation_quaternion = Quaternion((1, 0, 0), -0.16 * min(1.0, frame / DEATH_FRAMES))
        for leg, (target, rest, _, _) in controls.items():
            shift, pitch = feet[leg]
            target.matrix_world = Matrix.Translation(shift) @ rest
            target.rotation_mode = "QUATERNION"
            turn = pitch if isinstance(pitch, Quaternion) else Quaternion((1, 0, 0), pitch)
            target.rotation_quaternion = turn @ rest.to_quaternion()
        bpy.context.view_layer.update()
        evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        samples.append({bone.name: bone.matrix.copy() for bone in evaluated.pose.bones})

    for leg, (target, _, ik, paws) in controls.items():
        rig.pose.bones[f"Lower_{leg}"].constraints.remove(ik)
        rig.pose.bones[f"Foot_{leg}"].constraints.remove(paws)
        bpy.data.objects.remove(target, do_unlink=True)

    action = bpy.data.actions.new(name)
    rig.animation_data.action = action
    previous = {}
    for frame, matrices in enumerate(samples):
        for bone in rig.pose.bones:
            transform = matrices[bone.name]
            parent_options = {}
            if bone.parent:
                parent_options = {"parent_matrix": matrices[bone.parent.name], "parent_matrix_local": bone.parent.bone.matrix_local}
            basis = bone.bone.convert_local_to_pose(transform, bone.bone.matrix_local, invert=True, **parent_options)
            location, rotation, scale = basis.decompose()
            if bone.name in previous:
                rotation.make_compatible(previous[bone.name])
            previous[bone.name] = rotation.copy()
            bone.location, bone.rotation_quaternion, bone.scale = location, rotation, scale
            for prop in ("location", "rotation_quaternion", "scale"):
                bone.keyframe_insert(data_path=prop, frame=frame + 1, group=bone.name)
    bag = action.layers[0].strips[0].channelbag(action.slots[0])
    for curve in bag.fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"
    return action


def hit_zones(rig):
    zones = [("Body", "Body", (0, -0.22, 1.12), (0.95, 1.64, 0.96)),
             ("Head", "Head", (0, 1.06, 1.28), (0.61, 0.95, 0.70))]
    for leg in LEGS:
        shin = rig.data.bones[f"Lower_{leg}"]
        at = (shin.head_local + rig.data.bones[f"Foot_{leg}"].head_local) * 0.5
        zones.append((f"Legs_{leg}", f"Lower_{leg}", at, (0.28, 0.34, 0.53)))
    for name, bone, location, dims in zones:
        bpy.ops.mesh.primitive_cube_add(size=1, location=location)
        marker = bpy.context.object
        marker.name = "HitZone_" + name
        marker.scale = dims
        world = marker.matrix_world.copy()
        marker.parent = rig
        marker.parent_type = "BONE"
        marker.parent_bone = bone
        marker.matrix_world = world


def main():
    opt = args()
    opt.out_dir.mkdir(parents=True, exist_ok=True)
    bpy.context.scene.render.fps = FPS
    rig, skin, idle = load_bear()
    REST["pivot"] = (rig.matrix_world @ rig.data.bones["Body"].head_local).copy()
    for leg in LEGS:
        REST[leg] = (rig.matrix_world @ rig.data.bones[f"Foot_{leg}"].head_local).copy()
    walk = bake(rig, "GroundedWalk", FPS, gait)
    attack = bake(rig, "Swipe", SWIPE_FRAMES, swipe)
    hit = bake(rig, "Hit", HIT_FRAMES, flinch)
    fall = bake(rig, "Death", DEATH_FRAMES, death)
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()
    hit_zones(rig)
    rig.scale *= BOSS_SCALE
    for action in (idle, walk, attack, hit, fall):
        track = rig.animation_data.nla_tracks.new()
        track.name = action.name
        track.strips.new(action.name, 1, action)
        track.mute = True
    bpy.ops.object.select_all(action="DESELECT")
    for obj in [rig, skin, *rig.children]:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(opt.out_dir / "hollow_jaw_brown_bear.glb"),
                             export_format="GLB", use_selection=True, export_animations=True,
                             export_animation_mode="NLA_TRACKS", export_optimize_animation_size=True)


if __name__ == "__main__":
    main()
