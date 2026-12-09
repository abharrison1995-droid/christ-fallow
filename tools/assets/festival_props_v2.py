"""Prehistoric V2 mesh builders for the Harvest and Winter festival modules."""

import math
import random

import bpy

import prehistoric_arch_v2 as arch

SEPARATE_MATERIALS = {"Mat_Frame", "Mat_Stone", "Mat_FestivalFlame"}


def palette():
    result = arch.build_palette()
    for key, color in {
        "reed": (0.63, 0.40, 0.19), "reed_light": (0.76, 0.57, 0.30),
        "reed_shadow": (0.48, 0.30, 0.15), "wheat": (0.79, 0.56, 0.21),
        "wheat_light": (0.89, 0.67, 0.31), "berries": (0.49, 0.15, 0.19),
        "redfruit": (0.67, 0.24, 0.14), "nut": (0.47, 0.30, 0.15),
        "fruit_pale": (0.83, 0.59, 0.31), "pine": (0.22, 0.37, 0.25),
        "pine_dark": (0.15, 0.27, 0.20), "pine_light": (0.38, 0.49, 0.32),
        "frost": (0.71, 0.79, 0.75), "wax": (0.91, 0.76, 0.46),
        "wax_dark": (0.70, 0.53, 0.31), "cup": (0.43, 0.43, 0.40),
    }.items():
        result[key] = arch.make_mat("Mat_Festival_" + key, color, 0.93)
    result["light"] = arch.make_mat("Mat_FestivalFlame", (1.0, 0.62, 0.18), 0.62,
                                   (1.0, 0.39, 0.074), 2.15)
    return result


def polygon(mesh, points, mat):
    mesh._add_f([mesh._add_v(p) for p in points], mesh._midx(mat))


def strip(mesh, profiles, materials):
    """Join adjacent closed profiles with a separate shade per band."""
    rings = [[mesh._add_v(point) for point in profile] for profile in profiles]
    for lower, upper, material in zip(rings, rings[1:], materials):
        index = mesh._midx(material)
        for side in range(len(lower)):
            after = (side + 1) % len(lower)
            mesh._add_f([lower[side], lower[after], upper[after], upper[side]], index)


def rim(x, y, z, rx, ry, sides, phase=0.0, ripple=0.0):
    pts = []
    for index in range(sides):
        a = index * math.tau / sides + phase
        r = 1 + ripple * math.sin(index * 2.41 + phase)
        pts.append((x+math.cos(a)*rx*r, y+math.sin(a)*ry*r, z+ripple*0.16*math.cos(3*a)))
    return pts


def fruit(mesh, x, y, z, size, material, seed):
    rng = random.Random(seed)
    angle = rng.uniform(0, math.tau)
    radians = rng.uniform(0.84, 1.1)
    mesh.loft([rim(x, y, z-size*0.55, size*0.77, size*0.66, 5, angle),
               rim(x+size*0.14, y, z+size*0.12, size*radians, size*0.86, 5, angle+0.18),
               rim(x-size*0.10, y, z+size*0.73, size*0.45, size*0.55, 5, angle)],
              material, cap_bot=False, cap_top=True)


def feast(pal):
    mesh = arch.CampMesh(pal)
    for i, x in enumerate((-0.337, 0.315)):
        mesh.slab((x, 0.02, 0.127), (0.132, 0.49, 0.263), "frame",
                  rot=(0.036, 0.0, 0.08*(-1)**i), seed=104+i)
    profiles = [rim(0, 0, z, rx, ry, 14, 0.07, 0.042) for z, rx, ry in
                ((0.21, 0.44, 0.381), (0.257, 0.574, 0.513), (0.345, 0.60, 0.548),
                 (0.356, 0.54, 0.487), (0.295, 0.474, 0.414))]
    strip(mesh, profiles, ("frame", "bark", "reed_light", "bark"))
    mesh.loft(profiles[-1:], "hide_dark", cap_bot=False, cap_top=True)
    # Low mounds of dried fruit, nuts and berries stay inside the platter rim.
    for group, (cx, cy, mat, size) in enumerate(((-0.28,-0.02,"redfruit",0.073), (0.09,0.20,"berries",0.055),
                                                  (0.27,-0.065,"fruit_pale",0.074), (-0.02,-0.19,"nut",0.062))):
        for i in range(7 if group != 1 else 9):
            a = i*2.40
            radius = (0.022+0.051*math.sqrt(i)) if i else 0
            s = size * (0.79 + 0.065*(i % 5))
            fruit(mesh, cx+math.cos(a)*radius, cy+math.sin(a)*radius, 0.323+s*0.28, s, mat, 117+i+20*group)
    return mesh


