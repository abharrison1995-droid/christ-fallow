"""Wave 7C Phase O0 Contract Alignment — 5 Compact Harvestable Resource Nodes (<= 250 tris each):
  - berry_thicket.glb    (<= 240 tris vs 2,056 live)
  - windbent_pine.glb    (<= 240 tris vs 816 live)
  - moss_limestone.glb   (220 tris monumental style vs 420 live)
  - riverbank_reeds.glb  (<= 220 tris vs 384 live)
  - flint_outcrop.glb    (new ~200 tris fractured chalk-and-flint shard cluster)

Exports staged in captures/galleries/ga-wave6-o0-contracts/glbs/ (0 B added to assets/).
Renders side-by-side Old vs New 1:1 Crag-Born previews into raw/.

Run via Blender 4.5 LTS:
  powershell -ExecutionPolicy Bypass -File .\\tools\\assets\\run_blender.ps1 -ScriptPath .\\tools\\assets\\overhaul\\gen_w7c_o0_harvestables.py
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

import bpy
from mathutils import Vector

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
ASSETS_TOOLS = HERE.parent
sys.path.insert(0, str(ASSETS_TOOLS))
sys.path.insert(0, str(ASSETS_TOOLS / "examples"))
sys.path.insert(0, str(HERE))

from generate_examples import box_part, export_gltf, join_and_rename, reset
from generate_village_building import make_flat_material
import blender_render_utils as bru

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"


def _ico(pos, dims, mat, rot=(0.0, 0.0, 0.0)):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1.0, location=pos)
    obj = bpy.context.active_object
    obj.scale = (dims[0] * 0.5, dims[1] * 0.5, dims[2] * 0.5)
    obj.rotation_euler = rot
    obj.data.materials.append(mat)
    return obj


def _cone(pos, r1: float, r2: float, depth: float, verts: int, mat, rot=(0.0, 0.0, 0.0), scale=(1.0, 1.0, 1.0)):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=depth, location=pos)
    obj = bpy.context.active_object
    obj.rotation_euler = rot
    obj.scale = scale
    obj.data.materials.append(mat)
    return obj


def _add_mats(mats: dict) -> None:
    specs = {
        "Bark": (0.20, 0.14, 0.09, 1.0),
        "Wood": (0.31, 0.21, 0.13, 1.0),
        "Leaf": (0.14, 0.30, 0.12, 1.0),
        "Leaf_Lit": (0.22, 0.42, 0.15, 1.0),
        "Berry": (0.68, 0.10, 0.16, 1.0),
        "Berry_Lit": (0.88, 0.18, 0.24, 1.0),
        "Pine": (0.11, 0.24, 0.13, 1.0),
        "Pine_Tip": (0.19, 0.36, 0.17, 1.0),
        "Slate": (0.32, 0.34, 0.37, 1.0),
        "Chalk": (0.64, 0.62, 0.56, 1.0),
        "Moss": (0.16, 0.32, 0.13, 1.0),
        "Reed": (0.36, 0.44, 0.20, 1.0),
        "Straw": (0.62, 0.54, 0.30, 1.0),
        "Cattail": (0.22, 0.12, 0.07, 1.0),
        "Flint": (0.07, 0.08, 0.11, 1.0),
        "Flint_Edge": (0.20, 0.25, 0.32, 1.0),
    }
    for k, rgba in specs.items():
        m = make_flat_material(f"Mat_{k}", rgba)
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        if k in ("Flint", "Flint_Edge"):
            bsdf.inputs["Roughness"].default_value = 0.22
        mats[k] = m


def _build_berry_thicket(mats: dict) -> list[bpy.types.Object]:
    """~2.1m wide x 1.3m tall lush thorny thicket in 228 tris (vs 2,056 live)."""
    parts = [
        # 4 gnarled woody branch struts (4 * 12 = 48 tris)
        box_part((-0.28, 0.08, 0.34), (0.14, 0.14, 0.72), mats["Bark"], (0.28, -0.36, 0.2)),
        box_part((0.30, -0.10, 0.36), (0.14, 0.14, 0.76), mats["Wood"], (-0.25, 0.38, -0.3)),
        box_part((0.02, 0.26, 0.32), (0.12, 0.12, 0.68), mats["Bark"], (-0.42, 0.08, 0.5)),
        box_part((-0.05, -0.24, 0.30), (0.12, 0.12, 0.64), mats["Wood"], (0.38, -0.10, -0.4)),
        # 5 interlocking faceted foliage clumps (5 * 20 = 100 tris)
        _ico((0.0, 0.0, 0.72), (1.42, 1.35, 1.05), mats["Leaf"], (0.1, 0.2, 0.4)),
        _ico((-0.58, -0.22, 0.50), (0.98, 0.92, 0.76), mats["Leaf_Lit"], (-0.2, 0.1, 1.1)),
        _ico((0.56, 0.24, 0.54), (1.02, 0.95, 0.80), mats["Leaf"], (0.2, -0.1, -0.8)),
        _ico((0.44, -0.46, 0.44), (0.86, 0.84, 0.68), mats["Leaf_Lit"], (0.1, 0.3, 0.7)),
        _ico((-0.38, 0.48, 0.46), (0.90, 0.88, 0.70), mats["Leaf"], (-0.1, -0.2, 1.6)),
    ]
    # 7 bright readable berry cluster cubes (7 * 12 = 84 tris; total = 232 tris <= 240)
    berry_pts = [
        (-0.56, -0.58, 0.64), (0.58, -0.52, 0.68), (0.04, -0.66, 0.50),
        (-0.78, 0.14, 0.54), (0.76, 0.18, 0.62), (0.18, 0.58, 0.66), (-0.12, 0.02, 1.16),
    ]
    for i, bpt in enumerate(berry_pts):
        m = mats["Berry_Lit"] if i % 2 == 0 else mats["Berry"]
        parts.append(box_part(bpt, (0.22, 0.22, 0.22), m, (0.3 * i, 0.4 * i, 0.5 * i)))
    return parts


def _build_windbent_pine(mats: dict) -> list[bpy.types.Object]:
    """~3.2m crown x 5.8m tall wind-swept alpine pine in ~200 tris (vs 816 live)."""
    parts = [
        # 3 buttress roots (3 * 12 = 36 tris)
        box_part((-0.42, -0.20, 0.16), (0.85, 0.26, 0.32), mats["Bark"], (0.0, 0.25, 0.35)),
        box_part((0.36, -0.28, 0.15), (0.78, 0.24, 0.30), mats["Wood"], (0.0, -0.22, -0.55)),
        box_part((0.05, 0.44, 0.15), (0.72, 0.24, 0.28), mats["Bark"], (0.22, 0.0, 1.45)),
        # 3-segment curved windbent hexagonal trunk (3 * 16 = 48 tris)
        _cone((-0.12, 0.0, 0.95), 0.34, 0.25, 1.95, 5, mats["Bark"], (0.04, -0.14, 0.2)),
        _cone((-0.34, 0.06, 2.55), 0.25, 0.17, 1.85, 5, mats["Wood"], (0.06, -0.20, 0.4)),
        _cone((-0.58, 0.10, 4.05), 0.17, 0.06, 1.65, 5, mats["Bark"], (0.08, -0.22, 0.1)),
        # 6 wind-swept tiered angular bough cones (~6 * 18 = 108 tris; total = 192 tris <= 240)
        _cone((-0.32, 0.04, 2.25), 1.55, 0.22, 1.25, 6, mats["Pine"], (0.06, -0.16, 0.2), (1.12, 0.95, 1.0)),
        _cone((-0.55, 0.12, 2.85), 1.32, 0.20, 1.15, 6, mats["Pine_Tip"], (0.08, -0.20, 0.7), (1.15, 0.92, 1.0)),
        _cone((-0.44, -0.10, 3.45), 1.16, 0.18, 1.15, 6, mats["Pine"], (0.05, -0.18, 1.2), (1.10, 0.94, 1.0)),
        _cone((-0.68, 0.14, 4.05), 0.98, 0.14, 1.08, 6, mats["Pine_Tip"], (0.08, -0.22, 0.4)),
        _cone((-0.62, 0.08, 4.68), 0.76, 0.10, 1.00, 6, mats["Pine"], (0.10, -0.24, 0.9)),
        _cone((-0.78, 0.10, 5.28), 0.50, 0.02, 0.98, 6, mats["Pine_Tip"], (0.12, -0.25, 0.1)),
    ]
    return parts


def _build_moss_limestone(mats: dict) -> list[bpy.types.Object]:
    """2.8m x 1.6m monumental multi-rock limestone cluster (11 * 20 = 220 tris vs 420 live)."""
    rng = random.Random(731)
    parts = []
    # 7 scree base boulders
    for i in range(7):
        a = i * math.tau / 7.0 + rng.uniform(-0.14, 0.14)
        parts.append(_ico(
            (math.cos(a) * rng.uniform(0.75, 1.08), math.sin(a) * rng.uniform(0.62, 0.88), rng.uniform(0.24, 0.42)),
            (rng.uniform(0.85, 1.22), rng.uniform(0.75, 1.05), rng.uniform(0.55, 0.85)),
            mats["Chalk"] if i % 2 else mats["Slate"],
            (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), a),
        ))
    # 3 stacked quarry ribs
    for j in range(3):
        a = j * math.tau / 3.0 + 0.4
        parts.append(_ico(
            (math.cos(a) * 0.44, math.sin(a) * 0.36, 0.78 + j * 0.14),
            (1.15, 0.98, 1.18 + j * 0.16),
            mats["Slate"] if j % 2 else mats["Chalk"],
            (0.14, -0.15, a),
        ))
    # 1 moss-capped hero stone
    parts.append(_ico((0.0, 0.0, 1.18), (1.35, 1.12, 0.98), mats["Moss"], (0.10, 0.12, 0.5)))
    return parts


def _build_riverbank_reeds(mats: dict) -> list[bpy.types.Object]:
    """~1.6m wide x 1.55m tall dense reed bed + cattails in ~196 tris (vs 384 live)."""
    rng = random.Random(732)
    parts = [
        _ico((0.0, 0.0, 0.08), (1.35, 1.15, 0.26), mats["Bark"], (0.0, 0.0, 0.3)),  # 20 tris
    ]
    # 12 fanning tapered 4-sided reed stalks + 6 blocky cattail heads + 3 flat blades
    for i in range(12):
        a = i * math.tau / 12.0 + rng.uniform(-0.18, 0.18)
        rad = rng.uniform(0.18, 0.56)
        h = rng.uniform(1.05, 1.48)
        m = mats["Reed"] if i % 3 == 0 else (mats["Leaf"] if i % 3 == 1 else mats["Straw"])
        tilt_x = math.sin(a) * 0.16
        tilt_y = -math.cos(a) * 0.16
        px, py = math.cos(a) * rad, math.sin(a) * rad
        parts.append(_cone((px, py, h * 0.5), 0.045, 0.012, h, 4, m, (tilt_x, tilt_y, a)))  # ~12 tris
        if i % 2 == 0:
            tx = px - tilt_y * (h * 0.38)
            ty = py + tilt_x * (h * 0.38)
            parts.append(box_part((tx, ty, h * 0.88), (0.075, 0.075, 0.26), mats["Cattail"], (tilt_x, tilt_y, a)))  # 12 tris
    return parts  # 20 + 12*10 + 6*12 = ~212 tris


def _build_flint_outcrop(mats: dict) -> list[bpy.types.Object]:
    """2.4m wide x 1.45m tall chalk scree fractured by jagged dark obsidian-flint shards (220 tris)."""
    rng = random.Random(733)
    parts = []
    # 6 chalk & slate host boulders (6 * 20 = 120 tris)
    for i in range(6):
        a = i * math.tau / 6.0 + 0.2
        parts.append(_ico(
            (math.cos(a) * rng.uniform(0.55, 0.85), math.sin(a) * rng.uniform(0.48, 0.78), 0.32),
            (0.95, 0.86, 0.64),
            mats["Chalk"] if i % 2 == 0 else mats["Slate"],
            (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), a),
        ))
    # 6 sharp conchoidal dark flint veins & fractured spires (6 * ~12-16 = ~84 tris)
    shard_specs = [
        ((0.0, 0.0, 0.78), 0.42, 0.04, 1.32, mats["Flint"], (0.08, -0.14, 0.2), (1.3, 0.58, 1.0)),
        ((-0.44, -0.12, 0.62), 0.32, 0.03, 1.02, mats["Flint_Edge"], (0.18, 0.28, 0.8), (1.2, 0.55, 1.0)),
        ((0.46, 0.14, 0.64), 0.34, 0.03, 1.06, mats["Flint"], (-0.20, -0.32, 1.4), (1.25, 0.52, 1.0)),
        ((0.12, -0.44, 0.54), 0.28, 0.03, 0.88, mats["Flint_Edge"], (0.34, -0.12, 0.5), (1.2, 0.55, 1.0)),
        ((-0.24, 0.42, 0.58), 0.28, 0.03, 0.92, mats["Flint"], (-0.32, 0.16, 2.1), (1.2, 0.52, 1.0)),
        ((0.05, 0.12, 0.98), 0.22, 0.02, 0.82, mats["Flint_Edge"], (-0.12, 0.22, 0.9), (1.4, 0.46, 1.0)),
    ]
    for pos, r1, r2, h, m, rot, sc in shard_specs:
        parts.append(_cone(pos, r1, r2, h, 4, m, rot, sc))
    return parts


def main() -> None:
    raw, glbs = OUT_DIR / "raw", OUT_DIR / "glbs"
    raw.mkdir(parents=True, exist_ok=True)
    glbs.mkdir(parents=True, exist_ok=True)

    specs = [
        ("berry_thicket", _build_berry_thicket, "assets/models/environment/berry_thicket.glb", (3.8, -4.6, 2.2), (0.0, 0.0, 0.65), (-1.4, -1.0, 0.0)),
        ("windbent_pine", _build_windbent_pine, "assets/models/environment/windbent_pine.glb", (6.8, -8.2, 3.6), (-0.2, 0.0, 2.5), (-2.2, -1.6, 0.0)),
        ("moss_limestone", _build_moss_limestone, "assets/models/environment/moss_limestone.glb", (4.2, -5.0, 2.5), (0.0, 0.0, 0.8), (-1.6, -1.2, 0.0)),
        ("riverbank_reeds", _build_riverbank_reeds, "assets/models/environment/riverbank_reeds.glb", (3.2, -3.8, 1.9), (0.0, 0.0, 0.72), (-1.2, -0.9, 0.0)),
        ("flint_outcrop", _build_flint_outcrop, None, (3.8, -4.4, 2.3), (0.0, 0.0, 0.72), (-1.45, -1.05, 0.0)),
    ]

    for stem, fn, old_rel, cloc, ctgt, hloc in specs:
        # 1. Export compact O0 GLB (<= 250 tris)
        mats = reset()
        _add_mats(mats)
        obj = join_and_rename(fn(mats), stem)
        export_gltf(glbs / f"{stem}.glb", animated=False)

        # 2. Render New w/ 1:1 Crag-Born
        mats = reset()
        _add_mats(mats)
        bru.setup_render(width=440, height=320, samples=12)
        bru.add_gallery_lights_and_ground(ground_size=42.0)
        cam = bru.ensure_camera()
        join_and_rename(fn(mats), f"Prev_{stem}")
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=hloc)
        bru.render_to_file(cam, cloc, ctgt, raw / f"w7c_{stem}_new.png", lens=34.0)

        # 3. Render Old live GLB (or closeup for flint_outcrop)
        reset()
        bru.setup_render(width=440, height=320, samples=12)
        bru.add_gallery_lights_and_ground(ground_size=42.0)
        cam = bru.ensure_camera()
        if old_rel:
            bru.import_glb_group(old_rel, f"Old_{stem}", location=(0.0, 0.0, 0.0))
            bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=hloc)
            bru.render_to_file(cam, cloc, ctgt, raw / f"w7c_{stem}_old.png", lens=34.0)
        else:
            mats_c = {}
            _add_mats(mats_c)
            join_and_rename(fn(mats_c), "Flint_Close")
            bru.render_to_file(cam, (-2.6, -2.8, 1.85), (0.0, 0.0, 0.68), raw / f"w7c_{stem}_closeup.png", lens=40.0)

    print(f"Wave 7C (5 compact O0 harvestables <= 250 tris) written to {glbs}")


if __name__ == "__main__":
    main()
