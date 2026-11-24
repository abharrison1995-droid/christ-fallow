"""Build the owner review galleries for the overhaul blockout round.

Reuses the concept gallery page shell and writes one static page per batch into a site folder outside
the project. Every page shows the approved direction at game scale beside the published tribesman and
buildings, with before-and-after pairs for each revision since the concept round.

    python tools/assets/blockouts/build_blockout_galleries.py --site <folder> [a5 a6 a1 a4 a8 a7]
"""
from __future__ import annotations

import argparse
import json
import shutil
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "concepts"))
import build_galleries as BG  # noqa: E402
from build_galleries import esc, family, raw_family  # noqa: E402
from psx_post import psx  # noqa: E402

CAP = BG.CAPTURES
BRANCH = "overhaul-assets-concepts"
CHIP = "Blockout · awaiting your verdict"
EXPORTS = "Blockout GLBs only, kept out of Git"
REPLY = "Say what to change before finals; anything you approve moves to final production once Phase O0 publishes the contracts."


class Page(BG.Page):
    def image_from(self, src_dir: Path, name: str, raw: bool, prefix: str) -> tuple[str, str | None]:
        """Copy an image from another capture folder under a prefixed name (for before-and-after pairs)."""
        source = src_dir / name
        if not source.exists():
            raise FileNotFoundError(source)
        out = f"{prefix}_{name}"
        if raw:
            raw_rel = f"img/raw_{out}"
            shutil.copyfile(source, self.site / raw_rel)
            psx_rel = f"img/{out}"
            psx(Image.open(source), upscale=1).save(self.site / psx_rel, optimize=True)
            self.files += [raw_rel, psx_rel]
            return psx_rel, raw_rel
        rel = f"img/{out}"
        shutil.copyfile(source, self.site / rel)
        self.files.append(rel)
        return rel, None

    def shot_from(self, src_dir: Path, name: str, cap: str, raw: bool, prefix: str, pixel: bool = False) -> str:
        src, r = self.image_from(src_dir, name, raw, prefix)
        if r:
            return (f'<button class="shot" data-cap="{esc(cap)}" aria-label="Enlarge {esc(cap)}">'
                    f'<img class="px" loading="lazy" src="{src}" data-psx="{src}" data-raw="{r}" alt="{esc(cap)}"></button>')
        cls = ' class="px"' if pixel else ""
        return (f'<button class="shot" data-cap="{esc(cap)}" aria-label="Enlarge {esc(cap)}">'
                f'<img{cls} loading="lazy" src="{src}" alt="{esc(cap)}"></button>')

    def publish(self, title, eyebrow, h1, lead, questions, body, notes):
        self.write(title, eyebrow, h1, lead, questions, body, notes, chip=CHIP, branch=BRANCH, exports=EXPORTS, reply=REPLY)


def before_after(before_html: str, after_html: str, before_tag: str, after_tag: str) -> str:
    return (f'<div class="ba"><div class="opt"><span class="tag">Before: {esc(before_tag)}</span>{before_html}</div>'
            f'<div class="opt"><span class="tag after">After: {esc(after_tag)}</span>{after_html}</div></div>')


def table(head: list[str], rows: list[list[str]], num_from: int = 1) -> str:
    th = "".join(f"<th>{esc(h)}</th>" for h in head)
    tr = "".join("<tr>" + "".join(f'<td class="num">{c}</td>' if i >= num_from else f"<td>{c}</td>" for i, c in enumerate(r)) + "</tr>"
                 for r in rows)
    return f'<div class="tablewrap"><table><thead><tr>{th}</tr></thead><tbody>{tr}</tbody></table></div>'


def kb(n: int) -> str:
    return f"{n / 1024:,.0f} KB" if n < 1024 * 1024 else f"{n / 1024 / 1024:.1f} MB"


