"""Generate the Prehistoric V2 outfit bodies (docs/design/OUTFIT_BODIES_V2.md).

Phase A covers the six Cave-Kin bodies in assets/models/cave/deep_dwellers/ and their two
weapons in assets/models/gear/deep_dwellers/. Each body is the
Crag-Born V2 base (body, Cave-Kin head and limbs from generate_crag_born.py) with the kit's
dressing, a baked AO pass in COLOR_0 and exactly one FactionTrim material. Bodies are exported
skinned with no clips: the game takes clips from the fallback lineage body at runtime.

The shipped skeletons are kept joint for joint. Adults use the V2 tribesman rig under a scaled
armature node (man 1.06, woman 0.9964). Children use the same rig squashed to 0.91 in height
(the neck keeps its full rise) under a 0.7632 armature node, because outfit bodies skip the runtime child scale.

  blender.exe --background --factory-startup --python tools/assets/generate_outfit_bodies_v2.py -- \
      --out <dir> [slug ...]

Slugs are <kit>_<age> for a body, for example deeproot_man, or deep_shiv and gloom_club for the
weapons (unskinned, grip at the origin). With none given, all eight are built.
"""

import argparse
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
import generate_crag_born as crag  # noqa: E402
from generate_crag_born import PilotMesh, body, head, limbs  # noqa: E402
from generate_tribesman_rig import joint, make_armature, material  # noqa: E402

# Age -> (Crag-Born variant, armature node scale, vertical squash of joints and mesh).
AGES = {
    "man": ("broad", 1.06, 1.0),
    "woman": ("braided", 0.9964, 1.0),
    "child": ("child", 0.7632, 0.91),
}
# The child head is enlarged about the Head joint so the prebuilt child keeps its shipped height.
CHILD_HEAD_XY = 1.12
CHILD_HEAD_Z = CHILD_HEAD_XY / AGES["child"][2]
HEAD_JOINT = (0.0, 0.02, 1.57)
# The shipped child squashes every joint except the neck, which keeps a 0.1202 m rise.
CHILD_NECK_RISE = 0.1202
HEAD_LENGTH = 0.29

# Shipped linear colours, read from the pre-V2 GLBs, so the portraits still match.
KITS = {
    "deeproot": {
        "recolor": {
            "skin": ("Mat_DeeprootSkin", (0.68, 0.52, 0.38)),
            "skin_shade": ("Mat_DeeprootSkinShade", (0.55, 0.41, 0.30)),
            "hair": ("Mat_DeeprootHair", (0.13, 0.08, 0.045)),
            "auburn": ("Mat_DeeprootHairShade", (0.195, 0.12, 0.068)),
            "hide": ("Mat_BaseHide", (0.156, 0.074, 0.041)),
            "leather": ("Mat_BootLeather", (0.10, 0.05, 0.031)),
            "trim": ("FactionTrim", (0.82, 0.69, 0.51)),
        },
        "extra": {
            "antler": ("Mat_AntlerHorn", (0.768, 0.597, 0.356)),
            "mask": ("Mat_MaskBone", (0.82, 0.75, 0.60)),
            "paint": ("Mat_OchreSkinPaint", (0.72, 0.38, 0.16)),
        },
    },
    "gloomcap": {
        "recolor": {
            "skin": ("Mat_GloomcapSkin", (0.62, 0.55, 0.47)),
            "skin_shade": ("Mat_GloomcapSkinShade", (0.50, 0.44, 0.37)),
            "hair": ("Mat_GloomcapHair", (0.09, 0.06, 0.04)),
            "auburn": ("Mat_GloomcapHairShade", (0.135, 0.09, 0.06)),
            "hide": ("Mat_BaseHide", (0.156, 0.074, 0.041)),
            "leather": ("Mat_BootLeather", (0.10, 0.05, 0.031)),
            "fur_dark": ("Mat_FungusDye", (0.55, 0.60, 0.55)),
            "trim": ("FactionTrim", (0.82, 0.69, 0.51)),
        },
        "extra": {
            "batwing": ("Mat_BatWingHide", (0.16, 0.12, 0.10)),
            "mask": ("Mat_MaskBone", (0.82, 0.75, 0.60)),
            "paint": ("Mat_OchreSkinPaint", (0.72, 0.38, 0.16)),
        },
    },
}


def kit_mesh(kit):
    """A PilotMesh whose shared materials take the kit's colours.

    Materials are recoloured and renamed in place, never recreated, so the trim stays named
    exactly FactionTrim (a second material of that name would become FactionTrim.001).
    """
    mesh = PilotMesh()
    for key, (name, color) in KITS[kit]["recolor"].items():
        mat = mesh.materials[key]
        mat.name = name
        mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*color, 1.0)
    for key, (name, color) in KITS[kit]["extra"].items():
        mesh.materials[key] = material(name, color, 0.95)
    return mesh


def chest_front(variant):
    return {"broad": 0.188, "braided": 0.178, "child": 0.165}[variant]


