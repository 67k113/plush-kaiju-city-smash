"""Blender -b --factory-startup -P tools/slice_city.py -- assets/models
Bake once, never cut triangles at runtime. Local XYZ in the meshes is shared by all cells.
The single surface per skin uses UV.x as a material id and linear vertex colour as paint.
"""
import bpy, math, random, sys
from mathutils import Vector as V
from pathlib import Path
from math import sin,cos,pi,tau
root=Path(sys.argv[sys.argv.index("--")+1]).resolve()
class Batch:
    def __init__(self):
        self.v,self.f,self.c,self.id=[],[],[],[]
    def poly(self,points,rgb,slot=0):
        n=len(self.v)
        self.v.extend(tuple(p) for p in points)
        self.c.extend([tuple(rgb[:3])+(1.,)]*len(points))
        self.id.extend([slot]*len(points))
        for j in range(2,len(points)):
            self.f.append((n,n+j-1,n+j))
    def box(self,center,dim,rgb,slot=0):
        x,y,z=[s/2 for s in dim]
        p=[V(center)+V((a*x,b*y,c*z)) for c in (-1,1) for b in (-1,1) for a in (-1,1)]
        for face in [(0,2,3,1),(4,5,7,6),(0,1,5,4),(1,3,7,5),(3,2,6,7),(2,0,4,6)]:
            self.poly([p[i] for i in face],rgb,slot)
    def rod(self,a,b,r):
        a,b=V(a),V(b)
        axis=(b-a).normalized()
        u=axis.orthogonal().normalized()*r
        v=axis.cross(u)
        ring=[u*cos(tau*i/5)+v*sin(tau*i/5) for i in range(5)]
        for i in range(5):
            p,q=ring[i-1],ring[i]
            self.poly([a+p,a+q,b+q,b+p],(.205,.075,.028),6)
    def finish(self,name):
        data=bpy.data.meshes.new(name)
        data.from_pydata(self.v,[],self.f)
        colors=data.color_attributes.new(name='Color',type='FLOAT_COLOR',domain='POINT')
        for i,c in enumerate(self.c): colors.data[i].color=c
        uv=data.uv_layers.new(name="Surface")
        for loop in data.loops: uv.data[loop.index].uv=(float(self.id[loop.vertex_index]),1-self.groups[loop.vertex_index] if hasattr(self,'groups') else 0)
        bpy.context.scene.collection.objects.link(bpy.data.objects.new(name,data))

def clip(points,axis,limit,sign):
    out=[]
    for i,q in enumerate(points):
        p=points[i-1]
        a,b=(p[axis]-limit)*sign,(q[axis]-limit)*sign
        if a*b<0: out.append(p.lerp(q,a/(a-b)))
        if b>=0: out.append(q)
    return out

