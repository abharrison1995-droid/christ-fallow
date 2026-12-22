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

Phase B covers the 24 curated bodies in characters/regional/curated/, and Phase C the 48 regional
bodies of Awakening Valley, Sunbough Forest, Reedwater Shore and Earthroot Highlands, which are
written to <out>/<region>/. Each keeps its shipped armature node scale and top.

Slugs are <kit>_<age> for a body, for example deeproot_man, or deep_shiv and gloom_club for the
weapons (unskinned, grip at the origin). With none given, everything is built.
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
        ((0, 0.000, 1.538), 0.120 * s, 0.110, {"Chest": 0.55, "Neck": 0.45}),
        ((0, -0.006, 1.478), 0.214 * s, 0.168, "Chest"),
        ((0, -0.008, 1.402), 0.242 * s, 0.180, "Chest"),
    ], surfaces, sides=8)


def ochre_arm_bands(mesh, variant):
    girth = 1.0 if variant == "broad" else (0.78 if variant == "child" else 0.92)
    for side, label in ((1, "L"), (-1, "R")):
        mesh.loft([
            (joint(side, 0.300, 0.000, 1.272), 0.084 * girth, 0.084 * girth, f"UpperArm.{label}"),
            (joint(side, 0.322, 0.000, 1.240), 0.081 * girth, 0.081 * girth, f"UpperArm.{label}"),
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


def dress_torso(mesh, band, upper="skin", skirt="hide", flap="leather"):
    """Give the base torso the kit's kilt band and a sleeveless tunic, and quiet the tabard.

    The torso rings are kept on the mesh so baldrics and paint can sit on its surface. The base
    body's own baldric is left out: baldric() replaces it on every age.
    """
    base_loft = mesh.loft

    def loft(profiles, surfaces, *args, **kwargs):
        surfaces = list(surfaces)
        if len(surfaces) == 8 and surfaces[2:4] == ["leather", "trim"]:
            mesh.torso_rings = (profiles, kwargs.get("sides", 8))
            surfaces = [band, skirt, "leather", "trim", "tunic", "tunic", upper, upper]
        elif surfaces and all(s == "trim" for s in surfaces):
            surfaces = [flap] * len(surfaces)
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


def baldric(mesh, variant, surface="leather", width=STRAP_WIDTH, mirror=False):
    """The strap from the left hip over the right shoulder (mirror: right hip, left shoulder)."""
    s = _across(mesh) * (-1.0 if mirror else 1.0)
    lift = 0.707 * STRAP_DEPTH + 0.004
    rows = []
    for x, z in BALDRIC_FRONT:
        y, weights = torso_surface(mesh, x * s, z)
        rows.append(((x * s, y + lift, z), width, STRAP_DEPTH, weights))
    shoulder = (-0.14, 0.01, 1.50) if variant == "broad" else (-0.13, 0.010, 1.47)
    if mirror:
        shoulder = (-shoulder[0], shoulder[1], shoulder[2])
    rows.append((shoulder, width, STRAP_DEPTH * 1.15, "Chest"))
    for x, z in BALDRIC_BACK:
        y, weights = torso_surface(mesh, x * s, z, back=True)
        rows.append(((x * s, y - lift, z), width, STRAP_DEPTH, weights))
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


# ---------------------------------------------------------------------------------------------
# Phase C: the 48 regional bodies in characters/regional/<region>/ for Awakening Valley,
# Sunbough Forest, Reedwater Shore and Earthroot Highlands.
#
# Each kit wears its people's V2 head: the bare head with the kit's own crop in the Valley, the
# Stalker head in Sunbough, the Swift-Kin head at Reedwater, and in Earthroot the bare head with
# a crop, the men's beard and chin braid and the women's crown knots (the Crag-Born braids would
# take the bodies over budget). Colours are the shipped ones, per body where the man, woman and child
# differ (skin always does). The signature pieces follow the shipped kits and portraits. As in
# Phase B the trim is one small FactionTrim, and each body keeps its shipped node scale and top.

def _ring_point(profile, angle):
    (cx, cy, _), width, depth = profile[0], profile[1], profile[2]
    lx, ly = width * math.cos(angle), depth * math.sin(angle)
    if len(profile) > 4 and profile[4] is not None:
        mod = profile[4](angle)
        lx, ly = lx * mod[0] + mod[2], ly * mod[1] + mod[3]
    return cx + lx, cy + ly


def torso_ring(mesh, z, grow=0.0):
    """A loft profile that follows the torso surface at height z, pushed out by grow."""
    profiles, _ = mesh.torso_rings
    zs = [row[0][2] for row in profiles]
    i = 0
    while i < len(zs) - 2 and z > zs[i + 1]:
        i += 1
    t = min(1.0, max(0.0, (z - zs[i]) / (zs[i + 1] - zs[i])))
    a, b = profiles[i], profiles[i + 1]
    cx = a[0][0] + (b[0][0] - a[0][0]) * t
    cy = a[0][1] + (b[0][1] - a[0][1]) * t

    def shape(angle):
        ax, ay = _ring_point(a, angle)
        bx, by = _ring_point(b, angle)
        x, y = ax + (bx - ax) * t - cx, ay + (by - ay) * t - cy
        r = math.hypot(x, y) or 1.0
        return (0.0, 0.0, x + x / r * grow, y + y / r * grow)

    return ((cx, cy, z), 1.0, 1.0, (a if t < 0.5 else b)[3], shape)


def torso_band(mesh, z0, z1, surface, grow=0.010):
    """A band of cloth or fleece wrapped round the torso between z0 and z1."""
    _, sides = mesh.torso_rings
    mesh.loft([torso_ring(mesh, z0, grow), torso_ring(mesh, z1, grow)], [surface], sides=sides)


def on_torso(mesh, x, z, lift, back=False):
    y, weights = torso_surface(mesh, x, z, back)
    return (x, y - lift if back else y + lift, z), weights


def strap(mesh, front, surface, width=STRAP_WIDTH, depth=STRAP_DEPTH, shoulder=None, back=()):
    """A strap laid on the torso through front (x, z) points, over a shoulder, down the back."""
    s = _across(mesh)
    lift = 0.707 * depth + 0.004
    rows = []
    for x, z in front:
        point, weights = on_torso(mesh, x * s, z, lift)
        rows.append((point, width, depth, weights))
    if shoulder is not None:
        rows.append(((shoulder[0] * s, shoulder[1], shoulder[2]), width, depth * 1.15, "Chest"))
    for x, z in back:
        point, weights = on_torso(mesh, x * s, z, lift, back=True)
        rows.append((point, width, depth, weights))
    mesh.loft(rows, [surface] * (len(rows) - 1), sides=4)


def disc(mesh, x, z, size, surface, back=False, sides=6):
    """A round bead, button or shell set flat on the torso at (x, z)."""
    inner, weights = on_torso(mesh, x, z, -0.006, back)
    outer, _ = on_torso(mesh, x, z, 0.012, back)
    mesh.bar(inner, outer, size, surface, weights, sides=sides)


def plate_on(mesh, points, depth, surface, weights):
    start = len(mesh.vertices)
    mesh.plate(points, depth, surface, surface)
    mesh.vertices[start:] = [Vector(v) for v in mesh.vertices[start:]]
    if isinstance(weights, str):
        weights = {weights: 1.0}
    total = sum(weights.values())
    mesh.weights[start:] = [{k: v / total for k, v in weights.items()} for _ in mesh.weights[start:]]


def zigzag(mesh, z0, z1, surface, count=11, span=0.17, grow=0.012, radius=0.0055):
    """A stitched zigzag across the chest front, over a band of the given grow."""
    s = _across(mesh)
    rows = []
    for i in range(count):
        x = (-span + 2.0 * span * i / (count - 1)) * s
        point, weights = on_torso(mesh, x, z0 if i % 2 == 0 else z1, grow + radius)
        rows.append((point, radius, radius, weights))
    mesh.tube(rows, [surface] * (count - 1), sides=3)


def fringe(mesh, z, surface, count=7, length=0.07, span=0.20, grow=0.014, back=False):
    """Pointed tabs hanging from z across the front (or back)."""
    s = _across(mesh)
    half = span * s / count
    for i in range(count):
        x = (-span + span * (2 * i + 1) / count) * s
        drop = length * (1.0 if i % 2 == 0 else 0.76)
        (_, y, _), weights = on_torso(mesh, x, z, grow, back)
        (_, yt, _), _ = on_torso(mesh, x, z - drop, grow + 0.004, back)
        points = [(x - half * 0.92, y, z), (x, yt, z - drop), (x + half * 0.92, y, z)]
        plate_on(mesh, points, 0.0035, surface, weights)


def suspenders(mesh, variant, surface, studs=None):
    for side in (-1, 1):
        x = side * 0.090
        strap(mesh, [(x, 1.110), (x, 1.250), (x * 1.08, 1.380)], surface, width=0.028,
              shoulder=(side * 0.118, 0.010, 1.492), back=[(x * 1.08, 1.380), (x, 1.180)])
        if studs:
            s = _across(mesh)
            for z in (1.170, 1.300):
                disc(mesh, x * s, z, 0.013, studs)


def necklace(mesh, surfaces, count, size, top=1.442, sag=0.080, span=0.115, cord=None, sides=6):
    s = _across(mesh)
    rows = []
    for i in range(count):
        u = -1.0 + 2.0 * (i + 0.5) / count
        x, z = u * span * s, top - sag * (1.0 - u * u)
        disc(mesh, x, z, size, surfaces[i % len(surfaces)], sides=sides)
        if cord:
            point, weights = on_torso(mesh, x, z, 0.004)
            rows.append((point, 0.004, 0.004, "Chest"))
    if cord:
        mesh.tube(rows, [cord] * (len(rows) - 1), sides=3)


def toggles(mesh, surface, count=3, x=-0.070, z=1.372):
    """Antler toggles fastening the tunic, set across one side of the chest."""
    s = _across(mesh)
    for i in range(count):
        zi = z - i * 0.046
        (px, py, pz), weights = on_torso(mesh, x * s, zi, 0.012)
        mesh.bar((px - 0.030, py, pz - 0.004), (px + 0.030, py, pz + 0.006), 0.0085, surface,
                 weights, sides=4)


def pouch(mesh, x, surface, z=1.012):
    s = _across(mesh)
    (px, py, pz), weights = on_torso(mesh, x * s, z, 0.018)
    mesh.box_prism((px, py, pz), (0.032, 0.016, 0.034), surface, weights, taper_top=(0.78, 0.86))


def front_panel(mesh, surface, marks):
    """A pale bark panel down the chest front with two columns of dark marks."""
    strap(mesh, [(0.0, 1.150), (0.0, 1.280), (0.0, 1.405)], surface, width=0.064, depth=0.007)
    s = _across(mesh)
    for dx in (-0.036, 0.036):
        for z in (1.190, 1.260, 1.330):
            (px, py, pz), weights = on_torso(mesh, dx * s, z, 0.016)
            mesh.box_prism((px, py, pz), (0.009, 0.004, 0.014), marks, weights)


def kilt_seams(mesh, surface, beads, xs=(-0.180, -0.110, 0.110, 0.180), z0=1.000, z1=0.700):
    """Beaded seams sewn down the kilt."""
    s = _across(mesh)
    for x in xs:
        rows = []
        for z in (z0, (z0 + z1) * 0.5, z1):
            point, weights = on_torso(mesh, x * s, z, 0.010)
            rows.append((point, 0.013, 0.006, weights))
        mesh.loft(rows, [surface] * 2, sides=4)
        for z in (z0 - 0.07, z0 - 0.16, z0 - 0.25):
            disc(mesh, x * s, z, 0.010, beads)


def fleece_collar(mesh, surfaces, count=12, z=1.395):
    """A fleece yoke round the shoulders, edged with tufts."""
    torso_band(mesh, z - 0.065, z + 0.035, surfaces[0], grow=0.020)
    ring = torso_ring(mesh, z - 0.030, 0.044)
    for i in range(count):
        angle = (i + 0.5) * math.tau / count
        dx, dy = ring[4](angle)[2:4]
        centre = (ring[0][0] + dx, ring[0][1] + dy, z - 0.040)
        mesh.box_prism(centre, (0.046, 0.034, 0.040), surfaces[1 + i % (len(surfaces) - 1)],
                       ring[3], rot_euler=(0.0, 0.0, angle + math.pi * 0.5),
                       taper_top=(0.62, 0.70))


def short_beard(mesh, surface="hair"):
    mesh.tube([
        ((0, 0.128, 1.556), 0.070, 0.040, "Head"),
        ((0, 0.124, 1.603), 0.106, 0.060, "Head"),
        ((0, 0.112, 1.650), 0.104, 0.058, "Head"),
    ], [surface, surface], sides=8)


def plait(mesh, start, end, radius, tip="bone"):
    """A light braid: a tube that pinches between plaits, ending in a bead."""
    rows = []
    for k in range(6):
        t = k / 5
        point = tuple(start[i] + (end[i] - start[i]) * t for i in range(3))
        r = radius * (1.0 - 0.35 * t) * (1.0 if k % 2 == 0 else 0.72)
        rows.append((point, r, r, "Head"))
    mesh.tube(rows, ["hair", "auburn", "hair", "auburn", "hair"], sides=5)
    if tip:
        mesh.bar(end, (end[0], end[1], end[2] - 0.030), radius * 0.62, tip, "Head", sides=5)


def side_plaits(mesh, variant, tip="bone"):
    width = HEAD_WIDTH[variant]
    for side in (-1, 1):
        plait(mesh, joint(side, width * 0.86, -0.010, 1.790), joint(side, width * 0.98, 0.030, 1.520),
              0.026, tip)


def bun(mesh, variant, surface="hair"):
    crown = crown_of(variant)
    mesh.tube([
        ((0, -0.030, crown + 0.000), 0.040, 0.040, "Head"),
        ((0, -0.034, crown + 0.040), 0.056, 0.054, "Head"),
        ((0, -0.034, crown + 0.082), 0.020, 0.020, "Head"),
    ], [surface, "auburn"], sides=7)


def earthroot_hair(mesh, variant, knots=False):
    """The Earthroot crop, with the men's full beard and chin braid, or the women's crown knots."""
    cropped_hair(mesh, variant)
    if variant == "broad":
        short_beard(mesh)
        plait(mesh, (0.0, 0.150, 1.560), (0.0, 0.172, 1.420), 0.030)
    elif variant == "braided" and knots:
        crown = crown_of(variant)
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.074, -0.020, crown - 0.020), 0.036, 0.036, "Head"),
                (joint(side, 0.088, -0.024, crown + 0.022), 0.046, 0.044, "Head"),
                (joint(side, 0.092, -0.026, crown + 0.054), 0.016, 0.016, "Head"),
            ], ["hair", "auburn"], sides=6)


