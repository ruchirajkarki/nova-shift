"""The Flat's backdrop: a slot canyon of layered slate, lit from high up on the left."""
import bpy,sys,numpy as np,math,time
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from noise import *
RES=int(sys.argv[1]);SAMP=int(sys.argv[2]);OUT=sys.argv[3]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
def grid(name,P,mat):
    h,w=P.shape[:2]
    me=bpy.data.meshes.new(name)
    v=P.reshape(-1,3)
    idx=np.arange(h*w).reshape(h,w)
    f=np.stack([idx[:-1,:-1],idx[:-1,1:],idx[1:,1:],idx[1:,:-1]],-1).reshape(-1,4)
    me.vertices.add(len(v));me.vertices.foreach_set('co',v.astype(np.float32).ravel())
    me.loops.add(f.size);me.loops.foreach_set('vertex_index',f.ravel().astype(np.int32))
    me.polygons.add(len(f));me.polygons.foreach_set('loop_start',np.arange(0,f.size,4,dtype=np.int32));me.polygons.foreach_set('loop_total',np.full(len(f),4,dtype=np.int32))
    me.polygons.foreach_set('use_smooth',np.ones(len(f),bool))
    me.update();me.validate()
    o=bpy.data.objects.new(name,me);sc.collection.objects.link(o);me.materials.append(mat);return o
def strata(P,scale=1.,seed=0):
    """How far each point sticks out: hard and soft beds, bent a little, broken by joints."""
    warp=fbm(P*np.array([.035,.05,.035])*1.0,3,seed+3)*3.2
    y=P[...,1]*scale+warp+P[...,0]*.05
    q=np.stack([np.zeros_like(y),y*.55,np.zeros_like(y)],-1)
    beds=value(q,seed+11)*.9+value(q*3.1,seed+12)*.55+value(q*9.7,seed+13)*.22+value(q*27.,seed+14)*.07
    big=fbm(P*np.array([.06,.03,.06]),4,seed+21)
    fine=fbm(P*np.array([.7,2.2,.7]),5,seed+31)*.16+fbm(P*4.1,4,seed+41)*.05
    d1,d2,_=worley(P*np.array([.17,.10,.17]),seed+51)
    joint=np.clip((d2-d1)/.09,0,1)
    return beds*.62+big*3.6+fine-(1-joint)*.5
def mat(name,a,b,c,rough=.72):
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links
    bs=n['Principled BSDF'];bs.inputs['Roughness'].default_value=rough;bs.inputs['Specular IOR Level'].default_value=.45
    geo=n.new('ShaderNodeNewGeometry');sep=n.new('ShaderNodeSeparateXYZ');l.new(geo.outputs['Position'],sep.inputs[0])
    no=n.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=.09;no.inputs['Detail'].default_value=9;l.new(geo.outputs['Position'],no.inputs['Vector'])
    ad=n.new('ShaderNodeMath');ad.operation='MULTIPLY_ADD';l.new(no.outputs['Fac'],ad.inputs[0]);ad.inputs[1].default_value=9;l.new(sep.outputs['Y'],ad.inputs[2])
    cx=n.new('ShaderNodeCombineXYZ');l.new(ad.outputs[0],cx.inputs[1])
    st=n.new('ShaderNodeTexNoise');st.inputs['Scale'].default_value=.62;st.inputs['Detail'].default_value=8;st.inputs['Roughness'].default_value=.72;l.new(cx.outputs[0],st.inputs['Vector'])
    r=n.new('ShaderNodeValToRGB');l.new(st.outputs['Fac'],r.inputs[0]);e=r.color_ramp.elements
    e[0].position=.3;e[0].color=(*a,1);e[1].position=.72;e[1].color=(*c,1);k=e.new(.5);k.color=(*b,1)
    pt=n.new('ShaderNodeNewGeometry');mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=.8
    cr=n.new('ShaderNodeValToRGB');l.new(pt.outputs['Pointiness'],cr.inputs[0]);cr.color_ramp.elements[0].position=.44;cr.color_ramp.elements[0].color=(.28,.28,.3,1);cr.color_ramp.elements[1].position=.56;cr.color_ramp.elements[1].color=(1.35,1.3,1.22,1)
    l.new(r.outputs[0],mx.inputs[6]);l.new(cr.outputs[0],mx.inputs[7]);l.new(mx.outputs[2],bs.inputs['Base Color'])
    fn=n.new('ShaderNodeTexNoise');fn.inputs['Scale'].default_value=5.5;fn.inputs['Detail'].default_value=10;l.new(geo.outputs['Position'],fn.inputs['Vector'])
    bu=n.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.4;bu.inputs['Distance'].default_value=.08;l.new(fn.outputs['Fac'],bu.inputs['Height']);l.new(bu.outputs[0],bs.inputs['Normal'])
    return m
