"""
Christ Fallow - Shared Regional Fauna V2 Archetype & Animation Library
================================================================================
Provides clean, reusable Prehistoric V2 rig builders, anatomical sculpting
helpers, and 30 fps animation generators for the 160 Regional Fauna across
all 8 Crown Ridges regions:

  - Quadrupeds (cervids, equids, bovids, canids, felids, bears, sloths,
    glyptodonts, lagomorphs, rodents, hedgehogs)
  - Bipedal Dinosaurs / Ornithopods / Struthiomimids / Theropods
  - Birds (owls, gamebirds, raptors, waders)
  - Serpents (sinuous multi-segment S-wave slithering snakes)

All exports produce matte stylized PBR + glossy glint eyes, 20-ray BVHTree
`COLOR_0` Vertex-AO, invisible `HitZone_*` hulls, and floor-grounded `Death`.
"""

from __future__ import annotations

import math
from pathlib import Path

import bpy
from mathutils import Vector

import prehistoric_fauna_v2 as fv2
import generate_wildlife_v2_all as wv2


def sm(x: float) -> float:
    x = max(0.0, min(1.0, float(x)))
    return x * x * (3.0 - 2.0 * x)


def c1_impulse(t: float, peak: float = 0.22) -> float:
    if t <= 0.0 or t >= 1.0:
        return 0.0
    u = t / peak
    return (u * math.exp(1.0 - u)) * ((1.0 - t * t) ** 2)


# ==============================================================================
# BIPEDAL DINOSAUR / ORNITHOPOD RIG & ANIMATIONS
# ==============================================================================

def build_biped_dino_bones(
    hip_z: float,
    body_len: float,
    neck_pts: list[tuple[float, float, float]],  # [neck_base, head_base, snout]
    jaw_pts: tuple[tuple[float, float, float], tuple[float, float, float]],
    tail_pts: list[tuple[float, float, float]],  # 3 or 4 points
    arm_pts: tuple[tuple[float, float, float], tuple[float, float, float]],  # +X (shoulder, hand)
    leg_pts: list[tuple[float, float, float]],  # +X (hip, knee, ankle, foot)
) -> list[tuple[str, str | None, tuple[float, float, float], tuple[float, float, float]]]:
    nb, hb, sn = neck_pts
    defs: list[tuple[str, str | None, tuple[float, float, float], tuple[float, float, float]]] = [
        ("Body", None, (0.0, -body_len * 0.12, hip_z), (0.0, body_len * 0.16, hip_z + 0.04)),
        ("Chest", "Body", (0.0, body_len * 0.14, hip_z + 0.03), nb),
        ("Neck", "Chest", nb, hb),
        ("Head", "Neck", hb, sn),
        ("Jaw", "Head", jaw_pts[0], jaw_pts[1]),
    ]
    prev = "Body"
    for ti in range(len(tail_pts) - 1):
        bname = "Tail" if ti == 0 else f"Tail{ti + 1}"
        defs.append((bname, prev, tail_pts[ti], tail_pts[ti + 1]))
        prev = bname

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        a0, a1 = (sx * arm_pts[0][0], arm_pts[0][1], arm_pts[0][2]), (sx * arm_pts[1][0], arm_pts[1][1], arm_pts[1][2])
        defs.append((f"Fore.{side}", "Chest", a0, a1))
        h0, h1, h2, h3 = [(sx * p[0], p[1], p[2]) for p in leg_pts]
        defs.extend([
            (f"Hind.{side}", "Body", h0, h1),
            (f"LowerHind.{side}", f"Hind.{side}", h1, h2),
            (f"FootHind.{side}", f"LowerHind.{side}", h2, h3),
        ])
    return defs


