# Half buried ruins, late afternoon.
def dune(x, z):
    o = off(x, z); big = (fb(x*.035, z*.035, 3, 1)-.45)*7*sm(3, 26, o)
    wx = x+3*fb(x*.09, z*.09, 3, 7); wz = z+5*fb(x*.05+9, z*.05, 3, 8)
    ph = (wz*.92+wx*.38)*4.4+2.2*fb(x*.22, z*.22, 3, 9)*2; s = np.sin(ph); r = np.where(s > 0, s**.8, -np.abs(s)**1.5)
    rip = (.12+.10*fb(x*.12, z*.12, 2, 3))*r*sm(.0, 1.3, o)*(.35+.65*sm(.35, .6, fb(x*.1+4, z*.1, 3, 14)))
    near = -.12+.30*np.exp(-o*.8)*(fb(x*.4, z*.4, 3, 5))      # sand banked up against the floor
    return near+big+rip+.05*fb(x*1.3, z*1.3, 4, 11)
m = M('sand', .92); c, n = m.tile('pebbly', 7.); c2, _ = m.tile('mud', 11., turn=.6)
f = m.noise(.10, 5); col = m.ramp(m.noise(.5, 8, .6), (.25, (.50, .315, .165)), (.75, (.69, .48, .285)))
lu = m.ramp(m.lum(c), (.2, .72), (.62, 1.12)); col = m.mix(1., col, lu, 'MULTIPLY')
SAND = m.put(col, height=m.math('ADD', m.noise(42, 3), m.math('MULTIPLY', m.lum(c), .9)), dist=.02)
grid('dunes', -34, 48, -52, 30, .07, dune, SAND)
def sandstone(name, tint=(1., .80, .58), dust=.62):
    m = M(name, .86).own(); c, n = m.tile('cliff', 5.); c2, _ = m.tile('plaster', 6.); col = m.mix(.55, c, c2); col = m.mix(1., m.hsv(col, sa=.72, v=1.25), tint, 'MULTIPLY')
    st = m.noise(1.1, 9, .62, .6, (1, 1, 4.5)); col = m.mix(1., col, m.ramp(st, (.3, .62), (.6, 1.08)), 'MULTIPLY')
    col = m.mix(m.ramp(m.math('ADD', m.math('MULTIPLY', m.up(), .8), m.math('MULTIPLY', m.noise(2.2, 6), .5)), (dust, 0.), (dust+.25, 1.)), col, (.64, .44, .26))
    pit = m.ramp(m.noise(7, 8, .7), (.32, 0.), (.5, 1.)); return m.put(col, height=m.math('ADD', m.math('MULTIPLY', st, 1.6), m.math('ADD', m.math('MULTIPLY', pit, .5), m.math('MULTIPLY', m.lum(c), 1.4))), dist=.09)
ST = sandstone('stone')
H = lambda x, z: float(dune(np.array([x*1.]), np.array([z*1.]))[0])
cols = [drum(f'col{i}', i+3, 1.75, h, ST) for i, h in enumerate((11., 7.5, 15., 4.2))]
for i, (x, z, k) in enumerate([(-7.5, -11, 2), (2.2, -13.5, 0), (11.9, -16, 2), (21.6, -18.5, 1), (31, -21, 2), (27.5, -6.5, 3), (-13.5, 3, 3)]): copy(cols[k], (x, H(x, z)-1.0, z), (0, 0, i*1.3))
b1 = [hewn(f'b{i}', i+20, *s, ST) for i, s in enumerate([(5.2, 2.2, 2.6), (3.2, 2.0, 2.4), (2.2, 1.6, 1.9), (7.4, 1.5, 3.2)])]
for x, z, k, dy, r in [(-7.6, -11, 3, 13.2, .2), (24.5, 2.5, 0, .35, .5), (28.6, 5.6, 1, .2, 1.9), (23.6, 9.4, 2, .1, .9), (-8.2, 8.5, 1, .2, 2.5), (-11.5, 12.6, 0, 0., .3), (-5.2, 13.2, 2, -.1, 1.2), (5.5, -5.6, 1, .25, .35), (9.6, -8.2, 2, .1, 1.7), (15.5, -7, 0, .1, 2.8), (21.5, 17.2, 1, -.2, .8), (-3, -6.5, 2, .2, .5), (1.8, 18.3, 2, -.35, .2), (29.5, -13, 0, .2, .7), (35, -3, 3, -.2, 1.1)]:
    copy(b1[k], (x, (H(x, z) if dy < 5 else 0)+dy, z), (rng.uniform(-.16, .16), rng.uniform(-.16, .16), r))
# a fallen shaft
f = copy(cols[2], (31.5, H(27, 12)+1.0, 12.5), (0, math.radians(-88), .55))
B = [boulder(f'peb{i}', i+50, ST, 4) for i in range(5)]
for i in range(520):
    x, z = rng.uniform(-28, 42), rng.uniform(-40, 27); o = float(off(x, z))
    if o < .7: continue
    s = .05+.30*rng.random()**4; copy(B[i % 5], (x, H(x, z)+s*.1, z), tuple(rng.uniform(0, 6, 3)), s)
# dry grass in tufts
g = M('grass', .7, Subsurface_Weight=.0); GR = g.put(g.ramp(g.noise(.8, 3), (.3, (.33, .22, .08)), (.7, (.56, .42, .19))))
tf = [tuft(i, 90, 1.5, GR) for i in range(4)]
for i in range(130):
    x, z = rng.uniform(-24, 38), rng.uniform(-30, 22)
    if off(x, z) < 1. or vn(np.array([x*.13]), np.array([z*.13]), 77)[0] < .55: continue
    copy(tf[i % 4], (x, H(x, z), z), (0, 0, rng.uniform(0, 6)), rng.uniform(.5, 1.2))
sun((-.62, .46, .42), 5.2, (1., .80, .56), .7); air((.24, .40, .72), (.75, .62, .48), .55); EXPOSURE = .05
