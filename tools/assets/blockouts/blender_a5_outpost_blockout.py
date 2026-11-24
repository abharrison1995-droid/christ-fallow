"""A5 Outpost blockout: the approved stake ring and hide-tent trading post combined.

Run headless:
  blender -b --factory-startup --python tools/assets/blockouts/blender_a5_outpost_blockout.py

Writes renders to captures/galleries/a5_outpost_blockout/raw/ and a blockout GLB plus stats to
captures/galleries/a5_outpost_blockout/. The GLB follows the existing building node contract
(Stage_Intact, Stage_Damaged, Stage_Critical, Stage_Rubble, Collider-convcolonly) and adds proposed
Stock_Empty, Stock_Half and Stock_Full nodes. It is a blockout for review, not a final export.
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "concepts"))
import bpy  # noqa: E402
import concept_scene as cs  # noqa: E402
from mathutils import Vector  # noqa: E402

ROOT = cs.REPO_ROOT / "captures" / "galleries" / "a5_outpost_blockout"
OUT = ROOT / "raw"
FOOTPRINT_R = 3.2
GATE_ANGLE = -math.pi / 2  # opening faces -Y
HUT_PROPOSALS = (1.0, 1.2, 1.35)

TIMBER = "#7a5a3a"
TIMBER_DARK = "#4f3a26"
HIDE = "#b89a6e"
HIDE_DARK = "#8c7050"
BONE = "#e6dcc2"
STONE = "#8f8c82"
TRIM = "#c8483a"
GOODS = ["#9c6b3c", "#c8b27a", "#6f7a4a", "#8a8a80", "#b07848"]
SCORCH = "#2b2420"
STAGES = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
STOCKS = (("Stock_Empty", 0.0), ("Stock_Half", 0.5), ("Stock_Full", 1.0))


def tracked(fn, *args, **kw):
    """Run a builder and return the objects it created."""
    before = set(bpy.data.objects)
    fn(*args, **kw)
    return [o for o in bpy.data.objects if o not in before]


def empty(name, parent=None):
    e = bpy.data.objects.new(name, None)
    bpy.context.scene.collection.objects.link(e)
    e.parent = parent
    return e


def parent_all(objs, parent):
    for o in objs:
        if o.parent is None:
            o.parent = parent


# ---------------------------------------------------------------- structure
def outpost_parts(rng):
    """Build the combined outpost; each part carries a fragility used by the damage stages."""
    tim = cs.mat("Timber", TIMBER)
    tim_d = cs.mat("TimberDark", TIMBER_DARK)
    hide = cs.mat("Hide", HIDE)
    hide_d = cs.mat("HideDark", HIDE_DARK)
    bone = cs.mat("Bone", BONE)
    trim = cs.mat("FactionTrim", TRIM)
    parts = []

    def P(o, f, low=False, kind="misc"):
        o["fragility"] = f
        o["low"] = low
        o["kind"] = kind
        parts.append(o)
        return o

    # stake ring with a gate facing -Y
    n = 26
    for i in range(n):
        a = i / n * math.tau
        d = math.atan2(math.sin(a - GATE_ANGLE), math.cos(a - GATE_ANGLE))
        if abs(d) < 0.42:
            continue
        r = FOOTPRINT_R - 0.15
        x, y = math.cos(a) * r, math.sin(a) * r
        h = 1.25 + 0.25 * math.sin(i * 2.3)
        P(cs.cyl((x, y, h / 2), 0.09, h, tim, verts=5), 0.5 + 0.2 * ((i * 7) % 3) / 2, kind="stake")
        P(cs.cone((x, y, h + 0.12), 0.09, 0.24, tim, verts=5), 0.75, kind="tip")
    # lashed rails between stakes
    for k in range(2):
        z = 0.45 + k * 0.5
        for i in range(0, n, 2):
            a0, a1 = i / n * math.tau, (i + 2) / n * math.tau
            mid = (a0 + a1) / 2
            if abs(math.atan2(math.sin(mid - GATE_ANGLE), math.cos(mid - GATE_ANGLE))) < 0.55:
                continue
            r = FOOTPRINT_R - 0.22
            P(cs.stick((math.cos(a0) * r, math.sin(a0) * r, z), (math.cos(a1) * r, math.sin(a1) * r, z), 0.03, tim_d),
              0.7, kind="rail")
    # gate posts, lintel and faction pennant
    for s in (-1, 1):
        a = GATE_ANGLE + s * 0.47
        x, y = math.cos(a) * (FOOTPRINT_R - 0.1), math.sin(a) * (FOOTPRINT_R - 0.1)
        P(cs.cyl((x, y, 1.1), 0.13, 2.2, tim_d, verts=6), 0.35, kind="gatepost")
    ga, gb = GATE_ANGLE - 0.47, GATE_ANGLE + 0.47
    r = FOOTPRINT_R - 0.1
    P(cs.stick((math.cos(ga) * r, math.sin(ga) * r, 2.15), (math.cos(gb) * r, math.sin(gb) * r, 2.15), 0.07, tim), 0.6,
      kind="lintel")
    P(cs.box((0, -r - 0.02, 1.78), (0.55, 0.03, 0.62), trim), 0.85, kind="pennant")
    # hide tent with trim band, smoke poles and door flap (faces the hearth)
    tx, ty = -0.85, 0.75
    P(cs.cone((tx, ty, 1.45), 1.65, 2.9, hide, verts=8), 0.55, kind="tent")
    P(cs.cyl((tx, ty, 0.85), 1.34, 0.24, trim, verts=8, radius2=1.22), 0.6, kind="band")
    for i in range(5):
        a = i / 5 * math.tau
        P(cs.stick((tx + math.cos(a) * 0.22, ty + math.sin(a) * 0.22, 2.5),
                   (tx + math.cos(a) * 0.42, ty + math.sin(a) * 0.42, 3.4), 0.04, tim), 0.75, kind="pole")
    P(cs.box((tx + 0.15, ty - 1.2, 0.55), (0.7, 0.05, 1.0), hide_d, rot=(math.radians(-14), 0, 0.1)), 0.6, kind="flap")
    # antler standard
    ax, ay = 1.75, 1.35
    P(cs.cyl((ax, ay, 1.6), 0.08, 3.2, tim, verts=6), 0.45, kind="standard")
    for s in (-1, 1):
        base = Vector((ax, ay, 3.15))
        p1 = base + Vector((s * 0.35, 0, 0.3))
        P(cs.stick(base, p1, 0.035, bone), 0.8, kind="antler")
        P(cs.stick(p1, p1 + Vector((s * 0.25, 0, 0.35)), 0.03, bone), 0.85, kind="antler")
        P(cs.stick(p1, p1 + Vector((s * 0.05, 0.12, 0.3)), 0.025, bone), 0.85, kind="antler")
    # goods rack beside the gate
    for x in (0.55, 2.05):
        for y in (-1.75, -0.65):
            P(cs.cyl((x, y, 0.55), 0.05, 1.1, tim, verts=5), 0.5, kind="rack")
    for y in (-1.75, -0.65):
        P(cs.stick((0.55, y, 1.05), (2.05, y, 1.05), 0.035, tim), 0.65, kind="rack")
    P(cs.box((1.3, -1.2, 1.12), (1.65, 1.2, 0.05), hide_d), 0.7, kind="awning")
    # hearth stones
    stone = cs.mat("Stone", STONE)
    for i in range(7):
        a = i / 7 * math.tau
        P(cs.ico((-0.25 + math.cos(a) * 0.38, -0.85 + math.sin(a) * 0.38, 0.08), 0.12, stone, subdiv=1), 0.05, True,
          kind="hearth")
    return parts


def apply_damage(parts, stage, rng):
    scorch = cs.mat("Scorch", SCORCH)
    keep = []
    for o in parts:
        f, r, kind = o["fragility"], rng.random(), o["kind"]
        if stage == 1:
            if kind in ("tip", "rail") and r < 0.25:
                bpy.data.objects.remove(o)
                continue
            if kind == "pennant":
                o.scale.z = 0.55
                o.location.z -= 0.15
            if kind in ("stake", "pole") and r < 0.3:
                o.rotation_euler.x += rng.uniform(-0.3, 0.3)
                o.rotation_euler.y += rng.uniform(-0.3, 0.3)
            if kind in ("tent", "band"):
                o.rotation_euler.y += 0.06
            if r < 0.12:
                o.data.materials[0] = scorch
        elif stage == 2:
            if kind in ("tip", "rail", "antler", "pennant", "awning") or (kind == "stake" and r < 0.45) or (kind == "pole" and r < 0.6):
                bpy.data.objects.remove(o)
                continue
            if kind == "tent":
                o.scale = (1.08, 1.0, 0.62)
                o.location.z = 0.95
                o.rotation_euler.y += 0.12
            if kind == "band":
                o.location.z = 0.6
            if kind in ("stake", "standard", "gatepost", "rack", "lintel"):
                o.rotation_euler.x += rng.uniform(-0.35, 0.35)
                o.rotation_euler.y += rng.uniform(-0.35, 0.35)
            if r < 0.5:
                o.data.materials[0] = scorch
        elif stage == 3:
            if not (kind in ("hearth", "gatepost", "tent", "stake", "standard") and (kind != "stake" or r < 0.4)):
                bpy.data.objects.remove(o)
                continue
            if kind == "tent":
                o.scale = (1.25, 1.15, 0.12)
                o.location.z = 0.12
                o.data.materials[0] = scorch
            elif kind in ("stake", "gatepost", "standard"):
                o.scale.z = rng.uniform(0.18, 0.35)
                o.location.z = o.dimensions.z / 2
                o.data.materials[0] = scorch if r < 0.7 else o.data.materials[0]
        keep.append(o)
    if stage == 3:
        dust = cs.mat("Rubble", "#5d5447")
        tim = cs.mat("Timber", TIMBER)
        for i in range(28):
            a = rng.uniform(0, math.tau)
            r = rng.uniform(0.2, FOOTPRINT_R - 0.2)
            m = scorch if i % 3 == 0 else (tim if i % 3 == 1 else dust)
            cs.cyl((math.cos(a) * r, math.sin(a) * r, 0.07), 0.07, rng.uniform(0.5, 1.4), m, verts=5,
                   rot=(math.radians(90), 0, rng.uniform(0, 3)))
    return keep


def fx(stage, rng):
    """Smoke and ember meshes for the critical stage (proposed FX_ nodes)."""
    smoke = cs.mat("FX_Smoke", "#9a958c", alpha=0.42, haze=False)
    ember = cs.mat("FX_Ember", "#ff7a2a", emission="#ff7a2a", emission_strength=6.0, haze=False)
    if stage != 2:
        return
    for i in range(4):
        o = cs.ico((-0.6 + rng.uniform(-0.6, 0.6), 0.6 + rng.uniform(-0.5, 0.5), 1.8 + i * 0.6), 0.45 + i * 0.12, smoke,
                   subdiv=1, jitter=0.1, seed=i)
        o.name = f"FX_Smoke{i}"
    for i in range(10):
        o = cs.ico((rng.uniform(-2, 2), rng.uniform(-2, 2), rng.uniform(0.2, 2.4)), 0.05, ember, subdiv=0)
        o.name = f"FX_Ember{i}"


def goods(level, rng):
    """Goods under the rack awning: bundles, baskets and sacks."""
    n = int(round(level * 10))
    for i in range(n):
        x = 0.75 + (i % 4) * 0.4 + rng.uniform(-0.05, 0.05)
        y = -1.45 + ((i // 4) % 2) * 0.55
        z = 0.16 + (i // 8) * 0.3
        m = cs.mat(f"Goods{i % 5}", GOODS[i % 5])
        k = i % 3
        if k == 0:
            cs.cyl((x, y, z), 0.18, 0.3, m, verts=6)
        elif k == 1:
            cs.box((x, y, z), (0.36, 0.28, 0.24), m, rot=(0, 0, rng.uniform(-0.3, 0.3)))
        else:
            cs.ico((x, y, z), 0.18, m, subdiv=1, scale=(1.2, 1, 0.8))


def build_outpost(stock_visible="Stock_Half"):
    """Build every stage, stock set and the collider under one root. Returns (root, stage_nodes, stock_nodes)."""
    root = empty("Outpost")
    nodes = {}
    for si, name in enumerate(STAGES):
        node = empty(name, root)
        rng = random.Random(31 + si)
        objs = tracked(lambda: apply_damage(outpost_parts(random.Random(11)), si, rng))
        objs += tracked(fx, si, random.Random(5))
        parent_all([o for o in objs if o.name in bpy.data.objects], node)
        nodes[name] = node
    stocks = {}
    for name, lvl in STOCKS:
        node = empty(name, root)
        parent_all(tracked(goods, lvl, random.Random(3)), node)
        stocks[name] = node
    col = cs.cyl((0, 0, 1.0), FOOTPRINT_R - 0.05, 2.0, cs.mat("ColliderProxy", "#d86452", alpha=0.35, haze=False), verts=12)
    col.name = "Collider-convcolonly"
    col.parent = root
    return root, nodes, stocks


def show(nodes, stocks, stage, stock, collider=False):
    def vis(node, on):
        for o in [node] + list(node.children_recursive):
            o.hide_render = not on
            o.hide_viewport = not on
    for name, node in nodes.items():
        vis(node, name == stage)
    for name, node in stocks.items():
        vis(node, name == stock and stage != "Stage_Rubble")
    c = bpy.data.objects["Collider-convcolonly"]
    c.hide_render = not collider


def stats(nodes, stocks):
    def tris(node):
        t = 0
        for o in [node] + list(node.children_recursive):
            if o.type == "MESH":
                t += sum(len(p.vertices) - 2 for p in o.data.polygons)
        return t
    out = {name: tris(n) for name, n in nodes.items()}
    out.update({name: tris(n) for name, n in stocks.items()})
    out["Collider-convcolonly"] = sum(len(p.vertices) - 2 for p in bpy.data.objects["Collider-convcolonly"].data.polygons)
    return out


def export_glb(path: Path):
    for o in bpy.data.objects:
        o.hide_render = False
        o.hide_viewport = False
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=str(path), export_format="GLB", use_selection=False, export_apply=True)


# ---------------------------------------------------------------- scenes
def refs(hut_scale=None, hut_pos=(-7.4, 1.6, 0)):
    g = cs.plane((0, 0, -0.01), (80, 80), None, subdiv=60, noise=0.03, seed=3)
    cs.vertex_color_ground(g, ["#5b6b3a", "#66763f", "#717a45", "#7d7a4c", "#6a6440"], seed=4, scale=0.35)
    ring = cs.mat("FootprintRing", "#e1b777", emission="#e1b777", emission_strength=0.6, haze=False)
    bpy.ops.mesh.primitive_torus_add(major_radius=FOOTPRINT_R, minor_radius=0.03, major_segments=48, minor_segments=4,
                                     location=(0, 0, 0.02))
    t = bpy.context.active_object
    t.scale.z = 0.2
    t.data.materials.append(ring)
    cs.import_glb(cs.MODELS / "characters" / "lineages" / "crag_born" / "crag_born_broad.glb", (3.4, -4.4, 0),
                  rot_z=math.radians(-150))
    if hut_scale:
        cs.import_glb(cs.MODELS / "buildings" / "sleeping_hut_stages.glb", hut_pos, keep_only_prefix="Stage_Intact",
                      scale=hut_scale)
    cs.sun(energy=3.4)


def fresh():
    cs.reset(haze_color="#a9b0a2", haze_start=30, haze_end=160, haze_amount=0.45)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    # 1. export the clean blockout
    fresh()
    _root, nodes, stocks = build_outpost()
    glb = ROOT / "outpost_blockout.glb"
    export_glb(glb)
    info = {"glb": glb.name, "bytes": glb.stat().st_size, "triangles": stats(nodes, stocks),
            "footprint_radius_m": FOOTPRINT_R, "nodes": list(STAGES) + [s for s, _ in STOCKS] + ["Collider-convcolonly"]}
    (ROOT / "outpost_blockout_stats.json").write_text(json.dumps(info, indent=2), encoding="utf-8")
    print("EXPORTED", glb, info["bytes"])

    # 2. hero and eye level with the proposed larger hut
    fresh()
    _r, nodes, stocks = build_outpost()
    refs(hut_scale=1.2)
    show(nodes, stocks, "Stage_Intact", "Stock_Half")
    cs.camera((9.5, -13.0, 7.8), (-1.6, 0.0, 1.0), fov_deg=44)
    cs.render(OUT / "hero.png", 480, 300)
    cs.camera((1.2, -9.5, 1.65), (-0.6, 0.0, 1.4), fov_deg=58)
    cs.render(OUT / "eye.png", 480, 300)
    show(nodes, stocks, "Stage_Intact", "Stock_Half", collider=True)
    cs.camera((9.5, -13.0, 7.8), (-1.6, 0.0, 1.0), fov_deg=44)
    cs.render(OUT / "collider.png", 480, 300)

    # 3. stages and stock levels
    for si, stage in enumerate(STAGES):
        show(nodes, stocks, stage, "Stock_Half")
        cs.camera((7.5, -10.0, 6.8), (0.0, 0.0, 0.9), fov_deg=42)
        cs.render(OUT / f"stage{si}.png", 320, 240)
    for i, (stock, _lvl) in enumerate(STOCKS):
        show(nodes, stocks, "Stage_Intact", stock)
        cs.camera((-0.6, -6.4, 2.3), (1.3, -1.1, 0.45), fov_deg=38)
        cs.render(OUT / f"stock{i}.png", 320, 240)

    # 4. Sleeping Hut scale proposals beside the outpost
    for k in HUT_PROPOSALS:
        fresh()
        _r, nodes, stocks = build_outpost()
        refs(hut_scale=k)
        show(nodes, stocks, "Stage_Intact", "Stock_Half")
        cs.camera((-2.0, -15.5, 6.5), (-3.6, 0.5, 1.3), fov_deg=42)
        cs.render(OUT / f"hut_scale_{int(k * 100)}.png", 480, 300)
    print("A5 BLOCKOUT OK")


main()
