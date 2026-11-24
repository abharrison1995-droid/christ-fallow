"""Wave 7B — Handcrafted O9 Lineage Dressing Polish for 14 Headroom-Rich Buildings.

Replaces the compact placeholder boxes on all 14 headroom-rich building families with the
richer, silhouette-hugging prehistoric kits in o9_lineage_kits.py while preserving 100% of
O0 Step 5 contracts:
  - 1.35x Sleeping Hut (~3.2m r) conical skirt saddle (zero floating roof box!)
  - Live colliders (including Standing-Stone Gate split piers & |x| >= 1.25m gap clearance)
  - TowerBrazierLight + ArrowOrigin, ShamanLight, CampfireLight + FlameMesh
  - FX_Smoke_1 & FX_Ember_1, Mat_Frame / Mat_Cover / Mat_Stone / FactionTrim

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w7b_o9_handcrafted_polish.py
"""

from __future__ import annotations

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

from generate_examples import box_part, export_gltf, join_and_rename, reset
import gen_w4_o9_full_gb as w4_o9
import gen_w6_o0_o9_dressing_and_plinths as w6_o9
import gen_w6b_o0_o9_remaining_buildings as w6b_o9
import o9_lineage_kits as okits
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"


def _export_w7b_building(
    bname: str,
    rel_path: str,
    scale_f: float,
    shape: str,
    special_cfg: tuple | None,
    preview_lineages: list[tuple[str, str]],
    raw: Path,
    glbs: Path,
) -> None:
    mats = reset()
    w6_o9._add_o9_contract_mats(mats)

    glb_path = bru.REPO_ROOT / rel_path
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    bpy.context.view_layer.update()
    imported = [o for o in (set(bpy.data.objects) - before)]

    stage_names = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
    stage_meshes: dict[str, list[bpy.types.Object]] = {s: [] for s in stage_names}
    stage_specials: dict[str, list[tuple[bpy.types.Object, object, str]]] = {s: [] for s in stage_names}
    root_colliders: list[tuple[bpy.types.Object, object, str]] = []
    to_remove: list[bpy.types.Object] = []

    for obj in imported:
        anc = w4_o9._ancestor_names(obj)
        if obj.type == "MESH" and ("collider" in obj.name.lower() or "convcol" in obj.name.lower()):
            root_colliders.append((obj, obj.matrix_world.copy(), obj.name.split(".")[0]))
            continue
        matched_stage = next((s for s in stage_names if s in anc), None)
        if matched_stage is None:
            to_remove.append(obj)
            continue
        if obj.name.startswith("CampfireLight") and obj.type == "LIGHT":
            stage_specials[matched_stage].append((obj, obj.matrix_world.copy(), f"CampfireLight_{matched_stage[6:]}"))
        elif obj.name.startswith("FlameMesh") and obj.type == "MESH":
            stage_specials[matched_stage].append((obj, obj.matrix_world.copy(), f"FlameMesh_{matched_stage[6:]}"))
        elif obj.type == "MESH":
            stage_meshes[matched_stage].append(obj)
        else:
            to_remove.append(obj)

    for col, mw, _ in root_colliders:
        col.parent = None
        col.matrix_world = mw
    for st_name in stage_names:
        for m in stage_meshes[st_name]:
            mw = m.matrix_world.copy()
            m.parent = None
            m.matrix_world = mw
            if abs(scale_f - 1.0) > 1e-4:
                m.scale = Vector((m.scale.x * scale_f, m.scale.y * scale_f, m.scale.z * scale_f))
                m.location = m.location * scale_f
        for sp_obj, sp_mw, _ in stage_specials[st_name]:
            sp_obj.parent = None
            sp_obj.matrix_world = sp_mw

    for dead in to_remove:
        if dead.name in bpy.data.objects:
            bpy.data.objects.remove(dead, do_unlink=True)

    for idx, (col, mw, cname) in enumerate(root_colliders):
        col.matrix_world = mw
        if abs(scale_f - 1.0) > 1e-4:
            col.scale = Vector((col.scale.x * scale_f, col.scale.y * scale_f, col.scale.z * scale_f))
            col.location = col.location * scale_f
        col.name = cname if cname.endswith("-convcolonly") else f"Collider_{idx+1}-convcolonly"
        bpy.context.view_layer.objects.active = col
        col.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        col.select_set(False)
        for mi in range(len(col.data.materials)):
            col.data.materials[mi] = mats["Mat_Stone"]

    has_lights = False
    for st_idx, st_name in enumerate(stage_names):
        meshes = stage_meshes[st_name]
        used_mat_names = set()
        for m in meshes:
            w6b_o9._normalize_o9_materials(m, mats, keep_crop=False)
            for p in m.data.polygons:
                if p.material_index < len(m.data.materials) and m.data.materials[p.material_index]:
                    used_mat_names.add(m.data.materials[p.material_index].name)

        if st_idx == 0:
            lug_idx = 0
            for req_m in ("Mat_Frame", "Mat_Cover", "Mat_Stone", "FactionTrim"):
                if req_m not in used_mat_names:
                    lug = box_part((-0.32 + lug_idx * 0.22, 0.0, 0.05), (0.14, 0.14, 0.08), mats[req_m])
                    meshes.append(lug)
                    lug_idx += 1

        bpy.ops.object.select_all(action="DESELECT")
        for m in meshes:
            m.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        if len(meshes) > 1:
            bpy.ops.object.join()
        base_obj = bpy.context.active_object
        base_obj.name = "Base_Structure"
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        base_obj.select_set(False)

        st_empty = w6_o9._make_empty(st_name, (0.0, 0.0, 0.0))
        mw = base_obj.matrix_world.copy()
        base_obj.parent = st_empty
        bpy.context.view_layer.update()
        base_obj.matrix_world = mw

        for sp_obj, sp_mw, sp_name in stage_specials[st_name]:
            sp_obj.parent = None
            sp_obj.matrix_world = sp_mw
            sp_obj.name = sp_name
            if sp_obj.type == "LIGHT":
                has_lights = True
            elif sp_obj.type == "MESH":
                w6b_o9._normalize_o9_materials(sp_obj, mats, keep_crop=False)
            sp_obj.parent = st_empty
            bpy.context.view_layer.update()
            sp_obj.matrix_world = sp_mw

        mn, mx = w6b_o9._bbox_of_meshes([base_obj])
        if st_idx < 3:
            for lin_snake, lin_pascal in w6_o9.LINEAGE_MAP:
                dparts = okits.build_handcrafted_dressing(lin_snake, mn, mx, mats, shape=shape)
                d_obj = join_and_rename(dparts, f"Dress_{lin_pascal}_Perimeter")
                mw = d_obj.matrix_world.copy()
                d_obj.parent = st_empty
                bpy.context.view_layer.update()
                d_obj.matrix_world = mw

            if special_cfg:
                lspec, add_arrow = special_cfg
                if lspec:
                    has_lights = True
                    lname, lpos = lspec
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
                    w6_o9._make_empty("ArrowOrigin_Main", (0.0, 0.0, mx.z * 0.85), parent=st_empty)

        if st_name in ("Stage_Damaged", "Stage_Critical"):
            w6_o9._make_empty("FX_Smoke_1", (0.0, 0.0, max(0.8, mx.z * 0.65)), parent=st_empty)
        if st_name == "Stage_Critical":
            w6_o9._make_empty("FX_Ember_1", (0.25, -0.25, max(0.5, mx.z * 0.42)), parent=st_empty)

    out_glb = glbs / f"{bname}.glb"
    export_gltf(out_glb, animated=False, lights=has_lights)

    short_key = bname.replace("building_", "").replace("_o9_stages", "")
    for lin_pair in preview_lineages:
        suf = f"hut_{lin_pair[0]}" if short_key == "sleeping_hut" else f"w7b_{short_key}"
        _render_w7b_preview(out_glb, suf, lin_pair, raw)


