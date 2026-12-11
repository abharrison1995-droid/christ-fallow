"""Phase 6R R3 (Job 17): a body-fitted ground-mount saddle, authored against the animal's own mesh.

The saddle is built in the animal's rest pose. Every band is cut from the body itself (a bmesh bisect of the
skinned mesh at rest), so the pad, the skirts and the girth follow the coat instead of floating off it:

- a felt pad draped over the back, its edges dropping down the flanks;
- a leather seat on the pad, with a wooden pommel in front and a higher cantle behind;
- a leather girth that rings the barrel ahead of the seat, under the belly and back up.

The export is in the saddle's own frame: the origin is the point `refresh_saddle` puts the saddle at (the seat
anchor 8 cm down the Body bone, read from capture_r3_sample.gd's `R3 SADDLE ... skeleton_origin=` line, given here
in Godot skeleton space). The material names stay `Mat_Leather`, `Mat_Wood` and `Mat_SaddleFelt`, so nothing in the
game changes but the file. R4 runs it once per ground mount with that mount's mesh and origin.

  blender.exe --background --factory-startup --python tools/assets/generate_mount_saddle_r3.py -- \
      <animal.glb> <body_mesh_name> <out.glb> <godot_origin_x> <godot_origin_y> <godot_origin_z> [--name saddle_deer]
"""

from __future__ import annotations

import math
import sys

import bmesh
import bpy
from mathutils import Vector

# Linear base colours (glTF stores linear): about sRGB #8C4420 felt, #4D2C17 leather and #8C6234 wood.
FELT = (0.26, 0.058, 0.014, 1.0)    # ochre-red woven blanket, reads against a brown coat
LEATHER = (0.074, 0.025, 0.0085, 1.0)  # dark tanned hide
WOOD = (0.26, 0.12, 0.034, 1.0)     # paler worked wood, so the pommel and cantle read

ARC_POINTS = 9          # points across the back, flank to flank
PAD_ROWS = 6            # rows along the back
PAD_DROP = 0.24         # how far down the flanks the pad hangs (m below the top of the back)
PAD_SPAN = (-0.30, 0.24)  # along the spine, behind (-) and ahead (+) of the origin
SEAT_DROP = 0.11
SEAT_SPAN = (-0.20, 0.14)
GIRTH_AHEAD = 0.17      # the girth's distance ahead of the origin, just behind the forelegs
GIRTH_WIDTH = 0.055
RING_POINTS = 16


def _args():
    argv = sys.argv[sys.argv.index("--") + 1:]
    name = "saddle_deer"
    if "--name" in argv:
        i = argv.index("--name")
        name = argv[i + 1]
        del argv[i:i + 2]
    glb, mesh_name, out = argv[0], argv[1], argv[2]
    gx, gy, gz = (float(v) for v in argv[3:6])
    # Godot (x, y, z) -> Blender (x, -z, y).
    return glb, mesh_name, out, Vector((gx, -gz, gy)), name


def _rest_mesh(glb: str, mesh_name: str):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=glb)
    for obj in bpy.data.objects:
        if obj.type == "ARMATURE":
            obj.data.pose_position = "REST"
    bpy.context.view_layer.update()
    body = bpy.data.objects[mesh_name]
    deps = bpy.context.evaluated_depsgraph_get()
    evaluated = body.evaluated_get(deps)
    bm = bmesh.new()
    bm.from_mesh(evaluated.to_mesh())
    bm.transform(body.matrix_world)
    evaluated.to_mesh_clear()
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj, do_unlink=True)
    return bm


def _section(bm, y: float):
    """The body's outline across the spine at `y`: (x, z) points of its convex hull, anticlockwise."""
    copy = bm.copy()
    geom = copy.verts[:] + copy.edges[:] + copy.faces[:]
    result = bmesh.ops.bisect_plane(copy, geom=geom, plane_co=(0, y, 0), plane_no=(0, 1, 0))
    points = [(v.co.x, v.co.z) for v in result["geom_cut"] if isinstance(v, bmesh.types.BMVert)]
    copy.free()
    points = sorted(set((round(x, 4), round(z, 4)) for x, z in points))
    if len(points) < 3:
        raise SystemExit(f"No body section at y={y:.3f}")

    def cross(o, a, b):
        return (a[0] - o[0]) * (b[1] - o[1]) - (a[1] - o[1]) * (b[0] - o[0])

    lower, upper = [], []
    for p in points:
        while len(lower) >= 2 and cross(lower[-2], lower[-1], p) <= 0:
            lower.pop()
        lower.append(p)
    for p in reversed(points):
        while len(upper) >= 2 and cross(upper[-2], upper[-1], p) <= 0:
            upper.pop()
        upper.append(p)
    return lower[:-1] + upper[:-1]


