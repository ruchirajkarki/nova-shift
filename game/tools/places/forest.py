"""The old forest behind the rooms of the Flat: morning sun through the crowns, or mist."""

from things import *

OUT, HOUR = sys.argv[1], sys.argv[2]
SIZE, SAMP = int(sys.argv[3]), int(sys.argv[4])
EYE = 9.0  # how high above the ground the middle of the picture is


def ground(x, z):
    hills = (fb(x * 0.03, z * 0.03, 4, 2) - 0.45) * 11 * sm(20, -60, z)
    return (
        hills + (fb(x * 0.35, z * 0.35, 4, 4) - 0.5) * 0.9 + (fb(x * 1.7, z * 1.7, 4, 6) - 0.5) * 0.16 - EYE
    )


def moss_at(x, z, y=None):
    k = sm(0.38, 0.56, fb(x * 0.16, z * 0.16, 4, 30))
    return np.stack([k, k, k, k * 0 + 1], -1)


H = lambda x, z: float(ground(np.array([x * 1.0]), np.array([z * 1.0]))[0])
MOSSY = lambda x, z: float(moss_at(np.array([x * 1.0]), np.array([z * 1.0]))[0, 0])


def moss(m):
    f = m.math(
        "ADD", m.math("MULTIPLY", m.noise(3.0, 8, 0.7), 0.7), m.math("MULTIPLY", m.noise(26, 4, 0.7), 0.3)
    )
    return m.ramp(
        f, (0.30, (0.012, 0.022, 0.004)), (0.52, (0.055, 0.078, 0.014)), (0.76, (0.165, 0.175, 0.038))
    )


m = M("earth", 0.8)
c, _ = m.tile("forest", 6.0)
c2, _ = m.tile("pebbly", 9.0, turn=0.8)
col = m.mix(m.attr()[0], m.hsv(m.mix(0.35, c, c2), v=0.42, sa=0.95), moss(m))
EARTH = m.put(col, height=m.math("ADD", m.math("MULTIPLY", m.noise(20, 5, 0.8), 0.9), m.lum(c)), dist=0.12)
grid("near", -75, 75, -50, 94, 0.2, ground, EARTH, moss_at)
grid("far", -260, 260, -420, -49, 1.2, ground, EARTH, moss_at)


def mossy(name, tile, across, tint, line):
    m = M(name, 0.8).own()
    c, _ = m.tile(tile, across)
    up = m.math("ADD", m.math("MULTIPLY", m.up(), 0.75), m.math("MULTIPLY", m.noise(1.6, 7, 0.65), 0.7))
    col = m.mix(m.ramp(up, (line, 0.0), (line + 0.16, 1.0)), m.mix(1.0, c, tint, "MULTIPLY"), moss(m))
    rough = m.math("ADD", m.math("MULTIPLY", m.lum(c), 1.6), m.math("MULTIPLY", m.noise(18, 5, 0.8), 0.8))
    return m.put(col, height=rough, dist=0.12)


ROCK = mossy("rock", "cliff", 6.0, (0.42, 0.43, 0.42), 0.50)
BARK = mossy("bark", "bark", 3.4, (0.62, 0.52, 0.44), 0.74)
rocks = [boulder(f"r{i}", i + 5, ROCK, 6, 0.7) for i in range(4)]
for x, z, s, k in (
    (-19, -4, 3.4, 0),
    (-26, -13, 4.6, 1),
    (13, -9, 2.6, 2),
    (23, -15, 4.4, 3),
    (31, 2, 3.6, 1),
    (-8, 14, 2.0, 2),
    (17, 24, 2.4, 0),
    (-24, 32, 2.6, 3),
    (3, -20, 3.0, 0),
    (-40, -24, 5.0, 2),
    (44, -30, 6.0, 1),
    (6, 48, 1.6, 3),
):
    copy(rocks[k], (x, H(x, z) + s * 0.12, z), tuple(rng.uniform(0, 6, 3)), (s * 1.15, s, s * 0.78))


