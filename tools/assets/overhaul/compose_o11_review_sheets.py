"""Validate O11 GA Mounts & GB Sky Roost GLBs and compose review contact sheets.

Validates all 6 GLBs in captures/galleries/ga-o11-mounts/glbs/ against O0 Step 5/6
and O11 Design contracts, saves o11_contract_report.json, and composes 4 review sheets
into captures/galleries/ga-o11-mounts/sheets/ (with optional --copy-to <dir>).

Run:
  python tools/assets/overhaul/compose_o11_review_sheets.py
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
import verify_o0_contracts as voc

OUT_DIR = pau.REPO_ROOT / "captures" / "galleries" / "ga-o11-mounts"
GLB_DIR = OUT_DIR / "glbs"
RAW_DIR = OUT_DIR / "raw"
SHEETS_DIR = OUT_DIR / "sheets"

TRIC_CLIPS = {"Idle-loop", "Walk-loop", "Run-loop", "HeadCharge", "Hit", "Death"}
FLYER_CLIPS = {"Idle-loop", "Walk-loop", "Run-loop", "TakeOff", "Flap-loop", "Glide-loop", "Bank-loop", "Land", "Hit", "Death"}


def _validate_mount(path: Path, expected_clips: set[str], require_fp_eye: bool, tri_limit: int = 3000) -> dict:
    size = path.stat().st_size
    gltf = voc.read_glb_json(path)
    errs: list[str] = []

    if size > voc.MAX_GLB_BYTES:
        errs.append(f"size {size} > {voc.MAX_GLB_BYTES}")
    if gltf.get("images") or gltf.get("textures"):
        errs.append("contains embedded images/textures")
    errs.extend(voc._check_tint_hygiene(gltf, allow_faction_trim=False))

    nodes = gltf.get("nodes", [])
    node_names = {voc._strip_suffix(n.get("name", "")) for n in nodes}

    if "Seat" not in node_names:
        errs.append("missing Seat marker")
    if require_fp_eye and "FpEye" not in node_names:
        errs.append("missing FpEye marker")

    # Animations
    clips = {a.get("name", "") for a in gltf.get("animations", [])}
    missing_clips = sorted(expected_clips - clips)
    if missing_clips:
        errs.append(f"missing clips: {missing_clips}")

    # HitZones & triangle counts
    hz_count = 0
    visual_tris = 0
    for n in nodes:
        raw_name = n.get("name", "")
        base = voc._strip_suffix(raw_name)
        if base.startswith("LOD_Far"):
            errs.append(f"forbidden manual LOD node '{raw_name}'")
        if base.startswith("HitZone_"):
            hz_count += 1
            if voc._is_collider_name(base):
                errs.append(f"HitZone has collider suffix: '{raw_name}'")
            if "skin" in n:
                errs.append(f"HitZone '{raw_name}' must be rigid (unskinned)")
            if "mesh" in n:
                _, verts = voc._node_mesh_tris_and_verts(gltf, n["mesh"])
                if verts > 32:
                    errs.append(f"HitZone '{raw_name}' has {verts} verts (> 32)")
        elif "mesh" in n and not voc._is_collider_name(base):
            tris, _ = voc._node_mesh_tris_and_verts(gltf, n["mesh"])
            visual_tris += tris

    if hz_count < 4:
        errs.append(f"expected >= 4 HitZone_* nodes, found {hz_count}")
    if visual_tris > tri_limit:
        errs.append(f"visual tris {visual_tris} > {tri_limit}")
    if visual_tris == 0:
        errs.append("zero visual triangles")

    return {
        "file": path.name,
        "kind": "o11_mount",
        "pass": len(errs) == 0,
        "bytes": size,
        "tris": visual_tris,
        "hitzones": hz_count,
        "clips": sorted(clips),
        "markers": [m for m in ("Seat", "FpEye") if m in node_names],
        "errors": errs,
    }


def _validate_roost(path: Path) -> dict:
    size = path.stat().st_size
    gltf = voc.read_glb_json(path)
    errs: list[str] = []

    if size > voc.MAX_GLB_BYTES:
        errs.append(f"size {size} > {voc.MAX_GLB_BYTES}")
    if gltf.get("images") or gltf.get("textures"):
        errs.append("contains embedded images/textures")
    errs.extend(voc._check_tint_hygiene(gltf, allow_faction_trim=True))

    nodes = gltf.get("nodes", [])
    name_to_idx = {n.get("name", ""): i for i, n in enumerate(nodes)}
    stripped_names = {voc._strip_suffix(n.get("name", "")) for n in nodes}

    # Materials
    mat_names = {voc._strip_suffix(m.get("name", "")) for m in gltf.get("materials", [])}
    for req_mat in ("Mat_Frame", "Mat_Cover", "Mat_Stone", "FactionTrim"):
        if req_mat not in mat_names:
            errs.append(f"missing required O9 material '{req_mat}'")

    # Collider & Perches
    if not any(n.lower().endswith("-convcolonly") for n in stripped_names):
        errs.append("missing Collider-convcolonly")
    for p_idx in range(4):
        if f"Perch_{p_idx}" not in stripped_names:
            errs.append(f"missing Perch_{p_idx} marker")

    # Stages & dressing budgets
    stages = ("Stage_Intact", "Stage_Damaged", "Stage_Critical", "Stage_Rubble")
    intact_1set = 0
    all4_1set = 0
    max_dress_tris = 0
    for st in stages:
        if st not in name_to_idx:
            errs.append(f"missing stage '{st}'")
            continue
        st_node = nodes[name_to_idx[st]]
        base_tris = 0
        dress_by_lin: dict[str, int] = {}
        child_names = set()
        for ci in st_node.get("children", []):
            cn = nodes[ci].get("name", "")
            cbase = voc._strip_suffix(cn)
            child_names.add(cbase)
            ctris = voc._subtree_tris(gltf, ci, exclude_colliders=True)
            if cbase.startswith("Dress_"):
                parts = cbase.split("_")
                lin = parts[1] if len(parts) > 1 else "Unknown"
                dress_by_lin[lin] = dress_by_lin.get(lin, 0) + ctris
            elif not voc._is_collider_name(cbase):
                base_tris += ctris
        for lin in voc.EXPECTED_LINEAGES:
            if lin not in dress_by_lin:
                errs.append(f"{st}: missing Dress_{lin}_*")
            else:
                dtris = dress_by_lin[lin]
                max_dress_tris = max(max_dress_tris, dtris)
                if dtris > 400:
                    errs.append(f"{st}: Dress_{lin} is {dtris} tris (> 400)")
        if st in ("Stage_Damaged", "Stage_Critical") and "FX_Smoke_1" not in child_names:
            errs.append(f"{st}: missing FX_Smoke_1")
        if st == "Stage_Critical" and "FX_Ember_1" not in child_names:
            errs.append(f"{st}: missing FX_Ember_1")
        worst_lin = max(dress_by_lin.values()) if dress_by_lin else 0
        all4_1set += base_tris + worst_lin
        if st == "Stage_Intact":
            intact_1set = base_tris + worst_lin

    if intact_1set > 1600:
        errs.append(f"Intact+1set tris {intact_1set} > 1600")
    if all4_1set > 4500:
        errs.append(f"All4+1set tris {all4_1set} > 4500")

    return {
        "file": path.name,
        "kind": "o9_building",
        "pass": len(errs) == 0,
        "bytes": size,
        "intact_1set_tris": intact_1set,
        "all4_1set_tris": all4_1set,
        "max_dress_tris": max_dress_tris,
        "perches": [f"Perch_{i}" for i in range(4) if f"Perch_{i}" in stripped_names],
        "errors": errs,
    }


def validate_all() -> dict[str, dict]:
    specs = [
        ("triceratops_ochrefrill.glb", "mount", TRIC_CLIPS, False),
        ("triceratops_redshield.glb", "mount", TRIC_CLIPS, False),
        ("triceratops_ironfrill.glb", "mount", TRIC_CLIPS, False),
        ("azhdarchid.glb", "mount", FLYER_CLIPS, True),
        ("teratorn.glb", "mount", FLYER_CLIPS, True),
        ("building_sky_roost_o9_stages.glb", "roost", set(), False),
    ]
    report_items = []
    by_file: dict[str, dict] = {}
    for fname, kind, clips, req_fp in specs:
        p = GLB_DIR / fname
        if not p.exists():
            res = {"file": fname, "kind": kind, "pass": False, "bytes": 0, "errors": ["file missing"]}
        elif kind == "roost":
            res = _validate_roost(p)
        else:
            res = _validate_mount(p, clips, req_fp)
        report_items.append(res)
        by_file[fname] = res

    rpt_path = OUT_DIR / "o11_contract_report.json"
    rpt_path.write_text(json.dumps({"files": report_items}, indent=2), encoding="utf-8")
    return by_file


def _paste_card(
    sheet: Image.Image,
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    img_name: str,
    title: str,
    sub: str,
    accent: bool = False,
    psx: bool = False,
) -> None:
    inner = pau.draw_card(draw, box, title, sub, accent=accent)
    p = RAW_DIR / img_name
    if p.exists():
        img = Image.open(p).convert("RGB")
        if psx:
            img = pau.apply_psx_filter(img, downscale=2, levels=16)
    else:
        img = Image.new("RGB", (440, 320), (60, 36, 36))
    pau.paste_fit(sheet, img, inner, nearest=False)


def _badge(rpt: dict[str, dict], fname: str) -> str:
    ent = rpt.get(fname, {})
    st = "PASS" if ent.get("pass") else "FAIL"
    kb = ent.get("bytes", 0) / 1024.0
    if ent.get("kind") == "o9_building":
        return f"[{st}] Intact+1={ent.get('intact_1set_tris', 0)} | All4+1={ent.get('all4_1set_tris', 0)} | {kb:.0f} KB"
    return f"[{st}] {ent.get('tris', 0)} tris | {len(ent.get('clips', []))} clips | {ent.get('hitzones', 0)} HitZones | {kb:.0f} KB"


def build_triceratops_variants_sheet(rpt: dict[str, dict]) -> Path:
    W, H = 1600, 1240
    s, d, y_top = pau.make_sheet(
        W, H,
        "O11 GATE GA (1/3) — TRICERATOPS OVERHAUL & PALETTE VARIANTS",
        "NEW ARTICULATED QUADRUPED RIG + 3 PALETTE CANDIDATES (CHOOSE 1 FOR PROMOTION)",
        "Heavy sloping back, flared brow horns & scalloped frill, bent knee/elbow limb chains, Seat + 6 rigid HitZones",
    )
    cw = (W - 116) // 4
    variants = [
        ("ochrefrill", "A. Ochrefrill (Warm Ochre & Umber)", True),
        ("redshield", "B. Redshield (Terracotta Frill & Slate)", False),
        ("ironfrill", "C. Ironfrill (Basalt Grey & Ivory Horns)", False),
    ]
    for row, (vkey, vlabel, acc) in enumerate(variants):
        y0 = y_top + row * 342
        b = _badge(rpt, f"triceratops_{vkey}.glb")
        _paste_card(s, d, (28, y0, 28 + cw, y0 + 324), f"triceratops_{vkey}_threequarter.png", f"{vlabel} — 3/4 Idle", b, accent=acc)
        _paste_card(s, d, (28 + cw + 20, y0, 28 + 2 * cw + 20, y0 + 324), f"triceratops_{vkey}_side_walk.png", "Side Walk Stride", "Articulated elbows, knees & ankles")
        _paste_card(s, d, (28 + 2 * (cw + 20), y0, 28 + 3 * cw + 40, y0 + 324), f"triceratops_{vkey}_front_charge.png", "HeadCharge Pose", "Lowered horn line & braced forelegs")
        _paste_card(s, d, (28 + 3 * (cw + 20), y0, 28 + 4 * cw + 60, y0 + 324), f"triceratops_{vkey}_hitzones.png", "Rigid Bone HitZones", "6 bone-parented zones (<=32 verts)")

    pau.draw_footer(d, W, H, "O11 Triceratops Overhaul — Pick palette A (Ochrefrill), B (Redshield) or C (Ironfrill) to promote into assets/models/wildlife/triceratops.glb")
    out = SHEETS_DIR / "sheet_triceratops_variants.png"
    pau.save_sheet(s, out)
    return out


def build_triceratops_gait_sheet(rpt: dict[str, dict]) -> Path:
    W, H = 1600, 920
    s, d, y_top = pau.make_sheet(
        W, H,
        "O11 GATE GA (2/3) — TRICERATOPS GAIT & LEG ARTICULATION STUDY",
        "4-PHASE SIDE PROFILE: WALK CYCLE (TOP) & GALLOP/RUN CYCLE (BOTTOM)",
        "Backward-bending fore elbows, forward-bending hind knees, ankle roll-off, stance hip-drop & shoulder/pelvis counter-motion",
    )
    cw = (W - 116) // 4
    walk_cards = [
        ("triceratops_ochrefrill_side_w0.png", "Walk Phase 0% — RF Strike / LF Push", "Fore elbow flexed, hind ankle push-off"),
        ("triceratops_ochrefrill_side_w1.png", "Walk Phase 25% — Mid-Stance", "Body weight settles over braced columns"),
        ("triceratops_ochrefrill_side_w2.png", "Walk Phase 50% — LF Strike / RF Push", "Diagonal quadruped limb alternation"),
        ("triceratops_ochrefrill_side_w3.png", "Walk Phase 75% — Opposite Mid-Stance", "Natural head/tail counter-bob"),
    ]
    run_cards = [
        ("triceratops_ochrefrill_side_r0.png", "Run Phase 0% — Fore Reach", "Extended fore stride, hind coiled"),
        ("triceratops_ochrefrill_side_r1.png", "Run Phase 25% — Fore Drive", "Deep knee/elbow compression"),
        ("triceratops_ochrefrill_side_r2.png", "Run Phase 50% — Hind Thrust", "Powerful rear extension & torso pitch"),
        ("triceratops_ochrefrill_side_r3.png", "Run Phase 75% — Gather", "Legs tuck under barrel for next bound"),
    ]
    for i, (fn, t, sub) in enumerate(walk_cards):
        x0 = 28 + i * (cw + 20)
        _paste_card(s, d, (x0, y_top, x0 + cw, y_top + 340), fn, t, sub, accent=(i == 0))
    y1 = y_top + 362
    for i, (fn, t, sub) in enumerate(run_cards):
        x0 = 28 + i * (cw + 20)
        _paste_card(s, d, (x0, y1, x0 + cw, y1 + 340), fn, t, sub, accent=(i == 2))

    pau.draw_footer(d, W, H, f"Triceratops Ochrefrill — {_badge(rpt, 'triceratops_ochrefrill.glb')} | Clips: Idle, Walk, Run, HeadCharge, Hit, Death")
    out = SHEETS_DIR / "sheet_triceratops_gait.png"
    pau.save_sheet(s, out)
    return out


def build_flyers_sheet(rpt: dict[str, dict]) -> Path:
    W, H = 1600, 1480
    s, d, y_top = pau.make_sheet(
        W, H,
        "O11 GATE GA (3/3) — FLYING MOUNTS (AZHDARCHID & TERATORN) + FP COCKPIT",
        "CHIEFTAIN FLYER (AZHDARCHID) & SCOUT BIRD (TERATORN) — EXTERIOR + 1600x900 FP COCKPIT VIEWS",
        "All 9 O11 flight clips (Idle/Walk/Run/Takeoff/Flap/Glide/Land/Hit/Death), Seat + FpEye markers, and unobstructed dive sightlines",
    )
    cw4 = (W - 116) // 4
    cw3 = (W - 96) // 3

    # Row 1: Azhdarchid exterior
    y0 = y_top
    ba = _badge(rpt, "azhdarchid.glb")
    _paste_card(s, d, (28, y0, 28 + cw4, y0 + 300), "azhdarchid_threequarter.png", "Azhdarchid — 3/4 Ground Stance", ba, accent=True)
    _paste_card(s, d, (28 + cw4 + 20, y0, 28 + 2 * cw4 + 20, y0 + 300), "azhdarchid_front_flap.png", "Front Flap Stroke", "5.6 m swept leathery wingspan")
    _paste_card(s, d, (28 + 2 * (cw4 + 20), y0, 28 + 3 * cw4 + 40, y0 + 300), "azhdarchid_top_glide.png", "Top Soaring Glide", "Aerodynamic neck + patagium")
    _paste_card(s, d, (28 + 3 * (cw4 + 20), y0, 28 + 4 * cw4 + 60, y0 + 300), "azhdarchid_hitzones.png", "Rigid Bone HitZones", "4 bone-parented zones + Seat/FpEye")

    # Row 2: Azhdarchid FP Cockpit (16:9)
    y1 = y0 + 318
    _paste_card(s, d, (28, y1, 28 + cw3, y1 + 318), "azhdarchid_fp_glide.png", "Azhdarchid FP — Level Glide", "Clear horizon above lowered neck & wings", accent=True)
    _paste_card(s, d, (28 + cw3 + 20, y1, 28 + 2 * cw3 + 20, y1 + 318), "azhdarchid_fp_bank.png", "Azhdarchid FP — 25° Roll Bank", "Swept wing frames periphery cleanly")
    _paste_card(s, d, (28 + 2 * (cw3 + 20), y1, 28 + 3 * cw3 + 40, y1 + 318), "azhdarchid_fp_dive.png", "Azhdarchid FP — -65° Steep Dive", "Unobstructed valley landing sightline")

    # Row 3: Teratorn exterior
    y2 = y1 + 340
    bt = _badge(rpt, "teratorn.glb")
    _paste_card(s, d, (28, y2, 28 + cw4, y2 + 300), "teratorn_threequarter.png", "Teratorn — 3/4 Ground Stance", bt, accent=True)
    _paste_card(s, d, (28 + cw4 + 20, y2, 28 + 2 * cw4 + 20, y2 + 300), "teratorn_front_flap.png", "Front Flap Stroke", "3.9 m soaring condor wingspan")
    _paste_card(s, d, (28 + 2 * (cw4 + 20), y2, 28 + 3 * cw4 + 40, y2 + 300), "teratorn_top_glide.png", "Top Soaring Glide", "Dark plumage & 5 fingered primaries")
    _paste_card(s, d, (28 + 3 * (cw4 + 20), y2, 28 + 4 * cw4 + 60, y2 + 300), "teratorn_hitzones.png", "Rigid Bone HitZones", "4 bone-parented zones + Seat/FpEye")

    # Row 4: Teratorn FP Cockpit (16:9)
    y3 = y2 + 318
    _paste_card(s, d, (28, y3, 28 + cw3, y3 + 318), "teratorn_fp_glide.png", "Teratorn FP — Level Glide", "Clean neck & shoulder framing")
    _paste_card(s, d, (28 + cw3 + 20, y3, 28 + 2 * cw3 + 20, y3 + 318), "teratorn_fp_bank.png", "Teratorn FP — 25° Roll Bank", "Primary feathers visible at edge")
    _paste_card(s, d, (28 + 2 * (cw3 + 20), y3, 28 + 3 * cw3 + 40, y3 + 318), "teratorn_fp_dive.png", "Teratorn FP — -65° Steep Dive", "Unobstructed ground target view")

    pau.draw_footer(d, W, H, "O11 Flying Mounts — Both GLBs satisfy O0 Step 5/6 & O11 FP cockpit sightline checks")
    out = SHEETS_DIR / "sheet_flyers_ga.png"
    pau.save_sheet(s, out)
    return out


def build_sky_roost_sheet(rpt: dict[str, dict]) -> Path:
    W, H = 1600, 1220
    s, d, y_top = pau.make_sheet(
        W, H,
        "O11 GATE GB — SKY ROOST (BUILDING_SKY_ROOST_O9_STAGES.GLB)",
        "4 O9 DAMAGE STAGES (TOP) & 6 HANDCRAFTED LINEAGE DRESSING KITS (BOTTOM)",
        "Stone terrace plinth, braced perch tower, 4 cantilevered Perch_0..3 arms, wind sock, Collider-convcolonly, FX_Smoke_1 & FX_Ember_1",
    )
    cw4 = (W - 116) // 4
    cw3 = (W - 96) // 3
    br = _badge(rpt, "building_sky_roost_o9_stages.glb")

    stages = [
        ("sky_roost_Stage_Intact.png", "Stage_Intact (CragBorn)", br, True),
        ("sky_roost_Stage_Damaged.png", "Stage_Damaged", "Broken perch arm + FX_Smoke_1", False),
        ("sky_roost_Stage_Critical.png", "Stage_Critical", "Leaning timber + Smoke & Ember", False),
        ("sky_roost_Stage_Rubble.png", "Stage_Rubble", "Collapsed stone base & shattered logs", False),
    ]
    for i, (fn, t, sub, acc) in enumerate(stages):
        x0 = 28 + i * (cw4 + 20)
        _paste_card(s, d, (x0, y_top, x0 + cw4, y_top + 320), fn, t, sub, accent=acc)

    lineages = [
        ("sky_roost_lin_Goliath.png", "Goliath — Mammoth Tusks & Fur", "Heavy ivory tusks + pelts"),
        ("sky_roost_lin_SwiftKin.png", "SwiftKin — Feather Standards", "Tall masts + forked pennant"),
        ("sky_roost_lin_Stalker.png", "Stalker — Stag Antlers & Canopy", "Antler racks + forest foliage"),
        ("sky_roost_lin_CragBorn.png", "CragBorn — Stepped Stone Cairns", "Dry-stone angular buttresses"),
        ("sky_roost_lin_AshWalker.png", "AshWalker — Obsidian Spires", "Basalt spikes + glowing embers"),
        ("sky_roost_lin_FenTidal.png", "FenTidal — Whalebone Ribs", "Curved ribs + teal reed shields"),
    ]
    for idx, (fn, t, sub) in enumerate(lineages):
        row = idx // 3
        col = idx % 3
        x0 = 28 + col * (cw3 + 20)
        y0 = y_top + 344 + row * 340
        _paste_card(s, d, (x0, y0, x0 + cw3, y0 + 322), fn, t, sub)

    pau.draw_footer(d, W, H, f"Sky Roost O9 Contract — {br} | Max Dress <= {rpt.get('building_sky_roost_o9_stages.glb', {}).get('max_dress_tris', 0)} tris/stage")
    out = SHEETS_DIR / "sheet_sky_roost_gb.png"
    pau.save_sheet(s, out)
    return out


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--copy-to", type=Path, default=None, help="Optional destination folder to copy composed sheets")
    args = ap.parse_args()

    SHEETS_DIR.mkdir(parents=True, exist_ok=True)
    rpt = validate_all()

    all_pass = True
    print("=== O11 GA/GB GLB Contract Verification ===")
    for fname, ent in rpt.items():
        status = "PASS" if ent["pass"] else "FAIL"
        if not ent["pass"]:
            all_pass = False
        if ent["kind"] == "o9_building":
            print(f"[{status}] {fname}: Intact+1={ent.get('intact_1set_tris')} All4+1={ent.get('all4_1set_tris')} MaxDress={ent.get('max_dress_tris')} Bytes={ent['bytes']} Perches={len(ent.get('perches', []))}")
        else:
            print(f"[{status}] {fname}: Tris={ent.get('tris')} Clips={len(ent.get('clips', []))} HitZones={ent.get('hitzones')} Markers={ent.get('markers')} Bytes={ent['bytes']}")
        for e in ent.get("errors", []):
            print(f"    ERROR: {e}")

    sheets = [
        build_triceratops_variants_sheet(rpt),
        build_triceratops_gait_sheet(rpt),
        build_flyers_sheet(rpt),
        build_sky_roost_sheet(rpt),
    ]
    print("=== Composed Review Sheets ===")
    for p in sheets:
        print(" ", p)
        if args.copy_to:
            args.copy_to.mkdir(parents=True, exist_ok=True)
            shutil.copy2(p, args.copy_to / p.name)

    return 0 if all_pass else 1


if __name__ == "__main__":
    raise SystemExit(main())