def _centroid(hull):
    return (sum(p[0] for p in hull) / len(hull), sum(p[1] for p in hull) / len(hull))


def _ray(hull, angle: float, offset: float):
    """Where a ray from the section's centre at `angle` (0 = straight up, + = towards +x) leaves the hull, pushed out."""
    cx, cz = _centroid(hull)
    d = (math.sin(angle), math.cos(angle))
    best = None
    for i in range(len(hull)):
        a, b = hull[i], hull[(i + 1) % len(hull)]
        ex, ez = b[0] - a[0], b[1] - a[1]
        den = d[0] * ez - d[1] * ex
        if abs(den) < 1e-9:
            continue
        t = ((a[0] - cx) * ez - (a[1] - cz) * ex) / den
        u = ((a[0] - cx) * d[1] - (a[1] - cz) * d[0]) / den
        if t > 0 and -1e-6 <= u <= 1 + 1e-6 and (best is None or t < best):
            best = t
    if best is None:
        raise SystemExit("Ray missed the section")
    return cx + d[0] * (best + offset), cz + d[1] * (best + offset)


def _drape(hull, drop: float, offset: float, count: int):
    """`count` points over the top of the section, flank to flank, down to `drop` below its highest point."""
    top = max(p[1] for p in hull)
    cx, cz = _centroid(hull)
    # Find the angle at which the outline falls to top - drop on the +x side.
    lo, hi = 0.0, math.pi
    for _ in range(40):
        mid = (lo + hi) * 0.5
        if _ray(hull, mid, 0.0)[1] > top - drop:
            lo = mid
        else:
            hi = mid
    limit = lo
    return [_ray(hull, -limit + 2.0 * limit * i / (count - 1), offset) for i in range(count)]


class Builder:
    def __init__(self):
        self.verts: list[Vector] = []
        self.faces: list[tuple] = []
        self.mats: list[int] = []

    def quad(self, a, b, c, d, mat):
        base = len(self.verts)
        self.verts.extend([a, b, c, d])
        self.faces.append((base, base + 1, base + 2, base + 3))
        self.mats.append(mat)

    def sheet(self, rows, mat, close_edges=True):
        """Quads between consecutive rows of equal length; each row is a list of Vectors."""
        for r in range(len(rows) - 1):
            for i in range(len(rows[r]) - 1):
                self.quad(rows[r][i], rows[r][i + 1], rows[r + 1][i + 1], rows[r + 1][i], mat)

    def slab(self, outer_rows, inner_rows, mat):
        self.sheet(outer_rows, mat)
        self.sheet([list(reversed(r)) for r in inner_rows], mat)
        n = len(outer_rows)
        for r in range(n - 1):  # flank edges
            for side in (0, -1):
                a, b = outer_rows[r][side], outer_rows[r + 1][side]
                c, d = inner_rows[r + 1][side], inner_rows[r][side]
                self.quad(*((a, b, c, d) if side == -1 else (d, c, b, a)), mat)
        for r, flip in ((0, True), (n - 1, False)):  # front and back edges
            for i in range(len(outer_rows[r]) - 1):
                a, b = outer_rows[r][i], outer_rows[r][i + 1]
                c, d = inner_rows[r][i + 1], inner_rows[r][i]
                self.quad(*((d, c, b, a) if flip else (a, b, c, d)), mat)


def _row(points, y, origin):
    return [Vector((x, y, z)) - origin for x, z in points]


