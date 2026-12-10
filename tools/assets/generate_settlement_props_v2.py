"""Generate all 30 Prehistoric / Tribal V2 settlement props under
assets/models/environment/settlement/*.glb with BVHTree Vertex-AO (COLOR_0)
and zero embedded textures.

Run via Blender 4.5 LTS:
  blender.exe --background --python tools/assets/generate_settlement_props_v2.py [-- slug ...]
"""

from __future__ import annotations

import math
import random
import struct
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import prehistoric_arch_v2 as arch

REPO_ROOT = HERE.parent.parent
OUT_DIR = REPO_ROOT / "assets" / "models" / "environment" / "settlement"


def _add_pole_rack(cm: arch.CampMesh, width: float, depth: float, height: float, mat: str = "frame", seed: int = 10) -> None:
    hx = width * 0.5
    hy = depth * 0.5
    for sx in (-hx, hx):
        cm.knapped_stone((sx, -hy, 0.05), (0.11, 0.10, 0.08), "stone_dark", seed=seed + int(sx * 10))
        cm.knapped_stone((sx, hy, 0.05), (0.11, 0.10, 0.08), "stone_dark", seed=seed + int(sx * 20))
        cm.gnarled_pole((sx, -hy, 0.0), (sx * 0.92, 0.0, height), 0.042, 0.032, mat, seed=seed + 1)
        cm.gnarled_pole((sx, hy, 0.0), (sx * 0.92, 0.0, height), 0.042, 0.032, mat, seed=seed + 2)
        cm.lashing_collar((sx * 0.92, 0.0, height * 0.95), (1, 0, 0), 0.055, 0.07, "lash")
    cm.gnarled_pole((-hx * 1.12, 0.0, height), (hx * 1.12, 0.0, height), 0.036, 0.032, "bark", seed=seed + 5)