slate=mat('slate',(.028,.04,.052),(.085,.105,.12),(.21,.215,.21))
q=.55 if RES<700 else 1.
# In the game's own axes: x right, y up, z towards us. The canyon runs away from us and bends.
def wall(name,side,seed,z0,z1,open_):
    nz=int(620*q);ny=int(900*q)
    z=np.linspace(z0,z1,nz);y=np.linspace(-75,70,ny)
    Y,Z=np.meshgrid(y,z,indexing='ij')
    mid=5.5*np.clip(-(Z-14)/40,0,1)+(np.sin(Z*.045+.9)*7+np.sin(Z*.021+.4)*5)*np.clip(-(Z+4)/40,0,1)
    lean=np.sin(Y*.045+Z*.03+seed)*3.2
    X=mid+side*(open_(Z)+np.abs(Y-6)*.05)+lean
    P=np.stack([X,Y,Z],-1)
    d=strata(P,1.,seed)
    P[...,0]-=side*d*1.15
    P[...,2]+=fbm(P*.12,3,seed+77)*.8
    return grid(name,P if side<0 else P[:,::-1],slate)
wall('left',-1,1,-150,14,lambda Z:15+np.clip(Z+52,0,90)**1.3*.075)
wall('right',1,5,-150,14,lambda Z:15+np.clip(Z+52,0,90)**1.3*.075)
# A far bend closes the view.
ny,nx=int(500*q),int(500*q)
Y,X=np.meshgrid(np.linspace(-75,80,ny),np.linspace(-60,60,nx),indexing='ij')
P=np.stack([X,Y,np.full_like(X,-118.)],-1);P[...,2]+=strata(P,1.,9)*2.2
grid('far',P,slate)
# Boulders wedged high up between the walls, as in real slot canyons.
rng=np.random.default_rng(3)
def boulder(at,r,seed):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=6 if q==1 else 5,radius=1)
    o=bpy.context.object;me=o.data;v=np.empty(len(me.vertices)*3,np.float32);me.vertices.foreach_get('co',v);v=v.reshape(-1,3).astype(float)
    n=1+fbm(v*1.1+seed,4,seed)*.5+fbm(v*4+seed,4,seed+3)*.1
    v=v*n[:,None]*np.array([1.2,.8,1.])*r
    me.vertices.foreach_set('co',(v).astype(np.float32).ravel());me.update();o.location=at;me.materials.append(slate)
    me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool))
for at,r,s in [((-15,-34,-30),10,5),((14,-36,-20),11,8)]: boulder(at,r,s)
# Light: a hard sky opening above, and soft blue from everywhere.
w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.16,.30,.42,1);w.node_tree.nodes['Background'].inputs[1].default_value=.35
def spot(at,to,power,size,col,blend=.4,rad=1.5):
    d=bpy.data.lights.new('s','SPOT');d.energy=power;d.spot_size=math.radians(size);d.spot_blend=blend;d.color=col;d.shadow_soft_size=rad
    o=bpy.data.objects.new('s',d);sc.collection.objects.link(o);o.location=at
    from mathutils import Vector
    o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler()
spot((-29,96,-78),(14,-10,-62),1.1e7,15,(1,.9,.74))
spot((-10,98,-30),(6,2,-30),1.5e6,13,(1,.92,.8))
spot((22,90,-112),(-6,0,-96),4e6,26,(.75,.9,1))
# What the beams throw back on the near walls: broad, weak, from inside the canyon.
def area(at,to,power,size,col):
    from mathutils import Vector
    d=bpy.data.lights.new('a','AREA');d.energy=power;d.size=size;d.color=col
    o=bpy.data.objects.new('a',d);sc.collection.objects.link(o);o.location=at;o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler()
    o.visible_volume_scatter=False
area((4,40,-30),(-26,0,-6),3.2e4,16,(1,.86,.68))
area((-6,36,-26),(28,0,-6),2.2e4,16,(.62,.82,1))
area((0,-34,10),(0,20,-40),2.2e4,30,(.3,.55,.8))
# Haze that the light can be seen in.
bpy.ops.mesh.primitive_cube_add(size=1);c=bpy.context.object;c.scale=(150,150,190);c.location=(0,8,-70)
m=bpy.data.materials.new('haze');m.use_nodes=True;nt=m.node_tree;nt.nodes.clear();o=nt.nodes.new('ShaderNodeOutputMaterial')
v=nt.nodes.new('ShaderNodeVolumePrincipled');v.inputs['Color'].default_value=(.75,.86,.95,1);v.inputs['Density'].default_value=.0062;v.inputs['Anisotropy'].default_value=.35;nt.links.new(v.outputs[0],o.inputs['Volume']);c.data.materials.append(m)
cam=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cam);sc.collection.objects.link(co);co.location=(0,7,72);cam.lens_unit='FOV'
# The picture stands 16 behind the room and is 56 across.
cam.angle=2*math.atan(28/88.);cam.clip_end=900;sc.camera=co
sc.render.engine='CYCLES';cy=sc.cycles;cy.samples=SAMP;cy.use_denoising=True;cy.denoiser='OPENIMAGEDENOISE';cy.max_bounces=5;cy.volume_bounces=1;cy.use_adaptive_sampling=True;cy.adaptive_threshold=.03
cy.volume_step_rate=4 if hasattr(cy,'volume_step_rate') else 1
sc.render.resolution_x=sc.render.resolution_y=RES;sc.render.filepath=OUT;sc.view_settings.view_transform='AgX';sc.view_settings.look='AgX - Medium High Contrast'
sc.render.image_settings.file_format='PNG'
t=time.time();bpy.ops.render.render(write_still=True);print('took',time.time()-t)
