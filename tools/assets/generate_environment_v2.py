"""Generate Prehistoric V2 environment assets (docs/design/ENVIRONMENT_ASSET_OVERHAUL.md).

Writes to tmp/env_v2_staging/ (gitignored) for review unless --install is given, which writes into
assets/models/environment/. Pass slugs to build only those assets.

  blender.exe --background --factory-startup --python tools/assets/generate_environment_v2.py -- [--install] [--out DIR] [slug ...]

Phase 7 cave pieces (7a light and lore, 7b shrine) install into assets/models/cave/<group>/ (staged under
cave/<group>/).

Phase 0 pilots: flora_valley_oak (mass tree), rock_peaks_frost_chert (mass rock), landmark_ochre_wall (set piece).
Each builder keeps the shipped asset's name, scale, footprint, material names (so regional tint and frost rules
still apply) and draw-surface count; dressing exports stay a single node named after the asset.
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
if str(HERE) not in sys.path:
    sys.path.insert(0, str(HERE))

import bmesh  # noqa: E402
import bpy  # noqa: E402
import prehistoric_env_v2 as env  # noqa: E402
from mathutils import Vector  # noqa: E402

REPO_ROOT = HERE.parent.parent
INSTALL_DIR = REPO_ROOT / "assets" / "models" / "environment"
STAGING_DIR = REPO_ROOT / "tmp" / "env_v2_staging"


# ---------------------------------------------------------------------------------------------------------------
# Mass tree: Valley Oak (4,754 placements; trunk solid radius 0.38 in regional_dressing.SOLID_TRUNKS)
# ---------------------------------------------------------------------------------------------------------------

def build_flora_valley_oak():
    mats = env.mats_from_linear({
        "bark": ("Mat_Bark", (0.14, 0.08, 0.04), 0.95),
        "wood": ("Mat_Wood", (0.34, 0.22, 0.13), 0.92),
        "leaf": ("Mat_OakLeaf", (0.18, 0.36, 0.13), 0.96),
        "leaf_lit": ("Mat_OakLeaf_Lit", (0.28, 0.46, 0.16), 0.96),
    })
    m = env.EnvMesh(mats)
    # A short, stout bole that forks low into spreading limbs: the oak's broad-crowned silhouette.
    # Phase 4 refit: the bole averages SOLID_TRUNKS' 0.38 m through the Chieftain's body band (the pilot was 0.30).
    spine = m.flared_trunk((0.0, 0.0, -0.12), (0.06, -0.05, 1.95), 0.45, 0.31, "bark",
                           segs=6, steps=4, flare=1.35, lobes=3, bend=0.04, seed=4101)
    fork = spine[-1]
    limb_ends = []
    for i, (ang, reach, top) in enumerate([(0.35, 1.05, 3.0), (1.95, 0.95, 3.15), (3.4, 1.1, 2.85), (4.9, 0.9, 3.05)]):
        end = (fork.x + math.cos(ang) * reach, fork.y + math.sin(ang) * reach * 0.85, top)
        m.gnarled_pole((fork.x, fork.y, fork.z - 0.12), end, 0.15, 0.07, "bark", segs=5, steps=2, bend=0.14, seed=4120 + i)
        limb_ends.append(end)
    # A snapped branch stub shows pale heartwood at its broken end.
    stub0 = spine[3]  # Phase 4: above the body band, so the bole the Chieftain meets stays a clean ring
    m.gnarled_pole(tuple(stub0), (stub0.x - 0.42, stub0.y - 0.22, stub0.z + 0.18), 0.09, 0.07, "bark", segs=4, steps=1, bend=0.0)
    m.faceted_chunk((stub0.x - 0.43, stub0.y - 0.225, stub0.z + 0.18), (0.075, 0.075, 0.03), "wood", sides=4, bevel=0.2, seed=4130)
    # Canopy: a skirt of clumps over the limb ends, a second tier above, and a crowning clump; wider than tall.
    clumps = [(e[0], e[1], e[2] + 0.1, 0.82 + 0.06 * (i % 2)) for i, e in enumerate(limb_ends)]
    clumps += [(fork.x + 0.45, fork.y - 0.35, 3.75, 0.92), (fork.x - 0.5, fork.y + 0.3, 3.8, 0.95)]
    clumps += [(fork.x + 0.1, fork.y + 0.55, 3.55, 0.8), (fork.x - 0.1, fork.y - 0.1, 4.12, 0.78)]
    for i, (x, y, z, r) in enumerate(clumps):
        m.leaf_clump((x, y, z), r, "leaf", "leaf_lit", flatten=0.62, seed=4140 + i)
    obj = m.build_object("flora_valley_oak", max_ao_dist=1.6, ground_ao_height=0.45, ray_count=18)
    return [obj]


# ---------------------------------------------------------------------------------------------------------------
# Mass rock: Peaks frost-split chert (3,329 placements)
# ---------------------------------------------------------------------------------------------------------------

def build_rock_peaks_frost_chert():
    mats = env.mats_from_linear({
        "face": ("chert face", (0.10, 0.14, 0.18), 0.90),
        "rind": ("chert rind", (0.27, 0.32, 0.33), 0.93),
        "frost": ("frost", (0.65, 0.69, 0.70), 0.85),
    })
    m = env.EnvMesh(mats)
    # A weathered bedding plate the two blocks rest on.
    m.faceted_chunk((0.0, 0.02, -0.04), (1.08, 0.62, 0.12), "rind", sides=7, rot_z=0.08, bevel=0.35, jag=0.25, seed=5100)
    # One banded chert block split by frost: two sharp halves leaning apart, each a dark bed under a pale rind
    # bed, the cleaved tops dusted with frost.
    for (x, y, h, r, rot, lean, tilt, seed) in (
        (-0.45, 0.05, 1.24, (0.6, 0.58), 0.3, -0.3, (0.32, -0.12), 5101),
        (0.5, -0.04, 1.0, (0.52, 0.56), -0.25, 0.32, (-0.36, 0.1), 5110),
    ):
        lo_h, hi_h = h * 0.55, h * 0.45
        m.faceted_chunk((x, y, -0.08 + lo_h / 2), (r[0], r[1], lo_h / 2), "face", sides=6, rot_z=rot,
                        bevel=0.06, jag=0.38, lean=(lean * 0.5, 0.0), seed=seed)
        dx = lean * 0.5 * lo_h / 2 * 0.9  # the upper bed continues the lower bed's lean
        m.faceted_chunk((x + dx, y, -0.08 + lo_h + hi_h / 2 - 0.03), (r[0] * 0.95, r[1] * 0.95, hi_h / 2),
                        "rind", top_mat="frost", sides=6, rot_z=rot + 0.05, bevel=0.14, jag=0.38,
                        lean=(lean * 0.5, 0.0), top_tilt=tilt, seed=seed + 1)
    # Ice still wedged in the crack between them.
    m.faceted_chunk((0.03, 0.0, 0.32), (0.07, 0.42, 0.36), "frost", sides=4, rot_z=0.04, bevel=0.15, seed=5115)
    # A spalled flake leaning on the front, and shards on the ground.
    m.faceted_chunk((0.08, -0.6, 0.27), (0.34, 0.08, 0.3), "rind", sides=5, rot_z=0.05,
                    lean=(0.0, 0.6), bevel=0.12, jag=0.35, seed=5120)
    m.faceted_chunk((0.98, -0.42, 0.03), (0.17, 0.12, 0.08), "face", top_mat="frost", sides=4, jag=0.35, seed=5130)
    m.faceted_chunk((-1.02, -0.30, 0.02), (0.14, 0.11, 0.07), "face", sides=4, jag=0.35, seed=5131)
    m.faceted_chunk((-0.75, -0.55, 0.02), (0.1, 0.08, 0.05), "rind", sides=4, jag=0.35, seed=5132)
    # A wind-packed snow wedge in the lee (behind the blocks).
    m.faceted_chunk((-0.05, 0.6, 0.06), (0.75, 0.26, 0.14), "frost", sides=6, rot_z=0.1, bevel=0.5,
                    top_tilt=(0.0, -0.4), seed=5140)
    # Phase 3: SOLID_BLOCKS lists the chert, so its knee band is refitted to the shipped blocking box and height.
    fit_solid(m, (0.02, 0.02), (0.95, 0.57), -0.12, 1.13)
    obj = m.build_object("rock_peaks_frost_chert", max_ao_dist=0.9, ground_ao_height=0.25, ray_count=18)
    return [obj]


# ---------------------------------------------------------------------------------------------------------------
# Set piece: the Ochre Wall (home region cliff landmark; Stage_Main, Interact, Collider_1-convcolonly)
# ---------------------------------------------------------------------------------------------------------------

def build_landmark_ochre_wall():
    mats = env.mats_from_linear({
        "light": ("Mat_Cave_Ochre_Light", (0.58, 0.28, 0.14), 0.92),
        "dark": ("Mat_Cave_Ochre_Dark", (0.34, 0.16, 0.09), 0.94),
        "paint": ("Mat_W5T2_Ochre_Bright", (0.82, 0.28, 0.10), 0.88),
        "slate": ("Mat_Cave_Slate_Dark", (0.18, 0.20, 0.23), 0.93),
        "soot": ("Mat_Charred", (0.025, 0.02, 0.016), 0.96),
    })
    m = env.EnvMesh(mats)
    # The bluff: banded sandstone with a steep front (-Y).
    m.strata_stack((0.15, 0.45, -0.15), (4.5, 2.0, 4.25), 5, ["light", "dark", "light", "dark", "light"],
                   sides=9, shift=0.06, taper=0.07, bevel=0.14, jag=0.26, seed=6101)
    # The smoothed face the painters chose: flat in front (y = -0.8), bevelling back into the bluff.
    face = (0.0, -0.8, 2.05)
    front = (0.0, -1.0, 0.0)
    m.flat_panel(face, front, (1.75, 1.25), 0.4, "light", sides=9, seed=6105)
    # An overhanging cap ledge shelters the paintings.
    m.faceted_chunk((0.0, -0.45, 4.05), (2.05, 0.95, 0.24), "dark", top_mat="light", sides=8, rot_z=0.04,
                    jag=0.3, seed=6110)
    # Flanking slate buttresses and fallen blocks frame the face.
    m.faceted_chunk((-2.25, 0.35, 1.0), (0.55, 0.85, 1.15), "slate", sides=6, rot_z=0.3, lean=(-0.25, 0.0),
                    bevel=0.14, jag=0.35, seed=6120)
    m.faceted_chunk((2.45, 0.45, 0.75), (0.6, 0.8, 0.9), "slate", sides=6, rot_z=-0.4, lean=(0.2, 0.0),
                    bevel=0.14, jag=0.35, seed=6121)
    m.faceted_chunk((-1.75, -1.25, 0.22), (0.45, 0.38, 0.26), "dark", top_mat="light", sides=6, jag=0.3, seed=6122)
    m.faceted_chunk((2.05, -1.05, 0.18), (0.36, 0.30, 0.2), "slate", sides=5, jag=0.3, seed=6123)

    def mark(x, z, outline, mat, rot=0.0, layer=0):
        """A paint mark on the face; higher layers sit on top of lower ones."""
        m.decal((x, face[1] - 0.007 * layer, z), front, outline, mat, rot=rot, lift=0.01)

    def quad(w, h):
        return [(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)]

    def blob(rx, ry, n=7):
        return [(math.cos(k * math.tau / n) * rx, math.sin(k * math.tau / n) * ry) for k in range(n)]

    def sc(outline, s):
        return [(x * s, y * s) for x, y in outline]

    # Motifs are drawn larger than life (about 1.5x) so they read from the camera's usual distance.
    # Negative hand stencils: pigment sprayed around a hand leaves the bare rock in its shape.
    s = 1.5
    for i, (x, z, spray) in enumerate(((-1.05, 2.5, "paint"), (-0.62, 2.68, "paint"), (-0.2, 2.48, "soot"))):
        tilt = 0.25 * math.sin(i * 2.1)
        mark(x, z, sc(blob(0.17, 0.2), s), spray, rot=tilt)
        mark(x, z - 0.04 * s, sc(blob(0.055, 0.065, 6), s), "light", rot=tilt, layer=1)  # palm
        for k, (fa, fl) in enumerate(((-0.42, 0.1), (-0.14, 0.12), (0.12, 0.115), (0.38, 0.095), (-1.25, 0.08))):
            a = fa + tilt
            r = (0.05 + fl / 2) * s
            mark(x - math.sin(a) * r, z - 0.04 * s + math.cos(a) * r, sc(quad(0.028, fl), s), "light", rot=a, layer=1)
    # Two red deer and a fawn, walking left.
    for x, z, s in ((-0.05, 1.6, 1.6), (0.65, 1.85, 1.6), (1.2, 1.55, 1.1)):
        mark(x, z, sc(blob(0.2, 0.065, 6), s), "paint", rot=0.05)                                 # body
        mark(x - 0.2 * s, z + 0.1 * s, sc(quad(0.05, 0.18), s), "paint", rot=0.45)                # neck
        mark(x - 0.27 * s, z + 0.18 * s, sc(blob(0.06, 0.03, 5), s), "paint", rot=-0.3)           # head
        for k, lx in enumerate((-0.14, -0.09, 0.1, 0.15)):
            mark(x + lx * s, z - 0.13 * s, sc(quad(0.022, 0.16), s), "paint", rot=0.12 * (k % 2) - 0.06)
        if s > 1.2:
            for k in (-1, 1):                                                                       # antlers
                mark(x + (-0.26 + 0.04 * k) * s, z + 0.3 * s, sc(quad(0.02, 0.16), s), "soot", rot=0.45 * k)
    # A sun ring and a soot tally.
    s = 1.5
    mark(0.6, 2.65, sc(blob(0.07, 0.07, 6), s), "paint")
    for k in range(7):
        a = k * math.tau / 7
        mark(0.6 + math.cos(a) * 0.17 * s, 2.65 + math.sin(a) * 0.17 * s, sc(quad(0.1, 0.03), s), "paint", rot=a)
    for k in range(5):
        mark(-1.05 + k * 0.1, 1.45, quad(0.04, 0.36), "soot", rot=0.06 * (k - 2))
    # At the foot: a grinding slab with ochre cakes and a hand stone, a little soot-blackened lamp hearth.
    m.faceted_chunk((-0.85, -1.15, 0.06), (0.36, 0.26, 0.07), "slate", top_mat="dark", sides=6, seed=6200)
    for k in range(3):
        m.faceted_chunk((-0.95 + k * 0.13, -1.18, 0.15), (0.055, 0.045, 0.03), "paint", sides=5, seed=6205 + k)
    m.faceted_chunk((-0.62, -1.05, 0.15), (0.08, 0.06, 0.05), "dark", sides=5, seed=6210)
    for k in range(5):
        a = k * math.tau / 5
        m.faceted_chunk((0.95 + math.cos(a) * 0.22, -1.2 + math.sin(a) * 0.16, 0.05), (0.07, 0.06, 0.05), "slate", sides=5, seed=6215 + k)
    m.faceted_chunk((0.95, -1.2, 0.02), (0.17, 0.12, 0.02), "soot", sides=6, seed=6222)
    stage = m.build_object("Stage_Main", max_ao_dist=1.8, ground_ao_height=0.5, ray_count=20)
    interact = env.add_empty("Interact", (0.0, -1.65, 0.95))
    collider = env.add_collider_box("Collider_1-convcolonly", (0.0, 0.0, 1.9), (4.0, 2.4, 3.8))
    return [stage, interact, collider]


# ---------------------------------------------------------------------------------------------------------------
# Phase 1: landmarks, caches and signature deposits
# ---------------------------------------------------------------------------------------------------------------

# Shipped linear colours (and emissive) for the landmark materials, keyed for the builders.
LANDMARK_MATS = {
    "slate_light": ("Mat_Cave_Slate_Light", (0.36, 0.39, 0.43), 0.94),
    "slate_dark": ("Mat_Cave_Slate_Dark", (0.18, 0.20, 0.23), 0.94),
    "moss": ("Mat_Cave_Moss_Cap", (0.13, 0.26, 0.12), 0.94),
    "glow": ("Mat_Shrine_Rune_Glow", (0.86, 0.16, 0.06), 0.94, (0.559, 0.104, 0.039)),
    "lime_dark": ("Mat_Cave_Lime_Dark", (0.16, 0.17, 0.16), 0.94),
    "lime_light": ("Mat_Cave_Lime_Light", (0.31, 0.32, 0.29), 0.94),
    "bone": ("Mat_Cave_Bone_Aged", (0.68, 0.60, 0.45), 0.94),
    "water": ("Mat_W5T2_Water", (0.20, 0.50, 0.60), 0.94),
    "timber": ("Mat_Shrine_Dark_Timber", (0.11, 0.07, 0.045), 0.94),
    "strap": ("Mat_OchreStrap", (0.68, 0.22, 0.10), 0.94),
    "char": ("Mat_Charred", (0.025, 0.02, 0.016), 0.96),
    "bark": ("Mat_Bark", (0.14, 0.075, 0.042), 0.94),
    "bark_dark": ("Mat_Bark_Dark", (0.12, 0.09, 0.07), 0.94),
    "wood": ("Mat_Wood", (0.34, 0.22, 0.13), 0.94),
    "canopy": ("Mat_Canopy", (0.10, 0.26, 0.11), 0.94),
    "canopy_lit": ("Mat_Canopy_Lit", (0.17, 0.35, 0.14), 0.94),
    "lichen": ("Mat_Lichen", (0.16, 0.235, 0.175), 0.94),
    "chalk": ("Mat_Chalk", (0.55, 0.49, 0.37), 0.94),
    "obsidian": ("Mat_Obsidian", (0.023, 0.021, 0.020), 0.94),
    "trim": ("FactionTrim", (0.67, 0.115, 0.037), 0.94),
    "reed": ("Mat_Reed", (0.57, 0.38, 0.14), 0.94),
    "oak": ("Mat_Oak", (0.30, 0.148, 0.065), 0.94),
    "bone_fresh": ("Mat_Bone", (0.75, 0.64, 0.43), 0.94),
    "malachite": ("Mat_Malachite", (0.071, 0.51, 0.39), 0.94),
    "heartwood": ("Mat_Heartwood", (0.76, 0.40, 0.09), 0.94),
    "marsh_moss": ("Mat_MarshMoss", (0.24, 0.35, 0.16), 0.94),
    "silt": ("Mat_Silt", (0.26, 0.22, 0.16), 0.94),
    "clay": ("Mat_Clay", (0.60, 0.27, 0.15), 0.94),
    "clay_wet": ("Mat_Clay_Wet", (0.42, 0.19, 0.11), 0.28),
}


def landmark_mesh(*keys: str) -> env.EnvMesh:
    return env.EnvMesh(env.mats_from_linear({k: LANDMARK_MATS[k] for k in keys}))


def gltf_point(p):
    """glTF (Y-up, +Z front) -> Blender (Z-up, -Y front)."""
    return (p[0], -p[2], p[1])


def landmark_markers(interact, lo, hi, collider="Collider_1-convcolonly"):
    """The shipped Interact point and collider box, given in glTF coordinates as the old GLBs store them."""
    centre = ((lo[0] + hi[0]) / 2, -(lo[2] + hi[2]) / 2, (lo[1] + hi[1]) / 2)
    size = (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1])
    return [env.add_empty("Interact", gltf_point(interact)), env.add_collider_box(collider, centre, size)]


def blob(rx, ry, n=7, seed=None):
    rng = random.Random(seed)
    return [(math.cos(k * math.tau / n) * rx * (1 + rng.uniform(-0.12, 0.12) if seed is not None else 1),
             math.sin(k * math.tau / n) * ry * (1 + rng.uniform(-0.12, 0.12) if seed is not None else 1)) for k in range(n)]


def ring_of_stones(m, centre, radius, count, size, mat, top_mat=None, sides=4, squash=1.0, seed=0):
    rng = random.Random(seed)
    for k in range(count):
        a = k * math.tau / count + rng.uniform(-0.15, 0.15)
        s = size * rng.uniform(0.8, 1.2)
        m.faceted_chunk((centre[0] + math.cos(a) * radius, centre[1] + math.sin(a) * radius * squash, centre[2] + s * 0.4),
                        (s, s * 0.8, s * 0.7), mat, top_mat=top_mat, sides=sides, rot_z=a, jag=0.3, seed=seed + k)


def build_landmark_first_hearth_stones():
    """Home signature: a trilithon of mossed slate over the ember-lit ring of the first hearth."""
    m = landmark_mesh("slate_light", "slate_dark", "moss", "glow", "char", "bone")
    for side in (-1, 1):
        m.faceted_chunk((side * 1.0, 0.2, 1.9), (0.42, 0.34, 1.95), "slate_light", top_mat="moss", sides=6,
                        bevel=0.12, jag=0.22, lean=(-0.03 * side, 0.0), seed=7100 + side)
        m.faceted_chunk((side * 2.2, 0.85, 1.15), (0.36, 0.3, 1.2), "slate_dark", top_mat="moss", sides=5,
                        bevel=0.14, jag=0.3, lean=(0.22 * side, 0.08), seed=7110 + side)
    m.faceted_chunk((0.0, 0.2, 4.08), (1.62, 0.4, 0.24), "slate_light", top_mat="moss", sides=6, rot_z=0.03,
                    bevel=0.25, jag=0.18, seed=7120)
    m.faceted_chunk((-0.6, 2.0, 0.28), (1.1, 0.42, 0.3), "slate_dark", top_mat="moss", sides=6, rot_z=0.35, jag=0.3, seed=7121)
    # The hearth: a ring of fire-cracked stones round an ash bed, two charred logs and live embers.
    hearth = (0.0, -2.6, 0.0)
    ring_of_stones(m, hearth, 0.78, 9, 0.2, "slate_dark", sides=4, seed=7130)
    m.decal((hearth[0], hearth[1], 0.03), (0, 0, 1), blob(0.62, 0.62, 8, seed=7140), "char", lift=0.04)
    m.gnarled_pole((-0.45, -2.45, 0.1), (0.4, -2.8, 0.14), 0.07, 0.06, "char", segs=5, steps=2, bend=0.05, seed=7141)
    m.gnarled_pole((-0.2, -3.05, 0.12), (0.3, -2.25, 0.1), 0.065, 0.055, "char", segs=5, steps=2, bend=0.05, seed=7142)
    for k, (x, y) in enumerate(((0.05, -2.6), (-0.18, -2.5), (0.2, -2.72))):
        m.faceted_chunk((x, y, 0.09), (0.09, 0.07, 0.05), "glow", sides=4, jag=0.3, seed=7150 + k)
    # An antler laid at the foot of the right upright as an offering.
    m.curved_horn((0.75, -0.35, 0.05), (-0.3, -1.0, 0.25), (0.0, 0.0, 1.0), 0.75, 0.045, 0.02, "bone", tines=2, seed=7160)
    for k, (x, y) in enumerate(((-1.7, -0.9), (1.9, -1.3), (-0.6, 1.4))):
        m.faceted_chunk((x, y, 0.05), (0.22, 0.16, 0.08), "slate_dark", sides=4, jag=0.35, seed=7170 + k)
    stage = m.build_object("Stage_Main", max_ao_dist=1.6, ground_ao_height=0.5, ray_count=20)
    return [stage] + landmark_markers((0, 0.95, 1.75), (-1.4, 0, -1.3), (1.4, 4.2, 1.3))


def build_landmark_amber_steps():
    """Forest: natural slate ledges stepping up to a resinous pine stump, amber resin glowing in the seams."""
    m = landmark_mesh("slate_light", "slate_dark", "moss", "glow", "bark")
    steps = [(-1.35, -1.25, 0.6, 1.25), (-0.55, -0.6, 1.35, 1.1), (0.25, -0.05, 2.15, 1.0),
             (0.9, 0.55, 2.95, 0.9), (1.35, 1.15, 3.75, 0.75)]
    for i, (x, y, h, r) in enumerate(steps):
        m.faceted_chunk((x, y, h / 2 - 0.1), (r, r * 0.8, h / 2 + 0.05), "slate_dark" if i % 2 else "slate_light",
                        top_mat="moss", sides=7, rot_z=0.4 * i, bevel=0.08, jag=0.25, seed=7200 + i)
    # Amber nodules where resin has wept from the seams and set.
    # Each sits on a step's front edge, half proud of the rock.
    for k, (x, y, z, r) in enumerate(((-1.1, -2.0, 0.55, 0.2), (-0.35, -1.42, 1.3, 0.22), (0.45, -0.78, 2.1, 0.2),
                                       (1.05, -0.1, 2.9, 0.18), (-2.25, -0.95, 0.35, 0.16), (1.95, 0.35, 1.85, 0.17),
                                       (0.65, -1.95, 0.1, 0.14), (-1.7, -1.55, 0.62, 0.13), (1.6, 0.95, 3.72, 0.15))):
        m.faceted_chunk((x, y, z), (r, r * 0.85, r * 0.75), "glow", sides=5, jag=0.35, seed=7210 + k)
    # The resinous stump at the top, its roots gripping down over the steps.
    top = (1.35, 1.15, 3.7)
    m.gnarled_pole(top, (top[0] + 0.05, top[1] + 0.05, top[2] + 0.95), 0.3, 0.24, "bark", segs=6, steps=2, bend=0.05, seed=7220)
    m.faceted_chunk((top[0] + 0.05, top[1] + 0.05, top[2] + 0.98), (0.2, 0.18, 0.05), "glow", sides=6, jag=0.15, seed=7221)
    for k, (dx, dy, dz) in enumerate(((-0.9, -0.5, -1.0), (0.7, -0.6, -1.4), (0.2, 0.9, -1.2))):
        m.gnarled_pole((top[0], top[1], top[2] + 0.1), (top[0] + dx, top[1] + dy, top[2] + dz), 0.12, 0.05, "bark",
                       segs=5, steps=2, bend=0.12, seed=7230 + k)
    for k, (x, y, s) in enumerate(((-2.2, 0.6, 0.45), (2.3, -1.4, 0.38), (-0.1, 1.9, 0.5))):
        m.faceted_chunk((x, y, s * 0.5), (s, s * 0.85, s * 0.6), "slate_dark", top_mat="moss", sides=6, jag=0.3, seed=7240 + k)
    stage = m.build_object("Stage_Main", max_ao_dist=1.6, ground_ao_height=0.5, ray_count=20)
    return [stage] + landmark_markers((0, 0.95, 1.75), (-1.4, 0, -1.3), (1.4, 4.2, 1.3))


def build_landmark_valley_crown_vista():
    """Home lookout: a limestone tor crowned with a ring of upright stones and a strap-flagged sighting pole."""
    m = landmark_mesh("lime_light", "lime_dark", "slate_light", "slate_dark", "timber", "strap")
    # A weathered tor: joint-split blocks, each tilted and offset, rather than even tiers.
    blocks = [((0.0, 0.1, 0.45), (1.45, 1.25, 0.6), 0.0, (0.0, 0.0)), ((-0.25, 0.05, 1.35), (1.2, 1.05, 0.42), 0.5, (0.12, -0.08)),
              ((0.3, 0.2, 1.3), (0.75, 0.8, 0.45), 1.1, (-0.15, 0.1)), ((0.05, 0.15, 2.15), (1.0, 0.9, 0.42), 0.9, (0.1, 0.1)),
              ((-0.05, 0.1, 2.85), (0.8, 0.72, 0.32), 1.6, (-0.12, 0.05))]
    for k, (c, r, rot, tilt) in enumerate(blocks):
        m.faceted_chunk(c, r, "lime_light" if k % 2 else "lime_dark", top_mat="lime_light", sides=7, rot_z=rot,
                        bevel=0.18, jag=0.35, top_tilt=tilt, seed=7300 + k)
    cx, cy, cz = 0.0, 0.1, 3.12
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        m.faceted_chunk((cx + math.cos(a) * 0.55, cy + math.sin(a) * 0.48, cz + 0.22), (0.17, 0.11, 0.27), "slate_light",
                        sides=5, bevel=0.25, jag=0.3, rot_z=a, lean=(math.cos(a) * 0.1, math.sin(a) * 0.1), seed=7310 + k)
    pole_top = (cx + 0.1, cy + 0.05, cz + 1.65)
    m.gnarled_pole((cx, cy, cz - 0.1), pole_top, 0.06, 0.04, "timber", segs=5, steps=2, bend=0.06, seed=7320)
    for k, (length, droop) in enumerate(((0.75, -0.3), (0.55, -0.42))):
        z = pole_top[2] - 0.12 - k * 0.22
        m.strip([(pole_top[0], pole_top[1], z), (pole_top[0] + length * 0.5, pole_top[1] - 0.1, z + droop * 0.3),
                 (pole_top[0] + length, pole_top[1] - 0.05, z + droop)], 0.09, 0.012, "strap",
                side=(0.0, 0.0, 1.0), taper=0.4)
    # Fallen blocks against the front make a scramble up, a wayfinder cairn and loose blocks.
    for k, (x, y, z, s) in enumerate(((-0.55, -1.35, 0.28, 0.42), (0.1, -1.15, 0.7, 0.36))):
        m.faceted_chunk((x, y, z), (s, s * 0.75, s * 0.7), "lime_dark", top_mat="lime_light", sides=6, rot_z=k, jag=0.3, seed=7330 + k)
    for k, s in enumerate((0.32, 0.25, 0.19, 0.13)):
        m.faceted_chunk((1.85, -1.3, 0.1 + sum((0.32, 0.25, 0.19, 0.13)[:k]) * 0.95), (s, s * 0.85, s * 0.5), "slate_dark",
                        sides=5, rot_z=k, jag=0.3, seed=7340 + k)
    for k, (x, y, s) in enumerate(((-2.0, 0.9, 0.5), (1.6, 1.6, 0.42), (-1.5, -1.6, 0.3))):
        m.faceted_chunk((x, y, s * 0.45), (s, s * 0.85, s * 0.6), "lime_dark", top_mat="lime_light", sides=6, jag=0.3, seed=7350 + k)
    stage = m.build_object("Stage_Main", max_ao_dist=1.6, ground_ao_height=0.5, ray_count=20)
    return [stage] + landmark_markers((0, 0.95, 1.65), (-1.3, 0, -1.2), (1.3, 3.6, 1.2))


def build_landmark_sunfall_clearing():
    """Forest: a leaning sun-stone, an altar slab painted with the sun, a timber sighting frame and a marker ring."""
    m = landmark_mesh("slate_light", "slate_dark", "lime_light", "timber", "strap")
    m.faceted_chunk((0.35, 0.55, 1.75), (0.5, 0.36, 1.8), "slate_light", sides=6, bevel=0.3, jag=0.25,
                    lean=(-0.12, 0.18), top_tilt=(0.4, 0.0), seed=7400)
    m.faceted_chunk((-0.1, -0.45, 0.28), (1.0, 0.55, 0.3), "lime_light", sides=7, rot_z=0.15, bevel=0.2, jag=0.15, seed=7410)
    sun = (-0.1, -0.45, 0.6)
    m.decal(sun, (0, 0, 1), blob(0.24, 0.24, 8), "strap", lift=0.012)
    for k in range(8):
        a = k * math.tau / 8
        m.decal((sun[0] + math.cos(a) * 0.43, sun[1] + math.sin(a) * 0.43, sun[2]), (0, 0, 1),
                [(-0.12, -0.035), (0.12, -0.035), (0.12, 0.035), (-0.12, 0.035)], "strap", rot=a, lift=0.012)
    # The sighting frame the setting sun is watched through.
    for side in (-1, 1):
        m.gnarled_pole((side * 0.95, 0.95, -0.1), (side * 0.9, 0.95, 2.6), 0.08, 0.06, "timber", segs=5, steps=2, bend=0.04, seed=7420 + side)
    m.gnarled_pole((-1.15, 0.95, 2.45), (1.15, 0.95, 2.5), 0.07, 0.06, "timber", segs=5, steps=2, bend=0.03, seed=7425)
    for side in (-1, 1):
        x = side * 0.9
        m.strip([(x, 0.9, 2.42), (x + 0.04 * side, 0.85, 2.0), (x + 0.1 * side, 0.82, 1.6)], 0.08, 0.012, "strap",
                side=(1.0, 0.0, 0.0), taper=0.5)
    ring_of_stones(m, (0.0, 0.0, 0.0), 2.35, 7, 0.24, "slate_dark", sides=4, squash=0.95, seed=7430)
    stage = m.build_object("Stage_Main", max_ao_dist=1.6, ground_ao_height=0.5, ray_count=20)
    return [stage] + landmark_markers((0, 0.95, 1.65), (-1.3, 0, -1.2), (1.3, 3.6, 1.2))


def build_landmark_hearthspring():
    """Home: a warm spring in a travertine rim, an overflow basin in front and mossless slate boulders behind."""
    m = landmark_mesh("water", "slate_dark", "lime_light", "lime_dark")
    rng = random.Random(7500)
    for k in range(11):
        a = k * math.tau / 11 + rng.uniform(-0.1, 0.1)
        x, y = math.cos(a) * 1.55, math.sin(a) * 1.35
        m.faceted_chunk((x, y, 0.16), (0.55, 0.36, 0.22), "lime_light", top_mat="lime_light", sides=5,
                        rot_z=a + math.pi / 2, bevel=0.4, jag=0.2, seed=7501 + k)
    m.faceted_chunk((0.0, 0.0, -0.05), (1.45, 1.25, 0.12), "lime_dark", sides=9, bevel=0.3, jag=0.1, seed=7515)
    m.decal((0.0, 0.0, 0.3), (0, 0, 1), blob(1.42, 1.22, 10, seed=7516), "water", lift=0.015)
    # The overflow: a lower travertine lip and its small pool.
    basin = (-0.9, -1.85, 0.0)
    for k in range(5):
        a = math.pi + k * math.pi / 4 - 0.1
        m.faceted_chunk((basin[0] + math.cos(a) * 0.62, basin[1] + math.sin(a) * 0.45, 0.08), (0.3, 0.2, 0.12),
                        "lime_light", sides=5, rot_z=a + math.pi / 2, bevel=0.4, jag=0.2, seed=7520 + k)
    m.decal((basin[0], basin[1] + 0.05, 0.13), (0, 0, 1), blob(0.55, 0.4, 8, seed=7526), "water", lift=0.01)
    for k, (x, y, s) in enumerate(((0.9, 1.65, 0.48), (-0.6, 1.9, 0.4), (1.85, 0.55, 0.36), (-1.95, 0.75, 0.3))):
        m.faceted_chunk((x, y, s * 0.55), (s, s * 0.8, s * 0.7), "slate_dark", sides=6, rot_z=k, jag=0.3, seed=7530 + k)
    for k, (x, y) in enumerate(((0.35, -1.75), (0.85, -2.1))):
        m.faceted_chunk((x, y, 0.05), (0.2, 0.17, 0.07), "lime_light", sides=5, jag=0.25, seed=7540 + k)
    stage = m.build_object("Stage_Main", max_ao_dist=1.2, ground_ao_height=0.3, ray_count=20)
    return [stage] + landmark_markers((0, 0.95, 2.45), (-2.1, 0, -2.0), (2.1, 1.0, 2.0))


def build_landmark_fallow_rib_cage():
    """Home: the half-buried skeleton of a giant mammoth; ribs arch from the ground, a tusk curls up at the skull."""
    m = landmark_mesh("lime_dark", "lime_light", "bone")
    # The beast lies on its side: the spine runs along the back (+Y), the ribs arch up and over to the front,
    # their tips sunk in the ground. One is snapped short.
    for i, x in enumerate((-1.5, -0.75, 0.0, 0.75, 1.45)):
        rise = 4.4 - abs(x) * 0.7
        m.arc_tube((x, 1.15, 0.25), (x + 0.1, 0.1, rise), (x + 0.15, -1.35, -0.12), 0.12, 0.05, "bone",
                   segs=5, steps=6, end=0.62 if i == 3 else 1.0, seed=7600 + i)
        m.faceted_chunk((x + 0.37, 1.2, 0.18), (0.24, 0.2, 0.18), "bone", sides=5, rot_z=0.2 * i, jag=0.25, seed=7620 + i)  # vertebra
        m.faceted_chunk((x + 0.37, 1.32, 0.42), (0.07, 0.06, 0.17), "bone", sides=4, jag=0.2, seed=7625 + i)  # spinous process
    # Skull and tusk at the front-left end, half sunk in the limestone.
    m.faceted_chunk((-2.55, -0.35, 0.35), (0.62, 0.5, 0.45), "bone", sides=6, rot_z=0.4, bevel=0.35, jag=0.2, seed=7630)
    m.curved_horn((-2.65, -0.75, 0.32), (-0.35, -1.0, 0.1), (0.4, 0.2, 1.0), 2.0, 0.12, 0.04, "bone", tines=0, seed=7631)
    m.curved_horn((-2.25, -0.85, 0.25), (0.15, -1.0, 0.05), (0.2, 0.3, 1.0), 1.1, 0.1, 0.035, "bone", tines=0, seed=7632)
    for k, (x, y, rx, ry, rz) in enumerate(((-2.4, 0.45, 0.95, 0.7, 0.3), (2.3, 0.6, 0.8, 0.9, 0.25),
                                            (0.1, 1.75, 1.7, 0.45, 0.22), (0.3, -1.55, 1.5, 0.32, 0.12))):
        m.faceted_chunk((x, y, rz * 0.3), (rx, ry, rz), "lime_dark", top_mat="lime_light", sides=7, rot_z=0.3 * k,
                        bevel=0.45, jag=0.25, seed=7640 + k)
    stage = m.build_object("Stage_Main", max_ao_dist=1.4, ground_ao_height=0.4, ray_count=20)
    return [stage] + landmark_markers((0, 0.95, 2.05), (-1.7, 0, -1.6), (1.7, 2.5, 1.6))


def build_landmark_dawnroot():
    """Forest signature: an ancient giant whose roots arch above the ground. Base_Trunk and Canopy_Crown nodes."""
    m = landmark_mesh("bark_dark", "bark", "wood")
    spine = m.flared_trunk((0.0, 0.0, -0.15), (0.15, -0.1, 5.0), 0.85, 0.5, "bark", segs=8, steps=5, flare=2.1,
                           lobes=5, bend=0.06, seed=7700)
    # The hollow at its foot that gives the tree its name: first light falls into it.
    m.faceted_chunk((0.15, -0.92, 0.7), (0.42, 0.18, 0.62), "bark_dark", sides=6, bevel=0.3, jag=0.15, seed=7705)
    for k in range(6):
        a = k * math.tau / 6 + 0.35
        start = (math.cos(a) * 0.7, math.sin(a) * 0.7, 0.9)
        mid = (math.cos(a) * 1.6, math.sin(a) * 1.6, 0.6)
        end = (math.cos(a) * 2.5, math.sin(a) * 2.5, -0.1)
        m.gnarled_pole(start, mid, 0.32, 0.2, "bark" if k % 2 else "bark_dark", segs=5, steps=2, bend=0.1, seed=7710 + k)
        m.gnarled_pole(mid, end, 0.2, 0.1, "bark" if k % 2 else "bark_dark", segs=5, steps=2, bend=0.1, seed=7720 + k)
    top = spine[-1]
    limbs = []
    for k, (a, reach, z) in enumerate(((0.2, 1.9, 6.4), (1.5, 1.7, 6.9), (2.8, 2.0, 6.2), (4.1, 1.8, 6.7), (5.3, 1.6, 6.5))):
        end = (top.x + math.cos(a) * reach, top.y + math.sin(a) * reach, z)
        m.gnarled_pole((top.x, top.y, top.z - 0.4), end, 0.3, 0.12, "bark", segs=5, steps=2, bend=0.15, seed=7730 + k)
        limbs.append(end)
    m.gnarled_pole((spine[3].x, spine[3].y, spine[3].z), (spine[3].x + 0.7, spine[3].y - 0.4, spine[3].z + 0.3),
                   0.16, 0.13, "bark", segs=5, steps=1, bend=0.0)
    m.faceted_chunk((spine[3].x + 0.71, spine[3].y - 0.405, spine[3].z + 0.3), (0.12, 0.12, 0.03), "wood", sides=5, seed=7740)
    trunk = m.build_object("Base_Trunk", max_ao_dist=1.8, ground_ao_height=0.6, ray_count=20)

    c = landmark_mesh("canopy", "canopy_lit")
    rng = random.Random(7750)
    clumps = [(e[0], e[1], e[2] + 0.2, 1.25) for e in limbs]
    for k in range(6):
        a = k * math.tau / 6 + 0.5
        clumps.append((top.x + math.cos(a) * 1.1, top.y + math.sin(a) * 1.1, 7.15 + rng.uniform(-0.2, 0.2), 1.15))
    clumps += [(top.x, top.y, 7.6, 1.2), (top.x + 0.6, top.y + 0.4, 5.9, 1.0), (top.x - 0.7, top.y - 0.5, 5.85, 1.0)]
    for k, (x, y, z, r) in enumerate(clumps):
        c.leaf_clump((x, y, z), r, "canopy", "canopy_lit", flatten=0.62, seed=7760 + k)
    crown = c.build_object("Canopy_Crown", max_ao_dist=2.0, ground_ao_height=0.1, ray_count=18)
    return [trunk, crown]


def build_landmark_deercall_falls():
    """Forest: a mossed slate step whose stream falls into a plunge pool, an antlered stag skull on a cairn beside it."""
    m = landmark_mesh("water", "slate_dark", "moss", "slate_light", "bone")
    m.strata_stack((0.0, 0.75, -0.1), (3.8, 2.3, 3.6), 4, ["slate_dark", "slate_light", "slate_dark", "slate_light"],
                   top_mat="moss", sides=9, shift=0.05, taper=0.06, bevel=0.14, jag=0.24, seed=7800)
    m.faceted_chunk((0.0, -0.35, 3.42), (0.65, 0.55, 0.16), "slate_light", top_mat="moss", sides=6, jag=0.2, seed=7810)
    m.strip([(0.0, -0.9, 3.45), (0.0, -1.0, 3.2), (0.0, -1.08, 2.4), (0.0, -1.12, 1.4), (0.0, -1.16, 0.5), (0.0, -1.25, 0.1)],
            0.85, 0.07, "water", side=(1.0, 0.0, 0.0), taper=1.45)
    m.strip([(0.0, 0.2, 3.52), (0.0, -0.5, 3.52), (0.0, -0.9, 3.47)], 0.7, 0.05, "water", side=(1.0, 0.0, 0.0), taper=1.2)
    pool = (0.0, -1.75, 0.0)
    m.decal((pool[0], pool[1], 0.07), (0, 0, 1), blob(1.25, 0.8, 10, seed=7820), "water", lift=0.015)
    ring_of_stones(m, pool, 1.15, 7, 0.26, "slate_dark", top_mat="moss", sides=5, squash=0.72, seed=7821)
    m.faceted_chunk((0.35, -1.45, 0.1), (0.25, 0.2, 0.14), "slate_light", sides=5, jag=0.3, seed=7830)  # splash rock
    for k, (x, y, s) in enumerate(((-2.15, 0.1, 0.62), (2.1, -0.2, 0.55))):
        m.faceted_chunk((x, y, s * 0.6), (s, s * 0.9, s * 0.8), "slate_dark", top_mat="moss", sides=6, jag=0.3, seed=7840 + k)
    # The deer-call: a stag's skull and antlers set on a cairn by the pool.
    cairn = (1.75, -1.55)
    for k, s in enumerate((0.28, 0.2, 0.14)):
        m.faceted_chunk((cairn[0], cairn[1], 0.08 + k * 0.24), (s, s * 0.85, 0.13), "slate_light", sides=5, rot_z=k, jag=0.3, seed=7850 + k)
    skull = (cairn[0], cairn[1] - 0.05, 0.75)
    m.faceted_chunk(skull, (0.11, 0.2, 0.1), "bone", sides=5, rot_z=0.1, bevel=0.35, seed=7860)
    for side in (-1, 1):
        m.curved_horn((skull[0] + side * 0.07, skull[1] + 0.08, skull[2] + 0.05), (side * 0.8, 0.3, 1.0),
                      (side * 0.4, 0.6, -0.2), 0.7, 0.03, 0.014, "bone", tines=3, seed=7861 + side)
    stage = m.build_object("Stage_Main", max_ao_dist=1.6, ground_ao_height=0.5, ray_count=20)
    return [stage] + landmark_markers((0, 0.95, 2.05), (-1.9, 0, -1.6), (1.9, 3.6, 1.6))


def build_obsidian_cache():
    """Badlands cache: a lichened chalk cist around a heap of black obsidian cores and blades, a bound hide bundle
    and a marker stick with a red strap. One node; the world hides it once claimed."""
    m = landmark_mesh("lichen", "chalk", "obsidian", "bark", "trim", "reed")
    ring_of_stones(m, (0.0, 0.0, 0.0), 0.82, 8, 0.21, "chalk", top_mat="lichen", sides=5, squash=0.82, seed=7900)
    rng = random.Random(7910)
    for k in range(7):
        a = rng.uniform(0, math.tau)
        r = rng.uniform(0.0, 0.35)
        s = rng.uniform(0.11, 0.17)
        m.faceted_chunk((math.cos(a) * r - 0.1, math.sin(a) * r * 0.8, 0.12 + s * 0.5 * (r < 0.2)), (s, s * 0.8, s * 0.7),
                        "obsidian", sides=5, rot_z=a, bevel=0.1, jag=0.45, seed=7911 + k)
    for k in range(4):
        a = 0.5 + k * 0.7
        m.slab((0.1 + math.cos(a) * 0.2, math.sin(a) * 0.15, 0.3 + 0.03 * k), (0.28, 0.05, 0.015), "obsidian",
               rot=(0.2, 0.25, a), taper=0.5, seed=7920 + k)
    bundle = ((0.45, 0.25, 0.14), (0.75, 0.5, 0.16))
    m.gnarled_pole(bundle[0], bundle[1], 0.14, 0.12, "reed", segs=6, steps=2, bend=0.03, seed=7930)
    for u in (0.3, 0.75):
        p = tuple(bundle[0][i] + (bundle[1][i] - bundle[0][i]) * u for i in range(3))
        m.lashing_collar(p, tuple(bundle[1][i] - bundle[0][i] for i in range(3)), 0.135, 0.04, "trim", segs=6)
    stick_top = (-0.72, 0.35, 1.15)
    m.gnarled_pole((-0.7, 0.38, -0.05), stick_top, 0.035, 0.025, "bark", segs=5, steps=2, bend=0.05, seed=7940)
    m.strip([(stick_top[0], stick_top[1], 1.08), (stick_top[0] + 0.12, stick_top[1] - 0.05, 0.95),
             (stick_top[0] + 0.2, stick_top[1] - 0.06, 0.78)], 0.06, 0.01, "trim", side=(0.0, 1.0, 0.0), taper=0.5)
    obj = m.build_object("obsidian_cache", max_ao_dist=0.8, ground_ao_height=0.25, ray_count=20)
    return [obj]


def build_antler_beacon():
    """Wayfinding beacon: a chalk cairn round an oak post with malachite bands, crowned by a palmate antler rack."""
    m = landmark_mesh("lichen", "oak", "bone_fresh", "chalk", "malachite", "trim")
    rng = random.Random(8000)
    for k in range(7):
        a = k * math.tau / 7
        s = rng.uniform(0.2, 0.26)
        m.faceted_chunk((math.cos(a) * 0.42, math.sin(a) * 0.42, s * 0.55), (s, s * 0.85, s * 0.7), "chalk",
                        top_mat="lichen", sides=5, rot_z=a, jag=0.3, seed=8001 + k)
    for k in range(3):
        a = k * math.tau / 3 + 0.5
        s = 0.2
        m.faceted_chunk((math.cos(a) * 0.2, math.sin(a) * 0.2, 0.55), (s, s * 0.85, 0.16), "chalk", top_mat="lichen",
                        sides=5, rot_z=a, jag=0.3, seed=8010 + k)
    post_top = (0.0, 0.0, 2.15)
    m.gnarled_pole((0.0, 0.0, 0.0), post_top, 0.1, 0.075, "oak", segs=6, steps=3, bend=0.03, seed=8020)
    for z in (1.0, 1.35):
        m.lashing_collar((0.0, 0.0, z), (0, 0, 1), 0.092, 0.08, "malachite", segs=6)
    # The rack: a megaloceros skull plate with two palmate antlers sweeping out sideways.
    m.faceted_chunk((0.0, -0.06, 2.2), (0.12, 0.17, 0.1), "bone_fresh", sides=5, bevel=0.35, seed=8030)
    for side in (-1, 1):
        # Beam: up and out from the skull plate; the palm spreads from its upper half, tines from the palm's rim.
        beam = m.arc_tube((side * 0.1, 0.0, 2.25), (side * 0.5, 0.05, 2.4), (side * 0.72, 0.0, 2.95), 0.055, 0.035,
                          "bone_fresh", segs=5, steps=4, seed=8031 + side)
        brow = beam[1]
        m.gnarled_pole(tuple(brow), (brow.x + side * 0.05, brow.y - 0.28, brow.z + 0.12), 0.03, 0.012, "bone_fresh",
                       segs=4, steps=1, bend=0.0, seed=8033 + side)
        palm = beam[3]
        m.slab((palm.x + side * 0.08, palm.y, palm.z + 0.02), (0.42, 0.04, 0.24), "bone_fresh",
               rot=(0.0, -side * 1.05, 0.0), taper=0.15, seed=8035 + side)
        for k in range(4):
            u = (k + 0.5) / 4
            root_x = palm.x + side * (-0.12 + 0.36 * u * 0.5) + side * 0.12
            root_z = palm.z + 0.02 + (u - 0.5) * 0.38
            m.gnarled_pole((root_x + side * 0.08, palm.y, root_z), (root_x + side * (0.3 - 0.06 * k), palm.y + 0.02 * (k - 1.5), root_z + 0.12 + 0.03 * k),
                           0.022, 0.008, "bone_fresh", segs=4, steps=1, bend=0.0, seed=8040 + 4 * (side > 0) + k)
    m.strip([(0.0, 0.11, 1.9), (0.05, 0.2, 1.6), (0.08, 0.24, 1.3)], 0.08, 0.01, "trim", side=(1.0, 0.0, 0.0), taper=0.5)
    obj = m.build_object("antler_beacon", max_ao_dist=0.8, ground_ao_height=0.3, ray_count=20)
    return [obj]


def build_resource_heartwood():
    """Forest signature deposit: a felled ancient trunk, its cut end showing orange heartwood rings."""
    m = landmark_mesh("bark", "bark_dark", "heartwood", "wood", "marsh_moss")
    p0, p1 = (-1.3, 0.15, 0.48), (1.3, -0.05, 0.45)
    m.gnarled_pole(p0, p1, 0.56, 0.5, "bark", segs=8, steps=3, bend=0.04, seed=8100)
    axis = tuple(p1[i] - p0[i] for i in range(3))
    n = math.sqrt(sum(a * a for a in axis))
    nrm = tuple(a / n for a in axis)
    face = tuple(p1[i] + nrm[i] * 0.004 for i in range(3))
    m.decal(face, nrm, blob(0.47, 0.47, 8), "wood", lift=0.01)
    m.decal(tuple(face[i] + nrm[i] * 0.008 for i in range(3)), nrm, blob(0.33, 0.33, 8, seed=8101), "heartwood", lift=0.012)
    m.decal(tuple(face[i] + nrm[i] * 0.02 for i in range(3)), nrm, blob(0.06, 0.06, 5), "bark_dark", lift=0.008)
    # The torn root end: splinters of heartwood.
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        base = (p0[0] + 0.05, p0[1] + math.cos(a) * 0.3, p0[2] + math.sin(a) * 0.3)
        m.gnarled_pole(base, (base[0] - 0.25 - 0.08 * (k % 2),base[1] + math.cos(a) * 0.12, base[2] + math.sin(a) * 0.12),
                       0.09, 0.015, "heartwood" if k % 2 else "wood", segs=4, steps=1, bend=0.0, seed=8110 + k)
    for k, (x, y) in enumerate(((-0.6, 0.25), (0.35, 0.1), (-0.05, -0.3))):
        m.faceted_chunk((x, y, 0.98), (0.32, 0.2, 0.05), "marsh_moss", sides=5, rot_z=k, bevel=0.5, jag=0.25, seed=8120 + k)
    # A split plank leaning against the trunk, and chips on the ground.
    m.slab((0.65, -0.78, 0.35), (0.9, 0.08, 0.26), "heartwood", rot=(0.6, 0.0, 0.1), taper=0.1, seed=8130)
    for k, (x, y) in enumerate(((1.5, -0.5), (1.55, 0.35), (1.2, -0.9), (-0.3, -0.75))):
        m.slab((x, y, 0.025), (0.14, 0.07, 0.03), "wood", rot=(0.0, 0.0, k * 1.3), seed=8140 + k)
    m.gnarled_pole((-0.3, 0.45, 0.8), (-0.75, 1.15, 1.05), 0.1, 0.05, "bark_dark", segs=5, steps=2, bend=0.1, seed=8150)
    obj = m.build_object("resource_heartwood", max_ao_dist=1.0, ground_ao_height=0.3, ray_count=20)
    return [obj]


def build_resource_river_clay():
    """Home signature deposit: a dug river-clay bank with wet clay in the pit, rolled clay balls and a drying pot."""
    m = landmark_mesh("silt", "clay", "clay_wet")
    m.faceted_chunk((0.15, 0.35, 0.12), (1.15, 0.75, 0.3), "silt", top_mat="clay", sides=8, rot_z=0.2, bevel=0.4, jag=0.2, seed=8200)
    m.faceted_chunk((-0.55, 0.65, 0.2), (0.55, 0.45, 0.42), "clay", top_mat="silt", sides=6, rot_z=0.5, bevel=0.35, jag=0.25, seed=8201)
    pit = (0.25, -0.25, 0.3)
    m.decal(pit, (0, 0, 1), blob(0.55, 0.38, 9, seed=8210), "clay_wet", lift=0.02)
    for k in range(3):
        m.decal((pit[0] - 0.25 + k * 0.17, pit[1] + 0.05, pit[2] + 0.012), (0, 0, 1),
                [(-0.035, -0.12), (0.035, -0.12), (0.03, 0.12), (-0.03, 0.12)], "clay", rot=0.25, lift=0.006)
    for k, (x, y) in enumerate(((-0.95, -0.45), (-0.75, -0.6), (-0.86, -0.43))):
        m.faceted_chunk((x, y, 0.08 + 0.12 * (k == 2)), (0.09, 0.09, 0.08), "clay_wet", sides=5, bevel=0.45, seed=8220 + k)
    # A coil pot drying, mouth up, beside the pit.
    pot = (0.95, -0.7)
    rings = []
    for z, r in ((0.0, 0.1), (0.1, 0.16), (0.22, 0.17), (0.32, 0.12), (0.36, 0.13)):
        rings.append([(pot[0] + math.cos(j * math.tau / 7) * r, pot[1] + math.sin(j * math.tau / 7) * r, z) for j in range(7)])
    m.loft(rings, "clay", cap_bot=False, cap_top=True)
    for k, (x, y, s) in enumerate(((1.2, 0.55, 0.16), (-1.2, 0.2, 0.13))):
        m.faceted_chunk((x, y, s * 0.4), (s, s * 0.8, s * 0.6), "silt", sides=5, jag=0.3, seed=8230 + k)
    obj = m.build_object("resource_river_clay", max_ao_dist=0.9, ground_ao_height=0.25, ray_count=20)
    return [obj]


# ---------------------------------------------------------------------------------------------------------------
# Phase 2: bone shrines and ritual sites (WorldSites shrine contract) and the ford shingle palette
# ---------------------------------------------------------------------------------------------------------------

# Shipped linear colours for the shrine materials; Ember and Flame keep their emissive strength.
SHRINE_MATS = {
    "lime_light": ("Mat_Cave_Lime_Light", (0.31, 0.32, 0.29), 0.94),
    "lime_dark": ("Mat_Cave_Lime_Dark", (0.16, 0.17, 0.16), 0.94),
    "moss": ("Mat_Cave_Moss_Cap", (0.13, 0.26, 0.12), 0.94),
    "bone": ("Mat_Cave_Bone_Aged", (0.68, 0.60, 0.45), 0.94),
    "slate_light": ("Mat_Cave_Slate_Light", (0.36, 0.39, 0.43), 0.94),
    "slate_dark": ("Mat_Cave_Slate_Dark", (0.18, 0.20, 0.23), 0.94),
    "slate_ward": ("Mat_Cave_Slate_Ward", (0.28, 0.31, 0.35), 0.94),
    "basalt": ("Mat_Cave_Basalt_Mid", (0.16, 0.14, 0.15), 0.94),
    "basalt_dark": ("Mat_Cave_Basalt_Dark", (0.07, 0.06, 0.07), 0.94),
    "ochre_light": ("Mat_Cave_Ochre_Light", (0.58, 0.28, 0.14), 0.94),
    "ochre_dark": ("Mat_Cave_Ochre_Dark", (0.34, 0.16, 0.09), 0.94),
    "timber": ("Mat_Shrine_Dark_Timber", (0.11, 0.07, 0.045), 0.94),
    "char": ("Mat_Shrine_Char_Wood", (0.05, 0.04, 0.04), 0.94),
    "hide": ("Mat_RedHideBinding", (0.64, 0.16, 0.08), 0.94),
    "glow": ("Mat_Shrine_Rune_Glow", (0.86, 0.16, 0.06), 0.94, (0.559, 0.104, 0.039)),
    "ember": ("Mat_Shrine_Shrine_Ember", (0.95, 0.24, 0.03), 0.94, (1.0, 0.2526, 0.0316), 1.425),
    "flame": ("Mat_Shrine_Shrine_Flame", (1.0, 0.56, 0.1), 0.94, (1.0, 0.56, 0.1), 2.4),
}
SHRINE_AO = dict(max_ao_dist=1.6, ground_ao_height=0.5, ray_count=20)
DETAIL_AO = dict(max_ao_dist=0.5, ground_ao_height=0.2, ray_count=12)


def _at(p, yaw, dx=0.0, dy=0.0, dz=0.0):
    """p moved dx to the right, dy forward and dz up, for a piece facing `yaw` (0 faces the front, -Y)."""
    c, s = math.cos(yaw), math.sin(yaw)
    return (p[0] + c * dx + s * dy, p[1] + s * dx - c * dy, p[2] + dz)


def _fwd(yaw, up=0.0):
    return (math.sin(yaw), -math.cos(yaw), up)


EYE = [(-0.045, 0.0), (0.0, -0.028), (0.045, 0.0), (0.0, 0.034)]
SKULL_SCALE = 1.4  # skulls are drawn larger than life so they read at the camera's usual distance


def skull_eyes(m, p, yaw, s, mat, lift):
    s *= SKULL_SCALE
    for side in (-1, 1):
        m.decal(_at(p, yaw, side * 0.085 * s, 0.125 * s, 0.2 * s), _fwd(yaw, 0.45), [(x * s, y * s) for x, y in EYE],
                mat, rot=-0.35 * side, lift=lift * s)


def skull(m, p, yaw, s=1.0, horns=False, seed=0, mat="bone"):
    """An animal skull resting at p, muzzle towards yaw: cranium, tapering muzzle, sunken eyes (46 tris; 146 horned)."""
    eye_s = s
    s *= SKULL_SCALE
    m.faceted_chunk(_at(p, yaw, 0.0, -0.04 * s, 0.15 * s), (0.2 * s, 0.19 * s, 0.15 * s), mat, sides=5, rot_z=yaw,
                    bevel=0.42, jag=0.15, seed=seed)
    m.slab(_at(p, yaw, 0.0, 0.2 * s, 0.09 * s), (0.15 * s, 0.32 * s, 0.12 * s), mat, rot=(0.0, 0.0, yaw), taper=0.35,
           seed=seed + 1)
    skull_eyes(m, p, yaw, eye_s, "char", 0.02)
    if horns:
        f = _fwd(yaw)
        for side in (-1, 1):
            r = _at((0, 0, 0), yaw, side, 0.0, 0.0)
            m.curved_horn(_at(p, yaw, side * 0.16 * s, -0.06 * s, 0.22 * s), (r[0], r[1], 0.3),
                          (f[0] * 0.7, f[1] * 0.7, 0.7), 0.6 * s, 0.065 * s, 0.015 * s, mat, tines=0, seed=seed + 3 + side)


def skull_at_cranium(m, centre, yaw, s=1.0, horns=False, seed=0):
    """A skull whose cranium is centred on `centre` (impaled on a pole); returns its resting point for skull_eyes."""
    p = skull_at_cranium_point((centre, yaw, s))
    skull(m, p, yaw, s, horns, seed)
    return p


GLYPHS = {
    "trident": [((0, -0.5), (0, 0.35)), ((0, 0.02), (-0.3, 0.45)), ((0, 0.02), (0.3, 0.45))],
    "chevrons": [((-0.3, 0.4), (0, 0.08)), ((0, 0.08), (0.3, 0.4)), ((-0.3, -0.05), (0, -0.37)), ((0, -0.37), (0.3, -0.05))],
    "zigzag": [((-0.45, -0.2), (-0.22, 0.2)), ((-0.22, 0.2), (0, -0.2)), ((0, -0.2), (0.22, 0.2)), ((0.22, 0.2), (0.45, -0.2))],
    "spiral": [((-0.08, 0.0), (0.12, 0.0)), ((0.12, -0.02), (0.12, 0.2)), ((0.14, 0.2), (-0.24, 0.2)), ((-0.24, 0.22), (-0.24, -0.3)),
               ((-0.26, -0.3), (0.36, -0.3)), ((0.36, -0.32), (0.36, 0.44))],
    "eye": [((-0.45, 0), (0, 0.27)), ((0, 0.27), (0.45, 0)), ((0.45, 0), (0, -0.27)), ((0, -0.27), (-0.45, 0)), ((0, -0.06), (0, 0.06))],
}


def glyph(m, origin, normal, kind, size, mat, lift=0.015, width=0.1):
    """A painted or carved sign made of strokes (6 triangles a stroke) on a flat face."""
    u, v, n = m._plane_basis(normal)
    o = env.Vector(origin)
    for (ax, ay), (bx, by) in GLYPHS[kind]:
        dx, dy = (bx - ax) * size, (by - ay) * size
        length = math.hypot(dx, dy) + width * size
        w = width * size
        c = o + u * ((ax + bx) * 0.5 * size) + v * ((ay + by) * 0.5 * size)
        m.decal(tuple(c), normal, [(-w / 2, -length / 2), (w / 2, -length / 2), (w / 2, length / 2), (-w / 2, length / 2)],
                mat, rot=math.atan2(-dx, dy), lift=lift)


def flame(m, p, h, r, seed, tongues=2):
    """Twisting four-sided flame tongues (32 tris each): a bright core and shorter ember tongues around it."""
    rng = random.Random(seed)
    for k in range(tongues):
        a = rng.uniform(0.0, math.tau)
        off = 0.0 if k == 0 else r * 0.6
        base = (p[0] + math.cos(a) * off, p[1] + math.sin(a) * off, p[2])
        hh = h * (1.0 if k == 0 else rng.uniform(0.5, 0.7))
        rr = r * (1.0 if k == 0 else 0.7)
        lean = (rng.uniform(-0.18, 0.18) * hh, rng.uniform(-0.18, 0.18) * hh)
        rings = []
        for t, sc in ((0.0, 0.8), (0.35, 1.0), (0.7, 0.45), (1.0, 0.03)):
            tw = t * 1.3 + k
            c = (base[0] + lean[0] * t * t, base[1] + lean[1] * t * t, base[2] + hh * t)
            rings.append([(c[0] + math.cos(tw + j * math.tau / 4) * rr * sc, c[1] + math.sin(tw + j * math.tau / 4) * rr * sc, c[2])
                          for j in range(4)])
        m.loft(rings, "flame" if k == 0 else "ember")


def embers(m, p, spread, n, seed, size=0.09, mat="ember"):
    rng = random.Random(seed)
    for k in range(n):
        a = rng.uniform(0.0, math.tau)
        d = rng.uniform(0.3, 1.0) * spread
        m.faceted_chunk((p[0] + math.cos(a) * d, p[1] + math.sin(a) * d, p[2] + size * 0.35), (size, size * 0.8, size * 0.5),
                        mat, sides=4, bevel=0.4, jag=0.3, rot_z=a, seed=seed + k)


def char_logs(m, p, length, seed):
    for k, a in enumerate((0.4, 2.1)):
        d = (math.cos(a) * length / 2, math.sin(a) * length / 2)
        m.gnarled_pole((p[0] - d[0], p[1] - d[1], p[2] + 0.03), (p[0] + d[0], p[1] + d[1], p[2] + 0.06 + 0.03 * k), 0.05, 0.04,
                       "char", segs=4, steps=1, bend=0.0, seed=seed + k)


def small_bone(m, p, yaw, length, seed, r=0.05):
    d = _at((0, 0, 0), yaw, 0.0, length / 2, 0.0)
    m.gnarled_pole((p[0] - d[0], p[1] - d[1], p[2]), (p[0] + d[0], p[1] + d[1], p[2] + 0.02), r, r * 0.8, "bone",
                   segs=4, steps=1, bend=0.0, seed=seed)


def hanging_charm(m, top, drop, seed, bone=True):
    """A hide cord hanging from `top` with a bone tied at its end."""
    end = (top[0] + 0.03, top[1], top[2] - drop)
    m.strip([top, end], 0.035, 0.012, "hide", side=(1.0, 0.0, 0.0))
    if bone:
        m.gnarled_pole((end[0], end[1], end[2] + 0.02), (end[0] + 0.02, end[1] + 0.01, end[2] - 0.3), 0.032, 0.022, "bone",
                       segs=4, steps=1, bend=0.0, seed=seed)


def lying_stone(m, p, length, yaw, mat, seed, width=0.36, thick=0.26, top_mat=None):
    """A standing stone fallen on its side."""
    m.faceted_chunk((p[0], p[1], p[2] + thick * 0.55), (length / 2, width, thick), mat, top_mat=top_mat, sides=5, rot_z=yaw,
                    bevel=0.25, jag=0.25, seed=seed)


def tier_stone(m, p, yaw, kind, seed):
    """TierMark_1/2: a slate marker stone at the shrine's front corner with a glowing sign on its face (30 tris)."""
    m.slab((p[0], p[1], p[2] + 0.3), (0.36, 0.2, 0.68), "slate_dark", rot=(0.0, 0.0, yaw), taper=0.3, seed=seed)
    glyph(m, _at(p, yaw, 0.0, 0.086, 0.36), _fwd(yaw, 0.045), kind, 0.34, "glow", lift=0.02)


