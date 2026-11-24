"""Wave 4 Batch A1: Seamless 128x128 Region Ground & Cliff Tiles, Grass Cards & Atmosphere Particle Strips.

Generates all 48 2D textures across the 8 regions plus 2x2 seamless verification composites:
  - 3 seamless 128x128 ground tiles per region (primary, secondary path/soil, accent moss/ash/gravel/peat)
  - 1 seamless 128x128 cliff/strata texture per region
  - 1 64x64 RGBA crossed-tuft grass/ground-cover card per region
  - 1 256x64 (4x 64x64 frames) RGBA atmosphere particle strip per region
  - a1_textures_manifest.json

Run:
  python tools/assets/overhaul/gen_w4_a1_textures_and_world.py
"""

from __future__ import annotations

import json
import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import psx_art_utils as u

A1_OUT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave4-expansion" / "a1"
TEX_OUT = A1_OUT / "textures"
RAW_OUT = A1_OUT / "raw"

REGIONS = [
    {
        "id": "temperate_valley",
        "label": "1. Temperate Valley (Player Start)",
        "ground": [
            ("Meadow Turf", (72, 104, 48), (104, 134, 62), (48, 72, 32), 101, "turf"),
            ("Packed Trail Loam", (118, 92, 60), (144, 114, 76), (82, 62, 40), 102, "pebble"),
            ("Clover & River Silt", (84, 108, 64), (118, 128, 82), (62, 76, 46), 103, "fleck"),
        ],
        "cliff": ("Limestone Valley Bluff", (116, 112, 98), (148, 142, 126), (76, 72, 62), 104),
        "grass_palette": ((58, 92, 36), (92, 132, 50), (138, 158, 74)),
        "particle": ("valley_pollen", (242, 224, 140), "mote"),
    },
    {
        "id": "dense_forest",
        "label": "2. Dense Forest (Sun-Stalkers)",
        "ground": [
            ("Pine Needle Floor", (56, 48, 32), (88, 70, 42), (34, 32, 22), 201, "needle"),
            ("Deep Moss Carpet", (42, 74, 38), (68, 106, 52), (24, 46, 22), 202, "turf"),
            ("Root & Leaf Mold", (68, 52, 36), (92, 78, 48), (40, 30, 20), 203, "fleck"),
        ],
        "cliff": ("Mossy Forest Granite", (74, 80, 68), (104, 112, 86), (44, 52, 42), 204),
        "grass_palette": ((28, 62, 26), (52, 96, 42), (82, 122, 56)),
        "particle": ("forest_mist", (202, 226, 212), "wisp"),
    },
    {
        "id": "highland_ridges",
        "label": "3. Highland Ridges (Earth-Root Tribe)",
        "ground": [
            ("Heather & Moor", (88, 74, 62), (124, 84, 96), (56, 46, 38), 301, "turf"),
            ("Upland Wind Grass", (102, 104, 58), (134, 132, 74), (66, 68, 38), 302, "needle"),
            ("Slate Scree & Gravel", (92, 96, 98), (124, 128, 130), (58, 62, 66), 303, "pebble"),
        ],
        "cliff": ("Banded Highland Slate", (96, 102, 108), (136, 140, 144), (54, 58, 64), 304),
        "grass_palette": ((76, 82, 44), (114, 110, 60), (138, 92, 104)),
        "particle": ("highland_wind", (222, 228, 224), "streak"),
    },
    {
        "id": "volcanic_badlands",
        "label": "4. Volcanic Badlands (Crag-Goliaths)",
        "ground": [
            ("Compacted Grey Ash", (58, 54, 56), (86, 80, 82), (34, 30, 32), 401, "fleck"),
            ("Cracked Basalt Crust", (44, 40, 44), (72, 66, 70), (22, 18, 20), 402, "crack"),
            ("Cinder & Ember Grit", (64, 44, 38), (168, 76, 28), (28, 22, 22), 403, "pebble"),
        ],
        "cliff": ("Columnar Obsidian Cliff", (46, 44, 48), (78, 74, 78), (20, 18, 22), 404),
        "grass_palette": ((64, 52, 42), (96, 74, 52), (144, 86, 44)),
        "particle": ("volcanic_ash", (236, 118, 52), "ember"),
    },
    {
        "id": "lakeshore",
        "label": "5. Lakeshore (Swift-Fang Clan)",
        "ground": [
            ("Wet Shore Sand", (142, 126, 94), (174, 156, 118), (98, 86, 62), 501, "ripple"),
            ("River Cobble Bank", (102, 104, 98), (138, 136, 126), (64, 66, 62), 502, "pebble"),
            ("Littoral Reed Sedge", (78, 102, 58), (112, 134, 76), (50, 68, 38), 503, "turf"),
        ],
        "cliff": ("Waterworn Shore Shelf", (112, 114, 104), (148, 148, 136), (68, 72, 66), 504),
        "grass_palette": ((58, 92, 46), (94, 132, 68), (156, 148, 94)),
        "particle": ("lake_fog", (196, 224, 232), "wisp"),
    },
    {
        "id": "canyonlands",
        "label": "6. Deep Canyonlands",
        "ground": [
            ("Red Ochre Hardpan", (156, 84, 48), (188, 112, 66), (112, 56, 32), 601, "crack"),
            ("Silt Wash & Sand", (174, 124, 76), (204, 152, 98), (126, 86, 52), 602, "ripple"),
            ("Desert Cobble Wash", (134, 88, 62), (168, 118, 86), (92, 58, 40), 603, "pebble"),
        ],
        "cliff": ("Stratified Ochre Mesa", (166, 86, 46), (206, 124, 72), (104, 50, 26), 604),
        "grass_palette": ((104, 112, 54), (138, 136, 72), (176, 148, 88)),
        "particle": ("canyon_dust", (222, 162, 104), "streak"),
    },
    {
        "id": "central_mountains",
        "label": "7. Central Mountains",
        "ground": [
            ("Frost Alpine Turf", (88, 96, 74), (124, 132, 104), (56, 62, 48), 701, "turf"),
            ("Granite Talus Scree", (112, 116, 122), (148, 152, 158), (72, 76, 82), 702, "pebble"),
            ("Packed Wind-Crust Snow", (188, 198, 208), (222, 232, 240), (138, 152, 168), 703, "ripple"),
        ],
        "cliff": ("High Granite & Rime", (118, 124, 132), (178, 188, 198), (68, 74, 82), 704),
        "grass_palette": ((78, 94, 62), (124, 136, 98), (192, 204, 212)),
        "particle": ("mountain_snow", (236, 244, 250), "flake"),
    },
    {
        "id": "marsh_basin",
        "label": "8. Marsh / Lake Basin",
        "ground": [
            ("Dark Peat & Mire", (48, 44, 34), (72, 66, 48), (26, 24, 18), 801, "fleck"),
            ("Duckweed & Fen Moss", (56, 86, 42), (88, 122, 58), (34, 54, 26), 802, "turf"),
            ("Sunken Bog Mud", (58, 62, 46), (82, 88, 66), (32, 38, 28), 803, "ripple"),
        ],
        "cliff": ("Slick Peat & Wet Shale", (66, 74, 58), (94, 108, 82), (38, 44, 34), 804),
        "grass_palette": ((46, 78, 36), (76, 114, 52), (124, 128, 72)),
        "particle": ("marsh_spores", (166, 218, 108), "mote"),
    },
]


