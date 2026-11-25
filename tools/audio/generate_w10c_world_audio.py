"""Wave 10C — Remaining A7 World, Shrine, Creature SFX & OGG Music Beds.

Generates under captures/galleries/ga-wave10/audio/ (0 B added to tracked assets/):
  - 12 Shrine & Progression mono 16-bit 44,100 Hz WAVs (-16 / -18 dB RMS, peak <= -1.0 dBFS):
      shrine_activate, shrine_complete, shrine_fail, landmark_discover, outpost_built, level_up_horn (_a/_b)
  - 12 Wildlife & Apex Vocal mono 16-bit 44,100 Hz WAVs (-16 dB RMS, peak <= -1.0 dBFS):
      apex_roar_heavy, apex_shriek_agile, wildlife_wolf_howl, wildlife_bear_growl,
      wildlife_boar_snort, wildlife_mammoth_trumpet (_a/_b)
  - 4 Seamless 16.0 s stereo 44,100 Hz 128 kbps Ogg Vorbis music beds (encoded via Blender 4.5 `aud`):
      music_awakening_valley.ogg, music_sunbough_forest.ogg,
      music_embercrest_badlands.ogg, music_shrine_ritual.ogg
  - Combined variant_groups_full_preview.json (O13 + W8D + W9D + W10C SFX, gain_db clamped [-12, +6])
  - w10c_audio_manifest.json + raw/ga_w10c_audio_waveforms.png

Run:
  python tools/audio/generate_w10c_world_audio.py
"""

from __future__ import annotations

import json
import math
import os
import subprocess
import sys
import tempfile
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
MAX_PEAK = 10.0 ** (-1.0 / 20.0)
MAX_BYTES = int(1.5 * 1024 * 1024)

OUT_DIR = REPO_ROOT / "captures" / "galleries" / "ga-wave10" / "audio"
RAW_DIR = REPO_ROOT / "captures" / "galleries" / "ga-wave10" / "raw"

SFX_CUES = [
    ("shrine_activate", "Shrine & Progression", -16.0, -1.0, 0.25, "Deep stone slab chime + fire roar"),
    ("shrine_complete", "Shrine & Progression", -16.0, -0.5, 0.40, "Warm bone triad & drum resolve"),
    ("shrine_fail", "Shrine & Progression", -16.0, -1.0, 0.40, "Descending dull horn + ash extinguish"),
    ("landmark_discover", "Shrine & Progression", -18.0, -2.0, 0.40, "Airy flint-chime discovery shimmer"),
    ("outpost_built", "Shrine & Progression", -16.0, -1.0, 0.30, "Heavy mallet stakes + timber latch"),
    ("level_up_horn", "Shrine & Progression", -16.0, 0.0, 0.50, "Tribal mammoth-horn rallying fifth"),
    ("apex_roar_heavy", "Wildlife & Apex Calls", -15.5, 0.5, 0.45, "Sub-bass chest roar + rough formant"),
    ("apex_shriek_agile", "Wildlife & Apex Calls", -16.5, -1.0, 0.35, "Razor raptor screech sweep"),
    ("wildlife_wolf_howl", "Wildlife & Apex Calls", -17.0, -1.5, 0.50, "Breathy eerie rising-falling howl"),
    ("wildlife_bear_growl", "Wildlife & Apex Calls", -16.0, -1.0, 0.40, "Guttural ursine rattle + huff"),
    ("wildlife_boar_snort", "Wildlife & Apex Calls", -17.0, -1.5, 0.25, "Sharp tusked nasal grunt & huff"),
    ("wildlife_mammoth_trumpet", "Wildlife & Apex Calls", -15.5, 0.5, 0.50, "Brass-like trunk flare trumpet"),
]

MUSIC_BEDS = [
    ("music_awakening_valley.ogg", "Awakening Valley — Dawn Reed Flute", -22.0, 293.66, (1.0, 1.189, 1.335, 1.498, 1.782), "drum_soft"),
    ("music_sunbough_forest.ogg", "Sunbough Forest — Slit-Drum & Canopy Wind", -22.0, 261.63, (1.0, 1.200, 1.335, 1.500, 1.800), "marimba"),
    ("music_embercrest_badlands.ogg", "Embercrest Badlands — Basalt Horn Drone", -22.0, 146.83, (1.0, 1.122, 1.498, 1.587, 1.995), "war_pulse"),
    ("music_shrine_ritual.ogg", "Shrine Ritual — Hollow Bone Harmonics", -22.0, 196.00, (1.0, 1.189, 1.498, 1.682, 2.0), "rattle"),
]


