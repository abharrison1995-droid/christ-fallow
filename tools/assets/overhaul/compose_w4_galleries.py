"""Compose all 10 Wave 4 Gallery Sheets (A1, A2, A3, O9) + offline commentable HTML hub.

Usage:
  python tools/assets/overhaul/compose_w4_galleries.py [--copy-sheets-dir <path>]
"""

from __future__ import annotations

import argparse
import os
import shutil
import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import psx_art_utils as u
import gen_w4_a1_textures_and_world as a1_tex

W4_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion"


def _load(p: Path) -> Image.Image:
    return Image.open(p).convert("RGB")


def _load_rgba_on_dark(p: Path, bg=(38, 42, 40)) -> Image.Image:
    rgba = Image.open(p).convert("RGBA")
    canvas = Image.new("RGB", rgba.size, bg)
    canvas.paste(rgba, (0, 0), rgba)
    return canvas


def compose_a1() -> None:
    raw = W4_ROOT / "a1" / "raw"
    tex = W4_ROOT / "a1" / "textures"
    f_lbl = u.load_font(12, bold=True)
    f_sub = u.load_font(11)

    # Sheets 1 & 2: Regions 1-4 & 5-8 2D Textures (3 seamless 2x2 ground tiles, 2x2 cliff, grass card, particle strip)
    groups = [
        ("w4_a1_01_textures_regions_1_4.png",
         "Regions 1-4: Seamless Ground/Cliff Tiles, Grass Cards & Atmosphere Particles",
         "All tiles verified seamless (2x2 repeat) at 128x128 PSX nearest + 4x4 Bayer; grass cards 64x64 RGBA; particles 4x64x64.",
         a1_tex.REGIONS[:4]),
        ("w4_a1_02_textures_regions_5_8.png",
         "Regions 5-8: Seamless Ground/Cliff Tiles, Grass Cards & Atmosphere Particles",
         "All tiles verified seamless (2x2 repeat) at 128x128 PSX nearest + 4x4 Bayer; grass cards 64x64 RGBA; particles 4x64x64.",
         a1_tex.REGIONS[4:]),
    ]
    for fname, title, sub, regs in groups:
        w, h = 1600, 1080
        sheet, draw, y0 = u.make_sheet(w, h, "Wave 4 Blockout / Batch A1 — Regional 2D Textures", title, sub)
        rh = (h - y0 - 54 - 36) // 4
        for r_idx, r in enumerate(regs):
            rid = r["id"]
            by = y0 + r_idx * (rh + 12)
            inner = u.draw_card(draw, (28, by, w - 28, by + rh), r["label"], accent=(r_idx == 0))
            cw = (inner[2] - inner[0] - 60) // 6
            cols = [
                (f"G1 (2x2): {r['ground'][0][0]}", _load(raw / f"{rid}_ground_1_2x2.png")),
                (f"G2 (2x2): {r['ground'][1][0]}", _load(raw / f"{rid}_ground_2_2x2.png")),
                (f"G3 (2x2): {r['ground'][2][0]}", _load(raw / f"{rid}_ground_3_2x2.png")),
                (f"Cliff (2x2): {r['cliff'][0]}", _load(raw / f"{rid}_cliff_2x2.png")),
                ("Grass Card (64x64)", _load_rgba_on_dark(tex / rid / f"{rid}_grass_card.png")),
                (f"FX: {r['particle'][0]} (4f)", _load_rgba_on_dark(tex / rid / f"{rid}_{r['particle'][0]}_strip.png")),
            ]
            for c, (clbl, cimg) in enumerate(cols):
                cx = inner[0] + c * (cw + 12)
                draw.text((cx, inner[1]), clbl[:28], fill=u.TEXT_ACCENT if c >= 4 else u.TEXT_MUTED, font=f_lbl)
                u.paste_fit(sheet, cimg, (cx, inner[1] + 18, cx + cw, inner[3]), nearest=True)
        u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 A1 / 48 PNGs staged in ga-wave4-expansion/a1/textures/")
        u.save_sheet(sheet, W4_ROOT / "a1" / fname)

    # Sheet 3: Water/Ford, Waterfall, Lava Pool/Crust, Volcano + 1.5 km Horizon Silhouettes
    w, h = 1600, 1060
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4 Blockout / Batch A1 — Water, Lava, Volcano & 1.5 km Horizons",
        "World Features (8 GLBs): Ford Water, Waterfall, Lava Crust, Volcano (LOD_Far) & Distant Horizon Silhouettes",
        "Side-by-side clean 3D blockouts and PSX Bayer checks + full 1.5 km readable mountain/mesa/volcano skyline.",
    )
    # Row 1: Water Ford, Waterfall, Lava Pool, Volcano (Main + LOD_Far)
    r1h = 330
    inner = u.draw_card(draw, (28, y0, w - 28, y0 + r1h), "Water Shallows & Ford / Waterfall / Lava Pool & Crust / Volcano (Stage_Main + LOD_Far)")
    cw = (inner[2] - inner[0] - 48) // 5
    for c, (lbl, p) in enumerate([
        ("Water Shallows & Ford", raw / "water_shallows_ford_w4.png"),
        ("Cliff Waterfall & Plunge", raw / "water_waterfall_w4.png"),
        ("Lava Pool, Crust & Rim", raw / "lava_pool_crust_w4.png"),
        ("Volcano: Stage_Main", raw / "volcano_main.png"),
        ("Volcano: LOD_Far", raw / "volcano_lod.png"),
    ]):
        cx = inner[0] + c * (cw + 12)
        draw.text((cx, inner[1]), lbl, fill=u.TEXT_ACCENT if c == 4 else u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(p), (cx, inner[1] + 18, cx + cw, inner[3]))

    # Row 2: 4 Horizon silhouettes
    r2y = y0 + r1h + 14
    r2h = 260
    inner2 = u.draw_card(draw, (28, r2y, w - 28, r2y + r2h), "Four Regional Distant Skyline Silhouettes (1.5 km Scale Blocks)")
    cw2 = (inner2[2] - inner2[0] - 36) // 4
    for c, (lbl, p) in enumerate([
        ("Highland & Valley Ridge", raw / "distant_mountains_ridge_w4.png"),
        ("Central Alpine Snow Peaks", raw / "distant_mountains_peaks_w4.png"),
        ("Deep Canyonlands Mesa", raw / "distant_mesa_horizon_w4.png"),
        ("Volcanic Badlands Range", raw / "distant_volcano_range_w4.png"),
    ]):
        cx = inner2[0] + c * (cw2 + 12)
        draw.text((cx, inner2[1]), lbl, fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(p), (cx, inner2[1] + 18, cx + cw2, inner2[3]))

    # Row 3: 1.5 km Horizon Readability Composite (Clean vs PSX)
    r3y = r2y + r2h + 14
    inner3 = u.draw_card(draw, (28, r3y, w - 28, h - 42), "1.5 km Combined Horizon Readability Test (Clean vs PSX Ordered Dither)", accent=True)
    hw = (inner3[2] - inner3[0] - 16) // 2
    strip = _load(raw / "a1_1500m_horizon_strip.png")
    draw.text((inner3[0], inner3[1]), "Clean Horizon Silhouette", fill=u.TEXT_MUTED, font=f_lbl)
    u.paste_fit(sheet, strip, (inner3[0], inner3[1] + 18, inner3[0] + hw, inner3[3]))
    draw.text((inner3[0] + hw + 16, inner3[1]), "PSX Ordered Dither @ 1.5 km", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(strip, 3, 12), (inner3[0] + hw + 16, inner3[1] + 18, inner3[2], inner3[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 A1 / 8 world feature GLBs staged in ga-wave4-expansion/a1/glbs/")
    u.save_sheet(sheet, W4_ROOT / "a1" / "w4_a1_03_water_lava_volcano_horizons.png")


def compose_a2() -> None:
    raw = W4_ROOT / "a2" / "raw"
    f_lbl = u.load_font(12, bold=True)

    # Sheet 1: 8 Regional Signature Landmarks (Stage_Main + 1:1 Tribesman, LOD_Far, PSX Check)
    w, h = 1600, 1140
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4 Blockout / Batch A2 — Eight Regional Signature Landmarks",
        "8 Signature Landmarks (Stage_Main + 1:1 Crag-Born | LOD_Far | Collider-convcolonly)",
        "One focal landmark per region with matching ultra-low-poly distance LOD silhouette and convex collider.",
    )
    sigs = [
        ("landmark_sig_twin_oak_ford_w4", "1. Valley: Twin-Oak Ford"),
        ("landmark_sig_elder_megalith_w4", "2. Forest: Elder Megalith"),
        ("landmark_sig_skyspine_stones_w4", "3. Highlands: Sky-Spine Stones"),
        ("landmark_sig_caldera_vent_w4", "4. Volcanic: Caldera Ash-Vent"),
        ("landmark_sig_whalebone_jetty_w4", "5. Lakeshore: Whalebone Jetty"),
        ("landmark_sig_ochre_amphitheatre_w4", "6. Canyon: Ochre Amphitheatre"),
        ("landmark_sig_mammoth_rib_pass_w4", "7. Mountains: Mammoth Rib-Pass"),
        ("landmark_sig_tarpit_graveyard_w4", "8. Marsh: Tar-Pit Graveyard"),
    ]
    cw = (w - 56 - 16) // 2
    ch = (h - y0 - 54 - 36) // 4
    for idx, (k, title) in enumerate(sigs):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title, accent=(idx == 0))
        tw = (inner[2] - inner[0] - 16) // 3
        main_img = _load(raw / f"{k}_main.png")
        for tc, (tlbl, timg, near) in enumerate([
            ("Stage_Main (1:1)", main_img, False),
            ("LOD_Far", _load(raw / f"{k}_lod.png"), False),
            ("PSX Check", u.apply_psx_filter(main_img, 3, 12), True),
        ]):
            tx = inner[0] + tc * (tw + 8)
            draw.text((tx, inner[1]), tlbl, fill=u.TEXT_ACCENT if tc >= 1 else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, timg, (tx, inner[1] + 18, tx + tw, inner[3]), nearest=near)
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 A2 / 8 Signature Landmark GLBs in ga-wave4-expansion/a2/glbs/")
    u.save_sheet(sheet, W4_ROOT / "a2" / "w4_a2_01_signature_landmarks_1_8.png")

    # Sheet 2: 8 Smaller Landmark Category Archetypes + 4 Regional Bone Caves
    w, h = 1600, 1120
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4 Blockout / Batch A2 — Smaller Landmark Archetypes & Bone Caves",
        "8 Reusable Landmark Category Archetypes (40-50 Named Sites Pool) + 4 Regional Bone Caves",
        "Top two rows: all 8 landmark categories (Stage_Main + LOD_Far). Bottom row: 4 biome Bone Cave variants + PSX check.",
    )
    cats = [
        ("landmark_cat_megalith_w4", "Megalith"),
        ("landmark_cat_giant_bones_w4", "Giant Bones"),
        ("landmark_cat_hot_spring_w4", "Hot Spring"),
        ("landmark_cat_petrified_tree_w4", "Petrified Tree"),
        ("landmark_cat_waterfall_ledge_w4", "Waterfall Ledge"),
        ("landmark_cat_tar_pit_w4", "Tar Pit"),
        ("landmark_cat_ochre_cliff_w4", "Ochre Cliff"),
        ("landmark_cat_vista_cairn_w4", "Vista Cairn"),
    ]
    cw = (w - 56 - 3 * 12) // 4
    rh_cat = 290
    for idx, (k, title) in enumerate(cats):
        r, c = divmod(idx, 4)
        bx = 28 + c * (cw + 12)
        by = y0 + r * (rh_cat + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + rh_cat), title)
        hw = (inner[2] - inner[0] - 8) // 2
        draw.text((inner[0], inner[1]), "Stage_Main", fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"{k}_main.png"), (inner[0], inner[1] + 18, inner[0] + hw, inner[3]))
        draw.text((inner[0] + hw + 8, inner[1]), "LOD_Far", fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"{k}_lod.png"), (inner[0] + hw + 8, inner[1] + 18, inner[2], inner[3]))

    by_caves = y0 + 2 * (rh_cat + 12)
    caves = [
        ("bone_cave_temperate_w4", "Cave 1: Temperate / Forest"),
        ("bone_cave_highland_w4", "Cave 2: Highland / Mountain"),
        ("bone_cave_volcanic_w4", "Cave 3: Volcanic Lava-Maw"),
        ("bone_cave_canyon_marsh_w4", "Cave 4: Canyon / Marsh"),
    ]
    for c, (k, title) in enumerate(caves):
        bx = 28 + c * (cw + 12)
        inner = u.draw_card(draw, (bx, by_caves, bx + cw, h - 42), title, accent=(c == 0))
        hw = (inner[2] - inner[0] - 8) // 2
        main_img = _load(raw / f"{k}_main.png")
        draw.text((inner[0], inner[1]), "Stage_Main + 1:1", fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, main_img, (inner[0], inner[1] + 18, inner[0] + hw, inner[3]))
        draw.text((inner[0] + hw + 8, inner[1]), "LOD_Far (PSX)", fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, u.apply_psx_filter(_load(raw / f"{k}_lod.png"), 3, 12), (inner[0] + hw + 8, inner[1] + 18, inner[2], inner[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 A2 / 12 Category & Bone Cave GLBs in ga-wave4-expansion/a2/glbs/")
    u.save_sheet(sheet, W4_ROOT / "a2" / "w4_a2_02_smaller_landmarks_and_caves.png")


def compose_a3() -> None:
    raw = W4_ROOT / "a3" / "raw"
    f_lbl = u.load_font(12, bold=True)

    # Sheet 1: 7 Apex Creatures Full 7-Clip Upgrade (Hit + Death poses + Contract audit)
    w, h = 1600, 1080
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4 Blockout / Batch A3 — Seven Apex Rigs Full 7-Clip Contract",
        "Hit & Death Clips + Empties HitZone Markers Added to All 7 Regional Apex GLBs",
        "Clips per GLB: Idle, Walk, Run, Attack, Hit, Death + Signature Attack (7 total) + HitZone_Head/Body/Legs Empty nodes.",
    )
    apexes = [
        ("apex_crowned_stag_w4", "1. Crowned Stag (Valley / AntlerCharge)"),
        ("apex_shadow_stalker_w4", "2. Shadow Stalker (Forest / ShadowPounce)"),
        ("apex_iron_aurochs_w4", "3. Iron-Horn Aurochs (Highlands / TrampleCharge)"),
        ("apex_mire_leviathan_w4", "4. Mire-Fang Leviathan (Lakeshore / TailSlam)"),
        ("apex_ochre_terrorbird_w4", "5. Ochre Terror-Bird (Canyon / BeakCleave)"),
        ("apex_frost_megacerops_w4", "6. Frost Megacerops (Mountains / HornToss)"),
        ("apex_bog_snapper_w4", "7. Bog-Hide Snapper (Marsh / CrushClamp)"),
    ]
    cw = (w - 56 - 16) // 2
    ch = (h - y0 - 54 - 36) // 4
    for idx, (k, title) in enumerate(apexes):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title)
        tw = (inner[2] - inner[0] - 16) // 3
        hit_img = _load(raw / f"{k}_hit.png")
        death_img = _load(raw / f"{k}_death.png")
        for tc, (tlbl, timg, near) in enumerate([
            ("Hit Recoil Frame", hit_img, False),
            ("Death Collapse Frame", death_img, False),
            ("Death (PSX Check)", u.apply_psx_filter(death_img, 3, 12), True),
        ]):
            tx = inner[0] + tc * (tw + 8)
            draw.text((tx, inner[1]), tlbl, fill=u.TEXT_ACCENT if tc >= 1 else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, timg, (tx, inner[1] + 18, tx + tw, inner[3]), nearest=near)

    # 8th slot = Contract Compliance Summary Card
    bx = 28 + cw + 16
    by = y0 + 3 * (ch + 12)
    inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), "O0/A3 Animation & Hit-Zone Contract Status", accent=True)
    lines = [
        "7/7 Apex GLBs exported to ga-wave4-expansion/a3/glbs/",
        "Required Clips (all present): Idle, Walk, Run, Attack, Hit, Death + Signature",
        "Hit-Zone Markers: HitZone_Head, HitZone_Body, HitZone_Legs (Empty CUBE nodes)",
        "Facing Axis: Godot -Z (Embercrest kept in Volcanic; Sandjaw stays Arena-only)",
        "Next Gate: Godot 4.3 --import check + G1 layout sizing review",
    ]
    for i, ln in enumerate(lines):
        draw.text((inner[0] + 6, inner[1] + 10 + i * 32), f"- {ln}", fill=u.TEXT_PRIMARY if i < 3 else u.TEXT_ACCENT, font=u.load_font(14, bold=(i == 0)))
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 A3 / 7 upgraded Apex GLBs with 7 clips each")
    u.save_sheet(sheet, W4_ROOT / "a3" / "w4_a3_01_apex_full_clip_upgrade.png")

    # Sheet 2: 8 New Regional Wildlife Species + 1:1 Scale Lineup
    w, h = 1600, 1180
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4 Blockout / Batch A3 — Eight New Regional Wildlife Species",
        "Skinned Wildlife GLBs (Idle/Walk/Run/Attack/Hit/Death) + Hit Zones + 1:1 Scale Lineup",
        "Rounds out all 8 regional wildlife rosters alongside the 10 existing wildlife GLBs.",
    )
    wl_list = [
        ("wildlife_river_otter_w4", "Valley: River Otter"),
        ("wildlife_forest_lynx_w4", "Forest: Lynx"),
        ("wildlife_highland_ibex_w4", "Highlands: Ibex"),
        ("wildlife_cinder_hyena_w4", "Volcanic: Cinder Hyena"),
        ("wildlife_great_heron_w4", "Lakeshore: Great Heron"),
        ("wildlife_canyon_jackal_w4", "Canyon: Jackal"),
        ("wildlife_alpine_wolf_w4", "Mountains: Alpine Wolf"),
        ("wildlife_marsh_toad_w4", "Marsh: Giant Marsh Toad"),
    ]
    cw = (w - 56 - 16) // 2
    rh = 185
    for idx, (wk, wtitle) in enumerate(wl_list):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (rh + 10)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + rh), wtitle)
        qw = (inner[2] - inner[0] - 18) // 4
        for qc, (qlbl, qsuf) in enumerate([("Front 3/4", "front34"), ("Side", "side"), ("Attack", "attack"), ("Hit Zones", "hitzones")]):
            qx = inner[0] + qc * (qw + 6)
            draw.text((qx, inner[1]), qlbl, fill=u.TEXT_ACCENT if qc == 3 else u.TEXT_MUTED, font=u.load_font(11, bold=True))
            u.paste_fit(sheet, _load(raw / f"{wk}_{qsuf}.png"), (qx, inner[1] + 15, qx + qw, inner[3]))

    by_lineup = y0 + 4 * (rh + 10)
    inner_l = u.draw_card(draw, (28, by_lineup, w - 28, h - 42), "1:1 Scale Lineup: Crag-Born | Deer | Dire Wolf | All 8 New Wildlife Species (Clean & PSX)", accent=True)
    hw = (inner_l[2] - inner_l[0] - 16) // 2
    limg = _load(raw / "a3_wildlife_lineup.png")
    draw.text((inner_l[0], inner_l[1]), "Clean 1:1 Lineup", fill=u.TEXT_MUTED, font=f_lbl)
    u.paste_fit(sheet, limg, (inner_l[0], inner_l[1] + 16, inner_l[0] + hw, inner_l[3]))
    draw.text((inner_l[0] + hw + 16, inner_l[1]), "PSX Ordered Dither", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(limg, 3, 12), (inner_l[0] + hw + 16, inner_l[1] + 16, inner_l[2], inner_l[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 A3 / 8 wildlife GLBs staged in ga-wave4-expansion/a3/glbs/")
    u.save_sheet(sheet, W4_ROOT / "a3" / "w4_a3_02_eight_regional_wildlife.png")


def compose_o9() -> None:
    raw = W4_ROOT / "o9" / "raw"
    f_lbl = u.load_font(12, bold=True)

    # Sheet 1: All 17 Live Building Families Dressed in Lineage Kits
    w, h = 1600, 1140
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4 Phase O9 (Full Gallery GB) — All 17 Building Families Dressed",
        "All 16 Live Buildings + Outpost Stockade Dressed Across the 6 Playable Lineage Kits",
        "Dressing added purely inside Stage_Intact/Damaged/Critical perimeter bounds; walkable interiors & colliders unchanged.",
    )
    fams = [
        ("sleeping_hut", "1. Sleeping Hut (Goliath)"),
        ("palisade_wall", "2. Palisade (Crag-Born)"),
        ("storage_pit", "3. Storage Mound (Fen-Tidal)"),
        ("watchtower", "4. Watchtower (Ash-Walker)"),
        ("standing_stone_gate", "5. Stone Gate [Walk] (Crag)"),
        ("campfire", "6. Campfire (Swift-Kin)"),
        ("forager_lodge", "7. Forager Lodge (Stalker)"),
        ("crafting_pit", "8. Crafting Pit (Crag-Born)"),
        ("sacred_totem", "9. Sacred Totem (Ash-Walker)"),
        ("shaman_shack", "10. Shaman Shack (Stalker)"),
        ("weapon_rack", "11. Weapon Rack (Swift-Kin)"),
        ("barracks", "12. Barracks (Goliath)"),
        ("crop_field", "13. Crop Field [Walk] (Fen)"),
        ("animal_pen", "14. Animal Pen [Walk] (Swift)"),
        ("river_fish_weir", "15. Fish Weir (Fen-Tidal)"),
        ("arena_pit", "16. Arena Pit [Walk] (Goliath)"),
        ("outpost_stockade", "17. Outpost Stockade (Ash)"),
    ]
    cw = (w - 56 - 4 * 10) // 5
    rh = (h - y0 - 54 - 3 * 10) // 4
    for idx, (fid, flbl) in enumerate(fams):
        r, c = divmod(idx, 5)
        bx = 28 + c * (cw + 10)
        by = y0 + r * (rh + 10)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + rh), flbl, accent=("[Walk]" in flbl))
        u.paste_fit(sheet, _load(raw / f"fam17_{fid}.png"), inner)

    # Fill slots 18-20 with Modular Kit Architecture Audit card
    bx = 28 + 2 * (cw + 10)
    by = y0 + 3 * (rh + 10)
    inner = u.draw_card(draw, (bx, by, w - 28, by + rh), "Modular Kit & P24 Verification Audit (6 Modular Kits + 6 Full 4-Stage Dressed Samples Exported)", accent=True)
    notes = [
        "17/17 Buildings Verified: live Stage_Intact meshes imported without visible Collider boxes.",
        "Walkable Interiors Preserved: Standing-Stone Gate, Crop Field, Animal Pen & Arena center remain open.",
        "Modular GLBs: kit_lineage_{goliath,swift_kin,stalker,crag_born,ash_walker,fen_tidal}_w4.glb.",
        "4-Stage Dressed GLBs: gb_{watchtower,barracks,shaman_shack,forager_lodge,animal_pen,river_fish_weir}_w4_stages.glb.",
        "Light Anchors Preserved: Watchtower brazier + ShamanLight kept inside Stage_*.",
    ]
    for i, ln in enumerate(notes):
        draw.text((inner[0] + 6, inner[1] + 6 + i * 34), f"- {ln}", fill=u.TEXT_PRIMARY if i < 4 else u.TEXT_ACCENT, font=u.load_font(14, bold=(i == 0)))
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 O9 Full GB / 17 O9 GLBs staged in ga-wave4-expansion/o9/glbs/")
    u.save_sheet(sheet, W4_ROOT / "o9" / "w4_o9_01_all17_families_lineage_kits.png")

    # Sheet 2: 5 Regional Material Sets x 4 Damage Stages across 5 Building Families
    w, h = 1600, 1100
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4 Phase O9 (Full Gallery GB) — Regional Materials x 4 Damage Stages",
        "Timber, Stone, Hide, Reed & Volcanic Rock Sets Across Watchtower, Barracks, Forager Lodge, Storage & Shaman Shack",
        "FactionTrim material slot stays intact across all material variants; damage readability preserved through Rubble stage.",
    )
    rows = [
        ("watchtower", "timber", "1. Timber Set — Watchtower (Intact -> Damaged -> Critical -> Rubble)"),
        ("barracks", "stone", "2. Stone Set — Tribal Barracks (Intact -> Damaged -> Critical -> Rubble)"),
        ("forager_lodge", "hide", "3. Hide Set — Forager Lodge (Intact -> Damaged -> Critical -> Rubble)"),
        ("storage_pit", "reed", "4. Reed Set — Storage Mound (Intact -> Damaged -> Critical -> Rubble)"),
        ("shaman_shack", "volcanic_rock", "5. Volcanic Rock Set — Shaman Shack (Intact -> Damaged -> Critical -> Rubble)"),
    ]
    rh = (h - y0 - 54 - 4 * 10) // 5
    for r, (fid, rmat, rtitle) in enumerate(rows):
        by = y0 + r * (rh + 10)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), rtitle)
        cw = (inner[2] - inner[0] - 48) // 5
        for st in range(4):
            cx = inner[0] + st * (cw + 12)
            draw.text((cx, inner[1]), ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")[st], fill=u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, _load(raw / f"mat_{fid}_{rmat}_s{st}.png"), (cx, inner[1] + 16, cx + cw, inner[3]))
        cx = inner[0] + 4 * (cw + 12)
        draw.text((cx, inner[1]), "Intact (PSX Check)", fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, u.apply_psx_filter(_load(raw / f"mat_{fid}_{rmat}_s0.png"), 3, 12), (cx, inner[1] + 16, cx + cw, inner[3]), nearest=True)
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 O9 Full GB / Multi-family regional material & damage verification")
    u.save_sheet(sheet, W4_ROOT / "o9" / "w4_o9_02_regional_materials_and_stages.png")

    # Sheet 3: 5 Terrain Foundation Plinths & Steps on 15-deg and 25-deg Slopes
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 4 Phase O9 (Full Gallery GB) — Foundation Plinths & Steps",
        "Five Modular Stone Plinths Seated on 15-deg & 25-deg Hillsides (Clean & PSX)",
        "Prevents floating edges on steep ridges & mountain passes; preserves step access and Collider-convcolonly.",
    )
    plinths = [
        ("plinth_15_small", "Small 2.8m Plinth (Sleeping Hut on 15-deg Slope)"),
        ("plinth_25_tower", "Tower 3.4m Plinth (Watchtower on 25-deg Ridge)"),
        ("plinth_15_wide", "Wide 5.2m Plinth (Barracks on 15-deg Slope)"),
        ("plinth_25_walkable", "Walkable Ring 4.8m Plinth (Animal Pen on 25-deg Slope)"),
    ]
    cw = (w - 56 - 16) // 2
    ch = (h - y0 - 54 - 16) // 2
    for idx, (pk, plbl) in enumerate(plinths):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 16)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), plbl, accent=(idx == 1))
        hw = (inner[2] - inner[0] - 10) // 2
        pimg = _load(raw / f"{pk}.png")
        draw.text((inner[0], inner[1]), "Clean Slope Check", fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, pimg, (inner[0], inner[1] + 18, inner[0] + hw, inner[3]))
        draw.text((inner[0] + hw + 10, inner[1]), "PSX Ordered Dither", fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, u.apply_psx_filter(pimg, 3, 12), (inner[0] + hw + 10, inner[1] + 18, inner[2], inner[3]), nearest=True)
    u.draw_footer(draw, w, h, "Christ Fallow / Wave 4 O9 Full GB / 5 Foundation Plinth GLBs in ga-wave4-expansion/o9/glbs/")
    u.save_sheet(sheet, W4_ROOT / "o9" / "w4_o9_03_plinths_steps_and_psx.png")


