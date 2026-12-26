base.data=base.data
bpy.context.view_layer.objects.active=base;base.select_set(True)
m=base.modifiers.new('d','DECIMATE');m.ratio=6200/len(base.data.polygons);m.use_symmetry=False
bpy.ops.object.modifier_apply(modifier='d')
base.name='nova'
# The light mesh sits on the sculpted surface, not on the smooth one.
lv=np.empty(len(base.data.vertices)*3);base.data.vertices.foreach_get('co',lv);lv=lv.reshape(-1,3)
bpy.ops.object.mode_set(mode='EDIT');bpy.ops.mesh.select_all(action='SELECT');bpy.ops.uv.smart_project(angle_limit=math.radians(72),island_margin=.006,area_weight=.3);bpy.ops.uv.average_islands_scale();bpy.ops.uv.pack_islands(margin=.006);bpy.ops.object.mode_set(mode='OBJECT')
low=bpy.data.materials.new('low');low.use_nodes=True;tn=low.node_tree.nodes.new('ShaderNodeTexImage');base.data.materials.clear();base.data.materials.append(low)
sc.render.engine='CYCLES';sc.cycles.samples=24
sc.render.bake.use_selected_to_active=True;sc.render.bake.cage_extrusion=.05;sc.render.bake.max_ray_distance=.12;sc.render.bake.margin=8
def bake(kind,name,**k):
    im=bpy.data.images.new(name,SIZE,SIZE,alpha=False);
    if name!='albedo':im.colorspace_settings.name='Non-Color'
    tn.image=im;low.node_tree.nodes.active=tn
    bpy.ops.object.select_all(action='DESELECT');hi.select_set(True);base.select_set(True);bpy.context.view_layer.objects.active=base
    bpy.ops.object.bake(type=kind,**k);im.filepath_raw=OUT+f'nova_{name}.png';im.file_format='PNG';im.save();print(name,time.time()-t)
bake('DIFFUSE','albedo',pass_filter={'COLOR'})
bake('NORMAL','normal')
# The eyes darken their sockets.
for c in EYES:
    bpy.ops.mesh.primitive_uv_sphere_add(radius=ER,location=c,segments=24,ring_count=12)
for a in('visible_shadow','visible_diffuse','visible_glossy','visible_transmission'):setattr(base,a,False)
bake('AO','ao')
l.new(em.outputs[0],n['Material Output'].inputs[0]);bake('EMIT','glow')
# Bones, all standing straight up, so that a pose is simply a turn round the room's axes.
B={ # name: (parent, joint, [segments it pulls on, with a radius])
 'hips':(None,(0,-.80,0),[((0,-.75,0),(0,-.9,0),.5)]),
 'chest':('hips',(0,-.55,0),[((0,-.5,0),(0,-.2,0),.45)]),
 'head':('chest',(0,-.04,.02),[((0,.25,.1),(0,.7,0),.75)]),
 'crest':('head',(0,.86,-.02),[((0,1.0,-.08),(0,1.34,-.32),.2)]),
 'crest.l':('head',(.34,.84,-.05),[((.42,.94,-.1),(.6,1.2,-.36),.18)]),
 'crest.r':('head',(-.34,.84,-.05),[((-.42,.94,-.1),(-.6,1.2,-.36),.18)]),
 'gill.l':('head',(.58,.46,-.08),[((.7,.5,-.15),(.98,.62,-.42),.16)]),
 'gill.r':('head',(-.58,.46,-.08),[((-.7,.5,-.15),(-.98,.62,-.42),.16)]),
 'arm.l':('chest',(.30,-.32,.02),[((.36,-.38,.03),(.46,-.5,.06),.17)]),
 'arm.r':('chest',(-.30,-.32,.02),[((-.36,-.38,.03),(-.46,-.5,.06),.17)]),
 'hand.l':('arm.l',(.50,-.55,.08),[((.51,-.62,.11),(.56,-.9,.27),.16)]),
 'hand.r':('arm.r',(-.50,-.55,.08),[((-.51,-.62,.11),(-.56,-.9,.27),.16)]),
 'leg.l':('hips',(.22,-.90,.02),[((.24,-1.0,.03),(.27,-1.14,.05),.21)]),
 'leg.r':('hips',(-.22,-.90,.02),[((-.24,-1.0,.03),(-.27,-1.14,.05),.21)]),
 'foot.l':('leg.l',(.27,-1.20,.05),[((.27,-1.28,.05),(.28,-1.4,.36),.2)]),
 'foot.r':('leg.r',(-.27,-1.20,.05),[((-.27,-1.28,.05),(-.28,-1.4,.36),.2)]),
 'tail':('hips',(0,-.86,-.26),[((0,-.92,-.4),(0,-1.0,-.6),.24)]),
 'tail.2':('tail',(0,-1.0,-.62),[((.03,-.95,-.78),(.06,-.86,-.94),.17)]),
 'tail.3':('tail.2',(.06,-.86,-.96),[((.09,-.72,-1.06),(.14,-.38,-1.18),.14)]),
}
ad=bpy.data.armatures.new('bones');ao=bpy.data.objects.new('bones',ad);sc.collection.objects.link(ao)
bpy.ops.object.select_all(action='DESELECT');ao.select_set(True);bpy.context.view_layer.objects.active=ao;bpy.ops.object.mode_set(mode='EDIT')
for k,(p,j,_) in B.items():
    e=ad.edit_bones.new(k);e.head=j;e.tail=(j[0],j[1]+.1,j[2]);e.roll=0
    if p:e.parent=ad.edit_bones[p]
bpy.ops.object.mode_set(mode='OBJECT')
lv=np.empty(len(base.data.vertices)*3);base.data.vertices.foreach_get('co',lv);lv=lv.reshape(-1,3)
W=np.zeros((len(lv),len(B)))
for i,(k,(p,j,seg)) in enumerate(B.items()):
    for a,b,r in seg:
        d=cap(lv,a,b,0,0)/r;W[:,i]=np.maximum(W[:,i],np.exp(-(d**2)*2.6))
    if k.endswith('.l'):W[:,i]*=lv[:,0]>.0
    if k.endswith('.r'):W[:,i]*=lv[:,0]<.0
hd=list(B).index('head');W[:,hd]=np.where(lv[:,1]>.12,np.maximum(W[:,hd],.6),W[:,hd])
W=W**2.2;top=np.sort(W,1)[:,-4:-3];W=np.where(W>=top,W,0);W/=np.maximum(W.sum(1,keepdims=True),1e-9)
for i,k in enumerate(B):
    g=base.vertex_groups.new(name=k)
    for v in np.nonzero(W[:,i]>.004)[0]:g.add([int(v)],float(W[v,i]),'REPLACE')
md=base.modifiers.new('a','ARMATURE');md.object=ao;base.parent=ao
bpy.ops.object.select_all(action='DESELECT');base.select_set(True);ao.select_set(True)
bpy.ops.export_scene.gltf(filepath=OUT+'nova.glb',export_format='GLB',use_selection=True,export_materials='NONE',export_yup=False,export_tangents=True,export_skins=True,export_animations=False)
print('tris',len(base.data.polygons),'done',time.time()-t)
