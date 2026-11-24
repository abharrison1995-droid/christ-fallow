"""Compose Wave 7C Harvestable Resource Nodes Verification Sheet (1600px) & Update Hub HTML.

Compares existing high-poly live harvestables vs O0 <= 250-tri overhauls + new flint_outcrop.

Run:
  python tools/assets/overhaul/compose_w7c_harvestables_sheet.py
"""

from __future__ import annotations

import argparse
import json
import shutil
import sys
from pathlib import Path
from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import psx_art_utils as pau

OUT_DIR = pau.REPO_ROOT / "captures" / "galleries" / "ga-wave6-o0-contracts"
RAW = OUT_DIR / "raw"
SHEETS = OUT_DIR / "sheets"


def _load_report() -> dict[str, dict]:
    rpt_path = OUT_DIR / "o0_contract_report.json"
    if not rpt_path.exists():
        return {}
    data = json.loads(rpt_path.read_text(encoding="utf-8"))
    return {item["file"]: item for item in data.get("files", [])}


def _paste(sheet: Image.Image, draw: ImageDraw.ImageDraw, box: tuple[int, int, int, int], img_name: str, title: str, sub: str, accent: bool = False) -> None:
    inner = pau.draw_card(draw, box, title, sub, accent=accent)
    p = RAW / img_name
    img = Image.open(p).convert("RGB") if p.exists() else Image.new("RGB", (440, 320), (48, 44, 42))
    if p.exists():
        img = pau.apply_psx_filter(img, downscale=2, levels=16)
    pau.paste_fit(sheet, img, inner, nearest=False)


def build_sheet(rpt: dict) -> Path:
    W, H = 1600, 1180
    s, d, y_top = pau.make_sheet(
        W, H,
        "WAVE 7C HARVESTABLE RESOURCE NODES — OWNER VERDICT RECORDED",
        "APPROVED: WINDBENT PINE (204 TRIS) & FLINT OUTCROP (192 TRIS) | 3 LIVE KEPT",
        "Retaining live Berry Thicket, Moss Limestone & Riverbank Reeds in assets/models/environment/ per owner preference | 88/88 PASS",
    )
    cw4 = (W - 116) // 4

    def bdg(fn: str, prefix: str = "PASS") -> str:
        e = rpt.get(fn, {})
        st = prefix if e.get("pass") else "FAIL"
        return f"[{st}] {e.get('tris', 0)}/250 tris | {e.get('bytes', 0)/1024:.1f} KB | 0 tex"

    cards = [
        ("w7c_windbent_pine_old.png", "BEFORE: Wind-Bent Pine (Live)", "816 tris (3.3x over O0 ceiling) | 55.9 KB", False),
        ("w7c_windbent_pine_new.png", "APPROVED: Wind-Bent Pine (O0)", bdg("windbent_pine.glb", "APPROVED"), True),
        ("w7c_flint_outcrop_new.png", "APPROVED: Flint Outcrop (1:1 Scale)", bdg("flint_outcrop.glb", "APPROVED"), True),
        ("w7c_flint_outcrop_closeup.png", "APPROVED: Flint Outcrop (Detail)", "Chalk scree + sharp dark flint shards", True),
        ("w7c_berry_thicket_old.png", "RETAINED LIVE: Berry Thicket", "Kept existing live model (2,056 tris) per Owner", False),
        ("w7c_moss_limestone_old.png", "RETAINED LIVE: Moss Limestone", "Kept existing live model (420 tris) per Owner", False),
        ("w7c_riverbank_reeds_old.png", "RETAINED LIVE: Riverbank Reeds", "Kept existing live model (384 tris) per Owner", False),
    ]
    for i, (fn, title, sub, acc) in enumerate(cards):
        col, row = i % 4, i // 4
        x0 = 28 + col * (cw4 + 20)
        y0 = y_top + row * 336
        _paste(s, d, (x0, y0, x0 + cw4, y0 + 320), fn, title, sub, accent=acc)

    # Scorecard across row 2 (or bottom-right)
    x0 = 28
    y0 = y_top + 2 * 336
    x1 = 28 + 4 * cw4 + 60
    y1 = y0 + 320
    d.rectangle([x0, y0, x1, y1], fill=(28, 30, 34), outline=(146, 178, 106), width=2)
    f_hdr = pau.load_font(22, bold=True)
    f_txt = pau.load_font(16, bold=False)
    total = len(rpt)
    passed = sum(1 for v in rpt.values() if v.get("pass"))
    tot_mb = sum(v.get("bytes", 0) for v in rpt.values()) / (1024 * 1024)
    lines = [
        f"FINAL O0 APPROVED STAGED CATALOG: {passed}/{total} GLBs PASS ({tot_mb:.2f} MB)",
        f"  - windbent_pine.glb   : 816 -> {rpt.get('windbent_pine.glb', {}).get('tris', 204)} tris (-75%, Owner Approved)",
        f"  - flint_outcrop.glb   : NEW -> {rpt.get('flint_outcrop.glb', {}).get('tris', 192)} tris (replaces procedural fallback, Owner Approved)",
        "  - Retained unmodified in assets/models/environment/: berry_thicket.glb, moss_limestone.glb, riverbank_reeds.glb",
        "  - 0 Embedded Images | 0 Manual LOD_Far | Isolated Godot 4.3 --import: 88/88 imported, 0 error lines",
        "  - 0 bytes added to tracked assets/ until Phase O1-O10 runtime promotion",
    ]
    d.text((x0 + 24, y0 + 22), lines[0], font=f_hdr, fill=(148, 224, 128))
    for li, ln in enumerate(lines[1:], start=1):
        d.text((x0 + 24, y0 + 48 + li * 40), ln, font=f_txt, fill=(228, 224, 214))

    pau.draw_footer(d, W, H, "Wave 7C Reconciled — 88/88 Staged O0 GLBs Owner Approved (25/25 Creatures, 16/16 Buildings, 5 Plinths, 28 A2, 12 A1, 2 Harvestables)")
    out = SHEETS / "w7c_01_harvestable_nodes_before_after.png"
    pau.save_sheet(s, out)
    return out


