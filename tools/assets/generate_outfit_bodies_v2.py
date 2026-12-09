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
    mesh = kit_mesh(kit)
    quiet_tabard(mesh)
    body(mesh, variant, None)
    del mesh.loft  # back to the class method for the head, limbs and dressing
    head(mesh, variant, "caveman")
    limbs(mesh, variant, None)
    DRESSING[kit](mesh, variant)
    if squash != 1.0:
        shape_child(mesh, squash)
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


ALL_SLUGS = tuple(f"{kit}_{age}" for kit in KITS for age in AGES)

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
            kit, age = slug.split("_", 1)
            build_body(kit, age, args.out.resolve())
