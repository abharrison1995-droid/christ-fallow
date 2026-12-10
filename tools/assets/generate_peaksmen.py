"""Generate the Peaksmen lineage (W5, Job 12): six skinned bodies, a fringe, portraits and four village clips.

The bodies sit on the shared 17-joint TribesmanArmature with the shared material names, like the other
lineages from generate_crag_born.py. The torso is the shared Crag-Born torso, so the tribal uniform overlay
(generate_tribal_uniform.py) fits a joined Peaksman unchanged. What reads differently from the Caveman foes:

- Stature: upright, no spine hunch (the Caveman bodies bake a 16 degree hunch into every clip), a long,
  narrow face with high cheekbones and a flat brow instead of the heavy brow, tusks and mane.
- Hair: slate-dark hair with frost-grey streaks, a white fur headband, beards and tails for men, long braids
  and fur-bound knots for women, fur caps for children.
- Palette: wind-burnt ruddy skin with pale frost cheek marks, ice-grey eyes, snow-pelt fur (ruff, boots)
  over slate and grey-brown hides.

  blender.exe --background --factory-startup --python tools/assets/generate_peaksmen.py -- \
      --out-dir assets/models [--bodies] [--fringe] [--portraits DIR] [--clips FILE.glb] [--preview DIR]

With no mode flag it builds the bodies and the fringe. --clips writes a container GLB of the four village
clips; scripts/tools/extract_village_clips.gd turns it into the .res clips under moves/village/.
"""

import argparse
import json
import math
import struct
import sys
from pathlib import Path

import bpy
from mathutils import Euler, Quaternion, Vector

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from generate_crag_born import PilotMesh, body, braid, export, limbs  # noqa: E402
from generate_tribal_uniform import capture_torso_rings  # noqa: E402
from generate_outfit_bodies_v2 import torso_ring  # noqa: E402
from generate_tribesman_rig import (  # noqa: E402
    _bake_clip, _head_shape, _piecewise, _smoothstep, animate, animate_action_clips, joint, make_armature,
    material,
)

LINEAGE = "peaksmen"
BODY_VARIANTS = ("broad", "braided", "child", "cropped", "twin_knots", "boy")
REPO = Path(__file__).resolve().parents[2]

SKIN = (0.43, 0.25, 0.17)
SKIN_SHADE = (0.33, 0.185, 0.125)
HAIR = (0.050, 0.050, 0.056)
FROST = (0.40, 0.40, 0.415)
ELDER_HAIR = (0.56, 0.56, 0.55)
ELDER_FROST = (0.74, 0.73, 0.70)
SNOW_FUR = (0.60, 0.58, 0.53)
SLATE_FUR = (0.20, 0.21, 0.23)
GREY_HIDE = (0.17, 0.16, 0.15)
DARK_LEATHER = (0.21, 0.145, 0.10)


def _recolor(mat, color):
    mat.node_tree.nodes.get("Principled BSDF").inputs["Base Color"].default_value = (*color, 1.0)


class PeaksMesh(PilotMesh):
    def __init__(self, elder=False):
        super().__init__(None)
        self.materials["skin"] = material("Mat_PeakSkin", SKIN, 0.92)
        self.materials["skin_shade"] = material("Mat_PeakSkinShade", SKIN_SHADE, 0.93)
        self.materials["hair"] = material("Mat_PeakHair", ELDER_HAIR if elder else HAIR, 0.98)
        self.materials["auburn"] = material("Mat_PeakHairFrost", ELDER_FROST if elder else FROST, 0.97)
        self.materials["paint"] = material("Mat_FrostSkinPaint", (0.62, 0.68, 0.72), 0.92)
        self.materials["eye"] = material("Mat_IceEye", (0.34, 0.42, 0.47), 0.88)
        # Keep the shared clothing names so approach A and the attire palette still find them.
        _recolor(self.materials["fur"], SNOW_FUR)
        _recolor(self.materials["fur_dark"], SLATE_FUR)
        _recolor(self.materials["hide"], GREY_HIDE)
        _recolor(self.materials["leather"], DARK_LEATHER)


