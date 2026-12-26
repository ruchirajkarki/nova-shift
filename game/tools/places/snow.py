"""Snow and a frozen lake under the last rooms: a clear day, or night with a green sky."""

from things import *

OUT, HOUR = sys.argv[1], sys.argv[2]
SIZE, SAMP = int(sys.argv[3]), int(sys.argv[4])
UP = 27.0  # how high the rooms hang above it


def off(x, z):
    """Everything lies open here: no room stands on it."""
    return np.maximum(30.0, x * 0 + z * 0)


ICE = (30.5, 6.0, 9.5, 12.0)


def ice(x, z):
    return np.hypot((x - 27.5) / 8.5, (z - 1.5) / 13) + 0.35 * (fb(x * 0.16, z * 0.16, 4, 70) - 0.5)


def snow_(x, z):
    o = off(x, z)
    d = (fb(x * 0.045, z * 0.045, 4, 3) - 0.42) * 7 * sm(1.0, 20, o)
    wx = x + 4 * fb(x * 0.05, z * 0.05, 3, 5)
    s = np.sin(wx * 0.9 + z * 1.7 + 5 * fb(x * 0.09, z * 0.09, 3, 6))
    drift = (
        0.16
        * np.abs(s) ** 0.6
        * np.sign(s)
        * sm(0.2, 4, o)
        * sm(0.40, 0.60, fb(x * 0.08 + 3, z * 0.08, 3, 12))
    )
    y = (
        0.02
        + 0.34 * np.exp(-o * 0.6) * fb(x * 0.3, z * 0.3, 3, 9)
        + d
        + drift
        + (fb(x * 1.1, z * 1.1, 4, 8) - 0.5) * 0.10
    )
    k = sm(1.12, 0.86, ice(x, z))
    return y * (1 - k) + (-1.35) * k


m = M("snow", 0.55)
m.b.inputs["Subsurface Weight"].default_value = 0.55
m.b.inputs["Subsurface Radius"].default_value = (0.25, 0.45, 0.9)
m.b.inputs["Subsurface Scale"].default_value = 0.30
c, _ = m.tile("snow", 9.0)
SN = m.put(
    m.mix(0.12, (0.86, 0.885, 0.92), c),
    height=m.math("ADD", m.math("MULTIPLY", m.noise(34, 6, 0.8), 0.5), m.noise(5, 5)),
    dist=0.05,
)


def inside(x, z):
    """How far this is from the edge of the near snow."""
    return np.minimum(np.minimum(x + 80, 110 - x), np.minimum(z + 125, 45 - z))


def far(x, z):
    hills = 150 * sm(-150, -1100, z) * np.abs(fb(x * 0.004, z * 0.004, 6, 88) - 0.32) * 2.2
    return snow_(x * 0.5, z * 0.5) - 1.5 + hills


def near(x, z):
    """At its edge the near snow meets the far one."""
    k = sm(0, 24, inside(x, z))
    return snow_(x, z) * k + far(x, z) * (1 - k)


