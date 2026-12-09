"""Rebuild the approved starter buildings while preserving their O9 stage contracts."""
from __future__ import annotations

import argparse
import math
import random
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
ASSET_TOOLS = Path(__file__).resolve().parent
sys.path.insert(0, str(ASSET_TOOLS))

import prehistoric_arch_v2 as arch
from verify_settlement_triangles import CAP, measure, read_glb_json

KEEP_MATERIALS = {"Mat_Frame", "Mat_Cover", "Mat_Stone", "FactionTrim", *arch.EMISSIVE_MAT_NAMES}


def strip(mesh, rings, materials, closed):
    """Build a continuous surface from profiles, shading the eaves separately."""
    vertices = [[mesh._add_v(point) for point in ring] for ring in rings]
    count = len(vertices[0])
    edge_count = count if closed else count - 1
    for lower, upper, material in zip(vertices, vertices[1:], materials):
        mi = mesh._midx(material)
        for i in range(edge_count):
            j = (i + 1) % count
            mesh._add_f([lower[i], lower[j], upper[j], upper[i]], mi)


def round_thatch(mesh, *, bottom, shoulder, top, slices, gap=None, material="cover", fringe="fray", rag=0.14, seed=0):
    """Give a tier one scalloped edge, a fold, and a narrow underside return."""
    rng = random.Random(seed)
    start, end = (gap[1], gap[0] + math.tau) if gap else (0.0, math.tau)
    angles = [start + (end - start) * i / (slices - 1 if gap else slices) for i in range(slices)]
    hem = [rag * (0.24 + 0.58 * (i % 2) + rng.random() * 0.26) for i in range(slices)]
    rings = []
    for j, (radius, z) in enumerate([(bottom[0] - 0.083, bottom[1]), bottom, shoulder, top]):
        ring = []
        for angle, drop in zip(angles, hem):
            r = radius + rng.uniform(-0.028, 0.035)
            height = z - drop if j <= 1 else z + rng.uniform(-0.025, 0.025)
            ring.append((math.cos(angle) * r, math.sin(angle) * r, height))
        rings.append(ring)
    strip(mesh, rings, (fringe, material, material), gap is None)
    if gap is not None:
        # The folded doorway edges catch light instead of ending at a paper-thin cut.
        for i, side in [(0, -1), (-1, 1)]:
            edge = [ring[i] for ring in rings[1:]]
            lining = [(x * 0.967 + side * 0.018, y * 0.971, z + 0.025) for x, y, z in edge]
            strip(mesh, [edge, lining], (fringe,), False)


