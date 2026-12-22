"""Generate the shared skinned lineage bodies and Stone Age role gear."""

import argparse
import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_tribesman_rig import (
    SkinnedMesh, _head_shape, _limb_shape, _torso_shape,
    animate, animate_action_clips, joint, make_armature, material,
)

LINEAGES = ("crag_born", "goliath", "swift_kin", "stalker", "ash_walker", "fen_tidal", "caveman")
BODY_VARIANTS = ("broad", "braided", "child", "cropped", "twin_knots", "boy")


class PilotMesh(SkinnedMesh):
    def __init__(self, lineage=None):
        super().__init__()
        for name, color in {
            "auburn": (0.135, 0.051, 0.026),
            "leather": (0.36, 0.19, 0.091),
            "wood": (0.29, 0.135, 0.054),
            "flint": (0.27, 0.32, 0.34),
            "edge": (0.53, 0.58, 0.55),
            "reed": (0.52, 0.36, 0.14),
            "straw": (0.72, 0.54, 0.25),
            "ochre": (0.72, 0.34, 0.12),
        }.items():
            self.materials[name] = material(f"Mat_{name.title()}", color, 0.96)
        if lineage == "stalker":
            self.materials["skin"] = material("Mat_StalkerSkin", (0.40, 0.28, 0.20), 0.92)
            self.materials["skin_shade"] = material("Mat_StalkerSkinShade", (0.31, 0.21, 0.15), 0.93)
            self.materials["hair"] = material("Mat_StalkerHair", (0.044, 0.045, 0.039), 0.98)
            self.materials["paint"] = material("Mat_StalkerSkinPaint", (0.14, 0.23, 0.15), 0.93)
        elif lineage == "ash_walker":
            self.materials["skin"] = material("Mat_AshSkin", (0.29, 0.27, 0.30), 0.92)
            self.materials["skin_shade"] = material("Mat_AshSkinShade", (0.22, 0.20, 0.23), 0.93)
            self.materials["hair"] = material("Mat_AshHair", (0.69, 0.67, 0.62), 0.98)
            self.materials["auburn"] = material("Mat_AshHairShade", (0.49, 0.48, 0.47), 0.96)
            self.materials["obsidian"] = material("Mat_Obsidian", (0.078, 0.065, 0.088), 0.88)
            ember = material("Mat_EmberSkinPaint", (0.79, 0.22, 0.045), 0.89)
            shader = ember.node_tree.nodes.get("Principled BSDF")
            shader.inputs["Emission Color"].default_value = (1.0, 0.21, 0.035, 1.0)
            shader.inputs["Emission Strength"].default_value = 0.42
            self.materials["ember"] = ember
        elif lineage == "fen_tidal":
            self.materials["skin"] = material("Mat_FenSkin", (0.19, 0.34, 0.27), 0.92)
            self.materials["skin_shade"] = material("Mat_FenSkinShade", (0.14, 0.25, 0.20), 0.93)
            self.materials["hair"] = material("Mat_KelpHair", (0.033, 0.130, 0.084), 0.96)
            self.materials["auburn"] = material("Mat_DeepKelpHair", (0.049, 0.19, 0.12), 0.94)
            self.materials["fin"] = material("Mat_FinSkin", (0.18, 0.45, 0.33), 0.89)
            self.materials["gold"] = material("Mat_GoldEye", (0.77, 0.47, 0.085), 0.89)
        elif lineage == "caveman":
            self.materials["skin"] = material("Mat_CaveSkin", (0.37, 0.216, 0.13), 0.92)
            self.materials["skin_shade"] = material("Mat_CaveSkinShade", (0.28, 0.16, 0.095), 0.93)
            self.materials["hair"] = material("Mat_ShagHair", (0.084, 0.045, 0.024), 0.98)

    def bar(self, start, end, radius, surface, bone="Chest", sides=6):
        self.tube([(start, radius, radius, bone), (end, radius, radius, bone)],
                  [surface], sides=sides)

    def plate(self, points, depth, surface, rim, bone="Chest"):
        """Make a faceted solid from a counterclockwise outline in the X/Z plane."""
        start = len(self.vertices)
        count = len(points)
        self.vertices.extend((x, y + offset, z) for offset in (-depth, depth) for x, y, z in points)
        self.weights.extend([{bone: 1.0}] * (count * 2))
        uv = [(x, z) for x, _, z in points]
        back, front = list(range(start, start + count)), list(range(start + count, start + 2 * count))
        self._face(tuple(back), uv, surface)
        self._face(tuple(reversed(front)), list(reversed(uv)), surface)
        for i in range(count):
            nxt = (i + 1) % count
            self._face((back[nxt], back[i], front[i], front[nxt]),
                       [(0, 0), (1, 0), (1, 1), (0, 1)], rim)


