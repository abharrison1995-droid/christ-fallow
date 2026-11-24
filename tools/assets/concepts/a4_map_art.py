"""A4 Map art concepts: hide textures, pictogram sheets, a full map mock, zoom bands and the smoke column.

Run with the system Python (Pillow + numpy):
  python tools/assets/concepts/a4_map_art.py
Writes to captures/galleries/a4_map_art_concept/. The geography is illustrative, not the G1 layout.
"""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter, ImageFont

sys.path.insert(0, str(Path(__file__).resolve().parent))
import glyphs as G  # noqa: E402

REPO = Path(__file__).resolve().parents[3]
OUT = REPO / "captures" / "galleries" / "a4_map_art_concept"


def font(size, bold=False):
    import os
    fdir = Path(os.environ.get("WINDIR", "C:/Windows")) / "Fonts"
    for name in (("segoeuib.ttf", "arialbd.ttf") if bold else ("segoeui.ttf", "arial.ttf")):
        if (fdir / name).exists():
            return ImageFont.truetype(str(fdir / name), size)
    return ImageFont.load_default()


# ---------------------------------------------------------------- noise and hides
def fbm(w, h, seed, octaves=5, base=6, persistence=0.5):
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), np.float32)
    amp, total = 1.0, 0.0
    for o in range(octaves):
        cells = base * (2 ** o)
        g = rng.random((cells + 1, int(cells * w / h) + 1)).astype(np.float32)
        im = Image.fromarray((g * 255).astype(np.uint8)).resize((w, h), Image.Resampling.BICUBIC)
        out += np.asarray(im, np.float32) / 255.0 * amp
        total += amp
        amp *= persistence
    return out / total


HIDES = {
    "vellum": {"label": "Pale vellum", "base": (214, 190, 150), "dark": (168, 136, 96), "fibre": 0.25, "stitch": False,
               "ink": (40, 30, 22), "note": "Light, high-contrast ground. Charcoal and ochre both read strongly."},
    "smoked": {"label": "Smoked hide", "base": (150, 112, 76), "dark": (92, 64, 42), "fibre": 0.3, "stitch": False,
               "ink": (28, 20, 14), "note": "Darker and moodier. Needs bone-white or light ochre accents for contrast."},
    "patchwork": {"label": "Stitched patchwork", "base": (196, 166, 122), "dark": (146, 112, 76), "fibre": 0.22, "stitch": True,
                  "ink": (40, 30, 22), "note": "Panels of different hides stitched together. Seams can hint at region borders."},
    "barkcloth": {"label": "Ochre-washed bark cloth", "base": (196, 150, 98), "dark": (150, 98, 58), "fibre": 0.55, "stitch": False,
                  "ink": (46, 28, 18), "note": "Warm ochre wash with horizontal fibres. Most painterly; busier behind small glyphs."},
}


