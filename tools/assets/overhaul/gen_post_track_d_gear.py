"""Export the compact Phase 4 weapons, armor, and O9 Weapon Crafting Station."""

import argparse
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "examples"))

import bpy
from generate_examples import box_part, export_gltf, make_flat_material, reset, stone, timber


STAGES = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
LINEAGES = ("Goliath", "SwiftKin", "Stalker", "CragBorn", "AshWalker", "FenTidal")


def parent_parts(parent, parts):
    for name, obj in parts:
        obj.name = name
        if parent is not None:
            obj.parent = parent


def bench(output):
    reset()
    frame = make_flat_material("Mat_Frame", (0.26, 0.13, 0.06, 1.0))
    cover = make_flat_material("Mat_Cover", (0.32, 0.19, 0.09, 1.0))
    rock = make_flat_material("Mat_Stone", (0.30, 0.29, 0.26, 1.0))
    trim = make_flat_material("FactionTrim", (0.62, 0.22, 0.08, 1.0))
    for i, name in enumerate(STAGES):
        stage = bpy.data.objects.new(name, None)
        bpy.context.scene.collection.objects.link(stage)
        top = (0.78, 0.76, 0.36, 0.17)[i]
        parts = [
            ("Base_PierWest", stone((-0.69, 0.0, top * 0.43), (0.53, 0.95, top), rock)),
            ("Base_PierEast", stone((0.69, 0.0, top * 0.39), (0.56, 0.98, top * 0.9), rock)),
        ]
        for plank in range(3 if i < 3 else 2):
            parts.append(("Base_Plank" + str(plank), box_part(
                (0.03 * i, (plank - 1) * 0.34, top - 0.025 * plank),
                (2.08 - i * 0.28, 0.33, 0.12), frame, (0.0, -0.055 * i, 0.07 * i * plank))))
        if i < 3:
            parts.extend([
                ("Base_KnappingStone", stone((0.59, 0.06, top + 0.09), (0.48, 0.35, 0.18), rock)),
                ("Base_WorkPad", box_part((-0.27, 0.11, top + 0.044), (0.72, 0.40, 0.035), cover)),
            ])
        if i < 2:
            parts.extend([
                ("Base_ClubHaft", timber((-0.73, -0.07, top + 0.08), (-0.13, 0.16, top + 0.08), 0.039, frame, False)),
                ("Base_ClubHead", stone((-0.12, 0.16, top + 0.085), (0.23, 0.14, 0.12), frame)),
                ("Base_FlintChip", stone((0.19, -0.12, top + 0.078), (0.12, 0.09, 0.055), rock, 0.7)),
            ])
        for index, lineage in enumerate(LINEAGES):
            x = -0.78 + index * 0.067
            parts.append((f"Dress_{lineage}_Binding", box_part(
                (x, -0.38, top - 0.018), (0.055 + 0.018 * index, 0.048, 0.16), trim,
                (0.0, (index - 2) * 0.18, 0.0))))
        parent_parts(stage, parts)
        if i in (1, 2):
            smoke = bpy.data.objects.new("FX_Smoke", None)
            bpy.context.scene.collection.objects.link(smoke)
            smoke.parent = stage
            smoke.location = (0.58, 0.06, top)
    parent_parts(None, [("Collider-convcolonly", box_part((0.0, 0.0, 0.45), (2.2, 1.3, 0.9), rock))])
    export_gltf(output / "buildings" / "building_weapon_bench_o9_stages.glb")


def shield(mats, bone):
    width, height = (0.57, 0.62) if bone else (0.49, 0.53)
    parts = [("ShieldBoard", stone((0.0, 0.0, 0.045), (width, 0.090, height), mats["oak"], detail=1))]
    for x in (-0.12, 0.0, 0.12):
        parts.append(("Rib", box_part((x, -0.044, 0.05), (0.047, 0.035, height * 0.76),
                                      mats["bone" if bone else "bark"])))
    parts.append(("Grip", timber((-0.12, 0.032, 0), (0.12, 0.032, 0), 0.035, mats["skin"], False)))
    return parts


