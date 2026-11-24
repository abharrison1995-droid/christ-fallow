"""Wave 4b Revision: Monumental, Multi-Rock, Eerie, Enterable-Ready Regional Bone Caves.

Addresses owner feedback on Wave 4 Bone Caves:
  - Much larger (~12m wide x 9.5m deep x 6.8-7.4m tall cliff formations dwarfing a 1.85m tribesman)
  - Composed of ~35-42 jagged layered faceted rocks per cave (buttresses, overhanging brow, rear massif, stalactites)
  - Genuinely eerie threshold storytelling (recessed dark 3.4m x 3.4m x 4.5m enterable throat, curved rib fangs, skulls, biome wards)
  - Ready for future inner-cave attachment:
      * Stage_Main (cliff massif + dark vestibule interior + props)
      * InnerVoidOccluder (removable matte pitch-black throat blocker at y=+4.4m)
      * CavePortalAnchor (Empty node at (0.0, 3.4, 0.0) inside shadow throat)
      * LOD_Far (ultra-low-poly distant cliff silhouette)
      * Collider_Left/Right/Roof/Back-convcolonly (split colliders leaving 3.4m x 3.4m throat open for entry)

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w4b_eerie_caves.py
"""

from __future__ import annotations

import math
import random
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

from generate_examples import box_part, export_gltf, join_and_rename, reset, stone, timber
from generate_village_building import make_flat_material
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave4-caves-rev"

VARIANTS = [
    ("temperate", "1. Temperate / Forest Moss Cavern", 101,
     ("lime_light", "lime_dark", "moss_cap", "root_dark")),
    ("highland", "2. Highland / Mountain Slate Cavern", 202,
     ("slate_light", "slate_dark", "snow_cap", "slate_ward")),
    ("volcanic", "3. Volcanic Badlands Lava-Maw", 303,
     ("basalt_mid", "basalt_dark", "ash_cap", "magma_dim")),
    ("canyon_marsh", "4. Canyonlands / Marsh Mire Cavern", 404,
     ("ochre_light", "ochre_dark", "mire_cap", "tar_slick")),
]