def assemble_shrine(structure, fire, ash, ruin, tier3, tier_kind, tier_marks, interact, colliders):
    """The WorldSites shrine contract.

    State_Armed holds the structure plus Armed_Fire (flames, embers, lit signs), ShrineLight and TierMark_1..3;
    State_Dormant draws the same structure mesh (stored once in the file) plus Dormant_Ash (cold hearth, dull
    signs); State_Spent is the ruin. Interact, FX_Activate and the convex colliders keep the shipped positions,
    given here in glTF coordinates (x, up, front).
    """
    mats = env.mats_from_linear(SHRINE_MATS)

    def part(name, fn, parent=None, ao=DETAIL_AO):
        m = env.EnvMesh(mats)
        fn(m)
        obj = m.build_object(name, **ao)
        if parent is not None:
            obj.parent = parent
        return obj

    armed = part("State_Armed", structure, ao=SHRINE_AO)
    dormant = bpy.data.objects.new("State_Dormant", armed.data)
    bpy.context.scene.collection.objects.link(dormant)
    part("Armed_Fire", fire, armed)
    part("Dormant_Ash", ash, dormant)
    for i, (x, z) in enumerate(tier_marks):
        yaw = -0.3 if x < 0 else 0.3
        part(f"TierMark_{i + 1}", lambda m, x=x, z=z, yaw=yaw, i=i: tier_stone(m, (x, -z, 0.0), yaw, tier_kind, 9900 + i), armed)
    part("TierMark_3", tier3, armed)
    spent = part("State_Spent", ruin, ao=SHRINE_AO)
    light_data = bpy.data.lights.new("ShrineLight", type="POINT")
    light_data.color = (1.0, 0.42, 0.12)
    light_data.energy = 32.0
    light_data.use_custom_distance = True
    light_data.cutoff_distance = 6.5
    light = bpy.data.objects.new("ShrineLight", light_data)
    light.location = gltf_point((0.0, 1.65, 1.10))
    bpy.context.scene.collection.objects.link(light)
    light.parent = armed
    out = [armed, dormant, spent, env.add_empty("Interact", gltf_point(interact)),
           env.add_empty("FX_Activate", gltf_point((0.0, 1.65, 0.65)))]
    for k, (lo, hi) in enumerate(colliders):
        centre = ((lo[0] + hi[0]) / 2, -(lo[2] + hi[2]) / 2, (lo[1] + hi[1]) / 2)
        out.append(env.add_collider_box(f"Collider_{k + 1}-convcolonly", centre, (hi[0] - lo[0], hi[2] - lo[2], hi[1] - lo[1])))
    return out


