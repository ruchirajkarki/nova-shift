"""One place round the room High and thin, lit the slow way, as the game's own camera sees it.
Game (x, y up, z towards us) is Blender (x, -z, y).  world.py <place> <width> <samples>"""
import bpy, sys, math, time, os
import numpy as np
from mathutils import Matrix, Vector, noise as mn
HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.environ.get('PLACES', '/tmp/places')
PLACE, W, SAMP = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
rng = np.random.default_rng(5); T0 = time.time()
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
ROOM = (-0.5, 18.5, -0.5, 12.5)

# --- noise -------------------------------------------------------------------
def hsh(ix, iy, s): 
    n = (ix.astype(np.int64)*374761393 + iy.astype(np.int64)*668265263 + s*1442695040) & 0xffffffff
    n = ((n ^ (n >> 13))*1274126177) & 0xffffffff
    return ((n ^ (n >> 16)) & 0xffff)/65535.
def vn(x, y, s=0):
    ix, iy = np.floor(x), np.floor(y); fx, fy = x-ix, y-iy
    fx, fy = fx*fx*fx*(fx*(fx*6-15)+10), fy*fy*fy*(fy*(fy*6-15)+10)
    a, b, c, d = hsh(ix, iy, s), hsh(ix+1, iy, s), hsh(ix, iy+1, s), hsh(ix+1, iy+1, s)
    return (a*(1-fx)+b*fx)*(1-fy)+(c*(1-fx)+d*fx)*fy
def fb(x, y, o=5, s=0, g=.5):
    t = 0; a = 1; n = 0
    for i in range(o): t = t+a*vn(x*2**i+i*17.3, y*2**i-i*9.1, s+i); n += a; a *= g
    return t/n
def sm(a, b, x): t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)
def off(x, z, m=0.):
    """How far outside of the room."""
    dx = np.maximum(np.maximum(ROOM[0]-m-x, x-ROOM[1]-m), 0); dz = np.maximum(np.maximum(ROOM[2]-m-z, z-ROOM[3]-m), 0)
    return np.hypot(dx, dz)

# --- building ----------------------------------------------------------------
def mesh(name, V, F, mat, smooth=True, col=None, uv=None):
    V = np.asarray(V, np.float32); F = np.asarray(F, np.int32); me = bpy.data.meshes.new(name)
    V = np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)
    k = F.shape[1]; me.vertices.add(len(V)); me.vertices.foreach_set('co', V.ravel()); me.loops.add(F.size); me.loops.foreach_set('vertex_index', F.ravel())
    me.polygons.add(len(F)); me.polygons.foreach_set('loop_start', np.arange(0, F.size, k, dtype=np.int32)); me.polygons.foreach_set('use_smooth', np.full(len(F), smooth))
    if col is not None:
        a = me.color_attributes.new('c', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.asarray(col, np.float32).ravel())
    me.update(); me.validate(); o = bpy.data.objects.new(name, me); sc.collection.objects.link(o); me.materials.append(mat); return o
def grid(name, x0, x1, z0, z1, step, h, mat, col=None):
    x = np.arange(x0, x1+step, step); z = np.arange(z0, z1+step, step); X, Z = np.meshgrid(x, z); Y = h(X, Z); n, m = X.shape
    i = np.arange(n*m).reshape(n, m); F = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    return mesh(name, np.stack([X, Y, Z], -1).reshape(-1, 3), F, mat, True, None if col is None else col(X, Z, Y).reshape(-1, 4))
def copy(o, p, r=(0, 0, 0), s=1.):
    c = bpy.data.objects.new(o.name, o.data); sc.collection.objects.link(c)
    c.location = (p[0], -p[2], p[1]); c.rotation_euler = r; c.scale = (s,)*3 if np.isscalar(s) else s; return c
def hide(o): o.hide_render = True; return o
def icos(sub):
    import bmesh; bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1); V = np.array([v.co[:] for v in bm.verts]); F = np.array([[v.index for v in f.verts] for f in bm.faces]); bm.free(); return V, F