def interior(i,r,t,n):
    # Continuous floor decks behind the facade. The impact field cuts back the
    # concrete further than the steel, exposing snapped bars inside the crater.
    frame,stump=Batch(),Batch()
    sx,sy=1 if i&1 else -1,-1 if i&2 else 1
    z0=(i//4)*t
    def box(dest,x,y,z,w,d,h,clr,kind=5):
        dest.box((sx*x,sy*y,z0+z),(w,d,h),clr,kind)
    for j in range(n):
        z=.28+j*t/n
        depth=r-.56
        clr=random.uniform(.092,.16)
        box(frame,depth/2,depth/2,z,depth,depth,.39,(clr,clr*.967,clr*.89))
        for a in [.26,.73]:
            box(frame,r*a,depth/2,z-.26,.36,depth,.51,(.064,.060,.056))
            box(frame,depth/2,r*a,z-.26,depth,.36,.51,(.064,.060,.056))
        # Dark room returns and a strip of exposed ceiling services.
        for axis in [0,1]:
            def pos(u,v,h):
                return V((sx*(v if axis else u),sy*(u if axis else v),z0+h))
            def member(u,v,h,w,d,b,col,slot=5):
                frame.box(pos(u,v,h),(d,w,b) if axis else (w,d,b),col,slot)
            member(r*.49,r*.23,z+t/n*.48,r*.97,.2,t/n*.92,(.026,.031,.037))
            member(r*.52,r*.58,z+t/n-.72,r*.88,.20,.18,(.108,.103,.092),6)
            for l in range(9):
                u=r*(l+random.uniform(.11,.92))/9
                p=pos(u,r-.42,z-.14)
                q=pos(u+.28,r*.58,z-.16)
                stump.rod(p,q,.046)
                stump.rod(q,pos(u-.19,r*.32,z-.42),.048)
            for l in range(4):
                u=r*(l+.47)/4
                member(u,r*.96,z+t/n*.46,.107,.133,t/n*.92,(.095,.102,.118),6)
                p=pos(u,r-.42,z)
                q=p+V((.14,.17,random.uniform(.26,1.44)))
                stump.rod(p,q,.057)
                stump.rod(q,q+V((.39,.42,.57)),.043)
    for x,y in [(.32,.45),(.34,.84),(.84,.34),(.81,.8)]:
        box(frame,x*r,y*r,t*.5,.59,.59,t,(.108,.104,.1))
    frame.finish("InteriorSkeleton_%02d"%i)
    stump.finish("BrokenStump_%02d"%i)

def halfspace(poly,normal,bound):
    # Sutherland-Hodgman against the perpendicular bisector between two seeds.
    out=[]
    p=poly[-1]
    a=normal.dot(p)-bound
    for q in poly:
        b=normal.dot(q)-bound
        if (a<0)!=(b<0):
            out.append(p.lerp(q,a/(a-b)))
        if b<=0: out.append(q)
        p,a=q,b
    return out

def rubble(k,cells,r,t,n):
    # Clip the original surfaces to one deck before the lateral Voronoi cut.
    for floor in range(n):
        lo=k*t+floor*t/n
        hi=lo+t/n
        band=Batch()
        for cell in cells:
            for f in cell.f:
                if min(cell.v[a][2] for a in f)>hi or max(cell.v[a][2] for a in f)<lo: continue
                face=clip(clip([V(cell.v[a]) for a in f],2,lo,1),2,hi,-1)
                if len(face)>=3: band.poly(face,cell.c[f[0]],cell.id[f[0]])
        deck_fragments(k,floor,[band],r,t/n,lo)

def secondary(frag):
    # Four matching pieces with a common pivot until the first collision.
    out=Batch()
    out.groups=[]
    mid=V([(max(v[j] for v in frag.v)+min(v[j] for v in frag.v))*.5 for j in range(3)])
    for i in range(4):
        a=V((1,.36,.22))*(1 if i&1 else -1)
        b=V((-.23,1,-.44))*(1 if i&2 else -1)
        for f in frag.f:
            poly=halfspace([V(frag.v[j]) for j in f],a,a.dot(mid))
            if len(poly)<3: continue
            poly=halfspace(poly,b,b.dot(mid))
            if len(poly)<3: continue
            out.poly(poly,frag.c[f[0]],frag.id[f[0]])
            out.groups.extend([i]*len(poly))
    return out

def deck_fragments(k,floor,cells,r,t,z0):
    rng=random.Random(9731+int(r)*11+k+floor*101)
    sites=[]
    count=9 if r>=16 else 6
    for m in range(count):
        a=(m+rng.uniform(-.17,.17)+.31*floor+.09*k)*tau/count
        u,v=cos(a),sin(a)
        reach=r*rng.uniform(.68,.94)/max(abs(u),abs(v))
        sites.append(V((reach*u,reach*v,z0+t*rng.uniform(.18,.82))))
    sites.append(V((r*rng.uniform(-.15,.15),r*rng.uniform(-.15,.15),z0+t*.5)))
    height=V((0,0,1))
    cuts=[]
    fragments=[Batch() for s in sites]
    for p in sites:
        cuts.append([(q-p,(q-p).dot((p+q)*.5)) for q in sorted(sites,key=lambda q:(q-p).length_squared) if p!=q])
    def trim(face,i):
        for normal,bound in cuts[i]:
            face=halfspace(face,normal,bound)
            if len(face)<3: return []
        return face
    def split(face,color,slot):
        centre=sum(face,V())/len(face)
        radius=max((q-centre).length for q in face)
        candidates=sorted(((s-centre).length,i) for i,s in enumerate(sites))
        nearest=candidates[0][1]
        if candidates[1][0]-candidates[0][0]>radius*2:
            fragments[nearest].poly(face,color,slot)
            return
        for delta,i in candidates:
            if delta>candidates[0][0]+radius*2: break
            poly=trim(face,i)
            if poly: fragments[i].poly(poly,color,slot)
    for cell in cells:
        for f in cell.f:
            split([V(cell.v[a]) for a in f],cell.c[f[0]],cell.id[f[0]])
    # Cap every deck at the split so oblique sections have real thickness.
    for z in [z0+.35]:
        edge=r-.52
        poly=[V((a*edge,b*edge,z)) for a,b in [(-1,-1),(1,-1),(1,1),(-1,1)]]
        for i,frag in enumerate(fragments):
            deck=trim(poly,i)
            if not deck: continue
            down=height*.36
            frag.poly(deck,(.142,.135,.122),5)
            frag.poly([p-down for p in deck[::-1]],(.066,.067,.068),5)
            for b,a in zip(deck,deck[-1:]+deck[:-1]):
                frag.poly([a,b,b-down,a-down],(.236,.212,.178),5)
                if (b-a).length>3.8:
                    p=a.lerp(b,.39)-down*.58
                    out=(b-a).cross(height).normalized()
                    q=p+out*rng.uniform(.42,1.34)
                    frag.rod(p,q,.065)
                    frag.rod(q,q+out*.35-height*.54,.055)
    beams=Batch()
    for x in [-.79,-.28,.28,.79]:
        for y in [-.79,-.28,.28,.79]:
            beams.box((x*r,y*r,z0+t*.5),(.55,.57,t),(.088,.082,.075),5)
    for f in beams.f: split([V(beams.v[a]) for a in f],beams.c[f[0]],5)
    for i,frag in enumerate(fragments):
        if frag.f: secondary(frag).finish("Shard_%02d_%02d_%02d"%(k,floor,i))

def export(file):
    bpy.ops.export_scene.gltf(filepath=str(root/('buildings/'+file+'.glb')),
            export_format='GLB',export_animations=False,export_materials='NONE',
            export_vertex_color='ACTIVE',export_all_vertex_colors=True,export_yup=True)

def bake(name,w,h,tiers):
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    random.seed(w)
    r,t=w*.5,h/tiers
    cells=[Batch() for i in range(tiers*4)]
    for path in ['buildings/'+name,'street/front_%d'%w]:
        bpy.ops.import_scene.gltf(filepath=str(root/(path+'.glb')))
    for obj in list(bpy.context.scene.objects):
        if obj.type!='MESH' or not obj.name.startswith(('CurtainGlass','Arcade','Pillar_')): continue
        m=obj.data
        points=[obj.matrix_world@v.co for v in m.vertices]
        slots=[]
        for mat in m.materials:
            key=mat.name.split('.')[0]
            shader=mat.node_tree.nodes.get("Principled BSDF") if mat.use_nodes else None
            rgb=shader.inputs['Base Color'].default_value[:] if shader else mat.diffuse_color[:]
            kind=0
            if key in ('Glass','DarkGlass','Sky'):
                kind=4 if obj.name.startswith("Arcade") else 1
            if key=='Brick': kind=2
            if key in ('Steel','Chrome','Bronze','Iron'):
                kind=3
                if key=='Steel' and w==36: rgb=(.081,.12,.149)
            if key=='Light': kind=7
            slots.append((rgb,kind))
        for f in m.polygons:
            face=[points[j] for j in f.vertices]
            lo=min(p.z for p in face)
            hi=max(p.z for p in face)
            for k in range(tiers):
                if hi<k*t or lo>(k+1)*t: continue
                layer=clip(face,2,k*t,1) if k else face
                if k+1<tiers: layer=clip(layer,2,(k+1)*t,-1)
                for q in range(4):
                    part=clip(clip(layer,0,0,1 if q&1 else -1),1,0,-1 if q&2 else 1)
                    if len(part)>=3: cells[k*4+q].poly(part,*slots[f.material_index])
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for i,c in enumerate(cells):
        assert c.f
        if tiers==4:
            for d in range(2):
                x,y=(r/2,r+.36) if d==0 else (r+.36,r/2)
                c.box(((1 if i&1 else -1)*x,(-1 if i&2 else 1)*y,12+(i//4)*(h-12)/4+.55),
                      (r,.21,1.08) if d==0 else (.21,r,1.08),(.92,.36,.042),3)
        c.finish('IntactFacade_%02d'%i)
        interior(i,r,t,9 if tiers==4 else 6 if w==24 else 3)
    export("cells_%d"%w)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.object.delete(use_global=False)
    for k in range(tiers):
        rubble(k,cells[k*4:k*4+4],r,t,9 if tiers==4 else 6 if w==24 else 3)
    export("shards_%d"%w)
    print('BAKED',w,[(len(c.f)) for c in cells])
for args in [('glass_tower_35f',36,135,4),('brick_shop_12f',24,46,2),('market_5f',18,24,2)]:
    bake(*args)
