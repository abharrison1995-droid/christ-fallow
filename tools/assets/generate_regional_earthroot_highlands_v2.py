"""
Christ Fallow - Regional Fauna V2 Batch 4: Earthroot Highlands (20 GLBs)
================================================================================
Rebuilds all 20 Earthroot Highlands regional wildlife GLBs under
`assets/models/wildlife/regional/earthroot_highlands/` with Prehistoric V2
sculpted silhouettes, matte stylized PBR + glossy glint eyes, 20-ray BVHTree
`COLOR_0` Vertex-AO, invisible `HitZone_*` hulls, and 30 fps expressive
animations (with low-looming `-rx` attacks for all large grazers & predators).

Run:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_regional_earthroot_highlands_v2.py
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

OUT_DIR = PROJECT_ROOT / "assets" / "models" / "wildlife" / "regional" / "earthroot_highlands"


def _low_loom_ram(scale: float = 1.0, sweep_z: float = 0.0):
    """Low-looming `-rx` head/horn/shoulder ram aimed at human chest height."""
    def sample(t: float):
        if t < 0.40:
            u = rfv2.sm(t / 0.40)
            loom, ram = u, 0.0
        elif t < 0.68:
            u = rfv2.sm((t - 0.40) / 0.28)
            loom, ram = 1.0 - 0.4 * u, u
        else:
            u = rfv2.sm((t - 0.68) / 0.32)
            loom, ram = 0.6 * (1.0 - u), 1.0 - u
        return {
            "Body": (-0.12 * loom, 0.0, sweep_z * ram),
            "Chest": (-0.20 * loom, 0.0, sweep_z * ram),
            "Neck": (-0.42 * loom + 0.16 * ram, 0.0, 0.10 * ram),
            "Head": (-0.30 * loom + 0.22 * ram, 0.0, 0.14 * ram),
            "Fore.L": (-0.26 * loom + 0.34 * ram, 0.0, 0.0),
            "LowerFore.L": (-0.34 * loom, 0.0, 0.0),
            "Fore.R": (-0.22 * loom + 0.24 * ram, 0.0, 0.0),
            "LowerFore.R": (-0.30 * loom, 0.0, 0.0),
        }, (0.0, (-0.16 * loom + 0.40 * ram) * scale, (-0.20 * loom - 0.04 * ram) * scale)
    return sample


# ==============================================================================
# 1-4. HIGHLAND UNGULATES (Irish Elk, Saiga, Plains Zebra, European Mouflon)
# ==============================================================================

def build_irish_elk(out_path: Path) -> tuple[int, int]:
    sc = 1.24
    palette = {
        "coat": (0.48, 0.32, 0.19), "back": (0.24, 0.14, 0.08), "belly": (0.82, 0.76, 0.62),
        "accent": (0.88, 0.82, 0.68), "dark": (0.11, 0.08, 0.07), "bone": (0.88, 0.82, 0.66),
        "nose": (0.10, 0.08, 0.07), "inner_ear": (0.58, 0.42, 0.34), "brow": (0.22, 0.13, 0.08), "eye": (0.24, 0.14, 0.06),
    }

    def details(fm: fv2.FaunaMesh):
        fm.sculpt_fur_tuft((0.0, 0.72 * sc, 1.24 * sc), (0.0, 0.56 * sc, 0.90 * sc), 0.24, "back", {"Neck": 0.65, "Chest": 0.35}, thick=0.10)
        for sx in (-1.0, 1.0):
            beam = [(sx * 0.11, 0.96 * sc, 1.66 * sc), (sx * 0.42, 0.88 * sc, 1.96 * sc), (sx * 0.82, 0.76 * sc, 2.28 * sc), (sx * 0.98, 0.84 * sc, 2.60 * sc)]
            fm.sculpt_curved_horn(beam, [0.045, 0.052, 0.068, 0.018], "bone", "Head", segs=6)
            for b0, b1 in [((sx * 0.38, 0.88 * sc, 1.94 * sc), (sx * 0.56, 1.22 * sc, 2.26 * sc)), ((sx * 0.74, 0.78 * sc, 2.22 * sc), (sx * 0.96, 1.08 * sc, 2.58 * sc)), ((sx * 0.88, 0.80 * sc, 2.42 * sc), (sx * 1.14, 0.66 * sc, 2.70 * sc))]:
                fm.sculpt_curved_horn([b0, b1], [0.026, 0.006], "bone", "Head", segs=4)

    def sample_display(t: float):
        a = math.sin(t * math.tau)
        return {"Neck": (0.14 * abs(a), 0.0, 0.24 * a), "Head": (0.12 * abs(a), 0.0, 0.32 * a)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "IrishElk", palette,
        hip_z=1.08 * sc, chest_z=1.20 * sc,
        neck_base=(0.0, 0.56 * sc, 1.24 * sc), head_base=(0.0, 0.90 * sc, 1.56 * sc), muzzle=(0.0, 1.38 * sc, 1.46 * sc),
        jaw_head=(0.0, 0.96 * sc, 1.42 * sc), jaw_tail=(0.0, 1.30 * sc, 1.36 * sc),
        ear_base=(0.13 * sc, 0.84 * sc, 1.60 * sc), ear_tip=(0.34 * sc, 0.74 * sc, 1.80 * sc),
        tail_pts=[(0.0, -0.84 * sc, 1.12 * sc), (0.0, -0.98 * sc, 1.04 * sc)],
        fore_pts=[(0.22 * sc, 0.48 * sc, 1.06 * sc), (0.23 * sc, 0.44 * sc, 0.58 * sc), (0.23 * sc, 0.46 * sc, 0.22 * sc), (0.23 * sc, 0.50 * sc, 0.0)],
        hind_pts=[(0.23 * sc, -0.58 * sc, 1.06 * sc), (0.24 * sc, -0.40 * sc, 0.62 * sc), (0.24 * sc, -0.64 * sc, 0.26 * sc), (0.24 * sc, -0.52 * sc, 0.0)],
        body_stations=[(0.0, -0.86 * sc, 1.10 * sc, 0.18 * sc, 0.21 * sc), (0.0, -0.56 * sc, 1.14 * sc, 0.28 * sc, 0.31 * sc), (0.0, -0.16 * sc, 1.12 * sc, 0.26 * sc, 0.30 * sc), (0.0, 0.24 * sc, 1.18 * sc, 0.30 * sc, 0.35 * sc), (0.0, 0.54 * sc, 1.26 * sc, 0.30 * sc, 0.36 * sc), (0.0, 0.76 * sc, 1.42 * sc, 0.21 * sc, 0.25 * sc), (0.0, 0.96 * sc, 1.56 * sc, 0.16 * sc, 0.18 * sc), (0.0, 1.38 * sc, 1.46 * sc, 0.075 * sc, 0.07 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.8, "Chest": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.12, 0.07, 0.048, 0.058), hind_radii=(0.145, 0.08, 0.050, 0.060),
        foot_style="hoof", ear_width=0.10, eye_pos=(0.13 * sc, 1.12 * sc, 1.56 * sc), eye_radius=0.040,
        tail_radii=[0.06, 0.03], tail_mat="accent",
        detail_fn=details, sig_clip=("AntlerGore", 26, _low_loom_ram(1.1)), extra_clips=[("HeadDisplay", 30, sample_display)],
        death_opts={"body_z": 0.92 * sc, "half_width": 0.44, "leg_len": 1.06 * sc}, max_foot_z=0.58,
    )


def build_saiga(out_path: Path) -> tuple[int, int]:
    sc = 0.76
    palette = {
        "coat": (0.76, 0.64, 0.46), "back": (0.58, 0.46, 0.30), "belly": (0.90, 0.86, 0.76),
        "accent": (0.86, 0.78, 0.64), "dark": (0.14, 0.12, 0.10), "bone": (0.84, 0.74, 0.50),
        "nose": (0.68, 0.54, 0.40), "inner_ear": (0.76, 0.62, 0.52), "brow": (0.50, 0.38, 0.24), "eye": (0.14, 0.10, 0.07),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic bulbous drooping Saiga proboscis snout + vertical ringed horns!
        fm.sculpt_tube([(0.0, 1.18 * sc, 1.44 * sc, 0.095 * sc, 0.09 * sc), (0.0, 1.34 * sc, 1.36 * sc, 0.09 * sc, 0.085 * sc), (0.0, 1.40 * sc, 1.26 * sc, 0.07 * sc, 0.065 * sc)], "nose", [{"Head": 1.0}] * 3, segs=8)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.06 * sc, 0.96 * sc, 1.56 * sc), (sx * 0.10 * sc, 0.94 * sc, 1.88 * sc), (sx * 0.09 * sc, 1.02 * sc, 2.08 * sc)], [0.025, 0.018, 0.005], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "Saiga", palette,
        hip_z=0.98 * sc, chest_z=1.02 * sc,
        neck_base=(0.0, 0.50 * sc, 1.06 * sc), head_base=(0.0, 0.84 * sc, 1.44 * sc), muzzle=(0.0, 1.34 * sc, 1.34 * sc),
        jaw_head=(0.0, 0.88 * sc, 1.32 * sc), jaw_tail=(0.0, 1.22 * sc, 1.28 * sc),
        ear_base=(0.12 * sc, 0.80 * sc, 1.50 * sc), ear_tip=(0.24 * sc, 0.74 * sc, 1.62 * sc),
        tail_pts=[(0.0, -0.78 * sc, 1.02 * sc), (0.0, -0.92 * sc, 0.92 * sc)],
        fore_pts=[(0.18 * sc, 0.44 * sc, 0.94 * sc), (0.19 * sc, 0.42 * sc, 0.50 * sc), (0.19 * sc, 0.44 * sc, 0.18 * sc), (0.19 * sc, 0.48 * sc, 0.0)],
        hind_pts=[(0.19 * sc, -0.52 * sc, 0.94 * sc), (0.20 * sc, -0.36 * sc, 0.52 * sc), (0.20 * sc, -0.58 * sc, 0.20 * sc), (0.20 * sc, -0.48 * sc, 0.0)],
        body_stations=[(0.0, -0.80 * sc, 1.00 * sc, 0.16 * sc, 0.18 * sc), (0.0, -0.46 * sc, 1.02 * sc, 0.24 * sc, 0.26 * sc), (0.0, 0.20 * sc, 1.04 * sc, 0.24 * sc, 0.27 * sc), (0.0, 0.54 * sc, 1.12 * sc, 0.20 * sc, 0.24 * sc), (0.0, 0.90 * sc, 1.46 * sc, 0.13 * sc, 0.14 * sc), (0.0, 1.22 * sc, 1.42 * sc, 0.095 * sc, 0.09 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.082, 0.048, 0.032, 0.040), hind_radii=(0.10, 0.056, 0.035, 0.042),
        foot_style="hoof", ear_width=0.065, eye_pos=(0.11 * sc, 1.04 * sc, 1.48 * sc), eye_radius=0.034,
        tail_radii=[0.05, 0.025], tail_mat="accent", detail_fn=details,
        death_opts={"body_z": 0.94 * sc, "half_width": 0.26, "leg_len": 0.94 * sc}, max_foot_z=0.44,
    )


def build_plains_zebra(out_path: Path) -> tuple[int, int]:
    sc = 1.04
    palette = {
        "coat": (0.92, 0.90, 0.86), "back": (0.08, 0.08, 0.09), "belly": (0.94, 0.92, 0.88),
        "accent": (0.08, 0.08, 0.09), "dark": (0.07, 0.07, 0.08), "bone": (0.86, 0.84, 0.78),
        "nose": (0.10, 0.09, 0.09), "inner_ear": (0.84, 0.80, 0.76), "brow": (0.09, 0.09, 0.10), "eye": (0.12, 0.09, 0.06),
    }

    def details(fm: fv2.FaunaMesh):
        # Bold black-and-white zebra torso stripe bands + standing striped mane!
        for sy, b in [(-0.56, "Body"), (-0.28, "Body"), (0.0, "Chest"), (0.28, "Chest"), (0.54, "Chest")]:
            fm.sculpt_tube([(0.0, (sy - 0.05) * sc, 1.15 * sc, 0.305 * sc, 0.335 * sc), (0.0, (sy + 0.05) * sc, 1.15 * sc, 0.305 * sc, 0.335 * sc)], "accent", [{b: 1.0}] * 2, segs=12, cap_start=False, cap_end=False)
        for cy, cz, b in [(0.56, 1.44, "Chest"), (0.70, 1.56, "Neck"), (0.84, 1.66, "Neck")]:
            fm.sculpt_fur_tuft((0.0, cy * sc, cz * sc), (0.0, (cy - 0.14) * sc, (cz + 0.16) * sc), 0.065, "accent", {b: 1.0}, thick=0.04)

    return rfv2.build_quadruped_fauna(
        out_path, "PlainsZebra", palette,
        hip_z=1.08 * sc, chest_z=1.14 * sc,
        neck_base=(0.0, 0.56 * sc, 1.20 * sc), head_base=(0.0, 0.90 * sc, 1.56 * sc), muzzle=(0.0, 1.38 * sc, 1.32 * sc),
        jaw_head=(0.0, 0.94 * sc, 1.42 * sc), jaw_tail=(0.0, 1.30 * sc, 1.24 * sc),
        ear_base=(0.11 * sc, 0.88 * sc, 1.64 * sc), ear_tip=(0.18 * sc, 0.86 * sc, 1.82 * sc),
        tail_pts=[(0.0, -0.84 * sc, 1.12 * sc), (0.0, -1.04 * sc, 0.88 * sc), (0.0, -1.12 * sc, 0.58 * sc)],
        fore_pts=[(0.22 * sc, 0.50 * sc, 1.04 * sc), (0.23 * sc, 0.46 * sc, 0.56 * sc), (0.23 * sc, 0.48 * sc, 0.22 * sc), (0.23 * sc, 0.52 * sc, 0.0)],
        hind_pts=[(0.23 * sc, -0.58 * sc, 1.06 * sc), (0.24 * sc, -0.42 * sc, 0.60 * sc), (0.24 * sc, -0.66 * sc, 0.24 * sc), (0.24 * sc, -0.54 * sc, 0.0)],
        body_stations=[(0.0, -0.86 * sc, 1.10 * sc, 0.20 * sc, 0.23 * sc), (0.0, -0.54 * sc, 1.14 * sc, 0.29 * sc, 0.32 * sc), (0.0, -0.14 * sc, 1.12 * sc, 0.28 * sc, 0.31 * sc), (0.0, 0.26 * sc, 1.14 * sc, 0.30 * sc, 0.34 * sc), (0.0, 0.54 * sc, 1.22 * sc, 0.29 * sc, 0.34 * sc), (0.0, 0.76 * sc, 1.40 * sc, 0.18 * sc, 0.24 * sc), (0.0, 0.94 * sc, 1.56 * sc, 0.14 * sc, 0.18 * sc), (0.0, 1.38 * sc, 1.32 * sc, 0.08 * sc, 0.075 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.8, "Chest": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.115, 0.066, 0.046, 0.060), hind_radii=(0.14, 0.074, 0.048, 0.062),
        foot_style="hoof", ear_width=0.075, eye_pos=(0.125 * sc, 1.10 * sc, 1.52 * sc), eye_radius=0.036,
        tail_radii=[0.06, 0.05, 0.04], tail_mat="accent",
        nose_stations=[(0.0, 1.34 * sc, 1.34 * sc, 0.075 * sc, 0.068 * sc), (0.0, 1.44 * sc, 1.30 * sc, 0.06 * sc, 0.055 * sc)],
        detail_fn=details, death_opts={"body_z": 1.04 * sc, "half_width": 0.34, "leg_len": 1.04 * sc}, max_foot_z=0.50,
    )


def build_european_mouflon(out_path: Path) -> tuple[int, int]:
    sc = 0.82
    palette = {
        "coat": (0.56, 0.30, 0.16), "back": (0.34, 0.18, 0.10), "belly": (0.90, 0.86, 0.78),
        "accent": (0.86, 0.80, 0.68), "dark": (0.12, 0.10, 0.09), "bone": (0.76, 0.66, 0.48),
        "nose": (0.18, 0.15, 0.14), "inner_ear": (0.68, 0.54, 0.46), "brow": (0.30, 0.16, 0.10), "eye": (0.84, 0.66, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        for sx in (-1.0, 1.0):
            # Iconic heavy curled spiral Mouflon ram horns!
            horn = [(sx * 0.10 * sc, 0.94 * sc, 1.48 * sc), (sx * 0.24 * sc, 0.80 * sc, 1.62 * sc), (sx * 0.34 * sc, 0.68 * sc, 1.44 * sc), (sx * 0.36 * sc, 0.82 * sc, 1.24 * sc), (sx * 0.30 * sc, 1.02 * sc, 1.26 * sc)]
            fm.sculpt_curved_horn(horn, [0.068, 0.062, 0.052, 0.040, 0.015], "bone", "Head", segs=6, smooth=True)

    return rfv2.build_quadruped_fauna(
        out_path, "EuropeanMouflon", palette,
        hip_z=0.92 * sc, chest_z=0.98 * sc,
        neck_base=(0.0, 0.48 * sc, 1.04 * sc), head_base=(0.0, 0.82 * sc, 1.36 * sc), muzzle=(0.0, 1.20 * sc, 1.26 * sc),
        jaw_head=(0.0, 0.86 * sc, 1.24 * sc), jaw_tail=(0.0, 1.14 * sc, 1.18 * sc),
        ear_base=(0.13 * sc, 0.78 * sc, 1.40 * sc), ear_tip=(0.28 * sc, 0.72 * sc, 1.46 * sc),
        tail_pts=[(0.0, -0.76 * sc, 0.96 * sc), (0.0, -0.88 * sc, 0.86 * sc)],
        fore_pts=[(0.20 * sc, 0.42 * sc, 0.88 * sc), (0.21 * sc, 0.40 * sc, 0.48 * sc), (0.21 * sc, 0.42 * sc, 0.18 * sc), (0.21 * sc, 0.46 * sc, 0.0)],
        hind_pts=[(0.21 * sc, -0.50 * sc, 0.90 * sc), (0.22 * sc, -0.36 * sc, 0.50 * sc), (0.22 * sc, -0.56 * sc, 0.20 * sc), (0.22 * sc, -0.46 * sc, 0.0)],
        body_stations=[(0.0, -0.78 * sc, 0.94 * sc, 0.18 * sc, 0.20 * sc), (0.0, -0.44 * sc, 0.96 * sc, 0.28 * sc, 0.30 * sc), (0.0, 0.20 * sc, 1.00 * sc, 0.29 * sc, 0.32 * sc), (0.0, 0.56 * sc, 1.12 * sc, 0.22 * sc, 0.26 * sc), (0.0, 0.88 * sc, 1.36 * sc, 0.15 * sc, 0.16 * sc), (0.0, 1.22 * sc, 1.26 * sc, 0.08 * sc, 0.075 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.095, 0.056, 0.038, 0.048), hind_radii=(0.115, 0.064, 0.040, 0.050),
        foot_style="hoof", ear_width=0.065, eye_pos=(0.12 * sc, 1.00 * sc, 1.38 * sc), eye_radius=0.034,
        tail_radii=[0.05, 0.025], tail_mat="accent", detail_fn=details,
        sig_clip=("HeadButt", 22, _low_loom_ram(0.8)),
        death_opts={"body_z": 0.86 * sc, "half_width": 0.30, "leg_len": 0.88 * sc}, max_foot_z=0.44,
    )


# ==============================================================================
# 5-8, 13-14. HEAVY HIGHLAND MAMMALS & SAUROPOD (Steppe Bison, Wild Yak, Toxodon, Titanohyrax, Paraceratherium, Diplodocus)
# ==============================================================================

def _build_heavy_bovid(out_path: Path, rig_name: str, palette: dict, sc: float, yak_skirt: bool = False, extra_clip=None) -> tuple[int, int]:
    def details(fm: fv2.FaunaMesh):
        fm.sculpt_fur_tuft((0.0, 0.56 * sc, 1.88 * sc), (0.0, 0.24 * sc, 2.08 * sc), 0.22, "back", {"Chest": 1.0}, thick=0.11)
        fm.sculpt_fur_tuft((0.0, 0.90 * sc, 1.08 * sc), (0.0, 0.78 * sc, 0.58 * sc), 0.26, "dark", {"Neck": 0.6, "Chest": 0.4}, thick=0.12)
        if yak_skirt:
            for sx in (-1.0, 1.0):
                fm.sculpt_tube([(sx * 0.44 * sc, -0.58 * sc, 0.72 * sc, 0.14 * sc, 0.26 * sc), (sx * 0.48 * sc, 0.0 * sc, 0.70 * sc, 0.16 * sc, 0.28 * sc), (sx * 0.46 * sc, 0.52 * sc, 0.72 * sc, 0.15 * sc, 0.26 * sc)], "dark", [{"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 1.0}], segs=6)
        for sx in (-1.0, 1.0):
            horn = [(sx * 0.18 * sc, 1.18 * sc, 1.56 * sc), (sx * 0.46 * sc, 1.24 * sc, 1.62 * sc), (sx * 0.62 * sc, 1.38 * sc, 1.88 * sc), (sx * 0.52 * sc, 1.46 * sc, 2.08 * sc)]
            fm.sculpt_curved_horn(horn, [0.095, 0.075, 0.048, 0.010], "bone", "Head", segs=7, smooth=True)

    return rfv2.build_quadruped_fauna(
        out_path, rig_name, palette,
        hip_z=1.12 * sc, chest_z=1.30 * sc,
        neck_base=(0.0, 0.64 * sc, 1.34 * sc), head_base=(0.0, 1.06 * sc, 1.40 * sc), muzzle=(0.0, 1.56 * sc, 1.18 * sc),
        jaw_head=(0.0, 1.10 * sc, 1.22 * sc), jaw_tail=(0.0, 1.48 * sc, 1.08 * sc),
        ear_base=(0.22 * sc, 1.00 * sc, 1.48 * sc), ear_tip=(0.44 * sc, 0.94 * sc, 1.52 * sc),
        tail_pts=[(0.0, -1.08 * sc, 1.16 * sc), (0.0, -1.32 * sc, 0.84 * sc), (0.0, -1.40 * sc, 0.48 * sc)],
        fore_pts=[(0.34 * sc, 0.58 * sc, 1.12 * sc), (0.36 * sc, 0.54 * sc, 0.60 * sc), (0.36 * sc, 0.58 * sc, 0.24 * sc), (0.36 * sc, 0.62 * sc, 0.0)],
        hind_pts=[(0.32 * sc, -0.74 * sc, 1.10 * sc), (0.34 * sc, -0.58 * sc, 0.62 * sc), (0.34 * sc, -0.80 * sc, 0.26 * sc), (0.34 * sc, -0.70 * sc, 0.0)],
        body_stations=[(0.0, -1.10 * sc, 1.14 * sc, 0.26 * sc, 0.28 * sc), (0.0, -0.72 * sc, 1.18 * sc, 0.42 * sc, 0.46 * sc), (0.0, 0.16 * sc, 1.30 * sc, 0.50 * sc, 0.58 * sc), (0.0, 0.62 * sc, 1.42 * sc, 0.52 * sc, 0.62 * sc), (0.0, 0.94 * sc, 1.42 * sc, 0.38 * sc, 0.44 * sc), (0.0, 1.18 * sc, 1.40 * sc, 0.30 * sc, 0.32 * sc), (0.0, 1.58 * sc, 1.18 * sc, 0.15 * sc, 0.14 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Chest": 0.75, "Body": 0.25}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.20, 0.135, 0.095, 0.11), hind_radii=(0.22, 0.145, 0.095, 0.11),
        foot_style="hoof", ear_width=0.09, eye_pos=(0.22 * sc, 1.28 * sc, 1.40 * sc), eye_radius=0.044,
        tail_radii=[0.08, 0.06, 0.04], tail_mat="dark",
        detail_fn=details, gait_opts={"walk_amp": 0.38, "run_amp": 0.68, "heavy": True},
        sig_clip=("Attack", 28, _low_loom_ram(1.0)), extra_clips=[extra_clip] if extra_clip else None,
        death_opts={"body_z": 1.04 * sc, "half_width": 0.64, "leg_len": 1.12 * sc}, max_foot_z=0.52,
    )


def build_steppe_bison(out_path: Path) -> tuple[int, int]:
    return _build_heavy_bovid(out_path, "SteppeBison", {
        "coat": (0.38, 0.24, 0.14), "back": (0.20, 0.12, 0.07), "belly": (0.30, 0.19, 0.11),
        "accent": (0.48, 0.32, 0.18), "dark": (0.11, 0.08, 0.06), "bone": (0.82, 0.76, 0.62), "eye": (0.24, 0.14, 0.06),
    }, sc=1.04, extra_clip=("Stampede", 22, _low_loom_ram(1.2)))


def build_wild_yak(out_path: Path) -> tuple[int, int]:
    return _build_heavy_bovid(out_path, "WildYak", {
        "coat": (0.18, 0.16, 0.16), "back": (0.10, 0.09, 0.10), "belly": (0.14, 0.12, 0.13),
        "accent": (0.34, 0.28, 0.24), "dark": (0.07, 0.07, 0.08), "bone": (0.84, 0.80, 0.70), "eye": (0.30, 0.18, 0.08),
    }, sc=0.98, yak_skirt=True)


def build_toxodon(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.46, 0.42, 0.36), "back": (0.28, 0.25, 0.22), "belly": (0.60, 0.56, 0.48),
        "accent": (0.56, 0.50, 0.42), "dark": (0.14, 0.13, 0.12), "bone": (0.88, 0.84, 0.72),
        "nose": (0.22, 0.20, 0.18), "inner_ear": (0.44, 0.34, 0.30), "brow": (0.24, 0.22, 0.19), "eye": (0.20, 0.14, 0.08),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Toxodon", palette,
        hip_z=1.02, chest_z=0.96,
        neck_base=(0.0, 0.68, 0.96), head_base=(0.0, 1.06, 0.96), muzzle=(0.0, 1.62, 0.84),
        jaw_head=(0.0, 1.10, 0.82), jaw_tail=(0.0, 1.54, 0.74),
        ear_base=(0.22, 1.02, 1.10), ear_tip=(0.34, 0.96, 1.18),
        tail_pts=[(0.0, -1.04, 0.98), (0.0, -1.28, 0.74)],
        fore_pts=[(0.38, 0.58, 0.88), (0.40, 0.56, 0.46), (0.40, 0.58, 0.20), (0.40, 0.60, 0.0)],
        hind_pts=[(0.40, -0.72, 1.00), (0.42, -0.60, 0.54), (0.42, -0.72, 0.22), (0.42, -0.66, 0.0)],
        body_stations=[(0.0, -1.06, 1.02, 0.34, 0.36), (0.0, -0.56, 1.08, 0.54, 0.54), (0.0, 0.10, 1.04, 0.56, 0.54), (0.0, 0.66, 0.98, 0.46, 0.46), (0.0, 1.06, 0.98, 0.30, 0.28), (0.0, 1.62, 0.84, 0.22, 0.16)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.22, 0.17, 0.14, 0.17), hind_radii=(0.24, 0.18, 0.14, 0.17),
        foot_style="column", ear_width=0.075, eye_pos=(0.24, 1.24, 1.02), eye_radius=0.040,
        tail_radii=[0.09, 0.05], tail_mat="back",
        gait_opts={"walk_amp": 0.34, "run_amp": 0.56, "heavy": True, "gallop": False},
        sig_clip=("Attack", 26, _low_loom_ram(0.95)),
        death_opts={"body_z": 0.94, "half_width": 0.58, "leg_len": 0.92}, max_foot_z=0.52,
    )


def build_titanohyrax(out_path: Path) -> tuple[int, int]:
    sc = 0.82
    palette = {
        "coat": (0.44, 0.38, 0.28), "back": (0.26, 0.22, 0.16), "belly": (0.64, 0.58, 0.46),
        "accent": (0.56, 0.48, 0.36), "dark": (0.14, 0.12, 0.10), "bone": (0.90, 0.86, 0.74),
        "nose": (0.12, 0.10, 0.09), "inner_ear": (0.50, 0.38, 0.32), "brow": (0.24, 0.20, 0.14), "eye": (0.16, 0.12, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.08 * sc, 1.10 * sc, 0.66 * sc), (sx * 0.09 * sc, 1.18 * sc, 0.52 * sc)], [0.028 * sc, 0.006 * sc], "bone", "Head", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "Titanohyrax", palette,
        hip_z=0.62 * sc, chest_z=0.66 * sc,
        neck_base=(0.0, 0.52 * sc, 0.68 * sc), head_base=(0.0, 0.82 * sc, 0.74 * sc), muzzle=(0.0, 1.16 * sc, 0.68 * sc),
        jaw_head=(0.0, 0.84 * sc, 0.62 * sc), jaw_tail=(0.0, 1.10 * sc, 0.58 * sc),
        ear_base=(0.16 * sc, 0.78 * sc, 0.84 * sc), ear_tip=(0.24 * sc, 0.74 * sc, 0.90 * sc),
        tail_pts=[(0.0, -0.82 * sc, 0.64 * sc), (0.0, -0.94 * sc, 0.58 * sc)],
        fore_pts=[(0.26 * sc, 0.46 * sc, 0.58 * sc), (0.28 * sc, 0.44 * sc, 0.30 * sc), (0.28 * sc, 0.48 * sc, 0.12 * sc), (0.28 * sc, 0.52 * sc, 0.0)],
        hind_pts=[(0.28 * sc, -0.52 * sc, 0.60 * sc), (0.30 * sc, -0.40 * sc, 0.32 * sc), (0.30 * sc, -0.54 * sc, 0.14 * sc), (0.30 * sc, -0.46 * sc, 0.0)],
        body_stations=[(0.0, -0.84 * sc, 0.62 * sc, 0.26 * sc, 0.26 * sc), (0.0, -0.36 * sc, 0.68 * sc, 0.40 * sc, 0.38 * sc), (0.0, 0.24 * sc, 0.68 * sc, 0.38 * sc, 0.36 * sc), (0.0, 0.64 * sc, 0.72 * sc, 0.26 * sc, 0.26 * sc), (0.0, 0.90 * sc, 0.74 * sc, 0.20 * sc, 0.18 * sc), (0.0, 1.18 * sc, 0.68 * sc, 0.12 * sc, 0.10 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.8, "Body": 0.2}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.13 * sc, 0.095 * sc, 0.075 * sc, 0.095 * sc), hind_radii=(0.15 * sc, 0.105 * sc, 0.075 * sc, 0.095 * sc),
        foot_style="paw", ear_width=0.06 * sc, eye_pos=(0.15 * sc, 0.96 * sc, 0.78 * sc), eye_radius=0.032 * sc,
        tail_radii=[0.07 * sc, 0.04 * sc], tail_mat="back", detail_fn=details,
        sig_clip=("Bite", 20, rfv2.make_bite_anim(0.8)),
        death_opts={"body_z": 0.56 * sc, "half_width": 0.36 * sc, "leg_len": 0.58 * sc}, max_foot_z=0.40,
    )


def build_paraceratherium(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.46, 0.44), "back": (0.28, 0.27, 0.27), "belly": (0.62, 0.60, 0.56),
        "accent": (0.58, 0.54, 0.50), "dark": (0.14, 0.14, 0.15), "bone": (0.82, 0.80, 0.74),
        "nose": (0.24, 0.23, 0.24), "inner_ear": (0.44, 0.36, 0.34), "brow": (0.24, 0.23, 0.23), "eye": (0.22, 0.16, 0.10),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Paraceratherium", palette,
        hip_z=1.68, chest_z=2.08,
        neck_base=(0.0, 0.96, 2.22), head_base=(0.0, 1.72, 3.24), muzzle=(0.0, 2.38, 3.04),
        jaw_head=(0.0, 1.76, 3.06), jaw_tail=(0.0, 2.26, 2.94),
        ear_base=(0.20, 1.66, 3.32), ear_tip=(0.36, 1.60, 3.44),
        tail_pts=[(0.0, -1.36, 1.68), (0.0, -1.62, 1.24), (0.0, -1.68, 0.86)],
        fore_pts=[(0.52, 0.88, 1.96), (0.54, 0.90, 1.06), (0.54, 0.92, 0.42), (0.54, 0.94, 0.0)],
        hind_pts=[(0.48, -0.96, 1.64), (0.50, -0.88, 0.88), (0.50, -0.96, 0.36), (0.50, -0.92, 0.0)],
        body_stations=[(0.0, -1.40, 1.68, 0.38, 0.44), (0.0, -0.78, 1.84, 0.64, 0.72), (0.0, 0.10, 2.04, 0.72, 0.82), (0.0, 0.84, 2.22, 0.66, 0.78), (0.0, 1.32, 2.74, 0.38, 0.44), (0.0, 1.74, 3.24, 0.26, 0.28), (0.0, 2.38, 3.04, 0.16, 0.15)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 0.8, "Chest": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.32, 0.25, 0.22, 0.25), hind_radii=(0.32, 0.24, 0.21, 0.24),
        foot_style="column", ear_width=0.08, eye_pos=(0.20, 1.94, 3.24), eye_radius=0.050,
        tail_radii=[0.10, 0.07, 0.05], tail_mat="back",
        gait_opts={"walk_amp": 0.30, "run_amp": 0.48, "heavy": True, "gallop": False},
        sig_clip=("Attack", 32, _low_loom_ram(1.3)),
        death_opts={"body_z": 1.48, "half_width": 0.90, "leg_len": 1.70}, max_foot_z=0.78,
    )


def build_diplodocus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.44, 0.36), "back": (0.28, 0.24, 0.20), "belly": (0.70, 0.66, 0.54),
        "accent": (0.64, 0.46, 0.26), "dark": (0.14, 0.13, 0.12), "bone": (0.78, 0.74, 0.60),
        "nose": (0.34, 0.30, 0.24), "inner_ear": (0.36, 0.32, 0.26), "brow": (0.24, 0.20, 0.16), "eye": (0.88, 0.64, 0.14),
    }

    def sample_browse(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (0.22 * a, 0.0, 0.18 * math.sin(t * math.tau)), "Head": (-0.18 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Diplodocus", palette,
        hip_z=1.52, chest_z=1.34,
        neck_base=(0.0, 0.92, 1.38), head_base=(0.0, 2.76, 1.98), muzzle=(0.0, 3.20, 1.92),
        jaw_head=(0.0, 2.80, 1.88), jaw_tail=(0.0, 3.14, 1.84),
        ear_base=(0.12, 2.74, 2.00), ear_tip=(0.16, 2.70, 2.02),
        tail_pts=[(0.0, -1.24, 1.54), (0.0, -2.42, 1.24), (0.0, -3.68, 0.94), (0.0, -4.90, 0.68)],
        fore_pts=[(0.48, 0.80, 1.26), (0.50, 0.82, 0.68), (0.50, 0.84, 0.28), (0.50, 0.86, 0.0)],
        hind_pts=[(0.52, -0.94, 1.50), (0.54, -0.86, 0.82), (0.54, -0.94, 0.34), (0.54, -0.90, 0.0)],
        body_stations=[(0.0, -1.28, 1.54, 0.42, 0.46), (0.0, -0.62, 1.62, 0.66, 0.72), (0.0, 0.20, 1.50, 0.64, 0.70), (0.0, 0.86, 1.38, 0.50, 0.56), (0.0, 1.74, 1.68, 0.26, 0.30), (0.0, 2.76, 1.98, 0.16, 0.16), (0.0, 3.20, 1.92, 0.10, 0.09)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.28, 0.22, 0.19, 0.22), hind_radii=(0.32, 0.25, 0.21, 0.24),
        foot_style="column", ear_width=0.04, eye_pos=(0.13, 2.90, 2.00), eye_radius=0.044,
        tail_radii=[0.36, 0.22, 0.11, 0.04], tail_mat="coat",
        gait_opts={"walk_amp": 0.30, "run_amp": 0.46, "heavy": True, "gallop": False},
        sig_clip=("Attack", 32, _low_loom_ram(1.2, sweep_z=0.35)), extra_clips=[("Browse", 36, sample_browse)],
        death_opts={"body_z": 1.34, "half_width": 0.82, "leg_len": 1.44}, max_foot_z=0.72,
    )


# ==============================================================================
# 9-12, 16. HIGHLAND DINOSAURS (Iguanodon, Pachycephalosaurus, Ankylosaurus, Styracosaurus, Albertosaurus)
# ==============================================================================

def build_iguanodon(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.50, 0.30), "back": (0.34, 0.24, 0.16), "belly": (0.76, 0.72, 0.54),
        "accent": (0.68, 0.42, 0.20), "dark": (0.14, 0.13, 0.11), "bone": (0.88, 0.82, 0.66),
        "nose": (0.30, 0.32, 0.20), "inner_ear": (0.34, 0.34, 0.24), "brow": (0.24, 0.22, 0.16), "eye": (0.90, 0.64, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        for sx, side in [(1.0, "L"), (-1.0, "R")]:
            # Iconic Iguanodon conical thumb-spike on inner forepaw!
            fm.sculpt_curved_horn([(sx * 0.26, 0.72, 0.14), (sx * 0.16, 0.88, 0.26)], [0.045, 0.006], "bone", f"FootFore.{side}", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "Iguanodon", palette,
        hip_z=1.18, chest_z=1.12,
        neck_base=(0.0, 0.72, 1.16), head_base=(0.0, 1.24, 1.50), muzzle=(0.0, 1.78, 1.38),
        jaw_head=(0.0, 1.28, 1.36), jaw_tail=(0.0, 1.70, 1.28),
        ear_base=(0.14, 1.22, 1.52), ear_tip=(0.18, 1.18, 1.56),
        tail_pts=[(0.0, -0.92, 1.18), (0.0, -1.62, 1.08), (0.0, -2.32, 0.96), (0.0, -2.92, 0.86)],
        fore_pts=[(0.30, 0.66, 0.98), (0.32, 0.62, 0.54), (0.32, 0.66, 0.22), (0.32, 0.70, 0.0)],
        hind_pts=[(0.34, -0.58, 1.14), (0.36, -0.36, 0.64), (0.36, -0.66, 0.26), (0.36, -0.52, 0.0)],
        body_stations=[(0.0, -0.96, 1.18, 0.28, 0.34), (0.0, -0.56, 1.24, 0.44, 0.50), (0.0, -0.04, 1.22, 0.46, 0.52), (0.0, 0.44, 1.16, 0.38, 0.44), (0.0, 0.80, 1.22, 0.26, 0.30), (0.0, 1.30, 1.50, 0.17, 0.18), (0.0, 1.78, 1.38, 0.11, 0.10)],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.55, "Chest": 0.45}, {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.15, 0.10, 0.075, 0.095), hind_radii=(0.24, 0.145, 0.095, 0.12),
        foot_style="hoof", ear_width=0.04, eye_pos=(0.15, 1.42, 1.52), eye_radius=0.042,
        tail_radii=[0.26, 0.18, 0.11, 0.05], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.36, "run_amp": 0.60, "heavy": True, "gallop": False},
        sig_clip=("Attack", 26, _low_loom_ram(1.0)),
        death_opts={"body_z": 1.10, "half_width": 0.48, "leg_len": 1.10}, max_foot_z=0.54,
    )


def build_pachycephalosaurus(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.18
    palette = {
        "coat": (0.56, 0.44, 0.28), "back": (0.34, 0.24, 0.14), "belly": (0.80, 0.74, 0.56),
        "accent": (0.76, 0.34, 0.16), "dark": (0.14, 0.12, 0.10), "bone": (0.88, 0.80, 0.60), "eye": (0.94, 0.68, 0.10),
    }
    mats = fv2.build_fauna_materials(palette)
    hip_z = 0.82 * sc
    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.90 * sc,
        neck_pts=[(0.0, 0.44 * sc, hip_z + 0.08 * sc), (0.0, 0.72 * sc, hip_z + 0.34 * sc), (0.0, 1.06 * sc, hip_z + 0.30 * sc)],
        jaw_pts=((0.0, 0.76 * sc, hip_z + 0.24 * sc), (0.0, 1.02 * sc, hip_z + 0.22 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z), (0.0, -1.04 * sc, hip_z + 0.04 * sc), (0.0, -1.64 * sc, hip_z + 0.06 * sc), (0.0, -2.18 * sc, hip_z + 0.04 * sc)],
        arm_pts=((0.20 * sc, 0.36 * sc, hip_z), (0.24 * sc, 0.54 * sc, hip_z - 0.22 * sc)),
        leg_pts=[(0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.22 * sc, 0.14 * sc, hip_z * 0.56), (0.22 * sc, -0.08 * sc, hip_z * 0.24), (0.22 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig("Pachycephalosaurus", bones)
    fm = fv2.FaunaMesh(mats)

    st = [(0.0, -0.46 * sc, hip_z, 0.18 * sc, 0.20 * sc), (0.0, -0.10 * sc, hip_z + 0.04 * sc, 0.27 * sc, 0.29 * sc), (0.0, 0.28 * sc, hip_z + 0.08 * sc, 0.24 * sc, 0.26 * sc), (0.0, 0.56 * sc, hip_z + 0.20 * sc, 0.14 * sc, 0.16 * sc), (0.0, 0.78 * sc, hip_z + 0.34 * sc, 0.16 * sc, 0.16 * sc), (0.0, 1.06 * sc, hip_z + 0.30 * sc, 0.08 * sc, 0.08 * sc)]
    fm.sculpt_tube(st, "coat", [{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")
    # Iconic thick glossy Pachycephalosaurus bone dome + crown spikes!
    fm.sculpt_tube([(0.0, 0.72 * sc, hip_z + 0.42 * sc, 0.16 * sc, 0.12 * sc), (0.0, 0.86 * sc, hip_z + 0.48 * sc, 0.18 * sc, 0.15 * sc), (0.0, 0.98 * sc, hip_z + 0.42 * sc, 0.12 * sc, 0.10 * sc)], "bone", [{"Head": 1.0}] * 3, segs=10)
    for ang in (-1.2, -0.6, 0.0, 0.6, 1.2):
        fm.sculpt_curved_horn([(math.sin(ang) * 0.15 * sc, (0.76 - math.cos(ang) * 0.12) * sc, hip_z + 0.40 * sc), (math.sin(ang) * 0.24 * sc, (0.68 - math.cos(ang) * 0.20) * sc, hip_z + 0.44 * sc)], [0.026 * sc, 0.006 * sc], "accent", "Head", segs=4)

    fm.sculpt_tube([(0.0, -0.44 * sc, hip_z, 0.17 * sc, 0.18 * sc), (0.0, -1.04 * sc, hip_z + 0.04 * sc, 0.11 * sc, 0.12 * sc), (0.0, -1.64 * sc, hip_z + 0.06 * sc, 0.07 * sc, 0.075 * sc), (0.0, -2.18 * sc, hip_z + 0.04 * sc, 0.03 * sc, 0.035 * sc)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * 0.13 * sc, 0.88 * sc, hip_z + 0.36 * sc), 0.034 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_tube([(sx * 0.20 * sc, 0.36 * sc, hip_z, 0.055 * sc, 0.06 * sc), (sx * 0.24 * sc, 0.54 * sc, hip_z - 0.22 * sc, 0.035 * sc, 0.04 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 2, segs=6)
        fm.sculpt_limb((sx * 0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.22 * sc, 0.14 * sc, hip_z * 0.56), (sx * 0.22 * sc, -0.08 * sc, hip_z * 0.24), (sx * 0.22 * sc, 0.06 * sc, 0.03 * sc), (0.14 * sc, 0.08 * sc, 0.052 * sc, 0.070 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")

    mesh_obj = fm.build_skinned_mesh("PachycephalosaurusMesh", rig, max_ao_dist=0.72 * sc, ground_ao_height=0.28 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.28 * sc, 0.54 * sc, 0.28 * sc)),
        ("HitZone_Head", "Head", (0.0, 0.88 * sc, hip_z + 0.38 * sc), (0.20 * sc, 0.26 * sc, 0.22 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.22 * sc, 0.0, hip_z * 0.5), (0.14 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.22 * sc, 0.0, hip_z * 0.5), (0.14 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.22 * sc, 0.44 * sc, hip_z - 0.10 * sc), (0.09 * sc, 0.14 * sc, 0.14 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.22 * sc, 0.44 * sc, hip_z - 0.10 * sc), (0.09 * sc, 0.14 * sc, 0.14 * sc)),
    ])
    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=0.26 * sc)

    def sample_display(t: float):
        a = math.sin(t * math.tau)
        return {"Neck": (-0.22 * abs(a), 0.0, 0.24 * a), "Head": (-0.18 * abs(a), 0.0, 0.28 * a)}, (0.0, 0.0, 0.0)

    fv2.add_action(rig, "Idle", 56, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 28, s_walk, loop=True)
    fv2.add_action(rig, "Run", 18, s_run, loop=True)
    fv2.add_action(rig, "HeadButt", 24, _low_loom_ram(1.0), loop=False)
    fv2.add_action(rig, "HeadDisplay", 28, sample_display, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "pachycephalosaurus", max_foot_z=0.56)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "HeadButt", "HeadDisplay", "Hit", "Death"])


def build_ankylosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.42, 0.38, 0.30), "back": (0.26, 0.23, 0.18), "belly": (0.58, 0.54, 0.42),
        "accent": (0.64, 0.56, 0.40), "dark": (0.14, 0.13, 0.11), "bone": (0.82, 0.76, 0.60),
        "nose": (0.24, 0.22, 0.18), "inner_ear": (0.34, 0.30, 0.24), "brow": (0.22, 0.20, 0.16), "eye": (0.90, 0.62, 0.12),
    }

    def details(fm: fv2.FaunaMesh):
        # Broad armored Ankylosaurus back shell + lateral osteoderm spikes + HUGE bony tail club!
        fm.sculpt_tube([(0.0, -1.04, 0.72, 0.48, 0.24), (0.0, -0.44, 0.86, 0.86, 0.42), (0.0, 0.24, 0.86, 0.84, 0.40), (0.0, 0.82, 0.74, 0.54, 0.26)], "back", [{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Body": 0.2}, {"Chest": 1.0}], segs=14, mat_top="back", mat_bot="belly")
        for sx in (-1.0, 1.0):
            for sy, mx, b in [(0.66, 0.54, "Chest"), (0.24, 0.82, "Chest"), (-0.22, 0.84, "Body"), (-0.68, 0.72, "Body")]:
                fm.sculpt_curved_horn([(sx * mx, sy, 0.72), (sx * (mx + 0.26), sy - 0.08, 0.76)], [0.085, 0.015], "bone", b, segs=5)
            # Skull corner horns
            fm.sculpt_curved_horn([(sx * 0.24, 1.28, 0.78), (sx * 0.42, 1.18, 0.86)], [0.068, 0.015], "bone", "Head", segs=5)
        # Signature massive Ankylosaurus bony tail-club!
        fm.sculpt_tube([(0.0, -2.26, 0.56, 0.14, 0.12), (0.0, -2.54, 0.56, 0.36, 0.24), (0.0, -2.84, 0.56, 0.28, 0.20), (0.0, -2.98, 0.56, 0.12, 0.10)], "bone", [{"Tail3": 1.0}] * 4, segs=10)

    def sample_tail_sweep(t: float):
        w = math.sin(t * math.tau)
        return {"Body": (0.0, 0.0, -0.22 * w), "Tail": (0.0, 0.0, 0.65 * w), "Tail2": (0.0, 0.0, 0.82 * w), "Tail3": (0.0, 0.0, 0.90 * w)}, (0.0, 0.0, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Ankylosaurus", palette,
        hip_z=0.68, chest_z=0.68,
        neck_base=(0.0, 0.84, 0.68), head_base=(0.0, 1.24, 0.72), muzzle=(0.0, 1.72, 0.64),
        jaw_head=(0.0, 1.28, 0.60), jaw_tail=(0.0, 1.64, 0.56),
        ear_base=(0.24, 1.24, 0.76), ear_tip=(0.30, 1.20, 0.78),
        tail_pts=[(0.0, -1.04, 0.68), (0.0, -1.58, 0.62), (0.0, -2.14, 0.58), (0.0, -2.68, 0.56)],
        fore_pts=[(0.54, 0.62, 0.60), (0.56, 0.60, 0.32), (0.56, 0.64, 0.14), (0.56, 0.68, 0.0)],
        hind_pts=[(0.56, -0.68, 0.64), (0.58, -0.58, 0.34), (0.58, -0.68, 0.14), (0.58, -0.62, 0.0)],
        body_stations=[(0.0, -0.84, 0.68, 0.44, 0.28), (0.0, 0.0, 0.70, 0.56, 0.32), (0.0, 0.86, 0.68, 0.32, 0.22), (0.0, 1.30, 0.72, 0.28, 0.20), (0.0, 1.72, 0.64, 0.16, 0.13)],
        body_weights=[{"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.20, 0.15, 0.12, 0.15), hind_radii=(0.22, 0.16, 0.13, 0.16),
        foot_style="column", ear_width=0.04, eye_pos=(0.24, 1.44, 0.74), eye_radius=0.038,
        tail_radii=[0.20, 0.14, 0.10, 0.09], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.30, "run_amp": 0.48, "heavy": True, "gallop": False},
        sig_clip=("FrontRam", 26, _low_loom_ram(0.9)), extra_clips=[("TailSweep", 28, sample_tail_sweep)],
        death_opts={"body_z": 0.26, "half_width": 0.84, "leg_len": 0.60, "low_crawler": True}, max_foot_z=0.40,
    )


def build_styracosaurus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.54, 0.36, 0.24), "back": (0.34, 0.20, 0.13), "belly": (0.76, 0.68, 0.52),
        "accent": (0.78, 0.26, 0.14), "dark": (0.14, 0.11, 0.10), "bone": (0.88, 0.82, 0.68),
        "nose": (0.28, 0.18, 0.12), "inner_ear": (0.42, 0.26, 0.18), "brow": (0.28, 0.16, 0.10), "eye": (0.94, 0.68, 0.10),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic Styracosaurus giant nasal horn + broad crimson-ochre frill crowned by 6 long radiating spikes!
        fm.sculpt_curved_horn([(0.0, 1.70, 1.24), (0.0, 1.82, 1.62), (0.0, 1.86, 1.98)], [0.11, 0.075, 0.012], "bone", "Head", segs=7)
        fm.sculpt_tube([(0.0, 1.06, 1.56, 0.62, 0.44), (0.0, 1.18, 1.48, 0.66, 0.48), (0.0, 1.28, 1.38, 0.46, 0.36)], "accent", [{"Head": 1.0}] * 3, segs=12)
        for sx in (-1.0, 1.0):
            for ang, r_base, sp_len in [(0.26, 0.062, 0.54), (0.68, 0.056, 0.48), (1.12, 0.048, 0.38)]:
                sa, ca = math.sin(ang), math.cos(ang)
                p0 = (sx * sa * 0.42, 1.16, 1.48 + ca * 0.30)
                p1 = (sx * sa * 0.62, 1.07, 1.54 + ca * 0.44)
                p2 = (sx * sa * (0.62 + sp_len), 0.93, 1.54 + ca * (0.44 + sp_len))
                fm.sculpt_curved_horn([p0, p1, p2], [r_base, r_base * 0.72, 0.010], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "Styracosaurus", palette,
        hip_z=1.08, chest_z=1.06,
        neck_base=(0.0, 0.74, 1.08), head_base=(0.0, 1.18, 1.16), muzzle=(0.0, 1.88, 1.02),
        jaw_head=(0.0, 1.22, 0.98), jaw_tail=(0.0, 1.76, 0.90),
        ear_base=(0.24, 1.14, 1.20), ear_tip=(0.30, 1.10, 1.22),
        tail_pts=[(0.0, -0.96, 1.04), (0.0, -1.52, 0.84), (0.0, -2.04, 0.64)],
        fore_pts=[(0.42, 0.64, 0.96), (0.44, 0.62, 0.52), (0.44, 0.66, 0.22), (0.44, 0.68, 0.0)],
        hind_pts=[(0.44, -0.68, 1.06), (0.46, -0.56, 0.58), (0.46, -0.70, 0.24), (0.46, -0.64, 0.0)],
        body_stations=[(0.0, -0.98, 1.06, 0.34, 0.38), (0.0, -0.46, 1.14, 0.56, 0.58), (0.0, 0.22, 1.12, 0.56, 0.58), (0.0, 0.78, 1.10, 0.42, 0.44), (0.0, 1.26, 1.16, 0.30, 0.28), (0.0, 1.88, 1.02, 0.16, 0.18)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.22, 0.16, 0.13, 0.16), hind_radii=(0.26, 0.18, 0.14, 0.17),
        foot_style="column", ear_width=0.04, eye_pos=(0.24, 1.44, 1.22), eye_radius=0.044,
        tail_radii=[0.24, 0.15, 0.06], tail_mat="coat", detail_fn=details,
        gait_opts={"walk_amp": 0.34, "run_amp": 0.58, "heavy": True, "gallop": False},
        sig_clip=("HornCharge", 28, _low_loom_ram(1.1)),
        death_opts={"body_z": 1.02, "half_width": 0.58, "leg_len": 1.00}, max_foot_z=0.58,
    )


def build_albertosaurus(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 1.50
    palette = {
        "coat": (0.58, 0.36, 0.22), "back": (0.24, 0.16, 0.13), "belly": (0.80, 0.72, 0.54),
        "accent": (0.82, 0.42, 0.16), "dark": (0.12, 0.10, 0.10), "bone": (0.92, 0.88, 0.76), "eye": (0.96, 0.72, 0.08),
    }
    mats = fv2.build_fauna_materials(palette)
    hip_z = 0.86 * sc
    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.96 * sc,
        neck_pts=[(0.0, 0.44 * sc, hip_z + 0.08 * sc), (0.0, 0.78 * sc, 1.18 * sc), (0.0, 1.36 * sc, 1.14 * sc)],
        jaw_pts=((0.0, 0.82 * sc, 1.06 * sc), (0.0, 1.32 * sc, 1.04 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z), (0.0, -1.06 * sc, hip_z + 0.04 * sc), (0.0, -1.68 * sc, hip_z + 0.06 * sc), (0.0, -2.26 * sc, hip_z + 0.04 * sc)],
        arm_pts=((0.22 * sc, 0.38 * sc, hip_z), (0.25 * sc, 0.52 * sc, hip_z - 0.18 * sc)),
        leg_pts=[(0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.22 * sc, 0.14 * sc, hip_z * 0.56), (0.22 * sc, -0.10 * sc, hip_z * 0.24), (0.22 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig("Albertosaurus", bones)
    fm = fv2.FaunaMesh(mats)
    rh = 0.17 * sc
    st = [(0.0, -0.48 * sc, hip_z, 0.18 * sc, 0.20 * sc), (0.0, -0.14 * sc, hip_z + 0.04 * sc, 0.26 * sc, 0.29 * sc), (0.0, 0.24 * sc, hip_z + 0.08 * sc, 0.25 * sc, 0.28 * sc), (0.0, 0.54 * sc, 1.04 * sc, 0.15 * sc, 0.17 * sc), (0.0, 0.82 * sc, 1.18 * sc, rh, rh * 1.15), (0.0, 1.12 * sc, 1.16 * sc, rh * 0.80, rh * 0.92), (0.0, 1.38 * sc, 1.14 * sc, rh * 0.54, rh * 0.58)]
    fm.sculpt_tube(st, "coat", [{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}], segs=12, ridge=0.05 * sc, mat_top="back", mat_bot="belly")
    fm.sculpt_tube([(0.0, 0.82 * sc, 1.06 * sc, rh * 0.70, rh * 0.42), (0.0, 1.32 * sc, 1.04 * sc, rh * 0.40, rh * 0.28)], "belly", [{"Jaw": 1.0}] * 2, segs=7)
    fm.sculpt_tube([(0.0, -0.44 * sc, hip_z, 0.17 * sc, 0.19 * sc), (0.0, -1.06 * sc, hip_z + 0.04 * sc, 0.11 * sc, 0.12 * sc), (0.0, -1.68 * sc, hip_z + 0.06 * sc, 0.07 * sc, 0.08 * sc), (0.0, -2.26 * sc, hip_z + 0.04 * sc, 0.03 * sc, 0.035 * sc)], "coat", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}], segs=8, mat_top="back", mat_bot="belly")

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rh * 0.85, 0.92 * sc, 1.22 * sc), 0.036 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_curved_horn([(sx * rh * 0.75, 0.94 * sc, 1.28 * sc), (sx * rh * 0.95, 1.02 * sc, 1.40 * sc)], [0.04 * sc, 0.008 * sc], "accent", "Head", segs=5)
        for ty in (1.00, 1.14, 1.28):
            fm.sculpt_curved_horn([(sx * rh * 0.56, ty * sc, 1.09 * sc), (sx * rh * 0.56, ty * sc, 0.98 * sc)], [0.018 * sc, 0.004 * sc], "bone", "Head", segs=4)
        fm.sculpt_tube([(sx * 0.22 * sc, 0.38 * sc, hip_z, 0.05 * sc, 0.055 * sc), (sx * 0.25 * sc, 0.52 * sc, hip_z - 0.18 * sc, 0.03 * sc, 0.035 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 2, segs=5)
        fm.sculpt_limb((sx * 0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.22 * sc, 0.14 * sc, hip_z * 0.56), (sx * 0.22 * sc, -0.10 * sc, hip_z * 0.24), (sx * 0.22 * sc, 0.06 * sc, 0.03 * sc), (0.145 * sc, 0.082 * sc, 0.054 * sc, 0.072 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw")

    mesh_obj = fm.build_skinned_mesh("AlbertosaurusMesh", rig, max_ao_dist=0.80 * sc, ground_ao_height=0.32 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.28 * sc, 0.58 * sc, 0.28 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.08 * sc, 1.18 * sc), (0.22 * sc, 0.36 * sc, 0.22 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.22 * sc, 0.0, hip_z * 0.5), (0.14 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.22 * sc, 0.0, hip_z * 0.5), (0.14 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.24 * sc, 0.45 * sc, hip_z - 0.10 * sc), (0.08 * sc, 0.12 * sc, 0.12 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.24 * sc, 0.45 * sc, hip_z - 0.10 * sc), (0.08 * sc, 0.12 * sc, 0.12 * sc)),
    ])

    def sample_low_bite(t: float):
        # Looms huge tyrannosaurid head LOW (`-rx`) to bite human height!
        if t < 0.36:
            u = rfv2.sm(t / 0.36)
            coil, snap = u, 0.0
        elif t < 0.62:
            u = rfv2.sm((t - 0.36) / 0.26)
            coil, snap = 1.0 - 0.4 * u, u
        else:
            u = rfv2.sm((t - 0.62) / 0.38)
            coil, snap = 0.6 * (1.0 - u), 1.0 - u
        return {"Body": (-0.18 * coil - 0.32 * snap, 0.0, 0.0), "Neck": (-0.20 * coil - 0.34 * snap, 0.0, 0.0), "Head": (0.16 * coil - 0.24 * snap, 0.0, 0.0), "Jaw": (-0.58 * coil + 0.06 * snap, 0.0, 0.0)}, (0.0, -0.14 * coil + 0.42 * snap, -0.20 * snap)

    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=0.21 * sc)
    fv2.add_action(rig, "Idle", 56, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 30, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    fv2.add_action(rig, "Bite", 24, sample_low_bite, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "albertosaurus", max_foot_z=0.60)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Bite", "Hit", "Death"])


# ==============================================================================
# 15, 17, 18, 19, 20. HIGHLAND PREDATORS, BIRDS & RODENT (Homotherium, Corsac Fox, Kestrel, Great Bustard, Ground Squirrel)
# ==============================================================================

def build_homotherium(out_path: Path) -> tuple[int, int]:
    sc = 1.02
    palette = {
        "coat": (0.68, 0.50, 0.30), "back": (0.44, 0.30, 0.16), "belly": (0.86, 0.78, 0.64),
        "accent": (0.58, 0.38, 0.20), "dark": (0.12, 0.09, 0.08), "bone": (0.94, 0.90, 0.80),
        "nose": (0.14, 0.09, 0.09), "inner_ear": (0.64, 0.46, 0.38), "brow": (0.38, 0.24, 0.14), "eye": (0.94, 0.68, 0.10),
    }

    def details(fm: fv2.FaunaMesh):
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.08 * sc, 1.16 * sc, 0.98 * sc), (sx * 0.08 * sc, 1.18 * sc, 0.78 * sc)], [0.026, 0.005], "bone", "Head", segs=5)

    def sample_snarl(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (-0.16 * a, 0.0, 0.0), "Head": (0.14 * a, 0.0, 0.0), "Jaw": (-0.54 * a, 0.0, 0.0)}, (0.0, -0.06 * a, 0.0)

    return rfv2.build_quadruped_fauna(
        out_path, "Homotherium", palette,
        hip_z=0.84 * sc, chest_z=0.98 * sc,
        neck_base=(0.0, 0.56 * sc, 1.02 * sc), head_base=(0.0, 0.86 * sc, 1.10 * sc), muzzle=(0.0, 1.24 * sc, 1.02 * sc),
        jaw_head=(0.0, 0.90 * sc, 0.94 * sc), jaw_tail=(0.0, 1.18 * sc, 0.90 * sc),
        ear_base=(0.14 * sc, 0.84 * sc, 1.20 * sc), ear_tip=(0.24 * sc, 0.80 * sc, 1.32 * sc),
        tail_pts=[(0.0, -0.82 * sc, 0.86 * sc), (0.0, -1.06 * sc, 0.72 * sc)],
        fore_pts=[(0.25 * sc, 0.48 * sc, 0.96 * sc), (0.26 * sc, 0.44 * sc, 0.50 * sc), (0.26 * sc, 0.48 * sc, 0.18 * sc), (0.26 * sc, 0.54 * sc, 0.0)],
        hind_pts=[(0.24 * sc, -0.56 * sc, 0.84 * sc), (0.26 * sc, -0.40 * sc, 0.46 * sc), (0.26 * sc, -0.62 * sc, 0.18 * sc), (0.26 * sc, -0.52 * sc, 0.0)],
        body_stations=[(0.0, -0.84 * sc, 0.84 * sc, 0.18 * sc, 0.20 * sc), (0.0, -0.46 * sc, 0.88 * sc, 0.27 * sc, 0.30 * sc), (0.0, 0.48 * sc, 1.00 * sc, 0.33 * sc, 0.38 * sc), (0.0, 0.76 * sc, 1.06 * sc, 0.24 * sc, 0.26 * sc), (0.0, 0.96 * sc, 1.10 * sc, 0.22 * sc, 0.21 * sc), (0.0, 1.26 * sc, 1.02 * sc, 0.11 * sc, 0.10 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.145, 0.10, 0.075, 0.095), hind_radii=(0.155, 0.10, 0.075, 0.09),
        foot_style="paw", ear_width=0.07, eye_pos=(0.145 * sc, 1.06 * sc, 1.14 * sc), eye_radius=0.040,
        tail_radii=[0.07, 0.05], tail_mat="dark", detail_fn=details,
        sig_clip=("Bite", 22, rfv2.make_bite_anim(1.0)), extra_clips=[("Snarl", 24, sample_snarl)],
        death_opts={"body_z": 0.86 * sc, "half_width": 0.34, "leg_len": 0.88 * sc}, max_foot_z=0.46,
    )


def build_corsac_fox(out_path: Path) -> tuple[int, int]:
    sc = 0.56
    palette = {
        "coat": (0.76, 0.68, 0.54), "back": (0.56, 0.48, 0.36), "belly": (0.94, 0.92, 0.86),
        "accent": (0.86, 0.80, 0.68), "dark": (0.14, 0.12, 0.11), "bone": (0.92, 0.88, 0.80),
        "nose": (0.08, 0.07, 0.07), "inner_ear": (0.84, 0.76, 0.68), "brow": (0.50, 0.42, 0.30), "eye": (0.86, 0.62, 0.12),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "CorsacFox", palette,
        hip_z=0.64 * sc, chest_z=0.68 * sc,
        neck_base=(0.0, 0.42 * sc, 0.70 * sc), head_base=(0.0, 0.70 * sc, 0.84 * sc), muzzle=(0.0, 1.12 * sc, 0.76 * sc),
        jaw_head=(0.0, 0.74 * sc, 0.72 * sc), jaw_tail=(0.0, 1.04 * sc, 0.68 * sc),
        ear_base=(0.11 * sc, 0.68 * sc, 0.92 * sc), ear_tip=(0.26 * sc, 0.64 * sc, 1.26 * sc),
        tail_pts=[(0.0, -0.70 * sc, 0.68 * sc), (0.0, -1.10 * sc, 0.60 * sc), (0.0, -1.48 * sc, 0.44 * sc)],
        fore_pts=[(0.16 * sc, 0.36 * sc, 0.64 * sc), (0.17 * sc, 0.34 * sc, 0.34 * sc), (0.17 * sc, 0.38 * sc, 0.14 * sc), (0.17 * sc, 0.42 * sc, 0.0)],
        hind_pts=[(0.17 * sc, -0.46 * sc, 0.64 * sc), (0.18 * sc, -0.32 * sc, 0.34 * sc), (0.18 * sc, -0.52 * sc, 0.14 * sc), (0.18 * sc, -0.42 * sc, 0.0)],
        body_stations=[(0.0, -0.72 * sc, 0.66 * sc, 0.13 * sc, 0.14 * sc), (0.0, -0.40 * sc, 0.68 * sc, 0.20 * sc, 0.22 * sc), (0.0, 0.30 * sc, 0.70 * sc, 0.21 * sc, 0.23 * sc), (0.0, 0.74 * sc, 0.84 * sc, 0.15 * sc, 0.14 * sc), (0.0, 1.14 * sc, 0.76 * sc, 0.052 * sc, 0.048 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Chest": 0.85, "Neck": 0.15}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.070, 0.046, 0.034, 0.044), hind_radii=(0.082, 0.050, 0.036, 0.044),
        foot_style="paw", ear_width=0.08, eye_pos=(0.11 * sc, 0.86 * sc, 0.86 * sc), eye_radius=0.030,
        tail_radii=[0.08, 0.11, 0.07], tail_mat="dark",
        sig_clip=("Bite", 20, rfv2.make_bite_anim(0.65)),
        death_opts={"body_z": 0.62 * sc, "half_width": 0.20, "leg_len": 0.64 * sc}, max_foot_z=0.38,
    )


def _build_highland_bird(out_path: Path, rig_name: str, palette: dict, scale: float, extra_clip) -> tuple[int, int]:
    fv2.reset_scene()
    s = scale
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=s, upright=False)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)
    fm.sculpt_tube([(0.0, -0.20 * s, 0.22 * s, 0.12 * s, 0.11 * s), (0.0, -0.02 * s, 0.26 * s, 0.17 * s, 0.16 * s), (0.0, 0.16 * s, 0.30 * s, 0.15 * s, 0.15 * s), (0.0, 0.24 * s, 0.44 * s, 0.08 * s, 0.08 * s), (0.0, 0.28 * s, 0.52 * s, 0.082 * s, 0.082 * s)], "coat", [{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 0.6, "Head": 0.4}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")
    fm.sculpt_curved_horn([(0.0, 0.34 * s, 0.52 * s), (0.0, 0.44 * s, 0.49 * s)], [0.028 * s, 0.005 * s], "bone", "Head", segs=5)
    fm.sculpt_tube([(0.0, -0.18 * s, 0.22 * s, 0.08 * s, 0.04 * s), (0.0, -0.40 * s, 0.24 * s, 0.06 * s, 0.02 * s)], "accent", [{"Tail": 1.0}] * 2, segs=6)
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


def build_common_kestrel(out_path: Path) -> tuple[int, int]:
    def sample_hover(t: float):
        fl = math.sin(t * math.tau * 3.0)
        return {"Body": (-0.28, 0.0, 0.0), "Wing.L": (0.0, -0.95 - 0.45 * fl, 0.30), "Wing.R": (0.0, 0.95 + 0.45 * fl, -0.30)}, (0.0, 0.0, 0.26)
    return _build_highland_bird(out_path, "CommonKestrel", {
        "coat": (0.72, 0.38, 0.20), "back": (0.58, 0.26, 0.14), "belly": (0.88, 0.80, 0.64),
        "accent": (0.36, 0.44, 0.56), "dark": (0.14, 0.12, 0.12), "bone": (0.86, 0.72, 0.22), "eye": (0.08, 0.06, 0.05),
    }, scale=0.72, extra_clip=("Hover", 24, sample_hover))


def build_great_bustard(out_path: Path) -> tuple[int, int]:
    def sample_display(t: float):
        a = math.sin(t * math.pi)
        return {"Body": (0.14 * a, 0.0, 0.0), "Tail": (-0.42 * a, 0.0, 0.0), "Wing.L": (0.0, -0.45 * a, 0.24 * a), "Wing.R": (0.0, 0.45 * a, -0.24 * a)}, (0.0, 0.0, 0.0)
    return _build_highland_bird(out_path, "GreatBustard", {
        "coat": (0.74, 0.54, 0.30), "back": (0.48, 0.32, 0.16), "belly": (0.94, 0.92, 0.88),
        "accent": (0.92, 0.90, 0.86), "dark": (0.18, 0.15, 0.13), "bone": (0.64, 0.58, 0.48), "eye": (0.20, 0.14, 0.08),
    }, scale=1.22, extra_clip=("Display", 30, sample_display))


def build_european_ground_squirrel(out_path: Path) -> tuple[int, int]:
    sc = 0.46
    palette = {
        "coat": (0.68, 0.56, 0.36), "back": (0.46, 0.36, 0.22), "belly": (0.88, 0.82, 0.68),
        "accent": (0.78, 0.68, 0.48), "dark": (0.18, 0.14, 0.12), "bone": (0.90, 0.86, 0.76),
        "nose": (0.14, 0.10, 0.09), "inner_ear": (0.70, 0.56, 0.46), "brow": (0.44, 0.34, 0.20), "eye": (0.06, 0.05, 0.05),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "GroundSquirrel", palette,
        hip_z=0.32 * sc, chest_z=0.34 * sc,
        neck_base=(0.0, 0.28 * sc, 0.36 * sc), head_base=(0.0, 0.46 * sc, 0.46 * sc), muzzle=(0.0, 0.70 * sc, 0.42 * sc),
        jaw_head=(0.0, 0.48 * sc, 0.38 * sc), jaw_tail=(0.0, 0.64 * sc, 0.36 * sc),
        ear_base=(0.08 * sc, 0.44 * sc, 0.52 * sc), ear_tip=(0.13 * sc, 0.42 * sc, 0.58 * sc),
        tail_pts=[(0.0, -0.44 * sc, 0.34 * sc), (0.0, -0.78 * sc, 0.40 * sc)],
        fore_pts=[(0.12 * sc, 0.24 * sc, 0.30 * sc), (0.13 * sc, 0.22 * sc, 0.14 * sc), (0.13 * sc, 0.26 * sc, 0.06 * sc), (0.13 * sc, 0.30 * sc, 0.0)],
        hind_pts=[(0.14 * sc, -0.28 * sc, 0.32 * sc), (0.15 * sc, -0.18 * sc, 0.16 * sc), (0.15 * sc, -0.30 * sc, 0.06 * sc), (0.15 * sc, -0.20 * sc, 0.0)],
        body_stations=[(0.0, -0.46 * sc, 0.34 * sc, 0.15 * sc, 0.16 * sc), (0.0, -0.14 * sc, 0.38 * sc, 0.20 * sc, 0.21 * sc), (0.0, 0.18 * sc, 0.38 * sc, 0.18 * sc, 0.19 * sc), (0.0, 0.48 * sc, 0.46 * sc, 0.14 * sc, 0.14 * sc), (0.0, 0.70 * sc, 0.42 * sc, 0.07 * sc, 0.065 * sc)],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.06 * sc, 0.042 * sc, 0.032 * sc, 0.042 * sc), hind_radii=(0.078 * sc, 0.048 * sc, 0.036 * sc, 0.046 * sc),
        foot_style="paw", ear_width=0.045 * sc, eye_pos=(0.105 * sc, 0.56 * sc, 0.48 * sc), eye_radius=0.030 * sc,
        tail_radii=[0.065 * sc, 0.055 * sc], tail_mat="accent",
        death_opts={"body_z": 0.28 * sc, "half_width": 0.18 * sc, "leg_len": 0.30 * sc, "low_crawler": True}, max_foot_z=0.35,
    )


BUILDERS = {
    "irish_elk": build_irish_elk,
    "saiga": build_saiga,
    "plains_zebra": build_plains_zebra,
    "european_mouflon": build_european_mouflon,
    "steppe_bison": build_steppe_bison,
    "wild_yak": build_wild_yak,
    "toxodon": build_toxodon,
    "titanohyrax": build_titanohyrax,
    "iguanodon": build_iguanodon,
    "pachycephalosaurus": build_pachycephalosaurus,
    "ankylosaurus": build_ankylosaurus,
    "styracosaurus": build_styracosaurus,
    "paraceratherium": build_paraceratherium,
    "diplodocus": build_diplodocus,
    "homotherium": build_homotherium,
    "albertosaurus": build_albertosaurus,
    "corsac_fox": build_corsac_fox,
    "common_kestrel": build_common_kestrel,
    "great_bustard": build_great_bustard,
    "european_ground_squirrel": build_european_ground_squirrel,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}
    print("=== Generating Earthroot Highlands Regional Fauna V2 (20 GLBs) ===")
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
