"""Generate the Waking Hollow dressing props (Job 14, Cavern Phase 5) under
assets/models/cave/waking_hollow/*.glb, with BVHTree vertex AO (COLOR_0), no textures and no colliders.

The opening cavern places them from scripts/systems/opening_cavern_dressing.gd. Every prop stays under the
1,300-triangle cap; check them with tools/assets/verify_settlement_triangles.py --prop.

Run via Blender 4.5 LTS:
  blender.exe --background --factory-startup --python tools/assets/generate_waking_hollow_dressing.py -- [--out-dir DIR] [slug ...]

Blender axes: Z up, and the prop's front faces -Y (Godot +Z after the Y-up export).
"""

from __future__ import annotations

import json
import math
import random
import struct
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import prehistoric_arch_v2 as arch

REPO_ROOT = HERE.parent.parent
OUT_DIR = REPO_ROOT / "assets" / "models" / "cave" / "waking_hollow"
CAP = 1300


# ---- Shared bone pieces ----------------------------------------------------------------------------

def _frame(axis):
    from mathutils import Vector

    ez = Vector(axis).normalized()
    up = Vector((0, 0, 1)) if abs(ez.z) < 0.9 else Vector((1, 0, 0))
    ex = ez.cross(up).normalized()
    ey = ez.cross(ex).normalized()
    return ez, ex, ey


def long_bone(cm: arch.CampMesh, p0, p1, r: float, mat: str = "bone", segs: int = 5) -> None:
    """A limb bone with knuckled ends: five rings, so 50 triangles at five sides."""
    from mathutils import Vector

    a, b = Vector(p0), Vector(p1)
    ez, ex, ey = _frame(b - a)
    rings = []
    for u, scale in ((0.0, 1.55), (0.1, 1.35), (0.5, 0.78), (0.9, 1.35), (1.0, 1.6)):
        c = a.lerp(b, u)
        ring = []
        for j in range(segs):
            ang = j * math.tau / segs + u * 0.6
            pt = c + (ex * math.cos(ang) + ey * math.sin(ang)) * r * scale
            ring.append((pt.x, pt.y, pt.z))
        rings.append(ring)
    cm.loft(rings, mat)


def rib(cm: arch.CampMesh, base, direction, curl, length: float, r: float, mat: str = "bone") -> None:
    """A curved rib or tusk: four sides, three bands, 32 triangles."""
    from mathutils import Vector

    v0 = Vector(base)
    d0 = Vector(direction).normalized()
    cv = Vector(curl).normalized()
    side = d0.cross(cv)
    side = side.normalized() if side.length > 1e-4 else Vector((1, 0, 0))
    rings = []
    for s in range(4):
        u = s / 3
        pos = v0 + d0 * (length * u) + cv * (length * 0.45 * u * u)
        tang = (d0 + cv * (0.9 * u)).normalized()
        n1 = tang.cross(side).normalized()
        n2 = tang.cross(n1).normalized()
        rad = r * (1.0 - 0.55 * u)
        rings.append([tuple(pos + (n1 * math.cos(j * math.tau / 4) + n2 * math.sin(j * math.tau / 4)) * rad) for j in range(4)])
    cm.loft(rings, mat)


def skull(cm: arch.CampMesh, center, size: float, yaw: float = 0.0, tilt: float = 0.0, seed: int = 0) -> None:
    """A human-sized skull: knapped cranium, brow, sockets and a jaw, about 130 triangles."""
    cx, cy, cz = center
    cm.knapped_stone((cx, cy, cz), (size * 0.5, size * 0.62, size * 0.48), "bone", rot_z=yaw, seed=seed, flat_top=False)
    fx, fy = -math.sin(yaw), -math.cos(yaw)
    rx, ry = math.cos(yaw), -math.sin(yaw)
    face = (cx + fx * size * 0.5, cy + fy * size * 0.5, cz - size * 0.05 + tilt)
    for side in (-1.0, 1.0):
        cm.slab((face[0] + rx * side * size * 0.17, face[1] + ry * side * size * 0.17, face[2] + size * 0.04),
                (size * 0.15, size * 0.08, size * 0.13), "hide_dark", rot=(0.0, 0.0, -yaw), seed=seed + 3)
    cm.slab((face[0] - fx * size * 0.05, face[1] - fy * size * 0.05, cz - size * 0.33),
            (size * 0.42, size * 0.3, size * 0.12), "bone", rot=(0.12, 0.0, -yaw), taper=0.25, seed=seed + 5)