def war_helm(mats, obsidian):
    """Rigid Head attachment in metres. +Y faces out, the eyes end at Z .144."""
    from math import cos, sin, tau
    from mathutils import Vector

    vertices, faces, colors = [], [], []
    palette = {
        "ivory": ("IvoryEdge", (.93, .81, .57)),
        "ochre": ("RedOchre", (.47, .077, .025)),
        "glint": ("GlassEdge", (.24, .23, .36)),
        "glass": ("KnappedGlass", (.064, .043, .105)),
        "hide": ("Oxhide", (.108, .039, .019)),
    }
    for key, (name, rgb) in palette.items():
        mats[key] = make_flat_material(name, (*rgb, 1))

    def face(color, *indices):
        faces.append(indices)
        colors.append(color)

    def ring(points):
        start = len(vertices)
        vertices.extend(points)
        return list(range(start, len(vertices)))

    def loft(sections, tints):
        # Each section has counterclockwise vertices looking down its axis.
        bottom = ring(sections[0])
        face(tints[0], *reversed(bottom))
        for row, points in enumerate(sections[1:]):
            top = ring(points)
            for k in range(len(top)):
                color = tints[row] if isinstance(tints[row], str) else tints[row][k]
                face(color, bottom[k-1], bottom[k], top[k], top[k-1])
            bottom = top
        face(tints[-1] if isinstance(tints[-1], str) else tints[-1][0], *bottom)

    def crown(x, y, z):
        # Flare the back of the shell to leave space for bound hair.
        rear = min(1, max(0, (.036-y)/.112))
        height = min(1, max(0, (z-.145)/.068))
        blend = rear*height
        return (x*(1+blend*(.355+max(0,z-.31)*3.3)), y-blend*.026, z+blend*.031)

    def shell(rows, tints, sides=12):
        sections = []
        for z, rx, ry, dip in rows:
            points = []
            for k in range(sides):
                a = tau*k/sides
                points.append(crown(rx*sin(a), -.018 - ry*cos(a), z - dip*max(0, cos(a))))
            sections.append(points)
        loft(sections, tints)

    # Low at the nape, above the brows at the front.
    shell([(.174,.184,.207,.096), (.21,.191,.213,.083), (.304,.181,.207,.035),
           (.366,.137,.161,0), (.397,.058,.072,0)],
          ["hide", "black" if obsidian else "hide", "black" if obsidian else "bark", "char"])
    shell([(.17,.189,.21,.096), (.183,.192,.215,.093), (.207,.195,.217,.085)],
          ["ochre", "hide"])

    if not obsidian:
        # Twelve split bone staves with narrow rawhide seams between them.
        for k in range(12):
            sections = []
            for z, rx, ry, dip, half in [(.201,.2,.223,.084,.23), (.307,.196,.22,.035,.24),
                                         (.376,.148,.179,0,.23), (.407,.062,.085,0,.21)]:
                section = []
                for da, relief in [(-half,0), (0,.01), (half,0), (half,-.028), (-half,-.028)]:
                    a = tau*k/12 + da
                    section.append(crown((rx+relief)*sin(a), -.018-(ry+relief)*cos(a), z-dip*max(0,cos(a))))
                sections.append(section)
            loft(sections, ["bone", "ivory" if k % 3 == 0 else "bone", "bone"])
        shell([(.392,.087,.107,0), (.418,.073,.091,0), (.43,.042,.061,0)], ["hide", "bone"])
        # A pair of short tusks curl up and back from bound temple sockets.
        for side in (-1, 1):
            sections = []
            path = [(.152,.04,.255,.075), (.207,.04,.25,.073), (.227,.039,.25,.069),
                    (.248,.027,.254,.063), (.295,.002,.28,.05), (.33,-.036,.335,.034),
                    (.342,-.077,.40,.018), (.341,-.114,.458,.003)]
            for i, (_, _, _, r) in enumerate(path):
                def at(j):
                    px,py,pz,_ = path[j]
                    return Vector((side*px,py,pz))
                axis = (at(min(i+1,len(path)-1))-at(max(0,i-1))).normalized()
                up = axis.cross(Vector((0,1,0))).normalized()
                across = up.cross(axis)
                sections.append([at(i) + r*(across*cos(tau*k/8) + up*sin(tau*k/8)) for k in range(8)])
            loft(sections, ["hide", "ochre", "hide", "bone", "bone", "ivory", "ivory"])
    else:
        # Overlapping ranks of volcanic glass, with a chipped light-catching lip.
        panels = ["black", "glass", "black", "black"] * 3
        shell([(.197,.207,.233,.116), (.213,.21,.235,.113), (.302,.192,.213,.046),
               (.31,.187,.212,.04)], ["glass", panels, "ochre"])
        shell([(.292,.203,.229,.04), (.304,.206,.231,.04), (.39,.151,.18,0),
               (.416,.071,.112,0)], ["glint", panels, "glass"])
        # A single tall knapped ridge spans the brow to the nape.
        for i, (y, height, lean, width) in enumerate([
                (.147,.475,-.042,.066), (.067,.565,-.066,.083),
                (-.036,.59,-.084,.09), (-.135,.538,-.086,.076), (-.199,.422,-.078,.052)]):
            sections = []
            for z, dx, dy, sweep in [(.274,width,.074,0), (.407 if i < 4 else .35,width*.88,.069,.22),
                                      (height-.035,width*.41,.045,.83), (height,.004,.007,1)]:
                sections.append([(x, y+v+sweep*lean, z) for x,v in
                                 [(0,-dy),(dx,0),(0,dy),(-dx,0)]])
            loft(sections, ["black", ["glass","black","glass","black"], "glint"])

    # Open-faced cheek pieces and a pegged leather brow.
    for side in (-1,1):
        sections = []
        for z, x, y, w, d in [(.047,.151,.092,.012,.024), (.104,.166,.071,.026,.069),
                               (.219,.175,.064,.03,.079)]:
            sections.append([(side*x+w*cos(k*tau/6), y+d*sin(k*tau/6), z) for k in range(6)])
        loft(sections, ["glass","black"] if obsidian else ["ivory","bone"])
    for x in (-.105, 0, .105):
        y = .197 if x == 0 else .164
        loft([[(x+.016*cos(a*tau/6), y+dy, .19-.016*sin(a*tau/6)) for a in range(6)]
              for dy in (-.014,.009)], ["bone" if obsidian else "ochre"])

    mesh = bpy.data.meshes.new("Helm")
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    used = list(dict.fromkeys(colors))
    for key in used:
        mesh.materials.append(mats[key])
    for poly, key in zip(mesh.polygons, colors):
        poly.material_index = used.index(key)
    mesh.calc_loop_triangles()
    assert len(mesh.loop_triangles) <= 1800
    obj = bpy.data.objects.new("Helm", mesh)
    bpy.context.scene.collection.objects.link(obj)
    return [("ObsidianHelm" if obsidian else "BoneHelm", obj)]