def _face_size(variant):
    broad = variant == "broad"
    child = variant in ("child", "boy")
    width = 0.132 if broad else (0.148 if child else 0.122)
    jaw = 0.096 if broad else 0.078
    if variant == "cropped":
        width, jaw = 0.128, 0.092
    elif variant == "twin_knots":
        width, jaw = 0.126, 0.082
    crown = 1.914 if child else 1.874
    return width, jaw, crown


def fur_band(mesh, width, z, depth=0.142, scale=1.14):
    mesh.loft([
        ((0, 0.006, z - 0.024), width * scale, depth, "Head"),
        ((0, 0.006, z), width * scale + 0.012, depth + 0.012, "Head"),
        ((0, 0.006, z + 0.024), width * scale, depth, "Head"),
    ], ["fur", "fur"], sides=10, cap_bottom=False, cap_top=False)


def peaks_head(mesh, variant):
    """A long, narrow face with high cheekbones and a flat brow, then the Peaksmen hair."""
    broad = variant == "broad"
    male = variant in ("broad", "cropped")
    child = variant in ("child", "boy")
    width, jaw, crown = _face_size(variant)
    brow_amt = 0.04 if child else 0.06
    jaw_amt = 0.70 if male else 0.40
    mesh.loft([
        ((0, 0.040, 1.552), jaw * 0.74, 0.086, "Head", _head_shape(jaw_square=jaw_amt * 0.6)),
        ((0, 0.058, 1.624), jaw, 0.110, "Head", _head_shape(jaw_square=jaw_amt, temple_pinch=0.04)),
        ((0, 0.042, 1.694), width * 1.02, 0.126, "Head", _head_shape(jaw_square=jaw_amt * 0.3)),
        ((0, 0.030, 1.748), width * 0.97, 0.128, "Head", _head_shape(brow_push=brow_amt, temple_pinch=0.16)),
        ((0, 0.015, 1.810), width * 0.93, 0.123, "Head", _head_shape(brow_push=brow_amt * 0.35)),
        ((0, -0.004, crown), width * 0.62, 0.094, "Head"),
    ], ["skin_shade", "skin", "skin", "skin", "skin"], sides=10)
    # Skull cap of hair, swept back from a high forehead.
    mesh.loft([
        ((0, -0.074, 1.660 if broad else 1.630), width * 0.84, 0.100, "Head"),
        ((0, -0.042, 1.766), width * 1.08, 0.120, "Head"),
        ((0, -0.016, crown - 0.020), width * 1.00, 0.132, "Head"),
        ((0, -0.034, crown + 0.030), width * 0.64, 0.090, "Head"),
    ], ["hair"] * 3, sides=9)
    # A long, narrow nose.
    mesh.loft([
        ((0, 0.146, 1.640), 0.026, 0.020, "Head"),
        ((0, 0.170, 1.672), 0.026, 0.030, "Head"),
        ((0, 0.150, 1.738), 0.016, 0.017, "Head"),
    ], ["skin", "skin"], sides=5)
    for side in (-1, 1):
        mesh.bar(joint(side, 0.040, 0.146, 1.735), joint(side, 0.098, 0.120, 1.742),
                 0.012, "hair", "Head")
        mesh.bar(joint(side, 0.044, 0.145, 1.704), joint(side, 0.088, 0.126, 1.706),
                 0.010, "eye", "Head", sides=5)
        # High cheekbones with a pale frost mark across each.
        mesh.box_prism(joint(side, width * 0.80, 0.104, 1.676), (0.026, 0.020, 0.016),
                       "skin_shade", "Head", rot_euler=(0.0, 0.0, side * 0.45))
        mesh.bar(joint(side, 0.060, 0.140, 1.668), joint(side, 0.104, 0.112, 1.674), 0.008, "paint", "Head", sides=4)
        mesh.box_prism(joint(side, width * 0.94, 0.020, 1.692), (0.016, 0.024, 0.036),
                       "skin_shade", "Head", rot_euler=(0.0, side * 0.16, -side * 0.18))
    if not child:
        fur_band(mesh, width, 1.792)
    if variant == "broad":
        # Full beard, frosted at the tip, and the hair tied back in a long tail.
        mesh.tube([
            ((0, 0.118, 1.590), 0.096, 0.058, "Head"),
            ((0, 0.142, 1.540), 0.094, 0.062, "Head"),
            ((0, 0.136, 1.478), 0.062, 0.046, "Head"),
            ((0, 0.116, 1.432), 0.020, 0.020, "Head"),
        ], ["hair", "hair", "auburn"], sides=8)
        mesh.tube([
            ((0, -0.118, 1.770), 0.050, 0.044, "Head"),
            ((0, -0.150, 1.680), 0.044, 0.040, "Head"),
            ((0, -0.168, 1.560), 0.034, 0.032, "Head"),
            ((0, -0.170, 1.470), 0.012, 0.014, "Head"),
        ], ["hair", "auburn", "auburn"], sides=6)
        mesh.bar((0, -0.140, 1.700), (0, -0.152, 1.664), 0.050, "leather", "Head")
    elif variant == "cropped":
        # Shaved sides with a bound crest, a short beard and bone ear plugs.
        mesh.tube([
            ((0, 0.040, crown + 0.010), 0.040, 0.090, "Head"),
            ((0, -0.010, crown + 0.050), 0.036, 0.100, "Head"),
            ((0, -0.070, crown + 0.040), 0.030, 0.070, "Head"),
            ((0, -0.120, crown - 0.010), 0.010, 0.020, "Head"),
        ], ["hair", "auburn", "auburn"], sides=6)
        mesh.tube([
            ((0, 0.112, 1.584), 0.070, 0.046, "Head"),
            ((0, 0.130, 1.552), 0.058, 0.040, "Head"),
            ((0, 0.130, 1.520), 0.016, 0.016, "Head"),
        ], ["hair", "auburn"], sides=7)
        for side in (-1, 1):
            mesh.bar(joint(side, width * 0.98, 0.020, 1.668), joint(side, width * 0.98, 0.020, 1.648),
                     0.016, "bone", "Head")
    elif variant == "braided":
        # Two long braids forward over the shoulders, tied with fur.
        for side in (-1, 1):
            braid(mesh, joint(side, 0.104, 0.010, 1.800), joint(side, 0.150, 0.110, 1.440), 0.052, "auburn")
            mesh.bar(joint(side, 0.140, 0.090, 1.500), joint(side, 0.142, 0.094, 1.470), 0.040, "fur", "Head")
    elif variant == "twin_knots":
        for side in (-1, 1):
            mesh.tube([
                (joint(side, 0.098, -0.064, 1.822), 0.064, 0.060, "Head"),
                (joint(side, 0.136, -0.080, 1.874), 0.080, 0.074, "Head"),
                (joint(side, 0.140, -0.084, 1.930), 0.058, 0.056, "Head"),
                (joint(side, 0.126, -0.078, 1.960), 0.026, 0.028, "Head"),
            ], ["hair", "auburn", "hair"], sides=7)
            mesh.bar(joint(side, 0.130, -0.078, 1.862), joint(side, 0.134, -0.080, 1.888), 0.072, "fur", "Head")
    else:
        # Children: a fur cap with ear flaps; the girl keeps a short braid behind.
        mesh.tube([
            ((0, -0.010, crown - 0.090), width * 1.16, 0.150, "Head"),
            ((0, -0.012, crown - 0.010), width * 1.08, 0.142, "Head"),
            ((0, -0.016, crown + 0.040), width * 0.74, 0.100, "Head"),
            ((0, -0.016, crown + 0.064), width * 0.22, 0.034, "Head"),
        ], ["fur", "fur", "fur"], sides=9)
        for side in (-1, 1):
            mesh.box_prism(joint(side, width * 1.08, 0.004, 1.700), (0.022, 0.050, 0.060),
                           "fur_dark", "Head", rot_euler=(0.0, side * 0.12, 0.0), taper_top=(1.0, 0.8))
        if variant == "child":
            braid(mesh, (0.0, -0.110, crown - 0.090), (0.010, -0.190, 1.700), 0.048, "auburn")