def ear_shells(mesh, variant, surface):
    width = HEAD_WIDTH[variant]
    for side in (-1, 1):
        mesh.bar(joint(side, width * 0.98, 0.020, 1.616), joint(side, width * 0.98 + 0.012, 0.020, 1.616),
                 0.014, surface, "Head", sides=5)


# --- the sixteen kits -------------------------------------------------------------------------

def hearth_weave_dressing(mesh, variant):
    cropped_hair(mesh, variant)
    if variant == "broad":
        short_beard(mesh)
    elif variant == "child":
        head_band(mesh, variant, "collar")
    torso_band(mesh, 1.318, 1.425, "collar", grow=0.012)
    zigzag(mesh, 1.338, 1.402, "cream", grow=0.012)
    torso_band(mesh, 1.196, 1.226, "band", grow=0.008)


def meadow_hide_dressing(mesh, variant):
    cropped_hair(mesh, variant)
    suspenders(mesh, variant, "strap", studs="beads")
    if variant == "braided":
        necklace(mesh, ["beads"], 1, 0.030, top=1.330, sag=0.0)
    elif variant == "child":
        for x in (-0.120, 0.120):
            pouch(mesh, x, "pouch")


def river_clay_dressing(mesh, variant):
    cropped_hair(mesh, variant)
    if variant != "broad":
        side_plaits(mesh, variant, tip="beads" if variant == "braided" else "bone")
    width = 0.048 if variant == "braided" else STRAP_WIDTH
    baldric(mesh, variant, "sash", width=width)
    baldric_beads(mesh, ["beads", "cream"], 6, 0.015, disc=True)


def split_antler_dressing(mesh, variant):
    cropped_hair(mesh, variant)
    if variant == "braided":
        baldric(mesh, variant, "sash")
        baldric_beads(mesh, ["cream"], 7, 0.0085)
        return
    if variant == "child":
        bun(mesh, variant)
    toggles(mesh, "antler", count=3 if variant == "broad" else 2)


def barkwrap_dressing(mesh, variant):
    if variant == "braided":
        baldric(mesh, variant, "deep")
        baldric_beads(mesh, ["stitch"], 6, 0.009)
    else:
        front_panel(mesh, "pale", "deep")
    if variant == "child":
        pouch(mesh, -0.120, "deep")


def feather_stitch_dressing(mesh, variant):
    torso_band(mesh, 1.338, 1.430, "blue", grow=0.012)
    for back in (False, True):
        fringe(mesh, 0.700, "cream", count=5 if variant == "braided" else 7, length=0.066,
               span=0.20, back=back)
    if variant == "braided":
        baldric(mesh, variant, "blue")
        baldric_beads(mesh, ["cream"], 5, 0.0085)


def leaf_fringe_dressing(mesh, variant):
    torso_band(mesh, 1.318, 1.432, "leaf", grow=0.016)
    for back in (False, True):
        fringe(mesh, 1.330, "dry", count=7, length=0.080, span=0.21, grow=0.018, back=back)