# ====================================================================== A5
def build_a5(site: Path) -> None:
    src = CAP / "a5_outpost_blockout"
    p = Page("a5_blockout", src, site, True)
    R = "raw"
    st = json.loads((src / "outpost_blockout_stats.json").read_text(encoding="utf-8"))
    body = []
    inner = (p.option("A5-B", "Command zoom", "hero.png", "The combined Outpost on the 30° command camera, with the live Sleeping Hut "
                      "and a Crag-Born adult. The gold ring is the 3.2 m footprint.", R)
             + p.option("A5-B", "Eye level", "eye.png", "Walking up to the gate at 1.65 m.", R)
             + p.option("A5-B", "Collider", "collider.png", "The 12-sided <code>Collider-convcolonly</code> hull, radius 3.15 m, "
                        "drawn over the intact stage. The gate gap is inside the hull, so units stop at the ring.", R))
    body.append(family("outpost", "Stake ring with the hide-tent trading post",
                       "Your combination: the stake ring and gate from A5-1 round the painted tent, antler standard and goods rack "
                       "from A5-4.", inner, 300))
    cdir = CAP / "a5_outpost_concept" / "raw"
    pair = "".join(
        f'<div class="opt"><span class="tag">{t}</span>{p.shot_from(cdir, f, t, True, "concept")}</div>'
        for f, t in (("waystation_hero.png", "Concept A5-1 stake-ring waystation"), ("hidepost_hero.png", "Concept A5-4 hide-tent post")))
    pair += f'<div class="opt"><span class="tag after">Blockout: combined</span>{p.shot("hero.png", "Combined blockout", R)}</div>'
    body.append(raw_family("revision", "Revision: two concepts combined", "The two concepts you picked, then the blockout that joins them.",
                           f'<div class="ba">{pair}</div>'))
    stages = ["Intact (above 66% HP)", "Damaged (33–66%)", "Critical (0–33%): smoke and embers", "Rubble (0%)"]
    inner = "".join(p.option(f"A5-B.S{j}", stages[j], f"stage{j}.png", "", R) for j in range(4))
    body.append(family("stages", "Damage stages", "Stakes lean and fall, the tent sags then collapses, and the rack topples. Critical "
                       "adds <code>FX_Smoke</code> and <code>FX_Ember</code> anchors for the runtime effects.", inner, 240))
    stock = ["Stock_Empty", "Stock_Half", "Stock_Full"]
    inner = "".join(p.option(f"A5-B.K{j}", stock[j], f"stock{j}.png", "", R) for j in range(3))
    body.append(family("stock", "Stock levels", "You approved a goods pile that grows with stored resources. Each level is its own node, "
                       "so the game only toggles visibility; the switch itself is logged as a gameplay request.", inner, 260))
    inner = "".join(p.option(f"A5-H{i + 1}", f"Sleeping Hut × {s}", f"hut_scale_{n}.png", d, R)
                    for i, (n, s, d) in enumerate((("100", "1.00", "Current size, for reference."),
                                                   ("120", "1.20", "About 2.9 m footprint radius."),
                                                   ("135", "1.35", "About 3.2 m, level with the Outpost."))))
    body.append(family("hut", "A bigger Sleeping Hut", "You asked for the Sleeping Hut to be a bit bigger. These scale the published hut "
                       "uniformly beside a Crag-Born adult so you can pick the size before it is rebuilt.", inner, 280))
    rows = [[f"<code>{esc(k)}</code>", f"{v:,}"] for k, v in st["triangles"].items()]
    body.append(raw_family("numbers", "Blockout numbers", f"One GLB with the building contract nodes and the stock nodes: "
                           f"{kb(st['bytes'])}, kept under <code>captures/</code> and out of Git.", table(["Node", "Triangles"], rows)))
    p.publish("Outpost Blockout", "A5 · Outpost · blockout gallery", "Outpost blockout",
              "The combined stake-ring trading post at game scale, in all four damage stages and three stock levels, with its collider "
              "and three sizes for a bigger Sleeping Hut.",
              [("Is the combined Outpost right to take to final? Say what to move, add or cut.", "A5-B"),
               ("Which Sleeping Hut size?", "A5-H1, A5-H2, A5-H3"),
               ("Is the gate wide enough, or should units be able to walk inside the ring?", "A5-B collider"),
               ("Do the three stock levels read clearly enough from command zoom?", "A5-B.K0–K2")],
              "".join(body),
              ["Built with <code>blender -b --factory-startup --python tools/assets/blockouts/blender_a5_outpost_blockout.py</code> "
               "(Blender 4.5.16, about 23 s). Prints <code>A5 BLOCKOUT OK</code>.",
               "The GLB has <code>Stage_Intact</code>, <code>Stage_Damaged</code>, <code>Stage_Critical</code>, <code>Stage_Rubble</code>, "
               "<code>Collider-convcolonly</code> and a <code>FactionTrim</code> material, as the current building contract requires, plus "
               "<code>Stock_Empty/Half/Full</code>. It has not been loaded in Godot; that check comes with the final export.",
               "Scale references are the published <code>crag_born_broad.glb</code> and <code>sleeping_hut.glb</code>."])


