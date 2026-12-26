"""A pebble beach under the rooms of the Open: a bright day, or the light before a storm."""

from things import *

OUT, HOUR = sys.argv[1], sys.argv[2]
SIZE, SAMP = int(sys.argv[3]), int(sys.argv[4])
UP = 27.0  # how high the rooms hang above it


def off(x, z):
    """Everything lies open here: no room stands on it."""
    return np.maximum(30.0, x * 0 + z * 0)


def bed(x, z):
    o = off(x, z)
    line = (
        z + 0.55 * x - 3 + 4 * (fb(x * 0.05, z * 0.05, 3, 2) - 0.5) * 2
    )  # the sea lies up and to the left of us
    sea = -np.clip((-line - 6.5), 0, 60) * 0.16
    sea = np.where(x > 19, sea, sea)
    y = (
        -0.02
        + sea * sm(0.6, 5.0, o)
        + (fb(x * 0.12, z * 0.12, 4, 5) - 0.45) * 1.1 * sm(1, 8, o)
        + (fb(x * 0.7, z * 0.7, 4, 6) - 0.5) * 0.16
    )
    return y


SEA = -0.62


def wet(x, z, y):
    k = sm(SEA + 0.75, SEA + 0.22, y + 0.25 * (fb(x * 0.5, z * 0.5, 3, 9) - 0.5))
    return np.stack([k, k, k, k * 0 + 1], -1)


m = M("beach", 0.8)
c, n = m.tile("river", 6.5)
c2, _ = m.tile("pebbly", 8.0, turn=0.5)
k = m.ramp(m.noise(0.13, 5), (0.46, 0.0), (0.56, 1.0))
sand = m.mix(1.0, m.hsv(c2, sa=0.75, v=1.05), (1.0, 0.93, 0.82), "MULTIPLY")
peb = m.mix(1.0, m.hsv(c, sa=1.25, v=0.95), (1.0, 0.95, 0.88), "MULTIPLY")
col = m.mix(k, sand, peb)
w_ = m.attr()[0]
col = m.mix(w_, col, m.mix(1.0, col, (0.40, 0.37, 0.35), "MULTIPLY"))
BD = m.put(
    col,
    height=m.math("MULTIPLY", m.lum(c), m.math("ADD", m.math("MULTIPLY", k, 1.6), 0.25)),
    dist=0.16,
    rough=m.ramp(w_, (0.0, 0.85), (1.0, 0.16)),
)
grid("bed", -80, 100, -125, 45, 0.16, bed, BD, wet)
grid("sea bed", -900, 900, -1500, 300, 9.0, lambda x, z: x * 0 - 14.0, BD, wet)
H = lambda x, z: float(bed(np.array([x * 1.0]), np.array([z * 1.0]))[0])
# real pebbles standing out of the picture ones
ST = []
for i, t in enumerate(
    [
        (0.42, 0.40, 0.38),
        (0.24, 0.235, 0.24),
        (0.56, 0.52, 0.46),
        (0.34, 0.24, 0.20),
        (0.17, 0.175, 0.18),
        (0.62, 0.60, 0.57),
    ]
):
    p = M(f"st{i}", 0.55).own()
    q = p.noise(2.5, 8, 0.65, 0.4, (1, 1, 2.5))
    p.put(p.mix(1.0, t, p.ramp(q, (0.3, 0.62), (0.7, 1.3)), "MULTIPLY"), height=p.noise(9, 6), dist=0.03)
    ST.append(p.m)
PB = []
for i in range(9):
    V, F = icos(4)
    r = np.random.default_rng(i)
    e = np.array([mn.fractal(Vector(v * 0.8 + i * 3.0), 1.0, 2.0, 3) for v in V])
    PB.append(hide(mesh(f"pb{i}", V * (1 + 0.16 * e)[:, None] * [1, 0.62, 0.8], F, ST[i % 6])))
