# A marble court, open to the sky: polished floor, white columns, a channel of still water, and leaves.
def vein(m, base, dark, sc=1., tile=None):
    t = m.node('TexNoise'); t.inputs['Scale'].default_value = .5*sc; t.inputs['Detail'].default_value = 8; t.inputs['Roughness'].default_value = .62; t.inputs['Distortion'].default_value = .8
    p = m.pos
    if tile is not None: ad = m.node('VectorMath', operation='ADD'); m.link(p, ad.inputs[0]); m.link(tile, ad.inputs[1]); p = ad.outputs[0]
    m.link(p, t.inputs['Vector']); a = m.math('ABSOLUTE', m.math('SUBTRACT', t.outputs['Fac'], .5)); fine = m.ramp(a, (0., 1.), (.018, .35), (.09, 0.)); cloud = m.ramp(t.outputs['Fac'], (.3, .78), (.7, 1.06))
    return m.mix(m.math('MULTIPLY', fine, .75), m.mix(1., base, cloud, 'MULTIPLY'), dark)
FL = 4.0
f = M('floor', .10); ck = f.node('TexChecker'); ck.inputs['Scale'].default_value = 1/FL; f.link(f.pos, ck.inputs['Vector'])
wh = f.node('TexWhiteNoise', noise_dimensions='2D'); sn = f.node('VectorMath', operation='SNAP'); sn.inputs[1].default_value = (FL, FL, 100); f.link(f.pos, sn.inputs[0]); f.link(sn.outputs[0], wh.inputs['Vector']); sh = f.node('VectorMath', operation='SCALE'); sh.inputs['Scale'].default_value = 60; f.link(wh.outputs['Color'], sh.inputs[0])
sp = f.sep(f.pos); xx = f.math('MODULO', f.math('ADD', sp[0], 400.), FL); yy = f.math('MODULO', f.math('ADD', sp[1], 400.), FL)
dia = f.math('ADD', f.math('ABSOLUTE', f.math('SUBTRACT', xx, FL/2)), f.math('ABSOLUTE', f.math('SUBTRACT', yy, FL/2)))
corner = f.ramp(f.math('DIVIDE', dia, FL), (.86, 0.), (.862, 1.))
edge = f.math('MINIMUM', f.math('MINIMUM', xx, f.math('SUBTRACT', FL, xx)), f.math('MINIMUM', yy, f.math('SUBTRACT', FL, yy))); joint = f.ramp(edge, (.012, 1.), (.028, 0.))
lightm = vein(f, (.72, .69, .64), (.36, .31, .27), 1., sh.outputs[0]); green = vein(f, (.045, .085, .070), (.42, .50, .44), 1.8, sh.outputs[0])
col = f.mix(corner, lightm, green); col = f.mix(1., col, f.ramp(wh.outputs['Value'], (0., .82), (1., 1.05)), 'MULTIPLY'); col = f.mix(f.math('MULTIPLY', joint, f.math('SUBTRACT', 1., corner)), col, (.16, .14, .12))
worn = f.noise(.35, 7, .65); f.put(col, rough=f.ramp(worn, (.35, .07), (.70, .34)), height=f.noise(.6, 3), dist=.012)
CH = (-16.2, -11.6)      # the channel, in z
V = []; F = []
def slab(x0, x1, y0, y1, z0, z1, mat, name='slab'):
    v = [[x, y, z] for x in (x0, x1) for y in (y0, y1) for z in (z0, z1)]; q = [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]; o = mesh(name, v, q, mat, False)
    b = o.modifiers.new('b', 'BEVEL'); b.width = .06; b.segments = 3; return o
