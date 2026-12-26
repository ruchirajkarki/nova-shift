"""Puts Nova on a dark haze: the icons of the app and the page. He is art/nova.webp, which
tools/scenes/scenes.sh photographs."""

import pathlib

import numpy as np
from PIL import Image

ART = pathlib.Path(__file__).parent.parent
nova = Image.open(ART / "art/nova.webp").convert("RGBA")
nova = nova.crop(nova.getbbox())


def back(n):
    y, x = np.mgrid[0:n, 0:n] / n - 0.5
    r = np.hypot(x, y + 0.02)[..., None]
    k = np.clip(1 - r / 0.62, 0, 1)
    low, high, ember = np.array([11, 14, 11]), np.array([40, 66, 52]), np.array([255, 122, 47])
    glow = np.clip(1 - np.hypot(x, y - 0.06) / 0.42, 0, 1)[..., None] ** 2.2
    return Image.fromarray(np.uint8(np.clip(low + (high - low) * k + ember * glow * 0.42, 0, 255))).convert("RGBA")


def front(n, share):
    out = Image.new("RGBA", (n, n))
    k = n * share / nova.height
    small = nova.resize((round(nova.width * k), round(nova.height * k)), Image.LANCZOS)
    out.alpha_composite(small, ((n - small.width) // 2, (n - small.height) // 2))
    return out


back(432).save(ART / "art/icon-back-432.png")
front(432, 0.5).save(ART / "art/icon-front-432.png")
whole = back(512)
whole.alpha_composite(front(512, 0.72))
whole.resize((192, 192), Image.LANCZOS).save(ART / "art/icon-192.png")
whole.resize((256, 256), Image.LANCZOS).save(ART / "icon.png")
