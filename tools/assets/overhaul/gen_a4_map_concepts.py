"""Generate Batch A4 Map Art concept sheets (hide bases, brushes, pictograms, overlays, mockups)."""

from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import psx_art_utils as u

OUT_DIR = u.GALLERY_ROOT / "a4"

# Ochre / charcoal / hide palette
INK_CHARCOAL = (34, 29, 24, 255)
INK_SOOT = (22, 19, 17, 255)
INK_RED_OCHRE = (158, 56, 36, 255)
INK_YELLOW_OCHRE = (196, 138, 48, 255)
INK_CHALK = (232, 220, 196, 255)
INK_INDIGO = (52, 74, 86, 255)
INK_TEAL = (48, 92, 84, 255)
INK_CRIMSON = (182, 42, 34, 255)
INK_EMBER = (222, 114, 38, 255)


def make_hide_tile(base_rgb: tuple[int, int, int], grain_amp: float, stain_rgb: tuple[int, int, int], seed: int, size: int = 256) -> Image.Image:
    n_low = u.fbm_tile(size, base_cells=6, octaves=4, seed=seed)
    n_fine = u.fbm_tile(size, base_cells=24, octaves=3, seed=seed + 91)
    # Subtle fibrous streaks
    streaks = u.value_noise_tile(size, 16, seed + 177) * 0.5 + u.value_noise_tile(size, 32, seed + 211) * 0.5

    arr = np.zeros((size, size, 3), dtype=np.float32)
    for c in range(3):
        base = float(base_rgb[c])
        stain = float(stain_rgb[c])
        mix = np.clip((n_low - 0.45) * 1.4, 0.0, 1.0)
        val = base * (1.0 - mix * 0.35) + stain * (mix * 0.35)
        val += (n_fine - 0.5) * grain_amp + (streaks - 0.5) * (grain_amp * 0.55)
        arr[..., c] = np.clip(val, 0.0, 255.0)
    return Image.fromarray(arr.astype(np.uint8), mode="RGB")


def hide_alternatives() -> list[tuple[str, str, Image.Image]]:
    return [
        ("Alt A: Sun-Cured Elk Hide", "Warm golden buff, balanced mid-value for charcoal & ochre", make_hide_tile((208, 182, 138), 28.0, (176, 140, 94), 11)),
        ("Alt B: Smoked Hearth Vellum", "Deeper umber-tan with smoky edge mottling; high chalk contrast", make_hide_tile((172, 144, 106), 32.0, (124, 94, 64), 29)),
        ("Alt C: Chalk-Scraped Parchment", "Pale bone-hide for maximum dark-line readability at 90% UI scale", make_hide_tile((222, 206, 174), 22.0, (192, 172, 134), 47)),
        ("Alt D: Red-Ochre Rubbed Skin", "Warm terracotta-washed leather with strong tribal identity", make_hide_tile((192, 148, 112), 30.0, (156, 94, 64), 73)),
    ]


def build_sheet_01_hide_bases() -> None:
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A4 / Map Art Concept 01",
        "Hide & Parchment Base Texture Alternatives",
        "Seamless 256x256 tiles tested across 2x2 wrap, PSX ordered dithering, and ochre/charcoal ink contrast.",
    )
    alts = hide_alternatives()
    cols = 2
    cw = (w - 84) // cols
    ch = (h - y0 - 64) // 2
    f_lbl = u.load_font(12, bold=True)
    f_ink = u.load_font(13, bold=True)

    for idx, (name, desc, tile) in enumerate(alts):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + 28)
        by = y0 + r * (ch + 20)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), name, desc, accent=(idx == 0))
        ix0, iy0, ix1, iy1 = inner

        # Left: 2x2 tiled wrap check
        tiled = Image.new("RGB", (256, 256))
        half = tile.resize((128, 128), Image.Resampling.NEAREST)
        for ty in (0, 128):
            for tx in (0, 128):
                tiled.paste(half, (tx, ty))
        t_box = (ix0, iy0 + 20, ix0 + 230, iy0 + 250)
        u.paste_fit(sheet, tiled, t_box, nearest=True)
        draw.text((ix0, iy0), "2x2 Seamless Wrap Check", fill=u.TEXT_MUTED, font=f_lbl)

        # Middle: PSX dithered swatch
        psx = u.apply_psx_filter(tile, downscale=3, levels=12)
        p_box = (ix0 + 244, iy0 + 20, ix0 + 474, iy0 + 250)
        u.paste_fit(sheet, psx, p_box, nearest=True)
        draw.text((ix0 + 244, iy0), "PSX Ordered Dither (4x4 Bayer)", fill=u.TEXT_MUTED, font=f_lbl)

        # Right: Ink contrast sample
        ink_sample = psx.resize((220, 230), Image.Resampling.NEAREST)
        idraw = ImageDraw.Draw(ink_sample)
        idraw.line((18, 36, 200, 36), fill=(34, 29, 24), width=4)
        idraw.line((18, 66, 200, 66), fill=(158, 56, 36), width=4)
        idraw.line((18, 96, 200, 96), fill=(196, 138, 48), width=4)
        idraw.line((18, 126, 200, 126), fill=(52, 74, 86), width=4)
        idraw.polygon([(60, 185), (90, 145), (120, 185)], fill=(34, 29, 24))
        idraw.polygon([(140, 148), (185, 148), (162, 188)], outline=(158, 56, 36), width=3)
        idraw.text((22, 14), "Charcoal / Ochre / Water", fill=(34, 29, 24), font=f_ink)
        c_box = (ix0 + 488, iy0 + 20, ix1, iy0 + 250)
        u.paste_fit(sheet, ink_sample, c_box, nearest=True)
        draw.text((ix0 + 488, iy0), "Ink Contrast & Label Test", fill=u.TEXT_MUTED, font=f_lbl)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A4 Concept / Compare Alt A-D for default World Map & Radar hide canvas")
    u.save_sheet(sheet, OUT_DIR / "a4_01_hide_bases.png")


