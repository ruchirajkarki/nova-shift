"""A marble court, open to the sky: columns on all four sides, still water, a warm wall, pots."""

from kit import *

OUT = sys.argv[1]
HOUR = sys.argv[2]  # noon or evening
SAMP = int(sys.argv[3]) if len(sys.argv) > 3 else 64
ONLY = sys.argv[4].split(",") if len(sys.argv) > 4 else None
NAME = "court" if HOUR == "noon" else "court-" + HOUR
want = lambda n: not ONLY or n in ONLY
os.makedirs(OUT, exist_ok=True)
PLAN = 96.0  # what the picture of the floor's light covers
MOAT = (15.4, 16.3, 18.7, 19.6)  # curb, water, curb, by how far from the middle
RING, TALL = 22.5, 15.0  # the columns
WALL, HIGH = 31.0, 11.0
AT = [-22.5, -15.0, -7.5, 0.0, 7.5, 15.0, 22.5]


# --- stuff -------------------------------------------------------------------
def vein(m, base, dark, sc_=1.0, move=None):
    t = m.node("TexNoise")
    t.inputs["Scale"].default_value = 0.5 * sc_
    t.inputs["Detail"].default_value = 8
    t.inputs["Roughness"].default_value = 0.62
    t.inputs["Distortion"].default_value = 0.8
    p = m.pos
    if move is not None:
        ad = m.node("VectorMath", operation="ADD")
        m.link(p, ad.inputs[0])
        m.link(move, ad.inputs[1])
        p = ad.outputs[0]
    m.link(p, t.inputs["Vector"])
    a = m.math("ABSOLUTE", m.math("SUBTRACT", t.outputs["Fac"], 0.5))
    fine = m.ramp(a, (0.0, 1.0), (0.018, 0.35), (0.09, 0.0))
    cloud = m.ramp(t.outputs["Fac"], (0.3, 0.78), (0.7, 1.06))
    return m.mix(m.math("MULTIPLY", fine, 0.75), m.mix(1.0, base, cloud, "MULTIPLY"), dark)


FL, BACK = 4.0, 16.0  # one tile of the floor, and what repeats


def floor_stuff():
    """Tiles that come back after 16, each cut from another part of the stone."""
    f = M("floor", 0.5)
    wrap = f.node("VectorMath", operation="WRAP")
    wrap.inputs[1].default_value = (BACK,) * 3
    wrap.inputs[2].default_value = (0,) * 3
    f.link(f.pos, wrap.inputs[0])
    f.pos = wrap.outputs[0]
    sn = f.node("VectorMath", operation="SNAP")
    sn.inputs[1].default_value = (FL, FL, 100)
    f.link(f.pos, sn.inputs[0])
    wh = f.node("TexWhiteNoise", noise_dimensions="2D")
    f.link(sn.outputs[0], wh.inputs["Vector"])
    sh = f.node("VectorMath", operation="SCALE")
    sh.inputs["Scale"].default_value = 60
    f.link(wh.outputs["Color"], sh.inputs[0])
    sp = f.sep(f.pos)
    xx = f.math("MODULO", sp[0], FL)
    yy = f.math("MODULO", sp[1], FL)
    dia = f.math(
        "ADD",
        f.math("ABSOLUTE", f.math("SUBTRACT", xx, FL / 2)),
        f.math("ABSOLUTE", f.math("SUBTRACT", yy, FL / 2)),
    )
    corner = f.ramp(f.math("DIVIDE", dia, FL), (0.86, 0.0), (0.862, 1.0))
    edge = f.math(
        "MINIMUM",
        f.math("MINIMUM", xx, f.math("SUBTRACT", FL, xx)),
        f.math("MINIMUM", yy, f.math("SUBTRACT", FL, yy)),
    )
    joint = f.ramp(edge, (0.014, 1.0), (0.034, 0.0))
    pale = vein(f, (0.72, 0.69, 0.64), (0.36, 0.31, 0.27), 1.0, sh.outputs[0])
    green = vein(f, (0.045, 0.085, 0.070), (0.42, 0.50, 0.44), 1.8, sh.outputs[0])
    c = f.mix(corner, pale, green)
    c = f.mix(1.0, c, f.ramp(wh.outputs["Value"], (0.0, 0.82), (1.0, 1.05)), "MULTIPLY")
    c = f.mix(f.math("MULTIPLY", joint, f.math("SUBTRACT", 1.0, corner)), c, (0.16, 0.14, 0.12))
    return f.put(c)


