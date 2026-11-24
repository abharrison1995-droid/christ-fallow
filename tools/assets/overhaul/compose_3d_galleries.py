"""Compose rendered Blender PNGs for Batch A5 (Outpost) and Batch A6 (Combat Gear) into gallery sheets."""

from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import psx_art_utils as u

A5_DIR = u.GALLERY_ROOT / "a5"
A6_DIR = u.GALLERY_ROOT / "a6"


def _load(path: Path) -> Image.Image:
    return Image.open(path).convert("RGB")


def compose_a5() -> None:
    raw = A5_DIR / "raw"
    alts = [
        ("alt_a", "Alt A: Timber Supply Stockade", "Half-palisade corner, covered supply deck, hearth brazier & mast banner"),
        ("alt_b", "Alt B: Stone-Cairn Waystation", "Dry-stone perimeter ring, pitched hide A-frame & tall landmark cairn"),
        ("alt_c", "Alt C: Signal-Frame Depot", "Long porter awning, hitching rail, drying logs/stone & ridge totem"),
    ]

    # 1. Scale comparison + PSX preview
    w, h = 1600, 920
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A5 / Outpost Concept & Blockout 01",
        "Outpost Alternatives at 1:1 Game Scale (vs Crag-Born & Sleeping Hut)",
        "Three architectural directions compared against the existing Crag-Born tribesman and Sleeping Hut, with PSX filter strips.",
    )
    cw = (w - 84 - 28) // 3
    f_lbl = u.load_font(12, bold=True)
    for i, (key, title, desc) in enumerate(alts):
        bx = 28 + i * (cw + 28)
        inner = u.draw_card(draw, (bx, y0, bx + cw, h - 42), title, desc[:58], accent=(i == 0))
        img = _load(raw / f"{key}_scale.png")
        psx = u.apply_psx_filter(img, downscale=3, levels=12)
        draw.text((inner[0], inner[1]), "Clean Blockout (1:1 Scale Reference)", fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, img, (inner[0], inner[1] + 18, inner[2], inner[1] + 340))
        draw.text((inner[0], inner[1] + 352), "PSX Ordered Dither Preview", fill=u.TEXT_ACCENT, font=f_lbl)
        u.paste_fit(sheet, psx, (inner[0], inner[1] + 370, inner[2], inner[3]), nearest=True)
    u.draw_footer(draw, w, h, "Christ Fallow / Batch A5 Blockout / Left: Crag-Born Broad | Center: Outpost | Right: Sleeping Hut")
    u.save_sheet(sheet, A5_DIR / "a5_01_alternatives_scale.png")

    # 2. Turntables (3 rows x 4 angles)
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A5 / Outpost Concept & Blockout 02",
        "Outpost 4-Angle Turntables (Stage_Intact)",
        "Front 3/4, Side, Rear 3/4, and Top-Down views proving readable silhouettes and FactionTrim placement.",
    )
    rh = (h - y0 - 54 - 24) // 3
    views = [("front34", "Front 3/4"), ("side", "Side"), ("rear34", "Rear 3/4"), ("top", "Top-Down")]
    for r, (key, title, _) in enumerate(alts):
        by = y0 + r * (rh + 12)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), title)
        vw = (inner[2] - inner[0] - 36) // 4
        for c, (vkey, vlbl) in enumerate(views):
            vx = inner[0] + c * (vw + 12)
            draw.text((vx, inner[1]), vlbl, fill=u.TEXT_MUTED, font=f_lbl)
            u.paste_fit(sheet, _load(raw / f"{key}_tt_{vkey}.png"), (vx, inner[1] + 18, vx + vw, inner[3]))
    u.draw_footer(draw, w, h, "Christ Fallow / Batch A5 Blockout / Staged GLBs saved to captures/galleries/ga-wave1-concept/a5/glbs/")
    u.save_sheet(sheet, A5_DIR / "a5_02_turntables.png")

    # 3. 4 Damage Stages (3 rows x 4 stages + PSX row)
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A5 / Outpost Concept & Blockout 03",
        "Four-Stage Building Contract (Intact, Damaged, Critical, Rubble)",
        "Each Outpost alternative follows Stage_Intact -> Stage_Damaged (66%) -> Stage_Critical (33%) -> Stage_Rubble (0%).",
    )
    stages = [(0, "Stage_Intact (100%)"), (1, "Stage_Damaged (<66%)"), (2, "Stage_Critical (<33%)"), (3, "Stage_Rubble (0%)")]
    for r, (key, title, _) in enumerate(alts):
        by = y0 + r * (rh + 12)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), title)
        vw = (inner[2] - inner[0] - 36) // 4
        for c, (sidx, slbl) in enumerate(stages):
            vx = inner[0] + c * (vw + 12)
            draw.text((vx, inner[1]), slbl, fill=u.TEXT_MUTED, font=f_lbl)
            img = _load(raw / f"{key}_stage_{sidx}.png")
            if r == 0:
                img_bot = u.apply_psx_filter(img, downscale=3, levels=12)
                # Blend top clean / bottom PSX split? Keep crisp clean or split cleanly:
                u.paste_fit(sheet, img, (vx, inner[1] + 18, vx + vw, inner[3]))
            else:
                u.paste_fit(sheet, img, (vx, inner[1] + 18, vx + vw, inner[3]))
    u.draw_footer(draw, w, h, "Christ Fallow / Batch A5 Blockout / Collider-convcolonly & FactionTrim slots included in staged GLBs")
    u.save_sheet(sheet, A5_DIR / "a5_03_damage_stages.png")