def build_bone_shrine_cairn():
    """A corbelled limestone cairn: mammoth tusks rise from its plinth to frame an ember altar, skulls stare from its face."""
    tusk_paths = []

    def structure(m):
        m.strata_stack((0.0, 0.2, -0.15), (4.4, 3.9, 1.1), 2, ["lime_dark", "lime_light"], sides=8, shift=0.04, taper=0.08,
                       bevel=0.2, jag=0.22, seed=9000)
        tops = m.strata_stack((0.0, 0.35, 0.85), (3.3, 2.9, 2.9), 4, ["lime_light", "lime_dark"], top_mat="moss", sides=6,
                              shift=0.14, taper=0.19, bevel=0.2, jag=0.32, seed=9010)
        cap = tops[-1]
        m.faceted_chunk((cap[0], cap[1], cap[2] + 0.16), (0.45, 0.4, 0.2), "slate_dark", top_mat="moss", sides=6, rot_z=0.4,
                        jag=0.3, seed=9020)
        m.faceted_chunk((0.0, -1.55, 0.95), (1.0, 0.5, 0.14), "slate_dark", top_mat="lime_light", sides=6, bevel=0.3, jag=0.18,
                        seed=9030)
        m.faceted_chunk((0.0, -1.62, 1.15), (0.34, 0.28, 0.09), "slate_dark", top_mat="char", sides=6, bevel=0.3, seed=9031)
        m.flat_panel((0.0, -1.15, 1.85), (0.0, -1.0, 0.15), (0.72, 0.42), 0.45, "lime_light", sides=7, seed=9035)
        skull(m, (0.0, -0.7, 2.3), 0.0, 1.25, horns=True, seed=9040)
        for side in (-1, 1):
            skull(m, (side * 0.85, -0.5, 2.15), side * 0.45, 0.9, seed=9050 + 5 * side)
            pts = m.arc_tube((side * 1.45, -0.95, 0.8), (side * 2.6, -2.5, 1.1), (side * 1.15, -2.05, 2.85), 0.23, 0.06, "bone",
                             segs=5, steps=6, seed=9060 + side)
            tusk_paths.append(pts)
            m.lashing_collar(tuple(pts[1]), tuple(pts[2] - pts[0]), 0.2, 0.16, "hide", segs=5)
            m.arc_tube((side * 1.95, 0.85, 0.75), (side * 2.0, 0.7, 2.6), (side * 0.95, 0.55, 2.95), 0.11, 0.06, "bone",
                       segs=4, steps=4, seed=9070 + side)
            m.strip([(side * 0.3, -0.05, 4.05), (side * 0.38, -0.32, 3.5), (side * 0.33, -0.42, 2.95)], 0.12, 0.015, "hide",
                    side=(1.0, 0.0, 0.0), taper=0.6)
        small_bone(m, (-0.9, -2.0, 0.05), 0.7, 0.42, 9080)
        small_bone(m, (1.05, -2.05, 0.06), -1.1, 0.36, 9081)
        m.faceted_chunk((1.6, -1.95, 0.1), (0.24, 0.2, 0.14), "lime_dark", sides=5, jag=0.3, seed=9082)

    def fire(m):
        flame(m, (0.0, -1.62, 1.18), 0.8, 0.16, 9100)
        embers(m, (0.0, -1.62, 1.2), 0.14, 1, 9102)
        skull_eyes(m, (0.0, -0.7, 2.3), 0.0, 1.25, "glow", 0.04)
        for side in (-1, 1):
            skull_eyes(m, (side * 0.85, -0.5, 2.15), side * 0.45, 0.9, "glow", 0.04)
        glyph(m, (0.0, -1.15, 1.85), (0.0, -1.0, 0.15), "chevrons", 0.62, "glow")

    def ash(m):
        char_logs(m, (0.0, -1.62, 1.18), 0.5, 9110)
        glyph(m, (0.0, -1.15, 1.85), (0.0, -1.0, 0.15), "chevrons", 0.62, "hide")

    def tier3(m):
        flame(m, (0.0, 0.3, 4.08), 0.95, 0.2, 9120)
        embers(m, (0.0, 0.3, 4.05), 0.22, 1, 9122, size=0.1)

    def ruin(m):
        m.strata_stack((0.0, 0.2, -0.15), (4.4, 3.9, 0.7), 1, ["lime_dark"], top_mat="lime_light", sides=8, bevel=0.2, jag=0.25,
                       seed=9200)
        m.faceted_chunk((0.25, 0.45, 0.85), (1.4, 1.2, 0.4), "lime_light", top_mat="moss", sides=6, rot_z=0.5, jag=0.3,
                        seed=9201)
        rng = random.Random(9210)
        for k, (x, y) in enumerate(((-1.9, -1.4), (1.7, -1.7), (2.4, 0.6), (-2.3, 0.9), (-0.6, 1.9), (0.9, -2.3))):
            s = rng.uniform(0.32, 0.5)
            m.faceted_chunk((x, y, s * 0.55), (s * 1.2, s, s * 0.7), "lime_light" if k % 2 else "lime_dark", top_mat="moss",
                            sides=5, rot_z=rng.uniform(0, 3), jag=0.3, seed=9211 + k)
        m.faceted_chunk((-0.45, -1.7, 0.62), (0.55, 0.45, 0.13), "slate_dark", top_mat="lime_light", sides=6, rot_z=0.3,
                        top_tilt=(0.2, 0.1), seed=9220)
        m.faceted_chunk((0.55, -1.8, 0.35), (0.5, 0.4, 0.12), "slate_dark", sides=6, rot_z=-0.4, top_tilt=(-0.3, 0.0), seed=9221)
        m.arc_tube((-1.45, -0.95, 0.8), (-2.6, -2.5, 1.1), (-1.15, -2.05, 2.85), 0.23, 0.06, "bone", segs=5, steps=3, end=0.45,
                   seed=9230)
        m.arc_tube((1.0, -2.6, 0.14), (2.2, -2.1, 0.35), (2.9, -0.9, 0.12), 0.22, 0.07, "bone", segs=5, steps=5, seed=9231)
        skull(m, (-0.4, -2.55, 0.0), 2.4, 1.2, horns=True, seed=9240)
        skull(m, (1.5, 1.2, 0.35), -0.8, 0.85, seed=9245)
        for k, (x, y, yaw) in enumerate(((-2.4, -1.7, 0.3), (2.6, 1.8, 1.2))):
            m.arc_tube((x, y, 0.08), (x + 0.6, y + 0.2 * k, 0.5), (x + 1.2 * (1 - 2 * k), y + 0.5, 0.06), 0.07, 0.05, "bone",
                       segs=4, steps=4, seed=9250 + k)
        m.decal((0.1, -1.6, 0.45), (0, 0, 1), blob(0.5, 0.42, 7, seed=9260), "char", lift=0.03)
        small_bone(m, (-1.1, -2.2, 0.05), 0.4, 0.38, 9261)
        small_bone(m, (0.6, -2.7, 0.05), 1.9, 0.33, 9262)

    return assemble_shrine(structure, fire, ash, ruin, tier3, "trident", [(-2.02, 1.67), (2.02, 1.67)],
                           (0.0, 1.10, 2.53), [((-2.4, 0.0, -2.2), (2.4, 4.2, 2.2))])


def build_bone_shrine_rib_arch():
    """Two pairs of mammoth ribs set in stone sockets meet in a bound arch; a horned skull hangs over a skull-piled altar."""
    pile = [((-0.42, 0.32, 0.86), -0.25, 0.85), ((0.44, 0.28, 0.86), 0.3, 0.85), ((0.0, 0.42, 1.1), 0.0, 0.8)]
    hung = (0.0, -0.75, 2.95)

    def structure(m):
        for side in (-1, 1):
            m.faceted_chunk((side * 2.15, 0.0, 0.3), (0.78, 1.15, 0.48), "lime_dark", top_mat="moss", sides=7, rot_z=0.15 * side,
                            jag=0.3, seed=9300 + side)
            m.faceted_chunk((side * 2.4, 0.75, 0.75), (0.42, 0.38, 0.32), "lime_light", top_mat="moss", sides=5, jag=0.3,
                            seed=9303 + side)
            for k, y in enumerate((-0.55, 0.55)):
                pts = m.arc_tube((side * 2.05, y, 0.4), (side * 2.25, y, 4.3), (side * 0.1, y + 0.04 * side, 4.36), 0.2, 0.1,
                                 "bone", segs=5, steps=6, seed=9310 + 2 * k + side)
                if k == 0:
                    hanging_charm(m, tuple(pts[3]), 0.75, 9320 + side)
        for y in (-0.55, 0.55):
            m.lashing_collar((0.0, y, 4.35), (1.0, 0.0, 0.0), 0.2, 0.42, "hide", segs=5)
        m.strip([(0.03, -0.62, 4.25), (0.0, -0.7, 3.6)], 0.05, 0.015, "hide", side=(1.0, 0.0, 0.0))
        skull(m, hung, 0.0, 1.35, horns=True, seed=9330)
        m.faceted_chunk((0.0, 0.25, 0.42), (1.05, 0.6, 0.44), "lime_light", top_mat="lime_dark", sides=6, bevel=0.15, jag=0.2,
                        seed=9340)
        for k, (p, yaw, s) in enumerate(pile):
            skull(m, p, yaw, s, seed=9345 + 3 * k)
        m.faceted_chunk((0.0, -0.65, 0.33), (0.28, 0.25, 0.34), "lime_dark", sides=5, jag=0.25, seed=9360)
        m.faceted_chunk((0.0, -0.65, 0.73), (0.34, 0.3, 0.08), "slate_dark", top_mat="char", sides=6, bevel=0.3, seed=9361)
        small_bone(m, (-0.9, -1.75, 0.05), 0.5, 0.4, 9370)
        small_bone(m, (1.1, -1.6, 0.05), -0.9, 0.35, 9371)

    def fire(m):
        flame(m, (0.0, -0.65, 0.77), 0.75, 0.15, 9400)
        embers(m, (0.0, -0.65, 0.78), 0.12, 1, 9402)
        skull_eyes(m, hung, 0.0, 1.35, "glow", 0.04)
        for p, yaw, s in pile:
            skull_eyes(m, p, yaw, s, "glow", 0.04)

    def ash(m):
        char_logs(m, (0.0, -0.65, 0.77), 0.45, 9410)

    def tier3(m):
        flame(m, (0.0, -0.55, 4.48), 0.95, 0.2, 9420)
        embers(m, (0.0, -0.55, 4.45), 0.2, 1, 9422, size=0.1)

    def ruin(m):
        m.faceted_chunk((-2.15, 0.0, 0.3), (0.78, 1.15, 0.48), "lime_dark", top_mat="moss", sides=7, rot_z=-0.15, jag=0.3, seed=9500)
        m.faceted_chunk((2.0, 0.2, 0.22), (0.6, 0.7, 0.34), "lime_dark", top_mat="moss", sides=6, rot_z=0.6, jag=0.35, seed=9501)
        m.faceted_chunk((2.7, -0.9, 0.18), (0.42, 0.36, 0.25), "lime_light", sides=5, jag=0.35, seed=9502)
        for side in (-1, 1):
            m.arc_tube((side * 2.05, 0.55, 0.4), (side * 2.25, 0.55, 4.3), (side * 0.1, 0.59, 4.36), 0.2, 0.1, "bone", segs=5,
                       steps=4, end=0.5 if side < 0 else 0.35, seed=9510 + side)
        m.arc_tube((-2.6, -1.1, 0.1), (-1.4, -2.6, 0.35), (0.4, -2.3, 0.1), 0.19, 0.1, "bone", segs=5, steps=5, seed=9515)
        m.arc_tube((2.3, -1.4, 0.12), (1.2, -0.4, 0.4), (0.5, 0.9, 0.12), 0.19, 0.1, "bone", segs=5, steps=5, seed=9516)
        m.faceted_chunk((-0.4, 0.3, 0.32), (0.6, 0.55, 0.34), "lime_light", top_mat="lime_dark", sides=6, rot_z=0.3,
                        top_tilt=(0.25, 0.0), seed=9520)
        m.faceted_chunk((0.6, 0.25, 0.25), (0.5, 0.55, 0.28), "lime_light", top_mat="lime_dark", sides=6, rot_z=-0.4,
                        top_tilt=(-0.3, 0.1), seed=9521)
        skull(m, (0.9, -1.4, 0.0), 2.6, 1.3, horns=True, seed=9530)
        skull(m, (-1.2, -1.0, 0.0), -2.2, 0.85, seed=9535)
        skull(m, (-0.2, 1.3, 0.0), 0.9, 0.8, seed=9538)
        m.decal((0.0, -0.6, 0.02), (0, 0, 1), blob(0.55, 0.45, 7, seed=9540), "char", lift=0.03)
        small_bone(m, (1.4, -2.1, 0.05), 0.3, 0.4, 9541)
        small_bone(m, (-0.5, -1.9, 0.05), 1.7, 0.33, 9542)

    return assemble_shrine(structure, fire, ash, ruin, tier3, "chevrons", [(-2.35, 1.67), (2.35, 1.67)],
                           (0.0, 1.10, 2.53), [((-2.8, 0.0, -2.2), (2.8, 4.6, 2.2))])


def build_bone_shrine_skull_pole():
    """A basalt dais ringed by stone teeth; a dark timber pole carries impaled skulls, a horned crown and bone charms."""
    pole = (0.0, 0.25)
    impaled = [((0.0, 0.25, 1.85), 0.0, 1.0), ((0.0, 0.25, 2.65), 0.55, 0.95)]
    crown = ((0.0, 0.25, 4.05), 0.0, 1.35)
    teeth = [(a, h) for a, h in ((-0.75, 1.1), (-0.15, 1.7), (0.45, 1.3), (1.05, 1.9), (2.05, 1.5), (2.65, 1.2),
                                 (3.25, 1.75), (3.85, 1.0))]

    def tooth(m, a, h, k):
        m.faceted_chunk((math.cos(a) * 1.95, math.sin(a) * 1.85 + 0.1, h * 0.45), (0.24, 0.17, h * 0.5), "basalt_dark",
                        top_mat="basalt", sides=4, rot_z=a + 1.57, bevel=0.5, jag=0.35, lean=(math.cos(a) * 0.12, math.sin(a) * 0.12),
                        seed=9600 + k)

    def structure(m):
        m.faceted_chunk((0.0, 0.1, 0.05), (1.7, 1.6, 0.3), "basalt", top_mat="basalt_dark", sides=9, bevel=0.3, jag=0.18, seed=9610)
        m.faceted_chunk((0.0, 0.2, 0.42), (1.0, 0.95, 0.2), "basalt", top_mat="basalt_dark", sides=7, bevel=0.3, jag=0.2, seed=9611)
        for k, (a, h) in enumerate(teeth):
            tooth(m, a, h, k)
        m.gnarled_pole((pole[0], pole[1], 0.5), (0.04, pole[1], 4.75), 0.17, 0.1, "timber", segs=6, steps=4, bend=0.04, seed=9620)
        m.gnarled_pole((-1.15, pole[1], 3.55), (1.15, pole[1], 3.7), 0.075, 0.06, "timber", segs=5, steps=2, bend=0.03, seed=9621)
        m.lashing_collar((0.0, pole[1], 3.62), (0.0, 0.0, 1.0), 0.13, 0.22, "hide", segs=5)
        m.lashing_collar((0.0, pole[1], 1.2), (0.0, 0.0, 1.0), 0.16, 0.18, "hide", segs=5)
        for k, (c, yaw, s) in enumerate(impaled):
            skull_at_cranium(m, c, yaw, s, seed=9630 + 3 * k)
        skull_at_cranium(m, crown[0], crown[1], crown[2], horns=True, seed=9640)
        for side in (-1, 1):
            hanging_charm(m, (side * 1.05, pole[1], 3.58 + 0.06 * (side > 0)), 0.6, 9650 + side)
            hanging_charm(m, (side * 0.7, pole[1], 3.6 + 0.04 * (side > 0)), 0.4, 9653 + side, bone=False)
        a, h = teeth[3]
        skull(m, (math.cos(a) * 1.95, math.sin(a) * 1.85 + 0.1, h * 0.92), a - 1.57 + math.pi, 0.75, seed=9660)
        m.faceted_chunk((0.0, -0.68, 0.72), (0.32, 0.27, 0.1), "basalt_dark", top_mat="char", sides=6, bevel=0.3, seed=9670)
        small_bone(m, (0.55, -0.45, 0.65), 0.9, 0.36, 9671)
        small_bone(m, (-0.5, -0.4, 0.66), -0.6, 0.3, 9672)

    def fire(m):
        flame(m, (0.0, -0.68, 0.8), 0.75, 0.15, 9700)
        embers(m, (0.0, -0.68, 0.8), 0.12, 1, 9702)
        skull_eyes(m, skull_at_cranium_point(crown), crown[1], crown[2], "glow", 0.04)
        for c, yaw, s in impaled:
            skull_eyes(m, skull_at_cranium_point((c, yaw, s)), yaw, s, "glow", 0.04)

    def ash(m):
        char_logs(m, (0.0, -0.68, 0.8), 0.45, 9710)

    def tier3(m):
        flame(m, (0.04, pole[1], 4.72), 0.9, 0.18, 9720)
        embers(m, (0.04, pole[1], 4.7), 0.18, 1, 9722, size=0.1)

    def ruin(m):
        m.faceted_chunk((0.0, 0.1, 0.05), (1.7, 1.6, 0.3), "basalt", top_mat="basalt_dark", sides=9, bevel=0.3, jag=0.18, seed=9610)
        m.faceted_chunk((0.0, 0.2, 0.42), (1.0, 0.95, 0.2), "basalt", top_mat="basalt_dark", sides=7, bevel=0.3, jag=0.2, seed=9611)
        for k, (a, h) in enumerate(teeth):
            if k in (1, 4, 6):
                lying_stone(m, (math.cos(a) * 2.3, math.sin(a) * 2.2 + 0.1, 0.0), h, a + 1.2, "basalt_dark", 9800 + k,
                            width=0.22, thick=0.16)
            else:
                tooth(m, a, h * (0.6 if k % 2 else 1.0), k)
        m.gnarled_pole((pole[0], pole[1], 0.5), (0.05, pole[1], 1.55), 0.17, 0.14, "timber", segs=6, steps=2, bend=0.03, seed=9810)
        m.gnarled_pole((0.35, 0.75, 0.66), (2.6, -1.6, 0.14), 0.14, 0.1, "timber", segs=6, steps=3, bend=0.04, seed=9811)
        m.gnarled_pole((-1.6, -1.5, 0.08), (0.3, -2.2, 0.1), 0.07, 0.06, "timber", segs=5, steps=2, bend=0.03, seed=9812)
        skull(m, (2.0, -2.15, 0.0), 2.2, 1.3, horns=True, seed=9820)
        skull(m, (-0.8, -0.6, 0.6), -0.9, 0.95, seed=9825)
        skull(m, (-2.5, 0.6, 0.0), -1.8, 0.9, seed=9828)
        m.faceted_chunk((0.5, -1.0, 0.3), (0.32, 0.27, 0.1), "basalt_dark", top_mat="char", sides=6, rot_z=0.5,
                        top_tilt=(0.4, 0.2), seed=9830)
        m.decal((0.1, -0.35, 0.65), (0, 0, 1), blob(0.42, 0.36, 6, seed=9831), "char", lift=0.03)
        small_bone(m, (-1.2, -2.3, 0.05), 0.2, 0.36, 9832)

    return assemble_shrine(structure, fire, ash, ruin, tier3, "eye", [(-1.85, 1.60), (1.85, 1.60)],
                           (0.0, 1.10, 2.44), [((-2.2, 0.0, -2.1), (2.2, 5.0, 2.1))])


def skull_at_cranium_point(spec):
    centre, yaw, s = spec
    s *= SKULL_SCALE
    return _at(centre, yaw, 0.0, 0.04 * s, -0.15 * s)


def build_ritual_site_hearth_monolith():
    """A tall basalt monolith with a carved spiral face and slate ward slabs, standing over a great hearth ring."""
    hearth = (0.0, -1.15, 0.0)
    face = ((0.0, 0.02, 2.55), (0.0, -1.0, 0.03))
    wards = []

    def structure(m):
        for k, (x, y) in enumerate(((-1.05, 0.75), (1.05, 0.85))):
            m.faceted_chunk((x, y, 0.04), (0.95, 0.75, 0.1), "slate_ward", top_mat="slate_dark", sides=6, rot_z=0.3 * k, bevel=0.4,
                            jag=0.2, seed=10000 + k)
        m.faceted_chunk((0.0, 0.55, 0.55), (1.05, 0.75, 0.6), "basalt", top_mat="basalt_dark", sides=7, bevel=0.25, jag=0.3,
                        seed=10010)
        m.faceted_chunk((0.0, 0.5, 2.45), (0.72, 0.46, 1.75), "basalt", top_mat="basalt_dark", sides=6, bevel=0.08, jag=0.22,
                        lean=(0.04, 0.03), seed=10011)
        m.faceted_chunk((0.08, 0.5, 4.33), (0.58, 0.42, 0.26), "basalt_dark", top_mat="moss", sides=6, top_tilt=(0.15, 0.0),
                        jag=0.3, seed=10012)
        m.flat_panel(face[0], face[1], (0.5, 0.95), 0.32, "slate_ward", sides=8, seed=10013)
        for side in (-1, 1):
            m.slab((side * 0.8, 0.5, 1.55), (0.14, 0.62, 2.2), "slate_ward", rot=(0.0, -0.12 * side, 0.0), taper=0.2, seed=10020 + side)
            p = (side * 1.95, 0.3, 1.0)
            m.faceted_chunk(p, (0.4, 0.33, 1.05), "slate_ward", top_mat="moss", sides=6, rot_z=-0.3 * side, bevel=0.15,
                            lean=(0.12 * side, 0.0), jag=0.22, seed=10025 + side)
            n = _fwd(-0.3 * side, 0.05)
            centre = _at(p, -0.3 * side, 0.0, 0.42, 0.25)
            m.flat_panel(centre, n, (0.24, 0.45), 0.25, "slate_ward", sides=6, seed=10030 + side)
            wards.append((centre, n))
            m.gnarled_pole((side * 1.15, -1.7, 0.0), (side * 1.2, -1.75, 1.45), 0.05, 0.035, "timber", segs=4, steps=2, bend=0.04,
                           seed=10035 + side)
            m.strip([(side * 1.2, -1.8, 1.4), (side * 1.24, -1.86, 0.95), (side * 1.2, -1.84, 0.6)], 0.1, 0.012, "hide",
                    side=(0.0, 1.0, 0.0), taper=0.5)
        for k, a in enumerate((0.55, 1.3, 1.85, 2.6)):
            m.faceted_chunk((math.cos(a) * 1.9, math.sin(a) * 1.75 + 0.5, 0.35), (0.2, 0.16, 0.38), "basalt_dark", top_mat="basalt",
                            sides=4, bevel=0.5, jag=0.35, rot_z=a, seed=10040 + k)
        ring_of_stones(m, hearth, 0.8, 7, 0.2, "basalt_dark", sides=4, seed=10050)
        m.decal((hearth[0], hearth[1], 0.03), (0, 0, 1), blob(0.62, 0.62, 8, seed=10060), "char", lift=0.04)
        char_logs(m, hearth, 0.7, 10061)
        m.curved_horn((-0.75, -0.2, 0.1), (-0.5, -0.8, 0.3), (0.0, 0.0, 1.0), 0.8, 0.05, 0.02, "bone", tines=2, seed=10070)
        skull(m, (0.85, -0.25, 0.12), 0.3, 0.9, seed=10075)

    def fire(m):
        flame(m, (hearth[0], hearth[1], 0.08), 1.05, 0.22, 10100, tongues=3)
        embers(m, (hearth[0], hearth[1], 0.06), 0.4, 2, 10103)
        glyph(m, face[0], face[1], "spiral", 1.25, "glow", width=0.09)
        for centre, n in wards:
            glyph(m, centre, n, "trident", 0.55, "glow")

    def ash(m):
        glyph(m, face[0], face[1], "spiral", 1.25, "hide", width=0.09)
        for centre, n in wards:
            glyph(m, centre, n, "trident", 0.55, "hide")

    def tier3(m):
        flame(m, (0.1, 0.5, 4.62), 1.0, 0.22, 10120)
        embers(m, (0.1, 0.5, 4.6), 0.22, 1, 10122, size=0.1)

    def ruin(m):
        for k, (x, y) in enumerate(((-1.05, 0.75), (1.05, 0.85))):
            m.faceted_chunk((x, y, 0.04), (0.95, 0.75, 0.1), "slate_ward", top_mat="slate_dark", sides=6, rot_z=0.3 * k, bevel=0.4,
                            jag=0.2, seed=10000 + k)
        m.faceted_chunk((0.0, 0.55, 0.55), (1.05, 0.75, 0.6), "basalt", top_mat="basalt_dark", sides=7, bevel=0.25, jag=0.3,
                        top_tilt=(0.3, -0.2), seed=10010)
        lying_stone(m, (1.35, -0.45, 0.0), 2.0, -0.75, "basalt", 10200, width=0.46, thick=0.36, top_mat="basalt_dark")
        lying_stone(m, (2.35, -2.0, 0.0), 1.3, -0.55, "basalt", 10201, width=0.42, thick=0.32, top_mat="basalt_dark")
        m.faceted_chunk((2.7, -2.75, 0.25), (0.42, 0.55, 0.26), "basalt_dark", top_mat="moss", sides=6, rot_z=1.0, jag=0.3, seed=10202)
        m.faceted_chunk((-1.95, 0.3, 1.0), (0.4, 0.33, 1.05), "slate_ward", top_mat="moss", sides=6, rot_z=0.3, bevel=0.15,
                        lean=(-0.12, 0.0), jag=0.22, seed=10024)
        lying_stone(m, (2.3, 0.7, 0.0), 1.9, 1.4, "slate_ward", 10203, width=0.38, thick=0.3, top_mat="moss")
        m.slab((-0.95, 0.9, 0.12), (0.62, 2.0, 0.14), "slate_ward", rot=(0.0, 0.0, 0.3), seed=10204)
        rng = random.Random(10210)
        for k in range(7):
            a = rng.uniform(0, math.tau)
            d = rng.uniform(0.7, 1.6)
            m.faceted_chunk((hearth[0] + math.cos(a) * d, hearth[1] + math.sin(a) * d, 0.08), (0.2, 0.16, 0.14), "basalt_dark",
                            sides=4, rot_z=a, jag=0.3, seed=10211 + k)
        m.decal((hearth[0], hearth[1], 0.03), (0, 0, 1), blob(0.7, 0.6, 7, seed=10220), "char", lift=0.03)
        m.curved_horn((-0.95, -0.4, 0.1), (-0.3, -0.9, 0.1), (0.0, 0.0, 1.0), 0.55, 0.05, 0.025, "bone", tines=0, seed=10221)
        skull(m, (-1.3, -1.9, 0.0), -2.4, 0.9, seed=10225)
        m.gnarled_pole((-1.15, -1.7, 0.0), (-1.18, -1.72, 0.55), 0.05, 0.04, "timber", segs=4, steps=1, bend=0.0, seed=10230)
        m.gnarled_pole((1.3, -1.9, 0.05), (0.4, -2.6, 0.08), 0.045, 0.035, "timber", segs=4, steps=1, bend=0.0, seed=10231)

    return assemble_shrine(structure, fire, ash, ruin, tier3, "spiral", [(-2.10, 1.75), (2.10, 1.75)],
                           (0.0, 1.10, 2.62), [((-2.5, 0.0, -2.3), (2.5, 4.8, 2.3))])


def build_ritual_site_ring():
    """Standing stones in two arcs, one pair capped by a lintel, round a central hearth; the centre stays walkable."""
    left = [(-1.85, -2.05, 2.1), (-2.55, -0.65, 3.3), (-2.55, 0.75, 3.3), (-1.95, 2.05, 2.5)]
    right = [(1.9, -2.0, 2.3), (2.5, -0.7, 3.0), (2.6, 0.6, 3.45), (1.9, 2.1, 2.0)]
    stones = left + right
    hearth = (0.0, -0.1, 0.0)
    faces = []

    def standing(m, x, y, h, k, mat):
        a = math.atan2(y, x)
        m.faceted_chunk((x, y, h / 2 - 0.1), (0.56, 0.38, h / 2), mat, top_mat="moss", sides=6, rot_z=a + math.pi / 2, bevel=0.12,
                        jag=0.25, lean=(-math.cos(a) * 0.03, -math.sin(a) * 0.03), seed=10300 + k)

    def structure(m):
        for k, (x, y, h) in enumerate(stones):
            standing(m, x, y, h, k, "lime_light" if k % 3 else "slate_light")
        m.faceted_chunk((-2.55, 0.05, 3.42), (0.36, 1.08, 0.2), "lime_dark", top_mat="moss", sides=6, jag=0.2, seed=10320)
        for k in (2, 6):
            x, y, h = stones[k]
            a = math.atan2(y, x)
            n = (-math.cos(a), -math.sin(a), 0.03)
            centre = (x - math.cos(a) * 0.38, y - math.sin(a) * 0.38, 1.7)
            m.flat_panel(centre, n, (0.34, 0.62), 0.3, "lime_light", sides=7, seed=10325 + k)
            faces.append((centre, n))
        m.faceted_chunk((0.0, 1.75, 0.03), (0.85, 0.45, 0.09), "slate_light", top_mat="lime_light", sides=6, bevel=0.4, seed=10330)
        skull(m, (0.0, 1.7, 0.12), 0.0, 0.9, seed=10331)
        ring_of_stones(m, hearth, 0.65, 7, 0.16, "slate_dark", sides=4, seed=10340)
        m.decal((hearth[0], hearth[1], 0.03), (0, 0, 1), blob(0.5, 0.5, 8, seed=10350), "char", lift=0.04)
        char_logs(m, hearth, 0.6, 10351)
        m.curved_horn((-1.6, -1.55, 0.08), (0.4, -0.6, 0.15), (0.0, 0.0, 1.0), 0.7, 0.045, 0.02, "bone", tines=1, seed=10360)
        for k, (x, y) in enumerate(((1.45, -2.6), (-2.9, 1.6))):
            m.faceted_chunk((x, y, 0.1), (0.22, 0.18, 0.15), "lime_dark", sides=4, jag=0.3, seed=10370 + k)

    def fire(m):
        flame(m, (hearth[0], hearth[1], 0.08), 0.95, 0.2, 10400, tongues=3)
        embers(m, (hearth[0], hearth[1], 0.06), 0.32, 2, 10403)
        for (centre, n), kind in zip(faces, ("zigzag", "chevrons")):
            glyph(m, centre, n, kind, 0.55, "glow")
        skull_eyes(m, (0.0, 1.7, 0.12), 0.0, 0.9, "glow", 0.04)

    def ash(m):
        for (centre, n), kind in zip(faces, ("zigzag", "chevrons")):
            glyph(m, centre, n, kind, 0.55, "hide")

    def tier3(m):
        flame(m, (hearth[0], hearth[1], 0.1), 2.2, 0.36, 10420, tongues=3)
        embers(m, (hearth[0], hearth[1], 1.5), 0.45, 2, 10424, size=0.07)

    def ruin(m):
        for k, (x, y, h) in enumerate(stones):
            mat = "lime_light" if k % 3 else "slate_light"
            if k in (1, 3, 5, 6):
                a = math.atan2(y, x)
                lying_stone(m, (x + math.cos(a) * h * 0.2, y + math.sin(a) * h * 0.15, 0.0), h, a + 0.95 + 0.25 * (k % 2), mat,
                            10500 + k, width=0.42, thick=0.28, top_mat="moss")
            else:
                standing(m, x, y, h * (0.55 if k == 2 else 1.0), k, mat)
        lying_stone(m, (-3.1, -1.7, 0.0), 2.0, 1.2, "lime_dark", 10520, width=0.3, thick=0.2, top_mat="moss")
        m.faceted_chunk((0.0, 1.75, 0.03), (0.85, 0.45, 0.09), "slate_light", top_mat="lime_light", sides=6, bevel=0.4, seed=10330)
        skull(m, (0.6, 1.2, 0.0), 2.0, 0.9, seed=10531)
        rng = random.Random(10540)
        for k in range(6):
            a = rng.uniform(0, math.tau)
            d = rng.uniform(0.6, 1.4)
            m.faceted_chunk((hearth[0] + math.cos(a) * d, hearth[1] + math.sin(a) * d, 0.06), (0.16, 0.13, 0.12), "slate_dark",
                            sides=4, rot_z=a, jag=0.3, seed=10541 + k)
        m.decal((hearth[0], hearth[1], 0.03), (0, 0, 1), blob(0.55, 0.5, 7, seed=10550), "char", lift=0.03)
        small_bone(m, (-1.2, -1.2, 0.05), 0.6, 0.4, 10551)

    return assemble_shrine(structure, fire, ash, ruin, tier3, "zigzag", [(-2.60, 2.28), (2.60, 2.28)],
                           (0.0, 1.10, 3.25), [((-3.1, 0.0, -2.55), (-1.36, 3.94, 2.55)), ((1.36, 0.0, -2.55), (3.1, 3.94, 2.55))])