def mantle(mesh, variant, surfaces):
    """A shoulder cowl around the neck, weighted to the chest."""
    s = 0.92 if variant == "child" else (1.08 if variant == "broad" else 1.0)
    mesh.loft([
        ((0, 0.000, 1.538), 0.128 * s, 0.112, {"Chest": 0.55, "Neck": 0.45}),
        ((0, -0.006, 1.478), 0.240 * s, 0.172, "Chest"),
        ((0, -0.008, 1.402), 0.272 * s, 0.184, "Chest"),
    ], surfaces, sides=8)


def ochre_arm_bands(mesh, variant):
    girth = 1.0 if variant == "broad" else (0.78 if variant == "child" else 0.92)
    for side, label in ((1, "L"), (-1, "R")):
        mesh.loft([
            (joint(side, 0.326, 0.000, 1.300), 0.090 * girth, 0.090 * girth, f"UpperArm.{label}"),
            (joint(side, 0.341, 0.000, 1.270), 0.087 * girth, 0.087 * girth, f"UpperArm.{label}"),
        ], ["paint"], sides=5)


def deeproot_dressing(mesh, variant):
    child = variant == "child"
    crown = 1.914 if child else 1.866
    # Short antler beams with one forward tine each, set at the crown like the portraits.
    # The child's are shorter because its enlarged head would otherwise lift them above the
    # shipped child height.
    rise = 0.72 if child else 1.0
    for side in (-1, 1):
        mesh.tube([
            (joint(side, 0.074, -0.012, crown - 0.040), 0.021, 0.021, "Head"),
            (joint(side, 0.118, -0.030, crown + 0.062 * rise), 0.014, 0.014, "Head"),
            (joint(side, 0.148, -0.022, crown + 0.154 * rise), 0.004, 0.004, "Head"),
        ], ["antler", "antler"], sides=4)
        mesh.tube([
            (joint(side, 0.112, -0.026, crown + 0.042 * rise), 0.011, 0.011, "Head"),
            (joint(side, 0.134, 0.040, crown + 0.104 * rise), 0.003, 0.003, "Head"),
        ], ["antler"], sides=4)
    # Bone brow band and nasal bar: the Deeproot mask.
    mesh.tube([
        ((-0.114, 0.104, 1.790), 0.016, 0.014, "Head"),
        ((0.000, 0.166, 1.800), 0.018, 0.016, "Head"),
        ((0.114, 0.104, 1.790), 0.016, 0.014, "Head"),
    ], ["mask", "mask"], sides=4)
    mesh.bar((0.0, 0.170, 1.800), (0.0, 0.186, 1.722), 0.011, "mask", "Head", sides=4)
    # Ochre cheek stripes and upper-arm bands.
    for side in (-1, 1):
        mesh.bar(joint(side, 0.092, 0.122, 1.702), joint(side, 0.118, 0.092, 1.660), 0.008,
                 "paint", "Head", sides=3)
    ochre_arm_bands(mesh, variant)
    # Fur and hide cowl, with three bone plaques hanging below it.
    mantle(mesh, variant, ["fur", "hide"])
    front = chest_front(variant)
    for i, x in enumerate((-0.062, 0.0, 0.062)):
        drop = 0.018 if i == 1 else 0.0
        mesh.box_prism((x, front, 1.352 - drop), (0.020, 0.007, 0.032), "mask", "Chest",
                       taper_top=(1.25, 1.0))


def gloomcap_dressing(mesh, variant):
    # Fungus-dyed collar over a bat-wing hide cowl, and a short scalloped back cape with
    # bone wing spars. The kilt band (fur_dark) carries the same dye.
    mantle(mesh, variant, ["fur_dark", "batwing"])
    w = 0.92 if variant == "child" else (1.08 if variant == "broad" else 1.0)
    y = -0.192
    outline = [
        (0.250 * w, y, 1.470), (0.268 * w, y, 1.300), (0.190 * w, y, 1.215),
        (0.122 * w, y, 1.262), (0.0, y, 1.170), (-0.122 * w, y, 1.262),
        (-0.190 * w, y, 1.215), (-0.268 * w, y, 1.300), (-0.250 * w, y, 1.470),
    ]
    mesh.plate(list(reversed(outline)), 0.010, "batwing", "batwing", "Chest")
    for x0, x1, z1 in ((0.060, 0.180, 1.228), (0.020, 0.0, 1.186), (-0.060, -0.180, 1.228)):
        mesh.bar((x0 * w, y - 0.014, 1.462), (x1 * w, y - 0.014, z1 + 0.012), 0.010, "mask",
                 "Chest", sides=4)
    # Bone jaw mask over the mouth, below the nose.
    mesh.plate([(-0.086, 0.186, 1.586), (0.086, 0.186, 1.586), (0.102, 0.186, 1.628),
                (0.062, 0.186, 1.652), (-0.062, 0.186, 1.652), (-0.102, 0.186, 1.628)],
               0.009, "mask", "mask", "Head")
    # A single ochre mark on the brow.
    mesh.bar((0.0, 0.150, 1.812), (0.0, 0.156, 1.770), 0.009, "paint", "Head", sides=4)
    if variant != "broad":
        # Fungus-dye sash; the man wears the shared leather baldric there instead.
        mesh.loft([
            ((-0.168, 0.06, 1.08), 0.026, 0.014, {"Spine": 0.6, "Hips": 0.4}),
            ((-0.03, 0.160, 1.23), 0.030, 0.014, {"Spine": 0.35, "Chest": 0.65}),
            ((0.10, 0.150, 1.38), 0.030, 0.014, "Chest"),
            ((0.13, 0.010, 1.47), 0.030, 0.016, "Chest"),
            ((0.07, -0.155, 1.37), 0.028, 0.014, "Chest"),
            ((-0.13, -0.150, 1.13), 0.026, 0.014, "Spine"),
        ], ["fur_dark"] * 5, sides=6)


