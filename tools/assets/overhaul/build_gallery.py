"""Generate private, offline-capable commentable HTML approval galleries (GA Wave 1)."""

from __future__ import annotations

import html
import json
import sys
import wave
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import psx_art_utils as u

ROOT = u.GALLERY_ROOT

PAGES = [
    {
        "slug": "index",
        "title": "Overview & Checklist",
        "subtitle": "Overhaul Asset Gallery GA — Wave 1 (Concept & Blockout Review). Nothing is final until explicitly approved.",
        "items": [],
    },
    {
        "slug": "a4",
        "title": "A4 — Map Art (2D)",
        "subtitle": "Hide/parchment bases, ochre & charcoal brushes, slope hatching, water/cliff styles, full pictogram & overlay set, and 3-zoom mockups.",
        "items": [
            ("a4_hide", "Hide & Parchment Base Alternatives (Alt A–D)", "a4/a4_01_hide_bases.png",
             "Choose preferred hide canvas (Alt A Sun-Cured Elk Hide vs Alt B Smoked Vellum vs Alt C Chalk-Scraped vs Alt D Red-Ochre)."),
            ("a4_brushes", "Ochre/Charcoal Brushes, Slope Hatching & Water/Cliff Styles", "a4/a4_02_brushes_terrain.png",
             "Pick Hatching style (A Contour Hachures / B Cross-Hatched / C Stepped Rim) and Water/Cliff style (A Indigo Dry-Brush / B Teal Stipple / C Pure Ochre)."),
            ("a4_core_icons", "Core Pictograms: Crossings, Camps, Buildings & Shrines", "a4/a4_03_pictograms_core.png",
             "Every pictogram shown Painted, Pure Monochrome (no colour), and 20px map scale."),
            ("a4_landmark_icons", "World Features & 8 Landmark Categories", "a4/a4_04_pictograms_landmarks.png",
             "Apex Creature, Volcano, Lake, Megalith, Giant Bones, Hot Spring, Petrified Tree, Waterfall, Tar Pit, Ochre Cliff, Vista."),
            ("a4_overlays", "Map & Radar Overlay Marks (Chieftain, Waypoint vs Rally, Squads)", "a4/a4_05_overlays_and_radar.png",
             "Shape contrast between Waypoint and Rally, 5 Warrior Classes + Mixed, Hostile Group, Pulse vs Reduced Motion Alert, Route + Unknown Ground."),
            ("a4_mockups", "In-Context Map & Radar Mockups (Valley / District / Close / Radar)", "a4/a4_06_in_context_mockups.png",
             "Verifies 3 fog states, explored vs unknown dotted route, building footprints, and 80m/150m Valley Radar."),
        ],
    },
    {
        "slug": "a5",
        "title": "A5 — Outpost Building",
        "subtitle": "Three architectural Outpost blockouts (4 stages + Collider-convcolonly + FactionTrim) compared at 1:1 game scale.",
        "items": [
            ("a5_scale", "Outpost Alternatives at 1:1 Scale (vs Crag-Born & Sleeping Hut)", "a5/a5_01_alternatives_scale.png",
             "Compare Alt A (Timber Supply Stockade), Alt B (Stone-Cairn Waystation), and Alt C (Signal-Frame Depot) with PSX dither previews."),
            ("a5_turntables", "Four-Angle Turntables (Stage_Intact)", "a5/a5_02_turntables.png",
             "Front 3/4, Side, Rear 3/4, and Top-Down views for each Outpost alternative."),
            ("a5_stages", "Four-Stage Building Contract (Intact / Damaged / Critical / Rubble)", "a5/a5_03_damage_stages.png",
             "Staged blockout GLBs ready in captures/galleries/ga-wave1-concept/a5/glbs/ (awaiting O0 contracts before final export)."),
        ],
    },
    {
        "slug": "a6",
        "title": "A6 — Combat Gear & Projectiles",
        "subtitle": "Modular 4-zone armour (Head, Torso, Arms, Legs) across Padded Hide, Layered Leather, and Bone/Wood Plates (Tiers I–III) + stuck projectiles.",
        "items": [
            ("a6_matrix", "3x3 Zone Armour Matrix (Material Types x Tiers I–III)", "a6/a6_01_armour_matrix.png",
             "Padded Hide (vs Blunt), Layered Leather (vs Slash), and Bone & Wood Plates (vs Stab) mounted on the 17-bone Crag-Born rig."),
            ("a6_zones", "Per-Zone Visibility & 12m PSX Gameplay-Zoom Check", "a6/a6_02_zone_coverage_breakdown.png",
             "Single-zone and mixed loadouts tested at close inspection and 12m tactical camera zoom."),
            ("a6_projectiles", "Stuck Arrow & Stuck Javelin Props", "a6/a6_03_stuck_projectiles.png",
             "Shortened embedded shafts with entry collars shown solo and embedded in torso, shoulder, and hide buckler."),
        ],
    },
    {
        "slug": "a8",
        "title": "A8 — UI & VFX",
        "subtitle": "Damage-type, zone, wound & stamina icons; 64x64 PSX wound masks (skin, fur, scale, hide); waypoint smoke, shrine & lava VFX.",
        "items": [
            ("a8_icons", "Combat Icons (Style A Flint vs Style B Ochre) & Stamina HUD", "a8/a8_01_combat_icons.png",
             "Compare Style A vs Style B across Colour, Monochrome, and 16px sizes, plus 3 Stamina bar alternatives."),
            ("a8_masks", "Low-Res PSX Wound Masks & Gore Setting Modes", "a8/a8_02_wound_masks.png",
             "64x64 nearest-filtered Bruise, Cut, and Puncture masks on Skin, Fur, Scale, and Hide + Off/Reduced/Full gore strip."),
            ("a8_vfx", "World VFX: Waypoint Smoke, Shrine Activation & Lava Embers", "a8/a8_03_world_vfx_concepts.png",
             "Animated sequences paired with Reduced Motion static equivalents."),
        ],
    },
    {
        "slug": "a7",
        "title": "A7 — Audio Previews",
        "subtitle": "18 deterministic 44.1 kHz WAV previews: swings by force, flesh & armour impacts, guard/parry, exhaustion, shrine stingers, hazards, and 2 VS region loops.",
        "items": [
            ("a7_waves", "Waveform & Envelope Overview (All 18 Clips)", "a7/a7_01_waveforms.png",
             "Overview of durations, amplitudes, and loop vs one-shot categories; listen to every clip below."),
        ],
    },
    {
        "slug": "style-tests",
        "title": "A1–A3 — Pre-G1 Style Tests",
        "subtitle": "Early concept & style tests ONLY. Finalised after Layout Sketch (G1) and Vertical Slice (GV) feedback.",
        "items": [
            ("st_a1_regions", "A1: Eight Regional Palettes, Ground/Cliff Tiles & 1.5 km Silhouettes", "style-tests/a1_01_regional_palettes.png",
             "Includes Temperate Valley & Dense Forest (VS focus), water/ford/waterfall, and volcano/lava style strip."),
            ("st_a2_shrines", "A2: Bone Shrine & Pagan Ritual Site Variants + 8 Signature Landmarks", "style-tests/a2_01_shrines_and_landmarks.png",
             "3 variants each in Armed / Dormant / Spent states plus 8 regional signature landmark anchors."),
            ("st_a3_creatures", "A3: 7 New Regional Apex Creatures & Wildlife Rosters (Owner Picks)", "style-tests/a3_01_apex_wildlife_proposals.png",
             "Proposed apex creatures per region (Embercrest kept in Volcanic Badlands; Sandjaw Arena-only) with Head/Body/Legs hit-zone layouts."),
        ],
    },
]

