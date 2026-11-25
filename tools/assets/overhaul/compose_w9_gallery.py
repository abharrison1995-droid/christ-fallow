"""Compose Wave 9 Contact Sheets & Multi-Page Commentable Gallery (GA-Wave9).

Generates 1600px contact sheets in captures/galleries/ga-wave9/sheets/
and publishes index.html + wave9a.html + wave9b.html + wave9c.html + wave9d.html.

Run:
  python tools/assets/overhaul/compose_w9_gallery.py
"""

from __future__ import annotations

import html
import json
import re
import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.dont_write_bytecode = True
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import psx_art_utils as pau  # noqa: E402

OUT_DIR = pau.REPO_ROOT / "captures" / "galleries" / "ga-wave9"
RAW = OUT_DIR / "raw"
SHEETS = OUT_DIR / "sheets"
AUDIO_DIR = OUT_DIR / "audio"
UIVFX_DIR = OUT_DIR / "ui_vfx"


def _load_glb_report() -> dict[str, dict]:
    rpt_path = OUT_DIR / "o0_contract_report.json"
    if not rpt_path.exists():
        return {}
    data = json.loads(rpt_path.read_text(encoding="utf-8"))
    return {item["file"]: item for item in data.get("files", [])}


def _armor_set_badge(rpt: dict[str, dict], mat_k: str, tier: int) -> str:
    zones = ("head", "torso", "arms", "legs")
    ents = [rpt.get(f"armor_{mat_k}_t{tier}_{z}.glb") for z in zones]
    if not all(ents):
        return "Missing zone report"
    ok = all(e["pass"] for e in ents)
    tris = sum(e.get("tris", 0) for e in ents)
    kb = sum(e.get("bytes", 0) for e in ents) / 1024.0
    return f"[{'PASS' if ok else 'FAIL'}] 4 zones · {tris} tris · {kb:.1f} KB"


def _single_badge(rpt: dict[str, dict], filename: str) -> str:
    ent = rpt.get(filename)
    if not ent:
        return "Not validated"
    return f"[{'PASS' if ent['pass'] else 'FAIL'}] {ent.get('tris', 0)} tris · {ent['bytes']/1024:.1f} KB"


def _paste_card(
    sheet: Image.Image,
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    img_path: Path,
    title: str,
    sub: str,
    accent: bool = False,
    psx_post: bool = True,
) -> None:
    inner = pau.draw_card(draw, box, title, sub, accent=accent)
    assert img_path.exists(), f"Missing rendered image: {img_path}"
    img = Image.open(img_path).convert("RGB")
    if psx_post:
        img = pau.apply_psx_filter(img, downscale=2, levels=16)
    pau.paste_fit(sheet, img, inner, nearest=not psx_post)


def _grid_sheet(
    kicker: str,
    title: str,
    subtitle: str,
    cards: list[tuple[Path, str, str, bool, bool]],
    cols: int,
    out_name: str,
    card_h: int = 335,
) -> Path:
    rows = (len(cards) + cols - 1) // cols
    W = 1600
    H = 124 + rows * (card_h + 14) + 46
    s, d, y_top = pau.make_sheet(W, H, kicker, title, subtitle)
    gap = 16
    cw = (W - 56 - gap * (cols - 1)) // cols
    for idx, (img_path, label, badge, accent, use_psx) in enumerate(cards):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + gap)
        by = y_top + r * (card_h + 14)
        _paste_card(s, d, (bx, by, bx + cw, by + card_h), img_path, label, badge, accent=accent, psx_post=use_psx)
    pau.draw_footer(d, W, H, "Christ Fallow / Wave 9 Staging Gallery (0 B in assets/) — Pending Owner Review")
    return pau.save_sheet(s, SHEETS / out_name)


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


