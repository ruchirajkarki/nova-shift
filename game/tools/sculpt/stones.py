"""Cut stones for floors, roofs and walls. Every place has its own: the same nine shapes, and a
pair of pictures for what that place has made of them. Needs only numpy and pillow.

    python stones.py <kit> [size] [out folder]     # forest, court, beach or snow
    python stones.py shapes                        # the nine shapes: stones.glb and stones-rough.glb

Each stone stands on whole cells: long (x), 1 high (y) and deep (z). A point of the picture is a
point of a box. Its edges are worn round, its face is pushed in and out by noise in three
dimensions, so nothing breaks at an edge, and the lean of that surface is written down against
the plain shape the game draws.
"""
import json, os, struct, sys
import numpy as np
from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from noise import value, fbm, worley

REAL = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../art/real/")
KIT = [(3, 2, 1), (3, 2, 2), (2, 2, 3), (2, 2, 4), (3, 1, 5), (2, 1, 6), (2, 1, 7), (1, 1, 8), (1, 1, 9)]
# Axis and side of every face that can be seen, and how large it is in the picture. Nobody sees
# what a stone lies on.
FACES = [(1, 1, 1.0), (2, 1, 1.0), (2, -1, 1.0), (0, 1, 0.8), (0, -1, 0.8)]
# Which axes run along a face's picture.
ALONG = {0: (2, 1), 1: (0, 2), 2: (0, 1)}
GAP = 0.018
# How far the edges are worn round, and how uneven a stone is: squared by a mason, or found.
CUTS = {"": (0.055, 0.012), "-rough": (0.13, 0.055)}


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def mix(a, b, k):
    return a + (b - a) * k[..., None]


def rgb(code):
    return np.array([int(code[i : i + 2], 16) / 255 for i in (0, 2, 4)])


def layout():
    """Every face its own place in the picture: left, top and scale, all as shares of it."""
    rects = []
    for i, (long, deep, _) in enumerate(KIT):
        size = (long, 1, deep)
        for axis, sign, much in FACES:
            u, w = ALONG[axis]
            rects.append((size[w] * much, size[u] * much, i, axis, sign, much))
    rects.sort(reverse=True)

    def fit(k):
        gap = 0.0055
        x = y = gap
        row = 0
        out = {}
        for h, w, i, axis, sign, much in rects:
            if x + w * k + gap > 1:
                x = gap
                y += row + gap
                row = 0
            if y + h * k + gap > 1:
                return None
            out[(i, axis, sign)] = (x, y, much * k)
            x += w * k + gap
            row = max(row, h * k)
        return out

    k = 0.2
    while fit(k) is None:
        k *= 0.998
    return fit(k)


def half_of(long, deep):
    return np.array([long / 2 - GAP, 0.5 - GAP, deep / 2 - GAP])


def shape(p, half, seed, cut):
    """The plain shape: a box with its edges worn round, more in one place than another."""
    worn, uneven = CUTS[cut]
    p = np.clip(p, -half, half)
    s = p + np.array([seed * 13.7, seed * 5.1, seed * 9.3])
    r = (worn * (0.75 + 0.6 * np.clip(fbm(s * 1.1, 2, seed) + 0.4, 0, 1)))[..., None]
    core = np.clip(p, -half + r, half - r)
    d = p - core
    n = np.linalg.norm(d, axis=-1, keepdims=True)
    lean = d / np.maximum(n, 1e-6)
    out = core + lean * r
    # No stone is quite flat, and none quite fills its place.
    swell = fbm(s * 1.15, 2, seed + 20)
    top = np.clip(lean[..., 1], 0, 1)
    return out + lean * ((swell - 0.55) * uneven * (1 - top * 0.6))[..., None], lean, s


# --- what each place makes of them ------------------------------------------------------------
# Each gives how far the surface is pushed out, its colour, and how much of it is hollow.


def chips(s, edge, seed, much, size=1.0):
    """Flat pieces knocked off the edges."""
    d1, d2, which = worley(s * np.array([2.3, 2.6, 2.3]) / size, seed + 9)
    reach = (0.02 + 0.13 * size * which**2.5) * (which > 1 - much)
    return np.clip(1 - edge / np.maximum(reach, 1e-3), 0, 1) * (which > 1 - much) * (0.6 + 0.5 * d1)


def grit(s, seed, fine=30.0):
    return value(s * fine, seed) * 0.6 + value(s * fine * 1.9, seed + 1) * 0.4


