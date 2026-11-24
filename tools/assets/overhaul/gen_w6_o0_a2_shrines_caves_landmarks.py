"""Wave 6 Phase O0 Contract Alignment — Batch A2 (28 GLBs):
  - 6 Shrines & Ritual Sites (bone_shrine_*, ritual_site_*): State_{Armed,Dormant,Spent}, cumulative TierMark_1..3 inside State_Armed, Interact, FX_Activate, Collider*-convcolonly, <= 3,000 tris
  - 4 Monumental Bone Caves (bone_cave_*): Stage_Main, CavePortalAnchor, InnerVoidOccluder, Interact, 4 split Collider_*-convcolonly, <= 3,000 tris
  - 8 Signature Landmarks (landmark_sig_*): Stage_Main + Collider(s)-convcolonly + Interact/FX_*, <= 6,000 tris
  - 2 Tier 1A Anchors (landmark_anchor_*): Antler Beacon & Obsidian Cache, <= 3,000 tris
  - 8 Category Landmarks (landmark_cat_*): Stage_Main + Interact + Collider-convcolonly, <= 3,000 tris

All exports use flat materials (0 embedded textures), no manual LOD_Far nodes,
and clean tint-substring hygiene (no accidental trim/faction/banner).

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w6_o0_a2_shrines_caves_landmarks.py
"""

from __future__ import annotations

import math
import random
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

from generate_examples import box_part, export_gltf, join_and_rename, reset, timber
from generate_village_building import make_flat_material
import gen_w4b_eerie_caves as w4b
import gen_w4c_eerie_shrines as w4c
import gen_w5_tier1_landmarks_and_anchors as w5_sig
import gen_w5_tier2_categories_rocks_plinths as w5_cat
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"


def _force_lowpoly_rock(pos, dims, mat, rot_xyz=(0.0, 0.0, 0.0), detail=0):
    """Force detail=0 (20 tris) icosphere boulders so complex monuments stay under O0 budgets."""
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1.0, location=pos)
    obj = bpy.context.active_object
    obj.scale = (dims[0] * 0.5, dims[1] * 0.5, dims[2] * 0.5)
    obj.rotation_euler = rot_xyz
    obj.data.materials.append(mat)
    return obj


def _make_empty(name: str, loc: tuple[float, float, float], parent=None) -> bpy.types.Object:
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "PLAIN_AXES"
    e.empty_display_size = 0.65
    e.location = Vector(loc)
    bpy.context.scene.collection.objects.link(e)
    if parent is not None:
        mw = e.matrix_world.copy()
        e.parent = parent
        bpy.context.view_layer.update()
        e.matrix_world = mw
    return e


def _build_shrine_tier_marks(armed_parent: bpy.types.Object, mats: dict, csize: tuple[float, float, float]) -> None:
    """Create cumulative TierMark_1..3 direct children under State_Armed."""
    hx = max(1.3, csize[0] * 0.42)
    hy = max(1.2, csize[1] * 0.38)
    top_z = max(2.8, csize[2] * 0.85)
    specs = [
        ("TierMark_1", [
            _force_lowpoly_rock((-hx, -hy, 0.45), (0.52, 0.46, 0.90), mats["slate_dark"], (0.08, -0.05, 0.3)),
            box_part((-hx, -hy - 0.16, 0.58), (0.20, 0.06, 0.44), mats["rune_glow"]),
        ]),
        ("TierMark_2", [
            _force_lowpoly_rock((hx, -hy, 0.48), (0.52, 0.46, 0.94), mats["slate_dark"], (0.08, 0.06, -0.3)),
            box_part((hx, -hy - 0.16, 0.60), (0.20, 0.06, 0.46), mats["rune_glow"]),
        ]),
        ("TierMark_3", [
            w4c._spire((0.0, 0.0, top_z + 0.35), 0.24, 0.72, mats["shrine_flame"], up=True),
            _force_lowpoly_rock((0.0, -hy * 0.85, 1.35), (0.36, 0.18, 0.36), mats["rune_glow"], (0.0, 0.0, 0.0)),
        ]),
    ]
    for tm_name, tm_parts in specs:
        obj = join_and_rename(tm_parts, tm_name)
        mw = obj.matrix_world.copy()
        obj.parent = armed_parent
        bpy.context.view_layer.update()
        obj.matrix_world = mw


