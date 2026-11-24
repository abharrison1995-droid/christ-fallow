"""Compose Wave 5 Tier 1 & Tier 2 Before-vs-After Comparison Gallery (6 sheets + offline HTML hub).

Usage:
  python tools/assets/overhaul/compose_w5_overhaul.py [--copy-sheets-dir <path>]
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

W3_A2_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave3-world-and-gb" / "a2" / "raw"
W4_A1_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "a1" / "raw"
W4_A2_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "a2" / "raw"
W4_O9_RAW = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "o9" / "raw"

W5_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave5-monumental-overhaul"
T1L_RAW = W5_ROOT / "t1_landmarks" / "raw"
T1W_RAW = W5_ROOT / "t1_world" / "raw"
T2_RAW = W5_ROOT / "t2_world" / "raw"


def _load(p: Path) -> Image.Image:
    return Image.open(p).convert("RGB")


def compose_tier1() -> None:
    f_lbl = u.load_font(12, bold=True)

    # Sheets 1 & 2: 8 Regional Signature Landmarks (Before W4 v1 vs After W5 + FPV + PSX)
    sig_groups = [
        ("w5_01_tier1_signature_landmarks_1_4.png",
         "Tier 1A: Regional Signature Landmarks 1-4 (Before vs After)",
         "Regions 1-4: Temperate Twin-Oak Ford, Forest Elder Megalith, Highland Sky-Spine Stones & Volcanic Caldera Ash-Vent.",
         [
             ("landmark_sig_twin_oak_ford", "1. Valley: Twin-Oak Ford (Walkable Split Colliders)"),
             ("landmark_sig_elder_megalith", "2. Forest: Elder Megalith & Hanging Roots"),
             ("landmark_sig_skyspine_stones", "3. Highlands: Sky-Spine Standing Crags"),
             ("landmark_sig_caldera_vent", "4. Volcanic: Caldera Ash-Vent Spire (+ VentLight)"),
         ]),
        ("w5_02_tier1_signature_landmarks_5_8.png",
         "Tier 1A: Regional Signature Landmarks 5-8 (Before vs After)",
         "Regions 5-8: Lakeshore Whalebone Jetty, Canyon Ochre Amphitheatre, Mountain Mammoth Rib-Pass & Marsh Tar-Pit Graveyard.",
         [
             ("landmark_sig_whalebone_jetty", "5. Lakeshore: Whalebone Breakwater Jetty"),
             ("landmark_sig_ochre_amphitheatre", "6. Canyonlands: Ochre Cliff Amphitheatre"),
             ("landmark_sig_mammoth_rib_pass", "7. Central Mountains: Mammoth Rib-Pass (Walkable Split Colliders)"),
             ("landmark_sig_tarpit_graveyard", "8. Marsh Basin: Tar-Pit Graveyard"),
         ]),
    ]
    for fname, title, sub, rows in sig_groups:
        w, h = 1600, 1080
        sheet, draw, y0 = u.make_sheet(w, h, "Wave 5 Monumental Overhaul / Batch A2 Tier 1", title, sub)
        rh = (h - y0 - 54 - 36) // 4
        for r, (base, rtitle) in enumerate(rows):
            by = y0 + r * (rh + 12)
            inner = u.draw_card(draw, (28, by, w - 28, by + rh), rtitle, accent=(r == 0))
            cw = (inner[2] - inner[0] - 30) // 4
            after = _load(T1L_RAW / f"{base}_w5_main.png")
            for c, (clbl, cimg, near) in enumerate([
                ("Before (Wave 4 v1)", _load(W4_A2_RAW / f"{base}_w4_main.png"), False),
                ("After (Wave 5 Multi-Rock + 1:1)", after, False),
                ("Low Eerie Approach", _load(T1L_RAW / f"{base}_w5_fpv.png"), False),
                ("After (PSX Ordered Dither)", u.apply_psx_filter(after, 3, 12), True),
            ]):
                cx = inner[0] + c * (cw + 10)
                draw.text((cx, inner[1]), clbl, fill=u.TEXT_ACCENT if c in (1, 3) else u.TEXT_MUTED, font=f_lbl)
                u.paste_fit(sheet, cimg, (cx, inner[1] + 18, cx + cw, inner[3]), nearest=near)
        u.draw_footer(draw, w, h, "Christ Fallow / Wave 5 Tier 1A / 8 Signature Landmarks in ga-wave5-monumental-overhaul/t1_landmarks/glbs/")
        u.save_sheet(sheet, W5_ROOT / fname)

    # Sheet 3: Antler Beacon, Obsidian Cache & 4 World Features (Before vs After + PSX)
    w, h = 1600, 1140
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 5 Monumental Overhaul / Tier 1 Anchors & A1 World Features",
        "Antler Beacon, Obsidian Cache, River Ford, Cliff Waterfall, Lava Caldera & Volcano (Before vs After)",
        "Interactive anchors & key world terrain features rebuilt with multi-rock dusk masonry, LOD_Far & light anchors.",
    )
    items = [
        ("Antler Beacon (1:1 Human)", W3_A2_RAW / "antler_beacon_w3.png", T1L_RAW / "antler_beacon_w5_main.png"),
        ("Obsidian Cache: Active -> Spent", W3_A2_RAW / "obsidian_cache_active.png", T1L_RAW / "obsidian_cache_w5_active.png"),
        ("Water Shallows & Cobble Ford", W4_A1_RAW / "water_shallows_ford_w4.png", T1W_RAW / "water_shallows_ford_w5.png"),
        ("Cliff Gorge Waterfall & Plunge", W4_A1_RAW / "water_waterfall_w4.png", T1W_RAW / "water_waterfall_w5.png"),
        ("Lava Pool, Basalt Rim & Crust", W4_A1_RAW / "lava_pool_crust_w4.png", T1W_RAW / "lava_pool_crust_w5.png"),
        ("Volcano Massif (Craggy Flanks)", W4_A1_RAW / "volcano_main.png", T1W_RAW / "volcano_w5_main.png"),
    ]
    cw = (w - 56 - 16) // 2
    ch = (h - y0 - 54 - 24) // 3
    for idx, (title, old_p, new_p) in enumerate(items):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title, accent=(idx in (0, 3)))
        tw = (inner[2] - inner[0] - 16) // 3
        new_img = _load(new_p)
        for tc, (tlbl, timg, near) in enumerate([
            ("Before (v1)", _load(old_p), False),
            ("After (W5)", new_img, False),
            ("After (PSX Check)" if idx != 1 else "W5 Spent Crater",
             _load(T1L_RAW / "obsidian_cache_w5_spent.png") if idx == 1 else u.apply_psx_filter(new_img, 3, 12), idx != 1),
        ]):
            tx = inner[0] + tc * (tw + 8)
            draw.text((tx, inner[1]), tlbl, fill=u.TEXT_ACCENT if tc >= 1 else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, timg, (tx, inner[1] + 18, tx + tw, inner[3]), nearest=near)
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 5 Tier 1B / Anchors & 4 World Feature GLBs")
    u.save_sheet(sheet, W5_ROOT / "w5_03_tier1_anchors_and_world_features.png")


def compose_tier2() -> None:
    f_lbl = u.load_font(12, bold=True)

    # Sheet 4: 8 Smaller Landmark Category Archetypes (Before W4 v1 vs After W5 + PSX)
    w, h = 1600, 1080
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 5 Monumental Overhaul / Tier 2 — Smaller Landmark Categories",
        "All 8 Named-Site Pool Archetypes (Before Wave 4 v1 vs After Wave 5 Multi-Rock + PSX)",
        "Reusable category monuments for the 40-50 post-G1 valley sites, upgraded with fractured boulders, skulls/ribs & LOD_Far.",
    )
    cats = [
        ("landmark_cat_megalith", "1. Megalith"),
        ("landmark_cat_giant_bones", "2. Giant Bones"),
        ("landmark_cat_hot_spring", "3. Hot Spring"),
        ("landmark_cat_petrified_tree", "4. Petrified Tree"),
        ("landmark_cat_waterfall_ledge", "5. Waterfall Ledge"),
        ("landmark_cat_tar_pit", "6. Tar Pit"),
        ("landmark_cat_ochre_cliff", "7. Ochre Cliff"),
        ("landmark_cat_vista_cairn", "8. Vista Cairn"),
    ]
    cw = (w - 56 - 16) // 2
    ch = (h - y0 - 54 - 36) // 4
    for idx, (base, title) in enumerate(cats):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title)
        tw = (inner[2] - inner[0] - 16) // 3
        new_img = _load(T2_RAW / f"{base}_w5_main.png")
        for tc, (tlbl, timg, near) in enumerate([
            ("Before (W4 v1)", _load(W4_A2_RAW / f"{base}_w4_main.png"), False),
            ("After (W5 + 1:1)", new_img, False),
            ("PSX Ordered Dither", u.apply_psx_filter(new_img, 3, 12), True),
        ]):
            tx = inner[0] + tc * (tw + 8)
            draw.text((tx, inner[1]), tlbl, fill=u.TEXT_ACCENT if tc >= 1 else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, timg, (tx, inner[1] + 18, tx + tw, inner[3]), nearest=near)
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 5 Tier 2 / 8 Category Archetype GLBs in t2_world/glbs/")
    u.save_sheet(sheet, W5_ROOT / "w5_04_tier2_landmark_categories.png")

    # Sheet 5: All 8 Regional Rock Outcrops (Before W2/W3 vs After W5 + PSX)
    w, h = 1600, 1080
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 5 Monumental Overhaul / Tier 2 — Regional Rock Outcrops",
        "All 8 Biome Rock Formations (Before Wave 2/3 Solo Crags vs After Wave 5 Multi-Rock Clusters)",
        "Harmonizes ambient valley & wilderness outcrops with the angular rock density of the Wave 4b Caves & Wave 4c Shrines.",
    )
    regs = [
        ("temperate_valley", "1. Temperate Valley"),
        ("dense_forest", "2. Dense Forest"),
        ("highland_ridges", "3. Highland Ridges"),
        ("volcanic_badlands", "4. Volcanic Badlands"),
        ("lakeshore", "5. Lakeshore"),
        ("canyonlands", "6. Deep Canyonlands"),
        ("central_mountains", "7. Central Mountains"),
        ("marsh_basin", "8. Marsh / Lake Basin"),
    ]
    for idx, (rid, title) in enumerate(regs):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title, accent=(idx == 0))
        tw = (inner[2] - inner[0] - 16) // 3
        new_img = _load(T2_RAW / f"new_rock_{rid}.png")
        for tc, (tlbl, timg, near) in enumerate([
            ("Before (W2/W3 Rock)", _load(T2_RAW / f"old_rock_{rid}.png"), False),
            ("After (W5 Multi-Rock)", new_img, False),
            ("PSX Ordered Dither", u.apply_psx_filter(new_img, 3, 12), True),
        ]):
            tx = inner[0] + tc * (tw + 8)
            draw.text((tx, inner[1]), tlbl, fill=u.TEXT_ACCENT if tc >= 1 else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, timg, (tx, inner[1] + 18, tx + tw, inner[3]), nearest=near)
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 5 Tier 2 / 8 Regional Rock Outcrop GLBs in t2_world/glbs/")
    u.save_sheet(sheet, W5_ROOT / "w5_05_tier2_regional_rock_outcrops.png")

    # Sheet 6: Dry-Stone Multi-Rock Plinths (Before vs After) + World Cohesion Panorama
    w, h = 1600, 1080
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 5 Monumental Overhaul / Tier 2 — Dry-Stone Plinths & World Cohesion",
        "Hillside Dry-Stone Retaining Plinths (Before W4 Solid vs After W5 Multi-Rock) + Unified World Lineup",
        "Bottom panorama proves 1:1 visual unity across Crag-Born, W4b Cave, W4c Shrine, W5 Megalith, W5 Caldera Vent & W5 Waterfall.",
    )
    plinths = [
        ("plinth_15_small", "Small 2.8m Plinth (Sleeping Hut @ 15-deg)"),
        ("plinth_25_tower", "Tower 3.4m Plinth (Watchtower @ 25-deg)"),
        ("plinth_15_wide", "Wide 5.2m Plinth (Barracks @ 15-deg)"),
        ("plinth_25_walkable", "Walkable Ring 4.8m Plinth (Pen @ 25-deg)"),
    ]
    ch_p = 245
    for idx, (pk, title) in enumerate(plinths):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch_p + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch_p), title)
        tw = (inner[2] - inner[0] - 16) // 3
        new_p = _load(T2_RAW / f"{pk}_w5.png")
        for tc, (tlbl, timg, near) in enumerate([
            ("Before (W4 Solid)", _load(W4_O9_RAW / f"{pk}.png"), False),
            ("After (Dry-Stone Skirt)", new_p, False),
            ("PSX Ordered Dither", u.apply_psx_filter(new_p, 3, 12), True),
        ]):
            tx = inner[0] + tc * (tw + 8)
            draw.text((tx, inner[1]), tlbl, fill=u.TEXT_ACCENT if tc >= 1 else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, timg, (tx, inner[1] + 18, tx + tw, inner[3]), nearest=near)

    by_pano = y0 + 2 * (ch_p + 12)
    inner_p = u.draw_card(draw, (28, by_pano, w - 28, h - 42), "Unified World Cohesion: Crag-Born | W4b Cave | W4c Shrine | W5 Megalith | W5 Caldera Vent | W5 Waterfall", accent=True)
    hw = (inner_p[2] - inner_p[0] - 16) // 2
    pimg = _load(T2_RAW / "w5_world_cohesion_panorama.png")
    draw.text((inner_p[0], inner_p[1]), "Clean 1:1 Panorama", fill=u.TEXT_MUTED, font=f_lbl)
    u.paste_fit(sheet, pimg, (inner_p[0], inner_p[1] + 18, inner_p[0] + hw, inner_p[3]))
    draw.text((inner_p[0] + hw + 16, inner_p[1]), "PSX Ordered Dither", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(pimg, 3, 12), (inner_p[0] + hw + 16, inner_p[1] + 18, inner_p[2], inner_p[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 5 Tier 2 / 5 Dry-Stone Plinth GLBs + World Cohesion Lineup")
    u.save_sheet(sheet, W5_ROOT / "w5_06_tier2_drystone_plinths_and_panorama.png")


def build_html() -> None:
    import build_gallery as bg

    pages = [
        {"slug": "index", "title": "Wave 5 — Tier 1 & 2 Monumental Eerie Overhaul",
         "subtitle": "35 upgraded GLBs matching Wave 4b Caves & Wave 4c Shrines: Before vs After comparison sheets.", "items": []},
        {"slug": "tier1-landmarks", "title": "Tier 1A — Signature Landmarks & Anchors",
         "subtitle": "All 8 Regional Signature Landmarks plus Antler Beacon and Obsidian Cache (Before vs After).",
         "items": [
             ("w5_sig_1_4", "Signature Landmarks 1-4 (Valley, Forest, Highlands, Volcanic)", "w5_01_tier1_signature_landmarks_1_4.png", "Before v1 vs After W5 Multi-Rock + Low Eerie Approach + PSX."),
             ("w5_sig_5_8", "Signature Landmarks 5-8 (Lakeshore, Canyon, Mountains, Marsh)", "w5_02_tier1_signature_landmarks_5_8.png", "Before v1 vs After W5 Multi-Rock + Low Eerie Approach + PSX."),
             ("w5_anchors", "Interactive Anchors & World Terrain Features", "w5_03_tier1_anchors_and_world_features.png", "Antler Beacon, Obsidian Cache (Active/Spent), Ford, Waterfall, Lava Caldera & Volcano."),
         ]},
        {"slug": "tier2-world", "title": "Tier 2 — Categories, Rock Outcrops & Dry-Stone Plinths",
         "subtitle": "8 Smaller Landmark Categories, 8 Regional Rock Outcrops, and 5 Multi-Rock Dry-Stone Foundation Plinths.",
         "items": [
             ("w5_cats", "8 Smaller Landmark Category Archetypes", "w5_04_tier2_landmark_categories.png", "Before v1 vs After W5 Multi-Rock across all 8 reusable named-site types."),
             ("w5_rocks", "8 Regional Rock Outcrops", "w5_05_tier2_regional_rock_outcrops.png", "Before W2/W3 solo crags vs After W5 multi-rock regional clusters."),
             ("w5_plinths", "Dry-Stone Plinths & Unified World Cohesion Panorama", "w5_06_tier2_drystone_plinths_and_panorama.png", "Hillside boulder-skirt plinths + Crag-Born/Cave/Shrine/Landmarks 1:1 world lineup."),
         ]},
    ]
    orig_root, orig_pages, orig_audio = bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS
    try:
        bg.ROOT = W5_ROOT
        bg.PAGES = pages
        bg.AUDIO_GROUPS = []
        bg.JS = bg.JS.replace("cf_ga_wave1_reviews_v1", "cf_ga_wave5_overhaul_v1").replace("ga-wave1-owner-review.json", "ga-wave5-overhaul-review.json").replace("GA Wave 1", "Wave 5 Monumental Overhaul")
        for p in pages:
            (W5_ROOT / f'{p["slug"]}.html').write_text(bg.render_page(p), encoding="utf-8")
    finally:
        bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS = orig_root, orig_pages, orig_audio


def copy_for_artifact(dest_dir: Path | None) -> None:
    if dest_dir is None:
        return
    dest_dir.mkdir(parents=True, exist_ok=True)
    for name in (
        "w5_01_tier1_signature_landmarks_1_4.png",
        "w5_02_tier1_signature_landmarks_5_8.png",
        "w5_03_tier1_anchors_and_world_features.png",
        "w5_04_tier2_landmark_categories.png",
        "w5_05_tier2_regional_rock_outcrops.png",
        "w5_06_tier2_drystone_plinths_and_panorama.png",
    ):
        shutil.copy2(W5_ROOT / name, dest_dir / name)
    print(f"Copied 6 Wave 5 Before-vs-After sheets to {dest_dir}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Compose Wave 5 Tier 1 & Tier 2 Before-vs-After gallery sheets.")
    parser.add_argument("--copy-sheets-dir", default=os.environ.get("OVERHAUL_ART_SHEETS_DIR"))
    args = parser.parse_args()
    compose_tier1()
    compose_tier2()
    build_html()
    copy_for_artifact(Path(args.copy_sheets_dir) if args.copy_sheets_dir else None)
    print(f"Wave 5 Monumental Overhaul gallery written to {W5_ROOT}")


if __name__ == "__main__":
    main()
