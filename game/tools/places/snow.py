# High up, early in the day: fresh snow, dark rock coming through, and an old frozen pool.
ICE = (30.5, 6., 9.5, 12.)
def ice(x, z): return np.hypot((x-27.5)/8.5, (z-1.5)/13)+.35*(fb(x*.16, z*.16, 4, 70)-.5)
def snow_(x, z):
    o = off(x, z); d = (fb(x*.045, z*.045, 4, 3)-.42)*7*sm(1., 20, o); wx = x+4*fb(x*.05, z*.05, 3, 5)
    s = np.sin(wx*.9+z*1.7+5*fb(x*.09, z*.09, 3, 6)); drift = .16*np.abs(s)**.6*np.sign(s)*sm(.2, 4, o)*sm(.40, .60, fb(x*.08+3, z*.08, 3, 12))
    y = .02+.34*np.exp(-o*.6)*fb(x*.3, z*.3, 3, 9)+d+drift+(fb(x*1.1, z*1.1, 4, 8)-.5)*.10; k = sm(1.12, .86, ice(x, z)); return y*(1-k)+(-1.35)*k
m = M('snow', .55); m.b.inputs['Subsurface Weight'].default_value = .55; m.b.inputs['Subsurface Radius'].default_value = (.25, .45, .9); m.b.inputs['Subsurface Scale'].default_value = .30
c, _ = m.tile('snow', 9.); SN = m.put(m.mix(.12, (.86, .885, .92), c), height=m.math('ADD', m.math('MULTIPLY', m.noise(34, 6, .8), .5), m.noise(5, 5)), dist=.05)
grid('snow', -34, 50, -58, 28, .09, snow_, SN); H = lambda x, z: float(snow_(np.array([x*1.]), np.array([z*1.]))[0])
i_ = M('ice', .07, IOR=1.31); v = i_.node('TexVoronoi', feature='DISTANCE_TO_EDGE'); v.inputs['Scale'].default_value = .30; wn = i_.node('VectorMath', operation='ADD'); nn = i_.node('TexNoise'); nn.inputs['Scale'].default_value = .5; nn.inputs['Detail'].default_value = 6; i_.link(i_.pos, nn.inputs['Vector']); sc_ = i_.node('VectorMath', operation='SCALE'); sc_.inputs['Scale'].default_value = 2.2; i_.link(nn.outputs['Color'], sc_.inputs[0]); i_.link(i_.pos, wn.inputs[0]); i_.link(sc_.outputs[0], wn.inputs[1]); i_.link(wn.outputs[0], v.inputs['Vector'])
crack = i_.ramp(v.outputs['Distance'], (.0, 1.), (.022, 0.)); body = i_.ramp(i_.noise(.35, 8, .62), (.30, (.010, .075, .115)), (.55, (.05, .24, .31)), (.78, (.33, .56, .62))); 
dust = i_.ramp(i_.noise(.5, 9, .7, .5), (.56, 0.), (.70, .85)); col = i_.mix(crack, body, (.75, .87, .9)); ICEM = i_.put(i_.mix(dust, col, (.85, .88, .92)), rough=i_.math('ADD', i_.math('MULTIPLY', dust, .5), .06), height=i_.noise(1.2, 3), dist=.02)
grid('ice', 14, 46, -18, 20, .4, lambda x, z: x*0-1.0, ICEM)
r = M('rock', .75).own(); c, _ = r.tile('cliff', 7.); col = r.hsv(c, sa=.28, v=.34); st = r.noise(1.3, 9, .66, .5, (1, 1, 3.5)); col = r.mix(1., col, r.ramp(st, (.3, .5), (.65, 1.25)), 'MULTIPLY')
k = r.ramp(r.math('ADD', r.math('MULTIPLY', r.up(), 1.), r.math('MULTIPLY', r.noise(1.1, 8, .7), .55)), (.80, 0.), (.90, 1.)); RK = r.put(r.mix(k, col, (.86, .885, .92)), height=r.math('ADD', r.math('MULTIPLY', st, 1.8), r.math('MULTIPLY', r.lum(c), 1.5)), dist=.32)
R_ = [boulder(f'r{i}', i+15, RK, 6, 2.4) for i in range(5)]
for x, z, s, k in [(-9, -9.5, 4.2, 0), (-4.5, -12, 2.6, 1), (2.5, -15.5, 4.6, 2), (9.5, -17.5, 3.0, 3), (-14.5, -1.5, 3.2, 4), (-8.2, 4, 1.2, 1), (-9.5, 11.5, 2.0, 3), (17.8, -9.6, 2.2, 0), (15, -23, 6.5, 4), (27, -25, 7.5, 0), (-10, -26, 8.5, 2), (24, 17.2, 1.8, 2), (3.5, 19, 1.3, 4), (38, -14, 5, 1), (22.6, -6, 1.0, 3)]:
    copy(R_[k], (x, H(x, z)+s*.10, z), (rng.uniform(-.35, .35), rng.uniform(-.35, .35), rng.uniform(0, 6)), (s, s*.85, s*1.15))