def rumpled_sheet(cm: arch.CampMesh, width: float, depth: float, z: float, mat: str, cols: int = 6, rows: int = 4,
                  lift: float = 0.04, seed: int = 0, center=(0.0, 0.0), yaw: float = 0.0) -> None:
    """A draped hide or pelt lying on the ground, open edges, two triangles per cell."""
    rng = random.Random(seed)
    cosy, siny = math.cos(yaw), math.sin(yaw)
    rings = []
    for i in range(rows + 1):
        v = i / rows - 0.5
        ring = []
        for j in range(cols + 1):
            u = j / cols - 0.5
            x = u * width * (1.0 + rng.uniform(-0.05, 0.05))
            y = v * depth * (1.0 + rng.uniform(-0.06, 0.06))
            edge = min(abs(u) - 0.5, abs(v) - 0.5) * -2.0
            h = z + lift * (0.3 + edge) * (0.6 + rng.random() * 0.8)
            ring.append((center[0] + x * cosy - y * siny, center[1] + x * siny + y * cosy, h))
        rings.append(ring)
    cm.loft(rings, mat, cap_bot=False, cap_top=False, closed_ring=False)


def ring_coil(cm: arch.CampMesh, center, radius: float, thickness: float, mat: str = "lash", segs: int = 8, z_rise: float = 0.0) -> None:
    """A coil of cord lying flat: a torus of four-sided rings, 2 * 4 * segs triangles."""
    rings = []
    for i in range(segs + 1):
        ang = i * math.tau / segs
        cx = center[0] + math.cos(ang) * radius
        cy = center[1] + math.sin(ang) * radius
        cz = center[2] + z_rise * i / segs
        ring = []
        for j in range(4):
            b = j * math.tau / 4
            ring.append((cx + math.cos(ang) * math.cos(b) * thickness, cy + math.sin(ang) * math.cos(b) * thickness,
                         cz + math.sin(b) * thickness))
        rings.append(ring)
    cm.loft(rings, mat, cap_bot=False, cap_top=False)


# ---- Props -----------------------------------------------------------------------------------------

def prop_bone_pile(mats: dict) -> arch.CampMesh:
    """Den clutter: two skulls, gnawed limb bones and a scatter of ribs on a dark earth stain."""
    cm = arch.CampMesh(mats)
    rumpled_sheet(cm, 1.5, 1.1, 0.004, "earth", cols=5, rows=3, lift=0.012, seed=11)
    skull(cm, (-0.22, 0.05, 0.11), 0.22, yaw=0.5, seed=12)
    skull(cm, (0.36, -0.22, 0.09), 0.18, yaw=-1.1, tilt=-0.03, seed=13)
    rng = random.Random(14)
    for i in range(7):
        a = rng.uniform(0, math.tau)
        x, y = rng.uniform(-0.55, 0.55), rng.uniform(-0.35, 0.35)
        ln = rng.uniform(0.32, 0.55)
        z = 0.035 + (0.04 if i in (2, 5) else 0.0)
        long_bone(cm, (x, y, z), (x + math.cos(a) * ln, y + math.sin(a) * ln, z + rng.uniform(-0.01, 0.03)), 0.022)
    for i in range(5):
        a = rng.uniform(0, math.tau)
        x, y = rng.uniform(-0.5, 0.45), rng.uniform(-0.3, 0.35)
        rib(cm, (x, y, 0.02), (math.cos(a), math.sin(a), 0.25), (0, 0, -1), rng.uniform(0.3, 0.42), 0.016)
    cm.slab((0.05, 0.3, 0.025), (0.22, 0.12, 0.04), "bone", rot=(0.0, 0.0, 0.7), taper=0.3, seed=15)
    return cm