def make_biped_dino_anims(hip_z: float, half_width: float, stride_walk: float = 0.44, stride_run: float = 0.80):
    def _leg(phase: float, side: str, stride: float, knee: float):
        s = math.sin(phase)
        c = math.cos(phase)
        lift = max(0.0, c)
        push = max(0.0, -c)
        return {
            f"Hind.{side}": (stride * s + 0.16 * lift, 0.0, 0.0),
            f"LowerHind.{side}": (-knee * 0.78 * lift + 0.14 * push, 0.0, 0.0),
            f"FootHind.{side}": (-0.26 * s + 0.38 * lift, 0.0, 0.0),
        }

    def sample_idle(t: float):
        a = math.tau * t
        sw = math.sin(a)
        scan = math.sin(a * 0.5)
        turns = {
            "Body": (0.03 * sw, 0.015 * scan, 0.02 * scan),
            "Chest": (-0.025 * sw, 0.0, 0.03 * scan),
            "Neck": (-0.05 * sw, 0.03 * scan, 0.15 * scan),
            "Head": (0.05 * sw, -0.03 * scan, 0.18 * scan),
            "Jaw": (-0.04 * max(0.0, sw), 0.0, 0.0),
            "Fore.L": (0.06 * sw, 0.0, 0.04 * sw),
            "Fore.R": (0.06 * sw, 0.0, -0.04 * sw),
            "Tail": (-0.05 * sw, 0.0, 0.14 * math.sin(a * 1.5)),
            "Tail2": (-0.04 * sw, 0.0, 0.22 * math.sin(a * 1.5 - 0.7)),
            "Tail3": (0.0, 0.0, 0.28 * math.sin(a * 1.5 - 1.4)),
        }
        return turns, (0.0, 0.0, -0.014 * hip_z * abs(math.sin(a * 0.5)))

    def sample_walk(t: float):
        ph = math.tau * t
        sw = math.sin(ph)
        bob = math.cos(2.0 * ph)
        turns = {
            "Body": (0.04 + 0.03 * bob, 0.05 * sw, 0.05 * sw),
            "Chest": (-0.03 * bob, -0.04 * sw, -0.04 * sw),
            "Neck": (0.06 + 0.08 * bob, 0.0, -0.06 * sw),
            "Head": (-0.06 - 0.08 * bob, 0.0, 0.05 * sw),
            "Fore.L": (0.10 * sw, 0.0, 0.0),
            "Fore.R": (-0.10 * sw, 0.0, 0.0),
            "Tail": (-0.06 * bob, 0.0, -0.16 * sw),
            "Tail2": (-0.04 * bob, 0.0, -0.22 * sw),
            "Tail3": (0.0, 0.0, -0.28 * sw),
        }
        turns.update(_leg(ph, "L", stride_walk, 0.68))
        turns.update(_leg(ph + math.pi, "R", stride_walk, 0.68))
        return turns, (0.0, 0.04 * hip_z * math.cos(ph), 0.05 * hip_z * abs(math.sin(ph)))

    def sample_run(t: float):
        ph = math.tau * t
        sw = math.sin(ph)
        bob = math.cos(2.0 * ph)
        turns = {
            "Body": (0.20 + 0.05 * bob, 0.06 * sw, 0.05 * sw),
            "Chest": (0.06 - 0.04 * bob, -0.04 * sw, -0.04 * sw),
            "Neck": (0.16 + 0.06 * bob, 0.0, -0.06 * sw),
            "Head": (-0.28 - 0.05 * bob, 0.0, 0.05 * sw),
            "Fore.L": (-0.18 + 0.14 * sw, 0.0, 0.0),
            "Fore.R": (-0.18 - 0.14 * sw, 0.0, 0.0),
            "Tail": (-0.20, 0.0, -0.18 * sw),
            "Tail2": (-0.14, 0.0, -0.24 * sw),
            "Tail3": (0.0, 0.0, -0.30 * sw),
        }
        turns.update(_leg(ph, "L", stride_run, 1.02))
        turns.update(_leg(ph + math.pi, "R", stride_run, 1.02))
        return turns, (0.0, 0.07 * hip_z * math.cos(ph), 0.09 * hip_z * abs(math.sin(ph)) - 0.03 * hip_z)

    def sample_hit(t: float):
        e = c1_impulse(t, peak=0.22)
        turns = {
            "Body": (-0.12 * e, 0.07 * e, 0.06 * e),
            "Chest": (-0.08 * e, 0.0, -0.05 * e),
            "Neck": (-0.18 * e, 0.0, 0.14 * e),
            "Head": (-0.22 * e, -0.06 * e, 0.18 * e),
            "Jaw": (-0.18 * e, 0.0, 0.0),
            "Tail": (0.18 * e, 0.0, -0.14 * e),
            "Hind.L": (0.12 * e, 0.0, 0.0),
            "LowerHind.L": (-0.18 * e, 0.0, 0.0),
            "Hind.R": (0.10 * e, 0.0, 0.0),
            "LowerHind.R": (-0.16 * e, 0.0, 0.0),
        }
        return turns, (0.0, -0.08 * hip_z * e, -0.05 * hip_z * e)

    def sample_death(t: float):
        k = sm(min(1.0, t / 0.38))
        r = sm(max(0.0, (t - 0.18) / 0.68))
        settle = math.sin(math.pi * sm(max(0.0, (t - 0.80) / 0.20))) * 0.03
        lb = 1.0 - r
        ry_body = 1.48
        cos_t = max(0.26, min(0.76, (1.65 * half_width - 0.04) / max(hip_z, 0.25)))
        ry_upper = -(ry_body - math.acos(cos_t)) * 0.65
        drop = max(0.08, hip_z - max(0.18, half_width * 1.65))
        turns = {
            "Body": (0.12 * k + 0.04 * r, ry_body * r + settle, 0.04 * r),
            "Chest": (0.10 * k, -0.04 * r, 0.05 * r),
            "Neck": (0.20 * k + 0.14 * r, -0.06 * r, 0.08 * r),
            "Head": (0.14 * k + 0.10 * r, -0.06 * r, 0.10 * r),
            "Jaw": (-0.18 * r, 0.0, 0.0),
            "Fore.L": (0.24 * r, 0.10 * r, 0.0),
            "Fore.R": (0.20 * r, -0.40 * r, 0.0),
            "Tail": (-0.10 * r, -0.18 * r, 0.14 * r),
            "Tail2": (-0.08 * r, -0.14 * r, 0.14 * r),
            "Tail3": (-0.06 * r, -0.10 * r, 0.12 * r),
            "Hind.L": (-0.36 * k * lb - 0.30 * r, 0.11 * r, -0.05 * r),
            "LowerHind.L": (0.54 * k * lb + 0.40 * r, 0.08 * r, 0.0),
            "Hind.R": (-0.32 * k * lb - 0.40 * r, ry_upper * r, -0.04 * r),
            "LowerHind.R": (0.48 * k * lb + 0.42 * r, -0.10 * r, 0.0),
        }
        dz = -(drop * 0.38 * k + drop * 0.62 * r)
        return turns, (0.16 * half_width * r, 0.0, dz)

    return sample_idle, sample_walk, sample_run, sample_hit, sample_death