DRESSING = {"deeproot": deeproot_dressing, "gloomcap": gloomcap_dressing}


# ---------------------------------------------------------------------------------------------
# Phase B: the eight curated kits in characters/regional/curated/.
#
# Each kit wears a V2 lineage head where one matches its people (or the bare V2 head with the
# kit's own hair), a sleeveless tunic and kilt band in the shipped colours, and its signature
# pieces. The trim stays one small FactionTrim (waist band and wrist cuffs). Each body keeps the
# shipped armature node scale, so heights, hands and grips stay where they were.

NEUTRAL_TRIM = (0.82, 0.69, 0.51)
CURATED_SCALES = {
    "cinder_veil": (1.0605, 1.03425, 0.756),
    "deep_delve": (1.03, 0.98, 0.73),
    "ember_brand": (1.01, 0.975, 0.71),
    "foam_line": (0.76, 0.7296, 0.5396),
    "frost_mane": (1.1024, 1.0494, 0.7632),
    "magma_scar": (1.377, 1.3365, 0.972),
    "thorn_weave": (1.122, 1.067, 0.792),
    "tidecaller": (0.96, 0.936, 0.6816),
}
# The shipped bodies' tops (exported metres, with the node scale), man, woman and child.
# Where a V2 head's hair or crest misses one by more than TOP_SLACK, fit_top() brings the
# part above the skull to within it, so each silhouette keeps its height.
CURATED_TOPS = {
    "cinder_veil": (2.1053, 2.0232, 1.4800),
    "deep_delve": (1.9879, 1.8902, 1.3799),
    "ember_brand": (1.9493, 1.8812, 1.3495),
    "foam_line": (1.5061, 1.4252, 1.0399),
    "frost_mane": (2.1244, 2.0223, 1.4481),
    "magma_scar": (2.7833, 2.6859, 1.9320),
    "thorn_weave": (2.2917, 2.1057, 1.5525),
    "tidecaller": (1.8997, 1.8788, 1.3086),
}
TOP_SLACK = 0.012
HEAD_WIDTH = {"broad": 0.144, "braided": 0.128, "child": 0.152}


def crown_of(variant):
    return 1.914 if variant == "child" else 1.866


def girth_of(variant):
    return 0.92 if variant == "child" else (1.08 if variant == "broad" else 1.0)


def shade(color, amount=0.79):
    return tuple(round(c * amount, 4) for c in color)


def skin_pair(prefix, color):
    return {"skin": (f"Mat_{prefix}Skin", color, 0.92),
            "skin_shade": (f"Mat_{prefix}SkinShade", shade(color), 0.93)}


def bare_head(mesh, variant):
    """The V2 head with only its skull cap of hair, for kits that bring their own hair."""
    saved = crag.goliath_hair
    crag.goliath_hair = lambda *args, **kwargs: None
    try:
        head(mesh, variant, "goliath")
    finally:
        crag.goliath_hair = saved


def dress_torso(mesh, band):
    """Give the base torso the kit's kilt band and a sleeveless tunic, and quiet the tabard.

    The torso rings are kept on the mesh so baldrics and paint can sit on its surface. The base
    body's own baldric is left out: baldric() replaces it on every age.
    """
    base_loft = mesh.loft

    def loft(profiles, surfaces, *args, **kwargs):
        surfaces = list(surfaces)
        if len(surfaces) == 8 and surfaces[2:4] == ["leather", "trim"]:
            mesh.torso_rings = (profiles, kwargs.get("sides", 8))
            surfaces = [band, "hide", "leather", "trim", "tunic", "tunic", "skin", "skin"]
        elif surfaces and all(s == "trim" for s in surfaces):
            surfaces = ["leather"] * len(surfaces)
        elif surfaces == ["leather"] * 5:
            return None
        return base_loft(profiles, surfaces, *args, **kwargs)

    mesh.loft = loft


def _ring_y(profile, sides, x, back):
    """Where the torso ring's polygon crosses x, at the front (or back)."""
    (cx, cy, _), width, depth = profile[0], profile[1], profile[2]
    shape_fn = profile[4] if len(profile) > 4 else None
    points = []
    for side in range(sides):
        angle = (side + 0.5) * math.tau / sides
        lx, ly = width * math.cos(angle), depth * math.sin(angle)
        if shape_fn is not None:
            mod = shape_fn(angle)
            lx, ly = lx * mod[0] + mod[2], ly * mod[1] + mod[3]
        points.append((cx + lx, cy + ly))
    hits = []
    for k in range(sides):
        (x0, y0), (x1, y1) = points[k], points[(k + 1) % sides]
        if x0 != x1 and (x0 - x) * (x1 - x) <= 0.0:
            hits.append(y0 + (y1 - y0) * (x - x0) / (x1 - x0))
    if not hits:
        return cy
    return min(hits) if back else max(hits)