def specks(s, seed, many, size):
    """Round grains in the stone: how much of a pale one, and how much of a dark one."""
    d, _, which = worley(s * many, seed)
    grain = smooth(size, size * 0.55, d)
    return grain * (which > 0.72), grain * (which < 0.26)


def court(s, p, half, lean, edge, seed):
    """Cream limestone, dressed by hand: a smooth margin along every edge, and inside it a field
    that was worked over with a pointed hammer."""
    chip = chips(s, edge, seed, 0.2, 0.8)
    wave = fbm(s * 2.2, 3, seed + 31) * 0.018
    field = smooth(0.115, 0.165, edge + wave)
    d1, _, which = worley(s * 7.5 + fbm(s * 3, 2, seed + 3)[..., None] * 0.5, seed + 5)
    dents = (smooth(0.0, 0.62, d1) - 0.6) * (0.5 + which)
    rubbed = smooth(-0.1, 0.5, fbm(s * 0.9, 3, seed + 34))
    h = field * (0.016 + dents * 0.020 * (1 - rubbed * 0.65)) + fbm(s * 2.4, 3, seed + 30) * 0.010 - chip * 0.06
    pit = smooth(0.24, 0.12, worley(s * np.array([4, 5.5, 4]), seed + 40)[0]) * smooth(0.1, 0.5, value(s * 1.3, seed + 44))
    h = h - pit * 0.018
    tone = np.clip(fbm(s * 1.0, 4, seed + 70) * 1.1 + 0.5, 0, 1)
    c = mix(rgb("cdb693"), rgb("efe3cb"), tone)
    c = mix(c, rgb("b99a74"), smooth(0.2, 0.7, fbm(s * np.array([0.8, 1.9, 0.8]) + 5, 4, seed + 72)) * 0.5)
    c = c * (1 + dents * field * 0.16)[..., None]
    c = mix(c, rgb("f6ecd8"), np.clip(chip * 2.5, 0, 1) * 0.6)
    pale, dark = specks(s, seed + 90, 12, 0.30)
    c = mix(c, rgb("f4ead6"), pale * 0.35)
    c = mix(c, rgb("a08260"), dark * 0.30)
    c = mix(c, rgb("6e543a"), pit * 0.6)
    # Dust lies where the margin meets the field, and in the joints.
    step = smooth(0.05, 0.0, np.abs(edge + wave - 0.13))
    dust = np.maximum(step * 0.35, smooth(0.09, 0.01, edge + fbm(s * 4, 3, seed + 80) * 0.05) * 0.5)
    c = mix(c, rgb("957552"), dust)
    return h, c, pit * 0.5


def facets(s, seed, size):
    """How a hammer leaves hard stone: shallow planes that meet at blunt ridges."""
    d1, d2, which = worley(s * size + fbm(s * size * 0.8, 2, seed + 3)[..., None] * 0.35, seed + 5)
    return which * 0.7 + d1 * 0.5


def crack(s, seed):
    """One long hairline, in some stones only."""
    d1, d2, _ = worley((s + fbm(s * 2.4, 3, seed + 50)[..., None] * 0.16) * 0.42, seed + 51)
    return np.clip(1 - (d2 - d1) / 0.014, 0, 1) * smooth(-0.1, 0.4, value(s * 0.9, seed + 54))