def build(glb, mesh_name, out, origin, name):
    bm = _rest_mesh(glb, mesh_name)
    builder = Builder()
    felt, leather, wood = 0, 1, 2

    def drape_rows(span, drop, offset, count, rows):
        out_rows = []
        for r in range(rows):
            y = origin.y + span[0] + (span[1] - span[0]) * r / (rows - 1)
            # The skirt rounds off at the front and back corners.
            edge = 1.0 - 0.35 * abs(2.0 * r / (rows - 1) - 1.0) ** 3
            out_rows.append(_row(_drape(_section(bm, y), drop * edge, offset, count), y, origin))
        return out_rows

    # Felt pad: a 2.5 cm slab draped over the back and down the flanks.
    builder.slab(drape_rows(PAD_SPAN, PAD_DROP, 0.030, ARC_POINTS, PAD_ROWS),
                 drape_rows(PAD_SPAN, PAD_DROP, 0.006, ARC_POINTS, PAD_ROWS), felt)
    # Leather seat on the pad.
    builder.slab(drape_rows(SEAT_SPAN, SEAT_DROP, 0.058, 7, 4), drape_rows(SEAT_SPAN, SEAT_DROP, 0.031, 7, 4), leather)

    # Pommel and cantle: wooden arches rising from the seat's front and back edges.
    for y_off, rise, thick in ((SEAT_SPAN[1] - 0.015, 0.055, 0.03), (SEAT_SPAN[0] + 0.02, 0.085, 0.034)):
        y = origin.y + y_off
        base = _drape(_section(bm, y), SEAT_DROP * 0.7, 0.058, 5)
        top = [(x, z + rise * (1.0 - (2.0 * i / 4 - 1.0) ** 2) + 0.012) for i, (x, z) in enumerate(base)]
        rows_out = [_row(base, y + thick * 0.5, origin), _row(top, y + thick * 0.5, origin)]
        rows_in = [_row(base, y - thick * 0.5, origin), _row(top, y - thick * 0.5, origin)]
        builder.sheet(rows_out, wood)
        builder.sheet([list(reversed(r)) for r in rows_in], wood)
        builder.sheet([rows_in[1], rows_out[1]], wood)  # top face
        for side in (0, -1):
            a, b, c, d = rows_out[0][side], rows_out[1][side], rows_in[1][side], rows_in[0][side]
            builder.quad(*((a, b, c, d) if side == 0 else (d, c, b, a)), wood)

    # Girth: a leather band right round the barrel, 1.2 cm proud of the coat, closed by its two edge lips.
    def ring(y, offset):
        hull = _section(bm, y)
        return [Vector((x, y, z)) - origin for x, z in
                (_ray(hull, math.tau * i / RING_POINTS, offset) for i in range(RING_POINTS + 1))]

    gy = origin.y + GIRTH_AHEAD
    front_out, back_out = ring(gy + GIRTH_WIDTH * 0.5, 0.012), ring(gy - GIRTH_WIDTH * 0.5, 0.012)
    front_in, back_in = ring(gy + GIRTH_WIDTH * 0.5, 0.0), ring(gy - GIRTH_WIDTH * 0.5, 0.0)
    builder.sheet([back_out, front_out], leather)
    builder.sheet([front_in, front_out][::-1], leather)
    builder.sheet([back_out, back_in][::-1], leather)

    bm.free()

    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata([tuple(v) for v in builder.verts], [], builder.faces)
    for colour, mat_name in ((FELT, "Mat_SaddleFelt"), (LEATHER, "Mat_Leather"), (WOOD, "Mat_Wood")):
        mat = bpy.data.materials.new(mat_name)
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes["Principled BSDF"]
        bsdf.inputs["Base Color"].default_value = colour
        bsdf.inputs["Roughness"].default_value = 0.96
        mat.use_backface_culling = False  # exported double-sided: thin straps read from both faces
        mesh.materials.append(mat)
    for poly, mat in zip(mesh.polygons, builder.mats):
        poly.material_index = mat
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(obj)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0005)
    bpy.ops.mesh.normals_make_consistent(inside=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_flat()
    tris = sum(len(p.vertices) - 2 for p in mesh.polygons)
    bpy.ops.export_scene.gltf(filepath=out, export_format="GLB", use_selection=True, export_apply=True,
                              export_yup=True)
    print(f"SADDLE {name} triangles={tris} -> {out}")


if __name__ == "__main__":
    build(*_args())