def sleeping_hut(stage, mats):
    mesh = arch.CampMesh(mats)
    rng = random.Random(101 + stage * 17)
    door = -math.pi / 2
    door_gap = (door - 0.54, door + 0.54)
    mesh.knapped_stone((0, 0, 0.02), (2.42, 2.42, 0.13), "earth", seed=12, flat_top=True)
    for i in range(11):
        angle = i * math.tau / 11
        if abs((angle - door + math.pi) % math.tau - math.pi) < 0.48 or (stage == 1 and i == 6):
            continue
        radius = 2.48 + rng.uniform(-0.075, 0.06)
        mesh.knapped_stone((radius * math.cos(angle), radius * math.sin(angle), 0.15),
                          (0.48, 0.38, rng.uniform(0.21, 0.28)),
                          "stone" if i % 3 else "stone_dark", rot_z=angle, seed=100 + i)
    mesh.knapped_stone((0, -2.55, 0.085), (0.78, 0.40, 0.13), "stone", seed=190, flat_top=True)

    # Keep the dark base hide, overhanging skirt, and the two seams up to the smoke opening.
    round_thatch(mesh, bottom=(2.31, 0.12), shoulder=(2.13, 0.66), top=(1.74, 1.67),
                 slices=11, gap=door_gap, material="hide", fringe="hide_dark", rag=0.09, seed=255)
    skirt_gap = door_gap if stage == 0 else (door - 0.70, door + 0.64)
    round_thatch(mesh, bottom=(2.61, 1.34), shoulder=(2.29, 1.78), top=(1.72, 2.40),
                 slices=13, gap=skirt_gap, rag=0.19, seed=270)
    top_gap = None if stage == 0 else (-1.10, 0.38)
    round_thatch(mesh, bottom=(1.91, 2.20 if stage == 0 else 2.11), shoulder=(1.46, 2.65 if stage == 0 else 2.49),
                 top=(0.56, 3.24 if stage == 0 else 2.99), slices=12, gap=top_gap, rag=0.15, seed=280)
    if stage == 0:
        round_thatch(mesh, bottom=(0.70, 3.10), shoulder=(0.53, 3.25), top=(0.30, 3.39),
                     slices=8, material="fray", rag=0.08, seed=290)

    for i, angle in enumerate((-2.86, -2.08, -0.95, -0.15, 1.32, 2.55)):
        bx, by = 2.39 * math.cos(angle), 2.39 * math.sin(angle)
        tip = (0.35 * math.cos(angle + math.pi), 0.35 * math.sin(angle + math.pi),
               (3.67 if stage == 0 else 3.34) - (i % 3) * 0.11)
        mesh.gnarled_pole((bx, by, 0), tip, 0.085, 0.045, "frame", segs=4, steps=2, bend=0.07, seed=200 + i)

    lintel = 1.70 - stage * 0.12
    for side in (-1, 1):
        mesh.gnarled_pole((side * 0.86, -2.26, 0), (side * 0.72 + 0.03 * stage, -2.18, lintel + 0.07),
                          0.10, 0.075, "frame", segs=5, steps=2, seed=310 + side)
        mesh.curved_horn((side * 0.79, -2.32, 1.03), (-side * 0.35, -0.18, 0.81),
                         (-side * 0.51, 0.15, 0.52), 0.99, 0.072, 0.015, "bone",
                         tines=1 if side < 0 and stage == 0 else 0, seed=320 + side)
        mesh.lashing_collar((side * 0.77, -2.30, 1.11), (0.02, 0, 1), 0.106, 0.105, "lash", segs=5)
        mesh.slab((side * 0.71, -2.24, 0.80), (0.33, 0.070, 1.05), "hide",
                  rot=(0.05, 0, side * 0.23), taper=0.16, seed=340 + side)
    mesh.gnarled_pole((-0.91, -2.19, lintel), (0.91, -2.19, lintel + 0.026),
                     0.088, 0.071, "frame", segs=5, steps=2, seed=330)
    mesh.slab((0.01, -2.35, lintel - 0.12), (1.14, 0.057, 0.25), "trim", rot=(0.16, 0.06, 0), taper=0.15, seed=335)
    if stage == 0:
        mesh.gnarled_pole((1.66, -1.93, 0), (1.69, -1.92, 1.58), 0.070, 0.042, "frame", segs=4, steps=1, seed=360)
        mesh.knapped_stone((1.69, -1.97, 1.54), (0.16, 0.14, 0.17), "bone", seed=365)
    return mesh.build_mesh(f"SleepingHut_S{stage}", max_ao_dist=1.5)


