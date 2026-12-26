# A rocky shore on a clear day: dry pebbles by us, wet ones at the edge, and green water going down.
def bed(x, z):
    o = off(x, z); line = z+.55*x-3+4*(fb(x*.05, z*.05, 3, 2)-.5)*2      # the sea lies up and to the left of us
    sea = -np.clip((-line-6.5), 0, 60)*.16; sea = np.where(x > 19, sea, sea)
    y = -.02+sea*sm(.6, 5., o)+(fb(x*.12, z*.12, 4, 5)-.45)*1.1*sm(1, 8, o)+(fb(x*.7, z*.7, 4, 6)-.5)*.16
    return y
SEA = -.62
def wet(x, z, y):
    k = sm(SEA+.75, SEA+.22, y+.25*(fb(x*.5, z*.5, 3, 9)-.5)); return np.stack([k, k, k, k*0+1], -1)
m = M('beach', .8); c, n = m.tile('river', 6.5); c2, _ = m.tile('pebbly', 8., turn=.5); k = m.ramp(m.noise(.13, 5), (.46, 0.), (.56, 1.))
sand = m.mix(1., m.hsv(c2, sa=.75, v=1.05), (1., .93, .82), 'MULTIPLY'); peb = m.mix(1., m.hsv(c, sa=1.25, v=.95), (1., .95, .88), 'MULTIPLY'); col = m.mix(k, sand, peb); w_ = m.attr()[0]
col = m.mix(w_, col, m.mix(1., col, (.40, .37, .35), 'MULTIPLY')); 
BD = m.put(col, height=m.math('MULTIPLY', m.lum(c), m.math('ADD', m.math('MULTIPLY', k, 1.6), .25)), dist=.16, rough=m.ramp(w_, (0., .85), (1., .16)))
grid('bed', -44, 52, -70, 30, .09, bed, BD, wet); H = lambda x, z: float(bed(np.array([x*1.]), np.array([z*1.]))[0])
# real pebbles standing out of the picture ones
ST = []
for i, t in enumerate([(.42, .40, .38), (.24, .235, .24), (.56, .52, .46), (.34, .24, .20), (.17, .175, .18), (.62, .60, .57)]):
    p = M(f'st{i}', .55).own(); q = p.noise(2.5, 8, .65, .4, (1, 1, 2.5)); p.put(p.mix(1., t, p.ramp(q, (.3, .62), (.7, 1.3)), 'MULTIPLY'), height=p.noise(9, 6), dist=.03); ST.append(p.m)
PB = []
for i in range(9):
    V, F = icos(4); r = np.random.default_rng(i); e = np.array([mn.fractal(Vector(v*.8+i*3.), 1., 2., 3) for v in V]); PB.append(hide(mesh(f'pb{i}', V*(1+.16*e)[:, None]*[1, .62, .8], F, ST[i % 6])))
for i in range(9000):
    x, z = rng.uniform(-24, 42), rng.uniform(-32, 26); o = float(off(x, z))
    if o < .15 or fb(np.array([x*.13]), np.array([-z*.13]), 4, 21)[0] < .43: continue
    s = .10+.55*rng.random()**5; copy(PB[int(rng.integers(9))], (x, H(x, z)+s*.22, z), (rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.uniform(0, 6)), s)