# ====================================================================== A6
def build_a6(site: Path) -> None:
    src = CAP / "a6_gear_blockout"
    p = Page("a6_blockout", src, site, True)
    R = "raw"
    st = json.loads((src / "a6_gear_blockout_stats.json").read_text(encoding="utf-8"))
    mats = [("padded", "Padded hide"), ("layered", "Layered leather"), ("plate", "Bone and wood plates")]
    body = []
    for mk, mn in mats:
        inner = (p.option(f"A6-F.{mk[:2].upper()}", f"{mn}, tier 3: Attack", f"fit_{mk}_t3_attack.png",
                          "All seven lineages mid-swing: Crag-Born, Goliath, Swift-Kin, Stalker, Fen-Tidal, Ash-Walker, Caveman.", R)
                 + p.option(f"A6-F.{mk[:2].upper()}", f"{mn}, tier 3: Walk", f"fit_{mk}_t3_walk.png", "Mid-stride.", R))
        body.append(family(f"fit-{mk}", f"Fit across every lineage: {mn.lower()}",
                           "Bold tier-3 sets bound to the shared 17-bone rig, playing each body's own clips.", inner, 520))
    for mk, mn in mats:
        inner = (p.option(f"A6-T.{mk[:2].upper()}", f"{mn}: command zoom", f"tiers_{mk}_command.png",
                          "Bare, then tiers 1, 2 and 3, walking, on the 30° command camera.", R)
                 + p.option(f"A6-T.{mk[:2].upper()}", f"{mn}: close", f"tiers_{mk}_close.png", "", R))
        body.append(family(f"tiers-{mk}", f"Tiers add coverage: {mn.lower()}", "Your pick: each tier covers more of the body.", inner, 320))
    cdir = CAP / "a6_gear_concept" / "raw"
    body.append(raw_family("revision", "Revision: from rest pose to moving rig",
                           "The concept pieces stood on the rest pose. The blockout binds each piece to its bone, so it moves with the clip.",
                           before_after(p.shot_from(cdir, "armour_bold_plate_t3.png", "Concept: bold plate tier 3, rest pose", True, "concept"),
                                        p.shot("tiers_plate_close.png", "Blockout: plate tiers, walking", R),
                                        "concept, rest pose", "blockout, bound and walking")))
    inner = "".join(p.option("A6-P3", f"Snapped shafts: {c}", f"snapped_{c.lower()}_close.png", d, R)
                    for c, d in (("Hit", "Through the Hit clip. Shafts stay on their bones."), ("Walk", ""), ("Attack", "")))
    inner += p.option("A6-P3", "Snapped shafts: command zoom", "snapped_command.png", "Padded, layered and plate at tier 2.", R)
    body.append(family("snapped", "Snapped stuck projectiles in motion", "Your pick, A6-P3, bound to the body.", inner, 240))
    rows = [[f"<code>{k}</code>", f"{v['head']:,}", f"{v['torso']:,}", f"{v['arms']:,}", f"{v['legs']:,}",
             f"{sum(v.values()):,}"] for k, v in st.items()]
    body.append(raw_family("numbers", "Triangles per zone", "Measured on the Crag-Born broad body; armour is the same on every lineage.",
                           table(["Set", "Head", "Torso", "Arms", "Legs", "Total"], rows)))
    p.publish("Combat Gear Blockout", "A6 · Combat gear · blockout gallery", "Combat gear blockout",
              "Bold zone armour in three materials and three tiers, bound to the shared rig and shown moving on all seven lineages, "
              "with snapped arrows and javelins that stay on the body.",
              [("Does the armour fit every lineage well enough to take to final? Name any lineage or zone that looks wrong.", "A6-F"),
               ("Is the step between tiers clear at command zoom?", "A6-T"),
               ("Torso plates separate slightly when the spine bends in the Hit clip. Should finals be skinned to the rig "
                "(recommended), or stay as rigid bone-attached pieces?", "A6 skinning")],
              "".join(body),
              ["Built with <code>blender -b --factory-startup --python tools/assets/blockouts/blender_a6_gear_blockout.py</code>. "
               "Prints <code>A6 BLOCKOUT OK</code> and 16 renders.",
               "Each piece is joined per bone and parented to that bone of the published lineage rigs, which share one 17-bone rest "
               "skeleton. Rigid pieces cannot bend, so gaps show on deep bends; skinned finals would remove them.",
               "From the front, the Attack clip looks small at this distance; judge the swing in the close renders."])