mb = M("marble", 0.4)
MB = mb.put(vein(mb, (0.80, 0.77, 0.72), (0.42, 0.36, 0.31), 0.8), height=mb.noise(3, 7), dist=0.02)
white = M("white", 1.0)
white.b.inputs["Base Color"].default_value = (1, 1, 1, 1)
white.b.inputs["Specular IOR Level"].default_value = 0
po = M("pool", 0.6)
c, _ = po.tile("slate", 3.0)
PO = po.put(po.mix(1.0, po.hsv(c, h=0.5, sa=0.4), (0.16, 0.55, 0.55), "MULTIPLY"))
wl = M("plaster", 0.9)
c, _ = wl.tile("plaster", 5.0)
st = wl.noise(0.16, 7, 0.62, stretch=(1, 1, 0.5))
up = wl.sep(wl.pos)[2]
c = wl.mix(1.0, c, wl.mix(st, (0.98, 0.74, 0.50), (1.12, 0.97, 0.78)), "MULTIPLY")
c = wl.mix(
    wl.math("MULTIPLY", wl.ramp(wl.noise(0.5, 8, 0.7), (0.50, 0.0), (0.72, 1.0)), 0.5), c, (0.52, 0.36, 0.24)
)
stone_ = wl.ramp(
    wl.math("ADD", wl.math("LESS_THAN", up, 1.5), wl.math("GREATER_THAN", up, HIGH - 1.3)),
    (0.4, 0.0),
    (0.6, 1.0),
)
WL = wl.put(
    wl.mix(stone_, c, vein(wl, (0.78, 0.74, 0.68), (0.42, 0.36, 0.31), 0.8)),
    height=wl.noise(2.2, 8, 0.6),
    dist=0.05,
)


# --- the floor ---------------------------------------------------------------
def ring_floor(name, rows, mat):
    """Square rings round the middle: rows of (how far, how high)."""
    V = []
    F = []
    for r, y in rows:
        V += [[-r, y, -r], [r, y, -r], [r, y, r], [-r, y, r]]
    for k in range(len(rows) - 1):
        for i in range(4):
            a = 4 * k + i
            b = 4 * k + (i + 1) % 4
            F.append([a, b, b + 4, a + 4])
    return mesh(name, V, F, mat, False)


a, b, c_, d = MOAT
E = 260.0
inner = mesh("inner", [[-a, 0, -a], [a, 0, -a], [a, 0, a], [-a, 0, a]], [[0, 3, 2, 1]], white.m, False)
outer = ring_floor("outer", [(d, 0), (E, 0)], white.m)
curb1 = ring_floor(
    "curb1", [(a, 0), (a, 0.16), (a + 0.06, 0.22), (b - 0.06, 0.22), (b, 0.16), (b, -0.6)], white.m
)
curb2 = ring_floor(
    "curb2", [(c_, -0.6), (c_, 0.16), (c_ + 0.06, 0.22), (d - 0.06, 0.22), (d, 0.16), (d, 0)], white.m
)
pool = ring_floor("pool", [(b, -1.9), (c_, -1.9)], PO)
ring_floor("side1", [(b, -0.6), (b, -1.9)], PO)
ring_floor("side2", [(c_, -1.9), (c_, -0.6)], PO)
bpy.ops.object.select_all(action="DESELECT")
for o in (inner, outer, curb1, curb2):
    o.select_set(True)
bpy.context.view_layer.objects.active = inner
bpy.ops.object.join()
FLOOR = inner
FLOOR.name = "floor"

# --- columns and what they carry -----------------------------------------------
PROFILE = [
    (0, 1.62),
    (0.04, 1.66),
    (0.50, 1.66),
    (0.53, 1.50),
    (0.66, 1.60),
    (0.86, 1.62),
    (1.02, 1.50),
    (1.08, 1.40),
    (1.14, 1.38),
    (1.28, 1.44),
    (1.40, 1.44),
    (1.50, 1.30),
    (1.66, 1.20),
]
TOP = [
    (TALL - 2.0, 1.04),
    (TALL - 1.9, 1.16),
    (TALL - 1.72, 1.16),
    (TALL - 1.62, 1.04),
    (TALL - 1.2, 1.12),
    (TALL - 0.74, 1.52),
    (TALL - 0.70, 1.60),
]


