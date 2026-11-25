"""Wave 10D — Pre-Dressing G3 Region Mood Boards (8 Crown Ridges Biomes).

Renders 8 in-engine-style 3D diorama mood boards using already-approved Waves 6–8 GLBs
(landmarks, flora, rocks, shrines, wildlife, and O9 lineage-dressed buildings) plus live
lineage characters under each region's authored terrain tint, directional sun, and haze:
  captures/galleries/ga-wave10/raw/w10d_g3_<region>.png

Run via Blender 4.5 LTS:
  blender -b --factory-startup --python tools/assets/overhaul/gen_w10d_g3_mood_boards.py
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(HERE))

import blender_render_utils as bru  # noqa: E402

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave10"
RAW_DIR = OUT_DIR / "raw"

MAIN_REPO = Path(r"c:\Users\Typhoon v1\Desktop\christ-fallow")
GALLERIES_ROOT = (bru.REPO_ROOT / "captures" / "galleries") if (bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts").exists() else (MAIN_REPO / "captures" / "galleries")
W6 = GALLERIES_ROOT / "ga-wave6-o0-contracts" / "glbs"
W8 = GALLERIES_ROOT / "ga-wave8" / "glbs"

REGIONS = [
    {
        "key": "awakening_valley",
        "title": "Awakening Valley — Crag-Born Heartland",
        "subtitle": "Sunlit grass/stone clearing, Antler Ford, Oak & River Clay",
        "ground": (0.34, 0.42, 0.25, 1.0),
        "haze": (0.62, 0.68, 0.58),
        "sun": (52, 0, 145, 3.8),
        "lineage_dress": "CragBorn",
        "props": [
            (W6 / "building_sleeping_hut_o9_stages.glb", (0.0, 0.8, 0.0), 0.15, 1.0),
            (W6 / "world_shallows_ford.glb", (-4.6, -2.5, -0.05), 0.2, 0.75),
            (W8 / "flora_valley_oak.glb", (3.8, 2.2, 0.0), 0.4, 1.0),
            (W8 / "flora_valley_meadow_tuft.glb", (-2.1, -1.6, 0.0), 0.0, 1.0),
            (W8 / "resource_river_clay.glb", (-2.6, -1.0, 0.0), 0.3, 1.0),
            (W6 / "rock_outcrop_temperate_valley.glb", (3.6, -1.5, 0.0), -0.5, 0.9),
            (W6 / "deer.glb", (-3.6, 2.4, 0.0), -0.8, 1.0),
            (bru.REPO_ROOT / "assets/models/characters/lineages/crag_born/crag_born_broad.glb", (1.8, -1.9, 0.0), 0.5, 1.0),
        ],
    },
    {
        "key": "sunbough_forest",
        "title": "Sunbough Forest — Stalker Canopy Realm",
        "subtitle": "Mossy timber floor, Canopy Giant trunks, Fern Clusters & Lynx",
        "ground": (0.20, 0.29, 0.17, 1.0),
        "haze": (0.44, 0.52, 0.41),
        "sun": (48, 0, 132, 3.2),
        "lineage_dress": "Stalker",
        "props": [
            (W8 / "flora_forest_canopy_giant.glb", (-2.2, 2.4, 0.0), 0.2, 1.0),
            (W8 / "flora_forest_canopy_giant.glb", (3.6, 2.8, 0.0), 1.4, 0.9),
            (W6 / "landmark_sig_twin_oak_ford.glb", (-4.8, -1.0, 0.0), 0.3, 0.8),
            (W8 / "flora_forest_fern_cluster.glb", (0.2, -1.8, 0.0), 0.5, 1.0),
            (W8 / "resource_heartwood.glb", (2.4, -0.8, 0.0), -0.2, 1.0),
            (W8 / "poi_totem_stalker.glb", (0.4, 1.1, 0.0), 0.1, 1.0),
            (W6 / "wildlife_forest_lynx.glb", (-1.8, -2.0, 0.0), 0.7, 1.0),
            (bru.REPO_ROOT / "assets/models/characters/lineages/stalker/stalker_braided.glb", (1.6, -2.1, 0.0), -0.4, 1.0),
        ],
    },
    {
        "key": "reedwater_shore",
        "title": "Reedwater Shore — Fen-Tidal Marshes & Weirs",
        "subtitle": "Silt bank, Whalebone Jetty, Fish Weir, Willow & Driftwood",
        "ground": (0.31, 0.33, 0.24, 1.0),
        "haze": (0.58, 0.64, 0.64),
        "sun": (58, 0, 160, 3.6),
        "lineage_dress": "FenTidal",
        "props": [
            (W6 / "building_river_fish_weir_o9_stages.glb", (-0.8, 1.0, 0.0), 0.2, 1.0),
            (W6 / "landmark_sig_whalebone_jetty.glb", (3.6, 2.0, 0.0), -0.4, 0.85),
            (W8 / "flora_shore_willow.glb", (-4.0, 2.2, 0.0), 0.5, 1.0),
            (W8 / "flora_shore_driftwood.glb", (1.9, -2.1, 0.0), -0.7, 1.0),
            (W6 / "rock_outcrop_lakeshore.glb", (-3.5, -1.8, 0.0), 0.4, 0.9),
            (W6 / "wildlife_great_heron.glb", (2.8, -0.9, 0.0), 0.6, 1.0),
            (bru.REPO_ROOT / "assets/models/characters/lineages/fen_tidal/fen_tidal_broad.glb", (0.8, -2.2, 0.0), 0.3, 1.0),
        ],
    },
    {
        "key": "earthroot_highlands",
        "title": "Earthroot Highlands — Goliath Bastions",
        "subtitle": "Windy slate scree, Watchtower, Elder Megalith, Ibex & Heather",
        "ground": (0.34, 0.34, 0.29, 1.0),
        "haze": (0.60, 0.62, 0.64),
        "sun": (46, 0, 148, 3.9),
        "lineage_dress": "Goliath",
        "props": [
            (W6 / "building_watchtower_o9_stages.glb", (0.2, 1.2, 0.0), 0.0, 1.0),
            (W6 / "landmark_sig_elder_megalith.glb", (-4.2, 2.2, 0.0), 0.2, 0.9),
            (W8 / "flora_highland_juniper.glb", (3.4, 1.5, 0.0), -0.4, 1.0),
            (W8 / "flora_highland_heather.glb", (-2.2, -1.9, 0.0), 0.3, 1.0),
            (W6 / "rock_outcrop_highland_ridges.glb", (3.8, -1.6, 0.0), 0.7, 1.0),
            (W6 / "wildlife_highland_ibex.glb", (-3.3, -0.8, 0.0), 0.5, 1.0),
            (bru.REPO_ROOT / "assets/models/characters/lineages/goliath/goliath_broad.glb", (1.7, -2.2, 0.0), -0.3, 1.0),
        ],
    },
    {
        "key": "embercrest_badlands",
        "title": "Embercrest Badlands — Ash-Walker Volcanic Wastes",
        "subtitle": "Charred basalt ash, Lava Caldera glow, Fumaroles & Embercrest",
        "ground": (0.20, 0.16, 0.15, 1.0),
        "haze": (0.48, 0.29, 0.22),
        "sun": (44, 0, 138, 3.4),
        "lineage_dress": "AshWalker",
        "props": [
            (W6 / "building_shaman_shack_o9_stages.glb", (-0.5, 1.0, 0.0), 0.1, 1.0),
            (W6 / "world_lava_caldera.glb", (3.4, -0.4, 0.0), 0.0, 0.75),
            (W8 / "flora_badlands_snag.glb", (-3.8, 1.8, 0.0), 0.3, 1.0),
            (W8 / "flora_badlands_fumarole.glb", (1.8, 2.8, 0.0), 0.0, 1.0),
            (W6 / "rock_outcrop_volcanic_badlands.glb", (-3.5, -1.8, 0.0), 0.5, 0.9),
            (W6 / "velociraptor_embercrest.glb", (0.2, -2.1, 0.0), 0.4, 1.0),
            (bru.REPO_ROOT / "assets/models/characters/lineages/ash_walker/ash_walker_broad.glb", (-1.9, -2.1, 0.0), -0.4, 1.0),
        ],
    },
    {
        "key": "splitstone_canyon",
        "title": "Splitstone Canyon — Swift-Kin Ochre Gorges",
        "subtitle": "Red sandstone mesas, Bone Cave, Hoodoo spires & Red Ochre",
        "ground": (0.48, 0.29, 0.20, 1.0),
        "haze": (0.72, 0.54, 0.42),
        "sun": (50, 0, 152, 4.1),
        "lineage_dress": "SwiftKin",
        "props": [
            (W6 / "bone_cave_canyon_marsh.glb", (-0.4, 2.6, 0.0), 0.0, 0.72),
            (W8 / "flora_canyon_hoodoo.glb", (4.0, 1.8, 0.0), 0.2, 1.0),
            (W8 / "flora_canyon_cedar.glb", (-4.2, -0.6, 0.0), -0.3, 1.0),
            (W8 / "resource_red_ochre.glb", (1.8, -1.4, 0.0), 0.1, 1.0),
            (W6 / "rock_outcrop_canyonlands.glb", (-2.6, -2.0, 0.0), 0.6, 0.9),
            (W6 / "wildlife_canyon_jackal.glb", (3.0, -2.2, 0.0), -0.7, 1.0),
            (bru.REPO_ROOT / "assets/models/characters/lineages/swift_kin/swift_kin_broad.glb", (0.2, -2.0, 0.0), 0.3, 1.0),
        ],
    },
    {
        "key": "crown_peaks",
        "title": "Crown Peaks — High Alpine Shrines & Chert",
        "subtitle": "Snow-dusted granite ridge, Bone Shrine, Alpine Fir & Megacerops",
        "ground": (0.58, 0.61, 0.64, 1.0),
        "haze": (0.72, 0.78, 0.85),
        "sun": (45, 0, 165, 3.7),
        "lineage_dress": "CragBorn",
        "props": [
            (W6 / "bone_shrine_cairn.glb", (-0.2, 1.4, 0.0), 0.1, 0.9),
            (W8 / "flora_peaks_alpine_fir.glb", (3.6, 2.2, 0.0), 0.2, 1.0),
            (W8 / "flora_peaks_ice_talus.glb", (-3.8, 1.8, 0.0), -0.4, 1.0),
            (W8 / "resource_chert.glb", (-2.1, -1.5, 0.0), 0.2, 1.0),
            (W6 / "rock_outcrop_central_mountains.glb", (3.3, -1.4, 0.0), 0.5, 0.9),
            (W6 / "wildlife_alpine_wolf.glb", (1.6, -2.0, 0.0), -0.5, 1.0),
            (W6 / "apex_frost_megacerops.glb", (-3.2, -2.2, 0.0), 0.6, 0.85),
        ],
    },
    {
        "key": "siltfen_marsh",
        "title": "Siltfen Marsh — Bog Iron & Eerie Ritual Pools",
        "subtitle": "Mist-hung bog, Swamp Cypress, Bog Snapper, Mushroom Logs & Ritual Ring",
        "ground": (0.22, 0.26, 0.20, 1.0),
        "haze": (0.46, 0.54, 0.48),
        "sun": (54, 0, 140, 3.1),
        "lineage_dress": "FenTidal",
        "props": [
            (W6 / "ritual_site_ring.glb", (0.0, 1.6, 0.0), 0.0, 0.78),
            (W8 / "flora_marsh_cypress.glb", (-4.0, 2.2, 0.0), 0.3, 1.0),
            (W8 / "flora_marsh_mushrooms.glb", (2.6, -1.2, 0.0), -0.5, 1.0),
            (W8 / "resource_bog_iron.glb", (-2.0, -1.7, 0.0), 0.2, 1.0),
            (W6 / "rock_outcrop_marsh_basin.glb", (3.8, 1.8, 0.0), 0.4, 0.9),
            (W6 / "wildlife_marsh_toad.glb", (-3.2, -1.6, 0.0), 0.8, 1.0),
            (W6 / "apex_bog_snapper.glb", (0.4, -2.2, 0.0), -0.4, 0.85),
        ],
    },
]


def _clean_o0_helpers(imported_objs: list[bpy.types.Object], keep_lineage: str) -> None:
    """Hide O0 contract non-render helpers (colliders, HitZone_*, Damaged/Critical/Rubble) & keep 1 lineage dress."""
    for o in imported_objs:
        n = o.name
        nl = n.lower()
        hide = (
            "-col" in nl
            or "convcol" in nl
            or n.startswith("HitZone_")
            or "Stage_Damaged" in n
            or "Stage_Critical" in n
            or "Stage_Rubble" in n
            or "State_Dormant" in n
            or "State_Spent" in n
        )
        if "Dress_" in n:
            if not n.startswith(f"Dress_{keep_lineage}_"):
                hide = True
        # Walk ancestor chain too so children under Stage_Damaged hide cleanly
        p = o.parent
        while p is not None and not hide:
            pn = p.name
            if any(k in pn for k in ("Stage_Damaged", "Stage_Critical", "Stage_Rubble", "State_Dormant", "State_Spent")):
                hide = True
            if "Dress_" in pn and not pn.startswith(f"Dress_{keep_lineage}_"):
                hide = True
            p = p.parent
        if hide:
            o.hide_render = True
            o.hide_viewport = True


def main() -> int:
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    records = []
    for reg in REGIONS:
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bru.setup_render(width=760, height=440, samples=16)
        bru.add_gallery_lights_and_ground(ground_size=48.0)

        # Tune regional ground material & sky haze
        ground = bpy.data.objects.get("GalleryGround")
        if ground and ground.data.materials:
            gmat = ground.data.materials[0]
            bsdf = gmat.node_tree.nodes.get("Principled BSDF") if gmat.use_nodes else None
            if bsdf:
                bsdf.inputs["Base Color"].default_value = reg["ground"]

        world = bpy.context.scene.world
        if world and world.use_nodes:
            bg = world.node_tree.nodes.get("Background")
            if bg:
                hz = reg["haze"]
                bg.inputs["Color"].default_value = (hz[0], hz[1], hz[2], 1.0)

        sun_obj = bpy.data.objects.get("KeySun")
        if sun_obj:
            sx, sy, sz, energy = reg["sun"]
            sun_obj.rotation_euler = (math.radians(sx), math.radians(sy), math.radians(sz))
            if sun_obj.data:
                sun_obj.data.energy = energy

        cam = bru.ensure_camera()
        loaded = []
        for idx, (glb_path, loc, yaw, sc) in enumerate(reg["props"]):
            if not glb_path.exists():
                continue
            before = set(bpy.data.objects)
            bpy.ops.import_scene.gltf(filepath=str(glb_path))
            added = [o for o in bpy.data.objects if o not in before]
            grp = bpy.data.objects.new(f"P_{idx}_{glb_path.stem[:14]}", None)
            bpy.context.scene.collection.objects.link(grp)
            for o in added:
                if o.parent is None:
                    mw = o.matrix_world.copy()
                    o.parent = grp
                    bpy.context.view_layer.update()
                    o.matrix_world = mw
            grp.location = Vector(loc)
            grp.rotation_euler = (0.0, 0.0, yaw)
            grp.scale = (sc, sc, sc)
            bpy.context.view_layer.update()
            _clean_o0_helpers(added, reg["lineage_dress"])
            loaded.append(glb_path.name)

        out_png = RAW_DIR / f"w10d_g3_{reg['key']}.png"
        bru.render_to_file(cam, (5.2, -9.2, 4.4), (0.0, 0.4, 0.9), out_png, lens=34.0)
        records.append({
            "key": reg["key"],
            "title": reg["title"],
            "subtitle": reg["subtitle"],
            "image": out_png.name,
            "props_count": len(loaded),
        })

    (OUT_DIR / "w10d_mood_manifest.json").write_text(json.dumps({"regions": records}, indent=2), encoding="utf-8")
    print(f"WAVE 10D OK: {len(records)} regional G3 mood boards rendered under {RAW_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