def _draw_slope_hatching_sample(style: str, base_hide: Image.Image) -> Image.Image:
    canvas = base_hide.resize((340, 210), Image.Resampling.NEAREST).copy()
    d = ImageDraw.Draw(canvas)
    # Draw ridge spine
    ridge_pts = [(40, 165), (110, 115), (175, 72), (240, 108), (305, 145)]
    if style == "hachures":
        for i in range(len(ridge_pts) - 1):
            p0, p1 = ridge_pts[i], ridge_pts[i + 1]
            for s in range(7):
                t = s / 7.0
                cx = p0[0] + (p1[0] - p0[0]) * t
                cy = p0[1] + (p1[1] - p0[1]) * t
                d.line((cx, cy, cx - 14, cy + 28), fill=(52, 43, 35), width=2)
                d.line((cx, cy, cx + 12, cy - 22), fill=(68, 57, 46), width=2)
        d.line(ridge_pts, fill=(34, 29, 24), width=4)
    elif style == "crosshatch":
        for band in range(3):
            off = band * 18
            pts_up = [(x, y - off - 8) for x, y in ridge_pts]
            pts_dn = [(x, y + off + 8) for x, y in ridge_pts]
            d.line(pts_up, fill=(92, 74, 54), width=1)
            d.line(pts_dn, fill=(68, 54, 42), width=2)
        for x in range(52, 290, 12):
            mid_y = int(115 - 38 * math.exp(-((x - 175) / 70.0) ** 2))
            d.line((x - 10, mid_y + 18, x + 10, mid_y - 14), fill=(48, 39, 31), width=2)
            d.line((x - 8, mid_y - 12, x + 8, mid_y + 20), fill=(78, 63, 49), width=1)
        d.line(ridge_pts, fill=(34, 29, 24), width=3)
    else:  # stepped contour rim-hatch
        for step_i, (off, col, w) in enumerate([(44, (148, 118, 82), 2), (28, (112, 86, 58), 2), (14, (74, 56, 40), 3)]):
            pts = [(x, y + off * 0.45) for x, y in ridge_pts]
            d.line(pts, fill=col, width=w)
            for k in range(0, len(pts) - 1):
                for s in range(4):
                    t = (s + 0.5) / 4.0
                    px = pts[k][0] + (pts[k + 1][0] - pts[k][0]) * t
                    py = pts[k][1] + (pts[k + 1][1] - pts[k][1]) * t
                    d.line((px, py, px, py + 8 + step_i * 2), fill=col, width=2)
        d.line(ridge_pts, fill=(34, 29, 24), width=4)
    return u.apply_psx_filter(canvas, downscale=2, levels=14)


def _draw_cliff_water_sample(style: str, base_hide: Image.Image) -> Image.Image:
    canvas = base_hide.resize((340, 210), Image.Resampling.NEAREST).copy()
    d = ImageDraw.Draw(canvas)
    # Upper cliff + lower river/lake
    cliff_line = [(20, 62), (90, 54), (165, 68), (245, 50), (320, 64)]
    water_poly = [(0, 128), (95, 118), (185, 134), (275, 122), (340, 126), (340, 210), (0, 210)]

    if style == "indigo_drybrush":
        d.polygon(water_poly, fill=(68, 92, 102))
        d.polygon([(0, 148), (105, 140), (195, 152), (340, 146), (340, 210), (0, 210)], fill=(48, 68, 78))
        for y in (138, 162, 186):
            for x in range(18, 320, 44):
                d.arc((x, y, x + 28, y + 10), 190, 350, fill=(146, 174, 180), width=2)
        d.line(cliff_line, fill=(34, 29, 24), width=4)
        for x in range(32, 312, 18):
            d.polygon([(x, 60), (x + 12, 60), (x + 6, 86)], fill=(48, 39, 32))
    elif style == "teal_stipple":
        d.polygon(water_poly, fill=(84, 118, 112))
        d.polygon([(0, 152), (120, 146), (220, 158), (340, 150), (340, 210), (0, 210)], fill=(52, 82, 78))
        rng = np.random.default_rng(77)
        for _ in range(120):
            sx, sy = int(rng.integers(10, 330)), int(rng.integers(126, 204))
            col = (164, 188, 174) if sy < 152 else (36, 58, 56)
            d.rectangle((sx, sy, sx + 3, sy + 2), fill=col)
        d.line(cliff_line, fill=(34, 29, 24), width=4)
        for x in range(28, 315, 22):
            d.line((x, 62, x - 4, 88), fill=(34, 29, 24), width=3)
            d.line((x + 8, 62, x + 6, 80), fill=(96, 52, 36), width=2)
    else:  # monochrome ochre-charcoal woodcut
        d.polygon(water_poly, fill=(154, 134, 102))
        d.line([(0, 128), (95, 118), (185, 134), (275, 122), (340, 126)], fill=(34, 29, 24), width=3)
        for row, y in enumerate(range(136, 206, 12)):
            pts = [(x, y + int(4 * math.sin(x * 0.08 + row))) for x in range(8, 334, 14)]
            d.line(pts, fill=(44, 37, 30), width=2)
        d.line(cliff_line, fill=(34, 29, 24), width=4)
        for x in range(26, 316, 15):
            d.line((x, 60, x + 2, 92), fill=(34, 29, 24), width=3)
    return u.apply_psx_filter(canvas, downscale=2, levels=14)


