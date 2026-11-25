"""Compose Wave 8 Contact Sheets & Multi-Page Commentable Gallery (GA-Wave8).

Generates 7 x 1600px contact sheets in captures/galleries/ga-wave8/sheets/
and publishes index.html + wave8a.html + wave8b.html + wave8c.html + wave8d.html.

Run:
  python tools/assets/overhaul/compose_w8_gallery.py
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

OUT_DIR = pau.REPO_ROOT / "captures" / "galleries" / "ga-wave8"
RAW = OUT_DIR / "raw"
SHEETS = OUT_DIR / "sheets"
AUDIO_DIR = OUT_DIR / "audio"


def _load_glb_report() -> dict[str, dict]:
    rpt_path = OUT_DIR / "o0_contract_report.json"
    if not rpt_path.exists():
        return {}
    data = json.loads(rpt_path.read_text(encoding="utf-8"))
    return {item["file"]: item for item in data.get("files", [])}


def _badge(rpt: dict[str, dict], stem: str) -> str:
    ent = rpt.get(f"{stem}.glb")
    if not ent:
        return "Not validated"
    st = "PASS" if ent["pass"] else "FAIL"
    return f"[{st}] {ent.get('tris', 0)} tris | {ent['bytes'] / 1024:.1f} KB"


def _paste_card(
    sheet: Image.Image,
    draw: ImageDraw.ImageDraw,
    box: tuple[int, int, int, int],
    img_name: str,
    title: str,
    sub: str,
    accent: bool = False,
) -> None:
    inner = pau.draw_card(draw, box, title, sub, accent=accent)
    p = RAW / img_name
    assert p.exists(), f"Missing rendered preview: {p}"
    img = pau.apply_psx_filter(Image.open(p).convert("RGB"), downscale=2, levels=16)
    pau.paste_fit(sheet, img, inner, nearest=False)


def _grid_sheet(
    rpt: dict[str, dict],
    kicker: str,
    title: str,
    subtitle: str,
    cards: list[tuple[str, str, str, bool]],
    cols: int,
    out_name: str,
) -> Path:
    rows = (len(cards) + cols - 1) // cols
    W = 1600
    card_h = 285 if cols == 3 else (255 if cols == 4 else 270)
    H = 124 + rows * (card_h + 14) + 46
    s, d, y_top = pau.make_sheet(W, H, kicker, title, subtitle)
    gap = 16
    cw = (W - 56 - gap * (cols - 1)) // cols
    for idx, (stem, img_name, label, accent) in enumerate(cards):
        r, c = divmod(idx, cols)
        bx = 28 + c * (cw + gap)
        by = y_top + r * (card_h + 14)
        _paste_card(s, d, (bx, by, bx + cw, by + card_h), img_name, label, _badge(rpt, stem), accent=accent)
    pau.draw_footer(d, W, H, "Christ Fallow / Wave 8 Staging Gallery (0 B in assets/) — Pending Owner Review")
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

    # 1. Compose 7 contact sheets
    _grid_sheet(
        rpt,
        "WAVE 8A — SIGNATURE RESOURCES (5)",
        "Crown Ridges Missing Signature Resource Nodes (1:1 Crag-Born Scale)",
        "River Clay (Valley), Heartwood (Forest), Red Ochre (Canyon), Chert (Peaks), Bog Iron (Marsh) — all <= 250 tris.",
        [
            ("resource_river_clay", "w8a_resource_river_clay.png", "River Clay (Awakening Valley)", True),
            ("resource_heartwood", "w8a_resource_heartwood.png", "Heartwood (Sunbough Forest)", True),
            ("resource_red_ochre", "w8a_resource_red_ochre.png", "Red Ochre (Splitstone Canyon)", True),
            ("resource_chert", "w8a_resource_chert.png", "Chert Seam (Crown Peaks)", False),
            ("resource_bog_iron", "w8a_resource_bog_iron.png", "Bog Iron (Siltfen Marsh)", False),
        ],
        3,
        "w8a_resources.png",
    )

    _grid_sheet(
        rpt,
        "WAVE 8A — BIOME FLORA (1/2)",
        "Valley, Forest, Shore & Highland Flora (2 Props Per Region)",
        "Canopy Giant exports split Base_Trunk + Canopy_Crown for command-zoom canopy cut-away.",
        [
            ("flora_valley_oak", "w8a_flora_valley_oak.png", "Valley: Broad Oak", False),
            ("flora_valley_meadow_tuft", "w8a_flora_valley_meadow_tuft.png", "Valley: Meadow Tuft", False),
            ("flora_forest_canopy_giant", "w8a_flora_forest_canopy_giant.png", "Forest: Canopy Giant (Cut-Away)", True),
            ("flora_forest_fern_cluster", "w8a_flora_forest_fern_cluster.png", "Forest: Fern Cluster", False),
            ("flora_shore_willow", "w8a_flora_shore_willow.png", "Shore: Weeping Willow", False),
            ("flora_shore_driftwood", "w8a_flora_shore_driftwood.png", "Shore: Bleached Driftwood", False),
            ("flora_highland_juniper", "w8a_flora_highland_juniper.png", "Highlands: Scrub Juniper", False),
            ("flora_highland_heather", "w8a_flora_highland_heather.png", "Highlands: Heather Mound", False),
        ],
        4,
        "w8a_flora_1.png",
    )

    _grid_sheet(
        rpt,
        "WAVE 8A — BIOME FLORA (2/2)",
        "Badlands, Canyon, Crown Peaks & Siltfen Marsh Flora",
        "Flat-shaded PSX silhouettes matching all 8 Crown Ridges biomes.",
        [
            ("flora_badlands_snag", "w8a_flora_badlands_snag.png", "Badlands: Charred Snag", False),
            ("flora_badlands_fumarole", "w8a_flora_badlands_fumarole.png", "Badlands: Sulfur Fumarole", True),
            ("flora_canyon_cedar", "w8a_flora_canyon_cedar.png", "Canyon: Red-Rock Cedar", False),
            ("flora_canyon_hoodoo", "w8a_flora_canyon_hoodoo.png", "Canyon: Sandstone Hoodoo", False),
            ("flora_peaks_alpine_fir", "w8a_flora_peaks_alpine_fir.png", "Peaks: Snow Alpine Fir", True),
            ("flora_peaks_ice_talus", "w8a_flora_peaks_ice_talus.png", "Peaks: Ice & Slate Talus", False),
            ("flora_marsh_cypress", "w8a_flora_marsh_cypress.png", "Marsh: Swamp Cypress", False),
            ("flora_marsh_mushrooms", "w8a_flora_marsh_mushrooms.png", "Marsh: Bog Log & Fungi", False),
        ],
        4,
        "w8a_flora_2.png",
    )

    _grid_sheet(
        rpt,
        "WAVE 8B — TRIBESMAN MODULAR VARIATIONS (9)",
        "Head & Chest Socket Props for Age, Rank (II–V), Shaman, Arena & Wounds",
        "Attached to native 17-bone Head/Chest sockets on Crag-Born, Goliath, and Stalker.",
        [
            ("gear_var_elder_beard", "w8b_gear_var_elder_beard.png", "Elder Braided Beard", False),
            ("gear_var_shaman_antlers", "w8b_gear_var_shaman_antlers.png", "Shaman Stag Antlers", True),
            ("gear_var_war_mask", "w8b_gear_var_war_mask.png", "Tribal War Mask", False),
            ("gear_var_rank2_necklace", "w8b_gear_var_rank2_necklace.png", "Rank II Fang Necklace", False),
            ("gear_var_rank3_crest", "w8b_gear_var_rank3_crest.png", "Rank III Faction Crest", True),
            ("gear_var_rank4_browband", "w8b_gear_var_rank4_browband.png", "Rank IV Horned Brow", False),
            ("gear_var_rank5_mantle", "w8b_gear_var_rank5_mantle.png", "Rank V Trophy Mantle", True),
            ("gear_var_arena_laurel", "w8b_gear_var_arena_laurel.png", "Arena Champion Laurel", False),
            ("gear_var_wound_sling", "w8b_gear_var_wound_sling.png", "Convalescent Wound Sling", False),
        ],
        3,
        "w8b_variations.png",
    )

    _grid_sheet(
        rpt,
        "WAVE 8B — MISSING ROLE & O4B TRAVELLING-GROUP KITS (9)",
        "Farmer, Herder, Wood/Stone/Food Porter Packs, Scout Cloak & Warband Banner",
        "Porter cargo packs make O4b caravans readable at range; FactionTrim marks banners & cloaks.",
        [
            ("gear_farmer_hoe", "w8b_gear_farmer_hoe.png", "Farmer Antler Hoe", False),
            ("gear_farmer_pouch", "w8b_gear_farmer_pouch.png", "Farmer Seed Pouch", False),
            ("gear_herder_crook", "w8b_gear_herder_crook.png", "Herder Tamer Crook", False),
            ("gear_herder_rope", "w8b_gear_herder_rope.png", "Herder Rope & Satchel", False),
            ("gear_porter_pack_wood", "w8b_gear_porter_pack_wood.png", "Porter Pack: Timber", True),
            ("gear_porter_pack_stone", "w8b_gear_porter_pack_stone.png", "Porter Pack: Stone/Flint", False),
            ("gear_porter_pack_food", "w8b_gear_porter_pack_food.png", "Porter Pack: Grain/Food", False),
            ("gear_scout_cloak", "w8b_gear_scout_cloak.png", "Scout Hooded Cloak", True),
            ("gear_warband_banner", "w8b_gear_warband_banner.png", "Warband Standard Banner", True),
        ],
        3,
        "w8b_role_kits.png",
    )

    _grid_sheet(
        rpt,
        "WAVE 8C — TERRITORY TOTEMS & ROADSIDE MICRO-POIS (12)",
        "6 Lineage Border Totems + 6 Roadside Micro-POIs (All with Collider-convcolonly)",
        "Petroglyph slab includes direct-child Interact empty for discovery/XP triggers.",
        [
            ("poi_totem_goliath", "w8c_poi_totem_goliath.png", "Totem: Crag-Goliath", True),
            ("poi_totem_swift_kin", "w8c_poi_totem_swift_kin.png", "Totem: Swift-Kin", False),
            ("poi_totem_stalker", "w8c_poi_totem_stalker.png", "Totem: Sun-Stalker", True),
            ("poi_totem_crag_born", "w8c_poi_totem_crag_born.png", "Totem: Crag-Born", False),
            ("poi_totem_ash_walker", "w8c_poi_totem_ash_walker.png", "Totem: Ash-Walker", True),
            ("poi_totem_fen_tidal", "w8c_poi_totem_fen_tidal.png", "Totem: Fen-Tidal", False),
            ("poi_trail_cairn", "w8c_poi_trail_cairn.png", "POI: Trail Cairn", False),
            ("poi_warning_pike", "w8c_poi_warning_pike.png", "POI: Skull Warning Pike", False),
            ("poi_petroglyph_slab", "w8c_poi_petroglyph_slab.png", "POI: Petroglyph Slab (+Interact)", True),
            ("poi_abandoned_camp", "w8c_poi_abandoned_camp.png", "POI: Abandoned Camp", False),
            ("poi_overturned_sled", "w8c_poi_overturned_sled.png", "POI: Overturned Bone Sled", False),
            ("poi_mammoth_ribcage", "w8c_poi_mammoth_ribcage.png", "POI: Bleaching Ribcage", False),
        ],
        4,
        "w8c_totems_pois.png",
    )

    _grid_sheet(
        rpt,
        "WAVE 8C — SETTLEMENT LIFE & CAMP CLUTTER (6)",
        "Tanning Rack, Drying Rack, Firewood, Clay Pots, Knapping Anvil & Camp Brazier",
        "Decorative props <= 260 tris; Camp Brazier includes FX_Ember & CampfireLight anchors.",
        [
            ("clutter_tanning_rack", "w8c_clutter_tanning_rack.png", "Hide Tanning Rack", False),
            ("clutter_drying_rack", "w8c_clutter_drying_rack.png", "Fish & Meat Drying Rack", False),
            ("clutter_firewood_stack", "w8c_clutter_firewood_stack.png", "Stacked Firewood Pile", False),
            ("clutter_clay_pots", "w8c_clutter_clay_pots.png", "Clay Pots & Basket", False),
            ("clutter_knapping_anvil", "w8c_clutter_knapping_anvil.png", "Flint Knapping Anvil", False),
            ("clutter_camp_brazier", "w8c_clutter_camp_brazier.png", "Night Camp Brazier (+FX_Ember)", True),
        ],
        3,
        "w8c_clutter.png",
    )

    # 2. Build multi-page HTML gallery
    audio_manifest = json.loads((AUDIO_DIR / "audio_manifest.json").read_text(encoding="utf-8"))
    vg_preview = json.loads((AUDIO_DIR / "variant_groups_preview.json").read_text(encoding="utf-8"))

    pages = [
        ("index", "Overview & Checklist", "Summary of all 57 Wave 8 GLBs + 20 Wave 8D audio files (0 B added to assets/).", []),
        ("wave8a", "8A — Flora & Resources", "5 Crown Ridges signature resources + 16 biome flora props (2 per region).", [
            ("w8a_resources", "5 Signature Resource Nodes (<= 250 tris)", "sheets/w8a_resources.png", "River Clay, Heartwood, Red Ochre, Chert, and Bog Iron sized 1:1 against Crag-Born."),
            ("w8a_flora_1", "Biome Flora 1/2 — Valley, Forest, Shore & Highlands", "sheets/w8a_flora_1.png", "Includes Sunbough Canopy Giant with split Base_Trunk + Canopy_Crown."),
            ("w8a_flora_2", "Biome Flora 2/2 — Badlands, Canyon, Peaks & Marsh", "sheets/w8a_flora_2.png", "Volcanic snags/fumaroles, red-rock cedars/hoodoos, alpine firs/ice, marsh cypress/fungi."),
        ]),
        ("wave8b", "8B — Tribesman Kits", "9 modular character/rank/wound socket props + 9 missing role & O4b porter kits.", [
            ("w8b_variations", "9 Modular Character, Rank (II–V) & Wound Variations", "sheets/w8b_variations.png", "Mounted at native Head & Chest bone sockets on Crag-Born, Goliath, and Stalker."),
            ("w8b_role_kits", "9 Farmer, Herder, Porter, Scout & Banner Kits", "sheets/w8b_role_kits.png", "O4b timber/stone/food porter packs + Farmer/Herder tools + Squad Banner."),
        ]),
        ("wave8c", "8C — POIs & Clutter", "6 lineage territory totems + 6 roadside micro-POIs + 6 camp clutter props.", [
            ("w8c_totems_pois", "6 Lineage Border Totems & 6 Roadside Micro-POIs", "sheets/w8c_totems_pois.png", "All carry Collider-convcolonly; Petroglyph Slab adds Interact."),
            ("w8c_clutter", "6 Settlement Life & Camp Clutter Props", "sheets/w8c_clutter.png", "Tanning/drying racks, firewood, clay pots, knapping anvil, and night brazier."),
        ]),
        ("wave8d", "8D — Voices & OGG Loops", "10 new caveman voice takes (rally, cheer, tired) + 10 O0-compliant stereo .ogg ambience/hazard loops.", [
            ("w8d_waveforms", "Wave 8D Audio Waveforms (10 Voices + 10 OGG Loops)", "audio/ga_w8d_waveforms.png", "Voices normalized to -16 dBFS RMS; OGG loops at -24 / -22 dBFS RMS."),
        ]),
    ]

    all_items = []
    for slug, ptitle, _, cards in pages:
        for cid, ctitle, _, _ in cards:
            all_items.append({"id": cid, "group": ptitle, "title": ctitle})
    for v in audio_manifest["voices"]:
        all_items.append({"id": v["id"], "group": f'8D / {v["cue"]}', "title": f'{v["filename"]} — {v["title"]}'})
    for lp in audio_manifest["loops"]:
        all_items.append({"id": lp["id"], "group": f'8D / {lp["family"]} (.ogg)', "title": f'{lp["filename"]} — {lp["title"]}'})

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
button.active-rate { border-color:var(--accent); color:var(--accent); background:#2b2418; }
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
const STORE_KEY = 'cf_ga_wave8_reviews_v1';
let currentRate = 1.0;

function applyRateToAudio(a) {{
  if (a.dataset.cue) {{
    a.preservesPitch = false;
    a.mozPreservesPitch = false;
    a.webkitPreservesPitch = false;
    a.playbackRate = currentRate;
  }}
}}
document.querySelectorAll('[data-rate]').forEach(btn => btn.addEventListener('click', () => {{
  currentRate = parseFloat(btn.dataset.rate || '1.0');
  document.querySelectorAll('[data-rate]').forEach(b => b.classList.remove('active-rate'));
  btn.classList.add('active-rate');
  document.querySelectorAll('audio').forEach(applyRateToAudio);
}}));
document.querySelectorAll('audio').forEach(a => a.addEventListener('play', () => applyRateToAudio(a)));
document.querySelectorAll('[data-rand-cue]').forEach(btn => btn.addEventListener('click', () => {{
  const cue = btn.dataset.randCue;
  const auds = [...document.querySelectorAll(`audio[data-cue="${{cue}}"]`)];
  document.querySelectorAll('audio').forEach(a => {{ a.pause(); a.currentTime = 0; }});
  const pick = auds[Math.floor(Math.random() * auds.length)];
  const lbl = document.querySelector(`[data-picked-for="${{cue}}"]`);
  if (lbl && pick) lbl.textContent = 'Playing ' + pick.dataset.file + ' (' + currentRate.toFixed(2) + 'x)';
  if (pick) {{ applyRateToAudio(pick); pick.play(); }}
}}));
function loadStore() {{ try {{ return JSON.parse(localStorage.getItem(STORE_KEY) || '{{}}'); }} catch {{ return {{}}; }} }}
function saveStore(data) {{ localStorage.setItem(STORE_KEY, JSON.stringify(data)); }}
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
  const lines = ['# Christ Fallow — Gallery GA-Wave8 Review Notes', ''];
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
  const a = document.createElement('a'); a.href = URL.createObjectURL(blob); a.download = 'ga-wave8-owner-review.json'; a.click();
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
            body.append(
                f'<section class="card"><h2>Wave 8 Staging Scope (Pending Owner Review)</h2>'
                f'<p class="desc">57 O0-validated GLBs ({glb_total_kb:.1f} KB) + 10 extra caveman voice WAVs + 10 stereo .ogg loops staged in <code>captures/galleries/ga-wave8/</code> (0 B added to tracked <code>assets/</code>).</p>'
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
            if slug == "wave8d":
                body.append(
                    '<section class="card"><h2>Body Pitch Preview (O13 Step 4) &amp; Random Audition</h2>'
                    '<div style="display:flex;flex-wrap:wrap;gap:6px;margin-bottom:10px;">'
                    '<button type="button" data-rate="0.82">0.82&times; Goliath</button>'
                    '<button type="button" data-rate="0.90">0.90&times; Adult Man</button>'
                    '<button type="button" class="active-rate" data-rate="1.00">1.00&times; Base</button>'
                    '<button type="button" data-rate="1.15">1.15&times; Woman</button>'
                    '<button type="button" data-rate="1.25">1.25&times; Swift-Kin</button>'
                    '<button type="button" data-rate="1.40">1.40&times; Child</button>'
                    '</div>'
                    '<div style="display:flex;flex-wrap:wrap;gap:10px;">'
                    '<button type="button" class="primary" data-rand-cue="voice_rally">Play Random voice_rally</button><span class="meta" data-picked-for="voice_rally"></span>'
                    '<button type="button" class="primary" data-rand-cue="voice_cheer">Play Random voice_cheer</button><span class="meta" data-picked-for="voice_cheer"></span>'
                    '<button type="button" class="primary" data-rand-cue="voice_tired">Play Random voice_tired</button><span class="meta" data-picked-for="voice_tired"></span>'
                    '</div></section>'
                )
                vcards = "".join(
                    f'<div class="audio-item"><h3><span>{html.escape(v["title"])}</span>'
                    f'<span class="meta">{v["seconds"]:.2f}s · {v["rms_dbfs"]:.1f} dBFS · {v["bytes"]/1024:.1f} KB</span></h3>'
                    f'<p class="desc"><code>{html.escape(v["filename"])}</code> — {html.escape(v["description"])}</p>'
                    f'<audio controls preload="metadata" data-cue="{html.escape(v["cue"])}" data-file="{html.escape(v["filename"])}" src="audio/{html.escape(v["filename"])}"></audio>'
                    f'{_review_row(v["id"], v["filename"])}</div>'
                    for v in audio_manifest["voices"]
                )
                lcards = "".join(
                    f'<div class="audio-item"><h3><span>{html.escape(lp["title"])}</span>'
                    f'<span class="meta">{lp["seconds"]:.1f}s · {lp["rms_dbfs"]:.1f} dBFS · {lp["bytes"]/1024:.1f} KB</span></h3>'
                    f'<p class="desc"><code>{html.escape(lp["filename"])}</code> (44.1 kHz stereo Ogg Vorbis)</p>'
                    f'<audio controls loop preload="metadata" src="audio/{html.escape(lp["filename"])}"></audio>'
                    f'{_review_row(lp["id"], lp["filename"])}</div>'
                    for lp in audio_manifest["loops"]
                )
                body.append(f'<section class="card"><h2>10 New Voice Takes</h2><div class="grid-2">{vcards}</div></section>')
                body.append(f'<section class="card"><h2>10 Seamless Regional &amp; Hazard .ogg Loops</h2><div class="grid-2">{lcards}</div></section>')
                body.append(f'<section class="card"><h2>Proposed <code>variant_groups.json</code> Expansion</h2><pre class="json-box">{html.escape(json.dumps(vg_preview, indent=2))}</pre></section>')

        page_html = f"""<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Christ Fallow GA-Wave8 — {html.escape(ptitle)}</title>
<style>{css}</style>
</head>
<body>
<header>
  <div class="kicker">Christ Fallow / Overhaul Gallery GA-Wave8 (Staged)</div>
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
        # Verify script regex hygiene & relative src links
        script_m = re.search(r"<script>(.*)</script>", page_html, flags=re.DOTALL)
        assert script_m and "/\n" not in script_m.group(1)
        for src in re.findall(r'src="([^"]+)"', page_html):
            assert (OUT_DIR / src).exists(), f"Broken src in {out_html.name}: {src}"

    print(f"GALLERY GA-WAVE8 OK: 7 sheets + 5 HTML pages in {OUT_DIR}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
