"""Wave 9D — A7 Combat Sound Effects Pack (16 cues x 2 takes = 32 WAVs).

Generates original Stone Age procedural combat audio into captures/galleries/ga-wave9/audio/:
  - 4 swing/release cues (-18 dB RMS): swing_light, swing_heavy, bow_release, javelin_throw
  - 6 impact cues (-16 dB RMS): hit_slash_flesh, hit_slash_armor, hit_blunt_flesh,
      hit_blunt_armor, hit_stab_flesh, hit_stab_armor
  - 3 defense cues (-16 dB RMS): guard_raise, guard_block, parry_clang
  - 2 stingers (-18 dB RMS): stamina_drain_stinger, wound_inflict
  - 1 seamless loop (-24 dB RMS, 2.0 s): breath_exhausted

Enforces O0 audio rules:
  - Mono, 16-bit PCM, 44,100 Hz, <= 1.5 MB per file, peak <= -1.0 dBFS
  - Seamless loop seam step <= -45 dB for breath_exhausted_{a,b}
  - Writes variant_groups_o5_preview.json combining O13 voices + Wave 8D ambience/world
    + all 16 Wave 9D combat cues with gain_db clamped to [-12.0, +6.0]
  - Renders ga_w9d_combat_sfx_waveforms.png waveform & envelope sheet in raw/

Run:
  python tools/audio/generate_w9d_a7_combat_sfx.py
"""

from __future__ import annotations

import json
import math
import sys
import wave
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
REPO_ROOT = HERE.parents[1]
sys.path.insert(0, str(REPO_ROOT / "tools" / "assets" / "overhaul"))
import psx_art_utils as pau  # noqa: E402

SR = 44100
MAX_PEAK = 10.0 ** (-1.0 / 20.0)  # -1.0 dBFS ceiling (~0.89125)
MAX_WAV_BYTES = int(1.5 * 1024 * 1024)

OUT_DIR = REPO_ROOT / "captures" / "galleries" / "ga-wave9" / "audio"
RAW_DIR = REPO_ROOT / "captures" / "galleries" / "ga-wave9" / "raw"

TARGET_RMS_DB = {
    "swing_light": -18.0,
    "swing_heavy": -18.0,
    "bow_release": -18.0,
    "javelin_throw": -18.0,
    "hit_slash_flesh": -16.0,
    "hit_slash_armor": -16.0,
    "hit_blunt_flesh": -16.0,
    "hit_blunt_armor": -16.0,
    "hit_stab_flesh": -16.0,
    "hit_stab_armor": -16.0,
    "guard_raise": -16.0,
    "guard_block": -16.0,
    "parry_clang": -16.0,
    "stamina_drain_stinger": -18.0,
    "wound_inflict": -18.0,
    "breath_exhausted": -24.0,
}

CATEGORY_META = {
    "swing_light": ("Swings & Missiles", -1.5, 0.08, "Fast flint-edge air slice"),
    "swing_heavy": ("Swings & Missiles", -1.0, 0.10, "Heavy club / axe arc whoosh"),
    "bow_release": ("Swings & Missiles", -1.5, 0.06, "Sinew string twang + stave snap"),
    "javelin_throw": ("Swings & Missiles", -1.5, 0.08, "Weighted shaft whip & whistle"),
    "hit_slash_flesh": ("Impacts (Damage x Surface)", 0.0, 0.06, "Sharp flint tear + wet thump"),
    "hit_slash_armor": ("Impacts (Damage x Surface)", -0.5, 0.06, "Flint scrape across hide/bone slats"),
    "hit_blunt_flesh": ("Impacts (Damage x Surface)", 0.0, 0.06, "Solid bone/body thud"),
    "hit_blunt_armor": ("Impacts (Damage x Surface)", -0.5, 0.06, "Hollow horn/wood plate knock"),
    "hit_stab_flesh": ("Impacts (Damage x Surface)", 0.0, 0.06, "Deep piercing thump + punch"),
    "hit_stab_armor": ("Impacts (Damage x Surface)", -0.5, 0.06, "Point skitter off layered leather/bone"),
    "guard_raise": ("Guard & Parry", -2.0, 0.12, "Hide buckler leather & wood settle"),
    "guard_block": ("Guard & Parry", 0.0, 0.06, "Solid shield absorb thump + rattle"),
    "parry_clang": ("Guard & Parry", 0.5, 0.04, "Flint-on-bone/hardwood sharp clack"),
    "stamina_drain_stinger": ("Stingers & Breath", -2.0, 0.25, "Low hollow horn fade + pulse drop"),
    "wound_inflict": ("Stingers & Breath", -1.0, 0.18, "Bone-notch sting + sharp exhale"),
    "breath_exhausted": ("Stingers & Breath", -2.5, 0.20, "2.0 s seamless heavy panting loop"),
}


