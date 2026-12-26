"""Nova: a small ember creature with the skin of a fire salamander. Sculpted as a distance
field, skinned to a few bones, and baked on to a light mesh."""
import bpy,sys,numpy as np,math,time
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from noise import *
from skimage.measure import marching_cubes
from mathutils import Vector
OUT='out/'
PREVIEW='preview' in sys.argv
SIZE=1024
def smin(a,b,k):
    h=np.clip(.5+.5*(b-a)/k,0,1);return b*(1-h)+a*h-k*h*(1-h)
def ell(p,c,r):
    r=np.array(r);q=(p-np.array(c));k0=np.linalg.norm(q/r,axis=-1);k1=np.linalg.norm(q/(r*r),axis=-1);return k0*(k0-1)/np.maximum(k1,1e-6)
def cap(p,a,b,ra,rb):
    a=np.array(a,float);b=np.array(b,float);ab=b-a;t=np.clip(((p-a)@ab)/(ab@ab),0,1);return np.linalg.norm(p-a-t[...,None]*ab,axis=-1)-(ra+(rb-ra)*t)
def chain(p,pts,k):
    d=None
    for (a,ra),(b,rb) in zip(pts[:-1],pts[1:]):
        c=cap(p,a,b,ra,rb);d=c if d is None else smin(d,c,k)
    return d
HEAD=np.array([0,.44,.06])
def body(p):
    q=p.copy();m=np.abs(q[...,0:1]);q=np.concatenate([m,q[...,1:]],-1)   # both sides at once
    head=ell(q,HEAD,(.66,.56,.58))
    head=smin(head,ell(q,(0,.27,.40),(.40,.27,.28)),.16)      # snout
    head=smin(head,ell(q,(.36,.24,.24),(.27,.25,.27)),.14)    # cheeks
    head=smin(head,ell(q,(.33,.62,.34),(.24,.22,.22)),.10)    # brows over the eyes
    torso=smin(ell(q,(0,-.52,.02),(.42,.50,.38)),ell(q,(0,-.70,.09),(.44,.34,.38)),.15)
    neck=cap(q,(0,-.15,0),(0,.1,.02),.27,.33)
    d=smin(head,smin(torso,neck,.14),.13)
    d=smin(d,chain(q,[((.30,-.32,.02),.13),((.50,-.55,.08),.098),((.53,-.78,.20),.085)],.05),.10)  # arms
    for f in(-.09,0,.09): d=smin(d,cap(q,(.53+f*.35,-.80,.22),(.54+f,-.91,.27),.05,.036),.04)
    d=smin(d,chain(q,[((.22,-.92,.02),.20),((.26,-1.16,.06),.145),((.27,-1.32,.05),.13)],.06),.10)   # legs
    d=smin(d,ell(q,(.28,-1.385,.16),(.165,.085,.25)),.07)
    for f in(-.09,0,.09): d=smin(d,ell(q,(.28+f,-1.41,.37),(.055,.055,.085)),.035)
    # Three crests like flames swept back, and gill-like tufts at the sides.
    d=smin(d,chain(q,[((0,.86,-.02),.17),((0,1.12,-.13),.115),((0,1.34,-.32),.03)],.05),.10)
    d=smin(d,chain(q,[((.34,.80,-.05),.15),((.50,1.02,-.17),.095),((.60,1.20,-.36),.024)],.05),.09)
    d=smin(d,chain(q,[((.56,.46,-.08),.13),((.80,.54,-.22),.075),((.98,.62,-.42),.02)],.05),.08)
    # Tail.
    d=smin(d,chain(p,[((0,-.86,-.26),.20),((0,-1.0,-.62),.14),((.06,-.86,-.96),.095),((.12,-.58,-1.16),.05),((.14,-.38,-1.18),.02)],.07),.10)
    # Eye sockets and the line of the mouth.
    d=-smin(-d,ell(q,(.33,.47,.60),(.205,.205,.17)),.045)
    a=np.arctan2(q[...,0],q[...,2]-.12);my=.205+.075*np.clip(np.abs(a)/1.0,0,1)**2
    mouth=np.maximum(np.abs(q[...,1]-my)-.012,np.maximum(np.abs(a)-.86,-(d+.075)))
    d=np.where((q[...,2]>.2),-smin(-d,mouth,.022),d)
    for nx in(.085,): d=-smin(-d,ell(q,(nx,.355,.68),(.024,.02,.05)),.02)
    return d
N=np.array([230,310,270]) if not PREVIEW else np.array([150,200,176])
lo=np.array([-1.12,-1.52,-1.32]);hi=np.array([1.12,1.46,.86])
ax=[np.linspace(lo[i],hi[i],N[i]) for i in range(3)]
G=np.stack(np.meshgrid(*ax,indexing='ij'),-1)
t=time.time()
D=np.empty(G.shape[:3],np.float32)
for i in range(G.shape[0]):D[i]=body(G[i])
V,F,_,_=marching_cubes(D,0,spacing=tuple((hi-lo)/(N-1)));V=V+lo;F=F.copy()
tv=V[F];print('volume',np.einsum('ij,ij->i',tv[:,0],np.cross(tv[:,1],tv[:,2])).sum()/6);print('field',time.time()-t,len(V))
def normals(p,e=.004):
    g=np.stack([body(p+np.eye(3)[i]*e)-body(p-np.eye(3)[i]*e) for i in range(3)],-1);return g/np.maximum(np.linalg.norm(g,axis=1,keepdims=True),1e-9)
