"""Generate Prehistoric V2 GLBs + animations for all 20 Siltfen Marsh regional fauna.

Run via:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 `
    -ScriptPath tools\\assets\\generate_regional_siltfen_marsh_v2.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import prehistoric_fauna_v2 as fv2
import regional_fauna_v2 as rfv2

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = REPO_ROOT / "assets" / "models" / "wildlife" / "regional" / "siltfen_marsh"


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
# 1, 4-5, 7. MARSH MAMMALS (Capybara, Moeritherium, Diprotodon, Fishing Cat)
# ==============================================================================

def build_capybara(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.50, 0.36, 0.24), "back": (0.34, 0.24, 0.16), "belly": (0.66, 0.52, 0.36),
        "accent": (0.42, 0.30, 0.20), "dark": (0.14, 0.11, 0.09), "bone": (0.90, 0.86, 0.74),
        "nose": (0.20, 0.15, 0.12), "inner_ear": (0.54, 0.40, 0.32), "brow": (0.30, 0.20, 0.14), "eye": (0.12, 0.09, 0.07),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Capybara", palette,
        hip_z=0.38, chest_z=0.40,
        neck_base=(0.0, 0.32, 0.42), head_base=(0.0, 0.50, 0.48), muzzle=(0.0, 0.76, 0.44),  # Boxy capybara snout!
        jaw_head=(0.0, 0.52, 0.40), jaw_tail=(0.0, 0.72, 0.38),
        ear_base=(0.085, 0.48, 0.56), ear_tip=(0.11, 0.46, 0.60),
        tail_pts=[(0.0, -0.44, 0.36), (0.0, -0.48, 0.34)],
        fore_pts=[(0.15, 0.26, 0.32), (0.15, 0.26, 0.18), (0.15, 0.27, 0.07), (0.15, 0.28, 0.0)],
        hind_pts=[(0.16, -0.32, 0.34), (0.16, -0.24, 0.18), (0.16, -0.34, 0.07), (0.16, -0.30, 0.0)],
        body_stations=[(0.0, -0.46, 0.38, 0.18, 0.20), (0.0, -0.14, 0.42, 0.24, 0.25), (0.0, 0.20, 0.42, 0.22, 0.24), (0.0, 0.50, 0.48, 0.13, 0.14), (0.0, 0.76, 0.44, 0.095, 0.095)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.075, 0.052, 0.038, 0.050), hind_radii=(0.092, 0.058, 0.042, 0.054),
        foot_style="paw", ear_width=0.032, eye_pos=(0.095, 0.58, 0.52), eye_radius=0.020,
        tail_radii=[0.035, 0.02], tail_mat="back",
        gait_opts={"walk_amp": 0.42, "run_amp": 0.72, "heavy": False, "gallop": True},
        death_opts={"body_z": 0.30, "half_width": 0.26, "leg_len": 0.34}, max_foot_z=0.30,
    )


def build_moeritherium(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.42, 0.38, 0.34), "back": (0.26, 0.24, 0.22), "belly": (0.60, 0.56, 0.50),
        "accent": (0.50, 0.44, 0.38), "dark": (0.14, 0.13, 0.12), "bone": (0.90, 0.86, 0.74),
        "nose": (0.24, 0.20, 0.20), "inner_ear": (0.48, 0.38, 0.36), "brow": (0.24, 0.22, 0.20), "eye": (0.18, 0.14, 0.10),
    }

    def details(fm: fv2.FaunaMesh):
        # Short proto-elephant flexible upper lip + stubby lower tusks!
        fm.sculpt_tube([(0.0, 1.24, 0.66, 0.11, 0.10), (0.0, 1.44, 0.58, 0.08, 0.07)], "coat", [{"Head": 1.0}] * 2, segs=7)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.08, 1.22, 0.58), (sx * 0.10, 1.34, 0.50)], [0.025, 0.006], "bone", "Head", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "Moeritherium", palette,
        hip_z=0.62, chest_z=0.64,
        neck_base=(0.0, 0.62, 0.66), head_base=(0.0, 0.94, 0.70), muzzle=(0.0, 1.28, 0.64),
        jaw_head=(0.0, 0.96, 0.60), jaw_tail=(0.0, 1.22, 0.56),
        ear_base=(0.14, 0.90, 0.76), ear_tip=(0.20, 0.86, 0.80),
        tail_pts=[(0.0, -0.78, 0.60), (0.0, -0.94, 0.44)],
        fore_pts=[(0.24, 0.50, 0.54), (0.25, 0.48, 0.28), (0.25, 0.50, 0.12), (0.25, 0.52, 0.0)],
        hind_pts=[(0.24, -0.56, 0.58), (0.25, -0.46, 0.30), (0.25, -0.58, 0.12), (0.25, -0.54, 0.0)],
        body_stations=[(0.0, -0.80, 0.62, 0.24, 0.26), (0.0, -0.24, 0.66, 0.34, 0.34), (0.0, 0.36, 0.66, 0.34, 0.34), (0.0, 0.94, 0.70, 0.18, 0.18), (0.0, 1.28, 0.64, 0.11, 0.10)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.14, 0.10, 0.078, 0.098), hind_radii=(0.155, 0.108, 0.082, 0.102),
        foot_style="column", ear_width=0.045, eye_pos=(0.14, 1.08, 0.72), eye_radius=0.026,
        tail_radii=[0.06, 0.035], tail_mat="back", detail_fn=details,
        gait_opts={"walk_amp": 0.38, "run_amp": 0.64, "heavy": True, "gallop": False},
        sig_clip=("FrontRam", 24, _low_loom_ram(0.9)),
        death_opts={"body_z": 0.52, "half_width": 0.38, "leg_len": 0.56}, max_foot_z=0.38,
    )


def build_diprotodon(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.52, 0.42, 0.32), "back": (0.34, 0.26, 0.18), "belly": (0.72, 0.64, 0.50),
        "accent": (0.62, 0.50, 0.36), "dark": (0.14, 0.12, 0.10), "bone": (0.90, 0.86, 0.74),
        "nose": (0.18, 0.14, 0.13), "inner_ear": (0.56, 0.44, 0.36), "brow": (0.30, 0.22, 0.16), "eye": (0.16, 0.12, 0.08),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Diprotodon", palette,
        hip_z=1.08, chest_z=1.18,
        neck_base=(0.0, 0.78, 1.20), head_base=(0.0, 1.18, 1.24), muzzle=(0.0, 1.72, 1.08),  # Giant wombat nose!
        jaw_head=(0.0, 1.20, 1.08), jaw_tail=(0.0, 1.64, 0.98),
        ear_base=(0.18, 1.12, 1.34), ear_tip=(0.26, 1.08, 1.44),
        tail_pts=[(0.0, -1.04, 1.06), (0.0, -1.16, 0.94)],
        fore_pts=[(0.38, 0.64, 1.06), (0.40, 0.62, 0.56), (0.40, 0.64, 0.22), (0.40, 0.66, 0.0)],
        hind_pts=[(0.38, -0.74, 1.06), (0.40, -0.62, 0.58), (0.40, -0.76, 0.22), (0.40, -0.72, 0.0)],
        body_stations=[(0.0, -1.06, 1.08, 0.36, 0.42), (0.0, -0.44, 1.18, 0.56, 0.60), (0.0, 0.28, 1.24, 0.58, 0.62), (0.0, 0.82, 1.24, 0.44, 0.48), (0.0, 1.22, 1.24, 0.28, 0.28), (0.0, 1.72, 1.08, 0.17, 0.16)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.75, "Neck": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.24, 0.165, 0.125, 0.155), hind_radii=(0.26, 0.175, 0.13, 0.16),
        foot_style="paw", ear_width=0.065, eye_pos=(0.20, 1.38, 1.26), eye_radius=0.032,
        tail_radii=[0.08, 0.05], tail_mat="back",
        gait_opts={"walk_amp": 0.34, "run_amp": 0.58, "heavy": True, "gallop": False},
        sig_clip=("FrontRam", 26, _low_loom_ram(1.05)),
        death_opts={"body_z": 1.00, "half_width": 0.64, "leg_len": 1.06}, max_foot_z=0.58,
    )


def build_fishing_cat(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.56, 0.52, 0.44), "back": (0.34, 0.32, 0.28), "belly": (0.86, 0.84, 0.78),
        "accent": (0.20, 0.18, 0.16), "dark": (0.12, 0.11, 0.10), "bone": (0.94, 0.90, 0.82),
        "nose": (0.32, 0.22, 0.20), "inner_ear": (0.64, 0.52, 0.46), "brow": (0.28, 0.26, 0.22), "eye": (0.72, 0.84, 0.34),
    }

    def details(fm: fv2.FaunaMesh):
        for sx in (-1.0, 1.0):
            for sy, sz, b in [(-0.18, 0.44, "Body"), (0.06, 0.46, "Body"), (0.24, 0.46, "Chest")]:
                fm.sculpt_tube([(sx * 0.14, sy - 0.04, sz, 0.022, 0.028), (sx * 0.14, sy + 0.04, sz, 0.016, 0.022)], "accent", [{b: 1.0}] * 2, segs=5)

    def sample_snarl(t: float):
        a = math.sin(t * math.pi)
        return {"Head": (0.10 * a, 0.0, 0.0), "Jaw": (-0.50 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "FishingCat", palette,
        hip_z=0.44, chest_z=0.44,
        neck_base=(0.0, 0.34, 0.46), head_base=(0.0, 0.54, 0.52), muzzle=(0.0, 0.68, 0.48),
        jaw_head=(0.0, 0.55, 0.45), jaw_tail=(0.0, 0.66, 0.44),
        ear_base=(0.06, 0.52, 0.58), ear_tip=(0.10, 0.50, 0.63),
        tail_pts=[(0.0, -0.40, 0.44), (0.0, -0.60, 0.34), (0.0, -0.74, 0.24)],
        fore_pts=[(0.12, 0.28, 0.38), (0.12, 0.26, 0.20), (0.12, 0.28, 0.08), (0.12, 0.30, 0.0)],
        hind_pts=[(0.12, -0.32, 0.42), (0.13, -0.24, 0.22), (0.13, -0.34, 0.09), (0.13, -0.30, 0.0)],
        body_stations=[(0.0, -0.42, 0.44, 0.11, 0.12), (0.0, -0.16, 0.46, 0.145, 0.16), (0.0, 0.16, 0.46, 0.15, 0.165), (0.0, 0.38, 0.48, 0.11, 0.12), (0.0, 0.54, 0.52, 0.095, 0.095), (0.0, 0.68, 0.48, 0.052, 0.048)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.65, "Neck": 0.35}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.068, 0.046, 0.034, 0.048), hind_radii=(0.080, 0.050, 0.036, 0.050),
        foot_style="paw", ear_width=0.028, eye_pos=(0.064, 0.60, 0.53), eye_radius=0.020,
        tail_radii=[0.048, 0.045, 0.034], tail_mat="dark", detail_fn=details,
        gait_opts={"walk_amp": 0.48, "run_amp": 0.84, "heavy": False, "gallop": True},
        sig_clip=("Bite", 20, _low_loom_bite(0.75)), extra_clips=[("Snarl", 24, sample_snarl)],
        death_opts={"body_z": 0.36, "half_width": 0.21, "leg_len": 0.40}, max_foot_z=0.30,
    )


# ==============================================================================
# 2-3, 6, 8-10. MARSH DINOSAURS (Corythosaurus, Ouranosaurus, Nigersaurus, Austroraptor, Suchomimus, Spinosaurus)
# ==============================================================================

def build_corythosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.46, 0.56, 0.38), "back": (0.24, 0.34, 0.22), "belly": (0.78, 0.82, 0.64),
        "accent": (0.86, 0.48, 0.18), "dark": (0.14, 0.16, 0.14), "bone": (0.88, 0.84, 0.68),
        "nose": (0.28, 0.36, 0.24), "inner_ear": (0.36, 0.44, 0.30), "brow": (0.22, 0.30, 0.18), "eye": (0.94, 0.72, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Corythosaurus tall semicircular helmet/cassowary head crest (deeply anchored in skull!)
        fm.sculpt_tube([(0.0, 1.18, 1.56, 0.055, 0.18), (0.0, 1.38, 1.72, 0.048, 0.24), (0.0, 1.56, 1.64, 0.042, 0.14)], "accent", [{"Head": 1.0}] * 3, segs=8)

    return rfv2.build_quadruped_fauna(
        out_path, "Corythosaurus", palette,
        hip_z=1.18, chest_z=1.10,
        neck_base=(0.0, 0.72, 1.14), head_base=(0.0, 1.24, 1.50), muzzle=(0.0, 1.78, 1.38),
        jaw_head=(0.0, 1.28, 1.36), jaw_tail=(0.0, 1.70, 1.28),
        ear_base=(0.14, 1.22, 1.52), ear_tip=(0.18, 1.18, 1.54),
        tail_pts=[(0.0, -0.92, 1.18), (0.0, -1.66, 1.08), (0.0, -2.40, 0.96), (0.0, -3.06, 0.84)],
        fore_pts=[(0.30, 0.66, 0.98), (0.32, 0.62, 0.54), (0.32, 0.66, 0.22), (0.32, 0.70, 0.0)],
        hind_pts=[(0.34, -0.58, 1.14), (0.36, -0.36, 0.64), (0.36, -0.66, 0.26), (0.36, -0.52, 0.0)],
        body_stations=[(0.0, -0.96, 1.18, 0.28, 0.34), (0.0, -0.52, 1.24, 0.44, 0.50), (0.0, 0.0, 1.22, 0.46, 0.52), (0.0, 0.46, 1.16, 0.36, 0.42), (0.0, 0.84, 1.24, 0.24, 0.28), (0.0, 1.30, 1.50, 0.17, 0.18), (0.0, 1.78, 1.38, 0.12, 0.10)],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.55, "Chest": 0.45}, {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.15, 0.10, 0.075, 0.095), hind_radii=(0.24, 0.145, 0.095, 0.12),
        foot_style="hoof", ear_width=0.03, eye_pos=(0.14, 1.42, 1.52), eye_radius=0.038,
        tail_radii=[0.28, 0.19, 0.12, 0.06], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.38, "run_amp": 0.66, "heavy": True, "gallop": False},
        sig_clip=("Attack", 26, _low_loom_ram(1.05)),
        death_opts={"body_z": 1.04, "half_width": 0.52, "leg_len": 1.12}, max_foot_z=0.56,
    )


def build_ouranosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.58, 0.54, 0.32), "back": (0.34, 0.32, 0.18), "belly": (0.82, 0.80, 0.60),
        "accent": (0.86, 0.46, 0.16), "dark": (0.14, 0.13, 0.11), "bone": (0.88, 0.84, 0.68),
        "nose": (0.36, 0.34, 0.20), "inner_ear": (0.44, 0.42, 0.26), "brow": (0.28, 0.26, 0.16), "eye": (0.94, 0.70, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Ouranosaurus tall broad dorsal sail running from shoulders to base of tail!
        fm.sculpt_tube([
            (0.0, -1.60, 1.24, 0.04, 0.16),
            (0.0, -0.82, 1.62, 0.06, 0.46),
            (0.0, -0.06, 1.76, 0.07, 0.56),
            (0.0, 0.58, 1.58, 0.06, 0.42),
            (0.0, 0.92, 1.32, 0.04, 0.16),
        ], "accent", [{"Tail": 1.0}, {"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 1.0}, {"Neck": 1.0}], segs=8)

    return rfv2.build_quadruped_fauna(
        out_path, "Ouranosaurus", palette,
        hip_z=1.18, chest_z=1.12,
        neck_base=(0.0, 0.72, 1.16), head_base=(0.0, 1.24, 1.48), muzzle=(0.0, 1.80, 1.36),
        jaw_head=(0.0, 1.28, 1.34), jaw_tail=(0.0, 1.72, 1.26),
        ear_base=(0.14, 1.22, 1.50), ear_tip=(0.18, 1.18, 1.52),
        tail_pts=[(0.0, -0.92, 1.18), (0.0, -1.66, 1.08), (0.0, -2.40, 0.96), (0.0, -3.06, 0.84)],
        fore_pts=[(0.32, 0.66, 0.98), (0.34, 0.62, 0.54), (0.34, 0.66, 0.22), (0.34, 0.70, 0.0)],
        hind_pts=[(0.34, -0.58, 1.14), (0.36, -0.36, 0.64), (0.36, -0.66, 0.26), (0.36, -0.52, 0.0)],
        body_stations=[(0.0, -0.96, 1.18, 0.28, 0.34), (0.0, -0.52, 1.24, 0.44, 0.50), (0.0, 0.0, 1.22, 0.46, 0.52), (0.0, 0.46, 1.16, 0.38, 0.44), (0.0, 0.84, 1.24, 0.25, 0.29), (0.0, 1.30, 1.48, 0.17, 0.18), (0.0, 1.80, 1.36, 0.12, 0.10)],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.55, "Chest": 0.45}, {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.16, 0.105, 0.078, 0.098), hind_radii=(0.24, 0.145, 0.095, 0.12),
        foot_style="hoof", ear_width=0.03, eye_pos=(0.14, 1.42, 1.50), eye_radius=0.038,
        tail_radii=[0.28, 0.19, 0.12, 0.06], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.36, "run_amp": 0.62, "heavy": True, "gallop": False},
        sig_clip=("Attack", 26, _low_loom_ram(1.05)),
        death_opts={"body_z": 1.04, "half_width": 0.52, "leg_len": 1.12}, max_foot_z=0.56,
    )


def build_nigersaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.44, 0.52, 0.40), "back": (0.24, 0.32, 0.22), "belly": (0.74, 0.78, 0.64),
        "accent": (0.64, 0.68, 0.44), "dark": (0.14, 0.15, 0.13), "bone": (0.86, 0.84, 0.70),
        "nose": (0.26, 0.34, 0.24), "inner_ear": (0.34, 0.40, 0.30), "brow": (0.22, 0.28, 0.20), "eye": (0.92, 0.70, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Nigersaurus wide square "vacuum-cleaner" grazing muzzle!
        fm.sculpt_tube([(0.0, 2.26, 1.12, 0.22, 0.10), (0.0, 2.48, 1.02, 0.34, 0.09)], "coat", [{"Head": 1.0}] * 2, segs=8)

    def sample_browse(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (-0.28 * a, 0.0, 0.22 * math.sin(t * math.tau)), "Head": (-0.18 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Nigersaurus", palette,
        hip_z=1.18, chest_z=1.08,
        neck_base=(0.0, 0.74, 1.12), head_base=(0.0, 2.02, 1.22), muzzle=(0.0, 2.46, 1.04),
        jaw_head=(0.0, 2.06, 1.10), jaw_tail=(0.0, 2.40, 0.96),
        ear_base=(0.12, 2.00, 1.24), ear_tip=(0.15, 1.98, 1.26),
        tail_pts=[(0.0, -0.96, 1.16), (0.0, -1.86, 0.92), (0.0, -2.76, 0.68), (0.0, -3.56, 0.48)],
        fore_pts=[(0.38, 0.64, 1.02), (0.40, 0.66, 0.54), (0.40, 0.68, 0.22), (0.40, 0.70, 0.0)],
        hind_pts=[(0.42, -0.74, 1.14), (0.44, -0.66, 0.62), (0.44, -0.74, 0.26), (0.44, -0.70, 0.0)],
        body_stations=[(0.0, -1.00, 1.16, 0.32, 0.36), (0.0, -0.44, 1.24, 0.50, 0.54), (0.0, 0.18, 1.18, 0.48, 0.52), (0.0, 0.72, 1.12, 0.36, 0.40), (0.0, 1.38, 1.18, 0.20, 0.22), (0.0, 2.04, 1.22, 0.15, 0.14), (0.0, 2.44, 1.04, 0.22, 0.10)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.21, 0.16, 0.135, 0.16), hind_radii=(0.24, 0.18, 0.15, 0.18),
        foot_style="column", ear_width=0.03, eye_pos=(0.13, 2.14, 1.24), eye_radius=0.036,
        tail_radii=[0.26, 0.17, 0.09, 0.04], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.32, "run_amp": 0.52, "heavy": True, "gallop": False},
        sig_clip=("Attack", 28, _low_loom_ram(1.05, sweep_z=0.35)), extra_clips=[("Browse", 34, sample_browse)],
        death_opts={"body_z": 1.04, "half_width": 0.62, "leg_len": 1.12}, max_foot_z=0.58,
    )


def _build_marsh_theropod(out_path: Path, name: str, palette: dict, sc: float, sig_name: str, detail_fn=None, croc_snout: bool = False, max_foot_z: float = 0.60) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    hip_z = 0.86 * sc
    snout_len = 1.62 if croc_snout else 1.44
    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.96 * sc,
        neck_pts=[(0.0, 0.44 * sc, hip_z + 0.06 * sc), (0.0, 0.84 * sc, 1.22 * sc), (0.0, snout_len * sc, 1.14 * sc)],
        jaw_pts=((0.0, 0.86 * sc, 1.10 * sc), (0.0, (snout_len - 0.04) * sc, 1.06 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z), (0.0, -1.10 * sc, hip_z + 0.03 * sc), (0.0, -1.78 * sc, hip_z + 0.04 * sc), (0.0, -2.42 * sc, hip_z + 0.02 * sc)],
        arm_pts=((0.22 * sc, 0.40 * sc, hip_z - 0.02 * sc), (0.25 * sc, 0.66 * sc, hip_z - 0.24 * sc)),
        leg_pts=[(0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.22 * sc, 0.14 * sc, hip_z * 0.56), (0.22 * sc, -0.10 * sc, hip_z * 0.24), (0.22 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig(name, bones)
    fm = fv2.FaunaMesh(mats)
    rh = 0.14 * sc
    st = [(0.0, -0.48 * sc, hip_z, 0.18 * sc, 0.20 * sc), (0.0, -0.12 * sc, hip_z + 0.04 * sc, 0.26 * sc, 0.29 * sc), (0.0, 0.26 * sc, hip_z + 0.07 * sc, 0.24 * sc, 0.27 * sc), (0.0, 0.58 * sc, 1.06 * sc, 0.13 * sc, 0.15 * sc), (0.0, 0.88 * sc, 1.22 * sc, rh, rh * 1.05), (0.0, 1.24 * sc, 1.18 * sc, rh * 0.62, rh * 0.68), (0.0, snout_len * sc, 1.14 * sc, rh * 0.42, rh * 0.44)]
    fm.sculpt_tube(st, "coat", [{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}], segs=12, ridge=0.04 * sc, mat_top="back", mat_bot="belly")
    fm.sculpt_tube([(0.0, 0.88 * sc, 1.10 * sc, rh * 0.56, rh * 0.34), (0.0, (snout_len - 0.04) * sc, 1.06 * sc, rh * 0.32, rh * 0.22)], "belly", [{"Jaw": 1.0}] * 2, segs=7)
    fm.sculpt_tube([(0.0, -0.44 * sc, hip_z, 0.16 * sc, 0.19 * sc), (0.0, -1.10 * sc, hip_z + 0.03 * sc, 0.105 * sc, 0.14 * sc), (0.0, -1.78 * sc, hip_z + 0.04 * sc, 0.068 * sc, 0.11 * sc), (0.0, -2.42 * sc, hip_z + 0.02 * sc, 0.030 * sc, 0.06 * sc)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rh * 0.84, 0.98 * sc, 1.25 * sc), 0.032 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        for ty in (1.10, 1.28, 1.44):
            if ty < snout_len:
                fm.sculpt_curved_horn([(sx * rh * 0.44, ty * sc, 1.11 * sc), (sx * rh * 0.44, ty * sc, 1.02 * sc)], [0.014 * sc, 0.003 * sc], "bone", "Head", segs=4)
        fm.sculpt_tube([(sx * 0.22 * sc, 0.40 * sc, hip_z - 0.02 * sc, 0.058 * sc, 0.062 * sc), (sx * 0.25 * sc, 0.66 * sc, hip_z - 0.24 * sc, 0.038 * sc, 0.042 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 2, segs=5)
        fm.sculpt_limb((sx * 0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.22 * sc, 0.14 * sc, hip_z * 0.56), (sx * 0.22 * sc, -0.10 * sc, hip_z * 0.24), (sx * 0.22 * sc, 0.06 * sc, 0.03 * sc), (0.145 * sc, 0.082 * sc, 0.054 * sc, 0.072 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")
    if detail_fn is not None:
        detail_fn(fm, sc, hip_z)
    mesh_obj = fm.build_skinned_mesh(f"{name}Mesh", rig, max_ao_dist=0.80 * sc, ground_ao_height=0.32 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.28 * sc, 0.58 * sc, 0.28 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.18 * sc, 1.18 * sc), (0.18 * sc, 0.42 * sc, 0.18 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.22 * sc, 0.0, hip_z * 0.5), (0.14 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.22 * sc, 0.0, hip_z * 0.5), (0.14 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.24 * sc, 0.54 * sc, hip_z - 0.12 * sc), (0.09 * sc, 0.16 * sc, 0.14 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.24 * sc, 0.54 * sc, hip_z - 0.12 * sc), (0.09 * sc, 0.16 * sc, 0.14 * sc)),
    ])

    def sample_low_strike(t: float):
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
            "Jaw": (-0.58 * coil + 0.06 * snap, 0.0, 0.0),
        }, (0.0, (-0.12 * coil + 0.40 * snap) * sc, -0.18 * sc * snap)

    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=0.22 * sc)
    fv2.add_action(rig, "Idle", 54, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 28, s_walk, loop=True)
    fv2.add_action(rig, "Run", 18, s_run, loop=True)
    fv2.add_action(rig, sig_name, 24, sample_low_strike, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=max_foot_z)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", sig_name, "Hit", "Death"])


def build_austroraptor(out_path: Path) -> tuple[int, int]:
    return _build_marsh_theropod(out_path, "Austroraptor", {
        "coat": (0.36, 0.48, 0.46), "back": (0.18, 0.26, 0.28), "belly": (0.82, 0.84, 0.78),
        "accent": (0.78, 0.46, 0.20), "dark": (0.12, 0.14, 0.14), "bone": (0.94, 0.90, 0.80), "eye": (0.94, 0.74, 0.12),
    }, sc=1.08, sig_name="Bite", croc_snout=True, max_foot_z=0.52)


def build_suchomimus(out_path: Path) -> tuple[int, int]:
    def low_ridge(fm: fv2.FaunaMesh, sc: float, hip_z: float):
        fm.sculpt_tube([(0.0, -0.96 * sc, hip_z + 0.16 * sc, 0.04 * sc, 0.08 * sc), (0.0, -0.10 * sc, hip_z + 0.30 * sc, 0.06 * sc, 0.18 * sc), (0.0, 0.46 * sc, hip_z + 0.24 * sc, 0.05 * sc, 0.12 * sc)], "accent", [{"Tail": 1.0}, {"Body": 1.0}, {"Chest": 1.0}], segs=7)

    return _build_marsh_theropod(out_path, "Suchomimus", {
        "coat": (0.34, 0.46, 0.36), "back": (0.16, 0.24, 0.20), "belly": (0.76, 0.78, 0.62),
        "accent": (0.82, 0.56, 0.18), "dark": (0.12, 0.14, 0.12), "bone": (0.92, 0.88, 0.76), "eye": (0.96, 0.76, 0.10),
    }, sc=1.42, sig_name="FishStrike", detail_fn=low_ridge, croc_snout=True, max_foot_z=0.62)


def build_spinosaurus(out_path: Path) -> tuple[int, int]:
    def giant_sail(fm: fv2.FaunaMesh, sc: float, hip_z: float):
        # THE ICONIC Spinosaurus giant semicircular crimson-gold dorsal sail + nasal crest!
        fm.sculpt_tube([
            (0.0, -0.82 * sc, hip_z + 0.22 * sc, 0.04 * sc, 0.18 * sc),
            (0.0, -0.44 * sc, hip_z + 0.64 * sc, 0.06 * sc, 0.56 * sc),
            (0.0, 0.04 * sc, hip_z + 0.82 * sc, 0.07 * sc, 0.72 * sc),
            (0.0, 0.46 * sc, hip_z + 0.58 * sc, 0.06 * sc, 0.48 * sc),
            (0.0, 0.68 * sc, hip_z + 0.24 * sc, 0.04 * sc, 0.16 * sc),
        ], "accent", [{"Tail": 1.0}, {"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 1.0}, {"Neck": 1.0}], segs=9)
        fm.sculpt_curved_horn([(0.0, 1.04 * sc, 1.24 * sc), (0.0, 1.12 * sc, 1.38 * sc)], [0.036 * sc, 0.008 * sc], "accent", "Head", segs=4)

    return _build_marsh_theropod(out_path, "Spinosaurus", {
        "coat": (0.28, 0.40, 0.36), "back": (0.14, 0.22, 0.20), "belly": (0.74, 0.76, 0.62),
        "accent": (0.88, 0.34, 0.14), "dark": (0.10, 0.12, 0.12), "bone": (0.94, 0.90, 0.78), "eye": (0.96, 0.78, 0.08),
    }, sc=1.64, sig_name="FishStrike", detail_fn=giant_sail, croc_snout=True, max_foot_z=0.66)


# ==============================================================================
# 11-16. MARSH REPTILES, AMPHIBIANS & SNAKES (Deinosuchus, Titanoboa, Koolasuchus, Beelzebufo, Snapping Turtle, Cottonmouth)
# ==============================================================================

def build_deinosuchus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.24, 0.30, 0.22), "back": (0.14, 0.18, 0.14), "belly": (0.64, 0.64, 0.48),
        "accent": (0.36, 0.42, 0.28), "dark": (0.09, 0.11, 0.09), "bone": (0.92, 0.88, 0.76),
        "nose": (0.16, 0.20, 0.15), "inner_ear": (0.22, 0.26, 0.20), "brow": (0.14, 0.18, 0.12), "eye": (0.92, 0.76, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        for sy, sz, b in [(0.42, 0.68, "Chest"), (-0.18, 0.68, "Body"), (-0.78, 0.64, "Body"), (-1.56, 0.48, "Tail"), (-2.38, 0.36, "Tail2")]:
            fm.sculpt_curved_horn([(0.0, sy, sz), (0.0, sy - 0.06, sz + 0.14)], [0.075, 0.015], "dark", b, segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "Deinosuchus", palette,
        hip_z=0.44, chest_z=0.44,
        neck_base=(0.0, 0.86, 0.46), head_base=(0.0, 1.38, 0.50), muzzle=(0.0, 2.38, 0.44),
        jaw_head=(0.0, 1.40, 0.38), jaw_tail=(0.0, 2.34, 0.36),
        ear_base=(0.18, 1.36, 0.52), ear_tip=(0.22, 1.34, 0.54),
        tail_pts=[(0.0, -1.04, 0.42), (0.0, -1.96, 0.32), (0.0, -2.92, 0.22), (0.0, -3.86, 0.14)],
        fore_pts=[(0.42, 0.64, 0.40), (0.56, 0.66, 0.22), (0.58, 0.72, 0.08), (0.60, 0.76, 0.0)],
        hind_pts=[(0.44, -0.74, 0.40), (0.58, -0.68, 0.22), (0.60, -0.76, 0.08), (0.62, -0.70, 0.0)],
        body_stations=[(0.0, -1.08, 0.42, 0.28, 0.22), (0.0, -0.38, 0.46, 0.46, 0.28), (0.0, 0.38, 0.46, 0.46, 0.28), (0.0, 0.94, 0.48, 0.32, 0.22), (0.0, 1.44, 0.50, 0.28, 0.18), (0.0, 2.38, 0.44, 0.18, 0.11)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.6, "Neck": 0.4}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.16, 0.115, 0.088, 0.125), hind_radii=(0.18, 0.125, 0.095, 0.135),
        foot_style="paw", ear_width=0.02, eye_pos=(0.20, 1.56, 0.58), eye_radius=0.036,
        tail_radii=[0.26, 0.17, 0.10, 0.045], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.38, "run_amp": 0.64, "heavy": True, "gallop": False},
        sig_clip=("Bite", 24, _low_loom_bite(1.1)),
        death_opts={"body_z": 0.22, "half_width": 0.56, "leg_len": 0.42, "low_crawler": True}, max_foot_z=0.38,
    )


def build_koolasuchus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.34, 0.44, 0.32), "back": (0.18, 0.26, 0.18), "belly": (0.68, 0.72, 0.52),
        "accent": (0.62, 0.56, 0.26), "dark": (0.10, 0.13, 0.10), "bone": (0.90, 0.86, 0.74),
        "nose": (0.20, 0.28, 0.20), "inner_ear": (0.28, 0.36, 0.26), "brow": (0.16, 0.22, 0.16), "eye": (0.94, 0.72, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic wide flat crescent salamander skull + tall swimming tail fin!
        fm.sculpt_tube([(0.0, 0.96, 0.32, 0.40, 0.12), (0.0, 1.32, 0.30, 0.36, 0.10), (0.0, 1.56, 0.28, 0.20, 0.08)], "coat", [{"Head": 1.0}] * 3, segs=10)
        fm.sculpt_tube([(0.0, -0.96, 0.36, 0.05, 0.18), (0.0, -1.78, 0.30, 0.04, 0.22), (0.0, -2.52, 0.22, 0.03, 0.14)], "accent", [{"Tail": 1.0}, {"Tail2": 1.0}, {"Tail3": 1.0}], segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "Koolasuchus", palette,
        hip_z=0.28, chest_z=0.28,
        neck_base=(0.0, 0.68, 0.30), head_base=(0.0, 1.06, 0.32), muzzle=(0.0, 1.54, 0.28),
        jaw_head=(0.0, 1.08, 0.24), jaw_tail=(0.0, 1.50, 0.22),
        ear_base=(0.18, 1.04, 0.34), ear_tip=(0.22, 1.02, 0.35),
        tail_pts=[(0.0, -0.82, 0.28), (0.0, -1.52, 0.24), (0.0, -2.20, 0.18), (0.0, -2.76, 0.14)],
        fore_pts=[(0.32, 0.48, 0.26), (0.44, 0.50, 0.14), (0.46, 0.54, 0.05), (0.48, 0.58, 0.0)],
        hind_pts=[(0.34, -0.56, 0.26), (0.46, -0.50, 0.14), (0.48, -0.56, 0.05), (0.50, -0.52, 0.0)],
        body_stations=[(0.0, -0.84, 0.28, 0.22, 0.15), (0.0, -0.26, 0.30, 0.34, 0.20), (0.0, 0.36, 0.30, 0.34, 0.20), (0.0, 0.78, 0.30, 0.28, 0.16), (0.0, 1.12, 0.32, 0.34, 0.12), (0.0, 1.54, 0.28, 0.18, 0.08)],
        body_weights=[{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.75, "Body": 0.25}, {"Chest": 0.5, "Neck": 0.5}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.11, 0.078, 0.060, 0.085), hind_radii=(0.125, 0.085, 0.064, 0.090),
        foot_style="paw", ear_width=0.02, eye_pos=(0.22, 1.24, 0.39), eye_radius=0.030,
        tail_radii=[0.18, 0.12, 0.07, 0.035], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.42, "run_amp": 0.68, "heavy": True, "gallop": False},
        sig_clip=("Bite", 22, _low_loom_bite(0.95)),
        death_opts={"body_z": 0.16, "half_width": 0.44, "leg_len": 0.28, "low_crawler": True}, max_foot_z=0.32,
    )


def build_beelzebufo(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.44, 0.54, 0.24), "back": (0.26, 0.34, 0.14), "belly": (0.82, 0.80, 0.56),
        "accent": (0.78, 0.44, 0.16), "dark": (0.14, 0.16, 0.10), "bone": (0.88, 0.84, 0.70),
        "nose": (0.30, 0.38, 0.18), "inner_ear": (0.40, 0.46, 0.24), "brow": (0.24, 0.32, 0.14), "eye": (0.96, 0.72, 0.10),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Beelzebufo", palette,
        hip_z=0.20, chest_z=0.26,
        neck_base=(0.0, 0.18, 0.28), head_base=(0.0, 0.34, 0.30), muzzle=(0.0, 0.54, 0.26),  # Huge bulbous frog head!
        jaw_head=(0.0, 0.34, 0.22), jaw_tail=(0.0, 0.52, 0.20),
        ear_base=(0.14, 0.30, 0.34), ear_tip=(0.18, 0.28, 0.36),
        tail_pts=[(0.0, -0.34, 0.18), (0.0, -0.38, 0.16)],
        fore_pts=[(0.22, 0.22, 0.22), (0.26, 0.24, 0.11), (0.26, 0.27, 0.04), (0.26, 0.30, 0.0)],
        hind_pts=[(0.24, -0.22, 0.20), (0.34, -0.06, 0.14), (0.34, -0.26, 0.05), (0.34, -0.14, 0.0)],
        body_stations=[(0.0, -0.34, 0.20, 0.22, 0.15), (0.0, -0.06, 0.26, 0.32, 0.22), (0.0, 0.18, 0.28, 0.30, 0.22), (0.0, 0.36, 0.30, 0.26, 0.18), (0.0, 0.54, 0.26, 0.18, 0.12)],
        body_weights=[{"Body": 1.0}, {"Body": 0.7, "Chest": 0.3}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.075, 0.054, 0.040, 0.062), hind_radii=(0.11, 0.072, 0.050, 0.080),
        foot_style="paw", ear_width=0.02, eye_pos=(0.16, 0.42, 0.42), eye_radius=0.036,
        tail_radii=[0.04, 0.02], tail_mat="back",
        gait_opts={"walk_amp": 0.50, "run_amp": 0.86, "heavy": False, "gallop": True},
        sig_clip=("Bite", 20, _low_loom_bite(0.75)),
        death_opts={"body_z": 0.16, "half_width": 0.34, "leg_len": 0.22, "low_crawler": True}, max_foot_z=0.30,
    )


def build_alligator_snapping_turtle(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.32, 0.30, 0.22), "back": (0.20, 0.19, 0.14), "belly": (0.56, 0.52, 0.38),
        "accent": (0.42, 0.38, 0.26), "dark": (0.12, 0.11, 0.09), "bone": (0.76, 0.70, 0.54),
        "nose": (0.24, 0.22, 0.16), "inner_ear": (0.30, 0.28, 0.20), "brow": (0.20, 0.18, 0.14), "eye": (0.90, 0.72, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Ridged spiky Alligator Snapping Turtle carapace (3 dorsal keels!)
        fm.sculpt_tube([(0.0, -0.44, 0.28, 0.30, 0.14), (0.0, 0.0, 0.34, 0.44, 0.20), (0.0, 0.40, 0.28, 0.30, 0.14)], "back", [{"Body": 1.0}, {"Body": 0.6, "Chest": 0.4}, {"Chest": 1.0}], segs=12, mat_top="back", mat_bot="accent")
        for sx in (-1.0, 0.0, 1.0):
            for sy in (-0.22, 0.02, 0.24):
                fm.sculpt_curved_horn([(sx * 0.22, sy, 0.42 if sx == 0 else 0.36), (sx * 0.24, sy - 0.03, 0.54 if sx == 0 else 0.46)], [0.042, 0.008], "dark", "Body", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "SnappingTurtle", palette,
        hip_z=0.22, chest_z=0.22,
        neck_base=(0.0, 0.38, 0.24), head_base=(0.0, 0.58, 0.26), muzzle=(0.0, 0.78, 0.22),
        jaw_head=(0.0, 0.58, 0.20), jaw_tail=(0.0, 0.74, 0.18),
        ear_base=(0.08, 0.56, 0.27), ear_tip=(0.10, 0.54, 0.27),
        tail_pts=[(0.0, -0.46, 0.20), (0.0, -0.76, 0.14), (0.0, -1.04, 0.08)],
        fore_pts=[(0.28, 0.26, 0.20), (0.36, 0.28, 0.10), (0.38, 0.32, 0.04), (0.39, 0.34, 0.0)],
        hind_pts=[(0.28, -0.28, 0.20), (0.36, -0.26, 0.10), (0.38, -0.32, 0.04), (0.39, -0.28, 0.0)],
        body_stations=[(0.0, -0.40, 0.22, 0.24, 0.12), (0.0, 0.0, 0.24, 0.32, 0.15), (0.0, 0.38, 0.24, 0.20, 0.12), (0.0, 0.58, 0.26, 0.12, 0.10), (0.0, 0.78, 0.22, 0.068, 0.064)],
        body_weights=[{"Body": 1.0}, {"Body": 0.6, "Chest": 0.4}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.088, 0.068, 0.056, 0.072), hind_radii=(0.092, 0.070, 0.056, 0.074),
        foot_style="paw", ear_width=0.01, eye_pos=(0.09, 0.66, 0.28), eye_radius=0.018,
        tail_radii=[0.075, 0.048, 0.022], tail_mat="dark", detail_fn=details,
        gait_opts={"walk_amp": 0.32, "run_amp": 0.52, "heavy": True, "gallop": False},
        sig_clip=("Bite", 20, _low_loom_bite(0.75)),
        death_opts={"body_z": 0.15, "half_width": 0.42, "leg_len": 0.22, "low_crawler": True}, max_foot_z=0.30,
    )


def _build_marsh_snake(out_path: Path, rig_name: str, palette: dict, length: float, thickness: float) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_snake_bones(length=length, n_segs=8)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)
    sL = length / 1.45
    r = thickness
    stations = [
        (0.0, -0.84 * sL, 0.024 * r, 0.016 * r, 0.014 * r),
        (0.0, -0.64 * sL, 0.034 * r, 0.028 * r, 0.024 * r),
        (0.0, -0.44 * sL, 0.042 * r, 0.040 * r, 0.032 * r),
        (0.0, -0.24 * sL, 0.046 * r, 0.048 * r, 0.040 * r),
        (0.0, -0.02 * sL, 0.050 * r, 0.054 * r, 0.044 * r),
        (0.0, 0.20 * sL, 0.050 * r, 0.052 * r, 0.044 * r),
        (0.0, 0.42 * sL, 0.054 * r, 0.044 * r, 0.038 * r),
        (0.0, 0.56 * sL, 0.062 * r, 0.040 * r, 0.034 * r),
        (0.0, 0.68 * sL, 0.070 * r, 0.062 * r, 0.044 * r),
        (0.0, 0.80 * sL, 0.064 * r, 0.036 * r, 0.028 * r),
    ]
    weights = [{"Tail6": 1.0}, {"Tail5": 1.0}, {"Tail4": 1.0}, {"Tail3": 1.0}, {"Tail2": 1.0}, {"Tail": 1.0}, {"Body": 1.0}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}]
    smats = ["coat", "back", "coat", "back", "coat", "back", "coat", "back", "back", "coat"]
    fm.sculpt_tube(stations, "coat", weights, segs=8, flat_bottom_z=0.0, station_mats=smats)
    for sx in (-1.0, 1.0):
        fm.sculpt_eye((sx * 0.044 * r, 0.70 * sL, 0.088 * r), 0.015 * r, sx, "eye", "glint", "brow", "Head", brow=False)
    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.25 * r, ground_ao_height=0.08 * r)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.05 * r), (0.12 * r, 0.60 * sL, 0.06 * r)),
        ("HitZone_Head", "Head", (0.0, 0.70 * sL, 0.06 * r), (0.09 * r, 0.14 * sL, 0.06 * r)),
    ])
    s_idle, s_slither, s_strike, s_hit, s_death = rfv2.make_snake_anims(n_tail=6)
    fv2.add_action(rig, "Idle", 48, s_idle, loop=True)
    fv2.add_action(rig, "Slither", 26, s_slither, loop=True)
    fv2.add_action(rig, "Strike", 20, s_strike, loop=False)
    fv2.add_action(rig, "Hit", 14, s_hit, loop=False)
    fv2.add_action(rig, "Death", 24, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.26 * r, low_crawler=True)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Slither-loop", "Strike", "Hit", "Death"], expected_hitzones=2)


def build_titanoboa(out_path: Path) -> tuple[int, int]:
    return _build_marsh_snake(out_path, "Titanoboa", {
        "coat": (0.36, 0.38, 0.24), "back": (0.18, 0.20, 0.12), "belly": (0.68, 0.66, 0.46),
        "accent": (0.52, 0.44, 0.22), "dark": (0.10, 0.11, 0.08), "bone": (0.86, 0.82, 0.68), "eye": (0.94, 0.68, 0.10),
    }, length=4.60, thickness=3.0)


def build_cottonmouth(out_path: Path) -> tuple[int, int]:
    return _build_marsh_snake(out_path, "Cottonmouth", {
        "coat": (0.24, 0.22, 0.18), "back": (0.12, 0.11, 0.10), "belly": (0.58, 0.56, 0.48),
        "accent": (0.92, 0.90, 0.88), "dark": (0.08, 0.08, 0.08), "bone": (0.90, 0.88, 0.80), "eye": (0.88, 0.66, 0.14),
    }, length=1.55, thickness=1.15)


# ==============================================================================
# 17-20. MARSH FISH & WADING BIRDS (Alligator Gar, Great Blue Heron, Roseate Spoonbill, Shoebill)
# ==============================================================================

def build_alligator_gar(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    L = 1.85
    z0 = 0.28
    palette = {
        "coat": (0.34, 0.42, 0.28), "back": (0.18, 0.24, 0.16), "belly": (0.76, 0.78, 0.66),
        "accent": (0.24, 0.30, 0.20), "dark": (0.12, 0.14, 0.10), "bone": (0.90, 0.88, 0.78), "eye": (0.92, 0.72, 0.12),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_fish_bones(length=L, z_mid=z0)
    rig = fv2.build_quadruped_rig("AlligatorGar", bones)
    fm = fv2.FaunaMesh(mats)
    rx, rz = 0.085, 0.105
    st = [
        (0.0, -L * 0.52, z0, rx * 0.20, rz * 0.28),
        (0.0, -L * 0.30, z0, rx * 0.58, rz * 0.68),
        (0.0, -L * 0.04, z0, rx * 0.96, rz * 0.98),
        (0.0, L * 0.22, z0, rx * 0.92, rz * 0.92),
        (0.0, L * 0.42, z0, rx * 0.58, rz * 0.50),
        (0.0, L * 0.68, z0, rx * 0.26, rz * 0.20),  # Long toothy alligator snout!
    ]
    ws = [{"Tail2": 1.0}, {"Tail": 0.6, "Tail2": 0.4}, {"Body": 0.6, "Tail": 0.4}, {"Body": 1.0}, {"Head": 1.0}, {"Head": 1.0}]
    fm.sculpt_tube(st, "coat", ws, segs=10, mat_top="back", mat_bot="belly")
    fm.sculpt_fur_tuft((0.0, -L * 0.46, z0), (0.0, -L * 0.66, z0 + rz * 1.10), rz * 0.48, "accent", {"Tail2": 1.0}, thick=0.022)
    fm.sculpt_fur_tuft((0.0, -L * 0.46, z0), (0.0, -L * 0.62, z0 - rz * 0.85), rz * 0.36, "accent", {"Tail2": 1.0}, thick=0.022)
    fm.sculpt_fur_tuft((0.0, -L * 0.26, z0 + rz * 0.72), (0.0, -L * 0.42, z0 + rz * 1.45), rz * 0.42, "back", {"Tail": 1.0}, thick=0.020)
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rx * 0.60, L * 0.40, z0 + rz * 0.22), 0.032, sx, "eye", "glint", "brow", "Head", brow=False)
        fm.sculpt_fur_tuft((sx * rx * 0.72, L * 0.18, z0 - rz * 0.32), (sx * rx * 1.5, L * 0.02, z0 - rz * 0.60), rz * 0.38, "accent", {f"Fin.{side}": 1.0}, thick=0.018)

    mesh_obj = fm.build_skinned_mesh("AlligatorGarMesh", rig, max_ao_dist=0.35, ground_ao_height=0.14)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, z0), (rx * 1.3, L * 0.42, rz * 1.2)),
        ("HitZone_Head", "Head", (0.0, L * 0.48, z0), (rx * 0.8, L * 0.26, rz * 0.8)),
    ])
    s_idle, s_swim, s_hit, s_death = rfv2.make_fish_anims(z_mid=0.14)
    fv2.add_action(rig, "Idle", 48, s_idle, loop=True)
    fv2.add_action(rig, "Swim", 24, s_swim, loop=True)
    fv2.add_action(rig, "Hit", 14, s_hit, loop=False)
    fv2.add_action(rig, "Death", 26, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "alligator_gar", max_foot_z=0.30, low_crawler=True)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Swim-loop", "Hit", "Death"], expected_hitzones=2)


def _build_wading_bird(out_path: Path, rig_name: str, palette: dict, scale: float, extra_clip, bill_style: str = "dagger") -> tuple[int, int]:
    fv2.reset_scene()
    s = scale
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=s, upright=True)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)
    fm.sculpt_tube([(0.0, -0.20 * s, 0.34 * s, 0.11 * s, 0.10 * s), (0.0, -0.02 * s, 0.42 * s, 0.16 * s, 0.15 * s), (0.0, 0.14 * s, 0.50 * s, 0.14 * s, 0.14 * s), (0.0, 0.22 * s, 0.72 * s, 0.065 * s, 0.068 * s), (0.0, 0.26 * s, 0.86 * s, 0.075 * s, 0.075 * s)], "coat", [{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 0.7, "Head": 0.3}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")
    if bill_style == "spoon":
        # Roseate Spoonbill spatulate bill!
        fm.sculpt_tube([(0.0, 0.32 * s, 0.86 * s, 0.024 * s, 0.020 * s), (0.0, 0.46 * s, 0.84 * s, 0.022 * s, 0.014 * s), (0.0, 0.56 * s, 0.82 * s, 0.056 * s, 0.012 * s)], "bone", [{"Head": 1.0}] * 3, segs=7)
    elif bill_style == "shoe":
        # Iconic giant bulbous Shoebill clog-beak!
        fm.sculpt_tube([(0.0, 0.30 * s, 0.86 * s, 0.068 * s, 0.062 * s), (0.0, 0.48 * s, 0.84 * s, 0.076 * s, 0.058 * s), (0.0, 0.58 * s, 0.78 * s, 0.032 * s, 0.030 * s)], "bone", [{"Head": 1.0}] * 3, segs=8)
    else:
        # Long Heron dagger beak!
        fm.sculpt_curved_horn([(0.0, 0.32 * s, 0.86 * s), (0.0, 0.58 * s, 0.84 * s)], [0.026 * s, 0.004 * s], "bone", "Head", segs=5)
    fm.sculpt_tube([(0.0, -0.18 * s, 0.34 * s, 0.07 * s, 0.035 * s), (0.0, -0.36 * s, 0.32 * s, 0.05 * s, 0.02 * s)], "dark", [{"Tail": 1.0}] * 2, segs=6)
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * 0.064 * s, 0.28 * s, 0.88 * s), 0.024 * s, sx, "eye", "glint", "brow", "Head", brow=False)
        fm.sculpt_tube([(sx * 0.13 * s, 0.06 * s, 0.44 * s, 0.048 * s, 0.095 * s), (sx * 0.17 * s, -0.08 * s, 0.42 * s, 0.038 * s, 0.095 * s), (sx * 0.13 * s, -0.24 * s, 0.38 * s, 0.022 * s, 0.050 * s)], "back", [{f"Wing.{side}": 1.0}] * 3, segs=7)
        fm.sculpt_tube([(sx * 0.07 * s, 0.0, 0.34 * s, 0.028 * s, 0.028 * s), (sx * 0.07 * s, -0.02 * s, 0.16 * s, 0.016 * s, 0.016 * s), (sx * 0.07 * s, 0.02 * s, 0.01 * s, 0.032 * s, 0.014 * s)], "dark", [{f"Hind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}], segs=6, flat_bottom_z=0.0)

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.45 * s, ground_ao_height=0.20 * s)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.42 * s), (0.18 * s, 0.24 * s, 0.22 * s)),
        ("HitZone_Head", "Head", (0.0, 0.28 * s, 0.86 * s), (0.12 * s, 0.18 * s, 0.12 * s)),
        ("HitZone_Legs_HL", "Hind.L", (0.07 * s, 0.0, 0.18 * s), (0.05 * s, 0.06 * s, 0.18 * s)),
        ("HitZone_Legs_HR", "Hind.R", (-0.07 * s, 0.0, 0.18 * s), (0.05 * s, 0.06 * s, 0.18 * s)),
        ("HitZone_Legs_FL", "Wing.L", (0.16 * s, 0.0, 0.42 * s), (0.06 * s, 0.15 * s, 0.12 * s)),
        ("HitZone_Legs_FR", "Wing.R", (-0.16 * s, 0.0, 0.42 * s), (0.06 * s, 0.15 * s, 0.12 * s)),
    ])
    s_idle, s_walk, s_takeoff, s_hit, s_death = rfv2.make_bird_anims(scale=s)
    fv2.add_action(rig, "Idle", 52, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 28, s_walk, loop=True)
    fv2.add_action(rig, "Takeoff", 26, s_takeoff, loop=False)
    fv2.add_action(rig, extra_clip[0], extra_clip[1], extra_clip[2], loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 28, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.45)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Takeoff", extra_clip[0], "Hit", "Death"], expected_hitzones=6)


def build_great_blue_heron(out_path: Path) -> tuple[int, int]:
    def sample_stab(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (-0.65 * a, 0.0, 0.0), "Head": (-0.30 * a, 0.0, 0.0)}, (0.0, 0.10 * a, 0.0)
    return _build_wading_bird(out_path, "GreatBlueHeron", {
        "coat": (0.46, 0.54, 0.64), "back": (0.30, 0.38, 0.48), "belly": (0.86, 0.88, 0.90),
        "accent": (0.14, 0.16, 0.20), "dark": (0.14, 0.16, 0.20), "bone": (0.88, 0.74, 0.26), "eye": (0.94, 0.80, 0.14),
    }, scale=1.18, extra_clip=("FishStab", 24, sample_stab), bill_style="dagger")


def build_roseate_spoonbill(out_path: Path) -> tuple[int, int]:
    def sample_sweep(t: float):
        a = math.sin(t * math.tau)
        return {"Neck": (-0.48, 0.0, 0.35 * a), "Head": (-0.25, 0.0, 0.30 * a)}, (0.0, 0.0, 0.0)
    return _build_wading_bird(out_path, "RoseateSpoonbill", {
        "coat": (0.94, 0.54, 0.66), "back": (0.86, 0.34, 0.50), "belly": (0.96, 0.74, 0.80),
        "accent": (0.92, 0.26, 0.42), "dark": (0.64, 0.26, 0.32), "bone": (0.62, 0.58, 0.48), "eye": (0.90, 0.18, 0.16),
    }, scale=0.92, extra_clip=("BillSweep", 28, sample_sweep), bill_style="spoon")


def build_shoebill(out_path: Path) -> tuple[int, int]:
    def sample_clatter(t: float):
        a = math.sin(t * math.tau * 2.0)
        return {"Neck": (-0.38 * abs(a), 0.0, 0.0), "Head": (-0.24 * abs(a), 0.0, 0.16 * a)}, (0.0, 0.0, 0.0)
    return _build_wading_bird(out_path, "Shoebill", {
        "coat": (0.44, 0.48, 0.54), "back": (0.28, 0.32, 0.38), "belly": (0.64, 0.68, 0.72),
        "accent": (0.36, 0.40, 0.46), "dark": (0.14, 0.15, 0.18), "bone": (0.76, 0.68, 0.50), "eye": (0.94, 0.82, 0.16),
    }, scale=1.28, extra_clip=("BillClatter", 24, sample_clatter), bill_style="shoe")


BUILDERS = {
    "capybara": build_capybara,
    "corythosaurus": build_corythosaurus,
    "ouranosaurus": build_ouranosaurus,
    "moeritherium": build_moeritherium,
    "diprotodon": build_diprotodon,
    "nigersaurus": build_nigersaurus,
    "fishing_cat": build_fishing_cat,
    "austroraptor": build_austroraptor,
    "suchomimus": build_suchomimus,
    "spinosaurus": build_spinosaurus,
    "deinosuchus": build_deinosuchus,
    "titanoboa": build_titanoboa,
    "koolasuchus": build_koolasuchus,
    "beelzebufo": build_beelzebufo,
    "alligator_snapping_turtle": build_alligator_snapping_turtle,
    "cottonmouth": build_cottonmouth,
    "alligator_gar": build_alligator_gar,
    "great_blue_heron": build_great_blue_heron,
    "roseate_spoonbill": build_roseate_spoonbill,
    "shoebill": build_shoebill,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}
    print("=== Generating Siltfen Marsh Regional Fauna V2 (20 GLBs) ===")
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