def prop_roast_spit(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    cm.knapped_stone((0.0, 0.0, 0.02), (0.60, 0.44, 0.07), "earth", seed=500, flat_top=True)
    for i in range(8):
        a = i * math.tau / 8
        cm.knapped_stone((math.cos(a) * 0.54, math.sin(a) * 0.38, 0.08), (0.15, 0.12, 0.11), "stone" if i % 2 else "stone_dark", rot_z=a, seed=510 + i)
    for i in range(4):
        cm.knapped_stone(((i - 1.5) * 0.15, (i % 2 - 0.5) * 0.08, 0.08), (0.12, 0.10, 0.065), "ember", seed=520 + i)
    for sx in (-0.68, 0.68):
        cm.gnarled_pole((sx, 0.0, 0.0), (sx, 0.0, 0.60), 0.052, 0.042, "frame", seed=530 + int(sx * 10))
        cm.gnarled_pole((sx, 0.0, 0.54), (sx, -0.13, 0.78), 0.032, 0.018, "bone", segs=4, steps=2)
        cm.gnarled_pole((sx, 0.0, 0.54), (sx, 0.13, 0.78), 0.032, 0.018, "bone", segs=4, steps=2)
        cm.lashing_collar((sx, 0.0, 0.56), (0, 0, 1), 0.058, 0.08, "lash")
    cm.gnarled_pole((-0.84, 0.0, 0.64), (0.90, 0.0, 0.64), 0.028, 0.024, "bark", seed=540)
    cm.gnarled_pole((0.88, 0.0, 0.64), (0.90, 0.16, 0.48), 0.022, 0.018, "frame", segs=4, steps=2)
    rings = []
    for x, r in [(-0.38, 0.09), (-0.22, 0.19), (0.0, 0.24), (0.20, 0.21), (0.38, 0.12)]:
        rings.append([(x, math.cos(j * math.tau / 7) * r, 0.64 + math.sin(j * math.tau / 7) * r * 0.88) for j in range(7)])
    cm.loft(rings, "meat", cap_bot=True, cap_top=True)
    cm.gnarled_pole((-0.52, 0.0, 0.64), (-0.36, 0.0, 0.64), 0.040, 0.030, "bone", segs=5, steps=2)
    cm.gnarled_pole((0.36, 0.0, 0.64), (0.52, 0.0, 0.64), 0.030, 0.042, "bone", segs=5, steps=2)
    cm.slab((0.0, -0.54, 0.04), (0.50, 0.26, 0.055), "bark", rot=(0, 0, 0.14), seed=550)
    return cm


def prop_band_hearth(mats: dict) -> arch.CampMesh:
    """Job 12 Wild Bands camp fire: a round stone ring, a tepee of charred logs, low flames, two sitting logs."""
    cm = arch.CampMesh(mats)
    cm.knapped_stone((0.0, 0.0, 0.015), (0.62, 0.62, 0.05), "earth", seed=1200, flat_top=True)
    for i in range(9):
        a = i * math.tau / 9
        cm.knapped_stone((math.cos(a) * 0.50, math.sin(a) * 0.50, 0.07), (0.14, 0.12, 0.10),
                         "stone" if i % 3 else "stone_dark", rot_z=a, seed=1210 + i)
    for i in range(5):
        a = i * math.tau / 5 + 0.3
        cm.knapped_stone((math.cos(a) * 0.16, math.sin(a) * 0.16, 0.05), (0.10, 0.08, 0.05), "ember", seed=1220 + i)
    for i in range(5):
        a = i * math.tau / 5
        cm.gnarled_pole((math.cos(a) * 0.36, math.sin(a) * 0.36, 0.03), (math.cos(a) * 0.04, math.sin(a) * 0.04, 0.46),
                        0.040, 0.026, "char", seed=1230 + i, segs=5, steps=2)
    for i, (r, h, a0) in enumerate([(0.13, 0.42, 0.0), (0.09, 0.30, 2.1), (0.08, 0.26, 4.2)]):
        ox, oy = math.cos(a0) * 0.06 * (i > 0), math.sin(a0) * 0.06 * (i > 0)
        rings = []
        for k, (t, s) in enumerate([(0.0, 1.0), (0.45, 0.72), (0.80, 0.34), (1.0, 0.04)]):
            rings.append([(ox + math.cos(j * math.tau / 6 + k * 0.4) * r * s,
                           oy + math.sin(j * math.tau / 6 + k * 0.4) * r * s, 0.06 + t * h) for j in range(6)])
        cm.loft(rings, "flame", cap_bot=True, cap_top=False)
    for sx, rot in ((-1.15, 0.25), (1.10, -0.35)):
        cm.gnarled_pole((sx, -0.55, 0.13), (sx + 0.10, 0.55, 0.13), 0.13, 0.12, "bark", seed=1240 + int(sx * 10), segs=6, steps=3)
    return cm


def prop_bake_oven(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    rng = random.Random(601)
    for i in range(10):
        a = i * math.tau / 10
        r = 0.60 + rng.uniform(-0.04, 0.04)
        cm.knapped_stone((math.cos(a) * r, math.sin(a) * r, 0.14), (0.25, 0.20, 0.19), "stone" if i % 2 else "stone_dark", rot_z=a, seed=610 + i)
    cm.knapped_stone((0.0, -0.68, 0.06), (0.40, 0.24, 0.09), "stone", seed=620, flat_top=True)
    door_gap = (-math.pi * 0.5 - 0.52, -math.pi * 0.5 + 0.52)
    cm.thatch_cone_tier(0.20, 0.70, 0.64, 0.50, "clay", "ochre", segs=10, thickness=0.10, gap_ang=door_gap, fringe_drop=0.01, seed=630)
    cm.thatch_cone_tier(0.54, 0.66, 0.58, 0.53, "ochre", "trim", segs=10, thickness=0.03, gap_ang=door_gap, fringe_drop=0.01, seed=635)
    cap = [[(math.cos(j * math.tau / 8) * rr, math.sin(j * math.tau / 8) * rr, dz) for j in range(8)] for dz, rr in [(0.66, 0.50), (0.86, 0.36), (1.06, 0.16)]]
    cm.loft(cap, "clay")
    cm.gnarled_pole((0.0, 0.18, 0.94), (0.03, 0.25, 1.28), 0.13, 0.10, "clay", segs=6, steps=3, seed=640)
    cm.knapped_stone((0.0, -0.10, 0.22), (0.44, 0.40, 0.11), "stone_dark", seed=645, flat_top=True)
    for ex, ey in [(-0.10, -0.22), (0.09, -0.18)]:
        cm.knapped_stone((ex, ey, 0.26), (0.11, 0.10, 0.065), "ember", seed=650)
    cm.knapped_stone((0.0, -0.54, 0.66), (0.32, 0.16, 0.12), "stone", seed=665, flat_top=True)
    cm.gnarled_pole((-0.62, -0.28, 0.04), (-0.50, -0.18, 0.98), 0.022, 0.018, "frame", segs=4, steps=2)
    cm.slab((-0.59, -0.25, 0.20), (0.22, 0.04, 0.26), "bark", rot=(0.14, 0, -0.32), seed=670)
    return cm


def prop_stilt_granary(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for i, (sx, sy) in enumerate([(-0.44, -0.42), (0.44, -0.42), (0.44, 0.42), (-0.44, 0.42)]):
        cm.knapped_stone((sx, sy, 0.07), (0.16, 0.15, 0.11), "stone_dark", rot_z=i * 0.7, seed=800 + i)
        cm.gnarled_pole((sx, sy, 0.0), (sx * 0.92, sy * 0.92, 0.78), 0.062, 0.052, "frame", seed=810 + i)
        cm.knapped_stone((sx * 0.93, sy * 0.93, 0.58), (0.18, 0.18, 0.042), "stone", seed=820 + i, flat_top=True)
        cm.lashing_collar((sx * 0.94, sy * 0.94, 0.49), (0, 0, 1), 0.068, 0.07, "lash")
    cm.slab((0.0, 0.0, 0.82), (1.18, 1.08, 0.065), "bark", seed=835)
    basket = [[(math.cos(j * math.tau / 10) * rr, math.sin(j * math.tau / 10) * rr, z) for j in range(10)] for z, rr in [(0.86, 0.44), (1.08, 0.56), (1.30, 0.54), (1.46, 0.42)]]
    cm.loft(basket, "cover")
    cm.thatch_cone_tier(1.16, 1.30, 0.58, 0.56, "trim", "ochre", segs=10, thickness=0.03, fringe_drop=0.01, seed=840)
    cm.slab((0.0, -0.52, 1.16), (0.30, 0.07, 0.30), "hide_dark", rot=(0.06, 0, 0), seed=845)
    cm.thatch_cone_tier(1.36, 1.96, 0.82, 0.22, "cover", "fray", segs=11, thickness=0.07, fringe_drop=0.13, seed=850)
    cm.gnarled_pole((-0.30, 0.0, 1.82), (0.30, 0.0, 2.22), 0.030, 0.020, "frame", segs=4, steps=2)
    cm.gnarled_pole((0.30, 0.0, 1.82), (-0.30, 0.0, 2.22), 0.030, 0.020, "frame", segs=4, steps=2)
    cm.gnarled_pole((-0.12, -0.82, 0.0), (-0.11, -0.50, 0.90), 0.038, 0.032, "bark", segs=4, steps=2)
    cm.gnarled_pole((0.12, -0.82, 0.0), (0.11, -0.50, 0.90), 0.038, 0.032, "bark", segs=4, steps=2)
    for k in range(3):
        u = (k + 0.7) / 3.4
        cm.gnarled_pole((-0.14, -0.82 + 0.32 * u, 0.90 * u), (0.14, -0.82 + 0.32 * u, 0.90 * u), 0.020, 0.020, "lash", segs=4, steps=2)
    return cm


def prop_feast_table(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.64, 0.64):
        cm.knapped_stone((sx, 0.0, 0.07), (0.18, 0.26, 0.12), "stone_dark", seed=100 + int(sx * 10))
        cm.gnarled_pole((sx, -0.26, 0.05), (sx, -0.22, 0.56), 0.068, 0.058, "frame", seed=110)
        cm.gnarled_pole((sx, 0.26, 0.05), (sx, 0.22, 0.56), 0.068, 0.058, "frame", seed=111)
        cm.lashing_collar((sx, 0.0, 0.52), (0, 1, 0), 0.065, 0.44, "lash")
    cm.slab((0.0, -0.16, 0.59), (1.68, 0.30, 0.075), "bark", seed=120)
    cm.slab((0.0, 0.16, 0.59), (1.66, 0.30, 0.075), "bark", seed=121)
    # Stone bowls & carved roast slab on top
    cm.knapped_stone((-0.42, 0.02, 0.66), (0.16, 0.15, 0.07), "clay", seed=125, flat_top=True)
    cm.knapped_stone((0.36, -0.04, 0.67), (0.19, 0.14, 0.08), "meat", seed=126)
    cm.slab((0.0, 0.0, 0.64), (0.36, 0.24, 0.03), "trim", seed=127)
    return cm


def prop_feast_bench(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.58, 0.58):
        cm.knapped_stone((sx, 0.0, 0.10), (0.14, 0.22, 0.14), "stone_dark", seed=140 + int(sx * 10))
        cm.lashing_collar((sx, 0.0, 0.26), (0, 1, 0), 0.06, 0.24, "lash")
    cm.slab((0.0, 0.0, 0.31), (1.52, 0.34, 0.09), "bark", seed=145)
    cm.slab((0.12, 0.0, 0.37), (0.58, 0.30, 0.035), "hide", rot=(0, 0, 0.05), seed=146)
    return cm


def prop_shelter_leanto(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.88, 0.88):
        cm.knapped_stone((sx, -0.58, 0.08), (0.18, 0.16, 0.12), "stone", seed=200)
        cm.knapped_stone((sx, 0.56, 0.09), (0.20, 0.18, 0.14), "stone_dark", seed=201)
        cm.gnarled_pole((sx, -0.56, 0.0), (sx * 0.94, -0.52, 1.32), 0.065, 0.048, "frame", seed=205)
        cm.gnarled_pole((sx * 0.94, -0.52, 1.30), (sx, 0.62, 0.12), 0.055, 0.045, "frame", seed=206)
        cm.lashing_collar((sx * 0.94, -0.52, 1.28), (1, 0, 0), 0.08, 0.10, "lash")
    cm.gnarled_pole((-1.02, -0.52, 1.30), (1.02, -0.52, 1.30), 0.055, 0.052, "bark", seed=209)
    cm.slab((0.0, 0.04, 0.78), (2.06, 1.46, 0.09), "cover", rot=(0.74, 0, 0), seed=212)
    cm.slab((0.0, 0.02, 0.85), (1.65, 0.95, 0.06), "hide", rot=(0.74, 0, 0), seed=213)
    cm.slab((0.0, -0.56, 1.12), (0.52, 0.05, 0.22), "trim", rot=(0.15, 0, 0), seed=214)
    return cm


def prop_shelter_windbreak(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for i in range(5):
        a = -0.95 + i * 0.475
        px, py = math.sin(a) * 1.05, math.cos(a) * 0.62 - 0.35
        cm.knapped_stone((px, py, 0.08), (0.17, 0.16, 0.12), "stone" if i % 2 else "stone_dark", seed=230 + i)
        cm.gnarled_pole((px, py, 0.0), (px * 1.04, py * 1.04, 1.18 + (i % 2) * 0.12), 0.052, 0.036, "frame", seed=235 + i)
    cm.lashing_collar((math.sin(-0.95) * 1.05, math.cos(-0.95) * 0.62 - 0.35, 1.08), (0, 0, 1), 0.065, 0.09, "lash")
    cm.curved_horn((0.0, 0.28, 1.16), (-0.4, 0.2, 0.6), (0, 0, 1), 0.38, 0.036, 0.01, "bone", tines=0)
    cm.curved_horn((0.0, 0.28, 1.16), (0.4, 0.2, 0.6), (0, 0, 1), 0.38, 0.036, 0.01, "bone", tines=0)
    outer, inner = [], []
    for z in (0.14, 0.62, 1.08):
        ro_ring, ri_ring = [], []
        for i in range(7):
            a = -0.95 + i * (1.90 / 6.0)
            x, y = math.sin(a) * 1.05, math.cos(a) * 0.62 - 0.35
            ro_ring.append((x, y + 0.04, z))
            ri_ring.append((x, y - 0.04, z))
        outer.append(ro_ring); inner.append(ri_ring)
    cm.solid_shell(outer, inner, "hide", cap_rims=True, closed_ring=False)
    cm.slab((0.0, 0.26, 0.78), (0.85, 0.09, 0.20), "ochre", seed=245)
    cm.slab((0.0, 0.27, 0.45), (0.70, 0.09, 0.16), "trim", seed=246)
    return cm


def prop_clothesline(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.92, 0.92):
        cm.knapped_stone((sx, 0.0, 0.07), (0.18, 0.16, 0.11), "stone_dark", seed=260 + int(sx * 10))
        cm.gnarled_pole((sx, 0.0, 0.0), (sx * 0.98, 0.0, 1.38), 0.055, 0.040, "frame", seed=265)
        cm.gnarled_pole((sx, 0.0, 1.18), (sx * 1.08, 0.12, 1.48), 0.032, 0.018, "bone", segs=4, steps=2)
        cm.lashing_collar((sx, 0.0, 1.24), (0, 0, 1), 0.062, 0.09, "lash")
    # Sagging sinew cord + hanging tanned pelts & trim cloth
    prev = (-0.92, 0.0, 1.24)
    for k in range(1, 7):
        u = k / 6.0
        cur = (-0.92 + 1.84 * u, 0.0, 1.24 - 0.16 * math.sin(u * math.pi))
        cm.gnarled_pole(prev, cur, 0.014, 0.014, "lash", segs=4, steps=1, bend=0.0)
        prev = cur
    for px, h, mat in [(-0.48, 0.56, "hide"), (0.0, 0.62, "trim"), (0.48, 0.52, "ochre")]:
        cm.slab((px, 0.02, 1.12 - h * 0.45), (0.34, 0.05, h), mat, rot=(0.06, 0, (px * 0.1)), taper=0.14, seed=270)
    return cm


def prop_crop_scarecrow(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for i in range(5):
        a = i * math.tau / 5
        cm.knapped_stone((math.cos(a) * 0.22, math.sin(a) * 0.22, 0.06), (0.14, 0.12, 0.10), "stone", rot_z=a, seed=280 + i)
    cm.gnarled_pole((0.0, 0.0, 0.0), (0.03, 0.0, 1.56), 0.055, 0.038, "frame", bend=0.04, seed=285)
    cm.gnarled_pole((-0.56, 0.0, 1.18), (0.56, 0.0, 1.22), 0.034, 0.030, "bark", bend=0.02, seed=286)
    cm.lashing_collar((0.02, 0.0, 1.20), (0, 0, 1), 0.065, 0.10, "lash")
    cm.slab((0.02, 0.0, 0.96), (0.38, 0.20, 0.54), "hide", taper=0.22, seed=288)
    cm.slab((0.02, -0.09, 0.94), (0.28, 0.05, 0.36), "trim", taper=0.18, seed=289)
    cm.knapped_stone((0.03, -0.02, 1.48), (0.15, 0.16, 0.17), "bone", seed=290)
    cm.curved_horn((-0.07, 0.0, 1.54), (-0.7, -0.1, 0.4), (0, 0, 1), 0.32, 0.032, 0.01, "bone", tines=0)
    cm.curved_horn((0.13, 0.0, 1.54), (0.7, -0.1, 0.4), (0, 0, 1), 0.32, 0.032, 0.01, "bone", tines=0)
    for sx in (-0.42, 0.42):
        cm.slab((sx, 0.0, 1.02), (0.10, 0.04, 0.34), "fray", taper=0.2, seed=292)
    return cm


def prop_wattle_hurdle(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.86, 0.0, 0.86):
        cm.knapped_stone((sx, 0.0, 0.06), (0.15, 0.14, 0.09), "stone_dark", seed=300 + int(sx * 10))
        cm.gnarled_pole((sx, 0.0, 0.0), (sx, 0.0, 0.96 + (0.08 if sx == 0 else 0)), 0.048, 0.032, "frame", seed=305)
        cm.lashing_collar((sx, 0.0, 0.78), (0, 0, 1), 0.052, 0.07, "lash")
    for hz in (0.22, 0.44, 0.66, 0.82):
        cm.gnarled_pole((-0.94, 0.03 if int(hz * 10) % 2 else -0.03, hz), (0.94, -0.03 if int(hz * 10) % 2 else 0.03, hz), 0.028, 0.026, "bark", seed=310 + int(hz * 10))
    cm.slab((0.0, 0.0, 0.50), (1.72, 0.05, 0.48), "cover", seed=318)
    return cm


def prop_beehive_row(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    cm.slab((0.0, 0.0, 0.30), (1.88, 0.44, 0.07), "bark", seed=320)
    for sx in (-0.72, 0.72):
        cm.knapped_stone((sx, 0.0, 0.07), (0.16, 0.22, 0.12), "stone_dark", seed=321)
        cm.gnarled_pole((sx, -0.18, 0.02), (sx, -0.18, 0.32), 0.05, 0.045, "frame")
        cm.gnarled_pole((sx, 0.18, 0.02), (sx, 0.18, 0.32), 0.05, 0.045, "frame")
    for hx in (-0.60, 0.0, 0.60):
        rings = [[(hx + math.cos(j * math.tau / 8) * rr, math.sin(j * math.tau / 8) * rr, z) for j in range(8)] for z, rr in [(0.34, 0.18), (0.50, 0.22), (0.68, 0.18), (0.82, 0.09)]]
        cm.loft(rings, "cover")
        cm.thatch_cone_tier(0.68, 0.88, 0.23, 0.07, "fray", "fray", segs=8, thickness=0.04, fringe_drop=0.05, seed=325)
        cm.slab((hx, -0.19, 0.44), (0.08, 0.04, 0.08), "hide_dark", seed=328)
    return cm


def prop_honey_rack(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    _add_pole_rack(cm, 1.15, 0.62, 1.24, "frame", seed=340)
    for hx in (-0.30, 0.30):
        cm.gnarled_pole((hx, 0.0, 1.22), (hx, 0.0, 0.84), 0.015, 0.015, "lash", segs=4, steps=2)
        cm.slab((hx, 0.0, 0.70), (0.34, 0.07, 0.32), "bark", seed=345)
        cm.slab((hx, 0.0, 0.70), (0.26, 0.09, 0.24), "honey", seed=346)
    cm.slab((0.0, -0.18, 0.10), (0.48, 0.26, 0.14), "clay", seed=348)
    cm.slab((0.0, -0.18, 0.18), (0.36, 0.18, 0.04), "honey", seed=349)
    return cm


def _trough_body(cm: arch.CampMesh, width: float, depth: float, z_top: float, seed: int) -> None:
    """Hollowed split-log trough: open cavity rim sits near z_top (~0.36..0.40)."""
    hx, hy = width * 0.5, depth * 0.5
    for sx in (-hx * 0.75, hx * 0.75):
        cm.knapped_stone((sx, 0.0, 0.06), (0.14, hy * 1.1, 0.08), "stone_dark", seed=seed + int(sx * 10))
        cm.gnarled_pole((sx, -hy * 0.85, 0.04), (sx, -hy * 0.65, z_top - 0.10), 0.048, 0.042, "frame")
        cm.gnarled_pole((sx, hy * 0.85, 0.04), (sx, hy * 0.65, z_top - 0.10), 0.048, 0.042, "frame")
        cm.lashing_collar((sx, 0.0, z_top - 0.10), (0, 1, 0), 0.055, depth * 0.9, "lash")
    # Solid bottom floor + 4 thick timber trough walls
    cm.slab((0.0, 0.0, z_top - 0.12), (width, depth, 0.07), "frame", seed=seed + 2)
    cm.slab((0.0, -hy + 0.035, z_top - 0.02), (width, 0.07, 0.16), "bark", seed=seed + 3)
    cm.slab((0.0, hy - 0.035, z_top - 0.02), (width, 0.07, 0.16), "bark", seed=seed + 4)
    cm.slab((-hx + 0.045, 0.0, z_top - 0.02), (0.09, depth - 0.06, 0.16), "frame", seed=seed + 5)
    cm.slab((hx - 0.045, 0.0, z_top - 0.02), (0.09, depth - 0.06, 0.16), "frame", seed=seed + 6)


def prop_pen_feed_trough(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    _trough_body(cm, 1.08, 0.44, 0.41, seed=360)
    return cm


def prop_feed_trough(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    _trough_body(cm, 1.04, 0.42, 0.41, seed=370)
    cm.lashing_collar((-0.52, 0.0, 0.36), (0, 0, 1), 0.10, 0.12, "trim")
    return cm


def prop_pen_water_bucket(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    # Hollow open cylinder bucket (outer r=0.19, inner r=0.15, z=0..0.28) surrounding water disk at y=0.21 r=0.14
    outer = [[(math.cos(j * math.tau / 10) * rr, math.sin(j * math.tau / 10) * rr, z) for j in range(10)] for z, rr in [(0.0, 0.15), (0.14, 0.175), (0.28, 0.195)]]
    inner = [[(math.cos(j * math.tau / 10) * rr, math.sin(j * math.tau / 10) * rr, z) for j in range(10)] for z, rr in [(0.05, 0.125), (0.15, 0.145), (0.28, 0.155)]]
    cm.solid_shell(outer, inner, "bark", cap_rims=True)
    cm.slab((0.0, 0.0, 0.025), (0.26, 0.26, 0.05), "frame", seed=380)
    cm.thatch_cone_tier(0.16, 0.23, 0.19, 0.195, "lash", "lash", segs=10, thickness=0.025, fringe_drop=0.01, seed=382)
    cm.gnarled_pole((-0.18, 0.0, 0.26), (0.0, 0.0, 0.42), 0.016, 0.016, "lash", segs=4, steps=2)
    cm.gnarled_pole((0.18, 0.0, 0.26), (0.0, 0.0, 0.42), 0.016, 0.016, "lash", segs=4, steps=2)
    return cm


def prop_bowyer_bench(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.56, 0.56):
        cm.knapped_stone((sx, 0.0, 0.06), (0.15, 0.20, 0.10), "stone_dark", seed=390)
        cm.gnarled_pole((sx, -0.18, 0.04), (sx, 0.0, 0.46), 0.048, 0.040, "frame")
        cm.gnarled_pole((sx, 0.18, 0.04), (sx, 0.0, 0.46), 0.048, 0.040, "frame")
    cm.slab((0.0, 0.0, 0.49), (1.46, 0.36, 0.09), "bark", seed=395)
    # Bent bow stave clamped across bench pegs + sinew coil
    cm.curved_horn((-0.52, -0.04, 0.56), (1.0, 0.28, 0.0), (0, -1, 0), 1.04, 0.024, 0.014, "frame", tines=0)
    cm.lashing_collar((0.40, 0.06, 0.55), (0, 0, 1), 0.06, 0.04, "lash")
    return cm


def prop_bow_rack(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    _add_pole_rack(cm, 1.02, 0.55, 1.24, "frame", seed=410)
    cm.curved_horn((-0.44, 0.0, 1.24), (-0.4, 0, 0.7), (0, 0, 1), 0.28, 0.028, 0.01, "bone", tines=0)
    cm.curved_horn((0.44, 0.0, 1.24), (0.4, 0, 0.7), (0, 0, 1), 0.28, 0.028, 0.01, "bone", tines=0)
    for bx in (-0.28, 0.0, 0.28):
        cm.curved_horn((bx, 0.02, 0.22), (0, 0.12, 1.0), (0, -1, 0), 1.04, 0.022, 0.012, "bark", tines=0)
        cm.gnarled_pole((bx, -0.09, 0.24), (bx, -0.09, 1.16), 0.008, 0.008, "lash", segs=4, steps=1)
    return cm


def prop_fletcher_bench(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.54, 0.54):
        cm.knapped_stone((sx, 0.0, 0.06), (0.14, 0.20, 0.09), "stone", seed=420)
        cm.gnarled_pole((sx, -0.18, 0.04), (sx, -0.18, 0.54), 0.046, 0.040, "frame")
        cm.gnarled_pole((sx, 0.18, 0.04), (sx, 0.18, 0.54), 0.046, 0.040, "frame")
    cm.slab((0.0, 0.0, 0.58), (1.38, 0.52, 0.075), "bark", seed=424)
    # Arrow shafts + flint head tray + feather bundle
    for k in range(4):
        cm.gnarled_pole((-0.48, -0.10 + k * 0.06, 0.635), (0.28, -0.08 + k * 0.06, 0.635), 0.012, 0.010, "lash", segs=4, steps=1)
    cm.knapped_stone((0.40, 0.06, 0.65), (0.16, 0.15, 0.05), "stone_dark", seed=426, flat_top=True)
    cm.slab((-0.36, 0.12, 0.65), (0.20, 0.10, 0.06), "bone", seed=427)
    return cm


def prop_arrow_rack(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.36, 0.36):
        cm.knapped_stone((sx, 0.0, 0.07), (0.15, 0.16, 0.11), "stone_dark", seed=440)
        cm.gnarled_pole((sx, -0.16, 0.02), (sx * 0.92, 0.0, 0.96), 0.042, 0.032, "frame")
        cm.gnarled_pole((sx, 0.16, 0.02), (sx * 0.92, 0.0, 0.96), 0.042, 0.032, "frame")
    cm.gnarled_pole((-0.44, 0.0, 0.88), (0.44, 0.0, 0.88), 0.032, 0.030, "bark")
    cm.gnarled_pole((-0.44, 0.0, 0.42), (0.44, 0.0, 0.42), 0.032, 0.030, "bark")
    for ax in (-0.22, -0.07, 0.08, 0.22):
        cm.gnarled_pole((ax, 0.06, 0.10), (ax, -0.04, 1.06), 0.014, 0.011, "lash", segs=4, steps=1)
        cm.knapped_stone((ax, -0.04, 1.08), (0.028, 0.018, 0.055), "bone", seed=445)
    return cm


def prop_paint_table(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-0.48, 0.48):
        cm.knapped_stone((sx, 0.0, 0.24), (0.19, 0.24, 0.26), "stone_dark", seed=460 + int(sx * 10))
    cm.slab((0.0, 0.0, 0.54), (1.32, 0.56, 0.08), "stone", seed=465)
    # 3 mortar bowls of red ochre, bone chalk, and gold pigment
    for bx, bmat in [(-0.36, "ochre"), (0.0, "bone"), (0.36, "trim")]:
        cm.knapped_stone((bx, 0.0, 0.62), (0.14, 0.14, 0.06), "clay", seed=468, flat_top=True)
        cm.knapped_stone((bx, 0.0, 0.66), (0.09, 0.09, 0.03), bmat, seed=469, flat_top=True)
    return cm


def prop_pattern_board(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    cm.knapped_stone((-0.44, 0.0, 0.07), (0.16, 0.16, 0.10), "stone_dark", seed=480)
    cm.knapped_stone((0.44, 0.0, 0.07), (0.16, 0.16, 0.10), "stone_dark", seed=481)
    cm.gnarled_pole((-0.42, 0.06, 0.0), (-0.36, -0.10, 1.32), 0.044, 0.034, "frame")
    cm.gnarled_pole((0.42, 0.06, 0.0), (0.36, -0.10, 1.32), 0.044, 0.034, "frame")
    cm.gnarled_pole((0.0, 0.42, 0.0), (0.0, -0.06, 1.24), 0.040, 0.032, "bark")
    cm.slab((0.0, -0.08, 0.78), (0.86, 0.05, 0.76), "hide", rot=(-0.14, 0, 0), seed=484)
    cm.slab((0.0, -0.11, 0.88), (0.64, 0.03, 0.18), "ochre", rot=(-0.14, 0, 0), seed=485)
    cm.slab((0.0, -0.10, 0.64), (0.58, 0.03, 0.16), "trim", rot=(-0.14, 0, 0), seed=486)
    return cm


def prop_tattoo_kit(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    cm.slab((0.0, 0.0, 0.025), (0.72, 0.56, 0.045), "cover", rot=(0, 0, 0.08), seed=500)
    cm.knapped_stone((-0.16, -0.08, 0.08), (0.14, 0.13, 0.06), "stone_dark", seed=502, flat_top=True)
    cm.knapped_stone((-0.16, -0.08, 0.11), (0.08, 0.08, 0.025), "char", seed=503, flat_top=True)
    cm.knapped_stone((0.18, 0.10, 0.08), (0.12, 0.11, 0.055), "ochre", seed=504)
    for k in range(3):
        cm.gnarled_pole((0.08 + k * 0.07, -0.14, 0.06), (0.08 + k * 0.07, 0.06, 0.07), 0.012, 0.007, "bone", segs=4, steps=1)
    cm.slab((-0.14, 0.14, 0.07), (0.16, 0.12, 0.06), "hide", seed=506)
    return cm


def prop_practice_mask(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for i in range(4):
        a = i * math.tau / 4
        cm.knapped_stone((math.cos(a) * 0.22, math.sin(a) * 0.22, 0.07), (0.15, 0.14, 0.10), "stone_dark", rot_z=a, seed=520 + i)
    cm.gnarled_pole((0.0, 0.0, 0.0), (0.0, 0.0, 1.48), 0.058, 0.042, "frame", seed=525)
    cm.lashing_collar((0.0, 0.0, 1.02), (0, 0, 1), 0.07, 0.10, "trim")
    cm.slab((0.0, -0.08, 1.24), (0.34, 0.10, 0.44), "bone", taper=0.18, seed=528)
    cm.slab((0.0, -0.12, 1.28), (0.26, 0.04, 0.12), "ochre", seed=529)
    cm.curved_horn((-0.12, -0.06, 1.38), (-0.7, -0.15, 0.55), (0, 0, 1), 0.34, 0.032, 0.01, "bone", tines=0)
    cm.curved_horn((0.12, -0.06, 1.38), (0.7, -0.15, 0.55), (0, 0, 1), 0.34, 0.032, 0.01, "bone", tines=0)
    return cm


def prop_outpost_gate(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx in (-1.35, 1.35):
        cm.knapped_stone((sx, 0.0, 0.14), (0.36, 0.32, 0.22), "stone" if sx > 0 else "stone_dark", seed=540 + int(sx * 10))
        cm.gnarled_pole((sx, 0.0, 0.0), (sx, 0.0, 1.72), 0.10, 0.078, "frame", seed=542)
        cm.lashing_collar((sx, 0.0, 1.44), (0, 0, 1), 0.11, 0.14, "trim")
        cm.curved_horn((sx, 0.0, 1.62), (-sx * 0.25, -0.2, 0.7), (0, 0, 1), 0.48, 0.048, 0.012, "bone", tines=0)
    cm.gnarled_pole((-1.55, 0.0, 1.56), (1.55, 0.0, 1.56), 0.075, 0.075, "bark", seed=545)
    cm.slab((0.0, -0.08, 1.38), (0.85, 0.05, 0.24), "trim", seed=546)
    return cm


def prop_outpost_platform(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for sx, sy in [(-0.82, -0.62), (0.82, -0.62), (0.82, 0.62), (-0.82, 0.62)]:
        cm.knapped_stone((sx, sy, 0.08), (0.18, 0.18, 0.12), "stone_dark", seed=560)
        cm.gnarled_pole((sx, sy, 0.0), (sx, sy, 0.56), 0.068, 0.058, "frame")
        cm.lashing_collar((sx, sy, 0.46), (0, 0, 1), 0.075, 0.08, "lash")
    cm.slab((0.0, 0.0, 0.56), (1.92, 1.48, 0.09), "bark", seed=565)
    cm.slab((0.0, -0.84, 0.26), (0.95, 0.34, 0.10), "frame", seed=566)
    return cm


def prop_outpost_brazier(mats: dict) -> arch.CampMesh:
    cm = arch.CampMesh(mats)
    for i in range(3):
        a = i * math.tau / 3 + 0.3
        cm.knapped_stone((math.cos(a) * 0.34, math.sin(a) * 0.34, 0.07), (0.14, 0.13, 0.10), "stone_dark", seed=580 + i)
        cm.gnarled_pole((math.cos(a) * 0.32, math.sin(a) * 0.32, 0.0), (math.cos(a) * 0.18, math.sin(a) * 0.18, 0.72), 0.048, 0.036, "frame", seed=584 + i)
    cm.lashing_collar((0.0, 0.0, 0.52), (0, 0, 1), 0.22, 0.07, "lash")
    bowl = [[(math.cos(j * math.tau / 8) * rr, math.sin(j * math.tau / 8) * rr, z) for j in range(8)] for z, rr in [(0.54, 0.18), (0.68, 0.34), (0.76, 0.36)]]
    cm.loft(bowl, "stone")
    cm.knapped_stone((0.0, 0.0, 0.78), (0.24, 0.24, 0.10), "ember", seed=588)
    cm.slab((0.0, 0.0, 0.90), (0.18, 0.16, 0.24), "flame", taper=0.75, seed=589)
    return cm


def prop_hide_tanning_frame(mats: dict) -> arch.CampMesh:
    """A-frame of lashed poles with a stretched hide pegged on thongs."""
    cm = arch.CampMesh(mats)
    w, h = 0.78, 1.62
    for sx in (-w, w):
        cm.knapped_stone((sx, 0.10, 0.07), (0.15, 0.13, 0.10), "stone_dark", seed=1000 + int(sx * 10))
        cm.gnarled_pole((sx, 0.24, 0.0), (sx * 0.96, -0.02, h), 0.050, 0.038, "frame", seed=1010 + int(sx * 10))
        cm.gnarled_pole((sx, -0.30, 0.0), (sx * 0.96, -0.02, h * 0.98), 0.040, 0.032, "bark", seed=1020 + int(sx * 10))
        cm.lashing_collar((sx * 0.96, -0.02, h * 0.94), (0, 1, 0), 0.058, 0.10, "lash")
    cm.gnarled_pole((-w * 1.10, -0.02, h * 0.96), (w * 1.10, -0.02, h * 0.96), 0.040, 0.036, "frame", seed=1030)
    cm.gnarled_pole((-w * 0.96, 0.17, 0.22), (w * 0.96, 0.17, 0.22), 0.034, 0.032, "bark", seed=1031)
    # Stretched hide: irregular pelt outline lofted as a thin double-sided sheet.
    rng = random.Random(1040)
    outline = []
    n = 14
    for j in range(n):
        a = j * math.tau / n
        r = 1.0 + rng.uniform(-0.10, 0.08) + (0.18 if j in (2, 5, 9, 12) else 0.0)  # leg lobes
        outline.append((math.cos(a) * 0.56 * r, math.sin(a) * 0.58 * r))
    zc, yc = 0.88, 0.07
    lean = 0.13  # hide leans back with the A-frame
    front = [(x, yc - 0.012 - z * lean, zc + z) for x, z in outline]
    back = [(x, yc + 0.012 - z * lean, zc + z) for x, z in outline]
    cm.loft([front, back], "hide", cap_bot=True, cap_top=True)
    # Thongs from hide rim to the frame, plus a few bone pegs.
    for j in (0, 3, 7, 10):
        x, z = outline[j]
        fx = (w * 0.95) if x > 0 else (-w * 0.95)
        if abs(x) < 0.25:
            fx, fz = x, (h * 0.95 if z > 0 else 0.22)
        else:
            fz = zc + z
        cm.gnarled_pole((x, yc - z * lean, zc + z), (fx, yc - z * lean * 0.6, fz), 0.010, 0.010, "lash", segs=4, steps=1, bend=0.0)
    # Painted ochre stripes lying flat on the hide's front face.
    tilt = math.atan(lean)
    for k, (dx, dz, sw) in enumerate([(0.0, 0.16, 0.36), (0.0, 0.0, 0.46), (0.0, -0.16, 0.36)]):
        cm.slab((dx, yc - 0.020 - dz * lean, zc + dz), (sw, 0.006, 0.045), "ochre", rot=(tilt, 0.0, 0.0), seed=1050 + k)
    cm.slab((0.0, yc - 0.022, zc), (0.05, 0.006, 0.40), "ochre", rot=(tilt, 0.0, 0.0), seed=1055)
    # Scraper and pelt pile at the foot.
    cm.knapped_stone((0.48, -0.52, 0.05), (0.09, 0.06, 0.035), "stone", seed=1060, flat_top=True)
    cm.gnarled_pole((0.48, -0.52, 0.06), (0.30, -0.62, 0.08), 0.022, 0.018, "bone", segs=4, steps=2)
    cm.knapped_stone((-0.42, -0.50, 0.06), (0.32, 0.24, 0.07), "hide_dark", seed=1070, flat_top=True)
    return cm


def prop_fish_drying_rack(mats: dict) -> arch.CampMesh:
    """Two forked posts, a ridge pole, and split fish hung on cords."""
    cm = arch.CampMesh(mats)
    half, h = 0.92, 1.30
    for sx in (-half, half):
        cm.knapped_stone((sx, 0.0, 0.07), (0.16, 0.15, 0.10), "stone_dark", seed=1100 + int(sx * 10))
        cm.gnarled_pole((sx, 0.0, 0.0), (sx, 0.0, h), 0.055, 0.045, "frame", seed=1110 + int(sx * 10))
        cm.gnarled_pole((sx, 0.0, h * 0.92), (sx, -0.14, h + 0.16), 0.034, 0.022, "frame", segs=4, steps=2)
        cm.gnarled_pole((sx, 0.0, h * 0.92), (sx, 0.14, h + 0.16), 0.034, 0.022, "frame", segs=4, steps=2)
        cm.lashing_collar((sx, 0.0, h * 0.96), (0, 0, 1), 0.060, 0.08, "lash")
    cm.gnarled_pole((-half * 1.14, 0.0, h + 0.04), (half * 1.14, 0.0, h + 0.04), 0.034, 0.030, "bark", seed=1120)
    rng = random.Random(1130)
    for k in range(6):
        x = -half * 0.78 + k * (half * 1.56 / 5) + rng.uniform(-0.04, 0.04)
        drop = 0.16 + rng.uniform(0.0, 0.10)
        top = h + 0.02
        cm.gnarled_pole((x, 0.0, top), (x, 0.0, top - drop), 0.008, 0.008, "lash", segs=4, steps=1, bend=0.0)
        # Split fish hung by the tail: V tail fin at the cord, body widening below.
        L = 0.42 + rng.uniform(-0.04, 0.05)
        body_mat = "meat" if k % 2 else "clay"
        cm.slab((x, 0.0, top - drop - 0.035), (0.13, 0.010, 0.07), body_mat, taper=-0.6, seed=1140 + k)
        z0 = top - drop - 0.06
        rings = []
        for s, (u, wv) in enumerate([(0.0, 0.03), (0.18, 0.10), (0.45, 0.12), (0.75, 0.07), (0.92, 0.025)]):
            z = z0 - u * L
            rings.append([(x + math.cos(a) * wv, math.sin(a) * 0.018, z) for a in (0, math.pi * 0.5, math.pi, math.pi * 1.5)])
        cm.loft(rings, body_mat)
        cm.knapped_stone((x + 0.035, -0.02, z0 - L * 0.80), (0.014, 0.010, 0.014), "hide_dark", seed=1170 + k)  # eye
    # Smoke pit beneath.
    for i in range(7):
        a = i * math.tau / 7
        cm.knapped_stone((math.cos(a) * 0.30, -0.42 + math.sin(a) * 0.22, 0.06), (0.10, 0.09, 0.08), "stone" if i % 2 else "stone_dark", rot_z=a, seed=1150 + i)
    for i in range(3):
        cm.knapped_stone(((i - 1) * 0.11, -0.42, 0.05), (0.08, 0.07, 0.04), "ember", seed=1160 + i)
    cm.knapped_stone((0.0, -0.42, 0.03), (0.26, 0.18, 0.03), "char", seed=1165, flat_top=True)
    return cm


def prop_grinding_quern(mats: dict) -> arch.CampMesh:
    """Saddle quern on a hide mat with a hand stone, grain basket and clay bowl."""
    cm = arch.CampMesh(mats)
    rng = random.Random(1200)
    mat = [(math.cos(j * math.tau / 12) * 0.62 * (1 + rng.uniform(-0.08, 0.06)),
            math.sin(j * math.tau / 12) * 0.44 * (1 + rng.uniform(-0.08, 0.06)), 0.0) for j in range(12)]
    cm.loft([[(x, y, 0.005) for x, y, _ in mat], [(x, y, 0.025) for x, y, _ in mat]], "hide")
    # Saddle quern: lofted slab with a dished top.
    ring_yz = []
    for x, top, wy in [(-0.34, 0.13, 0.17), (-0.20, 0.17, 0.21), (0.0, 0.14, 0.22), (0.20, 0.17, 0.21), (0.34, 0.12, 0.16)]:
        ring = []
        for k in range(8):
            a = k * math.tau / 8
            y = math.cos(a) * wy
            z = 0.03 + (math.sin(a) * 0.5 + 0.5) * top
            ring.append((x, y, z))
        ring_yz.append(ring)
    cm.loft(ring_yz, "stone")
    cm.knapped_stone((0.04, 0.0, 0.19), (0.11, 0.07, 0.045), "stone_dark", seed=1210)  # hand stone
    cm.knapped_stone((-0.20, 0.02, 0.165), (0.10, 0.07, 0.012), "bone", seed=1215, flat_top=True)  # meal dust
    # Woven grain basket.
    bk = [[(0.40 + math.cos(j * math.tau / 10) * rr, -0.24 + math.sin(j * math.tau / 10) * rr, z) for j in range(10)] for z, rr in [(0.02, 0.10), (0.10, 0.15), (0.20, 0.16)]]
    cm.loft(bk, "cover", cap_top=False)
    cm.knapped_stone((0.40, -0.24, 0.18), (0.13, 0.13, 0.04), "honey", seed=1220, flat_top=True)
    cm.lashing_collar((0.40, -0.24, 0.15), (0, 0, 1), 0.145, 0.03, "lash", segs=10)
    # Clay bowl.
    outer = [[(-0.42 + math.cos(j * math.tau / 10) * rr, 0.22 + math.sin(j * math.tau / 10) * rr, z) for j in range(10)] for z, rr in [(0.02, 0.06), (0.07, 0.11), (0.11, 0.12)]]
    inner = [[(-0.42 + math.cos(j * math.tau / 10) * rr, 0.22 + math.sin(j * math.tau / 10) * rr, z) for j in range(10)] for z, rr in [(0.04, 0.04), (0.08, 0.09), (0.11, 0.10)]]
    cm.solid_shell(outer, inner, "clay")
    cm.knapped_stone((-0.42, 0.22, 0.05), (0.07, 0.07, 0.02), "bone", seed=1230, flat_top=True)
    return cm


def prop_knapping_station(mats: dict) -> arch.CampMesh:
    """Anvil boulder, hammerstones, antler billet, flint cores and a debitage scatter."""
    cm = arch.CampMesh(mats)
    cm.knapped_stone((0.0, 0.0, 0.16), (0.34, 0.28, 0.20), "stone_dark", seed=1300, flat_top=True)
    cm.knapped_stone((0.0, 0.0, 0.32), (0.22, 0.18, 0.03), "stone", seed=1301, flat_top=True)
    cm.knapped_stone((-0.48, 0.20, 0.09), (0.20, 0.17, 0.11), "bark", seed=1305, flat_top=True)  # log seat
    cm.knapped_stone((0.05, 0.02, 0.37), (0.08, 0.06, 0.05), "char", seed=1310)  # flint core on anvil
    cm.knapped_stone((0.30, 0.22, 0.06), (0.07, 0.06, 0.055), "stone", seed=1311)  # hammerstone
    cm.knapped_stone((0.40, -0.10, 0.05), (0.06, 0.05, 0.045), "stone", seed=1312)
    cm.curved_horn((0.22, -0.32, 0.03), (1.0, 0.25, 0.08), (0.0, 0.0, 1.0), 0.34, 0.025, 0.012, "bone", tines=1, seed=1315)
    rng = random.Random(1320)
    for i in range(16):  # debitage flakes
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.30, 0.62)
        cm.knapped_stone((math.cos(a) * r, math.sin(a) * r, 0.012), (rng.uniform(0.02, 0.04), rng.uniform(0.015, 0.03), 0.01),
                         "char" if i % 3 else "stone", rot_z=a, seed=1330 + i, flat_top=True)
    # Finished blades on a hide scrap.
    cm.slab((-0.10, -0.40, 0.012), (0.30, 0.20, 0.015), "hide", rot=(0, 0, 0.3), seed=1350)
    for k in range(3):
        cm.slab((-0.18 + k * 0.08, -0.40, 0.03), (0.04, 0.14, 0.012), "char", rot=(0, 0, 0.3 + k * 0.1), taper=0.5, seed=1360 + k)
    return cm


PROP_BUILDERS = [
    ("arrow_rack", "ArrowRack", prop_arrow_rack),
    ("band_hearth", "BandHearth", prop_band_hearth),
    ("bake_oven", "BakeOven", prop_bake_oven),
    ("beehive_row", "BeehiveRow", prop_beehive_row),
    ("bow_rack", "BowRack", prop_bow_rack),
    ("bowyer_bench", "BowyerBench", prop_bowyer_bench),
    ("clothesline", "Clothesline", prop_clothesline),
    ("crop_scarecrow", "CropScarecrow", prop_crop_scarecrow),
    ("feast_bench", "FeastBench", prop_feast_bench),
    ("feast_table", "FeastTable", prop_feast_table),
    ("feed_trough", "FeedTrough", prop_feed_trough),
    ("fish_drying_rack", "FishDryingRack", prop_fish_drying_rack),
    ("fletcher_bench", "FletcherBench", prop_fletcher_bench),
    ("grinding_quern", "GrindingQuern", prop_grinding_quern),
    ("hide_tanning_frame", "HideTanningFrame", prop_hide_tanning_frame),
    ("honey_rack", "HoneyRack", prop_honey_rack),
    ("knapping_station", "KnappingStation", prop_knapping_station),
    ("outpost_brazier", "OutpostBrazier", prop_outpost_brazier),
    ("outpost_gate", "OutpostGate", prop_outpost_gate),
    ("outpost_platform", "OutpostPlatform", prop_outpost_platform),
    ("paint_table", "PaintTable", prop_paint_table),
    ("pattern_board", "PatternBoard", prop_pattern_board),
    ("pen_feed_trough", "PenFeedTrough", prop_pen_feed_trough),
    ("pen_water_bucket", "PenWaterBucket", prop_pen_water_bucket),
    ("practice_mask", "PracticeMask", prop_practice_mask),
    ("roast_spit", "RoastSpit", prop_roast_spit),
    ("shelter_leanto", "ShelterLeanto", prop_shelter_leanto),
    ("shelter_windbreak", "ShelterWindbreak", prop_shelter_windbreak),
    ("stilt_granary", "StiltGranary", prop_stilt_granary),
    ("tattoo_kit", "TattooKit", prop_tattoo_kit),
    ("wattle_hurdle", "WattleHurdle", prop_wattle_hurdle),
]


def verify_prop(path: Path) -> tuple[int, int]:
    raw = path.read_bytes()
    g = json.loads(raw[20 : 20 + struct.unpack("<I", raw[12:16])[0]])
    assert len(g.get("textures", [])) == 0, f"{path.name} has embedded textures!"
    tris = 0
    has_c = False
    for n in g.get("nodes", []):
        assert "Collider" not in n.get("name", ""), f"{path.name} has collider!"
    for m in g.get("meshes", []):
        for p in m.get("primitives", []):
            a = p.get("attributes", {})
            if "COLOR_0" in a:
                has_c = True
            tris += g["accessors"][p["indices"]]["count"] // 3 if "indices" in p else g["accessors"][a["POSITION"]]["count"] // 3
    assert has_c, f"{path.name} missing COLOR_0!"
    return tris, len(raw) // 1024


def main() -> None:
    # Optional slug filter after "--" regenerates only those props, leaving the rest byte-identical.
    only = set(sys.argv[sys.argv.index("--") + 1 :]) if "--" in sys.argv else set()
    unknown = only - {slug for slug, _, _ in PROP_BUILDERS}
    assert not unknown, f"Unknown prop slugs: {sorted(unknown)}"
    builders = [b for b in PROP_BUILDERS if not only or b[0] in only]
    total_kb = 0
    min_t, max_t = 99999, 0
    for slug, obj_name, fn in builders:
        arch.reset_scene()
        mats = arch.build_palette()
        cm = fn(mats)
        obj = cm.build_object(obj_name, max_ao_dist=0.75, ground_ao_height=0.22, ray_count=18)
        out_path = OUT_DIR / f"{slug}.glb"
        arch.export_glb([obj], out_path)
        tris, kb = verify_prop(out_path)
        total_kb += kb
        min_t = min(min_t, tris)
        max_t = max(max_t, tris)
    print(f"Exported & verified {len(builders)} settlement props | tris={min_t}..{max_t} | total={total_kb} KB ({total_kb/1024:.2f} MB)")


if __name__ == "__main__":
    main()
