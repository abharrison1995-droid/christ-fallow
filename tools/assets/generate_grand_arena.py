"""Blender 4.5 LTS. Stage a four-state Grand Arena for the Q3A fitting review."""
import argparse
from math import cos, sin, pi, tau, floor
from pathlib import Path
from random import Random
import sys

import bpy
from mathutils import Vector

parser = argparse.ArgumentParser()
parser.add_argument("--out-dir", required=True, type=Path)
out = parser.parse_args(sys.argv[sys.argv.index("--") + 1:]).out_dir
out.mkdir(parents=True, exist_ok=True)
bpy.ops.wm.read_factory_settings(use_empty=True)
bark, log, end, hide = "492e24", "845138", "bf8852", "c39057"
rock, slate, sand, ash = "988066", "554940", "ae8051", "362722"
red, blue, bone = "a32f20", "17636b", "f5ddb0"
step = tau / 24


def surface(kind):
    # Small repeating albedo tiles. Grain and mortar are authored in local metres.
    noise = Random(639)
    tile = bpy.data.images.new(kind, width=128, height=128, alpha=False)
    pixels = []
    for y in range(128):
        for x in range(128):
            u, v = x/128, y/128
            shade = noise.uniform(.89, 1)
            if kind == "Fieldstone":
                course = y + int(2*sin(tau*u*2) + sin(tau*u*4))
                row = course // 16
                offset = int(2*sin(v*tau*3 + row) + .5)
                joint = (x + offset + 11*row) % 32
                shade *= .94 + .06*cos(floor((x+offset+11*row)/32)*pi + row)
                if joint < 2 or course%16 < 2:
                    shade *= .51
                elif joint == 2 or course%16 == 2:
                    shade *= 1.1
                if row == 6:
                    shade *= .71
            elif kind == "Splitwood":
                line = x + 1.7*sin(tau*v)*cos(tau*u*2)
                shade *= .85 + .12*sin(line*2.1) + .06*cos(line*.4)
                if x%16 < 2:
                    shade *= .5
                elif x%16 == 2:
                    shade *= 1.17
            else:
                shade *= .93 + .009*sin(tau*(2*u+v)) + .007*cos(tau*(u-3*v))
                if noise.random() < .012:
                    shade *= .74
            pixels.extend([min(1, shade)] * 3 + [1])
    tile.pixels.foreach_set(pixels)
    tile.pack()
    mat = bpy.data.materials.new(kind)
    mat.use_nodes = True
    mat.use_backface_culling = False
    tree = mat.node_tree
    bsdf = tree.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = .98
    tex = tree.nodes.new("ShaderNodeTexImage")
    tex.image = tile
    tex.interpolation = 'Closest'
    tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    return mat


materials = [surface(name) for name in ("Pigment", "Fieldstone", "Splitwood")]


def node(name, parent=None, mesh=None):
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    return obj


def polar(a, r, z):
    return (r * sin(a), -r * cos(a), z)


def face(color, *points, tile=0):
    tiles.append(tile)
    start = len(vertices)
    vertices.extend(points)
    faces.append(list(range(start, len(vertices))))
    light = rng.uniform(.76, 1.04) if color != sand else .79
    colors.append(tuple(min(1, (v / 255) ** 2.2 * light) for v in bytes.fromhex(color)) + (1,))


def finish(name, parent):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    for material in materials:
        mesh.materials.append(material)
    uv = mesh.uv_layers.new()
    for poly, tile in zip(mesh.polygons, tiles):
        poly.material_index = tile
        for idx, vert in zip(poly.loop_indices, poly.vertices):
            x, y, z = vertices[vert]
            if abs(poly.normal.z) > .75:
                uv.data[idx].uv = (x/5, y/5)
            else:
                tangent = x*poly.normal.y - y*poly.normal.x
                uv.data[idx].uv = (tangent/3.6, z/4)
    attr = mesh.color_attributes.new(name="Pigment", type="FLOAT_COLOR", domain="CORNER")
    for poly, color in zip(mesh.polygons, colors):
        for idx in poly.loop_indices:
            attr.data[idx].color = color
    node(name, parent, mesh)
    vertices.clear()
    faces.clear()
    colors.clear()
    tiles.clear()


