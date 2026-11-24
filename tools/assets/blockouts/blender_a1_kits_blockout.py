"""A1 regional kit blockout for the approved palettes: valley B (late-summer gold), forest B (amber understorey).

Run headless:
  blender -b --factory-startup --python tools/assets/blockouts/blender_a1_kits_blockout.py

Builds three variants of every kit piece as single named meshes, records triangle counts, exports
one blockout GLB per region to captures/galleries/a1_region_blockout/ and renders kit lineups plus
eye-level and command-zoom vignettes (forest with the approved canopy cut-away). Not an export.
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "concepts"))
import bpy  # noqa: E402
import concept_scene as cs  # noqa: E402
import blender_a1_regions as reg  # noqa: E402

ROOT = cs.REPO_ROOT / "captures" / "galleries" / "a1_region_blockout"
OUT = ROOT / "raw"
VB, FB = reg.VALLEY["B"], reg.FOREST["B"]

KITS = {
    "valley": (VB, [
        ("Broadleaf", lambda p, r, s: reg.broadleaf(p, s, VB, r), (7.0, 8.5, 10.0)),
        ("Birch", lambda p, r, s: reg.birch(p, s, VB, r), (6.0, 7.0, 8.0)),
        ("Willow", lambda p, r, s: reg.willow(p, s, VB, r), (5.5, 6.5, 7.5)),
        ("Pine", lambda p, r, s: reg.pine(p, s, VB, r), (8.0, 9.5, 11.0)),
        ("Grass", lambda p, r, s: reg.grass(p, VB, r), (1, 1, 1)),
        ("Flowers", lambda p, r, s: reg.flowers(p, VB, r), (1, 1, 1)),
        ("Rock", lambda p, r, s: reg.rock(p, s, VB["rock"], r), (0.35, 0.8, 1.4)),
    ]),
    "forest": (FB, [
        ("Giant", lambda p, r, s: reg.giant(p, s, FB, r), (22.0, 28.0, 34.0)),
        ("DarkPine", lambda p, r, s: reg.pine(p, s, FB, r, dark=True), (12.0, 16.0, 20.0)),
        ("VineTree", lambda p, r, s: reg.vine_tree(p, s, FB, r), (7.0, 9.0, 11.0)),
        ("Fern", lambda p, r, s: reg.fern(p, FB, r), (1, 1, 1)),
        ("Fungi", lambda p, r, s: reg.fungi(p, FB, r), (1, 1, 1)),
        ("MossRock", lambda p, r, s: reg.rock(p, s, FB["rock"], r, moss=FB["moss"]), (0.5, 1.0, 1.6)),
        ("Log", lambda p, r, s: reg.log_fallen(p, FB, r), (1, 1, 1)),
    ]),
}


def join(objs, name):
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    meshes = [o for o in objs if o.type == "MESH"]
    for o in meshes:
        o.select_set(True)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    j = meshes[0]
    j.name = name
    return j


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


def build_kit(region):
    pal, items = KITS[region]
    pieces = []
    for ti, (kind, fn, sizes) in enumerate(items):
        for vi, size in enumerate(sizes):
            before = set(bpy.data.objects)
            fn((0, 0, 0), random.Random(100 + ti * 10 + vi), size)
            bpy.context.view_layer.update()
            new = [o for o in bpy.data.objects if o not in before]
            pieces.append((kind, vi, join(new, f"{region.title()}_{kind}_{'ABC'[vi]}")))
    return pal, pieces


def layout(region, pieces):
    """Trees on one row at true scale; small pieces in a kind-by-variant grid in front."""
    big = [p for p in pieces if p[0] in ("Broadleaf", "Birch", "Willow", "Pine", "Giant", "DarkPine", "VineTree")]
    small = [p for p in pieces if p not in big]
    step = 7.0 if region == "valley" else 12.0
    for i, (_k, _v, o) in enumerate(big):
        o.location = ((i - (len(big) - 1) / 2) * step, 6.0, 0)
    kinds = list(dict.fromkeys(k for k, _v, _o in small))
    gap = 2.2 if region == "valley" else 2.8
    for k, v, o in small:
        o.location = ((kinds.index(k) - (len(kinds) - 1) / 2) * gap, -14.0 - v * gap, 0)
    return len(big) * step, len(kinds) * gap


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    stats = {}
    for region in ("valley", "forest"):
        cs.reset(haze_color="#8a8f80")
        pal, pieces = build_kit(region)
        stats[region] = {o.name: tris(o) for _k, _v, o in pieces}
        width, small_w = layout(region, pieces)
        for o in bpy.data.objects:
            o.select_set(o.type == "MESH")
        glb = ROOT / f"{region}_kit_blockout.glb"
        bpy.ops.export_scene.gltf(filepath=str(glb), export_format="GLB", use_selection=True, export_apply=True)
        stats[region]["_glb_bytes"] = glb.stat().st_size
        cs.plane((0, 0, -0.01), (width + 40, 60), cs.mat("Floor", "#7d7a64"))
        cs.import_glb(reg.TRIBESMAN, (0, 2.0, 0), rot_z=math.radians(180))
        cs.import_glb(reg.TRIBESMAN, (small_w / 2 + 1.0, -16.0, 0), rot_z=math.radians(200))
        cs.sun(energy=3.6, rot=(math.radians(55), 0, math.radians(200)))
        tall = 12 if region == "valley" else 36
        dist = width / (2 * math.tan(math.radians(25))) * 1.05
        cs.camera((0, 6.0 - dist, tall * 0.55), (0, 6.0, tall * 0.42), fov_deg=50)
        cs.render(OUT / f"{region}_kit.png", 760, 320)
        # close look at the small-piece grid (columns = kinds, rows = variants A-C) with the scale figure
        back = 11.0 if region == "valley" else 15.0
        cs.camera((1.0, -16.5 - back, back * 0.47), (1.0, -16.5, 0.3), fov_deg=50)
        cs.render(OUT / f"{region}_kit_small.png", 560, 300)
    (ROOT / "a1_kit_blockout_stats.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    print("STATS", json.dumps(stats))
    # vignettes in the approved palettes
    reg.OUT = OUT
    for view in ("eye", "command"):
        reg.valley_scene("B", VB, view)
        reg.forest_scene("B", FB, view)
    reg.forest_scene("B", FB, "command", cutaway=False)
    print("A1 BLOCKOUT OK")


main()
