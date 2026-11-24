#!/usr/bin/env python3
"""Procedurally synthesize A7 concept audio style samples for owner review."""

from __future__ import annotations

import argparse
import json
import wave
from pathlib import Path

import numpy as np

SR = 22050
PEAK = 0.89


def _pow2_ge(n: int) -> int:
    return 1 << int(np.ceil(np.log2(max(4, n))))


def fft_shape(x: np.ndarray, gain) -> np.ndarray:
    n = len(x)
    nfft = _pow2_ge(2 * n - 1)
    spec = np.fft.rfft(x, nfft)
    freqs = np.fft.rfftfreq(nfft, 1.0 / SR)
    return np.fft.irfft(spec * gain(freqs), nfft)[:n]


def shaped_noise(rng, n: int, gain) -> np.ndarray:
    return fft_shape(rng.standard_normal(n), gain)


def lp(fc: float, order: int = 1):
    def gain(f):
        return 1.0 / np.sqrt(1.0 + (f / max(fc, 1.0)) ** (2 * order))
    return gain


def hp(fc: float, order: int = 1):
    def gain(f):
        return 1.0 / np.sqrt(1.0 + (max(fc, 1.0) / np.maximum(f, 1e-9)) ** (2 * order))
    return gain


def band(f0: float, bw_oct: float = 1.0):
    def gain(f):
        return np.exp(-0.5 * (np.log2(np.maximum(f, 20.0) / max(f0, 20.0)) / max(bw_oct, 0.02)) ** 2)
    return gain


def mix_gain(*pairs):
    def gain(f):
        out = np.zeros_like(f)
        for g, w in pairs:
            out = out + g(f) * w
        return out
    return gain


def control_noise(rng, n: int, rate_hz: float, lo: float, hi: float) -> np.ndarray:
    m = max(2, int(rate_hz * n / SR) + 2)
    vals = rng.random(m)
    xi = np.linspace(0.0, float(m - 1), n)
    v = np.interp(xi, np.arange(m, dtype=float), vals)
    return lo + (hi - lo) * v


def slow_lfo(rng, n: int, freq: float, lo: float, hi: float) -> np.ndarray:
    t = np.arange(n) / SR
    ph1 = rng.uniform(0.0, 2.0 * np.pi)
    ph2 = rng.uniform(0.0, 2.0 * np.pi)
    v = 0.6 * np.sin(2.0 * np.pi * freq * t + ph1) + 0.4 * np.sin(2.0 * np.pi * freq * 0.41 * t + ph2)
    return np.clip(lo + (hi - lo) * (0.5 + 0.5 * v), lo, hi)


def glide_sine(t: np.ndarray, f0: float, f1: float, glide: float = 0.05) -> np.ndarray:
    f = f1 + (f0 - f1) * np.exp(-t / max(glide, 1e-6))
    return np.sin(2.0 * np.pi * np.cumsum(f) / SR)


def thump(rng, dur: float, f0: float = 110.0, f1: float = 48.0, decay: float = 0.18,
          noise_fc: float = 250.0, noise_amt: float = 0.5, attack: float = 0.004) -> np.ndarray:
    n = max(8, int(dur * SR))
    t = np.arange(n) / SR
    body = glide_sine(t, f0, f1, max(0.02, decay * 0.35))
    body *= (1.0 - np.exp(-t / max(attack, 1e-5))) * np.exp(-t / max(decay, 1e-5))
    nz = shaped_noise(rng, n, lp(noise_fc))
    nz *= (1.0 - np.exp(-t / 0.002)) * np.exp(-t / max(decay * 0.7, 1e-5)) * noise_amt
    return body + nz


def knock(rng, dur: float, freqs, decays=None, amps=None) -> np.ndarray:
    n = max(8, int(dur * SR))
    t = np.arange(n) / SR
    out = np.zeros(n)
    if decays is None:
        decays = [30.0] * len(freqs)
    if amps is None:
        amps = [1.0 / len(freqs)] * len(freqs)
    for f, d, a in zip(freqs, decays, amps):
        out = out + a * np.exp(-t * d) * np.sin(2.0 * np.pi * f * t + rng.uniform(0.0, 2.0 * np.pi))
    return out


def tiny_click(rng, dur: float, decay: float, amp: float, tone_f: float | None = None) -> np.ndarray:
    n = max(4, int(dur * SR))
    t = np.arange(n) / SR
    env = (1.0 - np.exp(-t / 0.0004)) * np.exp(-t / max(decay, 1e-4))
    nz = np.diff(np.concatenate(([0.0], rng.standard_normal(n))))
    nz = nz / (np.max(np.abs(nz)) + 1e-9)
    sig = nz * env
    if tone_f is not None:
        sig = sig + 0.8 * np.sin(2.0 * np.pi * tone_f * t + rng.uniform(0.0, 2.0 * np.pi)) * np.exp(
            -t / (max(decay, 1e-4) * 2.0)
        )
    return sig * amp


def room(x: np.ndarray, mix: float = 0.8) -> np.ndarray:
    n = len(x)
    send = np.zeros(n)
    for d, g in ((0.075, 0.28), (0.14, 0.16), (0.23, 0.09), (0.36, 0.045)):
        k = int(d * SR)
        if 0 < k < n:
            send[k:] = send[k:] + x[:n - k] * g
    send = fft_shape(send, lp(2600))
    return x + send * mix