def hide_texture(key, w, h, seed=2):
    spec = HIDES[key]
    n = fbm(w, h, seed, octaves=6, base=4)
    pores = fbm(w, h, seed + 1, octaves=2, base=90)
    a = np.zeros((h, w, 3), np.float32)
    base = np.array(spec["base"], np.float32)
    dark = np.array(spec["dark"], np.float32)
    t = np.clip((n - 0.3) * 1.6, 0, 1)[..., None]
    a = base * (1 - t * 0.38) + dark * (t * 0.38)
    a *= (0.94 + pores[..., None] * 0.1)
    if key == "barkcloth":
        rng = np.random.default_rng(seed)
        fib = rng.random((h, 1)).astype(np.float32)
        fib = np.repeat(fib, w, axis=1)
        fib = np.asarray(Image.fromarray((fib * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.6)), np.float32) / 255
        a *= (0.88 + fib[..., None] * 0.2)
    else:
        rng = np.random.default_rng(seed + 3)
        streak = rng.random((h // 3 + 1, w // 40 + 1)).astype(np.float32)
        streak = np.asarray(Image.fromarray((streak * 255).astype(np.uint8)).resize((w, h), Image.Resampling.BICUBIC), np.float32) / 255
        a *= (1 - spec["fibre"] * 0.15 + streak[..., None] * spec["fibre"] * 0.3)
    # stains
    st = fbm(w, h, seed + 7, octaves=3, base=3)
    a *= (1 - np.clip((st - 0.66) * 1.6, 0, 0.14))[..., None]
    # edge darkening
    yy, xx = np.mgrid[0:h, 0:w]
    edge = np.minimum(np.minimum(xx, w - 1 - xx), np.minimum(yy, h - 1 - yy)).astype(np.float32)
    edge = np.clip(edge / (min(w, h) * 0.12), 0, 1)
    a *= (0.74 + 0.26 * edge)[..., None]
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")
    if spec["stitch"]:
        d = ImageDraw.Draw(img)
        rng = random.Random(seed)
        seams = [[(0, h * 0.42), (w * 0.3, h * 0.38), (w * 0.55, h * 0.47), (w, h * 0.41)],
                 [(w * 0.52, 0), (w * 0.49, h * 0.47)], [(w * 0.3, h * 0.38), (w * 0.34, h)]]
        for k, seam in enumerate(seams):
            # tint one panel
            for i in range(len(seam) - 1):
                a0, b0 = seam[i], seam[i + 1]
                L = math.dist(a0, b0)
                for j in range(int(L / 9)):
                    t = j * 9 / L
                    x = a0[0] + (b0[0] - a0[0]) * t
                    y = a0[1] + (b0[1] - a0[1]) * t
                    nx, ny = -(b0[1] - a0[1]) / L, (b0[0] - a0[0]) / L
                    d.line([(x - nx * 4, y - ny * 4), (x + nx * 4, y + ny * 4)], fill=(96, 70, 44), width=2)
                d.line([a0, b0], fill=tuple(int(c * 0.8) for c in HIDES[key]["dark"]), width=1)
    return img


# ---------------------------------------------------------------- illustrative world
W_WORLD, H_WORLD = 1000.0, 660.0
MOUNTAINS = [(120, 120, 90, 1.0), (860, 140, 110, 1.1), (520, 300, 60, 0.5)]
RIDGES = [([(20, 200), (110, 150), (190, 110), (330, 60), (420, 20)], 34, 1.0),
          ([(760, 20), (820, 120), (930, 220), (990, 380)], 40, 1.1),
          ([(700, 640), (790, 560), (880, 520), (990, 520)], 30, 0.8),
          ([(470, 250), (540, 290), (600, 300)], 22, 0.45),
          ([(0, 600), (60, 560), (120, 540)], 26, 0.6)]


def _seg_dist(px, py, a, b):
    ax, ay = a
    bx, by = b
    dx, dy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - ax - t * dx, py - ay - t * dy)
VOLCANO = (860, 140)
RIVER = [(-20, 250), (120, 280), (250, 330), (360, 360), (470, 350), (560, 400), (650, 450), (740, 470), (860, 600), (900, 700)]
LAKE = (650, 220, 70, 45)
FORD = [(360, 360), (650, 450)]
PASSES = [(160, 150), (920, 300)]
HOME = (470, 420)
CAMPS = [("Sun-Stalkers", (230, 470), "sun_stalkers"), ("Swift-Fang Clan", (700, 250), "swift_fang"),
         ("Earth-Root Tribe", (150, 60), "earth_root"), ("Crag-Goliaths", (880, 80), "crag_goliaths")]
FOREST_C = (210, 520)


def height(x, y):
    h = 0.0
    for pts, r, a in RIDGES:
        dmin = min(_seg_dist(x, y, pts[i], pts[i + 1]) for i in range(len(pts) - 1))
        h += a * math.exp(-(dmin * dmin) / (2 * r * r))
    mx, my = VOLCANO
    h += 1.2 * math.exp(-((x - mx) ** 2 + (y - my) ** 2) / (2 * 45 * 45))
    return h


def forest_mask(x, y):
    d = math.hypot(x - FOREST_C[0], (y - FOREST_C[1]) * 1.3)
    return d < 170 + 25 * math.sin(x * 0.05) + 15 * math.cos(y * 0.07)


def draw_map(hide_key: str, style: str, out_w: int, out_h: int, view=(0, 0, W_WORLD, H_WORLD), lod="valley",
             fog=True, seed=3, labels=True):
    """Render the illustrative map in a view rectangle (world units) at a level of detail."""
    vx, vy, vw, vh = view
    sx, sy = out_w / vw, out_h / vh

    def T(p):
        return ((p[0] - vx) * sx, (p[1] - vy) * sy)

    ink = HIDES[hide_key]["ink"]
    base = hide_texture(hide_key, out_w, out_h, seed=seed)
    layer = Image.new("RGBA", (out_w, out_h), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    rng = random.Random(seed)
    zoom = sx  # px per world unit

    # water: river and lake painted
    water = (84, 112, 120, 150)
    rw = max(5, int(7 * zoom))
    pts = [T(p) for p in RIVER]
    d.line(pts, fill=water, width=rw + 8, joint="curve")
    d.line(pts, fill=(74, 100, 112, 200), width=rw, joint="curve")
    for k in (-1, 1):
        off = [(x, y + k * (rw / 2 + 3)) for x, y in pts]
        d.line(off, fill=ink + (150,), width=1, joint="curve")
    lx, ly, lrx, lry = LAKE
    box = [T((lx - lrx, ly - lry)), T((lx + lrx, ly + lry))]
    d.ellipse(box, fill=(84, 112, 120, 165), outline=ink + (170,), width=2)
    for i in range(3):
        cx, cy = T((lx - 30 + i * 30, ly - 5 + (i % 2) * 15))
        d.arc([cx - 10, cy - 4, cx + 10, cy + 4], 200, 340, fill=(220, 220, 200, 120), width=1)
    # lava channels near volcano
    lava = [(860, 140), (880, 190), (870, 240), (900, 290)]
    d.line([T(p) for p in lava], fill=(196, 70, 30, 230), width=max(3, int(4 * zoom)), joint="curve")

    # hachures on slopes
    step = 9.0 / zoom if lod != "valley" else 11.0 / zoom
    yy = vy
    while yy < vy + vh:
        xx = vx
        while xx < vx + vw:
            jx, jy = xx + rng.uniform(-step * 0.3, step * 0.3), yy + rng.uniform(-step * 0.3, step * 0.3)
            e = 2.0
            gx = (height(jx + e, jy) - height(jx - e, jy)) / (2 * e)
            gy = (height(jx, jy + e) - height(jx, jy - e)) / (2 * e)
            g = math.hypot(gx, gy)
            if g > 0.004:
                L = min(13, 3 + g * 380) / zoom
                ux, uy = -gx / g, -gy / g
                a = T((jx, jy))
                b = T((jx + ux * L, jy + uy * L))
                d.line([a, b], fill=ink + (int(min(225, 70 + g * 4200)),), width=1 if lod == "valley" else 2)
            xx += step
        yy += step
    # ridge crests
    for pts, r, a in RIDGES:
        for i in range(len(pts) - 1):
            for t in (0.25, 0.75):
                c = T((pts[i][0] + (pts[i + 1][0] - pts[i][0]) * t, pts[i][1] + (pts[i + 1][1] - pts[i][1]) * t))
                d.polygon([(c[0] - 7, c[1] + 5), (c[0], c[1] - 8), (c[0] + 7, c[1] + 5)], fill=ink + (170,))
    # volcano
    c = T(VOLCANO)
    d.polygon([(c[0] - 16, c[1] + 12), (c[0] - 6, c[1] - 6), (c[0] + 6, c[1] - 6), (c[0] + 16, c[1] + 12)], fill=(120, 50, 30, 220))
    # forest stipple
    fstep = 13.0 / zoom
    yy = vy
    while yy < vy + vh:
        xx = vx
        while xx < vx + vw:
            jx, jy = xx + rng.uniform(-fstep * 0.4, fstep * 0.4), yy + rng.uniform(-fstep * 0.4, fstep * 0.4)
            if forest_mask(jx, jy):
                a = T((jx, jy))
                r = 3 if lod == "valley" else 4
                d.ellipse([a[0] - r, a[1] - r - 2, a[0] + r, a[1] + r - 2], outline=(56, 78, 40, 210), width=1)
                d.line([(a[0], a[1] + r - 2), (a[0], a[1] + r + 2)], fill=(56, 60, 36, 200), width=1)
            xx += fstep
        yy += fstep

    # region labels (valley band)
    lf = font(int(15 * (1.0 if lod == "valley" else 1.1)), True)
    if labels:
        for name, p in (("SUN-STALKER FOREST", (180, 600)), ("RIVER VALLEY", (430, 470)), ("ASHEN BADLANDS", (840, 30)),
                        ("STONE RIDGES", (110, 25)), ("SWIFT LAKESHORE", (620, 170))):
            a = T(p)
            if 0 <= a[0] < out_w and 0 <= a[1] < out_h:
                d.text(a, name, font=lf, fill=ink + (200,))

    # pictograms (map items), sized in screen px
    gm = {g.key: g for g in G.map_glyphs()}
    tm = {k: G.Glyph(k, n, "settlement", f) for k, n, f in G.TRIBE_MARKS}
    gsize = 30 if lod == "valley" else 36

    def place(key, wp, size=None, label=None, glyph=None):
        a = T(wp)
        s = size or gsize
        if not (-s < a[0] < out_w + s and -s < a[1] < out_h + s):
            return
        g = glyph or gm[key]
        im = G.render_glyph(g, style, s, seed=hash(key) % 997, ink=ink)
        layer.alpha_composite(im, (int(a[0] - s / 2), int(a[1] - s / 2)))
        if label and labels:
            f = font(12 if lod == "valley" else 13, True)
            d.text((a[0] + s / 2 + 2, a[1] - 8), label, font=f, fill=ink + (230,))

    place("home_camp", HOME, gsize + 8, "Home")
    for i, (name, p, mark) in enumerate(CAMPS):
        place("rival_camp" if i < 2 else "rival_last_known", p, gsize + 4, name)
        if lod != "valley":
            place(None, (p[0] - 14 / zoom * 2, p[1] + 20 / zoom * 2), 20, glyph=tm[mark])
    for f in FORD:
        place("ford", f)
    for p in PASSES:
        place("pass", p)
    place("volcano", (850, 175), label="Fire Mountain")
    place("bone_cave", (300, 210), label="Bone cave" if lod != "valley" else None)
    place("great_tree", (180, 560), label="Grandmother Tree")
    place("waterfall", (740, 470), label="Falls" if lod != "valley" else None)
    if lod != "valley":
        place("bone_shrine_armed", (560, 520), label="Bone shrine")
        place("ritual_dormant", (390, 260), label="Ritual site")
        place("hot_spring", (600, 330), label="Hot spring")
        place("megalith", (330, 300))
        place("apex_lair", (100, 360), label="Apex lair")
        place("outpost_player", (560, 180), label="Outpost")
        place("antler_beacon", (372, 385))
        place("obsidian_spent", (810, 220))
        place("watchtower", (500, 395))
        place("weir", (452, 362))
        place("tar_pit", (720, 360))
        place("vista", (280, 140))
    if lod == "close":
        # building footprints around home
        for dx, dy, w_, h_ in ((-20, -12, 10, 8), (12, -14, 9, 9), (-8, 14, 12, 7), (18, 10, 8, 8), (-26, 6, 7, 7)):
            a = T((HOME[0] + dx, HOME[1] + dy))
            b = T((HOME[0] + dx + w_, HOME[1] + dy + h_))
            d.rectangle([a, b], outline=ink + (220,), width=2, fill=(160, 120, 80, 90))
        place("hostile_contact", (505, 470), 18)
        place("hostile_contact", (512, 478), 18)
        place("hostile_contact", (498, 482), 18)

    # route and unknown ground
    route = [HOME, (420, 400), (365, 362), (300, 330), (250, 300)]
    unknown = [(250, 300), (190, 240), (150, 150)]
    rp = [T(p) for p in route]
    d.line(rp, fill=(176, 92, 44, 255), width=4, joint="curve")
    for seg in G._dash_segments([T(p) for p in unknown], 9, 8):
        d.line(seg, fill=(176, 92, 44, 255), width=3)
    tag_at = T((250, 300))
    tf = font(12, True)
    d.rounded_rectangle([tag_at[0] + 6, tag_at[1] - 30, tag_at[0] + 118, tag_at[1] - 10], radius=4, fill=(21, 25, 23, 220))
    d.text((tag_at[0] + 12, tag_at[1] - 29), "1.9 km · 5 min", font=tf, fill=(241, 233, 216, 255))
    ua = T((190, 240))
    d.text((ua[0] + 10, ua[1] - 6), "unknown ground", font=font(11), fill=ink + (220,))

    # compose fog: unexplored = blank hide, explored = faded, sight = full
    img = base.convert("RGBA")
    if fog:
        yy, xx = np.mgrid[0:out_h, 0:out_w]
        wx = vx + xx / sx
        wy = vy + yy / sy
        explored = (np.hypot(wx - HOME[0], (wy - HOME[1]) * 1.1) < 330) | (np.hypot(wx - 230, wy - 470) < 150) | \
                   (np.hypot(wx - 700, wy - 260) < 120)
        sight = np.hypot(wx - HOME[0], wy - HOME[1]) < 140
        ex = Image.fromarray((explored * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))
        si = Image.fromarray((sight * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(6))
        faded = layer.copy()
        a = faded.getchannel("A").point(lambda v: int(v * 0.8))
        faded.putalpha(ImageChops.multiply(a, ex))
        # desaturate faded
        fr = faded.convert("LA").convert("RGBA")
        fr.putalpha(faded.getchannel("A"))
        img.alpha_composite(fr)
        live = layer.copy()
        live.putalpha(ImageChops.multiply(layer.getchannel("A"), si))
        img.alpha_composite(live)
        # sight edge
        dd = ImageDraw.Draw(img)
        c = T(HOME)
        r = 150 * sx
        dd.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], outline=(241, 233, 216, 110), width=1)
    else:
        img.alpha_composite(layer)

    # crisp functional overlays on top
    ov = ImageDraw.Draw(img)
    chief = G.Glyph("c", "", "nav", G.g_chieftain)
    wp = G.Glyph("w", "", "nav", G.g_waypoint)
    ra = G.Glyph("r", "", "nav", G.g_rally)
    for g_, p, s, col in ((chief, (462, 412), 26, (241, 233, 216)), (wp, (150, 150), 44, (214, 148, 78)),
                          (ra, (330, 300), 30, (120, 200, 150))):
        a = T(p)
        im = G.render_glyph(g_, "stamp", s, ink=(21, 25, 23), fill=col)
        img.alpha_composite(im, (int(a[0] - s / 2), int(a[1] - s / 2)))
    sq = gm["squad_hold"]
    a = T((340, 312))
    img.alpha_composite(G.render_glyph(sq, "token", 30), (int(a[0] + 10), int(a[1] - 4)))
    hg = gm["hostile_group"]
    a = T((330, 520))
    img.alpha_composite(G.render_glyph(hg, "token", 30), (int(a[0] - 15), int(a[1] - 15)))
    return img.convert("RGB")


# ---------------------------------------------------------------- sheets
def pictogram_sheet(style, hide_key="vellum"):
    gl = G.map_glyphs()
    cats = {}
    for g in gl:
        cats.setdefault(g.category, []).append(g)
    tribes = [G.Glyph(k, n, "settlement", f) for k, n, f in G.TRIBE_MARKS]
    cats["tribe marks"] = tribes
    order = ["settlement", "tribe marks", "structure", "landmark", "shrine", "danger", "crossing", "unit", "alert", "nav"]
    titles = {"settlement": "Settlements and outposts", "tribe marks": "Rival tribe marks (hover card, District zoom)",
              "structure": "Notable structures", "landmark": "Landmark types", "shrine": "Shrines: armed · dormant · spent",
              "danger": "Caves, lairs and apex creatures", "crossing": "Crossings", "unit": "Squads (tally = squad number, tick = order) and herds",
              "alert": "Hostiles, raids and the four alerts", "nav": "Chieftain, waypoint, rally, objective, route"}
    cell_w, cell_h = 150, 112
    cols = 8
    rows = sum(math.ceil(len(cats[c]) / cols) for c in order)
    W = cols * cell_w + 40
    H = rows * cell_h + len(order) * 34 + 30
    bg = hide_texture(hide_key, W, H, seed=9).convert("RGBA")
    d = ImageDraw.Draw(bg)
    ink = HIDES[hide_key]["ink"]
    y = 18
    for c in order:
        d.text((22, y), titles[c].upper(), font=font(15, True), fill=ink)
        y += 28
        items = cats[c]
        for i, g in enumerate(items):
            x = 20 + (i % cols) * cell_w
            yy = y + (i // cols) * cell_h
            big = G.render_glyph(g, style, 56, seed=i + 3, ink=ink)
            med = G.render_glyph(g, style, 32, seed=i + 3, ink=ink)
            sm = G.render_glyph(g, style, 20, seed=i + 3, ink=ink)
            bg.alpha_composite(big, (x + 4, yy + 2))
            bg.alpha_composite(med, (x + 66, yy + 14))
            bg.alpha_composite(sm, (x + 104, yy + 20))
            lab = g.label + (f" · {g.state}" if g.state and g.category == "shrine" else "")
            d.text((x + 4, yy + 62), lab, font=font(12), fill=ink)
        y += math.ceil(len(items) / cols) * cell_h + 6
    return bg.convert("RGB")


# ---------------------------------------------------------------- smoke column concept paintings
def landscape(w, h, seed=4):
    img = Image.new("RGB", (w, h))
    a = np.zeros((h, w, 3), np.float32)
    top = np.array((150, 170, 176), np.float32)
    hor = np.array((214, 206, 186), np.float32)
    for y in range(h):
        t = min(1, y / (h * 0.55))
        a[y] = top * (1 - t) + hor * t
    img = Image.fromarray(a.astype(np.uint8))
    d = ImageDraw.Draw(img)
    rng = random.Random(seed)
    for layer, (col, base_y, amp) in enumerate((((150, 158, 150), 0.5, 40), ((112, 128, 104), 0.6, 26), ((86, 104, 66), 0.72, 14))):
        pts = [(0, h)]
        for x in range(0, w + 20, 20):
            pts.append((x, h * base_y - amp * math.sin(x * 0.01 + layer * 2) - rng.uniform(0, amp * 0.4)))
        pts.append((w, h))
        d.polygon(pts, fill=col)
    for i in range(30):
        x = rng.uniform(0, w)
        y = h * 0.72 + rng.uniform(-6, 8)
        d.polygon([(x - 5, y + 6), (x, y - 14), (x + 5, y + 6)], fill=(60, 84, 48))
    return img


def smoke_column(img, x, base_y, height, variant, t=0.0, still=False, scale=1.0):
    """Draw the waypoint column into img (RGBA composite)."""
    w, h = img.size
    over = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    rng = random.Random(7)
    phase = 0.0 if still else t
    if variant == "ribbon":
        for i in range(60):
            f = i / 60
            y = base_y - f * height
            off = math.sin(f * 7 + phase * 6.28) * 10 * f * scale
            r = (5 + f * 14) * scale
            col = (206, 132, 64, int(220 * (1 - f * 0.7)))
            d.ellipse([x + off - r, y - r * 0.6, x + off + r, y + r * 0.6], fill=col)
    elif variant == "puffs":
        for i in range(14):
            f = ((i / 14) + (0 if still else phase * 0.25)) % 1.0
            y = base_y - f * height
            r = (8 + f * 22) * scale
            off = math.sin(i * 1.7) * 6 * f * scale
            col = (190 + int(30 * (1 - f)), 120, 60, int(200 * (1 - f) ** 0.8))
            d.ellipse([x + off - r, y - r, x + off + r, y + r], fill=col)
        for i in range(8):
            ex = x + rng.uniform(-8, 8) * scale
            ey = base_y - rng.uniform(0, 30) * scale - (0 if still else (phase * 80 + i * 13) % 40)
            d.ellipse([ex - 1.5, ey - 1.5, ex + 1.5, ey + 1.5], fill=(255, 190, 90, 230))
        d.ellipse([x - 9 * scale, base_y - 4 * scale, x + 9 * scale, base_y + 4 * scale], fill=(255, 140, 50, 200))
    else:  # banded pillar
        width = 12 * scale
        d.rectangle([x - width, base_y - height, x + width, base_y], fill=(204, 128, 62, 205))
        for k in range(5):
            yy = base_y - height + ((k * height / 5) + (0 if still else phase * height / 5)) % height
            d.rectangle([x - width, yy, x + width, yy + 5 * scale], fill=(240, 196, 128, 230))
        d.ellipse([x - width, base_y - height - width * 0.6, x + width, base_y - height + width * 0.6], fill=(204, 128, 62, 205))
    blurred = over.filter(ImageFilter.GaussianBlur(1.2 if variant != "pillar" else 0.4))
    img.alpha_composite(blurred)
    return img


def smoke_concepts():
    out = []
    for variant, title in (("ribbon", "Twisting ochre ribbon"), ("puffs", "Billowing puffs over an ember bed"),
                           ("pillar", "Banded ochre pillar")):
        for dist, (x, base, hgt, sc) in (("far", (420, 230, 170, 0.6), ), ("near", (300, 300, 260, 1.4), )) if False else \
                (("far", (420, 232, 160, 0.55)), ("near", (300, 300, 270, 1.5))):
            img = landscape(640, 360).convert("RGBA")
            smoke_column(img, x, base, hgt, variant, t=0.3, scale=sc)
            if dist == "near":
                # HUD distance tag mock
                d = ImageDraw.Draw(img)
                d.rounded_rectangle([272, 18, 368, 44], radius=5, fill=(21, 25, 23, 220), outline=(225, 183, 119, 255))
                d.text((284, 21), "▲ 340 m", font=font(16, True), fill=(241, 233, 216, 255))
            out.append((variant, dist, title, img.convert("RGB")))
    return out


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    manifest = []
    # 1. hides
    for key, spec in HIDES.items():
        hide_texture(key, 512, 512, seed=5).save(OUT / f"hide_{key}.png")
        manifest.append(("hide", key))
    # 2. pictogram sheets in three styles
    for style in ("charcoal", "stamp", "token"):
        pictogram_sheet(style).save(OUT / f"pictograms_{style}.png")
    # 3. full map mock on each hide, stamp style
    for key in HIDES:
        draw_map(key, "stamp", 1000, 660).save(OUT / f"map_{key}_stamp.png")
    # 4. same map in the other two styles on vellum
    for style in ("charcoal", "token"):
        draw_map("vellum", style, 1000, 660).save(OUT / f"map_vellum_{style}.png")
    # 5. zoom bands on vellum, stamp style
    draw_map("vellum", "stamp", 900, 594, view=(0, 0, 1000, 660), lod="valley").save(OUT / "zoom_valley.png")
    draw_map("vellum", "stamp", 900, 594, view=(250, 230, 450, 297), lod="district").save(OUT / "zoom_district.png")
    draw_map("vellum", "stamp", 900, 594, view=(390, 360, 180, 119), lod="close").save(OUT / "zoom_close.png")
    # 6. fog comparison: off vs on
    draw_map("vellum", "stamp", 900, 594, fog=False).save(OUT / "fog_off.png")
    # 7. smoke column paintings
    for variant, dist, title, img in smoke_concepts():
        img.save(OUT / f"smoke_{variant}_{dist}.png")
    print("A4 MAP ART OK")


if __name__ == "__main__":
    main()
