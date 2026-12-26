"""The Line's backdrop: a black gorge with fire at the bottom of it. The same walls as the
canyon in another rock, lit from below. With `around` it is seen all the way round, small."""
import sys
AROUND='around' in sys.argv
if AROUND:sys.argv.remove('around')
s=open(__file__.replace('gorge.py','canyon.py')).read()
s=s.replace("(.028,.04,.052),(.085,.105,.12),(.21,.215,.21)","(.016,.014,.015),(.045,.038,.036),(.105,.088,.08)")
s=s.replace("wall('left',-1,1,","wall('left',-1,23,").replace("wall('right',1,5,","wall('right',1,31,")
a=s.index("spot((-29,96,-78)");b=s.index("# Haze that the light")
lava='''
# The river: black crust, broken, with the fire showing between the plates.
nz,nx=int(700*q),int(420*q)
Z,X=np.meshgrid(np.linspace(-150,20,nz),np.linspace(-48,48,nx),indexing='ij')
P=np.stack([X,np.zeros_like(X),Z],-1);w1,w2,wc=worley((P+fbm(P*.12,3,61)[...,None]*4)*np.array([.16,0,.11])+np.array([0,.5,0]),62)
e1,e2,_=worley((P+fbm(P*.3,3,63)[...,None]*1.5)*np.array([.5,0,.36])+np.array([0,.5,0]),64)
gap=np.clip(1-(w2-w1)/.13,0,1)+np.clip(1-(e2-e1)/.10,0,1)*.45*(wc>.35);hot=np.clip(gap+np.clip(fbm(P*.05,3,66)*1.6-.45,0,1),0,1)
Y=-23+(1-hot)*1.1+fbm(P*.6,4,65)*.4+np.clip(np.abs(X)-26,0,99)*.5
lo_=grid('river',np.stack([X,Y,Z],-1)[::-1],slate.copy())
m=lo_.data.materials[0];ca=lo_.data.color_attributes.new('h','FLOAT_COLOR','POINT');ca.data.foreach_set('color',np.repeat(hot[::-1].reshape(-1,1),4,1).astype(np.float32).ravel())
n=m.node_tree.nodes;at=n.new('ShaderNodeAttribute');at.attribute_name='h';r=n.new('ShaderNodeValToRGB');m.node_tree.links.new(at.outputs['Color'],r.inputs[0]);e=r.color_ramp.elements
e[0].position=.25;e[0].color=(0,0,0,1);e[1].position=1.;e[1].color=(1,.42,.10,1);k=e.new(.6);k.color=(.75,.09,.008,1)
bs=n['Principled BSDF'];m.node_tree.links.new(r.outputs[0],bs.inputs['Emission Color']);bs.inputs['Emission Strength'].default_value=5.5
spot((-20,96,-90),(10,-10,-80),3.2e6,20,(.55,.72,1))
spot((18,90,-40),(-14,0,-34),7e5,18,(.6,.75,1))
def area(at,to,power,size,col):
    d=bpy.data.lights.new('a','AREA');d.energy=power;d.size=size;d.color=col
    o=bpy.data.objects.new('a',d);sc.collection.objects.link(o);o.location=at;from mathutils import Vector
    o.rotation_euler=(Vector(to)-Vector(at)).to_track_quat('-Z','Y').to_euler();o.visible_volume_scatter=False
area((0,40,4),(0,0,-30),6e3,20,(.45,.6,1))
'''
s=s[:a]+lava+s[b:]
s=s.replace("(.16,.30,.42,1)","(.10,.13,.22,1)").replace("inputs[1].default_value=.35","inputs[1].default_value=.16").replace("(.75,.86,.95,1);v.inputs['Density'].default_value=.0062","(.95,.72,.55,1);v.inputs['Density'].default_value=.0052")
if AROUND:
    s=s.replace("cam.lens_unit='FOV'","cam.type='PANO';cam.panorama_type='EQUIRECTANGULAR'").replace("cam.angle=2*math.atan(28/88.);","").replace("co.location=(0,7,72)","co.location=(3,4,-14)").replace("sc.render.resolution_x=sc.render.resolution_y=RES","sc.render.resolution_x=RES;sc.render.resolution_y=RES//2")
exec(s)