# ==============================================================================
# BIRD RIG & ANIMATIONS (Owl, Gamebird, Raptor, Wader)
# ==============================================================================

def build_bird_bones(scale: float = 1.0, upright: bool = False):
    s = scale
    if upright:
        # Owl-like upright perch/ground posture
        return [
            ("Body", None, (0.0, -0.02 * s, 0.24 * s), (0.0, 0.02 * s, 0.36 * s)),
            ("Chest", "Body", (0.0, 0.02 * s, 0.36 * s), (0.0, 0.04 * s, 0.48 * s)),
            ("Neck", "Chest", (0.0, 0.04 * s, 0.48 * s), (0.0, 0.04 * s, 0.54 * s)),
            ("Head", "Neck", (0.0, 0.04 * s, 0.54 * s), (0.0, 0.16 * s, 0.56 * s)),
            ("Tail", "Body", (0.0, -0.08 * s, 0.22 * s), (0.0, -0.22 * s, 0.08 * s)),
            ("Wing.L", "Chest", (0.11 * s, 0.02 * s, 0.40 * s), (0.16 * s, -0.10 * s, 0.18 * s)),
            ("Wing.R", "Chest", (-0.11 * s, 0.02 * s, 0.40 * s), (-0.16 * s, -0.10 * s, 0.18 * s)),
            ("Hind.L", "Body", (0.065 * s, 0.0, 0.20 * s), (0.065 * s, 0.01 * s, 0.09 * s)),
            ("LowerHind.L", "Hind.L", (0.065 * s, 0.01 * s, 0.09 * s), (0.065 * s, 0.02 * s, 0.0)),
            ("Hind.R", "Body", (-0.065 * s, 0.0, 0.20 * s), (-0.065 * s, 0.01 * s, 0.09 * s)),
            ("LowerHind.R", "Hind.R", (-0.065 * s, 0.01 * s, 0.09 * s), (-0.065 * s, 0.02 * s, 0.0)),
        ]
    # Plump horizontal gamebird posture
    return [
        ("Body", None, (0.0, -0.04 * s, 0.22 * s), (0.0, 0.08 * s, 0.25 * s)),
        ("Chest", "Body", (0.0, 0.08 * s, 0.25 * s), (0.0, 0.18 * s, 0.30 * s)),
        ("Neck", "Chest", (0.0, 0.18 * s, 0.30 * s), (0.0, 0.22 * s, 0.40 * s)),
        ("Head", "Neck", (0.0, 0.22 * s, 0.40 * s), (0.0, 0.34 * s, 0.40 * s)),
        ("Tail", "Body", (0.0, -0.16 * s, 0.22 * s), (0.0, -0.34 * s, 0.26 * s)),
        ("Wing.L", "Chest", (0.12 * s, 0.04 * s, 0.26 * s), (0.16 * s, -0.14 * s, 0.22 * s)),
        ("Wing.R", "Chest", (-0.12 * s, 0.04 * s, 0.26 * s), (-0.16 * s, -0.14 * s, 0.22 * s)),
        ("Hind.L", "Body", (0.065 * s, 0.0, 0.18 * s), (0.065 * s, -0.02 * s, 0.08 * s)),
        ("LowerHind.L", "Hind.L", (0.065 * s, -0.02 * s, 0.08 * s), (0.065 * s, 0.02 * s, 0.0)),
        ("Hind.R", "Body", (-0.065 * s, 0.0, 0.18 * s), (-0.065 * s, -0.02 * s, 0.08 * s)),
        ("LowerHind.R", "Hind.R", (-0.065 * s, -0.02 * s, 0.08 * s), (-0.065 * s, 0.02 * s, 0.0)),
    ]


