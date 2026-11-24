"""Compose Wave 4c Eerie Multi-Rock Shrines Revision Gallery (3 sheets + offline HTML hub).

Usage:
  python tools/assets/overhaul/compose_w4c_shrines.py [--copy-sheets-dir <path>]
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

W2_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave2-blockout" / "vs" / "a2" / "raw"
W3_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave3-world-and-gb" / "a2" / "raw"
W4C_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4c-shrines-rev"

BEFORE_AFTER = [
    ("bone_shrine_cairn_w4c", "1. Bone Shrine: Great Ossuary Cairn", W2_RAW / "bone_shrine_cairn_armed.png"),
    ("bone_shrine_rib_arch_w4c", "2. Bone Shrine: Mammoth Rib Sanctum", W3_RAW / "bone_shrine_rib_arch_w3_armed.png"),
    ("bone_shrine_skull_pole_w4c", "3. Bone Shrine: Pale Skull-Spire", W3_RAW / "bone_shrine_skull_pole_w3_armed.png"),
    ("ritual_site_ring_w4c", "4. Pagan Site: Elder Standing-Stone Ring", W2_RAW / "ritual_site_ring_armed.png"),
    ("ritual_site_hearth_monolith_w4c", "5. Pagan Site: Hearth-Altar Crag", W3_RAW / "ritual_site_hearth_monolith_w3_armed.png"),
    ("ritual_site_timber_gate_w4c", "6. Pagan Site: Painted Ritual Gate", W3_RAW / "ritual_site_timber_gate_w3_armed.png"),
]


def _load(p: Path) -> Image.Image:
    return Image.open(p).convert("RGB")


def compose_sheets() -> None:
    raw = W4C_ROOT / "raw"
    f_lbl = u.load_font(12, bold=True)

    # Sheet 1: Before vs After (2x3) + 1:1 Scale Lineup with Wave 4b Bone Cave
    w, h = 1600, 1140
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4c Revision / Batch A2 — Eerie Multi-Rock Shrines",
        "Before (Wave 2/3 v1) vs After (Wave 4c: Multi-Rock Dusk Style Matching Wave 4b Caves)",
        "Expanded to ~4.4-6.4m multi-rock monuments with stacked skulls/ribs, blood-ochre runes, warm ShrineLight & 1:1 Cave comparison.",
    )
    cw = (w - 56 - 2 * 14) // 3
    ch = 240
    for idx, (skey, title, before_p) in enumerate(BEFORE_AFTER):
        r, c = divmod(idx, 3)
        bx = 28 + c * (cw + 14)
        by = y0 + r * (ch + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title, accent=(idx in (0, 3)))
        hw = (inner[2] - inner[0] - 10) // 2
        draw.text((inner[0], inner[1]), "Before (v1)", fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(before_p), (inner[0], inner[1] + 18, inner[0] + hw, inner[3]))
        draw.text((inner[0] + hw + 10, inner[1]), "After (Wave 4c Eerie)", fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"{skey}_armed.png"), (inner[0] + hw + 10, inner[1] + 18, inner[2], inner[3]))

    by_bot = y0 + 2 * (ch + 12)
    inner_l = u.draw_card(draw, (28, by_bot, w - 28, h - 42), "1:1 Scale Lineup: Crag-Born (1.85m) | All 6 Revised Shrines | Wave 4b Temperate Bone Cave", accent=True)
    hw = (inner_l[2] - inner_l[0] - 16) // 2
    limg = _load(raw / "shrines_v2_scale_lineup.png")
    draw.text((inner_l[0], inner_l[1]), "Clean 1:1 Scale Lineup", fill=u.TEXT_MUTED, font=f_lbl)
    u.paste_fit(sheet, limg, (inner_l[0], inner_l[1] + 18, inner_l[0] + hw, inner_l[3]))
    draw.text((inner_l[0] + hw + 16, inner_l[1]), "PSX Ordered Dither", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(limg, 3, 12), (inner_l[0] + hw + 16, inner_l[1] + 18, inner_l[2], inner_l[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4c Shrines / 6 staged GLBs in ga-wave4c-shrines-rev/glbs/")
    u.save_sheet(sheet, W4C_ROOT / "w4c_shrines_01_before_after_and_scale.png")

    # Sheets 2 & 3: Three Bone Shrines & Three Pagan Ritual Sites (Armed / Approach / Dormant / Spent / PSX)
    groups = [
        ("w4c_shrines_02_bone_shrines_states.png",
         "Wave 4c Revision / Batch A2 — Bone Shrines (1-3)",
         "Three Bone Shrine Variants Across Armed, Eerie Approach, Dormant & Spent States",
         BEFORE_AFTER[:3]),
        ("w4c_shrines_03_pagan_sites_states.png",
         "Wave 4c Revision / Batch A2 — Pagan Ritual Sites (1-3)",
         "Three Pagan Ritual Site Variants Across Armed, Eerie Approach, Dormant & Spent States",
         BEFORE_AFTER[3:]),
    ]
    for fname, kicker, heading, items in groups:
        w, h = 1600, 980
        sheet, draw, y0 = u.make_sheet(
            w, h, kicker, heading,
            "Each GLB exports Stage_Armed (+ ShrineLight), Stage_Dormant, Stage_Spent, LOD_Far & Collider-convcolonly.",
        )
        rh = (h - y0 - 54 - 24) // 3
        for r, (skey, title, _) in enumerate(items):
            by = y0 + r * (rh + 12)
            inner = u.draw_card(draw, (28, by, w - 28, by + rh), title, accent=(r == 0))
            cw = (inner[2] - inner[0] - 40) // 5
            armed = _load(raw / f"{skey}_armed.png")
            for c, (clbl, cimg, near) in enumerate([
                ("Stage_Armed + 1:1 Human", armed, False),
                ("Low Eerie Approach", _load(raw / f"{skey}_fpv.png"), False),
                ("Stage_Dormant", _load(raw / f"{skey}_dormant.png"), False),
                ("Stage_Spent", _load(raw / f"{skey}_spent.png"), False),
                ("Armed (PSX Dither)", u.apply_psx_filter(armed, 3, 12), True),
            ]):
                cx = inner[0] + c * (cw + 10)
                draw.text((cx, inner[1]), clbl, fill=u.TEXT_ACCENT if c in (1, 4) else u.TEXT_MUTED, font=f_lbl)
                u.paste_fit(sheet, cimg, (cx, inner[1] + 18, cx + cw, inner[3]), nearest=near)
        u.draw_footer(draw, w, h, "Christ Fallow / Wave 4c Shrines / Multi-rock dusk aesthetic matched to Wave 4b Caves")
        u.save_sheet(sheet, W4C_ROOT / fname)


def build_html() -> None:
    import build_gallery as bg

    pages = [
        {"slug": "index", "title": "Wave 4c — Eerie Multi-Rock Shrines",
         "subtitle": "All 6 Shrines (3 Bone Shrines + 3 Pagan Ritual Sites) redone in the Wave 4b monumental multi-rock eerie style.",
         "items": [
             ("w4c_ba", "Before vs After & 1:1 Scale Lineup vs Wave 4b Cave", "w4c_shrines_01_before_after_and_scale.png",
              "Direct before/after comparison plus full scale context against Crag-Born & Wave 4b Temperate Bone Cave."),
             ("w4c_bone", "Bone Shrines 1-3: Armed / Approach / Dormant / Spent", "w4c_shrines_02_bone_shrines_states.png",
              "Great Ossuary Cairn, Mammoth Rib Sanctum, and Pale Skull-Spire Monolith."),
             ("w4c_pagan", "Pagan Ritual Sites 1-3: Armed / Approach / Dormant / Spent", "w4c_shrines_03_pagan_sites_states.png",
              "Elder Standing-Stone Ring, Hearth-Altar Crag Monolith, and Painted Ritual Trilithon Gate."),
         ]},
    ]
    orig_root, orig_pages, orig_audio = bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS
    try:
        bg.ROOT = W4C_ROOT
        bg.PAGES = pages
        bg.AUDIO_GROUPS = []
        bg.JS = bg.JS.replace("cf_ga_wave1_reviews_v1", "cf_ga_wave4c_shrines_v1").replace("ga-wave1-owner-review.json", "ga-wave4c-shrines-review.json").replace("GA Wave 1", "Wave 4c Eerie Shrines")
        (W4C_ROOT / "index.html").write_text(bg.render_page(pages[0]), encoding="utf-8")
    finally:
        bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS = orig_root, orig_pages, orig_audio


def copy_for_artifact(dest_dir: Path | None) -> None:
    if dest_dir is None:
        return
    dest_dir.mkdir(parents=True, exist_ok=True)
    for name in (
        "w4c_shrines_01_before_after_and_scale.png",
        "w4c_shrines_02_bone_shrines_states.png",
        "w4c_shrines_03_pagan_sites_states.png",
    ):
        shutil.copy2(W4C_ROOT / name, dest_dir / name)
    print(f"Copied 3 Wave 4c shrine sheets to {dest_dir}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Compose Wave 4c eerie multi-rock shrine review sheets.")
    parser.add_argument("--copy-sheets-dir", default=os.environ.get("OVERHAUL_ART_SHEETS_DIR"))
    args = parser.parse_args()
    compose_sheets()
    build_html()
    copy_for_artifact(Path(args.copy_sheets_dir) if args.copy_sheets_dir else None)
    print(f"Wave 4c Shrines gallery written to {W4C_ROOT}")


if __name__ == "__main__":
    main()