grid("snow", -80, 110, -125, 45, 0.17, near, SN)
grid(
    "far snow",
    -1200,
    1200,
    -1900,
    300,
    6.0,
    # Under the near snow and the lake it keeps out of the way.
    lambda x, z: far(x, z) - 9 * sm(6, 18, inside(x, z)),
    SN,
)
H = lambda x, z: float(near(np.array([x * 1.0]), np.array([z * 1.0]))[0])
i_ = M("ice", 0.07, IOR=1.31)
v = i_.node("TexVoronoi", feature="DISTANCE_TO_EDGE")
v.inputs["Scale"].default_value = 0.30
wn = i_.node("VectorMath", operation="ADD")
nn = i_.node("TexNoise")
nn.inputs["Scale"].default_value = 0.5
nn.inputs["Detail"].default_value = 6
i_.link(i_.pos, nn.inputs["Vector"])
sc_ = i_.node("VectorMath", operation="SCALE")
sc_.inputs["Scale"].default_value = 2.2
i_.link(nn.outputs["Color"], sc_.inputs[0])
i_.link(i_.pos, wn.inputs[0])
i_.link(sc_.outputs[0], wn.inputs[1])
i_.link(wn.outputs[0], v.inputs["Vector"])
crack = i_.ramp(v.outputs["Distance"], (0.0, 1.0), (0.022, 0.0))
body = i_.ramp(
    i_.noise(0.35, 8, 0.62),
    (0.30, (0.010, 0.075, 0.115)),
    (0.55, (0.05, 0.24, 0.31)),
    (0.78, (0.33, 0.56, 0.62)),
)
dust = i_.ramp(i_.noise(0.5, 9, 0.7, 0.5), (0.56, 0.0), (0.70, 0.85))
col = i_.mix(crack, body, (0.75, 0.87, 0.9))
ICEM = i_.put(
    i_.mix(dust, col, (0.85, 0.88, 0.92)),
    rough=i_.math("ADD", i_.math("MULTIPLY", dust, 0.5), 0.06),
    height=i_.noise(1.2, 3),
    dist=0.02,
)
grid("ice", 14, 46, -18, 20, 0.4, lambda x, z: x * 0 - 1.0, ICEM)
r = M("rock", 0.75).own()
c, _ = r.tile("cliff", 7.0)
col = r.hsv(c, sa=0.28, v=0.34)
st = r.noise(1.3, 9, 0.66, 0.5, (1, 1, 3.5))
col = r.mix(1.0, col, r.ramp(st, (0.3, 0.5), (0.65, 1.25)), "MULTIPLY")
k = r.ramp(
    r.math("ADD", r.math("MULTIPLY", r.up(), 1.0), r.math("MULTIPLY", r.noise(1.1, 8, 0.7), 0.55)),
    (0.80, 0.0),
    (0.90, 1.0),
)
RK = r.put(
    r.mix(k, col, (0.86, 0.885, 0.92)),
    height=r.math("ADD", r.math("MULTIPLY", st, 1.8), r.math("MULTIPLY", r.lum(c), 1.5)),
    dist=0.32,
)
R_ = [boulder(f"r{i}", i + 15, RK, 6, 2.4) for i in range(5)]
for x, z, s, k in [
    (-9, -9.5, 4.2, 0),
    (-4.5, -12, 2.6, 1),
    (2.5, -15.5, 4.6, 2),
    (9.5, -17.5, 3.0, 3),
    (-14.5, -1.5, 3.2, 4),
    (-8.2, 4, 1.2, 1),
    (-9.5, 11.5, 2.0, 3),
    (17.8, -9.6, 2.2, 0),
    (15, -23, 6.5, 4),
    (27, -25, 7.5, 0),
    (-10, -26, 8.5, 2),
    (24, 17.2, 1.8, 2),
    (3.5, 19, 1.3, 4),
    (38, -14, 5, 1),
    (22.6, -6, 1.0, 3),
    (-34, -20, 8, 0),
    (-46, -44, 11, 2),
    (52, -36, 10, 4),
    (64, -10, 7, 1),
    (2, -52, 9, 3),
    (38, -62, 12, 0),
    (-30, 14, 5, 4),
    (56, 18, 6, 2),
]:
    copy(
        R_[k],
        (x, H(x, z) + s * 0.10, z),
        (rng.uniform(-0.35, 0.35), rng.uniform(-0.35, 0.35), rng.uniform(0, 6)),
        (s, s * 0.85, s * 1.15),
    )
B = [boulder(f"p{i}", i + 80, RK, 4, 1.4) for i in range(4)]
for i in range(900):
    x, z = rng.uniform(-60, 80), rng.uniform(-90, 34)
    if off(x, z) < 0.9 or fb(np.array([x * 0.12]), np.array([z * 0.12]), 3, 44)[0] < 0.52:
        continue
    s = 0.08 + 0.5 * rng.random() ** 3
    copy(B[i % 4], (x, H(x, z) + s * 0.15, z), tuple(rng.uniform(0, 6, 3)), s)
# firs with snow lying on them
nd = M("fir", 0.6)
NG = nd.put(
    nd.mix(
        nd.ramp(
            nd.math("ADD", nd.up(), nd.math("MULTIPLY", nd.noise(2.5, 5), 0.6)), (0.62, 0.0), (0.80, 1.0)
        ),
        nd.mix(nd.noise(2, 3), (0.012, 0.030, 0.018), (0.035, 0.065, 0.035)),
        (0.84, 0.87, 0.91),
    )
)


def fir(seed, h):
    r = np.random.default_rng(seed)
    V = []
    F = []
    lay = int(h * 2.1)

    def strip(p, d, L, w, droop, n=5):
        s = np.cross(d, [0, 1, 0])
        s /= np.linalg.norm(s) + 1e-6
        b = len(V)
        for k in range(n + 1):
            t = k / n
            q = p + d * L * t + np.array([0, -droop * L * t * t + 0.10 * L * t, 0])
            ww = w * (1 - t) ** 0.7
            V.extend([q - s * ww, q + s * ww])
        for k in range(n):
            F.append([b + 2 * k, b + 2 * k + 1, b + 2 * k + 3, b + 2 * k + 2])

    for i in range(lay):
        t = i / lay
        y = h * (0.10 + 0.88 * t)
        R = h * 0.27 * (1 - t) ** 0.85 + 0.12
        for j in range(int(13 - 6 * t)):
            a = r.uniform(0, 6.283)
            d = np.array([np.cos(a), 0, np.sin(a)])
            L = R * r.uniform(0.75, 1.1)
            strip(np.array([0, y, 0]), d, L, L * 0.09, 0.42)
            for q in range(9):
                u = (q + 1) / 10
                o = np.array([0, y, 0]) + d * L * u + np.array([0, -0.42 * L * u * u + 0.10 * L * u, 0])
                for sg in (-1, 1):
                    a2 = a + sg * r.uniform(0.6, 1.05)
                    strip(
                        o, np.array([np.cos(a2), 0, np.sin(a2)]), L * 0.36 * (1 - u * 0.7), L * 0.045, 0.5, 3
                    )
    return hide(mesh("fir", V, F, NG))