def body(mesh, variant, lineage):
    broad = variant == "broad"
    male = variant in ("broad", "cropped")
    female = variant in ("braided", "twin_knots")
    child = variant in ("child", "boy")
    chest_width = 0.270 if broad else (0.218 if child else 0.234)
    hip_width = 0.214 if broad else (0.194 if child else 0.224)
    waist = 0.184 if broad else (0.154 if female else 0.164)
    if variant == "cropped":
        chest_width, hip_width, waist = 0.254, 0.206, 0.174
    elif variant == "twin_knots":
        chest_width, hip_width, waist = 0.244, 0.216, 0.162
    if lineage == "stalker":
        chest_width *= 0.90
        hip_width *= 0.90
        waist *= 0.86
    tunic = "hide" if variant == "boy" else ("leather" if variant == "child" else "skin")
    upper_chest = "hide" if female else tunic
    chest_shelf = 0.15 if male else (0.10 if female else 0.05)

    mesh.loft([
        ((0, 0.015, 0.67), hip_width + 0.026, 0.184, "Hips", _torso_shape(belly=0.04)),
        ((0, 0.016, 0.79), hip_width + 0.014, 0.170, "Hips", _torso_shape(belly=0.04)),
        ((0, 0.012, 0.94), hip_width, 0.158, "Hips", _torso_shape(spine_groove=0.08)),
        ((0, 0.002, 1.04), waist, 0.124, {"Hips": 0.65, "Spine": 0.35}, _torso_shape(spine_groove=0.08)),
        ((0, 0.002, 1.12), waist, 0.132, {"Hips": 0.18, "Spine": 0.82}, _torso_shape(spine_groove=0.09)),
        ((0, 0.009, 1.30), chest_width - 0.022, 0.162, {"Spine": 0.35, "Chest": 0.65}, _torso_shape(chest_shelf=chest_shelf, spine_groove=0.10)),
        ((0, -0.003, 1.43), chest_width, 0.142, "Chest", _torso_shape(chest_shelf=chest_shelf * 0.85, spine_groove=0.10)),
        ((0, 0.002, 1.52), 0.106 if broad else 0.095, 0.094, {"Chest": 0.77, "Neck": 0.23}),
        ((0, 0.018, 1.60), 0.078, 0.077, {"Neck": 0.66, "Head": 0.34}),
    ], ["hide", "fur_dark", "leather", "trim", tunic, upper_chest, "skin", "skin"], sides=10)

    # Notched FactionTrim front tabard & rear flap + bone buckle.
    mesh.loft([
        ((-0.015, 0.195, 0.60), 0.055, 0.015, "Hips"),
        ((-0.018, 0.190, 0.755), 0.092, 0.017, "Hips"),
        ((-0.018, 0.174, 0.91), 0.116, 0.019, "Hips"),
        ((-0.018, 0.142, 1.085), 0.122, 0.017, {"Hips": 0.45, "Spine": 0.55}),
    ], ["trim", "trim", "trim"], sides=6)
    mesh.box_prism((0.08, 0.138, 1.068), (0.042, 0.018, 0.036), "bone", "Hips")

    if not child:
        # Compact hip pouch tucked flush on right hip (safe from back/chestwear mounts).
        px = -(hip_width - 0.015)
        mesh.box_prism((px, 0.02, 0.93), (0.036, 0.055, 0.062), "leather", "Hips",
                       rot_euler=(0.0, 0.10, 0.0), taper_top=(0.82, 0.85))
    if male:
        # Diagonal baldric strap flush across torso so worn chestwear/armor still layers cleanly.
        sx = (0.85 if lineage == "stalker" else 1.0) * 0.86
        mesh.loft([
            ((-0.175 * sx, 0.05, 1.09), 0.028, 0.016, {"Spine": 0.6, "Hips": 0.4}),
            ((-0.03 * sx, 0.162, 1.24), 0.032, 0.016, {"Spine": 0.35, "Chest": 0.65}),
            ((0.11 * sx, 0.150, 1.41), 0.034, 0.016, "Chest"),
            ((0.14 * sx, 0.01, 1.50), 0.034, 0.018, "Chest"),
            ((0.08 * sx, -0.150, 1.40), 0.032, 0.016, "Chest"),
            ((-0.13 * sx, -0.148, 1.15), 0.030, 0.016, "Spine"),
        ], ["leather"] * 5, sides=6)
    if lineage == "ash_walker":
        # Set the bead collar high above the shared chestwear and basket mounts.
        for i in range(7):
            angle = (i - 3) * 0.35
            x, y = 0.113 * math.sin(angle), 0.109 * math.cos(angle)
            z = 1.542 + abs(x) * 0.24
            mesh.bar((x, y, z - 0.014), (x, y, z + 0.014), 0.022, "obsidian", "Neck")


def braid(mesh, start, end, radius, dark):
    for strand, surface in enumerate(("hair", dark, dark)):
        profiles = []
        for step in range(9):
            t = step / 8
            phase = t * 2.25 * math.tau + strand * math.tau / 3
            taper = 1.0 - 0.43 * t
            x = start[0] + (end[0] - start[0]) * t + math.cos(phase) * radius * 0.48 * taper
            y = start[1] + (end[1] - start[1]) * t + math.sin(phase) * radius * 0.48 * taper
            z = start[2] + (end[2] - start[2]) * t
            profiles.append(((x, y, z), radius * 0.59 * taper, radius * 0.59 * taper, "Head"))
        mesh.loft(profiles, [surface] * 8, sides=5)
    mesh.bar((end[0], end[1], end[2] - 0.005), (end[0], end[1], end[2] + 0.029),
             radius * 0.78, "bone", "Head")


