#!/usr/bin/env python3
"""Wave 8D — Extra Caveman Voice Cues & O0 Step 6-Compliant OGG Regional Ambience.

Stages under captures/galleries/ga-wave8/audio/ (0 B added to tracked assets/):
  - 10 new original 44,100 Hz 16-bit mono WAV voice takes (< 1.0 s, RMS -16.0 dBFS, peak <= -1.0 dBFS):
      voice_rally_a..c.wav  (3 squad-rally barks)
      voice_cheer_a..d.wav  (4 victory/level-up tribal cheers)
      voice_tired_a..c.wav  (3 exhaustion / Food-shortage groans)
  - variant_groups_preview.json (Contract Row 8 combining O13 + proposed Wave 8D cues)
  - 10 seamless 44,100 Hz stereo 128 kbps Ogg Vorbis loops (8 regional ambiences + lava + waterfall)
    encoded via Blender 4.5's native `aud` OGG Vorbis writer.
  - ga_w8d_waveforms.png + audio_manifest.json.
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
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(REPO_ROOT / "tools" / "assets" / "overhaul"))

import generate_caveman_voices as vgen  # noqa: E402
import generate_overhaul_audio_concepts as a7_w1  # noqa: E402
import generate_w3_regional_ambience as a7_w3  # noqa: E402
import psx_art_utils as pau  # noqa: E402

SAMPLE_RATE = 44100
OUT_DIR = REPO_ROOT / "captures" / "galleries" / "ga-wave8" / "audio"


def _synth_rally(seed: int, dur_s: float, f0_pair: tuple[float, float], form_kind: str) -> np.ndarray:
    """Synthesize a crisp affirmative squad-rally bark ('HAA!', 'OOG!', 'RAH!')."""
    rng = np.random.default_rng(seed)
    n = int(round(dur_s * SAMPLE_RATE))
    t = np.linspace(0.0, dur_s, n, endpoint=False)
    f0_hi, f0_end = f0_pair
    f0_curve = vgen._smoothstep_curve(t, [(0.0, f0_hi * 0.92), (0.18, f0_hi), (0.65, f0_hi * 0.96), (1.0, f0_end)])
    voicing = vgen._smoothstep_curve(t, [(0.0, 0.08), (0.06, 1.0), (0.55, 0.88), (0.85, 0.30), (1.0, 0.0)])
    asp = vgen._smoothstep_curve(t, [(0.0, 0.72), (0.10, 0.22), (1.0, 0.10)])
    if form_kind == "haa":
        f1 = vgen._smoothstep_curve(t, [(0.0, 560.0), (0.20, 760.0), (1.0, 700.0)])
        f2 = vgen._smoothstep_curve(t, [(0.0, 1280.0), (0.25, 1180.0), (1.0, 1140.0)])
    elif form_kind == "oog":
        f1 = vgen._smoothstep_curve(t, [(0.0, 360.0), (0.45, 340.0), (0.82, 230.0), (1.0, 220.0)])
        f2 = vgen._smoothstep_curve(t, [(0.0, 820.0), (0.45, 860.0), (0.82, 1460.0), (1.0, 1380.0)])
    else:  # "rah"
        f1 = vgen._smoothstep_curve(t, [(0.0, 480.0), (0.22, 740.0), (1.0, 680.0)])
        f2 = vgen._smoothstep_curve(t, [(0.0, 1080.0), (0.28, 1220.0), (1.0, 1150.0)])
    f3 = np.full(n, 2420.0)
    f4 = np.full(n, 3380.0)
    b1, b2, b3, b4 = np.full(n, 85.0), np.full(n, 115.0), np.full(n, 175.0), np.full(n, 240.0)
    src = vgen._glottal_source(rng, dur_s, f0_curve, voicing, asp, tilt=1.06, sub_mix=0.14)
    return vgen._cascade_4formants(src, f1, b1, f2, b2, f3, b3, f4, b4)


def _synth_cheer(seed: int, dur_s: float, mode: str) -> np.ndarray:
    """Synthesize a celebratory two-pulse or triumphant tribal cheer (< 1.0 s)."""
    rng = np.random.default_rng(seed)
    n = int(round(dur_s * SAMPLE_RATE))
    t = np.linspace(0.0, dur_s, n, endpoint=False)
    if mode in ("ugaboo", "boogaa"):
        f0_curve = vgen._smoothstep_curve(t, [
            (0.0, 136.0), (0.24, 152.0), (0.42, 132.0), (0.64, 178.0), (0.86, 166.0), (1.0, 142.0),
        ])
        voicing = vgen._smoothstep_curve(t, [
            (0.0, 0.08), (0.06, 0.85), (0.34, 0.72), (0.44, 0.16),
            (0.52, 0.96), (0.84, 0.80), (1.0, 0.0),
        ])
        asp = vgen._smoothstep_curve(t, [(0.0, 0.25), (0.46, 0.45), (0.62, 0.16), (1.0, 0.08)])
        f1 = vgen._smoothstep_curve(t, [
            (0.0, 330.0 if mode == "ugaboo" else 220.0), (0.14, 340.0), (0.44, 230.0), (0.58, 760.0), (1.0, 720.0),
        ])
        f2 = vgen._smoothstep_curve(t, [
            (0.0, 810.0 if mode == "ugaboo" else 620.0), (0.18, 840.0), (0.44, 1500.0), (0.58, 1200.0), (1.0, 1160.0),
        ])
        f3 = vgen._smoothstep_curve(t, [(0.0, 2240.0), (0.44, 1960.0), (0.62, 2500.0), (1.0, 2450.0)])
        f4 = np.full(n, 3380.0)
        b1, b2, b3, b4 = np.full(n, 85.0), np.full(n, 115.0), np.full(n, 175.0), np.full(n, 240.0)
        src = vgen._glottal_source(rng, dur_s, f0_curve, voicing, asp, tilt=1.08, sub_mix=0.12)
        vocal = vgen._cascade_4formants(src, f1, b1, f2, b2, f3, b3, f4, b4)
        burst = vgen._add_plosive_burst(rng, n, 0.46, 0.020, 1250.0, 1950.0, 0.46)
        return vocal + burst * 0.46
    else:
        # Triumphant rising war-whoop ("WOOO-AH!" / "HOOO-RA!")
        base = 128.0 if mode == "whoop" else 142.0
        f0_curve = vgen._smoothstep_curve(t, [(0.0, base), (0.35, base * 1.32), (0.68, base * 1.40), (1.0, base * 1.10)])
        voicing = vgen._smoothstep_curve(t, [(0.0, 0.06), (0.08, 0.92), (0.52, 0.85), (0.64, 0.98), (0.86, 0.72), (1.0, 0.0)])
        asp = vgen._smoothstep_curve(t, [(0.0, 0.35), (0.20, 0.14), (0.62, 0.30), (1.0, 0.10)])
        f1 = vgen._smoothstep_curve(t, [(0.0, 360.0), (0.42, 420.0), (0.62, 760.0), (1.0, 700.0)])
        f2 = vgen._smoothstep_curve(t, [(0.0, 820.0), (0.42, 900.0), (0.62, 1220.0), (1.0, 1160.0)])
        f3, f4 = np.full(n, 2420.0), np.full(n, 3380.0)
        b1, b2, b3, b4 = np.full(n, 85.0), np.full(n, 115.0), np.full(n, 175.0), np.full(n, 240.0)
        src = vgen._glottal_source(rng, dur_s, f0_curve, voicing, asp, tilt=1.05, sub_mix=0.11)
        return vgen._cascade_4formants(src, f1, b1, f2, b2, f3, b3, f4, b4)


def _synth_tired(seed: int, dur_s: float, f0_top: float) -> np.ndarray:
    """Synthesize a weary exhaled sigh / Food-shortage groan."""
    rng = np.random.default_rng(seed)
    n = int(round(dur_s * SAMPLE_RATE))
    t = np.linspace(0.0, dur_s, n, endpoint=False)
    f0_curve = vgen._smoothstep_curve(t, [(0.0, f0_top), (0.35, f0_top * 0.88), (1.0, f0_top * 0.68)])
    voicing = vgen._smoothstep_curve(t, [(0.0, 0.04), (0.12, 0.86), (0.55, 0.62), (0.85, 0.25), (1.0, 0.0)])
    asp = vgen._smoothstep_curve(t, [(0.0, 0.35), (0.18, 0.68), (0.65, 0.48), (1.0, 0.16)])
    f1 = vgen._smoothstep_curve(t, [(0.0, 520.0), (0.40, 480.0), (1.0, 420.0)])
    f2 = vgen._smoothstep_curve(t, [(0.0, 1140.0), (0.50, 1060.0), (1.0, 980.0)])
    f3, f4 = np.full(n, 2320.0), np.full(n, 3280.0)
    b1, b2, b3, b4 = np.full(n, 115.0), np.full(n, 140.0), np.full(n, 200.0), np.full(n, 270.0)
    src = vgen._glottal_source(rng, dur_s, f0_curve, voicing, asp, tilt=1.28, sub_mix=0.22, jitter_depth=0.022)
    return vgen._cascade_4formants(src, f1, b1, f2, b2, f3, b3, f4, b4)


def _scale_stereo_loop(left: list[float], right: list[float], target_db: float) -> tuple[np.ndarray, np.ndarray, float, float]:
    l_arr = np.asarray(left, dtype=np.float64)
    r_arr = np.asarray(right, dtype=np.float64)
    rms = math.sqrt(0.5 * (float(np.mean(l_arr * l_arr)) + float(np.mean(r_arr * r_arr))))
    target_lin = 10.0 ** (target_db / 20.0)
    if rms > 1e-12:
        gain = target_lin / rms
        l_arr *= gain
        r_arr *= gain
    pk = max(float(np.max(np.abs(l_arr))), float(np.max(np.abs(r_arr))))
    if pk > 0.891 and pk > 1e-12:
        s = 0.891 / pk
        l_arr *= s
        r_arr *= s
    rms_final = vgen._dbfs(math.sqrt(0.5 * (float(np.mean(l_arr * l_arr)) + float(np.mean(r_arr * r_arr)))))
    pk_final = vgen._dbfs(max(float(np.max(np.abs(l_arr))), float(np.max(np.abs(r_arr)))))
    return l_arr, r_arr, rms_final, pk_final


def _encode_wavs_to_ogg_via_blender(jobs: list[tuple[Path, Path]]) -> None:
    """Batch-encode stereo temp WAVs to 44,100 Hz Ogg Vorbis using Blender's bundled `aud` module."""
    blender = os.environ.get("BLENDER_EXE") or str(
        Path(os.environ.get("LOCALAPPDATA", "")) / "Blender" / "blender-4.5.16-windows-x64" / "blender.exe"
    )
    assert Path(blender).exists(), f"Blender executable not found: {blender}"
    payload = [[str(src), str(dst)] for src, dst in jobs]
    script = (
        "import aud, json, sys\n"
        f"pairs = json.loads({json.dumps(json.dumps(payload))})\n"
        "for src, dst in pairs:\n"
        "    s = aud.Sound.file(src)\n"
        "    s.write(dst, rate=44100, channels=2, format=aud.FORMAT_FLOAT32, "
        "container=aud.CONTAINER_OGG, codec=aud.CODEC_VORBIS, bitrate=128000)\n"
        "print('BLENDER_OGG_BATCH_OK', len(pairs))\n"
    )
    res = subprocess.run([blender, "-b", "--factory-startup", "--python-expr", script], capture_output=True, text=True)
    if res.returncode != 0 or "BLENDER_OGG_BATCH_OK" not in res.stdout:
        raise RuntimeError(f"Blender OGG batch failed ({res.returncode}):\n{res.stdout}\n{res.stderr}")