def boulder(name, seed, mat, sub=6, sharp=1.):
    """Stone broken along planes, worn round again, and pitted."""
    V, F = icos(sub); r = np.random.default_rng(seed); D = np.ones(len(V))*1.25
    for i in range(16):
        n = r.normal(size=3); n /= np.linalg.norm(n); d = r.uniform(.62, .98); k = V@n
        cut = np.where(k > .05, d/np.maximum(k, .05), 9); D = -np.log(np.exp(-D*14*sharp)+np.exp(-cut*14*sharp))/(14*sharp)
    P = V*D[:, None]
    e = np.array([mn.fractal(Vector(p*1.7+seed), .9, 2.1, 6) for p in P]); rg = np.array([mn.ridged_multi_fractal(Vector(p*1.3+seed*2), .9, 2.1, 5, 1., 2.) for p in P]); P += V*(e*.075-np.clip(rg-1.1, 0, 1)*.07)[:, None]
    return hide(mesh(name, P, F, mat))

# --- stuff -------------------------------------------------------------------
IM = {}
def img(n, data=False):
    k = (n, data)
    if k not in IM: IM[k] = bpy.data.images.load(f'{HERE}/tiles/{n}.png', check_existing=False); IM[k].colorspace_settings.name = 'Non-Color' if data else 'sRGB'
    return IM[k]
class M:
    """A material written down shortly."""
    def __init__(s, name, rough=.8, **kw):
        s.m = bpy.data.materials.new(name); s.m.use_nodes = True; s.n = s.m.node_tree.nodes; s.l = s.m.node_tree.links; s.b = s.n['Principled BSDF']; s.b.inputs['Roughness'].default_value = rough
        for k, v in kw.items(): s.b.inputs[k.replace('_', ' ')].default_value = v
        s.g = s.n.new('ShaderNodeNewGeometry'); s.pos = s.g.outputs['Position']
        s.oi = s.n.new('ShaderNodeObjectInfo')
    def node(s, t, **kw):
        x = s.n.new('ShaderNode'+t)
        for k, v in kw.items(): setattr(x, k, v)
        return x
    def link(s, a, b): s.l.new(a, b)
    def own(s): s.pos = s.node('TexCoord').outputs['Object']; return s
    def tile(s, n, across, bump=1., turn=0.):
        mp = s.node('Mapping'); mp.inputs['Scale'].default_value = (1/across,)*3; mp.inputs['Rotation'].default_value = (0, 0, turn); s.link(s.pos, mp.inputs[0])
        a = s.node('TexImage', image=img(n), projection='BOX', projection_blend=.25); b = s.node('TexImage', image=img(n+'-n', True), projection='BOX', projection_blend=.25)
        s.link(mp.outputs[0], a.inputs[0]); s.link(mp.outputs[0], b.inputs[0]); return a.outputs[0], b.outputs[0]
    def noise(s, scale, detail=6, rough=.55, warp=0., stretch=None):
        t = s.node('TexNoise'); t.inputs['Scale'].default_value = scale; t.inputs['Detail'].default_value = detail; t.inputs['Roughness'].default_value = rough; t.inputs['Distortion'].default_value = warp
        p = s.pos
        if stretch: mp = s.node('Mapping'); mp.inputs['Scale'].default_value = stretch; s.link(p, mp.inputs[0]); p = mp.outputs[0]
        s.link(p, t.inputs['Vector']); return t.outputs['Fac']
    def ramp(s, f, *stops):
        r = s.node('ValToRGB'); s.link(f, r.inputs[0]); e = r.color_ramp.elements
        while len(e) < len(stops): e.new(.5)
        for q, (p, c) in zip(e, stops): q.position = p; q.color = (*c, 1) if not np.isscalar(c) else (c, c, c, 1)
        return r.outputs[0]
    def mix(s, f, a, b, mode='MIX'):
        x = s.node('Mix', data_type='RGBA', blend_type=mode)
        for v, i in ((f, 0), (a, 6), (b, 7)):
            if isinstance(v, (int, float)): x.inputs[i].default_value = v if i == 0 else (v, v, v, 1)
            elif isinstance(v, tuple): x.inputs[i].default_value = (*v, 1)
            else: s.link(v, x.inputs[i])
        return x.outputs[2]
    def math(s, op, a, b=0., c=None):
        x = s.node('Math', operation=op)
        for i, v in enumerate((a, b, c)):
            if v is None: continue
            if isinstance(v, (int, float)): x.inputs[i].default_value = v
            else: s.link(v, x.inputs[i])
        return x.outputs[0]
    def up(s): x = s.node('SeparateXYZ'); s.link(s.g.outputs['Normal'], x.inputs[0]); return x.outputs[2]
    def sep(s, v): x = s.node('SeparateXYZ'); s.link(v, x.inputs[0]); return x.outputs
    def attr(s): x = s.node('VertexColor', layer_name='c'); y = s.node('SeparateColor'); s.link(x.outputs[0], y.inputs[0]); return y.outputs
    def hsv(s, c, h=.5, sa=1., v=1.):
        x = s.node('HueSaturation'); x.inputs['Hue'].default_value = h; x.inputs['Saturation'].default_value = sa; x.inputs['Value'].default_value = v; s.link(c, x.inputs['Color']); return x.outputs[0]
    def put(s, col=None, nrm=None, strength=1., height=None, dist=.05, rough=None):
        if col is not None: s.link(col, s.b.inputs['Base Color'])
        o = None
        if nrm is not None:
            # Box laid pictures lean in the room's own axes, near enough for small bumps.
            nm = s.node('NormalMap'); nm.inputs['Strength'].default_value = strength; s.link(nrm, nm.inputs['Color'])
            x = s.node('Bump'); x.inputs['Distance'].default_value = .12*strength; bw = s.node('RGBToBW'); 
            q = s.node('SeparateColor'); s.link(nrm, q.inputs[0]); 
            o = None
        if height is not None:
            x = s.node('Bump'); x.inputs['Distance'].default_value = dist; x.inputs['Strength'].default_value = 1.; s.link(height, x.inputs['Height']); 
            if o: s.link(o, x.inputs['Normal'])
            o = x.outputs[0]
        if o: s.link(o, s.b.inputs['Normal'])
        if rough is not None: s.link(rough, s.b.inputs['Roughness'])
        return s.m
    def lum(s, c): x = s.node('RGBToBW'); s.link(c, x.inputs[0]); return x.outputs[0]