def goliath_hair(mesh, variant, hair, crown):
    if variant == "cropped":
        mesh.tube([
            ((-0.013, -0.036, crown - 0.025), 0.104, 0.138, "Head"),
            ((-0.026, -0.048, crown + 0.026), 0.100, 0.119, "Head"),
            ((-0.042, -0.077, crown + 0.105), 0.053, 0.081, "Head"),
        ], [hair, "auburn"], sides=7)
        mesh.tube([
            ((-0.046, 0.132, 1.507), 0.055, 0.036, "Head"),
            ((-0.027, 0.144, 1.574), 0.098, 0.049, "Head"),
            ((0.000, 0.107, 1.659), 0.105, 0.060, "Head"),
        ], [hair, hair], sides=8)
        mesh.bar((-0.052, 0.157, 1.533), (-0.043, 0.152, 1.563), 0.028, "bone", "Head")
    elif variant == "twin_knots":
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.084, -0.050, crown - 0.027), 0.068, 0.068, "Head"),
                (joint(side, 0.111, -0.069, crown + 0.039), 0.074, 0.072, "Head"),
                (joint(side, 0.134, -0.083, crown + 0.081), 0.067, 0.057, "Head"),
                (joint(side, 0.142, -0.094, crown + 0.135), 0.029, 0.039, "Head"),
            ], [hair, "leather", hair], sides=8)
            mesh.bar(joint(side, 0.119, 0.059, 1.621), joint(side, 0.134, 0.047, 1.660),
                     0.024, "bone", "Head")
    elif variant == "boy":
        mesh.tube([
            ((0.0, 0.033, crown - 0.093), 0.100, 0.091, "Head"),
            ((0.015, 0.012, crown - 0.014), 0.082, 0.077, "Head"),
            ((0.042, -0.024, crown + 0.068), 0.067, 0.063, "Head"),
            ((0.078, -0.077, crown + 0.120), 0.024, 0.030, "Head"),
        ], [hair, hair, "auburn"], sides=7)
    else:
        # Tall tied hair with a heavy beard or a single braid on the original adults.
        mesh.tube([
            ((0, -0.059, crown - 0.01), 0.065, 0.061, "Head"),
            ((0, -0.066, crown + 0.052), 0.045, 0.044, "Head"),
            ((0, -0.090, crown + 0.093), 0.072, 0.058, "Head"),
            ((0, -0.105, crown + 0.146), 0.040, 0.035, "Head"),
        ], [hair, "leather", hair], sides=7)
        if variant == "broad":
            mesh.tube([
                ((0, 0.126, 1.516), 0.079, 0.045, "Head"),
                ((0, 0.119, 1.589), 0.119, 0.067, "Head"),
                ((0, 0.108, 1.659), 0.105, 0.071, "Head"),
            ], [hair, hair], sides=8)
        elif variant == "braided":
            braid(mesh, (0.092, -0.030, crown), (0.132, -0.157, 1.498), 0.056, "auburn")


def swift_kin_headwear(mesh, variant, hair, width, crown):
    for side in (-1, 1):
        mesh.tube([
            (joint(side, width * 0.77, 0.029, 1.674), 0.032, 0.040, "Head"),
            (joint(side, width * 1.12, 0.003, 1.742), 0.043, 0.031, "Head"),
            (joint(side, width * 1.47, -0.043, 1.847), 0.004, 0.006, "Head"),
        ], ["skin", "skin"], sides=5)
    if variant == "cropped":
        mesh.tube([
            ((0.000, 0.022, crown - 0.065), 0.079, 0.053, "Head"),
            ((-0.011, -0.041, crown + 0.032), 0.080, 0.062, "Head"),
            ((-0.042, -0.142, crown + 0.065), 0.057, 0.027, "Head"),
            ((-0.066, -0.257, crown + 0.011), 0.005, 0.008, "Head"),
        ], [hair, "auburn", hair], sides=6)
        mesh.bar((-0.140, 0.016, 1.718), (-0.166, 0.006, 1.771), 0.020, "bone", "Head")
    elif variant == "twin_knots":
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.077, -0.052, crown - 0.060), 0.060, 0.059, "Head"),
                (joint(side, 0.112, -0.091, crown + 0.009), 0.069, 0.058, "Head"),
                (joint(side, 0.121, -0.126, crown + 0.054), 0.050, 0.044, "Head"),
                (joint(side, 0.139, -0.178, crown + 0.075), 0.017, 0.020, "Head"),
            ], [hair, "leather", hair], sides=6)
        mesh.bar((-0.088, 0.110, 1.791), (0.102, 0.097, 1.811), 0.022, "leather", "Head")
    elif variant == "boy":
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.037, 0.025, crown - 0.087), 0.070, 0.055, "Head"),
                (joint(side, 0.057, 0.049, crown - 0.015), 0.057, 0.048, "Head"),
                (joint(side, 0.100, 0.096, crown + 0.048), 0.006, 0.009, "Head"),
            ], [hair, "auburn"], sides=6)
    else:
        for index, x in enumerate((-0.086, 0.0, 0.079)):
            mesh.tube([
                ((x, -0.038, crown - 0.029), 0.054, 0.049, "Head"),
                ((x * 1.15, -0.114, crown + 0.085 - 0.019 * index), 0.005, 0.005, "Head"),
            ], [hair], sides=5)
        if variant == "braided":
            braid(mesh, (-0.073, -0.109, 1.823), (-0.117, -0.184, 1.578), 0.042, "auburn")