def main() -> int:
    rpt = _load_glb_report()
    SHEETS.mkdir(parents=True, exist_ok=True)
    clips_manifest = json.loads((OUT_DIR / "w9b_clips_manifest.json").read_text(encoding="utf-8"))
    uivfx_manifest = json.loads((UIVFX_DIR / "ui_vfx_manifest.json").read_text(encoding="utf-8"))
    sfx_manifest = json.loads((AUDIO_DIR / "sfx_manifest.json").read_text(encoding="utf-8"))
    vg_preview = json.loads((AUDIO_DIR / "variant_groups_o5_preview.json").read_text(encoding="utf-8"))

    # 1. Sheet 1: Crag-Born Material x Tier (3x3)
    armor_cards = []
    labels = {"padded": "Padded Hide (vs Blunt)", "layered": "Layered Leather (vs Slash)", "plate": "Bone & Wood Plate (vs Stab)"}
    for mk in ("padded", "layered", "plate"):
        for tier in (1, 2, 3):
            armor_cards.append((
                RAW / f"w9a_crag_{mk}_t{tier}.png",
                f"{labels[mk]} — Tier {tier}",
                _armor_set_badge(rpt, mk, tier),
                tier == 3,
                True,
            ))
    _grid_sheet(
        "WAVE 9A — SKINNED ZONE ARMOUR SETS (36 GLBs)",
        "3 Materials x 3 Tiers x 4 Skinned Zones (head, torso, arms, legs) on Crag-Born",
        "All pieces skin to the 17-bone TribesmanArmature (0 animations); Tier 3 adds FactionTrim accents.",
        armor_cards,
        3,
        "w9a_armor_tiers_crag.png",
        card_h=345,
    )

    # 2. Sheet 2: Goliath & Stalker Tier 3 Fit Check (3x2)
    fit_cards = []
    for lin, lin_lbl in (("goliath", "Goliath Broad"), ("stalker", "Stalker Braided")):
        for mk in ("padded", "layered", "plate"):
            fit_cards.append((
                RAW / f"w9a_fit_{lin}_{mk}_t3.png",
                f"{lin_lbl} — {mk.capitalize()} Tier 3",
                _armor_set_badge(rpt, mk, 3),
                lin == "goliath",
                True,
            ))
    _grid_sheet(
        "WAVE 9A — LINEAGE FIT VERIFICATION",
        "Tier 3 Armour Sets Fitted on Goliath Broad & Stalker Braided Rigs",
        "Proves shared 17-bone TribesmanArmature skinning adapts across heavy and slender silhouettes.",
        fit_cards,
        3,
        "w9a_armor_fit_lineages.png",
        card_h=345,
    )

    # 3. Sheet 3: Bent Torso Weight Check & Snapped Projectiles (2x2)
    _grid_sheet(
        "WAVE 9A — TORSO FLEX & SNAPPED STUCK PROJECTILES",
        "Bent Attack/Hit Rigging Verification + Rigid stuck_arrow_snapped & stuck_javelin_snapped",
        "Buried flint tip on -Z (glTF) from (0,0,0) entry point; splintered shaft on +Z with no collider.",
        [
            (RAW / "w9a_bend_attack.png", "Plate Tier 3 — Mid-Attack Flex", _armor_set_badge(rpt, "plate", 3), True, True),
            (RAW / "w9a_bend_hit.png", "Layered Tier 3 — Hit Whip-Back Flex", _armor_set_badge(rpt, "layered", 3), False, True),
            (RAW / "w9a_proj_close.png", "stuck_arrow_snapped & stuck_javelin_snapped", f"{_single_badge(rpt, 'stuck_arrow_snapped.glb')}", True, False),
            (RAW / "w9a_proj_embedded.png", "Embedded Arrows & Javelin in Padded T2", _single_badge(rpt, "stuck_javelin_snapped.glb"), False, True),
        ],
        2,
        "w9a_bend_and_projectiles.png",
        card_h=375,
    )

    # 4. Sheet 4: Wave 9B Combat Clips (3x3)
    clip_cards = []
    moves_badge = _single_badge(rpt, "moves_o5_combat.glb")
    for cl in clips_manifest["clips"]:
        safe = cl["name"].lower().replace("-", "_")
        kind_tag = "Loop" if cl["loop"] else "One-shot"
        clip_cards.append((
            RAW / f"w9b_pose_{safe}.png",
            cl["name"],
            f"{kind_tag} · {cl['frames']} frames · {cl['note']}",
            cl["name"] in ("OverheadChop", "GuardHold-loop", "CarryHeavyWalk-loop"),
            True,
        ))
    _grid_sheet(
        "WAVE 9B — O5 COMBAT & CARRY CLIPS (moves_o5_combat.glb)",
        f"9 Calibrated Animation Clips on 17-Bone TribesmanArmature · {moves_badge}",
        "Directional slashes, overhead chop, spear thrust, shield guard/parry, stagger, exhaustion, and heavy carry.",
        clip_cards,
        3,
        "w9b_combat_swings.png",
        card_h=345,
    )

    # 5. Sheet 5 & 6: Wave 9C 2D Wounds, UI Icons & VFX framed at 1600px
    _grid_sheet(
        "WAVE 9C — A8 WOUND OVERLAY ATLAS (64x64 @ 1px BORDER)",
        "24 Surface-Adapted Wound Decals: 3 Types x 4 Material Surfaces x 2 Gore Levels",
        "Non-premultiplied transparent sRGB PNG overlays blended onto skin, fur, scale, and hide bases.",
        [
            (RAW / "w9c_wounds_preview.png", "wound_overlays_64px_atlas.png (2x Review Grid)", "396x264 atlas · bruise/cut/puncture x skin/fur/scale/hide x reduced/full", True, False),
        ],
        1,
        "w9c_wounds_sheet.png",
        card_h=680,
    )

    _grid_sheet(
        "WAVE 9C — A8 UI STAMP ICONS & ANIMATED VFX SHEETS",
        "Ochre Stamp Combat Icons (64/32/20 px) + 3 Sprite Sheets & Reduced-Motion Stills",
        "All PNGs <= 512 KB, 1 px clear border per cell, VFX frames <= 128 px with static reduced-motion fallbacks.",
        [
            (RAW / "w9c_icons_preview.png", "combat_icons_{64,32,20}px_atlas.png (Ochre Stamp)", f"{len(uivfx_manifest['files'])} PNGs · Damage, Hit Zones, Wounds, Stamina", True, False),
            (RAW / "w9c_vfx_preview.png", "VFX Sprite Sheets + Reduced-Motion Stills", "fx_waypoint_smoke (48x128x12), fx_shrine_activate & fx_lava_embers (128x128x24)", False, False),
        ],
        2,
        "w9c_icons_vfx_sheet.png",
        card_h=560,
    )

    # 2. Build multi-page HTML gallery
    pages = [
        ("index", "Overview & Checklist", "Summary of Wave 9A (38 GLBs), 9B (9 combat clips), 9C (10 2D PNGs), and 9D (32 SFX WAVs) — 0 B added to assets/.", []),
        ("wave9a", "9A — Zone Armour & Projectiles", "36 skinned zone armour GLBs (padded/layered/plate x T1-T3 x 4 zones) + 2 snapped stuck projectiles.", [
            ("w9a_armor_tiers_crag", "Crag-Born Material x Tier Lineup (Padded / Layered / Plate T1–T3)", "sheets/w9a_armor_tiers_crag.png", "36 skinned meshes bound to 17-bone TribesmanArmature with 0 animations; Tier 3 carries FactionTrim."),
            ("w9a_armor_fit_lineages", "Goliath & Stalker Tier 3 Lineage Fit Checks", "sheets/w9a_armor_fit_lineages.png", "Verified across wide Goliath and slender Stalker body builds."),
            ("w9a_bend_and_projectiles", "Bent Torso Deformation & Snapped Stuck Projectiles", "sheets/w9a_bend_and_projectiles.png", "Plate T3 in Attack bend, Layered T3 in Hit whip-back, plus stuck_arrow_snapped & stuck_javelin_snapped."),
        ]),
        ("wave9b", "9B — O5 Combat Clips", "moves_o5_combat.glb carrying 9 calibrated combat, exhaustion & heavy-carry NLA tracks.", [
            ("w9b_combat_swings", "9 Calibrated O5 Animation Keyframes (moves_o5_combat.glb)", "sheets/w9b_combat_swings.png", "SlashLeft, SlashRight, OverheadChop, ForwardThrust, GuardHold-loop, ParryRecoil, Stagger, ExhaustedIdle-loop, CarryHeavyWalk-loop."),
        ]),
        ("wave9c", "9C — Wounds, UI & VFX", "Surface-adapted 64x64 wound atlas, 64/32/20px combat icons, and 3 VFX sprite sheets + reduced-motion stills.", [
            ("w9c_wounds_sheet", "24 Surface-Adapted Wound Overlays (skin / fur / scale / hide)", "sheets/w9c_wounds_sheet.png", "Includes reduced and full gore variants for bruise, cut, and puncture wounds."),
            ("w9c_icons_vfx_sheet", "Ochre Stamp Combat Icons & 3 VFX Sprite Sheets", "sheets/w9c_icons_vfx_sheet.png", "Waypoint smoke (48x128x12), shrine activation & lava embers (128x128x24) with static reduced-motion stills."),
        ]),
        ("wave9d", "9D — A7 Combat SFX", "32 mono 16-bit 44.1 kHz WAVs across 16 combat cues + combined variant_groups_o5_preview.json.", [
            ("w9d_waveforms", "32 Combat SFX Waveforms (-16 / -18 / -24 dB RMS, Peak <= -1.0 dBFS)", "raw/ga_w9d_combat_sfx_waveforms.png", "Original procedural DSP takes (-a / -b) with seamless FFT periodic breath loop (< -45 dB seam)."),
        ]),
    ]

    all_items = []
    for _, ptitle, _, cards in pages:
        for cid, ctitle, _, _ in cards:
            all_items.append({"id": cid, "group": ptitle, "title": ctitle})
    for rec in sfx_manifest["files"]:
        all_items.append({"id": f"sfx_{rec['cue']}_{rec['take']}", "group": f"9D / {rec['category']}", "title": rec["file"]})

    css = """
:root { --bg:#151817; --panel:#1f2422; --panel-alt:#252b28; --border:#443f34; --accent:#deae58; --accent-dim:#9e7738; --text:#eee5d0; --muted:#a9a290; --good:#6aa86e; --warn:#d89b44; --bad:#c95648; }
* { box-sizing:border-box; }
body { margin:0; font-family:"Segoe UI",system-ui,sans-serif; background:var(--bg); color:var(--text); line-height:1.45; }
header { background:#101312; border-bottom:2px solid var(--border); padding:16px 28px; position:sticky; top:0; z-index:20; }
.kicker { color:var(--accent); font-size:12px; font-weight:700; letter-spacing:0.08em; text-transform:uppercase; }
h1 { margin:4px 0; font-size:24px; }
.sub { color:var(--muted); font-size:13px; margin:0 0 12px; }
nav { display:flex; flex-wrap:wrap; gap:8px; align-items:center; }
nav a { text-decoration:none; color:var(--text); background:var(--panel); border:1px solid var(--border); padding:6px 12px; border-radius:6px; font-size:13px; font-weight:600; }
nav a.active { border-color:var(--accent); color:var(--accent); background:#262219; }
.toolbar { margin-left:auto; display:flex; gap:8px; flex-wrap:wrap; }
button { background:var(--panel-alt); color:var(--text); border:1px solid var(--border); padding:6px 12px; border-radius:6px; cursor:pointer; font-size:12px; font-weight:600; }
button.primary { border-color:var(--accent); color:var(--accent); }
main { max-width:1560px; margin:20px auto 60px; padding:0 24px; }
.card { background:var(--panel); border:1px solid var(--border); border-radius:8px; padding:16px; margin-bottom:22px; }
.card h2 { margin:0 0 4px; font-size:18px; }
.card p.desc { margin:0 0 12px; color:var(--muted); font-size:13px; }
.img-wrap { background:#101211; border:1px solid #302d26; border-radius:6px; overflow:hidden; cursor:zoom-in; }
.img-wrap img { width:100%; height:auto; display:block; }
.grid-2 { display:grid; grid-template-columns:repeat(auto-fit,minmax(360px,1fr)); gap:14px; }
.audio-item { background:#181c1b; border:1px solid var(--border); border-radius:6px; padding:12px; }
.audio-item h3 { margin:0 0 4px; font-size:14px; display:flex; justify-content:space-between; gap:8px; }
.meta { color:var(--accent); font-size:12px; font-weight:400; white-space:nowrap; }
audio { width:100%; margin:6px 0 8px; height:34px; }
.review-row { display:flex; flex-wrap:wrap; gap:10px; margin-top:10px; align-items:flex-start; }
.status-group { display:flex; flex-wrap:wrap; gap:5px; }
.status-btn { padding:4px 9px; border-radius:5px; font-size:11px; border:1px solid var(--border); background:#181c1b; color:var(--muted); }
.status-btn.selected[data-val="Approve"] { background:#1e3322; color:#9ee0a3; border-color:var(--good); }
.status-btn.selected[data-val="Approve w/ tweaks"] { background:#332a19; color:#f2cb84; border-color:var(--warn); }
.status-btn.selected[data-val="Revise"] { background:#38231b; color:#f4a482; border-color:var(--warn); }
.status-btn.selected[data-val="Reject"] { background:#3a1c1c; color:#f2948a; border-color:var(--bad); }
.status-btn.selected[data-val="Pending"] { background:#262a28; color:var(--text); border-color:var(--accent-dim); }
textarea.comment { flex:1 1 300px; min-height:46px; background:#121514; color:var(--text); border:1px solid var(--border); border-radius:6px; padding:6px 8px; font-family:inherit; font-size:12px; }
table.summary { width:100%; border-collapse:collapse; font-size:13px; }
table.summary th, table.summary td { border-bottom:1px solid var(--border); padding:8px 10px; text-align:left; }
table.summary th { color:var(--accent); }
.pill { display:inline-block; padding:2px 8px; border-radius:99px; font-size:11px; border:1px solid var(--border); }
pre.json-box { background:#101312; border:1px solid var(--border); border-radius:6px; padding:12px; font-size:12px; overflow-x:auto; color:#d8cfa8; }
#lightbox { display:none; position:fixed; inset:0; background:rgba(10,12,11,0.94); z-index:100; padding:20px; flex-direction:column; align-items:center; justify-content:center; }
#lightbox.open { display:flex; }
#lightbox img { max-width:96vw; max-height:85vh; border:1px solid var(--accent); }
"""

    js_common = f"""
const ALL_ITEMS = {json.dumps(all_items)};
const STORE_KEY = 'cf_ga_wave9_reviews_v1';
function loadStore() {{ try {{ return JSON.parse(localStorage.getItem(STORE_KEY) || '{{}}'); }} catch {{ return {{}}; }} }}
function saveStore(data) {{ localStorage.setItem(STORE_KEY, JSON.stringify(data)); }}
document.querySelectorAll('[data-rand-cue]').forEach(btn => btn.addEventListener('click', () => {{
  const cue = btn.dataset.randCue;
  const auds = [...document.querySelectorAll(`audio[data-cue="${{cue}}"]`)];
  document.querySelectorAll('audio').forEach(a => {{ a.pause(); a.currentTime = 0; }});
  const pick = auds[Math.floor(Math.random() * auds.length)];
  const lbl = document.querySelector(`[data-picked-for="${{cue}}"]`);
  if (lbl && pick) lbl.textContent = 'Playing ' + pick.dataset.file;
  if (pick) pick.play();
}}));
function initReviewWidgets() {{
  const store = loadStore();
  document.querySelectorAll('[data-review-id]').forEach(box => {{
    const id = box.dataset.reviewId;
    const entry = store[id] || {{ status:'Pending', comment:'', title:box.dataset.title || id }};
    const ta = box.querySelector('textarea.comment');
    if (ta) {{
      ta.value = entry.comment || '';
      ta.addEventListener('input', () => {{
        const s = loadStore();
        s[id] = {{ ...(s[id] || {{}}), title: box.dataset.title || id, status: (s[id] && s[id].status) || 'Pending', comment: ta.value }};
        saveStore(s); refreshOverviewTable();
      }});
    }}
    box.querySelectorAll('.status-btn').forEach(btn => {{
      if (btn.dataset.val === entry.status) btn.classList.add('selected');
      btn.addEventListener('click', () => {{
        box.querySelectorAll('.status-btn').forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        const s = loadStore();
        s[id] = {{ ...(s[id] || {{}}), title: box.dataset.title || id, status: btn.dataset.val, comment: ta ? ta.value : '' }};
        saveStore(s); refreshOverviewTable();
      }});
    }});
  }});
  refreshOverviewTable();
}}
function refreshOverviewTable() {{
  const store = loadStore();
  document.querySelectorAll('[data-summary-id]').forEach(row => {{
    const entry = store[row.dataset.summaryId] || {{ status:'Pending', comment:'' }};
    const st = row.querySelector('.sum-status');
    const cm = row.querySelector('.sum-comment');
    if (st) st.textContent = entry.status || 'Pending';
    if (cm) cm.textContent = entry.comment || '—';
  }});
}}
function copyMarkdownSummary() {{
  const store = loadStore();
  const lines = ['# Christ Fallow — Gallery GA-Wave9 Review Notes', ''];
  ALL_ITEMS.forEach(item => {{
    const e = store[item.id] || {{ status:'Pending', comment:'' }};
    const clean = (e.comment || '').replace(/\\n+/g, ' ');
    lines.push('- **' + item.group + ' / ' + item.title + '** (`' + item.id + '`): **' + e.status + '**' + (clean ? ' — ' + clean : ''));
  }});
  const text = lines.join('\\n');
  if (navigator.clipboard && navigator.clipboard.writeText) navigator.clipboard.writeText(text).then(() => alert('Copied review notes!'));
  else prompt('Copy Markdown review notes:', text);
}}
function downloadReviewJson() {{
  const blob = new Blob([JSON.stringify(loadStore(), null, 2)], {{ type:'application/json' }});
  const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = 'ga-wave9-owner-review.json'; a.click();
}}
function openLightbox(src, caption) {{
  const lb = document.getElementById('lightbox');
  lb.querySelector('img').src = src; lb.querySelector('.lb-cap').textContent = caption; lb.classList.add('open');
}}
function closeLightbox() {{ document.getElementById('lightbox').classList.remove('open'); }}
window.addEventListener('DOMContentLoaded', initReviewWidgets);
window.addEventListener('keydown', e => {{ if (e.key === 'Escape') closeLightbox(); }});
"""

    for slug, ptitle, psub, cards in pages:
        nav_html = "".join(
            f'<a href="{s}.html"{" class=\"active\"" if s == slug else ""}>{html.escape(t)}</a>'
            for s, t, _, _ in pages
        )
        body = []
        if slug == "index":
            glb_total_kb = sum(v["bytes"] for v in rpt.values()) / 1024.0
            pass_cnt = sum(1 for v in rpt.values() if v["pass"])
            body.append(
                f'<section class="card"><h2>Wave 9 Staging Scope (O5 Combat Asset Pack — Pending Owner Review)</h2>'
                f'<p class="desc"><b>{pass_cnt}/{len(rpt)}</b> O0-validated GLBs ({glb_total_kb:.1f} KB) + <b>{len(uivfx_manifest["files"])}</b> 2D sRGB PNGs + <b>{len(sfx_manifest["files"])}</b> mono WAVs = <b>{len(rpt)+len(uivfx_manifest["files"])+len(sfx_manifest["files"])}</b> staged assets in <code>captures/galleries/ga-wave9/</code> (0 B added to tracked <code>assets/</code>).</p>'
                f'<table class="summary"><thead><tr><th>Group</th><th>Item</th><th>Verdict</th><th>Notes</th></tr></thead><tbody>'
                + "".join(
                    f'<tr data-summary-id="{html.escape(it["id"])}"><td>{html.escape(it["group"])}</td>'
                    f'<td>{html.escape(it["title"])}</td><td><span class="pill sum-status">Pending</span></td>'
                    f'<td class="sum-comment" style="color:var(--muted)">—</td></tr>'
                    for it in all_items
                )
                + "</tbody></table></section>"
            )
        else:
            for cid, ctitle, rel_img, cdesc in cards:
                body.append(
                    f'<section class="card"><h2>{html.escape(ctitle)}</h2><p class="desc">{html.escape(cdesc)}</p>'
                    f'<div class="img-wrap" onclick="openLightbox(\'{html.escape(rel_img)}\',\'{html.escape(ctitle)}\')">'
                    f'<img src="{html.escape(rel_img)}" alt="{html.escape(ctitle)}"></div>'
                    f'{_review_row(cid, ctitle)}</section>'
                )
            if slug == "wave9b":
                rows_html = "".join(
                    f'<tr><td><code>{html.escape(c["name"])}</code></td><td>{"Loop" if c["loop"] else "One-shot"}</td>'
                    f'<td>{c["frames"]}</td><td>{c["note"]}</td></tr>'
                    for c in clips_manifest["clips"]
                )
                body.append(
                    f'<section class="card"><h2>Clip Timing &amp; Calibration Manifest (<code>moves_o5_combat.glb</code>)</h2>'
                    f'<table class="summary"><thead><tr><th>Clip Name</th><th>Type</th><th>Frames @ 30 fps</th><th>Role</th></tr></thead>'
                    f'<tbody>{rows_html}</tbody></table></section>'
                )
            elif slug == "wave9c":
                rows_html = "".join(
                    f'<tr><td><code>{html.escape(f["file"])}</code></td><td>{f["px"][0]} &times; {f["px"][1]} px</td>'
                    f'<td>{f["bytes"]/1024:.1f} KB</td></tr>'
                    for f in uivfx_manifest["files"]
                )
                body.append(
                    f'<section class="card"><h2>2D Atlas &amp; VFX Asset Table (&le; 512 KB, 1 px Border)</h2>'
                    f'<table class="summary"><thead><tr><th>File</th><th>Resolution</th><th>Size</th></tr></thead>'
                    f'<tbody>{rows_html}</tbody></table></section>'
                )
            elif slug == "wave9d":
                cues = sorted({r["cue"] for r in sfx_manifest["files"]}, key=lambda k: [r["cue"] for r in sfx_manifest["files"]].index(k))
                cue_btns = "".join(
                    f'<button type="button" class="primary" data-rand-cue="{html.escape(c)}">{html.escape(c)}</button>'
                    for c in cues
                )
                body.append(
                    f'<section class="card"><h2>Quick Random Take Audition</h2>'
                    f'<div style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:8px;">{cue_btns}</div>'
                    f'<p class="desc">Each cue randomly picks between <code>_a.wav</code> and <code>_b.wav</code>. '
                    f'Last picked: <span class="meta" data-picked-for="swing_light"></span> '
                    f'<span class="meta" data-picked-for="parry_clang"></span> '
                    f'<span class="meta" data-picked-for="breath_exhausted"></span></p></section>'
                )
                acards = "".join(
                    f'<div class="audio-item"><h3><span><code>{html.escape(r["file"])}</code></span>'
                    f'<span class="meta">{r["duration_s"]:.2f}s · RMS {r["rms_db"]} dB · Peak {r["peak_dbfs"]} dBFS</span></h3>'
                    f'<p class="desc">{html.escape(r["category"])} · Take {r["take"].upper()}'
                    + (f' · Seam {r["seam_db"]:.1f} dB' if r.get("seam_db") is not None else '')
                    + f'</p><audio controls{" loop" if r["loop"] else ""} preload="metadata" data-cue="{html.escape(r["cue"])}" '
                    f'data-file="{html.escape(r["file"])}" src="audio/{html.escape(r["file"])}"></audio>'
                    f'{_review_row(f"sfx_{r["cue"]}_{r["take"]}", r["file"])}</div>'
                    for r in sfx_manifest["files"]
                )
                body.append(f'<section class="card"><h2>32 Combat Audio Takes (16 Cues &times; 2 Takes)</h2><div class="grid-2">{acards}</div></section>')
                body.append(f'<section class="card"><h2>Combined <code>variant_groups_o5_preview.json</code></h2><pre class="json-box">{html.escape(json.dumps(vg_preview, indent=2))}</pre></section>')

        page_html = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Christ Fallow GA-Wave9 — {html.escape(ptitle)}</title>
