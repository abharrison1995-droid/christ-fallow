"""Shared Blender 4.5 headless Cycles CPU rendering and reference import utilities."""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector

REPO_ROOT = Path(__file__).resolve().parents[3]


def setup_render(width: int = 512, height: int = 384, samples: int = 16, bg_rgb=(0.24, 0.23, 0.19)) -> None:
    scene = bpy.context.scene
    scene.render.engine = "CYCLES"
    scene.cycles.device = "CPU"
    scene.cycles.samples = samples
    scene.cycles.max_bounces = 2
    scene.cycles.diffuse_bounces = 1
    scene.cycles.glossy_bounces = 1
    scene.cycles.transparent_max_bounces = 2
    scene.cycles.use_denoising = False
    scene.render.resolution_x = width
    scene.render.resolution_y = height
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.image_settings.color_mode = "RGB"

    if scene.world is None:
        scene.world = bpy.data.worlds.new("GalleryWorld")
    scene.world.use_nodes = True
    bg = scene.world.node_tree.nodes.get("Background")
    if bg:
        bg.inputs["Color"].default_value = (*bg_rgb, 1.0)
        bg.inputs["Strength"].default_value = 0.72

    scene.view_settings.view_transform = "Standard"
    scene.view_settings.look = "None"


def add_gallery_lights_and_ground(ground_size: float = 40.0, ground_rgb=(0.28, 0.26, 0.21)) -> bpy.types.Object:
    # Sun key
    sun_data = bpy.data.lights.new(name="GallerySun", type="SUN")
    sun_data.energy = 2.6
    sun_data.color = (1.0, 0.94, 0.84)
    sun_obj = bpy.data.objects.new(name="GallerySun", object_data=sun_data)
    sun_obj.rotation_euler = (math.radians(48), math.radians(16), math.radians(-38))
    bpy.context.scene.collection.objects.link(sun_obj)

    # Cool rim / fill sun
    fill_data = bpy.data.lights.new(name="GalleryFill", type="SUN")
    fill_data.energy = 0.75
    fill_data.color = (0.76, 0.84, 0.95)
    fill_obj = bpy.data.objects.new(name="GalleryFill", object_data=fill_data)
    fill_obj.rotation_euler = (math.radians(62), 0.0, math.radians(142))
    bpy.context.scene.collection.objects.link(fill_obj)

    # Matte ground plane
    bpy.ops.mesh.primitive_plane_add(size=ground_size, location=(0.0, 0.0, 0.0))
    ground = bpy.context.active_object
    ground.name = "GalleryGround"
    mat = bpy.data.materials.new("Mat_GalleryGround")
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf:
        bsdf.inputs["Base Color"].default_value = (*ground_rgb, 1.0)
        bsdf.inputs["Roughness"].default_value = 0.98
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.0
    ground.data.materials.append(mat)
    return ground


def ensure_camera(name: str = "GalleryCam", lens: float = 38.0) -> bpy.types.Object:
    cam_obj = bpy.data.objects.get(name)
    if cam_obj is None:
        cam_data = bpy.data.cameras.new(name)
        cam_obj = bpy.data.objects.new(name, cam_data)
        bpy.context.scene.collection.objects.link(cam_obj)
    cam_obj.data.lens = lens
    bpy.context.scene.camera = cam_obj
    return cam_obj


def aim_camera(cam_obj: bpy.types.Object, location: tuple[float, float, float], target: tuple[float, float, float]) -> None:
    cam_obj.location = Vector(location)
    direction = Vector(target) - cam_obj.location
    cam_obj.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()


def render_to_file(cam_obj: bpy.types.Object, location, target, out_path: Path, lens: float = 38.0) -> Path:
    cam_obj.data.lens = lens
    aim_camera(cam_obj, location, target)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.context.scene.render.filepath = str(out_path)
    bpy.ops.render.render(write_still=True)
    return out_path


def import_glb_group(rel_path: str, group_name: str, location=(0.0, 0.0, 0.0), keep_objects=None) -> bpy.types.Object:
    """Import a GLB cleanly under a parent Empty and optionally filter kept child names."""
    glb_path = REPO_ROOT / rel_path
    before = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=str(glb_path))
    after = set(bpy.data.objects)
    imported = [o for o in (after - before)]

    parent = bpy.data.objects.new(group_name, None)
    bpy.context.scene.collection.objects.link(parent)
    parent.location = Vector(location)

    for obj in imported:
        if obj.parent is None:
            obj.parent = parent
        if keep_objects is not None and obj.type == "MESH":
            if not any(k in obj.name for k in keep_objects):
                obj.hide_render = True
                obj.hide_viewport = True
    return parent