def stalker_headwear(mesh, variant, hair, width, crown):
    for side in (-1, 1):
        mesh.tube([
            (joint(side, width * 0.78, 0.031, 1.682), 0.030, 0.041, "Head"),
            (joint(side, width * 1.11, -0.030, 1.736), 0.034, 0.030, "Head"),
            (joint(side, width * 1.31, -0.101, 1.815), 0.004, 0.007, "Head"),
        ], ["skin", "skin"], sides=5)
        mesh.bar(joint(side, 0.052, 0.151, 1.686), joint(side, 0.106, 0.109, 1.650),
                 0.017, "paint", "Head")

    # Keep a swept crest across the lineup, with different angles and binding.
    x, rake, rise, crest_width = {
        "broad": (0.0, 0.17, 0.17, 0.058),
        "cropped": (-0.082, 0.25, 0.08, 0.073),
        "braided": (0.034, 0.17, 0.14, 0.055),
        "twin_knots": (0.063, 0.22, 0.10, 0.048),
        "boy": (0.067, 0.15, 0.11, 0.054),
        "child": (-0.040, 0.12, 0.07, 0.070),
    }[variant]
    mesh.tube([
        ((0.0, 0.017, crown - 0.090), crest_width, 0.073, "Head"),
        ((x * 0.4, -0.049, crown + rise * 0.36), crest_width * 1.14, 0.085, "Head"),
        ((x, -rake, crown + rise), 0.006, 0.009, "Head"),
    ], [hair, "hair"], sides=7)
    if variant == "braided":
        braid(mesh, (0.105, -0.060, crown - 0.05), (0.192, -0.096, 1.533), 0.049, "hair")
    elif variant == "twin_knots":
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.071, -0.089, crown - 0.028), 0.051, 0.056, "Head"),
                (joint(side, 0.111, -0.128, crown + 0.032), 0.064, 0.055, "Head"),
                (joint(side, 0.134, -0.156, crown + 0.069), 0.026, 0.028, "Head"),
            ], ["hair", "leather"], sides=7)
    elif variant == "child":
        braid(mesh, (-0.094, -0.073, crown - 0.076), (-0.156, -0.098, 1.702), 0.035, "hair")


def ash_walker_locks(mesh, variant, crown):
    for side in (-1, 1):
        mesh.bar(joint(side, 0.050, 0.153, 1.687), joint(side, 0.103, 0.104, 1.646),
                 0.016, "ember", "Head")
        mesh.bar(joint(side, 0.079, 0.139, 1.669), joint(side, 0.105, 0.096, 1.626),
                 0.011, "ember", "Head")
    # Each entry gives the roots and tips of the visible silver locks in head space.
    locks = {
        "broad": ((-0.076, 0.024, -0.125, -0.177, -0.065),
                  (0.000, 0.012, 0.019, -0.175, 0.184), (0.078, 0.022, 0.153, -0.144, -0.082)),
        "cropped": ((-0.081, 0.041, 0.087, -0.109, 0.108),
                    (0.000, 0.040, 0.181, -0.129, 0.055), (0.082, -0.001, 0.192, -0.122, -0.042)),
        "braided": ((-0.072, 0.054, -0.152, -0.040, -0.093),
                    (0.028, 0.025, 0.123, -0.149, 0.078)),
        "twin_knots": ((-0.073, -0.045, -0.155, -0.130, 0.123),
                       (0.073, -0.045, 0.150, -0.144, 0.149)),
        "boy": ((-0.053, -0.020, -0.093, 0.089, 0.031),
                (0.045, -0.033, 0.111, 0.094, 0.104)),
        "child": ((-0.063, 0.004, -0.144, 0.019, -0.141),
                  (0.041, 0.023, 0.114, 0.007, -0.105), (0.000, -0.035, -0.041, -0.087, 0.064)),
    }[variant]
    for x, y, tip_x, tip_y, tip_z in locks:
        mesh.tube([
            ((x, y, crown - 0.096), 0.066, 0.071, "Head"),
            (((x + tip_x) * 0.5, (y + tip_y) * 0.5, crown + tip_z * 0.35), 0.065, 0.057, "Head"),
            ((tip_x, tip_y, crown + tip_z), 0.012, 0.018, "Head"),
        ], ["hair", "auburn"], sides=6)
    if variant == "braided":
        braid(mesh, (0.103, -0.031, crown - 0.058), (0.164, -0.073, 1.510), 0.057, "auburn")


def fen_tidal_fins(mesh, variant, width, crown):
    for side in (-1, 1):
        mesh.tube([
            (joint(side, width * 0.76, 0.014, 1.685), 0.030, 0.039, "Head"),
            (joint(side, width * 1.17, -0.027, 1.744), 0.042, 0.051, "Head"),
            (joint(side, width * 1.67, -0.105, 1.820), 0.003, 0.005, "Head"),
        ], ["skin", "fin"], sides=5)
        mesh.bar(joint(side, width * 0.93, 0.057, 1.649), joint(side, width * 0.96, 0.069, 1.672),
                 0.019, "bone", "Head")
    lateral, height, sweep = {
        "broad": (0.000, 0.157, -0.172), "cropped": (-0.081, 0.105, -0.243),
        "braided": (0.050, 0.134, -0.165), "twin_knots": (-0.033, 0.166, -0.126),
        "boy": (0.053, 0.116, -0.091), "child": (-0.070, 0.074, -0.164),
    }[variant]
    mesh.tube([
        ((0.0, 0.016, crown - 0.104), 0.071, 0.052, "Head"),
        ((lateral * 0.45, -0.051, crown + height * 0.30), 0.062, 0.069, "Head"),
        ((lateral, sweep, crown + height), 0.006, 0.010, "Head"),
    ], ["hair", "fin"], sides=6)
    if variant in ("braided", "twin_knots", "child"):
        sides = (-1, 1) if variant == "twin_knots" else (1,)
        for side in sides:
            braid(mesh, joint(side, 0.087, -0.048, crown - 0.082),
                  joint(side, 0.151, -0.097, 1.609 if variant == "braided" else 1.739), 0.041, "auburn")


