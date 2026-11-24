"""Wave 5b Revision: Textured, Sculpted Multi-Ridge Volcano Massif (volcano_landmark_w5b.glb).

Replaces the smooth cone base of volcano_landmark_w5.glb with:
  - Embedded packed 256x256 nearest-filtered PSX volcanic strata & pitted scoria texture (4x4 Bayer quantized)
  - Displaced 7-ring x 18-sector eroded gully & buttress volcano massif mesh with cylindrical UVs
  - 45+ interlocking basalt crags, parasitic side cinder cone with glowing vent, jagged rim teeth & 3 molten channels
  - VolcanoCalderaLight + Stage_Main + textured LOD_Far + Collider-convcolonly

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w5b_textured_volcano.py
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
import gen_w5_tier1_world_features as w5w
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave5b-volcano-rev"

_BAYER = (
    (0, 8, 2, 10),
    (12, 4, 14, 6),
    (3, 11, 1, 9),
    (15, 7, 13, 5),
)


def _make_volcanic_strata_material(name: str, seed: int, dark_shift: float = 1.0):
    """Create a PSX nearest-filtered volcanic strata/scoria shader with a packed 256x256 texture."""
    size = 128
    rng = random.Random(seed)
    # Periodic low-res grit grid for tiling scoria texture
    grid = [[rng.random() for _ in range(32)] for _ in range(32)]
    pixels = [0.0] * (size * size * 4)

    for y in range(size):
        fy = y / float(size)
        for x in range(size):
            fx = x / float(size)
            # Stratified basalt/ash bands + diagonal flow streaks + pitted scoria grain
            strata = 0.5 + 0.5 * math.sin(fy * math.tau * 5.0 + 1.4 * math.sin(fx * math.tau * 2.0))
            gully = 0.5 + 0.5 * math.sin(fx * math.tau * 6.0 + 0.8 * math.cos(fy * math.tau * 3.0))
            gy = int((fy * 32) % 32)
            gx = int((fx * 32) % 32)
            grain = grid[gy][gx]
            fine = rng.random()
            val = 0.42 * strata + 0.24 * gully + 0.22 * grain + 0.12 * fine

            # Scorched rust-ochre mineral seam in mid strata + dark crevice ash
            r = (0.14 + 0.24 * val + (0.09 if strata > 0.72 and gully > 0.55 else 0.0)) * dark_shift
            g = (0.11 + 0.17 * val + (0.03 if strata > 0.72 and gully > 0.55 else 0.0)) * dark_shift
            b = (0.11 + 0.16 * val) * dark_shift

            # 4x4 Bayer ordered dither (9 levels) for authentic PSX grit
            b_off = (_BAYER[y & 3][x & 3] / 16.0 - 0.5) * (1.0 / 9.0)
            levels = 8.0
            r = max(0.0, min(1.0, round(max(0.0, min(1.0, r + b_off)) * levels) / levels))
            g = max(0.0, min(1.0, round(max(0.0, min(1.0, g + b_off)) * levels) / levels))
            b = max(0.0, min(1.0, round(max(0.0, min(1.0, b + b_off)) * levels) / levels))

            idx = (y * size + x) * 4
            pixels[idx] = r
            pixels[idx + 1] = g
            pixels[idx + 2] = b
            pixels[idx + 3] = 1.0

    img = bpy.data.images.new(f"{name}_Tex", width=size, height=size, alpha=False)
    img.pixels.foreach_set(pixels)
    img.update()
    img.pack()

    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = 0.96
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.0

    tex_node = nt.nodes.new("ShaderNodeTexImage")
    tex_node.image = img
    tex_node.interpolation = "Closest"
    nt.links.new(tex_node.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


def _build_eroded_massif_body(mat_strata, sectors: int = 18, rings: int = 7, base_r: float = 13.0, top_r: float = 3.2, height: float = 11.4, seed: int = 777):
    """Build a sculpted radial-gully volcanic massif mesh with explicit cylindrical UVs."""
    rng = random.Random(seed)
    verts = []
    uvs = []
    faces = []

    for r_idx in range(rings):
        t = r_idx / float(rings - 1)
        # Concave volcanic profile (wider flared skirt tapering to sharp caldera rim)
        r_nom = base_r * ((1.0 - t) ** 1.12) + top_r * t
        z_nom = height * (t ** 0.92)
        for s_idx in range(sectors):
            ang = s_idx * math.tau / sectors
            # Deep radial gullies (6 primary ridges + high-frequency crag roughness)
            ridge = math.sin(ang * 6.0 + t * 0.8) * 1.15 * (1.0 - 0.55 * t)
            bump = rng.uniform(-0.65, 0.65) * (1.0 - 0.35 * t)
            rr = max(1.8, r_nom + ridge + bump)
            zz = max(0.0, z_nom + (0.38 if (r_idx > 0 and r_idx < rings - 1) else 0.0) * math.sin(ang * 6.0) + rng.uniform(-0.22, 0.22) * (1.0 if r_idx > 0 else 0.0))
            if r_idx == 0:
                zz = 0.0
            verts.append((math.cos(ang) * rr, math.sin(ang) * rr, zz))
            uvs.append((s_idx / float(sectors) * 4.0, t * 3.0))

    for r_idx in range(rings - 1):
        for s_idx in range(sectors):
            nxt = (s_idx + 1) % sectors
            a = r_idx * sectors + s_idx
            b = r_idx * sectors + nxt
            c = (r_idx + 1) * sectors + nxt
            d = (r_idx + 1) * sectors + s_idx
            faces.append((a, b, c, d))

    mesh = bpy.data.meshes.new("ErodedVolcanoMassif")
    mesh.from_pydata(verts, [], faces)
    mesh.update()
    mesh.materials.append(mat_strata)
    uv_layer = mesh.uv_layers.new(name="UVMap")
    for poly in mesh.polygons:
        for li in poly.loop_indices:
            vi = mesh.loops[li].vertex_index
            r_idx = vi // sectors
            s_idx = vi % sectors
            # Wrap U cleanly at the closing seam
            u = (4.0 if (s_idx == 0 and any(mesh.loops[other].vertex_index % sectors == sectors - 1 for other in poly.loop_indices)) else (s_idx / float(sectors) * 4.0))
            v = (r_idx / float(rings - 1)) * 3.0
            uv_layer.data[li].uv = (u, v)

    obj = bpy.data.objects.new("ErodedVolcanoMassif", mesh)
    bpy.context.scene.collection.objects.link(obj)
    return obj


def _add_mats(mats: dict) -> None:
    w5w._add_mats(mats)
    mats["strata_main"] = _make_volcanic_strata_material("Mat_VolcanoStrata", 9101, dark_shift=1.0)
    mats["strata_dark"] = _make_volcanic_strata_material("Mat_VolcanoScoria", 9102, dark_shift=0.72)


def _build_volcano_w5b(mats: dict, lod: bool = False):
    rng = random.Random(609)
    if lod:
        parts = [
            _build_eroded_massif_body(mats["strata_main"], sectors=10, rings=4, base_r=12.8, top_r=3.1, height=11.3, seed=778),
            w4b._rock((0.0, 0.0, 11.1), (5.4, 5.2, 0.9), mats["lava_core"]),
        ]
        return parts

    parts = [
        _build_eroded_massif_body(mats["strata_main"], sectors=18, rings=7, base_r=13.0, top_r=3.2, height=11.4, seed=777),
        w4b._rock((0.0, 0.0, 11.15), (5.5, 5.3, 0.8), mats["lava_core"]),
        w4b._rock((0.0, 0.0, 11.35), (3.1, 2.9, 0.65), mats["lava_hot"]),
    ]

    # 36 interlocking multi-scale basalt buttress boulders along radial ribs + lower scree apron
    for layer, (rad, z, sc, n) in enumerate([
        (11.6, 1.4, 3.8, 12),
        (9.0, 4.2, 3.1, 10),
        (6.4, 7.2, 2.4, 8),
        (3.4, 11.3, 1.7, 8),
    ]):
        for i in range(n):
            a = i * math.tau / n + layer * 0.32 + rng.uniform(-0.1, 0.1)
            m = mats["strata_dark"] if (i + layer) % 2 else mats["basalt_mid"]
            parts.append(w4b._rock(
                (math.cos(a) * rad, math.sin(a) * rad, z),
                (sc * rng.uniform(0.9, 1.2), sc * rng.uniform(0.85, 1.15), sc * rng.uniform(0.75, 1.1)),
                m, (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), a), detail=1,
            ))

    # Jagged obsidian caldera rim teeth
    for i in range(8):
        a = i * math.tau / 8.0 + 0.18
        parts.append(w4b._stalactite((math.cos(a) * 3.1, math.sin(a) * 3.1, 12.1), 0.55, 2.1, mats["obsidian_dark"], up=True))

    # Secondary parasitic cinder cone / fumarole shoulder on front-left flank
    parts.append(w4b._rock((-7.2, -5.8, 2.6), (5.2, 4.8, 4.8), mats["strata_dark"], (0.1, 0.2, 0.5), detail=1))
    parts.append(w4b._rock((-7.2, -5.8, 4.7), (1.7, 1.6, 0.6), mats["lava_core"], detail=0))
    for i in range(5):
        a = i * math.tau / 5.0
        parts.append(w4b._rock((-7.2 + math.cos(a) * 1.4, -5.8 + math.sin(a) * 1.4, 4.8), (1.0, 0.9, 1.2), mats["obsidian_dark"], (0.1, 0, a)))

    # 3 branching molten lava channels down eroded gullies
    for pts in [
        [(0.4, -2.9, 11.0), (1.1, -6.2, 6.2), (1.4, -10.8, 1.4)],
        [(-1.6, -2.6, 11.0), (-3.8, -5.8, 5.8), (-7.2, -5.8, 4.8)],
        [(2.6, 1.6, 11.0), (6.2, 3.8, 5.4), (9.8, 5.8, 1.2)],
    ]:
        for s_pt, e_pt in zip(pts, pts[1:]):
            parts.append(timber(s_pt, e_pt, 0.36, mats["lava_core"], True))

    return parts


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    # 1. Export textured volcano_landmark_w5b.glb
    mats = reset()
    _add_mats(mats)
    st = join_and_rename(_build_volcano_w5b(mats, lod=False), "Stage_Main")
    ld = bpy.data.lights.new("VolcanoCalderaLight", type="POINT")
    ld.color = (1.0, 0.38, 0.08)
    ld.energy = 85.0
    ld.use_custom_distance = True
    ld.cutoff_distance = 18.0
    lo = bpy.data.objects.new("VolcanoCalderaLight", ld)
    lo.parent = st
    lo.matrix_world = Matrix.Translation(Vector((0.0, 0.0, 12.8)))
    bpy.context.scene.collection.objects.link(lo)

    join_and_rename(_build_volcano_w5b(mats, lod=True), "LOD_Far")
    box_part((0, 0, 5.7), (21.5, 21.5, 11.4), mats["basalt_dark"]).name = "Collider-convcolonly"
    export_gltf(glbs / "volcano_landmark_w5b.glb", animated=False, lights=True)

    # 2. Renders: Front 3/4, Rear/Parasitic Flank 3/4, Slope & Caldera Close-Up, LOD_Far, 1.5km Horizon
    views = [
        ("volcano_w5b_front34", False, (20.0, -26.0, 12.0), (0.0, 0.0, 5.0), 36.0, (0.14, 0.15, 0.17)),
        ("volcano_w5b_rear34", False, (-22.0, -20.0, 10.5), (-1.5, -1.0, 4.8), 36.0, (0.14, 0.15, 0.17)),
        ("volcano_w5b_closeup", False, (10.5, -13.5, 10.2), (0.0, -1.5, 7.2), 38.0, (0.14, 0.15, 0.17)),
        ("volcano_w5b_lod", True, (20.0, -26.0, 12.0), (0.0, 0.0, 5.0), 36.0, (0.14, 0.15, 0.17)),
        ("volcano_w5b_1500m", False, (24.0, -68.0, 10.5), (0.0, 0.0, 5.5), 45.0, (0.56, 0.61, 0.66)),
    ]
    for vname, is_lod, cloc, ctgt, lens, bg_rgb in views:
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=480, height=340, samples=14)
        w4b._setup_eerie_dusk_lighting(ground_size=140.0, bg_rgb=bg_rgb)
        cam = bru.ensure_camera()
        join_and_rename(_build_volcano_w5b(mats, lod=is_lod), f"Prev_{vname}")
        bru.render_to_file(cam, cloc, ctgt, raw / f"{vname}.png", lens=lens)

    print(f"Wave 5b Textured Volcano Massif (1 GLB + 5 renders) written to {OUT_DIR}")


if __name__ == "__main__":
    main()
