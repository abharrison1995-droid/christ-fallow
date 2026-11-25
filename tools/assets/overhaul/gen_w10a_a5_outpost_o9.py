"""Wave 10A — Final O0/O9-Aligned Outpost (outpost_stages.glb, Contract Rows 1 & 2).

Completes all 17 live & overhaul building families (16 from Waves 6–7B + A5 Outpost).
Exports captures/galleries/ga-wave10/glbs/outpost_stages.glb with:
  - Direct root children: Stage_Intact, Stage_Damaged, Stage_Critical, Stage_Rubble,
    Collider_1-convcolonly, Stock_Empty, Stock_Half, Stock_Full
  - Each standing Stage_*: Base_Stockade + 6 handcrafted Dress_<Lineage>_Kit children
    (shared Mat_Frame / Mat_Cover / Mat_Stone / FactionTrim, zero bad tint substrings)
  - FX_Smoke_1 on Stage_Damaged & Stage_Critical; FX_Ember_1 on Stage_Critical
  - Stock_Empty / Stock_Half / Stock_Full toggled cleanly at root for supply states

Renders 4 stages, 3 stock levels, and 6 lineage-dressed previews into raw/.

Run via Blender 4.5 LTS:
  blender -b --factory-startup --python tools/assets/overhaul/gen_w10a_a5_outpost_o9.py
"""

from __future__ import annotations

import json
import math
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

from generate_examples import box_part, export_gltf, join_and_rename, reset, stone, timber  # noqa: E402
from generate_village_building import make_flat_material  # noqa: E402
import blender_render_utils as bru  # noqa: E402
import gen_w6_o0_o9_dressing_and_plinths as w6_o9  # noqa: E402
import o9_lineage_kits as kits  # noqa: E402

OUT_DIR = bru.REPO_ROOT / "captures" / "galleries" / "ga-wave10"
GLB_DIR = OUT_DIR / "glbs"
RAW_DIR = OUT_DIR / "raw"

STAGES = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")


def _make_outpost_mats() -> dict:
    mats = reset()
    w6_o9._add_o9_contract_mats(mats)
    # Alias helper material keys safely onto the canonical O9 slots (zero tint substrings!)
    mats["oak"] = mats["Mat_Frame"]
    mats["bark"] = mats["Mat_Frame"]
    mats["char"] = mats["Mat_Stone"]
    mats["earth"] = mats["Mat_Stone"]
    mats["stone"] = mats["Mat_Stone"]
    mats["reed"] = mats["Mat_Cover"]
    mats["skin"] = mats["Mat_Cover"]
    mats["straw"] = mats["Mat_Cover"]
    mats["coal"] = mats["o9_flame"]
    return mats


def _build_base_stockade(stage_idx: int, mats: dict) -> list[bpy.types.Object]:
    """Base Alt A Timber Supply Stockade architecture (crates/sacks live in Stock_* root nodes)."""
    if stage_idx == 3:
        parts = []
        for i in range(6):
            a = i * 1.15
            r = 0.55 + (i % 3) * 0.45
            parts.append(stone((math.cos(a) * r, math.sin(a) * r, 0.08), (0.48, 0.40, 0.16 + (i % 2) * 0.10), mats["Mat_Stone"], a))
        parts.append(timber((-1.4, -0.3, 0.10), (1.1, 0.4, 0.14), 0.11, mats["Mat_Frame"], True))
        parts.append(box_part((0.1, 0.1, 0.08), (2.2, 1.8, 0.12), mats["Mat_Stone"], (0, 0, 0.12)))
        return parts

    parts = []
    # Stone/earth plinth + raised timber deck
    parts.append(box_part((0.0, 0.0, 0.09), (4.8, 4.2, 0.18), mats["Mat_Stone"]))
    parts.append(box_part((-0.38, 0.12, 0.23 if stage_idx < 2 else 0.19),
                          (2.8 if stage_idx < 2 else 2.5, 2.4 if stage_idx < 2 else 2.1, 0.12),
                          mats["Mat_Frame"], (0.04, -0.05, 0.02) if stage_idx == 2 else (0, 0, 0)))

    # 4 corner posts
    post_h = (2.22, 1.92, 1.05)[stage_idx]
    for sx in (-1.62, 0.88):
        for sy in (-0.98, 1.18):
            if stage_idx == 2 and sx > 0 and sy < 0:
                continue
            hc = post_h * (0.86 if (stage_idx == 1 and sx > 0) else 1.0)
            parts.append(timber((sx, sy, 0.14), (sx * 0.96, sy * 0.96, hc), 0.11, mats["Mat_Frame"], stage_idx > 0))

    if stage_idx < 2:
        tilt = (0.14, 0.0, 0.0) if stage_idx == 0 else (0.23, 0.11, 0.04)
        for rx in (-1.45, -0.38, 0.70):
            parts.append(timber((rx, -1.05, post_h - 0.14), (rx, 1.25, post_h + 0.16), 0.065, mats["Mat_Frame"]))
        parts.append(box_part((-0.38, 0.10, post_h + 0.08), (3.05, 2.65, 0.13), mats["Mat_Cover"], tilt))
        parts.append(box_part((-0.38, -1.16, post_h - 0.10), (2.85, 0.10, 0.22), mats["FactionTrim"], tilt))

    # Rear half-palisade stakes + horizontal rail
    stake_n = 6 - stage_idx * 2
    for i in range(stake_n):
        px = -1.95 + i * 0.62
        sh = 1.48 - (i % 2) * 0.16 - stage_idx * 0.28
        parts.append(timber((px, 1.62, 0.05), (px + 0.04 * stage_idx, 1.58, max(0.35, sh)), 0.095, mats["Mat_Frame"], True))
    if stage_idx < 2:
        parts.append(timber((-2.02, 1.52, 0.95), (1.28, 1.52, 0.95), 0.055, mats["Mat_Frame"]))

    # Corner stone brazier & tall standard mast
    parts.append(stone((1.58, -0.82, 0.24), (0.94, 0.90, 0.48), mats["Mat_Stone"]))
    if stage_idx < 2:
        parts.append(stone((1.58, -0.82, 0.52), (0.44, 0.42, 0.30), mats["o9_flame"]))
    pole_h = (3.30, 2.70, 1.38)[stage_idx]
    parts.append(timber((1.54, 0.82, 0.10), (1.54 + 0.08 * stage_idx, 0.82, pole_h), 0.085, mats["Mat_Frame"], stage_idx > 0))
    if stage_idx < 2:
        parts.append(timber((1.54, 0.82, pole_h - 0.14), (1.54, 0.08, pole_h - 0.14), 0.045, mats["Mat_Cover"]))
        parts.append(box_part((1.54, 0.40, pole_h - 0.46), (0.10, 0.78, 0.58), mats["FactionTrim"]))
    return parts


