"""Compose Wave 4b Monumental Eerie Bone Caves Revision Gallery (2 sheets + offline HTML hub).

Usage:
  python tools/assets/overhaul/compose_w4b_caves.py [--copy-sheets-dir <path>]
"""

from __future__ import annotations

import argparse
import os
import shutil
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import psx_art_utils as u

W4_A2_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "a2" / "raw"
W4B_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4-caves-rev"

CAVES = [
    ("bone_cave_temperate", "1. Temperate / Forest Moss Cavern"),
    ("bone_cave_highland", "2. Highland / Mountain Slate Cavern"),
    ("bone_cave_volcanic", "3. Volcanic Badlands Lava-Maw"),
    ("bone_cave_canyon_marsh", "4. Canyonlands / Marsh Mire Cavern"),
]


def _load(p: Path) -> Image.Image:
    return Image.open(p).convert("RGB")


def compose_sheets() -> None:
    raw = W4B_ROOT / "raw"
    f_lbl = u.load_font(12, bold=True)

    # Sheet 1: Before vs After + Panoramic 1:1 Scale Lineup
    w, h = 1600, 1080
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4b Revision / Batch A2 — Monumental Multi-Rock Bone Caves",
        "Before (Wave 4 v1) vs After (Wave 4b v2: ~12m Wide, 35+ Layered Rocks, Enterable Throat)",
        "Expanded from 4.6m boulders to ~12m x 9.5m x 7m multi-rock cliff formations with 1:1 Crag-Born, Cave Bear & Mammoth scale lineup.",
    )
    cw = (w - 56 - 16) // 2
    ch = 265
    for idx, (base, title) in enumerate(CAVES):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title, accent=(idx == 0))
        hw = (inner[2] - inner[0] - 12) // 2
        draw.text((inner[0], inner[1]), "Before (W4 v1: 4.6m / 3 Rocks)", fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(W4_A2_RAW / f"{base}_w4_main.png"), (inner[0], inner[1] + 18, inner[0] + hw, inner[3]))
        draw.text((inner[0] + hw + 12, inner[1]), "After (W4b v2: ~12m / 35+ Rocks)", fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"{base}_w4b_front34.png"), (inner[0] + hw + 12, inner[1] + 18, inner[2], inner[3]))

    by_bot = y0 + 2 * (ch + 12)
    inner_l = u.draw_card(draw, (28, by_bot, w - 28, h - 42), "1:1 Scale Lineup: Crag-Born (1.85m) | Cave Bear | Woolly Mammoth | All 4 Revised Bone Caves", accent=True)
    hw = (inner_l[2] - inner_l[0] - 16) // 2
    limg = _load(raw / "caves_v2_scale_lineup.png")
    draw.text((inner_l[0], inner_l[1]), "Clean 1:1 Scale Lineup", fill=u.TEXT_MUTED, font=f_lbl)
    u.paste_fit(sheet, limg, (inner_l[0], inner_l[1] + 18, inner_l[0] + hw, inner_l[3]))
    draw.text((inner_l[0] + hw + 16, inner_l[1]), "PSX Ordered Dither", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(limg, 3, 12), (inner_l[0] + hw + 16, inner_l[1] + 18, inner_l[2], inner_l[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4b Caves / 4 revised GLBs in ga-wave4-caves-rev/glbs/")
    u.save_sheet(sheet, W4B_ROOT / "w4b_caves_01_before_after_and_scale.png")

    # Sheet 2: Eerie First-Person Entry, Side Cliff Depth, LOD_Far & Enterable Contract
    w, h = 1600, 1140
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4b Revision / Batch A2 — Eerie Entry & Enterable-Ready Contract",
        "All Four Cave Variants: Exterior 3/4, Eerie Approach, Cliff Depth, LOD_Far & PSX Check",
        "Walkable 3.4m x 3.4m x 4.5m open vestibule | Split Collider_{Left,Right,Roof,Back}-convcolonly | CavePortalAnchor + removable InnerVoidOccluder.",
    )
    rh = (h - y0 - 54 - 36) // 4
    for r, (base, title) in enumerate(CAVES):
        by = y0 + r * (rh + 12)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), title, accent=(r == 0))
        cw = (inner[2] - inner[0] - 40) // 5
        fpv = _load(raw / f"{base}_w4b_fpv_entry.png")
        cols = [
            ("Exterior 3/4 (1:1 Human)", _load(raw / f"{base}_w4b_front34.png"), False),
            ("Eerie Entry Approach", fpv, False),
            ("Side Cliff Depth", _load(raw / f"{base}_w4b_side.png"), False),
            ("LOD_Far Silhouette", _load(raw / f"{base}_w4b_lod.png"), False),
            ("Entry (PSX Dither Check)", u.apply_psx_filter(fpv, 3, 12), True),
        ]
        for c, (clbl, cimg, near) in enumerate(cols):
            cx = inner[0] + c * (cw + 10)
            draw.text((cx, inner[1]), clbl, fill=u.TEXT_ACCENT if c in (1, 4) else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, cimg, (cx, inner[1] + 18, cx + cw, inner[3]), nearest=near)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4b Caves / Ready for interior attachment in later cave-creation phase")
    u.save_sheet(sheet, W4B_ROOT / "w4b_caves_02_four_variants_eerie_entry.png")


