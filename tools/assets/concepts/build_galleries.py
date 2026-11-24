"""Build the owner review galleries for the overhaul concept batches.

Reads the concept captures under captures/galleries/ and writes one static page per batch
(index.html plus copied images or audio) into a site folder outside the project, ready to
publish as a private, commentable page. Blender renders are passed through the PSX post
filter at native resolution; the page shows them upscaled with nearest-neighbour sampling
and can switch back to the unfiltered render.

    python tools/assets/concepts/build_galleries.py --site <folder> [a4 a5 a6 a7 a8 a1]
"""
from __future__ import annotations

import argparse
import html
import json
import shutil
import sys
from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
import glyphs  # noqa: E402
from psx_post import psx  # noqa: E402

REPO = HERE.parents[2]
CAPTURES = REPO / "captures" / "galleries"
DATE = "24 November 2026"

CSS = """
:root {
  /* Layout: a review sheet. Header, the questions to answer, then one section per asset family
     with a grid of lettered options the owner can comment on. */
  --ink: #151917; --surface: #1d221f; --raised: #262c28; --edge: #4e5041;
  --bone: #f1e9d8; --muted: #b6b8a9; --gold: #e1b777; --moss: #b4cb9d; --blood: #d86452;
  --display: "Alegreya SC", "Palatino Linotype", Georgia, serif;
  --body: "Alegreya Sans", "Segoe UI", system-ui, sans-serif;
  --mono: "IBM Plex Mono", ui-monospace, Consolas, monospace;
  color-scheme: dark;
}
@media (prefers-color-scheme: light) { :root:not([data-theme="dark"]) {
  --ink: #e9e4d6; --surface: #f4f0e6; --raised: #ffffff; --edge: #b3aa92;
  --bone: #1d211e; --muted: #555a4e; --gold: #85561a; --moss: #46653a; --blood: #a8352a; color-scheme: light; } }
:root[data-theme="light"] {
  --ink: #e9e4d6; --surface: #f4f0e6; --raised: #ffffff; --edge: #b3aa92;
  --bone: #1d211e; --muted: #555a4e; --gold: #85561a; --moss: #46653a; --blood: #a8352a; color-scheme: light; }
body { background: var(--ink); color: var(--bone); font: 16px/1.5 var(--body); }
.wrap { max-width: 1240px; margin: 0 auto; padding-block: 28px 64px;
  padding-left: max(16px, env(safe-area-inset-left, 0px)); padding-right: max(16px, env(safe-area-inset-right, 0px));
  display: grid; gap: 40px; }
header { display: grid; gap: 14px; }
.eyebrow { font: 500 13px/1 var(--mono); letter-spacing: .08em; text-transform: uppercase; color: var(--gold); }
h1 { font: 600 clamp(30px, 5vw, 46px)/1.05 var(--display); margin: 0; text-wrap: balance; }
h2 { font: 600 26px/1.15 var(--display); margin: 0; text-wrap: balance; }
h3 { font: 600 18px/1.25 var(--body); margin: 0; }
p { margin: 0; max-width: 68ch; }
.lead { color: var(--muted); font-size: 17px; }
.meta { display: flex; flex-wrap: wrap; gap: 8px 18px; font: 13px/1.4 var(--mono); color: var(--muted); }
.chip { display: inline-flex; align-items: center; gap: 6px; padding: 3px 9px; border: 1px solid var(--edge);
  border-radius: 3px; font: 500 12px/1.4 var(--mono); letter-spacing: .04em; color: var(--bone); background: var(--surface); }
.chip.pending { border-color: var(--gold); color: var(--gold); }
.reply { background: var(--surface); border-left: 3px solid var(--gold); padding: 14px 16px; display: grid; gap: 6px; }
.reply code, td code, .opt-id { font-family: var(--mono); }
.questions { display: grid; gap: 12px; }
.questions ol { margin: 0; padding-left: 1.4em; display: grid; gap: 10px; max-width: 80ch; }
.questions li::marker { font-family: var(--mono); color: var(--gold); }
.questions .ids { font: 13px var(--mono); color: var(--gold); white-space: nowrap; }
section.family { display: grid; gap: 16px; border-top: 1px solid var(--edge); padding-top: 24px; }
.family > header { gap: 6px; }
.grid { display: grid; gap: 18px; grid-template-columns: repeat(auto-fill, minmax(var(--min, 260px), 1fr)); }
.opt { display: grid; gap: 8px; align-content: start; min-width: 0; }
.shot { all: unset; cursor: zoom-in; display: block; background: var(--surface); border: 1px solid var(--edge); line-height: 0; }
.shot:focus-visible { outline: 2px solid var(--gold); outline-offset: 2px; }
.shot img { width: 100%; height: auto; max-width: 100%; }
img.px { image-rendering: pixelated; }
.cap { display: grid; gap: 2px; min-width: 0; }
.cap .t { display: flex; gap: 10px; align-items: baseline; flex-wrap: wrap; }
.opt-id { font-size: 13px; font-weight: 600; color: var(--gold); }
.cap .n { font-weight: 600; }
.cap .d { color: var(--muted); font-size: 14.5px; }
.ba { display: grid; gap: 18px; grid-template-columns: repeat(auto-fit, minmax(280px, 1fr)); }
.ba .tag { font: 600 12px var(--mono); letter-spacing: .08em; text-transform: uppercase; color: var(--muted); }
.ba .tag.after { color: var(--moss); }
.tablewrap { overflow-x: auto; border: 1px solid var(--edge); }
table { border-collapse: collapse; width: 100%; font-size: 14.5px; }
th, td { text-align: left; padding: 6px 10px; border-bottom: 1px solid var(--edge); vertical-align: top; }
th { font: 600 12px var(--mono); letter-spacing: .06em; text-transform: uppercase; color: var(--muted); background: var(--surface); }
td.num { font-variant-numeric: tabular-nums; font-family: var(--mono); color: var(--muted); }
.toolbar { position: sticky; top: env(safe-area-inset-top, 0px); z-index: 5; background: var(--ink);
  display: flex; flex-wrap: wrap; gap: 10px; align-items: center; padding-block: 8px; border-bottom: 1px solid var(--edge); }
body::before { content: ""; position: fixed; inset: 0 0 auto; height: env(safe-area-inset-top, 0px); z-index: 10; background: var(--ink); }
.seg { display: inline-flex; border: 1px solid var(--edge); }
.seg button { font: 500 13px var(--mono); background: var(--surface); color: var(--muted); border: 0; padding: 6px 12px; cursor: pointer; }
.seg button[aria-pressed="true"] { background: var(--gold); color: var(--ink); }
.seg button:focus-visible { outline: 2px solid var(--gold); outline-offset: -2px; }
.toolbar .hint { font-size: 14px; color: var(--muted); }
.notes { display: grid; gap: 10px; color: var(--muted); font-size: 15px; }
.notes ul { margin: 0; padding-left: 1.2em; display: grid; gap: 6px; max-width: 90ch; }
.notes code { font: 13px var(--mono); color: var(--bone); background: var(--surface); padding: 1px 5px; overflow-wrap: anywhere; }
audio { width: 100%; height: 36px; }
.snd { background: var(--surface); border: 1px solid var(--edge); padding: 12px; display: grid; gap: 8px; }
.snd .len { font: 12px var(--mono); color: var(--muted); }
.pair { display: grid; gap: 12px; grid-template-columns: repeat(auto-fit, minmax(240px, 1fr)); }
dialog { border: 1px solid var(--edge); background: var(--ink); color: var(--bone); padding: 12px; max-width: min(96vw, 1500px); }
dialog::backdrop { background: rgb(0 0 0 / .8); }
dialog img { display: block; max-width: 100%; max-height: 80vh; width: auto; margin: 0 auto; }
dialog .row { display: flex; justify-content: space-between; gap: 12px; align-items: baseline; margin-top: 10px; }
dialog button { font: 13px var(--mono); background: var(--surface); color: var(--bone); border: 1px solid var(--edge); padding: 6px 12px; cursor: pointer; }
@media (prefers-reduced-motion: reduce) { .gif-anim { display: none; } .gif-still { display: block !important; } }
"""