def build_sheet_02_brushes_terrain() -> None:
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A4 / Map Art Concept 02",
        "Ochre & Charcoal Brushes, Slope Hatching, Cliff & Water Styles",
        "Brush palette + 3 slope-hatching alternatives + 3 cliff/water rendering styles on Sun-Cured Elk Hide.",
    )
    hide = hide_alternatives()[0][2]

    # Top row: brush swatches
    brush_box = u.draw_card(draw, (28, y0, w - 28, y0 + 180), "Ochre, Charcoal & Chalk Brush Set", "Dry-brush pigment strokes tested on hide grain.")
    bx0, by0, bx1, by1 = brush_box
    brushes = [
        ("Charcoal Stick", INK_CHARCOAL[:3], "Primary ridges, borders, outlines"),
        ("Red Ochre", INK_RED_OCHRE[:3], "Shrines, hostiles, sacred markers"),
        ("Yellow Ochre", INK_YELLOW_OCHRE[:3], "Waypoints, trails, warm accents"),
        ("Bone Chalk", INK_CHALK[:3], "High-peak highlights & cliff rims"),
        ("Soot Wash", (76, 64, 52), "Last-known fog tint & shadows"),
        ("River Indigo", INK_INDIGO[:3], "Deep water & ford contrast"),
    ]
    sw = (bx1 - bx0 - 50) // len(brushes)
    f_b = u.load_font(13, bold=True)
    f_s = u.load_font(11, bold=False)
    for i, (bname, col, role) in enumerate(brushes):
        sx = bx0 + i * (sw + 10)
        swatch = hide.resize((sw, 76), Image.Resampling.NEAREST).copy()
        sd = ImageDraw.Draw(swatch)
        for k in range(5):
            yy = 14 + k * 11
            sd.line((12, yy, sw - 14, yy + (k % 2) * 3 - 1), fill=col, width=5 - (k % 2))
        swatch = u.apply_psx_filter(swatch, downscale=2, levels=12)
        sheet.paste(swatch, (sx, by0))
        draw.text((sx, by0 + 82), bname, fill=u.TEXT_PRIMARY, font=f_b)
        draw.text((sx, by0 + 100), role[:28], fill=u.TEXT_MUTED, font=f_s)

    # Middle row: 3 slope hatching styles
    ry = y0 + 196
    cw = (w - 84 - 28) // 3
    hatches = [
        ("Hatch A: Classic Contour Hachures", "Directional ticks downslope from ridge crest", "hachures"),
        ("Hatch B: Cross-Hatched Ridges", "Steepness encoded by cross-stroke density", "crosshatch"),
        ("Hatch C: Stepped Contour Rim-Hatch", "Terraced bands showing elevation steps", "stepped"),
    ]
    for i, (t, sub, key) in enumerate(hatches):
        cx = 28 + i * (cw + 28)
        inner = u.draw_card(draw, (cx, ry, cx + cw, ry + 280), t, sub, accent=(i == 0))
        u.paste_fit(sheet, _draw_slope_hatching_sample(key, hide), inner, nearest=True)

    # Bottom row: 3 cliff + water styles
    wy = ry + 296
    waters = [
        ("Water & Cliff A: Dry-Brush Indigo", "Slate-indigo water + crisp cliff teeth", "indigo_drybrush"),
        ("Water & Cliff B: Teal-Soot Stipple", "Shallow/deep value split + ochre rim", "teal_stipple"),
        ("Water & Cliff C: Pure Ochre Woodcut", "Zero blue pigment; pure hide-and-ink style", "woodcut"),
    ]
    for i, (t, sub, key) in enumerate(waters):
        cx = 28 + i * (cw + 28)
        inner = u.draw_card(draw, (cx, wy, cx + cw, h - 42), t, sub, accent=(i == 0))
        u.paste_fit(sheet, _draw_cliff_water_sample(key, hide), inner, nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A4 Concept / All samples quantized with PSX 4x4 Bayer dithering")
    u.save_sheet(sheet, OUT_DIR / "a4_02_brushes_terrain.png")


# --- Pictogram Drawer (128x128 RGBA) ---
def _new_icon(size: int = 128) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img)