def _add_cave_mats(mats: dict) -> None:
    specs = {
        "lime_light": (0.31, 0.32, 0.29, 1.0),
        "lime_dark": (0.16, 0.17, 0.16, 1.0),
        "moss_cap": (0.13, 0.26, 0.12, 1.0),
        "root_dark": (0.14, 0.09, 0.05, 1.0),
        "slate_light": (0.36, 0.39, 0.43, 1.0),
        "slate_dark": (0.18, 0.20, 0.23, 1.0),
        "snow_cap": (0.76, 0.80, 0.85, 1.0),
        "slate_ward": (0.28, 0.31, 0.35, 1.0),
        "basalt_mid": (0.16, 0.14, 0.15, 1.0),
        "basalt_dark": (0.07, 0.06, 0.07, 1.0),
        "ash_cap": (0.24, 0.22, 0.22, 1.0),
        "magma_dim": (0.78, 0.16, 0.02, 1.0),
        "ochre_light": (0.58, 0.28, 0.14, 1.0),
        "ochre_dark": (0.34, 0.16, 0.09, 1.0),
        "mire_cap": (0.17, 0.18, 0.12, 1.0),
        "tar_slick": (0.03, 0.03, 0.035, 1.0),
        "cave_shadow": (0.025, 0.024, 0.028, 1.0),
        "void_black": (0.004, 0.004, 0.006, 1.0),
        "bone_aged": (0.68, 0.60, 0.45, 1.0),
        "ochre_mark": (0.76, 0.20, 0.08, 1.0),
    }
    for k, rgba in specs.items():
        m = make_flat_material(f"Mat_Cave_{k.title()}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if k == "magma_dim":
            bsdf.inputs["Emission Color"].default_value = (0.95, 0.18, 0.02, 1.0)
            bsdf.inputs["Emission Strength"].default_value = 0.85
        elif k == "tar_slick":
            bsdf.inputs["Roughness"].default_value = 0.25
        mats[k] = m


def _rock(pos, dims, mat, rot_xyz=(0.0, 0.0, 0.0), detail=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1 + detail, radius=1.0, location=pos)
    obj = bpy.context.active_object
    obj.scale = (dims[0] * 0.5, dims[1] * 0.5, dims[2] * 0.5)
    obj.rotation_euler = rot_xyz
    obj.data.materials.append(mat)
    return obj


def _stalactite(pos, radius: float, length: float, mat, up: bool = False):
    bpy.ops.mesh.primitive_cone_add(vertices=6, radius1=radius if not up else 0.04, radius2=0.04 if not up else radius, depth=length, location=pos)
    obj = bpy.context.active_object
    obj.data.materials.append(mat)
    return obj


def _curved_rib(start, mid, tip, radius: float, mat):
    return [
        timber(start, mid, radius, mat),
        timber(mid, tip, radius * 0.72, mat),
    ]


def _setup_eerie_dusk_lighting(ground_size: float = 70.0, bg_rgb=(0.14, 0.15, 0.17), ground_rgb=(0.21, 0.20, 0.18)):
    """Raking overcast dusk lighting so deep mouths read ominous and dark while outer rock facets pop."""
    scene = bpy.context.scene
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (*bg_rgb, 1.0)
        bg.inputs["Strength"].default_value = 0.48

    sun_data = bpy.data.lights.new("EerieSun", type="SUN")
    sun_data.energy = 2.35
    sun_data.color = (0.96, 0.90, 0.80)
    sun_obj = bpy.data.objects.new("EerieSun", sun_data)
    sun_obj.rotation_euler = (math.radians(64), math.radians(14), math.radians(-42))
    scene.collection.objects.link(sun_obj)

    fill_data = bpy.data.lights.new("EerieRim", type="SUN")
    fill_data.energy = 0.55
    fill_data.color = (0.62, 0.72, 0.86)
    fill_obj = bpy.data.objects.new("EerieRim", fill_data)
    fill_obj.rotation_euler = (math.radians(52), 0.0, math.radians(145))
    scene.collection.objects.link(fill_obj)

    bpy.ops.mesh.primitive_plane_add(size=ground_size, location=(0.0, 0.0, 0.0))
    ground = bpy.context.active_object
    ground.name = "GalleryGround"
    gmat = make_flat_material("Mat_EerieGround", (*ground_rgb, 1.0))
    ground.data.materials.append(gmat)


def _build_monumental_cave(variant: str, seed: int, mat_keys: tuple[str, ...], mats: dict, lod: bool = False):
    rng = random.Random(seed)
    k_light, k_dark, k_cap, k_extra = mat_keys
    m_pri = mats[k_light]
    m_drk = mats[k_dark]
    m_cap = mats[k_cap]
    m_ext = mats[k_extra]

    if lod:
        # Clean ~12m x 7m angular cliff silhouette preserving hollow mouth
        return [
            _rock((-3.6, 0.8, 2.5), (4.6, 5.8, 5.2), m_pri, (0.05, 0.1, 0.3)),
            _rock((3.6, 0.8, 2.5), (4.6, 5.8, 5.2), m_pri, (-0.05, -0.1, -0.3)),
            _rock((0.0, 1.4, 5.3), (8.6, 6.4, 3.8), m_cap, (0.08, 0.0, 0.1)),
            _rock((0.0, 3.8, 3.0), (8.2, 4.2, 6.2), m_drk, (0.0, 0.05, 0.0)),
            box_part((0.0, 1.5, 1.8), (3.4, 3.8, 3.6), mats["void_black"]),
        ]

    parts = []
    # 1. Left & Right Multi-Rock Cliff Buttresses (12 boulders per side -> 24 rocks)
    for sign in (-1.0, 1.0):
        buttress_specs = [
            # (x_base, y, z, sx, sy, sz, is_dark)
            (2.45, -1.8, 1.25, 2.2, 2.6, 2.7, True),
            (2.85, -0.4, 1.65, 2.6, 3.1, 3.4, False),
            (2.65, 1.4, 1.95, 2.7, 3.2, 3.9, True),
            (2.55, 3.1, 2.25, 2.8, 3.0, 4.5, False),
            (4.15, -1.0, 1.15, 2.9, 2.8, 2.4, False),
            (4.55, 0.7, 1.60, 3.2, 3.4, 3.3, True),
            (4.25, 2.5, 2.10, 3.4, 3.2, 4.2, False),
            (5.45, 0.2, 0.80, 2.5, 2.4, 1.6, False),
            (5.30, 1.9, 1.15, 2.8, 2.8, 2.3, True),
            (3.25, -2.9, 0.42, 1.9, 1.6, 0.9, False),  # foreground scree
            (1.95, -2.5, 0.36, 1.1, 1.2, 0.75, True),  # mouth threshold boulder
            (3.40, 0.2, 3.85, 2.9, 3.4, 2.3, False),   # upper shoulder boulder
        ]
        for bx, by, bz, sx, sy, sz, drk in buttress_specs:
            rx = sign * (bx + rng.uniform(-0.18, 0.18))
            ry = by + rng.uniform(-0.22, 0.22)
            rz = bz + rng.uniform(-0.12, 0.12)
            rot = (rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25), rng.uniform(-0.8, 0.8))
            mat_use = m_drk if drk else m_pri
            parts.append(_rock((rx, ry, rz), (sx, sy, sz), mat_use, rot, detail=rng.choice((0, 1))))

    # 2. Cantilevered Overhanging Brow & Stepped Cliff Crown (10 boulders spanning roof & peaks)
    brow_specs = [
        (-1.65, -2.05, 4.35, 3.1, 2.6, 2.0, m_drk),
        (1.65, -2.05, 4.40, 3.1, 2.6, 2.0, m_drk),
        (0.0, -2.25, 4.65, 3.5, 2.3, 1.85, m_pri),   # overhanging keystone brow
        (-2.2, -0.3, 5.05, 3.8, 3.4, 2.6, m_pri),
        (2.2, -0.3, 5.10, 3.8, 3.4, 2.6, m_pri),
        (0.0, 0.2, 5.45, 4.6, 3.6, 2.8, m_cap),      # crown ridge
        (-1.5, 2.1, 5.65, 4.2, 3.4, 3.2, m_cap),
        (1.6, 2.2, 5.85, 4.0, 3.4, 3.4, m_pri),
        (0.0, 1.6, 6.45, 3.6, 3.0, 2.5, m_cap),      # apex crag spire
        (0.0, -1.35, 3.72, 3.2, 1.6, 0.9, mats["cave_shadow"]),  # dark soffit under brow
    ]
    for bx, by, bz, sx, sy, sz, bmat in brow_specs:
        rot = (rng.uniform(-0.22, 0.22), rng.uniform(-0.22, 0.22), rng.uniform(-0.6, 0.6))
        parts.append(_rock((bx, by, bz), (sx, sy, sz), bmat, rot, detail=1))

    # 3. Recessed Enterable Tunnel Lining & Massive Rear Hill Mass (enclosing sky 100%, keeping x=-1.7..+1.7, z=0..3.4 clear)
    tunnel_specs = [
        (-2.05, 1.6, 1.75, 1.6, 4.6, 3.7, mats["cave_shadow"]),
        (2.05, 1.6, 1.75, 1.6, 4.6, 3.7, mats["cave_shadow"]),
        (0.0, 1.8, 4.05, 4.2, 4.8, 1.4, mats["cave_shadow"]),
        (-2.2, 4.6, 2.8, 4.2, 3.2, 5.6, m_drk),
        (2.2, 4.6, 2.8, 4.2, 3.2, 5.6, m_drk),
        (0.0, 5.2, 3.4, 5.8, 3.0, 6.8, m_drk),
        (0.0, 4.2, 5.4, 6.6, 3.2, 3.4, m_cap),
    ]
    for bx, by, bz, sx, sy, sz, tmat in tunnel_specs:
        parts.append(_rock((bx, by, bz), (sx, sy, sz), tmat, (0.05, -0.05, rng.uniform(-0.4, 0.4)), detail=0))

    # 4. Jagged Stalactites & Teeth Framing the Mouth Roof (z bottom stays >= 3.25m on sides, >= 3.4m center)
    stal_specs = [
        (-1.45, -2.25, 3.15, 0.34, 1.35),
        (-0.82, -2.42, 3.55, 0.28, 1.10),
        (-0.18, -2.55, 3.72, 0.22, 0.90),
        (0.52, -2.45, 3.65, 0.30, 1.05),
        (1.32, -2.20, 3.25, 0.36, 1.35),
        (-1.62, -0.60, 3.10, 0.26, 1.15),
        (1.62, -0.60, 3.15, 0.26, 1.15),
    ]
    for sx, sy, sz, rad, length in stal_specs:
        parts.append(_stalactite((sx, sy, sz), rad, length, m_drk, up=False))

    # 5. Eerie Mammoth-Rib Jaws, Scattered Threshold Skulls & Biome Storytelling
    # Giant curved mammoth ribs flanking entrance (x >= 1.75m so center 3.4m stays unobstructed)
    for sign in (-1.0, 1.0):
        for ry, rz_top, lean in [(-2.35, 3.05, 0.55), (-1.45, 3.30, 0.45), (-0.45, 3.35, 0.40)]:
            parts.extend(_curved_rib(
                (sign * 1.92, ry, 0.12),
                (sign * 2.28, ry, 1.78),
                (sign * (1.92 - lean), ry - 0.12, rz_top),
                0.13,
                mats["bone_aged"],
            ))
        # Scattered skulls & fallen bones beside threshold boulders
        parts.append(_rock((sign * 2.25, -3.05, 0.34), (0.58, 0.68, 0.48), mats["bone_aged"], (0.1, 0.2 * sign, 0.5 * sign), detail=1))
        parts.append(timber((sign * 2.55, -2.75, 0.10), (sign * 1.98, -3.55, 0.16), 0.06, mats["bone_aged"]))

    # Biome-specific eerie accents
    if variant == "temperate":
        # Gnarled hanging roots & mossy ledge boulders
        for rx in (-1.4, -0.5, 0.7, 1.5):
            parts.append(timber((rx, -2.65, 4.15), (rx + 0.12, -2.72, 2.85 if abs(rx) > 1.2 else 3.35), 0.065, m_ext))
    elif variant == "highland":
        # Tall crooked rune ward-stones flanking the outer mouth
        for sign in (-1.0, 1.0):
            parts.append(box_part((sign * 2.75, -3.15, 1.25), (0.52, 0.42, 2.55), m_ext, (0.08, -0.14 * sign, 0.25 * sign)))
            parts.append(box_part((sign * 2.58, -3.35, 1.45), (0.28, 0.08, 0.55), mats["ochre_mark"], (0.08, -0.14 * sign, 0.25 * sign)))
    elif variant == "volcanic":
        # Jagged obsidian spikes flanking mouth + ominous faint magma glow deep behind the portal floor
        for sx, sy, h in [(-2.6, -2.9, 2.1), (2.7, -2.8, 2.3), (-3.7, -2.2, 2.6), (3.8, -2.0, 2.4)]:
            parts.append(_stalactite((sx, sy, h * 0.5), 0.42, h, m_drk, up=True))
        parts.append(box_part((0.0, 3.8, 0.14), (2.4, 1.1, 0.08), m_ext))  # faint magma slit deep inside
    else:  # canyon_marsh
        # Painted ochre cliff warning glyphs + dark slick tar pools flanking entry + hanging swamp vines
        parts.append(box_part((-1.25, -3.05, 4.15), (0.95, 0.12, 0.72), mats["ochre_mark"]))
        parts.append(box_part((1.25, -3.05, 4.15), (0.95, 0.12, 0.72), mats["ochre_mark"]))
        parts.append(box_part((-2.55, -3.25, 0.04), (1.45, 1.75, 0.06), m_ext))
        parts.append(box_part((2.55, -3.25, 0.04), (1.45, 1.75, 0.06), m_ext))
        for rx in (-1.35, 1.35):
            parts.append(timber((rx, -2.75, 4.05), (rx * 1.05, -2.80, 2.85), 0.05, m_cap))

    # Flat dark rocky floor apron inside the open vestibule (z = 0.03m)
    parts.append(box_part((0.0, 1.2, 0.03), (3.8, 5.6, 0.06), mats["cave_shadow"]))
    return parts