def _fft_bandpass(x: np.ndarray, f_lo: float, f_hi: float) -> np.ndarray:
    n = len(x)
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    spec = np.fft.rfft(x)
    w = np.exp(-0.5 * ((np.clip(freqs, f_lo, f_hi) - freqs) / max(30.0, (f_hi - f_lo) * 0.22)) ** 2)
    mask = ((freqs >= f_lo) & (freqs <= f_hi)).astype(np.float32)
    env = np.maximum(mask, w * 0.55)
    env[0] = 0.0
    return np.fft.irfft(spec * env, n=n).astype(np.float32)


def _swept_band_noise(rng: np.random.Generator, dur: float, f0: float, f1: float, bw: float) -> np.ndarray:
    """Short-time sweeps using dual overlapping filtered noise bands."""
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False, dtype=np.float32)
    noise = rng.standard_normal(n).astype(np.float32)
    mid = 0.5 * (f0 + f1)
    low_band = _fft_bandpass(noise, max(60.0, min(f0, f1) - bw), min(f0, f1) + bw)
    hi_band = _fft_bandpass(noise, max(80.0, max(f0, f1) - bw), max(f0, f1) + bw)
    mix = (t / max(dur, 1e-4))
    if f1 < f0:
        mix = 1.0 - mix
    y = low_band * (1.0 - mix) + hi_band * mix + _fft_bandpass(noise, max(80.0, mid - bw), mid + bw) * 0.45
    return y.astype(np.float32)


def _body_thud(t: np.ndarray, f_start: float, f_end: float, decay: float) -> np.ndarray:
    freq = f_end + (f_start - f_end) * np.exp(-t * 28.0)
    phase = 2.0 * math.pi * np.cumsum(freq) / SR
    return (np.sin(phase) * np.exp(-t / decay)).astype(np.float32)