def draw_pictogram(kind: str, size: int = 128) -> Image.Image:
    img, d = _new_icon(size)
    c = size // 2
    ink = INK_CHARCOAL
    ochre = INK_RED_OCHRE
    gold = INK_YELLOW_OCHRE
    chalk = INK_CHALK
    water = INK_INDIGO

    if kind == "ford":
        # Two banks + stepping stones + ripple chevrons
        d.rectangle((14, 24, 34, 104), fill=ink)
        d.rectangle((94, 24, 114, 104), fill=ink)
        for sx in (44, 64, 84):
            d.ellipse((sx - 8, c - 9, sx + 8, c + 9), fill=gold, outline=ink, width=3)
        d.line((38, 34, 90, 34), fill=water, width=5)
        d.line((38, 94, 90, 94), fill=water, width=5)
    elif kind == "pass":
        # Twin mountain walls with open saddle gap + path chevron
        d.polygon([(12, 106), (36, 28), (54, 106)], fill=ink)
        d.polygon([(74, 106), (92, 28), (116, 106)], fill=ink)
        d.polygon([(56, 86), (64, 48), (72, 86)], fill=ochre)
        d.line((64, 36, 64, 108), fill=gold, width=4)
    elif kind == "bone_cave":
        # Hollow horseshoe cave arch (transparent mouth) with prominent hanging tusks
        d.arc((18, 22, 110, 140), 180, 360, fill=ink, width=16)
        d.rectangle((20, 82, 34, 108), fill=ink)
        d.rectangle((94, 82, 108, 108), fill=ink)
        d.polygon([(40, 44), (48, 72), (56, 44)], fill=chalk, outline=ink, width=2)
        d.polygon([(88, 44), (80, 72), (72, 44)], fill=chalk, outline=ink, width=2)
    elif kind == "antler_beacon":
        # Cairn base + upright pole + branching antlers
        d.polygon([(42, 110), (52, 84), (76, 84), (86, 110)], fill=ink)
        d.rectangle((60, 42, 68, 86), fill=ink)
        d.line((64, 52, 34, 32), fill=ochre, width=6)
        d.line((44, 38, 36, 18), fill=ochre, width=5)
        d.line((52, 44, 48, 24), fill=ochre, width=5)
        d.line((64, 52, 94, 32), fill=ochre, width=6)
        d.line((84, 38, 92, 18), fill=ochre, width=5)
        d.line((76, 44, 80, 24), fill=ochre, width=5)
    elif kind == "obsidian_cache_active":
        # Faceted shard cluster with radiant glint
        d.polygon([(64, 18), (82, 54), (74, 102), (54, 102), (46, 54)], fill=ink)
        d.polygon([(34, 54), (48, 44), (54, 102), (32, 102)], fill=ink)
        d.polygon([(94, 54), (80, 44), (74, 102), (96, 102)], fill=ink)
        d.polygon([(64, 24), (72, 54), (64, 88), (56, 54)], fill=gold)
        d.line((64, 8, 64, 18), fill=ochre, width=4)
        d.line((36, 22, 44, 30), fill=ochre, width=4)
        d.line((92, 22, 84, 30), fill=ochre, width=4)
    elif kind == "obsidian_cache_spent":
        # Hollow cracked stone ring / open pit (clearly hollow/broken vs solid shard)
        d.arc((24, 48, 104, 108), 0, 360, fill=ink, width=8)
        d.polygon([(38, 96), (48, 72), (58, 96)], fill=ink)
        d.polygon([(72, 96), (82, 74), (92, 96)], fill=ink)
        d.line((30, 34, 98, 102), fill=ochre, width=5)
    elif kind == "home_camp":
        # Double-ring hearth + peaked lodge roof + flame crest
        d.ellipse((24, 72, 104, 112), outline=ink, width=6)
        d.polygon([(22, 74), (64, 24), (106, 74)], fill=ink)
        d.polygon([(46, 74), (64, 42), (82, 74)], fill=gold)
        d.line((64, 14, 64, 32), fill=ochre, width=5)
    elif kind == "rival_camp":
        # Palisade horns + pitched hut + war standard
        d.polygon([(20, 104), (30, 42), (44, 104)], fill=ink)
        d.polygon([(84, 104), (98, 42), (108, 104)], fill=ink)
        d.polygon([(36, 104), (64, 38), (92, 104)], fill=ochre)
        d.line((64, 16, 64, 44), fill=ink, width=5)
        d.polygon([(64, 16), (92, 24), (64, 34)], fill=ochre)
    elif kind == "outpost":
        # Square watch-frame + pitched supply awning + banner flag
        d.rectangle((30, 56, 98, 108), outline=ink, width=7)
        d.polygon([(22, 58), (64, 32), (106, 58)], fill=ink)
        d.rectangle((50, 74, 78, 108), fill=gold)
        d.line((92, 16, 92, 56), fill=ink, width=5)
        d.polygon([(92, 16), (114, 24), (92, 34)], fill=ochre)
    elif kind == "arena":
        # Circular pit wall + 4 corner braziers + crossed spears inside
        d.ellipse((18, 22, 110, 106), outline=ink, width=9)
        d.line((42, 42, 86, 86), fill=ochre, width=6)
        d.line((86, 42, 42, 86), fill=ochre, width=6)
        for bx, by in [(24, 28), (104, 28), (24, 100), (104, 100)]:
            d.ellipse((bx - 7, by - 7, bx + 7, by + 7), fill=gold, outline=ink, width=3)
    elif kind == "watchtower":
        # Tall tapered timber stilts + deck + top flame
        d.line((40, 110, 50, 44), fill=ink, width=7)
        d.line((88, 110, 78, 44), fill=ink, width=7)
        d.line((44, 82, 84, 82), fill=ink, width=5)
        d.rectangle((36, 36, 92, 48), fill=ink)
        d.polygon([(50, 36), (64, 12), (78, 36)], fill=ochre)
    elif kind == "shaman_shack":
        # Curved hide canopy + hanging spirit crescent/antler charm
        d.polygon([(20, 102), (40, 38), (88, 38), (108, 102)], fill=ink)
        d.arc((44, 54, 84, 94), 20, 300, fill=gold, width=6)
        d.line((64, 16, 64, 38), fill=ochre, width=5)
        d.ellipse((55, 16, 73, 30), fill=ochre)
    elif kind == "fish_weir":
        # Woven V-funnel stakes + basket trap + waves
        d.line((20, 36, 56, 84), fill=ink, width=6)
        d.line((108, 36, 72, 84), fill=ink, width=6)
        d.ellipse((46, 78, 82, 110), fill=gold, outline=ink, width=5)
        d.line((24, 24, 104, 24), fill=water, width=5)
    elif kind.startswith("bone_shrine_"):
        state = kind.split("_")[-1]
        # Horned skull/rib arch base
        d.polygon([(36, 108), (44, 60), (84, 60), (92, 108)], fill=ink)
        d.arc((24, 18, 104, 72), 160, 20, fill=ink, width=8)
        if state == "armed":
            d.ellipse((50, 32, 78, 60), fill=ochre, outline=ink, width=4)
            d.line((64, 10, 64, 26), fill=gold, width=5)
            d.line((38, 18, 46, 28), fill=gold, width=4)
            d.line((90, 18, 82, 28), fill=gold, width=4)
        elif state == "dormant":
            d.ellipse((52, 34, 76, 58), fill=gold, outline=ink, width=4)
            d.arc((40, 18, 88, 66), 200, 340, fill=ink, width=3)
        else:  # spent
            d.polygon([(40, 108), (48, 80), (80, 80), (88, 108)], fill=ink)
            d.line((28, 32, 100, 98), fill=ochre, width=6)
    elif kind.startswith("ritual_site_"):
        state = kind.split("_")[-1]
        # Three standing monoliths in a circle
        d.ellipse((20, 48, 108, 108), outline=ink, width=5)
        for rx, ry, rh in [(32, 74, 34), (64, 64, 42), (96, 74, 34)]:
            d.rectangle((rx - 8, ry - rh, rx + 8, ry), fill=ink)
        if state == "armed":
            d.polygon([(50, 74), (64, 18), (78, 74)], fill=ochre)
            d.polygon([(57, 74), (64, 36), (71, 74)], fill=gold)
        elif state == "dormant":
            d.ellipse((54, 68, 74, 88), fill=gold, outline=ink, width=3)
        else:
            d.line((28, 28, 100, 100), fill=ochre, width=6)
            d.line((100, 28, 28, 100), fill=ochre, width=6)
    elif kind == "apex_creature":
        # Fierce horned beast head/jaw silhouette with fang crown
        d.polygon([(20, 84), (36, 36), (64, 46), (92, 36), (108, 84), (82, 104), (46, 104)], fill=ink)
        d.polygon([(36, 36), (22, 14), (48, 32)], fill=ochre)
        d.polygon([(92, 36), (106, 14), (80, 32)], fill=ochre)
        d.ellipse((44, 58, 56, 70), fill=gold)
        d.ellipse((72, 58, 84, 70), fill=gold)
        d.polygon([(48, 84), (56, 104), (62, 84)], fill=chalk)
        d.polygon([(66, 84), (72, 104), (80, 84)], fill=chalk)
    elif kind == "volcano":
        d.polygon([(14, 108), (46, 36), (82, 36), (114, 108)], fill=ink)
        d.polygon([(48, 36), (64, 48), (80, 36), (72, 68), (56, 68)], fill=ochre)
        d.ellipse((50, 14, 78, 30), outline=ink, width=4)
    elif kind == "lake":
        d.polygon([(22, 54), (48, 34), (92, 38), (112, 64), (96, 94), (42, 96), (18, 76)], fill=water, outline=ink, width=5)
        d.arc((36, 54, 88, 76), 190, 350, fill=chalk, width=4)
    elif kind == "megalith":
        d.polygon([(30, 108), (36, 36), (52, 36), (56, 108)], fill=ink)
        d.polygon([(72, 108), (76, 36), (92, 36), (98, 108)], fill=ink)
        d.polygon([(22, 38), (30, 20), (98, 20), (106, 38)], fill=ochre, outline=ink, width=4)
    elif kind == "giant_bones":
        # Arching mammoth ribs spine
        d.line((20, 96, 108, 96), fill=ink, width=6)
        for rx, rh in [(32, 48), (52, 62), (74, 62), (94, 48)]:
            d.arc((rx - 12, 96 - rh, rx + 12, 96 + 10), 180, 360, fill=ink, width=7)
            d.arc((rx - 10, 96 - rh + 2, rx + 10, 96 + 8), 180, 360, fill=chalk, width=3)
    elif kind == "hot_spring":
        d.ellipse((18, 66, 110, 108), fill=water, outline=ink, width=5)
        for sx in (44, 64, 84):
            d.line((sx, 62, sx - 6, 44, sx + 6, 26), fill=ochre, width=5)
    elif kind == "petrified_tree":
        d.polygon([(48, 108), (54, 42), (74, 42), (80, 108)], fill=ink)
        d.line((60, 56, 30, 30), fill=ink, width=7)
        d.line((68, 52, 98, 28), fill=ink, width=7)
        d.line((64, 44, 64, 16), fill=ochre, width=6)
    elif kind == "waterfall":
        d.rectangle((20, 22, 54, 104), fill=ink)
        d.rectangle((54, 26, 90, 92), fill=water, outline=ink, width=4)
        for x in (62, 72, 82):
            d.line((x, 30, x, 88), fill=chalk, width=3)
        d.ellipse((40, 86, 108, 112), fill=water, outline=ink, width=4)
    elif kind == "tar_pit":
        d.ellipse((16, 56, 112, 106), fill=ink)
        d.ellipse((34, 42, 54, 62), fill=gold, outline=ink, width=4)
        d.ellipse((68, 32, 94, 58), fill=ink, outline=chalk, width=3)
    elif kind == "ochre_cliff":
        d.polygon([(16, 108), (28, 28), (74, 28), (94, 62), (112, 108)], fill=ochre, outline=ink, width=5)
        d.line((30, 52, 82, 52), fill=ink, width=4)
        d.line((24, 78, 98, 78), fill=ink, width=4)
    elif kind == "vista":
        # Eye/horizon peak with radiating sight rays
        d.polygon([(18, 98), (64, 52), (110, 98)], fill=ink)
        d.ellipse((46, 22, 82, 46), fill=gold, outline=ink, width=4)
        d.ellipse((59, 29, 69, 39), fill=ink)
        for ang in (-145, -115, -65, -35):
            r0, r1 = 22, 34
            rad = math.radians(ang)
            d.line((64 + math.cos(rad) * r0, 34 + math.sin(rad) * r0, 64 + math.cos(rad) * r1, 34 + math.sin(rad) * r1), fill=ochre, width=4)

    return img