JS = """
const dlg = document.getElementById('lightbox');
const dimg = dlg.querySelector('img');
const dcap = dlg.querySelector('.lcap');
document.querySelectorAll('.shot').forEach(b => b.addEventListener('click', () => {
  const img = b.querySelector('img');
  dimg.src = img.currentSrc || img.src; dimg.className = img.className;
  const s = img.naturalWidth < 700 ? Math.min(3, Math.floor(1400 / img.naturalWidth)) : 1;
  dimg.style.width = (img.naturalWidth * s) + 'px';
  dcap.textContent = b.dataset.cap || '';
  dlg.showModal();
}));
dlg.querySelector('button').addEventListener('click', () => dlg.close());
dlg.addEventListener('click', e => { if (e.target === dlg) dlg.close(); });
const seg = document.querySelectorAll('.seg [data-mode]');
function setMode(m) {
  seg.forEach(b => b.setAttribute('aria-pressed', String(b.dataset.mode === m)));
  document.querySelectorAll('img[data-psx]').forEach(i => {
    i.src = m === 'raw' ? i.dataset.raw : i.dataset.psx;
    i.classList.toggle('px', m !== 'raw');
  });
  try { localStorage.setItem('cf-gallery-mode', m); } catch (e) {}
}
seg.forEach(b => b.addEventListener('click', () => setMode(b.dataset.mode)));
let saved = null; try { saved = localStorage.getItem('cf-gallery-mode'); } catch (e) {}
if (seg.length && saved === 'raw') setMode('raw');
"""


def esc(s: str) -> str:
    return html.escape(s, quote=True)