def forest(s, p, half, lean, edge, seed):
    """Grey granite in damp shade: moss in the joints, over the edges and down the sides."""
    side = 1 - np.abs(lean[..., 1])
    up = smooth(0.25, 0.8, lean[..., 1])
    chip = chips(s, edge, seed, 0.4, 1.2)
    f = facets(s, seed, 2.6)
    line = crack(s, seed) * (seed % 3 == 0)
    h = f * 0.042 + fbm(s * 4, 4, seed + 30) * 0.022 + grit(s, seed + 33, 22) * 0.003 - chip * 0.08 - line * 0.03
    tone = np.clip(fbm(s * 1.0, 4, seed + 70) * 1.0 + 0.5 + (f - 0.5) * 0.35, 0, 1)
    c = mix(rgb("7f827a"), rgb("c0c0b2"), tone)
    pale, dark = specks(s, seed + 90, 11, 0.34)
    c = mix(c, rgb("dcdacd"), pale * 0.4)
    c = mix(c, rgb("4c4f4a"), dark * 0.45)
    c = mix(c, rgb("c0bfae"), np.clip(chip * 2, 0, 1) * 0.5)
    # Rain runs down and leaves it dark, and pale rings of lichen grow where it is dry.
    run = smooth(0.0, 0.5, fbm(s * np.array([2.4, 0.35, 2.4]), 4, seed + 80)) * side
    c = mix(c, rgb("3d4238"), run * 0.5)
    d1, _, which = worley(s * 3.2 + fbm(s * 9, 2, seed + 86)[..., None] * 0.35, seed + 85)
    c = mix(c, rgb("c9cfb2"), smooth(0.30, 0.22, d1) * (which > 0.62) * 0.6)
    c = mix(c, rgb("2f312b"), line * 0.8)
    fluff = fbm(s * 11, 3, seed + 41)
    wild = fbm(s * 1.7, 4, seed + 40)
    top = up * smooth(0.02, -0.03, edge - 0.13 - wild * 0.24 - fluff * 0.03)
    drop = half[1] - p[..., 1]
    hang = side * smooth(0.03, -0.03, drop - 0.10 - 0.42 * np.clip(fbm(s * np.array([2.2, 0.5, 2.2]), 3, seed + 44) + 0.12, 0, 1) - fluff * 0.05)
    moss = np.maximum(top, hang)
    h = h * (1 - moss * 0.75) + moss * (0.026 + fluff * 0.020 + value(s * 24, seed + 46) * 0.006)
    green = mix(rgb("35431b"), rgb("7f8f3c"), np.clip(fluff * 0.9 + 0.5 + value(s * 24, seed + 46) * 0.25, 0, 1))
    c = mix(c, green, moss)
    return h, c, line * 0.6


def beach(s, p, half, lean, edge, seed):
    """Blue-grey stone that the sea has rolled round, with white veins, and sand in the joints."""
    up = smooth(0.25, 0.8, lean[..., 1])
    tilt = s[..., 1] * 0.9 + s[..., 0] * 0.22 * (1 if seed % 2 else -1) + fbm(s * 0.7, 3, seed + 60) * 0.3
    lay = value(np.stack([s[..., 0] * 0.3, tilt * 7, s[..., 2] * 0.3], -1), seed + 61)
    dent = fbm(s * 1.5, 4, seed + 30)
    leaf = (dent + 1) * 6.5
    leaf = np.floor(leaf) + smooth(0.62, 0.95, leaf % 1)
    pit = smooth(0.26, 0.14, worley(s * 7, seed + 40)[0]) * smooth(0.2, 0.6, value(s * 1.5, seed + 44))
    h = (leaf / 6.5 - 1) * 0.085 + dent * 0.020 + lay * 0.007 + fbm(s * 7, 3, seed + 33) * 0.005 - pit * 0.012
    tone = np.clip(fbm(s * 0.8, 4, seed + 70) * 1.0 + 0.5, 0, 1)
    c = mix(rgb("5d6872"), rgb("98a1a5"), tone)
    c = c * (1 + ((leaf * 0.37 + 0.11) % 1 - 0.5) * 0.30)[..., None]
    c = mix(c, rgb("3f4954"), np.clip(lay, 0, 1) * 0.5)
    c = mix(c, rgb("8d8074"), smooth(0.2, 0.7, fbm(s * 0.6 + 4, 3, seed + 73)) * 0.5)
    pale, dark = specks(s, seed + 90, 12, 0.30)
    c = mix(c, rgb("b9c0c2"), pale * 0.3)
    c = mix(c, rgb("353d47"), dark * 0.35)
    bend = fbm(s * 1.2, 3, seed + 75) * 0.5
    way = np.array([[0.7, 0.3, 0.65], [-0.5, 0.35, 0.8], [0.9, -0.3, 0.2]][seed % 3])
    vein = np.abs(((s @ way) * 0.42 + bend + seed * 0.37) % 1.0 - 0.5)
    thick = 0.008 + 0.022 * np.clip(value(s * 1.3, seed + 77) + 0.3, 0, 1)
    vein = smooth(thick, thick * 0.4, vein) * (0.55 + 0.45 * value(s * 5, seed + 78)) * (seed % 9 not in (2, 5, 8))
    h = h + vein * 0.006
    c = mix(c, rgb("e2dfd6"), np.clip(vein, 0, 1) * 0.85)
    c = c * (1 - pit * 0.35)[..., None]
    grain = value(s * 34, seed + 46)
    wild = fbm(s * 2.1, 3, seed + 47)
    sand = up * smooth(0.02, -0.02, edge - 0.055 - np.clip(wild + 0.05, 0, 1) * 0.30 - grain * 0.010)
    h = h * (1 - sand * 0.6) - sand * (0.004 - grain * 0.002)
    c = mix(c, mix(rgb("94856e"), rgb("c9bba0"), np.clip(grain * 0.5 + 0.5, 0, 1)), sand * 0.95)
    return h, c, pit * 0.3