def make_bird_anims(scale: float = 1.0):
    s = scale

    def sample_idle(t: float):
        a = math.tau * t
        sw = math.sin(a)
        scan = math.sin(a * 0.5)
        turns = {
            "Body": (0.03 * sw, 0.0, 0.02 * scan),
            "Neck": (-0.04 * sw, 0.0, 0.24 * scan),
            "Head": (0.04 * sw, 0.06 * scan, 0.32 * scan),
            "Wing.L": (0.0, -0.05 * max(0.0, sw), 0.04 * sw),
            "Wing.R": (0.0, 0.05 * max(0.0, sw), -0.04 * sw),
            "Tail": (-0.08 * sw, 0.0, 0.08 * scan),
        }
        return turns, (0.0, 0.0, -0.008 * s * abs(math.sin(a * 0.5)))

    def sample_walk(t: float):
        ph = math.tau * t
        sw = math.sin(ph)
        bob = math.cos(2.0 * ph)
        turns = {
            "Body": (0.05 * bob, 0.08 * sw, 0.06 * sw),
            "Neck": (0.14 * bob, 0.0, -0.05 * sw),
            "Head": (-0.12 * bob, 0.0, 0.05 * sw),
            "Tail": (-0.10 * bob, 0.0, -0.10 * sw),
            "Hind.L": (0.48 * sw, 0.0, 0.0),
            "LowerHind.L": (-0.52 * max(0.0, math.cos(ph)), 0.0, 0.0),
            "Hind.R": (-0.48 * sw, 0.0, 0.0),
            "LowerHind.R": (-0.52 * max(0.0, -math.cos(ph)), 0.0, 0.0),
        }
        return turns, (0.0, 0.02 * s * math.cos(ph), 0.025 * s * abs(sw))

    def sample_takeoff(t: float):
        flap = math.sin(t * math.tau * 2.5)
        lift = math.sin(t * math.pi)
        turns = {
            "Body": (-0.24 * lift, 0.0, 0.0),
            "Neck": (0.18 * lift, 0.0, 0.0),
            "Head": (0.10 * lift, 0.0, 0.0),
            "Wing.L": (0.12 * flap, -1.15 * lift - 0.55 * flap, 0.45 * lift),
            "Wing.R": (0.12 * flap, 1.15 * lift + 0.55 * flap, -0.45 * lift),
            "Tail": (0.28 * lift, 0.0, 0.0),
            "Hind.L": (-0.42 * lift, 0.0, 0.0),
            "Hind.R": (-0.42 * lift, 0.0, 0.0),
        }
        return turns, (0.0, 0.14 * s * lift, 0.30 * s * lift)

    def sample_hit(t: float):
        e = c1_impulse(t, peak=0.22)
        turns = {
            "Body": (-0.14 * e, 0.10 * e, 0.08 * e),
            "Head": (-0.22 * e, 0.0, 0.22 * e),
            "Wing.L": (0.0, -0.55 * e, 0.25 * e),
            "Wing.R": (0.0, 0.55 * e, -0.25 * e),
        }
        return turns, (0.0, -0.04 * s * e, -0.02 * s * e)

    def sample_death(t: float):
        r = sm(t)
        turns = {
            "Body": (0.08 * r, 1.48 * r, 0.08 * r),
            "Neck": (0.22 * r, -0.18 * r, 0.10 * r),
            "Head": (0.16 * r, -0.20 * r, 0.10 * r),
            "Wing.L": (0.0, 0.10 * r, 0.15 * r),
            "Wing.R": (0.0, -0.35 * r, -0.20 * r),
            "Hind.L": (-0.30 * r, 0.10 * r, 0.0),
            "Hind.R": (-0.34 * r, -0.45 * r, 0.0),
        }
        return turns, (0.04 * s * r, 0.0, -0.12 * s * r)

    return sample_idle, sample_walk, sample_takeoff, sample_hit, sample_death


# ==============================================================================
# SERPENT RIG & SLITHER ANIMATIONS (Grass Snake, Sidewinder, Cottonmouth, Titanoboa)
# ==============================================================================

def build_snake_bones(length: float = 1.45, n_segs: int = 8):
    defs: list[tuple[str, str | None, tuple[float, float, float], tuple[float, float, float]]] = []
    # Root Body at mid-front, head forward (+Y), multi-segment tail trailing (-Y)
    step = length / float(n_segs)
    y_head = length * 0.42
    z0 = max(0.035, length * 0.028)
    defs.append(("Body", None, (0.0, y_head - step * 2.0, z0), (0.0, y_head - step, z0)))
    defs.append(("Neck", "Body", (0.0, y_head - step, z0), (0.0, y_head, z0 + 0.02)))
    defs.append(("Head", "Neck", (0.0, y_head, z0 + 0.02), (0.0, y_head + step * 0.72, z0 + 0.02)))
    prev = "Body"
    for i in range(n_segs - 2):
        bname = "Tail" if i == 0 else f"Tail{i + 1}"
        y0 = y_head - step * (2.0 + i)
        y1 = y0 - step
        defs.append((bname, prev, (0.0, y0, z0), (0.0, y1, z0)))
        prev = bname
    return defs