def sun(d, power, colour, size):
    """d points from the room towards the sun, in the game's axes."""
    l = bpy.data.lights.new('sun', 'SUN'); l.energy = power; l.color = colour; l.angle = math.radians(size); o = bpy.data.objects.new('sun', l); sc.collection.objects.link(o)
    o.rotation_euler = (-Vector((d[0], -d[2], d[1]))).to_track_quat('-Z', 'Y').to_euler()
def air(top, low, power=1.):
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; n = w.node_tree.nodes; l = w.node_tree.links; bg = n['Background']; bg.inputs[1].default_value = power
    tc = n.new('ShaderNodeTexCoord'); sp = n.new('ShaderNodeSeparateXYZ'); l.new(tc.outputs['Generated'], sp.inputs[0]); r = n.new('ShaderNodeValToRGB'); l.new(sp.outputs[2], r.inputs[0])
    e = r.color_ramp.elements; e[0].position = 0; e[0].color = (*low, 1); e[1].position = .6; e[1].color = (*top, 1); l.new(r.outputs[0], bg.inputs[0])
PANO = 2.6
exec(open(f'{HERE}/shared.py').read())
exec(open(f'{HERE}/{PLACE}.py').read())
sc.render.film_transparent = False

# --- the game's camera -------------------------------------------------------
X, Y, Z, O = (0.942755, 0.0, 0.333487), (0.193768, 0.813878, -0.547774), (-0.271418, 0.581035, 0.767288), (-2.465976, 26.39102, 38.06626)
g = lambda v: Vector((v[0], -v[2], v[1]))
cam = bpy.data.cameras.new('c'); co = bpy.data.objects.new('c', cam); sc.collection.objects.link(co); sc.camera = co
R = Matrix((g(X), g(Y), g(Z))).transposed(); co.matrix_world = Matrix.Translation(g(O)) @ R.to_4x4()
cam.sensor_fit = 'VERTICAL'; cam.angle_y = math.radians(26); cam.clip_end = 900
sc.render.engine = 'CYCLES'; cy = sc.cycles; cy.device = 'CPU'; cy.samples = SAMP; cy.use_denoising = True; cy.denoiser = 'OPENIMAGEDENOISE'; cy.use_adaptive_sampling = True; cy.adaptive_threshold = .02
cy.max_bounces = 6; cy.diffuse_bounces = 3; cy.glossy_bounces = 3; cy.transmission_bounces = 6; cy.transparent_max_bounces = 12; cy.sample_clamp_indirect = 6; cy.caustics_reflective = cy.caustics_refractive = False
sc.render.resolution_x = W; sc.render.resolution_y = W*9//16; sc.render.resolution_percentage = 100
sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = globals().get('LOOK', 'AgX - Medium High Contrast'); sc.view_settings.exposure = globals().get('EXPOSURE', 0.)
sc.render.image_settings.file_format = 'PNG'; sc.render.filepath = f'{OUT}/out/{PLACE}.png'
sc.render.image_settings.file_format = 'OPEN_EXR'; sc.render.image_settings.color_depth = '16'
def shoot(path): sc.render.filepath = path; bpy.ops.render.render(write_still=True)
def pixels(path):
    im = bpy.data.images.load(path); im.colorspace_settings.name = 'Non-Color'; w, h = im.size; a = np.empty(w*h*4, np.float32); im.pixels.foreach_get(a); bpy.data.images.remove(im); return a.reshape(h, w, 4)[::-1, :, :3]
