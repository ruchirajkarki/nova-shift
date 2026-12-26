"""What every place is made with: noise, shapes, materials written down shortly, and the
bakes. A place is lit once in Blender, the slow way, and the game only lays the pictures on.
Game (x, y up, z towards us) is Blender (x, -z, y).

    pip install bpy; python court.py <out folder> [samples]
"""

import bpy, sys, math, os
import numpy as np
from mathutils import Matrix, Vector, noise as mn

HERE = os.path.dirname(os.path.abspath(__file__))
rng = np.random.default_rng(5)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
# Where the sun of the place stands, seen from the room.
KEY = (-0.46, 0.79, 0.41)


# --- noise -------------------------------------------------------------------
def hsh(ix, iy, s):
    n = (ix.astype(np.int64) * 374761393 + iy.astype(np.int64) * 668265263 + s * 1442695040) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((n ^ (n >> 16)) & 0xFFFF) / 65535.0


def vn(x, y, s=0):
    ix, iy = np.floor(x), np.floor(y)
    fx, fy = x - ix, y - iy
    fx, fy = fx * fx * fx * (fx * (fx * 6 - 15) + 10), fy * fy * fy * (fy * (fy * 6 - 15) + 10)
    a, b, c, d = hsh(ix, iy, s), hsh(ix + 1, iy, s), hsh(ix, iy + 1, s), hsh(ix + 1, iy + 1, s)
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fb(x, y, o=5, s=0, g=0.5):
    t = 0
    a = 1
    n = 0
    for i in range(o):
        t = t + a * vn(x * 2**i + i * 17.3, y * 2**i - i * 9.1, s + i)
        n += a
        a *= g
    return t / n


def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


# --- building ----------------------------------------------------------------
def mesh(name, V, F, mat, smooth=True, col=None, uv=None):
    V = np.asarray(V, np.float32)
    F = np.asarray(F, np.int32)
    me = bpy.data.meshes.new(name)
    V = np.stack([V[:, 0], -V[:, 2], V[:, 1]], 1)
    k = F.shape[1]
    me.vertices.add(len(V))
    me.vertices.foreach_set("co", V.ravel())
    me.loops.add(F.size)
    me.loops.foreach_set("vertex_index", F.ravel())
    me.polygons.add(len(F))
    me.polygons.foreach_set("loop_start", np.arange(0, F.size, k, dtype=np.int32))
    me.polygons.foreach_set("use_smooth", np.full(len(F), smooth))
    if col is not None:
        a = me.color_attributes.new("c", "FLOAT_COLOR", "POINT")
        a.data.foreach_set("color", np.asarray(col, np.float32).ravel())
    me.update()
    me.validate()
    o = bpy.data.objects.new(name, me)
    sc.collection.objects.link(o)
    me.materials.append(mat)
    return o


def grid(name, x0, x1, z0, z1, step, h, mat, col=None):
    x = np.arange(x0, x1 + step, step)
    z = np.arange(z0, z1 + step, step)
    X, Z = np.meshgrid(x, z)
    Y = h(X, Z)
    n, m = X.shape
    i = np.arange(n * m).reshape(n, m)
    F = np.stack([i[:-1, :-1], i[1:, :-1], i[1:, 1:], i[:-1, 1:]], -1).reshape(-1, 4)
    return mesh(
        name,
        np.stack([X, Y, Z], -1).reshape(-1, 3),
        F,
        mat,
        True,
        None if col is None else col(X, Z, Y).reshape(-1, 4),
    )


def copy(o, p, r=(0, 0, 0), s=1.0):
    c = bpy.data.objects.new(o.name, o.data)
    sc.collection.objects.link(c)
    c.location = (p[0], -p[2], p[1])
    c.rotation_euler = r
    c.scale = (s,) * 3 if np.isscalar(s) else s
    return c


def hide(o):
    o.hide_render = True
    return o


def icos(sub):
    import bmesh

    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1)
    V = np.array([v.co[:] for v in bm.verts])
    F = np.array([[v.index for v in f.verts] for f in bm.faces])
    bm.free()
    return V, F


# --- stuff -------------------------------------------------------------------
IM = {}


def img(n, data=False):
    k = (n, data)
    if k not in IM:
        IM[k] = bpy.data.images.load(f"{HERE}/tiles/{n}.png", check_existing=False)
        IM[k].colorspace_settings.name = "Non-Color" if data else "sRGB"
    return IM[k]


