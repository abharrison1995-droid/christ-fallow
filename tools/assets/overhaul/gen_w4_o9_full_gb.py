"""Wave 4 Phase O9 (Full Gallery GB): 6 Modular Lineage Kits, 5 Terrain Plinths & All 17 Building Families.

Preserves O0/P24 contracts:
  - Dressing geometry lives INSIDE Stage_* nodes; silhouettes, walkable interiors, light/flame anchors & Collider-convcolonly stay intact.
  - Exports 17 GLBs:
      * 6 modular lineage dressing kit GLBs (kit_lineage_*_w4.glb)
      * 5 terrain foundation plinth + step GLBs (plinth_*_w4.glb)
      * 6 full 4-stage dressed building samples (gb_*_w4_stages.glb)
  - Renders all 17 live building families dressed, 5 regional material sets x 4 stages, and 15/25-deg slope plinth checks.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w4_o9_full_gb.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy
from mathutils import Matrix, Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, export_gltf, join_and_rename, reset, stone, timber
from generate_village_building import make_flat_material
import gen_w2_a5_a6_blockouts as w2_a5
import blender_render_utils as bru

O9_OUT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "o9"

LINEAGES = ("goliath", "swift_kin", "stalker", "crag_born", "ash_walker", "fen_tidal")
REG_MATS = ("timber", "stone", "hide", "reed", "volcanic_rock")

# All 17 Building Families -> (id, glb_rel_path, assigned_kit_for_sheet, walkable_interior)
FAMILIES_17 = [
    ("sleeping_hut", "assets/models/buildings/sleeping_hut_stages.glb", "goliath", False),
    ("palisade_wall", "assets/models/buildings/palisade_wall_stages.glb", "crag_born", False),
    ("storage_pit", "assets/models/buildings/storage_pit_stages.glb", "fen_tidal", False),
    ("watchtower", "assets/models/buildings/watchtower_stages.glb", "ash_walker", False),
    ("standing_stone_gate", "assets/models/buildings/standing_stone_gate_stages.glb", "crag_born", True),
    ("campfire", "assets/models/buildings/campfire_stages.glb", "swift_kin", False),
    ("forager_lodge", "assets/models/buildings/forager_lodge_stages.glb", "stalker", False),
    ("crafting_pit", "assets/models/buildings/crafting_pit_stages.glb", "crag_born", False),
    ("sacred_totem", "assets/models/buildings/sacred_totem_stages.glb", "ash_walker", False),
    ("shaman_shack", "assets/models/buildings/shaman_shack_stages.glb", "stalker", False),
    ("weapon_rack", "assets/models/buildings/weapon_rack_stages.glb", "swift_kin", False),
    ("barracks", "assets/models/buildings/barracks_stages.glb", "goliath", False),
    ("crop_field", "assets/models/buildings/crop_field_stages.glb", "fen_tidal", True),
    ("animal_pen", "assets/models/buildings/animal_pen_stages.glb", "swift_kin", True),
    ("river_fish_weir", "assets/models/buildings/river_fish_weir_stages.glb", "fen_tidal", False),
    ("arena_pit", "assets/models/buildings/arena_pit_stages.glb", "goliath", True),
    ("outpost_stockade", "captures/galleries/ga-wave2-blockout/a5/glbs/outpost_stockade_w2_stages.glb", "ash_walker", False),
]


def _add_mats(mats: dict) -> None:
    extra = {
        "fur_pelt": (0.38, 0.25, 0.14),
        "swift_feather": (0.85, 0.78, 0.62),
        "stalker_leaf": (0.16, 0.34, 0.18),
        "crag_stone": (0.48, 0.47, 0.44),
        "ash_ember": (0.94, 0.28, 0.05),
        "fen_shell": (0.76, 0.78, 0.72),
        "fen_teal": (0.16, 0.42, 0.36),
        "volc_rock": (0.16, 0.14, 0.15),
        "slate_dark": (0.28, 0.30, 0.33),
    }
    for k, rgb in extra.items():
        mats[k] = make_flat_material(f"Mat_O9_{k.title()}", (*rgb, 1.0))
    sh = mats["ash_ember"].node_tree.nodes.get("Principled BSDF")
    sh.inputs["Emission Color"].default_value = (1.0, 0.24, 0.03, 1.0)
    sh.inputs["Emission Strength"].default_value = 1.2


def _ancestor_names(obj: bpy.types.Object) -> list[str]:
    names = []
    cur = obj
    while cur is not None:
        names.append(cur.name)
        cur = cur.parent
    return names


def _reg_mat_pair(reg_mat: str, mats: dict):
    return {
        "timber": (mats["oak"], mats["bark"]),
        "stone": (mats["crag_stone"], mats["slate_dark"]),
        "hide": (mats["skin"], mats["fur_pelt"]),
        "reed": (mats["reed"], mats["straw"]),
        "volcanic_rock": (mats["volc_rock"], mats["char"]),
    }[reg_mat]


def import_building_stage(
    rel_path: str,
    group_name: str,
    stage_name: str = "Stage_Intact",
    location=(0.0, 0.0, 0.0),
    reg_mat: str | None = None,
    mats: dict | None = None,
) -> tuple[bpy.types.Object, tuple[Vector, Vector]]:
    """Import a stage GLB safely, isolating ONLY stage_name meshes (hiding Collider & other stages) & computing bounds."""
    glb_path = bru.REPO_ROOT / rel_path
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    imported = [o for o in (set(bpy.data.objects) - before)]

    parent = bpy.data.objects.new(group_name, None)
    bpy.context.scene.collection.objects.link(parent)
    parent.location = Vector(location)

    visible_meshes = []
    for obj in imported:
        names = _ancestor_names(obj)
        is_collider = any("collider" in n.lower() or "convcol" in n.lower() for n in names)
        in_stage = any(stage_name in n for n in names)
        if obj.type == "MESH":
            if in_stage and not is_collider:
                if obj.parent is None:
                    obj.parent = parent
                obj.hide_render = False
                obj.hide_viewport = False
                visible_meshes.append(obj)
                if reg_mat and mats:
                    wmat, rmat = _reg_mat_pair(reg_mat, mats)
                    for idx, slot in enumerate(obj.data.materials):
                        if slot and "FactionTrim" in slot.name:
                            continue
                        obj.data.materials[idx] = wmat if idx % 2 == 0 else rmat
            else:
                bpy.data.objects.remove(obj, do_unlink=True)
        else:
            # Remove unused non-stage empties/lights; keep active-stage hierarchy
            if in_stage and not is_collider:
                if obj.parent is None:
                    obj.parent = parent
            else:
                bpy.data.objects.remove(obj, do_unlink=True)

    bpy.context.view_layer.update()
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for obj in visible_meshes:
        mw = obj.matrix_world
        for corner in obj.bound_box:
            wc = mw @ Vector(corner)
            mn.x = min(mn.x, wc.x)
            mn.y = min(mn.y, wc.y)
            mn.z = min(mn.z, wc.z)
            mx.x = max(mx.x, wc.x)
            mx.y = max(mx.y, wc.y)
            mx.z = max(mx.z, wc.z)
    if mn.x > 1e8:
        mn, mx = Vector((-1.5, -1.5, 0.0)), Vector((1.5, 1.5, 2.0))
    return parent, (mn, mx)


def _perimeter_dressing(lineage: str, mn: Vector, mx: Vector, mats: dict, walkable: bool = False) -> list[bpy.types.Object]:
    """Attach lineage dressing strictly on perimeter corners & entry eaves inside Stage_*, preserving walkable interiors."""
    parts = []
    cx, cy = (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5
    w = max(1.6, mx.x - mn.x)
    d = max(1.6, mx.y - mn.y)
    h = max(0.8, mx.z - mn.z)
    lx = mn.x + 0.14
    rx = mx.x - 0.14
    fy = mn.y + 0.08  # -Y is front facing camera in gallery
    top_z = min(mx.z, 2.55 if walkable else mx.z + 0.12)

    if lineage == "goliath":
        for sx in (lx, rx):
            parts.append(timber((sx, fy, 0.05), (sx + (0.28 if sx > cx else -0.28), fy - 0.32, min(h, 1.55)), 0.08, mats["bone"]))
        if not walkable and h > 1.3:
            parts.append(box_part((cx, cy, top_z * 0.88), (w * 0.55, d * 0.36, 0.10), mats["fur_pelt"]))
    elif lineage == "swift_kin":
        for sx in (lx, rx):
            parts.append(timber((sx, fy, 0.1), (sx, fy, top_z + 0.55), 0.045, mats["oak"]))
            parts.append(box_part((sx, fy - 0.14, top_z + 0.38), (0.08, 0.38, 0.26), mats["swift_feather"]))
    elif lineage == "stalker":
        parts.append(timber((lx, fy, 0.05), (lx, fy, min(h + 0.6, 2.6)), 0.07, mats["stalker_leaf"]))
        for ox in (-w * 0.24, 0.0, w * 0.24):
            zpos = 0.72 if walkable else top_z * 0.92
            parts.append(stone((cx + ox, fy - 0.06, zpos), (w * 0.26, 0.34, 0.22), mats["stalker_leaf"], ox))
    elif lineage == "crag_born":
        parts.append(stone((cx, cy, 0.09), (w + 0.28, d + 0.28, 0.18), mats["crag_stone"]))
        for sx in (lx + 0.2, rx - 0.2):
            parts.append(stone((sx, fy - 0.06, min(h * 0.55, 1.15)), (0.42, 0.14, 0.42), mats["crag_stone"]))
    elif lineage == "ash_walker":
        for sx in (lx, rx):
            parts.append(stone((sx, fy, min(h * 0.65, 1.25)), (0.30, 0.30, 0.56), mats["volc_rock"]))
        parts.append(box_part((cx, fy - 0.08, min(h * 0.75, 1.45)), (w * 0.52, 0.08, 0.10), mats["ash_ember"]))
    else:  # fen_tidal
        parts.append(box_part((cx, fy - 0.08, min(h * 0.68, 1.35)), (w * 0.58, 0.12, 0.18), mats["fen_teal"]))
        for i in range(4):
            sx = mn.x + w * (0.22 + 0.18 * i)
            parts.append(stone((sx, fy - 0.12, min(h * 0.52, 1.05)), (0.14, 0.10, 0.14), mats["fen_shell"]))
    return parts


def _export_modular_kits(glbs: Path) -> None:
    """Export 6 modular kit GLBs (Kit_RoofTrim, Kit_EntryTotem, Kit_WallBadge, Kit_CornerBanner)."""
    mn, mx = Vector((-1.6, -1.6, 0.0)), Vector((1.6, 1.6, 2.2))
    for lin in LINEAGES:
        mats = reset()
        _add_mats(mats)
        parts = _perimeter_dressing(lin, mn, mx, mats, walkable=False)
        for idx, p in enumerate(parts):
            p.name = f"Kit_{lin}_{idx}"
        export_gltf(glbs / f"kit_lineage_{lin}_w4.glb", animated=False)


def _build_plinth(w: float, d: float, mats: dict, walkable_ring: bool = False) -> list[bpy.types.Object]:
    parts = [
        stone((0.0, 0.0, -0.58), (w, d, 1.25), mats["crag_stone"]),
        box_part((0.0, -d * 0.52 - 0.25, -0.18), (min(w * 0.5, 1.8), 0.55, 0.36), mats["slate_dark"]),
        box_part((0.0, -d * 0.52 - 0.72, -0.44), (min(w * 0.5, 1.8), 0.55, 0.36), mats["crag_stone"]),
    ]
    if walkable_ring:
        parts.append(box_part((0.0, 0.0, 0.04), (w * 0.88, d * 0.88, 0.08), mats["slate_dark"]))
    return parts


def _export_plinths(glbs: Path) -> None:
    specs = [
        ("plinth_small_2m4_w4", 2.8, 2.8, False),
        ("plinth_medium_3m6_w4", 4.0, 4.0, False),
        ("plinth_wide_4m8_w4", 5.2, 4.6, False),
        ("plinth_tower_3m0_w4", 3.4, 3.2, False),
        ("plinth_ring_walkable_w4", 4.8, 4.8, True),
    ]
    for name, w, d, ring in specs:
        mats = reset()
        _add_mats(mats)
        join_and_rename(_build_plinth(w, d, mats, walkable_ring=ring), "Stage_Main")
        c = box_part((0.0, -0.25, -0.48), (w, d + 0.9, 1.15), mats["stone"])
        c.name = "Collider-convcolonly"
        export_gltf(glbs / f"{name}.glb", animated=False)


def _export_6_dressed_building_samples(glbs: Path) -> None:
    """Export 6 full 4-stage dressed GLBs preserving O0 Stage_* + Collider + lights contracts."""
    samples = [
        ("gb_watchtower_crag_born_w4_stages", "assets/models/buildings/watchtower_stages.glb", "crag_born", False, ("TowerBrazierLight", (0.0, 0.0, 2.75))),
        ("gb_barracks_goliath_w4_stages", "assets/models/buildings/barracks_stages.glb", "goliath", False, None),
        ("gb_shaman_shack_ash_walker_w4_stages", "assets/models/buildings/shaman_shack_stages.glb", "ash_walker", False, ("ShamanLight", (0.0, -0.6, 1.45))),
        ("gb_forager_lodge_stalker_w4_stages", "assets/models/buildings/forager_lodge_stages.glb", "stalker", False, None),
        ("gb_animal_pen_swift_kin_w4_stages", "assets/models/buildings/animal_pen_stages.glb", "swift_kin", True, None),
        ("gb_river_fish_weir_fen_tidal_w4_stages", "assets/models/buildings/river_fish_weir_stages.glb", "fen_tidal", False, None),
    ]
    for out_name, rel_path, lin, walkable, light_spec in samples:
        mats = reset()
        _add_mats(mats)
        bounds_intact = None
        for idx, st_name in enumerate(("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")):
            parent, (mn, mx) = import_building_stage(rel_path, st_name, stage_name=st_name, mats=mats)
            if idx == 0:
                bounds_intact = (mn, mx)
            if idx < 3:
                dparts = _perimeter_dressing(lin, mn, mx, mats, walkable=walkable)
                d_obj = join_and_rename(dparts, f"Dressing_{lin}_{st_name}")
                d_obj.parent = parent
            if idx == 0 and light_spec:
                lname, lpos = light_spec
                ldata = bpy.data.lights.new(name=lname, type="POINT")
                ldata.energy = 24.0
                ldata.color = (1.0, 0.56, 0.16)
                lobj = bpy.data.objects.new(name=lname, object_data=ldata)
                lobj.parent = parent
                lobj.matrix_world = Matrix.Translation(Vector(lpos))
                bpy.context.scene.collection.objects.link(lobj)
        mn, mx = bounds_intact
        sz = (max(1.5, mx.x - mn.x), max(1.5, mx.y - mn.y), max(1.5, mx.z - mn.z))
        ctr = ((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, sz[2] * 0.5)
        col = box_part(ctr, sz, mats["stone"])
        col.name = "Collider-convcolonly"
        export_gltf(glbs / f"{out_name}.glb", animated=False)


def main() -> None:
    raw, glbs = O9_OUT / "raw", O9_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    _export_modular_kits(glbs)
    _export_plinths(glbs)
    _export_6_dressed_building_samples(glbs)

    # 1. Render All 17 Building Families Dressed in Their Matching Lineage Kit
    for fid, rel_path, kit, walkable in FAMILIES_17:
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=380, height=285, samples=12)
        bru.add_gallery_lights_and_ground(ground_size=40.0)
        cam = bru.ensure_camera()
        _, (mn, mx) = import_building_stage(rel_path, f"Fam_{fid}", stage_name="Stage_Intact")
        d_obj = join_and_rename(_perimeter_dressing(kit, mn, mx, mats, walkable=walkable), f"Dress_{fid}")
        span = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z, 2.8)
        cx, cy = (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5
        cz = max(0.75, (mx.z + mn.z) * 0.48)
        bru.render_to_file(cam, (cx + span * 1.15, cy - span * 1.35, cz + span * 0.78), (cx, cy, cz), raw / f"fam17_{fid}.png", lens=36.0)

    # 2. Render 5 Regional Materials across Watchtower, Barracks, Forager Lodge, Storage Pit, Shaman Shack
    mat_arch = [
        ("watchtower", "assets/models/buildings/watchtower_stages.glb", "timber"),
        ("barracks", "assets/models/buildings/barracks_stages.glb", "stone"),
        ("forager_lodge", "assets/models/buildings/forager_lodge_stages.glb", "hide"),
        ("storage_pit", "assets/models/buildings/storage_pit_stages.glb", "reed"),
        ("shaman_shack", "assets/models/buildings/shaman_shack_stages.glb", "volcanic_rock"),
    ]
    for fid, rel_path, rmat in mat_arch:
        for st_idx, st_name in enumerate(("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")):
            mats = reset()
            _add_mats(mats)
            bru.setup_render(width=360, height=270, samples=12)
            bru.add_gallery_lights_and_ground(ground_size=40.0)
            cam = bru.ensure_camera()
            _, (mn, mx) = import_building_stage(rel_path, f"Mat_{fid}_{st_idx}", stage_name=st_name, reg_mat=rmat, mats=mats)
            span = max(mx.x - mn.x, mx.y - mn.y, 3.2)
            cx, cy = (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5
            cz = max(0.65, (mx.z + mn.z) * 0.45)
            bru.render_to_file(cam, (cx + span * 1.15, cy - span * 1.32, cz + span * 0.85), (cx, cy, cz), raw / f"mat_{fid}_{rmat}_s{st_idx}.png", lens=36.0)

    # 3. Render Slope Plinth Checks on 15-deg & 25-deg Slopes across Small, Tower, Wide, Walkable
    slope_cases = [
        ("plinth_15_small", "assets/models/buildings/sleeping_hut_stages.glb", 2.8, 2.8, False, 15),
        ("plinth_25_tower", "assets/models/buildings/watchtower_stages.glb", 3.4, 3.2, False, 25),
        ("plinth_15_wide", "assets/models/buildings/barracks_stages.glb", 5.2, 4.6, False, 15),
        ("plinth_25_walkable", "assets/models/buildings/animal_pen_stages.glb", 4.8, 4.8, True, 25),
    ]
    for cname, rel_path, pw, pd, ring, deg in slope_cases:
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=460, height=340, samples=12)
        bru.add_gallery_lights_and_ground(ground_size=48.0)
        g = bpy.data.objects.get("GalleryGround")
        if g:
            g.rotation_euler = (0.0, math.radians(deg), 0.0)
            g.location = (0.0, 0.0, -0.35)
        cam = bru.ensure_camera()
        _, (mn, mx) = import_building_stage(rel_path, f"Slope_{cname}", stage_name="Stage_Intact")
        join_and_rename(_build_plinth(pw, pd, mats, walkable_ring=ring), "SlopePlinth")
        span = max(pw, pd, mx.z - mn.z, 3.2)
        bru.render_to_file(cam, (span * 1.65, -span * 1.90, span * 0.95), (0.0, -0.3, 0.95), raw / f"{cname}.png", lens=32.0)

    print(f"Wave 4 O9 Full GB (17 GLBs + 41 renders) written to {O9_OUT}")


if __name__ == "__main__":
    main()