def _draw_w8d_waveforms(voice_recs: list[dict], loop_recs: list[dict]) -> Path:
    w, h = 1600, 1180
    sheet, draw, y0 = pau.make_sheet(
        w,
        h,
        "Gallery GA-Wave8D — Audio Additions",
        "Extra Caveman Voices (WAV) & Regional Ambience / Hazard Loops (OGG)",
        "10 new voice takes (< 1 s, mono 44.1 kHz) + 10 seamless 44.1 kHz stereo 128 kbps Ogg Vorbis loops (O0 Step 6 compliant).",
    )
    f_sec = pau.load_font(15, bold=True)
    f_lbl = pau.load_font(12, bold=True)
    f_sm = pau.load_font(11, bold=False)

    # Top half: 10 voice takes (2 rows x 5)
    draw.text((28, y0), "Proposed Caveman Voice Cues (voice_rally, voice_cheer, voice_tired)", fill=pau.TEXT_ACCENT, font=f_sec)
    y_cur = y0 + 24
    cols, gap, ch = 5, 12, 185
    cw = (w - 56 - gap * (cols - 1)) // cols
    for idx, rec in enumerate(voice_recs):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + gap)
        by = y_cur + r * (ch + 12)
        inner = pau.draw_card(draw, (bx, by, bx + cw, by + ch))
        ix0, iy0, ix1, iy1 = inner
        draw.text((ix0, iy0), rec["filename"], fill=pau.TEXT_PRIMARY, font=f_lbl)
        draw.text((ix0, iy0 + 16), f"{rec['seconds']:.2f}s | {rec['rms_dbfs']:.1f} dB", fill=pau.TEXT_ACCENT, font=f_sm)
        wy0, wy1 = iy0 + 36, iy1 - 18
        mid = (wy0 + wy1) // 2
        amp_h = max(10, (wy1 - wy0) // 2 - 3)
        draw.rectangle((ix0, wy0, ix1, wy1), fill=(18, 21, 20), outline=(48, 45, 38), width=1)
        samples = rec["samples"]
        bins = max(1, (ix1 - ix0) - 2)
        step = max(1, len(samples) // bins)
        col = (222, 174, 88) if rec["cue"] == "voice_rally" else ((118, 184, 152) if rec["cue"] == "voice_cheer" else (204, 134, 112))
        for px in range(bins):
            seg = samples[px * step : (px + 1) * step]
            if len(seg) == 0:
                continue
            bh = min(amp_h, max(1, int(round(float(np.max(np.abs(seg))) * amp_h))))
            draw.line((ix0 + 1 + px, mid - bh, ix0 + 1 + px, mid + bh), fill=col, width=1)
        draw.text((ix0, iy1 - 14), f"{rec['cue']} ({rec['bytes']/1024:.1f} KB)", fill=pau.TEXT_MUTED, font=f_sm)

    # Bottom half: 10 OGG loops (2 rows x 5)
    y_cur += 2 * (ch + 12) + 18
    draw.text((28, y_cur), "Crown Ridges 8 Regional Ambience & 2 Hazard Seamless Loops (.ogg)", fill=pau.TEXT_ACCENT, font=f_sec)
    y_cur += 24
    for idx, rec in enumerate(loop_recs):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + gap)
        by = y_cur + r * (ch + 12)
        inner = pau.draw_card(draw, (bx, by, bx + cw, by + ch))
        ix0, iy0, ix1, iy1 = inner
        draw.text((ix0, iy0), rec["filename"][:26], fill=pau.TEXT_PRIMARY, font=f_lbl)
        draw.text((ix0, iy0 + 16), f"{rec['seconds']:.1f}s | {rec['rms_dbfs']:.1f} dB", fill=pau.TEXT_ACCENT, font=f_sm)
        wy0, wy1 = iy0 + 36, iy1 - 18
        mid = (wy0 + wy1) // 2
        amp_h = max(10, (wy1 - wy0) // 2 - 3)
        draw.rectangle((ix0, wy0, ix1, wy1), fill=(18, 21, 20), outline=(48, 45, 38), width=1)
        samples = rec["samples"]
        bins = max(1, (ix1 - ix0) - 2)
        step = max(1, len(samples) // bins)
        col = (122, 168, 198) if rec["family"] == "ambience" else (218, 128, 72)
        for px in range(bins):
            seg = samples[px * step : (px + 1) * step]
            if len(seg) == 0:
                continue
            bh = min(amp_h, max(1, int(round(float(np.max(np.abs(seg))) * amp_h * 2.4))))
            draw.line((ix0 + 1 + px, mid - bh, ix0 + 1 + px, mid + bh), fill=col, width=1)
        draw.text((ix0, iy1 - 14), f"OGG {rec['bytes']/1024:.1f} KB", fill=pau.TEXT_MUTED, font=f_sm)

    pau.draw_footer(draw, w, h, "Christ Fallow / Wave 8D Audio / Generated via tools/audio/generate_w8_audio.py")
    return pau.save_sheet(sheet, OUT_DIR / "ga_w8d_waveforms.png")


def main() -> int:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    voice_specs = [
        ("voice_rally_a.wav", "voice_rally", 'Rally A — Sharp Bark ("HAA!")', "Crisp rallying acknowledgement on squad move orders.", lambda: _synth_rally(8401, 0.38, (158.0, 126.0), "haa")),
        ("voice_rally_b.wav", "voice_rally", 'Rally B — Deep Ready ("OOG!")', "Guttural chest-voice affirmative ready bark.", lambda: _synth_rally(8402, 0.42, (132.0, 108.0), "oog")),
        ("voice_rally_c.wav", "voice_rally", 'Rally C — Fierce Charge ("RAH!")', "Driven warband forward call.", lambda: _synth_rally(8403, 0.48, (166.0, 134.0), "rah")),
        ("voice_cheer_a.wav", "voice_cheer", 'Cheer A — Tribal ("UGA-BOO!")', "Upbeat two-syllable victory/level-up cheer.", lambda: _synth_cheer(8411, 0.74, "ugaboo")),
        ("voice_cheer_b.wav", "voice_cheer", 'Cheer B — Boisterous ("BOO-GAA!")', "Rising hearty celebratory cry.", lambda: _synth_cheer(8412, 0.80, "boogaa")),
        ("voice_cheer_c.wav", "voice_cheer", 'Cheer C — War Whoop ("WOOO-AH!")', "Rising celebratory whoop for Arena wins.", lambda: _synth_cheer(8413, 0.86, "whoop")),
        ("voice_cheer_d.wav", "voice_cheer", 'Cheer D — Bright Rally Cry ("HOOO-RA!")', "Higher triumphant shout.", lambda: _synth_cheer(8414, 0.70, "hoora")),
        ("voice_tired_a.wav", "voice_tired", "Tired A — Heavy Exhaled Sigh", "Low weary exhale on exhaustion or Food shortage.", lambda: _synth_tired(8421, 0.54, 118.0)),
        ("voice_tired_b.wav", "voice_tired", "Tired B — Sagging Groan", "Longer descending tired murmur.", lambda: _synth_tired(8422, 0.64, 108.0)),
        ("voice_tired_c.wav", "voice_tired", "Tired C — Breathless Grunt", "Shorter winded exhale.", lambda: _synth_tired(8423, 0.48, 128.0)),
    ]

    voice_recs: list[dict] = []
    cue_rms: dict[str, list[float]] = {}
    cue_files: dict[str, list[str]] = {}
    for fname, cue, title, desc, fn in voice_specs:
        mastered, rms_db, peak_db = vgen._master_voice(fn())
        out_p = OUT_DIR / fname
        vgen._write_wav_mono(out_p, mastered)
        dur = len(mastered) / SAMPLE_RATE
        sz = out_p.stat().st_size
        assert 0.15 < dur < 1.0, f"Voice duration out of bounds: {fname} {dur}"
        assert peak_db <= -0.95, f"Voice peak > -1 dBFS: {fname} {peak_db}"
        voice_recs.append({
            "id": fname.replace(".wav", ""),
            "filename": fname,
            "cue": cue,
            "title": title,
            "description": desc,
            "seconds": round(dur, 3),
            "rms_dbfs": round(rms_db, 2),
            "peak_dbfs": round(peak_db, 2),
            "bytes": sz,
            "samples": mastered,
        })
        cue_rms.setdefault(cue, []).append(rms_db)
        cue_files.setdefault(cue, []).append(fname)

    # Preview manifest combining existing O13 cues + Wave 8D proposed cues
    base_manifest = json.loads((REPO_ROOT / "assets" / "audio" / "sfx" / "variant_groups.json").read_text(encoding="utf-8"))
    for cue, files in cue_files.items():
        mean_rms = sum(cue_rms[cue]) / len(cue_rms[cue])
        gain_db = 0.0 if abs(-16.0 - mean_rms) <= 0.6 else round(max(-12.0, min(6.0, -16.0 - mean_rms)), 2)
        base_manifest[cue] = {"variants": files, "gain_db": gain_db}
    (OUT_DIR / "variant_groups_preview.json").write_text(json.dumps(base_manifest, indent=2) + "\n", encoding="utf-8")

    # 10 seamless OGG loops
    loop_specs = [
        ("ambience_awakening_valley.ogg", "ambience", "Awakening Valley Ambience", a7_w1.gen_ambience_temperate_valley, 8501, -24.0),
        ("ambience_sunbough_forest.ogg", "ambience", "Sunbough Forest Ambience", a7_w1.gen_ambience_dense_forest, 8502, -24.0),
        ("ambience_reedwater_shore.ogg", "ambience", "Reedwater Shore Ambience", a7_w3.gen_lakeshore, 8503, -24.0),
        ("ambience_earthroot_highlands.ogg", "ambience", "Earthroot Highlands Ambience", a7_w3.gen_highland_ridges, 8504, -24.0),
        ("ambience_embercrest_badlands.ogg", "ambience", "Embercrest Badlands Ambience", a7_w3.gen_volcanic_badlands, 8505, -24.0),
        ("ambience_splitstone_canyon.ogg", "ambience", "Splitstone Canyon Ambience", a7_w3.gen_canyonlands, 8506, -24.0),
        ("ambience_crown_peaks.ogg", "ambience", "Crown Peaks Ambience", a7_w3.gen_central_mountains, 8507, -24.0),
        ("ambience_siltfen_marsh.ogg", "ambience", "Siltfen Marsh Ambience", a7_w3.gen_marsh_basin, 8508, -24.0),
        ("hazard_lava_hiss.ogg", "hazard", "Lava Caldera Hiss Loop", a7_w1.gen_lava_hiss_loop, 8509, -22.0),
        ("hazard_waterfall_roar.ogg", "hazard", "Waterfall Cascade Loop", a7_w1.gen_waterfall_loop, 8510, -22.0),
    ]

    loop_recs: list[dict] = []
    with tempfile.TemporaryDirectory() as td:
        tmp_dir = Path(td)
        encode_jobs: list[tuple[Path, Path]] = []
        for ogg_name, fam, title, fn, seed, target_db in loop_specs:
            l_raw, r_raw = fn(seed)
            l_arr, r_arr, rms_db, peak_db = _scale_stereo_loop(l_raw, r_raw, target_db)
            tmp_wav = tmp_dir / ogg_name.replace(".ogg", ".wav")
            n = len(l_arr)
            interleaved = np.empty(n * 2, dtype="<i2")
            interleaved[0::2] = np.clip(np.round(l_arr * 32767.0), -32768, 32767).astype("<i2")
            interleaved[1::2] = np.clip(np.round(r_arr * 32767.0), -32768, 32767).astype("<i2")
            with wave.open(str(tmp_wav), "wb") as wf:
                wf.setnchannels(2)
                wf.setsampwidth(2)
                wf.setframerate(SAMPLE_RATE)
                wf.writeframes(interleaved.tobytes())
            dst_ogg = OUT_DIR / ogg_name
            encode_jobs.append((tmp_wav, dst_ogg))
            loop_recs.append({
                "id": ogg_name.replace(".ogg", ""),
                "filename": ogg_name,
                "family": fam,
                "title": title,
                "seconds": round(n / SAMPLE_RATE, 2),
                "rms_dbfs": round(rms_db, 2),
                "peak_dbfs": round(peak_db, 2),
                "samples": l_arr,
            })

        _encode_wavs_to_ogg_via_blender(encode_jobs)

    for rec in loop_recs:
        p = OUT_DIR / rec["filename"]
        assert p.exists() and p.read_bytes()[:4] == b"OggS", f"Invalid OGG header: {p}"
        sz = p.stat().st_size
        assert 10_000 < sz < 300_000, f"Unexpected OGG size {sz}: {p}"
        rec["bytes"] = sz

    _draw_w8d_waveforms(voice_recs, loop_recs)

    manifest = {
        "voices": [{k: v for k, v in r.items() if k != "samples"} for r in voice_recs],
        "loops": [{k: v for k, v in r.items() if k != "samples"} for r in loop_recs],
    }
    (OUT_DIR / "audio_manifest.json").write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")

    total_kb = (sum(r["bytes"] for r in voice_recs) + sum(r["bytes"] for r in loop_recs)) / 1024.0
    print(f"WAVE 8D OK: {len(voice_recs)} WAVs + {len(loop_recs)} OGGs ({total_kb:.1f} KB total) in {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