def _find_blender() -> str:
    env_b = os.environ.get("BLENDER_EXE", "")
    if env_b and Path(env_b).exists():
        return env_b
    cand = Path(os.environ.get("LOCALAPPDATA", "")) / "Blender" / "blender-4.5.16-windows-x64" / "blender.exe"
    if cand.exists():
        return str(cand)
    raise FileNotFoundError("Blender 4.5 executable not found for OGG encoding")


def _bandpass(x: np.ndarray, f_lo: float, f_hi: float) -> np.ndarray:
    freqs = np.fft.rfftfreq(len(x), d=1.0 / SR)
    spec = np.fft.rfft(x)
    mask = ((freqs >= f_lo) & (freqs <= f_hi)).astype(np.float32)
    return np.fft.irfft(spec * mask, n=len(x)).astype(np.float32)


def _synth_sfx(cue: str, take_idx: int) -> np.ndarray:
    rng = np.random.default_rng((hash(cue) & 0xFFFFFF) + take_idx * 131)
    p = 1.0 + (-0.04 if take_idx == 0 else 0.045)

    if cue == "shrine_activate":
        dur = 1.15
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        drone = (np.sin(2 * math.pi * 110 * p * t) + 0.55 * np.sin(2 * math.pi * 165 * p * t)) * np.sin(math.pi * t / dur)
        chime = (np.sin(2 * math.pi * 528 * p * t) + 0.5 * np.sin(2 * math.pi * 792 * p * t)) * np.exp(-t / 0.45)
        rush = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 240, 1400) * np.exp(-((t - 0.25) / 0.22) ** 2)
        return (drone * 0.65 + chime * 0.55 + rush * 0.60).astype(np.float32)

    if cue == "shrine_complete":
        dur = 1.10
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        triad = sum(np.sin(2 * math.pi * f * p * t) * np.exp(-np.maximum(0.0, t - dly) / 0.55) * (t >= dly)
                    for dly, f in ((0.0, 293.7), (0.14, 440.0), (0.28, 587.3)))
        drum = np.sin(2 * math.pi * (95 * p * np.exp(-t * 14) + 52) * t) * np.exp(-t / 0.18)
        return (triad * 0.55 + drum * 0.70).astype(np.float32)

    if cue == "shrine_fail":
        dur = 0.88
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        freq = 168 * p - 72 * (t / dur)
        horn = np.sin(2 * math.pi * np.cumsum(freq) / SR) * (1.0 - t / dur) ** 0.8
        ash = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 320, 1800) * np.exp(-t / 0.22)
        return (horn * 0.75 + ash * 0.55).astype(np.float32)

    if cue == "landmark_discover":
        dur = 0.95
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        ch = sum(np.sin(2 * math.pi * f * p * t) * np.exp(-np.maximum(0.0, t - d) / 0.35) * (t >= d)
                 for d, f in ((0.0, 587.3), (0.11, 880.0), (0.22, 1174.7)))
        wind = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 600, 2400) * np.sin(math.pi * t / dur) * 0.28
        return (ch * 0.65 + wind).astype(np.float32)

    if cue == "outpost_built":
        dur = 0.78
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        y = np.zeros_like(t)
        for d in (0.0, 0.18, 0.36):
            m = t >= d
            dt = np.maximum(0.0, t - d)
            hit = np.sin(2 * math.pi * (170 * p * np.exp(-dt * 24) + 64) * dt) * np.exp(-dt / 0.08)
            crk = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 500, 2200) * np.exp(-dt / 0.04)
            y += m * (hit * 0.85 + crk * 0.65)
        return y.astype(np.float32)

    if cue == "level_up_horn":
        dur = 1.25
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        f = np.where(t < 0.35, 146.8 * p, 220.0 * p)
        ph = 2 * math.pi * np.cumsum(f) / SR
        brass = (np.sin(ph) + 0.52 * np.sin(2 * ph) + 0.25 * np.sin(3 * ph)) * np.sin(math.pi * t / dur) ** 0.7
        air = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 280, 1100) * 0.25
        return (brass + air).astype(np.float32)

    if cue == "apex_roar_heavy":
        dur = 0.96
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        f0 = 86 * p + 22 * np.sin(math.pi * t / dur)
        ph = 2 * math.pi * np.cumsum(f0 + 18 * rng.uniform(-1, 1, len(t)).astype(np.float32)) / SR
        roar = (np.sin(ph) + 0.65 * np.sin(2 * ph) + 0.35 * np.sin(3 * ph))
        grit = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 180, 950)
        return (roar * 0.65 + grit * 0.70) * np.sin(math.pi * (t / dur) ** 0.75)

    if cue == "apex_shriek_agile":
        dur = 0.68
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        f = (920 + 620 * np.sin(math.pi * t / dur)) * p + 65 * np.sin(2 * math.pi * 24 * t)
        ph = 2 * math.pi * np.cumsum(f) / SR
        sc = (np.sin(ph) + 0.4 * np.sin(2 * ph)) * np.sin(math.pi * (t / dur) ** 0.6)
        hiss = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 1400, 4800) * np.exp(-t / 0.28)
        return (sc * 0.75 + hiss * 0.45).astype(np.float32)

    if cue == "wildlife_wolf_howl":
        dur = 1.10
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        f = (310 + 150 * np.sin(math.pi * (t / dur) ** 0.8)) * p
        ph = 2 * math.pi * np.cumsum(f) / SR
        hw = (np.sin(ph) + 0.25 * np.sin(2 * ph)) * np.sin(math.pi * t / dur) ** 1.15
        br = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 400, 1400) * 0.16 * np.sin(math.pi * t / dur)
        return (hw + br).astype(np.float32)

    if cue == "wildlife_bear_growl":
        dur = 0.85
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        ph = 2 * math.pi * np.cumsum(np.full_like(t, 76 * p)) / SR
        mod = 0.55 + 0.45 * np.sin(2 * math.pi * 22 * t)
        gr = (np.sin(ph) + 0.7 * np.sin(2 * ph)) * mod + _bandpass(rng.standard_normal(len(t)).astype(np.float32), 160, 680) * 0.55
        return gr * np.sin(math.pi * t / dur) ** 0.8

    if cue == "wildlife_boar_snort":
        dur = 0.42
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        ph = 2 * math.pi * np.cumsum(155 * p * np.exp(-t * 4.5) + 70) / SR
        sn = np.sin(ph) * (0.5 + 0.5 * np.sin(2 * math.pi * 34 * t))
        hf = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 550, 2600) * np.exp(-t / 0.14)
        return (sn * 0.75 + hf * 0.75) * np.sin(math.pi * t / dur) ** 0.5

    if cue == "wildlife_mammoth_trumpet":
        dur = 0.94
        t = np.linspace(0, dur, int(SR * dur), endpoint=False, dtype=np.float32)
        f = (240 + 185 * np.sin(math.pi * (t / dur) ** 0.65) - 90 * (t / dur)) * p
        ph = 2 * math.pi * np.cumsum(f) / SR
        tr = np.sin(ph) + 0.65 * np.sin(2 * ph) + 0.35 * np.sin(3 * ph)
        air = _bandpass(rng.standard_normal(len(t)).astype(np.float32), 350, 1900) * 0.35
        return (tr * 0.7 + air) * np.sin(math.pi * t / dur) ** 0.75

    raise ValueError(cue)


