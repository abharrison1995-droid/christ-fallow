"""Wave 9C — A8 Wounds, UI Combat Icons & Animated VFX Atlases.

Generates game-ready transparent sRGB PNGs (non-premultiplied alpha, 1 px clear border
per atlas cell, <= 512 KB each) + JSON indices under captures/galleries/ga-wave9/ui_vfx/,
plus review composites in captures/galleries/ga-wave9/raw/:
  - wound_overlays_64px_atlas.png + wound_overlays_index.json
      3 wounds (bruise, cut, puncture) x 4 surfaces (skin, fur, scale, hide) x 2 gore levels (reduced, full)
  - combat_icons_64px_atlas.png, combat_icons_32px_atlas.png, combat_icons_20px_atlas.png
      + combat_icons_index.json (ochre stamp style)
  - 3 VFX sprite sheets (<= 128 px frames) + 3 *_reduced_motion.png stills:
      fx_waypoint_smoke_sheet_48x128x12.png + fx_waypoint_smoke_reduced_motion.png
      fx_shrine_activate_sheet_128x128x24.png + fx_shrine_activate_reduced_motion.png
      fx_lava_embers_sheet_128x128x24.png + fx_lava_embers_reduced_motion.png

Run with system Python (Pillow + numpy):
  python tools/assets/overhaul/gen_w9c_a8_wounds_ui_vfx.py
"""

from __future__ import annotations

import json
import math
import random
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[2]
sys.path.insert(0, str(REPO_ROOT / "tools" / "assets" / "concepts"))
sys.path.insert(0, str(HERE))

import a4_map_art as A4  # noqa: E402
import a8_ui_effects as A8  # noqa: E402
import glyphs as G  # noqa: E402
import psx_art_utils as pau  # noqa: E402

OUT_BASE = REPO_ROOT / "captures" / "galleries" / "ga-wave9"
UI_VFX_DIR = OUT_BASE / "ui_vfx"
RAW_DIR = OUT_BASE / "raw"

MAX_PNG_BYTES = 512 * 1024
WOUND_TYPES = ("bruise", "cut", "puncture")
SURFACE_TYPES = ("skin", "fur", "scale", "hide")
GORE_LEVELS = ("reduced", "full")


def _save_checked_png(img: Image.Image, path: Path, enforce_border_cell: tuple[int, int] | None = None) -> dict:
    """Save RGBA non-premultiplied sRGB PNG and assert O0 2D budget constraints."""
    rgba = img.convert("RGBA")
    if enforce_border_cell is not None:
        cw, ch = enforce_border_cell
        arr = np.asarray(rgba).copy()
        h, w, _ = arr.shape
        for y0 in range(0, h, ch):
            for x0 in range(0, w, cw):
                cell = arr[y0 : y0 + ch, x0 : x0 + cw, 3]
                cell[0, :] = 0
                cell[-1, :] = 0
                cell[:, 0] = 0
                cell[:, -1] = 0
        rgba = Image.fromarray(arr, "RGBA")
    path.parent.mkdir(parents=True, exist_ok=True)
    rgba.save(path, format="PNG", optimize=True)
    b = path.stat().st_size
    assert b <= MAX_PNG_BYTES, f"{path.name} size {b} > {MAX_PNG_BYTES}"
    return {"file": path.name, "px": [rgba.width, rgba.height], "bytes": b}