# ====================================================================== A1
def build_a1(site: Path) -> None:
    src = CAP / "a1_region_blockout"
    p = Page("a1_blockout", src, site, True)
    R = "raw"
    st = json.loads((src / "a1_kit_blockout_stats.json").read_text(encoding="utf-8"))
    body = []
    for region, name, pal in (("valley", "Temperate river valley", "VB late-summer gold"),
                              ("forest", "Sun-Stalkers' dense forest", "FB amber understorey")):
        rk = "V" if region == "valley" else "F"
        inner = (p.option(f"A1-{rk}K", "Trees at true size", f"{region}_kit.png",
                          "Three variants of each tree, left to right, beside a Stalker adult.", R)
                 + p.option(f"A1-{rk}K", "Ground pieces", f"{region}_kit_small.png",
                            "Columns are the piece types; rows are variants A, B and C.", R))
        body.append(family(f"{region}-kit", f"{name}: kit in {pal}", "Every kit piece is one named mesh, ready to scatter.", inner, 480))
        inner = (p.option(f"A1-{rk}B", "Eye level", f"{region}_B_eye.png", "", R)
                 + p.option(f"A1-{rk}B", "Command zoom", f"{region}_B_command.png",
                            "With the canopy cut-away." if region == "forest" else "", R))
        body.append(family(f"{region}-scene", f"{name}: the approved palette in place", "With the atmosphere effect you approved.", inner, 380))
    body.append(raw_family("canopy", "Revision: forest canopy at command zoom in the approved palette",
                           "You approved the cut-away. It hides crowns near the camera's line of sight; it needs gameplay or shader support.",
                           before_after(p.shot("forest_B_command_canopy.png", "Full canopy", R),
                                        p.shot("forest_B_command.png", "Canopy cut-away", R), "full canopy", "cut-away")))
    cdir = CAP / "a1_region_style_tests" / "raw"
    body.append(raw_family("kit-revision", "Revision: concept lineup to kit",
                           "The concept showed one of each piece in palette A. The kit now has three variants of each, in your palette.",
                           before_after(p.shot_from(cdir, "forest_lineup.png", "Concept forest lineup", True, "concept"),
                                        p.shot("forest_kit.png", "Forest kit trees", R), "concept lineup", "kit, palette FB")))
    rows = []
    for region in ("valley", "forest"):
        kinds: dict[str, list[int]] = {}
        for k, v in st[region].items():
            if k.startswith("_"):
                continue
            kinds.setdefault(k.split("_")[1], []).append(v)
        for kind, vs in kinds.items():
            rows.append([f"{region.title()} {esc(kind)}", " / ".join(f"{v:,}" for v in vs)])
        rows.append([f"<strong>{region.title()} GLB</strong>", kb(st[region]["_glb_bytes"])])
    body.append(raw_family("numbers", "Triangles per piece", "Variants A / B / C. GLBs are kept under <code>captures/</code>.",
                           table(["Piece", "Triangles"], rows)))
    p.publish("Region Kit Blockout", "A1 · Regional sets · blockout gallery", "Region kit blockout",
              "The valley kit in late-summer gold and the forest kit in amber understorey, three variants of every piece at game scale, "
              "placed back in both regions with the atmosphere effect and the forest canopy cut-away.",
              [("Are the valley pieces right to take to final? Name any to reshape, add or drop.", "A1-VK"),
               ("Are the forest pieces right? The giant trees are 22–34 m tall.", "A1-FK"),
               ("Does the late-summer gold read well next to the forest's amber, or should the two regions contrast more?",
                "A1-VB, A1-FB")],
              "".join(body),
              ["Built with <code>blender -b --factory-startup --python tools/assets/blockouts/blender_a1_kits_blockout.py</code>. "
               "Prints <code>A1 BLOCKOUT OK</code>. The scenes reuse <code>blender_a1_regions.py</code> with palettes VB and FB.",
               "Variants share a piece's topology and differ in size and shape, so each type has one triangle count.",
               "Terrain and placement are still illustrative; the real regions follow the layout approved in Phase O0."])


