"""Generate Prehistoric / Tribal V2 prototypes for Dire Wolf, Deer, and Woolly Mammoth.

Exports articulated, BVHTree Vertex-AO baked, multi-clip animated GLBs into
`assets/models/wildlife/` and validates every runtime contract (`HitZone_*`, skins,
zero embedded textures, `COLOR_0`, and expected animation clips).

Run via Blender 4.5 LTS:
  blender.exe --background --python tools/assets/generate_wildlife_v2_proto.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import prehistoric_fauna_v2 as fv2  # noqa: E402

REPO_ROOT = HERE.parent.parent
OUT_DIR = REPO_ROOT / "assets" / "models" / "wildlife"


def _smoothstep(t: float) -> float:
    c = max(0.0, min(1.0, t))
    return c * c * (3.0 - 2.0 * c)


# ==============================================================================
# 1. DIRE WOLF (Fierce Ice Age pack hunter)
# ==============================================================================

def _wolf_bones():
    return [
        ("Body", None, (0.0, -0.34, 0.84), (0.0, 0.04, 0.86)),
        ("Chest", "Body", (0.0, 0.16, 0.88), (0.0, 0.56, 0.94)),
        ("Neck", "Chest", (0.0, 0.56, 0.96), (0.0, 0.86, 1.12)),
        ("Head", "Neck", (0.0, 0.86, 1.12), (0.0, 1.24, 1.12)),
        ("Jaw", "Head", (0.0, 1.00, 1.00), (0.0, 1.44, 0.96)),
        ("Ear.L", "Head", (0.16, 0.86, 1.26), (0.24, 0.82, 1.50)),
        ("Ear.R", "Head", (-0.16, 0.86, 1.26), (-0.24, 0.82, 1.50)),
        ("Tail", "Body", (0.0, -0.78, 0.86), (0.0, -1.16, 0.72)),
        ("Tail2", "Tail", (0.0, -1.16, 0.72), (0.0, -1.52, 0.44)),
        # Forelegs (right = -X, left = +X)
        ("Fore.L", "Chest", (0.23, 0.46, 0.84), (0.24, 0.38, 0.48)),
        ("LowerFore.L", "Fore.L", (0.24, 0.38, 0.48), (0.24, 0.45, 0.16)),
        ("FootFore.L", "LowerFore.L", (0.24, 0.45, 0.16), (0.24, 0.53, 0.0)),
        ("Fore.R", "Chest", (-0.23, 0.46, 0.84), (-0.24, 0.38, 0.48)),
        ("LowerFore.R", "Fore.R", (-0.24, 0.38, 0.48), (-0.24, 0.45, 0.16)),
        ("FootFore.R", "LowerFore.R", (-0.24, 0.45, 0.16), (-0.24, 0.53, 0.0)),
        # Hindlegs (pronounced canine hock angle)
        ("Hind.L", "Body", (0.24, -0.52, 0.84), (0.25, -0.36, 0.48)),
        ("LowerHind.L", "Hind.L", (0.25, -0.36, 0.48), (0.25, -0.62, 0.22)),
        ("FootHind.L", "LowerHind.L", (0.25, -0.62, 0.22), (0.25, -0.46, 0.0)),
        ("Hind.R", "Body", (-0.24, -0.52, 0.84), (-0.25, -0.36, 0.48)),
        ("LowerHind.R", "Hind.R", (-0.25, -0.36, 0.48), (-0.25, -0.62, 0.22)),
        ("FootHind.R", "LowerHind.R", (-0.25, -0.62, 0.22), (-0.25, -0.46, 0.0)),
    ]


def _wolf_anim_idle(t: float):
    ph = math.tau * t
    br = math.sin(ph)
    scan = math.sin(ph * 0.5)
    turns = {
        "Body": (0.012 * br, 0.0, 0.0),
        "Chest": (0.024 * br, 0.0, 0.0),
        "Neck": (-0.02 * br, 0.0, 0.08 * math.sin(ph)),
        "Head": (0.03 * math.cos(ph), 0.03 * scan, 0.12 * math.sin(ph)),
        "Jaw": (-0.03 - 0.02 * max(0.0, br), 0.0, 0.0),
        "Ear.L": (0.06 * math.sin(ph * 2.0), 0.0, 0.08),
        "Ear.R": (-0.05 * math.sin(ph * 2.0), 0.0, -0.08),
        "Tail": (0.08 + 0.05 * br, 0.0, 0.14 * math.sin(ph)),
        "Tail2": (-0.10, 0.0, 0.18 * math.sin(ph - 0.5)),
    }
    return turns, (0.0, 0.0, 0.008 * br)


def _wolf_anim_walk(t: float):
    ph = math.tau * t
    # Lateral sequence walk: Hind.L -> Fore.L -> Hind.R -> Fore.R
    def leg_f(off, side):
        p = ph + off
        sw = math.sin(p)
        lift = max(0.0, math.cos(p))
        return {
            f"Fore.{side}": (0.36 * sw, 0.0, 0.0),
            f"LowerFore.{side}": (-0.52 * lift - 0.06, 0.0, 0.0),
            f"FootFore.{side}": (-0.28 * lift + 0.12 * sw, 0.0, 0.0),
        }

    def leg_h(off, side):
        p = ph + off
        sw = math.sin(p)
        lift = max(0.0, math.cos(p))
        return {
            f"Hind.{side}": (0.38 * sw, 0.0, 0.0),
            f"LowerHind.{side}": (-0.28 * lift, 0.0, 0.0),
            f"FootHind.{side}": (0.42 * lift - 0.10 * sw, 0.0, 0.0),
        }

    turns = {
        "Body": (0.02 * math.sin(ph * 2.0), 0.03 * math.sin(ph), 0.05 * math.cos(ph)),
        "Chest": (-0.02 * math.sin(ph * 2.0), -0.04 * math.sin(ph), -0.06 * math.cos(ph)),
        "Neck": (-0.04, 0.0, 0.04 * math.cos(ph)),
        "Head": (0.05 + 0.03 * math.sin(ph * 2.0), 0.0, -0.03 * math.cos(ph)),
        "Tail": (-0.05, 0.0, 0.22 * math.sin(ph)),
        "Tail2": (-0.08, 0.0, 0.25 * math.sin(ph - 0.6)),
    }
    turns.update(leg_f(0.0, "L"))
    turns.update(leg_f(math.pi, "R"))
    turns.update(leg_h(math.pi * 0.65, "R"))
    turns.update(leg_h(math.pi * 1.65, "L"))
    return turns, (0.0, 0.0, 0.022 * abs(math.sin(ph)))


def _wolf_anim_run(t: float):
    ph = math.tau * t
    flex = math.sin(ph)
    # Bounding rotary gallop with spinal arch & hind tuck
    def gf(off, side):
        p = ph + off
        s = math.sin(p)
        lift = max(0.0, math.cos(p))
        return {
            f"Fore.{side}": (0.68 * s + 0.08, 0.0, 0.0),
            f"LowerFore.{side}": (-0.95 * lift - 0.10, 0.0, 0.0),
            f"FootFore.{side}": (-0.42 * lift + 0.18 * max(0.0, s), 0.0, 0.0),
        }

    def gh(off, side):
        p = ph + off + math.pi
        s = math.sin(p)
        lift = max(0.0, math.cos(p))
        return {
            f"Hind.{side}": (0.72 * s, 0.0, 0.0),
            f"LowerHind.{side}": (-0.32 * lift, 0.0, 0.0),
            f"FootHind.{side}": (0.62 * lift - 0.22 * max(0.0, -s), 0.0, 0.0),
        }

    turns = {
        "Body": (0.18 * flex, 0.0, 0.0),
        "Chest": (-0.22 * flex, 0.0, 0.0),
        "Neck": (-0.18 + 0.12 * flex, 0.0, 0.0),
        "Head": (0.18 - 0.10 * flex, 0.0, 0.0),
        "Jaw": (-0.14 - 0.06 * max(0.0, -flex), 0.0, 0.0),
        "Ear.L": (-0.28, 0.0, 0.10),
        "Ear.R": (-0.28, 0.0, -0.10),
        "Tail": (-0.16 * flex, 0.0, 0.12 * math.cos(ph)),
        "Tail2": (-0.22 * flex, 0.0, 0.16 * math.cos(ph - 0.4)),
    }
    turns.update(gf(0.0, "L"))
    turns.update(gf(0.42, "R"))
    turns.update(gh(0.0, "L"))
    turns.update(gh(0.42, "R"))
    bob = 0.14 * max(0.0, math.sin(ph + 0.4)) - 0.04
    return turns, (0.0, 0.10 * math.cos(ph), bob)


def _wolf_anim_bite(t: float):
    # Windup -> snap lunge -> recover
    if t < 0.30:
        u = _smoothstep(t / 0.30)
        lunge, jaw, crouch = -0.25 * u, -0.58 * u, u
    elif t < 0.58:
        u = _smoothstep((t - 0.30) / 0.28)
        lunge = -0.25 + 1.25 * u
        jaw = -0.58 + 0.52 * u
        crouch = 1.0 - 0.8 * u
    else:
        u = _smoothstep((t - 0.58) / 0.42)
        lunge = 1.0 * (1.0 - u)
        jaw = -0.06 * (1.0 - u)
        crouch = 0.2 * (1.0 - u)

    turns = {
        "Body": (-0.14 * crouch + 0.10 * max(0.0, lunge), 0.0, 0.0),
        "Chest": (0.20 * crouch - 0.18 * max(0.0, lunge), 0.0, 0.0),
        "Neck": (-0.12 * crouch + 0.22 * max(0.0, lunge), 0.0, 0.0),
        "Head": (0.18 * crouch - 0.12 * max(0.0, lunge), 0.0, 0.0),
        "Jaw": (jaw, 0.0, 0.0),
        "Ear.L": (-0.42 * max(crouch, abs(lunge)), 0.0, 0.08),
        "Ear.R": (-0.42 * max(crouch, abs(lunge)), 0.0, -0.08),
        "Fore.L": (0.48 * max(0.0, lunge) - 0.25 * crouch, 0.0, 0.0),
        "LowerFore.L": (-0.45 * crouch, 0.0, 0.0),
        "Fore.R": (0.44 * max(0.0, lunge) - 0.25 * crouch, 0.0, 0.0),
        "LowerFore.R": (-0.45 * crouch, 0.0, 0.0),
        "Hind.L": (-0.30 * max(0.0, lunge), 0.0, 0.0),
        "Hind.R": (-0.30 * max(0.0, lunge), 0.0, 0.0),
        "Tail": (-0.25 * max(0.0, lunge), 0.0, 0.0),
    }
    fwd = -0.14 * crouch + 0.34 * max(0.0, lunge)
    dz = -0.10 * crouch + 0.08 * math.sin(max(0.0, lunge) * math.pi)
    return turns, (0.0, fwd, dz)


def _wolf_anim_hit(t: float):
    k = math.sin(math.pi * _smoothstep(min(1.0, t / 0.45))) if t < 0.45 else math.sin(math.pi * (1.0 - (t - 0.45) / 0.55)) * 0.25
    turns = {
        "Body": (-0.12 * k, 0.14 * k, -0.16 * k),
        "Chest": (-0.15 * k, 0.10 * k, -0.14 * k),
        "Neck": (0.18 * k, -0.12 * k, -0.22 * k),
        "Head": (0.24 * k, -0.18 * k, -0.20 * k),
        "Jaw": (-0.34 * k, 0.0, 0.0),
        "Ear.L": (-0.38 * k, 0.0, 0.0),
        "Ear.R": (-0.38 * k, 0.0, 0.0),
        "Fore.L": (0.26 * k, 0.0, 0.0),
        "LowerFore.L": (-0.40 * k, 0.0, 0.0),
        "Fore.R": (0.18 * k, 0.0, 0.0),
    }
    return turns, (-0.06 * k, -0.12 * k, -0.04 * k)


def _wolf_anim_death(t: float):
    u = _smoothstep(t)
    # Buckle then topple cleanly onto right side resting on ground
    turns = {
        "Body": (-0.12 * u, 1.42 * u, 0.12 * u),
        "Chest": (-0.14 * u, 0.12 * u, 0.10 * u),
        "Neck": (-0.22 * u, 0.16 * u, 0.14 * u),
        "Head": (-0.16 * u, 0.18 * u, 0.18 * u),
        "Jaw": (-0.22 * u, 0.0, 0.0),
        "Ear.L": (-0.35 * u, 0.0, 0.2 * u),
        "Ear.R": (-0.35 * u, 0.0, -0.2 * u),
        "Tail": (0.18 * u, 0.25 * u, -0.35 * u),
        "Fore.L": (0.35 * u, 0.0, 0.15 * u),
        "LowerFore.L": (-0.95 * u, 0.0, 0.0),
        "Fore.R": (0.15 * u, 0.0, -0.12 * u),
        "LowerFore.R": (-0.82 * u, 0.0, 0.0),
        "Hind.L": (-0.35 * u, 0.0, 0.15 * u),
        "LowerHind.L": (-0.42 * u, 0.0, 0.0),
        "FootHind.L": (0.65 * u, 0.0, 0.0),
        "Hind.R": (-0.25 * u, 0.0, -0.10 * u),
        "LowerHind.R": (-0.35 * u, 0.0, 0.0),
        "FootHind.R": (0.55 * u, 0.0, 0.0),
    }
    return turns, (0.05 * u, 0.0, -0.58 * u)


def build_dire_wolf(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.31, 0.32, 0.34),
        "back": (0.13, 0.14, 0.16),
        "belly": (0.59, 0.56, 0.49),
        "accent": (0.47, 0.46, 0.44),
        "dark": (0.09, 0.09, 0.10),
        "bone": (0.90, 0.87, 0.77),
        "nose": (0.04, 0.04, 0.04),
        "inner_ear": (0.34, 0.24, 0.23),
        "brow": (0.16, 0.16, 0.18),
        "eye": (0.86, 0.46, 0.07),
    }
    mats = fv2.build_fauna_materials(palette)
    rig = fv2.build_quadruped_rig("DireWolf", _wolf_bones())
    fm = fv2.FaunaMesh(mats)

    # Torso: lean pelvis -> tucked loin -> deep sprung ribcage -> muscular shoulders -> neck -> angular wolf head & snout
    stations = [
        (0.0, -0.78, 0.82, 0.14, 0.16),
        (0.0, -0.52, 0.84, 0.24, 0.26),
        (0.0, -0.22, 0.84, 0.22, 0.24),
        (0.0, 0.14, 0.88, 0.28, 0.32),
        (0.0, 0.46, 0.94, 0.30, 0.34),
        (0.0, 0.68, 1.03, 0.25, 0.28),
        (0.0, 0.86, 1.13, 0.21, 0.23),
        (0.0, 1.04, 1.15, 0.24, 0.24),
        (0.0, 1.24, 1.10, 0.14, 0.14),
        (0.0, 1.48, 1.06, 0.095, 0.092),
    ]
    weights = [
        {"Body": 1.0},
        {"Body": 0.9, "Chest": 0.1},
        {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15},
        {"Chest": 0.9, "Neck": 0.1},
        {"Neck": 0.8, "Chest": 0.2},
        {"Neck": 0.5, "Head": 0.5},
        {"Head": 1.0},
        {"Head": 1.0},
        {"Head": 1.0},
    ]
    fm.sculpt_tube(
        stations, "coat", weights, segs=14, ridge=0.045, belly_drop=0.045,
        mat_top="back", mat_bot="belly", zone_stations=(0, 7),
    )

    # Wet dark nose tip + articulated lower jaw + ivory canine fangs
    fm.sculpt_tube([(0.0, 1.44, 1.08, 0.082, 0.072), (0.0, 1.56, 1.06, 0.056, 0.050)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    jaw_s = [
        (0.0, 0.96, 1.01, 0.14, 0.078),
        (0.0, 1.24, 0.98, 0.10, 0.062),
        (0.0, 1.45, 0.96, 0.074, 0.046),
    ]
    fm.sculpt_tube(jaw_s, "belly", [{"Jaw": 1.0}] * 3, segs=8)
    for sx in (-1, 1):
        # Upper + lower fangs
        fm.sculpt_curved_horn([(sx * 0.068, 1.38, 1.01), (sx * 0.064, 1.39, 0.93)], [0.018, 0.004], "bone", "Head", segs=4)
        fm.sculpt_curved_horn([(sx * 0.056, 1.35, 0.97), (sx * 0.056, 1.36, 1.03)], [0.014, 0.004], "bone", "Jaw", segs=4)
        # Ears, amber brow-framed eyes, swept inset cheek/neck ruff fur locks
        fm.sculpt_ear((sx * 0.15, 0.88, 1.24), (sx * 0.26, 0.83, 1.54), 0.10, "back", "inner_ear", f"Ear.{ 'L' if sx > 0 else 'R' }", fwd_bias=0.05)
        fm.sculpt_eye((sx * 0.145, 1.15, 1.18), 0.046, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_fur_tuft((sx * 0.14, 0.96, 1.08), (sx * 0.29, 0.72, 0.94), 0.068, "accent", {"Head": 0.7, "Neck": 0.3}, thick=0.032)
        fm.sculpt_fur_tuft((sx * 0.16, 0.78, 1.02), (sx * 0.29, 0.50, 0.84), 0.088, "coat", {"Neck": 0.6, "Chest": 0.4}, thick=0.042)

    # Dorsal hackle tufts & chest ruff swept tightly along neck/withers
    for hi, (hy, hz, tip_y, tip_z, rw, bname) in enumerate([
        (0.84, 1.24, 0.60, 1.37, 0.075, "Neck"),
        (0.62, 1.20, 0.34, 1.33, 0.092, "Chest"),
        (0.40, 1.14, 0.14, 1.24, 0.078, "Chest"),
        (0.56, 0.82, 0.44, 0.58, 0.115, "accent" if False else "Chest"),
    ]):
        fm.sculpt_fur_tuft((0.0, hy, hz), (0.0, tip_y, tip_z), rw, "back" if hi < 3 else "accent", {bname: 1.0}, thick=0.048)

    # Shaggy curved two-bone wolf tail
    tail_s = [
        (0.0, -0.76, 0.86, 0.12, 0.12),
        (0.0, -1.04, 0.76, 0.14, 0.15),
        (0.0, -1.32, 0.58, 0.13, 0.14),
        (0.0, -1.56, 0.38, 0.05, 0.05),
    ]
    fm.sculpt_tube(tail_s, "back", [{"Tail": 1.0}, {"Tail": 0.55, "Tail2": 0.45}, {"Tail2": 1.0}, {"Tail2": 1.0}], segs=8)
    fm.sculpt_fur_tuft((0.0, -1.30, 0.56), (0.0, -1.66, 0.28), 0.09, "dark", {"Tail2": 1.0}, thick=0.05)

    # 3-segment forelegs & hindlegs with claws grounded at z=0.0
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_limb(
            (sx * 0.23, 0.46, 0.84), (sx * 0.24, 0.38, 0.48), (sx * 0.24, 0.45, 0.16), (sx * 0.24, 0.53, 0.03),
            (0.125, 0.088, 0.068, 0.082), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.24, -0.52, 0.84), (sx * 0.25, -0.36, 0.48), (sx * 0.25, -0.62, 0.22), (sx * 0.25, -0.46, 0.03),
            (0.145, 0.098, 0.066, 0.078), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("DireWolfMesh", rig, max_ao_dist=0.75, ground_ao_height=0.30)

    hz_specs = [
        ("HitZone_Body", "Body", (0.0, 0.02, 0.88), (0.34, 0.86, 0.38)),
        ("HitZone_Head", "Head", (0.0, 1.12, 1.12), (0.28, 0.42, 0.32)),
        ("HitZone_Legs_FL", "Fore.L", (0.24, 0.45, 0.42), (0.14, 0.18, 0.44)),
        ("HitZone_Legs_FR", "Fore.R", (-0.24, 0.45, 0.42), (0.14, 0.18, 0.44)),
        ("HitZone_Legs_HL", "Hind.L", (0.25, -0.48, 0.42), (0.15, 0.20, 0.44)),
        ("HitZone_Legs_HR", "Hind.R", (-0.25, -0.48, 0.42), (0.15, 0.20, 0.44)),
    ]
    fv2.add_hitzones(rig, hz_specs)

    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.0, heavy=False)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.84, half_width=0.30, leg_len=0.82)
    fv2.add_action(rig, "Idle", 64, _wolf_anim_idle, loop=True)
    fv2.add_action(rig, "Walk", 32, _wolf_anim_walk, loop=True)
    fv2.add_action(rig, "Run", 20, _wolf_anim_run, loop=True)
    fv2.add_action(rig, "Bite", 18, _wolf_anim_bite, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "dire_wolf")

    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Bite", "Hit", "Death"])


# ==============================================================================
# 2. DEER (Graceful high-withered stag; saddle aligned with y=1.52 mount seat)
# ==============================================================================

def _deer_bones():
    return [
        ("Body", None, (0.0, -0.36, 1.06), (0.0, 0.05, 1.06)),
        ("Chest", "Body", (0.0, 0.14, 1.08), (0.0, 0.56, 1.14)),
        ("Neck", "Chest", (0.0, 0.56, 1.18), (0.0, 0.86, 1.48)),
        ("Head", "Neck", (0.0, 0.86, 1.48), (0.0, 1.24, 1.50)),
        ("Jaw", "Head", (0.0, 0.96, 1.40), (0.0, 1.32, 1.39)),
        ("Ear.L", "Head", (0.14, 0.84, 1.58), (0.34, 0.78, 1.78)),
        ("Ear.R", "Head", (-0.14, 0.84, 1.58), (-0.34, 0.78, 1.78)),
        ("Tail", "Body", (0.0, -0.82, 1.12), (0.0, -1.04, 1.02)),
        ("Fore.L", "Chest", (0.20, 0.46, 1.04), (0.21, 0.42, 0.58)),
        ("LowerFore.L", "Fore.L", (0.21, 0.42, 0.58), (0.21, 0.45, 0.22)),
        ("FootFore.L", "LowerFore.L", (0.21, 0.45, 0.22), (0.21, 0.51, 0.0)),
        ("Fore.R", "Chest", (-0.20, 0.46, 1.04), (-0.21, 0.42, 0.58)),
        ("LowerFore.R", "Fore.R", (-0.21, 0.42, 0.58), (-0.21, 0.45, 0.22)),
        ("FootFore.R", "LowerFore.R", (-0.21, 0.45, 0.22), (-0.21, 0.51, 0.0)),
        ("Hind.L", "Body", (0.21, -0.56, 1.06), (0.22, -0.38, 0.62)),
        ("LowerHind.L", "Hind.L", (0.22, -0.38, 0.62), (0.22, -0.66, 0.28)),
        ("FootHind.L", "LowerHind.L", (0.22, -0.66, 0.28), (0.22, -0.52, 0.0)),
        ("Hind.R", "Body", (-0.21, -0.56, 1.06), (-0.22, -0.38, 0.62)),
        ("LowerHind.R", "Hind.R", (-0.22, -0.38, 0.62), (-0.22, -0.66, 0.28)),
        ("FootHind.R", "LowerHind.R", (-0.22, -0.66, 0.28), (-0.22, -0.52, 0.0)),
    ]


def _deer_anim_idle(t: float):
    ph = math.tau * t
    br = math.sin(ph)
    look = math.sin(ph * 0.5)
    flick = pow(max(0.0, math.sin(ph * 2.0)), 4)
    turns = {
        "Body": (0.008 * br, 0.0, 0.0),
        "Chest": (0.015 * br, 0.0, 0.0),
        "Neck": (-0.02 * br, 0.0, 0.14 * look),
        "Head": (0.04 * math.cos(ph), 0.05 * look, 0.18 * math.sin(ph)),
        "Ear.L": (0.12 * math.sin(ph * 2.0), 0.0, 0.14),
        "Ear.R": (-0.12 * math.sin(ph * 2.0), 0.0, -0.14),
        "Tail": (-0.32 * flick, 0.0, 0.10 * math.sin(ph * 3.0)),
    }
    return turns, (0.0, 0.0, 0.006 * br)


def _deer_anim_walk(t: float):
    ph = math.tau * t
    def leg_f(off, side):
        p = ph + off
        sw = math.sin(p)
        lift = max(0.0, math.cos(p))
        return {
            f"Fore.{side}": (0.42 * sw, 0.0, 0.0),
            f"LowerFore.{side}": (-0.72 * lift - 0.04, 0.0, 0.0),
            f"FootFore.{side}": (-0.24 * lift + 0.10 * sw, 0.0, 0.0),
        }

    def leg_h(off, side):
        p = ph + off
        sw = math.sin(p)
        lift = max(0.0, math.cos(p))
        return {
            f"Hind.{side}": (0.40 * sw, 0.0, 0.0),
            f"LowerHind.{side}": (-0.22 * lift, 0.0, 0.0),
            f"FootHind.{side}": (0.46 * lift - 0.12 * sw, 0.0, 0.0),
        }

    turns = {
        "Body": (0.015 * math.sin(ph * 2.0), 0.025 * math.sin(ph), 0.04 * math.cos(ph)),
        "Chest": (-0.015 * math.sin(ph * 2.0), -0.025 * math.sin(ph), -0.04 * math.cos(ph)),
        "Neck": (0.08 * math.sin(ph), 0.0, 0.0),
        "Head": (-0.06 * math.sin(ph), 0.0, 0.0),
        "Tail": (-0.14 + 0.08 * math.sin(ph * 2.0), 0.0, 0.12 * math.sin(ph)),
    }
    turns.update(leg_f(0.0, "L"))
    turns.update(leg_f(math.pi, "R"))
    turns.update(leg_h(math.pi * 0.72, "R"))
    turns.update(leg_h(math.pi * 1.72, "L"))
    return turns, (0.0, 0.0, 0.024 * abs(math.sin(ph)))


def _deer_anim_run(t: float):
    ph = math.tau * t
    flex = math.sin(ph)
    # Bounding cervid gallop with crisp knee tuck & arched spring
    def bf(off, side):
        p = ph + off
        s = math.sin(p)
        lift = max(0.0, math.cos(p))
        return {
            f"Fore.{side}": (0.72 * s + 0.12, 0.0, 0.0),
            f"LowerFore.{side}": (-1.15 * lift - 0.12, 0.0, 0.0),
            f"FootFore.{side}": (-0.42 * lift, 0.0, 0.0),
        }

    def bh(off, side):
        p = ph + off + math.pi
        s = math.sin(p)
        lift = max(0.0, math.cos(p))
        return {
            f"Hind.{side}": (0.76 * s - 0.05, 0.0, 0.0),
            f"LowerHind.{side}": (-0.34 * lift, 0.0, 0.0),
            f"FootHind.{side}": (0.64 * lift - 0.24 * max(0.0, -s), 0.0, 0.0),
        }

    turns = {
        "Body": (0.20 * flex, 0.0, 0.0),
        "Chest": (-0.22 * flex, 0.0, 0.0),
        "Neck": (-0.12 + 0.14 * flex, 0.0, 0.0),
        "Head": (0.10 - 0.12 * flex, 0.0, 0.0),
        "Ear.L": (-0.24, 0.0, 0.12),
        "Ear.R": (-0.24, 0.0, -0.12),
        "Tail": (-0.45, 0.0, 0.0),
    }
    turns.update(bf(0.0, "L"))
    turns.update(bf(0.32, "R"))
    turns.update(bh(0.0, "L"))
    turns.update(bh(0.32, "R"))
    bob = 0.22 * max(0.0, math.sin(ph + 0.35)) - 0.05
    return turns, (0.0, 0.08 * math.cos(ph), bob)


def _deer_anim_hit(t: float):
    k = math.sin(math.pi * _smoothstep(min(1.0, t / 0.45))) if t < 0.45 else math.sin(math.pi * (1.0 - (t - 0.45) / 0.55)) * 0.25
    turns = {
        "Body": (-0.14 * k, 0.12 * k, -0.14 * k),
        "Chest": (-0.16 * k, 0.08 * k, -0.12 * k),
        "Neck": (0.22 * k, -0.10 * k, -0.22 * k),
        "Head": (0.28 * k, -0.14 * k, -0.18 * k),
        "Ear.L": (-0.40 * k, 0.0, 0.0),
        "Ear.R": (-0.40 * k, 0.0, 0.0),
        "Fore.L": (0.30 * k, 0.0, 0.0),
        "LowerFore.L": (-0.52 * k, 0.0, 0.0),
    }
    return turns, (-0.05 * k, -0.10 * k, 0.03 * k)


def _deer_anim_death(t: float):
    u = _smoothstep(t)
    turns = {
        "Body": (-0.10 * u, 1.44 * u, 0.10 * u),
        "Chest": (-0.10 * u, 0.08 * u, 0.08 * u),
        "Neck": (-0.26 * u, 0.14 * u, 0.18 * u),
        "Head": (-0.12 * u, 0.16 * u, 0.22 * u),
        "Ear.L": (-0.30 * u, 0.0, 0.18 * u),
        "Ear.R": (-0.30 * u, 0.0, -0.18 * u),
        "Fore.L": (0.36 * u, 0.0, 0.14 * u),
        "LowerFore.L": (-1.08 * u, 0.0, 0.0),
        "Fore.R": (0.16 * u, 0.0, -0.12 * u),
        "LowerFore.R": (-0.95 * u, 0.0, 0.0),
        "Hind.L": (-0.34 * u, 0.0, 0.14 * u),
        "LowerHind.L": (-0.40 * u, 0.0, 0.0),
        "FootHind.L": (0.72 * u, 0.0, 0.0),
        "Hind.R": (-0.24 * u, 0.0, -0.12 * u),
        "LowerHind.R": (-0.32 * u, 0.0, 0.0),
        "FootHind.R": (0.62 * u, 0.0, 0.0),
    }
    return turns, (0.04 * u, 0.0, -0.80 * u)


def build_deer(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.48, 0.26, 0.115),
        "back": (0.28, 0.13, 0.055),
        "belly": (0.78, 0.65, 0.43),
        "accent": (0.86, 0.80, 0.66),
        "dark": (0.08, 0.07, 0.07),
        "bone": (0.82, 0.74, 0.56),
        "nose": (0.05, 0.04, 0.04),
        "inner_ear": (0.58, 0.42, 0.34),
        "brow": (0.28, 0.13, 0.055),
        "eye": (0.06, 0.04, 0.03),
    }
    mats = fv2.build_fauna_materials(palette)
    rig = fv2.build_quadruped_rig("Deer", _deer_bones())
    fm = fv2.FaunaMesh(mats)

    # Graceful high-withered cervid torso keeping saddle height ~1.41m at y=0.06..0.15 for mount seat
    stations = [
        (0.0, -0.82, 1.08, 0.15, 0.18),
        (0.0, -0.56, 1.12, 0.24, 0.28),
        (0.0, -0.22, 1.11, 0.22, 0.27),
        (0.0, 0.14, 1.12, 0.25, 0.30),
        (0.0, 0.48, 1.18, 0.25, 0.31),
        (0.0, 0.72, 1.32, 0.17, 0.21),
        (0.0, 0.90, 1.50, 0.14, 0.17),
        (0.0, 1.06, 1.54, 0.16, 0.16),
        (0.0, 1.24, 1.49, 0.095, 0.095),
        (0.0, 1.39, 1.45, 0.065, 0.062),
    ]
    weights = [
        {"Body": 1.0},
        {"Body": 0.9, "Chest": 0.1},
        {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15},
        {"Chest": 0.9, "Neck": 0.1},
        {"Neck": 0.8, "Chest": 0.2},
        {"Neck": 0.45, "Head": 0.55},
        {"Head": 1.0},
        {"Head": 1.0},
        {"Head": 1.0},
    ]
    fm.sculpt_tube(
        stations, "coat", weights, segs=14, ridge=0.032, belly_drop=0.025,
        mat_top="back", mat_bot="belly", zone_stations=(0, 6),
    )

    # Distinctive pale cream rump patch integrated cleanly around croup
    fm.sculpt_tube([(0.0, -0.74, 1.06, 0.16, 0.17), (0.0, -0.88, 1.08, 0.11, 0.13)], "accent", [{"Body": 1.0}, {"Body": 1.0}], segs=8)

    # Wet dark nose, slim jaw, large leaf ears, dark glint eyes, and 4-tine branching antlers
    fm.sculpt_tube([(0.0, 1.36, 1.46, 0.052, 0.046), (0.0, 1.44, 1.44, 0.036, 0.034)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 0.98, 1.41, 0.085, 0.05), (0.0, 1.28, 1.39, 0.045, 0.032)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=7)

    # Flicking white-tipped scut tail
    fm.sculpt_tube([(0.0, -0.80, 1.13, 0.072, 0.062), (0.0, -1.00, 1.12, 0.052, 0.042), (0.0, -1.12, 1.18, 0.020, 0.020)], "accent", [{"Tail": 1.0}] * 3, segs=6)

    for sx in (-1, 1):
        side = "L" if sx > 0 else "R"
        fm.sculpt_ear((sx * 0.12, 0.84, 1.58), (sx * 0.36, 0.76, 1.79), 0.11, "coat", "inner_ear", f"Ear.{side}", fwd_bias=0.05)
        fm.sculpt_eye((sx * 0.128, 1.12, 1.54), 0.038, sx, "eye", "glint", "brow", "Head", brow=False)
        # Graceful sweeping 4-tine antler beam (top <= 2.18m so bow arrow clears cleanly)
        beam = [
            (sx * 0.09, 0.92, 1.62),
            (sx * 0.19, 0.85, 1.80),
            (sx * 0.32, 0.82, 1.98),
            (sx * 0.38, 0.92, 2.11),
            (sx * 0.32, 1.02, 2.16),
        ]
        fm.sculpt_curved_horn(beam, [0.032, 0.026, 0.022, 0.016, 0.007], "bone", "Head", segs=6)
        fm.sculpt_curved_horn([(sx * 0.14, 0.88, 1.70), (sx * 0.21, 1.05, 1.81)], [0.018, 0.005], "bone", "Head", segs=5)
        fm.sculpt_curved_horn([(sx * 0.27, 0.83, 1.90), (sx * 0.35, 1.00, 1.99)], [0.016, 0.005], "bone", "Head", segs=5)
        fm.sculpt_curved_horn([(sx * 0.36, 0.86, 2.04), (sx * 0.50, 0.80, 2.14)], [0.015, 0.005], "bone", "Head", segs=5)

    # Slender 3-segment hoofed limbs grounded at z=0.0
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_limb(
            (sx * 0.20, 0.46, 1.04), (sx * 0.21, 0.42, 0.58), (sx * 0.21, 0.45, 0.22), (sx * 0.21, 0.51, 0.04),
            (0.095, 0.056, 0.038, 0.046), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="hoof",
        )
        fm.sculpt_limb(
            (sx * 0.21, -0.56, 1.06), (sx * 0.22, -0.38, 0.62), (sx * 0.22, -0.66, 0.28), (sx * 0.22, -0.52, 0.04),
            (0.118, 0.066, 0.042, 0.048), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="hoof",
        )

    mesh_obj = fm.build_skinned_mesh("DeerMesh", rig, max_ao_dist=0.75, ground_ao_height=0.30)

    hz_specs = [
        ("HitZone_Body", "Body", (0.0, 0.0, 1.12), (0.30, 0.88, 0.36)),
        ("HitZone_Head", "Head", (0.0, 1.06, 1.52), (0.36, 0.42, 0.65)),
        ("HitZone_Legs_FL", "Fore.L", (0.21, 0.46, 0.52), (0.12, 0.16, 0.54)),
        ("HitZone_Legs_FR", "Fore.R", (-0.21, 0.46, 0.52), (0.12, 0.16, 0.54)),
        ("HitZone_Legs_HL", "Hind.L", (0.22, -0.50, 0.54), (0.13, 0.18, 0.55)),
        ("HitZone_Legs_HR", "Hind.R", (-0.22, -0.50, 0.54), (0.13, 0.18, 0.55)),
    ]
    fv2.add_hitzones(rig, hz_specs)

    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.0, heavy=False)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.08, half_width=0.27, leg_len=1.04)
    fv2.add_action(rig, "Idle", 64, _deer_anim_idle, loop=True)
    fv2.add_action(rig, "Walk", 32, _deer_anim_walk, loop=True)
    fv2.add_action(rig, "Run", 20, _deer_anim_run, loop=True)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "deer")

    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Hit", "Death"])


# ==============================================================================
# 3. WOOLLY MAMMOTH (Towering Ice Age titan; articulated 3-bone trunk & seat at y=2.76)
# ==============================================================================

def _mammoth_bones():
    return [
        ("Body", None, (0.0, -0.54, 1.54), (0.0, -0.05, 1.56)),
        ("Chest", "Body", (0.0, 0.12, 1.62), (0.0, 0.72, 1.76)),
        ("Neck", "Chest", (0.0, 0.72, 1.76), (0.0, 1.16, 1.88)),
        ("Head", "Neck", (0.0, 1.16, 1.88), (0.0, 1.56, 1.92)),
        ("Jaw", "Head", (0.0, 1.24, 1.52), (0.0, 1.58, 1.46)),
        ("Ear.L", "Head", (0.48, 1.08, 1.96), (0.72, 0.94, 1.80)),
        ("Ear.R", "Head", (-0.48, 1.08, 1.96), (-0.72, 0.94, 1.80)),
        ("Trunk1", "Head", (0.0, 1.62, 1.68), (0.0, 1.88, 1.26)),
        ("Trunk2", "Trunk1", (0.0, 1.88, 1.26), (0.0, 1.92, 0.80)),
        ("Trunk3", "Trunk2", (0.0, 1.92, 0.80), (0.0, 2.08, 0.44)),
        ("Tail", "Body", (0.0, -1.52, 1.52), (0.0, -1.78, 1.12)),
        ("Tail2", "Tail", (0.0, -1.78, 1.12), (0.0, -1.92, 0.72)),
        ("Fore.L", "Chest", (0.52, 0.72, 1.48), (0.54, 0.74, 0.82)),
        ("LowerFore.L", "Fore.L", (0.54, 0.74, 0.82), (0.54, 0.76, 0.34)),
        ("FootFore.L", "LowerFore.L", (0.54, 0.76, 0.34), (0.55, 0.78, 0.0)),
        ("Fore.R", "Chest", (-0.52, 0.72, 1.48), (-0.54, 0.74, 0.82)),
        ("LowerFore.R", "Fore.R", (-0.54, 0.74, 0.82), (-0.54, 0.76, 0.34)),
        ("FootFore.R", "LowerFore.R", (-0.54, 0.76, 0.34), (-0.55, 0.78, 0.0)),
        ("Hind.L", "Body", (0.50, -0.92, 1.38), (0.52, -0.86, 0.76)),
        ("LowerHind.L", "Hind.L", (0.52, -0.86, 0.76), (0.52, -0.92, 0.32)),
        ("FootHind.L", "LowerHind.L", (0.52, -0.92, 0.32), (0.52, -0.88, 0.0)),
        ("Hind.R", "Body", (-0.50, -0.92, 1.38), (-0.52, -0.86, 0.76)),
        ("LowerHind.R", "Hind.R", (-0.52, -0.86, 0.76), (-0.52, -0.92, 0.32)),
        ("FootHind.R", "LowerHind.R", (-0.52, -0.92, 0.32), (-0.52, -0.88, 0.0)),
    ]


def _mammoth_anim_idle(t: float):
    ph = math.tau * t
    br = math.sin(ph)
    turns = {
        "Body": (0.008 * br, 0.0, 0.0),
        "Chest": (0.014 * br, 0.0, 0.0),
        "Neck": (-0.015 * br, 0.0, 0.04 * math.sin(ph)),
        "Head": (0.025 * math.cos(ph), 0.0, 0.06 * math.sin(ph)),
        "Ear.L": (0.0, 0.0, 0.14 * max(0.0, math.sin(ph * 2.0))),
        "Ear.R": (0.0, 0.0, -0.14 * max(0.0, math.sin(ph * 2.0))),
        "Trunk1": (0.08 * math.sin(ph), 0.0, 0.16 * math.cos(ph)),
        "Trunk2": (0.14 * math.sin(ph + 0.5), 0.0, 0.22 * math.cos(ph - 0.3)),
        "Trunk3": (0.28 + 0.18 * math.sin(ph + 1.0), 0.0, 0.26 * math.cos(ph - 0.6)),
        "Tail": (0.04 * br, 0.0, 0.16 * math.sin(ph * 2.0)),
        "Tail2": (0.0, 0.0, 0.22 * math.sin(ph * 2.0 - 0.5)),
    }
    return turns, (0.0, 0.0, 0.015 * br)


def _mammoth_anim_walk(t: float):
    ph = math.tau * t
    # Ponderous heavy amble with weight roll & trunk swing
    def m_leg(kind, off, side):
        p = ph + off
        sw = math.sin(p)
        lift = max(0.0, math.cos(p))
        if kind == "Fore":
            return {
                f"Fore.{side}": (0.28 * sw, 0.0, 0.0),
                f"LowerFore.{side}": (-0.36 * lift - 0.04, 0.0, 0.0),
                f"FootFore.{side}": (-0.18 * lift + 0.08 * sw, 0.0, 0.0),
            }
        return {
            f"Hind.{side}": (0.26 * sw, 0.0, 0.0),
            f"LowerHind.{side}": (-0.20 * lift, 0.0, 0.0),
            f"FootHind.{side}": (0.30 * lift - 0.08 * sw, 0.0, 0.0),
        }

    turns = {
        "Body": (0.02 * math.sin(ph * 2.0), 0.055 * math.sin(ph), 0.03 * math.cos(ph)),
        "Chest": (-0.02 * math.sin(ph * 2.0), -0.065 * math.sin(ph), -0.04 * math.cos(ph)),
        "Head": (-0.03 + 0.04 * math.sin(ph * 2.0), 0.02 * math.sin(ph), -0.04 * math.cos(ph)),
        "Ear.L": (0.0, 0.0, 0.10 * abs(math.sin(ph))),
        "Ear.R": (0.0, 0.0, -0.10 * abs(math.sin(ph))),
        "Trunk1": (-0.06 + 0.10 * math.sin(ph), 0.0, 0.18 * math.cos(ph)),
        "Trunk2": (0.12 + 0.12 * math.cos(ph), 0.0, 0.22 * math.cos(ph - 0.4)),
        "Trunk3": (0.24, 0.0, 0.25 * math.cos(ph - 0.8)),
        "Tail": (0.05, 0.0, 0.18 * math.sin(ph)),
    }
    turns.update(m_leg("Fore", 0.0, "L"))
    turns.update(m_leg("Fore", math.pi, "R"))
    turns.update(m_leg("Hind", math.pi * 0.68, "R"))
    turns.update(m_leg("Hind", math.pi * 1.68, "L"))
    return turns, (0.0, 0.0, 0.045 * abs(math.sin(ph)))


def _mammoth_anim_run(t: float):
    ph = math.tau * t
    # Charging ram trot: lowered tusking head, coiled trunk, ground-shaking stride
    def c_leg(kind, off, side):
        p = ph + off
        sw = math.sin(p)
        lift = max(0.0, math.cos(p))
        if kind == "Fore":
            return {
                f"Fore.{side}": (0.46 * sw, 0.0, 0.0),
                f"LowerFore.{side}": (-0.62 * lift - 0.06, 0.0, 0.0),
                f"FootFore.{side}": (-0.28 * lift, 0.0, 0.0),
            }
        return {
            f"Hind.{side}": (0.44 * sw, 0.0, 0.0),
            f"LowerHind.{side}": (-0.28 * lift, 0.0, 0.0),
            f"FootHind.{side}": (0.44 * lift, 0.0, 0.0),
        }

    turns = {
        "Body": (0.08 * math.sin(ph * 2.0), 0.05 * math.sin(ph), 0.0),
        "Chest": (-0.10 - 0.08 * math.sin(ph * 2.0), -0.05 * math.sin(ph), 0.0),
        "Neck": (-0.16, 0.0, 0.0),
        "Head": (-0.24 + 0.06 * math.sin(ph * 2.0), 0.0, 0.0),
        "Ear.L": (0.0, 0.0, 0.25),
        "Ear.R": (0.0, 0.0, -0.25),
        "Trunk1": (0.32, 0.0, 0.08 * math.sin(ph)),
        "Trunk2": (0.56, 0.0, 0.12 * math.sin(ph)),
        "Trunk3": (0.68, 0.0, 0.0),
        "Tail": (-0.22, 0.0, 0.14 * math.sin(ph)),
    }
    turns.update(c_leg("Fore", 0.0, "L"))
    turns.update(c_leg("Fore", math.pi, "R"))
    turns.update(c_leg("Hind", math.pi * 0.85, "R"))
    turns.update(c_leg("Hind", math.pi * 1.85, "L"))
    return turns, (0.0, 0.06 * math.cos(ph), 0.08 * abs(math.sin(ph)))


def _mammoth_anim_stomp(t: float):
    # Dramatic rear-up & trumpet -> crushing slam down -> recover
    if t < 0.42:
        u = _smoothstep(t / 0.42)
        rear, slam = u, 0.0
    elif t < 0.65:
        u = _smoothstep((t - 0.42) / 0.23)
        rear, slam = 1.0 - u, u
    else:
        u = _smoothstep((t - 0.65) / 0.35)
        rear, slam = 0.0, 1.0 - u

    turns = {
        "Body": (0.34 * rear - 0.18 * slam, 0.0, 0.0),
        "Chest": (0.20 * rear - 0.22 * slam, 0.0, 0.0),
        "Neck": (0.14 * rear - 0.16 * slam, 0.0, 0.0),
        "Head": (0.32 * rear - 0.22 * slam, 0.0, 0.0),
        "Jaw": (-0.32 * rear, 0.0, 0.0),
        "Ear.L": (0.0, 0.0, 0.36 * rear + 0.14 * slam),
        "Ear.R": (0.0, 0.0, -0.36 * rear - 0.14 * slam),
        "Trunk1": (0.78 * rear - 0.22 * slam, 0.0, 0.0),
        "Trunk2": (0.62 * rear + 0.25 * slam, 0.0, 0.0),
        "Trunk3": (0.48 * rear + 0.35 * slam, 0.0, 0.0),
        "Fore.L": (0.58 * rear - 0.12 * slam, 0.0, 0.0),
        "LowerFore.L": (-0.78 * rear, 0.0, 0.0),
        "Fore.R": (0.54 * rear - 0.12 * slam, 0.0, 0.0),
        "LowerFore.R": (-0.72 * rear, 0.0, 0.0),
        "Hind.L": (-0.28 * rear + 0.12 * slam, 0.0, 0.0),
        "Hind.R": (-0.28 * rear + 0.12 * slam, 0.0, 0.0),
        "Tail": (-0.22 * rear, 0.0, 0.0),
    }
    return turns, (0.0, -0.14 * rear + 0.16 * slam, 0.42 * rear - 0.14 * slam)


def _mammoth_anim_hit(t: float):
    k = math.sin(math.pi * _smoothstep(min(1.0, t / 0.45))) if t < 0.45 else math.sin(math.pi * (1.0 - (t - 0.45) / 0.55)) * 0.25
    turns = {
        "Body": (-0.08 * k, 0.06 * k, -0.08 * k),
        "Chest": (-0.10 * k, 0.08 * k, -0.12 * k),
        "Neck": (0.12 * k, -0.06 * k, -0.14 * k),
        "Head": (0.18 * k, -0.10 * k, -0.22 * k),
        "Ear.L": (0.0, 0.0, 0.24 * k),
        "Ear.R": (0.0, 0.0, -0.24 * k),
        "Trunk1": (0.18 * k, 0.0, -0.30 * k),
        "Trunk2": (0.20 * k, 0.0, -0.35 * k),
    }
    return turns, (0.0, -0.10 * k, -0.04 * k)


def _mammoth_anim_death(t: float):
    u = _smoothstep(t)
    turns = {
        "Body": (-0.08 * u, 1.38 * u, 0.08 * u),
        "Chest": (-0.12 * u, 0.10 * u, 0.08 * u),
        "Neck": (-0.18 * u, 0.12 * u, 0.10 * u),
        "Head": (-0.14 * u, 0.12 * u, 0.12 * u),
        "Trunk1": (-0.22 * u, 0.0, 0.18 * u),
        "Trunk2": (0.28 * u, 0.0, 0.22 * u),
        "Trunk3": (0.35 * u, 0.0, 0.15 * u),
        "Fore.L": (0.28 * u, 0.0, 0.18 * u),
        "LowerFore.L": (-0.78 * u, 0.0, 0.0),
        "Fore.R": (0.14 * u, 0.0, -0.12 * u),
        "LowerFore.R": (-0.65 * u, 0.0, 0.0),
        "Hind.L": (-0.26 * u, 0.0, 0.16 * u),
        "LowerHind.L": (-0.34 * u, 0.0, 0.0),
        "Hind.R": (-0.18 * u, 0.0, -0.12 * u),
        "LowerHind.R": (-0.28 * u, 0.0, 0.0),
    }
    return turns, (0.08 * u, 0.0, -0.96 * u)


def build_mammoth(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.27, 0.135, 0.075),
        "back": (0.19, 0.095, 0.055),
        "belly": (0.15, 0.085, 0.052),
        "accent": (0.41, 0.24, 0.14),
        "dark": (0.09, 0.07, 0.06),
        "bone": (0.91, 0.86, 0.72),
        "nose": (0.18, 0.10, 0.07),
        "inner_ear": (0.28, 0.15, 0.11),
        "brow": (0.16, 0.085, 0.048),
        "eye": (0.05, 0.04, 0.03),
    }
    mats = fv2.build_fauna_materials(palette)
    rig = fv2.build_quadruped_rig("Mammoth", _mammoth_bones())
    fm = fv2.FaunaMesh(mats)

    # Ice Age sloped torso: lower hindquarters -> huge barrel mid -> towering shoulder crest (~2.76m) -> domed woolly head
    stations = [
        (0.0, -1.56, 1.46, 0.36, 0.42),
        (0.0, -1.16, 1.50, 0.66, 0.72),
        (0.0, -0.60, 1.54, 0.80, 0.86),
        (0.0, 0.06, 1.66, 0.86, 0.96),   # Top at y=0.06 reaches ~2.68m matching MAMMOTH mount seat
        (0.0, 0.64, 1.82, 0.82, 0.94),   # Shaggy shoulder peak ~2.78m
        (0.0, 1.04, 1.92, 0.56, 0.66),
        (0.0, 1.38, 2.02, 0.54, 0.68),   # High domed skull ~2.75m + topknot
        (0.0, 1.68, 1.80, 0.40, 0.46),
    ]
    weights = [
        {"Body": 1.0},
        {"Body": 0.92, "Chest": 0.08},
        {"Body": 0.65, "Chest": 0.35},
        {"Chest": 0.75, "Body": 0.25},
        {"Chest": 0.9, "Neck": 0.1},
        {"Neck": 0.65, "Chest": 0.35},
        {"Head": 1.0},
        {"Head": 1.0},
    ]
    fm.sculpt_tube(
        stations, "coat", weights, segs=14, ridge=0.075, belly_drop=0.14,
        mat_top="accent", mat_bot="belly", zone_stations=(0, 6),
    )

    # High domed shaggy wool crown & layered lower wool breast beard integrated into chest
    fm.sculpt_tube(
        [(0.0, 1.18, 2.48, 0.42, 0.24), (0.0, 1.38, 2.58, 0.38, 0.26), (0.0, 1.56, 2.26, 0.26, 0.16)],
        "accent",
        [{"Neck": 0.5, "Head": 0.5}, {"Head": 1.0}, {"Head": 1.0}],
        segs=10,
        ridge=0.08,
    )
    fm.sculpt_fur_tuft((0.0, 1.04, 1.34), (0.0, 0.92, 0.88), 0.44, "back", {"Chest": 0.7, "Neck": 0.3}, thick=0.16)

    # Lower jaw & cheek beard
    fm.sculpt_tube([(0.0, 1.24, 1.52, 0.30, 0.18), (0.0, 1.58, 1.46, 0.18, 0.12)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)

    # Articulated 3-bone prehensile trunk
    trunk_s = [
        (0.0, 1.62, 1.72, 0.26, 0.26),
        (0.0, 1.82, 1.48, 0.21, 0.21),
        (0.0, 1.90, 1.22, 0.17, 0.17),
        (0.0, 1.92, 0.96, 0.14, 0.14),
        (0.0, 1.95, 0.72, 0.115, 0.115),
        (0.0, 2.04, 0.52, 0.092, 0.092),
        (0.0, 2.20, 0.42, 0.072, 0.068),
    ]
    trunk_w = [
        {"Head": 0.4, "Trunk1": 0.6},
        {"Trunk1": 1.0},
        {"Trunk1": 0.55, "Trunk2": 0.45},
        {"Trunk2": 1.0},
        {"Trunk2": 0.55, "Trunk3": 0.45},
        {"Trunk3": 1.0},
        {"Trunk3": 1.0},
    ]
    fm.sculpt_tube(trunk_s, "back", trunk_w, segs=10)

    # Long sweeping double-curved ivory tusks + broad woolly ears + glossy dark glint eyes + integrated flank wool skirt
    for sx in (-1, 1):
        side = "L" if sx > 0 else "R"
        tusk = [
            (sx * 0.28, 1.56, 1.54),
            (sx * 0.48, 1.92, 1.10),
            (sx * 0.72, 2.40, 0.96),
            (sx * 0.80, 2.74, 1.32),
            (sx * 0.64, 2.86, 1.82),
            (sx * 0.46, 2.68, 2.18),
        ]
        fm.sculpt_curved_horn(tusk, [0.145, 0.128, 0.108, 0.084, 0.052, 0.014], "bone", "Head", segs=8, smooth=True)
        fm.sculpt_curved_horn([(sx * 0.26, 1.50, 1.58), (sx * 0.36, 1.70, 1.36)], [0.18, 0.16], "back", "Head", segs=8, smooth=True)

        fm.sculpt_ear((sx * 0.46, 1.06, 2.08), (sx * 0.88, 0.88, 1.88), 0.24, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.08)
        fm.sculpt_eye((sx * 0.42, 1.62, 2.02), 0.062, sx, "eye", "glint", "brow", "Head", brow=True)

        # Integrated mid-belly wool skirt (anchored inside ribs at 0.58m so it drapes cleanly between legs, never on knees!)
        fm.sculpt_tube(
            [
                (sx * 0.52, -0.52, 0.96, 0.16, 0.18),
                (sx * 0.60, -0.10, 0.90, 0.18, 0.22),
                (sx * 0.56, 0.32, 0.92, 0.17, 0.20),
            ],
            "back",
            [{"Body": 1.0}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 1.0}],
            segs=7,
            belly_drop=0.10,
        )

    # Shaggy tufted tail
    tail_s = [
        (0.0, -1.52, 1.52, 0.11, 0.11),
        (0.0, -1.78, 1.12, 0.085, 0.085),
        (0.0, -1.92, 0.72, 0.065, 0.065),
    ]
    fm.sculpt_tube(tail_s, "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6)
    fm.sculpt_fur_tuft((0.0, -1.90, 0.76), (0.0, -2.02, 0.42), 0.12, "dark", {"Tail2": 1.0}, thick=0.07)

    # Heavy 3-segment columnar legs grounded cleanly at z=0.0
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_limb(
            (sx * 0.52, 0.72, 1.48), (sx * 0.54, 0.74, 0.82), (sx * 0.54, 0.76, 0.34), (sx * 0.55, 0.78, 0.10),
            (0.34, 0.29, 0.27, 0.29), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=10, foot_style="column",
        )
        fm.sculpt_limb(
            (sx * 0.50, -0.92, 1.38), (sx * 0.52, -0.86, 0.76), (sx * 0.52, -0.92, 0.32), (sx * 0.52, -0.88, 0.10),
            (0.35, 0.28, 0.26, 0.28), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=10, foot_style="column",
        )

    mesh_obj = fm.build_skinned_mesh("MammothMesh", rig, max_ao_dist=1.0, ground_ao_height=0.45)

    hz_specs = [
        ("HitZone_Body", "Body", (0.0, -0.15, 1.65), (0.86, 1.42, 0.88)),
        ("HitZone_Head", "Head", (0.0, 1.62, 1.88), (0.64, 0.74, 0.80)),
        ("HitZone_Legs_FL", "Fore.L", (0.54, 0.74, 0.72), (0.30, 0.32, 0.74)),
        ("HitZone_Legs_FR", "Fore.R", (-0.54, 0.74, 0.72), (0.30, 0.32, 0.74)),
        ("HitZone_Legs_HL", "Hind.L", (0.52, -0.88, 0.70), (0.30, 0.32, 0.72)),
        ("HitZone_Legs_HR", "Hind.R", (-0.52, -0.88, 0.70), (0.30, 0.32, 0.72)),
    ]
    fv2.add_hitzones(rig, hz_specs)

    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.35, heavy=True, has_trunk=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.55, half_width=0.84, leg_len=1.42, has_trunk=True)
    fv2.add_action(rig, "Idle", 72, _mammoth_anim_idle, loop=True)
    fv2.add_action(rig, "Walk", 44, _mammoth_anim_walk, loop=True)
    fv2.add_action(rig, "Run", 28, _mammoth_anim_run, loop=True)
    fv2.add_action(rig, "Stomp", 28, _mammoth_anim_stomp, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "mammoth", max_foot_z=0.52)

    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Stomp", "Hit", "Death"])


def main() -> None:
    results = [
        ("dire_wolf.glb", *build_dire_wolf(OUT_DIR / "dire_wolf.glb")),
        ("deer.glb", *build_deer(OUT_DIR / "deer.glb")),
        ("mammoth.glb", *build_mammoth(OUT_DIR / "mammoth.glb")),
    ]
    tot_kb = sum(kb for _, _, kb in results)
    for fn, tris, kb in results:
        print(f"VERIFIED {fn:18s} tris={tris:5d} {kb:4d} KB")
    print(f"Prototype 3 species complete | total={tot_kb} KB ({tot_kb / 1024.0:.2f} MB)")


if __name__ == "__main__":
    main()