def torso_surface(mesh, x, z, back=False):
    """The torso's y at (x, z): its front, or its back. Also the nearest ring's bone weights."""
    profiles, sides = mesh.torso_rings
    zs = [row[0][2] for row in profiles]
    i = 0
    while i < len(zs) - 2 and z > zs[i + 1]:
        i += 1
    t = min(1.0, max(0.0, (z - zs[i]) / (zs[i + 1] - zs[i])))
    y = (1.0 - t) * _ring_y(profiles[i], sides, x, back) + t * _ring_y(profiles[i + 1], sides, x, back)
    return y, profiles[i if t < 0.5 else i + 1][3]


# The baldric runs from the left hip up over the right shoulder, as on the shipped kits. Front
# and back are (x, z) on the man's torso, scaled across by chest width for the others; the
# shoulder point mirrors the base body's own.
BALDRIC_FRONT = ((0.188, 1.060), (0.120, 1.130), (0.040, 1.212), (-0.040, 1.296), (-0.132, 1.398))
BALDRIC_BACK = ((-0.090, 1.400), (0.030, 1.270), (0.130, 1.150), (0.186, 1.070))
STRAP_WIDTH, STRAP_DEPTH = 0.032, 0.0135


def _across(mesh):
    profiles, _ = mesh.torso_rings
    return profiles[6][1] / 0.320


def baldric(mesh, variant, surface="leather"):
    s = _across(mesh)
    lift = 0.707 * STRAP_DEPTH + 0.004
    rows = []
    for x, z in BALDRIC_FRONT:
        y, weights = torso_surface(mesh, x * s, z)
        rows.append(((x * s, y + lift, z), STRAP_WIDTH, STRAP_DEPTH, weights))
    shoulder = (-0.14, 0.01, 1.50) if variant == "broad" else (-0.13, 0.010, 1.47)
    rows.append((shoulder, STRAP_WIDTH, STRAP_DEPTH * 1.15, "Chest"))
    for x, z in BALDRIC_BACK:
        y, weights = torso_surface(mesh, x * s, z, back=True)
        rows.append(((x * s, y - lift, z), STRAP_WIDTH, STRAP_DEPTH, weights))
    mesh.loft(rows, [surface] * (len(rows) - 1), sides=4)


def baldric_beads(mesh, surfaces, count, size, disc=False):
    """Beads strung along the front of the baldric, cycling through the given surfaces.

    Small beads are blocks narrower than the strap. Large ones (disc=True) are round discs
    wider than it, so they read as the shipped kits' pebbles at game distance.
    """
    s = _across(mesh)
    (x0, z0), (x1, z1) = BALDRIC_FRONT[1], BALDRIC_FRONT[-1]
    x0, x1 = x0 * 0.92, x1 * 0.92
    tilt = -math.atan2(z1 - z0, (x1 - x0) * s)
    for i in range(count):
        t = (i + 0.5) / count
        x, z = (x0 + (x1 - x0) * t) * s, z0 + (z1 - z0) * t
        y, weights = torso_surface(mesh, x, z)
        y += 1.414 * STRAP_DEPTH + 0.004
        if disc:
            mesh.bar((x, y - 0.006, z), (x, y + 0.013, z), size, surfaces[i % len(surfaces)],
                     weights, sides=6)
            continue
        y += size * 0.5
        mesh.box_prism((x, y, z), (size, size * 0.62, size), surfaces[i % len(surfaces)], weights,
                       rot_euler=(0.0, tilt, 0.0), taper_top=(0.8, 0.8))


def chest_stripes(mesh, variant, surface):
    """Three painted brands across the chest, laid on its surface under the baldric."""
    s = _across(mesh)
    for z in (1.300, 1.342, 1.384):
        rows = []
        for x in (-0.128, -0.064, 0.0, 0.064, 0.128):
            y, weights = torso_surface(mesh, x * s, z)
            rows.append(((x * s, y + 0.003, z), 0.0105, 0.0085, "Chest"))
        mesh.tube(rows, [surface] * 4, sides=3)


def head_band(mesh, variant, surface, z=1.806):
    width = HEAD_WIDTH[variant]
    mesh.loft([
        ((0, 0.016, z - 0.012), width * 1.02, 0.134, "Head"),
        ((0, 0.017, z + 0.012), width * 1.03, 0.137, "Head"),
    ], [surface], sides=10)


def cropped_hair(mesh, variant, top="hair", crest="auburn"):
    """A close crop over the V2 skull cap, with a flat lighter top."""
    width, crown = HEAD_WIDTH[variant], crown_of(variant)
    mesh.tube([
        ((0, 0.019, crown - 0.054), width * 1.00, 0.132, "Head"),
        ((0, 0.005, crown + 0.010), width * 0.86, 0.113, "Head"),
        ((0, -0.006, crown + 0.040), width * 0.55, 0.076, "Head"),
    ], [top, crest], sides=8)


