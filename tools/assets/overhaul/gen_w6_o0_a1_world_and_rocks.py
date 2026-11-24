"""Wave 6 Phase O0 Contract Alignment — Batch A1 (12 GLBs):
  - landmark_volcano_massif.glb : Flat 5-band volcanic strata materials (0 embedded textures, <= 6,000 tris)
  - world_shallows_ford.glb     : Split walkable bank colliders (<= 3,000 tris)
  - world_waterfall_cascade.glb : Gorge cascade + FX_Splash + Collider (<= 3,000 tris)
  - world_lava_caldera.glb      : Caldera pool + FX_Heat + Collider (<= 3,000 tris)
  - 8x rock_outcrop_<biome>.glb : 11 interlocking detail=0 boulders (220 tris visual, <= 250 tris budget)

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w6_o0_a1_world_and_rocks.py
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

from generate_examples import box_part, export_gltf, join_and_rename, reset, timber
from generate_village_building import make_flat_material
import gen_w4b_eerie_caves as w4b
import gen_w4c_eerie_shrines as w4c
import gen_w5_tier1_landmarks_and_anchors as w5_sig
import gen_w5_tier1_world_features as w5_world
import gen_w5_tier2_categories_rocks_plinths as w5_cat
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"


def _force_lowpoly_rock(pos, dims, mat, rot_xyz=(0.0, 0.0, 0.0), detail=0):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1.0, location=pos)
    obj = bpy.context.active_object
    obj.scale = (dims[0] * 0.5, dims[1] * 0.5, dims[2] * 0.5)
    obj.rotation_euler = rot_xyz
    obj.data.materials.append(mat)
    return obj


def _make_empty(name: str, loc: tuple[float, float, float]) -> bpy.types.Object:
    e = bpy.data.objects.new(name, None)
    e.empty_display_type = "PLAIN_AXES"
    e.empty_display_size = 0.65
    e.location = Vector(loc)
    bpy.context.scene.collection.objects.link(e)
    return e


def _add_flat_volcano_mats(mats: dict) -> list:
    w5_world._add_mats(mats)
    band_specs = [
        ("volc_scoria_base", (0.11, 0.09, 0.10, 1.0)),
        ("volc_dark_basalt", (0.06, 0.05, 0.065, 1.0)),
        ("volc_warm_ash", (0.27, 0.22, 0.20, 1.0)),
        ("volc_iron_band", (0.22, 0.12, 0.09, 1.0)),
        ("volc_cinder_lip", (0.16, 0.14, 0.15, 1.0)),
    ]
    band_mats = []
    for k, rgba in band_specs:
        m = make_flat_material(f"Mat_{k.title()}", rgba)
        mats[k] = m
        band_mats.append(m)
    return band_mats


def _build_flat_strata_volcano_massif(band_mats: list, mats: dict, sectors: int = 18, rings: int = 7, base_r: float = 13.0, top_r: float = 3.2, height: float = 11.4, seed: int = 777):
    """Recreates W5b's eroded gully massif using 5 flat poly-assigned volcanic strata materials (0 textures)."""
    rng = random.Random(seed)
    verts = []
    faces = []
    for r_idx in range(rings):
        t = r_idx / float(rings - 1)
        r_nom = base_r * ((1.0 - t) ** 1.12) + top_r * t
        z_nom = height * (t ** 0.92)
        for s_idx in range(sectors):
            ang = s_idx * math.tau / sectors
            ridge = math.sin(ang * 6.0 + t * 0.8) * 1.15 * (1.0 - 0.55 * t)
            bump = rng.uniform(-0.65, 0.65) * (1.0 - 0.35 * t)
            rr = max(1.8, r_nom + ridge + bump)
            zz = max(0.0, z_nom + (0.38 if (0 < r_idx < rings - 1) else 0.0) * math.sin(ang * 6.0) + rng.uniform(-0.22, 0.22) * (1.0 if r_idx > 0 else 0.0))
            if r_idx == 0:
                zz = 0.0
            verts.append((math.cos(ang) * rr, math.sin(ang) * rr, zz))

    for r_idx in range(rings - 1):
        for s_idx in range(sectors):
            nxt = (s_idx + 1) % sectors
            a = r_idx * sectors + s_idx
            b = r_idx * sectors + nxt
            c = (r_idx + 1) * sectors + nxt
            d = (r_idx + 1) * sectors + s_idx
            faces.append((a, b, c, d))

    mesh = bpy.data.meshes.new("FlatStrataVolcanoMassif")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    for m in band_mats:
        mesh.materials.append(m)

    # Assign faceted volcanic strata per quad ring & gully crease
    for p_idx, poly in enumerate(mesh.polygons):
        r_idx = p_idx // sectors
        s_idx = p_idx % sectors
        ridge_val = math.sin((s_idx * math.tau / sectors) * 6.0 + r_idx * 0.2)
        if r_idx == 0:
            poly.material_index = 0
        elif ridge_val < -0.25:
            poly.material_index = 1  # deep dark basalt gully
        elif r_idx in (2, 4):
            poly.material_index = 3 if rng.random() < 0.65 else 2  # iron-ochre & ash strata band
        elif r_idx == rings - 2:
            poly.material_index = 4  # high cinder rim
        else:
            poly.material_index = 2 if (s_idx + r_idx) % 2 == 0 else 0

    obj = bpy.data.objects.new("FlatStrataVolcanoMassif", mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _build_volcano_parts(mats: dict, band_mats: list) -> list[bpy.types.Object]:
    rng = random.Random(609)
    parts = [
        _build_flat_strata_volcano_massif(band_mats, mats),
        _force_lowpoly_rock((0.0, 0.0, 11.15), (5.5, 5.3, 0.8), mats["lava_core"]),
        _force_lowpoly_rock((0.0, 0.0, 11.35), (3.1, 2.9, 0.65), mats["lava_hot"]),
    ]
    for layer, (rad, z, sc, n) in enumerate([(11.6, 1.4, 3.8, 12), (9.0, 4.2, 3.1, 10), (6.4, 7.2, 2.4, 8), (3.4, 11.3, 1.7, 8)]):
        for i in range(n):
            a = i * math.tau / n + layer * 0.32 + rng.uniform(-0.1, 0.1)
            m = mats["volc_dark_basalt"] if (i + layer) % 2 else mats["volc_warm_ash"]
            parts.append(_force_lowpoly_rock(
                (math.cos(a) * rad, math.sin(a) * rad, z),
                (sc * rng.uniform(0.9, 1.2), sc * rng.uniform(0.85, 1.15), sc * rng.uniform(0.75, 1.1)),
                m, (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), a),
            ))
    for i in range(8):
        a = i * math.tau / 8.0 + 0.18
        parts.append(w4b._stalactite((math.cos(a) * 3.1, math.sin(a) * 3.1, 12.1), 0.55, 2.1, mats["obsidian_dark"], up=True))
    parts.append(_force_lowpoly_rock((-7.2, -5.8, 2.6), (5.2, 4.8, 4.8), mats["volc_scoria_base"], (0.1, 0.2, 0.5)))
    parts.append(_force_lowpoly_rock((-7.2, -5.8, 4.7), (1.7, 1.6, 0.6), mats["lava_core"]))
    for i in range(5):
        a = i * math.tau / 5.0
        parts.append(_force_lowpoly_rock((-7.2 + math.cos(a) * 1.4, -5.8 + math.sin(a) * 1.4, 4.8), (1.0, 0.9, 1.2), mats["obsidian_dark"], (0.1, 0, a)))
    for pts in [
        [(0.4, -2.9, 11.0), (1.1, -6.2, 6.2), (1.4, -10.8, 1.4)],
        [(-1.6, -2.6, 11.0), (-3.8, -5.8, 5.8), (-7.2, -5.8, 4.8)],
        [(2.6, 1.6, 11.0), (6.2, 3.8, 5.4), (9.8, 5.8, 1.2)],
    ]:
        for s_pt, e_pt in zip(pts, pts[1:]):
            parts.append(timber(s_pt, e_pt, 0.36, mats["lava_core"], True))
    return parts


