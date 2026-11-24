"""Shared Blender 4.5 helpers for overhaul concept renders (not final exports).

Concept renders use EEVEE with flat low-poly geometry, per-material distance haze,
and a small render size. `psx_post.py` then applies the PSX-style post filter.
"""

from __future__ import annotations

import math
import random
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

REPO_ROOT = Path(__file__).resolve().parents[3]
MODELS = REPO_ROOT / "assets" / "models"

_MATS: dict = {}
HAZE = {"color": (0.62, 0.66, 0.62), "start": 40.0, "end": 260.0, "amount": 0.0}


def reset(haze_color=(0.62, 0.66, 0.62), haze_start=40.0, haze_end=260.0, haze_amount=0.0):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _MATS.clear()
    haze_color = srgb(haze_color)
    HAZE.update(color=haze_color, start=haze_start, end=haze_end, amount=haze_amount)
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE_NEXT"
    scene.eevee.taa_render_samples = 16
    scene.render.film_transparent = False
    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"
    world = bpy.data.worlds.new("World")
    scene.world = world
    world.use_nodes = True
    bg = world.node_tree.nodes["Background"]
    bg.inputs[0].default_value = (*haze_color, 1.0)
    bg.inputs[1].default_value = 0.55
    return scene


def srgb(c):
    """Accept '#rrggbb' or an sRGB 0..1 tuple and return linear RGB."""
    if isinstance(c, str):
        c = tuple(int(c.lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
    return tuple((x / 12.92) if x <= 0.04045 else ((x + 0.055) / 1.055) ** 2.4 for x in c[:3])


def mat(name: str, color, rough=0.95, emission=None, emission_strength=0.0, haze=True, alpha=1.0):
    """Flat material (sRGB colour) whose colour mixes toward the scene haze colour with view distance."""
    color = srgb(color)
    if emission is not None:
        emission = srgb(emission)
    key = (name, tuple(color), emission, emission_strength, haze, alpha)
    if key in _MATS:
        return _MATS[key]
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    nodes = nt.nodes
    links = nt.links
    bsdf = nodes["Principled BSDF"]
    bsdf.inputs["Base Color"].default_value = (*color[:3], 1.0)
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Specular IOR Level"].default_value = 0.0
    if emission is not None:
        bsdf.inputs["Emission Color"].default_value = (*emission[:3], 1.0)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    out = nodes["Material Output"]
    if alpha < 1.0:
        bsdf.inputs["Alpha"].default_value = alpha
        m.surface_render_method = "BLENDED"
    if haze and HAZE["amount"] > 0.0:
        cam = nodes.new("ShaderNodeCameraData")
        mr = nodes.new("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value = HAZE["start"]
        mr.inputs["From Max"].default_value = HAZE["end"]
        mr.inputs["To Max"].default_value = HAZE["amount"]
        mr.clamp = True
        links.new(cam.outputs["View Distance"], mr.inputs["Value"])
        emit = nodes.new("ShaderNodeEmission")
        emit.inputs["Color"].default_value = (*HAZE["color"], 1.0)
        emit.inputs["Strength"].default_value = 1.0
        mix = nodes.new("ShaderNodeMixShader")
        links.new(mr.outputs["Result"], mix.inputs["Fac"])
        links.new(bsdf.outputs["BSDF"], mix.inputs[1])
        links.new(emit.outputs["Emission"], mix.inputs[2])
        links.new(mix.outputs["Shader"], out.inputs["Surface"])
    _MATS[key] = m
    return m


def _finish(obj, material, flat=True):
    if material is not None:
        obj.data.materials.append(material)
    if flat:
        for p in obj.data.polygons:
            p.use_smooth = False
    return obj


def _obj_from_bmesh(bm, name, loc, rot=(0, 0, 0)):
    """Link a bmesh as a new object (fast data-API path; operators slow down as scenes grow)."""
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(o)
    o.location = loc
    o.rotation_euler = rot
    return o


def box(loc, size, material, rot=(0, 0, 0)):
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2]))
    return _finish(_obj_from_bmesh(bm, "Box", loc, rot), material)


def cyl(loc, radius, depth, material, verts=6, rot=(0, 0, 0), radius2=None):
    bm = bmesh.new()
    r2 = radius if radius2 is None else radius2
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=verts, radius1=radius, radius2=r2, depth=depth)
    return _finish(_obj_from_bmesh(bm, "Cyl", loc, rot), material)


def cone(loc, radius, depth, material, verts=6, rot=(0, 0, 0), radius2=0.0):
    return cyl(loc, radius, depth, material, verts=verts, rot=rot, radius2=radius2)


def ico(loc, radius, material, subdiv=1, scale=(1, 1, 1), jitter=0.0, seed=0):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=max(1, subdiv), radius=radius)
    rng = random.Random(seed)
    for v in bm.verts:
        co = v.co.copy()
        if jitter > 0:
            co += Vector((rng.uniform(-jitter, jitter), rng.uniform(-jitter, jitter), rng.uniform(-jitter, jitter)))
        v.co = Vector((co.x * scale[0], co.y * scale[1], co.z * scale[2]))
    return _finish(_obj_from_bmesh(bm, "Ico", loc), material)


def stick(a, b, radius, material, verts=5):
    a = Vector(a)
    b = Vector(b)
    d = b - a
    o = cyl((a + b) / 2, radius, d.length, material, verts=verts)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("Z", "Y")
    return o


def plane(loc, size, material, subdiv=0, noise=0.0, seed=0):
    bm = bmesh.new()
    n = max(2, subdiv)
    bmesh.ops.create_grid(bm, x_segments=n, y_segments=n, size=0.5)
    rng = random.Random(seed)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z + (rng.uniform(-noise, noise) if noise > 0 else 0.0)))
    return _finish(_obj_from_bmesh(bm, "Plane", loc), material)


