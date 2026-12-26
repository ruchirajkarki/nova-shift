"""The four places as they hang behind the map: softer and darker than in the rooms, so that the path reads.

    python3 tools/map_pictures.py        writes art/sky/*.webp (needs Pillow)
"""

import pathlib

from PIL import Image, ImageEnhance, ImageFilter

ART = pathlib.Path(__file__).parent.parent / "art"
PLACES = {"line": ("gorge", 1.0), "flat": ("canyon", 0.6), "deep": ("deep", 0.6), "open": ("open", 0.6)}

for name, (place, light) in PLACES.items():
    im = Image.open(ART / f"real/{place}.webp").convert("RGB")
    k = min(im.size)
    left = (im.width - k) // 2
    im = im.crop((left, 0, left + k, k)).resize((1024, 1024), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2))
    ImageEnhance.Brightness(im).enhance(light).save(ART / f"sky/{name}.webp", quality=80, method=6)