for i in range(26000):
    x, z = rng.uniform(-50, 70), rng.uniform(-70, 40)
    o = float(off(x, z))
    if o < 0.15 or fb(np.array([x * 0.13]), np.array([-z * 0.13]), 4, 21)[0] < 0.43:
        continue
    s = 0.10 + 0.55 * rng.random() ** 5
    copy(
        PB[int(rng.integers(9))],
        (x, H(x, z) + s * 0.22, z),
        (rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0, 6)),
        s,
    )
r = M("rock", 0.62).own()
c, _ = r.tile("cliff", 6.0)
st = r.noise(1.5, 9, 0.68, 0.4, (1, 1, 2.6))
col = r.mix(1.0, r.hsv(c, sa=0.45, v=0.52), r.ramp(st, (0.3, 0.55), (0.65, 1.3)), "MULTIPLY")
gz = r.node("SeparateXYZ")
r.link(r.g.outputs["Position"], gz.inputs[0])
hi = r.math("ADD", r.math("ADD", gz.outputs[2], UP), r.math("MULTIPLY", r.noise(1.2, 6), 1.4))
weed = r.ramp(
    r.math("MULTIPLY_ADD", hi, 0.25, 0.5),
    (0.42, (0.018, 0.028, 0.010)),
    (0.56, (0.045, 0.050, 0.018)),
    (0.62, (0.30, 0.29, 0.27)),
)
wk = r.ramp(r.math("MULTIPLY_ADD", hi, 0.25, 0.5), (0.54, 1.0), (0.66, 0.0))
col = r.mix(wk, col, weed)
RK = r.put(
    col,
    height=r.math("ADD", r.math("MULTIPLY", st, 1.8), r.math("MULTIPLY", r.lum(c), 1.4)),
    dist=0.28,
    rough=r.ramp(wk, (0.0, 0.78), (1.0, 0.22)),
)
R_ = [boulder(f"r{i}", i + 33, RK, 6, 1.6) for i in range(5)]
for x, z, s, k in [
    (-9, -7, 2.7, 0),
    (-15, -12, 4.2, 1),
    (-4, -13.5, 2.0, 2),
    (4, -17, 3.6, 3),
    (10.5, -12.5, 1.5, 4),
    (14.5, -22, 5.2, 0),
    (-13, 1, 1.6, 3),
    (-20, -3, 3.2, 4),
    (25, -10, 2.6, 1),
    (29.5, -5.5, 3.6, 2),
    (24.5, 9.8, 1.6, 0),
    (31, 6, 3.8, 3),
    (-8, 14, 1.4, 1),
    (27.5, 17.5, 2.4, 4),
    (2, -30, 5.5, 1),
    (22, -30, 6, 2),
    (9.5, 19.4, 0.9, 3),
    (36, -16, 5, 4),
    (-30, -28, 7, 0),
    (-42, -8, 5, 1),
    (48, -34, 8, 2),
    (60, -12, 6, 3),
    (-24, -52, 6, 4),
    (16, -58, 9, 0),
    (44, -62, 10, 1),
    (-52, -46, 11, 2),
    (58, 14, 5, 0),
    (-36, 16, 4, 3),
]:
    copy(
        R_[k],
        (x, H(x, z) + s * 0.18, z),
        (rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), rng.uniform(0, 6)),
        (s * 1.2, s, s * 0.75),
    )


# the water
def surf(x, z):
    o = off(x, z)
    a = 0
    for i, (dx, dz, L, h) in enumerate(
        [
            (0.8, 0.6, 5.2, 0.050),
            (0.55, 0.83, 3.1, 0.035),
            (0.97, 0.2, 2.1, 0.022),
            (0.3, 0.95, 1.35, 0.014),
            (0.9, -0.4, 0.9, 0.008),
        ]
    ):
        a = (
            a
            + h
            * (
                1
                - np.abs(
                    np.sin((x * dx + z * dz) * 3.14159 / L + 1.3 * fb(x * 0.2 + i, z * 0.2, 3, i + 60) * 4)
                )
            )
            ** 1.4
        )
    return SEA + a + (fb(x * 2.4, z * 2.4, 3, 51) - 0.5) * 0.018


