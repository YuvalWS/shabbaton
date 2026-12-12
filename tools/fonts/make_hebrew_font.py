#!/usr/bin/env python3
"""Generate a small BMFont (.fnt + .png) with Hebrew letters and icons for Connect IQ.

Usage (inside the ciq-dev container):
  python3 tools/fonts/make_hebrew_font.py <ttf> <pixel-size> <out-dir> <name>
Source font: Noto Sans Hebrew (SIL Open Font License 1.1).

Icons are drawn here (no external artwork) and stored as private-use glyphs, so the
watch draws them with the current text colour:
  U+E000 two candles (candle lighting / Shabbat)
  U+E001 hand over the eyes (Shema)
  U+E002 three stars (nightfall / havdalah)
  U+E003 open book (daf yomi)
"""
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ttf, size, out_dir, name = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4]
chars = [chr(c) for c in range(0x05D0, 0x05EB)] + ["׳", "״"] + [" ", "-"]  # Noto Sans Hebrew has no digits or Latin; those use system fonts
font = ImageFont.truetype(ttf, size)
ascent, descent = font.getmetrics()
line_h = ascent + descent

# --- Icons, designed on a 160px canvas and scaled down. ---
B = 160


def _star(d, cx, cy, r):
    pts = []
    for i in range(10):
        a = -math.pi / 2 + i * math.pi / 5
        rr = r if i % 2 == 0 else r * 0.45
        pts.append((cx + rr * math.cos(a), cy + rr * math.sin(a)))
    d.polygon(pts, fill=255)


def icon_stars():
    im = Image.new("L", (B, B), 0)
    d = ImageDraw.Draw(im)
    _star(d, 80, 40, 38)
    _star(d, 36, 112, 34)
    _star(d, 124, 112, 34)
    return im


def icon_candles():
    im = Image.new("L", (B, B), 0)
    d = ImageDraw.Draw(im)
    for cx in (50, 110):
        d.rounded_rectangle((cx - 17, 70, cx + 17, 156), radius=4, fill=255)
        d.ellipse((cx - 13, 30, cx + 13, 62), fill=255)
        d.polygon([(cx - 12, 42), (cx, 4), (cx + 12, 42)], fill=255)
        d.line((cx, 62, cx, 70), fill=255, width=4)
    return im


def icon_shema():
    im = Image.new("L", (B, B), 0)
    d = ImageDraw.Draw(im)
    d.ellipse((24, 8, 136, 146), fill=255)
    d.ellipse((38, 22, 122, 132), fill=0)                       # head (ring)
    d.rounded_rectangle((60, 140, 100, 160), radius=4, fill=255)  # neck
    hand = Image.new("L", (B, B), 0)
    h = ImageDraw.Draw(hand)
    h.rounded_rectangle((64, 46, 132, 104), radius=18, fill=255)  # palm
    for y, x0 in ((44, 18), (58, 8), (72, 10), (86, 22)):
        h.rounded_rectangle((x0, y, 96, y + 12), radius=6, fill=255)  # fingers over the eyes
    h.polygon([(108, 90), (140, 96), (160, 160), (122, 160)], fill=255)  # forearm
    hand = hand.rotate(-12, resample=Image.BICUBIC, center=(80, 75))
    gap = hand.filter(ImageFilter.MaxFilter(11))
    im = Image.composite(Image.new("L", (B, B), 0), im, gap)
    return Image.composite(Image.new("L", (B, B), 255), im, hand)


def icon_book():
    im = Image.new("L", (B, B), 0)
    d = ImageDraw.Draw(im)
    d.polygon([(6, 34), (74, 46), (74, 140), (6, 126)], fill=255)      # left page
    d.polygon([(86, 46), (154, 34), (154, 126), (86, 140)], fill=255)  # right page
    d.polygon([(74, 140), (80, 150), (86, 140), (80, 144)], fill=255)  # spine
    for i in range(4):                                                  # lines of text
        y = 64 + i * 18
        d.line((18, y - 8, 62, y), fill=0, width=6)
        d.line((98, y, 142, y - 8), fill=0, width=6)
    return im


icon_px = line_h - 4
icons = {0xE000: icon_candles(), 0xE001: icon_shema(), 0xE002: icon_stars(), 0xE003: icon_book()}
icons = {k: v.resize((icon_px, icon_px), Image.LANCZOS) for k, v in icons.items()}

pad = 1
glyphs = []  # (code, xoff, yoff, w, h, adv, image-or-None)
for ch in chars:
    l, t, r, b = font.getbbox(ch)
    w, h = max(r - l, 1), max(b - t, 1)
    adv = int(round(font.getlength(ch)))
    glyphs.append((ord(ch), l, t, w, h, adv, None))
for code, im in icons.items():
    glyphs.append((code, 0, (line_h - icon_px) // 2, icon_px, icon_px, icon_px + 2, im))

# Simple row packing.
sheet_w = 256
x = y = row_h = 0
placed = []
for code, l, t, w, h, adv, im in glyphs:
    if x + w + pad > sheet_w:
        x, y = 0, y + row_h + pad
        row_h = 0
    placed.append((code, x, y, l, t, w, h, adv, im))
    x += w + pad
    row_h = max(row_h, h)
sheet_h = 1
while sheet_h < y + row_h + pad:
    sheet_h *= 2

img = Image.new("RGBA", (sheet_w, sheet_h), (0, 0, 0, 0))
draw = ImageDraw.Draw(img)
white = Image.new("RGBA", (icon_px, icon_px), (255, 255, 255, 255))
for code, px, py, l, t, w, h, adv, im in placed:
    if im is None:
        draw.text((px - l, py - t), chr(code), font=font, fill=(255, 255, 255, 255))
    else:
        img.paste(white, (px, py), im)

png = f"{name}_0.png"
img.save(os.path.join(out_dir, png))
with open(os.path.join(out_dir, f"{name}.fnt"), "w", encoding="utf-8", newline="\n") as f:
    f.write(f'info face="{name}" size={size} bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=1 aa=1 padding=0,0,0,0 spacing=1,1\n')
    f.write(f"common lineHeight={line_h} base={ascent} scaleW={sheet_w} scaleH={sheet_h} pages=1 packed=0\n")
    f.write(f'page id=0 file="{png}"\n')
    f.write(f"chars count={len(placed)}\n")
    for code, px, py, l, t, w, h, adv, im in placed:
        f.write(f"char id={code} x={px} y={py} width={w} height={h} xoffset={l} yoffset={t} xadvance={adv} page=0 chnl=15\n")
print(f"{name}: {len(placed)} glyphs, {sheet_w}x{sheet_h}, lineHeight {line_h}")
