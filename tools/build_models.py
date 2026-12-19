"""Run with Blender 4.5 in background. Coordinates are right, forward, up in metres."""
import bpy, math, random, sys, json, struct
from math import sin, cos, pi, tau
from mathutils import Vector as V, Euler
from pathlib import Path

OUT = Path(sys.argv[sys.argv.index("--")+1])
scene = bpy.context.scene
scene.render.fps = 30
palette = dict(Plush="f0dac0", Stitch="b79779", Bill="ffd578", Eye="1c151c", Glint="fffdf0",
               Lining="773635", Tongue="f29384", Iron="364052", Rubber="171d26", Steel="94a6b4",
               Chrome="dce5e9", Navy="273349", Trim="56687a", Glass="335772", Red="c73426",
               Yellow="ffb61a", Blue="269fff", White="edf3ef", Aqua="12b896", Brick="af5537",
               Stone="c4b7a5", DarkGlass="18354d", Sky="659fc4", Light="ffeaba", Strap="837459")
mats = {}
def nap(material,bs):
    # A tileable field of curled yarn, baked into a tangent-space normal map.
    import numpy as np
    rng=np.random.default_rng(1903)
    size=512
    height=np.zeros((size,size))
    for scale,amp in [(1,.27),(2,.58),(4,1.3),(8,1.5)]:
        f=rng.normal(size=(size,size))
        for _ in range(scale):
            f=(f*4+np.roll(f,1,0)+np.roll(f,-1,0)+np.roll(f,1,1)+np.roll(f,-1,1))/8
        height+=f*amp
    vec=np.stack([np.roll(height,1,axis)-np.roll(height,-1,axis) for axis in (1,0)]+[np.ones_like(height)*1.5],-1)
    vec/=np.linalg.norm(vec,axis=-1,keepdims=True)
    buf=np.ones((size,size,4),dtype=np.float32)
    buf[:,:,:3]=vec*.5+.5
    img=bpy.data.images.new("FleeceNormal",width=size,height=size,alpha=False)
    img.colorspace_settings.name='Non-Color'
    img.pixels.foreach_set(buf.ravel())
    img.pack()
    tree=material.node_tree
    tex=tree.nodes.new("ShaderNodeTexImage")
    tex.image=img
    norm=tree.nodes.new("ShaderNodeNormalMap")
    tree.links.new(tex.outputs[0],norm.inputs["Color"])
    tree.links.new(norm.outputs[0],bs.inputs["Normal"])

def material(k):
    if k not in mats:
        m = bpy.data.materials.new(k)
        m.use_nodes = True
        bs = m.node_tree.nodes.get("Principled BSDF")
        rgb = tuple((x/255)**2.2 for x in bytes.fromhex(palette[k]))
        bs.inputs["Base Color"].default_value = (*rgb,1)
        bs.inputs["Metallic"].default_value = {"Steel":.76,"Chrome":.88,"Iron":.63,"Trim":.48,"Navy":.32}.get(k,0)
        bs.inputs["Roughness"].default_value = {"Eye":.13,"Chrome":.22,"Plush":1,"Glass":.15,"Sky":.21,"DarkGlass":.17}.get(k,.53)
        if k in ("Light","Blue","Glint"):
            bs.inputs["Emission Color"].default_value = (*rgb,1)
            bs.inputs["Emission Strength"].default_value = 1
        if k=="Plush": nap(m,bs)
        mats[k] = m
    return mats[k]

def link(name,data=None):
    ob = bpy.data.objects.new(name,data)
    scene.collection.objects.link(ob)
    return ob

def begin():
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    random.seed(9)
    verts.clear()
    faces.clear()
    tags.clear()
    sections.clear()

verts,faces,tags,sections = [],[],[],{}
def geom(p,v,f,k,rot=(0,0,0),smooth=False):
    n = len(verts)
    R = Euler(rot).to_matrix() if isinstance(rot,tuple) else rot
    verts.extend(V(p)+R@V(x) for x in v)
    for a in f:
        faces.append(tuple(n+i for i in a))
        tags.append((k,smooth))

