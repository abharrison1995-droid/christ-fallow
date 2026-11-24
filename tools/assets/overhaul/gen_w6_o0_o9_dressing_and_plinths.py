"""Wave 6 Phase O0 Contract Alignment — Batch O9 (11 GLBs):
  - 6 Multi-Stage Dressed Buildings (*_o9_stages.glb), including 1.35x Sleeping Hut (~3.2m radius):
      * Direct root children: Stage_Intact, Stage_Damaged, Stage_Critical, Stage_Rubble, Collider_1-convcolonly
      * Inside each standing Stage_*: Base_Structure + all 6 Dress_<Lineage>_Perimeter (<Part> has NO underscores, <= 400 tris)
      * Inside Stage_Damaged / Stage_Critical: FX_Smoke_1 (+ FX_Ember_1 on Critical)
      * Shared base material slots: Mat_Frame, Mat_Cover, Mat_Stone, FactionTrim (+ light/flame)
      * Stage_Intact + 1 Lineage <= 1,600 tris; All 4 Stages + 1 Lineage <= 4,500 tris
  - 5 Multi-Rock Dry-Stone Plinths (plinth_*.glb):
      * detail=0 retaining boulders (~356 tris <= 1,600), Stage_Main + Collider_1-convcolonly

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w6_o0_o9_dressing_and_plinths.py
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

from generate_examples import box_part, export_gltf, join_and_rename, reset
from generate_village_building import make_flat_material
import gen_w4b_eerie_caves as w4b
import gen_w4_o9_full_gb as w4_o9
import gen_w5_tier2_categories_rocks_plinths as w5_cat
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"

LINEAGE_MAP = [
    ("goliath", "Goliath"),
    ("swift_kin", "SwiftKin"),
    ("stalker", "Stalker"),
    ("crag_born", "CragBorn"),
    ("ash_walker", "AshWalker"),
    ("fen_tidal", "FenTidal"),
]


def _force_lowpoly_rock(pos, dims, mat, rot_xyz=(0.0, 0.0, 0.0), detail=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1.0, location=pos)
    obj = bpy.context.active_object
    obj.scale = (dims[0] * 0.5, dims[1] * 0.5, dims[2] * 0.5)
    obj.rotation_euler = rot_xyz
    obj.data.materials.append(mat)
    return obj


def _make_empty(name: str, loc: tuple[float, float, float], parent=None) -> bpy.types.Object:
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "PLAIN_AXES"
    e.empty_display_size = 0.55
    e.location = Vector(loc)
    bpy.context.scene.collection.objects.link(e)
    if parent is not None:
        mw = e.matrix_world.copy()
        e.parent = parent
        bpy.context.view_layer.update()
        e.matrix_world = mw
    return e


def _add_o9_contract_mats(mats: dict) -> None:
    w4_o9._add_mats(mats)
    # Exact O0 contract shared material names + FactionTrim
    mats["Mat_Frame"] = make_flat_material("Mat_Frame", (0.34, 0.23, 0.14, 1.0))
    mats["Mat_Cover"] = make_flat_material("Mat_Cover", (0.58, 0.45, 0.28, 1.0))
    mats["Mat_Stone"] = make_flat_material("Mat_Stone", (0.42, 0.43, 0.41, 1.0))
    mats["FactionTrim"] = make_flat_material("FactionTrim", (0.76, 0.24, 0.12, 1.0))
    mats["o9_flame"] = make_flat_material("Mat_O9_Flame", (1.0, 0.54, 0.10, 1.0))
    bsdf = mats["o9_flame"].node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Emission Color"].default_value = (1.0, 0.52, 0.08, 1.0)
    bsdf.inputs["Emission Strength"].default_value = 2.0


def _import_stage_as_base_and_extras(
    rel_path: str,
    stage_name: str,
    stage_parent: bpy.types.Object,
    mats: dict,
    scale_factor: float = 1.0,
) -> tuple[Vector, Vector]:
    """Import stage_name meshes cleanly into Base_Structure under stage_parent, preserving O9 material slots."""
    glb_path = bru.REPO_ROOT / rel_path
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    imported = [o for o in (set(bpy.data.objects) - before)]

    meshes = []
    for obj in imported:
        names = w4_o9._ancestor_names(obj)
        is_col = any("collider" in n.lower() or "convcol" in n.lower() for n in names)
        in_stage = any(stage_name in n for n in names)
        if obj.type == "MESH" and in_stage and not is_col:
            obj.hide_render = False
            obj.hide_viewport = False
            meshes.append(obj)
        else:
            bpy.data.objects.remove(obj, do_unlink=True)

    if not meshes:
        box = box_part((0, 0, 1.0), (2.4, 2.4, 2.0), mats["Mat_Frame"])
        meshes = [box]

    # Normalize material names into Mat_Frame / Mat_Cover / Mat_Stone / FactionTrim / Flame
    for obj in meshes:
        role_cycle = [mats["Mat_Frame"], mats["Mat_Cover"], mats["Mat_Stone"]]
        for idx, slot in enumerate(obj.data.materials):
            sname = (slot.name if slot else "").lower()
            if "faction" in sname or "trim" in sname:
                obj.data.materials[idx] = mats["FactionTrim"]
            elif any(w in sname for w in ("flame", "ember", "fire", "glow")):
                obj.data.materials[idx] = mats["o9_flame"]
            elif any(w in sname for w in ("stone", "rock", "slate", "cobble")):
                obj.data.materials[idx] = mats["Mat_Stone"]
            elif any(w in sname for w in ("hide", "thatch", "straw", "reed", "cloth", "roof", "cover")):
                obj.data.materials[idx] = mats["Mat_Cover"]
            elif any(w in sname for w in ("wood", "timber", "log", "oak", "bark", "post", "frame")):
                obj.data.materials[idx] = mats["Mat_Frame"]
            else:
                obj.data.materials[idx] = role_cycle[idx % len(role_cycle)]

    # Clear parents & bake world transform + optional scale before joining under stage_parent
    bpy.ops.object.select_all(action="DESELECT")
    for obj in meshes:
        mw = obj.matrix_world.copy()
        obj.parent = None
        obj.matrix_world = mw
        if abs(scale_factor - 1.0) > 1e-4:
            obj.scale = Vector((obj.scale.x * scale_factor, obj.scale.y * scale_factor, obj.scale.z * scale_factor))
            obj.location = obj.location * scale_factor
        obj.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    base_obj = bpy.context.active_object
    base_obj.name = "Base_Structure"
    bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
    base_obj.select_set(False)

    # Guarantee Mat_Frame, Mat_Cover, Mat_Stone & FactionTrim exist on Base_Structure slots
    existing = {m.name for m in base_obj.data.materials if m}
    for req_m in ("Mat_Frame", "Mat_Cover", "Mat_Stone", "FactionTrim"):
        if req_m not in existing:
            base_obj.data.materials.append(mats[req_m])

    mw = base_obj.matrix_world.copy()
    base_obj.parent = stage_parent
    bpy.context.view_layer.update()
    base_obj.matrix_world = mw

    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for c in base_obj.bound_box:
        wc = base_obj.matrix_world @ Vector(c)
        mn.x, mn.y, mn.z = min(mn.x, wc.x), min(mn.y, wc.y), min(mn.z, wc.z)
        mx.x, mx.y, mx.z = max(mx.x, wc.x), max(mx.y, wc.y), max(mx.z, wc.z)
    return mn, mx


def export_o9_buildings(raw: Path, glbs: Path) -> None:
    buildings = [
        ("building_sleeping_hut_o9_stages", "assets/models/buildings/sleeping_hut_stages.glb", 1.35, False, None, False),
        ("building_watchtower_o9_stages", "assets/models/buildings/watchtower_stages.glb", 1.0, False, ("TowerBrazierLight", (0.0, 0.0, 2.75)), True),
        ("building_barracks_o9_stages", "assets/models/buildings/barracks_stages.glb", 1.0, False, None, False),
        ("building_shaman_shack_o9_stages", "assets/models/buildings/shaman_shack_stages.glb", 1.0, False, ("ShamanLight", (0.0, -0.6, 1.45)), False),
        ("building_animal_pen_o9_stages", "assets/models/buildings/animal_pen_stages.glb", 1.0, True, None, False),
        ("building_river_fish_weir_o9_stages", "assets/models/buildings/river_fish_weir_stages.glb", 1.0, False, None, False),
    ]

    for bname, rel_path, scale_f, walkable, light_spec, add_arrow in buildings:
        mats = reset()
        _add_o9_contract_mats(mats)
        intact_bounds = None

        for st_idx, st_name in enumerate(("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")):
            st_empty = _make_empty(st_name, (0.0, 0.0, 0.0))
            mn, mx = _import_stage_as_base_and_extras(rel_path, st_name, st_empty, mats, scale_factor=scale_f)
            if st_idx == 0:
                intact_bounds = (mn, mx)
            if st_idx < 3:
                for lin_snake, lin_pascal in LINEAGE_MAP:
                    dparts = w4_o9._perimeter_dressing(lin_snake, mn, mx, mats, walkable=walkable)
                    # Add tiny FactionTrim pennant on corner post so each lineage badge takes FactionTrim
                    dparts.append(box_part((mn.x + 0.16, mn.y + 0.06, min(mx.z, 2.2) * 0.68), (0.18, 0.04, 0.24), mats["FactionTrim"]))
                    d_obj = join_and_rename(dparts, f"Dress_{lin_pascal}_Perimeter")
                    mw = d_obj.matrix_world.copy()
                    d_obj.parent = st_empty
                    bpy.context.view_layer.update()
                    d_obj.matrix_world = mw

                if light_spec:
                    lname, lpos = light_spec
                    ld = bpy.data.lights.new(name=f"{lname}_{st_idx}", type="POINT")
                    ld.energy = 24.0 if st_idx == 0 else 14.0
                    ld.color = (1.0, 0.56, 0.16)
                    lo = bpy.data.objects.new(name=lname, object_data=ld)
                    lo.location = Vector(lpos)
                    bpy.context.scene.collection.objects.link(lo)
                    mw = lo.matrix_world.copy()
                    lo.parent = st_empty
                    bpy.context.view_layer.update()
                    lo.matrix_world = mw
                if add_arrow:
                    _make_empty("ArrowOrigin_Main", (0.0, 0.0, mx.z * 0.85), parent=st_empty)

            if st_name in ("Stage_Damaged", "Stage_Critical"):
                _make_empty("FX_Smoke_1", (0.0, 0.0, max(1.0, mx.z * 0.65)), parent=st_empty)
            if st_name == "Stage_Critical":
                _make_empty("FX_Ember_1", (0.35, -0.25, max(0.7, mx.z * 0.45)), parent=st_empty)

        mn, mx = intact_bounds
        sz = (max(1.5, mx.x - mn.x), max(1.5, mx.y - mn.y), max(1.5, mx.z - mn.z))
        ctr = ((mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5, sz[2] * 0.5)
        box_part(ctr, sz, mats["Mat_Stone"]).name = "Collider_1-convcolonly"
        export_gltf(glbs / f"{bname}.glb", animated=False, lights=bool(light_spec))

    # Render Sleeping Hut 1.35x + Outpost scale + 6 Lineage Dressed previews
    preview_cases = [
        ("building_sleeping_hut_135x_goliath", "assets/models/buildings/sleeping_hut_stages.glb", 1.35, "goliath", False),
        ("building_watchtower_crag_born", "assets/models/buildings/watchtower_stages.glb", 1.0, "crag_born", False),
        ("building_barracks_goliath", "assets/models/buildings/barracks_stages.glb", 1.0, "goliath", False),
        ("building_shaman_shack_ash_walker", "assets/models/buildings/shaman_shack_stages.glb", 1.0, "ash_walker", False),
        ("building_animal_pen_swift_kin", "assets/models/buildings/animal_pen_stages.glb", 1.0, "swift_kin", True),
        ("building_river_fish_weir_fen_tidal", "assets/models/buildings/river_fish_weir_stages.glb", 1.0, "fen_tidal", False),
    ]
    for pname, rel_path, sc, lin_snake, walkable in preview_cases:
        mats = reset()
        _add_o9_contract_mats(mats)
        bru.setup_render(width=420, height=315, samples=12)
        bru.add_gallery_lights_and_ground(ground_size=48.0)
        cam = bru.ensure_camera()
        root = _make_empty("Prev_Root", (0.0, 0.0, 0.0))
        mn, mx = _import_stage_as_base_and_extras(rel_path, "Stage_Intact", root, mats, scale_factor=sc)
        dparts = w4_o9._perimeter_dressing(lin_snake, mn, mx, mats, walkable=walkable)
        dparts.append(box_part((mn.x + 0.16, mn.y + 0.06, min(mx.z, 2.2) * 0.68), (0.18, 0.04, 0.24), mats["FactionTrim"]))
        join_and_rename(dparts, f"Prev_Dress_{lin_snake}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(mx.x + 1.1, mn.y - 0.6, 0.0))
        span = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z, 3.2)
        cx, cy = (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5
        cz = max(0.75, (mx.z + mn.z) * 0.45)
        bru.render_to_file(cam, (cx + span * 1.25, cy - span * 1.45, cz + span * 0.82), (cx, cy, cz), raw / f"{pname}.png", lens=34.0)


def export_o9_plinths(raw: Path, glbs: Path) -> None:
    specs = [
        ("plinth_small_2m4", 2.8, 2.8, False),
        ("plinth_medium_3m6", 4.0, 4.0, False),
        ("plinth_wide_4m8", 5.2, 4.6, False),
        ("plinth_tower_3m0", 3.4, 3.2, False),
        ("plinth_ring_walkable", 4.8, 4.8, True),
    ]
    for pname, w, d, ring in specs:
        mats = reset()
        w5_cat._add_mats(mats)
        join_and_rename(w5_cat._build_drystone_plinth(w, d, mats, walkable_ring=ring), "Stage_Main")
        box_part((0.0, -0.25, -0.48), (w, d + 0.9, 1.15), mats["slate_dark"]).name = "Collider_1-convcolonly"
        export_gltf(glbs / f"{pname}.glb", animated=False)

    # Render Plinth hero preview on 25-deg slope with 1.35x Sleeping Hut
    mats = reset()
    w5_cat._add_mats(mats)
    _add_o9_contract_mats(mats)
    bru.setup_render(width=460, height=340, samples=12)
    bru.add_gallery_lights_and_ground(ground_size=48.0)
    g = bpy.data.objects.get("GalleryGround")
    if g:
        g.rotation_euler = (0.0, math.radians(25), 0.0)
        g.location = (0.0, 0.0, -0.35)
    cam = bru.ensure_camera()
    join_and_rename(w5_cat._build_drystone_plinth(4.2, 4.2, mats, walkable_ring=False), "Prev_Plinth")
    root = _make_empty("Prev_Hut", (0.0, 0.0, 0.0))
    _import_stage_as_base_and_extras("assets/models/buildings/sleeping_hut_stages.glb", "Stage_Intact", root, mats, scale_factor=1.35)
    bru.render_to_file(cam, (6.4, -7.4, 3.8), (0.0, -0.2, 1.0), raw / "plinth_25deg_sleeping_hut_135x.png", lens=32.0)


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    w4b._rock = _force_lowpoly_rock
    export_o9_buildings(raw, glbs)
    export_o9_plinths(raw, glbs)
    print(f"Wave 6 O9 (11 O0-aligned GLBs: 6 buildings + 5 plinths) written to {glbs}")


if __name__ == "__main__":
    main()
