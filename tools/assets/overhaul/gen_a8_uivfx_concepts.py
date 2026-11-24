"""Generate Batch A8 UI & VFX concept sheets (combat icons, wound masks, world VFX)."""

from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import psx_art_utils as u

OUT_DIR = u.GALLERY_ROOT / "a8"


def _draw_icon(kind: str, style: str, size: int = 96) -> Image.Image:
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    if style == "flint":
        ink = (30, 26, 22, 255)
        bone = (224, 210, 180, 255)
        flint = (118, 134, 142, 255)
        accent = (196, 72, 44, 255)
        gold = (218, 162, 62, 255)
    else:  # tribal ochre
        ink = (36, 26, 20, 255)
        bone = (232, 198, 128, 255)
        flint = (176, 76, 44, 255)
        accent = (212, 142, 48, 255)
        gold = (242, 224, 186, 255)

    # Frame badge subtle outline for Style A (transparent interior so monochrome silhouette reads clearly)
    if style == "flint":
        d.polygon([(48, 6), (88, 26), (88, 70), (48, 90), (8, 70), (8, 26)], outline=bone, width=4)

    if kind == "dmg_blunt":
        # Heavy club head / impact burst
        d.line((22, 74, 54, 42), fill=bone, width=8)
        d.polygon([(44, 34), (64, 18), (78, 34), (58, 52)], fill=flint, outline=ink, width=3)
        d.line((64, 58, 78, 64), fill=accent, width=4)
        d.line((54, 68, 60, 80), fill=accent, width=4)
    elif kind == "dmg_slash":
        # Curved crescent blade + slash arc
        d.arc((18, 16, 80, 78), 210, 40, fill=accent, width=7)
        d.polygon([(24, 72), (66, 22), (76, 30), (34, 78)], fill=bone, outline=ink, width=3)
    elif kind == "dmg_stab":
        # Sharp spearhead point + piercing rings
        d.line((20, 76, 62, 34), fill=bone, width=6)
        d.polygon([(78, 18), (64, 46), (50, 32)], fill=flint, outline=ink, width=3)
        d.ellipse((54, 20, 76, 42), outline=accent, width=3)
    elif kind == "zone_head":
        d.ellipse((28, 22, 68, 66), fill=bone, outline=ink, width=3)
        d.rectangle((36, 56, 60, 74), fill=bone, outline=ink, width=3)
        d.ellipse((34, 34, 62, 52), fill=accent)
    elif kind == "zone_torso":
        d.polygon([(24, 26), (72, 26), (66, 74), (30, 74)], fill=bone, outline=ink, width=3)
        d.polygon([(34, 34), (62, 34), (58, 62), (38, 62)], fill=accent)
    elif kind == "zone_arms":
        # Flexed pair of arms highlighted
        d.line((24, 34, 24, 68), fill=bone, width=10)
        d.line((72, 34, 72, 68), fill=bone, width=10)
        d.rectangle((34, 30, 62, 66), outline=flint, width=3)
        d.ellipse((18, 42, 30, 56), fill=accent)
        d.ellipse((66, 42, 78, 56), fill=accent)
    elif kind == "zone_legs":
        d.rectangle((30, 22, 66, 36), outline=flint, width=3)
        d.line((36, 38, 32, 76), fill=bone, width=10)
        d.line((60, 38, 64, 76), fill=bone, width=10)
        d.ellipse((28, 48, 42, 64), fill=accent)
        d.ellipse((54, 48, 68, 64), fill=accent)
    elif kind == "wound_bleed":
        # Three crimson droplets
        for dx, dy, sc in [(48, 20, 1.0), (30, 44, 0.72), (66, 48, 0.72)]:
            r = int(14 * sc)
            d.polygon([(dx, dy), (dx - r, dy + int(22 * sc)), (dx + r, dy + int(22 * sc))], fill=accent)
            d.ellipse((dx - r, dy + int(12 * sc), dx + r, dy + int(34 * sc)), fill=accent, outline=ink, width=2)
    elif kind == "wound_limb":
        # Split/cracked bone
        d.line((24, 70, 42, 52), fill=bone, width=10)
        d.line((54, 40, 72, 22), fill=bone, width=10)
        d.line((36, 36, 60, 60), fill=accent, width=5)
    elif kind == "wound_dazed":
        # Twin dizzy spiral/stars above brow
        d.arc((22, 34, 74, 72), 180, 360, fill=bone, width=5)
        for sx, sy in [(32, 26), (48, 18), (64, 26)]:
            d.polygon([(sx, sy - 9), (sx + 8, sy), (sx, sy + 9), (sx - 8, sy)], fill=gold, outline=ink, width=2)

    return img