def beam(p, q, radius, color, sides=4):
    a, b = Vector(p), Vector(q)
    axis = (b - a).normalized()
    u = axis.cross(Vector((0, 0, 1)) if abs(axis.z) < .95 else Vector((0, 1, 0))).normalized()
    v = axis.cross(u)
    offsets = [radius * (cos(i*tau/sides + pi/4)*u + sin(i*tau/sides + pi/4)*v) for i in range(sides)]
    for i, r in enumerate(offsets):
        t = offsets[(i+1) % sides]
        face(color, a+r, a+t, b+t, b+r, tile=2 if color in (bark, log) else 0)
    face(end, *[b+r for r in offsets])


def tusk(x, y, side, h):
    prev = None
    for dx, z, radius in [(0, 0, .51), (.34, 1.3, .38), (.14, 2.45, .2), (-.82, 3.44, 0)]:
        tip = (x + side*dx, y, h + z)
        ring = [(tip[0] + radius*cos(i*pi/2), y + radius*sin(i*pi/2), tip[2]) for i in range(4)]
        if prev:
            for i in range(4):
                if radius:
                    face(bone, prev[i-1], prev[i], ring[i], ring[i-1])
                else:
                    face(bone, prev[i-1], prev[i], tip)
        prev = ring


def gate(sign, stage):
    y = sign * 16.3
    dye = red if sign == -1 else blue
    for side in (-1, 1):
        x = side * 2.46
        beam((x, y, -.55), (x, y, 5.2), .54, log, 6)
        beam((x, y, 3.34), (x, y, 3.78), .59, dye, 6)
        tusk(x, y, side, 4.1)
    beam((-3.4, y, 4.24), (3.4, y, 4.24), .63, bark)
    # Suspended split-hide crest above the clear gate throat.
    for d in (-.52, .52):
        def p(x, h, layer=0):
            return x, y + d*(1 + layer*.08), h
        face(dye, p(-1.4, 5.7), p(1.4, 5.7), p(1.03, 4.36), p(0, 3.85), p(-1.03, 4.36))
        # Bone mask with swept horns and recessed eyes, on both sides.
        face(bone, p(-.53,5.46,1), p(.53,5.46,1), p(.42,4.9,1), p(.16,4.22,1),
             p(-.16,4.22,1), p(-.42,4.9,1))
        for side in (-1, 1):
            face(bone, p(side*.31,5.17,1), p(side*.54,5.43,1), p(side*1.1,5.6,1),
                 p(side*.84,5.25,1))
            face(ash, p(side*.09,4.96,2), p(side*.42,5.15,2), p(side*.29,4.8,2))
        face(ash, p(-.11,4.3,2), p(.11,4.3,2), p(0,4.62,2))
    finish("SouthPortal" if sign < 0 else "NorthPortal", stage)
    for dx in (-1, 1):
        face(log, (0,y,0), (dx*2.12,y,0), (dx*2.12,y,3.87), (0,y,3.87), tile=2)
        beam((0,y,1), (dx*2.05,y,2.72), .23, bark)
    for dz in (1, 2.72):
        beam((-2.12, y, dz), (2.12, y, dz), .27, hide)
    finish("SouthGate" if sign < 0 else "NorthGate", stage)


def gallery(stage):
    for x in (16.6, 20.2):
        for y in (-3.1, 3.1):
            beam((x,y,1.4), (x,y,6.6 if x < 19 else 5.8), .24, bark)
    for i in range(6):
        y = -3.6 + i*1.2
        dye = red if i in (0, 2, 3, 5) else hide
        face(dye, (16,y,6.46), (21,y,5.65), (21,y+1.2,5.65), (16,y+1.2,6.46))
        face(dye, (16,y,6.46), (16,y+1.2,6.46), (15.95,y+.6,5.6))
    face(log, (16,-3.5,3.45), (21,-3.5,3.45), (21,3.5,3.45), (16,3.5,3.45))
    face(bark, (16,-3.5,2), (16,-3.5,3.45), (16,3.5,3.45), (16,3.5,2))
    finish("MastersGallery", stage)


vertices, faces, colors, tiles = [], [], [], []
def collapsed(level, i):
    return level == 3 or (level > 0 and i in (3, 8, 17)) or (level == 2 and i%3 == 1)