def trunk(name, rad, h, seed, flare=1.0):
    A, K = 220, 170
    a = np.linspace(0, 2 * np.pi, A, endpoint=False)
    y = np.linspace(0, 1, K) ** 1.5 * h
    AA, YY = np.meshgrid(a, y)
    root = np.maximum(0, np.cos(AA * 5 + seed + 0.8 * np.sin(AA * 2))) ** 2
    R = (
        rad
        * (1 + np.exp(-YY / (1.6 * rad)) * flare * (0.35 + 1.0 * root))
        * (1 + 0.05 * np.sin(AA * 3 + YY * 0.3))
    )
    fur = np.abs(fb(AA * rad * 3.2, YY * 0.55, 5, seed) - 0.5) * 2
    R = R - rad * 0.17 * (1 - np.clip(fur * 3, 0, 1)) + rad * 0.10 * (fb(AA * 2, YY * 0.4, 4, seed + 3) - 0.5)
    R = R * (1 - 0.35 * YY / h)
    P = np.stack([np.cos(AA) * R, YY, np.sin(AA) * R], -1).reshape(-1, 3)
    i = np.arange(A * K).reshape(K, A)
    j = np.roll(i, -1, 1)
    return hide(mesh(name, P, np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4), BARK))


trunks = [
    trunk("t0", 3.0, 170, 1),
    trunk("t1", 2.0, 170, 2),
    trunk("t2", 1.3, 170, 3),
    trunk("log", 1.7, 34, 4, 0.0),
]
for x, z, k in (
    (-31, -10, 0),
    (-19, -30, 1),
    (27, -18, 0),
    (37, 4, 1),
    (14, -42, 1),
    (-5, -55, 0),
    (-44, -28, 1),
    (48, -40, 0),
):
    copy(
        trunks[k],
        (x, H(x, z) - 0.8, z),
        (rng.uniform(-0.03, 0.03), rng.uniform(-0.03, 0.03), rng.uniform(0, 6)),
    )
for i in range(120):
    x, z = rng.uniform(-190, 190), rng.uniform(-330, -62)
    copy(
        trunks[int(rng.integers(3))],
        (x, H(x, z) - 0.8, z),
        (rng.uniform(-0.04, 0.04), rng.uniform(-0.04, 0.04), rng.uniform(0, 6)),
    )
copy(trunks[3], (4, H(14, -14) + 1.2, -15), (math.radians(4), math.radians(87), math.radians(14)))


def thin(m):
    """Light comes through a thin leaf."""
    n, l = m.node_tree.nodes, m.node_tree.links
    t, a, b = n.new("ShaderNodeBsdfTranslucent"), n.new("ShaderNodeMixShader"), n["Principled BSDF"]
    a.inputs[0].default_value = 0.38
    l.new(b.inputs["Base Color"].links[0].from_socket, t.inputs[0])
    l.new(b.outputs[0], a.inputs[1])
    l.new(t.outputs[0], a.inputs[2])
    l.new(a.outputs[0], n["Material Output"].inputs[0])
    return m


g = M("green", 0.5)
shade = g.mix(g.oi.outputs["Random"], (0.018, 0.045, 0.010), (0.050, 0.085, 0.016))
GREEN = thin(g.put(g.mix(g.noise(1.4, 3), shade, (0.105, 0.125, 0.028))))
ferns = [fern(i, GREEN, 8 + i, 3.4) for i in range(3)]
for i in range(260):
    x, z = rng.uniform(-62, 62), rng.uniform(-70, 66)
    if MOSSY(x, z) > 0.35 and not (abs(x) < 16 and z > 20):
        copy(ferns[i % 3], (x, H(x, z) - 0.05, z), (0, 0, rng.uniform(0, 6)), rng.uniform(2.0, 3.8))
