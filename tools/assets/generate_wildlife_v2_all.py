"""
Christ Fallow - Prehistoric Wildlife V2 Full Generator (Core + Winter, 19 GLBs)
================================================================================
Generates or refines all 19 Core + Winter wildlife GLBs under
`assets/models/wildlife/`:

Part A (11 Full Sculpted V2 Quadrupeds, 20-24 bones, COLOR_0 AO, transparent HitZones):
  - dire_wolf.glb, deer.glb, mammoth.glb (reusing proto sculpts + fixed Hit/Death)
  - cave_bear.glb, sabertooth.glb, tusked_boar.glb, slateback_boar.glb, reedjaw.glb,
    apex_crowned_stag.glb, apex_shadow_stalker.glb, winter/mammoth_alpha.glb

Part B (8 Articulated Flyers, Dinosaurs & Winter Woolly Rhino, polished from HEAD):
  - azhdarchid.glb, teratorn.glb, triceratops_{ironfrill,ochrefrill,redshield}.glb,
    tyrannosaurus_sandjaw.glb, velociraptor_embercrest.glb,
    winter/woolly_rhinoceros_winter.glb

Run:
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_wildlife_v2_all.py
Optional filter:
  .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_wildlife_v2_all.py -- --only=cave_bear,sabertooth
"""

import json
import math
import struct
import sys
from pathlib import Path

import bpy
from mathutils import Vector

SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent.parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import prehistoric_fauna_v2 as fv2
import generate_wildlife_v2_proto as proto

OUT_DIR = PROJECT_ROOT / "assets" / "models" / "wildlife"
ORIG_DIR = PROJECT_ROOT / "scratch" / "wildlife_v2" / "orig"


def _sm(x: float) -> float:
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)


def _quadruped_bones_21(
    hip_z: float,
    chest_z: float,
    neck_base: tuple[float, float, float],
    head_base: tuple[float, float, float],
    muzzle: tuple[float, float, float],
    jaw_head: tuple[float, float, float],
    jaw_tail: tuple[float, float, float],
    ear_base: tuple[float, float, float],
    ear_tip: tuple[float, float, float],
    tail_pts: list[tuple[float, float, float]],
    fore_pts: list[tuple[float, float, float]],  # (shoulder, elbow, ankle, foot) with +X
    hind_pts: list[tuple[float, float, float]],  # (hip, knee, hock, foot) with +X
) -> list[tuple[str, str | None, tuple[float, float, float], tuple[float, float, float]]]:
    defs = [
        ("Body", None, (0.0, hind_pts[0][1] * 0.72, hip_z), (0.0, 0.0, hip_z)),
        ("Chest", "Body", (0.0, 0.08, (hip_z + chest_z) * 0.5), (0.0, fore_pts[0][1], chest_z)),
        ("Neck", "Chest", neck_base, head_base),
        ("Head", "Neck", head_base, muzzle),
        ("Jaw", "Head", jaw_head, jaw_tail),
        ("Ear.L", "Head", ear_base, ear_tip),
        ("Ear.R", "Head", (-ear_base[0], ear_base[1], ear_base[2]), (-ear_tip[0], ear_tip[1], ear_tip[2])),
    ]
    prev = "Body"
    for ti in range(len(tail_pts) - 1):
        bname = "Tail" if ti == 0 else f"Tail{ti + 1}"
        defs.append((bname, prev, tail_pts[ti], tail_pts[ti + 1]))
        prev = bname

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        f0, f1, f2, f3 = [(sx * p[0], p[1], p[2]) for p in fore_pts]
        defs.extend([
            (f"Fore.{side}", "Chest", f0, f1),
            (f"LowerFore.{side}", f"Fore.{side}", f1, f2),
            (f"FootFore.{side}", f"LowerFore.{side}", f2, f3),
        ])
        h0, h1, h2, h3 = [(sx * p[0], p[1], p[2]) for p in hind_pts]
        defs.extend([
            (f"Hind.{side}", "Body", h0, h1),
            (f"LowerHind.{side}", f"Hind.{side}", h1, h2),
            (f"FootHind.{side}", f"LowerHind.{side}", h2, h3),
        ])
    return defs


def _make_gaits(
    walk_amp: float = 0.42,
    run_amp: float = 0.74,
    heavy: bool = False,
    gallop: bool = True,
    crawler: bool = False,
    neck_nod: float = 0.05,
    ear_droop: float = 0.0,
):
    """Build parameterized Idle / Walk / Run sample callables tailored cleanly per silhouette."""
    def _cleg(pref: str, phase: float, side: str, stride: float, knee: float, roll: float = 0.0):
        s = math.sin(phase)
        c = math.cos(phase)
        if crawler:
            sway = -stride * 0.75 * s
            lift = max(0.0, c) * 0.25
            return {
                f"{pref}.{side}": (0.0, (-0.18 if side == "L" else 0.18) * lift, sway * (1.0 if side == "L" else -1.0)),
                f"Lower{pref}.{side}": (0.0, 0.0, -0.18 * lift * (1.0 if side == "L" else -1.0)),
                f"Foot{pref}.{side}": (0.0, 0.0, 0.0),
            }
        flex = max(0.0, c)
        ext = max(0.0, -c)
        if pref == "Fore":
            return {
                f"Fore.{side}": (stride * s - knee * 0.3 * flex, 0.0, roll * s),
                f"LowerFore.{side}": (-knee * 0.75 * flex - 0.06 * ext, 0.0, 0.0),
                f"FootFore.{side}": (-0.28 * s + 0.35 * flex, 0.0, 0.0),
            }
        return {
            f"Hind.{side}": (stride * s + 0.14 * flex, 0.0, roll * s),
            f"LowerHind.{side}": (knee * 0.70 * flex - 0.18 * ext, 0.0, 0.0),
            f"FootHind.{side}": (-0.30 * s - 0.25 * flex, 0.0, 0.0),
        }

    def sample_idle(t: float):
        a = 2.0 * math.pi * t
        sw = math.sin(a)
        scan = math.sin(a * 0.5)
        turns = {
            "Body": (0.0, 0.015 * sw, 0.015 * scan),
            "Chest": ((0.032 if heavy else 0.04) * sw, 0.0, 0.03 * scan),
            "Neck": (-0.04 * sw - neck_nod * 0.5, 0.03 * scan, 0.12 * scan),
            "Head": (0.04 * sw + neck_nod * 0.4, -0.02 * scan, 0.15 * scan),
            "Jaw": (-0.03 * max(0.0, sw), 0.0, 0.0),
            "Ear.L": (ear_droop + 0.08 * max(0.0, math.sin(a * 2.0)), 0.0, 0.04 * sw),
            "Ear.R": (ear_droop + 0.08 * max(0.0, math.sin(a * 2.0 + 1.0)), 0.0, -0.04 * sw),
            "Tail": (-0.06 * sw, 0.0, (0.20 if crawler else 0.16) * math.sin(a * 1.5)),
            "Tail2": (-0.05 * sw, 0.0, (0.28 if crawler else 0.22) * math.sin(a * 1.5 - 0.7)),
            "Tail3": (0.0, 0.0, 0.32 * math.sin(a * 1.5 - 1.4)),
        }
        dz = (-0.008 if crawler else -0.014) * abs(math.sin(a * 0.5))
        return turns, (0.0, 0.0, dz)

    def sample_walk(t: float):
        ph = 2.0 * math.pi * t
        sway = math.sin(ph)
        knee = 0.44 if crawler else (0.55 if heavy else 0.72)
        turns = {
            "Body": (0.03 * math.cos(2.0 * ph), (0.05 if heavy else 0.04) * sway, (0.14 if crawler else 0.05) * sway),
            "Chest": (-0.03 * math.cos(2.0 * ph), -0.05 * sway, (-0.12 if crawler else -0.05) * sway),
            "Neck": (-neck_nod + 0.05 * math.cos(ph), 0.0, -0.05 * sway),
            "Head": (neck_nod - 0.05 * math.cos(ph), 0.0, 0.04 * sway),
            "Ear.L": (ear_droop, 0.0, 0.05 * sway),
            "Ear.R": (ear_droop, 0.0, -0.05 * sway),
            "Tail": (-0.08, 0.0, (0.28 if crawler else 0.18) * math.sin(ph - 0.7)),
            "Tail2": (-0.06, 0.0, (0.36 if crawler else 0.24) * math.sin(ph - 1.4)),
            "Tail3": (0.0, 0.0, 0.42 * math.sin(ph - 2.1)),
        }
        turns.update(_cleg("Fore", ph, "L", walk_amp, knee))
        turns.update(_cleg("Fore", ph + math.pi, "R", walk_amp, knee))
        turns.update(_cleg("Hind", ph + math.pi * 0.85, "R", walk_amp * 0.95, knee))
        turns.update(_cleg("Hind", ph + math.pi * 1.85, "L", walk_amp * 0.95, knee))
        bob = (0.025 if heavy else 0.045) * abs(math.sin(ph))
        return turns, (0.0, 0.04 * math.cos(ph), bob)

    def sample_run(t: float):
        ph = 2.0 * math.pi * t
        knee = 0.56 if crawler else (0.72 if heavy else 1.02)
        if gallop and not crawler:
            flex = math.sin(ph)
            turns = {
                "Body": (0.14 * flex, 0.0, 0.0),
                "Chest": (-0.16 * flex, 0.0, 0.0),
                "Neck": (-0.08 + 0.12 * flex, 0.0, 0.0),
                "Head": (0.08 - 0.10 * flex, 0.0, 0.0),
                "Ear.L": (-0.18 + ear_droop * 0.5, 0.0, 0.08),
                "Ear.R": (-0.18 + ear_droop * 0.5, 0.0, -0.08),
                "Tail": (-0.28 + 0.14 * flex, 0.0, 0.0),
                "Tail2": (-0.16 + 0.16 * flex, 0.0, 0.0),
            }
            turns.update(_cleg("Fore", ph, "L", run_amp, knee))
            turns.update(_cleg("Fore", ph + 0.36, "R", run_amp, knee))
            turns.update(_cleg("Hind", ph + math.pi, "L", run_amp, knee))
            turns.update(_cleg("Hind", ph + math.pi + 0.34, "R", run_amp, knee))
            bob = (0.10 if heavy else 0.14) * max(0.0, math.sin(ph + 0.35)) - (0.03 if heavy else 0.04)
            return turns, (0.0, 0.07 * math.cos(ph), bob)
        # Rapid heavy/crawler trot-charge
        sway = math.sin(ph)
        turns = {
            "Body": (0.04 * math.cos(2.0 * ph), 0.05 * sway, (0.20 if crawler else 0.06) * sway),
            "Chest": (-0.05 * math.cos(2.0 * ph), -0.05 * sway, (-0.18 if crawler else -0.06) * sway),
            "Neck": (-0.10, 0.0, -0.07 * sway),
            "Head": (0.10, 0.0, 0.07 * sway),
            "Ear.L": (ear_droop, 0.0, 0.07 * sway),
            "Ear.R": (ear_droop, 0.0, -0.07 * sway),
            "Tail": (-0.12, 0.0, (0.36 if crawler else 0.18) * math.sin(ph - 0.6)),
            "Tail2": (0.0, 0.0, (0.48 if crawler else 0.24) * math.sin(ph - 1.2)),
            "Tail3": (0.0, 0.0, 0.52 * math.sin(ph - 1.8)),
        }
        turns.update(_cleg("Fore", ph, "L", run_amp, knee))
        turns.update(_cleg("Fore", ph + math.pi, "R", run_amp, knee))
        turns.update(_cleg("Hind", ph + math.pi * 0.9, "R", run_amp, knee))
        turns.update(_cleg("Hind", ph + math.pi * 1.9, "L", run_amp, knee))
        bob = (0.04 if crawler else 0.07) * abs(math.sin(ph))
        return turns, (0.0, 0.06 * math.cos(ph), bob)

    return sample_idle, sample_walk, sample_run


# ==============================================================================
# 4. CAVE BEAR (Shaggy humped titan + tearing Swipe attack)
# ==============================================================================

