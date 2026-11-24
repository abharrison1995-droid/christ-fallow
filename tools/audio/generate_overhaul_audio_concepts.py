#!/usr/bin/env python3
"""Deterministic Batch A7 Stone Age combat, shrine, hazard, and regional ambience WAV previews.

Writes preview WAVs and a waveform summary sheet into captures/galleries/ga-wave1-concept/a7/
without touching existing assets/audio/ files until owner approval.
"""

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
import psx_art_utils as u

SAMPLE_RATE = base_audio.SAMPLE_RATE
OUT_DIR = u.GALLERY_ROOT / "a7"
WAV_DIR = OUT_DIR / "wav"


def _make_seamless_noise(rng: random.Random, dur_s: float, low_hz: float, high_hz: float) -> list[float]:
    n = int(dur_s * SAMPLE_RATE)
    raw = base_audio.bandpass(base_audio.white_noise(rng, n), low_hz, high_hz)
    # Overlap-crossfade ends over 0.35s so the loop wraps cleanly with zero click
    fade_n = min(int(0.35 * SAMPLE_RATE), n // 4)
    out = list(raw)
    for i in range(fade_n):
        w = i / max(1, fade_n)
        out[i] = raw[i] * w + raw[n - fade_n + i] * (1.0 - w)
    return out


def gen_swing_whoosh(seed: int, force: str) -> list[float]:
    rng = random.Random(seed)
    cfg = {
        "light": (0.19, 680.0, 2200.0, 0.55),
        "medium": (0.28, 380.0, 1450.0, 0.72),
        "heavy": (0.42, 160.0, 780.0, 0.90),
    }[force]
    dur_s, lo, hi, gain = cfg
    n = int(dur_s * SAMPLE_RATE)
    noise = base_audio.bandpass(base_audio.white_noise(rng, n), lo, hi)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        u_t = t / dur_s
        env = math.sin(math.pi * (u_t ** 0.8)) ** 1.35
        # Pitch-sweeping air rush
        sweep_hz = (lo + hi) * (0.45 + 0.55 * math.sin(math.pi * u_t))
        air_tone = math.sin(2.0 * math.pi * sweep_hz * 0.25 * t) * 0.16
        out[i] = (noise[i] * 0.92 + air_tone) * env * gain
    return out


def gen_impact_flesh(seed: int, dmg_type: str) -> list[float]:
    rng = random.Random(seed)
    if dmg_type == "blunt":
        dur_s = 0.24
        n = int(dur_s * SAMPLE_RATE)
        noise = base_audio.one_pole_lowpass(base_audio.white_noise(rng, n), 580.0)
        out = [0.0] * n
        for i in range(n):
            t = i / SAMPLE_RATE
            thud = math.sin(2.0 * math.pi * (115.0 * math.exp(-t * 14.0) + 46.0) * t) * math.exp(-t * 16.0)
            body = noise[i] * math.exp(-t * 22.0) * 0.75
            out[i] = thud * 0.85 + body
        return out
    elif dmg_type == "slash":
        dur_s = 0.22
        n = int(dur_s * SAMPLE_RATE)
        tear = base_audio.bandpass(base_audio.white_noise(rng, n), 950.0, 4200.0)
        meat = base_audio.one_pole_lowpass(base_audio.white_noise(rng, n), 450.0)
        out = [0.0] * n
        for i in range(n):
            t = i / SAMPLE_RATE
            snap = math.sin(2.0 * math.pi * 240.0 * t) * math.exp(-t * 34.0) * 0.45
            out[i] = tear[i] * math.exp(-t * 19.0) * 0.82 + meat[i] * math.exp(-t * 24.0) * 0.50 + snap
        return out
    else:  # stab
        dur_s = 0.20
        n = int(dur_s * SAMPLE_RATE)
        puncture = base_audio.bandpass(base_audio.white_noise(rng, n), 1400.0, 5200.0)
        out = [0.0] * n
        for i in range(n):
            t = i / SAMPLE_RATE
            poke = math.sin(2.0 * math.pi * (310.0 * math.exp(-t * 24.0) + 82.0) * t) * math.exp(-t * 26.0)
            out[i] = poke * 0.80 + puncture[i] * math.exp(-t * 28.0) * 0.65
        return out


def gen_impact_armour(seed: int, dmg_type: str) -> list[float]:
    rng = random.Random(seed)
    if dmg_type == "blunt":
        # Heavy damped hide/bone rattle + low knock
        dur_s = 0.28
        n = int(dur_s * SAMPLE_RATE)
        scuff = base_audio.bandpass(base_audio.white_noise(rng, n), 340.0, 1450.0)
        out = [0.0] * n
        for i in range(n):
            t = i / SAMPLE_RATE
            knock = math.sin(2.0 * math.pi * 145.0 * t) * math.exp(-t * 18.0) * 0.72
            rattle = math.sin(2.0 * math.pi * 390.0 * t) * math.exp(-t * 26.0) * 0.35
            out[i] = knock + rattle + scuff[i] * math.exp(-t * 16.0) * 0.55
        return out
    elif dmg_type == "slash":
        # Sharp leather/bone scrape deflection
        dur_s = 0.25
        n = int(dur_s * SAMPLE_RATE)
        scrape = base_audio.bandpass(base_audio.white_noise(rng, n), 1650.0, 5400.0)
        out = [0.0] * n
        for i in range(n):
            t = i / SAMPLE_RATE
            clack = (math.sin(2.0 * math.pi * 760.0 * t) + math.sin(2.0 * math.pi * 1140.0 * t) * 0.5) * math.exp(-t * 29.0)
            out[i] = clack * 0.52 + scrape[i] * math.exp(-t * 18.0) * 0.78
        return out
    else:  # stab on bone/wood plate
        dur_s = 0.26
        n = int(dur_s * SAMPLE_RATE)
        chip = base_audio.bandpass(base_audio.white_noise(rng, n), 2100.0, 6200.0)
        out = [0.0] * n
        for i in range(n):
            t = i / SAMPLE_RATE
            knock = (
                math.sin(2.0 * math.pi * 620.0 * t) * 0.6
                + math.sin(2.0 * math.pi * 985.0 * t) * 0.45
                + math.sin(2.0 * math.pi * 1490.0 * t) * 0.25
            ) * math.exp(-t * 24.0)
            out[i] = knock * 0.68 + chip[i] * math.exp(-t * 32.0) * 0.55
        return out


def gen_guard_block(seed: int) -> list[float]:
    rng = random.Random(seed)
    dur_s = 0.26
    n = int(dur_s * SAMPLE_RATE)
    thump = base_audio.one_pole_lowpass(base_audio.white_noise(rng, n), 920.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        wood = (math.sin(2.0 * math.pi * 245.0 * t) + 0.5 * math.sin(2.0 * math.pi * 410.0 * t)) * math.exp(-t * 20.0)
        out[i] = wood * 0.72 + thump[i] * math.exp(-t * 17.0) * 0.65
    return out


def gen_guard_parry(seed: int) -> list[float]:
    rng = random.Random(seed)
    dur_s = 0.44
    n = int(dur_s * SAMPLE_RATE)
    spark = base_audio.bandpass(base_audio.white_noise(rng, n), 2400.0, 6800.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        # Flint-on-bone resonant deflection ring + crisp crack
        ring = (
            math.sin(2.0 * math.pi * 1120.0 * t) * 0.55
            + math.sin(2.0 * math.pi * 1740.0 * t) * 0.42
            + math.sin(2.0 * math.pi * 2680.0 * t) * 0.25
        ) * math.exp(-t * 9.5)
        crack = spark[i] * math.exp(-t * 36.0) * 0.75
        out[i] = ring * 0.68 + crack
    return out


def gen_exhausted_breathing(seed: int) -> list[float]:
    rng = random.Random(seed)
    dur_s = 1.35
    n = int(dur_s * SAMPLE_RATE)
    breath_noise = base_audio.bandpass(base_audio.white_noise(rng, n), 380.0, 2100.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        # Two ragged inhale/exhale cycles
        cycle = 0.0
        for start, span, amp in [(0.04, 0.52, 0.78), (0.66, 0.62, 0.85)]:
            if start <= t <= start + span:
                u_t = (t - start) / span
                cycle += math.sin(math.pi * u_t) ** 1.4 * amp
        throat = math.sin(2.0 * math.pi * 138.0 * t) * 0.14 * cycle
        out[i] = (breath_noise[i] * 0.78 + throat) * cycle
    return out


def gen_shrine_activate(seed: int) -> list[float]:
    rng = random.Random(seed)
    dur_s = 1.60
    n = int(dur_s * SAMPLE_RATE)
    wind = base_audio.bandpass(base_audio.white_noise(rng, n), 240.0, 1400.0)
    out = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        env = math.sin(math.pi * min(1.0, t / 0.12) * 0.5) * math.exp(-max(0.0, t - 0.12) * 1.9)
        # Deep ceremonial horn + stone hum + bone chime
        horn = (math.sin(2.0 * math.pi * 110.0 * t) * 0.55 + math.sin(2.0 * math.pi * 165.0 * t) * 0.35)
        chime = math.sin(2.0 * math.pi * 528.0 * t) * math.exp(-t * 3.8) * 0.28
        out[i] = (horn + wind[i] * 0.32) * env + chime
    return out


def gen_shrine_complete(seed: int) -> list[float]:
    rng = random.Random(seed)
    dur_s = 2.00
    n = int(dur_s * SAMPLE_RATE)
    out = [0.0] * n
    notes = [(0.0, 220.0, 0.55), (0.16, 293.66, 0.60), (0.34, 440.0, 0.75), (0.54, 587.33, 0.65)]
    drum = base_audio.make_hand_drum(0.45, 68.0, 0.85)
    for idx, d_s in enumerate(drum):
        if idx < n:
            out[idx] += d_s * 0.65
    for start, freq, amp in notes:
        si = int(start * SAMPLE_RATE)
        for i in range(si, n):
            lt = (i - si) / SAMPLE_RATE
            env = (1.0 - math.exp(-lt * 45.0)) * math.exp(-lt * 2.3)
            tone = math.sin(2.0 * math.pi * freq * lt) * 0.65 + math.sin(2.0 * math.pi * freq * 2.0 * lt) * 0.25
            out[i] += tone * env * amp * 0.42
    shimmer = base_audio.bandpass(base_audio.white_noise(rng, n), 1800.0, 4800.0)
    for i in range(n):
        t = i / SAMPLE_RATE
        out[i] += shimmer[i] * math.exp(-t * 2.5) * 0.08
    return out


def gen_lava_hiss_loop(seed: int) -> tuple[list[float], list[float]]:
    rng = random.Random(seed)
    dur_s = 6.0
    n = int(dur_s * SAMPLE_RATE)
    hiss = _make_seamless_noise(rng, dur_s, 450.0, 3400.0)
    rumble = _make_seamless_noise(random.Random(seed + 1), dur_s, 45.0, 170.0)
    left = [0.0] * n
    right = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        mod_l = 0.72 + 0.28 * math.sin(2.0 * math.pi * (2.0 / dur_s) * t)
        mod_r = 0.72 + 0.28 * math.cos(2.0 * math.pi * (2.0 / dur_s) * t)
        left[i] = hiss[i] * 0.42 * mod_l + rumble[i] * 0.65
        right[i] = hiss[(i + 1900) % n] * 0.42 * mod_r + rumble[(i + 900) % n] * 0.65
    # Periodic bubble pops
    for b in range(14):
        bt = (b + 0.3) * (dur_s / 14.0)
        bi = int(bt * SAMPLE_RATE)
        pop_n = int(0.09 * SAMPLE_RATE)
        f0 = 130.0 + (b % 4) * 35.0
        pan = -0.5 + (b % 5) * 0.25
        for k in range(pop_n):
            kt = k / SAMPLE_RATE
            val = math.sin(2.0 * math.pi * (f0 + kt * 420.0) * kt) * math.exp(-kt * 42.0) * 0.26
            idx = (bi + k) % n
            left[idx] += val * (0.5 - 0.5 * pan)
            right[idx] += val * (0.5 + 0.5 * pan)
    return left, right


def gen_waterfall_loop(seed: int) -> tuple[list[float], list[float]]:
    rng = random.Random(seed)
    dur_s = 6.0
    n = int(dur_s * SAMPLE_RATE)
    roar = _make_seamless_noise(rng, dur_s, 90.0, 720.0)
    spray = _make_seamless_noise(random.Random(seed + 2), dur_s, 1100.0, 5600.0)
    left = [0.0] * n
    right = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        swell = 0.85 + 0.15 * math.sin(2.0 * math.pi * (1.0 / dur_s) * t)
        left[i] = (roar[i] * 0.58 + spray[i] * 0.38) * swell
        right[i] = (roar[(i + 2400) % n] * 0.58 + spray[(i + 3100) % n] * 0.38) * swell
    return left, right


def gen_ambience_temperate_valley(seed: int) -> tuple[list[float], list[float]]:
    rng = random.Random(seed)
    dur_s = 8.0
    n = int(dur_s * SAMPLE_RATE)
    breeze = _make_seamless_noise(rng, dur_s, 180.0, 1200.0)
    water = _make_seamless_noise(random.Random(seed + 3), dur_s, 450.0, 2400.0)
    left = [0.0] * n
    right = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        gust = 0.55 + 0.45 * math.sin(2.0 * math.pi * (1.0 / dur_s) * t)
        left[i] = breeze[i] * 0.34 * gust + water[i] * 0.16
        right[i] = breeze[(i + 4400) % n] * 0.34 * (1.1 - gust * 0.5) + water[(i + 2200) % n] * 0.16
    # Gentle songbird chirps
    for ct, base_f, pan in [(1.1, 2350.0, -0.45), (3.4, 2680.0, 0.55), (5.8, 2150.0, -0.25)]:
        ci = int(ct * SAMPLE_RATE)
        cn = int(0.14 * SAMPLE_RATE)
        for k in range(cn):
            kt = k / SAMPLE_RATE
            env = math.sin(math.pi * kt / 0.14)
            f = base_f + 420.0 * math.sin(kt * 28.0)
            val = math.sin(2.0 * math.pi * f * kt) * env * 0.12
            idx = (ci + k) % n
            left[idx] += val * (0.5 - 0.5 * pan)
            right[idx] += val * (0.5 + 0.5 * pan)
    return left, right


def gen_ambience_dense_forest(seed: int) -> tuple[list[float], list[float]]:
    rng = random.Random(seed)
    dur_s = 8.0
    n = int(dur_s * SAMPLE_RATE)
    canopy = _make_seamless_noise(rng, dur_s, 140.0, 960.0)
    rustle = _make_seamless_noise(random.Random(seed + 4), dur_s, 1600.0, 4800.0)
    left = [0.0] * n
    right = [0.0] * n
    for i in range(n):
        t = i / SAMPLE_RATE
        sway = 0.65 + 0.35 * math.sin(2.0 * math.pi * (2.0 / dur_s) * t)
        left[i] = canopy[i] * 0.38 + rustle[i] * 0.14 * sway
        right[i] = canopy[(i + 3500) % n] * 0.38 + rustle[(i + 5100) % n] * 0.14 * (1.2 - sway * 0.4)
    # Distant hollow wood-owl / branch creaks
    for ot, f0, pan in [(1.8, 390.0, 0.50), (4.9, 360.0, -0.45)]:
        oi = int(ot * SAMPLE_RATE)
        on = int(0.45 * SAMPLE_RATE)
        for k in range(on):
            kt = k / SAMPLE_RATE
            env = math.sin(math.pi * kt / 0.45) ** 1.4
            val = math.sin(2.0 * math.pi * (f0 - kt * 28.0) * kt) * env * 0.15
            idx = (oi + k) % n
            left[idx] += val * (0.5 - 0.5 * pan)
            right[idx] += val * (0.5 + 0.5 * pan)
    return left, right


def _draw_waveform_sheet(items: list[tuple[str, str, list[float], str]]) -> None:
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A7 / Audio Concept Previews",
        "Combat, Shrine, Hazard & Regional Ambience Waveform Overview",
        "18 deterministic 44.1 kHz WAV previews ready for playback in the HTML Gallery (a7.html).",
    )
    cols = 3
    rows = 6
    cw = (w - 56 - (cols - 1) * 16) // cols
    ch = (h - y0 - 54 - (rows - 1) * 10) // rows
    f_lbl = u.load_font(12, bold=True)
    f_sm = u.load_font(11, bold=False)

    for idx, (fname, title, samples, cat) in enumerate(items):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 10)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch))
        ix0, iy0, ix1, iy1 = inner
        dur = len(samples) / SAMPLE_RATE
        draw.text((ix0, iy0), title, fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((ix1 - 120, iy0), f"{cat} | {dur:.2f}s", fill=u.TEXT_ACCENT, font=f_sm)

        wy0, wy1 = iy0 + 20, iy1 - 14
        mid = (wy0 + wy1) // 2
        amp_h = max(8, (wy1 - wy0) // 2 - 2)
        draw.line((ix0, mid, ix1, mid), fill=(68, 63, 52), width=1)
        bins = ix1 - ix0
        step = max(1, len(samples) // max(1, bins))
        for px in range(bins):
            seg = samples[px * step : (px + 1) * step]
            if not seg:
                continue
            pk = max(abs(min(seg)), abs(max(seg)))
            bh = int(pk * amp_h)
            col = (214, 158, 68) if "Loop" not in cat else (112, 168, 152)
            draw.line((ix0 + px, mid - bh, ix0 + px, mid + bh), fill=col, width=1)
        draw.text((ix0, iy1 - 13), fname, fill=u.TEXT_MUTED, font=f_sm)

    u.draw_footer(draw, w, h, "Christ Fallow / Batch A7 Audio / Generated via tools/audio/generate_overhaul_audio_concepts.py")
    u.save_sheet(sheet, OUT_DIR / "a7_01_waveforms.png")


def main() -> None:
    WAV_DIR.mkdir(parents=True, exist_ok=True)
    mono_specs = [
        ("swing_whoosh_light.wav", "Swing Whoosh: Light", lambda s: gen_swing_whoosh(s, "light"), 301, "Swing"),
        ("swing_whoosh_medium.wav", "Swing Whoosh: Medium", lambda s: gen_swing_whoosh(s, "medium"), 302, "Swing"),
        ("swing_whoosh_heavy.wav", "Swing Whoosh: Heavy", lambda s: gen_swing_whoosh(s, "heavy"), 303, "Swing"),
        ("impact_blunt_flesh.wav", "Impact: Blunt on Flesh", lambda s: gen_impact_flesh(s, "blunt"), 304, "Flesh"),
        ("impact_slash_flesh.wav", "Impact: Slash on Flesh", lambda s: gen_impact_flesh(s, "slash"), 305, "Flesh"),
        ("impact_stab_flesh.wav", "Impact: Stab on Flesh", lambda s: gen_impact_flesh(s, "stab"), 306, "Flesh"),
        ("impact_blunt_armour.wav", "Impact: Blunt on Armour", lambda s: gen_impact_armour(s, "blunt"), 307, "Armour"),
        ("impact_slash_armour.wav", "Impact: Slash on Armour", lambda s: gen_impact_armour(s, "slash"), 308, "Armour"),
        ("impact_stab_armour.wav", "Impact: Stab on Armour", lambda s: gen_impact_armour(s, "stab"), 309, "Armour"),
        ("guard_block.wav", "Guard: Block Thud", gen_guard_block, 310, "Defence"),
        ("guard_parry.wav", "Guard: Deflect / Parry", gen_guard_parry, 311, "Defence"),
        ("exhausted_breathing.wav", "Exhausted Breathing", gen_exhausted_breathing, 312, "Stamina"),
        ("shrine_activate.wav", "Shrine Activation Stinger", gen_shrine_activate, 313, "Shrine"),
        ("shrine_complete.wav", "Shrine Completion Stinger", gen_shrine_complete, 314, "Shrine"),
    ]
    stereo_specs = [
        ("lava_hiss_loop.wav", "Hazard Loop: Lava Hiss", gen_lava_hiss_loop, 315, "Loop"),
        ("waterfall_loop.wav", "Hazard Loop: Waterfall", gen_waterfall_loop, 316, "Loop"),
        ("ambience_temperate_valley_loop.wav", "Region Loop: Temperate Valley", gen_ambience_temperate_valley, 317, "Loop"),
        ("ambience_dense_forest_loop.wav", "Region Loop: Dense Forest", gen_ambience_dense_forest, 318, "Loop"),
    ]

    wave_items: list[tuple[str, str, list[float], str]] = []
    for fname, title, fn, seed, cat in mono_specs:
        samples = base_audio.soft_limit(fn(seed))
        base_audio.write_wav_mono(WAV_DIR / fname, samples)
        wave_items.append((fname, title, samples, cat))
    for fname, title, fn, seed, cat in stereo_specs:
        left, right = fn(seed)
        l_lim, _ = base_audio.soft_limit_stereo(left, right)
        base_audio.write_wav_stereo(WAV_DIR / fname, left, right)
        wave_items.append((fname, title, l_lim, cat))

    _draw_waveform_sheet(wave_items)
    print(f"A7 audio concepts ({len(wave_items)} WAVs + waveform sheet) written to {OUT_DIR}")


if __name__ == "__main__":
    main()
