"""The Folded King: three collars of pleated bronze round one eye, hammered thin, long out
in the weather. Baked on to a light mesh. The middle of the eye is the origin."""
import bpy,sys,numpy as np,math,time
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from noise import *
OUT='out/';SIZE=1024;t=time.time()
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=20
L,R_,H=2.05,1.75,6.35
def rim(s):
    """A point on the outline of the whole figure, evenly by length: a tall box with worn corners."""
    a=np.linspace(0,2*np.pi,4001);e=.42
    x=np.sign(np.cos(a))*np.abs(np.cos(a))**e;y=np.sign(np.sin(a))*np.abs(np.sin(a))**e
    x=np.where(x>0,x*R_,x*L);y=y*H
    d=np.concatenate([[0],np.cumsum(np.hypot(np.diff(x),np.diff(y)))]);d/=d[-1]
    return np.interp(s%1,d,x),np.interp(s%1,d,y)
TIERS=[dict(n=44,r0=.30,r1=1.0,z=0.,amp=.34,seed=1),dict(n=34,r0=.24,r1=.72,z=.42,amp=.30,seed=2),dict(n=24,r0=.20,r1=.47,z=.80,amp=.24,seed=3)]
IN=1.12
def sheet(T,nu,nv,detail):
    n=T['n'];u=np.linspace(0,1,n*nu+1);v=np.linspace(0,1,nv+1);U,V=np.meshgrid(u,v,indexing='ij')
    k=U*n;f=k%1;tri=1-np.abs(f*2-1)                       # 0 in a valley, 1 on a ridge
    pid=np.floor(k)
    rx,ry=rim(U)
    ang=np.arctan2(ry,rx);ix,iy=np.cos(ang)*IN,np.sin(ang)*IN
    lenr=1+(_hash(pid.astype(np.int64),pid.astype(np.int64)*0,pid.astype(np.int64)*0,T['seed'])-.5)*.10
    # Pointed ends: long on the ridge, short in the valley.
    end=T['r1']*(.86+.14*tri)*lenr
    a=np.maximum(0,V)
    far=np.hypot(rx,ry);end=np.maximum(end,(IN+.42+T['r1']*.45*(.8+.2*tri))/far);end=np.minimum(end,1.0*(.86+.14*tri)*lenr)
    X=ix+(rx*end-ix)*a;Y=iy+(ry*end-iy)*a
    X=np.where(rx<0,np.maximum(X,-L*1.02),X)
    Z=T['z']+T['amp']*(tri-.35)*(.25+.75*a)+.55*a*(1-a)*1.2-.35*a**2
    P=np.stack([X,Y,Z],-1);s=P+T['seed']*7.7
    dent=fbm(s*1.6,3,T['seed'])*.10*a;P[...,2]+=dent
    info={}
    if detail:
        ham1,ham2,_=worley(s*np.array([5.5,5.5,1.]),T['seed']+4);ham=np.clip(ham1,0,1)**2
        pitn=np.clip(fbm(s*5,4,T['seed']+6)*2.2-.35,0,1)
        lines=np.abs(((a*9)%1)-.5);groove=np.clip(1-np.abs(lines-.0)/.05,0,1)*(np.abs((a*9)//1-6)<1.5)   # two engraved bands
        fine=fbm(s*22,3,T['seed']+8)
        P[...,2]+=ham*.028-pitn*.030-groove*.022+fine*.004
        info=dict(a=a,tri=tri,ham=ham,pit=pitn,groove=groove,fine=fine,s=s,P=P)
    return P,U,V,info
def tomesh(name,P,flipuv=None):
    nu,nv=P.shape[0],P.shape[1];idx=np.arange(nu*nv).reshape(nu,nv)
    f=np.stack([idx[:-1,:-1],idx[:-1,1:],idx[1:,1:],idx[1:,:-1]],-1).reshape(-1,4)
    me=bpy.data.meshes.new(name);me.from_pydata(P.reshape(-1,3).tolist(),[],f.tolist()) if len(f)<60000 else fast(me,P,f)
    me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool));me.update();o=bpy.data.objects.new(name,me);sc.collection.objects.link(o);return o
def fast(me,P,f):
    v=P.reshape(-1,3);me.vertices.add(len(v));me.vertices.foreach_set('co',v.astype(np.float32).ravel());me.loops.add(f.size);me.loops.foreach_set('vertex_index',f.ravel().astype(np.int32));me.polygons.add(len(f));me.polygons.foreach_set('loop_start',np.arange(0,f.size,4,dtype=np.int32));me.polygons.foreach_set('loop_total',np.full(len(f),4,dtype=np.int32));me.update();me.validate()