class Page:
    def __init__(self, key: str, src: Path, site: Path, psx_mode: bool):
        self.key = key
        self.src = src
        self.site = site / key
        if self.site.exists():
            shutil.rmtree(self.site)
        (self.site / "img").mkdir(parents=True)
        self.psx_mode = psx_mode
        self.files: list[str] = []

    # -- assets
    def image(self, name: str, raw_dir: str = "") -> tuple[str, str | None]:
        """Copy an image; for 3D renders also write a PSX version. Returns (src, raw)."""
        source = self.src / raw_dir / name if raw_dir else self.src / name
        if not source.exists():
            raise FileNotFoundError(source)
        if raw_dir:
            raw_rel = f"img/raw_{name}"
            shutil.copyfile(source, self.site / raw_rel)
            psx_rel = f"img/{name}"
            psx(Image.open(source), upscale=1).save(self.site / psx_rel, optimize=True)
            self.files += [raw_rel, psx_rel]
            return psx_rel, raw_rel
        rel = f"img/{name}"
        shutil.copyfile(source, self.site / rel)
        self.files.append(rel)
        return rel, None

    def copy(self, name: str, sub: str = "audio") -> str:
        (self.site / sub).mkdir(exist_ok=True)
        rel = f"{sub}/{name}"
        shutil.copyfile(self.src / name, self.site / rel)
        self.files.append(rel)
        return rel

    # -- markup
    def shot(self, name: str, cap: str, raw_dir: str = "", pixel: bool = False) -> str:
        src, raw = self.image(name, raw_dir)
        if raw:
            return (f'<button class="shot" data-cap="{esc(cap)}" aria-label="Enlarge {esc(cap)}">'
                    f'<img class="px" loading="lazy" src="{src}" data-psx="{src}" data-raw="{raw}" alt="{esc(cap)}"></button>')
        cls = ' class="px"' if pixel else ""
        return (f'<button class="shot" data-cap="{esc(cap)}" aria-label="Enlarge {esc(cap)}">'
                f'<img{cls} loading="lazy" src="{src}" alt="{esc(cap)}"></button>')

    def option(self, oid: str, name: str, img: str, desc: str = "", raw_dir: str = "", pixel: bool = False) -> str:
        cap = f"{oid} · {name}"
        return (f'<div class="opt">{self.shot(img, cap, raw_dir, pixel)}<div class="cap"><div class="t">'
                f'<span class="opt-id">{esc(oid)}</span><span class="n">{esc(name)}</span></div>'
                + (f'<div class="d">{desc}</div>' if desc else "") + "</div></div>")

    def write(self, title: str, eyebrow: str, h1: str, lead: str, questions: list[tuple[str, str]],
              body: str, notes: list[str], chip: str = "Concept · awaiting your verdict",
              branch: str = "overhaul-assets", exports: str = "No final exports",
              reply: str = "Options you don't pick are dropped before blockouts.") -> None:
        q = "".join(f"<li>{text} <span class=\"ids\">{esc(ids)}</span></li>" for text, ids in questions)
        tb = ""
        if self.psx_mode:
            tb = ('<div class="toolbar"><div class="seg" role="group" aria-label="Image filter">'
                  '<button type="button" data-mode="psx" aria-pressed="true">PSX filter</button>'
                  '<button type="button" data-mode="raw" aria-pressed="false">Raw render</button></div>'
                  '<span class="hint">Click any image to enlarge it.</span></div>')
        else:
            tb = '<div class="toolbar"><span class="hint">Click any image to enlarge it.</span></div>'
        n = "".join(f"<li>{x}</li>" for x in notes)
        page = f"""<title>{esc(title)}</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Alegreya+SC:wght@500;700&family=Alegreya+Sans:ital,wght@0,400;0,500;0,700;1,400&family=IBM+Plex+Mono:wght@400;500;600&display=swap">
<style>{CSS}</style>
<div class="wrap">
<header>
  <div class="eyebrow">{esc(eyebrow)}</div>
  <h1>{esc(h1)}</h1>
  <p class="lead">{lead}</p>
  <div class="meta"><span class="chip pending">{esc(chip)}</span><span>{DATE}</span><span>Branch {esc(branch)}</span><span>{esc(exports)}</span></div>
  <div class="reply"><strong>How to reply</strong><p>Comment on this page with the option IDs you want, such as <code>{esc(questions[0][1].split(',')[0].strip())}</code>, and anything to change. {reply}</p></div>
</header>
<section class="questions"><h2>Choices for you</h2><ol>{q}</ol></section>
{tb}
{body}
<section class="family notes"><h2>Method and limits</h2><ul>{n}</ul></section>
</div>
<dialog id="lightbox" aria-label="Enlarged image"><img alt=""><div class="row"><span class="lcap"></span><button type="button">Close</button></div></dialog>
<script>{JS}</script>
"""
        (self.site / "index.html").write_text(page, encoding="utf-8")
        (self.site / "files.json").write_text(json.dumps(self.files, indent=1), encoding="utf-8")
        print(f"GALLERY {self.key}: {len(self.files)} files -> {self.site / 'index.html'}")


def family(fid: str, title: str, lead: str, inner: str, min_w: int = 260) -> str:
    return (f'<section class="family" id="{fid}"><header><h2>{esc(title)}</h2><p class="lead">{lead}</p></header>'
            f'<div class="grid" style="--min:{min_w}px">{inner}</div></section>')


def raw_family(fid: str, title: str, lead: str, inner: str) -> str:
    return (f'<section class="family" id="{fid}"><header><h2>{esc(title)}</h2><p class="lead">{lead}</p></header>'
            f'{inner}</section>')