def cave_kin_mane(mesh, variant, crown):
    jaw_depth = 0.167 if variant in ("broad", "cropped") else 0.149
    for side in (-1, 1):
        mesh.tube([
            (joint(side, 0.066, jaw_depth - 0.030, 1.587), 0.025, 0.026, "Head"),
            (joint(side, 0.073, jaw_depth + 0.011, 1.634), 0.020, 0.020, "Head"),
            (joint(side, 0.080, jaw_depth, 1.664), 0.004, 0.005, "Head"),
        ], ["bone", "bone"], sides=5)
    for i, (tip_x, tip_z) in enumerate({
        "broad": ((-0.166, 1.613), (0.014, 1.522), (0.183, 1.591)),
        "cropped": ((-0.176, 1.737), (0.029, 1.652), (0.162, 1.712)),
        "braided": ((-0.179, 1.563), (0.027, 1.635), (0.169, 1.523)),
        "twin_knots": ((-0.195, 1.744), (0.020, 1.684), (0.192, 1.746)),
        "boy": ((-0.136, 1.773), (0.024, 1.668), (0.147, 1.745)),
        "child": ((-0.155, 1.672), (0.011, 1.734), (0.166, 1.655)),
    }[variant]):
        x = (i - 1) * 0.091
        mesh.tube([
            ((x, -0.066, crown - 0.035), 0.067, 0.063, "Head"),
            ((tip_x * 0.79, -0.142, (crown + tip_z) * 0.5), 0.062, 0.057, "Head"),
            ((tip_x, -0.156, tip_z), 0.012, 0.019, "Head"),
        ], ["hair", "auburn"], sides=7)
    if variant in ("braided", "twin_knots"):
        braid(mesh, (0.113, -0.033, crown - 0.079), (0.167, -0.068, 1.508), 0.049, "auburn")


def head(mesh, variant, lineage):
    broad = variant == "broad"
    child = variant in ("child", "boy")
    hair = "hair" if variant in ("broad", "cropped", "boy") else "auburn"
    width = 0.144 if broad else (0.152 if child else 0.128)
    crown = 1.914 if child else 1.866
    jaw = 0.111 if broad else 0.085
    if variant == "cropped":
        width, jaw = 0.136, 0.104
    elif variant == "twin_knots":
        width, jaw = 0.134, 0.091
    if lineage in ("stalker", "ash_walker"):
        jaw *= 0.90
    elif lineage == "caveman":
        jaw *= 1.30
    brow_amt = 0.16 if broad or lineage == "caveman" else (0.06 if child else 0.10)
    jaw_amt = 1.0 if broad or variant == "cropped" or lineage == "caveman" else 0.55
    mesh.loft([
        ((0, 0.036, 1.564), jaw * 0.84, 0.090, "Head", _head_shape(jaw_square=jaw_amt * 0.6)),
        ((0, 0.056, 1.632), jaw, 0.112, "Head", _head_shape(jaw_square=jaw_amt, temple_pinch=0.10)),
        ((0, 0.034, 1.692), width * 0.94, 0.124, "Head", _head_shape(jaw_square=jaw_amt * 0.5, temple_pinch=0.14)),
        ((0, 0.030, 1.742), width, 0.130, "Head", _head_shape(brow_push=brow_amt, temple_pinch=0.12)),
        ((0, 0.015, 1.805), width * 0.96, 0.125, "Head", _head_shape(brow_push=brow_amt * 0.35)),
        ((0, -0.004, crown), width * 0.64, 0.096, "Head"),
    ], ["skin_shade", "skin", "skin", "skin", "skin"], sides=10)
    mesh.loft([
        ((0, -0.072, 1.668 if broad else 1.623), width * 0.84, 0.102, "Head"),
        ((0, -0.040, 1.762), width * 1.08, 0.120, "Head"),
        ((0, -0.011, crown - 0.023), width * 1.00, 0.136, "Head"),
        ((0, -0.030, crown + 0.031), width * 0.66, 0.092, "Head"),
    ], [hair] * 3, sides=9)
    mesh.loft([
        ((0, 0.148, 1.648), 0.032, 0.022, "Head"),
        ((0, 0.168, 1.682), 0.032, 0.032, "Head"),
        ((0, 0.140, 1.734), 0.019, 0.018, "Head"),
    ], ["skin", "skin"], sides=5)
    brow = "obsidian" if lineage == "ash_walker" else hair
    eye = {"ash_walker": "ember", "fen_tidal": "gold"}.get(lineage, "eye")
    for side in (-1, 1):
        mesh.bar(joint(side, 0.042, 0.149, 1.728), joint(side, 0.102, 0.117, 1.737),
                 0.019 if broad else 0.015, brow, "Head")
        mesh.bar(joint(side, 0.044, 0.146, 1.699), joint(side, 0.090, 0.125, 1.703),
                 0.011, eye, "Head", sides=5)
        mesh.box_prism(joint(side, width * 0.94, 0.022, 1.690), (0.018, 0.026, 0.040),
                       "skin_shade", "Head", rot_euler=(0.0, side * 0.16, -side * 0.18))
    if lineage == "goliath":
        goliath_hair(mesh, variant, hair, crown)
    elif lineage == "swift_kin":
        swift_kin_headwear(mesh, variant, hair, width, crown)
    elif lineage == "stalker":
        stalker_headwear(mesh, variant, hair, width, crown)
    elif lineage == "ash_walker":
        ash_walker_locks(mesh, variant, crown)
    elif lineage == "fen_tidal":
        fen_tidal_fins(mesh, variant, width, crown)
    elif lineage == "caveman":
        cave_kin_mane(mesh, variant, crown)
    elif variant == "cropped":
        mesh.tube([
            ((0.005, -0.105, 1.745), 0.096, 0.078, "Head"),
            ((0.011, -0.042, 1.819), 0.093, 0.106, "Head"),
            ((0.022, 0.012, 1.879), 0.069, 0.090, "Head"),
            ((0.030, 0.040, 1.925), 0.038, 0.058, "Head"),
        ], ["hair", "hair", "hair"], sides=7)
        mesh.tube([
            ((0.0, 0.113, 1.566), 0.066, 0.046, "Head"),
            ((0.0, 0.125, 1.607), 0.086, 0.051, "Head"),
            ((0.0, 0.149, 1.652), 0.057, 0.037, "Head"),
        ], ["hair", "hair"], sides=7)
        mesh.bar((-0.103, 0.092, 1.650), (-0.121, 0.074, 1.687), 0.013, "bone", "Head")
    elif variant == "twin_knots":
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.100, -0.073, 1.815), 0.067, 0.062, "Head"),
                (joint(side, 0.142, -0.090, 1.864), 0.083, 0.075, "Head"),
                (joint(side, 0.150, -0.097, 1.919), 0.061, 0.059, "Head"),
                (joint(side, 0.135, -0.090, 1.951), 0.030, 0.031, "Head"),
            ], ["auburn", "hair", "auburn"], sides=7)
            mesh.bar(joint(side, 0.116, 0.037, 1.630), joint(side, 0.124, 0.037, 1.665),
                     0.022, "bone", "Head")
        mesh.bar((-0.111, 0.093, 1.782), (0.102, 0.102, 1.800), 0.022, "leather", "Head")
    elif variant == "boy":
        mesh.tube([
            ((-0.032, 0.054, 1.817), 0.103, 0.069, "Head"),
            ((-0.057, 0.066, 1.888), 0.084, 0.070, "Head"),
            ((-0.089, 0.042, 1.953), 0.030, 0.038, "Head"),
        ], ["hair", "auburn"], sides=7)
    elif broad:
        mesh.tube([
            ((0, 0.128, 1.546), 0.079, 0.044, "Head"),
            ((0, 0.122, 1.603), 0.113, 0.066, "Head"),
            ((0, 0.114, 1.658), 0.106, 0.063, "Head"),
        ], ["hair", "hair"], sides=8)
        for side in (-1, 1):
            braid(mesh, joint(side, 0.061, 0.150, 1.595), joint(side, 0.072, 0.173, 1.441),
                  0.047, "auburn")
    elif child:
        braid(mesh, (0.01, -0.087, 1.940), (0.026, -0.213, 1.788), 0.054, "auburn")
    else:
        braid(mesh, (-0.099, 0.021, 1.852), (-0.163, 0.162, 1.478), 0.059, "auburn")
        braid(mesh, (0.099, 0.021, 1.852), (0.183, -0.150, 1.485), 0.059, "auburn")


