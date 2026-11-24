"""Wave 2 Vertical Slice 3D Blockouts: A1 (Valley & Forest Flora/Rocks), A2 (3-State Shrines), A3 (2 Apex Rigs + Hit Zones).

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w2_vs_a1_a2_a3.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, creature_bones, export_gltf, join_and_rename, mesh_part, reset, set_frames, stone, timber, weight
import generate_tribesman_rig as human
import generate_wildlife_lineup as wl
import blender_render_utils as bru

VS_ROOT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave2-blockout" / "vs"


def _add_vs_materials(mats: dict) -> None:
    extra = {
        "oak_leaf": ("Mat_ValleyLeaf", (0.20, 0.36, 0.14)),
        "willow_leaf": ("Mat_WillowLeaf", (0.26, 0.42, 0.22)),
        "birch_bark": ("Mat_BirchBark", (0.76, 0.72, 0.64)),
        "pine_needle": ("Mat_ForestPine", (0.09, 0.21, 0.11)),
        "moss": ("Mat_ForestMoss", (0.16, 0.31, 0.15)),
        "stag_coat": ("Mat_StagCoat", (0.45, 0.25, 0.12)),
        "stag_ruff": ("Mat_StagRuff", (0.24, 0.13, 0.07)),
        "stalker_coat": ("Mat_StalkerCoat", (0.14, 0.18, 0.14)),
        "stalker_crest": ("Mat_StalkerCrest", (0.28, 0.38, 0.24)),
        "rune_red": ("Mat_RuneOchre", (0.72, 0.16, 0.08)),
    }
    from generate_village_building import make_flat_material
    for k, (name, col) in extra.items():
        mats[k] = make_flat_material(name, (*col, 1.0))


def _make_zone_material(name: str, rgba: tuple[float, float, float, float]):
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    mat.blend_method = "BLEND"
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = rgba
    bsdf.inputs["Alpha"].default_value = rgba[3]
    bsdf.inputs["Roughness"].default_value = 0.9
    return mat


# --- A1 Vertical Slice Flora & Rocks ---
def _valley_oak(mats, x=0.0, y=0.0):
    parts = [timber((x, y, 0.0), (x + 0.15, y, 2.4), 0.28, mats["oak"])]
    for dx, dy, dz, rad in [(0.0, 0.0, 3.2, 1.45), (-0.95, 0.4, 2.7, 1.05), (0.95, -0.35, 2.8, 1.1), (0.2, 0.85, 2.9, 0.95)]:
        parts.append(stone((x + dx, y + dy, dz), (rad * 2.1, rad * 1.9, rad * 1.4), mats["oak_leaf"], dx, detail=1))
    return parts


def _valley_willow(mats, x=0.0, y=0.0):
    parts = [timber((x, y, 0.0), (x - 0.1, y, 2.1), 0.24, mats["bark"])]
    parts.append(stone((x - 0.1, y, 2.9), (2.7, 2.6, 1.7), mats["willow_leaf"], 0.4, detail=1))
    for i in range(6):
        ang = i * math.tau / 6
        parts.append(timber((x + math.cos(ang) * 0.9, y + math.sin(ang) * 0.9, 2.5),
                            (x + math.cos(ang) * 1.1, y + math.sin(ang) * 1.1, 1.0), 0.14, mats["willow_leaf"]))
    return parts


def _valley_birch(mats, x=0.0, y=0.0):
    parts = [timber((x, y, 0.0), (x + 0.08, y - 0.05, 3.4), 0.15, mats["birch_bark"])]
    for dz, rad in [(2.5, 0.95), (3.3, 1.05), (4.0, 0.72)]:
        parts.append(stone((x + 0.08, y - 0.05, dz), (rad * 1.8, rad * 1.7, rad * 1.3), mats["willow_leaf"], dz, detail=1))
    return parts


def _forest_tall_pine(mats, x=0.0, y=0.0):
    parts = [timber((x, y, 0.0), (x, y, 5.6), 0.24, mats["bark"])]
    for lvl, z, r, h in [(0, 2.2, 1.55, 1.4), (1, 3.3, 1.30, 1.3), (2, 4.3, 0.98, 1.2), (3, 5.2, 0.65, 1.1)]:
        bpy.ops.mesh.primitive_cone_add(vertices=7, radius1=r, radius2=0.08, depth=h, location=(x, y, z))
        cone = bpy.context.active_object
        cone.data.materials.append(mats["pine_needle"])
        parts.append(cone)
    return parts


def _forest_moss_snag(mats, x=0.0, y=0.0):
    parts = [
        timber((x, y, 0.0), (x + 0.22, y + 0.1, 2.9), 0.28, mats["char"], True),
        timber((x + 0.15, y, 1.7), (x + 1.05, y - 0.2, 2.3), 0.13, mats["bark"], True),
        stone((x, y, 0.28), (1.1, 0.95, 0.55), mats["moss"], 0.3),
    ]
    return parts


def _forest_cedar(mats, x=0.0, y=0.0):
    parts = [timber((x, y, 0.0), (x, y, 4.4), 0.26, mats["oak"])]
    for z, w in [(2.1, 2.2), (3.1, 1.8), (3.9, 1.3)]:
        parts.append(stone((x, y, z), (w, w * 0.95, 0.72), mats["pine_needle"], z, detail=1))
    return parts


def _fern_clump(mats, x=0.0, y=0.0, giant=False):
    sc = 1.65 if giant else 1.0
    parts = []
    for i in range(5):
        ang = i * math.tau / 5
        parts.append(timber((x, y, 0.08), (x + math.cos(ang) * 0.55 * sc, y + math.sin(ang) * 0.55 * sc, 0.48 * sc), 0.08 * sc, mats["moss" if giant else "oak_leaf"]))
    return parts


def _rock_outcrop(mats, x=0.0, y=0.0, forest=False):
    base_mat = mats["stone"] if not forest else mats["char"]
    cap_mat = mats["lichen"] if not forest else mats["moss"]
    return [
        stone((x, y, 0.42), (1.65, 1.35, 0.95), base_mat, 0.4),
        stone((x + 0.55, y - 0.25, 0.24), (0.95, 0.85, 0.58), base_mat, -0.3),
        stone((x - 0.15, y + 0.1, 0.76), (1.15, 0.92, 0.35), cap_mat, 0.2),
    ]


def build_vs_a1() -> None:
    out = VS_ROOT / "a1"
    raw, glbs = out / "raw", out / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # Export individual blockout GLBs
    assets = [
        ("valley_oak", _valley_oak),
        ("valley_willow", _valley_willow),
        ("valley_birch", _valley_birch),
        ("valley_fern", lambda m: _fern_clump(m, giant=False)),
        ("valley_rock_cluster", lambda m: _rock_outcrop(m, forest=False)),
        ("forest_tall_pine", _forest_tall_pine),
        ("forest_moss_snag", _forest_moss_snag),
        ("forest_cedar", _forest_cedar),
        ("forest_giant_fern", lambda m: _fern_clump(m, giant=True)),
        ("forest_rock_cluster", lambda m: _rock_outcrop(m, forest=True)),
    ]
    for name, fn in assets:
        mats = reset()
        _add_vs_materials(mats)
        join_and_rename(fn(mats), name)
        export_gltf(glbs / f"{name}.glb", animated=False)

    # Render Valley lineup + Dense Forest lineup next to Crag-Born
    for rkey, items, gcol in [
        ("valley", [(_valley_oak, -3.2), (_valley_willow, 0.0), (_valley_birch, 3.0), (lambda m, x, y: _fern_clump(m, x, y, False), 4.7), (lambda m, x, y: _rock_outcrop(m, x, y, False), -5.4)], (0.28, 0.34, 0.19)),
        ("forest", [(_forest_tall_pine, -3.2), (_forest_moss_snag, 0.0), (_forest_cedar, 3.0), (lambda m, x, y: _fern_clump(m, x, y, True), 4.8), (lambda m, x, y: _rock_outcrop(m, x, y, True), -5.4)], (0.17, 0.23, 0.15)),
    ]:
        mats = reset()
        _add_vs_materials(mats)
        bru.setup_render(width=760, height=440, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=60.0, ground_rgb=gcol)
        cam = bru.ensure_camera()
        for idx, (fn, xpos) in enumerate(items):
            join_and_rename(fn(mats, xpos, 0.0), f"Prop_{idx}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Tribesman", location=(1.4, -2.2, 0.0))
        bru.render_to_file(cam, (0.0, -14.5, 5.2), (-0.2, 0.0, 1.9), raw / f"a1_{rkey}_lineup.png", lens=36.0)

        # Region vignette cluster
        mats = reset()
        _add_vs_materials(mats)
        bru.setup_render(width=640, height=420, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=60.0, ground_rgb=gcol)
        cam = bru.ensure_camera()
        fn0, fn1, fn2, ffern, frocks = items[0][0], items[1][0], items[2][0], items[3][0], items[4][0]
        join_and_rename(fn0(mats, -2.5, 1.8) + fn1(mats, 2.2, 1.2) + fn2(mats, 0.0, 3.2) + ffern(mats, -0.8, -0.8) + frocks(mats, -2.8, -1.2), "Vignette")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Scout", location=(0.6, -1.4, 0.0))
        bru.render_to_file(cam, (4.8, -10.2, 4.4), (-0.2, 0.6, 1.6), raw / f"a1_{rkey}_vignette.png", lens=34.0)


# --- A2 Vertical Slice Shrines (3-State Models) ---
def _bone_shrine_stage(state: str, mats) -> list[bpy.types.Object]:
    parts = [stone((0, 0, 0.25), (1.95, 1.85, 0.50), mats["stone"])]
    if state == "spent":
        parts.append(stone((-0.4, 0.2, 0.14), (0.8, 0.7, 0.28), mats["char"], 0.3))
        parts.append(timber((0.2, -0.3, 0.16), (1.1, 0.4, 0.22), 0.09, mats["bone"], True))
        return parts
    parts.append(stone((0, 0, 0.75), (1.25, 1.15, 0.65), mats["chalk"]))
    for side in (-1, 1):
        parts.append(timber((side * 0.45, 0.0, 0.85), (side * 0.88, 0.0, 1.95), 0.09, mats["bone"]))
        parts.append(timber((side * 0.88, 0.0, 1.95), (side * 0.42, 0.0, 2.55), 0.065, mats["bone"]))
    parts.append(stone((0.0, -0.42, 0.68), (0.58, 0.56, 0.38), mats["coal"] if state == "armed" else mats["char"]))
    if state == "armed":
        parts.append(stone((0.0, 0.0, 1.48), (0.42, 0.40, 0.46), mats["bone"]))
        parts.append(box_part((0.0, -0.45, 1.15), (0.36, 0.10, 0.36), mats["trim"], (0, math.pi / 4, 0)))
    return parts


def _pagan_ritual_stage(state: str, mats) -> list[bpy.types.Object]:
    parts = [stone((0, 0, 0.08), (3.4, 3.4, 0.16), mats["earth"])]
    angles = (-0.9, 0.0, 0.9, 2.3, -2.3)
    for i, a in enumerate(angles):
        if state == "spent" and i in (1, 3):
            parts.append(stone((math.sin(a) * 1.4, math.cos(a) * 1.4, 0.22), (0.65, 1.1, 0.42), mats["char"], a))
            continue
        h = 2.15 if i == 1 else 1.55
        parts.append(box_part((math.sin(a) * 1.35, math.cos(a) * 1.35, h * 0.5), (0.46, 0.38, h), mats["stone"], (0, 0, -a)))
        if state == "armed":
            parts.append(box_part((math.sin(a) * 1.15, math.cos(a) * 1.15, h * 0.62), (0.28, 0.06, 0.32), mats["rune_red"], (0, 0, -a)))
    parts.append(stone((0, 0, 0.30), (0.98, 0.92, 0.52), mats["chalk"]))
    if state == "armed":
        parts.append(stone((0, 0, 0.68), (0.48, 0.46, 0.48), mats["coal"]))
    elif state == "dormant":
        parts.append(stone((0, 0, 0.58), (0.42, 0.40, 0.22), mats["char"]))
    return parts


def build_vs_a2() -> None:
    out = VS_ROOT / "a2"
    raw, glbs = out / "raw", out / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    shrines = [
        ("bone_shrine_cairn", _bone_shrine_stage, (2.2, 2.2, 2.6)),
        ("ritual_site_ring", _pagan_ritual_stage, (3.4, 3.4, 2.3)),
    ]
    for skey, fn, csize in shrines:
        mats = reset()
        _add_vs_materials(mats)
        for st_name, st_arg in [("Stage_Armed", "armed"), ("Stage_Dormant", "dormant"), ("Stage_Spent", "spent")]:
            join_and_rename(fn(st_arg, mats), st_name)
        col = box_part((0, 0, csize[2] * 0.5), csize, mats["stone"])
        col.name = "Collider-convcolonly"
        export_gltf(glbs / f"{skey}_w2_stages.glb", animated=False)

        # Render 3 states + scale vs Crag-Born
        for st_arg in ("armed", "dormant", "spent"):
            mats = reset()
            _add_vs_materials(mats)
            bru.setup_render(width=440, height=340, samples=16)
            bru.add_gallery_lights_and_ground(ground_size=30.0)
            cam = bru.ensure_camera()
            join_and_rename(fn(st_arg, mats), f"Shrine_{st_arg}")
            if st_arg == "armed":
                bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Tribesman", location=(-2.3, -0.8, 0.0))
            bru.render_to_file(cam, (4.2, -4.6, 3.1), (-0.2 if st_arg == "armed" else 0.0, 0.0, 1.0), raw / f"{skey}_{st_arg}.png", lens=36.0)


# --- A3 Vertical Slice Apex Creatures ---
def _crowned_stag_parts(mats):
    parts = []
    # Muscular stag body, tall neck, crowned head, multi-tine antlers
    wl.poly(parts, "Body", (0, -0.10, 1.32), (0.86, 2.28, 0.98), mats["stag_coat"])
    wl.poly(parts, "Body", (0, 0.58, 1.44), (0.98, 0.92, 1.08), mats["stag_ruff"])
    wl.poly(parts, "Body", (0, -0.68, 1.24), (0.72, 0.88, 0.68), mats["belly"])
    wl.poly(parts, "Head", (0, 0.88, 1.56), (0.54, 0.88, 0.86), mats["stag_ruff"])
    wl.poly(parts, "Head", (0, 1.28, 1.92), (0.48, 0.78, 0.48), mats["stag_coat"])
    wl.poly(parts, "Head", (0, 1.58, 1.84), (0.28, 0.30, 0.24), mats["black"], detail=0)
    wl.poly(parts, "Tail", (0, -1.32, 1.38), (0.28, 0.36, 0.22), mats["belly"], detail=0)
    for sign in (-1, 1):
        wl.rod(parts, "Head", (sign * 0.20, 1.18, 2.02), (sign * 0.46, 1.05, 2.18), 0.08, mats["stag_coat"])
        j0 = (sign * 0.26, 1.12, 2.12)
        j1 = (sign * 0.52, 0.94, 2.52)
        j2 = (sign * 0.68, 0.72, 2.86)
        wl.rod(parts, "Head", (sign * 0.12, 1.16, 2.08), j0, 0.055, mats["bone"])
        wl.rod(parts, "Head", j0, j1, 0.048, mats["bone"])
        wl.rod(parts, "Head", j1, j2, 0.032, mats["bone"])
        wl.rod(parts, "Head", j0, (sign * 0.36, 1.42, 2.48), 0.030, mats["bone"])
        wl.rod(parts, "Head", j1, (sign * 0.42, 1.30, 2.82), 0.026, mats["bone"])
        wl.poly(parts, "Head", (sign * 0.21, 1.38, 1.96), (0.08, 0.10, 0.09), mats["eye"], detail=0)
    return parts


def _shadow_stalker_parts(mats):
    parts = []
    wl.poly(parts, "Body", (0, -0.14, 0.94), (0.72, 2.12, 0.72), mats["stalker_coat"])
    wl.poly(parts, "Body", (0, 0.54, 1.06), (0.82, 0.84, 0.84), mats["stalker_crest"])
    # Dorsal leafy/moss crest spines
    for idx, y in enumerate((0.68, 0.32, -0.05, -0.42)):
        wl.poly(parts, "Body", (0, y, 1.42 - idx * 0.05), (0.14, 0.34, 0.34), mats["stalker_crest"], 0.08, 0)
    wl.poly(parts, "Head", (0, 1.02, 1.08), (0.58, 0.82, 0.56), mats["stalker_coat"])
    wl.poly(parts, "Head", (0, 1.46, 0.96), (0.40, 0.62, 0.30), mats["stalker_coat"])
    wl.poly(parts, "Jaw", (0, 1.32, 0.80), (0.36, 0.64, 0.18), mats["belly"])
    wl.tapered_tail(parts, (0, -0.96, 0.96), (0.14, -2.08, 0.46), 0.11, mats)
    for sign in (-1, 1):
        wl.rod(parts, "Head", (sign * 0.20, 0.92, 1.24), (sign * 0.34, 0.82, 1.54), 0.09, mats["stalker_crest"])
        wl.poly(parts, "Head", (sign * 0.24, 1.22, 1.12), (0.10, 0.12, 0.08), mats["eye"], detail=0)
        wl.rod(parts, "Head", (sign * 0.14, 1.52, 0.88), (sign * 0.13, 1.54, 0.68), 0.028, mats["bone"])
    return parts


def _build_apex(name: str, props, sculpt, attack_name: str, hit_zones: dict):
    out = VS_ROOT / "a3"
    raw, glbs = out / "raw", out / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    mats = reset()
    _add_vs_materials(mats)
    for label, color in wl.PALETTES["deer" if "stag" in name else "dire_wolf"].items():
        mats[label] = human.material("Mat_" + label.title(), color, 0.95)
    width, fore, hind, height, head_p, muzzle, tail_p, tail_tip, spread = props
    legs = [(f"{pair}.{label}", (sign * width, y, height), (sign * (width + spread), y + 0.06, 0.10))
            for pair, y in [("Fore", fore), ("Hind", hind)] for sign, label in [(1, "L"), (-1, "R")]]
    rig = creature_bones(height, legs, (head_p, muzzle), (tail_p, tail_tip), (head_p, muzzle))
    parts = sculpt(mats)
    for bone, origin, end in legs:
        mid = Vector(origin).lerp(Vector(end), 0.54)
        mid.y += 0.10 if bone.startswith("Hind") else -0.02
        radius = width * 0.44
        wl.rod(parts, bone, origin, mid, radius, mats["stag_coat" if "stag" in name else "stalker_coat"])
        wl.rod(parts, bone, mid, end, radius * 0.60, mats["stag_ruff" if "stag" in name else "stalker_crest"])
        wl.poly(parts, bone, end, (radius * 2.0, radius * 2.4, end[2] * 2.0), mats["black"], detail=0)

    model = join_and_rename(parts, "WildlifeMesh")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    model.parent = rig
    model.modifiers.new("SkeletonDeform", "ARMATURE").object = rig
    set_frames()
    rig.animation_data_create()
    wl.add_clip(rig, "Idle", 60, lambda t: wl.gait(t, legs, 0.0, False), True)
    wl.add_clip(rig, "Walk", 26, lambda t: wl.gait(t, legs, 0.45, False), True)
    wl.add_clip(rig, "Run", 18, lambda t: wl.gait(t, legs, 0.78, True), True)
    wl.add_clip(rig, attack_name, 14, lambda t: wl.attack(t, "Bite"))
    export_gltf(glbs / f"{name}.glb", animated=True)

    # Render turntables on Idle
    bru.setup_render(width=440, height=340, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=36.0)
    cam = bru.ensure_camera()
    for vname, loc in [
        ("front34", (3.6, 3.8, 2.4)),
        ("side", (4.8, 0.0, 1.8)),
        ("rear34", (-3.6, -3.8, 2.4)),
    ]:
        bru.render_to_file(cam, loc, (0.0, 0.1, 1.15), raw / f"{name}_{vname}.png", lens=38.0)

    # Render Signature Attack Pose
    turns, rise = wl.attack(0.15, "Bite")
    for b in rig.pose.bones:
        b.rotation_mode = "QUATERNION"
        human.pose_rotation(b, *turns.get(b.name, (0.0, 0.0, 0.0)))
    rig.pose.bones["Body"].location = rig.pose.bones["Body"].bone.matrix_local.to_quaternion().inverted() @ Vector((0, 0, rise))
    bru.render_to_file(cam, (3.6, 3.8, 2.3), (0.0, 0.3, 1.15), raw / f"{name}_attack.png", lens=38.0)

    # Reset pose + Render Hit-Zone Volumes (Head=Yellow, Body=Green, Legs=Red)
    for b in rig.pose.bones:
        b.rotation_quaternion = (1, 0, 0, 0)
        b.location = (0, 0, 0)
    zone_mats = {
        "Head": _make_zone_material("HZ_Head", (0.95, 0.74, 0.18, 0.42)),
        "Body": _make_zone_material("HZ_Body", (0.24, 0.80, 0.38, 0.36)),
        "Legs": _make_zone_material("HZ_Legs", (0.90, 0.22, 0.18, 0.40)),
    }
    for zname, (loc, sz) in hit_zones.items():
        hz = box_part(loc, sz, zone_mats[zname])
        hz.name = f"HitZone_{zname}"
    bru.render_to_file(cam, (4.3, 2.2, 2.0), (0.0, 0.1, 1.15), raw / f"{name}_hitzones.png", lens=38.0)


def build_vs_a3() -> None:
    _build_apex(
        "apex_crowned_stag_w2",
        (0.25, 0.68, -0.74, 1.25, (0, 0.66, 1.42), (0, 1.42, 1.88), (0, -1.16, 1.28), (0, -1.46, 1.44), 0.04),
        _crowned_stag_parts,
        "AntlerGore",
        {
            "Head": ((0.0, 1.28, 2.05), (0.95, 0.95, 1.35)),
            "Body": ((0.0, -0.05, 1.35), (0.95, 2.15, 1.05)),
            "Legs": ((0.0, -0.05, 0.55), (0.85, 1.95, 1.05)),
        },
    )
    _build_apex(
        "apex_shadow_stalker_w2",
        (0.26, 0.58, -0.64, 0.88, (0, 0.68, 1.02), (0, 1.48, 0.98), (0, -0.92, 0.94), (0, -1.85, 0.48), 0.04),
        _shadow_stalker_parts,
        "BleedPounce",
        {
            "Head": ((0.0, 1.24, 1.06), (0.72, 0.95, 0.76)),
            "Body": ((0.0, -0.10, 1.00), (0.86, 1.95, 0.85)),
            "Legs": ((0.0, -0.05, 0.42), (0.78, 1.65, 0.78)),
        },
    )

    # 1:1 Scale Lineup: Crag-Born + Deer + Crowned Stag + Dire Wolf + Shadow Stalker
    mats = reset()
    bru.setup_render(width=840, height=420, samples=16)
    bru.add_gallery_lights_and_ground(ground_size=60.0)
    cam = bru.ensure_camera()
    bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-4.4, 0.0, 0.0))
    bru.import_glb_group("assets/models/wildlife/deer.glb", "Ref_Deer", location=(-2.1, 0.0, 0.0))
    bru.import_glb_group("captures/galleries/ga-wave2-blockout/vs/a3/glbs/apex_crowned_stag_w2.glb", "Ref_Stag", location=(0.2, 0.0, 0.0))
    bru.import_glb_group("assets/models/wildlife/dire_wolf.glb", "Ref_Wolf", location=(2.6, 0.0, 0.0))
    bru.import_glb_group("captures/galleries/ga-wave2-blockout/vs/a3/glbs/apex_shadow_stalker_w2.glb", "Ref_Stalker", location=(4.8, 0.0, 0.0))
    bru.render_to_file(cam, (3.2, 11.8, 4.4), (0.1, 0.0, 1.15), VS_ROOT / "a3" / "raw" / "a3_scale_lineup.png", lens=36.0)


def main() -> None:
    build_vs_a1()
    build_vs_a2()
    build_vs_a3()
    print(f"Wave 2 Vertical Slice A1-A3 3D blockouts written to {VS_ROOT}")


if __name__ == "__main__":
    main()
