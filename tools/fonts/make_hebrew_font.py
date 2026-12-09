#!/usr/bin/env python3
"""Generate a small BMFont (.fnt + .png) with Hebrew letters for Connect IQ.

Usage (inside the ciq-dev container):
  python3 tools/fonts/make_hebrew_font.py <ttf> <pixel-size> <out-dir> <name>
Source font: Noto Sans Hebrew (SIL Open Font License 1.1).
"""
import os
import sys

from PIL import Image, ImageDraw, ImageFont

ttf, size, out_dir, name = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]
chars = [chr(c) for c in range(0x05D0, 0x05EB)] + ["׳", "״"] + list(" 0123456789:-/.'")
font = ImageFont.truetype(ttf, size)
ascent, descent = font.getmetrics()
line_h = ascent + descent

pad = 1
glyphs = []
for ch in chars:
    l, t, r, b = font.getbbox(ch)
    w, h = max(r - l, 1), max(b - t, 1)
    adv = int(round(font.getlength(ch)))
    glyphs.append((ch, l, t, w, h, adv))

# Simple row packing.
sheet_w = 256
x = y = row_h = 0
placed = []
for ch, l, t, w, h, adv in glyphs:
    if x + w + pad > sheet_w:
        x, y = 0, y + row_h + pad
        row_h = 0
    placed.append((ch, x, y, l, t, w, h, adv))
    x += w + pad
    row_h = max(row_h, h)
sheet_h = 1
while sheet_h < y + row_h + pad:
    sheet_h *= 2

img = Image.new("RGBA", (sheet_w, sheet_h), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)
for ch, px, py, l, t, w, h, adv in placed:
    draw.text((px - l, py - t), ch, font=font, fill=(255, 255, 255, 255))

png = f"{name}_0.png"
img.save(os.path.join(out_dir, png))
with open(os.path.join(out_dir, f"{name}.fnt"), "w", encoding="utf-8", newline="\n") as f:
    f.write(f'info face="{name}" size={size} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1\n')
    f.write(f"common lineHeight={line_h} base={ascent} scaleW={sheet_w} scaleH={sheet_h} pages=1 packed=0\n")
    f.write(f'page id=0 file="{png}"\n')
    f.write(f"chars count={len(placed)}\n")
    for ch, px, py, l, t, w, h, adv in placed:
        f.write(f"char id={ord(ch)} x={px} y={py} width={w} height={h} xoffset={l} yoffset={t} xadvance={adv} page=0 chnl=15\n")
print(f"{name}: {len(placed)} glyphs, {sheet_w}x{sheet_h}, lineHeight {line_h}")