def _export_and_render_variant(variant: str, label: str, seed: int, mat_keys: tuple[str, ...]) -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    name = f"bone_cave_{variant}_w4b"

    # 1. Export clean GLB with full Enterable-Ready Contract
    mats = reset()
    _add_cave_mats(mats)
    main_obj = join_and_rename(_build_monumental_cave(variant, seed, mat_keys, mats, lod=False), "Stage_Main")

    # InnerVoidOccluder at back of recessed vestibule (removable when inner cave phase attaches room)
    occl = box_part((0.0, 4.35, 1.95), (3.8, 0.18, 3.9), mats["void_black"])
    occl.name = "InnerVoidOccluder"

    # CavePortalAnchor Empty inside shadowed throat for future interior stitch
    anchor = bpy.data.objects.new("CavePortalAnchor", None)
    anchor.empty_display_type = "PLAIN_AXES"
    anchor.empty_display_size = 1.0
    anchor.location = Vector((0.0, 3.4, 0.0))
    bpy.context.scene.collection.objects.link(anchor)

    join_and_rename(_build_monumental_cave(variant, seed, mat_keys, mats, lod=True), "LOD_Far")

    # Split walkable colliders (center 3.4m W x 3.4m H vestibule stays completely open!)
    colliders = [
        ("Collider_Left-convcolonly", (-4.0, 1.2, 2.8), (4.4, 7.6, 5.6)),
        ("Collider_Right-convcolonly", (4.0, 1.2, 2.8), (4.4, 7.6, 5.6)),
        ("Collider_Roof-convcolonly", (0.0, 1.4, 5.2), (5.4, 7.2, 3.4)),
        ("Collider_Back-convcolonly", (0.0, 5.0, 2.4), (4.4, 1.4, 4.8)),
    ]
    for cname, cloc, csz in colliders:
        c = box_part(cloc, csz, mats["lime_dark"])
        c.name = cname

    export_gltf(glbs / f"{name}.glb", animated=False)

    # 2. Render Exterior 3/4, Low FPV Eerie Approach & Side (with 1:1 Crag-Born human at mouth)
    mats = reset()
    _add_cave_mats(mats)
    bru.setup_render(width=480, height=340, samples=14)
    _setup_eerie_dusk_lighting(ground_size=80.0)
    cam = bru.ensure_camera()
    join_and_rename(_build_monumental_cave(variant, seed, mat_keys, mats, lod=False), "Prev_Main")
    box_part((0.0, 4.35, 1.95), (3.8, 0.18, 3.9), mats["void_black"]).name = "Prev_Occluder"
    bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-1.45, -3.45, 0.0))

    bru.render_to_file(cam, (9.8, -12.8, 5.8), (0.0, -0.3, 2.45), raw / f"{name}_front34.png", lens=34.0)
    bru.render_to_file(cam, (0.45, -8.4, 1.65), (0.0, 1.5, 2.05), raw / f"{name}_fpv_entry.png", lens=28.0)
    bru.render_to_file(cam, (14.5, 0.2, 4.2), (0.0, 0.8, 2.75), raw / f"{name}_side.png", lens=36.0)

    # 3. Render LOD_Far check
    mats = reset()
    _add_cave_mats(mats)
    bru.setup_render(width=480, height=340, samples=14)
    _setup_eerie_dusk_lighting(ground_size=80.0)
    cam = bru.ensure_camera()
    join_and_rename(_build_monumental_cave(variant, seed, mat_keys, mats, lod=True), "Prev_LOD")
    bru.render_to_file(cam, (9.8, -12.8, 5.8), (0.0, -0.3, 2.45), raw / f"{name}_lod.png", lens=34.0)