def snow(s, p, half, lean, edge, seed):
    """Dark granite with frost on it, and snow wherever nobody walks."""
    side = 1 - np.abs(lean[..., 1])
    up = smooth(0.25, 0.8, lean[..., 1])
    chip = chips(s, edge, seed, 0.35, 1.2)
    f = facets(s, seed, 2.2)
    line = crack(s, seed) * (seed % 4 == 1)
    h = f * 0.046 + fbm(s * 3.6, 4, seed + 30) * 0.022 + grit(s, seed + 33, 22) * 0.003 - chip * 0.08 - line * 0.03
    tone = np.clip(fbm(s * 1.0, 4, seed + 70) + 0.5 + (f - 0.5) * 0.4, 0, 1)
    c = mix(rgb("434750"), rgb("787b83"), tone)
    c = mix(c, rgb("80695e"), smooth(0.15, 0.6, fbm(s * 0.7 + 7, 3, seed + 73)) * 0.45)
    pale, dark = specks(s, seed + 90, 11, 0.34)
    c = mix(c, rgb("c9ccd2"), pale * 0.45)
    c = mix(c, rgb("2f3138"), dark * 0.5)
    c = mix(c, rgb("25272c"), line * 0.7)
    frost = smooth(0.05, 0.6, fbm(s * 2.6, 4, seed + 81) + value(s * 30, seed + 82) * 0.25) * (0.35 + 0.35 * up)
    c = mix(c, rgb("b4c2d6"), frost * 0.45)
    wild = fbm(s * 1.5, 4, seed + 40)
    soft = fbm(s * 4, 2, seed + 41)
    top = up * smooth(0.075, -0.045, edge - 0.060 - np.clip(wild + 0.10, -0.1, 1) * 0.36 * (0.6 + seed % 3 * 0.4) + value(s * 13, seed + 42) * 0.02)
    drop = half[1] - p[..., 1]
    hang = side * smooth(0.02, -0.02, drop - 0.05 - 0.13 * np.clip(fbm(s * np.array([1.8, 0.4, 1.8]), 3, seed + 44) + 0.2, 0, 1))
    white = np.maximum(top, hang)
    h = h * (1 - white * 0.9) + white * (0.040 + soft * 0.014)
    c = mix(c, mix(rgb("d3deee"), rgb("f8fafc"), np.clip(soft * 0.8 + 0.6, 0, 1)), white)
    return h, c, line * 0.6


PLACES = {"court": (court, ""), "forest": (forest, "-rough"), "beach": (beach, "-rough"), "snow": (snow, "-rough")}


# --- the shapes -------------------------------------------------------------------------------
def cuts(length):
    """Where a side is cut into flat pieces: close together at the worn edge, a cell apart between.
    The pictures bring back what so few pieces leave out."""
    ends = [0.0, 0.15]
    inside = [i for i in range(1, length)]
    return np.array(ends + inside + [length - e for e in reversed(ends)]) - length / 2


def grid(axis, sign, a, b, half):
    u, w = ALONG[axis]
    p = np.empty(a.shape + (3,))
    p[..., u] = a
    p[..., w] = b
    p[..., axis] = sign * half[axis]
    return p


def bent(axis, sign, long, deep, seed, cut):
    """One side of the shape that the game draws: its points, their leans, and where it is cut."""
    size = (long, 1, deep)
    half = half_of(long, deep)
    u, w = ALONG[axis]
    a, b = cuts(size[u]), cuts(size[w])
    p, lean, _ = shape(grid(axis, sign, *np.meshgrid(a, b), half), half, seed, cut)
    return p, lean, a, b