def add_at(dst: np.ndarray, start: int, sig: np.ndarray, gain: float = 1.0) -> None:
    if start >= len(dst) or start < 0:
        return
    m = min(len(sig), len(dst) - start)
    if m > 0:
        dst[start:start + m] = dst[start:start + m] + sig[:m] * gain


def blend(base: np.ndarray, extra: np.ndarray, gain: float = 1.0) -> np.ndarray:
    out = np.array(base, dtype=np.float64)
    e = np.asarray(extra, dtype=np.float64)
    m = min(len(out), len(e))
    if m > 0:
        out[:m] = out[:m] + e[:m] * gain
    return out


def stft_sweep_band(x: np.ndarray, center_fn, bw_oct: float = 1.0,
                    nfft: int = 1024, hop: int = 256) -> np.ndarray:
    n = len(x)
    win = 0.5 - 0.5 * np.cos(2.0 * np.pi * np.arange(nfft) / nfft)
    pad = np.concatenate([np.zeros(nfft), x, np.zeros(nfft)])
    out = np.zeros(len(pad))
    norm = np.zeros(len(pad))
    freqs = np.fft.rfftfreq(nfft, 1.0 / SR)
    for start in range(0, max(1, len(pad) - nfft + 1), hop):
        seg = pad[start:start + nfft]
        X = np.fft.rfft(seg * win)
        tmid = (start + 0.5 * nfft - nfft) / SR
        tmid = float(np.clip(tmid, 0.0, (n - 1) / SR if n > 1 else 0.0))
        f0 = float(center_fn(tmid))
        g = np.exp(-0.5 * (np.log2(np.maximum(freqs, 20.0) / max(f0, 20.0)) / max(bw_oct, 0.02)) ** 2)
        y = np.fft.irfft(X * g, nfft) * win
        out[start:start + nfft] = out[start:start + nfft] + y
        norm[start:start + nfft] = norm[start:start + nfft] + win * win
    out = out / np.maximum(norm, 1e-6)
    return out[nfft:nfft + n]


