# The floor of an old wood after rain: moss, ferns and leaves, with sun coming down through the crowns.
def floor_(x, z):
    o = off(x, z); return -.10+(fb(x*.06, z*.06, 4, 2)-.42)*6.5*sm(1.5, 16, o)+(fb(x*.35, z*.35, 4, 4)-.5)*.9*sm(.2, 3, o)+(fb(x*1.7, z*1.7, 4, 6)-.5)*.16
def paint(x, z, y):
    k = fb(x*.16, z*.16, 4, 30); m = sm(.40, .58, k)*sm(-.2, 1.0, off(x, z)+.6*fb(x*.8, z*.8, 3, 8)); return np.stack([m, m, m, m*0+1], -1)
m = M('earth', .8); c, n = m.tile('forest', 6.); c2, _ = m.tile('pebbly', 9., turn=.8); base = m.hsv(m.mix(.35, c, c2), v=.42, sa=.95)
MOSS = lambda m, sc=1.: m.ramp(m.math('ADD', m.math('MULTIPLY', m.noise(3.*sc, 8, .7), .7), m.math('MULTIPLY', m.noise(26*sc, 4, .7), .3)), (.30, (.012, .022, .004)), (.52, (.055, .078, .014)), (.76, (.165, .175, .038)))
col = m.mix(m.attr()[0], base, MOSS(m)); EARTH = m.put(col, height=m.math('ADD', m.math('MULTIPLY', m.noise(20, 5, .8), .9), m.lum(c)), dist=.12)
grid('floor', -30, 46, -50, 28, .075, floor_, EARTH, paint); H = lambda x, z: float(floor_(np.array([x*1.]), np.array([z*1.]))[0])
MO = lambda x, z: float(paint(np.array([x*1.]), np.array([z*1.]), None)[0, 0])
def mossy(name, tile, across, tint, line):
    m = M(name, .8).own(); c, n = m.tile(tile, across); col = m.mix(1., c, tint, 'MULTIPLY'); f = m.math('ADD', m.math('MULTIPLY', m.up(), .75), m.math('MULTIPLY', m.noise(1.6, 7, .65), .7)); k = m.ramp(f, (line, 0.), (line+.16, 1.))
    return m.put(m.mix(k, col, MOSS(m)), height=m.math('ADD', m.math('MULTIPLY', m.lum(c), 1.6), m.math('MULTIPLY', m.noise(18, 5, .8), .8)), dist=.12)
RK = mossy('rock', 'river', 14., (.55, .56, .55), .46); RK2 = mossy('rock2', 'cliff', 6., (.42, .43, .42), .50); BK = mossy('bark', 'bark', 3.4, (.62, .52, .44), .74)
R_ = [boulder(f'r{i}', i+5, RK2, 6, .7) for i in range(4)]
for x, z, s, k in [(-7.5, -4.5, 2.6, 0), (-11, -9, 3.6, 1), (3.5, -8.4, 1.9, 2), (8.6, -12.5, 3.2, 3), (24.8, -5.5, 2.8, 1), (30, 3, 3.4, 0), (24.0, 8.2, 1.7, 2), (-6.6, 9.8, 1.6, 3), (-11.5, 4.5, 2.4, 2), (6, 18.8, 1.5, 0), (25.5, 15.2, 2.0, 3), (17, -13, 1.6, 2), (36, -8, 4., 3)]:
    copy(R_[k], (x, H(x, z)+s*.12, z), (rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.uniform(0, 6)), (s*1.15, s, s*.78))
def trunk(name, rad, h, seed, flare=1.):
    A, K = 260, 150; a = np.linspace(0, 2*np.pi, A, endpoint=False); y = np.linspace(0, 1, K)**1.5*h; AA, YY = np.meshgrid(a, y); fl = np.exp(-YY/(1.6*rad))*flare
    root = np.maximum(0, np.cos(AA*5+seed+.8*np.sin(AA*2)))**2; R = rad*(1+fl*(.35+1.0*root))*(1+.05*np.sin(AA*3+YY*.3))
    fur = np.abs(fb(AA*rad*3.2, YY*.55, 5, seed)-.5)*2; R = R-rad*.17*(1-np.clip(fur*3, 0, 1))+rad*.10*(fb(AA*2, YY*.4, 4, seed+3)-.5)
    P = np.stack([np.cos(AA)*R, YY, np.sin(AA)*R], -1).reshape(-1, 3); i = np.arange(A*K).reshape(K, A); j = np.roll(i, -1, 1); return hide(mesh(name, P, np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4), BK))
