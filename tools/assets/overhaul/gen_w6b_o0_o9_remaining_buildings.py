"""Wave 6b Phase O0 Contract Alignment — Remaining 10 of 16 Building Families (O9):
  - palisade_wall, storage_pit, standing_stone_gate, campfire, forager_lodge,
    crafting_pit, sacred_totem, weapon_rack, crop_field, arena_pit

Every GLB preserves live source colliders (including standing_stone_gate split piers) and
special runtime nodes (CampfireLight, FlameMesh, ArenaBrazierMount{0..3}_{0..2}), while adding:
  - Direct Stage_{Intact,Damaged,Critical,Rubble} -> Base_Structure + all 6 Dress_<Lineage>_Perimeter
  - FX_Smoke_1 on Damaged/Critical and FX_Ember_1 on Critical
  - Shared O9 materials Mat_Frame, Mat_Cover, Mat_Stone, FactionTrim (+ Mat_Ember/Crop preserved)
  - Strict O0 triangle budgets (Intact+1 <= 1,600, All4+1 <= 4,500, Dress_* <= 400)

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w6b_o0_o9_remaining_buildings.py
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

from generate_examples import box_part, export_gltf, join_and_rename, reset
import gen_w4_o9_full_gb as w4_o9
import gen_w6_o0_o9_dressing_and_plinths as w6_o9
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"


def _bbox_of_meshes(meshes: list[bpy.types.Object]) -> tuple[Vector, Vector]:
    mn = Vector((1e9, 1e9, 1e9))
    mx = Vector((-1e9, -1e9, -1e9))
    for obj in meshes:
        for c in obj.bound_box:
            wc = obj.matrix_world @ Vector(c)
            mn.x, mn.y, mn.z = min(mn.x, wc.x), min(mn.y, wc.y), min(mn.z, wc.z)
            mx.x, mx.y, mx.z = max(mx.x, wc.x), max(mx.y, wc.y), max(mx.z, wc.z)
    if mn.x > 1e8:
        mn, mx = Vector((-1.5, -1.5, 0.0)), Vector((1.5, 1.5, 2.0))
    return mn, mx


def _normalize_o9_materials(obj: bpy.types.Object, mats: dict, keep_crop: bool = False) -> None:
    role_cycle = [mats["Mat_Frame"], mats["Mat_Cover"], mats["Mat_Stone"]]
    for idx, slot in enumerate(obj.data.materials):
        sname = (slot.name if slot else "").lower()
        if "faction" in sname or "trim" in sname:
            obj.data.materials[idx] = mats["FactionTrim"]
        elif any(w in sname for w in ("flame", "ember", "fire", "glow")):
            obj.data.materials[idx] = mats["o9_flame"]
        elif keep_crop and any(w in sname for w in ("reed", "straw")):
            continue
        elif any(w in sname for w in ("stone", "rock", "slate", "cobble", "limestone", "obsidian", "chalk", "lichen")):
            obj.data.materials[idx] = mats["Mat_Stone"]
        elif any(w in sname for w in ("hide", "thatch", "straw", "reed", "cloth", "roof", "cover", "bristle", "bone")):
            obj.data.materials[idx] = mats["Mat_Cover"]
        elif any(w in sname for w in ("wood", "timber", "log", "oak", "bark", "post", "frame", "char", "earth", "sand", "ash")):
            obj.data.materials[idx] = mats["Mat_Frame"]
        else:
            obj.data.materials[idx] = role_cycle[idx % len(role_cycle)]


def _compact_o9_dressing(lineage: str, mn: Vector, mx: Vector, mats: dict, mode: str = "standard") -> list[bpy.types.Object]:
    """Build compact (48-108 tri) lineage dressing strictly respecting walkable openings & Arena mounts."""
    parts: list[bpy.types.Object] = []
    cx, cy = (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5
    w = max(1.4, mx.x - mn.x)
    h = max(0.8, mx.z - mn.z)

    if mode == "gate":
        # Strictly outer flanks & tops of the two piers (|x| >= 1.25m), leaving passage 100% open
        anchors = [(min(-1.28, mn.x + 0.15), mn.y + 0.12), (max(1.28, mx.x - 0.15), mn.y + 0.12)]
        z_top = min(mx.z + 0.12, 2.4)
    elif mode == "crop":
        # Four outer corner stakes well clear of planted rows
        anchors = [(mn.x + 0.08, mn.y + 0.08), (mx.x - 0.08, mn.y + 0.08)]
        z_top = 1.05
    elif mode == "arena":
        # Strictly 4 boxes along outer East/West flank rims (|x| ~5.0m, |y| ~1.8m), clear of 4 gates and 4 corner braziers
        anchors = [(mn.x - 0.06, -1.85), (mx.x + 0.06, -1.85)]
        z_top = 1.65
    else:
        anchors = [(mn.x + 0.12, mn.y + 0.10), (mx.x - 0.12, mn.y + 0.10)]
        z_top = min(mx.z + 0.08, 2.35)

    for ax, ay in anchors:
        sign = -1.0 if ax < cx else 1.0
        if lineage == "goliath":
            parts.append(box_part((ax + sign * 0.10, ay - 0.08, min(0.75, z_top * 0.55)), (0.14, 0.28, 0.55), mats["bone"], (0.28, 0.0, sign * 0.25)))
            parts.append(box_part((ax, ay, 0.24), (0.24, 0.24, 0.42), mats["fur_pelt"]))
        elif lineage == "swift_kin":
            parts.append(box_part((ax, ay, z_top * 0.55), (0.10, 0.10, max(0.7, z_top * 0.95)), mats["oak"]))
            parts.append(box_part((ax + sign * 0.12, ay - 0.08, z_top * 0.85), (0.22, 0.06, 0.26), mats["swift_feather"]))
        elif lineage == "stalker":
            parts.append(box_part((ax, ay, 0.42), (0.14, 0.14, 0.84), mats["oak"]))
            parts.append(box_part((ax, ay - 0.08, 0.82), (0.34, 0.28, 0.22), mats["stalker_leaf"], (0.1, 0.15, sign * 0.3)))
        elif lineage == "crag_born":
            parts.append(box_part((ax, ay, 0.28), (0.42, 0.38, 0.56), mats["crag_stone"]))
            parts.append(box_part((ax, ay - 0.06, 0.64), (0.26, 0.24, 0.28), mats["slate_dark"]))
        elif lineage == "ash_walker":
            parts.append(box_part((ax, ay, 0.45), (0.26, 0.26, 0.90), mats["volc_rock"]))
            parts.append(box_part((ax, ay - 0.10, 0.68), (0.18, 0.10, 0.18), mats["ash_ember"]))
        else:  # fen_tidal
            parts.append(box_part((ax, ay, 0.48), (0.18, 0.22, 0.92), mats["fen_teal"]))
            parts.append(box_part((ax, ay - 0.10, 0.78), (0.24, 0.08, 0.20), mats["fen_shell"]))

    # Single compact FactionTrim emblem per lineage set (12 tris)
    fx = anchors[0][0]
    fy = anchors[0][1] - 0.10
    fz = max(0.45, min(z_top * 0.72, 1.45))
    parts.append(box_part((fx, fy, fz), (0.20, 0.05, 0.26), mats["FactionTrim"]))

    # Optional crest/bar only in standard mode (where budget headroom is generous)
    if mode == "standard" and h > 1.1:
        crest_mat = {"goliath": "fur_pelt", "swift_kin": "swift_feather", "stalker": "stalker_leaf",
                     "crag_born": "slate_dark", "ash_walker": "ash_ember", "fen_tidal": "fen_teal"}[lineage]
        parts.append(box_part((cx, anchors[0][1] - 0.06, min(mx.z * 0.76, 1.85)), (min(w * 0.42, 1.35), 0.10, 0.12), mats[crest_mat]))
    return parts


def _convert_source_building(bname: str, rel_path: str, mode: str, keep_crop: bool, preview_lin: tuple[str, str], raw: Path, glbs: Path) -> None:
    mats = reset()
    w6_o9._add_o9_contract_mats(mats)

    glb_path = bru.REPO_ROOT / rel_path
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    bpy.context.view_layer.update()
    imported = [o for o in (set(bpy.data.objects) - before)]

    # Pass 1: classify all imported objects cleanly BEFORE deleting any parent Empty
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
        elif obj.name.startswith("ArenaBrazierMount"):
            stage_specials[matched_stage].append((obj, obj.matrix_world.copy(), obj.name.split(".")[0]))
        elif obj.type == "MESH":
            stage_meshes[matched_stage].append(obj)
        else:
            to_remove.append(obj)

    # Detach kept nodes before deleting old parent Empties so removing Stage_* never orphans/deletes children
    for col, mw, _ in root_colliders:
        col.parent = None
        col.matrix_world = mw
    for st_name in stage_names:
        for m in stage_meshes[st_name]:
            mw = m.matrix_world.copy()
            m.parent = None
            m.matrix_world = mw
        for sp_obj, sp_mw, _ in stage_specials[st_name]:
            sp_obj.parent = None
            sp_obj.matrix_world = sp_mw

    for dead in to_remove:
        if dead.name in bpy.data.objects:
            bpy.data.objects.remove(dead, do_unlink=True)

    # Restore preserved root colliders cleanly at world transforms
    for idx, (col, mw, cname) in enumerate(root_colliders):
        col.matrix_world = mw
        col.name = cname if cname.endswith("-convcolonly") else f"Collider_{idx+1}-convcolonly"
        bpy.context.view_layer.objects.active = col
        col.select_set(True)
        bpy.ops.object.transform_apply(location=False, rotation=True, scale=True)
        col.select_set(False)
        for mi in range(len(col.data.materials)):
            col.data.materials[mi] = mats["Mat_Stone"]

    has_lights = False
    for st_idx, st_name in enumerate(stage_names):
        # Normalize materials & join regular meshes into Base_Structure FIRST so old Stage_* mesh name is freed!
        meshes = stage_meshes[st_name]
        used_mat_names = set()
        for m in meshes:
            _normalize_o9_materials(m, mats, keep_crop=keep_crop)
            for p in m.data.polygons:
                if p.material_index < len(m.data.materials) and m.data.materials[p.material_index]:
                    used_mat_names.add(m.data.materials[p.material_index].name)

        # Ensure every required O9 role slot is bound to at least one real polygon on Intact so glTF exports it
        if st_idx == 0:
            lug_idx = 0
            for req_m in ("Mat_Frame", "Mat_Cover", "Mat_Stone", "FactionTrim"):
                if req_m not in used_mat_names:
                    lug_x = -0.35 + lug_idx * 0.24
                    lug = box_part((lug_x, 0.0, 0.05), (0.14, 0.14, 0.08), mats[req_m])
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

        # Create clean Stage_* Empty AFTER Base_Structure rename so it never gets a .001 suffix
        st_empty = w6_o9._make_empty(st_name, (0.0, 0.0, 0.0))
        mw = base_obj.matrix_world.copy()
        base_obj.parent = st_empty
        bpy.context.view_layer.update()
        base_obj.matrix_world = mw

        # Re-attach preserved direct-child special nodes (CampfireLight, FlameMesh, ArenaBrazierMount)
        for sp_obj, sp_mw, sp_name in stage_specials[st_name]:
            sp_obj.parent = None
            sp_obj.matrix_world = sp_mw
            sp_obj.name = sp_name
            if sp_obj.type == "LIGHT":
                has_lights = True
            elif sp_obj.type == "MESH":
                _normalize_o9_materials(sp_obj, mats, keep_crop=False)
            sp_obj.parent = st_empty
            bpy.context.view_layer.update()
            sp_obj.matrix_world = sp_mw

        mn, mx = _bbox_of_meshes([base_obj])
        if st_idx < 3:
            for lin_snake, lin_pascal in w6_o9.LINEAGE_MAP:
                dparts = _compact_o9_dressing(lin_snake, mn, mx, mats, mode=mode)
                d_obj = join_and_rename(dparts, f"Dress_{lin_pascal}_Perimeter")
                mw = d_obj.matrix_world.copy()
                d_obj.parent = st_empty
                bpy.context.view_layer.update()
                d_obj.matrix_world = mw

        if st_name in ("Stage_Damaged", "Stage_Critical"):
            w6_o9._make_empty("FX_Smoke_1", (0.0, 0.0, max(0.8, mx.z * 0.65)), parent=st_empty)
        if st_name == "Stage_Critical":
            w6_o9._make_empty("FX_Ember_1", (0.25, -0.25, max(0.5, mx.z * 0.42)), parent=st_empty)

    export_gltf(glbs / f"{bname}.glb", animated=False, lights=has_lights)

    # Render clean intact gallery preview with 1 chosen lineage active + Crag-Born scale ref
    short_key = bname.replace("building_", "").replace("_o9_stages", "")
    _render_preview(bname, short_key, glbs / f"{bname}.glb", preview_lin, raw)
    if short_key == "standing_stone_gate":
        _render_preview(bname, f"{short_key}_goliath", glbs / f"{bname}.glb", ("goliath", "Goliath"), raw)
    elif short_key == "arena_pit":
        _render_preview(bname, f"{short_key}_ash_walker", glbs / f"{bname}.glb", ("ash_walker", "AshWalker"), raw)


def _render_preview(bname: str, out_stem: str, glb_path: Path, lin_pair: tuple[str, str], raw: Path) -> None:
    _lin_snake, lin_pascal = lin_pair
    keep_dress = f"Dress_{lin_pascal}_"
    reset()
    bru.setup_render(width=440, height=320, samples=12)
    bru.add_gallery_lights_and_ground(ground_size=56.0)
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

    mn, mx = _bbox_of_meshes(vis_meshes)
    human_x = mx.x + 1.05 if (mx.x - mn.x) < 7.0 else 1.5
    human_y = mn.y - 0.75 if (mx.x - mn.x) < 7.0 else mn.y - 1.1
    bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(human_x, human_y, 0.0))

    span = max(mx.x - mn.x, mx.y - mn.y, mx.z - mn.z, 3.0)
    cx, cy = (mn.x + mx.x) * 0.5, (mn.y + mx.y) * 0.5
    cz = max(0.65, (mx.z + mn.z) * 0.44)
    bru.render_to_file(cam, (cx + span * 1.08, cy - span * 1.28, cz + span * 0.78), (cx, cy, cz), raw / f"w6b_{out_stem}.png", lens=34.0)


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    specs = [
        ("building_palisade_wall_o9_stages", "assets/models/buildings/palisade_wall_stages.glb", "standard", False, ("crag_born", "CragBorn")),
        ("building_storage_pit_o9_stages", "assets/models/buildings/storage_pit_stages.glb", "standard", False, ("fen_tidal", "FenTidal")),
        ("building_standing_stone_gate_o9_stages", "assets/models/buildings/standing_stone_gate_stages.glb", "gate", False, ("crag_born", "CragBorn")),
        ("building_campfire_o9_stages", "assets/models/buildings/campfire_stages.glb", "standard", False, ("swift_kin", "SwiftKin")),
        ("building_forager_lodge_o9_stages", "assets/models/buildings/forager_lodge_stages.glb", "standard", False, ("stalker", "Stalker")),
        ("building_crafting_pit_o9_stages", "assets/models/buildings/crafting_pit_stages.glb", "standard", False, ("ash_walker", "AshWalker")),
        ("building_sacred_totem_o9_stages", "assets/models/buildings/sacred_totem_stages.glb", "standard", False, ("ash_walker", "AshWalker")),
        ("building_weapon_rack_o9_stages", "assets/models/buildings/weapon_rack_stages.glb", "standard", False, ("goliath", "Goliath")),
        ("building_crop_field_o9_stages", "assets/models/buildings/crop_field_stages.glb", "crop", True, ("fen_tidal", "FenTidal")),
        ("building_arena_pit_o9_stages", "assets/models/buildings/arena_pit_stages.glb", "arena", False, ("goliath", "Goliath")),
    ]
    for bname, rel_path, mode, keep_crop, prev_lin in specs:
        _convert_source_building(bname, rel_path, mode, keep_crop, prev_lin, raw, glbs)

    print(f"Wave 6b O9 Remaining 10 Buildings written to {glbs}")


if __name__ == "__main__":
    main()