def _make_seamless_tile(
    c_mid: tuple[int, int, int],
    c_hi: tuple[int, int, int],
    c_lo: tuple[int, int, int],
    seed: int,
    style: str,
    size: int = 128,
) -> Image.Image:
    """Create a guaranteed-periodic 128x128 PSX tile using toroidal coordinates & 4x4 Bayer dithering."""
    base = u.fbm_tile(size, base_cells=8, octaves=4, seed=seed)
    detail = u.fbm_tile(size, base_cells=16, octaves=3, seed=seed + 17)
    arr = np.zeros((size, size, 3), dtype=np.float32)

    if style == "cliff":
        # Horizontal wavy strata bands using periodic sin/cos in Y & X
        yy = np.linspace(0.0, math.tau, size, endpoint=False, dtype=np.float32)[:, None]
        xx = np.linspace(0.0, math.tau, size, endpoint=False, dtype=np.float32)[None, :]
        strata = 0.5 + 0.5 * np.sin(4.0 * yy + 2.2 * (base - 0.5) + 0.5 * np.cos(2.0 * xx))
        t = np.clip(0.55 * base + 0.45 * strata, 0.0, 1.0)
    elif style == "ripple":
        yy = np.linspace(0.0, math.tau, size, endpoint=False, dtype=np.float32)[:, None]
        xx = np.linspace(0.0, math.tau, size, endpoint=False, dtype=np.float32)[None, :]
        wave = 0.5 + 0.5 * np.sin(6.0 * yy + 1.8 * np.sin(xx) + 2.0 * (base - 0.5))
        t = np.clip(0.50 * base + 0.35 * wave + 0.15 * detail, 0.0, 1.0)
    elif style == "crack":
        ridge = 1.0 - np.abs(2.0 * detail - 1.0)
        cracks = np.where(ridge > 0.86, 0.0, 1.0)
        t = np.clip((0.65 * base + 0.35 * detail) * (0.35 + 0.65 * cracks), 0.0, 1.0)
    else:
        t = np.clip(0.62 * base + 0.38 * detail, 0.0, 1.0)

    mid = np.array(c_mid, dtype=np.float32)
    hi = np.array(c_hi, dtype=np.float32)
    lo = np.array(c_lo, dtype=np.float32)

    low_mask = t < 0.45
    hi_mask = t >= 0.45
    w_lo = np.clip(t / 0.45, 0.0, 1.0)[..., None]
    w_hi = np.clip((t - 0.45) / 0.55, 0.0, 1.0)[..., None]
    arr[low_mask] = (lo * (1.0 - w_lo) + mid * w_lo)[low_mask]
    arr[hi_mask] = (mid * (1.0 - w_hi) + hi * w_hi)[hi_mask]

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")

    # Toroidally wrapped stamps (pebbles, needles, tufts, flecks)
    rng = np.random.default_rng(seed + 99)
    draw = ImageDraw.Draw(img)
    n_stamps = 95 if style in ("pebble", "needle", "fleck") else 55
    for _ in range(n_stamps):
        cx = int(rng.integers(0, size))
        cy = int(rng.integers(0, size))
        use_hi = rng.random() > 0.45
        col = tuple(int(v) for v in (c_hi if use_hi else c_lo))
        if style == "pebble":
            rw, rh = int(rng.integers(2, 6)), int(rng.integers(2, 4))
            for ox in (-size, 0, size):
                for oy in (-size, 0, size):
                    draw.ellipse((cx + ox - rw, cy + oy - rh, cx + ox + rw, cy + oy + rh), fill=col)
        elif style == "needle":
            dx = int(rng.integers(-5, 6))
            dy = int(rng.integers(-3, 4))
            for ox in (-size, 0, size):
                for oy in (-size, 0, size):
                    draw.line((cx + ox, cy + oy, cx + ox + dx, cy + oy + dy), fill=col, width=1)
        elif style == "turf":
            h = int(rng.integers(3, 7))
            for ox in (-size, 0, size):
                for oy in (-size, 0, size):
                    draw.line((cx + ox, cy + oy, cx + ox - 1, cy + oy - h), fill=col, width=1)
                    draw.line((cx + ox, cy + oy, cx + ox + 2, cy + oy - h + 1), fill=col, width=1)
        else:
            sz = int(rng.integers(1, 3))
            for ox in (-size, 0, size):
                for oy in (-size, 0, size):
                    draw.rectangle((cx + ox, cy + oy, cx + ox + sz, cy + oy + sz), fill=col)

    # Pixel-crisp PSX downscale-free 4x4 Bayer quantization (preserve exact 128x128 periodicity)
    return u.apply_psx_filter(img, downscale=2, levels=10)