def turned(name, prof, A, flutes, mat, K=1):
    y = np.array([p[0] for p in prof])
    r = np.array([p[1] for p in prof])
    if K > 1:
        t = np.linspace(0, len(prof) - 1, (len(prof) - 1) * K + 1)
        r = np.interp(t, range(len(prof)), r)
        y = np.interp(t, range(len(prof)), y)
    q = np.linspace(0, 2 * np.pi, A + 1)
    QQ, YY = np.meshgrid(q, y)
    RR = np.repeat(r[:, None], A + 1, 1)
    if flutes:
        RR = RR * (
            1
            - 0.10
            * np.sqrt(np.abs(np.sin(QQ * flutes / 2)))
            * sm(1.75, 1.95, YY)
            * sm(TALL - 2.05, TALL - 2.3, YY)
        )
    P = np.stack([np.cos(QQ) * RR, YY, np.sin(QQ) * RR], -1).reshape(-1, 3)
    i = np.arange(len(y) * (A + 1)).reshape(len(y), A + 1)
    o = mesh(name, P, np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4), mat)
    L = np.concatenate([[0], np.cumsum(np.hypot(np.diff(y), np.diff(r)))]) / 1.0
    return o, np.stack([QQ / (2 * np.pi), np.repeat((L / L[-1])[:, None], A + 1, 1)], -1).reshape(-1, 2)


shaft = [(1.70 + (TALL - 2.0 - 1.70) * k / 6, 1.20 - 0.16 * (k / 6) ** 1.5) for k in range(7)]
fine, _ = turned("fine", PROFILE + shaft + TOP, 432, 20, MB, 6)


def topped(A):
    """What the game draws: a column and the slab it carries, side by side in one picture."""
    o, at = turned("column", PROFILE + shaft + TOP, A, 0, MB)
    V, F = shape(o)
    bpy.data.objects.remove(o)
    at = at * [1, 0.92]
    w, y0, y1 = 1.7, TALL - 0.7, TALL
    q = [(-w, -w), (w, -w), (w, w), (-w, w)]
    quads = [[(*q[k], y0), (*q[k], y1), (*q[(k + 1) % 4], y1), (*q[(k + 1) % 4], y0)] for k in range(4)] + [
        [(*p, y0) for p in q]
    ]
    for k, c in enumerate(quads):
        F = np.concatenate(
            [F, np.array([[0, 1, 2], [0, 2, 3]] if k < 4 else [[0, 1, 2], [0, 2, 3]]) + len(V)]
        )
        V = np.concatenate([V, [(x, y, z) for x, z, y in c]])
        at = np.concatenate(
            [at, [(k * 0.2 + u, v) for u, v in ((0.01, 0.94), (0.01, 0.995), (0.19, 0.995), (0.19, 0.94))]]
        )
    return mesh("column", V, F, MB), at


low, at = topped(20)
uv(low, at)


def box(name, x0, x1, y0, y1, z0, z1, mat, worn=0.05):
    v = [[x, y, z] for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]
    o = mesh(
        name,
        v,
        [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]],
        mat,
        False,
    )
    if worn:
        m = o.modifiers.new("b", "BEVEL")
        m.width = worn
        m.segments = 2
    return o


abacus = box("abacus", -1.7, 1.7, TALL - 0.7, TALL, -1.7, 1.7, MB)
SPOTS = [(x, z) for x in AT for z in AT if max(abs(x), abs(z)) > 22]
stand = [copy(o, (x, 0, z)) for x, z in SPOTS for o in (fine, abacus)]
for o in (fine, abacus, low):
    hide(o)


def turn(p, side):
    """From the far side to one of the four: 0 far, 1 right, 2 near, 3 left."""
    x, y, z = p
    return [(x, y, z), (-z, y, x), (-x, y, -z), (z, y, -x)][side]