slab(-60, 70, -1, .0, CH[1], 60, f.m); slab(-60, 70, -1, .0, -80, CH[0], f.m)
mb = M('marble', .28).own(); MB = mb.put(vein(mb, (.80, .77, .72), (.42, .36, .31), .8), height=mb.noise(3, 7), dist=.02)
ob = M('step', .30); OB = ob.put(vein(ob, (.76, .73, .68), (.40, .35, .30), .7), height=ob.noise(3, 7), dist=.02)
for z in CH: slab(-60, 70, -.4, .22, z-.45, z+.45, OB)
po = M('pool', .35); c, _ = po.tile('slate', 3.); PO = po.put(po.mix(1., po.hsv(c, h=.5, sa=.4, v=1.), (.10, .42, .42), 'MULTIPLY')); slab(-60, 70, -2.6, -2.2, CH[0]-.3, CH[1]+.3, PO)
wa = M('water', .015, IOR=1.33); wa.b.inputs['Transmission Weight'].default_value = 1.; wa.put(None, height=wa.noise(1.1, 4, .5), dist=.035); n_ = wa.m.node_tree.nodes; l_ = wa.m.node_tree.links; tr = n_.new('ShaderNodeBsdfTransparent'); tr.inputs[0].default_value = (.8, .95, .93, 1); lp = n_.new('ShaderNodeLightPath'); m2 = n_.new('ShaderNodeMixShader'); l_.new(lp.outputs['Is Shadow Ray'], m2.inputs[0]); l_.new(n_['Principled BSDF'].outputs[0], m2.inputs[1]); l_.new(tr.outputs[0], m2.inputs[2]); l_.new(m2.outputs[0], n_['Material Output'].inputs[0])
grid('water', -60, 70, CH[0], CH[1], .8, lambda x, z: x*0-.42, wa.m)
def column(name, rad, h):
    A, K = 480, 90; a = np.linspace(0, 2*np.pi, A, endpoint=False); y = np.concatenate([np.linspace(0, 1.6, 50), np.linspace(1.62, h, 40)]); AA, YY = np.meshgrid(a, y)
    fl = np.abs(np.sin(AA*12)); shaft = rad*(1-.10*(np.sqrt(np.clip(fl, 0, 1)))*sm(1.55, 1.75, YY))*(1-.10*(YY/h)**1.5)
    prof = np.interp(YY, [0, .02, .45, .47, .62, .80, .95, 1.0, 1.05, 1.16, 1.28, 1.36, 1.5], [1.36, 1.38, 1.38, 1.24, 1.34, 1.36, 1.26, 1.16, 1.15, 1.2, 1.2, 1.08, 1.0]); R = np.where(YY < 1.5, rad*prof, shaft)
    P = np.stack([np.cos(AA)*R, YY, np.sin(AA)*R], -1).reshape(-1, 3); i = np.arange(A*K).reshape(K, A); j = np.roll(i, -1, 1); return hide(mesh(name, P, np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4), MB))
C_ = column('col', 1.45, 26)
for x in range(-20, 52, 9):
    copy(C_, (x-.5, .22, -20.2)); slab(x-.5-2.1, x-.5+2.1, -.1, .24, -22.3, -18.1, OB)
for z in (-7.5, 31.): copy(C_, (-12.2, .22, z)); slab(-14.3, -10.1, -.1, .24, z-2.1, z+2.1, OB)
# big pots with olive and fig leaves, on the open side
cl = M('clay', .75).own(); c, _ = cl.tile('plaster', 3.); CL = cl.put(cl.mix(1., cl.mix(cl.noise(1.6, 7, .65), (.42, .17, .085), (.62, .30, .17)), cl.ramp(cl.noise(5, 6), (.3, .75), (.7, 1.1)), 'MULTIPLY'), height=cl.noise(6, 6), dist=.03)
def pot(name, rad, h):
    y = np.array([0, .02, .3, .6, .82, .86, .92, 1., 1., .93, .85]); r = np.array([.62, .64, .86, 1., .96, .94, 1.08, 1.1, .96, .92, .9]); A = 90; a = np.linspace(0, 6.2832, A, endpoint=False); P = np.stack([np.outer(r, np.cos(a))*rad, np.outer(y, np.ones(A))*h, np.outer(r, np.sin(a))*rad], -1).reshape(-1, 3); K = len(y); i = np.arange(A*K).reshape(K, A); j = np.roll(i, -1, 1)
    F = np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4); o = mesh(name, P, F, CL); return hide(o)