def cinder_veil_dressing(mesh, variant):
    # The ember veil: a cloth wrap over the mouth and the tip of the nose, knotted behind.
    width = HEAD_WIDTH[variant]
    jaw = (0.111 if variant == "broad" else 0.085) * 0.90
    mesh.loft([
        ((0, 0.048, 1.668), width * 0.56 + jaw * 0.40 + 0.016, 0.138, "Head"),
        ((0, 0.052, 1.608), jaw * 0.96 + 0.018, 0.124, "Head"),
        ((0, 0.040, 1.548), jaw * 0.84 + 0.022, 0.104, "Head"),
    ], ["ember", "ember"], sides=8)
    mesh.box_prism((0.0, -0.096, 1.612), (0.020, 0.016, 0.020), "ember", "Head")
    baldric(mesh, variant, "band")
    baldric_beads(mesh, ["beads"], 6, 0.0105)


def deep_delve_dressing(mesh, variant):
    cropped_hair(mesh, variant)
    head_band(mesh, variant, "band")
    width = HEAD_WIDTH[variant]
    for side in (-1, 1):
        # Sandstone ear spools in the lobes.
        mesh.bar(joint(side, width * 0.94 + 0.004, 0.022, 1.664),
                 joint(side, width * 0.94 + 0.030, 0.022, 1.664), 0.019, "beads", "Head", sides=6)
    if variant == "braided":
        mesh.tube([
            ((0, -0.098, 1.812), 0.050, 0.048, "Head"),
            ((0, -0.146, 1.798), 0.066, 0.060, "Head"),
            ((0, -0.186, 1.786), 0.030, 0.030, "Head"),
        ], ["hair", "auburn"], sides=7)
    baldric(mesh, variant)
    baldric_beads(mesh, ["beads"], 6, 0.024, disc=True)


def ember_brand_dressing(mesh, variant):
    cropped_hair(mesh, variant)
    width, crown = HEAD_WIDTH[variant], crown_of(variant)
    if variant == "child":
        # Two knots high on the head.
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.070, -0.010, crown - 0.010), 0.040, 0.040, "Head"),
                (joint(side, 0.084, -0.018, crown + 0.030), 0.044, 0.042, "Head"),
                (joint(side, 0.090, -0.022, crown + 0.058), 0.018, 0.018, "Head"),
            ], ["hair", "auburn"], sides=6)
    else:
        # A short tail tied with a clay band at the nape.
        mesh.tube([
            ((0, -0.104, 1.792), 0.046, 0.042, "Head"),
            ((0, -0.160, 1.716), 0.040, 0.036, "Head"),
            ((0, -0.170, 1.640), 0.012, 0.012, "Head"),
        ], ["hair", "auburn"], sides=6)
        mesh.loft([((0, -0.118, 1.778), 0.050, 0.046, "Head"),
                   ((0, -0.128, 1.758), 0.050, 0.046, "Head")], ["band"], sides=6)
    chest_stripes(mesh, variant, "ember")
    baldric(mesh, variant)
    baldric_beads(mesh, ["beads"], 5, 0.009)


def foam_line_dressing(mesh, variant):
    # A bone pin through the hair over the left ear.
    mesh.bar((0.112, -0.040, 1.790), (0.150, -0.070, 1.862), 0.010, "bone", "Head", sides=4)
    baldric(mesh, variant)
    baldric_beads(mesh, ["beads", "cream"], 7, 0.019, disc=True)


def frost_mane_dressing(mesh, variant):
    baldric(mesh, variant)
    baldric_beads(mesh, ["bone"], 7, 0.022, disc=True)


def magma_scar_dressing(mesh, variant):
    if variant == "braided":
        # The woman's two tall knots, and her bone ear studs.
        crag.goliath_hair(mesh, "twin_knots", "hair", crown_of(variant))
    # The scar: a raised ember weal across the left cheek.
    mesh.bar((0.060, 0.150, 1.716), (0.112, 0.108, 1.648), 0.0085, "ember", "Head", sides=4)
    chest_stripes(mesh, variant, "ember")
    baldric(mesh, variant)
    baldric_beads(mesh, ["beads"], 5, 0.009)


def thorn_weave_dressing(mesh, variant):
    # Thorn fringe hanging from the belt over the front flap.
    w = girth_of(variant)
    for i, x in enumerate((-0.072, -0.024, 0.024, 0.072)):
        drop = 0.022 * (i % 2)
        top = (x * w, 0.204, 0.986)
        tip = (x * w * 1.08, 0.230, 0.776 - drop)
        mesh.bar(top, tip, 0.0095, "thorn", "Hips", sides=3)
        mesh.bar(tip, (tip[0], tip[1] + 0.002, tip[2] - 0.034), 0.006, "bone", "Hips", sides=3)
    baldric(mesh, variant)
    baldric_beads(mesh, ["beads"], 5, 0.009)


def tidecaller_dressing(mesh, variant):
    baldric(mesh, variant)
    baldric_beads(mesh, ["beads", "beads", "gold", "beads", "beads", "beads"], 6, 0.021, disc=True)


FIBER = ("Mat_FiberBead", (0.638, 0.44, 0.227))
BASE_HIDE = ("Mat_BaseHide", (0.156, 0.074, 0.041))
BOOT = ("Mat_BootLeather", (0.10, 0.05, 0.031))
UMBER = ("Mat_UmberHide", (0.13, 0.06, 0.038))

