#!/usr/bin/env python3
"""Arrange paired actual in-game base captures without altering their content."""
import argparse
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

parser = argparse.ArgumentParser()
parser.add_argument("--candidate", type=Path, required=True)
parser.add_argument("--legacy", type=Path, required=True)
parser.add_argument("--output", type=Path, required=True)
parser.add_argument("ids", nargs="+")
args = parser.parse_args()
font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
font = ImageFont.truetype(font_path, 18)
small = ImageFont.truetype(font_path, 15)
w, h, gap, header = 320, 180, 12, 66
cell_w, cell_h = 2 * w + gap, h + 38
sheet = Image.new("RGB", (2 * cell_w + 3 * gap, header + ((len(args.ids) + 1) // 2) * cell_h), "#182126")
draw = ImageDraw.Draw(sheet)
draw.text((gap, 8), "Earthroot Highlands | mounted base visuals", font=font, fill="white")
draw.text((gap, 35), "Each pair shows legacy source on the left and reviewed base on the right. Contact overlay disabled for comparison.", font=small, fill="#cad8d6")
for i, name in enumerate(args.ids):
    x, y = gap + (i % 2) * (cell_w + gap), header + (i // 2) * cell_h
    for dx, folder, suffix in ((0, args.legacy, "-legacy.jpg"), (w + gap, args.candidate, "-actual.jpg")):
        with Image.open(folder / (name + suffix)) as image:
            sheet.paste(image.convert("RGB").resize((w, h), Image.Resampling.LANCZOS), (x + dx, y))
    draw.text((x, y + h + 5), name.replace("_", " "), font=small, fill="#e0e8e7")
args.output.parent.mkdir(parents=True, exist_ok=True)
sheet.save(args.output, quality=90, optimize=True)
