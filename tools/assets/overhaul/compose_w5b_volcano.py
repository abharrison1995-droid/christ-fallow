"""Compose Wave 5b Textured Volcano Massif Comparison Gallery (3-stage evolution + texture/distance proof).

Usage:
  python tools/assets/overhaul/compose_w5b_volcano.py [--copy-sheets-dir <path>]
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

W4_A1_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "a1" / "raw"
W5_A1_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave5-monumental-overhaul" / "t1_world" / "raw"
W5B_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave5b-volcano-rev"


def _load(p: Path) -> Image.Image:
    return Image.open(p).convert("RGB")


def compose_sheet() -> None:
    raw = W5B_ROOT / "raw"
    f_lbl = u.load_font(12, bold=True)

    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 5b Revision / Batch A1 — Volcano Massif Texture Upgrade",
        "Three-Stage Evolution: Smooth Cone (W4) -> Boulder Cone (W5) -> Sculpted & PSX-Textured Massif (W5b)",
        "Embedded 128x128 nearest-filtered volcanic strata/scoria texture, displaced gully massif, parasitic cinder vent, LOD_Far & 1.5km skyline check.",
    )

    # Row 1: 3-Stage Evolution + PSX Check
    r1h = (h - y0 - 54 - 16) // 2
    inner1 = u.draw_card(draw, (28, y0, w - 28, y0 + r1h), "Evolution: Wave 4 v1 -> Wave 5 v2 -> Wave 5b Textured & Eroded Massif", accent=True)
    cw = (inner1[2] - inner1[0] - 36) // 4
    after = _load(raw / "volcano_w5b_front34.png")
    for c, (clbl, cimg, near) in enumerate([
        ("1. Wave 4 v1 (Smooth Cone)", _load(W4_A1_RAW / "volcano_main.png"), False),
        ("2. Wave 5 v2 (Smooth Flanks + Boulders)", _load(W5_A1_RAW / "volcano_w5_main.png"), False),
        ("3. Wave 5b (Sculpted + PSX Strata Texture)", after, False),
        ("4. Wave 5b (PSX Ordered Dither)", u.apply_psx_filter(after, 3, 12), True),
    ]):
        cx = inner1[0] + c * (cw + 12)
        draw.text((cx, inner1[1]), clbl, fill=u.TEXT_ACCENT if c >= 2 else u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, cimg, (cx, inner1[1] + 18, cx + cw, inner1[3]), nearest=near)

    # Row 2: Texture Close-Up, Parasitic Vent Flank, LOD_Far & 1.5km PSX Skyline
    by2 = y0 + r1h + 16
    inner2 = u.draw_card(draw, (28, by2, w - 28, h - 42), "Surface Texture Close-Up, Parasitic Vent Flank, LOD_Far & 1.5 km Horizon Check")
    far_img = _load(raw / "volcano_w5b_1500m.png")
    for c, (clbl, cimg, near) in enumerate([
        ("Close-Up: PSX Strata & Caldera Teeth", _load(raw / "volcano_w5b_closeup.png"), False),
        ("Alternate Flank & Parasitic Cinder Vent", _load(raw / "volcano_w5b_rear34.png"), False),
        ("LOD_Far Textured Silhouette", _load(raw / "volcano_w5b_lod.png"), False),
        ("1.5 km Skyline Readability (PSX)", u.apply_psx_filter(far_img, 3, 12), True),
    ]):
        cx = inner2[0] + c * (cw + 12)
        draw.text((cx, inner2[1]), clbl, fill=u.TEXT_ACCENT if c in (0, 3) else u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, cimg, (cx, inner2[1] + 18, cx + cw, inner2[3]), nearest=near)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 5b Volcano / volcano_landmark_w5b.glb staged in ga-wave5b-volcano-rev/glbs/")
    u.save_sheet(sheet, W5B_ROOT / "w5b_volcano_01_textured_massif_comparison.png")


def build_html() -> None:
    import build_gallery as bg

    page = {
        "slug": "index",
        "title": "Wave 5b — Textured Volcano Massif",
        "subtitle": "volcano_landmark_w5b.glb with embedded PSX volcanic strata texture, displaced gully massif & parasitic vent.",
        "items": [
            ("w5b_volcano", "Three-Stage Volcano Massif Evolution & Texture Proof", "w5b_volcano_01_textured_massif_comparison.png",
             "Wave 4 v1 -> Wave 5 v2 -> Wave 5b textured & sculpted massif + close-up, parasitic vent, LOD_Far & 1.5km PSX check."),
        ],
    }
    orig_root, orig_pages, orig_audio = bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS
    try:
        bg.ROOT = W5B_ROOT
        bg.PAGES = [page]
        bg.AUDIO_GROUPS = []
        bg.JS = bg.JS.replace("cf_ga_wave1_reviews_v1", "cf_ga_wave5b_volcano_v1").replace("ga-wave1-owner-review.json", "ga-wave5b-volcano-review.json").replace("GA Wave 1", "Wave 5b Volcano")
        (W5B_ROOT / "index.html").write_text(bg.render_page(page), encoding="utf-8")
    finally:
        bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS = orig_root, orig_pages, orig_audio


def copy_for_artifact(dest_dir: Path | None) -> None:
    if dest_dir is None:
        return
    dest_dir.mkdir(parents=True, exist_ok=True)
    shutil.copy2(W5B_ROOT / "w5b_volcano_01_textured_massif_comparison.png", dest_dir / "w5b_volcano_01_textured_massif_comparison.png")
    print(f"Copied Wave 5b sheet to {dest_dir}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Compose Wave 5b Volcano comparison sheet.")
    parser.add_argument("--copy-sheets-dir", default=os.environ.get("OVERHAUL_ART_SHEETS_DIR"))
    args = parser.parse_args()
    compose_sheet()
    build_html()
    copy_for_artifact(Path(args.copy_sheets_dir) if args.copy_sheets_dir else None)
    print(f"Wave 5b Volcano gallery written to {W5B_ROOT}")


if __name__ == "__main__":
    main()