# Kit -> head lineage (None for the bare V2 head), limbs lineage, kilt band and materials, all
# in the shipped linear colours.
CURATED = {
    "cinder_veil": {
        "head": "ash_walker", "limbs": "ash_walker", "band": "band",
        "materials": {
            **skin_pair("Cinder", (0.275, 0.258, 0.279)),
            "hair": ("Mat_CinderHair", (0.584, 0.539, 0.456)),
            "auburn": ("Mat_CinderHairShade", (0.254, 0.216, 0.188)),
            "obsidian": ("Mat_Obsidian", (0.078, 0.065, 0.088), 0.88),
            "ember": ("Mat_EmberVeil", (0.72, 0.20, 0.08)),
            "tunic": ("Mat_IndigoCloth", (0.093, 0.114, 0.100)),
            "band": UMBER, "beads": FIBER,
        },
        "dressing": cinder_veil_dressing,
    },
    "deep_delve": {
        "head": None, "band": "band",
        "materials": {
            **skin_pair("Delve", (0.254, 0.114, 0.060)),
            "hair": ("Mat_DelveHair", (0.033, 0.019, 0.014)),
            "auburn": ("Mat_DelveHairShade", (0.107, 0.054, 0.025)),
            "tunic": UMBER,
            "band": ("Mat_OchreHide", (0.503, 0.235, 0.084)),
            "beads": ("Mat_Sandstone", (0.72, 0.62, 0.48)),
        },
        "dressing": deep_delve_dressing,
    },
    "ember_brand": {
        "head": None, "band": "band",
        "materials": {
            **skin_pair("Brand", (0.366, 0.175, 0.102)),
            "hair": ("Mat_BrandHair", (0.027, 0.014, 0.010)),
            "auburn": ("Mat_BrandHairShade", (0.147, 0.068, 0.033)),
            "tunic": UMBER,
            "band": ("Mat_ClayHide", (0.418, 0.095, 0.060)),
            "ember": ("Mat_EmberPaint", (0.72, 0.20, 0.08)),
            "beads": FIBER,
        },
        "dressing": ember_brand_dressing,
    },
    "foam_line": {
        "head": "swift_kin", "band": "band",
        "materials": {
            **skin_pair("Foam", (0.485, 0.254, 0.138)),
            "hair": ("Mat_FoamHair", (0.068, 0.033, 0.018)),
            "auburn": ("Mat_FoamHairShade", (0.195, 0.107, 0.051)),
            "tunic": ("Mat_ReedCloth", (0.262, 0.198, 0.080)),
            "band": ("Mat_SandHide", (0.68, 0.413, 0.22)),
            "beads": ("Mat_ShellBead", (0.88, 0.85, 0.78)),
            "cream": ("Mat_CreamBead", (0.776, 0.597, 0.347)),
        },
        "dressing": foam_line_dressing,
    },
    "frost_mane": {
        "head": "caveman", "band": "hide",
        "materials": {
            **skin_pair("Frost", (0.254, 0.144, 0.098)),
            "hair": ("Mat_FrostHair", (0.068, 0.040, 0.025)),
            "auburn": ("Mat_FrostHairShade", (0.147, 0.082, 0.040)),
            "bone": ("Mat_Bonewhite", (0.82, 0.76, 0.62), 0.93),
            "tunic": ("Mat_FleeceHide", (0.381, 0.246, 0.138)),
        },
        "dressing": frost_mane_dressing,
    },
    "magma_scar": {
        "head": "goliath", "band": "band",
        "materials": {
            **skin_pair("Magma", (0.332, 0.144, 0.084)),
            "hair": ("Mat_MagmaHair", (0.025, 0.015, 0.011)),
            "auburn": ("Mat_MagmaHairShade", (0.090, 0.050, 0.030)),
            "tunic": UMBER,
            "band": ("Mat_OchreHide", (0.503, 0.235, 0.084)),
            "ember": ("Mat_EmberScar", (0.72, 0.20, 0.08)),
            "beads": FIBER,
        },
        "dressing": magma_scar_dressing,
    },
    "thorn_weave": {
        "head": "stalker", "band": "hide",
        "materials": {
            **skin_pair("Thorn", (0.254, 0.144, 0.084)),
            "hair": ("Mat_ThornHair", (0.018, 0.014, 0.012)),
            "auburn": ("Mat_ThornHairShade", (0.060, 0.045, 0.034)),
            "paint": ("Mat_ThornSkinPaint", (0.14, 0.23, 0.15), 0.93),
            "tunic": ("Mat_ForestCloth", (0.156, 0.175, 0.093)),
            "thorn": ("Mat_ThornSpike", (0.45, 0.38, 0.28), 0.9),
            "beads": FIBER,
        },
        "dressing": thorn_weave_dressing,
    },
    "tidecaller": {
        "head": "fen_tidal", "band": "band",
        "materials": {
            **skin_pair("Tide", (0.078, 0.195, 0.138)),
            "hair": ("Mat_TideHair", (0.013, 0.042, 0.025)),
            "auburn": ("Mat_TideHairShade", (0.030, 0.090, 0.055)),
            "fin": ("Mat_FinSkin", (0.18, 0.45, 0.33), 0.89),
            "gold": ("Mat_GoldEye", (0.77, 0.47, 0.085), 0.89),
            "tunic": ("Mat_ForestCloth", (0.156, 0.175, 0.093)),
            "band": ("Mat_IndigoHide", (0.093, 0.114, 0.100)),
            "beads": ("Mat_ShellBead", (0.88, 0.85, 0.78)),
        },
        "dressing": tidecaller_dressing,
    },
}