# ====================================================================== A5
def build_a5(site: Path) -> None:
    p = Page("a5", CAPTURES / "a5_outpost_concept", site, True)
    R = "raw"
    dirs = [
        ("waystation", "Stake-ring waystation",
         "Sharpened stake ring round a hide lean-to and a tall flag pole. The tallest silhouette at command zoom and the most clearly defended."),
        ("cairn", "Cairn depot",
         "Drystone ring with a trimmed cairn marker, a hide awning and stacked logs. Lowest outline; reads as permanent and claimed."),
        ("stilts", "Stilt store",
         "Raised thatched store on six poles with a ladder; goods sit under the floor. Strong, distinct outline that suits wet ground and riverbanks."),
        ("hidepost", "Hide-tent trading post",
         "Painted hide tent with an antler standard and a pole rack for goods. Most nomadic in character and the least defensive."),
    ]
    body = []
    inner = "".join(p.option(f"A5-{i + 1}", name, f"{k}_hero.png", desc + " Shown beside the Sleeping Hut and a Crag-Born adult.", R)
                    for i, (k, name, desc) in enumerate(dirs))
    body.append(family("directions", "Four directions at command zoom",
                       "Game scale, 30° command camera. The gold ring is the proposed 3.2 m footprint radius; the live Sleeping Hut "
                       "sits behind each one for comparison.", inner, 270))
    inner = "".join(p.option(f"A5-{i + 1}", name, f"{k}_eye.png", "Eye level, 1.65 m camera.", R) for i, (k, name, _d) in enumerate(dirs))
    body.append(family("eye", "The same four at eye level", "How each reads walking up to it in third or first person.", inner, 270))
    stages = ["Intact (above 66% HP)", "Damaged (33–66%)", "Critical (0–33%): smoke and embers", "Rubble (0%)"]
    for i, (k, name, _d) in enumerate(dirs):
        inner = "".join(p.option(f"A5-{i + 1}.S{j}", stages[j], f"{k}_stage{j}.png", "", R) for j in range(4))
        body.append(family(f"stages-{k}", f"A5-{i + 1} {name}: damage stages",
                           "The four stages the building contract requires. Fragile parts tilt, scorch, then fall away; the "
                           "footprint stays readable in rubble.", inner, 220))
    stock = ["Empty", "Half stocked", "Full"]
    for i, (k, name, _d) in enumerate(dirs):
        inner = "".join(p.option(f"A5-{i + 1}.K{j}", stock[j], f"{k}_stock{j}.png", "", R) for j in range(3))
        body.append(family(f"stock-{k}", f"A5-{i + 1} {name}: stock levels",
                           "Proposed: the goods pile grows with stored resources so a glance shows whether the outpost is worth raiding.",
                           inner, 240))
    p.write("Outpost Concepts", "A5 · Outpost · concept gallery", "Outpost concepts",
            "Four structural directions for the new Outpost building, each shown in all four damage stages and three stock "
            "levels, at game scale beside the existing Crag-Born tribesman and Sleeping Hut.",
            [("Which direction should the Outpost take? You can also combine parts, such as the stilt store inside a stake ring.",
              "A5-1, A5-2, A5-3, A5-4"),
             ("Is a 3.2 m footprint radius right? The live Sleeping Hut uses about 2.4 m.", "A5 footprint"),
             ("Should the goods pile show stock levels, or stay fixed?", "A5-n.K0–K2")],
            "".join(body),
            ["Rendered in Blender 4.5 EEVEE with <code>tools/assets/concepts/blender_a5_outpost.py</code> and filtered with "
             "<code>psx_post.py</code> (32 levels, 4×4 Bayer dither). Use the toggle above to compare with the unfiltered render.",
             "Scale references are the published <code>crag_born_broad.glb</code> and <code>sleeping_hut.glb</code>; outposts are "
             "procedural blockout-grade geometry for direction only.",
             "Collider, node names and Stage_* export follow the existing building contract once Phase O0 publishes the Outpost contract. "
             "No GLB has been exported."])


# ====================================================================== A6
def build_a6(site: Path) -> None:
    p = Page("a6", CAPTURES / "a6_gear_concept", site, True)
    R = "raw"
    mats = [("padded", "Padded hide", "resists blunt"), ("layered", "Layered leather", "resists slash"),
            ("plate", "Bone and wood plates", "resists stab")]
    tiers = ["Tier 1: partial (forearms, shins, short torso)", "Tier 2: full zone coverage",
             "Tier 3: layered, with faction trim and crest"]
    body = []
    inner = (p.option("A6-W", "Wrapped silhouettes", "lineup_wrapped.png",
                      "Bare body, then padded, layered and plate at tiers 1–3, at 12 m on the 30° command camera.", R)
             + p.option("A6-B", "Bold silhouettes", "lineup_bold.png",
                        "The same sets 35% thicker, so material and tier read from further away.", R))
    body.append(family("lineup", "Silhouette weight at command zoom",
                       "Left to right: bare Crag-Born adult, then three materials × three tiers. This is the main readability test.",
                       inner, 420))
    for style, label in (("wrapped", "Wrapped"), ("bold", "Bold")):
        for mk, mname, resist in mats:
            inner = "".join(p.option(f"A6-{label[0]}.{mk[:2].upper()}{t}", f"{mname}, tier {t}", f"armour_{style}_{mk}_t{t}.png",
                                     tiers[t - 1] + ".", R) for t in (1, 2, 3))
            body.append(family(f"{style}-{mk}", f"{label}: {mname} ({resist})",
                               "Head, torso, arms and legs are separate pieces so zone coverage is visible.", inner, 220))
    inner = (p.option("A6-M1", "Mixed: plate head, layered torso", "mix_head_torso.png",
                      "Zones can mix materials. Each piece keeps its own palette so the mix reads.", R)
             + p.option("A6-M2", "Mixed: padded and layered", "mix_padded_layered.png", "", R))
    body.append(family("mixed", "Mixed sets", "Proposed: armour is equipped per zone, so a fighter can wear different materials.",
                       inner, 260))
    vs = [("full", "Full shaft"), ("stub", "Short stub"), ("snapped", "Snapped shaft")]
    for i, (v, vname) in enumerate(vs):
        inner = (p.option(f"A6-P{i + 1}", f"{vname}: close", f"stuck_{v}_close.png", "Arrows and a javelin in torso and limbs.", R)
                 + p.option(f"A6-P{i + 1}", f"{vname}: command zoom", f"stuck_{v}_command.png",
                            "Centre crop of the 12 m command camera.", R)
                 + p.option(f"A6-P{i + 1}", f"{vname}: in a hide buckler", f"stuck_{v}_shield.png",
                            "Shield hits use the published hide buckler.", R))
        body.append(family(f"stuck-{v}", f"A6-P{i + 1} Stuck projectiles: {vname.lower()}",
                           "Stuck arrows and javelins stay on the body after a hit.", inner, 240))
    p.write("Combat Gear Concepts", "A6 · Combat gear · concept gallery", "Combat gear concepts",
            "Zone armour in three materials and three tiers, shown at game scale on the Crag-Born broad body, plus three "
            "treatments for arrows and javelins that stay stuck after a hit.",
            [("Wrapped or bold silhouettes?", "A6-W, A6-B"),
             ("Should higher tiers add coverage (as shown) or only add thickness and trim over the same coverage?", "A6 tiers"),
             ("Which stuck-projectile treatment?", "A6-P1, A6-P2, A6-P3"),
             ("Are the three material palettes distinct enough: grey-khaki padded hide, brown layered leather, pale bone plates?",
              "A6 materials")],
            "".join(body),
            ["Rendered with <code>tools/assets/concepts/blender_a6_gear.py</code> on the published <code>crag_born_broad.glb</code> "
             "rest pose and filtered with <code>psx_post.py</code>.",
             "Armour is procedural concept geometry fitted to the rig's rest-pose joints; it is not skinned. Final pieces will bind to the "
             "17-bone rig and pass <code>verify_crag_born.gd</code> once Phase O0 publishes the gear contract.",
             "Faction trim is shown in the player's red. Final pieces keep a <code>FactionTrim</code> slot tinted at runtime."])


