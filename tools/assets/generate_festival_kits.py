"""Build the festival GLBs and original Vorbis cues with Blender 4.5 LTS."""

from math import cos, pi, sin, tau
from pathlib import Path
from tempfile import TemporaryDirectory
import wave

import aud
import bpy
import numpy as np
from mathutils import Vector


ASSETS = Path(__file__).resolve().parents[2] / "assets"
GEAR = ASSETS / "models" / "gear" / "shaman"
PROPS = ASSETS / "models" / "props" / "festivals"
AUDIO = ASSETS / "audio" / "festivals"
PALETTE = {
    "Wood Charred": (0.17, 0.084, 0.037), "Wood Honey": (0.36, 0.19, 0.085),
    "Hide Ochre": (0.60, 0.20, 0.073), "Hide Linen": (0.74, 0.54, 0.26),
    "Fiber": (0.38, 0.27, 0.13), "Bone": (0.75, 0.67, 0.47),
    "Shell": (0.19, 0.47, 0.44), "Stone": (0.23, 0.23, 0.21),
    "Flint": (0.068, 0.078, 0.073), "Evergreen": (0.092, 0.23, 0.15),
    "Frost": (0.66, 0.74, 0.72), "Berries": (0.48, 0.069, 0.085),
    "Grain": (0.68, 0.42, 0.13), "Ember": (1.0, 0.31, 0.066),
}
materials = {}
parent = None


def reset():
    global materials, parent
    bpy.ops.wm.read_factory_settings(use_empty=True)
    materials = {}
    parent = None
    for name, color in PALETTE.items():
        material = bpy.data.materials.new(name)
        material.diffuse_color = (*color, 1.0)
        material.use_nodes = True
        shader = material.node_tree.nodes.get("Principled BSDF")
        shader.inputs["Base Color"].default_value = (*color, 1.0)
        shader.inputs["Roughness"].default_value = 0.90
        if name == "Ember":
            shader.inputs["Emission Color"].default_value = (*color, 1.0)
            shader.inputs["Emission Strength"].default_value = 0.8
        materials[name] = material


def module(name):
    global parent
    parent = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(parent)


def coat(name, material):
    obj = bpy.context.object
    obj.name = name
    obj.parent = parent
    obj.data.materials.append(materials[material])
    return obj


def branch(name, start, end, foot, tip, material, sides=7):
    a, b = Vector(start), Vector(end)
    direction = b - a
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=foot, radius2=tip,
                                  depth=direction.length, location=(a + b) / 2)
    obj = coat(name, material)
    obj.rotation_euler = direction.to_track_quat("Z", "Y").to_euler()
    return obj


def pebble(name, point, size, material, divisions=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=divisions, radius=1, location=point)
    obj = coat(name, material)
    obj.scale = size
    return obj


def polygon(name, vertices, faces, material):
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(vertices, [], faces)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    mesh.materials.append(materials[material])
    return obj


def ring(name, center, radii, heights, material, sides=12):
    x, y, z = center
    vertices = [(x + r*cos(tau*i/sides), y + r*sin(tau*i/sides), z + h)
                for r, h in zip(radii, heights) for i in range(sides)]
    faces = [(j*sides+i, j*sides+(i+1) % sides, (j+1)*sides+(i+1) % sides, (j+1)*sides+i)
             for j in range(len(radii)-1) for i in range(sides)]
    polygon(name, vertices, faces, material)


def painted_strip(x, width, height, material):
    verts = [(x-width, 0, height), (x+width, 0, height), (x+width, 0.04, height-0.66),
             (x, 0.12, height-0.55), (x-width, 0.04, height-0.66)]
    polygon("Cut hide pennant", verts, [(0, 1, 3), (1, 2, 3), (0, 3, 4)], material)
    for offset in (-0.085, 0.0, 0.085):
        branch("Painted tally", (x+offset, -0.004, height-0.10), (x+offset, 0.022, height-0.36),
               0.013, 0.010, "Bone", 4)


def banner():
    module("Banner")
    branch("Carved post", (0, 0, -0.08), (0.1, 0, 2.48), 0.10, 0.062, "Wood Charred")
    branch("Crossbar", (-0.65, 0, 2.20), (0.79, 0, 2.25), 0.048, 0.036, "Wood Honey")
    painted_strip(-0.24, 0.30, 2.22, "Hide Ochre")
    painted_strip(0.45, 0.22, 2.23, "Hide Linen")
    pebble("Shell finial", (0.1, 0, 2.5), (0.11, 0.095, 0.15), "Shell", 2)