def prop_hunter_remains(mats: dict) -> arch.CampMesh:
    """The Fallen Hunter: a skeleton lying along +X on a rotted hide, a pouch and a spilled flint knife.
    The spear lies at -Y and the shield leans at +Y; the cavern places those as separate gear."""
    cm = arch.CampMesh(mats)
    rumpled_sheet(cm, 2.0, 1.0, 0.006, "hide_dark", cols=6, rows=3, lift=0.03, seed=21, center=(-0.05, 0.0))
    skull(cm, (-0.8, 0.02, 0.1), 0.21, yaw=math.pi / 2 - 0.35, seed=22)
    long_bone(cm, (-0.62, 0.0, 0.05), (0.12, 0.0, 0.04), 0.022)  # spine
    for i in range(4):
        x = -0.48 + 0.13 * i
        for side in (-1.0, 1.0):
            rib(cm, (x, side * 0.02, 0.06), (0.0, side, 0.55), (0, 0, -1), 0.2 - 0.015 * i, 0.012)
    cm.knapped_stone((0.24, 0.0, 0.06), (0.09, 0.15, 0.05), "bone", seed=23)  # pelvis
    for side in (-1.0, 1.0):
        long_bone(cm, (0.3, side * 0.09, 0.04), (0.72, side * 0.13, 0.035), 0.022)
        long_bone(cm, (0.74, side * 0.13, 0.035), (1.1, side * (0.15 + 0.06 * side), 0.03), 0.018)
        long_bone(cm, (-0.55, side * 0.16, 0.04), (-0.3, side * 0.34, 0.035), 0.016)
        long_bone(cm, (-0.28, side * 0.35, 0.035), (-0.05, side * 0.42, 0.03), 0.014)
    cm.knapped_stone((-0.2, -0.46, 0.06), (0.1, 0.08, 0.06), "hide", seed=24)  # pouch
    cm.lashing_collar((-0.2, -0.46, 0.11), (0, 0, 1), 0.035, 0.04, "lash", segs=5)
    cm.slab((0.05, 0.5, 0.012), (0.18, 0.05, 0.016), "stone_dark", rot=(0.0, 0.0, 0.4), taper=0.4, seed=25)
    return cm


def prop_hide_target(mats: dict) -> arch.CampMesh:
    """Room 3's throwing target: a stretched hide on a lashed two-post frame with an ochre ring.
    The painted face is -Y (Godot +Z). The cavern keeps its own box collider on the rock layer."""
    cm = arch.CampMesh(mats)
    for sx in (-0.78, 0.78):
        cm.knapped_stone((sx, 0.0, 0.07), (0.17, 0.15, 0.11), "stone_dark", seed=31 + int(sx * 10))
        cm.gnarled_pole((sx, 0.0, 0.0), (sx * 0.97, 0.0, 2.1), 0.055, 0.045, "frame", seed=33 + int(sx * 10))
        for z in (0.55, 1.98):
            cm.lashing_collar((sx * 0.98, 0.0, z), (0, 0, 1), 0.06, 0.07, "lash", segs=5)
    cm.gnarled_pole((-0.92, 0.0, 2.0), (0.92, 0.0, 2.0), 0.04, 0.036, "bark", seed=35)
    cm.gnarled_pole((-0.9, 0.0, 0.55), (0.9, 0.0, 0.55), 0.034, 0.03, "bark", seed=36)
    rows = []
    for i in range(5):
        v = i / 4
        z = 0.68 + v * 1.22
        row = []
        for j in range(5):
            u = j / 4 - 0.5
            bulge = 0.05 * math.sin(v * math.pi) * math.cos(u * math.pi)
            row.append((u * 1.34 * (1.0 - 0.06 * math.sin(v * math.pi)), bulge, z))
        rows.append(row)
    cm.loft(rows, "hide", cap_bot=False, cap_top=False, closed_ring=False)
    ring = []
    for k in range(3):
        rr = [0.25, 0.18, 0.07][k]
        ring.append([(math.cos(j * math.tau / 10) * rr, -0.058 + 0.002 * k, 1.32 + math.sin(j * math.tau / 10) * rr) for j in range(10)])
    cm.loft(ring[:2], "ochre", cap_bot=False, cap_top=False)
    cm.loft([ring[2], [(0.0, -0.06, 1.32)] * 10], "ochre", cap_bot=False, cap_top=False)
    for sx, z in ((-0.67, 0.68), (0.67, 0.68), (-0.67, 1.9), (0.67, 1.9)):
        cm.gnarled_pole((sx, 0.0, z), (sx * 1.14, 0.0, z + (-0.1 if z < 1 else 0.08)), 0.012, 0.01, "lash", segs=4, steps=1, bend=0.0)
    return cm


