"""Compose Wave 2 Blockout 3D sheets, build offline HTML hub, and copy sheets for review artifact."""

from __future__ import annotations

import argparse
import html
import json
import os
import shutil
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import psx_art_utils as u

W1_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave1-concept"
W2_ROOT = u.REPO_ROOT / "captures" / "galleries" / "ga-wave2-blockout"


def _load(p: Path) -> Image.Image:
    return Image.open(p).convert("RGB")


def compose_a5() -> None:
    raw = W2_ROOT / "a5" / "raw"
    w1_raw = W1_ROOT / "a5" / "raw"
    f_lbl = u.load_font(12, bold=True)

    # 1. Before/After + 1:1 Camp Context + PSX preview
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Blockout / Batch A5 — Outpost Stockade",
        "Alt A Timber Supply Stockade: Wave 1 vs Wave 2 + 1:1 Camp Context",
        "Refined rafters, lashings, sacks/logs, brazier flame/light anchors, and scale alongside Crag-Born, Sleeping Hut & Watchtower.",
    )
    c_top = u.draw_card(draw, (28, y0, w - 28, y0 + 340), "Before vs After (Wave 1 Alt A Concept -> Wave 2 Refined Stockade)")
    hw = (c_top[2] - c_top[0] - 24) // 3
    for i, (lbl, img) in enumerate([
        ("Wave 1 Concept (Alt A)", _load(w1_raw / "alt_a_tt_front34.png")),
        ("Wave 2 Refined (Alt A)", _load(raw / "a5_tt_front34.png")),
        ("Wave 2 PSX Ordered Dither", u.apply_psx_filter(_load(raw / "a5_tt_front34.png"), 3, 12)),
    ]):
        px = c_top[0] + i * (hw + 12)
        draw.text((px, c_top[1]), lbl, fill=u.TEXT_ACCENT if i > 0 else u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, img, (px, c_top[1] + 20, px + hw, c_top[3]), nearest=(i == 2))

    c_bot = u.draw_card(draw, (28, y0 + 356, w - 28, h - 42), "1:1 Camp Context Lineup (Watchtower + Crag-Born + Outpost Stockade + Sleeping Hut)", accent=True)
    bw = (c_bot[2] - c_bot[0] - 16) // 2
    camp = _load(raw / "a5_camp_context.png")
    draw.text((c_bot[0], c_bot[1]), "Clean 1:1 Context Lineup", fill=u.TEXT_MUTED, font=f_lbl)
    u.paste_fit(sheet, camp, (c_bot[0], c_bot[1] + 20, c_bot[0] + bw, c_bot[3]))
    draw.text((c_bot[0] + bw + 16, c_bot[1]), "PSX Ordered Dither Context", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(camp, 3, 12), (c_bot[0] + bw + 16, c_bot[1] + 20, c_bot[2], c_bot[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Blockout A5 / Staged GLB: outpost_stockade_w2_stages.glb")
    u.save_sheet(sheet, W2_ROOT / "a5" / "w2_a5_01_stockade_before_after_scale.png")

    # 2. Turntable + 4 Damage Stages
    w, h = 1600, 920
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Blockout / Batch A5 — Turntable & Stages",
        "Refined Stockade: 4-Angle Turntable & 4-Stage Destruction Contract",
        "Stage_Intact -> Stage_Damaged -> Stage_Critical -> Stage_Rubble + Collider-convcolonly + OutpostBrazierLight / FlameMesh.",
    )
    c1 = u.draw_card(draw, (28, y0, w - 28, y0 + 360), "4-Angle Turntable (Stage_Intact)")
    vw = (c1[2] - c1[0] - 36) // 4
    for i, (vk, vl) in enumerate([("front34", "Front 3/4"), ("side", "Side"), ("rear34", "Rear 3/4"), ("top", "Top-Down")]):
        vx = c1[0] + i * (vw + 12)
        draw.text((vx, c1[1]), vl, fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"a5_tt_{vk}.png"), (vx, c1[1] + 20, vx + vw, c1[3]))

    c2 = u.draw_card(draw, (28, y0 + 376, w - 28, h - 42), "Four-Stage Building Contract (100% -> <66% -> <33% -> Rubble)")
    for i, sl in enumerate(["Stage_Intact (100%)", "Stage_Damaged (<66%)", "Stage_Critical (<33%)", "Stage_Rubble (0%)"]):
        vx = c2[0] + i * (vw + 12)
        draw.text((vx, c2[1]), sl, fill=u.TEXT_ACCENT if i == 0 else u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"a5_stage_{i}.png"), (vx, c2[1] + 20, vx + vw, c2[3]))

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Blockout A5 / Ready for O0 contract verification")
    u.save_sheet(sheet, W2_ROOT / "a5" / "w2_a5_02_stockade_turntable_stages.png")