def make_snake_anims(n_tail: int = 6):
    tail_names = ["Tail"] + [f"Tail{i + 1}" for i in range(1, n_tail)]

    def sample_idle(t: float):
        a = math.tau * t
        turns = {
            "Body": (0.0, 0.0, 0.14 * math.sin(a)),
            "Neck": (-0.18 + 0.06 * math.sin(a), 0.0, -0.18 * math.sin(a)),
            "Head": (0.16 - 0.05 * math.sin(a), 0.0, 0.16 * math.sin(a * 0.5)),
        }
        for i, bn in enumerate(tail_names):
            turns[bn] = (0.0, 0.0, 0.24 * math.sin(a - i * 0.9))
        return turns, (0.0, 0.0, 0.0)

    def sample_slither(t: float):
        ph = math.tau * t
        turns = {
            "Body": (0.0, 0.0, 0.36 * math.sin(ph)),
            "Neck": (-0.08, 0.0, -0.32 * math.sin(ph + 0.5)),
            "Head": (0.08, 0.0, 0.18 * math.sin(ph + 1.0)),
        }
        for i, bn in enumerate(tail_names):
            turns[bn] = (0.0, 0.0, 0.44 * math.sin(ph - (i + 1) * 0.85))
        return turns, (0.04 * math.sin(ph), 0.0, 0.0)

    def sample_strike(t: float):
        if t < 0.40:
            u = sm(t / 0.40)
            coil, strike = u, 0.0
        elif t < 0.65:
            u = sm((t - 0.40) / 0.25)
            coil, strike = 1.0 - u, u
        else:
            u = sm((t - 0.65) / 0.35)
            coil, strike = 0.0, 1.0 - u
        turns = {
            "Body": (-0.12 * coil, 0.0, 0.32 * coil - 0.20 * strike),
            "Neck": (-0.42 * coil + 0.36 * strike, 0.0, -0.38 * coil + 0.18 * strike),
            "Head": (0.34 * coil - 0.22 * strike, 0.0, 0.18 * coil),
        }
        for i, bn in enumerate(tail_names):
            turns[bn] = (0.0, 0.0, (0.28 if i % 2 == 0 else -0.28) * coil)
        return turns, (0.0, -0.10 * coil + 0.26 * strike, 0.04 * coil)

    def sample_hit(t: float):
        e = c1_impulse(t, peak=0.22)
        turns = {"Body": (0.0, 0.12 * e, 0.34 * e), "Neck": (-0.22 * e, 0.0, -0.32 * e), "Head": (0.14 * e, 0.0, 0.22 * e)}
        for i, bn in enumerate(tail_names):
            turns[bn] = (0.0, 0.0, (-0.30 if i % 2 == 0 else 0.30) * e)
        return turns, (0.0, -0.05 * e, 0.0)

    def sample_death(t: float):
        r = sm(t)
        turns = {"Body": (0.0, 0.22 * r, 0.18 * r), "Neck": (0.06 * r, 0.12 * r, -0.22 * r), "Head": (0.04 * r, 0.18 * r, -0.14 * r)}
        for i, bn in enumerate(tail_names):
            turns[bn] = (0.0, 0.0, (0.24 if i % 2 == 0 else -0.20) * r)
        return turns, (0.0, 0.0, -0.01 * r)

    return sample_idle, sample_slither, sample_strike, sample_hit, sample_death


# ==============================================================================
# FISH RIG & SWIM ANIMATIONS (Sturgeon, Pike, Knightia, Alligator Gar)
# ==============================================================================

def build_fish_bones(length: float = 1.15, z_mid: float = 0.24):
    L = length
    return [
        ("Body", None, (0.0, 0.0, z_mid), (0.0, L * 0.24, z_mid)),
        ("Head", "Body", (0.0, L * 0.24, z_mid), (0.0, L * 0.50, z_mid)),
        ("Tail", "Body", (0.0, -L * 0.06, z_mid), (0.0, -L * 0.28, z_mid)),
        ("Tail2", "Tail", (0.0, -L * 0.28, z_mid), (0.0, -L * 0.48, z_mid)),
        ("Fin.L", "Body", (L * 0.08, L * 0.14, z_mid - L * 0.05), (L * 0.22, L * 0.02, z_mid - L * 0.12)),
        ("Fin.R", "Body", (-L * 0.08, L * 0.14, z_mid - L * 0.05), (-L * 0.22, L * 0.02, z_mid - L * 0.12)),
    ]


