# Blender 4.5 -b --factory-startup -P tools/assets/generate_combat_weapons.py
# Grip at zero, Blender Z becomes Godot +Y. The cutting edge faces +X.
import math
from pathlib import Path
import re
import bpy

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / 'assets/models/gear/combat'
SOURCE = (ROOT / 'scripts/entities/weapon_geometry.gd').read_text(encoding='utf8')
COLORS = {
    'Wood': '92512d', 'DarkWood': '552b1c', 'AshWood': 'ba7745', 'CutWood': 'dfad69',
    'Leather': '4a2723', 'Ochre': 'b33f21', 'Sinew': 'efbf7b', 'Bone': 'e5c18a',
    'Ivory': 'fff0c6', 'OldBone': 'b17442', 'Flint': '536878', 'FlintEdge': '9cbac2',
    'Slate': '736866', 'Chert': 'b79a7b', 'Obsidian': '231932', 'Glass': '69568e',
}


class Weapon:
    def __init__(self):
        self.vertices, self.faces, self.tints = [], [], []

    def face(self, tint, *indices):
        self.faces.append(indices)
        self.tints.append(tint)

    def rings(self, profile, tint, n=6, accent=None, slope=0):
        # Rings (height, radius, optional centre x, depth). Allow a single apex.
        prev = None
        for row in profile:
            z, r, x, depth = (list(row) + [0, 0])[:4]
            ring = []
            for k in range(n if r else 1):
                a = k * math.tau / n
                dx = r * math.cos(a)
                ring.append(len(self.vertices))
                self.vertices.append((x + dx, (depth or r)*math.sin(a), z + slope*dx))
            if prev is None:
                self.face(tint, *reversed(ring))
            else:
                for k in range(n):
                    mat = accent if accent and k in (1, n-2) else tint
                    quad = [prev[k-1], prev[k], ring[k % len(ring)]]
                    if r:
                        quad.append(ring[k-1])
                    self.face(mat, *quad)
            prev = ring
        if len(prev) > 1:
            self.face(tint, *prev)

    def wrap(self, z, radius, width, color, slope=0):
        self.rings([(z, radius), (z+width, radius)], color, 5, slope=slope)

    def blade(self, base, top, profile, stone, bevel, thick):
        # Raised central arris and light-catching bevel on each face.
        rings = []
        for i, (t, left, right) in enumerate(profile):
            z = base + t*(top-base)
            span = right-left
            middle = left + span*(.43 if i % 2 else .31)
            ring = []
            for x, y in [(right, 0), (right-span*.16, .6), (middle, 1),
                         (left, 0), (middle, -1), (right-span*.16, -.6)]:
                ring.append(len(self.vertices))
                self.vertices.append((x, y*thick*(.74 if i % 2 else 1), z))
            if rings:
                prev = rings[-1]
                for k in range(6):
                    a, b, c, d = prev[k-1], prev[k], ring[k], ring[k-1]
                    col = bevel if k in (0, 1) else stone
                    self.face(col, a, b, c)
                    self.face(bevel if k in (2, 5) and i % 3 == 1 else col, a, c, d)
            rings.append(ring)
        self.face(stone, *reversed(rings[0]))
        apex = len(self.vertices)
        self.vertices.append((0, 0, top))
        for k in range(6):
            self.face(bevel if k in (0, 1) else stone, ring[k-1], ring[k], apex)

    def export(self, key):
        name = key.lower()
        mesh = bpy.data.meshes.new(name)
        mesh.from_pydata(self.vertices, [], self.faces)
        mesh.update()
        mats = list(dict.fromkeys(self.tints))
        for mat in mats:
            mesh.materials.append(bpy.data.materials[mat])
        uv = mesh.uv_layers.new()
        for poly, tint in zip(mesh.polygons, self.tints):
            poly.material_index = mats.index(tint)
            axis = max(range(3), key=lambda i: abs(poly.normal[i]))
            for loop in poly.loop_indices:
                x, y, z = self.vertices[mesh.loops[loop].vertex_index]
                uv.data[loop].uv = ((y if axis == 0 else x)*6, (y if axis == 2 else z)*3)
        mesh.calc_loop_triangles()
        cost = len(mesh.loop_triangles)
        assert cost <= 250, (name, cost)
        obj = bpy.data.objects.new(name, mesh)
        bpy.context.collection.objects.link(obj)
        obj.select_set(True)
        bpy.ops.export_scene.gltf(filepath=str(OUT / (name+'.glb')), use_selection=True,
                                  export_format='GLB', export_yup=True, export_animations=False)
        obj.select_set(False)
        print('BUDGET', key, cost)