def pitched_roof(mesh, *, center, length, run, eave, ridge, ridge_along_y=False, gables=True, seed=0):
    """A continuous thatch slope with a darker ridge layer and folded eaves."""
    rng = random.Random(seed)
    cx, cy = center

    def point(along, across, height):
        return (cx + across, cy + along, height) if ridge_along_y else (cx + along, cy + across, height)

    ridge_guide = [point(length * v, 0.0, ridge + rng.uniform(-0.03, 0.035)) for v in (-1, -0.5, 0, 0.5, 1)]
    for side in (-1, 1):
        hem = []
        for i, v in enumerate((-1, -0.5, 0, 0.5, 1)):
            hem.append(point(length * v, side * (run + rng.uniform(-0.020, 0.035)),
                             eave - (0.035 if i % 2 else 0.085) + rng.uniform(-0.015, 0.025)))
        hem_return = [point(length * v, side * (run - 0.063), z - 0.005)
                      for v, (_, _, z) in zip((-1, -0.5, 0, 0.5, 1), hem)]
        overlap = [point(length * v, side * run * 0.45, eave * 0.45 + ridge * 0.55 + rng.uniform(-0.03, 0.02))
                   for v in (-1, -0.5, 0, 0.5, 1)]
        profile = [hem_return, hem, overlap, ridge_guide]
        if side == (-1 if ridge_along_y else 1):
            profile = [list(reversed(row)) for row in profile]
        strip(mesh, profile, ("fray", "cover", "fray"), False)

    if gables:
        mi = mesh._midx("bark")
        for i, v in enumerate((-0.95, 0.95)):
            coords = [point(length * v, -run * 0.87, eave - 0.11),
                      point(length * v, run * 0.87, eave - 0.11),
                      point(length * v, 0, ridge - 0.05)]
            if i:
                coords.reverse()
            mesh._add_f([mesh._add_v(coord) for coord in coords], mi)
    mesh.gnarled_pole(point(-length * 1.06, 0, ridge + 0.022), point(length * 1.06, 0, ridge + 0.023),
                      0.075, 0.060, "frame", segs=5, steps=2, seed=seed + 20)


def storage_mound(stage, mats):
    mesh = arch.CampMesh(mats)
    mesh.knapped_stone((0, 0.04, 0.01), (1.28, 0.80, 0.05), "earth", seed=1108, flat_top=True)
    for course, (z, radius, count) in enumerate(((0.16, 1.0, 11), (0.38, 0.96, 9 - stage))):
        for i in range(count):
            angle = i * math.tau / count + course * 0.20
            if abs((angle + 1.5 * math.pi) % math.tau - math.pi) < 0.49:
                continue
            mesh.knapped_stone((1.32 * radius * math.cos(angle), 0.04 + 0.86 * radius * math.sin(angle), z),
                              (0.38, 0.28, 0.20), "stone" if (i + course) % 2 else "stone_dark",
                              rot_z=angle, seed=1110 + course * 20 + i)
    for i, (cy, z) in enumerate(((-0.88, 0.06), (-0.58, 0.03))):
        mesh.knapped_stone((0, cy, z), (0.51, 0.26, 0.075), "stone" if not i else "stone_dark",
                          seed=1120 + i, flat_top=True)
    for side in (-1, 1):
        mesh.slab((side * 1.32, 0.04, 0.62), (0.14, 1.56, 0.50), "bark", seed=1122 + side)
        mesh.slab((side * 0.94, -0.82, 0.60), (0.86, 0.14, 0.48), "bark", seed=1125 + side)
        mesh.gnarled_pole((side * 0.48, -0.90, 0), (side * 0.48, -0.86, 1.24),
                         0.075, 0.063, "frame", segs=4, steps=2, seed=1131 + side)
        mesh.lashing_collar((side * 0.48, -0.87, 1.12), (0, 0, 1), 0.081, 0.09, "lash", segs=5)
    mesh.slab((0, 0.86, 0.62), (2.68, 0.14, 0.50), "bark", seed=1124)
    pitched_roof(mesh, center=(0, 0.04), length=1.57, run=1.02, eave=0.84 - 0.12 * stage,
                 ridge=2.02 - 0.22 * stage, seed=1130)
    mesh.knapped_stone((0, -0.88, 1.24), (0.64, 0.20, 0.12), "stone", seed=1132, flat_top=True)
    pitched_roof(mesh, center=(0, -0.93), length=0.34, run=0.66, eave=1.23, ridge=1.58 - stage * 0.07,
                 ridge_along_y=True, gables=False, seed=1134)
    mesh.slab((0, -1.22, 1.33), (0.69, 0.045, 0.22), "trim", rot=(0.13, 0.0, -0.06), seed=1135)
    if stage == 0:
        for side in (-1, 1):
            mesh.gnarled_pole((side * 0.075, -1.20, 1.58), (side * 0.33, -1.24, 1.99),
                             0.047, 0.012, "bone", segs=4, steps=2, bend=0.055, seed=1171 + side)
    for i, (x, y, size) in enumerate(((-0.24, -0.36, 1), (0.24, -0.19, 0.80))):
        jar = [[(x + math.cos(j * math.tau / 6) * r * size, y + math.sin(j * math.tau / 6) * r * size,
                 z * size) for j in range(6)] for z, r in ((0.03, 0.13), (0.23, 0.22), (0.43, 0.14), (0.53, 0.14))]
        mesh.loft(jar, "clay", cap_top=False)
        mesh.knapped_stone((x, y, 0.53 * size), (0.11, 0.11, 0.047), "cover", seed=1158 + i)
    mesh.knapped_stone((-0.75, -0.79, 0.18), (0.18, 0.15, 0.17), "hide", seed=1159)
    for i, (y, z) in enumerate(((-0.81, 0.12), (-0.68, 0.13), (-0.76, 0.23))):
        mesh.gnarled_pole((0.75, y, z), (1.18, y, z + 0.013), 0.061, 0.051, "bark",
                         segs=4, steps=1, seed=1160 + i)
    # Grow the upper structure from the existing sill and collider footprint.
    for i, (x, y, z) in enumerate(mesh.verts):
        upper = min(1.0, max(0.0, (z - 0.30) / 1.2))
        mesh.verts[i] = (x * (1.0 + 0.045 * upper), y * (1.0 + 0.035 * upper), z + 0.22 * upper)
    return mesh.build_mesh(f"StoragePit_S{stage}", max_ao_dist=1.2)


