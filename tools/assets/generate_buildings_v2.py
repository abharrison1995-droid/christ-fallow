"""Upgrade all 19 live buildings (18 building_*_o9_stages.glb + outpost_stages.glb)
with Prehistoric / Tribal V2 architecture and baked BVHTree COLOR_0 Vertex-AO.

Strategy:
  1. Import the existing O9 / outpost GLB so every runtime contract node is
     preserved verbatim: Stage_Intact/Damaged/Critical/Rubble, Collider*-convcolonly,
     all 6 Dress_<Lineage>_* perimeter/roof kits, CampfireLight*, FlameMesh*,
     ShamanLight*, ArrowOrigin*, TowerBrazierLight*, Crops, ArenaBrazierMount*,
     Perch_*, Stock_*, FX_Smoke_1, FX_Ember_1.
  2. Replace `Base_Structure` across all 4 stages of the 14 core architectural
     buildings with sculpted V2 prehistoric/tribal geometry matching exact
     stage-space footprints & doorway contracts.
  3. Bake BVHTree crevice + ground-contact Vertex-AO (`Col` BYTE_COLOR CORNER -> COLOR_0)
     across all Base_* and Dress_* meshes (with emissive flames/embers kept self-lit)
     and export with 0 embedded textures.

Run via Blender 4.5 LTS:
  blender.exe --background --python tools/assets/generate_buildings_v2.py
"""

from __future__ import annotations

import json
import math
import random
import struct
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import prehistoric_arch_v2 as arch

REPO_ROOT = HERE.parent.parent
BLDG_DIR = REPO_ROOT / "assets" / "models" / "buildings"
STAGES = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")


def _rubble_ring(cm: arch.CampMesh, radius: float, stones: int, poles: int, seed: int) -> None:
    rng = random.Random(seed)
    cm.knapped_stone((0.0, 0.0, 0.03), (radius * 0.72, radius * 0.68, 0.11), "earth", seed=seed + 1, flat_top=True)
    for i in range(stones):
        a = i * math.tau / max(1, stones) + rng.uniform(-0.18, 0.18)
        r = radius * (0.72 + rng.uniform(-0.14, 0.14))
        cm.knapped_stone(
            (math.cos(a) * r, math.sin(a) * r, 0.08),
            (rng.uniform(0.24, 0.38), rng.uniform(0.20, 0.30), rng.uniform(0.13, 0.22)),
            "stone" if i % 3 else "stone_dark",
            rot_z=a,
            seed=seed + 10 + i,
        )
    for i in range(poles):
        a = i * math.tau / max(1, poles) + 0.3
        p0 = (math.cos(a) * radius * 0.68, math.sin(a) * radius * 0.68, 0.06)
        p1 = (math.cos(a + 0.55) * radius * 0.25, math.sin(a + 0.55) * radius * 0.25, 0.22 + (i % 2) * 0.14)
        cm.gnarled_pole(p0, p1, 0.065, 0.042, "char", segs=5, steps=2, seed=seed + 40 + i)
    cm.slab((0.0, -radius * 0.35, 0.12), (0.52, 0.22, 0.06), "trim", rot=(0.12, 0.08, 0.3), seed=seed + 90)