# ====================================================================== A4
def build_a4(site: Path) -> None:
    p = Page("a4", CAPTURES / "a4_map_art_concept", site, False)
    body = []
    hides = [("vellum", "Pale vellum", "Light scraped hide. Highest contrast for ink and fog."),
             ("smoked", "Smoked hide", "Darker and warmer; marks need the ochre fill to read."),
             ("patchwork", "Stitched patchwork", "Panels sewn together; the seams can follow region borders."),
             ("barkcloth", "Ochre-washed bark cloth", "Coarse fibres and an ochre wash; the most textured.")]
    inner = "".join(p.option(f"A4-H{i + 1}", n, f"map_{k}_stamp.png", d) for i, (k, n, d) in enumerate(hides))
    body.append(family("hides", "Map surface", "The same illustrative valley on each surface, with stamped pictograms, route, fog and "
                       "unit overlays.", inner, 420))
    inner = "".join(p.option(f"A4-H{i + 1}", f"{n}: swatch", f"hide_{k}.png", "512 px tiling test.") for i, (k, n, _d) in enumerate(hides))
    body.append(family("swatches", "Surface swatches", "Plain texture before any ink.", inner, 220))
    styles = [("charcoal", "Charcoal", "Rough hand-drawn lines with hatching; blood red for danger and alerts."),
              ("stamp", "Ochre stamp", "Ochre fill with a charcoal edge and grain, like a carved stamp."),
              ("token", "Framed token", "Clean marks in a frame whose shape gives the place type; gold for highlights.")]
    inner = "".join(p.option(f"A4-S{i + 1}", n, f"map_vellum_{k}.png", d) for i, (k, n, d) in enumerate(styles))
    body.append(family("styles", "Pictogram style on the map", "All three styles on pale vellum.", inner, 360))
    inner = "".join(p.option(f"A4-S{i + 1}", f"{n}: full set", f"pictograms_{k}.png",
                             "Every pictogram on the list below, including state variants and tribe marks.")
                    for i, (k, n, _d) in enumerate(styles))
    body.append(family("sheets", "Full pictogram sheets", "Enlarge a sheet to check each mark at full size.", inner, 340))
    zooms = [("valley", "Valley", "Settlements, landmarks and regions only."),
             ("district", "District", "Adds structures, crossings and squads."),
             ("close", "Close", "Adds footprints and hostile contacts.")]
    inner = "".join(p.option(f"A4-Z{i + 1}", f"{n} zoom", f"zoom_{k}.png", d) for i, (k, n, d) in enumerate(zooms))
    body.append(family("zoom", "Detail by zoom level", "Proposed: the map shows more pictograms as you zoom in.", inner, 340))
    fog = p.shot("fog_off.png", "Fog switched off")
    ba = (f'<div class="ba"><div class="opt"><span class="tag">Fog off</span>{fog}</div>'
          f'<div class="opt"><span class="tag after">Fog on: unexplored, last known, in sight</span>'
          f'{p.shot("map_vellum_stamp.png", "Fog on")}</div></div>')
    body.append(raw_family("fog", "Fog states", "Unexplored ground stays blank hide. Explored ground out of sight is shown at 80% "
                           "strength with last-known marks. Ground in sight is fully inked.", ba))
    smokes = [("ribbon", "Ribbon", "One thin wavering line. Light and quiet."),
              ("puffs", "Puffs", "Rising separate puffs. Reads as a signal fire."),
              ("pillar", "Pillar", "Solid column that leans with the wind. Easiest to spot.")]
    inner = ""
    for i, (k, n, d) in enumerate(smokes):
        inner += p.option(f"A4-W{i + 1}", f"{n}: far", f"smoke_{k}_far.png", d)
        inner += p.option(f"A4-W{i + 1}", f"{n}: near", f"smoke_{k}_near.png", "Near view with the HUD distance tag.")
    body.append(family("waypoint", "Smoke-column waypoint", "The world-space waypoint the map sets. Animated versions and "
                       "Reduced Motion stills are in the A8 gallery.", inner, 300))
    rows = []
    for g in glyphs.map_glyphs():
        rows.append(f"<tr><td><code>{esc(g.key)}</code></td><td>{esc(g.label.replace(chr(0xb7), '-'))}</td><td>{esc(g.category)}</td>"
                    f"<td>{esc(g.state or '')}</td></tr>")
    for k, label, _fn in glyphs.TRIBE_MARKS:
        rows.append(f"<tr><td><code>tribe_{esc(k)}</code></td><td>{esc(label)}</td><td>tribe mark</td><td></td></tr>")
    table = ('<div class="tablewrap"><table><thead><tr><th>Key</th><th>Pictogram</th><th>Category</th><th>State</th></tr></thead>'
             f"<tbody>{''.join(rows)}</tbody></table></div>")
    n_total = len(glyphs.map_glyphs()) + len(glyphs.TRIBE_MARKS)
    body.append(raw_family("list", f"Full pictogram list ({n_total})",
                           "Every map mark drawn in all three styles. Category sets the token frame: circle for settlements, house for "
                           "structures, diamond for landmarks, hexagon for shrines, triangle for danger and alerts, rounded square for "
                           "crossings, no frame for navigation.", table))
    p.write("Map Art Concepts", "A4 · Map art · concept gallery", "Map art concepts",
            "Four hide surfaces, three pictogram styles, zoom-dependent detail, fog states and the smoke-column waypoint, "
            "drawn on an illustrative valley. The geography is a placeholder, so judge the treatment rather than the layout.",
            [("Which map surface?", "A4-H1, A4-H2, A4-H3, A4-H4"),
             ("Which pictogram style?", "A4-S1, A4-S2, A4-S3"),
             ("For the token style, should the frame shape stand for the place type?", "A4-S3"),
             ("Is anything missing from the pictogram list, or should any marks be merged?", "A4 list"),
             ("Which smoke-column shape for the waypoint?", "A4-W1, A4-W2, A4-W3"),
             ("Is the zoom split right (valley, district, close)?", "A4-Z1, A4-Z2, A4-Z3")],
            "".join(body),
            ["Generated in Python with Pillow and NumPy: <code>python tools/assets/concepts/a4_map_art.py</code>. Pictograms come from "
             "one shared glyph library (<code>glyphs.py</code>), so a chosen style applies to every mark.",
             "Map geography, region names and route lengths are illustrative. The real map draws from the layout approved in Phase O0.",
             "Overlays (chieftain, waypoint, rally, squads, hostile group) are drawn crisp above the fog, as the World Map does now."])


