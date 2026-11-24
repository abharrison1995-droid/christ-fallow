#!/usr/bin/env python3
"""Render the A7 runtime blockout set at 44100 Hz from the concept synth."""

from __future__ import annotations

import argparse
import json
import sys
import wave
from pathlib import Path

import numpy as np

_HERE = Path(__file__).resolve().parent
if str(_HERE) not in sys.path:
    sys.path.insert(0, str(_HERE))

import generate_a7_style_samples as s  # noqa: E402

s.SR = 44100

PEAK_CEILING = 0.891
TARGET_RMS_DB = {
    "ambience": -24.0,
    "lava": -22.0,
    "waterfall": -22.0,
    "breath": -24.0,
    "swing": -18.0,
    "impact": -16.0,
    "guard": -16.0,
    "parry": -16.0,
    "stinger": -18.0,
}
KINDS = ("blunt", "slash", "stab")
SURFACES = ("flesh", "hide", "plate")

SIMPLE_CUES = (
    ("amb_valley", "ambience", True, 20.0, "amb_valley_A.wav", "amb_valley_B.wav"),
    ("amb_forest", "ambience", True, 20.0, "amb_forest_A.wav", "amb_forest_B.wav"),
    ("swing_light", "swing", False, None, "swing_light_A.wav", "swing_light_B.wav"),
    ("swing_medium", "swing", False, None, "swing_medium_A.wav", "swing_medium_B.wav"),
    ("swing_heavy", "swing", False, None, "swing_heavy_A.wav", "swing_heavy_B.wav"),
    ("guard", "guard", False, None, "guard_A.wav", "guard_B.wav"),
    ("parry", "parry", False, None, "parry_A.wav", "parry_B.wav"),
    ("breath_exhausted", "breath", True, 4.0, "breath_exhausted_A.wav", "breath_exhausted_B.wav"),
    ("stinger_bone_shrine", "stinger", False, None, "stinger_bone_shrine_A.wav", "stinger_bone_shrine_B.wav"),
    ("stinger_ritual_site", "stinger", False, None, "stinger_ritual_site_A.wav", "stinger_ritual_site_B.wav"),
    ("lava", "lava", True, 10.0, "lava_A.wav", "lava_B.wav"),
    ("waterfall", "waterfall", True, 10.0, "waterfall_A.wav", "waterfall_B.wav"),
)


def _dbfs(v: float) -> float:
    return 20.0 * float(np.log10(max(float(v), 1e-12)))


def _seam_metrics(x: np.ndarray) -> tuple[float, float]:
    if len(x) < 2:
        return 0.0, 0.0
    d = np.abs(np.diff(x))
    med = float(np.median(d))
    wrap = float(abs(x[-1] - x[0]))
    return wrap, med


def _seam_ok(wrap: float, med: float) -> bool:
    return wrap <= 4.0 * med + 1e-4