def prop_bone_fence(mats: dict) -> arch.CampMesh:
    """A 2 m section of the Captive Pen's bone fence along X: rib posts, two lashed rails and a skull."""
    cm = arch.CampMesh(mats)
    rng = random.Random(41)
    for i, x in enumerate((-0.95, -0.32, 0.32, 0.95)):
        h = 1.55 + rng.uniform(-0.12, 0.15)
        lean = rng.uniform(-0.05, 0.05)
        cm.knapped_stone((x, 0.0, 0.05), (0.13, 0.12, 0.08), "stone_dark", seed=42 + i)
        rib(cm, (x, 0.0, 0.0), (lean, 0.08 if i % 2 else -0.08, 1.0), (0, -1 if i % 2 else 1, 0), h, 0.06)
    for z, mat in ((0.55, "bark"), (1.18, "bark")):
        cm.gnarled_pole((-1.02, 0.0, z), (1.02, 0.0, z + rng.uniform(-0.05, 0.05)), 0.035, 0.03, mat, seed=int(z * 100))
        for x in (-0.95, -0.32, 0.32, 0.95):
            cm.lashing_collar((x, 0.0, z), (1, 0, 0), 0.045, 0.06, "lash", segs=4)
    # The skull rests on the top rail, never floating at a post tip.
    skull(cm, (-0.62, -0.02, 1.30), 0.2, yaw=0.0, seed=47)
    for x in (0.0, 0.62):
        long_bone(cm, (x - 0.25, -0.05, 0.3), (x + 0.25, -0.05, 1.32), 0.02)
    return cm


def prop_gate_tusks(mats: dict) -> arch.CampMesh:
    """The bone gate's frame: two mammoth tusks rising from stone cairns at x = +-4, curling in over the
    passage, with a cord of hanging charms between their tips. It stays after the gate opens."""
    cm = arch.CampMesh(mats)
    for sx in (-1.0, 1.0):
        for k in range(3):
            cm.knapped_stone((sx * (4.0 + 0.2 * (k - 1)), 0.18 * (k - 1), 0.12 + 0.05 * k), (0.32, 0.26, 0.2), "stone_dark" if k % 2 else "stone",
                             rot_z=k * 0.9, seed=51 + k + int(sx * 10))
        cm.curved_horn((sx * 4.0, 0.0, 0.1), (-sx * 0.22, 0.0, 1.0), (-sx, 0.0, 0.0), 3.2, 0.17, 0.05, "bone", tines=0, seed=55)
        cm.lashing_collar((sx * 3.95, 0.0, 0.75), (0, 0, 1), 0.2, 0.14, "lash", segs=6)
        skull(cm, (sx * 4.0, -0.12, 0.62), 0.21, yaw=0.0, seed=57 + int(sx * 10))
    tip_l, tip_r = (-1.95, 0.0, 3.25), (1.95, 0.0, 3.25)
    cm.gnarled_pole(tip_l, (0.0, 0.0, 3.0), 0.016, 0.014, "lash", segs=4, steps=3, bend=0.0)
    cm.gnarled_pole((0.0, 0.0, 3.0), tip_r, 0.016, 0.014, "lash", segs=4, steps=3, bend=0.0)
    for i, x in enumerate((-1.2, -0.45, 0.4, 1.15)):
        drop = 0.35 + 0.15 * (i % 2)
        z = 3.0 + abs(x) * 0.13
        cm.gnarled_pole((x, 0.0, z), (x, 0.0, z - drop), 0.008, 0.008, "lash", segs=3, steps=1, bend=0.0)
        long_bone(cm, (x - 0.07, 0.0, z - drop - 0.02), (x + 0.07, 0.0, z - drop - 0.18), 0.014)
    return cm