def camp_hearth(stage, mats):
    mesh = arch.CampMesh(mats)
    rng = random.Random(401 + stage * 23)
    mesh.knapped_stone((0, 0, 0.02), (1.02, 1, 0.09), "earth", seed=410, flat_top=True)
    for i in range(10 if stage == 0 else 8):
        angle = i * math.tau / 10 + rng.uniform(-0.08, 0.08)
        r = 0.96 + stage * 0.05
        mesh.knapped_stone((r * math.cos(angle), r * math.sin(angle), 0.14 - stage * 0.019),
                          (0.28, 0.23, 0.21 - stage * 0.025), "stone" if i % 3 else "stone_dark",
                          rot_z=angle, seed=420 + i)
    for i in range(3):
        a = i * math.tau / 3.0
        mesh.knapped_stone((0.15 * math.cos(a), 0.15 * math.sin(a), 0.081),
                          (0.20, 0.14, 0.076), "ember", seed=450 + i)
    for i in range(4 if stage == 0 else 3):
        a = i * math.tau / 4.0 + 0.34
        mesh.gnarled_pole((0.70 * math.cos(a), 0.70 * math.sin(a), 0.08),
                          (-0.12 * math.cos(a), -0.12 * math.sin(a), 0.43 - 0.095 * stage),
                          0.078, 0.050, "char", segs=4, steps=1, seed=470 + i)
    apex = (stage * 0.09, -stage * 0.054, 1.54 - stage * 0.24)
    for i in range(3):
        a = i * math.tau / 3 + 0.52
        mesh.gnarled_pole((1.12 * math.cos(a), 1.12 * math.sin(a), 0.0), apex,
                         0.055, 0.033, "frame", segs=5, steps=2, seed=480 + i)
    mesh.lashing_collar(apex, (0.04, 0, 1), 0.092, 0.10, "lash", segs=5)
    x, y, z = apex[0] * 0.5, apex[1] * 0.5, 0.72 - stage * 0.095
    mesh.gnarled_pole(apex, (x, y, z + 0.145), 0.015, 0.015, "lash", segs=3, steps=1)
    pot = [[(x + math.cos(j * math.tau / 7) * r, y + math.sin(j * math.tau / 7) * r, z + dz)
            for j in range(7)] for dz, r in ((-0.12, 0.10), (0, 0.19), (0.14, 0.15), (0.14, 0.12), (0.05, 0.12))]
    mesh.loft(pot, "clay", cap_top=False)
    mesh.gnarled_pole((0.96, 0.78, 0), (0.99, 0.80, 1.23), 0.058, 0.042, "frame", segs=4, steps=2, seed=490)
    mesh.lashing_collar((0.98, 0.79, 0.95), (0, 0, 1), 0.072, 0.13, "trim", segs=5)
    for i, (a, r) in enumerate(((2.65, 1.48), (-0.52, 1.52))):
        x, y = r * math.cos(a), r * math.sin(a)
        dx, dy = -0.4 * math.sin(a), 0.4 * math.cos(a)
        mesh.gnarled_pole((x - dx, y - dy, 0.14), (x + dx, y + dy, 0.15), 0.145, 0.13,
                          "bark", segs=5, steps=1, seed=495 + i)
    return mesh.build_mesh(f"Campfire_S{stage}", max_ao_dist=1.1)