def _bear_anim_swipe(t: float):
    # Wind-up rear -> sweeping right paw strike -> drop back onto planted paws
    if t < 0.36:
        u = _sm(t / 0.36)
        rear, strike = u, 0.0
    elif t < 0.64:
        u = _sm((t - 0.36) / 0.28)
        rear, strike = 1.0 - 0.55 * u, u
    else:
        u = _sm((t - 0.64) / 0.36)
        rear, strike = 0.45 * (1.0 - u), 1.0 - u

    turns = {
        "Body": (0.42 * rear - 0.10 * strike, 0.08 * rear, -0.22 * strike),
        "Chest": (0.18 * rear, -0.10 * rear, -0.28 * strike),
        "Neck": (-0.18 * rear + 0.12 * strike, 0.0, 0.15 * strike),
        "Head": (0.20 * rear + 0.10 * strike, 0.0, 0.20 * strike),
        "Jaw": (-0.42 * max(rear, strike), 0.0, 0.0),
        "Fore.R": (0.85 * rear + 0.42 * strike, 0.0, -0.35 * rear + 0.68 * strike),
        "LowerFore.R": (-0.65 * rear - 0.20 * strike, 0.0, 0.0),
        "Fore.L": (0.48 * rear - 0.15 * strike, 0.0, 0.18 * rear),
        "LowerFore.L": (-0.52 * rear, 0.0, 0.0),
        "Hind.L": (-0.36 * rear + 0.08 * strike, 0.0, 0.0),
        "Hind.R": (-0.32 * rear + 0.08 * strike, 0.0, 0.0),
    }
    return turns, (0.0, -0.10 * rear + 0.28 * strike, 0.32 * rear - 0.08 * strike)


def build_cave_bear(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.22, 0.13, 0.08),
        "back": (0.12, 0.075, 0.05),
        "belly": (0.34, 0.22, 0.14),
        "accent": (0.58, 0.44, 0.28),
        "dark": (0.07, 0.06, 0.06),
        "bone": (0.88, 0.84, 0.74),
        "nose": (0.05, 0.04, 0.04),
        "inner_ear": (0.38, 0.23, 0.17),
        "brow": (0.14, 0.085, 0.055),
        "eye": (0.06, 0.04, 0.03),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = _quadruped_bones_21(
        hip_z=1.08, chest_z=1.18,
        neck_base=(0.0, 0.64, 1.24), head_base=(0.0, 0.96, 1.32), muzzle=(0.0, 1.40, 1.24),
        jaw_head=(0.0, 1.00, 1.16), jaw_tail=(0.0, 1.36, 1.11),
        ear_base=(0.24, 0.94, 1.46), ear_tip=(0.34, 0.90, 1.59),
        tail_pts=[(0.0, -1.04, 1.14), (0.0, -1.24, 1.04), (0.0, -1.32, 0.94)],
        fore_pts=[(0.38, 0.56, 1.10), (0.40, 0.54, 0.62), (0.40, 0.58, 0.24), (0.41, 0.68, 0.0)],
        hind_pts=[(0.36, -0.72, 1.06), (0.38, -0.58, 0.60), (0.38, -0.78, 0.24), (0.39, -0.68, 0.0)],
    )
    rig = fv2.build_quadruped_rig("CaveBear", bones)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -1.06, 1.08, 0.26, 0.28),
        (0.0, -0.72, 1.12, 0.44, 0.48),
        (0.0, -0.25, 1.12, 0.50, 0.54),
        (0.0, 0.24, 1.18, 0.54, 0.60),
        (0.0, 0.62, 1.28, 0.52, 0.58),   # Massive grizzly shoulder hump
        (0.0, 0.88, 1.32, 0.36, 0.40),
        (0.0, 1.08, 1.32, 0.31, 0.32),
        (0.0, 1.28, 1.26, 0.19, 0.18),
        (0.0, 1.46, 1.22, 0.13, 0.12),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.7, "Chest": 0.3},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.06, belly_drop=0.09, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    # Muzzle blaze, wet black nose, articulated lower jaw, canine teeth & fangs, broad chest chevron ruff
    fm.sculpt_tube([(0.0, 1.24, 1.26, 0.17, 0.12), (0.0, 1.44, 1.22, 0.12, 0.10)], "accent", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 1.44, 1.25, 0.09, 0.08), (0.0, 1.54, 1.22, 0.065, 0.055)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 1.02, 1.15, 0.18, 0.09), (0.0, 1.38, 1.12, 0.10, 0.06)], "accent", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)
    fm.sculpt_fur_tuft((0.0, 0.72, 0.96), (0.0, 0.62, 0.68), 0.24, "accent", {"Chest": 0.8, "Neck": 0.2}, thick=0.08)

    # Stubby rounded bear tail
    fm.sculpt_tube([(0.0, -1.04, 1.14, 0.10, 0.10), (0.0, -1.24, 1.04, 0.075, 0.075), (0.0, -1.32, 0.94, 0.035, 0.035)], "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_curved_horn([(sx * 0.085, 1.34, 1.18), (sx * 0.082, 1.35, 1.09)], [0.022, 0.005], "bone", "Head", segs=5)
        fm.sculpt_ear((sx * 0.23, 0.94, 1.44), (sx * 0.34, 0.90, 1.60), 0.10, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.04)
        fm.sculpt_eye((sx * 0.21, 1.18, 1.34), 0.044, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_fur_tuft((sx * 0.28, 0.76, 1.24), (sx * 0.44, 0.52, 0.98), 0.14, "back", {"Neck": 0.5, "Chest": 0.5}, thick=0.06)

        fm.sculpt_limb(
            (sx * 0.38, 0.56, 1.10), (sx * 0.40, 0.54, 0.62), (sx * 0.40, 0.58, 0.24), (sx * 0.41, 0.68, 0.05),
            (0.24, 0.18, 0.15, 0.175), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.36, -0.72, 1.06), (sx * 0.38, -0.58, 0.60), (sx * 0.38, -0.78, 0.24), (sx * 0.39, -0.68, 0.05),
            (0.26, 0.18, 0.15, 0.175), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("CaveBearMesh", rig, max_ao_dist=0.90, ground_ao_height=0.38)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.05, 1.16), (0.56, 1.05, 0.58)),
        ("HitZone_Head", "Head", (0.0, 1.18, 1.26), (0.34, 0.42, 0.34)),
        ("HitZone_Legs_FL", "Fore.L", (0.40, 0.56, 0.56), (0.22, 0.24, 0.58)),
        ("HitZone_Legs_FR", "Fore.R", (-0.40, 0.56, 0.56), (0.22, 0.24, 0.58)),
        ("HitZone_Legs_HL", "Hind.L", (0.38, -0.70, 0.54), (0.22, 0.26, 0.56)),
        ("HitZone_Legs_HR", "Hind.R", (-0.38, -0.70, 0.54), (0.22, 0.26, 0.56)),
    ])

    s_idle, s_walk, s_run = _make_gaits(walk_amp=0.36, run_amp=0.58, heavy=True, gallop=True)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.15, heavy=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.12, half_width=0.53, leg_len=1.08)
    fv2.add_action(rig, "Idle", 68, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 38, s_walk, loop=True)
    fv2.add_action(rig, "Run", 24, s_run, loop=True)
    fv2.add_action(rig, "Swipe", 22, _bear_anim_swipe, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "cave_bear")
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Swipe", "Hit", "Death"])


# ==============================================================================
# 5. SABERTOOTH TIGER (Broad-chested Smilodon + huge curved twin ivory sabers)
# ==============================================================================

def _saber_anim_bite(t: float):
    if t < 0.32:
        u = _sm(t / 0.32)
        crouch, lunge, jaw = u, 0.0, -0.68 * u
    elif t < 0.58:
        u = _sm((t - 0.32) / 0.26)
        crouch, lunge, jaw = 1.0 - 0.7 * u, u, -0.68 + 0.62 * u
    else:
        u = _sm((t - 0.58) / 0.42)
        crouch, lunge, jaw = 0.3 * (1.0 - u), 1.0 - u, -0.06 * (1.0 - u)
    turns = {
        "Body": (-0.18 * crouch + 0.14 * lunge, 0.0, 0.0),
        "Chest": (0.24 * crouch - 0.20 * lunge, 0.0, 0.0),
        "Neck": (-0.16 * crouch + 0.24 * lunge, 0.0, 0.0),
        "Head": (0.22 * crouch + 0.14 * lunge, 0.0, 0.0),
        "Jaw": (jaw, 0.0, 0.0),
        "Fore.L": (0.52 * lunge - 0.28 * crouch, 0.0, 0.0),
        "LowerFore.L": (-0.48 * crouch, 0.0, 0.0),
        "Fore.R": (0.48 * lunge - 0.28 * crouch, 0.0, 0.0),
        "LowerFore.R": (-0.48 * crouch, 0.0, 0.0),
        "Hind.L": (-0.34 * lunge, 0.0, 0.0),
        "Hind.R": (-0.34 * lunge, 0.0, 0.0),
    }
    return turns, (0.0, -0.15 * crouch + 0.40 * lunge, -0.12 * crouch + 0.10 * math.sin(lunge * math.pi))