def prop_captive_stake(mats: dict) -> arch.CampMesh:
    """Brok's stake: a heavy wedged post wrapped with rawhide cord, a coil at its foot, a clay water bowl
    and a gnawed bone."""
    cm = arch.CampMesh(mats)
    cm.gnarled_pole((0.0, 0.0, -0.05), (0.04, 0.02, 1.85), 0.1, 0.075, "frame", segs=6, steps=3, bend=0.03, seed=61)
    for k in range(3):
        a = k * math.tau / 3 + 0.4
        cm.knapped_stone((math.cos(a) * 0.17, math.sin(a) * 0.17, 0.06), (0.13, 0.1, 0.09), "stone_dark" if k else "stone", rot_z=a, seed=62 + k)
    cm.lashing_collar((0.035, 0.015, 1.7), (0.02, 0.01, 1.0), 0.08, 0.06, "lash", segs=6)
    def bowl_rings(profile):
        return [[(-0.32 + math.cos(j * math.tau / 8) * r, 0.22 + math.sin(j * math.tau / 8) * r, z) for j in range(8)] for r, z in profile]

    cm.solid_shell(bowl_rings(((0.07, 0.0), (0.13, 0.06), (0.15, 0.09))), bowl_rings(((0.04, 0.025), (0.11, 0.06), (0.13, 0.085))), "clay")
    long_bone(cm, (-0.1, -0.35, 0.025), (0.18, -0.42, 0.03), 0.018)
    rumpled_sheet(cm, 0.9, 0.7, 0.004, "fray", cols=4, rows=3, lift=0.03, seed=67, center=(0.05, 0.0))
    return cm


def prop_captive_bindings(mats: dict) -> arch.CampMesh:
    """The rawhide cord that ties Brok to his stake: three wraps at waist height, a trailing cord and a coil
    at the stake's foot. It shares the stake's origin and is hidden once he is freed, leaving the post bare."""
    cm = arch.CampMesh(mats)
    for z in (0.92, 1.0, 1.08):
        cm.lashing_collar((0.02, 0.01, z), (0.02, 0.01, 1.0), 0.088, 0.05, "lash", segs=6)
    ring_coil(cm, (0.33, -0.1, 0.03), 0.13, 0.02, segs=8, z_rise=0.02)
    ring_coil(cm, (0.33, -0.1, 0.055), 0.1, 0.018, segs=7, z_rise=0.015)
    cm.gnarled_pole((0.08, 0.0, 0.98), (0.3, -0.06, 0.06), 0.014, 0.014, "lash", segs=4, steps=3, bend=0.05, seed=66)
    return cm


def prop_loot_bundle(mats: dict) -> arch.CampMesh:
    """Bone-Tooth's bundle: a rolled hide tied with cord over a heap of dried meat, with a bone token."""
    cm = arch.CampMesh(mats)
    rumpled_sheet(cm, 0.95, 0.7, 0.006, "hide", cols=4, rows=3, lift=0.02, seed=71)
    for i, (x, y) in enumerate(((-0.18, 0.05), (0.08, -0.08), (0.22, 0.1), (-0.02, 0.16))):
        cm.knapped_stone((x, y, 0.08), (0.17, 0.12, 0.08), "meat", rot_z=i * 0.8, seed=72 + i)
    rings = []
    for x, r in ((-0.48, 0.1), (-0.44, 0.13), (0.0, 0.135), (0.44, 0.13), (0.48, 0.1)):
        rings.append([(x, math.cos(j * math.tau / 8) * r, 0.3 + math.sin(j * math.tau / 8) * r) for j in range(8)])
    cm.loft(rings, "hide", cap_bot=True, cap_top=True)
    for x in (-0.28, 0.28):
        cm.lashing_collar((x, 0.0, 0.3), (1, 0, 0), 0.135, 0.05, "lash", segs=8)
    cm.slab((0.12, 0.04, 0.45), (0.3, 0.05, 0.05), "bone", rot=(0.0, 0.0, 0.7), taper=0.2, seed=76)
    cm.lashing_collar((0.12, 0.04, 0.44), (math.cos(0.7), math.sin(0.7), 0.0), 0.03, 0.04, "ochre", segs=4)
    return cm