def seamless(x: np.ndarray, length: int, cross_s: float = 1.5) -> np.ndarray:
    extra = min(int(cross_s * SR), length // 2, max(0, len(x) - length))
    head = x[:length].copy()
    if extra <= 0:
        return head
    tail = x[length:length + extra]
    t = np.linspace(0.0, np.pi / 2.0, extra, endpoint=True)
    head[:extra] = head[:extra] * np.sin(t) + tail * np.cos(t)
    return head


def finalize(x: np.ndarray, loop: bool) -> np.ndarray:
    x = np.nan_to_num(np.asarray(x, dtype=np.float64), nan=0.0, posinf=0.0, neginf=0.0)
    n = len(x)
    if not loop and n > 4:
        a = min(int(0.003 * SR), n // 2)
        b = min(int(0.018 * SR), n // 2)
        if a:
            x[:a] = x[:a] * np.linspace(0.0, 1.0, a)
        if b:
            x[-b:] = x[-b:] * np.linspace(1.0, 0.0, b)
    peak = float(np.max(np.abs(x))) if n else 0.0
    if peak > 1e-9:
        x = x * (PEAK / peak)
    return x


def write_wav(path: Path, x: np.ndarray) -> None:
    pcm = np.clip(np.round(x * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())


def add_bird(out: np.ndarray, rng, start: int, base_f: float, notes: int = 2, amp: float = 0.08) -> None:
    pos = start
    for _ in range(notes):
        dur = rng.uniform(0.045, 0.095)
        m = max(8, int(dur * SR))
        t = np.arange(m) / SR
        f0 = base_f * rng.uniform(0.9, 1.12)
        f1 = f0 * rng.uniform(0.72, 1.35)
        u = t / dur
        freq = f0 + (f1 - f0) * u
        ph = 2.0 * np.pi * np.cumsum(freq) / SR
        env = (1.0 - np.exp(-t / 0.004)) * np.exp(-t / (dur * 0.5))
        sig = np.sin(ph) * env * amp * rng.uniform(0.7, 1.0)
        add_at(out, pos, sig)
        pos = pos + int((dur + rng.uniform(0.015, 0.065)) * SR)


def make_creak(rng, n: int) -> np.ndarray:
    train = np.zeros(n)
    tpos = 0.0
    while tpos < n / SR:
        idx = int(tpos * SR)
        if idx < n:
            train[idx] = train[idx] + rng.uniform(-1.0, 1.0)
        tpos = tpos + rng.uniform(0.022, 0.042)
    f_start = rng.uniform(150.0, 235.0)
    f_end = f_start * rng.uniform(0.8, 1.3)

    def center(tt):
        return f_start + (f_end - f_start) * (tt / (n / SR)) + 18.0 * np.sin(2.0 * np.pi * 0.7 * tt)

    out = stft_sweep_band(train, center, bw_oct=0.35)
    t = np.arange(n) / SR
    out = out * (1.0 - np.exp(-t / 0.25)) * np.exp(-t / ((n / SR) * 0.6))
    peak = float(np.max(np.abs(out)))
    if peak > 1e-9:
        out = out / peak
    return out


def gen_valley(rng, n: int, warm: bool = False) -> np.ndarray:
    if not warm:
        river = shaped_noise(rng, n, mix_gain((lp(1500), 1.0), (hp(70), 0.7), (band(700, 1.6), 0.5)))
        river = river * slow_lfo(rng, n, 0.17, 0.55, 1.0)
        wind = shaped_noise(rng, n, lp(350, 2)) * slow_lfo(rng, n, 0.07, 0.1, 0.45)
        out = river * 0.55 + wind * 0.25
        for _ in range(85):
            s = int(rng.integers(0, n))
            dur = rng.uniform(0.035, 0.11)
            m = max(8, int(dur * SR))
            t = np.arange(m) / SR
            f0 = rng.uniform(350.0, 900.0)
            f1 = f0 * rng.uniform(0.55, 0.85)
            ph = 2.0 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-t / 0.02)) / SR
            env = (1.0 - np.exp(-t / 0.002)) * np.exp(-t / (dur * 0.55))
            add_at(out, s, np.sin(ph) * env * rng.uniform(0.03, 0.14))
        for _ in range(16):
            add_bird(out, rng, int(rng.integers(0, n)), rng.uniform(2200.0, 3600.0),
                     notes=int(rng.integers(1, 4)), amp=rng.uniform(0.035, 0.08))
    else:
        river = shaped_noise(rng, n, mix_gain((lp(850, 2), 1.0), (band(300, 1.5), 0.6), (hp(50), 0.5)))
        river = river * slow_lfo(rng, n, 0.09, 0.55, 1.0)
        out = river * 0.7
        grass = shaped_noise(rng, n, mix_gain((band(3000, 1.1), 1.0), (hp(1200), 0.5)))
        grass = grass * control_noise(rng, n, 7.0, 0.08, 0.55)
        out = out + grass * 0.18
        for _ in range(4):
            s = int(rng.integers(0, max(1, n - int(1.2 * SR))))
            dur = rng.uniform(0.5, 1.1)
            m = int(dur * SR)
            t = np.arange(m) / SR
            f = rng.uniform(420.0, 820.0)
            sig = np.sin(2.0 * np.pi * f * t + 0.5 * np.sin(2.0 * np.pi * 4.5 * t))
            sig = sig * (1.0 - np.exp(-t / 0.05)) * np.exp(-t / (dur * 0.5))
            add_at(out, s, sig * 0.05)
        t = np.arange(n) / SR
        phase = np.mod(t * 24.0, 1.0)
        pulse = np.where(phase < 0.12, np.sin(np.pi * phase / 0.12) ** 2, 0.0)
        out = out + np.sin(2.0 * np.pi * 4300.0 * t) * pulse * 0.012
    return out


def gen_forest(rng, n: int, dark: bool = False) -> np.ndarray:
    if not dark:
        out = shaped_noise(rng, n, mix_gain((lp(300, 2), 1.0), (band(500, 1.5), 0.3)))
        out = out * slow_lfo(rng, n, 0.06, 0.45, 1.0) * 0.7
        for _ in range(28):
            s = int(rng.integers(0, n))
            f = rng.uniform(1400.0, 3400.0)
            m = max(8, int(rng.uniform(0.05, 0.12) * SR))
            t = np.arange(m) / SR
            sig = np.exp(-t * rng.uniform(35.0, 70.0)) * np.sin(2.0 * np.pi * f * t) * rng.uniform(0.03, 0.1)
            add_at(out, s, sig)
            add_at(out, s, tiny_click(rng, rng.uniform(0.01, 0.02), 0.004, 0.05))
        for _ in range(3):
            s = int(rng.integers(0, max(1, n - int(1.5 * SR))))
            f0 = rng.uniform(480.0, 700.0)
            for k, d in enumerate((0.0, 0.45)):
                m = int(0.35 * SR)
                t = np.arange(m) / SR
                f = f0 if k == 0 else f0 * 0.9
                env = (1.0 - np.exp(-t / 0.04)) * np.exp(-t / 0.14)
                add_at(out, s + int(d * SR), np.sin(2.0 * np.pi * f * t) * env * 0.045)
    else:
        hush = shaped_noise(rng, n, mix_gain((lp(190, 2), 1.0), (lp(90, 1), 0.5)))
        hush = hush * slow_lfo(rng, n, 0.045, 0.35, 1.0)
        out = hush * 0.75
        for _ in range(4):
            s = int(rng.integers(0, max(1, n - int(2.5 * SR))))
            add_at(out, s, make_creak(rng, int(rng.uniform(1.4, 2.4) * SR)) * rng.uniform(0.05, 0.12))
        s = int(rng.integers(0, max(1, n - int(2.0 * SR))))
        for k in range(2):
            m = int(0.55 * SR)
            t = np.arange(m) / SR
            f = 380.0 if k == 0 else 350.0
            env = (1.0 - np.exp(-t / 0.06)) * np.exp(-t * 3.2)
            sig = np.sin(2.0 * np.pi * f * t + 0.8 * np.sin(2.0 * np.pi * 5.0 * t)) * env * 0.05
            add_at(out, s + int((0.15 + 0.75 * k) * SR), sig)
        t = np.arange(n) / SR
        phase = np.mod(t * 11.0, 1.0)
        pulse = np.where(phase < 0.06, np.sin(np.pi * phase / 0.06) ** 2, 0.0)
        out = out + np.sin(2.0 * np.pi * 5200.0 * t) * pulse * 0.008
    return out


def gen_swing(rng, dur: float, style: str, weight: float) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    u = t / dur
    f_peak = (3400.0 - 1900.0 * weight) if style == "A" else (2700.0 - 1400.0 * weight)
    bw = (0.75 + 0.15 * weight) if style == "A" else (1.05 + 0.2 * weight)

    def center(tt):
        return f_peak * (0.42 + 0.58 * np.sin(np.pi * min(max(tt / dur, 0.0), 1.0)))

    whoosh = stft_sweep_band(rng.standard_normal(n), center, bw_oct=bw)
    env = np.sin(np.pi * u) ** (1.15 + 0.15 * weight)
    out = whoosh * env
    if style == "A":
        m = int(0.05 * SR)
        tt = np.arange(m) / SR
        crack = shaped_noise(rng, m, hp(2600)) * np.exp(-tt / 0.012) * (1.0 - np.exp(-tt / 0.001))
        add_at(out, int(0.42 * dur * SR), crack * 0.3 * (0.5 + 0.5 * weight))
    else:
        m = int(0.22 * SR)
        tt = np.arange(m) / SR
        flap = shaped_noise(rng, m, band(1000, 1.0))
        flap = flap * (0.55 + 0.45 * np.sin(2.0 * np.pi * 30.0 * tt))
        flap = flap * (1.0 - np.exp(-tt / 0.01)) * np.exp(-tt / 0.09)
        add_at(out, int(0.3 * dur * SR), flap * 0.5)
        push = shaped_noise(rng, n, lp(130, 2)) * np.sin(np.pi * u) ** 1.2
        out = out + push * 0.45
    return out


def gen_impact(rng, kind: str, surface: str, style_b: bool = False) -> np.ndarray:
    heavy = style_b
    if kind == "blunt":
        dur = 0.9 if heavy else (0.62 if surface == "plate" else (0.46 if surface == "hide" else 0.55))
    elif kind == "slash":
        dur = 0.95 if heavy else (0.58 if surface == "plate" else (0.44 if surface == "hide" else 0.62))
    else:
        dur = 0.9 if heavy else (0.58 if surface == "plate" else (0.48 if surface == "hide" else 0.66))
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    if kind == "blunt":
        out = out + thump(rng, dur, 110.0, 40.0, 0.35 if heavy else 0.2, noise_fc=300, noise_amt=0.6)
        if surface == "hide":
            out = fft_shape(out, lp(800, 2)) * 0.9
        elif surface == "plate":
            out = blend(out, knock(rng, 0.55, [420.0, 760.0, 1180.0], [16.0, 22.0, 30.0], [0.42, 0.28, 0.18]))
            add_at(out, 0, tiny_click(rng, 0.03, 0.006, 0.25, 2200.0))
        if heavy:
            out = room(out, 0.8)
    elif kind == "slash":
        tear = shaped_noise(rng, n, mix_gain((band(2600, 0.9), 1.0), (hp(900), 0.6)))
        tear = tear * (1.0 - np.exp(-t / 0.003)) * np.exp(-t / (0.13 if heavy else 0.07))
        out = out + tear * 0.9
        if surface == "flesh" or heavy:
            wet = shaped_noise(rng, n, mix_gain((band(850, 0.8), 1.0), (lp(1600), 0.4)))
            wet = wet * np.exp(-t / (0.22 if heavy else 0.12))
            wet = wet * (0.55 + 0.45 * np.sin(2.0 * np.pi * (38.0 if heavy else 60.0) * t))
            out = out + wet * 0.5
            out = out + knock(rng, dur, [650.0, 920.0], [18.0, 26.0], [0.12, 0.08])
        if surface == "hide":
            out = fft_shape(out, lp(1400, 2))
        elif surface == "plate":
            out = blend(out, knock(rng, 0.55, [440.0, 820.0, 1350.0], [14.0, 20.0, 28.0], [0.3, 0.22, 0.15]))
            add_at(out, 0, tiny_click(rng, 0.02, 0.004, 0.2, 2500.0))
        if heavy:
            out = room(out, 0.9)
    else:
        out = blend(out, tiny_click(rng, 0.035, 0.01, 0.6, 2600.0))
        out = blend(out, knock(rng, 0.12, [1500.0, 2300.0], [60.0, 80.0], [0.3, 0.2]))
        if surface == "flesh" or heavy:
            sq = shaped_noise(rng, n, mix_gain((band(800, 0.7), 1.0), (lp(2200), 0.3)))
            sq = sq * np.exp(-t / (0.18 if heavy else 0.09))
            sq = sq * (0.5 + 0.5 * np.sin(2.0 * np.pi * (34.0 if heavy else 55.0) * t))
            out = out + sq * (0.4 if (surface == "flesh" or heavy) else 0.15)
        elif surface == "plate":
            out = blend(out, knock(rng, 0.35, [500.0, 900.0, 1400.0], [20.0, 26.0, 34.0], [0.3, 0.2, 0.12]))
            add_at(out, 0, tiny_click(rng, 0.015, 0.003, 0.25, 3000.0))
        if surface == "hide":
            out = fft_shape(out, lp(1200, 2))
        if heavy:
            out = room(out, 0.9)
    return out


def gen_guard(rng, style: str) -> np.ndarray:
    if style == "A":
        dur = 0.55
        n = int(dur * SR)
        out = thump(rng, dur, 120.0, 55.0, 0.13, noise_fc=450.0, noise_amt=0.5)
        out = fft_shape(out, lp(950, 2))
        return out * np.exp(-np.arange(n) / SR * 2.0)
    dur = 0.7
    out = thump(rng, dur, 130.0, 60.0, 0.16, noise_fc=600.0, noise_amt=0.45)
    out = blend(out, knock(rng, 0.6, [320.0, 520.0, 780.0], [13.0, 17.0, 23.0], [0.35, 0.25, 0.16]))
    return room(out, 0.7)


def gen_parry(rng, style: str) -> np.ndarray:
    if style == "A":
        dur = 0.85
        n = int(dur * SR)
        out = np.zeros(n)
        add_at(out, 0, tiny_click(rng, 0.05, 0.012, 0.6, 3000.0))
        out = blend(out, knock(rng, 0.6, [1650.0, 2150.0, 2800.0], [22.0, 28.0, 34.0], [0.45, 0.32, 0.22]))
        out = blend(out, thump(rng, 0.4, 180.0, 90.0, 0.08, noise_fc=800.0, noise_amt=0.3), 0.5)
        m = int(0.4 * SR)
        tt = np.arange(m) / SR
        whoosh = shaped_noise(rng, m, band(1400, 1.0))
        whoosh = whoosh * (1.0 - np.exp(-tt / 0.02)) * np.exp(-tt / 0.12)
        add_at(out, int(0.12 * SR), whoosh * 0.35)
        return out
    dur = 0.95
    n = int(dur * SR)
    t = np.arange(n) / SR
    out = shaped_noise(rng, n, band(900, 1.1))
    out = out * (1.0 - np.exp(-t / 0.002)) * np.exp(-t / 0.05) * 0.5
    out = blend(out, knock(rng, 0.8, [190.0, 340.0, 560.0], [10.0, 14.0, 18.0], [0.4, 0.3, 0.2]))
    out = blend(out, thump(rng, 0.6, 95.0, 45.0, 0.22, noise_fc=250.0, noise_amt=0.4))
    add_at(out, int(0.08 * SR), thump(rng, 0.5, 85.0, 42.0, 0.2, noise_fc=200.0, noise_amt=0.3) * 0.6)
    return room(out, 0.9)


def gen_breath(rng, n: int, dark: bool = False) -> np.ndarray:
    out = np.zeros(n)
    bps = 1.7 if dark else 2.2
    pos = int(rng.uniform(0.0, 0.08) * SR)
    idx = 0
    while pos < n:
        cycle = (1.0 / bps) * rng.uniform(0.9, 1.1)
        inhale = (idx % 2 == 0)
        dur = cycle * 0.85
        m = min(int(dur * SR), n - pos)
        if m <= 8:
            break
        tt = np.arange(m) / SR
        u = tt / dur
        if dark:
            f1, f2 = (320.0, 880.0) if inhale else (300.0, 780.0)
        else:
            f1, f2 = (520.0, 1550.0) if inhale else (460.0, 1350.0)
        nz = shaped_noise(rng, m, mix_gain((band(f1, 0.45), 1.0), (band(f2, 0.55), 0.75), (hp(120), 0.2)))
        env = np.sin(np.pi * np.clip(u, 0.0, 1.0)) ** 1.2
        sig = nz * env
        if dark and not inhale and rng.random() < 0.55:
            f0 = 110.0 * rng.uniform(0.9, 1.1)
            grunt = np.sin(2.0 * np.pi * (f0 * tt + 0.4 * np.sin(2.0 * np.pi * 6.0 * tt)))
            sig = sig + grunt * env * 0.12
        add_at(out, pos, sig * rng.uniform(0.5, 0.9))
        idx += 1
        pos = pos + int(cycle * SR)
    return out


def gen_stinger_bone_a(rng) -> np.ndarray:
    dur = 4.0
    n = int(dur * SR)
    out = np.zeros(n)
    tpos = 0.0
    rate = 9.0
    amp = 0.12
    while tpos < 2.3:
        idx = int(tpos * SR)
        if idx >= n:
            break
        add_at(out, idx, tiny_click(rng, rng.uniform(0.012, 0.03), rng.uniform(0.004, 0.012),
                                    amp, rng.uniform(1400.0, 3600.0)))
        tpos += (1.0 / rate) * rng.uniform(0.75, 1.25)
        rate = 9.0 + (42.0 - 9.0) * min(tpos / 2.3, 1.0)
        amp = 0.12 + 0.5 * min(tpos / 2.3, 1.0)
    t = np.arange(n) / SR
    drone_env = np.clip((t - 1.2) / 2.6, 0.0, 1.0) ** 2
    drone = (np.sin(2.0 * np.pi * 57.0 * t) + 0.6 * np.sin(2.0 * np.pi * 114.0 * t + 0.4)
             + 0.3 * np.sin(2.0 * np.pi * 86.0 * t))
    fade = np.clip((dur - t) / 0.3, 0.0, 1.0)
    out = out + drone * drone_env * fade * 0.28
    return out


def gen_stinger_bone_b(rng) -> np.ndarray:
    dur = 4.0
    n = int(dur * SR)
    out = thump(rng, 0.9, 150.0, 50.0, 0.4, noise_fc=300.0, noise_amt=0.5) * 0.9
    out = np.pad(out, (0, max(0, n - len(out))))
    for f, start, note_dur in ((587.0, 0.18, 1.2), (440.0, 1.5, 1.6)):
        m = int(note_dur * SR)

        def center(tt, f=f):
            return f * (1.0 + 0.008 * np.sin(2.0 * np.pi * 5.2 * tt))

        tone = stft_sweep_band(rng.standard_normal(m), center, bw_oct=0.12)
        tt = np.arange(m) / SR
        env = (1.0 - np.exp(-tt / 0.09)) * np.exp(-tt / (note_dur * 0.55))
        breath = shaped_noise(rng, m, mix_gain((band(2400, 1.0), 1.0), (hp(1200), 0.5))) * env * 0.15
        add_at(out, int(start * SR), (tone * env + breath) * 0.5)
    return out


def gen_stinger_ritual_a(rng) -> np.ndarray:
    dur = 5.0
    n = int(dur * SR)
    out = np.zeros(n)
    for start in (0.05, 0.6, 1.0):
        add_at(out, int(start * SR), thump(rng, 0.7, 170.0, 58.0, 0.3, noise_fc=500.0, noise_amt=0.4) * 0.8)
    t = np.arange(n) / SR
    drone_t = np.clip((t - 1.7) / 0.5, 0.0, 1.0)
    saw = np.zeros(n)
    for k in range(1, 13):
        saw = saw + np.sin(2.0 * np.pi * 68.0 * k * t + 0.2 * k * k) / k
    saw = fft_shape(saw, lp(600, 2))

    def center(tt):
        return 380.0 + 140.0 * np.sin(np.pi * np.clip((tt - 1.7) / 3.3, 0.0, 1.0))

    form = stft_sweep_band(saw, center, bw_oct=0.7)
    env = drone_t * (0.85 + 0.15 * np.sin(2.0 * np.pi * 5.1 * t))
    fade = np.clip((dur - t) / 0.35, 0.0, 1.0)
    out = out + form * env * fade * 0.8
    return out


def gen_stinger_ritual_b(rng) -> np.ndarray:
    dur = 4.5
    n = int(dur * SR)
    out = np.zeros(n)
    out = blend(out, thump(rng, 1.4, 160.0, 42.0, 0.55, noise_fc=350.0, noise_amt=0.6))
    tpos = 0.08
    rate = 90.0
    while tpos < 1.8:
        add_at(out, int(tpos * SR), tiny_click(rng, rng.uniform(0.008, 0.02), rng.uniform(0.003, 0.008),
                                               0.15 * rng.uniform(0.3, 1.0), rng.uniform(2500.0, 5000.0)))
        tpos += (1.0 / rate) * rng.uniform(0.5, 1.5)
        rate = 90.0 - 80.0 * min(tpos / 1.8, 1.0)
    t = np.arange(n) / SR
    saw = np.zeros(n)
    for k in range(1, 16):
        saw = saw + np.sin(2.0 * np.pi * 92.0 * k * t + 0.15 * k) / k
    saw = fft_shape(saw, mix_gain((band(480, 0.6), 1.0), (band(900, 0.8), 0.6), (lp(1500, 1), 0.4)))
    env = np.clip((t - 0.25) / 1.6, 0.0, 1.0) * np.clip((dur - t) / 1.2, 0.0, 1.0)
    out = out + saw * env * (0.6 + 0.08 * np.sin(2.0 * np.pi * 4.2 * t)) * 0.7
    return out


def gen_lava(rng, n: int, dark: bool = False) -> np.ndarray:
    if not dark:
        roar = shaped_noise(rng, n, mix_gain((lp(130, 2), 1.0), (lp(400, 1), 0.3)))
        roar = roar * control_noise(rng, n, 0.35, 0.6, 1.05)
        out = roar * 0.8
        for _ in range(46):
            s = int(rng.integers(0, n))
            dur = rng.uniform(0.08, 0.24)
            m = max(8, int(dur * SR))
            tt = np.arange(m) / SR
            f0 = rng.uniform(160.0, 480.0)
            f1 = f0 * rng.uniform(0.45, 0.7)
            ph = 2.0 * np.pi * np.cumsum(f1 + (f0 - f1) * np.exp(-tt / 0.03)) / SR
            env = (1.0 - np.exp(-tt / 0.003)) * np.exp(-tt / (dur * 0.5))
            add_at(out, s, np.sin(ph) * env * rng.uniform(0.06, 0.22))
    else:
        rumble = shaped_noise(rng, n, lp(75, 2))
        rumble = rumble * slow_lfo(rng, n, 0.08, 0.55, 1.15)
        out = rumble * 0.9
        for _ in range(55):
            s = int(rng.integers(0, n))
            add_at(out, s, tiny_click(rng, rng.uniform(0.004, 0.016), rng.uniform(0.001, 0.004),
                                      rng.uniform(0.05, 0.25), rng.uniform(2500.0, 6000.0)))
    return out


def gen_waterfall(rng, n: int, distant: bool = False) -> np.ndarray:
    if not distant:
        out = shaped_noise(rng, n, mix_gain((band(1100, 1.25), 1.0), (hp(260), 0.8),
                                            (lp(180), 0.35), (lp(5000), 0.6)))
        out = out * control_noise(rng, n, 0.4, 0.8, 1.0)
        out = out + shaped_noise(rng, n, lp(170, 2)) * 0.25
    else:
        out = shaped_noise(rng, n, mix_gain((lp(520, 2), 1.0), (band(350, 1.5), 0.5), (lp(160), 0.4)))
        out = out * control_noise(rng, n, 0.25, 0.8, 1.0)
        for _ in range(9):
            s = int(rng.integers(0, max(1, n - int(0.3 * SR))))
            m = int(rng.uniform(0.08, 0.22) * SR)
            tt = np.arange(m) / SR
            spl = shaped_noise(rng, m, mix_gain((band(900, 1.0), 1.0), (hp(400), 0.5)))
            spl = spl * (1.0 - np.exp(-tt / 0.003)) * np.exp(-tt / 0.05) * rng.uniform(0.1, 0.3)
            add_at(out, s, spl)
    return out


def render_loop(gen, seconds: float, seed: int) -> np.ndarray:
    length = int(seconds * SR)
    extra = int(1.5 * SR)
    rng = np.random.default_rng(seed)
    x = np.asarray(gen(rng, length + extra), dtype=np.float64)
    return seamless(x, length, 1.5)


def render_shot(gen, seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    return np.asarray(gen(rng), dtype=np.float64)


def build_jobs():
    return [
        ("amb_valley_A.wav", "ambience", "A", "Temperate River Valley (Dry)",
         "Filtered river noise drifts slowly with resonant bubbles and sparse 2-4 kHz bird chirps; listen for the close, dry perspective.", True,
         lambda rng, n: gen_valley(rng, n, False)),
        ("amb_valley_B.wav", "ambience", "B", "Temperate River Valley (Warm)",
         "A broader, slower river bed with grass rustle, low distant bird calls and quiet cricket pulse trains for a roomier valley.", True,
         lambda rng, n: gen_valley(rng, n, True)),
        ("amb_forest_A.wav", "ambience", "A", "Dense Forest Canopy (Dry)",
         "Very low-passed canopy swells support tiny resonant leaf drips and the occasional distant two-note animal call.", True,
         lambda rng, n: gen_forest(rng, n, False)),
        ("amb_forest_B.wav", "ambience", "B", "Dense Forest Hollow (Dark)",
         "A deeper hush with slow creaking wood groans, an owl-like hoot pair and sparse quiet insects.", True,
         lambda rng, n: gen_forest(rng, n, True)),
        ("swing_light_A.wav", "swing", "A", "Light Swing (Dry)",
         "A thin band-passed air whoosh sweeps in brightness with a short high-mid crack at the peak.", False,
         lambda rng: gen_swing(rng, 0.62, "A", 0.15)),
        ("swing_medium_A.wav", "swing", "A", "Medium Swing (Dry)",
         "A longer airy whoosh with a lower mid-band peak and a bony high crack for a close dry swing.", False,
         lambda rng: gen_swing(rng, 0.72, "A", 0.5)),
        ("swing_heavy_A.wav", "swing", "A", "Heavy Swing (Dry)",
         "The longest dry whoosh drops lower and pushes its airy crack through the middle.", False,
         lambda rng: gen_swing(rng, 0.88, "A", 0.9)),
        ("swing_light_B.wav", "swing", "B", "Light Swing (Heavy)",
         "A weightier low sweep with a hide flap and a soft low air push behind the whoosh.", False,
         lambda rng: gen_swing(rng, 0.68, "B", 0.15)),
        ("swing_medium_B.wav", "swing", "B", "Medium Swing (Heavy)",
         "A broad cloth-flap whoosh gains low-end push and a longer tail for earthy weight.", False,
         lambda rng: gen_swing(rng, 0.78, "B", 0.5)),
        ("swing_heavy_B.wav", "swing", "B", "Heavy Swing (Heavy)",
         "A deep air push drives the longest whoosh with a strong hide flap at the front third.", False,
         lambda rng: gen_swing(rng, 0.9, "B", 0.9)),
        ("impact_blunt_flesh.wav", "impact", None, "Blunt Impact on Flesh",
         "A pitched-down sine thump and filtered noise body give a soft, short flesh hit.", False,
         lambda rng: gen_impact(rng, "blunt", "flesh", False)),
        ("impact_blunt_hide.wav", "impact", None, "Blunt Impact on Hide",
         "The thud is filtered darker and shorter to read as padded hide armour.", False,
         lambda rng: gen_impact(rng, "blunt", "hide", False)),
        ("impact_blunt_plate.wav", "impact", None, "Blunt Impact on Plate",
         "A low thump plus hollow woody-bony resonances and a short crack suggest a plate strike.", False,
         lambda rng: gen_impact(rng, "blunt", "plate", False)),
        ("impact_slash_flesh.wav", "impact", None, "Slash Impact on Flesh",
         "A fast bright noise tear lands over a wet, modulated low tail and two damped resonances.", False,
         lambda rng: gen_impact(rng, "slash", "flesh", False)),
        ("impact_slash_hide.wav", "impact", None, "Slash Impact on Hide",
         "The tear is low-passed and shortened so the hide armour muffles the cut.", False,
         lambda rng: gen_impact(rng, "slash", "hide", False)),
        ("impact_slash_plate.wav", "impact", None, "Slash Impact on Plate",
         "A bright scrape crosses hollow woody-bony knocks for a glancing plate slash.", False,
         lambda rng: gen_impact(rng, "slash", "plate", False)),
        ("impact_stab_flesh.wav", "impact", None, "Stab Impact on Flesh",
         "A sharp puncture click leads into a short wet squeezing tail with a low body.", False,
         lambda rng: gen_impact(rng, "stab", "flesh", False)),
        ("impact_stab_hide.wav", "impact", None, "Stab Impact on Hide",
         "The puncture click is dulled and the wet tail is removed for a muffled hide stab.", False,
         lambda rng: gen_impact(rng, "stab", "hide", False)),
        ("impact_stab_plate.wav", "impact", None, "Stab Impact on Plate",
         "A crisp puncture click meets bony plate knocks with only a trace of wet tail.", False,
         lambda rng: gen_impact(rng, "stab", "plate", False)),
        ("impact_blunt_flesh_B.wav", "impact", "B", "Blunt Impact on Flesh (Heavy Room)",
         "The flesh thud gains a longer low decay and a simple feedback-style room send.", False,
         lambda rng: gen_impact(rng, "blunt", "flesh", True)),
        ("impact_slash_flesh_B.wav", "impact", "B", "Slash Impact on Flesh (Heavy Room)",
         "A slower, heavier tear and wetter tail are wrapped in a little multi-tap room.", False,
         lambda rng: gen_impact(rng, "slash", "flesh", True)),
        ("impact_stab_flesh_B.wav", "impact", "B", "Stab Impact on Flesh (Heavy Room)",
         "A deeper puncture squelch with a longer body and roomy tail for heavier flesh impacts.", False,
         lambda rng: gen_impact(rng, "stab", "flesh", True)),
        ("guard_A.wav", "guard", "A", "Guard on Hide Shield (Dry)",
         "A dull padded thud with a quick low-passed decay reads as a weapon caught on hide.", False,
         lambda rng: gen_guard(rng, "A")),
        ("guard_B.wav", "guard", "B", "Guard on Wooden Haft (Room)",
         "A woody three-resonator knock over a soft thud with a short simple room tail.", False,
         lambda rng: gen_guard(rng, "B")),
        ("parry_A.wav", "parry", "A", "Bone-on-Flint Parry (Dry)",
         "A crisp bone-on-flint click and a fast 1.5-3 kHz ring end with a short knocked-aside whoosh.", False,
         lambda rng: gen_parry(rng, "A")),
        ("parry_B.wav", "parry", "B", "Heavy Wood Parry (Room)",
         "A deep wood crack and low stagger thump are placed in a short roomy tail.", False,
         lambda rng: gen_parry(rng, "B")),
        ("breath_exhausted_A.wav", "breath", "A", "Exhausted Breathing (Fast)",
         "Alternating inhale and exhale noise bursts are shaped by 500 Hz and 1500 Hz formants at about 2.2 breaths per second.", True,
         lambda rng, n: gen_breath(rng, n, False)),
        ("breath_exhausted_B.wav", "breath", "B", "Exhausted Breathing (Heavy)",
         "Slower, deeper breaths use lower formants with a very quiet jittered low grunt on some exhales.", True,
         lambda rng, n: gen_breath(rng, n, True)),
        ("stinger_bone_shrine_A.wav", "stinger", "A", "Bone Shrine Rattle Rise (Dry)",
         "Accelerating bone clicks climb into a swelling low drone with a short fade at the end.", False,
         lambda rng: gen_stinger_bone_a(rng)),
        ("stinger_bone_shrine_B.wav", "stinger", "B", "Bone Shrine Flute (Hollow)",
         "A noise-excited hollow tube plays two falling notes over a deep opening thump.", False,
         lambda rng: gen_stinger_bone_b(rng)),
        ("stinger_ritual_site_A.wav", "stinger", "A", "Ritual Site Drums and Throat Drone",
         "Three accelerating hide-drum hits lead into a sustained low throat drone with a moving formant.", False,
         lambda rng: gen_stinger_ritual_a(rng)),
        ("stinger_ritual_site_B.wav", "stinger", "B", "Ritual Site Great Drum and Chant",
         "One huge drum hit and decaying shakers sit under a chant-like formant drone that swells and fades.", False,
         lambda rng: gen_stinger_ritual_b(rng)),
        ("lava_A.wav", "lava", "A", "Lava Bubbles (Thick)",
         "Random low resonant pops with falling pitch break the surface of a slow, thick low roar.", True,
         lambda rng, n: gen_lava(rng, n, False)),
        ("lava_B.wav", "lava", "B", "Lava Crust (Hissing)",
         "Sparse bright crackles snap over a deeper slowly swelling rumble for a cooler crust.", True,
         lambda rng, n: gen_lava(rng, n, True)),
        ("waterfall_A.wav", "water", "A", "Waterfall (Close)",
         "Dense broadband water noise emphasises the mid band with a slight slow level drift.", True,
         lambda rng, n: gen_waterfall(rng, n, False)),
        ("waterfall_B.wav", "water", "B", "Waterfall (Distant)",
         "The same fall is heavily low-passed with occasional small splashes to sit farther away.", True,
         lambda rng, n: gen_waterfall(rng, n, True)),
    ]


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate A7 concept audio style samples.")
    parser.add_argument("--out-dir", default=None, help="output directory for WAV files and manifest.json")
    args = parser.parse_args()
    repo_root = Path(__file__).resolve().parents[3]
    out_dir = Path(args.out_dir).resolve() if args.out_dir else repo_root / "captures" / "galleries" / "a7_audio_concept"
    out_dir.mkdir(parents=True, exist_ok=True)

    entries = []
    for index, job in enumerate(build_jobs()):
        name, family, variant, title, description, loop, gen = job
        seed = 7000 + index * 17
        if loop:
            if name.startswith("amb_"):
                seconds = 20.0
            elif name.startswith("breath_"):
                seconds = 4.0
            else:
                seconds = 10.0
            x = render_loop(gen, seconds, seed)
        else:
            x = render_shot(gen, seed)
        x = finalize(x, loop)
        write_wav(out_dir / name, x)
        peak = float(np.max(np.abs(x)))
        rms = float(np.sqrt(np.mean(x * x)))
        actual = round(len(x) / SR, 3)
        entries.append({
            "file": name,
            "family": family,
            "variant": variant,
            "title": title,
            "description": description,
            "seconds": actual,
            "loop": bool(loop),
        })
        print(f"{name} {actual:.2f}s peak={peak:.3f} rms={rms:.3f}")

    manifest_path = out_dir / "manifest.json"
    manifest_path.write_text(json.dumps(entries, indent=2) + "\n", encoding="utf-8")
    print(f"A7 SAMPLES OK {len(entries)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())