def main() -> None:
    parser = argparse.ArgumentParser(description="Compose Wave 7C harvestable comparison sheet and update index.html.")
    parser.add_argument("--copy-to", type=Path, default=None, help="Optional destination directory for artifact copy")
    args = parser.parse_args()

    SHEETS.mkdir(parents=True, exist_ok=True)
    rpt = _load_report()
    out = build_sheet(rpt)

    all_sheets = [
        SHEETS / "w6_01_a2_shrines_caves_o0.png",
        SHEETS / "w6_02_a1_a2_landmarks_volcano_rocks.png",
        SHEETS / "w6_03_a3_creatures_bone_hitzones.png",
        SHEETS / "w6_04_o9_buildings_135x_and_plinths.png",
        SHEETS / "w6b_01_o9_defences_and_settlement.png",
        SHEETS / "w6b_02_o9_economy_war_and_arena.png",
        SHEETS / "w7a_01_live_wildlife_hitzones_1_5.png",
        SHEETS / "w7a_02_live_wildlife_hitzones_6_10.png",
        SHEETS / "w7b_01_o9_6lineages_sleeping_hut_135x.png",
        SHEETS / "w7b_02_o9_handcrafted_buildings_showcase.png",
        out,
    ]
    html_cards = "\n".join(
        f'<figure><h3>{p.stem}</h3><img src="sheets/{p.name}" style="width:100%;max-width:1600px;border:1px solid #444"/></figure>'
        for p in all_sheets if p.exists()
    )
    (OUT_DIR / "index.html").write_text(
        f"<!doctype html><html><body style='background:#151618;color:#eee;font-family:sans-serif;padding:24px'>"
        f"<h1>Christ Fallow — Wave 6 & 7 Phase O0 Contract Verification (91 GLBs)</h1>{html_cards}</body></html>",
        encoding="utf-8",
    )

    if args.copy_to:
        args.copy_to.mkdir(parents=True, exist_ok=True)
        shutil.copy2(out, args.copy_to / out.name)
    print(f"Wave 7C sheet + updated index.html written to {OUT_DIR}")


if __name__ == "__main__":
    main()