def limbs(mesh, variant, lineage):
    broad = variant in ("broad", "cropped")
    child = variant in ("child", "boy")
    shoulder = 0.124 if broad else (0.092 if child else 0.102)
    girth = 1.0 if broad else (0.78 if child else 0.92)
    limb_girth = girth * (0.90 if lineage == "stalker" else 1.0)
    if lineage == "stalker":
        shoulder *= 0.90
    for side, label in [(1, "L"), (-1, "R")]:
        arm, forearm, hand = (f"{part}.{label}" for part in ("UpperArm", "LowerArm", "Hand"))
        mesh.loft([
            (joint(side, 0.176, -0.002, 1.482), shoulder * 0.74, shoulder * 0.86, {"Chest": 0.80, arm: 0.20}),
            (joint(side, 0.224, -0.002, 1.382), shoulder, shoulder * 0.98, {"Chest": 0.28, arm: 0.72}),
            (joint(side, 0.282, 0.000, 1.298), 0.094 * limb_girth, 0.092 * limb_girth, arm, _limb_shape(front_bulge=0.10, back_bulge=0.07)),
            (joint(side, 0.341, 0.000, 1.211), 0.075 * limb_girth, 0.075 * limb_girth, {arm: 0.85, forearm: 0.15}),
            (joint(side, 0.372, 0.002, 1.166), 0.072 * limb_girth, 0.072 * limb_girth, {arm: 0.50, forearm: 0.50}),
            (joint(side, 0.388, 0.006, 1.112), 0.086 * limb_girth, 0.082 * limb_girth, {arm: 0.15, forearm: 0.85}),
            (joint(side, 0.422, 0.014, 0.994), 0.073 * girth, 0.068 * girth, forearm),
            (joint(side, 0.446, 0.021, 0.911), 0.058 * girth, 0.053 * girth, {forearm: 0.84, hand: 0.16}),
            (joint(side, 0.458, 0.024, 0.869), 0.052 * girth, 0.047 * girth, {forearm: 0.44, hand: 0.56}),
        ], ["skin", "skin", "skin", "skin", "skin", "skin", "leather", "trim"], sides=7)

        mesh.box_prism(joint(side, 0.469, 0.029, 0.807), (0.044 * girth, 0.050 * girth, 0.054 * girth),
                       "skin", hand, rot_euler=(0.05, 0.0, 0.0), taper_top=(0.82, 0.84))
        mesh.box_prism(joint(side, 0.435, 0.071 * girth, 0.821), (0.018 * girth, 0.022 * girth, 0.032 * girth),
                       "skin_shade", hand, rot_euler=(-0.55, side * 0.35, 0.0), taper_top=(0.75, 0.75))

        if lineage == "ash_walker":
            mesh.bar(joint(side, 0.391, 0.076 * girth, 1.100),
                     joint(side, 0.419, 0.078 * girth, 1.002), 0.018, "ember", forearm)

        thigh, calf, foot = (f"{part}.{label}" for part in ("UpperLeg", "LowerLeg", "Foot"))
        mesh.loft([
            (joint(side, 0.126, 0.000, 0.955), 0.120 * (0.92 if lineage == "stalker" else 1.0), 0.120, {"Hips": 0.60, thigh: 0.40}),
            (joint(side, 0.132, 0.002, 0.795), 0.114 * limb_girth, 0.114 * limb_girth, thigh, _limb_shape(front_bulge=0.12)),
            (joint(side, 0.141, 0.010, 0.575), 0.082 * limb_girth, 0.082 * limb_girth, {thigh: 0.85, calf: 0.15}),
            (joint(side, 0.144, 0.015, 0.520), 0.078 * limb_girth, 0.078 * limb_girth, {thigh: 0.50, calf: 0.50}, _limb_shape(front_bulge=0.10)),
            (joint(side, 0.146, 0.009, 0.465), 0.086 * limb_girth, 0.082 * limb_girth, {thigh: 0.15, calf: 0.85}),
            (joint(side, 0.148, -0.002, 0.385), 0.094 * limb_girth, 0.090 * limb_girth, calf, _limb_shape(back_bulge=0.16)),
            (joint(side, 0.148, -0.011, 0.250), 0.072 * limb_girth, 0.068 * limb_girth, calf),
            (joint(side, 0.148, -0.015, 0.140), 0.066 * girth, 0.062 * girth, {calf: 0.50, foot: 0.50}),
        ], ["hide", "skin", "skin", "skin", "skin", "fur", "leather"], sides=7)

        c8 = math.cos(math.pi / 8.0)
        mesh.loft([
            (joint(side, 0.148, -0.048, 0.046 * c8), 0.072 * girth, 0.046, foot),
            (joint(side, 0.148, 0.025, 0.054 * c8), 0.078 * girth, 0.054, foot),
            (joint(side, 0.148, 0.115, 0.046 * c8), 0.084 * girth, 0.046, foot),
            (joint(side, 0.148, 0.185, 0.030 * c8), 0.060 * girth, 0.030, foot),
        ], ["hide", "hide", "leather"], sides=8, axis=(0, 1, 0))
        mesh.loft([
            (joint(side, 0.148, 0.000, 0.075), 0.070 * girth, 0.078, foot),
            (joint(side, 0.148, -0.014, 0.152), 0.070 * girth, 0.074, foot),
        ], ["fur"], sides=7)