for level, state in enumerate(("Intact", "Damaged", "Critical", "Rubble")):
    stage = node("Stage_" + state)
    rng = Random(431)
    ridge = [rng.uniform(.12, 1.25) for _ in range(25)]
    for i in range(24):
        a, b = (i-.5)*step, (i+.5)*step
        face(sand, (0,0,0), polar(a,16.3,0), polar(b,16.3,0))
        face(red, polar(a,13.8,.018), polar(a,14.1,.018), polar(b,14.1,.018), polar(b,13.8,.018))
        if i % 2 == 0:
            face(ash, polar(a,3,.025), polar((a+b)/2,4.55,.025), polar(b,3,.025))
        face(red, polar(a,2.6,.02), polar(a,2.96,.02), polar(b,2.96,.02), polar(b,2.6,.02))
        if i in (0,12):
            face(sand, polar(a,16.3,0), polar(a,21.5,-.68), polar(b,21.5,-.68), polar(b,16.3,0))
            continue
        broken = collapsed(level, i)
        if broken:
            profile = [(16.25,-.55,slate),(16.25,.28,rock),(18.6,ridge[i],slate),(21,-.6,ash)]
        else:
            profile = [(16.25,-.65,slate),(16.25,.64,rock),(16.4,2.05,bark),(17.45,2.05,log),
                       (17.45,2.62,end),(18.6,2.62,bark),(18.6,3.18,log),(19.8,3.18,rock),
                       (21.2,-.65,slate)]
        # Share the crest between adjacent collapsed sectors so there are no daylight gaps.
        def rim(angle, r, z):
            return polar(angle, r, ridge[i+1] if broken and r == 18.6 and angle == b else z)

        if broken and level >= 2:
            mid = i * step
            beam(polar(mid-.05, 18.5, .2), polar(mid+.08, 15.2, .18), .27, bark)
            for j in range(3):
                angle = mid + rng.uniform(-.105, .105)
                radius = rng.uniform(14.4, 16.4)
                corners = [polar(angle+da, radius+dr, -.06) for da, dr in
                           ((-.025,-.48),(.03,-.35),(.024,.55),(-.03,.44))]
                top = polar(angle, radius, rng.uniform(.36, .95))
                for k in range(4):
                    face(rock if k % 2 else slate, corners[k-1], corners[k], top, tile=1)
        for (r,z,c),(s,t,_) in zip(profile, profile[1:]):
            face(c, rim(a,r,z), rim(b,r,z), rim(b,s,t), rim(a,s,t),
                 tile=1 if c in (rock, slate) else 2)
        # Return the ends of each terrace into the two entrance passages.
        for edge, neighbor in ((a, i-1), (b, i+1)):
            if neighbor % 12 == 0 or (not broken and collapsed(level, neighbor)):
                face(rock, *[rim(edge, r, z) for r, z, _ in profile], tile=1)
        if not broken:
            beam(polar(a,16.32,0), polar(a,16.32,2.34), .25, bark)
            if i % 3 == 1 and i not in (1,7,13):
                dye = red if cos(i*step) > 0 else blue
                beam(polar(a,19.5,3.0), polar(a,19.5,5.45), .15, bark)
                face(dye, polar(a,19.5,5.28), polar(a+.115,19.6,5.12), polar(a+.09,19.6,4.7),
                     polar(a+.117,19.6,4.27), polar(a,19.5,4.1))
            if i % 3 == 2 and i != 5 and level == 0:
                # Ochre hide hangings on the outer battered stone.
                dye = red if cos(i*step) > 0 else blue
                face(dye, polar(i*step-.062,19.91,3.18), polar(i*step+.062,19.91,3.18),
                     polar(i*step,20.93,.44))
                face(bone, polar(i*step-.033,20.18,2.77), polar(i*step+.033,20.18,2.77),
                     polar(i*step,20.72,1.36))
            if i%2 and i not in (5,7):
                dye = red if cos(i*step)>0 else blue
                mid = i*step
                face(dye, polar(mid-.064,16.19,2.1), polar(mid+.064,16.19,2.1), polar(mid,16.14,.42))
                face(bone, polar(mid-.033,16.08,1.82), polar(mid+.033,16.08,1.82), polar(mid,16.06,1.12))
    finish("Terraces", stage)
    if level < 2:
        gate(-1, stage)
        gate(1, stage)
        gallery(stage)
    if level == 2:
        gate(1, stage)

bpy.ops.export_scene.gltf(filepath=str(out/"grand_arena.glb"), export_format="GLB",
    export_vertex_color="ACTIVE", export_all_vertex_colors=True, export_animations=False)