def _build_compact_rock_outcrop(idx: int, pri_k: str, drk_k: str, cap_k: str, mats: dict) -> list[bpy.types.Object]:
    """Exactly 11 detail=0 icospheres = 220 triangles (strictly under O0 <= 250 rock piece ceiling)."""
    rng = random.Random(900 + idx)
    parts = []
    # 7 ground scree boulders
    for i in range(7):
        a = i * math.tau / 7.0 + rng.uniform(-0.15, 0.15)
        rx = math.cos(a) * rng.uniform(1.05, 1.55)
        ry = math.sin(a) * rng.uniform(0.95, 1.45)
        parts.append(_force_lowpoly_rock(
            (rx, ry, rng.uniform(0.28, 0.45)),
            (rng.uniform(0.95, 1.45), rng.uniform(0.85, 1.30), rng.uniform(0.55, 0.90)),
            mats[drk_k] if i % 2 else mats[pri_k],
            (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), a),
        ))
    # 3 stacked crag buttresses
    for j in range(3):
        a = j * math.tau / 3.0 + 0.35
        parts.append(_force_lowpoly_rock(
            (math.cos(a) * 0.58, math.sin(a) * 0.52, 0.92 + j * 0.16),
            (1.35, 1.25, 1.55 + j * 0.22),
            mats[drk_k] if j % 2 else mats[pri_k],
            (0.15, -0.14, a),
        ))
    # 1 hero capstone
    parts.append(_force_lowpoly_rock((0.0, 0.0, 1.72), (1.65, 1.45, 1.55), mats[cap_k], (0.1, 0.1, 0.4)))
    return parts


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    w4b._rock = _force_lowpoly_rock
    w4c._rock = _force_lowpoly_rock

    # 1. Volcano Massif (flat poly strata, 0 textures)
    mats = reset()
    band_mats = _add_flat_volcano_mats(mats)
    volc_obj = join_and_rename(_build_volcano_parts(mats, band_mats), "Stage_Main")
    w5_sig._pt_light("CalderaLight", volc_obj, (0.0, 0.0, 12.1), (1.0, 0.38, 0.08), energy=45.0, cutoff=12.0)
    _make_empty("FX_Vent", (0.0, 0.0, 11.4))
    box_part((0, 0, 5.6), (19.0, 18.0, 11.2), mats["volc_dark_basalt"]).name = "Collider_1-convcolonly"
    export_gltf(glbs / "landmark_volcano_massif.glb", animated=False, lights=True)

    mats = reset()
    band_mats = _add_flat_volcano_mats(mats)
    bru.setup_render(width=560, height=380, samples=14)
    w4b._setup_eerie_dusk_lighting(ground_size=110.0, bg_rgb=(0.14, 0.11, 0.12))
    cam = bru.ensure_camera()
    vp = join_and_rename(_build_volcano_parts(mats, band_mats), "Prev_Volc")
    w5_sig._pt_light("CalderaLight", vp, (0.0, 0.0, 12.1), (1.0, 0.38, 0.08), energy=48.0, cutoff=12.0)
    bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-3.2, -13.4, 0.0))
    bru.render_to_file(cam, (21.0, -25.0, 11.8), (0.0, 0.0, 4.4), raw / "landmark_volcano_massif.png", lens=32.0)

    # 2. World Features: Ford, Waterfall, Lava Caldera
    world_specs = [
        ("world_shallows_ford", w5_world._build_ford, (11.2, 6.8, 1.4), True, None, None, (7.4, -8.8, 4.8), (0.0, 0.0, 0.4)),
        ("world_waterfall_cascade", w5_world._build_waterfall, (8.6, 5.6, 5.8), False, None, ("FX_Splash", (0.0, -0.8, 0.35)), (8.2, -10.5, 4.8), (0.0, 0.0, 2.5)),
        ("world_lava_caldera", w5_world._build_lava_pool, (7.6, 7.2, 1.4), False, ("LavaPoolLight", (0.0, 0.0, 1.0), (1.0, 0.40, 0.08)), ("FX_Heat", (0.0, 0.0, 0.4)), (6.8, -8.2, 4.2), (0.0, 0.0, 0.6)),
    ]
    for wname, fn, csz, split_ford, lspec, fxspec, cloc, ctgt in world_specs:
        mats = reset()
        w5_world._add_mats(mats)
        main_obj = join_and_rename(fn(mats, lod=False), "Stage_Main")
        if lspec:
            w5_sig._pt_light(lspec[0], main_obj, lspec[1], lspec[2], energy=36.0, cutoff=9.0)
        if fxspec:
            _make_empty(fxspec[0], fxspec[1])
        if split_ford:
            box_part((-3.8, 0.0, csz[2] * 0.5), (3.2, csz[1], csz[2]), mats["slate_dark"]).name = "Collider_Left-convcolonly"
            box_part((3.8, 0.0, csz[2] * 0.5), (3.2, csz[1], csz[2]), mats["slate_dark"]).name = "Collider_Right-convcolonly"
        else:
            box_part((0, 0, csz[2] * 0.5), csz, mats["slate_dark"]).name = "Collider_1-convcolonly"
        export_gltf(glbs / f"{wname}.glb", animated=False, lights=bool(lspec))

        mats = reset()
        w5_world._add_mats(mats)
        bru.setup_render(width=440, height=320, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=80.0)
        cam = bru.ensure_camera()
        p = join_and_rename(fn(mats, lod=False), "Prev_W")
        if lspec:
            w5_sig._pt_light(lspec[0], p, lspec[1], lspec[2], energy=36.0, cutoff=9.0)
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.4, -3.5, 0.0))
        bru.render_to_file(cam, cloc, ctgt, raw / f"{wname}.png", lens=34.0)

    # 3. Eight Regional Rock Outcrops (strictly <= 250 tris)
    for idx, (rid, pri_k, drk_k, cap_k, _old) in enumerate(w5_cat.ROCK_REGIONS):
        mats = reset()
        w5_cat._add_mats(mats)
        join_and_rename(_build_compact_rock_outcrop(idx, pri_k, drk_k, cap_k, mats), "Stage_Main")
        box_part((0, 0, 1.1), (3.6, 3.2, 2.2), mats["slate_dark"]).name = "Collider_1-convcolonly"
        export_gltf(glbs / f"rock_outcrop_{rid}.glb", animated=False)

        mats = reset()
        w5_cat._add_mats(mats)
        bru.setup_render(width=380, height=285, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=44.0)
        cam = bru.ensure_camera()
        join_and_rename(_build_compact_rock_outcrop(idx, pri_k, drk_k, cap_k, mats), "Prev_Rock")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.0, -1.6, 0.0))
        bru.render_to_file(cam, (4.8, -5.8, 3.0), (-0.2, 0.0, 1.15), raw / f"rock_outcrop_{rid}.png", lens=34.0)

    print(f"Wave 6 A1 (12 O0-aligned GLBs) written to {glbs}")


if __name__ == "__main__":
    main()
