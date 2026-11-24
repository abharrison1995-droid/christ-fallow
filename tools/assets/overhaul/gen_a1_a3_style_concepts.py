"""Generate Pre-G1 Style Tests for Batches A1 (8 Regions), A2 (Shrines & Landmarks), A3 (Apex & Regional Wildlife).

Clearly marked as style tests / concept proposals awaiting G1 Layout & Vertical Slice GV before finalization.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, str(Path(__file__).resolve().parent))
import psx_art_utils as u

OUT_DIR = u.GALLERY_ROOT / "style-tests"


def _make_ground_tile(base: tuple[int, int, int], accent: tuple[int, int, int], seed: int, cliff: bool = False) -> Image.Image:
    size = 64
    n = u.fbm_tile(size, base_cells=6 if not cliff else 4, octaves=4, seed=seed)
    arr = np.zeros((size, size, 3), dtype=np.float32)
    for c in range(3):
        mix = np.clip((n - 0.35) * 1.6, 0.0, 1.0)
        if cliff:
            # Horizontal strata lines
            strata = np.sin(np.arange(size)[:, None] * 0.45 + n * 4.0) * 0.5 + 0.5
            mix = np.clip(mix * 0.65 + strata * 0.35, 0.0, 1.0)
        arr[..., c] = base[c] * (1.0 - mix) + accent[c] * mix
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
    return u.apply_psx_filter(img, downscale=2, levels=10)


def build_sheet_a1_regions() -> None:
    w, h = 1600, 1080
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A1 / Pre-G1 Style Test (Finalised after Layout G1 & Vertical Slice GV)",
        "Eight Regional Palettes, PSX Ground/Cliff Tiles, Atmosphere & 1.5 km Silhouettes",
        "Regions 1-2 (Temperate Valley & Dense Forest) are Vertical Slice priority; Regions 6-8 wild names/shapes confirm at G1.",
    )
    regions = [
        ("1. Temperate River Valley", "Player Start (VS Focus)", "Timber / Reed / Flint", "Warm mist & pollen",
         [(92, 118, 58), (122, 120, 108), (58, 92, 42), (62, 106, 128), (166, 178, 162), (222, 206, 152)], 11),
        ("2. Dense Forest", "Sun-Stalkers (VS Focus)", "Timber / Resin / Moss", "Low canopy mist",
         [(54, 78, 44), (82, 86, 76), (32, 60, 34), (78, 114, 76), (108, 134, 118), (182, 204, 176)], 23),
        ("3. Highland Ridges", "Earth-Root Tribe", "Highland Stone / Slate", "Highland wind streaks",
         [(108, 112, 74), (118, 122, 126), (72, 84, 52), (168, 156, 128), (154, 168, 178), (218, 224, 226)], 37),
        ("4. Volcanic Badlands", "Crag-Goliaths", "Obsidian / Basalt", "Drifting ash & embers",
         [(66, 56, 52), (48, 42, 44), (84, 54, 38), (224, 78, 24), (124, 92, 80), (242, 146, 54)], 49),
        ("5. Lakeshore", "Swift-Fang Clan", "Fish / Reeds / Shell", "Cool lake fog",
         [(118, 124, 86), (134, 132, 116), (68, 104, 74), (58, 118, 126), (168, 188, 192), (214, 226, 224)], 61),
        ("6. Deep Canyonlands", "Wild Region (G1 TBD)", "Red Ochre / Copper Clay", "Dry dust haze",
         [(152, 88, 54), (128, 64, 42), (102, 92, 52), (186, 122, 64), (192, 148, 118), (228, 188, 134)], 73),
        ("7. Central Mountain Mass", "Wild Region (G1 TBD)", "Granite / Alpine Pine", "High-pass snow/gale",
         [(98, 104, 96), (110, 114, 122), (46, 70, 52), (196, 204, 212), (172, 184, 198), (234, 240, 244)], 89),
        ("8. Marsh / Lake Basin", "Wild Region (G1 TBD)", "Peat / Bog Iron / Reed", "Dense marsh fog",
         [(68, 84, 58), (88, 92, 84), (48, 82, 62), (66, 94, 82), (138, 156, 144), (186, 202, 178)], 97),
    ]

    f_lbl = u.load_font(12, bold=True)
    f_sm = u.load_font(11, bold=False)
    cw = (w - 56 - 3 * 16) // 4
    ch = 312
    for idx, (rname, owner, sig, atmo, pal, seed) in enumerate(regions):
        r, c = divmod(idx, 4)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 12)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), rname, f"{owner} | {sig}", accent=(idx < 2))
        ix0, iy0, ix1, iy1 = inner

        # 6 palette swatches
        sw = (ix1 - ix0 - 25) // 6
        for pi, col in enumerate(pal):
            sx = ix0 + pi * (sw + 5)
            draw.rectangle((sx, iy0, sx + sw, iy0 + 30), fill=col, outline=(28, 26, 24))
        draw.text((ix0, iy0 + 34), "Ground / Cliff / Flora / Accent / Haze / Particle", fill=u.TEXT_MUTED, font=f_sm)

        # Ground tile + Cliff tile
        gtile = _make_ground_tile(pal[0], pal[2], seed, cliff=False)
        ctile = _make_ground_tile(pal[1], pal[0], seed + 5, cliff=True)
        u.paste_fit(sheet, gtile, (ix0, iy0 + 54, ix0 + 96, iy0 + 150), nearest=True)
        u.paste_fit(sheet, ctile, (ix0 + 106, iy0 + 54, ix0 + 202, iy0 + 150), nearest=True)
        draw.text((ix0 + 10, iy0 + 154), "Ground 64px", fill=u.TEXT_MUTED, font=f_sm)
        draw.text((ix0 + 118, iy0 + 154), "Cliff 64px", fill=u.TEXT_MUTED, font=f_sm)

        # Mini flora/rock/1.5km vista thumbnail
        vista = Image.new("RGB", (140, 96), pal[4])
        vd = ImageDraw.Draw(vista)
        # 1.5km silhouette ridge
        vd.polygon([(0, 62), (32, 34), (72, 48), (108, 24), (140, 56), (140, 96), (0, 96)], fill=pal[1])
        vd.rectangle((0, 68, 140, 96), fill=pal[0])
        # Simple regional tree/rock silhouette
        vd.polygon([(26, 74), (36, 36), (46, 74)], fill=pal[2])
        vd.polygon([(92, 78), (108, 60), (124, 78)], fill=pal[3])
        vista = u.apply_psx_filter(vista, downscale=2, levels=10)
        u.paste_fit(sheet, vista, (ix0 + 214, iy0 + 54, ix1, iy0 + 150), nearest=True)
        draw.text((ix0 + 216, iy0 + 154), "1.5km Haze Silhouette", fill=u.TEXT_MUTED, font=f_sm)
        draw.text((ix0, iy0 + 178), f"Atmo: {atmo}", fill=u.TEXT_ACCENT, font=f_lbl)

    # Bottom bar: Water, Fords, Waterfall & Volcano / Lava Style Strip
    by = y0 + 2 * (ch + 12)
    bot = u.draw_card(draw, (28, by, w - 28, h - 42), "Shared Terrain Elements: Water Shallows & Ford / Waterfall / Volcano & Lava Rim (1.5 km Readable)")
    bw = (bot[2] - bot[0] - 36) // 4
    elements = [
        ("River Shallows & Ford Edge", "Clear cobbled bed + pale foam rim; wadeable boundary readable from camera", (58, 108, 124), (176, 162, 126)),
        ("Waterfall Cascade", "Stepped basalt ledge + scrolling vertical white-teal strips + mist plume", (72, 128, 138), (218, 232, 234)),
        ("Lava Pool, Crust & Rim", "Cracked obsidian plates floating over glowing orange-crimson veins", (48, 40, 42), (234, 92, 24)),
        ("1.5 km Volcano Silhouette", "Asymmetric notched caldera cone + permanent dark smoke plume", (118, 92, 82), (224, 84, 28)),
    ]
    for i, (etitle, edesc, c0, c1) in enumerate(elements):
        ex = bot[0] + i * (bw + 12)
        thumb = Image.new("RGB", (bw, 96), c0)
        td = ImageDraw.Draw(thumb)
        if i == 0:
            td.rectangle((0, 0, bw, 46), fill=c0)
            td.polygon([(40, 40), (bw - 40, 40), (bw - 20, 74), (20, 74)], fill=c1)
            td.rectangle((0, 74, bw, 96), fill=(116, 124, 78))
        elif i == 1:
            td.rectangle((0, 0, 120, 96), fill=(76, 78, 72))
            td.rectangle((120, 8, 230, 80), fill=c0)
            for x in range(132, 224, 18):
                td.line((x, 10, x, 78), fill=c1, width=5)
            td.ellipse((100, 70, 260, 96), fill=c1)
        elif i == 2:
            td.rectangle((0, 0, bw, 96), fill=c1)
            for px in range(18, bw - 36, 62):
                td.polygon([(px, 24), (px + 44, 18), (px + 52, 64), (px + 8, 72)], fill=c0)
        else:
            td.rectangle((0, 0, bw, 96), fill=(138, 104, 88))
            td.polygon([(30, 96), (138, 22), (170, 32), (202, 22), (310, 96)], fill=c0)
            td.polygon([(142, 24), (170, 36), (198, 24), (184, 48), (156, 48)], fill=c1)
            td.ellipse((150, 2, 210, 22), fill=(74, 68, 68))
        thumb = u.apply_psx_filter(thumb, downscale=2, levels=12)
        u.paste_fit(sheet, thumb, (ex, bot[1], ex + bw, bot[1] + 98), nearest=True)
        draw.text((ex, bot[1] + 104), etitle, fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((ex, bot[1] + 122), edesc[:48], fill=u.TEXT_MUTED, font=f_sm)

    u.draw_footer(draw, w, h, "Christ Fallow / Pre-G1 Style Test A1 / Awaiting G1 Layout confirmation before full flora/rock Blender production")
    u.save_sheet(sheet, OUT_DIR / "a1_01_regional_palettes.png")


def _draw_shrine_card(kind: str, state: str) -> Image.Image:
    w, h = 150, 130
    bg = (46, 52, 46) if state == "armed" else ((44, 44, 46) if state == "dormant" else (34, 32, 32))
    img = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(img)
    d.rectangle((0, 98, w, h), fill=(68, 64, 54))
    stone = (128, 126, 118) if state != "spent" else (74, 70, 68)
    bone = (218, 202, 168) if state != "spent" else (112, 104, 92)
    glow = (232, 152, 48) if "bone" in kind else (216, 68, 36)

    if kind == "bone_cairn":
        d.polygon([(46, 102), (62, 58), (88, 58), (104, 102)], fill=stone)
        d.arc((36, 22, 114, 72), 180, 360, fill=bone, width=7)
    elif kind == "bone_ribs":
        for rx in (44, 62, 88, 106):
            d.arc((rx - 14, 34, rx + 14, 106), 180, 360, fill=bone, width=6)
    elif kind == "bone_totem":
        d.rectangle((68, 36, 82, 102), fill=(92, 62, 38))
        d.ellipse((58, 22, 92, 50), fill=bone)
    elif kind == "pagan_ring":
        for rx, rh in [(36, 48), (75, 58), (114, 48)]:
            d.rectangle((rx - 8, 100 - rh, rx + 8, 100), fill=stone)
    elif kind == "pagan_hearth":
        d.polygon([(52, 102), (60, 40), (90, 40), (98, 102)], fill=stone)
        d.rectangle((46, 86, 104, 102), fill=(96, 52, 38))
    else:  # pagan_timber
        for rx in (42, 108):
            d.line((rx, 102, rx, 34), fill=(98, 62, 36), width=8)
        d.line((36, 42, 114, 42), fill=(176, 62, 38), width=6)

    if state == "armed":
        d.ellipse((64, 58, 86, 80), fill=glow)
        for sx, sy in [(52, 26), (75, 16), (98, 26)]:
            d.ellipse((sx - 3, sy - 3, sx + 3, sy + 3), fill=(252, 222, 134))
    elif state == "dormant":
        d.ellipse((68, 66, 82, 80), fill=(122, 96, 56))
    else:
        # Shattered / collapsed top
        d.line((38, 92, 112, 106), fill=(46, 42, 40), width=6)
    return u.apply_psx_filter(img, downscale=2, levels=12)


def build_sheet_a2_shrines_landmarks() -> None:
    w, h = 1600, 980
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A2 / Pre-G1 Style Test (Finalised after Layout G1)",
        "Shrine Variants (Armed / Dormant / Spent) & 8 Signature Regional Landmarks",
        "Bone Shrines lean toward beasts/apex hunts; Pagan Ritual Sites lean toward raids/holds. States mirror building stages.",
    )
    f_lbl = u.load_font(12, bold=True)
    f_sm = u.load_font(11, bold=False)

    # Left half: 3 Bone Shrines + 3 Pagan Ritual Sites x 3 States
    shrine_box = u.draw_card(draw, (28, y0, 940, h - 42), "Shrine & Ritual Site Families (3 Variants Each x Armed / Dormant / Spent)")
    shrines = [
        ("bone_cairn", "Bone Shrine 1: Horned Cairn"),
        ("bone_ribs", "Bone Shrine 2: Mammoth Rib Arch"),
        ("bone_totem", "Bone Shrine 3: Skull & Antler Pole"),
        ("pagan_ring", "Pagan Site 1: Standing-Stone Ring"),
        ("pagan_hearth", "Pagan Site 2: Hearth-Altar Monolith"),
        ("pagan_timber", "Pagan Site 3: Painted Timber Gate"),
    ]
    rh = (shrine_box[3] - shrine_box[1] - 5 * 8) // 6
    for idx, (skey, stitle) in enumerate(shrines):
        sy = shrine_box[1] + idx * (rh + 8)
        draw.text((shrine_box[0], sy + 34), stitle, fill=u.TEXT_PRIMARY, font=f_lbl)
        for st_i, (st_key, st_lbl) in enumerate([("armed", "Armed"), ("dormant", "Dormant"), ("spent", "Spent")]):
            sx = shrine_box[0] + 290 + st_i * 196
            card = _draw_shrine_card(skey, st_key)
            u.paste_fit(sheet, card, (sx, sy, sx + 124, sy + rh), nearest=True)
            draw.text((sx + 130, sy + 34), st_lbl, fill=u.TEXT_ACCENT if st_i == 0 else u.TEXT_MUTED, font=f_sm)

    # Right half: 8 Signature Landmarks + Relocated Beacons/Cache
    lm_box = u.draw_card(draw, (960, y0, w - 28, h - 42), "8 Regional Signature Landmarks & Relocated Anchors", "40-50 named POIs total after G1; LOD + Collider per landmark")
    landmarks = [
        ("1. Great Twin-Oak Ford (Valley)", "Relocated Antler Beacons + stone causeway"),
        ("2. Elder Hollow Megalith (Forest)", "Moss-bound trilithon + fog-reveal vista"),
        ("3. Sky-Spine Standing Stones (Highlands)", "Wind-carved ring visible at 1.5 km"),
        ("4. Caldera Ash-Vent & Obsidian Cache", "Relocated Obsidian Cache + glowing fissure"),
        ("5. Whalebone Jetty (Lakeshore)", "Giant bleached ribs arcing into shallows"),
        ("6. Red Ochre Cliff Amphitheatre (Canyon)", "Terraced pigment quarry + healing spring"),
        ("7. Frozen Mammoth Rib-Pass (Mountains)", "High-altitude bone arch marking main pass"),
        ("8. Tar-Pit Graveyard (Marsh Basin)", "Bubbling tar pool + half-sunk giant skull"),
    ]
    lh = (lm_box[3] - lm_box[1] - 7 * 8) // 8
    for idx, (ltitle, ldesc) in enumerate(landmarks):
        ly = lm_box[1] + idx * (lh + 8)
        draw.rectangle((lm_box[0], ly, lm_box[2], ly + lh), fill=(26, 30, 29), outline=(64, 58, 48))
        draw.rectangle((lm_box[0] + 8, ly + 8, lm_box[0] + 20, ly + lh - 8), fill=u.BORDER_ACCENT)
        draw.text((lm_box[0] + 30, ly + 10), ltitle, fill=u.TEXT_PRIMARY, font=f_lbl)
        draw.text((lm_box[0] + 30, ly + 32), ldesc, fill=u.TEXT_MUTED, font=f_sm)

    u.draw_footer(draw, w, h, "Christ Fallow / Pre-G1 Style Test A2 / Shrines use Stage_Armed / Stage_Dormant / Stage_Spent contract")
    u.save_sheet(sheet, OUT_DIR / "a2_01_shrines_and_landmarks.png")


def _draw_creature_concept(kind: str, body_col, accent_col) -> Image.Image:
    w, h = 230, 128
    img = Image.new("RGB", (w, h), (38, 42, 40))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 96, w, h), fill=(58, 56, 48))
    # Stylized low-poly silhouette + Head/Body/Legs hit-zone tint overlays
    if kind in ("stag", "aurochs", "ram"):
        # Quadruped body + legs + horned head
        d.polygon([(64, 52), (144, 48), (150, 76), (68, 78)], fill=body_col)
        d.rectangle((72, 76, 82, 102), fill=body_col)
        d.rectangle((132, 76, 142, 102), fill=body_col)
        d.polygon([(140, 50), (166, 30), (178, 42), (154, 62)], fill=body_col)
        # Antlers / Horns
        d.line((164, 30, 148, 12), fill=accent_col, width=4)
        d.line((170, 32, 184, 14), fill=accent_col, width=4)
    elif kind in ("stalker_cat", "croc"):
        d.polygon([(46, 64), (148, 56), (156, 76), (54, 78)], fill=body_col)
        d.polygon([(150, 58), (186, 54), (182, 72), (152, 74)], fill=body_col)
        d.line((50, 68, 22, 80), fill=accent_col, width=5)
        for lx in (66, 134):
            d.rectangle((lx, 76, lx + 12, 100), fill=body_col)
    else:  # giant_bird / raptor / terror_bird
        d.polygon([(74, 56), (132, 46), (142, 74), (84, 78)], fill=body_col)
        d.line((128, 50, 154, 24), fill=body_col, width=10)
        d.polygon([(152, 22), (182, 28), (156, 36)], fill=accent_col)
        d.line((104, 76, 98, 102), fill=accent_col, width=5)
        d.line((118, 76, 124, 102), fill=accent_col, width=5)

    # Hit-zone guide brackets (Head / Body / Legs)
    d.rectangle((146, 14, 192, 66), outline=(228, 168, 64), width=1)
    d.rectangle((60, 44, 144, 80), outline=(112, 188, 132), width=1)
    d.rectangle((64, 80, 146, 104), outline=(188, 96, 84), width=1)
    return u.apply_psx_filter(img, downscale=2, levels=12)


def build_sheet_a3_creatures() -> None:
    w, h = 1600, 1040
    sheet, draw, y0 = u.make_sheet(
        w, h,
        "Batch A3 / Pre-G1 Style Test (Owner Picks Concepts)",
        "7 New Regional Apex Creatures + Regional Wildlife Rosters & Hit-Zone Layouts",
        "Embercrest remains Volcanic Badlands Apex; Sandjaw stays Arena-only. Yellow=Head, Green=Body, Red=Legs hit zones.",
    )
    apex_cards = [
        ("Valley: Crowned Great-Stag", "Antler Gore Sweep | Mild Armour", "stag", (142, 92, 54), (222, 206, 172),
         "Wildlife: Deer, Tusked Boar, River Otter"),
        ("Forest: Shadow-Crest Stalker", "Pounce & Bleed Rake | Agile", "stalker_cat", (64, 74, 62), (168, 204, 132),
         "Wildlife: Dire Wolf, Woodland Boar, Forest Lynx"),
        ("Highlands: Iron-Horn Aurochs", "Trample Charge | Heavy Skull Plate", "aurochs", (96, 76, 62), (218, 204, 178),
         "Wildlife: Highland Ibex, Crag Ram, Cave Bear"),
        ("Lakeshore: Mire-Fang Leviathan", "Tail Slam & Bite | Dorsal Scale", "croc", (56, 96, 84), (178, 198, 142),
         "Wildlife: Reedjaw, Heron-Stalker, Snapper"),
        ("Canyonlands: Ochre Terror-Bird", "Beak Cleave | Fast Stride", "terror_bird", (166, 82, 46), (234, 196, 96),
         "Wildlife: Canyon Jackal, Slateback Boar, Buzzard"),
        ("Mountains: Frost-Mane Megacerops", "Horn Toss | Thick Fur & Hide", "ram", (128, 132, 138), (228, 232, 236),
         "Wildlife: Woolly Mammoth, Snow Wolf, Mountain Goat"),
        ("Marsh Basin: Bog-Hide Snapper Rex", "Crushing Clamp | Moss-Armoured", "croc", (68, 86, 52), (154, 178, 112),
         "Wildlife: Marsh Boar, Mire Toad, Reedjaw"),
        ("Volcanic (Existing): Embercrest", "Frontal Pounce | Volcanic Apex", "terror_bird", (148, 52, 34), (242, 134, 42),
         "Sandjaw T-Rex stays Arena-only (Tier V)"),
    ]

    f_lbl = u.load_font(12, bold=True)
    f_sm = u.load_font(11, bold=False)
    cw = (w - 56 - 3 * 16) // 4
    ch = (h - y0 - 54 - 16) // 2
    for idx, (title, sig, ckind, bcol, acol, roster) in enumerate(apex_cards):
        r, c = divmod(idx, 4)
        bx = 28 + c * (cw + 16)
        by = y0 + r * (ch + 16)
        inner = u.draw_card(draw, (bx, by, bx + cw, by + ch), title, sig, accent=(idx < 7))
        concept = _draw_creature_concept(ckind, bcol, acol)
        u.paste_fit(sheet, concept, (inner[0], inner[1], inner[2], inner[1] + 200), nearest=True)
        draw.text((inner[0], inner[1] + 212), "Clips: Idle, Walk, Run, Attack, Hit, Death", fill=u.TEXT_MUTED, font=f_sm)
        draw.text((inner[0], inner[1] + 232), "+ Signature Attack | Hit Zones: H / B / L", fill=u.TEXT_ACCENT, font=f_sm)
        draw.text((inner[0], inner[1] + 256), roster, fill=u.TEXT_PRIMARY, font=f_lbl)

    u.draw_footer(draw, w, h, "Christ Fallow / Pre-G1 Style Test A3 / Owner selects preferred Apex silhouettes before Blender rig export")
    u.save_sheet(sheet, OUT_DIR / "a3_01_apex_wildlife_proposals.png")


def main() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_sheet_a1_regions()
    build_sheet_a2_shrines_landmarks()
    build_sheet_a3_creatures()
    print(f"A1-A3 pre-G1 style tests written to {OUT_DIR}")


if __name__ == "__main__":
    main()