def garland():
    module("Garland")
    for x in (-1.06, 1.06):
        branch("Hazel stake", (x, 0, -0.03), (x, 0, 1.77), 0.044, 0.036, "Wood Honey")
    points = [(i*0.21, 0, 1.45 + 0.28*(i/5)**2) for i in range(-5, 6)]
    for i, (a, b) in enumerate(zip(points, points[1:])):
        branch("Braided cord", a, b, 0.019, 0.019, "Fiber", 5)
        pebble("Garland shell", (a[0]+0.08, 0, a[2]-0.12), (0.058, 0.026, 0.103),
               ["Shell", "Hide Ochre", "Bone"][i % 3], 2)


def fire_bowl(name, incense=False):
    module(name)
    for i in range(3):
        angle = tau*i/3
        branch("Tripod leg", (0.33*cos(angle), 0.33*sin(angle), 0), (0, 0, 0.49),
               0.058, 0.048, "Wood Charred")
    ring("Stone bowl", (0, 0, 0.43), [0.11, 0.27, 0.34, 0.27, 0.02],
         [0, 0.07, 0.19, 0.21, 0.08], "Stone" if not incense else "Hide Ochre")
    for i in range(6):
        angle = tau*i/6
        pebble("Glowing coals", (0.18*cos(angle), 0.18*sin(angle), 0.57), (0.084, 0.062, 0.048), "Ember")
    if not incense:
        for i in range(3):
            branch("Carved flame", (0.08*i-0.08, 0, 0.51), (0.13*i-0.13, 0.03, 0.86-i*0.06),
                   0.092, 0.005, "Ember", 5)


def ancestors():
    module("AncestorPole")
    branch("Ochre ancestor post", (0, 0, 0), (0, 0, 2.25), 0.16, 0.113, "Wood Charred")
    pebble("Ancestor mask", (0, -0.115, 1.92), (0.27, 0.08, 0.33), "Hide Ochre", 2)
    for x in [-0.13, 0.13]:
        pebble("Shell eye", (x, -0.19, 1.96), (0.052, 0.030, 0.056), "Bone", 2)
        branch("Carved cheek", (x*1.55, -0.15, 1.83), (x*0.36, -0.205, 1.73), 0.029, 0.022, "Flint")
    for z in (0.65, 0.95, 1.25):
        branch("Ochre band", (0, 0, z), (0, 0, z+0.08), 0.151, 0.144, "Hide Ochre")
    module("BoneCairn")
    for i in range(6):
        pebble("Stacked cairn stone", (0.11*sin(i*3.3), 0.04*cos(i), 0.11+i*0.12),
               (0.39-i*0.035, 0.33-i*0.027, 0.14), "Stone", 2)
    pebble("Trophy skull", (0, -0.046, 0.88), (0.19, 0.17, 0.14), "Bone", 2)
    pebble("Muzzle", (0, -0.16, 0.81), (0.13, 0.125, 0.079), "Bone", 2)
    for side in (-1, 1):
        pebble("Painted eye socket", (side*0.09, -0.166, 0.913), (0.049, 0.029, 0.042), "Flint", 2)
        branch("Trophy horn", (side*0.15, 0.023, 0.94), (side*0.26, 0.088, 1.13), 0.064, 0.008, "Bone")
    fire_bowl("IncenseBowl", True)


