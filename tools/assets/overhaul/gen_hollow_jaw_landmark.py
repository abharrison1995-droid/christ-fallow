"""Export the Hollow Jaw exterior landmark: a fractured crag crown, two rock shoulders and a boulder cluster.

The pieces share the Splitstone canyon palette and the shrine's fractured hex-block construction, so the
exterior silhouette and the Shrine Cavern read as the same stone. Each model stands on its base at the
origin with its broad face toward +Z (the cave mouth's approach), and Godot fits it to the ground.

    .\\tools\\assets\\run_blender.ps1 tools\\assets\\overhaul\\gen_hollow_jaw_landmark.py --out-dir assets\\models\\environment
"""

import argparse
import math
from pathlib import Path
import random
import sys

import bpy


def point(x, y, z):
    # Author in Godot axes (Y up, +Z toward the viewer); glTF export converts Blender's Z-up back.
    return (x, -z, y)


def mat(name, color, roughness=0.95):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    return material


class Splitstone:
    def __init__(self, seed):
        self.rng = random.Random(seed)
        # Canyon sandstone in the existing regional palette, with a darker ochre seam and wind-bleached caps.
        self.rocks = [mat(name, color) for name, color in [
            ("Sandstone shade", (0.426, 0.148, 0.056)), ("Ochre seam", (0.302, 0.092, 0.029)),
            ("Sandstone bright", (0.605, 0.289, 0.122)), ("Rust fracture", (0.236, 0.104, 0.052)),
            ("Bleached cap", (0.66, 0.44, 0.27)), ("Grey fracture", (0.24, 0.19, 0.15)),
        ]]

    def block(self, label, center, size, lean=0.0, weights=(0, 0, 0, 1, 2, 2, 3, 5), cap=True):
        """A fractured hex prism standing on its base, optionally leaning along +X."""
        x, y, z = center
        rx, height, rz = size[0] / 2, size[1], size[2] / 2
        vertices = []
        rings = ((0.0, 0.9), (0.22, 1.0), (0.58, 0.94), (0.86, 0.8), (1.0, 0.5))
        for level, width in rings:
            for i in range(6):
                angle = (i + 0.25) * math.tau / 6 + self.rng.uniform(-0.12, 0.12)
                r = width * self.rng.uniform(0.84, 1.1)
                vertices.append((x + rx * r * math.cos(angle) + level * (rx * 0.1 + lean * height),
                                 # The base ring stays flat so Godot can bury it evenly below the ground.
                                 y + height * (level + self.rng.uniform(-0.06, 0.06) if level > 0.0 else 0.0),
                                 z + rz * r * math.sin(angle)))
        count = len(rings)
        faces = [tuple(reversed(range(6)))]
        for ring in range(count - 1):
            for i in range(6):
                a = ring * 6 + i
                b = ring * 6 + (i + 1) % 6
                faces += [(a, b, b + 6), (a, b + 6, a + 6)]
        faces.append(tuple(range((count - 1) * 6, count * 6)))
        indices = [self.rng.choice(weights) for _ in faces]
        if cap:
            indices[-1] = 4
        data = bpy.data.meshes.new(label)
        data.from_pydata([point(*v) for v in vertices], [], faces)
        for material in self.rocks:
            data.materials.append(material)
        for polygon, index in zip(data.polygons, indices):
            polygon.material_index = index
        data.update()
        obj = bpy.data.objects.new(label, data)
        bpy.context.collection.objects.link(obj)
        return obj

    def band(self, label, center, size):
        """A protruding strata ledge: a thin, wide block in the darker seam colour."""
        return self.block(label, center, size, weights=(1, 1, 3, 0), cap=False)

    def crown(self):
        # About 7.6 m wide, 4.6 m deep and 6.6 m tall: it sits behind the mouth and lifts the silhouette.
        self.block("Crag base", (0.0, 0.0, 0.0), (7.6, 3.1, 4.5))
        self.block("West tower", (-2.05, 0.0, -0.35), (3.3, 5.7, 3.5), lean=-0.03)
        self.block("East tower", (1.95, 0.0, 0.05), (3.1, 4.7, 3.1), lean=0.04)
        self.block("Crag core", (-0.25, 0.0, -0.75), (3.6, 4.85, 3.0))
        self.block("Riven cap", (-0.55, 4.35, -0.65), (3.7, 1.6, 2.7), lean=0.06)
        self.block("West spire", (-2.35, 5.2, -0.55), (1.65, 1.4, 1.5), lean=-0.05)
        self.band("Lower ochre seam", (0.1, 1.42, 0.25), (7.0, 0.42, 4.2))
        self.band("Upper ochre seam", (-0.6, 3.05, -0.2), (5.6, 0.36, 3.5))
        for x, z, w, h in [(3.35, 1.7, 1.7, 0.95), (-3.55, 1.45, 1.45, 0.74), (0.9, 2.15, 1.2, 0.5)]:
            self.block("Fallen fracture block", (x, 0.0, z), (w, h, w * 0.78))

    def shoulder(self):
        # About 4.3 m wide, 3.6 m deep and 4.5 m tall, leaning in toward the mouth (-X).
        self.block("Main slab", (0.0, 0.0, 0.0), (3.6, 4.1, 3.0), lean=-0.06)
        self.block("Leaning slab", (0.95, 0.0, 0.8), (2.2, 2.8, 2.0), lean=-0.1)
        self.block("Slab cap", (-0.35, 3.45, -0.2), (2.4, 1.1, 2.0), lean=-0.08)
        self.band("Shoulder seam", (0.1, 1.9, 0.05), (3.4, 0.34, 2.9))
        for x, z, w, h in [(-1.55, 1.3, 1.05, 0.62), (1.7, -0.9, 1.2, 0.8)]:
            self.block("Foot block", (x, 0.0, z), (w, h, w * 0.85))

    def boulders(self):
        # About 3.4 m by 2.8 m and 1.4 m tall: rounded scree boulders at the approach.
        for x, z, w, h, d in [(0.0, 0.0, 2.0, 1.35, 1.7), (1.3, 0.62, 1.25, 0.82, 1.1),
                              (-1.12, 0.42, 1.05, 0.62, 0.9), (0.28, -0.92, 1.3, 0.9, 1.0),
                              (-0.6, 1.1, 0.62, 0.34, 0.55)]:
            self.block("Boulder", (x, 0.0, z), (w, h, d), weights=(0, 0, 2, 2, 3, 5))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", required=True, type=Path)
    opts = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    opts.out_dir.mkdir(parents=True, exist_ok=True)
    for label, build, seed in [("hollow_jaw_crag_crown", "crown", 6101), ("hollow_jaw_crag_shoulder", "shoulder", 6102),
                               ("hollow_jaw_boulder_cluster", "boulders", 6103)]:
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        getattr(Splitstone(seed), build)()
        bpy.ops.export_scene.gltf(filepath=str(opts.out_dir / (label + ".glb")), export_format="GLB",
                                 export_animations=False)


if __name__ == "__main__":
    main()