def _render_w7b_preview(glb_path: Path, out_stem: str, lin_pair: tuple[str, str], raw: Path) -> None:
    _lin_snake, lin_pascal = lin_pair
    keep_dress = f"Dress_{lin_pascal}_"
    reset()
    bru.setup_render(width=440, height=320, samples=12)
    bru.add_gallery_lights_and_ground(ground_size=48.0)
    cam = bru.ensure_camera()

    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    bpy.context.view_layer.update()
    imported = [o for o in (set(bpy.data.objects) - before)]

    vis_meshes = []
    for obj in imported:
        anc = w4_o9._ancestor_names(obj)
        in_intact = "Stage_Intact" in anc
        is_col = "collider" in obj.name.lower() or "convcol" in obj.name.lower()
        is_other_dress = any(n.startswith("Dress_") and not n.startswith(keep_dress) for n in anc)
        if is_col or not in_intact or is_other_dress:
            bpy.data.objects.remove(obj, do_unlink=True)
        elif obj.type == "MESH":
            vis_meshes.append(obj)

    mn, mx = w6b_o9._bbox_of_meshes(vis_meshes)
    bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(mx.x + 1.0, mn.y - 0.7, 0.0))

    span = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z, 3.0)
    cx, cy = (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5
    cz = max(0.65, (mx.z + mn.z) * 0.44)
    bru.render_to_file(cam, (cx + span * 1.12, cy - span * 1.32, cz + span * 0.80), (cx, cy, cz), raw / f"{out_stem}.png", lens=34.0)


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    all_6 = [("goliath", "Goliath"), ("swift_kin", "SwiftKin"), ("stalker", "Stalker"),
             ("crag_born", "CragBorn"), ("ash_walker", "AshWalker"), ("fen_tidal", "FenTidal")]

    specs = [
        ("building_sleeping_hut_o9_stages", "assets/models/buildings/sleeping_hut_stages.glb", 1.35, "conical_hut", None, all_6),
        ("building_watchtower_o9_stages", "assets/models/buildings/watchtower_stages.glb", 1.0, "tall_tower", (("TowerBrazierLight", (0.0, 0.0, 2.75)), True), [("crag_born", "CragBorn")]),
        ("building_barracks_o9_stages", "assets/models/buildings/barracks_stages.glb", 1.0, "wide_hall", None, [("goliath", "Goliath")]),
        ("building_shaman_shack_o9_stages", "assets/models/buildings/shaman_shack_stages.glb", 1.0, "open_shack", (("ShamanLight", (0.0, -0.6, 1.45)), False), [("ash_walker", "AshWalker")]),
        ("building_animal_pen_o9_stages", "assets/models/buildings/animal_pen_stages.glb", 1.0, "walkable_pen", None, [("swift_kin", "SwiftKin")]),
        ("building_river_fish_weir_o9_stages", "assets/models/buildings/river_fish_weir_stages.glb", 1.0, "weir_dock", None, [("fen_tidal", "FenTidal")]),
        ("building_palisade_wall_o9_stages", "assets/models/buildings/palisade_wall_stages.glb", 1.0, "wall_line", None, [("crag_born", "CragBorn")]),
        ("building_storage_pit_o9_stages", "assets/models/buildings/storage_pit_stages.glb", 1.0, "wide_hall", None, [("fen_tidal", "FenTidal")]),
        ("building_standing_stone_gate_o9_stages", "assets/models/buildings/standing_stone_gate_stages.glb", 1.0, "split_gate", None, [("goliath", "Goliath")]),
        ("building_campfire_o9_stages", "assets/models/buildings/campfire_stages.glb", 1.0, "hearth_ring", None, [("swift_kin", "SwiftKin")]),
        ("building_forager_lodge_o9_stages", "assets/models/buildings/forager_lodge_stages.glb", 1.0, "open_shack", None, [("stalker", "Stalker")]),
        ("building_crafting_pit_o9_stages", "assets/models/buildings/crafting_pit_stages.glb", 1.0, "open_shack", None, [("ash_walker", "AshWalker")]),
        ("building_sacred_totem_o9_stages", "assets/models/buildings/sacred_totem_stages.glb", 1.0, "totem_post", None, [("ash_walker", "AshWalker")]),
        ("building_weapon_rack_o9_stages", "assets/models/buildings/weapon_rack_stages.glb", 1.0, "rack_bench", None, [("goliath", "Goliath")]),
    ]
    for bname, rel_path, sc, shape, sp_cfg, prev_lins in specs:
        _export_w7b_building(bname, rel_path, sc, shape, sp_cfg, prev_lins, raw, glbs)

    print(f"Wave 7B (14 handcrafted O9 dressed buildings + 6-lineage Hut study) written to {glbs}")


if __name__ == "__main__":
    main()