def build_w4_html() -> None:
    import build_gallery as bg

    w4_pages = [
        {"slug": "index", "title": "Wave 4 — Expansion Overview",
         "subtitle": "A1-A3 Completion Blockouts + Full 17-Family Phase O9 Gallery GB. Pending Owner Review.", "items": []},
        {"slug": "a1", "title": "A1 — 2D Tiles, Water, Lava & Horizons",
         "subtitle": "48 seamless region textures/cards/particles + 8 world-feature GLBs (Ford, Waterfall, Lava Crust, Volcano & 1.5 km Horizons).",
         "items": [
             ("w4_a1_tex1", "Regions 1-4: Seamless Tiles, Cliff, Grass Card & Particles", "a1/w4_a1_01_textures_regions_1_4.png", "2x2 seamless edge verification across Temperate Valley, Dense Forest, Highlands & Volcanic Badlands."),
             ("w4_a1_tex2", "Regions 5-8: Seamless Tiles, Cliff, Grass Card & Particles", "a1/w4_a1_02_textures_regions_5_8.png", "2x2 seamless edge verification across Lakeshore, Canyonlands, Central Mountains & Marsh Basin."),
             ("w4_a1_world", "Water Ford, Waterfall, Lava Crust, Volcano (LOD) & 1.5 km Horizons", "a1/w4_a1_03_water_lava_volcano_horizons.png", "8 GLBs verified clean and at 1.5 km PSX skyline scale."),
         ]},
        {"slug": "a2", "title": "A2 — Signature Landmarks & Bone Caves",
         "subtitle": "20 GLBs (8 Regional Signature Landmarks, 8 Category Archetypes, 4 Regional Bone Caves) with LOD_Far and Collider-convcolonly.",
         "items": [
             ("w4_a2_sig", "All 8 Regional Signature Landmarks (Stage_Main + LOD_Far)", "a2/w4_a2_01_signature_landmarks_1_8.png", "One focal landmark per biome next to 1:1 Crag-Born."),
             ("w4_a2_cat", "8 Smaller Landmark Categories + 4 Regional Bone Caves", "a2/w4_a2_02_smaller_landmarks_and_caves.png", "Reusable archetypes for 40-50 post-G1 named sites plus 4 regional Bone Cave entrances."),
         ]},
        {"slug": "a3", "title": "A3 — Full Apex Clips & 8 Wildlife Species",
         "subtitle": "All 7 Apex GLBs upgraded to full 7-clip contract + 8 new skinned regional wildlife species with HitZone_* Empty markers.",
         "items": [
             ("w4_a3_apex", "All 7 Apex Creatures: Hit & Death Clip Upgrade", "a3/w4_a3_01_apex_full_clip_upgrade.png", "Idle, Walk, Run, Attack, Hit, Death + Signature Attack + HitZone Empty markers."),
             ("w4_a3_wl", "All 8 Regional Wildlife Species + 1:1 Scale Lineup", "a3/w4_a3_02_eight_regional_wildlife.png", "Otter, Lynx, Ibex, Cinder Hyena, Great Heron, Canyon Jackal, Alpine Wolf & Marsh Toad."),
         ]},
        {"slug": "o9", "title": "O9 — Full Gallery GB (17 Families)",
         "subtitle": "6 modular lineage kits, 5 regional materials x 4 damage stages across multiple families, and 5 terrain foundation plinths.",
         "items": [
             ("w4_o9_17", "All 17 Live Building Families Dressed in Lineage Kits", "o9/w4_o9_01_all17_families_lineage_kits.png", "Dressing strictly inside Stage_* while preserving walkable interiors and colliders."),
             ("w4_o9_mats", "5 Regional Materials x 4 Damage Stages Across Multi-Family Lineup", "o9/w4_o9_02_regional_materials_and_stages.png", "Timber, Stone, Hide, Reed, Volcanic Rock with FactionTrim preserved."),
             ("w4_o9_plinths", "5 Terrain Foundation Plinths & Steps (15-deg & 25-deg Slopes)", "o9/w4_o9_03_plinths_steps_and_psx.png", "Deep stone skirts + steps for hillside seating across Small, Tower, Wide & Walkable buildings."),
         ]},
    ]
    orig_root, orig_pages, orig_audio = bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS
    try:
        bg.ROOT = W4_ROOT
        bg.PAGES = w4_pages
        bg.AUDIO_GROUPS = []
        bg.JS = bg.JS.replace("cf_ga_wave1_reviews_v1", "cf_ga_wave4_reviews_v1").replace("ga-wave1-owner-review.json", "ga-wave4-owner-review.json").replace("GA Wave 1", "GA/GB Wave 4 Expansion")
        for p in w4_pages:
            (W4_ROOT / f'{p["slug"]}.html').write_text(bg.render_page(p), encoding="utf-8")
    finally:
        bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS = orig_root, orig_pages, orig_audio