def export_shrines(raw: Path, glbs: Path) -> None:
    shrine_defs = [
        ("bone_shrine_cairn", w4c._bone_ossuary_cairn, (4.8, 4.4, 4.2), False),
        ("bone_shrine_rib_arch", w4c._bone_rib_sanctum, (5.6, 4.4, 4.6), False),
        ("bone_shrine_skull_pole", w4c._bone_skull_spire, (4.4, 4.2, 5.0), False),
        ("ritual_site_ring", w4c._pagan_elder_ring, (6.2, 6.0, 4.1), True),
        ("ritual_site_hearth_monolith", w4c._pagan_crag_monolith, (5.0, 4.6, 4.8), False),
        ("ritual_site_timber_gate", w4c._pagan_ritual_gate, (5.6, 4.2, 4.6), True),
    ]
    for idx, (skey, fn, csize, split_col) in enumerate(shrine_defs):
        mats = reset()
        w4c._add_shrine_mats(mats)
        mats["trim"] = make_flat_material("Mat_RedHideBinding", (0.64, 0.16, 0.08, 1.0))
        armed_obj = None
        for st_n, st_a in (("State_Armed", "armed"), ("State_Dormant", "dormant"), ("State_Spent", "spent")):
            st_obj = join_and_rename(fn(st_a, mats, lod=False), st_n)
            if st_a == "armed":
                armed_obj = st_obj
                w4c._add_shrine_light(armed_obj, (0.0, -1.1, 1.65))
                _build_shrine_tier_marks(armed_obj, mats, csize)

        _make_empty("Interact", (0.0, -csize[1] * 0.45 - 0.55, 1.10))
        _make_empty("FX_Activate", (0.0, -0.65, 1.65))
        if split_col:
            hx = csize[0] * 0.36
            box_part((-hx, 0.0, csize[2] * 0.48), (csize[0] * 0.28, csize[1] * 0.85, csize[2] * 0.96), mats["lime_dark"]).name = "Collider_1-convcolonly"
            box_part((hx, 0.0, csize[2] * 0.48), (csize[0] * 0.28, csize[1] * 0.85, csize[2] * 0.96), mats["lime_dark"]).name = "Collider_2-convcolonly"
        else:
            box_part((0.0, 0.0, csize[2] * 0.5), csize, mats["lime_dark"]).name = "Collider_1-convcolonly"

        export_gltf(glbs / f"{skey}.glb", animated=False, lights=True)

        # Render Armed (with TierMark_1..3 & Crag-Born), Dormant, Spent for first 2 + all Armed overview
        if idx < 2:
            for sub, st_a, show_tiers in [("armed", "armed", True), ("dormant", "dormant", False), ("spent", "spent", False)]:
                mats = reset()
                w4c._add_shrine_mats(mats)
                bru.setup_render(width=460, height=340, samples=12)
                w4b._setup_eerie_dusk_lighting(ground_size=60.0)
                cam = bru.ensure_camera()
                st_o = join_and_rename(fn(st_a, mats, lod=False), f"Prev_{sub}")
                if show_tiers:
                    w4c._add_shrine_light(st_o, (0.0, -1.1, 1.65))
                    _build_shrine_tier_marks(st_o, mats, csize)
                bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.7, -2.55, 0.0))
                bru.render_to_file(cam, (6.4, -7.6, 4.4), (-0.2, 0.0, 1.65), raw / f"{skey}_{sub}.png", lens=34.0)
        else:
            mats = reset()
            w4c._add_shrine_mats(mats)
            bru.setup_render(width=460, height=340, samples=12)
            w4b._setup_eerie_dusk_lighting(ground_size=60.0)
            cam = bru.ensure_camera()
            st_o = join_and_rename(fn("armed", mats, lod=False), "Prev_Armed")
            w4c._add_shrine_light(st_o, (0.0, -1.1, 1.65))
            _build_shrine_tier_marks(st_o, mats, csize)
            bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.7, -2.55, 0.0))
            bru.render_to_file(cam, (6.4, -7.6, 4.4), (-0.2, 0.0, 1.65), raw / f"{skey}_armed.png", lens=34.0)