def sun_ochre_dressing(mesh, variant):
    baldric(mesh, variant, "bright")
    baldric_beads(mesh, ["deep"], 8, 0.0085)
    if variant == "braided":
        bun(mesh, variant)
        necklace(mesh, ["bright", "amber"], 9, 0.0125, cord="deep", sides=4)


def mud_stripe_dressing(mesh, variant):
    if variant == "braided":
        head_band(mesh, variant, "warm")
        baldric(mesh, variant, "dark")
        baldric_beads(mesh, ["stitch"], 7, 0.0085)
    else:
        for z in (1.200, 1.285):
            torso_band(mesh, z, z + 0.034, "dark", grow=0.008)


def net_stitch_dressing(mesh, variant):
    baldric(mesh, variant, "net", width=0.040)
    baldric_beads(mesh, ["float"], 5, 0.016, disc=True)


def rush_weave_dressing(mesh, variant):
    if variant == "broad":
        baldric(mesh, variant, "rush")
        baldric_beads(mesh, ["dark"], 7, 0.0085)
    for back in (False, True):
        fringe(mesh, 0.700, "warm", count=8, length=0.070, span=0.21, back=back)


def shell_cord_dressing(mesh, variant):
    if variant == "braided":
        baldric(mesh, variant, "cord")
        baldric(mesh, variant, "cord", mirror=True)
        baldric_beads(mesh, ["shell"], 4, 0.016, disc=True)
        ear_shells(mesh, variant, "shell")
        return
    for z in ((1.360, 1.280, 1.200) if variant == "broad" else (1.300,)):
        disc(mesh, 0.0, z, 0.019, "shell")


def fleece_wrap_dressing(mesh, variant):
    earthroot_hair(mesh, variant, knots=True)
    fleece_collar(mesh, ["tip", "tip", "fleece", "tip"], count=11)


def flint_clasp_dressing(mesh, variant):
    earthroot_hair(mesh, variant, knots=True)
    baldric(mesh, variant, "deep")
    baldric_beads(mesh, ["flint", "light"], 4, 0.019)


def ochre_seam_dressing(mesh, variant):
    earthroot_hair(mesh, variant)
    kilt_seams(mesh, "sew", "edge")
    if variant == "braided":
        head_band(mesh, variant, "edge", z=1.792)


def stone_beads_dressing(mesh, variant):
    if variant != "child":
        earthroot_hair(mesh, variant)
    necklace(mesh, ["light"], 9, 0.0155, cord="deep")
    if variant == "braided":
        baldric(mesh, variant, "deep")
        baldric_beads(mesh, ["light"], 6, 0.018, disc=True)
    elif variant == "child":
        cropped_hair(mesh, variant, top="light", crest="light")
    pouch(mesh, 0.130, "grain")


def _kit(region, head, band, scales, tops, skins, materials, dressing, ages=None, limbs=None,
         no_braid=(), parka=False):
    spec = {"region": region, "head": head, "limbs": limbs, "band": band, "scales": scales,
            "no_braid": no_braid, "parka": parka,
            "tops": tops, "materials": materials, "dressing": dressing,
            "skins": dict(zip(AGES, skins)),
            "ages": {age: dict((ages or {}).get(age, {})) for age in AGES}}
    return spec


AV, SF, RS, EH = "awakening_valley", "sunbough_forest", "reedwater_shore", "earthroot_highlands"
OCHRE = ("Mat_OchreHide", (0.503, 0.235, 0.084))
LINEN = ("Mat_LinenCloth", (0.42, 0.33, 0.20))
CLAY = ("Mat_ClayHide", (0.418, 0.095, 0.060))
INDIGO = ("Mat_IndigoCloth", (0.093, 0.114, 0.100))
FOREST = ("Mat_ForestCloth", (0.156, 0.175, 0.093))
REED = ("Mat_ReedCloth", (0.262, 0.198, 0.080))
FLEECE = ("Mat_FleeceHide", (0.381, 0.246, 0.138))
SPLIT_HIDE = ("Mat_SplitHide", (0.24, 0.12, 0.06))
CREAM = ("Mat_CreamBead", (0.776, 0.597, 0.347))
DEEP_BARK = ("Mat_DeepBark", (0.08, 0.05, 0.03))
SB_STITCH = ("Mat_Stitch", (0.67, 0.47, 0.25))
RW_STITCH = ("Mat_Stitch", (0.56, 0.41, 0.22))
ER_STITCH = ("Mat_Stitch", (0.738, 0.491, 0.238))
HIDE_DEEP = ("Mat_DeepHide", (0.098, 0.061, 0.036))
GRAIN = ("Mat_GrainHide", (0.27, 0.156, 0.084))
STONE_DARK = ("Mat_StoneDarkCloth", (0.054, 0.089, 0.084))
STONE_LIGHT = ("Mat_StoneBead", (0.397, 0.429, 0.352))
LAKE_DEEP = ("Mat_LakeDeepCloth", (0.04, 0.08, 0.09))
RUSH_WARM = ("Mat_RushWarm", (0.60, 0.44, 0.18))


def _hair(prefix, hair, shade_):
    return {"hair": (f"Mat_{prefix}Hair", hair), "auburn": (f"Mat_{prefix}HairShade", shade_)}


SUNBOUGH_HAIR = (0.102, 0.063, 0.034)
REEDWATER_HAIR = _hair("Reedwater", (0.05, 0.034, 0.026), (0.13, 0.08, 0.063))
EARTHROOT_HAIR = _hair("Earthroot", (0.056, 0.033, 0.022), (0.13, 0.06, 0.036))