# How burnt he is: at the hands, the feet and the tips.
def burnt(p):
    x=np.abs(p[:,0]);b=np.zeros(len(p))
    b=np.maximum(b,np.clip((-1.02-p[:,1])/.30,0,1))
    b=np.maximum(b,np.clip((np.hypot(x-.30,p[:,1]+.30)-.30)/.28,0,1)*(x>.40)*(p[:,1]<-.35))
    b=np.maximum(b,np.clip((p[:,1]-.93)/.28,0,1))
    b=np.maximum(b,np.clip((x-.66)/.2,0,1)*(p[:,1]>.2))
    b=np.maximum(b,np.clip((-.62-p[:,2])/.35,0,1))
    return b
def sculpt(p):
    n=normals(p);b=burnt(p)[:,None]
    s=p*1.
    # Skin: small pebbles, folds that run round the body, pores.
    d1,d2,_=worley(s*np.array([15,15,15.]),3);peb=np.clip((d2-d1)*1.5,0,1)
    f1,f2,_=worley(s*np.array([6.,9.,6.])+fbm(s*3,3,5)[:,None]*.6,7);fold=np.clip((f2-f1)/.10,0,1)
    fine=fbm(s*30,3,8)
    c1,c2,cid=worley(s*np.array([6.2,6.2,6.2])+fbm(s*5,3,15)[:,None]*.5,17);crk=np.clip((c2-c1)/.16,0,1)   # coal plates
    back=np.clip(-n[:,2]*.6+.55,0.15,1)
    skin=(peb-.6)*.0075*back+(fold-1)*.010*back+fine*.0016
    coal=(crk**.5-1)*.040+(cid-.5)*.016+fbm(s*14,4,18)*.012
    h=skin*(1-b[:,0])+coal*b[:,0]
    return p+n*h[:,None],n,dict(b=b[:,0],peb=peb,fold=fold,crk=crk,cid=cid,fine=fine)
def colour(p,n,i):
    b=i['b'][:,None];s=p
    belly=np.clip(n[:,2]*.7+.15-np.abs(p[:,0])*.7,0,1)[:,None]*np.clip((.2-p[:,1])*3,0,1)[:,None]
    belly=np.maximum(belly,np.clip((p[:,2]-.42)*3,0,1)[:,None]*np.clip((.28-p[:,1])*6,0,1)[:,None]*.8)
    base=np.array([.80,.15,.018]);light=np.array([.95,.42,.10]);dark=np.array([.22,.028,.012])
    c=base*(1-belly)+light*belly
    back=np.clip(-n[:,2]*.8+.1+fbm(s*2.2,3,31)*.9,0,1)[:,None]*(1-belly);c=c*(1-back*.75)+dark*back*.75
    spots=np.clip(fbm(s*np.array([4.2,4.2,4.2]),3,33)*5-1.35,0,1)[:,None]*(1-belly*.9);c=c*(1-spots*.85)+np.array([.075,.028,.022])*spots*.85
    c=c*(.70+.36*i['peb'][:,None])*(.72+.28*i['fold'][:,None])*(1+i['fine'][:,None]*.12)
    lip=np.clip(1-np.abs(p[:,1]-.21)/.03,0,1)[:,None]*(p[:,2:3]>.45);c=c*(1-lip*.35)
    coal=np.array([.030,.024,.024])+np.array([.10,.085,.08])*np.clip(i['cid'][:,None]*1.2-.45+i['fine'][:,None]*.5,0,1)
    k=np.clip(b*1.35-.12+(i['cid'][:,None]-.5)*.5*(b>0),0,1);k=k*k*(3-2*k)
    c=c*(1-k)+coal*k
    # What glows from inside: cracks in the coal, the belly, thin places.
    g=(1-i['crk'])**1.6*k[:,0]*1.0*np.clip(1.25-b[:,0]*.55,0,1)+np.clip(1-np.abs(b[:,0]-.28)/.28,0,1)*.32*(1-i['crk']*.6)*(b[:,0]>0)
    g=g+belly[:,0]*.20
    return np.clip(c,0,1),np.clip(g,0,1)
def tomesh(name,v,f,smooth=True):
    me=bpy.data.meshes.new(name);me.vertices.add(len(v));me.vertices.foreach_set('co',v.astype(np.float32).ravel())
    me.loops.add(f.size);me.loops.foreach_set('vertex_index',f.ravel().astype(np.int32));me.polygons.add(len(f))
    me.polygons.foreach_set('loop_start',np.arange(0,f.size,3,dtype=np.int32));me.polygons.foreach_set('loop_total',np.full(len(f),3,dtype=np.int32))
    me.polygons.foreach_set('use_smooth',np.ones(len(f),bool));me.update();me.validate();o=bpy.data.objects.new(name,me);bpy.context.scene.collection.objects.link(o);return o