def export_caves(raw: Path, glbs: Path) -> None:
    for idx, (variant, _label, seed, mat_keys) in enumerate(w4b.VARIANTS):
        mats = reset()
        w4b._add_cave_mats(mats)
        join_and_rename(w4b._build_monumental_cave(variant, seed, mat_keys, mats, lod=False), "Stage_Main")
        box_part((0.0, 4.35, 1.95), (3.8, 0.18, 3.9), mats["void_black"]).name = "InnerVoidOccluder"
        _make_empty("CavePortalAnchor", (0.0, 3.4, 0.0))
        _make_empty("Interact", (0.0, -2.85, 1.15))
        for cname, cloc, csz in [
            ("Collider_Left-convcolonly", (-4.0, 1.2, 2.8), (4.4, 7.6, 5.6)),
            ("Collider_Right-convcolonly", (4.0, 1.2, 2.8), (4.4, 7.6, 5.6)),
            ("Collider_Roof-convcolonly", (0.0, 1.4, 5.2), (5.4, 7.2, 3.4)),
            ("Collider_Back-convcolonly", (0.0, 5.0, 2.4), (4.4, 1.4, 4.8)),
        ]:
            box_part(cloc, csz, mats["lime_dark"]).name = cname
        export_gltf(glbs / f"bone_cave_{variant}.glb", animated=False)

        mats = reset()
        w4b._add_cave_mats(mats)
        bru.setup_render(width=460, height=340, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=80.0)
        cam = bru.ensure_camera()
        join_and_rename(w4b._build_monumental_cave(variant, seed, mat_keys, mats, lod=False), "Prev_Cave")
        box_part((0.0, 4.35, 1.95), (3.8, 0.18, 3.9), mats["void_black"]).name = "Prev_Occ"
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-1.45, -3.45, 0.0))
        bru.render_to_file(cam, (9.8, -12.8, 5.8), (0.0, -0.3, 2.45), raw / f"bone_cave_{variant}.png", lens=34.0)


def _antler_beacon_clean(mats: dict):
    """Replace `mats['trim']` with `ochre_bright` so no non-faction material contains 'trim'."""
    old_trim = mats.get("trim")
    mats["trim"] = mats["ochre_bright"]
    parts = w5_sig._antler_beacon_w5(mats, lod=False)
    if old_trim is not None:
        mats["trim"] = old_trim
    return parts