# ====================================================================== A8
def build_a8(site: Path) -> None:
    p = Page("a8", CAPTURES / "a8_ui_effects_concept", site, False)
    body = []
    inner = p.option("A8-I", "Damage, zone, wound and stamina icons", "icons_all_styles.png",
                     "Rows: charcoal (A8-I1), ochre stamp (A8-I2), framed token (A8-I3). Each group at 64, 32 and 20 px.", pixel=True)
    body.append(family("icons", "Combat icons in three styles",
                       "Blunt, slash and stab; head, torso, arms and legs; bleeding, arm and leg injury, dazed and knocked out; "
                       "stamina full, low and exhausted. They share the glyph library with the map pictograms.", inner, 600))
    inner = (p.option("A8-I2", "Ochre stamp in play", "command_zoom_mock_stamp.png",
                      "Damage popups with type and zone marks, and wound icons over units.", pixel=True)
             + p.option("A8-I3", "Framed token in play", "command_zoom_mock_token.png", "", pixel=True))
    body.append(family("mock", "Icons at command zoom", "Mock-up over the A6 armour lineup with the PSX filter.", inner, 600))
    inner = p.option("A8-C", "Chieftain readouts", "chieftain_readouts.png",
                     "A8-C1 twin bars under the reticle · A8-C2 a ring round the reticle · A8-C3 segmented pips.", pixel=True)
    body.append(family("chief", "Chieftain health and stamina readout", "First- and third-person options for the leader.", inner, 600))
    inner = (p.option("A8-M1", "Painted wound masks", "wound_masks_painted.png",
                      "Soft painted edges. Rows: skin, fur, scale, hide. Columns: bruise, cut, puncture at reduced and full gore.", pixel=True)
             + p.option("A8-M2", "Pixel wound masks", "wound_masks_pixel.png", "Hard pixel clusters that match the PSX filter.",
                        pixel=True))
    body.append(family("masks", "Wound masks", "64 px masks shown 3× with nearest-neighbour scaling.", inner, 520))

    def gif_opt(oid: str, name: str, stem: str, desc: str) -> str:
        anim, _ = p.image(f"{stem}.gif")
        still, _ = p.image(f"{stem}_reduced_motion.png")
        cap = f"{oid} · {name}"
        return (f'<div class="opt"><div class="pair">'
                f'<button class="shot gif-anim" data-cap="{esc(cap)}" aria-label="Enlarge {esc(cap)}"><img class="px" loading="lazy" src="{anim}" alt="{esc(cap)} animated"></button>'
                f'<button class="shot" data-cap="{esc(cap)} (Reduced Motion)" aria-label="Enlarge Reduced Motion still"><img class="px" loading="lazy" src="{still}" alt="{esc(cap)} Reduced Motion still"></button>'
                f'</div><div class="cap"><div class="t"><span class="opt-id">{esc(oid)}</span><span class="n">{esc(name)}</span></div>'
                f'<div class="d">{desc} Left: animated. Right: Reduced Motion still.</div></div></div>')

    inner = (gif_opt("A8-W1", "Ribbon smoke", "fx_smoke_ribbon", "Thin wavering line.")
             + gif_opt("A8-W2", "Puff smoke", "fx_smoke_puffs", "Separate rising puffs.")
             + gif_opt("A8-W3", "Pillar smoke", "fx_smoke_pillar", "Solid leaning column."))
    body.append(family("smoke", "Smoke-column waypoint, animated", "Matches A4-W1 to W3.", inner, 380))
    inner = (gif_opt("A8-R1", "Dust ring", "fx_shrine_dust_ring", "A ring of dust bursts outward from the shrine.")
             + gif_opt("A8-R2", "Ochre hands", "fx_shrine_ochre_hands", "Ochre handprints flare on the stones.")
             + gif_opt("A8-R3", "Smoke and embers", "fx_shrine_smoke_embers", "Smoke rises with sparks."))
    body.append(family("shrine", "Shrine activation", "Plays once when a bone shrine or ritual site is armed.", inner, 380))
    inner = (gif_opt("A8-L1", "Sparse embers", "fx_lava_embers_sparse", "A few embers lift off the lava.")
             + gif_opt("A8-L2", "Dense embers", "fx_lava_embers_dense", "A steady stream; costs more particles."))
    body.append(family("lava", "Lava embers", "Ambient effect for lava channels.", inner, 380))
    p.write("Interface and Effects Concepts", "A8 · Interface and effects · concept gallery", "Interface and effects concepts",
            "Combat icons in three styles, the chieftain readout, wound masks for four surfaces, and the smoke column, shrine and "
            "lava effects, each with its Reduced Motion still.",
            [("Which icon style? It should match the map pictogram style (A4-S).", "A8-I1, A8-I2, A8-I3"),
             ("Which chieftain readout?", "A8-C1, A8-C2, A8-C3"),
             ("Painted or pixel wound masks?", "A8-M1, A8-M2"),
             ("Which smoke column?", "A8-W1, A8-W2, A8-W3"),
             ("Which shrine activation effect?", "A8-R1, A8-R2, A8-R3"),
             ("Sparse or dense lava embers?", "A8-L1, A8-L2")],
            "".join(body),
            ["Generated with <code>python tools/assets/concepts/a8_ui_effects.py</code> (Pillow and NumPy). Icons reuse "
             "<code>glyphs.py</code>; the command-zoom mock-up uses a PSX-filtered A6 render.",
             "Effects are drawn as 2D animations to judge shape and timing. Final effects will be Godot particles or shaders that "
             "follow the Reduced Motion preference.",
             "If your device asks for reduced motion, this page shows only the stills."])


