"""A4 map and A8 interface blockout sheets at in-game pixel sizes.

Run with the system Python (Pillow + numpy):
  python tools/assets/blockouts/game_size_sheets.py

Approved picks (owner, 24 November 2026):
  A4  H4 ochre-washed bark cloth, charcoal (S1) terrain linework, ochre stamp (S2) pictograms whose frame
      shape stands for the place type, billowing-puff waypoint column.
  A8  ochre-stamp icons, twin-bar chieftain readout, painted wound masks, animated puff smoke,
      R3 smoke-and-embers shrine; lava embers default to the sparse option (L1) until the owner picks.

Writes atlases, sprite sheets and 1600x900 mocks to captures/galleries/a4_map_blockout/ and
captures/galleries/a8_ui_blockout/. These are blockouts for review, not final exports.
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "concepts"))
import glyphs as G  # noqa: E402
import a4_map_art as A4  # noqa: E402
from a8_ui_effects import BONE, EDGE, GOLD, INK, MUTED, SURFACE, base_tex, wound_overlay  # noqa: E402
from psx_post import psx  # noqa: E402

REPO = Path(__file__).resolve().parents[3]
OUT4 = REPO / "captures" / "galleries" / "a4_map_blockout"
OUT8 = REPO / "captures" / "galleries" / "a8_ui_blockout"
A1 = REPO / "captures" / "galleries" / "a1_region_blockout" / "raw"
font = A4.font
HIDE = "barkcloth"
HINK = A4.HIDES[HIDE]["ink"]
STATS: dict = {}


def note(path: Path, **extra):
    im = Image.open(path)
    STATS[str(path.relative_to(REPO)).replace("\\", "/")] = {"px": list(im.size), "bytes": path.stat().st_size, **extra}


def save_gif(frames, path, ms=80):
    frames = [f.convert("RGB").convert("P", palette=Image.Palette.ADAPTIVE) for f in frames]
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=ms, loop=0, optimize=True)


def nearest(img, k):
    return img.resize((img.width * k, img.height * k), Image.Resampling.NEAREST)


# ------------------------------------------------------------------ A4 map
def seamless(img: Image.Image) -> Image.Image:
    """Make a texture tile by crossfading it with its half-offset copy along both axes."""
    a = np.asarray(img.convert("RGB"), np.float32)
    h, w, _ = a.shape
    b = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    # weight 1 at the centre of the original, 0 at its edges
    wx = 1 - np.abs(xx / (w - 1) * 2 - 1)
    wy = 1 - np.abs(yy / (h - 1) * 2 - 1)
    m = np.clip(np.minimum(wx, wy) * 2.2, 0, 1)[..., None]
    return Image.fromarray((a * m + b * (1 - m)).astype(np.uint8))


def framed_stamp(g: G.Glyph, size: int, seed: int) -> Image.Image:
    """Ochre stamp glyph inside a charcoal frame whose shape stands for the place type."""
    S = size * G.SS
    frame = G.FRAMES.get(g.category, "circle")
    img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    if frame != "none":
        d = ImageDraw.Draw(img)
        G._draw_frame(d, frame, S, HINK)
        # repaint the frame interior as a pale wash so the stamp sits on cloth, not on a dark disc
        a = np.asarray(img).copy()
        dark = (a[..., 3] > 0) & (a[..., 0] < 60) & (a[..., 1] < 60)
        a[dark] = (232, 206, 164, 150)
        img = Image.fromarray(a)
    img = img.resize((size, size), Image.Resampling.LANCZOS)
    inner = max(8, int(size * (0.62 if frame != "none" else 0.92)))
    glyph = G.render_glyph(g, "stamp", inner, seed=seed, ink=HINK)
    o = (size - inner) // 2
    img.alpha_composite(glyph, (o, o + (1 if frame == "house" and size >= 24 else 0)))
    return img


def pictogram_atlas():
    gl = G.map_glyphs() + [G.Glyph(k, n, "settlement", f) for k, n, f in G.TRIBE_MARKS]
    sizes = (32, 24, 16)
    cols = 12
    rows = math.ceil(len(gl) / cols)
    index = []
    for s in sizes:
        cell = s + 2
        atlas = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
        for i, g in enumerate(gl):
            atlas.alpha_composite(framed_stamp(g, s, i + 3), ((i % cols) * cell + 1, (i // cols) * cell + 1))
            if s == 32:
                index.append({"key": g.key, "label": g.label, "category": g.category, "frame": G.FRAMES.get(g.category, "circle"),
                              "cell": [i % cols, i // cols]})
        p = OUT4 / f"pictograms_stamp_{s}px_atlas.png"
        atlas.save(p)
        note(p, glyphs=len(gl), cell=cell)
    (OUT4 / "pictograms_index.json").write_text(json.dumps(index, indent=1), encoding="utf-8")
    # review sheet: every glyph at 32/24/16 at true size on the cloth, plus a 3x nearest zoom
    cell_w, cell_h = 150, 46
    rows = math.ceil(len(gl) / 6)
    W, H = 6 * cell_w + 20, rows * cell_h + 20
    sheet = seamless(A4.hide_texture(HIDE, 512, 512, seed=5)).resize((W, H)).convert("RGBA")
    d = ImageDraw.Draw(sheet)
    for i, g in enumerate(gl):
        x, y = 10 + (i % 6) * cell_w, 10 + (i // 6) * cell_h
        sheet.alpha_composite(framed_stamp(g, 32, i + 3), (x, y))
        sheet.alpha_composite(framed_stamp(g, 24, i + 3), (x + 36, y + 4))
        sheet.alpha_composite(framed_stamp(g, 16, i + 3), (x + 64, y + 8))
        d.text((x, y + 33), g.label[:22], font=font(10), fill=HINK)
    sheet = sheet.convert("RGB")
    sheet.save(OUT4 / "pictograms_review_1x.png")
    nearest(sheet.crop((0, 0, 470, 200)), 3).save(OUT4 / "pictograms_review_zoom3x.png")
    return len(gl)


def puff_waypoint():
    """Billowing-puff waypoint column: 12-frame sprite sheet, 48x128 per frame, plus reduced-motion still."""
    fw, fh, n = 48, 128, 12
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    frames = []
    for f in range(n):
        fr = Image.new("RGBA", (fw * 4, fh * 4), (0, 0, 0, 0))
        A4.smoke_column(fr, fw * 2, fh * 4 - 14, fh * 4 - 40, "puffs", t=f / n, scale=2.6)
        fr = fr.resize((fw, fh), Image.Resampling.LANCZOS)
        sheet.alpha_composite(fr, (f * fw, 0))
        frames.append(fr)
    p = OUT4 / "waypoint_puffs_sheet_48x128x12.png"
    sheet.save(p)
    note(p, frames=n, frame_px=[fw, fh])
    still = Image.new("RGBA", (fw * 4, fh * 4), (0, 0, 0, 0))
    A4.smoke_column(still, fw * 2, fh * 4 - 14, fh * 4 - 40, "puffs", still=True, scale=2.6)
    still.resize((fw, fh), Image.Resampling.LANCZOS).save(OUT4 / "waypoint_puffs_reduced_motion.png")
    # preview over the cloth at 3x
    bg = seamless(A4.hide_texture(HIDE, 512, 512, seed=5)).crop((0, 0, fw * 3, fh)).convert("RGBA")
    gif = []
    for fr in frames:
        b = bg.copy()
        b.alpha_composite(fr, (fw, 0))
        gif.append(nearest(b, 3))
    save_gif(gif, OUT4 / "waypoint_puffs_preview.gif", 90)
    return frames


def map_mock(puff_frame):
    """The approved style in a 1600x900 frame: map pane, legend and the puff waypoint at in-game size."""
    W, H = 1600, 900
    img = Image.new("RGBA", (W, H), INK + (255,))
    d = ImageDraw.Draw(img)
    mw, mh = 1240, 818
    # map pictograms use the framed stamps; everything else draw_map paints keeps its concept styling
    plain = G.render_glyph

    def framed(g, style, size, seed=1, transparent=True, ink=None, fill=None):
        if style == "framed":
            return framed_stamp(g, size, seed)
        return plain(g, style, size, seed, transparent, ink, fill)
    G.render_glyph = framed
    try:
        m = A4.draw_map(HIDE, "framed", mw, mh).convert("RGBA")
    finally:
        G.render_glyph = plain
    img.alpha_composite(m, (24, 58))
    d.rectangle([24, 58, 24 + mw, 58 + mh], outline=EDGE, width=2)
    d.text((24, 18), "WORLD MAP", font=font(22, True), fill=GOLD)
    d.text((200, 24), "M close · Wheel zoom · RMB waypoint · Rally Squad", font=font(14), fill=MUTED)
    # puff waypoint at its 48x128 in-game size, standing on the home camp area
    img.alpha_composite(puff_frame, (24 + int(mw * 0.62), 58 + int(mh * 0.47)))
    # legend: frame shapes stand for the place type
    lx = 24 + mw + 24
    d.text((lx, 62), "PLACE TYPES", font=font(15, True), fill=GOLD)
    samples = {"settlement": "home_camp", "structure": "watchtower", "landmark": "megalith", "shrine": "bone_shrine",
               "danger": "bone_cave", "crossing": "ford"}
    by_key = {g.key: g for g in G.map_glyphs()}
    y = 96
    for cat, key in samples.items():
        g = by_key.get(key) or next(x for x in G.map_glyphs() if x.category == cat)
        img.alpha_composite(framed_stamp(g, 32, 4), (lx, y))
        d.text((lx + 42, y + 2), cat.capitalize(), font=font(14, True), fill=BONE)
        d.text((lx + 42, y + 19), G.FRAMES[cat] + " frame", font=font(11), fill=MUTED)
        y += 48
    d.text((lx, y + 10), "Glyphs: 32 px valley · 24 px", font=font(11), fill=MUTED)
    d.text((lx, y + 26), "district · 16 px radar", font=font(11), fill=MUTED)
    out = img.convert("RGB")
    out.save(OUT4 / "map_mock_1600x900.png")
    note(OUT4 / "map_mock_1600x900.png")


def build_a4():
    OUT4.mkdir(parents=True, exist_ok=True)
    raw = A4.hide_texture(HIDE, 512, 512, seed=5)
    tile = seamless(raw)
    p = OUT4 / "barkcloth_tile_512.png"
    tile.save(p)
    note(p, tileable=True)
    tile.resize((256, 256), Image.Resampling.LANCZOS).save(OUT4 / "barkcloth_tile_256.png")
    note(OUT4 / "barkcloth_tile_256.png", tileable=True)
    # seam check: 2x2 repeat of the raw texture next to the tile
    for name, t in (("before", raw), ("after", tile)):
        rep = Image.new("RGB", (1024, 1024))
        for i in range(4):
            rep.paste(t, ((i % 2) * 512, (i // 2) * 512))
        rep.resize((512, 512), Image.Resampling.LANCZOS).save(OUT4 / f"barkcloth_repeat_{name}.png")
    n = pictogram_atlas()
    frames = puff_waypoint()
    map_mock(frames[3])
    return n


# ------------------------------------------------------------------ A8 interface and effects
def icon_atlas():
    gl = G.ui_glyphs()
    for s in (64, 32, 20):
        cell = s + 2
        cols = 8
        rows = math.ceil(len(gl) / cols)
        atlas = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
        for i, g in enumerate(gl):
            atlas.alpha_composite(G.render_glyph(g, "stamp", s, seed=i, ink=(40, 30, 22)), ((i % cols) * cell + 1, (i // cols) * cell + 1))
        p = OUT8 / f"icons_stamp_{s}px_atlas.png"
        atlas.save(p)
        note(p, icons=len(gl), cell=cell)
    # review: true size on the HUD surface
    W = 8 * 150 + 20
    rows = math.ceil(len(gl) / 8)
    sheet = Image.new("RGBA", (W, rows * 96 + 20), INK + (255,))
    d = ImageDraw.Draw(sheet)
    for i, g in enumerate(gl):
        x, y = 10 + (i % 8) * 150, 10 + (i // 8) * 96
        d.rounded_rectangle([x, y, x + 140, y + 86], radius=6, fill=SURFACE, outline=EDGE)
        sheet.alpha_composite(G.render_glyph(g, "stamp", 64, seed=i, ink=(40, 30, 22)), (x + 4, y + 4))
        sheet.alpha_composite(G.render_glyph(g, "stamp", 32, seed=i, ink=(40, 30, 22)), (x + 72, y + 6))
        sheet.alpha_composite(G.render_glyph(g, "stamp", 20, seed=i, ink=(40, 30, 22)), (x + 108, y + 12))
        d.text((x + 72, y + 66), g.label[:12], font=font(11), fill=BONE)
    sheet.convert("RGB").save(OUT8 / "icons_review_1x.png")
    return len(gl)


def hud_mock():
    """Twin-bar chieftain readout at 1x in a 1600x900 frame over an A1 valley blockout render."""
    W, H = 1600, 900
    bg_src = A1 / "valley_B_eye.png"
    bg = Image.open(bg_src).convert("RGB") if bg_src.exists() else Image.new("RGB", (W, H), (90, 96, 80))
    bg = bg.resize((W // 2, H // 2), Image.Resampling.LANCZOS)
    img = psx(bg, upscale=2).convert("RGBA")
    d = ImageDraw.Draw(img)
    gl = {g.key: g for g in G.ui_glyphs()}
    # resource strip, top left, for context
    d.rounded_rectangle([16, 12, 620, 48], radius=6, fill=SURFACE + (230,), outline=EDGE)
    d.text((30, 20), "Food 42   Wood 31   Flint 12   Hide 6   Day 3 · Dusk", font=font(16, True), fill=BONE)
    # chieftain readout, bottom left, above the combat dock
    x0, y0 = 16, H - 168
    d.rounded_rectangle([x0, y0, x0 + 360, y0 + 120], radius=8, fill=SURFACE + (235,), outline=EDGE, width=2)
    d.ellipse([x0 + 12, y0 + 14, x0 + 92, y0 + 94], fill=(70, 56, 40), outline=GOLD, width=2)
    d.text((x0 + 104, y0 + 12), "Chieftain Orra", font=font(16, True), fill=BONE)
    for k, (lab, frac, col) in enumerate((("HP", 0.72, (180, 60, 48)), ("Stamina", 0.34, (214, 168, 70)))):
        yy = y0 + 44 + k * 26
        d.text((x0 + 104, yy - 2), lab, font=font(13), fill=MUTED)
        d.rounded_rectangle([x0 + 172, yy, x0 + 344, yy + 14], radius=3, fill=(16, 20, 16), outline=EDGE)
        d.rounded_rectangle([x0 + 173, yy + 1, x0 + 173 + int(170 * frac), yy + 13], radius=3, fill=col)
    for i, w in enumerate(("wound_bleeding", "wound_arm")):
        img.alpha_composite(G.render_glyph(gl[w], "stamp", 20, seed=i, ink=(40, 30, 22)), (x0 + 104 + i * 26, y0 + 94))
    # combat dock, bottom centre
    dx = W // 2 - 300
    d.rounded_rectangle([dx, H - 70, dx + 600, H - 14], radius=8, fill=SURFACE + (235,), outline=EDGE)
    for i, lab in enumerate(("1", "2", "3", "F1 Attack", "F2 Hold", "F6 Guard", "H Warhorn")):
        d.text((dx + 16 + i * 82, H - 52), lab, font=font(13, True), fill=BONE)
    # radar placeholder, upper right
    d.ellipse([W - 236, 12, W - 16, 232], fill=(28, 32, 28, 220), outline=GOLD, width=2)
    d.text((W - 168, 112), "Valley Radar", font=font(13), fill=MUTED)
    img.convert("RGB").save(OUT8 / "hud_twin_bars_1600x900.png")
    note(OUT8 / "hud_twin_bars_1600x900.png", backdrop=str(bg_src.relative_to(REPO)).replace("\\", "/"))
    nearest(img.crop((0, H - 180, 400, H)).convert("RGB"), 2).save(OUT8 / "hud_twin_bars_zoom2x.png")


def wound_masks():
    """Painted wound overlays at 64x64: colour plus alpha, ready to blend over any base texture."""
    wounds = ["bruise", "cut", "puncture"]
    gores = ["reduced", "full"]
    atlas = Image.new("RGBA", (64 * len(wounds), 64 * len(gores)), (0, 0, 0, 0))
    for wi, w in enumerate(wounds):
        for gi, gore in enumerate(gores):
            base = np.full((64, 64, 3), 128.0, np.float32)
            hurt = base.copy()
            wound_overlay(hurt, "skin", w, "painted", gore)
            diff = np.abs(hurt - base).max(axis=2)
            alpha = np.clip(diff / 90.0, 0, 1)
            col = np.where(alpha[..., None] > 0, (hurt - base * (1 - alpha[..., None])) / np.maximum(alpha[..., None], 1e-3), 0)
            rgba = np.dstack([np.clip(col, 0, 255), alpha * 255]).astype(np.uint8)
            atlas.alpha_composite(Image.fromarray(rgba, "RGBA"), (wi * 64, gi * 64))
    p = OUT8 / "wound_masks_painted_64_atlas.png"
    atlas.save(p)
    note(p, layout="columns bruise/cut/puncture, rows reduced/full gore")
    # preview: the overlay atlas blended on each base at 3x
    kinds = ["skin", "fur", "scale", "hide"]
    prev = Image.new("RGB", (64 * 7 * 3 + 120, 64 * 4 * 3 + 40), INK)
    d = ImageDraw.Draw(prev)
    for r, kind in enumerate(kinds):
        base = Image.fromarray(np.clip(base_tex(kind, seed=r + 1), 0, 255).astype(np.uint8)).convert("RGBA")
        cells = [base]
        for wi in range(3):
            for gi in range(2):
                b = base.copy()
                b.alpha_composite(atlas.crop((wi * 64, gi * 64, wi * 64 + 64, gi * 64 + 64)))
                cells.append(b)
        for c, cell in enumerate(cells):
            prev.paste(nearest(cell.convert("RGB"), 3), (120 + c * 192, 30 + r * 192))
        d.text((12, 30 + r * 192 + 86), kind.capitalize(), font=font(15, True), fill=BONE)
    for c, lab in enumerate(["base"] + [f"{w} {g}" for w in wounds for g in gores]):
        d.text((120 + c * 192, 6), lab, font=font(12, True), fill=GOLD)
    prev.save(OUT8 / "wound_masks_preview_3x.png")


def sheet_and_gif(frames, name, bg=None, k=2, ms=80):
    fw, fh = frames[0].size
    sheet = Image.new("RGBA", (fw * len(frames), fh), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        sheet.alpha_composite(fr, (i * fw, 0))
    p = OUT8 / f"{name}_sheet_{fw}x{fh}x{len(frames)}.png"
    sheet.save(p)
    note(p, frames=len(frames), frame_px=[fw, fh])
    gif = []
    for fr in frames:
        b = (bg.copy() if bg is not None else Image.new("RGBA", (fw, fh), (60, 66, 56, 255))).convert("RGBA")
        b.alpha_composite(fr)
        gif.append(nearest(b, k))
    save_gif(gif, OUT8 / f"{name}_preview.gif", ms)
    frames[len(frames) // 3].save(OUT8 / f"{name}_reduced_motion.png")


def puff_smoke():
    """Hearth and chimney puff smoke: 16 frames at 64x96, grey puffs rising and widening."""
    frames = []
    for f in range(16):
        S = 4
        fr = Image.new("RGBA", (64 * S, 96 * S), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        for i in range(7):
            p = ((i / 7) + f / 16 / 7 * 7 / 7 * 1.0 * (1 / 1)) % 1.0
            p = ((i + f / 16) / 7) % 1.0
            y = (92 - p * 84) * S
            r = (6 + p * 16) * S
            x = (32 + math.sin(i * 2.1 + p * 3) * 6 * p) * S
            a = int(200 * (1 - p) ** 0.9)
            g = int(150 + 50 * p)
            d.ellipse([x - r, y - r, x + r, y + r], fill=(g, g - 4, g - 10, a))
        frames.append(fr.filter(ImageFilter.GaussianBlur(3)).resize((64, 96), Image.Resampling.LANCZOS))
    sheet_and_gif(frames, "fx_puff_smoke", k=3)


def shrine_smoke_embers():
    """R3 shrine activation: smoke ring with rising embers, 24 frames at 128x128 on transparency."""
    frames = []
    rng0 = random.Random(5)
    embers = [(rng0.uniform(-40, 40), rng0.uniform(0, 1), rng0.uniform(0.8, 1.3)) for _ in range(18)]
    for f in range(24):
        t = f / 24
        S = 4
        fr = Image.new("RGBA", (128 * S, 128 * S), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        r = (22 + t * 44) * S
        a = int(210 * (1 - t))
        d.ellipse([64 * S - r, 70 * S - r * 0.4, 64 * S + r, 70 * S + r * 0.4], outline=(120, 116, 110, a), width=8 * S)
        fr = fr.filter(ImageFilter.GaussianBlur(4))
        d = ImageDraw.Draw(fr)
        for x0, ph, sp in embers:
            p = (t * sp + ph) % 1.0
            x = (64 + x0 + math.sin(p * 7 + x0) * 4) * S
            y = (120 - p * 110) * S
            col = (255, int(120 + 90 * (1 - p)), 50, int(255 * (1 - p * 0.7)))
            d.rectangle([x, y, x + 2 * S, y + 2 * S], fill=col)
        frames.append(fr.resize((128, 128), Image.Resampling.LANCZOS))
    bg = Image.new("RGBA", (128, 128), (52, 58, 48, 255))
    bd = ImageDraw.Draw(bg)
    bd.ellipse([24, 104, 104, 124], fill=(78, 70, 54))
    bd.ellipse([58, 52, 70, 64], fill=(226, 216, 190))
    bd.rectangle([62, 62, 66, 112], fill=(214, 204, 176))
    bd.rectangle([52, 74, 76, 78], fill=(214, 204, 176))
    sheet_and_gif(frames, "fx_shrine_smoke_embers", bg=bg, k=3)


def lava_embers_sparse():
    """L1 sparse lava embers: 24 frames at 128x128, particles only, looping."""
    rng0 = random.Random(9)
    parts = [(rng0.uniform(8, 120), rng0.uniform(0, 1), rng0.uniform(0.6, 1.4)) for _ in range(12)]
    frames = []
    for f in range(24):
        t = f / 24
        fr = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        for x0, ph, sp in parts:
            p = (t * sp + ph) % 1.0
            x = x0 + math.sin(p * 6 + x0) * 4
            y = 124 - p * 120
            a = 1 - p
            d.rectangle([x, y, x + 1, y + 1], fill=(255, int(120 + 100 * a), int(40 * a), int(255 * (0.4 + 0.6 * a))))
        frames.append(fr)
    bg = Image.new("RGBA", (128, 128), (30, 26, 24, 255))
    bd = ImageDraw.Draw(bg)
    for y in range(84, 128):
        k = (y - 84) / 44
        bd.line([(0, y), (128, y)], fill=(int(60 + 140 * k), int(30 + 40 * k), 20, 255))
    sheet_and_gif(frames, "fx_lava_embers_sparse", bg=bg, k=3, ms=70)


def build_a8():
    OUT8.mkdir(parents=True, exist_ok=True)
    n = icon_atlas()
    hud_mock()
    wound_masks()
    puff_smoke()
    shrine_smoke_embers()
    lava_embers_sparse()
    return n


def main():
    n4 = build_a4()
    n8 = build_a8()
    for out in (OUT4, OUT8):
        stats = {k: v for k, v in STATS.items() if k.startswith(str(out.relative_to(REPO)).replace("\\", "/"))}
        (out / "sheet_stats.json").write_text(json.dumps(stats, indent=1), encoding="utf-8")
    print(f"GAME SIZE SHEETS OK pictograms={n4} icons={n8} files={len(STATS)}")


if __name__ == "__main__":
    main()