PT = pot('pot', 1.5, 2.3); so = M('soil', .95); SO = so.put(so.mix(so.noise(6, 6), (.02, .014, .01), (.06, .042, .03)), height=so.noise(12, 5), dist=.1)
lf = M('leafy', .36); GR = lf.put(lf.mix(lf.oi.outputs['Random'], lf.mix(lf.noise(1.5, 3), (.022, .060, .016), (.060, .120, .028)), (.10, .14, .035)))
def bush(seed, n, R, L):
    r = np.random.default_rng(seed); t = np.linspace(0, 1, 7); w = .19*np.sin(np.pi*t**.8)**.9; V = []; F = []
    for i in range(n):
        d = r.normal(size=3); d[1] = abs(d[1])*.9+.05; d /= np.linalg.norm(d); p = d*R*r.uniform(.45, 1.)**.6*np.array([1, 1.15, 1]); e = d+r.normal(size=3)*.55; e /= np.linalg.norm(e); s = np.cross(e, [0, 1, 0]); s /= np.linalg.norm(s)+1e-6; u = np.cross(s, e); l = L*r.uniform(.6, 1.2); b = len(V)
        for k in range(7): q = p+e*l*t[k]-u*0+np.array([0, -.35*l*t[k]**2, 0]); V.extend([q-s*w[k]*l+u*w[k]*l*.3, q, q+s*w[k]*l+u*w[k]*l*.3])
        for k in range(6): a = b+3*k; F += [[a, a+1, a+4, a+3], [a+1, a+2, a+5, a+4]]
    return hide(mesh('bush', V, F, GR))
BU = [bush(1, 1500, 2.2, .75), bush(2, 1100, 1.7, .95)]
for x, z, s, k in [(25.2, -7.6, 1.15, 0), (29.8, -5.2, .85, 1), (27.6, 15.0, 1.0, 1), (-7.4, 16.6, .75, 0), (4., -9.2, .7, 1)]:
    copy(PT, (x, 0, z), (0, 0, 0), s); copy(BU[k], (x, 2.5*s, z), (0, 0, x), s)
    d = np.linspace(0, 6.2832, 40, endpoint=False); vs = [[x, 2.02*s, z]]+[[x+1.4*s*np.cos(q), 2.0*s, z+1.4*s*np.sin(q)] for q in d]; mesh('soil', vs, [[0, 1+(i+1) % 40, 1+i] for i in range(40)], SO)
# fallen leaves and petals
def pet(a, b, r_=.55): q = M('petal', r_); return q.put(q.mix(q.oi.outputs['Random'], a, b))
LV = [leaf('p0', pet((.60, .10, .14), (.80, .30, .32)), 1., .8, .7, 1), leaf('p1', pet((.10, .11, .03), (.30, .22, .06)), 1., .4, .5, 2)]
for i in range(330):
    x, z = rng.uniform(-14, 36), rng.uniform(-10.8, 24)
    if off(x, z) < .2 or fb(np.array([x*.18]), np.array([z*.18]), 3, 17)[0] < .50: continue
    copy(LV[i % 2], (x, .04, z), (rng.uniform(-.25, .25), rng.uniform(-.25, .25), rng.uniform(0, 6)), rng.uniform(.22, .46))
for i in range(26):
    x, z = rng.uniform(-14, 40), rng.uniform(CH[0]+.8, CH[1]-.8); lily = [[x+.0, -.39, z]]; s = rng.uniform(.35, .85); q = np.linspace(.25, 6.03, 26); lily += [[x+s*np.cos(t+i), -.39+.015*np.sin(5*t), z+s*np.sin(t+i)] for t in q]; mesh('lily', lily, [[0, k+2, k+1] for k in range(25)], GR)
sun((-.66, .60, .30), 5.4, (1., .87, .68), .55); air((.20, .38, .74), (.72, .74, .74), .8); EXPOSURE = -.1; PANO = 3