print('built', round(time.time()-T0), flush=True)
D = f'{OUT}/out/{PLACE}'; os.makedirs(D, exist_ok=True)
shoot(D+'/plate.exr'); a = pixels(D+'/plate.exr')
# Eight bits are enough when the bright end is pressed together: the game undoes it.
from PIL import Image
Image.fromarray(np.uint8(np.clip((np.clip(a, 0, 8)/8)**(1/2.6)*255+rng.random(a.shape), 0, 255))).save(D+'/plate.png')
print('plate', round(time.time()-T0), flush=True)
# Where every point is, so that the game can put things in front, behind and in the shade.
def positions():
    N, K = 480, 270; m = bpy.data.materials.new('at'); m.use_nodes = True; n = m.node_tree.nodes; l = m.node_tree.links; n.clear()
    ge = n.new('ShaderNodeNewGeometry'); ad = n.new('ShaderNodeVectorMath'); ad.operation = 'ADD'; ad.inputs[1].default_value = (500, 500, 500); l.new(ge.outputs['Position'], ad.inputs[0]); em = n.new('ShaderNodeEmission'); l.new(ad.outputs[0], em.inputs[0]); o = n.new('ShaderNodeOutputMaterial'); l.new(em.outputs[0], o.inputs[0])
    vl = sc.view_layers[0]; vl.material_override = m; keep = cy.samples, cy.use_denoising, cy.pixel_filter_type, cy.filter_width, sc.render.resolution_x, sc.render.resolution_y, cy.sample_clamp_indirect
    cy.samples = 1; cy.use_denoising = False; cy.pixel_filter_type = 'BOX'; cy.filter_width = .01; sc.render.resolution_x, sc.render.resolution_y = N, K; cd = sc.render.image_settings.color_depth; sc.render.image_settings.color_depth = '32'
    lamps = [o for o in sc.objects if o.type == 'LIGHT']; [setattr(o, 'hide_render', True) for o in lamps]
    shoot(D+'/at.exr'); a = pixels(D+'/at.exr'); [setattr(o, 'hide_render', False) for o in lamps]
    vl.material_override = None; cy.samples, cy.use_denoising, cy.pixel_filter_type, cy.filter_width, sc.render.resolution_x, sc.render.resolution_y, _ = keep; sc.render.image_settings.color_depth = cd
    q = a-500; miss = a.max(-1) < 60; P = np.stack([q[..., 0], q[..., 2], -q[..., 1]], -1); P[miss] = (9, -60, -300); P.astype(np.float32).tofile(D+'/points.f32')
positions(); print('points', round(time.time()-T0), flush=True)
# What stands round the room, for its light and for what mirrors it.
cam.type = 'PANO'; cam.panorama_type = 'EQUIRECTANGULAR'; co.matrix_world = Matrix.Translation(g((9, PANO, 6))) @ Matrix.Rotation(math.pi/2, 4, 'X')
sc.render.resolution_x = 1024; sc.render.resolution_y = 512; cy.samples = max(16, SAMP//2); shoot(D+'/around.exr'); print('done', round(time.time()-T0), flush=True)
