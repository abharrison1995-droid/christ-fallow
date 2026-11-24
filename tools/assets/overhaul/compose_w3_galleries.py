"""Compose Wave 3 Gallery Sheets (A1, A2, A3, O9), build offline HTML hub, and copy PNGs for review artifact."""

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

W3_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave3-world-and-gb"


def _load(p: Path) -> Image.Image:
    return Image.open(p).convert("RGB")


def compose_a1() -> None:
    raw = W3_ROOT / "a1" / "raw"
    f_lbl = u.load_font(12, bold=True)

    groups = [
        ("w3_a1_01_highland_volcanic_lake.png",
         "Regions 3-5: Highland Ridges, Volcanic Badlands & Lakeshore",
         "12 staged GLBs (4 per region) shown 1:1 against Crag-Born + regional cluster vignettes (Clean & PSX).",
         [
             ("highland_ridges", "3. Highland Ridges (Heather Pine, Rowan, Furze, Slate Tor)"),
             ("volcanic_badlands", "4. Volcanic Badlands (Ash Snag, Scoria Bush, Basalt Spire, Lava Crust)"),
             ("lakeshore", "5. Lakeshore (Cypress, Tall Reeds, Driftwood, Cobble Shelf)"),
         ]),
        ("w3_a1_02_canyon_mountain_marsh.png",
         "Regions 6-8: Deep Canyonlands, Central Mountains & Marsh Basin",
         "12 staged GLBs (4 per region) shown 1:1 against Crag-Born + regional cluster vignettes (Clean & PSX).",
         [
             ("canyonlands", "6. Deep Canyonlands (Juniper, Agave, Mesa Spire, Red Sandstone)"),
             ("central_mountains", "7. Central Mountains (Alpine Fir, Krummholz, Lichen Mound, Granite Crag)"),
             ("marsh_basin", "8. Marsh / Lake Basin (Bog Cypress, Moss Deadwood, Cattails, Peat Rock)"),
         ]),
    ]

    for fname, title, sub, rows in groups:
        w, h = 1600, 1020
        sheet, draw, y0 = u.make_sheet(w, h, "Wave 3 Blockout / Batch A1 — Remaining 6 Regions", title, sub)
        rh = (h - y0 - 54 - 24) // 3
        for r, (rkey, rtitle) in enumerate(rows):
            by = y0 + r * (rh + 12)
            inner = u.draw_card(draw, (28, by, w - 28, by + rh), rtitle, accent=(r == 0))
            cw = (inner[2] - inner[0] - 24) // 3
            lineup = _load(raw / f"{rkey}_lineup.png")
            vig = _load(raw / f"{rkey}_vignette.png")
            for c, (lbl, img, near) in enumerate([
                ("1:1 Scale vs Crag-Born", lineup, False),
                ("Region Cluster Vignette", vig, False),
                ("PSX Ordered Dither Check", u.apply_psx_filter(vig, 3, 12), True),
            ]):
                cx = inner[0] + c * (cw + 12)
                draw.text((cx, inner[1]), lbl, fill=u.TEXT_ACCENT if near else u.TEXT_MUTED, font=f_lbl)
                u.paste_fit(sheet, img, (cx, inner[1] + 20, cx + cw, inner[3]), nearest=near)
        u.draw_footer(draw, w, h, "Christ Fallow / Wave 3 A1 / 24 staged GLBs in ga-wave3-world-and-gb/a1/glbs/")
        u.save_sheet(sheet, W3_ROOT / "a1" / fname)