AUDIO_GROUPS = [
    ("Swing Whoosh by Force", [
        ("a7_swing_light", "Light Swing Whoosh", "a7/wav/swing_whoosh_light.wav"),
        ("a7_swing_med", "Medium Swing Whoosh", "a7/wav/swing_whoosh_medium.wav"),
        ("a7_swing_heavy", "Heavy Swing Whoosh", "a7/wav/swing_whoosh_heavy.wav"),
    ]),
    ("Impacts on Flesh (Blunt / Slash / Stab)", [
        ("a7_flesh_blunt", "Blunt on Flesh", "a7/wav/impact_blunt_flesh.wav"),
        ("a7_flesh_slash", "Slash on Flesh", "a7/wav/impact_slash_flesh.wav"),
        ("a7_flesh_stab", "Stab on Flesh", "a7/wav/impact_stab_flesh.wav"),
    ]),
    ("Impacts on Armour (Blunt / Slash / Stab)", [
        ("a7_arm_blunt", "Blunt on Padded Hide", "a7/wav/impact_blunt_armour.wav"),
        ("a7_arm_slash", "Slash on Layered Leather", "a7/wav/impact_slash_armour.wav"),
        ("a7_arm_stab", "Stab on Bone/Wood Plate", "a7/wav/impact_stab_armour.wav"),
    ]),
    ("Guard, Parry & Stamina", [
        ("a7_guard_block", "Guard Block Thud", "a7/wav/guard_block.wav"),
        ("a7_guard_parry", "Guard Deflect / Parry", "a7/wav/guard_parry.wav"),
        ("a7_exhausted", "Exhausted Breathing", "a7/wav/exhausted_breathing.wav"),
    ]),
    ("Shrines & World Hazards", [
        ("a7_shrine_act", "Shrine Activation Stinger", "a7/wav/shrine_activate.wav"),
        ("a7_shrine_done", "Shrine Completion Stinger", "a7/wav/shrine_complete.wav"),
        ("a7_lava_loop", "Lava Hiss (Seamless Loop)", "a7/wav/lava_hiss_loop.wav"),
        ("a7_waterfall_loop", "Waterfall Roar (Seamless Loop)", "a7/wav/waterfall_loop.wav"),
    ]),
    ("A1 Regional Ambience Loops (Vertical Slice Regions)", [
        ("a7_valley_loop", "Temperate River Valley Ambience (Loop)", "a7/wav/ambience_temperate_valley_loop.wav"),
        ("a7_forest_loop", "Dense Forest Ambience (Loop)", "a7/wav/ambience_dense_forest_loop.wav"),
    ]),
]

