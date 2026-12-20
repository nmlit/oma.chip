#!/usr/bin/env python3
"""Skapar icon-white.png, icon-red.png och assets/space-invader-crab.svg
för den klassiska 11x8 Space Invaders-krabban (1978), inverterad till vit
(viloläge) och röd (spelar) på transparent bakgrund."""
from pathlib import Path
from PIL import Image, ImageDraw

# Klassisk 1978 Space Invaders-krabba (11 kolumner x 8 rader)
CRAB = [
    "..#.....#..",
    "...#...#...",
    "..#######..",
    ".##.###.##.",
    "###########",
    "#.#######.#",
    "#.#.....#.#",
    "...##.##...",
]

COLS = len(CRAB[0])  # 11
ROWS = len(CRAB)     # 8

out = Path(__file__).resolve().parents[1]
assets = out / "assets"
assets.mkdir(exist_ok=True)

# 1. Skriv ren SVG (viewBox 0 0 11 11, vertikalt centrerad)
rects = []
y_offset = (COLS - ROWS) / 2.0  # 1.5 för vertikal centrering i kvadrat
for r, row in enumerate(CRAB):
    for c, ch in enumerate(row):
        if ch == "#":
            rects.append(f'  <rect x="{c}" y="{r + y_offset:g}" width="1" height="1"/>')

svg = (
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 11 11" shape-rendering="crispEdges" fill="#ffffff">\n'
    + "\n".join(rects)
    + "\n</svg>\n"
)
(assets / "space-invader-crab.svg").write_text(svg, encoding="utf-8")

# 2. Skriv knivskarpa 256x256 RGBA PNG-ikoner (samma färgkonvention som oma.jul/oma.metal/oma.synth)
SIZE = 256
# 11 kolumner * 22 px = 242 px (7 px marginal på varje sida, skarpt pixelrutnät)
CELL = 22
OX = (SIZE - COLS * CELL) // 2  # 7
OY = (SIZE - ROWS * CELL) // 2  # 40

for name, rgb in (("icon-white.png", (255, 255, 255)), ("icon-red.png", (229, 57, 53))):
    img = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    for r, row in enumerate(CRAB):
        for c, ch in enumerate(row):
            if ch == "#":
                x0 = OX + c * CELL
                y0 = OY + r * CELL
                draw.rectangle([x0, y0, x0 + CELL - 1, y0 + CELL - 1], fill=rgb + (255,))
    img.save(out / name, optimize=True)
    print("skrev", out / name, img.size)