class M:
    """A material written down shortly."""

    def __init__(s, name, rough=0.8, **kw):
        s.m = bpy.data.materials.new(name)
        s.m.use_nodes = True
        s.n = s.m.node_tree.nodes
        s.l = s.m.node_tree.links
        s.b = s.n["Principled BSDF"]
        s.b.inputs["Roughness"].default_value = rough
        for k, v in kw.items():
            s.b.inputs[k.replace("_", " ")].default_value = v
        s.g = s.n.new("ShaderNodeNewGeometry")
        s.pos = s.g.outputs["Position"]
        s.oi = s.n.new("ShaderNodeObjectInfo")

    def node(s, t, **kw):
        x = s.n.new("ShaderNode" + t)
        for k, v in kw.items():
            setattr(x, k, v)
        return x

    def link(s, a, b):
        s.l.new(a, b)

    def own(s):
        s.pos = s.node("TexCoord").outputs["Object"]
        return s

    def tile(s, n, across, bump=1.0, turn=0.0):
        mp = s.node("Mapping")
        mp.inputs["Scale"].default_value = (1 / across,) * 3
        mp.inputs["Rotation"].default_value = (0, 0, turn)
        s.link(s.pos, mp.inputs[0])
        a = s.node("TexImage", image=img(n), projection="BOX", projection_blend=0.25)
        b = s.node("TexImage", image=img(n + "-n", True), projection="BOX", projection_blend=0.25)
        s.link(mp.outputs[0], a.inputs[0])
        s.link(mp.outputs[0], b.inputs[0])
        return a.outputs[0], b.outputs[0]

    def noise(s, scale, detail=6, rough=0.55, warp=0.0, stretch=None):
        t = s.node("TexNoise")
        t.inputs["Scale"].default_value = scale
        t.inputs["Detail"].default_value = detail
        t.inputs["Roughness"].default_value = rough
        t.inputs["Distortion"].default_value = warp
        p = s.pos
        if stretch:
            mp = s.node("Mapping")
            mp.inputs["Scale"].default_value = stretch
            s.link(p, mp.inputs[0])
            p = mp.outputs[0]
        s.link(p, t.inputs["Vector"])
        return t.outputs["Fac"]

    def ramp(s, f, *stops):
        r = s.node("ValToRGB")
        s.link(f, r.inputs[0])
        e = r.color_ramp.elements
        while len(e) < len(stops):
            e.new(0.5)
        for q, (p, c) in zip(e, stops):
            q.position = p
            q.color = (*c, 1) if not np.isscalar(c) else (c, c, c, 1)
        return r.outputs[0]

    def mix(s, f, a, b, mode="MIX"):
        x = s.node("Mix", data_type="RGBA", blend_type=mode)
        for v, i in ((f, 0), (a, 6), (b, 7)):
            if isinstance(v, (int, float)):
                x.inputs[i].default_value = v if i == 0 else (v, v, v, 1)
            elif isinstance(v, tuple):
                x.inputs[i].default_value = (*v, 1)
            else:
                s.link(v, x.inputs[i])
        return x.outputs[2]

    def math(s, op, a, b=0.0, c=None):
        x = s.node("Math", operation=op)
        for i, v in enumerate((a, b, c)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                x.inputs[i].default_value = v
            else:
                s.link(v, x.inputs[i])
        return x.outputs[0]

    def up(s):
        x = s.node("SeparateXYZ")
        s.link(s.g.outputs["Normal"], x.inputs[0])
        return x.outputs[2]

    def sep(s, v):
        x = s.node("SeparateXYZ")
        s.link(v, x.inputs[0])
        return x.outputs

    def attr(s):
        x = s.node("VertexColor", layer_name="c")
        y = s.node("SeparateColor")
        s.link(x.outputs[0], y.inputs[0])
        return y.outputs

    def hsv(s, c, h=0.5, sa=1.0, v=1.0):
        x = s.node("HueSaturation")
        x.inputs["Hue"].default_value = h
        x.inputs["Saturation"].default_value = sa
        x.inputs["Value"].default_value = v
        s.link(c, x.inputs["Color"])
        return x.outputs[0]

    def put(s, col=None, nrm=None, strength=1.0, height=None, dist=0.05, rough=None):
        if col is not None:
            s.link(col, s.b.inputs["Base Color"])
        o = None
        if nrm is not None:
            # Box laid pictures lean in the room's own axes, near enough for small bumps.
            nm = s.node("NormalMap")
            nm.inputs["Strength"].default_value = strength
            s.link(nrm, nm.inputs["Color"])
            x = s.node("Bump")
            x.inputs["Distance"].default_value = 0.12 * strength
            bw = s.node("RGBToBW")
            q = s.node("SeparateColor")
            s.link(nrm, q.inputs[0])
            o = None
        if height is not None:
            x = s.node("Bump")
            x.inputs["Distance"].default_value = dist
            x.inputs["Strength"].default_value = 1.0
            s.link(height, x.inputs["Height"])
            if o:
                s.link(o, x.inputs["Normal"])
            o = x.outputs[0]
        if o:
            s.link(o, s.b.inputs["Normal"])
        if rough is not None:
            s.link(rough, s.b.inputs["Roughness"])
        return s.m

    def lum(s, c):
        x = s.node("RGBToBW")
        s.link(c, x.inputs[0])
        return x.outputs[0]


def sun(d, power, colour, size):
    """d points from the room towards the sun, in the game's axes."""
    l = bpy.data.lights.new("sun", "SUN")
    l.energy = power
    l.color = colour
    l.angle = math.radians(size)
    o = bpy.data.objects.new("sun", l)
    sc.collection.objects.link(o)
    o.rotation_euler = (-Vector((d[0], -d[2], d[1]))).to_track_quat("-Z", "Y").to_euler()


def lamp(at, power, colour, size):
    l = bpy.data.lights.new("lamp", "POINT")
    l.energy = power
    l.color = colour
    l.shadow_soft_size = size
    o = bpy.data.objects.new("lamp", l)
    sc.collection.objects.link(o)
    o.location = (at[0], -at[2], at[1])


def air(top, low, power=1.0):
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    n = w.node_tree.nodes
    l = w.node_tree.links
    bg = n["Background"]
    bg.inputs[1].default_value = power
    tc = n.new("ShaderNodeTexCoord")
    sp = n.new("ShaderNodeSeparateXYZ")
    l.new(tc.outputs["Generated"], sp.inputs[0])
    r = n.new("ShaderNodeValToRGB")
    l.new(sp.outputs[2], r.inputs[0])
    e = r.color_ramp.elements
    e[0].position = 0
    e[0].color = (*low, 1)
    e[1].position = 0.6
    e[1].color = (*top, 1)
    l.new(r.outputs[0], bg.inputs[0])


# --- bakes -------------------------------------------------------------------
sc.render.engine = "CYCLES"
cy = sc.cycles
cy.device = "CPU"
cy.use_denoising = False
cy.max_bounces = 5
cy.diffuse_bounces = 3
cy.glossy_bounces = 2
cy.sample_clamp_indirect = 6
cy.caustics_reflective = cy.caustics_refractive = False
sc.render.bake.margin = 6
sc.render.bake.use_clear = True


def uv(o, at, name="bake"):
    """at: one (u, v) for each corner of each face, or for each point."""
    me = o.data
    l = me.uv_layers.new(name=name)
    at = np.asarray(at, np.float32)
    if len(at) == len(me.vertices):
        i = np.empty(len(me.loops), np.int32)
        me.loops.foreach_get("vertex_index", i)
        at = at[i]
    l.data.foreach_set("uv", at.ravel())
    me.uv_layers.active = l
    return o


def bake(o, w, h, kind, samples, passes=None, high=None, reach=0.4):
    """A linear picture, first row at the top."""
    im = bpy.data.images.new("bake", w, h, float_buffer=True)
    im.colorspace_settings.name = "Non-Color"
    for m in {s.material for s in o.material_slots}:
        n = m.node_tree.nodes
        t = n.new("ShaderNodeTexImage")
        t.image = im
        n.active = t
    for x in sc.objects:
        x.select_set(False)
    if high:
        high.hide_render = False
        high.select_set(True)
    o.hide_render = False
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    cy.samples = samples
    kw = {"pass_filter": passes} if passes else {}
    bpy.ops.object.bake(
        type=kind, use_selected_to_active=bool(high), cage_extrusion=reach if high else 0, **kw
    )
    a = np.empty(w * h * 4, np.float32)
    im.pixels.foreach_get(a)
    return a.reshape(h, w, 4)[::-1, :, :3]


def bake_points(o, samples, kind="COMBINED"):
    """The light on every point of a shape, as linear colours."""
    me = o.data
    a = me.color_attributes.new("light", "FLOAT_COLOR", "POINT")
    me.color_attributes.active_color = a
    for x in sc.objects:
        x.select_set(False)
    o.hide_render = False
    o.select_set(True)
    bpy.context.view_layer.objects.active = o
    cy.samples = samples
    bpy.ops.object.bake(type=kind, target="VERTEX_COLORS")
    c = np.empty(len(me.vertices) * 4, np.float32)
    a.data.foreach_get("color", c)
    return c.reshape(-1, 4)[:, :3]


def quiet(a, w=1, times=1):
    """Smooths what little noise a bake leaves, and keeps its edges."""
    for _ in range(times):
        s = np.zeros_like(a)
        k = np.zeros(a.shape[:2] + (1,))
        g = np.log(a.mean(-1, keepdims=True) + 0.02)
        for y in range(-w, w + 1):
            for x in range(-w, w + 1):
                b = np.roll(a, (y, x), (0, 1))
                q = np.roll(g, (y, x), (0, 1))
                f = np.exp(-(x * x + y * y) / (w * w + 0.5) - ((q - g) / 0.16) ** 2)
                s += b * f
                k += f
        a = s / k
    return a


def squeeze(a, most):
    """Light in eight bits: the game takes the square of it times `most`."""
    return np.uint8(np.clip(np.sqrt(np.clip(a / most, 0, 1)) * 255 + rng.random(a.shape) * 0.99, 0, 255))


def srgb(a):
    a = np.clip(a, 0, 1)
    return np.uint8(np.where(a < 0.0031308, a * 12.92, 1.055 * a ** (1 / 2.4) - 0.055) * 255 + 0.5)


def save(a, path, q=88):
    from PIL import Image

    Image.fromarray(a).save(path, quality=q, method=6)
    print(os.path.basename(path), a.shape, os.path.getsize(path) // 1024, "KB", flush=True)


def shape(o):
    """Points and faces of three, in the game's axes."""
    me = o.data
    me.calc_loop_triangles()
    V = np.empty(len(me.vertices) * 3, np.float32)
    me.vertices.foreach_get("co", V)
    V = V.reshape(-1, 3)
    F = np.empty(len(me.loop_triangles) * 3, np.int32)
    me.loop_triangles.foreach_get("vertices", F)
    return np.stack([V[:, 0], V[:, 2], -V[:, 1]], 1), F.reshape(-1, 3)


def only(V, F):
    """Just the points that these faces use."""
    k, i = np.unique(F, return_inverse=True)
    return V[k], i.reshape(F.shape)


def once(path, make):
    """Keeps what took long to bake, for the next time the script runs."""
    if not os.path.exists(path):
        np.save(path, make())
    return np.load(path)


class Shapes:
    """The shapes of a place, written down as one glb. A shape's name begins with the picture it
    wears, and it stands once at each of its spots."""

    def __init__(s):
        s.bin = b""
        s.views = []
        s.accessors = []
        s.meshes = []
        s.nodes = []

    def data(s, a, kind, target, **kw):
        s.bin += b"\0" * (-len(s.bin) % 4)
        s.views.append({"buffer": 0, "byteOffset": len(s.bin), "byteLength": a.nbytes, "target": target})
        s.bin += a.tobytes()
        s.accessors.append(
            {
                "bufferView": len(s.views) - 1,
                "componentType": {"f": 5126, "u1": 5121, "u2": 5123, "u4": 5125}[
                    a.dtype.kind if a.dtype.kind == "f" else a.dtype.str[1:]
                ],
                "count": len(a),
                "type": kind,
                **kw,
            }
        )
        return len(s.accessors) - 1

    def put(s, name, V, F, spots=((0, 0, 0),), uv=None, light=None, most=2.5):
        V = np.asarray(V, np.float32)
        F = np.asarray(F).ravel()
        at = {"POSITION": s.data(V, "VEC3", 34962, min=V.min(0).tolist(), max=V.max(0).tolist())}
        if uv is not None:
            at["TEXCOORD_0"] = s.data(np.asarray(uv, np.float32), "VEC2", 34962)
        if light is not None:
            c = np.sqrt(np.clip(np.asarray(light) / most, 0, 1)) * 255
            at["COLOR_0"] = s.data(
                np.uint8(np.c_[c, np.full(len(c), 255)] + 0.5), "VEC4", 34962, normalized=True
            )
        s.meshes.append(
            {
                "name": name,
                "primitives": [
                    {
                        "attributes": at,
                        "indices": s.data(
                            F.astype(np.uint16 if len(V) < 65536 else np.uint32), "SCALAR", 34963
                        ),
                    }
                ],
            }
        )
        for i, p in enumerate(spots):
            s.nodes.append(
                {"name": f"{name}-{i}", "mesh": len(s.meshes) - 1, "translation": [float(q) for q in p]}
            )
        print(name, len(V), "points", len(F) // 3, "faces", len(spots), "times", flush=True)

    def save(s, path):
        import json, struct

        j = json.dumps(
            {
                "asset": {"version": "2.0"},
                "scene": 0,
                "scenes": [{"nodes": list(range(len(s.nodes)))}],
                "nodes": s.nodes,
                "meshes": s.meshes,
                "accessors": s.accessors,
                "bufferViews": s.views,
                "buffers": [{"byteLength": len(s.bin)}],
            }
        ).encode()
        j += b" " * (-len(j) % 4)
        b = s.bin + b"\0" * (-len(s.bin) % 4)
        with open(path, "wb") as f:
            f.write(
                struct.pack("<4sII", b"glTF", 2, 28 + len(j) + len(b))
                + struct.pack("<I4s", len(j), b"JSON")
                + j
                + struct.pack("<I4s", len(b), b"BIN\0")
                + b
            )
        print(os.path.basename(path), os.path.getsize(path) // 1024, "KB", flush=True)