r = M('rock', .62).own(); c, _ = r.tile('cliff', 6.); st = r.noise(1.5, 9, .68, .4, (1, 1, 2.6)); col = r.mix(1., r.hsv(c, sa=.45, v=.52), r.ramp(st, (.3, .55), (.65, 1.3)), 'MULTIPLY')
gz = r.node('SeparateXYZ'); r.link(r.g.outputs['Position'], gz.inputs[0]); hi = r.math('ADD', gz.outputs[2], r.math('MULTIPLY', r.noise(1.2, 6), 1.4))
weed = r.ramp(r.math('MULTIPLY_ADD', hi, .25, .5), (.42, (.018, .028, .010)), (.56, (.045, .050, .018)), (.62, (.30, .29, .27))); wk = r.ramp(r.math('MULTIPLY_ADD', hi, .25, .5), (.54, 1.), (.66, 0.)); col = r.mix(wk, col, weed)
RK = r.put(col, height=r.math('ADD', r.math('MULTIPLY', st, 1.8), r.math('MULTIPLY', r.lum(c), 1.4)), dist=.28, rough=r.ramp(wk, (0., .78), (1., .22)))
R_ = [boulder(f'r{i}', i+33, RK, 6, 1.6) for i in range(5)]
for x, z, s, k in [(-9, -7, 2.7, 0), (-15, -12, 4.2, 1), (-4, -13.5, 2.0, 2), (4, -17, 3.6, 3), (10.5, -12.5, 1.5, 4), (14.5, -22, 5.2, 0), (-13, 1, 1.6, 3), (-20, -3, 3.2, 4), (25, -10, 2.6, 1), (29.5, -5.5, 3.6, 2), (24.5, 9.8, 1.6, 0), (31, 6, 3.8, 3), (-8, 14, 1.4, 1), (27.5, 17.5, 2.4, 4), (2, -30, 5.5, 1), (22, -30, 6, 2), (9.5, 19.4, .9, 3), (36, -16, 5, 4)]:
    copy(R_[k], (x, H(x, z)+s*.18, z), (rng.uniform(-.3, .3), rng.uniform(-.3, .3), rng.uniform(0, 6)), (s*1.2, s, s*.75))
# the water
def surf(x, z):
    o = off(x, z); a = 0
    for i, (dx, dz, L, h) in enumerate([(.8, .6, 5.2, .050), (.55, .83, 3.1, .035), (.97, .2, 2.1, .022), (.3, .95, 1.35, .014), (.9, -.4, .9, .008)]): a = a+h*(1-np.abs(np.sin((x*dx+z*dz)*3.14159/L+1.3*fb(x*.2+i, z*.2, 3, i+60)*4)))**1.4
    return SEA+a+(fb(x*2.4, z*2.4, 3, 51)-.5)*.018
def foam(x, z, y):
    d = SEA-bed(x, z); lace = np.abs(fb(x*.9, z*.9, 4, 90)-.5)*2; lace2 = np.abs(fb(x*2.6, z*2.6, 4, 95)-.5)*2; lace3 = np.abs(fb(x*6.5, z*6.5, 4, 97)-.5)*2; k = .75*sm(.55, .05, d)*sm(.17, .03, np.minimum(lace, lace2*1.2))*sm(.9, .3, lace3); edge = d+(fb(x*.7, z*.7, 3, 98)-.5)*.10; line = sm(.10, .03, edge)*sm(.34, .10, np.minimum(lace2, lace3)) + sm(.045, .015, edge)*.55*sm(.7, .3, lace3)
    f = np.clip(k+line, 0, 1); return np.stack([f, f, f, f*0+1], -1)
w = M('water', .03, IOR=1.33); w.b.inputs['Transmission Weight'].default_value = 1.; w.b.inputs['Base Color'].default_value = (1, 1, 1, 1); w.put(None, height=w.noise(3.2, 5, .6), dist=.02)
n_ = w.m.node_tree.nodes; l_ = w.m.node_tree.links; fo = n_.new('ShaderNodeBsdfDiffuse'); fo.inputs[0].default_value = (.62, .65, .66, 1); mx = n_.new('ShaderNodeMixShader'); tr = n_.new('ShaderNodeBsdfTransparent'); lp = n_.new('ShaderNodeLightPath'); m2 = n_.new('ShaderNodeMixShader')
l_.new(lp.outputs['Is Shadow Ray'], m2.inputs[0]); l_.new(n_['Principled BSDF'].outputs[0], m2.inputs[1]); l_.new(tr.outputs[0], m2.inputs[2]); tr.inputs[0].default_value = (.86, .95, .94, 1)
l_.new(w.attr()[0], mx.inputs[0]); l_.new(m2.outputs[0], mx.inputs[1]); l_.new(fo.outputs[0], mx.inputs[2]); l_.new(mx.outputs[0], n_['Material Output'].inputs[0])
ab = n_.new('ShaderNodeVolumeAbsorption'); ab.inputs['Color'].default_value = (.12, .70, .66, 1); ab.inputs['Density'].default_value = .42; l_.new(ab.outputs[0], n_['Material Output'].inputs['Volume'])
grid('water', -46, 54, -72, 32, .06, surf, w.m, foam)
sun((-.42, .74, .52), 4.8, (1., .94, .84), .6); air((.17, .36, .78), (.62, .78, .92), .85); EXPOSURE = .05; PANO = 3