def compose_a6() -> None:
    raw = W2_ROOT / "a6" / "raw"
    w1_raw = W1_ROOT / "a6" / "raw"
    f_lbl = u.load_font(12, bold=True)

    # 1. Cross-Lineage Fit Check (Crag-Born vs Goliath vs Stalker)
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Blockout / Batch A6 — Cross-Lineage Fit",
        "Modular Zone Armour Across Lineages (Crag-Born, Goliath, Stalker)",
        "Proving shared 17-bone weights & proportions scale cleanly across broad, giant, and lean lineages at Close & 12m PSX zoom.",
    )
    rh = (h - y0 - 54 - 16) // 2
    lineages = [("crag_born", "Crag-Born (1.00x)"), ("goliath", "Goliath (1.10x / 1.15h)"), ("stalker", "Stalker (0.94w / 1.08h)")]
    for r, (lkey, ltitle) in enumerate([("mixed", "Mixed Loadout (Bone Helm T3 + Leather Torso T2 + Hide Arms T2 + Sash)"), ("hide_t3", "Padded Hide Tier III (Heavy Fur Cowl + Trim Sash)")]):
        by = y0 + r * (rh + 16)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), ltitle, accent=(r == 0))
        cw = (inner[2] - inner[0] - 24) // 3
        for c, (lin, lintitle) in enumerate(lineages):
            cx = inner[0] + c * (cw + 12)
            hw = (cw - 8) // 2
            draw.text((cx, inner[1]), f"{lintitle} Close / 12m PSX", fill=u.TEXT_ACCENT, font=f_lbl)
            u.paste_fit(sheet, _load(raw / f"fit_{lin}_{lkey}_close.png"), (cx, inner[1] + 20, cx + hw, inner[3]))
            u.paste_fit(sheet, u.apply_psx_filter(_load(raw / f"fit_{lin}_{lkey}_12m.png"), 3, 12), (cx + hw + 8, inner[1] + 20, cx + cw, inner[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Blockout A6 / 3 refined Tier III GLBs staged in ga-wave2-blockout/a6/glbs/")
    u.save_sheet(sheet, W2_ROOT / "a6" / "w2_a6_01_cross_lineage_fit.png")

    # 2. Before/After Readability + Embedded Projectiles
    w, h = 1600, 760
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Blockout / Batch A6 — Readability Refinement",
        "Wave 1 vs Wave 2 12m Silhouette Check & Embedded Projectiles",
        "Added high-contrast FactionTrim sash and enlarged Tier III fur cowl for stronger command-zoom readability.",
    )
    cw = (w - 84 - 28) // 3
    panels = [
        ("Wave 1 Mixed (12m PSX)", u.apply_psx_filter(_load(w1_raw / "zone_mixed_12m.png"), 3, 12), True),
        ("Wave 2 Refined Mixed (12m PSX)", u.apply_psx_filter(_load(raw / "fit_crag_born_mixed_12m.png"), 3, 12), True),
        ("Embedded Arrows & Javelin (Wave 2)", _load(raw / "a6_w2_embedded.png"), False),
    ]
    for i, (t, img, near) in enumerate(panels):
        bx = 28 + i * (cw + 28)
        inner = u.draw_card(draw, (bx, y0, bx + cw, h - 42), t, accent=(i == 1))
        u.paste_fit(sheet, img, inner, nearest=near)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Blockout A6 / Ready for O0 bone/socket contract finalization")
    u.save_sheet(sheet, W2_ROOT / "a6" / "w2_a6_02_before_after_and_projectiles.png")


def compose_vs() -> None:
    vs = W2_ROOT / "vs"
    f_lbl = u.load_font(12, bold=True)

    # 1. A1 Valley & Dense Forest 3D Blockouts
    w, h = 1600, 960
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Vertical Slice 3D Blockout / Batch A1",
        "Temperate River Valley & Dense Forest: 3D Flora & Rock Blockouts",
        "10 staged GLBs (trees, ferns, rock outcrops) compared 1:1 against Crag-Born + region diorama vignettes (Clean & PSX).",
    )
    rh = (h - y0 - 54 - 16) // 2
    for r, (rkey, rtitle) in enumerate([
        ("valley", "1. Temperate River Valley (Oak, Willow, Birch, Fern, Limestone) — 1:1 Lineup + Vignette"),
        ("forest", "2. Dense Forest (Tall Pine, Moss Snag, Cedar, Giant Fern, Granite) — 1:1 Lineup + Vignette"),
    ]):
        by = y0 + r * (rh + 16)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), rtitle, accent=(r == 0))
        cw = (inner[2] - inner[0] - 24) // 3
        lineup = _load(vs / "a1" / "raw" / f"a1_{rkey}_lineup.png")
        vig = _load(vs / "a1" / "raw" / f"a1_{rkey}_vignette.png")
        for c, (lbl, img, near) in enumerate([
            ("1:1 Scale vs Crag-Born", lineup, False),
            ("Region Cluster Vignette", vig, False),
            ("PSX Ordered Dither Check", u.apply_psx_filter(vig, 3, 12), True),
        ]):
            cx = inner[0] + c * (cw + 12)
            draw.text((cx, inner[1]), lbl, fill=u.TEXT_ACCENT if near else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, img, (cx, inner[1] + 20, cx + cw, inner[3]), nearest=near)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Vertical Slice A1 / 10 staged GLBs in ga-wave2-blockout/vs/a1/glbs/")
    u.save_sheet(sheet, vs / "w2_a1_valley_forest_3d_blockouts.png")

    # 2. A2 Shrines 3-State 3D Models
    w, h = 1600, 920
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Vertical Slice 3D Blockout / Batch A2",
        "Bone Shrine & Pagan Ritual Site: 3-State 3D Models (Armed / Dormant / Spent)",
        "Stage_Armed (shown 1:1 with Crag-Born), Stage_Dormant, and Stage_Spent + Collider-convcolonly.",
    )
    rh = (h - y0 - 54 - 16) // 2
    for r, (skey, stitle) in enumerate([
        ("bone_shrine_cairn", "Bone Shrine: Horned Cairn (bone_shrine_cairn_w2_stages.glb)"),
        ("ritual_site_ring", "Pagan Ritual Site: Standing-Stone Ring (ritual_site_ring_w2_stages.glb)"),
    ]):
        by = y0 + r * (rh + 16)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), stitle, accent=True)
        cw = (inner[2] - inner[0] - 36) // 4
        armed = _load(vs / "a2" / "raw" / f"{skey}_armed.png")
        for c, (lbl, img, near) in enumerate([
            ("Stage_Armed + 1:1 Tribesman", armed, False),
            ("Stage_Dormant", _load(vs / "a2" / "raw" / f"{skey}_dormant.png"), False),
            ("Stage_Spent", _load(vs / "a2" / "raw" / f"{skey}_spent.png"), False),
            ("Armed (PSX Dither Check)", u.apply_psx_filter(armed, 3, 12), True),
        ]):
            cx = inner[0] + c * (cw + 12)
            draw.text((cx, inner[1]), lbl, fill=u.TEXT_ACCENT if near else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, img, (cx, inner[1] + 20, cx + cw, inner[3]), nearest=near)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Vertical Slice A2 / Staged GLBs in ga-wave2-blockout/vs/a2/glbs/")
    u.save_sheet(sheet, vs / "w2_a2_shrines_3d_states.png")

    # 3. A3 Apex Creatures 3D Skinned Rigs + Hit Zones
    w, h = 1600, 1020
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Wave 2 Vertical Slice 3D Blockout / Batch A3",
        "Crowned Great-Stag & Shadow-Crest Stalker: Skinned Rigs, Signature Poses & Hit Zones",
        "Skinned wildlife GLBs (Idle, Walk, Run + Signature Attack) with translucent Head/Body/Legs hit-zone overlays and 1:1 lineup.",
    )
    a3_raw = vs / "a3" / "raw"
    for r, (ckey, ctitle, atk_lbl) in enumerate([
        ("apex_crowned_stag_w2", "Valley Apex: Crowned Great-Stag (apex_crowned_stag_w2.glb)", "AntlerGore Pose"),
        ("apex_shadow_stalker_w2", "Forest Apex: Shadow-Crest Stalker (apex_shadow_stalker_w2.glb)", "BleedPounce Pose"),
    ]):
        by = y0 + r * 280
        inner = u.draw_card(draw, (28, by, w - 28, by + 266), ctitle, accent=(r == 0))
        cw = (inner[2] - inner[0] - 48) // 5
        for c, (vk, vl, near) in enumerate([
            ("front34", "Front 3/4", False),
            ("side", "Side Profile", False),
            ("rear34", "Rear 3/4", False),
            ("attack", atk_lbl, False),
            ("hitzones", "Hit Zones (Y=Head G=Body R=Legs)", False),
        ]):
            cx = inner[0] + c * (cw + 12)
            draw.text((cx, inner[1]), vl, fill=u.TEXT_ACCENT if c >= 3 else u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, _load(a3_raw / f"{ckey}_{vk}.png"), (cx, inner[1] + 20, cx + cw, inner[3]), nearest=near)

    c_bot = u.draw_card(draw, (28, y0 + 560, w - 28, h - 42), "1:1 Scale Lineup: Crag-Born | Existing Deer | Crowned Great-Stag | Existing Dire Wolf | Shadow-Crest Stalker")
    bw = (c_bot[2] - c_bot[0] - 16) // 2
    lineup = _load(a3_raw / "a3_scale_lineup.png")
    draw.text((c_bot[0], c_bot[1]), "Clean 1:1 Scale Comparison", fill=u.TEXT_MUTED, font=f_lbl)
    u.paste_fit(sheet, lineup, (c_bot[0], c_bot[1] + 20, c_bot[0] + bw, c_bot[3]))
    draw.text((c_bot[0] + bw + 16, c_bot[1]), "PSX Ordered Dither Preview", fill=u.TEXT_ACCENT, font=f_lbl)
    u.paste_fit(sheet, u.apply_psx_filter(lineup, 3, 12), (c_bot[0] + bw + 16, c_bot[1] + 20, c_bot[2], c_bot[3]), nearest=True)

    u.draw_footer(draw, w, h, "Christ Fallow / Wave 2 Vertical Slice A3 / Ready for O0 creature hit-zone marker contract")
    u.save_sheet(sheet, vs / "w2_a3_apex_creatures_3d_blockouts.png")


