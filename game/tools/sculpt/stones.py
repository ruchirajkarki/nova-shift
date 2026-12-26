"""Cut stones for floors, roofs and walls: sculpted, then baked on to a light mesh.
Each stands on whole cells: long (x), 1 high (y) and deep (z)."""
import bpy,sys,numpy as np,math,time
sys.path.insert(0,__import__('os').path.dirname(__import__('os').path.abspath(__file__)))
from noise import *
OUT='out/'
SIZE=int(sys.argv[1]) if len(sys.argv)>1 else 1024
SAMP=int(sys.argv[2]) if len(sys.argv)>2 else 16
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene;sc.render.engine='CYCLES';sc.cycles.samples=SAMP;sc.cycles.device='CPU'
KIT=[(3,2,1),(3,2,2),(2,2,3),(2,2,4),(3,1,5),(2,1,6),(2,1,7),(1,1,8),(1,1,9)]   # length, depth, seed
DEEP=2.
def carve(v,L,seed):
    """v on the surface of a box: moved to where the weathered stone has it."""
    half=np.array([L/2-.02,.5-.02,DEEP/2-.02])
    p=np.clip(v,-half,half)
    s=p+np.array([seed*13.7,seed*5.1,seed*9.3])
    # Worn round edges, wider in some places than others.
    r=.07+.06*np.clip(fbm(s*1.3,3,seed)+.3,0,1)
    r=r[:,None]
    core=np.clip(p,-half+r,half-r);d=p-core;n=np.linalg.norm(d,axis=1,keepdims=True)
    out=core+np.where(n>1e-6,d/np.maximum(n,1e-6)*np.minimum(n,r),0)
    nrm=np.where(n>1e-6,d/np.maximum(n,1e-6),0)
    edge=np.sort(half-np.abs(p),axis=1)          # distance to the nearest faces
    e2=edge[:,1]
    # Chips broken out of the edges.
    d1,d2,idc=worley(s*np.array([1.7,1.9,1.7]),seed+9)
    chip=np.clip(1-e2/(.05+.30*idc**2.2),0,1)*(idc>.35)
    flat=(d1*.55)
    dep=chip*(.10+.10*flat)
    # Flat tool marks, a broad unevenness, pits, and a crack or two.
    broad=fbm(s*.9,3,seed+20)*.045
    rough=fbm(s*6.,4,seed+30)*.018+ridge(s*2.4,4,seed+33)*.012
    w1,w2,_=worley(s*9.,seed+40);pit=np.clip(.28-w1,0,1)*.10*(value(s*1.1,seed+44)>.05)
    c1,c2,_=worley((s+fbm(s*2.,3,seed+50)[:,None]*.13)*np.array([.55,.55,.35]),seed+51)
    crack=np.clip(1-(c2-c1)/.028,0,1)*.07*np.clip(value(s*.8,seed+54)*2+.6,0,1)
    lay=value(np.stack([s[:,0]*.15,(s[:,1]+fbm(s*.7,2,seed+60)*.25)*7.,s[:,2]*.15],-1),seed+61)
    side=1-np.abs(nrm[:,1])
    bed=lay*.016*side
    away=out-0
    dirn=np.where(n>1e-6,nrm,0)
    out=out-dirn*(dep+pit+crack-broad-rough-bed)[:,None]
    return out,dict(chip=dep,pit=pit,crack=crack,lay=lay)
def box(L,cut,name):
    bpy.ops.mesh.primitive_cube_add(size=1);o=bpy.context.object;o.name=name;me=o.data
    nx,ny,nz=[max(1,int(round(a*cut))) for a in (L,1,DEEP)]
    pts=[];faces=[]
    def face(u,w,ax,sg,nu,nw,su,sw,sa):
        b=len(pts)
        for j in range(nw+1):
            for i in range(nu+1):
                c=[0,0,0];c[u]=(i/nu-.5)*su;c[w]=(j/nw-.5)*sw;c[ax]=sg*sa/2;pts.append(c)
        for j in range(nw):
            for i in range(nu):
                a=b+j*(nu+1)+i;q=[a,a+1,a+nu+2,a+nu+1];faces.append(q if sg>0 else q[::-1])
    S=(L,1,DEEP);N=(nx,ny,nz)
    for u,w,ax in((0,1,2),(1,2,0),(2,0,1)):
        for sg in(1,-1): face(u,w,ax,sg,N[u],N[w],S[u],S[w],S[ax])
    me.clear_geometry();P=np.array(pts,float);me.from_pydata(P.tolist(),[],faces)
    import bmesh
    b=bmesh.new();b.from_mesh(me);bmesh.ops.remove_doubles(b,verts=b.verts,dist=1e-5);b.to_mesh(me);b.free()
    return o
def boxuv(o,L,place):
    me=o.data;v=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',v);v=v.reshape(-1,3)
    uv=me.uv_layers.new(name='uv');S=(L,1,DEEP)
    for poly in me.polygons:
        q=v[list(poly.vertices)];ax=int(np.argmin(q.max(0)-q.min(0)));sg=1 if q[0][ax]>0 else -1
        u,w={0:(2,1),1:(0,2),2:(0,1)}[ax];x,y,k=place[(ax,sg)]
        for li,c in zip(poly.loop_indices,q): uv.data[li].uv=((x+(c[u]+S[u]/2)*k),(y+(c[w]+S[w]/2)*k))
