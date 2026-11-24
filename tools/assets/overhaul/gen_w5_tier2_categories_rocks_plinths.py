"""Wave 5 Tier 2: 8 Landmark Categories, 8 Regional Rock Outcrops, 5 Dry-Stone Plinths & World Cohesion Panorama.

Completes Tier 2 in the monumental multi-rock eerie style matching Wave 4b Caves & Wave 4c Shrines:
  - 8 Smaller Landmark Category Archetypes (16-24 boulders each + LOD_Far + Collider)
  - 8 Regional Rock Outcrops (14-20 angular stacked boulders per biome + side-by-side Before captures of existing W2/W3 rocks)
  - 5 Multi-Rock Dry-Stone Foundation Plinths (14-20 retaining boulders wrapping steps & decks on 15/25-deg slopes)
  - Full World Cohesion Panorama (Crag-Born + Cave + Shrine + Megalith + Caldera Vent + Waterfall)

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w5_tier2_categories_rocks_plinths.py
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

import bpy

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
import gen_w4_o9_full_gb as w4_o9
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave5-monumental-overhaul" / "t2_world"


def _add_mats(mats: dict) -> None:
    w4c._add_shrine_mats(mats)
    extra = {
        "water": (0.20, 0.50, 0.60, 0.78),
        "petrified": (0.54, 0.40, 0.30, 1.0),
        "ochre_bright": (0.82, 0.28, 0.10, 1.0),
        "tar": (0.03, 0.03, 0.04, 1.0),
        "peat_moss": (0.14, 0.25, 0.13, 1.0),
        "slate_crag": (0.36, 0.39, 0.43, 1.0),
    }
    for k, rgba in extra.items():
        m = make_flat_material(f"Mat_W5T2_{k.title()}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if rgba[3] < 0.99:
            m.blend_method = "BLEND"
            bsdf.inputs["Alpha"].default_value = rgba[3]
        mats[k] = m


# --- 1. Eight Smaller Landmark Category Archetypes ---
def _cat_megalith(m, lod=False):
    rng = random.Random(801)
    if lod:
        return [box_part((0, 0, 2.0), (1.5, 1.2, 4.0), m["slate_light"])]
    parts = w4c._base_scree_ring(1.65, 1.55, 10, m["slate_light"], m["slate_dark"], rng)
    for z, sw in [(0.8, 1.5), (2.0, 1.25), (3.1, 1.05), (3.95, 0.95)]:
        parts.append(w4b._rock((0, 0, z), (sw, sw * 0.85, 1.3), m["moss_cap"] if z > 3.5 else m["slate_light"], (0.06, -0.08, z), detail=1))
    parts.append(box_part((0, -0.58, 2.1), (0.62, 0.10, 0.88), m["rune_glow"]))
    return parts


def _cat_giant_bones(m, lod=False):
    rng = random.Random(802)
    if lod:
        return [w4b._rock((0, 0, 1.0), (3.2, 3.0, 2.0), m["bone_aged"])]
    parts = w4c._base_scree_ring(1.85, 1.75, 10, m["lime_dark"], m["lime_light"], rng)
    parts.append(w4b._rock((0.1, -0.1, 0.72), (1.45, 1.65, 1.15), m["bone_aged"], (0.1, 0.15, 0.3), detail=1))
    for y in (-0.75, -0.05, 0.65):
        for sx in (-1.0, 1.0):
            parts.extend(w4b._curved_rib((sx * 1.35, y, 0.15), (sx * 1.55, y, 1.35), (sx * 0.72, y, 2.35), 0.10, m["bone_aged"]))
    return parts


def _cat_hot_spring(m, lod=False):
    rng = random.Random(803)
    if lod:
        return [w4b._rock((0, 0, 0.4), (4.2, 4.0, 0.75), m["lime_light"]),
                box_part((0, 0, 0.3), (2.6, 2.4, 0.2), m["water"])]
    parts = [box_part((0, 0, 0.22), (3.1, 2.9, 0.24), m["water"])]
    for i in range(14):
        a = i * math.tau / 14.0
        parts.append(w4b._rock((math.cos(a) * 1.65, math.sin(a) * 1.55, 0.38),
                               (rng.uniform(0.95, 1.35), rng.uniform(0.85, 1.25), rng.uniform(0.45, 0.88)),
                               m["lime_light"] if i % 2 else m["slate_dark"], (0.1, -0.1, a), detail=1))
    return parts


def _cat_petrified_tree(m, lod=False):
    rng = random.Random(804)
    if lod:
        return [w4b._rock((0, 0, 0.6), (2.4, 2.2, 1.2), m["petrified"]),
                timber((0, 0, 0.3), (0.3, 0, 3.8), 0.45, m["petrified"])]
    parts = w4c._base_scree_ring(1.6, 1.5, 10, m["petrified"], m["slate_dark"], rng)
    for z, sc in [(0.7, 1.35), (1.5, 1.15), (2.3, 0.95), (3.1, 0.75), (3.7, 0.55)]:
        parts.append(w4b._rock((z * 0.06, 0, z), (sc, sc * 0.92, 0.98), m["petrified"] if z > 1.0 else m["slate_dark"], (0.08, 0.05, z), detail=1))
    parts.append(timber((0.15, 0, 2.2), (1.35, 0.25, 3.15), 0.20, m["petrified"]))
    return parts


def _cat_waterfall_ledge(m, lod=False):
    rng = random.Random(805)
    if lod:
        return [w4b._rock((0, 0.7, 1.8), (3.6, 2.2, 3.6), m["slate_dark"]),
                box_part((0, -0.4, 1.6), (1.3, 0.25, 3.0), m["water"])]
    parts = [box_part((0, -1.35, 0.12), (3.2, 2.2, 0.14), m["water"]),
             box_part((0, -0.35, 1.65), (1.25, 0.24, 3.15), m["water"], (-0.15, 0, 0))]
    for sx in (-1.0, 1.0):
        for z, bx, sw in [(0.8, 1.3, 1.6), (2.0, 1.15, 1.5), (3.0, 0.9, 1.4)]:
            parts.append(w4b._rock((sx * bx, 0.65, z), (sw, 1.5, 1.4), m["moss_cap"] if z > 2.6 else m["slate_dark"], (0.1, 0.1 * sx, z), detail=1))
    parts.append(w4b._rock((0, 1.25, 1.6), (2.8, 1.5, 3.2), m["slate_light"], (0.05, 0, 0), detail=1))
    return parts


def _cat_tar_pit(m, lod=False):
    rng = random.Random(806)
    if lod:
        return [box_part((0, 0, 0.22), (3.4, 3.2, 0.35), m["tar"])]
    parts = [box_part((0, 0, 0.16), (2.9, 2.7, 0.18), m["tar"])]
    parts.extend(w4c._base_scree_ring(1.75, 1.65, 14, m["mire_cap"], m["tar"], rng))
    for a in (-0.8, 0.4, 2.1):
        parts.extend(w4b._curved_rib((math.cos(a) * 1.1, math.sin(a) * 1.0, 0.1), (math.cos(a) * 0.85, math.sin(a) * 0.75, 0.95), (math.cos(a) * 0.3, math.sin(a) * 0.25, 1.55), 0.08, m["bone_aged"]))
    return parts


def _cat_ochre_cliff(m, lod=False):
    rng = random.Random(807)
    if lod:
        return [box_part((0, 0, 1.8), (3.6, 1.8, 3.6), m["ochre_light"])]
    parts = w4c._base_scree_ring(1.9, 1.3, 10, m["ochre_light"], m["ochre_dark"], rng)
    for row, z in enumerate((1.0, 2.1, 3.2)):
        for x in (-1.1, 0.0, 1.1):
            parts.append(w4b._rock((x, 0.25, z), (1.45, 1.35, 1.35), m["ochre_dark"] if (row + int(x)) % 2 else m["ochre_light"], (0.08, -0.05, x), detail=1))
    parts.append(box_part((0, -0.52, 2.0), (1.75, 0.12, 1.15), m["ochre_bright"]))
    return parts


def _cat_vista_cairn(m, lod=False):
    rng = random.Random(808)
    if lod:
        return [w4b._rock((0, 0, 1.35), (2.2, 2.0, 2.7), m["slate_light"])]
    parts = w4c._base_scree_ring(1.45, 1.35, 10, m["slate_light"], m["slate_dark"], rng)
    for z, sw in [(0.75, 1.5), (1.45, 1.15), (2.05, 0.85), (2.55, 0.55)]:
        parts.append(w4b._rock((0, 0, z), (sw, sw * 0.9, 0.68), m["lime_light"] if z > 1.8 else m["slate_light"], (0.05, -0.05, z), detail=1))
    parts.append(timber((0, 0, 2.3), (0.04, 0, 3.55), 0.055, m["dark_timber"]))
    parts.append(box_part((0.34, 0, 3.25), (0.68, 0.07, 0.42), m["trim"]))
    return parts


CAT_SPECS = [
    ("landmark_cat_megalith_w5", _cat_megalith, (2.8, 2.6, 4.2)),
    ("landmark_cat_giant_bones_w5", _cat_giant_bones, (3.4, 3.2, 2.5)),
    ("landmark_cat_hot_spring_w5", _cat_hot_spring, (4.2, 4.0, 1.0)),
    ("landmark_cat_petrified_tree_w5", _cat_petrified_tree, (2.8, 2.6, 4.0)),
    ("landmark_cat_waterfall_ledge_w5", _cat_waterfall_ledge, (3.8, 3.2, 3.6)),
    ("landmark_cat_tar_pit_w5", _cat_tar_pit, (3.8, 3.6, 1.7)),
    ("landmark_cat_ochre_cliff_w5", _cat_ochre_cliff, (4.0, 2.4, 3.8)),
    ("landmark_cat_vista_cairn_w5", _cat_vista_cairn, (2.6, 2.4, 3.6)),
]


# --- 2. Eight Regional Multi-Rock Outcrops + Exact Old GLB Mapping ---
ROCK_REGIONS = [
    ("temperate_valley", "lime_light", "lime_dark", "moss_cap", "captures/galleries/ga-wave2-blockout/vs/a1/glbs/valley_rock_cluster.glb"),
    ("dense_forest", "slate_dark", "lime_dark", "moss_cap", "captures/galleries/ga-wave2-blockout/vs/a1/glbs/forest_rock_cluster.glb"),
    ("highland_ridges", "slate_light", "slate_dark", "moss_cap", "captures/galleries/ga-wave3-world-and-gb/a1/glbs/highland_slate_tor.glb"),
    ("volcanic_badlands", "basalt_mid", "basalt_dark", "magma_dim", "captures/galleries/ga-wave3-world-and-gb/a1/glbs/volcanic_basalt_spire.glb"),
    ("lakeshore", "slate_light", "lime_dark", "water", "captures/galleries/ga-wave3-world-and-gb/a1/glbs/lake_cobble_shelf.glb"),
    ("canyonlands", "ochre_light", "ochre_dark", "ochre_bright", "captures/galleries/ga-wave3-world-and-gb/a1/glbs/canyon_sandstone_outcrop.glb"),
    ("central_mountains", "slate_light", "slate_dark", "snow_cap", "captures/galleries/ga-wave3-world-and-gb/a1/glbs/mountain_granite_crag.glb"),
    ("marsh_basin", "mire_cap", "tar", "peat_moss", "captures/galleries/ga-wave3-world-and-gb/a1/glbs/marsh_peat_rock.glb"),
]


def _build_region_rock_outcrop(idx: int, pri_k: str, drk_k: str, cap_k: str, mats: dict, lod: bool = False):
    rng = random.Random(900 + idx)
    if lod:
        return [w4b._rock((0, 0, 1.1), (3.4, 2.8, 2.2), mats[pri_k])]
    parts = w4c._base_scree_ring(1.85, 1.65, 10, mats[pri_k], mats[drk_k], rng)
    # 7 stacked interlocking angular crag spires / boulders
    for j in range(6):
        a = j * math.tau / 6.0 + 0.3
        parts.append(w4b._rock((math.cos(a) * 0.72, math.sin(a) * 0.62, 0.85 + (j % 2) * 0.35),
                               (1.35, 1.25, 1.55 + (j % 3) * 0.35),
                               mats[drk_k] if j % 2 else mats[pri_k], (0.15, -0.15, a), detail=1))
    parts.append(w4b._rock((0.0, 0.0, 1.75), (1.65, 1.45, 1.65), mats[cap_k], (0.1, 0.1, 0.4), detail=1))
    return parts


# --- 3. Five Multi-Rock Dry-Stone Foundation Plinths ---
def _build_drystone_plinth(w: float, d: float, mats: dict, walkable_ring: bool = False):
    rng = random.Random(int(w * 100 + d * 10))
    parts = [
        box_part((0.0, 0.0, -0.08), (w * 0.92, d * 0.92, 0.22), mats["slate_crag"]),
        box_part((0.0, -d * 0.50 - 0.28, -0.18), (min(w * 0.48, 1.75), 0.55, 0.36), mats["slate_dark"]),
        box_part((0.0, -d * 0.50 - 0.75, -0.44), (min(w * 0.48, 1.75), 0.55, 0.36), mats["slate_crag"]),
    ]
    # 16 interlocking dry-stone boulders forming deep organic rocky retaining skirt (-1.4m down)
    for i in range(16):
        a = i * math.tau / 16.0
        px = math.cos(a) * (w * 0.48)
        py = math.sin(a) * (d * 0.48)
        if abs(px) < 0.95 and py < 0.0:
            # Leave front stair entry channel clean
            pz = -0.78
            sh = 0.85
        else:
            pz = -0.62
            sh = 1.25
        parts.append(w4b._rock((px, py, pz), (w * 0.32, d * 0.30, sh),
                               mats["slate_dark"] if i % 2 else mats["slate_crag"],
                               (rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15), a), detail=1))
    if walkable_ring:
        parts.append(box_part((0.0, 0.0, 0.04), (w * 0.86, d * 0.86, 0.08), mats["slate_dark"]))
    return parts


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # 1. Eight Smaller Landmark Categories
    for name, fn, col_sz in CAT_SPECS:
        mats = reset()
        _add_mats(mats)
        join_and_rename(fn(mats, lod=False), "Stage_Main")
        join_and_rename(fn(mats, lod=True), "LOD_Far")
        box_part((0, 0, col_sz[2] * 0.5), col_sz, mats["slate_dark"]).name = "Collider-convcolonly"
        export_gltf(glbs / f"{name}.glb", animated=False)

        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=400, height=300, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=50.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats, lod=False), "Prev_Cat")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.1, -1.8, 0.0))
        bru.render_to_file(cam, (5.2, -6.2, 3.3), (-0.2, 0.0, 1.3), raw / f"{name}_main.png", lens=34.0)

    # 2. Eight Regional Rock Outcrops (export W5 GLB + render Old vs New with 1:1 Crag-Born)
    for idx, (rid, pri_k, drk_k, cap_k, old_glb_rel) in enumerate(ROCK_REGIONS):
        mats = reset()
        _add_mats(mats)
        join_and_rename(_build_region_rock_outcrop(idx, pri_k, drk_k, cap_k, mats, lod=False), "Stage_Main")
        join_and_rename(_build_region_rock_outcrop(idx, pri_k, drk_k, cap_k, mats, lod=True), "LOD_Far")
        box_part((0, 0, 1.15), (3.8, 3.4, 2.3), mats["slate_dark"]).name = "Collider-convcolonly"
        export_gltf(glbs / f"rock_outcrop_{rid}_w5.glb", animated=False)

        # Render New W5 Outcrop
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=400, height=300, samples=12)
        w4b._setup_eerie_dusk_lighting(ground_size=46.0)
        cam = bru.ensure_camera()
        join_and_rename(_build_region_rock_outcrop(idx, pri_k, drk_k, cap_k, mats, lod=False), "NewRock")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.1, -1.6, 0.0))
        bru.render_to_file(cam, (4.8, -5.6, 2.9), (-0.2, 0.0, 1.05), raw / f"new_rock_{rid}.png", lens=34.0)

        # Render Old W2/W3 Rock GLB directly at same framing
        mats = reset()
        bru.setup_render(width=400, height=300, samples=12)
        bru.add_gallery_lights_and_ground(ground_size=46.0)
        cam = bru.ensure_camera()
        bru.import_glb_group(old_glb_rel, "OldRock", location=(0.0, 0.0, 0.0))
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.1, -1.6, 0.0))
        bru.render_to_file(cam, (4.8, -5.6, 2.9), (-0.2, 0.0, 1.05), raw / f"old_rock_{rid}.png", lens=34.0)

    # 3. Five Multi-Rock Dry-Stone Plinths + 4 Hillside Slope Checks
    plinth_glbs = [
        ("plinth_small_2m4_w5", 2.8, 2.8, False),
        ("plinth_medium_3m6_w5", 4.0, 4.0, False),
        ("plinth_wide_4m8_w5", 5.2, 4.6, False),
        ("plinth_tower_3m0_w5", 3.4, 3.2, False),
        ("plinth_ring_walkable_w5", 4.8, 4.8, True),
    ]
    for name, pw, pd, ring in plinth_glbs:
        mats = reset()
        _add_mats(mats)
        join_and_rename(_build_drystone_plinth(pw, pd, mats, walkable_ring=ring), "Stage_Main")
        box_part((0.0, -0.25, -0.52), (pw, pd + 0.9, 1.25), mats["slate_dark"]).name = "Collider-convcolonly"
        export_gltf(glbs / f"{name}.glb", animated=False)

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
        w4b._setup_eerie_dusk_lighting(ground_size=50.0)
        g = bpy.data.objects.get("GalleryGround")
        if g:
            g.rotation_euler = (0.0, math.radians(deg), 0.0)
            g.location = (0.0, 0.0, -0.35)
        cam = bru.ensure_camera()
        _, (mn, mx) = w4_o9.import_building_stage(rel_path, f"Slope_{cname}", stage_name="Stage_Intact")
        join_and_rename(_build_drystone_plinth(pw, pd, mats, walkable_ring=ring), "DryStonePlinth")
        span = max(pw, pd, mx.z - mn.z, 3.2)
        bru.render_to_file(cam, (span * 1.65, -span * 1.90, span * 0.95), (0.0, -0.3, 0.95), raw / f"{cname}_w5.png", lens=32.0)

    # 4. World Cohesion Panorama (Crag-Born + W4b Cave + W4c Shrine + W5 Megalith + W5 Caldera Vent + W5 Waterfall)
    mats = reset()
    bru.setup_render(width=1160, height=380, samples=14)
    w4b._setup_eerie_dusk_lighting(ground_size=160.0)
    cam = bru.ensure_camera()
    pano = [
        ("assets/models/characters/lineages/crag_born/crag_born_broad.glb", -26.0, None),
        ("captures/galleries/ga-wave4-caves-rev/glbs/bone_cave_temperate_w4b.glb", -18.5, ("Stage_Main", "InnerVoidOccluder")),
        ("captures/galleries/ga-wave4c-shrines-rev/glbs/bone_shrine_cairn_w4c_stages.glb", -8.0, ("Stage_Armed",)),
        ("captures/galleries/ga-wave5-monumental-overhaul/t1_landmarks/glbs/landmark_sig_elder_megalith_w5.glb", 0.5, ("Stage_Main",)),
        ("captures/galleries/ga-wave5-monumental-overhaul/t1_landmarks/glbs/landmark_sig_caldera_vent_w5.glb", 9.5, ("Stage_Main",)),
        ("captures/galleries/ga-wave5-monumental-overhaul/t1_world/glbs/water_waterfall_w5.glb", 20.5, ("Stage_Main",)),
    ]
    for idx, (rel, xpos, keep) in enumerate(pano):
        bru.import_glb_group(rel, f"Pano_{idx}", location=(xpos, 0.0, 0.0), keep_objects=keep)
    bru.render_to_file(cam, (-1.0, -58.0, 12.0), (-1.0, 0.0, 2.5), raw / "w5_world_cohesion_panorama.png", lens=32.0)

    print(f"Wave 5 Tier 2 (21 GLBs + 29 renders) written to {OUT_DIR}")


if __name__ == "__main__":
    main()
