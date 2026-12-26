"""Half buried ruins in the desert, behind the rooms of the Line: late sun, or dusk with lamps."""

from things import *

OUT, HOUR = sys.argv[1], sys.argv[2]
SIZE, SAMP = int(sys.argv[3]), int(sys.argv[4])
EYE = 6.0  # how high above the sand the line runs


def dune(x, z):
    far = sm(-10, -160, z)
    big = (fb(x * 0.012 + 3, z * 0.016, 3, 1) - 0.45) * (5 + 34 * far)
    wx = x + 3 * fb(x * 0.09, z * 0.09, 3, 7)
    wz = z + 5 * fb(x * 0.05 + 9, z * 0.05, 3, 8)
    s = np.sin((wz * 0.92 + wx * 0.38) * 3.1 + 4.4 * fb(x * 0.22, z * 0.22, 3, 9))
    ripple = np.where(s > 0, np.abs(s) ** 0.8, -np.abs(s) ** 1.5) * (
        0.10 + 0.10 * fb(x * 0.12, z * 0.12, 2, 3)
    )
    return big + ripple * (1 - 0.7 * far) + 0.05 * fb(x * 1.3, z * 1.3, 4, 11) - EYE - 0.5


m = M("sand", 0.92)
c, _ = m.tile("pebbly", 7.0)
col = m.ramp(m.noise(0.5, 8, 0.6), (0.25, (0.50, 0.30, 0.15)), (0.75, (0.69, 0.46, 0.26)))
col = m.mix(1.0, col, m.ramp(m.lum(c), (0.2, 0.72), (0.62, 1.12)), "MULTIPLY")
SAND = m.put(col, height=m.math("ADD", m.noise(42, 3), m.math("MULTIPLY", m.lum(c), 0.9)), dist=0.02)
grid("near", -70, 70, -60, 96, 0.16, dune, SAND)
grid("far", -420, 420, -900, -58, 1.6, dune, SAND)


def sandstone():
    m = M("stone", 0.86).own()
    c, _ = m.tile("cliff", 5.0)
    c2, _ = m.tile("plaster", 6.0)
    col = m.mix(1.0, m.hsv(m.mix(0.55, c, c2), sa=0.72, v=1.25), (1.0, 0.80, 0.58), "MULTIPLY")
    beds = m.noise(1.1, 9, 0.62, 0.6, (1, 1, 4.5))
    col = m.mix(1.0, col, m.ramp(beds, (0.3, 0.62), (0.6, 1.08)), "MULTIPLY")
    pit = m.ramp(m.noise(7, 8, 0.7), (0.32, 0.0), (0.5, 1.0))
    rough = m.math(
        "ADD",
        m.math("MULTIPLY", beds, 1.6),
        m.math("ADD", m.math("MULTIPLY", pit, 0.5), m.math("MULTIPLY", m.lum(c), 1.4)),
    )
    return m.put(col, height=rough, dist=0.09)


ST = sandstone()
H = lambda x, z: float(dune(np.array([x * 1.0]), np.array([z * 1.0]))[0])

# A temple front that still carries some of its beams, and a second row far behind it.
shafts = [drum(f"col{i}", i + 3, 2.3, h, ST, broken=i > 1) for i, h in enumerate((25.0, 25.0, 17.0, 9.0))]
heads = [hewn(f"head{i}", i + 40, 6.4, 1.9, 6.4, ST) for i in range(3)]
beams = [hewn(f"beam{i}", i + 20, 11.2, 3.2, 5.0, ST) for i in range(3)]
ROW = [(-38.5, 1), (-27.5, 0), (-16.5, 1), (-5.5, 2), (5.5, 3), (16.5, 0), (27.5, 1), (38.5, 0)]
for x, k in ROW:
    copy(shafts[k], (x, -EYE - 2.0, -24), (0, 0, x))
    if k < 2:
        copy(heads[k], (x, -EYE + 23.7, -24), (0, 0, x * 0.03))
for x, k in ((-33, 0), (-22, 1), (22, 2), (33, 0)):
    copy(beams[k], (x, -EYE + 26.1, -24), (0, 0, 0.02 * (k - 1)))
for i, x in enumerate((-52, -36, -20, 24, 41, 60)):
    copy(shafts[(0, 2, 1, 3, 0, 2)[i]], (x, H(x, -78) - 3.0, -78), (0, 0, i * 1.7))

# What fell down.
blocks = [
    hewn(f"b{i}", i + 20, *s, ST)
    for i, s in enumerate([(5.2, 2.6, 3.4), (3.2, 2.0, 2.4), (2.2, 1.6, 1.9), (8.4, 2.4, 3.8)])
]
for x, z, k, r in (
    (-9, -17, 3, 0.3),
    (2, -19, 0, 1.2),
    (9, -15, 1, 0.4),
    (12, -21, 2, 2.0),
    (-1, -11, 2, 0.8),
    (-24, -8, 0, 0.5),
    (-31, 4, 1, 1.4),
    (25, -6, 3, 2.7),
    (33, 6, 0, 0.9),
    (20, 18, 2, 0.2),
    (-17, 22, 1, 2.2),
    (-40, -14, 2, 1.0),
    (15, -34, 3, 1.9),
    (-14, -40, 0, 0.7),
    (7, 40, 2, 1.1),
):
    copy(blocks[k], (x, H(x, z) + 0.25, z), (rng.uniform(-0.2, 0.2), rng.uniform(-0.2, 0.2), r))
copy(shafts[2], (-3.0, H(3, -12) + 1.2, -13), (0, math.radians(86), 0.25))
stones = [boulder(f"peb{i}", i + 50, ST, 4) for i in range(5)]
for i in range(700):
    x, z = rng.uniform(-60, 60), rng.uniform(-60, 80)
    s = 0.06 + 0.42 * rng.random() ** 4
    copy(stones[i % 5], (x, H(x, z) + s * 0.1, z), tuple(rng.uniform(0, 6, 3)), s)
g = M("grass", 0.7)
GR = g.put(g.ramp(g.noise(0.8, 3), (0.3, (0.33, 0.22, 0.08)), (0.7, (0.56, 0.42, 0.19))))
tufts = [tuft(i, 90, 1.7, GR) for i in range(4)]
for i in range(260):
    x, z = rng.uniform(-60, 60), rng.uniform(-50, 70)
    if vn(np.array([x * 0.13]), np.array([z * 0.13]), 77)[0] > 0.5:
        copy(tufts[i % 4], (x, H(x, z), z), (0, 0, rng.uniform(0, 6)), rng.uniform(0.6, 1.5))

if HOUR == "late":
    sun((-0.80, 0.27, -0.22), 9.0, (1.0, 0.58, 0.28), 0.7)
    air((0.16, 0.24, 0.46), (0.95, 0.50, 0.24), 0.55)
    photo(f"{OUT}/desert", SIZE, SAMP, -0.1)
else:
    sun((0.55, 0.42, -0.50), 0.32, (0.62, 0.74, 1.0), 0.7)
    air((0.012, 0.022, 0.065), (0.16, 0.10, 0.17), 0.8)
    for x, z in ((-22, -20), (-11, -14), (11, -17), (22, -20), (0, -32), (-34, -4), (32, -2)):
        lamp((x, H(x, z) + 1.0, z), 900, (1.0, 0.50, 0.17), 0.25)
    photo(f"{OUT}/desert-dusk", SIZE, SAMP, 0.5)
