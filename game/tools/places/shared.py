def hewn(name, seed, sx, sy, sz, mat, chip=.14):
    """A block with worn edges and corners knocked off."""
    N = 46; import itertools; V = []; F = []; q = np.linspace(-1, 1, N)
    for ax, sg in itertools.product(range(3), (-1, 1)):
        A, B = np.meshgrid(q, q); P = np.zeros((N, N, 3)); P[..., ax] = sg; P[..., (ax+1) % 3] = A; P[..., (ax+2) % 3] = B
        b = sum(len(v) for v in V); V.append(P.reshape(-1, 3)); i = np.arange(N*N).reshape(N, N)+b; f = np.stack([i[:-1, :-1], i[:-1, 1:], i[1:, 1:], i[1:, :-1]], -1).reshape(-1, 4); F.append(f if sg > 0 else f[:, ::-1])
    V = np.concatenate(V)*[sx/2, sy/2, sz/2]; r = np.random.default_rng(seed); e = np.array([sx/2, sy/2, sz/2]); 
    nz = np.array([mn.fractal(Vector(p*.9+seed*3.1), .8, 2.1, 6) for p in V]); rad = .10+.16*np.clip(nz+.35, 0, 1)
    c = np.clip(V, -(e-rad[:, None]), e-rad[:, None]); d = V-c; L = np.linalg.norm(d, axis=1, keepdims=True); V = c+d/np.maximum(L, 1e-6)*np.minimum(L, rad[:, None])
    for i in range(5):
        k = np.array([r.choice([-1, 1]) for _ in range(3)])*e; n = k/np.linalg.norm(k)+r.normal(size=3)*.45; n /= np.linalg.norm(n); lim = (V@n).max()-r.uniform(.03, .10)*(sx+sy+sz); over = np.maximum(V@n-lim-nz*.12, 0); V = V-n*over[:, None]
    V += (V/np.linalg.norm(V, axis=1, keepdims=True))*(nz*.05)[:, None]; return hide(mesh(name, V, np.concatenate(F), mat))
def drum(name, seed, rad, h, mat, flutes=18, broken=True):
    A, H = 360, 60; a = np.linspace(0, 2*np.pi, A, endpoint=False); y = np.linspace(0, 1, H); AA, YY = np.meshgrid(a, y); r = np.random.default_rng(seed)
    fl = np.abs(np.sin(AA*flutes/2)); R = rad*(1-.075*(1-fl**.55)); top = h*(1-(.16*fb(np.cos(AA)*2+5, np.sin(AA)*2+5, 4, seed) + .05*fb(AA*6, AA*0, 3, seed+2) if broken else 0))
    P = np.stack([np.cos(AA)*R, YY*top, np.sin(AA)*R], -1); e = np.array([mn.fractal(Vector(p*.8+seed), .9, 2.1, 6) for p in P.reshape(-1, 3)]).reshape(H, A)
    wear = np.clip(e*.5+.02, 0, .3); P[..., 0] -= np.cos(AA)*wear*rad*.55; P[..., 2] -= np.sin(AA)*wear*rad*.55
    V = P.reshape(-1, 3); i = np.arange(A*H).reshape(H, A); j = np.roll(i, -1, 1); F = [np.stack([i[:-1], i[1:], j[1:], j[:-1]], -1).reshape(-1, 4)]
    # the broken face on top
    K = 12; T = P[-1]; rings = [i[-1]]; 
    for k in range(1, K):
        t = 1-k/K; q = T*[t, 1, t]; q[:, 1] = T[:, 1]*t+(T[:, 1].mean()-.05*h)*(1-t)+(fb(q[:, 0]*1.5, q[:, 2]*1.5, 4, seed+5)-.5)*.5; b = len(V); V = np.concatenate([V, q]); idx = np.arange(A)+b; F.append(np.stack([rings[-1], idx, np.roll(idx, -1), np.roll(rings[-1], -1)], -1)); rings.append(idx)
    return hide(mesh(name, V, np.concatenate(F), mat))
def tuft(seed, n, h, mat, w0=.013, lean1=1.):
    r = np.random.default_rng(seed); V = []; F = []
    for i in range(n):
        a = r.uniform(0, 6.28); d = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-d[2], 0, d[0]]); L = h*r.uniform(.5, 1); lean = r.uniform(.15, lean1); b0 = d*r.uniform(0, .18); base = len(V)
        for k in range(6): t = k/5; p = b0+d*lean*L*t*t*.8+np.array([0, L*t*(1-.35*lean*t), 0]); w = w0*(1-t*.9); V += [p-s*w, p+s*w]
        F += [[base+2*k, base+2*k+1, base+2*k+3, base+2*k+2] for k in range(5)]
    return hide(mesh('tuft', V, F, mat))

def leaf(name, mat, L=1., wide=.45, curl=.25, seed=1):
    n = 9; t = np.linspace(0, 1, n); w = wide*np.sin(np.pi*t**.8)**.9*.5; V = []; r = np.random.default_rng(seed)
    for k in range(n): y = curl*(t[k]-.5)**2*L-.0; V += [[-w[k]*L, y+w[k]*.35*L, t[k]*L], [0, y, t[k]*L], [w[k]*L, y+w[k]*.35*L, t[k]*L]]
    F = []
    for k in range(n-1): a = 3*k; F += [[a, a+1, a+4, a+3], [a+1, a+2, a+5, a+4]]
    return hide(mesh(name, V, F, mat))
def fern(seed, mat, fronds=9, L=3.):
    r = np.random.default_rng(seed); V = []; F = []
    for f in range(fronds):
        a = f/fronds*6.283+r.uniform(-.3, .3); d = np.array([np.cos(a), 0, np.sin(a)]); s = np.array([-d[2], 0, d[0]]); l = L*r.uniform(.7, 1.1); N = 34; droop = r.uniform(.7, 1.1)
        P = lambda t: d*l*t*(1-.12*t)+np.array([0, l*(1.05*t-droop*t*t)*.75, 0])
        for k in range(2, N):
            t = k/N; p = P(t); q = P(min(t+.03, 1)); u = q-p; u /= np.linalg.norm(u); nrm = np.cross(s, u); m = l*.27*np.sin(np.pi*min(1, t*1.02)**.72)**1.1+.02
            for sg in (-1, 1):
                e = s*sg*.94+u*.42; e /= np.linalg.norm(e); 
                # each leaflet toothed: a row of small lobes along it
                M_ = 6; b = len(V); 
                for h in range(M_+1): w = l*.0125*(1-h/M_*.8)*(1.5 if h % 2 else .6); c = p+e*m*h/M_-np.array([0, m*.22*(h/M_)**2, 0]); V.extend([c-u*w, c+u*w])
                for h in range(M_): F.append([b+2*h, b+2*h+1, b+2*h+3, b+2*h+2])
        b = len(V)
        for k in range(N+1): p = P(k/N); w = .02*(1-k/N*.8); V.extend([p-s*w, p+s*w])
        for k in range(N): F.append([b+2*k, b+2*k+1, b+2*k+3, b+2*k+2])
    return hide(mesh('fern', V, F, mat))