def feasting():
    module("FeastPlatter")
    for x in (-0.34, 0.34):
        branch("Trestle", (x, 0, -0.02), (x, 0, 0.27), 0.09, 0.07, "Wood Charred")
    ring("Carved serving platter", (0, 0, 0.28), [0.01, 0.58, 0.59, 0.51, 0.01],
         [0, 0, 0.075, 0.085, 0.045], "Wood Honey", 16)
    for i in range(22):
        angle = i * 2.4
        radius = 0.085 * i**0.5
        pebble("Feast berries and nuts", (radius*cos(angle), radius*sin(angle), 0.36),
               (0.059, 0.046, 0.041), "Berries" if i % 3 else "Grain", 2)

    module("HarvestBaskets")
    for x, y, scale in [(-0.38, 0.08, 1), (0.28, -0.10, 0.75)]:
        for i in range(8):
            z = i*0.054*scale
            r = (0.21 + 0.011*i)*scale
            ring("Woven basket coil", (x, y, z), [r, r+0.025, r+0.024, r],
                 [0, 0.015, 0.05, 0.054], "Fiber" if i % 2 else "Hide Linen", 14)
        fill = "Berries" if x < 0 else "Grain"
        for i in range(13):
            angle = i * 2.4
            pebble("Basket produce", (x+cos(angle)*0.055*i**0.5, y+sin(angle)*0.055*i**0.5, scale*0.43),
                   (0.075, 0.068, 0.068), fill, 2)
    module("GrainSheaf")
    for i in range(26):
        angle = i * 2.4
        z = 0.80 + i % 5 * 0.10
        upper = (cos(angle)*(0.13 + i%4*0.043), sin(angle)*(0.13 + i%4*0.043), z)
        branch("Bound grain stalk", (cos(angle)*0.13, sin(angle)*0.13, 0), upper,
               0.012, 0.006, "Grain", 5)
        pebble("Grain ear", upper, (0.035, 0.035, 0.081), "Hide Linen", 2)
    ring("Sheaf tie", (0, 0, 0.37), [0.17, 0.17], [0, 0.073], "Hide Ochre")


def solstice():
    module("EvergreenBoughs")
    for index in range(5):
        angle = index * tau / 5
        end = (0.83*cos(angle), 0.83*sin(angle), 0.21)
        branch("Evergreen bough", (0, 0, 0.10), end, 0.042, 0.017, "Wood Honey")
        for j in range(1, 6):
            t = j / 6
            x, y = end[0]*t, end[1]*t
            leaf = pebble("Fir foliage", (x, y, 0.15+t*0.13), (0.26-t*0.09, 0.17, 0.065), "Evergreen", 2)
            leaf.rotation_euler.z = angle
            frost = pebble("Frost dusting", (x, y, 0.19+t*0.13), (0.14-t*0.055, 0.09, 0.032), "Frost")
            frost.rotation_euler.z = angle

    module("VigilCandles")
    for i in range(7):
        angle = tau*i/7
        x, y = cos(angle)*0.38, sin(angle)*0.38
        z = 0.20 + 0.10*(i % 3)
        ring("Carved vigil cup", (x, y, 0), [0.10, 0.14, 0.16, 0.11, 0.01],
             [0, 0.09, 0.15, 0.15, 0.11], "Stone")
        branch("Tallow candle", (x, y, 0.12), (x, y, z), 0.056, 0.043, "Bone")
        pebble("Candle flame", (x, y, z+0.049), (0.028, 0.027, 0.067), "Ember", 2)

    module("AntlerChimes")
    branch("Chime stand", (-0.42, 0, 0), (-0.36, 0, 2.02), 0.087, 0.049, "Wood Charred")
    branch("Antler beam", (-0.38, 0, 1.98), (0.57, 0, 2.11), 0.062, 0.025, "Bone")
    for i in range(5):
        x = i*0.17-0.25
        z = 1.78-i*0.04
        branch("Rawhide chime cord", (x, 0, 2.01+i*0.022), (x, 0, z), 0.008, 0.008, "Fiber", 4)
        branch("Hollow antler chime", (x, 0, z-0.20-(i%3)*0.07), (x, 0, z),
               0.044, 0.030, "Bone")
        pebble("Copper-colored ochre knot", (x, 0, z), (0.032, 0.032, 0.034), "Hide Ochre")


def staff():
    # Shaft is vertical in the GLB, with the grip at the imported origin.
    branch("Rootwood shaft", (0.027, 0, -0.78), (-0.020, 0, 0.72), 0.027, 0.035, "Wood Charred")
    for z, r in [(-0.70, 0.035), (-0.12, 0.042), (-0.02, 0.043), (0.12, 0.04), (0.62, 0.047)]:
        ring("Rawhide binding", (0, 0, z), [r, r], [0, 0.057], "Hide Ochre", 10)
    for side in (-1, 1):
        a, b, c = (0, 0, 0.59), (side*0.14, 0, 0.82), (side*0.19, 0.03, 1.02)
        branch("Split crest", a, b, 0.044, 0.032, "Bone")
        branch("Antler tine", b, c, 0.033, 0.006, "Bone")
        branch("Antler spur", b, (side*0.28, -0.02, 0.93), 0.027, 0.006, "Bone")
    pebble("Turquoise river stone", (0, 0, 0.78), (0.074, 0.065, 0.10), "Shell", 2)
    for i in range(3):
        x = 0.065*i - 0.067
        branch("Charm sinew", (x, -0.038, 0.67), (x+0.025, -0.05, 0.37-i*0.036),
               0.007, 0.007, "Fiber", 5)
        pebble("Hanging shell disc", (x+0.025, -0.05, 0.36-i*0.036),
               (0.045, 0.019, 0.061), "Bone", 2)