def _render_scale_lineup() -> None:
    mats = reset()
    bru.setup_render(width=1120, height=380, samples=14)
    _setup_eerie_dusk_lighting(ground_size=140.0)
    cam = bru.ensure_camera()

    lineup = [
        ("assets/models/characters/lineages/crag_born/crag_born_broad.glb", -25.5, None),
        ("assets/models/wildlife/cave_bear.glb", -22.8, None),
        ("assets/models/wildlife/mammoth.glb", -19.2, None),
        ("captures/galleries/ga-wave4-caves-rev/glbs/bone_cave_temperate_w4b.glb", -10.5, ("Stage_Main", "InnerVoidOccluder")),
        ("captures/galleries/ga-wave4-caves-rev/glbs/bone_cave_highland_w4b.glb", 2.0, ("Stage_Main", "InnerVoidOccluder")),
        ("captures/galleries/ga-wave4-caves-rev/glbs/bone_cave_volcanic_w4b.glb", 14.5, ("Stage_Main", "InnerVoidOccluder")),
        ("captures/galleries/ga-wave4-caves-rev/glbs/bone_cave_canyon_marsh_w4b.glb", 27.0, ("Stage_Main", "InnerVoidOccluder")),
    ]
    for idx, (rel, xpos, keep) in enumerate(lineup):
        bru.import_glb_group(rel, f"Scale_{idx}", location=(xpos, 0.0, 0.0), keep_objects=keep)

    bru.render_to_file(cam, (0.5, -65.0, 13.0), (0.5, 0.0, 2.85), OUT_DIR / "raw" / "caves_v2_scale_lineup.png", lens=30.0)


def main() -> None:
    (OUT_DIR / "raw").mkdir(parents=True, exist_ok=True)
    (OUT_DIR / "glbs").mkdir(parents=True, exist_ok=True)
    for variant, label, seed, mat_keys in VARIANTS:
        _export_and_render_variant(variant, label, seed, mat_keys)
    _render_scale_lineup()
    print(f"Wave 4b Monumental Eerie Bone Caves (4 GLBs + 17 renders) written to {OUT_DIR}")


if __name__ == "__main__":
    main()