def baskets(pal):
    mesh = arch.CampMesh(pal)
    for index, (x, y, scale, mat) in enumerate(((-0.37, 0.08, 1.0, "redfruit"), (0.29, -0.10, 0.80, "fruit_pale"))):
        angle = 0.14 - index * 0.26
        # Woven bands share vertices. The rim folds over into a short dark lining.
        stages = ((0.005, 0.184), (0.048, 0.205), (0.105, 0.229), (0.168, 0.251),
                  (0.230,0.271), (0.297,0.288), (0.368,0.291), (0.401,0.286),
                  (0.411,0.253), (0.360,0.236))
        profiles = [rim(x, y, z*scale, r*scale, r*0.94*scale, 11, angle, 0.046) for z, r in stages]
        strip(mesh, profiles, ("reed_shadow","reed","reed_light","reed","reed_shadow",
                               "reed_light","reed","reed_light","reed_shadow"))
        mesh.loft(profiles[-1:], "hide_dark", cap_bot=False, cap_top=True)
        # Stagger painted fiber ends across each wide band.
        for row, z in enumerate((0.093, 0.172, 0.253, 0.329)):
            edge = stages[row+2][1]
            for i in range(0, 11, 2):
                a = (i + row*0.49)*math.tau/11+angle
                r = edge*scale*0.943
                points = [(x+math.cos(a+dx)*r,y+math.sin(a+dx)*r,z*scale+dz)
                          for dx,dz in ((-0.105,-0.007),(0.02,-0.007),(0.118,0.005),(0.01,0.008))]
                polygon(mesh, points, "reed_shadow")
        for i in range(13 if index == 0 else 11):
            a = i*2.4
            rad = 0.058*math.sqrt(i)*scale
            s = scale * (0.065 + 0.011*(i % 3))
            fruit(mesh, x+math.cos(a)*rad, y+math.sin(a)*rad, scale*(0.399+0.012*(i%3)), s,
                  ("berries" if i % 3 == 1 else mat) if index == 0 else ("nut" if i % 3 == 0 else mat),
                  193+index*31+i)
    return mesh


def grain(pal):
    mesh = arch.CampMesh(pal)
    rng = random.Random(599)
    for i in range(17):
        a = i*2.40
        spread = rng.uniform(0.115, 0.249)
        z = rng.uniform(0.715, 1.17)
        base = (math.cos(a)*0.091, math.sin(a)*0.091, -0.008)
        x, y = math.cos(a)*spread, math.sin(a)*spread
        mesh.gnarled_pole(base, (x, y, z), 0.012, 0.007, "reed_light",
                         segs=4, steps=2, seed=530+i, bend=0.038)
        mesh.loft([rim(x, y, z-0.040, 0.015, 0.015, 5, a),
                   rim(x*1.032, y*1.032, z+0.023, 0.030, 0.023, 5, a),
                   rim(x*1.11, y*1.11, z+0.101, 0.012, 0.010, 5, a)],
                  ("wheat", "wheat_light", "reed")[i%3], cap_bot=False, cap_top=True)
        if i % 2 == 0:
            mid = (x*0.44, y*0.44, z*0.50)
            bend = (x*0.84, y*0.86, z*0.63)
            polygon(mesh, [mid,(bend[0]-y*0.116,bend[1]+x*0.116,bend[2]),(x*1.25,y*1.25,z*0.72),
                           (bend[0]+y*0.092,bend[1]-x*0.092,bend[2]-0.036)], "wheat")
    for z, mat in ((0.345, "ochre"), (0.399, "lash")):
        mesh.lashing_collar((0, 0, z), (0, 0, 1), 0.144, 0.048, mat, segs=9)
    polygon(mesh, [(-0.050,-0.151,0.375),(0.045,-0.152,0.39),(0.118,-0.189,0.22),
                   (0.019,-0.180,0.253)], "ochre")
    return mesh


