"""A6 Combat gear blockout: bold zone armour and snapped projectiles bound to the shared 17-bone rig.

Run headless:
  blender -b --factory-startup --python tools/assets/blockouts/blender_a6_gear_blockout.py

Approved picks: bold silhouettes, higher tiers add coverage, snapped stuck projectiles.
Each armour set is joined into one mesh per bone and parented to that bone, then the live
lineage bodies play their own Attack, Walk and Hit clips to show fit in motion. Writes renders
to captures/galleries/a6_gear_blockout/raw/ and triangle counts to a stats file. Not an export.
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "concepts"))
import bpy  # noqa: E402
import concept_scene as cs  # noqa: E402
import blender_a6_gear as gear  # noqa: E402
from mathutils import Vector  # noqa: E402

ROOT = cs.REPO_ROOT / "captures" / "galleries" / "a6_gear_blockout"
OUT = ROOT / "raw"
LIN = cs.MODELS / "characters" / "lineages"
LINEAGES = [("crag_born", "crag_born_broad"), ("goliath", "goliath_broad"), ("swift_kin", "swift_kin_braided"),
            ("stalker", "stalker_broad"), ("fen_tidal", "fen_tidal_braided"), ("ash_walker", "ash_walker_cropped"),
            ("caveman", "caveman_broad")]
SEG = {  # bone -> (head, tail) in rest pose, identical for every lineage rig
    "Head": ((0, 0.02, 1.57), (0, 0.02, 1.80)),
    "Chest": ((0, 0, 1.27), (0, 0, 1.45)), "Spine": ((0, 0, 1.1), (0, 0, 1.27)), "Hips": ((0, 0, 0.85), (0, 0, 1.1)),
    "UpperArm.L": ((0.22, 0, 1.42), (0.37, 0, 1.2)), "LowerArm.L": ((0.37, 0, 1.2), (0.445, 0.021, 0.94)),
    "UpperArm.R": ((-0.22, 0, 1.42), (-0.37, 0, 1.2)), "LowerArm.R": ((-0.37, 0, 1.2), (-0.445, 0.021, 0.94)),
    "UpperLeg.L": ((0.131, 0, 0.94), (0.144, 0.016, 0.52)), "LowerLeg.L": ((0.144, 0.016, 0.52), (0.148, -0.015, 0.14)),
    "UpperLeg.R": ((-0.131, 0, 0.94), (-0.144, 0.016, 0.52)), "LowerLeg.R": ((-0.144, 0.016, 0.52), (-0.148, -0.015, 0.14)),
}
ZONE = {"Head": "head", "Chest": "torso", "Spine": "torso", "Hips": "torso", "UpperArm.L": "arms", "LowerArm.L": "arms",
        "UpperArm.R": "arms", "LowerArm.R": "arms", "UpperLeg.L": "legs", "LowerLeg.L": "legs", "UpperLeg.R": "legs",
        "LowerLeg.R": "legs"}


def seg_dist(p, a, b):
    a, b = Vector(a), Vector(b)
    ab = b - a
    t = max(0.0, min(1.0, (p - a).dot(ab) / ab.length_squared))
    return (p - (a + ab * t)).length


def centroid(o) -> Vector:
    mw = o.matrix_world
    vs = o.data.vertices
    return sum((mw @ v.co for v in vs), Vector()) / max(1, len(vs))


def bone_for(o) -> str:
    p = centroid(o)
    if p.z > 1.52:
        return "Head"
    if abs(p.x) < 0.27 and 0.82 < p.z <= 1.52:
        return "Chest" if p.z > 1.27 else ("Spine" if p.z > 1.1 else "Hips")
    return min((b for b in SEG if b not in ("Head", "Chest", "Spine", "Hips")), key=lambda b: seg_dist(p, *SEG[b]))


def join(objs, name):
    if len(objs) == 1:
        objs[0].name = name
        return objs[0]
    for o in bpy.context.view_layer.objects:
        o.select_set(False)
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    objs[0].name = name
    return objs[0]


def bind(objs, arm, prefix):
    """Group pieces by bone, join each group and parent it to that bone, keeping its world placement."""
    bpy.context.view_layer.update()
    groups: dict[str, list] = {}
    for o in objs:
        if o.type == "MESH":
            groups.setdefault(bone_for(o), []).append(o)
    out = {}
    for bone, group in groups.items():
        j = join(group, f"{prefix}_{bone}")
        mw = j.matrix_world.copy()
        j.parent = arm
        j.parent_type = "BONE"
        j.parent_bone = bone
        bpy.context.view_layer.update()
        j.matrix_world = mw
        out[bone] = j
    return out


def tris(o):
    return sum(len(p.vertices) - 2 for p in o.data.polygons)


ACTIONS: dict[str, list] = {}


def body(lineage, file, loc=(0, 0, 0), rot_z=0.0):
    before = set(bpy.data.actions)
    new = cs.import_glb(LIN / lineage / f"{file}.glb", loc, rot_z=rot_z)
    arm = [o for o in new if o.type == "ARMATURE"][0]
    ACTIONS[arm.name] = [a for a in bpy.data.actions if a not in before]
    return arm


def pose(arm, clip, frac):
    """Assign this body's own clip; every body in a render shares the scene frame."""
    act = next(a for a in ACTIONS[arm.name] if a.name.startswith(clip))
    if arm.animation_data is None:
        arm.animation_data_create()
    arm.animation_data.action = act
    if hasattr(act, "slots") and len(act.slots):
        arm.animation_data.action_slot = act.slots[0]
    f0, f1 = act.frame_range
    bpy.context.scene.frame_set(int(f0 + (f1 - f0) * frac))


