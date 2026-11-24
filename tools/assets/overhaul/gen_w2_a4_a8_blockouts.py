"""Wave 2 Stage 2 Blockouts for Batch A4 (Map Art) and Batch A8 (UI & VFX).

Locks in owner-approved Wave 1 picks:
- A4: Alt A Sun-Cured Elk Hide (Map) + Alt B Smoked Hearth Vellum (Radar), Hatch A Contour Hachures, Water A Dry-Brush Indigo.
- A8: Style A Carved Flint & Bone Badges + Stamina A Notched Leather Strap.

Writes staged sprite atlases, manifests, tiles, and masks to captures/galleries/ga-wave2-blockout/{a4,a8}/pack/
and composed gallery sheets to captures/galleries/ga-wave2-blockout/{a4,a8}/.
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import psx_art_utils as u
import gen_a4_map_concepts as a4
import gen_a8_uivfx_concepts as a8

W2_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave2-blockout"
A4_OUT = W2_ROOT / "a4"
A8_OUT = W2_ROOT / "a8"

CORE_PICTOGRAMS = [
    "ford", "pass", "bone_cave", "antler_beacon", "obsidian_cache_active", "obsidian_cache_spent",
    "home_camp", "rival_camp", "outpost", "arena", "watchtower", "shaman_shack", "fish_weir",
    "bone_shrine_armed", "bone_shrine_dormant", "bone_shrine_spent",
    "ritual_site_armed", "ritual_site_dormant", "ritual_site_spent",
    "apex_creature", "volcano", "lake", "megalith", "giant_bones", "hot_spring",
    "petrified_tree", "waterfall", "tar_pit", "ochre_cliff", "vista",
]

OVERLAY_MARKS = [
    "chieftain", "waypoint", "rally",
    "sq_spearman", "sq_knife", "sq_archer", "sq_brute", "sq_javelineer", "sq_mixed",
    "hostile_group", "alert_anim", "alert_static", "route_lines", "radar_arrow",
]

A8_ICONS = [
    "dmg_blunt", "dmg_slash", "dmg_stab",
    "zone_head", "zone_torso", "zone_arms", "zone_legs",
    "wound_bleed", "wound_limb", "wound_dazed",
]


def _build_atlas(keys: list[str], drawer, native_size: int, cell_size: int, cols: int) -> tuple[Image.Image, dict]:
    rows = math.ceil(len(keys) / cols)
    atlas = Image.new("RGBA", (cols * cell_size, rows * cell_size), (0, 0, 0, 0))
    entries = {}
    for idx, k in enumerate(keys):
        r, c = divmod(idx, cols)
        ic = drawer(k, native_size)
        if ic.size != (cell_size, cell_size):
            ic = ic.resize((cell_size, cell_size), Image.Resampling.NEAREST)
        x, y = c * cell_size, r * cell_size
        atlas.paste(ic, (x, y), ic)
        entries[k] = {"x": x, "y": y, "w": cell_size, "h": cell_size, "col": c, "row": r}
    return atlas, entries


def build_a4_pack_and_sheets() -> None:
    pack = A4_OUT / "pack"
    pack.mkdir(parents=True, exist_ok=True)

    # 1. Locked tiles
    hide_a = a4.make_hide_tile((208, 182, 138), 28.0, (176, 140, 94), 11, size=256)
    vellum_b = a4.make_hide_tile((172, 144, 106), 32.0, (124, 94, 64), 29, size=256)
    hide_a.save(pack / "map_hide_alt_a.png")
    vellum_b.save(pack / "radar_vellum_alt_b.png")

    # 2. Locked 64x64 sprite atlases
    pic_atlas, pic_entries = _build_atlas(CORE_PICTOGRAMS, a4.draw_pictogram, 128, 64, 6)
    ov_atlas, ov_entries = _build_atlas(OVERLAY_MARKS, a4.draw_overlay_mark, 128, 64, 5)
    pic_atlas.save(pack / "a4_pictograms_atlas.png")
    ov_atlas.save(pack / "a4_overlays_atlas.png")
    manifest = {
        "map_base": "map_hide_alt_a.png",
        "radar_base": "radar_vellum_alt_b.png",
        "slope_style": "Hatch A: Classic Contour Hachures",
        "water_cliff_style": "Water A: Dry-Brush Indigo",
        "pictograms": {"atlas": "a4_pictograms_atlas.png", "cell": 64, "entries": pic_entries},
        "overlays": {"atlas": "a4_overlays_atlas.png", "cell": 64, "entries": ov_entries},
    }
    (pack / "a4_atlas_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")

    # 3. Sheet 1: Locked Style & Sprite Atlases
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Blockout / Batch A4 — Map Art",
        "Locked Style Pack: Alt A Map Hide + Alt B Radar Vellum + Hatch A + Water A + Atlases",
        "Production-ready 256x256 seamless bases and 64x64 transparent sprite atlases staged in ga-wave2-blockout/a4/pack/.",
    )
    f_lbl = u.load_font(12, bold=True)
    f_sm = u.load_font(11, bold=False)

    # Left column: Locked style combo
    c_left = u.draw_card(draw, (28, y0, 560, h - 42), "Locked Material & Terrain Combo", "Alt A Map | Alt B Radar | Hatch A | Water A", accent=True)
    u.paste_fit(sheet, u.apply_psx_filter(hide_a, 2, 14), (c_left[0], c_left[1], c_left[0] + 240, c_left[1] + 200), nearest=True)
    draw.text((c_left[0], c_left[1] + 206), "Map: Alt A Sun-Cured Elk Hide", fill=u.TEXT_PRIMARY, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(vellum_b, 2, 14), (c_left[0] + 256, c_left[1], c_left[2], c_left[1] + 200), nearest=True)
    draw.text((c_left[0] + 256, c_left[1] + 206), "Radar: Alt B Smoked Vellum", fill=u.TEXT_PRIMARY, font=f_lbl)

    hatch_s = a4._draw_slope_hatching_sample("hachures", hide_a)
    water_s = a4._draw_cliff_water_sample("indigo_drybrush", hide_a)
    u.paste_fit(sheet, hatch_s, (c_left[0], c_left[1] + 240, c_left[2], c_left[1] + 490), nearest=True)
    draw.text((c_left[0], c_left[1] + 496), "Slope Style: Hatch A (Classic Contour Hachures)", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, water_s, (c_left[0], c_left[1] + 524, c_left[2], c_left[3] - 24), nearest=True)
    draw.text((c_left[0], c_left[3] - 18), "Water & Cliff: Water A (Dry-Brush Indigo + Escarpment)", fill=u.TEXT_ACCENT, font=f_lbl)

    # Right column: Sprite atlases on hide backdrop
    c_right = u.draw_card(draw, (580, y0, w - 28, h - 42), "64x64 Sprite Atlases (30 Pictograms + 14 Overlays)", "Verified on Alt A Hide + pixel grid coordinates in a4_atlas_manifest.json")
    pw, ph = pic_atlas.size
    pic_bg = hide_a.resize((pw, ph), Image.Resampling.NEAREST).copy()
    pic_bg.paste(pic_atlas, (0, 0), pic_atlas)
    # Subtle grid lines
    pd = ImageDraw.Draw(pic_bg)
    for gx in range(0, pw, 64):
        pd.line((gx, 0, gx, ph), fill=(154, 128, 92), width=1)
    for gy in range(0, ph, 64):
        pd.line((0, gy, pw, gy), fill=(154, 128, 92), width=1)
    u.paste_fit(sheet, pic_bg, (c_right[0], c_right[1] + 20, c_right[2], c_right[1] + 430), nearest=True)
    draw.text((c_right[0], c_right[1]), "a4_pictograms_atlas.png (384x320, 64px cells)", fill=u.TEXT_ACCENT, font=f_lbl)

    ow, oh = ov_atlas.size
    ov_bg = hide_a.resize((ow, oh), Image.Resampling.NEAREST).copy()
    ov_bg.paste(ov_atlas, (0, 0), ov_atlas)
    od = ImageDraw.Draw(ov_bg)
    for gx in range(0, ow, 64):
        od.line((gx, 0, gx, oh), fill=(154, 128, 92), width=1)
    for gy in range(0, oh, 64):
        od.line((0, gy, ow, gy), fill=(154, 128, 92), width=1)
    u.paste_fit(sheet, ov_bg, (c_right[0], c_right[1] + 465, c_right[2], c_right[3] - 18), nearest=True)
    draw.text((c_right[0], c_right[1] + 444), "a4_overlays_atlas.png (320x192, 64px cells)", fill=u.TEXT_ACCENT, font=f_lbl)
    draw.text((c_right[0], c_right[3] - 14), "Zero-padding nearest-filtered cells; shapes stay crisp without colour.", fill=u.TEXT_MUTED, font=f_sm)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Blockout A4 / Staged pack: captures/galleries/ga-wave2-blockout/a4/pack/")
    u.save_sheet(sheet, A4_OUT / "w2_a4_01_locked_style_and_atlases.png")

    # 4. Sheet 2: M25 Readability Across UI Scales & Resolutions
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Blockout / Batch A4 — M25 Acceptance Check",
        "Map & Radar Readability at 90% / 110% UI Scale & Target Resolutions",
        "Tests Task 1 (Route across ford), Task 2 (3 Fog states), and Task 3 (Waypoint vs Rally) across 1280x720, 1600x900, and 1920x810.",
    )
    configs = [
        ("1280x720 @ 90% UI Scale", 0.90, (700, 394), "Small viewport + compact labels; Waypoint pin vs Rally flag stay distinct"),
        ("1600x900 @ 100% Default", 1.00, (700, 394), "Baseline 16:9 viewport; explored route vs dotted unknown ground"),
        ("1920x810 Ultrawide @ 110% UI", 1.10, (720, 304), "21:9 aspect + enlarged legend/labels; Radar edge arrow clear"),
        ("1600x900 @ 110% + Fog Off Check", 1.10, (700, 394), "Full live knowledge mode (no shroud) + Reduced Motion static alert"),
    ]
    cw = (w - 84) // 2
    ch = (h - y0 - 54 - 16) // 2
    for idx, (ctitle, sc, dims, cdesc) in enumerate(configs):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 28)
        by = y0 + r * (ch + 16)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), ctitle, cdesc, accent=(idx == 1))
        mw, mh = dims
        mock = hide_a.resize((mw, mh), Image.Resampling.NEAREST).copy()
        md = ImageDraw.Draw(mock)
        # River + Ford + Hatching
        md.line([(20, mh - 50), (mw // 2, mh // 2 + 12), (mw - 60, 45)], fill=a4.INK_INDIGO[:3], width=18)
        for rx, ry in [(165, 95), (460, mh - 95)]:
            for k in range(-3, 4):
                md.line((rx + k * 14, ry - 10, rx + k * 14 - 8, ry + 14), fill=(54, 44, 34), width=2)
        # Explored route -> dotted unknown ground
        md.line([(135, mh - 105), (mw // 2, mh // 2 + 12), (mw // 2 + 90, mh // 2 - 12)], fill=a4.INK_YELLOW_OCHRE[:3], width=6)
        if idx != 3:
            # Unexplored shroud band on right
            md.line((mw // 2 + 100, 0, mw // 2 + 120, mh), fill=(134, 112, 82), width=2)
            for s in range(1, 7):
                px = int(mw // 2 + 95 + s * 28)
                py = int(mh // 2 - 12 - s * 14)
                md.ellipse((px - 4, py - 4, px + 4, py + 4), fill=a4.INK_RED_OCHRE[:3], outline=(34, 29, 24))
        else:
            md.line([(mw // 2 + 90, mh // 2 - 12), (mw - 110, 88)], fill=a4.INK_YELLOW_OCHRE[:3], width=6)
        mock = u.apply_psx_filter(mock, downscale=2, levels=16)
        md = ImageDraw.Draw(mock)

        isz = int(round(36 * sc))
        f_tag = u.load_font(max(10, int(round(12 * sc))), bold=True)
        for fn, key, pos, lbl in [
            (a4.draw_pictogram, "home_camp", (135, mh - 105), "Home"),
            (a4.draw_pictogram, "ford", (mw // 2, mh // 2 + 12), "Oak Ford"),
            (a4.draw_overlay_mark, "chieftain", (175, mh - 115), ""),
            (a4.draw_overlay_mark, "rally", (mw // 2 - 70, mh // 2 + 64), "Rally"),
            (a4.draw_overlay_mark, "waypoint", (mw - 110, 88), "Waypoint 720m"),
            (a4.draw_overlay_mark, "alert_static" if idx == 3 else "alert_anim", (mw // 2 + 65, mh - 70), "Raid"),
        ]:
            ic = fn(key, 128).resize((isz, isz), Image.Resampling.NEAREST)
            mock.paste(ic, (pos[0] - isz // 2, pos[1] - isz // 2), ic)
            if lbl:
                md.text((pos[0] - isz // 2, pos[1] + isz // 2 + 2), lbl, fill=(28, 23, 18), font=f_tag)

        # Mini corner Radar on Alt B vellum
        rad_r = int(42 * sc)
        rx0, ry0 = mw - rad_r * 2 - 14, mh - rad_r * 2 - 14
        mask = Image.new("L", (rad_r * 2, rad_r * 2), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, rad_r * 2, rad_r * 2), fill=255)
        rpatch = vellum_b.resize((rad_r * 2, rad_r * 2), Image.Resampling.NEAREST)
        mock.paste(rpatch, (rx0, ry0), mask)
        md.ellipse((rx0, ry0, rx0 + rad_r * 2, ry0 + rad_r * 2), outline=(186, 140, 66), width=3)
        asz = int(18 * sc)
        arr = a4.draw_overlay_mark("radar_arrow", 128).resize((asz, asz), Image.Resampling.NEAREST)
        mock.paste(arr, (rx0 + rad_r * 2 - 16, ry0 + 6), arr)

        u.paste_fit(sheet, mock, inner, nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Blockout A4 / Simulates M25 timed player tasks across UI scales & aspect ratios")
    u.save_sheet(sheet, A4_OUT / "w2_a4_02_scale_and_res_readability.png")


def _make_stamina_slices(pack: Path) -> tuple[Image.Image, Image.Image, Image.Image]:
    # Stamina A: Notched Leather Strap (280x26) — transparent interior so fill sits cleanly inside frame!
    fw, fh = 280, 26
    frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
    fd = ImageDraw.Draw(frame)
    fd.rectangle((0, 0, fw - 1, fh - 1), fill=None, outline=(156, 134, 98, 255), width=2)
    for nx in range(56, fw - 10, 56):
        fd.line((nx, 2, nx, fh - 3), fill=(20, 18, 16, 255), width=2)

    fill = Image.new("RGBA", (fw - 6, fh - 6), (206, 152, 54, 255))
    exh = Image.new("RGBA", (fw - 6, fh - 6), (176, 56, 42, 255))
    ed = ImageDraw.Draw(exh)
    for sx in range(-fh, fw, 12):
        ed.line((sx, fh - 6, sx + fh, 0), fill=(128, 36, 28, 255), width=3)

    frame.save(pack / "stamina_frame.png")
    fill.save(pack / "stamina_fill.png")
    exh.save(pack / "stamina_exhausted.png")
    return frame, fill, exh


def build_a8_pack_and_sheets() -> None:
    pack = A8_OUT / "pack"
    pack.mkdir(parents=True, exist_ok=True)

    # 1. Locked Style A Icon Atlases (64px & 32px)
    ic64, entries64 = _build_atlas(A8_ICONS, lambda k, s: a8._draw_icon(k, "flint", s), 96, 64, 5)
    ic32, entries32 = _build_atlas(A8_ICONS, lambda k, s: a8._draw_icon(k, "flint", s), 96, 32, 5)
    ic64.save(pack / "a8_combat_icons_style_a_64.png")
    ic32.save(pack / "a8_combat_icons_style_a_32.png")

    # 2. Stamina A slices
    frame, fill, exh = _make_stamina_slices(pack)

    # 3. 12 Wound Masks (64x64)
    wtypes = ["bruise", "cut", "puncture"]
    surfaces = ["skin", "fur", "scale", "hide"]
    mask_files = []
    for r, wt in enumerate(wtypes):
        for c, sf in enumerate(surfaces):
            mask, _ = a8._make_wound_mask(wt, sf, 10 + r * 31 + c * 17)
            fn = f"wound_{wt}_{sf}.png"
            mask.save(pack / fn)
            mask_files.append((wt, sf, fn, mask))

    # 4. VFX Sprite Strips (4 frames 64x64 = 256x64)
    def _build_smoke_strip(static=False):
        frames = 1 if static else 4
        strip = Image.new("RGBA", (frames * 64, 64), (0, 0, 0, 0))
        sd = ImageDraw.Draw(strip)
        for fi in range(frames):
            ox = fi * 64
            if static:
                sd.polygon([(ox + 28, 60), (ox + 24, 6), (ox + 40, 6), (ox + 36, 60)], fill=(214, 154, 62, 235), outline=(64, 44, 24, 255))
            else:
                for k in range(5):
                    ph = (k + fi * 0.45) % 5.0
                    py = int(56 - ph * 10)
                    px = ox + int(32 + math.sin(ph * 1.4 + fi) * (4 + ph))
                    rad = int(5 + ph * 1.3)
                    sd.ellipse((px - rad, py - rad, px + rad, py + rad), fill=(216 - int(ph * 10), 152 - int(ph * 8), 64, 215))
        return u.apply_psx_filter(strip, downscale=1, levels=12)

    def _build_shrine_strip(bone: bool):
        strip = Image.new("RGBA", (256, 64), (0, 0, 0, 0))
        sd = ImageDraw.Draw(strip)
        col = (232, 166, 56, 230) if bone else (212, 58, 36, 235)
        sp = (252, 224, 128, 255) if bone else (246, 156, 62, 255)
        for fi in range(4):
            ox = fi * 64
            rad = 10 + fi * 5
            sd.ellipse((ox + 32 - rad, 40 - rad // 2, ox + 32 + rad, 40 + rad // 2), outline=col, width=3)
            for k in range(5):
                px = ox + 18 + (k * 9 + fi * 5) % 28
                py = 46 - ((k * 11 + fi * 9) % 34)
                sd.rectangle((px, py, px + 3, py + 4), fill=sp)
        return u.apply_psx_filter(strip, downscale=1, levels=12)

    def _build_lava_strip():
        strip = Image.new("RGBA", (256, 64), (0, 0, 0, 0))
        sd = ImageDraw.Draw(strip)
        for fi in range(4):
            ox = fi * 64
            sd.rectangle((ox + 6, 46, ox + 58, 60), fill=(224, 82, 24, 220))
            sd.line((ox + 10, 52, ox + 54, 50), fill=(252, 206, 72, 255), width=2)
            for k in range(6):
                ex = ox + 10 + (k * 9 + fi * 4) % 44
                ey = 44 - ((k * 13 + fi * 10) % 36)
                sd.rectangle((ex, ey, ex + 3, ey + 3), fill=(252, 174, 54, 245))
        return u.apply_psx_filter(strip, downscale=1, levels=12)

    smoke_strip = _build_smoke_strip(static=False)
    smoke_static = _build_smoke_strip(static=True)
    shrine_bone = _build_shrine_strip(True)
    shrine_pagan = _build_shrine_strip(False)
    lava_strip = _build_lava_strip()

    smoke_strip.save(pack / "vfx_waypoint_smoke_strip.png")
    smoke_static.save(pack / "vfx_waypoint_smoke_static.png")
    shrine_bone.save(pack / "vfx_shrine_bone_strip.png")
    shrine_pagan.save(pack / "vfx_shrine_pagan_strip.png")
    lava_strip.save(pack / "vfx_lava_embers_strip.png")

    ui_manifest = {
        "icon_style": "Style A: Carved Flint & Bone Badges",
        "stamina_style": "Stamina A: Notched Leather Strap",
        "icons_64": {"atlas": "a8_combat_icons_style_a_64.png", "entries": entries64},
        "icons_32": {"atlas": "a8_combat_icons_style_a_32.png", "entries": entries32},
        "wound_masks": [fn for _, _, fn, _ in mask_files],
        "vfx_strips": ["vfx_waypoint_smoke_strip.png", "vfx_waypoint_smoke_static.png", "vfx_shrine_bone_strip.png", "vfx_shrine_pagan_strip.png", "vfx_lava_embers_strip.png"],
    }
    (pack / "a8_ui_manifest.json").write_text(json.dumps(ui_manifest, indent=2), encoding="utf-8")

    # 5. Sheet 1: Locked Style A Icons + Stamina A + In-Context HUD Mockup
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Blockout / Batch A8 — UI & HUD",
        "Locked Style A Combat Icons + Stamina A Notched Strap + In-Context HUD Mockup",
        "64px/32px Carved Flint & Bone atlas, Stamina A bar states, and overhead unit wound + popup readout over PSX terrain.",
    )
    f_lbl = u.load_font(12, bold=True)
    f_sm = u.load_font(11, bold=False)

    c_top = u.draw_card(draw, (28, y0, w - 28, y0 + 280), "Locked Style A Combat Icon Atlas (64px / 32px / Monochrome)", accent=True)
    iw = (c_top[2] - c_top[0] - 9 * 10) // 10
    labels = ["Blunt", "Slash", "Stab", "Head", "Torso", "Arms", "Legs", "Bleeding", "Limb", "Dazed"]
    for i, (k, lbl) in enumerate(zip(A8_ICONS, labels)):
        ix = c_top[0] + i * (iw + 10)
        ic_native = a8._draw_icon(k, "flint", 96)
        ic = ic_native.resize((64, 64), Image.Resampling.NEAREST)
        u.paste_fit(sheet, ic, (ix + 18, c_top[1], ix + 82, c_top[1] + 64), nearest=True)
        u.paste_fit(sheet, ic_native.resize((32, 32), Image.Resampling.NEAREST), (ix + 24, c_top[1] + 74, ix + 56, c_top[1] + 106), nearest=True)
        mono = u.to_monochrome_silhouette(ic_native, fg=(234, 224, 200), bg=(38, 42, 40)).resize((40, 40), Image.Resampling.NEAREST)
        u.paste_fit(sheet, mono, (ix + 64, c_top[1] + 72, ix + 104, c_top[1] + 112), nearest=True)
        draw.text((ix + 20, c_top[1] + 122), lbl, fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((ix + 16, c_top[1] + 142), "64 / 32 / Mono", fill=u.TEXT_MUTED, font=f_sm)

    # Bottom-left: Stamina A slices
    c_bl = u.draw_card(draw, (28, y0 + 296, 680, h - 42), "Stamina A: Notched Leather Strap Slices (9-Slice Ready)")
    for idx, (slbl, pct, is_exh) in enumerate([("Full (92%)", 0.92, False), ("Half (48%)", 0.48, False), ("Low Warning (18%)", 0.18, False), ("EXHAUSTED (Static Hatch)", 0.15, True)]):
        sy = c_bl[1] + idx * 96
        draw.text((c_bl[0], sy), slbl, fill=u.TEXT_ACCENT if is_exh else u.TEXT_PRIMARY, font=f_lbl)
        bar = Image.new("RGBA", (280, 26), (26, 24, 22, 240))
        src_fill = exh if is_exh else fill
        fw_p = max(4, int(274 * pct))
        bar.paste(src_fill.crop((0, 0, fw_p, 20)), (3, 3))
        bar.paste(frame, (0, 0), frame)
        u.paste_fit(sheet, bar, (c_bl[0], sy + 22, c_bl[0] + 420, sy + 62), nearest=True)

    # Bottom-right: In-Context HUD & Overhead Wound Mockup
    c_br = u.draw_card(draw, (700, y0 + 296, w - 28, h - 42), "In-Context Combat Readout (Chieftain HUD + Overhead Wound + Popup)")
    hud = Image.new("RGB", (820, 420), (88, 96, 72))
    hd = ImageDraw.Draw(hud)
    # PSX terrain backdrop
    hd.rectangle((0, 0, 820, 120), fill=(122, 138, 128))
    hd.polygon([(0, 120), (240, 68), (520, 96), (820, 58), (820, 140), (0, 140)], fill=(78, 84, 72))
    # Stylized enemy & ally silhouettes
    hd.rectangle((350, 175, 392, 275), fill=(72, 46, 36), outline=(28, 22, 18), width=3)
    hd.ellipse((358, 146, 384, 174), fill=(154, 96, 62), outline=(28, 22, 18), width=2)
    hud = u.apply_psx_filter(hud, downscale=3, levels=14)
    hd = ImageDraw.Draw(hud)

    # Overhead wound icons + damage popup (Blunt + Head + -18)
    w_ic = a8._draw_icon("wound_dazed", "flint", 96).resize((34, 34), Image.Resampling.NEAREST)
    b_ic = a8._draw_icon("dmg_blunt", "flint", 96).resize((28, 28), Image.Resampling.NEAREST)
    h_ic = a8._draw_icon("zone_head", "flint", 96).resize((28, 28), Image.Resampling.NEAREST)
    hud.paste(w_ic, (354, 106), w_ic)
    hud.paste(b_ic, (408, 146), b_ic)
    hud.paste(h_ic, (438, 146), h_ic)
    hd.text((470, 152), "-18", fill=(248, 214, 112), font=u.load_font(18, bold=True))

    # Bottom-left Chieftain readout (HP + Stamina A + Active Wound)
    hd.rectangle((16, 326, 360, 404), fill=(22, 26, 25), outline=(186, 140, 66), width=2)
    hd.text((28, 334), "CHIEFTAIN HP  92 / 110", fill=(238, 229, 208), font=f_lbl)
    hd.rectangle((28, 354, 280, 370), fill=(156, 46, 36), outline=(120, 106, 86))
    bar = Image.new("RGBA", (280, 26), (26, 24, 22, 240))
    bar.paste(fill.crop((0, 0, 180, 20)), (3, 3))
    bar.paste(frame, (0, 0), frame)
    hud.paste(bar.resize((252, 22), Image.Resampling.NEAREST), (28, 376), bar.resize((252, 22), Image.Resampling.NEAREST))
    bleed = a8._draw_icon("wound_bleed", "flint", 96).resize((44, 44), Image.Resampling.NEAREST)
    hud.paste(bleed, (302, 344), bleed)
    u.paste_fit(sheet, hud, c_br, nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Blockout A8 / Staged pack: captures/galleries/ga-wave2-blockout/a8/pack/")
    u.save_sheet(sheet, A8_OUT / "w2_a8_01_locked_ui_hud_blockout.png")

    # 6. Sheet 2: Production Mask Grid + VFX Sprite Strips
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Blockout / Batch A8 — Masks & VFX Strips",
        "12 Staged 64x64 Wound Masks & 4-Frame VFX Sprite Strips",
        "Individual nearest-filtered wound_*.png masks and horizontal VFX strips ready for Spike S5 shader & billboard integration.",
    )
    c_masks = u.draw_card(draw, (28, y0, w - 28, y0 + 430), "Wound Masks (Bruise / Cut / Puncture x Skin / Fur / Scale / Hide)")
    mw = (c_masks[2] - c_masks[0] - 3 * 16) // 4
    mh = (c_masks[3] - c_masks[1] - 2 * 12) // 3
    for idx, (wt, sf, fn, mask) in enumerate(mask_files):
        r, c = divmod(idx, 4)
        mx = c_masks[0] + c * (mw + 16)
        my = c_masks[1] + r * (mh + 12)
        bg = Image.new("RGB", (64, 64), (44, 48, 46))
        bg.paste(mask, (0, 0), mask)
        u.paste_fit(sheet, bg, (mx, my, mx + 92, my + 92), nearest=True)
        draw.text((mx + 104, my + 16), f"{wt.title()} / {sf.title()}", fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((mx + 104, my + 38), fn, fill=u.TEXT_MUTED, font=f_sm)

    c_vfx = u.draw_card(draw, (28, y0 + 446, w - 28, h - 42), "VFX Sprite Strips (256x64 4-Frame Strips + 64x64 Reduced Motion Static)")
    strips = [
        ("Waypoint Smoke (4-Frame)", "vfx_waypoint_smoke_strip.png", smoke_strip),
        ("Waypoint Smoke (Reduced Motion)", "vfx_waypoint_smoke_static.png", smoke_static),
        ("Bone Shrine Activation", "vfx_shrine_bone_strip.png", shrine_bone),
        ("Pagan Ritual Activation", "vfx_shrine_pagan_strip.png", shrine_pagan),
        ("Lava Embers & Crust", "vfx_lava_embers_strip.png", lava_strip),
    ]
    vh = (c_vfx[3] - c_vfx[1] - 4 * 8) // 5
    for idx, (vtitle, vfile, simg) in enumerate(strips):
        vy = c_vfx[1] + idx * (vh + 8)
        draw.text((c_vfx[0], vy + 12), vtitle, fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((c_vfx[0], vy + 30), vfile, fill=u.TEXT_MUTED, font=f_sm)
        bg = Image.new("RGB", simg.size, (34, 38, 36))
        bg.paste(simg, (0, 0), simg)
        u.paste_fit(sheet, bg, (c_vfx[0] + 340, vy, c_vfx[0] + 340 + simg.width * 1, vy + vh), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Blockout A8 / Waiting on Spike S5 UV/channel contract before final shader export")
    u.save_sheet(sheet, A8_OUT / "w2_a8_02_masks_and_vfx_strips.png")


def main() -> None:
    build_a4_pack_and_sheets()
    build_a8_pack_and_sheets()
    print(f"Wave 2 A4 & A8 blockout packs + sheets written to {W2_ROOT}")


if __name__ == "__main__":
    main()