def build_sabertooth(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.63, 0.40, 0.17),
        "back": (0.31, 0.16, 0.07),
        "belly": (0.85, 0.76, 0.58),
        "accent": (0.45, 0.25, 0.10),
        "dark": (0.10, 0.08, 0.07),
        "bone": (0.94, 0.90, 0.79),
        "nose": (0.12, 0.08, 0.08),
        "inner_ear": (0.48, 0.30, 0.24),
        "brow": (0.24, 0.13, 0.06),
        "eye": (0.92, 0.56, 0.08),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = _quadruped_bones_21(
        hip_z=0.92, chest_z=1.02,
        neck_base=(0.0, 0.62, 1.06), head_base=(0.0, 0.90, 1.14), muzzle=(0.0, 1.26, 1.08),
        jaw_head=(0.0, 0.94, 1.00), jaw_tail=(0.0, 1.22, 0.95),
        ear_base=(0.16, 0.88, 1.24), ear_tip=(0.24, 0.84, 1.38),
        tail_pts=[(0.0, -0.82, 0.94), (0.0, -1.04, 0.86), (0.0, -1.20, 0.74)],
        fore_pts=[(0.26, 0.48, 0.96), (0.28, 0.42, 0.52), (0.27, 0.48, 0.18), (0.28, 0.56, 0.0)],
        hind_pts=[(0.24, -0.60, 0.90), (0.26, -0.44, 0.50), (0.26, -0.68, 0.22), (0.26, -0.58, 0.0)],
    )
    rig = fv2.build_quadruped_rig("Sabertooth", bones)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -0.84, 0.92, 0.16, 0.19),
        (0.0, -0.56, 0.92, 0.27, 0.30),
        (0.0, -0.18, 0.92, 0.26, 0.30),
        (0.0, 0.22, 0.98, 0.32, 0.36),
        (0.0, 0.54, 1.04, 0.34, 0.38),   # Powerful muscular forequarters
        (0.0, 0.76, 1.10, 0.26, 0.28),
        (0.0, 0.96, 1.14, 0.25, 0.24),
        (0.0, 1.14, 1.10, 0.16, 0.15),
        (0.0, 1.30, 1.06, 0.11, 0.10),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.036, belly_drop=0.05, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    # Nose, lower jaw, and bobtail with dark tip
    fm.sculpt_tube([(0.0, 1.26, 1.08, 0.078, 0.065), (0.0, 1.35, 1.06, 0.052, 0.044)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 0.94, 0.99, 0.14, 0.075), (0.0, 1.22, 0.96, 0.08, 0.046)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, -0.82, 0.94, 0.068, 0.068), (0.0, -1.04, 0.86, 0.056, 0.056), (0.0, -1.20, 0.74, 0.045, 0.045)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6, mat_top="back")

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Iconic twin curved ivory saber fangs descending boldly past lower jaw!
        saber = [
            (sx * 0.088, 1.24, 1.02),
            (sx * 0.088, 1.27, 0.94),
            (sx * 0.085, 1.26, 0.85),
            (sx * 0.080, 1.22, 0.77),
        ]
        fm.sculpt_curved_horn(saber, [0.024, 0.020, 0.013, 0.004], "bone", "Head", segs=6)
        fm.sculpt_ear((sx * 0.16, 0.88, 1.23), (sx * 0.25, 0.84, 1.38), 0.085, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.04)
        fm.sculpt_eye((sx * 0.165, 1.08, 1.17), 0.044, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_fur_tuft((sx * 0.18, 0.84, 1.06), (sx * 0.30, 0.62, 0.88), 0.08, "accent", {"Neck": 0.6, "Head": 0.4}, thick=0.036)

        fm.sculpt_limb(
            (sx * 0.26, 0.48, 0.96), (sx * 0.28, 0.42, 0.52), (sx * 0.27, 0.48, 0.18), (sx * 0.28, 0.56, 0.04),
            (0.155, 0.108, 0.082, 0.095), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.24, -0.60, 0.90), (sx * 0.26, -0.44, 0.50), (sx * 0.26, -0.68, 0.22), (sx * 0.26, -0.58, 0.04),
            (0.165, 0.105, 0.076, 0.088), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("SabertoothMesh", rig, max_ao_dist=0.80, ground_ao_height=0.32)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.05, 0.95), (0.36, 0.90, 0.40)),
        ("HitZone_Head", "Head", (0.0, 1.08, 1.06), (0.28, 0.38, 0.34)),
        ("HitZone_Legs_FL", "Fore.L", (0.27, 0.48, 0.48), (0.15, 0.18, 0.50)),
        ("HitZone_Legs_FR", "Fore.R", (-0.27, 0.48, 0.48), (0.15, 0.18, 0.50)),
        ("HitZone_Legs_HL", "Hind.L", (0.26, -0.58, 0.45), (0.15, 0.20, 0.47)),
        ("HitZone_Legs_HR", "Hind.R", (-0.26, -0.58, 0.45), (0.15, 0.20, 0.47)),
    ])

    s_idle, s_walk, s_run = _make_gaits(walk_amp=0.44, run_amp=0.78, heavy=False, gallop=True)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.0, heavy=False)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.92, half_width=0.34, leg_len=0.92)
    fv2.add_action(rig, "Idle", 64, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 32, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    fv2.add_action(rig, "Bite", 18, _saber_anim_bite, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "sabertooth")
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Bite", "Hit", "Death"])


# ==============================================================================
# 6 & 7. TUSKED BOAR & SLATEBACK BOAR (Heavy tusks + bristle spine; BOAR is MOUNT)
# ==============================================================================

def _boar_anim_gore(t: float):
    # Low head dip -> upward sweeping tusk gore!
    if t < 0.35:
        u = _sm(t / 0.35)
        dip, gore = u, 0.0
    elif t < 0.62:
        u = _sm((t - 0.35) / 0.27)
        dip, gore = 1.0 - u, u
    else:
        u = _sm((t - 0.62) / 0.38)
        dip, gore = 0.0, 1.0 - u
    turns = {
        "Body": (-0.12 * dip + 0.10 * gore, 0.0, 0.0),
        "Chest": (0.14 * dip - 0.14 * gore, 0.0, 0.0),
        "Neck": (0.28 * dip - 0.34 * gore, 0.0, 0.22 * gore),
        "Head": (0.30 * dip - 0.42 * gore, 0.0, 0.28 * gore),
        "Jaw": (-0.28 * gore, 0.0, 0.0),
        "Fore.L": (0.34 * gore - 0.18 * dip, 0.0, 0.0),
        "Fore.R": (0.30 * gore - 0.18 * dip, 0.0, 0.0),
    }
    return turns, (0.0, -0.08 * dip + 0.32 * gore, -0.05 * dip + 0.06 * gore)


def _build_boar_common(out_path: Path, is_slateback: bool) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.06 if is_slateback else 1.0
    if is_slateback:
        palette = {
            "coat": (0.24, 0.26, 0.29),
            "back": (0.11, 0.12, 0.15),
            "belly": (0.38, 0.39, 0.40),
            "accent": (0.60, 0.62, 0.65),
            "dark": (0.07, 0.07, 0.08),
            "bone": (0.91, 0.87, 0.76),
            "nose": (0.32, 0.29, 0.30),
            "inner_ear": (0.34, 0.25, 0.24),
            "brow": (0.14, 0.15, 0.18),
            "eye": (0.86, 0.42, 0.08),
        }
    else:
        palette = {
            "coat": (0.24, 0.16, 0.11),
            "back": (0.11, 0.08, 0.06),
            "belly": (0.43, 0.34, 0.24),
            "accent": (0.56, 0.46, 0.34),
            "dark": (0.08, 0.07, 0.06),
            "bone": (0.92, 0.88, 0.74),
            "nose": (0.46, 0.30, 0.27),
            "inner_ear": (0.44, 0.26, 0.22),
            "brow": (0.14, 0.10, 0.08),
            "eye": (0.08, 0.05, 0.03),
        }
    mats = fv2.build_fauna_materials(palette)
    bones = _quadruped_bones_21(
        hip_z=0.92 * sc, chest_z=0.98 * sc,
        neck_base=(0.0, 0.42 * sc, 1.02 * sc), head_base=(0.0, 0.70 * sc, 1.04 * sc), muzzle=(0.0, 1.18 * sc, 0.90 * sc),
        jaw_head=(0.0, 0.76 * sc, 0.88 * sc), jaw_tail=(0.0, 1.12 * sc, 0.80 * sc),
        ear_base=(0.18 * sc, 0.68 * sc, 1.22 * sc), ear_tip=(0.30 * sc, 0.60 * sc, 1.40 * sc),
        tail_pts=[(0.0, -0.92 * sc, 1.02 * sc), (0.0, -1.16 * sc, 0.80 * sc), (0.0, -1.24 * sc, 0.54 * sc)],
        fore_pts=[(0.26 * sc, 0.46 * sc, 0.92 * sc), (0.28 * sc, 0.44 * sc, 0.50 * sc), (0.28 * sc, 0.46 * sc, 0.20 * sc), (0.29 * sc, 0.52 * sc, 0.0)],
        hind_pts=[(0.24 * sc, -0.66 * sc, 0.88 * sc), (0.26 * sc, -0.52 * sc, 0.48 * sc), (0.26 * sc, -0.72 * sc, 0.20 * sc), (0.27 * sc, -0.64 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig("SlatebackBoar" if is_slateback else "TuskedBoar", bones)
    fm = fv2.FaunaMesh(mats)

    # Barrel-chested boar torso: Keep dorsal height at y=0.15 around 1.38m & head max_z <= 1.48m for BOAR seat & Hunting Bow!
    stations = [
        (0.0, -0.94 * sc, 0.94 * sc, 0.22 * sc, 0.24 * sc),
        (0.0, -0.64 * sc, 0.96 * sc, 0.36 * sc, 0.38 * sc),
        (0.0, -0.22 * sc, 0.96 * sc, 0.40 * sc, 0.41 * sc),
        (0.0, 0.16 * sc, 0.97 * sc, 0.42 * sc, 0.42 * sc),   # dorsal top ~1.40m (saddle area)
        (0.0, 0.50 * sc, 1.02 * sc, 0.40 * sc, 0.42 * sc),   # hunched shoulder ~1.44m
        (0.0, 0.72 * sc, 1.04 * sc, 0.30 * sc, 0.32 * sc),
        (0.0, 0.92 * sc, 1.00 * sc, 0.24 * sc, 0.25 * sc),
        (0.0, 1.12 * sc, 0.92 * sc, 0.14 * sc, 0.14 * sc),
        (0.0, 1.28 * sc, 0.88 * sc, 0.105 * sc, 0.105 * sc),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.88, "Chest": 0.12}, {"Body": 0.45, "Chest": 0.55},
        {"Chest": 0.82, "Body": 0.18}, {"Chest": 0.92, "Neck": 0.08}, {"Neck": 0.7, "Chest": 0.3},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.055, belly_drop=0.07, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    # Flat circular snout disk + lower jaw
    fm.sculpt_tube([(0.0, 1.26 * sc, 0.88 * sc, 0.11 * sc, 0.11 * sc), (0.0, 1.34 * sc, 0.88 * sc, 0.088 * sc, 0.088 * sc)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=10)
    fm.sculpt_tube([(0.0, 0.78 * sc, 0.86 * sc, 0.15 * sc, 0.08 * sc), (0.0, 1.18 * sc, 0.81 * sc, 0.085 * sc, 0.055 * sc)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)

    # Dorsal prehistoric bristle mohawk spine tufts (accent tips on slateback!)
    spine_pts = [
        (0.0, 0.74 * sc, 1.32 * sc, 0.08, 0.15),
        (0.0, 0.48 * sc, 1.42 * sc, 0.09, 0.16),
        (0.0, 0.15 * sc, 1.37 * sc, 0.07, 0.11),
        (0.0, -0.25 * sc, 1.33 * sc, 0.06, 0.09),
        (0.0, -0.62 * sc, 1.28 * sc, 0.05, 0.08),
    ]
    for cy_s, cz_s, w_s, h_s in [(p[1], p[2], p[3], p[4]) for p in spine_pts]:
        bone = "Chest" if cy_s >= 0.0 else "Body"
        mat_s = "accent" if is_slateback else "back"
        fm.sculpt_fur_tuft((0.0, cy_s, cz_s - 0.04), (0.0, cy_s - 0.16, cz_s + h_s * 0.72), w_s, mat_s, {bone: 1.0}, thick=0.042)

    # Tufted boar tail
    fm.sculpt_tube([(0.0, -0.92 * sc, 1.02 * sc, 0.055, 0.055), (0.0, -1.16 * sc, 0.80 * sc, 0.040, 0.040), (0.0, -1.24 * sc, 0.54 * sc, 0.025, 0.025)], "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6)
    fm.sculpt_fur_tuft((0.0, -1.23 * sc, 0.58 * sc), (0.0, -1.28 * sc, 0.36 * sc), 0.068, "accent" if is_slateback else "dark", {"Tail2": 1.0}, thick=0.04)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Thick sweeping ivory boar tusks (staying well below z=1.42m for bow clearance)
        t_len = 1.24 if is_slateback else 1.0
        tusk = [
            (sx * 0.11 * sc, 1.12 * sc, 0.86 * sc),
            (sx * 0.24 * sc * t_len, 1.24 * sc, 0.90 * sc),
            (sx * 0.34 * sc * t_len, 1.26 * sc, 1.04 * sc),
            (sx * 0.30 * sc * t_len, 1.18 * sc, 1.20 * sc),
        ]
        fm.sculpt_curved_horn(tusk, [0.042, 0.034, 0.022, 0.006], "bone", "Jaw", segs=6)
        # Smaller secondary upper tusks / cheek warts
        fm.sculpt_curved_horn([(sx * 0.12 * sc, 1.08 * sc, 0.92 * sc), (sx * 0.21 * sc, 1.14 * sc, 0.99 * sc)], [0.024, 0.008], "bone", "Head", segs=5)
        fm.sculpt_ear((sx * 0.18 * sc, 0.68 * sc, 1.20 * sc), (sx * 0.32 * sc, 0.58 * sc, 1.39 * sc), 0.095, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.04)
        fm.sculpt_eye((sx * 0.195 * sc, 0.98 * sc, 1.06 * sc), 0.038, sx, "eye", "glint", "brow", "Head", brow=True)

        fm.sculpt_limb(
            (sx * 0.26 * sc, 0.46 * sc, 0.92 * sc), (sx * 0.28 * sc, 0.44 * sc, 0.50 * sc),
            (sx * 0.28 * sc, 0.46 * sc, 0.20 * sc), (sx * 0.29 * sc, 0.52 * sc, 0.04),
            (0.155 * sc, 0.105 * sc, 0.072 * sc, 0.082 * sc), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="hoof",
        )
        fm.sculpt_limb(
            (sx * 0.24 * sc, -0.66 * sc, 0.88 * sc), (sx * 0.26 * sc, -0.52 * sc, 0.48 * sc),
            (sx * 0.26 * sc, -0.72 * sc, 0.20 * sc), (sx * 0.27 * sc, -0.64 * sc, 0.04),
            (0.165 * sc, 0.108 * sc, 0.072 * sc, 0.082 * sc), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="hoof",
        )

    mname = "SlatebackBoarMesh" if is_slateback else "TuskedBoarMesh"
    mesh_obj = fm.build_skinned_mesh(mname, rig, max_ao_dist=0.80, ground_ao_height=0.32)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.08 * sc, 0.96 * sc), (0.42 * sc, 0.92 * sc, 0.42 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.02 * sc, 1.02 * sc), (0.30 * sc, 0.40 * sc, 0.36 * sc)),
        ("HitZone_Legs_FL", "Fore.L", (0.28 * sc, 0.46 * sc, 0.46 * sc), (0.15, 0.18, 0.48 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.28 * sc, 0.46 * sc, 0.46 * sc), (0.15, 0.18, 0.48 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.26 * sc, -0.66 * sc, 0.44 * sc), (0.15, 0.20, 0.46 * sc)),
        ("HitZone_Legs_HR", "Hind.R", (-0.26 * sc, -0.66 * sc, 0.44 * sc), (0.15, 0.20, 0.46 * sc)),
    ])

    s_idle, s_walk, s_run = _make_gaits(walk_amp=0.40, run_amp=0.72, heavy=True, gallop=True)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=0.95, heavy=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.94 * sc, half_width=0.41 * sc, leg_len=0.90 * sc)
    fv2.add_action(rig, "Idle", 64, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 32, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    fv2.add_action(rig, "Bite", 18, _boar_anim_gore, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Bite", "Hit", "Death"])


# ==============================================================================
# 8. REEDJAW (Prehistoric river crocodilian / phytosaur; low crawler)
# ==============================================================================

def _reedjaw_anim_bite(t: float):
    if t < 0.30:
        u = _sm(t / 0.30)
        coil, snap, jaw = u, 0.0, -0.58 * u
    elif t < 0.56:
        u = _sm((t - 0.30) / 0.26)
        coil, snap, jaw = 1.0 - 0.8 * u, u, -0.58 + 0.56 * u
    else:
        u = _sm((t - 0.56) / 0.44)
        coil, snap, jaw = 0.2 * (1.0 - u), 1.0 - u, -0.02 * (1.0 - u)
    turns = {
        "Body": (0.0, 0.0, 0.14 * coil - 0.16 * snap),
        "Chest": (0.0, 0.0, -0.18 * coil + 0.14 * snap),
        "Neck": (-0.14 * coil + 0.18 * snap, 0.0, 0.0),
        "Head": (-0.18 * coil + 0.22 * snap, 0.0, 0.0),
        "Jaw": (jaw, 0.0, 0.0),
        "Tail": (0.0, 0.0, -0.24 * snap),
        "Tail2": (0.0, 0.0, -0.35 * snap),
        "Tail3": (0.0, 0.0, -0.40 * snap),
    }
    return turns, (0.0, -0.10 * coil + 0.38 * snap, 0.06 * snap)


def build_reedjaw(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.19, 0.28, 0.16),
        "back": (0.10, 0.14, 0.09),
        "belly": (0.64, 0.57, 0.37),
        "accent": (0.32, 0.38, 0.20),
        "dark": (0.08, 0.09, 0.07),
        "bone": (0.90, 0.86, 0.72),
        "nose": (0.12, 0.15, 0.10),
        "inner_ear": (0.18, 0.22, 0.14),
        "brow": (0.11, 0.16, 0.09),
        "eye": (0.88, 0.64, 0.08),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = _quadruped_bones_21(
        hip_z=0.38, chest_z=0.40,
        neck_base=(0.0, 0.56, 0.42), head_base=(0.0, 0.88, 0.46), muzzle=(0.0, 1.56, 0.38),
        jaw_head=(0.0, 0.90, 0.34), jaw_tail=(0.0, 1.52, 0.31),
        ear_base=(0.18, 0.92, 0.50), ear_tip=(0.24, 0.88, 0.56),
        tail_pts=[(0.0, -0.78, 0.34), (0.0, -1.24, 0.26), (0.0, -1.68, 0.20), (0.0, -2.08, 0.16)],
        fore_pts=[(0.34, 0.46, 0.36), (0.48, 0.48, 0.22), (0.46, 0.54, 0.09), (0.50, 0.64, 0.0)],
        hind_pts=[(0.32, -0.54, 0.34), (0.46, -0.50, 0.20), (0.44, -0.58, 0.08), (0.48, -0.48, 0.0)],
    )
    rig = fv2.build_quadruped_rig("Reedjaw", bones)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -0.80, 0.34, 0.22, 0.16),
        (0.0, -0.48, 0.36, 0.36, 0.22),
        (0.0, 0.0, 0.38, 0.42, 0.24),
        (0.0, 0.48, 0.40, 0.38, 0.22),
        (0.0, 0.78, 0.43, 0.26, 0.17),
        (0.0, 1.00, 0.45, 0.24, 0.13),
        (0.0, 1.24, 0.42, 0.16, 0.09),
        (0.0, 1.54, 0.39, 0.105, 0.068),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Body": 0.45, "Chest": 0.55},
        {"Chest": 0.9, "Body": 0.1}, {"Neck": 0.8, "Chest": 0.2},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=12, ridge=0.025, belly_drop=0.02, mat_top="back", mat_bot="belly", zone_stations=(0, 5))

    # Articulated lower jaw & long keeled 3-bone crocodilian paddle tail
    fm.sculpt_tube([(0.0, 0.90, 0.35, 0.21, 0.075), (0.0, 1.22, 0.33, 0.14, 0.06), (0.0, 1.52, 0.32, 0.09, 0.048)], "belly", [{"Jaw": 1.0}] * 3, segs=8)
    tail_s = [
        (0.0, -0.78, 0.34, 0.20, 0.16),
        (0.0, -1.24, 0.26, 0.13, 0.15),
        (0.0, -1.68, 0.20, 0.075, 0.13),
        (0.0, -2.08, 0.16, 0.032, 0.09),
    ]
    fm.sculpt_tube(tail_s, "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")

    # Twin rows of dorsal osteoderm scutes & raised brows & interlocking ivory teeth
    for sx in (-1, 1):
        side = "L" if sx > 0 else "R"
        for yi, sc_y in enumerate([-1.40, -1.05, -0.68, -0.35, 0.0, 0.35, 0.68]):
            b = "Tail2" if sc_y < -1.1 else ("Tail" if sc_y < -0.75 else ("Body" if sc_y < 0.1 else "Chest"))
            cz = 0.26 if sc_y < -1.1 else (0.36 if sc_y < -0.7 else 0.54)
            fm.sculpt_curved_horn([(sx * 0.10, sc_y + 0.08, cz - 0.02), (sx * 0.12, sc_y - 0.08, cz + 0.11)], [0.052, 0.014], "back", b, segs=4)

        # Interlocking upper & lower teeth
        for ty in (1.14, 1.24, 1.34, 1.44):
            fm.sculpt_curved_horn([(sx * 0.11, ty, 0.37), (sx * 0.11, ty, 0.31)], [0.015, 0.004], "bone", "Head", segs=4)
            fm.sculpt_curved_horn([(sx * 0.10, ty + 0.04, 0.34), (sx * 0.10, ty + 0.04, 0.40)], [0.014, 0.004], "bone", "Jaw", segs=4)

        fm.sculpt_eye((sx * 0.15, 0.98, 0.50), 0.042, sx, "eye", "glint", "brow", "Head", brow=True)

        # Sprawling armored legs
        fm.sculpt_limb(
            (sx * 0.34, 0.46, 0.36), (sx * 0.48, 0.48, 0.22), (sx * 0.46, 0.54, 0.09), (sx * 0.50, 0.64, 0.03),
            (0.145, 0.105, 0.085, 0.105), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.32, -0.54, 0.34), (sx * 0.46, -0.50, 0.20), (sx * 0.44, -0.58, 0.08), (sx * 0.48, -0.48, 0.03),
            (0.16, 0.11, 0.085, 0.105), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("ReedjawMesh", rig, max_ao_dist=0.75, ground_ao_height=0.22)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.10, 0.38), (0.45, 1.05, 0.26)),
        ("HitZone_Head", "Head", (0.0, 1.22, 0.40), (0.28, 0.44, 0.20)),
        ("HitZone_Legs_FL", "Fore.L", (0.44, 0.50, 0.22), (0.18, 0.20, 0.24)),
        ("HitZone_Legs_FR", "Fore.R", (-0.44, 0.50, 0.22), (0.18, 0.20, 0.24)),
        ("HitZone_Legs_HL", "Hind.L", (0.42, -0.54, 0.20), (0.18, 0.20, 0.22)),
        ("HitZone_Legs_HR", "Hind.R", (-0.42, -0.54, 0.20), (0.18, 0.20, 0.22)),
    ])

    s_idle, s_walk, s_run = _make_gaits(walk_amp=0.38, run_amp=0.62, heavy=False, gallop=False, crawler=True, neck_nod=0.02)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=0.8, heavy=False, low_crawler=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.38, half_width=0.40, leg_len=0.36, low_crawler=True)
    fv2.add_action(rig, "Idle", 64, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 32, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    fv2.add_action(rig, "Bite", 18, _reedjaw_anim_bite, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "reedjaw", low_crawler=True)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Bite", "Hit", "Death"])


# ==============================================================================
# 9. APEX CROWNED STAG (Megaloceros giant stag + royal multi-tined golden crown)
# ==============================================================================

def _stag_anim_charge(t: float):
    if t < 0.34:
        u = _sm(t / 0.34)
        dip, gore = u, 0.0
    elif t < 0.64:
        u = _sm((t - 0.34) / 0.30)
        dip, gore = 1.0 - 0.7 * u, u
    else:
        u = _sm((t - 0.64) / 0.36)
        dip, gore = 0.3 * (1.0 - u), 1.0 - u
    turns = {
        "Body": (-0.10 * dip + 0.12 * gore, 0.0, 0.0),
        "Chest": (0.14 * dip - 0.14 * gore, 0.0, 0.0),
        "Neck": (0.48 * dip + 0.25 * gore, 0.0, 0.24 * gore),
        "Head": (0.45 * dip - 0.35 * gore, 0.0, 0.32 * gore),
        "Fore.L": (0.55 * gore - 0.25 * dip, 0.0, 0.0),
        "LowerFore.L": (-0.42 * dip, 0.0, 0.0),
        "Fore.R": (0.48 * gore - 0.25 * dip, 0.0, 0.0),
        "LowerFore.R": (-0.42 * dip, 0.0, 0.0),
        "Hind.L": (-0.34 * gore, 0.0, 0.0),
        "Hind.R": (-0.34 * gore, 0.0, 0.0),
    }
    return turns, (0.0, -0.14 * dip + 0.42 * gore, -0.06 * dip + 0.08 * math.sin(gore * math.pi))


def build_apex_crowned_stag(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.24
    palette = {
        "coat": (0.49, 0.28, 0.13),
        "back": (0.20, 0.11, 0.06),
        "belly": (0.82, 0.74, 0.58),
        "accent": (0.90, 0.85, 0.72),
        "dark": (0.08, 0.07, 0.07),
        "bone": (0.87, 0.75, 0.46),
        "nose": (0.05, 0.04, 0.04),
        "inner_ear": (0.58, 0.42, 0.34),
        "brow": (0.24, 0.13, 0.06),
        "eye": (0.82, 0.48, 0.10),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = _quadruped_bones_21(
        hip_z=1.08 * sc, chest_z=1.18 * sc,
        neck_base=(0.0, 0.56 * sc, 1.22 * sc), head_base=(0.0, 0.88 * sc, 1.56 * sc), muzzle=(0.0, 1.40 * sc, 1.48 * sc),
        jaw_head=(0.0, 0.96 * sc, 1.42 * sc), jaw_tail=(0.0, 1.32 * sc, 1.38 * sc),
        ear_base=(0.14 * sc, 0.84 * sc, 1.60 * sc), ear_tip=(0.35 * sc, 0.74 * sc, 1.80 * sc),
        tail_pts=[(0.0, -0.84 * sc, 1.14 * sc), (0.0, -1.04 * sc, 1.06 * sc), (0.0, -1.16 * sc, 0.98 * sc)],
        fore_pts=[(0.22 * sc, 0.48 * sc, 1.06 * sc), (0.23 * sc, 0.44 * sc, 0.58 * sc), (0.23 * sc, 0.46 * sc, 0.22 * sc), (0.23 * sc, 0.52 * sc, 0.0)],
        hind_pts=[(0.23 * sc, -0.58 * sc, 1.06 * sc), (0.24 * sc, -0.40 * sc, 0.62 * sc), (0.24 * sc, -0.66 * sc, 0.26 * sc), (0.24 * sc, -0.52 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig("ApexCrownedStag", bones)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -0.86 * sc, 1.10 * sc, 0.17 * sc, 0.20 * sc),
        (0.0, -0.58 * sc, 1.14 * sc, 0.27 * sc, 0.30 * sc),
        (0.0, -0.22 * sc, 1.12 * sc, 0.25 * sc, 0.29 * sc),
        (0.0, 0.16 * sc, 1.16 * sc, 0.29 * sc, 0.34 * sc),
        (0.0, 0.50 * sc, 1.24 * sc, 0.30 * sc, 0.35 * sc),
        (0.0, 0.74 * sc, 1.40 * sc, 0.22 * sc, 0.26 * sc),
        (0.0, 0.92 * sc, 1.56 * sc, 0.16 * sc, 0.19 * sc),
        (0.0, 1.08 * sc, 1.58 * sc, 0.17 * sc, 0.17 * sc),
        (0.0, 1.26 * sc, 1.52 * sc, 0.105 * sc, 0.10 * sc),
        (0.0, 1.44 * sc, 1.47 * sc, 0.07 * sc, 0.066 * sc),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.8, "Chest": 0.2},
        {"Neck": 0.45, "Head": 0.55}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.045, belly_drop=0.035, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    # Heavy winter mane ruff & throat beard, cream rump, nose, jaw
    fm.sculpt_fur_tuft((0.0, 0.76 * sc, 1.26 * sc), (0.0, 0.62 * sc, 0.96 * sc), 0.24, "back", {"Neck": 0.7, "Chest": 0.3}, thick=0.09)
    fm.sculpt_tube([(0.0, -0.78 * sc, 1.08 * sc, 0.18 * sc, 0.19 * sc), (0.0, -0.94 * sc, 1.10 * sc, 0.12 * sc, 0.14 * sc)], "accent", [{"Body": 1.0}, {"Body": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 1.40 * sc, 1.48 * sc, 0.056 * sc, 0.05 * sc), (0.0, 1.49 * sc, 1.46 * sc, 0.04 * sc, 0.036 * sc)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 0.98 * sc, 1.42 * sc, 0.09 * sc, 0.055 * sc), (0.0, 1.32 * sc, 1.39 * sc, 0.05 * sc, 0.036 * sc)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=7)
    fm.sculpt_tube([(0.0, -0.84 * sc, 1.14 * sc, 0.08, 0.07), (0.0, -1.04 * sc, 1.06 * sc, 0.055, 0.048), (0.0, -1.16 * sc, 0.98 * sc, 0.025, 0.025)], "accent", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_ear((sx * 0.14 * sc, 0.84 * sc, 1.60 * sc), (sx * 0.38 * sc, 0.74 * sc, 1.82 * sc), 0.115, "coat", "inner_ear", f"Ear.{side}", fwd_bias=0.05)
        fm.sculpt_eye((sx * 0.14 * sc, 1.14 * sc, 1.56 * sc), 0.042, sx, "eye", "glint", "brow", "Head", brow=True)

        # Towering royal Megaloceros palmate golden-ivory antlers (reaching ~2.88m!)
        beam = [
            (sx * 0.11, 0.96 * sc, 1.66 * sc),
            (sx * 0.32, 0.88 * sc, 1.94 * sc),
            (sx * 0.62, 0.78 * sc, 2.28 * sc),
            (sx * 0.84, 0.76 * sc, 2.58 * sc),
            (sx * 0.74, 0.90 * sc, 2.84 * sc),
            (sx * 0.52, 1.04 * sc, 2.88 * sc),
        ]
        fm.sculpt_curved_horn(beam, [0.045, 0.040, 0.046, 0.042, 0.024, 0.008], "bone", "Head", segs=6)
        # Crown tines fanning like a royal rack
        tines = [
            ((sx * 0.18, 0.94 * sc, 1.78 * sc), (sx * 0.28, 1.32 * sc, 2.02 * sc), 0.024),
            ((sx * 0.44, 0.84 * sc, 2.08 * sc), (sx * 0.58, 1.18 * sc, 2.40 * sc), 0.022),
            ((sx * 0.68, 0.78 * sc, 2.38 * sc), (sx * 0.94, 0.96 * sc, 2.74 * sc), 0.022),
            ((sx * 0.80, 0.78 * sc, 2.56 * sc), (sx * 1.04, 0.66 * sc, 2.82 * sc), 0.020),
            ((sx * 0.72, 0.90 * sc, 2.74 * sc), (sx * 0.62, 1.16 * sc, 2.94 * sc), 0.018),
        ]
        for b0, b1, rad in tines:
            fm.sculpt_curved_horn([b0, b1], [rad, 0.006], "bone", "Head", segs=5)

        fm.sculpt_limb(
            (sx * 0.22 * sc, 0.48 * sc, 1.06 * sc), (sx * 0.23 * sc, 0.44 * sc, 0.58 * sc),
            (sx * 0.23 * sc, 0.46 * sc, 0.22 * sc), (sx * 0.23 * sc, 0.52 * sc, 0.04),
            (0.115, 0.068, 0.046, 0.056), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="hoof",
        )
        fm.sculpt_limb(
            (sx * 0.23 * sc, -0.58 * sc, 1.06 * sc), (sx * 0.24 * sc, -0.40 * sc, 0.62 * sc),
            (sx * 0.24 * sc, -0.66 * sc, 0.26 * sc), (sx * 0.24 * sc, -0.52 * sc, 0.04),
            (0.140, 0.078, 0.050, 0.058), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="hoof",
        )

    mesh_obj = fm.build_skinned_mesh("ApexCrownedStagMesh", rig, max_ao_dist=0.90, ground_ao_height=0.36)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 1.15 * sc), (0.36, 1.04, 0.42)),
        ("HitZone_Head", "Head", (0.0, 1.06 * sc, 1.72 * sc), (0.62, 0.54, 0.72)),
        ("HitZone_Legs_FL", "Fore.L", (0.28, 0.46 * sc, 0.54 * sc), (0.14, 0.18, 0.56 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.28, 0.46 * sc, 0.54 * sc), (0.14, 0.18, 0.56 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.29, -0.52 * sc, 0.56 * sc), (0.15, 0.20, 0.58 * sc)),
        ("HitZone_Legs_HR", "Hind.R", (-0.29, -0.52 * sc, 0.56 * sc), (0.15, 0.20, 0.58 * sc)),
    ])

    s_idle, s_walk, s_run = _make_gaits(walk_amp=0.45, run_amp=0.80, heavy=False, gallop=True)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.15, heavy=False)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.12 * sc, half_width=0.33, leg_len=1.08 * sc)
    fv2.add_action(rig, "Idle", 64, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 32, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    fv2.add_action(rig, "Attack", 22, _stag_anim_charge, loop=False)
    fv2.add_action(rig, "AntlerCharge", 22, _stag_anim_charge, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "apex_crowned_stag", max_foot_z=0.50)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "AntlerCharge", "Hit", "Death"])