def spear(mesh):
    mesh.bar((0, 0, -0.78), (0, 0, 0.99), 0.034, "wood")
    mesh.bar((0, 0, -0.13), (0, 0, 0.14), 0.042, "leather")
    mesh.bar((0, 0, 0.841), (0, 0, 0.987), 0.051, "straw")
    mesh.plate([(0, 0, 0.880), (0.105, 0, 1.024), (0.013, 0, 1.249),
                (-0.097, 0, 1.037)], 0.024, "flint", "edge")


def buckler(mesh):
    # The grip is at the origin. The hide and boss face Blender +Y.
    points = [(math.cos(i * math.tau / 9) * 0.282, 0.107,
               math.sin(i * math.tau / 9) * 0.324) for i in range(9)]
    mesh.plate(points, 0.039, "hide", "leather")
    mesh.plate([(x * 0.87, 0.148, z * 0.87) for x, _, z in points], 0.016, "trim", "straw")
    mesh.plate([(x * 0.66, 0.168, z * 0.66) for x, _, z in points], 0.018, "leather", "hide")
    mesh.plate([(x * 0.32, 0.187, z * 0.32) for x, _, z in points], 0.039, "bone", "flint")
    mesh.bar((-0.115, 0.024, 0), (0.116, 0.026, 0), 0.040, "wood")
    for side in (-1, 1):
        mesh.bar((side * 0.168, 0.163, -0.135), (side * 0.157, 0.177, 0.127), 0.018, "bone")


def sickle(mesh):
    mesh.tube([
        ((-0.025, 0, -0.149), 0.032, 0.037, "Chest"),
        ((0, 0, 0), 0.042, 0.041, "Chest"),
        ((0.042, 0, 0.211), 0.050, 0.041, "Chest"),
        ((0.135, 0, 0.368), 0.055, 0.032, "Chest"),
    ], ["wood", "leather", "wood"], sides=7)
    mesh.plate([(0.042, 0, 0.166), (0.127, 0, 0.226), (0.196, 0, 0.347),
                (0.182, 0, 0.474), (0.035, 0, 0.530), (-0.090, 0, 0.498),
                (-0.178, 0, 0.377), (-0.071, 0, 0.411), (0.041, 0, 0.404),
                (0.089, 0, 0.348), (0.037, 0, 0.270)], 0.025, "flint", "edge")
    mesh.bar((0.029, 0, 0.156), (0.062, 0, 0.240), 0.054, "straw")


def basket(mesh):
    rings = [
        (0.014, -0.365, 0.135, 0.085),
        (0.000, -0.292, 0.222, 0.126),
        (-0.010, -0.157, 0.263, 0.153),
        (-0.016, -0.017, 0.250, 0.150),
        (-0.020, 0.126, 0.211, 0.130),
    ]
    # Follow the outer flare up and return down the inside to leave the mouth open.
    profiles = [((0, y, z), w, d, "Chest") for y, z, w, d in rings]
    y, z, w, d = rings[-1]
    profiles += [((0, y, z + 0.036), w + 0.010, d + 0.009, "Chest"),
                 ((0, y, z + 0.049), w - 0.028, d - 0.025, "Chest"),
                 ((0, y, z - 0.046), w - 0.040, d - 0.030, "Chest"),
                 ((0, 0, -0.312), 0.112, 0.066, "Chest")]
    mesh.tube(profiles, ["reed", "straw", "reed", "straw", "straw", "trim", "reed", "hide"],
              sides=12, axis=(0, 0, 1))
    for index in range(12):
        angle = (index + 0.5) * math.tau / 12
        weave = [((math.cos(angle) * w, y + math.sin(angle) * d, z),
                  0.018, 0.016, "Chest") for y, z, w, d in rings]
        mesh.tube(weave, ["straw", "reed", "straw", "reed"], sides=5)
    for side in (-1, 1):
        mesh.bar((side * 0.178, -0.072, 0.086), (side * 0.145, -0.107, 0.310), 0.025, "leather")
    mesh.bar((-0.145, -0.107, 0.310), (0.145, -0.107, 0.310), 0.025, "leather")