def _render_pictogram_grid(sheet_file: str, kicker: str, title: str, subtitle: str, items: list[tuple[str, str]], cols: int) -> None:
    rows = math.ceil(len(items) / cols)
    w = 1600
    h = max(760, 140 + rows * 170 + 50)
    sheet, draw, y0 = u.make_sheet(w, h, kicker, title, subtitle)
    hide_bg = hide_alternatives()[0][2].resize((88, 88), Image.Resampling.NEAREST)
    cw = (w - 56 - (cols - 1) * 16) // cols
    ch = 154
    f_lbl = u.load_font(11, bold=False)

    for idx, (key, label) in enumerate(items):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 14)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), label)
        ix0, iy0, ix1, iy1 = inner

        icon = draw_pictogram(key, 128)
        # 1) Painted on hide
        painted = hide_bg.copy()
        painted.paste(icon.resize((88, 88), Image.Resampling.NEAREST), (0, 0), icon.resize((88, 88), Image.Resampling.NEAREST))
        u.paste_fit(sheet, painted, (ix0, iy0, ix0 + 88, iy0 + 88), nearest=True)
        draw.text((ix0 + 18, iy0 + 91), "Painted", fill=u.TEXT_MUTED, font=f_lbl)

        # 2) Pure monochrome silhouette
        mono = u.to_monochrome_silhouette(icon).resize((88, 88), Image.Resampling.NEAREST)
        u.paste_fit(sheet, mono, (ix0 + 98, iy0, ix0 + 186, iy0 + 88), nearest=True)
        draw.text((ix0 + 106, iy0 + 91), "No-Colour", fill=u.TEXT_MUTED, font=f_lbl)

        # 3) 20px tiny zoom check (pixel-accurate upscaled 2x for readability in gallery, labeled 20px)
        tiny = icon.resize((20, 20), Image.Resampling.NEAREST)
        tiny_bg = hide_bg.resize((20, 20), Image.Resampling.NEAREST).copy()
        tiny_bg.paste(tiny, (0, 0), tiny)
        u.paste_fit(sheet, tiny_bg.resize((44, 44), Image.Resampling.NEAREST), (ix0 + 204, iy0 + 18, ix0 + 248, iy0 + 62), nearest=True)
        draw.text((ix0 + 206, iy0 + 91), "20px", fill=u.TEXT_MUTED, font=f_lbl)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A4 Concept / Every mark verified in monochrome silhouette + 20px small-scale check")
    u.save_sheet(sheet, OUT_DIR / sheet_file)


def build_sheet_03_pictograms_core() -> None:
    core_items = [
        ("ford", "Ford Crossing"),
        ("pass", "Mountain Pass"),
        ("bone_cave", "Bone Cave"),
        ("antler_beacon", "Antler Beacon"),
        ("obsidian_cache_active", "Obsidian Cache (Active)"),
        ("obsidian_cache_spent", "Obsidian Cache (Spent)"),
        ("home_camp", "Home Camp"),
        ("rival_camp", "Rival Camp"),
        ("outpost", "Tribal Outpost"),
        ("arena", "Blood-Pit Arena"),
        ("watchtower", "Watchtower"),
        ("shaman_shack", "Shaman Shack"),
        ("fish_weir", "River Fish Weir"),
        ("bone_shrine_armed", "Bone Shrine (Armed)"),
        ("bone_shrine_dormant", "Bone Shrine (Dormant)"),
        ("bone_shrine_spent", "Bone Shrine (Spent)"),
        ("ritual_site_armed", "Ritual Site (Armed)"),
        ("ritual_site_dormant", "Ritual Site (Dormant)"),
        ("ritual_site_spent", "Ritual Site (Spent)"),
    ]
    _render_pictogram_grid(
        "a4_03_pictograms_core.png",
        "Batch A4 / Map Art Concept 03",
        "Core Map Pictograms: Crossings, Camps, Structures & Shrines",
        "Each pictogram shown Painted on Hide, Pure Monochrome Silhouette (shape-only test), and 20px map scale.",
        core_items,
        cols=5,
    )


def build_sheet_04_pictograms_landmarks() -> None:
    landmark_items = [
        ("apex_creature", "Apex Creature Lair"),
        ("volcano", "Volcano"),
        ("lake", "Lake / Basin"),
        ("megalith", "Megalith"),
        ("giant_bones", "Giant Bones"),
        ("hot_spring", "Hot Spring"),
        ("petrified_tree", "Petrified Tree"),
        ("waterfall", "Waterfall"),
        ("tar_pit", "Tar Pit"),
        ("ochre_cliff", "Ochre Cliff"),
        ("vista", "Vista Lookout"),
    ]
    _render_pictogram_grid(
        "a4_04_pictograms_landmarks.png",
        "Batch A4 / Map Art Concept 04",
        "World Feature & Landmark Category Pictograms",
        "Natural features and all 8 landmark categories tested in Painted, Monochrome Silhouette, and 20px scale.",
        landmark_items,
        cols=4,
    )