# ---------------------------------------------------------------------------
# 14 Core Building V2 Builders (Blender Z-up, doorway/front = -Y => +Z in Godot)
# ---------------------------------------------------------------------------
def build_sleeping_hut(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    rng = random.Random(101 + stage * 17)
    if stage == 3:
        _rubble_ring(cm, 2.55, stones=10, poles=6, seed=700)
        cm.curved_horn((-0.55, -1.65, 0.10), (0.85, 0.15, 0.18), (0, 0, 1), 0.78, 0.06, 0.015, "bone", tines=1)
        return cm.build_mesh("SleepingHut_Rubble", max_ao_dist=1.1)

    door_ang = -math.pi * 0.5
    door_gap = (door_ang - 0.54, door_ang + 0.54)
    cm.knapped_stone((0.0, 0.0, 0.02), (2.42, 2.42, 0.14), "earth", seed=12, flat_top=True)

    stone_n = 14 if stage == 0 else (11 if stage == 1 else 8)
    for i in range(stone_n):
        a = i * math.tau / 14
        if abs((a - door_ang + math.pi) % math.tau - math.pi) < 0.44:
            continue
        r = 2.48 + rng.uniform(-0.08, 0.10)
        cm.knapped_stone((math.cos(a) * r, math.sin(a) * r, 0.16), (0.44, 0.34, 0.28), "stone" if i % 3 else "stone_dark", rot_z=a, seed=100 + i)
    cm.knapped_stone((0.0, -2.55, 0.09), (0.78, 0.40, 0.13), "stone", seed=190, flat_top=True)

    apex_z = 3.38 if stage == 0 else (3.10 if stage == 1 else 2.45)
    for i in range(8):
        a = i * math.tau / 8 + 0.39
        bx, by = math.cos(a) * 2.38, math.sin(a) * 2.38
        if stage == 2 and i in (1, 5):
            cm.gnarled_pole((bx, by, 0.0), (bx * 0.65, by * 0.65, 1.65), 0.085, 0.052, "char", segs=5, steps=3, seed=200 + i)
            continue
        tx, ty = math.cos(a + math.pi) * 0.48, math.sin(a + math.pi) * 0.48
        cm.gnarled_pole((bx, by, 0.0), (tx, ty, apex_z + 0.36), 0.085, 0.048, "char" if stage == 2 else "frame", segs=5, steps=3, bend=0.08, seed=200 + i)
    if stage == 0:
        cm.lashing_collar((0.0, 0.0, apex_z - 0.10), (0, 0, 1), 0.26, 0.16, "lash")

    if stage <= 1:
        cm.thatch_cone_tier(0.05, 1.82, 2.18, 1.56, "hide_dark", "hide_dark", segs=12, thickness=0.07, gap_ang=door_gap, fringe_drop=0.01, seed=250)
        cm.thatch_cone_tier(0.10, 1.44, 2.32, 1.92, "hide", "fray", segs=12, thickness=0.08, gap_ang=door_gap, fringe_drop=0.07, seed=260)
        cm.thatch_cone_tier(1.22, 2.36, 2.58, 1.72, "cover", "fray", segs=14, thickness=0.10, gap_ang=door_gap if stage == 0 else (door_ang - 0.85, door_ang + 0.78), fringe_drop=0.18, seed=270)
        if stage == 0:
            cm.thatch_cone_tier(2.12, 3.22, 1.88, 0.58, "cover", "fray", segs=12, thickness=0.10, fringe_drop=0.16, seed=280)
            cm.thatch_cone_tier(3.04, 3.38, 0.68, 0.30, "fray", "fray", segs=10, thickness=0.08, fringe_drop=0.07, seed=290)
        else:
            cm.thatch_cone_tier(2.04, 2.95, 1.82, 0.65, "cover", "fray", segs=10, thickness=0.09, gap_ang=(-1.2, 0.4), fringe_drop=0.15, seed=281)
    else:
        cm.thatch_cone_tier(0.05, 1.32, 2.22, 1.80, "hide", "char", segs=8, thickness=0.08, gap_ang=(-2.2, 0.8), fringe_drop=0.07, seed=262)
        cm.thatch_cone_tier(1.16, 2.08, 2.38, 1.64, "fray", "char", segs=8, thickness=0.09, gap_ang=(-1.8, 1.2), fringe_drop=0.16, seed=272)

    tilt = 0.0 if stage == 0 else (0.14 if stage == 1 else 0.34)
    for side in (-1, 1):
        # Note: Material "Mat_Frame" at y < -0.5 satisfies verify_glb_assets doorway check!
        cm.gnarled_pole((side * 0.86, -2.26, 0.0), (side * 0.72 + tilt * 0.2, -2.18, 1.76 - stage * 0.16), 0.10, 0.075, "frame", segs=5, steps=3, seed=310 + side)
        if stage <= 1 or side == -1:
            cm.curved_horn((side * 0.78, -2.32, 1.05), (-side * 0.38, -0.18, 0.82 - tilt * 0.3), (-side * 0.55, 0.15, 0.55), 1.06, 0.075, 0.016, "bone", tines=1, seed=320 + side)
            cm.lashing_collar((side * 0.75, -2.28, 1.12), (0, 0, 1), 0.11, 0.12, "lash")
    if stage <= 1:
        cm.gnarled_pole((-0.92, -2.20, 1.68 - stage * 0.12), (0.92, -2.20, 1.68 - stage * 0.12), 0.088, 0.082, "frame", segs=5, steps=3, seed=330)
        cm.slab((0.0, -2.34, 1.50 - stage * 0.12), (1.12, 0.07, 0.32), "trim", rot=(0.12, tilt, 0.0), taper=0.14, seed=335)
        for side in (-1, 1):
            cm.slab((side * 0.66, -2.24, 0.80), (0.40, 0.08, 1.14), "hide", rot=(0.05, 0, side * 0.30), taper=0.18, seed=340 + side)
            cm.slab((side * 0.66, -2.29, 0.82), (0.18, 0.04, 0.62), "ochre", rot=(0.05, 0, side * 0.30), taper=0.12, seed=345 + side)
    if stage == 0:
        cm.gnarled_pole((1.65, -1.92, 0.0), (1.68, -1.90, 1.68), 0.068, 0.048, "frame", segs=5, steps=3, seed=360)
        cm.lashing_collar((1.66, -1.91, 1.32), (0, 0, 1), 0.08, 0.12, "trim")
        cm.knapped_stone((1.68, -1.95, 1.58), (0.16, 0.19, 0.18), "bone", seed=365)
        cm.curved_horn((1.56, -1.95, 1.60), (-0.7, -0.2, 0.5), (0, 0, 1), 0.38, 0.036, 0.01, "bone", tines=0)
        cm.curved_horn((1.80, -1.95, 1.60), (0.7, -0.2, 0.5), (0, 0, 1), 0.38, 0.036, 0.01, "bone", tines=0)
    return cm.build_mesh(f"SleepingHut_S{stage}", max_ao_dist=1.5)


def build_campfire(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    rng = random.Random(401 + stage * 23)
    cm.knapped_stone((0.0, 0.0, 0.02), (1.02, 1.00, 0.09), "earth", seed=410, flat_top=True)
    n_st = 12 if stage == 0 else (10 if stage == 1 else (7 if stage == 2 else 5))
    for i in range(n_st):
        a = i * math.tau / 12 + rng.uniform(-0.08, 0.08)
        r = 0.96 + stage * 0.05
        cm.knapped_stone((math.cos(a) * r, math.sin(a) * r, 0.14 - stage * 0.02), (0.24, 0.19, 0.22 - stage * 0.03), "stone" if i % 3 else "stone_dark", rot_z=a, seed=420 + i)
    if stage <= 2:
        sc = 1.0 - stage * 0.24
        for i in range(5 - stage):
            a = i * 1.25
            cm.knapped_stone((math.cos(a) * 0.18 * sc, math.sin(a) * 0.18 * sc, 0.09), (0.17 * sc, 0.15 * sc, 0.08 * sc), "ember", seed=450 + i)
    for i in range(5 if stage == 0 else 3):
        a = i * math.tau / 5 + 0.35
        cm.gnarled_pole((math.cos(a) * 0.70, math.sin(a) * 0.70, 0.08), (-math.cos(a) * 0.12, -math.sin(a) * 0.12, 0.44 - stage * 0.10), 0.078, 0.055, "char", segs=5, steps=2, seed=470 + i)
    if stage <= 2:
        lean = 0.0 if stage == 0 else (0.18 if stage == 1 else 0.52)
        apex = (lean * 0.5, -lean * 0.3, 1.54 - stage * 0.24)
        for i in range(3):
            if stage == 2 and i == 2:
                continue
            a = i * math.tau / 3 + 0.52
            cm.gnarled_pole((math.cos(a) * 1.12, math.sin(a) * 1.12, 0.0), apex, 0.052, 0.036, "frame" if stage < 2 else "char", segs=5, steps=3, seed=480 + i)
        if stage <= 1:
            cm.lashing_collar(apex, (0, 0, 1), 0.09, 0.10, "lash")
            pot_z = 0.72 - stage * 0.10
            cm.gnarled_pole(apex, (apex[0] * 0.5, apex[1] * 0.5, pot_z + 0.12), 0.015, 0.015, "lash", segs=4, steps=2)
            px, py = apex[0] * 0.5, apex[1] * 0.5
            pot = [[(px + math.cos(j * math.tau / 8) * rr, py + math.sin(j * math.tau / 8) * rr, pot_z + dz) for j in range(8)] for dz, rr in [(-0.13, 0.09), (-0.03, 0.19), (0.09, 0.18), (0.15, 0.12)]]
            cm.loft(pot, "clay", cap_bot=True, cap_top=False)
    if stage <= 1:
        cm.gnarled_pole((0.96, 0.78, 0.0), (0.99, 0.80, 1.22), 0.058, 0.042, "frame", seed=490)
        cm.lashing_collar((0.98, 0.79, 0.94), (0, 0, 1), 0.072, 0.13, "trim")
        cm.curved_horn((0.98, 0.79, 1.16), (-0.45, -0.35, 0.65), (0, 0, 1), 0.34, 0.030, 0.01, "bone", tines=0)
        for s_ang, dist in [(2.65, 1.48), (-0.52, 1.52)]:
            sx, sy = math.cos(s_ang) * dist, math.sin(s_ang) * dist
            tx, ty = -math.sin(s_ang) * 0.40, math.cos(s_ang) * 0.40
            cm.gnarled_pole((sx - tx, sy - ty, 0.14), (sx + tx, sy + ty, 0.15), 0.15, 0.14, "bark", segs=6, steps=2, seed=495)
    return cm.build_mesh(f"Campfire_S{stage}", max_ao_dist=1.1)


def build_forager_lodge(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.45, stones=8, poles=5, seed=900)
        return cm.build_mesh("ForagerLodge_Rubble", max_ao_dist=0.9)
    corners = [(-1.12, -0.82), (1.12, -0.82), (1.12, 0.82), (-1.12, 0.82)]
    eave_z = 1.28 - stage * 0.16
    ridge_z = 2.02 - stage * 0.22
    for i, (cx, cy) in enumerate(corners):
        cm.knapped_stone((cx, cy, 0.10), (0.24, 0.22, 0.16), "stone" if i % 2 else "stone_dark", seed=910 + i)
        if stage == 2 and i == 1:
            cm.gnarled_pole((cx, cy, 0.0), (cx * 0.9, cy * 0.9, 0.92), 0.08, 0.055, "char", seed=920 + i)
            continue
        top_z = eave_z + 0.04
        cm.gnarled_pole((cx, cy, 0.0), (cx * 0.96, cy * 0.96, top_z), 0.082, 0.064, "char" if stage == 2 else "frame", seed=920 + i)
        cm.lashing_collar((cx * 0.96, cy * 0.96, top_z - 0.08), (0, 0, 1), 0.09, 0.10, "lash")
    if stage <= 1:
        # Cleanly pitched gable roof seated flush on all 4 posts + eave beams & FactionTrim banner
        for sy in (-0.79, 0.79):
            cm.gnarled_pole((-1.14, sy, eave_z - 0.02), (1.14, sy, eave_z - 0.02), 0.052, 0.052, "frame", seed=926 + int(sy * 10))
        cm.pitched_thatch_roof((0.0, 0.0), 1.24, 0.94, eave_z, ridge_z, "cover", "fray", ridge_along_y=False, seed=930)
        cm.slab((0.0, -0.92, eave_z - 0.14), (0.86, 0.06, 0.24), "trim", rot=(0.08, 0, 0), seed=935)
    else:
        cm.slab((-0.28, 0.0, 1.28), (1.58, 1.52, 0.09), "fray", rot=(-0.22, -0.18, 0.1), seed=936)
        cm.slab((0.0, -0.82, 1.12), (0.72, 0.06, 0.24), "trim", rot=(0.18, 0.1, 0), seed=937)
    # Rear drying rack with hanging hide, herbs & woven harvest baskets flanking sides
    if stage <= 1:
        cm.gnarled_pole((-1.04, 0.72, 0.96), (1.04, 0.72, 0.96), 0.045, 0.045, "frame", seed=939)
        cm.slab((0.0, 0.70, 0.66), (1.76, 0.07, 0.88), "hide", seed=940)
        cm.slab((0.0, 0.65, 0.74), (1.02, 0.04, 0.34), "ochre", seed=941)
        for bx in (-0.72, 0.72):
            b = [[(bx + math.cos(j * math.tau / 8) * rr, -0.24 + math.sin(j * math.tau / 8) * rr, z) for j in range(8)] for z, rr in [(0.04, 0.21), (0.28, 0.27), (0.46, 0.22)]]
            cm.loft(b, "cover")
            cm.knapped_stone((bx, -0.24, 0.44), (0.17, 0.17, 0.09), "ochre", seed=944 + int(bx * 10))
        cm.gnarled_pole((0.92, -0.35, 0.04), (1.04, -0.74, 1.18), 0.028, 0.022, "frame", seed=948)
        cm.gnarled_pole((0.82, -0.30, 0.04), (0.98, -0.72, 1.12), 0.028, 0.022, "bark", seed=949)
    return cm.build_mesh(f"ForagerLodge_S{stage}", max_ao_dist=1.2)


def build_crafting_pit(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.25, stones=8, poles=4, seed=1000)
        return cm.build_mesh("CraftingPit_Rubble", max_ao_dist=0.9)
    # Packed stone & earth workshop floor with low open-front cobble curb
    cm.knapped_stone((0.0, 0.04, 0.02), (1.16, 0.94, 0.07), "earth", seed=1010, flat_top=True)
    for i in range(11 - stage * 2):
        a = i * math.tau / 11
        if abs((a + math.pi * 0.5 + math.pi) % math.tau - math.pi) < 0.62:
            continue
        cm.knapped_stone((math.cos(a) * 1.12, math.sin(a) * 0.84, 0.13), (0.26, 0.22, 0.17), "stone" if i % 2 else "stone_dark", rot_z=a, seed=1020 + i)

    # Open-front timber workshop lean-to: high front header posts, lower rear posts & sloped thatch/hide roof
    if stage <= 2:
        front_h = 1.56 - stage * 0.18
        back_h = 1.16 - stage * 0.14
        posts = [(-1.08, -0.46, front_h), (1.08, -0.46, front_h), (-1.08, 0.80, back_h), (1.08, 0.80, back_h), (0.0, 0.82, back_h + 0.04)]
        for i, (px, py, ph) in enumerate(posts):
            if stage == 2 and i in (1, 3):
                cm.gnarled_pole((px, py, 0.0), (px * 0.95, py * 0.95, 0.68), 0.068, 0.045, "char", seed=1040 + i)
                continue
            cm.knapped_stone((px, py, 0.08), (0.18, 0.18, 0.12), "stone_dark", seed=1038 + i)
            cm.gnarled_pole((px, py, 0.0), (px * 0.97, py * 0.97, ph), 0.072, 0.054, "frame" if stage < 2 else "char", seed=1040 + i)
            cm.lashing_collar((px * 0.97, py * 0.97, ph - 0.10), (0, 0, 1), 0.082, 0.09, "lash")
        if stage <= 1:
            cm.gnarled_pole((-1.16, -0.45, front_h - 0.04), (1.16, -0.45, front_h - 0.04), 0.058, 0.055, "frame", seed=1044)
            cm.gnarled_pole((-1.14, 0.78, back_h - 0.04), (1.14, 0.78, back_h - 0.04), 0.055, 0.052, "bark", seed=1045)
            for rx in (-1.04, 0.0, 1.04):
                cm.gnarled_pole((rx, -0.48, front_h - 0.04), (rx, 0.84, back_h - 0.04), 0.046, 0.042, "frame", seed=1046 + int(rx * 5))
            # Downward-back sloped canopy (-Y front is high, +Y rear slopes down)
            cm.slab((0.0, 0.18, (front_h + back_h) * 0.5 + 0.03), (2.36, 1.46, 0.09), "bark", rot=(-0.30, 0, 0), seed=1048)
            cm.slab((0.0, 0.22, (front_h + back_h) * 0.5 + 0.09), (2.40, 1.42, 0.08), "cover", rot=(-0.30, 0, 0), seed=1049)
            cm.slab((0.0, -0.46, front_h - 0.22), (0.82, 0.05, 0.24), "trim", seed=1050)
            cm.curved_horn((1.06, -0.44, front_h + 0.02), (0.28, -0.22, 0.70), (0, 0, 1), 0.36, 0.034, 0.01, "bone", tines=0)
        else:
            cm.slab((-0.24, 0.28, 1.08), (1.62, 1.20, 0.08), "char", rot=(-0.28, 0.14, 0), seed=1051)
            cm.slab((0.0, -0.42, 1.05), (0.64, 0.05, 0.22), "trim", rot=(0.15, 0.1, 0), seed=1052)

    # Central heavy knapping anvil boulder, flint core + sharp flakes, crafter log stool
    cm.knapped_stone((0.02, -0.02, 0.24), (0.34, 0.28, 0.24), "stone_dark", seed=1030, flat_top=True)
    cm.knapped_stone((0.02, -0.02, 0.46), (0.14, 0.12, 0.10), "stone", seed=1031)
    cm.knapped_stone((-0.14, -0.14, 0.44), (0.09, 0.06, 0.04), "bone", rot_z=0.5, seed=1055)
    for fi, (fx, fy, fr) in enumerate([(-0.22, -0.34, 0.08), (0.24, -0.30, 0.07), (0.12, -0.42, 0.06), (-0.08, 0.28, 0.07)]):
        cm.knapped_stone((fx, fy, 0.08), (fr, fr * 0.72, 0.035), "stone_dark", rot_z=fi * 0.9, seed=1056 + fi)
    cm.gnarled_pole((-0.46, -0.34, 0.0), (-0.46, -0.34, 0.34), 0.16, 0.15, "bark", segs=7, steps=2, bend=0.01, seed=1060)
    cm.knapped_stone((-0.46, -0.34, 0.36), (0.15, 0.14, 0.04), "hide", seed=1061, flat_top=True)

    # Fire-hardening hearth pit + forked spear-hardening rack on left side
    for i in range(6):
        ha = i * math.tau / 6
        cm.knapped_stone((-0.72 + math.cos(ha) * 0.22, 0.22 + math.sin(ha) * 0.20, 0.11), (0.10, 0.09, 0.08), "stone_dark", seed=1065 + i)
    if stage <= 1:
        cm.knapped_stone((-0.72, 0.22, 0.12), (0.15, 0.14, 0.06), "ember", seed=1070)
        cm.gnarled_pole((-0.88, 0.08, 0.02), (-0.88, 0.08, 0.42), 0.028, 0.022, "frame", seed=1071)
        cm.gnarled_pole((-0.56, 0.36, 0.02), (-0.56, 0.36, 0.42), 0.028, 0.022, "frame", seed=1072)
        cm.gnarled_pole((-0.94, 0.04, 0.44), (-0.42, 0.46, 0.24), 0.022, 0.018, "char", seed=1073)
        cm.gnarled_pole((-0.88, -0.02, 0.40), (-0.48, 0.40, 0.18), 0.022, 0.018, "frame", seed=1074)

    # Right-side tool & spear-blank rack + terracotta resin pots + hide frame
    if stage <= 1:
        cm.gnarled_pole((0.58, 0.46, 0.0), (0.58, 0.46, 0.86), 0.036, 0.028, "frame", seed=1080)
        cm.gnarled_pole((0.96, 0.46, 0.0), (0.96, 0.46, 0.86), 0.036, 0.028, "frame", seed=1081)
        cm.gnarled_pole((0.52, 0.46, 0.68), (1.02, 0.46, 0.68), 0.028, 0.028, "frame", seed=1082)
        for sx in (0.68, 0.84):
            cm.gnarled_pole((sx, 0.18, 0.05), (sx, 0.46, 0.94), 0.022, 0.018, "frame", seed=1083 + int(sx * 10))
            cm.knapped_stone((sx, 0.46, 0.98), (0.045, 0.025, 0.09), "stone_dark", seed=1085 + int(sx * 10))
            cm.lashing_collar((sx, 0.44, 0.88), (0, 0.3, 1), 0.030, 0.06, "lash")
        # Clay resin & ochre pots
        for px, py, pmat in [(0.74, -0.22, "char"), (0.92, -0.06, "ochre")]:
            jar = [[(px + math.cos(j * math.tau / 8) * rr, py + math.sin(j * math.tau / 8) * rr, z) for j in range(8)] for z, rr in [(0.04, 0.11), (0.18, 0.14), (0.30, 0.10)]]
            cm.loft(jar, "clay")
            cm.knapped_stone((px, py, 0.28), (0.08, 0.08, 0.03), pmat, seed=1090)
    return cm.build_mesh(f"CraftingPit_S{stage}", max_ao_dist=1.0)


def build_storage_pit(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.40, stones=9, poles=5, seed=1100)
        return cm.build_mesh("StoragePit_Rubble", max_ao_dist=0.9)
    # Recessed sunken stone-flagged cellar floor + continuous overlapping dry-stone retaining curb
    cm.knapped_stone((0.0, 0.04, 0.01), (1.28, 0.80, 0.05), "earth", seed=1108, flat_top=True)
    for course, (z_c, rad_s, segs) in enumerate([(0.16, 1.0, 16), (0.40, 0.96, 14 - stage * 3)]):
        for i in range(segs):
            a = i * math.tau / segs + course * 0.18
            if abs((a + math.pi * 0.5 + math.pi) % math.tau - math.pi) < 0.44:
                continue
            cm.knapped_stone(
                (math.cos(a) * 1.32 * rad_s, 0.04 + math.sin(a) * 0.84 * rad_s, z_c),
                (0.32, 0.24, 0.19),
                "stone" if (i + course) % 2 else "stone_dark",
                rot_z=a,
                seed=1110 + course * 30 + i,
            )
    # Stepped entrance flagstones leading into sunken pit
    cm.knapped_stone((0.0, -0.88, 0.06), (0.54, 0.26, 0.07), "stone", seed=1120, flat_top=True)
    cm.knapped_stone((0.0, -0.58, 0.03), (0.48, 0.22, 0.05), "stone_dark", seed=1121, flat_top=True)

    eave_z = 0.84 - stage * 0.12
    ridge_z = 2.02 - stage * 0.22
    if stage <= 1:
        # Solid timber & bark side/rear retaining walls + flanking front cheeks leaving doorway open
        cm.slab((-1.32, 0.04, 0.62), (0.14, 1.56, 0.50), "bark", seed=1122)
        cm.slab((1.32, 0.04, 0.62), (0.14, 1.56, 0.50), "bark", seed=1123)
        cm.slab((0.0, 0.86, 0.62), (2.68, 0.14, 0.50), "bark", seed=1124)
        for sx in (-0.94, 0.94):
            cm.slab((sx, -0.82, 0.60), (0.86, 0.14, 0.48), "bark", seed=1125 + int(sx * 10))
        # Properly pitched thick A-frame thatch roof + front timber door jambs & stone lintel porch
        cm.pitched_thatch_roof((0.0, 0.04), 1.46, 0.94, eave_z, ridge_z, "cover", "fray", ridge_along_y=False, seed=1130)
        for sx in (-0.48, 0.48):
            cm.gnarled_pole((sx, -0.90, 0.0), (sx, -0.86, 1.24), 0.075, 0.062, "frame", seed=1131 + int(sx * 10))
            cm.lashing_collar((sx, -0.86, 1.12), (0, 0, 1), 0.085, 0.09, "lash")
        cm.knapped_stone((0.0, -0.88, 1.24), (0.64, 0.20, 0.12), "stone", seed=1132, flat_top=True)
        cm.pitched_thatch_roof((0.0, -0.90), 0.64, 0.28, 1.22, 1.58, "cover", "fray", ridge_along_y=True, seed=1134, close_gables=False)
        cm.slab((0.0, -1.16, 1.28), (0.76, 0.05, 0.24), "trim", rot=(0.08, 0, 0), seed=1135)
        # Visible stored provisions: clay grain amphorae inside doorway + tied hide sacks + stacked firewood
        for gx, gy in [(-0.24, -0.34), (0.28, -0.22)]:
            jar = [[(gx + math.cos(j * math.tau / 8) * rr, gy + math.sin(j * math.tau / 8) * rr, z) for j in range(8)] for z, rr in [(0.04, 0.14), (0.26, 0.21), (0.48, 0.13), (0.56, 0.15)]]
            cm.loft(jar, "clay")
            cm.knapped_stone((gx, gy, 0.54), (0.11, 0.11, 0.06), "cover", seed=1137 + int(gx * 10))
        for skx, sky, smat in [(-0.74, -0.76, "hide"), (-0.98, -0.78, "hide_dark")]:
            cm.knapped_stone((skx, sky, 0.20), (0.16, 0.15, 0.18), smat, seed=1138 + int(skx * 10))
            cm.lashing_collar((skx, sky, 0.30), (0, 0, 1), 0.09, 0.06, "lash")
        for li in range(3):
            for lj in range(2 - li // 2):
                cm.gnarled_pole((0.72, -0.84 + lj * 0.14, 0.12 + li * 0.11), (1.18, -0.84 + lj * 0.14, 0.12 + li * 0.11), 0.058, 0.054, "bark", seed=1150 + li * 4 + lj)
    else:
        for i in range(4):
            px = (i - 1.5) * 0.85
            cm.gnarled_pole((px, -0.68, 0.0), (px * 0.85, 0.0, 1.48), 0.075, 0.050, "char", seed=1140 + i)
        cm.slab((-0.3, 0.1, 1.06), (1.65, 1.25, 0.10), "fray", rot=(-0.32, -0.18, 0), seed=1146)
        cm.slab((0.0, -0.80, 1.02), (0.70, 0.05, 0.24), "trim", rot=(0.15, 0.1, 0), seed=1147)
    return cm.build_mesh(f"StoragePit_S{stage}", max_ao_dist=1.2)


def build_barracks(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.58, stones=10, poles=6, seed=1200)
        return cm.build_mesh("Barracks_Rubble", max_ao_dist=1.0)
    # Stone plinth perimeter + timber longhouse walls + sweeping prehistoric gable roof
    for sx in (-1.45, -0.55, 0.55, 1.45):
        for sy in (-1.22, 1.22):
            cm.knapped_stone((sx, sy, 0.12), (0.28, 0.24, 0.18), "stone" if int(sx * 10) % 2 else "stone_dark", seed=1210)
            if stage == 2 and sx > 1.0 and sy > 0:
                continue
            cm.gnarled_pole((sx, sy, 0.0), (sx, sy, 1.26 - stage * 0.18), 0.078, 0.064, "char" if stage == 2 else "frame", seed=1220)
    if stage <= 1:
        cm.slab((-1.38, 0.0, 0.60), (0.14, 2.34, 1.08), "hide", seed=1230)
        cm.slab((1.38, 0.0, 0.60), (0.14, 2.34, 1.08), "hide", seed=1231)
        cm.slab((0.0, 1.22, 0.60), (2.78, 0.14, 1.08), "hide", seed=1232)
        # Front wall wings framing a recessed central doorway drape
        cm.slab((-0.98, -1.20, 0.60), (0.88, 0.14, 1.08), "hide", seed=1234)
        cm.slab((0.98, -1.20, 0.60), (0.88, 0.14, 1.08), "hide", seed=1235)
        cm.slab((0.0, -1.04, 0.56), (0.94, 0.10, 1.02), "hide_dark", seed=1233)
        cm.pitched_thatch_roof((0.0, 0.0), 1.58, 1.36, 1.22 - stage * 0.16, 2.08 - stage * 0.22, "cover", "fray", ridge_along_y=False, seed=1240)
        cm.slab((0.0, -1.32, 1.18 - stage * 0.16), (1.16, 0.06, 0.28), "trim", rot=(0.08, 0, 0), seed=1245)
        for side in (-1, 1):
            cm.curved_horn((side * 0.52, -1.30, 0.85), (-side * 0.35, -0.15, 0.8), (0, 0, 1), 0.68, 0.052, 0.012, "bone", tines=1)
    else:
        cm.slab((0.0, 1.20, 0.52), (2.55, 0.14, 0.88), "char", seed=1250)
        cm.slab((-0.3, 0.0, 1.22), (2.10, 1.85, 0.10), "fray", rot=(-0.28, -0.15, 0), seed=1252)
        cm.slab((0.0, -1.15, 1.05), (0.95, 0.06, 0.26), "trim", seed=1253)
    return cm.build_mesh(f"Barracks_S{stage}", max_ao_dist=1.25)


def build_watchtower(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.40, stones=9, poles=6, seed=1300)
        return cm.build_mesh("Watchtower_Rubble", max_ao_dist=1.0)
    top_h = 2.68 if stage == 0 else (2.32 if stage == 1 else 1.78)
    posts = [(-0.98, -0.78), (0.98, -0.78), (0.98, 0.78), (-0.98, 0.78)]
    for i, (px, py) in enumerate(posts):
        cm.knapped_stone((px, py, 0.15), (0.30, 0.26, 0.20), "stone" if i % 2 else "stone_dark", seed=1310 + i)
        if stage == 2 and i == 2:
            cm.gnarled_pole((px, py, 0.0), (px * 0.85, py * 0.85, 1.15), 0.095, 0.065, "char", seed=1320 + i)
            continue
        tx, ty = px * 0.76, py * 0.76
        cm.gnarled_pole((px, py, 0.0), (tx, ty, top_h + (0.65 if stage == 0 else 0.25)), 0.095, 0.068, "char" if stage == 2 else "frame", seed=1320 + i)
        cm.lashing_collar((tx, ty, top_h), (0, 0, 1), 0.095, 0.12, "lash")
        if stage <= 1:
            cm.curved_horn((tx, ty, top_h + 0.56), (px * 0.35, py * 0.35, 0.65), (0, 0, 1), 0.44, 0.038, 0.01, "bone", tines=0)
    # Crossed rawhide X-braces between tower legs
    for (p0, p1) in [(posts[0], posts[1]), (posts[1], posts[2]), (posts[2], posts[3]), (posts[3], posts[0])]:
        cm.gnarled_pole((p0[0], p0[1], 0.35), (p1[0] * 0.82, p1[1] * 0.82, top_h - 0.15), 0.036, 0.032, "bark", seed=1330)
        cm.gnarled_pole((p1[0], p1[1], 0.35), (p0[0] * 0.82, p0[1] * 0.82, top_h - 0.15), 0.036, 0.032, "bark", seed=1331)
    # Fighting deck + wicker parapet + banner + stone brazier bowl on top
    if stage <= 1:
        cm.slab((0.0, 0.0, top_h), (1.76, 1.44, 0.11), "bark", seed=1340)
        for sx, sy, w, d in [(0.0, -0.72, 1.72, 0.12), (0.0, 0.72, 1.72, 0.12), (-0.84, 0.0, 0.12, 1.42), (0.84, 0.0, 0.12, 1.42)]:
            cm.slab((sx, sy, top_h + 0.34), (w, d, 0.58), "cover", seed=1345)
        cm.slab((0.0, -0.82, top_h - 0.25), (1.02, 0.06, 0.36), "trim", rot=(0.08, 0, 0), seed=1348)
        cm.knapped_stone((0.0, 0.0, top_h + 0.16), (0.42, 0.42, 0.18), "stone_dark", seed=1350, flat_top=True)
        cm.knapped_stone((0.0, 0.0, top_h + 0.28), (0.28, 0.28, 0.09), "ember", seed=1351)
    else:
        cm.slab((-0.15, 0.0, top_h), (1.42, 1.18, 0.10), "char", rot=(0.14, -0.18, 0), seed=1355)
        cm.slab((0.0, -0.65, top_h - 0.20), (0.85, 0.06, 0.28), "trim", seed=1356)
    return cm.build_mesh(f"Watchtower_S{stage}", max_ao_dist=1.35)


def build_weapon_rack(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.05, stones=6, poles=4, seed=1400)
        return cm.build_mesh("WeaponRack_Rubble", max_ao_dist=0.8)
    for sx in (-0.95, 0.95):
        cm.knapped_stone((sx, 0.0, 0.09), (0.20, 0.28, 0.14), "stone_dark", seed=1410 + int(sx * 10))
        cm.gnarled_pole((sx, -0.26, 0.0), (sx, 0.0, 1.62 - stage * 0.18), 0.060, 0.044, "frame" if stage < 2 else "char", seed=1415)
        cm.gnarled_pole((sx, 0.26, 0.0), (sx, 0.0, 1.62 - stage * 0.18), 0.060, 0.044, "frame" if stage < 2 else "char", seed=1416)
        cm.lashing_collar((sx, 0.0, 1.54 - stage * 0.18), (1, 0, 0), 0.072, 0.09, "lash")
    cm.gnarled_pole((-1.06, 0.0, 1.58 - stage * 0.18), (1.06, 0.0, 1.58 - stage * 0.18), 0.050, 0.048, "bark")
    cm.gnarled_pole((-1.04, 0.0, 0.84), (1.04, 0.0, 0.84), 0.044, 0.042, "bark")
    if stage <= 1:
        cm.pitched_thatch_roof((0.0, 0.0), 1.08, 0.42, 1.32 - stage * 0.15, 1.88 - stage * 0.18, "cover", "fray", ridge_along_y=False, seed=1425)
        cm.slab((0.0, -0.34, 1.24), (0.68, 0.05, 0.22), "trim", seed=1428)
        for kx in (-0.52, -0.18, 0.18, 0.52):
            cm.gnarled_pole((kx, -0.16, 0.12), (kx, 0.02, 1.48), 0.020, 0.014, "frame", segs=4, steps=2)
            cm.knapped_stone((kx, 0.02, 1.54), (0.045, 0.02, 0.09), "stone", seed=1430)
        cm.knapped_stone((0.0, -0.20, 0.48), (0.28, 0.06, 0.28), "hide", seed=1432)
    else:
        cm.slab((-0.3, -0.05, 1.05), (0.95, 0.55, 0.08), "fray", rot=(0.25, -0.2, 0), seed=1435)
    return cm.build_mesh(f"WeaponRack_S{stage}", max_ao_dist=0.95)


def build_shaman_shack(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.25, stones=8, poles=5, seed=1500)
        return cm.build_mesh("ShamanShack_Rubble", max_ao_dist=0.95)
    cm.knapped_stone((0.0, 0.0, 0.02), (1.06, 1.02, 0.09), "earth", seed=1510, flat_top=True)
    for i in range(10 - stage * 2):
        a = i * math.tau / 10
        if abs((a + math.pi * 0.5 + math.pi) % math.tau - math.pi) < 0.55:
            continue
        cm.knapped_stone((math.cos(a) * 1.08, math.sin(a) * 0.96, 0.14), (0.26, 0.22, 0.20), "stone_dark" if i % 2 else "stone", rot_z=a, seed=1520 + i)
    apex_z = 2.08 - stage * 0.22
    for i in range(6):
        a = i * math.tau / 6 + 0.52
        bx, by = math.cos(a) * 1.05, math.sin(a) * 0.94
        if stage == 2 and i % 2 == 0:
            cm.gnarled_pole((bx, by, 0.0), (bx * 0.65, by * 0.65, 1.1), 0.065, 0.042, "char")
            continue
        cm.gnarled_pole((bx, by, 0.0), (0.0, 0.0, apex_z + 0.28), 0.068, 0.040, "char" if stage == 2 else "frame", seed=1530 + i)
    if stage <= 1:
        door_gap = (-math.pi * 0.5 - 0.62, -math.pi * 0.5 + 0.62)
        cm.thatch_cone_tier(0.06, 1.24, 1.04, 0.72, "hide_dark", "hide_dark", segs=10, thickness=0.06, gap_ang=door_gap, fringe_drop=0.01, seed=1540)
        cm.thatch_cone_tier(0.12, 1.22, 1.12, 0.78, "hide", "fray", segs=10, thickness=0.07, gap_ang=door_gap, fringe_drop=0.06, seed=1542)
        # Raised upper thatch roof tier leaves full open walk-in doorway below z=1.12m
        cm.thatch_cone_tier(1.18, 2.26, 1.20, 0.26, "cover", "fray", segs=12, thickness=0.08, gap_ang=None if stage == 0 else (-1.2, 0.3), fringe_drop=0.10, seed=1545)
        for sx in (-0.48, 0.48):
            cm.gnarled_pole((sx, -0.96, 0.0), (sx * 0.94, -0.92, 1.18), 0.065, 0.052, "frame", seed=1547 + int(sx * 10))
            cm.lashing_collar((sx * 0.94, -0.92, 1.10), (0, 0, 1), 0.075, 0.08, "lash")
        cm.gnarled_pole((-0.56, -0.94, 1.16), (0.56, -0.94, 1.16), 0.056, 0.056, "frame", seed=1549)
        for side in (-1, 1):
            cm.curved_horn((side * 0.50, -0.98, 0.82), (-side * 0.35, -0.2, 0.8), (0, 0, 1), 0.68, 0.046, 0.012, "bone", tines=1)
        cm.slab((0.0, -1.00, 1.26), (0.76, 0.06, 0.24), "trim", rot=(0.10, 0, 0), seed=1550)
        cm.knapped_stone((0.0, 0.0, 0.14), (0.28, 0.28, 0.10), "stone_dark", seed=1555, flat_top=True)
        cm.knapped_stone((0.0, 0.0, 0.22), (0.18, 0.18, 0.06), "ember", seed=1556)
    else:
        cm.thatch_cone_tier(0.08, 1.08, 1.06, 0.74, "fray", "char", segs=7, thickness=0.07, gap_ang=(-2.0, 0.9), fringe_drop=0.08, seed=1560)
    return cm.build_mesh(f"ShamanShack_S{stage}", max_ao_dist=1.15)


def build_sacred_totem(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 0.90, stones=7, poles=4, seed=1600)
        return cm.build_mesh("SacredTotem_Rubble", max_ao_dist=0.8)
    for i in range(8 - stage):
        a = i * math.tau / 8
        cm.knapped_stone((math.cos(a) * 0.62, math.sin(a) * 0.56, 0.14), (0.26, 0.22, 0.22), "stone" if i % 2 else "stone_dark", rot_z=a, seed=1610 + i)
    cm.knapped_stone((0.0, 0.0, 0.24), (0.48, 0.44, 0.28), "stone", seed=1618)
    h = 2.95 if stage == 0 else (2.45 if stage == 1 else 1.55)
    cm.gnarled_pole((0.0, 0.0, 0.15), (0.02, 0.0, h), 0.20, 0.14, "char" if stage == 2 else "frame", segs=7, steps=4, bend=0.03, seed=1620)
    cm.lashing_collar((0.01, 0.0, h * 0.56), (0, 0, 1), 0.19, 0.24, "trim")
    if stage <= 1:
        # Carved ancestral skull crest & sweeping double horns
        cm.knapped_stone((0.02, -0.06, h - 0.12), (0.24, 0.26, 0.28), "bone", seed=1630)
        cm.slab((0.02, -0.24, h - 0.18), (0.26, 0.06, 0.16), "ochre", seed=1631)
        for side in (-1, 1):
            cm.curved_horn((side * 0.16, 0.0, h - 0.05), (side * 0.72, -0.10, 0.55), (0, 0, 1), 0.76, 0.065, 0.014, "bone", tines=1)
        cm.gnarled_pole((-0.62, 0.0, h * 0.72), (0.62, 0.0, h * 0.72), 0.048, 0.046, "bark", seed=1635)
        for fx in (-0.48, 0.48):
            cm.slab((fx, 0.0, h * 0.72 - 0.28), (0.14, 0.04, 0.44), "trim", seed=1638)
        cm.knapped_stone((0.0, -0.58, 0.22), (0.16, 0.15, 0.08), "ember", seed=1640)
    return cm.build_mesh(f"SacredTotem_S{stage}", max_ao_dist=1.0)


def build_palisade_wall(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        for i in range(6):
            x = -1.25 + i * 0.50
            cm.knapped_stone((x, (i % 2 - 0.5) * 0.18, 0.08), (0.22, 0.18, 0.12), "stone_dark", seed=1700 + i)
        for i in range(3):
            x = -0.9 + i * 0.9
            cm.gnarled_pole((x, -0.15, 0.06), (x + 0.3, 0.18, 0.24), 0.075, 0.05, "char", seed=1710 + i)
        return cm.build_mesh("PalisadeWall_Rubble", max_ao_dist=0.8)
    # Exact 3.2m span (x in [-1.52, +1.52]) with chunky stakes, lashings, and base chocks
    rng = random.Random(1720 + stage * 11)
    n_stakes = 9
    for i in range(n_stakes):
        if stage == 2 and i in (2, 4, 7):
            continue
        x = -1.44 + i * (2.88 / (n_stakes - 1))
        h = (2.15 + (i % 3) * 0.12) if stage == 0 else (1.72 + (i % 2) * 0.22 if stage == 1 else 1.25)
        lean = rng.uniform(-0.08, 0.08) * (1 + stage * 0.8)
        cm.gnarled_pole((x, 0.0, 0.0), (x + lean * 0.3, lean, h), 0.11, 0.032, "char" if stage == 2 else "frame", segs=5, steps=3, seed=1730 + i)
        if i % 2 == 0:
            cm.knapped_stone((x, 0.0, 0.09), (0.20, 0.22, 0.13), "stone_dark", seed=1740 + i)
    if stage <= 1:
        for hz in (0.58, 1.34):
            cm.gnarled_pole((-1.56, -0.09, hz), (1.56, -0.09, hz), 0.052, 0.050, "bark", seed=1750 + int(hz * 10))
        cm.lashing_collar((0.0, -0.04, 1.34), (1, 0, 0), 0.13, 0.22, "trim")
        cm.curved_horn((0.0, -0.06, 1.56), (-0.4, -0.3, 0.6), (0, 0, 1), 0.34, 0.032, 0.01, "bone", tines=0)
        cm.curved_horn((0.0, -0.06, 1.56), (0.4, -0.3, 0.6), (0, 0, 1), 0.34, 0.032, 0.01, "bone", tines=0)
    return cm.build_mesh(f"PalisadeWall_S{stage}", max_ao_dist=0.95)


def build_standing_stone_gate(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        for sx in (-1.56, 1.56):
            cm.knapped_stone((sx, 0.0, 0.18), (0.42, 0.38, 0.26), "stone", seed=1800)
            cm.knapped_stone((sx * 0.8, 0.25, 0.10), (0.28, 0.24, 0.16), "stone_dark", seed=1801)
        return cm.build_mesh("StandingStoneGate_Rubble", max_ao_dist=0.9)
    # Keep |x| < 1.25m clear walkway! Twin continuous monolithic carved piers at x = +/- 1.62m
    h_pier = 2.68 if stage == 0 else (2.52 if stage == 1 else 1.82)
    for si, sx in enumerate((-1.62, 1.62)):
        # Grounding base plinth + outer buttress cairn stones (kept >= 1.28m from center!)
        cm.knapped_stone((sx + (-0.08 if sx < 0 else 0.08), 0.0, 0.22), (0.40, 0.46, 0.26), "stone_dark", seed=1808 + si)
        cm.knapped_stone((sx + (-0.28 if sx < 0 else 0.28), 0.14, 0.16), (0.24, 0.28, 0.20), "stone", seed=1809 + si)
        rng = random.Random(1810 + si)
        pier_h = h_pier + 0.08 if (stage <= 1 or sx < 0) else 1.42
        rings = []
        for ri in range(6):
            u = ri / 5.0
            rz = u * pier_h
            taper = 1.0 - 0.22 * u
            rx, ry = 0.32 * taper, 0.40 * taper
            ring = []
            for j in range(8):
                a = j * math.tau / 8 + 0.2
                jit = 1.0 + (0.04 if u > 0.05 else 0.02) * rng.uniform(-1.0, 1.0)
                ring.append((sx + math.cos(a) * rx * jit, math.sin(a) * ry * jit, rz))
            rings.append(ring)
        cm.loft(rings, "stone" if stage < 2 else "stone_dark", cap_bot=True, cap_top=True)
        if stage <= 1 or sx < 0:
            cm.lashing_collar((sx, 0.0, pier_h - 0.42), (0, 0, 1), 0.29, 0.14, "lash")
            cm.gnarled_pole((sx, 0.0, pier_h), (sx, 0.0, pier_h + 0.50), 0.068, 0.048, "frame")
            cm.curved_horn((sx, -0.05, pier_h + 0.36), (sx * 0.25, -0.2, 0.7), (0, 0, 1), 0.44, 0.042, 0.012, "bone", tines=0)
    if stage <= 1:
        # Massive overhead megalith lintel seated directly onto both piers (no air gap, >= 2.25m clearance)
        cm.slab((0.0, 0.0, h_pier - 0.04), (3.62, 0.62, 0.38), "stone", seed=1830)
        cm.slab((0.0, 0.0, h_pier + 0.14), (2.86, 0.50, 0.18), "stone_dark", seed=1832)
        cm.gnarled_pole((-1.78, -0.28, h_pier - 0.18), (1.78, -0.28, h_pier - 0.18), 0.075, 0.072, "frame")
        for sx in (-1.34, 1.34):
            cm.slab((sx, -0.26, h_pier - 0.46), (0.24, 0.05, 0.56), "trim", seed=1835)
    return cm.build_mesh(f"StandingStoneGate_S{stage}", max_ao_dist=1.2)


def build_animal_pen(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.85, stones=8, poles=6, seed=1900)
        return cm.build_mesh("AnimalPen_Rubble", max_ao_dist=0.9)
    # Keep interior open & walkable; fenced perimeter with corner horned posts & grounded corner feed lean-to
    corners = [(-1.95, -1.72), (1.95, -1.72), (1.95, 1.72), (-1.95, 1.72)]
    mids = [(0.0, 1.72), (-1.95, 0.0), (1.95, 0.0)]
    for i, (px, py) in enumerate(corners + mids):
        if stage == 2 and i % 2 == 1:
            continue
        cm.knapped_stone((px, py, 0.08), (0.20, 0.20, 0.13), "stone_dark", seed=1910 + i)
        cm.gnarled_pole((px, py, 0.0), (px, py, 0.96 - stage * 0.12), 0.068, 0.050, "char" if stage == 2 else "frame", seed=1920 + i)
        cm.lashing_collar((px, py, 0.78 - stage * 0.10), (0, 0, 1), 0.078, 0.08, "lash")
        if i < 4 and stage <= 1:
            cm.curved_horn((px, py, 0.92), (-px * 0.15, -py * 0.15, 0.8), (0, 0, 1), 0.28, 0.030, 0.01, "bone", tines=0)
    # Double split rails along left, right, back, and front wings (leaving center front gap!)
    spans = [
        ((-1.95, -1.72), (-1.95, 1.72)),
        ((1.95, -1.72), (1.95, 1.72)),
        ((-1.95, 1.72), (1.95, 1.72)),
        ((-1.95, -1.72), (-0.68, -1.72)),
        ((0.68, -1.72), (1.95, -1.72)),
    ]
    for si, (p0, p1) in enumerate(spans):
        if stage == 2 and si in (1, 3):
            continue
        for rz in (0.36, 0.72 - stage * 0.08):
            cm.gnarled_pole((p0[0], p0[1], rz), (p1[0], p1[1], rz), 0.038, 0.036, "bark" if stage < 2 else "char", seed=1930 + si)
    if stage <= 1:
        # Grounded 4-post corner feed & shade lean-to (-X,+Y corner) + hollowed log feed trough + hay
        shelter_posts = [(-1.95, 1.72, 1.12), (-0.62, 1.72, 1.12), (-0.62, 0.68, 0.94), (-1.95, 0.68, 0.94)]
        for k, (sx, sy, sh) in enumerate(shelter_posts):
            if k > 0:
                cm.knapped_stone((sx, sy, 0.07), (0.16, 0.16, 0.11), "stone_dark", seed=1938 + k)
            cm.gnarled_pole((sx, sy, 0.0), (sx, sy, sh), 0.060, 0.048, "frame", seed=1940 + k)
            cm.lashing_collar((sx, sy, sh - 0.08), (0, 0, 1), 0.072, 0.08, "lash")
        cm.gnarled_pole((-1.98, 1.72, 1.10), (-0.58, 1.72, 1.10), 0.044, 0.044, "frame", seed=1944)
        cm.gnarled_pole((-1.98, 0.68, 0.92), (-0.58, 0.68, 0.92), 0.044, 0.044, "frame", seed=1945)
        cm.slab((-1.28, 1.20, 1.04), (1.46, 1.18, 0.09), "bark", rot=(0.17, 0.0, 0.0), seed=1946)
        cm.slab((-1.28, 1.20, 1.10), (1.50, 1.16, 0.075), "fray", rot=(0.17, 0.0, 0.0), seed=1947)
        # Hollowed log feed trough filled with hay + water stone inside shelter
        cm.gnarled_pole((-1.68, 1.22, 0.18), (-0.90, 1.22, 0.18), 0.17, 0.16, "bark", segs=8, steps=3, bend=0.01, seed=1948)
        cm.knapped_stone((-1.28, 1.22, 0.30), (0.34, 0.13, 0.08), "cover", seed=1949)
        cm.slab((-0.68, -1.74, 0.64), (0.28, 0.05, 0.36), "trim", seed=1942)
    else:
        cm.slab((-0.68, -1.74, 0.56), (0.26, 0.05, 0.28), "trim", seed=1943)
    return cm.build_mesh(f"AnimalPen_S{stage}", max_ao_dist=0.95)


def build_river_fish_weir(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.55, stones=8, poles=5, seed=2000)
        return cm.build_mesh("RiverFishWeir_Rubble", max_ao_dist=0.9)
    # Gnarled stilt boardwalk + curved boulder weir dam + conical wicker fish traps + drying frame
    for i in range(9 - stage * 2):
        a = -1.2 + i * 0.30
        cm.knapped_stone((math.sin(a) * 1.45, math.cos(a) * 0.55 + 0.55, 0.14), (0.32, 0.24, 0.22), "stone" if i % 2 else "stone_dark", rot_z=a, seed=2010 + i)
    for sx in (-1.35, -0.45, 0.45, 1.35):
        for sy in (-0.42, 0.42):
            cm.gnarled_pole((sx, sy, -0.12), (sx, sy, 0.48), 0.058, 0.048, "char" if stage == 2 else "frame", seed=2020)
    cm.slab((0.0, 0.0, 0.48), (2.95, 0.98, 0.08), "bark", seed=2030)
    if stage <= 1:
        for tx in (-0.75, 0.75):
            trap = [[(tx + math.cos(j * math.tau / 7) * rr, 0.42 + y, 0.16 + math.sin(j * math.tau / 7) * rr) for j in range(7)] for y, rr in [(-0.32, 0.18), (0.0, 0.22), (0.38, 0.06)]]
            cm.loft(trap, "cover")
        # Drying rack on boardwalk end
        cm.gnarled_pole((-1.32, -0.36, 0.48), (-1.32, -0.36, 1.42), 0.044, 0.034, "frame")
        cm.gnarled_pole((-0.42, -0.36, 0.48), (-0.42, -0.36, 1.42), 0.044, 0.034, "frame")
        cm.gnarled_pole((-1.38, -0.36, 1.36), (-0.36, -0.36, 1.36), 0.034, 0.032, "bark")
        cm.slab((-0.88, -0.36, 1.18), (0.58, 0.05, 0.24), "trim", seed=2040)
    else:
        cm.slab((-0.85, -0.36, 0.64), (0.45, 0.05, 0.22), "trim", seed=2041)
    return cm.build_mesh(f"RiverFishWeir_S{stage}", max_ao_dist=1.0)


def build_weapon_bench(stage: int, mats: dict) -> bpy.types.Mesh:
    cm = arch.CampMesh(mats)
    if stage == 3:
        _rubble_ring(cm, 1.18, stones=8, poles=4, seed=2100)
        return cm.build_mesh("WeaponBench_Rubble", max_ao_dist=0.9)
    # Tamp-earth cobble workpad
    cm.knapped_stone((0.0, 0.0, 0.02), (1.08, 0.68, 0.06), "earth", seed=2105, flat_top=True)
    # Heavy stone piers + X-braced timber trestle supports
    for px in (-0.70, 0.70):
        cm.knapped_stone((px, 0.0, 0.16), (0.24, 0.36, 0.18), "stone_dark", seed=2110 + int(px * 10), flat_top=True)
        for py in (-0.26, 0.26):
            cm.gnarled_pole((px, py, 0.08), (px * 0.96, py, 0.72), 0.062, 0.052, "char" if stage == 2 else "frame", seed=2115 + int((px + py) * 10))
        cm.gnarled_pole((px, -0.28, 0.16), (px, 0.28, 0.66), 0.042, 0.038, "frame", seed=2118)
        cm.gnarled_pole((px, 0.28, 0.16), (px, -0.28, 0.66), 0.042, 0.038, "frame", seed=2119)
    cm.gnarled_pole((-0.72, 0.0, 0.38), (0.72, 0.0, 0.38), 0.048, 0.048, "frame", seed=2120)

    # Adze-hewn split-oak heavy workbench tabletop
    top_z = 0.72 if stage <= 1 else 0.52
    if stage <= 1:
        for pi, py in enumerate((-0.18, 0.02, 0.22)):
            cm.slab((0.0, py, top_z), (1.84, 0.21, 0.11), "bark" if pi != 1 else "frame", seed=2122 + pi)
        cm.lashing_collar((-0.70, 0.0, top_z - 0.02), (0, 1, 0), 0.12, 0.34, "lash")
        cm.lashing_collar((0.70, 0.0, top_z - 0.02), (0, 1, 0), 0.12, 0.34, "lash")
    else:
        cm.slab((-0.24, 0.04, top_z), (1.28, 0.58, 0.10), "char", rot=(0.08, -0.24, 0.05), seed=2126)

    # Right-side knapping anvil & pitch-melting hearth under FX_Smoke at Blender (0.58, 0.06, 0.76)
    cm.knapped_stone((0.58, 0.06, top_z + 0.06), (0.22, 0.20, 0.09), "stone_dark", seed=2130, flat_top=True)
    if stage <= 2:
        bowl = [[(0.58 + math.cos(j * math.tau / 8) * rr, 0.06 + math.sin(j * math.tau / 8) * rr, top_z + z) for j in range(8)] for z, rr in [(0.08, 0.11), (0.17, 0.15), (0.22, 0.12)]]
        cm.loft(bowl, "clay")
        cm.knapped_stone((0.58, 0.06, top_z + 0.19), (0.10, 0.10, 0.04), "ember", seed=2132)

    if stage <= 1:
        # Benchtop armament: Great-Spear assembly, notched war club, flint chips & bone hammer
        cm.gnarled_pole((-0.78, -0.14, top_z + 0.08), (0.22, 0.12, top_z + 0.09), 0.024, 0.020, "frame", seed=2134)
        cm.knapped_stone((0.26, 0.14, top_z + 0.09), (0.12, 0.045, 0.022), "stone_dark", rot_z=0.25, seed=2135)
        cm.lashing_collar((0.16, 0.10, top_z + 0.09), (0.9, 0.25, 0), 0.032, 0.06, "lash")
        # Heavy bone-headed war club
        cm.gnarled_pole((-0.52, 0.16, top_z + 0.08), (-0.12, 0.18, top_z + 0.10), 0.026, 0.036, "bark", seed=2136)
        cm.knapped_stone((-0.10, 0.18, top_z + 0.11), (0.11, 0.08, 0.07), "bone", seed=2137)
        # Resting flat hide buckler against left trestle + front-right chert flakes
        cm.slab((-0.62, -0.44, 0.36), (0.48, 0.06, 0.48), "hide", rot=(-0.22, 0, 0.15), seed=2138)
        cm.knapped_stone((-0.62, -0.48, 0.37), (0.12, 0.04, 0.12), "ochre", seed=2139)
        for fi, (fx, fy) in enumerate([(0.34, -0.14), (0.18, -0.18), (-0.36, -0.22)]):
            cm.knapped_stone((fx, fy, top_z + 0.07), (0.055, 0.040, 0.025), "stone" if fi == 1 else "bone", rot_z=fi * 1.1, seed=2140 + fi)
        # Rear upright vertical spear rack + bone trophy horns + FactionTrim banner
        for ux in (-0.82, 0.82):
            cm.knapped_stone((ux, 0.48, 0.09), (0.18, 0.18, 0.12), "stone_dark", seed=2144 + int(ux * 10))
            cm.gnarled_pole((ux, 0.48, 0.0), (ux, 0.48, 1.56), 0.056, 0.042, "frame", seed=2146 + int(ux * 10))
            cm.lashing_collar((ux, 0.48, 1.38), (0, 0, 1), 0.068, 0.08, "lash")
            cm.curved_horn((ux, 0.46, 1.54), (ux * 0.25, -0.22, 0.72), (0, 0, 1), 0.36, 0.034, 0.01, "bone", tines=0)
        cm.gnarled_pole((-0.90, 0.48, 1.38), (0.90, 0.48, 1.38), 0.044, 0.044, "frame", seed=2150)
        cm.gnarled_pole((-0.86, 0.48, 0.56), (0.86, 0.48, 0.56), 0.036, 0.036, "bark", seed=2151)
        for spx in (-0.54, -0.28, 0.52):
            cm.gnarled_pole((spx, 0.44, 0.04), (spx, 0.48, 1.62), 0.024, 0.018, "frame", seed=2152 + int(spx * 10))
            cm.knapped_stone((spx, 0.48, 1.68), (0.042, 0.022, 0.10), "stone_dark", seed=2155 + int(spx * 10))
            cm.lashing_collar((spx, 0.47, 1.54), (0, 0, 1), 0.030, 0.05, "lash")
        cm.slab((0.12, 0.49, 1.12), (0.58, 0.05, 0.44), "trim", rot=(0.06, 0, 0), seed=2158)
    else:
        cm.gnarled_pole((-0.78, 0.48, 0.0), (-0.72, 0.46, 1.15), 0.055, 0.040, "char", seed=2160)
        cm.slab((0.0, 0.45, 0.86), (0.50, 0.05, 0.34), "trim", rot=(0.18, 0.12, 0), seed=2162)
    return cm.build_mesh(f"WeaponBench_S{stage}", max_ao_dist=1.0)


CORE_BUILDERS = {
    "sleeping_hut": build_sleeping_hut,
    "campfire": build_campfire,
    "forager_lodge": build_forager_lodge,
    "crafting_pit": build_crafting_pit,
    "storage_pit": build_storage_pit,
    "barracks": build_barracks,
    "watchtower": build_watchtower,
    "weapon_rack": build_weapon_rack,
    "weapon_bench": build_weapon_bench,
    "shaman_shack": build_shaman_shack,
    "sacred_totem": build_sacred_totem,
    "palisade_wall": build_palisade_wall,
    "standing_stone_gate": build_standing_stone_gate,
    "animal_pen": build_animal_pen,
    "river_fish_weir": build_river_fish_weir,
}

SPECIAL_O9_NAMES = ["crop_field", "arena_pit", "sky_roost"]


def _collect_root_children(obj: bpy.types.Object) -> list[bpy.types.Object]:
    out = [obj]
    for c in obj.children:
        out.extend(_collect_root_children(c))
    return out


def _fix_imported_materials() -> None:
    for m in bpy.data.materials:
        if not m.use_nodes:
            continue
        bsdf = next((n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED"), None)
        if bsdf is None:
            continue
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.0
        if "Roughness" in bsdf.inputs:
            bsdf.inputs["Roughness"].default_value = max(bsdf.inputs["Roughness"].default_value, 0.86)


def _mesh_islands(bm: bmesh.types.BMesh, world_mat) -> list[tuple[list, float, float, float, float, set[str]]]:
    visited = set()
    islands = []
    for v in bm.verts:
        if v.index in visited:
            continue
        stack = [v]
        comp = []
        visited.add(v.index)
        while stack:
            cur = stack.pop()
            comp.append(cur)
            for e in cur.link_edges:
                ov = e.other_vert(cur)
                if ov.index not in visited:
                    visited.add(ov.index)
                    stack.append(ov)
        wpts = [world_mat @ cv.co for cv in comp]
        xs = [p.x for p in wpts]
        ys = [p.y for p in wpts]
        zs = [p.z for p in wpts]
        f_mats = set()
        vset = {cv.index for cv in comp}
        for f in bm.faces:
            if f.verts[0].index in vset:
                f_mats.add(f.material_index)
        islands.append((comp, min(zs), max(zs), max(xs) - min(xs), max(ys) - min(ys), f_mats))
    return islands


def _stretch_sky_roost_stage(st_obj: bpy.types.Object, s_z: float, z0: float, processed_meshes: set[str]) -> None:
    for child in _collect_root_children(st_obj):
        if child.type == "MESH" and child.data is not None and child.data.name not in processed_meshes:
            mw = child.matrix_world.copy()
            mw_inv = mw.inverted()
            if child.name.startswith("Base_SkyRoost"):
                for v in child.data.vertices:
                    wp = mw @ v.co
                    if wp.z > z0:
                        wp.z = z0 + (wp.z - z0) * s_z
                        v.co = mw_inv @ wp
                child.data.update()
            elif child.name.startswith("Dress_"):
                bm = bmesh.new()
                bm.from_mesh(child.data)
                for comp, min_wz, max_wz, _, _, _ in _mesh_islands(bm, mw):
                    if min_wz > 1.80:
                        mid_wz = (min_wz + max_wz) * 0.5
                        dz = (z0 + (mid_wz - z0) * s_z) - mid_wz
                        for cv in comp:
                            wp = mw @ cv.co
                            wp.z += dz
                            cv.co = mw_inv @ wp
                    elif max_wz > 2.20:
                        for cv in comp:
                            wp = mw @ cv.co
                            if wp.z > z0:
                                wp.z = z0 + (wp.z - z0) * s_z
                                cv.co = mw_inv @ wp
                bm.to_mesh(child.data)
                bm.free()
                child.data.update()
            processed_meshes.add(child.data.name)
        elif child.type == "EMPTY" and child.name.startswith(("FX_Smoke", "FX_Ember")):
            wp = child.matrix_world.translation.copy()
            if wp.z > z0:
                wp.z = z0 + (wp.z - z0) * s_z
                child.matrix_world.translation = wp


def _strip_outpost_slab_stage(st_obj: bpy.types.Object, processed_meshes: set[str]) -> None:
    for child in _collect_root_children(st_obj):
        if child.type == "MESH" and child.data is not None and child.name.startswith("Base_Stockade") and child.data.name not in processed_meshes:
            mw = child.matrix_world.copy()
            mw_inv = mw.inverted()
            mat_names = [m.name if m else "" for m in child.data.materials]
            stone_idxs = {idx for idx, nm in enumerate(mat_names) if "Stone" in nm}
            bm = bmesh.new()
            bm.from_mesh(child.data)
            bm.verts.ensure_lookup_table()
            bm.faces.ensure_lookup_table()
            del_verts = []
            for comp, min_wz, max_wz, dx, dy, f_mats in _mesh_islands(bm, mw):
                is_stone_slab = (not stone_idxs or bool(f_mats & stone_idxs)) and max(dx, dy) > 2.5 and max_wz <= 0.58
                if is_stone_slab:
                    del_verts.extend(comp)
                elif 0.12 <= min_wz <= 0.34 and (max_wz > 0.60 or max_wz <= 0.45):
                    dz = min_wz - 0.01
                    for cv in comp:
                        wp = mw @ cv.co
                        wp.z -= dz
                        cv.co = mw_inv @ wp
            if del_verts:
                bmesh.ops.delete(bm, geom=list({cv.index: cv for cv in del_verts}.values()), context="VERTS")
            bm.to_mesh(child.data)
            bm.free()
            child.data.update()
            processed_meshes.add(child.data.name)


def _process_o9_building(slug: str, out_path: Path, is_outpost: bool = False) -> tuple[int, int]:
    arch.reset_scene()
    bpy.ops.import_scene.gltf(filepath=str(out_path))
    bpy.context.view_layer.update()

    # Build/reuse palette AFTER import so existing O9 material names (Mat_Frame/Mat_Cover/Mat_Stone/FactionTrim) reuse cleanly without .001 suffixes
    mats = arch.build_palette()
    _fix_imported_materials()

    # Unparent glTF helper wrapper root if importer created one around Stage_*
    wrappers: set[str] = set()
    for obj in list(bpy.data.objects):
        if obj.parent is not None and obj.parent.type == "EMPTY" and obj.parent.name not in STAGES:
            if obj.name in STAGES or "Collider" in obj.name:
                wrappers.add(obj.parent.name)
                mw = obj.matrix_world.copy()
                obj.parent = None
                bpy.context.view_layer.update()
                obj.matrix_world = mw

    for wname in wrappers:
        wobj = bpy.data.objects.get(wname)
        if wobj is not None and len(wobj.children) == 0:
            bpy.data.objects.remove(wobj, do_unlink=True)

    baked_meshes: set[str] = set()
    stretched_meshes: set[str] = set()
    stage_builder = CORE_BUILDERS.get(slug)

    for s_idx, st_name in enumerate(STAGES):
        st_obj = bpy.data.objects.get(st_name)
        if st_obj is None:
            continue
        if slug == "weapon_bench":
            for old_base in [c for c in list(st_obj.children) if c.name.startswith("Base_")]:
                bpy.data.objects.remove(old_base, do_unlink=True)
            v2_mesh = stage_builder(s_idx, mats)
            bname = "Base_Structure" if s_idx == 0 else f"Base_Structure.00{s_idx}"
            base_node = bpy.data.objects.new(bname, v2_mesh)
            bpy.context.scene.collection.objects.link(base_node)
            base_node.parent = st_obj
            base_node.location = Vector((0.0, 0.0, 0.0))
            base_node.rotation_euler = (0.0, 0.0, 0.0)
            base_node.scale = Vector((1.0, 1.0, 1.0))
            baked_meshes.add(v2_mesh.name)
        elif stage_builder is not None:
            base_node = next((c for c in st_obj.children if c.name.startswith("Base_Structure")), None)
            if base_node is None:
                base_node = next((c for c in st_obj.children if c.name.startswith("Base_")), None)
            if base_node is not None:
                v2_mesh = stage_builder(s_idx, mats)
                base_node.data = v2_mesh
                base_node.location = Vector((0.0, 0.0, 0.0))
                base_node.rotation_euler = (0.0, 0.0, 0.0)
                base_node.scale = Vector((1.0, 1.0, 1.0))
                baked_meshes.add(v2_mesh.name)
        elif slug == "sky_roost" and s_idx in (0, 1, 2):
            _stretch_sky_roost_stage(st_obj, 1.65 if s_idx in (0, 1) else 1.45, 0.70, stretched_meshes)
        elif is_outpost and s_idx in (0, 1, 2):
            _strip_outpost_slab_stage(st_obj, stretched_meshes)

        for child in _collect_root_children(st_obj):
            if child.type == "MESH" and child.data is not None and child.data.name not in baked_meshes:
                # Bake BVHTree AO onto Dress_*, Base_SkyRoost_*, Base_Stockade, Base_RitualCharms, Crops, etc.
                arch.bake_ao_on_mesh(
                    child.data,
                    max_ao_dist=1.0,
                    ground_ao_height=0.28,
                    ray_count=16,
                    z_floor=0.0,
                    world_mat=child.matrix_world,
                )
                baked_meshes.add(child.data.name)

    if slug == "sky_roost":
        bpy.context.view_layer.update()
        for obj in bpy.data.objects:
            if obj.name.startswith("Perch_") and obj.type == "EMPTY":
                wp = obj.matrix_world.translation.copy()
                if wp.z > 0.70:
                    wp.z = 0.70 + (wp.z - 0.70) * 1.65
                    obj.matrix_world.translation = wp
    elif is_outpost:
        bpy.context.view_layer.update()
        for obj in bpy.data.objects:
            if obj.name in ("Stock_Empty", "Stock_Half", "Stock_Full") and obj.type == "MESH" and obj.data is not None:
                mw = obj.matrix_world
                min_wz = min((mw @ v.co).z for v in obj.data.vertices)
                if min_wz > 0.05:
                    wp = obj.matrix_world.translation.copy()
                    wp.z -= (min_wz - 0.01)
                    obj.matrix_world.translation = wp
                if obj.data.name not in baked_meshes:
                    bpy.context.view_layer.update()
                    arch.bake_ao_on_mesh(obj.data, max_ao_dist=1.0, ground_ao_height=0.28, ray_count=16, z_floor=0.0, world_mat=obj.matrix_world)
                    baked_meshes.add(obj.data.name)

    root_objs = [o for o in bpy.data.objects if o.parent is None]
    arch.export_glb(root_objs, out_path)

    # Contract verify
    raw = out_path.read_bytes()
    g = json.loads(raw[20 : 20 + struct.unpack("<I", raw[12:16])[0]])
    assert len(g.get("textures", [])) == 0, f"{out_path.name} has embedded textures!"
    tris = 0
    has_c = False
    for m in g.get("meshes", []):
        for p in m.get("primitives", []):
            a = p.get("attributes", {})
            if "COLOR_0" in a:
                has_c = True
            tris += g["accessors"][p["indices"]]["count"] // 3 if "indices" in p else g["accessors"][a["POSITION"]]["count"] // 3
    assert has_c, f"{out_path.name} missing COLOR_0!"
    node_names = {n.get("name", "") for n in g.get("nodes", [])}
    for st_name in STAGES:
        assert st_name in node_names, f"{out_path.name} missing {st_name}!"
    if stage_builder is not None:
        assert any(n.startswith("Base_") for n in node_names), f"{out_path.name} missing Base_*!"
    return tris, len(raw) // 1024


def main() -> None:
    total_kb = 0
    for slug in list(CORE_BUILDERS.keys()) + SPECIAL_O9_NAMES:
        out_path = BLDG_DIR / f"building_{slug}_o9_stages.glb"
        tris, kb = _process_o9_building(slug, out_path)
        total_kb += kb
        print(f"VERIFIED {out_path.name:<42} tris={tris:5d}  {kb:4d} KB")

    outpost_path = BLDG_DIR / "outpost_stages.glb"
    tris, kb = _process_o9_building("outpost", outpost_path, is_outpost=True)
    total_kb += kb
    print(f"VERIFIED {outpost_path.name:<42} tris={tris:5d}  {kb:4d} KB")
    print(f"All 19 buildings complete | total={total_kb} KB ({total_kb/1024:.2f} MB)")


if __name__ == "__main__":
    main()
