"""Generate placeholder photos and the launcher icon.

Placeholders let the app run before the real photos are added. Run
`prepare_photos.py` to replace them with your own.

    python tools/make_placeholders.py
"""
from __future__ import annotations

import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
PHOTOS = ROOT / "assets" / "photos"
FONTS = ROOT / "assets" / "fonts"
RES = ROOT / "android" / "app" / "src" / "main" / "res"

MIDNIGHT = (11, 14, 26)
CHAMPAGNE = (232, 201, 135)
ROSE = (242, 167, 181)

MONTHS = [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December",
]

# Two warm gradient stops per month, so placeholders feel like a year passing.
PALETTE = [
    ((44, 62, 110), (182, 196, 228)),
    ((120, 40, 70), (242, 167, 181)),
    ((40, 96, 90), (190, 226, 200)),
    ((86, 120, 60), (236, 220, 150)),
    ((160, 80, 60), (250, 210, 160)),
    ((30, 110, 150), (160, 220, 230)),
    ((200, 110, 40), (255, 220, 140)),
    ((150, 60, 100), (250, 180, 150)),
    ((90, 70, 140), (220, 190, 240)),
    ((140, 70, 30), (230, 170, 100)),
    ((70, 60, 80), (200, 170, 170)),
    ((20, 30, 70), (232, 201, 135)),
]


def gradient(size: tuple[int, int], top: tuple, bottom: tuple) -> Image.Image:
    w, h = size
    img = Image.new("RGB", size)
    px = img.load()
    for y in range(h):
        t = y / (h - 1)
        row = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(3))
        for x in range(w):
            px[x, y] = row
    return img


def bokeh(img: Image.Image, rnd: random.Random) -> Image.Image:
    layer = Image.new("RGBA", img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    w, h = img.size
    for _ in range(26):
        r = rnd.randint(30, 160)
        x, y = rnd.randint(0, w), rnd.randint(0, h)
        a = rnd.randint(25, 70)
        d.ellipse((x - r, y - r, x + r, y + r), fill=(255, 245, 225, a))
    layer = layer.filter(ImageFilter.GaussianBlur(18))
    return Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")


def placeholder(month: int, n: int) -> Image.Image:
    rnd = random.Random(month * 31 + n)
    top, bottom = PALETTE[month - 1]
    if n % 2:
        top, bottom = bottom, top
    img = bokeh(gradient((1200, 1500), top, bottom), rnd)
    d = ImageDraw.Draw(img)
    big = ImageFont.truetype(str(FONTS / "Fraunces-SemiBold.ttf"), 150)
    small = ImageFont.truetype(str(FONTS / "Manrope-SemiBold.ttf"), 44)
    title = MONTHS[month - 1]
    tw = d.textlength(title, font=big)
    d.text(((1200 - tw) / 2, 600), title, font=big, fill=(255, 250, 240))
    sub = "your photo goes here"
    sw = d.textlength(sub, font=small)
    d.text(((1200 - sw) / 2, 800), sub, font=small, fill=(255, 250, 240))
    return img


def heart_path(cx: float, cy: float, s: float, steps: int = 200) -> list[tuple[float, float]]:
    pts = []
    for i in range(steps):
        t = 2 * math.pi * i / steps
        x = 16 * math.sin(t) ** 3
        y = 13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t)
        pts.append((cx + x * s, cy - y * s))
    return pts


def icon(size: int) -> Image.Image:
    scale = 4  # supersample for smooth edges
    big = size * scale
    img = Image.new("RGB", (big, big), MIDNIGHT)
    glow = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    ImageDraw.Draw(glow).polygon(heart_path(big / 2, big / 2 + big * 0.02, big / 30), fill=CHAMPAGNE + (150,))
    glow = glow.filter(ImageFilter.GaussianBlur(big / 18))
    img = Image.alpha_composite(img.convert("RGBA"), glow)
    ImageDraw.Draw(img).polygon(heart_path(big / 2, big / 2 + big * 0.02, big / 38), fill=CHAMPAGNE + (255,))
    return img.convert("RGB").resize((size, size), Image.LANCZOS)


def main() -> None:
    PHOTOS.mkdir(parents=True, exist_ok=True)
    for month in range(1, 13):
        for n, day in enumerate((7, 21)):
            out = PHOTOS / f"2026-{month:02d}-{day:02d}_placeholder.webp"
            placeholder(month, n).save(out, "WEBP", quality=78)
    print(f"placeholders -> {PHOTOS}")

    for folder, size in {
        "mipmap-mdpi": 48, "mipmap-hdpi": 72, "mipmap-xhdpi": 96,
        "mipmap-xxhdpi": 144, "mipmap-xxxhdpi": 192,
    }.items():
        target = RES / folder
        if target.exists():
            icon(size).save(target / "ic_launcher.png")
    print("launcher icons updated")


if __name__ == "__main__":
    sys.exit(main())