def fur_ruff(mesh, variant):
    """A snow-pelt ruff round the neck, above the tunic's top edge so the uniform still fits."""
    mesh.torso_rings = capture_torso_rings(variant)
    neck = 0.112 if variant == "broad" else 0.098
    mesh.loft([
        torso_ring(mesh, 1.462, 0.030),
        torso_ring(mesh, 1.505, 0.034),
        ((0, 0.010, 1.556), neck + 0.020, neck + 0.012, {"Neck": 0.65, "Chest": 0.35}),
    ], ["fur", "fur"], sides=mesh.torso_rings[1], cap_bottom=False, cap_top=False)


def fur_wraps(mesh, variant):
    """Fur-wrapped boots and forearm cuffs over the shared limbs."""
    girth = 1.0 if variant in ("broad", "cropped") else (0.78 if variant in ("child", "boy") else 0.92)
    for side, label in ((1, "L"), (-1, "R")):
        mesh.loft([
            (joint(side, 0.148, -0.010, 0.170), 0.080 * girth, 0.076 * girth, f"LowerLeg.{label}"),
            (joint(side, 0.148, -0.004, 0.300), 0.088 * girth, 0.084 * girth, f"LowerLeg.{label}"),
            (joint(side, 0.147, 0.002, 0.360), 0.080 * girth, 0.078 * girth, f"LowerLeg.{label}"),
        ], ["fur", "fur_dark"], sides=7)
        mesh.loft([
            (joint(side, 0.418, 0.014, 1.040), 0.088 * girth, 0.082 * girth, f"LowerArm.{label}"),
            (joint(side, 0.410, 0.012, 1.080), 0.092 * girth, 0.086 * girth, f"LowerArm.{label}"),
        ], ["fur"], sides=7)


