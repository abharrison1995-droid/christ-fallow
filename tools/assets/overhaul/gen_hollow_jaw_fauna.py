"""Rebuild the four Hollow Jaw wildlife imports from their approved Phase 4 skins."""

import argparse
import math
from pathlib import Path
import struct
import sys
from tempfile import TemporaryDirectory

import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, str(Path(__file__).resolve().parent))
from gen_hollow_jaw_bear import FPS, make_controls


ROOT = Path(__file__).resolve().parents[3]
SOURCES = ROOT / "assets/models/cave/wildlife"
CREATURES = {
    "lion": ("cave_lion_alpha", "hollow_jaw_cave_lion"),
    "hyena": ("cave_hyena_den", "hollow_jaw_cave_hyena"),
    "bat": ("giant_cave_bat", "hollow_jaw_giant_bat"),
    "salamander": ("blind_cave_salamander", "hollow_jaw_cave_salamander"),
}

# Coordinates are Blender world metres, before the bat's final scene scale. Keyframes
# give time, body translation and pitch, striking forepaw displacement, and head pitch.
POUNCE = (
    (0, (0, 0, 0), 0, (0, 0, 0), 0),
    (8, (0.025, -0.18, -0.20), -5, (-0.04, -0.13, 0.11), -6),
    (14, (0.06, -0.24, -0.23), -6, (-0.06, -0.12, 0.28), -10),
    (18, (0.04, 0.25, -0.18), 6, (0.11, 0.60, 0.62), 8),
    (20, (-0.01, 0.47, -0.21), 4, (0.33, 0.91, 0.68), 7),
    (22, (-0.04, 0.42, -0.22), -5, (0.52, 0.83, 0.46), 1),
    (30, (-0.02, 0.15, -0.20), -9, (0.09, 0.20, 0.04), 2),
    (37, (0, 0, 0), 0, (0, 0, 0), 0),
)
SNAP = (
    (0, (0, 0, 0), 0, (0, 0, 0), 0),
    (7, (0, -0.09, -0.10), 6, (0, 0, 0), 14),
    (11, (0, -0.17, -0.14), 9, (0, 0, 0), 19),
    (14, (0, 0.26, -0.11), -3, (0, 0.06, 0.04), 2),
    (16, (0, 0.35, -0.14), -3, (0, 0.13, 0.05), 4),
    (18, (0, 0.24, -0.16), -2, (0, 0.11, 0.02), 6),
    (23, (0, -0.04, -0.09), 2, (0, 0, 0), 5),
    (29, (0, 0, 0), 0, (0, 0, 0), 0),
)
SWOOP = (
    # Frame, body pitch, stroke angle, sweep back, talon lift.
    (0, 0, 0, 0, 0), (4, 10, -28, 10, 16), (8, 22, 72, 13, 25),
    (12, -24, -17, 45, -10), (16, -10, 4, 52, -25),
    (19, -3, -12, 41, -23), (25, 22, 41, 12, 18), (30, 6, 0, 5, 0),
)


def interpolate(keys, frame):
    for start, end in zip(keys, keys[1:]):
        if frame <= end[0]:
            blend = (frame - start[0]) / (end[0] - start[0])
            blend = blend * blend * (3.0 - 2.0 * blend)
            return [Vector(a).lerp(Vector(b), blend) if isinstance(a, tuple) else a + (b - a) * blend
                    for a, b in zip(start[1:], end[1:])]
    raise ValueError(frame)