def build_w2_html() -> None:
    import build_gallery as bg

    w2_pages = [
        {
            "slug": "index",
            "title": "Wave 2 Blockouts — Overview",
            "subtitle": "Stage 2 Blockouts (A4, A5, A6, A8) & Vertical Slice 3D Blockouts (A1–A3) on branch overhaul-assets.",
            "items": [],
        },
        {
            "slug": "a4",
            "title": "A4 — Map Art Blockout",
            "subtitle": "Locked Alt A Hide + Alt B Radar Vellum + Hatch A + Water A, 64x64 sprite atlases, and M25 scale/resolution tests.",
            "items": [
                ("w2_a4_style", "Locked Style Pack & 64x64 Sprite Atlases", "a4/w2_a4_01_locked_style_and_atlases.png",
                 "256x256 tileable bases + 30 pictograms & 14 overlays in manifest-indexed PNG atlases."),
                ("w2_a4_m25", "M25 Readability Across 90%/110% UI Scale & Resolutions", "a4/w2_a4_02_scale_and_res_readability.png",
                 "1280x720, 1600x900, and 1920x810 aspect tests with fog states, routes, and Radar."),
            ],
        },
        {
            "slug": "a5",
            "title": "A5 — Outpost Blockout",
            "subtitle": "Refined Alt A Timber Supply Stockade with rafters, lashings, crates/sacks, brazier anchors, and 4 damage stages.",
            "items": [
                ("w2_a5_ba", "Before/After & 1:1 Camp Context Lineup", "a5/w2_a5_01_stockade_before_after_scale.png",
                 "Wave 1 -> Wave 2 comparison alongside Watchtower, Crag-Born, and Sleeping Hut."),
                ("w2_a5_tt", "4-Angle Turntable & 4-Stage Destruction", "a5/w2_a5_02_stockade_turntable_stages.png",
                 "Stage_Intact through Stage_Rubble + Collider-convcolonly + light/flame anchors."),
            ],
        },
        {
            "slug": "a6",
            "title": "A6 — Combat Gear Blockout",
            "subtitle": "Refined silhouette trim & cross-lineage fit checks on Crag-Born, Goliath, and Stalker rigs.",
            "items": [
                ("w2_a6_fit", "Cross-Lineage Fit Check (Crag-Born / Goliath / Stalker)", "a6/w2_a6_01_cross_lineage_fit.png",
                 "Mixed T2/T3 and Padded Hide T3 loadouts checked close-up and at 12m PSX zoom."),
                ("w2_a6_ba", "Wave 1 vs Wave 2 Readability & Stuck Projectiles", "a6/w2_a6_02_before_after_and_projectiles.png",
                 "Before/after 12m PSX comparison plus embedded arrows & javelin."),
            ],
        },
        {
            "slug": "a8",
            "title": "A8 — UI & VFX Blockout",
            "subtitle": "Locked Style A Carved Flint & Bone atlas, Stamina A notched strap slices, 12 wound masks, and VFX sprite strips.",
            "items": [
                ("w2_a8_hud", "Locked Style A Icons, Stamina A Slices & HUD Mockup", "a8/w2_a8_01_locked_ui_hud_blockout.png",
                 "64/32/Mono icons + Notched Leather Strap + in-context Chieftain & overhead wound readout."),
                ("w2_a8_vfx", "12 Staged 64x64 Wound Masks & VFX Sprite Strips", "a8/w2_a8_02_masks_and_vfx_strips.png",
                 "Individual wound_*.png masks and 4-frame VFX strips + Reduced Motion static smoke."),
            ],
        },
        {
            "slug": "vs-a1-a3",
            "title": "VS A1–A3 — 3D Blockouts",
            "subtitle": "Vertical Slice 3D Blender blockouts: Temperate Valley & Dense Forest flora/rocks, 3-state Shrines, and 2 Apex Creature rigs.",
            "items": [
                ("w2_vs_a1", "A1: Valley & Dense Forest 3D Flora & Rocks (10 GLBs)", "vs/w2_a1_valley_forest_3d_blockouts.png",
                 "1:1 scale lineups vs Crag-Born and regional cluster vignettes."),
                ("w2_vs_a2", "A2: Bone Shrine & Pagan Ritual Site (3-State 3D GLBs)", "vs/w2_a2_shrines_3d_states.png",
                 "Stage_Armed, Stage_Dormant, and Stage_Spent + 1:1 tribesman comparison."),
                ("w2_vs_a3", "A3: Crowned Great-Stag & Shadow-Crest Stalker (Skinned GLBs)", "vs/w2_a3_apex_creatures_3d_blockouts.png",
                 "Turntables, signature attack poses, Head/Body/Legs hit-zone overlays, and 1:1 lineup vs Deer & Dire Wolf."),
            ],
        },
    ]

    orig_root, orig_pages, orig_audio = bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS
    try:
        bg.ROOT = W2_ROOT
        bg.PAGES = w2_pages
        bg.AUDIO_GROUPS = []
        bg.JS = bg.JS.replace("cf_ga_wave1_reviews_v1", "cf_ga_wave2_reviews_v1").replace("ga-wave1-owner-review.json", "ga-wave2-owner-review.json").replace("GA Wave 1", "GA Wave 2 Blockout")
        for p in w2_pages:
            (W2_ROOT / f'{p["slug"]}.html').write_text(bg.render_page(p), encoding="utf-8")
    finally:
        bg.ROOT, bg.PAGES, bg.AUDIO_GROUPS = orig_root, orig_pages, orig_audio


