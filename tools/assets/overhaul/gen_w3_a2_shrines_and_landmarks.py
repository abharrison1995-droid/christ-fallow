"""Wave 3 Batch A2: Remaining 4 Shrines (3-state GLBs) + Updated Antler Beacon & Obsidian Cache.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w3_a2_shrines_and_landmarks.py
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

from generate_examples import box_part, export_gltf, join_and_rename, reset, stone, timber
from generate_village_building import make_flat_material
import blender_render_utils as bru

A2_OUT = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave3-world-and-gb" / "a2"


def _add_mats(mats: dict) -> None:
    mats["rune_red"] = make_flat_material("Mat_RuneOchre", (0.72, 0.16, 0.08, 1.0))
    mats["obsidian_glow"] = make_flat_material("Mat_ObsidianGlow", (0.14, 0.10, 0.22, 1.0))
    sh = mats["obsidian_glow"].node_tree.nodes.get("Principled BSDF")
    sh.inputs["Emission Color"].default_value = (0.48, 0.24, 0.85, 1.0)
    sh.inputs["Emission Strength"].default_value = 0.8


def _bone_rib_arch(state: str, m):
    parts = [stone((0, 0, 0.14), (2.8, 2.2, 0.28), m["earth"])]
    if state == "spent":
        for i in range(4):
            parts.append(timber((-1.0 + i * 0.55, -0.3 + (i % 2) * 0.5, 0.16), (-0.4 + i * 0.5, 0.4, 0.24), 0.09, m["bone"], True))
        parts.append(stone((0, 0, 0.20), (0.95, 0.85, 0.34), m["char"]))
        return parts
    for side in (-1, 1):
        for y in (-0.55, 0.55):
            parts.append(timber((side * 1.15, y, 0.18), (side * 0.92, y * 0.85, 1.55), 0.11, m["bone"]))
            parts.append(timber((side * 0.92, y * 0.85, 1.55), (side * 0.24, y * 0.6, 2.45), 0.085, m["bone"]))
    parts.append(stone((0, 0, 0.40), (0.85, 0.80, 0.55), m["chalk"]))
    if state == "armed":
        parts.append(stone((0, 0, 0.84), (0.45, 0.42, 0.48), m["coal"]))
        parts.append(box_part((0, 0, 2.15), (0.42, 0.12, 0.42), m["trim"], (0, math.pi / 4, 0)))
    else:
        parts.append(stone((0, 0, 0.72), (0.40, 0.38, 0.24), m["char"]))
    return parts


def _bone_skull_pole(state: str, m):
    parts = [stone((0, 0, 0.22), (1.75, 1.65, 0.44), m["stone"])]
    if state == "spent":
        parts.append(timber((-0.9, -0.2, 0.15), (0.85, 0.35, 0.22), 0.18, m["char"], True))
        parts.append(stone((0.45, 0.25, 0.22), (0.55, 0.48, 0.36), m["bone"]))
        return parts
    parts.append(timber((0, 0, 0.20), (0.04, 0.0, 2.85), 0.19, m["oak" if state == "armed" else "char"]))
    parts.append(stone((0, -0.08, 2.35), (0.68, 0.72, 0.62), m["bone"]))
    for side in (-1, 1):
        parts.append(timber((side * 0.26, 0.0, 2.52), (side * 0.78, -0.1, 3.05), 0.065, m["bone"]))
    if state == "armed":
        parts.append(stone((0, -0.45, 0.56), (0.45, 0.42, 0.38), m["coal"]))
        parts.append(box_part((0, -0.22, 1.45), (0.42, 0.08, 0.58), m["trim"]))
    return parts


def _pagan_hearth_monolith(state: str, m):
    parts = [stone((0, 0, 0.14), (2.7, 2.5, 0.28), m["earth"])]
    if state == "spent":
        parts.append(stone((-0.3, 0.2, 0.32), (1.6, 0.75, 0.58), m["char"], 0.4))
        parts.append(stone((0.5, -0.2, 0.24), (0.85, 0.75, 0.42), m["stone"]))
        return parts
    parts.append(box_part((0, 0.25, 1.35), (0.88, 0.52, 2.45), m["stone"], (0.04, 0.0, 0.0)))
    parts.append(stone((0, -0.62, 0.42), (1.15, 0.88, 0.56), m["chalk"]))
    if state == "armed":
        parts.append(box_part((0, -0.04, 1.55), (0.44, 0.06, 0.72), m["rune_red"]))
        parts.append(stone((0, -0.62, 0.82), (0.50, 0.48, 0.46), m["coal"]))
    else:
        parts.append(stone((0, -0.62, 0.72), (0.44, 0.42, 0.22), m["char"]))
    return parts


def _pagan_timber_gate(state: str, m):
    parts = [stone((0, 0, 0.10), (3.1, 2.0, 0.20), m["earth"])]
    if state == "spent":
        parts.append(timber((-1.1, 0.1, 0.14), (0.9, -0.2, 0.22), 0.16, m["char"], True))
        parts.append(stone((0.0, 0.0, 0.20), (0.9, 0.8, 0.34), m["char"]))
        return parts
    for side in (-1, 1):
        parts.append(timber((side * 1.05, 0.0, 0.10), (side * 0.98, 0.0, 2.45), 0.17, m["oak" if state == "armed" else "char"]))
    parts.append(timber((-1.32, 0.0, 2.25), (1.32, 0.0, 2.25), 0.14, m["bark"]))
    if state == "armed":
        parts.append(box_part((0, 0.0, 1.88), (0.48, 0.08, 0.62), m["rune_red"]))
        parts.append(stone((0, -0.35, 0.40), (0.55, 0.52, 0.44), m["coal"]))
    else:
        parts.append(stone((0, -0.35, 0.32), (0.48, 0.46, 0.22), m["char"]))
    return parts


def _antler_beacon(m):
    parts = [
        stone((0, 0, 0.32), (1.45, 1.38, 0.64), m["stone"]),
        stone((0, 0, 0.78), (0.96, 0.92, 0.46), m["chalk"]),
        timber((0, 0, 0.60), (0, 0, 2.55), 0.12, m["oak"]),
        box_part((0, -0.26, 1.95), (0.14, 0.48, 0.55), m["trim"]),
    ]
    for side in (-1, 1):
        parts.append(timber((side * 0.08, 0.0, 2.25), (side * 0.68, 0.0, 2.75), 0.065, m["bone"]))
        parts.append(timber((side * 0.45, 0.0, 2.55), (side * 0.55, 0.15, 3.05), 0.045, m["bone"]))
        parts.append(timber((side * 0.68, 0.0, 2.75), (side * 0.92, -0.1, 3.12), 0.042, m["bone"]))
    return parts


def _obsidian_cache(state: str, m):
    parts = [stone((0, 0, 0.18), (2.2, 2.0, 0.36), m["stone"])]
    if state == "spent":
        parts.append(stone((0, 0, 0.28), (1.35, 1.25, 0.22), m["char"]))
        for i in range(4):
            a = i * 1.6
            parts.append(stone((math.cos(a) * 0.65, math.sin(a) * 0.65, 0.38), (0.28, 0.24, 0.22), m["black"], a))
        return parts
    parts.append(stone((0, 0, 0.72), (0.72, 0.68, 1.15), m["black"], 0.2))
    parts.append(stone((-0.42, 0.25, 0.56), (0.48, 0.44, 0.78), m["obsidian_glow"], -0.3))
    parts.append(stone((0.46, -0.22, 0.54), (0.44, 0.40, 0.72), m["black"], 0.5))
    return parts


def main() -> None:
    raw, glbs = A2_OUT / "raw", A2_OUT / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    shrines = [
        ("bone_shrine_rib_arch_w3", _bone_rib_arch, (2.8, 2.2, 2.5)),
        ("bone_shrine_skull_pole_w3", _bone_skull_pole, (1.8, 1.8, 3.0)),
        ("ritual_site_hearth_monolith_w3", _pagan_hearth_monolith, (2.7, 2.5, 2.6)),
        ("ritual_site_timber_gate_w3", _pagan_timber_gate, (3.1, 2.0, 2.5)),
    ]
    for skey, fn, csize in shrines:
        mats = reset()
        _add_mats(mats)
        for st_n, st_a in [("Stage_Armed", "armed"), ("Stage_Dormant", "dormant"), ("Stage_Spent", "spent")]:
            join_and_rename(fn(st_a, mats), st_n)
        col = box_part((0, 0, csize[2] * 0.5), csize, mats["stone"])
        col.name = "Collider-convcolonly"
        export_gltf(glbs / f"{skey}_stages.glb", animated=False)

        for st_a in ("armed", "dormant", "spent"):
            mats = reset()
            _add_mats(mats)
            bru.setup_render(width=440, height=340, samples=14)
            bru.add_gallery_lights_and_ground(ground_size=30.0)
            cam = bru.ensure_camera()
            join_and_rename(fn(st_a, mats), f"Shrine_{st_a}")
            if st_a == "armed":
                bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-2.3, -0.8, 0.0))
            bru.render_to_file(cam, (4.4, -4.8, 3.2), (-0.2 if st_a == "armed" else 0.0, 0.0, 1.05), raw / f"{skey}_{st_a}.png", lens=36.0)

    # Antler Beacon
    mats = reset()
    _add_mats(mats)
    join_and_rename(_antler_beacon(mats), "AntlerBeacon")
    col = box_part((0, 0, 1.5), (1.5, 1.5, 3.0), mats["stone"])
    col.name = "Collider-convcolonly"
    export_gltf(glbs / "antler_beacon_w3.glb", animated=False)

    mats = reset()
    _add_mats(mats)
    bru.setup_render(width=440, height=340, samples=14)
    bru.add_gallery_lights_and_ground(ground_size=28.0)
    cam = bru.ensure_camera()
    join_and_rename(_antler_beacon(mats), "AntlerBeacon")
    bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-1.8, -0.5, 0.0))
    bru.render_to_file(cam, (3.8, -4.4, 2.8), (-0.3, 0.0, 1.25), raw / "antler_beacon_w3.png", lens=36.0)

    # Obsidian Cache (Active + Spent)
    mats = reset()
    _add_mats(mats)
    join_and_rename(_obsidian_cache("active", mats), "Stage_Active")
    join_and_rename(_obsidian_cache("spent", mats), "Stage_Spent")
    col = box_part((0, 0, 0.7), (2.2, 2.0, 1.4), mats["stone"])
    col.name = "Collider-convcolonly"
    export_gltf(glbs / "obsidian_cache_w3_stages.glb", animated=False)

    for st_a in ("active", "spent"):
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=440, height=340, samples=14)
        bru.add_gallery_lights_and_ground(ground_size=28.0)
        cam = bru.ensure_camera()
        join_and_rename(_obsidian_cache(st_a, mats), f"Cache_{st_a}")
        if st_a == "active":
            bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(-1.9, -0.5, 0.0))
        bru.render_to_file(cam, (3.6, -4.2, 2.6), (-0.2 if st_a == "active" else 0.0, 0.0, 0.8), raw / f"obsidian_cache_{st_a}.png", lens=36.0)

    print(f"Wave 3 A2 (6 GLBs + 15 renders) written to {A2_OUT}")


if __name__ == "__main__":
    main()