def helmet(mats, tier):
    if tier:
        return war_helm(mats, tier == 2)
    parts = [("Crown", stone((0, 0.003, 0.13), (0.354, 0.316, 0.234), mats["skin"], detail=1))]
    for side in (-1, 1):
        parts.append(("CheekGuard", box_part((side * 0.147, 0.03, 0.065), (0.045, 0.13, 0.125),
                                              mats["skin"], (0, side * 0.27, 0))))
    return parts


def leggings(mats, bone):
    parts = [("LegWrap", stone((0, 0.005, -0.115), (0.23, 0.223, 0.32), mats["skin"], detail=1))]
    if bone:
        parts.append(("ShinPlate", box_part((0, 0.097, -0.11), (0.145, 0.046, 0.23),
                                            mats["bone"], (0.13, 0, 0))))
    for z in (-0.06, -0.19):
        parts.append(("Tie", box_part((0, 0.001, z), (0.235, 0.228, 0.025), mats["bark"])))
    return parts


def boots(mats, pelt):
    parts = [("FootCover", stone((0, 0.061, -0.029), (0.212, 0.34, 0.15),
                                 mats["skin" if pelt else "oak"], detail=1)),
             ("Sole", box_part((0, 0.061, -0.074), (0.16, 0.26, 0.029), mats["bark"]))]
    if pelt:
        parts.append(("PeltCuff", stone((0, 0, 0.043), (0.21, 0.23, 0.13), mats["bone"], detail=1)))
    return parts


def club(mats):
    return [
        ("HardwoodHaft", timber((0, 0, -0.13), (0.015, 0, 0.44), 0.046, mats["oak"], False)),
        ("CarvedHead", stone((0.019, 0, 0.46), (0.168, 0.151, 0.30), mats["bark"], detail=1)),
        ("GripBinding", timber((0, 0, -0.068), (0.004, 0, 0.083), 0.053, mats["skin"], False)),
    ]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out-dir", type=Path, required=True)
    parser.add_argument("--helms-only", action="store_true")
    args = parser.parse_args(sys.argv[sys.argv.index("--") + 1 :])
    output = args.out_dir.resolve()
    if not args.helms_only:
        bench(output)
    for name, build, *variant in (
        ("wooden_club", club), ("wood_shield", shield, False), ("bone_shield", shield, True),
        ("hide_hood", helmet, 0), ("bone_helm", helmet, 1), ("obsidian_helm", helmet, 2),
        ("hide_leggings", leggings, False), ("bone_greaves", leggings, True),
        ("hide_wraps", boots, False), ("pelt_boots", boots, True),
    ):
        if args.helms_only and name not in ("bone_helm", "obsidian_helm"):
            continue
        mats = reset()
        parent_parts(None, build(mats, *variant))
        export_gltf(output / "gear" / (name + ".glb"))


if __name__ == "__main__":
    main()
