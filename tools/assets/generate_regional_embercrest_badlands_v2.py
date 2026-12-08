"""Generate Prehistoric V2 GLBs + animations for all 20 Embercrest Badlands regional fauna.

Run via:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 `
    -ScriptPath tools\\assets\\generate_regional_embercrest_badlands_v2.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prehistoric_fauna_v2 as fv2
import regional_fauna_v2 as rfv2

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = REPO_ROOT / "assets" / "models" / "wildlife" / "regional" / "embercrest_badlands"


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
# 1-2, 4, 6-7. BADLANDS UNGULATES & MEGAFAUNA (Pronghorn, Camelops, Collared Peccary, Doedicurus, Uintatherium)
# ==============================================================================

def build_pronghorn(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.78, 0.50, 0.26), "back": (0.64, 0.36, 0.16), "belly": (0.96, 0.94, 0.90),
        "accent": (0.96, 0.94, 0.90), "dark": (0.12, 0.10, 0.09), "bone": (0.14, 0.12, 0.11),
        "nose": (0.14, 0.11, 0.10), "inner_ear": (0.82, 0.66, 0.54), "brow": (0.56, 0.32, 0.14), "eye": (0.16, 0.11, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic forked black Pronghorn horns!
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.04, 0.84, 1.24), (sx * 0.08, 0.86, 1.46), (sx * 0.06, 0.78, 1.54)], [0.026, 0.020, 0.006], "bone", "Head", segs=5)
            fm.sculpt_curved_horn([(sx * 0.06, 0.85, 1.36), (sx * 0.07, 0.96, 1.42)], [0.018, 0.005], "bone", "Head", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "Pronghorn", palette,
        hip_z=0.84, chest_z=0.86,
        neck_base=(0.0, 0.44, 0.88), head_base=(0.0, 0.82, 1.22), muzzle=(0.0, 1.12, 1.12),
        jaw_head=(0.0, 0.86, 1.12), jaw_tail=(0.0, 1.06, 1.06),
        ear_base=(0.07, 0.78, 1.24), ear_tip=(0.15, 0.74, 1.36),
        tail_pts=[(0.0, -0.56, 0.84), (0.0, -0.66, 0.76)],
        fore_pts=[(0.15, 0.38, 0.76), (0.16, 0.36, 0.42), (0.16, 0.38, 0.18), (0.16, 0.40, 0.0)],
        hind_pts=[(0.16, -0.44, 0.82), (0.17, -0.34, 0.46), (0.17, -0.46, 0.18), (0.17, -0.42, 0.0)],
        body_stations=[(0.0, -0.58, 0.84, 0.14, 0.17), (0.0, -0.24, 0.88, 0.21, 0.24), (0.0, 0.20, 0.88, 0.20, 0.24), (0.0, 0.52, 0.94, 0.13, 0.17), (0.0, 0.82, 1.22, 0.092, 0.095), (0.0, 1.12, 1.12, 0.050, 0.048)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.6, "Neck": 0.4}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.078, 0.044, 0.032, 0.042), hind_radii=(0.105, 0.056, 0.035, 0.044),
        foot_style="hoof", ear_width=0.036, eye_pos=(0.078, 0.92, 1.22), eye_radius=0.024,
        tail_radii=[0.045, 0.028], tail_mat="accent", detail_fn=details,
        gait_opts={"walk_amp": 0.50, "run_amp": 0.92, "heavy": False, "gallop": True},
        sig_clip=("HeadButt", 22, _low_loom_ram(0.85)),
        death_opts={"body_z": 0.74, "half_width": 0.30, "leg_len": 0.80}, max_foot_z=0.40,
    )


def build_camelops(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.76, 0.60, 0.38), "back": (0.56, 0.42, 0.24), "belly": (0.88, 0.80, 0.62),
        "accent": (0.64, 0.48, 0.28), "dark": (0.20, 0.15, 0.11), "bone": (0.84, 0.78, 0.64),
        "nose": (0.30, 0.22, 0.16), "inner_ear": (0.76, 0.60, 0.46), "brow": (0.48, 0.34, 0.20), "eye": (0.18, 0.12, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic tall Camelops single dorsal hump!
        fm.sculpt_tube([(0.0, -0.34, 1.72, 0.24, 0.18), (0.0, 0.04, 1.94, 0.28, 0.26), (0.0, 0.40, 1.74, 0.22, 0.16)], "back", [{"Body": 0.8, "Chest": 0.2}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.8, "Body": 0.2}], segs=10)

    return rfv2.build_quadruped_fauna(
        out_path, "Camelops", palette,
        hip_z=1.32, chest_z=1.38,
        neck_base=(0.0, 0.68, 1.34), head_base=(0.0, 1.38, 1.98), muzzle=(0.0, 1.84, 1.88),
        jaw_head=(0.0, 1.42, 1.86), jaw_tail=(0.0, 1.78, 1.80),
        ear_base=(0.11, 1.34, 2.04), ear_tip=(0.18, 1.30, 2.12),
        tail_pts=[(0.0, -0.92, 1.30), (0.0, -1.06, 0.98), (0.0, -1.10, 0.68)],
        fore_pts=[(0.26, 0.58, 1.26), (0.27, 0.58, 0.68), (0.27, 0.60, 0.26), (0.27, 0.62, 0.0)],
        hind_pts=[(0.26, -0.68, 1.28), (0.27, -0.56, 0.68), (0.27, -0.70, 0.26), (0.27, -0.66, 0.0)],
        body_stations=[(0.0, -0.94, 1.32, 0.24, 0.28), (0.0, -0.40, 1.42, 0.38, 0.44), (0.0, 0.26, 1.44, 0.40, 0.46), (0.0, 0.74, 1.38, 0.22, 0.28), (0.0, 1.06, 1.62, 0.16, 0.20), (0.0, 1.38, 1.98, 0.14, 0.15), (0.0, 1.84, 1.88, 0.095, 0.090)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.5, "Neck": 0.5}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.145, 0.088, 0.065, 0.090), hind_radii=(0.17, 0.098, 0.068, 0.092),
        foot_style="column", ear_width=0.042, eye_pos=(0.12, 1.52, 1.98), eye_radius=0.032,
        tail_radii=[0.055, 0.042, 0.050], tail_mat="dark", detail_fn=details,
        gait_opts={"walk_amp": 0.40, "run_amp": 0.72, "heavy": True, "gallop": True},
        sig_clip=("Attack", 26, _low_loom_ram(1.05)),
        death_opts={"body_z": 1.20, "half_width": 0.50, "leg_len": 1.26}, max_foot_z=0.56,
    )


def build_collared_peccary(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.28, 0.26, 0.24), "back": (0.16, 0.15, 0.14), "belly": (0.44, 0.40, 0.36),
        "accent": (0.86, 0.82, 0.72), "dark": (0.10, 0.09, 0.09), "bone": (0.94, 0.90, 0.80),
        "nose": (0.36, 0.26, 0.26), "inner_ear": (0.50, 0.40, 0.36), "brow": (0.18, 0.16, 0.15), "eye": (0.16, 0.12, 0.09),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic pale cream shoulder collar ring + small sharp tusks!
        fm.sculpt_tube([(0.0, 0.24, 0.52, 0.23, 0.24), (0.0, 0.38, 0.52, 0.21, 0.22)], "accent", [{"Chest": 1.0}] * 2, segs=10)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.07, 0.80, 0.46), (sx * 0.09, 0.84, 0.36)], [0.018, 0.004], "bone", "Head", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "CollaredPeccary", palette,
        hip_z=0.48, chest_z=0.52,
        neck_base=(0.0, 0.38, 0.52), head_base=(0.0, 0.62, 0.52), muzzle=(0.0, 0.92, 0.44),
        jaw_head=(0.0, 0.64, 0.44), jaw_tail=(0.0, 0.86, 0.40),
        ear_base=(0.09, 0.60, 0.58), ear_tip=(0.14, 0.58, 0.66),
        tail_pts=[(0.0, -0.46, 0.46), (0.0, -0.52, 0.42)],
        fore_pts=[(0.14, 0.32, 0.44), (0.15, 0.30, 0.24), (0.15, 0.32, 0.10), (0.15, 0.34, 0.0)],
        hind_pts=[(0.14, -0.34, 0.46), (0.15, -0.26, 0.26), (0.15, -0.36, 0.10), (0.15, -0.32, 0.0)],
        body_stations=[(0.0, -0.48, 0.48, 0.15, 0.18), (0.0, -0.18, 0.52, 0.21, 0.24), (0.0, 0.20, 0.54, 0.22, 0.25), (0.0, 0.62, 0.52, 0.14, 0.15), (0.0, 0.92, 0.44, 0.068, 0.068)],
        body_weights=[{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.8, "Body": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.075, 0.048, 0.036, 0.045), hind_radii=(0.088, 0.052, 0.038, 0.046),
        foot_style="hoof", ear_width=0.034, eye_pos=(0.10, 0.70, 0.54), eye_radius=0.020,
        tail_radii=[0.035, 0.02], tail_mat="dark", detail_fn=details,
        gait_opts={"walk_amp": 0.46, "run_amp": 0.80, "heavy": False, "gallop": True},
        sig_clip=("FrontRam", 22, _low_loom_ram(0.8)),
        death_opts={"body_z": 0.40, "half_width": 0.26, "leg_len": 0.44}, max_foot_z=0.32,
    )


def build_doedicurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.56, 0.44, 0.30), "back": (0.38, 0.28, 0.18), "belly": (0.72, 0.62, 0.46),
        "accent": (0.68, 0.52, 0.32), "dark": (0.16, 0.13, 0.10), "bone": (0.86, 0.80, 0.64),
        "nose": (0.28, 0.22, 0.18), "inner_ear": (0.48, 0.38, 0.30), "brow": (0.32, 0.24, 0.16), "eye": (0.20, 0.14, 0.09),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic huge domed Glyptodont armored carapace + spiked mace tail-club!
        fm.sculpt_tube([(0.0, -0.96, 0.82, 0.46, 0.36), (0.0, -0.34, 1.06, 0.82, 0.64), (0.0, 0.32, 1.06, 0.80, 0.62), (0.0, 0.86, 0.82, 0.46, 0.36)], "back", [{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.75, "Body": 0.25}, {"Chest": 1.0}], segs=14, mat_top="back", mat_bot="accent")
        # Tail mace + deeply anchored spikes
        fm.sculpt_tube([(0.0, -2.06, 0.52, 0.14, 0.14), (0.0, -2.38, 0.52, 0.28, 0.24), (0.0, -2.64, 0.52, 0.16, 0.14)], "accent", [{"Tail3": 1.0}] * 3, segs=10)
        for sx in (-1.0, 1.0):
            for ty in (-2.26, -2.44):
                fm.sculpt_curved_horn([(sx * 0.16, ty, 0.54), (sx * 0.44, ty - 0.04, 0.56)], [0.055, 0.010], "bone", "Tail3", segs=4)

    def sample_tail_sweep(t: float):
        w = math.sin(t * math.tau)
        return {"Body": (0.0, 0.0, -0.22 * w), "Tail": (0.0, 0.0, 0.65 * w), "Tail2": (0.0, 0.0, 0.82 * w), "Tail3": (0.0, 0.0, 0.90 * w)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Doedicurus", palette,
        hip_z=0.66, chest_z=0.66,
        neck_base=(0.0, 0.86, 0.66), head_base=(0.0, 1.18, 0.68), muzzle=(0.0, 1.48, 0.58),
        jaw_head=(0.0, 1.20, 0.56), jaw_tail=(0.0, 1.44, 0.50),
        ear_base=(0.18, 1.16, 0.74), ear_tip=(0.24, 1.12, 0.78),
        tail_pts=[(0.0, -0.96, 0.64), (0.0, -1.46, 0.58), (0.0, -1.96, 0.54), (0.0, -2.44, 0.52)],
        fore_pts=[(0.48, 0.58, 0.58), (0.50, 0.56, 0.30), (0.50, 0.60, 0.13), (0.50, 0.64, 0.0)],
        hind_pts=[(0.50, -0.62, 0.62), (0.52, -0.52, 0.32), (0.52, -0.62, 0.13), (0.52, -0.58, 0.0)],
        body_stations=[(0.0, -0.82, 0.66, 0.42, 0.28), (0.0, 0.0, 0.68, 0.54, 0.34), (0.0, 0.84, 0.66, 0.30, 0.22), (0.0, 1.18, 0.68, 0.24, 0.20), (0.0, 1.48, 0.58, 0.14, 0.12)],
        body_weights=[{"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.20, 0.15, 0.12, 0.15), hind_radii=(0.22, 0.16, 0.13, 0.16),
        foot_style="column", ear_width=0.04, eye_pos=(0.18, 1.28, 0.70), eye_radius=0.032,
        tail_radii=[0.20, 0.15, 0.11, 0.10], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.30, "run_amp": 0.48, "heavy": True, "gallop": False},
        sig_clip=("FrontRam", 26, _low_loom_ram(0.9)), extra_clips=[("TailSweep", 28, sample_tail_sweep)],
        death_opts={"body_z": 0.26, "half_width": 0.78, "leg_len": 0.58, "low_crawler": True}, max_foot_z=0.40,
    )


def build_uintatherium(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.38, 0.30), "back": (0.30, 0.22, 0.18), "belly": (0.66, 0.56, 0.44),
        "accent": (0.60, 0.46, 0.34), "dark": (0.14, 0.12, 0.11), "bone": (0.92, 0.86, 0.72),
        "nose": (0.24, 0.18, 0.16), "inner_ear": (0.54, 0.42, 0.36), "brow": (0.26, 0.20, 0.15), "eye": (0.20, 0.14, 0.10),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Uintatherium 3 pairs of bony skull knobs (6 ossicones!) + long upper saber tusks!
        for sx in (-1.0, 1.0):
            for hy, hz, hl in [(1.34, 1.30, 0.30), (1.60, 1.24, 0.26), (1.84, 1.16, 0.16)]:
                fm.sculpt_curved_horn([(sx * 0.14, hy, hz), (sx * 0.20, hy, hz + hl)], [0.056, 0.034], "accent", "Head", segs=5)
            fm.sculpt_curved_horn([(sx * 0.12, 1.78, 1.04), (sx * 0.14, 1.82, 0.72)], [0.040, 0.008], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "Uintatherium", palette,
        hip_z=1.14, chest_z=1.22,
        neck_base=(0.0, 0.82, 1.24), head_base=(0.0, 1.28, 1.22), muzzle=(0.0, 1.96, 1.08),
        jaw_head=(0.0, 1.32, 1.04), jaw_tail=(0.0, 1.86, 0.96),
        ear_base=(0.20, 1.22, 1.32), ear_tip=(0.30, 1.18, 1.40),
        tail_pts=[(0.0, -1.04, 1.12), (0.0, -1.24, 0.84), (0.0, -1.28, 0.56)],
        fore_pts=[(0.40, 0.66, 1.10), (0.42, 0.66, 0.58), (0.42, 0.68, 0.24), (0.42, 0.70, 0.0)],
        hind_pts=[(0.40, -0.76, 1.12), (0.42, -0.64, 0.60), (0.42, -0.78, 0.24), (0.42, -0.74, 0.0)],
        body_stations=[(0.0, -1.06, 1.14, 0.34, 0.38), (0.0, -0.46, 1.22, 0.52, 0.56), (0.0, 0.26, 1.26, 0.54, 0.58), (0.0, 0.84, 1.26, 0.42, 0.46), (0.0, 1.32, 1.22, 0.28, 0.26), (0.0, 1.96, 1.08, 0.16, 0.15)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.75, "Neck": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.23, 0.16, 0.125, 0.155), hind_radii=(0.25, 0.17, 0.13, 0.16),
        foot_style="column", ear_width=0.055, eye_pos=(0.20, 1.50, 1.22), eye_radius=0.034,
        tail_radii=[0.08, 0.055, 0.04], tail_mat="back", detail_fn=details,
        gait_opts={"walk_amp": 0.34, "run_amp": 0.58, "heavy": True, "gallop": False},
        sig_clip=("HornCharge", 28, _low_loom_ram(1.1)),
        death_opts={"body_z": 1.04, "half_width": 0.62, "leg_len": 1.10}, max_foot_z=0.58,
    )


# ==============================================================================
# 3, 5, 12-14. BADLANDS DINOSAURS (Oviraptor, Protoceratops, Utahraptor, Ceratosaurus, Carnotaurus)
# ==============================================================================

def build_protoceratops(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.72, 0.58, 0.38), "back": (0.48, 0.36, 0.22), "belly": (0.88, 0.82, 0.66),
        "accent": (0.82, 0.52, 0.26), "dark": (0.16, 0.13, 0.10), "bone": (0.88, 0.82, 0.66),
        "nose": (0.36, 0.28, 0.20), "inner_ear": (0.56, 0.44, 0.32), "brow": (0.40, 0.30, 0.18), "eye": (0.90, 0.68, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Broad scalloped Protoceratops neck frill (solidly attached to skull!)
        fm.sculpt_tube([(0.0, 0.48, 0.86, 0.34, 0.26), (0.0, 0.58, 0.80, 0.36, 0.28), (0.0, 0.66, 0.72, 0.24, 0.20)], "accent", [{"Head": 1.0}] * 3, segs=12)

    return rfv2.build_quadruped_fauna(
        out_path, "Protoceratops", palette,
        hip_z=0.56, chest_z=0.54,
        neck_base=(0.0, 0.38, 0.56), head_base=(0.0, 0.62, 0.62), muzzle=(0.0, 0.98, 0.52),
        jaw_head=(0.0, 0.64, 0.50), jaw_tail=(0.0, 0.92, 0.46),
        ear_base=(0.14, 0.60, 0.64), ear_tip=(0.18, 0.58, 0.66),
        tail_pts=[(0.0, -0.52, 0.54), (0.0, -0.92, 0.44), (0.0, -1.32, 0.34)],
        fore_pts=[(0.22, 0.34, 0.50), (0.24, 0.32, 0.26), (0.24, 0.35, 0.11), (0.24, 0.36, 0.0)],
        hind_pts=[(0.24, -0.36, 0.54), (0.25, -0.28, 0.30), (0.25, -0.38, 0.12), (0.25, -0.34, 0.0)],
        body_stations=[(0.0, -0.54, 0.54, 0.18, 0.22), (0.0, -0.22, 0.58, 0.28, 0.32), (0.0, 0.16, 0.58, 0.28, 0.32), (0.0, 0.42, 0.58, 0.22, 0.24), (0.0, 0.66, 0.62, 0.18, 0.18), (0.0, 0.98, 0.52, 0.095, 0.11)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.115, 0.082, 0.065, 0.082), hind_radii=(0.14, 0.095, 0.072, 0.088),
        foot_style="column", ear_width=0.02, eye_pos=(0.14, 0.76, 0.66), eye_radius=0.028,
        tail_radii=[0.14, 0.11, 0.05], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.40, "run_amp": 0.68, "heavy": False, "gallop": False},
        sig_clip=("FrontRam", 24, _low_loom_ram(0.85)),
        death_opts={"body_z": 0.48, "half_width": 0.36, "leg_len": 0.52}, max_foot_z=0.38,
    )


def _build_badlands_theropod(out_path: Path, name: str, palette: dict, sc: float, detail_fn=None, sig_name: str = "Bite", stubby_arms: bool = False, max_foot_z: float = 0.58) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    hip_z = 0.86 * sc
    arm_reach = 0.10 if stubby_arms else 0.22
    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.94 * sc,
        neck_pts=[(0.0, 0.42 * sc, hip_z + 0.06 * sc), (0.0, 0.80 * sc, 1.20 * sc), (0.0, 1.32 * sc, 1.16 * sc)],
        jaw_pts=((0.0, 0.84 * sc, 1.08 * sc), (0.0, 1.26 * sc, 1.06 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z), (0.0, -1.06 * sc, hip_z + 0.04 * sc), (0.0, -1.68 * sc, hip_z + 0.05 * sc), (0.0, -2.26 * sc, hip_z + 0.03 * sc)],
        arm_pts=((0.20 * sc, 0.38 * sc, hip_z - 0.02 * sc), (0.22 * sc, (0.38 + arm_reach) * sc, hip_z - arm_reach * sc)),
        leg_pts=[(0.20 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.21 * sc, 0.14 * sc, hip_z * 0.56), (0.21 * sc, -0.10 * sc, hip_z * 0.24), (0.21 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig(name, bones)
    fm = fv2.FaunaMesh(mats)
    rh = 0.16 * sc
    st = [(0.0, -0.48 * sc, hip_z, 0.17 * sc, 0.19 * sc), (0.0, -0.12 * sc, hip_z + 0.04 * sc, 0.25 * sc, 0.28 * sc), (0.0, 0.26 * sc, hip_z + 0.07 * sc, 0.24 * sc, 0.27 * sc), (0.0, 0.56 * sc, 1.06 * sc, 0.14 * sc, 0.16 * sc), (0.0, 0.84 * sc, 1.20 * sc, rh, rh * 1.14), (0.0, 1.12 * sc, 1.18 * sc, rh * 0.78, rh * 0.90), (0.0, 1.34 * sc, 1.16 * sc, rh * 0.50, rh * 0.56)]
    fm.sculpt_tube(st, "coat", [{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}], segs=12, ridge=0.045 * sc, mat_top="back", mat_bot="belly")
    fm.sculpt_tube([(0.0, 0.84 * sc, 1.08 * sc, rh * 0.66, rh * 0.38), (0.0, 1.28 * sc, 1.06 * sc, rh * 0.38, rh * 0.28)], "belly", [{"Jaw": 1.0}] * 2, segs=7)
    fm.sculpt_tube([(0.0, -0.44 * sc, hip_z, 0.16 * sc, 0.18 * sc), (0.0, -1.06 * sc, hip_z + 0.04 * sc, 0.105 * sc, 0.115 * sc), (0.0, -1.68 * sc, hip_z + 0.05 * sc, 0.065 * sc, 0.075 * sc), (0.0, -2.26 * sc, hip_z + 0.03 * sc, 0.028 * sc, 0.032 * sc)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rh * 0.85, 0.94 * sc, 1.24 * sc), 0.034 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        for ty in (1.02, 1.16, 1.26):
            fm.sculpt_curved_horn([(sx * rh * 0.52, ty * sc, 1.11 * sc), (sx * rh * 0.52, ty * sc, 1.01 * sc)], [0.016 * sc, 0.004 * sc], "bone", "Head", segs=4)
        fm.sculpt_tube([(sx * 0.20 * sc, 0.38 * sc, hip_z - 0.02 * sc, 0.048 * sc, 0.052 * sc), (sx * 0.22 * sc, (0.38 + arm_reach) * sc, hip_z - arm_reach * sc, 0.028 * sc, 0.032 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 2, segs=5)
        fm.sculpt_limb((sx * 0.20 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.21 * sc, 0.14 * sc, hip_z * 0.56), (sx * 0.21 * sc, -0.10 * sc, hip_z * 0.24), (sx * 0.21 * sc, 0.06 * sc, 0.03 * sc), (0.14 * sc, 0.08 * sc, 0.052 * sc, 0.068 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")
    if detail_fn is not None:
        detail_fn(fm, sc, rh)
    mesh_obj = fm.build_skinned_mesh(f"{name}Mesh", rig, max_ao_dist=0.78 * sc, ground_ao_height=0.30 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.26 * sc, 0.56 * sc, 0.26 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.08 * sc, 1.18 * sc), (0.20 * sc, 0.34 * sc, 0.20 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.21 * sc, 0.0, hip_z * 0.5), (0.13 * sc, 0.16 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.21 * sc, 0.0, hip_z * 0.5), (0.13 * sc, 0.16 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.22 * sc, 0.44 * sc, hip_z - 0.10 * sc), (0.08 * sc, 0.12 * sc, 0.12 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.22 * sc, 0.44 * sc, hip_z - 0.10 * sc), (0.08 * sc, 0.12 * sc, 0.12 * sc)),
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
    fv2.add_action(rig, sig_name, 24, sample_low_bite, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=max_foot_z)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", sig_name, "Hit", "Death"])


def build_oviraptor(out_path: Path) -> tuple[int, int]:
    def crest_fan(fm: fv2.FaunaMesh, sc: float, rh: float):
        # Iconic Oviraptor rounded helmet crest + feathered tail fan!
        fm.sculpt_tube([(0.0, 0.88 * sc, 1.32 * sc, 0.06 * sc, 0.14 * sc), (0.0, 1.10 * sc, 1.38 * sc, 0.05 * sc, 0.18 * sc), (0.0, 1.24 * sc, 1.26 * sc, 0.04 * sc, 0.09 * sc)], "accent", [{"Head": 1.0}] * 3, segs=7)
        fm.sculpt_tube([(0.0, -1.78 * sc, 0.90 * sc, 0.14 * sc, 0.04 * sc), (0.0, -2.28 * sc, 0.89 * sc, 0.24 * sc, 0.03 * sc)], "accent", [{"Tail3": 1.0}] * 2, segs=6)

    return _build_badlands_theropod(out_path, "Oviraptor", {
        "coat": (0.72, 0.44, 0.22), "back": (0.38, 0.20, 0.12), "belly": (0.88, 0.80, 0.62),
        "accent": (0.88, 0.28, 0.14), "dark": (0.14, 0.11, 0.09), "bone": (0.86, 0.78, 0.60), "eye": (0.96, 0.76, 0.12),
    }, sc=0.76, detail_fn=crest_fan, sig_name="BeakStrike", max_foot_z=0.40)


def build_utahraptor(out_path: Path) -> tuple[int, int]:
    def raptor_features(fm: fv2.FaunaMesh, sc: float, rh: float):
        # Iconic Utahraptor sickle toe-claws + feathered tail fan!
        fm.sculpt_tube([(0.0, -1.76 * sc, 0.90 * sc, 0.10 * sc, 0.04 * sc), (0.0, -2.30 * sc, 0.89 * sc, 0.13 * sc, 0.03 * sc)], "accent", [{"Tail3": 1.0}] * 2, segs=6)
        for sx, side in [(1.0, "L"), (-1.0, "R")]:
            fm.sculpt_curved_horn([(sx * 0.20 * sc, 0.06 * sc, 0.038 * sc), (sx * 0.175 * sc, 0.19 * sc, 0.105 * sc), (sx * 0.175 * sc, 0.22 * sc, 0.022 * sc)], [0.026 * sc, 0.017 * sc, 0.004 * sc], "bone", f"FootHind.{side}", segs=5)

    return _build_badlands_theropod(out_path, "Utahraptor", {
        "coat": (0.54, 0.36, 0.22), "back": (0.24, 0.16, 0.12), "belly": (0.84, 0.76, 0.60),
        "accent": (0.82, 0.42, 0.14), "dark": (0.12, 0.10, 0.09), "bone": (0.94, 0.90, 0.80), "eye": (0.96, 0.74, 0.08),
    }, sc=1.18, detail_fn=raptor_features, max_foot_z=0.54)


def build_ceratosaurus(out_path: Path) -> tuple[int, int]:
    def nasal_horn(fm: fv2.FaunaMesh, sc: float, rh: float):
        # Iconic Ceratosaurus prominent nasal blade horn + paired brow horns!
        fm.sculpt_curved_horn([(0.0, 1.16 * sc, 1.24 * sc), (0.0, 1.24 * sc, 1.46 * sc)], [0.048 * sc, 0.010 * sc], "accent", "Head", segs=5)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * rh * 0.65, 0.94 * sc, 1.28 * sc), (sx * rh * 0.95, 0.96 * sc, 1.44 * sc)], [0.036 * sc, 0.008 * sc], "accent", "Head", segs=5)

    return _build_badlands_theropod(out_path, "Ceratosaurus", {
        "coat": (0.58, 0.26, 0.16), "back": (0.22, 0.12, 0.10), "belly": (0.82, 0.72, 0.54),
        "accent": (0.88, 0.32, 0.12), "dark": (0.12, 0.10, 0.09), "bone": (0.92, 0.88, 0.76), "eye": (0.96, 0.74, 0.10),
    }, sc=1.32, detail_fn=nasal_horn, max_foot_z=0.58)


def build_carnotaurus(out_path: Path) -> tuple[int, int]:
    def bull_horns(fm: fv2.FaunaMesh, sc: float, rh: float):
        # Iconic Carnotaurus twin outward-sweeping bull brow horns!
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * rh * 0.55, 0.96 * sc, 1.28 * sc), (sx * rh * 1.45, 0.98 * sc, 1.44 * sc), (sx * rh * 1.85, 0.96 * sc, 1.54 * sc)], [0.056 * sc, 0.038 * sc, 0.008 * sc], "bone", "Head", segs=5)

    return _build_badlands_theropod(out_path, "Carnotaurus", {
        "coat": (0.64, 0.24, 0.14), "back": (0.24, 0.10, 0.08), "belly": (0.82, 0.70, 0.50),
        "accent": (0.86, 0.36, 0.14), "dark": (0.12, 0.09, 0.08), "bone": (0.90, 0.84, 0.70), "eye": (0.96, 0.78, 0.08),
    }, sc=1.44, detail_fn=bull_horns, stubby_arms=True, max_foot_z=0.60)


# ==============================================================================
# 8-11. BADLANDS PREDATORS (Coyote, Hyaenodon, Inostrancevia, Fasolasuchus)
# ==============================================================================

def build_coyote(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.68, 0.56, 0.38), "back": (0.38, 0.30, 0.22), "belly": (0.88, 0.84, 0.74),
        "accent": (0.76, 0.60, 0.38), "dark": (0.14, 0.12, 0.10), "bone": (0.94, 0.90, 0.82),
        "nose": (0.12, 0.10, 0.10), "inner_ear": (0.74, 0.56, 0.46), "brow": (0.36, 0.28, 0.18), "eye": (0.88, 0.68, 0.14),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Coyote", palette,
        hip_z=0.56, chest_z=0.58,
        neck_base=(0.0, 0.38, 0.60), head_base=(0.0, 0.66, 0.74), muzzle=(0.0, 0.92, 0.68),
        jaw_head=(0.0, 0.68, 0.66), jaw_tail=(0.0, 0.88, 0.64),
        ear_base=(0.06, 0.62, 0.78), ear_tip=(0.12, 0.60, 0.92),
        tail_pts=[(0.0, -0.46, 0.56), (0.0, -0.72, 0.36), (0.0, -0.88, 0.18)],
        fore_pts=[(0.13, 0.32, 0.52), (0.13, 0.30, 0.28), (0.13, 0.32, 0.11), (0.13, 0.34, 0.0)],
        hind_pts=[(0.13, -0.36, 0.54), (0.14, -0.28, 0.30), (0.14, -0.38, 0.12), (0.14, -0.34, 0.0)],
        body_stations=[(0.0, -0.46, 0.56, 0.12, 0.13), (0.0, -0.16, 0.59, 0.16, 0.17), (0.0, 0.20, 0.60, 0.16, 0.18), (0.0, 0.44, 0.64, 0.12, 0.13), (0.0, 0.66, 0.74, 0.092, 0.092), (0.0, 0.92, 0.68, 0.046, 0.042)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.6, "Neck": 0.4}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.068, 0.044, 0.034, 0.044), hind_radii=(0.084, 0.050, 0.036, 0.046),
        foot_style="paw", ear_width=0.040, eye_pos=(0.064, 0.74, 0.75), eye_radius=0.020,
        tail_radii=[0.060, 0.070, 0.044], tail_mat="dark",
        gait_opts={"walk_amp": 0.50, "run_amp": 0.88, "heavy": False, "gallop": True},
        sig_clip=("Bite", 20, _low_loom_bite(0.8)),
        death_opts={"body_z": 0.48, "half_width": 0.24, "leg_len": 0.52}, max_foot_z=0.32,
    )


def build_hyaenodon(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.34, 0.22), "back": (0.24, 0.16, 0.12), "belly": (0.72, 0.62, 0.46),
        "accent": (0.64, 0.44, 0.26), "dark": (0.12, 0.10, 0.09), "bone": (0.94, 0.90, 0.82),
        "nose": (0.14, 0.11, 0.10), "inner_ear": (0.58, 0.42, 0.34), "brow": (0.24, 0.16, 0.11), "eye": (0.94, 0.64, 0.12),
    }

    def sample_snarl(t: float):
        a = math.sin(t * math.pi)
        return {"Head": (0.12 * a, 0.0, 0.0), "Jaw": (-0.58 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Hyaenodon", palette,
        hip_z=0.80, chest_z=0.88,
        neck_base=(0.0, 0.58, 0.90), head_base=(0.0, 0.98, 0.96), muzzle=(0.0, 1.44, 0.86),  # Huge oversized skull!
        jaw_head=(0.0, 1.00, 0.82), jaw_tail=(0.0, 1.40, 0.78),
        ear_base=(0.12, 0.94, 1.04), ear_tip=(0.18, 0.92, 1.14),
        tail_pts=[(0.0, -0.72, 0.80), (0.0, -1.08, 0.58), (0.0, -1.36, 0.36)],
        fore_pts=[(0.21, 0.50, 0.78), (0.22, 0.48, 0.42), (0.22, 0.52, 0.16), (0.22, 0.56, 0.0)],
        hind_pts=[(0.21, -0.56, 0.78), (0.22, -0.44, 0.44), (0.22, -0.58, 0.18), (0.22, -0.52, 0.0)],
        body_stations=[(0.0, -0.74, 0.80, 0.18, 0.21), (0.0, -0.30, 0.84, 0.25, 0.28), (0.0, 0.26, 0.88, 0.27, 0.31), (0.0, 0.64, 0.92, 0.22, 0.25), (0.0, 1.00, 0.96, 0.18, 0.19), (0.0, 1.44, 0.86, 0.105, 0.098)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.6, "Neck": 0.4}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.12, 0.078, 0.056, 0.072), hind_radii=(0.14, 0.086, 0.058, 0.074),
        foot_style="paw", ear_width=0.046, eye_pos=(0.12, 1.14, 0.99), eye_radius=0.030,
        tail_radii=[0.065, 0.055, 0.040], tail_mat="dark",
        gait_opts={"walk_amp": 0.44, "run_amp": 0.78, "heavy": True, "gallop": True},
        sig_clip=("Bite", 22, _low_loom_bite(1.0)), extra_clips=[("Snarl", 26, sample_snarl)],
        death_opts={"body_z": 0.72, "half_width": 0.36, "leg_len": 0.78}, max_foot_z=0.44,
    )


def build_inostrancevia(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.42, 0.30, 0.22), "back": (0.20, 0.14, 0.12), "belly": (0.68, 0.56, 0.42),
        "accent": (0.72, 0.32, 0.16), "dark": (0.12, 0.10, 0.09), "bone": (0.94, 0.90, 0.78),
        "nose": (0.22, 0.15, 0.13), "inner_ear": (0.34, 0.24, 0.18), "brow": (0.20, 0.13, 0.10), "eye": (0.96, 0.66, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Gorgonopsid giant saber-canines!
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.11, 1.38, 0.78), (sx * 0.12, 1.40, 0.52)], [0.034, 0.006], "bone", "Head", segs=5)

    def sample_snarl(t: float):
        a = math.sin(t * math.pi)
        return {"Head": (0.12 * a, 0.0, 0.0), "Jaw": (-0.62 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Inostrancevia", palette,
        hip_z=0.72, chest_z=0.78,
        neck_base=(0.0, 0.62, 0.80), head_base=(0.0, 1.04, 0.86), muzzle=(0.0, 1.56, 0.80),
        jaw_head=(0.0, 1.06, 0.72), jaw_tail=(0.0, 1.50, 0.70),
        ear_base=(0.14, 1.02, 0.90), ear_tip=(0.18, 1.00, 0.92),
        tail_pts=[(0.0, -0.78, 0.72), (0.0, -1.24, 0.54), (0.0, -1.66, 0.36)],
        fore_pts=[(0.26, 0.54, 0.70), (0.30, 0.52, 0.36), (0.30, 0.56, 0.14), (0.30, 0.60, 0.0)],
        hind_pts=[(0.24, -0.60, 0.70), (0.26, -0.48, 0.38), (0.26, -0.62, 0.16), (0.26, -0.56, 0.0)],
        body_stations=[(0.0, -0.80, 0.72, 0.20, 0.22), (0.0, -0.32, 0.76, 0.28, 0.30), (0.0, 0.28, 0.80, 0.32, 0.34), (0.0, 0.70, 0.84, 0.26, 0.26), (0.0, 1.08, 0.86, 0.20, 0.20), (0.0, 1.56, 0.80, 0.125, 0.115)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.65, "Neck": 0.35}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.14, 0.095, 0.072, 0.095), hind_radii=(0.15, 0.098, 0.072, 0.095),
        foot_style="paw", ear_width=0.02, eye_pos=(0.15, 1.22, 0.90), eye_radius=0.032,
        tail_radii=[0.13, 0.085, 0.045], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.44, "run_amp": 0.78, "heavy": True, "gallop": False},
        sig_clip=("Bite", 22, _low_loom_bite(1.0)), extra_clips=[("Snarl", 26, sample_snarl)],
        death_opts={"body_z": 0.64, "half_width": 0.40, "leg_len": 0.70}, max_foot_z=0.44,
    )


def build_fasolasuchus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.32, 0.20), "back": (0.24, 0.15, 0.11), "belly": (0.74, 0.64, 0.46),
        "accent": (0.76, 0.34, 0.14), "dark": (0.14, 0.11, 0.09), "bone": (0.94, 0.90, 0.78),
        "nose": (0.24, 0.16, 0.12), "inner_ear": (0.34, 0.24, 0.18), "brow": (0.22, 0.14, 0.10), "eye": (0.96, 0.68, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Armored Triassic rauisuchian dorsal osteoderm crest + deep jaw teeth!
        for sy, sz, b in [(0.40, 1.38, "Chest"), (-0.16, 1.40, "Body"), (-0.72, 1.34, "Body"), (-1.34, 1.14, "Tail")]:
            fm.sculpt_curved_horn([(0.0, sy, sz), (0.0, sy - 0.06, sz + 0.18)], [0.075, 0.015], "back", b, segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "Fasolasuchus", palette,
        hip_z=1.08, chest_z=1.08,
        neck_base=(0.0, 0.86, 1.12), head_base=(0.0, 1.38, 1.18), muzzle=(0.0, 2.24, 1.10),
        jaw_head=(0.0, 1.42, 0.98), jaw_tail=(0.0, 2.18, 0.96),
        ear_base=(0.20, 1.36, 1.22), ear_tip=(0.24, 1.34, 1.24),
        tail_pts=[(0.0, -1.04, 1.06), (0.0, -1.96, 0.86), (0.0, -2.92, 0.66), (0.0, -3.84, 0.44)],
        fore_pts=[(0.34, 0.70, 0.98), (0.36, 0.68, 0.52), (0.36, 0.72, 0.22), (0.36, 0.76, 0.0)],
        hind_pts=[(0.36, -0.76, 1.04), (0.38, -0.62, 0.56), (0.38, -0.78, 0.22), (0.38, -0.72, 0.0)],
        body_stations=[(0.0, -1.08, 1.06, 0.30, 0.34), (0.0, -0.44, 1.12, 0.44, 0.46), (0.0, 0.30, 1.12, 0.44, 0.46), (0.0, 0.92, 1.14, 0.32, 0.34), (0.0, 1.44, 1.18, 0.26, 0.28), (0.0, 2.24, 1.10, 0.15, 0.16)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.65, "Neck": 0.35}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.18, 0.12, 0.090, 0.12), hind_radii=(0.21, 0.135, 0.095, 0.125),
        foot_style="paw", ear_width=0.02, eye_pos=(0.20, 1.62, 1.24), eye_radius=0.038,
        tail_radii=[0.28, 0.19, 0.11, 0.045], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.38, "run_amp": 0.68, "heavy": True, "gallop": False},
        sig_clip=("Bite", 24, _low_loom_bite(1.15)),
        death_opts={"body_z": 0.96, "half_width": 0.52, "leg_len": 1.02}, max_foot_z=0.56,
    )


# ==============================================================================
# 15-20. BADLANDS BIRDS & REPTILES (Blackcrown, Greater Roadrunner, Desert Tortoise, Gila Monster, Sidewinder, Horned Lizard)
# ==============================================================================

def _build_badlands_bird(out_path: Path, rig_name: str, palette: dict, scale: float, extra_clip, long_tail: bool = False, crest: bool = False) -> tuple[int, int]:
    fv2.reset_scene()
    s = scale
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=s, upright=False)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)
    fm.sculpt_tube([(0.0, -0.20 * s, 0.22 * s, 0.12 * s, 0.11 * s), (0.0, -0.02 * s, 0.26 * s, 0.16 * s, 0.15 * s), (0.0, 0.16 * s, 0.30 * s, 0.14 * s, 0.14 * s), (0.0, 0.24 * s, 0.44 * s, 0.075 * s, 0.075 * s), (0.0, 0.28 * s, 0.52 * s, 0.078 * s, 0.078 * s)], "coat", [{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 0.6, "Head": 0.4}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")
    fm.sculpt_curved_horn([(0.0, 0.34 * s, 0.52 * s), (0.0, 0.48 * s, 0.49 * s)], [0.026 * s, 0.005 * s], "bone", "Head", segs=5)
    if crest:
        fm.sculpt_curved_horn([(0.0, 0.28 * s, 0.58 * s), (0.0, 0.18 * s, 0.68 * s)], [0.026 * s, 0.006 * s], "dark", "Head", segs=4)
    tail_end = -0.68 * s if long_tail else -0.42 * s
    fm.sculpt_tube([(0.0, -0.18 * s, 0.22 * s, 0.07 * s, 0.035 * s), (0.0, tail_end, 0.28 * s if long_tail else 0.24 * s, 0.05 * s, 0.02 * s)], "dark", [{"Tail": 1.0}] * 2, segs=6)
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * 0.065 * s, 0.30 * s, 0.54 * s), 0.024 * s, sx, "eye", "glint", "brow", "Head", brow=False)
        fm.sculpt_tube([(sx * 0.13 * s, 0.06 * s, 0.28 * s, 0.048 * s, 0.090 * s), (sx * 0.17 * s, -0.08 * s, 0.26 * s, 0.038 * s, 0.090 * s), (sx * 0.13 * s, -0.24 * s, 0.24 * s, 0.022 * s, 0.048 * s)], "back", [{f"Wing.{side}": 1.0}] * 3, segs=7)
        fm.sculpt_tube([(sx * 0.07 * s, 0.0, 0.18 * s, 0.030 * s, 0.030 * s), (sx * 0.07 * s, -0.02 * s, 0.08 * s, 0.016 * s, 0.016 * s), (sx * 0.07 * s, 0.02 * s, 0.01 * s, 0.028 * s, 0.014 * s)], "bone", [{f"Hind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}], segs=6, flat_bottom_z=0.0)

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


def build_blackcrown(out_path: Path) -> tuple[int, int]:
    def sample_glide(t: float):
        fl = math.sin(t * math.tau)
        return {"Body": (-0.12, 0.0, 0.0), "Wing.L": (0.0, -0.95 - 0.18 * fl, 0.16), "Wing.R": (0.0, 0.95 + 0.18 * fl, -0.16)}, (0.0, 0.0, 0.24)
    return _build_badlands_bird(out_path, "Blackcrown", {
        "coat": (0.64, 0.66, 0.70), "back": (0.12, 0.14, 0.18), "belly": (0.90, 0.90, 0.88),
        "accent": (0.86, 0.24, 0.16), "dark": (0.08, 0.09, 0.11), "bone": (0.82, 0.74, 0.24), "eye": (0.92, 0.16, 0.12),
    }, scale=0.82, extra_clip=("Glide", 28, sample_glide), crest=True)


def build_greater_roadrunner(out_path: Path) -> tuple[int, int]:
    def sample_dash(t: float):
        a = math.sin(t * math.tau * 2.0)
        return {"Body": (-0.28, 0.0, 0.0), "Hind.L": (0.70 * a, 0.0, 0.0), "Hind.R": (-0.70 * a, 0.0, 0.0), "Tail": (-0.18, 0.0, 0.14 * a)}, (0.0, 0.0, 0.04 * abs(a))
    return _build_badlands_bird(out_path, "GreaterRoadrunner", {
        "coat": (0.58, 0.46, 0.34), "back": (0.28, 0.22, 0.16), "belly": (0.88, 0.84, 0.74),
        "accent": (0.82, 0.32, 0.18), "dark": (0.14, 0.12, 0.10), "bone": (0.36, 0.32, 0.26), "eye": (0.92, 0.72, 0.14),
    }, scale=0.78, extra_clip=("Dash", 20, sample_dash), long_tail=True, crest=True)


def build_mojave_desert_tortoise(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.56, 0.48, 0.34), "back": (0.38, 0.30, 0.20), "belly": (0.74, 0.66, 0.48),
        "accent": (0.64, 0.52, 0.34), "dark": (0.18, 0.15, 0.12), "bone": (0.80, 0.74, 0.58),
        "nose": (0.36, 0.30, 0.22), "inner_ear": (0.44, 0.38, 0.28), "brow": (0.32, 0.26, 0.18), "eye": (0.16, 0.12, 0.09),
    }

    def details(fm: fv2.FaunaMesh):
        # High-domed desert tortoise carapace!
        fm.sculpt_tube([(0.0, -0.24, 0.20, 0.16, 0.11), (0.0, 0.0, 0.26, 0.24, 0.16), (0.0, 0.22, 0.20, 0.16, 0.11)], "back", [{"Body": 1.0}, {"Body": 0.6, "Chest": 0.4}, {"Chest": 1.0}], segs=12, mat_top="back", mat_bot="accent")

    return rfv2.build_quadruped_fauna(
        out_path, "DesertTortoise", palette,
        hip_z=0.14, chest_z=0.14,
        neck_base=(0.0, 0.22, 0.15), head_base=(0.0, 0.32, 0.16), muzzle=(0.0, 0.40, 0.15),
        jaw_head=(0.0, 0.32, 0.13), jaw_tail=(0.0, 0.38, 0.12),
        ear_base=(0.04, 0.31, 0.17), ear_tip=(0.05, 0.30, 0.17),
        tail_pts=[(0.0, -0.24, 0.12), (0.0, -0.32, 0.09)],
        fore_pts=[(0.15, 0.14, 0.12), (0.18, 0.15, 0.06), (0.19, 0.17, 0.025), (0.19, 0.18, 0.0)],
        hind_pts=[(0.15, -0.16, 0.12), (0.18, -0.14, 0.06), (0.19, -0.17, 0.025), (0.19, -0.15, 0.0)],
        body_stations=[(0.0, -0.20, 0.14, 0.14, 0.08), (0.0, 0.0, 0.15, 0.18, 0.10), (0.0, 0.20, 0.15, 0.12, 0.075), (0.0, 0.32, 0.16, 0.055, 0.048), (0.0, 0.40, 0.15, 0.036, 0.032)],
        body_weights=[{"Body": 1.0}, {"Body": 0.6, "Chest": 0.4}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.050, 0.042, 0.036, 0.042), hind_radii=(0.052, 0.042, 0.036, 0.042),
        foot_style="column", ear_width=0.01, eye_pos=(0.042, 0.35, 0.17), eye_radius=0.011,
        tail_radii=[0.032, 0.016], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.30, "run_amp": 0.48, "heavy": True, "gallop": False},
        death_opts={"body_z": 0.12, "half_width": 0.22, "leg_len": 0.14, "low_crawler": True}, max_foot_z=0.24,
    )


def build_gila_monster(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.12, 0.10, 0.10), "back": (0.90, 0.44, 0.12), "belly": (0.86, 0.56, 0.22),
        "accent": (0.94, 0.48, 0.12), "dark": (0.08, 0.07, 0.07), "bone": (0.86, 0.80, 0.68),
        "nose": (0.10, 0.09, 0.09), "inner_ear": (0.16, 0.14, 0.14), "brow": (0.10, 0.09, 0.09), "eye": (0.10, 0.08, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic bold orange-and-black beaded Gila Monster body bands!
        for sy, b in [(0.10, "Chest"), (-0.08, "Body"), (-0.24, "Body"), (-0.44, "Tail")]:
            fm.sculpt_tube([(0.0, sy - 0.03, 0.13, 0.105, 0.072), (0.0, sy + 0.03, 0.13, 0.105, 0.072)], "accent", [{b: 1.0}] * 2, segs=8)

    return rfv2.build_quadruped_fauna(
        out_path, "GilaMonster", palette,
        hip_z=0.12, chest_z=0.13,
        neck_base=(0.0, 0.22, 0.14), head_base=(0.0, 0.36, 0.15), muzzle=(0.0, 0.48, 0.13),
        jaw_head=(0.0, 0.36, 0.11), jaw_tail=(0.0, 0.46, 0.10),
        ear_base=(0.05, 0.35, 0.16), ear_tip=(0.06, 0.34, 0.16),
        tail_pts=[(0.0, -0.30, 0.12), (0.0, -0.50, 0.10), (0.0, -0.66, 0.08)],
        fore_pts=[(0.11, 0.16, 0.11), (0.16, 0.17, 0.06), (0.17, 0.19, 0.025), (0.18, 0.20, 0.0)],
        hind_pts=[(0.11, -0.20, 0.11), (0.16, -0.18, 0.06), (0.17, -0.21, 0.025), (0.18, -0.19, 0.0)],
        body_stations=[(0.0, -0.32, 0.12, 0.085, 0.065), (0.0, -0.06, 0.13, 0.105, 0.072), (0.0, 0.18, 0.14, 0.095, 0.068), (0.0, 0.36, 0.15, 0.068, 0.050), (0.0, 0.48, 0.13, 0.044, 0.034)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.040, 0.028, 0.022, 0.030), hind_radii=(0.044, 0.030, 0.022, 0.032),
        foot_style="paw", ear_width=0.01, eye_pos=(0.050, 0.40, 0.16), eye_radius=0.012,
        tail_radii=[0.072, 0.058, 0.034], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.42, "run_amp": 0.68, "heavy": False, "gallop": False},
        sig_clip=("Bite", 20, _low_loom_bite(0.6)),
        death_opts={"body_z": 0.13, "half_width": 0.16, "leg_len": 0.12, "low_crawler": True}, max_foot_z=0.25,
    )


def build_sidewinder(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.76, 0.64, 0.46), "back": (0.50, 0.38, 0.24), "belly": (0.90, 0.84, 0.70),
        "accent": (0.82, 0.74, 0.56), "dark": (0.20, 0.16, 0.12), "bone": (0.86, 0.80, 0.62), "eye": (0.90, 0.72, 0.18),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_snake_bones(length=1.40, n_segs=8)
    rig = fv2.build_quadruped_rig("Sidewinder", bones)
    fm = fv2.FaunaMesh(mats)
    stations = [
        (0.0, -0.82, 0.032, 0.026, 0.024),  # Rattle tip!
        (0.0, -0.62, 0.032, 0.026, 0.022),
        (0.0, -0.42, 0.038, 0.036, 0.030),
        (0.0, -0.22, 0.042, 0.044, 0.036),
        (0.0, -0.02, 0.044, 0.048, 0.038),
        (0.0, 0.20, 0.045, 0.046, 0.038),
        (0.0, 0.42, 0.052, 0.038, 0.032),
        (0.0, 0.56, 0.060, 0.034, 0.030),
        (0.0, 0.66, 0.068, 0.058, 0.040),   # Broad viper triangular head
        (0.0, 0.78, 0.062, 0.032, 0.026),
    ]
    weights = [{"Tail6": 1.0}, {"Tail5": 1.0}, {"Tail4": 1.0}, {"Tail3": 1.0}, {"Tail2": 1.0}, {"Tail": 1.0}, {"Body": 1.0}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}]
    smats = ["bone", "coat", "back", "coat", "back", "coat", "back", "coat", "back", "coat"]
    fm.sculpt_tube(stations, "coat", weights, segs=8, flat_bottom_z=0.0, station_mats=smats)
    for sx in (-1.0, 1.0):
        fm.sculpt_eye((sx * 0.042, 0.68, 0.084), 0.014, sx, "eye", "glint", "brow", "Head", brow=False)
        # Iconic Sidewinder supraocular eye-horns!
        fm.sculpt_curved_horn([(sx * 0.036, 0.68, 0.098), (sx * 0.048, 0.67, 0.132)], [0.010, 0.002], "bone", "Head", segs=4)

    mesh_obj = fm.build_skinned_mesh("SidewinderMesh", rig, max_ao_dist=0.25, ground_ao_height=0.08)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.05), (0.12, 0.60, 0.06)),
        ("HitZone_Head", "Head", (0.0, 0.68, 0.06), (0.09, 0.14, 0.06)),
    ])
    s_idle, s_slither, s_strike, s_hit, s_death = rfv2.make_snake_anims(n_tail=6)
    fv2.add_action(rig, "Idle", 48, s_idle, loop=True)
    fv2.add_action(rig, "Slither", 26, s_slither, loop=True)
    fv2.add_action(rig, "Strike", 20, s_strike, loop=False)
    fv2.add_action(rig, "Hit", 14, s_hit, loop=False)
    fv2.add_action(rig, "Death", 24, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "sidewinder", max_foot_z=0.20, low_crawler=True)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Slither-loop", "Strike", "Hit", "Death"], expected_hitzones=2)


def build_texas_horned_lizard(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.70, 0.56, 0.40), "back": (0.46, 0.34, 0.22), "belly": (0.88, 0.82, 0.70),
        "accent": (0.78, 0.64, 0.46), "dark": (0.20, 0.16, 0.12), "bone": (0.84, 0.76, 0.60),
        "nose": (0.42, 0.32, 0.24), "inner_ear": (0.54, 0.44, 0.32), "brow": (0.38, 0.28, 0.18), "eye": (0.16, 0.12, 0.09),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Horned Lizard crown of occipital head spines + lateral body fringe spines!
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.025, 0.20, 0.15), (sx * 0.055, 0.12, 0.21)], [0.016, 0.003], "bone", "Head", segs=4)
            for sy in (0.06, -0.04, -0.14):
                fm.sculpt_curved_horn([(sx * 0.14, sy, 0.10), (sx * 0.22, sy - 0.02, 0.11)], [0.014, 0.003], "bone", "Body", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "HornedLizard", palette,
        hip_z=0.10, chest_z=0.11,
        neck_base=(0.0, 0.14, 0.12), head_base=(0.0, 0.22, 0.13), muzzle=(0.0, 0.30, 0.11),
        jaw_head=(0.0, 0.22, 0.10), jaw_tail=(0.0, 0.28, 0.09),
        ear_base=(0.04, 0.21, 0.14), ear_tip=(0.05, 0.20, 0.14),
        tail_pts=[(0.0, -0.20, 0.09), (0.0, -0.34, 0.06), (0.0, -0.46, 0.04)],
        fore_pts=[(0.12, 0.10, 0.09), (0.17, 0.11, 0.05), (0.18, 0.13, 0.02), (0.19, 0.14, 0.0)],
        hind_pts=[(0.12, -0.14, 0.09), (0.17, -0.12, 0.05), (0.18, -0.15, 0.02), (0.19, -0.13, 0.0)],
        body_stations=[(0.0, -0.20, 0.10, 0.10, 0.05), (0.0, -0.04, 0.11, 0.17, 0.065), (0.0, 0.10, 0.12, 0.13, 0.060), (0.0, 0.22, 0.13, 0.065, 0.048), (0.0, 0.30, 0.11, 0.036, 0.028)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.034, 0.024, 0.018, 0.026), hind_radii=(0.038, 0.026, 0.020, 0.028),
        foot_style="paw", ear_width=0.01, eye_pos=(0.048, 0.25, 0.14), eye_radius=0.011,
        tail_radii=[0.055, 0.035, 0.016], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.44, "run_amp": 0.72, "heavy": False, "gallop": False},
        death_opts={"body_z": 0.19, "half_width": 0.18, "leg_len": 0.10, "low_crawler": True}, max_foot_z=0.24,
    )


BUILDERS = {
    "pronghorn": build_pronghorn,
    "camelops": build_camelops,
    "oviraptor": build_oviraptor,
    "collared_peccary": build_collared_peccary,
    "protoceratops": build_protoceratops,
    "doedicurus": build_doedicurus,
    "uintatherium": build_uintatherium,
    "coyote": build_coyote,
    "hyaenodon": build_hyaenodon,
    "inostrancevia": build_inostrancevia,
    "fasolasuchus": build_fasolasuchus,
    "utahraptor": build_utahraptor,
    "ceratosaurus": build_ceratosaurus,
    "carnotaurus": build_carnotaurus,
    "blackcrown": build_blackcrown,
    "greater_roadrunner": build_greater_roadrunner,
    "mojave_desert_tortoise": build_mojave_desert_tortoise,
    "gila_monster": build_gila_monster,
    "sidewinder": build_sidewinder,
    "texas_horned_lizard": build_texas_horned_lizard,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}
    print("=== Generating Embercrest Badlands Regional Fauna V2 (20 GLBs) ===")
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