# ==============================================================================
# 10. APEX SHADOW STALKER (Obsidian dorsal-spined nocturnal predator)
# ==============================================================================

def _stalker_anim_pounce(t: float):
    if t < 0.30:
        u = _sm(t / 0.30)
        coil, lunge, jaw = u, 0.0, -0.56 * u
    elif t < 0.58:
        u = _sm((t - 0.30) / 0.28)
        coil, lunge, jaw = 1.0 - 0.9 * u, u, -0.56 + 0.50 * u
    else:
        u = _sm((t - 0.58) / 0.42)
        coil, lunge, jaw = 0.1 * (1.0 - u), 1.0 - u, -0.06 * (1.0 - u)
    turns = {
        "Body": (-0.22 * coil + 0.16 * lunge, 0.0, 0.0),
        "Chest": (0.28 * coil - 0.24 * lunge, 0.0, 0.0),
        "Neck": (-0.16 * coil + 0.22 * lunge, 0.0, 0.0),
        "Head": (0.20 * coil + 0.12 * lunge, 0.0, 0.0),
        "Jaw": (jaw, 0.0, 0.0),
        "Fore.L": (0.62 * lunge - 0.30 * coil, 0.0, 0.0),
        "LowerFore.L": (-0.48 * coil, 0.0, 0.0),
        "Fore.R": (0.58 * lunge - 0.30 * coil, 0.0, 0.0),
        "LowerFore.R": (-0.48 * coil, 0.0, 0.0),
        "Hind.L": (-0.42 * lunge, 0.0, 0.0),
        "Hind.R": (-0.42 * lunge, 0.0, 0.0),
        "Tail": (-0.25 * lunge, 0.0, 0.0),
        "Tail2": (-0.18 * lunge, 0.0, 0.0),
    }
    return turns, (0.0, -0.18 * coil + 0.48 * lunge, -0.14 * coil + 0.18 * math.sin(lunge * math.pi))