def prop_sleeping_pelt(mats: dict) -> arch.CampMesh:
    """Bone-Tooth's bed: heaped pelts on a dry-grass mat with a stone pillow and a bone cup."""
    cm = arch.CampMesh(mats)
    rumpled_sheet(cm, 2.1, 1.3, 0.006, "fray", cols=5, rows=3, lift=0.04, seed=81)
    rumpled_sheet(cm, 1.8, 1.05, 0.05, "hide_dark", cols=6, rows=4, lift=0.11, seed=82, center=(0.05, 0.02), yaw=0.08)
    rumpled_sheet(cm, 1.1, 0.8, 0.12, "hide", cols=4, rows=3, lift=0.08, seed=83, center=(0.35, -0.1), yaw=-0.3)
    cm.knapped_stone((-0.78, 0.0, 0.1), (0.2, 0.32, 0.11), "stone", flat_top=True, seed=84)
    solid_cup = [[(0.95 + math.cos(j * math.tau / 7) * r, 0.55 + math.sin(j * math.tau / 7) * r, z) for j in range(7)] for r, z in ((0.05, 0.0), (0.07, 0.09))]
    cm.loft(solid_cup, "bone", cap_bot=True, cap_top=False)
    return cm


def prop_skull_totem(mats: dict) -> arch.CampMesh:
    """A warning post: a stake crowned with a skull and antler tines, ochre-banded and lashed."""
    cm = arch.CampMesh(mats)
    for k in range(3):
        a = k * math.tau / 3
        cm.knapped_stone((math.cos(a) * 0.16, math.sin(a) * 0.16, 0.07), (0.14, 0.12, 0.1), "stone_dark", rot_z=a, seed=91 + k)
    cm.gnarled_pole((0.0, 0.0, -0.05), (0.02, 0.0, 1.7), 0.07, 0.055, "frame", segs=5, steps=3, seed=94)
    cm.lashing_collar((0.015, 0.0, 1.1), (0, 0, 1), 0.065, 0.12, "ochre", segs=5)
    cm.lashing_collar((0.02, 0.0, 1.55), (0, 0, 1), 0.06, 0.08, "lash", segs=5)
    skull(cm, (0.02, -0.02, 1.82), 0.24, yaw=0.0, seed=95)
    for sx in (-1.0, 1.0):
        cm.curved_horn((sx * 0.08, 0.02, 1.62), (sx * 0.9, 0.0, 0.5), (0.0, 0.0, 1.0), 0.55, 0.03, 0.012, "bone", tines=1, seed=96)
    for sx in (-0.06, 0.06):
        long_bone(cm, (sx, -0.07, 1.42), (sx * 1.6, -0.09, 1.1), 0.012)
    return cm


def prop_flint_nodule(mats: dict) -> arch.CampMesh:
    """Room 1's flint nodule: a dark knapped core with a chalky cortex cap and two struck flakes."""
    cm = arch.CampMesh(mats)
    cm.knapped_stone((0.0, 0.0, 0.11), (0.18, 0.14, 0.13), "stone_dark", rot_z=0.6, seed=101)
    cm.knapped_stone((0.03, 0.02, 0.2), (0.13, 0.1, 0.05), "bone", rot_z=0.6, seed=102, flat_top=True)
    for i, (x, y, a) in enumerate(((0.24, -0.08, 0.4), (-0.2, 0.12, 2.1))):
        cm.slab((x, y, 0.01), (0.09, 0.05, 0.014), "stone_dark", rot=(0.0, 0.1, a), taper=0.5, seed=103 + i)
    return cm