def along(name, prof, L, side, mat, step=None):
    """A profile of (towards the middle, up) drawn along one side. Points of the picture come along with it."""
    prof = np.array(prof, float)
    arc = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(prof, axis=0).T))])
    xs = np.array([-L, L]) if step is None else np.arange(-L, L + step / 2, step)
    V = [turn((x, y, d_), side) for x in xs for d_, y in prof]
    n = len(prof)
    F = [
        [i * n + k, (i + 1) * n + k, (i + 1) * n + k + 1, i * n + k + 1]
        for i in range(len(xs) - 1)
        for k in range(n - 1)
    ]
    return mesh(name, V, F, mat, False), np.array([[(x + L) / (2 * L), s / arc[-1]] for x in xs for s in arc])


LINTEL = [
    (-RING - 1.4, TALL + 2.5),
    (-RING - 1.4, TALL + 0.02),
    (-RING + 1.4, TALL + 0.02),
    (-RING + 1.4, TALL + 1.0),
    (-RING + 1.55, TALL + 1.05),
    (-RING + 1.55, TALL + 1.9),
    (-RING + 1.9, TALL + 2.2),
    (-RING + 1.9, TALL + 2.5),
    (-RING - 1.4, TALL + 2.5),
]
WALLS = [
    (-WALL + 0.35, 0),
    (-WALL + 0.35, 1.4),
    (-WALL, 1.5),
    (-WALL, HIGH - 1.2),
    (-WALL + 0.35, HIGH - 1.0),
    (-WALL + 0.7, HIGH - 0.4),
    (-WALL + 0.7, HIGH),
    (-WALL - 0.8, HIGH),
]
lintels = [along(f"lintel{s}", LINTEL, RING + 1.4, s, MB) for s in range(4)]
walls = [along(f"wall{s}", WALLS, WALL, s, WL) for s in range(4)]


def deep_wall(side):
    """The same wall with its niches and flat pillars, for the light alone."""
    x = np.arange(-WALL, WALL + 0.01, 0.08)
    y = np.concatenate([np.arange(0, HIGH - 1.2, 0.08), [HIGH - 1.2]])
    X, Y = np.meshgrid(x, y)
    u = (X + 3.75) % 7.5 - 3.75
    v = (X) % 7.5 - 3.75
    d_ = np.where(Y < 1.4, 0.35, 0.0) + np.where((np.abs(u) < 0.8), 0.28, 0.0)
    arch = (
        (np.abs(v) < 1.7)
        & (Y > 1.9)
        & (Y < 5.6 + np.sqrt(np.clip(1.7**2 - v**2, 0, None)))
        & (np.abs(X) < 29)
    )
    rim = (
        (np.abs(v) < 2.05)
        & (Y > 1.55)
        & (Y < 5.6 + np.sqrt(np.clip(2.05**2 - v**2, 0, None)))
        & (np.abs(X) < 29)
    )
    curve = -0.9 * np.sqrt(np.clip(1 - (v / 1.75) ** 2, 0, 1))
    d_ = np.where(rim, 0.22, d_)
    d_ = np.where(arch, curve, d_)
    P = np.stack([X, Y, -WALL + d_], -1).reshape(-1, 3)
    P = np.array(turn(P.T, side)).T
    i = np.arange(X.size).reshape(X.shape)
    F = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4)
    return hide(mesh(f"deep{side}", P, F, WL, False))


CORNICE = WALLS[3:]
deeps = [(deep_wall(s), hide(along(f"cornice{s}", CORNICE, WALL, s, WL)[0])) for s in range(4)]

# --- what grows ----------------------------------------------------------------
cl = M("clay", 0.8)
c, _ = cl.tile("plaster", 3.0)
CL = cl.put(
    cl.mix(
        1.0,
        cl.mix(cl.noise(1.6, 7, 0.65), (0.42, 0.17, 0.085), (0.62, 0.30, 0.17)),
        cl.ramp(cl.noise(5, 6), (0.3, 0.75), (0.7, 1.1)),
        "MULTIPLY",
    )
)
lf = M("leafy", 0.45)
GR = lf.put(lf.mix(lf.attr()[0], (0.045, 0.115, 0.028), (0.20, 0.29, 0.075)))
cp = M("cypress", 0.9)
CP = cp.put(cp.mix(cp.noise(1.4, 6, 0.7), (0.022, 0.052, 0.022), (0.095, 0.150, 0.050)))


