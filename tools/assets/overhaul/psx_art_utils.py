"""Shared 2D PSX dithering, seamless noise, silhouette check, and gallery sheet helpers."""

from __future__ import annotations

import os
from pathlib import Path
from typing import Iterable, Sequence

import numpy as np
from PIL import Image, ImageDraw, ImageFont

REPO_ROOT = Path(__file__).resolve().parents[3]
GALLERY_ROOT = REPO_ROOT / "captures" / "galleries" / "ga-wave1-concept"

# Christ Fallow UI & Hide palette anchors
BG_CANVAS = (22, 26, 25)
BG_HEADER = (16, 19, 18)
BG_CARD = (31, 36, 34)
BORDER_CARD = (68, 63, 52)
BORDER_ACCENT = (186, 140, 66)
TEXT_PRIMARY = (238, 229, 208)
TEXT_MUTED = (169, 162, 144)
TEXT_ACCENT = (222, 174, 88)

# 4x4 Bayer ordered dithering matrix normalized to [-0.5, 0.5)
_BAYER_4X4 = (
    np.array(
        [
            [0, 8, 2, 10],
            [12, 4, 14, 6],
            [3, 11, 1, 9],
            [15, 7, 13, 5],
        ],
        dtype=np.float32,
    )
    / 16.0
    - 0.5
)


def load_font(size: int = 16, bold: bool = False, mono: bool = False) -> ImageFont.ImageFont:
    """Load a crisp system font without personal paths, falling back gracefully."""
    windir = Path(os.environ.get("WINDIR", "C:/Windows")) / "Fonts"
    candidates: list[Path] = []
    if mono:
        candidates.extend([windir / "consolab.ttf" if bold else windir / "consola.ttf", windir / "cour.ttf"])
    elif bold:
        candidates.extend([windir / "segoeuib.ttf", windir / "arialbd.ttf", windir / "calibrib.ttf"])
    else:
        candidates.extend([windir / "segoeui.ttf", windir / "arial.ttf", windir / "calibri.ttf"])

    for p in candidates:
        if p.exists():
            try:
                return ImageFont.truetype(str(p), size=size)
            except OSError:
                pass
    try:
        return ImageFont.load_default(size=size)
    except TypeError:
        return ImageFont.load_default()