def layout():
    """Every face of every stone its own place in the picture, the fronts larger."""
    rects=[]
    for i,(L,DEEP,_) in enumerate(KIT):
        for ax,sg in((2,1),(2,-1),(1,1),(1,-1),(0,1),(0,-1)):
            f={(1,1):1.25,(1,-1):.8}.get((ax,sg),1.1)
            w,h={0:(DEEP,1),1:(L,DEEP),2:(L,1)}[ax];rects.append((h*f,w*f,i,ax,sg,f))
    rects.sort(reverse=True)
    def fit(k):
        g=.006;x=y=g;row=0;out={}
        for h,w,i,ax,sg,f in rects:
            if x+w*k+g>1: x=g;y+=row+g;row=0
            if y+h*k+g>1: return None
            out[(i,ax,sg)]=(x,y,f*k);x+=w*k+g;row=max(row,h*k)
        return out
    k=.4
    while fit(k) is None:k*=.99
    print('scale',k);return fit(k)
def shape(o,L,seed):
    me=o.data;v=np.empty(len(me.vertices)*3);me.vertices.foreach_get('co',v);v=v.reshape(-1,3)
    p,info=carve(v,L,seed);me.vertices.foreach_set('co',p.astype(np.float32).ravel())
    me.polygons.foreach_set('use_smooth',np.ones(len(me.polygons),bool));me.update();return p,info
# Colour is worked out per point of the sculpture: pale stone, stained in its beds, dirt in the holes.
def colour(p,info,seed):
    s=p+np.array([seed*13.7,seed*5.1,seed*9.3])
    a=np.array([.50,.435,.345]);b=np.array([.30,.245,.19]);c=np.array([.62,.575,.49])
    t=np.clip(fbm(s*1.1,5,seed+70)*1.1+.5,0,1)[:,None];k=np.clip(info['lay']*.9+.35,0,1)[:,None]
    col=a*(1-t)+c*t;col=col*(1-k*.6)+b*k*.6
    stain=np.clip(fbm(s*np.array([1.6,.5,1.6]),4,seed+80)*2.8-.1,0,1)[:,None]
    col=col*(1-stain*.62)+np.array([.17,.155,.13])*stain*.62
    lichen=np.clip(fbm(s*3.3,5,seed+90)*3-1.25,0,1)[:,None]*np.clip(p[:,1:2]*2+.6,0,1)
    col=col*(1-lichen*.55)+np.array([.33,.36,.27])*lichen*.55
    fresh=np.clip(info['chip']*9,0,1)[:,None];col=col*(1-fresh*.45)+np.array([.66,.60,.50])*fresh*.45
    hole=np.clip(info['crack']*18+info['pit']*14,0,1)[:,None];col=col*(1-hole*.75)
    grain=(value(s*38,seed+99)*.5+value(s*19,seed+98)*.5)[:,None];col=col*(1+grain*.26)
    return np.clip(col,0,1)
mat=bpy.data.materials.new('hi');mat.use_nodes=True;n=mat.node_tree.nodes;l=mat.node_tree.links
at=n.new('ShaderNodeAttribute');at.attribute_name='c';l.new(at.outputs['Color'],n['Principled BSDF'].inputs['Base Color'])
img={k:bpy.data.images.new(k,SIZE,SIZE,alpha=False,float_buffer=False) for k in('albedo','normal','ao')}
img['normal'].colorspace_settings.name='Non-Color';img['ao'].colorspace_settings.name='Non-Color'
low=bpy.data.materials.new('low');low.use_nodes=True;tn=low.node_tree.nodes.new('ShaderNodeTexImage')
lows=[];highs=[]
PLACE=layout();t=time.time()
for i,(L,DEEP,seed) in enumerate(KIT):
    hi=box(L,64,f'hi{i}');p,info=shape(hi,L,seed);c=colour(p,info,seed)
    ca=hi.data.color_attributes.new('c','FLOAT_COLOR','POINT');ca.data.foreach_set('color',np.concatenate([c,np.ones((len(c),1))],1).astype(np.float32).ravel());hi.data.materials.append(mat)
    lo=box(L,3,f'stone{i}');boxuv(lo,L,{(a,g):PLACE[(i,a,g)] for a in range(3) for g in(1,-1)});shape(lo,L,seed);lo.data.materials.append(low)
    for o in(hi,lo): o.location=(0,0,i*6)
    lows.append(lo);highs.append(hi)
print('sculpted',time.time()-t,[len(o.data.polygons) for o in lows])
sc.render.bake.use_selected_to_active=True;sc.render.bake.cage_extrusion=.12;sc.render.bake.max_ray_distance=.3;sc.render.bake.margin=6
def bake(kind,to,**k):
    tn.image=img[to];low.node_tree.nodes.active=tn
    for i,(h,o) in enumerate(zip(highs,lows)):
        bpy.ops.object.select_all(action='DESELECT');h.select_set(True);o.select_set(True);bpy.context.view_layer.objects.active=o
        bpy.ops.object.bake(type=kind,use_clear=i==0,**k)
    img[to].filepath_raw=OUT+f'stone_{to}.png';img[to].file_format='PNG';img[to].save();print(to,time.time()-t)
sc.render.bake.use_pass_direct=False;sc.render.bake.use_pass_indirect=False;sc.render.bake.use_pass_color=True
bake('DIFFUSE','albedo',pass_filter={'COLOR'})
bake('NORMAL','normal')
bake('AO','ao')
for h in highs:bpy.data.objects.remove(h)
for o in lows:o.location=(0,0,0)
bpy.ops.object.select_all(action='SELECT')
bpy.ops.export_scene.gltf(filepath=OUT+'stones.glb',export_format='GLB',export_materials='NONE',export_yup=False,export_tangents=True,export_normals=True)
print('done',time.time()-t)