# Kit -> region, head lineage ("bare" for the bare V2 head with the kit's own hair),
# kilt band, the shipped node scales and tops (man, woman, child), skins, shared materials,
# per-age material overrides and the dressing.
REGIONAL = {
    "hearth_weave": _kit(
        AV, "bare", "band", (0.98, 0.98, 0.7), (1.8914, 1.8909, 1.3533),
        ((0.27, 0.114, 0.067), (0.515, 0.25, 0.136), (0.246, 0.109, 0.06)),
        {**_hair("Hearth", (0.078, 0.041, 0.025), (0.098, 0.051, 0.032)),
         "tunic": OCHRE, "band": UMBER, "cream": CREAM},
        hearth_weave_dressing,
        ages={"man": {"collar": LINEN}, "woman": {"collar": CLAY}, "child": {"collar": INDIGO}}),
    "meadow_hide": _kit(
        AV, "bare", "band", (1.025, 0.985, 0.69), (1.9783, 1.9005, 1.3255),
        ((0.413, 0.188, 0.12), (0.205, 0.082, 0.047), (0.565, 0.27, 0.144)),
        {**_hair("Meadow", (0.122, 0.063, 0.038), (0.181, 0.089, 0.053)),
         "band": FLEECE, "strap": UMBER, "beads": FIBER, "pouch": OCHRE},
        meadow_hide_dressing,
        ages={"man": {"tunic": OCHRE}, "woman": {"tunic": FOREST}, "child": {"tunic": REED}}),
    "river_clay": _kit(
        AV, "bare", "band", (1.0, 0.94, 0.72), (1.9400, 1.8130, 1.3610),
        ((0.283, 0.125, 0.065), (0.474, 0.223, 0.105), (0.356, 0.159, 0.08)),
        {**_hair("River", (0.054, 0.031, 0.02), (0.098, 0.051, 0.032)),
         "tunic": LINEN, "band": CLAY, "sash": CLAY, "beads": FIBER, "cream": CREAM},
        river_clay_dressing),
    "split_antler": _kit(
        AV, "bare", "band", (1.035, 0.93, 0.735), (1.9976, 1.7938, 1.4743),
        ((0.539, 0.242, 0.13), (0.342, 0.144, 0.082), (0.418, 0.198, 0.105)),
        {**_hair("Split", (0.034, 0.024, 0.019), (0.098, 0.051, 0.032)),
         "band": FLEECE, "antler": ("Mat_AntlerHorn", (0.768, 0.597, 0.356)), "sash": FOREST,
         "cream": CREAM},
        split_antler_dressing,
        ages={"man": {"tunic": SPLIT_HIDE}, "woman": {"tunic": INDIGO}, "child": {"tunic": SPLIT_HIDE}}),
    "barkwrap": _kit(
        SF, "stalker", "band", (1.1055, 1.0615, 0.803), (2.2355, 2.0200, 1.5541),
        ((0.314, 0.162, 0.084), (0.445, 0.216, 0.109), (0.361, 0.188, 0.112)),
        {**_hair("Barkwrap", (0.041, 0.028, 0.021), SUNBOUGH_HAIR),
         "tunic": ("Mat_BarkCloth", (0.212, 0.138, 0.065)), "band": DEEP_BARK, "deep": DEEP_BARK,
         "pale": ("Mat_PaleBark", (0.47, 0.33, 0.14)), "stitch": SB_STITCH},
        barkwrap_dressing, limbs="stalker"),
    "feather_stitch": _kit(
        SF, "stalker", "band", (1.1385, 1.078, 0.77), (2.3023, 2.0514, 1.4617),
        ((0.242, 0.12, 0.076), (0.468, 0.235, 0.12), (0.342, 0.181, 0.098)),
        {**_hair("Feather", (0.027, 0.03, 0.022), SUNBOUGH_HAIR),
         "tunic": ("Mat_FeatherDark", (0.047, 0.067, 0.053)),
         "blue": ("Mat_FeatherBlue", (0.09, 0.13, 0.11)), "band": ("Mat_FeatherBlue", (0.09, 0.13, 0.11)),
         "cream": ("Mat_FeatherCream", (0.64, 0.51, 0.31))},
        feather_stitch_dressing, limbs="stalker"),
    "leaf_fringe": _kit(
        SF, "stalker", "band", (1.133, 1.0725, 0.792), (2.1561, 2.0410, 1.5034),
        ((0.402, 0.191, 0.098), (0.231, 0.114, 0.08), (0.515, 0.242, 0.13)),
        {**_hair("Leaf", (0.027, 0.03, 0.022), SUNBOUGH_HAIR),
         "tunic": ("Mat_LeafDeep", (0.053, 0.089, 0.047)), "leaf": ("Mat_Leaf", (0.14, 0.20, 0.07)),
         "dry": ("Mat_LeafDry", (0.27, 0.26, 0.09)), "band": ("Mat_LeafDry", (0.27, 0.26, 0.09))},
        leaf_fringe_dressing, limbs="stalker"),
    "sun_ochre": _kit(
        SF, "stalker", "band", (1.111, 1.0615, 0.803), (2.1142, 2.1308, 1.5095),
        ((0.485, 0.235, 0.107), (0.283, 0.147, 0.091), (0.44, 0.209, 0.1)),
        {**_hair("Sun", (0.045, 0.028, 0.021), SUNBOUGH_HAIR),
         "tunic": ("Mat_SunCloth", (0.552, 0.227, 0.056)), "band": DEEP_BARK, "deep": DEEP_BARK,
         "bright": ("Mat_SunBright", (0.67, 0.38, 0.10)), "amber": ("Mat_AmberBead", (0.56, 0.26, 0.07)),
         "paint": ("Mat_SunBright", (0.67, 0.38, 0.10))},
        sun_ochre_dressing, limbs="stalker", no_braid=("woman",)),
    "mud_stripe": _kit(
        RS, "swift_kin", "band", (0.74632, 0.76608, 0.551), (1.4179, 1.5213, 1.0546),
        ((0.468, 0.205, 0.1), (0.258, 0.13, 0.089), (0.413, 0.205, 0.117)),
        {**REEDWATER_HAIR, "tunic": ("Mat_MudCloth", (0.14, 0.13, 0.12)),
         "dark": ("Mat_MudDark", (0.04, 0.04, 0.04)), "band": ("Mat_MudDark", (0.04, 0.04, 0.04)),
         "warm": ("Mat_MudWarm", (0.25, 0.21, 0.15)), "stitch": RW_STITCH},
        mud_stripe_dressing),
    "net_stitch": _kit(
        RS, "swift_kin", "band", (0.77368, 0.73568, 0.5586), (1.5333, 1.4069, 1.0838),
        ((0.275, 0.141, 0.08), (0.509, 0.254, 0.125), (0.328, 0.165, 0.098)),
        {**REEDWATER_HAIR, "tunic": LAKE_DEEP, "net": ("Mat_NetCord", (0.31, 0.20, 0.09)),
         "band": ("Mat_TarHide", (0.10, 0.07, 0.04)), "float": RUSH_WARM},
        net_stitch_dressing),
    "rush_weave": _kit(
        RS, "swift_kin", "band", (0.7866, 0.74176, 0.56848), (1.5353, 1.4485, 1.1330),
        ((0.314, 0.165, 0.105), (0.456, 0.216, 0.114), (0.429, 0.22, 0.141)),
        {**_hair("Rush", (0.054, 0.031, 0.021), (0.13, 0.08, 0.063)),
         "tunic": ("Mat_ReedWeave", (0.18, 0.21, 0.10)), "band": ("Mat_Rush", (0.42, 0.30, 0.12)),
         "rush": ("Mat_Rush", (0.42, 0.30, 0.12)), "warm": RUSH_WARM,
         "dark": ("Mat_RushDark", (0.18, 0.13, 0.06))},
        rush_weave_dressing),
    "shell_cord": _kit(
        RS, "swift_kin", "band", (0.76, 0.7486, 0.55632), (1.4728, 1.4222, 1.0518),
        ((0.266, 0.127, 0.076), (0.314, 0.165, 0.105), (0.539, 0.246, 0.122)),
        {**REEDWATER_HAIR, "tunic": ("Mat_LakeCloth", (0.09, 0.16, 0.15)), "band": LAKE_DEEP,
         "cord": ("Mat_LakeLight", (0.21, 0.29, 0.23)), "shell": ("Mat_ShellBead", (0.76, 0.61, 0.44))},
        shell_cord_dressing),
    "fleece_wrap": _kit(
        EH, "bare", "band", (1.05, 0.999, 0.714), (2.0094, 1.9381, 1.3442),
        ((0.407, 0.188, 0.089), (0.296, 0.127, 0.072), (0.497, 0.235, 0.117)),
        {**EARTHROOT_HAIR, "tunic": HIDE_DEEP, "band": ("Mat_FleeceShadow", (0.287, 0.188, 0.109)),
         "fleece": ("Mat_Fleece", (0.451, 0.328, 0.184)), "tip": ("Mat_FleeceTip", (0.708, 0.558, 0.328))},
        fleece_wrap_dressing),
    "flint_clasp": _kit(
        EH, "bare", "band", (1.025, 0.985, 0.717), (1.9615, 1.8851, 1.3415),
        ((0.296, 0.136, 0.063), (0.468, 0.246, 0.127), (0.386, 0.168, 0.082)),
        {**EARTHROOT_HAIR, "tunic": GRAIN, "band": STONE_DARK, "deep": HIDE_DEEP,
         "flint": ("Mat_FlintClasp", (0.13, 0.181, 0.175), 0.9), "light": STONE_LIGHT},
        flint_clasp_dressing),
    "ochre_seam": _kit(
        EH, "bare", "band", (0.999, 0.97, 0.728), (1.9232, 1.8563, 1.3715),
        ((0.361, 0.165, 0.078), (0.397, 0.205, 0.093), (0.381, 0.198, 0.12)),
        {**EARTHROOT_HAIR, "tunic": ("Mat_RustCloth", (0.392, 0.125, 0.038)), "band": GRAIN,
         "sew": ("Mat_OchreSew", (0.651, 0.258, 0.07)), "edge": ("Mat_HideEdge", (0.445, 0.258, 0.114))},
        ochre_seam_dressing),
    "stone_beads": _kit(
        EH, "bare", "band", (1.012, 0.987, 0.735), (1.9366, 1.9001, 1.4005),
        ((0.231, 0.102, 0.061), (0.533, 0.246, 0.13), (0.314, 0.153, 0.08)),
        {**EARTHROOT_HAIR, "tunic": STONE_DARK, "band": HIDE_DEEP, "deep": HIDE_DEEP,
         "light": STONE_LIGHT, "grain": GRAIN},
        stone_beads_dressing),
}


# ---------------------------------------------------------------------------------------------
# Phase D: the 48 regional bodies of Splitstone Canyon, Crown Peaks, Embercrest Badlands and
# Siltfen Marsh.
#
# Splitstone takes the Ash Walker head and limbs (grey skin, pale locks, ember marks), as
# Phase B's Cinder Veil does. Crown Peaks is the bare V2 head with a crop and the kit's own
# parka: the arm and leg lofts are redrawn in sleeve and trouser cloth at no triangle cost.
# Embercrest is the bare head with the Goliath topknot or a bun; its height comes from the
# shipped node scale, as for Magma Scar. Siltfen takes the Fen-Tidal head (fins, gold eyes,
# crest), as Tidecaller does.

def parka_limbs(mesh, variant, lineage):
    """The base arms and legs, with the skin of the arms in "sleeve" and of the legs in
    "trouser" (the thigh's hide too). Cuffs, trim, hands and the fur leg wrap are kept."""
    base_loft = mesh.loft

    def loft(profiles, surfaces, *args, **kwargs):
        surfaces = list(surfaces)
        if len(surfaces) == 8 and surfaces[-1] == "trim":
            surfaces = ["sleeve" if s == "skin" else s for s in surfaces]
        elif len(surfaces) == 7 and surfaces[0] == "hide":
            surfaces = ["trouser" if s in ("skin", "hide") else s for s in surfaces]
        return base_loft(profiles, surfaces, *args, **kwargs)

    mesh.loft = loft
    try:
        limbs(mesh, variant, lineage)
    finally:
        del mesh.loft