def prop_deadwood(mats: dict) -> arch.CampMesh:
    """Room 1's deadwood: a fallen grey limb with a forked twig and a snapped stub."""
    cm = arch.CampMesh(mats)
    cm.gnarled_pole((-0.75, 0.0, 0.08), (0.75, 0.05, 0.07), 0.08, 0.05, "bark", segs=6, steps=4, bend=0.06, seed=111)
    cm.gnarled_pole((0.1, 0.02, 0.1), (0.45, 0.32, 0.12), 0.035, 0.018, "bark", segs=4, steps=2, seed=112)
    cm.gnarled_pole((0.3, 0.2, 0.11), (0.52, 0.26, 0.2), 0.018, 0.01, "bark", segs=4, steps=1, seed=113)
    cm.gnarled_pole((-0.45, -0.02, 0.1), (-0.6, -0.25, 0.09), 0.03, 0.02, "frame", segs=4, steps=2, seed=114)
    cm.gnarled_pole((-0.1, 0.25, 0.03), (0.35, 0.3, 0.035), 0.03, 0.025, "frame", segs=4, steps=2, seed=115)
    return cm


PROP_BUILDERS = [
    ("hollow_bone_pile", "HollowBonePile", prop_bone_pile),
    ("hollow_hunter_remains", "HollowHunterRemains", prop_hunter_remains),
    ("hollow_hide_target", "HollowHideTarget", prop_hide_target),
    ("hollow_bone_fence", "HollowBoneFence", prop_bone_fence),
    ("hollow_gate_tusks", "HollowGateTusks", prop_gate_tusks),
    ("hollow_captive_stake", "HollowCaptiveStake", prop_captive_stake),
    ("hollow_captive_bindings", "HollowCaptiveBindings", prop_captive_bindings),
    ("hollow_loot_bundle", "HollowLootBundle", prop_loot_bundle),
    ("hollow_sleeping_pelt", "HollowSleepingPelt", prop_sleeping_pelt),
    ("hollow_skull_totem", "HollowSkullTotem", prop_skull_totem),
    ("hollow_flint_nodule", "HollowFlintNodule", prop_flint_nodule),
    ("hollow_deadwood", "HollowDeadwood", prop_deadwood),
]


def verify_prop(path: Path) -> tuple[int, int]:
    raw = path.read_bytes()
    g = json.loads(raw[20 : 20 + struct.unpack("<I", raw[12:16])[0]])
    assert not g.get("textures"), f"{path.name} embeds textures"
    tris = 0
    has_color = False
    for mesh in g.get("meshes", []):
        for prim in mesh.get("primitives", []):
            attrs = prim.get("attributes", {})
            has_color = has_color or "COLOR_0" in attrs
            tris += g["accessors"][prim["indices"]]["count"] // 3 if "indices" in prim else g["accessors"][attrs["POSITION"]]["count"] // 3
    assert has_color, f"{path.name} lacks COLOR_0"
    assert tris <= CAP, f"{path.name} has {tris} triangles, over the {CAP} cap"
    return tris, len(raw)


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    out_dir = OUT_DIR
    if "--out-dir" in args:
        i = args.index("--out-dir")
        out_dir = Path(args[i + 1])
        del args[i : i + 2]
    only = set(args)
    unknown = only - {slug for slug, _, _ in PROP_BUILDERS}
    assert not unknown, f"Unknown prop slugs: {sorted(unknown)}"
    total = 0
    for slug, obj_name, fn in PROP_BUILDERS:
        if only and slug not in only:
            continue
        arch.reset_scene()
        mats = arch.build_palette()
        cm = fn(mats)
        obj = cm.build_object(obj_name, max_ao_dist=0.6, ground_ao_height=0.18, ray_count=18)
        out_path = out_dir / f"{slug}.glb"
        arch.export_glb([obj], out_path)
        tris, size = verify_prop(out_path)
        total += size
        print(f"WAKING HOLLOW PROP {slug} | tris={tris} | bytes={size}")
    print(f"WAKING HOLLOW DRESSING EXPORTED | {total} bytes to {out_dir}")


if __name__ == "__main__":
    main()
