"""Export the four Blood-Pit Arena stages in metres with Godot +Z entrances."""

import argparse
import math
import sys
from pathlib import Path

import bpy

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent / "examples"))
from generate_examples import STAGES, box_part, export_gltf, join_and_rename, mesh_part, reset, stone, timber, upright
from generate_village_building import make_flat_material


FLOOR_RADIUS = 5.25
BRAZIERS = ((-4.3, 4.3), (4.3, 4.3), (-4.3, -4.3), (4.3, -4.3))
PLINTH_HEIGHT = (0.94, 0.89, 0.63)


def ring_point(radius, angle, height):
    return radius * math.cos(angle), radius * math.sin(angle), height


def disk(name, radius, bottom, top, material, sides=24):
    angles = [math.tau * i / sides for i in range(sides)]
    vertices = [ring_point(radius, a, z) for z in (bottom, top) for a in angles]
    faces = [tuple(reversed(range(sides))), tuple(range(sides, 2 * sides))]
    for i in range(sides):
        j = (i + 1) % sides
        faces.append((i, j, sides + j, sides + i))
    return mesh_part(name, vertices, faces, material)


def floor_geometry(stage, mats):
    radius = FLOOR_RADIUS if stage < 3 else 5.10
    height = (0.045, 0.045, 0.040, 0.026)[stage]
    parts = [disk("Trampled floor", radius, -0.03, height, mats[("sand", "sand", "scorch", "ash")[stage]])]
    for i in range(12):
        if (stage == 2 and i % 3 == 1) or (stage == 3 and i % 2 == 1):
            continue
        angle = math.tau * i / 12 + math.pi / 12
        sector = [ring_point(r, angle + delta, height + 0.006) for r, delta in (
            (1.24, -0.18), (1.94, -0.18), (1.94, 0.18), (1.24, 0.18),
        )]
        parts.append(mesh_part("Ring inlay", sector, [(0, 1, 2, 3)], mats["chalk" if stage < 2 else "stone"]))
    for x, y in [(-3.3, 2.8), (2.6, 2.7), (3.1, -2.0), (-2.7, -1.7)][:stage * 2]:
        parts.append(stone((x, y, height - 0.025), (1.32, 0.72, 0.095), mats["earth" if stage == 1 else "char"], x * 0.4))
    return parts


def fence_geometry(stage, mats):
    parts = []
    for side in range(2):
        angles = [math.radians(-67 + i * 26.8 + side * 180) for i in range(6)]
        posts = []
        for i, angle in enumerate(angles):
            x, y, _ = ring_point(5.37, angle, 0.0)
            if stage == 3:
                if i % 2 == 0:
                    parts.append(timber((x, y, 0.14), ring_point(4.55, angle + 0.24, 0.13), 0.14, mats["char"], True))
                parts.append(stone((x * 1.04, y * 1.04, 0.12), (0.78, 0.49, 0.33), mats["stone"], angle))
                continue
            height = (1.54, 1.36, 0.97)[stage]
            if stage == 2 and i in (1, 4):
                height = 0.47
            lean = 0.0 if stage == 0 else (0.12 if i % 2 == 0 else -0.18) * stage
            crown = ring_point(5.37 + lean, angle + lean * 0.13, height)
            posts.append((x, y, crown))
            parts.extend([
                timber((x, y, 0.07), crown, 0.155, mats["oak" if stage < 2 else "char"], stage > 0),
                stone((x, y, 0.10), (0.61, 0.65, 0.32), mats["stone"], angle),
            ])
            if i in (0, 5) and stage < 2:
                parts.extend([
                    stone(crown, (0.37, 0.34, 0.34), mats["bone"], angle),
                    timber(crown, ring_point(5.05, angle, height + 0.30), 0.076, mats["bone"], True),
                    box_part(ring_point(5.19, angle, 0.93), (0.075, 0.52, 0.56), mats["trim"], (0.0, 0.0, angle)),
                ])
        for i, (a, b) in enumerate(zip(posts, posts[1:])):
            if (stage == 1 and i == 2) or (stage == 2 and i in (0, 1, 3)):
                continue
            for rail_z in ((0.56, 1.00) if stage < 2 else (0.35,)):
                ax, ay, _ = a
                bx, by, _ = b
                sag = 0.0 if stage == 0 else 0.13 * stage
                parts.append(timber((ax, ay, rail_z), (bx, by, rail_z - sag), 0.061, mats["reed" if stage < 2 else "bark"]))
    return parts


def brazier_geometry(stage, mats):
    parts = []
    for i, (x, y) in enumerate(BRAZIERS):
        if stage == 3:
            parts.append(stone((x, y, 0.19), (1.1, 0.84, 0.47), mats["char"], i * 0.64))
            continue
        height = PLINTH_HEIGHT[stage]
        plinth = upright(x, 0.04, height, 0.87, 0.82, mats["stone"], 0.06 * stage)
        plinth.location.y = y
        parts.extend([
            plinth,
            stone((x, y, height + 0.002), (1.03, 0.9, 0.34), mats["char"], i * 0.44),
            stone((x, y, height + 0.10), (0.59, 0.52, 0.15), mats["earth"]),
        ])
    return parts


def build(output):
    mats = reset()
    mats.update({
        name: make_flat_material(label, (*color, 1.0)) for name, label, color in (
            ("sand", "Mat_RammedSand", (0.37, 0.239, 0.122)),
            ("scorch", "Mat_ScorchedSand", (0.245, 0.159, 0.102)),
            ("ash", "Mat_CooledAsh", (0.168, 0.133, 0.113)),
        )
    })
    for stage, name in enumerate(STAGES):
        geometry = floor_geometry(stage, mats) + fence_geometry(stage, mats) + brazier_geometry(stage, mats)
        joined = join_and_rename(geometry, name)
        if stage == 3:
            continue
        for index, (x, y) in enumerate(BRAZIERS):
            mount = bpy.data.objects.new(f"ArenaBrazierMount{index}_{stage}", None)
            bpy.context.scene.collection.objects.link(mount)
            mount.parent = joined
            mount.location = (x, y, PLINTH_HEIGHT[stage] + (0.31, 0.28, 0.19)[stage])
    disk("Collider-convcolonly", FLOOR_RADIUS, -0.03, 0.045, mats["stone"])
    export_gltf(output / "buildings" / "arena_pit_stages.glb")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", type=Path, required=True)
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1:])
    build(args.out_dir)