def copy_for_artifact(dest_dir: Path | None) -> None:
    if dest_dir is None:
        return
    dest_dir.mkdir(parents=True, exist_ok=True)
    sheets = [
        W2_ROOT / "a4" / "w2_a4_01_locked_style_and_atlases.png",
        W2_ROOT / "a4" / "w2_a4_02_scale_and_res_readability.png",
        W2_ROOT / "a5" / "w2_a5_01_stockade_before_after_scale.png",
        W2_ROOT / "a5" / "w2_a5_02_stockade_turntable_stages.png",
        W2_ROOT / "a6" / "w2_a6_01_cross_lineage_fit.png",
        W2_ROOT / "a6" / "w2_a6_02_before_after_and_projectiles.png",
        W2_ROOT / "a8" / "w2_a8_01_locked_ui_hud_blockout.png",
        W2_ROOT / "a8" / "w2_a8_02_masks_and_vfx_strips.png",
        W2_ROOT / "vs" / "w2_a1_valley_forest_3d_blockouts.png",
        W2_ROOT / "vs" / "w2_a2_shrines_3d_states.png",
        W2_ROOT / "vs" / "w2_a3_apex_creatures_3d_blockouts.png",
    ]
    for s in sheets:
        shutil.copy2(s, dest_dir / s.name)
    print(f"Copied {len(sheets)} Wave 2 sheets to {dest_dir}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Compose Wave 2 overhaul galleries.")
    parser.add_argument("--copy-sheets-dir", default=os.environ.get("OVERHAUL_ART_SHEETS_DIR"), help="Optional external directory to copy composed PNG sheets into.")
    args = parser.parse_args()
    compose_a5()
    compose_a6()
    compose_vs()
    build_w2_html()
    copy_for_artifact(Path(args.copy_sheets_dir) if args.copy_sheets_dir else None)
    print(f"Wave 2 galleries & HTML hub written to {W2_ROOT}")


if __name__ == "__main__":
    main()