def dress(arm, material, tier, place):
    """Build an armour set at the origin rest pose, bind it, then move the body to its slot."""
    before = set(bpy.data.objects)
    gear.armour(material, tier, bold=True)
    parts = [o for o in bpy.data.objects if o not in before]
    bound = bind(parts, arm, f"Armour_{material}_t{tier}")
    arm.location = Vector(place)
    return bound


def stuck(arm):
    before = set(bpy.data.objects)
    gear.stuck_set("snapped")
    parts = [o for o in bpy.data.objects if o not in before]
    return bind(parts, arm, "Stuck")


def studio(w_floor=60):
    cs.reset(haze_color="#7f8574")
    cs.plane((0, 0, 0), (w_floor, w_floor), cs.mat("Floor", "#7d7a64"))
    cs.sun(energy=3.6, rot=(math.radians(55), 0, math.radians(150)))


def lineup(material, tier, clip, frac, path, w=760, h=300, cam="front"):
    studio()
    n = len(LINEAGES)
    for i, (lin, f) in enumerate(LINEAGES):
        x = (i - (n - 1) / 2) * 1.25
        arm = body(lin, f)
        dress(arm, material, tier, (x, 0, 0))
        pose(arm, clip, frac)
    if cam == "front":
        cs.camera((0, 9.5, 2.4), (0, 0, 0.95), fov_deg=50)
    else:
        cs.camera((0, 12 * math.cos(math.radians(30)), 12 * math.sin(math.radians(30)) + 0.9), (0, 0, 0.9), fov_deg=58)
    cs.render(path, w, h)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    stats = {}
    # 1. triangle budget per zone, per material and tier (crag_born rest pose)
    for m in gear.MATERIALS:
        for t in (1, 2, 3):
            studio()
            arm = body("crag_born", "crag_born_broad")
            bound = dress(arm, m, t, (0, 0, 0))
            z = {"head": 0, "torso": 0, "arms": 0, "legs": 0}
            for bone, o in bound.items():
                z[ZONE[bone]] += tris(o)
            stats[f"{m}_t{t}"] = z
    (ROOT / "a6_gear_blockout_stats.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    print("STATS", stats)

    # 2. fit across all seven lineages, tier 3, mid-attack and mid-walk
    for m in gear.MATERIALS:
        lineup(m, 3, "Attack", 0.45, OUT / f"fit_{m}_t3_attack.png")
        lineup(m, 3, "Walk", 0.25, OUT / f"fit_{m}_t3_walk.png")
    # 3. tier progression in motion, command zoom: bare + three tiers per material
    for m in gear.MATERIALS:
        studio()
        for i in range(4):
            x = (1.5 - i) * 1.3
            arm = body("crag_born", "crag_born_broad")
            if i:
                dress(arm, m, i, (x, 0, 0))
            else:
                arm.location = Vector((x, 0, 0))
            pose(arm, "Walk", 0.25)
        cs.camera((0, 12 * math.cos(math.radians(30)), 12 * math.sin(math.radians(30)) + 0.9), (0, 0, 0.9), fov_deg=30)
        cs.render(OUT / f"tiers_{m}_command.png", 480, 260)
        cs.camera((2.2, 5.6, 1.8), (0, 0, 0.95), fov_deg=42)
        cs.render(OUT / f"tiers_{m}_close.png", 480, 300)
    # 4. snapped projectiles bound to the body through Hit and Walk
    for clip, frac in (("Hit", 0.4), ("Walk", 0.3), ("Attack", 0.5)):
        studio()
        arm = body("crag_born", "crag_born_broad")
        dress(arm, "padded", 2, (0, 0, 0))
        stuck(arm)
        pose(arm, clip, frac)
        cs.camera((1.9, 3.0, 1.6), (0, 0, 1.0), fov_deg=42)
        cs.render(OUT / f"snapped_{clip.lower()}_close.png", 300, 380)
    studio()
    for i, x in enumerate((-1.2, 0.0, 1.2)):
        arm = body("crag_born", "crag_born_broad")
        dress(arm, ("padded", "layered", "plate")[i], 2, (0, 0, 0))
        stuck(arm)
        arm.location = Vector((x, 0, 0))
        pose(arm, "Walk", 0.25)
    cs.camera((0, 12 * math.cos(math.radians(30)), 12 * math.sin(math.radians(30)) + 0.9), (0, 0, 0.9), fov_deg=19)
    cs.render(OUT / "snapped_command.png", 360, 220)
    print("A6 BLOCKOUT OK")


main()