def make_fish_anims(z_mid: float = 0.24):
    def sample_idle(t: float):
        a = math.tau * t
        s = math.sin(a)
        return {
            "Body": (0.0, 0.02 * s, 0.06 * s),
            "Head": (0.0, 0.0, -0.05 * s),
            "Tail": (0.0, 0.0, -0.18 * math.sin(a - 0.6)),
            "Tail2": (0.0, 0.0, -0.28 * math.sin(a - 1.2)),
            "Fin.L": (0.0, 0.16 * s, 0.12 * s),
            "Fin.R": (0.0, -0.16 * s, -0.12 * s),
        }, (0.0, 0.0, 0.015 * math.sin(a * 0.5))

    def sample_swim(t: float):
        ph = math.tau * t
        s = math.sin(ph)
        return {
            "Body": (0.0, 0.05 * s, 0.18 * s),
            "Head": (0.0, 0.0, -0.16 * s),
            "Tail": (0.0, 0.0, -0.44 * math.sin(ph - 0.7)),
            "Tail2": (0.0, 0.0, -0.62 * math.sin(ph - 1.4)),
            "Fin.L": (0.0, 0.28 * s, 0.20 * s),
            "Fin.R": (0.0, -0.28 * s, -0.20 * s),
        }, (0.03 * s, 0.0, 0.0)

    def sample_hit(t: float):
        e = c1_impulse(t, peak=0.22)
        return {"Body": (0.0, 0.28 * e, 0.26 * e), "Tail": (0.0, 0.0, -0.42 * e), "Tail2": (0.0, 0.0, -0.52 * e)}, (0.0, -0.04 * e, 0.0)

    def sample_death(t: float):
        r = sm(t)
        return {"Body": (0.0, 1.48 * r, 0.06 * r), "Tail": (0.0, 0.0, 0.18 * r), "Tail2": (0.0, 0.0, 0.22 * r)}, (0.0, 0.0, -(z_mid - 0.08) * r)

    return sample_idle, sample_swim, sample_hit, sample_death


# ==============================================================================
# HOPPING LAGOMORPH GAIT (Hare / Giant Hare)
# ==============================================================================

def make_hop_anim(scale: float = 1.0):
    def sample_hop(t: float):
        a = math.tau * t
        air = max(0.0, math.sin(a))
        crouch = max(0.0, -math.sin(a))
        turns = {
            "Body": (-0.28 * crouch + 0.34 * air, 0.0, 0.0),
            "Chest": (0.22 * crouch - 0.24 * air, 0.0, 0.0),
            "Neck": (-0.12 * air, 0.0, 0.0),
            "Head": (0.14 * air, 0.0, 0.0),
            "Ear.L": (-0.26 * air, 0.0, 0.10),
            "Ear.R": (-0.26 * air, 0.0, -0.10),
            "Fore.L": (-0.42 * crouch + 0.62 * air, 0.0, 0.0),
            "LowerFore.L": (-0.52 * crouch - 0.25 * air, 0.0, 0.0),
            "Fore.R": (-0.40 * crouch + 0.58 * air, 0.0, 0.0),
            "LowerFore.R": (-0.50 * crouch - 0.25 * air, 0.0, 0.0),
            "Hind.L": (0.58 * crouch - 0.72 * air, 0.0, 0.0),
            "LowerHind.L": (-0.65 * crouch + 0.45 * air, 0.0, 0.0),
            "Hind.R": (0.58 * crouch - 0.72 * air, 0.0, 0.0),
            "LowerHind.R": (-0.65 * crouch + 0.45 * air, 0.0, 0.0),
        }
        return turns, (0.0, 0.14 * scale * math.cos(a), 0.24 * scale * air - 0.04 * scale * crouch)

    return sample_hop


# ==============================================================================
# QUICK SIGNATURE ATTACK CLIPS FOR REGIONAL QUADRUPEDS
# ==============================================================================

def make_charge_anim(scale: float = 1.0):
    def sample(t: float):
        if t < 0.38:
            u = sm(t / 0.38)
            coil, gore = u, 0.0
        elif t < 0.68:
            u = sm((t - 0.38) / 0.30)
            coil, gore = 1.0 - u, u
        else:
            u = sm((t - 0.68) / 0.32)
            coil, gore = 0.0, 1.0 - u
        turns = {
            "Body": (-0.12 * coil + 0.12 * gore, 0.0, 0.0),
            "Chest": (0.14 * coil - 0.14 * gore, 0.0, 0.0),
            "Neck": (0.42 * coil - 0.36 * gore, 0.0, 0.0),
            "Head": (0.34 * coil - 0.44 * gore, 0.0, 0.0),
            "Fore.L": (-0.28 * coil + 0.44 * gore, 0.0, 0.0),
            "Fore.R": (0.24 * coil - 0.28 * gore, 0.0, 0.0),
            "Hind.L": (-0.24 * gore, 0.0, 0.0),
            "Hind.R": (-0.24 * gore, 0.0, 0.0),
        }
        return turns, (0.0, (-0.16 * coil + 0.38 * gore) * scale, (-0.06 * coil + 0.06 * gore) * scale)

    return sample


def make_bite_anim(scale: float = 1.0):
    def sample(t: float):
        if t < 0.34:
            u = sm(t / 0.34)
            coil, snap = u, 0.0
        elif t < 0.60:
            u = sm((t - 0.34) / 0.26)
            coil, snap = 1.0 - u, u
        else:
            u = sm((t - 0.60) / 0.40)
            coil, snap = 0.0, 1.0 - u
        turns = {
            "Body": (-0.12 * coil + 0.10 * snap, 0.0, 0.0),
            "Chest": (0.16 * coil - 0.14 * snap, 0.0, 0.0),
            "Neck": (-0.18 * coil + 0.28 * snap, 0.0, 0.0),
            "Head": (0.14 * coil + 0.12 * snap, 0.0, 0.0),
            "Jaw": (-0.54 * coil + 0.06 * snap, 0.0, 0.0),
            "Fore.L": (0.32 * snap - 0.18 * coil, 0.0, 0.0),
            "Fore.R": (0.28 * snap - 0.18 * coil, 0.0, 0.0),
        }
        return turns, (0.0, (-0.10 * coil + 0.24 * snap) * scale, (-0.04 * coil + 0.04 * snap) * scale)

    return sample