def vertex_color_ground(obj, palette, seed=0, scale=0.25, override=None):
    """Assign per-face colours from a palette with smooth value noise, through a colour attribute."""
    rng = random.Random(seed)
    me = obj.data
    attr = me.color_attributes.new("Col", "BYTE_COLOR", "CORNER")
    offs = [(rng.uniform(0, 100), rng.uniform(0, 100)) for _ in range(3)]
    for poly in me.polygons:
        c = poly.center
        n = 0.0
        for i, (ox, oy) in enumerate(offs):
            f = scale * (2 ** i)
            n += math.sin(c.x * f + ox) * math.cos(c.y * f * 1.3 + oy) / (2 ** i)
        n = (n + 1.6) / 3.2
        n = min(0.999, max(0.0, n + rng.uniform(-0.12, 0.12)))
        col = palette[int(n * len(palette))]
        if override is not None:
            col = override(c, n, col) or col
        if isinstance(col, str):
            col = tuple(int(col.lstrip("#")[i:i + 2], 16) / 255.0 for i in (0, 2, 4))
        for li in poly.loop_indices:
            attr.data[li].color_srgb = (*col, 1.0)
    m = bpy.data.materials.new("GroundVC")
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes["Principled BSDF"]
    bsdf.inputs["Roughness"].default_value = 1.0
    bsdf.inputs["Specular IOR Level"].default_value = 0.0
    vc = nt.nodes.new("ShaderNodeVertexColor")
    vc.layer_name = "Col"
    nt.links.new(vc.outputs["Color"], bsdf.inputs["Base Color"])
    if HAZE["amount"] > 0.0:
        cam = nt.nodes.new("ShaderNodeCameraData")
        mr = nt.nodes.new("ShaderNodeMapRange")
        mr.inputs["From Min"].default_value = HAZE["start"]
        mr.inputs["From Max"].default_value = HAZE["end"]
        mr.inputs["To Max"].default_value = HAZE["amount"]
        mr.clamp = True
        nt.links.new(cam.outputs["View Distance"], mr.inputs["Value"])
        emit = nt.nodes.new("ShaderNodeEmission")
        emit.inputs["Color"].default_value = (*HAZE["color"], 1.0)
        mix = nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(mr.outputs["Result"], mix.inputs["Fac"])
        nt.links.new(bsdf.outputs["BSDF"], mix.inputs[1])
        nt.links.new(emit.outputs["Emission"], mix.inputs[2])
        nt.links.new(mix.outputs["Shader"], nt.nodes["Material Output"].inputs["Surface"])
    obj.data.materials.clear()
    obj.data.materials.append(m)
    for p in me.polygons:
        p.use_smooth = False


def import_glb(path: Path, loc=(0, 0, 0), rot_z=0.0, keep_only_prefix: str | None = None, scale=1.0):
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(path))
    new = [o for o in bpy.data.objects if o not in before]
    roots = [o for o in new if o.parent is None]
    if keep_only_prefix:
        for o in new:
            top = o
            while top.parent is not None and not top.parent.name.startswith(keep_only_prefix):
                top = top.parent
        # hide every stage that is not the requested one
        for o in new:
            chain = []
            p = o
            while p is not None:
                chain.append(p.name)
                p = p.parent
            stage = [n for n in chain if n.startswith("Stage_") or n.startswith("Collider")]
            if stage and not any(n.startswith(keep_only_prefix) for n in stage):
                o.hide_render = True
                o.hide_viewport = True
    for r in roots:
        r.location = Vector(loc) + r.location
        r.rotation_mode = "XYZ"
        r.rotation_euler.z += rot_z
        r.scale = (scale, scale, scale)
    # Hide helper spheres shipped with character rigs, and stop imported animations posing the rig
    for o in new:
        if o.name.startswith("Icosphere"):
            o.hide_render = True
        if o.animation_data is not None:
            o.animation_data.action = None
    return new


def sun(energy=3.2, rot=(math.radians(50), math.radians(10), math.radians(35)), color=(1.0, 0.95, 0.86)):
    d = bpy.data.lights.new("Sun", "SUN")
    d.energy = energy
    d.color = color
    d.angle = math.radians(3)
    o = bpy.data.objects.new("Sun", d)
    bpy.context.collection.objects.link(o)
    o.rotation_euler = rot
    return o


def point_light(loc, color, energy=120.0, radius=0.2):
    d = bpy.data.lights.new("Pt", "POINT")
    d.energy = energy
    d.color = color
    d.shadow_soft_size = radius
    o = bpy.data.objects.new("Pt", d)
    bpy.context.collection.objects.link(o)
    o.location = loc
    return o


def camera(loc, target, fov_deg=50.0, ortho_scale=None):
    c = bpy.data.cameras.new("Cam")
    c.clip_end = 3000
    if ortho_scale:
        c.type = "ORTHO"
        c.ortho_scale = ortho_scale
    else:
        c.angle = math.radians(fov_deg)
    o = bpy.data.objects.new("Cam", c)
    bpy.context.collection.objects.link(o)
    o.location = loc
    d = Vector(target) - Vector(loc)
    o.rotation_mode = "QUATERNION"
    o.rotation_quaternion = d.to_track_quat("-Z", "Y")
    bpy.context.scene.camera = o
    return o


def render(path: Path, w=480, h=300):
    scene = bpy.context.scene
    scene.render.resolution_x = w
    scene.render.resolution_y = h
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    path.parent.mkdir(parents=True, exist_ok=True)
    scene.render.filepath = str(path)
    bpy.ops.render.render(write_still=True)
    print("RENDERED", path)