def consolidate_fixed_colors(mesh, source_palette):
    """Keep runtime tint and emission slots. Put the fixed matte shades in the baked colors."""
    old = list(mesh.materials)
    keep = [mat for mat in old if mat.name in KEEP_MATERIALS]
    fixed = arch.make_mat("Mat_FixedDetail", (1.0, 1.0, 1.0), 0.93)
    palette = {}
    for i, material in enumerate(old):
        if material in keep:
            continue
        # The Blender importer links the base port to a Color multiplication.
        # Read its authored factor from glTF rather than the unconnected socket default.
        rgba = source_palette.get(material.name)
        if rgba is None:
            shader = next(node for node in material.node_tree.nodes if node.type == "BSDF_PRINCIPLED")
            rgba = tuple(shader.inputs["Base Color"].default_value)
        palette[i] = rgba
    colors = mesh.color_attributes.active_color.data
    new_indices = []
    for polygon in mesh.polygons:
        old_index = polygon.material_index
        if old_index in palette:
            r, g, b, _ = palette[old_index]
            for corner in polygon.loop_indices:
                cr, cg, cb, alpha = colors[corner].color
                colors[corner].color = (cr * r, cg * g, cb * b, alpha)
            new_indices.append(len(keep))
        else:
            new_indices.append(keep.index(old[old_index]))
    mesh.materials.clear()
    for material in [*keep, fixed]:
        mesh.materials.append(material)
    for polygon, index in zip(mesh.polygons, new_indices):
        polygon.material_index = index


def stage_building(slug, builder, source, output_directory):
    arch.reset_scene()
    file = f"building_{slug}_o9_stages.glb"
    original = source / file
    palette = {
        mat["name"]: mat.get("pbrMetallicRoughness", {}).get("baseColorFactor", (1, 1, 1, 1))
        for mat in read_glb_json(original)["materials"]
    }
    bpy.ops.import_scene.gltf(filepath=str(original))
    mats = arch.build_palette()
    for number, name in enumerate(("Stage_Intact", "Stage_Damaged")):
        stage = bpy.data.objects[name]
        base = next(child for child in stage.children if child.name.startswith("Base_Structure"))
        mesh = builder(number, mats)
        consolidate_fixed_colors(mesh, palette)
        base.data = mesh
    output = output_directory / file
    arch.export_glb([obj for obj in bpy.data.objects if obj.parent is None], output)
    counts, whole = measure(output, "building")
    print(f"STARTER {slug}: {counts}, GLB triangles={whole}, bytes={output.stat().st_size}", flush=True)
    if max(counts.values()) > CAP:
        raise RuntimeError(f"{slug} exceeds {CAP} triangles in a visible state")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source", type=Path, required=True, help="Directory with the three existing staged building GLBs")
    parser.add_argument("--output", type=Path, required=True, help="Separate directory for the rebuilt GLBs")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    source, output = args.source.resolve(), args.output.resolve()
    if source == output:
        parser.error("Use a separate output directory to preserve the source GLBs.")
    for slug, builder in (("sleeping_hut", sleeping_hut), ("storage_pit", storage_mound), ("campfire", camp_hearth)):
        stage_building(slug, builder, source, output)


if __name__ == "__main__":
    main()