def pot(rad, h):
    y = np.array([0, 0.3, 0.6, 0.84, 0.86, 0.93, 1.0, 1.0, 0.88, 0.88])
    r = np.array([0.64, 0.86, 1.0, 0.95, 1.06, 1.1, 1.1, 0.97, 0.92, 0.0])
    A = 18
    q = np.linspace(0, 2 * np.pi, A, endpoint=False)
    P = np.stack(
        [np.outer(r, np.cos(q)) * rad, np.outer(y, np.ones(A)) * h, np.outer(r, np.sin(q)) * rad], -1
    ).reshape(-1, 3)
    K = len(y)
    i = np.arange(A * K).reshape(K, A)
    j = np.roll(i, -1, 1)
    return mesh("pot", P, np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4), CL)


def bush(seed, n, R, L, up_):
    r = np.random.default_rng(seed)
    V = []
    F = []
    C = []
    for i in range(n):
        d_ = r.normal(size=3)
        d_[1] = abs(d_[1]) * 0.9 + 0.05
        d_ /= np.linalg.norm(d_)
        p = d_ * R * r.uniform(0.5, 1.0) ** 0.5 * np.array([1, 1.15, 1])
        e = d_ + r.normal(size=3) * 0.55
        e /= np.linalg.norm(e)
        s = np.cross(e, [0, 1, 0])
        s /= np.linalg.norm(s) + 1e-6
        l = L * r.uniform(0.7, 1.25)
        w = l * 0.24
        droop = np.array([0, -0.3 * l, 0])
        s = s if np.dot(np.cross(e, s), d_ + [0, 0.6, 0]) > 0 else -s
        b_ = len(V)
        V += [
            p,
            p + e * l * 0.5 - s * w + droop * 0.2,
            p + e * l * 0.5 + s * w + droop * 0.2,
            p + e * l + droop,
        ]
        F += [[b_, b_ + 1, b_ + 3, b_ + 2]]
        C += [[r.uniform()] * 3 + [1]] * 4
    V = np.array(V) + [0, up_, 0]
    return mesh("bush", V, F, GR, True, np.array(C))


def tree(seed, H, R):
    r = np.random.default_rng(seed)
    A, K = 13, 15
    q = np.linspace(0, 2 * np.pi, A, endpoint=False)
    y = np.linspace(0, 1, K)
    QQ, YY = np.meshgrid(q, y)
    w = R * np.sin(np.pi * np.clip(YY * 0.93 + 0.06, 0, 1)) ** 0.55 * (1 - YY * 0.55)
    w = w * (0.80 + 0.45 * fb(np.cos(QQ) * 2.5 + 9 + seed, np.sin(QQ) * 2.5 + YY * 12 + 9, 4, seed))
    P = np.stack([np.cos(QQ) * w, YY * H, np.sin(QQ) * w], -1).reshape(-1, 3)
    i = np.arange(A * K).reshape(K, A)
    j = np.roll(i, -1, 1)
    return mesh("tree", P, np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4), CP)


def joined(name, *os_):
    bpy.ops.object.select_all(action="DESELECT")
    for o in os_:
        o.hide_render = False
        o.select_set(True)
    bpy.context.view_layer.objects.active = os_[0]
    bpy.ops.object.join()
    os_[0].name = name
    return os_[0]


plants = [
    joined("plant0", pot(1.25, 1.9), bush(1, 300, 1.75, 1.12, 2.05)),
    joined("plant1", pot(1.0, 1.5), bush(2, 220, 1.35, 1.15, 1.65)),
]
trees = [tree(3, 19, 2.1), tree(4, 16, 1.8)]
POTS = [
    (-13.4, -13.4, 0),
    (13.4, -13.4, 0),
    (13.4, 13.4, 0),
    (-13.4, 13.4, 0),
    (10.6, -13.8, 1),
    (-13.8, 10.6, 1),
    (13.8, 10.4, 1),
    (-10.8, -13.7, 1),
    (-20.6, -26.5, 0),
    (3.75, -27.5, 0),
    (18.75, -27.5, 1),
    (27.5, -3.75, 0),
    (27.5, 11.25, 1),
    (-27.5, 3.75, 1),
    (-27.5, -11.25, 0),
    (-3.75, 27.5, 0),
    (11.25, 27.5, 1),
]
TREES = [
    (turn((x, 0, -36.5 - (k % 2) * 2), s), k % 2)
    for s in range(4)
    for k, x in enumerate((-27, -19.5, -6, 2.5, 14, 24))
]
growing = [copy(plants[k], (x, 0, z)) for x, z, k in POTS] + [copy(trees[k], p) for p, k in TREES]
for o in plants + trees:
    hide(o)
