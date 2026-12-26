"""The skin of the great balls: a stone the sea has polished, dark and heavy. Noise in three
dimensions, unfolded like an eight-sided box, so one look at a picture is enough and no seam is
seen. The white vein round it isn't here: the shader cuts it out of the fourth dimension.

    python ball.py [size] [out folder]
"""
import os, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from noise import value, fbm, worley
from stones import smooth, mix, rgb, blur, REAL

size = int(sys.argv[1]) if len(sys.argv) > 1 else 768
to = sys.argv[2] + "/" if len(sys.argv) > 2 else REAL
FINE = 2
n = size * FINE


def way(u, v):
    """The direction that a point of the picture stands for. The top is in the middle."""
    x, z = u * 2 - 1, v * 2 - 1
    y = 1 - np.abs(x) - np.abs(z)
    under = y < 0
    a = np.where(under, (1 - np.abs(z)) * np.where(x >= 0, 1, -1), x)
    b = np.where(under, (1 - np.abs(x)) * np.where(z >= 0, 1, -1), z)
    d = np.stack([a, y, b], -1)
    return d / np.linalg.norm(d, axis=-1, keepdims=True)


def rise(p):
    """How far the skin stands out, for a ball about three across."""
    dent = fbm(p * 1.1, 4, 11) * 0.030
    knock = smooth(0.30, 0.12, worley(p * 2.6 + fbm(p * 5, 2, 4)[..., None] * 0.12, 21)[0]) * smooth(0.1, 0.5, value(p * 1.4, 23))
    fine = fbm(p * 14, 3, 31) * 0.0022
    return dent - knock * 0.022 + fine, knock


g = (np.arange(n) + 0.5) / n
d = way(*np.meshgrid(g, g))
p = d * 3.0
h, knock = rise(p)
# The lean of the skin, kept as what to add to the ball's own.
step = 0.012
slope = np.stack([rise(p + np.eye(3)[k] * step)[0] - h for k in range(3)], -1) / step
slope -= d * (slope * d).sum(-1, keepdims=True)
lean = -slope * 1.6

cloud = np.clip(fbm(p * 0.55, 5, 41) * 1.1 + 0.5, 0, 1)
c = mix(rgb("23282e"), rgb("4d565d"), cloud)
bed = fbm(np.stack([p[..., 0] * 0.5 + p[..., 1] * 0.2, (p[..., 1] * 0.9 + p[..., 0] * 0.35 + fbm(p * 0.8, 3, 44) * 0.6) * 3.2, p[..., 2] * 0.5], -1), 3, 45)
c = mix(c, rgb("171b20"), smooth(0.05, 0.6, bed) * 0.6)
c = mix(c, rgb("5b5f58"), smooth(0.25, 0.7, fbm(p * 0.9 + 9, 4, 47)) * 0.45)
# Grains of feldspar and mica.
d1, _, which = worley(p * 9, 51)
c = mix(c, rgb("8b949a"), smooth(0.20, 0.10, d1) * (which > 0.62) * 0.55)
d1, _, which = worley(p * 17, 52)
c = mix(c, rgb("0e1115"), smooth(0.28, 0.14, d1) * (which > 0.6) * 0.6)
# Threads of quartz, broken off here and there.
bend = p + np.stack([fbm(p * 1.3, 4, 61 + k) for k in range(3)], -1) * 0.75
for k, a in enumerate(([0.8, 0.5, -0.3], [-0.35, 0.3, 0.9])):
    off = np.abs((bend @ np.array(a) * 0.36 + k * 0.41) % 1 - 0.5)
    c = mix(c, rgb("b9bdba"), smooth(0.011, 0.003, off) * smooth(-0.1, 0.35, value(p * 0.9, 66 + k)) * 0.75)
c = mix(c, rgb("59626a"), knock * 0.4)
c *= (1 + value(p * 22, 71) * 0.06)[..., None]

small = lambda x: x.reshape(size, FINE, size, FINE, 3).mean((1, 3))
done = lambda x: Image.fromarray((np.clip(small(x), 0, 1) * 255 + 0.5).astype("uint8"))
done(c).save(to + "ball-skin.webp", quality=86, method=6)
done(lean * 0.5 + 0.5).save(to + "ball-lines.webp", quality=90, method=6)