def write_shapes(to, cut):
    place = layout()
    blob = bytearray()
    out = {"asset": {"version": "2.0", "generator": "stones.py"}, "scene": 0, "scenes": [{"nodes": []}], "nodes": [],
           "meshes": [], "accessors": [], "bufferViews": [], "buffers": []}

    def put(data, kind, form, target, ends=False):
        while len(blob) % 4:
            blob.append(0)
        out["bufferViews"].append({"buffer": 0, "byteOffset": len(blob), "byteLength": data.nbytes, "target": target})
        blob.extend(data.tobytes())
        entry = {"bufferView": len(out["bufferViews"]) - 1, "componentType": form, "count": len(data), "type": kind}
        if ends:
            entry["min"], entry["max"] = data.min(0).tolist(), data.max(0).tolist()
        out["accessors"].append(entry)
        return len(out["accessors"]) - 1

    many = 0
    for i, (long, deep, seed) in enumerate(KIT):
        at, leans, along, uvs, index = [], [], [], [], []
        base = 0
        size = (long, 1, deep)
        for axis, sign, _ in FACES:
            p, lean, a, b = bent(axis, sign, long, deep, seed, cut)
            u, w = ALONG[axis]
            t = np.zeros(3)
            t[u] = 1
            t = t - lean * (lean @ t)[..., None]
            t /= np.linalg.norm(t, axis=-1, keepdims=True)
            down = np.zeros(3)
            down[w] = 1
            hand = np.sign((np.cross(lean, t) @ down))
            x, y, k = place[(i, axis, sign)]
            ga, gb = np.meshgrid(a, b)
            uvs.append(np.stack([x + (ga + size[u] / 2) * k, y + (gb + size[w] / 2) * k], -1).reshape(-1, 2))
            at.append(p.reshape(-1, 3))
            leans.append(lean.reshape(-1, 3))
            along.append(np.concatenate([t, hand[..., None]], -1).reshape(-1, 4))
            q = np.arange(len(a) * len(b)).reshape(len(b), len(a)) + base
            c = np.stack([q[:-1, :-1], q[:-1, 1:], q[1:, 1:], q[1:, :-1]], -1).reshape(-1, 4)
            tri = np.concatenate([c[:, [0, 1, 2]], c[:, [0, 2, 3]]])
            flat = np.cross(p[0, 1] - p[0, 0], p[1, 0] - p[0, 0])[axis] * sign
            index.append(tri if np.median(flat) > 0 else tri[:, ::-1])
            base += len(a) * len(b)
        cat = lambda parts, kind: np.concatenate(parts).astype(kind)
        index = cat(index, np.uint16).reshape(-1)
        many += len(index) // 3
        mesh = {"POSITION": put(cat(at, "<f4"), "VEC3", 5126, 34962, True), "NORMAL": put(cat(leans, "<f4"), "VEC3", 5126, 34962),
                "TANGENT": put(cat(along, "<f4"), "VEC4", 5126, 34962), "TEXCOORD_0": put(cat(uvs, "<f4"), "VEC2", 5126, 34962)}
        out["meshes"].append({"name": f"stone{i}", "primitives": [{"attributes": mesh, "indices": put(index, "SCALAR", 5123, 34963)}]})
        out["nodes"].append({"name": f"stone{i}", "mesh": i})
        out["scenes"][0]["nodes"].append(i)
    while len(blob) % 4:
        blob.append(0)
    out["buffers"].append({"byteLength": len(blob)})
    head = json.dumps(out, separators=(",", ":")).encode()
    head += b" " * (-len(head) % 4)
    with open(to, "wb") as f:
        f.write(struct.pack("<4sII", b"glTF", 2, 12 + 8 + len(head) + 8 + len(blob)))
        f.write(struct.pack("<I4s", len(head), b"JSON") + head + struct.pack("<I4s", len(blob), b"BIN\0") + blob)
    print(many, "triangles")


# --- the pictures -----------------------------------------------------------------------------
def blur(a, k):
    f = np.fft.rfftfreq(a.shape[1]), np.fft.fftfreq(a.shape[0])[:, None]
    pad = np.exp(-2 * (np.pi * k) ** 2 * (f[0] ** 2 + f[1] ** 2))
    return np.fft.irfft2(np.fft.rfft2(a) * pad, a.shape)


def between(x, cut, values):
    """`values` at the cuts, looked up in between the way a graphics chip does, along one axis."""
    i = np.clip(np.searchsorted(cut, x, side="right") - 1, 0, len(cut) - 2)
    return i, (x - cut[i]) / (cut[i + 1] - cut[i])