# The base arm below the biceps: z, x, y, width, depth and the upper-arm share of the weights,
# as limbs() lofts it (widths before girth).
ARM_ROWS = (
    (1.211, 0.341, 0.000, 0.075, 0.075, 0.85),
    (1.166, 0.372, 0.002, 0.072, 0.072, 0.50),
    (1.112, 0.388, 0.006, 0.086, 0.082, 0.15),
    (0.994, 0.422, 0.014, 0.073, 0.068, 0.0),
    (0.911, 0.446, 0.021, 0.058, 0.053, 0.0),
)


def _arm_at(z):
    for a, b in zip(ARM_ROWS, ARM_ROWS[1:]):
        if b[0] <= z <= a[0]:
            t = (a[0] - z) / (a[0] - b[0])
            return [a[i] + (b[i] - a[i]) * t for i in range(6)]
    raise ValueError(z)


def sleeve_stripes(mesh, variant, surface, zs=(1.185, 1.035), grow=0.007, half=0.011):
    """Lining stripes round both sleeves at the given heights."""
    girth = 1.0 if variant == "broad" else (0.78 if variant == "child" else 0.92)
    for side, label in ((1, "L"), (-1, "R")):
        for z in zs:
            rows = []
            for zz in (z - half, z + half):
                _, x, y, w, d, upper = _arm_at(zz)
                weights = {f"UpperArm.{label}": upper, f"LowerArm.{label}": 1.0 - upper}
                weights = {k: v for k, v in weights.items() if v > 0.0}
                rows.append((joint(side, x, y, zz), w * girth + grow, d * girth + grow, weights))
            mesh.loft(rows, [surface], sides=7, cap_bottom=False, cap_top=False)


def hood(mesh, variant, surface, rim):
    """A hood over the back of the head, with a flared rim framing the face."""
    width, crown = HEAD_WIDTH[variant], crown_of(variant)
    mesh.tube([
        ((0, -0.040, 1.640), width * 1.10, 0.138, "Head"),
        ((0, -0.034, crown - 0.040), width * 1.18, 0.154, "Head"),
        ((0, -0.032, crown + 0.040), width * 1.06, 0.140, "Head"),
        ((0, -0.032, crown + 0.096), width * 0.66, 0.092, "Head"),
        ((0, -0.032, crown + 0.118), width * 0.20, 0.030, "Head"),
    ], [surface] * 4, sides=8)
    zc, zr = (1.530 + crown + 0.060) * 0.5, (crown + 0.060 - 1.530) * 0.5
    mesh.loft([
        ((0, 0.020, zc), width * 1.12, zr, "Head"),
        ((0, 0.096, zc), width * 1.12 + 0.046, zr + 0.046, "Head"),
    ], [rim], sides=10, axis=(0, 1, 0), cap_bottom=False, cap_top=False)


def flakes(mesh, z, surfaces, count=5, length=0.09, span=0.16, grow=0.016, back=False):
    """Pointed stone flakes or tabs hanging from z, cycling through the given surfaces."""
    s = _across(mesh)
    half = span * s / count
    for i in range(count):
        x = (-span + span * (2 * i + 1) / count) * s
        drop = length * (1.0 if i % 2 == 0 else 0.78)
        (_, y, _), weights = on_torso(mesh, x, z, grow, back)
        (_, yt, _), _ = on_torso(mesh, x, z - drop, grow + 0.004, back)
        points = [(x - half * 0.90, y, z), (x, yt, z - drop), (x + half * 0.90, y, z)]
        plate_on(mesh, points, 0.004, surfaces[i % len(surfaces)], weights)


def hem_beads(mesh, surface, z=0.738, count=7, span=0.17, size=0.010, back=False):
    s = _across(mesh)
    for i in range(count):
        x = (-span + 2.0 * span * i / (count - 1)) * s
        disc(mesh, x, z, size, surface, back=back, sides=4)


def topknot(mesh, variant, beard=False):
    """The Goliath topknot, with the men's heavy beard where asked."""
    crag.goliath_hair(mesh, "broad" if beard else "child", "hair", crown_of(variant))


def twin_knots(mesh, variant):
    crown = crown_of(variant)
    for side in (-1, 1):
        mesh.tube([
            (joint(side, 0.070, -0.010, crown - 0.010), 0.040, 0.040, "Head"),
            (joint(side, 0.084, -0.018, crown + 0.030), 0.044, 0.042, "Head"),
            (joint(side, 0.090, -0.022, crown + 0.058), 0.018, 0.018, "Head"),
        ], ["hair", "auburn"], sides=6)


def crown_hair(mesh, variant):
    """The Crown Peaks crop, with the women's plait down the back."""
    cropped_hair(mesh, variant)
    if variant == "braided":
        plait(mesh, (0.0, -0.120, 1.760), (0.024, -0.156, 1.500), 0.030)


def shoulder_fur(mesh, side=-1):
    s = _across(mesh)
    mesh.box_prism((side * 0.170 * s, 0.000, 1.492), (0.090, 0.112, 0.048), "fur", "Chest",
                   taper_top=(0.66, 0.72))


# Splitstone Canyon

def chert_flakes_dressing(mesh, variant):
    if variant == "broad":
        torso_band(mesh, 0.996, 1.030, "dark", grow=0.012)
        flakes(mesh, 0.996, ["chert", "pale"], count=5, length=0.080, span=0.15)
    elif variant == "braided":
        for back in (False, True):
            flakes(mesh, 0.770, ["chert", "pale", "chert"], count=6, length=0.085, span=0.20,
                   back=back)
    else:
        necklace(mesh, ["dark", "dark", "pale", "dark", "dark"], 5, 0.012, cord="dark", sides=4)


def ember_beads_dressing(mesh, variant):
    if variant == "child":
        necklace(mesh, ["red", "light"], 7, 0.015, cord="dark", sides=4)
    else:
        necklace(mesh, ["obsidian", "light"], 7, 0.020, cord="dark", sides=6)
    pouch(mesh, 0.130, "dark")


def ochre_lines_dressing(mesh, variant):
    torso_band(mesh, 1.044, 1.078, "red", grow=0.008)
    for back in (False, True):
        fringe(mesh, 0.700, "edge" if variant != "child" else "red", count=7, length=0.060,
               span=0.20, back=back)
    if variant == "braided":
        # The light plait in place of the Ash Walker braid, within budget.
        plait(mesh, (0.103, -0.031, 1.808), (0.164, -0.073, 1.510), 0.032)
        baldric(mesh, variant, "red")
        baldric_beads(mesh, ["edge"], 6, 0.009)


def rim_cloak_dressing(mesh, variant):
    flakes(mesh, 1.430, ["chert", "edge", "chert", "pale", "chert"], count=5, length=0.170,
           span=0.20, grow=0.020, back=True)
    baldric(mesh, variant, "edge")
    baldric_beads(mesh, ["pale"], 6, 0.0105)
    if variant == "braided":
        bun(mesh, variant)
    elif variant == "child":
        head_band(mesh, variant, "shadow")


# Crown Peaks

def bone_toggles_dressing(mesh, variant):
    crown_hair(mesh, variant)
    torso_band(mesh, 1.398, 1.436, "weave", grow=0.010)
    sleeve_stripes(mesh, variant, "lining")
    if variant == "broad":
        baldric(mesh, variant, "weave")
        baldric(mesh, variant, "weave", mirror=True)
        toggles(mesh, "bone", count=3, x=0.000, z=1.300)
    elif variant == "braided":
        toggles(mesh, "bone", count=4, x=0.000, z=1.390)
    else:
        toggles(mesh, "bone", count=2, x=0.000, z=1.360)
    pouch(mesh, 0.130, "weave")


def grey_pelt_dressing(mesh, variant):
    if variant == "child":
        hood(mesh, variant, "pelt", "light")
    else:
        crown_hair(mesh, variant)
    sleeve_stripes(mesh, variant, "lining")
    fleece_collar(mesh, ["light", "bone"], count=10)
    disc(mesh, 0.046 * _across(mesh), 1.352, 0.018, "bone")


def white_stitch_dressing(mesh, variant):
    crown_hair(mesh, variant)
    sleeve_stripes(mesh, variant, "thread")
    zigzag(mesh, 1.300, 1.352, "thread", grow=0.003)
    if variant != "child":
        zigzag(mesh, 1.196, 1.248, "thread", grow=0.003)
    hem_beads(mesh, "thread")


def wind_wrap_dressing(mesh, variant):
    if variant == "braided":
        hood(mesh, variant, "slate", "fur")
    else:
        crown_hair(mesh, variant)
    sleeve_stripes(mesh, variant, "lining")
    baldric(mesh, variant, "charcoal", width=0.042)
    baldric_beads(mesh, ["lining"], 8, 0.0095)
    if variant == "child":
        toggles(mesh, "bone", count=1, x=0.000, z=1.360)


# Embercrest Badlands