def box(p,d,k,rot=(0,0,0)):
    x,y,z = (s/2 for s in d)
    geom(p,[(a*x,b*y,c*z) for c in (-1,1) for b in (-1,1) for a in (-1,1)],
         [(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)],k,rot)

uvs={}
def ball(p,r,k,n=16,h=10,rot=(0,0,0),pear=0):
    x,y,z=r
    v=[(0,0,-z)]
    f=[]
    for j in range(1,h):
        a=pi*(j/h-.5)
        s=cos(a)*(1-pear*sin(a))
        for i in range(n):
            b=tau*i/n
            v.append((x*s*cos(b),y*s*sin(b),z*sin(a)))
    end=len(v)
    v.append((0,0,z))
    for i in range(n):
        l=1+i
        m=1+(i+1)%n
        f.append((0,m,l))
        for j in range(h-2):
            f.append((l,m,m+n,l+n))
            l+=n
            m+=n
        f.append((l,m,end))
    if k=="Plush":
        for index,(a,b,c) in enumerate(v):
            uvs[len(verts)+index]=(math.atan2(b,a)/tau+.5,math.asin(max(-1,min(1,c/z)))/pi+.5,x/6)
    geom(p,v,f,k,rot,True)

def rod(a,b,r,k,n=10):
    a,b=V(a),V(b)
    d=b-a
    v=[(r*cos(tau*i/n),r*sin(tau*i/n),z) for z in (0,d.length) for i in range(n)]
    f=[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)]
    f.extend([tuple(reversed(range(n))),tuple(range(n,n*2))])
    geom(a,v,f,k,d.to_track_quat('Z','Y').to_matrix())

def loop(p,r,t,k,rot=(0,0,0),n=20,m=6):
    v=[]; f=[]
    for i in range(n):
        for j in range(m):
            a,b=tau*i/n,tau*j/m
            v.append(((r[0]+t*cos(b))*cos(a),(r[1]+t*cos(b))*sin(a),t*sin(b)))
            q=i*m; w=(i+1)%n*m; u=(j+1)%m
            f.append((q+j,w+j,w+u,q+u))
    geom(p,v,f,k,rot,True)

def part(name,origin=(0,0,0)):
    data=bpy.data.meshes.new(name)
    data.from_pydata([v-V(origin) for v in verts],[],faces)
    slots={}
    for poly,(k,sm) in zip(data.polygons,tags):
        if k not in slots:
            slots[k]=len(slots)
            data.materials.append(material(k))
        poly.material_index=slots[k]
        poly.use_smooth=sm
    if uvs:
        uv=data.uv_layers.new(name="Weave")
        for poly in data.polygons:
            if poly.vertices[0] not in uvs: continue
            coords=[uvs[i] for i in poly.vertices]
            wrap=max(i[0] for i in coords)-min(i[0] for i in coords)>.5
            for idx,(u,v,factor) in zip(poly.loop_indices,coords):
                uv.data[idx].uv=((u+int(wrap and u<.5))*factor,v*factor*.55)
        uvs.clear()
    ob=link(name,data)
    ob.location=origin
    verts.clear(); faces.clear(); tags.clear()
    return ob