def draw_overlay_mark(kind: str, size: int = 128) -> Image.Image:
    img, d = _new_icon(size)
    ink = INK_CHARCOAL
    ochre = INK_RED_OCHRE
    gold = INK_YELLOW_OCHRE
    chalk = INK_CHALK

    if kind == "chieftain":
        # Distinct horned-diamond crest with thick collar ring
        d.ellipse((24, 24, 104, 104), outline=ink, width=6)
        d.polygon([(64, 14), (96, 64), (64, 114), (32, 64)], fill=gold, outline=ink, width=5)
        d.polygon([(48, 42), (34, 16), (58, 34)], fill=ochre, outline=ink, width=3)
        d.polygon([(80, 42), (94, 16), (70, 34)], fill=ochre, outline=ink, width=3)
    elif kind == "waypoint":
        # Tall vertical beacon pin with hollow ring base ("where I'm going")
        d.ellipse((38, 84, 90, 112), outline=ink, width=6)
        d.polygon([(64, 16), (82, 56), (64, 96), (46, 56)], fill=gold, outline=ink, width=5)
        d.ellipse((57, 46, 71, 60), fill=ink)
    elif kind == "rally":
        # Broad triangular war-banner with cross-bar ("where warband goes")
        d.line((34, 18, 34, 112), fill=ink, width=7)
        d.polygon([(34, 22), (108, 46), (34, 72)], fill=ochre, outline=ink, width=5)
        d.ellipse((24, 98, 44, 114), fill=ink)
    elif kind == "sq_spearman":
        d.ellipse((22, 22, 106, 106), fill=gold, outline=ink, width=6)
        d.line((64, 92, 64, 34), fill=ink, width=6)
        d.polygon([(64, 24), (52, 46), (76, 46)], fill=ink)
    elif kind == "sq_knife":
        d.ellipse((22, 22, 106, 106), fill=gold, outline=ink, width=6)
        d.line((42, 86, 86, 42), fill=ink, width=7)
        d.line((86, 86, 42, 42), fill=ink, width=7)
    elif kind == "sq_archer":
        d.ellipse((22, 22, 106, 106), fill=gold, outline=ink, width=6)
        d.arc((36, 30, 88, 98), 270, 90, fill=ink, width=6)
        d.line((62, 32, 62, 96), fill=ink, width=3)
        d.line((40, 64, 94, 64), fill=ink, width=5)
    elif kind == "sq_brute":
        d.ellipse((22, 22, 106, 106), fill=gold, outline=ink, width=6)
        d.line((42, 86, 76, 52), fill=ink, width=7)
        d.rectangle((66, 34, 94, 62), fill=ink)
    elif kind == "sq_javelineer":
        d.ellipse((22, 22, 106, 106), fill=gold, outline=ink, width=6)
        for off in (-14, 0, 14):
            d.line((44 + off, 86, 80 + off, 40), fill=ink, width=5)
            d.polygon([(82 + off, 36), (70 + off, 44), (80 + off, 52)], fill=ink)
    elif kind == "sq_mixed":
        d.ellipse((22, 22, 106, 106), fill=gold, outline=ink, width=6)
        d.polygon([(64, 34), (92, 64), (64, 94), (36, 64)], outline=ink, width=5)
        d.ellipse((56, 56, 72, 72), fill=ink)
    elif kind == "hostile_group":
        # Spiked diamond + crisp directional heading arrow
        d.polygon([(64, 24), (98, 64), (64, 104), (30, 64)], fill=ochre, outline=ink, width=5)
        d.polygon([(64, 6), (78, 26), (50, 26)], fill=ink)
        d.line((48, 52, 80, 76), fill=chalk, width=5)
        d.line((80, 52, 48, 76), fill=chalk, width=5)
    elif kind == "alert_anim":
        d.ellipse((14, 14, 114, 114), outline=ochre, width=5)
        d.ellipse((26, 26, 102, 102), outline=gold, width=4)
        d.polygon([(64, 30), (96, 92), (32, 92)], fill=ochre, outline=ink, width=5)
        d.rectangle((60, 48, 68, 72), fill=chalk)
        d.ellipse((59, 76, 69, 86), fill=chalk)
    elif kind == "alert_static":
        # Reduced Motion solid ring + text badge "! RAID"
        d.ellipse((16, 16, 112, 112), outline=ink, width=8)
        d.polygon([(64, 26), (94, 82), (34, 82)], fill=ochre, outline=ink, width=5)
        d.rectangle((60, 42, 68, 64), fill=chalk)
        d.ellipse((59, 67, 69, 75), fill=chalk)
        d.rectangle((22, 86, 106, 112), fill=ink)
        f = u.load_font(16, bold=True)
        d.text((38, 90), "ALERT", fill=chalk, font=f)
    elif kind == "route_lines":
        # Solid explored route + dotted straight unknown-ground stretch
        d.line((12, 86, 42, 62, 68, 70), fill=gold, width=8)
        d.line((12, 86, 42, 62, 68, 70), fill=ink, width=3)
        for sx in range(74, 118, 12):
            d.ellipse((sx, 48, sx + 6, 54), fill=ochre, outline=ink, width=2)
    elif kind == "radar_arrow":
        d.polygon([(64, 14), (104, 104), (64, 82), (24, 104)], fill=gold, outline=ink, width=6)

    return img