def _make_grass_card(palette: tuple[tuple[int, int, int], ...], seed: int) -> Image.Image:
    """Create a 64x64 transparent RGBA PSX grass tuft card."""
    w, h = 64, 64
    hi_res = Image.new("RGBA", (w * 2, h * 2), (0, 0, 0, 0))
    draw = ImageDraw.Draw(hi_res)
    rng = np.random.default_rng(seed)
    c_dark, c_mid, c_tip = palette
    for i in range(18):
        bx = 20 + int((i / 17.0) * 88) + int(rng.integers(-4, 5))
        by = 124
        lean = int(rng.integers(-28, 29))
        ht = int(rng.integers(48, 102))
        mx = bx + lean // 2
        my = by - ht // 2
        tx = bx + lean
        ty = by - ht
        draw.polygon([(bx - 4, by), (bx + 4, by), (mx + 2, my), (tx, ty), (mx - 2, my)], fill=(*c_dark, 255))
        draw.line((bx, by, mx, my, tx, ty), fill=(*c_mid, 255), width=3)
        draw.line((mx, my, tx, ty), fill=(*c_tip, 255), width=2)
    return hi_res.resize((w, h), Image.Resampling.NEAREST)


def _make_particle_strip(rgb: tuple[int, int, int], kind: str, seed: int) -> Image.Image:
    """Create a 256x64 (4x 64x64 frames) transparent RGBA atmosphere particle strip."""
    strip = Image.new("RGBA", (256, 64), (0, 0, 0, 0))
    rng = np.random.default_rng(seed)
    for f in range(4):
        frame = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        d = ImageDraw.Draw(frame)
        if kind == "wisp":
            for _ in range(6):
                cx = int(rng.integers(14, 50))
                cy = int(rng.integers(14, 50))
                rx, ry = int(rng.integers(10, 20)), int(rng.integers(6, 12))
                d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry), fill=(*rgb, 95))
                d.ellipse((cx - rx // 2, cy - ry // 2, cx + rx // 2, cy + ry // 2), fill=(*rgb, 155))
        elif kind == "streak":
            for _ in range(10):
                x0 = int(rng.integers(6, 46))
                y0 = int(rng.integers(8, 56))
                d.line((x0, y0, x0 + 16, y0 - 4), fill=(*rgb, 210), width=2)
                d.line((x0 + 3, y0 + 2, x0 + 14, y0 - 1), fill=(*rgb, 130), width=1)
        elif kind in ("ember", "mote"):
            for _ in range(12):
                cx = int(rng.integers(8, 56))
                cy = int(rng.integers(8, 56))
                r = int(rng.integers(1, 4))
                d.ellipse((cx - r - 1, cy - r - 1, cx + r + 1, cy + r + 1), fill=(*rgb, 90))
                d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=(*rgb, 240))
        else:  # flake
            for _ in range(12):
                cx = int(rng.integers(8, 56))
                cy = int(rng.integers(8, 56))
                d.line((cx - 3, cy, cx + 3, cy), fill=(*rgb, 230), width=1)
                d.line((cx, cy - 3, cx, cy + 3), fill=(*rgb, 230), width=1)
                d.rectangle((cx - 1, cy - 1, cx + 1, cy + 1), fill=(255, 255, 255, 245))
        strip.paste(frame, (f * 64, 0))
    return strip


def main() -> None:
    TEX_OUT.mkdir(parents=True, exist_ok=True)
    RAW_OUT.mkdir(parents=True, exist_ok=True)
    manifest: dict[str, dict] = {}

    for r in REGIONS:
        rid = r["id"]
        rdir = TEX_OUT / rid
        rdir.mkdir(parents=True, exist_ok=True)
        entries = {"label": r["label"], "ground": [], "cliff": "", "grass_card": "", "particle_strip": ""}

        for idx, (gname, cmid, chi, clo, seed, style) in enumerate(r["ground"], start=1):
            tile = _make_seamless_tile(cmid, chi, clo, seed, style, 128)
            gpath = rdir / f"{rid}_ground_{idx}.png"
            tile.save(gpath)
            # 2x2 tiled verification strip (256x256)
            t2x2 = Image.new("RGB", (256, 256))
            for ty in (0, 128):
                for tx in (0, 128):
                    t2x2.paste(tile, (tx, ty))
            t2x2.save(RAW_OUT / f"{rid}_ground_{idx}_2x2.png")
            entries["ground"].append({"name": gname, "file": f"{rid}/{gpath.name}", "size": "128x128"})

        cname, cmid, chi, clo, cseed = r["cliff"]
        cliff = _make_seamless_tile(cmid, chi, clo, cseed, "cliff", 128)
        cpath = rdir / f"{rid}_cliff.png"
        cliff.save(cpath)
        c2x2 = Image.new("RGB", (256, 256))
        for ty in (0, 128):
            for tx in (0, 128):
                c2x2.paste(cliff, (tx, ty))
        c2x2.save(RAW_OUT / f"{rid}_cliff_2x2.png")
        entries["cliff"] = {"name": cname, "file": f"{rid}/{cpath.name}", "size": "128x128"}

        grass = _make_grass_card(r["grass_palette"], cseed + 50)
        grpath = rdir / f"{rid}_grass_card.png"
        grass.save(grpath)
        entries["grass_card"] = {"file": f"{rid}/{grpath.name}", "size": "64x64 RGBA"}

        pname, prgb, pkind = r["particle"]
        pstrip = _make_particle_strip(prgb, pkind, cseed + 80)
        ppath = rdir / f"{rid}_{pname}_strip.png"
        pstrip.save(ppath)
        entries["particle_strip"] = {"name": pname, "file": f"{rid}/{ppath.name}", "size": "256x64 (4x 64x64)"}

        manifest[rid] = entries

    (TEX_OUT / "a1_textures_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"Wave 4 A1 2D Pack (48 PNGs across 8 regions) written to {TEX_OUT}")


if __name__ == "__main__":
    main()