def source_rig(name):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    source = SOURCES / (name + ".glb")
    with TemporaryDirectory() as scratch:
        if name == "giant_cave_bat":
            # The approved source's header excludes its 8-byte BIN chunk header.
            # Blender validates the header while Godot accepted the original file.
            data = bytearray(source.read_bytes())
            struct.pack_into("<I", data, 8, len(data))
            source = Path(scratch) / source.name
            source.write_bytes(data)
        bpy.ops.import_scene.gltf(filepath=str(source))
    rig = next(obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE")
    rig.animation_data_clear()
    rig.animation_data_create()
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    for child in list(rig.children):
        if child.name.startswith(("HitZone_", "OldScar_")):
            bpy.data.objects.remove(child, do_unlink=True)
    reset(rig)
    return rig


def reset(rig):
    rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.rotation_mode = "QUATERNION"
        bone.matrix_basis = Matrix.Identity(4)
    bpy.context.view_layer.update()


def prepare_predator_rig(rig, lion):
    # glTF stores joint transforms but never bone lengths. The importer guesses
    # those lengths, while Blender solves IK at the lower bone's display tail.
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    bones = rig.data.edit_bones
    for leg in ("ForeL", "ForeR", "HindL", "HindR"):
        upper = bones[f"Upper_{leg}"]
        lower = bones[f"Lower_{leg}"]
        upper.tail = lower.head
        lower.tail = bones[f"Foot_{leg}"].head
    if lion:
        # The source tail bone begins at the muzzle. Move its pivot to the
        # leading cross section of the weighted tail mesh on the rump.
        tail = bones["Tail"]
        anchor = rig.matrix_world.inverted() @ Vector((0, -0.98, 1.23))
        displacement = anchor - tail.head
        tail.head += displacement
        tail.tail += displacement
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.update()


def turn(bone, pitch=0.0, roll=0.0, yaw=0.0):
    rest = bone.bone.matrix_local.to_quaternion()
    tilt = Quaternion((0, 1, 0), math.radians(roll))
    twist = Quaternion((0, 0, 1), math.radians(yaw))
    nod = Quaternion((1, 0, 0), math.radians(pitch))
    bone.rotation_quaternion = rest.inverted() @ twist @ tilt @ nod @ rest


def shift(rig, bone, offset):
    rest = (rig.matrix_world @ bone.bone.matrix_local).to_3x3()
    bone.location = rest.inverted() @ Vector(offset)


def bake(rig, name, frames, pose, grounded=False):
    reset(rig)
    controls = make_controls(rig) if grounded else {}
    samples = []
    for frame in range(frames + 1):
        pose(rig, frame, controls)
        bpy.context.view_layer.update()
        evaluated = rig.evaluated_get(bpy.context.evaluated_depsgraph_get())
        samples.append({bone.name: bone.matrix.copy() for bone in evaluated.pose.bones})
    for leg, (target, _, constraint, rotation) in controls.items():
        rig.pose.bones[f"Lower_{leg}"].constraints.remove(constraint)
        rig.pose.bones[f"Foot_{leg}"].constraints.remove(rotation)
        bpy.data.objects.remove(target, do_unlink=True)
    action = bpy.data.actions.new(name)
    rig.animation_data.action = action
    previous = {}
    for frame, matrices in enumerate(samples):
        for bone in rig.pose.bones:
            if bone.parent is None:
                basis = bone.bone.convert_local_to_pose(matrices[bone.name], bone.bone.matrix_local, invert=True)
            else:
                basis = bone.bone.convert_local_to_pose(
                    matrices[bone.name], bone.bone.matrix_local, invert=True,
                    parent_matrix=matrices[bone.parent.name], parent_matrix_local=bone.parent.bone.matrix_local,
                )
            bone.location, rotation, bone.scale = basis.decompose()
            if bone.name in previous:
                rotation.make_compatible(previous[bone.name])
            previous[bone.name] = rotation.copy()
            bone.rotation_quaternion = rotation
            for prop in ("location", "rotation_quaternion", "scale"):
                bone.keyframe_insert(data_path=prop, frame=frame + 1, group=bone.name)
    for curve in action.layers[0].strips[0].channelbag(action.slots[0]).fcurves:
        for key in curve.keyframe_points:
            key.interpolation = "LINEAR"
    return action


def ankle(controls, leg, displacement, angle=0.0):
    target, rest, _, _ = controls[leg]
    target.matrix_world = Matrix.Translation(Vector(displacement)) @ rest
    target.rotation_mode = "QUATERNION"
    rotation = angle if isinstance(angle, Quaternion) else Quaternion((1, 0, 0), math.radians(angle))
    target.rotation_quaternion = rotation @ rest.to_quaternion()


def predator_gait(lion, fast):
    frames = 18 if fast else FPS
    stance = (0.58 if lion else 0.55) if fast else 0.70
    stride = (1.26 if lion else 0.91) if fast else (0.80 if lion else 0.58)
    lift = (0.25 if lion else 0.18) if fast else (0.14 if lion else 0.12)
    phases = {"HindL": 0.0, "ForeL": 0.21, "HindR": 0.5, "ForeR": 0.71}
    if fast and not lion:
        phases = {"HindL": 0.0, "ForeR": 0.035, "HindR": 0.5, "ForeL": 0.535}

    def pose(rig, frame, controls):
        cycle = frame / frames
        wave = math.sin(cycle * math.tau)
        beat = math.cos(cycle * 2.0 * math.tau)
        body = rig.pose.bones["Body"]
        shift(rig, body, (wave * 0.023, 0, -stride * 0.18 + 0.022 * beat))
        turn(body, pitch=beat * (3.4 if lion else 2.2), roll=wave * 2.2)
        turn(rig.pose.bones["Neck"], yaw=-4.5 * wave)
        turn(rig.pose.bones["Tail"], yaw=wave * (13.0 if lion else 9.0))
        for leg, offset in phases.items():
            phase = (cycle + offset) % 1.0
            if phase < stance:
                ankle(controls, leg, (0, stride * (0.5 - phase / stance), 0))
            else:
                swing = (phase - stance) / (1.0 - stance)
                advance = swing * swing * (3.0 - 2.0 * swing)
                air = math.sin(math.pi * swing)
                ankle(controls, leg, (0, stride * (advance - 0.5), lift * air), -15.0 * air)

    return frames, pose


def predator_idle(rig, frame, controls):
    phase = frame / 48 * math.tau
    breath = math.sin(phase)
    shift(rig, rig.pose.bones["Body"], (0.013 * breath, 0, -0.024 + breath * 0.019))
    turn(rig.pose.bones["Neck"], yaw=2.5 * breath)
    turn(rig.pose.bones["Tail"], yaw=9.0 * math.sin(phase + 1.3))


def predator_attack(keys, lion):
    def pose(rig, frame, controls):
        body_at, pitch, paw, head_pitch = interpolate(keys, frame)
        body = rig.pose.bones["Body"]
        shift(rig, body, body_at)
        turn(body, pitch=pitch, roll=-11.0 * paw.x, yaw=14.0 * paw.x)
        turn(rig.pose.bones["Neck"], pitch=head_pitch * 0.5)
        turn(rig.pose.bones["Head"], pitch=head_pitch)
        turn(rig.pose.bones["Tail"], yaw=28.0 * paw.x, pitch=-pitch * 1.8)
        ankle(controls, "ForeR", paw, pitch * 2.0)
        ankle(controls, "ForeL", (0.0, max(0.0, body_at.y) * 0.48, max(0.0, paw.z) * 0.28))
        if lion:
            mouth = math.sin(math.pi * min(1.0, frame / 27)) ** 2
            turn(rig.pose.bones["Jaw"], pitch=23.0 * mouth)

    return pose


def predator_flinch(rig, frame, controls):
    pulse = math.sin(math.pi * frame / 10) ** 2
    body = rig.pose.bones["Body"]
    shift(rig, body, (-0.065 * pulse, -0.105 * pulse, -0.06 * pulse))
    turn(body, yaw=6.0 * pulse, roll=5.0 * pulse)
    turn(rig.pose.bones["Head"], pitch=17.0 * pulse)


def predator_death(lion):
    def pose(rig, frame, controls):
        age = frame / 20.0
        fall = max(0.0, (age - 0.18) / 0.82)
        fall = fall * fall * (3.0 - 2.0 * fall)
        body = rig.pose.bones["Body"]
        displacement = Vector((-0.23 * fall, -0.07 * age, (-0.84 if lion else -0.34) * fall - 0.09 * age))
        tilt = Quaternion((0, 1, 0), math.radians(-87.0 * fall))
        pivot = rig.matrix_world @ body.bone.head_local
        shift(rig, body, displacement)
        turn(body, roll=-87.0 * fall, pitch=9.0 * fall)
        turn(rig.pose.bones["Neck"], pitch=-14.0 * fall)
        turn(rig.pose.bones["Head"], yaw=12.0 * fall)
        for leg, (_, rest, _, _) in controls.items():
            anchored = rest.translation
            folded = pivot + displacement + tilt @ (anchored - pivot) * (1.0 - 0.29 * fall)
            folded.z = max(folded.z, 0.12)
            ankle(controls, leg, folded - anchored, tilt)

    return pose


def bat_pose(rig, pitch, stroke, sweep, claws, roll=0.0):
    turn(rig.pose.bones["Body"], pitch=pitch, roll=roll)
    turn(rig.pose.bones["Head"], pitch=-pitch * 0.62)
    turn(rig.pose.bones["WingL"], roll=-stroke, yaw=-sweep)
    turn(rig.pose.bones["WingR"], roll=stroke, yaw=sweep)
    turn(rig.pose.bones["LegL"], pitch=claws)
    turn(rig.pose.bones["LegR"], pitch=claws)
    turn(rig.pose.bones["Tail"], pitch=claws * 0.4)


def bat_flight(rig, frame, controls):
    phase = frame / 18.0 * math.tau
    beat = math.sin(phase)
    shift(rig, rig.pose.bones["Body"], (0, 0, -0.045 * math.cos(phase)))
    bat_pose(rig, 4.0 * beat, 38.0 * beat, 14.0 + 9.0 * math.cos(phase), 14.0)


def bat_swoop(rig, frame, controls):
    bat_pose(rig, *interpolate(SWOOP, frame))


def bat_ward(rig, frame, controls):
    weight = math.sin(math.pi * frame / 20) ** 2
    beat = math.sin(frame / 20.0 * math.tau * 2)
    bat_pose(rig, 29.0 * weight, 62.0 * beat * weight, 28.0 * weight, 26.0 * weight, 24.0 * weight)


def bat_flinch(rig, frame, controls):
    weight = math.sin(math.pi * frame / 10) ** 2
    bat_pose(rig, 10.0 * weight, -34.0 * weight, 22.0 * weight, 9.0 * weight, -20.0 * weight)


def bat_death(rig, frame, controls):
    weight = min(1.0, frame / 20)
    beat = math.sin(weight * math.tau * 2) * (1.0 - weight)
    bat_pose(rig, 3.0 * weight, 67.0 * beat - 21.0 * weight, 55.0 * weight, -9.0 * weight, 68.0 * weight)


def salamander_pose(moving):
    def pose(rig, frame, controls):
        phase = frame / (28 if moving else 48) * math.tau
        wave = math.sin(phase)
        shift(rig, rig.pose.bones["Body"], (0.020 * wave, 0, 0.008 * math.cos(phase)))
        turn(rig.pose.bones["Body"], yaw=(6.0 if moving else 2.0) * wave)
        turn(rig.pose.bones["Head"], yaw=-10.0 * wave, pitch=4.0 * math.cos(phase))
        turn(rig.pose.bones["Tail"], yaw=15.0 * math.sin(phase - 1.25))
        turn(rig.pose.bones["TailTip"], yaw=22.0 * math.sin(phase - 1.9))
        if moving:
            for leg, offset in (("ForeL", 0), ("HindR", 0.35), ("ForeR", math.pi), ("HindL", math.pi + 0.35)):
                swing = math.sin(phase + offset)
                lift = max(0.0, math.cos(phase + offset))
                turn(rig.pose.bones[leg], pitch=-24.0 * swing, roll=14.0 * lift * (1 if leg.endswith("R") else -1))

    return pose


def salamander_flinch(rig, frame, controls):
    pulse = math.sin(math.pi * frame / 10) ** 2
    turn(rig.pose.bones["Body"], yaw=9.0 * pulse)
    turn(rig.pose.bones["Tail"], yaw=28.0 * pulse)


def salamander_death(rig, frame, controls):
    weight = frame / 18.0
    shift(rig, rig.pose.bones["Body"], (0.025 * weight, 0, -0.045 * weight))
    turn(rig.pose.bones["Body"], roll=17.0 * weight)
    turn(rig.pose.bones["Tail"], yaw=29.0 * weight)
    turn(rig.pose.bones["TailTip"], yaw=29.0 * weight)


def attach(rig, name, bone, position, dimensions=None):
    # Godot 4.3 drops glTF empties immediately parented to a skin joint.
    bpy.ops.mesh.primitive_cube_add(size=1, location=position)
    marker = bpy.context.object
    marker.name = ("CaveProbe_" if dimensions is None else "HitZone_") + name
    marker.scale = dimensions or (0.01, 0.01, 0.01)
    bpy.context.view_layer.update()
    world = marker.matrix_world.copy()
    marker.parent = rig
    marker.parent_type = "BONE"
    marker.parent_bone = bone
    marker.matrix_world = world


def predator_markers(rig, lion):
    torso = ((0, -0.26, 1.25), (0.91, 1.57, 0.80)) if lion else ((0, 0.01, 0.70), (0.59, 1.17, 0.66))
    head = ((0, 1.28, 1.55), (0.49, 0.70, 0.43)) if lion else ((0, 0.79, 0.94), (0.43, 0.57, 0.45))
    attach(rig, "Body", "Body", *torso)
    attach(rig, "Head", "Head", *head)
    for leg in ("ForeL", "ForeR", "HindL", "HindR"):
        shin = f"Lower_{leg}"
        upper = rig.matrix_world @ rig.data.bones[shin].head_local
        lower = rig.matrix_world @ rig.data.bones[f"Foot_{leg}"].head_local
        attach(rig, "Legs_" + leg, shin, (upper + lower) * 0.5, (0.25, 0.32, abs(upper.z - lower.z) + 0.29))
    if lion:
        paw = rig.matrix_world @ rig.data.bones["Foot_ForeR"].head_local
        attach(rig, "StrikeTip", "Foot_ForeR", paw + Vector((0, 0.24, -0.095)))
    else:
        attach(rig, "StrikeTip", "Head", (0, 1.04, 0.89))


def export(rig, out, actions):
    for action in actions:
        track = rig.animation_data.nla_tracks.new()
        track.name = action.name
        track.strips.new(action.name, 1, action)
        track.mute = True
    bpy.ops.object.select_all(action="DESELECT")
    for obj in [rig, *rig.children]:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(out), export_format="GLB", use_selection=True,
                             export_animations=True, export_animation_mode="NLA_TRACKS",
                             export_optimize_animation_size=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", required=True, type=Path)
    parser.add_argument("--creature", choices=tuple(CREATURES), help="Rebuild a single creature")
    opt = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    opt.out_dir.mkdir(parents=True, exist_ok=True)
    for kind, (source, filename) in CREATURES.items():
        if opt.creature is not None and kind != opt.creature:
            continue
        rig = source_rig(source)
        if kind in ("lion", "hyena"):
            lion = kind == "lion"
            keys = POUNCE if lion else SNAP
            prepare_predator_rig(rig, lion)
            actions = [
                bake(rig, "Idle", 48, predator_idle, True),
                bake(rig, "GroundedWalk", *predator_gait(lion, False), True),
                bake(rig, "GroundedRun", *predator_gait(lion, True), True),
                bake(rig, "Pounce" if lion else "Snap", keys[-1][0], predator_attack(keys, lion), True),
                bake(rig, "Hit", 10, predator_flinch, True),
                bake(rig, "Death", 20, predator_death(lion), True),
            ]
            reset(rig)
            predator_markers(rig, lion)
        elif kind == "bat":
            actions = [bake(rig, "FlightLoop", 18, bat_flight), bake(rig, "Swoop", 30, bat_swoop),
                       bake(rig, "TorchRecoil", 20, bat_ward), bake(rig, "Hit", 10, bat_flinch),
                       bake(rig, "Death", 20, bat_death)]
            reset(rig)
            attach(rig, "Body", "Body", (0, 0.01, 0.85), (0.37, 0.66, 0.40))
            attach(rig, "Head", "Head", (0, 0.38, 0.98), (0.25, 0.35, 0.29))
            for side, sign in (("L", 1), ("R", -1)):
                attach(rig, "Legs_Wing" + side, "Wing" + side, (sign * 0.41, -0.13, 0.97), (0.50, 0.52, 0.14))
                attach(rig, "ClearanceWing" + side, "Wing" + side, (sign * 0.66, -0.07, 0.96))
            attach(rig, "StrikeTip", "Head", (0, 0.54, 0.89))
            rig.scale *= 1.35
            rig.location.z -= 1.13
        else:
            actions = [bake(rig, "Idle", 48, salamander_pose(False)), bake(rig, "Crawl", 28, salamander_pose(True)),
                       bake(rig, "Hit", 10, salamander_flinch), bake(rig, "Death", 18, salamander_death)]
            reset(rig)
            attach(rig, "Body", "Body", (0, 0.0, 0.27), (0.48, 1.32, 0.43))
            attach(rig, "Head", "Head", (0, 0.70, 0.34), (0.39, 0.58, 0.35))
            for side, sign in (("L", 1), ("R", -1)):
                attach(rig, "Legs_Fore" + side, "Fore" + side, (sign * 0.22, 0.26, 0.15), (0.17, 0.26, 0.28))
                attach(rig, "Legs_Hind" + side, "Hind" + side, (sign * 0.22, -0.35, 0.15), (0.17, 0.26, 0.28))
        export(rig, opt.out_dir / (filename + ".glb"), actions)


if __name__ == "__main__":
    main()