# ====================================================================== A4
def build_a4(site: Path) -> None:
    src = CAP / "a4_map_blockout"
    p = Page("a4_blockout", src, site, False)
    st = json.loads((src / "sheet_stats.json").read_text(encoding="utf-8"))
    body = []
    inner = p.option("A4-B", "World map at 1600 × 900", "map_mock_1600x900.png",
                     "Bark cloth, charcoal linework, framed ochre stamps and the puff waypoint, at the game's base resolution.")
    body.append(family("mock", "The approved style at game size", "Shown at 1:1 with the base viewport. Enlarge it to see true pixels.",
                       inner, 700))
    cdir = CAP / "a4_map_art_concept"
    body.append(raw_family("revision", "Revision: frames now mark the place type",
                           "You asked for the frame shape to stand for the place type. The ochre stamps now sit in a charcoal frame: "
                           "circle for settlements, house for structures, diamond for landmarks, hexagon for shrines, triangle for danger, "
                           "rounded square for crossings.",
                           before_after(p.shot_from(cdir, "map_barkcloth_stamp.png", "Concept: bark cloth with plain stamps", False, "concept"),
                                        p.shot("map_mock_1600x900.png", "Blockout: framed stamps"), "plain stamps", "framed stamps")))
    inner = (p.option("A4-P", "Every pictogram at 32, 24 and 16 px", "pictograms_review_1x.png", "True size on the bark cloth.", pixel=True)
             + p.option("A4-P", "Zoomed 3×", "pictograms_review_zoom3x.png", "Nearest-neighbour zoom of the first rows.", pixel=True))
    body.append(family("pictos", "Pictograms at in-game sizes", "32 px for the valley zoom, 24 px for district and 16 px for the radar.",
                       inner, 460))
    inner = "".join(p.option("A4-P", f"{s} px atlas", f"pictograms_stamp_{s}px_atlas.png",
                             f"{st[f'captures/galleries/a4_map_blockout/pictograms_stamp_{s}px_atlas.png']['px'][0]} × "
                             f"{st[f'captures/galleries/a4_map_blockout/pictograms_stamp_{s}px_atlas.png']['px'][1]} px, transparent.",
                             pixel=True) for s in (32, 24, 16))
    body.append(family("atlas", "Atlases", "57 pictograms on a 12-column grid, with an index file giving each key's cell.", inner, 300))
    body.append(raw_family("tile", "Revision: the bark cloth now tiles",
                           "The concept swatch showed seams when repeated. The blockout tile crossfades its edges so it repeats cleanly.",
                           before_after(p.shot("barkcloth_repeat_before.png", "Concept swatch repeated 2 × 2"),
                                        p.shot("barkcloth_repeat_after.png", "Tile repeated 2 × 2"), "seams", "seamless")))

    anim, _ = p.image("waypoint_puffs_preview.gif")
    still, _ = p.image("waypoint_puffs_reduced_motion.png")
    sheet, _ = p.image("waypoint_puffs_sheet_48x128x12.png")
    wp = (f'<div class="opt"><div class="pair">'
          f'<button class="shot gif-anim" data-cap="Puff waypoint, animated"><img class="px" loading="lazy" src="{anim}" alt="Puff waypoint animated"></button>'
          f'<button class="shot" data-cap="Puff waypoint, Reduced Motion"><img class="px" loading="lazy" src="{still}" alt="Puff waypoint still"></button>'
          f'</div><div class="cap"><div class="t"><span class="opt-id">A4-W2</span><span class="n">Puff column</span></div>'
          f'<div class="d">Left: animated at 3×. Right: Reduced Motion still at 1×.</div></div></div>'
          f'<div class="opt"><button class="shot" data-cap="Sprite sheet"><img class="px" loading="lazy" src="{sheet}" alt="Puff sprite sheet"></button>'
          f'<div class="cap"><div class="t"><span class="opt-id">A4-W2</span><span class="n">Sprite sheet</span></div>'
          f'<div class="d">12 frames of 48 × 128 px.</div></div></div>')
    body.append(family("waypoint", "Puff waypoint column", "Your pick, A4-W2.", wp, 320))
    rows = [[f"<code>{esc(Path(k).name)}</code>", f"{v['px'][0]} × {v['px'][1]}", kb(v["bytes"])] for k, v in st.items()]
    body.append(raw_family("numbers", "Sheet sizes", "", table(["File", "Pixels", "Size"], rows)))
    p.publish("Map Art Blockout", "A4 · Map art · blockout gallery", "Map art blockout",
              "Your picks at in-game size: the bark-cloth tile, charcoal linework, framed ochre-stamp pictograms at 32, 24 and 16 px, "
              "and the puff waypoint as a sprite sheet, put together in a 1600 × 900 map.",
              [("Do the framed stamps read at 16 px on the radar, or should the radar drop the frames?", "A4-P"),
               ("I read your S1 and S2 picks as charcoal for the terrain and ochre stamps for the pictograms. Is that right?", "A4-S1, A4-S2"),
               ("Is the waypoint column the right size on the map?", "A4-W2")],
              "".join(body),
              ["Generated with <code>python tools/assets/blockouts/game_size_sheets.py</code>, which prints "
               "<code>GAME SIZE SHEETS OK pictograms=57 icons=15 files=15</code>.",
               "The geography is still the illustrative concept valley. Final map art draws from the layout approved in Phase O0.",
               "Frames are drawn in charcoal with a pale wash inside, so the ochre stamp keeps its colour on the cloth."])


