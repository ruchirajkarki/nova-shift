"""What crystals, keys and metal mirror in front of a photograph: the photograph, small and dark.

    python arounds.py <folder with the photographs>
"""

import sys

import numpy as np
from PIL import Image

OUT = sys.argv[1]


def light(name, wide, tall):
    picture = Image.open(f"{OUT}/{name}.webp").convert("RGB").resize((wide, tall), Image.LANCZOS)
    return (np.asarray(picture) / 255.0) ** 2.2


def save(a, name):
    Image.fromarray(np.uint8(np.clip(a, 0, 1) ** (1 / 2.2) * 255 + 0.5)).save(
        f"{OUT}/{name}-around.webp", quality=92, method=6
    )


for name in ("desert", "desert-dusk", "forest", "forest-mist"):
    a = light(name, 128, 128) * 0.45
    save(np.concatenate([a, a[:, ::-1]], 1), name)

for name, wide in (("beach", 128), ("beach-storm", 128), ("snow", 128), ("snow-night", 256)):
    # They go from 72 degrees down to 24 up. Above and below that it goes on as it ends.
    a = light(name, wide, 68) * 0.35
    if wide < 256:
        a = np.concatenate([a, a[:, ::-1]], 1)
    sky = np.broadcast_to(a[:2].mean((0, 1)), (47, 256, 3))
    ground = np.broadcast_to(a[-2:].mean((0, 1)), (13, 256, 3))
    save(np.concatenate([sky, a, ground]), name)