def _finalize_mono(raw: np.ndarray, target_rms_db: float) -> tuple[np.ndarray, float, float]:
    y = raw.astype(np.float64) - np.mean(raw)
    fi = min(int(0.005 * SR), len(y) // 10)
    fo = min(int(0.020 * SR), len(y) // 6)
    if fi > 0:
        y[:fi] *= np.linspace(0, 1, fi)
    if fo > 0:
        y[-fo:] *= np.linspace(1, 0, fo)
    rms = math.sqrt(float(np.mean(y * y)))
    if rms > 1e-9:
        y *= (10.0 ** (target_rms_db / 20.0)) / rms
    peak = float(np.max(np.abs(y)))
    if peak > MAX_PEAK:
        y *= MAX_PEAK / peak
    y = np.clip(y, -MAX_PEAK, MAX_PEAK).astype(np.float32)
    rms_db = 20.0 * math.log10(max(math.sqrt(float(np.mean(y.astype(np.float64) ** 2))), 1e-6))
    peak_db = 20.0 * math.log10(max(float(np.max(np.abs(y))), 1e-6))
    return y, rms_db, peak_db


def _write_wav(path: Path, mono: np.ndarray) -> int:
    pcm = np.clip(np.round(mono * 32767.0), -32767, 32767).astype("<i2")
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(SR)
        wf.writeframes(pcm.tobytes())
    b = path.stat().st_size
    assert b <= MAX_BYTES, f"{path.name} > 1.5 MB"
    return b


def _synth_music_loop(root_hz: float, ratios: tuple[float, ...], style: str, target_rms_db: float, seed: int) -> tuple[np.ndarray, float, float, float]:
    """Synthesize a strictly periodic 16.0 s stereo Stone Age music loop (zero wrap click)."""
    dur = 16.0
    n = int(SR * dur)
    t = np.linspace(0.0, dur, n, endpoint=False, dtype=np.float64)
    rng = np.random.default_rng(seed)

    # Exact integer-cycle frequencies over 16.0 s ensure seamless wraparound
    f_root = round((root_hz * 0.5) * dur) / dur
    f_fifth = round((root_hz * 0.75) * dur) / dur
    L = 0.42 * np.sin(math.tau * f_root * t) + 0.24 * np.sin(math.tau * f_fifth * t)
    R = 0.42 * np.sin(math.tau * f_root * t + 0.15) + 0.24 * np.sin(math.tau * f_fifth * t - 0.15)

    # 8 two-second bars: gentle bone flute / marimba / horn motifs
    bars = 8
    bar_len = n // bars
    pattern = [0, 2, 3, 2, 1, 4, 3, 0]
    for b_i, deg in enumerate(pattern):
        s0 = b_i * bar_len
        s1 = s0 + bar_len
        tb = np.linspace(0.0, 2.0, bar_len, endpoint=False, dtype=np.float64)
        freq = round((root_hz * ratios[deg]) * 2.0) / 2.0
        env = np.sin(math.pi * tb / 2.0) ** 1.4
        mel = (np.sin(math.tau * freq * tb) + 0.22 * np.sin(2.0 * math.tau * freq * tb)) * env * 0.42
        pan_l = 0.65 if b_i % 2 == 0 else 0.35
        L[s0:s1] += mel * pan_l
        R[s0:s1] += mel * (1.0 - pan_l)

    # Periodic hide frame-drum / slit-drum pulse (32 beats over 16.0 s = 0.5 s period)
    beat_len = SR // 2
    t_beat = np.linspace(0.0, 0.5, beat_len, endpoint=False, dtype=np.float64)
    pulse = np.sin(math.tau * (88.0 * np.exp(-t_beat * 18.0) + 52.0) * t_beat) * np.exp(-t_beat / 0.11)
    pulse *= np.sin(math.pi * t_beat / 0.5) ** 0.35  # zero ends
    gain_beat = 0.32 if style != "war_pulse" else 0.48
    for bi in range(32):
        if style == "rattle" and bi % 2 == 1:
            continue
        s0 = bi * beat_len
        L[s0 : s0 + beat_len] += pulse * gain_beat
        R[s0 : s0 + beat_len] += pulse * gain_beat

    # Periodic FFT-filtered stereo atmosphere shimmer
    freqs = np.fft.rfftfreq(n, d=1.0 / SR)
    band = ((freqs >= 180.0) & (freqs <= 1600.0)).astype(np.float64) * (1.0 / np.maximum(freqs, 160.0) ** 0.5)
    for ch_arr in (L, R):
        ph = rng.uniform(0.0, math.tau, len(freqs))
        shimmer = np.fft.irfft(band * np.exp(1j * ph), n=n)
        shimmer /= max(float(np.std(shimmer)), 1e-6)
        ch_arr += shimmer * 0.11

    stereo = np.stack([L, R], axis=1)
    stereo -= np.mean(stereo, axis=0, keepdims=True)
    rms = math.sqrt(float(np.mean(stereo * stereo)))
    stereo *= (10.0 ** (target_rms_db / 20.0)) / max(rms, 1e-9)
    peak = float(np.max(np.abs(stereo)))
    if peak > MAX_PEAK:
        stereo *= MAX_PEAK / peak
    seam = float(np.max(np.abs(stereo[-1] - stereo[0])))
    seam_db = 20.0 * math.log10(max(seam, 1e-6))
    rms_db = 20.0 * math.log10(max(math.sqrt(float(np.mean(stereo ** 2))), 1e-6))
    assert seam_db <= -45.0, f"Music loop seam {seam_db:.2f} > -45 dB"
    return np.clip(stereo, -MAX_PEAK, MAX_PEAK).astype(np.float32), rms_db, 20.0 * math.log10(max(float(np.max(np.abs(stereo))), 1e-6)), seam_db


def _encode_ogg_batch(pairs: list[tuple[Path, Path]]) -> None:
    blender = _find_blender()
    pairs_lit = [(str(s), str(d)) for s, d in pairs]
    script = (
        "import aud\n"
        f"pairs = {pairs_lit!r}\n"
        "for src, dst in pairs:\n"
        "    s = aud.Sound.file(src)\n"
        "    s.write(dst, rate=44100, channels=2, format=aud.FORMAT_FLOAT32, "
        "container=aud.CONTAINER_OGG, codec=aud.CODEC_VORBIS, bitrate=128000)\n"
        "print('BLENDER_OGG_BATCH_OK', len(pairs))\n"
    )
    res = subprocess.run([blender, "-b", "--factory-startup", "--python-expr", script], capture_output=True, text=True)
    if res.returncode != 0 or "BLENDER_OGG_BATCH_OK" not in res.stdout:
        raise RuntimeError(f"Blender OGG batch failed ({res.returncode}):\n{res.stdout}\n{res.stderr}")


def _write_variant_groups_full(sfx_recs: list[dict]) -> None:
    vg_path = REPO_ROOT / "assets" / "audio" / "sfx" / "variant_groups.json"
    combined: dict = json.loads(vg_path.read_text(encoding="utf-8")) if vg_path.exists() else {}
    main_repo = Path(r"c:\Users\Typhoon v1\Desktop\christ-fallow")
    for prev_rel in (
        "captures/galleries/ga-wave8/audio/variant_groups_preview.json",
        "captures/galleries/ga-wave9/audio/variant_groups_o5_preview.json",
    ):
        for root_cand in (REPO_ROOT, main_repo):
            p = root_cand / prev_rel
            if p.exists():
                d = json.loads(p.read_text(encoding="utf-8"))
                for k, v in d.items():
                    if k not in combined:
                        combined[k] = v
                break

    for cue, cat, target_rms, gain_db, cooldown_s, desc in SFX_CUES:
        combined[cue] = {
            "category": "world_a7" if cat.startswith("Shrine") else "creature_a7",
            "description": desc,
            "target_rms_db": target_rms,
            "gain_db": max(-12.0, min(6.0, float(gain_db))),
            "pitch_jitter": [0.95, 1.05],
            "cooldown_s": cooldown_s,
            "variants": [
                f"captures/galleries/ga-wave10/audio/{cue}_a.wav",
                f"captures/galleries/ga-wave10/audio/{cue}_b.wav",
            ],
        }
    (OUT_DIR / "variant_groups_full_preview.json").write_text(json.dumps(combined, indent=2), encoding="utf-8")


def _render_waveform_sheet(sfx_recs: list[dict], music_recs: list[dict], signals: dict[str, np.ndarray]) -> None:
    W = 1600
    cols = 4
    sfx_rows = (len(sfx_recs) + cols - 1) // cols
    card_h = 148
    H = 128 + sfx_rows * (card_h + 12) + 190 + 46
    s, d, y_top = pau.make_sheet(
        W, H,
        "WAVE 10C · A7 SHRINE, CREATURE SFX (24 WAVs) & MUSIC BEDS (4 OGGs)",
        "12 World/Creature Cues x 2 Takes + 4 Seamless 16.0 s Stereo Ogg Vorbis Loops",
        "Mono 16-bit 44.1 kHz WAVs (Peak <= -1.0 dBFS) + 128 kbps Stereo OGG Loops (Seam <= -45 dB).",
    )
    gap = 16
    cw = (W - 56 - gap * (cols - 1)) // cols
    for idx, rec in enumerate(sfx_recs):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + gap)
        by = y_top + r * (card_h + 12)
        sub = f"RMS {rec['rms_db']} dB · Peak {rec['peak_dbfs']} dBFS · {rec['duration_s']} s"
        inner = pau.draw_card(d, (bx, by, bx + cw, by + card_h), rec["file"], sub, accent=False)
        d.rectangle(inner, fill=(18, 22, 19))
        mid = (inner[1] + inner[3]) // 2
        half_h = max(8, (inner[3] - inner[1]) // 2 - 4)
        sig = signals[rec["file"]]
        chunks = np.array_split(np.abs(sig), max(8, inner[2] - inner[0] - 8))
        col = (225, 183, 119) if rec["take"] == "a" else (142, 194, 152)
        for pi, ch in enumerate(chunks):
            h_px = int((float(np.max(ch)) if len(ch) else 0.0) * half_h)
            x = inner[0] + 4 + pi
            d.line([(x, mid - h_px), (x, mid + h_px)], fill=col, width=1)

    y_mus = y_top + sfx_rows * (card_h + 12) + 14
    for idx, rec in enumerate(music_recs):
        bx = 28 + idx * (cw + gap)
        sub = f"OGG {rec['bytes']/1024:.1f} KB · RMS {rec['rms_db']} dB · Seam {rec['seam_db']} dB"
        inner = pau.draw_card(d, (bx, y_mus, bx + cw, y_mus + 162), rec["file"], sub, accent=True)
        d.rectangle(inner, fill=(18, 22, 19))
        mid = (inner[1] + inner[3]) // 2
        half_h = max(8, (inner[3] - inner[1]) // 2 - 4)
        sig = signals[rec["file"]]
        chunks = np.array_split(np.abs(sig), max(8, inner[2] - inner[0] - 8))
        for pi, ch in enumerate(chunks):
            h_px = min(half_h, int((float(np.max(ch)) if len(ch) else 0.0) * half_h * 2.2))
            x = inner[0] + 4 + pi
            d.line([(x, mid - h_px), (x, mid + h_px)], fill=(122, 168, 198), width=1)

    pau.draw_footer(d, W, H, "Christ Fallow / Wave 10C World Audio — Staged Only (0 B in assets/)")
    pau.save_sheet(s, RAW_DIR / "ga_w10c_audio_waveforms.png")


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    RAW_DIR.mkdir(parents=True, exist_ok=True)
    sfx_recs = []
    music_recs = []
    signals: dict[str, np.ndarray] = {}

    for cue, cat, target_rms, _, _, _ in SFX_CUES:
        for t_idx, t_lbl in enumerate(("a", "b")):
            raw = _synth_sfx(cue, t_idx)
            sig, rms_db, peak_db = _finalize_mono(raw, target_rms)
            fn = f"{cue}_{t_lbl}.wav"
            sz_b = _write_wav(OUT_DIR / fn, sig)
            sfx_recs.append({
                "file": fn,
                "cue": cue,
                "take": t_lbl,
                "category": cat,
                "duration_s": round(len(sig) / SR, 3),
                "bytes": sz_b,
                "rms_db": round(rms_db, 2),
                "peak_dbfs": round(peak_db, 2),
            })
            signals[fn] = sig

    with tempfile.TemporaryDirectory() as td:
        pairs = []
        tmp_meta = []
        for idx, (fname, title, target_rms, root_hz, ratios, style) in enumerate(MUSIC_BEDS):
            st_sig, rms_db, peak_db, seam_db = _synth_music_loop(root_hz, ratios, style, target_rms, seed=9100 + idx)
            tmp_wav = Path(td) / f"tmp_{idx}.wav"
            pcm = np.clip(np.round(st_sig * 32767.0), -32767, 32767).astype("<i2")
            with wave.open(str(tmp_wav), "wb") as wf:
                wf.setnchannels(2)
                wf.setsampwidth(2)
                wf.setframerate(SR)
                wf.writeframes(pcm.tobytes())
            dst = OUT_DIR / fname
            pairs.append((tmp_wav, dst))
            signals[fname] = st_sig[:, 0]
            tmp_meta.append((fname, title, dst, rms_db, peak_db, seam_db))

        _encode_ogg_batch(pairs)
        for fname, title, dst, rms_db, peak_db, seam_db in tmp_meta:
            b = dst.stat().st_size
            assert b <= MAX_BYTES, f"{fname} exceeds 1.5 MB"
            music_recs.append({
                "file": fname,
                "title": title,
                "duration_s": 16.0,
                "bytes": b,
                "rms_db": round(rms_db, 2),
                "peak_dbfs": round(peak_db, 2),
                "seam_db": round(seam_db, 2),
            })

    _write_variant_groups_full(sfx_recs)
    (OUT_DIR / "w10c_audio_manifest.json").write_text(
        json.dumps({"pack": "Wave 10C A7 World Audio", "sfx": sfx_recs, "music": music_recs}, indent=2),
        encoding="utf-8",
    )
    _render_waveform_sheet(sfx_recs, music_recs, signals)
    print(f"WAVE 10C OK: {len(sfx_recs)} WAVs + {len(music_recs)} OGGs under {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