def curated_mesh(kit):
    spec = CURATED[kit]
    mesh = PilotMesh(spec["head"] if spec["head"] != "goliath" else None)
    trim = mesh.materials["trim"]
    trim.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*NEUTRAL_TRIM, 1.0)
    for key, value in {"hide": BASE_HIDE, "leather": BOOT, **spec["materials"]}.items():
        name, color = value[0], value[1]
        mesh.materials[key] = material(name, color, value[2] if len(value) > 2 else 0.95)
    return mesh


def build_curated(kit, age, armature):
    spec = CURATED[kit]
    variant = AGES[age][0]
    mesh = curated_mesh(kit)
    dress_torso(mesh, spec["band"])
    body(mesh, variant, None)
    del mesh.loft
    if spec["head"] is None or (kit == "magma_scar" and variant == "braided"):
        bare_head(mesh, variant)
    else:
        head(mesh, variant, spec["head"])
    limbs(mesh, variant, spec.get("limbs"))
    spec["dressing"](mesh, variant)
    return mesh


def squash_child_armature(armature, squash):
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    bones = armature.data.edit_bones
    for bone in bones:
        bone.head.z *= squash
        bone.tail.z *= squash
    head_z = bones["Neck"].head.z + CHILD_NECK_RISE
    bones["Neck"].tail.z = head_z
    bones["Head"].head.z = head_z
    bones["Head"].tail.z = head_z + HEAD_LENGTH * squash
    bpy.ops.object.mode_set(mode="OBJECT")


def child_head_lift(squash):
    """How far the child's Head joint sits above the plainly squashed one."""
    return (1.45 * squash + CHILD_NECK_RISE) - HEAD_JOINT[2] * squash


def shape_child(mesh, squash):
    hx, hy, hz = HEAD_JOINT
    lift = child_head_lift(squash)
    for i, (vertex, weights) in enumerate(zip(mesh.vertices, mesh.weights)):
        x, y, z = vertex
        raise_z = 0.0
        if weights.get("Head", 0.0) >= 0.999:
            x = hx + (x - hx) * CHILD_HEAD_XY
            y = hy + (y - hy) * CHILD_HEAD_XY
            z = hz + (z - hz) * CHILD_HEAD_Z
            raise_z = lift
        mesh.vertices[i] = Vector((x, y, z * squash + raise_z))


def fit_top(mesh, variant, squash, target):
    """Stretch or compress the hair and headwear above the skull so the top is within
    TOP_SLACK of target (local metres). The skull and everything below stay put."""
    crown = crown_of(variant)
    if squash != 1.0:
        crown = (HEAD_JOINT[2] + (crown - HEAD_JOINT[2]) * CHILD_HEAD_Z) * squash + child_head_lift(squash)
    top = max(v.z for v in mesh.vertices)
    goal = min(max(top, target - TOP_SLACK), target + TOP_SLACK)
    if abs(goal - top) < 1e-6:
        return
    k = (goal - crown) / (top - crown)
    for i, (vertex, weights) in enumerate(zip(mesh.vertices, mesh.weights)):
        if vertex.z > crown and weights.get("Head", 0.0) >= 0.999:
            mesh.vertices[i] = Vector((vertex.x, vertex.y, crown + (vertex.z - crown) * k))
    print(f"FIT_TOP {variant} {top:.4f} -> {goal:.4f} (crown {crown:.4f}, k {k:.3f})")


def quiet_tabard(mesh):
    """Draw the base body's all-trim tabard and rear flap in dark leather.

    An unrecruited dweller shows the pale neutral on FactionTrim. Keeping only the waist
    band and wrist cuffs as trim leaves that pale small, as on the shipped bodies.
    """
    base_loft = mesh.loft

    def loft(profiles, surfaces, *args, **kwargs):
        if list(surfaces) and all(s == "trim" for s in surfaces):
            surfaces = ["leather"] * len(surfaces)
        return base_loft(profiles, surfaces, *args, **kwargs)

    mesh.loft = loft


def build_body(kit, age, out_dir):
    variant, node_scale, squash = AGES[age]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = make_armature()
    if squash != 1.0:
        squash_child_armature(armature, squash)
    if kit in CURATED:
        node_scale = CURATED_SCALES[kit][tuple(AGES).index(age)]
        mesh = build_curated(kit, age, armature)
    else:
        mesh = kit_mesh(kit)
        quiet_tabard(mesh)
        body(mesh, variant, None)
        del mesh.loft  # back to the class method for the head, limbs and dressing
        head(mesh, variant, "caveman")
        limbs(mesh, variant, None)
        DRESSING[kit](mesh, variant)
    if squash != 1.0:
        shape_child(mesh, squash)
    if kit in CURATED:
        fit_top(mesh, variant, squash, CURATED_TOPS[kit][tuple(AGES).index(age)] / node_scale)
    mesh.build(armature, bake_ao=True)
    armature.scale = (node_scale, node_scale, node_scale)
    bpy.context.view_layer.update()
    path = out_dir / f"{kit}_{age}.glb"
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", export_skins=True,
        export_animations=False, export_apply=False,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    )
    print(f"BUILT {path}")


