"""The places behind the Deep and the Open, all the way round: what a camera standing where
the room is would see, from straight down to a little above level. Lit the slow way, once."""
import bpy,sys,numpy as np,math,time
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from noise import *
from mathutils import Vector
WHICH=sys.argv[1];W=int(sys.argv[2]);SAMP=int(sys.argv[3]);OUT=sys.argv[4]
LOW,HIGH=-72,24
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
t0=time.time()
def grid(name,P,mat):
    h,w=P.shape[:2];me=bpy.data.meshes.new(name);v=P.reshape(-1,3);idx=np.arange(h*w).reshape(h,w)
    f=np.stack([idx[:-1,:-1],idx[:-1,1:],idx[1:,1:],idx[1:,:-1]],-1).reshape(-1,4)
    me.vertices.add(len(v));me.vertices.foreach_set('co',v.astype(np.float32).ravel());me.loops.add(f.size);me.loops.foreach_set('vertex_index',f.ravel().astype(np.int32))
    me.polygons.add(len(f));me.polygons.foreach_set('loop_start',np.arange(0,f.size,4,dtype=np.int32));me.polygons.foreach_set('loop_total',np.full(len(f),4,dtype=np.int32))
    me.polygons.foreach_set('use_smooth',np.ones(len(f),bool));me.update();me.validate()
    o=bpy.data.objects.new(name,me);sc.collection.objects.link(o);me.materials.append(mat);return o
def rock(name,a,b,c,flat=None,rough=.8,scale=1.):
    """Bare rock, darker in its hollows, with something paler lying where it is flat."""
    m=bpy.data.materials.new(name);m.use_nodes=True;n=m.node_tree.nodes;l=m.node_tree.links;bs=n['Principled BSDF'];bs.inputs['Roughness'].default_value=rough
    geo=n.new('ShaderNodeNewGeometry');no=n.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=.05*scale;no.inputs['Detail'].default_value=10;no.inputs['Roughness'].default_value=.65;l.new(geo.outputs['Position'],no.inputs['Vector'])
    r=n.new('ShaderNodeValToRGB');l.new(no.outputs['Fac'],r.inputs[0]);e=r.color_ramp.elements;e[0].position=.33;e[0].color=(*a,1);e[1].position=.68;e[1].color=(*c,1);k=e.new(.5);k.color=(*b,1)
    cr=n.new('ShaderNodeValToRGB');l.new(geo.outputs['Pointiness'],cr.inputs[0]);cr.color_ramp.elements[0].position=.45;cr.color_ramp.elements[0].color=(.3,.3,.32,1);cr.color_ramp.elements[1].position=.56;cr.color_ramp.elements[1].color=(1.3,1.27,1.2,1)
    mx=n.new('ShaderNodeMix');mx.data_type='RGBA';mx.blend_type='MULTIPLY';mx.inputs[0].default_value=.8;l.new(r.outputs[0],mx.inputs[6]);l.new(cr.outputs[0],mx.inputs[7]);out=mx.outputs[2]
    if flat:
        sp=n.new('ShaderNodeSeparateXYZ');l.new(geo.outputs['Normal'],sp.inputs[0]);n2=n.new('ShaderNodeTexNoise');n2.inputs['Scale'].default_value=.22*scale;n2.inputs['Detail'].default_value=8;l.new(geo.outputs['Position'],n2.inputs['Vector'])
        ad=n.new('ShaderNodeMath');ad.operation='MULTIPLY_ADD';l.new(n2.outputs['Fac'],ad.inputs[0]);ad.inputs[1].default_value=.55;l.new(sp.outputs['Y'],ad.inputs[2])
        rr=n.new('ShaderNodeValToRGB');l.new(ad.outputs[0],rr.inputs[0]);rr.color_ramp.elements[0].position=flat[1];rr.color_ramp.elements[1].position=flat[1]+.12
        m2=n.new('ShaderNodeMix');m2.data_type='RGBA';l.new(rr.outputs[0],m2.inputs[0]);l.new(out,m2.inputs[6]);m2.inputs[7].default_value=(*flat[0],1);out=m2.outputs[2]
    l.new(out,bs.inputs['Base Color'])
    fn=n.new('ShaderNodeTexNoise');fn.inputs['Scale'].default_value=1.6*scale;fn.inputs['Detail'].default_value=9;l.new(geo.outputs['Position'],fn.inputs['Vector']);bu=n.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.5;bu.inputs['Distance'].default_value=.4/scale;l.new(fn.outputs['Fac'],bu.inputs['Height']);l.new(bu.outputs[0],bs.inputs['Normal'])
    return m