# How far apart they stand on the curbs: lamps for the evening.
LAMPS = [
    turn((x, 0.22, -MOAT[k]), s)
    for s in range(4)
    for x, k in ((-7.5, 0), (7.5, 0), (-15.0, 3), (0.0, 3), (15.0, 3))
]
if HOUR == "noon":
    sun(KEY, 5.4, (1.0, 0.87, 0.68), 0.9)
    air((0.20, 0.38, 0.74), (0.72, 0.74, 0.74), 0.8)
else:
    # So low that the floor is in shade, and only the far columns and the tops still glow.
    sun((-0.88, 0.25, 0.40), 15.0, (1.0, 0.45, 0.17), 0.9)
    air((0.24, 0.30, 0.62), (0.80, 0.40, 0.32), 0.5)
    for x, y, z in LAMPS:
        lamp((x, y + 0.45, z), 130, (1.0, 0.50, 0.17), 0.18)

SPOTS_AT = [(x, 0, z) for x, z in SPOTS]
SIDES = (330, 180)
WALL_SHARE = 0.25 * SIDES[0] / sum(SIDES)  # rows of the picture for a wall and for a beam


def petals():
    """What the wind left on the floor, in the light that falls there."""
    r = np.random.default_rng(12)
    floor = np.load(f"{OUT}/{NAME}-light.npy").astype(np.float32)
    n = len(floor)
    V = []
    F = []
    C = []
    while len(V) < 190 * 5:
        x, z = r.uniform(-28, 28, 2)
        q = max(abs(x), abs(z))
        light = floor[int((z / PLAN + 0.5) * n), int((x / PLAN + 0.5) * n)]
        if MOAT[0] - 0.4 < q < MOAT[3] + 0.4 or light.mean() < 0.1:
            continue
        a = r.uniform(0, 2 * np.pi)
        s = r.uniform(0.11, 0.19)
        leaf = r.uniform() < 0.25
        ca, sa = np.cos(a) * s, np.sin(a) * s
        k = len(V)
        for u, v, y in (
            (-1, 0, 0.02),
            (-0.1, -(0.32 if leaf else 0.62), 0.05),
            (1, 0, 0.10),
            (-0.1, (0.32 if leaf else 0.62), 0.05),
            (0.75, 0, 0.04),
        ):
            V.append((x + u * ca - v * sa, y, z + u * sa + v * ca))
        F += [(k, k + 3, k + 4), (k, k + 4, k + 1), (k + 3, k + 2, k + 4), (k + 1, k + 4, k + 2)]
        col = np.array((0.30, 0.22, 0.05) if leaf else (0.78, 0.17, 0.20)) * r.uniform(0.75, 1.15)
        C += [light * col * f for f in (0.8, 1.0, 1.05, 1.0, 0.7)]
    for i in range(46):
        # Lily pads, a few together.
        if i % 4 == 0:
            t = r.uniform(-16, 16)
            side = r.integers(4)
        x, y, z = turn(
            (t + r.uniform(-1.3, 1.3), -0.09, -(MOAT[1] + MOAT[2]) / 2 + r.uniform(-0.75, 0.75)), side
        )
        s = r.uniform(0.24, 0.44)
        a = r.uniform(0, 6.28)
        k = len(V)
        col = np.array((0.12, 0.24, 0.07)) * r.uniform(0.8, 1.3)
        V.append((x, y, z))
        C.append(col * 1.5)
        for j in range(12):
            t_ = a + 0.25 + j / 11 * 5.8
            V.append((x + math.cos(t_) * s, y + 0.02, z + math.sin(t_) * s))
            C.append(col * 1.1)
        F += [(k, k + 1 + j, k + 2 + j) for j in range(11)]
    return V, F, ((0, 0, 0),), None, C


