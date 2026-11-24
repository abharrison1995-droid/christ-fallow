"""A1 regional style tests for the vertical-slice regions: temperate river valley and dense forest.

Run headless:
  blender -b --factory-startup --python tools/assets/concepts/blender_a1_regions.py [-- valley|forest]
Writes raw renders to captures/galleries/a1_region_style_tests/raw/. Concept scenes only.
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

OUT = cs.REPO_ROOT / "captures" / "galleries" / "a1_region_style_tests" / "raw"
TRIBESMAN = cs.MODELS / "characters" / "lineages" / "stalker" / "stalker_broad.glb"
HUT = cs.MODELS / "buildings" / "sleeping_hut_stages.glb"
PINE = cs.MODELS / "environment" / "windbent_pine.glb"
LIMESTONE = cs.MODELS / "environment" / "moss_limestone.glb"
REEDS = cs.MODELS / "environment" / "riverbank_reeds.glb"

VALLEY = {
    "A": {"name": "Spring meadow", "ground": ["#5f7a3a", "#6d8742", "#7a914a", "#86965a", "#6f8a48"],
          "bank": "#a89a72", "water": "#5f8a96", "leaf": ["#4f7a3a", "#5f8c44", "#6e9a4c"], "trunk": "#6a4e34",
          "rock": "#b9b4a2", "flower": "#e6d26a", "haze": "#b8c6c4", "haze_amt": 0.78, "sun": "#fff2dc", "mist": "#e8eee8"},
    "B": {"name": "Late-summer gold", "ground": ["#8a8a46", "#9a9450", "#a89a58", "#b0a060", "#8c8240"],
          "bank": "#b89a68", "water": "#56808a", "leaf": ["#6a7a36", "#7d8a3e", "#94923e"], "trunk": "#5e4630",
          "rock": "#c4b494", "flower": "#d9783a", "haze": "#d6c8a2", "haze_amt": 0.74, "sun": "#ffe2b0", "mist": "#f2e6c8"},
    "C": {"name": "Cool river morning", "ground": ["#4c6a48", "#56744e", "#5f7c56", "#6a8260", "#52705a"],
          "bank": "#8e8f84", "water": "#4c7884", "leaf": ["#3f6448", "#4a7050", "#587a5a"], "trunk": "#4e4234",
          "rock": "#9ea3a0", "flower": "#c8c4e4", "haze": "#a6b8bc", "haze_amt": 0.84, "sun": "#e8eef4", "mist": "#dfe8ea"},
}
FOREST = {
    "A": {"name": "Old-growth green", "ground": ["#3c4a26", "#44522a", "#4c5a30", "#3a4424", "#52582e"],
          "leaf": ["#2f5a2c", "#386634", "#2a4e2a"], "trunk": "#4a3a2a", "moss": "#5c7a34", "rock": "#6f7466",
          "fern": "#4f7a32", "fungus": "#d8c8a0", "haze": "#7a9070", "haze_amt": 0.88, "sun": "#f4f0c8", "mist": "#c4d4bc"},
    "B": {"name": "Amber understorey", "ground": ["#4e4026", "#5a4a2a", "#665230", "#4a3e24", "#6c5a34"],
          "leaf": ["#4a5a26", "#5e6428", "#7a6a2c"], "trunk": "#3e2e22", "moss": "#7a7a34", "rock": "#7a7062",
          "fern": "#8a7a34", "fungus": "#e0a050", "haze": "#a08a62", "haze_amt": 0.86, "sun": "#ffd890", "mist": "#e0cfa8"},
    "C": {"name": "Blue-shadow deep", "ground": ["#263428", "#2c3a2c", "#324032", "#223024", "#38463a"],
          "leaf": ["#1f3e30", "#264836", "#2c5240"], "trunk": "#2e2a26", "moss": "#3c6044", "rock": "#545e5a",
          "fern": "#2f5a40", "fungus": "#b8d8d0", "haze": "#4e6a66", "haze_amt": 0.92, "sun": "#d8ecf0", "mist": "#9cb8b4"},
}


def m(name, color, **kw):
    return cs.mat(name, color, **kw)


# ---------------------------------------------------------------- flora kit
def broadleaf(loc, h, pal, rng):
    x, y, z = loc
    cs.cyl((x, y, z + h * 0.3), 0.12 * h / 6, h * 0.6, m("Trunk", pal["trunk"]), verts=6)
    for i in range(3):
        cs.ico((x + rng.uniform(-0.6, 0.6), y + rng.uniform(-0.6, 0.6), z + h * (0.62 + i * 0.1)), h * 0.2,
               m(f"Leaf{i}", pal["leaf"][i % 3]), subdiv=1, jitter=0.15, seed=rng.randint(0, 999), scale=(1, 1, 0.8))


def pine(loc, h, pal, rng, dark=False):
    x, y, z = loc
    cs.cyl((x, y, z + h * 0.15), 0.08 * h / 6, h * 0.3, m("Trunk", pal["trunk"]), verts=5)
    tiers = 4
    for i in range(tiers):
        r = h * (0.22 - i * 0.04)
        cs.cone((x, y, z + h * (0.3 + i * 0.17)), r, h * 0.28, m(f"Leaf{i % 3}", pal["leaf"][(i + (1 if dark else 0)) % 3]), verts=7,
                rot=(0, 0, rng.uniform(0, 1)))


def birch(loc, h, pal, rng):
    x, y, z = loc
    cs.cyl((x, y, z + h * 0.4), 0.06 * h / 6, h * 0.8, m("Birch", "#e2ddd0"), verts=5)
    for i in range(3):
        cs.ico((x + rng.uniform(-0.4, 0.4), y + rng.uniform(-0.4, 0.4), z + h * (0.65 + i * 0.12)), h * 0.12,
               m(f"Leaf{i}", pal["leaf"][(i + 2) % 3]), subdiv=1, jitter=0.1, seed=rng.randint(0, 999))


def willow(loc, h, pal, rng):
    x, y, z = loc
    cs.cyl((x, y, z + h * 0.25), 0.16 * h / 6, h * 0.5, m("Trunk", pal["trunk"]), verts=6)
    cs.ico((x, y, z + h * 0.62), h * 0.3, m("Leaf0", pal["leaf"][0]), subdiv=1, scale=(1.2, 1.2, 0.55), jitter=0.1, seed=3)
    for i in range(12):
        a = i / 12 * math.tau
        r = h * 0.32
        cs.box((x + math.cos(a) * r, y + math.sin(a) * r, z + h * 0.4), (0.25, 0.25, h * 0.4), m("Leaf1", pal["leaf"][1]),
               rot=(0, 0, a))


def giant(loc, h, pal, rng):
    x, y, z = loc
    r = h * 0.06
    cs.cyl((x, y, z + h * 0.45), r, h * 0.9, m("Trunk", pal["trunk"]), verts=7, radius2=r * 0.7)
    for i in range(5):
        a = i / 5 * math.tau + rng.uniform(0, 0.5)
        cs.stick((x + math.cos(a) * r * 2.4, y + math.sin(a) * r * 2.4, z), (x + math.cos(a) * r * 0.4, y + math.sin(a) * r * 0.4, z + r * 2.2),
                 r * 0.35, m("Trunk", pal["trunk"]), verts=4)
    cs.cyl((x, y, z + h * 0.25), r * 1.03, h * 0.18, m("Moss", pal["moss"]), verts=7)
    for i in range(4):
        cs.ico((x + rng.uniform(-3, 3), y + rng.uniform(-3, 3), z + h * (0.82 + i * 0.06)), h * 0.18,
               m(f"Leaf{i % 3}", pal["leaf"][i % 3]), subdiv=1, scale=(1.3, 1.3, 0.5), jitter=0.3, seed=rng.randint(0, 999))


def vine_tree(loc, h, pal, rng):
    x, y, z = loc
    p = Vector((x, y, z))
    for i in range(4):
        q = p + Vector((rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), h / 4))
        cs.stick(p, q, 0.22 - i * 0.03, m("Trunk", pal["trunk"]), verts=5)
        p = q
    cs.ico(tuple(p), h * 0.25, m("Leaf2", pal["leaf"][2]), subdiv=1, scale=(1.3, 1.3, 0.6), jitter=0.2, seed=rng.randint(0, 99))
    for i in range(8):
        a = rng.uniform(0, math.tau)
        top = p + Vector((math.cos(a) * h * 0.2, math.sin(a) * h * 0.2, -0.3))
        cs.stick(top, top - Vector((0, 0, rng.uniform(1.5, h * 0.6))), 0.025, m("Moss", pal["moss"]), verts=3)


def grass(loc, pal, rng, col=None):
    x, y, z = loc
    c = col or pal["leaf"][rng.randint(0, 2)]
    for i in range(4):
        cs.cone((x + rng.uniform(-0.2, 0.2), y + rng.uniform(-0.2, 0.2), z + 0.2), 0.05, 0.45, m("Grass", c), verts=3,
                rot=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0))


def flowers(loc, pal, rng):
    x, y, z = loc
    for i in range(6):
        cs.ico((x + rng.uniform(-0.4, 0.4), y + rng.uniform(-0.4, 0.4), z + 0.25), 0.06, m("Flower", pal["flower"]), subdiv=0)
    grass(loc, pal, rng)


def fern(loc, pal, rng):
    x, y, z = loc
    for i in range(7):
        a = i / 7 * math.tau + rng.uniform(0, 0.4)
        o = cs.box((x + math.cos(a) * 0.35, y + math.sin(a) * 0.35, z + 0.3), (0.7, 0.16, 0.02), m("Fern", pal["fern"]),
                   rot=(0, math.radians(-30), a))


def fungi(loc, pal, rng):
    x, y, z = loc
    for i in range(3):
        px, py = x + rng.uniform(-0.25, 0.25), y + rng.uniform(-0.25, 0.25)
        hh = rng.uniform(0.12, 0.3)
        cs.cyl((px, py, z + hh / 2), 0.03, hh, m("Stem", "#d8d0bc"), verts=5)
        cs.cone((px, py, z + hh), 0.12, 0.08, m("Cap", pal["fungus"]), verts=6)


def rock(loc, s, col, rng, moss=None):
    o = cs.ico(loc, s, m("Rock", col), subdiv=1, scale=(1.2, 1.0, 0.7), jitter=s * 0.18, seed=rng.randint(0, 999))
    if moss:
        cs.ico((loc[0], loc[1], loc[2] + s * 0.4), s * 0.85, m("Moss", moss), subdiv=1, scale=(1.1, 0.9, 0.35),
               jitter=s * 0.1, seed=rng.randint(0, 99))
    return o


def log_fallen(loc, pal, rng):
    x, y, z = loc
    cs.cyl((x, y, z + 0.35), 0.35, 5.5, m("Trunk", pal["trunk"]), verts=7, rot=(0, math.radians(90), rng.uniform(0, 3)))


# ---------------------------------------------------------------- terrain
def valley_h(x, y):
    h = 0.6 * math.sin(x * 0.03) * math.cos(y * 0.025) + 0.3 * math.sin(x * 0.11 + 1) * math.sin(y * 0.09)
    h += 0.012 * max(0.0, abs(y) - 20) ** 1.25  # valley sides rise
    river = 2.2 * math.exp(-((y - 3 * math.sin(x * 0.04)) / 7.0) ** 2)
    return h - river


def forest_h(x, y):
    return 0.9 * math.sin(x * 0.05) * math.cos(y * 0.04) + 0.4 * math.sin(x * 0.17 + 2) * math.sin(y * 0.13)


def terrain(size, subdiv, hf, palette, override=None, seed=1):
    g = cs.plane((0, 0, 0), (size, size), None, subdiv=subdiv)
    for v in g.data.vertices:
        v.co.z = hf(v.co.x, v.co.y)
    cs.vertex_color_ground(g, palette, seed=seed, scale=0.12, override=override)
    return g


def far_hills(col, ring=(500, 1400), n=16, seed=5, height=(80, 260)):
    rng = random.Random(seed)
    mtl = m("FarHill", col)
    for i in range(n):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(*ring)
        h = rng.uniform(*height)
        cs.ico((math.cos(a) * r, math.sin(a) * r, -h * 0.25), h, mtl, subdiv=1, scale=(2.2, 1.6, 1.0), jitter=h * 0.12, seed=i)


def mist_layer(z, size, col, alpha=0.18, n=3, center=(0, 0)):
    for i in range(n):
        p = cs.plane((center[0], center[1], z + i * 0.6), (size, size), m(f"Mist{i}", col, alpha=alpha, haze=False))


def light_shafts(pal, rng, n=6):
    for i in range(n):
        x, y = rng.uniform(-14, 14), rng.uniform(-6, 22)
        o = cs.box((x, y, 9), (1.4, 0.15, 22), m("Shaft", pal["sun"], alpha=0.12, emission=pal["sun"], emission_strength=0.6,
                                                haze=False), rot=(math.radians(25), math.radians(-12), 0.3))


def thistledown(pal, rng, n=60):
    for i in range(n):
        cs.ico((rng.uniform(-12, 12), rng.uniform(-6, 30), rng.uniform(0.6, 4)), 0.04,
               m("Down", "#ffffff", emission="#ffffff", emission_strength=1.5, haze=False), subdiv=0)


# ---------------------------------------------------------------- scenes
def valley_scene(key, pal, view, atmosphere=True):
    cs.reset(haze_color=pal["haze"], haze_start=25, haze_end=1300, haze_amount=pal["haze_amt"])
    rng = random.Random(7)

    def bank(c, n, col):
        river_y = 3 * math.sin(c.x * 0.04)
        d = abs(c.y - river_y)
        return pal["bank"] if 6.5 < d < 9.5 or d <= 6.5 else None
    terrain(260, 120, valley_h, pal["ground"], override=bank)
    water = cs.plane((0, 0, -1.25), (260, 22), m("Water", pal["water"], rough=0.3))
    far_hills(pal["leaf"][0], seed=5)
    far_hills(pal["rock"], ring=(900, 1600), n=10, seed=9, height=(200, 420))
    for i in range(170):
        x, y = rng.uniform(-120, 120), rng.uniform(-120, 120)
        if abs(y - 3 * math.sin(x * 0.04)) < 10:
            continue
        kind = rng.random()
        z = valley_h(x, y)
        h = rng.uniform(5, 9)
        if abs(y) > 30 and kind < 0.5:
            pine((x, y, z), h, pal, rng)
        elif kind < 0.75:
            broadleaf((x, y, z), h, pal, rng)
        else:
            birch((x, y, z), h * 0.8, pal, rng)
    for i in range(16):
        x = rng.uniform(-60, 60)
        y = 3 * math.sin(x * 0.04) + rng.choice((-1, 1)) * rng.uniform(8.5, 11)
        willow((x, y, valley_h(x, y)), rng.uniform(5, 7), pal, rng)
    for i in range(140):
        x, y = rng.uniform(-40, 40), rng.uniform(-30, 45)
        if abs(y - 3 * math.sin(x * 0.04)) < 7:
            continue
        z = valley_h(x, y)
        (flowers if rng.random() < 0.25 else grass)((x, y, z), pal, rng)
    for i in range(30):
        x, y = rng.uniform(-50, 50), rng.uniform(-40, 50)
        rock((x, y, valley_h(x, y)), rng.uniform(0.3, 1.2), pal["rock"], rng)
    # river cobbles and reeds
    for i in range(40):
        x = rng.uniform(-40, 40)
        y = 3 * math.sin(x * 0.04) + rng.choice((-1, 1)) * rng.uniform(5.5, 7.5)
        rock((x, y, valley_h(x, y)), rng.uniform(0.15, 0.4), pal["rock"], rng)
    for i in range(10):
        x = rng.uniform(-20, 20)
        y = 3 * math.sin(x * 0.04) + rng.choice((-1, 1)) * 6.8
        cs.import_glb(REEDS, (x, y, valley_h(x, y)), rot_z=rng.uniform(0, 6))
    # player for scale and a hut
    cs.import_glb(TRIBESMAN, (2, -13, valley_h(2, -13)), rot_z=math.radians(160))
    cs.import_glb(HUT, (-6, -17, valley_h(-6, -17)), keep_only_prefix="Stage_Intact")
    if atmosphere:
        for i in range(4):
            cs.plane((0, 3, -0.9 + i * 0.45), (200, 14 - i * 2), m(f"RiverMist{i}", pal["mist"], alpha=0.16, haze=False))
        thistledown(pal, rng)
    sun_col = tuple(int(pal["sun"][i:i + 2], 16) / 255 for i in (1, 3, 5))
    cs.sun(energy=3.4, rot=(math.radians(62), 0, math.radians(200)), color=sun_col)
    if view == "eye":
        cs.camera((6, -20, valley_h(6, -20) + 1.65), (-30, 60, 4), fov_deg=62)
    else:
        cs.camera((22, -38, 22), (0, 0, 0), fov_deg=50)
    cs.render(OUT / f"valley_{key}_{view}{'' if atmosphere else '_noatmo'}.png", 480, 280)


def canopy_cutaway(focus, cam, radius):
    """Hide leaf crowns near the focus or the camera ray (proposed canopy fade)."""
    f = Vector((focus[0], focus[1]))
    c = Vector((cam[0], cam[1]))
    seg = c - f
    hidden = 0
    for ob in bpy.data.objects:
        if ob.type != "MESH" or not ob.material_slots or ob.location.z < 4:
            continue
        mname = ob.material_slots[0].material.name if ob.material_slots[0].material else ""
        leaf = "Leaf" in mname
        if not leaf and "Trunk" not in mname and "Moss" not in mname:
            continue
        p = Vector((ob.location.x, ob.location.y))
        t = max(0.0, min(1.0, (p - f).dot(seg) / seg.length_squared))
        d = (p - (f + seg * t)).length
        # crowns fade anywhere near the line of sight; trunks only on the camera half
        if (leaf and d < radius) or (not leaf and t > 0.35 and d < radius * 0.6):
            ob.hide_render = True
            hidden += 1
    print("CUTAWAY hidden", hidden)


def forest_scene(key, pal, view, atmosphere=True, cutaway=True):
    cs.reset(haze_color=pal["haze"], haze_start=6, haze_end=150, haze_amount=pal["haze_amt"])
    rng = random.Random(11)
    terrain(220, 100, forest_h, pal["ground"])
    far_hills(pal["leaf"][2], ring=(400, 900), n=18, seed=3, height=(60, 180))
    for i in range(260):
        x, y = rng.uniform(-90, 90), rng.uniform(-60, 110)
        if abs(x - 2 * math.sin(y * 0.1)) < 3.2 and y < 40:  # leave a game trail
            continue
        if abs(x) < 9 and -30 < y < -10:  # clearing for the command view
            continue
        z = forest_h(x, y)
        k = rng.random()
        if k < 0.35:
            giant((x, y, z), rng.uniform(22, 34), pal, rng)
        elif k < 0.75:
            pine((x, y, z), rng.uniform(12, 20), pal, rng, dark=True)
        else:
            vine_tree((x, y, z), rng.uniform(7, 11), pal, rng)
    for i in range(200):
        x, y = rng.uniform(-30, 30), rng.uniform(-35, 50)
        z = forest_h(x, y)
        r = rng.random()
        if r < 0.55:
            fern((x, y, z), pal, rng)
        elif r < 0.7:
            fungi((x, y, z), pal, rng)
        else:
            grass((x, y, z), pal, rng, col=pal["moss"])
    for i in range(25):
        x, y = rng.uniform(-30, 30), rng.uniform(-35, 50)
        rock((x, y, forest_h(x, y)), rng.uniform(0.5, 1.6), pal["rock"], rng, moss=pal["moss"])
    for i in range(6):
        x, y = rng.uniform(-25, 25), rng.uniform(-20, 40)
        log_fallen((x, y, forest_h(x, y)), pal, rng)
    cs.import_glb(TRIBESMAN, (1.5, -18, forest_h(1.5, -18)), rot_z=math.radians(170))
    if atmosphere:
        for i in range(4):
            cs.plane((0, 10, forest_h(0, 0) - 0.2 + i * 0.5), (160, 160), m(f"FMist{i}", pal["mist"], alpha=0.12, haze=False))
        light_shafts(pal, rng)
    sun_col = tuple(int(pal["sun"][i:i + 2], 16) / 255 for i in (1, 3, 5))
    cs.sun(energy=3.0, rot=(math.radians(30), 0, math.radians(190)), color=sun_col)
    if view == "eye":
        cs.camera((4.5, -25, forest_h(4.5, -25) + 1.65), (0, 30, 4), fov_deg=62)
    else:
        cs.camera((16, -46, 26), (0, -18, 0), fov_deg=50)
        if cutaway:
            canopy_cutaway((0, -18), (16, -46), 16)
    suffix = ("" if atmosphere else "_noatmo") + ("" if cutaway else "_canopy")
    cs.render(OUT / f"forest_{key}_{view}{suffix}.png", 480, 280)


def lineup(region):
    pal = VALLEY["A"] if region == "valley" else FOREST["A"]
    cs.reset(haze_color="#8a8f80")
    cs.plane((0, 0, 0), (120, 120), m("Floor", "#7d7a64"))
    rng = random.Random(3)
    x = 0.0
    cs.import_glb(TRIBESMAN, (x - 3, 0, 0), rot_z=math.radians(180))
    if region == "valley":
        cs.import_glb(PINE, (x, 0, 0))
        items = [lambda p: broadleaf(p, 8, pal, rng), lambda p: birch(p, 7, pal, rng), lambda p: willow(p, 6.5, pal, rng),
                 lambda p: pine(p, 9, pal, rng)]
        small = [lambda p: grass(p, pal, rng), lambda p: flowers(p, pal, rng),
                 lambda p: cs.import_glb(REEDS, p), lambda p: cs.import_glb(LIMESTONE, p),
                 lambda p: rock(p, 0.8, pal["rock"], rng), lambda p: rock(p, 0.3, pal["rock"], rng)]
    else:
        items = [lambda p: giant(p, 26, pal, rng), lambda p: pine(p, 16, pal, rng, dark=True), lambda p: vine_tree(p, 9, pal, rng),
                 lambda p: log_fallen(p, pal, rng)]
        small = [lambda p: fern(p, pal, rng), lambda p: fungi(p, pal, rng), lambda p: grass(p, pal, rng, col=pal["moss"]),
                 lambda p: rock(p, 1.2, pal["rock"], rng, moss=pal["moss"]), lambda p: rock(p, 0.5, pal["rock"], rng, moss=pal["moss"])]
    for i, f in enumerate(items):
        x -= 7.5 if region == "valley" else 9.5
        f((x, 0, 0))
    for i, f in enumerate(small):
        f((-2.0 - i * 2.2, -6.0, 0))
    cs.sun(energy=3.6, rot=(math.radians(55), 0, math.radians(200)))
    if region == "valley":
        cs.camera((-17, -36, 9), (-17, 0, 4), fov_deg=50)
    else:
        cs.camera((-22, -66, 16), (-22, 0, 11), fov_deg=55)
    cs.render(OUT / f"{region}_lineup.png", 560, 300)


def main():
    only = None
    if "--" in sys.argv:
        args = sys.argv[sys.argv.index("--") + 1:]
        only = set(args) if args else None
    if not only or "valley" in only:
        for key, pal in VALLEY.items():
            for view in ("eye", "command"):
                valley_scene(key, pal, view)
        valley_scene("A", VALLEY["A"], "eye", atmosphere=False)
        lineup("valley")
    if not only or "forest" in only:
        for key, pal in FOREST.items():
            for view in ("eye", "command"):
                forest_scene(key, pal, view)
        forest_scene("A", FOREST["A"], "eye", atmosphere=False)
        forest_scene("A", FOREST["A"], "command", cutaway=False)
        lineup("forest")


if __name__ == "__main__":
    main()