from noise import _hash
mat=bpy.data.materials.new('hi');mat.use_nodes=True;n=mat.node_tree.nodes;l=mat.node_tree.links
at=n.new('ShaderNodeAttribute');at.attribute_name='c';l.new(at.outputs['Color'],n['Principled BSDF'].inputs['Base Color'])
am=n.new('ShaderNodeAttribute');am.attribute_name='m';em=n.new('ShaderNodeEmission');l.new(am.outputs['Color'],em.inputs['Color'])
low=bpy.data.materials.new('low');low.use_nodes=True;tn=low.node_tree.nodes.new('ShaderNodeTexImage')
his=[];los=[]
y0=0.004
tall=[.43,.32,.235]
for i,T in enumerate(TIERS):
    P,U,V,I=sheet(T,28,150,True)
    a,tri=I['a'],I['tri'];s=I['s']
    bronze=np.array([.42,.215,.085]);bright=np.array([.92,.66,.36]);dark=np.array([.10,.065,.045]);green=np.array([.16,.36,.31]);pale=np.array([.36,.52,.45])
    var=np.clip(fbm(s*1.4,4,41)*1.2+.5,0,1)[...,None]
    c=bronze*(.6+.6*var)
    valley=np.clip(1-tri/.35,0,1)[...,None]
    run=np.clip(fbm(s*np.array([2.6,.55,1.]),5,43)*2.2-.10+valley[...,0]*.55-I['ham']*.3,0,1)[...,None]
    c=c*(1-run*.8)+(green*(1-var)+pale*var)*run*.8
    c=c*(1-valley*.55)+dark*valley*.55
    edge=np.clip((a-.955)/.03,0,1)[...,None]+np.clip((tri-.93)/.05,0,1)[...,None]*np.clip(fbm(s*4,3,45)*3+.6,0,1)[...,None];edge=np.clip(edge,0,1)
    c=c*(1-edge*.8)+bright*edge*.8
    gr=(I['groove']+I['pit']*.8)[...,None];c=c*(1-np.clip(gr,0,1)*.6)
    c=np.clip(c*(1+I['fine'][...,None]*.35),0,1)
    m=np.clip(1-run[...,0]*1.1-I['pit']*.8+edge[...,0],0,1)
    hi=tomesh(f'hi{i}',P);k=P.shape[0]*P.shape[1]
    ca=hi.data.color_attributes.new('c','FLOAT_COLOR','POINT');ca.data.foreach_set('color',np.concatenate([c.reshape(-1,3),np.ones((k,1))],1).astype(np.float32).ravel())
    cm=hi.data.color_attributes.new('m','FLOAT_COLOR','POINT');cm.data.foreach_set('color',np.repeat(m.reshape(-1,1),4,1).astype(np.float32).ravel())
    hi.data.materials.append(mat)
    Pl,Ul,Vl,_=sheet(T,4,7,False);lo=tomesh(f'fan{i}',Pl);lo.data.materials.append(low)
    # Its place in the picture: a straight strip, all the way round.
    uv=lo.data.uv_layers.new(name='uv');uu=np.stack([Ul*.992+.004,y0+.003+Vl*(tall[i]-.008)],-1).reshape(-1,2)
    vi=np.empty(len(lo.data.loops),np.int32);lo.data.loops.foreach_get('vertex_index',vi);uv.data.foreach_set('uv',uu[vi].astype(np.float32).ravel())
    y0+=tall[i];his.append(hi);los.append(lo)
print('made',time.time()-t,[len(o.data.polygons)*2 for o in los])
bk=sc.render.bake;bk.use_selected_to_active=True;bk.cage_extrusion=.14;bk.max_ray_distance=.35;bk.margin=6
for o in los:
    for a in('visible_shadow','visible_diffuse','visible_glossy','visible_transmission'):setattr(o,a,False)
def bake(kind,name,**k):
    im=bpy.data.images.new(name,SIZE,SIZE,alpha=False)
    if name!='albedo':im.colorspace_settings.name='Non-Color'
    tn.image=im;low.node_tree.nodes.active=tn
    for i,(h,o) in enumerate(zip(his,los)):
        for x in his:x.hide_render=kind!='AO' and x is not h
        bpy.ops.object.select_all(action='DESELECT');h.select_set(True);o.select_set(True);bpy.context.view_layer.objects.active=o
        bpy.ops.object.bake(type=kind,use_clear=i==0,**k)
    im.filepath_raw=OUT+f'king_{name}.png';im.file_format='PNG';im.save();print(name,time.time()-t)
bake('DIFFUSE','albedo',pass_filter={'COLOR'});bake('NORMAL','normal');bake('AO','ao')
l.new(em.outputs[0],n['Material Output'].inputs[0]);bake('EMIT','metal')
bpy.ops.object.select_all(action='DESELECT')
for o in los:o.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT+'king.glb',export_format='GLB',use_selection=True,export_materials='NONE',export_yup=False,export_tangents=True)
print('done',time.time()-t)