CSS = """
:root {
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
}
* { box-sizing: border-box; }
body {
  margin: 0; font-family: "Segoe UI", system-ui, -apple-system, sans-serif;
  background: var(--bg); color: var(--text); line-height: 1.45;
}
header {
  background: #101312; border-bottom: 2px solid var(--border);
  padding: 16px 28px; position: sticky; top: 0; z-index: 20;
}
.kicker { color: var(--accent); font-size: 12px; font-weight: 700; letter-spacing: 0.08em; text-transform: uppercase; }
h1 { margin: 4px 0 4px; font-size: 24px; }
.sub { color: var(--muted); font-size: 13px; margin: 0 0 12px; }
nav { display: flex; flex-wrap: wrap; gap: 8px; align-items: center; }
nav a {
  text-decoration: none; color: var(--text); background: var(--panel);
  border: 1px solid var(--border); padding: 6px 12px; border-radius: 6px; font-size: 13px; font-weight: 600;
}
nav a.active { border-color: var(--accent); color: var(--accent); background: #262219; }
.toolbar { margin-left: auto; display: flex; gap: 8px; flex-wrap: wrap; }
button {
  background: var(--panel-alt); color: var(--text); border: 1px solid var(--border);
  padding: 6px 12px; border-radius: 6px; cursor: pointer; font-size: 12px; font-weight: 600;
}
button.primary { border-color: var(--accent); color: var(--accent); }
button:hover { filter: brightness(1.15); }
main { max-width: 1560px; margin: 20px auto 60px; padding: 0 24px; }
.card {
  background: var(--panel); border: 1px solid var(--border); border-radius: 8px;
  padding: 16px; margin-bottom: 22px;
}
.card h2 { margin: 0 0 4px; font-size: 18px; }
.card p.desc { margin: 0 0 12px; color: var(--muted); font-size: 13px; }
.img-wrap {
  background: #101211; border: 1px solid #302d26; border-radius: 6px; overflow: hidden; cursor: zoom-in;
}
.img-wrap img { width: 100%; height: auto; display: block; image-rendering: pixelated; }
.review-row {
  display: flex; flex-wrap: wrap; gap: 12px; margin-top: 12px; align-items: flex-start;
}
.status-group { display: flex; flex-wrap: wrap; gap: 6px; }
.status-btn {
  padding: 5px 10px; border-radius: 5px; font-size: 12px; border: 1px solid var(--border);
  background: #181c1b; color: var(--muted);
}
.status-btn.selected[data-val="Approve"] { background: #1e3322; color: #9ee0a3; border-color: var(--good); }
.status-btn.selected[data-val="Approve w/ tweaks"] { background: #332a19; color: #f2cb84; border-color: var(--warn); }
.status-btn.selected[data-val="Revise"] { background: #38231b; color: #f4a482; border-color: var(--warn); }
.status-btn.selected[data-val="Reject"] { background: #3a1c1c; color: #f2948a; border-color: var(--bad); }
.status-btn.selected[data-val="Pending"] { background: #262a28; color: var(--text); border-color: var(--accent-dim); }
textarea.comment {
  flex: 1 1 420px; min-height: 54px; background: #121514; color: var(--text);
  border: 1px solid var(--border); border-radius: 6px; padding: 8px 10px; font-family: inherit; font-size: 13px;
}
.grid-2 { display: grid; grid-template-columns: repeat(auto-fit, minmax(340px, 1fr)); gap: 14px; }
.audio-item { background: #181c1b; border: 1px solid var(--border); border-radius: 6px; padding: 12px; }
.audio-item h3 { margin: 0 0 6px; font-size: 14px; display: flex; justify-content: space-between; }
.audio-item span.meta { color: var(--accent); font-size: 12px; font-weight: 400; }
audio { width: 100%; margin: 6px 0 8px; height: 34px; }
#lightbox {
  display: none; position: fixed; inset: 0; background: rgba(10, 12, 11, 0.94); z-index: 100;
  padding: 20px; flex-direction: column; align-items: center; justify-content: center;
}
#lightbox.open { display: flex; }
#lightbox img { max-width: 96vw; max-height: 85vh; border: 1px solid var(--accent); image-rendering: pixelated; }
#lightbox.smooth img { image-rendering: auto; }
#lightbox .lb-bar { margin-top: 10px; display: flex; gap: 10px; align-items: center; color: var(--text); font-size: 13px; }
table.summary { width: 100%; border-collapse: collapse; font-size: 13px; }
table.summary th, table.summary td { border-bottom: 1px solid var(--border); padding: 9px 10px; text-align: left; }
table.summary th { color: var(--accent); }
.pill { display: inline-block; padding: 2px 8px; border-radius: 99px; font-size: 11px; border: 1px solid var(--border); }
"""