# ====================================================================== A8
def build_a8(site: Path) -> None:
    src = CAP / "a8_ui_blockout"
    p = Page("a8_blockout", src, site, False)
    st = json.loads((src / "sheet_stats.json").read_text(encoding="utf-8"))
    body = []
    inner = (p.option("A8-C1", "Twin bars at 1600 × 900", "hud_twin_bars_1600x900.png",
                      "Chieftain readout over a PSX-filtered A1 valley blockout, with the resource strip, combat dock and radar "
                      "placeholders for scale.")
             + p.option("A8-C1", "Readout zoomed 2×", "hud_twin_bars_zoom2x.png", "Wound icons at 20 px under the bars.", pixel=True))
    body.append(family("hud", "Twin-bar readout in the HUD", "Your pick, A8-C1, at the game's base resolution.", inner, 520))
    cdir = CAP / "a8_ui_effects_concept"
    body.append(raw_family("revision", "Revision: readout options to the chosen readout",
                           "",
                           before_after(p.shot_from(cdir, "chieftain_readouts.png", "Concept: three readouts", False, "concept"),
                                        p.shot("hud_twin_bars_zoom2x.png", "Blockout: twin bars in place", pixel=True),
                                        "three options", "twin bars in the HUD")))
    inner = (p.option("A8-I2", "Icons at 64, 32 and 20 px", "icons_review_1x.png", "True size on the HUD surface.", pixel=True)
             + "".join(p.option("A8-I2", f"{s} px atlas", f"icons_stamp_{s}px_atlas.png", "Transparent, 8 columns.", pixel=True)
                       for s in (64, 32, 20)))
    body.append(family("icons", "Ochre-stamp combat icons", "Damage types, hit zones, wounds and stamina, 15 icons.", inner, 300))
    inner = (p.option("A8-M1", "Overlay atlas", "wound_masks_painted_64_atlas.png",
                      "64 px colour and alpha. Columns: bruise, cut, puncture. Rows: reduced and full gore.", pixel=True)
             + p.option("A8-M1", "Blended on four surfaces", "wound_masks_preview_3x.png", "Skin, fur, scale and hide at 3×.", pixel=True))
    body.append(family("masks", "Painted wound masks", "Your pick, A8-M1, as overlays that blend over any base texture.", inner, 420))

    def fx(oid, name, stem, desc):
        anim, _ = p.image(f"{stem}_preview.gif")
        still, _ = p.image(f"{stem}_reduced_motion.png")
        sheet_name = next(Path(k).name for k in st if Path(k).name.startswith(stem + "_sheet"))
        sheet, _ = p.image(sheet_name)
        info = st[f"captures/galleries/a8_ui_blockout/{sheet_name}"]
        return (f'<div class="opt"><div class="pair">'
                f'<button class="shot gif-anim" data-cap="{esc(name)}"><img class="px" loading="lazy" src="{anim}" alt="{esc(name)} animated"></button>'
                f'<button class="shot" data-cap="{esc(name)}, Reduced Motion"><img class="px" loading="lazy" src="{still}" alt="{esc(name)} still"></button>'
                f'<button class="shot" data-cap="{esc(name)} sprite sheet"><img class="px" loading="lazy" src="{sheet}" alt="{esc(name)} sprite sheet"></button>'
                f'</div><div class="cap"><div class="t"><span class="opt-id">{oid}</span><span class="n">{esc(name)}</span></div>'
                f'<div class="d">{desc} {info["frames"]} frames of {info["frame_px"][0]} × {info["frame_px"][1]} px. '
                f'Animated preview, Reduced Motion still, then the sheet.</div></div></div>')

    inner = (fx("A8-W2", "Puff smoke", "fx_puff_smoke", "Hearth and chimney smoke.")
             + fx("A8-R3", "Shrine: smoke and embers", "fx_shrine_smoke_embers", "Plays once when a shrine is armed.")
             + fx("A8-L1", "Lava embers, sparse", "fx_lava_embers_sparse",
                  "You didn't pick a density, so this uses the sparse option. Say if you want dense."))
    body.append(family("fx", "Effect sprite sheets", "Your picks, as looping sheets.", inner, 380))
    rows = [[f"<code>{esc(Path(k).name)}</code>", f"{v['px'][0]} × {v['px'][1]}", kb(v["bytes"])] for k, v in st.items()]
    body.append(raw_family("numbers", "Sheet sizes", "", table(["File", "Pixels", "Size"], rows)))
    p.publish("Interface Blockout", "A8 · Interface and effects · blockout gallery", "Interface and effects blockout",
              "Your picks at in-game size: ochre-stamp icons, the twin-bar chieftain readout in a 1600 × 900 HUD, painted wound "
              "overlays, and sprite sheets for puff smoke, the shrine and lava embers.",
              [("Is the twin-bar readout the right size and place in the HUD?", "A8-C1"),
               ("Do the 20 px icons still read?", "A8-I2"),
               ("Sparse or dense lava embers? I used sparse.", "A8-L1, A8-L2"),
               ("Should the puff smoke be the same for hearths and the waypoint, or stay separate?", "A8-W2")],
              "".join(body),
              ["Generated with <code>python tools/assets/blockouts/game_size_sheets.py</code>.",
               "Final effects will be Godot particles or shaders that follow the Reduced Motion preference. These sheets fix the "
               "shapes, colours and timing.",
               "The HUD around the readout is a placeholder for scale. The HUD layout comes from the gameplay side."])


