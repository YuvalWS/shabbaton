#!/usr/bin/env python3
"""Draw Shabbaton's launcher icon (30x30, on the watch) and store icon (500x500).

Usage: python tools/fonts/make_icons.py
Same two-candles shape as the Shabbat face's candle glyph (make_hebrew_font.py), in gold on dark blue.
"""
from PIL import Image, ImageDraw

B = 160
GOLD = (245, 197, 66, 255)
NAVY = (18, 32, 64, 255)


def candles(canvas, k):
    """Draw on a canvas of size B*k (shape designed on a B x B grid)."""
    d = ImageDraw.Draw(canvas)
    for cx in (55, 105):
        d.rounded_rectangle(((cx - 15) * k, 78 * k, (cx + 15) * k, 140 * k), radius=4 * k, fill=GOLD)
        d.ellipse(((cx - 11) * k, 44 * k, (cx + 11) * k, 72 * k), fill=GOLD)
        d.polygon([((cx - 10) * k, 54 * k), (cx * k, 20 * k), ((cx + 10) * k, 54 * k)], fill=GOLD)
        d.rectangle(((cx - 2) * k, 70 * k, (cx + 2) * k, 79 * k), fill=GOLD)


def icon(px):
    big = Image.new("RGBA", (B * 4, B * 4), (0, 0, 0, 0))
    bg = ImageDraw.Draw(big)
    bg.ellipse((0, 0, B * 4 - 1, B * 4 - 1), fill=NAVY)
    candles(big, 4)
    return big.resize((px, px), Image.LANCZOS)


if __name__ == "__main__":
    icon(30).save("resources/drawables/launcher_icon.png")
    icon(500).save("docs/store-icon.png")