def lantern():
    """A small glass box with a flame's light in it, a dark foot and a dark lid."""
    V, F, C = [], [], []
    for r0, y0, r1, y1, col in (
        (0.24, 0.0, 0.24, 0.07, (0.03, 0.025, 0.02)),
        (0.19, 0.07, 0.21, 0.62, None),
        (0.27, 0.62, 0.05, 0.86, (0.05, 0.04, 0.03)),
    ):
        k = len(V)
        for r, y, glow in ((r0, y0, 1.0), (r1, y1, 0.55)):
            V += [(-r, y, -r), (r, y, -r), (r, y, r), (-r, y, r)]
            C += [col or tuple(glow * c for c in (2.5, 1.35, 0.42))] * 4
        F += [
            q
            for i in range(4)
            for q in ((k + i, k + i + 4, k + (i + 1) % 4 + 4), (k + i, k + (i + 1) % 4 + 4, k + (i + 1) % 4))
        ]
    return V, F, LAMPS, None, C


# --- pictures ------------------------------------------------------------------
if want("tile"):
    t = mesh(
        "tile", [[0, 0, 0], [BACK, 0, 0], [BACK, 0, BACK], [0, 0, BACK]], [[0, 3, 2, 1]], floor_stuff(), False
    )
    uv(t, [[0, 1], [1, 1], [1, 0], [0, 0]])
    n = 2048
    p = bake(t, n, n, "DIFFUSE", 4, {"COLOR"})
    p = p.reshape(n // 2, 2, n // 2, 2, 3).mean((1, 3))
    save(srgb(p), f"{OUT}/court-tile.webp", 86)
    t.location = (0, 0, -50)
if want("light"):
    n = 2048
    V, _ = shape(FLOOR)
    uv(FLOOR, np.stack([V[:, 0] / PLAN + 0.5, 0.5 - V[:, 2] / PLAN], 1))
    p = once(
        f"{OUT}/{NAME}-light.npy",
        lambda: bake(FLOOR, n, n, "DIFFUSE", SAMP, {"DIRECT", "INDIRECT"}).astype(np.float16),
    ).astype(np.float32)
    # Nobody sees under a column until it is out of the way. Then its shadow begins there.
    g = (np.arange(n) + 0.5) / n * PLAN - PLAN / 2
    X, Z = np.meshgrid(g, g)
    far = np.maximum(abs(X), abs(Z))
    bad = (far > MOAT[1] - 0.1) & (far < MOAT[2] + 0.1)
    for x, z, r in (
        [(x, z, 1.75) for x, z in SPOTS]
        + [(x, z, 1.4) for x, z, k in POTS]
        + [(p[0], p[2], 1.0) for p, k in TREES]
    ):
        bad |= (X - x) ** 2 + (Z - z) ** 2 < r * r
    bad |= abs(far - WALL) < 1.0
    small = quiet(p, 1, 2)
    mask = (~bad & (small.mean(-1) < 0.75)).astype(float)[..., None]
    keep = ~bad[..., None]
    q = small
    small = small * mask
    for _ in range(90):
        s = sum(np.roll(small, m, (0, 1)) for m in ((3, 0), (-3, 0), (0, 3), (0, -3)))
        k = sum(np.roll(mask, m, (0, 1)) for m in ((3, 0), (-3, 0), (0, 3), (0, -3)))
        small = np.where(keep, small, s / np.maximum(k, 1e-6))
        mask = np.where(keep, mask, np.minimum(k, 1))
    small = np.where(keep, q, small)
    print("brightest", np.percentile(small, 99.5))
    save(squeeze(small.reshape(n // 2, 2, n // 2, 2, 3).mean((1, 3)), 2.5), f"{OUT}/{NAME}-light.webp", 88)
if want("column"):
    # One that stands free, in the middle of a side.
    for o in stand:
        if abs(o.location.x) < 1 and o.location.y > 20:
            o.hide_render = True
    low.location = (0, 22.5, 0)
    top = copy(abacus, (0, 0, -22.5))
    f1 = copy(fine, (0, 0, -22.5))
    f1.data = f1.data.copy()
    f1 = joined("whole", f1, top)
    p = bake(low, 512, 1024, "COMBINED", SAMP, None, f1, 0.3)
    p = quiet(p, 1, 1)
    save(squeeze(p, 2.5), f"{OUT}/{NAME}-column.webp", 88)
    f1.hide_render = True
    low.hide_render = True
    low.location = (0, 0, 0)
    for o in stand:
        o.hide_render = False
if want("sides"):
    W_ = 2048
    A_, B_ = SIDES
    rows = []
    for s in range(4):
        w_, wa = walls[s]
        l_, la = lintels[s]
        uv(w_, wa)
        uv(l_, la)
        deep = deeps[s]
        w_.hide_render = True
        h_ = joined(f"whole{s}", *deep)
        h_.hide_render = True
        p = bake(w_, W_, A_, "COMBINED", SAMP, None, h_, 1.2)
        h_.hide_render = True
        w_.hide_render = True
        q = bake(l_, W_, B_, "COMBINED", SAMP)
        w_.hide_render = False
        rows += [quiet(p, 1, 1), quiet(q, 1, 1)]
    save(squeeze(np.concatenate(rows), 2.5), f"{OUT}/{NAME}-sides.webp", 86)
if want("around"):
    cam = bpy.data.cameras.new("c")
    co = bpy.data.objects.new("c", cam)
    sc.collection.objects.link(co)
    sc.camera = co
    cam.type = "PANO"
    cam.panorama_type = "EQUIRECTANGULAR"
    co.matrix_world = Matrix.Translation((0, 0, 3)) @ Matrix.Rotation(math.pi / 2, 4, "X")
    sc.render.resolution_x, sc.render.resolution_y = 512, 256
    cy.samples = SAMP
    cy.use_denoising = True
    FLOOR.data.materials[0] = MB
    sc.render.image_settings.file_format = "OPEN_EXR"
    sc.render.filepath = f"{OUT}/around.exr"
    bpy.ops.render.render(write_still=True)
    im = bpy.data.images.load(f"{OUT}/around.exr")
    im.colorspace_settings.name = "Non-Color"
    q = np.empty(512 * 256 * 4, np.float32)
    im.pixels.foreach_get(q)
    q = q.reshape(256, 512, 4)[::-1, :, :3]
    q = q.reshape(128, 2, 256, 2, 3).mean((1, 3))
    save(srgb(q * 0.25), f"{OUT}/{NAME}-around.webp", 92)
    FLOOR.data.materials[0] = white.m

# --- shapes ----------------------------------------------------------------------
if want("shapes"):
    out = Shapes()
    V, F = shape(FLOOR)
    in_ = np.abs(V[F]).max((1, 2)) < a + 0.001
    out.put("floor", *only(V, F[in_]))
    out.put("ground", *only(V, F[~in_]))
    out.put("water", *shape(ring_floor("water", [(b, -0.12), (c_, -0.12)], white.m)))
    out.put("column", *shape(low), SPOTS_AT, np.c_[at[:, 0], 1 - at[:, 1]])
    for s in range(4):
        # Wall and beam of one side share a picture, one above the other.
        parts = [
            (walls[s], 2 * s * 0.125, WALL_SHARE),
            (lintels[s], 2 * s * 0.125 + WALL_SHARE, 0.25 - WALL_SHARE),
        ]
        for name, ((o, two), top, tall) in zip(("wall", "beam"), parts):
            V, F = shape(o)
            middle = (V.min(0) + V.max(0)) / 2 * [1, 0, 1]
            out.put(
                f"sides-{name}{s}", V - middle, F, [middle], np.c_[two[:, 0], top + (1 - two[:, 1]) * tall]
            )
    for i, o in enumerate(plants):
        for q in growing:
            q.hide_render = True
        o.location = (0, 0, 0)
        out.put(
            f"points-plant{i}",
            *shape(o),
            [(x, 0, z) for x, z, k in POTS if k == i],
            light=bake_points(o, SAMP),
        )
        o.hide_render = True
    for i, o in enumerate(trees):
        o.location = (0, 0, 0)
        out.put(f"points-tree{i}", *shape(o), [p for p, k in TREES if k == i], light=bake_points(o, SAMP))
        o.hide_render = True
    out.put("points-petals", *petals())
    if HOUR == "evening":
        out.put("points-lantern", *lantern())
    out.save(f"{OUT}/{NAME}.glb")
