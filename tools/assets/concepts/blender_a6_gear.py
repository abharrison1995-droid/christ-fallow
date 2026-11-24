"""A6 Combat gear concept renders: zone armour by material and tier, plus stuck projectiles.

Run headless:
  blender -b --factory-startup --python tools/assets/concepts/blender_a6_gear.py
Writes raw renders to captures/galleries/a6_gear_concept/raw/. Concept geometry on the live
Crag-Born broad body in its rest pose; not an export.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
import concept_scene as cs  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = cs.REPO_ROOT / "captures" / "galleries" / "a6_gear_concept" / "raw"
BODY = cs.MODELS / "characters" / "lineages" / "crag_born" / "crag_born_broad.glb"
SHIELD = cs.MODELS / "gear" / "spearman" / "hide_buckler.glb"

# Rest-pose bone joints of the shared 17-bone rig (character faces +Y).
J = {
    "head": Vector((0, 0.03, 1.73)),
    "neck": Vector((0, 0.01, 1.5)),
    "chest_top": 1.45,
    "hips": 0.97,
    "sh": Vector((0.22, 0, 1.42)),
    "el": Vector((0.37, 0, 1.2)),
    "wr": Vector((0.445, 0.021, 0.94)),
    "hip": Vector((0.131, 0, 0.94)),
    "kn": Vector((0.144, 0.016, 0.52)),
    "an": Vector((0.148, -0.015, 0.14)),
}

MATERIALS = {
    "padded": {"label": "Padded hide", "resists": "blunt", "base": "#8f876c", "dark": "#5c5444", "accent": "#cdbf98"},
    "layered": {"label": "Layered leather", "resists": "slash", "base": "#7a4a2c", "dark": "#4a2c1c", "accent": "#b07a4a"},
    "plate": {"label": "Bone and wood plates", "resists": "stab", "base": "#d8ccb0", "dark": "#7a5a38", "accent": "#efe6d2"},
}
TRIM = "#c8483a"


def mirror(v: Vector, s: int) -> Vector:
    return Vector((v.x * s, v.y, v.z))


def ring_pieces(z0, z1, rx, ry, n, make, start=0.0, span=math.tau):
    for i in range(n):
        a = start + (i + 0.5) / n * span
        make(Vector((math.cos(a) * rx, math.sin(a) * ry, (z0 + z1) / 2)), a)


def tube(a, b, r, m, verts=8):
    return cs.stick(a, b, r, m, verts=verts)


def armour(material: str, tier: int, bold: bool):
    """Build head, torso, arm and leg pieces. Tier 1 partial, tier 2 full, tier 3 layered with trim."""
    spec = MATERIALS[material]
    base = cs.mat(f"{material}_base", spec["base"])
    dark = cs.mat(f"{material}_dark", spec["dark"])
    acc = cs.mat(f"{material}_acc", spec["accent"])
    trim = cs.mat("FactionTrim", TRIM)
    k = 1.35 if bold else 1.0  # thickness / silhouette exaggeration
    t_top = J["chest_top"] - (0.12 if tier == 1 else 0.0)
    t_bot = J["hips"] + (0.12 if tier == 1 else -0.06)
    rx, ry = 0.215 + 0.02 * k, 0.15 + 0.02 * k

    # ---------------- torso ----------------
    if material == "padded":
        rows = 3 if tier == 1 else 5
        for i in range(rows):
            z = t_bot + (i + 0.5) * (t_top - t_bot) / rows
            cs.cyl((0, 0, z), rx * (1.04 + 0.04 * k), (t_top - t_bot) / rows * 0.86, base if i % 2 else dark, verts=10).scale.y = ry / rx
        if tier >= 3:
            cs.cyl((0, 0, t_top - 0.02), rx * 1.25, 0.08, acc, verts=10).scale.y = ry / rx * 1.1
    elif material == "layered":
        rows = 2 if tier == 1 else 4
        for r in range(rows):
            z0 = t_bot + r * (t_top - t_bot) / rows
            z1 = z0 + (t_top - t_bot) / rows * 1.25

            def plate(p, a, z0=z0, z1=z1, r=r):
                o = cs.box((p.x * 1.08, p.y * 1.08, (z0 + z1) / 2), (0.1 * k, 0.025 * k, (z1 - z0)),
                           base if (r % 2) else dark, rot=(math.radians(-8), 0, a + math.pi / 2))
                return o
            ring_pieces(z0, z1, rx, ry, 14, plate)
        if tier >= 3:
            for s in (-1, 1):
                cs.box((0.08 * s, ry + 0.03, (t_top + t_bot) / 2 + 0.05), (0.05, 0.02, 0.36), trim)
    else:
        n = 10 if tier == 1 else 16

        def slat(p, a):
            front = math.sin(a) > -0.2
            return cs.box((p.x * 1.08, p.y * 1.08, p.z), (0.06 * k, 0.03 * k, (t_top - t_bot) * (1.0 if front else 0.9)),
                          acc if int(a * 10) % 2 else base, rot=(0, 0, a + math.pi / 2))
        ring_pieces(t_bot, t_top, rx, ry, n, slat)
        for z in (t_bot + 0.06, t_top - 0.06):
            cs.cyl((0, 0, z), rx * 1.12, 0.03, dark, verts=12).scale.y = ry / rx * 1.08
        if tier >= 2:
            cs.cyl((0, ry + 0.06, (t_top + t_bot) / 2 + 0.06), 0.1 * k, 0.03, acc, verts=8,
                   rot=(math.radians(90), 0, 0))
        if tier >= 3:
            cs.cyl((0, ry + 0.08, (t_top + t_bot) / 2 + 0.06), 0.05 * k, 0.04, trim, verts=8, rot=(math.radians(90), 0, 0))

    # ---------------- head ----------------
    h = J["head"]
    if material == "padded":
        cap = cs.ico((h.x, h.y - 0.01, h.z + 0.06), 0.16 * (1 + 0.08 * k), base, subdiv=2, scale=(1, 1.05, 0.7))
        if tier >= 2:
            cs.cyl((h.x, h.y, h.z + 0.02), 0.175 * (1 + 0.06 * k), 0.06, dark, verts=10)
        if tier >= 3:
            for s in (-1, 1):
                cs.box((0.15 * s, h.y + 0.02, h.z - 0.07), (0.04, 0.1, 0.14), dark)
        if tier == 1:
            cap.scale.z = 0.5
    elif material == "layered":
        segs = 6 if tier == 1 else 10
        for i in range(segs):
            a = i / segs * math.tau
            cs.box((h.x + math.cos(a) * 0.13, h.y + math.sin(a) * 0.13, h.z + 0.07), (0.09, 0.02 * k, 0.16),
                   base if i % 2 else dark, rot=(math.radians(14), 0, a + math.pi / 2))
        if tier >= 2:
            for s in (-1, 1):
                cs.box((0.14 * s, h.y + 0.04, h.z - 0.08), (0.03, 0.08, 0.15 * k), dark)
        if tier >= 3:
            cs.box((0, h.y, h.z + 0.2), (0.03, 0.22, 0.08), trim)
    else:
        if tier == 1:
            cs.cyl((h.x, h.y, h.z + 0.08), 0.165, 0.07, acc, verts=8)
        else:
            cs.ico((h.x, h.y - 0.01, h.z + 0.07), 0.165 * (1 + 0.06 * k), acc, subdiv=1, scale=(1, 1.08, 0.72))
            cs.box((0, h.y + 0.15, h.z + 0.05), (0.26, 0.04, 0.05 * k), dark)  # brow ridge
        if tier >= 3:
            for s in (-1, 1):
                horn0 = Vector((0.13 * s, h.y, h.z + 0.14))
                tube(horn0, horn0 + Vector((0.12 * s * k, 0.06, 0.16 * k)), 0.025, acc, verts=5)
            cs.box((0, h.y + 0.17, h.z + 0.12), (0.06, 0.02, 0.06), trim)

    # ---------------- arms ----------------
    for s in (-1, 1):
        sh, el, wr = mirror(J["sh"], s), mirror(J["el"], s), mirror(J["wr"], s)
        if tier >= 2:  # upper arm / shoulder
            if material == "padded":
                tube(sh, el.lerp(sh, 0.15), 0.08 * k, base)
                cs.ico(sh + Vector((0.02 * s, 0, 0.03)), 0.11 * k, dark, subdiv=1, scale=(1, 1, 0.7))
            elif material == "layered":
                for i in range(3 if tier == 2 else 4):
                    p = sh.lerp(el, 0.1 + i * 0.18)
                    cs.box((p.x + 0.03 * s, p.y, p.z + 0.04), (0.13 * k, 0.16, 0.03),
                           base if i % 2 else dark, rot=(0, math.radians(-38 * s), 0))
            else:
                for i in range(3):
                    off = Vector((0, (i - 1) * 0.05, 0))
                    tube(sh + off + Vector((0.03 * s, 0, 0)), el + off, 0.022 * k, acc if i != 1 else base, verts=5)
                cs.ico(sh + Vector((0.03 * s, 0, 0.05)), 0.09 * k, acc, subdiv=1, scale=(1, 1, 0.45))
        # forearm bracer (all tiers)
        a, b = el.lerp(wr, 0.15), wr.lerp(el, 0.05)
        if material == "padded":
            for i in range(3):
                tube(a.lerp(b, i / 3), a.lerp(b, (i + 0.8) / 3), 0.062 * k, base if i % 2 else dark)
        elif material == "layered":
            tube(a, b, 0.058 * k, dark)
            for i in range(2 if tier == 1 else 3):
                p = a.lerp(b, 0.2 + i * 0.3)
                cs.cyl(p, 0.066 * k, 0.05, base, verts=8)
        else:
            for i in range(4):
                ang = i / 4 * math.tau
                off = Vector((math.cos(ang) * 0.05, math.sin(ang) * 0.05, 0))
                tube(a + off, b + off, 0.018 * k, acc, verts=5)
            cs.cyl(a.lerp(b, 0.5), 0.07 * k, 0.035, dark, verts=8)
        if tier >= 3:
            cs.cyl(b, 0.072 * k, 0.03, trim, verts=8)

    # ---------------- legs ----------------
    for s in (-1, 1):
        hp, kn, an = mirror(J["hip"], s), mirror(J["kn"], s), mirror(J["an"], s)
        if tier >= 2:  # thigh
            if material == "padded":
                for i in range(3):
                    tube(hp.lerp(kn, 0.1 + i * 0.27), hp.lerp(kn, 0.33 + i * 0.27), 0.1 * k, base if i % 2 else dark)
            elif material == "layered":
                for i in range(2):
                    for j in range(3):
                        ang = -0.8 + j * 0.8 + (math.pi / 2)
                        p = hp.lerp(kn, 0.15 + i * 0.35) + Vector((math.cos(ang) * 0.095 * s, math.sin(ang) * 0.09, 0))
                        cs.box(p, (0.07 * k, 0.025, 0.24), base if (i + j) % 2 else dark, rot=(math.radians(6), 0, ang))
            else:
                cs.box(hp.lerp(kn, 0.45) + Vector((0, 0.1, 0)), (0.11 * k, 0.03, 0.3), base, rot=(math.radians(-4), 0, 0))
                cs.box(hp.lerp(kn, 0.45) + Vector((0.09 * s, 0.02, 0)), (0.03, 0.09 * k, 0.28), base)
        # shin (all tiers)
        a, b = kn.lerp(an, 0.12), an.lerp(kn, 0.1)
        if material == "padded":
            for i in range(3 if tier > 1 else 2):
                tube(a.lerp(b, i / 3), a.lerp(b, (i + 0.85) / 3), 0.07 * k, base if i % 2 else dark)
        elif material == "layered":
            tube(a, b, 0.064 * k, dark)
            for i in range(3):
                cs.box(a.lerp(b, 0.15 + i * 0.32) + Vector((0, 0.065, 0)), (0.1 * k, 0.03, 0.1), base,
                       rot=(math.radians(-15), 0, 0))
        else:
            cs.box(a.lerp(b, 0.5) + Vector((0, 0.06, 0)), (0.1 * k, 0.03, (a - b).length), base)
            for i in range(2):
                cs.cyl(a.lerp(b, 0.15 + i * 0.7), 0.074 * k, 0.03, dark, verts=8)
            cs.cyl(kn + Vector((0, 0.08, 0)), 0.06 * k, 0.03, acc, verts=8, rot=(math.radians(90), 0, 0))
        if tier >= 3:
            cs.cyl(a, 0.08 * k, 0.03, trim, verts=8)


def stage(cam_loc=(1.7, 3.3, 1.55), target=(0, 0, 0.98), fov=33, studio=True):
    cs.reset(haze_color="#7f8574")
    if studio:
        floor = cs.plane((0, 0, 0), (30, 30), cs.mat("Floor", "#7d7a64"))
    cs.sun(energy=3.6, rot=(math.radians(55), 0, math.radians(150)))
    cs.camera(cam_loc, target, fov_deg=fov)


def projectile(kind: str, tip: Vector, direction: Vector, variant: str):
    """Stuck arrow or javelin. tip is buried point; direction points out of the body."""
    d = direction.normalized()
    shaft_m = cs.mat("Shaft", "#8a6a44")
    head_m = cs.mat("FlintHead", "#3d3a38")
    fletch_m = cs.mat("Fletch", "#e8e0cc")
    bind_m = cs.mat("Binding", "#5a3a22")
    length = 0.72 if kind == "arrow" else 1.5
    r = 0.011 if kind == "arrow" else 0.02
    if variant == "full":
        out_len = length * 0.75
    elif variant == "stub":
        out_len = length * 0.38
    else:  # snapped
        out_len = length * 0.22
    end = tip + d * out_len
    tube(tip, end, r * (1.4 if kind == "javelin" else 1.0), shaft_m, verts=5)
    cs.cyl(tip + d * 0.02, r * 2.6, 0.03, bind_m, verts=5).rotation_mode = "QUATERNION"
    if variant in ("full", "stub"):
        if kind == "arrow":
            for i in range(3):
                ang = i / 3 * math.tau
                side = d.orthogonal().normalized()
                side.rotate(__import__("mathutils").Quaternion(d, ang))
                f0 = end - d * 0.14
                o = cs.box((f0 + side * 0.022 + d * 0.06), (0.004, 0.035, 0.12), fletch_m)
                o.rotation_mode = "QUATERNION"
                o.rotation_quaternion = d.to_track_quat("Z", "Y") @ __import__("mathutils").Quaternion((0, 0, 1), ang)
        else:
            cs.cyl(end - d * 0.05, r * 1.8, 0.08, bind_m, verts=5)
    else:
        # splintered end
        for i in range(3):
            side = d.orthogonal().normalized() * 0.012
            side.rotate(__import__("mathutils").Quaternion(d, i * 2.1))
            tube(end, end + d * 0.05 + side, 0.004, shaft_m, verts=4)


def stuck_set(variant: str):
    # torso front, left thigh, right upper arm, back-angled javelin in torso side
    projectile("arrow", Vector((0.06, 0.15, 1.25)), Vector((0.25, 1.0, 0.15)), variant)
    projectile("arrow", Vector((0.17, 0.08, 0.72)), Vector((0.5, 1.0, -0.1)), variant)
    projectile("arrow", Vector((-0.31, 0.06, 1.3)), Vector((-0.5, 1.0, 0.3)), variant)
    projectile("javelin", Vector((-0.12, 0.13, 1.05)), Vector((-0.45, 1.0, 0.35)), variant)


def main():
    # 1. Per material, per tier, per direction (wrapped vs bold)
    for bold in (False, True):
        for mkey in MATERIALS:
            for tier in (1, 2, 3):
                stage()
                cs.import_glb(BODY)
                armour(mkey, tier, bold)
                tag = "bold" if bold else "wrapped"
                cs.render(OUT / f"armour_{tag}_{mkey}_t{tier}.png", 300, 380)
    # 2. Command-zoom lineups: bare + 9 sets per direction at 12 m, 30 degrees
    for bold in (False, True):
        cs.reset(haze_color="#7f8574")
        cs.plane((0, 0, 0), (60, 60), cs.mat("Floor", "#7d7a64"))
        cs.sun(energy=3.6, rot=(math.radians(55), 0, math.radians(150)))
        x = 6.3
        cs.import_glb(BODY, (x, 0, 0))
        for mkey in MATERIALS:
            for tier in (1, 2, 3):
                x -= 1.4
                before = set(bpy.data.objects)
                armour(mkey, tier, bold)
                for o in set(bpy.data.objects) - before:
                    o.location.x += x
                cs.import_glb(BODY, (x, 0, 0))
        dist = 12.0
        cs.camera((0, dist * math.cos(math.radians(30)), dist * math.sin(math.radians(30)) + 0.9), (0, 0, 0.9), fov_deg=64)
        cs.render(OUT / f"lineup_{'bold' if bold else 'wrapped'}.png", 720, 240)
    # 3. Zone mix examples: show uncovered zones reading as bare
    mixes = [("mix_head_torso", [("plate", 2, "head"), ("plate", 2, "torso")]),
             ("mix_padded_layered", [("padded", 2, "all"), ("layered", 3, "torso")])]
    for name, parts in mixes:
        stage()
        cs.import_glb(BODY)
        for mkey, tier, zone in parts:
            before = set(bpy.data.objects)
            armour(mkey, tier, False)
            new = set(bpy.data.objects) - before
            if zone != "all":
                for o in new:
                    z = o.location.z
                    keep = (zone == "head" and z > 1.55) or (zone == "torso" and 0.9 < z <= 1.55 and abs(o.location.x) < 0.27)
                    if not keep:
                        bpy.data.objects.remove(o)
        cs.render(OUT / f"{name}.png", 300, 380)
    # 4. Stuck projectiles: three variants, close and command zoom, plus a shield close-up
    for variant in ("full", "stub", "snapped"):
        stage(cam_loc=(1.9, 3.0, 1.6), target=(0, 0, 1.0), fov=42)
        cs.import_glb(BODY)
        armour("padded", 2, False)
        stuck_set(variant)
        cs.render(OUT / f"stuck_{variant}_close.png", 300, 380)
        # 12 m / 30 degree command camera, narrowed lens = centre crop of the 58 degree view
        stage(cam_loc=(0, 12 * math.cos(math.radians(30)), 12 * math.sin(math.radians(30)) + 0.9), target=(0, 0, 0.9),
              fov=19)
        for i, x in enumerate((-1.2, 0.0, 1.2)):
            cs.import_glb(BODY, (x, 0, 0))
        before = set(bpy.data.objects)
        stuck_set(variant)
        for o in set(bpy.data.objects) - before:
            o.location.x += 0.0
        cs.render(OUT / f"stuck_{variant}_command.png", 360, 220)
        stage(cam_loc=(0.6, 1.25, 1.1), target=(0, 0, 1.0), fov=40)
        shield = cs.import_glb(SHIELD, (0, 0, 1.0))
        for o in shield:
            if o.parent is None:
                o.rotation_euler.z = 0.0
        projectile("arrow", Vector((0.08, 0.05, 1.12)), Vector((0.2, 1.0, 0.1)), variant)
        projectile("arrow", Vector((-0.1, 0.06, 0.9)), Vector((-0.3, 1.0, -0.15)), variant)
        projectile("javelin", Vector((0.0, 0.07, 1.0)), Vector((0.15, 1.0, 0.35)), variant)
        cs.render(OUT / f"stuck_{variant}_shield.png", 300, 300)


if __name__ == "__main__":
    main()