def paint(name, size, to, fine=2):
    make, cut = PLACES[name]
    n = size * fine
    skin = np.zeros((n, n, 3), np.float32)
    lines = np.zeros((n, n, 3), np.float32)
    lines[...] = (0.5, 0.5, 1)
    skin[...] = 0.45
    place = layout()
    margin = 5 * fine
    for i, (long, deep, seed) in enumerate(KIT):
        size3 = (long, 1, deep)
        half = half_of(long, deep)
        for axis, sign, _ in FACES:
            u, w = ALONG[axis]
            x, y, k = place[(i, axis, sign)]
            left, top = int(x * n), int(y * n)
            wide, tall = int(np.ceil(size3[u] * k * n)) + 1, int(np.ceil(size3[w] * k * n)) + 1
            # Points a little past the edge too, or a small picture would show what lies beside it.
            a = (np.arange(left - margin, left + wide + margin) + 0.5 - x * n) / (k * n) - size3[u] / 2
            b = (np.arange(top - margin, top + tall + margin) + 0.5 - y * n) / (k * n) - size3[w] / 2
            a, b = np.clip(a, -half[u], half[u]), np.clip(b, -half[w], half[w])
            p = grid(axis, sign, *np.meshgrid(a, b), half)
            flat, lean, s = shape(p, half, seed, cut)
            edge = np.sort(half - np.abs(p), axis=-1)[..., 1]
            h, colour, hollow = make(s, flat, half, lean, edge, seed)
            real = flat + lean * h[..., None]
            # The lean of the real surface, from its neighbours in the picture.
            du = np.gradient(real, axis=1)
            dv = np.gradient(real, axis=0)
            real_lean = np.cross(du, dv)
            real_lean *= np.sign(real_lean[..., axis : axis + 1].mean()) * sign
            size_ = np.linalg.norm(real_lean, axis=-1, keepdims=True)
            real_lean = np.where(size_ > 1e-9, real_lean / np.maximum(size_, 1e-9), lean)
            # The same against what the game draws there.
            _, drawn, cut_a, cut_b = bent(axis, sign, long, deep, seed, cut)
            ia, fa = between(a, cut_a, None)
            ib, fb = between(b, cut_b, None)
            fa, fb = fa[None, :, None], fb[:, None, None]
            g = lambda j, i_: drawn[np.clip(ib + j, 0, len(cut_b) - 1)][:, np.clip(ia + i_, 0, len(cut_a) - 1)]
            low = (g(0, 0) * (1 - fa) + g(0, 1) * fa) * (1 - fb) + (g(1, 0) * (1 - fa) + g(1, 1) * fa) * fb
            low /= np.linalg.norm(low, axis=-1, keepdims=True)
            t = np.zeros(3)
            t[u] = 1
            t = t - low * (low @ t)[..., None]
            t /= np.linalg.norm(t, axis=-1, keepdims=True)
            down = np.zeros(3)
            down[w] = 1
            bi = np.cross(low, t)
            bi *= np.sign(bi @ down)[..., None]
            nx, ny = (real_lean * t).sum(-1), (real_lean * bi).sum(-1)
            # Hollows get less light: from how deep each point lies under what is round it.
            fine_ = k * n
            sunk = sum(np.clip(blur(h, r * fine_) - h, 0, 1) * m for r, m in ((0.015, 14), (0.05, 9), (0.14, 5)))
            shade = np.clip(1 - sunk - hollow, 0.12, 1)
            ys = slice(max(top - margin, 0), min(top + tall + margin, n))
            xs = slice(max(left - margin, 0), min(left + wide + margin, n))
            cy = slice(ys.start - (top - margin), ys.stop - (top - margin))
            cx = slice(xs.start - (left - margin), xs.stop - (left - margin))
            skin[ys, xs] = colour[cy, cx]
            lines[ys, xs] = np.stack([nx * 0.5 + 0.5, ny * 0.5 + 0.5, shade], -1)[cy, cx]
    small = lambda x: x.reshape(size, fine, size, fine, 3).mean((1, 3))
    done = lambda x: Image.fromarray((np.clip(small(x), 0, 1) * 255 + 0.5).astype("uint8"))
    done(skin).save(to + f"stone-{name}-skin.webp", quality=84, method=6)
    done(lines).save(to + f"stone-{name}-lines.webp", quality=88, method=6)


if __name__ == "__main__":
    what = sys.argv[1]
    if what == "shapes":
        for cut in CUTS:
            write_shapes(REAL + f"stones{cut}.glb", cut)
    else:
        paint(what, int(sys.argv[2]) if len(sys.argv) > 2 else 1024, sys.argv[3] + "/" if len(sys.argv) > 3 else REAL)