def build_apex_shadow_stalker(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.15
    palette = {
        "coat": (0.14, 0.11, 0.16),
        "back": (0.07, 0.06, 0.09),
        "belly": (0.36, 0.31, 0.40),
        "accent": (0.48, 0.45, 0.52),
        "dark": (0.05, 0.04, 0.06),
        "bone": (0.91, 0.87, 0.78),
        "nose": (0.04, 0.04, 0.05),
        "inner_ear": (0.28, 0.18, 0.26),
        "brow": (0.08, 0.07, 0.10),
        "eye": (0.96, 0.58, 0.08),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = _quadruped_bones_21(
        hip_z=0.92 * sc, chest_z=0.98 * sc,
        neck_base=(0.0, 0.58 * sc, 1.02 * sc), head_base=(0.0, 0.86 * sc, 1.12 * sc), muzzle=(0.0, 1.30 * sc, 1.04 * sc),
        jaw_head=(0.0, 0.90 * sc, 0.96 * sc), jaw_tail=(0.0, 1.24 * sc, 0.90 * sc),
        ear_base=(0.15 * sc, 0.84 * sc, 1.22 * sc), ear_tip=(0.27 * sc, 0.72 * sc, 1.48 * sc),
        tail_pts=[(0.0, -0.84 * sc, 0.94 * sc), (0.0, -1.24 * sc, 0.78 * sc), (0.0, -1.60 * sc, 0.62 * sc)],
        fore_pts=[(0.25 * sc, 0.46 * sc, 0.94 * sc), (0.26 * sc, 0.40 * sc, 0.50 * sc), (0.26 * sc, 0.48 * sc, 0.18 * sc), (0.27 * sc, 0.56 * sc, 0.0)],
        hind_pts=[(0.24 * sc, -0.60 * sc, 0.90 * sc), (0.26 * sc, -0.42 * sc, 0.48 * sc), (0.26 * sc, -0.68 * sc, 0.20 * sc), (0.26 * sc, -0.56 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig("ApexShadowStalker", bones)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -0.86 * sc, 0.92 * sc, 0.16 * sc, 0.18 * sc),
        (0.0, -0.56 * sc, 0.92 * sc, 0.25 * sc, 0.28 * sc),
        (0.0, -0.18 * sc, 0.92 * sc, 0.24 * sc, 0.27 * sc),
        (0.0, 0.20 * sc, 0.96 * sc, 0.30 * sc, 0.34 * sc),
        (0.0, 0.52 * sc, 1.02 * sc, 0.31 * sc, 0.35 * sc),
        (0.0, 0.74 * sc, 1.08 * sc, 0.24 * sc, 0.26 * sc),
        (0.0, 0.92 * sc, 1.12 * sc, 0.23 * sc, 0.23 * sc),
        (0.0, 1.12 * sc, 1.08 * sc, 0.15 * sc, 0.14 * sc),
        (0.0, 1.32 * sc, 1.04 * sc, 0.10 * sc, 0.092 * sc),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.055, belly_drop=0.045, mat_top="back", mat_bot="belly", zone_stations=(0, 6))

    # Jagged obsidian-and-ash dorsal hackle crest + sharp whip tail + bone tail tip
    for cy_s, h_s, b in [(0.74, 0.22, "Neck"), (0.52, 0.24, "Chest"), (0.22, 0.18, "Chest"), (-0.12, 0.15, "Body"), (-0.46, 0.14, "Body")]:
        fm.sculpt_fur_tuft((0.0, cy_s * sc, 1.24 * sc), (0.0, (cy_s - 0.20) * sc, (1.24 + h_s) * sc), 0.08, "accent", {b: 1.0}, thick=0.04)

    fm.sculpt_tube([(0.0, 1.28 * sc, 1.05 * sc, 0.075, 0.064), (0.0, 1.38 * sc, 1.03 * sc, 0.05, 0.044)], "nose", [{"Head": 1.0}, {"Head": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, 0.90 * sc, 0.95 * sc, 0.14, 0.072), (0.0, 1.22 * sc, 0.91 * sc, 0.08, 0.046)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, -0.84 * sc, 0.94 * sc, 0.08, 0.08), (0.0, -1.24 * sc, 0.78 * sc, 0.055, 0.055), (0.0, -1.60 * sc, 0.62 * sc, 0.032, 0.032)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6, mat_top="back")
    fm.sculpt_curved_horn([(0.0, -1.58 * sc, 0.62 * sc), (0.0, -1.78 * sc, 0.58 * sc)], [0.034, 0.005], "bone", "Tail2", segs=5)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_curved_horn([(sx * 0.08 * sc, 1.20 * sc, 1.00 * sc), (sx * 0.078 * sc, 1.22 * sc, 0.84 * sc)], [0.022, 0.004], "bone", "Head", segs=5)
        fm.sculpt_ear((sx * 0.15 * sc, 0.84 * sc, 1.22 * sc), (sx * 0.28 * sc, 0.72 * sc, 1.50 * sc), 0.10, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.05)
        fm.sculpt_eye((sx * 0.155 * sc, 1.06 * sc, 1.15 * sc), 0.046, sx, "eye", "glint", "brow", "Head", brow=True)

        fm.sculpt_limb(
            (sx * 0.25 * sc, 0.46 * sc, 0.94 * sc), (sx * 0.26 * sc, 0.40 * sc, 0.50 * sc),
            (sx * 0.26 * sc, 0.48 * sc, 0.18 * sc), (sx * 0.27 * sc, 0.56 * sc, 0.04),
            (0.145, 0.098, 0.074, 0.088), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.24 * sc, -0.60 * sc, 0.90 * sc), (sx * 0.26 * sc, -0.42 * sc, 0.48 * sc),
            (sx * 0.26 * sc, -0.68 * sc, 0.20 * sc), (sx * 0.26 * sc, -0.56 * sc, 0.04),
            (0.160, 0.102, 0.072, 0.084), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("ApexShadowStalkerMesh", rig, max_ao_dist=0.80, ground_ao_height=0.32)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.05, 0.95 * sc), (0.36, 0.96, 0.40)),
        ("HitZone_Head", "Head", (0.0, 1.06 * sc, 1.08 * sc), (0.28, 0.40, 0.34)),
        ("HitZone_Legs_FL", "Fore.L", (0.26 * sc, 0.46 * sc, 0.47 * sc), (0.15, 0.18, 0.49 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.26 * sc, 0.46 * sc, 0.47 * sc), (0.15, 0.18, 0.49 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.26 * sc, -0.58 * sc, 0.45 * sc), (0.15, 0.20, 0.47 * sc)),
        ("HitZone_Legs_HR", "Hind.R", (-0.26 * sc, -0.58 * sc, 0.45 * sc), (0.15, 0.20, 0.47 * sc)),
    ])

    s_idle, s_walk, s_run = _make_gaits(walk_amp=0.45, run_amp=0.82, heavy=False, gallop=True)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.08, heavy=False)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.92 * sc, half_width=0.35, leg_len=0.92 * sc)
    fv2.add_action(rig, "Idle", 64, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 32, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    fv2.add_action(rig, "Attack", 20, _stalker_anim_pounce, loop=False)
    fv2.add_action(rig, "ShadowPounce", 20, _stalker_anim_pounce, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "apex_shadow_stalker")
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "ShadowPounce", "Hit", "Death"])