def build_sheet_05_overlays() -> None:
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A4 / Map Art Concept 05",
        "Functional Map Overlays, Squad Tokens & Radar Marks",
        "Shape-distinct markers (Chieftain, Waypoint vs Rally, 5 Squad Classes + Mixed, Hostile Heading, Alerts, Routes, Radar Edge Arrow).",
    )
    hide_bg = hide_alternatives()[0][2].resize((92, 92), Image.Resampling.NEAREST)
    items = [
        ("chieftain", "Chieftain"),
        ("waypoint", "Waypoint (Personal)"),
        ("rally", "Rally (Warband)"),
        ("sq_spearman", "Squad: Spearman"),
        ("sq_knife", "Squad: Knife-Raider"),
        ("sq_archer", "Squad: Archer"),
        ("sq_brute", "Squad: Club Brute"),
        ("sq_javelineer", "Squad: Javelineer"),
        ("sq_mixed", "Squad: Mixed"),
        ("hostile_group", "Hostile Group + Heading"),
        ("alert_anim", "Alert (Pulse)"),
        ("alert_static", "Alert (Reduced Motion)"),
        ("route_lines", "Explored + Unknown Route"),
        ("radar_arrow", "Radar Edge Arrow"),
    ]
    cols = 5
    cw = (w - 56 - (cols - 1) * 16) // cols
    ch = 164
    f_lbl = u.load_font(11, bold=False)
    for idx, (key, label) in enumerate(items):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 14)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), label, accent=(key in ("waypoint", "rally")))
        ix0, iy0, _, _ = inner
        icon = draw_overlay_mark(key, 128)
        painted = hide_bg.copy()
        ir = icon.resize((92, 92), Image.Resampling.NEAREST)
        painted.paste(ir, (0, 0), ir)
        u.paste_fit(sheet, painted, (ix0 + 12, iy0, ix0 + 104, iy0 + 92), nearest=True)
        draw.text((ix0 + 30, iy0 + 96), "On Hide", fill=u.TEXT_MUTED, font=f_lbl)

        mono = u.to_monochrome_silhouette(icon).resize((92, 92), Image.Resampling.NEAREST)
        u.paste_fit(sheet, mono, (ix0 + 126, iy0, ix0 + 218, iy0 + 92), nearest=True)
        draw.text((ix0 + 136, iy0 + 96), "Shape-Only", fill=u.TEXT_MUTED, font=f_lbl)

    # Extra comparison callout in remaining 15th slot
    bx = 28 + 4 * (cw + 16)
    by = y0 + 2 * (ch + 14)
    cbox = u.draw_card(draw, (bx, by, bx + cw, by + ch), "Waypoint vs Rally Rule", "M4 Acceptance Check", accent=True)
    f_note = u.load_font(12, bold=False)
    draw.text((cbox[0], cbox[1] + 6), "- Waypoint: Vertical diamond pin", fill=u.TEXT_PRIMARY, font=f_note)
    draw.text((cbox[0], cbox[1] + 28), "  + hollow ground ring (Gold).", fill=u.TEXT_MUTED, font=f_note)
    draw.text((cbox[0], cbox[1] + 54), "- Rally: Broad triangular flag", fill=u.TEXT_PRIMARY, font=f_note)
    draw.text((cbox[0], cbox[1] + 76), "  on upright staff (Red Ochre).", fill=u.TEXT_MUTED, font=f_note)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A4 Concept / Waypoint, Rally & Squad tokens stay distinct without colour")
    u.save_sheet(sheet, OUT_DIR / "a4_05_overlays_and_radar.png")


def _draw_mockup_valley(hide: Image.Image) -> Image.Image:
    w, h = 720, 420
    canvas = hide.resize((w, h), Image.Resampling.NEAREST).copy()
    d = ImageDraw.Draw(canvas)
    f_reg = u.load_font(15, bold=True)
    f_sub = u.load_font(12, bold=False)

    d.polygon([(170, 0), (540, 0), (565, 220), (510, 420), (150, 420), (130, 210)], outline=(145, 118, 82), width=2)
    d.line([(20, 320), (180, 280), (350, 250), (500, 175), (620, 110)], fill=INK_INDIGO[:3], width=16)
    for rx, ry in [(260, 110), (430, 310), (210, 190)]:
        for k in range(-3, 4):
            d.line((rx + k * 14, ry - 12, rx + k * 14 - 8, ry + 14), fill=(54, 44, 34), width=2)
    d.rectangle((430, 25, 555, 130), outline=(94, 78, 58), width=2)

    canvas = u.apply_psx_filter(canvas, downscale=2, levels=16)
    d = ImageDraw.Draw(canvas)

    rival = draw_pictogram("rival_camp", 44)
    rival_dim = rival.copy()
    arr = np.array(rival_dim)
    arr[..., 3] = (arr[..., 3] * 0.55).astype(np.uint8)
    rival_dim = Image.fromarray(arr, mode="RGBA")
    canvas.paste(rival_dim, (465, 48), rival_dim)
    d.text((438, 96), "Sun-Stalkers (Day 4)", fill=(64, 52, 40), font=f_sub)

    for key, pos, lbl in [
        ("home_camp", (335, 210), "Home Valley"),
        ("ford", (352, 232), "Oak Ford"),
        ("bone_shrine_armed", (250, 135), "Bone Shrine"),
        ("megalith", (430, 275), "Standing Stones"),
    ]:
        ic = draw_pictogram(key, 38)
        canvas.paste(ic, (pos[0] - 19, pos[1] - 19), ic)
        d.text((pos[0] - 32, pos[1] + 20), lbl, fill=(28, 23, 18), font=f_sub)

    ch = draw_overlay_mark("chieftain", 34)
    canvas.paste(ch, (300, 195), ch)
    d.text((22, 32), "UNEXPLORED (Blank Hide)", fill=(78, 64, 48), font=f_sub)
    d.text((575, 368), "UNEXPLORED", fill=(78, 64, 48), font=f_sub)
    d.text((230, 12), "VALLEY ZOOM (Alt A Hide)", fill=(28, 23, 18), font=f_reg)
    return canvas


def _draw_mockup_district(hide: Image.Image) -> Image.Image:
    w, h = 720, 420
    canvas = hide.resize((w, h), Image.Resampling.NEAREST).copy()
    d = ImageDraw.Draw(canvas)
    f_reg = u.load_font(15, bold=True)
    f_sub = u.load_font(12, bold=False)

    d.line([(60, 390), (240, 290), (380, 210), (540, 90)], fill=INK_INDIGO[:3], width=22)
    for x in range(470, 670, 18):
        d.line((x, 220, x - 6, 252), fill=(34, 29, 24), width=3)

    explored_pts = [(140, 310), (260, 260), (320, 236), (420, 232)]
    d.line(explored_pts, fill=INK_YELLOW_OCHRE[:3], width=7)
    d.line(explored_pts, fill=(34, 29, 24), width=2)
    for t in range(1, 10):
        px = int(420 + (600 - 420) * (t / 10.0))
        py = int(232 + (140 - 232) * (t / 10.0))
        d.ellipse((px - 4, py - 4, px + 4, py + 4), fill=INK_RED_OCHRE[:3], outline=(34, 29, 24), width=2)

    canvas = u.apply_psx_filter(canvas, downscale=2, levels=16)
    d = ImageDraw.Draw(canvas)
    d.text((462, 198), "Unknown Ground (1m 40s)", fill=(120, 40, 28), font=f_sub)

    for fn, key, pos, lbl in [
        (draw_pictogram, "ford", (320, 236), "Stone Ford"),
        (draw_pictogram, "outpost", (140, 310), "Timber Outpost"),
        (draw_pictogram, "ritual_site_dormant", (220, 130), "Ritual Site (Dormant)"),
        (draw_overlay_mark, "waypoint", (605, 136), "Waypoint (680m)"),
        (draw_overlay_mark, "rally", (360, 315), "Rally: Spearmen"),
        (draw_overlay_mark, "sq_spearman", (280, 290), ""),
        (draw_overlay_mark, "hostile_group", (450, 325), "Raiders"),
    ]:
        ic = fn(key, 42)
        canvas.paste(ic, (pos[0] - 21, pos[1] - 21), ic)
        if lbl:
            d.text((pos[0] - 34, pos[1] + 22), lbl, fill=(28, 23, 18), font=f_sub)

    d.text((20, 12), "DISTRICT ZOOM (Route + Rally + Shrines)", fill=(28, 23, 18), font=f_reg)
    return canvas