def build_html() -> None:
    import build_gallery as bg

    pages = [
        {"slug": "index", "title": "Wave 4b — Eerie Bone Caves Revision",
         "subtitle": "Revised 4 regional Bone Caves (~12m multi-rock cliff formations, eerie stalactites/bones, walkable 3.4m enterable throat).",
         "items": [
             ("w4b_cmp", "Before vs After & 1:1 Scale Lineup (Crag-Born, Cave Bear & Mammoth)", "w4b_caves_01_before_after_and_scale.png",
              "Direct comparison vs Wave 4 v1 plus full 1:1 lineup showing ~12m scale and layered multi-rock silhouettes."),
             ("w4b_entry", "Eerie Approach, Cliff Depth, LOD_Far & Enterable-Ready Contract", "w4b_caves_02_four_variants_eerie_entry.png",
              "Walkable 3.4m x 3.4m x 4.5m open throat with split Collider_{Left,Right,Roof,Back}-convcolonly, CavePortalAnchor, and removable InnerVoidOccluder."),
         ]},
    ]
    orig_root, orig_pages, orig_audio = bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS
    try:
        bg.ROOT = W4B_ROOT
        bg.PAGES = pages
        bg.AUDIO_GROUPS = []
        bg.JS = bg.JS.replace("cf_ga_wave1_reviews_v1", "cf_ga_wave4b_caves_v1").replace("ga-wave1-owner-review.json", "ga-wave4b-caves-review.json").replace("GA Wave 1", "Wave 4b Eerie Caves")
        (W4B_ROOT / "index.html").write_text(bg.render_page(pages[0]), encoding="utf-8")
    finally:
        bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS = orig_root, orig_pages, orig_audio


def copy_for_artifact(dest_dir: Path | None) -> None:
    if dest_dir is None:
        return
    dest_dir.mkdir(parents=True, exist_ok=True)
    for name in ("w4b_caves_01_before_after_and_scale.png", "w4b_caves_02_four_variants_eerie_entry.png"):
        shutil.copy2(W4B_ROOT / name, dest_dir / name)
    print(f"Copied 2 Wave 4b cave sheets to {dest_dir}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Compose Wave 4b eerie bone caves review sheets.")
    parser.add_argument("--copy-sheets-dir", default=os.environ.get("OVERHAUL_ART_SHEETS_DIR"))
    args = parser.parse_args()
    compose_sheets()
    build_html()
    copy_for_artifact(Path(args.copy_sheets_dir) if args.copy_sheets_dir else None)
    print(f"Wave 4b Caves gallery written to {W4B_ROOT}")


if __name__ == "__main__":
    main()