# ==============================================================================
# 11. WINTER MAMMOTH ALPHA (1.08x Ice-mantled titan with frost shoulder mantle)
# ==============================================================================

def build_winter_mammoth_alpha(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.08
    palette = {
        "coat": (0.28, 0.30, 0.34),
        "back": (0.14, 0.15, 0.19),
        "belly": (0.18, 0.19, 0.22),
        "accent": (0.82, 0.86, 0.91),   # Frost-snow dorsal crown & shoulder mantle!
        "dark": (0.08, 0.08, 0.10),
        "bone": (0.93, 0.89, 0.78),
        "nose": (0.16, 0.16, 0.19),
        "inner_ear": (0.30, 0.24, 0.26),
        "brow": (0.16, 0.17, 0.21),
        "eye": (0.86, 0.44, 0.08),
    }
    mats = fv2.build_fauna_materials(palette)

    def _s(p):
        return (p[0] * sc, p[1] * sc, p[2] * sc)

    bone_defs = [(n, p, _s(h), _s(t)) for (n, p, h, t) in proto._mammoth_bones()]
    rig = fv2.build_quadruped_rig("WinterMammothAlpha", bone_defs)
    fm = fv2.FaunaMesh(mats)

    stations = [
        (0.0, -1.56 * sc, 1.46 * sc, 0.37 * sc, 0.43 * sc),
        (0.0, -1.16 * sc, 1.50 * sc, 0.68 * sc, 0.74 * sc),
        (0.0, -0.60 * sc, 1.54 * sc, 0.82 * sc, 0.88 * sc),
        (0.0, 0.06 * sc, 1.66 * sc, 0.88 * sc, 0.98 * sc),
        (0.0, 0.64 * sc, 1.82 * sc, 0.84 * sc, 0.96 * sc),
        (0.0, 1.04 * sc, 1.92 * sc, 0.58 * sc, 0.68 * sc),
        (0.0, 1.38 * sc, 2.02 * sc, 0.55 * sc, 0.70 * sc),
        (0.0, 1.68 * sc, 1.80 * sc, 0.41 * sc, 0.47 * sc),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.92, "Chest": 0.08}, {"Body": 0.65, "Chest": 0.35},
        {"Chest": 0.75, "Body": 0.25}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.65, "Chest": 0.35},
        {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=14, ridge=0.085, belly_drop=0.14, mat_top="accent", mat_bot="belly", zone_stations=(0, 6))

    # Snow-dusted woolly crown & breast beard
    fm.sculpt_tube(
        [(0.0, 1.18 * sc, 2.48 * sc, 0.44 * sc, 0.25 * sc), (0.0, 1.38 * sc, 2.58 * sc, 0.40 * sc, 0.27 * sc), (0.0, 1.56 * sc, 2.26 * sc, 0.27 * sc, 0.17 * sc)],
        "accent", [{"Neck": 0.5, "Head": 0.5}, {"Head": 1.0}, {"Head": 1.0}], segs=10, ridge=0.08,
    )
    fm.sculpt_fur_tuft((0.0, 1.04 * sc, 1.34 * sc), (0.0, 0.92 * sc, 0.88 * sc), 0.46, "back", {"Chest": 0.7, "Neck": 0.3}, thick=0.17)
    fm.sculpt_tube([(0.0, 1.24 * sc, 1.52 * sc, 0.31 * sc, 0.19 * sc), (0.0, 1.58 * sc, 1.46 * sc, 0.19 * sc, 0.13 * sc)], "belly", [{"Jaw": 1.0}, {"Jaw": 1.0}], segs=8)

    trunk_s = [
        (0.0, 1.62 * sc, 1.72 * sc, 0.27 * sc, 0.27 * sc),
        (0.0, 1.82 * sc, 1.48 * sc, 0.22 * sc, 0.22 * sc),
        (0.0, 1.90 * sc, 1.22 * sc, 0.18 * sc, 0.18 * sc),
        (0.0, 1.92 * sc, 0.96 * sc, 0.15 * sc, 0.15 * sc),
        (0.0, 1.95 * sc, 0.72 * sc, 0.12 * sc, 0.12 * sc),
        (0.0, 2.04 * sc, 0.52 * sc, 0.095 * sc, 0.095 * sc),
        (0.0, 2.20 * sc, 0.42 * sc, 0.075 * sc, 0.07 * sc),
    ]
    trunk_w = [{"Head": 0.4, "Trunk1": 0.6}, {"Trunk1": 1.0}, {"Trunk1": 0.55, "Trunk2": 0.45}, {"Trunk2": 1.0}, {"Trunk2": 0.55, "Trunk3": 0.45}, {"Trunk3": 1.0}, {"Trunk3": 1.0}]
    fm.sculpt_tube(trunk_s, "back", trunk_w, segs=10)

    for sx in (-1, 1):
        side = "L" if sx > 0 else "R"
        tusk = [_s((sx * 0.28, 1.56, 1.54)), _s((sx * 0.52, 1.96, 1.08)), _s((sx * 0.78, 2.48, 0.94)), _s((sx * 0.88, 2.86, 1.34)), _s((sx * 0.70, 2.98, 1.88)), _s((sx * 0.50, 2.78, 2.26))]
        fm.sculpt_curved_horn(tusk, [0.16, 0.14, 0.118, 0.092, 0.056, 0.015], "bone", "Head", segs=8, smooth=True)
        fm.sculpt_curved_horn([_s((sx * 0.26, 1.50, 1.58)), _s((sx * 0.36, 1.70, 1.36))], [0.19, 0.17], "back", "Head", segs=8, smooth=True)
        fm.sculpt_ear(_s((sx * 0.46, 1.06, 2.08)), _s((sx * 0.88, 0.88, 1.88)), 0.26, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.08)
        fm.sculpt_eye(_s((sx * 0.42, 1.62, 2.02)), 0.068, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_tube([_s((sx * 0.52, -0.52, 0.96)) + (0.17, 0.19), _s((sx * 0.60, -0.10, 0.90)) + (0.19, 0.23), _s((sx * 0.56, 0.32, 0.92)) + (0.18, 0.21)], "back", [{"Body": 1.0}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 1.0}], segs=7, belly_drop=0.10)

    fm.sculpt_tube([_s((0.0, -1.52, 1.52)) + (0.11, 0.11), _s((0.0, -1.78, 1.12)) + (0.09, 0.09), _s((0.0, -1.92, 0.72)) + (0.07, 0.07)], "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6)
    fm.sculpt_fur_tuft(_s((0.0, -1.90, 0.76)), _s((0.0, -2.02, 0.42)), 0.13, "dark", {"Tail2": 1.0}, thick=0.075)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_limb(_s((sx * 0.52, 0.72, 1.48)), _s((sx * 0.54, 0.74, 0.82)), _s((sx * 0.54, 0.76, 0.34)), _s((sx * 0.55, 0.78, 0.10)), (0.36, 0.31, 0.29, 0.31), "coat", "back", "dark", f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=10, foot_style="column")
        fm.sculpt_limb(_s((sx * 0.50, -0.92, 1.38)), _s((sx * 0.52, -0.86, 0.76)), _s((sx * 0.52, -0.92, 0.32)), _s((sx * 0.52, -0.88, 0.10)), (0.37, 0.30, 0.28, 0.30), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=10, foot_style="column")

    mesh_obj = fm.build_skinned_mesh("WinterMammothAlphaMesh", rig, max_ao_dist=1.05, ground_ao_height=0.45)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", _s((0.0, -0.15, 1.65)), _s((0.86, 1.42, 0.88))),
        ("HitZone_Head", "Head", _s((0.0, 1.62, 1.88)), _s((0.64, 0.74, 0.80))),
        ("HitZone_Legs_FL", "Fore.L", _s((0.54, 0.74, 0.72)), _s((0.30, 0.32, 0.74))),
        ("HitZone_Legs_FR", "Fore.R", _s((-0.54, 0.74, 0.72)), _s((0.30, 0.32, 0.74))),
        ("HitZone_Legs_HL", "Hind.L", _s((0.52, -0.88, 0.70)), _s((0.30, 0.32, 0.72))),
        ("HitZone_Legs_HR", "Hind.R", _s((-0.52, -0.88, 0.70)), _s((0.30, 0.32, 0.72))),
    ])

    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.45, heavy=True, has_trunk=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.55 * sc, half_width=0.88 * sc, leg_len=1.42 * sc, has_trunk=True)
    fv2.add_action(rig, "Idle", 72, proto._mammoth_anim_idle, loop=True)
    fv2.add_action(rig, "Walk", 44, proto._mammoth_anim_walk, loop=True)
    fv2.add_action(rig, "Run", 28, proto._mammoth_anim_run, loop=True)
    fv2.add_action(rig, "Stomp", 28, proto._mammoth_anim_stomp, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "mammoth_alpha", max_foot_z=0.58)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Stomp", "Hit", "Death"])


# ==============================================================================
# PART B: POLISH 8 EXISTING ARTICULATED GLBs (Vertex-AO + Matte PBR + Transparent HitZones + Fixed Hit/Death)
# ==============================================================================

def _replace_nla_action(rig: bpy.types.Object, clip_name: str, frames: int, sample_fn, loop: bool = False) -> None:
    full_name = clip_name + ("-loop" if loop else "")
    data = rig.animation_data
    for t in list(data.nla_tracks):
        if t.name in (clip_name, full_name) or any(s.action and s.action.name in (clip_name, full_name) for s in t.strips):
            data.nla_tracks.remove(t)
    for nm in (clip_name, full_name):
        act = bpy.data.actions.get(nm)
        if act is not None:
            bpy.data.actions.remove(act)
    fv2.add_action(rig, clip_name, frames, sample_fn, loop=loop)