JS = """
const STORE_KEY = 'cf_ga_wave1_reviews_v1';
function loadStore() {
  try { return JSON.parse(localStorage.getItem(STORE_KEY) || '{}'); } catch { return {}; }
}
function saveStore(data) { localStorage.setItem(STORE_KEY, JSON.stringify(data)); }

function initReviewWidgets() {
  const store = loadStore();
  document.querySelectorAll('[data-review-id]').forEach(box => {
    const id = box.dataset.reviewId;
    const entry = store[id] || { status: 'Pending', comment: '', title: box.dataset.title || id };
    const ta = box.querySelector('textarea.comment');
    if (ta) {
      ta.value = entry.comment || '';
      ta.addEventListener('input', () => {
        const s = loadStore();
        s[id] = { ...(s[id] || {}), title: box.dataset.title || id, status: (s[id] && s[id].status) || 'Pending', comment: ta.value };
        saveStore(s);
        refreshOverviewTable();
      });
    }
    box.querySelectorAll('.status-btn').forEach(btn => {
      if (btn.dataset.val === entry.status) btn.classList.add('selected');
      btn.addEventListener('click', () => {
        box.querySelectorAll('.status-btn').forEach(b => b.classList.remove('selected'));
        btn.classList.add('selected');
        const s = loadStore();
        s[id] = { ...(s[id] || {}), title: box.dataset.title || id, status: btn.dataset.val, comment: ta ? ta.value : '' };
        saveStore(s);
        refreshOverviewTable();
      });
    });
  });
  refreshOverviewTable();
}

function refreshOverviewTable() {
  const store = loadStore();
  document.querySelectorAll('[data-summary-id]').forEach(row => {
    const id = row.dataset.summaryId;
    const entry = store[id] || { status: 'Pending', comment: '' };
    const st = row.querySelector('.sum-status');
    const cm = row.querySelector('.sum-comment');
    if (st) st.textContent = entry.status || 'Pending';
    if (cm) cm.textContent = entry.comment || '—';
  });
}

function copyMarkdownSummary() {
  const store = loadStore();
  const lines = ['# Christ Fallow — GA Wave 1 Owner Review Notes', ''];
  ALL_ITEMS.forEach(item => {
    const e = store[item.id] || { status: 'Pending', comment: '' };
    lines.push('- **' + item.batch + ' / ' + item.title + '** (`' + item.id + '`): **' + e.status + '**' + (e.comment ? ' — ' + e.comment.replace(/\n+/g, ' ') : ''));
  });
  const text = lines.join('\\n');
  if (navigator.clipboard && navigator.clipboard.writeText) {
    navigator.clipboard.writeText(text).then(() => alert('Copied Markdown review summary to clipboard!'));
  } else {
    prompt('Copy Markdown review notes:', text);
  }
}

function downloadReviewJson() {
  const store = loadStore();
  const blob = new Blob([JSON.stringify(store, null, 2)], { type: 'application/json' });
  const a = document.createElement('a');
  a.href = URL.createObjectURL(blob);
  a.download = 'ga-wave1-owner-review.json';
  a.click();
}

function openLightbox(src, caption) {
  const lb = document.getElementById('lightbox');
  lb.querySelector('img').src = src;
  lb.querySelector('.lb-cap').textContent = caption;
  lb.classList.add('open');
}
function closeLightbox() { document.getElementById('lightbox').classList.remove('open'); }
function togglePixelated() { document.getElementById('lightbox').classList.toggle('smooth'); }

window.addEventListener('DOMContentLoaded', initReviewWidgets);
window.addEventListener('keydown', e => { if (e.key === 'Escape') closeLightbox(); });
"""


