"""Wave 3 Batch A1: 3D Flora & Rock Blockouts for the remaining 6 regions (24 GLBs).

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w3_a1_six_regions.py
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import export_gltf, join_and_rename, reset, stone, timber
from generate_village_building import make_flat_material
import blender_render_utils as bru

A1_OUT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave3-world-and-gb" / "a1"


def _add_mats(mats: dict) -> None:
    extra = {
        "heather": (0.28, 0.33, 0.20),
        "rowan_leaf": (0.38, 0.27, 0.14),
        "rowan_berry": (0.72, 0.20, 0.11),
        "slate": (0.34, 0.37, 0.40),
        "basalt": (0.14, 0.13, 0.14),
        "lava_glow": (0.94, 0.32, 0.06),
        "cypress": (0.20, 0.36, 0.24),
        "juniper": (0.29, 0.34, 0.18),
        "red_sandstone": (0.58, 0.28, 0.15),
        "ochre_cliff": (0.68, 0.38, 0.17),
        "snow": (0.86, 0.89, 0.92),
        "alpine_pine": (0.11, 0.24, 0.17),
        "granite": (0.45, 0.46, 0.49),
        "bog_moss": (0.18, 0.28, 0.16),
        "peat": (0.18, 0.14, 0.11),
    }
    for k, rgb in extra.items():
        mats[k] = make_flat_material(f"Mat_{k.title()}", (*rgb, 1.0))
    sh = mats["lava_glow"].node_tree.nodes.get("Principled BSDF")
    sh.inputs["Emission Color"].default_value = (1.0, 0.28, 0.04, 1.0)
    sh.inputs["Emission Strength"].default_value = 1.4


# 1. Highland Ridges
def _highland_pine(m, x=0.0, y=0.0):
    parts = [timber((x, y, 0), (x + 0.55, y + 0.1, 3.6), 0.22, m["bark"])]
    for z, dx, r in [(2.1, 0.28, 1.25), (3.0, 0.45, 1.05), (3.7, 0.62, 0.78)]:
        parts.append(stone((x + dx, y + 0.1, z), (r * 1.9, r * 1.6, 0.78), m["heather"], dx, detail=1))
    return parts


def _highland_rowan(m, x=0.0, y=0.0):
    parts = [timber((x, y, 0), (x - 0.12, y, 2.3), 0.16, m["oak"])]
    parts.append(stone((x - 0.12, y, 2.8), (1.9, 1.75, 1.3), m["rowan_leaf"], 0.3, detail=1))
    for i in range(4):
        a = i * 1.5
        parts.append(stone((x - 0.12 + math.cos(a) * 0.65, y + math.sin(a) * 0.65, 2.7), (0.28, 0.28, 0.26), m["rowan_berry"]))
    return parts


def _highland_furze(m, x=0.0, y=0.0):
    return [stone((x, y, 0.36), (1.25, 1.15, 0.72), m["heather"], 0.2, detail=1),
            stone((x + 0.35, y - 0.2, 0.52), (0.55, 0.50, 0.40), m["straw"], 0.5)]


def _highland_slate_tor(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.55), (2.2, 1.6, 1.1), m["slate"], 0.1),
        stone((x + 0.1, y + 0.08, 1.35), (1.5, 1.2, 0.75), m["slate"], -0.2),
        stone((x - 0.15, y, 1.92), (0.95, 0.85, 0.48), m["lichen"], 0.3),
    ]


# 2. Volcanic Badlands
def _volcanic_ash_snag(m, x=0.0, y=0.0):
    return [
        timber((x, y, 0), (x + 0.25, y - 0.1, 3.3), 0.24, m["char"], True),
        timber((x + 0.16, y, 1.8), (x + 1.05, y + 0.2, 2.7), 0.11, m["char"], True),
        timber((x + 0.12, y, 2.1), (x - 0.85, y - 0.25, 2.9), 0.10, m["char"], True),
    ]


def _volcanic_scoria_bush(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.26), (1.05, 0.95, 0.52), m["basalt"], 0.4),
        timber((x, y, 0.35), (x + 0.38, y + 0.22, 0.92), 0.06, m["char"], True),
        timber((x, y, 0.35), (x - 0.35, y - 0.20, 0.86), 0.06, m["rowan_berry"], True),
    ]


def _volcanic_basalt_spire(m, x=0.0, y=0.0):
    parts = []
    for ox, oy, h, r in [(0.0, 0.0, 2.8, 0.42), (-0.52, 0.18, 2.0, 0.34), (0.48, -0.22, 1.6, 0.30)]:
        bpy.ops.mesh.primitive_cylinder_add(vertices=6, radius=r, depth=h, location=(x + ox, y + oy, h * 0.5))
        c = bpy.context.active_object
        c.data.materials.append(m["basalt"])
        parts.append(c)
    return parts


def _volcanic_lava_crust(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.14), (2.3, 2.0, 0.28), m["lava_glow"], 0.0),
        stone((x - 0.45, y + 0.25, 0.28), (1.05, 0.85, 0.30), m["basalt"], 0.3),
        stone((x + 0.50, y - 0.28, 0.26), (0.95, 0.80, 0.26), m["basalt"], -0.4),
    ]


# 3. Lakeshore
def _lake_cypress(m, x=0.0, y=0.0):
    parts = [timber((x, y, 0), (x, y, 3.8), 0.30, m["oak"])]
    for i in range(4):
        a = i * math.tau / 4
        parts.append(timber((x + math.cos(a) * 0.55, y + math.sin(a) * 0.55, 0.0), (x + math.cos(a) * 0.52, y + math.sin(a) * 0.52, 0.65), 0.09, m["bark"]))
    parts.append(stone((x, y, 4.1), (2.4, 2.2, 1.5), m["cypress"], 0.2, detail=1))
    return parts


def _lake_reeds(m, x=0.0, y=0.0):
    parts = []
    for i in range(9):
        a = i * 0.7
        r = 0.15 + (i % 3) * 0.18
        px, py = x + math.cos(a) * r, y + math.sin(a) * r
        parts.append(timber((px, py, 0.0), (px + 0.06, py, 1.35 + (i % 2) * 0.25), 0.035, m["reed"]))
        parts.append(timber((px + 0.05, py, 1.15), (px + 0.06, py, 1.38), 0.055, m["oak"]))
    return parts


def _lake_driftwood(m, x=0.0, y=0.0):
    return [
        timber((x - 1.1, y - 0.2, 0.16), (x + 1.0, y + 0.25, 0.26), 0.16, m["birch_bark"] if "birch_bark" in m else m["chalk"], True),
        timber((x - 0.2, y + 0.1, 0.20), (x + 0.4, y - 0.55, 0.72), 0.09, m["chalk"], True),
    ]


def _lake_cobble_shelf(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.24), (2.1, 1.6, 0.48), m["stone"], 0.1),
        stone((x + 0.6, y + 0.3, 0.30), (0.85, 0.75, 0.42), m["slate"], -0.3),
        stone((x - 0.65, y - 0.2, 0.26), (0.75, 0.65, 0.36), m["chalk"], 0.4),
    ]


# 4. Deep Canyonlands
def _canyon_juniper(m, x=0.0, y=0.0):
    parts = [timber((x, y, 0), (x + 0.35, y + 0.1, 2.2), 0.22, m["bark"], True)]
    for ox, oy, oz, rad in [(0.38, 0.1, 2.4, 1.05), (-0.42, -0.2, 1.85, 0.85)]:
        parts.append(stone((x + ox, y + oy, oz), (rad * 2.0, rad * 1.7, rad * 1.0), m["juniper"], ox, detail=1))
    return parts


def _canyon_agave(m, x=0.0, y=0.0):
    parts = []
    for i in range(7):
        a = i * math.tau / 7
        parts.append(timber((x, y, 0.1), (x + math.cos(a) * 0.65, y + math.sin(a) * 0.65, 0.72 + (i % 2) * 0.18), 0.08, m["heather"], True))
    return parts


def _canyon_mesa_spire(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.9), (1.7, 1.5, 1.8), m["red_sandstone"], 0.15),
        stone((x, y, 2.2), (1.25, 1.15, 1.1), m["ochre_cliff"], -0.1),
        stone((x, y, 3.0), (1.45, 1.25, 0.45), m["red_sandstone"], 0.2),
    ]


def _canyon_sandstone_outcrop(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.40), (2.3, 1.7, 0.80), m["red_sandstone"], 0.3),
        stone((x + 0.25, y - 0.1, 0.88), (1.45, 1.1, 0.52), m["ochre_cliff"], -0.2),
    ]


# 5. Central Mountain Mass
def _mountain_alpine_fir(m, x=0.0, y=0.0):
    parts = [timber((x, y, 0), (x, y, 5.0), 0.24, m["bark"])]
    for z, r in [(1.9, 1.45), (2.9, 1.15), (3.8, 0.82), (4.6, 0.52)]:
        bpy.ops.mesh.primitive_cone_add(vertices=7, radius1=r, radius2=0.08, depth=1.15, location=(x, y, z))
        c = bpy.context.active_object
        c.data.materials.append(m["alpine_pine"])
        parts.append(c)
        bpy.ops.mesh.primitive_cone_add(vertices=7, radius1=r * 0.78, radius2=0.05, depth=0.45, location=(x, y, z + 0.34))
        s = bpy.context.active_object
        s.data.materials.append(m["snow"])
        parts.append(s)
    return parts


def _mountain_krummholz(m, x=0.0, y=0.0):
    return [
        timber((x, y, 0), (x + 0.95, y + 0.2, 1.35), 0.16, m["bark"], True),
        stone((x + 1.0, y + 0.2, 1.45), (1.45, 1.15, 0.72), m["alpine_pine"], 0.2, detail=1),
        stone((x + 1.05, y + 0.2, 1.72), (0.95, 0.75, 0.32), m["snow"], 0.1),
    ]


def _mountain_lichen_mound(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.30), (1.1, 0.95, 0.60), m["granite"], 0.2),
        stone((x + 0.1, y, 0.55), (0.85, 0.72, 0.34), m["snow"], -0.2),
    ]


def _mountain_granite_crag(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.85), (1.85, 1.55, 1.75), m["granite"], 0.4),
        stone((x + 0.55, y - 0.3, 0.45), (1.15, 0.95, 0.92), m["granite"], -0.3),
        stone((x - 0.1, y + 0.1, 1.55), (0.95, 0.82, 0.55), m["snow"], 0.1),
    ]


# 6. Marsh / Lake Basin
def _marsh_bog_cypress(m, x=0.0, y=0.0):
    parts = [timber((x, y, 0), (x + 0.18, y - 0.1, 3.6), 0.32, m["peat"])]
    parts.append(stone((x + 0.18, y - 0.1, 3.9), (2.6, 2.2, 1.35), m["bog_moss"], 0.3, detail=1))
    for i in range(4):
        ox = -0.65 + i * 0.45
        parts.append(timber((x + ox, y, 3.4), (x + ox, y, 2.2 - (i % 2) * 0.3), 0.08, m["moss"] if "moss" in m else m["bog_moss"]))
    return parts


def _marsh_moss_deadwood(m, x=0.0, y=0.0):
    return [
        timber((x - 0.9, y, 0.18), (x + 0.8, y + 0.2, 1.45), 0.22, m["peat"], True),
        stone((x, y + 0.1, 0.72), (1.05, 0.85, 0.52), m["bog_moss"], 0.2),
    ]


def _marsh_cattails(m, x=0.0, y=0.0):
    return _lake_reeds(m, x, y)


def _marsh_peat_rock(m, x=0.0, y=0.0):
    return [
        stone((x, y, 0.34), (1.95, 1.65, 0.68), m["peat"], 0.2),
        stone((x + 0.2, y - 0.1, 0.58), (1.35, 1.15, 0.38), m["bog_moss"], -0.2),
    ]


REGIONS = [
    ("highland_ridges", (0.28, 0.30, 0.22), [("highland_pine", _highland_pine), ("highland_rowan", _highland_rowan), ("highland_furze", _highland_furze), ("highland_slate_tor", _highland_slate_tor)]),
    ("volcanic_badlands", (0.16, 0.13, 0.12), [("volcanic_ash_snag", _volcanic_ash_snag), ("volcanic_scoria_bush", _volcanic_scoria_bush), ("volcanic_basalt_spire", _volcanic_basalt_spire), ("volcanic_lava_crust", _volcanic_lava_crust)]),
    ("lakeshore", (0.31, 0.33, 0.24), [("lake_cypress", _lake_cypress), ("lake_reeds", _lake_reeds), ("lake_driftwood", _lake_driftwood), ("lake_cobble_shelf", _lake_cobble_shelf)]),
    ("canyonlands", (0.42, 0.23, 0.14), [("canyon_juniper", _canyon_juniper), ("canyon_agave", _canyon_agave), ("canyon_mesa_spire", _canyon_mesa_spire), ("canyon_sandstone_outcrop", _canyon_sandstone_outcrop)]),
    ("central_mountains", (0.26, 0.28, 0.28), [("mountain_alpine_fir", _mountain_alpine_fir), ("mountain_krummholz", _mountain_krummholz), ("mountain_lichen_mound", _mountain_lichen_mound), ("mountain_granite_crag", _mountain_granite_crag)]),
    ("marsh_basin", (0.20, 0.24, 0.18), [("marsh_bog_cypress", _marsh_bog_cypress), ("marsh_moss_deadwood", _marsh_moss_deadwood), ("marsh_cattails", _marsh_cattails), ("marsh_peat_rock", _marsh_peat_rock)]),
]


def main() -> None:
    raw, glbs = A1_OUT / "raw", A1_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    for rkey, gcol, entries in REGIONS:
        # Export 4 GLBs per region (24 total)
        for pname, fn in entries:
            mats = reset()
            _add_mats(mats)
            join_and_rename(fn(mats), pname)
            export_gltf(glbs / f"{pname}.glb", animated=False)

        # Render 1:1 lineup next to Crag-Born
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=740, height=440, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=60.0, ground_rgb=gcol)
        cam = bru.ensure_camera()
        xs = (-3.8, -1.2, 2.2, 4.4)
        for idx, ((pname, fn), xp) in enumerate(zip(entries, xs)):
            join_and_rename(fn(mats, xp, 0.0), f"Prop_{idx}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(0.6, -2.0, 0.0))
        bru.render_to_file(cam, (0.2, -13.8, 5.0), (0.2, 0.0, 1.7), raw / f"{rkey}_lineup.png", lens=36.0)

        # Render vignette cluster
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=600, height=420, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=60.0, ground_rgb=gcol)
        cam = bru.ensure_camera()
        p_all = entries[0][1](mats, -2.4, 1.6) + entries[1][1](mats, 2.0, 1.2) + entries[2][1](mats, 0.6, -0.8) + entries[3][1](mats, -2.2, -1.1)
        join_and_rename(p_all, "Vignette")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Scout", location=(-0.6, -1.4, 0.0))
        bru.render_to_file(cam, (4.8, -10.2, 4.3), (-0.2, 0.4, 1.5), raw / f"{rkey}_vignette.png", lens=34.0)

    print(f"Wave 3 A1 (24 GLBs + 12 renders) written to {A1_OUT}")


if __name__ == "__main__":
    main()