fi = [fir(1, 13), fir(2, 9)]
for x, z, k, s in [
    (-16, -14, 0, 1.2),
    (-19, -5, 0, 0.9),
    (-1, -22, 0, 1.1),
    (7.5, -27, 0, 1.3),
    (21, -19.5, 1, 1.0),
    (34, -21, 0, 1.2),
    (-13.5, 7.5, 1, 0.55),
    (40, -5, 0, 0.9),
    (-5.2, -19.5, 1, 0.8),
] + [
    (*q, int(rng.integers(2)), rng.uniform(0.8, 1.7))
    for q in zip(rng.uniform(-75, 100, 130), rng.uniform(-120, 30, 130))
    if ice(np.array([q[0]]), np.array([q[1]]))[0] > 1.35 and abs(q[0] - 9) + abs(q[1] + 2) > 18
]:
    copy(fi[k], (x, H(x, z) - 0.4, z), (0, 0, rng.uniform(0, 6)), s)

# At night the rooms can be turned right round, so there is a wood on the other sides as well.
for i in range(190 if HOUR == "night" else 0):
    a, d = rng.uniform(1.15, 5.13), rng.uniform(24, 120)
    x, z = 16 + d * math.sin(a), 34 - d * math.cos(a)
    y = H(x, z) if inside(x, z) > 0 else float(far(np.array([x]), np.array([z]))[0])
    if fb(np.array([x * 0.03]), np.array([z * 0.03]), 3, 61)[0] < 0.42:
        continue
    if i % 9 == 0:
        s = rng.uniform(2, 7)
        copy(R_[i % 5], (x, y + s * 0.1, z), (0.2, 0.1, rng.uniform(0, 6)), (s, s * 0.85, s * 1.15))
    else:
        copy(fi[i % 2], (x, y - 0.4, z), (0, 0, rng.uniform(0, 6)), rng.uniform(0.7, 1.6))


def northern_lights(wide, tall):
    """Curtains of green light with stars behind them, all the way round."""
    a = np.linspace(0, 2 * np.pi, wide, endpoint=False)[None, :]
    up = (HIGH - (np.arange(tall) + 0.5) * (HIGH - LOW) / tall)[:, None]
    ring = lambda k, seed, many=4: fb(np.cos(a) * k + 50, np.sin(a) * k + 50, many, seed)
    t = np.clip(up / HIGH, 0, 1)[..., None]
    c = np.array([26, 58, 78]) * (1 - t) + np.array([7, 15, 36]) * t
    c = np.repeat(c, wide, 1)
    r = np.random.default_rng(4)
    for i in range(wide // 3):
        y, x = int(tall * r.uniform(0, 0.25)), r.integers(wide)
        c[y, x] += 190 * r.random() ** 4 * np.array([0.85, 0.95, 1.0])
    for low, high, seed, strong in [(3, 14, 1, 1.0), (8, 12, 2, 0.75), (12, 9, 3, 0.5)]:
        foot = low + 7 * (ring(2.2, seed) - 0.5) + 2.5 * (ring(9, seed + 10) - 0.5)
        rise = np.maximum(up - foot, 0) / (high * (0.6 + 0.8 * ring(5, seed + 20)))
        light = sm(-0.4, 0.9, up - foot) * np.exp(-2.2 * rise) * (0.55 + 0.9 * ring(60, seed + 30, 3))
        light = (light * strong * sm(0.30, 0.54, ring(1.6, seed + 40)))[..., None]
        tint = np.exp(-1.6 * rise)[..., None]
        c += 150 * light * (np.array([0.25, 1.0, 0.62]) * tint + np.array([0.45, 0.35, 0.85]) * (1 - tint))
    return np.uint8(np.clip(c, 0, 255))


for o in list(sc.objects):
    if o.type == "MESH":
        o.location = o.location + Vector((-16, 34, -UP))
if HOUR == "day":
    sun((-0.70, 0.42, 0.20), 4.6, (1.0, 0.86, 0.68), 0.6)
    air((0.16, 0.33, 0.72), (0.60, 0.72, 0.92), 0.85)
    view_round(f"{OUT}/snow", SIZE, SAMP, 180, -0.7)
else:
    sun((-0.35, 0.70, -0.40), 0.55, (0.62, 0.78, 1.0), 0.8)
    air((0.012, 0.035, 0.075), (0.03, 0.20, 0.17), 1.0)
    view_round(f"{OUT}/snow-night", SIZE, SAMP, 360, 0.9, northern_lights)