def ash_dust_dressing(mesh, variant):
    if variant == "child":
        twin_knots(mesh, variant)
        for z in (1.250, 1.320):
            zigzag(mesh, z, z + 0.040, "ashdark", grow=0.003)
        return
    if variant == "broad":
        topknot(mesh, variant)
        pouch(mesh, 0.130, "ashdark")
    else:
        bun(mesh, variant)
        baldric(mesh, variant, "ash")
        baldric_beads(mesh, ["pale"], 7, 0.0095)


def obsidian_cord_dressing(mesh, variant):
    if variant == "braided":
        bun(mesh, variant)
        front_panel(mesh, "rust", "glass")
        return
    topknot(mesh, variant)
    if variant == "broad":
        baldric(mesh, variant, "rust")
        baldric(mesh, variant, "rust", mirror=True)
        disc(mesh, 0.0, 1.238, 0.022, "glass")
        baldric_beads(mesh, ["glass"], 5, 0.010)
    else:
        necklace(mesh, ["rust", "edge"], 9, 0.0125, cord="leather", sides=4)


def red_hide_dressing(mesh, variant):
    if variant == "braided":
        bun(mesh, variant)
    else:
        topknot(mesh, variant, beard=variant == "broad")
    front_panel(mesh, "russet", "edge")
    disc(mesh, 0.0, 1.430, 0.024, "boneshade")
    fringe(mesh, 1.440, "russet", count=4, length=0.150, span=0.20, grow=0.018, back=True)
    if variant == "child":
        fringe(mesh, 1.100, "russet", count=3, length=0.090, span=0.12, grow=0.014)


def tusk_toggle_dressing(mesh, variant):
    if variant == "braided":
        bun(mesh, variant)
    elif variant == "broad":
        topknot(mesh, variant)
    else:
        head_band(mesh, variant, "sable")
        mesh.bar((0.020, 0.150, 1.840), (0.080, 0.140, 1.860), 0.010, "bone", "Head", sides=4)
    strap(mesh, [(0.088, 1.250), (0.088, 1.330), (0.088, 1.420)], "bone", width=0.070,
          depth=0.007)
    toggles(mesh, "sable", count=3 if variant != "child" else 2, x=0.088, z=1.392)
    shoulder_fur(mesh, side=1)


# Siltfen Marsh

def bog_hide_dressing(mesh, variant):
    fringe(mesh, 1.440, "peattrim", count=3, length=0.130, span=0.18, grow=0.018, back=True)
    if variant == "broad":
        baldric(mesh, variant, "scute")
        baldric(mesh, variant, "scute", mirror=True)
        baldric_beads(mesh, ["clay"], 6, 0.0095)
    elif variant == "braided":
        baldric(mesh, variant, "peattrim")
        baldric_beads(mesh, ["clay"], 4, 0.018, disc=True)
        pouch(mesh, 0.130, "peattrim")
    else:
        necklace(mesh, ["clay"], 5, 0.012, cord="leather", sides=4)


def reed_cloak_dressing(mesh, variant):
    fleece_collar(mesh, ["reeddark", "edge", "reeddark"], count=10)
    if variant == "broad":
        baldric(mesh, variant, "cord")
        baldric_beads(mesh, ["edge"], 7, 0.0095)
    elif variant == "braided":
        plait(mesh, (0.087, -0.048, 1.784), (0.151, -0.097, 1.609), 0.030)
        necklace(mesh, ["shell"], 9, 0.0115, sag=0.060)
    else:
        disc(mesh, 0.0, 1.300, 0.022, "clay")


def shell_scale_dressing(mesh, variant):
    if variant == "broad":
        s = _across(mesh)
        for i, (x, z) in enumerate(((-0.040, 1.340), (0.040, 1.340), (-0.080, 1.270), (0.000, 1.270),
                                    (0.080, 1.270), (-0.040, 1.200), (0.040, 1.200))):
            disc(mesh, x * s, z, 0.030, "shell" if i % 2 == 0 else "inner")
    else:
        necklace(mesh, ["shell", "inner"], 7 if variant == "braided" else 5, 0.0135,
                 cord="leather", sides=4)
    if variant == "braided":
        hem_beads(mesh, "shell", count=6, size=0.014)


def silt_paint_dressing(mesh, variant):
    for z in (1.290, 1.200):
        zigzag(mesh, z, z + 0.040, "moss", count=9, grow=0.003, radius=0.0065)
    if variant == "broad":
        pouch(mesh, 0.130, "cord")
    elif variant == "braided":
        baldric(mesh, variant, "cord")
        baldric_beads(mesh, ["edge"], 7, 0.0095)


SC, CP, EC, SM = "splitstone_canyon", "crown_peaks", "embercrest_badlands", "siltfen_marsh"

CANYON = {"auburn": ("Mat_CanyonHairShade", (0.352, 0.323, 0.356)),
          "ember": ("Mat_CanyonEmber", (0.479, 0.102, 0.06))}
CANYON_HIDE = ("Mat_CanyonHide", (0.191, 0.109, 0.076))
CANYON_DARK = ("Mat_CanyonDarkHide", (0.089, 0.06, 0.05))
CANYON["facemark"] = ("Mat_CanyonFaceMark", (0.205, 0.172, 0.180))
CHERT = ("Mat_Chert", (0.147, 0.162, 0.144), 0.9)
PALE_CHERT = ("Mat_PaleChert", (0.381, 0.381, 0.305), 0.9)
CHERT_EDGE = ("Mat_ChertEdge", (0.262, 0.227, 0.181))
RED_OCHRE = ("Mat_RedOchre", (0.366, 0.072, 0.044))
RED_LIGHT = ("Mat_RedLight", (0.539, 0.178, 0.102))

PEAKS = {"hair": ("Mat_PeaksHair", (0.041, 0.024, 0.019)),
         "auburn": ("Mat_PeaksHairShade", (0.105, 0.056, 0.04)),
         "fur": ("Mat_PeaksFur", (0.366, 0.323, 0.254), 0.98),
         "lining": ("Mat_PeaksLining", (0.429, 0.319, 0.216)),
         "bone": ("Mat_PeaksBone", (0.651, 0.546, 0.342), 0.93)}
PEAK_SHADOW = ("Mat_PeaksShadow", (0.051, 0.042, 0.038))
PEAK_LEATHER = ("Mat_PeaksLeather", (0.098, 0.053, 0.037))

EMBER = {"hair": ("Mat_EmberHair", (0.047, 0.024, 0.019)),
         "auburn": ("Mat_EmberHairShade", (0.138, 0.06, 0.038)),
         "hide": ("Mat_EmberHide", (0.125, 0.074, 0.053)),
         "fur": ("Mat_EmberFur", (0.356, 0.254, 0.171), 0.98),
         "glass": ("Mat_EmberGlass", (0.022, 0.019, 0.02), 0.85),
         "boneshade": ("Mat_BoneShadow", (0.342, 0.242, 0.153))}
RUST = ("Mat_RustCord", (0.521, 0.168, 0.098))
RED_EDGE = ("Mat_RedEdge", (0.539, 0.184, 0.122))

FEN = {"hair": ("Mat_SiltfenHair", (0.016, 0.065, 0.038)),
       "auburn": ("Mat_SiltfenHairShade", (0.031, 0.122, 0.07)),
       "hide": ("Mat_SiltfenHide", (0.063, 0.07, 0.048)),
       "leather": ("Mat_SiltfenLeather", (0.07, 0.054, 0.034)),
       "fin": ("Mat_SiltfenFin", (0.07, 0.292, 0.181), 0.89),
       "gold": ("Mat_SiltfenGold", (0.672, 0.328, 0.042), 0.89),
       "bone": ("Mat_SiltfenBone", (0.672, 0.571, 0.402), 0.93),
       "clay": ("Mat_SiltfenClay", (0.624, 0.578, 0.423))}
REED_EDGE = ("Mat_ReedEdge", (0.552, 0.491, 0.238))
FEN_CORD = ("Mat_FenCord", (0.258, 0.205, 0.091))
SHELL = ("Mat_FenShell", (0.694, 0.651, 0.546))