def compose_a2() -> None:
    raw = W3_ROOT / "a2" / "raw"
    f_lbl = u.load_font(12, bold=True)
    w, h = 1600, 1060
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 3 Blockout / Batch A2 — Shrines & Relocated Anchors",
        "Remaining 4 Shrine Variants (3 States) + Updated Antler Beacon & Obsidian Cache",
        "Bone Shrines 2-3 & Pagan Ritual Sites 2-3 (Armed / Dormant / Spent) + Antler Beacon & Active/Spent Obsidian Cache.",
    )
    rh = (h - y0 - 54 - 40) // 5
    shrines = [
        ("bone_shrine_rib_arch_w3", "Bone Shrine 2: Mammoth Rib Arch (bone_shrine_rib_arch_w3_stages.glb)"),
        ("bone_shrine_skull_pole_w3", "Bone Shrine 3: Skull & Antler Pole (bone_shrine_skull_pole_w3_stages.glb)"),
        ("ritual_site_hearth_monolith_w3", "Pagan Site 2: Hearth-Altar Monolith (ritual_site_hearth_monolith_w3_stages.glb)"),
        ("ritual_site_timber_gate_w3", "Pagan Site 3: Painted Timber Gate (ritual_site_timber_gate_w3_stages.glb)"),
    ]
    for r, (skey, stitle) in enumerate(shrines):
        by = y0 + r * (rh + 10)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), stitle)
        cw = (inner[2] - inner[0] - 36) // 4
        armed = _load(raw / f"{skey}_armed.png")
        for c, (lbl, img, near) in enumerate([
            ("Stage_Armed + 1:1 Tribesman", armed, False),
            ("Stage_Dormant", _load(raw / f"{skey}_dormant.png"), False),
            ("Stage_Spent", _load(raw / f"{skey}_spent.png"), False),
            ("Armed (PSX Check)", u.apply_psx_filter(armed, 3, 12), True),
        ]):
            cx = inner[0] + c * (cw + 12)
            draw.text((cx, inner[1]), lbl, fill=u.TEXT_ACCENT if near else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, img, (cx, inner[1] + 18, cx + cw, inner[3]), nearest=near)

    # Row 5: Antler Beacon + Obsidian Cache (Active / Spent + PSX)
    by = y0 + 4 * (rh + 10)
    inner = u.draw_card(draw, (28, by, w - 28, h - 42), "Relocated Anchors: Antler Beacon (antler_beacon_w3.glb) & Obsidian Cache (obsidian_cache_w3_stages.glb)", accent=True)
    cw = (inner[2] - inner[0] - 36) // 4
    cache_act = _load(raw / "obsidian_cache_active.png")
    for c, (lbl, img, near) in enumerate([
        ("Antler Beacon + 1:1 Tribesman", _load(raw / "antler_beacon_w3.png"), False),
        ("Obsidian Cache: Stage_Active", cache_act, False),
        ("Obsidian Cache: Stage_Spent", _load(raw / "obsidian_cache_spent.png"), False),
        ("Obsidian Cache (PSX Check)", u.apply_psx_filter(cache_act, 3, 12), True),
    ]):
        cx = inner[0] + c * (cw + 12)
        draw.text((cx, inner[1]), lbl, fill=u.TEXT_ACCENT if near else u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, img, (cx, inner[1] + 18, cx + cw, inner[3]), nearest=near)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 3 A2 / 6 staged GLBs in ga-wave3-world-and-gb/a2/glbs/")
    u.save_sheet(sheet, W3_ROOT / "a2" / "w3_a2_01_shrines_and_anchors.png")


def compose_a3() -> None:
    raw = W3_ROOT / "a3" / "raw"
    f_lbl = u.load_font(12, bold=True)

    # Sheet 1: 5 Apex Creatures (Front 3/4, Side, Attack, Hit Zones)
    w, h = 1600, 1080
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 3 Blockout / Batch A3 — Five Remaining Apex Creatures",
        "Skinned Regional Apex Rigs, Signature Attack Poses & Hit-Zone Overlays",
        "Completes all 7 new regional apex proposals (Embercrest stays Volcanic Apex; Sandjaw stays Arena-only). Y=Head G=Body R=Legs.",
    )
    rh = (h - y0 - 54 - 40) // 5
    specs = [
        ("apex_iron_aurochs_w3", "Highlands: Iron-Horn Aurochs (TrampleCharge)", "TrampleCharge"),
        ("apex_mire_leviathan_w3", "Lakeshore: Mire-Fang Leviathan (TailSlam)", "TailSlam"),
        ("apex_ochre_terrorbird_w3", "Canyonlands: Ochre Terror-Bird (BeakCleave)", "BeakCleave"),
        ("apex_frost_megacerops_w3", "Mountains: Frost-Mane Megacerops (HornToss)", "HornToss"),
        ("apex_bog_snapper_w3", "Marsh Basin: Bog-Hide Snapper Rex (CrushClamp)", "CrushClamp"),
    ]
    for r, (ckey, ctitle, atk) in enumerate(specs):
        by = y0 + r * (rh + 10)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), ctitle)
        cw = (inner[2] - inner[0] - 36) // 4
        for c, (vk, vl) in enumerate([("front34", "Front 3/4"), ("side", "Side Profile"), ("attack", f"{atk} Pose"), ("hitzones", "Hit Zones (H/B/L)")]):
            cx = inner[0] + c * (cw + 12)
            draw.text((cx, inner[1]), vl, fill=u.TEXT_ACCENT if c >= 2 else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, _load(raw / f"{ckey}_{vk}.png"), (cx, inner[1] + 18, cx + cw, inner[3]))
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 3 A3 / 5 skinned GLBs in ga-wave3-world-and-gb/a3/glbs/")
    u.save_sheet(sheet, W3_ROOT / "a3" / "w3_a3_01_five_apex_rigs.png")

    # Sheet 2: All-Apex 1:1 Scale Lineup
    w, h = 1600, 760
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 3 Blockout / Batch A3 — Scale Comparison",
        "1:1 Scale Lineup: Crag-Born | Woolly Mammoth | All Five New Apex Creatures",
        "Left to right: Crag-Born Broad, Mammoth, Iron-Horn Aurochs, Mire-Fang Leviathan, Ochre Terror-Bird, Frost Megacerops, Bog Snapper.",
    )
    lineup = _load(raw / "a3_all_apex_lineup.png")
    c_top = u.draw_card(draw, (28, y0, w - 28, y0 + 290), "Clean 1:1 Scale Lineup")
    u.paste_fit(sheet, lineup, c_top)
    c_bot = u.draw_card(draw, (28, y0 + 306, w - 28, h - 42), "PSX Ordered Dither Lineup Preview", accent=True)
    u.paste_fit(sheet, u.apply_psx_filter(lineup, 3, 12), c_bot, nearest=True)
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 3 A3 / All rigs face Godot -Z with Idle, Walk, Run & Signature Attack clips")
    u.save_sheet(sheet, W3_ROOT / "a3" / "w3_a3_02_all_apex_scale_lineup.png")


