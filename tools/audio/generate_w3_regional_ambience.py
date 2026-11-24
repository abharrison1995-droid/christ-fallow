#!/usr/bin/env python3
"""Wave 3 Batch A7: Remaining 6 Regional Ambience Stereo Loops (8.0s 44.1 kHz WAVs + Waveform Sheet)."""

from __future__ import annotations

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(REPO_ROOT / "tools" / "assets" / "overhaul"))

import generate_stone_age_audio as base_audio
import generate_overhaul_audio_concepts as w1_audio
import psx_art_utils as u

SAMPLE_RATE = base_audio.SAMPLE_RATE
OUT_DIR = u.GALLERY_ROOT.parent / "ga-wave3-world-and-gb" / "a7"
WAV_DIR = OUT_DIR / "wav"


def gen_highland_ridges(seed: int):
    rng = random.Random(seed)
    dur_s = 8.0
    n = int(dur_s * SAMPLE_RATE)
    wind = w1_audio._make_seamless_noise(rng, dur_s, 220.0, 1450.0)
    gust = w1_audio._make_seamless_noise(random.Random(seed + 1), dur_s, 520.0, 2200.0)
    left, right = [0.0] * n, [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        swell = 0.55 + 0.45 * math.sin(2.0 * math.pi * (1.0 / dur_s) * t)
        left[i] = wind[i] * 0.42 + gust[i] * 0.24 * swell
        right[i] = wind[(i + 3200) % n] * 0.42 + gust[(i + 4800) % n] * 0.24 * (1.1 - swell * 0.5)
    # Distant hawk/eagle whistle
    for et, pan in [(2.2, -0.5), (5.9, 0.45)]:
        ei, en = int(et * SAMPLE_RATE), int(0.42 * SAMPLE_RATE)
        for k in range(en):
            kt = k / SAMPLE_RATE
            env = math.sin(math.pi * kt / 0.42) ** 1.3
            f = 2400.0 - kt * 1150.0
            v = math.sin(2.0 * math.pi * f * kt) * env * 0.14
            left[(ei + k) % n] += v * (0.5 - 0.5 * pan)
            right[(ei + k) % n] += v * (0.5 + 0.5 * pan)
    return left, right


def gen_volcanic_badlands(seed: int):
    rng = random.Random(seed)
    dur_s = 8.0
    n = int(dur_s * SAMPLE_RATE)
    rumble = w1_audio._make_seamless_noise(rng, dur_s, 40.0, 160.0)
    ash_wind = w1_audio._make_seamless_noise(random.Random(seed + 2), dur_s, 360.0, 1900.0)
    left, right = [0.0] * n, [0.0] * n
    for i in range(n):
        left[i] = rumble[i] * 0.58 + ash_wind[i] * 0.25
        right[i] = rumble[(i + 2100) % n] * 0.58 + ash_wind[(i + 4100) % n] * 0.25
    # Dry ember crackle ticks
    for c in range(22):
        ci = int(((c + 0.2) * (dur_s / 22.0)) * SAMPLE_RATE)
        cn = int(0.025 * SAMPLE_RATE)
        pan = -0.6 + (c % 5) * 0.3
        for k in range(cn):
            v = rng.uniform(-1.0, 1.0) * math.exp(-(k / SAMPLE_RATE) * 140.0) * 0.22
            left[(ci + k) % n] += v * (0.5 - 0.5 * pan)
            right[(ci + k) % n] += v * (0.5 + 0.5 * pan)
    return left, right


def gen_lakeshore(seed: int):
    rng = random.Random(seed)
    dur_s = 8.0
    n = int(dur_s * SAMPLE_RATE)
    lap = w1_audio._make_seamless_noise(rng, dur_s, 160.0, 1600.0)
    reeds = w1_audio._make_seamless_noise(random.Random(seed + 3), dur_s, 1400.0, 4200.0)
    left, right = [0.0] * n, [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        # 2 gentle shore wave swells per 8s
        wave_env = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(2.0 * math.pi * (2.0 / dur_s) * t)) ** 1.6
        left[i] = lap[i] * 0.48 * wave_env + reeds[i] * 0.12
        right[i] = lap[(i + 3700) % n] * 0.48 * wave_env + reeds[(i + 5200) % n] * 0.12
    return left, right


def gen_canyonlands(seed: int):
    rng = random.Random(seed)
    dur_s = 8.0
    n = int(dur_s * SAMPLE_RATE)
    canyon = w1_audio._make_seamless_noise(rng, dur_s, 140.0, 680.0)
    dust = w1_audio._make_seamless_noise(random.Random(seed + 4), dur_s, 900.0, 2800.0)
    f_res = round(146.8 * dur_s) / dur_s
    left, right = [0.0] * n, [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        breath = 0.5 + 0.5 * math.sin(2.0 * math.pi * (1.0 / dur_s) * t)
        hollow = math.sin(2.0 * math.pi * f_res * t) * 0.06 * breath
        left[i] = canyon[i] * 0.44 + dust[i] * 0.16 * breath + hollow
        right[i] = canyon[(i + 4400) % n] * 0.44 + dust[(i + 2900) % n] * 0.16 * breath - hollow * 0.6
    return left, right


def gen_central_mountains(seed: int):
    rng = random.Random(seed)
    dur_s = 8.0
    n = int(dur_s * SAMPLE_RATE)
    gale = w1_audio._make_seamless_noise(rng, dur_s, 280.0, 2400.0)
    frost = w1_audio._make_seamless_noise(random.Random(seed + 5), dur_s, 2200.0, 5400.0)
    left, right = [0.0] * n, [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        gust = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(2.0 * math.pi * (2.0 / dur_s) * t + 0.8))
        left[i] = gale[i] * 0.46 * gust + frost[i] * 0.14
        right[i] = gale[(i + 2800) % n] * 0.46 * (1.15 - gust * 0.4) + frost[(i + 4900) % n] * 0.14
    return left, right


def gen_marsh_basin(seed: int):
    rng = random.Random(seed)
    dur_s = 8.0
    n = int(dur_s * SAMPLE_RATE)
    bog = w1_audio._make_seamless_noise(rng, dur_s, 90.0, 520.0)
    buzz = w1_audio._make_seamless_noise(random.Random(seed + 6), dur_s, 2400.0, 4800.0)
    left, right = [0.0] * n, [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        hum = 0.65 + 0.35 * math.sin(2.0 * math.pi * (4.0 / dur_s) * t)
        left[i] = bog[i] * 0.36 + buzz[i] * 0.14 * hum
        right[i] = bog[(i + 3100) % n] * 0.36 + buzz[(i + 1800) % n] * 0.14 * hum
    # Frog croaks & water drips
    for ft, pan in [(1.2, -0.45), (3.6, 0.55), (6.1, -0.25)]:
        fi, fn = int(ft * SAMPLE_RATE), int(0.18 * SAMPLE_RATE)
        for k in range(fn):
            kt = k / SAMPLE_RATE
            env = math.sin(math.pi * kt / 0.18)
            v = (math.sin(2.0 * math.pi * 195.0 * kt) + 0.5 * math.sin(2.0 * math.pi * 390.0 * kt)) * env * 0.18
            left[(fi + k) % n] += v * (0.5 - 0.5 * pan)
            right[(fi + k) % n] += v * (0.5 + 0.5 * pan)
    return left, right


def main() -> None:
    WAV_DIR.mkdir(parents=True, exist_ok=True)
    specs = [
        ("ambience_highland_ridges_loop.wav", "Region 3: Highland Ridges (Wind + Eagle)", gen_highland_ridges, 401),
        ("ambience_volcanic_badlands_loop.wav", "Region 4: Volcanic Badlands (Rumble + Embers)", gen_volcanic_badlands, 402),
        ("ambience_lakeshore_loop.wav", "Region 5: Lakeshore (Shore Waves + Reeds)", gen_lakeshore, 403),
        ("ambience_canyonlands_loop.wav", "Region 6: Deep Canyonlands (Hollow Wind)", gen_canyonlands, 404),
        ("ambience_central_mountains_loop.wav", "Region 7: Central Mountains (Alpine Gale)", gen_central_mountains, 405),
        ("ambience_marsh_basin_loop.wav", "Region 8: Marsh Basin (Bog Chorus + Croaks)", gen_marsh_basin, 406),
    ]
    items = []
    for fname, title, fn, seed in specs:
        left, right = fn(seed)
        l_lim, _ = base_audio.soft_limit_stereo(left, right)
        base_audio.write_wav_stereo(WAV_DIR / fname, left, right)
        items.append((fname, title, l_lim))

    w, h = 1600, 760
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 3 Batch A7 / Regional Ambience Loops",
        "Six Remaining Regional Stereo Ambience Loops (8.0s Seamless @ 44.1 kHz)",
        "Completes A7 coverage across all 8 overhaul regions (Regions 1-2 Valley & Dense Forest delivered in Wave 1).",
    )
    f_lbl = u.load_font(13, bold=True)
    f_sm = u.load_font(11, bold=False)
    cw = (w - 84) // 2
    ch = (h - y0 - 54 - 20) // 3
    for idx, (fname, title, samples) in enumerate(items):
        r, c = divmod(idx, 2)
        bx = 28 + c * (cw + 28)
        by = y0 + r * (ch + 10)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch))
        ix0, iy0, ix1, iy1 = inner
        draw.text((ix0, iy0), title, fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((ix1 - 125, iy0), "Stereo Loop | 8.00s", fill=u.TEXT_ACCENT, font=f_sm)
        wy0, wy1 = iy0 + 22, iy1 - 16
        mid = (wy0 + wy1) // 2
        amp_h = max(10, (wy1 - wy0) // 2 - 2)
        draw.line((ix0, mid, ix1, mid), fill=(68, 63, 52))
        bins = ix1 - ix0
        step = max(1, len(samples) // max(1, bins))
        for px in range(bins):
            seg = samples[px * step : (px + 1) * step]
            if seg:
                pk = max(abs(min(seg)), abs(max(seg)))
                bh = int(pk * amp_h)
                draw.line((ix0 + px, mid - bh, ix0 + px, mid + bh), fill=(112, 168, 152))
        draw.text((ix0, iy1 - 14), fname, fill=u.TEXT_MUTED, font=f_sm)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 3 Batch A7 / Listen in captures/galleries/ga-wave3-world-and-gb/a7.html")
    u.save_sheet(sheet, OUT_DIR / "w3_a7_regional_ambience_waveforms.png")
    print(f"Wave 3 A7 (6 stereo WAVs + waveform sheet) written to {OUT_DIR}")


if __name__ == "__main__":
    main()