def build(key, material, tip, butt, radius):
    w = Weapon()
    dart = key.endswith('JAVELIN')
    pole = dart or key.endswith('SPEAR')
    knife = 'KNIFE' in key or key in ('FLINT_DIRK', 'DEEP_SHIV')
    cleaver = key.endswith('CLEAVER')
    crude = key.startswith('CRUDE')
    crafted = 'CRAFTED' in key or key in ('GREAT_SPEAR', 'BARBED_JAVELIN')
    wood = 'AshWood' if crude else 'DarkWood' if crafted or 'DINO' in key else 'Wood'
    r = .015 if dart else .018
    if pole:
        depth = (.32 if 'DINO' in key else .245 if crafted else .195) * (.8 if dart else 1)
    elif knife:
        depth = tip - .068
    elif cleaver:
        depth = min(.32, tip * (.43 if crafted else .39))
    else:
        depth = .225 if crude else .285
    z = tip-depth
    w.rings([(-butt, r*.82), (-butt+.025, r*1.1), (-butt+.055, r),
             (z, r*1.12), (z+.035, r*.9)], wood, accent='Wood' if wood != 'Wood' else 'AshWood')
    if not crude:
        w.wrap(-butt+.022, .021, .021, 'Ochre' if crafted else 'Leather')
    if not dart:
        start = max(-butt+.045, -.225)
        end = .018 if knife else (.42 if pole else .078)
        w.wrap(start, .020, end-start, 'Leather' if not crude else 'OldBone')
        w.wrap(end-.024, .021, .015, 'Ochre' if not crude else 'Sinew', .31)
    if pole:
        if crude:
            w.rings([(z,.023), (z+depth*.42,.019), (tip,0)], 'CutWood', 5, 'Wood')
        elif 'TOOTH' in key:
            # Single curved taper. The point stays on the swept centreline.
            dino = 'DINO' in key
            w.rings([(z,.024), (z+depth*.15,radius,0,radius*.76),
                     (z+depth*.39,radius*.91,-.009,radius*.60),
                     (z+depth*.72,radius*.55,-.018 if dino else .01,radius*.33),
                     (z+depth*.90,radius*.23,-.012 if dino else .008), (tip,0)],
                    'Bone' if dino else 'Ivory', 7, 'Ivory' if dino else 'OldBone')
            w.wrap(z+.008, radius*.95, .028, 'OldBone')
        else:
            a = radius if crafted else radius*.78
            rows = [(0,-.02,.02), (.19,-a,a), (.43,-a*.92,a*.92),
                    (.68,-a*.59,a*.59), (.86,-a*.30,a*.30)]
            if dart and crafted:
                rows[1] = (.09,-a,a)
                rows[2] = (.28,-a*.61,a*.61)
            w.blade(z, tip, rows, 'Flint', 'FlintEdge', .015)
    elif cleaver or knife:
        stone, bevel = {'bone': ('Bone','Ivory'), 'stone': ('Slate','Chert'),
                        'obsidian': ('Obsidian','Glass')}.get(material, ('Flint','FlintEdge'))
        if cleaver:
            heel = .11 if crude else .24 if crafted else .18
            rows = [(0,-.025,.019), (heel,-.049,.043), (heel+.09,-.055,radius*.94),
                    (.55,-.051 if material == 'bone' else -.069,radius),
                    (.79,-.065 if crafted else -.046,radius*.98),
                    (.93,-.052,.072 if material == 'obsidian' else .046)]
            w.blade(z, tip, rows, stone, bevel, .029)
        else:
            a = radius * (.72 if key == 'DEEP_SHIV' else 1)
            rows = [(0,-.018,.017), (.16,-a*.77,a), (.47,-a*.89 if crude else -a*.6,a*.92),
                    (.73,-a*.73 if material == 'bone' else -a*.48,a*(.48 if crafted else .81)),
                    (.87,-a*.4,a*.52)]
            w.blade(z, tip, rows, stone, bevel, .012)
    elif material == 'wood':
        a = .048 if crude else radius
        w.rings([(z,.024), (z+.105,a*.81,.009), (tip-.048,a),
                 (tip-.018,a*.87), (tip,.026)], wood, 7, 'CutWood')
    elif material == 'stone':
        w.rings([(z,.026), (z+.10,.076), (tip-.11,radius), (tip-.03,.076),
                 (tip,.044)], 'Slate', 7, 'Chert')
    else:
        a = .068 if 'BARBED' in key else radius
        w.rings([(z,.023), (z+.075,.045), (tip-.13,.041),
                 (tip-.065,a), (tip-.024,a*.87), (tip,.035)],
                'Slate' if key == 'GLOOM_CLUB' else 'Bone', 6, 'OldBone')
        if 'BARBED' in key:
            for side in (-1,1):
                w.rings([(tip-.16,.012,side*.049), (tip-.13,.032,side*.05),
                         (tip-.05,0,side*.09)], 'Ivory', 4)
    if not crude:
        collar = .022 if knife or dart else .029
        w.wrap(z-.047, collar, .059, 'Leather')
        w.wrap(z-.04, collar+.002, .015, 'Sinew', -.45)
        w.wrap(z-.012, collar+.003, .016, 'Ochre' if crafted or 'DINO' in key else 'Sinew', .41)
    w.export(key)


if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    OUT.mkdir(parents=True, exist_ok=True)
    for name, h in COLORS.items():
        mat = bpy.data.materials.new(name)
        mat.diffuse_color = [pow(int(h[i:i+2],16)/255, 2.2) for i in (0,2,4)] + [1]
        mat.roughness = .87
    for key, frame, mat, length in re.findall(r'"(\w+)": \["(\w+)", "([^"]+)", [\d.]+, ([\d.]+),', SOURCE):
        block = SOURCE.split('"'+frame+'": {', 1)[1].split('}', 1)[0]

        def value(field):
            return float(re.search('"'+field+r'": ([\d.]+)', block)[1])
        tip = float(length)*value('tip_ahead_m')/value('length_m')
        build(key, mat, tip, float(length)-tip, value('head_radius'))
