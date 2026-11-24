"""A5 Outpost concept renders: four design directions, four damage stages, three stock levels.

Run headless:
  blender -b --factory-startup --python tools/assets/concepts/blender_a5_outpost.py
Writes raw renders to captures/galleries/a5_outpost_concept/raw/. Concept geometry only, not an export.
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import bpy  # noqa: E402
import concept_scene as cs  # noqa: E402
from mathutils import Vector  # noqa: E402

OUT = cs.REPO_ROOT / "captures" / "galleries" / "a5_outpost_concept" / "raw"
FOOTPRINT_R = 3.2  # proposed outpost radius in metres (live huts use 2.4)

TIMBER = "#7a5a3a"
TIMBER_DARK = "#4f3a26"
BARK = "#5c4630"
HIDE = "#b89a6e"
HIDE_DARK = "#8c7050"
THATCH = "#c2a467"
STONE = "#8f8c82"
STONE_DARK = "#66645c"
ROPE = "#a88f62"
TRIM = "#c8483a"  # FactionTrim stand-in (live runtime tints this slot)
GOODS = ["#9c6b3c", "#c8b27a", "#6f7a4a", "#8a8a80", "#b07848"]
SCORCH = "#2b2420"


class Part:
    """A concept piece with a fragility (0 = holds to the end, 1 = first to fall)."""

    registry: list = []

    @classmethod
    def add(cls, obj, fragility=0.5, low=False):
        obj["fragility"] = fragility
        obj["low"] = low
        cls.registry.append(obj)
        return obj


def P(obj, f=0.5, low=False):
    return Part.add(obj, f, low)


def ground():
    g = cs.plane((0, 0, 0), (70, 70), None, subdiv=60, noise=0.03, seed=3)
    cs.vertex_color_ground(g, ["#5b6b3a", "#66763f", "#717a45", "#7d7a4c", "#6a6440"], seed=4, scale=0.35)
    ring = cs.mat("FootprintRing", "#e1b777", emission="#e1b777", emission_strength=0.6, haze=False)
    bpy.ops.mesh.primitive_torus_add(major_radius=FOOTPRINT_R, minor_radius=0.03, major_segments=48, minor_segments=4,
                                     location=(0, 0, 0.02))
    t = bpy.context.active_object
    t.scale.z = 0.2
    t.data.materials.append(ring)
    t.name = "FootprintRing"


def goods_pile(center, level, rng, spread=1.0):
    """Stock level 0..1 shown as bundles, baskets and sacks."""
    n = int(round(level * 9))
    for i in range(n):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0, 0.55 * spread)
        x = center[0] + math.cos(a) * r
        y = center[1] + math.sin(a) * r
        h = 0.16 + (i // 4) * 0.28
        kind = i % 3
        m = cs.mat(f"Goods{i % 5}", GOODS[i % 5])
        if kind == 0:
            P(cs.cyl((x, y, center[2] + h), 0.2, 0.32, m, verts=6), 0.6, True)
        elif kind == 1:
            P(cs.box((x, y, center[2] + h), (0.42, 0.3, 0.26), m, rot=(0, 0, a)), 0.6, True)
        else:
            P(cs.ico((x, y, center[2] + h), 0.2, m, subdiv=1, scale=(1.2, 1, 0.8)), 0.6, True)


def build_waystation(rng, stock):
    """Direction 1: stake-ring waystation with hide-covered store and lookout tripod."""
    tim = cs.mat("Timber", TIMBER)
    hide = cs.mat("Hide", HIDE)
    trim = cs.mat("FactionTrim", TRIM)
    # broken ring of sharpened stakes, open towards +Y (the road)
    for i in range(22):
        a = i / 22 * math.tau
        if abs(math.atan2(math.sin(a - math.pi / 2), math.cos(a - math.pi / 2))) < 0.55:
            continue
        x, y = math.cos(a) * (FOOTPRINT_R - 0.15), math.sin(a) * (FOOTPRINT_R - 0.15)
        h = rng.uniform(1.1, 1.5)
        P(cs.cyl((x, y, h / 2), 0.09, h, tim, verts=5), 0.55)
        P(cs.cone((x, y, h + 0.12), 0.09, 0.24, tim, verts=5), 0.7)
    # hide-covered store mound
    P(cs.ico((-0.9, -0.6, 0.35), 1.25, hide, subdiv=1, scale=(1.1, 0.9, 0.62), jitter=0.06, seed=2), 0.45)
    for i in range(5):
        a = i / 5 * math.pi
        P(cs.stick((-0.9 + math.cos(a) * 1.3, -0.6 - 1.05, 0.05), (-0.9 + math.cos(a) * 0.2, -0.6, 1.25), 0.05, tim), 0.6)
    # lookout tripod with hide flag
    top = Vector((1.5, -1.2, 3.1))
    for a in (0.3, 2.4, 4.4):
        P(cs.stick((1.5 + math.cos(a) * 0.8, -1.2 + math.sin(a) * 0.8, 0), top, 0.07, tim), 0.5)
    P(cs.stick(top, top + Vector((0, 0, 1.1)), 0.04, tim), 0.8)
    P(cs.box(top + Vector((0.32, 0, 0.75)), (0.6, 0.03, 0.4), trim), 0.85)
    # hearth
    for i in range(7):
        a = i / 7 * math.tau
        P(cs.ico((0.9 + math.cos(a) * 0.4, 1.0 + math.sin(a) * 0.4, 0.08), 0.13, cs.mat("Stone", STONE), subdiv=1), 0.1, True)
    goods_pile((0.6, -0.1, 0.0), stock, rng)


def build_cairn_depot(rng, stock):
    """Direction 2: stone cairn marker, log stack, two hide lean-tos and a drying rack."""
    stone = cs.mat("Stone", STONE)
    stone_d = cs.mat("StoneDark", STONE_DARK)
    tim = cs.mat("Timber", TIMBER)
    hide = cs.mat("Hide", HIDE)
    hide_d = cs.mat("HideDark", HIDE_DARK)
    trim = cs.mat("FactionTrim", TRIM)
    # tall cairn with trim band
    for i in range(6):
        r = 0.75 - i * 0.1
        P(cs.ico((-1.6, 1.4, 0.25 + i * 0.42), r, stone if i % 2 else stone_d, subdiv=1, scale=(1, 1, 0.55),
                 jitter=0.05, seed=i), 0.15 + i * 0.12)
    P(cs.cyl((-1.6, 1.4, 1.5), 0.48, 0.12, trim, verts=7), 0.6)
    # low dry-stone wall arc
    for i in range(14):
        a = math.pi * 0.9 + i / 13 * math.pi * 0.95
        x, y = math.cos(a) * (FOOTPRINT_R - 0.3), math.sin(a) * (FOOTPRINT_R - 0.3)
        P(cs.box((x, y, 0.22), (0.55, 0.38, 0.44), stone if i % 2 else stone_d, rot=(0, 0, a)), 0.2, True)
    # lean-tos
    for k, (cx, cy, rz) in enumerate(((1.0, 1.2, 0.3), (1.4, -1.2, -0.5))):
        frame_top = 1.6
        for s in (-1, 1):
            base = Vector((cx, cy, 0)) + Vector((math.cos(rz) * s * 0.9, math.sin(rz) * s * 0.9, 0))
            P(cs.stick(base, base + Vector((0, 0, frame_top)), 0.06, tim), 0.5)
        sheet = cs.box((cx - math.sin(rz) * 0.55, cy + math.cos(rz) * 0.55, 0.85), (1.9, 0.05, 1.7), hide if k else hide_d,
                       rot=(math.radians(-32), 0, rz))
        P(sheet, 0.65)
    # log stack
    for row in range(3):
        for i in range(4 - row):
            P(cs.cyl((-0.2 + i * 0.32 + row * 0.16, -1.8, 0.16 + row * 0.27), 0.15, 1.6, cs.mat("Bark", BARK), verts=6,
                     rot=(0, math.radians(90), 0.1)), 0.35, True)
    # drying rack
    for x in (-1.9, -0.7):
        P(cs.stick((x, -0.4, 0), (x, -0.4, 1.4), 0.05, tim), 0.5)
    P(cs.stick((-1.95, -0.4, 1.35), (-0.65, -0.4, 1.35), 0.04, tim), 0.6)
    for i in range(3):
        P(cs.box((-1.7 + i * 0.4, -0.4, 1.0), (0.3, 0.02, 0.6), hide), 0.8)
    goods_pile((0.2, 0.1, 0.0), stock, rng)


def build_stilt_store(rng, stock):
    """Direction 3: raised granary platform on stilts with a ladder and a porter rest beneath."""
    tim = cs.mat("Timber", TIMBER)
    tim_d = cs.mat("TimberDark", TIMBER_DARK)
    thatch = cs.mat("Thatch", THATCH)
    trim = cs.mat("FactionTrim", TRIM)
    hide = cs.mat("Hide", HIDE)
    for x in (-1.4, 1.4):
        for y in (-1.2, 1.2):
            P(cs.cyl((x, y, 1.1), 0.12, 2.2, tim_d, verts=6), 0.3)
    P(cs.box((0, 0, 2.25), (3.4, 2.9, 0.18), tim), 0.45)
    P(cs.box((0, 0, 2.95), (2.8, 2.3, 1.2), cs.mat("Wattle", "#8b6d47")), 0.55)
    roof = cs.cone((0, 0, 4.05), 2.4, 1.3, thatch, verts=4, rot=(0, 0, math.radians(45)))
    roof.scale = (1.15, 1.0, 1.0)
    P(roof, 0.65)
    P(cs.box((0, -1.47, 3.0), (2.85, 0.04, 0.16), trim), 0.75)
    # ladder
    P(cs.stick((1.9, -0.6, 0), (1.5, -0.6, 2.3), 0.05, tim), 0.6)
    P(cs.stick((1.9, -0.2, 0), (1.5, -0.2, 2.3), 0.05, tim), 0.6)
    for i in range(5):
        z = 0.35 + i * 0.4
        x = 1.9 - (z / 2.3) * 0.4
        P(cs.stick((x, -0.62, z), (x, -0.18, z), 0.03, tim), 0.7)
    # travois parked under the platform
    P(cs.stick((-1.9, 1.8, 0.05), (-0.2, 0.6, 0.9), 0.05, tim), 0.4, True)
    P(cs.stick((-1.6, 2.2, 0.05), (0.1, 1.0, 0.9), 0.05, tim), 0.4, True)
    P(cs.box((-1.0, 1.4, 0.45), (0.9, 0.6, 0.06), hide, rot=(0, math.radians(28), math.radians(-35))), 0.5, True)
    goods_pile((0.0, 0.0, 0.0), stock, rng, spread=1.3)


def build_hide_post(rng, stock):
    """Direction 4: large conical hide tent, antler marker pole and a fenced goods yard."""
    tim = cs.mat("Timber", TIMBER)
    hide = cs.mat("Hide", HIDE)
    hide_d = cs.mat("HideDark", HIDE_DARK)
    bone = cs.mat("Bone", "#e6dcc2")
    trim = cs.mat("FactionTrim", TRIM)
    tent = cs.cone((-0.9, 0.6, 1.5), 1.9, 3.0, hide, verts=7)
    P(tent, 0.55)
    P(cs.cyl((-0.9, 0.6, 0.9), 1.55, 0.25, trim, verts=7, radius2=1.42), 0.6)
    for i in range(5):
        a = i / 5 * math.tau
        P(cs.stick((-0.9 + math.cos(a) * 0.25, 0.6 + math.sin(a) * 0.25, 2.6),
                   (-0.9 + math.cos(a) * 0.45, 0.6 + math.sin(a) * 0.45, 3.5), 0.04, tim), 0.7)
    P(cs.box((-0.9, -1.25, 0.55), (0.75, 0.05, 1.05), hide_d, rot=(math.radians(-12), 0, 0)), 0.6)
    # marker pole with antlers
    P(cs.cyl((1.8, 1.6, 1.6), 0.08, 3.2, tim, verts=6), 0.45)
    for s in (-1, 1):
        base = Vector((1.8, 1.6, 3.15))
        p1 = base + Vector((s * 0.35, 0, 0.3))
        P(cs.stick(base, p1, 0.035, bone), 0.75)
        P(cs.stick(p1, p1 + Vector((s * 0.25, 0, 0.35)), 0.03, bone), 0.8)
        P(cs.stick(p1, p1 + Vector((s * 0.05, 0.12, 0.3)), 0.025, bone), 0.8)
    # fenced yard
    for i in range(9):
        x = 0.4 + (i % 3) * 0.8
        y = -2.4 + (i // 3) * 0.95
        if i in (4,):
            continue
        P(cs.cyl((x, y, 0.45), 0.05, 0.9, tim, verts=5), 0.5)
    for y in (-2.4, -0.5):
        P(cs.stick((0.4, y, 0.7), (2.0, y, 0.7), 0.03, tim), 0.6)
    for x in (0.4, 2.0):
        P(cs.stick((x, -2.4, 0.7), (x, -0.5, 0.7), 0.03, tim), 0.6)
    goods_pile((1.2, -1.45, 0.0), stock, rng, spread=1.2)


DIRECTIONS = [
    ("waystation", "Stake-ring waystation", build_waystation),
    ("cairn", "Cairn depot", build_cairn_depot),
    ("stilts", "Stilt store", build_stilt_store),
    ("hidepost", "Hide-tent trading post", build_hide_post),
]


def apply_stage(stage: int, rng: random.Random):
    """0 intact, 1 damaged (>33%), 2 critical (smoke, embers), 3 rubble."""
    scorch = cs.mat("Scorch", SCORCH)
    smoke = cs.mat("Smoke", "#9a958c", alpha=0.42, haze=False)
    ember = cs.mat("Ember", "#ff7a2a", emission="#ff7a2a", emission_strength=6.0, haze=False)
    if stage == 0:
        return
    for o in list(Part.registry):
        f = o["fragility"]
        r = rng.random()
        if stage == 1:
            if f > 0.6 and r < 0.35:
                o.rotation_euler.x += rng.uniform(-0.35, 0.35)
                o.rotation_euler.y += rng.uniform(-0.35, 0.35)
            if f > 0.75 and r < 0.2:
                bpy.data.objects.remove(o)
                continue
            if r < 0.15:
                o.data.materials[0] = scorch
        elif stage == 2:
            if f > 0.5 and r < 0.55:
                bpy.data.objects.remove(o)
                continue
            o.rotation_euler.x += rng.uniform(-0.45, 0.45) * f
            o.rotation_euler.y += rng.uniform(-0.45, 0.45) * f
            if r < 0.45:
                o.data.materials[0] = scorch
        else:
            if (not o["low"]) and r < 0.65:
                bpy.data.objects.remove(o)
                continue
            o.location.z = min(o.location.z, 0.25) * 0.6 + 0.05
            o.rotation_euler.x = rng.uniform(-1.4, 1.4)
            o.rotation_euler.y = rng.uniform(-1.4, 1.4)
            o.scale.z *= 0.6
            o.data.materials[0] = scorch if r < 0.6 else o.data.materials[0]
    if stage >= 2:
        for i in range(5 if stage == 2 else 2):
            p = (rng.uniform(-1.5, 1.5), rng.uniform(-1.5, 1.5), 1.6 + i * 0.6)
            cs.ico(p, 0.5 + i * 0.12, smoke, subdiv=1, jitter=0.1, seed=i)
        for i in range(10):
            cs.ico((rng.uniform(-2, 2), rng.uniform(-2, 2), rng.uniform(0.2, 2.6)), 0.05, ember, subdiv=0)
    if stage == 3:
        dust = cs.mat("Rubble", "#5d5447")
        for i in range(26):
            a = rng.uniform(0, math.tau)
            r = rng.uniform(0, FOOTPRINT_R - 0.3)
            cs.box((math.cos(a) * r, math.sin(a) * r, 0.08), (rng.uniform(0.2, 0.9), rng.uniform(0.1, 0.3), 0.12),
                   scorch if i % 3 == 0 else dust, rot=(0, 0, rng.uniform(0, 3)))


def scene_base(with_hut: bool):
    cs.reset(haze_color="#a9b0a2", haze_start=30, haze_end=160, haze_amount=0.45)
    ground()
    cs.import_glb(cs.MODELS / "characters" / "lineages" / "crag_born" / "crag_born_broad.glb", (3.6, -4.2, 0),
                  rot_z=math.radians(-150))
    if with_hut:
        cs.import_glb(cs.MODELS / "buildings" / "sleeping_hut_stages.glb", (-7.2, 1.5, 0), keep_only_prefix="Stage_Intact")
    cs.sun(energy=3.4)


def build(direction_fn, stage, stock, seed):
    Part.registry = []
    rng = random.Random(seed)
    direction_fn(rng, stock)
    apply_stage(stage, random.Random(seed * 7 + stage))


def main():
    only = None
    if "--" in sys.argv:
        args = sys.argv[sys.argv.index("--") + 1:]
        if args:
            only = set(args)
    for key, _title, fn in DIRECTIONS:
        if only and key not in only:
            continue
        # hero: intact, full stock, with hut and tribesman for scale
        scene_base(with_hut=True)
        build(fn, 0, 0.75, 11)
        cs.camera((9.5, -13.0, 7.8), (-1.2, 0.0, 1.0), fov_deg=42)
        cs.render(OUT / f"{key}_hero.png", 480, 300)
        # eye-level
        cs.camera((-4.5, -9.0, 1.65), (0.2, 0.0, 1.4), fov_deg=58)
        cs.render(OUT / f"{key}_eye.png", 480, 300)
        # damage stages with tribesman only
        for stage in range(4):
            scene_base(with_hut=False)
            build(fn, stage, 0.75, 11)
            cs.camera((8.0, -10.5, 7.0), (0.0, 0.0, 0.9), fov_deg=42)
            cs.render(OUT / f"{key}_stage{stage}.png", 320, 240)
        # stock levels
        for i, lvl in enumerate((0.0, 0.5, 1.0)):
            scene_base(with_hut=False)
            build(fn, 0, lvl, 11)
            cs.camera((6.5, -8.0, 6.5), (0.0, 0.0, 0.6), fov_deg=40)
            cs.render(OUT / f"{key}_stock{i}.png", 320, 240)


main()