# ====================================================================== A7
def build_a7(site: Path) -> None:
    src = CAPTURES / "a7_audio_concept"
    p = Page("a7", src, site, False)
    manifest = json.loads((src / "manifest.json").read_text(encoding="utf-8"))
    fams = [("ambience", "Regional ambience loops", "20-second loops for the two vertical-slice regions."),
            ("swing", "Swings by force", "Light, medium and heavy swings."),
            ("impact", "Impacts by damage type and surface", "Blunt, slash and stab on flesh, hide armour and plate armour."),
            ("guard", "Guard", "A blocked blow."), ("parry", "Parry", "A deflected blow."),
            ("breath", "Exhaustion breathing", "Loops while stamina is exhausted."),
            ("stinger", "Shrine stingers", "Plays once when a shrine or ritual site activates."),
            ("lava", "Lava loops", ""), ("water", "Waterfall loops", "")]
    body = []
    for fk, title, lead in fams:
        items = [e for e in manifest if e["family"] == fk]
        cards = ""
        for e in items:
            rel = p.copy(e["file"])
            variant = e.get("variant") or "A"
            oid = f"A7-{variant}"
            loop = " loop" if e.get("loop") else ""
            cards += (f'<div class="snd"><div class="cap"><div class="t"><span class="opt-id">{oid}</span>'
                      f'<span class="n">{esc(e["title"])}</span></div><div class="d">{esc(e["description"])}</div>'
                      f'<span class="len">{e["seconds"]:.2f} s{" · loops" if e.get("loop") else ""} · {esc(e["file"])}</span></div>'
                      f'<audio controls preload="none"{loop} src="{rel}"></audio></div>')
        body.append(family(fk, title, lead or "Style A then style B.", cards, 300))
    p.write("Audio Style Samples", "A7 · Audio · style samples", "Audio style samples",
            "Two sound styles for every A7 family. Style A is dry and bony, close to the existing loops. Style B is heavier, with a "
            "short room tail. Impacts on hide and plate are in style A only; flesh impacts come in both.",
            [("Style A or B overall, or per family? Reply with the family and letter, such as \"swings B, ambience A\".", "A7-A, A7-B"),
             ("Do the three impact surfaces (flesh, hide, plate) sound different enough?", "A7 impacts"),
             ("Should the forest be the brighter canopy (A) or the darker hollow (B)?", "A7 ambience")],
            "".join(body),
            ["Synthesised procedurally with <code>python tools/audio/concepts/generate_a7_style_samples.py</code> (NumPy, deterministic "
             "seeds), 22,050 Hz 16-bit mono. Finals will be 44.1 kHz like <code>generate_stone_age_audio.py</code>.",
             "Every sample is peak-normalised to the same level so styles compare fairly. Ambience and loops will sit much lower in the "
             "mix.",
             "Loops use a 1.5 s crossfade at the seam; your browser's loop playback may still add a small gap.",
             "These are style sketches. They have had a numeric check (length, level, seams) but no listening pass, so listen for "
             "harshness or clicks and say which ones fail."])