def _wav_duration(rel_path: str) -> str:
    p = ROOT / rel_path
    if not p.exists():
        return "0.00s"
    with wave.open(str(p), "rb") as wf:
        return f"{wf.getnframes() / max(1, wf.getframerate()):.2f}s"


def _review_controls(item_id: str, title: str) -> str:
    statuses = ["Pending", "Approve", "Approve w/ tweaks", "Revise", "Reject"]
    btns = "".join(
        f'<button type="button" class="status-btn" data-val="{html.escape(st)}">{html.escape(st)}</button>'
        for st in statuses
    )
    return (
        f'<div class="review-row" data-review-id="{html.escape(item_id)}" data-title="{html.escape(title)}">'
        f'<div class="status-group">{btns}</div>'
        f'<textarea class="comment" placeholder="Owner notes / tweaks for {html.escape(title)}..."></textarea>'
        f'</div>'
    )


def _nav_html(active_slug: str) -> str:
    links = []
    for p in PAGES:
        cls = ' class="active"' if p["slug"] == active_slug else ""
        links.append(f'<a href="{p["slug"]}.html"{cls}>{html.escape(p["title"])}</a>')
    return "".join(links)


def _all_items_json() -> str:
    flat = []
    for p in PAGES:
        for item_id, title, _, _ in p["items"]:
            flat.append({"id": item_id, "batch": p["title"], "title": title})
    for gname, clips in AUDIO_GROUPS:
        for cid, ctitle, _ in clips:
            flat.append({"id": cid, "batch": f"A7 / {gname}", "title": ctitle})
    return json.dumps(flat)