REGIONAL.update({
    "chert_flakes": _kit(
        SC, "ash_walker", "band", (1.0689, 1.0269, 0.7623), (2.0403, 1.9588, 1.4209),
        ((0.27, 0.235, 0.242), (0.356, 0.287, 0.283), (0.434, 0.328, 0.305)),
        {**CANYON, "hair": ("Mat_ChertHair", (0.539, 0.515, 0.533)), "hide": CANYON_DARK,
         "tunic": CANYON_HIDE, "band": CANYON_DARK, "dark": CANYON_DARK, "chert": CHERT,
         "pale": PALE_CHERT},
        chert_flakes_dressing, limbs="ash_walker"),
    "ember_beads": _kit(
        SC, "ash_walker", "band", (1.07415, 1.0248, 0.77595), (2.0489, 1.9548, 1.4639),
        ((0.296, 0.254, 0.254), (0.434, 0.356, 0.332), (0.275, 0.235, 0.254)),
        {**CANYON, "hair": ("Mat_EmberBeadHair", (0.597, 0.533, 0.491)), "hide": CANYON_DARK,
         "tunic": CANYON_DARK, "band": RED_LIGHT,
         "dark": ("Mat_ObsidianDark", (0.041, 0.036, 0.054)),
         "obsidian": ("Mat_ObsidianBead", (0.074, 0.061, 0.08), 0.85), "light": RED_LIGHT,
         "red": RED_OCHRE},
        ember_beads_dressing, limbs="ash_walker"),
    "ochre_lines": _kit(
        SC, "ash_walker", "band", (1.0563, 1.02165, 0.76335), (2.0149, 1.9501, 1.4229),
        ((0.332, 0.266, 0.254), (0.397, 0.328, 0.328), (0.386, 0.319, 0.305)),
        {**CANYON, "hair": ("Mat_OchreLineHair", (0.687, 0.651, 0.578)), "hide": CANYON_HIDE,
         "tunic": ("Mat_CanyonSand", (0.366, 0.258, 0.165)), "band": RED_OCHRE, "red": RED_OCHRE,
         "edge": ("Mat_OchreEdge", (0.597, 0.262, 0.133))},
        ochre_lines_dressing, limbs="ash_walker", no_braid=("woman",),
        ages={"man": {"facemark": RED_OCHRE}}),
    "rim_cloak": _kit(
        SC, "ash_walker", "band", (1.0437, 1.0164, 0.7497), (1.9922, 2.0287, 1.4268),
        ((0.332, 0.279, 0.287), (0.407, 0.332, 0.332), (0.337, 0.266, 0.279)),
        {**CANYON, "hair": ("Mat_RimHair", (0.497, 0.485, 0.509)), "hide": CANYON_HIDE,
         "tunic": ("Mat_CanyonCharcoal", (0.053, 0.06, 0.07)),
         "band": ("Mat_CanyonShadow", (0.03, 0.038, 0.05)),
         "shadow": ("Mat_CanyonShadow", (0.03, 0.038, 0.05)), "chert": CHERT, "pale": PALE_CHERT,
         "edge": CHERT_EDGE},
        rim_cloak_dressing, limbs="ash_walker", no_braid=("woman",)),
    "bone_toggles": _kit(
        CP, "bare", "band", (1.07272, 1.03668, 0.76426), (2.1000, 2.0295, 1.4619),
        ((0.283, 0.156, 0.098), (0.314, 0.171, 0.122), (0.407, 0.25, 0.159)),
        {**PEAKS, "tunic": ("Mat_PeaksOxide", (0.314, 0.162, 0.1)),
         "sleeve": ("Mat_PeaksOxide", (0.314, 0.162, 0.1)),
         "trouser": ("Mat_PeaksWeave", (0.175, 0.093, 0.063)),
         "weave": ("Mat_PeaksWeave", (0.175, 0.093, 0.063)), "band": PEAK_SHADOW},
        bone_toggles_dressing, parka=True),
    "grey_pelt": _kit(
        CP, "bare", "band", (1.10134, 1.05258, 0.7579), (2.1561, 2.0606, 1.4686),
        ((0.287, 0.165, 0.102), (0.413, 0.231, 0.138), (0.445, 0.254, 0.165)),
        {**PEAKS, "tunic": ("Mat_Pelt", (0.209, 0.216, 0.198)),
         "sleeve": ("Mat_Pelt", (0.209, 0.216, 0.198)),
         "trouser": ("Mat_Pelt", (0.209, 0.216, 0.198)),
         "pelt": ("Mat_Pelt", (0.209, 0.216, 0.198)),
         "light": ("Mat_PeltLight", (0.423, 0.402, 0.352), 0.98),
         "fur": ("Mat_PeltLight", (0.423, 0.402, 0.352), 0.98),
         "band": ("Mat_PeltDark", (0.102, 0.125, 0.112))},
        grey_pelt_dressing, parka=True),
    "white_stitch": _kit(
        CP, "bare", "band", (1.09392, 1.04622, 0.76532), (2.1415, 2.0481, 1.4639),
        ((0.314, 0.184, 0.107), (0.392, 0.223, 0.127), (0.328, 0.178, 0.107)),
        {**PEAKS, "tunic": ("Mat_Quilt", (0.231, 0.184, 0.12)),
         "sleeve": ("Mat_Quilt", (0.231, 0.184, 0.12)), "trouser": PEAK_SHADOW,
         "band": ("Mat_QuiltPatch", (0.376, 0.254, 0.162)),
         "thread": ("Mat_Thread", (0.839, 0.768, 0.658))},
        white_stitch_dressing, parka=True),
    "wind_wrap": _kit(
        CP, "bare", "band", (1.0547, 1.03456, 0.75578), (2.0647, 2.0803, 1.4456),
        ((0.356, 0.191, 0.112), (0.332, 0.184, 0.109), (0.44, 0.242, 0.15)),
        {**PEAKS, "tunic": ("Mat_Slate", (0.133, 0.184, 0.178)),
         "sleeve": ("Mat_Slate", (0.133, 0.184, 0.178)),
         "slate": ("Mat_Slate", (0.133, 0.184, 0.178)),
         "trouser": ("Mat_PeaksCharcoal", (0.08, 0.112, 0.117)),
         "charcoal": ("Mat_PeaksCharcoal", (0.08, 0.112, 0.117)),
         "band": ("Mat_PeltDark", (0.102, 0.125, 0.112))},
        wind_wrap_dressing, parka=True),
    "ash_dust": _kit(
        EC, "bare", "band", (1.3743, 1.38375, 0.98685), (2.6858, 2.8948, 1.8896),
        ((0.397, 0.246, 0.165), (0.397, 0.223, 0.147), (0.376, 0.223, 0.162)),
        {**EMBER, "tunic": ("Mat_AshLinen", (0.638, 0.558, 0.429)),
         "band": ("Mat_AshDark", (0.175, 0.147, 0.117)),
         "ashdark": ("Mat_AshDark", (0.175, 0.147, 0.117)),
         "ash": ("Mat_AshCloth", (0.319, 0.296, 0.254)),
         "pale": ("Mat_AshPale", (0.491, 0.434, 0.328))},
        ash_dust_dressing),
    "obsidian_cord": _kit(
        EC, "bare", "band", (1.3986, 1.34865, 0.96255), (2.9148, 2.6357, 1.9302),
        ((0.309, 0.165, 0.102), (0.397, 0.22, 0.133), (0.491, 0.283, 0.159)),
        {**EMBER, "tunic": ("Mat_EmberCharcoal", (0.076, 0.053, 0.051)), "band": RUST,
         "rust": RUST, "edge": RED_EDGE},
        obsidian_cord_dressing),
    "red_hide": _kit(
        EC, "bare", "band", (1.4148, 1.36755, 0.97065), (2.7650, 2.6726, 1.8519),
        ((0.376, 0.216, 0.133), (0.413, 0.223, 0.147), (0.423, 0.238, 0.156)),
        {**EMBER, "tunic": ("Mat_OxideHide", (0.386, 0.087, 0.063)),
         "band": ("Mat_RussetHide", (0.242, 0.047, 0.034)),
         "russet": ("Mat_RussetHide", (0.242, 0.047, 0.034)), "edge": RED_EDGE},
        red_hide_dressing),
    "tusk_toggle": _kit(
        EC, "bare", "band", (1.39455, 1.35945, 0.972), (2.7254, 2.6568, 1.8716),
        ((0.314, 0.181, 0.112), (0.376, 0.216, 0.13), (0.468, 0.266, 0.162)),
        {**EMBER, "tunic": ("Mat_TanHide", (0.296, 0.181, 0.095)),
         "band": ("Mat_SableHide", (0.165, 0.117, 0.082)),
         "sable": ("Mat_SableHide", (0.165, 0.117, 0.082)),
         "bone": ("Mat_TuskBone", (0.638, 0.509, 0.352), 0.93)},
        tusk_toggle_dressing),
    "bog_hide": _kit(
        SM, "fen_tidal", "band", (0.98112, 0.9504, 0.696), (1.9999, 1.9439, 1.3276),
        ((0.068, 0.156, 0.109), (0.098, 0.209, 0.147), (0.125, 0.25, 0.181)),
        {**FEN, "tunic": ("Mat_Peat", (0.041, 0.047, 0.033)),
         "band": ("Mat_PeatTrim", (0.12, 0.138, 0.089)),
         "peattrim": ("Mat_PeatTrim", (0.12, 0.138, 0.089)),
         "scute": ("Mat_Scute", (0.044, 0.068, 0.048))},
        bog_hide_dressing),
    "reed_cloak": _kit(
        SM, "fen_tidal", "band", (0.9744, 0.936, 0.6912), (2.0191, 1.8863, 1.3489),
        ((0.087, 0.195, 0.136), (0.112, 0.242, 0.168), (0.141, 0.283, 0.198)),
        {**FEN, "tunic": ("Mat_FenReed", (0.342, 0.296, 0.125)),
         "band": ("Mat_FenReedDark", (0.159, 0.144, 0.06)),
         "reeddark": ("Mat_FenReedDark", (0.159, 0.144, 0.06)), "edge": REED_EDGE,
         "cord": FEN_CORD, "shell": SHELL},
        reed_cloak_dressing, no_braid=("woman",)),
    "shell_scale": _kit(
        SM, "fen_tidal", "band", (0.98688, 0.9456, 0.6864), (2.0117, 1.9340, 1.3668),
        ((0.074, 0.175, 0.122), (0.105, 0.231, 0.162), (0.136, 0.279, 0.195)),
        {**FEN, "tunic": ("Mat_ShellDark", (0.15, 0.171, 0.141)),
         "band": ("Mat_ShellInner", (0.552, 0.485, 0.392)), "shell": SHELL,
         "inner": ("Mat_ShellInner", (0.552, 0.485, 0.392))},
        shell_scale_dressing),
    "silt_paint": _kit(
        SM, "fen_tidal", "band", (0.9648, 0.9408, 0.6816), (1.9169, 1.9644, 1.3001),
        ((0.091, 0.205, 0.144), (0.12, 0.258, 0.181), (0.15, 0.305, 0.22)),
        {**FEN, "tunic": ("Mat_Silt", (0.479, 0.445, 0.328)),
         "band": ("Mat_SiltDark", (0.205, 0.202, 0.144)),
         "moss": ("Mat_FenMoss", (0.087, 0.159, 0.07)), "cord": FEN_CORD, "edge": REED_EDGE},
        silt_paint_dressing),
})