def build_ritual_site_timber_gate():
    """Two ochre-banded timber posts on stone footings carry a lashed lintel crowned by a horned skull; hide banners hang."""
    crown = (0.0, -0.1, 4.12)
    braziers = [(side * 2.05, -0.55, 0.72) for side in (-1, 1)]
    post_faces = [((side * 1.97, -0.27, 1.85), (0.0, -1.0, 0.0)) for side in (-1, 1)]

    def footing(m, side, seed, scatter=0.0):
        rng = random.Random(seed)
        for k, (x, y, r, h, mat) in enumerate(((2.05, -0.55, 0.52, 0.38, "ochre_dark"), (2.35, 0.45, 0.5, 0.34, "ochre_light"),
                                               (1.6, 0.4, 0.38, 0.28, "ochre_dark"))):
            dx, dy = (rng.uniform(-1, 1) * scatter, rng.uniform(-1, 1) * scatter)
            m.faceted_chunk((side * x + dx, y + dy, h * 0.75 - scatter * 0.3), (r, r * 0.85, h), mat,
                            top_mat="char" if k == 0 and not scatter else "ochre_light", sides=5, rot_z=k + side, jag=0.28,
                            seed=seed + k)

    def structure(m):
        for side in (-1, 1):
            footing(m, side, 10600 + 5 * side)
            m.gnarled_pole((side * 2.0, 0.0, 0.0), (side * 1.94, 0.0, 4.15), 0.3, 0.24, "timber", segs=7, steps=3, bend=0.03,
                           seed=10610 + side)
            m.lashing_collar((side * 1.97, 0.0, 2.55), (0.0, 0.0, 1.0), 0.27, 0.16, "ochre_light", segs=6)
            m.lashing_collar((side * 1.95, 0.0, 4.1), (1.0, 0.0, 0.0), 0.23, 0.36, "hide", segs=5)
            m.curved_horn((side * 1.94, 0.0, 4.25), (side * 0.45, 0.0, 1.0), (side * 1.0, -0.15, 0.25), 0.95, 0.06, 0.02, "bone",
                          tines=1, seed=10620 + side)
            m.strip([(side * 0.95, -0.24, 4.0), (side * 0.98, -0.27, 3.2), (side * 0.93, -0.25, 2.5)], 0.42, 0.02, "hide",
                    side=(1.0, 0.0, 0.0), taper=0.7)
            hanging_charm(m, (side * 1.45, -0.05, 3.95), 0.55, 10625 + side)
        m.gnarled_pole((-2.85, 0.0, 4.05), (2.85, 0.0, 4.15), 0.22, 0.2, "timber", segs=6, steps=3, bend=0.02, seed=10630)
        skull(m, crown, 0.0, 1.3, horns=True, seed=10640)

    def fire(m):
        for k, b in enumerate(braziers):
            flame(m, b, 0.7, 0.16, 10700 + 3 * k)
        for centre, n in post_faces:
            glyph(m, centre, n, "trident", 0.6, "glow", lift=0.03)
        skull_eyes(m, crown, 0.0, 1.3, "glow", 0.04)

    def ash(m):
        for k, b in enumerate(braziers):
            char_logs(m, b, 0.45, 10710 + 2 * k)
        for centre, n in post_faces:
            glyph(m, centre, n, "trident", 0.6, "hide", lift=0.03)

    def tier3(m):
        flame(m, (0.0, 0.05, 4.68), 0.9, 0.2, 10720)
        embers(m, (0.0, 0.05, 4.66), 0.2, 1, 10722, size=0.1)

    def ruin(m):
        footing(m, -1, 10595)
        footing(m, 1, 10605, scatter=0.45)
        m.gnarled_pole((-2.0, 0.0, 0.0), (-1.97, 0.0, 2.35), 0.3, 0.27, "timber", segs=7, steps=2, bend=0.03, seed=10800)
        m.lashing_collar((-1.97, 0.0, 1.9), (0.0, 0.0, 1.0), 0.29, 0.16, "ochre_light", segs=6)
        for k in range(3):
            a = k * 2.1
            m.gnarled_pole((-1.97 + math.cos(a) * 0.15, math.sin(a) * 0.15, 2.3), (-1.97 + math.cos(a) * 0.08, math.sin(a) * 0.08,
                           2.65 - 0.1 * k), 0.07, 0.015, "timber", segs=4, steps=1, bend=0.0, seed=10801 + k)
        m.gnarled_pole((2.1, 0.1, 0.1), (3.6, -1.3, 2.9), 0.3, 0.24, "timber", segs=7, steps=3, bend=0.03, seed=10810)
        m.gnarled_pole((-2.4, -1.6, 0.2), (2.4, 0.9, 0.18), 0.22, 0.2, "timber", segs=6, steps=3, bend=0.02, seed=10820)
        skull(m, (0.6, -1.7, 0.0), 2.5, 1.3, horns=True, seed=10830)
        m.curved_horn((-1.0, -2.1, 0.06), (-0.4, -0.2, 0.05), (0.0, 0.0, 1.0), 0.9, 0.06, 0.02, "bone", tines=1, seed=10835)
        m.strip([(-1.0, -0.9, 0.04), (-0.4, -1.1, 0.03), (0.1, -0.8, 0.05)], 0.42, 0.02, "hide", side=(0.3, 1.0, 0.0), taper=0.6)
        m.decal((0.0, -0.5, 0.02), (0, 0, 1), blob(0.6, 0.45, 7, seed=10840), "char", lift=0.03)

    return assemble_shrine(structure, fire, ash, ruin, tier3, "trident", [(-2.35, 1.60), (2.35, 1.60)],
                           (0.0, 1.10, 2.44), [((-2.8, 0.0, -1.78), (-1.23, 4.42, 1.78)), ((1.23, 0.0, -1.78), (2.8, 4.42, 1.78))])


# ---------------------------------------------------------------------------------------------------------------
# Phase 3: rocks, the Hollow Jaw crags and the crossing mat
# ---------------------------------------------------------------------------------------------------------------

BLOCK_BAND_M = 0.8   # RegionalDressing.BLOCK_BAND_M: solid rocks block with a box fitted below knee height
BLOCK_FILL = 0.85    # RegionalDressing.BLOCK_FILL


def fit_solid(m, solid_centre, solid_half, base, top, passes=4):
    """Fit a solid rock to its shipped RegionalDressing profile so collision is unchanged.

    solid_centre and solid_half are the shipped profile (glTF x, z; half extents already x BLOCK_FILL); base and
    top are the shipped model's lowest and highest points. Heights map linearly onto [base, top]; the knee band
    (base .. base + 0.8 m) is then scaled and moved in plan to the shipped box.
    """
    for _ in range(passes):
        zs = [v[2] for v in m.verts]
        z0, z1 = min(zs), max(zs)
        k = (top - base) / (z1 - z0)
        verts = [(x, y, base + (z - z0) * k) for x, y, z in m.verts]
        band = [v for v in verts if v[2] <= base + BLOCK_BAND_M]
        bx0, bx1 = min(v[0] for v in band), max(v[0] for v in band)
        by0, by1 = min(v[1] for v in band), max(v[1] for v in band)
        sx = solid_half[0] / BLOCK_FILL / ((bx1 - bx0) / 2)
        sy = solid_half[1] / BLOCK_FILL / ((by1 - by0) / 2)
        cx, cy = (bx0 + bx1) / 2, (by0 + by1) / 2
        tx, ty = solid_centre[0], -solid_centre[1]
        m.verts = [(tx + (x - cx) * sx, ty + (y - cy) * sy, z) for x, y, z in verts]


def fit_box(m, lo, hi):
    """Map the model's bounds onto the shipped glTF bounds lo..hi (x, up, z), for walkable dressing and the crags."""
    xs, ys, zs = zip(*m.verts)
    src = ((min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs)))
    dst = ((lo[0], hi[0]), (-hi[2], -lo[2]), (lo[1], hi[1]))
    m.verts = [tuple(d[0] + (c - s[0]) * (d[1] - d[0]) / (s[1] - s[0]) for c, s, d in zip(v, src, dst)) for v in m.verts]


def scatter(seed, n, rx, ry, min_gap, avoid=()):
    """Up to n jittered points inside an ellipse, at least min_gap apart (and from `avoid`)."""
    rng = random.Random(seed)
    pts = list(avoid)
    out = []
    for _ in range(n * 30):
        if len(out) >= n:
            break
        a = rng.uniform(0, math.tau)
        d = math.sqrt(rng.uniform(0, 1))
        p = (math.cos(a) * rx * d, math.sin(a) * ry * d)
        if all(math.hypot(p[0] - q[0], p[1] - q[1]) >= min_gap for q in pts):
            pts.append(p)
            out.append(p)
    return out


def build_rock_badlands_broken_basalt():
    """Badlands: a stand of columnar basalt, hexagonal columns snapped at different heights, two lying where they fell."""
    mats = env.mats_from_linear({
        "basalt": ("dense basalt", (0.04, 0.04, 0.049), 0.92),
        "cap": ("basalt cap", (0.101, 0.085, 0.094), 0.92),
    })
    m = env.EnvMesh(mats)
    cols = [(-0.55, 0.15, 2.3, 0.34), (-0.05, 0.3, 1.85, 0.33), (0.45, 0.05, 1.45, 0.32), (-0.3, -0.38, 1.2, 0.31),
            (0.15, -0.45, 0.8, 0.3), (-0.85, -0.3, 0.95, 0.3)]
    rng = random.Random(12000)
    for k, (x, y, h, r) in enumerate(cols):
        m.faceted_chunk((x, y, h / 2 - 0.15), (r, r * 0.95, h / 2), "basalt", top_mat="cap", sides=6, rot_z=0.15 * k,
                        bevel=0.05, jag=0.08, top_tilt=(rng.uniform(-0.25, 0.25), rng.uniform(-0.25, 0.25)),
                        lean=(rng.uniform(-0.05, 0.05), rng.uniform(-0.05, 0.05)), seed=12001 + k)
    # Two fallen column drums at the foot, lying on their sides.
    for k, (x, y, yaw, length) in enumerate(((0.7, -0.75, 0.5, 0.9), (-0.95, 0.65, 2.0, 0.7))):
        m.faceted_chunk((x, y, 0.16), (length / 2, 0.24, 0.22), "basalt", top_mat="cap", sides=6, rot_z=yaw, bevel=0.06,
                        jag=0.08, seed=12010 + k)
    m.faceted_chunk((0.95, 0.35, 0.02), (0.16, 0.13, 0.08), "cap", sides=4, jag=0.3, seed=12020)
    fit_solid(m, (-0.11, 0.02), (1.02, 0.86), -0.14, 2.23)
    return [m.build_object("rock_badlands_broken_basalt", max_ao_dist=0.9, ground_ao_height=0.3, ray_count=18)]


def build_rock_canyon_layered_ochre():
    """Canyon: a wind-cut sandstone ledge of three beds, a dark ochre seam between, two blocks broken off the edge."""
    mats = env.mats_from_linear({
        "shade": ("sandstone shade", (0.426, 0.148, 0.056), 0.92),
        "seam": ("ochre seam", (0.302, 0.092, 0.029), 0.92),
        "bright": ("sandstone bright", (0.605, 0.289, 0.122), 0.92),
    })
    m = env.EnvMesh(mats)
    # Each bed narrower than the one below and set further back. This also keeps the convex hull receding with height
    # as the shipped ledges did: the canyon cave mouth skins its shoulders and lintel with this model, and their
    # camera occluders (that hull) decide how much of the dark opening shows.
    for k, (x, y, z, rx, ry, rz, mat) in enumerate(((0.0, -0.05, 0.12, 1.45, 0.95, 0.24, "shade"),
                                                     (-0.05, 0.3, 0.46, 1.05, 0.62, 0.17, "seam"),
                                                     (-0.1, 0.58, 0.74, 0.5, 0.36, 0.15, "shade"))):
        m.faceted_chunk((x, y, z), (rx, ry, rz), mat, top_mat="bright", sides=7, rot_z=0.1 + 0.15 * k, bevel=0.14, jag=0.3,
                        top_tilt=(0.0, -0.06), seed=12100 + k)
    m.faceted_chunk((1.1, -0.55, 0.12), (0.42, 0.32, 0.2), "shade", top_mat="bright", sides=6, rot_z=0.7,
                    top_tilt=(0.25, 0.1), jag=0.3, seed=12110)
    m.faceted_chunk((-1.05, 0.55, 0.08), (0.35, 0.26, 0.16), "seam", top_mat="bright", sides=5, rot_z=-0.4, jag=0.3,
                    seed=12111)
    m.faceted_chunk((0.35, -0.95, 0.02), (0.14, 0.11, 0.06), "bright", sides=4, jag=0.35, seed=12112)
    fit_solid(m, (-0.07, 0.09), (1.21, 0.79), -0.09, 0.88)
    return [m.build_object("rock_canyon_layered_ochre", max_ao_dist=0.7, ground_ao_height=0.25, ray_count=18)]


def build_rock_forest_split_boulder():
    """Forest: a glacial erratic split by frost, its halves moss-capped and lichened, a wedge stone fallen in the crack."""
    mats = env.mats_from_linear({
        "slate": ("slate", (0.133, 0.16, 0.139), 0.92),
        "moss": ("moss", (0.104, 0.164, 0.038), 0.92),
        "warm": ("warm stone", (0.28, 0.247, 0.164), 0.92),
    })
    m = env.EnvMesh(mats)
    # The two halves of one rounded erratic, frost-split and leaning apart, moss on their crowns.
    for side, (x, rot, lean, tilt, seed) in ((-1, (-0.42, 0.25, -0.16, (0.18, 0.05), 12200)), (1, (0.45, -0.2, 0.18, (-0.22, 0.0), 12210))):
        r = (0.6, 0.78) if side < 0 else (0.55, 0.72)
        h = 1.75 if side < 0 else 1.5
        m.faceted_chunk((x, 0.05, h / 2 - 0.3), (r[0], r[1], h / 2), "slate", top_mat="moss", sides=10, rot_z=rot, bevel=0.42,
                        jag=0.18, lean=(lean, 0.0), top_tilt=tilt, seed=seed)
    m.faceted_chunk((0.03, -0.15, 0.25), (0.14, 0.32, 0.2), "warm", sides=5, rot_z=0.1, jag=0.3, seed=12220)
    m.faceted_chunk((0.85, -0.85, -0.1), (0.24, 0.2, 0.16), "slate", top_mat="moss", sides=5, jag=0.3, seed=12221)
    m.faceted_chunk((-1.0, -0.75, -0.12), (0.2, 0.16, 0.14), "warm", sides=5, jag=0.3, seed=12222)
    m.faceted_chunk((-0.2, 0.85, -0.15), (0.34, 0.2, 0.16), "moss", sides=6, bevel=0.5, jag=0.2, seed=12223)
    fit_solid(m, (-0.01, 0.13), (0.99, 0.66), -0.31, 1.48)
    return [m.build_object("rock_forest_split_boulder", max_ao_dist=0.9, ground_ao_height=0.3, ray_count=18)]


