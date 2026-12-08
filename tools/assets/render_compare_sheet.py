"""Render an old/new comparison sheet for environment reviews (docs/design/ENVIRONMENT_ASSET_OVERHAUL.md).

One row per asset: the shipped GLB on the left, the candidate on the right, a 1.8 m figure between them for
scale, identical lighting and a label with each version's visible triangles and draw surfaces. Vertex colour
(the V2 AO bake) is multiplied into base colour so the render matches the game's material pass. Collision-only
nodes (`-colonly` / `-convcolonly`) are hidden.

  blender.exe --background --factory-startup --python tools/assets/render_compare_sheet.py -- \
      <out.png> <old_dir> <new_dir> <slug>... [--samples N] [--width PX]

A slug written as slug@State_Armed keeps only that top-level state (and its children) of a multi-state GLB.

A slug missing from old_dir renders as new only.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bpy
import numpy as np
from mathutils import Vector

VIEW_DIR = Vector((0.55, -1.0, 0.62)).normalized()  # camera looks from front-right, above
LABEL_SIZE = 0.2


def _args():
    argv = sys.argv[sys.argv.index("--") + 1 :]
    opts = {"--samples": "40", "--width": "1500"}
    rest = []
    i = 0
    while i < len(argv):
        if argv[i] in opts:
            opts[argv[i]] = argv[i + 1]
            i += 2
        else:
            rest.append(argv[i])
            i += 1
    out, old_dir, new_dir, *slugs = rest
    return Path(out).resolve(), Path(old_dir).resolve(), Path(new_dir).resolve(), slugs, int(opts["--samples"]), int(opts["--width"])


def _flat_mat(name, rgb, emit=False):
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    bsdf = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*rgb, 1)
    if emit:  # labels stay legible whatever the sun does
        bsdf.inputs["Emission Color"].default_value = (*rgb, 1)
        bsdf.inputs["Emission Strength"].default_value = 1.0
    return m


def _multiply_vertex_color(mat, done):
    if mat is None or mat.name in done or not mat.use_nodes:
        return
    done.add(mat.name)
    nt = mat.node_tree
    bsdf = next((n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"), None)
    if bsdf is None:
        return
    # Blender's glTF importer already multiplies COLOR_0 into the base colour; a second multiply squares it.
    if any(n.type in ("VERTEX_COLOR", "ATTRIBUTE") for n in nt.nodes):
        return
    base = bsdf.inputs["Base Color"]
    vc = nt.nodes.new("ShaderNodeVertexColor")
    mul = nt.nodes.new("ShaderNodeMix")
    mul.data_type = "RGBA"
    mul.blend_type = "MULTIPLY"
    mul.inputs["Factor"].default_value = 1.0
    if base.links:
        nt.links.new(base.links[0].from_socket, mul.inputs["A"])
    else:
        mul.inputs["A"].default_value = base.default_value
    nt.links.new(vc.outputs["Color"], mul.inputs["B"])
    nt.links.new(mul.outputs["Result"], base)


def _root(o):
    while o.parent is not None:
        o = o.parent
    return o


def _import(path: Path, offset_x: float, done_mats: set, state: str = ""):
    """Import a GLB, drop collision nodes (and other states), centre it on offset_x. Returns (meshes, triangles, surfaces)."""
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    new = [o for o in bpy.data.objects if o not in before]
    doomed = [o for o in new if "-colonly" in o.name or "-convcolonly" in o.name]
    if state:
        doomed += [o for o in new if _root(o).name.startswith("State_") and _root(o).name.split(".")[0] != state]
    for o in doomed:
        new.remove(o)
        bpy.data.objects.remove(o, do_unlink=True)
    meshes = [o for o in new if o.type == "MESH"]
    lo, hi = Vector((1e9,) * 3), Vector((-1e9,) * 3)
    for o in meshes:
        for c in o.bound_box:
            w = o.matrix_world @ Vector(c)
            lo, hi = Vector(map(min, lo, w)), Vector(map(max, hi, w))
    ctr = (lo + hi) * 0.5
    for o in new:
        if o.parent is None:
            o.location += Vector((offset_x - ctr.x, -ctr.y, 0.0))
    tris = surfaces = 0
    for o in meshes:
        o.data.calc_loop_triangles()
        tris += len(o.data.loop_triangles)
        surfaces += len({p.material_index for p in o.data.polygons})
        if len(o.data.color_attributes):  # prototypes without COLOR_0 would multiply by black
            for m in o.data.materials:
                _multiply_vertex_color(m, done_mats)
    return meshes, tris, surfaces, hi - lo


def _figure(x: float, mat):
    bpy.ops.mesh.primitive_cylinder_add(vertices=10, radius=0.17, depth=1.52, location=(x, 0, 0.76))
    body = bpy.context.object
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=6, radius=0.13, location=(x, 0, 1.67))
    head = bpy.context.object
    for o in (body, head):
        o.data.materials.append(mat)
    return [body, head]


def _text(body: str, loc: Vector, rot, mat, size=None):
    size = size or LABEL_SIZE
    bpy.ops.object.text_add(location=loc)
    t = bpy.context.object
    t.data.body = body
    t.data.align_x = "CENTER"
    t.data.align_y = "TOP"
    t.data.size = size
    t.rotation_euler = rot
    t.data.materials.append(mat)
    return t


def render_row(slug, old_dir, new_dir, out_png, samples, width):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    done = set()
    asset, _, state = slug.partition("@")
    old_path, new_path = old_dir / f"{asset}.glb", new_dir / f"{asset}.glb"
    entries = []
    probe_old = probe_new = None
    if old_path.exists():
        probe_old = _import(old_path, 0.0, done, state)
    probe_new = _import(new_path, 0.0, done, state)
    span = max(p[3].x for p in (probe_old, probe_new) if p) + 1.4
    # Re-centre: old at -span/2, new at +span/2, figure at 0.
    for probe, sign, tag in ((probe_old, -1, "old"), (probe_new, 1, "new")):
        if probe is None:
            continue
        roots = {o if o.parent is None else o.parent for o in probe[0]}
        for o in roots:
            o.location.x += sign * span * 0.5
        entries.append((tag, probe, sign * span * 0.5))
    if probe_old is None:
        for o in {o if o.parent is None else o.parent for o in probe_new[0]}:
            o.location.x -= span * 0.5
        entries = [("new", probe_new, 0.0)]
    global LABEL_SIZE
    LABEL_SIZE = 0.05 * max(span, 3.0)  # labels scale with the row so every row prints them alike
    ink = _flat_mat("Ink", (0.0, 0.0, 0.0))
    ink_bsdf = ink.node_tree.nodes["Principled BSDF"]
    ink_bsdf.inputs["Roughness"].default_value = 1.0
    ink_bsdf.inputs["Specular IOR Level"].default_value = 0.0  # no sheen: true black text
    fig = _figure(0.0 if probe_old else span * 0.5 + 0.2, _flat_mat("Figure", (0.55, 0.55, 0.58)))

    # Camera: orthographic along VIEW_DIR, framed on everything visible.
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    scene.collection.objects.link(cam)
    scene.camera = cam
    cam.data.type = "ORTHO"
    cam.location = VIEW_DIR * 40
    cam.rotation_euler = (-VIEW_DIR).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    inv = cam.matrix_world.inverted()
    pts = []
    for o in [m for _, p, _ in entries for m in p[0]] + fig:
        pts += [inv @ (o.matrix_world @ Vector(c)) for c in o.bound_box]
    # Labels sit under each model in camera space.
    bottom = min(p.y for p in pts)
    for tag, probe, x in entries:
        mid = inv @ Vector((x, 0, 0))
        loc = cam.matrix_world @ Vector((mid.x, bottom - 0.12, -20))
        label = f"{tag}: {probe[1]} tris, {probe[2]} surf"
        t = _text(label, loc, cam.rotation_euler, ink)
        bpy.context.view_layer.update()
        pts += [inv @ (t.matrix_world @ Vector(c)) for c in t.bound_box]
    top_loc = cam.matrix_world @ Vector((0, max(p.y for p in pts) + 0.45, -20))
    title = _text(slug, top_loc, cam.rotation_euler, ink, size=LABEL_SIZE * 1.25)
    bpy.context.view_layer.update()
    pts += [inv @ (title.matrix_world @ Vector(c)) for c in title.bound_box]
    x0, x1 = min(p.x for p in pts) - 0.3, max(p.x for p in pts) + 0.3
    y0, y1 = min(p.y for p in pts) - 0.2, max(p.y for p in pts) + 0.2
    w, h = x1 - x0, y1 - y0
    cam.location = cam.matrix_world @ Vector(((x0 + x1) * 0.5, (y0 + y1) * 0.5, 0))
    cam.data.ortho_scale = max(w, h)
    scene.render.resolution_x = width
    scene.render.resolution_y = max(64, int(width * h / w))
    if h > w:
        scene.render.resolution_x, scene.render.resolution_y = int(width * w / h), width

    bpy.ops.mesh.primitive_plane_add(size=200, location=(0, 0, 0))
    bpy.context.object.data.materials.append(_flat_mat("Ground", (0.42, 0.38, 0.30)))
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    sun.data.energy = 3.2
    sun.data.angle = 0.25
    sun.rotation_euler = (math.radians(50), 0, math.radians(35))
    scene.collection.objects.link(sun)
    scene.world = bpy.data.worlds.new("W")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes["Background"]
    bg.inputs["Color"].default_value = (0.55, 0.62, 0.72, 1)
    bg.inputs["Strength"].default_value = 0.9
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.use_denoising = True
    scene.view_settings.view_transform = "AgX"
    scene.render.filepath = str(out_png)
    bpy.ops.render.render(write_still=True)


def stitch(rows, out_png, width):
    """Stack row renders vertically (left-aligned on a light strip) into one PNG."""
    arrays = []
    for p in rows:
        img = bpy.data.images.load(str(p))
        w, h = img.size
        a = np.array(img.pixels[:], dtype=np.float32).reshape(h, w, 4)
        bpy.data.images.remove(img)
        pad = np.ones((h, width, 4), dtype=np.float32)
        pad[:, :w] = a[:, :width]
        arrays.append(pad)
        arrays.append(np.ones((8, width, 4), dtype=np.float32) * 0.15)
    sheet = np.concatenate(arrays[::-1][1:], axis=0)  # Blender pixel rows run bottom-up
    sh, sw = sheet.shape[:2]
    out = bpy.data.images.new("Sheet", sw, sh, alpha=True)
    out.pixels = sheet.ravel()
    out.filepath_raw = str(out_png)
    out.file_format = "PNG"
    out.save()


def main():
    out, old_dir, new_dir, slugs, samples, width = _args()
    out.parent.mkdir(parents=True, exist_ok=True)
    rows = []
    for slug in slugs:
        row_png = out.with_name(f"{out.stem}_{slug}.png")
        render_row(slug, old_dir, new_dir, row_png, samples, width)
        rows.append(row_png)
    stitch(rows, out, width)
    print("SHEET", out)


if __name__ == "__main__":
    main()