def apply_psx_filter(img: Image.Image, downscale: int = 3, levels: int = 12) -> Image.Image:
    """Apply nearest-neighbor pixelation + 4x4 Bayer ordered dithering + quantization."""
    mode = img.mode
    if mode not in ("RGB", "RGBA"):
        img = img.convert("RGBA")
        mode = "RGBA"

    w, h = img.size
    sw = max(4, w // max(1, downscale))
    sh = max(4, h // max(1, downscale))
    small = img.resize((sw, sh), Image.Resampling.NEAREST)
    arr = np.asarray(small, dtype=np.float32)

    rgb = arr[..., :3] / 255.0
    yy = np.arange(sh)[:, None] % 4
    xx = np.arange(sw)[None, :] % 4
    bayer = _BAYER_4X4[yy, xx][..., None]

    step = 1.0 / max(2, levels - 1)
    dithered = np.clip(rgb + bayer * step * 0.9, 0.0, 1.0)
    quant = np.round(dithered * (levels - 1)) / (levels - 1)
    arr[..., :3] = np.clip(quant * 255.0, 0, 255)

    out_small = Image.fromarray(arr.astype(np.uint8), mode=mode)
    return out_small.resize((w, h), Image.Resampling.NEAREST)


def value_noise_tile(size: int, cells: int, seed: int) -> np.ndarray:
    """Generate a seamless periodic 2D value-noise tile in [0, 1]."""
    rng = np.random.default_rng(seed)
    grid = rng.random((cells, cells), dtype=np.float32)
    y = np.linspace(0, cells, size, endpoint=False, dtype=np.float32)
    x = np.linspace(0, cells, size, endpoint=False, dtype=np.float32)
    yi = np.floor(y).astype(np.int32)
    xi = np.floor(x).astype(np.int32)
    yf = y - yi
    xf = x - xi
    # Smoothstep
    u = xf * xf * (3.0 - 2.0 * xf)
    v = yf * yf * (3.0 - 2.0 * yf)

    x0 = xi % cells
    x1 = (xi + 1) % cells
    y0 = yi % cells
    y1 = (yi + 1) % cells

    g00 = grid[y0[:, None], x0[None, :]]
    g10 = grid[y0[:, None], x1[None, :]]
    g01 = grid[y1[:, None], x0[None, :]]
    g11 = grid[y1[:, None], x1[None, :]]

    nx0 = g00 * (1.0 - u[None, :]) + g10 * u[None, :]
    nx1 = g01 * (1.0 - u[None, :]) + g11 * u[None, :]
    return nx0 * (1.0 - v[:, None]) + nx1 * v[:, None]


def fbm_tile(size: int, base_cells: int = 8, octaves: int = 4, seed: int = 101) -> np.ndarray:
    """Generate a normalized seamless multi-octave fBM tile in [0, 1]."""
    total = np.zeros((size, size), dtype=np.float32)
    amp = 1.0
    norm = 0.0
    cells = base_cells
    for i in range(octaves):
        total += value_noise_tile(size, max(2, cells), seed + i * 37) * amp
        norm += amp
        amp *= 0.5
        cells = min(size, cells * 2)
    total /= max(1e-6, norm)
    lo, hi = float(total.min()), float(total.max())
    if hi - lo > 1e-6:
        total = (total - lo) / (hi - lo)
    return total


def to_monochrome_silhouette(
    rgba_img: Image.Image,
    fg: tuple[int, int, int] = (34, 28, 22),
    bg: tuple[int, int, int] = (206, 188, 152),
    alpha_threshold: int = 72,
) -> Image.Image:
    """Convert any RGBA icon/pictogram into a flat monochrome silhouette to prove shape readability."""
    rgba = rgba_img.convert("RGBA")
    arr = np.asarray(rgba)
    alpha = arr[..., 3] > alpha_threshold
    out = np.zeros((rgba.height, rgba.width, 3), dtype=np.uint8)
    out[:, :] = bg
    out[alpha] = fg
    return Image.fromarray(out, mode="RGB")


def make_sheet(width: int, height: int, kicker: str, title: str, subtitle: str) -> tuple[Image.Image, ImageDraw.ImageDraw, int]:
    """Create a dark Christ Fallow gallery sheet with consistent header and return top content Y."""
    img = Image.new("RGB", (width, height), BG_CANVAS)
    draw = ImageDraw.Draw(img)
    header_h = 104
    draw.rectangle((0, 0, width, header_h), fill=BG_HEADER)
    draw.line((0, header_h, width, header_h), fill=BORDER_CARD, width=2)

    f_kicker = load_font(13, bold=True)
    f_title = load_font(28, bold=True)
    f_sub = load_font(14, bold=False)

    draw.rectangle((28, 24, 60, 27), fill=BORDER_ACCENT)
    draw.text((70, 17), kicker.upper(), fill=TEXT_ACCENT, font=f_kicker)
    draw.text((28, 36), title, fill=TEXT_PRIMARY, font=f_title)
    draw.text((28, 72), subtitle, fill=TEXT_MUTED, font=f_sub)
    return img, draw, header_h + 20


def draw_card(
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    title: str = "",
    subtitle: str = "",
    accent: bool = False,
) -> tuple[int, int, int, int]:
    """Draw a framed card and return its inner content box (x0, y0, x1, y1)."""
    x0, y0, x1, y1 = box
    draw.rectangle((x0, y0, x1, y1), fill=BG_CARD, outline=BORDER_ACCENT if accent else BORDER_CARD, width=2 if accent else 1)
    y_inner = y0 + 10
    if title:
        f_t = load_font(16, bold=True)
        draw.text((x0 + 12, y_inner), title, fill=TEXT_PRIMARY, font=f_t)
        y_inner += 22
    if subtitle:
        f_s = load_font(12, bold=False)
        draw.text((x0 + 12, y_inner), subtitle, fill=TEXT_MUTED, font=f_s)
        y_inner += 18
    return (x0 + 12, y_inner + 4, x1 - 12, y1 - 12)


def draw_footer(draw: ImageDraw.ImageDraw, width: int, height: int, text: str) -> None:
    """Draw a subtle footer note at the bottom of a sheet."""
    f = load_font(12, bold=False)
    draw.line((28, height - 32, width - 28, height - 32), fill=BORDER_CARD, width=1)
    draw.text((28, height - 24), text, fill=TEXT_MUTED, font=f)


def paste_fit(dst: Image.Image, src: Image.Image, box: tuple[int, int, int, int], nearest: bool = False) -> None:
    """Paste src scaled to fit inside box while preserving aspect ratio."""
    x0, y0, x1, y1 = box
    bw = max(1, x1 - x0)
    bh = max(1, y1 - y0)
    sw, sh = src.size
    scale = min(bw / max(1, sw), bh / max(1, sh))
    nw = max(1, int(round(sw * scale)))
    nh = max(1, int(round(sh * scale)))
    resample = Image.Resampling.NEAREST if nearest else Image.Resampling.LANCZOS
    resized = src.resize((nw, nh), resample)
    px = x0 + (bw - nw) // 2
    py = y0 + (bh - nh) // 2
    if resized.mode == "RGBA":
        dst.paste(resized, (px, py), resized)
    else:
        dst.paste(resized, (px, py))


def save_sheet(img: Image.Image, path: Path) -> Path:
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, format="PNG")
    return path
