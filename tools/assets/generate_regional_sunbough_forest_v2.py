"""
Christ Fallow - Regional Fauna V2 Batch 2: Sunbough Forest (20 GLBs)
================================================================================
Rebuilds all 20 Sunbough Forest regional wildlife GLBs under
`assets/models/wildlife/regional/sunbough_forest/` with Prehistoric V2
sculpted silhouettes, matte stylized PBR + glossy glint eyes, 20-ray BVHTree
`COLOR_0` Vertex-AO, invisible `HitZone_*` hulls, and 30 fps expressive
animations (`Idle-loop`, `Walk-loop`, `Run-loop`, signature clips, grounded
`Hit`, and floor-grounded `Death`).

Run:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_regional_sunbough_forest_v2.py
Optional filter:
  powershell -NoProfile -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath tools\\assets\\generate_regional_sunbough_forest_v2.py '--only=allosaurus,stegosaurus_mossplate'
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
import generate_wildlife_v2_all as wv2  # noqa: E402
import regional_fauna_v2 as rfv2  # noqa: E402

OUT_DIR = PROJECT_ROOT / "assets" / "models" / "wildlife" / "regional" / "sunbough_forest"


# ==============================================================================
# 1. ROE DEER (Delicate woodland deer w/ 3-point forked antlers)
# ==============================================================================

def build_roe_deer(out_path: Path) -> tuple[int, int]:
    sc = 0.76
    palette = {
        "coat": (0.64, 0.40, 0.22),
        "back": (0.42, 0.24, 0.12),
        "belly": (0.84, 0.76, 0.62),
        "accent": (0.94, 0.90, 0.82),
        "dark": (0.12, 0.09, 0.08),
        "bone": (0.82, 0.76, 0.64),
        "nose": (0.09, 0.08, 0.07),
        "inner_ear": (0.68, 0.52, 0.46),
        "brow": (0.38, 0.22, 0.12),
        "eye": (0.14, 0.10, 0.06),
    }

    def details(fm: fv2.FaunaMesh):
        fm.sculpt_tube([(0.0, -0.72 * sc, 1.06 * sc, 0.16 * sc, 0.17 * sc), (0.0, -0.86 * sc, 1.06 * sc, 0.10 * sc, 0.12 * sc)], "accent", [{"Body": 1.0}] * 2, segs=8)
        for sx in (-1.0, 1.0):
            fm.sculpt_curved_horn([(sx * 0.07 * sc, 0.94 * sc, 1.60 * sc), (sx * 0.12 * sc, 0.88 * sc, 1.88 * sc), (sx * 0.14 * sc, 0.80 * sc, 2.04 * sc)], [0.022, 0.015, 0.005], "bone", "Head", segs=5)
            fm.sculpt_curved_horn([(sx * 0.10 * sc, 0.90 * sc, 1.76 * sc), (sx * 0.14 * sc, 1.08 * sc, 1.92 * sc)], [0.014, 0.004], "bone", "Head", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "RoeDeer", palette,
        hip_z=1.02 * sc, chest_z=1.08 * sc,
        neck_base=(0.0, 0.50 * sc, 1.12 * sc), head_base=(0.0, 0.82 * sc, 1.48 * sc), muzzle=(0.0, 1.24 * sc, 1.40 * sc),
        jaw_head=(0.0, 0.88 * sc, 1.36 * sc), jaw_tail=(0.0, 1.18 * sc, 1.32 * sc),
        ear_base=(0.12 * sc, 0.78 * sc, 1.54 * sc), ear_tip=(0.30 * sc, 0.70 * sc, 1.76 * sc),
        tail_pts=[(0.0, -0.78 * sc, 1.06 * sc), (0.0, -0.90 * sc, 1.00 * sc)],
        fore_pts=[(0.18 * sc, 0.44 * sc, 0.98 * sc), (0.19 * sc, 0.42 * sc, 0.52 * sc), (0.19 * sc, 0.44 * sc, 0.20 * sc), (0.19 * sc, 0.48 * sc, 0.0)],
        hind_pts=[(0.19 * sc, -0.52 * sc, 0.98 * sc), (0.20 * sc, -0.36 * sc, 0.54 * sc), (0.20 * sc, -0.58 * sc, 0.22 * sc), (0.20 * sc, -0.48 * sc, 0.0)],
        body_stations=[
            (0.0, -0.80 * sc, 1.04 * sc, 0.15 * sc, 0.17 * sc), (0.0, -0.48 * sc, 1.06 * sc, 0.23 * sc, 0.25 * sc),
            (0.0, -0.12 * sc, 1.04 * sc, 0.21 * sc, 0.24 * sc), (0.0, 0.24 * sc, 1.08 * sc, 0.24 * sc, 0.27 * sc),
            (0.0, 0.48 * sc, 1.14 * sc, 0.22 * sc, 0.26 * sc), (0.0, 0.68 * sc, 1.34 * sc, 0.14 * sc, 0.17 * sc),
            (0.0, 0.86 * sc, 1.50 * sc, 0.12 * sc, 0.14 * sc), (0.0, 1.08 * sc, 1.46 * sc, 0.088 * sc, 0.088 * sc),
            (0.0, 1.26 * sc, 1.40 * sc, 0.056 * sc, 0.055 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.85, "Body": 0.15}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.8, "Chest": 0.2}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.082, 0.048, 0.032, 0.040), hind_radii=(0.10, 0.056, 0.035, 0.042),
        foot_style="hoof", ear_width=0.08, eye_pos=(0.105 * sc, 1.02 * sc, 1.50 * sc), eye_radius=0.033,
        tail_radii=[0.045, 0.02], tail_mat="accent",
        nose_stations=[(0.0, 1.24 * sc, 1.41 * sc, 0.045 * sc, 0.04 * sc), (0.0, 1.31 * sc, 1.39 * sc, 0.032 * sc, 0.03 * sc)],
        jaw_stations=[(0.0, 0.90 * sc, 1.36 * sc, 0.068 * sc, 0.04 * sc), (0.0, 1.18 * sc, 1.32 * sc, 0.04 * sc, 0.028 * sc)],
        detail_fn=details, death_opts={"body_z": 0.96 * sc, "half_width": 0.25, "leg_len": 0.98 * sc}, max_foot_z=0.44,
    )


# ==============================================================================
# 2, 3, 13, 18. BIPEDAL FOREST DINOSAURS (Heterodontosaurus, Sinosauropteryx, Allosaurus, Microraptor)
# ==============================================================================

def _build_forest_biped(
    out_path: Path,
    rig_name: str,
    palette: dict,
    sc: float,
    theropod_head: bool = False,
    brow_horns: bool = False,
    ringed_tail: bool = False,
    dorsal_quills: bool = False,
    four_winged: bool = False,
    sig_clip: tuple[str, int, object] | None = None,
) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    hip_z = (0.86 if theropod_head else 0.68) * sc
    neck_top_z = (1.16 if theropod_head else 0.96) * sc
    neck_top_y = (0.76 if theropod_head else 0.62) * sc
    snout_y = (1.32 if theropod_head else 0.90) * sc

    bones = rfv2.build_biped_dino_bones(
        hip_z=hip_z, body_len=0.96 * sc,
        neck_pts=[(0.0, 0.44 * sc, hip_z + 0.08 * sc), (0.0, neck_top_y, neck_top_z), (0.0, snout_y, neck_top_z - 0.04 * sc)],
        jaw_pts=((0.0, neck_top_y + 0.04 * sc, neck_top_z - 0.12 * sc), (0.0, snout_y - 0.04 * sc, neck_top_z - 0.14 * sc)),
        tail_pts=[(0.0, -0.44 * sc, hip_z), (0.0, -1.06 * sc, hip_z + 0.04 * sc), (0.0, -1.68 * sc, hip_z + 0.06 * sc), (0.0, -2.26 * sc, hip_z + 0.04 * sc)],
        arm_pts=((0.22 * sc, 0.36 * sc, hip_z), (0.28 * sc, 0.60 * sc, hip_z - 0.28 * sc)),
        leg_pts=[(0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (0.22 * sc, 0.14 * sc, hip_z * 0.56), (0.22 * sc, -0.10 * sc, hip_z * 0.24), (0.22 * sc, 0.06 * sc, 0.0)],
    )
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)

    rh = (0.16 if theropod_head else 0.11) * sc
    st = [
        (0.0, -0.48 * sc, hip_z, 0.18 * sc, 0.20 * sc),
        (0.0, -0.14 * sc, hip_z + 0.04 * sc, 0.26 * sc, 0.29 * sc),
        (0.0, 0.22 * sc, hip_z + 0.08 * sc, 0.25 * sc, 0.28 * sc),
        (0.0, 0.48 * sc, hip_z + 0.10 * sc, 0.18 * sc, 0.20 * sc),
        (0.0, (0.48 * sc + neck_top_y) * 0.5, (hip_z + 0.10 * sc + neck_top_z) * 0.5, 0.13 * sc, 0.15 * sc),
        (0.0, neck_top_y, neck_top_z, rh, rh * 1.12),
        (0.0, (neck_top_y + snout_y) * 0.5, neck_top_z - 0.02 * sc, rh * 0.78, rh * 0.88),
        (0.0, snout_y, neck_top_z - 0.05 * sc, rh * 0.52, rh * 0.56),
    ]
    ws = [{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.8, "Body": 0.2}, {"Chest": 0.7, "Neck": 0.3}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}, {"Head": 1.0}]
    fm.sculpt_tube(st, "coat", ws, segs=12, ridge=0.05 * sc, belly_drop=0.05 * sc, mat_top="back", mat_bot="belly", zone_stations=(0, 5))

    # Lower jaw
    fm.sculpt_tube(
        [(0.0, neck_top_y + 0.04 * sc, neck_top_z - 0.11 * sc, rh * 0.68, rh * 0.40), (0.0, snout_y - 0.04 * sc, neck_top_z - 0.13 * sc, rh * 0.38, rh * 0.28)],
        "belly", [{"Jaw": 1.0}] * 2, segs=7,
    )

    # Tail (with optional ginger-and-cream ringed bands for Sinosauropteryx)
    t_st = [
        (0.0, -0.44 * sc, hip_z, 0.17 * sc, 0.19 * sc),
        (0.0, -0.84 * sc, hip_z + 0.02 * sc, 0.13 * sc, 0.14 * sc),
        (0.0, -1.24 * sc, hip_z + 0.04 * sc, 0.10 * sc, 0.11 * sc),
        (0.0, -1.64 * sc, hip_z + 0.06 * sc, 0.075 * sc, 0.08 * sc),
        (0.0, -2.02 * sc, hip_z + 0.05 * sc, 0.048 * sc, 0.05 * sc),
        (0.0, -2.32 * sc, hip_z + 0.04 * sc, 0.025 * sc, 0.028 * sc),
    ]
    t_w = [{"Tail": 1.0}, {"Tail": 0.7, "Tail2": 0.3}, {"Tail2": 1.0}, {"Tail2": 0.5, "Tail3": 0.5}, {"Tail3": 1.0}, {"Tail3": 1.0}]
    smats = ["coat", "accent", "coat", "accent", "coat", "accent"] if ringed_tail else None
    fm.sculpt_tube(t_st, "coat", t_w, segs=8, mat_top="back", mat_bot="belly", station_mats=smats)

    if dorsal_quills:
        for qy, b in [(0.34, "Chest"), (0.06, "Body"), (-0.22, "Body"), (-0.54, "Tail")]:
            fm.sculpt_fur_tuft((0.0, qy * sc, hip_z + 0.26 * sc), (0.0, (qy - 0.18) * sc, hip_z + 0.44 * sc), 0.06 * sc, "accent", {b: 1.0}, thick=0.03 * sc)

    if four_winged:
        # Microraptor diamond tail fan!
        for ang in (-0.24, -0.12, 0.0, 0.12, 0.24):
            fm.sculpt_fur_tuft((ang * 0.20 * sc, -1.68 * sc, hip_z + 0.06 * sc), (ang * 1.10 * sc, -2.44 * sc, hip_z + 0.04 * sc), 0.13 * sc, "accent", {"Tail3": 1.0}, thick=0.025 * sc)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * rh * 0.85, neck_top_y + 0.12 * sc, neck_top_z + 0.04 * sc), 0.036 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        if brow_horns:
            # Allosaurus iconic twin lacrimal crest horns + serrated upper teeth!
            fm.sculpt_curved_horn([(sx * rh * 0.72, neck_top_y + 0.14 * sc, neck_top_z + 0.10 * sc), (sx * rh * 0.92, neck_top_y + 0.22 * sc, neck_top_z + 0.26 * sc)], [0.042 * sc, 0.008 * sc], "accent", "Head", segs=5)
            for ty in (0.94, 1.08, 1.22):
                fm.sculpt_curved_horn([(sx * rh * 0.56, ty * sc, neck_top_z - 0.08 * sc), (sx * rh * 0.56, ty * sc, neck_top_z - 0.18 * sc)], [0.018 * sc, 0.004 * sc], "bone", "Head", segs=4)
        # Arms (with feathered wings on Microraptor!)
        fm.sculpt_tube([(sx * 0.22 * sc, 0.36 * sc, hip_z, 0.06 * sc, 0.065 * sc), (sx * 0.27 * sc, 0.54 * sc, hip_z - 0.18 * sc, 0.042 * sc, 0.046 * sc), (sx * 0.28 * sc, 0.62 * sc, hip_z - 0.30 * sc, 0.028 * sc, 0.03 * sc)], "coat", [{f"Fore.{side}": 1.0}] * 3, segs=6)
        if four_winged:
            # Forewing & Hindwing feathers!
            fm.sculpt_fur_tuft((sx * 0.24 * sc, 0.44 * sc, hip_z - 0.06 * sc), (sx * 0.88 * sc, 0.18 * sc, hip_z - 0.12 * sc), 0.20 * sc, "accent", {f"Fore.{side}": 1.0}, thick=0.03 * sc)
            fm.sculpt_fur_tuft((sx * 0.22 * sc, -0.02 * sc, hip_z * 0.52), (sx * 0.68 * sc, -0.22 * sc, hip_z * 0.40), 0.16 * sc, "accent", {f"LowerHind.{side}": 1.0}, thick=0.028 * sc)
        # Hind legs
        fm.sculpt_limb(
            (sx * 0.21 * sc, -0.04 * sc, hip_z - 0.04 * sc), (sx * 0.22 * sc, 0.14 * sc, hip_z * 0.56),
            (sx * 0.22 * sc, -0.10 * sc, hip_z * 0.24), (sx * 0.22 * sc, 0.06 * sc, 0.03 * sc),
            (0.14 * sc, 0.08 * sc, 0.052 * sc, 0.070 * sc), "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style="paw",
        )

    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.75 * sc, ground_ao_height=0.30 * sc)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, hip_z + 0.04 * sc), (0.28 * sc, 0.58 * sc, 0.28 * sc)),
        ("HitZone_Head", "Head", (0.0, (neck_top_y + snout_y) * 0.5, neck_top_z), (0.20 * sc, 0.34 * sc, 0.22 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.22 * sc, 0.0, hip_z * 0.5), (0.14 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_HR", "Hind.R", (-0.22 * sc, 0.0, hip_z * 0.5), (0.14 * sc, 0.18 * sc, hip_z * 0.52)),
        ("HitZone_Legs_FL", "Fore.L", (0.25 * sc, 0.48 * sc, hip_z - 0.14 * sc), (0.10 * sc, 0.16 * sc, 0.18 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.25 * sc, 0.48 * sc, hip_z - 0.14 * sc), (0.10 * sc, 0.16 * sc, 0.18 * sc)),
    ])

    s_idle, s_walk, s_run, s_hit, s_death = rfv2.make_biped_dino_anims(hip_z=hip_z, half_width=(0.34 if four_winged else (0.21 if theropod_head else 0.28)) * sc)
    fv2.add_action(rig, "Idle", 56, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 30, s_walk, loop=True)
    fv2.add_action(rig, "Run", 20, s_run, loop=True)
    expected = ["Idle-loop", "Walk-loop", "Run-loop"]
    if sig_clip is not None:
        fv2.add_action(rig, sig_clip[0], sig_clip[1], sig_clip[2], loop=False)
        expected.append(sig_clip[0])
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 34, s_death, loop=False)
    expected.extend(["Hit", "Death"])
    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=0.58)
    return fv2.export_fauna_glb(out_path, rig, expected, expected_hitzones=6)


def build_heterodontosaurus(out_path: Path) -> tuple[int, int]:
    return _build_forest_biped(out_path, "Heterodontosaurus", {
        "coat": (0.46, 0.42, 0.26), "back": (0.26, 0.22, 0.13), "belly": (0.76, 0.72, 0.52),
        "accent": (0.72, 0.44, 0.20), "dark": (0.14, 0.12, 0.10), "bone": (0.86, 0.80, 0.64),
        "eye": (0.90, 0.62, 0.10),
    }, sc=0.80, dorsal_quills=True)


def build_sinosauropteryx(out_path: Path) -> tuple[int, int]:
    return _build_forest_biped(out_path, "Sinosauropteryx", {
        "coat": (0.76, 0.36, 0.16), "back": (0.50, 0.20, 0.08), "belly": (0.92, 0.86, 0.74),
        "accent": (0.94, 0.90, 0.80), "dark": (0.16, 0.10, 0.08), "bone": (0.88, 0.84, 0.72),
        "eye": (0.92, 0.68, 0.10),
    }, sc=0.72, ringed_tail=True)


def build_allosaurus(out_path: Path) -> tuple[int, int]:
    return _build_forest_biped(out_path, "Allosaurus", {
        "coat": (0.34, 0.42, 0.24), "back": (0.18, 0.24, 0.14), "belly": (0.68, 0.64, 0.46),
        "accent": (0.78, 0.30, 0.14), "dark": (0.12, 0.13, 0.10), "bone": (0.92, 0.88, 0.76),
        "eye": (0.96, 0.70, 0.08),
    }, sc=1.55, theropod_head=True, brow_horns=True, sig_clip=("Bite", 24, rfv2.make_bite_anim(1.4)))


def build_microraptor(out_path: Path) -> tuple[int, int]:
    def sample_glide(t: float):
        a = math.sin(t * math.pi)
        return {
            "Body": (0.18 * a, 0.0, 0.0),
            "Fore.L": (0.0, -0.45 * a, 0.25 * a),
            "Fore.R": (0.0, 0.45 * a, -0.25 * a),
            "Hind.L": (-0.35 * a, -0.35 * a, 0.0),
            "Hind.R": (-0.35 * a, 0.35 * a, 0.0),
        }, (0.0, 0.14 * a, 0.24 * a)

    return _build_forest_biped(out_path, "Microraptor", {
        "coat": (0.12, 0.16, 0.24), "back": (0.07, 0.10, 0.18), "belly": (0.20, 0.24, 0.32),
        "accent": (0.16, 0.32, 0.44), "dark": (0.05, 0.06, 0.09), "bone": (0.78, 0.74, 0.62),
        "eye": (0.96, 0.74, 0.10),
    }, sc=0.62, four_winged=True, sig_clip=("Glide", 24, sample_glide))


# ==============================================================================
# 4. SIVATHERIUM (Prehistoric Moose-Giraffe w/ Palmate Ossicone Antlers)
# ==============================================================================

def build_sivatherium(out_path: Path) -> tuple[int, int]:
    sc = 1.24
    palette = {
        "coat": (0.58, 0.40, 0.24), "back": (0.36, 0.22, 0.12), "belly": (0.80, 0.72, 0.56),
        "accent": (0.74, 0.58, 0.38), "dark": (0.14, 0.10, 0.08), "bone": (0.78, 0.72, 0.58),
        "nose": (0.14, 0.10, 0.09), "inner_ear": (0.60, 0.44, 0.36), "brow": (0.34, 0.20, 0.12), "eye": (0.16, 0.10, 0.06),
    }

    def details(fm: fv2.FaunaMesh):
        for sx in (-1.0, 1.0):
            # Massive palmate Sivatherium rear ossicones + small conical front horns
            fm.sculpt_curved_horn([(sx * 0.12 * sc, 0.90 * sc, 1.66 * sc), (sx * 0.36 * sc, 0.80 * sc, 1.94 * sc), (sx * 0.52 * sc, 0.86 * sc, 2.22 * sc)], [0.062, 0.074, 0.022], "bone", "Head", segs=6)
            fm.sculpt_curved_horn([(sx * 0.34 * sc, 0.82 * sc, 1.94 * sc), (sx * 0.44 * sc, 1.08 * sc, 2.16 * sc)], [0.036, 0.008], "bone", "Head", segs=5)
            fm.sculpt_curved_horn([(sx * 0.10 * sc, 1.12 * sc, 1.62 * sc), (sx * 0.14 * sc, 1.22 * sc, 1.78 * sc)], [0.030, 0.008], "bone", "Head", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "Sivatherium", palette,
        hip_z=1.10 * sc, chest_z=1.28 * sc,
        neck_base=(0.0, 0.58 * sc, 1.32 * sc), head_base=(0.0, 0.92 * sc, 1.56 * sc), muzzle=(0.0, 1.36 * sc, 1.44 * sc),
        jaw_head=(0.0, 0.96 * sc, 1.42 * sc), jaw_tail=(0.0, 1.28 * sc, 1.34 * sc),
        ear_base=(0.15 * sc, 0.86 * sc, 1.60 * sc), ear_tip=(0.36 * sc, 0.78 * sc, 1.72 * sc),
        tail_pts=[(0.0, -0.84 * sc, 1.10 * sc), (0.0, -1.04 * sc, 0.82 * sc), (0.0, -1.10 * sc, 0.54 * sc)],
        fore_pts=[(0.26 * sc, 0.52 * sc, 1.18 * sc), (0.27 * sc, 0.48 * sc, 0.64 * sc), (0.27 * sc, 0.50 * sc, 0.24 * sc), (0.27 * sc, 0.54 * sc, 0.0)],
        hind_pts=[(0.25 * sc, -0.58 * sc, 1.06 * sc), (0.26 * sc, -0.42 * sc, 0.60 * sc), (0.26 * sc, -0.64 * sc, 0.24 * sc), (0.26 * sc, -0.52 * sc, 0.0)],
        body_stations=[
            (0.0, -0.86 * sc, 1.10 * sc, 0.22 * sc, 0.24 * sc), (0.0, -0.52 * sc, 1.16 * sc, 0.34 * sc, 0.36 * sc),
            (0.0, -0.08 * sc, 1.22 * sc, 0.36 * sc, 0.40 * sc), (0.0, 0.42 * sc, 1.32 * sc, 0.40 * sc, 0.46 * sc),
            (0.0, 0.72 * sc, 1.46 * sc, 0.28 * sc, 0.32 * sc), (0.0, 0.96 * sc, 1.56 * sc, 0.19 * sc, 0.20 * sc),
            (0.0, 1.36 * sc, 1.44 * sc, 0.10 * sc, 0.095 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.15, 0.09, 0.062, 0.076), hind_radii=(0.16, 0.092, 0.062, 0.076),
        foot_style="hoof", ear_width=0.09, eye_pos=(0.15 * sc, 1.12 * sc, 1.56 * sc), eye_radius=0.042,
        tail_radii=[0.07, 0.05, 0.035], tail_mat="back",
        nose_stations=[(0.0, 1.34 * sc, 1.44 * sc, 0.08 * sc, 0.07 * sc), (0.0, 1.42 * sc, 1.42 * sc, 0.06 * sc, 0.055 * sc)],
        detail_fn=details, gait_opts={"heavy": True, "gallop": False},
        death_opts={"body_z": 1.02 * sc, "half_width": 0.44, "leg_len": 1.12 * sc}, max_foot_z=0.56,
    )


# ==============================================================================
# 5. CHALICOTHERIUM (Sloping-backed clawed prehistoric gorilla-horse)
# ==============================================================================

def build_chalicotherium(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.36, 0.32, 0.28), "back": (0.20, 0.18, 0.16), "belly": (0.50, 0.46, 0.40),
        "accent": (0.26, 0.22, 0.18), "dark": (0.10, 0.09, 0.08), "bone": (0.86, 0.80, 0.66),
        "nose": (0.12, 0.11, 0.10), "inner_ear": (0.44, 0.36, 0.32), "brow": (0.18, 0.16, 0.14), "eye": (0.22, 0.14, 0.08),
    }

    def details(fm: fv2.FaunaMesh):
        for sx, side in [(1.0, "L"), (-1.0, "R")]:
            for cx in (-0.06, 0.0, 0.06):
                fm.sculpt_curved_horn([(sx * 0.32 + cx, 0.66, 0.07), (sx * 0.32 + cx, 0.86, 0.03)], [0.028, 0.005], "bone", f"FootFore.{side}", segs=4)

    return rfv2.build_quadruped_fauna(
        out_path, "Chalicotherium", palette,
        hip_z=0.86, chest_z=1.34,
        neck_base=(0.0, 0.62, 1.40), head_base=(0.0, 0.96, 1.62), muzzle=(0.0, 1.38, 1.48),
        jaw_head=(0.0, 1.00, 1.50), jaw_tail=(0.0, 1.30, 1.40),
        ear_base=(0.14, 0.92, 1.68), ear_tip=(0.24, 0.88, 1.84),
        tail_pts=[(0.0, -0.82, 0.84), (0.0, -1.04, 0.62), (0.0, -1.12, 0.40)],
        fore_pts=[(0.30, 0.58, 1.28), (0.32, 0.56, 0.68), (0.32, 0.60, 0.26), (0.32, 0.64, 0.0)],
        hind_pts=[(0.28, -0.58, 0.84), (0.30, -0.44, 0.46), (0.30, -0.62, 0.20), (0.30, -0.52, 0.0)],
        body_stations=[
            (0.0, -0.84, 0.84, 0.24, 0.26), (0.0, -0.44, 0.96, 0.36, 0.38),
            (0.0, 0.06, 1.16, 0.40, 0.44), (0.0, 0.54, 1.36, 0.42, 0.48),
            (0.0, 0.78, 1.52, 0.24, 0.28), (0.0, 1.02, 1.62, 0.16, 0.18), (0.0, 1.38, 1.48, 0.095, 0.09),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.4, "Chest": 0.6}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.16, 0.11, 0.08, 0.10), hind_radii=(0.17, 0.11, 0.075, 0.09),
        foot_style="paw", ear_width=0.07, eye_pos=(0.13, 1.14, 1.60), eye_radius=0.036,
        tail_radii=[0.07, 0.05, 0.03], tail_mat="back",
        nose_stations=[(0.0, 1.34, 1.48, 0.075, 0.068), (0.0, 1.44, 1.46, 0.058, 0.052)],
        detail_fn=details, gait_opts={"heavy": True, "gallop": False},
        death_opts={"body_z": 0.84, "half_width": 0.40, "leg_len": 1.12}, max_foot_z=0.56,
    )


# ==============================================================================
# 6. AMERICAN MASTODON (Shaggy forest proboscidean w/ curved tusks & Browse)
# ==============================================================================

def build_american_mastodon(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    sc = 0.88
    palette = {
        "coat": (0.34, 0.22, 0.14), "back": (0.20, 0.12, 0.08), "belly": (0.26, 0.17, 0.11),
        "accent": (0.48, 0.34, 0.22), "dark": (0.10, 0.07, 0.05), "bone": (0.92, 0.88, 0.76),
        "nose": (0.22, 0.14, 0.10), "inner_ear": (0.38, 0.24, 0.18), "brow": (0.18, 0.11, 0.07), "eye": (0.78, 0.46, 0.12),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = wv2._quadruped_bones_21(
        hip_z=1.32 * sc, chest_z=1.44 * sc,
        neck_base=(0.0, 0.86 * sc, 1.48 * sc), head_base=(0.0, 1.24 * sc, 1.64 * sc), muzzle=(0.0, 1.62 * sc, 1.50 * sc),
        jaw_head=(0.0, 1.28 * sc, 1.38 * sc), jaw_tail=(0.0, 1.56 * sc, 1.32 * sc),
        ear_base=(0.38 * sc, 1.06 * sc, 1.72 * sc), ear_tip=(0.74 * sc, 0.94 * sc, 1.52 * sc),
        tail_pts=[(0.0, -1.42 * sc, 1.36 * sc), (0.0, -1.66 * sc, 0.98 * sc), (0.0, -1.78 * sc, 0.62 * sc)],
        fore_pts=[(0.48 * sc, 0.68 * sc, 1.34 * sc), (0.50 * sc, 0.70 * sc, 0.74 * sc), (0.50 * sc, 0.72 * sc, 0.30 * sc), (0.50 * sc, 0.74 * sc, 0.0)],
        hind_pts=[(0.46 * sc, -0.88 * sc, 1.26 * sc), (0.48 * sc, -0.82 * sc, 0.68 * sc), (0.48 * sc, -0.88 * sc, 0.28 * sc), (0.48 * sc, -0.84 * sc, 0.0)],
    )
    bones.extend([
        ("Trunk1", "Head", (0.0, 1.58 * sc, 1.48 * sc), (0.0, 1.82 * sc, 1.12 * sc)),
        ("Trunk2", "Trunk1", (0.0, 1.82 * sc, 1.12 * sc), (0.0, 1.90 * sc, 0.72 * sc)),
        ("Trunk3", "Trunk2", (0.0, 1.90 * sc, 0.72 * sc), (0.0, 2.04 * sc, 0.40 * sc)),
    ])
    rig = fv2.build_quadruped_rig("AmericanMastodon", bones)
    fm = fv2.FaunaMesh(mats)

    st = [
        (0.0, -1.44 * sc, 1.34 * sc, 0.36 * sc, 0.42 * sc), (0.0, -0.96 * sc, 1.40 * sc, 0.68 * sc, 0.72 * sc),
        (0.0, -0.26 * sc, 1.46 * sc, 0.78 * sc, 0.84 * sc), (0.0, 0.48 * sc, 1.54 * sc, 0.76 * sc, 0.86 * sc),
        (0.0, 0.98 * sc, 1.60 * sc, 0.52 * sc, 0.58 * sc), (0.0, 1.32 * sc, 1.68 * sc, 0.48 * sc, 0.56 * sc),
        (0.0, 1.62 * sc, 1.52 * sc, 0.36 * sc, 0.40 * sc),
    ]
    ws = [{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.55, "Chest": 0.45}, {"Chest": 0.9, "Body": 0.1}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}]
    fm.sculpt_tube(st, "coat", ws, segs=12, ridge=0.06, belly_drop=0.12, mat_top="back", mat_bot="belly", zone_stations=(0, 5))

    # Trunk
    fm.sculpt_tube([
        (0.0, 1.58 * sc, 1.48 * sc, 0.23 * sc, 0.23 * sc), (0.0, 1.80 * sc, 1.18 * sc, 0.18 * sc, 0.18 * sc),
        (0.0, 1.88 * sc, 0.80 * sc, 0.13 * sc, 0.13 * sc), (0.0, 2.04 * sc, 0.42 * sc, 0.08 * sc, 0.08 * sc),
    ], "back", [{"Head": 0.3, "Trunk1": 0.7}, {"Trunk1": 0.5, "Trunk2": 0.5}, {"Trunk2": 0.5, "Trunk3": 0.5}, {"Trunk3": 1.0}], segs=8)
    fm.sculpt_tube([(0.0, -1.42 * sc, 1.36 * sc, 0.09 * sc, 0.09 * sc), (0.0, -1.78 * sc, 0.62 * sc, 0.06 * sc, 0.06 * sc)], "back", [{"Tail": 1.0}, {"Tail2": 1.0}], segs=6)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        tusk = [(sx * 0.24 * sc, 1.48 * sc, 1.36 * sc), (sx * 0.44 * sc, 1.88 * sc, 1.12 * sc), (sx * 0.58 * sc, 2.34 * sc, 1.24 * sc), (sx * 0.48 * sc, 2.54 * sc, 1.62 * sc)]
        fm.sculpt_curved_horn(tusk, [0.13 * sc, 0.11 * sc, 0.08 * sc, 0.015], "bone", "Head", segs=7, smooth=True)
        fm.sculpt_ear((sx * 0.38 * sc, 1.06 * sc, 1.72 * sc), (sx * 0.76 * sc, 0.94 * sc, 1.52 * sc), 0.22 * sc, "back", "inner_ear", f"Ear.{side}", fwd_bias=0.06)
        fm.sculpt_eye((sx * 0.36 * sc, 1.50 * sc, 1.68 * sc), 0.055 * sc, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_limb((sx * 0.48 * sc, 0.68 * sc, 1.34 * sc), (sx * 0.50 * sc, 0.70 * sc, 0.74 * sc), (sx * 0.50 * sc, 0.72 * sc, 0.30 * sc), (sx * 0.50 * sc, 0.74 * sc, 0.08 * sc), (0.30 * sc, 0.26 * sc, 0.24 * sc, 0.26 * sc), "coat", "back", "dark", f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=8, foot_style="column")
        fm.sculpt_limb((sx * 0.46 * sc, -0.88 * sc, 1.26 * sc), (sx * 0.48 * sc, -0.82 * sc, 0.68 * sc), (sx * 0.48 * sc, -0.88 * sc, 0.28 * sc), (sx * 0.48 * sc, -0.84 * sc, 0.08 * sc), (0.31 * sc, 0.25 * sc, 0.23 * sc, 0.25 * sc), "coat", "back", "dark", f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=8, foot_style="column")

    mesh_obj = fm.build_skinned_mesh("AmericanMastodonMesh", rig, max_ao_dist=0.95, ground_ao_height=0.40)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, -0.15 * sc, 1.44 * sc), (0.76 * sc, 1.30 * sc, 0.78 * sc)),
        ("HitZone_Head", "Head", (0.0, 1.48 * sc, 1.60 * sc), (0.52 * sc, 0.60 * sc, 0.62 * sc)),
        ("HitZone_Legs_FL", "Fore.L", (0.50 * sc, 0.70 * sc, 0.66 * sc), (0.26 * sc, 0.28 * sc, 0.68 * sc)),
        ("HitZone_Legs_FR", "Fore.R", (-0.50 * sc, 0.70 * sc, 0.66 * sc), (0.26 * sc, 0.28 * sc, 0.68 * sc)),
        ("HitZone_Legs_HL", "Hind.L", (0.48 * sc, -0.86 * sc, 0.62 * sc), (0.26 * sc, 0.28 * sc, 0.64 * sc)),
        ("HitZone_Legs_HR", "Hind.R", (-0.48 * sc, -0.86 * sc, 0.62 * sc), (0.26 * sc, 0.28 * sc, 0.64 * sc)),
    ])

    def sample_attack(t: float):
        # Looms chest, neck, tusks & trunk LOW toward human height, then sweeps forward & up in a heavy gore
        if t < 0.42:
            u = rfv2.sm(t / 0.42)
            loom, gore = u, 0.0
        elif t < 0.70:
            u = rfv2.sm((t - 0.42) / 0.28)
            loom, gore = 1.0 - 0.45 * u, u
        else:
            u = rfv2.sm((t - 0.70) / 0.30)
            loom, gore = 0.55 * (1.0 - u), 1.0 - u
        return {
            "Body": (-0.14 * loom + 0.06 * gore, 0.0, 0.0),
            "Chest": (-0.22 * loom + 0.10 * gore, 0.0, 0.0),
            "Neck": (-0.42 * loom + 0.24 * gore, 0.0, 0.0),
            "Head": (-0.34 * loom + 0.36 * gore, 0.0, 0.08 * gore),
            "Trunk1": (-0.30 * loom + 0.44 * gore, 0.0, 0.18 * gore),
            "Trunk2": (-0.24 * loom + 0.40 * gore, 0.0, 0.24 * gore),
            "Trunk3": (-0.18 * loom + 0.34 * gore, 0.0, 0.28 * gore),
            "Fore.L": (-0.24 * loom + 0.18 * gore, 0.0, 0.0),
            "LowerFore.L": (-0.36 * loom, 0.0, 0.0),
            "Fore.R": (-0.22 * loom + 0.18 * gore, 0.0, 0.0),
            "LowerFore.R": (-0.34 * loom, 0.0, 0.0),
        }, (0.0, -0.16 * loom + 0.38 * gore, -0.24 * loom - 0.06 * gore)

    def sample_browse(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (-0.24 * a, 0.0, 0.0), "Head": (-0.20 * a, 0.0, 0.0), "Trunk1": (-0.45 * a, 0.0, 0.0), "Trunk2": (-0.55 * a, 0.0, 0.14 * a), "Trunk3": (-0.40 * a, 0.0, 0.20 * a)}, (0.0, 0.0, 0.0)

    s_idle, s_walk, s_run = wv2._make_gaits(walk_amp=0.34, run_amp=0.56, heavy=True, gallop=False)
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=1.25, heavy=True, has_trunk=True)
    death_f, death_fn = fv2.make_quadruped_death(body_z=1.20 * sc, half_width=0.76 * sc, leg_len=1.26 * sc, has_trunk=True)
    fv2.add_action(rig, "Idle", 68, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 40, s_walk, loop=True)
    fv2.add_action(rig, "Run", 26, s_run, loop=True)
    fv2.add_action(rig, "Attack", 30, sample_attack, loop=False)
    fv2.add_action(rig, "Browse", 36, sample_browse, loop=False)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "american_mastodon", max_foot_z=0.56)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Run-loop", "Attack", "Browse", "Hit", "Death"])


# ==============================================================================
# 7. BRACHIOSAURUS FERNBACK (Towering high-shouldered forest sauropod + Browse)
# ==============================================================================

def build_brachiosaurus_fernback(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.34, 0.46, 0.28), "back": (0.18, 0.28, 0.16), "belly": (0.66, 0.64, 0.44),
        "accent": (0.58, 0.50, 0.24), "dark": (0.12, 0.14, 0.11), "bone": (0.76, 0.72, 0.56),
        "nose": (0.24, 0.32, 0.19), "inner_ear": (0.28, 0.34, 0.22), "brow": (0.18, 0.26, 0.15), "eye": (0.90, 0.66, 0.14),
    }

    def sample_browse(t: float):
        a = math.sin(t * math.pi)
        return {"Neck": (-0.26 * a, 0.0, 0.14 * math.sin(t * math.tau)), "Head": (0.20 * a, 0.0, 0.0)}, (0.0, 0.0, 0.0)

    def details(fm: fv2.FaunaMesh):
        # Brachiosaurus signature high domed nasal crest on head!
        fm.sculpt_tube([(0.0, 1.88, 4.46, 0.16, 0.18), (0.0, 2.08, 4.52, 0.12, 0.16), (0.0, 2.26, 4.38, 0.09, 0.10)], "accent", [{"Head": 1.0}] * 3, segs=8)

    return rfv2.build_quadruped_fauna(
        out_path, "BrachiosaurusFernback", palette,
        hip_z=1.52, chest_z=2.12,
        neck_base=(0.0, 0.92, 2.24), head_base=(0.0, 1.86, 4.34), muzzle=(0.0, 2.34, 4.30),
        jaw_head=(0.0, 1.92, 4.20), jaw_tail=(0.0, 2.26, 4.18),
        ear_base=(0.14, 1.82, 4.36), ear_tip=(0.18, 1.78, 4.38),
        tail_pts=[(0.0, -1.28, 1.54), (0.0, -2.26, 1.24), (0.0, -3.24, 0.92), (0.0, -4.12, 0.66)],
        fore_pts=[(0.54, 0.84, 1.98), (0.56, 0.86, 1.06), (0.56, 0.88, 0.42), (0.56, 0.90, 0.0)],
        hind_pts=[(0.50, -0.96, 1.46), (0.52, -0.88, 0.80), (0.52, -0.96, 0.34), (0.52, -0.92, 0.0)],
        body_stations=[
            (0.0, -1.32, 1.54, 0.42, 0.48), (0.0, -0.78, 1.70, 0.68, 0.76),
            (0.0, 0.04, 1.96, 0.76, 0.88), (0.0, 0.78, 2.20, 0.70, 0.84),
            (0.0, 1.18, 2.86, 0.38, 0.44), (0.0, 1.52, 3.62, 0.28, 0.32),
            (0.0, 1.86, 4.34, 0.20, 0.22), (0.0, 2.28, 4.30, 0.12, 0.11),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 0.8, "Chest": 0.2}, {"Neck": 1.0}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.34, 0.27, 0.24, 0.27), hind_radii=(0.34, 0.26, 0.23, 0.26),
        foot_style="column", ear_width=0.04, eye_pos=(0.16, 2.02, 4.38), eye_radius=0.052,
        tail_radii=[0.36, 0.24, 0.15, 0.07], tail_mat="coat",
        detail_fn=details, gait_opts={"walk_amp": 0.30, "run_amp": 0.46, "heavy": True, "gallop": False},
        sig_clip=("Browse", 36, sample_browse),
        death_opts={"body_z": 1.30, "half_width": 0.92, "leg_len": 1.72}, max_foot_z=0.80,
    )


# ==============================================================================
# 8. STEGOSAURUS MOSSPLATE (Double diamond plates + 4-spiked thagomizer + TailSweep)
# ==============================================================================

def build_stegosaurus_mossplate(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.36, 0.44, 0.26), "back": (0.20, 0.26, 0.16), "belly": (0.64, 0.60, 0.42),
        "accent": (0.68, 0.46, 0.20), "dark": (0.12, 0.13, 0.10), "bone": (0.86, 0.80, 0.64),
        "nose": (0.24, 0.28, 0.18), "inner_ear": (0.28, 0.30, 0.20), "brow": (0.18, 0.24, 0.14), "eye": (0.90, 0.62, 0.10),
    }

    def sample_front_ram(t: float):
        # Low front shoulder/head ram toward human height
        if t < 0.40:
            u = rfv2.sm(t / 0.40)
            coil, ram = u, 0.0
        elif t < 0.68:
            u = rfv2.sm((t - 0.40) / 0.28)
            coil, ram = 1.0 - 0.5 * u, u
        else:
            u = rfv2.sm((t - 0.68) / 0.32)
            coil, ram = 0.5 * (1.0 - u), 1.0 - u
        return {
            "Body": (0.10 * coil - 0.08 * ram, 0.0, 0.0),
            "Chest": (0.22 * coil + 0.14 * ram, 0.0, 0.0),
            "Neck": (0.34 * coil - 0.18 * ram, 0.0, 0.12 * ram),
            "Head": (0.24 * coil - 0.20 * ram, 0.0, 0.14 * ram),
            "Fore.L": (-0.28 * coil + 0.36 * ram, 0.0, 0.0),
            "LowerFore.L": (-0.34 * coil, 0.0, 0.0),
            "Fore.R": (-0.28 * coil + 0.28 * ram, 0.0, 0.0),
            "LowerFore.R": (-0.34 * coil, 0.0, 0.0),
            "Tail": (-0.12 * ram, 0.0, -0.22 * ram),
        }, (0.0, -0.14 * coil + 0.36 * ram, -0.16 * coil - 0.06 * ram)

    def sample_tail_sweep(t: float):
        w = math.sin(t * math.tau)
        return {"Body": (0.0, 0.0, -0.22 * w), "Tail": (0.0, 0.0, 0.65 * w), "Tail2": (0.0, 0.0, 0.85 * w), "Tail3": (0.0, 0.0, 0.95 * w)}, (0.0, 0.0, 0.0)

    def details(fm: fv2.FaunaMesh):
        # Iconic double alternating diamond Stegosaurus dorsal plates!
        plates = [
            (0.96, 1.24, 0.36, 0.16, "Neck", 1), (0.58, 1.48, 0.56, 0.22, "Chest", -1),
            (0.14, 1.64, 0.72, 0.28, "Chest", 1), (-0.34, 1.66, 0.76, 0.30, "Body", -1),
            (-0.82, 1.54, 0.62, 0.25, "Body", 1), (-1.28, 1.36, 0.48, 0.20, "Tail", -1),
            (-1.72, 1.20, 0.36, 0.15, "Tail2", 1),
        ]
        for py, pz, h, w, b, side_s in plates:
            fm.sculpt_fur_tuft((side_s * 0.12, py, pz), (side_s * 0.14, py - 0.08, pz + h), w, "accent", {b: 1.0}, thick=0.045)
        # 4-spiked thagomizer tail spikes!
        for sx in (-1.0, 1.0):
            for ty, tz in [(-2.14, 1.04), (-2.42, 0.96)]:
                fm.sculpt_curved_horn([(sx * 0.06, ty, tz), (sx * 0.52, ty - 0.16, tz + 0.12)], [0.048, 0.008], "bone", "Tail3", segs=5)

    return rfv2.build_quadruped_fauna(
        out_path, "StegosaurusMossplate", palette,
        hip_z=1.18, chest_z=0.96,
        neck_base=(0.0, 0.74, 0.96), head_base=(0.0, 1.24, 0.98), muzzle=(0.0, 1.62, 0.92),
        jaw_head=(0.0, 1.28, 0.90), jaw_tail=(0.0, 1.56, 0.86),
        ear_base=(0.10, 1.22, 1.02), ear_tip=(0.14, 1.18, 1.04),
        tail_pts=[(0.0, -1.04, 1.22), (0.0, -1.64, 1.12), (0.0, -2.18, 1.02), (0.0, -2.66, 0.92)],
        fore_pts=[(0.38, 0.64, 0.86), (0.40, 0.62, 0.46), (0.40, 0.64, 0.20), (0.40, 0.66, 0.0)],
        hind_pts=[(0.42, -0.68, 1.16), (0.44, -0.58, 0.64), (0.44, -0.68, 0.26), (0.44, -0.62, 0.0)],
        body_stations=[
            (0.0, -1.08, 1.22, 0.34, 0.38), (0.0, -0.54, 1.32, 0.52, 0.58),
            (0.0, 0.08, 1.24, 0.50, 0.56), (0.0, 0.64, 1.04, 0.38, 0.42),
            (0.0, 1.02, 0.98, 0.20, 0.22), (0.0, 1.32, 0.98, 0.13, 0.13), (0.0, 1.62, 0.92, 0.08, 0.08),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.85, "Chest": 0.15}, {"Body": 0.45, "Chest": 0.55}, {"Chest": 0.85, "Neck": 0.15}, {"Neck": 0.8, "Head": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.20, 0.15, 0.12, 0.15), hind_radii=(0.26, 0.19, 0.15, 0.18),
        foot_style="column", ear_width=0.03, eye_pos=(0.11, 1.40, 1.00), eye_radius=0.032,
        tail_radii=[0.26, 0.18, 0.12, 0.06], tail_mat="coat",
        detail_fn=details, gait_opts={"walk_amp": 0.32, "run_amp": 0.52, "heavy": True, "gallop": False},
        sig_clip=("FrontRam", 28, sample_front_ram),
        extra_clips=[("TailSweep", 28, sample_tail_sweep)],
        death_opts={"body_z": 1.06, "half_width": 0.62, "leg_len": 1.06}, max_foot_z=0.58,
    )


# ==============================================================================
# 9. GIGANTOPITHECUS (Giant shaggy forest ape, knuckle-walking titan)
# ==============================================================================

def build_gigantopithecus(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.46, 0.22, 0.11), "back": (0.24, 0.11, 0.06), "belly": (0.34, 0.18, 0.10),
        "accent": (0.64, 0.34, 0.16), "dark": (0.12, 0.09, 0.08), "bone": (0.88, 0.84, 0.74),
        "nose": (0.14, 0.10, 0.09), "inner_ear": (0.38, 0.24, 0.18), "brow": (0.16, 0.09, 0.06), "eye": (0.72, 0.42, 0.10),
    }

    def details(fm: fv2.FaunaMesh):
        # Broad shaggy orangutan-gorilla shoulder cape & cheek flanges
        fm.sculpt_fur_tuft((0.0, 0.46, 1.48), (0.0, 0.14, 1.66), 0.38, "accent", {"Chest": 1.0}, thick=0.14)
        for sx in (-1.0, 1.0):
            fm.sculpt_fur_tuft((sx * 0.22, 0.84, 1.42), (sx * 0.36, 0.82, 1.36), 0.12, "back", {"Head": 1.0}, thick=0.06)

    def sample_ground_slam(t: float):
        # Rears briefly then looms heavy shoulders & fists LOW in a crushing ape ground-slam at human height
        if t < 0.38:
            u = rfv2.sm(t / 0.38)
            raise_u, slam = u, 0.0
        elif t < 0.66:
            u = rfv2.sm((t - 0.38) / 0.28)
            raise_u, slam = 1.0 - u, u
        else:
            u = rfv2.sm((t - 0.66) / 0.34)
            raise_u, slam = 0.0, 1.0 - u
        return {
            "Body": (0.26 * raise_u - 0.34 * slam, 0.0, 0.0),
            "Chest": (0.16 * raise_u - 0.28 * slam, 0.0, 0.0),
            "Neck": (-0.12 * raise_u - 0.20 * slam, 0.0, 0.0),
            "Head": (-0.10 * raise_u - 0.16 * slam, 0.0, 0.0),
            "Jaw": (-0.42 * max(raise_u, slam), 0.0, 0.0),
            "Fore.L": (0.85 * raise_u - 0.56 * slam, 0.0, 0.22 * raise_u - 0.14 * slam),
            "LowerFore.L": (-0.52 * raise_u - 0.28 * slam, 0.0, 0.0),
            "Fore.R": (0.85 * raise_u - 0.56 * slam, 0.0, -0.22 * raise_u + 0.14 * slam),
            "LowerFore.R": (-0.52 * raise_u - 0.28 * slam, 0.0, 0.0),
            "Hind.L": (-0.24 * raise_u + 0.18 * slam, 0.0, 0.0),
            "Hind.R": (-0.24 * raise_u + 0.18 * slam, 0.0, 0.0),
        }, (0.0, -0.10 * raise_u + 0.34 * slam, 0.18 * raise_u - 0.24 * slam)

    return rfv2.build_quadruped_fauna(
        out_path, "Gigantopithecus", palette,
        hip_z=0.78, chest_z=1.24,
        neck_base=(0.0, 0.54, 1.30), head_base=(0.0, 0.78, 1.46), muzzle=(0.0, 1.06, 1.36),
        jaw_head=(0.0, 0.82, 1.28), jaw_tail=(0.0, 1.04, 1.24),
        ear_base=(0.22, 0.78, 1.48), ear_tip=(0.30, 0.76, 1.52),
        tail_pts=[(0.0, -0.68, 0.76), (0.0, -0.76, 0.72)],
        fore_pts=[(0.46, 0.50, 1.20), (0.48, 0.48, 0.62), (0.48, 0.52, 0.22), (0.48, 0.56, 0.0)],
        hind_pts=[(0.34, -0.52, 0.76), (0.36, -0.40, 0.42), (0.36, -0.54, 0.18), (0.36, -0.46, 0.0)],
        body_stations=[
            (0.0, -0.70, 0.76, 0.32, 0.34), (0.0, -0.30, 0.94, 0.44, 0.44),
            (0.0, 0.18, 1.14, 0.52, 0.50), (0.0, 0.56, 1.32, 0.50, 0.48),
            (0.0, 0.82, 1.46, 0.26, 0.28), (0.0, 1.06, 1.36, 0.18, 0.16),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.7, "Body": 0.3}, {"Chest": 0.9, "Neck": 0.1}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.22, 0.16, 0.13, 0.15), hind_radii=(0.20, 0.14, 0.11, 0.13),
        foot_style="paw", ear_width=0.05, eye_pos=(0.14, 0.96, 1.48), eye_radius=0.036,
        tail_radii=[0.06, 0.03], tail_mat="back",
        nose_stations=[(0.0, 1.02, 1.38, 0.09, 0.07), (0.0, 1.10, 1.36, 0.07, 0.06)],
        jaw_stations=[(0.0, 0.84, 1.28, 0.16, 0.09), (0.0, 1.06, 1.24, 0.12, 0.07)],
        detail_fn=details, gait_opts={"walk_amp": 0.36, "run_amp": 0.58, "heavy": True, "gallop": False},
        sig_clip=("GroundSlam", 28, sample_ground_slam),
        death_opts={"body_z": 0.78, "half_width": 0.52, "leg_len": 1.06}, max_foot_z=0.56,
    )


# ==============================================================================
# 10, 11, 12. FOREST PREDATORS (Brown Bear, Eurasian Lynx, Amphicyon)
# ==============================================================================

def build_brown_bear(out_path: Path) -> tuple[int, int]:
    palette = {
        "coat": (0.36, 0.22, 0.12), "back": (0.20, 0.12, 0.07), "belly": (0.46, 0.32, 0.20),
        "accent": (0.54, 0.38, 0.24), "dark": (0.10, 0.07, 0.05), "bone": (0.88, 0.84, 0.74),
        "nose": (0.06, 0.05, 0.05), "inner_ear": (0.42, 0.28, 0.22), "brow": (0.18, 0.10, 0.06), "eye": (0.24, 0.14, 0.06),
    }

    def sample_claw_swipe(t: float):
        # Low-looming forward bear maul-swipe aimed at human chest height (not rearing over the player)
        if t < 0.36:
            u = rfv2.sm(t / 0.36)
            coil, swipe = u, 0.0
        elif t < 0.64:
            u = rfv2.sm((t - 0.36) / 0.28)
            coil, swipe = 1.0 - 0.5 * u, u
        else:
            u = rfv2.sm((t - 0.64) / 0.36)
            coil, swipe = 0.5 * (1.0 - u), 1.0 - u
        return {
            "Body": (-0.10 * coil - 0.20 * swipe, 0.0, 0.18 * coil - 0.26 * swipe),
            "Chest": (-0.16 * coil - 0.22 * swipe, 0.0, 0.20 * coil - 0.32 * swipe),
            "Neck": (-0.24 * coil - 0.18 * swipe, 0.0, -0.10 * coil + 0.16 * swipe),
            "Head": (-0.14 * coil - 0.14 * swipe, 0.0, -0.12 * coil + 0.18 * swipe),
            "Jaw": (-0.46 * max(coil, swipe), 0.0, 0.0),
            "Fore.R": (0.52 * coil + 0.48 * swipe, 0.0, -0.34 * coil + 0.72 * swipe),
            "LowerFore.R": (-0.54 * coil - 0.20 * swipe, 0.0, 0.0),
            "Fore.L": (-0.22 * coil - 0.18 * swipe, 0.0, 0.12 * coil),
            "LowerFore.L": (-0.34 * coil, 0.0, 0.0),
        }, (0.0, -0.10 * coil + 0.32 * swipe, -0.14 * coil - 0.14 * swipe)

    def sample_rear(t: float):
        a = math.sin(t * math.pi)
        return {
            "Body": (0.52 * a, 0.0, 0.0), "Chest": (0.22 * a, 0.0, 0.0), "Head": (-0.28 * a, 0.0, 0.0),
            "Jaw": (-0.42 * a, 0.0, 0.0), "Fore.L": (0.68 * a, 0.0, 0.24 * a), "Fore.R": (0.68 * a, 0.0, -0.24 * a),
            "Hind.L": (-0.44 * a, 0.0, 0.0), "Hind.R": (-0.44 * a, 0.0, 0.0),
        }, (0.0, -0.10 * a, 0.36 * a)

    return rfv2.build_quadruped_fauna(
        out_path, "BrownBear", palette,
        hip_z=0.90, chest_z=1.02,
        neck_base=(0.0, 0.62, 1.06), head_base=(0.0, 0.94, 1.12), muzzle=(0.0, 1.36, 1.02),
        jaw_head=(0.0, 0.98, 0.96), jaw_tail=(0.0, 1.30, 0.90),
        ear_base=(0.18, 0.92, 1.28), ear_tip=(0.28, 0.88, 1.40),
        tail_pts=[(0.0, -0.92, 0.92), (0.0, -1.06, 0.84)],
        fore_pts=[(0.34, 0.56, 0.92), (0.36, 0.52, 0.48), (0.36, 0.56, 0.18), (0.36, 0.62, 0.0)],
        hind_pts=[(0.34, -0.62, 0.88), (0.36, -0.48, 0.46), (0.36, -0.64, 0.18), (0.36, -0.56, 0.0)],
        body_stations=[
            (0.0, -0.94, 0.90, 0.28, 0.30), (0.0, -0.56, 0.96, 0.44, 0.46),
            (0.0, 0.0, 1.00, 0.46, 0.48), (0.0, 0.52, 1.08, 0.48, 0.52),
            (0.0, 0.80, 1.12, 0.34, 0.36), (0.0, 1.04, 1.14, 0.26, 0.26), (0.0, 1.36, 1.02, 0.13, 0.12),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.20, 0.145, 0.115, 0.14), hind_radii=(0.22, 0.15, 0.115, 0.14),
        foot_style="paw", ear_width=0.075, eye_pos=(0.16, 1.14, 1.18), eye_radius=0.036,
        tail_radii=[0.08, 0.05], tail_mat="back",
        nose_stations=[(0.0, 1.32, 1.03, 0.09, 0.075), (0.0, 1.42, 1.01, 0.068, 0.058)],
        jaw_stations=[(0.0, 1.00, 0.96, 0.16, 0.085), (0.0, 1.30, 0.90, 0.095, 0.06)],
        gait_opts={"walk_amp": 0.38, "run_amp": 0.68, "heavy": True},
        sig_clip=("ClawSwipe", 26, sample_claw_swipe),
        extra_clips=[("Rear", 28, sample_rear)],
        death_opts={"body_z": 0.92, "half_width": 0.48, "leg_len": 0.90}, max_foot_z=0.50,
    )


def build_eurasian_lynx(out_path: Path) -> tuple[int, int]:
    sc = 0.74
    palette = {
        "coat": (0.70, 0.54, 0.38), "back": (0.46, 0.32, 0.20), "belly": (0.88, 0.84, 0.76),
        "accent": (0.14, 0.11, 0.10), "dark": (0.10, 0.08, 0.08), "bone": (0.92, 0.88, 0.80),
        "nose": (0.28, 0.16, 0.16), "inner_ear": (0.74, 0.58, 0.52), "brow": (0.44, 0.30, 0.20), "eye": (0.90, 0.72, 0.14),
    }

    def details(fm: fv2.FaunaMesh):
        for sx in (-1.0, 1.0):
            # Iconic Lynx black ear tufts & fluffy cheek ruffs!
            fm.sculpt_curved_horn([(sx * 0.22 * sc, 0.70 * sc, 1.24 * sc), (sx * 0.26 * sc, 0.68 * sc, 1.42 * sc)], [0.020, 0.004], "dark", f"Ear.{'L' if sx > 0 else 'R'}", segs=4)
            fm.sculpt_fur_tuft((sx * 0.16 * sc, 0.88 * sc, 0.90 * sc), (sx * 0.26 * sc, 0.84 * sc, 0.76 * sc), 0.075, "belly", {"Head": 1.0}, thick=0.04)

    return rfv2.build_quadruped_fauna(
        out_path, "EurasianLynx", palette,
        hip_z=0.80 * sc, chest_z=0.84 * sc,
        neck_base=(0.0, 0.48 * sc, 0.88 * sc), head_base=(0.0, 0.74 * sc, 0.98 * sc), muzzle=(0.0, 1.06 * sc, 0.92 * sc),
        jaw_head=(0.0, 0.78 * sc, 0.86 * sc), jaw_tail=(0.0, 1.00 * sc, 0.84 * sc),
        ear_base=(0.12 * sc, 0.74 * sc, 1.08 * sc), ear_tip=(0.22 * sc, 0.70 * sc, 1.26 * sc),
        tail_pts=[(0.0, -0.74 * sc, 0.82 * sc), (0.0, -0.94 * sc, 0.72 * sc)],
        fore_pts=[(0.19 * sc, 0.40 * sc, 0.78 * sc), (0.20 * sc, 0.36 * sc, 0.42 * sc), (0.20 * sc, 0.42 * sc, 0.16 * sc), (0.20 * sc, 0.48 * sc, 0.0)],
        hind_pts=[(0.20 * sc, -0.50 * sc, 0.80 * sc), (0.21 * sc, -0.34 * sc, 0.44 * sc), (0.21 * sc, -0.56 * sc, 0.18 * sc), (0.21 * sc, -0.46 * sc, 0.0)],
        body_stations=[
            (0.0, -0.76 * sc, 0.82 * sc, 0.15 * sc, 0.17 * sc), (0.0, -0.44 * sc, 0.84 * sc, 0.22 * sc, 0.24 * sc),
            (0.0, -0.06 * sc, 0.82 * sc, 0.21 * sc, 0.23 * sc), (0.0, 0.36 * sc, 0.86 * sc, 0.24 * sc, 0.26 * sc),
            (0.0, 0.62 * sc, 0.92 * sc, 0.18 * sc, 0.20 * sc), (0.0, 0.84 * sc, 0.98 * sc, 0.18 * sc, 0.17 * sc), (0.0, 1.08 * sc, 0.92 * sc, 0.095 * sc, 0.088 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.85, "Body": 0.15}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.095, 0.068, 0.052, 0.066), hind_radii=(0.11, 0.072, 0.054, 0.066),
        foot_style="paw", ear_width=0.075, eye_pos=(0.125 * sc, 0.94 * sc, 1.00 * sc), eye_radius=0.036,
        tail_radii=[0.07, 0.06], tail_mat="dark",
        nose_stations=[(0.0, 1.04 * sc, 0.93 * sc, 0.048 * sc, 0.042 * sc), (0.0, 1.10 * sc, 0.91 * sc, 0.036 * sc, 0.032 * sc)],
        jaw_stations=[(0.0, 0.80 * sc, 0.86 * sc, 0.09 * sc, 0.05 * sc), (0.0, 1.02 * sc, 0.84 * sc, 0.06 * sc, 0.038 * sc)],
        detail_fn=details, sig_clip=("Bite", 20, rfv2.make_bite_anim(0.8)),
        death_opts={"body_z": 0.76 * sc, "half_width": 0.24, "leg_len": 0.78 * sc}, max_foot_z=0.40,
    )


def build_amphicyon(out_path: Path) -> tuple[int, int]:
    sc = 1.04
    palette = {
        "coat": (0.34, 0.30, 0.26), "back": (0.18, 0.15, 0.13), "belly": (0.50, 0.44, 0.38),
        "accent": (0.24, 0.20, 0.17), "dark": (0.09, 0.08, 0.08), "bone": (0.90, 0.86, 0.76),
        "nose": (0.07, 0.06, 0.06), "inner_ear": (0.38, 0.28, 0.24), "brow": (0.16, 0.14, 0.12), "eye": (0.88, 0.54, 0.10),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Amphicyon", palette,
        hip_z=0.86 * sc, chest_z=0.94 * sc,
        neck_base=(0.0, 0.56 * sc, 0.98 * sc), head_base=(0.0, 0.88 * sc, 1.08 * sc), muzzle=(0.0, 1.34 * sc, 1.00 * sc),
        jaw_head=(0.0, 0.92 * sc, 0.94 * sc), jaw_tail=(0.0, 1.28 * sc, 0.88 * sc),
        ear_base=(0.15 * sc, 0.86 * sc, 1.18 * sc), ear_tip=(0.24 * sc, 0.82 * sc, 1.32 * sc),
        tail_pts=[(0.0, -0.84 * sc, 0.88 * sc), (0.0, -1.24 * sc, 0.70 * sc), (0.0, -1.58 * sc, 0.52 * sc)],
        fore_pts=[(0.26 * sc, 0.48 * sc, 0.88 * sc), (0.28 * sc, 0.44 * sc, 0.46 * sc), (0.28 * sc, 0.48 * sc, 0.18 * sc), (0.28 * sc, 0.54 * sc, 0.0)],
        hind_pts=[(0.26 * sc, -0.56 * sc, 0.86 * sc), (0.28 * sc, -0.40 * sc, 0.46 * sc), (0.28 * sc, -0.62 * sc, 0.18 * sc), (0.28 * sc, -0.52 * sc, 0.0)],
        body_stations=[
            (0.0, -0.86 * sc, 0.86 * sc, 0.20 * sc, 0.22 * sc), (0.0, -0.50 * sc, 0.90 * sc, 0.30 * sc, 0.33 * sc),
            (0.0, -0.04 * sc, 0.92 * sc, 0.32 * sc, 0.35 * sc), (0.0, 0.48 * sc, 0.98 * sc, 0.36 * sc, 0.40 * sc),
            (0.0, 0.76 * sc, 1.04 * sc, 0.26 * sc, 0.28 * sc), (0.0, 1.00 * sc, 1.08 * sc, 0.22 * sc, 0.22 * sc), (0.0, 1.34 * sc, 1.00 * sc, 0.11 * sc, 0.10 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.9, "Chest": 0.1}, {"Body": 0.5, "Chest": 0.5}, {"Chest": 0.9, "Neck": 0.1}, {"Neck": 0.75, "Chest": 0.25}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.15, 0.105, 0.08, 0.10), hind_radii=(0.16, 0.11, 0.08, 0.10),
        foot_style="paw", ear_width=0.075, eye_pos=(0.15 * sc, 1.08 * sc, 1.12 * sc), eye_radius=0.038,
        tail_radii=[0.10, 0.08, 0.05], tail_mat="back",
        nose_stations=[(0.0, 1.30 * sc, 1.01 * sc, 0.075 * sc, 0.065 * sc), (0.0, 1.40 * sc, 0.99 * sc, 0.055 * sc, 0.05 * sc)],
        jaw_stations=[(0.0, 0.94 * sc, 0.94 * sc, 0.13 * sc, 0.07 * sc), (0.0, 1.28 * sc, 0.88 * sc, 0.08 * sc, 0.05 * sc)],
        sig_clip=("Bite", 22, rfv2.make_bite_anim(1.0)),
        death_opts={"body_z": 0.84 * sc, "half_width": 0.36, "leg_len": 0.86 * sc}, max_foot_z=0.46,
    )


# ==============================================================================
# 14, 15, 16, 17. SMALL WOODLAND MAMMALS (Badger, Pine Marten, Red Squirrel, Mesopithecus)
# ==============================================================================

def build_european_badger(out_path: Path) -> tuple[int, int]:
    sc = 0.78
    palette = {
        "coat": (0.52, 0.52, 0.50), "back": (0.34, 0.34, 0.33), "belly": (0.09, 0.09, 0.09),
        "accent": (0.94, 0.94, 0.92), "dark": (0.07, 0.07, 0.07), "bone": (0.86, 0.82, 0.74),
        "nose": (0.08, 0.08, 0.08), "inner_ear": (0.92, 0.92, 0.90), "brow": (0.07, 0.07, 0.07), "eye": (0.08, 0.07, 0.06),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic bold white central face stripe & white cheeks on badger head!
        fm.sculpt_tube([(0.0, 0.54 * sc, 0.56 * sc, 0.065 * sc, 0.04 * sc), (0.0, 0.82 * sc, 0.48 * sc, 0.045 * sc, 0.03 * sc)], "accent", [{"Head": 1.0}] * 2, segs=6)

    return rfv2.build_quadruped_fauna(
        out_path, "EuropeanBadger", palette,
        hip_z=0.34 * sc, chest_z=0.36 * sc,
        neck_base=(0.0, 0.34 * sc, 0.38 * sc), head_base=(0.0, 0.56 * sc, 0.44 * sc), muzzle=(0.0, 0.86 * sc, 0.38 * sc),
        jaw_head=(0.0, 0.58 * sc, 0.36 * sc), jaw_tail=(0.0, 0.80 * sc, 0.34 * sc),
        ear_base=(0.11 * sc, 0.54 * sc, 0.52 * sc), ear_tip=(0.17 * sc, 0.50 * sc, 0.60 * sc),
        tail_pts=[(0.0, -0.56 * sc, 0.34 * sc), (0.0, -0.78 * sc, 0.24 * sc)],
        fore_pts=[(0.18 * sc, 0.30 * sc, 0.30 * sc), (0.20 * sc, 0.28 * sc, 0.14 * sc), (0.20 * sc, 0.32 * sc, 0.06 * sc), (0.20 * sc, 0.36 * sc, 0.0)],
        hind_pts=[(0.19 * sc, -0.36 * sc, 0.32 * sc), (0.20 * sc, -0.26 * sc, 0.16 * sc), (0.20 * sc, -0.38 * sc, 0.06 * sc), (0.20 * sc, -0.30 * sc, 0.0)],
        body_stations=[
            (0.0, -0.58 * sc, 0.34 * sc, 0.20 * sc, 0.20 * sc), (0.0, -0.24 * sc, 0.38 * sc, 0.28 * sc, 0.26 * sc),
            (0.0, 0.18 * sc, 0.38 * sc, 0.26 * sc, 0.25 * sc), (0.0, 0.48 * sc, 0.42 * sc, 0.18 * sc, 0.18 * sc),
            (0.0, 0.66 * sc, 0.44 * sc, 0.15 * sc, 0.14 * sc), (0.0, 0.88 * sc, 0.38 * sc, 0.075 * sc, 0.065 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.8, "Chest": 0.2}, {"Chest": 0.8, "Body": 0.2}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.085 * sc, 0.062 * sc, 0.05 * sc, 0.065 * sc), hind_radii=(0.095 * sc, 0.065 * sc, 0.05 * sc, 0.065 * sc),
        foot_style="paw", ear_width=0.055 * sc, eye_pos=(0.11 * sc, 0.68 * sc, 0.46 * sc), eye_radius=0.026 * sc,
        tail_radii=[0.08 * sc, 0.05 * sc], tail_mat="accent",
        nose_stations=[(0.0, 0.84 * sc, 0.38 * sc, 0.045 * sc, 0.04 * sc), (0.0, 0.90 * sc, 0.37 * sc, 0.032 * sc, 0.03 * sc)],
        detail_fn=details, sig_clip=("Bite", 20, rfv2.make_bite_anim(0.65)),
        death_opts={"body_z": 0.30 * sc, "half_width": 0.24 * sc, "leg_len": 0.32 * sc, "low_crawler": True}, max_foot_z=0.35,
    )


def build_pine_marten(out_path: Path) -> tuple[int, int]:
    sc = 0.64
    palette = {
        "coat": (0.34, 0.20, 0.12), "back": (0.20, 0.11, 0.07), "belly": (0.88, 0.68, 0.34), # Bright creamy-amber throat bib!
        "accent": (0.90, 0.72, 0.36), "dark": (0.10, 0.07, 0.05), "bone": (0.88, 0.84, 0.74),
        "nose": (0.08, 0.06, 0.06), "inner_ear": (0.64, 0.52, 0.40), "brow": (0.18, 0.10, 0.06), "eye": (0.08, 0.06, 0.05),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "PineMarten", palette,
        hip_z=0.36 * sc, chest_z=0.38 * sc,
        neck_base=(0.0, 0.44 * sc, 0.40 * sc), head_base=(0.0, 0.68 * sc, 0.48 * sc), muzzle=(0.0, 0.96 * sc, 0.44 * sc),
        jaw_head=(0.0, 0.70 * sc, 0.40 * sc), jaw_tail=(0.0, 0.90 * sc, 0.38 * sc),
        ear_base=(0.10 * sc, 0.66 * sc, 0.56 * sc), ear_tip=(0.18 * sc, 0.64 * sc, 0.68 * sc),
        tail_pts=[(0.0, -0.66 * sc, 0.38 * sc), (0.0, -1.06 * sc, 0.32 * sc), (0.0, -1.44 * sc, 0.24 * sc)],
        fore_pts=[(0.13 * sc, 0.36 * sc, 0.34 * sc), (0.14 * sc, 0.34 * sc, 0.18 * sc), (0.14 * sc, 0.38 * sc, 0.07 * sc), (0.14 * sc, 0.42 * sc, 0.0)],
        hind_pts=[(0.14 * sc, -0.44 * sc, 0.36 * sc), (0.15 * sc, -0.32 * sc, 0.18 * sc), (0.15 * sc, -0.46 * sc, 0.07 * sc), (0.15 * sc, -0.38 * sc, 0.0)],
        body_stations=[
            (0.0, -0.68 * sc, 0.38 * sc, 0.12 * sc, 0.13 * sc), (0.0, -0.26 * sc, 0.40 * sc, 0.16 * sc, 0.17 * sc),
            (0.0, 0.20 * sc, 0.40 * sc, 0.16 * sc, 0.17 * sc), (0.0, 0.54 * sc, 0.44 * sc, 0.13 * sc, 0.14 * sc),
            (0.0, 0.74 * sc, 0.48 * sc, 0.12 * sc, 0.12 * sc), (0.0, 0.96 * sc, 0.44 * sc, 0.062 * sc, 0.058 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.7, "Chest": 0.3}, {"Chest": 0.8, "Body": 0.2}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.06 * sc, 0.045 * sc, 0.036 * sc, 0.048 * sc), hind_radii=(0.072 * sc, 0.048 * sc, 0.038 * sc, 0.048 * sc),
        foot_style="paw", ear_width=0.06 * sc, eye_pos=(0.095 * sc, 0.80 * sc, 0.50 * sc), eye_radius=0.026 * sc,
        tail_radii=[0.08 * sc, 0.10 * sc, 0.06 * sc], tail_mat="back",
        nose_stations=[(0.0, 0.94 * sc, 0.45 * sc, 0.035 * sc, 0.032 * sc), (0.0, 1.00 * sc, 0.44 * sc, 0.026 * sc, 0.024 * sc)],
        death_opts={"body_z": 0.30 * sc, "half_width": 0.18 * sc, "leg_len": 0.34 * sc, "low_crawler": True}, max_foot_z=0.35,
    )


def build_red_squirrel(out_path: Path) -> tuple[int, int]:
    sc = 0.48
    palette = {
        "coat": (0.76, 0.30, 0.12), "back": (0.54, 0.18, 0.07), "belly": (0.94, 0.90, 0.84),
        "accent": (0.82, 0.36, 0.14), "dark": (0.16, 0.10, 0.08), "bone": (0.90, 0.86, 0.78),
        "nose": (0.12, 0.08, 0.08), "inner_ear": (0.74, 0.46, 0.38), "brow": (0.50, 0.18, 0.08), "eye": (0.05, 0.04, 0.04),
    }

    def details(fm: fv2.FaunaMesh):
        # Iconic big upright curled bushy squirrel tail plume!
        fm.sculpt_tube([
            (0.0, -0.44 * sc, 0.38 * sc, 0.12 * sc, 0.12 * sc),
            (0.0, -0.62 * sc, 0.68 * sc, 0.16 * sc, 0.16 * sc),
            (0.0, -0.48 * sc, 0.96 * sc, 0.15 * sc, 0.15 * sc),
            (0.0, -0.26 * sc, 1.04 * sc, 0.08 * sc, 0.08 * sc),
        ], "accent", [{"Tail": 1.0}, {"Tail": 0.5, "Tail2": 0.5}, {"Tail2": 1.0}, {"Tail2": 1.0}], segs=8)

    return rfv2.build_quadruped_fauna(
        out_path, "RedSquirrel", palette,
        hip_z=0.34 * sc, chest_z=0.36 * sc,
        neck_base=(0.0, 0.28 * sc, 0.38 * sc), head_base=(0.0, 0.46 * sc, 0.48 * sc), muzzle=(0.0, 0.70 * sc, 0.44 * sc),
        jaw_head=(0.0, 0.48 * sc, 0.40 * sc), jaw_tail=(0.0, 0.64 * sc, 0.38 * sc),
        ear_base=(0.08 * sc, 0.44 * sc, 0.56 * sc), ear_tip=(0.13 * sc, 0.42 * sc, 0.78 * sc),
        tail_pts=[(0.0, -0.42 * sc, 0.38 * sc), (0.0, -0.60 * sc, 0.68 * sc), (0.0, -0.46 * sc, 0.96 * sc)],
        fore_pts=[(0.12 * sc, 0.24 * sc, 0.32 * sc), (0.13 * sc, 0.22 * sc, 0.16 * sc), (0.13 * sc, 0.26 * sc, 0.06 * sc), (0.13 * sc, 0.30 * sc, 0.0)],
        hind_pts=[(0.14 * sc, -0.28 * sc, 0.34 * sc), (0.15 * sc, -0.18 * sc, 0.18 * sc), (0.15 * sc, -0.30 * sc, 0.07 * sc), (0.15 * sc, -0.20 * sc, 0.0)],
        body_stations=[
            (0.0, -0.44 * sc, 0.36 * sc, 0.15 * sc, 0.16 * sc), (0.0, -0.14 * sc, 0.40 * sc, 0.20 * sc, 0.21 * sc),
            (0.0, 0.18 * sc, 0.40 * sc, 0.18 * sc, 0.19 * sc), (0.0, 0.48 * sc, 0.48 * sc, 0.14 * sc, 0.14 * sc),
            (0.0, 0.70 * sc, 0.44 * sc, 0.072 * sc, 0.068 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Neck": 0.2}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.06 * sc, 0.042 * sc, 0.032 * sc, 0.042 * sc), hind_radii=(0.08 * sc, 0.05 * sc, 0.036 * sc, 0.048 * sc),
        foot_style="paw", ear_width=0.06 * sc, eye_pos=(0.105 * sc, 0.56 * sc, 0.50 * sc), eye_radius=0.032 * sc,
        tail_radii=[0.06 * sc, 0.06 * sc, 0.05 * sc], tail_mat="accent",
        detail_fn=details, death_opts={"body_z": 0.28 * sc, "half_width": 0.18 * sc, "leg_len": 0.32 * sc, "low_crawler": True}, max_foot_z=0.35,
    )


def build_mesopithecus(out_path: Path) -> tuple[int, int]:
    sc = 0.62
    palette = {
        "coat": (0.48, 0.42, 0.28), "back": (0.30, 0.26, 0.18), "belly": (0.76, 0.70, 0.56),
        "accent": (0.64, 0.52, 0.42), "dark": (0.16, 0.13, 0.11), "bone": (0.86, 0.82, 0.74),
        "nose": (0.24, 0.18, 0.16), "inner_ear": (0.58, 0.44, 0.38), "brow": (0.24, 0.20, 0.14), "eye": (0.16, 0.10, 0.06),
    }
    return rfv2.build_quadruped_fauna(
        out_path, "Mesopithecus", palette,
        hip_z=0.58 * sc, chest_z=0.64 * sc,
        neck_base=(0.0, 0.40 * sc, 0.68 * sc), head_base=(0.0, 0.60 * sc, 0.80 * sc), muzzle=(0.0, 0.82 * sc, 0.76 * sc),
        jaw_head=(0.0, 0.62 * sc, 0.70 * sc), jaw_tail=(0.0, 0.78 * sc, 0.68 * sc),
        ear_base=(0.12 * sc, 0.60 * sc, 0.82 * sc), ear_tip=(0.20 * sc, 0.58 * sc, 0.86 * sc),
        tail_pts=[(0.0, -0.58 * sc, 0.62 * sc), (0.0, -0.96 * sc, 0.72 * sc), (0.0, -1.32 * sc, 0.64 * sc)],
        fore_pts=[(0.16 * sc, 0.36 * sc, 0.60 * sc), (0.17 * sc, 0.34 * sc, 0.32 * sc), (0.17 * sc, 0.38 * sc, 0.12 * sc), (0.17 * sc, 0.42 * sc, 0.0)],
        hind_pts=[(0.16 * sc, -0.44 * sc, 0.58 * sc), (0.17 * sc, -0.32 * sc, 0.32 * sc), (0.17 * sc, -0.48 * sc, 0.12 * sc), (0.17 * sc, -0.40 * sc, 0.0)],
        body_stations=[
            (0.0, -0.60 * sc, 0.60 * sc, 0.14 * sc, 0.15 * sc), (0.0, -0.22 * sc, 0.62 * sc, 0.18 * sc, 0.19 * sc),
            (0.0, 0.22 * sc, 0.66 * sc, 0.20 * sc, 0.21 * sc), (0.0, 0.48 * sc, 0.72 * sc, 0.15 * sc, 0.16 * sc),
            (0.0, 0.64 * sc, 0.80 * sc, 0.15 * sc, 0.16 * sc), (0.0, 0.82 * sc, 0.76 * sc, 0.095 * sc, 0.09 * sc),
        ],
        body_weights=[{"Body": 1.0}, {"Body": 0.75, "Chest": 0.25}, {"Chest": 0.8, "Body": 0.2}, {"Neck": 0.7, "Chest": 0.3}, {"Head": 1.0}, {"Head": 1.0}],
        fore_radii=(0.072 * sc, 0.052 * sc, 0.042 * sc, 0.054 * sc), hind_radii=(0.08 * sc, 0.054 * sc, 0.042 * sc, 0.054 * sc),
        foot_style="paw", ear_width=0.055 * sc, eye_pos=(0.105 * sc, 0.72 * sc, 0.84 * sc), eye_radius=0.032 * sc,
        tail_radii=[0.045 * sc, 0.035 * sc, 0.025 * sc], tail_mat="back",
        death_opts={"body_z": 0.54 * sc, "half_width": 0.20 * sc, "leg_len": 0.58 * sc}, max_foot_z=0.38,
    )


# ==============================================================================
# 19 & 20. WOODLAND BIRDS (Tawny Owl & Wild Turkey w/ Fanned Tail Display)
# ==============================================================================

def build_tawny_owl(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    s = 0.84
    palette = {
        "coat": (0.48, 0.30, 0.18), "back": (0.28, 0.16, 0.09), "belly": (0.72, 0.56, 0.38),
        "accent": (0.62, 0.44, 0.28), "dark": (0.14, 0.10, 0.08), "bone": (0.76, 0.68, 0.44), "eye": (0.05, 0.04, 0.04),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=s, upright=True)
    rig = fv2.build_quadruped_rig("TawnyOwl", bones)
    fm = fv2.FaunaMesh(mats)

    fm.sculpt_tube([(0.0, -0.06 * s, 0.16 * s, 0.12 * s, 0.12 * s), (0.0, 0.0, 0.30 * s, 0.16 * s, 0.15 * s), (0.0, 0.03 * s, 0.46 * s, 0.15 * s, 0.14 * s), (0.0, 0.04 * s, 0.58 * s, 0.15 * s, 0.14 * s)], "coat", [{"Body": 1.0}, {"Body": 0.6, "Chest": 0.4}, {"Chest": 0.6, "Neck": 0.4}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")
    fm.sculpt_curved_horn([(0.0, 0.16 * s, 0.56 * s), (0.0, 0.23 * s, 0.52 * s), (0.0, 0.24 * s, 0.48 * s)], [0.032 * s, 0.018 * s, 0.005 * s], "bone", "Head", segs=5)
    fm.sculpt_tube([(0.0, -0.08 * s, 0.22 * s, 0.08 * s, 0.04 * s), (0.0, -0.24 * s, 0.06 * s, 0.06 * s, 0.02 * s)], "back", [{"Tail": 1.0}] * 2, segs=6)
    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * 0.065 * s, 0.16 * s, 0.58 * s), 0.028 * s, sx, "eye", "glint", "brow", "Head", brow=True)
        fm.sculpt_tube([(sx * 0.13 * s, 0.02 * s, 0.42 * s, 0.055 * s, 0.10 * s), (sx * 0.16 * s, -0.08 * s, 0.24 * s, 0.045 * s, 0.11 * s), (sx * 0.14 * s, -0.14 * s, 0.12 * s, 0.025 * s, 0.06 * s)], "back", [{f"Wing.{side}": 1.0}] * 3, segs=7)
        fm.sculpt_tube([(sx * 0.065 * s, 0.0, 0.20 * s, 0.036 * s, 0.036 * s), (sx * 0.065 * s, 0.01 * s, 0.09 * s, 0.022 * s, 0.022 * s), (sx * 0.065 * s, 0.02 * s, 0.01 * s, 0.032 * s, 0.018 * s)], "bone", [{f"Hind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}], segs=6, flat_bottom_z=0.0)

    mesh_obj = fm.build_skinned_mesh("TawnyOwlMesh", rig, max_ao_dist=0.35 * s, ground_ao_height=0.16 * s)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.28 * s), (0.18 * s, 0.22 * s, 0.20 * s)),
        ("HitZone_Head", "Head", (0.0, 0.08 * s, 0.56 * s), (0.14 * s, 0.15 * s, 0.14 * s)),
        ("HitZone_Legs_HL", "Hind.L", (0.07 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_HR", "Hind.R", (-0.07 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_FL", "Wing.L", (0.14 * s, 0.0, 0.28 * s), (0.06 * s, 0.14 * s, 0.12 * s)),
        ("HitZone_Legs_FR", "Wing.R", (-0.14 * s, 0.0, 0.28 * s), (0.06 * s, 0.14 * s, 0.12 * s)),
    ])
    s_idle, s_walk, s_takeoff, s_hit, s_death = rfv2.make_bird_anims(scale=s)
    fv2.add_action(rig, "Idle", 52, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 26, s_walk, loop=True)
    fv2.add_action(rig, "Takeoff", 26, s_takeoff, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 28, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "tawny_owl", max_foot_z=0.35)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Takeoff", "Hit", "Death"], expected_hitzones=6)


def build_wild_turkey(out_path: Path) -> tuple[int, int]:
    fv2.reset_scene()
    s = 1.15
    palette = {
        "coat": (0.28, 0.20, 0.14), "back": (0.16, 0.14, 0.12), "belly": (0.36, 0.24, 0.16),
        "accent": (0.80, 0.18, 0.14), "dark": (0.10, 0.09, 0.09), "bone": (0.76, 0.64, 0.42), "eye": (0.12, 0.08, 0.06),
    }
    mats = fv2.build_fauna_materials(palette)
    bones = rfv2.build_bird_bones(scale=s, upright=False)
    rig = fv2.build_quadruped_rig("WildTurkey", bones)
    fm = fv2.FaunaMesh(mats)

    fm.sculpt_tube([(0.0, -0.20 * s, 0.24 * s, 0.15 * s, 0.14 * s), (0.0, -0.02 * s, 0.28 * s, 0.21 * s, 0.20 * s), (0.0, 0.16 * s, 0.32 * s, 0.18 * s, 0.18 * s), (0.0, 0.24 * s, 0.44 * s, 0.07 * s, 0.07 * s), (0.0, 0.28 * s, 0.54 * s, 0.072 * s, 0.072 * s)], "coat", [{"Body": 1.0}, {"Body": 0.65, "Chest": 0.35}, {"Chest": 0.8, "Neck": 0.2}, {"Neck": 0.6, "Head": 0.4}, {"Head": 1.0}], segs=12, mat_top="back", mat_bot="belly")
    # Crimson turkey wattle & snood!
    fm.sculpt_fur_tuft((0.0, 0.30 * s, 0.50 * s), (0.0, 0.34 * s, 0.38 * s), 0.045 * s, "accent", {"Head": 1.0}, thick=0.03 * s)
    fm.sculpt_curved_horn([(0.0, 0.34 * s, 0.54 * s), (0.0, 0.42 * s, 0.51 * s)], [0.026 * s, 0.005 * s], "bone", "Head", segs=5)
    # Iconic fanned Wild Turkey tail wheel!
    for ang in (-0.52, -0.34, -0.17, 0.0, 0.17, 0.34, 0.52):
        fm.sculpt_fur_tuft((0.0, -0.20 * s, 0.28 * s), (math.sin(ang) * 0.46 * s, -0.44 * s, (0.28 + math.cos(ang) * 0.42) * s), 0.08 * s, "back" if abs(ang) > 0.2 else "coat", {"Tail": 1.0}, thick=0.02 * s)

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_eye((sx * 0.062 * s, 0.30 * s, 0.55 * s), 0.022 * s, sx, "eye", "glint", "brow", "Head", brow=False)
        fm.sculpt_tube([(sx * 0.17 * s, 0.06 * s, 0.28 * s, 0.055 * s, 0.10 * s), (sx * 0.20 * s, -0.10 * s, 0.26 * s, 0.045 * s, 0.10 * s), (sx * 0.16 * s, -0.24 * s, 0.24 * s, 0.025 * s, 0.06 * s)], "back", [{f"Wing.{side}": 1.0}] * 3, segs=7)
        fm.sculpt_tube([(sx * 0.075 * s, 0.0, 0.20 * s, 0.035 * s, 0.035 * s), (sx * 0.075 * s, -0.02 * s, 0.09 * s, 0.020 * s, 0.020 * s), (sx * 0.075 * s, 0.02 * s, 0.01 * s, 0.032 * s, 0.016 * s)], "bone", [{f"Hind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}, {f"LowerHind.{side}": 1.0}], segs=6, flat_bottom_z=0.0)

    mesh_obj = fm.build_skinned_mesh("WildTurkeyMesh", rig, max_ao_dist=0.45 * s, ground_ao_height=0.18 * s)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", (0.0, 0.0, 0.28 * s), (0.22 * s, 0.26 * s, 0.22 * s)),
        ("HitZone_Head", "Head", (0.0, 0.28 * s, 0.52 * s), (0.10 * s, 0.12 * s, 0.12 * s)),
        ("HitZone_Legs_HL", "Hind.L", (0.08 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_HR", "Hind.R", (-0.08 * s, 0.0, 0.10 * s), (0.05 * s, 0.06 * s, 0.10 * s)),
        ("HitZone_Legs_FL", "Wing.L", (0.18 * s, 0.0, 0.26 * s), (0.07 * s, 0.15 * s, 0.12 * s)),
        ("HitZone_Legs_FR", "Wing.R", (-0.18 * s, 0.0, 0.26 * s), (0.07 * s, 0.15 * s, 0.12 * s)),
    ])

    def sample_display(t: float):
        a = math.sin(t * math.pi)
        return {"Body": (-0.14 * a, 0.0, 0.0), "Tail": (-0.42 * a, 0.0, 0.08 * math.sin(t * math.tau * 2.0)), "Wing.L": (0.18 * a, -0.35 * a, 0.0), "Wing.R": (0.18 * a, 0.35 * a, 0.0)}, (0.0, 0.0, 0.0)

    s_idle, s_walk, s_takeoff, s_hit, s_death = rfv2.make_bird_anims(scale=s)
    fv2.add_action(rig, "Idle", 52, s_idle, loop=True)
    fv2.add_action(rig, "Walk", 26, s_walk, loop=True)
    fv2.add_action(rig, "Takeoff", 26, s_takeoff, loop=False)
    fv2.add_action(rig, "Display", 30, sample_display, loop=False)
    fv2.add_action(rig, "Hit", 16, s_hit, loop=False)
    fv2.add_action(rig, "Death", 28, s_death, loop=False)
    fv2.verify_death_grounding(rig, mesh_obj, "wild_turkey", max_foot_z=0.38)
    return fv2.export_fauna_glb(out_path, rig, ["Idle-loop", "Walk-loop", "Takeoff", "Display", "Hit", "Death"], expected_hitzones=6)


# ==============================================================================
# DRIVER
# ==============================================================================

BUILDERS = {
    "roe_deer": build_roe_deer,
    "heterodontosaurus": build_heterodontosaurus,
    "sinosauropteryx": build_sinosauropteryx,
    "sivatherium": build_sivatherium,
    "chalicotherium": build_chalicotherium,
    "american_mastodon": build_american_mastodon,
    "brachiosaurus_fernback": build_brachiosaurus_fernback,
    "stegosaurus_mossplate": build_stegosaurus_mossplate,
    "gigantopithecus": build_gigantopithecus,
    "brown_bear": build_brown_bear,
    "eurasian_lynx": build_eurasian_lynx,
    "amphicyon": build_amphicyon,
    "allosaurus": build_allosaurus,
    "european_badger": build_european_badger,
    "pine_marten": build_pine_marten,
    "red_squirrel": build_red_squirrel,
    "mesopithecus": build_mesopithecus,
    "microraptor": build_microraptor,
    "tawny_owl": build_tawny_owl,
    "wild_turkey": build_wild_turkey,
}


def main() -> None:
    only: set[str] | None = None
    for arg in sys.argv:
        if arg.startswith("--only="):
            only = {s.strip() for s in arg.split("=", 1)[1].split(",") if s.strip()}

    print("=== Generating Sunbough Forest Regional Fauna V2 (20 GLBs) ===")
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