bpy.ops.wm.read_factory_settings(use_empty=True);sc=bpy.context.scene
base=tomesh('base',V,F)
hi=base.copy();hi.data=base.data.copy();sc.collection.objects.link(hi);hi.name='hi'
bpy.context.view_layer.objects.active=hi
if not PREVIEW:
    m=hi.modifiers.new('s','SUBSURF');m.subdivision_type='SIMPLE';m.levels=1;m.render_levels=1
    hi.select_set(True);bpy.ops.object.modifier_apply(modifier='s');hi.select_set(False)
hv=np.empty(len(hi.data.vertices)*3);hi.data.vertices.foreach_get('co',hv);hv=hv.reshape(-1,3)
sp,sn,info=sculpt(hv);col,glow=colour(sp,sn,info)
hi.data.vertices.foreach_set('co',sp.astype(np.float32).ravel());hi.data.update()
ca=hi.data.color_attributes.new('c','FLOAT_COLOR','POINT');ca.data.foreach_set('color',np.concatenate([col,np.ones((len(col),1))],1).astype(np.float32).ravel())
cg=hi.data.color_attributes.new('g','FLOAT_COLOR','POINT');cg.data.foreach_set('color',np.repeat(glow[:,None],4,1).astype(np.float32).ravel())
print('sculpted',time.time()-t,len(hv))
mat=bpy.data.materials.new('hi');mat.use_nodes=True;n=mat.node_tree.nodes;l=mat.node_tree.links;bs=n['Principled BSDF']
at=n.new('ShaderNodeAttribute');at.attribute_name='c';l.new(at.outputs['Color'],bs.inputs['Base Color'])
ag=n.new('ShaderNodeAttribute');ag.attribute_name='g';em=n.new('ShaderNodeEmission');l.new(ag.outputs['Color'],em.inputs['Color'])
hi.data.materials.append(mat)
EYES=[(s*.325,.475,.475) for s in(-1,1)];ER=.215
if PREVIEW:
    base.hide_render=True
    bs.inputs['Roughness'].default_value=.38;bs.inputs['Subsurface Weight'].default_value=.35;bs.inputs['Subsurface Radius'].default_value=(.3,.08,.03);bs.inputs['Subsurface Scale'].default_value=.4
    mm=n.new('ShaderNodeMix');mm.data_type='RGBA';mm.blend_type='MULTIPLY';mm.inputs[0].default_value=1;mm.inputs[7].default_value=(1,.20,.02,1);l.new(ag.outputs['Color'],mm.inputs[6]);l.new(mm.outputs[2],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=2.2
    e=bpy.data.materials.new('eye');e.use_nodes=True;b=e.node_tree.nodes['Principled BSDF'];b.inputs['Base Color'].default_value=(.012,.006,.004,1);b.inputs['Roughness'].default_value=.04;b.inputs['Coat Weight'].default_value=1
    for c in EYES:
        bpy.ops.mesh.primitive_uv_sphere_add(radius=ER,location=c,segments=48,ring_count=24);bpy.ops.object.shade_smooth();bpy.context.object.data.materials.append(e)
    w=bpy.data.worlds.new('w');sc.world=w;w.use_nodes=True;w.node_tree.nodes['Background'].inputs[0].default_value=(.12,.2,.28,1);w.node_tree.nodes['Background'].inputs[1].default_value=.6
    def area(at,to,p,s,c):
        d=bpy.data.lights.new('a','AREA');d.energy=p;d.size=s;d.color=c;o=bpy.data.objects.new('a',d);sc.collection.objects.link(o);o.location=at;o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler()
    area((-3,5,4),(0,0,0),420,1.6,(1,.93,.82));area((4,2,-4),(0,0,0),500,2,(.5,.75,1))
    cam=bpy.data.cameras.new('c');co=bpy.data.objects.new('c',cam);sc.collection.objects.link(co);cam.lens=85;sc.camera=co
    sc.render.engine='CYCLES';sc.cycles.samples=40;sc.cycles.use_denoising=True;sc.render.resolution_x=sc.render.resolution_y=560;sc.view_settings.view_transform='AgX'
    for k,at in enumerate([(4.2,.7,8.0),(8.6,1,3.2)]):
        co.location=at;co.rotation_euler=__import__('mathutils').Matrix((lambda b,r:(r,b.cross(r),b))((Vector(at)-Vector((0,-.05,-.1))).normalized(),Vector((0,1,0)).cross(Vector(at)-Vector((0,-.05,-.1))).normalized())).transposed().to_euler();sc.render.filepath=OUT+f'nova_p{k}.png';bpy.ops.render.render(write_still=True)
    sys.exit()
exec(open(__file__.replace('nova.py','nova_bake.py')).read())
