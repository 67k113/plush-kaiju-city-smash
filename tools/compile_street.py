"""Blender 4.5 -b --factory-startup -P tools/compile_street.py -- SOURCE_DIR assets/models/street.
Use the original Poly Haven 1K glTF files (see SURFACE_SOURCES.md).
Bake the static parts together for MultiMesh use. Never modify the downloads.
"""
import sys, bpy
from mathutils import Matrix, Vector
from pathlib import Path

src, dest = [Path(s).resolve() for s in sys.argv[sys.argv.index("--")+1:]]
dest.mkdir(exist_ok=True, parents=True)

def load(asset):
    bpy.ops.object.select_all(action='SELECT')
    bpy.ops.object.delete(use_global=False)
    bpy.ops.import_scene.gltf(filepath=str(src/asset/(asset+"_1k.gltf")))
    bpy.context.view_layer.update()
    return {ob.name:ob for ob in bpy.context.scene.objects if ob.type=='MESH'}

def compile_asset(name, nodes, target=3500, center=True):
    bpy.ops.object.select_all(action='DESELECT')
    copies=[]
    for ob, shift in nodes:
        copy=ob.copy()
        copy.data=ob.data.copy()
        copy.parent=None
        tr=ob.matrix_world.copy()
        if shift is not None:
            tr.translation=shift
        copy.data.transform(tr)
        copy.matrix_world=Matrix.Identity(4)
        bpy.context.scene.collection.objects.link(copy)
        copy.select_set(True)
        copies.append(copy)
    bpy.context.view_layer.objects.active=copies[0]
    bpy.ops.object.join()
    obj=copies[0]
    obj.name=name
    data=obj.data
    if center:
        lo,hi=[Vector([fn(v.co[i] for v in data.vertices) for i in range(3)]) for fn in (min,max)]
        data.transform(Matrix.Translation((-(lo.x+hi.x)*.5,-(lo.y+hi.y)*.5,-lo.z)))
    triangles=sum(len(p.vertices)-2 for p in data.polygons)
    if triangles>target:
        mod=obj.modifiers.new("Street LOD","DECIMATE")
        mod.ratio=target/triangles
        mod.use_collapse_triangulate=True
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.shade_smooth_by_angle(angle=0.58)
    bpy.context.view_layer.update()
    print("KIT",name,triangles,"->",len(obj.data.loop_triangles),obj.dimensions[:],flush=True)
    if name.startswith("historic_"):
        modules.append(obj)
        return
    bpy.ops.export_scene.gltf(filepath=str(dest/(name+".glb")),use_selection=True,
        export_format="GLB",export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
    bpy.data.objects.remove(obj,do_unlink=True)

o=load("modular_street_seating")
bench=[(o["legs_single"],(-.997,0,0)),(o["legs_single"],(.997,0,0)),
       (o["arm_rest_01"],(-.997,0,.42)),(o["arm_rest_01"],(.997,0,.42)),
       (o["back_support_l"],(.94,0,.45)),(o["back_support_r"],(-.94,0,.45)),
       (o["crossbar"],(0,0,.16)),(o["seat"],(0,0,.45)),(o["seat_back"],(0,0,.44))]
compile_asset("bench",bench,3000)
o=load("metal_trash_can")
compile_asset("bin",[(ob,None) for n,ob in o.items() if "rust" not in n],1800)
o=load("planter_box_02")
compile_asset("planter",[(o["planter_box_02"],None)],1600)
modules=[]
o=load("modular_urban_apartments_facade")
# Each tile spans a three metre bay. Front faces Godot +Z.
for mode,parts in {
        "historic_window":["wall_window_centered_large_01","window_centered_large_01"],
        "historic_double":["wall_window_centered_double_01","window_centered_double_01"],
        "historic_door":["wall_door_centered_large_01","door_centered_large_01"],
        "historic_cap":["crown_standard_standard_01"]}.items():
    compile_asset(mode,[(o[k],(1.5,0,0)) for k in parts],1400,False)

bpy.ops.object.select_all(action="DESELECT")
for tile in modules: tile.select_set(True)
bpy.ops.export_scene.gltf(filepath=str(dest/"historic.glb"),use_selection=True,
    export_format="GLB",export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