# ====================================================================== A7
RANDOM_JS = """
document.querySelectorAll('[data-rand]').forEach(btn => btn.addEventListener('click', () => {
  const box = btn.closest('.snd');
  const auds = [...box.querySelectorAll('audio')];
  auds.forEach(a => { a.pause(); a.currentTime = 0; });
  const pick = auds[Math.floor(Math.random() * auds.length)];
  box.querySelectorAll('.picked').forEach(s => s.textContent = 'Playing ' + pick.dataset.v.toUpperCase());
  pick.play();
}));
"""


def build_a7(site: Path) -> None:
    src = CAP / "a7_audio_blockout"
    p = Page("a7_blockout", src, site, False)
    manifest = json.loads((src / "manifest.json").read_text(encoding="utf-8"))
    groups = json.loads((src / "variant_groups.json").read_text(encoding="utf-8"))
    by_file = {e["file"]: e for e in manifest}
    target = {"ambience": -24, "lava": -22, "waterfall": -22, "breath": -24, "swing": -18, "impact": -16, "guard": -16,
              "parry": -16, "stinger": -18}
    fams = [("ambience", "Regional ambience"), ("swing", "Swings"), ("impact", "Impacts by damage type and surface"),
            ("guard", "Guard"), ("parry", "Parry"), ("breath", "Exhaustion breathing"), ("stinger", "Shrine stingers"),
            ("lava", "Lava"), ("waterfall", "Waterfall")]
    body = []
    rows = []
    total = 0
    for fk, title in fams:
        cards = ""
        for cue, files in groups.items():
            es = [by_file[f] for f in files]
            if es[0]["family"] != fk:
                continue
            auds = ""
            for e in es:
                rel = p.copy(e["file"])
                total += (src / e["file"]).stat().st_size
                auds += (f'<div><span class="len">{e["variant"].upper()} · {e["seconds"]:.2f} s · {e["rms_dbfs"]:.1f} dBFS RMS</span>'
                         f'<audio controls preload="none"{" loop" if e["loop"] else ""} data-v="{e["variant"]}" src="{rel}"></audio></div>')
                low = e["rms_dbfs"] < target[fk] - 0.6
                rows.append([f"<code>{esc(e['file'])}</code>", f"{e['seconds']:.2f}", f"{e['rms_dbfs']:.1f}",
                             f"{target[fk]}", f"{e['peak_dbfs']:.1f}", "yes" if e["loop"] else "",
                             "peak-limited" if low else "on target"])
            cards += (f'<div class="snd"><div class="cap"><div class="t"><span class="opt-id">{esc(cue)}</span>'
                      f'<span class="n">{esc(es[0]["title"].split(" (")[0])}</span></div></div>'
                      f'<div class="pair">{auds}</div>'
                      f'<div class="t"><button type="button" class="chip" data-rand>Play a random variant</button>'
                      f'<span class="len picked" aria-live="polite"></span></div></div>')
        body.append(family(fk, title, "Each cue has variants A and B. In game, the cue picks one at random each time it plays.", cards, 420))
    body.append(raw_family("numbers", "Levels", "Loudness is matched per family, under a −1 dBFS peak ceiling. Short, spiky sounds hit "
                           "the ceiling before they reach the target, so they sit quieter; the game can raise them with a per-cue gain.",
                           table(["File", "Seconds", "RMS dBFS", "Target", "Peak dBFS", "Loop", "Level"], rows)))
    body.append(f"<script>{RANDOM_JS}</script>")
    p.publish("Audio Blockout", "A7 · Audio · blockout gallery", "Audio blockout",
              "Every A7 cue at 44.1 kHz in two variants, A and B, matched in loudness per family. As you asked, both variants are kept "
              "and the game picks one at random: a slash on plate plays A or B. Use the random button on each cue to hear that.",
              [("Do any variants sound wrong, harsh or clicky? Name the file.", "A7 files"),
               ("Is the balance between families right: ambience lowest, impacts loudest?", "A7 levels"),
               ("Do the new B variants for hide and plate impacts differ enough from A?", "impact_*_hide_b, impact_*_plate_b")],
              "".join(body),
              ["Rendered with <code>python tools/audio/concepts/generate_a7_blockout.py</code>, which prints "
               "<code>A7 BLOCKOUT OK 42</code>. Mono, 16-bit, 44,100 Hz, matching <code>generate_stone_age_audio.py</code>.",
               f"42 files, {kb(total)} in all, kept under <code>captures/</code> and out of Git. <code>variant_groups.json</code> lists the "
               "21 cues and their two files for the random pick, which is logged as a gameplay request for <code>SoundManager</code>.",
               "Loops are checked for a seamless wrap. Nobody has listened to them all the way through yet, so listen for clicks at the loop "
               "point."])


BUILDERS = {"a5": build_a5, "a6": build_a6, "a1": build_a1, "a4": build_a4, "a8": build_a8, "a7": build_a7}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--site", required=True, type=Path)
    ap.add_argument("keys", nargs="*")
    a = ap.parse_args()
    for k in a.keys or list(BUILDERS):
        BUILDERS[k](a.site)
    print("BLOCKOUT GALLERIES OK")


if __name__ == "__main__":
    main()