<style>{css}</style>
</head>
<body>
<header>
  <div class="kicker">Christ Fallow / Overhaul Gallery GA-Wave9 (O5 Combat Asset Pack — Staged)</div>
  <h1>{html.escape(ptitle)}</h1>
  <p class="sub">{html.escape(psub)}</p>
  <nav>{nav_html}<div class="toolbar"><button type="button" class="primary" onclick="copyMarkdownSummary()">Copy Review Notes</button><button type="button" onclick="downloadReviewJson()">Download JSON</button></div></nav>
</header>
<main>{"".join(body)}</main>
<div id="lightbox" onclick="if(event.target===this) closeLightbox()"><img src="" alt="Preview"><div style="margin-top:10px;display:flex;gap:10px;"><span class="lb-cap"></span><button type="button" onclick="closeLightbox()">Close (Esc)</button></div></div>
<script>{js_common}</script>
</body></html>"""
        out_html = OUT_DIR / f"{slug}.html"
        out_html.write_text(page_html, encoding="utf-8")
        script_m = re.search(r"<script>(.*)</script>", page_html, flags=re.DOTALL)
        assert script_m and "/\n" not in script_m.group(1)
        for src in re.findall(r'src="([^"]+)"', page_html):
            assert (OUT_DIR / src).exists(), f"Broken src in {out_html.name}: {src}"

    print(f"GALLERY GA-WAVE9 OK: 6 sheets + 5 HTML pages in {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