def render_page(page: dict) -> str:
    slug = page["slug"]
    body_parts = []
    if slug == "index":
        body_parts.append(
            '<div class="card">'
            '<h2>Wave 1 Gallery Scope & Guardrails</h2>'
            '<p class="desc">All assets below are Concept / Blockout stage on branch <code>overhaul-assets</code>. '
            'No final exports have been written to <code>assets/</code> (waiting on Phase O0 asset contracts, binary policy, and your explicit approval). '
            'Click any image to zoom full-screen and toggle Pixelated vs Smooth filtering. Your comments and verdicts save locally in this browser.</p>'
            '<table class="summary"><thead><tr><th>Batch</th><th>Item</th><th>Verdict</th><th>Notes</th></tr></thead><tbody>'
        )
        for p in PAGES:
            if not p["items"]:
                continue
            for item_id, title, _, _ in p["items"]:
                body_parts.append(
                    f'<tr data-summary-id="{html.escape(item_id)}">'
                    f'<td><a style="color:var(--accent)" href="{p["slug"]}.html">{html.escape(p["title"])}</a></td>'
                    f'<td>{html.escape(title)}</td>'
                    f'<td><span class="pill sum-status">Pending</span></td>'
                    f'<td class="sum-comment" style="color:var(--muted)">—</td></tr>'
                )
        for gname, clips in AUDIO_GROUPS:
            for cid, ctitle, _ in clips:
                body_parts.append(
                    f'<tr data-summary-id="{html.escape(cid)}">'
                    f'<td><a style="color:var(--accent)" href="a7.html">A7 — {html.escape(gname)}</a></td>'
                    f'<td>{html.escape(ctitle)}</td>'
                    f'<td><span class="pill sum-status">Pending</span></td>'
                    f'<td class="sum-comment" style="color:var(--muted)">—</td></tr>'
                )
        body_parts.append('</tbody></table></div>')
    else:
        for item_id, title, rel_img, desc in page["items"]:
            esc_title = html.escape(title)
            esc_src = html.escape(rel_img)
            body_parts.append(
                f'<section class="card">'
                f'<h2>{esc_title}</h2>'
                f'<p class="desc">{html.escape(desc)}</p>'
                f'<div class="img-wrap" onclick="openLightbox(\'{esc_src}\', \'{esc_title}\')">'
                f'<img src="{esc_src}" alt="{esc_title}">'
                f'</div>'
                f'{_review_controls(item_id, title)}'
                f'</section>'
            )
        if slug == "a7":
            for gname, clips in AUDIO_GROUPS:
                cards = []
                for cid, ctitle, rel_wav in clips:
                    dur = _wav_duration(rel_wav)
                    loop_attr = " loop" if "loop" in rel_wav else ""
                    cards.append(
                        f'<div class="audio-item">'
                        f'<h3><span>{html.escape(ctitle)}</span><span class="meta">{dur}</span></h3>'
                        f'<audio controls preload="metadata"{loop_attr} src="{html.escape(rel_wav)}"></audio>'
                        f'{_review_controls(cid, ctitle)}'
                        f'</div>'
                    )
                body_parts.append(
                    f'<section class="card"><h2>{html.escape(gname)}</h2>'
                    f'<div class="grid-2">{"".join(cards)}</div></section>'
                )

    return f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Christ Fallow GA Wave 1 — {html.escape(page["title"])}</title>
<style>{CSS}</style>
</head>
<body>
<header>
  <div class="kicker">Christ Fallow / Overhaul Gallery GA — Wave 1 (Concept &amp; Blockout)</div>
  <h1>{html.escape(page["title"])}</h1>
  <p class="sub">{html.escape(page["subtitle"])}</p>
  <nav>
    {_nav_html(slug)}
    <div class="toolbar">
      <button type="button" class="primary" onclick="copyMarkdownSummary()">Copy All Review Notes (Markdown)</button>
      <button type="button" onclick="downloadReviewJson()">Download Review JSON</button>
    </div>
  </nav>
</header>
<main>
  {"".join(body_parts)}
</main>
<div id="lightbox" onclick="if(event.target===this) closeLightbox()">
  <img src="" alt="Preview">
  <div class="lb-bar">
    <span class="lb-cap"></span>
    <button type="button" onclick="togglePixelated()">Toggle Pixelated / Smooth</button>
    <button type="button" onclick="closeLightbox()">Close (Esc)</button>
  </div>
</div>
<script>
const ALL_ITEMS = {_all_items_json()};
{JS}
</script>
</body>
</html>
"""


def main() -> None:
    ROOT.mkdir(parents=True, exist_ok=True)
    for page in PAGES:
        out_html = ROOT / f'{page["slug"]}.html'
        out_html.write_text(render_page(page), encoding="utf-8")
        print(f"Wrote gallery page: {out_html}")


if __name__ == "__main__":
    main()