B = [boulder(f'p{i}', i+80, RK, 4, 1.4) for i in range(4)]
for i in range(260):
    x, z = rng.uniform(-24, 34), rng.uniform(-34, 24)
    if off(x, z) < .9 or fb(np.array([x*.12]), np.array([z*.12]), 3, 44)[0] < .52: continue
    s = .08+.5*rng.random()**3; copy(B[i % 4], (x, H(x, z)+s*.15, z), tuple(rng.uniform(0, 6, 3)), s)
# firs with snow lying on them
nd = M('fir', .6); NG = nd.put(nd.mix(nd.ramp(nd.math('ADD', nd.up(), nd.math('MULTIPLY', nd.noise(2.5, 5), .6)), (.62, 0.), (.80, 1.)), nd.mix(nd.noise(2, 3), (.012, .030, .018), (.035, .065, .035)), (.84, .87, .91)))
def fir(seed, h):
    r = np.random.default_rng(seed); V = []; F = []; lay = int(h*2.1)
    def strip(p, d, L, w, droop, n=5):
        s = np.cross(d, [0, 1, 0]); s /= np.linalg.norm(s)+1e-6; b = len(V)
        for k in range(n+1): t = k/n; q = p+d*L*t+np.array([0, -droop*L*t*t+.10*L*t, 0]); ww = w*(1-t)**.7; V.extend([q-s*ww, q+s*ww])
        for k in range(n): F.append([b+2*k, b+2*k+1, b+2*k+3, b+2*k+2])
    for i in range(lay):
        t = i/lay; y = h*(.10+.88*t); R = h*.27*(1-t)**.85+.12
        for j in range(int(13-6*t)):
            a = r.uniform(0, 6.283); d = np.array([np.cos(a), 0, np.sin(a)]); L = R*r.uniform(.75, 1.1); strip(np.array([0, y, 0]), d, L, L*.09, .42)
            for q in range(9):
                u = (q+1)/10; o = np.array([0, y, 0])+d*L*u+np.array([0, -.42*L*u*u+.10*L*u, 0])
                for sg in (-1, 1): a2 = a+sg*r.uniform(.6, 1.05); strip(o, np.array([np.cos(a2), 0, np.sin(a2)]), L*.36*(1-u*.7), L*.045, .5, 3)
    return hide(mesh('fir', V, F, NG))
fi = [fir(1, 13), fir(2, 9)]
for x, z, k, s in [(-16, -14, 0, 1.2), (-19, -5, 0, .9), (-1, -22, 0, 1.1), (7.5, -27, 0, 1.3), (21, -19.5, 1, 1.), (34, -21, 0, 1.2), (-13.5, 7.5, 1, .55), (40, -5, 0, .9), (-5.2, -19.5, 1, .8)]: copy(fi[k], (x, H(x, z)-.4, z), (0, 0, rng.uniform(0, 6)), s)
sun((-.70, .42, .20), 4.6, (1., .86, .68), .6); air((.16, .33, .72), (.60, .72, .92), .85); EXPOSURE = -.25