tufts = [tuft(i, 60, 0.60, GREEN, 0.014, 0.9) for i in range(4)]
for i in range(15000):
    x, z = rng.uniform(-60, 60), rng.uniform(-50, 88)
    if MOSSY(x, z) > rng.random() * 0.9:
        copy(tufts[i % 4], (x, H(x, z) - 0.03, z), (0, 0, rng.uniform(0, 6)), rng.uniform(0.5, 1.3))


def dead(a, b):
    m = M("dead", 0.62)
    return thin(m.put(m.mix(m.oi.outputs["Random"], a, b)))


DEAD = [
    ((0.10, 0.040, 0.014), (0.22, 0.095, 0.030)),
    ((0.20, 0.11, 0.025), (0.36, 0.20, 0.045)),
    ((0.06, 0.032, 0.016), (0.14, 0.072, 0.034)),
]
leaves = [leaf(f"l{i}", dead(*c), 1.0, 0.55 + 0.1 * i, 0.5 + 0.3 * i, i) for i, c in enumerate(DEAD)]
for i in range(16000):
    x, z = rng.uniform(-60, 60), rng.uniform(-40, 92)
    copy(
        leaves[i % 3],
        (x, H(x, z) + 0.05, z),
        (rng.uniform(-0.5, 0.5), rng.uniform(-0.5, 0.5), rng.uniform(0, 6)),
        rng.uniform(0.25, 0.7),
    )

# Crowns far overhead: only there to break the sun up.
SUN = np.array([0.42, 0.72, -0.34])
SUN /= np.linalg.norm(SUN)
V, F = [], []
for i in range(9000):
    q = np.array([rng.uniform(-120, 120), 0, rng.uniform(-220, 110)])
    if fb(np.array([q[0] * 0.07]), np.array([q[2] * 0.07]), 3, 60)[0] < 0.47:
        continue
    p = q + SUN * 95
    a = rng.normal(size=3)
    a -= SUN * (a @ SUN)
    a /= np.linalg.norm(a)
    b = np.cross(SUN, a)
    s = rng.uniform(1.0, 3.0)
    k = len(V)
    V += [p + a * s, p + b * s * 0.7, p - a * s, p - b * s * 0.7]
    F.append([k, k + 1, k + 2, k + 3])
crown = mesh("crown", V, F, M("crown", 0.8).put(), False)
crown.visible_camera = crown.visible_glossy = crown.visible_diffuse = False


def haze(thick, colour):
    """Air that the light can be seen in."""
    m = bpy.data.materials.new("haze")
    m.use_nodes = True
    n = m.node_tree.nodes
    n.clear()
    v, o = n.new("ShaderNodeVolumePrincipled"), n.new("ShaderNodeOutputMaterial")
    v.inputs["Color"].default_value = (*colour, 1)
    v.inputs["Density"].default_value = thick
    v.inputs["Anisotropy"].default_value = 0.45
    m.node_tree.links.new(v.outputs[0], o.inputs["Volume"])
    q = [[x, y, z] for x in (-300, 300) for y in (-60, 75) for z in (-420, 60)]
    mesh(
        "haze",
        q,
        [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]],
        m,
        False,
    )


if HOUR == "morning":
    haze(0.0026, (0.92, 0.90, 0.72))
    sun(SUN, 14.0, (1.0, 0.86, 0.60), 0.7)
    air((0.36, 0.47, 0.46), (0.16, 0.20, 0.13), 0.7)
    photo(f"{OUT}/forest", SIZE, SAMP, -0.35, 1.3)
else:
    haze(0.012, (0.80, 0.88, 0.92))
    sun(SUN, 3.0, (0.72, 0.85, 1.0), 6.0)
    air((0.42, 0.54, 0.62), (0.22, 0.30, 0.32), 0.8)
    photo(f"{OUT}/forest-mist", SIZE, SAMP, -0.2, 1.3)