def build_sheet_01_icons() -> None:
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A8 / UI & VFX Concept 01",
        "Combat Icons (Damage Types, Zones, Wounds) & Stamina HUD Alternatives",
        "Two style families (Carved Flint & Bone vs Ochre Tribal) tested in Colour, Monochrome, 32px/16px, plus 3 Stamina bar options.",
    )
    icons = [
        ("dmg_blunt", "Blunt"),
        ("dmg_slash", "Slash"),
        ("dmg_stab", "Stab"),
        ("zone_head", "Head"),
        ("zone_torso", "Torso"),
        ("zone_arms", "Arms"),
        ("zone_legs", "Legs"),
        ("wound_bleed", "Bleeding"),
        ("wound_limb", "Limb Injury"),
        ("wound_dazed", "Dazed"),
    ]
    f_lbl = u.load_font(12, bold=True)
    f_sm = u.load_font(11, bold=False)

    for row_idx, (skey, stitle, sdesc) in enumerate([
        ("flint", "Style A: Carved Flint & Bone Badges", "Hexagonal slate-backed badges for high contrast over grass, sand, and stone"),
        ("ochre", "Style B: Ochre Tribal Pictograms", "Frameless warm bone-and-ochre silhouettes matching the hide World Map"),
    ]):
        by = y0 + row_idx * 270
        inner = u.draw_card(draw, (28, by, w - 28, by + 254), stitle, sdesc, accent=(row_idx == 0))
        cw = (inner[2] - inner[0] - 9 * 10) // 10
        for i, (ikey, ilbl) in enumerate(icons):
            cx = inner[0] + i * (cw + 10)
            ic = _draw_icon(ikey, skey, 96)
            u.paste_fit(sheet, ic, (cx + 12, inner[1], cx + cw - 12, inner[1] + 82), nearest=True)
            mono = u.to_monochrome_silhouette(ic, fg=(234, 224, 200), bg=(38, 42, 40))
            u.paste_fit(sheet, mono, (cx + 18, inner[1] + 88, cx + 68, inner[1] + 138), nearest=True)
            # 16px preview upscaled 2x nearest
            ic16 = ic.resize((16, 16), Image.Resampling.NEAREST).resize((32, 32), Image.Resampling.NEAREST)
            u.paste_fit(sheet, ic16, (cx + 80, inner[1] + 96, cx + 112, inner[1] + 128), nearest=True)
            draw.text((cx + 10, inner[1] + 148), ilbl, fill=u.TEXT_PRIMARY, font=f_lbl)
            draw.text((cx + 10, inner[1] + 166), "Mono / 16px", fill=u.TEXT_MUTED, font=f_sm)

    # Bottom: 3 Stamina Bar Alternatives
    sy = y0 + 548
    st_box = u.draw_card(draw, (28, sy, w - 28, h - 42), "Stamina HUD Element Alternatives (Full / Half / Exhausted + Reduced Motion)", "Shared HUD readout under Chieftain HP; swings, guard, sprint & dash draw from one pool.")
    bw = (st_box[2] - st_box[0] - 32) // 3
    bars = [
        ("Stamina A: Notched Leather Strap", "Segmented notches + amber fill; grey-red hatch when exhausted", (206, 152, 54)),
        ("Stamina B: Curved Flint Gauge", "Tapered stone-rim meter; clear low-stamina warning band", (222, 178, 74)),
        ("Stamina C: Minimal Ochre Bar + Pip", "Compact strip paired with HP + numeric/static EXHAUSTED tag", (192, 126, 46)),
    ]
    for i, (btitle, bdesc, fill_col) in enumerate(bars):
        bx = st_box[0] + i * (bw + 16)
        draw.text((bx, st_box[1]), btitle, fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((bx, st_box[1] + 18), bdesc, fill=u.TEXT_MUTED, font=f_sm)
        for row_s, (pct, slbl, col) in enumerate([(0.92, "Full", fill_col), (0.45, "Half", fill_col), (0.14, "EXHAUSTED (Static)", (176, 56, 42))]):
            ry = st_box[1] + 46 + row_s * 42
            draw.rectangle((bx, ry, bx + 290, ry + 24), fill=(26, 24, 22), outline=(142, 124, 92), width=2)
            draw.rectangle((bx + 3, ry + 3, bx + 3 + int(284 * pct), ry + 21), fill=col)
            if i == 0:
                for nx in range(bx + 58, bx + 280, 58):
                    draw.line((nx, ry + 2, nx, ry + 22), fill=(26, 24, 22), width=2)
            draw.text((bx + 302, ry + 4), slbl, fill=u.TEXT_PRIMARY if row_s < 2 else (232, 124, 102), font=f_sm)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A8 Concept / Every combat icon proven at 16px and monochrome")
    u.save_sheet(sheet, OUT_DIR / "a8_01_combat_icons.png")


def _make_wound_mask(wtype: str, surface: str, seed: int) -> tuple[Image.Image, Image.Image]:
    """Return (64x64 RGBA wound mask, 64x64 RGB composited preview on surface swatch)."""
    size = 64
    base_colors = {
        "skin": (146, 88, 56),
        "fur": (98, 72, 50),
        "scale": (64, 98, 76),
        "hide": (122, 86, 54),
    }
    noise = u.fbm_tile(size, base_cells=8, octaves=3, seed=seed)
    swatch = np.zeros((size, size, 3), dtype=np.float32)
    for c in range(3):
        swatch[..., c] = base_colors[surface][c] * (0.82 + 0.34 * noise)
    if surface == "scale":
        # Diamond scale grid
        for y in range(0, size, 8):
            for x in range(0, size, 8):
                swatch[y, :] *= 0.72
                if (x + (y // 8) * 4) % 8 == 0:
                    swatch[:, x] *= 0.85

    mask = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    md = ImageDraw.Draw(mask)
    if wtype == "bruise":
        # Darkening, swelling mottling (blue-purple-umber)
        col_outer = (52, 34, 48, 175) if surface != "scale" else (34, 38, 44, 185)
        col_inner = (36, 20, 32, 225)
        md.ellipse((10, 14, 54, 52), fill=col_outer)
        md.ellipse((18, 20, 46, 44), fill=col_inner)
        if surface == "fur":
            # Matted fur tufts
            for k in range(14, 50, 6):
                md.line((k, 16, k + 3, 48), fill=(32, 22, 18, 200), width=2)
    elif wtype == "cut":
        # Diagonal gash with directional blood streak
        md.line((12, 14, 52, 50), fill=(92, 14, 14, 240), width=6)
        md.line((14, 16, 50, 48), fill=(178, 22, 20, 255), width=3)
        # Blood run
        for dx, l in [(24, 18), (36, 24), (44, 14)]:
            md.line((dx, dx, dx + 2, min(60, dx + l)), fill=(146, 18, 18, 210), width=2)
        if surface == "scale":
            md.line((10, 18, 48, 52), fill=(214, 186, 140, 180), width=1)
    else:  # puncture
        # Concentrated deep puncture + pooling drip
        md.ellipse((24, 24, 40, 40), fill=(48, 8, 10, 250))
        md.ellipse((20, 20, 44, 44), outline=(168, 24, 22, 220), width=2)
        md.polygon([(29, 36), (35, 36), (33, 58), (30, 58)], fill=(154, 18, 18, 225))
        for ang in range(0, 360, 60):
            r0, r1 = 10, 17
            md.line((32 + math.cos(math.radians(ang)) * r0, 32 + math.sin(math.radians(ang)) * r0,
                     32 + math.cos(math.radians(ang)) * r1, 32 + math.sin(math.radians(ang)) * r1),
                    fill=(124, 18, 18, 190), width=2)

    mask_psx = u.apply_psx_filter(mask, downscale=2, levels=8)
    base_img = Image.fromarray(np.clip(swatch, 0, 255).astype(np.uint8), mode="RGB")
    base_img = u.apply_psx_filter(base_img, downscale=2, levels=12)
    comp = base_img.copy()
    comp.paste(mask_psx, (0, 0), mask_psx)
    return mask_psx, comp


def build_sheet_02_wound_masks() -> None:
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A8 / UI & VFX Concept 02",
        "Low-Res PSX Wound Masks (Skin, Fur, Scale, Hide) & Gore Levels",
        "64x64 nearest-filtered damage masks (Bruise, Cut, Puncture) matching C3, C4, and C15 across surface types.",
    )
    surfaces = [("skin", "Human Skin"), ("fur", "Wildlife Fur"), ("scale", "Reptile Scale"), ("hide", "Thick Hide")]
    wtypes = [("bruise", "Bruise (Blunt)"), ("cut", "Cut (Slash)"), ("puncture", "Puncture (Stab)")]
    f_lbl = u.load_font(13, bold=True)
    f_sm = u.load_font(11, bold=False)

    cw = (w - 56 - 3 * 16) // 4
    rh = 188
    for r, (wkey, wtitle) in enumerate(wtypes):
        by = y0 + r * (rh + 12)
        for c, (skey, stitle) in enumerate(surfaces):
            bx = 28 + c * (cw + 16)
            inner = u.draw_card(draw, (bx, by, bx + cw, by + rh), f"{wtitle} on {stitle}")
            mask, comp = _make_wound_mask(wkey, skey, seed=10 + r * 31 + c * 17)
            # Show raw mask on dark checker + 1:1 + 2.5x composited
            mask_bg = Image.new("RGB", (64, 64), (42, 46, 44))
            mask_bg.paste(mask, (0, 0), mask)
            u.paste_fit(sheet, mask_bg, (inner[0], inner[1], inner[0] + 104, inner[1] + 104), nearest=True)
            draw.text((inner[0] + 12, inner[1] + 108), "Mask (4x)", fill=u.TEXT_MUTED, font=f_sm)

            u.paste_fit(sheet, comp, (inner[0] + 124, inner[1], inner[0] + 228, inner[1] + 104), nearest=True)
            draw.text((inner[0] + 132, inner[1] + 108), "Composited", fill=u.TEXT_ACCENT, font=f_sm)

            # 1:1 64px native preview
            u.paste_fit(sheet, comp, (inner[0] + 248, inner[1] + 20, inner[0] + 312, inner[1] + 84), nearest=True)
            draw.text((inner[0] + 258, inner[1] + 108), "1:1 64px", fill=u.TEXT_MUTED, font=f_sm)

    # Bottom Gore setting strip (Off / Reduced / Full)
    gy = y0 + 3 * (rh + 12)
    gbox = u.draw_card(draw, (28, gy, w - 28, h - 42), "Gore Setting Modes (C4): Off / Reduced / Full + Reduced Motion Blood Spurts")
    gw = (gbox[2] - gbox[0] - 32) // 3
    for i, (gname, gdesc1, gdesc2, mode) in enumerate([
        ("Gore: OFF", "Impact flash + bruise darkening only;", "zero red blood decals", "off"),
        ("Gore: REDUCED", "Subtle low-res wound mark; minimal", "droplets + static spurt ring", "reduced"),
        ("Gore: FULL", "Full cut/puncture bleed streaks +", "directional blood droplets", "full"),
    ]):
        gx = gbox[0] + i * (gw + 16)
        _, comp = _make_wound_mask("cut", "skin", 10)
        if mode == "off":
            _, comp = _make_wound_mask("bruise", "skin", 10)
        elif mode == "reduced":
            comp = comp.resize((32, 32), Image.Resampling.NEAREST).resize((64, 64), Image.Resampling.NEAREST)
        u.paste_fit(sheet, comp, (gx, gbox[1], gx + 110, gbox[3]), nearest=True)
        draw.text((gx + 124, gbox[1] + 14), gname, fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((gx + 124, gbox[1] + 38), gdesc1, fill=u.TEXT_MUTED, font=f_sm)
        draw.text((gx + 124, gbox[1] + 56), gdesc2, fill=u.TEXT_MUTED, font=f_sm)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A8 Concept / Nearest-filtered masks ready for psx_unit_skinned.gdshader")
    u.save_sheet(sheet, OUT_DIR / "a8_02_wound_masks.png")


def build_sheet_03_world_vfx() -> None:
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A8 / UI & VFX Concept 03",
        "World VFX: Waypoint Smoke Column, Shrine Activation & Lava Embers",
        "Animated PSX particle/billboard sequences paired with Reduced Motion static equivalents (M15, M24, W8, W35).",
    )
    f_lbl = u.load_font(12, bold=True)

    # Row 1: Waypoint Ochre Smoke Column (4 frames + Reduced Motion)
    r1 = u.draw_card(draw, (28, y0, w - 28, y0 + 260), "1. Waypoint Ochre Smoke Column (Animated Billow vs Reduced Motion Static Pillar)")
    fw = (r1[2] - r1[0] - 48) // 5
    for fidx in range(5):
        fx = r1[0] + fidx * (fw + 12)
        panel = Image.new("RGB", (220, 170), (104, 114, 108))
        pd = ImageDraw.Draw(panel)
        pd.rectangle((0, 128, 220, 170), fill=(76, 86, 56))
        # Ground beacon diamond
        pd.polygon([(110, 134), (126, 144), (110, 154), (94, 144)], fill=(224, 174, 68), outline=(34, 28, 22))
        if fidx < 4:
            # Animated rising ochre puffs
            for k in range(6):
                phase = (k + fidx * 0.45) % 6.0
                py = int(134 - phase * 22)
                px = int(110 + math.sin(phase * 1.4 + fidx) * (6 + phase * 1.8))
                rad = int(10 + phase * 2.4)
                col = (212 - int(phase * 12), 148 - int(phase * 10), 62)
                pd.ellipse((px - rad, py - rad, px + rad, py + rad), fill=col)
            lbl = f"Frame {fidx + 1} (Billow)"
        else:
            # Reduced Motion solid static column
            pd.polygon([(102, 136), (94, 12), (126, 12), (118, 136)], fill=(214, 154, 62), outline=(64, 44, 24))
            lbl = "Reduced Motion (Static)"
        panel = u.apply_psx_filter(panel, downscale=2, levels=12)
        draw.text((fx, r1[1]), lbl, fill=u.TEXT_ACCENT if fidx == 4 else u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, panel, (fx, r1[1] + 20, fx + fw, r1[3]), nearest=True)

    # Row 2: Shrine Activation (Bone Shrine vs Pagan Ritual Site + Reduced Motion)
    r2y = y0 + 276
    r2 = u.draw_card(draw, (28, r2y, w - 28, r2y + 250), "2. Shrine Activation VFX (Bone Shrine Amber Dust vs Pagan Ritual Flame Surge)")
    for idx, (stitle, base_col, spark_col, static) in enumerate([
        ("Bone Shrine: Amber Dust Pulse (F1)", (198, 146, 54), (244, 212, 118), False),
        ("Bone Shrine: Peak Ring (F2)", (222, 166, 62), (252, 234, 156), False),
        ("Pagan Site: Blood-Ochre Flame (F1)", (176, 48, 32), (236, 128, 44), False),
        ("Pagan Site: Peak Surge (F2)", (206, 62, 34), (248, 182, 72), False),
        ("Reduced Motion: Static Halo", (212, 144, 52), (240, 216, 150), True),
    ]):
        fx = r2[0] + idx * (fw + 12)
        panel = Image.new("RGB", (220, 165), (42, 44, 48))
        pd = ImageDraw.Draw(panel)
        pd.rectangle((0, 125, 220, 165), fill=(58, 56, 48))
        # Shrine monolith silhouette
        pd.polygon([(94, 132), (104, 68), (116, 68), (126, 132)], fill=(34, 30, 28))
        if static:
            pd.ellipse((68, 96, 152, 142), outline=base_col, width=4)
            pd.ellipse((98, 50, 122, 74), fill=spark_col)
        else:
            r_ring = 36 if "F1" in stitle else 58
            pd.ellipse((110 - r_ring, 126 - int(r_ring * 0.4), 110 + r_ring, 126 + int(r_ring * 0.3)), outline=base_col, width=4)
            for k in range(9):
                sx = 74 + (k * 17) % 72
                sy = 34 + (k * 23) % 78
                pd.rectangle((sx, sy, sx + 5, sy + 7), fill=spark_col)
        panel = u.apply_psx_filter(panel, downscale=2, levels=12)
        draw.text((fx, r2[1]), stitle[:26], fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, panel, (fx, r2[1] + 20, fx + fw, r2[3]), nearest=True)

    # Row 3: Lava Glow & Embers
    r3y = r2y + 266
    r3 = u.draw_card(draw, (28, r3y, w - 28, h - 42), "3. Lava Glow & Rising Embers (Basalt Crust + Magma Veins + Ember Drift)")
    for fidx in range(5):
        fx = r3[0] + fidx * (fw + 12)
        panel = Image.new("RGB", (220, 160), (36, 26, 24))
        pd = ImageDraw.Draw(panel)
        # Basalt shore + glowing magma pool
        pd.polygon([(0, 110), (220, 96), (220, 160), (0, 160)], fill=(214, 72, 22))
        pd.polygon([(20, 118), (90, 114), (115, 134), (40, 144)], fill=(44, 34, 34))
        pd.polygon([(140, 108), (205, 114), (195, 136), (135, 128)], fill=(44, 34, 34))
        pd.line((10, 132, 210, 124), fill=(252, 198, 64), width=3)
        if fidx < 4:
            for e in range(10):
                ex = (24 + e * 21 + fidx * 7) % 200 + 10
                ey = 104 - ((e * 19 + fidx * 22) % 86)
                pd.rectangle((ex, ey, ex + 4, ey + 4), fill=(252, 168, 48) if e % 2 else (238, 86, 28))
            lbl = f"Embers F{fidx + 1}"
        else:
            lbl = "Reduced Motion (No Drift)"
        panel = u.apply_psx_filter(panel, downscale=2, levels=12)
        draw.text((fx, r3[1]), lbl, fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, panel, (fx, r3[1] + 20, fx + fw, r3[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A8 Concept / Static Reduced Motion alternatives included for every VFX")
    u.save_sheet(sheet, OUT_DIR / "a8_03_world_vfx_concepts.png")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_sheet_01_icons()
    build_sheet_02_wound_masks()
    build_sheet_03_world_vfx()
    print(f"A8 UI/VFX concepts written to {OUT_DIR}")


if __name__ == "__main__":
    main()