for _kit_name in ("ash_dust", "obsidian_cord", "red_hide", "tusk_toggle"):
    REGIONAL[_kit_name]["rig"] = ("ash" if _kit_name == "ash_dust" else "broad",) * 2 + ("child",)


def build_regional(kit, age):
    spec = REGIONAL[kit]
    variant = AGES[age][0]
    lineage = spec["head"] if spec["head"] not in ("bare",) else None
    mesh = PilotMesh(lineage)
    trim = mesh.materials["trim"]
    trim.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*NEUTRAL_TRIM, 1.0)
    prefix = kit.title().replace("_", "") + age.title()
    made = {}
    for key, value in {"hide": BASE_HIDE, "leather": BOOT, **spec["materials"],
                       **spec["ages"][age], **skin_pair(prefix, spec["skins"][age])}.items():
        if value[0] not in made:
            made[value[0]] = material(value[0], value[1], value[2] if len(value) > 2 else 0.95)
        mesh.materials[key] = made[value[0]]
    if lineage == "stalker" and "paint" not in spec["materials"]:
        mesh.materials["paint"] = mesh.materials["skin_shade"]
    if spec["parka"]:
        dress_torso(mesh, spec["band"], "tunic", "tunic", "tunic")
    else:
        dress_torso(mesh, spec["band"])
    body(mesh, variant, None)
    del mesh.loft
    if "facemark" in mesh.materials:
        base_bar = mesh.bar

        def bar(start, end, radius, surface, *args, **kwargs):
            return base_bar(start, end, radius, "facemark" if surface == "ember" else surface,
                            *args, **kwargs)

        mesh.bar = bar
    if spec["head"] == "bare":
        bare_head(mesh, variant)
    elif age in spec["no_braid"]:
        saved = crag.braid
        crag.braid = lambda *args, **kwargs: None
        try:
            head(mesh, variant, lineage)
        finally:
            crag.braid = saved
    else:
        head(mesh, variant, lineage)
    if "facemark" in mesh.materials:
        del mesh.bar
    if spec["parka"]:
        parka_limbs(mesh, variant, spec["limbs"])
    else:
        limbs(mesh, variant, spec["limbs"])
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


# The shipped Embercrest bodies widen the standard rig: shoulder, elbow, wrist and hip sit
# further out, while the knuckles, knees, feet and spine stay put. Each profile gives, in
# unsquashed metres, the shoulder x, elbow x, wrist (x, y) and hip x of the left side.
EMBER_RIGS = {
    "ash": (0.20621, 0.39953, (0.46748, 0.02441), 0.13371),
    "broad": (0.21888, 0.42408, (0.47595, 0.02477), 0.13614),
    "child": (0.20698, 0.40102, (0.46800, 0.02443), 0.13386),
}
STANDARD_ARM = {"shoulder": (0.192, 0.0, 1.430), "elbow": (0.372, 0.0, 1.166),
                "wrist": (0.458, 0.024, 0.869), "knuckles": (0.483, 0.033, 0.759),
                "hip": (0.131, 0.0, 0.94), "knee": (0.144, 0.016, 0.52)}


def _rig_points(profile):
    shoulder_x, elbow_x, (wrist_x, wrist_y), hip_x = EMBER_RIGS[profile]
    pts = dict(STANDARD_ARM)
    pts["shoulder"] = (shoulder_x, 0.0, 1.430)
    pts["elbow"] = (elbow_x, 0.0, 1.166)
    pts["wrist"] = (wrist_x, wrist_y, 0.869)
    pts["hip"] = (hip_x, 0.0, 0.94)
    return pts


RIG_BONES = (("UpperArm", "shoulder", "elbow"), ("LowerArm", "elbow", "wrist"),
             ("Hand", "wrist", "knuckles"), ("UpperLeg", "hip", "knee"))


def _bone_map(h0, t0, h1, t1):
    """Rotate and stretch a bone from (h0, t0) onto (h1, t1); returns v -> v'."""
    d0, d1 = (t0 - h0), (t1 - h1)
    stretch = d1.length / d0.length
    rot = d0.normalized().rotation_difference(d1.normalized()).to_matrix()
    axis = d0.normalized()

    def apply(v):
        rel = v - h0
        along = axis * rel.dot(axis)
        return h1 + rot @ (rel + along * (stretch - 1.0))
    return apply


def widen_rig_mesh(mesh, profile):
    """Move the arm and hip geometry onto the widened joints, blending each vertex by
    its skin weights. Vertices with no arm or leg weight stay where they are."""
    new = _rig_points(profile)
    maps = {}
    for side, label in ((1, "L"), (-1, "R")):
        for bone, a, b in RIG_BONES:
            maps[f"{bone}.{label}"] = _bone_map(
                Vector(joint(side, *STANDARD_ARM[a])), Vector(joint(side, *STANDARD_ARM[b])),
                Vector(joint(side, *new[a])), Vector(joint(side, *new[b])))
    for i, (vertex, weights) in enumerate(zip(mesh.vertices, mesh.weights)):
        moved = [(w, maps[name]) for name, w in weights.items() if name in maps and w > 0.0]
        if not moved:
            continue
        total = sum(weights.values())
        v = Vector(vertex)
        out = v * ((total - sum(w for w, _ in moved)) / total)
        for w, fn in moved:
            out += fn(v) * (w / total)
        mesh.vertices[i] = out


def widen_rig_armature(armature, profile):
    """Put the shipped Embercrest joints on the (possibly squashed) armature. Only x and the
    wrist's y change, so a child's squashed heights are kept."""
    new = _rig_points(profile)
    bpy.context.view_layer.objects.active = armature
    bpy.ops.object.mode_set(mode="EDIT")
    bones = armature.data.edit_bones
    for side, label in ((1, "L"), (-1, "R")):
        for bone, a, b in RIG_BONES:
            eb = bones[f"{bone}.{label}"]
            eb.head.x, eb.tail.x = side * new[a][0], side * new[b][0]
            eb.head.y, eb.tail.y = new[a][1], new[b][1]
    bpy.ops.object.mode_set(mode="OBJECT")


def build_body(kit, age, out_dir):
    variant, node_scale, squash = AGES[age]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = make_armature()
    if squash != 1.0:
        squash_child_armature(armature, squash)
    if kit in CURATED:
        node_scale = CURATED_SCALES[kit][tuple(AGES).index(age)]
        mesh = build_curated(kit, age, armature)
    elif kit in REGIONAL:
        node_scale = REGIONAL[kit]["scales"][tuple(AGES).index(age)]
        mesh = build_regional(kit, age)
        rig = REGIONAL[kit].get("rig")
        if rig:
            widen_rig_mesh(mesh, rig[tuple(AGES).index(age)])
            widen_rig_armature(armature, rig[tuple(AGES).index(age)])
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
    elif kit in REGIONAL:
        fit_top(mesh, variant, squash, REGIONAL[kit]["tops"][tuple(AGES).index(age)] / node_scale)
    mesh.build(armature, bake_ao=True)
    armature.scale = (node_scale, node_scale, node_scale)
    bpy.context.view_layer.update()
    path = out_dir / (REGIONAL[kit]["region"] if kit in REGIONAL else "") / f"{kit}_{age}.glb"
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


ALL_SLUGS = tuple(f"{kit}_{age}" for kit in (*KITS, *CURATED, *REGIONAL) for age in AGES)

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("slugs", nargs="*",
                        help="Bodies (<kit>_<age>) or weapons to build. Defaults to all of them.")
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
