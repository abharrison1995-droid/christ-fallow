"""Build the local Gate GV review page from the two Forward+ capture sets."""
import argparse
import html
import json
from pathlib import Path

REGIONS = (
    ("Awakening Valley", "home", "The founding glade, open meadow and river approach.", (
        ("command", "Founding glade from command zoom"),
        ("eye", "First person on the meadow road"),
        ("vista", "Long view over the river"),
        ("dusk", "Camp at dusk"),
        ("hearth-stones", "First Hearth Stones"),
        ("ford", "Approach to the Antler Beacon ford"),
    )),
    ("Sunbough Forest", "forest", "The forest canopy, the Sun-Stalkers and their approach road.", (
        ("command", "Sun-Stalkers camp from command zoom"),
        ("eye", "First person under the canopy"),
        ("vista", "Long view along the forest road"),
        ("dusk", "Sun-Stalkers camp at dusk"),
        ("dawnroot", "Dawnroot"),
        ("approach", "Approach to the Sun-Stalkers"),
    )),
)
BEATS = (
    ("01-awakening", "Awakening"),
    ("02-first-campfire", "Founding the camp"),
    ("03-awakening-complete", "Finishing the guide"),
    ("04-world-map", "Planning the journey"),
    ("05-sunbough-arrival", "Reaching Sunbough Forest"),
    ("06-first-contact", "Meeting the Sun-Stalkers"),
    ("07-shrine-offer", "Reading the shrine offer"),
    ("08-shrine-battle", "Chieftain and warband at the shrine"),
    ("09-shrine-result", "Shrine outcome"),
    ("10-road-skirmish", "Roadside skirmish"),
)


def picture(folder, key, caption):
    source = f"{folder}/{key}.png"
    text = html.escape(caption)
    return (
        f'<figure><a href="{source}"><img loading="lazy" src="{source}" alt="{text}"></a>'
        f"<figcaption>{text}</figcaption></figure>"
    )


def region_section(name, region, description, shots):
    cards = []
    for key, caption in shots:
        key = f"{region}-{key}"
        cards.append(
            f'<article id="{key}"><h3>{caption}</h3><div class="pair">'
            + picture("before", key, "O7 live assets")
            + picture("after", key, "GV staged preview")
            + f'</div><label for="note-{key}">Review note</label>'
            f'<textarea id="note-{key}" rows="2" data-shot="{key}"></textarea></article>'
        )
    return (
        f'<section id="{region}"><h2>{name}</h2><p>{description}</p>'
        f'<a class="reference" href="references/{region}.png">Approved mood reference</a>'
        + "".join(cards)
        + "</section>"
    )


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("review_dir", type=Path)
    args = parser.parse_args()
    destination = args.review_dir.resolve()
    required = ["playthrough.mp4", "asset-manifest.json", "beats/review.json"]
    for _, region, _, shots in REGIONS:
        required.append(f"references/{region}.png")
        required.extend(f"{folder}/{region}-{shot}.png" for folder in ("before", "after") for shot, _ in shots)
    required.extend(f"beats/{beat}.png" for beat, _ in BEATS)
    missing = [path for path in required if not (destination / path).is_file()]
    if missing:
        parser.error("Review files missing: " + ", ".join(missing))
    play = json.loads((destination / "beats/review.json").read_text(encoding="utf-8"))
    if play["failures"]:
        parser.error("The recorded playthrough has failing checks.")
    sections = "".join(region_section(*spec) for spec in REGIONS)
    beats = "".join(picture("beats", key, caption) for key, caption in BEATS)
    (destination / "index.html").write_text(f"""<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Crown Ridges · Gate GV</title>
<style>
:root {{ color-scheme: dark; --paper:#eee9db; --muted:#bcb8a5; --edge:#4b4b3c; --accent:#e5bb76; }}
* {{ box-sizing:border-box; }}
body {{ margin:0; background:#1b211c; color:var(--paper); font:1rem/1.55 system-ui,sans-serif; }}
main {{ max-width:1180px; width:92vw; margin:auto; padding:3rem 0; }}
h1,h2,h3 {{ font-family:Georgia,serif; font-weight:500; line-height:1.1; }}
h1 {{ font-size:clamp(3rem,8vw,6rem); margin:0; }}
h2 {{ font-size:2.6rem; margin:3rem 0 .75rem; }}
h3 {{ font-size:1.65rem; margin:0 0 1rem; }}
a {{ color:var(--accent); }}
nav {{ display:flex; gap:1.25rem; flex-wrap:wrap; margin:1.25rem 0; }}
section > p,figcaption,header p {{ color:var(--muted); }}
article {{ padding:1.35rem 0; border-top:1px solid var(--edge); }}
figure {{ margin:0; }}
.pair,.beats {{ display:grid; grid-template-columns:repeat(2,minmax(0,1fr)); gap:1rem; }}
.beats {{ margin:1rem 0; }}
img,video {{ display:block; width:100%; border-radius:4px; background:#242b25; }}
img {{ aspect-ratio:16/9; object-fit:contain; }}
figcaption {{ margin:.4rem 0; }}
video {{ margin:1.2rem 0; }}
textarea {{ display:block; width:100%; max-width:740px; padding:.5rem; margin:.35rem 0; font:inherit; }}
button {{ padding:.45rem .8rem; font:inherit; cursor:pointer; }}
label,.reference {{ display:inline-block; margin:.65rem 0; }}
@media(max-width:680px) {{ .pair,.beats {{ grid-template-columns:1fr; }} }}
</style>
</head>
<body>
<main>
<header>
<h1>Crown Ridges</h1>
<p>Christ Fallow · Gate GV · Staged preview for owner review</p>
<nav aria-label="Gallery"><a href="#playthrough">Playthrough</a><a href="#home">Awakening Valley</a><a href="#forest">Sunbough Forest</a></nav>
<p>Review notes stay in this browser. Download your notes to share them.</p>
<button type="button" id="download-notes">Download notes</button>
</header>
<section id="playthrough">
<h2>Awakening to Sunbough</h2>
<p>This scripted session uses seed {play["seed"]}. The walk across the river into Sunbough is time-compressed. The recording cuts to the camp approach, then uses scripted positioning for the shrine encounter and a three-person rival patrol.</p>
<video controls preload="metadata" poster="beats/01-awakening.png" src="playthrough.mp4"></video>
<p><a href="playthrough.mp4">Download the recording</a> · <a href="asset-manifest.json">Reviewed asset sources</a> · <a href="beats/review.json">Gameplay assertions</a></p>
<div class="beats">{beats}</div>
</section>
{sections}
</main>
<script>
const notes = [...document.querySelectorAll("[data-shot]")];
const key = note => "christ-fallow-gv:" + note.dataset.shot;
for (const note of notes) {{
    try {{ note.value = localStorage.getItem(key(note)) || ""; }} catch {{}}
    note.addEventListener("input", () => {{ try {{ localStorage.setItem(key(note), note.value); }} catch {{}} }});
}}
document.querySelector("#download-notes").addEventListener("click", () => {{
    const content = Object.fromEntries(notes.filter(note => note.value.trim()).map(note => [note.dataset.shot, note.value]));
    const url = URL.createObjectURL(new Blob([JSON.stringify(content, null, 2)], {{type:"application/json"}}));
    const download = document.createElement("a");
    download.href = url;
    download.download = "christ-fallow-gv-notes.json";
    download.click();
    setTimeout(() => URL.revokeObjectURL(url), 1000);
}});
</script>
</body>
</html>
""", encoding="utf-8")
    print(destination / "index.html")


if __name__ == "__main__":
    main()