def compose_a6() -> None:
    raw = A6_DIR / "raw"
    f_lbl = u.load_font(12, bold=True)

    # 1. 3x3 Armour Matrix (Materials x Tiers, Front + Rear)
    w, h = 1600, 1020
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A6 / Combat Gear Concept & Blockout 01",
        "Zone Armour Matrix: Material Types (Blunt / Slash / Stab) x Tiers I-III",
        "Mounted on the 17-bone Crag-Born Broad rig. Front 3/4 + Rear 3/4 per tier.",
    )
    mats = [
        ("padded_hide", "Padded Hide (vs Blunt)", "Quilted fur/hide padding, thick collar & shoulder mantle"),
        ("layered_leather", "Layered Leather (vs Slash)", "Overlapping boiled leather lames, pauldrons & tassets"),
        ("bone_wood", "Bone & Wood Plates (vs Stab)", "Hardwood & rib-bone slats, bone crest & obsidian spikes at T3"),
    ]
    rh = (h - y0 - 54 - 24) // 3
    for r, (mkey, title, desc) in enumerate(mats):
        by = y0 + r * (rh + 12)
        inner = u.draw_card(draw, (28, by, w - 28, by + rh), f"{title} — {desc}")
        tw = (inner[2] - inner[0] - 24) // 3
        for c, tier in enumerate((1, 2, 3)):
            tx = inner[0] + c * (tw + 12)
            draw.text((tx, inner[1]), f"Tier {tier} (Front / Rear)", fill=u.TEXT_ACCENT, font=f_lbl)
            half_w = (tw - 8) // 2
            u.paste_fit(sheet, _load(raw / f"mat_{mkey}_t{tier}_front.png"), (tx, inner[1] + 18, tx + half_w, inner[3]))
            u.paste_fit(sheet, _load(raw / f"mat_{mkey}_t{tier}_rear.png"), (tx + half_w + 8, inner[1] + 18, tx + tw, inner[3]))
    u.draw_footer(draw, w, h, "Christ Fallow / Batch A6 Blockout / Modular zone GLBs weighted to TribesmanSkeleton")
    u.save_sheet(sheet, A6_DIR / "a6_01_armour_matrix.png")

    # 2. Zone Coverage Breakdown (Close + 12m PSX Gameplay Zoom)
    w, h = 1600, 920
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A6 / Combat Gear Concept & Blockout 02",
        "Per-Zone Visibility & 12m PSX Gameplay-Zoom Readability",
        "Proving each hit zone (Head, Torso, Arms, Legs) reads clearly alone and in mixed loadouts at 12m PSX zoom.",
    )
    cases = [
        ("none", "Unarmoured Baseline", "Exposed zones take full damage"),
        ("head", "Head Only (Bone T2)", "Skullcap + cheek plates"),
        ("torso", "Torso Only (Leather T2)", "Lamellar cuirass + pauldrons"),
        ("arms", "Arms Only (Hide T2)", "Bracers + upper-arm pads"),
        ("legs", "Legs Only (Bone T2)", "Shin greaves + thigh cuisses"),
        ("mixed", "Mixed Loadout (T2/T3)", "Bone Helm + Leather Torso + Hide Arms"),
    ]
    cw = (w - 56 - 2 * 16) // 3
    ch = (h - y0 - 54 - 16) // 2
    for idx, (ckey, title, desc) in enumerate(cases):
        r, c = divmod(idx, 3)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 16)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title, desc, accent=(ckey == "mixed"))
        hw = (inner[2] - inner[0] - 10) // 2
        draw.text((inner[0], inner[1]), "Close Inspection", fill=u.TEXT_MUTED, font=f_lbl)
        u.paste_fit(sheet, _load(raw / f"zone_{ckey}_close.png"), (inner[0], inner[1] + 18, inner[0] + hw, inner[3]))
        draw.text((inner[0] + hw + 10, inner[1]), "12m PSX Gameplay Zoom", fill=u.TEXT_ACCENT, font=f_lbl)
        psx12 = u.apply_psx_filter(_load(raw / f"zone_{ckey}_12m.png"), downscale=3, levels=12)
        u.paste_fit(sheet, psx12, (inner[0] + hw + 10, inner[1] + 18, inner[2], inner[3]), nearest=True)
    u.draw_footer(draw, w, h, "Christ Fallow / Batch A6 Blockout / Uncovered limbs visibly expose skin at tactical camera distance")
    u.save_sheet(sheet, A6_DIR / "a6_02_zone_coverage_breakdown.png")

    # 3. Stuck Projectiles
    w, h = 1600, 760
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A6 / Combat Gear Concept & Blockout 03",
        "Stuck Arrow & Stuck Javelin Props (Bodies & Shields)",
        "Shortened embedded shafts with entry-wound collars and high-contrast fletching/trim for C14 contact persistence.",
    )
    cw = (w - 84 - 28) // 3
    panels = [
        ("Stuck Arrow Prop", "52cm visible shaft, straw fletching, entry ring", _load(raw / "proj_arrow_solo.png"), False),
        ("Stuck Javelin Prop", "92cm heavy shaft, leather grip & faction trim", _load(raw / "proj_javelin_solo.png"), False),
        ("Embedded Showcase (PSX + Clean)", "Stuck in leather chest, shoulder & hide buckler", _load(raw / "proj_embedded_showcase.png"), True),
    ]
    for i, (title, desc, img, show_psx) in enumerate(panels):
        bx = 28 + i * (cw + 28)
        inner = u.draw_card(draw, (bx, y0, bx + cw, h - 42), title, desc, accent=(i == 2))
        if show_psx:
            u.paste_fit(sheet, img, (inner[0], inner[1], inner[2], inner[1] + 275))
            draw.text((inner[0], inner[1] + 282), "PSX Ordered Dither Check", fill=u.TEXT_ACCENT, font=f_lbl)
            u.paste_fit(sheet, u.apply_psx_filter(img, downscale=3, levels=12), (inner[0], inner[1] + 300, inner[2], inner[3]), nearest=True)
        else:
            u.paste_fit(sheet, img, inner)
    u.draw_footer(draw, w, h, "Christ Fallow / Batch A6 Blockout / Staged GLBs: stuck_arrow.glb & stuck_javelin.glb")
    u.save_sheet(sheet, A6_DIR / "a6_03_stuck_projectiles.png")


def main() -> None:
    compose_a5()
    compose_a6()
    print("Composed A5 and A6 gallery sheets.")


if __name__ == "__main__":
    main()
