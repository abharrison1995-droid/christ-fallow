#!/usr/bin/env python3
"""Deterministic Stone Age Caveman Voice Synthesizer & Gallery GA-V Builder.

Generates 13 original mono 16-bit 44,100 Hz WAV voice takes for Phase O13 Step 1:
  - voice_interact: 4 "uga" takes + 4 "booga" takes (minimum 3 + 3 required)
  - voice_hit:      5 pain grunt takes (minimum 4 required)

Registers both cues in assets/audio/sfx/variant_groups.json per O0 contract row 8,
renders a waveform overview sheet, and publishes the interactive listening gallery
at captures/galleries/ga-v/index.html.

Uses only Python standard library, NumPy, and Pillow (no third-party audio clips).
"""

from __future__ import annotations

import argparse
import html
import json
import math
import re
import shutil
import sys
import wave
from dataclasses import dataclass
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True

REPO_ROOT = Path(__file__).resolve().parents[2]
SFX_DIR = REPO_ROOT / "assets" / "audio" / "sfx"
GALLERY_DIR = REPO_ROOT / "captures" / "galleries" / "ga-v"

sys.path.insert(0, str(REPO_ROOT / "tools" / "assets" / "overhaul"))
import psx_art_utils as pau  # noqa: E402

SAMPLE_RATE = 44100
PEAK_CEILING_LINEAR = 0.891  # -1.0 dBFS ceiling
PEAK_CEILING_DB = -1.0
TARGET_RMS_DB = -16.0
MAX_SFX_BYTES = 1_572_864  # 1.5 MiB target (strictly under 2 MB O0 step 6 ceiling)


# ---------------------------------------------------------------------------
# DSP Primitives
# ---------------------------------------------------------------------------


def _dbfs(val: float) -> float:
    return 20.0 * math.log10(max(float(val), 1e-12))