def sun(d,p,c,size):
    s=bpy.data.lights.new('s','SUN');s.energy=p;s.color=c;s.angle=math.radians(size);o=bpy.data.objects.new('s',s);sc.collection.objects.link(o);o.rotation_euler=(-Vector(d)).to_track_quat('-Z','Y').to_euler()
def sky(c,p):
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;return w
def polar(n_a,n_r,r0,r1):
    a=np.linspace(0,2*np.pi,n_a+1);r=r0*(r1/r0)**np.linspace(0,1,n_r);R,A=np.meshgrid(r,a,indexing='ij');return R*np.cos(A),R*np.sin(A),R
q=W/4096
if WHICH=='deep':
    # A drowned field of basalt columns, seen from high over it, going down into green mist.
    X,Z,R=polar(int(3600*max(q,.35)),int(1500*max(q,.35)),9,620)
    warp=np.stack([X,np.zeros_like(X),Z],-1);p=warp/7.5
    p[...,0]+=fbm(warp*.05,2,1)*.35;p[...,2]+=fbm(warp*.05,2,2)*.35
    d1,d2,idc=worley(np.stack([p[...,0],np.zeros_like(X)+.5,p[...,2]],-1)*np.array([1,0,1])+np.array([0,.5,0]),3)
    gap=np.clip((d2-d1)/.07,0,1);gap=gap*gap*(3-2*gap)
    broad=fbm(warp*.011,4,21);steps=fbm(warp*.03,3,31)
    top=-78+np.clip(R-60,0,600)*.10+broad*74+steps*20+(idc-.5)*15
    top=np.where(R<70,np.minimum(top,-58+0*R),top)
    Y=top-(1-gap)*(26+18*idc)+fbm(warp*.5,4,41)*.5*gap
    m=rock('basalt',(.012,.02,.02),(.035,.05,.046),(.085,.10,.085),((.05,.095,.05),1.12),.62)
    grid('field',np.stack([X,Y,Z],-1),m)
    # Still water between them.
    P=np.stack([X[::12,::12],np.full_like(X[::12,::12],-92.),Z[::12,::12]],-1);wm=bpy.data.materials.new('water');wm.use_nodes=True;b=wm.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(.004,.03,.028,1);b.inputs['Roughness'].default_value=.08
    n=wm.node_tree.nodes;no=n.new('ShaderNodeTexNoise');no.inputs['Scale'].default_value=.35;no.inputs['Detail'].default_value=4;bu=n.new('ShaderNodeBump');bu.inputs['Strength'].default_value=.12;g=n.new('ShaderNodeNewGeometry');L=wm.node_tree.links;L.new(g.outputs['Position'],no.inputs['Vector']);L.new(no.outputs['Fac'],bu.inputs['Height']);L.new(bu.outputs[0],b.inputs['Normal'])
    grid('water',P,wm)
    w=sky(0,0);bg=w.node_tree.nodes['Background'];bg.inputs[0].default_value=(.20,.52,.46,1);bg.inputs[1].default_value=.42
    sun((-.52,.62,.42),4.2,(1,.93,.78),3)
    MIST=((.055,.185,.165),150,-96,26)
