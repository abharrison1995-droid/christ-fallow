#!/usr/bin/env python3
"""Arrange unmodified in-game captures. Candidate captures use the default selector."""
import argparse
import json
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

p = argparse.ArgumentParser()
p.add_argument("--candidate", type=Path, required=True)
p.add_argument("--legacy", type=Path, required=True)
p.add_argument("--status", type=Path, required=True)
p.add_argument("--output", type=Path, required=True)
args = p.parse_args()
status = json.loads(args.status.read_text())
font_path = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
font = ImageFont.truetype(font_path, 18)
small = ImageFont.truetype(font_path, 15)
width, height = 440, 248
row = height + 36
sheet = Image.new("RGB", (width * 2 + 36, 74 + row * len(status)), "#182126")
draw = ImageDraw.Draw(sheet)
draw.text((12, 8), "Reedwater | in-game base visuals", font=font, fill="white")
draw.text((12, 36), "Legacy source", font=small, fill="#cad8d6")
draw.text((width + 24, 36), "Reviewed GLB · default", font=small, fill="#cad8d6")
for i, (name, disposition) in enumerate(status.items()):
    y = 68 + i * row
    for x, folder, suffix in ((12, args.legacy, "-legacy.jpg"),
                              (width + 24, args.candidate, "-actual.jpg")):
        with Image.open(folder / (name + suffix)) as im:
            sheet.paste(im.convert("RGB").resize((width, height), Image.Resampling.LANCZOS), (x, y))
    draw.text((12, y + height + 5), name.replace("_", " ") + "   |   " + disposition,
              font=small, fill="#e0e8e7")
args.output.parent.mkdir(parents=True, exist_ok=True)
sheet.save(args.output, quality=90, optimize=True)