def build_mesh(variant, elder=False):
    mesh = PeaksMesh(elder)
    body(mesh, variant, None)
    peaks_head(mesh, variant)
    limbs(mesh, variant, None)
    fur_ruff(mesh, variant)
    fur_wraps(mesh, variant)
    return mesh


def build_bodies(models):
    for variant in BODY_VARIANTS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        armature = make_armature()
        mesh = build_mesh(variant)
        data = mesh.build(armature, bake_ao=True)
        bpy.context.scene.render.fps = 30
        bpy.context.scene.frame_end = 61
        armature.animation_data_create()
        animate(armature, "Idle", 60)
        animate(armature, "Walk", 28, walking=True)
        animate(armature, "GuardIdle", 48, guard=True)
        animate(armature, "GuardWalk", 28, walking=True, guard=True)
        animate_action_clips(armature)
        bpy.context.scene.frame_set(1)
        path = models / "characters" / "lineages" / LINEAGE / f"{LINEAGE}_{variant}.glb"
        export(path, True)
        triangles = sum(len(face.vertices) - 2 for face in data.polygons)
        print(f"BUILT {path} | {triangles} triangles")


# ---- Fringe ---------------------------------------------------------------------------------------------

FRINGE_COLORS = {"Mat_KitMain": [0.30, 0.31, 0.33, 1.0], "Mat_KitAccent": [0.78, 0.76, 0.70, 1.0],
                 "Mat_KitDark": [0.13, 0.13, 0.15, 1.0]}


def build_fringe(models):
    """The shared fringe shape recoloured to the Peaksmen palette, like the other lineages' fringes."""
    source = models / "gear" / "curated" / "crag_born_fringe.glb"
    raw = source.read_bytes()
    json_len = struct.unpack("<I", raw[12:16])[0]
    gltf = json.loads(raw[20:20 + json_len])
    rest = raw[20 + json_len:]
    for mat in gltf["materials"]:
        if mat["name"] in FRINGE_COLORS:
            mat["pbrMetallicRoughness"]["baseColorFactor"] = FRINGE_COLORS[mat["name"]]
    for node in gltf["nodes"]:
        if node.get("name") == "crag_born_fringe":
            node["name"] = "peaksmen_fringe"
    for mesh in gltf.get("meshes", []):
        if mesh.get("name") == "crag_born_fringe":
            mesh["name"] = "peaksmen_fringe"
    blob = json.dumps(gltf, separators=(",", ":")).encode("utf-8")
    blob += b" " * ((4 - len(blob) % 4) % 4)
    out = bytearray(b"glTF")
    out += struct.pack("<I", 2)
    out += struct.pack("<I", 12 + 8 + len(blob) + len(rest))
    out += struct.pack("<I", len(blob)) + b"JSON" + blob + rest
    path = models / "gear" / "curated" / "peaksmen_fringe.glb"
    path.write_bytes(bytes(out))
    print(f"BUILT {path}")