else:
    # Peaks standing out of a sea of cloud, late in the day.
    X,Z,R=polar(int(3600*max(q,.35)),int(1500*max(q,.35)),10,2600)
    P=np.stack([X,np.zeros_like(X),Z],-1)
    p=P*.0042;p=p+np.stack([fbm(P*.003,3,5),0*X,fbm(P*.003,3,6)],-1)*.35
    big=ridge(p,7,11);far=np.clip((R-120)/700,0,1)
    Y=-250+(np.clip(big,0,1)**1.5)*(250+260*far)+fbm(P*.03,5,14)*9+ridge(P*.02,5,15)*14
    Y-=np.clip(170-R,0,170)*.6
    m=rock('peak',(.05,.045,.05),(.12,.105,.10),(.23,.20,.175),((.62,.64,.70),1.02),.85,.35)
    grid('peaks',np.stack([X,Y,Z],-1),m)
    # The cloud: a soft bright floor with its own hills, lit through.
    c=fbm(P*.0085+3,5,51)+.5*fbm(P*.022,5,52)-.55*np.abs(fbm(P*.013,4,53))
    C=-168+c*64+fbm(P*.07,4,54)*5+np.clip(R-300,0,2300)*.012
    cm=bpy.data.materials.new('cloud');cm.use_nodes=True;b=cm.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(.86,.88,.93,1);b.inputs['Roughness'].default_value=1;b.inputs['Specular IOR Level'].default_value=0;b.inputs['Subsurface Weight'].default_value=1;b.inputs['Subsurface Radius'].default_value=(1,.9,.8);b.inputs['Subsurface Scale'].default_value=22
    grid('cloud',np.stack([X,C,Z],-1),cm)
    w=sky(0,0);nt=w.node_tree;bg=nt.nodes['Background'];tc=nt.nodes.new('ShaderNodeTexCoord');sp=nt.nodes.new('ShaderNodeSeparateXYZ');r=nt.nodes.new('ShaderNodeValToRGB');nt.links.new(tc.outputs['Generated'],sp.inputs[0]);nt.links.new(sp.outputs['Y'],r.inputs[0]);nt.links.new(r.outputs[0],bg.inputs[0])
    e=r.color_ramp.elements;e[0].position=0;e[0].color=(.80,.50,.36,1);e[1].position=.45;e[1].color=(.045,.085,.22,1);k=e.new(.10);k.color=(.40,.36,.46,1);bg.inputs[1].default_value=.75
    sun((-.72,.30,.42),5.2,(1,.72,.45),1.2)
    MIST=((.34,.32,.42),1500,-230,60)
cam=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cam);sc.collection.objects.link(co);sc.camera=co;co.location=(0,0,0)
# Looking along -z with y up, as the game does.
co.rotation_euler=(0,0,0);cam.type='PANO';cy=sc.cycles;sc.render.engine='CYCLES'
pano=cam if hasattr(cam,'panorama_type') else cam.cycles
pano.panorama_type='EQUIRECTANGULAR';pano.latitude_min=math.radians(LOW);pano.latitude_max=math.radians(HIGH);pano.longitude_min=-math.pi;pano.longitude_max=math.pi
cam.clip_end=6000
cy.samples=SAMP;cy.use_denoising=True;cy.denoiser='OPENIMAGEDENOISE';cy.max_bounces=4;cy.use_adaptive_sampling=True;cy.adaptive_threshold=.03
sc.render.resolution_x=W;sc.render.resolution_y=int(round(W*(HIGH-LOW)/360));sc.view_settings.view_transform='Raw'
sc.render.image_settings.file_format='OPEN_EXR';sc.render.image_settings.color_depth='32'
def shoot(name):
    """What the camera sees, as plain numbers: top row first."""
    sc.render.filepath=OUT+'.exr';bpy.ops.render.render(write_still=True)
    im=bpy.data.images.load(OUT+'.exr',check_existing=False);im.colorspace_settings.name='Non-Color';a=np.empty(len(im.pixels),np.float32);im.pixels.foreach_get(a)
    np.save(OUT+name,a.reshape(im.size[1],im.size[0],-1)[::-1,:,:3].astype(np.float32));bpy.data.images.remove(im)
print('built',time.time()-t0);shoot('_light');print('lit',time.time()-t0)
# Once more for where everything is, so that the mist can be laid in afterwards.
em=bpy.data.materials.new('where');em.use_nodes=True;n=em.node_tree.nodes;g=n.new('ShaderNodeNewGeometry');e=n.new('ShaderNodeEmission');em.node_tree.links.new(g.outputs['Position'],e.inputs['Color']);em.node_tree.links.new(e.outputs[0],n['Material Output'].inputs[0])
for o in sc.collection.objects:
    if o.type=='MESH':o.data.materials[0]=em
    if o.type=='LIGHT':o.hide_render=True
sc.world.node_tree.nodes['Background'].inputs[1].default_value=0
# Emission is never negative, so everything is moved over by a big step first.
ad=n.new('ShaderNodeVectorMath');ad.operation='ADD';ad.inputs[1].default_value=(8000,8000,8000);em.node_tree.links.new(g.outputs['Position'],ad.inputs[0]);em.node_tree.links.new(ad.outputs[0],e.inputs['Color'])
cy.samples=4;cy.use_denoising=False;cy.max_bounces=0;cy.use_adaptive_sampling=False
shoot('_where');print('took',time.time()-t0)