# ====================================================================== A1
def build_a1(site: Path) -> None:
    p = Page("a1", CAPTURES / "a1_region_style_tests", site, True)
    R = "raw"
    valley = [("A", "Spring meadow", "Fresh greens, white flowers, a cool blue river."),
              ("B", "Late-summer gold", "Dry gold grass and warm haze; the river darkens."),
              ("C", "Cool river morning", "Grey-green, river mist and a pale sky.")]
    forest = [("A", "Old-growth green", "Moss greens, pale light shafts, green-grey mist."),
              ("B", "Amber understorey", "Warm amber light through the canopy; ochre ground."),
              ("C", "Blue-shadow deep", "Cold blue-green shade and dense mist.")]
    body = []
    for region, palettes, rname in (("valley", valley, "Temperate river valley"), ("forest", forest, "Sun-Stalkers' dense forest")):
        rk = "V" if region == "valley" else "F"
        inner = ""
        for key, name, desc in palettes:
            inner += p.option(f"A1-{rk}{key}", f"{name}: eye level", f"{region}_{key}_eye.png", desc, R)
            inner += p.option(f"A1-{rk}{key}", f"{name}: command zoom", f"{region}_{key}_command.png", "30° command camera.", R)
        body.append(family(region, f"{rname}: three palettes",
                           "Same geometry and layout in each; only the palette, haze and light change. The Stalker adult is the scale "
                           "reference." + (" The Sleeping Hut sits on the near bank." if region == "valley" else ""), inner, 300))
        atmo = (f'<div class="ba"><div class="opt"><span class="tag">Atmosphere off</span>'
                f'{p.shot(f"{region}_A_eye_noatmo.png", f"{rname} without atmosphere", R)}</div>'
                f'<div class="opt"><span class="tag after">Atmosphere on</span>{p.shot(f"{region}_A_eye.png", f"{rname} with atmosphere", R)}</div></div>')
        what = ("River mist and drifting thistledown." if region == "valley" else "Ground mist and light shafts.")
        body.append(raw_family(f"{region}-atmo", f"{rname}: atmosphere effect", what + " Palette A, with and without the effect.", atmo))
        inner = p.option(f"A1-{rk}K", "Set lineup", f"{region}_lineup.png",
                         "Trees, plants and rocks at game scale beside a Stalker adult. Published props from the current valley are "
                         "included for comparison.", R)
        body.append(family(f"{region}-kit", f"{rname}: kit pieces", "Each piece of the set at true size.", inner, 560))
    before = p.shot("forest_A_command_canopy.png", "Forest command view with the full canopy", R)
    after = p.shot("forest_A_command.png", "Forest command view with canopy cut-away", R)
    ba = (f'<div class="ba"><div class="opt"><span class="tag">Before: full canopy</span>{before}</div>'
          f'<div class="opt"><span class="tag after">After: canopy cut-away (proposed)</span>{after}</div></div>')
    body.append(raw_family("canopy", "Revision: forest canopy at command zoom",
                           "With full crowns, the command camera sees only leaves. The cut-away hides crowns near the camera's line of "
                           "sight and round the focus. This needs a shader or gameplay change, so it is logged as a request in "
                           "OVERHAUL.md.", ba))
    p.write("Region Style Tests", "A1 · Regional sets · style tests", "Region style tests",
            "Style tests for the two vertical-slice regions only: the player's temperate river valley and the Sun-Stalkers' dense "
            "forest. Three palettes each, at eye level and command zoom, with the regional atmosphere effect and the kit pieces at "
            "game scale.",
            [("Which valley palette?", "A1-VA, A1-VB, A1-VC"),
             ("Which forest palette?", "A1-FA, A1-FB, A1-FC"),
             ("Is the atmosphere strength right, too strong or too weak?", "A1 atmosphere"),
             ("Should the forest canopy cut away at command zoom? It needs gameplay or shader support.", "A1 canopy"),
             ("Are the tree and plant shapes right for each region before I build the full kits?", "A1-VK, A1-FK")],
            "".join(body),
            ["Rendered with <code>tools/assets/concepts/blender_a1_regions.py</code> (Blender 4.5 EEVEE, per-material distance haze) and "
             "filtered with <code>psx_post.py</code>.",
             "Terrain and plant placement are illustrative; the real regions follow the layout approved in Phase O0.",
             "Scale reference is the published <code>stalker_broad.glb</code>. The valley also uses the published Sleeping Hut, "
             "windbent pine, moss limestone and riverbank reeds."])


BUILDERS = {"a4": build_a4, "a5": build_a5, "a6": build_a6, "a7": build_a7, "a8": build_a8, "a1": build_a1}


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--site", required=True, type=Path)
    ap.add_argument("keys", nargs="*")
    a = ap.parse_args()
    for k in a.keys or list(BUILDERS):
        BUILDERS[k](a.site)
    print("GALLERIES OK")


if __name__ == "__main__":
    main()