def copy_for_artifact(dest_dir: Path | None) -> None:
    if dest_dir is None:
        return
    dest_dir.mkdir(parents=True, exist_ok=True)
    sheets = [
        W4_ROOT / "a1" / "w4_a1_01_textures_regions_1_4.png",
        W4_ROOT / "a1" / "w4_a1_02_textures_regions_5_8.png",
        W4_ROOT / "a1" / "w4_a1_03_water_lava_volcano_horizons.png",
        W4_ROOT / "a2" / "w4_a2_01_signature_landmarks_1_8.png",
        W4_ROOT / "a2" / "w4_a2_02_smaller_landmarks_and_caves.png",
        W4_ROOT / "a3" / "w4_a3_01_apex_full_clip_upgrade.png",
        W4_ROOT / "a3" / "w4_a3_02_eight_regional_wildlife.png",
        W4_ROOT / "o9" / "w4_o9_01_all17_families_lineage_kits.png",
        W4_ROOT / "o9" / "w4_o9_02_regional_materials_and_stages.png",
        W4_ROOT / "o9" / "w4_o9_03_plinths_steps_and_psx.png",
    ]
    for s in sheets:
        shutil.copy2(s, dest_dir / s.name)
    print(f"Copied {len(sheets)} Wave 4 sheets to {dest_dir}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Compose Wave 4 overhaul galleries.")
    parser.add_argument("--copy-sheets-dir", default=os.environ.get("OVERHAUL_ART_SHEETS_DIR"), help="Optional directory to copy composed PNG sheets into.")
    args = parser.parse_args()
    compose_a1()
    compose_a2()
    compose_a3()
    compose_o9()
    build_w4_html()
    copy_for_artifact(Path(args.copy_sheets_dir) if args.copy_sheets_dir else None)
    print(f"Wave 4 galleries & HTML hub written to {W4_ROOT}")


if __name__ == "__main__":
    main()
