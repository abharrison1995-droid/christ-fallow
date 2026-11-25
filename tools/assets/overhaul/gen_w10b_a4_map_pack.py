"""Wave 10B — Final O6 A4 World Map & Valley Radar Art Pack.

Generates owner-approved H4 ochre-washed barkcloth tiles, S2 framed ochre-stamp
pictogram atlases (32/24/16 px, 1 px clear cell borders + JSON index), and
north-up ochre/charcoal compass rose + hide/bone radar bezel under:
  captures/galleries/ga-wave10/map_art/
Plus review composites under captures/galleries/ga-wave10/raw/.

Run:
  python tools/assets/overhaul/gen_w10b_a4_map_pack.py
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[2]
sys.path.insert(0, str(REPO_ROOT / "tools" / "assets" / "concepts"))
sys.path.insert(0, str(REPO_ROOT / "tools" / "assets" / "blockouts"))
sys.path.insert(0, str(HERE))

import a4_map_art as A4  # noqa: E402
import game_size_sheets as GSS  # noqa: E402
import glyphs as G  # noqa: E402
import psx_art_utils as pau  # noqa: E402

OUT_BASE = REPO_ROOT / "captures" / "galleries" / "ga-wave10"
MAP_DIR = OUT_BASE / "map_art"
RAW_DIR = OUT_BASE / "raw"

MAX_PNG_BYTES = 512 * 1024
HINK = A4.HIDES["barkcloth"]["ink"]


def _save_checked(img: Image.Image, path: Path, border_cell: tuple[int, int] | None = None, rgba: bool = True) -> dict:
    im = img.convert("RGBA" if rgba else "RGB")
    if rgba and border_cell is not None:
        cw, ch = border_cell
        arr = np.asarray(im).copy()
        h, w, _ = arr.shape
        for y0 in range(0, h, ch):
            for x0 in range(0, w, cw):
                c = arr[y0 : y0 + ch, x0 : x0 + cw, 3]
                c[0, :] = 0
                c[-1, :] = 0
                c[:, 0] = 0
                c[:, -1] = 0
        im = Image.fromarray(arr, "RGBA")
    path.parent.mkdir(parents=True, exist_ok=True)
    im.save(path, format="PNG", optimize=True)
    b = path.stat().st_size
    assert b <= MAX_PNG_BYTES, f"{path.name} size {b} > {MAX_PNG_BYTES}"
    return {"file": path.name, "px": [im.width, im.height], "bytes": b}


def build_barkcloth() -> tuple[list[dict], Image.Image]:
    raw = A4.hide_texture("barkcloth", 512, 512, seed=5)
    tile512 = GSS.seamless(raw)
    tile256 = tile512.resize((256, 256), Image.Resampling.LANCZOS)
    m512 = _save_checked(tile512, MAP_DIR / "barkcloth_tile_512.png", rgba=False)
    m512["tileable"] = True
    m256 = _save_checked(tile256, MAP_DIR / "barkcloth_tile_256.png", rgba=False)
    m256["tileable"] = True

    # 2x2 repeat seam preview (before raw vs after seamless)
    prev = Image.new("RGB", (1100, 560), (21, 25, 23))
    d = ImageDraw.Draw(prev)
    f14 = A4.font(14, True)
    for idx, (lbl, tex) in enumerate((("Raw Hide (visible center seam)", raw), ("Seamless Crossfade 512x512 (2x2 Repeat)", tile512))):
        rep = Image.new("RGB", (1024, 1024))
        for i in range(4):
            rep.paste(tex, ((i % 2) * 512, (i // 2) * 512))
        x0 = 24 + idx * 536
        d.text((x0, 14), lbl, font=f14, fill=(225, 183, 119))
        prev.paste(rep.resize((500, 500), Image.Resampling.LANCZOS), (x0, 42))
    prev.save(RAW_DIR / "w10b_barkcloth_seam.png")
    return [m512, m256], tile512


def build_pictograms(cloth: Image.Image) -> list[dict]:
    gl = G.map_glyphs() + [G.Glyph(k, n, "settlement", f) for k, n, f in G.TRIBE_MARKS]
    cols = 12
    rows = math.ceil(len(gl) / cols)
    metas = []
    entries = {
        g.key: {
            "key": g.key,
            "label": g.label,
            "category": g.category,
            "frame": G.FRAMES.get(g.category, "circle"),
            "col": i % cols,
            "row": i // cols,
            "sizes": {},
        }
        for i, g in enumerate(gl)
    }

    for sz in (32, 24, 16):
        cell = sz + 2
        atlas = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
        for i, g in enumerate(gl):
            c, r = i % cols, i // cols
            gx, gy = c * cell, r * cell
            atlas.alpha_composite(GSS.framed_stamp(g, sz, i + 3), (gx + 1, gy + 1))
            entries[g.key]["sizes"][str(sz)] = {
                "cell_rect": [gx, gy, cell, cell],
                "sprite_rect": [gx + 1, gy + 1, sz, sz],
            }
        m = _save_checked(atlas, MAP_DIR / f"map_pictograms_{sz}px_atlas.png", border_cell=(cell, cell), rgba=True)
        m["glyphs"] = len(gl)
        m["cell"] = cell
        metas.append(m)

    (MAP_DIR / "map_pictograms_index.json").write_text(
        json.dumps({
            "style": "framed_ochre_stamp",
            "cols": cols,
            "rows": rows,
            "border_px": 1,
            "atlases": {str(sz): f"map_pictograms_{sz}px_atlas.png" for sz in (32, 24, 16)},
            "entries": list(entries.values()),
        }, indent=2),
        encoding="utf-8",
    )

    # Preview on H4 barkcloth (32 / 24 / 16 side-by-side)
    cw, ch = 176, 54
    pcols = 6
    prows = math.ceil(len(gl) / pcols)
    W, H = pcols * cw + 28, prows * ch + 28
    tiled = Image.new("RGBA", (W, H))
    for y in range(0, H, 512):
        for x in range(0, W, 512):
            tiled.paste(cloth, (x, y))
    d = ImageDraw.Draw(tiled)
    f11 = A4.font(11, True)
    for i, g in enumerate(gl):
        x = 14 + (i % pcols) * cw
        y = 14 + (i // pcols) * ch
        tiled.alpha_composite(GSS.framed_stamp(g, 32, i + 3), (x, y))
        tiled.alpha_composite(GSS.framed_stamp(g, 24, i + 3), (x + 36, y + 4))
        tiled.alpha_composite(GSS.framed_stamp(g, 16, i + 3), (x + 64, y + 8))
        d.text((x, y + 35), g.label[:23], font=f11, fill=HINK)
    tiled.convert("RGB").save(RAW_DIR / "w10b_pictograms_preview.png")
    return metas


def build_compass_and_bezel(cloth: Image.Image) -> list[dict]:
    # 1. Compass Rose 128x128 (supersampled 4x)
    S = 512
    cr = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    dc = ImageDraw.Draw(cr)
    cx, cy = S // 2, S // 2
    dc.ellipse([36, 36, S - 36, S - 36], fill=(228, 200, 154, 210), outline=HINK + (255,), width=10)
    dc.ellipse([64, 64, S - 64, S - 64], outline=(168, 86, 40, 230), width=6)
    # 4 cardinal star arms (North accentuated in terracotta/ochre)
    arms = [
        (0, 185, (168, 62, 34, 255)),
        (90, 148, HINK + (255,)),
        (180, 148, HINK + (255,)),
        (270, 148, HINK + (255,)),
    ]
    for deg, r_len, fill_col in arms:
        ang = math.radians(deg - 90)
        tip = (cx + math.cos(ang) * r_len, cy + math.sin(ang) * r_len)
        l_pt = (cx + math.cos(ang - 0.35) * 34, cy + math.sin(ang - 0.35) * 34)
        r_pt = (cx + math.cos(ang + 0.35) * 34, cy + math.sin(ang + 0.35) * 34)
        dc.polygon([tip, l_pt, (cx, cy)], fill=fill_col)
        dc.polygon([tip, (cx, cy), r_pt], fill=(208, 178, 134, 255) if deg == 0 else (92, 74, 54, 255))
        dc.line([tip, l_pt, (cx, cy), r_pt, tip], fill=HINK + (255,), width=5)
    dc.ellipse([cx - 18, cy - 18, cx + 18, cy + 18], fill=(241, 233, 216, 255), outline=HINK + (255,), width=6)
    dc.text((cx - 12, 6), "N", font=A4.font(44, True), fill=(168, 62, 34, 255))
    compass = cr.resize((128, 128), Image.Resampling.LANCZOS)
    m_comp = _save_checked(compass, MAP_DIR / "map_compass_rose_128.png", rgba=True)

    # 2. Radar Bezel 256x256 (stitched hide/bone frame with cardinal ticks & hollow center)
    B = 512
    bz = Image.new("RGBA", (B, B), (0, 0, 0, 0))
    db = ImageDraw.Draw(bz)
    db.ellipse([12, 12, B - 12, B - 12], outline=(52, 42, 30, 245), width=26)
    db.ellipse([24, 24, B - 24, B - 24], outline=(196, 166, 120, 245), width=10)
    for k in range(16):
        ang = k * math.tau / 16.0
        r0 = 224 if k % 4 == 0 else 232
        r1 = 248
        w = 7 if k % 4 == 0 else 4
        col = (225, 183, 119, 255) if k % 4 == 0 else (168, 146, 114, 220)
        db.line([
            (256 + math.cos(ang) * r0, 256 + math.sin(ang) * r0),
            (256 + math.cos(ang) * r1, 256 + math.sin(ang) * r1),
        ], fill=col, width=w)
    # North flint arrowhead notch
    db.polygon([(256, 2), (242, 26), (270, 26)], fill=(198, 76, 44, 255), outline=(38, 28, 20, 255))
    bezel = bz.resize((256, 256), Image.Resampling.LANCZOS)
    m_bez = _save_checked(bezel, MAP_DIR / "radar_bezel_256.png", rgba=True)

    # Composite review showing both overlays on top of H4 barkcloth
    prev = Image.new("RGBA", (620, 320), (21, 25, 23, 255))
    patch = cloth.crop((0, 0, 280, 280)).convert("RGBA")
    prev.alpha_composite(patch, (20, 20))
    prev.alpha_composite(compass, (96, 96))
    prev.alpha_composite(patch, (320, 20))
    prev.alpha_composite(bezel, (332, 32))
    dp = ImageDraw.Draw(prev)
    dp.text((28, 28), "map_compass_rose_128", font=A4.font(13, True), fill=HINK)
    dp.text((332, 28), "radar_bezel_256", font=A4.font(13, True), fill=HINK)
    prev.convert("RGB").save(RAW_DIR / "w10b_compass_radar_preview.png")
    return [m_comp, m_bez]


def main() -> int:
    MAP_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    cloth_metas, cloth = build_barkcloth()
    pic_metas = build_pictograms(cloth)
    trim_metas = build_compass_and_bezel(cloth)
    all_files = cloth_metas + pic_metas + trim_metas
    (MAP_DIR / "map_art_manifest.json").write_text(
        json.dumps({"pack": "Wave 10B A4 Map Art", "files": all_files}, indent=2),
        encoding="utf-8",
    )
    print(f"WAVE 10B OK: {len(all_files)} PNGs + 2 JSON indices under {MAP_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