def _one_pole_lowpass(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    rc = 1.0 / (2.0 * math.pi * max(10.0, cutoff_hz))
    dt = 1.0 / SAMPLE_RATE
    alpha = dt / (rc + dt)
    out = np.empty_like(x, dtype=np.float64)
    y = 0.0
    for i, s in enumerate(x):
        y += alpha * (float(s) - y)
        out[i] = y
    return out


def _one_pole_highpass(x: np.ndarray, cutoff_hz: float) -> np.ndarray:
    rc = 1.0 / (2.0 * math.pi * max(10.0, cutoff_hz))
    dt = 1.0 / SAMPLE_RATE
    alpha = rc / (rc + dt)
    out = np.empty_like(x, dtype=np.float64)
    y = 0.0
    prev_x = 0.0
    for i, s in enumerate(x):
        fx = float(s)
        y = alpha * (y + fx - prev_x)
        prev_x = fx
        out[i] = y
    return out


def _bandpass(x: np.ndarray, lo_hz: float, hi_hz: float) -> np.ndarray:
    return _one_pole_lowpass(_one_pole_highpass(x, lo_hz), hi_hz)


def _interp_curve(t: np.ndarray, keyframes: list[tuple[float, float]]) -> np.ndarray:
    """Piecewise-linear interpolation over normalized time u in [0, 1]."""
    u = t / max(t[-1], 1e-9)
    ks = sorted(keyframes, key=lambda kv: kv[0])
    ku = np.array([k[0] for k in ks], dtype=np.float64)
    kv = np.array([k[1] for k in ks], dtype=np.float64)
    return np.interp(u, ku, kv)


def _smoothstep_curve(t: np.ndarray, keyframes: list[tuple[float, float]]) -> np.ndarray:
    """Smooth cosine-eased interpolation over normalized time u in [0, 1]."""
    u = t / max(t[-1], 1e-9)
    ks = sorted(keyframes, key=lambda kv: kv[0])
    out = np.empty_like(u, dtype=np.float64)
    for idx in range(len(ks) - 1):
        u0, v0 = ks[idx]
        u1, v1 = ks[idx + 1]
        if idx == len(ks) - 2:
            mask = (u >= u0) & (u <= u1 + 1e-12)
        else:
            mask = (u >= u0) & (u < u1)
        if np.any(mask):
            span = max(u1 - u0, 1e-9)
            frac = np.clip((u[mask] - u0) / span, 0.0, 1.0)
            eased = 0.5 - 0.5 * np.cos(math.pi * frac)
            out[mask] = v0 + (v1 - v0) * eased
    return out


def _cascade_4formants(
    source: np.ndarray,
    f1: np.ndarray,
    b1: np.ndarray,
    f2: np.ndarray,
    b2: np.ndarray,
    f3: np.ndarray,
    b3: np.ndarray,
    f4: np.ndarray,
    b4: np.ndarray,
) -> np.ndarray:
    """Run an unconditionally stable time-varying 4-pole-pair Klatt cascade."""
    n = len(source)
    two_pi_sr = 2.0 * math.pi / SAMPLE_RATE
    pi_sr = math.pi / SAMPLE_RATE

    def _run_resonator(sig: np.ndarray, freqs: np.ndarray, bws: np.ndarray) -> list[float]:
        fs = np.clip(freqs, 120.0, 4200.0)
        bs = np.maximum(bws, 55.0)
        r = np.exp(-pi_sr * bs)
        c = -(r * r)
        b = 2.0 * r * np.cos(two_pi_sr * fs)
        a = 1.0 - b - c

        sig_l = sig.tolist()
        a_l = a.tolist()
        b_l = b.tolist()
        c_l = c.tolist()

        out = [0.0] * n
        y1 = 0.0
        y2 = 0.0
        for i in range(n):
            y = a_l[i] * sig_l[i] + b_l[i] * y1 + c_l[i] * y2
            y2 = y1
            y1 = y
            out[i] = y
        return out

    s1 = _run_resonator(source, f1, b1)
    s2 = _run_resonator(np.asarray(s1, dtype=np.float64), f2, b2)
    s3 = _run_resonator(np.asarray(s2, dtype=np.float64), f3, b3)
    s4 = _run_resonator(np.asarray(s3, dtype=np.float64), f4, b4)
    return np.asarray(s4, dtype=np.float64)


def _glottal_source(
    rng: np.random.Generator,
    dur_s: float,
    f0_curve: np.ndarray,
    voicing_amp: np.ndarray,
    aspiration_amp: np.ndarray,
    tilt: float = 1.15,
    sub_mix: float = 0.14,
    jitter_depth: float = 0.015,
    shimmer_depth: float = 0.05,
    max_harmonics: int = 28,
) -> np.ndarray:
    """Build a band-limited glottal harmonic pulse train + breath aspiration."""
    n = len(f0_curve)
    # Slow-varying random pitch jitter and amplitude shimmer
    jitter_noise = _one_pole_lowpass(rng.standard_normal(n), 42.0)
    jitter_noise /= max(np.max(np.abs(jitter_noise)), 1e-6)
    shimmer_noise = _one_pole_lowpass(rng.standard_normal(n), 55.0)
    shimmer_noise /= max(np.max(np.abs(shimmer_noise)), 1e-6)

    f0_inst = np.clip(f0_curve * (1.0 + jitter_depth * jitter_noise), 55.0, 380.0)
    phase = np.cumsum((2.0 * math.pi / SAMPLE_RATE) * f0_inst)

    voiced = np.zeros(n, dtype=np.float64)
    nyq_guard = 4300.0
    for k in range(1, max_harmonics + 1):
        # Smooth spectral roll-off before Nyquist / F4 ceiling to eliminate aliasing
        roll = 1.0 / (1.0 + ((k * f0_inst) / nyq_guard) ** 4)
        amp_k = (1.0 / (k ** tilt)) * roll
        # Slight phase skew creates realistic glottal closure asymmetry
        voiced += amp_k * np.sin(k * phase + 0.14 * k)

    if sub_mix > 0.0:
        # Subharmonic vocal fry (period-doubling roughness)
        voiced += sub_mix * np.sin(0.5 * phase + 0.25)

    voiced *= 1.0 + shimmer_depth * shimmer_noise
    voiced *= voicing_amp

    # Lip radiation pre-emphasis on glottal flow: y[n] = x[n] - 0.94 * x[n-1]
    rad = np.empty_like(voiced)
    rad[0] = voiced[0]
    rad[1:] = voiced[1:] - 0.94 * voiced[:-1]

    # Glottal aspiration breath noise
    breath = _bandpass(rng.standard_normal(n), 320.0, 3600.0)
    breath /= max(float(np.std(breath)), 1e-6)
    rad += breath * aspiration_amp * 0.28
    return rad


def _add_plosive_burst(
    rng: np.random.Generator,
    n: int,
    center_u: float,
    width_s: float,
    lo_hz: float,
    hi_hz: float,
    amp: float,
) -> np.ndarray:
    """Create a localized consonant release burst (for /b/ or /g/)."""
    burst = np.zeros(n, dtype=np.float64)
    c_idx = int(round(center_u * (n - 1)))
    w_samples = max(8, int(round(width_s * SAMPLE_RATE)))
    start = max(0, c_idx - w_samples // 3)
    end = min(n, start + w_samples)
    seg_len = end - start
    if seg_len <= 4:
        return burst
    raw = _bandpass(rng.standard_normal(seg_len + 128), lo_hz, hi_hz)[64 : 64 + seg_len]
    raw /= max(float(np.max(np.abs(raw))), 1e-6)
    u = np.linspace(0.0, 1.0, seg_len)
    env = (u ** 0.35) * np.exp(-u * 4.2)
    env /= max(float(np.max(env)), 1e-6)
    burst[start:end] = raw * env * amp
    return burst


def _master_voice(
    raw: np.ndarray,
    target_rms_db: float = TARGET_RMS_DB,
    fade_in_s: float = 0.003,
    fade_out_s: float = 0.015,
) -> tuple[np.ndarray, float, float]:
    """Apply DC high-pass, dry early reflection, fades, saturation, and peak-safe gain."""
    y = _one_pole_highpass(raw, 65.0)

    # Subtle dry chest/cave early reflection (-18 dB at 12 ms, -22 dB at 23 ms)
    n = len(y)
    ref = y.copy()
    d1 = int(0.012 * SAMPLE_RATE)
    d2 = int(0.023 * SAMPLE_RATE)
    if d1 < n:
        ref[d1:] += y[:-d1] * 0.125
    if d2 < n:
        ref[d2:] += y[:-d2] * 0.079
    y = ref

    # Edge fades
    fi = min(int(fade_in_s * SAMPLE_RATE), n // 4)
    fo = min(int(fade_out_s * SAMPLE_RATE), n // 4)
    if fi > 1:
        y[:fi] *= np.linspace(0.0, 1.0, fi)
    if fo > 1:
        y[-fo:] *= np.linspace(1.0, 0.0, fo)

    # Gentle warm tanh saturation before loudness scaling
    y = np.tanh(y * 1.12) / math.tanh(1.12)

    # Scale toward target RMS while strictly enforcing the -1.0 dBFS peak ceiling
    rms = float(np.sqrt(np.mean(y * y))) if n else 0.0
    target_lin = 10.0 ** (target_rms_db / 20.0)
    if rms > 1e-12:
        y = y * (target_lin / rms)
    peak = float(np.max(np.abs(y))) if n else 0.0
    if peak > PEAK_CEILING_LINEAR and peak > 1e-12:
        y = y * (PEAK_CEILING_LINEAR / peak)

    # Re-apply short boundary fades so endpoints are exact 0
    if fi > 1:
        y[:fi] *= np.linspace(0.0, 1.0, fi)
    if fo > 1:
        y[-fo:] *= np.linspace(1.0, 0.0, fo)

    rms_db = _dbfs(float(np.sqrt(np.mean(y * y))))
    peak_db = _dbfs(float(np.max(np.abs(y))))
    return y, rms_db, peak_db


def _write_wav_mono(path: Path, samples: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(np.round(samples * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SAMPLE_RATE)
        wf.writeframes(pcm.tobytes())


# ---------------------------------------------------------------------------
# Phonetic Voice Generators ("uga", "booga", pain grunts)
# ---------------------------------------------------------------------------


@dataclass(frozen=True)
class VoiceSpec:
    filename: str
    cue: str
    category: str
    title: str
    description: str
    dur_s: float
    seed: int
    kind: str  # "uga" | "booga" | "grunt"
    params: dict


def _synth_uga(spec: VoiceSpec) -> np.ndarray:
    """Synthesize /u/ -> /g/ closure+burst -> /ɑ/ ('uga')."""
    rng = np.random.default_rng(spec.seed)
    p = spec.params
    n = int(round(spec.dur_s * SAMPLE_RATE))
    t = np.linspace(0.0, spec.dur_s, n, endpoint=False)

    f0_start, f0_mid, f0_end = p["f0"]
    g_u = p.get("g_u", 0.36)  # position of /g/ closure center
    g_half = p.get("g_half", 0.068)

    f0_curve = _smoothstep_curve(t, [
        (0.0, f0_start),
        (0.24, f0_start * p.get("u_lift", 1.04)),
        (g_u, f0_mid),
        (g_u + 0.14, f0_mid * p.get("ga_peak", 1.08)),
        (0.84, f0_end * 1.02),
        (1.0, f0_end),
    ])

    # Amplitude contour: /u/ vowel -> velar closure dip -> open /ɑ/ vowel
    voicing_amp = _smoothstep_curve(t, [
        (0.0, 0.05),
        (0.06, 0.78),
        (g_u - g_half, 0.74),
        (g_u - 0.015, 0.15),
        (g_u + 0.020, 0.17),
        (g_u + g_half + 0.03, 0.96),
        (0.82, 0.76),
        (1.0, 0.0),
    ])

    asp_amp = _smoothstep_curve(t, [
        (0.0, 0.35),
        (0.08, 0.10),
        (g_u, 0.05),
        (g_u + 0.045, 0.42),
        (g_u + 0.14, 0.14),
        (1.0, 0.08),
    ])

    # Formants: /u/ (F1~330, F2~800) -> velar pinch (F2~1500, F3~1950) -> /ɑ/ (F1~750, F2~1180)
    u_f1, u_f2 = p.get("u_form", (330.0, 800.0))
    a_f1, a_f2 = p.get("a_form", (750.0, 1180.0))

    f1 = _smoothstep_curve(t, [
        (0.0, u_f1 * 0.95),
        (0.20, u_f1),
        (g_u - 0.02, 220.0),
        (g_u + 0.02, 230.0),
        (g_u + 0.13, a_f1),
        (0.86, a_f1 * 0.96),
        (1.0, a_f1 * 0.90),
    ])
    f2 = _smoothstep_curve(t, [
        (0.0, u_f2),
        (0.20, u_f2 * 1.03),
        (g_u - 0.01, 1520.0),
        (g_u + 0.025, 1480.0),
        (g_u + 0.14, a_f2),
        (1.0, a_f2 * 0.97),
    ])
    f3 = _smoothstep_curve(t, [
        (0.0, 2260.0),
        (g_u, 1950.0),
        (g_u + 0.14, 2480.0),
        (1.0, 2440.0),
    ])
    f4 = _smoothstep_curve(t, [(0.0, 3300.0), (g_u, 3150.0), (1.0, 3450.0)])

    b1 = _interp_curve(t, [(0.0, 75.0), (g_u, 115.0), (g_u + 0.10, 85.0), (1.0, 95.0)])
    b2 = _interp_curve(t, [(0.0, 95.0), (g_u, 145.0), (g_u + 0.10, 110.0), (1.0, 120.0)])
    b3 = np.full(n, 175.0)
    b4 = np.full(n, 240.0)

    src = _glottal_source(
        rng,
        spec.dur_s,
        f0_curve,
        voicing_amp,
        asp_amp,
        tilt=p.get("tilt", 1.15),
        sub_mix=p.get("sub_mix", 0.14),
        jitter_depth=p.get("jitter", 0.014),
        shimmer_depth=p.get("shimmer", 0.05),
    )
    vocal = _cascade_4formants(src, f1, b1, f2, b2, f3, b3, f4, b4)

    # Velar /g/ release burst right after closure
    g_burst = _add_plosive_burst(
        rng,
        n,
        center_u=g_u + 0.025,
        width_s=0.022,
        lo_hz=1250.0,
        hi_hz=1950.0,
        amp=p.get("g_burst_amp", 0.42),
    )
    return vocal + g_burst * 0.48


def _synth_booga(spec: VoiceSpec) -> np.ndarray:
    """Synthesize /b/ voice bar+burst -> /u/ -> /g/ -> /ɑ/ ('booga')."""
    rng = np.random.default_rng(spec.seed)
    p = spec.params
    n = int(round(spec.dur_s * SAMPLE_RATE))
    t = np.linspace(0.0, spec.dur_s, n, endpoint=False)

    f0_start, f0_mid, f0_end = p["f0"]
    b_rel = p.get("b_rel", 0.095)  # /b/ release in normalized time
    g_u = p.get("g_u", 0.45)
    g_half = p.get("g_half", 0.062)

    f0_curve = _smoothstep_curve(t, [
        (0.0, f0_start * 0.90),
        (b_rel, f0_start),
        (0.28, f0_start * p.get("u_lift", 1.07)),
        (g_u, f0_mid),
        (g_u + 0.13, f0_mid * p.get("ga_peak", 1.06)),
        (0.85, f0_end * 1.02),
        (1.0, f0_end),
    ])

    # Pre-voiced bilabial /b/ voice bar -> /u/ -> /g/ closure dip -> /ɑ/
    voicing_amp = _smoothstep_curve(t, [
        (0.0, 0.06),
        (0.025, 0.24),
        (b_rel - 0.01, 0.22),
        (b_rel + 0.035, 0.88),
        (g_u - g_half, 0.78),
        (g_u - 0.015, 0.15),
        (g_u + 0.020, 0.16),
        (g_u + g_half + 0.03, 0.96),
        (0.84, 0.74),
        (1.0, 0.0),
    ])

    asp_amp = _smoothstep_curve(t, [
        (0.0, 0.04),
        (b_rel + 0.01, 0.36),
        (b_rel + 0.08, 0.10),
        (g_u, 0.05),
        (g_u + 0.04, 0.40),
        (g_u + 0.13, 0.12),
        (1.0, 0.06),
    ])

    u_f1, u_f2 = p.get("u_form", (335.0, 820.0))
    a_f1, a_f2 = p.get("a_form", (750.0, 1185.0))

    # /b/ labial locus: low F1 (~180->335) and low F2 (~560->820)
    f1 = _smoothstep_curve(t, [
        (0.0, 180.0),
        (b_rel, 200.0),
        (b_rel + 0.065, u_f1),
        (0.32, u_f1),
        (g_u - 0.015, 220.0),
        (g_u + 0.020, 230.0),
        (g_u + 0.12, a_f1),
        (1.0, a_f1 * 0.92),
    ])
    f2 = _smoothstep_curve(t, [
        (0.0, 560.0),
        (b_rel, 580.0),
        (b_rel + 0.07, u_f2),
        (0.32, u_f2 * 1.03),
        (g_u - 0.01, 1510.0),
        (g_u + 0.025, 1480.0),
        (g_u + 0.13, a_f2),
        (1.0, a_f2 * 0.97),
    ])
    f3 = _smoothstep_curve(t, [
        (0.0, 2050.0),
        (b_rel + 0.07, 2250.0),
        (g_u, 1950.0),
        (g_u + 0.13, 2480.0),
        (1.0, 2440.0),
    ])
    f4 = _smoothstep_curve(t, [(0.0, 3150.0), (0.30, 3300.0), (g_u, 3150.0), (1.0, 3450.0)])

    b1 = _interp_curve(t, [(0.0, 110.0), (b_rel + 0.06, 75.0), (g_u, 115.0), (g_u + 0.10, 85.0), (1.0, 95.0)])
    b2 = _interp_curve(t, [(0.0, 140.0), (b_rel + 0.06, 95.0), (g_u, 145.0), (g_u + 0.10, 110.0), (1.0, 120.0)])
    b3 = np.full(n, 175.0)
    b4 = np.full(n, 240.0)

    src = _glottal_source(
        rng,
        spec.dur_s,
        f0_curve,
        voicing_amp,
        asp_amp,
        tilt=p.get("tilt", 1.12),
        sub_mix=p.get("sub_mix", 0.15),
        jitter_depth=p.get("jitter", 0.015),
        shimmer_depth=p.get("shimmer", 0.05),
    )
    vocal = _cascade_4formants(src, f1, b1, f2, b2, f3, b3, f4, b4)

    # Bilabial /b/ release puff (low-mid 400-900 Hz) + velar /g/ burst (1300-1900 Hz)
    b_burst = _add_plosive_burst(
        rng,
        n,
        center_u=b_rel,
        width_s=0.018,
        lo_hz=380.0,
        hi_hz=920.0,
        amp=p.get("b_burst_amp", 0.50),
    )
    g_burst = _add_plosive_burst(
        rng,
        n,
        center_u=g_u + 0.022,
        width_s=0.022,
        lo_hz=1280.0,
        hi_hz=1920.0,
        amp=p.get("g_burst_amp", 0.42),
    )
    return vocal + b_burst * 0.55 + g_burst * 0.46


def _synth_grunt(spec: VoiceSpec) -> np.ndarray:
    """Synthesize a strained Stone Age pain grunt."""
    rng = np.random.default_rng(spec.seed)
    p = spec.params
    n = int(round(spec.dur_s * SAMPLE_RATE))
    t = np.linspace(0.0, spec.dur_s, n, endpoint=False)

    f0_hi, f0_lo = p["f0"]
    f0_curve = _smoothstep_curve(t, [
        (0.0, f0_hi),
        (0.16, f0_hi * 1.03),
        (0.58, 0.55 * f0_hi + 0.45 * f0_lo),
        (1.0, f0_lo),
    ])

    sharp_end = p.get("clipped", False)
    voicing_amp = _smoothstep_curve(t, [
        (0.0, 0.10),
        (0.055, 1.00),
        (0.32, 0.84),
        (0.76, 0.38 if not sharp_end else 0.52),
        (0.92, 0.10 if not sharp_end else 0.18),
        (1.0, 0.0),
    ])
    asp_amp = _smoothstep_curve(t, [
        (0.0, 0.85),
        (0.09, 0.58),
        (0.45, 0.32),
        (1.0, 0.14),
    ])

    f1_a, f1_b = p["f1"]
    f2_a, f2_b = p["f2"]
    f3_a = p.get("f3", 2380.0)
    f1 = _smoothstep_curve(t, [(0.0, f1_a), (0.28, f1_b), (1.0, f1_b * 0.90)])
    f2 = _smoothstep_curve(t, [(0.0, f2_a), (0.28, f2_b), (1.0, f2_b * 0.94)])
    f3 = _smoothstep_curve(t, [(0.0, f3_a * 0.92), (0.28, f3_a), (1.0, f3_a * 0.96)])
    f4 = np.full(n, 3350.0)

    b1 = np.full(n, 105.0)
    b2 = np.full(n, 130.0)
    b3 = np.full(n, 190.0)
    b4 = np.full(n, 260.0)

    src = _glottal_source(
        rng,
        spec.dur_s,
        f0_curve,
        voicing_amp,
        asp_amp,
        tilt=p.get("tilt", 1.05),
        sub_mix=p.get("sub_mix", 0.28),
        jitter_depth=p.get("jitter", 0.025),
        shimmer_depth=p.get("shimmer", 0.08),
    )
    vocal = _cascade_4formants(src, f1, b1, f2, b2, f3, b3, f4, b4)

    # Hard glottal/velar impact onset burst
    onset_burst = _add_plosive_burst(
        rng,
        n,
        center_u=0.05,
        width_s=0.026,
        lo_hz=p.get("burst_lo", 750.0),
        hi_hz=p.get("burst_hi", 2100.0),
        amp=p.get("burst_amp", 0.55),
    )
    return vocal + onset_burst * 0.50


# ---------------------------------------------------------------------------
# Voice Take Catalog (13 Original Takes)
# ---------------------------------------------------------------------------

VOICE_SPECS: list[VoiceSpec] = [
    # --- voice_interact: 4 "uga" takes ---
    VoiceSpec(
        filename="voice_uga_a.wav",
        cue="voice_interact",
        category="uga",
        title='Uga A — Hearty Greeting ("U-GA!")',
        description="Warm baritone chest voice; steady /u/ opening, crisp /g/ snap, falling hearty /a/.",
        dur_s=0.52,
        seed=1301,
        kind="uga",
        params={
            "f0": (132.0, 146.0, 114.0),
            "u_lift": 1.05,
            "ga_peak": 1.08,
            "g_u": 0.37,
            "u_form": (330.0, 790.0),
            "a_form": (740.0, 1170.0),
            "tilt": 1.15,
            "sub_mix": 0.14,
        },
    ),
    VoiceSpec(
        filename="voice_uga_b.wav",
        cue="voice_interact",
        category="uga",
        title='Uga B — Curious Rising ("u-ga?")',
        description="Slightly lighter questioning inflection rising upward on the second syllable.",
        dur_s=0.46,
        seed=1302,
        kind="uga",
        params={
            "f0": (138.0, 142.0, 172.0),
            "u_lift": 1.02,
            "ga_peak": 1.14,
            "g_u": 0.35,
            "u_form": (345.0, 845.0),
            "a_form": (720.0, 1210.0),
            "tilt": 1.10,
            "sub_mix": 0.10,
        },
    ),
    VoiceSpec(
        filename="voice_uga_c.wav",
        cue="voice_interact",
        category="uga",
        title='Uga C — Gruff Deep ("UU-gah")',
        description="Lower, rougher Stone Age rumble with extra vocal fry and sustained /u/.",
        dur_s=0.58,
        seed=1303,
        kind="uga",
        params={
            "f0": (110.0, 116.0, 96.0),
            "u_lift": 1.03,
            "ga_peak": 1.04,
            "g_u": 0.42,
            "u_form": (315.0, 750.0),
            "a_form": (770.0, 1130.0),
            "tilt": 1.24,
            "sub_mix": 0.24,
            "jitter": 0.020,
        },
    ),
    VoiceSpec(
        filename="voice_uga_d.wav",
        cue="voice_interact",
        category="uga",
        title='Uga D — Brisk Alert ("u-GAH!")',
        description="Tight, punchy acknowledgement with a brisk /g/ closure and crisp open vowel.",
        dur_s=0.42,
        seed=1304,
        kind="uga",
        params={
            "f0": (144.0, 160.0, 128.0),
            "u_lift": 1.06,
            "ga_peak": 1.10,
            "g_u": 0.34,
            "g_half": 0.060,
            "u_form": (340.0, 825.0),
            "a_form": (760.0, 1200.0),
            "tilt": 1.08,
            "sub_mix": 0.12,
            "g_burst_amp": 0.48,
        },
    ),
    # --- voice_interact: 4 "booga" takes ---
    VoiceSpec(
        filename="voice_booga_a.wav",
        cue="voice_interact",
        category="booga",
        title='Booga A — Classic Boisterous ("BOO-ga!")',
        description="Punchy bilabial /b/ pre-voicing pop into full /u/, crisp /g/, and hearty drop.",
        dur_s=0.56,
        seed=1311,
        kind="booga",
        params={
            "f0": (134.0, 144.0, 110.0),
            "b_rel": 0.095,
            "g_u": 0.46,
            "u_form": (330.0, 800.0),
            "a_form": (755.0, 1180.0),
            "b_burst_amp": 0.55,
            "tilt": 1.14,
            "sub_mix": 0.16,
        },
    ),
    VoiceSpec(
        filename="voice_booga_b.wav",
        cue="voice_interact",
        category="booga",
        title='Booga B — Upbeat Question ("boo-GA?")',
        description="Lively upward pitch swing from /boo/ into an inquisitive rising /ga?/.",
        dur_s=0.50,
        seed=1312,
        kind="booga",
        params={
            "f0": (136.0, 148.0, 174.0),
            "b_rel": 0.090,
            "g_u": 0.44,
            "ga_peak": 1.12,
            "u_form": (345.0, 850.0),
            "a_form": (730.0, 1215.0),
            "b_burst_amp": 0.50,
            "tilt": 1.09,
            "sub_mix": 0.11,
        },
    ),
    VoiceSpec(
        filename="voice_booga_c.wav",
        cue="voice_interact",
        category="booga",
        title='Booga C — Heavy Elder ("BOOO-gah")',
        description="Slower, gravelly chest delivery suited to elders and larger tribespeople.",
        dur_s=0.64,
        seed=1313,
        kind="booga",
        params={
            "f0": (108.0, 116.0, 94.0),
            "b_rel": 0.090,
            "g_u": 0.50,
            "u_form": (315.0, 760.0),
            "a_form": (775.0, 1140.0),
            "b_burst_amp": 0.58,
            "tilt": 1.25,
            "sub_mix": 0.25,
            "jitter": 0.020,
        },
    ),
    VoiceSpec(
        filename="voice_booga_d.wav",
        cue="voice_interact",
        category="booga",
        title='Booga D — Snappy Playful ("bu-GA!")',
        description="Shorter rhythmic cadence with a quick /bu/ bounce into an accented /GA!/.",
        dur_s=0.45,
        seed=1314,
        kind="booga",
        params={
            "f0": (146.0, 162.0, 130.0),
            "b_rel": 0.105,
            "g_u": 0.42,
            "g_half": 0.056,
            "u_form": (350.0, 835.0),
            "a_form": (750.0, 1200.0),
            "b_burst_amp": 0.56,
            "g_burst_amp": 0.48,
            "tilt": 1.07,
            "sub_mix": 0.12,
        },
    ),
    # --- voice_hit: 5 pain grunts ---
    VoiceSpec(
        filename="voice_grunt_a.wav",
        cue="voice_hit",
        category="grunt",
        title='Grunt A — Sharp Gut Thud ("UGH!")',
        description="Sudden glottal impact and breath expulsion on a mid-low /ʌ/ vowel.",
        dur_s=0.30,
        seed=1321,
        kind="grunt",
        params={
            "f0": (148.0, 104.0),
            "f1": (480.0, 620.0),
            "f2": (1100.0, 1240.0),
            "f3": 2360.0,
            "sub_mix": 0.26,
            "burst_lo": 650.0,
            "burst_hi": 1850.0,
            "burst_amp": 0.58,
        },
    ),
    VoiceSpec(
        filename="voice_grunt_b.wav",
        cue="voice_hit",
        category="grunt",
        title='Grunt B — Guttural Pain Bark ("GAH!")',
        description="Hard velar onset snapping open into a strained open /ɑ/ pain bark.",
        dur_s=0.36,
        seed=1322,
        kind="grunt",
        params={
            "f0": (156.0, 112.0),
            "f1": (310.0, 760.0),
            "f2": (1480.0, 1190.0),
            "f3": 2180.0,
            "sub_mix": 0.28,
            "burst_lo": 1150.0,
            "burst_hi": 2250.0,
            "burst_amp": 0.62,
        },
    ),
    VoiceSpec(
        filename="voice_grunt_c.wav",
        cue="voice_hit",
        category="grunt",
        title='Grunt C — Winded Choke ("URK!")',
        description="Abrupt clipped glottal catch from a quick strike knocking wind out.",
        dur_s=0.26,
        seed=1323,
        kind="grunt",
        params={
            "f0": (140.0, 118.0),
            "f1": (460.0, 520.0),
            "f2": (1220.0, 1340.0),
            "f3": 1980.0,
            "clipped": True,
            "sub_mix": 0.22,
            "burst_lo": 820.0,
            "burst_hi": 2100.0,
            "burst_amp": 0.54,
        },
    ),
    VoiceSpec(
        filename="voice_grunt_d.wav",
        cue="voice_hit",
        category="grunt",
        title='Grunt D — Heavy Stagger Groan ("HRGH!")',
        description="Deep gravelly chest groan with strong subharmonic roughness for heavy hits.",
        dur_s=0.42,
        seed=1324,
        kind="grunt",
        params={
            "f0": (118.0, 86.0),
            "f1": (430.0, 590.0),
            "f2": (1020.0, 1140.0),
            "f3": 2240.0,
            "tilt": 1.18,
            "sub_mix": 0.34,
            "jitter": 0.030,
            "shimmer": 0.09,
            "burst_lo": 520.0,
            "burst_hi": 1650.0,
            "burst_amp": 0.52,
        },
    ),
    VoiceSpec(
        filename="voice_grunt_e.wav",
        cue="voice_hit",
        category="grunt",
        title='Grunt E — Stinging Flinch ("AGH!")',
        description="Sharper, slightly brighter strained pain flinch with crisp breath edge.",
        dur_s=0.33,
        seed=1325,
        kind="grunt",
        params={
            "f0": (166.0, 122.0),
            "f1": (660.0, 740.0),
            "f2": (1320.0, 1210.0),
            "f3": 2480.0,
            "tilt": 1.02,
            "sub_mix": 0.20,
            "burst_lo": 950.0,
            "burst_hi": 2650.0,
            "burst_amp": 0.60,
        },
    ),
]


# ---------------------------------------------------------------------------
# Gallery Sheet & HTML Publisher (GA-V)
# ---------------------------------------------------------------------------


def _draw_waveform_sheet(records: list[dict]) -> Path:
    """Render a 1600px dark-stone/ochre waveform overview sheet for GA-V."""
    w = 1600
    h = 1080
    sheet, draw, y0 = pau.make_sheet(
        w,
        h,
        "Gallery GA-V — Phase O13 Step 1",
        "Caveman Voice Takes — Waveform & Syllable Envelopes",
        "13 original 44,100 Hz 16-bit mono WAV takes (4 Uga, 4 Booga, 5 Pain Grunts) registered in variant_groups.json.",
    )
    f_sec = pau.load_font(15, bold=True)
    f_lbl = pau.load_font(13, bold=True)
    f_sm = pau.load_font(11, bold=False)

    groups = [
        ("voice_interact — Uga Takes (4)", [r for r in records if r["category"] == "uga"], (222, 174, 88)),
        ("voice_interact — Booga Takes (4)", [r for r in records if r["category"] == "booga"], (118, 184, 152)),
        ("voice_hit — Pain Grunts (5)", [r for r in records if r["category"] == "grunt"], (214, 114, 92)),
    ]

    y_cur = y0
    for g_title, items, wave_col in groups:
        draw.text((28, y_cur), g_title, fill=pau.TEXT_ACCENT, font=f_sec)
        y_cur += 24
        cols = len(items)
        gap = 14
        cw = (w - 56 - gap * (cols - 1)) // cols
        ch = 248
        for idx, rec in enumerate(items):
            bx = 28 + idx * (cw + gap)
            inner = pau.draw_card(draw, (bx, y_cur, bx + cw, y_cur + ch))
            ix0, iy0, ix1, iy1 = inner
            draw.text((ix0, iy0), rec["filename"], fill=pau.TEXT_PRIMARY, font=f_lbl)
            draw.text((ix0, iy0 + 18), f"{rec['seconds']:.2f}s | RMS {rec['rms_dbfs']:.1f} dB", fill=pau.TEXT_ACCENT, font=f_sm)

            wy0, wy1 = iy0 + 44, iy1 - 22
            mid = (wy0 + wy1) // 2
            amp_h = max(12, (wy1 - wy0) // 2 - 4)
            draw.rectangle((ix0, wy0, ix1, wy1), fill=(18, 21, 20), outline=(48, 45, 38), width=1)
            draw.line((ix0 + 1, mid, ix1 - 1, mid), fill=(68, 63, 52), width=1)

            samples = rec["samples"]
            bins = max(1, (ix1 - ix0) - 2)
            step = max(1, len(samples) // bins)
            for px in range(bins):
                seg = samples[px * step : (px + 1) * step]
                if len(seg) == 0:
                    continue
                pk = float(np.max(np.abs(seg)))
                bh = min(amp_h, max(1, int(round(pk * amp_h))))
                draw.line((ix0 + 1 + px, mid - bh, ix0 + 1 + px, mid + bh), fill=wave_col, width=1)

            short_title = rec["title"].split("—", 1)[-1].strip()
            draw.text((ix0, iy1 - 16), f"{short_title} ({rec['bytes'] / 1024:.1f} KB)", fill=pau.TEXT_MUTED, font=f_sm)

        y_cur += ch + 22

    pau.draw_footer(
        draw,
        w,
        h,
        "Christ Fallow / O13 Step 1 / Generated via tools/audio/generate_caveman_voices.py — Owner picks takes in GA-V",
    )
    return pau.save_sheet(sheet, GALLERY_DIR / "ga_v_waveforms.png")


def _write_gallery_html(records: list[dict], variant_groups: dict) -> Path:
    """Build self-contained commentable GA-V HTML listening gallery."""
    all_items = [
        {"id": "ga_v_overview", "group": "Overview", "title": "Waveform & Syllable Overview Sheet"},
    ] + [
        {"id": r["id"], "group": f'{r["cue"]} ({r["category"]})', "title": f'{r["filename"]} — {r["title"]}'}
        for r in records
    ]

    def _review_row(item_id: str, title: str) -> str:
        btns = "".join(
            f'<button type="button" class="status-btn" data-val="{st}">{st}</button>'
            for st in ("Pending", "Approve", "Approve w/ tweaks", "Revise", "Reject")
        )
        return (
            f'<div class="review-row" data-review-id="{html.escape(item_id)}" data-title="{html.escape(title)}">'
            f'<div class="status-group">{btns}</div>'
            f'<textarea class="comment" placeholder="Owner notes for {html.escape(title)}..."></textarea>'
            f'</div>'
        )

    def _audio_cards(items: list[dict], cue: str) -> str:
        cards = []
        for r in items:
            cards.append(
                f'<div class="audio-item" data-cue="{html.escape(cue)}">'
                f'<h3><span>{html.escape(r["title"])}</span>'
                f'<span class="meta">{r["seconds"]:.2f} s · {r["rms_dbfs"]:.1f} dBFS · {r["bytes"]/1024:.1f} KB</span></h3>'
                f'<p class="item-desc"><code>{html.escape(r["filename"])}</code> — {html.escape(r["description"])}</p>'
                f'<audio controls preload="metadata" data-cue="{html.escape(cue)}" data-file="{html.escape(r["filename"])}" src="wav/{html.escape(r["filename"])}"></audio>'
                f'{_review_row(r["id"], r["filename"])}'
                f'</div>'
            )
        return "".join(cards)

    uga_items = [r for r in records if r["category"] == "uga"]
    booga_items = [r for r in records if r["category"] == "booga"]
    grunt_items = [r for r in records if r["category"] == "grunt"]

    table_rows = "".join(
        f'<tr><td><code>{html.escape(r["cue"])}</code></td>'
        f'<td><code>{html.escape(r["filename"])}</code></td>'
        f'<td>{r["seconds"]:.3f} s</td>'
        f'<td>{r["rms_dbfs"]:.2f} dBFS</td>'
        f'<td>{r["peak_dbfs"]:.2f} dBFS</td>'
        f'<td>{r["bytes"]:,} B</td></tr>'
        for r in records
    )

    summary_rows = "".join(
        f'<tr data-summary-id="{html.escape(it["id"])}">'
        f'<td>{html.escape(it["group"])}</td>'
        f'<td>{html.escape(it["title"])}</td>'
        f'<td><span class="pill sum-status">Pending</span></td>'
        f'<td class="sum-comment" style="color:var(--muted)">—</td></tr>'
        for it in all_items
    )

    js_items = json.dumps(all_items)
    js_manifest = json.dumps(variant_groups, indent=2)

    html_doc = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Christ Fallow — Gallery GA-V — Caveman Voices (O13 Step 1)</title>
<style>
:root {{
  --bg: #151817;
  --panel: #1f2422;
  --panel-alt: #252b28;
  --border: #443f34;
  --accent: #deae58;
  --accent-dim: #9e7738;
  --text: #eee5d0;
  --muted: #a9a290;
  --good: #6aa86e;
  --warn: #d89b44;
  --bad: #c95648;
}}
* {{ box-sizing: border-box; }}
body {{
  margin: 0; font-family: "Segoe UI", system-ui, -apple-system, sans-serif;
  background: var(--bg); color: var(--text); line-height: 1.45;
}}
header {{
  background: #101312; border-bottom: 2px solid var(--border);
  padding: 16px 28px; position: sticky; top: 0; z-index: 20;
}}
.kicker {{ color: var(--accent); font-size: 12px; font-weight: 700; letter-spacing: 0.08em; text-transform: uppercase; }}
h1 {{ margin: 4px 0 4px; font-size: 24px; }}
.sub {{ color: var(--muted); font-size: 13px; margin: 0 0 12px; }}
.toolbar-row {{ display: flex; flex-wrap: wrap; gap: 10px; align-items: center; }}
.pitch-bar {{ display: flex; flex-wrap: wrap; gap: 6px; align-items: center; }}
.pitch-label {{ color: var(--muted); font-size: 12px; margin-right: 4px; }}
.actions {{ margin-left: auto; display: flex; gap: 8px; flex-wrap: wrap; }}
button {{
  background: var(--panel-alt); color: var(--text); border: 1px solid var(--border);
  padding: 6px 12px; border-radius: 6px; cursor: pointer; font-size: 12px; font-weight: 600;
}}
button.primary {{ border-color: var(--accent); color: var(--accent); }}
button.active-rate {{ border-color: var(--accent); color: var(--accent); background: #2b2418; }}
button:hover {{ filter: brightness(1.15); }}
main {{ max-width: 1560px; margin: 20px auto 60px; padding: 0 24px; }}
.card {{
  background: var(--panel); border: 1px solid var(--border); border-radius: 8px;
  padding: 16px; margin-bottom: 22px;
}}
.card-head {{ display: flex; flex-wrap: wrap; justify-content: space-between; align-items: center; gap: 10px; margin-bottom: 6px; }}
.card h2 {{ margin: 0; font-size: 18px; }}
.card p.desc {{ margin: 0 0 12px; color: var(--muted); font-size: 13px; }}
.picked {{ color: var(--accent); font-size: 12px; margin-left: 8px; }}
.grid-2 {{ display: grid; grid-template-columns: repeat(auto-fit, minmax(360px, 1fr)); gap: 14px; }}
.audio-item {{ background: #181c1b; border: 1px solid var(--border); border-radius: 6px; padding: 12px; }}
.audio-item h3 {{ margin: 0 0 4px; font-size: 14px; display: flex; justify-content: space-between; gap: 8px; }}
.audio-item span.meta {{ color: var(--accent); font-size: 12px; font-weight: 400; white-space: nowrap; }}
.item-desc {{ margin: 0 0 6px; color: var(--muted); font-size: 12px; }}
audio {{ width: 100%; margin: 6px 0 8px; height: 34px; }}
.img-wrap {{ background: #101211; border: 1px solid #302d26; border-radius: 6px; overflow: hidden; cursor: zoom-in; }}
.img-wrap img {{ width: 100%; height: auto; display: block; }}
.review-row {{ display: flex; flex-wrap: wrap; gap: 10px; margin-top: 8px; align-items: flex-start; }}
.status-group {{ display: flex; flex-wrap: wrap; gap: 5px; }}
.status-btn {{ padding: 4px 9px; border-radius: 5px; font-size: 11px; border: 1px solid var(--border); background: #181c1b; color: var(--muted); }}
.status-btn.selected[data-val="Approve"] {{ background: #1e3322; color: #9ee0a3; border-color: var(--good); }}
.status-btn.selected[data-val="Approve w/ tweaks"] {{ background: #332a19; color: #f2cb84; border-color: var(--warn); }}
.status-btn.selected[data-val="Revise"] {{ background: #38231b; color: #f4a482; border-color: var(--warn); }}
.status-btn.selected[data-val="Reject"] {{ background: #3a1c1c; color: #f2948a; border-color: var(--bad); }}
.status-btn.selected[data-val="Pending"] {{ background: #262a28; color: var(--text); border-color: var(--accent-dim); }}
textarea.comment {{
  flex: 1 1 280px; min-height: 44px; background: #121514; color: var(--text);
  border: 1px solid var(--border); border-radius: 6px; padding: 6px 8px; font-family: inherit; font-size: 12px;
}}
table.summary {{ width: 100%; border-collapse: collapse; font-size: 13px; }}
table.summary th, table.summary td {{ border-bottom: 1px solid var(--border); padding: 8px 10px; text-align: left; }}
table.summary th {{ color: var(--accent); }}
.pill {{ display: inline-block; padding: 2px 8px; border-radius: 99px; font-size: 11px; border: 1px solid var(--border); }}
pre.json-box {{
  background: #101312; border: 1px solid var(--border); border-radius: 6px;
  padding: 12px; font-size: 12px; overflow-x: auto; color: #d8cfa8;
}}
#lightbox {{
  display: none; position: fixed; inset: 0; background: rgba(10, 12, 11, 0.94); z-index: 100;
  padding: 20px; flex-direction: column; align-items: center; justify-content: center;
}}
#lightbox.open {{ display: flex; }}
#lightbox img {{ max-width: 96vw; max-height: 85vh; border: 1px solid var(--accent); }}
#lightbox .lb-bar {{ margin-top: 10px; display: flex; gap: 10px; align-items: center; }}
</style>
</head>
<body>
<header>
  <div class="kicker">Christ Fallow / Overhaul Phase O13 Step 1 / Gallery GA-V</div>
  <h1>Caveman Voices — Listening &amp; Take Selection</h1>
  <p class="sub">13 original synthesized Stone Age takes (4 Uga + 4 Booga for <code>voice_interact</code>, 5 pain grunts for <code>voice_hit</code>). All &lt; 1.0 s, 44,100 Hz 16-bit mono WAV, peak &le; &minus;1.0 dBFS. Pick the takes to keep.</p>
  <div class="toolbar-row">
    <div class="pitch-bar">
      <span class="pitch-label">Body Pitch Preview (O13 Step 4):</span>
      <button type="button" data-rate="0.82">0.82&times; Goliath</button>
      <button type="button" data-rate="0.90">0.90&times; Adult Man</button>
      <button type="button" class="active-rate" data-rate="1.00">1.00&times; Raw Base</button>
      <button type="button" data-rate="1.15">1.15&times; Woman</button>
      <button type="button" data-rate="1.25">1.25&times; Swift-Kin</button>
      <button type="button" data-rate="1.40">1.40&times; Child</button>
    </div>
    <div class="actions">
      <button type="button" class="primary" onclick="copyMarkdownSummary()">Copy All Review Notes (Markdown)</button>
      <button type="button" onclick="downloadReviewJson()">Download Review JSON</button>
    </div>
  </div>
</header>
<main>
  <section class="card">
    <div class="card-head">
      <h2>Waveform &amp; Syllable Envelopes</h2>
    </div>
    <p class="desc">Click image to enlarge. Notice the two-syllable /u/-/g/-/a/ and /b/-/u/-/g/-/a/ envelopes vs single-impact grunts.</p>
    <div class="img-wrap" onclick="openLightbox('ga_v_waveforms.png', 'Gallery GA-V — Caveman Voice Waveforms')">
      <img src="ga_v_waveforms.png" alt="Gallery GA-V Waveform Overview">
    </div>
    {_review_row("ga_v_overview", "Waveform & Syllable Overview Sheet")}
  </section>

  <section class="card">
    <div class="card-head">
      <h2>Cue: <code>voice_interact</code> — "Uga" Takes (4) &amp; "Booga" Takes (4)</h2>
      <div>
        <button type="button" class="primary" data-rand-cue="voice_interact">Play Random <code>voice_interact</code></button>
        <span class="picked" data-picked-for="voice_interact" aria-live="polite"></span>
      </div>
    </div>
    <p class="desc">Plays from the target unit's head when recruiting wanderers, aiding wounded, negotiating with rival leaders, or inspecting units. Minimum required: 3 Uga + 3 Booga.</p>
    <h3 style="color:var(--accent);font-size:14px;margin:10px 0 8px;">"Uga" Takes</h3>
    <div class="grid-2">{_audio_cards(uga_items, "voice_interact")}</div>
    <h3 style="color:var(--accent);font-size:14px;margin:16px 0 8px;">"Booga" Takes</h3>
    <div class="grid-2">{_audio_cards(booga_items, "voice_interact")}</div>
  </section>

  <section class="card">
    <div class="card-head">
      <h2>Cue: <code>voice_hit</code> — Pain Grunts (5)</h2>
      <div>
        <button type="button" class="primary" data-rand-cue="voice_hit">Play Random <code>voice_hit</code></button>
        <span class="picked" data-picked-for="voice_hit" aria-live="polite"></span>
      </div>
    </div>
    <p class="desc">Plays on non-lethal hits (including chieftain and Arena knockouts). Deaths stay silent. Minimum required: 4 pain grunts.</p>
    <div class="grid-2">{_audio_cards(grunt_items, "voice_hit")}</div>
  </section>

  <section class="card">
    <h2>Contract Row 8 Manifest &amp; Audio Metrics</h2>
    <p class="desc">Registered in <code>assets/audio/sfx/variant_groups.json</code> (gain clamped to &minus;12&hellip;+6 dB).</p>
    <pre class="json-box">{html.escape(js_manifest)}</pre>
    <table class="summary" style="margin-top:12px;">
      <thead><tr><th>Cue</th><th>File</th><th>Duration</th><th>RMS</th><th>Peak</th><th>Size</th></tr></thead>
      <tbody>{table_rows}</tbody>
    </table>
  </section>

  <section class="card">
    <h2>Owner Review Summary</h2>
    <table class="summary">
      <thead><tr><th>Group</th><th>Take</th><th>Verdict</th><th>Notes</th></tr></thead>
      <tbody>{summary_rows}</tbody>
    </table>
  </section>
</main>
<div id="lightbox" onclick="if(event.target===this) closeLightbox()">
  <img src="" alt="Preview">
  <div class="lb-bar"><span class="lb-cap"></span><button type="button" onclick="closeLightbox()">Close (Esc)</button></div>
</div>
<script>
const ALL_ITEMS = {js_items};
const STORE_KEY = 'cf_ga_v_reviews_v1';
let currentRate = 1.0;

function applyRateToAudio(a) {{
  a.preservesPitch = false;
  a.mozPreservesPitch = false;
  a.webkitPreservesPitch = false;
  a.playbackRate = currentRate;
}}

document.querySelectorAll('[data-rate]').forEach(btn => btn.addEventListener('click', () => {{
  currentRate = parseFloat(btn.dataset.rate || '1.0');
  document.querySelectorAll('[data-rate]').forEach(b => b.classList.remove('active-rate'));
  btn.classList.add('active-rate');
  document.querySelectorAll('audio').forEach(applyRateToAudio);
}}));

document.querySelectorAll('audio').forEach(a => {{
  a.addEventListener('play', () => applyRateToAudio(a));
}});

document.querySelectorAll('[data-rand-cue]').forEach(btn => btn.addEventListener('click', () => {{
  const cue = btn.dataset.randCue;
  const auds = [...document.querySelectorAll(`audio[data-cue="${{cue}}"]`)];
  document.querySelectorAll('audio').forEach(a => {{ a.pause(); a.currentTime = 0; }});
  const pick = auds[Math.floor(Math.random() * auds.length)];
  const lbl = document.querySelector(`[data-picked-for="${{cue}}"]`);
  if (lbl) lbl.textContent = 'Playing ' + pick.dataset.file + ' (' + currentRate.toFixed(2) + 'x)';
  applyRateToAudio(pick);
  pick.play();
}}));

function loadStore() {{
  try {{ return JSON.parse(localStorage.getItem(STORE_KEY) || '{{}}'); }} catch {{ return {{}}; }}
}}
function saveStore(data) {{ localStorage.setItem(STORE_KEY, JSON.stringify(data)); }}

function initReviewWidgets() {{
  const store = loadStore();
  document.querySelectorAll('[data-review-id]').forEach(box => {{
    const id = box.dataset.reviewId;
    const entry = store[id] || {{ status: 'Pending', comment: '', title: box.dataset.title || id }};
    const ta = box.querySelector('textarea.comment');
    if (ta) {{
      ta.value = entry.comment || '';
      ta.addEventListener('input', () => {{
        const s = loadStore();
        s[id] = {{ ...(s[id] || {{}}), title: box.dataset.title || id, status: (s[id] && s[id].status) || 'Pending', comment: ta.value }};
        saveStore(s);
        refreshOverviewTable();
      }});
    }}
    box.querySelectorAll('.status-btn').forEach(btn => {{
      if (btn.dataset.val === entry.status) btn.classList.add('selected');
      btn.addEventListener('click', () => {{
        box.querySelectorAll('.status-btn').forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        const s = loadStore();
        s[id] = {{ ...(s[id] || {{}}), title: box.dataset.title || id, status: btn.dataset.val, comment: ta ? ta.value : '' }};
        saveStore(s);
        refreshOverviewTable();
      }});
    }});
  }});
  refreshOverviewTable();
}}

function refreshOverviewTable() {{
  const store = loadStore();
  document.querySelectorAll('[data-summary-id]').forEach(row => {{
    const id = row.dataset.summaryId;
    const entry = store[id] || {{ status: 'Pending', comment: '' }};
    const st = row.querySelector('.sum-status');
    const cm = row.querySelector('.sum-comment');
    if (st) st.textContent = entry.status || 'Pending';
    if (cm) cm.textContent = entry.comment || '—';
  }});
}}

function copyMarkdownSummary() {{
  const store = loadStore();
  const lines = ['# Christ Fallow — Gallery GA-V Owner Review Notes', ''];
  ALL_ITEMS.forEach(item => {{
    const e = store[item.id] || {{ status: 'Pending', comment: '' }};
    const clean = (e.comment || '').replace(/\\n+/g, ' ');
    lines.push('- **' + item.group + ' / ' + item.title + '** (`' + item.id + '`): **' + e.status + '**' + (clean ? ' — ' + clean : ''));
  }});
  const text = lines.join('\\n');
  if (navigator.clipboard && navigator.clipboard.writeText) {{
    navigator.clipboard.writeText(text).then(() => alert('Copied Markdown review summary to clipboard!'));
  }} else {{
    prompt('Copy Markdown review notes:', text);
  }}
}}

function downloadReviewJson() {{
  const store = loadStore();
  const blob = new Blob([JSON.stringify(store, null, 2)], {{ type: 'application/json' }});
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'ga-v-owner-review.json';
  a.click();
}}

function openLightbox(src, caption) {{
  const lb = document.getElementById('lightbox');
  lb.querySelector('img').src = src;
  lb.querySelector('.lb-cap').textContent = caption;
  lb.classList.add('open');
}}
function closeLightbox() {{ document.getElementById('lightbox').classList.remove('open'); }}

window.addEventListener('DOMContentLoaded', initReviewWidgets);
window.addEventListener('keydown', e => {{ if (e.key === 'Escape') closeLightbox(); }});
</script>
</body>
</html>
"""
    out = GALLERY_DIR / "index.html"
    out.write_text(html_doc, encoding="utf-8")
    return out


def verify_outputs() -> None:
    """Verify Contract Row 8 manifest, WAV formats/levels, and Gallery GA-V integrity."""
    manifest_path = SFX_DIR / "variant_groups.json"
    assert manifest_path.exists(), f"Missing {manifest_path}"
    vg = json.loads(manifest_path.read_text(encoding="utf-8"))

    for req_cue in ("voice_interact", "voice_hit"):
        assert req_cue in vg, f"Missing cue '{req_cue}' in variant_groups.json"
    for cue, entry in vg.items():
        assert not cue.endswith(("_a", "_b")), f"Cue name must not end in _a/_b: {cue}"
        assert isinstance(entry, dict), f"Cue '{cue}' must map to an object"
        assert -12.0 <= float(entry["gain_db"]) <= 6.0, f"gain_db out of [-12, 6]: {entry['gain_db']}"
        assert isinstance(entry["variants"], list) and len(entry["variants"]) >= 3

    uga_count = sum(1 for v in vg["voice_interact"]["variants"] if v.startswith("voice_uga_"))
    booga_count = sum(1 for v in vg["voice_interact"]["variants"] if v.startswith("voice_booga_"))
    grunt_count = sum(1 for v in vg["voice_hit"]["variants"] if v.startswith("voice_grunt_"))
    assert uga_count >= 3, f"Need >= 3 uga takes, got {uga_count}"
    assert booga_count >= 3, f"Need >= 3 booga takes, got {booga_count}"
    assert grunt_count >= 4, f"Need >= 4 grunt takes, got {grunt_count}"

    for cue, entry in vg.items():
        for rel in entry["variants"]:
            wav_path = SFX_DIR / rel
            assert wav_path.exists(), f"Missing variant WAV: {wav_path}"
            sz = wav_path.stat().st_size
            assert 10_000 < sz <= MAX_SFX_BYTES, f"Size out of bounds ({sz} B): {wav_path}"
            with wave.open(str(wav_path), "rb") as wf:
                assert wf.getnchannels() == 1, f"Expected mono: {wav_path}"
                assert wf.getsampwidth() == 2, f"Expected 16-bit: {wav_path}"
                assert wf.getframerate() == SAMPLE_RATE, f"Expected {SAMPLE_RATE} Hz: {wav_path}"
                frames = wf.getnframes()
                dur = frames / SAMPLE_RATE
                assert 0.15 < dur < 1.0, f"Duration {dur:.3f}s must be in (0.15, 1.0): {wav_path}"
                pcm = np.frombuffer(wf.readframes(frames), dtype="<i2").astype(np.float64) / 32768.0
                peak_db = _dbfs(float(np.max(np.abs(pcm))))
                assert peak_db <= PEAK_CEILING_DB + 0.05, f"Peak {peak_db:.2f} dBFS > -1.0: {wav_path}"
            copy_wav = GALLERY_DIR / "wav" / rel
            assert copy_wav.exists(), f"Missing gallery copy: {copy_wav}"

    html_path = GALLERY_DIR / "index.html"
    sheet_path = GALLERY_DIR / "ga_v_waveforms.png"
    gal_manifest = GALLERY_DIR / "manifest.json"
    for p in (html_path, sheet_path, gal_manifest):
        assert p.exists(), f"Missing gallery artifact: {p}"

    html_txt = html_path.read_text(encoding="utf-8")
    # Guard against unescaped literal newlines inside JS /.../ regexes
    script_m = re.search(r"<script>(.*)</script>", html_txt, flags=re.DOTALL)
    assert script_m, "Missing <script> block in GA-V index.html"
    assert "/\n" not in script_m.group(1), "Unescaped newline inside JS regex literal"


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate O13 Step 1 caveman voice takes and gallery GA-V.")
    parser.add_argument("--verify", action="store_true", help="Only verify existing outputs without regenerating.")
    args = parser.parse_args()

    if args.verify:
        verify_outputs()
        print("CAVEMAN VOICES VERIFY OK")
        return 0

    SFX_DIR.mkdir(parents=True, exist_ok=True)
    gal_wav_dir = GALLERY_DIR / "wav"
    gal_wav_dir.mkdir(parents=True, exist_ok=True)

    synth_map = {
        "uga": _synth_uga,
        "booga": _synth_booga,
        "grunt": _synth_grunt,
    }

    records: list[dict] = []
    cue_rms: dict[str, list[float]] = {}
    cue_variants: dict[str, list[str]] = {}

    for spec in VOICE_SPECS:
        raw = synth_map[spec.kind](spec)
        mastered, rms_db, peak_db = _master_voice(raw)

        out_wav = SFX_DIR / spec.filename
        _write_wav_mono(out_wav, mastered)
        shutil.copy2(out_wav, gal_wav_dir / spec.filename)

        dur = len(mastered) / SAMPLE_RATE
        size_b = out_wav.stat().st_size
        rec = {
            "id": spec.filename.replace(".wav", ""),
            "cue": spec.cue,
            "category": spec.category,
            "filename": spec.filename,
            "title": spec.title,
            "description": spec.description,
            "seconds": round(dur, 3),
            "rms_dbfs": round(rms_db, 2),
            "peak_dbfs": round(peak_db, 2),
            "bytes": size_b,
            "samples": mastered,
        }
        records.append(rec)
        cue_rms.setdefault(spec.cue, []).append(rms_db)
        cue_variants.setdefault(spec.cue, []).append(spec.filename)
        print(
            f"{spec.filename:18s} | {spec.cue:14s} | {dur:.3f}s | "
            f"rms={rms_db:6.2f} dBFS | peak={peak_db:6.2f} dBFS | {size_b:6d} B"
        )

    variant_groups: dict[str, dict] = {}
    for cue, files in cue_variants.items():
        mean_rms = sum(cue_rms[cue]) / len(cue_rms[cue])
        gain_db = 0.0 if abs(TARGET_RMS_DB - mean_rms) <= 0.6 else round(max(-12.0, min(6.0, TARGET_RMS_DB - mean_rms)), 2)
        variant_groups[cue] = {
            "variants": files,
            "gain_db": gain_db,
        }

    (SFX_DIR / "variant_groups.json").write_text(
        json.dumps(variant_groups, indent=2) + "\n", encoding="utf-8"
    )

    manifest_rows = [{k: v for k, v in r.items() if k != "samples"} for r in records]
    (GALLERY_DIR / "manifest.json").write_text(
        json.dumps({"cues": variant_groups, "takes": manifest_rows}, indent=2) + "\n",
        encoding="utf-8",
    )

    _draw_waveform_sheet(records)
    _write_gallery_html(records, variant_groups)

    verify_outputs()
    total_kb = sum(r["bytes"] for r in records) / 1024.0
    print(f"CAVEMAN VOICES OK: {len(records)} takes ({total_kb:.1f} KB), gallery at {GALLERY_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
