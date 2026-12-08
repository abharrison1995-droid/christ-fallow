"""
Christ Fallow - Regional Fauna V2 Batch 3: Reedwater Shore (20 GLBs)
================================================================================
Rebuilds all 20 Reedwater Shore regional wildlife GLBs under
`assets/models/wildlife/regional/reedwater_shore/` with Prehistoric V2
sculpted silhouettes, matte stylized PBR + glossy glint eyes, 20-ray BVHTree
`COLOR_0` Vertex-AO, invisible `HitZone_*` hulls, and 30 fps expressive
animations (with low-looming attacks for all large grazers & predators).

Run:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_regional_reedwater_shore_v2.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

sys.dont_write_bytecode = True
SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent.parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

import prehistoric_fauna_v2 as fv2  # noqa: E402
import regional_fauna_v2 as rfv2  # noqa: E402

OUT_DIR = PROJECT_ROOT / "assets" / "models" / "wildlife" / "regional" / "reedwater_shore"


# ==============================================================================
# 1, 2, 7, 15. BIPEDAL SHORE DINOSAURS & PROTO-BIRD (Oryctodromeus, Anzu, Baryonyx, Archaeopteryx)
# ==============================================================================

def _build_shore_biped(
    out_path: Path,
    rig_name: str,
    palette: dict,
    sc: float,
    crest_style: str = "none",  # "none" | "anzu" | "baryonyx" | "archaeopteryx"
    sig_clip: tuple[str, int, object] | None = None,
    extra_clips: list[tuple[str, int, object]] | None = None,
) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    is_bary = (crest_style == "baryonyx")
    is_anzu = (crest_style == "anzu")
    is_arch = (crest_style == "archaeopteryx")
    hip_z = (0.90 if is_bary else (0.94 if is_anzu else 0.68)) * sc
    neck_top_z = (1.18 if is_bary else (1.58 if is_anzu else 0.94)) * sc
    neck_top_y = (0.82 if is_bary else (0.64 if is_anzu else 0.60)) * sc
    snout_y = (1.52 if is_bary else (0.94 if is_anzu else 0.90)) * sc

    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.96 * sc,
        neck_pts=[(0.0, 0.44 * sc, hip_z + 0.08 * sc), (0.0, neck_top_y, neck_top_z), (0.0, snout_y, neck_top_z - 0.04 * sc)],
        jaw_pts=((0.0, neck_top_y + 0.04 * sc, neck_top_z - 0.10 * sc), (0.0, snout_y - 0.04 * sc, neck_top_z - 0.12 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z), (0.0, -1.06 * sc, hip_z + 0.04 * sc), (0.0, -1.68 * sc, hip_z + 0.06 * sc), (0.0, -2.26 * sc, hip_z + 0.04 * sc)],
        arm_pts=((0.22 * sc, 0.38 * sc, hip_z), (0.28 * sc, 0.66 * sc, hip_z - 0.30 * sc)),
        leg_pts=[(0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.22 * sc, 0.14 * sc, hip_z * 0.56), (0.22 * sc, -0.10 * sc, hip_z * 0.24), (0.22 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)

    rh = (0.15 if is_bary else 0.11) * sc
    st = [
        (0.0, -0.48 * sc, hip_z, 0.18 * sc, 0.20 * sc), (0.0, -0.14 * sc, hip_z + 0.04 * sc, 0.26 * sc, 0.28 * sc),
        (0.0, 0.22 * sc, hip_z + 0.08 * sc, 0.24 * sc, 0.27 * sc), (0.0, 0.48 * sc, hip_z + 0.10 * sc, 0.17 * sc, 0.19 * sc),
        (0.0, (0.48 * sc + neck_top_y) * 0.5, (hip_z + 0.10 * sc + neck_top_z) * 0.5, 0.12 * sc, 0.14 * sc),
        (0.0, neck_top_y, neck_top_z, rh, rh * 1.10),
        (0.0, (neck_top_y + snout_y) * 0.5, neck_top_z - 0.02 * sc, rh * (0.62 if is_bary else 0.72), rh * (0.68 if is_bary else 0.80)),
        (0.0, snout_y, neck_top_z - 0.04 * sc, rh * (0.44 if is_bary else 0.38), rh * (0.46 if is_bary else 0.44)),
    ]
    ws = [{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.8, "Body": 0.2}, {"Chest": 0.7, "Neck": 0.3}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}]
    fm.sculpt_tube(st, "coat", ws, segs=12, ridge=0.05 * sc, belly_drop=0.05 * sc, mat_top="back", mat_bot="belly", zone_stations=(0, 5))
    fm.sculpt_tube([(0.0, neck_top_y + 0.04 * sc, neck_top_z - 0.10 * sc, rh * 0.60, rh * 0.36), (0.0, snout_y - 0.04 * sc, neck_top_z - 0.12 * sc, rh * 0.34, rh * 0.24)], "belly", [{"Jaw": 1.0}] * 2, segs=7)

    # Tail
    fm.sculpt_tube([
        (0.0, -0.44 * sc, hip_z, 0.17 * sc, 0.19 * sc), (0.0, -1.06 * sc, hip_z + 0.04 * sc, 0.11 * sc, 0.12 * sc),
        (0.0, -1.68 * sc, hip_z + 0.06 * sc, 0.07 * sc, 0.08 * sc), (0.0, -2.26 * sc, hip_z + 0.04 * sc, 0.03 * sc, 0.035 * sc),
    ], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")

    if is_anzu:
        # Tall rounded cassowary-like head crest + tail plume
        fm.sculpt_fur_tuft((0.0, neck_top_y + 0.08 * sc, neck_top_z + 0.06 * sc), (0.0, neck_top_y + 0.02 * sc, neck_top_z + 0.38 * sc), 0.16 * sc, "accent", {"Head": 1.0}, thick=0.045 * sc)
        for ang in (-0.22, 0.0, 0.22):
            fm.sculpt_fur_tuft((ang * 0.2 * sc, -1.62 * sc, hip_z + 0.06 * sc), (ang * 0.9 * sc, -2.38 * sc, hip_z + 0.04 * sc), 0.12 * sc, "accent", {"Tail3": 1.0}, thick=0.028 * sc)
    elif is_bary:
        # Crocodilian nasal crest + long dorsal fish-sail ridge
        fm.sculpt_fur_tuft((0.0, neck_top_y + 0.22 * sc, neck_top_z + 0.08 * sc), (0.0, neck_top_y + 0.06 * sc, neck_top_z + 0.22 * sc), 0.08 * sc, "accent", {"Head": 1.0}, thick=0.035 * sc)
        for dy, b in [(0.30, "Chest"), (-0.08, "Body"), (-0.52, "Tail"), (-1.04, "Tail2")]:
            fm.sculpt_fur_tuft((0.0, dy * sc, hip_z + 0.22 * sc), (0.0, (dy - 0.18) * sc, hip_z + 0.36 * sc), 0.06 * sc, "accent", {b: 1.0}, thick=0.03 * sc)
    elif is_arch:
        # Long Archaeopteryx feathered frond tail!
        for ty, b in [(-0.82, "Tail"), (-1.24, "Tail2"), (-1.68, "Tail2"), (-2.12, "Tail3")]:
            for sx in (-1.0, 1.0):
                fm.sculpt_fur_tuft((sx * 0.04 * sc, ty * sc, hip_z + 0.04 * sc), (sx * 0.28 * sc, (ty - 0.22) * sc, hip_z + 0.04 * sc), 0.12 * sc, "accent", {b: 1.0}, thick=0.02 * sc)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rh * 0.85, neck_top_y + 0.10 * sc, neck_top_z + 0.04 * sc), 0.034 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        if is_bary:
            for ty in (1.02, 1.20, 1.38):
                fm.sculpt_curved_horn([(sx * rh * 0.48, ty * sc, neck_top_z - 0.06 * sc), (sx * rh * 0.48, ty * sc, neck_top_z - 0.15 * sc)], [0.015 * sc, 0.004 * sc], "bone", "Head", segs=4)
            # Signature massive Baryonyx curved fish-hook thumb claw!
            fm.sculpt_curved_horn([(sx * 0.28 * sc, 0.64 * sc, hip_z - 0.28 * sc), (sx * 0.30 * sc, 0.84 * sc, hip_z - 0.44 * sc)], [0.038 * sc, 0.006 * sc], "bone", f"Fore.{side}", segs=5)
        fm.sculpt_tube([(sx * 0.22 * sc, 0.38 * sc, hip_z, 0.06 * sc, 0.065 * sc), (sx * 0.27 * sc, 0.56 * sc, hip_z - 0.18 * sc, 0.042 * sc, 0.046 * sc), (sx * 0.28 * sc, 0.66 * sc, hip_z - 0.30 * sc, 0.028 * sc, 0.03 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 3, segs=6)
        if is_anzu or is_arch:
            span = (0.68 if is_arch else 0.52) * sc
            fm.sculpt_fur_tuft((sx * 0.24 * sc, 0.44 * sc, hip_z - 0.06 * sc), (sx * span, 0.16 * sc, hip_z - 0.14 * sc), (0.24 if is_arch else 0.14) * sc, "accent", {f"Fore.{side}": 1.0}, thick=0.03 * sc)
        fm.sculpt_limb((sx * 0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.22 * sc, 0.14 * sc, hip_z * 0.56), (sx * 0.22 * sc, -0.10 * sc, hip_z * 0.24), (sx * 0.22 * sc, 0.06 * sc, 0.03 * sc), (0.135 * sc, 0.076 * sc, 0.050 * sc, 0.068 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.72 * sc, ground_ao_height=0.28 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.28 * sc, 0.56 * sc, 0.28 * sc)),
        ("HitZone_Head", "Head", (0.0, (neck_top_y + snout_y) * 0.5, neck_top_z), (0.18 * sc, 0.34 * sc, 0.20 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.22 * sc, 0.0, hip_z * 0.5), (0.13 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.22 * sc, 0.0, hip_z * 0.5), (0.13 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.25 * sc, 0.50 * sc, hip_z - 0.14 * sc), (0.10 * sc, 0.16 * sc, 0.18 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.25 * sc, 0.50 * sc, hip_z - 0.14 * sc), (0.10 * sc, 0.16 * sc, 0.18 * sc)),
    ])

    hw = (0.21 if is_bary else (0.42 if is_arch else 0.26)) * sc
    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=hw)
    fv2.add_action(rig, "Idle", 56, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 30, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    expected = ["Idle-loop", "Walk-loop", "Run-loop"]
    if sig_clip:
        fv2.add_action(rig, sig_clip[0], sig_clip[1], sig_clip[2], loop=False)
        expected.append(sig_clip[0])
    if extra_clips:
        for ec in extra_clips:
            fv2.add_action(rig, ec[0], ec[1], ec[2], loop=False)
            expected.append(ec[0])
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    expected.extend(["Hit", "Death"])
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.62)
    return fv2.export_fauna_glb(out_path, rig, expected, expected_hitzones=6)


def build_oryctodromeus(out_path: Path) -> tuple[int, int]:
    return _build_shore_biped(out_path, "Oryctodromeus", {
        "coat": (0.58, 0.52, 0.34), "back": (0.28, 0.34, 0.32), "belly": (0.82, 0.78, 0.62),
        "accent": (0.42, 0.50, 0.44), "dark": (0.14, 0.14, 0.12), "bone": (0.84, 0.78, 0.62), "eye": (0.90, 0.64, 0.12),
    }, sc=0.84)


def build_anzu(out_path: Path) -> tuple[int, int]:
    def sample_beak_strike(t: float):
        if t < 0.36:
            u = rfv2.sm(t / 0.36)
            coil, strike = u, 0.0
        elif t < 0.64:
            u = rfv2.sm((t - 0.36) / 0.28)
            coil, strike = 1.0 - u, u
        else:
            u = rfv2.sm((t - 0.64) / 0.36)
            coil, strike = 0.0, 1.0 - u
        return {
            "Body": (0.18 * coil - 0.30 * strike, 0.0, 0.0), "Neck": (0.36 * coil - 0.56 * strike, 0.0, 0.0),
            "Head": (0.18 * coil - 0.40 * strike, 0.0, 0.0), "Jaw": (-0.42 * max(coil, strike), 0.0, 0.0),
            "Fore.L": (0.24 * coil, -0.52 * strike, 0.0), "Fore.R": (0.24 * coil, 0.52 * strike, 0.0),
        }, (0.0, -0.14 * coil + 0.34 * strike, -0.10 * strike)

    def sample_display(t: float):
        a = math.sin(t * math.pi)
        return {"Body": (0.16 * a, 0.0, 0.0), "Fore.L": (0.0, -0.70 * a, 0.24 * a), "Fore.R": (0.0, 0.70 * a, -0.24 * a), "Tail": (-0.28 * a, 0.0, 0.18 * math.sin(t * math.tau))}, (0.0, 0.0, 0.0)

    return _build_shore_biped(out_path, "Anzu", {
        "coat": (0.44, 0.34, 0.28), "back": (0.22, 0.18, 0.18), "belly": (0.76, 0.68, 0.56),
        "accent": (0.82, 0.30, 0.16), "dark": (0.12, 0.11, 0.11), "bone": (0.86, 0.72, 0.38), "eye": (0.96, 0.74, 0.10),
    }, sc=1.14, crest_style="anzu", sig_clip=("BeakStrike", 24, sample_beak_strike), extra_clips=[("Display", 30, sample_display)])


def build_baryonyx(out_path: Path) -> tuple[int, int]:
    def sample_fish_strike(t: float):
        # Looms long crocodilian snout & giant thumb-claws LOW toward human height!
        if t < 0.38:
            u = rfv2.sm(t / 0.38)
            coil, strike = u, 0.0
        elif t < 0.66:
            u = rfv2.sm((t - 0.38) / 0.28)
            coil, strike = 1.0 - 0.4 * u, u
        else:
            u = rfv2.sm((t - 0.66) / 0.34)
            coil, strike = 0.6 * (1.0 - u), 1.0 - u
        return {
            "Body": (-0.16 * coil - 0.30 * strike, 0.0, 0.14 * coil - 0.22 * strike),
            "Chest": (-0.12 * coil - 0.24 * strike, 0.0, 0.12 * coil - 0.22 * strike),
            "Neck": (-0.22 * coil - 0.36 * strike, 0.0, 0.0),
            "Head": (0.18 * coil - 0.28 * strike, 0.0, 0.0),
            "Jaw": (-0.54 * coil + 0.06 * strike, 0.0, 0.0),
            "Fore.R": (0.45 * coil + 0.52 * strike, 0.0, -0.24 * coil + 0.58 * strike),
            "Fore.L": (-0.20 * coil, 0.0, 0.12 * coil),
        }, (0.0, -0.16 * coil + 0.42 * strike, -0.18 * strike)

    return _build_shore_biped(out_path, "Baryonyx", {
        "coat": (0.28, 0.40, 0.36), "back": (0.14, 0.22, 0.22), "belly": (0.68, 0.66, 0.52),
        "accent": (0.76, 0.44, 0.18), "dark": (0.10, 0.12, 0.12), "bone": (0.90, 0.86, 0.74), "eye": (0.94, 0.68, 0.10),
    }, sc=1.48, crest_style="baryonyx", sig_clip=("FishStrike", 26, sample_fish_strike))


def build_archaeopteryx(out_path: Path) -> tuple[int, int]:
    def sample_glide(t: float):
        a = math.sin(t * math.pi)
        return {"Body": (-0.14 * a, 0.0, 0.0), "Fore.L": (0.0, -0.58 * a, 0.28 * a), "Fore.R": (0.0, 0.58 * a, -0.28 * a)}, (0.0, 0.14 * a, 0.24 * a)

    return _build_shore_biped(out_path, "Archaeopteryx", {
        "coat": (0.34, 0.26, 0.20), "back": (0.18, 0.14, 0.12), "belly": (0.76, 0.70, 0.58),
        "accent": (0.78, 0.68, 0.48), "dark": (0.10, 0.09, 0.09), "bone": (0.84, 0.78, 0.62), "eye": (0.94, 0.72, 0.10),
    }, sc=0.64, crest_style="archaeopteryx", sig_clip=("Glide", 24, sample_glide))


# ==============================================================================
# 3, 4, 5, 6, 8, 9, 10. QUADRUPEDS & SEMI-AQUATICS (Parasaurolophus, Scelidosaurus, Giant Beaver, Stupendemys, Champsosaurus, River Otter, Painted Turtle)
# ==============================================================================

def _make_swim_anim():
    def sample_swim(t: float):
        ph = math.tau * t
        s = math.sin(ph)
        return {
            "Body": (0.0, 0.04 * s, 0.16 * s), "Chest": (0.0, -0.03 * s, -0.14 * s),
            "Tail": (0.0, 0.0, 0.34 * math.sin(ph - 0.7)), "Tail2": (0.0, 0.0, 0.46 * math.sin(ph - 1.4)),
            "Tail3": (0.0, 0.0, 0.52 * math.sin(ph - 2.1)),
            "Fore.L": (0.36 * s, 0.0, 0.14), "Fore.R": (-0.36 * s, 0.0, -0.14),
            "Hind.L": (-0.40 * s, 0.0, 0.14), "Hind.R": (0.40 * s, 0.0, -0.14),
        }, (0.0, 0.04 * math.cos(ph), 0.02 * math.sin(2.0 * ph))
    return sample_swim


def build_parasaurolophus_reedbank(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.36, 0.48, 0.38), "back": (0.18, 0.28, 0.24), "belly": (0.74, 0.70, 0.50),
        "accent": (0.82, 0.46, 0.18), "dark": (0.12, 0.14, 0.13), "bone": (0.78, 0.72, 0.54),
        "nose": (0.24, 0.32, 0.26), "inner_ear": (0.28, 0.36, 0.30), "brow": (0.20, 0.28, 0.24), "eye": (0.92, 0.66, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic long backward-sweeping Parasaurolophus tubular resonance crest!
        fm.sculpt_curved_horn([(0.0, 1.48, 1.62), (0.0, 1.14, 1.88), (0.0, 0.74, 2.08), (0.0, 0.46, 2.14)], [0.095, 0.075, 0.052, 0.024], "accent", "Head", segs=7, smooth=True)
        fm.sculpt_tube([(0.0, 1.56, 1.46, 0.13, 0.09), (0.0, 1.82, 1.38, 0.15, 0.07)], "bone", [{"Head": 1.0}] * 2, segs=8, smooth=False)

    def sample_attack(t: float):
        # Low-looming front head-ram toward human height!
        if t < 0.40:
            u = rfv2.sm(t / 0.40)
            loom, ram = u, 0.0
        elif t < 0.68:
            u = rfv2.sm((t - 0.40) / 0.28)
            loom, ram = 1.0 - 0.4 * u, u
        else:
            u = rfv2.sm((t - 0.68) / 0.32)
            loom, ram = 0.6 * (1.0 - u), 1.0 - u
        return {"Body": (-0.12 * loom, 0.0, 0.0), "Chest": (-0.18 * loom, 0.0, 0.0), "Neck": (-0.42 * loom + 0.16 * ram, 0.0, 0.0), "Head": (-0.28 * loom + 0.18 * ram, 0.0, 0.0)}, (0.0, -0.14 * loom + 0.36 * ram, -0.18 * loom)

    def sample_call(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (0.28 * a, 0.0, 0.0), "Head": (0.24 * a, 0.0, 0.0), "Jaw": (-0.34 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "ParasaurolophusReedbank", palette,
        hip_z=1.18, chest_z=1.12,
        neck_base=(0.0, 0.72, 1.16), head_base=(0.0, 1.24, 1.52), muzzle=(0.0, 1.80, 1.38),
        jaw_head=(0.0, 1.28, 1.38), jaw_tail=(0.0, 1.72, 1.30),
        ear_base=(0.14, 1.22, 1.54), ear_tip=(0.18, 1.18, 1.58),
        tail_pts=[(0.0, -0.92, 1.18), (0.0, -1.62, 1.08), (0.0, -2.32, 0.96), (0.0, -2.92, 0.86)],
        fore_pts=[(0.30, 0.66, 0.98), (0.32, 0.62, 0.54), (0.32, 0.66, 0.22), (0.32, 0.70, 0.0)],
        hind_pts=[(0.34, -0.58, 1.14), (0.36, -0.36, 0.64), (0.36, -0.66, 0.26), (0.36, -0.52, 0.0)],
        body_stations=[(0.0, -0.96, 1.18, 0.28, 0.34), (0.0, -0.56, 1.24, 0.44, 0.50), (0.0, -0.06, 1.22, 0.46, 0.52), (0.0, 0.42, 1.16, 0.38, 0.44), (0.0, 0.78, 1.20, 0.26, 0.30), (0.0, 1.06, 1.40, 0.19, 0.22), (0.0, 1.32, 1.54, 0.17, 0.19), (0.0, 1.58, 1.46, 0.13, 0.12)],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.55, "Chest": 0.45}, {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.6, "Neck": 0.4}, {"Neck": 0.8, "Head": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.14, 0.095, 0.072, 0.088), hind_radii=(0.24, 0.145, 0.095, 0.12),
        foot_style="hoof", ear_width=0.04, eye_pos=(0.15, 1.42, 1.54), eye_radius=0.042,
        tail_radii=[0.26, 0.18, 0.11, 0.05], tail_mat="coat",
        detail_fn=details, gait_opts={"walk_amp": 0.36, "run_amp": 0.60, "heavy": True, "gallop": False},
        sig_clip=("Attack", 28, sample_attack), extra_clips=[("Call", 32, sample_call)],
        death_opts={"body_z": 1.10, "half_width": 0.48, "leg_len": 1.10}, max_foot_z=0.54,
    )


def build_scelidosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.42, 0.46, 0.30), "back": (0.24, 0.28, 0.18), "belly": (0.72, 0.68, 0.50),
        "accent": (0.68, 0.58, 0.36), "dark": (0.14, 0.14, 0.12), "bone": (0.82, 0.76, 0.60),
        "nose": (0.28, 0.32, 0.20), "inner_ear": (0.34, 0.36, 0.24), "brow": (0.22, 0.26, 0.16), "eye": (0.88, 0.60, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        for cy, cz, b in [(0.54, 0.94, "Chest"), (0.16, 1.02, "Chest"), (-0.24, 1.02, "Body"), (-0.64, 0.96, "Body"), (-1.10, 0.84, "Tail"), (-1.54, 0.72, "Tail2")]:
            for sx in (-1.0, 1.0):
                fm.sculpt_fur_tuft((sx * 0.20, cy, cz - 0.04), (sx * 0.28, cy - 0.08, cz + 0.14), 0.075, "accent", {b: 1.0}, thick=0.045)

    return rfv2.build_quadruped_fauna(
        out_path, "Scelidosaurus", palette,
        hip_z=0.72, chest_z=0.68,
        neck_base=(0.0, 0.62, 0.72), head_base=(0.0, 1.04, 0.78), muzzle=(0.0, 1.38, 0.72),
        jaw_head=(0.0, 1.06, 0.70), jaw_tail=(0.0, 1.32, 0.66),
        ear_base=(0.11, 1.02, 0.82), ear_tip=(0.15, 0.98, 0.84),
        tail_pts=[(0.0, -0.82, 0.72), (0.0, -1.38, 0.62), (0.0, -1.94, 0.50), (0.0, -2.42, 0.40)],
        fore_pts=[(0.30, 0.52, 0.60), (0.32, 0.50, 0.32), (0.32, 0.54, 0.14), (0.32, 0.58, 0.0)],
        hind_pts=[(0.32, -0.54, 0.70), (0.34, -0.40, 0.38), (0.34, -0.56, 0.16), (0.34, -0.48, 0.0)],
        body_stations=[(0.0, -0.84, 0.72, 0.26, 0.28), (0.0, -0.42, 0.78, 0.38, 0.38), (0.0, 0.12, 0.76, 0.38, 0.38), (0.0, 0.56, 0.72, 0.28, 0.28), (0.0, 0.88, 0.76, 0.16, 0.17), (0.0, 1.12, 0.78, 0.12, 0.12), (0.0, 1.38, 0.72, 0.075, 0.07)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 0.8, "Head": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.14, 0.10, 0.075, 0.09), hind_radii=(0.17, 0.115, 0.08, 0.095),
        foot_style="paw", ear_width=0.03, eye_pos=(0.105, 1.18, 0.80), eye_radius=0.032,
        tail_radii=[0.20, 0.14, 0.09, 0.04], tail_mat="coat",
        detail_fn=details, gait_opts={"walk_amp": 0.34, "run_amp": 0.54, "heavy": True, "gallop": False},
        sig_clip=("Attack", 24, rfv2.make_charge_anim(0.85)), extra_clips=[("Swim", 32, _make_swim_anim())],
        death_opts={"body_z": 0.68, "half_width": 0.40, "leg_len": 0.68}, max_foot_z=0.46,
    )


def build_giant_beaver(out_path: Path) -> tuple[int, int]:
    sc = 1.02
    palette = {
        "coat": (0.34, 0.22, 0.13), "back": (0.20, 0.12, 0.07), "belly": (0.48, 0.34, 0.22),
        "accent": (0.86, 0.46, 0.14), "dark": (0.12, 0.10, 0.09), "bone": (0.88, 0.52, 0.16),
        "nose": (0.09, 0.07, 0.07), "inner_ear": (0.38, 0.24, 0.18), "brow": (0.18, 0.11, 0.07), "eye": (0.10, 0.08, 0.06),
    }

    def details(fm: fv2.FaunaMesh):
        # Broad flat paddle beaver tail + prominent curved orange-ivory chisel incisors!
        fm.sculpt_tube([(0.0, -0.78 * sc, 0.42 * sc, 0.16 * sc, 0.05 * sc), (0.0, -1.24 * sc, 0.22 * sc, 0.22 * sc, 0.04 * sc), (0.0, -1.56 * sc, 0.08 * sc, 0.14 * sc, 0.03 * sc)], "dark", [{"Tail": 1.0}, {"Tail": 0.4, "Tail2": 0.6}, {"Tail2": 1.0}], segs=8)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.04 * sc, 0.96 * sc, 0.50 * sc), (sx * 0.04 * sc, 1.00 * sc, 0.34 * sc)], [0.026 * sc, 0.012 * sc], "bone", "Head", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "GiantBeaver", palette,
        hip_z=0.46 * sc, chest_z=0.50 * sc,
        neck_base=(0.0, 0.44 * sc, 0.54 * sc), head_base=(0.0, 0.68 * sc, 0.62 * sc), muzzle=(0.0, 0.98 * sc, 0.56 * sc),
        jaw_head=(0.0, 0.70 * sc, 0.50 * sc), jaw_tail=(0.0, 0.92 * sc, 0.48 * sc),
        ear_base=(0.13 * sc, 0.66 * sc, 0.72 * sc), ear_tip=(0.19 * sc, 0.62 * sc, 0.78 * sc),
        tail_pts=[(0.0, -0.74 * sc, 0.44 * sc), (0.0, -1.20 * sc, 0.24 * sc), (0.0, -1.52 * sc, 0.10 * sc)],
        fore_pts=[(0.22 * sc, 0.38 * sc, 0.42 * sc), (0.24 * sc, 0.36 * sc, 0.20 * sc), (0.24 * sc, 0.40 * sc, 0.08 * sc), (0.24 * sc, 0.46 * sc, 0.0)],
        hind_pts=[(0.24 * sc, -0.44 * sc, 0.44 * sc), (0.26 * sc, -0.32 * sc, 0.22 * sc), (0.26 * sc, -0.46 * sc, 0.09 * sc), (0.26 * sc, -0.36 * sc, 0.0)],
        body_stations=[(0.0, -0.76 * sc, 0.46 * sc, 0.26 * sc, 0.26 * sc), (0.0, -0.34 * sc, 0.54 * sc, 0.38 * sc, 0.38 * sc), (0.0, 0.16 * sc, 0.54 * sc, 0.34 * sc, 0.34 * sc), (0.0, 0.52 * sc, 0.58 * sc, 0.24 * sc, 0.24 * sc), (0.0, 0.76 * sc, 0.62 * sc, 0.19 * sc, 0.18 * sc), (0.0, 1.00 * sc, 0.56 * sc, 0.11 * sc, 0.10 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.75, "Body": 0.25}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.11 * sc, 0.08 * sc, 0.06 * sc, 0.08 * sc), hind_radii=(0.14 * sc, 0.09 * sc, 0.065 * sc, 0.09 * sc),
        foot_style="paw", ear_width=0.055 * sc, eye_pos=(0.14 * sc, 0.82 * sc, 0.66 * sc), eye_radius=0.032 * sc,
        tail_radii=[0.08 * sc, 0.06 * sc, 0.04 * sc], tail_mat="dark",
        nose_stations=[(0.0, 0.96 * sc, 0.57 * sc, 0.06 * sc, 0.05 * sc), (0.0, 1.04 * sc, 0.55 * sc, 0.045 * sc, 0.04 * sc)],
        detail_fn=details, sig_clip=("Bite", 20, rfv2.make_bite_anim(0.85)), extra_clips=[("Swim", 32, _make_swim_anim())],
        death_opts={"body_z": 0.34 * sc, "half_width": 0.34 * sc, "leg_len": 0.42 * sc, "low_crawler": True}, max_foot_z=0.36,
    )


def _build_turtle(out_path: Path, rig_name: str, palette: dict, sc: float, shoulder_horns: bool = False, has_attack: bool = False) -> tuple[int, int]:
    def details(fm: fv2.FaunaMesh):
        sh = [
            (0.0, -0.84 * sc, 0.38 * sc, 0.40 * sc, 0.16 * sc), (0.0, -0.44 * sc, 0.48 * sc, 0.72 * sc, 0.28 * sc),
            (0.0, 0.04 * sc, 0.52 * sc, 0.78 * sc, 0.32 * sc), (0.0, 0.48 * sc, 0.46 * sc, 0.66 * sc, 0.26 * sc),
            (0.0, 0.76 * sc, 0.38 * sc, 0.38 * sc, 0.14 * sc),
        ]
        fm.sculpt_tube(sh, "back", [{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.55, "Chest": 0.45}, {"Chest": 0.85, "Body": 0.15}, {"Chest": 1.0}], segs=14, flat_bottom_z=0.14 * sc, mat_top="back", mat_bot="belly")
        # Painted / armored rim trim
        for sx in (-1.0, 1.0):
            fm.sculpt_tube([(sx * 0.58 * sc, -0.52 * sc, 0.32 * sc, 0.08 * sc, 0.05 * sc), (sx * 0.78 * sc, 0.02 * sc, 0.32 * sc, 0.09 * sc, 0.05 * sc), (sx * 0.56 * sc, 0.54 * sc, 0.32 * sc, 0.08 * sc, 0.05 * sc)], "accent", [{"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 1.0}], segs=6)
            if shoulder_horns:
                # Iconic Stupendemys forward-pointing carapace shoulder horns!
                fm.sculpt_curved_horn([(sx * 0.48 * sc, 0.62 * sc, 0.38 * sc), (sx * 0.52 * sc, 1.06 * sc, 0.36 * sc)], [0.09 * sc, 0.018 * sc], "bone", "Chest", segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, rig_name, palette,
        hip_z=0.36 * sc, chest_z=0.38 * sc,
        neck_base=(0.0, 0.64 * sc, 0.38 * sc), head_base=(0.0, 0.96 * sc, 0.42 * sc), muzzle=(0.0, 1.24 * sc, 0.38 * sc),
        jaw_head=(0.0, 0.98 * sc, 0.34 * sc), jaw_tail=(0.0, 1.20 * sc, 0.32 * sc),
        ear_base=(0.12 * sc, 0.96 * sc, 0.44 * sc), ear_tip=(0.16 * sc, 0.92 * sc, 0.46 * sc),
        tail_pts=[(0.0, -0.78 * sc, 0.32 * sc), (0.0, -1.08 * sc, 0.22 * sc)],
        fore_pts=[(0.52 * sc, 0.48 * sc, 0.32 * sc), (0.68 * sc, 0.46 * sc, 0.16 * sc), (0.72 * sc, 0.56 * sc, 0.07 * sc), (0.74 * sc, 0.64 * sc, 0.0)],
        hind_pts=[(0.50 * sc, -0.52 * sc, 0.32 * sc), (0.64 * sc, -0.46 * sc, 0.16 * sc), (0.68 * sc, -0.60 * sc, 0.07 * sc), (0.70 * sc, -0.52 * sc, 0.0)],
        body_stations=[(0.0, -0.56 * sc, 0.36 * sc, 0.30 * sc, 0.20 * sc), (0.0, 0.06 * sc, 0.38 * sc, 0.36 * sc, 0.22 * sc), (0.0, 0.66 * sc, 0.38 * sc, 0.18 * sc, 0.15 * sc), (0.0, 0.98 * sc, 0.42 * sc, 0.16 * sc, 0.13 * sc), (0.0, 1.26 * sc, 0.38 * sc, 0.095 * sc, 0.08 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Neck": 0.8, "Chest": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.14 * sc, 0.11 * sc, 0.09 * sc, 0.11 * sc), hind_radii=(0.15 * sc, 0.11 * sc, 0.09 * sc, 0.11 * sc),
        foot_style="paw", ear_width=0.03 * sc, eye_pos=(0.12 * sc, 1.08 * sc, 0.44 * sc), eye_radius=0.032 * sc,
        tail_radii=[0.08 * sc, 0.04 * sc], tail_mat="coat",
        detail_fn=details, gait_opts={"walk_amp": 0.28, "run_amp": 0.44, "heavy": True, "gallop": False, "crawler": True},
        sig_clip=("Attack", 24, rfv2.make_bite_anim(0.85 * sc)) if has_attack else None,
        extra_clips=[("Swim", 32, _make_swim_anim())],
        death_opts={"body_z": 0.28 * sc, "half_width": 0.72 * sc, "leg_len": 0.32 * sc, "low_crawler": True}, max_foot_z=0.35,
    )


def build_stupendemys(out_path: Path) -> tuple[int, int]:
    return _build_turtle(out_path, "Stupendemys", {
        "coat": (0.34, 0.38, 0.28), "back": (0.20, 0.24, 0.18), "belly": (0.64, 0.60, 0.44),
        "accent": (0.46, 0.48, 0.32), "dark": (0.12, 0.13, 0.10), "bone": (0.78, 0.74, 0.58), "eye": (0.86, 0.70, 0.18),
    }, sc=1.22, shoulder_horns=True, has_attack=True)


def build_painted_turtle(out_path: Path) -> tuple[int, int]:
    return _build_turtle(out_path, "PaintedTurtle", {
        "coat": (0.16, 0.20, 0.14), "back": (0.10, 0.13, 0.10), "belly": (0.88, 0.68, 0.18),
        "accent": (0.84, 0.20, 0.14), "dark": (0.07, 0.08, 0.07), "bone": (0.90, 0.78, 0.28), "eye": (0.92, 0.80, 0.16),
    }, sc=0.42, shoulder_horns=False, has_attack=False)


def build_champsosaurus(out_path: Path) -> tuple[int, int]:
    sc = 0.74
    palette = {
        "coat": (0.30, 0.38, 0.28), "back": (0.16, 0.22, 0.16), "belly": (0.66, 0.64, 0.48),
        "accent": (0.44, 0.52, 0.36), "dark": (0.09, 0.11, 0.09), "bone": (0.88, 0.84, 0.74),
        "nose": (0.14, 0.18, 0.14), "inner_ear": (0.24, 0.28, 0.22), "brow": (0.14, 0.18, 0.14), "eye": (0.92, 0.68, 0.12),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Champsosaurus", palette,
        hip_z=0.34 * sc, chest_z=0.36 * sc,
        neck_base=(0.0, 0.66 * sc, 0.38 * sc), head_base=(0.0, 1.02 * sc, 0.40 * sc), muzzle=(0.0, 1.88 * sc, 0.36 * sc),
        jaw_head=(0.0, 1.04 * sc, 0.32 * sc), jaw_tail=(0.0, 1.84 * sc, 0.30 * sc),
        ear_base=(0.14 * sc, 1.02 * sc, 0.44 * sc), ear_tip=(0.18 * sc, 0.98 * sc, 0.46 * sc),
        tail_pts=[(0.0, -0.72 * sc, 0.34 * sc), (0.0, -1.28 * sc, 0.26 * sc), (0.0, -1.86 * sc, 0.18 * sc), (0.0, -2.38 * sc, 0.12 * sc)],
        fore_pts=[(0.34 * sc, 0.54 * sc, 0.32 * sc), (0.48 * sc, 0.48 * sc, 0.16 * sc), (0.50 * sc, 0.58 * sc, 0.06 * sc), (0.52 * sc, 0.68 * sc, 0.0)],
        hind_pts=[(0.34 * sc, -0.54 * sc, 0.32 * sc), (0.48 * sc, -0.44 * sc, 0.16 * sc), (0.50 * sc, -0.60 * sc, 0.06 * sc), (0.52 * sc, -0.50 * sc, 0.0)],
        body_stations=[(0.0, -0.76 * sc, 0.34 * sc, 0.24 * sc, 0.18 * sc), (0.0, -0.20 * sc, 0.38 * sc, 0.36 * sc, 0.24 * sc), (0.0, 0.42 * sc, 0.38 * sc, 0.34 * sc, 0.22 * sc), (0.0, 0.84 * sc, 0.40 * sc, 0.22 * sc, 0.17 * sc), (0.0, 1.12 * sc, 0.42 * sc, 0.24 * sc, 0.15 * sc), (0.0, 1.48 * sc, 0.38 * sc, 0.095 * sc, 0.075 * sc), (0.0, 1.90 * sc, 0.36 * sc, 0.06 * sc, 0.05 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.8, "Chest": 0.2}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.12 * sc, 0.09 * sc, 0.07 * sc, 0.09 * sc), hind_radii=(0.14 * sc, 0.10 * sc, 0.075 * sc, 0.095 * sc),
        foot_style="paw", ear_width=0.03 * sc, eye_pos=(0.14 * sc, 1.16 * sc, 0.48 * sc), eye_radius=0.036 * sc,
        tail_radii=[0.20 * sc, 0.14 * sc, 0.09 * sc, 0.04 * sc], tail_mat="coat",
        gait_opts={"walk_amp": 0.34, "run_amp": 0.56, "heavy": False, "gallop": False, "crawler": True},
        sig_clip=("Bite", 22, rfv2.make_bite_anim(0.85)), extra_clips=[("Swim", 32, _make_swim_anim())],
        death_opts={"body_z": 0.28 * sc, "half_width": 0.36 * sc, "leg_len": 0.32 * sc, "low_crawler": True}, max_foot_z=0.35,
    )


def build_north_american_river_otter(out_path: Path) -> tuple[int, int]:
    sc = 0.66
    palette = {
        "coat": (0.28, 0.18, 0.12), "back": (0.16, 0.10, 0.07), "belly": (0.76, 0.70, 0.60),
        "accent": (0.82, 0.76, 0.66), "dark": (0.09, 0.07, 0.06), "bone": (0.88, 0.84, 0.74),
        "nose": (0.07, 0.06, 0.06), "inner_ear": (0.36, 0.24, 0.20), "brow": (0.16, 0.10, 0.07), "eye": (0.07, 0.06, 0.05),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "RiverOtter", palette,
        hip_z=0.32 * sc, chest_z=0.34 * sc,
        neck_base=(0.0, 0.46 * sc, 0.36 * sc), head_base=(0.0, 0.72 * sc, 0.42 * sc), muzzle=(0.0, 0.98 * sc, 0.38 * sc),
        jaw_head=(0.0, 0.74 * sc, 0.34 * sc), jaw_tail=(0.0, 0.94 * sc, 0.32 * sc),
        ear_base=(0.11 * sc, 0.70 * sc, 0.48 * sc), ear_tip=(0.16 * sc, 0.68 * sc, 0.52 * sc),
        tail_pts=[(0.0, -0.68 * sc, 0.32 * sc), (0.0, -1.16 * sc, 0.22 * sc), (0.0, -1.60 * sc, 0.12 * sc)],
        fore_pts=[(0.15 * sc, 0.40 * sc, 0.30 * sc), (0.16 * sc, 0.38 * sc, 0.16 * sc), (0.16 * sc, 0.42 * sc, 0.06 * sc), (0.16 * sc, 0.46 * sc, 0.0)],
        hind_pts=[(0.16 * sc, -0.46 * sc, 0.32 * sc), (0.17 * sc, -0.34 * sc, 0.16 * sc), (0.17 * sc, -0.48 * sc, 0.06 * sc), (0.17 * sc, -0.40 * sc, 0.0)],
        body_stations=[(0.0, -0.70 * sc, 0.32 * sc, 0.16 * sc, 0.15 * sc), (0.0, -0.22 * sc, 0.36 * sc, 0.20 * sc, 0.19 * sc), (0.0, 0.26 * sc, 0.36 * sc, 0.19 * sc, 0.18 * sc), (0.0, 0.58 * sc, 0.40 * sc, 0.16 * sc, 0.15 * sc), (0.0, 0.78 * sc, 0.42 * sc, 0.14 * sc, 0.12 * sc), (0.0, 0.98 * sc, 0.38 * sc, 0.08 * sc, 0.07 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.7, "Chest": 0.3}, {"Chest": 0.8, "Body": 0.2}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.072 * sc, 0.055 * sc, 0.045 * sc, 0.06 * sc), hind_radii=(0.082 * sc, 0.058 * sc, 0.045 * sc, 0.062 * sc),
        foot_style="paw", ear_width=0.045 * sc, eye_pos=(0.105 * sc, 0.84 * sc, 0.45 * sc), eye_radius=0.026 * sc,
        tail_radii=[0.11 * sc, 0.07 * sc, 0.03 * sc], tail_mat="back",
        nose_stations=[(0.0, 0.96 * sc, 0.39 * sc, 0.042 * sc, 0.036 * sc), (0.0, 1.02 * sc, 0.38 * sc, 0.03 * sc, 0.028 * sc)],
        extra_clips=[("Swim", 32, _make_swim_anim())],
        death_opts={"body_z": 0.28 * sc, "half_width": 0.20 * sc, "leg_len": 0.30 * sc, "low_crawler": True}, max_foot_z=0.35,
    )


# ==============================================================================
# 11-14, 16-17. SHORE BIRDS & PTEROSAURS (Kingfisher, Loon, Grebe, Osprey, Pterodaustro, Rhamphorhynchus)
# ==============================================================================

def _build_shore_bird_or_ptero(
    out_path: Path,
    rig_name: str,
    palette: dict,
    scale: float,
    bill_len: float = 0.20,
    upturned_bill: bool = False,
    hooked_bill: bool = False,
    ear_tufts: bool = False,
    ptero_tail: bool = False,
    extra_clip: tuple[str, int, object] | None = None,
) -> tuple[int, int]:
    fv2.reset_scene()
    s = scale
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=s, upright=False)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)

    fm.sculpt_tube([(0.0, -0.20 * s, 0.22 * s, 0.11 * s, 0.10 * s), (0.0, -0.02 * s, 0.25 * s, 0.16 * s, 0.14 * s), (0.0, 0.16 * s, 0.30 * s, 0.14 * s, 0.13 * s), (0.0, 0.24 * s, 0.42 * s, 0.075 * s, 0.075 * s), (0.0, 0.28 * s, 0.50 * s, 0.08 * s, 0.08 * s)], "coat", [{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 0.6, "Head": 0.4}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")

    # Tailored beak
    if upturned_bill:
        # Iconic Pterodaustro upturned flamingo-bristle filter beak!
        fm.sculpt_curved_horn([(0.0, 0.34 * s, 0.50 * s), (0.0, 0.54 * s, 0.48 * s), (0.0, 0.74 * s, 0.56 * s)], [0.032 * s, 0.024 * s, 0.008 * s], "bone", "Head", segs=5)
    elif hooked_bill:
        fm.sculpt_curved_horn([(0.0, 0.34 * s, 0.50 * s), (0.0, 0.44 * s, 0.48 * s), (0.0, 0.46 * s, 0.42 * s)], [0.034 * s, 0.020 * s, 0.005 * s], "bone", "Head", segs=5)
    else:
        fm.sculpt_curved_horn([(0.0, 0.34 * s, 0.50 * s), (0.0, (0.34 + bill_len) * s, 0.49 * s)], [0.028 * s, 0.005 * s], "bone", "Head", segs=5)

    if ear_tufts:
        for sx in (-1.0, 1.0):
            fm.sculpt_fur_tuft((sx * 0.06 * s, 0.26 * s, 0.56 * s), (sx * 0.12 * s, 0.18 * s, 0.66 * s), 0.04 * s, "dark", {"Head": 1.0}, thick=0.02 * s)
            fm.sculpt_fur_tuft((sx * 0.08 * s, 0.26 * s, 0.48 * s), (sx * 0.15 * s, 0.20 * s, 0.46 * s), 0.05 * s, "accent", {"Head": 1.0}, thick=0.025 * s)

    if ptero_tail:
        # Long Rhamphorhynchus rod tail + diamond tail vane!
        fm.sculpt_tube([(0.0, -0.18 * s, 0.22 * s, 0.04 * s, 0.03 * s), (0.0, -0.74 * s, 0.24 * s, 0.015 * s, 0.015 * s)], "back", [{"Tail": 1.0}] * 2, segs=5)
        fm.sculpt_fur_tuft((0.0, -0.66 * s, 0.24 * s), (0.0, -0.92 * s, 0.24 * s), 0.12 * s, "accent", {"Tail": 1.0}, thick=0.015 * s)
    else:
        fm.sculpt_tube([(0.0, -0.18 * s, 0.22 * s, 0.08 * s, 0.04 * s), (0.0, -0.36 * s, 0.24 * s, 0.06 * s, 0.02 * s)], "back", [{"Tail": 1.0}] * 2, segs=6)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * 0.068 * s, 0.30 * s, 0.52 * s), 0.024 * s, sx, "eye", "glint", "brow", "Head", brow=False)
        w_span = (0.22 if (upturned_bill or ptero_tail) else 0.18) * s
        fm.sculpt_tube([(sx * 0.13 * s, 0.06 * s, 0.28 * s, 0.048 * s, 0.09 * s), (sx * w_span, -0.06 * s, 0.30 * s, 0.04 * s, 0.10 * s), (sx * 0.14 * s, -0.26 * s, 0.24 * s, 0.025 * s, 0.05 * s)], "back", [{f"Wing.{side}": 1.0}] * 3, segs=7)
        fm.sculpt_tube([(sx * 0.065 * s, 0.0, 0.18 * s, 0.030 * s, 0.030 * s), (sx * 0.065 * s, -0.02 * s, 0.08 * s, 0.018 * s, 0.018 * s), (sx * 0.065 * s, 0.02 * s, 0.01 * s, 0.028 * s, 0.014 * s)], "bone", [{f"Hind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}], segs=6, flat_bottom_z=0.0)

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.38 * s, ground_ao_height=0.16 * s)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.26 * s), (0.18 * s, 0.24 * s, 0.18 * s)),
        ("HitZone_Head", "Head", (0.0, 0.30 * s, 0.50 * s), (0.12 * s, 0.16 * s, 0.12 * s)),
        ("HitZone_Legs_HL", "Hind.L", (0.07 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_HR", "Hind.R", (-0.07 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_FL", "Wing.L", (0.16 * s, 0.0, 0.26 * s), (0.07 * s, 0.16 * s, 0.12 * s)),
        ("HitZone_Legs_FR", "Wing.R", (-0.16 * s, 0.0, 0.26 * s), (0.07 * s, 0.16 * s, 0.12 * s)),
    ])
    s_idle, s_walk, s_takeoff, s_hit, s_death = rfv2.make_bird_anims(scale=s)
    fv2.add_action(rig, "Idle", 52, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 26, s_walk, loop=True)
    fv2.add_action(rig, "Takeoff", 26, s_takeoff, loop=False)
    expected = ["Idle-loop", "Walk-loop", "Takeoff"]
    if extra_clip:
        fv2.add_action(rig, extra_clip[0], extra_clip[1], extra_clip[2], loop=False)
        expected.append(extra_clip[0])
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 28, s_death, loop=False)
    expected.extend(["Hit", "Death"])
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.38)
    return fv2.export_fauna_glb(out_path, rig, expected, expected_hitzones=6)


def _sample_dive(t: float):
    a = math.sin(t * math.pi)
    return {"Body": (-0.52 * a, 0.0, 0.0), "Wing.L": (0.20 * a, -0.35 * a, 0.0), "Wing.R": (0.20 * a, 0.35 * a, 0.0)}, (0.0, 0.22 * a, 0.14 * a)


def build_common_kingfisher(out_path: Path) -> tuple[int, int]:
    return _build_shore_bird_or_ptero(out_path, "CommonKingfisher", {
        "coat": (0.10, 0.56, 0.72), "back": (0.06, 0.40, 0.62), "belly": (0.88, 0.42, 0.12),
        "accent": (0.94, 0.90, 0.84), "dark": (0.08, 0.08, 0.10), "bone": (0.14, 0.12, 0.12), "eye": (0.06, 0.05, 0.05),
    }, scale=0.62, bill_len=0.26, extra_clip=("Dive", 22, _sample_dive))


def build_common_loon(out_path: Path) -> tuple[int, int]:
    return _build_shore_bird_or_ptero(out_path, "CommonLoon", {
        "coat": (0.12, 0.14, 0.15), "back": (0.07, 0.08, 0.09), "belly": (0.92, 0.92, 0.90),
        "accent": (0.94, 0.94, 0.92), "dark": (0.06, 0.06, 0.07), "bone": (0.16, 0.16, 0.18), "eye": (0.86, 0.14, 0.10),
    }, scale=0.92, bill_len=0.22)


def build_great_crested_grebe(out_path: Path) -> tuple[int, int]:
    return _build_shore_bird_or_ptero(out_path, "GreatCrestedGrebe", {
        "coat": (0.48, 0.42, 0.36), "back": (0.26, 0.22, 0.18), "belly": (0.94, 0.92, 0.88),
        "accent": (0.78, 0.34, 0.14), "dark": (0.10, 0.09, 0.08), "bone": (0.82, 0.56, 0.36), "eye": (0.88, 0.20, 0.12),
    }, scale=0.90, bill_len=0.20, ear_tufts=True)


def build_osprey(out_path: Path) -> tuple[int, int]:
    return _build_shore_bird_or_ptero(out_path, "Osprey", {
        "coat": (0.92, 0.90, 0.86), "back": (0.24, 0.18, 0.14), "belly": (0.94, 0.92, 0.88),
        "accent": (0.18, 0.14, 0.11), "dark": (0.12, 0.10, 0.09), "bone": (0.20, 0.20, 0.22), "eye": (0.96, 0.78, 0.10),
    }, scale=1.12, hooked_bill=True, extra_clip=("Dive", 24, _sample_dive))


def build_pterodaustro(out_path: Path) -> tuple[int, int]:
    def sample_filter(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (-0.42 * a, 0.0, 0.22 * math.sin(t * math.tau * 2.0)), "Head": (-0.28 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return _build_shore_bird_or_ptero(out_path, "Pterodaustro", {
        "coat": (0.86, 0.56, 0.52), "back": (0.72, 0.36, 0.36), "belly": (0.94, 0.84, 0.78),
        "accent": (0.92, 0.68, 0.62), "dark": (0.24, 0.16, 0.16), "bone": (0.92, 0.86, 0.72), "eye": (0.90, 0.68, 0.14),
    }, scale=1.08, upturned_bill=True, extra_clip=("Filter", 28, sample_filter))


def build_rhamphorhynchus(out_path: Path) -> tuple[int, int]:
    def sample_skim(t: float):
        a = math.sin(t * math.pi)
        return {"Body": (-0.18 * a, 0.0, 0.0), "Wing.L": (0.0, -0.82 * a, 0.24 * a), "Wing.R": (0.0, 0.82 * a, -0.24 * a)}, (0.0, 0.20 * a, 0.18 * a)

    return _build_shore_bird_or_ptero(out_path, "Rhamphorhynchus", {
        "coat": (0.66, 0.46, 0.28), "back": (0.34, 0.26, 0.20), "belly": (0.84, 0.76, 0.60),
        "accent": (0.78, 0.36, 0.18), "dark": (0.14, 0.12, 0.11), "bone": (0.86, 0.78, 0.56), "eye": (0.94, 0.70, 0.12),
    }, scale=0.96, bill_len=0.28, ptero_tail=True, extra_clip=("Skim", 24, sample_skim))


# ==============================================================================
# 18, 19, 20. SHORE FISH (Lake Sturgeon, Northern Pike, Knightia)
# ==============================================================================

def _build_fish(out_path: Path, rig_name: str, palette: dict, length: float, depth_ratio: float = 0.16, scutes: bool = False) -> tuple[int, int]:
    fv2.reset_scene()
    L = length
    z0 = max(0.14, L * 0.16)
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_fish_bones(length=L, z_mid=z0)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)

    rx = L * depth_ratio * 0.62
    rz = L * depth_ratio
    st = [
        (0.0, -L * 0.52, z0, rx * 0.16, rz * 0.24),
        (0.0, -L * 0.32, z0, rx * 0.45, rz * 0.58),
        (0.0, -L * 0.08, z0, rx * 0.88, rz * 0.94),
        (0.0, L * 0.16, z0, rx, rz),
        (0.0, L * 0.36, z0, rx * 0.72, rz * 0.70),
        (0.0, L * 0.52, z0, rx * 0.28, rz * 0.26),
    ]
    ws = [{"Tail2": 1.0}, {"Tail": 0.6, "Tail2": 0.4}, {"Body": 0.6, "Tail": 0.4}, {"Body": 1.0}, {"Head": 1.0}, {"Head": 1.0}]
    fm.sculpt_tube(st, "coat", ws, segs=10, mat_top="back", mat_bot="belly")

    # Forked tail fin & dorsal fin
    fm.sculpt_fur_tuft((0.0, -L * 0.46, z0), (0.0, -L * 0.68, z0 + rz * 1.15), rz * 0.42, "accent", {"Tail2": 1.0}, thick=0.015 * L)
    fm.sculpt_fur_tuft((0.0, -L * 0.46, z0), (0.0, -L * 0.64, z0 - rz * 0.85), rz * 0.34, "accent", {"Tail2": 1.0}, thick=0.015 * L)
    fm.sculpt_fur_tuft((0.0, -L * 0.12, z0 + rz * 0.80), (0.0, -L * 0.28, z0 + rz * 1.55), rz * 0.46, "back", {"Body": 0.5, "Tail": 0.5}, thick=0.015 * L)

    if scutes:
        for sy, b in [(0.22, "Body"), (0.04, "Body"), (-0.14, "Tail"), (-0.30, "Tail2")]:
            fm.sculpt_fur_tuft((0.0, L * sy, z0 + rz * 0.82), (0.0, L * (sy - 0.06), z0 + rz * 1.18), 0.04 * L, "bone", {b: 1.0}, thick=0.02 * L)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rx * 0.62, L * 0.36, z0 + rz * 0.22), 0.028 * L, sx, "eye", "glint", "brow", "Head", brow=False)
        fm.sculpt_fur_tuft((sx * rx * 0.72, L * 0.14, z0 - rz * 0.35), (sx * rx * 2.4, -L * 0.02, z0 - rz * 0.82), rz * 0.44, "accent", {f"Fin.{side}": 1.0}, thick=0.014 * L)

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.35 * L, ground_ao_height=0.14 * L)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, z0), (rx * 1.2, L * 0.36, rz * 1.1)),
        ("HitZone_Head", "Head", (0.0, L * 0.36, z0), (rx * 0.9, L * 0.18, rz * 0.85)),
    ])
    s_idle, s_swim, s_hit, s_death = rfv2.make_fish_anims(z_mid=z0)
    fv2.add_action(rig, "Idle", 48, s_idle, loop=True)
    fv2.add_action(rig, "Swim", 24, s_swim, loop=True)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 26, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.35, low_crawler=True)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Swim-loop", "Hit", "Death"], expected_hitzones=2)


def build_lake_sturgeon(out_path: Path) -> tuple[int, int]:
    return _build_fish(out_path, "LakeSturgeon", {
        "coat": (0.36, 0.40, 0.38), "back": (0.20, 0.24, 0.22), "belly": (0.76, 0.74, 0.66),
        "accent": (0.50, 0.54, 0.50), "bone": (0.84, 0.80, 0.68), "eye": (0.86, 0.66, 0.16),
    }, length=1.45, depth_ratio=0.13, scutes=True)


def build_northern_pike(out_path: Path) -> tuple[int, int]:
    return _build_fish(out_path, "NorthernPike", {
        "coat": (0.28, 0.42, 0.24), "back": (0.14, 0.24, 0.14), "belly": (0.82, 0.80, 0.64),
        "accent": (0.76, 0.52, 0.22), "bone": (0.86, 0.84, 0.72), "eye": (0.94, 0.76, 0.12),
    }, length=1.10, depth_ratio=0.12)


def build_knightia(out_path: Path) -> tuple[int, int]:
    return _build_fish(out_path, "Knightia", {
        "coat": (0.54, 0.66, 0.74), "back": (0.20, 0.30, 0.44), "belly": (0.88, 0.90, 0.92),
        "accent": (0.46, 0.58, 0.68), "bone": (0.86, 0.88, 0.90), "eye": (0.90, 0.82, 0.24),
    }, length=0.52, depth_ratio=0.18)


# ==============================================================================
# DRIVER
# ==============================================================================

BUILDERS = {
    "oryctodromeus": build_oryctodromeus,
    "anzu": build_anzu,
    "parasaurolophus_reedbank": build_parasaurolophus_reedbank,
    "scelidosaurus": build_scelidosaurus,
    "giant_beaver": build_giant_beaver,
    "stupendemys": build_stupendemys,
    "baryonyx": build_baryonyx,
    "champsosaurus": build_champsosaurus,
    "north_american_river_otter": build_north_american_river_otter,
    "painted_turtle": build_painted_turtle,
    "common_kingfisher": build_common_kingfisher,
    "common_loon": build_common_loon,
    "great_crested_grebe": build_great_crested_grebe,
    "osprey": build_osprey,
    "archaeopteryx": build_archaeopteryx,
    "pterodaustro": build_pterodaustro,
    "rhamphorhynchus": build_rhamphorhynchus,
    "lake_sturgeon": build_lake_sturgeon,
    "northern_pike": build_northern_pike,
    "knightia": build_knightia,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}
    print("=== Generating Reedwater Shore Regional Fauna V2 (20 GLBs) ===")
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