def save(path,rig=False):
    out=OUT/(path+".glb")
    out.parent.mkdir(exist_ok=True,parents=True)
    assert not verts
    bpy.ops.export_scene.gltf(filepath=str(out),export_format='GLB',export_yup=True,
        export_animations=rig,export_animation_mode='NLA_TRACKS',export_force_sampling=True,
        export_skins=rig,export_leaf_bone=False,export_cameras=False,export_lights=False)
    raw=out.read_bytes()
    g=json.loads(raw[20:20+struct.unpack_from('<I',raw,12)[0]])
    tris=sum(g['accessors'][p['indices']]['count']//3 for mesh in g['meshes'] for p in mesh['primitives'])
    print("MODEL",path,tris,[a["name"] for a in g.get("animations",[])],flush=True)


def character():
    begin()
    def bind(name,at,parent="Body"):
        lo=sum(x[1] for x in sections.values())
        sections[name]=(lo,len(verts)-lo,at,parent)
    ball((0,0,24),(15.25,14,20),"Plush",36,26,pear=.22)
    for i in range(29):
        a=-1.34+i*.094
        def belly(b):
            return (0,14*cos(b)*(1-.22*sin(b)),24+20*sin(b))
        rod(belly(a),belly(a+.075),.108,"Stitch",5)
    bind("Body",(0,0,7),None)
    ball((0,0,51),(14.25,13.5,14),"Plush",36,24,pear=.075)
    for i in range(27):
        a=.45+i*.102
        def crown(b):
            return (0,13.5*cos(b)*(1-.075*sin(b)),51+14*sin(b))
        rod(crown(a),crown(a+.083),.08,"Stitch",5)
    for s in [-1,1]:
        ball((s*6.35,11.38,53.3),(1.68,1.12,1.78),"Stitch")
        ball((s*6.35,11.76,53.4),(1.35,1.33,1.48),"Eye",20,12)
        ball((s*6.35-.38,12.98,53.93),(.38,.27,.38),"Glint",10,6)
    # Two curved lips frame the open mouth.
    ball((0,15.5,46.3),(6.65,6.9,1.52),"Bill",24,12,(-.34,0,0))
    ball((0,15.8,47.2),(6.05,6.5,1.15),"Lining",24,10,(-.34,0,0))
    ball((0,17.3,47.15),(3.8,3.8,.69),"Tongue",18,10,(-.29,0,0))
    ball((0,13.9,48.3),(6.45,3.72,2.42),"Lining",20,10)
    ball((0,14.1,51),(5.8,4.2,3.24),"Bill",24,12)
    ball((0,17.75,50.14),(7.4,7.05,1.96),"Bill",30,14)
    for s in [-1,1]:
        ball((s*2.33,17.14,52.73),(.45,.52,.28),"Lining",10,6)
        ball((s*6.27,14.1,49.25),(1.54,2.2,.93),"Bill",14,8)
    bind("Head",(0,0,39))
    for s,side in [(-1,"L"),(1,"R")]:
        ball((s*11.35,0,35.4),(5.1,5.1,4.3),"Plush",18,12)
        ball((s*15.05,0,30.85),(5.02,5.25,11.72),"Plush",20,14,(.14,-s*.52,0))
        ball((s*20.1,1.55,22.95),(3.65,3.85,4.3),"Bill",16,10)
        for j in [-1,0,1]:
            ball((s*(21.35+1.82*j),2.1,20.8+abs(j)*.55),(1.63,2.62,2.65),"Bill",12,8,(.1,-s*.4,0))
        bind("Arm"+side,(s*11,0,37))
        ball((s*9.15,0,11.1),(6.72,7,9.2),"Plush",20,14,(0,s*.09,0))
        ball((s*9.55,2.75,3.17),(6.15,7.2,3.17),"Bill",18,10)
        for j in [-1,0,1]:
            ball((s*9.55+j*3.6,7.5-abs(j)*.85,2.48),(2.65,4.2,2.48),"Bill",14,8)
        bind("Leg"+side,(s*9,0,15))
    ball((0,-16.7,10.2),(7.8,15.6,5.75),"Plush",24,14,(.19,0,0))
    bind("Tail",(0,-8,12))
    body=part("PlushSkin")
    arm=link("MascotRig",bpy.data.armatures.new("MascotRig"))
    bpy.context.view_layer.objects.active=arm
    arm.select_set(True)
    bpy.ops.object.mode_set(mode='EDIT')
    bones=arm.data.edit_bones
    for name,(_,_,at,parent) in sections.items():
        b=bones.new(name)
        b.head=at; b.tail=V(at)+V((0,0,4))
        if parent: b.parent=bones[parent]
    bpy.ops.object.mode_set(mode='OBJECT')
    for name,(start,count,_,_) in sections.items():
        body.vertex_groups.new(name=name).add(list(range(start,start+count)),1,'REPLACE')
    body.parent=arm
    body.modifiers.new("Skin","ARMATURE").object=arm
    arm.animation_data_create()
    ad=arm.animation_data
    for name,frames in dict(Idle=72,Walk=24,Punch1=16,Punch2=16,Punch3=26,Belly=18,Grab=16,Throw=14,Swing=28,Cheer=24,Sit=28).items():
        action=bpy.data.actions.new(name)
        ad.action=action
        for frame in range(0,frames+1,2):
            t=frame/frames
            w=sin(t*tau)
            u=sin(min(1,t*1.7)*pi)
            q=min(t*2,1)
            angles={"Body":(.018*w,0,0),"Head":(.035*w,.05*w,0),"Tail":(-.08*w,.16*w,0)}
            for s,side in [(-1,"L"),(1,"R")]:
                a=.065*w; b=.03*w
                if name=="Walk":
                    a=.5*s*w
                    angles["Leg"+side]=(-.55*s*w,0,0)
                    angles["Body"]=(0,.1*w,.04*w)
                if name.startswith("Punch"):
                    punch=1 if name=="Punch1" else -1
                    if s==punch or name=="Punch3": a,b=1.72*u,.42*u
                    angles["Body"]=(-.12*u,punch*.33*u,0)
                if name=="Grab": a,b=1.15*q,.58*q
                if name=="Throw": a,b=1.15*(1-t)+1.45*sin(pi*t),.55*(1-t)
                if name=="Swing": a,b=2.28+.12*w,.16
                if name=="Belly": a,b=1.3*q,-.54*q
                if name=="Cheer": a,b=2.46+.25*w,-.35
                if name=="Sit":
                    angles["Body"]=(-.22*q,0,0)
                    angles["Head"]=(-.33*q,0,0)
                    angles["Leg"+side]=(1.32*q,0,0)
                angles["Arm"+side]=(a,s*b,0)
            for bone in arm.pose.bones:
                bone.rotation_mode='XYZ'
                bone.rotation_euler=angles.get(bone.name,(0,0,0))
                bone.keyframe_insert("rotation_euler",frame=frame)
            root=arm.pose.bones["Body"]
            root.location.y={"Walk":.85*abs(w),"Sit":-5*q,"Idle":.26*w}.get(name,0)
            root.keyframe_insert("location",frame=frame)
        ad.action=None
        track=ad.nla_tracks.new()
        track.name=name
        track.strips.new(name,0,action)
        track.mute=True
    for track in ad.nla_tracks: track.mute=False
    save("kaiju/plush_platypus_kaiju",True)
character()


def building(name,w,h,stories,skin):
    begin()
    tower=stories==35
    count=6 if tower else 4
    r=w*.39
    for i in range(count):
        x=-r+2*r*(i//2)/(count//2-1)
        y=r if i%2==0 else -r
        box((x,y,6),(3,3,12),"Stone")
        for z in [.6,10.8]:
            box((x,y,z),(3.35,3.35,1.2),"Trim")
        for j in range(3):
            box((x,y,1.6+j*.75),(3.06,3.06,.46),"Yellow")
        part("Pillar_%02d"%(i+1),(x,y,6))
    seg=(h-12)/12
    for i in range(4):
        group=link("FloorChunk_%d"%i)
        for j in range(3):
            k=i*3+j
            z=12+seg*(k+.5)
            box((0,0,z),(w-.85,w-.85,seg-.12),skin if not tower else "DarkGlass")
            box((0,0,z+seg*.5-.22),(w-.5,w-.5,.33),"Stone")
            for sign in [-1,1]:
                box((sign*(w/2-.6),0,z),(.55,w-1,seg*.42),"Trim")
            part("Fracture_%02d"%k,(0,0,z)).parent=group
    n=14 if tower else 3 if stories==12 else 6
    height=(h-12)/stories
    for face in range(4):
        a=face*pi/2
        def panel(x,y,z,b,d,t,k):
            box((cos(a)*x-sin(a)*y,sin(a)*x+cos(a)*y,z),(b,d,t),k,(0,0,a))
        for i in range(stories):
            z=12+(i+.5)*height
            panel(0,w/2,z-height*.45,w+.25,.55,.32,"Steel" if tower else "Stone")
            if tower:
                for bay in range(3):
                    panel((bay-1)*w/3,w/2,z,w/3,.15,height-.16,random.choice(["Glass","Glass","Sky","DarkGlass"]))
            else:
                panel(0,w/2,z,w,.16,height-.12,skin)
                for j in range(n):
                    x=w*((j+.5)/n-.5)
                    panel(x,w/2+.14,z,w/n*.69,.18,height*.72,"DarkGlass" if random.random()<.7 else "Glass")
                    panel(x,w/2+.21,z-height*.36,w/n*.78,.45,.18,"Stone")
        for j in range(n+1):
            panel(w*(j/n-.5),w/2+.18,(h+12)/2,.18 if tower else .44,.25,h-12,"Steel" if tower else skin)
        panel(0,w/2,11.3,w+.5,.68,1.5,"Stone")
        panel(0,w/2,h-.55,w+.5,.58,1.1,"Chrome")
        for j in range(8):
            panel((j-3.5)*w/8,w/2-1.25,5.5,w/8-.12,.15,10.2,"DarkGlass")
        if not tower:
            for i in range(12):
                panel(w*((i+.5)/12-.5),w/2+1,8.7,w/12,2.4,.64,skin if i%2 else "White")
    box((0,0,h-.18),(w,w,.35),"Trim")
    for s in [-1,1]:
        box((s*w*.2,0,h-.2),(w*.26,w*.35,.4),"Steel")
    part("CurtainGlass")
    link("RoofAnchor").location=(0,0,h)
    save("buildings/"+name)

building("glass_tower_35f",36,135,35,"Glass")
building("brick_shop_12f",24,46,12,"Brick")
building("market_5f",18,24,5,"Aqua")
begin()
for i in range(147):
    a=random.random()*tau
    r=random.random()*12
    x,y=r*cos(a),r*sin(a)
    z=(14-r)*random.uniform(.18,.48)+1.5
    box((x,y,z),(random.uniform(2,6),random.uniform(1.5,5),1.4),random.choice(["Stone","Trim","Glass","Steel"]),(.4*sin(i),.38*cos(i),a))
    if i<75:
        rod((x,y,z),(x+2*cos(a),y+2*sin(a),z+3),.075,"Iron",6)
    if i<42:
        box((x,y,z+1),(1.5,.12,1.8),"Sky",(.7,a,a))
box((0,0,.75),(20,20,1.5),"Trim")
part("Rubble")
save("buildings/ruin_mound")


def vehicle(name,kind):
    begin()
    mini=kind in ("taxi","car")
    tank=kind=="tank"
    w,l=(2.7,5) if mini else (4,13) if tank else (4.85,9)
    tint={"taxi":"Yellow","car":"White","tank":"Red"}.get(kind,"Navy")
    radius=.49 if mini else .85
    pairs=[-1.56,1.56] if mini else [-5.15,-3.2,1.5,4.8] if tank else [-3,-1,2.85]
    for s in [-1,1]:
        for y in pairs:
            def hub(start,end,r,k):
                rod((s*(w*.5+start),y,radius),(s*(w*.5+end),y,radius),r,k,16)
            hub(-.56,.03,radius,"Rubber")
            hub(.03,.08,radius*.64,"Steel")
            hub(.08,.13,radius*.34,"Iron")
            for i in range(6):
                a=tau*i/6
                box((s*(w*.5+.14),y+radius*.48*cos(a),radius+radius*.48*sin(a)),(.04,.105,.105),"Chrome")
    box((0,0,radius*1.51),(w*.86,l,.6),"Iron")
    z=radius*2
    box((0,0,z),(w*.97,l,.58 if mini else .85),tint)
    for s in [-1,1]:
        for sign in [-1,1]:
            box((w*.34*s,sign*l/2,z),(.54,.13,.25 if mini else .44),"Light" if sign>0 else "Red")
        box((0,l/2*s,z-.3),(w,.22,.2),"Chrome")
    for j in range(7):
        box((w*(j-3)*.072,l/2+.02,z),(.11,.13,.33 if mini else .72),"Rubber")
    cab=0 if mini else l*.5-2
    height=.72 if mini else 1.9
    box((0,cab,z+height*.48),(w*.91,2.86,height),tint)
    # Sloped windscreen with a recessed roofline.
    roof=w*.39
    v=[(side*dx,front*dy,dz) for dx,dy,dz in [(w*.45,1.46,-.37*height),(roof,1.08,.37*height)] for front in (-1,1) for side in (-1,1)]
    geom((0,cab,z+height),v,[(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)],"DarkGlass")
    box((0,cab,z+height*1.4),(w*.83,2.36,.19),tint)
    for s in [-1,1]:
        for i in [-1,0,1]:
            box((s*w*.412,cab+i*1.24,z+height),(.15,.14,height*.86),tint,(i*.26/height,-s*.13,0))
        box((s*w*.5,cab+1,z+height),(.34,.27,.24),"Trim")
        box((s*w*.458,cab-.21,z+height*.48),(.12,.5,.1),"Chrome")
    if mini:
        for s in [-1,1]:
            for sign in [-1,1]:
                rod((s*.88,sign*2.53,z),(s*.88,sign*2.62,z),.17,"Light" if sign>0 else "Red",12)
        if kind=="taxi":
            box((0,0,2.21),(1.1,.45,.32),"Light")
            for i in range(13):
                for s in [-1,1]:
                    box((s*w*.49,(i-6)*.32,1.12),(.05,.22,.18),"Rubber" if i%2 else "White")
        part("Body")
    elif tank:
        rod((0,-6,3.44),(0,2.67,3.44),1.69,"Chrome",24)
        for y in [-6,2.67]:
            ball((0,y,3.44),(1.69,.36,1.69),"Steel",20,10)
        for y in [-5.8,-3,-.3,2.45]:
            rod((0,y,3.44),(0,y+.16,3.44),1.75,"Trim",24)
            rod((0,y,5),(0,y,5.28),.42,"Iron")
        for s in [-1,1]:
            box((s*1.71,-1.65,3.44),(.11,8.55,.38),"Red")
            rod((s*1.78,2.89,1.7),(s*1.78,2.89,5.54),.14,"Chrome")
        part("FuelTanker")
    else:
        box((0,-1.62,2.63),(w*.94,5.38,2.3),"Navy")
        for s in [-1,1]:
            for j in range(5):
                box((s*w*.475,-3.73+j,2.86),(.14,.88,1.48),"Trim")
            for j in range(3):
                box((s*w*.49,-1.55,2.1+.16*j),(.12,5,.08),"Steel")
        for i in range(8):
            box(((i-3.5)*w*.11,cab+1.37,3.6),(.055,.08,1.34),"Iron")
        part("Armor")
        for s in [-1,1]:
            pt=(s*1.13,cab,4.62)
            box(pt,(1.45,.55,.38),"Red" if s<0 else "Blue")
            part("BeaconRed" if s<0 else "BeaconBlue",pt)
        for side in [-1,1]:
            for j in range(6):
                box((side*2.43,2.25+j*.15,2.57),(.1,.08,.72),"Rubber")
            box((side*2.27,2.7,1.45),(.62,2.45,.22),"Steel")
            rod((side*1.93,.92,2.3),(side*1.93,.92,4.8),.15,"Trim")
        rod((0,-1.68,3.74),(0,-1.68,4.17),1.6,"Iron",16)
        if kind=="water":
            box((0,-1.68,4.58),(2,1.8,.99),"Trim")
            for x in [-.47,.47]:
                rod((x,-1.62,4.9),(x,1.5,5.88),.28,"Steel")
                rod((x,1.35,5.84),(x,1.65,5.93),.36,"Blue")
            mount="WaterTurret"
        elif kind=="harpoon":
            rod((-1.52,-1.75,4.92),(1.52,-1.75,4.92),.8,"Yellow",16)
            for i in range(11):
                x=(i-5)*.26
                rod((x-.07,-1.75,4.92),(x+.07,-1.75,4.92),.88,"Iron")
            rod((0,-1.75,5.32),(0,1.3,6.4),.22,"Yellow")
            for s in [-1,1]:
                rod((0,1.3,6.4),(s*.75,.46,6.12),.17,"Steel")
            mount="Winch"
        else:
            for x in [-1.4,0,1.4]:
                for j in range(2):
                    a=V((x,-3.75,4.27+j*1.21)); b=a+V((0,4.1,2.02))
                    rod(a,b,.58,"Trim",14)
                    rod(b,b+V((0,.15,.076)),.49,"Rubber",14)
                    rod(a.lerp(b,.8),a.lerp(b,.85),.6,"Yellow",14)
            mount="Launcher"
        part(mount,(0,-1.68,3.75))
    save("vehicles/"+name)
for name,kind in zip(["fuel_tanker","water_cannon_truck","harpoon_winch_truck","sam_missile_truck","taxi","sedan"],["tank","water","harpoon","sam","taxi","car"]):
    vehicle(name,kind)


begin()
for i in range(4):
    a=i*pi/2
    points=[(0,8),(2.6,6.9),(4.25,4.6),(4.34,2.4),(2.48,.49)]
    def point(pair):
        return V((pair[0]*cos(a),pair[0]*sin(a),pair[1]))
    for u,v in zip(points,points[1:]):
        rod(point(u),point(v),.48,"Yellow",8)
        ball(point(v),(.49,.49,.49),"Iron",8,5)
    rod(point(points[-1]),point((1.75,.24)),.24,"Steel")
rod((0,0,6.9),(0,0,10),1.24,"Yellow",14)
loop((0,0,10.7),(1,1),.28,"Iron",(pi/2,0,0))
part("FourClaws")
save("gadgets/grapple_claw")
begin()
for x in [-1,0,1]:
    for y in [-1,0,1]:
        for z in [-1,0,1]:
            ball((x*3.7,y*3.7,6+z*3.4),(2.67,2.66,2.6),"White",9,6)
for s in [-1,1]:
    for axis in [-1,1]:
        box((s*2.88,axis*6.26,6),(.66,.22,12.1),"Strap")
        box((axis*6.26,s*2.88,6),(.22,.66,12.1),"Strap")
        box((0,axis*6.28,6+s*2.75),(12.5,.26,.62),"Strap")
        box((axis*6.28,0,6+s*2.75),(.26,12.5,.62),"Strap")
        box((s*2.88,0,6+axis*5.89),(.66,12.55,.2),"Strap")
    for d in [(4.6,.35,1.45),(1.45,.35,4.6)]:
        box((0,6.53*s,6),d,"Aqua")
part("CottonBale")
save("gadgets/cotton_bale")
begin()
ball((0,0,4.5),(4.5,4.5,4.5),"Iron",24,16)
for axis in [(0,0,0),(pi/2,0,0),(0,pi/2,0)]:
    loop((0,0,4.5),(4.36,4.36),.32,"Trim",axis,28,6)
for i in range(12):
    a=i*pi/6
    ball((4.58*cos(a),4.58*sin(a),4.5),(.23,.23,.23),"Steel",8,5)
part("IronBall")
for i in range(5):
    loop((0,0,9.5+1.6*i),(.74,1.12),.21,"Steel",(pi/2,0,pi/2*(i%2)),14,6)
part("Chain")
save("gadgets/wrecking_ball")
begin()
for i in range(16):
    a=tau*i/16
    for s in [-1,1]:
        def cage(z):
            b=a+s*.014*z
            return (cos(b)*(24-.07*z),sin(b)*(24-.07*z),z)
        for j in range(3):
            rod(cage(j*14),cage(j*14+14),.24,"Blue",5)
for j in range(7):
    loop((0,0,.29+6.9*j),(24-.48*j,24-.48*j),.29,"Blue",(0,0,0),24,5)
for x in range(-18,19,4):
    y=(21**2-x*x)**.5
    rod((x,-y,42),(x,y,42),.25,"Blue",5)
part("AlloyNet")
save("gadgets/capture_net")
