"""
Christ Fallow - Prehistoric Regional Apexes V2 Generator (5 Missing Apexes)
================================================================================
Generates Prehistoric V2 GLBs + animations under `assets/models/wildlife/` for
the 5 remaining Regional Apexes (joining `apex_crowned_stag.glb` and
`apex_shadow_stalker.glb`):

  1. apex_mire_leviathan.glb    (MIRE_LEVIATHAN    - TailSlam, 3.35m reach, 0.54s windup)
  2. apex_iron_aurochs.glb      (IRON_AUROCHS      - TrampleCharge, 3.10m reach, 0.48s windup)
  3. apex_ochre_terrorbird.glb  (OCHRE_TERRORBIRD  - BeakCleave, 2.90m reach, 0.34s windup)
  4. apex_frost_megacerops.glb  (FROST_MEGACEROPS  - HornToss, 3.25m reach, 0.60s windup)
  5. apex_bog_snapper.glb       (BOG_SNAPPER       - CrushClamp, 2.55m reach, 0.55s windup)

Run:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_regional_apexes_v2.py
Optional filter:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_regional_apexes_v2.py '--only=apex_mire_leviathan,apex_ochre_terrorbird'
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

from mathutils import Vector

sys.dont_write_bytecode = True
SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent.parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import prehistoric_fauna_v2 as fv2  # noqa: E402
import generate_wildlife_v2_all as wv2  # noqa: E402

OUT_DIR = PROJECT_ROOT / "assets" / "models" / "wildlife"


def _sm(x: float) -> float:
    x = max(0.0, min(1.0, float(x)))
    return x * x * (3.0 - 2.0 * x)


def _c1_impulse(t: float, peak: float = 0.22) -> float:
    if t <= 0.0 or t >= 1.0:
        return 0.0
    u = t / peak
    return (u * math.exp(1.0 - u)) * ((1.0 - t * t) ** 2)


# ==============================================================================
# 1. MIRE LEVIATHAN (Giant Shoreline Sarcosuchus / Crocodilian Titan - TailSlam)
# ==============================================================================

def _leviathan_anim_tail_slam(t: float):
    # 34 frames @ 30fps (~1.13s); windup peaks at t=0.47 (~0.54s), devastating whip-slam at t=0.68
    if t < 0.47:
        u = _sm(t / 0.47)
        wind, slam, rec = u, 0.0, 0.0
    elif t < 0.68:
        u = _sm((t - 0.47) / 0.21)
        wind, slam, rec = 1.0 - u, u, 0.0
    else:
        u = _sm((t - 0.68) / 0.32)
        wind, slam, rec = 0.0, 1.0 - u, u

    # Coils body & 3-segment tail wide to +X (left) and slightly aloft, then whips hard across to -X & slams down
    turns = {
        "Body": (-0.08 * wind + 0.06 * slam, -0.14 * wind + 0.16 * slam, 0.36 * wind - 0.52 * slam),
        "Chest": (0.06 * wind - 0.08 * slam, 0.08 * wind - 0.10 * slam, -0.22 * wind + 0.28 * slam),
        "Neck": (0.08 * wind - 0.06 * slam, 0.0, -0.26 * wind + 0.32 * slam),
        "Head": (0.10 * wind - 0.05 * slam, 0.0, -0.22 * wind + 0.26 * slam),
        "Jaw": (-0.38 * wind - 0.16 * slam, 0.0, 0.0),
        "Tail": (0.28 * wind - 0.22 * slam, -0.18 * wind + 0.14 * slam, 0.68 * wind - 0.92 * slam),
        "Tail2": (0.22 * wind - 0.26 * slam, -0.12 * wind + 0.12 * slam, 0.82 * wind - 1.05 * slam),
        "Tail3": (0.14 * wind - 0.20 * slam, 0.0, 0.90 * wind - 1.12 * slam),
        "Fore.L": (0.14 * wind - 0.12 * slam, -0.10 * wind, 0.16 * wind - 0.18 * slam),
        "Fore.R": (-0.12 * wind + 0.16 * slam, 0.10 * slam, -0.16 * wind + 0.18 * slam),
        "Hind.L": (-0.16 * wind + 0.18 * slam, -0.12 * wind, 0.18 * wind - 0.20 * slam),
        "Hind.R": (0.14 * wind - 0.16 * slam, 0.12 * slam, -0.18 * wind + 0.22 * slam),
    }
    dz = 0.10 * wind - 0.07 * slam
    dy = -0.14 * wind + 0.26 * slam
    dx = 0.12 * wind - 0.16 * slam
    return turns, (dx, dy, dz)


def build_apex_mire_leviathan(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.25, 0.33, 0.22),
        "back": (0.12, 0.16, 0.11),
        "belly": (0.58, 0.53, 0.36),
        "accent": (0.39, 0.47, 0.30),
        "dark": (0.07, 0.09, 0.07),
        "bone": (0.89, 0.85, 0.73),
        "nose": (0.10, 0.13, 0.09),
        "inner_ear": (0.22, 0.26, 0.18),
        "brow": (0.14, 0.18, 0.12),
        "eye": (0.94, 0.64, 0.09),
    }
    mats = fv2.build_fauna_materials(palette)

    bones = wv2._quadruped_bones_21(
        hip_z=0.48, chest_z=0.52,
        neck_base=(0.0, 0.92, 0.54), head_base=(0.0, 1.38, 0.58), muzzle=(0.0, 2.38, 0.48),
        jaw_head=(0.0, 1.42, 0.44), jaw_tail=(0.0, 2.32, 0.39),
        ear_base=(0.24, 1.40, 0.66), ear_tip=(0.30, 1.32, 0.72),
        tail_pts=[
            (0.0, -0.92, 0.48),
            (0.0, -1.56, 0.40),
            (0.0, -2.18, 0.30),
            (0.0, -2.78, 0.20),
        ],
        fore_pts=[(0.48, 0.78, 0.44), (0.66, 0.68, 0.24), (0.68, 0.82, 0.09), (0.70, 0.94, 0.0)],
        hind_pts=[(0.46, -0.70, 0.44), (0.66, -0.58, 0.24), (0.68, -0.78, 0.09), (0.70, -0.66, 0.0)],
    )
    rig = fv2.build_quadruped_rig("ApexMireLeviathan", bones)
    fm = fv2.FaunaMesh(mats)

    # Broad, low, armored crocodilian torso -> muscular neck -> massive elongated skull & snout
    stations = [
        (0.0, -0.96, 0.48, 0.36, 0.26),
        (0.0, -0.56, 0.50, 0.52, 0.33),
        (0.0, -0.06, 0.52, 0.58, 0.36),
        (0.0, 0.46, 0.54, 0.56, 0.35),
        (0.0, 0.88, 0.54, 0.44, 0.29),
        (0.0, 1.24, 0.56, 0.38, 0.25),
        (0.0, 1.54, 0.60, 0.36, 0.22),
        (0.0, 1.84, 0.54, 0.24, 0.14),
        (0.0, 2.16, 0.50, 0.19, 0.11),
        (0.0, 2.40, 0.49, 0.16, 0.10),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.88, "Body": 0.12}, {"Chest": 0.7, "Neck": 0.3}, {"Neck": 0.75, "Head": 0.25},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(
        stations, "coat", weights, segs=14, ridge=0.06, belly_drop=0.05,
        flat_bottom_z=0.14, mat_top="back", mat_bot="belly", zone_stations=(0, 6),
    )

    # Terminal Sarcosuchus nostril boss (bulla) at tip of snout
    fm.sculpt_tube(
        [(0.0, 2.28, 0.56, 0.14, 0.08), (0.0, 2.42, 0.58, 0.13, 0.09), (0.0, 2.50, 0.52, 0.08, 0.06)],
        "nose", [{"Head": 1.0}] * 3, segs=8,
    )

    # Heavy hinged lower jaw
    fm.sculpt_tube(
        [
            (0.0, 1.40, 0.42, 0.30, 0.11),
            (0.0, 1.76, 0.40, 0.21, 0.09),
            (0.0, 2.12, 0.39, 0.16, 0.08),
            (0.0, 2.38, 0.40, 0.12, 0.06),
        ],
        "belly", [{"Jaw": 1.0}] * 4, segs=8, mat_top="dark",
    )

    # Massive 3-segment paddle/whip tail
    tail_st = [
        (0.0, -0.90, 0.48, 0.34, 0.26),
        (0.0, -1.32, 0.44, 0.25, 0.23),
        (0.0, -1.74, 0.38, 0.18, 0.20),
        (0.0, -2.18, 0.30, 0.13, 0.17),
        (0.0, -2.56, 0.23, 0.08, 0.13),
        (0.0, -2.86, 0.18, 0.04, 0.07),
    ]
    tail_w = [
        {"Body": 0.4, "Tail": 0.6}, {"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5},
        {"Tail2": 1.0}, {"Tail2": 0.45, "Tail3": 0.55}, {"Tail3": 1.0},
    ]
    fm.sculpt_tube(tail_st, "coat", tail_w, segs=10, ridge=0.05, mat_top="back", mat_bot="belly")

    # Twin dorsal osteoderm armor rows along neck, back & flanks
    dorsal_rows = [
        (1.06, 0.78, 0.13, "Neck"), (0.78, 0.84, 0.16, "Chest"), (0.48, 0.88, 0.18, "Chest"),
        (0.16, 0.89, 0.18, "Chest"), (-0.18, 0.88, 0.17, "Body"), (-0.52, 0.84, 0.16, "Body"),
        (-0.84, 0.76, 0.15, "Body"),
    ]
    for cy, cz, h, bname in dorsal_rows:
        for sx in (-1.0, 1.0):
            fm.sculpt_fur_tuft(
                (sx * 0.18, cy + 0.06, cz - 0.04),
                (sx * 0.22, cy - 0.10, cz + h),
                0.085, "accent", {bname: 1.0}, thick=0.055,
            )
        # Central ridge scute
        fm.sculpt_fur_tuft(
            (0.0, cy + 0.05, cz - 0.02),
            (0.0, cy - 0.12, cz + h * 1.15),
            0.095, "back", {bname: 1.0}, thick=0.055,
        )

    # Tall jagged crocodilian tail fin scutes (Signature silhouette for TailSlam!)
    tail_scutes = [
        (-1.14, 0.64, 0.20, "Tail"), (-1.42, 0.58, 0.24, "Tail"),
        (-1.72, 0.52, 0.26, "Tail2"), (-2.02, 0.45, 0.25, "Tail2"),
        (-2.32, 0.38, 0.22, "Tail3"), (-2.60, 0.30, 0.16, "Tail3"),
    ]
    for cy, cz, h, bname in tail_scutes:
        fm.sculpt_fur_tuft(
            (0.0, cy + 0.08, cz - 0.02),
            (0.0, cy - 0.14, cz + h),
            0.055, "accent", {bname: 1.0}, thick=0.045,
        )

    # Interlocking crocodilian fangs along upper & lower jaw, raised armored eyes, sprawled limbs
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Upper teeth pointing down
        for ty, rx_t, tl in [(1.68, 0.23, 0.10), (1.86, 0.19, 0.12), (2.04, 0.16, 0.11), (2.22, 0.14, 0.12), (2.36, 0.11, 0.09)]:
            fm.sculpt_curved_horn(
                [(sx * rx_t, ty, 0.47), (sx * (rx_t + 0.015), ty + 0.01, 0.47 - tl)],
                [0.022, 0.004], "bone", "Head", segs=4,
            )
        # Lower teeth pointing up
        for ty, rx_t, tl in [(1.76, 0.19, 0.09), (1.96, 0.16, 0.10), (2.14, 0.14, 0.10), (2.30, 0.11, 0.09)]:
            fm.sculpt_curved_horn(
                [(sx * rx_t, ty, 0.42), (sx * (rx_t + 0.01), ty + 0.01, 0.42 + tl)],
                [0.019, 0.004], "bone", "Jaw", segs=4,
            )

        # Raised crocodilian orbital dome & glossy golden predator eye
        fm.sculpt_fur_tuft(
            (sx * 0.20, 1.50, 0.72), (sx * 0.26, 1.38, 0.84), 0.08, "back", {"Head": 1.0}, thick=0.05,
        )
        fm.sculpt_eye((sx * 0.24, 1.56, 0.74), 0.056, sx, "eye", "glint", "brow", "Head", brow=True)

        # Armored ear-flap ridge
        fm.sculpt_ear((sx * 0.24, 1.40, 0.66), (sx * 0.34, 1.30, 0.72), 0.07, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.02)

        # Sprawled muscular crocodilian limbs
        fm.sculpt_limb(
            (sx * 0.48, 0.78, 0.44), (sx * 0.66, 0.68, 0.24),
            (sx * 0.68, 0.82, 0.09), (sx * 0.70, 0.94, 0.03),
            (0.18, 0.14, 0.11, 0.13), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.46, -0.70, 0.44), (sx * 0.66, -0.58, 0.24),
            (sx * 0.68, -0.78, 0.09), (sx * 0.70, -0.66, 0.03),
            (0.20, 0.15, 0.11, 0.14), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("ApexMireLeviathanMesh", rig, max_ao_dist=0.90, ground_ao_height=0.32)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.05, 0.54), (0.64, 1.32, 0.42)),
        ("HitZone_Head", "Head", (0.0, 1.88, 0.54), (0.36, 0.64, 0.28)),
        ("HitZone_Legs_FL", "Fore.L", (0.64, 0.80, 0.24), (0.22, 0.26, 0.24)),
        ("HitZone_Legs_FR", "Fore.R", (-0.64, 0.80, 0.24), (0.22, 0.26, 0.24)),
        ("HitZone_Legs_HL", "Hind.L", (0.64, -0.68, 0.24), (0.22, 0.26, 0.24)),
        ("HitZone_Legs_HR", "Hind.R", (-0.64, -0.68, 0.24), (0.22, 0.26, 0.24)),
    ])

    s_idle, s_walk, s_run = wv2._make_gaits(walk_amp=0.36, run_amp=0.62, heavy=True, gallop=False, crawler=True)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.22, heavy=True, low_crawler=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.31, half_width=0.56, leg_len=0.44, has_tail3=True, low_crawler=True)
    fv2.add_action(rig, "Idle", 64, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 36, s_walk, loop=True)
    fv2.add_action(rig, "Run", 22, s_run, loop=True)
    fv2.add_action(rig, "Attack", 34, _leviathan_anim_tail_slam, loop=False)
    fv2.add_action(rig, "TailSlam", 34, _leviathan_anim_tail_slam, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "apex_mire_leviathan", max_foot_z=0.35, low_crawler=True)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "TailSlam", "Hit", "Death"])


# ==============================================================================
# 2. IRON AUROCHS (Primeval Iron-Hide Ridge Bull - TrampleCharge)
# ==============================================================================

def _aurochs_anim_trample_charge(t: float):
    # 30 frames @ 30fps (1.0s); windup lowers horns & paws earth at t=0.48 (0.48s), then violent charge-gore & stomp
    if t < 0.48:
        u = _sm(t / 0.48)
        coil, gore, stomp = u, 0.0, 0.0
    elif t < 0.72:
        u = _sm((t - 0.48) / 0.24)
        coil, gore, stomp = 1.0 - u, u, math.sin(u * math.pi)
    else:
        u = _sm((t - 0.72) / 0.28)
        coil, gore, stomp = 0.0, 1.0 - u, 0.0

    turns = {
        "Body": (-0.14 * coil + 0.12 * gore, 0.0, 0.0),
        "Chest": (0.18 * coil - 0.16 * gore, 0.0, 0.0),
        "Neck": (0.46 * coil - 0.42 * gore, 0.0, 0.06 * coil - 0.08 * gore),
        "Head": (0.34 * coil - 0.48 * gore, 0.0, 0.08 * coil - 0.10 * gore),
        "Jaw": (-0.22 * gore, 0.0, 0.0),
        "Fore.L": (-0.32 * coil + 0.58 * stomp, 0.0, 0.0),
        "LowerFore.L": (-0.42 * coil - 0.55 * stomp, 0.0, 0.0),
        "Fore.R": (0.28 * coil - 0.34 * gore + 0.36 * stomp, 0.0, 0.0),
        "LowerFore.R": (-0.58 * coil - 0.28 * stomp, 0.0, 0.0),
        "Hind.L": (-0.26 * coil - 0.30 * gore, 0.0, 0.0),
        "Hind.R": (-0.22 * coil - 0.30 * gore, 0.0, 0.0),
        "Tail": (-0.34 * coil - 0.48 * gore, 0.0, 0.18 * gore),
        "Tail2": (-0.26 * gore, 0.0, 0.26 * gore),
    }
    return turns, (0.0, -0.22 * coil + 0.56 * gore, -0.10 * coil + 0.14 * stomp)


def build_apex_iron_aurochs(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.26, 0.25, 0.26),
        "back": (0.12, 0.11, 0.13),
        "belly": (0.40, 0.38, 0.36),
        "accent": (0.48, 0.31, 0.20),
        "dark": (0.07, 0.07, 0.08),
        "bone": (0.85, 0.79, 0.66),
        "nose": (0.11, 0.10, 0.11),
        "inner_ear": (0.34, 0.24, 0.22),
        "brow": (0.10, 0.09, 0.10),
        "eye": (0.92, 0.44, 0.08),
    }
    mats = fv2.build_fauna_materials(palette)

    bones = wv2._quadruped_bones_21(
        hip_z=1.18, chest_z=1.34,
        neck_base=(0.0, 0.68, 1.38), head_base=(0.0, 1.12, 1.48), muzzle=(0.0, 1.66, 1.24),
        jaw_head=(0.0, 1.16, 1.28), jaw_tail=(0.0, 1.56, 1.12),
        ear_base=(0.24, 1.06, 1.56), ear_tip=(0.50, 0.98, 1.62),
        tail_pts=[(0.0, -1.16, 1.24), (0.0, -1.42, 0.92), (0.0, -1.52, 0.54)],
        fore_pts=[(0.36, 0.62, 1.18), (0.38, 0.56, 0.64), (0.38, 0.60, 0.26), (0.38, 0.64, 0.0)],
        hind_pts=[(0.34, -0.78, 1.16), (0.36, -0.60, 0.66), (0.36, -0.84, 0.28), (0.36, -0.74, 0.0)],
    )
    rig = fv2.build_quadruped_rig("ApexIronAurochs", bones)
    fm = fv2.FaunaMesh(mats)

    # Massive iron-hide bull torso with towering muscular shoulder hump
    stations = [
        (0.0, -1.18, 1.20, 0.28, 0.30),
        (0.0, -0.82, 1.24, 0.44, 0.48),
        (0.0, -0.34, 1.26, 0.46, 0.52),
        (0.0, 0.18, 1.34, 0.52, 0.60),
        (0.0, 0.64, 1.46, 0.54, 0.64),
        (0.0, 0.96, 1.46, 0.42, 0.50),
        (0.0, 1.20, 1.48, 0.33, 0.36),
        (0.0, 1.44, 1.36, 0.22, 0.23),
        (0.0, 1.68, 1.22, 0.16, 0.15),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
        {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(
        stations, "coat", weights, segs=14, ridge=0.11, belly_drop=0.10,
        mat_top="back", mat_bot="belly", zone_stations=(0, 6),
    )

    # High armored shoulder-hump ridge & rust-ochre dorsal mane stripe
    for cy, cz, h, bname in [(0.82, 1.82, 0.22, "Neck"), (0.58, 1.94, 0.26, "Chest"), (0.28, 1.88, 0.22, "Chest"), (-0.06, 1.78, 0.16, "Body")]:
        fm.sculpt_fur_tuft((0.0, cy + 0.08, cz - 0.08), (0.0, cy - 0.18, cz + h), 0.16, "accent", {bname: 1.0}, thick=0.09)

    # Shaggy bull dewlap / brisket beard hanging beneath neck & chest
    fm.sculpt_fur_tuft((0.0, 0.96, 1.12), (0.0, 0.82, 0.64), 0.26, "back", {"Neck": 0.65, "Chest": 0.35}, thick=0.12)
    fm.sculpt_fur_tuft((0.0, 0.64, 1.02), (0.0, 0.50, 0.62), 0.28, "back", {"Chest": 1.0}, thick=0.12)
    # Shaggy forehead wool boss between horns
    fm.sculpt_fur_tuft((0.0, 1.24, 1.66), (0.0, 1.44, 1.62), 0.22, "accent", {"Head": 1.0}, thick=0.10)

    # Broad bovine nose & hinged lower jaw
    fm.sculpt_tube([(0.0, 1.60, 1.24, 0.14, 0.11), (0.0, 1.74, 1.20, 0.12, 0.09)], "nose", [{"Head": 1.0}] * 2, segs=8)
    fm.sculpt_tube([(0.0, 1.16, 1.26, 0.18, 0.10), (0.0, 1.56, 1.12, 0.11, 0.07)], "belly", [{"Jaw": 1.0}] * 2, segs=8)

    # Long bull tail with dark tassel tuft
    fm.sculpt_tube(
        [(0.0, -1.16, 1.24, 0.09, 0.09), (0.0, -1.42, 0.92, 0.065, 0.065), (0.0, -1.52, 0.54, 0.045, 0.045)],
        "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6,
    )
    fm.sculpt_fur_tuft((0.0, -1.52, 0.58), (0.0, -1.58, 0.26), 0.11, "dark", {"Tail2": 1.0}, thick=0.065)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Iconic sweeping forward-curved primeval Aurochs lyre horns (massive bone base -> iron-dark tips!)
        horn_base = [
            (sx * 0.20, 1.22, 1.66),
            (sx * 0.48, 1.24, 1.76),
            (sx * 0.72, 1.44, 1.82),
            (sx * 0.78, 1.76, 1.88),
        ]
        fm.sculpt_curved_horn(horn_base, [0.115, 0.095, 0.076, 0.056], "bone", "Head", segs=8, smooth=True)
        horn_tip = [
            (sx * 0.76, 1.72, 1.87),
            (sx * 0.68, 2.02, 1.98),
            (sx * 0.52, 2.18, 2.14),
        ]
        fm.sculpt_curved_horn(horn_tip, [0.058, 0.036, 0.008], "dark", "Head", segs=7, smooth=True)

        fm.sculpt_ear((sx * 0.24, 1.06, 1.56), (sx * 0.52, 0.98, 1.62), 0.11, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.04)
        fm.sculpt_eye((sx * 0.24, 1.34, 1.48), 0.048, sx, "eye", "glint", "brow", "Head", brow=True)

        # Heavy muscular bovine limbs with cloven hooves
        fm.sculpt_limb(
            (sx * 0.36, 0.62, 1.18), (sx * 0.38, 0.56, 0.64),
            (sx * 0.38, 0.60, 0.26), (sx * 0.38, 0.64, 0.04),
            (0.22, 0.145, 0.105, 0.118), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="hoof",
        )
        fm.sculpt_limb(
            (sx * 0.34, -0.78, 1.16), (sx * 0.36, -0.60, 0.66),
            (sx * 0.36, -0.84, 0.28), (sx * 0.36, -0.74, 0.04),
            (0.24, 0.155, 0.105, 0.118), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="hoof",
        )

    mesh_obj = fm.build_skinned_mesh("ApexIronAurochsMesh", rig, max_ao_dist=0.95, ground_ao_height=0.38)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.10, 1.32), (0.56, 1.18, 0.60)),
        ("HitZone_Head", "Head", (0.0, 1.46, 1.54), (0.64, 0.52, 0.48)),
        ("HitZone_Legs_FL", "Fore.L", (0.38, 0.60, 0.58), (0.20, 0.22, 0.60)),
        ("HitZone_Legs_FR", "Fore.R", (-0.38, 0.60, 0.58), (0.20, 0.22, 0.60)),
        ("HitZone_Legs_HL", "Hind.L", (0.36, -0.74, 0.58), (0.20, 0.22, 0.60)),
        ("HitZone_Legs_HR", "Hind.R", (-0.36, -0.74, 0.58), (0.20, 0.22, 0.60)),
    ])

    s_idle, s_walk, s_run = wv2._make_gaits(walk_amp=0.40, run_amp=0.72, heavy=True, gallop=True, neck_nod=0.06)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.22, heavy=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.18, half_width=0.72, leg_len=1.18)
    fv2.add_action(rig, "Idle", 64, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 36, s_walk, loop=True)
    fv2.add_action(rig, "Run", 22, s_run, loop=True)
    fv2.add_action(rig, "Attack", 30, _aurochs_anim_trample_charge, loop=False)
    fv2.add_action(rig, "TrampleCharge", 30, _aurochs_anim_trample_charge, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "apex_iron_aurochs", max_foot_z=0.48)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "TrampleCharge", "Hit", "Death"])


# ==============================================================================
# 3. OCHRE TERRORBIRD (Giant Canyon Phorusrhacid - Bipedal Rig & BeakCleave)
# ==============================================================================

def _terrorbird_leg(phase: float, side: str, stride: float, knee: float):
    s = math.sin(phase)
    c = math.cos(phase)
    lift = max(0.0, c)
    push = max(0.0, -c)
    return {
        f"Hind.{side}": (stride * s + 0.18 * lift, 0.0, 0.0),
        f"LowerHind.{side}": (-knee * 0.80 * lift + 0.14 * push, 0.0, 0.0),
        f"FootHind.{side}": (-0.28 * s + 0.42 * lift, 0.0, 0.0),
    }


def _terrorbird_anim_idle(t: float):
    a = math.tau * t
    sw = math.sin(a)
    scan = math.sin(a * 0.5)
    turns = {
        "Body": (0.035 * sw, 0.015 * scan, 0.02 * scan),
        "Chest": (-0.03 * sw, 0.0, 0.03 * scan),
        "Neck": (-0.06 * sw, 0.04 * scan, 0.18 * scan),
        "Head": (0.06 * sw, -0.04 * scan, 0.22 * scan),
        "Jaw": (-0.05 * max(0.0, math.sin(a * 2.0)), 0.0, 0.0),
        "Wing.L": (0.04 * sw, -0.08 * max(0.0, sw), 0.06 * sw),
        "Wing.R": (0.04 * sw, 0.08 * max(0.0, sw), -0.06 * sw),
        "Tail": (-0.08 * sw, 0.0, 0.10 * scan),
        "Tail2": (-0.06 * sw, 0.0, 0.14 * scan),
    }
    return turns, (0.0, 0.0, -0.02 * abs(math.sin(a * 0.5)))


def _terrorbird_anim_walk(t: float):
    ph = math.tau * t
    sw = math.sin(ph)
    bob = math.cos(2.0 * ph)
    turns = {
        "Body": (0.05 + 0.04 * bob, 0.06 * sw, 0.05 * sw),
        "Chest": (-0.03 * bob, -0.04 * sw, -0.04 * sw),
        "Neck": (0.10 + 0.12 * bob, 0.0, -0.06 * sw),
        "Head": (-0.10 - 0.10 * bob, 0.0, 0.05 * sw),
        "Wing.L": (0.06, -0.10, 0.08 * sw),
        "Wing.R": (0.06, 0.10, -0.08 * sw),
        "Tail": (-0.12 - 0.08 * bob, 0.0, -0.14 * sw),
        "Tail2": (-0.08 * bob, 0.0, -0.18 * sw),
    }
    turns.update(_terrorbird_leg(ph, "L", 0.48, 0.72))
    turns.update(_terrorbird_leg(ph + math.pi, "R", 0.48, 0.72))
    return turns, (0.0, 0.05 * math.cos(ph), 0.06 * abs(math.sin(ph)))


def _terrorbird_anim_run(t: float):
    ph = math.tau * t
    sw = math.sin(ph)
    bob = math.cos(2.0 * ph)
    # Forward-leaning high-speed terrorbird sprint with wings flared for cornering
    turns = {
        "Body": (0.26 + 0.06 * bob, 0.07 * sw, 0.06 * sw),
        "Chest": (0.08 - 0.04 * bob, -0.05 * sw, -0.05 * sw),
        "Neck": (0.24 + 0.08 * bob, 0.0, -0.07 * sw),
        "Head": (-0.42 - 0.06 * bob, 0.0, 0.06 * sw),
        "Jaw": (-0.10, 0.0, 0.0),
        "Wing.L": (0.10, -0.46, 0.24 + 0.10 * sw),
        "Wing.R": (0.10, 0.46, -0.24 + 0.10 * sw),
        "Tail": (-0.28 - 0.06 * bob, 0.0, -0.16 * sw),
        "Tail2": (-0.18, 0.0, -0.22 * sw),
    }
    turns.update(_terrorbird_leg(ph, "L", 0.86, 1.08))
    turns.update(_terrorbird_leg(ph + math.pi, "R", 0.86, 1.08))
    return turns, (0.0, 0.09 * math.cos(ph), 0.11 * abs(math.sin(ph)) - 0.05)


def _terrorbird_anim_beak_cleave(t: float):
    # 24 frames @ 30fps (0.80s); sharp windup peaks at t=0.42 (~0.34s), lightning hatchet cleave at t=0.66
    if t < 0.42:
        u = _sm(t / 0.42)
        rear, cleave = u, 0.0
    elif t < 0.66:
        u = _sm((t - 0.42) / 0.24)
        rear, cleave = 1.0 - u, u
    else:
        u = _sm((t - 0.66) / 0.34)
        rear, cleave = 0.0, 1.0 - u

    turns = {
        "Body": (-0.24 * rear + 0.34 * cleave, 0.0, 0.06 * rear - 0.08 * cleave),
        "Chest": (-0.14 * rear + 0.22 * cleave, 0.0, 0.0),
        "Neck": (-0.48 * rear + 0.72 * cleave, 0.0, 0.0),
        "Head": (-0.26 * rear + 0.54 * cleave, 0.0, 0.0),
        "Jaw": (-0.52 * rear - 0.12 * cleave, 0.0, 0.0),
        "Wing.L": (-0.18 * rear + 0.12 * cleave, -0.65 * rear - 0.35 * cleave, 0.45 * rear),
        "Wing.R": (-0.18 * rear + 0.12 * cleave, 0.65 * rear + 0.35 * cleave, -0.45 * rear),
        "Tail": (0.28 * rear - 0.42 * cleave, 0.0, 0.0),
        "Tail2": (0.22 * rear - 0.34 * cleave, 0.0, 0.0),
        "Hind.L": (0.22 * rear - 0.28 * cleave, 0.0, 0.0),
        "LowerHind.L": (-0.20 * rear + 0.16 * cleave, 0.0, 0.0),
        "Hind.R": (-0.16 * rear + 0.24 * cleave, 0.0, 0.0),
        "LowerHind.R": (0.14 * rear - 0.18 * cleave, 0.0, 0.0),
    }
    return turns, (0.0, -0.18 * rear + 0.46 * cleave, 0.08 * rear - 0.12 * cleave)


def _terrorbird_anim_hit(t: float):
    e = _c1_impulse(t, peak=0.22)
    turns = {
        "Body": (-0.14 * e, 0.08 * e, 0.07 * e),
        "Chest": (-0.10 * e, 0.0, -0.06 * e),
        "Neck": (-0.22 * e, 0.0, 0.16 * e),
        "Head": (-0.26 * e, -0.08 * e, 0.20 * e),
        "Jaw": (-0.24 * e, 0.0, 0.0),
        "Wing.L": (0.0, -0.45 * e, 0.28 * e),
        "Wing.R": (0.0, 0.45 * e, -0.28 * e),
        "Tail": (0.24 * e, 0.0, -0.16 * e),
        "Hind.L": (0.14 * e, 0.0, 0.0),
        "LowerHind.L": (-0.22 * e, 0.0, 0.0),
        "Hind.R": (0.12 * e, 0.0, 0.0),
        "LowerHind.R": (-0.20 * e, 0.0, 0.0),
    }
    return turns, (0.0, -0.10 * e, -0.07 * e)


def _terrorbird_anim_death(t: float):
    # Bipedal collapse: legs buckle -> body rolls onto left flank -> upper right leg & long neck rest on floor
    k = _sm(min(1.0, t / 0.38))
    r = _sm(max(0.0, (t - 0.18) / 0.68))
    settle = math.sin(math.pi * _sm(max(0.0, (t - 0.80) / 0.20))) * 0.035
    l_bend = 1.0 - r
    ry_body = 1.48
    ry_upper = -0.52  # Droops upper right leg from upper hip onto floor
    turns = {
        "Body": (0.18 * k + 0.06 * r, ry_body * r + settle, 0.05 * r),
        "Chest": (0.12 * k, -0.06 * r, 0.06 * r),
        "Neck": (0.34 * k + 0.26 * r, -0.24 * r, 0.12 * r),
        "Head": (0.22 * k + 0.18 * r, -0.28 * r, 0.14 * r),
        "Jaw": (-0.22 * r, 0.0, 0.0),
        "Wing.L": (0.0, 0.14 * r, 0.18 * r),
        "Wing.R": (0.0, -0.42 * r, -0.24 * r),
        "Tail": (-0.16 * r, -0.18 * r, 0.14 * r),
        "Tail2": (-0.12 * r, -0.14 * r, 0.12 * r),
        # Lower left leg lies flat on floor
        "Hind.L": (-0.42 * k * l_bend - 0.34 * r, 0.12 * r, -0.06 * r),
        "LowerHind.L": (0.62 * k * l_bend + 0.44 * r, 0.08 * r, 0.0),
        "FootHind.L": (-0.20 * r, 0.0, 0.0),
        # Upper right leg droops down to rest on earth
        "Hind.R": (-0.36 * k * l_bend - 0.46 * r, ry_upper * r, -0.04 * r),
        "LowerHind.R": (0.56 * k * l_bend + 0.48 * r, -0.08 * r, 0.0),
        "FootHind.R": (-0.24 * r, 0.0, 0.0),
    }
    dz = -(0.28 * k + 0.44 * r)
    return turns, (0.08 * r, 0.0, dz)


def build_apex_ochre_terrorbird(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.74, 0.46, 0.18),
        "back": (0.40, 0.17, 0.07),
        "belly": (0.86, 0.72, 0.46),
        "accent": (0.78, 0.22, 0.11),   # Crimson-terracotta war crest & throat wattle!
        "dark": (0.14, 0.12, 0.11),
        "bone": (0.88, 0.68, 0.28),     # Golden-horn hatchet beak & talons
        "nose": (0.58, 0.24, 0.10),
        "inner_ear": (0.64, 0.24, 0.14),
        "brow": (0.34, 0.14, 0.06),
        "eye": (0.96, 0.78, 0.08),
    }
    mats = fv2.build_fauna_materials(palette)

    # 16-bone bipedal avian apex rig
    bones = [
        ("Body", None, (0.0, -0.10, 1.24), (0.0, 0.22, 1.32)),
        ("Chest", "Body", (0.0, 0.18, 1.32), (0.0, 0.46, 1.54)),
        ("Neck", "Chest", (0.0, 0.42, 1.56), (0.0, 0.56, 2.08)),
        ("Head", "Neck", (0.0, 0.56, 2.08), (0.0, 1.18, 2.06)),
        ("Jaw", "Head", (0.0, 0.62, 1.96), (0.0, 1.08, 1.94)),
        ("Tail", "Body", (0.0, -0.44, 1.18), (0.0, -0.84, 1.06)),
        ("Tail2", "Tail", (0.0, -0.84, 1.06), (0.0, -1.26, 0.94)),
        ("Wing.L", "Chest", (0.30, 0.20, 1.44), (0.42, -0.18, 1.22)),
        ("Wing.R", "Chest", (-0.30, 0.20, 1.44), (-0.42, -0.18, 1.22)),
        ("Hind.L", "Body", (0.24, -0.06, 1.18), (0.26, 0.10, 0.68)),
        ("LowerHind.L", "Hind.L", (0.26, 0.10, 0.68), (0.26, -0.10, 0.24)),
        ("FootHind.L", "LowerHind.L", (0.26, -0.10, 0.24), (0.26, 0.08, 0.0)),
        ("Hind.R", "Body", (-0.24, -0.06, 1.18), (-0.26, 0.10, 0.68)),
        ("LowerHind.R", "Hind.R", (-0.26, 0.10, 0.68), (-0.26, -0.10, 0.24)),
        ("FootHind.R", "LowerHind.R", (-0.26, -0.10, 0.24), (-0.26, 0.08, 0.0)),
    ]
    rig = fv2.build_quadruped_rig("ApexOchreTerrorbird", bones)
    fm = fv2.FaunaMesh(mats)

    # Plump feathered avian torso -> S-curved muscular neck -> broad raptor-bird skull
    stations = [
        (0.0, -0.52, 1.16, 0.20, 0.22),
        (0.0, -0.22, 1.22, 0.34, 0.36),
        (0.0, 0.12, 1.32, 0.38, 0.42),
        (0.0, 0.38, 1.48, 0.32, 0.36),
        (0.0, 0.46, 1.72, 0.18, 0.20),
        (0.0, 0.50, 1.94, 0.16, 0.18),
        (0.0, 0.58, 2.12, 0.19, 0.20),
        (0.0, 0.76, 2.12, 0.15, 0.18),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Chest": 0.75, "Body": 0.25},
        {"Chest": 0.85, "Neck": 0.15}, {"Neck": 0.9, "Chest": 0.1}, {"Neck": 0.75, "Head": 0.25},
        {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(
        stations, "coat", weights, segs=14, ridge=0.05, belly_drop=0.06,
        mat_top="back", mat_bot="belly", zone_stations=(0, 5),
    )

    # Iconic massive deep-keeled hooked Phorusrhacid hatchet beak!
    beak_upper = [
        (0.0, 0.72, 2.14, 0.13, 0.17),
        (0.0, 0.94, 2.16, 0.10, 0.16),
        (0.0, 1.14, 2.12, 0.065, 0.12),
        (0.0, 1.26, 2.02, 0.032, 0.06),
        (0.0, 1.28, 1.91, 0.012, 0.022),
    ]
    fm.sculpt_tube(beak_upper, "bone", [{"Head": 1.0}] * 5, segs=8, ridge=0.04, smooth=False, mat_top="nose")

    # Articulated lower hatchet jaw
    beak_lower = [
        (0.0, 0.64, 1.96, 0.11, 0.075),
        (0.0, 0.90, 1.95, 0.078, 0.06),
        (0.0, 1.12, 1.96, 0.042, 0.04),
        (0.0, 1.20, 1.97, 0.016, 0.018),
    ]
    fm.sculpt_tube(beak_lower, "bone", [{"Jaw": 1.0}] * 4, segs=8, smooth=False)

    # Swept-back crimson-terracotta war-plume head crest & throat feathers
    crest_plumes = [
        ((0.0, 0.60, 2.28), (0.0, 0.22, 2.52), 0.11, "accent"),
        ((0.0, 0.52, 2.24), (0.0, 0.14, 2.38), 0.10, "back"),
        ((0.0, 0.46, 2.16), (0.0, 0.12, 2.22), 0.09, "accent"),
    ]
    for o, tp, w, mk in crest_plumes:
        fm.sculpt_fur_tuft(o, tp, w, mk, {"Head": 1.0}, thick=0.045)
    for sx in (-1.0, 1.0):
        fm.sculpt_fur_tuft((sx * 0.09, 0.56, 2.26), (sx * 0.18, 0.24, 2.44), 0.08, "accent", {"Head": 1.0}, thick=0.035)
    # Neck ruff hackles
    fm.sculpt_fur_tuft((0.0, 0.44, 1.62), (0.0, 0.62, 1.32), 0.22, "accent", {"Neck": 0.6, "Chest": 0.4}, thick=0.08)

    # Fanned avian rudder tail plumes
    fm.sculpt_tube(
        [(0.0, -0.46, 1.18, 0.18, 0.14), (0.0, -0.84, 1.08, 0.14, 0.08), (0.0, -1.24, 0.96, 0.09, 0.04)],
        "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=8,
    )
    for ang, mk in [(-0.24, "back"), (-0.10, "accent"), (0.0, "coat"), (0.10, "accent"), (0.24, "back")]:
        fm.sculpt_fur_tuft(
            (ang * 0.35, -0.74, 1.08),
            (ang * 1.15, -1.36, 0.92),
            0.12, mk, {"Tail": 0.3, "Tail2": 0.7}, thick=0.032,
        )

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Fierce predator eye with deep brow ridge
        fm.sculpt_eye((sx * 0.155, 0.72, 2.16), 0.046, sx, "eye", "glint", "brow", "Head", brow=True)

        # Vestigial feathered terrorbird wings with wing-feathers
        fm.sculpt_tube(
            [
                (sx * 0.32, 0.22, 1.44, 0.10, 0.16),
                (sx * 0.42, 0.02, 1.32, 0.08, 0.18),
                (sx * 0.40, -0.22, 1.22, 0.05, 0.12),
            ],
            "back", [{f"Wing.{side}": 1.0}] * 3, segs=7,
        )
        for wy, wz in [(0.06, 1.26), (-0.08, 1.20), (-0.22, 1.16)]:
            fm.sculpt_fur_tuft(
                (sx * 0.40, wy, wz), (sx * 0.46, wy - 0.26, wz - 0.14),
                0.08, "dark", {f"Wing.{side}": 1.0}, thick=0.025,
            )

        # Powerful digitigrade running avian legs + 3-toed raptor talons
        fm.sculpt_limb(
            (sx * 0.24, -0.06, 1.18), (sx * 0.26, 0.10, 0.68),
            (sx * 0.26, -0.10, 0.24), (sx * 0.26, 0.06, 0.04),
            (0.18, 0.095, 0.058, 0.072), "coat", "dark", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )
        # Splayed 3-toed avian raptor talons grounded at z=0
        for tx_off, ty_len in [(-0.11, 0.26), (0.0, 0.34), (0.11, 0.26)]:
            fm.sculpt_tube(
                [
                    (sx * 0.26 + tx_off * 0.3, 0.06, 0.05, 0.036, 0.032),
                    (sx * 0.26 + tx_off, 0.06 + ty_len * 0.72, 0.035, 0.028, 0.024),
                ],
                "dark", [{f"FootHind.{side}": 1.0}] * 2, segs=5, flat_bottom_z=0.0,
            )
            fm.sculpt_curved_horn(
                [
                    (sx * 0.26 + tx_off, 0.06 + ty_len * 0.70, 0.038),
                    (sx * 0.26 + tx_off * 1.15, 0.06 + ty_len, 0.010),
                ],
                [0.024, 0.005], "bone", f"FootHind.{side}", segs=4,
            )

    mesh_obj = fm.build_skinned_mesh("ApexOchreTerrorbirdMesh", rig, max_ao_dist=0.85, ground_ao_height=0.35)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.04, 1.32), (0.42, 0.56, 0.44)),
        ("HitZone_Head", "Head", (0.0, 0.86, 2.08), (0.24, 0.44, 0.30)),
        ("HitZone_Legs_HL", "Hind.L", (0.26, 0.0, 0.58), (0.16, 0.22, 0.60)),
        ("HitZone_Legs_HR", "Hind.R", (-0.26, 0.0, 0.58), (0.16, 0.22, 0.60)),
        ("HitZone_Legs_FL", "Wing.L", (0.38, 0.02, 1.32), (0.14, 0.28, 0.22)),
        ("HitZone_Legs_FR", "Wing.R", (-0.38, 0.02, 1.32), (0.14, 0.28, 0.22)),
    ])

    fv2.add_action(rig, "Idle", 60, _terrorbird_anim_idle, loop=True)
    fv2.add_action(rig, "Walk", 28, _terrorbird_anim_walk, loop=True)
    fv2.add_action(rig, "Run", 18, _terrorbird_anim_run, loop=True)
    fv2.add_action(rig, "Attack", 24, _terrorbird_anim_beak_cleave, loop=False)
    fv2.add_action(rig, "BeakCleave", 24, _terrorbird_anim_beak_cleave, loop=False)
    fv2.add_action(rig, "Hit", 16, _terrorbird_anim_hit, loop=False)
    fv2.add_action(rig, "Death", 34, _terrorbird_anim_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "apex_ochre_terrorbird", max_foot_z=0.52)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "BeakCleave", "Hit", "Death"])


# ==============================================================================
# 4. FROST MEGACEROPS (Alpine Brontothere Titan w/ Paired Y-Horns - HornToss)
# ==============================================================================

def _megacerops_anim_horn_toss(t: float):
    # 36 frames @ 30fps (1.2s); heavy windup drops Y-horns low at t=0.50 (0.60s), then violent skyward toss at t=0.72
    if t < 0.50:
        u = _sm(t / 0.50)
        dip, toss = u, 0.0
    elif t < 0.72:
        u = _sm((t - 0.50) / 0.22)
        dip, toss = 1.0 - u, u
    else:
        u = _sm((t - 0.72) / 0.28)
        dip, toss = 0.0, 1.0 - u

    turns = {
        "Body": (-0.14 * dip + 0.16 * toss, 0.0, 0.0),
        "Chest": (0.20 * dip - 0.22 * toss, 0.0, 0.0),
        "Neck": (0.48 * dip - 0.56 * toss, 0.0, 0.08 * dip - 0.10 * toss),
        "Head": (0.36 * dip - 0.62 * toss, 0.0, 0.10 * dip - 0.12 * toss),
        "Jaw": (-0.18 * toss, 0.0, 0.0),
        "Fore.L": (-0.28 * dip + 0.32 * toss, 0.0, 0.0),
        "LowerFore.L": (-0.26 * dip, 0.0, 0.0),
        "Fore.R": (-0.24 * dip + 0.28 * toss, 0.0, 0.0),
        "LowerFore.R": (-0.24 * dip, 0.0, 0.0),
        "Hind.L": (-0.18 * dip - 0.22 * toss, 0.0, 0.0),
        "Hind.R": (-0.18 * dip - 0.22 * toss, 0.0, 0.0),
        "Tail": (-0.24 * dip - 0.36 * toss, 0.0, 0.16 * toss),
        "Tail2": (-0.20 * toss, 0.0, 0.22 * toss),
    }
    return turns, (0.0, -0.22 * dip + 0.44 * toss, -0.14 * dip + 0.12 * toss)


def build_apex_frost_megacerops(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.50, 0.49, 0.46),
        "back": (0.25, 0.25, 0.27),
        "belly": (0.62, 0.60, 0.57),
        "accent": (0.85, 0.88, 0.92),   # Snow-dusted frost dorsal shoulder mantle!
        "dark": (0.12, 0.12, 0.14),
        "bone": (0.86, 0.84, 0.78),     # Glacier-ivory paired Y-horns
        "nose": (0.22, 0.21, 0.23),
        "inner_ear": (0.38, 0.30, 0.30),
        "brow": (0.20, 0.20, 0.22),
        "eye": (0.88, 0.66, 0.18),
    }
    mats = fv2.build_fauna_materials(palette)

    bones = wv2._quadruped_bones_21(
        hip_z=1.24, chest_z=1.52,
        neck_base=(0.0, 0.86, 1.50), head_base=(0.0, 1.32, 1.44), muzzle=(0.0, 2.12, 1.24),
        jaw_head=(0.0, 1.36, 1.24), jaw_tail=(0.0, 1.98, 1.12),
        ear_base=(0.28, 1.24, 1.62), ear_tip=(0.48, 1.16, 1.78),
        tail_pts=[(0.0, -1.36, 1.28), (0.0, -1.62, 0.96), (0.0, -1.70, 0.62)],
        fore_pts=[(0.48, 0.78, 1.28), (0.50, 0.76, 0.72), (0.50, 0.78, 0.30), (0.50, 0.80, 0.0)],
        hind_pts=[(0.46, -0.94, 1.20), (0.48, -0.84, 0.68), (0.48, -0.94, 0.28), (0.48, -0.90, 0.0)],
    )
    rig = fv2.build_quadruped_rig("ApexFrostMegacerops", bones)
    fm = fv2.FaunaMesh(mats)

    # Colossal sloping brontothere torso with massive high alpine shoulder hump & saddle-dipped skull
    stations = [
        (0.0, -1.38, 1.24, 0.34, 0.38),
        (0.0, -0.96, 1.30, 0.56, 0.58),
        (0.0, -0.38, 1.38, 0.64, 0.68),
        (0.0, 0.24, 1.50, 0.68, 0.76),
        (0.0, 0.76, 1.62, 0.66, 0.78),
        (0.0, 1.14, 1.50, 0.48, 0.52),
        (0.0, 1.42, 1.44, 0.38, 0.36),
        (0.0, 1.74, 1.30, 0.30, 0.25),
        (0.0, 2.08, 1.24, 0.24, 0.20),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.55, "Chest": 0.45},
        {"Chest": 0.82, "Body": 0.18}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25},
        {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(
        stations, "coat", weights, segs=14, ridge=0.14, belly_drop=0.12,
        mat_top="accent", mat_bot="belly", zone_stations=(0, 6),
    )

    # Towering frost-mantled dorsal shoulder hump & shaggy winter cape tufts
    for cy, cz, h, bname in [(0.92, 2.04, 0.24, "Neck"), (0.64, 2.26, 0.30, "Chest"), (0.28, 2.18, 0.26, "Chest"), (-0.12, 2.00, 0.18, "Body")]:
        fm.sculpt_fur_tuft((0.0, cy + 0.10, cz - 0.10), (0.0, cy - 0.22, cz + h), 0.24, "accent", {bname: 1.0}, thick=0.12)
    fm.sculpt_fur_tuft((0.0, 1.04, 1.12), (0.0, 0.92, 0.66), 0.36, "back", {"Chest": 0.7, "Neck": 0.3}, thick=0.15)

    # Broad blunted muzzle & heavy jaw
    fm.sculpt_tube([(0.0, 1.98, 1.24, 0.22, 0.16), (0.0, 2.18, 1.22, 0.18, 0.13)], "nose", [{"Head": 1.0}] * 2, segs=8)
    fm.sculpt_tube([(0.0, 1.38, 1.20, 0.24, 0.12), (0.0, 1.96, 1.12, 0.16, 0.09)], "belly", [{"Jaw": 1.0}] * 2, segs=8)

    # Tufted rhino-like tail
    fm.sculpt_tube(
        [(0.0, -1.36, 1.28, 0.10, 0.10), (0.0, -1.62, 0.96, 0.075, 0.075), (0.0, -1.70, 0.62, 0.055, 0.055)],
        "back", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=6,
    )
    fm.sculpt_fur_tuft((0.0, -1.70, 0.66), (0.0, -1.76, 0.36), 0.12, "dark", {"Tail2": 1.0}, thick=0.07)

    # Central nasal horn bridge fusing the paired Megacerops Y-horns
    fm.sculpt_tube(
        [(0.0, 1.88, 1.42, 0.24, 0.16), (0.0, 2.04, 1.56, 0.20, 0.14)],
        "coat", [{"Head": 1.0}] * 2, segs=8,
    )

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Signature Megacerops paired Y-shaped blunt battering-ram nasal horns!
        y_horn = [
            (sx * 0.12, 1.96, 1.48),
            (sx * 0.22, 2.14, 1.72),
            (sx * 0.34, 2.30, 2.02),
            (sx * 0.42, 2.38, 2.26),
        ]
        fm.sculpt_curved_horn(y_horn, [0.135, 0.115, 0.095, 0.068], "bone", "Head", segs=8, smooth=True)
        # Frost flank wool fringe
        fm.sculpt_fur_tuft((sx * 0.56, 0.42, 1.18), (sx * 0.64, 0.20, 0.86), 0.22, "back", {"Chest": 1.0}, thick=0.09)

        fm.sculpt_ear((sx * 0.28, 1.24, 1.62), (sx * 0.50, 1.16, 1.80), 0.11, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.04)
        fm.sculpt_eye((sx * 0.30, 1.58, 1.44), 0.052, sx, "eye", "glint", "brow", "Head", brow=True)

        # Massive columnar titan legs grounded at z=0
        fm.sculpt_limb(
            (sx * 0.48, 0.78, 1.28), (sx * 0.50, 0.76, 0.72),
            (sx * 0.50, 0.78, 0.30), (sx * 0.50, 0.80, 0.08),
            (0.30, 0.24, 0.21, 0.24), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=10, foot_style="column",
        )
        fm.sculpt_limb(
            (sx * 0.46, -0.94, 1.20), (sx * 0.48, -0.84, 0.68),
            (sx * 0.48, -0.94, 0.28), (sx * 0.48, -0.90, 0.08),
            (0.31, 0.24, 0.21, 0.24), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=10, foot_style="column",
        )

    mesh_obj = fm.build_skinned_mesh("ApexFrostMegaceropsMesh", rig, max_ao_dist=1.05, ground_ao_height=0.42)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.15, 1.48), (0.72, 1.38, 0.74)),
        ("HitZone_Head", "Head", (0.0, 1.86, 1.56), (0.48, 0.62, 0.56)),
        ("HitZone_Legs_FL", "Fore.L", (0.50, 0.78, 0.64), (0.26, 0.28, 0.66)),
        ("HitZone_Legs_FR", "Fore.R", (-0.50, 0.78, 0.64), (0.26, 0.28, 0.66)),
        ("HitZone_Legs_HL", "Hind.L", (0.48, -0.90, 0.60), (0.26, 0.28, 0.62)),
        ("HitZone_Legs_HR", "Hind.R", (-0.48, -0.90, 0.60), (0.26, 0.28, 0.62)),
    ])

    s_idle, s_walk, s_run = wv2._make_gaits(walk_amp=0.34, run_amp=0.58, heavy=True, gallop=False, neck_nod=0.05)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.35, heavy=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.24, half_width=0.92, leg_len=1.26)
    fv2.add_action(rig, "Idle", 68, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 40, s_walk, loop=True)
    fv2.add_action(rig, "Run", 24, s_run, loop=True)
    fv2.add_action(rig, "Attack", 36, _megacerops_anim_horn_toss, loop=False)
    fv2.add_action(rig, "HornToss", 36, _megacerops_anim_horn_toss, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "apex_frost_megacerops", max_foot_z=0.56)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "HornToss", "Hit", "Death"])


# ==============================================================================
# 5. BOG SNAPPER (Giant Prehistoric Marsh Snapping Turtle - CrushClamp)
# ==============================================================================

def _snapper_anim_crush_clamp(t: float):
    # 34 frames @ 30fps (~1.13s); windup retracts head & opens hooked beak wide at t=0.49 (~0.55s),
    # then lightning neck-extension clamp & shake at t=0.68
    if t < 0.49:
        u = _sm(t / 0.49)
        coil, snap, shake = u, 0.0, 0.0
    elif t < 0.68:
        u = _sm((t - 0.49) / 0.19)
        coil, snap, shake = 1.0 - u, u, math.sin(u * math.tau)
    else:
        u = _sm((t - 0.68) / 0.32)
        coil, snap, shake = 0.0, 1.0 - u, 0.0

    turns = {
        "Body": (-0.08 * coil + 0.10 * snap, 0.0, 0.06 * shake),
        "Chest": (-0.06 * coil + 0.08 * snap, 0.0, 0.0),
        "Neck": (-0.34 * coil + 0.38 * snap, 0.0, 0.14 * shake),
        "Head": (0.28 * coil - 0.18 * snap, 0.0, 0.18 * shake),
        "Jaw": (-0.64 * coil + 0.06 * snap, 0.0, 0.0),
        "Fore.L": (-0.16 * coil + 0.24 * snap, 0.0, 0.12 * snap),
        "Fore.R": (-0.16 * coil + 0.24 * snap, 0.0, -0.12 * snap),
        "Hind.L": (0.14 * coil - 0.18 * snap, 0.0, 0.0),
        "Hind.R": (0.14 * coil - 0.18 * snap, 0.0, 0.0),
        "Tail": (0.12 * coil - 0.16 * snap, 0.0, -0.22 * shake),
        "Tail2": (0.08 * coil - 0.12 * snap, 0.0, -0.30 * shake),
        "Tail3": (0.0, 0.0, -0.36 * shake),
    }
    return turns, (0.0, -0.16 * coil + 0.38 * snap, -0.05 * coil + 0.04 * snap)


def build_apex_bog_snapper(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.27, 0.33, 0.21),
        "back": (0.17, 0.21, 0.13),     # Dark peat-bronze armored carapace
        "belly": (0.56, 0.51, 0.34),    # Mossy ochre plastron
        "accent": (0.41, 0.49, 0.29),   # Lichen-sage scute ridges
        "dark": (0.10, 0.11, 0.09),
        "bone": (0.78, 0.72, 0.56),     # Horn-bone hooked beak & shell spikes
        "nose": (0.18, 0.22, 0.14),
        "inner_ear": (0.24, 0.28, 0.18),
        "brow": (0.14, 0.18, 0.11),
        "eye": (0.90, 0.76, 0.14),
    }
    mats = fv2.build_fauna_materials(palette)

    bones = wv2._quadruped_bones_21(
        hip_z=0.52, chest_z=0.56,
        neck_base=(0.0, 0.72, 0.56), head_base=(0.0, 1.12, 0.58), muzzle=(0.0, 1.62, 0.52),
        jaw_head=(0.0, 1.16, 0.45), jaw_tail=(0.0, 1.56, 0.42),
        ear_base=(0.24, 1.14, 0.64), ear_tip=(0.34, 1.06, 0.68),
        tail_pts=[
            (0.0, -0.92, 0.46),
            (0.0, -1.36, 0.36),
            (0.0, -1.78, 0.26),
            (0.0, -2.14, 0.18),
        ],
        fore_pts=[(0.62, 0.62, 0.44), (0.80, 0.56, 0.24), (0.82, 0.68, 0.10), (0.84, 0.78, 0.0)],
        hind_pts=[(0.58, -0.64, 0.44), (0.76, -0.56, 0.24), (0.78, -0.74, 0.10), (0.80, -0.64, 0.0)],
    )
    rig = fv2.build_quadruped_rig("ApexBogSnapper", bones)
    fm = fv2.FaunaMesh(mats)

    # Massive domed prehistoric snapping-turtle carapace shell (broad armored oval dome)
    shell_st = [
        (0.0, -1.04, 0.48, 0.46, 0.22),
        (0.0, -0.68, 0.60, 0.80, 0.42),
        (0.0, -0.18, 0.66, 0.94, 0.50),
        (0.0, 0.34, 0.64, 0.90, 0.48),
        (0.0, 0.78, 0.56, 0.66, 0.32),
        (0.0, 0.94, 0.50, 0.42, 0.18),
    ]
    shell_w = [
        {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.6, "Chest": 0.4},
        {"Chest": 0.75, "Body": 0.25}, {"Chest": 0.9, "Body": 0.1}, {"Chest": 1.0},
    ]
    fm.sculpt_tube(
        shell_st, "back", shell_w, segs=16, ridge=0.08, belly_drop=0.02,
        flat_bottom_z=0.22, mat_top="back", mat_bot="belly", zone_stations=(0, 5),
    )

    # Three longitudinal jagged prehistoric carapace keel rows (Alligator Snapping Turtle signature!)
    for cy, cz, h, bname in [
        (0.56, 0.98, 0.22, "Chest"), (0.18, 1.12, 0.26, "Chest"),
        (-0.22, 1.14, 0.26, "Body"), (-0.60, 1.02, 0.22, "Body"),
    ]:
        # Central ridge peak
        fm.sculpt_fur_tuft((0.0, cy + 0.08, cz - 0.04), (0.0, cy - 0.14, cz + h), 0.13, "accent", {bname: 1.0}, thick=0.08)
        # Lateral dorsal keel peaks
        for sx in (-1.0, 1.0):
            fm.sculpt_fur_tuft(
                (sx * 0.44, cy + 0.06, cz - 0.18),
                (sx * 0.54, cy - 0.12, cz - 0.02 + h * 0.75),
                0.11, "accent", {bname: 1.0}, thick=0.07,
            )

    # Serrated marginal shell rim spikes around perimeter
    for sx in (-1.0, 1.0):
        for my, mx, mz, bname in [
            (0.62, 0.74, 0.46, "Chest"), (0.24, 0.92, 0.46, "Chest"),
            (-0.18, 0.96, 0.46, "Body"), (-0.60, 0.84, 0.46, "Body"), (-0.92, 0.56, 0.44, "Body"),
        ]:
            fm.sculpt_curved_horn(
                [(sx * mx, my, mz), (sx * (mx + 0.16), my - 0.08, mz - 0.04)],
                [0.065, 0.012], "bone", bname, segs=5,
            )

    # Thick armored extensible neck -> broad triangular snapping-turtle skull
    neck_head = [
        (0.0, 0.68, 0.56, 0.30, 0.24),
        (0.0, 0.96, 0.58, 0.26, 0.22),
        (0.0, 1.24, 0.60, 0.29, 0.23),
        (0.0, 1.48, 0.56, 0.21, 0.16),
    ]
    fm.sculpt_tube(
        neck_head, "coat", [{"Chest": 0.3, "Neck": 0.7}, {"Neck": 0.8, "Head": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        segs=12, ridge=0.04, mat_top="back", mat_bot="belly",
    )

    # Vicious hooked bone upper & lower crushing snapping-turtle beak
    fm.sculpt_tube(
        [(0.0, 1.42, 0.56, 0.18, 0.13), (0.0, 1.62, 0.54, 0.12, 0.10), (0.0, 1.72, 0.46, 0.045, 0.055)],
        "bone", [{"Head": 1.0}] * 3, segs=8, smooth=False,
    )
    fm.sculpt_tube(
        [(0.0, 1.18, 0.44, 0.22, 0.10), (0.0, 1.46, 0.42, 0.15, 0.085), (0.0, 1.64, 0.44, 0.075, 0.06)],
        "bone", [{"Jaw": 1.0}] * 3, segs=8, smooth=False, mat_bot="belly",
    )

    # Heavy armored saw-crested tail
    fm.sculpt_tube(
        [
            (0.0, -0.90, 0.46, 0.22, 0.20),
            (0.0, -1.36, 0.36, 0.15, 0.15),
            (0.0, -1.78, 0.26, 0.10, 0.11),
            (0.0, -2.14, 0.18, 0.05, 0.06),
        ],
        "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}],
        segs=8, mat_top="back", mat_bot="belly",
    )
    for cy, cz, h, bname in [(-1.14, 0.54, 0.16, "Tail"), (-1.48, 0.44, 0.16, "Tail2"), (-1.82, 0.34, 0.14, "Tail3")]:
        fm.sculpt_fur_tuft((0.0, cy + 0.06, cz - 0.02), (0.0, cy - 0.10, cz + h), 0.055, "bone", {bname: 1.0}, thick=0.04)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Meiolania-style armored horn-knobs at back corners of skull!
        fm.sculpt_curved_horn(
            [(sx * 0.22, 1.16, 0.66), (sx * 0.38, 1.04, 0.72)],
            [0.068, 0.016], "bone", "Head", segs=6,
        )
        fm.sculpt_ear((sx * 0.24, 1.14, 0.62), (sx * 0.34, 1.06, 0.64), 0.06, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.02)
        fm.sculpt_eye((sx * 0.21, 1.38, 0.64), 0.048, sx, "eye", "glint", "brow", "Head", brow=True)

        # Heavy armored sprawled digging limbs with thick claws
        fm.sculpt_limb(
            (sx * 0.62, 0.62, 0.44), (sx * 0.80, 0.56, 0.24),
            (sx * 0.82, 0.68, 0.10), (sx * 0.84, 0.78, 0.03),
            (0.20, 0.16, 0.13, 0.15), "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="paw",
        )
        fm.sculpt_limb(
            (sx * 0.58, -0.64, 0.44), (sx * 0.76, -0.56, 0.24),
            (sx * 0.78, -0.74, 0.10), (sx * 0.80, -0.64, 0.03),
            (0.21, 0.16, 0.13, 0.15), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh("ApexBogSnapperMesh", rig, max_ao_dist=0.90, ground_ao_height=0.34)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.06, 0.66), (0.94, 1.04, 0.52)),
        ("HitZone_Head", "Head", (0.0, 1.36, 0.54), (0.32, 0.42, 0.28)),
        ("HitZone_Legs_FL", "Fore.L", (0.76, 0.66, 0.24), (0.22, 0.26, 0.24)),
        ("HitZone_Legs_FR", "Fore.R", (-0.76, 0.66, 0.24), (0.22, 0.26, 0.24)),
        ("HitZone_Legs_HL", "Hind.L", (0.74, -0.64, 0.24), (0.22, 0.26, 0.24)),
        ("HitZone_Legs_HR", "Hind.R", (-0.74, -0.64, 0.24), (0.22, 0.26, 0.24)),
    ])

    s_idle, s_walk, s_run = wv2._make_gaits(walk_amp=0.30, run_amp=0.50, heavy=True, gallop=False, crawler=True)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.12, heavy=True, low_crawler=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=0.31, half_width=0.88, leg_len=0.44, has_tail3=True, low_crawler=True)
    fv2.add_action(rig, "Idle", 68, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 40, s_walk, loop=True)
    fv2.add_action(rig, "Run", 26, s_run, loop=True)
    fv2.add_action(rig, "Attack", 34, _snapper_anim_crush_clamp, loop=False)
    fv2.add_action(rig, "CrushClamp", 34, _snapper_anim_crush_clamp, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "apex_bog_snapper", max_foot_z=0.35, low_crawler=True)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "CrushClamp", "Hit", "Death"])


# ==============================================================================
# DRIVER
# ==============================================================================

BUILDERS = {
    "apex_mire_leviathan": build_apex_mire_leviathan,
    "apex_iron_aurochs": build_apex_iron_aurochs,
    "apex_ochre_terrorbird": build_apex_ochre_terrorbird,
    "apex_frost_megacerops": build_apex_frost_megacerops,
    "apex_bog_snapper": build_apex_bog_snapper,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}

    print("=== Generating 5 Regional Apex V2 GLBs ===")
    total_kb = 0
    for key, fn in BUILDERS.items():
        if only is not None and key not in only:
            continue
        out_path = OUT_DIR / f"{key}.glb"
        tris, kb = fn(out_path)
        total_kb += kb
        print(f"  [OK] {out_path.name}: {tris} tris, {kb} KB")
    print(f"=== Done ({total_kb} KB total) ===")


if __name__ == "__main__":
    main()