# ==============================================================================
# PARAMETERIZED REGIONAL QUADRUPED BUILDER (Clean, Tailored per Species)
# ==============================================================================

def build_quadruped_fauna(
    out_path: Path,
    rig_name: str,
    palette: dict,
    hip_z: float,
    chest_z: float,
    neck_base: tuple[float, float, float],
    head_base: tuple[float, float, float],
    muzzle: tuple[float, float, float],
    jaw_head: tuple[float, float, float],
    jaw_tail: tuple[float, float, float],
    ear_base: tuple[float, float, float],
    ear_tip: tuple[float, float, float],
    tail_pts: list[tuple[float, float, float]],
    fore_pts: list[tuple[float, float, float]],
    hind_pts: list[tuple[float, float, float]],
    body_stations: list[tuple[float, float, float, float, float]],
    body_weights: list[dict[str, float]],
    fore_radii: tuple[float, float, float, float],
    hind_radii: tuple[float, float, float, float],
    foot_style: str = "paw",
    ridge: float = 0.04,
    belly_drop: float = 0.04,
    ear_width: float = 0.08,
    eye_pos: tuple[float, float, float] = (0.12, 0.90, 1.0),
    eye_radius: float = 0.036,
    tail_radii: list[float] | None = None,
    tail_mat: str = "coat",
    nose_stations: list[tuple[float, float, float, float, float]] | None = None,
    jaw_stations: list[tuple[float, float, float, float, float]] | None = None,
    detail_fn=None,
    gait_opts: dict | None = None,
    sig_clip: tuple[str, int, object] | None = None,
    extra_clips: list[tuple[str, int, object]] | None = None,
    death_opts: dict | None = None,
    max_foot_z: float = 0.48,
    hitzone_body: tuple[tuple[float, float, float], tuple[float, float, float]] | None = None,
    hitzone_head: tuple[tuple[float, float, float], tuple[float, float, float]] | None = None,
) -> tuple[int, int]:
    fv2.reset_scene()
    mats = fv2.build_fauna_materials(palette)
    bones = wv2._quadruped_bones_21(
        hip_z=hip_z, chest_z=chest_z,
        neck_base=neck_base, head_base=head_base, muzzle=muzzle,
        jaw_head=jaw_head, jaw_tail=jaw_tail,
        ear_base=ear_base, ear_tip=ear_tip,
        tail_pts=tail_pts, fore_pts=fore_pts, hind_pts=hind_pts,
    )
    rig = fv2.build_quadruped_rig(rig_name, bones)
    fm = fv2.FaunaMesh(mats)

    fm.sculpt_tube(
        body_stations, "coat", body_weights, segs=12, ridge=ridge, belly_drop=belly_drop,
        mat_top="back", mat_bot="belly", zone_stations=(0, min(6, len(body_stations) - 1)),
    )

    if nose_stations:
        fm.sculpt_tube(nose_stations, "nose", [{"Head": 1.0}] * len(nose_stations), segs=7)
    if jaw_stations:
        fm.sculpt_tube(jaw_stations, "belly", [{"Jaw": 1.0}] * len(jaw_stations), segs=7)

    # Tail
    if tail_pts and len(tail_pts) >= 2:
        tr = tail_radii if tail_radii else [0.06, 0.04, 0.02][:len(tail_pts)]
        tst = [(p[0], p[1], p[2], r, r) for p, r in zip(tail_pts, tr)]
        tw = []
        for ti in range(len(tail_pts)):
            if ti == 0:
                tw.append({"Tail": 1.0})
            elif ti == 1:
                tw.append({"Tail": 0.5, "Tail2": 0.5} if len(tail_pts) > 2 else {"Tail": 1.0})
            elif ti == 2:
                tw.append({"Tail2": 1.0} if len(tail_pts) == 3 else {"Tail2": 0.5, "Tail3": 0.5})
            else:
                tw.append({"Tail3": 1.0})
        fm.sculpt_tube(tst, tail_mat, tw, segs=6, mat_top="back")

    for sx, side in [(1.0, "L"), (-1.0, "R")]:
        fm.sculpt_ear(
            (sx * ear_base[0], ear_base[1], ear_base[2]),
            (sx * ear_tip[0], ear_tip[1], ear_tip[2]),
            ear_width, "coat", "inner_ear", f"Ear.{side}", fwd_bias=0.03,
        )
        fm.sculpt_eye((sx * eye_pos[0], eye_pos[1], eye_pos[2]), eye_radius, sx, "eye", "glint", "brow", "Head", brow=True)

        f0, f1, f2, f3 = [(sx * p[0], p[1], p[2]) for p in fore_pts]
        f3_m = (f3[0], f3[1], max(0.02, f3[2] + 0.02))
        fm.sculpt_limb(
            f0, f1, f2, f3_m, fore_radii, "coat", "back", "dark",
            f"Fore.{side}", f"LowerFore.{side}", f"FootFore.{side}", b_root="Chest", segs=7, foot_style=foot_style,
        )
        h0, h1, h2, h3 = [(sx * p[0], p[1], p[2]) for p in hind_pts]
        h3_m = (h3[0], h3[1], max(0.02, h3[2] + 0.02))
        fm.sculpt_limb(
            h0, h1, h2, h3_m, hind_radii, "coat", "back", "dark",
            f"Hind.{side}", f"LowerHind.{side}", f"FootHind.{side}", b_root="Body", segs=7, foot_style=foot_style,
        )

    if detail_fn is not None:
        detail_fn(fm)

    sc_ao = max(0.25, min(1.0, hip_z))
    mesh_obj = fm.build_skinned_mesh(rig_name + "Mesh", rig, max_ao_dist=0.75 * sc_ao, ground_ao_height=0.30 * sc_ao)

    # 6 transparent HitZones
    hb_c, hb_e = hitzone_body if hitzone_body else ((0.0, 0.0, hip_z), (0.30 * sc_ao, 0.65 * sc_ao, 0.30 * sc_ao))
    hh_c, hh_e = hitzone_head if hitzone_head else ((0.0, (head_base[1] + muzzle[1]) * 0.5, head_base[2]), (0.20 * sc_ao, 0.28 * sc_ao, 0.22 * sc_ao))
    f_mid = (fore_pts[0][0], fore_pts[0][1], fore_pts[0][2] * 0.5)
    h_mid = (hind_pts[0][0], hind_pts[0][1], hind_pts[0][2] * 0.5)
    lr = max(0.05, fore_radii[0] * 1.1)
    fv2.add_hitzones(rig, [
        ("HitZone_Body", "Body", hb_c, hb_e),
        ("HitZone_Head", "Head", hh_c, hh_e),
        ("HitZone_Legs_FL", "Fore.L", f_mid, (lr, lr, max(0.06, fore_pts[0][2] * 0.52))),
        ("HitZone_Legs_FR", "Fore.R", (-f_mid[0], f_mid[1], f_mid[2]), (lr, lr, max(0.06, fore_pts[0][2] * 0.52))),
        ("HitZone_Legs_HL", "Hind.L", h_mid, (lr, lr, max(0.06, hind_pts[0][2] * 0.52))),
        ("HitZone_Legs_HR", "Hind.R", (-h_mid[0], h_mid[1], h_mid[2]), (lr, lr, max(0.06, hind_pts[0][2] * 0.52))),
    ])

    g = gait_opts or {}
    s_idle, s_walk, s_run = wv2._make_gaits(
        walk_amp=g.get("walk_amp", 0.42),
        run_amp=g.get("run_amp", 0.74),
        heavy=g.get("heavy", False),
        gallop=g.get("gallop", True),
        crawler=g.get("crawler", False),
        neck_nod=g.get("neck_nod", 0.05),
        ear_droop=g.get("ear_droop", 0.0),
    )
    d_opts = death_opts or {}
    hit_f, hit_fn = fv2.make_quadruped_hit(scale=max(0.35, hip_z), heavy=g.get("heavy", False), low_crawler=d_opts.get("low_crawler", False))
    death_f, death_fn = fv2.make_quadruped_death(
        body_z=d_opts.get("body_z", hip_z),
        half_width=d_opts.get("half_width", max(0.10, fore_pts[0][0] * 1.25)),
        leg_len=d_opts.get("leg_len", hip_z),
        low_crawler=d_opts.get("low_crawler", False),
    )

    fv2.add_action(rig, "Idle", g.get("idle_f", 60), s_idle, loop=True)
    fv2.add_action(rig, "Walk", g.get("walk_f", 32), s_walk, loop=True)
    fv2.add_action(rig, "Run", g.get("run_f", 20), s_run, loop=True)
    expected = ["Idle-loop", "Walk-loop", "Run-loop"]
    if sig_clip is not None:
        sc_name, sc_frames, sc_fn = sig_clip
        fv2.add_action(rig, sc_name, sc_frames, sc_fn, loop=False)
        expected.append(sc_name)
    if extra_clips:
        for ec_name, ec_frames, ec_fn in extra_clips:
            fv2.add_action(rig, ec_name, ec_frames, ec_fn, loop=False)
            expected.append(ec_name)
    fv2.add_action(rig, "Hit", hit_f, hit_fn, loop=False)
    fv2.add_action(rig, "Death", death_f, death_fn, loop=False)
    expected.extend(["Hit", "Death"])

    fv2.verify_death_grounding(rig, mesh_obj, out_path.stem, max_foot_z=max_foot_z, low_crawler=d_opts.get("low_crawler", False))
    return fv2.export_fauna_glb(out_path, rig, expected, expected_hitzones=6)