T_ = [trunk('t0', 2.3, 34, 1), trunk('t1', 1.6, 34, 2), trunk('log', 1.25, 26, 4, 0.)]
for x, z, k in [(-12.5, -15.5, 0), (4.5, -20, 1), (15.5, -22.5, 0), (28.5, -16.5, 1), (-3.5, -25, 1), (38, -20, 0)]: copy(T_[k], (x, H(x, z)-.8, z), (rng.uniform(-.05, .05), rng.uniform(-.05, .05), rng.uniform(0, 6)))
copy(T_[2], (21.5, 1.0, -9.8), (math.radians(4), math.radians(88), math.radians(24)))
# small green things
g = M('green', .5, Subsurface_Weight=.25, Subsurface_Scale=.05); g.b.inputs['Transmission Weight'].default_value = 0.
v = g.math('MULTIPLY', g.oi.outputs['Random'], 1.); GREEN = g.put(g.mix(g.noise(1.4, 3), g.mix(v, (.018, .045, .010), (.050, .085, .016)), (.105, .125, .028)))
def lit(m, col):    # light through a thin leaf
    n = m.node_tree.nodes; l = m.node_tree.links; o = n['Material Output']; t = n.new('ShaderNodeBsdfTranslucent'); a = n.new('ShaderNodeMixShader'); a.inputs[0].default_value = .38; b = n['Principled BSDF']
    s = b.inputs['Base Color'].links; 
    if s: l.new(s[0].from_socket, t.inputs[0])
    l.new(b.outputs[0], a.inputs[1]); l.new(t.outputs[0], a.inputs[2]); l.new(a.outputs[0], o.inputs[0])
lit(GREEN, None)
fe = [fern(i, GREEN, 8+i, 3.4) for i in range(3)]
for x, z, s in [(-5.2, -7.2, .9), (-15, -7, 1.2), (28, -9, 1.2), (33, 14, 1.3), (-13, 11.5, 1.1), (29, 17.5, 1.1), (15, -14.5, 1.1), (-9.6, .2, 1.2), (-13.5, -3.6, 1.4), (1.2, -11, 1.1), (6.2, -7.4, .8), (12.8, -9, 1.15), (22.6, -4.6, 1.), (27.4, -1.2, 1.3), (26.6, 6.2, 1.1), (22.6, 13.6, 1.0), (31, 9.5, 1.4), (-7.8, 14.2, 1.2), (-10, 8, 1.1), (10.5, 19.6, .9), (17.6, 18.2, 1.0), (33, -5, 1.3), (-16, -10, 1.6), (9.4, -17, 1.5), (22, -17, 1.4), (-6, -16, 1.4), (0, 18.2, .8)]:
    copy(fe[int(rng.integers(3))], (x, H(x, z)-.05, z), (0, 0, rng.uniform(0, 6)), s)
tf = [tuft(i, 60, .60, GREEN, .011, .9) for i in range(4)]
for i in range(9000):
    x, z = rng.uniform(-22, 40), rng.uniform(-34, 24)
    if off(x, z) < .35 or MO(x, z) < rng.random()*.9: continue
    copy(tf[i % 4], (x, H(x, z)-.03, z), (0, 0, rng.uniform(0, 6)), rng.uniform(.35, 1.)*(1.5 if off(x, z) > 7 else 1))
def dead(a, b): m = M('dead', .62); m.put(m.mix(m.oi.outputs['Random'], a, b)); lit(m.m, None); return m.m
LV = [leaf(f'l{i}', dead(*c), 1., .55+.1*i, .5+.3*i, i) for i, c in enumerate([((.10, .040, .014), (.22, .095, .030)), ((.20, .11, .025), (.36, .20, .045)), ((.06, .032, .016), (.14, .072, .034))])]
for i in range(15000):
    x, z = rng.uniform(-22, 40), rng.uniform(-34, 26)
    if off(x, z) < .1 or fb(np.array([x*.2]), np.array([z*.2]), 3, 91)[0] < .30: continue
    copy(LV[i % 3], (x, H(x, z)+.05, z), (rng.uniform(-.5, .5), rng.uniform(-.5, .5), rng.uniform(0, 6)), rng.uniform(.22, .60))
# crowns far overhead, only there to break the sun up
CR = M('crown', .8).put(); V = []; F = []
S = np.array([.42, .80, .42]); S /= np.linalg.norm(S)
for i in range(5200):
    q = np.array([rng.uniform(-40, 58), 0, rng.uniform(-60, 44)]); 
    k = float(fb(np.array([q[0]*.115]), np.array([q[2]*.115]), 3, 60)[0]); mid = np.hypot((q[0]-8)/14, (q[2]-7)/9)
    if k < .53+.13*max(0, 1-mid): continue
    p = q+S*70; a = rng.normal(size=3); a -= S*(a@S); a /= np.linalg.norm(a); b = np.cross(S, a); s = rng.uniform(.5, 1.3); n0 = len(V); V += [p+a*s, p+b*s*.6, p-a*s, p-b*s*.6]; F.append([n0, n0+1, n0+2, n0+3])
crown = mesh('crown', V, F, CR, False); crown.visible_camera = False; crown.visible_glossy = False; crown.visible_diffuse = False
sun(S, 13., (1., .87, .64), .7); air((.36, .47, .46), (.14, .17, .13), .9); EXPOSURE = .3; PANO = 3.2
