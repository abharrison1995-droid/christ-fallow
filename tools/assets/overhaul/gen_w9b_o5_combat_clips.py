"""Wave 9B — O5 Calibrated Combat Animation Clips (moves_o5_combat.glb).

Exports 9 combat/stamina/carry animation clips on the shared 17-bone TribesmanArmature
with bound Crag-Born mesh into captures/galleries/ga-wave9/glbs/moves_o5_combat.glb:
  1. SlashLeft            (one-shot, 13 frames @ 30 fps)
  2. SlashRight           (one-shot, 13 frames @ 30 fps)
  3. OverheadChop         (one-shot, 16 frames @ 30 fps)
  4. ForwardThrust        (one-shot, 14 frames @ 30 fps)
  5. GuardHold-loop       (loop,     30 frames @ 30 fps)
  6. ParryRecoil          (one-shot, 12 frames @ 30 fps)
  7. Stagger              (one-shot, 15 frames @ 30 fps)
  8. ExhaustedIdle-loop   (loop,     42 frames @ 30 fps)
  9. CarryHeavyWalk-loop  (loop,     24 frames @ 30 fps)

Also renders mid-action pose stills for every clip into captures/galleries/ga-wave9/raw/.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w9b_o5_combat_clips.py
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(HERE))

import blender_render_utils as bru  # noqa: E402
import generate_tribesman_rig as rig  # noqa: E402

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave9"
GLB_DIR = OUT_DIR / "glbs"
RAW_DIR = OUT_DIR / "raw"

CLIPS_SPEC = [
    ("SlashLeft", False, 13, 0.50, "Leftward forehand slash arc"),
    ("SlashRight", False, 13, 0.50, "Rightward backhand cut across chest"),
    ("OverheadChop", False, 16, 0.56, "High-windup vertical overhead smash"),
    ("ForwardThrust", False, 14, 0.50, "Anchored spear lunge + hip drive"),
    ("GuardHold-loop", True, 30, 0.25, "Raised buckler + braced shield stance"),
    ("ParryRecoil", False, 12, 0.35, "Sharp shield/weapon deflection snap"),
    ("Stagger", False, 15, 0.35, "Heavy knockback step + torso whip"),
    ("ExhaustedIdle-loop", True, 42, 0.25, "Hunched chest heaving + slack arms"),
    ("CarryHeavyWalk-loop", True, 24, 0.25, "Braced weighted stride carrying haul"),
]


def _set_clip_action(armature, name: str, cyclic: bool):
    act = bpy.data.actions.new(name)
    act.use_cyclic = cyclic
    armature.animation_data.action = act
    return act


def _build_o5_clips(armature) -> None:
    bones = armature.pose.bones
    hips = bones["Hips"]
    if not armature.animation_data:
        armature.animation_data_create()

    # 1 & 2. SlashLeft / SlashRight (13 frames each, windup -> snap strike -> follow-through)
    for clip_name, sgn in (("SlashLeft", 1.0), ("SlashRight", -1.0)):
        act = _set_clip_action(armature, clip_name, False)
        n = 13
        for i in range(n + 1):
            t = i / n
            if t < 0.32:
                k = -rig._smoothstep(t / 0.32)
            elif t < 0.58:
                k = rig._lerp(-1.0, 1.0, rig._smoothstep((t - 0.32) / 0.26))
            else:
                k = rig._lerp(1.0, 0.0, rig._smoothstep((t - 0.58) / 0.42))
            snap = math.exp(-((t - 0.50) / 0.14) ** 2)
            rig._reset_pose(armature)
            rig.pose_rotation(hips, pitch=0.14 * snap, twist=0.34 * sgn * k)
            rig.pose_rotation(bones["Spine"], pitch=0.12 * snap, twist=0.22 * sgn * k)
            rig.pose_rotation(bones["Chest"], pitch=0.20 * snap, twist=0.45 * sgn * k)
            rig.pose_rotation(bones["Head"], pitch=-0.06 * snap, twist=-0.30 * sgn * k)
            rig.pose_rotation(bones["UpperArm.R"], pitch=0.82 * snap + 0.35 * (1 - abs(k)), lean=-0.42 * sgn * k - 0.18, twist=-0.55 * sgn * k)
            rig.pose_rotation(bones["LowerArm.R"], pitch=0.95 - 0.45 * snap)
            rig.pose_rotation(bones["Hand.R"], pitch=0.25 * snap, twist=0.30 * sgn * k)
            rig.pose_rotation(bones["UpperArm.L"], pitch=0.32 + 0.12 * snap, lean=0.18, twist=-0.22)
            rig.pose_rotation(bones["LowerArm.L"], pitch=0.88)
            rig.pose_rotation(bones["UpperLeg.L"], pitch=0.34 * snap + 0.12)
            rig.pose_rotation(bones["LowerLeg.L"], pitch=-0.48 * snap - 0.12)
            rig.pose_rotation(bones["Foot.L"], pitch=0.14 * snap)
            rig.pose_rotation(bones["UpperLeg.R"], pitch=-0.28 * snap)
            rig.pose_rotation(bones["LowerLeg.R"], pitch=-0.20)
            rig._insert_frame(armature, hips, 0.04 * sgn * k, 0.10 * snap, -0.05 * snap, i + 1, 0.0)
        rig._finalize_action(armature, act)

    # 3. OverheadChop (16 frames, high raise -> explosive downward chop)
    act = _set_clip_action(armature, "OverheadChop", False)
    n = 16
    for i in range(n + 1):
        t = i / n
        if t < 0.42:
            u = rig._smoothstep(t / 0.42)
            lift = u
            slam = 0.0
        elif t < 0.64:
            u = rig._smoothstep((t - 0.42) / 0.22)
            lift = 1.0 - u
            slam = u
        else:
            u = rig._smoothstep((t - 0.64) / 0.36)
            lift = 0.0
            slam = 1.0 - u
        rig._reset_pose(armature)
        rig.pose_rotation(hips, pitch=0.26 * slam - 0.10 * lift, twist=-0.12 * lift + 0.18 * slam)
        rig.pose_rotation(bones["Spine"], pitch=0.30 * slam - 0.16 * lift)
        rig.pose_rotation(bones["Chest"], pitch=0.38 * slam - 0.22 * lift)
        rig.pose_rotation(bones["Head"], pitch=-0.18 * slam + 0.10 * lift)
        rig.pose_rotation(bones["UpperArm.R"], pitch=2.15 * lift - 0.55 * slam + 0.30, lean=-0.20 * lift)
        rig.pose_rotation(bones["LowerArm.R"], pitch=1.10 * lift + 0.35 * slam + 0.25)
        rig.pose_rotation(bones["UpperArm.L"], pitch=1.55 * lift + 0.18 * slam + 0.25, lean=0.14)
        rig.pose_rotation(bones["LowerArm.L"], pitch=0.95 * lift + 0.45)
        rig.pose_rotation(bones["UpperLeg.L"], pitch=0.40 * slam)
        rig.pose_rotation(bones["LowerLeg.L"], pitch=-0.56 * slam)
        rig.pose_rotation(bones["Foot.L"], pitch=0.18 * slam)
        rig.pose_rotation(bones["UpperLeg.R"], pitch=-0.26 * slam)
        rig.pose_rotation(bones["LowerLeg.R"], pitch=-0.24 * slam)
        rig._insert_frame(armature, hips, 0.0, 0.12 * slam - 0.04 * lift, 0.04 * lift - 0.09 * slam, i + 1, 0.0)
    rig._finalize_action(armature, act)

    # 4. ForwardThrust (14 frames, coiled draw-back -> straight lunge punch)
    act = _set_clip_action(armature, "ForwardThrust", False)
    n = 14
    for i in range(n + 1):
        t = i / n
        if t < 0.30:
            coil = rig._smoothstep(t / 0.30)
            lunge = 0.0
        elif t < 0.56:
            u = rig._smoothstep((t - 0.30) / 0.26)
            coil = 1.0 - u
            lunge = u
        else:
            u = rig._smoothstep((t - 0.56) / 0.44)
            coil = 0.0
            lunge = 1.0 - u
        rig._reset_pose(armature)
        rig.pose_rotation(hips, pitch=0.18 * lunge, twist=-0.38 * coil + 0.32 * lunge)
        rig.pose_rotation(bones["Chest"], pitch=0.20 * lunge, twist=-0.28 * coil + 0.30 * lunge)
        rig.pose_rotation(bones["Head"], pitch=-0.12 * lunge, twist=0.16 * coil - 0.18 * lunge)
        rig.pose_rotation(bones["UpperArm.R"], pitch=1.35 * lunge - 0.35 * coil + 0.20, lean=-0.10)
        rig.pose_rotation(bones["LowerArm.R"], pitch=1.20 * coil + 0.12 * lunge)
        rig.pose_rotation(bones["Hand.R"], pitch=-0.20 * lunge)
        rig.pose_rotation(bones["UpperArm.L"], pitch=0.45 * coil + 0.12 * lunge, lean=0.18)
        rig.pose_rotation(bones["LowerArm.L"], pitch=0.92)
        rig.pose_rotation(bones["UpperLeg.L"], pitch=0.52 * lunge)
        rig.pose_rotation(bones["LowerLeg.L"], pitch=-0.68 * lunge)
        rig.pose_rotation(bones["Foot.L"], pitch=0.18 * lunge)
        rig.pose_rotation(bones["UpperLeg.R"], pitch=-0.42 * lunge)
        rig.pose_rotation(bones["LowerLeg.R"], pitch=-0.18 * lunge)
        rig._insert_frame(armature, hips, 0.0, 0.22 * lunge - 0.06 * coil, -0.09 * lunge, i + 1, 0.0)
    rig._finalize_action(armature, act)

    # 5. GuardHold-loop (cyclic 30 frames)
    act = _set_clip_action(armature, "GuardHold-loop", True)
    n = 30
    for i in range(0, n + 1, 3):
        phase = math.tau * (i % n) / n
        breathe = math.sin(phase)
        rig._reset_pose(armature)
        rig.pose_rotation(hips, pitch=0.12, twist=-0.22)
        rig.pose_rotation(bones["Spine"], pitch=0.10 + 0.025 * breathe)
        rig.pose_rotation(bones["Chest"], pitch=0.14 + 0.03 * breathe, twist=-0.10)
        rig.pose_rotation(bones["Head"], pitch=-0.12, twist=0.22)
        rig.pose_rotation(bones["UpperArm.L"], pitch=0.82 + 0.03 * breathe, lean=-0.18, twist=-0.42)
        rig.pose_rotation(bones["LowerArm.L"], pitch=1.18 + 0.03 * breathe)
        rig.pose_rotation(bones["UpperArm.R"], pitch=0.28 + 0.025 * breathe, lean=0.12)
        rig.pose_rotation(bones["LowerArm.R"], pitch=0.92)
        rig.pose_rotation(bones["UpperLeg.L"], pitch=0.34)
        rig.pose_rotation(bones["LowerLeg.L"], pitch=-0.48)
        rig.pose_rotation(bones["Foot.L"], pitch=0.14)
        rig.pose_rotation(bones["UpperLeg.R"], pitch=-0.22)
        rig.pose_rotation(bones["LowerLeg.R"], pitch=-0.26)
        rig.pose_rotation(bones["Foot.R"], pitch=0.32)
        rig._insert_frame(armature, hips, 0.0, 0.02 * breathe, -0.08 + 0.008 * breathe, i + 1, 0.0)
    rig._finalize_action(armature, act)

    # 6. ParryRecoil (one-shot 12 frames)
    act = _set_clip_action(armature, "ParryRecoil", False)
    n = 12
    for i in range(n + 1):
        t = i / n
        env = rig._smoothstep(t / 0.25) if t <= 0.25 else (1.0 - rig._smoothstep((t - 0.25) / 0.75))
        rig._reset_pose(armature)
        rig.pose_rotation(hips, pitch=0.06, twist=-0.28 * env)
        rig.pose_rotation(bones["Chest"], pitch=-0.14 * env, twist=-0.38 * env)
        rig.pose_rotation(bones["Head"], pitch=0.10 * env, twist=0.34 * env)
        rig.pose_rotation(bones["UpperArm.L"], pitch=1.05 * env + 0.55, lean=0.38 * env, twist=0.45 * env)
        rig.pose_rotation(bones["LowerArm.L"], pitch=0.72 - 0.25 * env)
        rig.pose_rotation(bones["UpperArm.R"], pitch=0.40, lean=0.22 * env)
        rig.pose_rotation(bones["LowerArm.R"], pitch=0.88)
        rig.pose_rotation(bones["UpperLeg.L"], pitch=0.28)
        rig.pose_rotation(bones["LowerLeg.L"], pitch=-0.42)
        rig.pose_rotation(bones["UpperLeg.R"], pitch=-0.18)
        rig.pose_rotation(bones["LowerLeg.R"], pitch=-0.26)
        rig._insert_frame(armature, hips, -0.05 * env, -0.08 * env, -0.06, i + 1, 0.0)
    rig._finalize_action(armature, act)

    # 7. Stagger (one-shot 15 frames — heavy knockback + recovery step)
    act = _set_clip_action(armature, "Stagger", False)
    n = 15
    for i in range(n + 1):
        t = i / n
        env = rig._smoothstep(t / 0.28) if t <= 0.28 else (1.0 - rig._smoothstep((t - 0.28) / 0.72))
        rig._reset_pose(armature)
        rig.pose_rotation(hips, pitch=-0.24 * env, lean=0.14 * env, twist=0.26 * env)
        rig.pose_rotation(bones["Spine"], pitch=-0.28 * env)
        rig.pose_rotation(bones["Chest"], pitch=-0.32 * env, twist=-0.24 * env)
        rig.pose_rotation(bones["Head"], pitch=-0.38 * env, twist=0.18 * env)
        rig.pose_rotation(bones["UpperArm.L"], pitch=0.15, lean=0.58 * env)
        rig.pose_rotation(bones["LowerArm.L"], pitch=0.35 + 0.45 * env)
        rig.pose_rotation(bones["UpperArm.R"], pitch=0.12, lean=-0.56 * env)
        rig.pose_rotation(bones["LowerArm.R"], pitch=0.35 + 0.40 * env)
        rig.pose_rotation(bones["UpperLeg.L"], pitch=-0.22 * env)
        rig.pose_rotation(bones["LowerLeg.L"], pitch=-0.54 * env)
        rig.pose_rotation(bones["UpperLeg.R"], pitch=0.44 * env)
        rig.pose_rotation(bones["LowerLeg.R"], pitch=-0.48 * env)
        rig._insert_frame(armature, hips, 0.04 * env, -0.24 * env, -0.09 * env, i + 1, 0.0)
    rig._finalize_action(armature, act)

    # 8. ExhaustedIdle-loop (cyclic 42 frames)
    act = _set_clip_action(armature, "ExhaustedIdle-loop", True)
    n = 42
    for i in range(0, n + 1, 3):
        phase = math.tau * (i % n) / n
        pant = math.sin(phase)
        rig._reset_pose(armature)
        rig.pose_rotation(hips, pitch=0.14, lean=0.025 * math.cos(phase))
        rig.pose_rotation(bones["Spine"], pitch=0.24 + 0.055 * pant)
        rig.pose_rotation(bones["Chest"], pitch=0.26 + 0.085 * pant)
        rig.pose_rotation(bones["Neck"], pitch=0.12 - 0.04 * pant)
        rig.pose_rotation(bones["Head"], pitch=0.18 - 0.06 * pant)
        rig.pose_rotation(bones["UpperArm.L"], pitch=0.34 + 0.05 * pant, lean=0.12)
        rig.pose_rotation(bones["LowerArm.L"], pitch=0.22)
        rig.pose_rotation(bones["UpperArm.R"], pitch=0.32 + 0.05 * pant, lean=-0.12)
        rig.pose_rotation(bones["LowerArm.R"], pitch=0.20)
        rig.pose_rotation(bones["UpperLeg.L"], pitch=0.24)
        rig.pose_rotation(bones["LowerLeg.L"], pitch=-0.34)
        rig.pose_rotation(bones["Foot.L"], pitch=0.10)
        rig.pose_rotation(bones["UpperLeg.R"], pitch=0.20)
        rig.pose_rotation(bones["LowerLeg.R"], pitch=-0.30)
        rig.pose_rotation(bones["Foot.R"], pitch=0.10)
        rig._insert_frame(armature, hips, 0.0, 0.02 * pant, -0.06 - 0.015 * pant, i + 1, 0.0)
    rig._finalize_action(armature, act)

    # 9. CarryHeavyWalk-loop (cyclic 24 frames, heavy load slung across shoulders/back)
    act = _set_clip_action(armature, "CarryHeavyWalk-loop", True)
    n = 24
    for i in range(0, n + 1, 3):
        phase = math.tau * (i % n) / n
        rig._reset_pose(armature)
        shift = 0.036 * math.sin(phase)
        bob = -0.105 + 0.038 * (math.sin(phase) ** 2)
        rig.pose_rotation(hips, pitch=0.12, lean=0.068 * math.sin(phase), twist=0.048 * math.cos(phase))
        rig.pose_rotation(bones["Spine"], pitch=0.22)
        rig.pose_rotation(bones["Chest"], pitch=0.24, twist=-0.06 * math.cos(phase))
        rig.pose_rotation(bones["Head"], pitch=-0.18)
        for label, offset, sgn in (("L", 0.0, 1.0), ("R", math.pi, -1.0)):
            cycle = phase + offset
            swing = math.cos(cycle)
            lift = max(0.0, -math.sin(cycle))
            hp = 0.44 * swing + 0.22 * lift
            kp = -0.18 - 0.84 * lift
            rig.pose_rotation(bones[f"UpperLeg.{label}"], pitch=hp, lean=0.06 * sgn)
            rig.pose_rotation(bones[f"LowerLeg.{label}"], pitch=kp)
            rig.pose_rotation(bones[f"Foot.{label}"], pitch=-hp - kp + 0.14 * lift)
        # Arms raised to brace carried bundle across upper shoulders
        rig.pose_rotation(bones["UpperArm.L"], pitch=1.42, lean=0.20, twist=-0.35)
        rig.pose_rotation(bones["LowerArm.L"], pitch=1.18)
        rig.pose_rotation(bones["UpperArm.R"], pitch=1.38, lean=-0.20, twist=0.35)
        rig.pose_rotation(bones["LowerArm.R"], pitch=1.16)
        rig._insert_frame(armature, hips, shift, 0.0, bob, i + 1, 0.0)
    rig._finalize_action(armature, act)


def _render_clip_poses(armature) -> None:
    bru.setup_render(width=420, height=460, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=12.0)
    cam = bru.ensure_camera()

    for clip_name, _, _, peak_frac, _ in CLIPS_SPEC:
        track = next((tr for tr in armature.animation_data.nla_tracks if tr.name == clip_name), None)
        assert track is not None, f"Missing NLA track {clip_name}"
        act = track.strips[0].action
        # Temporarily bind action directly to scrub clean pose
        armature.animation_data.action = act
        if hasattr(act, "slots") and len(act.slots):
            armature.animation_data.action_slot = act.slots[0]
        f0, f1 = act.frame_range
        bpy.context.scene.frame_set(int(round(f0 + (f1 - f0) * peak_frac)))
        safe = clip_name.lower().replace("-", "_")
        bru.render_to_file(cam, (1.65, 2.85, 1.45), (0.0, 0.0, 0.92), RAW_DIR / f"w9b_pose_{safe}.png", lens=44.0)
    armature.animation_data.action = None


def main() -> int:
    GLB_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)

    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = rig.make_armature()
    mesh = rig.SkinnedMesh()
    rig.build_body(mesh)
    rig.build_head(mesh)
    rig.build_limbs(mesh)
    mesh.build(armature)

    bpy.context.scene.render.fps = 30
    _build_o5_clips(armature)
    bpy.context.scene.frame_set(1)

    glb_path = GLB_DIR / "moves_o5_combat.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        export_skins=True,
        export_animations=True,
        export_animation_mode="NLA_TRACKS",
        export_frame_range=False,
        export_apply=False,
    )

    _render_clip_poses(armature)

    manifest = {
        "glb": glb_path.name,
        "bytes": glb_path.stat().st_size,
        "clips": [
            {"name": n, "loop": lp, "frames": fr, "peak_frac": pf, "note": desc}
            for n, lp, fr, pf, desc in CLIPS_SPEC
        ],
    }
    (OUT_DIR / "w9b_clips_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"WAVE 9B OK: {glb_path.name} ({glb_path.stat().st_size} B) with {len(CLIPS_SPEC)} O5 clips")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
