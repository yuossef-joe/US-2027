"""Import your real photos into the app.

    python tools/prepare_photos.py "C:/path/to/our 2026 photos"

What it does:
  * resizes every image (jpg/jpeg/png/heic-converted/webp) so the longest
    side is 1600px and saves it as WebP (quality 80) in assets/photos/
  * names each file by the date it was taken (EXIF), e.g. 2026-03-14_0007.webp
  * removes the generated placeholder photos and their entries
  * adds an entry for every new photo to assets/data/memories.json, keeping
    captions you already wrote for files that were imported before

Afterwards open assets/data/memories.json and write a title + caption for
each photo, and set "hero": true on your 8-12 favourites (they become the
fireworks, the countdown background and the keepsake poster).
"""
from __future__ import annotations

import json
import sys
from datetime import datetime
from pathlib import Path

from PIL import Image, ImageOps

ROOT = Path(__file__).resolve().parent.parent
PHOTOS = ROOT / "assets" / "photos"
DATA = ROOT / "assets" / "data" / "memories.json"
EXTS = {".jpg", ".jpeg", ".png", ".webp"}
MAX_SIDE = 1600


def taken_at(img: Image.Image, path: Path) -> datetime:
    try:
        exif = img.getexif()
        raw = exif.get_ifd(0x8769).get(36867) or exif.get(306)  # DateTimeOriginal / DateTime
        if raw:
            return datetime.strptime(str(raw)[:19], "%Y:%m:%d %H:%M:%S")
    except Exception:
        pass
    return datetime.fromtimestamp(path.stat().st_mtime)


def main(src: str) -> None:
    source = Path(src)
    if not source.is_dir():
        sys.exit(f"Not a folder: {source}")

    data = json.loads(DATA.read_text(encoding="utf-8"))
    memories = [m for m in data["memories"] if "placeholder" not in m["file"]]
    known = {m["file"] for m in memories}
    for p in PHOTOS.glob("*placeholder*"):
        p.unlink()

    files = sorted(p for p in source.iterdir() if p.suffix.lower() in EXTS)
    if not files:
        sys.exit("No .jpg/.jpeg/.png/.webp files found (convert HEIC to JPG first).")

    added = 0
    for i, path in enumerate(files):
        with Image.open(path) as img:
            when = taken_at(img, path)
            img = ImageOps.exif_transpose(img).convert("RGB")
            img.thumbnail((MAX_SIDE, MAX_SIDE), Image.LANCZOS)
            name = f"{when:%Y-%m-%d}_{i:04d}.webp"
            img.save(PHOTOS / name, "WEBP", quality=80, method=6)
        if name not in known:
            memories.append({
                "file": name,
                "date": f"{when:%Y-%m-%d}",
                "title": "",
                "caption": "",
                "place": "",
                "hero": False,
                "scratch": False,
            })
            added += 1

    memories.sort(key=lambda m: (m["date"], m["file"]))
    data["memories"] = memories
    DATA.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    # Quiz rewards may point at removed placeholders: point them at real photos.
    for n, q in enumerate(data.get("quiz", [])):
        if "placeholder" in q.get("rewardPhoto", "") and memories:
            q["rewardPhoto"] = memories[(n * 7) % len(memories)]["file"]
    DATA.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")

    size = sum(p.stat().st_size for p in PHOTOS.glob("*.webp")) / 1_048_576
    print(f"Imported {len(files)} photos ({added} new), assets/photos is {size:.1f} MB.")
    print("Next: write titles/captions in assets/data/memories.json and mark favourites with \"hero\": true.")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