def _force_seam(x: np.ndarray) -> np.ndarray:
    y = np.asarray(x, dtype=np.float64).copy()
    n = len(y)
    k = min(max(2, int(0.004 * s.SR)), n // 4)
    if k >= 2:
        ramp = 0.5 - 0.5 * np.cos(np.linspace(0.0, np.pi, k))
        y[:k] = y[:k] * ramp
        y[-k:] = y[-k:] * ramp[::-1]
    return y


def render_loop_checked(gen, seconds: float, seed: int) -> tuple[np.ndarray, bool]:
    length = int(seconds * s.SR)
    extra = int(1.5 * s.SR)
    rng = np.random.default_rng(seed)
    raw = np.asarray(gen(rng, length + extra), dtype=np.float64)
    x = s.seamless(raw, length, 1.5)
    forced = False
    for _ in range(3):
        wrap, med = _seam_metrics(x)
        if _seam_ok(wrap, med):
            return x, forced
        x = _force_seam(x)
        forced = True
    wrap, med = _seam_metrics(x)
    assert _seam_ok(wrap, med)
    return x, forced


def apply_shot_fades(x: np.ndarray) -> np.ndarray:
    y = np.asarray(x, dtype=np.float64).copy()
    n = len(y)
    if n > 4:
        a = min(int(0.003 * s.SR), n // 2)
        b = min(int(0.018 * s.SR), n // 2)
        if a:
            y[:a] = y[:a] * np.linspace(0.0, 1.0, a)
        if b:
            y[-b:] = y[-b:] * np.linspace(1.0, 0.0, b)
    return y


def scale_to_rms(x: np.ndarray, target_db: float) -> tuple[np.ndarray, float, float]:
    y = np.nan_to_num(np.asarray(x, dtype=np.float64), nan=0.0, posinf=0.0, neginf=0.0)
    rms = float(np.sqrt(np.mean(y * y))) if len(y) else 0.0
    target = 10.0 ** (target_db / 20.0)
    if rms > 1e-12:
        y = y * (target / rms)
    peak = float(np.max(np.abs(y))) if len(y) else 0.0
    if peak > PEAK_CEILING and peak > 1e-12:
        y = y * (PEAK_CEILING / peak)
    rms_final = float(np.sqrt(np.mean(y * y))) if len(y) else 0.0
    peak_final = float(np.max(np.abs(y))) if len(y) else 0.0
    return y, _dbfs(rms_final), _dbfs(peak_final)


def write_wav(path: Path, x: np.ndarray) -> None:
    pcm = np.clip(np.round(x * 32767.0), -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(s.SR)
        w.writeframes(pcm.tobytes())


def build_blockout_jobs(concept: dict) -> list[dict]:
    by_cue: dict[str, list[dict]] = {}

    for cue, family, loop, seconds, a_key, b_key in SIMPLE_CUES:
        by_cue[cue] = []
        for variant, key in (("a", a_key), ("b", b_key)):
            meta = concept[key]
            by_cue[cue].append({
                "cue": cue,
                "variant": variant,
                "family": family,
                "loop": loop,
                "seconds": seconds,
                "gen": meta["gen"],
                "title": meta["title"],
                "description": meta["description"],
            })

    for kind in KINDS:
        for surface in SURFACES:
            cue = f"impact_{kind}_{surface}"
            a_meta = concept[f"impact_{kind}_{surface}.wav"]
            if surface == "flesh":
                b_meta = concept[f"impact_{kind}_flesh_B.wav"]
                b_title = b_meta["title"]
                b_desc = b_meta["description"]
            else:
                b_title = f"{kind.capitalize()} Impact on {surface.capitalize()} (Heavy Room)"
                b_desc = f"The heavier style-B hit with a short room tail on {surface} armour."
            by_cue[cue] = [
                {
                    "cue": cue,
                    "variant": "a",
                    "family": "impact",
                    "loop": False,
                    "seconds": None,
                    "gen": lambda rng, k=kind, sf=surface: s.gen_impact(rng, k, sf, False),
                    "title": a_meta["title"],
                    "description": a_meta["description"],
                },
                {
                    "cue": cue,
                    "variant": "b",
                    "family": "impact",
                    "loop": False,
                    "seconds": None,
                    "gen": lambda rng, k=kind, sf=surface: s.gen_impact(rng, k, sf, True),
                    "title": b_title,
                    "description": b_desc,
                },
            ]

    order = ["amb_valley", "amb_forest", "swing_light", "swing_medium", "swing_heavy"]
    order += [f"impact_{k}_{sf}" for k in KINDS for sf in SURFACES]
    order += ["guard", "parry", "breath_exhausted", "stinger_bone_shrine",
              "stinger_ritual_site", "lava", "waterfall"]

    jobs: list[dict] = []
    for cue in order:
        jobs.extend(by_cue[cue])
    return jobs


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate the A7 runtime blockout audio set.")
    parser.add_argument("--out-dir", default=None, help="output directory for WAV files and manifests")
    args = parser.parse_args()

    repo_root = Path(__file__).resolve().parents[3]
    out_dir = (Path(args.out_dir).resolve() if args.out_dir
               else repo_root / "captures" / "galleries" / "a7_audio_blockout")
    out_dir.mkdir(parents=True, exist_ok=True)

    assert s.SR == 44100

    concept: dict[str, dict] = {}
    for job in s.build_jobs():
        concept[job[0]] = {
            "name": job[0],
            "family": job[1],
            "variant": job[2],
            "title": job[3],
            "description": job[4],
            "loop": job[5],
            "gen": job[6],
        }

    jobs = build_blockout_jobs(concept)
    entries: list[dict] = []
    groups: dict[str, dict[str, str]] = {}
    forced_seams: list[str] = []

    for index, job in enumerate(jobs):
        seed = 9000 + index * 17
        if job["loop"]:
            x, forced = render_loop_checked(job["gen"], job["seconds"], seed)
            if forced:
                forced_seams.append(f"{job['cue']}_{job['variant']}")
        else:
            rng = np.random.default_rng(seed)
            x = np.asarray(job["gen"](rng), dtype=np.float64)
            x = np.nan_to_num(x, nan=0.0, posinf=0.0, neginf=0.0)
            x = apply_shot_fades(x)

        x, rms_db, peak_db = scale_to_rms(x, TARGET_RMS_DB[job["family"]])

        if job["loop"]:
            wrap, med = _seam_metrics(x)
            assert _seam_ok(wrap, med), (
                f"loop seam failed for {job['cue']}_{job['variant']}: wrap={wrap} med={med}"
            )

        filename = f"{job['cue']}_{job['variant']}.wav"
        write_wav(out_dir / filename, x)
        seconds = round(len(x) / s.SR, 3)
        entries.append({
            "cue": job["cue"],
            "variant": job["variant"],
            "file": filename,
            "family": job["family"],
            "title": job["title"],
            "description": job["description"],
            "seconds": seconds,
            "loop": bool(job["loop"]),
            "rms_dbfs": round(rms_db, 2),
            "peak_dbfs": round(peak_db, 2),
        })
        groups.setdefault(job["cue"], {})[job["variant"]] = filename
        print(f"{filename} {seconds:.2f}s rms={rms_db:.2f} dBFS peak={peak_db:.2f} dBFS")

    assert len(entries) == 42

    (out_dir / "manifest.json").write_text(json.dumps(entries, indent=2) + "\n", encoding="utf-8")
    variant_groups = {cue: [g["a"], g["b"]] for cue, g in groups.items()}
    (out_dir / "variant_groups.json").write_text(
        json.dumps(variant_groups, indent=2) + "\n", encoding="utf-8"
    )
    print(f"A7 BLOCKOUT OK {len(entries)}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