def _build_stock_node(level: str, mats: dict) -> bpy.types.Object:
    """Build Stock_Empty, Stock_Half, or Stock_Full at root origin on top of deck (z ~ 0.30)."""
    parts = []
    # Empty pallet frame on deck
    parts.append(box_part((-0.55, 0.05, 0.30), (1.55, 1.35, 0.05), mats["Mat_Frame"]))
    if level == "Stock_Empty":
        for sx in (-1.20, 0.10):
            parts.append(timber((sx, -0.52, 0.28), (sx, -0.52, 0.62), 0.045, mats["Mat_Frame"]))
    else:
        crates = [(-1.05, -0.38, 0.32, 0.92, 0.06), (-0.42, -0.44, 0.32, 0.86, -0.18)]
        if level == "Stock_Full":
            crates.extend([(-0.96, 0.38, 0.32, 0.90, 0.28), (-0.72, -0.40, 0.70, 0.76, 0.12)])
        for cx, cy, cz, sc, rot in crates:
            parts.append(box_part((cx, cy, cz + 0.18 * sc), (0.50 * sc, 0.44 * sc, 0.36 * sc), mats["Mat_Frame"], (0, 0, rot)))
            parts.append(box_part((cx, cy, cz + 0.38 * sc), (0.54 * sc, 0.48 * sc, 0.06 * sc), mats["Mat_Cover"], (0, 0, rot)))
        # Stacked timber logs + grain sacks
        for k in range(2 if level == "Stock_Half" else 4):
            parts.append(timber((-0.10, 0.18 + k * 0.15, 0.36 + (k // 2) * 0.13),
                                (0.68, 0.18 + k * 0.15, 0.36 + (k // 2) * 0.13), 0.075, mats["Mat_Frame"]))
        parts.append(stone((0.30, -0.32, 0.46), (0.52, 0.40, 0.34), mats["Mat_Cover"], 0.2))
        if level == "Stock_Full":
            parts.append(stone((0.55, -0.05, 0.44), (0.46, 0.36, 0.30), mats["Mat_Cover"], -0.35))
            parts.append(stone((-0.15, -0.10, 0.44), (0.42, 0.38, 0.28), mats["Mat_Stone"], 0.4))
    return join_and_rename(parts, level)


def _export_outpost() -> Path:
    mats = _make_outpost_mats()
    mn = Vector((-2.35, -2.05, 0.0))
    mx = Vector((2.35, 2.05, 2.40))

    for st_idx, st_name in enumerate(STAGES):
        st_empty = w6_o9._make_empty(st_name, (0.0, 0.0, 0.0))
        base_parts = _build_base_stockade(st_idx, mats)
        base_name = "Base_Rubble" if st_idx == 3 else "Base_Stockade"
        base_obj = join_and_rename(base_parts, base_name)
        mw = base_obj.matrix_world.copy()
        base_obj.parent = st_empty
        bpy.context.view_layer.update()
        base_obj.matrix_world = mw

        if st_idx < 3:
            for lin_snake, lin_pascal in w6_o9.LINEAGE_MAP:
                dparts = kits.build_handcrafted_dressing(lin_snake, mn, mx, mats, shape="standard")
                d_obj = join_and_rename(dparts, f"Dress_{lin_pascal}_Kit")
                dmw = d_obj.matrix_world.copy()
                d_obj.parent = st_empty
                bpy.context.view_layer.update()
                d_obj.matrix_world = dmw
            if st_idx in (1, 2):
                w6_o9._make_empty("FX_Smoke_1", (0.0, 0.0, 1.55), parent=st_empty)
            if st_idx == 2:
                w6_o9._make_empty("FX_Ember_1", (0.40, -0.30, 0.95), parent=st_empty)

    for stk in ("Stock_Empty", "Stock_Half", "Stock_Full"):
        _build_stock_node(stk, mats)

    col = box_part((0.0, 0.0, 1.15), (4.8, 4.2, 2.3), mats["Mat_Stone"])
    col.name = "Collider_1-convcolonly"

    out_glb = GLB_DIR / "outpost_stages.glb"
    export_gltf(out_glb, animated=False, lights=False)
    return out_glb


def _set_vis_tree(obj: bpy.types.Object, visible: bool) -> None:
    obj.hide_render = not visible
    obj.hide_viewport = not visible
    for c in obj.children:
        _set_vis_tree(c, visible)


def _render_previews(glb_path: Path) -> None:
    def setup_scene():
        bpy.ops.wm.read_factory_settings(use_empty=True)
        bru.setup_render(width=440, height=320, samples=12)
        bru.add_gallery_lights_and_ground(ground_size=36.0)
        cam = bru.ensure_camera()
        bpy.ops.import_scene.gltf(filepath=str(glb_path))
        bru.import_glb_group("assets/models/characters/lineages/crag_born/crag_born_broad.glb", "Ref_Human", location=(2.9, -1.6, 0.0))
        return cam

    # 1. Four stages (with CragBorn dressing + Stock_Half on standing stages)
    for st_name in STAGES:
        cam = setup_scene()
        for o in bpy.data.objects:
            if o.name in STAGES:
                _set_vis_tree(o, o.name == st_name)
                if o.name == st_name:
                    for ch in o.children:
                        if ch.name.startswith("Dress_") and not ch.name.startswith("Dress_CragBorn_"):
                            _set_vis_tree(ch, False)
            elif o.name in ("Stock_Empty", "Stock_Half", "Stock_Full"):
                _set_vis_tree(o, (o.name == "Stock_Half") and (st_name != "Stage_Rubble"))
            elif "-convcol" in o.name.lower():
                _set_vis_tree(o, False)
        bru.render_to_file(cam, (5.8, -6.6, 4.1), (0.0, 0.0, 1.05), RAW_DIR / f"w10a_{st_name.lower()}.png", lens=36.0)

    # 2. Three Stock states on Stage_Intact
    for stk in ("Stock_Empty", "Stock_Half", "Stock_Full"):
        cam = setup_scene()
        for o in bpy.data.objects:
            if o.name in STAGES:
                _set_vis_tree(o, o.name == "Stage_Intact")
                if o.name == "Stage_Intact":
                    for ch in o.children:
                        if ch.name.startswith("Dress_") and not ch.name.startswith("Dress_CragBorn_"):
                            _set_vis_tree(ch, False)
            elif o.name in ("Stock_Empty", "Stock_Half", "Stock_Full"):
                _set_vis_tree(o, o.name == stk)
            elif "-convcol" in o.name.lower():
                _set_vis_tree(o, False)
        bru.render_to_file(cam, (4.8, -5.8, 3.6), (-0.2, 0.0, 0.9), RAW_DIR / f"w10a_{stk.lower()}.png", lens=38.0)

    # 3. Six Lineage Kits on Stage_Intact + Stock_Full
    for lin_snake, lin_pascal in w6_o9.LINEAGE_MAP:
        cam = setup_scene()
        for o in bpy.data.objects:
            if o.name in STAGES:
                _set_vis_tree(o, o.name == "Stage_Intact")
                if o.name == "Stage_Intact":
                    for ch in o.children:
                        if ch.name.startswith("Dress_") and not ch.name.startswith(f"Dress_{lin_pascal}_"):
                            _set_vis_tree(ch, False)
            elif o.name in ("Stock_Empty", "Stock_Half", "Stock_Full"):
                _set_vis_tree(o, o.name == "Stock_Full")
            elif "-convcol" in o.name.lower():
                _set_vis_tree(o, False)
        bru.render_to_file(cam, (5.8, -6.6, 4.1), (0.0, 0.0, 1.05), RAW_DIR / f"w10a_lin_{lin_snake}.png", lens=36.0)


def main() -> int:
    GLB_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    glb_path = _export_outpost()
    _render_previews(glb_path)
    (OUT_DIR / "w10a_outpost_manifest.json").write_text(
        json.dumps({"glb": glb_path.name, "bytes": glb_path.stat().st_size}, indent=2),
        encoding="utf-8",
    )
    print(f"WAVE 10A OK: {glb_path.name} ({glb_path.stat().st_size} B) + 13 previews")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