# ---- Portraits ------------------------------------------------------------------------------------------

PORTRAITS = (("man", "broad", False), ("woman", "braided", False), ("child", "child", False),
             ("elder_man", "broad", True), ("elder_woman", "braided", True))


def _portrait_scene(target_z):
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = 48
    scene.render.resolution_x = scene.render.resolution_y = 128
    scene.render.film_transparent = True
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGBA"
    scene.view_settings.view_transform = "Standard"
    world = bpy.data.worlds.new("PortraitWorld")
    world.use_nodes = True
    world.node_tree.nodes["Background"].inputs["Color"].default_value = (0.62, 0.60, 0.58, 1.0)
    world.node_tree.nodes["Background"].inputs["Strength"].default_value = 0.55
    scene.world = world
    sun = bpy.data.objects.new("Key", bpy.data.lights.new("Key", "SUN"))
    sun.data.energy = 2.2
    sun.rotation_euler = Euler((math.radians(55), 0.0, math.radians(150)), "XYZ")
    scene.collection.objects.link(sun)
    cam = bpy.data.objects.new("PortraitCam", bpy.data.cameras.new("PortraitCam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 0.58
    scene.collection.objects.link(cam)
    target = Vector((0.0, 0.0, target_z))
    cam.location = target + Vector((0.70, 1.10, 0.10))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam


def build_portraits(out_dir):
    out_dir.mkdir(parents=True, exist_ok=True)
    for age, variant, elder in PORTRAITS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        armature = make_armature()
        mesh = build_mesh(variant, elder)
        mesh.build(armature, bake_ao=False)
        child = variant in ("child", "boy")
        if child:
            armature.scale = (0.68, 0.68, 0.68)
        _portrait_scene(1.68 * (0.68 if child else 1.0) - (0.0 if child else 0.02))
        bpy.context.scene.render.filepath = str(out_dir / f"{LINEAGE}_{age}.png")
        bpy.ops.render.render(write_still=True)
        print(f"BUILT {bpy.context.scene.render.filepath}")


# ---- Village clips --------------------------------------------------------------------------------------

def _aim(s, name, direction, roll=0.0):
    """Point a bone along an armature-space direction, keeping the twist its parent gives it."""
    pb = s.bones[name]
    parent = s.world_delta[pb.parent.name] if pb.parent is not None else Quaternion()
    rest = (pb.bone.tail_local - pb.bone.head_local).normalized()
    goal = Vector(direction).normalized()
    turn = (parent @ rest).rotation_difference(goal)
    if roll:
        turn = Quaternion(goal, roll) @ turn
    s.world_delta[name] = turn @ parent
    s._assigned.add(name)


def _mix(a, b, t):
    return Vector(a).lerp(Vector(b), t)


def _stand(s, shift=0.0, twist=0.0, weight_right=0.0):
    s.set_hips(shift_x=shift, fwd_y=-0.01, bob_z=-0.034, lean=0.03 * weight_right, twist=twist)
    s.solve_leg_ik("L", (0.165 + 0.02 * weight_right, 0.06), foot_yaw=-0.14)
    s.solve_leg_ik("R", (-0.160, -0.040), foot_yaw=0.16)


def _clip_gesticulate(s, t):
    """Standing talk: a pointing sweep, open palms, then a tap on the chest."""
    ph = t * math.tau
    point = _piecewise(t, [(0.0, 0.0, "smooth"), (0.12, 1.0, "hold"), (0.34, 1.0, "smooth"), (0.44, 0.0, "hold"), (1.0, 0.0, "linear")])
    palms = _piecewise(t, [(0.0, 0.0, "hold"), (0.40, 0.0, "smooth"), (0.50, 1.0, "hold"), (0.66, 1.0, "smooth"), (0.74, 0.0, "hold"), (1.0, 0.0, "linear")])
    tap = _piecewise(t, [(0.0, 0.0, "hold"), (0.72, 0.0, "smooth"), (0.80, 1.0, "hold"), (0.90, 1.0, "smooth"), (0.98, 0.0, "hold"), (1.0, 0.0, "linear")])
    _stand(s, shift=0.012 * math.sin(ph), twist=-0.10 + 0.18 * point - 0.06 * tap, weight_right=point)
    s.set_chain_euler("Spine", pitch=-0.03 - 0.05 * palms, twist=0.10 * point)
    s.set_chain_euler("Chest", pitch=-0.03 + 0.03 * math.sin(ph * 2.0), twist=0.12 * point - 0.08 * tap)
    s.set_chain_euler("Neck", pitch=0.02)
    s.set_chain_euler("Head", pitch=-0.06 * palms + 0.09 * math.sin(ph * 3.0) * (1.0 - point),
                      twist=0.28 * point - 0.10 * tap)
    rest_r = ((-0.26, 0.12, -0.96), (-0.06, 0.34, -0.94))
    point_r = ((-0.60, 0.78, 0.18), (-0.52, 0.84, 0.16))
    palm_r = ((-0.24, 0.38, -0.89), (0.10, 0.97, 0.20))
    upper = _mix(rest_r[0], point_r[0], point).lerp(Vector(palm_r[0]), palms)
    lower = _mix(rest_r[1], point_r[1], point).lerp(Vector(palm_r[1]), palms)
    _aim(s, "UpperArm.R", upper)
    _aim(s, "LowerArm.R", lower)
    _aim(s, "Hand.R", lower + Vector((0.0, 0.0, 0.25 * palms)))
    rest_l = ((0.27, 0.06, -0.96), (0.08, 0.30, -0.95))
    palm_l = ((0.24, 0.38, -0.89), (-0.10, 0.97, 0.20))
    tap_l = ((0.30, 0.42, -0.86), (-0.62, 0.42, 0.66))
    upper = _mix(rest_l[0], palm_l[0], palms).lerp(Vector(tap_l[0]), tap)
    lower = _mix(rest_l[1], palm_l[1], palms).lerp(Vector(tap_l[1]), tap)
    _aim(s, "UpperArm.L", upper)
    _aim(s, "LowerArm.L", lower)
    _aim(s, "Hand.L", lower)


def _clip_recline(s, t):
    """Lounging back on the left elbow, one knee raised, breathing and looking about."""
    ph = t * math.tau
    breath = math.sin(ph * 2.0)
    s.set_hips(fwd_y=-0.06, bob_z=-0.80, pitch=1.18, lean=0.20)
    s.set_chain_euler("Spine", pitch=-0.16 + 0.015 * breath)
    s.set_chain_euler("Chest", pitch=-0.20 + 0.025 * breath, twist=-0.10)
    s.set_chain_euler("Neck", pitch=-0.30)
    s.set_chain_euler("Head", pitch=-0.34 + 0.05 * math.sin(ph), twist=0.30 * math.sin(ph))
    _aim(s, "UpperLeg.L", (0.06, 0.99, -0.10))
    _aim(s, "LowerLeg.L", (0.04, 0.99, -0.08))
    _aim(s, "Foot.L", (0.10, 0.22, 0.97))
    knee = 0.04 * math.sin(ph)
    _aim(s, "UpperLeg.R", (-0.12, 0.70, 0.70 + knee))
    _aim(s, "LowerLeg.R", (-0.05, 0.24, -0.97))
    _aim(s, "Foot.R", (0.0, 0.94, -0.34))
    _aim(s, "UpperArm.L", (0.24, -0.16, -0.96))
    _aim(s, "LowerArm.L", (0.12, 0.99, -0.04))
    _aim(s, "Hand.L", (0.10, 0.99, -0.12))
    _aim(s, "UpperArm.R", (-0.16, 0.64, -0.75))
    _aim(s, "LowerArm.R", (0.10, 0.80, 0.58 + 0.04 * breath))
    _aim(s, "Hand.R", (0.10, 0.70, -0.70))


def _clip_forage(s, t):
    """A deep squat, picking at the ground with alternating hands and dropping the haul at the hip."""
    ph = t * math.tau
    s.set_hips(fwd_y=-0.10, bob_z=-0.47, pitch=-0.42, twist=0.06 * math.sin(ph))
    s.solve_leg_ik("L", (0.21, 0.13), foot_yaw=-0.30, knee_out=0.42)
    s.solve_leg_ik("R", (-0.21, 0.09), foot_yaw=0.30, knee_out=0.42)
    s.set_chain_euler("Spine", pitch=-0.20, twist=0.05 * math.sin(ph))
    s.set_chain_euler("Chest", pitch=-0.10, twist=0.08 * math.sin(ph))
    s.set_chain_euler("Neck", pitch=0.10)
    s.set_chain_euler("Head", pitch=-0.12 + 0.05 * math.sin(ph * 2.0), twist=0.10 * math.sin(ph))
    for label, side, phase in (("R", -1.0, 0.0), ("L", 1.0, 0.5)):
        u = (t + phase) % 1.0
        reach = _piecewise(u, [(0.0, 0.0, "smooth"), (0.22, 1.0, "hold"), (0.42, 1.0, "smooth"), (0.62, 0.0, "hold"), (1.0, 0.0, "linear")])
        dig = 0.06 * math.sin(u * math.tau * 6.0) * reach
        upper = _mix((side * 0.30, 0.20, -0.93), (side * 0.10, 0.64, -0.76), reach)
        lower = _mix((-side * 0.30, 0.74, 0.60), (side * 0.02, 0.50 + dig, -0.86), reach)
        _aim(s, f"UpperArm.{label}", upper)
        _aim(s, f"LowerArm.{label}", lower)
        _aim(s, f"Hand.{label}", lower + Vector((0.0, 0.0, -0.3 * reach)))


def _clip_scan(s, t):
    """Shading the eyes with the right hand and slowly sweeping the horizon, left hand on the hip."""
    look = _piecewise(t, [(0.0, 0.0, "smooth"), (0.18, 1.0, "hold"), (0.38, 1.0, "smooth"), (0.62, -1.0, "hold"), (0.84, -1.0, "smooth"), (1.0, 0.0, "linear")])
    breath = math.sin(t * math.tau * 2.0)
    _stand(s, shift=-0.026, twist=0.14 * look, weight_right=0.0)
    s.set_chain_euler("Spine", pitch=-0.01 + 0.01 * breath, twist=0.12 * look)
    s.set_chain_euler("Chest", pitch=0.02 + 0.02 * breath, twist=0.14 * look)
    s.set_chain_euler("Neck", pitch=0.04, twist=0.06 * look)
    s.set_chain_euler("Head", pitch=0.10, twist=0.20 * look)
    turn = Quaternion((0.0, 0.0, 1.0), 0.40 * look)
    _aim(s, "UpperArm.R", turn @ Vector((-0.42, 0.77, 0.50)))
    _aim(s, "LowerArm.R", turn @ Vector((0.80, -0.06, 0.60)))
    _aim(s, "Hand.R", turn @ Vector((0.92, 0.20, 0.06)))
    _aim(s, "UpperArm.L", (0.62, -0.22, -0.76))
    _aim(s, "LowerArm.L", (-0.58, 0.22, -0.78))
    _aim(s, "Hand.L", (-0.50, 0.30, -0.80))


CLIPS = (("emote_gesticulate", 96, _clip_gesticulate), ("lounge_recline", 120, _clip_recline),
         ("forage_squat", 72, _clip_forage), ("scan_horizon", 150, _clip_scan))


def _clip_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = make_armature()
    mesh = build_mesh("broad")
    mesh.build(armature, bake_ao=False)
    bpy.context.scene.render.fps = 30
    bpy.context.scene.frame_start = 1
    bpy.context.scene.frame_end = 151
    armature.animation_data_create()
    return armature


def build_clips(path):
    armature = _clip_scene()
    for name, frames, step in CLIPS:
        _bake_clip(armature, name, True, frames, step, step=2, auto_inherit=True)
    bpy.context.scene.frame_set(1)
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(path), export_format="GLB", export_skins=True,
        export_animations=True, export_animation_mode="NLA_TRACKS",
        export_frame_range=False, export_apply=False,
    )
    print(f"BUILT {path}")


# ---- Review renders -------------------------------------------------------------------------------------

def build_preview(out_dir):
    """Workbench stills of each body and each clip at a few phases, for the review sheet."""
    from generate_tribesman_rig import RigSolver
    out_dir.mkdir(parents=True, exist_ok=True)
    for variant in BODY_VARIANTS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        armature = make_armature()
        build_mesh(variant).build(armature, bake_ao=False)
        _preview_render(out_dir / f"body_{variant}.png", 1.0)
    for name, frames, step in CLIPS:
        for phase in (0.0, 0.25, 0.5, 0.75):
            armature = _clip_scene()
            solver = RigSolver(armature)
            solver.reset()
            step(solver, phase)
            solver.resolve_unassigned()
            for pb in solver.bones:
                q_world = solver.world_delta[pb.name]
                q_parent = solver.world_delta[pb.parent.name] if pb.parent is not None else Quaternion()
                q_rest = solver.rest_q[pb.name]
                pb.rotation_quaternion = q_rest.inverted() @ q_parent.inverted() @ q_world @ q_rest
            bpy.context.view_layer.update()
            _preview_render(out_dir / f"clip_{name}_{int(phase * 100):02d}.png", 1.0, side=True)


def _preview_render(path, z, side=False):
    scene = bpy.context.scene
    for mat in bpy.data.materials:
        if mat.node_tree and mat.node_tree.nodes.get("Principled BSDF"):
            mat.diffuse_color = mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value
    scene.render.engine = "BLENDER_WORKBENCH"
    scene.display.shading.light = "STUDIO"
    scene.display.shading.color_type = "MATERIAL"
    scene.render.resolution_x, scene.render.resolution_y = 360, 480
    scene.render.film_transparent = False
    world = bpy.data.worlds.new("W")
    scene.world = world
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = 2.3
    scene.collection.objects.link(cam)
    target = Vector((0.0, 0.2, z))
    cam.location = target + (Vector((2.6, 1.6, 0.5)) if side else Vector((1.4, 3.0, 0.3)))
    cam.rotation_euler = (target - cam.location).to_track_quat("-Z", "Y").to_euler()
    scene.camera = cam
    plane = bpy.data.meshes.new("Ground")
    plane.from_pydata([(-2, -2, 0), (2, -2, 0), (2, 2, 0), (-2, 2, 0)], [], [(0, 1, 2, 3)])
    ground = bpy.data.objects.new("Ground", plane)
    scene.collection.objects.link(ground)
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", type=Path, default=REPO / "assets" / "models", help="Root of the assets/models tree.")
    parser.add_argument("--bodies", action="store_true", help="Build the six Peaksmen bodies.")
    parser.add_argument("--fringe", action="store_true", help="Build the Peaksmen fringe from the shared fringe.")
    parser.add_argument("--portraits", type=Path, help="Render the five age portraits into this directory.")
    parser.add_argument("--clips", type=Path, help="Write the four village clips into this container GLB.")
    parser.add_argument("--preview", type=Path, help="Render review stills into this directory.")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else [])
    models = args.out_dir.resolve()
    default = not (args.bodies or args.fringe or args.portraits or args.clips or args.preview)
    if args.bodies or default:
        build_bodies(models)
    if args.fringe or default:
        build_fringe(models)
    if args.portraits:
        build_portraits(args.portraits.resolve())
    if args.clips:
        build_clips(args.clips.resolve())
    if args.preview:
        build_preview(args.preview.resolve())