def guard_bib(mesh):
    mesh.plate([(-0.16, 0.152, -0.163), (0.09, 0.159, -0.183), (0.207, 0.145, 0.055),
                (0.136, 0.107, 0.220), (-0.112, 0.111, 0.211), (-0.205, 0.132, 0.060)],
               0.035, "leather", "fur")
    for i in range(3):
        z = 0.113 - i * 0.072
        y = 0.168 + i * 0.016
        mesh.plate([(-0.139, y, z - 0.074), (0.131, y, z - 0.069),
                    (0.143, y, z), (-0.132, y, z + 0.014)], 0.024, "bone", "leather")
    mesh.bar((-0.158, 0.161, -0.149), (-0.160, 0.165, 0.104), 0.039, "trim")


def workwear(mesh):
    # A light diagonal chest wrap. The broad ends leave the sleeves and forearms clear.
    mesh.plate([(-0.203, 0.088, -0.101), (-0.117, 0.133, -0.180),
                (0.180, 0.098, 0.157), (0.119, 0.066, 0.250), (0.059, 0.104, 0.187),
                (-0.011, 0.174, 0.072), (-0.092, 0.182, -0.020)],
               0.029, "trim", "leather")
    mesh.bar((0.129, 0.093, 0.196), (0.109, -0.121, 0.242), 0.043, "leather")
    mesh.bar((-0.050, 0.177, -0.006), (-0.004, 0.182, 0.048), 0.047, "bone")


def cave_club(mesh):
    mesh.tube([
        ((0, 0, -0.24), 0.041, 0.036, "Chest"), ((0, 0, 0.11), 0.048, 0.046, "Chest"),
        ((0.039, 0, 0.48), 0.071, 0.061, "Chest"), ((0.061, 0, 0.74), 0.121, 0.100, "Chest"),
        ((0.020, 0, 0.89), 0.074, 0.076, "Chest"),
    ], ["leather", "wood", "wood", "wood"], sides=7)
    for i in range(3):
        x = 0.09 + 0.025 * i
        z = 0.63 + 0.078 * i
        mesh.bar((x, 0.038, z), (x + 0.102, 0.048, z + 0.026), 0.026, "bone")


def cave_pelt(mesh):
    mesh.plate([(-0.192, 0.15, -0.146), (0.058, 0.16, -0.215), (0.200, 0.12, 0.12),
                (0.128, 0.08, 0.247), (-0.210, 0.10, 0.157)], 0.043, "fur", "leather")
    mesh.bar((-0.167, 0.178, 0.132), (0.102, 0.191, -0.094), 0.039, "trim")
    for i in range(4):
        x = -0.128 + 0.068 * i
        mesh.bar((x, 0.210, 0.083 - 0.031 * i), (x + 0.020, 0.221, 0.018 - 0.031 * i), 0.021, "bone")


def export(path, skinned):
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", export_skins=skinned,
        export_animations=skinned, export_animation_mode="NLA_TRACKS",
        export_frame_range=False, export_apply=False,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    )


def build_bodies(models, lineage):
    for variant in BODY_VARIANTS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        armature = make_armature()
        mesh = PilotMesh(lineage)
        body(mesh, variant, lineage)
        head(mesh, variant, lineage)
        limbs(mesh, variant, lineage)
        mesh.build(armature, bake_ao=True)
        bpy.context.scene.render.fps = 30
        bpy.context.scene.frame_end = 61
        armature.animation_data_create()
        hunch = math.radians(-16.0) if lineage == "caveman" else 0.0
        animate(armature, "Idle", 60, hunch=hunch)
        animate(armature, "Walk", 28, walking=True, hunch=hunch)
        animate(armature, "GuardIdle", 48, guard=True, hunch=hunch)
        animate(armature, "GuardWalk", 28, walking=True, guard=True, hunch=hunch)
        animate_action_clips(armature, hunch=hunch)
        bpy.context.scene.frame_set(1)
        export(models / "characters" / "lineages" / lineage / f"{lineage}_{variant}.glb", True)


GEAR = {
    "spearman": (("spear", spear), ("hide_buckler", buckler), ("bone_guard", guard_bib)),
    "forager": (("flint_sickle", sickle), ("reed_basket", basket), ("workwear", workwear)),
    "caveman": (("bone_club", cave_club), ("trophy_pelt", cave_pelt)),
}


def build_gear(models, kits):
    for kit in kits:
        for name, build in GEAR[kit]:
            bpy.ops.wm.read_factory_settings(use_empty=True)
            mesh = PilotMesh()
            build(mesh)
            mesh.build_mesh(name, bake_ao=True)
            export(models / "gear" / kit / f"{name}.glb", False)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", required=True, type=Path, help="Root of the assets/models tree.")
    parser.add_argument("--lineage", choices=LINEAGES, action="append", help="Lineage to build; repeat for multiple lineages. Defaults to Crag-Born and shared gear.")
    parser.add_argument("--kit", choices=GEAR, action="append", help="Export a gear kit; repeat to select multiple kits.")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    models = args.out_dir.resolve()
    for lineage in args.lineage or (() if args.kit else ("crag_born",)):
        build_bodies(models, lineage)
    build_gear(models, args.kit or (() if args.lineage else ("spearman", "forager")))