def foam(x, z, y):
    d = SEA - bed(x, z)
    lace = np.abs(fb(x * 0.9, z * 0.9, 4, 90) - 0.5) * 2
    lace2 = np.abs(fb(x * 2.6, z * 2.6, 4, 95) - 0.5) * 2
    lace3 = np.abs(fb(x * 6.5, z * 6.5, 4, 97) - 0.5) * 2
    k = 0.75 * sm(0.55, 0.05, d) * sm(0.17, 0.03, np.minimum(lace, lace2 * 1.2)) * sm(0.9, 0.3, lace3)
    edge = d + (fb(x * 0.7, z * 0.7, 3, 98) - 0.5) * 0.10
    line = sm(0.10, 0.03, edge) * sm(0.34, 0.10, np.minimum(lace2, lace3)) + sm(
        0.045, 0.015, edge
    ) * 0.55 * sm(0.7, 0.3, lace3)
    f = np.clip(k + line, 0, 1)
    return np.stack([f, f, f, f * 0 + 1], -1)


w = M("water", 0.03, IOR=1.33)
w.b.inputs["Transmission Weight"].default_value = 1.0
w.b.inputs["Base Color"].default_value = (1, 1, 1, 1)
w.put(None, height=w.noise(3.2, 5, 0.6), dist=0.02)
n_ = w.m.node_tree.nodes
l_ = w.m.node_tree.links
fo = n_.new("ShaderNodeBsdfDiffuse")
fo.inputs[0].default_value = (0.62, 0.65, 0.66, 1)
mx = n_.new("ShaderNodeMixShader")
tr = n_.new("ShaderNodeBsdfTransparent")
lp = n_.new("ShaderNodeLightPath")
m2 = n_.new("ShaderNodeMixShader")
l_.new(lp.outputs["Is Shadow Ray"], m2.inputs[0])
l_.new(n_["Principled BSDF"].outputs[0], m2.inputs[1])
l_.new(tr.outputs[0], m2.inputs[2])
tr.inputs[0].default_value = (0.86, 0.95, 0.94, 1)
l_.new(w.attr()[0], mx.inputs[0])
l_.new(m2.outputs[0], mx.inputs[1])
l_.new(fo.outputs[0], mx.inputs[2])
l_.new(mx.outputs[0], n_["Material Output"].inputs[0])
ab = n_.new("ShaderNodeVolumeAbsorption")
ab.inputs["Color"].default_value = (0.12, 0.70, 0.66, 1)
ab.inputs["Density"].default_value = 0.42
l_.new(ab.outputs[0], n_["Material Output"].inputs["Volume"])
grid("water", -80, 100, -125, 45, 0.11, surf, w.m, foam)
grid(
    "open sea",
    -1500,
    1500,
    -2600,
    400,
    2.5 if SIZE > 1500 else 6.0,
    lambda x, z: surf(x * 0.35, z * 0.35) - 0.05,
    w.m,
    lambda x, z, y: np.stack([x * 0, x * 0, x * 0, x * 0 + 1], -1),
)


def lift():
    """The way the camera looks at first falls on the best of it."""
    for o in list(sc.objects):
        if o.type == "MESH" or o.type == "LIGHT":
            o.location = o.location + Vector((-9, 34, -UP))


lift()
if HOUR == "day":
    sun((-0.42, 0.74, 0.52), 4.8, (1.0, 0.94, 0.84), 0.6)
    air((0.17, 0.36, 0.78), (0.62, 0.78, 0.92), 0.85)
    view_round(f"{OUT}/beach", SIZE, SAMP, 180, -0.35)
else:
    sun((0.62, 0.34, -0.50), 1.9, (1.0, 0.72, 0.46), 2.0)
    air((0.10, 0.13, 0.19), (0.42, 0.40, 0.38), 0.8)
    view_round(f"{OUT}/beach-storm", SIZE, SAMP, 180, 0.0)