def _make_azhdarchid_gaits(rig: bpy.types.Object):
    """Open, stately quadrupedal pterosaur Idle/Walk/Run with planted wing-knuckles & swept-back folded wingtips."""
    # Base open quadrupedal stilt posture (relative bone angles matching Azhdarchid bone chain)
    def _stance(
        wl_fwd: float = 0.0, wr_fwd: float = 0.0,
        wl_lift: float = 0.0, wr_lift: float = 0.0,
        hl_fwd: float = 0.0, hr_fwd: float = 0.0,
        hl_lift: float = 0.0, hr_lift: float = 0.0,
        tip_flare: float = 0.0,
        body_rot=(0.0, 0.0, 0.0), body_d=(0.0, 0.0, 0.0),
        neck_rx: float = -0.06, neck_rz: float = 0.0, head_rx: float = 0.04, head_rz: float = 0.0,
    ):
        # Upper wing drops downward+forward (+ry ~ 0.80, +rz ~ 0.28); Fore plants downward (+ry ~ 0.56) -> wrist near z~0.08
        # Tip folds strongly upward & back (-ry ~ -2.36, -rz ~ -0.44) -> wingtip rides high & outside flank at x~+-0.9, z~0.75
        def _wing(side: str, fwd: float, lift: float):
            s = 1.0 if side == "L" else -1.0
            u_ry = s * (0.82 - 0.16 * lift + 0.06 * fwd)
            u_rz = s * (0.30 + 0.34 * fwd)
            f_ry = s * (0.56 + 0.38 * lift - 0.10 * fwd)
            f_rz = s * (-0.12 - 0.10 * fwd)
            t_ry = s * (-2.36 - 0.18 * lift + 0.14 * tip_flare)
            t_rz = s * (-0.42 - 0.16 * tip_flare)
            return {
                f"WingUpper.{side}": (0.08 * lift, u_ry, u_rz),
                f"WingFore.{side}": (-0.22 * lift + 0.14 * fwd, f_ry, f_rz),
                f"WingTip.{side}": (0.10 * lift, t_ry, t_rz),
            }

        def _leg(side: str, fwd: float, lift: float):
            s = 1.0 if side == "L" else -1.0
            # Negative rx swings UpperHind BACKWARD; +rx swings FORWARD
            u_rx = 0.34 * fwd - 0.24 * lift
            l_rx = -0.18 * fwd + 0.52 * lift
            f_rx = -0.16 * fwd - 0.28 * lift
            return {
                f"UpperHind.{side}": (u_rx, s * 0.05, 0.0),
                f"LowerHind.{side}": (l_rx, 0.0, 0.0),
                f"FootHind.{side}": (f_rx, 0.0, 0.0),
            }

        turns = {
            "Body": body_rot,
            "Tail": (-0.08 + body_rot[0] * 0.5, 0.0, -body_rot[2] * 0.8),
            "Neck": (neck_rx, 0.0, neck_rz),
            "NeckTip": (neck_rx * 0.45, 0.0, neck_rz * 0.65),
            "Head": (head_rx, 0.0, head_rz),
            "Jaw": (-0.02, 0.0, 0.0),
        }
        turns.update(_wing("L", wl_fwd, wl_lift))
        turns.update(_wing("R", wr_fwd, wr_lift))
        turns.update(_leg("L", hl_fwd, hl_lift))
        turns.update(_leg("R", hr_fwd, hr_lift))
        return turns, body_d

    def idle_fn(t: float):
        a = 2.0 * math.pi * t
        sw = math.sin(a)
        scan = math.sin(a * 0.5)
        return _stance(
            tip_flare=0.05 * sw,
            body_rot=(-0.05 + 0.018 * sw, 0.012 * scan, 0.01 * scan),
            body_d=(0.0, 0.0, -0.02 + 0.012 * sw),
            neck_rx=-0.04 + 0.03 * sw,
            neck_rz=0.14 * scan,
            head_rx=0.06 - 0.03 * sw,
            head_rz=0.18 * scan,
        )

    def walk_fn(t: float):
        ph = 2.0 * math.pi * t
        sway = math.sin(ph)
        # Diagonal quadruped stalk: Wing.L syncs roughly with Hind.R
        sl, sr = math.sin(ph), math.sin(ph + math.pi)
        hl_s, hr_s = math.sin(ph + math.pi * 0.88), math.sin(ph - math.pi * 0.12)
        wl_lift = max(0.0, math.cos(ph))
        wr_lift = max(0.0, math.cos(ph + math.pi))
        hl_lift = max(0.0, math.cos(ph + math.pi * 0.88))
        hr_lift = max(0.0, math.cos(ph - math.pi * 0.12))
        return _stance(
            wl_fwd=0.52 * sl, wr_fwd=0.52 * sr,
            wl_lift=0.65 * wl_lift, wr_lift=0.65 * wr_lift,
            hl_fwd=0.58 * hl_s, hr_fwd=0.58 * hr_s,
            hl_lift=0.65 * hl_lift, hr_lift=0.65 * hr_lift,
            tip_flare=0.12,
            body_rot=(-0.03 + 0.03 * math.cos(2.0 * ph), 0.04 * sway, 0.05 * sway),
            body_d=(0.0, 0.04 * math.cos(ph), 0.03 * abs(math.sin(ph))),
            neck_rx=-0.08 + 0.06 * math.cos(2.0 * ph),
            neck_rz=-0.05 * sway,
            head_rx=0.08 - 0.05 * math.cos(2.0 * ph),
            head_rz=0.06 * sway,
        )

    def run_fn(t: float):
        ph = 2.0 * math.pi * t
        # Bound/gallop quadrupedal sprint: fore-wings reach out cleanly together (slight stagger), hind legs drive behind
        sl, sr = math.sin(ph), math.sin(ph + 0.38)
        hl_s, hr_s = math.sin(ph + math.pi), math.sin(ph + math.pi + 0.34)
        wl_lift = max(0.0, math.cos(ph))
        wr_lift = max(0.0, math.cos(ph + 0.38))
        hl_lift = max(0.0, math.cos(ph + math.pi))
        hr_lift = max(0.0, math.cos(ph + math.pi + 0.34))
        flex = math.sin(ph)
        return _stance(
            wl_fwd=0.72 * sl + 0.12, wr_fwd=0.72 * sr + 0.12,
            wl_lift=0.85 * wl_lift, wr_lift=0.85 * wr_lift,
            hl_fwd=0.78 * hl_s, hr_fwd=0.78 * hr_s,
            hl_lift=0.82 * hl_lift, hr_lift=0.82 * hr_lift,
            tip_flare=0.28 + 0.10 * wl_lift,
            body_rot=(0.04 + 0.10 * flex, 0.0, 0.0),
            body_d=(0.0, 0.08 * math.cos(ph), 0.08 * max(0.0, math.sin(ph + 0.3)) - 0.02),
            neck_rx=0.14 - 0.08 * flex,
            head_rx=-0.10 + 0.06 * flex,
        )

    _replace_nla_action(rig, "Idle", 48, idle_fn, loop=True)
    _replace_nla_action(rig, "Walk", 32, walk_fn, loop=True)
    _replace_nla_action(rig, "Run", 22, run_fn, loop=True)


def verify_azhdarchid_gaits(rig: bpy.types.Object) -> None:
    """Assert Azhdarchid Idle/Walk/Run wings stay wide, forward at the wrist, and swept above the floor."""
    data = rig.animation_data
    saved_mute = {t.name: t.mute for t in data.nla_tracks}
    for cname in ("Idle-loop", "Walk-loop", "Run-loop"):
        tr = next((t for t in data.nla_tracks if t.name == cname), None)
        assert tr is not None and len(tr.strips) > 0, f"azhdarchid: missing {cname}"
        for t in data.nla_tracks:
            t.mute = (t != tr)
        f0, f1 = int(round(tr.strips[0].frame_start)), int(round(tr.strips[0].frame_end))
        for k in range(8):
            f = f0 + int(round((f1 - f0) * (k / 7.0)))
            bpy.context.scene.frame_set(f)
            bpy.context.view_layer.update()
            dg = bpy.context.evaluated_depsgraph_get()
            ev = rig.evaluated_get(dg)
            wt_l = ev.matrix_world @ ev.pose.bones["WingTip.L"].tail
            wt_r = ev.matrix_world @ ev.pose.bones["WingTip.R"].tail
            wf_l = ev.matrix_world @ ev.pose.bones["WingFore.L"].tail
            wf_r = ev.matrix_world @ ev.pose.bones["WingFore.R"].tail
            assert wt_l.x >= 0.40 and wt_r.x <= -0.40, f"{cname} f={f}: wingtips crossed/cramped ({wt_l.x:.2f}, {wt_r.x:.2f})"
            assert wt_l.z >= 0.35 and wt_r.z >= 0.35, f"{cname} f={f}: wingtips dragged low ({wt_l.z:.2f}, {wt_r.z:.2f})"
            assert wf_l.z >= -0.06 and wf_r.z >= -0.06, f"{cname} f={f}: wrists underground ({wf_l.z:.2f}, {wf_r.z:.2f})"
            assert wf_l.y >= 0.12 and wf_r.y >= 0.12, f"{cname} f={f}: wrists too far back ({wf_l.y:.2f}, {wf_r.y:.2f})"
    for t in data.nla_tracks:
        t.mute = saved_mute[t.name]
    for pb in rig.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)
    bpy.context.view_layer.update()
    print("  Azhdarchid gaits verified (Idle/Walk/Run wide & uncramped)")


def _rework_woolly_rhino(arm: bpy.types.Object) -> None:
    """Remove flat horn SnowDust cubes, restore rich winter coat/horn palette & drape frost on shoulder/back hump."""
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o.name.startswith("SnowDust_"):
            bpy.data.objects.remove(o, do_unlink=True)

    rhino = next((o for o in bpy.data.objects if o.type == "MESH" and o.name == "Woolly rhinoceros"), None)
    assert rhino is not None, "woolly_rhinoceros_winter: missing 'Woolly rhinoceros' mesh"

    palette_override = {
        "coat": (0.26, 0.16, 0.11, 0.94),
        "mottled hide": (0.19, 0.13, 0.10, 0.94),
        "dappled hide": (0.36, 0.23, 0.14, 0.92),
        "accent": (0.74, 0.78, 0.84, 0.94),
        "belly": (0.13, 0.09, 0.07, 0.95),
        "dark": (0.09, 0.07, 0.06, 0.94),
        "claw": (0.10, 0.09, 0.08, 0.90),
        "nose": (0.11, 0.09, 0.08, 0.90),
        "old bone": (0.76, 0.67, 0.50, 0.88),
        "eye": (0.05, 0.04, 0.03, 0.08),
        "glint": (0.96, 0.94, 0.88, 0.12),
    }
    eligible_snow_slots = set()
    for idx, m in enumerate(rhino.data.materials):
        if m is None or not m.use_nodes:
            continue
        ml = m.name.lower()
        bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        for key, (r, g, b, rough) in palette_override.items():
            if key in ml:
                bsdf.inputs["Base Color"].default_value = (r, g, b, 1.0)
                bsdf.inputs["Roughness"].default_value = rough
                if "Specular IOR Level" in bsdf.inputs and key not in ("eye", "glint"):
                    bsdf.inputs["Specular IOR Level"].default_value = 0.0
                if key in ("coat", "mottled hide", "dappled hide", "accent"):
                    eligible_snow_slots.add(idx)
                break

    # Drape organic frost mantle ONLY on upward-facing dorsal shoulder & back hump fur faces (strictly off horn & head!)
    frost_mat = fv2.make_fauna_mat("Mat_FrostMantle", (0.84, 0.88, 0.93), 0.95)
    rhino.data.materials.append(frost_mat)
    frost_idx = len(rhino.data.materials) - 1
    snow_faces = 0
    for poly in rhino.data.polygons:
        if poly.material_index not in eligible_snow_slots:
            continue
        c = poly.center
        # Keep horn, head & brow completely snow-free (y <= 0.58); catch broad shoulder hump & dorsal spine ridge
        if -1.28 <= c.y <= 0.58 and c.z >= 1.48 and poly.normal.z >= 0.56:
            poly.material_index = frost_idx
            snow_faces += 1
    print(f"  Woolly Rhino reworked: removed SnowDust_* tiles, draped Mat_FrostMantle across {snow_faces} dorsal fur faces (horn clean)")


def _triceratops_hit_sample(t: float):
    # Remap UpperFore/LowerFore names on Triceratops rig
    _, _ = t, 0
    return proto._deer_anim_hit(t)


