"""A8 Interface and effects concepts: icons, readouts, wound masks and animated effect loops.

Run with the system Python (Pillow + numpy) after the A6 Blender renders exist:
  python tools/assets/concepts/a8_ui_effects.py
Writes to captures/galleries/a8_ui_effects_concept/.
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parent))
import glyphs as G  # noqa: E402
from a4_map_art import font, landscape, smoke_column  # noqa: E402
from psx_post import psx  # noqa: E402

REPO = Path(__file__).resolve().parents[3]
OUT = REPO / "captures" / "galleries" / "a8_ui_effects_concept"
A6 = REPO / "captures" / "galleries" / "a6_gear_concept" / "raw"

INK = (21, 25, 23)
SURFACE = (32, 37, 33)
EDGE = (78, 80, 65)
BONE = (241, 233, 216)
MUTED = (182, 184, 169)
GOLD = (225, 183, 119)


def icon_sheet():
    gl = G.ui_glyphs()
    groups = [("Damage types", "damage"), ("Hit zones", "zone"), ("Wounds", "wound"), ("Stamina", "stamina")]
    styles = [("charcoal", "Charcoal on hide"), ("stamp", "Ochre stamp"), ("token", "Bone on dark disc")]
    W, H = 1180, 120 + len(styles) * 330
    img = Image.new("RGBA", (W, H), INK + (255,))
    d = ImageDraw.Draw(img)
    y = 24
    for st, title in styles:
        d.text((24, y), title.upper(), font=font(16, True), fill=GOLD)
        y += 30
        for gname, cat in groups:
            items = [g for g in gl if g.category == cat]
            d.text((24, y + 26), gname, font=font(13), fill=MUTED)
            for i, g in enumerate(items):
                x = 150 + i * 200
                if st != "token":
                    plate = Image.new("RGBA", (64, 64), (205, 180, 140, 255))
                    img.alpha_composite(plate, (x, y))
                ink = (40, 30, 22)
                im64 = G.render_glyph(g, st, 64, seed=i, ink=ink)
                im32 = G.render_glyph(g, st, 32, seed=i, ink=ink)
                im20 = G.render_glyph(g, st, 20, seed=i, ink=ink)
                img.alpha_composite(im64, (x, y))
                if st != "token":
                    img.alpha_composite(Image.new("RGBA", (32, 32), (205, 180, 140, 255)), (x + 70, y + 16))
                    img.alpha_composite(Image.new("RGBA", (20, 20), (205, 180, 140, 255)), (x + 108, y + 22))
                img.alpha_composite(im32, (x + 70, y + 16))
                img.alpha_composite(im20, (x + 108, y + 22))
                d.text((x + 134, y + 22), g.label, font=font(12), fill=BONE)
            y += 74
        y += 6
    return img.convert("RGB")


def chip_icon(g, size, style):
    """Coloured chip variant used in the HUD mock (semantic tint background)."""
    return G.render_glyph(g, style, size, seed=3)


def combat_readability_mock(style):
    """Popups with type and zone marks, plus overhead wound icons, over the A6 command-zoom lineup."""
    base = Image.open(A6 / "lineup_bold.png").convert("RGB")
    base = psx(base, upscale=2)
    base = base.crop((0, 40, base.width, base.height - 20)).convert("RGBA")
    d = ImageDraw.Draw(base)
    gl = {g.key: g for g in G.ui_glyphs()}
    rng = random.Random(4)
    # character head positions on the 1440-wide lineup (10 figures)
    heads = [(int(170 + i * 122), 175) for i in range(10)]
    pops = [("dmg_slash", "zone_torso", "-14"), ("dmg_blunt", "zone_head", "-22"), ("dmg_stab", "zone_legs", "-9"),
            ("dmg_slash", "zone_arms", "-6")]
    for i, (dt, zn, val) in enumerate(pops):
        hx, hy = heads[1 + i * 2]
        x, y = hx - 30, hy - 120 - (i % 2) * 18
        f = font(26, True)
        for ox, oy in ((-2, 0), (2, 0), (0, -2), (0, 2)):
            d.text((x + 34 + ox, y + oy), val, font=f, fill=(20, 12, 10, 255))
        d.text((x + 34, y), val, font=f, fill=(250, 214, 140, 255))
        base.alpha_composite(G.render_glyph(gl[dt], style, 30, seed=i), (x, y + 2))
        base.alpha_composite(G.render_glyph(gl[zn], style, 26, seed=i), (x + 92, y + 4))
    wounds = ["wound_bleeding", "wound_arm", "wound_leg", "wound_dazed", "wound_ko"]
    for i, w in enumerate(wounds):
        hx, hy = heads[i * 2]
        base.alpha_composite(G.render_glyph(gl[w], style, 28, seed=i), (hx - 14, hy - 64))
    return base.convert("RGB")


def stamina_readouts():
    """Three chieftain readout options (stamina + wound status) following the shared HUD proposal."""
    W, H = 1180, 300
    img = Image.new("RGBA", (W, H), INK + (255,))
    d = ImageDraw.Draw(img)
    gl = {g.key: g for g in G.ui_glyphs()}
    # Option A: twin bars under the chieftain portrait
    x0, y0 = 30, 50
    d.text((x0, 16), "A · Twin bars", font=font(15, True), fill=GOLD)
    d.rounded_rectangle([x0, y0, x0 + 330, y0 + 110], radius=8, fill=SURFACE, outline=EDGE)
    d.ellipse([x0 + 12, y0 + 14, x0 + 92, y0 + 94], fill=(70, 56, 40), outline=GOLD, width=2)
    d.text((x0 + 104, y0 + 12), "Chieftain Orra", font=font(15, True), fill=BONE)
    for k, (lab, frac, col) in enumerate((("HP", 0.72, (180, 60, 48)), ("Stamina", 0.34, (214, 168, 70)))):
        yy = y0 + 42 + k * 26
        d.text((x0 + 104, yy - 2), lab, font=font(12), fill=MUTED)
        d.rounded_rectangle([x0 + 166, yy, x0 + 316, yy + 14], radius=3, fill=(16, 20, 16), outline=EDGE)
        d.rounded_rectangle([x0 + 167, yy + 1, x0 + 167 + int(148 * frac), yy + 13], radius=3, fill=col)
    for i, w in enumerate(("wound_bleeding", "wound_arm")):
        img.alpha_composite(G.render_glyph(gl[w], "token", 26), (x0 + 104 + i * 30, y0 + 94 - 14))
    # Option B: ring around the reticle
    x0 = 420
    d.text((x0, 16), "B · Reticle ring (first person)", font=font(15, True), fill=GOLD)
    cx, cy = x0 + 160, y0 + 110
    d.rounded_rectangle([x0, y0, x0 + 330, y0 + 220], radius=8, fill=(58, 70, 54), outline=EDGE)
    d.arc([cx - 52, cy - 52, cx + 52, cy + 52], 135, 405, fill=(30, 34, 30), width=7)
    d.arc([cx - 52, cy - 52, cx + 52, cy + 52], 135, 135 + int(270 * 0.34), fill=(214, 168, 70), width=7)
    d.line([(cx - 8, cy), (cx + 8, cy)], fill=BONE, width=2)
    d.line([(cx, cy - 8), (cx, cy + 8)], fill=BONE, width=2)
    img.alpha_composite(G.render_glyph(gl["stamina_low"], "token", 28), (cx - 14, cy + 58))
    d.text((x0 + 12, y0 + 194), "Stamina arc fades out when full", font=font(12), fill=MUTED)
    # Option C: segmented pips beside the dock
    x0 = 810
    d.text((x0, 16), "C · Segmented pips by the dock", font=font(15, True), fill=GOLD)
    d.rounded_rectangle([x0, y0, x0 + 340, y0 + 70], radius=8, fill=SURFACE, outline=EDGE)
    for i in range(10):
        col = (214, 168, 70) if i < 3 else (40, 44, 38)
        d.polygon([(x0 + 20 + i * 30, y0 + 46), (x0 + 30 + i * 30, y0 + 20), (x0 + 44 + i * 30, y0 + 20), (x0 + 34 + i * 30, y0 + 46)],
                  fill=col, outline=EDGE)
    d.text((x0, y0 + 84), "Heavy swing costs 3 pips · guard 1 per second · sprint drains", font=font(12), fill=MUTED)
    for i, w in enumerate(("stamina_full", "stamina_low", "stamina_exhausted")):
        img.alpha_composite(G.render_glyph(gl[w], "token", 40), (x0 + 20 + i * 60, y0 + 116))
    return img.convert("RGB")


# ---------------------------------------------------------------- wound masks
BASES = {
    "skin": ((196, 140, 104), (170, 116, 84)),
    "fur": ((120, 92, 62), (92, 68, 44)),
    "scale": ((96, 116, 84), (66, 84, 58)),
    "hide": ((150, 126, 96), (118, 96, 70)),
}


def base_tex(kind, n=64, seed=1):
    rng = np.random.default_rng(seed)
    a, b = BASES[kind]
    a = np.array(a, np.float32)
    b = np.array(b, np.float32)
    t = rng.random((n, n)).astype(np.float32)
    if kind == "fur":
        t = np.repeat(rng.random((n, n // 4)), 4, axis=1)[:, :n].astype(np.float32)
        t = np.roll(t, 1, axis=0) * 0.5 + t * 0.5
    elif kind == "scale":
        yy, xx = np.mgrid[0:n, 0:n]
        t = ((np.sin(xx * 0.8 + (yy // 6) * 1.6) > 0.3) * 0.6 + rng.random((n, n)) * 0.4).astype(np.float32)
    elif kind == "hide":
        t = (np.asarray(Image.fromarray((rng.random((n // 8, n // 8)) * 255).astype(np.uint8)).resize((n, n), Image.Resampling.BICUBIC),
                        np.float32) / 255 * 0.7 + rng.random((n, n)) * 0.3).astype(np.float32)
    else:
        t = t * 0.35
    img = a * (1 - t[..., None]) + b * t[..., None]
    return img


def wound_overlay(img, kind, wound, approach, gore):
    """Paint a wound onto a float RGB array in place. approach: painted | pixel. gore: reduced | full."""
    n = img.shape[0]
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    k = 0.55 if gore == "reduced" else 1.0
    tint_fur = 0.6 if kind in ("fur", "scale") else 1.0
    if wound == "bruise":
        r = np.hypot(xx - n * 0.5, (yy - n * 0.5) * 1.2)
        m = np.clip(1 - r / (n * 0.32), 0, 1)
        if approach == "pixel":
            m = np.floor(m * 3) / 3
        col = np.array((92, 58, 96), np.float32)
        img[:] = img * (1 - m[..., None] * 0.65 * k * tint_fur) + col * (m[..., None] * 0.65 * k * tint_fur)
        if approach == "painted":
            ring = np.clip(1 - np.abs(r - n * 0.26) / 3, 0, 1)
            img[:] = img * (1 - ring[..., None] * 0.3) + np.array((150, 130, 70), np.float32) * ring[..., None] * 0.3
    elif wound == "cut":
        d = np.abs((yy - n * 0.5) - (xx - n * 0.5) * -0.45)
        along = np.clip(1 - np.abs(xx - n * 0.5) / (n * 0.36), 0, 1)
        line = np.clip(1 - d / 1.6, 0, 1) * along
        if approach == "pixel":
            line = (line > 0.35).astype(np.float32)
        img[:] = img * (1 - line[..., None]) + np.array((90, 10, 12), np.float32) * line[..., None]
        if gore == "full":
            streak = np.zeros_like(line)
            rng = np.random.default_rng(3)
            for i in range(5):
                x0 = int(n * 0.3 + i * n * 0.09)
                y0 = int(n * 0.5 + (x0 - n * 0.5) * -0.45)
                L = rng.integers(6, 18)
                streak[y0:y0 + L, x0:x0 + 2] = 1.0
            if approach == "painted":
                streak = np.asarray(Image.fromarray((streak * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.8)),
                                    np.float32) / 255
            img[:] = img * (1 - streak[..., None] * 0.85) + np.array((140, 20, 18), np.float32) * streak[..., None] * 0.85
    else:  # puncture
        r = np.hypot(xx - n * 0.5, yy - n * 0.42)
        hole = np.clip(1 - r / 3.2, 0, 1)
        halo = np.clip(1 - r / 9, 0, 1) * 0.5
        flow = np.zeros_like(hole)
        if gore == "full":
            flow = np.clip(1 - np.abs(xx - n * 0.5 - (yy - n * 0.42) * 0.12) / 2.2, 0, 1) * ((yy > n * 0.42) & (yy < n * 0.85))
        else:
            flow = np.clip(1 - np.abs(xx - n * 0.5) / 1.8, 0, 1) * ((yy > n * 0.42) & (yy < n * 0.58))
        if approach == "pixel":
            hole = (hole > 0.3).astype(np.float32)
            halo = np.floor(halo * 4) / 4
            flow = (flow > 0.4).astype(np.float32)
        img[:] = img * (1 - halo[..., None] * k) + np.array((120, 40, 40), np.float32) * halo[..., None] * k
        img[:] = img * (1 - flow[..., None] * 0.85) + np.array((150, 18, 16), np.float32) * flow[..., None] * 0.85
        img[:] = img * (1 - hole[..., None]) + np.array((40, 6, 6), np.float32) * hole[..., None]


def wound_mask_sheet(approach):
    kinds = list(BASES)
    wounds = ["none", "bruise", "cut", "puncture"]
    cell = 64 * 3
    W = 150 + len(wounds) * 2 * (cell + 14) + 20
    H = 70 + len(kinds) * (cell + 20)
    img = Image.new("RGB", (W, H), INK)
    d = ImageDraw.Draw(img)
    x = 150
    for w in wounds:
        for gore in ("reduced", "full"):
            if w == "none" and gore == "full":
                continue
            lab = "base" if w == "none" else f"{w} · {gore}"
            d.text((x, 20), lab, font=font(13, True), fill=GOLD)
            for r, kind in enumerate(kinds):
                a = base_tex(kind, seed=r + 1)
                if w != "none":
                    wound_overlay(a, kind, w, approach, gore)
                tile = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).resize((cell, cell), Image.Resampling.NEAREST)
                img.paste(tile, (x, 50 + r * (cell + 20)))
            x += cell + 14
    for r, kind in enumerate(kinds):
        d.text((20, 50 + r * (cell + 20) + cell // 2 - 10), kind.capitalize(), font=font(16, True), fill=BONE)
    return img


# ---------------------------------------------------------------- animated effect loops
def save_gif(frames, path, ms=70):
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=ms, loop=0, optimize=True)


def smoke_gifs():
    for variant in ("ribbon", "puffs", "pillar"):
        frames = []
        bg = landscape(320, 240).convert("RGBA")
        for f in range(20):
            img = bg.copy()
            smoke_column(img, 160, 200, 170, variant, t=f / 20, scale=1.0)
            frames.append(psx(img.convert("RGB"), upscale=1).convert("P", palette=Image.Palette.ADAPTIVE))
        save_gif(frames, OUT / f"fx_smoke_{variant}.gif")
        still = bg.copy()
        smoke_column(still, 160, 200, 170, variant, t=0, still=True)
        psx(still.convert("RGB"), upscale=1).save(OUT / f"fx_smoke_{variant}_reduced_motion.png")


def shrine_bg(w=320, h=240):
    img = Image.new("RGB", (w, h), (46, 52, 44))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / h
        d.line([(0, y), (w, y)], fill=(int(40 + 40 * t), int(46 + 36 * t), int(40 + 24 * t)))
    d.ellipse([60, 170, 260, 230], fill=(78, 70, 54))
    # bone shrine silhouette
    d.ellipse([146, 92, 174, 120], fill=(226, 216, 190))
    d.rectangle([155, 118, 165, 196], fill=(214, 204, 176))
    d.rectangle([132, 140, 188, 148], fill=(214, 204, 176))
    return img


def shrine_gifs():
    variants = {
        "dust_ring": "Bone-dust ring rises and spreads",
        "ochre_hands": "Ochre handprints flare on the ground, then a pillar of light",
        "smoke_embers": "Smoke ring with rising embers",
    }
    for v in variants:
        frames = []
        for f in range(24):
            t = f / 24
            img = shrine_bg().convert("RGBA")
            ov = Image.new("RGBA", img.size, (0, 0, 0, 0))
            d = ImageDraw.Draw(ov)
            rng = random.Random(5)
            if v == "dust_ring":
                r = 20 + t * 110
                a = int(220 * (1 - t))
                d.ellipse([160 - r, 200 - r * 0.28, 160 + r, 200 + r * 0.28], outline=(232, 222, 196, a), width=5)
                for i in range(40):
                    ang = rng.uniform(0, math.tau)
                    rr = r * rng.uniform(0.6, 1.0)
                    x = 160 + math.cos(ang) * rr
                    y = 200 + math.sin(ang) * rr * 0.28 - t * rng.uniform(10, 60)
                    d.rectangle([x, y, x + 2, y + 2], fill=(232, 222, 196, a))
            elif v == "ochre_hands":
                for i in range(6):
                    ang = i / 6 * math.tau
                    x = 160 + math.cos(ang) * 70
                    y = 200 + math.sin(ang) * 20
                    a = int(255 * min(1, max(0, (t * 6 - i) / 1.5)))
                    d.ellipse([x - 7, y - 4, x + 7, y + 4], fill=(206, 110, 50, a))
                    for k in range(4):
                        d.line([(x - 5 + k * 3, y - 3), (x - 6 + k * 4, y - 10)], fill=(206, 110, 50, a), width=2)
                if t > 0.55:
                    a = int(180 * (1 - abs(t - 0.8) / 0.25)) if t < 1.05 else 0
                    d.rectangle([146, 0, 174, 196], fill=(240, 190, 110, max(0, a)))
            else:
                r = 30 + t * 60
                a = int(200 * (1 - t))
                d.ellipse([160 - r, 120 - r * 0.4, 160 + r, 120 + r * 0.4], outline=(120, 116, 110, a), width=10)
                for i in range(18):
                    x = 160 + rng.uniform(-50, 50)
                    y = 200 - ((t * 140 + i * 17) % 160)
                    d.rectangle([x, y, x + 2, y + 2], fill=(255, 150, 60, 230))
            img.alpha_composite(ov.filter(ImageFilter.GaussianBlur(0.6)))
            frames.append(psx(img.convert("RGB"), upscale=1).convert("P", palette=Image.Palette.ADAPTIVE))
        save_gif(frames, OUT / f"fx_shrine_{v}.gif", 80)
        # reduced-motion still: the peak frame
        frames[10].convert("RGB").save(OUT / f"fx_shrine_{v}_reduced_motion.png")
    return variants


def lava_gifs():
    for v in ("sparse", "dense"):
        frames = []
        rng0 = random.Random(9)
        parts = [(rng0.uniform(20, 300), rng0.uniform(0, 1), rng0.uniform(0.6, 1.4)) for _ in range(30 if v == "dense" else 12)]
        for f in range(24):
            t = f / 24
            img = Image.new("RGB", (320, 240), (30, 26, 24))
            d = ImageDraw.Draw(img)
            for y in range(150, 240):
                k = (y - 150) / 90
                d.line([(0, y), (320, y)], fill=(int(60 + 140 * k), int(30 + 40 * k), 20))
            for i in range(6):
                x = (i * 60 + t * 40) % 340 - 10
                d.ellipse([x, 170 + (i % 2) * 20, x + 50, 186 + (i % 2) * 20], fill=(255, 160, 60))
            for x0, ph, sp in parts:
                p = (t * sp + ph) % 1.0
                x = x0 + math.sin(p * 6 + x0) * 8
                y = 170 - p * 160
                a = 1 - p
                col = (255, int(120 + 100 * a), int(40 * a))
                s = 2 if v == "sparse" else 1
                d.rectangle([x, y, x + s, y + s], fill=col)
            frames.append(psx(img, upscale=1).convert("P", palette=Image.Palette.ADAPTIVE))
        save_gif(frames, OUT / f"fx_lava_embers_{v}.gif", 70)
        frames[0].convert("RGB").save(OUT / f"fx_lava_embers_{v}_reduced_motion.png")


def upscale_gif(path, k=2):
    im = Image.open(path)
    frames = []
    try:
        while True:
            frames.append(im.convert("RGB").resize((im.width * k, im.height * k), Image.Resampling.NEAREST)
                          .convert("P", palette=Image.Palette.ADAPTIVE))
            im.seek(im.tell() + 1)
    except EOFError:
        pass
    save_gif(frames, path, im.info.get("duration", 70))


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    icon_sheet().save(OUT / "icons_all_styles.png")
    for st in ("stamp", "token"):
        combat_readability_mock(st).save(OUT / f"command_zoom_mock_{st}.png")
    stamina_readouts().save(OUT / "chieftain_readouts.png")
    for ap in ("painted", "pixel"):
        wound_mask_sheet(ap).save(OUT / f"wound_masks_{ap}.png")
    smoke_gifs()
    shrine_gifs()
    lava_gifs()
    for p in OUT.glob("*.gif"):
        upscale_gif(p, 2)
    print("A8 UI EFFECTS OK")


if __name__ == "__main__":
    main()