def _synthesize_cue(cue: str, take_idx: int) -> np.ndarray:
    seed = (hash(cue) & 0xFFFFFF) + take_idx * 97
    rng = np.random.default_rng(seed)
    pitch = 1.0 + (-0.045 if take_idx == 0 else 0.055) + rng.uniform(-0.02, 0.02)

    if cue == "swing_light":
        dur = 0.24
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        env = np.sin(math.pi * (t / dur) ** 0.72) ** 1.6
        y = _swept_band_noise(rng, dur, 700 * pitch, 2400 * pitch, 480) * env
        return y + 0.18 * _body_thud(t, 260 * pitch, 110 * pitch, 0.06) * env

    if cue == "swing_heavy":
        dur = 0.40
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        env = np.sin(math.pi * (t / dur) ** 0.85) ** 1.35
        whoosh = _swept_band_noise(rng, dur, 220 * pitch, 920 * pitch, 260)
        rush = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 110, 420)
        return (whoosh * 0.8 + rush * 0.55) * env

    if cue == "bow_release":
        dur = 0.34
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        twang = (np.sin(2 * math.pi * 195 * pitch * t) + 0.45 * np.sin(2 * math.pi * 392 * pitch * t)) * np.exp(-t / 0.11)
        snap = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 1400, 4200) * np.exp(-t / 0.025)
        tail = _swept_band_noise(rng, dur, 900 * pitch, 2600 * pitch, 350) * np.exp(-t / 0.08)
        return (twang * 0.65 + snap * 0.7 + tail * 0.45).astype(np.float32)

    if cue == "javelin_throw":
        dur = 0.36
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        env = np.sin(math.pi * (t / dur) ** 0.68) ** 1.4
        whip = _swept_band_noise(rng, dur, 520 * pitch, 1950 * pitch, 320)
        whistle = np.sin(2 * math.pi * (1150 * pitch + 240 * np.sin(t * 18)) * t) * 0.16 * np.exp(-t / 0.18)
        return (whip * env + whistle * env).astype(np.float32)

    if cue == "hit_slash_flesh":
        dur = 0.25
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        slice_n = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 1200, 4800) * np.exp(-t / 0.042)
        wet = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 340, 1200) * np.exp(-t / 0.075)
        thump = _body_thud(t, 190 * pitch, 68 * pitch, 0.055)
        return (slice_n * 0.85 + wet * 0.55 + thump * 0.75).astype(np.float32)

    if cue == "hit_slash_armor":
        dur = 0.28
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        scrape = _swept_band_noise(rng, dur, 1800 * pitch, 4600 * pitch, 500) * np.exp(-t / 0.065)
        clack = (np.sin(2 * math.pi * 880 * pitch * t) + 0.6 * np.sin(2 * math.pi * 1340 * pitch * t)) * np.exp(-t / 0.048)
        return (scrape * 0.9 + clack * 0.45).astype(np.float32)

    if cue == "hit_blunt_flesh":
        dur = 0.28
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        thud = _body_thud(t, 165 * pitch, 48 * pitch, 0.085)
        meat = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 180, 720) * np.exp(-t / 0.055)
        return (thud * 1.0 + meat * 0.65).astype(np.float32)

    if cue == "hit_blunt_armor":
        dur = 0.30
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        knock = (np.sin(2 * math.pi * 240 * pitch * t) + 0.55 * np.sin(2 * math.pi * 410 * pitch * t)) * np.exp(-t / 0.07)
        wood = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 450, 1800) * np.exp(-t / 0.045)
        return (knock * 0.85 + wood * 0.7).astype(np.float32)

    if cue == "hit_stab_flesh":
        dur = 0.24
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        punch = _body_thud(t, 220 * pitch, 56 * pitch, 0.06)
        tear = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 620, 2200) * np.exp(-t / 0.036)
        return (punch * 0.9 + tear * 0.75).astype(np.float32)

    if cue == "hit_stab_armor":
        dur = 0.26
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        skit = _swept_band_noise(rng, dur, 2200 * pitch, 5200 * pitch, 550) * np.exp(-t / 0.055)
        bone = np.sin(2 * math.pi * 1120 * pitch * t) * np.exp(-t / 0.04)
        return (skit * 0.85 + bone * 0.5).astype(np.float32)

    if cue == "guard_raise":
        dur = 0.28
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        env = np.sin(math.pi * (t / dur) ** 0.7)
        hide = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 260, 1400) * env
        knock = _body_thud(t - 0.04, 210 * pitch, 120 * pitch, 0.045) * (t >= 0.04)
        return (hide * 0.7 + knock * 0.65).astype(np.float32)

    if cue == "guard_block":
        dur = 0.30
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        shield = _body_thud(t, 240 * pitch, 82 * pitch, 0.075)
        rattle = (np.sin(2 * math.pi * 520 * pitch * t) + 0.5 * np.sin(2 * math.pi * 760 * pitch * t)) * np.exp(-t / 0.06)
        snap = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 900, 3200) * np.exp(-t / 0.032)
        return (shield * 0.9 + rattle * 0.45 + snap * 0.65).astype(np.float32)

    if cue == "parry_clang":
        dur = 0.38
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        modes = (
            np.sin(2 * math.pi * 980 * pitch * t) * np.exp(-t / 0.14)
            + 0.72 * np.sin(2 * math.pi * 1510 * pitch * t) * np.exp(-t / 0.10)
            + 0.48 * np.sin(2 * math.pi * 2380 * pitch * t) * np.exp(-t / 0.07)
        )
        crack = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 2400, 6200) * np.exp(-t / 0.025)
        return (modes * 0.65 + crack * 0.8).astype(np.float32)

    if cue == "stamina_drain_stinger":
        dur = 0.55
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        horn = _body_thud(t, 160 * pitch, 86 * pitch, 0.32)
        breath = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 240, 950) * np.sin(math.pi * t / dur)
        return (horn * 0.8 + breath * 0.45).astype(np.float32)

    if cue == "wound_inflict":
        dur = 0.42
        t = np.linspace(0.0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        sting = (np.sin(2 * math.pi * 440 * pitch * t) + 0.6 * np.sin(2 * math.pi * 660 * pitch * t)) * np.exp(-t / 0.14)
        crunch = _fft_bandpass(rng.standard_normal(len(t)).astype(np.float32), 700, 3200) * np.exp(-t / 0.055)
        thump = _body_thud(t, 190 * pitch, 60 * pitch, 0.08)
        return (sting * 0.55 + crunch * 0.8 + thump * 0.7).astype(np.float32)

    if cue == "breath_exhausted":
        # Periodic 2.0 s seamless loop: FFT noise shaped per-period + dual pant cycles (1 Hz inhale/exhale)
        dur = 2.0
        n = int(SR * dur)
        t = np.linspace(0.0, dur, n, endpoint=False, dtype=np.float32)
        # Periodic random phases in rfft domain ensure zero discontinuity at wraparound!
        freqs = np.fft.rfftfreq(n, d=1.0 / SR)
        phases = rng.uniform(0.0, math.tau, size=len(freqs))
        mag = ((freqs >= 240.0) & (freqs <= 2600.0)).astype(np.float32) * (1.0 / np.maximum(freqs, 180.0) ** 0.45)
        breath_noise = np.fft.irfft(mag * np.exp(1j * phases), n=n).astype(np.float32)
        breath_noise /= max(float(np.std(breath_noise)), 1e-6)
        # Formant shimmer (inhale lower, exhale slightly brighter)
        exhale = np.maximum(0.0, np.sin(math.tau * t)) ** 1.5
        inhale = np.maximum(0.0, -np.sin(math.tau * t)) ** 1.9 * 0.72
        pant_env = 0.08 + exhale * 0.92 + inhale * 0.65
        return (breath_noise * pant_env).astype(np.float32)

    raise ValueError(f"Unknown cue: {cue}")


def _finalize_signal(raw: np.ndarray, target_rms_db: float, is_loop: bool) -> tuple[np.ndarray, float]:
    y = raw.astype(np.float64)
    y -= np.mean(y)
    if not is_loop:
        fade_in = min(int(0.004 * SR), len(y) // 8)
        fade_out = min(int(0.018 * SR), len(y) // 4)
        if fade_in > 0:
            y[:fade_in] *= np.linspace(0.0, 1.0, fade_in)
        if fade_out > 0:
            y[-fade_out:] *= np.linspace(1.0, 0.0, fade_out)

    rms = math.sqrt(float(np.mean(y * y)))
    target_rms = 10.0 ** (target_rms_db / 20.0)
    if rms > 1e-9:
        y *= target_rms / rms
    peak = float(np.max(np.abs(y)))
    if peak > MAX_PEAK:
        y *= MAX_PEAK / peak

    seam_db = -96.0
    if is_loop:
        seam_step = abs(float(y[-1] - y[0]))
        seam_db = 20.0 * math.log10(max(seam_step, 1e-6))
    return np.clip(y, -MAX_PEAK, MAX_PEAK).astype(np.float32), seam_db


def _write_wav(path: Path, samples: np.ndarray) -> dict:
    pcm = np.clip(np.round(samples * 32767.0), -32767, 32767).astype("<i2")
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    b = path.stat().st_size
    assert b <= MAX_WAV_BYTES, f"{path.name} exceeds 1.5 MB ({b})"
    peak_db = 20.0 * math.log10(max(float(np.max(np.abs(samples))), 1e-6))
    rms_db = 20.0 * math.log10(max(math.sqrt(float(np.mean(samples.astype(np.float64) ** 2))), 1e-6))
    assert peak_db <= -0.99, f"{path.name} peak {peak_db:.2f} > -1.0 dBFS"
    return {
        "file": path.name,
        "duration_s": round(len(samples) / SR, 3),
        "bytes": b,
        "rms_db": round(rms_db, 2),
        "peak_dbfs": round(peak_db, 2),
        "sample_rate": SR,
    }


def _render_waveform_sheet(records: list[dict], signals: dict[str, np.ndarray], out_path: Path) -> None:
    W = 1600
    cols = 4
    rows = (len(records) + cols - 1) // cols
    card_h = 152
    H = 120 + rows * (card_h + 12) + 46
    s, d, y_top = pau.make_sheet(
        W, H,
        "WAVE 9D · A7 COMBAT SOUND EFFECTS (32 MONO WAVs)",
        "16 Combat Cues x 2 Seeded Takes (-a / -b) · Waveform Envelopes & Loop Checks",
        "Mono 16-bit 44.1 kHz · Peak <= -1.0 dBFS · Target RMS: -24 dB breath / -18 dB swings & stingers / -16 dB impacts & parry",
    )
    gap = 16
    cw = (W - 56 - gap * (cols - 1)) // cols
    for idx, rec in enumerate(records):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + gap)
        by = y_top + r * (card_h + 12)
        cue = rec["cue"]
        sub = f"RMS {rec['rms_db']} dB · Peak {rec['peak_dbfs']} dBFS · {rec['duration_s']} s"
        if rec.get("seam_db") is not None:
            sub = f"Loop seam {rec['seam_db']:.1f} dB · {rec['duration_s']} s"
        inner = pau.draw_card(d, (bx, by, bx + cw, by + card_h), rec["file"], sub, accent=(cue == "breath_exhausted"))
        ix0, iy0, ix1, iy1 = inner
        d.rectangle(inner, fill=(18, 22, 19))
        mid_y = (iy0 + iy1) // 2
        d.line([(ix0, mid_y), (ix1, mid_y)], fill=(48, 56, 48), width=1)
        sig = signals[rec["file"]]
        w_px = max(8, ix1 - ix0 - 8)
        half_h = max(8, (iy1 - iy0) // 2 - 4)
        chunks = np.array_split(np.abs(sig), w_px)
        color = (225, 183, 119) if rec["take"] == "a" else (142, 194, 152)
        for px_i, ch in enumerate(chunks):
            amp = float(np.max(ch)) if len(ch) else 0.0
            h_px = int(amp * half_h)
            x = ix0 + 4 + px_i
            d.line([(x, mid_y - h_px), (x, mid_y + h_px)], fill=color, width=1)
    pau.draw_footer(d, W, H, "Christ Fallow / Wave 9D Combat SFX — Staging Audio Only (0 B in assets/)")
    pau.save_sheet(s, out_path)


def _write_variant_groups_preview(manifest: list[dict]) -> None:
    """Merge O13 voices + Wave 8D + all 16 Wave 9D cues into variant_groups_o5_preview.json."""
    vg_path = REPO_ROOT / "assets" / "audio" / "sfx" / "variant_groups.json"
    combined: dict = json.loads(vg_path.read_text(encoding="utf-8")) if vg_path.exists() else {}

    w8_vg_path = REPO_ROOT / "captures" / "galleries" / "ga-wave8" / "audio" / "variant_groups_w8d_preview.json"
    if w8_vg_path.exists():
        w8 = json.loads(w8_vg_path.read_text(encoding="utf-8"))
        for k, v in w8.items():
            if k not in combined:
                combined[k] = v

    for cue, target_rms in TARGET_RMS_DB.items():
        _, gain_db, cooldown_s, desc = CATEGORY_META[cue]
        gain_clamped = max(-12.0, min(6.0, float(gain_db)))
        combined[cue] = {
            "category": "combat_o5",
            "description": desc,
            "target_rms_db": target_rms,
            "gain_db": gain_clamped,
            "pitch_jitter": [0.95, 1.05],
            "cooldown_s": cooldown_s,
            "loop": (cue == "breath_exhausted"),
            "variants": [
                f"captures/galleries/ga-wave9/audio/{cue}_a.wav",
                f"captures/galleries/ga-wave9/audio/{cue}_b.wav",
            ],
        }
    (OUT_DIR / "variant_groups_o5_preview.json").write_text(json.dumps(combined, indent=2), encoding="utf-8")


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    records: list[dict] = []
    signals: dict[str, np.ndarray] = {}

    for cue, target_rms in TARGET_RMS_DB.items():
        is_loop = cue == "breath_exhausted"
        for take_idx, take_lbl in enumerate(("a", "b")):
            raw = _synthesize_cue(cue, take_idx)
            sig, seam_db = _finalize_signal(raw, target_rms, is_loop)
            out_path = OUT_DIR / f"{cue}_{take_lbl}.wav"
            rec = _write_wav(out_path, sig)
            rec.update({
                "cue": cue,
                "take": take_lbl,
                "category": CATEGORY_META[cue][0],
                "target_rms_db": target_rms,
                "loop": is_loop,
                "seam_db": round(seam_db, 2) if is_loop else None,
            })
            if is_loop:
                assert seam_db <= -45.0, f"{out_path.name} loop seam {seam_db:.2f} dB > -45 dB"
            records.append(rec)
            signals[out_path.name] = sig

    _write_variant_groups_preview(records)
    (OUT_DIR / "sfx_manifest.json").write_text(
        json.dumps({"pack": "Wave 9D A7 Combat SFX", "count": len(records), "files": records}, indent=2),
        encoding="utf-8",
    )
    _render_waveform_sheet(records, signals, RAW_DIR / "ga_w9d_combat_sfx_waveforms.png")
    print(f"WAVE 9D OK: {len(records)} WAVs + variant_groups_o5_preview.json + waveform sheet")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