def _make_triceratops_hit_death(rig: bpy.types.Object):
    _, base_hit = fv2.make_quadruped_hit(scale=1.15, heavy=True)
    _, base_death = fv2.make_quadruped_death(body_z=1.34, half_width=0.80, leg_len=1.18)

    def remap(turns: dict[str, tuple[float, float, float]]):
        out = {}
        for k, v in turns.items():
            if k.startswith("Fore."):
                out["Upper" + k] = v
            elif k.startswith("Hind."):
                out["Upper" + k] = v
            elif k in ("Neck", "Head"):
                # Moderate head roll so wide bony frill rim rests gently on the ground without dipping deep
                out[k] = (v[0] * 0.55, v[1] * 0.40, v[2] * 0.55)
                if k == "Neck":
                    out["NeckTip"] = (v[0] * 0.35, v[1] * 0.30, v[2] * 0.35)
            else:
                out[k] = v
        return out

    def hit_fn(t: float):
        turns, d = base_hit(t)
        return remap(turns), d

    def death_fn(t: float):
        turns, d = base_death(t)
        return remap(turns), d

    _replace_nla_action(rig, "Hit", 18, hit_fn, loop=False)
    _replace_nla_action(rig, "Death", 34, death_fn, loop=False)


def _make_flyer_hit_death(rig: bpy.types.Object, is_az: bool):
    p = 0.22

    def hit_fn(t: float):
        if t <= 0.0 or t >= 1.0:
            e = 0.0
        else:
            u = t / p
            e = (u * math.exp(1.0 - u)) * ((1.0 - t * t) ** 2)
        turns = {
            "Body": (-0.08 * e, 0.06 * e, 0.05 * e),
            "Neck": (-0.18 * e, 0.0, 0.14 * e),
            "NeckTip": (-0.12 * e, 0.0, 0.10 * e),
            "Head": (-0.20 * e, -0.06 * e, 0.16 * e),
            "Jaw": (0.16 * e, 0.0, 0.0),
            "WingUpper.L": (-0.14 * e, 0.0, 0.18 * e),
            "WingFore.L": (0.10 * e, 0.0, -0.14 * e),
            "WingUpper.R": (-0.14 * e, 0.0, -0.18 * e),
            "WingFore.R": (0.10 * e, 0.0, 0.14 * e),
            "Tail": (0.16 * e, 0.0, 0.0),
        }
        return turns, (0.0, -0.08 * e, -0.045 * e)

    drop_z = 0.70 if is_az else 0.46

    def death_fn(t: float):
        k = _sm(min(1.0, t / 0.42))
        r = _sm(max(0.0, (t - 0.16) / 0.84))
        # Crumple onto breastbone/belly with gentle tilt, both wings folded flat to floor, legs & beak resting on earth!
        turns = {
            "Body": (0.12 * r, 0.18 * r, 0.05 * r),
            "Neck": (0.14 * r + 0.04 * k, -0.06 * r, 0.16 * r),
            "NeckTip": (0.08 * r, -0.04 * r, 0.10 * r),
            "Head": (0.05 * r, -0.06 * r, 0.12 * r),
            "Jaw": (0.10 * r, 0.0, 0.0),
            # Left (+X) wing: negative ry counter-levels against Body +ry tilt so wing rests flush near z=0.05
            "WingUpper.L": (0.04 * r, -0.22 * r, -0.92 * r),
            "WingFore.L": (0.03 * r, -0.08 * r, -0.75 * r),
            "WingTip.L": (0.0, 0.0, -0.35 * r),
            # Right (-X) wing: negative ry droops down from tilted shoulder onto floor near z=0.08
            "WingUpper.R": (0.06 * r, -0.26 * r, 0.92 * r),
            "WingFore.R": (0.04 * r, -0.06 * r, 0.75 * r),
            "WingTip.R": (0.0, 0.0, 0.35 * r),
            "UpperHind.L": (-1.54 * r, 0.14 * r, 0.12 * r),
            "LowerHind.L": (-0.06 * r, 0.0, 0.0),
            "UpperHind.R": (-1.48 * r, -0.16 * r, -0.12 * r),
            "LowerHind.R": (-0.06 * r, 0.0, 0.0),
            "Tail": (-0.08 * r, 0.0, 0.16 * r),
        }
        return turns, (0.04 * r, 0.0, -drop_z * (0.40 * k + 0.60 * r))

    _replace_nla_action(rig, "Hit", 16, hit_fn, loop=False)
    _replace_nla_action(rig, "Death", 32, death_fn, loop=False)


def _polish_existing_glb(rel_path: str, expected_anims: list[str], expected_hitzones: int, fix_hit_death: str | None = None, has_seat: bool = False) -> tuple[int, int]:
    fv2.reset_scene()
    src = ORIG_DIR / rel_path
    out = OUT_DIR / rel_path
    assert src.exists(), f"Missing original {src}"
    bpy.ops.import_scene.gltf(filepath=str(src))

    arm = next((o for o in bpy.data.objects if o.type == "ARMATURE"), None)
    assert arm is not None, f"{rel_path}: missing Armature"

    # Remove unused loose glTF Icosphere helper if present (keep actual meshes & bone-parented props)
    for o in list(bpy.data.objects):
        if o.type == "MESH" and o.name.startswith("Icosphere") and o.parent is None and len(o.modifiers) == 0:
            bpy.data.objects.remove(o, do_unlink=True)

    if rel_path.endswith("woolly_rhinoceros_winter.glb"):
        _rework_woolly_rhino(arm)

    # Ensure HitZone materials are completely transparent, and visible non-eye materials have matte Prehistoric V2 PBR
    for o in bpy.data.objects:
        if o.type != "MESH":
            continue
        is_hz = o.name.startswith("HitZone_")
        if is_hz:
            hz_mat = fv2.make_fauna_mat(f"Mat_{o.name}", (0.5, 0.5, 0.5), 0.9, alpha=0.0)
            o.data.materials.clear()
            o.data.materials.append(hz_mat)
            continue

        # Normalize visible materials (matte roughness >= 0.88, Specular=0, except eyes/glint)
        for m in o.data.materials:
            if m is None or not m.use_nodes:
                continue
            mname_l = m.name.lower()
            bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
            if bsdf is None:
                continue
            if "eye" in mname_l or "glint" in mname_l:
                bsdf.inputs["Roughness"].default_value = min(0.18, float(bsdf.inputs["Roughness"].default_value))
            else:
                bsdf.inputs["Roughness"].default_value = max(0.88, float(bsdf.inputs["Roughness"].default_value))
                if "Specular IOR Level" in bsdf.inputs:
                    bsdf.inputs["Specular IOR Level"].default_value = 0.0

        # Bake BVHTree Vertex-AO into COLOR_0 without changing vertex count or topology
        fv2.bake_fauna_ao(o.data, max_ao_dist=0.90, ground_ao_height=0.34, ray_count=20, z_floor=0.0)

    if fix_hit_death == "triceratops":
        _make_triceratops_hit_death(arm)
        trike_mesh = next(o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("HitZone_"))
        fv2.verify_death_grounding(arm, trike_mesh, rel_path, max_foot_z=0.52)
    elif fix_hit_death == "azhdarchid":
        _make_azhdarchid_gaits(arm)
        _make_flyer_hit_death(arm, is_az=True)
        fly_mesh = next(o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("HitZone_"))
        verify_azhdarchid_gaits(arm)
        fv2.verify_death_grounding(arm, fly_mesh, rel_path, max_foot_z=0.45)
    elif fix_hit_death == "teratorn":
        _make_flyer_hit_death(arm, is_az=False)
        fly_mesh = next(o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("HitZone_"))
        fv2.verify_death_grounding(arm, fly_mesh, rel_path, max_foot_z=0.40)

    # Reset pose & frame 1 before export
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        pb.location = (0.0, 0.0, 0.0)
    bpy.context.view_layer.update()
    bpy.context.scene.frame_set(1)

    tris, kb = fv2.export_fauna_glb(out, arm, expected_anims, expected_hitzones=expected_hitzones)
    if has_seat:
        raw = out.read_bytes()
        g = json.loads(raw[20 : 20 + struct.unpack("<I", raw[12:16])[0]])
        assert any(n.get("name") == "Seat" for n in g.get("nodes", [])), f"{rel_path}: lost Seat node!"
    return tris, kb


SPECIES_BUILDERS = [
    ("dire_wolf", lambda: proto.build_dire_wolf(OUT_DIR / "dire_wolf.glb")),
    ("deer", lambda: proto.build_deer(OUT_DIR / "deer.glb")),
    ("mammoth", lambda: proto.build_mammoth(OUT_DIR / "mammoth.glb")),
    ("cave_bear", lambda: build_cave_bear(OUT_DIR / "cave_bear.glb")),
    ("sabertooth", lambda: build_sabertooth(OUT_DIR / "sabertooth.glb")),
    ("tusked_boar", lambda: _build_boar_common(OUT_DIR / "tusked_boar.glb", False)),
    ("slateback_boar", lambda: _build_boar_common(OUT_DIR / "slateback_boar.glb", True)),
    ("reedjaw", lambda: build_reedjaw(OUT_DIR / "reedjaw.glb")),
    ("apex_crowned_stag", lambda: build_apex_crowned_stag(OUT_DIR / "apex_crowned_stag.glb")),
    ("apex_shadow_stalker", lambda: build_apex_shadow_stalker(OUT_DIR / "apex_shadow_stalker.glb")),
    ("mammoth_alpha", lambda: build_winter_mammoth_alpha(OUT_DIR / "winter" / "mammoth_alpha.glb")),
    ("azhdarchid", lambda: _polish_existing_glb(
        "azhdarchid.glb",
        ["Idle-loop", "Walk-loop", "Run-loop", "TakeOff", "Flap-loop", "Glide-loop", "Bank-loop", "Land", "Hit", "Death"],
        expected_hitzones=4, fix_hit_death="azhdarchid", has_seat=True,
    )),
    ("teratorn", lambda: _polish_existing_glb(
        "teratorn.glb",
        ["Idle-loop", "Walk-loop", "Run-loop", "TakeOff", "Flap-loop", "Glide-loop", "Bank-loop", "Land", "Hit", "Death"],
        expected_hitzones=4, fix_hit_death="teratorn", has_seat=True,
    )),
    ("triceratops_ironfrill", lambda: _polish_existing_glb(
        "triceratops_ironfrill.glb",
        ["Idle-loop", "Walk-loop", "Run-loop", "HeadCharge", "Hit", "Death"],
        expected_hitzones=6, fix_hit_death="triceratops", has_seat=True,
    )),
    ("triceratops_ochrefrill", lambda: _polish_existing_glb(
        "triceratops_ochrefrill.glb",
        ["Idle-loop", "Walk-loop", "Run-loop", "HeadCharge", "Hit", "Death"],
        expected_hitzones=6, fix_hit_death="triceratops", has_seat=True,
    )),
    ("triceratops_redshield", lambda: _polish_existing_glb(
        "triceratops_redshield.glb",
        ["Idle-loop", "Walk-loop", "Run-loop", "HeadCharge", "Hit", "Death"],
        expected_hitzones=6, fix_hit_death="triceratops", has_seat=True,
    )),
    ("tyrannosaurus_sandjaw", lambda: _polish_existing_glb(
        "tyrannosaurus_sandjaw.glb",
        ["Idle-loop", "Walk-loop", "Bite"],
        expected_hitzones=0, fix_hit_death=None, has_seat=False,
    )),
    ("velociraptor_embercrest", lambda: _polish_existing_glb(
        "velociraptor_embercrest.glb",
        ["Idle-loop", "Walk-loop", "Pounce"],
        expected_hitzones=0, fix_hit_death=None, has_seat=False,
    )),
    ("woolly_rhinoceros_winter", lambda: _polish_existing_glb(
        "winter/woolly_rhinoceros_winter.glb",
        ["Idle", "Walk", "Run", "Charge"],
        expected_hitzones=3, fix_hit_death=None, has_seat=False,
    )),
]


def main() -> None:
    only = None
    for a in sys.argv:
        if a.startswith("--only="):
            only = set(a.split("=", 1)[1].split(","))

    total_kb = 0
    done = []
    for slug, fn in SPECIES_BUILDERS:
        if only is not None and slug not in only:
            continue
        tris, kb = fn()
        total_kb += kb
        done.append((slug, tris, kb))
        print(f"VERIFIED {slug:26s} tris={tris:5d} {kb:4d} KB")

    if "woolly_rhinoceros_winter" in dict.fromkeys(s for s, _, _ in done):
        rhino_kb = next(kb for s, _, kb in done if s == "woolly_rhinoceros_winter")
        assert rhino_kb <= 780, f"woolly_rhinoceros_winter.glb={rhino_kb} KB exceeded 780 KB guard!"

    print(f"All {len(done)} wildlife assets complete | total={total_kb} KB ({total_kb / 1024.0:.2f} MB)")


if __name__ == "__main__":
    main()