def build_rock_highlands_flint_scree():
    """Highlands: a walkable spill of flint, split nodules showing glassy black faces under pale cortex, sharp shards between."""
    mats = env.mats_from_linear({
        "rind": ("flint rind", (0.33, 0.298, 0.187), 0.92),
        "face": ("flint face", (0.08, 0.076, 0.068), 0.92),
        "glint": ("flint glint", (0.201, 0.194, 0.177), 0.92),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(12300)
    nodules = ((-0.55, 0.15, 0.42, 0.9), (0.3, 0.25, 0.36, 2.4), (0.85, -0.2, 0.26, 4.0), (-0.1, -0.3, 0.24, 5.3),
               (-1.0, -0.25, 0.18, 1.7), (0.95, 0.4, 0.17, 3.1))
    for k, (x, y, s, aim) in enumerate(nodules):
        # A nodule split open: pale cortex shoulders, one broad black fracture face sloping away from the break.
        tilt = (0.45 * math.cos(aim), 0.45 * math.sin(aim))
        m.faceted_chunk((x, y, s * 0.42), (s * 1.25, s * 0.95, s * 0.55), "rind", top_mat="face", sides=5, rot_z=aim + 0.4,
                        bevel=0.38, jag=0.3, top_tilt=tilt, seed=12320 + k)
    for k, (x, y) in enumerate(((-0.75, -0.55), (0.55, -0.5), (-0.35, 0.6), (1.1, 0.1), (0.05, 0.62))):
        m.faceted_chunk((x, y, 0.035), (0.13, 0.08, 0.05), "glint" if k % 2 else "face", sides=4, rot_z=k * 1.1, bevel=0.3,
                        jag=0.4, top_tilt=(0.3, 0.0), seed=12331 + k)
    fit_box(m, (-1.23, -0.06, -0.60), (1.15, 0.81, 0.77))
    return [m.build_object("rock_highlands_flint_scree", max_ao_dist=0.6, ground_ao_height=0.2, ray_count=18)]


def _outcrop(name, mats_spec, beds, cap_mat, seed, slab_cap=None):
    """A 2.5 m outcrop (Stage_Main + the shipped 3.6 x 2.2 x 3.2 m convex collider): beds tilted up out of the ground,
    each dipping the same way with its broken edge facing out, and slabs fallen from them."""
    mats = env.mats_from_linear(mats_spec)
    m = env.EnvMesh(mats)
    rng = random.Random(seed)
    dip = (0.0, -0.32)  # every bed dips towards the back; its broken edge rises at the front
    for k, (x, y, z, rx, ry, rz) in enumerate(((-0.1, 0.15, 0.25, 1.75, 1.55, 0.5), (0.25, 0.35, 0.95, 1.3, 1.15, 0.45),
                                                (-0.35, 0.5, 1.6, 0.95, 0.85, 0.45), (0.2, 0.7, 2.15, 0.55, 0.5, 0.35))):
        m.faceted_chunk((x, y, z), (rx, ry, rz), beds[k % len(beds)], top_mat=cap_mat, sides=7, rot_z=0.4 + 0.35 * k,
                        bevel=0.12, jag=0.32, top_tilt=(rng.uniform(-0.12, 0.12), dip[1]), lean=(rng.uniform(-0.1, 0.1), 0.06),
                        seed=seed + 1 + k)
    for k, (x, y, rot, lean) in enumerate(((1.25, -0.55, 0.9, (0.3, -0.12)), (-1.3, -0.65, -0.5, (-0.25, -0.15)))):
        m.faceted_chunk((x, y, 0.55), (0.44, 0.28, 0.62), beds[(k + 1) % len(beds)], top_mat=slab_cap or cap_mat, sides=6,
                        rot_z=rot, lean=lean, bevel=0.12, jag=0.3, top_tilt=(rng.uniform(-0.3, 0.3), 0.25), seed=seed + 20 + k)
    m.faceted_chunk((0.6, -1.25, 0.1), (0.45, 0.3, 0.18), beds[1], top_mat=slab_cap or cap_mat, sides=5, rot_z=0.3, jag=0.3,
                    seed=seed + 30)
    return m


def build_rock_outcrop_dense_forest():
    """Forest: dark slate beds tilted up through the forest floor, moss thick on every ledge."""
    m = _outcrop("rock_outcrop_dense_forest", {
        "slate": ("Mat_Cave_Slate_Dark", (0.18, 0.20, 0.23), 0.94),
        "lime": ("Mat_Cave_Lime_Dark", (0.16, 0.17, 0.16), 0.94),
        "moss": ("Mat_Cave_Moss_Cap", (0.13, 0.26, 0.12), 0.94),
    }, ["slate", "lime", "slate"], "moss", 12400)
    fit_solid(m, (-0.03, 0.17), (1.54, 1.52), -0.09, 2.49)
    stage = m.build_object("Stage_Main", max_ao_dist=1.2, ground_ao_height=0.4, ray_count=18)
    return [stage, env.add_collider_box("Collider_1-convcolonly", (0.0, 0.0, 1.1), (3.6, 3.2, 2.2))]


def build_rock_outcrop_temperate_valley():
    """Valley: a weathered limestone tor, pale clints over dark bedding, moss in the grikes."""
    m = _outcrop("rock_outcrop_temperate_valley", {
        "light": ("Mat_Cave_Lime_Light", (0.31, 0.32, 0.29), 0.94),
        "dark": ("Mat_Cave_Lime_Dark", (0.16, 0.17, 0.16), 0.94),
        "moss": ("Mat_Cave_Moss_Cap", (0.13, 0.26, 0.12), 0.94),
    }, ["dark", "light", "light"], "light", 12500, slab_cap="moss")
    fit_solid(m, (-0.06, 0.19), (1.52, 1.48), -0.12, 2.49)
    stage = m.build_object("Stage_Main", max_ao_dist=1.2, ground_ao_height=0.4, ray_count=18)
    return [stage, env.add_collider_box("Collider_1-convcolonly", (0.0, 0.0, 1.1), (3.6, 3.2, 2.2))]


def build_rock_shore_cobble_shelf():
    """Shore: a walkable shelf of silt and sand, rounded cobbles worn pale above the waterline and dark where wet."""
    mats = env.mats_from_linear({
        "wet": ("wet cobble", (0.125, 0.167, 0.167), 0.92),
        "silt": ("shoal silt", (0.223, 0.243, 0.167), 0.92),
        "tan": ("bank tan", (0.448, 0.364, 0.227), 0.92),
        "worn": ("worn cobble", (0.359, 0.33, 0.227), 0.92),
    })
    m = env.EnvMesh(mats)
    m.faceted_chunk((-0.15, -0.05, -0.04), (1.5, 0.65, 0.1), "silt", sides=9, rot_z=0.05, bevel=0.55, jag=0.2, seed=12600)
    m.faceted_chunk((-0.1, 0.32, 0.0), (1.3, 0.38, 0.13), "tan", sides=8, rot_z=0.02, bevel=0.5, jag=0.25, seed=12601)
    rng = random.Random(12610)
    for k, (x, y) in enumerate(scatter(12611, 16, 1.45, 0.6, 0.27)):
        s = rng.uniform(0.11, 0.2)
        wet = y < 0.0
        m.faceted_chunk((x - 0.15, y, 0.02 + s * 0.25), (s, s * 0.8, s * 0.5), "wet" if wet else "worn", sides=5, rot_z=rng.uniform(0, 3),
                        bevel=0.55, jag=0.15, seed=12620 + k)
    fit_box(m, (-1.68, -0.09, -0.61), (1.38, 0.38, 0.73))
    return [m.build_object("rock_shore_cobble_shelf", max_ao_dist=0.5, ground_ao_height=0.15, ray_count=18)]


def build_moss_limestone():
    """A weathered limestone boulder: chalky clints split by grikes, a moss blanket on top, slate bands at the base.

    Also the gatherable STONE node: SolidProps.NODE_BODIES fixes its body at (1.18, 0.86) x 1.58 m, so the knee band
    is fitted to exactly that box.
    """
    mats = env.mats_from_linear({
        "slate": ("Mat_Slate", (0.26, 0.30, 0.31), 0.94),
        "chalk": ("Mat_Chalk", (0.46, 0.45, 0.37), 0.94),
        "moss": ("Mat_Moss", (0.22, 0.35, 0.115), 0.94),
    })
    m = env.EnvMesh(mats)
    m.faceted_chunk((0.0, 0.0, 0.0), (1.3, 0.95, 0.22), "slate", sides=9, rot_z=0.1, bevel=0.3, jag=0.2, seed=12700)
    # Three clints, nearly as wide as the boulder, split by grikes; the tallest at the back, moss over their tops.
    for k, (x, y, rx, ry, h, rot, tilt) in enumerate(((-0.42, 0.2, 0.78, 0.8, 1.6, 0.2, (0.12, -0.08)),
                                                     (0.55, 0.15, 0.68, 0.75, 1.35, -0.25, (-0.18, 0.0)),
                                                     (0.05, -0.5, 0.82, 0.45, 1.0, 0.05, (0.0, 0.22)))):
        m.faceted_chunk((x, y, 0.1 + h / 2), (rx, ry, h / 2), "chalk", top_mat="moss", sides=8, rot_z=rot, bevel=0.32, jag=0.22,
                        top_tilt=tilt, seed=12710 + k)
        m.faceted_chunk((x, y, 0.2), (rx * 1.04, ry * 1.04, 0.16), "slate", sides=8, rot_z=rot, bevel=0.2, jag=0.22, seed=12715 + k)
    m.faceted_chunk((1.15, -0.65, 0.02), (0.22, 0.18, 0.14), "chalk", top_mat="moss", sides=5, jag=0.3, seed=12730)
    m.faceted_chunk((-1.2, -0.6, 0.0), (0.18, 0.15, 0.1), "slate", sides=4, jag=0.3, seed=12731)
    fit_solid(m, (-0.09, 0.02), (1.18, 0.86), -0.33, 1.58)
    return [m.build_object("moss_limestone", max_ao_dist=0.9, ground_ao_height=0.3, ray_count=18)]


CRAG_MATS = {
    "shade": ("Sandstone shade", (0.426, 0.148, 0.056), 0.95),
    "seam": ("Ochre seam", (0.302, 0.092, 0.029), 0.95),
    "bright": ("Sandstone bright", (0.605, 0.289, 0.122), 0.95),
    "rust": ("Rust fracture", (0.236, 0.104, 0.052), 0.95),
    "cap": ("Bleached cap", (0.66, 0.44, 0.27), 0.95),
    "grey": ("Grey fracture", (0.24, 0.19, 0.15), 0.95),
}


def crag_tower(m, x, y, w, d, h, seed, rot=0.0, lean=(0.0, 0.0), beds=4, cap_tilt=(0.0, 0.0)):
    """A sandstone tower of offset beds, an ochre seam between each, a bleached cap and a fractured face."""
    lh = h / beds
    rng = random.Random(seed)
    ox = oy = 0.0
    for i in range(beds):
        k = 1.0 - 0.1 * i
        ox += lean[0] * lh + rng.uniform(-0.06, 0.06) * w
        oy += lean[1] * lh + rng.uniform(-0.06, 0.06) * d
        last = i == beds - 1
        m.faceted_chunk((x + ox, y + oy, lh * (i + 0.5)), (w * k * rng.uniform(0.92, 1.04), d * k * rng.uniform(0.92, 1.04), lh * 0.56),
                        "shade" if i % 2 == 0 else "bright", top_mat="cap" if last else ("seam" if i % 2 == 0 else "rust"),
                        sides=7, rot_z=rot + rng.uniform(-0.15, 0.15), bevel=0.1, jag=0.3,
                        top_tilt=cap_tilt if last else (0.0, 0.0), seed=seed + 7 * i)
    return (x + ox, y + oy, h)


def crag_column(m, centre, radii, sides, rot, seed, beds, z0=0.0, taper=0.08, top_tilt=(0.0, 0.0), top_mat="cap", jag=0.25):
    """A crag body as one prism of beds (height, material). Neighbouring beds share a ring, so the walls run continuous
    and the beds read as coloured strata; harder beds bulge a little, softer ones recede, and the top is a bevelled,
    tilted cap. Triangles: 2 x sides per bed + 3 x sides for the shoulder and cap."""
    rng = random.Random(seed)
    prof = [1.0 + rng.uniform(-jag * 1.1, jag * 0.9) for _ in range(sides)]
    angles = [(j + rng.uniform(-0.25, 0.25)) * math.tau / sides for j in range(sides)]
    cs, sn = math.cos(rot), math.sin(rot)
    total = sum(h for h, _ in beds)

    def ring(z, scale, tilt):
        out = []
        for j in range(sides):
            a = angles[j]
            r = prof[j] * scale * (1.0 + rng.uniform(-0.025, 0.025))
            x, y = math.cos(a) * radii[0] * r, math.sin(a) * radii[1] * r
            dz = (top_tilt[0] * math.cos(a) * radii[0] + top_tilt[1] * math.sin(a) * radii[1]) * tilt
            out.append(m._add_v((centre[0] + x * cs - y * sn, centre[1] + x * sn + y * cs, z + dz)))
        return out

    def band(lo, hi, mat):
        mi = m._midx(mat)
        for j in range(sides):
            jn = (j + 1) % sides
            m._add_f([lo[j], lo[jn], hi[jn], hi[j]], mi)

    prev = ring(z0, 0.97, 0.0)
    z = z0
    for i, (h, mat) in enumerate(beds):
        z += h
        last = i == len(beds) - 1
        bulge = 1.0 + (0.03 if i % 2 == 0 else -0.01)
        nxt = ring(z - (0.15 * h if last else 0.0), (1.0 - taper * (z - z0) / total) * bulge, 0.85 if last else 0.0)
        band(prev, nxt, mat)
        prev = nxt
    top = ring(z, (1.0 - taper) * 0.82, 1.0)
    band(prev, top, beds[-1][1])
    ti = m._midx(top_mat)
    c = m._add_v((centre[0], centre[1], z + 0.05))
    for j in range(sides):
        m._add_f([top[j], top[(j + 1) % sides], c], ti)


def build_hollow_jaw_crag_crown():
    """The crag behind and above the cave mouth: one massive sandstone body banded with ochre, rust and grey strata,
    a tower, a buttress and a riven spire rising from it, bleached caps and blocks fallen to its foot. Fitted to its
    widest footprint (8.4 x 6.65 x 4.8 m); materials keep the names the regional cave palettes recolour."""
    m = env.EnvMesh(env.mats_from_linear(CRAG_MATS))
    crag_column(m, (0.0, 0.3), (3.55, 1.85), 11, 0.05, 12800,
                [(0.8, "shade"), (0.3, "seam"), (0.9, "bright"), (0.25, "rust"), (0.85, "shade"), (0.3, "grey"), (1.0, "bright")],
                top_tilt=(0.04, -0.06))
    crag_column(m, (-0.5, 0.55), (2.3, 1.35), 9, 0.15, 12820, [(0.35, "seam"), (1.0, "bright")], z0=4.2, top_tilt=(0.08, -0.05))
    # Tower (left), buttress (right) and the spire on the buttress.
    crag_column(m, (-2.6, 0.35), (1.05, 1.0), 7, 0.3, 12830,
                [(2.0, "bright"), (0.3, "rust"), (1.8, "shade"), (0.25, "seam"), (2.25, "bright")], top_tilt=(-0.12, 0.0))
    crag_column(m, (2.5, 0.4), (0.95, 1.05), 7, -0.3, 12840,
                [(2.3, "shade"), (0.3, "seam"), (1.6, "bright"), (1.2, "shade")], top_tilt=(0.1, 0.0))
    m.faceted_chunk((2.65, 0.6, 6.0), (0.4, 0.45, 0.85), "bright", top_mat="cap", sides=5, rot_z=0.5, bevel=0.3, jag=0.3, lean=(0.08, 0.0),
                    seed=12850)
    # A broad foot spreading to the full width, and three blocks fallen from the face.
    m.faceted_chunk((0.0, 0.0, 0.12), (4.15, 2.3, 0.4), "shade", top_mat="seam", sides=12, rot_z=0.02, bevel=0.35, jag=0.2, seed=12860)
    for k, (x, y, sz) in enumerate(((-3.4, -1.9, 0.55), (3.5, -1.7, 0.6), (1.0, -2.05, 0.4))):
        m.faceted_chunk((x, y, sz * 0.55), (sz * 1.2, sz, sz * 0.75), "grey" if k == 2 else "bright", top_mat="cap", sides=6,
                        rot_z=k * 1.3, jag=0.35, top_tilt=(0.3, -0.2), seed=12930 + k)
    fit_box(m, (-4.21, 0.0, -2.19), (4.21, 6.65, 2.59))
    return [m.build_object("hollow_jaw_crag_crown", max_ao_dist=2.4, ground_ao_height=0.8, ray_count=20)]


def build_hollow_jaw_crag_shoulder():
    """A shoulder crag flanking the mouth: one tall sandstone buttress banded with strata, a slab split from it and
    leaning against its side, and two fallen blocks."""
    m = env.EnvMesh(env.mats_from_linear(CRAG_MATS))
    crag_column(m, (0.25, 0.2), (1.55, 1.25), 9, 0.25, 13000,
                [(0.7, "shade"), (0.3, "seam"), (0.8, "bright"), (0.25, "rust"), (0.9, "shade"), (0.25, "grey"), (0.8, "bright")],
                top_tilt=(-0.15, 0.05))
    m.faceted_chunk((-1.05, -0.05, 1.55), (0.38, 0.95, 1.6), "bright", top_mat="cap", sides=6, rot_z=0.1, lean=(-0.3, 0.0), bevel=0.12,
                    jag=0.3, seed=13040)
    m.faceted_chunk((0.15, 0.1, 0.1), (2.0, 1.55, 0.3), "shade", top_mat="seam", sides=10, bevel=0.35, jag=0.2, seed=13045)
    for k, (x, y, sz) in enumerate(((1.6, -1.05, 0.45), (-1.55, -1.0, 0.38))):
        m.faceted_chunk((x, y, sz * 0.6), (sz * 1.2, sz, sz * 0.75), "grey" if k else "bright", top_mat="cap", sides=5, rot_z=k * 1.7,
                        jag=0.35, top_tilt=(0.25, -0.2), seed=13060 + k)
    fit_box(m, (-2.04, 0.0, -1.35), (2.25, 4.59, 1.79))
    return [m.build_object("hollow_jaw_crag_shoulder", max_ao_dist=1.6, ground_ao_height=0.6, ray_count=20)]


MAT_LENGTH = 6.0   # the crossing mat tiles end to end along x: both ends share one cross-section
MAT_WIDTH = 3.2


def build_world_crossing_shingle_mat():
    """A path tile of river shingle, 6 x 3.2 m, laid end to end (or rotated 180 degrees) to make paths and fords.

    The sand bed is walkable and sits from 0.04 m above to 0.22 m below its origin, so it reads on a riverbed under
    shallow water as well as on dry ground. Its two ends have the same cross-section and no stone crosses them, so
    tiles join without a seam. Keeps the four materials FordShingle samples for its palette.
    """
    mats = env.mats_from_linear({
        "sand": ("river sand", (0.384, 0.267, 0.119), 0.92),
        "chalk": ("chalk stone", (0.442, 0.410, 0.284), 0.92),
        "slate": ("slate", (0.133, 0.160, 0.139), 0.92),
        "warm": ("warm stone", (0.280, 0.247, 0.164), 0.92),
    })
    bed = env.EnvMesh(mats)
    nx, ny = 12, 6
    half_l, half_w = MAT_LENGTH / 2, MAT_WIDTH / 2
    per = math.tau / MAT_LENGTH  # whole waves over the tile length keep both ends identical

    def edge(x, side):
        return side * half_w + 0.14 * math.sin(per * 2 * x + (0.6 if side > 0 else 2.1)) + 0.08 * math.sin(per * 3 * x + side)

    def height(x, t):
        crown = 0.025 * (1.0 - (2.0 * t - 1.0) ** 2)
        return 0.015 + crown + 0.012 * math.sin(per * 2 * x + 6.0 * t) + 0.008 * math.sin(per * 5 * x + 1.3)

    sand = bed._midx("sand")
    grid, skirt_l, skirt_r, floor_l, floor_r = [], [], [], [], []
    for i in range(nx + 1):
        x = -half_l + MAT_LENGTH * i / nx
        y0, y1 = edge(x, -1), edge(x, 1)
        grid.append([bed._add_v((x, y0 + (y1 - y0) * j / ny, height(x, j / ny))) for j in range(ny + 1)])
        skirt_l.append(bed._add_v((x, y0 - 0.32, -0.2)))
        skirt_r.append(bed._add_v((x, y1 + 0.32, -0.2)))
    for i in range(nx):
        for j in range(ny):
            bed._add_f([grid[i][j], grid[i + 1][j], grid[i + 1][j + 1], grid[i][j + 1]], sand)
        bed._add_f([skirt_l[i], skirt_l[i + 1], grid[i + 1][0], grid[i][0]], sand)
        bed._add_f([grid[i][ny], grid[i + 1][ny], skirt_r[i + 1], skirt_r[i]], sand)
        bed._add_f([skirt_r[i], skirt_r[i + 1], skirt_l[i + 1], skirt_l[i]], sand)
    for i, flip in ((0, True), (nx, False)):
        ring = [skirt_l[i]] + grid[i] + [skirt_r[i]]
        bed._add_f(ring[::-1] if flip else ring, sand)
    # Stones: a broken line of flat stepping slabs down the middle, cobbles and pebbles set into the bed around them.
    m = env.EnvMesh(mats)
    rng = random.Random(13100)
    inner = MAT_LENGTH / 2 - 0.35
    slabs = [(-2.1, 0.1), (-0.7, -0.12), (0.75, 0.08), (2.1, -0.1)]
    for k, (x, y) in enumerate(slabs):
        m.faceted_chunk((x, y, 0.02), (0.36, 0.3, 0.07), ("chalk", "warm")[k % 2], sides=7, rot_z=rng.uniform(0, 3), bevel=0.45,
                        jag=0.2, seed=13101 + k)
    cobbles = [p for p in scatter(13110, 40, inner, half_w - 0.35, 0.42, avoid=slabs) if abs(p[0]) <= inner][:12]
    for k, (x, y) in enumerate(cobbles):
        s = rng.uniform(0.15, 0.26)
        m.faceted_chunk((x, y, 0.01), (s, s * 0.78, s * 0.35), ("slate", "chalk", "warm")[k % 3], sides=6, rot_z=rng.uniform(0, 3),
                        bevel=0.5, jag=0.2, seed=13120 + k)
    pebbles = [p for p in scatter(13140, 200, inner + 0.15, half_w - 0.2, 0.2, avoid=slabs + cobbles) if abs(p[0]) <= inner + 0.15][:44]
    for k, (x, y) in enumerate(pebbles):
        s = rng.uniform(0.08, 0.15)
        t = (y - edge(x, -1)) / (edge(x, 1) - edge(x, -1))
        m.decal((x, y, height(x, t) + 0.004), (0, 0, 1), blob(s, s * 0.75, 5, seed=13150 + k), ("warm", "slate", "chalk")[k % 3],
                rot=rng.uniform(0, 3), lift=s * 0.5)
    # Bake the bed and the stones apart (a bed vertex under a pebble would bake black and smear across its cells), with
    # the ground shading under the skirts so the bed's swells stay evenly lit; then join them into one mesh.
    bed_obj = bed.build_object("world_crossing_shingle_bed", max_ao_dist=0.22, ground_ao_height=0.1, ray_count=16, z_floor=-0.3)
    obj = m.build_object("world_crossing_shingle_mat", max_ao_dist=0.22, ground_ao_height=0.1, ray_count=16, z_floor=-0.05)
    bpy.ops.object.select_all(action="DESELECT")
    bed_obj.select_set(True)
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.join()
    return [obj]


# ---------------------------------------------------------------------------------------------------------------
# Phase 4: trees and logs
#
# RegionalDressing.SOLID_TRUNKS blocks each tree with an upright cylinder on the model's origin, so every trunk
# rises straight and centred through the band the Chieftain's body meets (0.3-1.2 m), with ring radii chosen so
# the bark there averages the solid radius. Trunk rings stay horizontal, and the six-sided rings put a flat face,
# not an edge, toward the front (glTF +z, Blender -y): the pine's ChopNotch sits on that face.
# ---------------------------------------------------------------------------------------------------------------

TREE_AO = dict(max_ao_dist=1.6, ground_ao_height=0.45, ray_count=18)


def trunk_rings(m, spine, radii, band_mats, segs=6, flare=1.0, lobes=3, flute=0.0, rot0=0.0, cap_mat=None, seed=0,
                buttress=0.0, cap=True):
    """A trunk lofted through horizontal rings on `spine`; ring 0 spreads into `lobes` root buttresses.

    `buttress` instead throws ring 0 out into sharp fins (a forest giant's plank roots) while the ring's other
    points stay at the bole: the fins show without widening the bark the Chieftain walks into.

    band_mats[i] skins the band between ring i and i + 1, so a mossy foot or a plated lower bole can change colour
    without extra triangles. Triangles: 2 x segs per band + segs for the top cap (the base stays open in the ground).
    """
    rng = random.Random(seed)
    phase = rng.uniform(0, math.tau)
    grid = []
    for i, (c, r) in enumerate(zip(spine, radii)):
        ring = []
        for j in range(segs):
            a = rot0 + j * math.tau / segs
            rr = r * (1.0 + flute * math.cos(3 * a + phase)) * (1.0 + rng.uniform(-0.04, 0.04))
            if i == 0 and flare > 1.0:
                rr *= flare * (1.0 + 0.32 * max(0.0, math.cos(lobes * a + phase)))
            if i == 0 and buttress > 0.0:
                fin = max(0.0, math.cos(lobes * (a - rot0))) ** 4
                rr *= 1.0 + buttress * fin * rng.uniform(0.7, 1.25)
            ring.append(m._add_v((c[0] + math.cos(a) * rr, c[1] + math.sin(a) * rr, c[2])))
        grid.append(ring)
    for i in range(len(grid) - 1):
        mi = m._midx(band_mats[i])
        for j in range(segs):
            jn = (j + 1) % segs
            m._add_f([grid[i][j], grid[i][jn], grid[i + 1][jn], grid[i + 1][j]], mi)
    if not cap:  # the top ring is buried in a crown
        return
    top = spine[-1]
    ci = m._add_v((top[0], top[1], top[2] + radii[-1] * 0.4))
    mi = m._midx(cap_mat or band_mats[-1])
    for j in range(segs):
        m._add_f([grid[-1][j], grid[-1][(j + 1) % segs], ci], mi)


def limb(m, p0, p1, r0, r1, mat, segs=4, steps=1, bend=0.06, end_mat=None, seed=0):
    """A branch lofted out of a trunk or limb: open at its buried root, capped at the tip (end_mat for broken wood).

    Triangles: 2 x segs x steps + segs.
    """
    rng = random.Random(seed)
    v0, v1 = Vector(p0), Vector(p1)
    ez = (v1 - v0).normalized()
    up = Vector((0, 0, 1)) if abs(ez.z) < 0.9 else Vector((1, 0, 0))
    ex = ez.cross(up).normalized()
    ey = ez.cross(ex).normalized()
    bx, by = rng.uniform(-1, 1) * bend, rng.uniform(-1, 1) * bend
    grid = []
    for s in range(steps + 1):
        u = s / steps
        c = v0.lerp(v1, u) + (ex * bx + ey * by) * math.sin(u * math.pi) * (v1 - v0).length
        rad = r0 + (r1 - r0) * u
        grid.append([m._add_v(c + (ex * math.cos(a) + ey * math.sin(a)) * rad * (1 + rng.uniform(-0.08, 0.08)))
                     for a in (j * math.tau / segs + s * 0.3 for j in range(segs))])
    mi = m._midx(mat)
    for s in range(steps):
        for j in range(segs):
            jn = (j + 1) % segs
            m._add_f([grid[s][j], grid[s][jn], grid[s + 1][jn], grid[s + 1][j]], mi)
    ci = m._add_v(v1 + ez * r1 * 0.3)
    ei = m._midx(end_mat or mat)
    for j in range(segs):
        m._add_f([grid[-1][j], grid[-1][(j + 1) % segs], ci], ei)


def needle_pad(m, c, rx, ry, thick, droop, mat, lit_mat, n=10, rot=0.0, skew=0.0, lit_z=0.5, edge=0.14, seed=0):
    """One closed bough tier of a conifer (6 x n triangles): a raised crown over a star of drooping needle tufts,
    with a shaded edge band under the tufts.

    Every other rim point reaches further, so the outline reads as tufts; `skew` stretches the lee side (+x), as
    wind streams a pine's boughs. Faces turned up past lit_z take the lit (tip) material; the edge stays shaded.
    """
    rng = random.Random(seed)
    cx, cy, cz = c
    rim, inner = [], []
    for j in range(n):
        a = rot + (j + rng.uniform(-0.12, 0.12)) * math.tau / n
        reach = (1.0 if j % 2 == 0 else 0.7) * (1.0 + skew * math.cos(a)) * (1.0 + rng.uniform(-0.1, 0.1))
        x, y = math.cos(a) * rx * reach, math.sin(a) * ry * reach
        rim.append(Vector((cx + x, cy + y, cz - droop * min(reach, 1.2) + rng.uniform(-0.05, 0.05))))
        ai = a + math.pi / n
        inner.append(Vector((cx + math.cos(ai) * rx * 0.5, cy + math.sin(ai) * ry * 0.5, cz + thick * 0.55)))
    apex = Vector((cx + rx * skew * 0.25, cy, cz + thick))
    under = Vector((cx, cy, cz - thick * 0.45))
    low = [Vector((cx + (p.x - cx) * 0.9, cy + (p.y - cy) * 0.9, p.z - edge)) for p in rim]
    ri = [m._add_v(p) for p in rim]
    li = [m._add_v(p) for p in low]
    ii = [m._add_v(p) for p in inner]
    ai_, ui = m._add_v(apex), m._add_v(under)
    pos = {**{k: p for k, p in zip(ri, rim)}, **{k: p for k, p in zip(li, low)}, **{k: p for k, p in zip(ii, inner)},
           ai_: apex, ui: under}
    mi, ml = m._midx(mat), m._midx(lit_mat)

    def face(ids):
        a, b, cc = (pos[i] for i in ids[:3])
        nz = (b - a).cross(cc - a)
        m._add_f(ids, ml if nz.length > 1e-9 and nz.normalized().z > lit_z else mi)

    for j in range(n):
        jn = (j + 1) % n
        face([ai_, ii[j], ii[jn]])
        face([ri[jn], ii[j], ri[j]])
        face([ri[jn], ii[jn], ii[j]])
        m._add_f([ri[j], ri[jn], li[jn], li[j]], mi)
        face([li[j], ui, li[jn]])
    return rim


def bud(m, base, r, h, mat, rot=0.0):
    """A small closed three-sided cone (4 triangles): a pollen cone or a new candle on a pine's bough tips."""
    pts = [m._add_v((base[0] + math.cos(rot + j * math.tau / 3) * r, base[1] + math.sin(rot + j * math.tau / 3) * r, base[2]))
           for j in range(3)]
    tip = m._add_v((base[0], base[1], base[2] + h))
    mi = m._midx(mat)
    m._add_f(pts[::-1], mi)
    for j in range(3):
        m._add_f([pts[j], pts[(j + 1) % 3], tip], mi)


def drape(m, x0, x1, radius, z_axis, y_axis, arc, mat, cols=4, rows=3, lift=0.025, seed=0):
    """A mossy mantle over the top of a log lying along x: an open patch lifted just off the bark (2 x cols x rows tris)."""
    rng = random.Random(seed)
    grid = []
    for i in range(rows + 1):
        x = x0 + (x1 - x0) * i / rows
        ring = []
        for j in range(cols + 1):
            a = math.pi / 2 + arc[0] + (arc[1] - arc[0]) * j / cols
            r = radius(x) + lift + (0.0 if j in (0, cols) or i in (0, rows) else rng.uniform(0.01, 0.04))
            ring.append(m._add_v((x + rng.uniform(-0.03, 0.03), y_axis + math.cos(a) * r, z_axis + math.sin(a) * r)))
        grid.append(ring)
    mi = m._midx(mat)
    for i in range(rows):
        for j in range(cols):
            m._add_f([grid[i][j], grid[i][j + 1], grid[i + 1][j + 1], grid[i + 1][j]], mi)


def build_flora_forest_canopy_giant():
    """Forest: a towering broadleaf, buttressed at a mossy foot, its bole bare to a broad two-tier crown."""
    mats = env.mats_from_linear({
        "dark": ("Mat_Bark_Dark", (0.12, 0.09, 0.07), 0.96),
        "bark": ("Mat_Bark", (0.14, 0.075, 0.042), 0.95),
        "wood": ("Mat_Wood", (0.34, 0.22, 0.13), 0.92),
        "leaf": ("Mat_Canopy", (0.10, 0.26, 0.11), 0.96),
        "lit": ("Mat_Canopy_Lit", (0.17, 0.35, 0.14), 0.96),
    })
    m = env.EnvMesh(mats)
    spine = [(0.0, 0.0, -0.16), (0.0, 0.0, 0.32), (0.03, -0.01, 2.6), (0.1, -0.04, 4.85)]
    trunk_rings(m, spine, [0.62, 0.6, 0.56, 0.44], ["dark", "bark", "bark"], segs=8, lobes=4, buttress=1.3,
                rot0=0.3, cap=False, seed=6100)
    # Three great limbs fork into the crown; one lower limb has snapped to a pale stub.
    fork = Vector(spine[-1])
    for k, (end, r) in enumerate((((-1.1, 0.5, 6.0), 0.26), ((1.1, 0.4, 5.95), 0.25), ((0.15, -1.05, 6.05), 0.24))):
        limb(m, fork - Vector((0, 0, 0.5)), end, r, 0.11, "bark", seed=6110 + k)
    limb(m, (0.0, -0.3, 2.85), (0.55, -0.95, 3.25), 0.17, 0.13, "bark", segs=3, end_mat="wood", seed=6120)
    # The crown: four broad masses round the limb ends, two high over the fork.
    for k, (x, y, z, r) in enumerate(((-1.2, 0.5, 5.75, 1.32), (1.2, 0.45, 5.7, 1.3), (0.05, -1.15, 5.8, 1.3),
                                      (0.15, 1.15, 5.9, 1.25), (-0.5, -0.15, 6.62, 1.35), (0.65, 0.1, 6.67, 1.3))):
        m.leaf_clump((x, y, z), r, "leaf", "lit", flatten=0.84, seed=6130 + k)
    return [m.build_object("flora_forest_canopy_giant", **TREE_AO)]


def build_flora_valley_forked_alder():
    """Shore, marsh and badlands: a black alder whose bole forks into two leaning leaders and a side limb."""
    mats = env.mats_from_linear({
        "bark": ("bark", (0.089, 0.058, 0.032), 0.95),
        "leaf": ("alder leaf", (0.128, 0.227, 0.06), 0.96),
        "lit": ("alder light", (0.239, 0.32, 0.099), 0.96),
    })
    m = env.EnvMesh(mats)
    spine = [(0.0, 0.0, -0.14), (0.0, 0.0, 0.4), (0.0, 0.0, 1.25), (0.02, -0.01, 2.05)]
    trunk_rings(m, spine, [0.31, 0.3, 0.28, 0.24], ["bark"] * 3, flare=1.45, lobes=4, seed=6200)
    fork = Vector(spine[-1])
    leaders = (((-0.75, -0.3, 3.3), 0.21, 0.09), ((0.6, 0.4, 4.05), 0.22, 0.09))
    for k, (end, r0, r1) in enumerate(leaders):
        limb(m, fork - Vector((0, 0, 0.3)), end, r0, r1, "bark", segs=5, steps=2, bend=0.06, seed=6210 + k)
    limb(m, (0.0, 0.0, 1.7), (0.5, -0.8, 2.35), 0.11, 0.05, "bark", seed=6215)
    limb(m, (-0.3, -0.13, 2.5), (-1.0, 0.4, 2.95), 0.07, 0.04, "bark", segs=3, seed=6216)
    # Two rounded crown lobes, one on each leader with the fork open between them, and a mass on the side limb.
    for k, (x, y, z, r) in enumerate(((-0.85, -0.35, 3.45, 0.7), (-1.2, 0.25, 3.0, 0.56), (-0.5, -0.8, 3.1, 0.5),
                                      (-0.5, 0.2, 3.7, 0.52), (0.7, 0.45, 4.05, 0.7), (1.05, -0.1, 3.75, 0.56),
                                      (0.25, 0.8, 3.8, 0.55), (0.35, 0.1, 4.3, 0.5), (0.55, -0.85, 2.5, 0.56))):
        m.leaf_clump((x, y, z), r, "leaf", "lit", flatten=0.72, jitter=0.26, seed=6220 + k)
    return [m.build_object("flora_valley_forked_alder", **TREE_AO)]


PINE_SEASONS = {
    # slug: (Mat_Pine, Mat_Pine_Tip, extra material key, extra colour, Mat_Bark); colours are the shipped ones.
    "windbent_pine": ((0.068, 0.2, 0.12), (0.15, 0.32, 0.17), None, None, (0.2, 0.105, 0.056)),
    "pine_spring": ((0.09, 0.29, 0.13), (0.27, 0.43, 0.19), "Mat_SeasonAccent", (0.92, 0.8, 0.83), (0.2, 0.105, 0.056)),
    "flora_windbent_pine_spring": ((0.26, 0.42, 0.11), (0.44, 0.56, 0.16), "Mat_Blossom", (0.86, 0.56, 0.62), (0.2, 0.105, 0.056)),
    "windbent_pine_spring": ((0.14, 0.34, 0.15), (0.42, 0.55, 0.28), "Mat_Blossom", (0.88, 0.74, 0.8), (0.2, 0.105, 0.056)),
    "windbent_pine_autumn": ((0.16, 0.25, 0.08), (0.5, 0.35, 0.12), None, None, (0.2, 0.105, 0.056)),
    "flora_windbent_pine_autumn": ((0.52, 0.24, 0.06), (0.74, 0.38, 0.08), None, None, (0.2, 0.105, 0.056)),
    "flora_windbent_pine_winter": ((0.3, 0.38, 0.34), (0.86, 0.88, 0.92), "Mat_Snow", (0.86, 0.88, 0.92), (0.2, 0.105, 0.056)),
    "windbent_pine_winter": ((0.08, 0.18, 0.12), (0.82, 0.85, 0.88), "Mat_Snow", (0.86, 0.88, 0.91), (0.16, 0.1, 0.07)),
}
SEASONAL_PINES = [s for s in PINE_SEASONS if s != "windbent_pine"]
# Bough tiers, leaning downwind (+x) as they rise: centre, x and y radius, thickness, droop, tufts, lee skew.
PINE_TIERS = (((-0.3, 0.1, 2.5), 1.55, 1.2, 0.42, 0.34, 10, 0.06), ((-0.15, 0.0, 3.1), 1.35, 1.08, 0.4, 0.3, 10, 0.12),
              ((0.08, 0.1, 3.66), 1.0, 0.9, 0.38, 0.27, 10, 0.16), ((0.45, 0.0, 4.2), 0.82, 0.72, 0.34, 0.22, 8, 0.2),
              ((0.66, 0.05, 4.68), 0.64, 0.56, 0.3, 0.16, 8, 0.22), ((0.8, 0.0, 5.08), 0.42, 0.38, 0.26, 0.1, 8, 0.2))


def build_windbent_pine(slug="windbent_pine"):
    """Ridge, canyon and peaks (and the TREE resource node): a Scots pine bent by the wind, its plated lower bole
    rising straight through the worked-tree marks, then leaning downwind into orange upper bark and streamed boughs.

    Every seasonal swap is this same tree: one trunk, one set of boughs, the season's colours and its extras.
    """
    pine, tip, extra, extra_rgb, bark = PINE_SEASONS[slug]
    table = {
        "bark": ("Mat_Bark", bark, 0.95),
        "wood": ("Mat_Wood", (0.44, 0.25, 0.12), 0.9),
        "pine": ("Mat_Pine", pine, 0.96),
        "tip": ("Mat_Pine_Tip", tip, 0.96),
    }
    if extra:
        table["extra"] = (extra, extra_rgb, 0.85 if extra == "Mat_Snow" else 0.9)
    m = env.EnvMesh(env.mats_from_linear(table))
    # The SolidProps TREE body (r 0.32) and the WorkedMark band (r 0.27-0.29, y 0.88-1.22) are centred on the origin;
    # the bole stays upright to 1.3 m and a flat face looks forward onto the ChopNotch (z 0.09-0.31 at y 0.5).
    spine = [(0.0, 0.0, -0.13), (0.0, 0.0, 0.5), (0.0, 0.0, 1.3), (0.14, 0.0, 2.45), (0.42, 0.0, 3.6), (0.76, 0.0, 4.75)]
    trunk_rings(m, spine, [0.36, 0.31, 0.245, 0.2, 0.15, 0.09], ["bark", "bark", "wood", "wood", "wood"],
                flare=1.45, lobes=3, seed=6300)
    # Lee limbs carry the boughs; on the windward side only dead snags are left.
    for k, ((x, y, z), rx, *_rest) in enumerate(PINE_TIERS[:4]):
        lean = 0.14 + (z - 2.45) * 0.26
        side = -1.0 if k < 2 else 1.0  # the low boughs reach windward, the high ones stream downwind
        limb(m, (lean, 0.0, z - 0.3), (x + side * rx * 0.55, y + (0.25 if k % 2 else -0.25), z - 0.1),
             0.1, 0.05, "wood", seed=6310 + k)
    limb(m, (0.0, 0.0, 1.75), (-0.62, 0.18, 2.0), 0.07, 0.03, "wood", segs=3, seed=6320)
    limb(m, (0.02, 0.0, 2.1), (-0.5, -0.32, 2.45), 0.06, 0.03, "wood", segs=3, seed=6321)
    rims = []
    for k, (c, rx, ry, thick, droop, n, skew) in enumerate(PINE_TIERS):
        rims.append((c, rx, ry, needle_pad(m, c, rx, ry, thick, droop, "pine", "tip", n=n, rot=0.3 * k, skew=skew,
                                            lit_z=0.35, seed=6330 + k)))
    # The leader: a short, wind-flattened spire above the top tier. On the plain spring pines its tip is the season's
    # pale new candle; the boughs carry no extra shapes (owner review: cones and flecks on them read as odd white shapes).
    candle = slug in ("pine_spring", "windbent_pine_spring")
    m.faceted_chunk((0.92, 0.0, 5.42), (0.16, 0.13, 0.17), "pine", top_mat="extra" if candle else "tip", sides=4,
                    bevel=0.6, lean=(0.5, 0.0), seed=6340)
    if extra == "Mat_Snow":
        # Snow lying on each tier and banked against the windward foot.
        for k, (c, rx, ry, _rim) in enumerate(rims[:5]):
            m.leaf_clump((c[0] - rx * 0.12, c[1], c[2] + PINE_TIERS[k][3] * 0.62), rx * 0.6, "extra", "extra",
                         flatten=0.3, seed=6350 + k, jitter=0.2)
        m.faceted_chunk((-0.45, 0.1, -0.02), (0.5, 0.4, 0.09), "extra", sides=4, bevel=0.6, top_tilt=(-0.3, 0.0), seed=6360)
    elif extra and not candle:
        # Spring: pink pollen cones (Mat_Blossom) on the outer tufts.
        rng = random.Random(6370)
        for k, (c, rx, ry, rim) in enumerate(rims):
            for j, p in enumerate(rim):
                if j % 2 or (k > 3 and j % 4):
                    continue
                # Seat each bud on the bough's upper face, part-way between its raised centre and the tuft tip.
                q = Vector(c).lerp(p, 0.8)
                inner_z = c[2] + PINE_TIERS[k][3] * 0.55
                z = inner_z + (p.z - inner_z) * 0.6 - 0.03
                if extra == "Mat_SeasonAccent":
                    bud(m, (q.x, q.y, z), 0.07, 0.38, "extra", rng.uniform(0, 3))
                else:
                    bud(m, (q.x, q.y, z), 0.13, 0.26, "extra", rng.uniform(0, 3))
    return [m.build_object(slug, **TREE_AO)]


def build_flora_forest_understory_yew():
    """Forest understory: an old yew, its fluted red-brown bole hidden under a dense skirt of dark boughs."""
    mats = env.mats_from_linear({
        "bark": ("bark", (0.089, 0.058, 0.032), 0.95),
        "fresh": ("fresh yew", (0.096, 0.154, 0.049), 0.96),
        "dark": ("dark yew", (0.037, 0.074, 0.032), 0.96),
    })
    m = env.EnvMesh(mats)
    spine = [(0.0, 0.0, -0.08), (0.0, 0.0, 0.55), (0.0, 0.0, 1.25), (0.02, 0.02, 2.4), (0.05, 0.0, 3.4)]
    trunk_rings(m, spine, [0.24, 0.24, 0.23, 0.16, 0.08], ["bark"] * 4, flare=1.3, lobes=4, flute=0.12, seed=6400)
    for k, (end, r) in enumerate((((-0.95, 0.35, 1.35), 0.09), ((0.85, 0.55, 1.4), 0.09), ((0.25, -0.95, 1.3), 0.08))):
        limb(m, (0.0, 0.0, 1.35), end, r, 0.04, "bark", segs=3, seed=6410 + k)
    # Layered boughs: a broad skirt low on the bole, narrowing tiers above, a rounded crown.
    rng = random.Random(6420)
    tiers = ((6, 0.98, 1.0, 0.62), (5, 0.72, 1.8, 0.58), (4, 0.42, 2.6, 0.48), (3, 0.2, 3.2, 0.4))
    k = 0
    for count, ring, z, r in tiers:
        off = rng.uniform(0, math.tau)
        for j in range(count):
            a = off + j * math.tau / count + rng.uniform(-0.2, 0.2)
            d = ring * rng.uniform(0.88, 1.08)
            m.leaf_clump((math.cos(a) * d, math.sin(a) * d, z + rng.uniform(-0.12, 0.12)), r * rng.uniform(0.92, 1.1),
                         "dark", "fresh", flatten=0.5, lit_threshold=0.86, seed=6430 + k)
            k += 1
    m.leaf_clump((0.05, 0.0, 3.6), 0.38, "dark", "fresh", flatten=0.75, lit_threshold=0.7, seed=6460)
    return [m.build_object("flora_forest_understory_yew", **TREE_AO)]


def build_flora_forest_hollow_log():
    """Forest floor: a fallen trunk gone hollow, one end splintered where it broke, moss on its back and bracket
    fungus on its flank. SOLID_BLOCKS lists it, so its knee band is refitted to the shipped blocking box."""
    mats = env.mats_from_linear({
        "bark": ("bark", (0.089, 0.058, 0.032), 0.95),
        "wood": ("exposed wood", (0.374, 0.223, 0.099), 0.92),
        "moss": ("moss", (0.104, 0.164, 0.038), 0.97),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(6500)
    segs, length, zc = 8, 2.9, 0.42

    def radius(x):
        return 0.45 - 0.05 * (x + length / 2) / length  # the root end is the thicker

    xs = [-length / 2, -0.55, 0.45, length / 2]
    prof = [1.0 + rng.uniform(-0.06, 0.06) for _ in range(segs)]
    outer, inner = [], []
    for i, x in enumerate(xs):
        o_ring, i_ring = [], []
        for j in range(segs):
            a = j * math.tau / segs + 0.2
            r = radius(x) * prof[j]
            # The broken (+x) end splinters into ragged teeth; the root end is sawn clean by rot.
            dx = rng.uniform(-0.05, 0.32) if i == len(xs) - 1 else rng.uniform(-0.04, 0.04) if i == 0 else 0.0
            sag = -0.03 * math.sin(math.pi * i / (len(xs) - 1))
            o_ring.append((x + dx, math.cos(a) * r, zc + sag + math.sin(a) * r * 0.94))
            ri = r * (0.62 if i in (0, len(xs) - 1) else 0.68)
            i_ring.append((x + dx * 0.7, math.cos(a) * ri, zc + sag + math.sin(a) * ri * 0.94))
        outer.append(o_ring)
        inner.append(i_ring)
    og = [[m._add_v(p) for p in r] for r in outer]
    ig = [[m._add_v(p) for p in r] for r in inner]
    mb, mw = m._midx("bark"), m._midx("wood")
    for i in range(len(xs) - 1):
        for j in range(segs):
            jn = (j + 1) % segs
            m._add_f([og[i][j], og[i][jn], og[i + 1][jn], og[i + 1][j]], mb)
            m._add_f([ig[i][jn], ig[i][j], ig[i + 1][j], ig[i + 1][jn]], mw)
    for e in (0, -1):  # the end grain: a rim of pale wood round the dark hollow
        for j in range(segs):
            jn = (j + 1) % segs
            m._add_f([ig[e][j], ig[e][jn], og[e][jn], og[e][j]], mw)
    # Moss mantles along the back, and a cushion where the bark has sloughed.
    drape(m, -1.2, -0.55, radius, zc, 0.0, (-0.8, 0.55), "moss", cols=3, rows=2, seed=6510)
    drape(m, 0.25, 0.8, radius, zc, 0.0, (-0.35, 0.75), "moss", cols=3, rows=2, seed=6511)
    for k, (x, a, r) in enumerate(((-0.3, 0.2, 0.2), (0.95, -0.3, 0.16), (-1.0, 0.95, 0.14))):
        rr = radius(x)
        m.leaf_clump((x, math.cos(math.pi / 2 + a) * rr, zc + math.sin(math.pi / 2 + a) * rr), r, "moss", "moss",
                     flatten=0.45, seed=6512 + k)
    # A snapped branch standing up from the trunk, and a second lying along the ground.
    limb(m, (-0.35, 0.05, zc + 0.3), (-0.55, -0.12, 1.15), 0.1, 0.07, "bark", segs=5, end_mat="wood", seed=6520)
    limb(m, (0.6, -0.3, zc - 0.15), (1.0, -0.62, 0.12), 0.08, 0.05, "bark", segs=4, end_mat="wood", seed=6521)
    # Bracket fungus shelves on the shaded flank.
    for k, (x, z, s) in enumerate(((0.55, 0.34, 0.16), (0.8, 0.5, 0.12), (-0.9, 0.28, 0.14))):
        m.faceted_chunk((x, -radius(x) - s * 0.35, z), (s, s * 0.7, 0.035), "wood", sides=5, bevel=0.5,
                        top_tilt=(0.0, -0.3), seed=6530 + k)
    fit_solid(m, (0.068, -0.012), (1.297, 0.448), -0.062, 1.173)
    return [m.build_object("flora_forest_hollow_log", max_ao_dist=0.7, ground_ao_height=0.3, ray_count=18, z_floor=-0.06)]


# ---------------------------------------------------------------------------------------------------------------
# Phase 5: ground cover. Walkable low cover drawn by the ten thousand, so every triangle is multiplied: ground
# cover <= 200 a model, the two sparse marsh and valley pieces well under their old counts. Each is fitted to the
# shipped bounds, because RegionalDressing places by the game's own radius, height and base.
# ---------------------------------------------------------------------------------------------------------------

COVER_AO = dict(max_ao_dist=0.22, ground_ao_height=0.05, ray_count=14)  # light: blades must not bake black
STONE_AO = dict(max_ao_dist=0.6, ground_ao_height=0.18, ray_count=14)


def cover_object(m, name, keep=0.5):
    """Build with the light cover AO, then keep only `keep` of its darkening: a tuft's blades crowd each other's
    rays, and the shipped cover carried no AO at all, so the full bake reads as black stubble."""
    obj = m.build_object(name, **COVER_AO)
    col = obj.data.color_attributes.get("Col")
    if col is not None:
        for d in col.data:
            r, g, b, a = d.color
            d.color = (1.0 - (1.0 - r) * keep, 1.0 - (1.0 - g) * keep, 1.0 - (1.0 - b) * keep, a)
    return obj


def blade(m, root, angle, h, w, lean, mat, tip_mat=None, curl=0.55):
    """One grass or reed blade from `root`, leaning `lean` x h toward `angle`: 2 triangles, 3 with a tip colour.

    `curl` is how far up the blade's knee sits; the tip leans further than the knee, so blades arch.
    """
    dx, dy = math.cos(angle), math.sin(angle)
    px, py = -dy * w * 0.5, dx * w * 0.5
    x0, y0, z0 = root
    kz = z0 + h * curl
    kx, ky = x0 + dx * lean * h * 0.35, y0 + dy * lean * h * 0.35
    bl, br = m._add_v((x0 - px, y0 - py, z0)), m._add_v((x0 + px, y0 + py, z0))
    kl, kr = m._add_v((kx - px * 0.6, ky - py * 0.6, kz)), m._add_v((kx + px * 0.6, ky + py * 0.6, kz))
    tip = m._add_v((x0 + dx * lean * h, y0 + dy * lean * h, z0 + h * (1.0 - 0.25 * lean * lean)))
    mi = m._midx(mat)
    if tip_mat:
        m._add_f([bl, br, kr, kl], mi)
        m._add_f([kl, kr, tip], m._midx(tip_mat))
    else:
        m._add_f([bl, br, kr], mi)
        m._add_f([bl, kr, kl], mi)
        m._add_f([kl, kr, tip], mi)


def tuft(m, root, n, h, w, mat, tip_mat=None, lean=0.35, toward=None, spread=1.0, seed=0):
    """A clump of n blades. With `toward` (an angle), the blades are combed that way by the wind."""
    rng = random.Random(seed)
    for b in range(n):
        if toward is None:
            a = b * math.tau / n + rng.uniform(-0.4, 0.4)
        else:
            a = toward + rng.uniform(-0.6, 0.6) * spread
        r = (rng.uniform(0.0, 0.05), rng.uniform(0.0, math.tau))
        base = (root[0] + math.cos(r[1]) * r[0], root[1] + math.sin(r[1]) * r[0], root[2])
        blade(m, base, a, h * rng.uniform(0.7, 1.1), w * rng.uniform(0.8, 1.2), lean * rng.uniform(0.6, 1.2), mat,
              tip_mat, curl=rng.uniform(0.45, 0.6))


def mound(m, c, rx, ry, h, mat, top_mat=None, sides=7, rot=0.0, peak=(0.0, 0.0), seed=0, skirt=0.06):
    """A low open-bottomed mound (3 x sides triangles): a sloping band, then a top fan to an apex at c + peak.

    The base ring sits `skirt` below c so the mound beds into sloping ground. Returns (rings, apex) for seating.
    """
    rng = random.Random(seed)
    cx, cy, cz = c
    cs, sn = math.cos(rot), math.sin(rot)
    ang = [(j + rng.uniform(-0.2, 0.2)) * math.tau / sides for j in range(sides)]
    prof = [1.0 + rng.uniform(-0.14, 0.12) for _ in range(sides)]

    def ring(scale, z, shift):
        pts = []
        for a, p in zip(ang, prof):
            x, y = math.cos(a) * rx * p * scale + shift[0], math.sin(a) * ry * p * scale + shift[1]
            pts.append((cx + x * cs - y * sn, cy + x * sn + y * cs, z + rng.uniform(-0.015, 0.015)))
        return pts

    base = ring(1.0, cz - skirt, (0.0, 0.0))
    mid = ring(0.72, cz + h * 0.62, (peak[0] * 0.5, peak[1] * 0.5))
    apex = (cx + peak[0] * cs - peak[1] * sn, cy + peak[0] * sn + peak[1] * cs, cz + h)
    gb, gm = [m._add_v(p) for p in base], [m._add_v(p) for p in mid]
    ga = m._add_v(apex)
    mi, mt = m._midx(mat), m._midx(top_mat or mat)
    for j in range(sides):
        jn = (j + 1) % sides
        m._add_f([gb[j], gb[jn], gm[jn], gm[j]], mi)
        m._add_f([gm[j], gm[jn], ga], mt)
    return mid, apex


def on_mound(mid, apex, t, a):
    """A point on a mound's top fan: `t` 0 at the apex to 1 at the mid ring, toward angle `a` (from the apex)."""
    ax, ay, az = apex
    best = max(mid, key=lambda p: math.cos(math.atan2(p[1] - ay, p[0] - ax) - a))
    return (ax + (best[0] - ax) * t, ay + (best[1] - ay) * t, az + (best[2] - az) * t - 0.01)


def stalk(m, p0, p1, w, mat):
    """A thin stem: one tapering triangle, turned across the line of sight by its own yaw."""
    a = math.atan2(p1[1] - p0[1], p1[0] - p0[0]) + math.pi / 2 if (p1[0], p1[1]) != (p0[0], p0[1]) else 0.7
    dx, dy = math.cos(a) * w * 0.5, math.sin(a) * w * 0.5
    m._add_f([m._add_v((p0[0] - dx, p0[1] - dy, p0[2])), m._add_v((p0[0] + dx, p0[1] + dy, p0[2])), m._add_v(p1)],
             m._midx(mat))


def bipyramid(m, c, r, h, mat, sides=3, rot=0.0, tilt=(0.0, 0.0)):
    """A seed head, catkin or flower: two pyramids base to base (2 x sides triangles)."""
    ring = [m._add_v((c[0] + math.cos(rot + j * math.tau / sides) * r, c[1] + math.sin(rot + j * math.tau / sides) * r,
                      c[2])) for j in range(sides)]
    top = m._add_v((c[0] + tilt[0] * h, c[1] + tilt[1] * h, c[2] + h * 0.6))
    bot = m._add_v((c[0] - tilt[0] * h * 0.5, c[1] - tilt[1] * h * 0.5, c[2] - h * 0.4))
    mi = m._midx(mat)
    for j in range(sides):
        jn = (j + 1) % sides
        m._add_f([ring[j], ring[jn], top], mi)
        m._add_f([ring[jn], ring[j], bot], mi)


def capsule(m, c, r, h, mat, rot=0.0):
    """A cattail head: a three-sided spindle (12 triangles), blunt at both ends."""
    lo = [m._add_v((c[0] + math.cos(rot + j * math.tau / 3) * r, c[1] + math.sin(rot + j * math.tau / 3) * r, c[2] - h * 0.4))
          for j in range(3)]
    hi = [m._add_v((c[0] + math.cos(rot + 1.0 + j * math.tau / 3) * r, c[1] + math.sin(rot + 1.0 + j * math.tau / 3) * r,
                    c[2] + h * 0.4)) for j in range(3)]
    t, b = m._add_v((c[0], c[1], c[2] + h * 0.5)), m._add_v((c[0], c[1], c[2] - h * 0.5))
    mi = m._midx(mat)
    for j in range(3):
        jn = (j + 1) % 3
        m._add_f([lo[j], lo[jn], hi[j]], mi)
        m._add_f([lo[jn], hi[jn], hi[j]], mi)
        m._add_f([hi[j], hi[jn], t], mi)
        m._add_f([lo[jn], lo[j], b], mi)


def frond(m, root, angle, length, rise, width, mat, droop=0.55):
    """A fern frond arching out from the crown: a folded blade with a raised rib (8 triangles)."""
    dx, dy = math.cos(angle), math.sin(angle)
    px, py = -dy, dx
    pts = []
    for u, wf in ((0.38, 0.9), (0.72, 0.62)):
        x, y = root[0] + dx * length * u, root[1] + dy * length * u
        z = root[2] + rise * math.sin(u * math.pi * 0.9) - droop * rise * u * u
        half = width * wf * 0.5
        pts.append((m._add_v((x - px * half, y - py * half, z - half * 0.35)), m._add_v((x, y, z + half * 0.12)),
                    m._add_v((x + px * half, y + py * half, z - half * 0.35))))
    r0 = m._add_v(root)
    tip = m._add_v((root[0] + dx * length, root[1] + dy * length, root[2] + rise * 0.3 - droop * rise * 0.6))
    mi = m._midx(mat)
    (a0, a1, a2), (b0, b1, b2) = pts
    m._add_f([r0, a1, a0], mi)
    m._add_f([r0, a2, a1], mi)
    m._add_f([a0, a1, b1, b0], mi)
    m._add_f([a1, a2, b2, b1], mi)
    m._add_f([b0, b1, tip], mi)
    m._add_f([b1, b2, tip], mi)


def build_flora_valley_flowering_tussock():
    """Valley verges: a loose tussock of sedge and broad leaves with orange-gold flowers nodding above it."""
    mats = env.mats_from_linear({
        "leaf": ("alder leaf", (0.128, 0.227, 0.06), 0.92),
        "petals": ("petals", (0.567, 0.364, 0.177), 0.92),
        "sedge": ("sedge", (0.125, 0.184, 0.049), 0.92),
        "light": ("alder light", (0.239, 0.32, 0.099), 0.92),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7000)
    # One loose tussock: an upright heart of sedge and broad leaves, with blades sprawling out to either side.
    tuft(m, (0.0, 0.0, 0.0), 14, 0.42, 0.07, "sedge", "light", lean=0.55, seed=7001)
    tuft(m, (0.04, -0.03, 0.0), 5, 0.28, 0.12, "leaf", lean=0.9, seed=7002)
    tuft(m, (-0.32, 0.08, 0.0), 5, 0.3, 0.07, "sedge", "light", lean=1.2, toward=math.pi, seed=7003)
    tuft(m, (0.34, -0.04, 0.0), 5, 0.28, 0.07, "sedge", "light", lean=1.2, toward=0.0, seed=7004)
    for k in range(9):
        a = rng.uniform(0, math.tau)
        x, y = math.cos(a) * rng.uniform(0.04, 0.16), math.sin(a) * rng.uniform(0.03, 0.1)
        head = (x + math.cos(a) * rng.uniform(0.05, 0.22), y + math.sin(a) * rng.uniform(0.04, 0.14), 0.42 * rng.uniform(0.95, 1.15))
        stalk(m, (x, y, 0.0), head, 0.025, "sedge")
        bipyramid(m, head, 0.06, -0.07, "petals", sides=3, rot=a, tilt=(math.cos(a) * 0.3, math.sin(a) * 0.3))
    fit_box(m, (-0.615, -0.01, -0.374), (0.727, 0.473, 0.46))
    return [cover_object(m, "flora_valley_flowering_tussock")]


def build_flora_valley_meadow_tuft():
    """The valley's commonest cover (22,508 placements): a grassy hummock with three yellow wildflowers."""
    mats = env.mats_from_linear({
        "meadow": ("Mat_Meadow", (0.26, 0.42, 0.16), 0.94),
        "flower": ("Mat_Wildflower", (0.86, 0.72, 0.18), 0.94),
    })
    m = env.EnvMesh(mats)
    # A thin turf pad, barely proud of the ground: the shipped base sits 4 cm below it, so the skirt beds it in.
    mound(m, (0.0, 0.0, 0.0), 0.5, 0.44, 0.03, "meadow", sides=8, seed=7020, skirt=0.045)
    for k, (x, y, h) in enumerate(((-0.15, 0.08, 0.55), (0.16, -0.05, 0.62), (0.02, 0.14, 0.48), (0.08, -0.18, 0.5))):
        tuft(m, (x, y, 0.02), 5, h, 0.08, "meadow", lean=0.4, seed=7021 + k)
    for k, (x, y, h) in enumerate(((-0.2, -0.05, 0.56), (0.22, 0.12, 0.62), (0.04, -0.2, 0.5))):
        stalk(m, (x * 0.4, y * 0.4, 0.02), (x, y, h), 0.03, "meadow")
        bipyramid(m, (x, y, h), 0.075, -0.09, "flower", sides=3, rot=k * 1.3)
    # The shipped tuft's bounds: its node is turned 17.2 degrees, so the game reads its radius from the turned box.
    fit_box(m, (-0.5143, -0.1023, -0.4466), (0.5143, 0.6601, 0.4466))
    obj = cover_object(m, "flora_valley_meadow_tuft")
    obj.location = (0.0, 0.0, 0.06)
    obj.rotation_euler = (0.0, 0.0, math.radians(17.19))
    return [obj]


def build_flora_forest_fern_cluster():
    """Forest floor: a shuttlecock of arching fronds from a dark crown, half of them catching the light."""
    mats = env.mats_from_linear({
        "dark": ("Mat_Bark_Dark", (0.12, 0.09, 0.07), 0.94),
        "fern": ("Mat_Fern", (0.16, 0.36, 0.13), 0.94),
        "lit": ("Mat_Canopy_Lit", (0.17, 0.35, 0.14), 0.94),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7030)
    mound(m, (0.0, 0.0, 0.0), 0.16, 0.15, 0.14, "dark", sides=6, seed=7031, skirt=0.2)
    for k in range(10):
        a = k * math.tau / 10 + rng.uniform(-0.2, 0.2)
        upright = k % 3 == 0
        frond(m, (math.cos(a) * 0.05, math.sin(a) * 0.05, 0.1), a, rng.uniform(0.7, 0.85) * (0.75 if upright else 1.0),
              rng.uniform(0.75, 0.85) if upright else rng.uniform(0.4, 0.55), 0.32, "lit" if k % 2 else "fern",
              droop=0.35 if upright else 0.75)
    fit_box(m, (-0.871, -0.202, -0.716), (0.811, 0.952, 0.716))
    return [cover_object(m, "flora_forest_fern_cluster")]


def build_flora_shore_reed_fans():
    """Shore: two reed fans streaming downwind (+x), pale seed plumes standing out of the dark blades."""
    mats = env.mats_from_linear({
        "dark": ("reed dark", (0.078, 0.128, 0.056), 0.92),
        "pale": ("reed pale", (0.476, 0.389, 0.142), 0.92),
        "blade": ("reed blade", (0.205, 0.255, 0.085), 0.92),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7040)
    for k, (x, y, h, n) in enumerate(((-0.7, 0.1, 0.95, 12), (0.5, -0.3, 1.55, 17), (-0.1, 0.15, 0.8, 8))):
        for b in range(n):
            # A fan: blades spread along x (the wind line), leaning downwind.
            upwind = rng.random() < 0.3
            a = (math.pi if upwind else 0.55) + rng.uniform(-0.6, 0.6)
            lean = rng.uniform(0.1, 0.25) if upwind else rng.uniform(0.3, 0.65)
            blade(m, (x + rng.uniform(-0.06, 0.06), y + rng.uniform(-0.05, 0.05), 0.0), a, h * rng.uniform(0.6, 1.0),
                  0.12, lean, "dark" if b % 3 == 0 else "blade", "blade" if b % 3 == 0 else None)
        for s in range(4 if k < 2 else 2):
            top = (x + rng.uniform(0.0, 0.35), y + rng.uniform(-0.12, 0.12), h * rng.uniform(1.0, 1.15))
            stalk(m, (x, y, 0.0), top, 0.03, "pale")
            bipyramid(m, top, 0.035, 0.22, "pale", sides=3, rot=rng.uniform(0, 3), tilt=(0.35, 0.0))
    fit_box(m, (-1.403, -0.045, -0.577), (1.337, 1.587, 0.366))
    return [cover_object(m, "flora_shore_reed_fans")]


def build_flora_highlands_wind_turf():
    """Ridge: two tongues of turf combed flat by the wind, thick upwind (-x) and trailing out downwind, with grit."""
    mats = env.mats_from_linear({
        "turf": ("wind turf", (0.18, 0.22, 0.085), 0.92),
        "tip": ("turf tip", (0.374, 0.339, 0.119), 0.92),
        "grit": ("upland grit", (0.247, 0.223, 0.154), 0.92),
    })
    m = env.EnvMesh(mats)
    for k, (x, y, rx, ry, h) in enumerate(((-0.6, 0.12, 0.85, 0.42, 0.3), (0.55, -0.12, 0.8, 0.36, 0.24))):
        mid, apex = mound(m, (x, y, 0.0), rx, ry, h, "turf", sides=8, peak=(-rx * 0.45, 0.0), seed=7050 + k, skirt=0.14)
        rng = random.Random(7055 + k)
        for b in range(14):
            p = on_mound(mid, apex, rng.uniform(0.15, 0.95), rng.uniform(0, math.tau))
            blade(m, p, rng.uniform(-0.35, 0.35), rng.uniform(0.16, 0.26), 0.06, rng.uniform(0.9, 1.3), "tip")
    m.faceted_chunk((-1.05, -0.3, 0.02), (0.16, 0.13, 0.08), "grit", sides=5, bevel=0.4, seed=7058)
    fit_box(m, (-1.427, -0.163, -0.546), (1.238, 0.328, 0.481))
    return [cover_object(m, "flora_highlands_wind_turf")]


def build_flora_peaks_alpine_cushion():
    """Peaks: three tight cushion plants hugging the scree, starred with small cream flowers."""
    mats = env.mats_from_linear({
        "tips": ("alpine tips", (0.33, 0.394, 0.267), 0.92),
        "flower": ("alpine flower", (0.673, 0.586, 0.359), 0.92),
        "green": ("alpine green", (0.122, 0.187, 0.136), 0.92),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7060)
    for k, (x, y, rx, ry, h, n) in enumerate(((-0.45, 0.1, 0.55, 0.45, 0.32, 7), (0.45, -0.05, 0.5, 0.4, 0.28, 6),
                                              (0.0, -0.35, 0.3, 0.25, 0.2, 3))):
        mid, apex = mound(m, (x, y, 0.0), rx, ry, h, "green", "tips", sides=8, seed=7061 + k, skirt=0.16)
        for f in range(n):
            p = on_mound(mid, apex, rng.uniform(0.2, 0.85), rng.uniform(0, math.tau))
            bipyramid(m, (p[0], p[1], p[2] + 0.015), 0.06, 0.045, "flower", sides=3, rot=f)
    fit_box(m, (-0.958, -0.166, -0.582), (0.975, 0.255, 0.46))
    return [cover_object(m, "flora_peaks_alpine_cushion")]


def build_flora_marsh_grass_hummocks():
    """Marsh: three peat hummocks standing out of the wet, each crowned with a tussock of grass and pale sedge."""
    mats = env.mats_from_linear({
        "peat": ("black peat", (0.064, 0.062, 0.041), 0.92),
        "ground": ("marsh ground", (0.139, 0.173, 0.109), 0.92),
        "grass": ("marsh grass", (0.198, 0.263, 0.076), 0.92),
        "sedge": ("marsh sedge", (0.399, 0.364, 0.148), 0.92),
    })
    m = env.EnvMesh(mats)
    for k, (x, y, rx, ry, h, n) in enumerate(((-0.75, 0.0, 0.55, 0.5, 0.24, 9), (0.1, -0.1, 0.48, 0.45, 0.2, 8),
                                              (0.6, 0.2, 0.32, 0.3, 0.17, 6))):
        _mid, apex = mound(m, (x, y, 0.0), rx, ry, h, "ground", sides=6, seed=7070 + k, skirt=0.1)
        tuft(m, apex, n + 3, 0.55 - 0.06 * k, 0.12, "grass", "sedge", lean=0.8, seed=7075 + k)
        tuft(m, (apex[0] + 0.08, apex[1], apex[2]), 2, 0.45 - 0.05 * k, 0.09, "sedge", lean=0.9, seed=7078 + k)
    # Black peat seeps out round the hummocks' feet.
    mound(m, (-0.2, 0.02, -0.03), 1.25, 0.72, 0.04, "peat", sides=8, seed=7079, skirt=0.11)
    fit_box(m, (-1.29, -0.14, -0.653), (0.901, 0.734, 0.583))
    return [cover_object(m, "flora_marsh_grass_hummocks")]


def build_flora_marsh_root_knees():
    """Marsh: swamp-tree knees thrusting up from black peat, worn pale at their tips, with roots arching between."""
    mats = env.mats_from_linear({
        "peat": ("black peat", (0.064, 0.062, 0.041), 0.92),
        "bark": ("wet bark", (0.125, 0.101, 0.064), 0.92),
        "tip": ("root highlight", (0.289, 0.227, 0.139), 0.92),
    })
    m = env.EnvMesh(mats)
    mound(m, (0.0, 0.0, 0.0), 0.75, 0.42, 0.1, "peat", sides=7, seed=7080, skirt=0.12)
    knees = ((-0.25, 0.05, 1.0, 0.2), (0.35, -0.1, 0.75, 0.16), (-0.6, -0.15, 0.55, 0.14), (0.7, 0.18, 0.45, 0.12))
    for k, (x, y, h, r) in enumerate(knees):
        rng = random.Random(7081 + k)
        lean = (rng.uniform(-0.12, 0.12), rng.uniform(-0.08, 0.08))
        rings = []
        for u, rr in ((0.0, 1.0), (0.5, 0.82), (0.85, 0.55)):
            rings.append([m._add_v((x + lean[0] * u * h + math.cos(j * math.tau / 6 + k) * r * rr * rng.uniform(0.85, 1.1),
                                    y + lean[1] * u * h + math.sin(j * math.tau / 6 + k) * r * rr * rng.uniform(0.85, 1.1),
                                    u * h - (0.08 if u == 0.0 else 0.0))) for j in range(6)])
        tip = m._add_v((x + lean[0] * h, y + lean[1] * h, h))
        mb, mt = m._midx("bark"), m._midx("tip")
        for a, b in ((rings[0], rings[1]), (rings[1], rings[2])):
            for j in range(6):
                m._add_f([a[j], a[(j + 1) % 6], b[(j + 1) % 6], b[j]], mb)
        for j in range(6):
            m._add_f([rings[2][j], rings[2][(j + 1) % 6], tip], mt)
    for k, (p0, c, p1) in enumerate((((-0.25, 0.05, 0.2), (0.05, 0.1, 0.45), (0.35, -0.1, 0.12)),
                                     ((-0.6, -0.15, 0.15), (-0.45, -0.3, 0.32), (-0.25, -0.05, 0.1)),
                                     ((0.35, -0.1, 0.1), (0.55, 0.15, 0.3), (0.7, 0.18, 0.08)))):
        m.arc_tube(p0, c, p1, 0.07, 0.05, "bark", segs=4, steps=3, seed=7090 + k)
    fit_box(m, (-0.866, -0.122, -0.567), (1.018, 1.155, 0.521))
    return [cover_object(m, "flora_marsh_root_knees")]


def build_riverbank_reeds():
    """River banks and fords: a stand of bulrushes, brown cattails on straw stems among green leaves."""
    mats = env.mats_from_linear({
        "leaf": ("Mat_Leaf", (0.22, 0.34, 0.095), 0.94),
        "reed": ("Mat_Reed", (0.31, 0.42, 0.115), 0.94),
        "straw": ("Mat_Straw", (0.56, 0.4, 0.17), 0.94),
        "cattail": ("Mat_Cattail", (0.3, 0.132, 0.052), 0.94),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7100)
    tuft(m, (-0.15, 0.05, 0.0), 11, 0.9, 0.11, "leaf", "reed", lean=0.5, seed=7101)
    tuft(m, (0.3, -0.1, 0.0), 10, 0.8, 0.11, "reed", "leaf", lean=0.55, seed=7102)
    for k, (x, y, h) in enumerate(((-0.3, 0.0, 1.35), (-0.1, 0.18, 1.2), (0.1, -0.05, 1.45), (0.35, 0.12, 1.15),
                                   (0.45, -0.2, 1.3), (-0.05, -0.25, 1.05))):
        top = (x + rng.uniform(-0.06, 0.06), y + rng.uniform(-0.06, 0.06), h)
        stalk(m, (x, y, 0.0), (top[0], top[1], h + 0.12), 0.035, "straw")
        capsule(m, (top[0], top[1], h - 0.06), 0.032, 0.3, "cattail", rot=k)
    fit_box(m, (-0.729, -0.04, -0.534), (0.859, 1.53, 0.658))
    return [cover_object(m, "riverbank_reeds")]


def build_flora_valley_willow_sedge():
    """Valley wet margins: sedge with tawny seed heads and willow shoots, two slates bedded at its foot."""
    mats = env.mats_from_linear({
        "sedge": ("sedge", (0.125, 0.184, 0.049), 0.92),
        "seed": ("seed head", (0.405, 0.243, 0.068), 0.92),
        "leaf": ("willow leaf", (0.251, 0.298, 0.074), 0.92),
        "slate": ("slate", (0.133, 0.16, 0.139), 0.92),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7110)
    for k, (x, y) in enumerate(((-0.5, 0.15), (-0.1, -0.05), (0.35, 0.1))):
        tuft(m, (x, y, 0.0), 6, 0.5, 0.06, "sedge", lean=0.45, seed=7111 + k)
    for k in range(10):
        x, y = rng.uniform(-0.7, 0.6), rng.uniform(-0.3, 0.35)
        h = rng.uniform(0.75, 1.0)
        top = (x + rng.uniform(-0.12, 0.12), y + rng.uniform(-0.1, 0.1), h)
        stalk(m, (x, y, 0.0), top, 0.035, "sedge")
        bipyramid(m, top, 0.045, 0.24, "seed", sides=3, rot=k, tilt=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3)))
        for s in (-1, 1):
            a = rng.uniform(0, math.tau)
            z = h * rng.uniform(0.55, 0.8)
            q = (x + (top[0] - x) * z / h, y + (top[1] - y) * z / h, z)
            blade(m, q, a, 0.22, 0.07, 1.4, "leaf", curl=0.4)
    m.faceted_chunk((-0.75, -0.42, 0.04), (0.2, 0.15, 0.09), "slate", sides=5, bevel=0.4, top_tilt=(0.1, 0.0), seed=7121)
    m.faceted_chunk((0.55, 0.45, 0.03), (0.16, 0.13, 0.07), "slate", sides=5, bevel=0.4, seed=7122)
    fit_box(m, (-1.044, -0.056, -0.639), (0.904, 1.159, 0.675))
    return [cover_object(m, "flora_valley_willow_sedge")]


def build_rock_badlands_cooled_lava():
    """Badlands: a lobe of ropy pahoehoe lava, thickest at its source (-x), its rope crests weathered to rust."""
    mats = env.mats_from_linear({
        "lava": ("rope lava", (0.056, 0.048, 0.049), 0.92),
        "rust": ("oxidized ridge", (0.19, 0.092, 0.062), 0.92),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7130)
    sectors, rings = 16, (0.0, 0.22, 0.44, 0.64, 0.83, 1.0)
    outline = [1.0 + rng.uniform(-0.16, 0.12) for _ in range(sectors)]

    def height(x, y, r):
        # A sheet thickest at the source, rippled into ropes that bow downstream (+x).
        # Big rolling folds across the flow, finer ropes riding on them, the sheet thinning to its toes.
        fold = math.sin((x - 0.4 * y * y) * 7.0 + 0.6)
        return max(0.0, 0.06 * (1.0 - r ** 3) * (1.0 - 0.4 * x)) + 0.09 * fold * (1.0 - r ** 2.5), fold

    grid = []
    for ri, r in enumerate(rings):
        row = []
        for s in range(sectors if r > 0 else 1):
            a = (s + (0.5 if ri % 2 else 0.0)) * math.tau / sectors
            x, y = math.cos(a) * 1.0 * r * outline[s], math.sin(a) * 0.75 * r * outline[s]
            z, _ = height(x, y, r)
            row.append(m._add_v((x, y, z - (0.11 if r == 1.0 else 0.0))))
        grid.append(row)

    def face(ids):
        pts = [m.verts[i] for i in ids]
        cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
        r = min(1.0, math.hypot(cx, cy / 0.75))
        _, rope = height(cx, cy, r)
        m._add_f(ids, m._midx("rust" if rope > 0.55 and r < 0.95 else "lava"))

    for s in range(sectors):
        face([grid[0][0], grid[1][s], grid[1][(s + 1) % sectors]])
    for ri in range(1, len(rings) - 1):
        a, b = grid[ri], grid[ri + 1]
        for s in range(sectors):
            sn = (s + 1) % sectors
            if ri % 2:
                face([a[s], b[s], b[sn]])
                face([a[s], b[sn], a[sn]])
            else:
                face([a[s], b[s], a[sn]])
                face([a[sn], b[s], b[sn]])
    fit_box(m, (-1.45, -0.11, -1.078), (1.45, 0.242, 1.039))
    return [m.build_object("rock_badlands_cooled_lava", **STONE_AO)]


def build_rock_canyon_sandstone_chips():
    """Canyon: a heap of split sandstone slabs at the foot of a ledge (-x), smaller chips scattered out from it."""
    mats = env.mats_from_linear({
        "shade": ("sandstone shade", (0.426, 0.148, 0.056), 0.92),
        "seam": ("ochre seam", (0.302, 0.092, 0.029), 0.92),
        "bright": ("sandstone bright", (0.605, 0.289, 0.122), 0.92),
    })
    m = env.EnvMesh(mats)
    for k, (c, r, tilt, mat) in enumerate((((-0.85, 0.05, 0.12), (0.42, 0.34, 0.14), (0.25, -0.1), "shade"),
                                          ((-0.55, -0.25, 0.1), (0.32, 0.26, 0.11), (-0.2, 0.15), "seam"),
                                          ((-0.75, 0.1, 0.33), (0.3, 0.24, 0.09), (0.3, 0.1), "shade"),
                                          ((-0.3, 0.2, 0.08), (0.24, 0.2, 0.08), (-0.25, -0.1), "seam"))):
        m.faceted_chunk(c, r, mat, top_mat="bright", sides=5, bevel=0.35, jag=0.35, top_tilt=tilt,
                        rot_z=k * 1.1, seed=7140 + k)
    for k, (x, y, s) in enumerate(((0.05, -0.2, 0.16), (0.3, 0.15, 0.13), (0.6, -0.05, 0.1), (0.82, 0.25, 0.08),
                                   (1.0, -0.15, 0.07))):
        m.faceted_chunk((x, y, s * 0.4), (s, s * 0.8, s * 0.45), "shade", top_mat="bright", sides=4 if k < 2 else 3, bevel=0.3,
                        jag=0.3, rot_z=k * 0.9, seed=7150 + k)
    fit_box(m, (-1.4, -0.055, -0.62), (1.101, 0.457, 0.792))
    return [m.build_object("rock_canyon_sandstone_chips", **STONE_AO)]


# ---------------------------------------------------------------------------------------------------------------------
# Phase 6: the berry thicket and its seasons, the seasonal deposits and the seasonal scenery
# ---------------------------------------------------------------------------------------------------------------------

BUSH_AO = dict(max_ao_dist=0.9, ground_ao_height=0.3, ray_count=16)


def fit_map(m, lo, hi):
    """fit_box that also returns its mapping, so parts added afterwards land where they would have been fitted to."""
    xs, ys, zs = zip(*m.verts)
    src = ((min(xs), max(xs)), (min(ys), max(ys)), (min(zs), max(zs)))
    dst = ((lo[0], hi[0]), (-hi[2], -lo[2]), (lo[1], hi[1]))

    def f(v):
        return tuple(d[0] + (c - s[0]) * (d[1] - d[0]) / (s[1] - s[0]) for c, s, d in zip(v, src, dst))

    m.verts = [f(v) for v in m.verts]
    return f


def mushroom(m, base, h, cap_r, cap_h, stem_r, cap_mat, stem_mat, sides=6, lean=(0.0, 0.0), rot=0.0, dome=0.65):
    """A toadstool: a tapering stem under a domed cap with a pale gill underside (6 x sides triangles).

    Returns (rim, shoulder, apex) so warts can be seated on the cap.
    """
    bx, by, bz = base
    tx, ty, tz = bx + lean[0] * h, by + lean[1] * h, bz + h

    def ring(cx, cy, r, z, twist=0.0):
        return [(cx + math.cos(rot + twist + j * math.tau / sides) * r, cy + math.sin(rot + twist + j * math.tau / sides) * r, z)
                for j in range(sides)]

    zr = tz - cap_h * 0.2
    m.loft([ring(bx, by, stem_r * 1.2, bz - 0.02), ring(tx, ty, stem_r * 0.85, zr + cap_h * 0.1)], stem_mat,
           cap_bot=False, cap_top=False)
    rim = ring(tx, ty, cap_r, zr, 0.3)
    shoulder = ring(tx, ty, cap_r * 0.72, zr + cap_h * dome, 0.3)
    apex = (tx, ty, zr + cap_h)
    gr, gs = [m._add_v(p) for p in rim], [m._add_v(p) for p in shoulder]
    ga, gu = m._add_v(apex), m._add_v((tx, ty, zr + cap_h * 0.12))
    mc, ms = m._midx(cap_mat), m._midx(stem_mat)
    for j in range(sides):
        jn = (j + 1) % sides
        m._add_f([gr[j], gr[jn], gs[jn], gs[j]], mc)
        m._add_f([gs[j], gs[jn], ga], mc)
        m._add_f([gr[jn], gr[j], gu], ms)
    return rim, shoulder, apex


def wart(m, p, r, mat, rot=0.0):
    """A cap wart or crystal stud: a three-sided pyramid (3 triangles)."""
    ring = [m._add_v((p[0] + math.cos(rot + j * math.tau / 3) * r, p[1] + math.sin(rot + j * math.tau / 3) * r, p[2] - r * 0.2))
            for j in range(3)]
    top = m._add_v((p[0], p[1], p[2] + r * 0.7))
    mi = m._midx(mat)
    for j in range(3):
        m._add_f([ring[j], ring[(j + 1) % 3], top], mi)


def leaf(m, c, size, a, mat, tilt=0.15):
    """One fallen leaf lying flat: a diamond of 2 triangles, its tip lifted a little."""
    dx, dy = math.cos(a), math.sin(a)
    px, py = -dy, dx
    tip = m._add_v((c[0] + dx * size, c[1] + dy * size, c[2] + tilt * size))
    back = m._add_v((c[0] - dx * size * 0.7, c[1] - dy * size * 0.7, c[2] - tilt * size * 0.3))
    lft = m._add_v((c[0] + px * size * 0.42, c[1] + py * size * 0.42, c[2] + 0.008))
    rgt = m._add_v((c[0] - px * size * 0.42, c[1] - py * size * 0.42, c[2] + 0.008))
    mi = m._midx(mat)
    m._add_f([back, rgt, tip], mi)
    m._add_f([back, tip, lft], mi)


def on_clump(c, r, a, e, flatten=0.72, out=1.05):
    """A point on a leaf clump's ideal ellipsoid, toward azimuth `a` and elevation `e` (for snow and sprays above it)."""
    return (c[0] + math.cos(a) * math.cos(e) * r * out, c[1] + math.sin(a) * math.cos(e) * r * out,
            c[2] + math.sin(e) * r * flatten * out)


def clump(m, c, r, mat, lit_mat, flatten=0.72, seed=0):
    """leaf_clump that returns its own triangles, so fruit can be seated on the facets actually built."""
    start = len(m.faces)
    m.leaf_clump(c, r, mat, lit_mat, flatten=flatten, seed=seed)
    tris = []
    for idxs, _mi in m.faces[start:]:
        pts = [Vector(m.verts[i]) for i in idxs]
        tris += [(pts[0], pts[k], pts[k + 1]) for k in range(1, len(pts) - 1)]
    return (Vector(c), tris)


def seat(cl, a, e, sink, flatten=0.72):
    """Where a ray from the clump's centre toward (`a`, `e`) leaves its facets, pulled `sink` back inside, so a berry
    or flower set there is part-buried in the leaves instead of floating off them."""
    c, tris = cl
    d = Vector((math.cos(a) * math.cos(e), math.sin(a) * math.cos(e), math.sin(e) * flatten)).normalized()
    best = 0.0
    for p0, p1, p2 in tris:
        e1, e2 = p1 - p0, p2 - p0
        h = d.cross(e2)
        det = e1.dot(h)
        if abs(det) < 1e-9:
            continue
        inv = 1.0 / det
        sv = c - p0
        u = sv.dot(h) * inv
        if u < 0.0 or u > 1.0:
            continue
        q = sv.cross(e1)
        v = d.dot(q) * inv
        if v < 0.0 or u + v > 1.0:
            continue
        t = e2.dot(q) * inv
        if t > best:
            best = t
    p = c + d * max(best - sink, 0.0)
    return (p.x, p.y, p.z)


BERRY_BOUNDS = ((-1.0759, -0.0199, -1.0022), (1.0044, 1.28, 0.9942))
# slug: leaf, leaf lit, berry, berry lit, bark, wood (the shipped linear colours), material suffix, extra material,
# and what the berry sites carry. Spring sites flower; winter frosts the whole bush; the snow variant keeps red berries.
BERRY_SEASONS = {
    "berry_thicket": ((0.22, 0.34, 0.095), (0.37, 0.46, 0.16), (0.5, 0.025, 0.046), (0.74, 0.082, 0.054),
                      (0.2, 0.105, 0.056), (0.44, 0.25, 0.12), "", None, "berries"),
    "berry_thicket_spring": ((0.3, 0.44, 0.14), (0.45, 0.55, 0.22), (0.85, 0.8, 0.82), (0.93, 0.72, 0.78),
                             (0.2, 0.105, 0.056), (0.44, 0.25, 0.12), "", None, "flowers"),
    "flora_berry_thicket_spring": ((0.26, 0.42, 0.11), (0.44, 0.56, 0.16), (0.86, 0.56, 0.62), (0.96, 0.74, 0.76),
                                   (0.2, 0.105, 0.056), (0.44, 0.25, 0.12), "",
                                   ("Mat_Blossom", (0.86, 0.56, 0.62), 0.88), "flowers"),
    "berry_thicket_autumn": ((0.55, 0.28, 0.07), (0.72, 0.42, 0.12), (0.45, 0.05, 0.05), (0.68, 0.1, 0.08),
                             (0.2, 0.105, 0.056), (0.44, 0.25, 0.12), "", None, "berries"),
    "flora_berry_thicket_autumn": ((0.52, 0.24, 0.06), (0.74, 0.38, 0.08), (0.42, 0.1, 0.05), (0.66, 0.2, 0.07),
                                   (0.2, 0.105, 0.056), (0.44, 0.25, 0.12), "", None, "berries"),
    "berry_thicket_winter": ((0.72, 0.75, 0.8), (0.84, 0.86, 0.89), (0.78, 0.8, 0.84), (0.87, 0.88, 0.9),
                             (0.16, 0.1, 0.07), (0.44, 0.25, 0.12), "", ("Mat_Snow", (0.86, 0.88, 0.91), 0.94), "berries"),
    "berry_thicket_snow": ((0.454, 0.538, 0.366), (0.559, 0.622, 0.412), (0.65, 0.317, 0.332), (0.818, 0.357, 0.338),
                           (0.44, 0.373, 0.339), (0.608, 0.475, 0.384), ".001_snow",
                           ("Mat_Snow", (0.88, 0.9, 0.93), 0.85), "berries"),
}


def build_berry_thicket(slug="berry_thicket"):
    """The BERRY_BUSH resource and sparse dressing: a rounded bramble of leaf masses on a crown of woody stems, hung
    with clusters of berries the Chieftain picks by hand.

    Every season is this same bush, fitted to the base thicket's bounds so the season layer covers it exactly; only
    the colours change, spring sites flower, and winter adds snow on the upper masses (blossom sprays in
    flora_berry_thicket_spring).
    """
    leaf_c, lit_c, berry_c, berry_lit_c, bark_c, wood_c, sfx, extra, slots = BERRY_SEASONS[slug]
    table = {
        "bark": ("Mat_Bark" + sfx, bark_c, 0.94), "wood": ("Mat_Wood" + sfx, wood_c, 0.94),
        "leaf": ("Mat_Leaf" + sfx, leaf_c, 0.94), "lit": ("Mat_Leaf_Lit" + sfx, lit_c, 0.94),
        "berry": ("Mat_Berry" + sfx, berry_c, 0.94), "berry_lit": ("Mat_Berry_Lit" + sfx, berry_lit_c, 0.94),
    }
    if extra:
        table["extra"] = extra
    m = env.EnvMesh(env.mats_from_linear(table))
    rng = random.Random(7400)
    for k in range(5):
        a = k * math.tau / 5 + 0.3
        limb(m, (0.0, 0.0, -0.04), (math.cos(a) * 0.55, math.sin(a) * 0.5, 0.42), 0.075, 0.035, "bark", segs=3,
             end_mat="wood", seed=7401 + k)
    clumps = []
    for k in range(6):
        a = k * math.tau / 6 + rng.uniform(-0.2, 0.2)
        clumps.append(((math.cos(a) * 0.62, math.sin(a) * 0.6, 0.5 + rng.uniform(-0.05, 0.05)), 0.46 * rng.uniform(0.9, 1.1)))
    for k in range(3):
        a = k * math.tau / 3 + 0.5
        clumps.append(((math.cos(a) * 0.3, math.sin(a) * 0.28, 0.86), 0.42 * rng.uniform(0.9, 1.05)))
    clumps.append(((0.04, 0.02, 1.06), 0.36))
    built = [clump(m, c, r, "leaf", "lit", seed=7410 + k) for k, (c, r) in enumerate(clumps)]
    # Berry sites on the outward, upper skin of each mass: two on the low ring, one on each upper mass. Every berry is
    # seated where its own ray leaves the mass's facets (owner review: berries set on an ideal sphere floated).
    sites = []
    for k, (c, r) in enumerate(clumps):
        out = math.atan2(c[1], c[0]) if k < 9 else 2.0
        for j in range(2 if k < 6 else 1):
            a = out + ((j - 0.5) * 1.1 if k < 6 else 0.0) + rng.uniform(-0.25, 0.25)
            sites.append((k, a, rng.uniform(0.1, 0.55)))
    srng = random.Random(7420)
    for k, a, e in sites:
        if slots == "berries":
            for j, (da, de) in enumerate(((0.0, 0.14), (0.2, -0.06), (-0.2, -0.08))):
                q = seat(built[k], a + da, e + de, 0.02)
                bipyramid(m, q, 0.1, 0.19, "berry_lit" if j == 0 else "berry", sides=4, rot=srng.uniform(0, 3))
        else:
            for j in range(2):
                q = seat(built[k], a + srng.uniform(-0.25, 0.25), e + 0.1 + j * 0.15, 0.015)
                bipyramid(m, q, 0.12, 0.06, "berry_lit" if j == 0 else "berry", sides=5, rot=srng.uniform(0, 3))
    f = fit_map(m, *BERRY_BOUNDS)
    erng = random.Random(7450)
    if extra and extra[0] == "Mat_Snow":
        deep = slug == "berry_thicket_snow"
        for k in (6, 7, 8, 9, 0, 2, 4):
            c, r = clumps[k]
            m.leaf_clump(f((c[0], c[1], c[2] + r * 0.5)), r * (0.95 if deep else 0.8), "extra", "extra",
                         flatten=0.3 if deep else 0.22, seed=7450 + k, jitter=0.2)
    elif extra:
        for k in range(10):
            a = erng.uniform(0, math.tau)
            q = f(seat(built[6 + k % 4], a, erng.uniform(0.6, 1.0), 0.015))
            bipyramid(m, q, 0.12, 0.08, "extra", sides=5, rot=erng.uniform(0, 3))
    return [m.build_object(slug, **BUSH_AO)]


def build_ember_berries():
    """Badlands, autumn: a low, domed desert shrub on a short twisted trunk, studded with clusters of ember-red
    berries whose ripest fruit glows orange."""
    mats = env.mats_from_linear({
        "bark": ("Mat_Bark", (0.2, 0.105, 0.056), 0.94), "wood": ("Mat_Wood", (0.44, 0.25, 0.12), 0.94),
        "leaf": ("Mat_Leaf", (0.22, 0.34, 0.095), 0.94),
        "red": ("Mat_EmberRed", (0.75, 0.1, 0.03), 0.9), "hot": ("Mat_EmberHot", (0.95, 0.32, 0.08), 0.9),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7500)
    limb(m, (0.0, 0.0, -0.05), (0.04, 0.02, 0.2), 0.11, 0.085, "bark", segs=5, seed=7501)
    clumps = []
    for k in range(5):
        a = k * math.tau / 5 + 0.2
        end = (math.cos(a) * 0.42, math.sin(a) * 0.4, 0.38)
        limb(m, (0.04, 0.02, 0.16), end, 0.06, 0.03, "wood", segs=3, steps=2, bend=0.12, seed=7502 + k)
        clumps.append(((end[0] * 1.05, end[1] * 1.05, 0.5 + 0.06 * (k % 2)), 0.32))
    clumps += [((0.12, 0.08, 0.78), 0.33), ((-0.14, -0.06, 0.74), 0.3)]
    built = [clump(m, c, r, "leaf", "leaf", flatten=0.66, seed=7510 + k) for k, (c, r) in enumerate(clumps)]
    for k, (c, r) in enumerate(clumps):
        out = math.atan2(c[1], c[0])
        for j in range(2):
            a = out + (j - 0.5) * 1.2 + rng.uniform(-0.3, 0.3)
            e = rng.uniform(0.0, 0.6)
            for n, (da, de) in enumerate(((0.0, 0.15), (0.22, -0.06), (-0.22, -0.08))):
                bipyramid(m, seat(built[k], a + da, e + de, 0.018, flatten=0.66), 0.085, 0.16, "hot" if n == 0 else "red",
                          sides=3, rot=rng.uniform(0, 3))
    fit_box(m, (-0.6784, -0.0075, -0.663), (0.7341, 1.0093, 0.663))
    return [m.build_object("ember_berries", **BUSH_AO)]


def build_frostcap():
    """Peaks, winter: frost-split slate slabs crusted with pale reindeer lichen (the food), rimed with ice needles
    growing out of the cracks between them."""
    mats = env.mats_from_linear({
        "slate": ("Mat_Slate", (0.26, 0.3, 0.31), 0.94), "ice": ("Mat_Ice", (0.55, 0.72, 0.85), 0.55),
        "lichen": ("Mat_Lichen", (0.62, 0.66, 0.58), 0.95),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7520)
    slabs = [((-0.35, 0.25, 0.1), (0.42, 0.32, 0.12), 0.4), ((0.35, 0.18, 0.12), (0.38, 0.3, 0.14), 1.6),
             ((0.05, -0.32, 0.09), (0.46, 0.3, 0.11), 2.6), ((-0.45, -0.32, 0.06), (0.26, 0.22, 0.08), 0.9)]
    for k, (c, r, rot) in enumerate(slabs):
        top = m.faceted_chunk(c, r, "slate", sides=6, rot_z=rot, bevel=0.35, jag=0.3,
                              top_tilt=(rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15)), seed=7521 + k)
        if k < 3:
            tz = sum(p[2] for p in top) / len(top)
            mound(m, (c[0] + rng.uniform(-0.08, 0.08), c[1] + rng.uniform(-0.06, 0.06), tz), r[0] * 0.62, r[1] * 0.62,
                  0.1, "lichen", sides=6, rot=rot, seed=7530 + k, skirt=0.03)
    for k in range(9):
        a, d = rng.uniform(0, math.tau), rng.uniform(0.0, 0.28)
        h = rng.uniform(0.3, 0.75) if k else 0.8
        bipyramid(m, (math.cos(a) * d - 0.02, math.sin(a) * d + 0.02, h * 0.4 + 0.12), 0.05, h, "ice", sides=3,
                  rot=rng.uniform(0, 3), tilt=(rng.uniform(-0.15, 0.15), rng.uniform(-0.15, 0.15)))
    fit_box(m, (-0.726, -0.03, -0.6734), (0.7002, 0.8499, 0.5967))
    return [m.build_object("frostcap", **STONE_AO)]


def build_fairy_ring():
    """Forest, spring: a ring of brown field mushrooms on a mossy patch, a tall parasol standing inside it."""
    mats = env.mats_from_linear({
        "moss": ("Mat_Moss.001", (0.25, 0.35, 0.16), 0.98), "stem": ("Mat_Stem", (0.85, 0.82, 0.7), 0.9),
        "cap": ("Mat_BrownCap", (0.45, 0.3, 0.16), 0.9),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7540)
    mound(m, (0.0, 0.0, 0.0), 0.95, 0.9, 0.025, "moss", sides=10, seed=7541, skirt=0.03)
    n = 14
    for k in range(n):
        a = k * math.tau / n + rng.uniform(-0.12, 0.12)
        d = 0.68 + rng.uniform(-0.06, 0.06)
        h = rng.uniform(0.15, 0.28)
        mushroom(m, (math.cos(a) * d, math.sin(a) * d * 0.95, 0.01), h, h * rng.uniform(0.6, 0.75), h * 0.4,
                 0.018 + h * 0.05, "cap", "stem", sides=5, lean=(rng.uniform(-0.1, 0.1), rng.uniform(-0.1, 0.1)),
                 rot=rng.uniform(0, 1))
    mushroom(m, (0.12, -0.05, 0.01), 0.6, 0.3, 0.1, 0.035, "cap", "stem", sides=7, lean=(0.04, 0.02), dome=0.4)
    fit_box(m, (-1.0, -0.03, -0.9262), (0.9276, 0.6215, 0.9262))
    return [cover_object(m, "fairy_ring", keep=0.6)]


def build_fly_agaric():
    """Forest, autumn (no payout: it is poison): a clutch of fly agarics on a mossy hump, scarlet caps flecked with
    white warts, from a broad old cap down to a fresh button."""
    mats = env.mats_from_linear({
        "moss": ("Mat_Moss.001", (0.25, 0.35, 0.16), 0.98), "stem": ("Mat_Stem", (0.85, 0.82, 0.7), 0.9),
        "cap": ("Mat_Agaric", (0.75, 0.12, 0.08), 0.7), "wart": ("Mat_Wart", (0.9, 0.88, 0.8), 0.9),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7560)
    mound(m, (0.0, 0.0, 0.0), 0.75, 0.72, 0.03, "moss", sides=9, seed=7561, skirt=0.03)
    spec = [((-0.15, 0.1), 0.7, 0.3, 0.15, 0.05, 8, 10), ((0.3, -0.22), 0.5, 0.24, 0.13, 0.04, 7, 7),
            ((0.38, 0.32), 0.34, 0.18, 0.11, 0.032, 6, 5), ((-0.45, -0.32), 0.24, 0.13, 0.09, 0.025, 6, 3),
            ((-0.5, 0.42), 0.12, 0.08, 0.09, 0.02, 5, 2)]
    for k, ((x, y), h, cr, ch, sr, sides, warts) in enumerate(spec):
        rim, shoulder, apex = mushroom(m, (x, y, 0.01), h, cr, ch, sr, "cap", "stem", sides=sides,
                                       lean=(rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08)), rot=rng.uniform(0, 1),
                                       dome=0.75 if k < 4 else 0.95)
        for w in range(warts):
            j = rng.randrange(sides)
            if w % 3 == 2:
                a, b, t = shoulder[j], rim[j], rng.uniform(0.2, 0.5)
            else:
                a, b, t = apex, shoulder[j], rng.uniform(0.35, 0.95)
            p = (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t + 0.005)
            wart(m, p, cr * 0.09, "wart", rot=rng.uniform(0, 3))
    fit_box(m, (-0.8, -0.04, -0.7312), (0.7208, 0.716, 0.7312))
    return [cover_object(m, "fly_agaric", keep=0.6)]


def build_landmark_flint_outcrop():
    """Ridge quarry: a weathered chalk boulder studded with black flint nodules, some knapped open to glassy edges,
    with struck flakes in the grass. Interact stays at the origin."""
    mats = env.mats_from_linear({
        "rock": ("Mat_FlintRock", (0.34, 0.32, 0.29), 0.97), "dark": ("Mat_FlintRockDark", (0.22, 0.21, 0.2), 0.98),
        "nodule": ("Mat_FlintNodule", (0.18, 0.2, 0.23), 0.62), "edge": ("Mat_FlintEdge", (0.62, 0.7, 0.72), 0.45),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7580)
    m.faceted_chunk((0.1, 0.05, -0.2), (0.82, 0.44, 0.2), "dark", sides=7, bevel=0.4, jag=0.25, seed=7581)
    m.faceted_chunk((-0.05, 0.0, 0.08), (0.76, 0.42, 0.34), "rock", sides=8, bevel=0.48, jag=0.28, rot_z=0.15,
                    top_tilt=(0.08, 0.0), seed=7582)
    for k in range(7):
        a = k * math.tau / 7 + rng.uniform(-0.3, 0.3)
        e = rng.uniform(0.15, 0.7)
        c = (-0.05 + math.cos(a) * math.cos(e) * 0.6, math.sin(a) * math.cos(e) * 0.33, 0.1 + math.sin(e) * 0.3)
        m.faceted_chunk(c, (rng.uniform(0.15, 0.22), rng.uniform(0.12, 0.17), rng.uniform(0.09, 0.13)), "nodule",
                        top_mat="edge" if k % 2 == 0 else "nodule", sides=5, bevel=0.45, jag=0.35, rot_z=a, seed=7590 + k)
    for k in range(5):
        a, d = rng.uniform(0, math.tau), rng.uniform(0.85, 1.05)
        bipyramid(m, (math.cos(a) * d * 0.8, math.sin(a) * d * 0.5, 0.0), 0.12, 0.05, "edge" if k % 2 else "nodule",
                  sides=3, rot=rng.uniform(0, 3))
    fit_box(m, (-0.8, -0.34, -0.42), (0.74, 0.52, 0.42))
    return [m.build_object("landmark_flint_outcrop", **STONE_AO), env.add_empty("Interact", gltf_point((0.0, 0.0, 0.0)))]


def build_clay_pit():
    """Marsh: a shallow pit dug into the bank, its rim trampled mud, its floor wet clay with a seep of water, and cut
    clay blocks stacked at the lip ready to carry."""
    mats = env.mats_from_linear({
        "clay": ("Mat_Clay", (0.55, 0.28, 0.16), 0.98), "mud": ("Mat_Mud", (0.32, 0.22, 0.14), 0.98),
        "water": ("Mat_Water", (0.3, 0.38, 0.4), 0.4),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7600)
    sides = 10
    ang = [(j + rng.uniform(-0.2, 0.2)) * math.tau / sides for j in range(sides)]
    prof = [1.0 + rng.uniform(-0.1, 0.08) for _ in ang]

    def ring(r, z, jit=0.0):
        return [(math.cos(a) * r * p, math.sin(a) * r * p * 0.95, z + rng.uniform(-jit, jit)) for a, p in zip(ang, prof)]

    inner = ring(0.56, -0.01, 0.01)
    m.loft([ring(0.92, -0.04), ring(0.74, 0.07, 0.015), inner], "mud", cap_bot=False, cap_top=False)
    floor = [m._add_v(p) for p in inner]
    centre = m._add_v((0.05, 0.0, -0.06))
    for j in range(sides):
        m._add_f([floor[j], floor[(j + 1) % sides], centre], m._midx("clay"))
    seep = [m._add_v((-0.2 + math.cos(j * math.tau / 6) * 0.17, 0.15 + math.sin(j * math.tau / 6) * 0.13, -0.03))
            for j in range(6)]
    sc = m._add_v((-0.2, 0.15, -0.03))
    for j in range(6):
        m._add_f([seep[j], seep[(j + 1) % 6], sc], m._midx("water"))
    for k, (c, r, rot) in enumerate((((0.56, -0.36, 0.12), (0.17, 0.12, 0.1), 0.4), ((0.68, -0.12, 0.11), (0.16, 0.12, 0.09), 1.2),
                                      ((0.6, -0.25, 0.31), (0.15, 0.11, 0.09), 0.9), ((-0.05, -0.2, -0.02), (0.18, 0.13, 0.05), 2.0),
                                      ((0.15, 0.28, -0.02), (0.14, 0.1, 0.04), 0.3))):
        m.faceted_chunk(c, r, "clay", sides=5, bevel=0.18 if k < 3 else 0.4, jag=0.12, rot_z=rot, seed=7610 + k)
    fit_box(m, (-0.95, -0.03, -0.8774), (0.8559, 0.4, 0.8774))
    return [m.build_object("clay_pit", **STONE_AO)]


def build_ochre_seam():
    """Canyon quarry: a dark slate boulder split along a seam of red ochre, with crumbly pigment spilled at its foot."""
    mats = env.mats_from_linear({
        "slate": ("Mat_Slate", (0.26, 0.3, 0.31), 0.94), "ochre": ("Mat_Ochre.001", (0.8, 0.45, 0.12), 0.95),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7620)
    m.faceted_chunk((0.0, 0.0, 0.3), (0.74, 0.58, 0.32), "slate", sides=7, bevel=0.22, jag=0.25, top_tilt=(0.05, -0.04),
                    seed=7621)
    m.faceted_chunk((0.03, 0.01, 0.66), (0.62, 0.5, 0.07), "ochre", sides=7, bevel=0.3, jag=0.2, seed=7622)
    m.faceted_chunk((0.06, 0.03, 0.9), (0.5, 0.4, 0.2), "slate", top_mat="ochre", sides=6, bevel=0.25, jag=0.25,
                    rot_z=0.3, top_tilt=(-0.1, 0.06), seed=7623)
    for k in range(5):
        a = -0.6 + k * 0.45 + rng.uniform(-0.1, 0.1)
        m.faceted_chunk((math.cos(a) * 0.82, math.sin(a) * 0.68, 0.04), (0.11, 0.09, 0.06), "ochre", sides=5, bevel=0.5,
                        jag=0.35, rot_z=rng.uniform(0, 3), seed=7630 + k)
    for k in range(3):
        a = 2.2 + k * 0.9
        m.faceted_chunk((math.cos(a) * 0.85, math.sin(a) * 0.7, 0.03), (0.12, 0.08, 0.04), "slate", sides=5, bevel=0.5,
                        seed=7640 + k)
    fit_box(m, (-0.9609, 0.0, -0.7297), (0.8158, 1.13, 0.7194))
    return [m.build_object("ochre_seam", **STONE_AO)]


def build_salt_pan():
    """Shore: a dried brine flat inside a mud rim, its crust cracked into raised salt plates around a last pool of
    brine, with salt pinnacles where it dried first."""
    mats = env.mats_from_linear({
        "salt": ("Mat_Salt", (0.92, 0.9, 0.86), 0.9), "brine": ("Mat_Brine", (0.55, 0.65, 0.66), 0.4),
        "mud": ("Mat_Mud", (0.32, 0.22, 0.14), 0.98),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7650)
    mound(m, (0.0, 0.0, 0.0), 0.95, 0.9, 0.035, "mud", sides=9, seed=7651, skirt=0.03)
    crust = [m._add_v((math.cos(j * math.tau / 11) * 0.78 * (1.0 + rng.uniform(-0.08, 0.06)),
                       math.sin(j * math.tau / 11) * 0.74 * (1.0 + rng.uniform(-0.08, 0.06)), 0.03)) for j in range(11)]
    cc = m._add_v((0.0, 0.0, 0.04))
    for j in range(11):
        m._add_f([crust[j], crust[(j + 1) % 11], cc], m._midx("salt"))
    plates = scatter(7652, 7, 0.55, 0.52, 0.36, avoid=[(0.05, -0.05)])
    for k, (x, y) in enumerate(plates):
        m.faceted_chunk((x, y, 0.05), (rng.uniform(0.2, 0.26), rng.uniform(0.17, 0.22), 0.022), "salt", sides=5,
                        bevel=0.55, jag=0.25, rot_z=rng.uniform(0, 3), seed=7660 + k)
    pool = [m._add_v((0.05 + math.cos(j * math.tau / 7) * 0.2 * (1.0 + rng.uniform(-0.15, 0.1)),
                      -0.05 + math.sin(j * math.tau / 7) * 0.17, 0.05)) for j in range(7)]
    pc = m._add_v((0.05, -0.05, 0.05))
    for j in range(7):
        m._add_f([pool[j], pool[(j + 1) % 7], pc], m._midx("brine"))
    for k, (x, y) in enumerate(plates[:3]):
        m.faceted_chunk((x + 0.04, y, 0.17), (0.06, 0.05, 0.17), "salt", sides=4, bevel=0.5, jag=0.4, rot_z=k,
                        seed=7680 + k)
    fit_box(m, (-1.0, -0.02, -0.9262), (0.901, 0.374, 0.9262))
    return [cover_object(m, "salt_pan", keep=0.6)]


def build_blossom_thicket():
    """Forest, spring: a blackthorn in flower, three dark stems lifting a crown of pink and white blossom over a few
    leaves."""
    mats = env.mats_from_linear({
        "blossom": ("Mat_Blossom", (0.84, 0.58, 0.64), 0.95), "light": ("Mat_BlossomLight", (0.94, 0.8, 0.84), 0.94),
        "leaf": ("Mat_ShrubLeaf", (0.24, 0.4, 0.17), 0.96), "branch": ("Mat_BlossomBranch", (0.26, 0.16, 0.09), 0.97),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7700)
    tops = [(-0.3, 0.05, 1.05), (0.1, -0.05, 1.25), (0.35, 0.08, 0.95)]
    for k, t in enumerate(tops):
        limb(m, (0.02 * k, 0.0, -0.05), t, 0.055, 0.025, "branch", segs=3, steps=2, bend=0.08, seed=7701 + k)
    m.leaf_clump((-0.25, 0.08, 0.72), 0.22, "leaf", "leaf", flatten=0.7, seed=7710)
    m.leaf_clump((0.3, -0.06, 0.66), 0.2, "leaf", "leaf", flatten=0.7, seed=7711)
    built = [clump(m, (t[0], t[1], t[2] + 0.05), 0.3 if k == 1 else 0.26, "blossom", "light", flatten=0.75, seed=7720 + k)
             for k, t in enumerate(tops)]
    for k in range(8):
        q = seat(built[k % 3], rng.uniform(0, math.tau), rng.uniform(-0.2, 0.7), 0.012, flatten=0.75)
        bipyramid(m, q, 0.06, 0.05, "light", sides=5, rot=rng.uniform(0, 3))
    fit_box(m, (-0.46, -0.0536, -0.2735), (0.4786, 1.455, 0.234))
    return [m.build_object("blossom_thicket", **BUSH_AO)]


def build_snow_drifts():
    """Peaks and ridge, winter: wind-packed drifts, each a long whaleback whose crest leans to a steep lee face."""
    m = env.EnvMesh(env.mats_from_linear({"snow": ("Mat_Snow", (0.88, 0.9, 0.93), 0.85)}))
    for k, (x, y, rx, ry, h, rot) in enumerate(((-1.6, -0.25, 1.15, 0.72, 0.6, 0.1), (0.05, 0.38, 1.25, 0.8, 0.68, -0.08),
                                               (1.65, 0.15, 1.1, 0.7, 0.62, 0.05), (-0.75, 0.75, 0.5, 0.3, 0.25, 0.3),
                                               (0.9, -0.75, 0.45, 0.28, 0.2, -0.2))):
        mound(m, (x, y, 0.0), rx, ry, h, "snow", sides=10 if k < 3 else 7, rot=rot, peak=(rx * 0.35, 0.0),
              seed=7740 + k, skirt=0.05)
    fit_box(m, (-2.701, 0.0, -1.1969), (2.8227, 0.6923, 1.1598))
    return [cover_object(m, "snow_drifts", keep=0.5)]


def build_leaf_drift_line():
    """Forest, autumn: fallen leaves banked by the wind into a low windrow, loose leaves strewn along its crest."""
    m = env.EnvMesh(env.mats_from_linear({
        "litter": ("Mat_LeafLitter", (0.42, 0.22, 0.07), 0.97), "light": ("Mat_LeafLight", (0.6, 0.34, 0.1), 0.96),
        "dark": ("Mat_LeafDark", (0.28, 0.14, 0.06), 0.98),
    }))
    rng = random.Random(7760)

    def section(u):
        w = 0.2 * math.sin(math.pi * (0.08 + 0.84 * u)) + 0.03
        return -0.9 + 1.8 * u, 0.04 * math.sin(u * 5.0), w, 0.09 * math.sin(math.pi * (0.05 + 0.9 * u)) + 0.01

    rings = []
    for i in range(8):
        x, yc, w, h = section(i / 7)
        rings.append([(x, yc - w, -0.03), (x, yc - w * 0.4, h * 0.85), (x, yc + w * 0.3, h), (x, yc + w, -0.03)])
    m.loft(rings, "litter", cap_bot=False, cap_top=False, closed_ring=False)
    for k in range(24):
        x, yc, w, h = section(rng.uniform(0.06, 0.94))
        y, z = yc + rng.uniform(-0.5, 0.4) * w, h * 0.9 + 0.012
        leaf(m, (x, y, z), rng.uniform(0.08, 0.12), rng.uniform(0, math.tau), "light" if k % 3 else "dark")
    fit_box(m, (-0.9009, -0.0406, -0.2), (0.9012, 0.0993, 0.2))
    return [cover_object(m, "leaf_drift_line", keep=0.6)]


# ---------------------------------------------------------------------------------------------------------------
# Phase 7a: Hollow Jaw cave dressing (light, lore and floor pieces). CaveExpedition and HollowJawDressing place each
# a handful of times, so they are set pieces (Class C). Each is fitted to its shipped bounds, so the placements, the
# wall offsets, the fixed lights and the mesh-built collision of the cave-in debris keep working.
# ---------------------------------------------------------------------------------------------------------------

CAVE_AO = dict(max_ao_dist=0.6, ground_ao_height=0.2, ray_count=14)
CAVE_ROCK = {"chalk": ("Mat_Chalk", (0.46, 0.45, 0.37), 0.94), "slate": ("Mat_Slate", (0.26, 0.3, 0.31), 0.94)}
# The shipped glow materials emitted plain white; these glow in their own colour.
EMBER = ("Mat_Ember", (0.72, 0.16, 0.02), 0.94, (1.0, 0.32, 0.06), 2.4)
CAVE_DIRS = {
    "cave_entry_and_light": ["cave_light_ember_pit", "cave_light_glow_fungus", "cave_light_glow_worm_patch",
                             "cave_light_wall_sconce", "torch_bone_handle"],
    "cave_sound_and_lore": ["cave_cavein_debris", "cave_flint_vein", "cave_ochre_vein", "cave_stalagmite_small",
                            "shroom_inkcap", "shroom_ochre_bracket", "shroom_shelf_fungus", "tipped_pot"],
}
CAVE_SUBDIR = {slug: group for group, slugs in CAVE_DIRS.items() for slug in slugs}


def ring_at(c, r, z, sides, rot=0.0, rng=None, jit=0.0, squash=1.0):
    """A horizontal ring of `sides` points around c at height z (radius jittered by `jit` when rng is given)."""
    out = []
    for j in range(sides):
        a = rot + j * math.tau / sides
        k = 1.0 + (rng.uniform(-jit, jit) if rng else 0.0)
        out.append((c[0] + math.cos(a) * r * k, c[1] + math.sin(a) * r * k * squash, z))
    return out


def fan(m, rim, apex, mat, flip=False):
    """Close a ring with a fan to one point (len(rim) triangles)."""
    gr = [m._add_v(p) for p in rim]
    ga = m._add_v(apex)
    mi = m._midx(mat)
    for j in range(len(rim)):
        jn = (j + 1) % len(rim)
        m._add_f([gr[jn], gr[j], ga] if flip else [gr[j], gr[jn], ga], mi)


def shelf(m, c, r, a, mat, under_mat, n=5, droop=0.25, thick=0.035, span=2.6):
    """A bracket or shelf fungus: a half-disc plate jutting from c toward azimuth `a`, its rim dipping (4 x n tris)."""
    pts = []
    for j in range(n + 1):
        t = a - span / 2 + span * j / n
        edge = 1.0 if 0 < j < n else 0.55
        pts.append((c[0] + math.cos(t) * r * edge, c[1] + math.sin(t) * r * edge, c[2] - droop * r * edge))
    top = [m._add_v((p[0], p[1], p[2] + thick * 0.5)) for p in pts]
    bot = [m._add_v((p[0], p[1], p[2] - thick * 0.5)) for p in pts]
    ct, cb = m._add_v((c[0], c[1], c[2] + thick * 0.7)), m._add_v((c[0], c[1], c[2] - thick * 0.3))
    mt, mu = m._midx(mat), m._midx(under_mat)
    for j in range(n):
        m._add_f([top[j], top[j + 1], ct], mt)
        m._add_f([bot[j + 1], bot[j], cb], mu)
        m._add_f([bot[j], bot[j + 1], top[j + 1], top[j]], mt)


def build_cave_light_ember_pit():
    """A hearth ring of split slate, a few chalk-capped, round a low bed of pale ash, charred sticks burnt down to
    glowing ends and a heap of live coals."""
    mats = env.mats_from_linear({**CAVE_ROCK, "ember": EMBER})
    m = env.EnvMesh(mats)
    rng = random.Random(7700)
    for k in range(9):
        a = k * math.tau / 9 + rng.uniform(-0.1, 0.1)
        d = 0.44 + rng.uniform(-0.03, 0.03)
        r = rng.uniform(0.1, 0.14)
        m.faceted_chunk((math.cos(a) * d, math.sin(a) * d, r * 0.5), (r * 1.15, r * 0.85, r * 0.55), "slate",
                        top_mat="chalk" if k % 3 == 0 else "slate", sides=5, bevel=0.35, jag=0.3, rot_z=a + math.pi / 2,
                        top_tilt=(rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2)), seed=7701 + k)
    mound(m, (0.0, 0.0, 0.0), 0.36, 0.34, 0.05, "chalk", sides=9, seed=7711, skirt=0.02)
    for k in range(4):
        a = k * math.tau / 4 + 0.5
        limb(m, (math.cos(a) * 0.4, math.sin(a) * 0.4, 0.04), (math.cos(a + 0.3) * 0.08, math.sin(a + 0.3) * 0.08, 0.09),
             0.032, 0.026, "slate", segs=4, end_mat="ember", seed=7712 + k)
    for k in range(9):
        a, d = rng.uniform(0, math.tau), rng.uniform(0.0, 0.2)
        s = rng.uniform(0.045, 0.07)
        m.faceted_chunk((math.cos(a) * d, math.sin(a) * d, 0.05 + s * 0.3), (s, s * 0.8, s * 0.5),
                        "ember" if k % 3 else "slate", top_mat="ember", sides=4, bevel=0.4, jag=0.3, rot_z=a, seed=7720 + k)
    fit_box(m, (-0.552, 0.0, -0.537), (0.524, 0.18, 0.559))
    return [m.build_object("cave_light_ember_pit", **CAVE_AO)]


def build_cave_light_glow_fungus():
    """A clutch of slender bonnet mushrooms on a damp chalk stone, their bell caps glowing sea-green."""
    mats = env.mats_from_linear({
        "chalk": CAVE_ROCK["chalk"],
        "glow": ("Mat_GlowFungus", (0.3, 0.62, 0.42), 0.94, (0.36, 0.86, 0.55), 3.2),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7730)
    m.faceted_chunk((0.0, 0.02, 0.012), (0.15, 0.21, 0.018), "chalk", sides=6, bevel=0.45, jag=0.3, rot_z=0.3, seed=7731)
    spec = [((0.02, 0.0), 0.2), ((-0.07, 0.08), 0.16), ((0.08, 0.09), 0.13), ((0.07, -0.1), 0.15), ((-0.06, -0.09), 0.11),
            ((-0.11, 0.0), 0.08), ((0.12, 0.0), 0.07), ((0.0, 0.17), 0.09)]
    for k, ((x, y), h) in enumerate(spec):
        mushroom(m, (x, y, 0.02), h, 0.026 + h * 0.15, 0.036 + h * 0.13, 0.006 + h * 0.025, "glow", "chalk", sides=5,
                 lean=(x * 0.9 + rng.uniform(-0.06, 0.06), y * 0.9 + rng.uniform(-0.06, 0.06)), rot=rng.uniform(0, 1),
                 dome=0.92)
    for k in range(3):
        a = rng.uniform(0, math.tau)
        bipyramid(m, (math.cos(a) * 0.13, math.sin(a) * 0.17, 0.05), 0.018, 0.04, "glow", sides=3, rot=a)
    fit_box(m, (-0.169, 0.0, -0.245), (0.185, 0.222, 0.239))
    return [m.build_object("cave_light_glow_fungus", **CAVE_AO)]


def build_cave_light_glow_worm_patch():
    """Glow-worm larvae crawling in three loose trails over the damp floor, with beads of glowing silk among them."""
    mats = env.mats_from_linear({"glow": ("Mat_GlowWorm", (0.45, 0.62, 0.7), 0.94, (0.55, 0.85, 1.0), 3.6)})
    m = env.EnvMesh(mats)
    rng = random.Random(7740)
    trails = [((-0.38, -0.2), (0.35, 0.05), 0.15), ((-0.25, 0.28), (0.3, 0.3), -0.12), ((-0.05, -0.32), (0.18, -0.05), 0.2)]
    for t, ((x0, y0), (x1, y1), bow) in enumerate(trails):
        n = 7 if t < 2 else 5
        for k in range(n):
            u = (k + rng.uniform(-0.2, 0.2)) / (n - 1)
            x = x0 + (x1 - x0) * u - (y1 - y0) * bow * math.sin(u * math.pi)
            y = y0 + (y1 - y0) * u + (x1 - x0) * bow * math.sin(u * math.pi)
            a = math.atan2(y1 - y0, x1 - x0) + rng.uniform(-0.8, 0.8)
            ln = rng.uniform(0.05, 0.07)
            limb(m, (x, y, 0.016), (x + math.cos(a) * ln, y + math.sin(a) * ln, 0.018), 0.017, 0.011, "glow", segs=4,
                 steps=2, bend=0.25, seed=7741 + t * 10 + k)
    for k in range(10):
        a, d = rng.uniform(0, math.tau), math.sqrt(rng.uniform(0, 1))
        bipyramid(m, (math.cos(a) * d * 0.38, math.sin(a) * d * 0.32, 0.02), 0.008, rng.uniform(0.02, 0.05), "glow",
                  sides=3, rot=a)
    fit_box(m, (-0.403, -0.02, -0.337), (0.399, 0.073, 0.354))
    return [m.build_object("cave_light_glow_worm_patch", **CAVE_AO)]


def build_cave_light_wall_sconce():
    """A slate shelf wedged into the wall on two driven bone pegs, carrying a hollowed stone fat lamp whose wick
    burns low. The back (glTF z 0) meets the wall; it juts into the chamber."""
    mats = env.mats_from_linear({
        "bone": ("Mat_Bone", (0.77, 0.66, 0.44), 0.94), "slate": CAVE_ROCK["slate"], "ember": EMBER,
    })
    m = env.EnvMesh(mats)
    for k, x in enumerate((-0.09, 0.09)):
        limb(m, (x, -0.02, 0.05), (x * 0.8, 0.2, 0.15), 0.02, 0.015, "bone", segs=4, seed=7750 + k)
    m.faceted_chunk((0.0, 0.13, 0.17), (0.15, 0.14, 0.03), "slate", sides=5, bevel=0.3, jag=0.2, rot_z=0.2,
                    top_tilt=(0.0, -0.05), seed=7752)
    c = (0.0, 0.16)
    outer = [ring_at(c, 0.06, 0.19, 7), ring_at(c, 0.095, 0.24, 7, 0.2), ring_at(c, 0.085, 0.265, 7, 0.4)]
    m.loft(outer + [ring_at(c, 0.06, 0.25, 7, 0.4)], "slate", cap_bot=True, cap_top=False)
    fan(m, ring_at(c, 0.06, 0.25, 7, 0.4), (c[0], c[1], 0.252), "ember")
    rings = []
    for t, sc in ((0.0, 0.8), (0.4, 1.0), (0.75, 0.45), (1.0, 0.04)):
        rings.append(ring_at((c[0] + 0.01 * t, c[1] - 0.01 * t), 0.022 * sc, 0.255 + 0.125 * t, 4, t * 1.3))
    m.loft(rings, "ember", cap_bot=False, cap_top=False)
    fit_box(m, (-0.16, 0.0, -0.3), (0.16, 0.38, 0.0))
    return [m.build_object("cave_light_wall_sconce", **DETAIL_AO)]


def build_torch_bone_handle():
    """The loaned cave torch: a deer femur handle, knuckle down, bound to split pine sticks whose head is packed in
    resin and charred; the flame is its own node (torch_bone_handle_flame), second, for CaveTorch and the hand."""
    mats = env.mats_from_linear({
        "bone": ("Mat_Bone", (0.77, 0.66, 0.44), 0.93), "wood": ("Mat_Wood", (0.29, 0.135, 0.054), 0.96),
        "resin": ("Mat_Resin", (0.34, 0.21, 0.05), 0.42), "char": ("Mat_Charcoal", (0.055, 0.048, 0.044), 0.98),
    })
    m = env.EnvMesh(mats)
    m.faceted_chunk((0.0, 0.0, -0.015), (0.03, 0.025, 0.025), "bone", sides=6, bevel=0.45, jag=0.15, seed=7760)
    m.loft([ring_at((0, 0), 0.02, 0.0, 6), ring_at((0, 0), 0.016, 0.16, 6, 0.2), ring_at((0, 0), 0.019, 0.32, 6, 0.4),
            ring_at((0, 0), 0.023, 0.37, 6, 0.6)], "bone", cap_bot=False, cap_top=True)
    m.loft([ring_at((0, 0), 0.024, 0.2, 6, 0.1), ring_at((0, 0), 0.024, 0.235, 6, 0.1)], "wood", cap_bot=False, cap_top=False)
    for k in range(3):
        a = k * math.tau / 3
        limb(m, (math.cos(a) * 0.01, math.sin(a) * 0.01, 0.33), (math.cos(a) * 0.018, math.sin(a) * 0.018, 0.5),
             0.01, 0.009, "wood", segs=4, bend=0.0, seed=7761 + k)
    m.loft([ring_at((0, 0), 0.024, 0.38, 7), ring_at((0, 0), 0.031, 0.43, 7, 0.3), ring_at((0, 0), 0.029, 0.49, 7, 0.6)],
           "resin", cap_bot=True, cap_top=False)
    m.loft([ring_at((0, 0), 0.029, 0.49, 7, 0.6), ring_at((0, 0), 0.022, 0.525, 7, 0.9)], "char", cap_bot=False,
           cap_top=False)
    fan(m, ring_at((0, 0), 0.022, 0.525, 7, 0.9), (0.0, 0.0, 0.54), "char")
    fit_box(m, (-0.032, -0.04, -0.031), (0.029, 0.54, 0.031))
    handle = m.build_object("torch_bone_handle", **DETAIL_AO)

    fm = env.EnvMesh(env.mats_from_linear({
        "flame": ("Mat_Flame.001", (1.0, 0.48, 0.1), 0.3, (1.0, 0.52, 0.13), 3.2)}))
    rng = random.Random(7765)
    for k in range(3):
        a = k * math.tau / 3 + 0.4
        off = 0.0 if k == 0 else 0.012
        hh = 0.21 if k == 0 else rng.uniform(0.11, 0.15)
        rr = 0.026 if k == 0 else 0.016
        lean = (rng.uniform(-0.1, 0.1) * hh, rng.uniform(-0.1, 0.1) * hh)
        rings = []
        for t, sc in ((0.0, 0.85), (0.3, 1.0), (0.65, 0.5), (1.0, 0.03)):
            rings.append(ring_at((math.cos(a) * off + lean[0] * t * t, math.sin(a) * off + lean[1] * t * t), rr * sc,
                                 0.53 + hh * t, 4, t * 1.4 + k))
        fm.loft(rings, "flame", cap_bot=True, cap_top=False)
    fit_box(fm, (-0.029, 0.53, -0.028), (0.026, 0.74, 0.028))
    flame_obj = fm.build_object("torch_bone_handle_flame", **DETAIL_AO)
    return [handle, flame_obj]


def build_cave_cavein_debris():
    """A fallen roof: a low rubble dome of grit and chalk dust, broken ceiling slabs lying tilted on it, boulders and
    gravel at its foot. Its mesh is its collision, so its profile follows the shipped dome."""
    mats = env.mats_from_linear(dict(CAVE_ROCK))
    m = env.EnvMesh(mats)
    rng = random.Random(7770)
    sides = 14
    prof = [(3.0, -0.03), (2.45, 0.27), (1.85, 0.5), (1.2, 0.64), (0.55, 0.73)]

    def height(r):
        for (r0, z0), (r1, z1) in zip(prof, prof[1:]):
            if r1 <= r <= r0:
                return z0 + (z1 - z0) * (r0 - r) / (r0 - r1)
        return 0.76 if r < 0.55 else -0.03

    ang = [(j + rng.uniform(-0.25, 0.25)) * math.tau / sides for j in range(sides)]
    grid = [[m._add_v((math.cos(a) * r * rng.uniform(0.9, 1.08), math.sin(a) * r * rng.uniform(0.9, 1.08),
                       z + rng.uniform(-0.03, 0.03))) for a in ang] for r, z in prof]
    apex = m._add_v((0.05, -0.04, 0.76))
    for s in range(len(prof) - 1):
        for j in range(sides):
            jn = (j + 1) % sides
            mat = "chalk" if rng.random() < 0.35 else "slate"
            m._add_f([grid[s][j], grid[s][jn], grid[s + 1][jn], grid[s + 1][j]], m._midx(mat))
    for j in range(sides):
        m._add_f([grid[-1][j], grid[-1][(j + 1) % sides], apex], m._midx("chalk"))
    for k in range(10):
        a, r = rng.uniform(0, math.tau), rng.uniform(0.4, 2.3)
        rx, ry, rz = rng.uniform(0.38, 0.62), rng.uniform(0.28, 0.45), rng.uniform(0.06, 0.1)
        m.faceted_chunk((math.cos(a) * r, math.sin(a) * r, height(r) + rz * 0.2), (rx, ry, rz), "slate",
                        top_mat="chalk" if k % 3 == 0 else "slate", sides=5, bevel=0.25, jag=0.35, rot_z=rng.uniform(0, 3),
                        top_tilt=(rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3)), seed=7771 + k)
    for k in range(6):
        a, r = rng.uniform(0, math.tau), rng.uniform(2.2, 2.8)
        s = rng.uniform(0.2, 0.32)
        m.faceted_chunk((math.cos(a) * r, math.sin(a) * r, height(r) + s * 0.3), (s, s * 0.8, s * 0.6), "chalk",
                        top_mat="chalk", sides=6, bevel=0.4, jag=0.3, rot_z=a, seed=7790 + k)
    for k in range(14):
        a, r = rng.uniform(0, math.tau), rng.uniform(0.3, 2.9)
        s = rng.uniform(0.07, 0.13)
        m.faceted_chunk((math.cos(a) * r, math.sin(a) * r, height(r) + s * 0.2), (s, s * 0.8, s * 0.5),
                        "slate" if k % 2 else "chalk", sides=4, bevel=0.4, jag=0.3, rot_z=a, seed=7800 + k)
    fit_box(m, (-3.0, 0.0, -3.0), (3.0, 0.769, 3.0))
    return [m.build_object("cave_cavein_debris", max_ao_dist=1.0, ground_ao_height=0.25, ray_count=16)]


def build_cave_flint_vein():
    """A chalk boss in the passage wall studded with black flint nodules, a seam of flint running through it and some
    nodules knapped open to grey glassy faces, struck flakes at its foot."""
    mats = env.mats_from_linear({
        "face": ("flint face", (0.08, 0.076, 0.068), 0.6), "glint": ("flint glint", (0.201, 0.194, 0.177), 0.45),
        "rind": ("flint rind", (0.33, 0.298, 0.187), 0.94),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7810)
    m.faceted_chunk((0.07, 0.0, 0.2), (0.62, 0.27, 0.2), "rind", sides=8, bevel=0.3, jag=0.25, seed=7811)
    m.faceted_chunk((0.1, 0.02, 0.62), (0.54, 0.24, 0.2), "rind", sides=7, bevel=0.35, jag=0.28, rot_z=0.1,
                    top_tilt=(-0.06, 0.04), seed=7814)
    m.faceted_chunk((-0.4, 0.04, 0.24), (0.28, 0.22, 0.24), "rind", sides=6, bevel=0.4, jag=0.3, rot_z=0.6, seed=7812)
    m.faceted_chunk((0.08, 0.01, 0.42), (0.5, 0.22, 0.045), "face", sides=8, bevel=0.3, jag=0.15, seed=7813)
    for k in range(9):
        a = -math.pi / 2 + (k - 4) * 0.42 + rng.uniform(-0.15, 0.15)
        e = (0.1, 0.55, -0.15, 0.35, 0.75, 0.2, -0.1, 0.5, 0.05)[k]
        c = (0.07 + math.cos(a) * math.cos(e) * 0.56, math.sin(a) * math.cos(e) * 0.25, 0.42 + math.sin(e) * 0.34)
        s = rng.uniform(0.08, 0.13)
        m.faceted_chunk(c, (s, s * 0.8, s * 0.65), "face", top_mat="glint" if k % 3 == 0 else "face", sides=5, bevel=0.45,
                        jag=0.35, rot_z=a, seed=7820 + k)
    for k in range(5):
        a = rng.uniform(-1.0, 1.0) - math.pi / 2
        bipyramid(m, (math.cos(a) * 0.55, math.sin(a) * 0.32, 0.02), 0.07, 0.03, "glint" if k % 2 else "face", sides=3,
                  rot=rng.uniform(0, 3))
    fit_box(m, (-0.604, 0.126, -0.277), (0.754, 0.986, 0.31))
    return [m.build_object("cave_flint_vein", **CAVE_AO)]


def build_cave_ochre_vein():
    """A sandstone boss split along a deep red ochre seam, crumbs of pigment and sandstone spalls fallen below."""
    mats = env.mats_from_linear({
        "seam": ("ochre seam", (0.302, 0.091, 0.029), 0.96), "bright": ("sandstone bright", (0.605, 0.289, 0.122), 0.94),
        "shade": ("sandstone shade", (0.426, 0.148, 0.056), 0.94),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7830)
    m.faceted_chunk((0.05, 0.0, 0.2), (0.66, 0.28, 0.2), "shade", sides=8, bevel=0.25, jag=0.25, seed=7831)
    m.faceted_chunk((0.06, 0.0, 0.44), (0.62, 0.27, 0.06), "seam", sides=8, bevel=0.3, jag=0.2, seed=7832)
    m.faceted_chunk((0.1, 0.02, 0.64), (0.52, 0.23, 0.16), "shade", top_mat="bright", sides=7, bevel=0.3, jag=0.28,
                    rot_z=0.15, top_tilt=(-0.08, 0.05), seed=7833)
    m.faceted_chunk((-0.45, 0.02, 0.5), (0.18, 0.15, 0.1), "seam", sides=5, bevel=0.4, jag=0.35, rot_z=0.4, seed=7834)
    for k in range(6):
        a = -math.pi / 2 + rng.uniform(-1.1, 1.1)
        s = rng.uniform(0.05, 0.09)
        m.faceted_chunk((math.cos(a) * rng.uniform(0.4, 0.62), math.sin(a) * 0.3, 0.02), (s, s * 0.8, s * 0.5),
                        "seam" if k % 2 else "bright", sides=4, bevel=0.45, jag=0.35, rot_z=a, seed=7840 + k)
    fit_box(m, (-0.676, 0.135, -0.323), (0.786, 0.92, 0.266))
    return [m.build_object("cave_ochre_vein", **CAVE_AO)]


def build_cave_stalagmite_small():
    """A calcite stalagmite with rippled flowstone collars over a dark slate pool rim, two younger ones beside it."""
    mats = env.mats_from_linear(dict(CAVE_ROCK))
    m = env.EnvMesh(mats)
    rng = random.Random(7850)
    mound(m, (0.0, 0.0, 0.0), 0.17, 0.19, 0.05, "slate", sides=8, seed=7851, skirt=0.02)
    rings = [ring_at((0.0, 0.0), r, z, 6, z * 2.0, rng, 0.1) for r, z in
             ((0.15, 0.02), (0.12, 0.12), (0.115, 0.17), (0.09, 0.27), (0.08, 0.33), (0.05, 0.45))]
    m.loft(rings, "chalk", cap_bot=False, cap_top=False)
    fan(m, rings[-1], (0.01, -0.005, 0.55), "chalk")
    for k, (x, y, h, r) in enumerate(((0.12, 0.1, 0.24, 0.06), (-0.11, -0.11, 0.16, 0.05))):
        rr = [ring_at((x, y), r * s, h * t, 5, t + k, rng, 0.1) for s, t in ((1.0, 0.0), (0.65, 0.4), (0.35, 0.75))]
        m.loft(rr, "chalk", cap_bot=False, cap_top=False)
        fan(m, rr[-1], (x, y, h), "chalk")
    fit_box(m, (-0.169, 0.0, -0.199), (0.183, 0.55, 0.191))
    return [m.build_object("cave_stalagmite_small", **CAVE_AO)]


def inkcap(m, base, h, r, lean, rot, open_=0.0):
    """A shaggy ink cap: a pale stem under a tall bell cap whose rim is dissolving into black ink (~52 tris)."""
    bx, by, bz = base
    tx, ty = bx + lean[0] * h, by + lean[1] * h
    ch = h * (0.55 - 0.15 * open_)
    z0 = bz + h - ch
    m.loft([ring_at((bx, by), r * 0.3, bz - 0.02, 5, rot), ring_at((tx, ty), r * 0.22, z0 + ch * 0.4, 5, rot)], "stem",
           cap_bot=False, cap_top=False)
    rim = ring_at((tx, ty), r * (1.0 + 0.35 * open_), z0 - 0.01, 6, rot + 0.3)
    band = ring_at((tx, ty), r * (0.95 + 0.15 * open_), z0 + ch * 0.18, 6, rot + 0.3)
    mid = ring_at((tx, ty), r * 0.9, z0 + ch * 0.6, 6, rot + 0.3)
    top = ring_at((tx, ty), r * 0.55, z0 + ch * 0.92, 6, rot + 0.3)
    m.loft([rim, band], "ink", cap_bot=False, cap_top=False)
    m.loft([band, mid, top], "cap", cap_bot=False, cap_top=False)
    fan(m, top, (tx, ty, z0 + ch), "cap")
    fan(m, rim, (tx, ty, z0 + ch * 0.3), "ink", flip=True)


def build_shroom_inkcap():
    """Shaggy ink caps pushing up through a hump of dark litter: tall closed bells, the older ones opening and
    their rims melting into black ink."""
    mats = env.mats_from_linear({
        "stem": ("Mat_InkcapStem", (0.7, 0.66, 0.58), 0.95), "cap": ("Mat_InkcapCap", (0.5, 0.47, 0.42), 0.92),
        "ink": ("Mat_InkcapInk", (0.05, 0.045, 0.045), 0.6), "soil": ("Mat_Litter", (0.12, 0.08, 0.05), 0.98),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7860)
    mound(m, (0.0, 0.0, 0.0), 0.4, 0.4, 0.05, "soil", sides=9, seed=7861, skirt=0.02)
    spec = [((-0.3, 0.3), 0.5, 0.075, 0.5), ((0.24, 0.35), 0.43, 0.07, 0.8), ((-0.03, -0.07), 0.46, 0.08, 0.2),
            ((0.17, -0.25), 0.47, 0.075, 0.0), ((-0.2, 0.1), 0.49, 0.08, 0.4), ((-0.3, 0.14), 0.34, 0.06, 0.0),
            ((0.1, 0.12), 0.28, 0.055, 0.0)]
    for k, ((x, y), h, r, op) in enumerate(spec):
        inkcap(m, (x, y, 0.02), h, r, (rng.uniform(-0.08, 0.08), rng.uniform(-0.08, 0.08)), rng.uniform(0, 1), op)
    for k in range(3):
        a, d = rng.uniform(0, math.tau), rng.uniform(0.1, 0.3)
        bipyramid(m, (math.cos(a) * d, math.sin(a) * d, 0.04), 0.03, 0.02, "ink", sides=4, rot=a)
    fit_box(m, (-0.42, 0.0, -0.442), (0.34, 0.554, 0.428))
    return [m.build_object("shroom_inkcap", **CAVE_AO)]


def build_shroom_ochre_bracket():
    """A rotten log end on the cave floor, tiered with ochre bracket fungi along its flank, a few young ones on the
    ground beside it."""
    mats = env.mats_from_linear({
        "wood": ("Mat_RotWood", (0.2, 0.13, 0.08), 0.98), "cap": ("Mat_OchreBracket", (0.72, 0.42, 0.18), 0.9),
        "under": ("Mat_BracketGill", (0.45, 0.35, 0.24), 0.95),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7870)
    rings = []
    for k, x in enumerate((-0.36, -0.1, 0.18, 0.42)):
        r = (0.12, 0.125, 0.115, 0.1)[k]
        rings.append([(x + rng.uniform(-0.015, 0.015), math.cos(j * math.tau / 7 + 0.3) * r * rng.uniform(0.9, 1.1),
                       0.1 + math.sin(j * math.tau / 7 + 0.3) * r * rng.uniform(0.85, 1.05)) for j in range(7)])
    m.loft(rings, "wood", cap_bot=True, cap_top=True)
    for k in range(8):
        x = -0.3 + k * 0.09 + rng.uniform(-0.02, 0.02)
        side = 1 if k % 2 else -1
        z = rng.uniform(0.08, 0.17)
        shelf(m, (x, side * 0.11, z), rng.uniform(0.08, 0.12), side * math.pi / 2 + rng.uniform(-0.3, 0.3), "cap", "under",
              droop=0.2)
    for k, (x, y) in enumerate(((0.2, -0.36), (-0.25, 0.3), (0.4, 0.22))):
        shelf(m, (x, y, 0.04), 0.06, rng.uniform(0, math.tau), "cap", "under", span=math.tau * 0.9, droop=0.1)
    fit_box(m, (-0.39, 0.0, -0.531), (0.505, 0.256, 0.343))
    return [m.build_object("shroom_ochre_bracket", **CAVE_AO)]


def build_shroom_shelf_fungus():
    """A damp stone tiered with pale shelf fungi, the lowest fans spreading onto the floor."""
    mats = env.mats_from_linear({
        "stone": ("Mat_DampStone", (0.22, 0.22, 0.2), 0.96), "cap": ("Mat_ShelfFungus", (0.55, 0.48, 0.36), 0.9),
        "under": ("Mat_ShelfGill", (0.42, 0.35, 0.26), 0.95),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7880)
    m.faceted_chunk((-0.06, 0.05, 0.17), (0.27, 0.11, 0.17), "stone", sides=6, bevel=0.35, jag=0.3, rot_z=0.05,
                    top_tilt=(0.1, 0.0), seed=7881)
    for k, (x, z, r) in enumerate(((-0.22, 0.28, 0.09), (-0.08, 0.31, 0.1), (0.07, 0.24, 0.085), (-0.15, 0.17, 0.11),
                                   (0.02, 0.13, 0.1), (0.15, 0.1, 0.08), (-0.28, 0.08, 0.08))):
        shelf(m, (x, -0.04, z), r, -math.pi / 2 + rng.uniform(-0.35, 0.35), "cap", "under", droop=0.15, thick=0.03)
    for k, x in enumerate((-0.3, 0.12)):
        shelf(m, (x, -0.07, 0.02), 0.07, -math.pi / 2 + rng.uniform(-0.5, 0.5), "cap", "under", droop=0.05, thick=0.025)
    fit_box(m, (-0.413, 0.0, -0.09), (0.226, 0.377, 0.241))
    return [m.build_object("shroom_shelf_fungus", **CAVE_AO)]


def build_tipped_pot():
    """A round-bellied cord-marked pot tipped on its side, mouth out, its sooted inside showing, a sherd beside it."""
    mats = env.mats_from_linear({
        "clay": ("Mat_Clay", (0.55, 0.3, 0.17), 0.9), "soot": ("Mat_ClaySoot", (0.14, 0.08, 0.05), 0.95),
    })
    m = env.EnvMesh(mats)
    rng = random.Random(7890)
    ax = Vector((0.0, -1.0, 0.0))
    ex, ez = Vector((1.0, 0.0, 0.0)), Vector((0.0, 0.0, 1.0))
    c0 = Vector((0.0, 0.0, 0.2))

    def ring(t, r, rot=0.0, jit=0.03):
        c = c0 + ax * t
        return [tuple(c + (ex * math.cos(rot + j * math.tau / 8) + ez * math.sin(rot + j * math.tau / 8)) * r *
                      (1 + rng.uniform(-jit, jit))) for j in range(8)]

    body = [ring(-0.17, 0.08), ring(-0.11, 0.165), ring(0.0, 0.198), ring(0.09, 0.18), ring(0.15, 0.13), ring(0.19, 0.15),
            ring(0.2, 0.162, 0.0, 0.0)]
    m.loft(body[:4], "clay", cap_bot=False, cap_top=False)
    m.loft(body[3:5], "soot", cap_bot=False, cap_top=False)
    m.loft(body[4:], "clay", cap_bot=False, cap_top=False)
    fan(m, body[0], tuple(c0 + ax * -0.2), "clay", flip=True)
    inner = [ring(0.19, 0.14, 0.0, 0.0), ring(0.1, 0.15, 0.0, 0.0)]
    m.loft([body[-1]] + inner, "soot", cap_bot=False, cap_top=False)
    fan(m, inner[-1], tuple(c0 + ax * -0.12), "soot")
    m.faceted_chunk((0.16, -0.17, 0.015), (0.05, 0.035, 0.015), "clay", top_mat="soot", sides=4, bevel=0.2, jag=0.3,
                    rot_z=0.7, seed=7891)
    fit_box(m, (-0.117, 0.026, -0.044), (0.278, 0.423, 0.375))
    return [m.build_object("tipped_pot", **DETAIL_AO)]


# ---------------------------------------------------------------------------------------------------------------
# Phase 7b: Shrine Cavern pieces. The shapes stay exactly those of tools/assets/overhaul/gen_hollow_jaw_shrine.py
# (hand-sized colliders, wall fitting and the mesh-built ledge collision depend on them). Each piece's meshes are
# joined per group, the rock facets' colours move into vertex colours over one rock material, and the V2 AO is baked.
# Kept apart: the OfferingFlint and Seal groups (taken and opened at runtime), the painted panel's face, whose
# "Pale strata" surface HollowJawDressing repaints, its "Panel foot" meshes, and the paint strokes it hides.
# ---------------------------------------------------------------------------------------------------------------

SHRINE_ROCKS = {"Ochre chalk", "Dark rust", "Grey fracture", "Red silt", "Soot", "Pale strata"}
SHRINE_GLOWS = {"Crushed ochre", "Iron oxide wash", "Chalk and ash", "Hot charcoal"}
SHRINE_AO_KEEP = 0.5
# shrine_wet_patch stays as shipped: it already draws two surfaces, and verify_shrine_encounter reads its water as
# surface 0 of its own mesh.
CAVE_DIRS["shrine"] = ["shrine_altar", "shrine_painted_panel", "shrine_return_gate", "shrine_splitstone_ledge",
                       "shrine_wall_strata"]
CAVE_SUBDIR.update({slug: "shrine" for slug in CAVE_DIRS["shrine"]})


def _shrine_forge():
    overhaul = str(HERE / "overhaul")
    if overhaul not in sys.path:
        sys.path.insert(0, overhaul)
    import gen_hollow_jaw_shrine as shrine  # noqa: E402  (bpy-only module; its main() is guarded)

    return shrine.ShrineStone()


def _base_linear(mat):
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    return tuple(bsdf.inputs["Base Color"].default_value)[:3]


def _join(objs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    obj.name = name
    obj.data.name = name
    return obj


def _resurface(obj, rock, keep=()):
    """Bake the V2 AO, then fold every rock facet's colour into its corners and point it at the one rock material.
    Materials named in `keep`, the paint and ember glows, the water and the silt keep their own surface."""
    mesh = obj.data
    # The shipped builder winds some faces inward (its materials are double-sided); face them out so the AO rays
    # leave the rock instead of firing into it.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    env.arch.bake_ao_on_mesh(mesh, max_ao_dist=1.2, ground_ao_height=0.4, ray_count=20, world_mat=obj.matrix_world)
    old = list(mesh.materials)
    col = mesh.color_attributes.get("Col")
    if col is not None:
        for d in col.data:  # keep half the darkening: the blocks interpenetrate
            r, g, b, a = d.color
            d.color = (1.0 - (1.0 - r) * SHRINE_AO_KEEP, 1.0 - (1.0 - g) * SHRINE_AO_KEEP, 1.0 - (1.0 - b) * SHRINE_AO_KEEP, a)
    order = []
    remap = {}
    slots = []
    for poly in mesh.polygons:
        mat = old[poly.material_index]
        if mat is not None and mat.name in SHRINE_ROCKS and mat.name not in keep:
            if col is not None:
                base = _base_linear(mat)
                for li in poly.loop_indices:
                    r, g, b, a = col.data[li].color
                    col.data[li].color = (r * base[0], g * base[1], b * base[2], a)
            mat = rock
        if mat.name not in remap:
            remap[mat.name] = len(order)
            order.append(mat)
        slots.append(remap[mat.name])
    # Clearing the slots resets every face to slot 0, so the faces are pointed at their slots afterwards.
    mesh.materials.clear()
    for mat in order:
        mesh.materials.append(mat)
    for poly, slot in zip(mesh.polygons, slots):
        poly.material_index = slot
    return obj


def shrine_piece(build, groups):
    """Run the shipped shrine builder `build`, then join its meshes into `groups`: a list of
    (output name, parent group name or None, test(obj) -> bool, kept rock materials). Returns the export roots."""
    env.arch.EMISSIVE_MAT_NAMES.update(SHRINE_GLOWS)
    forge = _shrine_forge()
    getattr(forge, build)()
    rock = env.make_mat("Mat_Shrine_Rock", (1.0, 1.0, 1.0), 0.96)
    rock.use_backface_culling = False
    # The shipped rock materials kept Blender's default specular, which gives the cave stone its damp sheen.
    bsdf = next(n for n in rock.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Specular IOR Level"].default_value = 0.5
    done = set()
    for name, parent, test, keep in groups:
        objs = [o for o in bpy.data.objects if o.type == "MESH" and o.name not in done
                and (o.parent.name if o.parent else None) == parent and test(o)]
        if not objs:
            continue
        done.add(_resurface(_join(objs, name), rock, keep).name)
    left = [o.name for o in bpy.data.objects if o.type == "MESH" and o.name not in done]
    assert not left, f"{build}: meshes not grouped: {left}"
    return [o for o in bpy.data.objects if o.parent is None]


def _paint(obj):
    return all(m is not None and m.name in SHRINE_GLOWS - {"Hot charcoal"} for m in obj.data.materials)


def _any(obj):
    return True


def build_shrine_altar():
    """The painted outcrop: fault blocks round a bedrock face painted with a mammoth hunt, and the offering
    pedestal; the OfferingFlint blades stay their own group."""
    return shrine_piece("altar", [
        ("Altar paint", None, _paint, ()),
        ("Painted outcrop", None, _any, ()),
        ("Offering blades", "OfferingFlint", _any, ()),
    ])


def build_shrine_return_gate():
    """The sealed return passage: jambs, lintel, cap, ochre markers with their coals, and the Seal group."""
    return shrine_piece("gate", [
        ("Return gate", None, _any, ()),
        ("Wedged seal", "Seal", _any, ()),
    ])


def build_shrine_splitstone_ledge():
    return shrine_piece("ledges", [("Splitstone ledge", None, _any, ())])


def build_shrine_wall_strata():
    return shrine_piece("strata", [("Strata courses", None, _any, ())])


def build_shrine_painted_panel():
    """The painted wall outcrop. HollowJawDressing keeps `panel_foot*`, repaints the `Pale strata` surface of
    `painted_panel_face*` and hides everything else, so the face, the feet and the paint stay three meshes."""
    return shrine_piece("panel", [
        ("Painted panel face", None, lambda o: o.name.startswith("Painted panel face"), ("Pale strata",)),
        ("Panel foot", None, lambda o: o.name.startswith("Panel foot"), ()),
        ("Panel paint", None, _paint, ()),
    ])



BUILDERS = {
    "flora_valley_oak": build_flora_valley_oak,
    "rock_peaks_frost_chert": build_rock_peaks_frost_chert,
    "landmark_ochre_wall": build_landmark_ochre_wall,
    # Phase 1
    "landmark_first_hearth_stones": build_landmark_first_hearth_stones,
    "landmark_amber_steps": build_landmark_amber_steps,
    "landmark_valley_crown_vista": build_landmark_valley_crown_vista,
    "landmark_sunfall_clearing": build_landmark_sunfall_clearing,
    "landmark_hearthspring": build_landmark_hearthspring,
    "landmark_fallow_rib_cage": build_landmark_fallow_rib_cage,
    "landmark_dawnroot": build_landmark_dawnroot,
    "landmark_deercall_falls": build_landmark_deercall_falls,
    "obsidian_cache": build_obsidian_cache,
    "antler_beacon": build_antler_beacon,
    "resource_heartwood": build_resource_heartwood,
    "resource_river_clay": build_resource_river_clay,
    # Phase 2
    "bone_shrine_cairn": build_bone_shrine_cairn,
    "bone_shrine_rib_arch": build_bone_shrine_rib_arch,
    "bone_shrine_skull_pole": build_bone_shrine_skull_pole,
    "ritual_site_hearth_monolith": build_ritual_site_hearth_monolith,
    "ritual_site_ring": build_ritual_site_ring,
    "ritual_site_timber_gate": build_ritual_site_timber_gate,
    # Phase 3
    "rock_badlands_broken_basalt": build_rock_badlands_broken_basalt,
    "rock_canyon_layered_ochre": build_rock_canyon_layered_ochre,
    "rock_forest_split_boulder": build_rock_forest_split_boulder,
    "rock_highlands_flint_scree": build_rock_highlands_flint_scree,
    "rock_outcrop_dense_forest": build_rock_outcrop_dense_forest,
    "rock_outcrop_temperate_valley": build_rock_outcrop_temperate_valley,
    "rock_shore_cobble_shelf": build_rock_shore_cobble_shelf,
    "moss_limestone": build_moss_limestone,
    "hollow_jaw_crag_crown": build_hollow_jaw_crag_crown,
    "hollow_jaw_crag_shoulder": build_hollow_jaw_crag_shoulder,
    "world_crossing_shingle_mat": build_world_crossing_shingle_mat,
    # Phase 4 (the oak above is refitted to its solid trunk)
    "flora_forest_canopy_giant": build_flora_forest_canopy_giant,
    "flora_valley_forked_alder": build_flora_valley_forked_alder,
    "windbent_pine": build_windbent_pine,
    "flora_forest_understory_yew": build_flora_forest_understory_yew,
    "flora_forest_hollow_log": build_flora_forest_hollow_log,
    **{slug: (lambda s=slug: build_windbent_pine(s)) for slug in SEASONAL_PINES},
    # Phase 5
    "flora_valley_flowering_tussock": build_flora_valley_flowering_tussock,
    "flora_valley_meadow_tuft": build_flora_valley_meadow_tuft,
    "flora_forest_fern_cluster": build_flora_forest_fern_cluster,
    "flora_shore_reed_fans": build_flora_shore_reed_fans,
    "flora_highlands_wind_turf": build_flora_highlands_wind_turf,
    "flora_peaks_alpine_cushion": build_flora_peaks_alpine_cushion,
    "flora_marsh_grass_hummocks": build_flora_marsh_grass_hummocks,
    "flora_marsh_root_knees": build_flora_marsh_root_knees,
    "riverbank_reeds": build_riverbank_reeds,
    "flora_valley_willow_sedge": build_flora_valley_willow_sedge,
    "rock_badlands_cooled_lava": build_rock_badlands_cooled_lava,
    "rock_canyon_sandstone_chips": build_rock_canyon_sandstone_chips,
    # Phase 6 (all but the base thicket live in environment/seasonal/)
    "berry_thicket": build_berry_thicket,
    **{slug: (lambda s=slug: build_berry_thicket(s)) for slug in BERRY_SEASONS if slug != "berry_thicket"},
    "ember_berries": build_ember_berries,
    "frostcap": build_frostcap,
    "fairy_ring": build_fairy_ring,
    "fly_agaric": build_fly_agaric,
    "landmark_flint_outcrop": build_landmark_flint_outcrop,
    "clay_pit": build_clay_pit,
    "ochre_seam": build_ochre_seam,
    "salt_pan": build_salt_pan,
    "blossom_thicket": build_blossom_thicket,
    "snow_drifts": build_snow_drifts,
    "leaf_drift_line": build_leaf_drift_line,
    # Phase 7a and 7b (assets/models/cave/<group>/, see CAVE_DIRS)
    **{slug: globals()["build_" + slug] for slugs in CAVE_DIRS.values() for slug in slugs},
}
# The seasonal pines live in environment/seasonal/.
SUBDIR = {slug: "seasonal" for slug in SEASONAL_PINES}
PHASE0 = ["flora_valley_oak", "rock_peaks_frost_chert", "landmark_ochre_wall"]
PHASE1 = list(BUILDERS)[3:15]
PHASE2 = list(BUILDERS)[15:21]
PHASE3 = list(BUILDERS)[21:32] + ["rock_peaks_frost_chert"]
PHASE4 = ["flora_valley_oak"] + list(BUILDERS)[32:44]
PHASE5 = list(BUILDERS)[44:56]
PHASE6 = list(BUILDERS)[56:74]
PHASE7 = list(CAVE_SUBDIR)
SUBDIR.update({slug: "seasonal" for slug in PHASE6 if slug != "berry_thicket"})


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    install = "--install" in args
    out = STAGING_DIR
    if "--out" in args:
        out = Path(args[args.index("--out") + 1])
    skip = args.index("--out") + 1 if "--out" in args else -1
    slugs = [a for i, a in enumerate(args) if not a.startswith("--") and i != skip]
    unknown = set(slugs) - set(BUILDERS)
    assert not unknown, f"Unknown environment slugs: {sorted(unknown)}"
    out_dir = INSTALL_DIR if install else out
    for slug in slugs or list(BUILDERS):
        env.reset_scene()
        objs = BUILDERS[slug]()
        if slug in CAVE_SUBDIR:
            path = (REPO_ROOT / "assets" / "models" / "cave" if install else out / "cave") / CAVE_SUBDIR[slug] / f"{slug}.glb"
        else:
            path = out_dir / SUBDIR.get(slug, "") / f"{slug}.glb"
        env.export_glb(objs, path)
        print(f"ENV V2 exported {slug} -> {path}")


if __name__ == "__main__":
    main()