def gear_mesh():
    mesh = PilotMesh()
    mesh.materials["obsidian"] = material("Mat_Obsidian", (0.078, 0.065, 0.088), 0.88)
    mesh.materials["sinew"] = material("Mat_Sinew", (0.78, 0.70, 0.55), 0.95)
    mesh.materials["gloomwood"] = material("Mat_GloomWood", (0.17, 0.15, 0.11), 0.96)
    return mesh


def deep_shiv(mesh):
    """Obsidian shiv on a bone handle. The grip is at the origin and the blade runs up +Z."""
    mesh.tube([
        ((0, 0, -0.092), 0.016, 0.014, "Chest"), ((0, 0, -0.050), 0.020, 0.017, "Chest"),
        ((0, 0, 0.050), 0.019, 0.016, "Chest"), ((0, 0, 0.074), 0.024, 0.018, "Chest"),
    ], ["bone", "sinew", "bone"], sides=6)
    mesh.box_prism((0, 0, -0.098), (0.021, 0.018, 0.010), "bone", "Chest", taper_top=(1.2, 1.15))
    for z in (-0.030, 0.000, 0.030):
        mesh.bar((-0.022, 0, z - 0.008), (0.022, 0, z + 0.008), 0.0065, "sinew", sides=3)
    mesh.plate([(-0.026, 0, 0.074), (0.026, 0, 0.074), (0.033, 0, 0.170),
                (0.018, 0, 0.275), (0.004, 0, 0.358), (-0.016, 0, 0.262), (-0.028, 0, 0.160)],
               0.0085, "obsidian", "edge")


def gloom_club(mesh):
    """Knotted gloom-wood cudgel with flint shards wedged into its head. Grip at the origin."""
    mesh.tube([
        ((0, 0, -0.112), 0.029, 0.027, "Chest"), ((0, 0, 0.080), 0.031, 0.029, "Chest"),
        ((0.006, 0, 0.270), 0.037, 0.035, "Chest"), ((0.016, 0.002, 0.400), 0.052, 0.048, "Chest"),
        ((0.026, 0.005, 0.500), 0.084, 0.076, "Chest"), ((0.022, 0.002, 0.585), 0.074, 0.068, "Chest"),
        ((0.012, 0, 0.632), 0.036, 0.034, "Chest"),
    ], ["leather", "gloomwood", "gloomwood", "gloomwood", "gloomwood", "gloomwood"], sides=7)
    # Bone butt knob and a sinew lashing where the grip ends.
    mesh.box_prism((0, 0, -0.128), (0.030, 0.028, 0.018), "bone", "Chest", taper_top=(1.15, 1.15))
    mesh.loft([((0, 0, 0.072), 0.035, 0.033, "Chest"), ((0, 0, 0.096), 0.035, 0.033, "Chest")],
              ["sinew"], sides=7)
    # Burls break the head's symmetry so it reads as a root knot.
    for deg, z in ((140, 0.470), (320, 0.565)):
        a = math.radians(deg)
        mesh.box_prism((0.026 + math.cos(a) * 0.064, 0.004 + math.sin(a) * 0.058, z),
                       (0.024, 0.022, 0.020), "gloomwood", "Chest",
                       rot_euler=(0.0, math.radians(80), a), taper_top=(0.55, 0.55))
    # Flat flint shards wedged into the head, pointing out and slightly up.
    for deg, z, length in ((20, 0.530, 0.044), (95, 0.495, 0.038), (190, 0.545, 0.042),
                           (250, 0.490, 0.040)):
        a = math.radians(deg)
        reach = 0.066 + length * 0.55
        centre = (0.026 + math.cos(a) * reach, 0.004 + math.sin(a) * reach, z + 0.010)
        mesh.box_prism(centre, (0.019, 0.007, length), "flint", "Chest",
                       rot_euler=(0.0, math.radians(68), a), taper_top=(0.12, 0.35))


GEAR = {"deep_shiv": deep_shiv, "gloom_club": gloom_club}


def build_gear(slug, out_dir):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mesh = gear_mesh()
    GEAR[slug](mesh)
    mesh.build_mesh(slug, bake_ao=True)
    path = out_dir / f"{slug}.glb"
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", export_skins=False,
        export_animations=False, export_apply=False,
        export_vertex_color="ACTIVE", export_all_vertex_colors=False,
    )
    print(f"BUILT {path}")


ALL_SLUGS = tuple(f"{kit}_{age}" for kit in (*KITS, *CURATED) for age in AGES)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("slugs", nargs="*",
                        help="Bodies (<kit>_<age>) or weapons to build. Defaults to all eight.")
    parser.add_argument("--out", required=True, type=Path, help="Output directory for the GLBs.")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    choices = ALL_SLUGS + tuple(GEAR)
    for slug in args.slugs or choices:
        if slug not in choices:
            parser.error(f"unknown slug {slug!r}; choose from {', '.join(choices)}")
        if slug in GEAR:
            build_gear(slug, args.out.resolve())
        else:
            kit, age = slug.rsplit("_", 1)
            build_body(kit, age, args.out.resolve())