def compose_o9() -> None:
    raw = W3_ROOT / "o9" / "raw"
    f_lbl = u.load_font(12, bold=True)

    # Sheet 1: 6 Playable Lineage Dressing Kits
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 3 Phase O9 (Gallery GB Pilot) — Lineage Dressing Kits",
        "Six Playable Lineage Dressing Kits on Outpost Stockade (Identical Footprint & Collider)",
        "All dressing geometry sits inside Stage_Intact while preserving the 4.8x4.2m navigation footprint & Collider-convcolonly.",
    )
    kits = [
        ("goliath", "Goliath Kit", "Heavy fur drape + mammoth tusks"),
        ("swift_kin", "Swift-Kin Kit", "Feathered wind-totems + lashed poles"),
        ("stalker", "Stalker Kit", "Leafy canopy boughs + hunter pole"),
        ("crag_born", "Crag-Born Kit", "Dressed limestone shields + stone rim"),
        ("ash_walker", "Ash-Walker Kit", "Basalt spikes + emissive ember trim"),
        ("fen_tidal", "Fen-Tidal Kit", "Teal hide skirt + bleached shell garland"),
    ]
    cw = (w - 56 - 2 * 16) // 3
    ch = (h - y0 - 54 - 16) // 2
    for idx, (lk, lt, ld) in enumerate(kits):
        r, c = divmod(idx, 3)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 16)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), lt, ld, accent=(idx == 0))
        hw = (inner[2] - inner[0] - 8) // 2
        draw.text((inner[0], inner[1]), "Front 3/4", fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"kit_{lk}_front.png"), (inner[0], inner[1] + 18, inner[0] + hw, inner[3]))
        draw.text((inner[0] + hw + 8, inner[1]), "Top-Down Footprint", fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"kit_{lk}_top.png"), (inner[0] + hw + 8, inner[1] + 18, inner[2], inner[3]))
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 3 O9 Pilot / 6 kit GLBs in ga-wave3-world-and-gb/o9/glbs/")
    u.save_sheet(sheet, W3_ROOT / "o9" / "w3_o9_01_six_lineage_kits.png")

    # Sheet 2: 5 Regional Materials + 4 Damage Stages + Terrain Foundation Plinth
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 3 Phase O9 (Gallery GB Pilot) — Regional Materials & Terrain Plinths",
        "Five Regional Material Sets, 4-Stage Damage Check & Sloped-Ground Foundation Plinth",
        "Timber, Stone, Hide, Reed, and Volcanic Rock sets on identical Hut geometry, plus stepped stone plinth for 15-deg slopes.",
    )
    c_top = u.draw_card(draw, (28, y0, w - 28, y0 + 270), "Five Regional Material Sets (Sleeping Hut Base Silhouette)")
    mw = (c_top[2] - c_top[0] - 48) // 5
    for i, (mk, ml) in enumerate([("timber", "1. Timber"), ("stone", "2. Stone"), ("hide", "3. Hide"), ("reed", "4. Reed"), ("volcanic_rock", "5. Volcanic Rock")]):
        mx = c_top[0] + i * (mw + 12)
        draw.text((mx, c_top[1]), ml, fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"mat_{mk}_intact.png"), (mx, c_top[1] + 18, mx + mw, c_top[3]))

    c_mid = u.draw_card(draw, (28, y0 + 286, 980, h - 42), "Stone Regional Set Across All 4 Damage Stages")
    sw = (c_mid[2] - c_mid[0] - 16) // 2
    sh = (c_mid[3] - c_mid[1] - 28) // 2
    for idx, sl in enumerate(["Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble"]):
        sr, sc = divmod(idx, 2)
        sx = c_mid[0] + sc * (sw + 16)
        sy = c_mid[1] + sr * (sh + 14)
        draw.text((sx, sy), sl, fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"mat_stone_stage_{idx}.png"), (sx, sy + 18, sx + sw, sy + sh))

    c_r = u.draw_card(draw, (1000, y0 + 286, w - 28, h - 42), "Terrain Foundation Plinth & Steps (15-deg Slope)", accent=True)
    plinth = _load(raw / "plinth_slope_check.png")
    draw.text((c_r[0], c_r[1]), "Clean Slope Seating", fill=u.TEXT_MUTED, font=f_lbl)
    u.paste_fit(sheet, plinth, (c_r[0], c_r[1] + 18, c_r[2], c_r[1] + 245))
    draw.text((c_r[0], c_r[1] + 252), "PSX Ordered Dither Check", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(plinth, 3, 12), (c_r[0], c_r[1] + 270, c_r[2], c_r[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 3 O9 Pilot / 5 material GLBs + plinth demonstration")
    u.save_sheet(sheet, W3_ROOT / "o9" / "w3_o9_02_regional_materials_and_plinths.png")


def build_w3_html() -> None:
    import build_gallery as bg

    w3_pages = [
        {"slug": "index", "title": "Wave 3 — Overview & Checklist",
         "subtitle": "Remaining World Blockouts (A1 6 regions, A2 4 shrines + anchors, A3 5 Apex rigs, A7 6 region loops) & O9 Gallery GB Pilot.", "items": []},
        {"slug": "a1", "title": "A1 — 6 Remaining Regions",
         "subtitle": "24 staged flora/rock GLBs across Highland Ridges, Volcanic Badlands, Lakeshore, Canyonlands, Central Mountains, and Marsh Basin.",
         "items": [
             ("w3_a1_345", "Regions 3-5: Highland Ridges, Volcanic Badlands & Lakeshore", "a1/w3_a1_01_highland_volcanic_lake.png", "1:1 lineups next to Crag-Born + cluster vignettes + PSX checks."),
             ("w3_a1_678", "Regions 6-8: Deep Canyonlands, Central Mountains & Marsh Basin", "a1/w3_a1_02_canyon_mountain_marsh.png", "1:1 lineups next to Crag-Born + cluster vignettes + PSX checks."),
         ]},
        {"slug": "a2", "title": "A2 — Shrines & Anchors",
         "subtitle": "Remaining 4 shrine variants (3 states each) plus updated Antler Beacon and Active/Spent Obsidian Cache.",
         "items": [
             ("w3_a2_shrines", "4 Remaining 3-State Shrines + Antler Beacon & Obsidian Cache", "a2/w3_a2_01_shrines_and_anchors.png", "Stage_Armed, Stage_Dormant, Stage_Spent + Collider-convcolonly."),
         ]},
        {"slug": "a3", "title": "A3 — 5 Remaining Apex Rigs",
         "subtitle": "Skinned rigs (Idle, Walk, Run, Signature Attack) with Head/Body/Legs hit-zone overlays and Mammoth/Human scale lineup.",
         "items": [
             ("w3_a3_rigs", "5 Remaining Regional Apex Creatures & Hit-Zone Overlays", "a3/w3_a3_01_five_apex_rigs.png", "Iron-Horn Aurochs, Mire-Fang Leviathan, Ochre Terror-Bird, Frost Megacerops, Bog Snapper Rex."),
             ("w3_a3_scale", "All-Apex 1:1 Scale Comparison (vs Crag-Born & Mammoth)", "a3/w3_a3_02_all_apex_scale_lineup.png", "Clean & PSX ordered-dither side-by-side lineup."),
         ]},
        {"slug": "a7", "title": "A7 — 6 Region Ambience Loops",
         "subtitle": "Six 8.0s seamless stereo 44.1 kHz WAV loops completing all 8 overhaul regions.",
         "items": [
             ("w3_a7_waves", "Regional Stereo Loop Waveform Overview", "a7/w3_a7_regional_ambience_waveforms.png", "Listen to each seamless 8.0s loop below."),
         ]},
        {"slug": "o9-pilot", "title": "O9 — Gallery GB Pilot",
         "subtitle": "6 playable lineage dressing kits, 5 regional materials (4 damage stages), and sloped-terrain plinth foundations.",
         "items": [
             ("w3_o9_kits", "6 Playable Lineage Dressing Kits on Outpost Stockade", "o9/w3_o9_01_six_lineage_kits.png", "Dressing sits inside Stage_Intact with identical footprint & Collider-convcolonly."),
             ("w3_o9_mats", "5 Regional Materials, 4 Damage Stages & Terrain Plinth", "o9/w3_o9_02_regional_materials_and_plinths.png", "Timber, Stone, Hide, Reed, Volcanic Rock + 15-deg hillside plinth seating."),
         ]},
    ]
    w3_audio = [("Remaining 6 Regional Ambience Stereo Loops (8.0s Seamless)", [
        ("w3_a7_highland", "Region 3: Highland Ridges", "a7/wav/ambience_highland_ridges_loop.wav"),
        ("w3_a7_volcanic", "Region 4: Volcanic Badlands", "a7/wav/ambience_volcanic_badlands_loop.wav"),
        ("w3_a7_lake", "Region 5: Lakeshore", "a7/wav/ambience_lakeshore_loop.wav"),
        ("w3_a7_canyon", "Region 6: Deep Canyonlands", "a7/wav/ambience_canyonlands_loop.wav"),
        ("w3_a7_mtn", "Region 7: Central Mountains", "a7/wav/ambience_central_mountains_loop.wav"),
        ("w3_a7_marsh", "Region 8: Marsh Basin", "a7/wav/ambience_marsh_basin_loop.wav"),
    ])]

    orig_root, orig_pages, orig_audio = bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS
    try:
        bg.ROOT = W3_ROOT
        bg.PAGES = w3_pages
        bg.AUDIO_GROUPS = w3_audio
        bg.JS = bg.JS.replace("cf_ga_wave1_reviews_v1", "cf_ga_wave3_reviews_v1").replace("ga-wave1-owner-review.json", "ga-wave3-owner-review.json").replace("GA Wave 1", "GA Wave 3 + GB Pilot")
        for p in w3_pages:
            (W3_ROOT / f'{p["slug"]}.html').write_text(bg.render_page(p), encoding="utf-8")
    finally:
        bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS = orig_root, orig_pages, orig_audio


def copy_for_artifact(dest_dir: Path | None) -> None:
    if dest_dir is None:
        return
    dest_dir.mkdir(parents=True, exist_ok=True)
    sheets = [
        W3_ROOT / "a1" / "w3_a1_01_highland_volcanic_lake.png",
        W3_ROOT / "a1" / "w3_a1_02_canyon_mountain_marsh.png",
        W3_ROOT / "a2" / "w3_a2_01_shrines_and_anchors.png",
        W3_ROOT / "a3" / "w3_a3_01_five_apex_rigs.png",
        W3_ROOT / "a3" / "w3_a3_02_all_apex_scale_lineup.png",
        W3_ROOT / "a7" / "w3_a7_regional_ambience_waveforms.png",
        W3_ROOT / "o9" / "w3_o9_01_six_lineage_kits.png",
        W3_ROOT / "o9" / "w3_o9_02_regional_materials_and_plinths.png",
    ]
    for s in sheets:
        shutil.copy2(s, dest_dir / s.name)
    print(f"Copied {len(sheets)} Wave 3 sheets to {dest_dir}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Compose Wave 3 overhaul galleries.")
    parser.add_argument("--copy-sheets-dir", default=os.environ.get("OVERHAUL_ART_SHEETS_DIR"), help="Optional external directory to copy composed PNG sheets into.")
    args = parser.parse_args()
    compose_a1()
    compose_a2()
    compose_a3()
    compose_o9()
    build_w3_html()
    copy_for_artifact(Path(args.copy_sheets_dir) if args.copy_sheets_dir else None)
    print(f"Wave 3 galleries & HTML hub written to {W3_ROOT}")


if __name__ == "__main__":
    main()