def _surface_mask(surface: str, n: int = 62, seed: int = 1) -> np.ndarray:
    """Subtle organic alpha modulation matching skin/fur/scale/hide textures."""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:n, 0:n].astype(np.float32)
    if surface == "fur":
        streaks = np.repeat(rng.uniform(0.65, 1.0, (n, n // 3 + 1)), 3, axis=1)[:, :n]
        return streaks.astype(np.float32)
    if surface == "scale":
        grid = np.where(np.sin(xx * 0.72 + (yy // 6) * 1.5) > -0.1, 1.0, 0.52)
        return grid.astype(np.float32)
    if surface == "hide":
        grain = rng.uniform(0.82, 1.0, (n // 4, n // 4))
        up = Image.fromarray((grain * 255).astype(np.uint8)).resize((n, n), Image.Resampling.BILINEAR)
        return (np.asarray(up, np.float32) / 255.0).clip(0.75, 1.0)
    return np.ones((n, n), dtype=np.float32)


def _wound_rgba_patch(wound: str, surface: str, gore: str) -> Image.Image:
    """Render a 64x64 non-premultiplied RGBA wound decal with a 1 px transparent border inside 64x64."""
    inner = 62
    base = np.full((inner, inner, 3), 128.0, np.float32)
    hurt = base.copy()
    A8.wound_overlay(hurt, surface, wound, "painted", gore)
    diff = np.abs(hurt - base).max(axis=2)
    alpha = np.clip(diff / 86.0, 0.0, 1.0) * _surface_mask(surface, inner, seed=hash((wound, surface)) & 0xFFFF)
    alpha = np.clip(alpha, 0.0, 1.0)
    safe_a = np.maximum(alpha[..., None], 1e-3)
    rgb = np.where(alpha[..., None] > 0.015, (hurt - base * (1.0 - alpha[..., None])) / safe_a, 0.0)
    rgba_inner = np.dstack([np.clip(rgb, 0.0, 255.0), (alpha * 255.0)]).astype(np.uint8)
    patch = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    patch.alpha_composite(Image.fromarray(rgba_inner, "RGBA"), (1, 1))
    return patch


def build_wound_overlays() -> dict:
    """Build wound_overlays_64px_atlas.png (6 cols x 4 rows, 66x66 cells with 1 px clear border)."""
    cols = [(w, g) for w in WOUND_TYPES for g in GORE_LEVELS]
    cell = 66  # 64 px sprite + 1 px clear border on every side
    atlas = Image.new("RGBA", (len(cols) * cell, len(SURFACE_TYPES) * cell), (0, 0, 0, 0))
    entries = []
    for r, surface in enumerate(SURFACE_TYPES):
        for c, (wound, gore) in enumerate(cols):
            patch = _wound_rgba_patch(wound, surface, gore)
            cx, cy = c * cell, r * cell
            atlas.alpha_composite(patch, (cx + 1, cy + 1))
            entries.append({
                "key": f"{wound}_{surface}_{gore}",
                "wound": wound,
                "surface": surface,
                "gore": gore,
                "col": c,
                "row": r,
                "cell_rect": [cx, cy, cell, cell],
                "sprite_rect": [cx + 1, cy + 1, 64, 64],
            })
    atlas_path = UI_VFX_DIR / "wound_overlays_64px_atlas.png"
    meta = _save_checked_png(atlas, atlas_path, enforce_border_cell=(cell, cell))
    index_data = {
        "atlas": atlas_path.name,
        "cell_px": [cell, cell],
        "sprite_px": [64, 64],
        "border_px": 1,
        "cols": len(cols),
        "rows": len(SURFACE_TYPES),
        "entries": entries,
    }
    (UI_VFX_DIR / "wound_overlays_index.json").write_text(json.dumps(index_data, indent=2), encoding="utf-8")

    # Render review sheet onto 4 procedural base textures at 2x
    prev_w = 128 + len(cols) * 142
    prev_h = 46 + len(SURFACE_TYPES) * 144
    prev = Image.new("RGB", (prev_w, prev_h), A8.INK)
    d = ImageDraw.Draw(prev)
    f12 = A4.font(12, True)
    f11 = A4.font(11)
    for c, (w, g) in enumerate(cols):
        d.text((128 + c * 142, 12), f"{w.upper()} ({g})", font=f12, fill=A8.GOLD)
    for r, surface in enumerate(SURFACE_TYPES):
        y0 = 42 + r * 144
        d.text((14, y0 + 52), surface.capitalize(), font=f12, fill=A8.BONE)
        d.text((14, y0 + 70), "64x64 @2x", font=f11, fill=A8.MUTED)
        base_arr = np.clip(A8.base_tex(surface, 64, seed=r + 7), 0, 255).astype(np.uint8)
        base_img = Image.fromarray(base_arr, "RGB").convert("RGBA")
        for c, (w, g) in enumerate(cols):
            cx, cy = c * cell + 1, r * cell + 1
            decal = atlas.crop((cx, cy, cx + 64, cy + 64))
            comp = base_img.copy()
            comp.alpha_composite(decal)
            prev.paste(comp.convert("RGB").resize((128, 128), Image.Resampling.NEAREST), (128 + c * 142, y0))
    prev.save(RAW_DIR / "w9c_wounds_preview.png")
    return meta


def build_combat_icons() -> list[dict]:
    """Build combat_icons_{64,32,20}px_atlas.png + combat_icons_index.json (ochre stamp)."""
    glyphs = G.ui_glyphs()
    cols = 8
    rows = math.ceil(len(glyphs) / cols)
    ink = (40, 30, 22)
    metas = []
    rects_by_key: dict[str, dict] = {
        g.key: {
            "key": g.key,
            "label": g.label,
            "category": g.category,
            "col": i % cols,
            "row": i // cols,
            "sizes": {},
        }
        for i, g in enumerate(glyphs)
    }

    for sz in (64, 32, 20):
        cell = sz + 2
        atlas = Image.new("RGBA", (cols * cell, rows * cell), (0, 0, 0, 0))
        for i, g in enumerate(glyphs):
            col, row = i % cols, i // cols
            gx, gy = col * cell, row * cell
            glyph_img = G.render_glyph(g, "stamp", sz, seed=i, ink=ink)
            atlas.alpha_composite(glyph_img, (gx + 1, gy + 1))
            rects_by_key[g.key]["sizes"][str(sz)] = {
                "cell_rect": [gx, gy, cell, cell],
                "sprite_rect": [gx + 1, gy + 1, sz, sz],
            }
        p = UI_VFX_DIR / f"combat_icons_{sz}px_atlas.png"
        metas.append(_save_checked_png(atlas, p, enforce_border_cell=(cell, cell)))

    index_payload = {
        "style": "ochre_stamp",
        "cols": cols,
        "rows": rows,
        "border_px": 1,
        "atlases": {str(sz): f"combat_icons_{sz}px_atlas.png" for sz in (64, 32, 20)},
        "entries": list(rects_by_key.values()),
    }
    (UI_VFX_DIR / "combat_icons_index.json").write_text(json.dumps(index_payload, indent=2), encoding="utf-8")

    # Build a crisp review composite showing 64 / 32 / 20 px on hide badge cards
    card_w, card_h = 200, 108
    show_cols = 4
    show_rows = math.ceil(len(glyphs) / show_cols)
    prev = Image.new("RGBA", (32 + show_cols * (card_w + 14), 32 + show_rows * (card_h + 12)), A8.INK + (255,))
    d = ImageDraw.Draw(prev)
    f12 = A4.font(12, True)
    f10 = A4.font(10)
    for i, g in enumerate(glyphs):
        c, r = i % show_cols, i // show_cols
        x0, y0 = 16 + c * (card_w + 14), 16 + r * (card_h + 12)
        d.rounded_rectangle([x0, y0, x0 + card_w, y0 + card_h], radius=6, fill=A8.SURFACE + (255,), outline=A8.EDGE + (255,))
        d.rounded_rectangle([x0 + 8, y0 + 8, x0 + 78, y0 + 78], radius=4, fill=(205, 180, 140, 255))
        prev.alpha_composite(G.render_glyph(g, "stamp", 64, seed=i, ink=ink), (x0 + 11, y0 + 11))
        d.rounded_rectangle([x0 + 86, y0 + 12, x0 + 122, y0 + 48], radius=4, fill=(205, 180, 140, 255))
        prev.alpha_composite(G.render_glyph(g, "stamp", 32, seed=i, ink=ink), (x0 + 88, y0 + 14))
        d.rounded_rectangle([x0 + 130, y0 + 18, x0 + 154, y0 + 42], radius=4, fill=(205, 180, 140, 255))
        prev.alpha_composite(G.render_glyph(g, "stamp", 20, seed=i, ink=ink), (x0 + 132, y0 + 20))
        d.text((x0 + 86, y0 + 56), g.label, font=f12, fill=A8.BONE)
        d.text((x0 + 86, y0 + 74), f"{g.category} · 64/32/20", font=f10, fill=A8.MUTED)
    prev.convert("RGB").save(RAW_DIR / "w9c_icons_preview.png")
    return metas


def _build_sheet_and_still(frames: list[Image.Image], base_name: str, still_idx: int | None = None) -> tuple[dict, dict]:
    """Assemble horizontal sprite sheet with 1 px clear margin around each frame + reduced-motion still."""
    fw, fh = frames[0].size
    n = len(frames)
    sheet = Image.new("RGBA", (fw * n, fh), (0, 0, 0, 0))
    for i, fr in enumerate(frames):
        # Clear 1 px border inside each frame cell so linear sampling never bleeds across frames
        arr = np.asarray(fr.convert("RGBA")).copy()
        arr[0, :, 3] = 0
        arr[-1, :, 3] = 0
        arr[:, 0, 3] = 0
        arr[:, -1, 3] = 0
        sheet.alpha_composite(Image.fromarray(arr, "RGBA"), (i * fw, 0))
    sheet_path = UI_VFX_DIR / f"{base_name}_sheet_{fw}x{fh}x{n}.png"
    sheet_meta = _save_checked_png(sheet, sheet_path, enforce_border_cell=(fw, fh))
    sheet_meta.update({"frames": n, "frame_px": [fw, fh], "border_px": 1})

    idx = still_idx if still_idx is not None else n // 3
    still = frames[idx].convert("RGBA")
    arr_s = np.asarray(still).copy()
    arr_s[0, :, 3] = 0
    arr_s[-1, :, 3] = 0
    arr_s[:, 0, 3] = 0
    arr_s[:, -1, 3] = 0
    still_path = UI_VFX_DIR / f"{base_name}_reduced_motion.png"
    still_meta = _save_checked_png(Image.fromarray(arr_s, "RGBA"), still_path)
    return sheet_meta, still_meta


def build_vfx_sheets() -> list[dict]:
    """Build 3 VFX sprite sheets + 3 *_reduced_motion.png stills and a review preview image."""
    results = []

    # 1. Waypoint puff smoke (12 frames, 48x128)
    wp_frames = []
    for f in range(12):
        hi = Image.new("RGBA", (48 * 4, 128 * 4), (0, 0, 0, 0))
        A4.smoke_column(hi, 48 * 2, 128 * 4 - 16, 128 * 4 - 44, "puffs", t=f / 12.0, scale=2.5)
        wp_frames.append(hi.resize((48, 128), Image.Resampling.LANCZOS))
    still_hi = Image.new("RGBA", (48 * 4, 128 * 4), (0, 0, 0, 0))
    A4.smoke_column(still_hi, 48 * 2, 128 * 4 - 16, 128 * 4 - 44, "puffs", still=True, scale=2.5)
    wp_still_img = still_hi.resize((48, 128), Image.Resampling.LANCZOS)
    s_meta, r_meta = _build_sheet_and_still(wp_frames, "fx_waypoint_smoke")
    _save_checked_png(wp_still_img, UI_VFX_DIR / "fx_waypoint_smoke_reduced_motion.png", enforce_border_cell=(48, 128))
    results.extend([s_meta, r_meta])

    # 2. Shrine activation smoke ring + rising embers (24 frames, 128x128)
    sh_frames = []
    rng_sh = random.Random(11)
    sh_embers = [(rng_sh.uniform(-38, 38), rng_sh.uniform(0, 1), rng_sh.uniform(0.8, 1.3)) for _ in range(18)]
    for f in range(24):
        t = f / 24.0
        S = 4
        fr = Image.new("RGBA", (128 * S, 128 * S), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        rad = (20 + t * 40) * S
        alpha = int(215 * (1.0 - t))
        d.ellipse([64 * S - rad, 70 * S - rad * 0.42, 64 * S + rad, 70 * S + rad * 0.42],
                  outline=(128, 122, 112, alpha), width=8 * S)
        fr = fr.filter(ImageFilter.GaussianBlur(4))
        d = ImageDraw.Draw(fr)
        for x0, ph, sp in sh_embers:
            p = (t * sp + ph) % 1.0
            x = max(8 * S, min(118 * S, (64 + x0 + math.sin(p * 7 + x0) * 4) * S))
            y = max(8 * S, min(118 * S, (118 - p * 106) * S))
            col = (255, int(124 + 90 * (1.0 - p)), 48, int(255 * (1.0 - p * 0.68)))
            d.rectangle([x, y, x + 2.2 * S, y + 2.2 * S], fill=col)
        sh_frames.append(fr.resize((128, 128), Image.Resampling.LANCZOS))
    s_meta, r_meta = _build_sheet_and_still(sh_frames, "fx_shrine_activate", still_idx=7)
    results.extend([s_meta, r_meta])

    # 3. Sparse lava embers (24 frames, 128x128)
    lv_frames = []
    rng_lv = random.Random(19)
    lv_parts = [(rng_lv.uniform(10, 116), rng_lv.uniform(0, 1), rng_lv.uniform(0.65, 1.35)) for _ in range(14)]
    for f in range(24):
        t = f / 24.0
        fr = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
        d = ImageDraw.Draw(fr)
        for x0, ph, sp in lv_parts:
            p = (t * sp + ph) % 1.0
            x = max(4.0, min(122.0, x0 + math.sin(p * 6 + x0) * 4.0))
            y = max(4.0, min(122.0, 122.0 - p * 116.0))
            a = 1.0 - p
            col = (255, int(118 + 102 * a), int(38 * a), int(255 * (0.42 + 0.58 * a)))
            d.rectangle([x, y, x + 1.5, y + 1.5], fill=col)
        lv_frames.append(fr)
    s_meta, r_meta = _build_sheet_and_still(lv_frames, "fx_lava_embers", still_idx=6)
    results.extend([s_meta, r_meta])

    # Render VFX review composite (sampled keyframes + reduced-motion stills over earthy/dark grounds)
    prev = Image.new("RGBA", (1280, 560), A8.INK + (255,))
    d = ImageDraw.Draw(prev)
    f14 = A4.font(14, True)
    f11 = A4.font(11)
    rows_spec = [
        ("fx_waypoint_smoke (48x128 x 12)", wp_frames[::2] + [wp_still_img], (74, 82, 66, 255), 48, 128),
        ("fx_shrine_activate (128x128 x 24)", [sh_frames[i] for i in (0, 4, 8, 12, 16, 20, 7)], (52, 58, 48, 255), 128, 128),
        ("fx_lava_embers (128x128 x 24)", [lv_frames[i] for i in (0, 4, 8, 12, 16, 20, 6)], (34, 26, 24, 255), 128, 128),
    ]
    y = 18
    for label, samples, bg_col, fw, fh in rows_spec:
        d.text((20, y), label, font=f14, fill=A8.GOLD)
        d.text((20, y + 22), "6 sample keyframes + rightmost reduced-motion still", font=f11, fill=A8.MUTED)
        for i, fr in enumerate(samples):
            x = 290 + i * 136
            tile = Image.new("RGBA", (fw, fh), bg_col)
            tile.alpha_composite(fr)
            scale = min(124 / fw, 124 / fh)
            nw, nh = int(fw * scale), int(fh * scale)
            prev.alpha_composite(tile.resize((nw, nh), Image.Resampling.NEAREST), (x + (124 - nw) // 2, y + 8))
            tag = "Reduced Still" if i == len(samples) - 1 else f"Frame {i}"
            d.text((x + 6, y + 136), tag, font=f11, fill=A8.GOLD if i == len(samples) - 1 else A8.BONE)
        y += 176
    prev.convert("RGB").save(RAW_DIR / "w9c_vfx_preview.png")
    return results


def main() -> int:
    UI_VFX_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    wound_meta = build_wound_overlays()
    icon_metas = build_combat_icons()
    vfx_metas = build_vfx_sheets()
    manifest = {
        "pack": "Wave 9C A8 Wounds, UI Icons & VFX",
        "files": [wound_meta] + icon_metas + vfx_metas,
    }
    (UI_VFX_DIR / "ui_vfx_manifest.json").write_text(json.dumps(manifest, indent=2), encoding="utf-8")
    print(f"WAVE 9C OK: {len(manifest['files'])} PNGs saved under {UI_VFX_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
