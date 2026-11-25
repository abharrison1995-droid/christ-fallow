"""Compose Wave 10 Contact Sheets & Multi-Page Commentable Gallery (GA-Wave10).

Generates 5 x 1600px contact sheets + links audio waveform sheet under
captures/galleries/ga-wave10/sheets/ and publishes index.html + wave10a..10d.html.

Run:
  python tools/assets/overhaul/compose_w10_gallery.py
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

OUT_DIR = pau.REPO_ROOT / "captures" / "galleries" / "ga-wave10"
RAW = OUT_DIR / "raw"
SHEETS = OUT_DIR / "sheets"
MAP_DIR = OUT_DIR / "map_art"
AUDIO_DIR = OUT_DIR / "audio"


def _load_glb_report() -> dict[str, dict]:
    rpt_path = OUT_DIR / "o0_contract_report.json"
    if not rpt_path.exists():
        return {}
    data = json.loads(rpt_path.read_text(encoding="utf-8"))
    return {item["file"]: item for item in data.get("files", [])}


def _grid_sheet(
    kicker: str,
    title: str,
    subtitle: str,
    cards: list[tuple[Path, str, str, bool, bool]],
    cols: int,
    out_name: str,
    card_h: int = 330,
) -> Path:
    rows = (len(cards) + cols - 1) // cols
    W = 1600
    H = 124 + rows * (card_h + 14) + 46
    s, d, y_top = pau.make_sheet(W, H, kicker, title, subtitle)
    gap = 16
    cw = (W - 56 - gap * (cols - 1)) // cols
    for idx, (img_path, label, sub, accent, use_psx) in enumerate(cards):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + gap)
        by = y_top + r * (card_h + 14)
        inner = pau.draw_card(d, (bx, by, bx + cw, by + card_h), label, sub, accent=accent)
        assert img_path.exists(), f"Missing preview: {img_path}"
        im = Image.open(img_path).convert("RGB")
        if use_psx:
            im = pau.apply_psx_filter(im, downscale=2, levels=16)
        pau.paste_fit(s, im, inner, nearest=not use_psx)
    pau.draw_footer(d, W, H, "Christ Fallow / Wave 10 Staging Gallery (0 B in assets/) — Final Asset Completion")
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
    op = rpt.get("outpost_stages.glb", {})
    op_badge = f"[{'PASS' if op.get('pass') else 'FAIL'}] {op.get('intact_1set_tris', 0)}/{op.get('all4_1set_tris', 0)} tris · {op.get('bytes', 0)/1024:.1f} KB"

    map_manifest = json.loads((MAP_DIR / "map_art_manifest.json").read_text(encoding="utf-8"))
    aud_manifest = json.loads((AUDIO_DIR / "w10c_audio_manifest.json").read_text(encoding="utf-8"))
    mood_manifest = json.loads((OUT_DIR / "w10d_mood_manifest.json").read_text(encoding="utf-8"))
    vg_full = json.loads((AUDIO_DIR / "variant_groups_full_preview.json").read_text(encoding="utf-8"))

    # 1. Wave 10A Outpost Stages & Stock States
    _grid_sheet(
        "WAVE 10A — O0/O9 OUTPOST STAGES & SUPPLY STOCK STATES (outpost_stages.glb)",
        f"Alt A Timber Supply Stockade: 4 Damage Stages & 3 Stock_* Levels · {op_badge}",
        "FX_Smoke_1 on Damaged/Critical, FX_Ember_1 on Critical; root Stock_Empty / Stock_Half / Stock_Full nodes.",
        [
            (RAW / "w10a_stage_intact.png", "Stage_Intact (CragBorn Kit)", "Full timber shelter + eave FactionTrim", True, True),
            (RAW / "w10a_stage_damaged.png", "Stage_Damaged (+FX_Smoke_1)", "Tilted rafters + weathered stakes", False, True),
            (RAW / "w10a_stage_critical.png", "Stage_Critical (+FX_Smoke_1 + FX_Ember_1)", "Collapsed awning + charred posts", False, True),
            (RAW / "w10a_stage_rubble.png", "Stage_Rubble", "Low stone & charred timber debris", False, True),
            (RAW / "w10a_stock_empty.png", "Stock_Empty (Direct Root Child)", "Bare deck pallet & tally stakes", False, True),
            (RAW / "w10a_stock_half.png", "Stock_Half (Direct Root Child)", "2 crates + log stack + grain sack", True, True),
            (RAW / "w10a_stock_full.png", "Stock_Full (Direct Root Child)", "4 crates + full timber, stone & sacks", True, True),
        ],
        4,
        "w10a_outpost_stages_stock.png",
        card_h=305,
    )

    # 2. Wave 10A 6 Lineage Dressing Kits
    _grid_sheet(
        "WAVE 10A — OUTPOST 6-LINEAGE O9 DRESSING KITS",
        "All 6 Playable Lineage Kits Mounted on Stage_Intact (<= 400 tris each)",
        "Goliath tusks, SwiftKin feathers, Stalker antlers, CragBorn cairns, AshWalker spires & FenTidal whalebones.",
        [
            (RAW / "w10a_lin_goliath.png", "Dress_Goliath_Kit", "Mammoth ivory tusks + fur wrap", True, True),
            (RAW / "w10a_lin_swift_kin.png", "Dress_SwiftKin_Kit", "Feather standards + awning crest", False, True),
            (RAW / "w10a_lin_stalker.png", "Dress_Stalker_Kit", "Branched stag antlers + foliage", False, True),
            (RAW / "w10a_lin_crag_born.png", "Dress_CragBorn_Kit", "Dry-stone angular buttress cairns", True, True),
            (RAW / "w10a_lin_ash_walker.png", "Dress_AshWalker_Kit", "Obsidian spires + glowing braziers", False, True),
            (RAW / "w10a_lin_fen_tidal.png", "Dress_FenTidal_Kit", "Whalebone rib arches + tide fascia", False, True),
        ],
        3,
        "w10a_outpost_lineages.png",
        card_h=335,
    )

    # 3. Wave 10B A4 Map Art
    _grid_sheet(
        "WAVE 10B — O6 A4 WORLD MAP & VALLEY RADAR ART PACK",
        "Seamless H4 Barkcloth Tiles (512/256), Framed Ochre Stamp Pictograms (32/24/16 px), Compass & Radar Bezel",
        f"{len(map_manifest['files'])} PNGs <= 512 KB with 1 px clear cell borders + JSON atlas index.",
        [
            (RAW / "w10b_barkcloth_seam.png", "H4 Ochre-Washed Barkcloth Seamless Check", "Raw vs Seamless Crossfade (2x2 repeat)", True, False),
            (RAW / "w10b_pictograms_preview.png", "Framed Ochre Stamp Map Pictograms (32/24/16 px)", "Settlement, structure, landmark, shrine, danger, crossing & 6 tribe marks", True, False),
            (RAW / "w10b_compass_radar_preview.png", "Compass Rose (128 px) & Radar Bezel (256 px)", "North-up stone/ochre compass + hide/bone notched bezel", False, False),
        ],
        2,
        "w10b_a4_map_art.png",
        card_h=455,
    )

    # 4 & 5. Wave 10D Pre-Dressing G3 Mood Boards (4 + 4)
    regs = mood_manifest["regions"]
    _grid_sheet(
        "WAVE 10D — PRE-DRESSING G3 REGION MOOD BOARDS (1/2)",
        "Regions 1–4: Awakening Valley, Sunbough Forest, Reedwater Shore & Earthroot Highlands",
        "Composed with approved Waves 6–8 GLBs + O9 lineage-dressed buildings + region lighting & haze.",
        [(RAW / r["image"], r["title"], r["subtitle"], True, True) for r in regs[:4]],
        2,
        "w10d_g3_mood_1.png",
        card_h=390,
    )
    _grid_sheet(
        "WAVE 10D — PRE-DRESSING G3 REGION MOOD BOARDS (2/2)",
        "Regions 5–8: Embercrest Badlands, Splitstone Canyon, Crown Peaks & Siltfen Marsh",
        "Reference targets before O10 World Dressing begins.",
        [(RAW / r["image"], r["title"], r["subtitle"], True, True) for r in regs[4:]],
        2,
        "w10d_g3_mood_2.png",
        card_h=390,
    )

    # HTML pages
    pages = [
        ("index", "Overview & Checklist", "Final Asset Completion Pack (10A–10D): Outpost GLB, A4 Map Art, 28 A7 Audio files & 8 G3 Region Mood Boards.", []),
        ("wave10a", "10A — O0/O9 Outpost", f"outpost_stages.glb ({op_badge}) completing all 17 building families.", [
            ("w10a_stages_stock", "4 Damage Stages & 3 Root Stock_* Levels", "sheets/w10a_outpost_stages_stock.png", "Stock_Empty, Stock_Half, and Stock_Full toggle cleanly at the GLB root."),
            ("w10a_lineages", "6 Playable Lineage O9 Dressing Kits", "sheets/w10a_outpost_lineages.png", "Handcrafted Dress_<Lineage>_Kit attachments verified on Stage_Intact."),
        ]),
        ("wave10b", "10B — A4 Map Art", "7 PNGs + 2 JSON indices for O6 World Map & Valley Radar.", [
            ("w10b_map_art", "H4 Barkcloth Tiles, Pictogram Atlases & Compass/Bezel", "sheets/w10b_a4_map_art.png", "Includes 32/24/16 px atlases with 1 px clear borders and seamless 512/256 px cloth."),
        ]),
        ("wave10c", "10C — World Audio & Music", "24 Shrine/Wildlife WAVs + 4 seamless 16.0 s stereo .ogg music loops + full variant_groups preview.", [
            ("w10c_waveforms", "24 World/Creature SFX WAVs + 4 OGG Music Loops", "raw/ga_w10c_audio_waveforms.png", "Shrine states, landmark discovery, apex/wildlife calls & 4 regional/ritual OGG music loops."),
        ]),
        ("wave10d", "10D — G3 Region Mood Boards", "8 pre-dressing biome diorama mood boards ahead of O10.", [
            ("w10d_mood_1", "G3 Mood Boards 1/2 — Valley, Forest, Shore & Highlands", "sheets/w10d_g3_mood_1.png", "Assembled from approved Waves 6–8 GLBs and O9 lineage kits."),
            ("w10d_mood_2", "G3 Mood Boards 2/2 — Badlands, Canyon, Peaks & Marsh", "sheets/w10d_g3_mood_2.png", "Reference mood boards for volcano, canyon, alpine & bog biomes."),
        ]),
    ]

    all_items = []
    for _, ptitle, _, cards in pages:
        for cid, ctitle, _, _ in cards:
            all_items.append({"id": cid, "group": ptitle, "title": ctitle})
    for rec in aud_manifest["sfx"]:
        all_items.append({"id": f"sfx_{rec['cue']}_{rec['take']}", "group": f"10C / {rec['category']}", "title": rec["file"]})
    for rec in aud_manifest["music"]:
        all_items.append({"id": f"mus_{rec['file']}", "group": "10C / OGG Music Beds", "title": rec["title"]})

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
const STORE_KEY = 'cf_ga_wave10_reviews_v1';
function loadStore() {{ try {{ return JSON.parse(localStorage.getItem(STORE_KEY) || '{{}}'); }} catch {{ return {{}}; }} }}
function saveStore(data) {{ localStorage.setItem(STORE_KEY, JSON.stringify(data)); }}
document.querySelectorAll('[data-rand-cue]').forEach(btn => btn.addEventListener('click', () => {{
  const cue = btn.dataset.randCue;
  const auds = [...document.querySelectorAll(`audio[data-cue="${{cue}}"]`)];
  document.querySelectorAll('audio').forEach(a => {{ a.pause(); a.currentTime = 0; }});
  const pick = auds[Math.floor(Math.random() * auds.length)];
  const lbl = document.querySelector(`[data-picked-for="any"]`);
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
  const lines = ['# Christ Fallow — Gallery GA-Wave10 Review Notes', ''];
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
  const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = 'ga-wave10-owner-review.json'; a.click();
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
            body.append(
                f'<section class="card"><h2>Wave 10 Staging Scope (Final Asset Completion — Pending Owner Review)</h2>'
                f'<p class="desc"><b>1/1</b> O9 Outpost GLB (<code>outpost_stages.glb</code>) + <b>{len(map_manifest["files"])}</b> A4 Map PNGs + <b>{len(aud_manifest["sfx"])}</b> World/Creature WAVs + <b>{len(aud_manifest["music"])}</b> Stereo OGG Music Beds + <b>8</b> Pre-Dressing G3 Region Mood Boards staged in <code>captures/galleries/ga-wave10/</code> (0 B added to tracked <code>assets/</code>).</p>'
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
            if slug == "wave10b":
                rows_html = "".join(
                    f'<tr><td><code>{html.escape(f["file"])}</code></td><td>{f["px"][0]} &times; {f["px"][1]} px</td>'
                    f'<td>{f["bytes"]/1024:.1f} KB</td></tr>'
                    for f in map_manifest["files"]
                )
                body.append(
                    f'<section class="card"><h2>A4 Map Art Pack Files (&le; 512 KB, 1 px Border)</h2>'
                    f'<table class="summary"><thead><tr><th>File</th><th>Resolution</th><th>Size</th></tr></thead>'
                    f'<tbody>{rows_html}</tbody></table></section>'
                )
            elif slug == "wave10c":
                cues = []
                for r in aud_manifest["sfx"]:
                    if r["cue"] not in cues:
                        cues.append(r["cue"])
                cue_btns = "".join(f'<button type="button" class="primary" data-rand-cue="{html.escape(c)}">{html.escape(c)}</button>' for c in cues)
                body.append(
                    f'<section class="card"><h2>Quick Random Take Audition</h2>'
                    f'<div style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:8px;">{cue_btns}</div>'
                    f'<p class="desc">Last picked: <span class="meta" data-picked-for="any">—</span></p></section>'
                )
                mcards = "".join(
                    f'<div class="audio-item"><h3><span>{html.escape(m["title"])}</span>'
                    f'<span class="meta">{m["duration_s"]:.1f}s · Seam {m["seam_db"]} dB · {m["bytes"]/1024:.1f} KB</span></h3>'
                    f'<p class="desc"><code>{html.escape(m["file"])}</code> (44.1 kHz stereo Ogg Vorbis 128 kbps)</p>'
                    f'<audio controls loop preload="metadata" src="audio/{html.escape(m["file"])}"></audio>'
                    f'{_review_row(f"mus_{m["file"]}", m["title"])}</div>'
                    for m in aud_manifest["music"]
                )
                scards = "".join(
                    f'<div class="audio-item"><h3><span><code>{html.escape(r["file"])}</code></span>'
                    f'<span class="meta">{r["duration_s"]:.2f}s · RMS {r["rms_db"]} dB · Peak {r["peak_dbfs"]} dBFS</span></h3>'
                    f'<p class="desc">{html.escape(r["category"])} · Take {r["take"].upper()}</p>'
                    f'<audio controls preload="metadata" data-cue="{html.escape(r["cue"])}" '
                    f'data-file="{html.escape(r["file"])}" src="audio/{html.escape(r["file"])}"></audio>'
                    f'{_review_row(f"sfx_{r["cue"]}_{r["take"]}", r["file"])}</div>'
                    for r in aud_manifest["sfx"]
                )
                body.append(f'<section class="card"><h2>4 Seamless Ogg Vorbis Music Beds (16.0 s Loops)</h2><div class="grid-2">{mcards}</div></section>')
                body.append(f'<section class="card"><h2>24 World, Shrine &amp; Wildlife Audio Takes</h2><div class="grid-2">{scards}</div></section>')
                body.append(f'<section class="card"><h2>Full Combined <code>variant_groups_full_preview.json</code></h2><pre class="json-box">{html.escape(json.dumps(vg_full, indent=2))}</pre></section>')

        page_html = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Christ Fallow GA-Wave10 — {html.escape(ptitle)}</title>
<style>{css}</style>
</head>
<body>
<header>
  <div class="kicker">Christ Fallow / Overhaul Gallery GA-Wave10 (Final Asset Completion — Staged)</div>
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

    print(f"GALLERY GA-WAVE10 OK: 5 sheets + 5 HTML pages in {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