def pine(pal):
    mesh = arch.CampMesh(pal)
    for i, direction in enumerate((0.02, 1.09, 2.37, 3.63, 4.92)):
        dx, dy = math.cos(direction), math.sin(direction)
        width = 0.81 + 0.061*(i%2)
        mesh.gnarled_pole((-dx*0.095, -dy*0.095, 0.075), (dx*width, dy*width, 0.119),
                         0.032, 0.009, "bark", segs=5, steps=2, seed=632+i, bend=0.035)
        for j in range(5):
            at = 0.17 + 0.114*j
            for side in (-1, 1):
                w = (0.174-0.022*j)*side
                z = 0.135 + 0.029*math.sin(j*1.1+i)
                points = [(dx*r-dy*t, dy*r+dx*t, zz) for r,t,zz in
                          ((at,0,z),(at+0.113,w*0.42,z+0.042),(at+0.21,w,z-0.015),
                           (at+0.258,w*0.48,z+0.017),(at+0.148,w*0.18,z-0.011))]
                if side == 1:
                    points.reverse()
                polygon(mesh, points, ("pine", "pine_dark", "pine_light")[(i+side+j)%3])
                # Thin frost accents follow the ridgeline of selected sprays.
                if (i+j) % 2 == 0:
                    a,b,c = (points[1], points[2], points[3])
                    polygon(mesh, [(p[0]*0.96+dx*0.006,p[1]*0.96+dy*0.006,p[2]+0.017)
                                   for p in (a,b,c)], "frost")
        for j in range(3):
            z = 0.164+0.019*j
            fruit(mesh, dx*(0.24+j*0.089)-dy*(0.076*(-1)**j),
                  dy*(0.24+j*0.089)+dx*(0.076*(-1)**j), z, 0.031+0.008*(j%2), "berries", 686+i*3+j)
    mesh.lashing_collar((0, 0, 0.109),(0.3,0.45,1),0.112,0.065,"lash",segs=6)
    return mesh


def vigil(pal):
    mesh = arch.CampMesh(pal)
    for i in range(7):
        a = i*math.tau/7.0 + 0.08
        x, y = math.cos(a)*0.381, math.sin(a)*0.381
        z = 0.226 + i%3*0.078
        profiles = [rim(x,y,h,r,r*0.92,7,a,0.093) for h,r in
                    ((0.004,0.107),(0.045,0.151),(0.126,0.158),(0.154,0.129),(0.111,0.093))]
        strip(mesh, profiles, ("stone_dark", "cup", "stone", "stone_dark"))
        mesh.loft(profiles[-1:], "reed_shadow", cap_bot=False, cap_top=True)
        mesh.loft([rim(x,y,0.105,0.055,0.062,6,a), rim(x+0.007,y,z,0.043,0.045,6,a,0.064)],
                  "wax", cap_bot=False, cap_top=True)
        if i % 2 == 0:
            polygon(mesh, [(x-0.01,y-0.05,z-0.012),(x+0.016,y-0.048,z-0.027),
                           (x+0.012,y-0.054,0.155),(x-0.006,y-0.057,0.168)], "wax_dark")
        mesh.loft([rim(x,y,z+0.009,0.015,0.014,4,a),rim(x+0.005,y,z+0.037,0.040,0.019,4,a),
                   rim(x+0.022,y+0.012,z+0.108,0.004,0.003,4,a)], "light", cap_bot=False, cap_top=True)
    return mesh


MODULES = {
    "FeastPlatter": feast,
    "HarvestBaskets": baskets,
    "GrainSheaf": grain,
    "EvergreenBoughs": pine,
    "VigilCandles": vigil,
}


def build_module(parent, materials):
    mesh = MODULES[parent.name](materials).build_mesh(
        parent.name + "V2", max_ao_dist=0.55, ground_ao_height=0.20, ray_count=18
    )
    bake_fixed_colors(mesh)
    model = bpy.data.objects.new(parent.name + " Mesh", mesh)
    bpy.context.collection.objects.link(model)
    model.parent = parent


def bake_fixed_colors(mesh):
    """Combine matte accents with baked AO and keep the stone, wood and flame slots."""
    materials = list(mesh.materials)
    separate = [material for material in materials if material.name in SEPARATE_MATERIALS]
    fixed = arch.make_mat("Mat_FixedDetail", (1.0, 1.0, 1.0), 0.93)
    shades = {}
    for material in materials:
        if material not in separate:
            shader = next(node for node in material.node_tree.nodes if node.type == "BSDF_PRINCIPLED")
            shades[material] = tuple(shader.inputs["Base Color"].default_value)

    color = mesh.color_attributes.active_color.data
    slot_indices = []
    for face in mesh.polygons:
        material = materials[face.material_index]
        if material in separate:
            slot_indices.append(separate.index(material))
            continue
        r, g, b, _ = shades[material]
        for corner in face.loop_indices:
            cr, cg, cb, alpha = color[corner].color
            color[corner].color = (r * cr, g * cg, b * cb, alpha)
        slot_indices.append(len(separate))

    mesh.materials.clear()
    for material in [*separate, fixed]:
        mesh.materials.append(material)
    for face, slot in zip(mesh.polygons, slot_indices):
        face.material_index = slot