def export_signatures_and_anchors(raw: Path, glbs: Path) -> None:
    sig_names = {
        "landmark_sig_twin_oak_ford_w5": "landmark_sig_twin_oak_ford",
        "landmark_sig_elder_megalith_w5": "landmark_sig_elder_megalith",
        "landmark_sig_skyspine_stones_w5": "landmark_sig_skyspine_stones",
        "landmark_sig_caldera_vent_w5": "landmark_sig_caldera_vent",
        "landmark_sig_whalebone_jetty_w5": "landmark_sig_whalebone_jetty",
        "landmark_sig_ochre_amphitheatre_w5": "landmark_sig_ochre_amphitheatre",
        "landmark_sig_mammoth_rib_pass_w5": "landmark_sig_mammoth_rib_pass",
        "landmark_sig_tarpit_graveyard_w5": "landmark_sig_tarpit_graveyard",
    }
    for old_key, fn, col_sz, split_walkable, lspec in w5_sig.SIG_SPECS:
        key = sig_names[old_key]
        mats = reset()
        w5_sig._add_mats(mats)
        main_obj = join_and_rename(fn(mats, lod=False), "Stage_Main")
        if lspec:
            w5_sig._pt_light(lspec[0], main_obj, lspec[1], lspec[2], energy=32.0, cutoff=7.0)
        _make_empty("Interact", (0.0, -col_sz[1] * 0.45 - 0.55, 1.1))
        if lspec:
            _make_empty("FX_Landmark", lspec[1])
        if split_walkable:
            box_part((-3.3, 0, col_sz[2] * 0.5), (2.4, col_sz[1], col_sz[2]), mats["lime_dark"]).name = "Collider_Left-convcolonly"
            box_part((3.3, 0, col_sz[2] * 0.5), (2.4, col_sz[1], col_sz[2]), mats["lime_dark"]).name = "Collider_Right-convcolonly"
        else:
            box_part((0, 0, col_sz[2] * 0.5), col_sz, mats["lime_dark"]).name = "Collider_1-convcolonly"
        export_gltf(glbs / f"{key}.glb", animated=False, lights=bool(lspec))

        mats = reset()
        w5_sig._add_mats(mats)
        bru.setup_render(width=440, height=320, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=75.0)
        cam = bru.ensure_camera()
        p = join_and_rename(fn(mats, lod=False), "Prev_Sig")
        if lspec:
            w5_sig._pt_light(lspec[0], p, lspec[1], lspec[2], energy=32.0, cutoff=7.0)
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-3.4, -3.2, 0.0))
        bru.render_to_file(cam, (9.4, -11.4, 5.4), (0.0, 0.0, 2.15), raw / f"{key}.png", lens=34.0)

    # Anchor 1: Antler Beacon
    mats = reset()
    w5_sig._add_mats(mats)
    st_b = join_and_rename(_antler_beacon_clean(mats), "Stage_Main")
    w5_sig._pt_light("BeaconLight", st_b, (0.0, -1.35, 1.05), (1.0, 0.50, 0.14), energy=26.0, cutoff=6.5)
    _make_empty("Interact", (0.0, -1.9, 1.05))
    _make_empty("FX_Activate", (0.0, -1.35, 1.05))
    box_part((0, 0, 2.2), (3.4, 3.2, 4.4), mats["lime_dark"]).name = "Collider_1-convcolonly"
    export_gltf(glbs / "landmark_anchor_antler_beacon.glb", animated=False, lights=True)

    # Anchor 2: Obsidian Cache (multi-state direct root children + Interact + FX_Activate)
    mats = reset()
    w5_sig._add_mats(mats)
    for st_n, st_a in (("State_Armed", "armed"), ("State_Dormant", "dormant"), ("State_Spent", "spent")):
        obj = join_and_rename(w5_sig._obsidian_cache_w5(st_a, mats, lod=False), st_n)
        if st_a == "armed":
            w5_sig._pt_light("CacheLight", obj, (0.0, 0.0, 1.65), (0.52, 0.24, 1.0), energy=30.0, cutoff=6.0)
    _make_empty("Interact", (0.0, -2.15, 1.05))
    _make_empty("FX_Activate", (0.0, 0.0, 1.55))
    box_part((0, 0, 1.35), (4.0, 3.8, 2.7), mats["basalt_dark"]).name = "Collider_1-convcolonly"
    export_gltf(glbs / "landmark_anchor_obsidian_cache.glb", animated=False, lights=True)

    for akey, fn in [("antler_beacon", _antler_beacon_clean), ("obsidian_cache", lambda m: w5_sig._obsidian_cache_w5("active", m, lod=False))]:
        mats = reset()
        w5_sig._add_mats(mats)
        bru.setup_render(width=440, height=320, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=60.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats), f"Prev_{akey}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.3, -2.0, 0.0))
        bru.render_to_file(cam, (6.0, -7.2, 3.8), (-0.2, 0.0, 1.55), raw / f"landmark_anchor_{akey}.png", lens=34.0)


def export_category_landmarks(raw: Path, glbs: Path) -> None:
    for old_name, fn, col_sz in w5_cat.CAT_SPECS:
        key = old_name.replace("_w5", "")
        mats = reset()
        w5_cat._add_mats(mats)
        mats["trim"] = make_flat_material("Mat_OchreStrap", (0.68, 0.22, 0.10, 1.0))
        join_and_rename(fn(mats, lod=False), "Stage_Main")
        _make_empty("Interact", (0.0, -col_sz[1] * 0.5 - 0.45, 0.95))
        box_part((0, 0, col_sz[2] * 0.5), col_sz, mats["slate_dark"]).name = "Collider_1-convcolonly"
        export_gltf(glbs / f"{key}.glb", animated=False)

        mats = reset()
        w5_cat._add_mats(mats)
        bru.setup_render(width=380, height=285, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=50.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats, lod=False), "Prev_Cat")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.1, -1.8, 0.0))
        bru.render_to_file(cam, (5.2, -6.2, 3.3), (-0.2, 0.0, 1.3), raw / f"{key}.png", lens=34.0)


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # Enforce low-poly flat-faceted boulders globally across imported W4/W5 helpers
    w4b._rock = _force_lowpoly_rock
    w4c._rock = _force_lowpoly_rock

    export_shrines(raw, glbs)
    export_caves(raw, glbs)
    export_signatures_and_anchors(raw, glbs)
    export_category_landmarks(raw, glbs)
    print(f"Wave 6 A2 (28 O0-aligned GLBs) written to {glbs}")


if __name__ == "__main__":
    main()