def join_module_meshes():
    # Keep each reusable module to one mesh, with a surface per material.
    groups = [obj for obj in bpy.context.scene.objects if obj.type == "EMPTY"]
    if not groups:
        groups = [None]
    for group in groups:
        meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH" and obj.parent == group]
        if not meshes:
            continue
        bpy.ops.object.select_all(action="DESELECT")
        for mesh in meshes:
            mesh.select_set(True)
        bpy.context.view_layer.objects.active = meshes[0]
        bpy.ops.object.join()
        mesh = bpy.context.object
        mesh.name = group.name + " Mesh" if group else "Antler Staff"
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)


def export(path):
    join_module_meshes()
    path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", export_materials="EXPORT")


def make_cues():
    rate = 32000
    rng = np.random.default_rng(1427)
    cues = {
        "gathering": (3.4, [(0.1, 73), (0.58, 82), (1.34, 72), (1.74, 90)], [(0.24, 430), (2.04, 548)]),
        "chant": (3.1, [], [(0.1, 111), (0.65, 132), (1.38, 148), (1.87, 111)]),
        "bones": (2.8, [(0.0, 64), (0.6, 57)], [(0.12, 365), (0.34, 488), (0.83, 612)]),
        "harvest": (2.8, [(0.0, 84), (0.23, 99), (0.52, 83), (0.76, 105)], [(0.48, 525), (0.76, 657), (0.94, 785)]),
        "winter": (3.2, [(0.0, 69)], [(0.0, 397), (0.30, 532), (0.65, 595), (0.98, 793)]),
    }
    AUDIO.mkdir(parents=True, exist_ok=True)
    with TemporaryDirectory(prefix="fallow-festival-audio-") as scratch:
        for name, (length, drums, chimes) in cues.items():
            time = np.arange(int(length*rate)) / rate
            noise = rng.normal(0, 1, len(time))
            output = np.convolve(noise, np.ones(28)/28, mode="same") * 0.028
            for at, hz in drums:
                onset = int(at*rate)
                t = time[:len(time)-onset]
                phase = hz*t + 6*(1-np.exp(-t*21))
                output[onset:] += (0.58*np.sin(tau*phase)*np.exp(-t*14)
                                   + noise[onset:]*0.085*np.exp(-t*70))
            for at, hz in chimes:
                onset = int(at*rate)
                t = time[:len(time)-onset]
                if name == "chant":
                    vibrato = 0.11*np.sin(tau*4.2*t)
                    voice = sum(np.sin(tau*hz*k*t + vibrato) / (1+k*k*0.24) for k in range(1, 7))
                    output[onset:] += voice * 0.13 * np.sin(np.pi*np.minimum(1, t/0.86))**1.5
                else:
                    bell = np.sin(tau*hz*t) + 0.42*np.sin(tau*hz*2.47*t)*np.exp(-t*3.0)
                    output[onset:] += bell * 0.23 * (1-np.exp(-t*270)) * np.exp(-t*3.2)
            output *= np.minimum(1, (length-time)/0.20)
            wav = str(Path(scratch) / (name + ".wav"))
            with wave.open(wav, "wb") as pcm:
                pcm.setparams((1, 2, rate, 0, "NONE", "not compressed"))
                pcm.writeframes((np.clip(output, -1, 1) * 32767).astype("<i2").tobytes())
            aud.Sound(wav).write(str(AUDIO / (name + ".ogg")), rate, aud.CHANNELS_MONO,
                                 aud.FORMAT_FLOAT32, aud.CONTAINER_OGG, aud.CODEC_VORBIS, 96000, 4096)


if __name__ == "__main__":
    for name, author in [
        ("shared", lambda: (banner(), garland(), fire_bowl("HearthBrazier"))),
        ("bones", ancestors), ("harvest", feasting), ("winter", solstice),
    ]:
        reset()
        author()
        export(PROPS / (name + ".glb"))
    reset()
    staff()
    export(GEAR / "shaman_staff.glb")
    make_cues()
