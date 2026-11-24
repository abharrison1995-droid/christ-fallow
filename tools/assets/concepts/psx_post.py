"""PSX-style post filter for concept renders: 15-bit colour, 4x4 ordered dither, nearest upscale.

Approximates the in-game `psx_diablo_post.gdshader` closely enough for concept review.
It is not a substitute for in-engine captures, which arrive with the blockout gallery.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image

BAYER4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]], dtype=np.float32) / 16.0) - 0.5


def psx(img: Image.Image, levels: int = 32, dither: float = 1.0, contrast: float = 1.06, upscale: int = 2,
        pixel: int = 1) -> Image.Image:
    img = img.convert("RGB")
    if pixel > 1:
        img = img.resize((img.width // pixel, img.height // pixel), Image.Resampling.BOX)
    a = np.asarray(img).astype(np.float32) / 255.0
    a = np.clip((a - 0.5) * contrast + 0.5, 0.0, 1.0)
    h, w, _ = a.shape
    tile = np.tile(BAYER4, (h // 4 + 1, w // 4 + 1))[:h, :w][..., None]
    step = 1.0 / (levels - 1)
    a = np.round((a + tile * step * dither) / step) * step
    a = np.clip(a, 0.0, 1.0)
    out = Image.fromarray((a * 255).astype(np.uint8), "RGB")
    scale = upscale * pixel
    if scale > 1:
        out = out.resize((out.width * scale, out.height * scale), Image.Resampling.NEAREST)
    return out


def main(argv: list[str]) -> None:
    for p in argv:
        path = Path(p)
        psx(Image.open(path)).save(path.with_name(path.stem + "_psx.png"))


if __name__ == "__main__":
    main(sys.argv[1:])