def _draw_mockup_close_and_radar(hide_a: Image.Image, hide_b: Image.Image) -> tuple[Image.Image, Image.Image]:
    w, h = 720, 420
    close = hide_a.resize((w, h), Image.Resampling.NEAREST).copy()
    d = ImageDraw.Draw(close)
    f_reg = u.load_font(15, bold=True)
    f_sub = u.load_font(12, bold=False)

    d.rectangle((190, 110, 500, 320), outline=(34, 29, 24), width=6)
    for bx, by, bw, bh, _ in [
        (315, 185, 50, 50, "Hearth"),
        (225, 135, 56, 38, "Hut"),
        (225, 250, 56, 38, "Hut"),
        (395, 135, 72, 42, "Barracks"),
        (395, 240, 66, 54, "Arena"),
    ]:
        d.rectangle((bx, by, bx + bw, by + bh), fill=(154, 122, 82), outline=(34, 29, 24), width=3)

    close = u.apply_psx_filter(close, downscale=2, levels=16)
    d = ImageDraw.Draw(close)
    for bx, by, lbl in [(322, 202, "Hearth"), (236, 146, "Hut"), (236, 261, "Hut"), (404, 148, "Barracks"), (406, 259, "Arena")]:
        d.text((bx, by), lbl, fill=(28, 23, 18), font=f_sub)
    for key, pos in [("watchtower", (190, 110)), ("watchtower", (500, 320)), ("chieftain", (345, 215)), ("hostile_group", (585, 175))]:
        ic = (draw_pictogram if key == "watchtower" else draw_overlay_mark)(key, 40)
        close.paste(ic, (pos[0] - 20, pos[1] - 20), ic)
    d.text((20, 12), "CLOSE ZOOM (Building Footprints & Contacts)", fill=(28, 23, 18), font=f_reg)

    radar = Image.new("RGB", (w, h), u.BG_CARD)
    rd = ImageDraw.Draw(radar)
    for cx, radius_m in [(175, "80m Combat"), (515, "150m Travel")]:
        cy = 218
        r_px = 144
        mask = Image.new("L", (r_px * 2, r_px * 2), 0)
        ImageDraw.Draw(mask).ellipse((0, 0, r_px * 2, r_px * 2), fill=255)
        patch = hide_b.resize((r_px * 2, r_px * 2), Image.Resampling.NEAREST).copy()
        pd = ImageDraw.Draw(patch)
        pd.line((20, 210, 260, 180), fill=INK_INDIGO[:3], width=14)
        for bx, by in [(115, 115), (165, 125), (130, 165)]:
            pd.rectangle((bx, by, bx + 22, by + 18), fill=(138, 108, 72), outline=(34, 29, 24), width=2)
        pd.ellipse((142, 142, 154, 154), fill=(235, 198, 78), outline=(34, 29, 24), width=2)
        pd.ellipse((205, 85, 215, 95), fill=(190, 48, 36), outline=(34, 29, 24), width=2)
        patch = u.apply_psx_filter(patch, downscale=2, levels=14)
        radar.paste(patch, (cx - r_px, cy - r_px), mask)
        rd.ellipse((cx - r_px, cy - r_px, cx + r_px, cy + r_px), outline=u.BORDER_ACCENT, width=4)
        rd.text((cx - 5, cy - r_px - 20), "N", fill=u.TEXT_PRIMARY, font=f_reg)
        arrow = draw_overlay_mark("radar_arrow", 30)
        radar.paste(arrow, (cx + r_px - 20, cy - 82), arrow)
        rd.text((cx + r_px + 12, cy - 72), "420m", fill=u.TEXT_ACCENT, font=f_sub)
        rd.text((cx - 54, cy + r_px + 10), f"Radar: {radius_m}", fill=u.TEXT_PRIMARY, font=f_sub)
    rd.text((20, 12), "VALLEY RADAR (Alt B Smoked Vellum, North-Up, 80m & 150m)", fill=u.TEXT_PRIMARY, font=f_reg)
    return close, radar


def build_sheet_06_in_context_mockups() -> None:
    w, h = 1600, 1020
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A4 / Map Art Concept 06",
        "In-Context Map & Radar Mockups (3 Zoom Bands + 3 Fog States)",
        "Mockups showing Valley, District, and Close World Map views alongside 80m & 150m Valley Radar.",
    )
    alts = hide_alternatives()
    hide_a, hide_b = alts[0][2], alts[1][2]
    m_valley = _draw_mockup_valley(hide_a)
    m_district = _draw_mockup_district(hide_a)
    m_close, m_radar = _draw_mockup_close_and_radar(hide_a, hide_b)

    cw = (w - 84) // 2
    ch = (h - y0 - 60) // 2
    panels = [
        (0, 0, "1. Valley Zoom (Regions, Settlements, Fog States)", m_valley),
        (0, 1, "2. District Zoom (Route, Unknown Ground, Rally, Shrines)", m_district),
        (1, 0, "3. Close Zoom (Footprints, Watchtowers, Contacts)", m_close),
        (1, 1, "4. Valley Radar (80m Combat / 150m Travel + Edge Arrow)", m_radar),
    ]
    for r, c, title, img in panels:
        bx = 28 + c * (cw + 28)
        by = y0 + r * (ch + 16)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title)
        u.paste_fit(sheet, img, inner, nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A4 Concept / Demonstrates M2, M3, M5, M8, M10, M13, M21 visual hierarchy")
    u.save_sheet(sheet, OUT_DIR / "a4_06_in_context_mockups.png")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_sheet_01_hide_bases()
    build_sheet_02_brushes_terrain()
    build_sheet_03_pictograms_core()
    build_sheet_04_pictograms_landmarks()
    build_sheet_05_overlays()
    build_sheet_06_in_context_mockups()
    print(f"A4 map concepts written to {OUT_DIR}")


if __name__ == "__main__":
    main()
