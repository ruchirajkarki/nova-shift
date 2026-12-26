"""The four places as they hang behind the map: softer and darker than in the rooms, so that the path reads.

    python3 tools/map_pictures.py <court.png>        writes art/sky/*.webp (needs Pillow)

`court.png` comes from tools/scenes: SHOTS=<folder> godot tools/scenes/scenes.tscn -- court
"""

import pathlib
import sys

from PIL import Image, ImageEnhance, ImageFilter

COURT = sys.argv[1]
ART = pathlib.Path(__file__).parent.parent / "art"
# The court is not a photograph: its picture is one of the game's own, `court.png`.
PLACES = {"line": ("desert", 0.9), "flat": ("forest", 0.9), "deep": ("court", 0.6), "open": ("snow", 0.55)}

for name, (place, light) in PLACES.items():
    im = Image.open(COURT if place == "court" else ART / f"places/{place}.webp").convert("RGB")
    k = min(im.size)
    left = (im.width - k) // 2
    im = im.crop((left, 0, left + k, k)).resize((1024, 1024), Image.LANCZOS).filter(ImageFilter.GaussianBlur(2))
    ImageEnhance.Brightness(im).enhance(light).save(ART / f"sky/{name}.webp", quality=80, method=6)
