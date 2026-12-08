"""Generate Prehistoric V2 GLBs + animations for all 20 Crown Peaks regional fauna.

Run via:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 `
    -ScriptPath tools\\assets\\generate_regional_crown_peaks_v2.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prehistoric_fauna_v2 as fv2
import regional_fauna_v2 as rfv2

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = REPO_ROOT / "assets" / "models" / "wildlife" / "regional" / "crown_peaks"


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
# 1-4. ALPINE CAPRIDS & CERVIDS (Siberian Ibex, Himalayan Tahr, Harrington Goat, Broad-Fronted Moose)
# ==============================================================================

def build_siberian_ibex(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.58, 0.48, 0.36), "back": (0.32, 0.25, 0.18), "belly": (0.84, 0.80, 0.70),
        "accent": (0.44, 0.34, 0.24), "dark": (0.14, 0.12, 0.10), "bone": (0.52, 0.44, 0.34),
        "nose": (0.18, 0.15, 0.14), "inner_ear": (0.64, 0.52, 0.44), "brow": (0.30, 0.22, 0.16), "eye": (0.90, 0.72, 0.18),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic giant backward-sweeping scimitar Ibex horns + chin beard!
        fm.sculpt_curved_horn([(0.0, 1.02, 0.94), (0.0, 1.00, 0.80)], [0.032, 0.008], "dark", "Jaw", segs=4)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([
                (sx * 0.04, 0.86, 1.12),
                (sx * 0.10, 0.78, 1.44),
                (sx * 0.18, 0.48, 1.62),
                (sx * 0.24, 0.14, 1.48),
            ], [0.048, 0.042, 0.032, 0.012], "bone", "Head", segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "SiberianIbex", palette,
        hip_z=0.78, chest_z=0.80,
        neck_base=(0.0, 0.46, 0.82), head_base=(0.0, 0.84, 1.10), muzzle=(0.0, 1.12, 1.00),
        jaw_head=(0.0, 0.88, 1.00), jaw_tail=(0.0, 1.08, 0.94),
        ear_base=(0.08, 0.80, 1.10), ear_tip=(0.17, 0.76, 1.16),
        tail_pts=[(0.0, -0.58, 0.78), (0.0, -0.68, 0.84)],
        fore_pts=[(0.17, 0.40, 0.70), (0.18, 0.38, 0.38), (0.18, 0.40, 0.16), (0.18, 0.42, 0.0)],
        hind_pts=[(0.18, -0.44, 0.76), (0.19, -0.34, 0.44), (0.19, -0.46, 0.18), (0.19, -0.42, 0.0)],
        body_stations=[(0.0, -0.58, 0.78, 0.15, 0.18), (0.0, -0.26, 0.82, 0.24, 0.27), (0.0, 0.20, 0.82, 0.23, 0.26), (0.0, 0.54, 0.86, 0.16, 0.20), (0.0, 0.84, 1.10, 0.105, 0.105), (0.0, 1.12, 1.00, 0.060, 0.056)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.7, "Neck": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.092, 0.054, 0.040, 0.050), hind_radii=(0.120, 0.066, 0.044, 0.052),
        foot_style="hoof", ear_width=0.038, eye_pos=(0.088, 0.94, 1.10), eye_radius=0.024,
        tail_radii=[0.045, 0.030], tail_mat="dark", detail_fn=details,
        gait_opts={"walk_amp": 0.46, "run_amp": 0.82, "heavy": False, "gallop": True},
        sig_clip=("HeadButt", 24, _low_loom_ram(0.85)),
        death_opts={"body_z": 0.68, "half_width": 0.34, "leg_len": 0.74}, max_foot_z=0.40,
    )


def build_himalayan_tahr(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.28, 0.16), "back": (0.28, 0.16, 0.10), "belly": (0.64, 0.46, 0.30),
        "accent": (0.72, 0.52, 0.30), "dark": (0.14, 0.11, 0.09), "bone": (0.30, 0.26, 0.22),
        "nose": (0.16, 0.13, 0.12), "inner_ear": (0.58, 0.42, 0.34), "brow": (0.26, 0.16, 0.10), "eye": (0.90, 0.70, 0.16),
    }

    def details(fm: fv2.FaunaMesh):
        # Shaggy golden-copper lion-like neck mane/ruff + swept-back short horns!
        fm.sculpt_tube([(0.0, 0.24, 0.80, 0.29, 0.32), (0.0, 0.56, 0.86, 0.26, 0.30), (0.0, 0.74, 0.96, 0.18, 0.22)], "accent", [{"Chest": 0.8, "Body": 0.2}, {"Chest": 0.5, "Neck": 0.5}, {"Neck": 1.0}], segs=10)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.045, 0.86, 1.08), (sx * 0.11, 0.72, 1.24), (sx * 0.15, 0.56, 1.16)], [0.036, 0.026, 0.010], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "HimalayanTahr", palette,
        hip_z=0.74, chest_z=0.78,
        neck_base=(0.0, 0.44, 0.80), head_base=(0.0, 0.82, 1.04), muzzle=(0.0, 1.08, 0.94),
        jaw_head=(0.0, 0.86, 0.94), jaw_tail=(0.0, 1.04, 0.88),
        ear_base=(0.08, 0.78, 1.06), ear_tip=(0.16, 0.74, 1.12),
        tail_pts=[(0.0, -0.56, 0.74), (0.0, -0.66, 0.64)],
        fore_pts=[(0.17, 0.38, 0.68), (0.18, 0.36, 0.36), (0.18, 0.38, 0.15), (0.18, 0.40, 0.0)],
        hind_pts=[(0.18, -0.42, 0.72), (0.19, -0.32, 0.42), (0.19, -0.44, 0.16), (0.19, -0.40, 0.0)],
        body_stations=[(0.0, -0.56, 0.74, 0.16, 0.19), (0.0, -0.24, 0.78, 0.25, 0.28), (0.0, 0.20, 0.80, 0.26, 0.29), (0.0, 0.52, 0.84, 0.18, 0.22), (0.0, 0.82, 1.04, 0.105, 0.105), (0.0, 1.08, 0.94, 0.058, 0.054)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.7, "Neck": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.095, 0.056, 0.042, 0.050), hind_radii=(0.122, 0.068, 0.044, 0.052),
        foot_style="hoof", ear_width=0.036, eye_pos=(0.085, 0.92, 1.04), eye_radius=0.024,
        tail_radii=[0.048, 0.030], tail_mat="dark", detail_fn=details,
        gait_opts={"walk_amp": 0.46, "run_amp": 0.80, "heavy": False, "gallop": True},
        sig_clip=("HeadButt", 24, _low_loom_ram(0.85)),
        death_opts={"body_z": 0.64, "half_width": 0.34, "leg_len": 0.70}, max_foot_z=0.40,
    )


def build_harrington_goat(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.92, 0.92, 0.90), "back": (0.82, 0.83, 0.82), "belly": (0.96, 0.96, 0.94),
        "accent": (0.86, 0.86, 0.82), "dark": (0.10, 0.10, 0.10), "bone": (0.12, 0.12, 0.12),
        "nose": (0.14, 0.13, 0.13), "inner_ear": (0.76, 0.66, 0.64), "brow": (0.74, 0.74, 0.72), "eye": (0.88, 0.68, 0.18),
    }

    def details(fm: fv2.FaunaMesh):
        # Thick snowy beard + black stiletto mountain goat horns!
        fm.sculpt_curved_horn([(0.0, 0.98, 0.94), (0.0, 0.96, 0.76)], [0.045, 0.012], "coat", "Jaw", segs=5)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.04, 0.84, 1.12), (sx * 0.06, 0.78, 1.32), (sx * 0.07, 0.68, 1.36)], [0.028, 0.020, 0.006], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "MountainGoat", palette,
        hip_z=0.76, chest_z=0.82,
        neck_base=(0.0, 0.44, 0.84), head_base=(0.0, 0.82, 1.08), muzzle=(0.0, 1.10, 0.98),
        jaw_head=(0.0, 0.86, 0.98), jaw_tail=(0.0, 1.06, 0.92),
        ear_base=(0.08, 0.78, 1.10), ear_tip=(0.16, 0.74, 1.16),
        tail_pts=[(0.0, -0.56, 0.76), (0.0, -0.66, 0.70)],
        fore_pts=[(0.17, 0.38, 0.70), (0.18, 0.36, 0.38), (0.18, 0.38, 0.16), (0.18, 0.40, 0.0)],
        hind_pts=[(0.18, -0.42, 0.74), (0.19, -0.32, 0.42), (0.19, -0.44, 0.16), (0.19, -0.40, 0.0)],
        body_stations=[(0.0, -0.56, 0.76, 0.18, 0.22), (0.0, -0.24, 0.80, 0.27, 0.32), (0.0, 0.20, 0.84, 0.28, 0.34), (0.0, 0.52, 0.88, 0.20, 0.24), (0.0, 0.82, 1.08, 0.105, 0.105), (0.0, 1.10, 0.98, 0.058, 0.054)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.7, "Neck": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.105, 0.062, 0.044, 0.052), hind_radii=(0.130, 0.072, 0.046, 0.054),
        foot_style="hoof", ear_width=0.036, eye_pos=(0.085, 0.92, 1.08), eye_radius=0.024,
        tail_radii=[0.050, 0.035], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.44, "run_amp": 0.78, "heavy": False, "gallop": True},
        sig_clip=("HeadButt", 24, _low_loom_ram(0.85)),
        death_opts={"body_z": 0.66, "half_width": 0.36, "leg_len": 0.72}, max_foot_z=0.40,
    )


def build_broad_fronted_moose(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.28, 0.20, 0.15), "back": (0.16, 0.12, 0.09), "belly": (0.46, 0.38, 0.30),
        "accent": (0.38, 0.28, 0.20), "dark": (0.10, 0.09, 0.08), "bone": (0.86, 0.80, 0.66),
        "nose": (0.20, 0.16, 0.14), "inner_ear": (0.50, 0.38, 0.32), "brow": (0.18, 0.13, 0.10), "eye": (0.16, 0.11, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Moose throat bell (dewlap) + broad palmate antlers anchored firmly inside skull!
        fm.sculpt_curved_horn([(0.0, 1.16, 1.60), (0.0, 1.14, 1.32)], [0.065, 0.018], "dark", "Neck", segs=5)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.06, 1.30, 1.88), (sx * 0.42, 1.24, 2.02), (sx * 0.92, 1.14, 2.34)], [0.055, 0.075, 0.020], "bone", "Head", segs=5)
            for ty, tz, tx in [(1.28, 2.32, 0.64), (1.18, 2.48, 0.82), (1.06, 2.42, 1.02)]:
                fm.sculpt_curved_horn([(sx * (tx - 0.16), ty - 0.04, tz - 0.18), (sx * tx, ty, tz)], [0.036, 0.008], "bone", "Head", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "BroadFrontedMoose", palette,
        hip_z=1.34, chest_z=1.52,
        neck_base=(0.0, 0.72, 1.56), head_base=(0.0, 1.28, 1.84), muzzle=(0.0, 1.80, 1.66),
        jaw_head=(0.0, 1.32, 1.70), jaw_tail=(0.0, 1.72, 1.56),
        ear_base=(0.14, 1.22, 1.90), ear_tip=(0.28, 1.16, 2.04),
        tail_pts=[(0.0, -0.96, 1.32), (0.0, -1.08, 1.20)],
        fore_pts=[(0.28, 0.62, 1.36), (0.29, 0.60, 0.74), (0.29, 0.62, 0.30), (0.29, 0.64, 0.0)],
        hind_pts=[(0.28, -0.72, 1.30), (0.29, -0.58, 0.72), (0.29, -0.74, 0.30), (0.29, -0.70, 0.0)],
        body_stations=[(0.0, -0.98, 1.34, 0.24, 0.28), (0.0, -0.44, 1.44, 0.38, 0.44), (0.0, 0.26, 1.54, 0.40, 0.48), (0.0, 0.78, 1.62, 0.30, 0.36), (0.0, 1.28, 1.84, 0.16, 0.17), (0.0, 1.80, 1.66, 0.11, 0.11)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.65, "Neck": 0.35}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.15, 0.088, 0.062, 0.082), hind_radii=(0.18, 0.10, 0.066, 0.085),
        foot_style="hoof", ear_width=0.065, eye_pos=(0.13, 1.42, 1.84), eye_radius=0.032,
        tail_radii=[0.06, 0.04], tail_mat="back", detail_fn=details,
        gait_opts={"walk_amp": 0.42, "run_amp": 0.74, "heavy": True, "gallop": True},
        sig_clip=("AntlerGore", 26, _low_loom_ram(1.1)),
        death_opts={"body_z": 1.24, "half_width": 0.50, "leg_len": 1.36}, max_foot_z=0.58,
    )


# ==============================================================================
# 6-7. ICE-AGE MEGAFAUNA (Bootherium Helmeted Muskox, Woolly Rhinoceros)
# ==============================================================================

def build_bootherium(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.24, 0.18, 0.14), "back": (0.14, 0.10, 0.08), "belly": (0.38, 0.30, 0.24),
        "accent": (0.58, 0.50, 0.40), "dark": (0.09, 0.08, 0.07), "bone": (0.82, 0.76, 0.62),
        "nose": (0.14, 0.11, 0.10), "inner_ear": (0.44, 0.34, 0.28), "brow": (0.14, 0.10, 0.08), "eye": (0.86, 0.64, 0.16),
    }

    def details(fm: fv2.FaunaMesh):
        # Shaggy saddle + heavy Helmeted Muskox forehead boss & sweeping hooks!
        fm.sculpt_tube([(0.0, 1.08, 1.38, 0.20, 0.11), (0.0, 1.22, 1.36, 0.18, 0.10)], "bone", [{"Head": 1.0}] * 2, segs=8)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.14, 1.16, 1.34), (sx * 0.36, 1.18, 1.10), (sx * 0.46, 1.34, 1.24)], [0.068, 0.048, 0.012], "bone", "Head", segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "Bootherium", palette,
        hip_z=1.08, chest_z=1.22,
        neck_base=(0.0, 0.68, 1.24), head_base=(0.0, 1.12, 1.26), muzzle=(0.0, 1.54, 1.10),
        jaw_head=(0.0, 1.16, 1.10), jaw_tail=(0.0, 1.48, 1.02),
        ear_base=(0.18, 1.06, 1.32), ear_tip=(0.28, 1.02, 1.36),
        tail_pts=[(0.0, -0.92, 1.06), (0.0, -1.04, 0.90)],
        fore_pts=[(0.32, 0.58, 1.06), (0.34, 0.56, 0.56), (0.34, 0.58, 0.22), (0.34, 0.60, 0.0)],
        hind_pts=[(0.32, -0.66, 1.04), (0.34, -0.54, 0.56), (0.34, -0.68, 0.22), (0.34, -0.64, 0.0)],
        body_stations=[(0.0, -0.94, 1.08, 0.30, 0.36), (0.0, -0.40, 1.16, 0.46, 0.52), (0.0, 0.28, 1.26, 0.48, 0.56), (0.0, 0.76, 1.28, 0.38, 0.44), (0.0, 1.14, 1.26, 0.24, 0.24), (0.0, 1.54, 1.10, 0.14, 0.13)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.75, "Neck": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.20, 0.13, 0.095, 0.12), hind_radii=(0.22, 0.14, 0.098, 0.125),
        foot_style="hoof", ear_width=0.055, eye_pos=(0.18, 1.28, 1.26), eye_radius=0.032,
        tail_radii=[0.08, 0.05], tail_mat="back", detail_fn=details,
        gait_opts={"walk_amp": 0.36, "run_amp": 0.64, "heavy": True, "gallop": True},
        sig_clip=("HornCharge", 26, _low_loom_ram(1.05)),
        death_opts={"body_z": 0.96, "half_width": 0.58, "leg_len": 1.04}, max_foot_z=0.56,
    )


def build_woolly_rhinoceros(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.44, 0.28, 0.18), "back": (0.26, 0.16, 0.10), "belly": (0.58, 0.42, 0.28),
        "accent": (0.54, 0.36, 0.22), "dark": (0.12, 0.10, 0.09), "bone": (0.86, 0.80, 0.66),
        "nose": (0.24, 0.18, 0.14), "inner_ear": (0.50, 0.34, 0.26), "brow": (0.22, 0.14, 0.10), "eye": (0.20, 0.14, 0.09),
    }

    def details(fm: fv2.FaunaMesh):
        # Massive shoulder hump + ICONIC huge sweeping Woolly Rhino front horn + secondary horn!
        fm.sculpt_tube([(0.0, 0.18, 1.66, 0.32, 0.28), (0.0, 0.72, 1.72, 0.30, 0.28)], "back", [{"Body": 0.3, "Chest": 0.7}, {"Chest": 1.0}], segs=10)
        fm.sculpt_curved_horn([(0.0, 1.84, 1.12), (0.0, 2.02, 1.64), (0.0, 1.94, 2.18)], [0.115, 0.078, 0.014], "bone", "Head", segs=7)
        fm.sculpt_curved_horn([(0.0, 1.54, 1.24), (0.0, 1.58, 1.54)], [0.082, 0.018], "bone", "Head", segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "WoollyRhino", palette,
        hip_z=1.18, chest_z=1.34,
        neck_base=(0.0, 0.84, 1.32), head_base=(0.0, 1.32, 1.24), muzzle=(0.0, 1.96, 1.06),
        jaw_head=(0.0, 1.36, 1.06), jaw_tail=(0.0, 1.86, 0.96),
        ear_base=(0.20, 1.24, 1.38), ear_tip=(0.30, 1.20, 1.50),
        tail_pts=[(0.0, -1.06, 1.18), (0.0, -1.24, 0.88), (0.0, -1.28, 0.58)],
        fore_pts=[(0.40, 0.68, 1.14), (0.42, 0.68, 0.60), (0.42, 0.70, 0.24), (0.42, 0.72, 0.0)],
        hind_pts=[(0.40, -0.78, 1.16), (0.42, -0.66, 0.62), (0.42, -0.80, 0.24), (0.42, -0.76, 0.0)],
        body_stations=[(0.0, -1.08, 1.18, 0.34, 0.40), (0.0, -0.48, 1.28, 0.54, 0.58), (0.0, 0.26, 1.38, 0.58, 0.62), (0.0, 0.86, 1.36, 0.46, 0.50), (0.0, 1.34, 1.24, 0.30, 0.28), (0.0, 1.96, 1.06, 0.18, 0.16)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.75, "Neck": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.24, 0.17, 0.13, 0.16), hind_radii=(0.26, 0.18, 0.135, 0.165),
        foot_style="column", ear_width=0.06, eye_pos=(0.22, 1.52, 1.24), eye_radius=0.036,
        tail_radii=[0.08, 0.055, 0.04], tail_mat="back", detail_fn=details,
        gait_opts={"walk_amp": 0.34, "run_amp": 0.60, "heavy": True, "gallop": False},
        sig_clip=("HornCharge", 28, _low_loom_ram(1.15)),
        death_opts={"body_z": 1.08, "half_width": 0.66, "leg_len": 1.14}, max_foot_z=0.60,
    )


# ==============================================================================
# 5, 8-10, 14-15. POLAR DINOSAURS (Leaellynasaura, Edmontosaurus, Pachyrhinosaurus, Scolosaurus, Cryolophosaurus, Nanuqsaurus)
# ==============================================================================

def build_leaellynasaura(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 0.72
    palette = {
        "coat": (0.76, 0.78, 0.82), "back": (0.44, 0.50, 0.58), "belly": (0.94, 0.94, 0.96),
        "accent": (0.58, 0.66, 0.76), "dark": (0.16, 0.18, 0.20), "bone": (0.86, 0.84, 0.76), "eye": (0.14, 0.12, 0.14),
    }
    mats = fv2.build_fauna_materials(palette)
    hip_z = 0.74 * sc
    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.78 * sc,
        neck_pts=[(0.0, 0.34 * sc, hip_z + 0.06 * sc), (0.0, 0.64 * sc, 1.08 * sc), (0.0, 0.94 * sc, 1.04 * sc)],
        jaw_pts=((0.0, 0.66 * sc, 1.00 * sc), (0.0, 0.90 * sc, 0.98 * sc)),
        # Iconic extra-long feathered Leaellynasaura tail!
        tail_pts=[(0.0, -0.38 * sc, hip_z), (0.0, -1.16 * sc, hip_z + 0.04 * sc), (0.0, -1.96 * sc, hip_z + 0.06 * sc), (0.0, -2.74 * sc, hip_z + 0.04 * sc)],
        arm_pts=((0.16 * sc, 0.30 * sc, hip_z - 0.02 * sc), (0.18 * sc, 0.44 * sc, hip_z - 0.16 * sc)),
        leg_pts=[(0.16 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.17 * sc, 0.12 * sc, hip_z * 0.54), (0.17 * sc, -0.08 * sc, hip_z * 0.22), (0.17 * sc, 0.05 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig("Leaellynasaura", bones)
    fm = fv2.FaunaMesh(mats)
    st = [(0.0, -0.40 * sc, hip_z, 0.15 * sc, 0.17 * sc), (0.0, -0.08 * sc, hip_z + 0.04 * sc, 0.21 * sc, 0.23 * sc), (0.0, 0.22 * sc, hip_z + 0.06 * sc, 0.19 * sc, 0.21 * sc), (0.0, 0.44 * sc, 0.94 * sc, 0.10 * sc, 0.11 * sc), (0.0, 0.66 * sc, 1.08 * sc, 0.11 * sc, 0.11 * sc), (0.0, 0.94 * sc, 1.04 * sc, 0.055 * sc, 0.055 * sc)]
    fm.sculpt_tube(st, "coat", [{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}], segs=11, mat_top="back", mat_bot="belly")
    fm.sculpt_tube([(0.0, 0.66 * sc, 1.00 * sc, 0.07 * sc, 0.04 * sc), (0.0, 0.90 * sc, 0.98 * sc, 0.04 * sc, 0.028 * sc)], "belly", [{"Jaw": 1.0}] * 2, segs=6)
    fm.sculpt_tube([(0.0, -0.38 * sc, hip_z, 0.13 * sc, 0.14 * sc), (0.0, -1.16 * sc, hip_z + 0.04 * sc, 0.095 * sc, 0.10 * sc), (0.0, -1.96 * sc, hip_z + 0.06 * sc, 0.070 * sc, 0.072 * sc), (0.0, -2.74 * sc, hip_z + 0.04 * sc, 0.032 * sc, 0.032 * sc)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        # Big polar-winter dark eyes!
        fm.sculpt_eye((sx * 0.095 * sc, 0.74 * sc, 1.11 * sc), 0.042 * sc, sx, "eye", "glint", "brow", "Head", brow=False)
        fm.sculpt_tube([(sx * 0.16 * sc, 0.30 * sc, hip_z - 0.02 * sc, 0.042 * sc, 0.046 * sc), (sx * 0.18 * sc, 0.44 * sc, hip_z - 0.16 * sc, 0.026 * sc, 0.030 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 2, segs=5)
        fm.sculpt_limb((sx * 0.16 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.17 * sc, 0.12 * sc, hip_z * 0.54), (sx * 0.17 * sc, -0.08 * sc, hip_z * 0.22), (sx * 0.17 * sc, 0.05 * sc, 0.03 * sc), (0.12 * sc, 0.068 * sc, 0.044 * sc, 0.058 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")
    mesh_obj = fm.build_skinned_mesh("LeaellynasauraMesh", rig, max_ao_dist=0.55 * sc, ground_ao_height=0.22 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.22 * sc, 0.44 * sc, 0.22 * sc)),
        ("HitZone_Head", "Head", (0.0, 0.78 * sc, 1.06 * sc), (0.14 * sc, 0.20 * sc, 0.14 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.17 * sc, 0.0, hip_z * 0.5), (0.10 * sc, 0.14 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.17 * sc, 0.0, hip_z * 0.5), (0.10 * sc, 0.14 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.17 * sc, 0.36 * sc, hip_z - 0.08 * sc), (0.06 * sc, 0.10 * sc, 0.10 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.17 * sc, 0.36 * sc, hip_z - 0.08 * sc), (0.06 * sc, 0.10 * sc, 0.10 * sc)),
    ])
    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=0.17 * sc)
    fv2.add_action(rig, "Idle", 52, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 26, s_walk, loop=True)
    fv2.add_action(rig, "Run", 16, s_run, loop=True)
    fv2.add_action(rig, "Attack", 22, _low_loom_ram(0.7), loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 30, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "leaellynasaura", max_foot_z=0.38)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "Hit", "Death"])


def build_edmontosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.42, 0.48, 0.44), "back": (0.24, 0.30, 0.28), "belly": (0.76, 0.78, 0.70),
        "accent": (0.76, 0.36, 0.22), "dark": (0.14, 0.15, 0.15), "bone": (0.86, 0.82, 0.68),
        "nose": (0.26, 0.30, 0.28), "inner_ear": (0.34, 0.38, 0.36), "brow": (0.20, 0.24, 0.22), "eye": (0.90, 0.68, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Signature Edmontosaurus fleshy cranial comb + broad duck-bill snout!
        fm.sculpt_tube([(0.0, 1.32, 1.66, 0.055, 0.12), (0.0, 1.50, 1.64, 0.048, 0.10)], "accent", [{"Head": 1.0}] * 2, segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "Edmontosaurus", palette,
        hip_z=1.32, chest_z=1.22,
        neck_base=(0.0, 0.82, 1.26), head_base=(0.0, 1.38, 1.58), muzzle=(0.0, 2.02, 1.44),
        jaw_head=(0.0, 1.42, 1.44), jaw_tail=(0.0, 1.94, 1.34),
        ear_base=(0.15, 1.36, 1.60), ear_tip=(0.19, 1.32, 1.62),
        tail_pts=[(0.0, -1.04, 1.32), (0.0, -1.86, 1.20), (0.0, -2.68, 1.06), (0.0, -3.40, 0.92)],
        fore_pts=[(0.34, 0.72, 1.08), (0.36, 0.68, 0.60), (0.36, 0.72, 0.24), (0.36, 0.76, 0.0)],
        hind_pts=[(0.38, -0.66, 1.28), (0.40, -0.44, 0.72), (0.40, -0.74, 0.28), (0.40, -0.60, 0.0)],
        body_stations=[(0.0, -1.08, 1.32, 0.32, 0.38), (0.0, -0.58, 1.38, 0.50, 0.56), (0.0, 0.0, 1.34, 0.52, 0.58), (0.0, 0.54, 1.26, 0.42, 0.48), (0.0, 0.96, 1.34, 0.28, 0.32), (0.0, 1.42, 1.58, 0.19, 0.20), (0.0, 2.02, 1.44, 0.15, 0.11)],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.55, "Chest": 0.45}, {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.17, 0.115, 0.085, 0.11), hind_radii=(0.27, 0.165, 0.11, 0.135),
        foot_style="hoof", ear_width=0.04, eye_pos=(0.16, 1.56, 1.60), eye_radius=0.042,
        tail_radii=[0.32, 0.22, 0.14, 0.07], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.34, "run_amp": 0.58, "heavy": True, "gallop": False},
        sig_clip=("Attack", 28, _low_loom_ram(1.15)),
        death_opts={"body_z": 1.18, "half_width": 0.62, "leg_len": 1.24}, max_foot_z=0.62,
    )


def build_pachyrhinosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.50, 0.54), "back": (0.28, 0.30, 0.34), "belly": (0.76, 0.78, 0.80),
        "accent": (0.68, 0.38, 0.24), "dark": (0.14, 0.15, 0.16), "bone": (0.88, 0.84, 0.72),
        "nose": (0.30, 0.30, 0.32), "inner_ear": (0.42, 0.44, 0.46), "brow": (0.24, 0.26, 0.28), "eye": (0.92, 0.70, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Pachyrhinosaurus thick bony nasal boss (embedded solidly!) + broad frill + deeply anchored top horns!
        fm.sculpt_tube([(0.0, 1.56, 1.26, 0.18, 0.15), (0.0, 1.80, 1.20, 0.22, 0.16), (0.0, 1.94, 1.12, 0.14, 0.11)], "bone", [{"Head": 1.0}] * 3, segs=9)
        fm.sculpt_tube([(0.0, 1.08, 1.54, 0.62, 0.44), (0.0, 1.20, 1.46, 0.66, 0.48), (0.0, 1.30, 1.36, 0.46, 0.36)], "accent", [{"Head": 1.0}] * 3, segs=12)
        for sx in (-1.0, 1.0):
            # Pair of prominent curved upper frill horns, deeply anchored inside the frill core!
            for ang, r_base, sp_len in [(0.34, 0.064, 0.46), (0.86, 0.052, 0.32)]:
                sa, ca = math.sin(ang), math.cos(ang)
                p0 = (sx * sa * 0.42, 1.18, 1.46 + ca * 0.30)
                p1 = (sx * sa * 0.62, 1.09, 1.52 + ca * 0.44)
                p2 = (sx * sa * (0.62 + sp_len), 0.96, 1.52 + ca * (0.44 + sp_len))
                fm.sculpt_curved_horn([p0, p1, p2], [r_base, r_base * 0.72, 0.012], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "Pachyrhinosaurus", palette,
        hip_z=1.08, chest_z=1.06,
        neck_base=(0.0, 0.74, 1.08), head_base=(0.0, 1.18, 1.16), muzzle=(0.0, 1.90, 1.02),
        jaw_head=(0.0, 1.22, 0.98), jaw_tail=(0.0, 1.78, 0.90),
        ear_base=(0.24, 1.14, 1.20), ear_tip=(0.30, 1.10, 1.22),
        tail_pts=[(0.0, -0.96, 1.04), (0.0, -1.52, 0.84), (0.0, -2.04, 0.64)],
        fore_pts=[(0.42, 0.64, 0.96), (0.44, 0.62, 0.52), (0.44, 0.66, 0.22), (0.44, 0.68, 0.0)],
        hind_pts=[(0.44, -0.68, 1.06), (0.46, -0.56, 0.58), (0.46, -0.70, 0.24), (0.46, -0.64, 0.0)],
        body_stations=[(0.0, -0.98, 1.06, 0.34, 0.38), (0.0, -0.46, 1.14, 0.56, 0.58), (0.0, 0.22, 1.12, 0.56, 0.58), (0.0, 0.78, 1.10, 0.42, 0.44), (0.0, 1.26, 1.16, 0.30, 0.28), (0.0, 1.90, 1.02, 0.17, 0.18)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.22, 0.16, 0.13, 0.16), hind_radii=(0.26, 0.18, 0.14, 0.17),
        foot_style="column", ear_width=0.04, eye_pos=(0.24, 1.44, 1.22), eye_radius=0.044,
        tail_radii=[0.24, 0.15, 0.06], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.34, "run_amp": 0.58, "heavy": True, "gallop": False},
        sig_clip=("HornCharge", 28, _low_loom_ram(1.1)),
        death_opts={"body_z": 1.02, "half_width": 0.58, "leg_len": 1.00}, max_foot_z=0.58,
    )


def build_scolosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.44, 0.48, 0.52), "back": (0.26, 0.30, 0.34), "belly": (0.74, 0.76, 0.78),
        "accent": (0.64, 0.68, 0.72), "dark": (0.14, 0.15, 0.16), "bone": (0.88, 0.86, 0.78),
        "nose": (0.24, 0.26, 0.28), "inner_ear": (0.34, 0.36, 0.38), "brow": (0.20, 0.22, 0.24), "eye": (0.90, 0.66, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Broad slate-frost armored carapace + deeply anchored lateral osteoderm spikes + bony tail club!
        fm.sculpt_tube([(0.0, -1.00, 0.70, 0.46, 0.22), (0.0, -0.42, 0.84, 0.82, 0.40), (0.0, 0.22, 0.84, 0.80, 0.38), (0.0, 0.78, 0.72, 0.52, 0.24)], "back", [{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Body": 0.2}, {"Chest": 1.0}], segs=14, mat_top="back", mat_bot="belly")
        for sx in (-1.0, 1.0):
            for sy, mx, b in [(0.62, 0.42, "Chest"), (0.22, 0.68, "Chest"), (-0.22, 0.70, "Body"), (-0.64, 0.58, "Body")]:
                fm.sculpt_curved_horn([(sx * mx, sy, 0.72), (sx * (mx + 0.34), sy - 0.08, 0.76)], [0.082, 0.015], "bone", b, segs=5)
            fm.sculpt_curved_horn([(sx * 0.18, 1.26, 0.76), (sx * 0.38, 1.16, 0.84)], [0.065, 0.014], "bone", "Head", segs=5)
        fm.sculpt_tube([(0.0, -2.18, 0.54, 0.14, 0.12), (0.0, -2.44, 0.54, 0.34, 0.22), (0.0, -2.72, 0.54, 0.26, 0.18), (0.0, -2.86, 0.54, 0.12, 0.10)], "bone", [{"Tail3": 1.0}] * 4, segs=10)

    def sample_tail_sweep(t: float):
        w = math.sin(t * math.tau)
        return {"Body": (0.0, 0.0, -0.22 * w), "Tail": (0.0, 0.0, 0.65 * w), "Tail2": (0.0, 0.0, 0.82 * w), "Tail3": (0.0, 0.0, 0.90 * w)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Scolosaurus", palette,
        hip_z=0.66, chest_z=0.66,
        neck_base=(0.0, 0.80, 0.66), head_base=(0.0, 1.20, 0.70), muzzle=(0.0, 1.66, 0.62),
        jaw_head=(0.0, 1.24, 0.58), jaw_tail=(0.0, 1.58, 0.54),
        ear_base=(0.22, 1.20, 0.74), ear_tip=(0.28, 1.16, 0.76),
        tail_pts=[(0.0, -1.00, 0.66), (0.0, -1.52, 0.60), (0.0, -2.06, 0.56), (0.0, -2.58, 0.54)],
        fore_pts=[(0.52, 0.60, 0.58), (0.54, 0.58, 0.30), (0.54, 0.62, 0.13), (0.54, 0.66, 0.0)],
        hind_pts=[(0.54, -0.66, 0.62), (0.56, -0.56, 0.32), (0.56, -0.66, 0.13), (0.56, -0.60, 0.0)],
        body_stations=[(0.0, -0.82, 0.66, 0.42, 0.26), (0.0, 0.0, 0.68, 0.54, 0.30), (0.0, 0.82, 0.66, 0.30, 0.20), (0.0, 1.26, 0.70, 0.26, 0.19), (0.0, 1.66, 0.62, 0.15, 0.12)],
        body_weights=[{"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.19, 0.145, 0.115, 0.145), hind_radii=(0.21, 0.155, 0.125, 0.155),
        foot_style="column", ear_width=0.04, eye_pos=(0.22, 1.38, 0.72), eye_radius=0.036,
        tail_radii=[0.19, 0.135, 0.095, 0.085], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.30, "run_amp": 0.48, "heavy": True, "gallop": False},
        sig_clip=("FrontRam", 26, _low_loom_ram(0.9)), extra_clips=[("TailSweep", 28, sample_tail_sweep)],
        death_opts={"body_z": 0.26, "half_width": 0.80, "leg_len": 0.58, "low_crawler": True}, max_foot_z=0.40,
    )


def _build_polar_theropod(out_path: Path, name: str, palette: dict, sc: float, detail_fn=None, max_foot_z: float = 0.58) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    hip_z = 0.86 * sc
    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.94 * sc,
        neck_pts=[(0.0, 0.42 * sc, hip_z + 0.06 * sc), (0.0, 0.80 * sc, 1.20 * sc), (0.0, 1.34 * sc, 1.16 * sc)],
        jaw_pts=((0.0, 0.84 * sc, 1.08 * sc), (0.0, 1.28 * sc, 1.06 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z), (0.0, -1.06 * sc, hip_z + 0.04 * sc), (0.0, -1.68 * sc, hip_z + 0.05 * sc), (0.0, -2.26 * sc, hip_z + 0.03 * sc)],
        arm_pts=((0.20 * sc, 0.38 * sc, hip_z - 0.02 * sc), (0.23 * sc, 0.54 * sc, hip_z - 0.20 * sc)),
        leg_pts=[(0.20 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.21 * sc, 0.14 * sc, hip_z * 0.56), (0.21 * sc, -0.10 * sc, hip_z * 0.24), (0.21 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig(name, bones)
    fm = fv2.FaunaMesh(mats)
    rh = 0.16 * sc
    st = [(0.0, -0.48 * sc, hip_z, 0.17 * sc, 0.19 * sc), (0.0, -0.12 * sc, hip_z + 0.04 * sc, 0.25 * sc, 0.28 * sc), (0.0, 0.26 * sc, hip_z + 0.07 * sc, 0.24 * sc, 0.27 * sc), (0.0, 0.56 * sc, 1.06 * sc, 0.14 * sc, 0.16 * sc), (0.0, 0.84 * sc, 1.20 * sc, rh, rh * 1.12), (0.0, 1.12 * sc, 1.18 * sc, rh * 0.76, rh * 0.88), (0.0, 1.36 * sc, 1.16 * sc, rh * 0.48, rh * 0.52)]
    fm.sculpt_tube(st, "coat", [{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}], segs=12, ridge=0.045 * sc, mat_top="back", mat_bot="belly")
    fm.sculpt_tube([(0.0, 0.84 * sc, 1.08 * sc, rh * 0.66, rh * 0.38), (0.0, 1.30 * sc, 1.06 * sc, rh * 0.36, rh * 0.26)], "belly", [{"Jaw": 1.0}] * 2, segs=7)
    fm.sculpt_tube([(0.0, -0.44 * sc, hip_z, 0.16 * sc, 0.18 * sc), (0.0, -1.06 * sc, hip_z + 0.04 * sc, 0.105 * sc, 0.115 * sc), (0.0, -1.68 * sc, hip_z + 0.05 * sc, 0.065 * sc, 0.075 * sc), (0.0, -2.26 * sc, hip_z + 0.03 * sc, 0.028 * sc, 0.032 * sc)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rh * 0.85, 0.94 * sc, 1.24 * sc), 0.034 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        for ty in (1.02, 1.16, 1.28):
            fm.sculpt_curved_horn([(sx * rh * 0.52, ty * sc, 1.11 * sc), (sx * rh * 0.52, ty * sc, 1.01 * sc)], [0.016 * sc, 0.004 * sc], "bone", "Head", segs=4)
        fm.sculpt_tube([(sx * 0.20 * sc, 0.38 * sc, hip_z - 0.02 * sc, 0.05 * sc, 0.055 * sc), (sx * 0.23 * sc, 0.54 * sc, hip_z - 0.20 * sc, 0.032 * sc, 0.036 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 2, segs=5)
        fm.sculpt_limb((sx * 0.20 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.21 * sc, 0.14 * sc, hip_z * 0.56), (sx * 0.21 * sc, -0.10 * sc, hip_z * 0.24), (sx * 0.21 * sc, 0.06 * sc, 0.03 * sc), (0.14 * sc, 0.08 * sc, 0.052 * sc, 0.068 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")
    if detail_fn is not None:
        detail_fn(fm, sc, rh)
    mesh_obj = fm.build_skinned_mesh(f"{name}Mesh", rig, max_ao_dist=0.78 * sc, ground_ao_height=0.30 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.26 * sc, 0.56 * sc, 0.26 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.08 * sc, 1.18 * sc), (0.20 * sc, 0.34 * sc, 0.20 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.21 * sc, 0.0, hip_z * 0.5), (0.13 * sc, 0.16 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.21 * sc, 0.0, hip_z * 0.5), (0.13 * sc, 0.16 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.22 * sc, 0.46 * sc, hip_z - 0.10 * sc), (0.08 * sc, 0.12 * sc, 0.12 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.22 * sc, 0.46 * sc, hip_z - 0.10 * sc), (0.08 * sc, 0.12 * sc, 0.12 * sc)),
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

    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=0.20 * sc)
    fv2.add_action(rig, "Idle", 54, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 28, s_walk, loop=True)
    fv2.add_action(rig, "Run", 18, s_run, loop=True)
    fv2.add_action(rig, "Bite", 24, sample_low_bite, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=max_foot_z)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Bite", "Hit", "Death"])


def build_cryolophosaurus(out_path: Path) -> tuple[int, int]:
    def elvis_crest(fm: fv2.FaunaMesh, sc: float, rh: float):
        # Iconic Cryolophosaurus swept-forward transverse "Elvis" pompadour crest!
        fm.sculpt_tube([
            (0.0, 0.90 * sc, 1.30 * sc, 0.14 * sc, 0.05 * sc),
            (0.0, 0.98 * sc, 1.44 * sc, 0.19 * sc, 0.055 * sc),
            (0.0, 1.08 * sc, 1.50 * sc, 0.16 * sc, 0.03 * sc),
        ], "accent", [{"Head": 1.0}] * 3, segs=8)

    return _build_polar_theropod(out_path, "Cryolophosaurus", {
        "coat": (0.44, 0.56, 0.64), "back": (0.20, 0.28, 0.36), "belly": (0.84, 0.88, 0.90),
        "accent": (0.86, 0.32, 0.16), "dark": (0.12, 0.14, 0.16), "bone": (0.92, 0.90, 0.82), "eye": (0.96, 0.78, 0.12),
    }, sc=1.22, detail_fn=elvis_crest, max_foot_z=0.56)


def build_nanuqsaurus(out_path: Path) -> tuple[int, int]:
    def frost_mane(fm: fv2.FaunaMesh, sc: float, rh: float):
        # Polar feathered Nanuqsaurus snowy neck ruff & frosted dorsal plume!
        fm.sculpt_tube([
            (0.0, 0.24 * sc, 1.24 * sc, 0.22 * sc, 0.18 * sc),
            (0.0, 0.58 * sc, 1.24 * sc, 0.19 * sc, 0.18 * sc),
            (0.0, 0.80 * sc, 1.32 * sc, 0.16 * sc, 0.14 * sc),
        ], "belly", [{"Chest": 1.0}, {"Neck": 1.0}, {"Head": 0.7, "Neck": 0.3}], segs=9)

    return _build_polar_theropod(out_path, "Nanuqsaurus", {
        "coat": (0.34, 0.38, 0.44), "back": (0.16, 0.18, 0.22), "belly": (0.90, 0.92, 0.94),
        "accent": (0.76, 0.82, 0.88), "dark": (0.10, 0.11, 0.13), "bone": (0.92, 0.90, 0.82), "eye": (0.96, 0.72, 0.10),
    }, sc=1.38, detail_fn=frost_mane, max_foot_z=0.60)


# ==============================================================================
# 11-13. ALPINE PREDATORS (Snow Leopard, Cave Lion, Wolverine)
# ==============================================================================

def build_snow_leopard(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.82, 0.84, 0.86), "back": (0.58, 0.62, 0.66), "belly": (0.95, 0.96, 0.97),
        "accent": (0.30, 0.32, 0.36), "dark": (0.14, 0.15, 0.16), "bone": (0.94, 0.92, 0.86),
        "nose": (0.28, 0.24, 0.24), "inner_ear": (0.76, 0.66, 0.66), "brow": (0.48, 0.50, 0.54), "eye": (0.68, 0.86, 0.82),
    }

    def details(fm: fv2.FaunaMesh):
        for sx in (-1.0, 1.0):
            for sy, sz, b in [(-0.28, 0.68, "Body"), (0.04, 0.70, "Body"), (0.30, 0.70, "Chest")]:
                fm.sculpt_tube([(sx * 0.19, sy - 0.05, sz, 0.028, 0.036), (sx * 0.19, sy + 0.05, sz, 0.020, 0.028)], "accent", [{b: 1.0}] * 2, segs=5)

    def sample_snarl(t: float):
        a = math.sin(t * math.pi)
        return {"Chest": (-0.12 * a, 0.0, 0.0), "Head": (0.10 * a, 0.0, 0.0), "Jaw": (-0.52 * a, 0.0, 0.0)}, (0.0, 0.0, -0.04 * a)

    return rfv2.build_quadruped_fauna(
        out_path, "SnowLeopard", palette,
        hip_z=0.66, chest_z=0.66,
        neck_base=(0.0, 0.52, 0.68), head_base=(0.0, 0.82, 0.76), muzzle=(0.0, 1.00, 0.72),
        jaw_head=(0.0, 0.84, 0.68), jaw_tail=(0.0, 0.98, 0.66),
        ear_base=(0.08, 0.80, 0.82), ear_tip=(0.13, 0.78, 0.88),
        # Signature super-long fluffy Snow Leopard balancing tail!
        tail_pts=[(0.0, -0.60, 0.66), (0.0, -1.04, 0.52), (0.0, -1.48, 0.34), (0.0, -1.80, 0.24)],
        fore_pts=[(0.17, 0.42, 0.58), (0.18, 0.40, 0.30), (0.18, 0.44, 0.12), (0.18, 0.48, 0.0)],
        hind_pts=[(0.18, -0.46, 0.64), (0.19, -0.34, 0.36), (0.19, -0.48, 0.14), (0.19, -0.42, 0.0)],
        body_stations=[(0.0, -0.62, 0.66, 0.15, 0.17), (0.0, -0.24, 0.69, 0.20, 0.22), (0.0, 0.22, 0.70, 0.21, 0.23), (0.0, 0.58, 0.72, 0.15, 0.16), (0.0, 0.82, 0.76, 0.13, 0.13), (0.0, 1.00, 0.72, 0.072, 0.065)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.65, "Neck": 0.35}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.095, 0.065, 0.048, 0.064), hind_radii=(0.112, 0.070, 0.050, 0.066),
        foot_style="paw", ear_width=0.036, eye_pos=(0.085, 0.90, 0.78), eye_radius=0.026,
        tail_radii=[0.075, 0.080, 0.078, 0.062], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.48, "run_amp": 0.86, "heavy": False, "gallop": True},
        sig_clip=("Bite", 22, _low_loom_bite(0.85)), extra_clips=[("Snarl", 26, sample_snarl)],
        death_opts={"body_z": 0.56, "half_width": 0.28, "leg_len": 0.62}, max_foot_z=0.38,
    )


def build_cave_lion(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.70, 0.58, 0.42), "back": (0.48, 0.38, 0.26), "belly": (0.88, 0.82, 0.70),
        "accent": (0.58, 0.44, 0.28), "dark": (0.14, 0.11, 0.09), "bone": (0.94, 0.90, 0.82),
        "nose": (0.20, 0.14, 0.12), "inner_ear": (0.70, 0.56, 0.46), "brow": (0.42, 0.32, 0.20), "eye": (0.94, 0.70, 0.12),
    }

    def sample_snarl(t: float):
        a = math.sin(t * math.pi)
        return {"Chest": (-0.12 * a, 0.0, 0.0), "Head": (0.10 * a, 0.0, 0.0), "Jaw": (-0.54 * a, 0.0, 0.0)}, (0.0, 0.0, -0.05 * a)

    return rfv2.build_quadruped_fauna(
        out_path, "CaveLion", palette,
        hip_z=0.92, chest_z=0.96,
        neck_base=(0.0, 0.70, 0.98), head_base=(0.0, 1.12, 1.06), muzzle=(0.0, 1.40, 0.98),
        jaw_head=(0.0, 1.14, 0.92), jaw_tail=(0.0, 1.36, 0.88),
        ear_base=(0.12, 1.08, 1.14), ear_tip=(0.18, 1.06, 1.22),
        tail_pts=[(0.0, -0.82, 0.92), (0.0, -1.28, 0.68), (0.0, -1.66, 0.44)],
        fore_pts=[(0.24, 0.58, 0.84), (0.25, 0.56, 0.44), (0.25, 0.60, 0.18), (0.25, 0.64, 0.0)],
        hind_pts=[(0.24, -0.64, 0.88), (0.25, -0.50, 0.50), (0.25, -0.66, 0.20), (0.25, -0.60, 0.0)],
        body_stations=[(0.0, -0.84, 0.92, 0.22, 0.24), (0.0, -0.34, 0.96, 0.28, 0.32), (0.0, 0.30, 1.00, 0.32, 0.36), (0.0, 0.78, 1.02, 0.26, 0.28), (0.0, 1.12, 1.06, 0.18, 0.18), (0.0, 1.40, 0.98, 0.105, 0.095)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.65, "Neck": 0.35}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.135, 0.092, 0.068, 0.088), hind_radii=(0.155, 0.10, 0.070, 0.090),
        foot_style="paw", ear_width=0.050, eye_pos=(0.12, 1.22, 1.08), eye_radius=0.032,
        tail_radii=[0.065, 0.055, 0.068], tail_mat="dark",
        gait_opts={"walk_amp": 0.44, "run_amp": 0.78, "heavy": True, "gallop": True},
        sig_clip=("Bite", 24, _low_loom_bite(1.05)), extra_clips=[("Snarl", 26, sample_snarl)],
        death_opts={"body_z": 0.82, "half_width": 0.40, "leg_len": 0.88}, max_foot_z=0.46,
    )


def build_wolverine(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.22, 0.15, 0.11), "back": (0.14, 0.10, 0.08), "belly": (0.34, 0.24, 0.16),
        "accent": (0.76, 0.62, 0.36), "dark": (0.09, 0.07, 0.06), "bone": (0.94, 0.90, 0.82),
        "nose": (0.12, 0.10, 0.10), "inner_ear": (0.48, 0.34, 0.26), "brow": (0.64, 0.52, 0.32), "eye": (0.86, 0.60, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Wolverine golden-tan lateral flank stripe!
        for sx in (-1.0, 1.0):
            fm.sculpt_tube([(sx * 0.14, 0.26, 0.40, 0.042, 0.042), (sx * 0.17, -0.06, 0.38, 0.045, 0.045), (sx * 0.12, -0.38, 0.36, 0.040, 0.040)], "accent", [{"Chest": 1.0}, {"Body": 1.0}, {"Body": 1.0}], segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "Wolverine", palette,
        hip_z=0.36, chest_z=0.38,
        neck_base=(0.0, 0.32, 0.40), head_base=(0.0, 0.50, 0.42), muzzle=(0.0, 0.66, 0.38),
        jaw_head=(0.0, 0.52, 0.36), jaw_tail=(0.0, 0.64, 0.34),
        ear_base=(0.065, 0.48, 0.47), ear_tip=(0.10, 0.46, 0.52),
        tail_pts=[(0.0, -0.42, 0.34), (0.0, -0.62, 0.26), (0.0, -0.74, 0.18)],
        fore_pts=[(0.13, 0.26, 0.30), (0.14, 0.24, 0.16), (0.14, 0.26, 0.06), (0.14, 0.28, 0.0)],
        hind_pts=[(0.14, -0.30, 0.34), (0.15, -0.22, 0.18), (0.15, -0.32, 0.07), (0.15, -0.28, 0.0)],
        body_stations=[(0.0, -0.44, 0.36, 0.14, 0.14), (0.0, -0.10, 0.40, 0.18, 0.18), (0.0, 0.22, 0.40, 0.17, 0.17), (0.0, 0.50, 0.42, 0.11, 0.105), (0.0, 0.66, 0.38, 0.062, 0.056)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.072, 0.052, 0.040, 0.055), hind_radii=(0.082, 0.056, 0.042, 0.058),
        foot_style="paw", ear_width=0.032, eye_pos=(0.068, 0.56, 0.44), eye_radius=0.018,
        tail_radii=[0.075, 0.085, 0.055], tail_mat="dark", detail_fn=details,
        gait_opts={"walk_amp": 0.46, "run_amp": 0.80, "heavy": False, "gallop": True},
        sig_clip=("Bite", 20, _low_loom_bite(0.75)),
        death_opts={"body_z": 0.28, "half_width": 0.22, "leg_len": 0.34}, max_foot_z=0.28,
    )


# ==============================================================================
# 16-20. ALPINE BIRDS & RODENTS (Golden Eagle, Alpine Chough, Rock Ptarmigan, Giant Pika, Himalayan Marmot)
# ==============================================================================

def _build_alpine_bird(out_path: Path, rig_name: str, palette: dict, scale: float, extra_clip, comb: bool = False) -> tuple[int, int]:
    fv2.reset_scene()
    s = scale
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=s, upright=False)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)
    fm.sculpt_tube([(0.0, -0.20 * s, 0.22 * s, 0.12 * s, 0.11 * s), (0.0, -0.02 * s, 0.26 * s, 0.17 * s, 0.16 * s), (0.0, 0.16 * s, 0.30 * s, 0.15 * s, 0.15 * s), (0.0, 0.24 * s, 0.44 * s, 0.08 * s, 0.08 * s), (0.0, 0.28 * s, 0.52 * s, 0.082 * s, 0.082 * s)], "coat", [{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 0.6, "Head": 0.4}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")
    fm.sculpt_curved_horn([(0.0, 0.34 * s, 0.52 * s), (0.0, 0.44 * s, 0.49 * s)], [0.028 * s, 0.005 * s], "bone", "Head", segs=5)
    if comb:
        for sx in (-1.0, 1.0):
            fm.sculpt_tube([(sx * 0.048 * s, 0.30 * s, 0.58 * s, 0.018 * s, 0.018 * s), (sx * 0.052 * s, 0.34 * s, 0.58 * s, 0.014 * s, 0.014 * s)], "accent", [{"Head": 1.0}] * 2, segs=5)
    fm.sculpt_tube([(0.0, -0.18 * s, 0.22 * s, 0.08 * s, 0.04 * s), (0.0, -0.40 * s, 0.24 * s, 0.06 * s, 0.02 * s)], "dark", [{"Tail": 1.0}] * 2, segs=6)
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


def build_golden_eagle(out_path: Path) -> tuple[int, int]:
    def sample_soar(t: float):
        fl = math.sin(t * math.tau)
        return {"Body": (-0.14, 0.0, 0.0), "Wing.L": (0.0, -1.05 - 0.15 * fl, 0.18), "Wing.R": (0.0, 1.05 + 0.15 * fl, -0.18)}, (0.0, 0.0, 0.28)
    return _build_alpine_bird(out_path, "GoldenEagle", {
        "coat": (0.34, 0.22, 0.12), "back": (0.22, 0.14, 0.08), "belly": (0.48, 0.34, 0.18),
        "accent": (0.86, 0.66, 0.22), "dark": (0.14, 0.10, 0.07), "bone": (0.90, 0.74, 0.16), "eye": (0.94, 0.68, 0.10),
    }, scale=1.12, extra_clip=("Soar", 30, sample_soar))


def build_alpine_chough(out_path: Path) -> tuple[int, int]:
    def sample_glide(t: float):
        fl = math.sin(t * math.tau)
        return {"Body": (-0.12, 0.0, 0.0), "Wing.L": (0.0, -0.95 - 0.20 * fl, 0.16), "Wing.R": (0.0, 0.95 + 0.20 * fl, -0.16)}, (0.0, 0.0, 0.22)
    return _build_alpine_bird(out_path, "AlpineChough", {
        "coat": (0.12, 0.12, 0.14), "back": (0.08, 0.08, 0.10), "belly": (0.14, 0.14, 0.16),
        "accent": (0.86, 0.22, 0.14), "dark": (0.06, 0.06, 0.08), "bone": (0.94, 0.80, 0.12), "eye": (0.10, 0.08, 0.08),
    }, scale=0.66, extra_clip=("Glide", 26, sample_glide))


def build_rock_ptarmigan(out_path: Path) -> tuple[int, int]:
    def sample_forage(t: float):
        a = math.sin(t * math.tau)
        return {"Neck": (-0.42 * abs(a), 0.0, 0.0), "Head": (-0.32 * abs(a), 0.0, 0.16 * a)}, (0.0, 0.0, 0.0)
    return _build_alpine_bird(out_path, "RockPtarmigan", {
        "coat": (0.95, 0.96, 0.97), "back": (0.88, 0.90, 0.92), "belly": (0.98, 0.98, 0.99),
        "accent": (0.88, 0.16, 0.12), "dark": (0.10, 0.10, 0.12), "bone": (0.16, 0.16, 0.18), "eye": (0.08, 0.08, 0.09),
    }, scale=0.68, extra_clip=("Forage", 28, sample_forage), comb=True)


def build_giant_pika(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.64, 0.56, 0.44), "back": (0.44, 0.36, 0.26), "belly": (0.88, 0.84, 0.74),
        "accent": (0.74, 0.64, 0.50), "dark": (0.16, 0.13, 0.11), "bone": (0.92, 0.88, 0.80),
        "nose": (0.42, 0.30, 0.28), "inner_ear": (0.76, 0.62, 0.56), "brow": (0.40, 0.32, 0.22), "eye": (0.10, 0.08, 0.07),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "GiantPika", palette,
        hip_z=0.18, chest_z=0.19,
        neck_base=(0.0, 0.14, 0.20), head_base=(0.0, 0.24, 0.22), muzzle=(0.0, 0.33, 0.20),
        jaw_head=(0.0, 0.25, 0.18), jaw_tail=(0.0, 0.31, 0.17),
        ear_base=(0.055, 0.21, 0.26), ear_tip=(0.10, 0.19, 0.32),  # Big round pika ears!
        tail_pts=[(0.0, -0.22, 0.17), (0.0, -0.24, 0.16)],
        fore_pts=[(0.075, 0.12, 0.14), (0.075, 0.12, 0.08), (0.075, 0.13, 0.03), (0.075, 0.14, 0.0)],
        hind_pts=[(0.085, -0.14, 0.16), (0.085, -0.10, 0.09), (0.085, -0.15, 0.035), (0.085, -0.13, 0.0)],
        body_stations=[(0.0, -0.22, 0.18, 0.115, 0.115), (0.0, -0.04, 0.20, 0.14, 0.135), (0.0, 0.12, 0.20, 0.12, 0.12), (0.0, 0.24, 0.22, 0.082, 0.078), (0.0, 0.33, 0.20, 0.044, 0.040)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.038, 0.026, 0.020, 0.026), hind_radii=(0.048, 0.032, 0.024, 0.030),
        foot_style="paw", ear_width=0.044, eye_pos=(0.056, 0.27, 0.23), eye_radius=0.016,
        tail_radii=[0.022, 0.015], tail_mat="coat",
        gait_opts={"walk_amp": 0.50, "run_amp": 0.86, "heavy": False, "gallop": True},
        death_opts={"body_z": 0.13, "half_width": 0.15, "leg_len": 0.16}, max_foot_z=0.22,
    )


def build_himalayan_marmot(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.76, 0.62, 0.40), "back": (0.34, 0.24, 0.16), "belly": (0.88, 0.78, 0.58),
        "accent": (0.24, 0.18, 0.14), "dark": (0.14, 0.11, 0.09), "bone": (0.94, 0.90, 0.80),
        "nose": (0.18, 0.14, 0.12), "inner_ear": (0.64, 0.48, 0.38), "brow": (0.26, 0.18, 0.12), "eye": (0.12, 0.09, 0.08),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "HimalayanMarmot", palette,
        hip_z=0.22, chest_z=0.22,
        neck_base=(0.0, 0.20, 0.24), head_base=(0.0, 0.32, 0.26), muzzle=(0.0, 0.44, 0.24),
        jaw_head=(0.0, 0.33, 0.22), jaw_tail=(0.0, 0.42, 0.21),
        ear_base=(0.05, 0.30, 0.30), ear_tip=(0.075, 0.28, 0.33),
        tail_pts=[(0.0, -0.28, 0.20), (0.0, -0.44, 0.16), (0.0, -0.56, 0.12)],
        fore_pts=[(0.095, 0.16, 0.18), (0.095, 0.16, 0.10), (0.095, 0.17, 0.04), (0.095, 0.18, 0.0)],
        hind_pts=[(0.10, -0.18, 0.20), (0.10, -0.14, 0.11), (0.10, -0.19, 0.045), (0.10, -0.17, 0.0)],
        body_stations=[(0.0, -0.28, 0.22, 0.125, 0.125), (0.0, -0.04, 0.24, 0.16, 0.155), (0.0, 0.16, 0.24, 0.14, 0.14), (0.0, 0.32, 0.26, 0.090, 0.084), (0.0, 0.44, 0.24, 0.050, 0.044)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.048, 0.034, 0.026, 0.034), hind_radii=(0.056, 0.038, 0.028, 0.036),
        foot_style="paw", ear_width=0.024, eye_pos=(0.060, 0.36, 0.27), eye_radius=0.016,
        tail_radii=[0.052, 0.056, 0.038], tail_mat="dark",
        gait_opts={"walk_amp": 0.44, "run_amp": 0.76, "heavy": False, "gallop": True},
        death_opts={"body_z": 0.16, "half_width": 0.17, "leg_len": 0.20}, max_foot_z=0.24,
    )


BUILDERS = {
    "siberian_ibex": build_siberian_ibex,
    "himalayan_tahr": build_himalayan_tahr,
    "harrington_goat": build_harrington_goat,
    "broad_fronted_moose": build_broad_fronted_moose,
    "leaellynasaura": build_leaellynasaura,
    "bootherium": build_bootherium,
    "woolly_rhinoceros": build_woolly_rhinoceros,
    "edmontosaurus": build_edmontosaurus,
    "pachyrhinosaurus": build_pachyrhinosaurus,
    "scolosaurus": build_scolosaurus,
    "snow_leopard": build_snow_leopard,
    "cave_lion": build_cave_lion,
    "wolverine": build_wolverine,
    "cryolophosaurus": build_cryolophosaurus,
    "nanuqsaurus": build_nanuqsaurus,
    "golden_eagle": build_golden_eagle,
    "alpine_chough": build_alpine_chough,
    "rock_ptarmigan": build_rock_ptarmigan,
    "giant_pika": build_giant_pika,
    "himalayan_marmot": build_himalayan_marmot,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}
    print("=== Generating Crown Peaks Regional Fauna V2 (20 GLBs) ===")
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
