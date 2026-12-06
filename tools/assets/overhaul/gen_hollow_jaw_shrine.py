"""Export the painted outcrop, stone seal, fractured ledges, wall strata, painted panel and wet floor for Shrine Cavern."""

import argparse
import math
from pathlib import Path
import random
import sys

import bpy


def point(x, y, z):
    return (x, -z, y)


def mat(name, color, roughness=0.96, glow=0.0):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1)
    material.use_nodes = True
    shader = material.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*color, 1)
    shader.inputs["Roughness"].default_value = roughness
    if glow:
        shader.inputs["Emission Color"].default_value = (*color, 1)
        shader.inputs["Emission Strength"].default_value = glow
    material.use_backface_culling = False
    return material


def mesh(name, vertices, faces, materials, indices=None, parent=None):
    data = bpy.data.meshes.new(name)
    data.from_pydata([point(*v) for v in vertices], [], faces)
    for material in materials:
        data.materials.append(material)
    if indices is not None:
        for polygon, index in zip(data.polygons, indices):
            polygon.material_index = index
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    if parent is not None:
        obj.parent = parent
    return obj


def group(name):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    return obj


class ShrineStone:
    def __init__(self):
        self.rng = random.Random(7559)
        self.rocks = [mat(name, color) for name, color in [
            ("Ochre chalk", (0.29, 0.19, 0.116)), ("Dark rust", (0.161, 0.082, 0.043)),
            ("Grey fracture", (0.182, 0.158, 0.133)), ("Red silt", (0.289, 0.136, 0.061)),
            ("Soot", (0.067, 0.048, 0.039)), ("Pale strata", (0.34, 0.245, 0.16)),
        ]]
        self.ochre = mat("Crushed ochre", (0.385, 0.105, 0.037), glow=0.085)
        self.russet = mat("Iron oxide wash", (0.238, 0.078, 0.041), glow=0.055)
        self.ash = mat("Chalk and ash", (0.488, 0.355, 0.212), glow=0.06)
        self.ember = mat("Hot charcoal", (0.79, 0.162, 0.02), glow=2.3)
        # Standing seep water stays dark but glossy, so the torch picks out its edge.
        self.water = mat("Standing seep water", (0.032, 0.028, 0.024), roughness=0.07)
        self.damp = mat("Damp silt rim", (0.085, 0.058, 0.04), roughness=0.34)

    def block(self, label, center, size, parent=None, pale=False):
        x, y, z = center
        rx, height, rz = size[0] / 2, size[1], size[2] / 2
        vertices = []
        for level, width in ((0.0, 0.82), (0.26, 1), (0.75, 0.88), (1.0, 0.52)):
            for i in range(6):
                angle = (i + 0.25) * math.tau / 6 + self.rng.uniform(-0.1, 0.1)
                r = width * self.rng.uniform(0.85, 1.1)
                vertices.append((x + rx * r * math.cos(angle) + level * rx * 0.11,
                                 y + height * max(0, level + self.rng.uniform(-0.065, 0.065)),
                                 z + rz * r * math.sin(angle)))
        faces = [tuple(reversed(range(6)))]
        for ring in range(3):
            for i in range(6):
                a = ring * 6 + i
                b = ring * 6 + (i + 1) % 6
                faces += [(a, b, b + 6), (a, b + 6, a + 6)]
        faces.append(tuple(range(18, 24)))
        weights = [0, 0, 2, 2, 5] if pale else [0, 1, 2, 2, 3, 4, 5]
        return mesh(label, vertices, faces, self.rocks, [self.rng.choice(weights) for _ in faces], parent)

    def slab(self, label, center, size, pale=False):
        """A flat-fronted fractured slab for strata courses: four jittered sides, slightly bellied at mid-height."""
        x, y, z = center
        rx, height, rz = size[0] / 2, size[1], size[2] / 2
        vertices = []
        for level, inset in ((0.0, 0.96), (0.45, 1.0), (1.0, 0.9)):
            for sx, sz in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                vertices.append((x + sx * rx * inset + self.rng.uniform(-0.05, 0.05) * rx,
                                 y + height * level + (self.rng.uniform(-0.04, 0.04) * height if level else 0.0),
                                 z + sz * rz * inset + self.rng.uniform(-0.035, 0.035)))
        faces = [(3, 2, 1, 0)]
        for ring in range(2):
            for i in range(4):
                a = ring * 4 + i
                b = ring * 4 + (i + 1) % 4
                faces += [(a, b, b + 4), (a, b + 4, a + 4)]
        faces.append((8, 9, 10, 11))
        weights = [0, 0, 2, 2, 5] if pale else [0, 1, 2, 2, 3, 4, 5]
        return mesh(label, vertices, faces, self.rocks, [self.rng.choice(weights) for _ in faces])

    @staticmethod
    def paint_plane(x, y):
        return 1.02 + 0.068 * x - 0.13 * y

    def paint(self, label, coords, color):
        vertices = [(x, y, self.paint_plane(x, y) + 0.009) for x, y in coords]
        mesh(label, vertices, [tuple(range(len(coords)))], [color])

    def line(self, label, coords, thickness, color):
        for i, ((ax, ay), (bx, by)) in enumerate(zip(coords, coords[1:])):
            length = math.hypot(bx - ax, by - ay)
            d = thickness * self.rng.uniform(0.73, 1.16) * 0.5 / length
            dx, dy = (by - ay) * d, (ax - bx) * d
            self.paint(f"{label}_{i}", [(ax + dx, ay + dy), (bx + dx, by + dy),
                                       (bx - dx, by - dy), (ax - dx, ay - dy)], color)

    def altar(self):
        panel = [(-3.15, 0.11), (-3.45, 1.03), (-2.93, 2.81), (-2.17, 3.31),
                 (-0.31, 3.69), (1.18, 3.49), (2.56, 3.25), (3.44, 2.64),
                 (3.35, 1.47), (2.93, 0.66), (2.49, 0.12)]
        front = [(x, y, self.paint_plane(x, y)) for x, y in panel]
        count = len(front)
        back = [(x * 1.12, y * 1.18, -1.9) for x, y in panel]
        faces = [tuple(range(count))]
        faces += [(i, (i + 1) % count, (i + 1) % count + count, i + count) for i in range(count)]
        mesh("Painted bedrock", front + back, faces, self.rocks, [5] + [self.rng.randrange(5) for _ in panel])
        self.block("Fractured outer shoulder L", (-3.95, 0, -0.25), (3.1, 4.5, 2.3))
        self.block("Fractured outer shoulder R", (3.74, 0, -0.56), (2.83, 3.4, 2.7))
        self.block("Slipped upper ledge", (0.28, 3.36, -1.02), (7.16, 1.5, 2.34))
        for x, z in [(-4.3, 0.75), (-3.26, 0.89), (2.90, 0.90), (3.58, 0.87), (4.46, 0.02)]:
            self.block("Foot of the fault", (x, 0, z), (1.5, 0.56, 1.02))

        # A mammoth hunt painted directly on the exposed plane.
        shape = [(-1.14, 2.19), (-0.91, 2.63), (-0.52, 2.91), (-0.06, 3.02),
                 (0.49, 2.95), (0.93, 2.81), (1.24, 2.81), (1.49, 2.64), (1.65, 2.53),
                 (1.67, 2.34), (1.77, 2.0), (1.94, 1.84), (2.12, 1.88), (2.17, 1.99),
                 (2.25, 1.94), (2.22, 1.79), (2.04, 1.72), (1.82, 1.75), (1.61, 1.94),
                 (1.48, 2.17), (1.26, 2.2), (1.19, 1.71), (0.99, 1.69), (0.91, 2.14),
                 (0.69, 1.74), (0.49, 1.75), (0.55, 2.15), (-0.32, 2.13), (-0.44, 1.62),
                 (-0.64, 1.6), (-0.67, 2.06), (-0.86, 1.63), (-1.07, 1.59), (-0.97, 2.16)]
        self.paint("Mammoth in red ochre", shape, self.ochre)
        self.line("Tusk", [(1.43, 2.30), (1.67, 2.20), (1.95, 2.27), (2.08, 2.49)], 0.084, self.ash)
        self.line("Near tusk", [(1.47, 2.18), (1.72, 2.13), (2.01, 2.24), (2.22, 2.43)], 0.059, self.ash)
        self.line("Mammoth tail", [(-1.03, 2.48), (-1.30, 2.31), (-1.39, 2.10)], 0.092, self.russet)
        for x, y, scale in [(-2.2, 1.41, 1), (-1.68, 1.09, 0.77), (2.48, 1.21, 0.64)]:
            self.paint("Hunter head", [(x - 0.075 * scale, y + 0.30 * scale),
                                      (x, y + 0.37 * scale), (x + 0.086 * scale, y + 0.29 * scale),
                                      (x, y + 0.224 * scale)], self.russet)
            self.line("Hunter", [(x - 0.17 * scale, y - 0.24 * scale), (x, y + 0.01 * scale),
                                  (x + 0.13 * scale, y - 0.25 * scale)], 0.068, self.russet)
            self.line("Hunter body", [(x, y), (x, y + 0.24 * scale)], 0.076, self.ochre)
            self.line("Hunter arms", [(x - 0.17 * scale, y + 0.073 * scale), (x, y + 0.20 * scale),
                                       (x + 0.21 * scale, y + 0.14 * scale)], 0.063, self.ochre)
            self.line("Hunter spear", [(x - 0.25 * scale, y + 0.02 * scale),
                                        (x + 0.46 * scale, y + 0.46 * scale)], 0.038, self.russet)
        for i in range(20):
            x = -2.6 + i * 0.12 + self.rng.uniform(-0.04, 0.04)
            y = 2.98 + math.sin(i * 0.29) * 0.22
            r = self.rng.uniform(0.020, 0.043)
            self.paint("Pigment dots", [(x - r, y), (x, y + r), (x + r, y), (x, y - r)], self.ash)

        # The small offering rests on its own low stone shelf in front of the painting.
        self.block("Offering pedestal", (1.5, 0, 1.84), (2.7, 0.38, 1.41), pale=True)
        offering = group("OfferingFlint")
        for i in range(9):
            x = self.rng.uniform(0.91, 2.05)
            z = self.rng.uniform(1.60, 2.10)
            self.block("Flint blade", (x, 0.33, z), (0.23 + i * 0.008, 0.11, 0.26), offering, pale=True)

    def gate(self):
        # Godot's runtime keeps the seal separate from the open passage and jambs.
        for side in (-1, 1):
            x = side * 2.74
            self.block("Footing", (x, 0, 0), (1.79, 2.33, 2.24))
            self.block("Fractured jamb", (x, 1.90, -0.12), (1.50, 2.90, 2.04), pale=True)
            self.block("Shoulder seam", (x * 1.09, 4.1, -0.25), (1.8, 1.36, 2.5))
        self.block("Sheared lintel", (0, 4.19, -0.045), (7.36, 1.75, 2.43))
        self.block("Rock cap", (0.13, 5.0, -0.39), (6.83, 1.12, 2.08))
        for x in (-2.31, 2.31):
            self.block("Ochre return marker", (x, 0.06, 1.20), (0.41, 1.1, 0.39), pale=True)
            mesh("Marker coals", [(x - .10, .53, 1.37), (x + .13, .58, 1.38),
                                 (x + .06, .83, 1.35), (x - .09, .76, 1.34)], [(0, 1, 2, 3)], [self.ember])
        seal = group("Seal")
        front = [(-2.51, 0.0, 0.40), (-2.45, 2.92, 0.49), (-1.9, 4.03, 0.30),
                 (-0.71, 3.86, 0.49), (0.38, 4.06, 0.32), (2.42, 3.93, 0.51),
                 (2.52, 1.16, 0.48), (2.51, 0, 0.40), (-0.13, 1.86, 0.71)]
        mesh("Wedged stone", front, [(i, (i + 1) % 8, 8) for i in range(8)],
             self.rocks, [2, 1, 3, 5, 3, 2, 4, 2], seal)
        rear = [(x, y, -0.42 - z * 0.06) for x, y, z in front]
        mesh("Seal reverse", rear, [(8, (i + 1) % 8, i) for i in range(8)],
             self.rocks, [1, 2, 0, 1, 2, 4, 2, 4], seal)
        rim = front[:8] + rear[:8]
        mesh("Riven edges", rim, [(i, i + 8, (i + 1) % 8 + 8, (i + 1) % 8) for i in range(8)],
             self.rocks, [2, 1, 2, 0, 2, 2, 3, 0], seal)

    def ledges(self):
        for i, spec in enumerate([((-1.0, 0, 0.05), (2.8, 1.25, 1.72)), ((0.34, 0, -0.02), (3.55, 2.02, 2.54)),
                                  ((1.41, 0, 0.64), (1.81, 0.79, 1.34)), ((0.57, 1.20, -0.23), (2.4, 1.72, 1.99)),
                                  ((-0.40, 1.36, -0.58), (1.6, 2.61, 1.55)), ((-1.85, 0, 0.73), (0.85, 0.46, 0.72))]):
            self.block(f"Splitstone ledge {i + 1}", *spec)


    def strata(self):
        """Two fractured strata courses about 8 m long. The origin is the nominal wall line; the courses jut about
        0.6 m into the chamber (+Z) and run 1.2 m back into the rock, so they never float off a recessed wall."""
        for tier, (y, thick, front, back) in enumerate([(0.0, 0.62, 0.62, -1.2), (1.05, 0.42, 0.38, -1.2)]):
            x = -4.0
            i = 0
            while x < 4.0:
                length = self.rng.uniform(1.25, 2.05)
                cx = min(x + length / 2, 4.0 - length / 4)
                depth = front - back
                self.slab(f"Strata course {tier + 1}.{i + 1}", (cx, y + self.rng.uniform(-0.05, 0.05),
                          back + depth / 2 + self.rng.uniform(-0.06, 0.0)),
                          (length * 1.04, thick * self.rng.uniform(0.86, 1.12), depth), pale=tier == 1)
                x += length * 0.92
                i += 1

    def panel(self):
        """A painted wall outcrop about 3.2 m wide and 2.1 m tall: hand stencils, an aurochs, and pigment rows."""
        outline = [(-1.62, 0.0), (-1.72, 0.94), (-1.38, 1.86), (-0.42, 2.12), (0.81, 2.04),
                   (1.55, 1.62), (1.68, 0.71), (1.44, 0.0)]
        plane = lambda x, y: 0.42 - 0.035 * x - 0.07 * y
        front = [(x, y, plane(x, y)) for x, y in outline]
        back = [(x * 1.1, y * 1.06, -1.3) for x, y in outline]
        count = len(outline)
        faces = [tuple(range(count))]
        faces += [(i, (i + 1) % count, (i + 1) % count + count, i + count) for i in range(count)]
        faces.append(tuple(reversed(range(count, 2 * count))))
        mesh("Painted panel face", front + back, faces, self.rocks, [5] + [self.rng.randrange(5) for _ in outline] + [1])
        self.block("Panel foot L", (-1.35, 0, 0.12), (1.1, 0.48, 0.86))
        self.block("Panel foot R", (1.28, 0, 0.2), (0.92, 0.36, 0.7))

        def paint(label, coords, color):
            mesh(label, [(x, y, plane(x, y) + 0.008) for x, y in coords], [tuple(range(len(coords)))], [color])

        def stencil(x, y, scale, color):
            # A blown-pigment hand: palm and four fingers splayed upward, thumb to the side.
            paint("Hand palm", [(x - 0.07 * scale, y), (x + 0.07 * scale, y), (x + 0.08 * scale, y + 0.13 * scale),
                                (x - 0.08 * scale, y + 0.13 * scale)], color)
            for fx, lean, length in [(-0.06, -0.03, 0.15), (-0.02, -0.01, 0.18), (0.02, 0.01, 0.17), (0.06, 0.03, 0.13)]:
                bx, by = x + fx * scale, y + 0.13 * scale
                tx, ty = bx + lean * scale, by + length * scale
                paint("Hand finger", [(bx - 0.016 * scale, by), (bx + 0.016 * scale, by),
                                      (tx + 0.013 * scale, ty), (tx - 0.013 * scale, ty)], color)
            paint("Hand thumb", [(x - 0.07 * scale, y + 0.04 * scale), (x - 0.07 * scale, y + 0.09 * scale),
                                 (x - 0.17 * scale, y + 0.15 * scale), (x - 0.18 * scale, y + 0.11 * scale)], color)

        for x, y, scale, color in [(-1.05, 1.18, 1.0, self.ochre), (-0.72, 1.36, 0.92, self.russet),
                                   (-1.18, 0.72, 0.86, self.ash), (1.12, 1.25, 0.95, self.ochre)]:
            stencil(x, y, scale, color)
        aurochs = [(-0.32, 1.12), (-0.18, 1.34), (0.18, 1.42), (0.52, 1.36), (0.68, 1.46), (0.80, 1.44),
                   (0.78, 1.30), (0.66, 1.22), (0.62, 1.02), (0.52, 1.02), (0.48, 1.18), (0.12, 1.16),
                   (0.06, 0.98), (-0.04, 0.98), (-0.08, 1.14), (-0.24, 1.0), (-0.34, 1.0)]
        paint("Aurochs in iron oxide", aurochs, self.russet)
        for i, (ax, ay, bx, by) in enumerate([(0.70, 1.45, 0.62, 1.60), (0.78, 1.45, 0.90, 1.58)]):
            paint("Aurochs horn", [(ax, ay), (ax + 0.03, ay), (bx + 0.015, by), (bx - 0.015, by)], self.ash)
        for row, y in enumerate((0.48, 1.78)):
            for i in range(14):
                x = -0.9 + i * 0.14 + self.rng.uniform(-0.03, 0.03)
                r = self.rng.uniform(0.022, 0.04)
                yy = y + math.sin(i * 0.6 + row) * 0.05
                paint("Pigment dots", [(x - r, yy), (x, yy + r), (x + r, yy), (x, yy - r)], self.ash if row else self.ochre)

    def wet(self):
        """A seep pool about 2.6 m by 1.7 m lying flat on the floor, with a damp silt rim."""
        points = []
        for i in range(14):
            angle = i * math.tau / 14
            r = self.rng.uniform(0.82, 1.08)
            points.append((math.cos(angle) * 1.3 * r, math.sin(angle) * 0.85 * r))
        rim = [(x * 1.22, z * 1.25) for x, z in points]
        count = len(points)
        vertices = [(x, 0.004, z) for x, z in rim] + [(x, 0.009, z) for x, z in points]
        faces = [(i, (i + 1) % count, (i + 1) % count + count, i + count) for i in range(count)]
        mesh("Damp rim", vertices, [tuple(reversed(f)) for f in faces], [self.damp])
        mesh("Seep water", [(x, 0.009, z) for x, z in points], [tuple(reversed(range(count)))], [self.water])


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", required=True, type=Path)
    opts = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    opts.out_dir.mkdir(parents=True, exist_ok=True)
    for label, build in [("shrine_altar", "altar"), ("shrine_return_gate", "gate"), ("shrine_splitstone_ledge", "ledges"),
                         ("shrine_wall_strata", "strata"), ("shrine_painted_panel", "panel"), ("shrine_wet_patch", "wet")]:
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.object.delete(use_global=False)
        forge = ShrineStone()
        getattr(forge, build)()
        bpy.ops.export_scene.gltf(filepath=str(opts.out_dir / (label + ".glb")), export_format="GLB",
                                 export_animations=False)


if __name__ == "__main__":
    main()
