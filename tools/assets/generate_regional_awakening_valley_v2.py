"""
Christ Fallow - Regional Fauna V2 Batch 1: Awakening Valley (20 GLBs)
================================================================================
Rebuilds all 20 Awakening Valley regional wildlife GLBs under
`assets/models/wildlife/regional/awakening_valley/` with Prehistoric V2
sculpted silhouettes, matte stylized PBR + glossy glint eyes, 20-ray BVHTree
`COLOR_0` Vertex-AO, invisible `HitZone_*` hulls, and 30 fps expressive
animations (`Idle-loop`, `Walk-loop`/`Slither-loop`, `Run-loop`, signature
clips where present, grounded `Hit`, and floor-grounded `Death`).

Run:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_regional_awakening_valley_v2.py
Optional filter:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_regional_awakening_valley_v2.py '--only=elk_wapiti,barn_owl'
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

OUT_DIR = PROJECT_ROOT / "assets" / "models" / "wildlife" / "regional" / "awakening_valley"


# ==============================================================================
# 1. ELK WAPITI (Majestic dark-maned elk w/ sweeping 6-point antlers + Charge)
# ==============================================================================

def build_elk_wapiti(out_path: Path) -> tuple[int, int]:
    sc = 1.12
    palette = {
        "coat": (0.58, 0.45, 0.30),
        "back": (0.24, 0.16, 0.10),   # Dark chocolate shaggy neck mane
        "belly": (0.76, 0.68, 0.54),
        "accent": (0.86, 0.80, 0.66), # Cream rump patch
        "dark": (0.12, 0.09, 0.07),
        "bone": (0.86, 0.80, 0.66),
        "nose": (0.10, 0.08, 0.07),
        "inner_ear": (0.56, 0.42, 0.34),
        "brow": (0.22, 0.15, 0.09),
        "eye": (0.18, 0.12, 0.06),
    }

    def details(fm: fv2.FaunaMesh):
        # Heavy chocolate neck mane ruff & pale rump patch
        fm.sculpt_fur_tuft((0.0, 0.72 * sc, 1.24 * sc), (0.0, 0.56 * sc, 0.88 * sc), 0.24, "back", {"Neck": 0.65, "Chest": 0.35}, thick=0.10)
        fm.sculpt_tube([(0.0, -0.76 * sc, 1.08 * sc, 0.19 * sc, 0.20 * sc), (0.0, -0.92 * sc, 1.08 * sc, 0.12 * sc, 0.14 * sc)], "accent", [{"Body": 1.0}] * 2, segs=8)
        for sx in (-1.0, 1.0):
            # Sweeping Wapiti 6-point backward-curving antler rack
            beam = [
                (sx * 0.10, 0.96 * sc, 1.66 * sc),
                (sx * 0.28, 0.82 * sc, 1.92 * sc),
                (sx * 0.48, 0.56 * sc, 2.22 * sc),
                (sx * 0.58, 0.30 * sc, 2.48 * sc),
                (sx * 0.46, 0.18 * sc, 2.66 * sc),
            ]
            fm.sculpt_curved_horn(beam, [0.036, 0.032, 0.028, 0.022, 0.007], "bone", "Head", segs=5)
            for b0, b1 in [
                ((sx * 0.16, 0.92 * sc, 1.78 * sc), (sx * 0.24, 1.24 * sc, 1.96 * sc)),
                ((sx * 0.34, 0.74 * sc, 2.02 * sc), (sx * 0.42, 1.04 * sc, 2.24 * sc)),
                ((sx * 0.48, 0.54 * sc, 2.22 * sc), (sx * 0.56, 0.78 * sc, 2.52 * sc)),
                ((sx * 0.54, 0.34 * sc, 2.44 * sc), (sx * 0.66, 0.48 * sc, 2.68 * sc)),
            ]:
                fm.sculpt_curved_horn([b0, b1], [0.020, 0.005], "bone", "Head", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "ElkWapiti", palette,
        hip_z=1.08 * sc, chest_z=1.18 * sc,
        neck_base=(0.0, 0.56 * sc, 1.20 * sc), head_base=(0.0, 0.90 * sc, 1.56 * sc), muzzle=(0.0, 1.38 * sc, 1.46 * sc),
        jaw_head=(0.0, 0.96 * sc, 1.42 * sc), jaw_tail=(0.0, 1.30 * sc, 1.36 * sc),
        ear_base=(0.13 * sc, 0.84 * sc, 1.60 * sc), ear_tip=(0.34 * sc, 0.74 * sc, 1.80 * sc),
        tail_pts=[(0.0, -0.84 * sc, 1.12 * sc), (0.0, -0.98 * sc, 1.04 * sc)],
        fore_pts=[(0.21 * sc, 0.48 * sc, 1.06 * sc), (0.22 * sc, 0.44 * sc, 0.58 * sc), (0.22 * sc, 0.46 * sc, 0.22 * sc), (0.22 * sc, 0.50 * sc, 0.0)],
        hind_pts=[(0.22 * sc, -0.58 * sc, 1.06 * sc), (0.23 * sc, -0.40 * sc, 0.62 * sc), (0.23 * sc, -0.64 * sc, 0.26 * sc), (0.23 * sc, -0.52 * sc, 0.0)],
        body_stations=[
            (0.0, -0.86 * sc, 1.10 * sc, 0.17 * sc, 0.20 * sc),
            (0.0, -0.56 * sc, 1.14 * sc, 0.27 * sc, 0.30 * sc),
            (0.0, -0.18 * sc, 1.12 * sc, 0.25 * sc, 0.29 * sc),
            (0.0, 0.22 * sc, 1.16 * sc, 0.29 * sc, 0.34 * sc),
            (0.0, 0.52 * sc, 1.24 * sc, 0.29 * sc, 0.34 * sc),
            (0.0, 0.74 * sc, 1.42 * sc, 0.20 * sc, 0.24 * sc),
            (0.0, 0.92 * sc, 1.56 * sc, 0.15 * sc, 0.17 * sc),
            (0.0, 1.14 * sc, 1.54 * sc, 0.12 * sc, 0.12 * sc),
            (0.0, 1.40 * sc, 1.46 * sc, 0.07 * sc, 0.068 * sc),
        ],
        body_weights=[
            {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
            {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.8, "Chest": 0.2},
            {"Neck": 0.4, "Head": 0.6}, {"Head": 1.0}, {"Head": 1.0},
        ],
        fore_radii=(0.11, 0.065, 0.044, 0.054), hind_radii=(0.135, 0.074, 0.048, 0.056),
        foot_style="hoof", ear_width=0.10, eye_pos=(0.13 * sc, 1.12 * sc, 1.56 * sc), eye_radius=0.038,
        tail_radii=[0.06, 0.03], tail_mat="accent",
        nose_stations=[(0.0, 1.38 * sc, 1.47 * sc, 0.055 * sc, 0.048 * sc), (0.0, 1.46 * sc, 1.45 * sc, 0.04 * sc, 0.036 * sc)],
        jaw_stations=[(0.0, 0.98 * sc, 1.42 * sc, 0.08 * sc, 0.05 * sc), (0.0, 1.30 * sc, 1.37 * sc, 0.05 * sc, 0.034 * sc)],
        detail_fn=details, sig_clip=("Charge", 24, rfv2.make_charge_anim(1.0)),
        death_opts={"body_z": 0.96 * sc, "half_width": 0.36, "leg_len": 1.06 * sc}, max_foot_z=0.52,
    )


# ==============================================================================
# 2. WESTERN HORSE (Steppe Dun Equus w/ Flowing Dark Mane & Tail)
# ==============================================================================

def build_western_horse(out_path: Path) -> tuple[int, int]:
    sc = 1.08
    palette = {
        "coat": (0.64, 0.50, 0.32),   # Warm steppe buckskin-dun
        "back": (0.28, 0.20, 0.13),   # Dorsal eel-stripe & dark mane
        "belly": (0.76, 0.66, 0.50),
        "accent": (0.14, 0.10, 0.08), # Flowing dark mane & long tail
        "dark": (0.10, 0.08, 0.07),
        "bone": (0.84, 0.80, 0.72),
        "nose": (0.18, 0.15, 0.13),
        "inner_ear": (0.50, 0.38, 0.30),
        "brow": (0.26, 0.19, 0.13),
        "eye": (0.12, 0.08, 0.05),
    }

    def details(fm: fv2.FaunaMesh):
        # Standing steppe horse mane ridge along neck crest & forelock
        for cy, cz, b in [(0.56, 1.44, "Chest"), (0.70, 1.56, "Neck"), (0.82, 1.66, "Neck"), (0.94, 1.72, "Head")]:
            fm.sculpt_fur_tuft((0.0, cy * sc, cz * sc), (0.0, (cy - 0.16) * sc, (cz + 0.14) * sc), 0.07, "accent", {b: 1.0}, thick=0.04)
        # Long flowing horsetail plume
        fm.sculpt_fur_tuft((0.0, -0.96 * sc, 1.02 * sc), (0.0, -1.16 * sc, 0.46 * sc), 0.11, "accent", {"Tail": 0.4, "Tail2": 0.6}, thick=0.07)

    return rfv2.build_quadruped_fauna(
        out_path, "WesternHorse", palette,
        hip_z=1.10 * sc, chest_z=1.16 * sc,
        neck_base=(0.0, 0.56 * sc, 1.22 * sc), head_base=(0.0, 0.92 * sc, 1.58 * sc), muzzle=(0.0, 1.40 * sc, 1.32 * sc),
        jaw_head=(0.0, 0.96 * sc, 1.44 * sc), jaw_tail=(0.0, 1.32 * sc, 1.24 * sc),
        ear_base=(0.11 * sc, 0.90 * sc, 1.66 * sc), ear_tip=(0.18 * sc, 0.88 * sc, 1.84 * sc),
        tail_pts=[(0.0, -0.84 * sc, 1.14 * sc), (0.0, -1.02 * sc, 0.94 * sc), (0.0, -1.12 * sc, 0.62 * sc)],
        fore_pts=[(0.22 * sc, 0.50 * sc, 1.06 * sc), (0.23 * sc, 0.46 * sc, 0.58 * sc), (0.23 * sc, 0.48 * sc, 0.22 * sc), (0.23 * sc, 0.52 * sc, 0.0)],
        hind_pts=[(0.23 * sc, -0.60 * sc, 1.08 * sc), (0.24 * sc, -0.44 * sc, 0.62 * sc), (0.24 * sc, -0.68 * sc, 0.26 * sc), (0.24 * sc, -0.56 * sc, 0.0)],
        body_stations=[
            (0.0, -0.86 * sc, 1.12 * sc, 0.20 * sc, 0.23 * sc),
            (0.0, -0.56 * sc, 1.16 * sc, 0.30 * sc, 0.33 * sc),
            (0.0, -0.16 * sc, 1.12 * sc, 0.28 * sc, 0.32 * sc),
            (0.0, 0.24 * sc, 1.16 * sc, 0.31 * sc, 0.36 * sc),
            (0.0, 0.54 * sc, 1.24 * sc, 0.30 * sc, 0.36 * sc),
            (0.0, 0.76 * sc, 1.42 * sc, 0.19 * sc, 0.26 * sc),
            (0.0, 0.94 * sc, 1.58 * sc, 0.15 * sc, 0.19 * sc),
            (0.0, 1.18 * sc, 1.46 * sc, 0.11 * sc, 0.12 * sc),
            (0.0, 1.42 * sc, 1.32 * sc, 0.085 * sc, 0.08 * sc),
        ],
        body_weights=[
            {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
            {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.8, "Chest": 0.2},
            {"Neck": 0.35, "Head": 0.65}, {"Head": 1.0}, {"Head": 1.0},
        ],
        fore_radii=(0.12, 0.068, 0.048, 0.062), hind_radii=(0.145, 0.078, 0.050, 0.064),
        foot_style="hoof", ear_width=0.07, eye_pos=(0.13 * sc, 1.12 * sc, 1.54 * sc), eye_radius=0.038,
        tail_radii=[0.07, 0.06, 0.04], tail_mat="accent",
        nose_stations=[(0.0, 1.38 * sc, 1.34 * sc, 0.075 * sc, 0.068 * sc), (0.0, 1.46 * sc, 1.30 * sc, 0.06 * sc, 0.055 * sc)],
        jaw_stations=[(0.0, 0.98 * sc, 1.42 * sc, 0.09 * sc, 0.06 * sc), (0.0, 1.32 * sc, 1.24 * sc, 0.06 * sc, 0.042 * sc)],
        detail_fn=details, death_opts={"body_z": 1.08 * sc, "half_width": 0.34, "leg_len": 1.06 * sc}, max_foot_z=0.50,
    )


# ==============================================================================
# 3. STOCKOCEROS (Four-Horned Prehistoric Pronghorn Antelope)
# ==============================================================================

def build_stockoceros(out_path: Path) -> tuple[int, int]:
    sc = 0.78
    palette = {
        "coat": (0.74, 0.48, 0.24),
        "back": (0.50, 0.28, 0.13),
        "belly": (0.92, 0.88, 0.80),  # Crisp white pronghorn belly & throat bands
        "accent": (0.94, 0.90, 0.82),
        "dark": (0.10, 0.08, 0.07),
        "bone": (0.14, 0.12, 0.10),   # Dark forked twin-V pronghorns
        "nose": (0.09, 0.07, 0.07),
        "inner_ear": (0.78, 0.64, 0.56),
        "brow": (0.42, 0.24, 0.12),
        "eye": (0.12, 0.09, 0.06),
    }

    def details(fm: fv2.FaunaMesh):
        # White rump heart & iconic Stockoceros 4-pronged (twin-V) horns!
        fm.sculpt_tube([(0.0, -0.72 * sc, 1.06 * sc, 0.17 * sc, 0.18 * sc), (0.0, -0.88 * sc, 1.06 * sc, 0.11 * sc, 0.12 * sc)], "accent", [{"Body": 1.0}] * 2, segs=8)
        for sx in (-1.0, 1.0):
            base = (sx * 0.09 * sc, 0.98 * sc, 1.62 * sc)
            # Front tine & rear tine forming crisp V-fork per side (4 horns total)
            fm.sculpt_curved_horn([base, (sx * 0.20 * sc, 1.18 * sc, 1.92 * sc), (sx * 0.22 * sc, 1.24 * sc, 2.08 * sc)], [0.028, 0.018, 0.005], "bone", "Head", segs=5)
            fm.sculpt_curved_horn([base, (sx * 0.22 * sc, 0.82 * sc, 1.94 * sc), (sx * 0.24 * sc, 0.78 * sc, 2.10 * sc)], [0.028, 0.018, 0.005], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "Stockoceros", palette,
        hip_z=1.04 * sc, chest_z=1.10 * sc,
        neck_base=(0.0, 0.52 * sc, 1.14 * sc), head_base=(0.0, 0.84 * sc, 1.50 * sc), muzzle=(0.0, 1.28 * sc, 1.42 * sc),
        jaw_head=(0.0, 0.90 * sc, 1.38 * sc), jaw_tail=(0.0, 1.20 * sc, 1.34 * sc),
        ear_base=(0.12 * sc, 0.80 * sc, 1.56 * sc), ear_tip=(0.28 * sc, 0.72 * sc, 1.76 * sc),
        tail_pts=[(0.0, -0.80 * sc, 1.08 * sc), (0.0, -0.94 * sc, 1.02 * sc)],
        fore_pts=[(0.19 * sc, 0.44 * sc, 1.00 * sc), (0.20 * sc, 0.42 * sc, 0.54 * sc), (0.20 * sc, 0.44 * sc, 0.20 * sc), (0.20 * sc, 0.48 * sc, 0.0)],
        hind_pts=[(0.20 * sc, -0.54 * sc, 1.00 * sc), (0.21 * sc, -0.38 * sc, 0.56 * sc), (0.21 * sc, -0.60 * sc, 0.22 * sc), (0.21 * sc, -0.50 * sc, 0.0)],
        body_stations=[
            (0.0, -0.82 * sc, 1.06 * sc, 0.16 * sc, 0.18 * sc),
            (0.0, -0.50 * sc, 1.08 * sc, 0.24 * sc, 0.26 * sc),
            (0.0, -0.14 * sc, 1.06 * sc, 0.22 * sc, 0.25 * sc),
            (0.0, 0.22 * sc, 1.10 * sc, 0.25 * sc, 0.28 * sc),
            (0.0, 0.50 * sc, 1.16 * sc, 0.24 * sc, 0.28 * sc),
            (0.0, 0.70 * sc, 1.36 * sc, 0.15 * sc, 0.18 * sc),
            (0.0, 0.88 * sc, 1.52 * sc, 0.13 * sc, 0.14 * sc),
            (0.0, 1.10 * sc, 1.48 * sc, 0.095 * sc, 0.095 * sc),
            (0.0, 1.30 * sc, 1.42 * sc, 0.062 * sc, 0.06 * sc),
        ],
        body_weights=[
            {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
            {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.8, "Chest": 0.2},
            {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
        ],
        fore_radii=(0.085, 0.050, 0.034, 0.042), hind_radii=(0.105, 0.058, 0.036, 0.044),
        foot_style="hoof", ear_width=0.075, eye_pos=(0.11 * sc, 1.04 * sc, 1.52 * sc), eye_radius=0.034,
        tail_radii=[0.05, 0.025], tail_mat="accent",
        nose_stations=[(0.0, 1.28 * sc, 1.43 * sc, 0.048 * sc, 0.042 * sc), (0.0, 1.35 * sc, 1.41 * sc, 0.035 * sc, 0.032 * sc)],
        jaw_stations=[(0.0, 0.92 * sc, 1.38 * sc, 0.07 * sc, 0.042 * sc), (0.0, 1.22 * sc, 1.34 * sc, 0.042 * sc, 0.03 * sc)],
        detail_fn=details, death_opts={"body_z": 1.04 * sc, "half_width": 0.26, "leg_len": 1.00 * sc}, max_foot_z=0.44,
    )


# ==============================================================================
# 4, 5, 6, 7. BIPEDAL ORNITHOPODS & STRUTHIOMIMUS (Dryosaurus, Hypsilophodon, Orodromeus, Struthiomimus)
# ==============================================================================

def _build_ornithopod(
    out_path: Path,
    rig_name: str,
    palette: dict,
    sc: float = 1.0,
    long_neck: bool = False,
    feathered_wings: bool = False,
    tail_quills: bool = False,
    cheek_horns: bool = False,
    parrot_beak: bool = False,
) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    hip_z = (1.02 if long_neck else 0.72) * sc
    neck_top_z = (1.76 if long_neck else 1.02) * sc
    neck_top_y = (0.72 if long_neck else 0.66) * sc
    snout_y = (1.06 if long_neck else 0.96) * sc

    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.88 * sc,
        neck_pts=[(0.0, 0.42 * sc, hip_z + 0.10 * sc), (0.0, neck_top_y, neck_top_z), (0.0, snout_y, neck_top_z - 0.04 * sc)],
        jaw_pts=((0.0, neck_top_y + 0.04 * sc, neck_top_z - 0.08 * sc), (0.0, snout_y - 0.04 * sc, neck_top_z - 0.10 * sc)),
        tail_pts=[
            (0.0, -0.38 * sc, hip_z),
            (0.0, -0.94 * sc, hip_z + 0.04 * sc),
            (0.0, -1.52 * sc, hip_z + 0.06 * sc),
            (0.0, -2.06 * sc, hip_z + 0.04 * sc),
        ],
        arm_pts=((0.19 * sc, 0.34 * sc, hip_z + 0.02 * sc), (0.22 * sc, 0.54 * sc, hip_z - 0.24 * sc)),
        leg_pts=[(0.19 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.20 * sc, 0.12 * sc, hip_z * 0.56), (0.20 * sc, -0.08 * sc, hip_z * 0.24), (0.20 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)

    # Torso -> neck -> head
    r_head = (0.105 if long_neck else 0.12) * sc
    stations = [
        (0.0, -0.44 * sc, hip_z, 0.16 * sc, 0.18 * sc),
        (0.0, -0.14 * sc, hip_z + 0.04 * sc, 0.24 * sc, 0.26 * sc),
        (0.0, 0.18 * sc, hip_z + 0.08 * sc, 0.23 * sc, 0.25 * sc),
        (0.0, 0.44 * sc, hip_z + 0.12 * sc, 0.16 * sc, 0.18 * sc),
        (0.0, (0.44 * sc + neck_top_y) * 0.5, (hip_z + 0.12 * sc + neck_top_z) * 0.5, 0.10 * sc, 0.11 * sc),
        (0.0, neck_top_y, neck_top_z, r_head, r_head * 1.08),
        (0.0, (neck_top_y + snout_y) * 0.5, neck_top_z - 0.02 * sc, r_head * 0.72, r_head * (0.95 if parrot_beak else 0.72)),
        (0.0, snout_y, neck_top_z - (0.07 if parrot_beak else 0.04) * sc, r_head * 0.36, r_head * (0.55 if parrot_beak else 0.40)),
    ]
    weights = [
        {"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.8, "Body": 0.2},
        {"Chest": 0.7, "Neck": 0.3}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    fm.sculpt_tube(stations, "coat", weights, segs=12, ridge=0.04 * sc, belly_drop=0.04 * sc, mat_top="back", mat_bot="belly", zone_stations=(0, 5))

    # Horned beak tip & lower jaw
    fm.sculpt_tube(
        [(0.0, snout_y - 0.06 * sc, neck_top_z - 0.03 * sc, r_head * 0.42, r_head * 0.48), (0.0, snout_y + 0.06 * sc, neck_top_z - (0.09 if parrot_beak else 0.05) * sc, r_head * 0.16, r_head * 0.20)],
        "bone", [{"Head": 1.0}] * 2, segs=6, smooth=False,
    )
    fm.sculpt_tube(
        [(0.0, neck_top_y + 0.04 * sc, neck_top_z - 0.08 * sc, r_head * 0.55, r_head * 0.36), (0.0, snout_y - 0.02 * sc, neck_top_z - 0.10 * sc, r_head * 0.28, r_head * 0.24)],
        "belly", [{"Jaw": 1.0}] * 2, segs=6,
    )

    # Long counterbalancing dinosaur tail
    t_st = [
        (0.0, -0.38 * sc, hip_z, 0.16 * sc, 0.17 * sc),
        (0.0, -0.94 * sc, hip_z + 0.04 * sc, 0.11 * sc, 0.12 * sc),
        (0.0, -1.52 * sc, hip_z + 0.06 * sc, 0.07 * sc, 0.08 * sc),
        (0.0, -2.06 * sc, hip_z + 0.04 * sc, 0.03 * sc, 0.035 * sc),
    ]
    t_w = [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}]
    fm.sculpt_tube(t_st, "coat", t_w, segs=8, mat_top="back", mat_bot="belly")

    if feathered_wings:
        # Struthiomimus fanned tail plume & neck crest
        for ang in (-0.22, -0.10, 0.0, 0.10, 0.22):
            fm.sculpt_fur_tuft((ang * 0.25 * sc, -1.55 * sc, hip_z + 0.06 * sc), (ang * 0.90 * sc, -2.28 * sc, hip_z + 0.04 * sc), 0.10 * sc, "accent", {"Tail2": 0.3, "Tail3": 0.7}, thick=0.028 * sc)
        fm.sculpt_fur_tuft((0.0, neck_top_y - 0.04 * sc, neck_top_z + 0.10 * sc), (0.0, neck_top_y - 0.26 * sc, neck_top_z + 0.18 * sc), 0.06 * sc, "accent", {"Head": 1.0}, thick=0.025 * sc)

    if tail_quills:
        # Psittacosaurus iconic stiff vertical tail bristles!
        for qi, (qy, bname) in enumerate([(-0.62, "Tail"), (-0.84, "Tail"), (-1.06, "Tail2"), (-1.28, "Tail2"), (-1.50, "Tail3"), (-1.72, "Tail3")]):
            h = (0.34 - qi * 0.025) * sc
            fm.sculpt_curved_horn([(0.0, qy * sc, hip_z + 0.10 * sc), (0.0, (qy - 0.12) * sc, hip_z + 0.10 * sc + h)], [0.016 * sc, 0.004 * sc], "accent", bname, segs=4)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * r_head * 0.85, neck_top_y + 0.08 * sc, neck_top_z + 0.02 * sc), 0.032 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        if cheek_horns:
            fm.sculpt_curved_horn([(sx * r_head * 0.9, neck_top_y + 0.02 * sc, neck_top_z - 0.04 * sc), (sx * r_head * 1.95, neck_top_y - 0.04 * sc, neck_top_z - 0.06 * sc)], [0.035 * sc, 0.008 * sc], "bone", "Head", segs=5)
        # Forearms (or feathered arm plumes for Struthiomimus)
        fm.sculpt_tube(
            [(sx * 0.19 * sc, 0.34 * sc, hip_z + 0.02 * sc, 0.055 * sc, 0.06 * sc), (sx * 0.22 * sc, 0.48 * sc, hip_z - 0.14 * sc, 0.04 * sc, 0.045 * sc), (sx * 0.22 * sc, 0.56 * sc, hip_z - 0.26 * sc, 0.028 * sc, 0.03 * sc)],
            "coat", [{f"Fore.{side}": 1.0}] * 3, segs=6,
        )
        if feathered_wings:
            fm.sculpt_fur_tuft((sx * 0.22 * sc, 0.44 * sc, hip_z - 0.10 * sc), (sx * 0.28 * sc, 0.24 * sc, hip_z - 0.36 * sc), 0.09 * sc, "accent", {f"Fore.{side}": 1.0}, thick=0.025 * sc)
        # Swift digitigrade hind legs
        fm.sculpt_limb(
            (sx * 0.19 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.20 * sc, 0.12 * sc, hip_z * 0.56),
            (sx * 0.20 * sc, -0.08 * sc, hip_z * 0.24), (sx * 0.20 * sc, 0.06 * sc, 0.03 * sc),
            (0.125 * sc, 0.070 * sc, 0.046 * sc, 0.062 * sc), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.70 * sc, ground_ao_height=0.28 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.26 * sc, 0.52 * sc, 0.26 * sc)),
        ("HitZone_Head", "Head", (0.0, (neck_top_y + snout_y) * 0.5, neck_top_z), (0.16 * sc, 0.24 * sc, 0.18 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.20 * sc, 0.0, hip_z * 0.5), (0.12 * sc, 0.16 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.20 * sc, 0.0, hip_z * 0.5), (0.12 * sc, 0.16 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.21 * sc, 0.44 * sc, hip_z - 0.10 * sc), (0.09 * sc, 0.14 * sc, 0.16 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.21 * sc, 0.44 * sc, hip_z - 0.10 * sc), (0.09 * sc, 0.14 * sc, 0.16 * sc)),
    ])

    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=0.24 * sc)
    fv2.add_action(rig, "Idle", 56, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 28, s_walk, loop=True)
    fv2.add_action(rig, "Run", 18, s_run, loop=True)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.50)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Hit", "Death"], expected_hitzones=6)


def build_dryosaurus(out_path: Path) -> tuple[int, int]:
    return _build_ornithopod(out_path, "Dryosaurus", {
        "coat": (0.48, 0.50, 0.28), "back": (0.24, 0.28, 0.14), "belly": (0.76, 0.72, 0.50),
        "accent": (0.66, 0.48, 0.22), "dark": (0.14, 0.14, 0.10), "bone": (0.78, 0.72, 0.54),
        "eye": (0.90, 0.62, 0.10),
    }, sc=1.08)


def build_hypsilophodon(out_path: Path) -> tuple[int, int]:
    return _build_ornithopod(out_path, "Hypsilophodon", {
        "coat": (0.36, 0.52, 0.30), "back": (0.18, 0.30, 0.16), "belly": (0.78, 0.80, 0.60),
        "accent": (0.78, 0.64, 0.24), "dark": (0.12, 0.16, 0.10), "bone": (0.80, 0.76, 0.58),
        "eye": (0.94, 0.72, 0.12),
    }, sc=0.84)


def build_orodromeus(out_path: Path) -> tuple[int, int]:
    return _build_ornithopod(out_path, "Orodromeus", {
        "coat": (0.64, 0.38, 0.24), "back": (0.36, 0.18, 0.12), "belly": (0.84, 0.74, 0.58),
        "accent": (0.78, 0.54, 0.30), "dark": (0.18, 0.12, 0.10), "bone": (0.82, 0.74, 0.60),
        "eye": (0.88, 0.52, 0.12),
    }, sc=0.78)


def build_struthiomimus(out_path: Path) -> tuple[int, int]:
    return _build_ornithopod(out_path, "Struthiomimus", {
        "coat": (0.68, 0.56, 0.36), "back": (0.32, 0.26, 0.20), "belly": (0.86, 0.80, 0.66),
        "accent": (0.58, 0.30, 0.18), "dark": (0.16, 0.14, 0.13), "bone": (0.86, 0.72, 0.34),
        "eye": (0.94, 0.76, 0.12),
    }, sc=1.18, long_neck=True, feathered_wings=True)


def build_psittacosaurus(out_path: Path) -> tuple[int, int]:
    return _build_ornithopod(out_path, "Psittacosaurus", {
        "coat": (0.52, 0.42, 0.28), "back": (0.28, 0.20, 0.14), "belly": (0.78, 0.72, 0.54),
        "accent": (0.20, 0.16, 0.12), "dark": (0.14, 0.12, 0.10), "bone": (0.84, 0.76, 0.58),
        "eye": (0.86, 0.56, 0.12),
    }, sc=0.92, tail_quills=True, cheek_horns=True, parrot_beak=True)


# ==============================================================================
# 8. MAIASAURA (Large Duck-Billed Hadrosaur Grazer)
# ==============================================================================

def build_maiasaura(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.44, 0.48, 0.32),
        "back": (0.24, 0.28, 0.18),
        "belly": (0.72, 0.68, 0.50),
        "accent": (0.66, 0.52, 0.28),
        "dark": (0.14, 0.14, 0.12),
        "bone": (0.74, 0.68, 0.50),
        "nose": (0.30, 0.32, 0.22),
        "inner_ear": (0.34, 0.34, 0.24),
        "brow": (0.26, 0.30, 0.18),
        "eye": (0.88, 0.62, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        # Broad duck-bill hadrosaur snout flare + subtle Maiasaura brow crest
        fm.sculpt_tube([(0.0, 1.56, 1.44, 0.14, 0.09), (0.0, 1.84, 1.38, 0.16, 0.07)], "bone", [{"Head": 1.0}] * 2, segs=8, smooth=False)
        fm.sculpt_fur_tuft((0.0, 1.38, 1.62), (0.0, 1.24, 1.72), 0.11, "accent", {"Head": 1.0}, thick=0.05)

    return rfv2.build_quadruped_fauna(
        out_path, "Maiasaura", palette,
        hip_z=1.18, chest_z=1.12,
        neck_base=(0.0, 0.72, 1.16), head_base=(0.0, 1.24, 1.52), muzzle=(0.0, 1.82, 1.38),
        jaw_head=(0.0, 1.28, 1.38), jaw_tail=(0.0, 1.74, 1.30),
        ear_base=(0.14, 1.22, 1.54), ear_tip=(0.18, 1.18, 1.58),
        tail_pts=[(0.0, -0.92, 1.18), (0.0, -1.62, 1.08), (0.0, -2.32, 0.96), (0.0, -2.92, 0.86)],
        fore_pts=[(0.30, 0.66, 0.98), (0.32, 0.62, 0.54), (0.32, 0.66, 0.22), (0.32, 0.70, 0.0)],
        hind_pts=[(0.34, -0.58, 1.14), (0.36, -0.36, 0.64), (0.36, -0.66, 0.26), (0.36, -0.52, 0.0)],
        body_stations=[
            (0.0, -0.96, 1.18, 0.28, 0.34),
            (0.0, -0.56, 1.24, 0.44, 0.50),
            (0.0, -0.06, 1.22, 0.46, 0.52),
            (0.0, 0.42, 1.16, 0.38, 0.44),
            (0.0, 0.78, 1.20, 0.26, 0.30),
            (0.0, 1.06, 1.40, 0.19, 0.22),
            (0.0, 1.32, 1.54, 0.18, 0.19),
            (0.0, 1.58, 1.46, 0.14, 0.12),
        ],
        body_weights=[
            {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.55, "Chest": 0.45},
            {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.6, "Neck": 0.4}, {"Neck": 0.8, "Head": 0.2},
            {"Head": 1.0}, {"Head": 1.0},
        ],
        fore_radii=(0.14, 0.095, 0.072, 0.088), hind_radii=(0.24, 0.145, 0.095, 0.12),
        foot_style="hoof", ear_width=0.04, eye_pos=(0.15, 1.42, 1.54), eye_radius=0.042,
        tail_radii=[0.26, 0.18, 0.11, 0.05], tail_mat="coat",
        jaw_stations=[(0.0, 1.30, 1.38, 0.12, 0.07), (0.0, 1.72, 1.30, 0.11, 0.055)],
        detail_fn=details, gait_opts={"walk_amp": 0.36, "run_amp": 0.60, "heavy": True, "gallop": False},
        death_opts={"body_z": 1.12, "half_width": 0.48, "leg_len": 1.10}, max_foot_z=0.54,
    )


# ==============================================================================
# 9. JEFFERSON GROUND SLOTH (Shaggy Giant Megalonyx w/ Huge Digging Claws)
# ==============================================================================

def build_jefferson_ground_sloth(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.34, 0.25, 0.18),
        "back": (0.20, 0.14, 0.10),
        "belly": (0.48, 0.38, 0.28),
        "accent": (0.58, 0.46, 0.34),
        "dark": (0.11, 0.09, 0.08),
        "bone": (0.86, 0.80, 0.66),
        "nose": (0.10, 0.08, 0.08),
        "inner_ear": (0.36, 0.26, 0.22),
        "brow": (0.18, 0.12, 0.09),
        "eye": (0.14, 0.10, 0.07),
    }

    def details(fm: fv2.FaunaMesh):
        # Shaggy shoulder & back fur cape + huge curved sloth digging claws on forefeet
        for cy, cz, b in [(0.56, 1.18, "Chest"), (0.24, 1.24, "Chest"), (-0.16, 1.22, "Body")]:
            fm.sculpt_fur_tuft((0.0, cy, cz), (0.0, cy - 0.26, cz + 0.16), 0.24, "back", {b: 1.0}, thick=0.10)
        for sx, side in [(1.0, "L"), (-1.0, "R")]:
            for cx in (-0.08, 0.0, 0.08):
                fm.sculpt_curved_horn(
                    [(sx * 0.36 + cx, 0.66, 0.08), (sx * 0.36 + cx, 0.88, 0.04), (sx * 0.36 + cx, 0.96, 0.01)],
                    [0.032, 0.022, 0.005], "bone", f"FootFore.{side}", segs=4,
                )

    return rfv2.build_quadruped_fauna(
        out_path, "JeffersonGroundSloth", palette,
        hip_z=0.92, chest_z=0.98,
        neck_base=(0.0, 0.62, 1.02), head_base=(0.0, 0.92, 1.06), muzzle=(0.0, 1.22, 0.98),
        jaw_head=(0.0, 0.94, 0.92), jaw_tail=(0.0, 1.18, 0.88),
        ear_base=(0.16, 0.92, 1.14), ear_tip=(0.24, 0.88, 1.20),
        tail_pts=[(0.0, -0.78, 0.78), (0.0, -1.16, 0.46), (0.0, -1.46, 0.16)],
        fore_pts=[(0.34, 0.56, 0.86), (0.36, 0.52, 0.46), (0.36, 0.58, 0.18), (0.36, 0.64, 0.0)],
        hind_pts=[(0.36, -0.56, 0.86), (0.38, -0.44, 0.46), (0.38, -0.58, 0.18), (0.38, -0.50, 0.0)],
        body_stations=[
            (0.0, -0.82, 0.88, 0.34, 0.36),
            (0.0, -0.46, 0.96, 0.48, 0.48),
            (0.0, 0.02, 0.98, 0.46, 0.48),
            (0.0, 0.46, 0.98, 0.40, 0.42),
            (0.0, 0.76, 1.02, 0.26, 0.28),
            (0.0, 1.00, 1.06, 0.20, 0.20),
            (0.0, 1.22, 0.98, 0.13, 0.12),
        ],
        body_weights=[
            {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
            {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0},
        ],
        fore_radii=(0.18, 0.13, 0.10, 0.12), hind_radii=(0.22, 0.15, 0.11, 0.13),
        foot_style="paw", ear_width=0.06, eye_pos=(0.14, 1.06, 1.08), eye_radius=0.032,
        tail_radii=[0.20, 0.14, 0.08], tail_mat="back",
        nose_stations=[(0.0, 1.18, 0.98, 0.085, 0.075), (0.0, 1.26, 0.96, 0.065, 0.06)],
        jaw_stations=[(0.0, 0.96, 0.92, 0.12, 0.065), (0.0, 1.18, 0.88, 0.08, 0.048)],
        detail_fn=details, gait_opts={"walk_amp": 0.34, "run_amp": 0.54, "heavy": True, "gallop": False},
        death_opts={"body_z": 0.88, "half_width": 0.46, "leg_len": 0.86}, max_foot_z=0.50,
    )


# ==============================================================================
# 10. GLYPTOTHERIUM (Armored Giant Prehistoric Armadillo / Glyptodont)
# ==============================================================================

def build_glyptotherium(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.48, 0.42, 0.34),   # Armored osteoderm dome
        "back": (0.30, 0.26, 0.20),   # Dark shell banding
        "belly": (0.36, 0.30, 0.24),
        "accent": (0.64, 0.56, 0.44), # Pale carapace scute rim & head shield
        "dark": (0.14, 0.12, 0.10),
        "bone": (0.76, 0.70, 0.56),
        "nose": (0.18, 0.16, 0.14),
        "inner_ear": (0.34, 0.28, 0.24),
        "brow": (0.28, 0.24, 0.18),
        "eye": (0.12, 0.10, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic high armored carapace shell dome + cranial helmet shield + ringed armored tail
        shell_st = [
            (0.0, -0.92, 0.46, 0.40, 0.22),
            (0.0, -0.56, 0.66, 0.64, 0.44),
            (0.0, -0.06, 0.74, 0.72, 0.52),
            (0.0, 0.44, 0.68, 0.66, 0.44),
            (0.0, 0.78, 0.52, 0.44, 0.24),
        ]
        fm.sculpt_tube(shell_st, "coat", [{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.55, "Chest": 0.45}, {"Chest": 0.85, "Body": 0.15}, {"Chest": 1.0}], segs=14, ridge=0.05, mat_top="back", mat_bot="accent")
        # Cranial armor cap on forehead
        fm.sculpt_tube([(0.0, 0.94, 0.66, 0.18, 0.08), (0.0, 1.18, 0.62, 0.15, 0.07)], "accent", [{"Head": 1.0}] * 2, segs=8)
        # Bony carapace rim bumps
        for cy, mx, b in [(-0.56, 0.62, "Body"), (-0.12, 0.70, "Body"), (0.32, 0.64, "Chest")]:
            for sx in (-1.0, 1.0):
                fm.sculpt_fur_tuft((sx * mx, cy, 0.42), (sx * (mx + 0.08), cy - 0.04, 0.36), 0.09, "accent", {b: 1.0}, thick=0.05)

    return rfv2.build_quadruped_fauna(
        out_path, "Glyptotherium", palette,
        hip_z=0.46, chest_z=0.48,
        neck_base=(0.0, 0.72, 0.48), head_base=(0.0, 0.96, 0.52), muzzle=(0.0, 1.24, 0.44),
        jaw_head=(0.0, 0.98, 0.40), jaw_tail=(0.0, 1.20, 0.36),
        ear_base=(0.14, 0.94, 0.58), ear_tip=(0.22, 0.90, 0.64),
        tail_pts=[(0.0, -0.88, 0.42), (0.0, -1.28, 0.28), (0.0, -1.64, 0.14)],
        fore_pts=[(0.42, 0.48, 0.42), (0.44, 0.46, 0.22), (0.44, 0.48, 0.09), (0.44, 0.52, 0.0)],
        hind_pts=[(0.44, -0.52, 0.42), (0.46, -0.44, 0.22), (0.46, -0.54, 0.09), (0.46, -0.48, 0.0)],
        body_stations=[
            (0.0, -0.78, 0.46, 0.36, 0.28),
            (0.0, 0.0, 0.50, 0.48, 0.34),
            (0.0, 0.68, 0.48, 0.34, 0.26),
            (0.0, 0.98, 0.52, 0.18, 0.17),
            (0.0, 1.24, 0.44, 0.12, 0.11),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.16, 0.13, 0.10, 0.12), hind_radii=(0.18, 0.14, 0.11, 0.13),
        foot_style="paw", ear_width=0.05, eye_pos=(0.14, 1.08, 0.54), eye_radius=0.030,
        tail_radii=[0.16, 0.12, 0.07], tail_mat="accent",
        nose_stations=[(0.0, 1.20, 0.44, 0.08, 0.07), (0.0, 1.28, 0.42, 0.06, 0.055)],
        detail_fn=details, gait_opts={"walk_amp": 0.28, "run_amp": 0.46, "heavy": True, "gallop": False},
        death_opts={"body_z": 0.34, "half_width": 0.68, "leg_len": 0.42, "low_crawler": True}, max_foot_z=0.36,
    )


# ==============================================================================
# 11. RED FOX (Sleek Russet Vulpine Predator w/ White-Tipped Bushy Tail + Bite)
# ==============================================================================

def build_red_fox(out_path: Path) -> tuple[int, int]:
    sc = 0.62
    palette = {
        "coat": (0.80, 0.34, 0.12),   # Vibrant russet-orange fox coat
        "back": (0.56, 0.20, 0.08),
        "belly": (0.94, 0.90, 0.84),  # Crisp white throat, chest & tail tip
        "accent": (0.95, 0.92, 0.86),
        "dark": (0.08, 0.07, 0.07),   # Black stockings & ear tips
        "bone": (0.92, 0.88, 0.80),
        "nose": (0.06, 0.05, 0.05),
        "inner_ear": (0.86, 0.78, 0.72),
        "brow": (0.54, 0.20, 0.08),
        "eye": (0.86, 0.56, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        # Plush white-tipped fox brush tail
        fm.sculpt_tube([(0.0, -1.10 * sc, 0.64 * sc, 0.13 * sc, 0.13 * sc), (0.0, -1.46 * sc, 0.50 * sc, 0.11 * sc, 0.11 * sc), (0.0, -1.68 * sc, 0.42 * sc, 0.04 * sc, 0.04 * sc)], "accent", [{"Tail2": 1.0}] * 3, segs=7)

    return rfv2.build_quadruped_fauna(
        out_path, "RedFox", palette,
        hip_z=0.66 * sc, chest_z=0.70 * sc,
        neck_base=(0.0, 0.44 * sc, 0.72 * sc), head_base=(0.0, 0.72 * sc, 0.86 * sc), muzzle=(0.0, 1.16 * sc, 0.78 * sc),
        jaw_head=(0.0, 0.76 * sc, 0.74 * sc), jaw_tail=(0.0, 1.08 * sc, 0.70 * sc),
        ear_base=(0.11 * sc, 0.70 * sc, 0.94 * sc), ear_tip=(0.24 * sc, 0.66 * sc, 1.24 * sc),
        tail_pts=[(0.0, -0.72 * sc, 0.70 * sc), (0.0, -1.12 * sc, 0.64 * sc), (0.0, -1.52 * sc, 0.48 * sc)],
        fore_pts=[(0.16 * sc, 0.38 * sc, 0.66 * sc), (0.17 * sc, 0.36 * sc, 0.36 * sc), (0.17 * sc, 0.40 * sc, 0.14 * sc), (0.17 * sc, 0.44 * sc, 0.0)],
        hind_pts=[(0.17 * sc, -0.48 * sc, 0.66 * sc), (0.18 * sc, -0.34 * sc, 0.36 * sc), (0.18 * sc, -0.54 * sc, 0.15 * sc), (0.18 * sc, -0.44 * sc, 0.0)],
        body_stations=[
            (0.0, -0.74 * sc, 0.68 * sc, 0.13 * sc, 0.14 * sc),
            (0.0, -0.44 * sc, 0.70 * sc, 0.20 * sc, 0.22 * sc),
            (0.0, -0.08 * sc, 0.68 * sc, 0.19 * sc, 0.21 * sc),
            (0.0, 0.28 * sc, 0.72 * sc, 0.21 * sc, 0.24 * sc),
            (0.0, 0.52 * sc, 0.76 * sc, 0.18 * sc, 0.20 * sc),
            (0.0, 0.76 * sc, 0.86 * sc, 0.16 * sc, 0.15 * sc),
            (0.0, 0.98 * sc, 0.82 * sc, 0.095 * sc, 0.088 * sc),
            (0.0, 1.18 * sc, 0.78 * sc, 0.052 * sc, 0.048 * sc),
        ],
        body_weights=[
            {"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5},
            {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25},
            {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0},
        ],
        fore_radii=(0.072, 0.048, 0.036, 0.046), hind_radii=(0.086, 0.052, 0.038, 0.046),
        foot_style="paw", ear_width=0.075, eye_pos=(0.11 * sc, 0.88 * sc, 0.88 * sc), eye_radius=0.030,
        tail_radii=[0.08, 0.12, 0.09], tail_mat="coat",
        nose_stations=[(0.0, 1.16 * sc, 0.79 * sc, 0.04 * sc, 0.036 * sc), (0.0, 1.22 * sc, 0.78 * sc, 0.028 * sc, 0.026 * sc)],
        jaw_stations=[(0.0, 0.78 * sc, 0.74 * sc, 0.07 * sc, 0.04 * sc), (0.0, 1.08 * sc, 0.70 * sc, 0.042 * sc, 0.03 * sc)],
        detail_fn=details, sig_clip=("Bite", 20, rfv2.make_bite_anim(0.7)),
        death_opts={"body_z": 0.66 * sc, "half_width": 0.20, "leg_len": 0.66 * sc}, max_foot_z=0.38,
    )


# ==============================================================================
# 12 & 13. BIRDS (Barn Owl & Grey Partridge w/ Takeoff)
# ==============================================================================

def _build_bird(out_path: Path, rig_name: str, palette: dict, scale: float = 1.0, upright: bool = False, heart_face: bool = False) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=scale, upright=upright)
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)
    s = scale

    if upright:
        # Barn Owl upright silhouette
        st = [
            (0.0, -0.06 * s, 0.16 * s, 0.11 * s, 0.11 * s),
            (0.0, 0.0, 0.30 * s, 0.15 * s, 0.14 * s),
            (0.0, 0.03 * s, 0.44 * s, 0.13 * s, 0.12 * s),
            (0.0, 0.04 * s, 0.56 * s, 0.14 * s, 0.13 * s),
            (0.0, 0.06 * s, 0.64 * s, 0.09 * s, 0.08 * s),
        ]
        ws = [{"Body": 1.0}, {"Body": 0.6, "Chest": 0.4}, {"Chest": 0.7, "Neck": 0.3}, {"Head": 1.0}, {"Head": 1.0}]
        fm.sculpt_tube(st, "coat", ws, segs=12, mat_top="back", mat_bot="belly")
        if heart_face:
            # Iconic Barn Owl pale heart-shaped facial disc
            fm.sculpt_tube([(0.0, 0.10 * s, 0.56 * s, 0.14 * s, 0.12 * s), (0.0, 0.16 * s, 0.56 * s, 0.11 * s, 0.09 * s)], "accent", [{"Head": 1.0}] * 2, segs=10)
        # Hooked raptor beak
        fm.sculpt_curved_horn([(0.0, 0.15 * s, 0.55 * s), (0.0, 0.22 * s, 0.52 * s), (0.0, 0.23 * s, 0.48 * s)], [0.032 * s, 0.018 * s, 0.005 * s], "bone", "Head", segs=5)
        fm.sculpt_tube([(0.0, -0.08 * s, 0.22 * s, 0.08 * s, 0.04 * s), (0.0, -0.24 * s, 0.06 * s, 0.06 * s, 0.02 * s)], "back", [{"Tail": 1.0}] * 2, segs=6)
        eye_p = (0.062 * s, 0.16 * s, 0.58 * s)
    else:
        # Grey Partridge plump gamebird silhouette
        st = [
            (0.0, -0.18 * s, 0.22 * s, 0.11 * s, 0.10 * s),
            (0.0, -0.02 * s, 0.24 * s, 0.16 * s, 0.15 * s),
            (0.0, 0.14 * s, 0.28 * s, 0.14 * s, 0.14 * s),
            (0.0, 0.22 * s, 0.38 * s, 0.085 * s, 0.085 * s),
            (0.0, 0.26 * s, 0.44 * s, 0.082 * s, 0.080 * s),
        ]
        ws = [{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 0.6, "Head": 0.4}, {"Head": 1.0}]
        fm.sculpt_tube(st, "coat", ws, segs=12, mat_top="back", mat_bot="belly")
        fm.sculpt_curved_horn([(0.0, 0.32 * s, 0.43 * s), (0.0, 0.40 * s, 0.41 * s)], [0.028 * s, 0.005 * s], "bone", "Head", segs=5)
        fm.sculpt_tube([(0.0, -0.16 * s, 0.22 * s, 0.08 * s, 0.04 * s), (0.0, -0.34 * s, 0.27 * s, 0.06 * s, 0.02 * s)], "accent", [{"Tail": 1.0}] * 2, segs=6)
        eye_p = (0.068 * s, 0.28 * s, 0.45 * s)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * eye_p[0], eye_p[1], eye_p[2]), 0.026 * s, sx, "eye", "glint", "brow", "Head", brow=False)
        if upright:
            fm.sculpt_tube([(sx * 0.12 * s, 0.02 * s, 0.42 * s, 0.055 * s, 0.10 * s), (sx * 0.16 * s, -0.06 * s, 0.26 * s, 0.045 * s, 0.11 * s), (sx * 0.14 * s, -0.14 * s, 0.12 * s, 0.025 * s, 0.06 * s)], "back", [{f"Wing.{side}": 1.0}] * 3, segs=7)
            fm.sculpt_tube([(sx * 0.065 * s, 0.0, 0.20 * s, 0.036 * s, 0.036 * s), (sx * 0.065 * s, 0.01 * s, 0.09 * s, 0.022 * s, 0.022 * s), (sx * 0.065 * s, 0.02 * s, 0.01 * s, 0.032 * s, 0.018 * s)], "bone", [{f"Hind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}], segs=6, flat_bottom_z=0.0)
        else:
            fm.sculpt_tube([(sx * 0.13 * s, 0.06 * s, 0.26 * s, 0.048 * s, 0.09 * s), (sx * 0.16 * s, -0.08 * s, 0.24 * s, 0.040 * s, 0.09 * s), (sx * 0.12 * s, -0.22 * s, 0.22 * s, 0.024 * s, 0.05 * s)], "back", [{f"Wing.{side}": 1.0}] * 3, segs=7)
            fm.sculpt_tube([(sx * 0.065 * s, 0.0, 0.18 * s, 0.030 * s, 0.030 * s), (sx * 0.065 * s, -0.02 * s, 0.08 * s, 0.018 * s, 0.018 * s), (sx * 0.065 * s, 0.02 * s, 0.01 * s, 0.028 * s, 0.014 * s)], "bone", [{f"Hind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}], segs=6, flat_bottom_z=0.0)

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.35 * s, ground_ao_height=0.16 * s)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.26 * s), (0.18 * s, 0.22 * s, 0.20 * s)),
        ("HitZone_Head", "Head", (0.0, 0.08 * s if upright else 0.26 * s, 0.54 * s if upright else 0.42 * s), (0.12 * s, 0.14 * s, 0.12 * s)),
        ("HitZone_Legs_HL", "Hind.L", (0.07 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_HR", "Hind.R", (-0.07 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_FL", "Wing.L", (0.14 * s, 0.0, 0.26 * s), (0.06 * s, 0.14 * s, 0.12 * s)),
        ("HitZone_Legs_FR", "Wing.R", (-0.14 * s, 0.0, 0.26 * s), (0.06 * s, 0.14 * s, 0.12 * s)),
    ])

    s_idle, s_walk, s_takeoff, s_hit, s_death = rfv2.make_bird_anims(scale=s)
    fv2.add_action(rig, "Idle", 52, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 26, s_walk, loop=True)
    fv2.add_action(rig, "Takeoff", 26, s_takeoff, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 28, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.35)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Takeoff", "Hit", "Death"], expected_hitzones=6)


def build_barn_owl(out_path: Path) -> tuple[int, int]:
    return _build_bird(out_path, "BarnOwl", {
        "coat": (0.86, 0.78, 0.64), "back": (0.64, 0.44, 0.22), "belly": (0.94, 0.91, 0.84),
        "accent": (0.96, 0.94, 0.90), "dark": (0.18, 0.16, 0.14), "bone": (0.80, 0.72, 0.48),
        "eye": (0.05, 0.04, 0.04),
    }, scale=0.82, upright=True, heart_face=True)


def build_grey_partridge(out_path: Path) -> tuple[int, int]:
    return _build_bird(out_path, "GreyPartridge", {
        "coat": (0.50, 0.46, 0.42), "back": (0.36, 0.28, 0.20), "belly": (0.68, 0.64, 0.56),
        "accent": (0.68, 0.34, 0.16), "dark": (0.20, 0.16, 0.14), "bone": (0.58, 0.52, 0.42),
        "eye": (0.10, 0.08, 0.06),
    }, scale=0.78, upright=False)


# ==============================================================================
# 14, 15, 16, 17, 18. SMALL MAMMALS (Hare, Nuralagus, Paenemarmota, Hedgehog, Harvest Mouse)
# ==============================================================================

def _build_small_mammal(
    out_path: Path,
    rig_name: str,
    palette: dict,
    sc: float,
    ear_len: float = 0.28,
    ear_w: float = 0.06,
    long_tail: bool = False,
    spiny_back: bool = False,
    incisors: bool = False,
    add_hop: bool = False,
) -> tuple[int, int]:
    def details(fm: fv2.FaunaMesh):
        if spiny_back:
            # Layered stylized hedgehog spine diamond blades across dome
            for cy in (-0.32, -0.14, 0.04, 0.22, 0.36):
                for sx in (-0.22, -0.10, 0.0, 0.10, 0.22):
                    z_base = (0.48 - abs(sx) * 0.45) * sc
                    b = "Body" if cy < 0.0 else "Chest"
                    fm.sculpt_fur_tuft(
                        (sx * sc, cy * sc, z_base),
                        (sx * 1.45 * sc, (cy - 0.16) * sc, z_base + 0.16 * sc),
                        0.055 * sc, "accent" if (int(abs(cy * 10)) % 2 == 0) else "back", {b: 1.0}, thick=0.03 * sc,
                    )
        if incisors:
            for sx in (-1.0, 1.0):
                fm.sculpt_curved_horn([(sx * 0.03 * sc, 0.72 * sc, 0.40 * sc), (sx * 0.03 * sc, 0.74 * sc, 0.30 * sc)], [0.018 * sc, 0.008 * sc], "bone", "Head", segs=4)

    tail_pts = (
        [(0.0, -0.44 * sc, 0.32 * sc), (0.0, -0.84 * sc, 0.24 * sc), (0.0, -1.24 * sc, 0.20 * sc)]
        if long_tail else
        [(0.0, -0.44 * sc, 0.36 * sc), (0.0, -0.58 * sc, 0.40 * sc)]
    )
    tail_r = [0.04 * sc, 0.025 * sc, 0.014 * sc] if long_tail else [0.09 * sc, 0.06 * sc]
    return rfv2.build_quadruped_fauna(
        out_path, rig_name, palette,
        hip_z=0.36 * sc, chest_z=0.38 * sc,
        neck_base=(0.0, 0.28 * sc, 0.40 * sc), head_base=(0.0, 0.48 * sc, 0.48 * sc), muzzle=(0.0, 0.74 * sc, 0.44 * sc),
        jaw_head=(0.0, 0.50 * sc, 0.40 * sc), jaw_tail=(0.0, 0.68 * sc, 0.38 * sc),
        ear_base=(0.09 * sc, 0.46 * sc, 0.56 * sc), ear_tip=(0.15 * sc, (0.40 - ear_len * 0.3) * sc, (0.56 + ear_len) * sc),
        tail_pts=tail_pts,
        fore_pts=[(0.14 * sc, 0.24 * sc, 0.32 * sc), (0.15 * sc, 0.22 * sc, 0.16 * sc), (0.15 * sc, 0.25 * sc, 0.07 * sc), (0.15 * sc, 0.28 * sc, 0.0)],
        hind_pts=[(0.16 * sc, -0.28 * sc, 0.34 * sc), (0.17 * sc, -0.18 * sc, 0.18 * sc), (0.17 * sc, -0.30 * sc, 0.08 * sc), (0.17 * sc, -0.20 * sc, 0.0)],
        body_stations=[
            (0.0, -0.46 * sc, 0.36 * sc, 0.18 * sc, 0.20 * sc),
            (0.0, -0.20 * sc, 0.40 * sc, 0.26 * sc, 0.27 * sc),
            (0.0, 0.10 * sc, 0.40 * sc, 0.24 * sc, 0.25 * sc),
            (0.0, 0.34 * sc, 0.44 * sc, 0.18 * sc, 0.19 * sc),
            (0.0, 0.54 * sc, 0.50 * sc, 0.15 * sc, 0.15 * sc),
            (0.0, 0.76 * sc, 0.44 * sc, 0.075 * sc, 0.070 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.7, "Body": 0.3}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.068 * sc, 0.048 * sc, 0.036 * sc, 0.046 * sc),
        hind_radii=(0.095 * sc, 0.058 * sc, 0.042 * sc, 0.056 * sc),
        foot_style="paw", ear_width=ear_w * sc, eye_pos=(0.11 * sc, 0.60 * sc, 0.52 * sc), eye_radius=0.032 * sc,
        tail_radii=tail_r, tail_mat="accent" if not long_tail else "back",
        nose_stations=[(0.0, 0.74 * sc, 0.45 * sc, 0.042 * sc, 0.036 * sc), (0.0, 0.80 * sc, 0.44 * sc, 0.030 * sc, 0.028 * sc)],
        jaw_stations=[(0.0, 0.52 * sc, 0.40 * sc, 0.075 * sc, 0.04 * sc), (0.0, 0.70 * sc, 0.38 * sc, 0.045 * sc, 0.03 * sc)],
        detail_fn=details,
        sig_clip=("Hop", 18, rfv2.make_hop_anim(sc)) if add_hop else None,
        death_opts={"body_z": 0.30 * sc, "half_width": 0.22 * sc, "leg_len": 0.34 * sc, "low_crawler": True},
        max_foot_z=0.35,
    )


def build_european_hare(out_path: Path) -> tuple[int, int]:
    return _build_small_mammal(out_path, "EuropeanHare", {
        "coat": (0.58, 0.46, 0.32), "back": (0.38, 0.28, 0.18), "belly": (0.86, 0.82, 0.74),
        "accent": (0.94, 0.92, 0.88), "dark": (0.14, 0.12, 0.10), "bone": (0.86, 0.82, 0.74),
        "inner_ear": (0.68, 0.52, 0.46), "eye": (0.28, 0.18, 0.08),
    }, sc=0.68, ear_len=0.42, ear_w=0.075, add_hop=True)


def build_nuralagus(out_path: Path) -> tuple[int, int]:
    return _build_small_mammal(out_path, "Nuralagus", {
        "coat": (0.54, 0.38, 0.24), "back": (0.34, 0.22, 0.14), "belly": (0.78, 0.70, 0.58),
        "accent": (0.84, 0.78, 0.68), "dark": (0.16, 0.12, 0.10), "bone": (0.86, 0.82, 0.72),
        "inner_ear": (0.62, 0.46, 0.40), "eye": (0.18, 0.12, 0.08),
    }, sc=0.96, ear_len=0.22, ear_w=0.07, add_hop=True)


def build_paenemarmota(out_path: Path) -> tuple[int, int]:
    return _build_small_mammal(out_path, "Paenemarmota", {
        "coat": (0.52, 0.36, 0.22), "back": (0.26, 0.18, 0.12), "belly": (0.72, 0.56, 0.38),
        "accent": (0.42, 0.28, 0.16), "dark": (0.12, 0.10, 0.08), "bone": (0.94, 0.88, 0.70),
        "inner_ear": (0.54, 0.40, 0.34), "eye": (0.10, 0.08, 0.06),
    }, sc=0.88, ear_len=0.10, ear_w=0.06, long_tail=True, incisors=True)


def build_european_hedgehog(out_path: Path) -> tuple[int, int]:
    return _build_small_mammal(out_path, "EuropeanHedgehog", {
        "coat": (0.44, 0.36, 0.28), "back": (0.20, 0.16, 0.13), "belly": (0.60, 0.52, 0.42),
        "accent": (0.78, 0.72, 0.60), "dark": (0.10, 0.09, 0.08), "bone": (0.82, 0.78, 0.68),
        "inner_ear": (0.48, 0.38, 0.34), "eye": (0.06, 0.05, 0.05),
    }, sc=0.52, ear_len=0.08, ear_w=0.05, spiny_back=True)


def build_harvest_mouse(out_path: Path) -> tuple[int, int]:
    return _build_small_mammal(out_path, "HarvestMouse", {
        "coat": (0.74, 0.46, 0.20), "back": (0.54, 0.30, 0.12), "belly": (0.94, 0.90, 0.84),
        "accent": (0.88, 0.72, 0.58), "dark": (0.22, 0.16, 0.14), "bone": (0.92, 0.88, 0.80),
        "inner_ear": (0.82, 0.60, 0.56), "eye": (0.04, 0.04, 0.04),
    }, sc=0.40, ear_len=0.18, ear_w=0.10, long_tail=True)


# ==============================================================================
# 19. EUROPEAN GRASS SNAKE (Olive Serpent w/ Pale Yellow Neck Collar + Slither)
# ==============================================================================

def build_european_grass_snake(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    palette = {
        "coat": (0.28, 0.38, 0.22),   # Olive-green grass snake
        "back": (0.14, 0.20, 0.11),   # Dark dorsal bars
        "belly": (0.68, 0.66, 0.50),
        "accent": (0.92, 0.84, 0.34), # Iconic bright yellow-cream grass snake neck collar!
        "dark": (0.07, 0.08, 0.06),
        "bone": (0.88, 0.84, 0.74),
        "eye": (0.92, 0.74, 0.12),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_snake_bones(length=1.45, n_segs=8)
    rig = fv2.build_quadruped_rig("EuropeanGrassSnake", bones)
    fm = fv2.FaunaMesh(mats)

    # Sinuous tapering serpent body with distinct yellow collar ring behind head
    stations = [
        (0.0, -0.84, 0.025, 0.014, 0.012),
        (0.0, -0.64, 0.032, 0.024, 0.020),
        (0.0, -0.44, 0.038, 0.034, 0.028),
        (0.0, -0.24, 0.042, 0.042, 0.034),
        (0.0, -0.02, 0.044, 0.046, 0.038),
        (0.0, 0.20, 0.045, 0.046, 0.038),
        (0.0, 0.42, 0.052, 0.040, 0.034),
        (0.0, 0.56, 0.062, 0.042, 0.036),   # Yellow collar station!
        (0.0, 0.66, 0.066, 0.052, 0.038),   # Triangular head
        (0.0, 0.78, 0.062, 0.030, 0.024),   # Snout
    ]
    weights = [
        {"Tail6": 1.0}, {"Tail5": 1.0}, {"Tail4": 1.0}, {"Tail3": 1.0},
        {"Tail2": 1.0}, {"Tail": 1.0}, {"Body": 1.0},
        {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0},
    ]
    smats = ["coat", "coat", "back", "coat", "back", "coat", "coat", "accent", "back", "coat"]
    fm.sculpt_tube(stations, "coat", weights, segs=8, flat_bottom_z=0.0, station_mats=smats)

    for sx in (-1.0, 1.0):
        fm.sculpt_eye((sx * 0.038, 0.68, 0.082), 0.014, sx, "eye", "glint", "brow", "Head", brow=False)

    mesh_obj = fm.build_skinned_mesh("EuropeanGrassSnakeMesh", rig, max_ao_dist=0.25, ground_ao_height=0.08)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.05), (0.12, 0.60, 0.06)),
        ("HitZone_Head", "Head", (0.0, 0.68, 0.06), (0.08, 0.14, 0.06)),
    ])

    s_idle, s_slither, s_strike, s_hit, s_death = rfv2.make_snake_anims(n_tail=6)
    fv2.add_action(rig, "Idle", 56, s_idle, loop=True)
    fv2.add_action(rig, "Slither", 32, s_slither, loop=True)
    fv2.add_action(rig, "Strike", 24, s_strike, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 28, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "european_grass_snake", max_foot_z=0.20, low_crawler=True)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Slither-loop", "Strike", "Hit", "Death"], expected_hitzones=2)


# ==============================================================================
# DRIVER
# ==============================================================================

BUILDERS = {
    "elk_wapiti": build_elk_wapiti,
    "western_horse": build_western_horse,
    "stockoceros": build_stockoceros,
    "dryosaurus": build_dryosaurus,
    "hypsilophodon": build_hypsilophodon,
    "orodromeus": build_orodromeus,
    "struthiomimus": build_struthiomimus,
    "maiasaura": build_maiasaura,
    "jefferson_ground_sloth": build_jefferson_ground_sloth,
    "glyptotherium": build_glyptotherium,
    "psittacosaurus": build_psittacosaurus,
    "red_fox": build_red_fox,
    "barn_owl": build_barn_owl,
    "grey_partridge": build_grey_partridge,
    "european_hare": build_european_hare,
    "nuralagus": build_nuralagus,
    "paenemarmota": build_paenemarmota,
    "european_hedgehog": build_european_hedgehog,
    "harvest_mouse": build_harvest_mouse,
    "european_grass_snake": build_european_grass_snake,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}

    print("=== Generating Awakening Valley Regional Fauna V2 (20 GLBs) ===")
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
