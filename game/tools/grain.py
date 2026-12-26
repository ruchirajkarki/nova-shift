"""The one texture of the game: noise that repeats without a seam. Red is slow clouds,
green is fine grain, blue is a second set of clouds. Everything stone, hazy or flowing
reads from it, which is far cheaper on a phone than working noise out for every pixel."""

import pathlib

import numpy as np
from PIL import Image

SIZE = 512
rng = np.random.default_rng(4)
freq = np.fft.fftfreq(SIZE) * SIZE
radius = np.hypot(*np.meshgrid(freq, freq))


def clouds(low, high, fall):
    shape = np.where((radius >= low) & (radius <= high), 1 / np.maximum(radius, 1) ** fall, 0)
    noise = np.fft.ifft2(np.fft.fft2(rng.standard_normal((SIZE, SIZE))) * shape).real
    noise = (noise - noise.mean()) / noise.std()
    return np.clip(noise / 5 + 0.5, 0, 1)


image = np.stack([clouds(2, 60, 1.6), clouds(40, 256, 0.4), clouds(1, 40, 1.9)], -1)
out = pathlib.Path(__file__).parent.parent / "art" / "grain.png"
Image.fromarray((image * 255).astype(np.uint8)).save(out, optimize=True)
