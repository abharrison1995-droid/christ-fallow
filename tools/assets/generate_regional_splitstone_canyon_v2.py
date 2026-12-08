"""Generate Prehistoric V2 GLBs + animations for all 20 Splitstone Canyon regional fauna.

Run via:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 `
    -ScriptPath tools\\assets\\generate_regional_splitstone_canyon_v2.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prehistoric_fauna_v2 as fv2
import regional_fauna_v2 as rfv2

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = REPO_ROOT / "assets" / "models" / "wildlife" / "regional" / "splitstone_canyon"


def _low_loom_ram(scale: float = 1.0, sweep_z: float = 0.0):
    """Low-looming front attack (`-rx` pitches chest/neck/head DOWN toward human height)."""
    def sample(t: float):
        if t < 0.34:
            u = rfv2.sm(t / 0.34)
            return {
                "Body": (-0.12 * u, 0.0, 0.0),
                "Chest": (-0.14 * u, 0.0, 0.0),
                "Neck": (-0.30 * u, 0.0, -sweep_z * 0.5 * u),
                "Head": (-0.28 * u, 0.0, 0.0),
            }, (0.0, -0.10 * scale * u, -0.05 * scale * u)
        if t < 0.64:
            u = rfv2.sm((t - 0.34) / 0.30)
            return {
                "Body": (-0.12 - 0.14 * u, 0.0, 0.0),
                "Chest": (-0.14 - 0.16 * u, 0.0, 0.0),
                "Neck": (-0.30 - 0.24 * u, 0.0, sweep_z * (u - 0.5)),
                "Head": (-0.28 - 0.12 * u, 0.0, sweep_z * 0.6 * u),
            }, (0.0, (-0.10 + 0.38 * u) * scale, (-0.05 - 0.08 * u) * scale)
        u = 1.0 - rfv2.sm((t - 0.64) / 0.36)
        return {
            "Body": (-0.26 * u, 0.0, 0.0),
            "Chest": (-0.30 * u, 0.0, 0.0),
            "Neck": (-0.54 * u, 0.0, sweep_z * 0.5 * u),
            "Head": (-0.40 * u, 0.0, sweep_z * 0.6 * u),
        }, (0.0, 0.28 * scale * u, -0.13 * scale * u)
    return sample


def _low_loom_bite(scale: float = 1.0):
    """Predator low-looming bite/lunge (`-rx` lowers head to human height)."""
    def sample(t: float):
        if t < 0.35:
            u = rfv2.sm(t / 0.35)
            return {
                "Body": (-0.10 * u, 0.0, 0.0),
                "Chest": (-0.12 * u, 0.0, 0.0),
                "Neck": (-0.22 * u, 0.0, 0.0),
                "Head": (0.10 * u, 0.0, 0.0),
                "Jaw": (-0.55 * u, 0.0, 0.0),
            }, (0.0, -0.12 * scale * u, -0.06 * scale * u)
        if t < 0.62:
            u = rfv2.sm((t - 0.35) / 0.27)
            return {
                "Body": (-0.10 - 0.14 * u, 0.0, 0.0),
                "Chest": (-0.12 - 0.16 * u, 0.0, 0.0),
                "Neck": (-0.22 - 0.28 * u, 0.0, 0.0),
                "Head": (0.10 - 0.34 * u, 0.0, 0.0),
                "Jaw": (-0.55 + 0.60 * u, 0.0, 0.0),
            }, (0.0, (-0.12 + 0.42 * u) * scale, (-0.06 - 0.08 * u) * scale)
        u = 1.0 - rfv2.sm((t - 0.62) / 0.38)
        return {
            "Body": (-0.24 * u, 0.0, 0.0),
            "Chest": (-0.28 * u, 0.0, 0.0),
            "Neck": (-0.50 * u, 0.0, 0.0),
            "Head": (-0.24 * u, 0.0, 0.0),
            "Jaw": (0.05 * u, 0.0, 0.0),
        }, (0.0, 0.30 * scale * u, -0.14 * scale * u)
    return sample


# ==============================================================================
# 1-2. CANYON UNGULATES (Desert Bighorn Sheep, Macrauchenia)
# ==============================================================================

def build_desert_bighorn_sheep(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.62, 0.50, 0.38), "back": (0.42, 0.32, 0.22), "belly": (0.86, 0.80, 0.68),
        "accent": (0.76, 0.64, 0.48), "dark": (0.16, 0.13, 0.11), "bone": (0.76, 0.66, 0.46),
        "nose": (0.20, 0.16, 0.14), "inner_ear": (0.64, 0.50, 0.42), "brow": (0.38, 0.28, 0.20), "eye": (0.90, 0.72, 0.16),
    }

    def details(fm: fv2.FaunaMesh):
        for sx in (-1.0, 1.0):
            # Massive heavy desert bighorn curled ram horns
            fm.sculpt_curved_horn([
                (sx * 0.06, 0.88, 1.12),
                (sx * 0.18, 0.80, 1.24),
                (sx * 0.30, 0.66, 1.14),
                (sx * 0.32, 0.72, 0.94),
                (sx * 0.26, 0.90, 0.92),
            ], [0.064, 0.058, 0.048, 0.036, 0.016], "bone", "Head", segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "DesertBighorn", palette,
        hip_z=0.78, chest_z=0.80,
        neck_base=(0.0, 0.46, 0.82), head_base=(0.0, 0.84, 1.08), muzzle=(0.0, 1.12, 0.98),
        jaw_head=(0.0, 0.88, 0.98), jaw_tail=(0.0, 1.08, 0.92),
        ear_base=(0.09, 0.80, 1.10), ear_tip=(0.18, 0.76, 1.14),
        tail_pts=[(0.0, -0.58, 0.78), (0.0, -0.68, 0.68)],
        fore_pts=[(0.17, 0.40, 0.70), (0.18, 0.38, 0.38), (0.18, 0.40, 0.16), (0.18, 0.42, 0.0)],
        hind_pts=[(0.18, -0.44, 0.76), (0.19, -0.34, 0.44), (0.19, -0.46, 0.18), (0.19, -0.42, 0.0)],
        body_stations=[(0.0, -0.58, 0.78, 0.16, 0.18), (0.0, -0.26, 0.82, 0.25, 0.28), (0.0, 0.20, 0.82, 0.24, 0.27), (0.0, 0.54, 0.86, 0.17, 0.20), (0.0, 0.84, 1.08, 0.11, 0.11), (0.0, 1.12, 0.98, 0.065, 0.06)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.7, "Neck": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.095, 0.056, 0.042, 0.052), hind_radii=(0.125, 0.068, 0.045, 0.054),
        foot_style="hoof", ear_width=0.04, eye_pos=(0.09, 0.94, 1.08), eye_radius=0.025,
        tail_radii=[0.05, 0.03], tail_mat="belly", detail_fn=details,
        gait_opts={"walk_amp": 0.46, "run_amp": 0.82, "heavy": False, "gallop": True},
        sig_clip=("HeadButt", 24, _low_loom_ram(0.85)),
        death_opts={"body_z": 0.68, "half_width": 0.34, "leg_len": 0.74}, max_foot_z=0.40,
    )


def build_macrauchenia(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.66, 0.52, 0.34), "back": (0.44, 0.32, 0.18), "belly": (0.86, 0.80, 0.64),
        "accent": (0.56, 0.42, 0.26), "dark": (0.16, 0.13, 0.10), "bone": (0.84, 0.78, 0.66),
        "nose": (0.26, 0.20, 0.16), "inner_ear": (0.68, 0.52, 0.44), "brow": (0.40, 0.28, 0.16), "eye": (0.20, 0.14, 0.09),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Macrauchenia short muscular tapir-like proboscis/trunk!
        fm.sculpt_tube([(0.0, 1.48, 1.66, 0.075, 0.072), (0.0, 1.68, 1.56, 0.056, 0.054), (0.0, 1.78, 1.40, 0.040, 0.038)], "coat", [{"Head": 1.0}] * 3, segs=7)

    return rfv2.build_quadruped_fauna(
        out_path, "Macrauchenia", palette,
        hip_z=1.08, chest_z=1.18,
        neck_base=(0.0, 0.56, 1.22), head_base=(0.0, 1.12, 1.76), muzzle=(0.0, 1.50, 1.66),
        jaw_head=(0.0, 1.16, 1.66), jaw_tail=(0.0, 1.44, 1.58),
        ear_base=(0.09, 1.08, 1.82), ear_tip=(0.16, 1.04, 1.94),
        tail_pts=[(0.0, -0.78, 1.08), (0.0, -0.96, 0.84), (0.0, -1.04, 0.60)],
        fore_pts=[(0.22, 0.48, 1.08), (0.23, 0.48, 0.58), (0.23, 0.50, 0.24), (0.23, 0.52, 0.0)],
        hind_pts=[(0.23, -0.58, 1.04), (0.24, -0.46, 0.58), (0.24, -0.60, 0.24), (0.24, -0.56, 0.0)],
        body_stations=[(0.0, -0.80, 1.08, 0.20, 0.24), (0.0, -0.34, 1.14, 0.30, 0.34), (0.0, 0.26, 1.20, 0.30, 0.36), (0.0, 0.64, 1.32, 0.19, 0.24), (0.0, 0.90, 1.58, 0.13, 0.16), (0.0, 1.14, 1.76, 0.11, 0.12), (0.0, 1.50, 1.66, 0.075, 0.072)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.6, "Neck": 0.4}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.115, 0.068, 0.050, 0.065), hind_radii=(0.145, 0.080, 0.054, 0.068),
        foot_style="hoof", ear_width=0.045, eye_pos=(0.095, 1.24, 1.76), eye_radius=0.028,
        tail_radii=[0.06, 0.04, 0.025], tail_mat="back", detail_fn=details,
        gait_opts={"walk_amp": 0.46, "run_amp": 0.80, "heavy": False, "gallop": True},
        sig_clip=("Attack", 26, _low_loom_ram(0.95)),
        death_opts={"body_z": 0.96, "half_width": 0.38, "leg_len": 1.08}, max_foot_z=0.46,
    )


# ==============================================================================
# 3-6, 12-13. CANYON DINOSAURS (Coelophysis, Kentrosaurus, Therizinosaurus, Amargasaurus, Dilophosaurus, Acrocanthosaurus)
# ==============================================================================

def _build_theropod(
    out_path: Path, name: str, palette: dict, sc: float,
    crest_fn=None, ridge_fn=None, max_foot_z: float = 0.56,
) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    hip_z = 0.84 * sc
    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.94 * sc,
        neck_pts=[(0.0, 0.42 * sc, hip_z + 0.06 * sc), (0.0, 0.80 * sc, 1.22 * sc), (0.0, 1.34 * sc, 1.16 * sc)],
        jaw_pts=((0.0, 0.84 * sc, 1.10 * sc), (0.0, 1.28 * sc, 1.08 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z), (0.0, -1.06 * sc, hip_z + 0.04 * sc), (0.0, -1.68 * sc, hip_z + 0.05 * sc), (0.0, -2.28 * sc, hip_z + 0.02 * sc)],
        arm_pts=((0.19 * sc, 0.38 * sc, hip_z - 0.02 * sc), (0.22 * sc, 0.58 * sc, hip_z - 0.22 * sc)),
        leg_pts=[(0.19 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.20 * sc, 0.14 * sc, hip_z * 0.56), (0.20 * sc, -0.10 * sc, hip_z * 0.24), (0.20 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig(name, bones)
    fm = fv2.FaunaMesh(mats)
    rh = 0.14 * sc
    st = [
        (0.0, -0.48 * sc, hip_z, 0.16 * sc, 0.18 * sc),
        (0.0, -0.12 * sc, hip_z + 0.04 * sc, 0.23 * sc, 0.26 * sc),
        (0.0, 0.26 * sc, hip_z + 0.07 * sc, 0.21 * sc, 0.24 * sc),
        (0.0, 0.56 * sc, 1.06 * sc, 0.12 * sc, 0.14 * sc),
        (0.0, 0.84 * sc, 1.22 * sc, rh, rh * 1.08),
        (0.0, 1.12 * sc, 1.19 * sc, rh * 0.72, rh * 0.82),
        (0.0, 1.36 * sc, 1.16 * sc, rh * 0.44, rh * 0.48),
    ]
    fm.sculpt_tube(st, "coat", [{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}], segs=11, ridge=0.04 * sc, mat_top="back", mat_bot="belly")
    fm.sculpt_tube([(0.0, 0.84 * sc, 1.10 * sc, rh * 0.62, rh * 0.36), (0.0, 1.30 * sc, 1.08 * sc, rh * 0.34, rh * 0.24)], "belly", [{"Jaw": 1.0}] * 2, segs=7)
    fm.sculpt_tube([(0.0, -0.44 * sc, hip_z, 0.15 * sc, 0.17 * sc), (0.0, -1.06 * sc, hip_z + 0.04 * sc, 0.095 * sc, 0.11 * sc), (0.0, -1.68 * sc, hip_z + 0.05 * sc, 0.06 * sc, 0.068 * sc), (0.0, -2.28 * sc, hip_z + 0.02 * sc, 0.025 * sc, 0.03 * sc)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rh * 0.85, 0.94 * sc, 1.25 * sc), 0.032 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        for ty in (1.02, 1.16, 1.28):
            fm.sculpt_curved_horn([(sx * rh * 0.48, ty * sc, 1.13 * sc), (sx * rh * 0.48, ty * sc, 1.04 * sc)], [0.015 * sc, 0.003 * sc], "bone", "Head", segs=4)
        fm.sculpt_tube([(sx * 0.19 * sc, 0.38 * sc, hip_z - 0.02 * sc, 0.048 * sc, 0.052 * sc), (sx * 0.22 * sc, 0.58 * sc, hip_z - 0.22 * sc, 0.030 * sc, 0.034 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 2, segs=5)
        fm.sculpt_limb((sx * 0.19 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.20 * sc, 0.14 * sc, hip_z * 0.56), (sx * 0.20 * sc, -0.10 * sc, hip_z * 0.24), (sx * 0.20 * sc, 0.06 * sc, 0.03 * sc), (0.135 * sc, 0.075 * sc, 0.048 * sc, 0.065 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")

    if crest_fn is not None:
        crest_fn(fm, sc, rh)
    if ridge_fn is not None:
        ridge_fn(fm, sc, hip_z)

    mesh_obj = fm.build_skinned_mesh(f"{name}Mesh", rig, max_ao_dist=0.75 * sc, ground_ao_height=0.30 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.24 * sc, 0.54 * sc, 0.25 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.08 * sc, 1.20 * sc), (0.18 * sc, 0.32 * sc, 0.18 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.20 * sc, 0.0, hip_z * 0.5), (0.13 * sc, 0.16 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.20 * sc, 0.0, hip_z * 0.5), (0.13 * sc, 0.16 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.21 * sc, 0.48 * sc, hip_z - 0.12 * sc), (0.07 * sc, 0.12 * sc, 0.12 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.21 * sc, 0.48 * sc, hip_z - 0.12 * sc), (0.07 * sc, 0.12 * sc, 0.12 * sc)),
    ])

    def sample_low_bite(t: float):
        if t < 0.36:
            u = rfv2.sm(t / 0.36)
            coil, snap = u, 0.0
        elif t < 0.62:
            u = rfv2.sm((t - 0.36) / 0.26)
            coil, snap = 1.0 - 0.4 * u, u
        else:
            u = rfv2.sm((t - 0.62) / 0.38)
            coil, snap = 0.6 * (1.0 - u), 1.0 - u
        return {
            "Body": (-0.18 * coil - 0.34 * snap, 0.0, 0.0),
            "Neck": (-0.20 * coil - 0.36 * snap, 0.0, 0.0),
            "Head": (0.16 * coil - 0.22 * snap, 0.0, 0.0),
            "Jaw": (-0.56 * coil + 0.06 * snap, 0.0, 0.0),
        }, (0.0, (-0.12 * coil + 0.38 * snap) * sc, -0.18 * sc * snap)

    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=0.19 * sc)
    fv2.add_action(rig, "Idle", 54, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 28, s_walk, loop=True)
    fv2.add_action(rig, "Run", 18, s_run, loop=True)
    fv2.add_action(rig, "Bite", 24, sample_low_bite, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=max_foot_z)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Bite", "Hit", "Death"])


def build_coelophysis(out_path: Path) -> tuple[int, int]:
    return _build_theropod(out_path, "Coelophysis", {
        "coat": (0.72, 0.48, 0.28), "back": (0.42, 0.22, 0.12), "belly": (0.88, 0.80, 0.62),
        "accent": (0.84, 0.46, 0.16), "dark": (0.14, 0.11, 0.09), "bone": (0.92, 0.88, 0.78), "eye": (0.96, 0.74, 0.12),
    }, sc=0.68, max_foot_z=0.38)


def build_dilophosaurus(out_path: Path) -> tuple[int, int]:
    def twin_crests(fm: fv2.FaunaMesh, sc: float, rh: float):
        # Iconic Dilophosaurus twin semicircular red-ochre cranial crests!
        for sx in (-1.0, 1.0):
            fm.sculpt_tube([
                (sx * 0.048 * sc, 0.90 * sc, 1.32 * sc, 0.022 * sc, 0.075 * sc),
                (sx * 0.052 * sc, 1.08 * sc, 1.38 * sc, 0.020 * sc, 0.115 * sc),
                (sx * 0.046 * sc, 1.24 * sc, 1.30 * sc, 0.016 * sc, 0.065 * sc),
            ], "accent", [{"Head": 1.0}] * 3, segs=6)

    return _build_theropod(out_path, "Dilophosaurus", {
        "coat": (0.42, 0.50, 0.34), "back": (0.20, 0.26, 0.18), "belly": (0.78, 0.76, 0.56),
        "accent": (0.86, 0.28, 0.14), "dark": (0.12, 0.11, 0.10), "bone": (0.92, 0.88, 0.76), "eye": (0.96, 0.76, 0.10),
    }, sc=1.08, crest_fn=twin_crests, max_foot_z=0.52)


def build_acrocanthosaurus(out_path: Path) -> tuple[int, int]:
    def high_ridge(fm: fv2.FaunaMesh, sc: float, hip_z: float):
        # Signature Acrocanthosaurus tall neural-spine dorsal sail/ridge running from neck to tail!
        fm.sculpt_tube([
            (0.0, -1.35 * sc, hip_z + 0.18 * sc, 0.04 * sc, 0.08 * sc),
            (0.0, -0.52 * sc, hip_z + 0.34 * sc, 0.07 * sc, 0.22 * sc),
            (0.0, 0.08 * sc, hip_z + 0.42 * sc, 0.08 * sc, 0.28 * sc),
            (0.0, 0.52 * sc, hip_z + 0.36 * sc, 0.06 * sc, 0.22 * sc),
            (0.0, 0.78 * sc, 1.22 * sc, 0.04 * sc, 0.10 * sc),
        ], "accent", [{"Tail": 1.0}, {"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 1.0}], segs=7)

    return _build_theropod(out_path, "Acrocanthosaurus", {
        "coat": (0.52, 0.30, 0.20), "back": (0.24, 0.14, 0.11), "belly": (0.78, 0.68, 0.52),
        "accent": (0.76, 0.26, 0.12), "dark": (0.12, 0.10, 0.09), "bone": (0.92, 0.88, 0.76), "eye": (0.96, 0.70, 0.08),
    }, sc=1.58, ridge_fn=high_ridge, max_foot_z=0.64)


def build_therizinosaurus(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.42
    palette = {
        "coat": (0.48, 0.34, 0.24), "back": (0.24, 0.16, 0.12), "belly": (0.76, 0.68, 0.54),
        "accent": (0.78, 0.42, 0.18), "dark": (0.14, 0.12, 0.10), "bone": (0.90, 0.84, 0.68), "eye": (0.92, 0.66, 0.12),
    }
    mats = fv2.build_fauna_materials(palette)
    hip_z = 0.86 * sc
    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.86 * sc,
        neck_pts=[(0.0, 0.36 * sc, hip_z + 0.16 * sc), (0.0, 0.64 * sc, 1.68 * sc), (0.0, 0.96 * sc, 1.64 * sc)],
        jaw_pts=((0.0, 0.66 * sc, 1.60 * sc), (0.0, 0.92 * sc, 1.58 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z - 0.04 * sc), (0.0, -0.92 * sc, hip_z - 0.14 * sc), (0.0, -1.36 * sc, hip_z - 0.22 * sc)],
        arm_pts=((0.28 * sc, 0.36 * sc, hip_z + 0.10 * sc), (0.36 * sc, 0.72 * sc, hip_z - 0.16 * sc)),
        leg_pts=[(0.24 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.25 * sc, 0.10 * sc, hip_z * 0.54), (0.25 * sc, -0.08 * sc, hip_z * 0.22), (0.25 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig("Therizinosaurus", bones)
    fm = fv2.FaunaMesh(mats)
    st = [
        (0.0, -0.48 * sc, hip_z - 0.02 * sc, 0.24 * sc, 0.26 * sc),
        (0.0, -0.08 * sc, hip_z + 0.06 * sc, 0.34 * sc, 0.38 * sc),
        (0.0, 0.28 * sc, hip_z + 0.16 * sc, 0.30 * sc, 0.34 * sc),
        (0.0, 0.48 * sc, 1.32 * sc, 0.14 * sc, 0.16 * sc),
        (0.0, 0.66 * sc, 1.68 * sc, 0.10 * sc, 0.11 * sc),
        (0.0, 0.96 * sc, 1.64 * sc, 0.058 * sc, 0.062 * sc),
    ]
    fm.sculpt_tube(st, "coat", [{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}], segs=12, ridge=0.04 * sc, mat_top="back", mat_bot="belly")
    fm.sculpt_tube([(0.0, 0.66 * sc, 1.60 * sc, 0.068 * sc, 0.040 * sc), (0.0, 0.92 * sc, 1.58 * sc, 0.042 * sc, 0.030 * sc)], "belly", [{"Jaw": 1.0}] * 2, segs=6)
    fm.sculpt_tube([(0.0, -0.44 * sc, hip_z - 0.04 * sc, 0.18 * sc, 0.20 * sc), (0.0, -0.92 * sc, hip_z - 0.14 * sc, 0.11 * sc, 0.12 * sc), (0.0, -1.36 * sc, hip_z - 0.22 * sc, 0.05 * sc, 0.06 * sc)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}], segs=8, mat_top="back", mat_bot="belly")

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * 0.088 * sc, 0.74 * sc, 1.71 * sc), 0.026 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        # Long feathered forelimbs + ICONIC triple giant scythe-claws!
        fm.sculpt_tube([(sx * 0.28 * sc, 0.36 * sc, hip_z + 0.10 * sc, 0.095 * sc, 0.10 * sc), (sx * 0.34 * sc, 0.56 * sc, hip_z - 0.04 * sc, 0.075 * sc, 0.08 * sc), (sx * 0.36 * sc, 0.74 * sc, hip_z - 0.16 * sc, 0.065 * sc, 0.07 * sc)], "accent", [{f"Fore.{side}": 1.0}] * 3, segs=7)
        for ci, ox in enumerate((-0.045, 0.0, 0.045)):
            fm.sculpt_curved_horn([
                (sx * (0.36 + ox) * sc, 0.74 * sc, hip_z - 0.16 * sc),
                (sx * (0.34 + ox) * sc, 1.04 * sc, hip_z - 0.28 * sc),
                (sx * (0.30 + ox) * sc, 1.24 * sc, hip_z - 0.52 * sc),
            ], [0.026 * sc, 0.020 * sc, 0.005 * sc], "bone", f"Fore.{side}", segs=5)
        fm.sculpt_limb((sx * 0.24 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.25 * sc, 0.10 * sc, hip_z * 0.54), (sx * 0.25 * sc, -0.08 * sc, hip_z * 0.22), (sx * 0.25 * sc, 0.06 * sc, 0.03 * sc), (0.16 * sc, 0.095 * sc, 0.068 * sc, 0.090 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")

    mesh_obj = fm.build_skinned_mesh("TherizinosaurusMesh", rig, max_ao_dist=0.80 * sc, ground_ao_height=0.32 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.06 * sc), (0.34 * sc, 0.52 * sc, 0.36 * sc)),
        ("HitZone_Head", "Head", (0.0, 0.76 * sc, 1.66 * sc), (0.14 * sc, 0.22 * sc, 0.14 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.25 * sc, 0.0, hip_z * 0.5), (0.15 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.25 * sc, 0.0, hip_z * 0.5), (0.15 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.34 * sc, 0.72 * sc, hip_z - 0.16 * sc), (0.12 * sc, 0.34 * sc, 0.22 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.34 * sc, 0.72 * sc, hip_z - 0.16 * sc), (0.12 * sc, 0.34 * sc, 0.22 * sc)),
    ])

    def sample_claw_swipe(t: float):
        # Looms LOW (`-rx`) and slashes massive scythe claws across human height!
        if t < 0.35:
            u = rfv2.sm(t / 0.35)
            w, s = u, 0.0
        elif t < 0.65:
            u = rfv2.sm((t - 0.35) / 0.30)
            w, s = 1.0 - 0.5 * u, u
        else:
            u = rfv2.sm((t - 0.65) / 0.35)
            w, s = 0.5 * (1.0 - u), 1.0 - u
        return {
            "Body": (-0.18 * w - 0.28 * s, 0.0, 0.18 * w - 0.24 * s),
            "Chest": (-0.16 * w - 0.24 * s, 0.0, 0.22 * w - 0.32 * s),
            "Neck": (-0.24 * w - 0.30 * s, 0.0, 0.0),
            "Fore.L": (0.45 * w - 0.65 * s, 0.0, 0.40 * w - 0.55 * s),
            "Fore.R": (-0.20 * w + 0.30 * s, 0.0, -0.25 * s),
        }, (0.0, (-0.10 * w + 0.32 * s) * sc, -0.14 * sc * s)

    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=0.25 * sc)
    fv2.add_action(rig, "Idle", 56, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 30, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    fv2.add_action(rig, "ClawSwipe", 26, sample_claw_swipe, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "therizinosaurus", max_foot_z=0.64)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "ClawSwipe", "Hit", "Death"])


def build_kentrosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.54, 0.42, 0.26), "back": (0.34, 0.24, 0.14), "belly": (0.78, 0.72, 0.54),
        "accent": (0.76, 0.38, 0.14), "dark": (0.14, 0.12, 0.10), "bone": (0.88, 0.82, 0.66),
        "nose": (0.30, 0.22, 0.14), "inner_ear": (0.42, 0.32, 0.20), "brow": (0.28, 0.20, 0.12), "eye": (0.92, 0.68, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        # Front dorsal plates + rear long paired Kentrosaurus spikes + shoulder spines!
        for sx in (-1.0, 1.0):
            # Front diamond plates on neck/chest
            for py, pz, b in [(0.74, 0.96, "Neck"), (0.34, 1.16, "Chest")]:
                fm.sculpt_curved_horn([(sx * 0.08, py, pz), (sx * 0.14, py - 0.02, pz + 0.34)], [0.068, 0.014], "accent", b, segs=5)
            # Signature long shoulder/hip spines
            fm.sculpt_curved_horn([(sx * 0.34, 0.36, 0.88), (sx * 0.78, 0.24, 0.98)], [0.055, 0.010], "bone", "Chest", segs=5)
            # Long paired spikes along rump & tail thagomizer
            for sy, sz, sp_l, b in [(-0.22, 1.24, 0.46, "Body"), (-0.78, 1.10, 0.48, "Body"), (-1.34, 0.94, 0.46, "Tail"), (-1.88, 0.82, 0.42, "Tail2"), (-2.38, 0.72, 0.36, "Tail3")]:
                fm.sculpt_curved_horn([(sx * 0.10, sy, sz), (sx * (0.26 + sp_l * 0.5), sy - 0.10, sz + sp_l * 0.75)], [0.044, 0.008], "bone", b, segs=5)

    def sample_tail_sweep(t: float):
        w = math.sin(t * math.tau)
        return {"Body": (0.0, 0.0, -0.22 * w), "Tail": (0.0, 0.0, 0.66 * w), "Tail2": (0.0, 0.0, 0.84 * w), "Tail3": (0.0, 0.0, 0.92 * w)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Kentrosaurus", palette,
        hip_z=1.08, chest_z=0.84,
        neck_base=(0.0, 0.68, 0.86), head_base=(0.0, 1.14, 0.84), muzzle=(0.0, 1.48, 0.78),
        jaw_head=(0.0, 1.16, 0.74), jaw_tail=(0.0, 1.42, 0.70),
        ear_base=(0.10, 1.12, 0.86), ear_tip=(0.14, 1.10, 0.88),
        tail_pts=[(0.0, -0.94, 1.04), (0.0, -1.48, 0.90), (0.0, -2.02, 0.78), (0.0, -2.52, 0.68)],
        fore_pts=[(0.34, 0.54, 0.76), (0.36, 0.52, 0.42), (0.36, 0.56, 0.18), (0.36, 0.58, 0.0)],
        hind_pts=[(0.36, -0.62, 1.04), (0.38, -0.50, 0.56), (0.38, -0.64, 0.24), (0.38, -0.58, 0.0)],
        body_stations=[(0.0, -0.98, 1.04, 0.28, 0.34), (0.0, -0.44, 1.14, 0.46, 0.52), (0.0, 0.16, 1.02, 0.42, 0.46), (0.0, 0.68, 0.88, 0.26, 0.30), (0.0, 1.14, 0.84, 0.12, 0.13), (0.0, 1.48, 0.78, 0.075, 0.075)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.75, "Neck": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.16, 0.11, 0.085, 0.11), hind_radii=(0.22, 0.15, 0.11, 0.14),
        foot_style="column", ear_width=0.03, eye_pos=(0.10, 1.24, 0.86), eye_radius=0.028,
        tail_radii=[0.22, 0.14, 0.09, 0.05], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.34, "run_amp": 0.56, "heavy": True, "gallop": False},
        sig_clip=("FrontRam", 26, _low_loom_ram(0.95)), extra_clips=[("TailSweep", 28, sample_tail_sweep)],
        death_opts={"body_z": 0.88, "half_width": 0.54, "leg_len": 0.90}, max_foot_z=0.52,
    )


def build_amargasaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.46, 0.42, 0.34), "back": (0.26, 0.22, 0.18), "belly": (0.72, 0.68, 0.56),
        "accent": (0.82, 0.36, 0.16), "dark": (0.14, 0.12, 0.11), "bone": (0.88, 0.82, 0.66),
        "nose": (0.30, 0.26, 0.22), "inner_ear": (0.36, 0.32, 0.26), "brow": (0.24, 0.20, 0.16), "eye": (0.90, 0.66, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Amargasaurus twin parallel rows of tall neural spines along neck & shoulders!
        for sx in (-1.0, 1.0):
            for ny, nz, h, b in [
                (0.54, 1.66, 0.54, "Chest"),
                (0.92, 1.68, 0.72, "Neck"),
                (1.28, 1.78, 0.84, "Neck"),
                (1.62, 1.92, 0.76, "Neck"),
                (1.94, 2.04, 0.58, "Neck"),
            ]:
                fm.sculpt_curved_horn([(sx * 0.09, ny, nz), (sx * 0.14, ny - 0.10, nz + h)], [0.044, 0.008], "accent", b, segs=5)

    def sample_browse(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (0.22 * a, 0.0, 0.18 * math.sin(t * math.tau)), "Head": (-0.18 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Amargasaurus", palette,
        hip_z=1.34, chest_z=1.24,
        neck_base=(0.0, 0.80, 1.32), head_base=(0.0, 2.28, 2.12), muzzle=(0.0, 2.70, 2.00),
        jaw_head=(0.0, 2.32, 2.02), jaw_tail=(0.0, 2.64, 1.94),
        ear_base=(0.11, 2.26, 2.14), ear_tip=(0.15, 2.22, 2.16),
        tail_pts=[(0.0, -1.08, 1.34), (0.0, -2.06, 1.08), (0.0, -3.12, 0.82), (0.0, -4.10, 0.58)],
        fore_pts=[(0.42, 0.70, 1.16), (0.44, 0.72, 0.62), (0.44, 0.74, 0.24), (0.44, 0.76, 0.0)],
        hind_pts=[(0.46, -0.82, 1.32), (0.48, -0.74, 0.72), (0.48, -0.82, 0.30), (0.48, -0.78, 0.0)],
        body_stations=[(0.0, -1.12, 1.34, 0.36, 0.40), (0.0, -0.52, 1.44, 0.56, 0.62), (0.0, 0.18, 1.36, 0.54, 0.60), (0.0, 0.76, 1.32, 0.42, 0.48), (0.0, 1.50, 1.72, 0.22, 0.26), (0.0, 2.28, 2.12, 0.15, 0.15), (0.0, 2.70, 2.00, 0.095, 0.09)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.24, 0.19, 0.16, 0.19), hind_radii=(0.28, 0.22, 0.18, 0.21),
        foot_style="column", ear_width=0.04, eye_pos=(0.12, 2.42, 2.12), eye_radius=0.040,
        tail_radii=[0.30, 0.19, 0.10, 0.04], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.30, "run_amp": 0.48, "heavy": True, "gallop": False},
        sig_clip=("Attack", 30, _low_loom_ram(1.15, sweep_z=0.35)), extra_clips=[("Browse", 36, sample_browse)],
        death_opts={"body_z": 1.18, "half_width": 0.70, "leg_len": 1.28}, max_foot_z=0.64,
    )


# ==============================================================================
# 7-11. CANYON MAMMAL PREDATORS (Cougar, Cave Hyena, Golden Jackal, Daeodon, Arctodus)
# ==============================================================================

def build_cougar(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.72, 0.54, 0.34), "back": (0.50, 0.34, 0.18), "belly": (0.90, 0.84, 0.72),
        "accent": (0.64, 0.46, 0.28), "dark": (0.14, 0.11, 0.09), "bone": (0.94, 0.90, 0.82),
        "nose": (0.26, 0.16, 0.14), "inner_ear": (0.72, 0.54, 0.46), "brow": (0.44, 0.30, 0.16), "eye": (0.88, 0.72, 0.16),
    }

    def sample_snarl(t: float):
        a = math.sin(t * math.pi)
        return {"Chest": (-0.12 * a, 0.0, 0.0), "Head": (0.10 * a, 0.0, 0.0), "Jaw": (-0.52 * a, 0.0, 0.0)}, (0.0, 0.0, -0.04 * a)

    return rfv2.build_quadruped_fauna(
        out_path, "Cougar", palette,
        hip_z=0.72, chest_z=0.72,
        neck_base=(0.0, 0.56, 0.74), head_base=(0.0, 0.88, 0.84), muzzle=(0.0, 1.08, 0.78),
        jaw_head=(0.0, 0.90, 0.74), jaw_tail=(0.0, 1.06, 0.72),
        ear_base=(0.08, 0.86, 0.90), ear_tip=(0.13, 0.84, 0.98),
        tail_pts=[(0.0, -0.64, 0.72), (0.0, -1.04, 0.52), (0.0, -1.36, 0.32)],
        fore_pts=[(0.17, 0.46, 0.64), (0.18, 0.44, 0.34), (0.18, 0.48, 0.14), (0.18, 0.52, 0.0)],
        hind_pts=[(0.18, -0.50, 0.70), (0.19, -0.38, 0.40), (0.19, -0.52, 0.16), (0.19, -0.46, 0.0)],
        body_stations=[(0.0, -0.66, 0.72, 0.16, 0.18), (0.0, -0.26, 0.75, 0.21, 0.23), (0.0, 0.24, 0.76, 0.22, 0.24), (0.0, 0.62, 0.78, 0.16, 0.17), (0.0, 0.88, 0.84, 0.13, 0.13), (0.0, 1.08, 0.78, 0.075, 0.068)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.65, "Neck": 0.35}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.095, 0.065, 0.048, 0.062), hind_radii=(0.115, 0.072, 0.050, 0.064),
        foot_style="paw", ear_width=0.036, eye_pos=(0.085, 0.96, 0.86), eye_radius=0.026,
        tail_radii=[0.052, 0.044, 0.036], tail_mat="back",
        gait_opts={"walk_amp": 0.48, "run_amp": 0.86, "heavy": False, "gallop": True},
        sig_clip=("Bite", 22, _low_loom_bite(0.9)), extra_clips=[("Snarl", 26, sample_snarl)],
        death_opts={"body_z": 0.62, "half_width": 0.30, "leg_len": 0.68}, max_foot_z=0.38,
    )


def build_cave_hyena(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.64, 0.50, 0.34), "back": (0.30, 0.22, 0.16), "belly": (0.82, 0.74, 0.58),
        "accent": (0.48, 0.34, 0.20), "dark": (0.14, 0.11, 0.09), "bone": (0.94, 0.90, 0.82),
        "nose": (0.14, 0.11, 0.10), "inner_ear": (0.58, 0.44, 0.38), "brow": (0.28, 0.20, 0.14), "eye": (0.86, 0.62, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Spotted hyena dorsal dark mane + flank dark spots
        fm.sculpt_tube([(0.0, 0.16, 1.02, 0.09, 0.10), (0.0, 0.58, 1.06, 0.08, 0.11)], "back", [{"Chest": 0.8, "Body": 0.2}, {"Neck": 0.7, "Chest": 0.3}], segs=7)
        for sx in (-1.0, 1.0):
            for sy, sz, b in [(-0.24, 0.72, "Body"), (0.04, 0.78, "Body"), (0.28, 0.84, "Chest")]:
                fm.sculpt_tube([(sx * 0.20, sy - 0.05, sz, 0.032, 0.042), (sx * 0.20, sy + 0.05, sz, 0.022, 0.032)], "dark", [{b: 1.0}] * 2, segs=5)

    def sample_snarl(t: float):
        a = math.sin(t * math.pi)
        return {"Head": (0.12 * a, 0.0, 0.0), "Jaw": (-0.56 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "CaveHyena", palette,
        hip_z=0.68, chest_z=0.84,  # Iconic sloping hyena back!
        neck_base=(0.0, 0.50, 0.88), head_base=(0.0, 0.84, 0.98), muzzle=(0.0, 1.08, 0.90),
        jaw_head=(0.0, 0.86, 0.86), jaw_tail=(0.0, 1.06, 0.82),
        ear_base=(0.09, 0.82, 1.06), ear_tip=(0.14, 0.80, 1.15),
        tail_pts=[(0.0, -0.58, 0.66), (0.0, -0.78, 0.44), (0.0, -0.84, 0.26)],
        fore_pts=[(0.19, 0.44, 0.74), (0.20, 0.44, 0.40), (0.20, 0.46, 0.16), (0.20, 0.48, 0.0)],
        hind_pts=[(0.18, -0.46, 0.66), (0.19, -0.36, 0.36), (0.19, -0.48, 0.14), (0.19, -0.44, 0.0)],
        body_stations=[(0.0, -0.60, 0.68, 0.17, 0.19), (0.0, -0.22, 0.76, 0.22, 0.25), (0.0, 0.24, 0.86, 0.24, 0.28), (0.0, 0.58, 0.92, 0.19, 0.22), (0.0, 0.84, 0.98, 0.15, 0.15), (0.0, 1.08, 0.90, 0.095, 0.088)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.6, "Neck": 0.4}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.11, 0.072, 0.052, 0.068), hind_radii=(0.115, 0.070, 0.048, 0.062),
        foot_style="paw", ear_width=0.050, eye_pos=(0.095, 0.94, 0.99), eye_radius=0.026,
        tail_radii=[0.06, 0.055, 0.045], tail_mat="dark", detail_fn=details,
        gait_opts={"walk_amp": 0.44, "run_amp": 0.78, "heavy": False, "gallop": True},
        sig_clip=("Bite", 22, _low_loom_bite(0.9)), extra_clips=[("Snarl", 26, sample_snarl)],
        death_opts={"body_z": 0.64, "half_width": 0.32, "leg_len": 0.74}, max_foot_z=0.40,
    )


def build_golden_jackal(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.76, 0.58, 0.32), "back": (0.44, 0.32, 0.18), "belly": (0.90, 0.84, 0.70),
        "accent": (0.82, 0.62, 0.34), "dark": (0.14, 0.12, 0.10), "bone": (0.94, 0.90, 0.82),
        "nose": (0.12, 0.10, 0.10), "inner_ear": (0.74, 0.56, 0.46), "brow": (0.42, 0.30, 0.16), "eye": (0.86, 0.64, 0.16),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "GoldenJackal", palette,
        hip_z=0.52, chest_z=0.54,
        neck_base=(0.0, 0.36, 0.56), head_base=(0.0, 0.62, 0.70), muzzle=(0.0, 0.86, 0.64),
        jaw_head=(0.0, 0.64, 0.62), jaw_tail=(0.0, 0.82, 0.60),
        ear_base=(0.06, 0.58, 0.74), ear_tip=(0.12, 0.56, 0.88),
        tail_pts=[(0.0, -0.44, 0.52), (0.0, -0.68, 0.34), (0.0, -0.82, 0.18)],
        fore_pts=[(0.12, 0.30, 0.48), (0.12, 0.28, 0.26), (0.12, 0.30, 0.10), (0.12, 0.32, 0.0)],
        hind_pts=[(0.12, -0.34, 0.50), (0.13, -0.26, 0.28), (0.13, -0.36, 0.12), (0.13, -0.32, 0.0)],
        body_stations=[(0.0, -0.44, 0.52, 0.11, 0.12), (0.0, -0.16, 0.55, 0.15, 0.16), (0.0, 0.18, 0.56, 0.15, 0.17), (0.0, 0.42, 0.60, 0.11, 0.12), (0.0, 0.62, 0.70, 0.088, 0.088), (0.0, 0.86, 0.64, 0.044, 0.040)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.6, "Neck": 0.4}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.064, 0.042, 0.032, 0.042), hind_radii=(0.080, 0.048, 0.034, 0.044),
        foot_style="paw", ear_width=0.038, eye_pos=(0.060, 0.70, 0.71), eye_radius=0.020,
        tail_radii=[0.055, 0.065, 0.042], tail_mat="dark",
        gait_opts={"walk_amp": 0.50, "run_amp": 0.88, "heavy": False, "gallop": True},
        sig_clip=("Bite", 20, _low_loom_bite(0.75)),
        death_opts={"body_z": 0.44, "half_width": 0.22, "leg_len": 0.48}, max_foot_z=0.30,
    )


def build_daeodon(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.44, 0.30, 0.22), "back": (0.22, 0.15, 0.12), "belly": (0.64, 0.54, 0.44),
        "accent": (0.58, 0.36, 0.24), "dark": (0.12, 0.10, 0.09), "bone": (0.94, 0.88, 0.74),
        "nose": (0.24, 0.16, 0.15), "inner_ear": (0.54, 0.38, 0.32), "brow": (0.22, 0.14, 0.10), "eye": (0.94, 0.56, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Daeodon ("hell pig") massive cheek flanges + protruding canine tusks + high shoulder hump!
        fm.sculpt_tube([(0.0, 0.08, 1.48, 0.24, 0.22), (0.0, 0.62, 1.56, 0.26, 0.24)], "back", [{"Body": 0.3, "Chest": 0.7}, {"Chest": 1.0}], segs=9)
        for sx in (-1.0, 1.0):
            # Bony jugal cheek flanges
            fm.sculpt_curved_horn([(sx * 0.22, 1.24, 1.26), (sx * 0.38, 1.20, 1.10)], [0.075, 0.025], "accent", "Head", segs=5)
            # Giant fangs/tusks
            fm.sculpt_curved_horn([(sx * 0.12, 1.66, 1.14), (sx * 0.15, 1.72, 0.94)], [0.036, 0.008], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "Daeodon", palette,
        hip_z=1.12, chest_z=1.28,
        neck_base=(0.0, 0.72, 1.30), head_base=(0.0, 1.18, 1.32), muzzle=(0.0, 1.88, 1.14),
        jaw_head=(0.0, 1.22, 1.14), jaw_tail=(0.0, 1.82, 1.02),
        ear_base=(0.18, 1.14, 1.42), ear_tip=(0.28, 1.10, 1.52),
        tail_pts=[(0.0, -0.92, 1.12), (0.0, -1.16, 0.86), (0.0, -1.24, 0.58)],
        fore_pts=[(0.32, 0.60, 1.12), (0.33, 0.60, 0.60), (0.33, 0.62, 0.24), (0.33, 0.64, 0.0)],
        hind_pts=[(0.32, -0.68, 1.08), (0.33, -0.56, 0.58), (0.33, -0.70, 0.24), (0.33, -0.66, 0.0)],
        body_stations=[(0.0, -0.94, 1.12, 0.26, 0.30), (0.0, -0.44, 1.22, 0.38, 0.44), (0.0, 0.24, 1.32, 0.42, 0.48), (0.0, 0.76, 1.34, 0.34, 0.38), (0.0, 1.22, 1.32, 0.26, 0.26), (0.0, 1.88, 1.14, 0.16, 0.14)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.75, "Neck": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.17, 0.11, 0.082, 0.105), hind_radii=(0.19, 0.12, 0.084, 0.108),
        foot_style="hoof", ear_width=0.055, eye_pos=(0.20, 1.38, 1.36), eye_radius=0.036,
        tail_radii=[0.07, 0.05, 0.03], tail_mat="back", detail_fn=details,
        gait_opts={"walk_amp": 0.42, "run_amp": 0.72, "heavy": True, "gallop": True},
        sig_clip=("Bite", 24, _low_loom_bite(1.1)),
        death_opts={"body_z": 1.02, "half_width": 0.52, "leg_len": 1.10}, max_foot_z=0.56,
    )


def build_arctodus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.36, 0.24, 0.16), "back": (0.20, 0.13, 0.09), "belly": (0.56, 0.42, 0.28),
        "accent": (0.64, 0.46, 0.30), "dark": (0.10, 0.08, 0.07), "bone": (0.92, 0.86, 0.74),
        "nose": (0.12, 0.09, 0.08), "inner_ear": (0.48, 0.34, 0.26), "brow": (0.18, 0.12, 0.08), "eye": (0.86, 0.56, 0.12),
    }

    def sample_bear_swipe(t: float):
        # Giant Short-Faced Bear looms LOW (`-rx`) and swipes massive forepaw across human height!
        if t < 0.36:
            u = rfv2.sm(t / 0.36)
            w, s = u, 0.0
        elif t < 0.66:
            u = rfv2.sm((t - 0.36) / 0.30)
            w, s = 1.0 - 0.5 * u, u
        else:
            u = rfv2.sm((t - 0.66) / 0.34)
            w, s = 0.5 * (1.0 - u), 1.0 - u
        return {
            "Body": (-0.12 * w - 0.18 * s, 0.0, 0.0),
            "Chest": (-0.16 * w - 0.24 * s, 0.0, 0.18 * w - 0.22 * s),
            "Neck": (-0.24 * w - 0.32 * s, 0.0, 0.0),
            "Head": (-0.18 * w - 0.22 * s, 0.0, 0.0),
            "Jaw": (-0.52 * w + 0.08 * s, 0.0, 0.0),
            "Fore.L": (0.55 * w - 0.65 * s, 0.0, 0.35 * w - 0.45 * s),
        }, (0.0, -0.10 * w + 0.34 * s, -0.14 * s)

    return rfv2.build_quadruped_fauna(
        out_path, "Arctodus", palette,
        hip_z=1.14, chest_z=1.32,
        neck_base=(0.0, 0.76, 1.34), head_base=(0.0, 1.18, 1.38), muzzle=(0.0, 1.48, 1.30),  # Short-faced!
        jaw_head=(0.0, 1.20, 1.24), jaw_tail=(0.0, 1.44, 1.20),
        ear_base=(0.16, 1.14, 1.50), ear_tip=(0.24, 1.10, 1.60),
        tail_pts=[(0.0, -0.96, 1.12), (0.0, -1.10, 0.98)],
        fore_pts=[(0.36, 0.64, 1.16), (0.38, 0.62, 0.62), (0.38, 0.66, 0.24), (0.38, 0.70, 0.0)],
        hind_pts=[(0.36, -0.70, 1.12), (0.38, -0.58, 0.60), (0.38, -0.72, 0.24), (0.38, -0.66, 0.0)],
        body_stations=[(0.0, -0.98, 1.14, 0.32, 0.36), (0.0, -0.44, 1.24, 0.48, 0.52), (0.0, 0.26, 1.34, 0.50, 0.56), (0.0, 0.80, 1.38, 0.40, 0.44), (0.0, 1.18, 1.38, 0.28, 0.28), (0.0, 1.48, 1.30, 0.16, 0.14)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.75, "Neck": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.22, 0.15, 0.115, 0.15), hind_radii=(0.24, 0.16, 0.12, 0.16),
        foot_style="paw", ear_width=0.065, eye_pos=(0.18, 1.30, 1.42), eye_radius=0.036,
        tail_radii=[0.10, 0.06], tail_mat="back",
        gait_opts={"walk_amp": 0.38, "run_amp": 0.68, "heavy": True, "gallop": True},
        sig_clip=("ClawSwipe", 26, sample_bear_swipe),
        death_opts={"body_z": 1.06, "half_width": 0.60, "leg_len": 1.14}, max_foot_z=0.58,
    )


# ==============================================================================
# 14, 20. CANYON REPTILES (Megalania, Chuckwalla)
# ==============================================================================

def build_megalania(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.38, 0.36, 0.26), "back": (0.20, 0.18, 0.14), "belly": (0.64, 0.60, 0.46),
        "accent": (0.58, 0.48, 0.26), "dark": (0.12, 0.11, 0.10), "bone": (0.90, 0.86, 0.74),
        "nose": (0.22, 0.20, 0.16), "inner_ear": (0.28, 0.26, 0.20), "brow": (0.18, 0.16, 0.12), "eye": (0.92, 0.66, 0.12),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Megalania", palette,
        hip_z=0.44, chest_z=0.46,
        neck_base=(0.0, 0.74, 0.48), head_base=(0.0, 1.24, 0.54), muzzle=(0.0, 1.76, 0.48),
        jaw_head=(0.0, 1.26, 0.44), jaw_tail=(0.0, 1.70, 0.40),
        ear_base=(0.14, 1.22, 0.56), ear_tip=(0.18, 1.20, 0.57),
        tail_pts=[(0.0, -0.96, 0.42), (0.0, -1.78, 0.30), (0.0, -2.62, 0.20), (0.0, -3.40, 0.12)],
        fore_pts=[(0.36, 0.56, 0.40), (0.48, 0.58, 0.22), (0.50, 0.64, 0.08), (0.52, 0.68, 0.0)],
        hind_pts=[(0.38, -0.66, 0.40), (0.50, -0.60, 0.22), (0.52, -0.68, 0.08), (0.54, -0.62, 0.0)],
        body_stations=[(0.0, -1.00, 0.42, 0.24, 0.20), (0.0, -0.36, 0.46, 0.38, 0.28), (0.0, 0.34, 0.48, 0.38, 0.28), (0.0, 0.84, 0.50, 0.24, 0.20), (0.0, 1.28, 0.54, 0.20, 0.16), (0.0, 1.76, 0.48, 0.11, 0.09)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.6, "Neck": 0.4}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.14, 0.10, 0.078, 0.11), hind_radii=(0.16, 0.11, 0.082, 0.115),
        foot_style="paw", ear_width=0.02, eye_pos=(0.14, 1.40, 0.56), eye_radius=0.032,
        tail_radii=[0.22, 0.14, 0.08, 0.035], tail_mat="coat",
        gait_opts={"walk_amp": 0.42, "run_amp": 0.72, "heavy": True, "gallop": False},
        sig_clip=("Bite", 22, _low_loom_bite(0.95)),
        death_opts={"body_z": 0.22, "half_width": 0.46, "leg_len": 0.40, "low_crawler": True}, max_foot_z=0.36,
    )


def build_chuckwalla(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.56, 0.36, 0.22), "back": (0.24, 0.18, 0.14), "belly": (0.76, 0.62, 0.42),
        "accent": (0.78, 0.44, 0.18), "dark": (0.14, 0.12, 0.10), "bone": (0.86, 0.80, 0.66),
        "nose": (0.22, 0.16, 0.14), "inner_ear": (0.30, 0.24, 0.18), "brow": (0.20, 0.16, 0.12), "eye": (0.86, 0.62, 0.14),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Chuckwalla", palette,
        hip_z=0.12, chest_z=0.13,
        neck_base=(0.0, 0.20, 0.14), head_base=(0.0, 0.32, 0.16), muzzle=(0.0, 0.44, 0.14),
        jaw_head=(0.0, 0.32, 0.12), jaw_tail=(0.0, 0.42, 0.11),
        ear_base=(0.05, 0.31, 0.17), ear_tip=(0.06, 0.30, 0.17),
        tail_pts=[(0.0, -0.26, 0.11), (0.0, -0.48, 0.08), (0.0, -0.68, 0.05)],
        fore_pts=[(0.12, 0.14, 0.11), (0.17, 0.15, 0.06), (0.18, 0.17, 0.025), (0.19, 0.18, 0.0)],
        hind_pts=[(0.13, -0.16, 0.11), (0.18, -0.14, 0.06), (0.19, -0.17, 0.025), (0.20, -0.15, 0.0)],
        body_stations=[(0.0, -0.26, 0.12, 0.10, 0.065), (0.0, -0.06, 0.13, 0.16, 0.085), (0.0, 0.14, 0.14, 0.13, 0.075), (0.0, 0.32, 0.16, 0.072, 0.052), (0.0, 0.44, 0.14, 0.042, 0.032)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.042, 0.030, 0.022, 0.032), hind_radii=(0.048, 0.034, 0.024, 0.035),
        foot_style="paw", ear_width=0.01, eye_pos=(0.052, 0.36, 0.17), eye_radius=0.012,
        tail_radii=[0.075, 0.050, 0.025], tail_mat="accent",
        gait_opts={"walk_amp": 0.44, "run_amp": 0.72, "heavy": False, "gallop": False},
        death_opts={"body_z": 0.14, "half_width": 0.18, "leg_len": 0.12, "low_crawler": True}, max_foot_z=0.25,
    )


# ==============================================================================
# 15-19. CANYON BIRDS & SMALL MAMMALS (Bearded Vulture, Canyon Wren, Ringtail, Rock Hyrax, Leptictidium)
# ==============================================================================

def _build_canyon_bird(out_path: Path, rig_name: str, palette: dict, scale: float, extra_clip, beard: bool = False) -> tuple[int, int]:
    fv2.reset_scene()
    s = scale
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=s, upright=False)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)
    fm.sculpt_tube([(0.0, -0.20 * s, 0.22 * s, 0.12 * s, 0.11 * s), (0.0, -0.02 * s, 0.26 * s, 0.17 * s, 0.16 * s), (0.0, 0.16 * s, 0.30 * s, 0.15 * s, 0.15 * s), (0.0, 0.24 * s, 0.44 * s, 0.08 * s, 0.08 * s), (0.0, 0.28 * s, 0.52 * s, 0.082 * s, 0.082 * s)], "coat", [{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 0.6, "Head": 0.4}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")
    fm.sculpt_curved_horn([(0.0, 0.34 * s, 0.52 * s), (0.0, 0.44 * s, 0.49 * s)], [0.028 * s, 0.005 * s], "bone", "Head", segs=5)
    if beard:
        fm.sculpt_curved_horn([(0.0, 0.36 * s, 0.48 * s), (0.0, 0.40 * s, 0.41 * s)], [0.020 * s, 0.004 * s], "dark", "Head", segs=4)
    fm.sculpt_tube([(0.0, -0.18 * s, 0.22 * s, 0.08 * s, 0.04 * s), (0.0, -0.42 * s, 0.24 * s, 0.06 * s, 0.02 * s)], "accent", [{"Tail": 1.0}] * 2, segs=6)
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * 0.068 * s, 0.30 * s, 0.54 * s), 0.024 * s, sx, "eye", "glint", "brow", "Head", brow=False)
        fm.sculpt_tube([(sx * 0.14 * s, 0.06 * s, 0.28 * s, 0.05 * s, 0.095 * s), (sx * 0.18 * s, -0.08 * s, 0.26 * s, 0.04 * s, 0.095 * s), (sx * 0.14 * s, -0.24 * s, 0.24 * s, 0.024 * s, 0.05 * s)], "back", [{f"Wing.{side}": 1.0}] * 3, segs=7)
        fm.sculpt_tube([(sx * 0.07 * s, 0.0, 0.18 * s, 0.032 * s, 0.032 * s), (sx * 0.07 * s, -0.02 * s, 0.08 * s, 0.018 * s, 0.018 * s), (sx * 0.07 * s, 0.02 * s, 0.01 * s, 0.030 * s, 0.015 * s)], "bone", [{f"Hind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}], segs=6, flat_bottom_z=0.0)

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.40 * s, ground_ao_height=0.16 * s)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.26 * s), (0.18 * s, 0.24 * s, 0.20 * s)),
        ("HitZone_Head", "Head", (0.0, 0.28 * s, 0.52 * s), (0.12 * s, 0.14 * s, 0.12 * s)),
        ("HitZone_Legs_HL", "Hind.L", (0.07 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_HR", "Hind.R", (-0.07 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_FL", "Wing.L", (0.16 * s, 0.0, 0.26 * s), (0.06 * s, 0.15 * s, 0.12 * s)),
        ("HitZone_Legs_FR", "Wing.R", (-0.16 * s, 0.0, 0.26 * s), (0.06 * s, 0.15 * s, 0.12 * s)),
    ])
    s_idle, s_walk, s_takeoff, s_hit, s_death = rfv2.make_bird_anims(scale=s)
    fv2.add_action(rig, "Idle", 52, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 26, s_walk, loop=True)
    fv2.add_action(rig, "Takeoff", 26, s_takeoff, loop=False)
    fv2.add_action(rig, extra_clip[0], extra_clip[1], extra_clip[2], loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 28, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.40)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Takeoff", extra_clip[0], "Hit", "Death"], expected_hitzones=6)


def build_bearded_vulture(out_path: Path) -> tuple[int, int]:
    def sample_soar(t: float):
        fl = math.sin(t * math.tau)
        return {"Body": (-0.14, 0.0, 0.0), "Wing.L": (0.0, -1.05 - 0.15 * fl, 0.18), "Wing.R": (0.0, 1.05 + 0.15 * fl, -0.18)}, (0.0, 0.0, 0.28)
    return _build_canyon_bird(out_path, "BeardedVulture", {
        "coat": (0.82, 0.44, 0.16), "back": (0.16, 0.16, 0.18), "belly": (0.88, 0.56, 0.22),
        "accent": (0.14, 0.13, 0.14), "dark": (0.10, 0.09, 0.09), "bone": (0.74, 0.70, 0.58), "eye": (0.94, 0.24, 0.12),
    }, scale=1.18, extra_clip=("Soar", 30, sample_soar), beard=True)


def build_canyon_wren(out_path: Path) -> tuple[int, int]:
    def sample_sing(t: float):
        a = math.sin(t * math.tau * 2.0)
        return {"Head": (0.28 * abs(a), 0.0, 0.14 * a), "Tail": (0.35 * abs(a), 0.0, 0.0)}, (0.0, 0.0, 0.0)
    return _build_canyon_bird(out_path, "CanyonWren", {
        "coat": (0.64, 0.32, 0.18), "back": (0.44, 0.20, 0.12), "belly": (0.92, 0.88, 0.82),
        "accent": (0.76, 0.42, 0.22), "dark": (0.18, 0.14, 0.12), "bone": (0.42, 0.34, 0.26), "eye": (0.10, 0.08, 0.08),
    }, scale=0.46, extra_clip=("Sing", 24, sample_sing))


def build_ringtail(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.62, 0.54, 0.42), "back": (0.36, 0.30, 0.24), "belly": (0.88, 0.84, 0.76),
        "accent": (0.92, 0.90, 0.86), "dark": (0.10, 0.09, 0.09), "bone": (0.92, 0.88, 0.80),
        "nose": (0.14, 0.12, 0.12), "inner_ear": (0.72, 0.58, 0.50), "brow": (0.30, 0.24, 0.18), "eye": (0.12, 0.10, 0.09),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic long black-and-white banded Ringtail plume!
        for i, ty in enumerate((-0.34, -0.46, -0.58, -0.70, -0.82)):
            mat = "dark" if i % 2 == 0 else "accent"
            b = "Tail" if i < 2 else ("Tail2" if i < 4 else "Tail3")
            fm.sculpt_tube([(0.0, ty, 0.26, 0.056, 0.056), (0.0, ty - 0.08, 0.26, 0.052, 0.052)], mat, [{b: 1.0}] * 2, segs=7)

    return rfv2.build_quadruped_fauna(
        out_path, "Ringtail", palette,
        hip_z=0.24, chest_z=0.24,
        neck_base=(0.0, 0.22, 0.26), head_base=(0.0, 0.34, 0.32), muzzle=(0.0, 0.46, 0.30),
        jaw_head=(0.0, 0.35, 0.28), jaw_tail=(0.0, 0.44, 0.27),
        ear_base=(0.04, 0.32, 0.36), ear_tip=(0.08, 0.30, 0.45),
        tail_pts=[(0.0, -0.26, 0.24), (0.0, -0.50, 0.26), (0.0, -0.74, 0.26), (0.0, -0.94, 0.24)],
        fore_pts=[(0.075, 0.18, 0.20), (0.075, 0.18, 0.11), (0.075, 0.19, 0.04), (0.075, 0.20, 0.0)],
        hind_pts=[(0.080, -0.20, 0.22), (0.080, -0.15, 0.12), (0.080, -0.21, 0.05), (0.080, -0.19, 0.0)],
        body_stations=[(0.0, -0.26, 0.24, 0.075, 0.080), (0.0, -0.06, 0.25, 0.095, 0.100), (0.0, 0.14, 0.26, 0.090, 0.095), (0.0, 0.34, 0.32, 0.064, 0.064), (0.0, 0.46, 0.30, 0.032, 0.028)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.036, 0.024, 0.018, 0.024), hind_radii=(0.044, 0.028, 0.020, 0.026),
        foot_style="paw", ear_width=0.028, eye_pos=(0.044, 0.38, 0.33), eye_radius=0.016,
        tail_radii=[0.046, 0.050, 0.048, 0.036], tail_mat="accent", detail_fn=details,
        gait_opts={"walk_amp": 0.50, "run_amp": 0.86, "heavy": False, "gallop": True},
        death_opts={"body_z": 0.18, "half_width": 0.13, "leg_len": 0.22}, max_foot_z=0.22,
    )


def build_rock_hyrax(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.40, 0.30), "back": (0.30, 0.24, 0.18), "belly": (0.68, 0.62, 0.50),
        "accent": (0.58, 0.48, 0.34), "dark": (0.14, 0.12, 0.10), "bone": (0.90, 0.86, 0.76),
        "nose": (0.18, 0.14, 0.12), "inner_ear": (0.54, 0.42, 0.34), "brow": (0.28, 0.22, 0.16), "eye": (0.14, 0.10, 0.08),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "RockHyrax", palette,
        hip_z=0.20, chest_z=0.20,
        neck_base=(0.0, 0.18, 0.22), head_base=(0.0, 0.28, 0.24), muzzle=(0.0, 0.38, 0.22),
        jaw_head=(0.0, 0.29, 0.20), jaw_tail=(0.0, 0.36, 0.19),
        ear_base=(0.045, 0.26, 0.28), ear_tip=(0.070, 0.25, 0.31),
        tail_pts=[(0.0, -0.24, 0.19), (0.0, -0.28, 0.16)],
        fore_pts=[(0.085, 0.14, 0.16), (0.085, 0.14, 0.09), (0.085, 0.15, 0.035), (0.085, 0.16, 0.0)],
        hind_pts=[(0.090, -0.16, 0.18), (0.090, -0.12, 0.10), (0.090, -0.17, 0.04), (0.090, -0.15, 0.0)],
        body_stations=[(0.0, -0.24, 0.20, 0.11, 0.11), (0.0, -0.04, 0.22, 0.14, 0.14), (0.0, 0.14, 0.22, 0.12, 0.12), (0.0, 0.28, 0.24, 0.080, 0.075), (0.0, 0.38, 0.22, 0.045, 0.040)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.044, 0.030, 0.024, 0.030), hind_radii=(0.052, 0.034, 0.026, 0.032),
        foot_style="paw", ear_width=0.022, eye_pos=(0.055, 0.32, 0.25), eye_radius=0.015,
        tail_radii=[0.03, 0.02], tail_mat="back",
        gait_opts={"walk_amp": 0.42, "run_amp": 0.74, "heavy": False, "gallop": True},
        death_opts={"body_z": 0.15, "half_width": 0.15, "leg_len": 0.18}, max_foot_z=0.22,
    )


def build_leptictidium(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.56, 0.44, 0.30), "back": (0.34, 0.24, 0.16), "belly": (0.82, 0.76, 0.64),
        "accent": (0.68, 0.52, 0.36), "dark": (0.14, 0.11, 0.09), "bone": (0.90, 0.86, 0.78),
        "nose": (0.64, 0.42, 0.40), "inner_ear": (0.72, 0.54, 0.48), "brow": (0.30, 0.22, 0.14), "eye": (0.12, 0.09, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Leptictidium long pointed shrew-like snout!
        fm.sculpt_tube([(0.0, 0.38, 0.34, 0.032, 0.028), (0.0, 0.52, 0.32, 0.014, 0.012)], "nose", [{"Head": 1.0}] * 2, segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "Leptictidium", palette,
        hip_z=0.26, chest_z=0.28,
        neck_base=(0.0, 0.16, 0.30), head_base=(0.0, 0.28, 0.36), muzzle=(0.0, 0.40, 0.34),
        jaw_head=(0.0, 0.29, 0.32), jaw_tail=(0.0, 0.38, 0.31),
        ear_base=(0.04, 0.26, 0.40), ear_tip=(0.08, 0.24, 0.48),
        tail_pts=[(0.0, -0.20, 0.26), (0.0, -0.48, 0.20), (0.0, -0.76, 0.14)],
        fore_pts=[(0.06, 0.14, 0.24), (0.06, 0.16, 0.14), (0.06, 0.18, 0.06), (0.06, 0.19, 0.0)],
        hind_pts=[(0.08, -0.14, 0.26), (0.08, -0.06, 0.14), (0.08, -0.18, 0.06), (0.08, -0.10, 0.0)],
        body_stations=[(0.0, -0.20, 0.26, 0.080, 0.085), (0.0, -0.04, 0.28, 0.100, 0.105), (0.0, 0.12, 0.30, 0.082, 0.088), (0.0, 0.28, 0.36, 0.056, 0.056), (0.0, 0.40, 0.34, 0.030, 0.028)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.028, 0.020, 0.014, 0.020), hind_radii=(0.056, 0.036, 0.024, 0.032),
        foot_style="paw", ear_width=0.028, eye_pos=(0.040, 0.32, 0.37), eye_radius=0.015,
        tail_radii=[0.035, 0.022, 0.012], tail_mat="back", detail_fn=details,
        gait_opts={"walk_amp": 0.56, "run_amp": 0.96, "heavy": False, "gallop": True},
        death_opts={"body_z": 0.20, "half_width": 0.13, "leg_len": 0.26}, max_foot_z=0.24,
    )


BUILDERS = {
    "desert_bighorn_sheep": build_desert_bighorn_sheep,
    "macrauchenia": build_macrauchenia,
    "coelophysis": build_coelophysis,
    "kentrosaurus": build_kentrosaurus,
    "therizinosaurus": build_therizinosaurus,
    "amargasaurus": build_amargasaurus,
    "cougar": build_cougar,
    "cave_hyena": build_cave_hyena,
    "golden_jackal": build_golden_jackal,
    "daeodon": build_daeodon,
    "arctodus": build_arctodus,
    "dilophosaurus": build_dilophosaurus,
    "acrocanthosaurus": build_acrocanthosaurus,
    "megalania": build_megalania,
    "bearded_vulture": build_bearded_vulture,
    "canyon_wren": build_canyon_wren,
    "ringtail": build_ringtail,
    "rock_hyrax": build_rock_hyrax,
    "leptictidium": build_leptictidium,
    "chuckwalla": build_chuckwalla,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}
    print("=== Generating Splitstone Canyon Regional Fauna V2 (20 GLBs) ===")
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
