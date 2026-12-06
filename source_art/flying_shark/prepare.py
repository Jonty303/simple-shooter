"""Blender background tool. Open the original shark .blend and run this script."""
from pathlib import Path
import math
import json
import bpy
import bmesh
import numpy as np
from mathutils import Matrix, Vector

art = Path(__file__).resolve().parent
root = art.parents[1]
assert Path(bpy.data.filepath).resolve() == (root/"assets/models/Tripo_FlyingShark.blend").resolve()
bpy.context.preferences.filepaths.save_version = 0
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
assert len(meshes) == 1
body = meshes[0]
for obj in list(bpy.context.scene.objects):
    if obj != body:
        bpy.data.objects.remove(obj, do_unlink=True)
body.name = "FlyingSharkArmour"
mesh = body.data
bm = bmesh.new()
bm.from_mesh(mesh)
bmesh.ops.remove_doubles(bm, verts=list(bm.verts), dist=1e-7)
# Preserve open panel boundaries. Restrict winding repairs to adjacent inconsistent faces.
bad = {f for e in bm.edges if e.is_manifold and not e.is_contiguous for f in e.link_faces}
if bad:
    bmesh.ops.recalc_face_normals(bm, faces=list(bad))
bm.to_mesh(mesh)
bm.free()
transform = Matrix.Translation((0,0,.27)) @ Matrix.Rotation(math.pi,4,'Z') @ Matrix.Scale(1.16,4) @ body.matrix_world
mesh.transform(transform)
body.matrix_world = Matrix.Identity(4)
mesh.update()
bpy.context.scene.unit_settings.system = 'METRIC'
mat = body.active_material
mat.name = "Red armour and graphite"
nodes = mat.node_tree.nodes
bsdf = next(n for n in nodes if n.type == "BSDF_PRINCIPLED")
base = bsdf.inputs['Base Color'].links[0].from_node.image
bsdf.inputs['Roughness'].default_value = .57
bsdf.inputs['Metallic'].default_value = .22
# Select yellow-orange lamps by channel ratio, rejecting dark red painted armour.
temp = base.copy()
temp.scale(512,512)
pixels = np.empty(512*512*4, np.float32)
temp.pixels.foreach_get(pixels)
pixels = pixels.reshape(-1,4)
r,g,b = pixels[:,0],pixels[:,1],pixels[:,2]
mask = (r > .27) & (g > .09) & (g > .23*r) & (g < .94*r) & (b < .49*g)
pixels[~mask,:3] = 0
bpy.data.images.remove(temp)
em = bpy.data.images.new("Amber indicators",512,512,alpha=False)
em.pixels.foreach_set(pixels.ravel())
em.pack()
node = nodes.new('ShaderNodeTexImage')
node.image = em
mat.node_tree.links.new(node.outputs['Color'],bsdf.inputs['Emission Color'])
bsdf.inputs['Emission Strength'].default_value = 1.4
tip = max((v.co for v in mesh.vertices if abs(v.co.x)<.15),key=lambda v:v.y)
print("FRONT TIP",list(tip))
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=str(art/"flying_shark_v01.blend"),compress=True)
base.scale(1024,1024)
base.pack()
bpy.ops.object.select_all(action='DESELECT')
body.select_set(True)
bpy.context.view_layer.objects.active=body
runtime = root/"assets/flying_shark"
runtime.mkdir(exist_ok=True)
candidates=root/"build/m04-candidates"
candidates.mkdir(parents=True,exist_ok=True)
mod = body.modifiers.new("Runtime reduction","DECIMATE")
rows=[]
for ratio in [.5,.77,1.0]:
    mod.ratio=ratio
    bpy.context.view_layer.update()
    result=body.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    result.calc_loop_triangles()
    path=runtime/"flying_shark_v01.glb" if ratio==.77 else candidates/f"shark-{ratio}.glb"
    bpy.ops.export_scene.gltf(filepath=str(path), use_selection=True, export_apply=True, export_format="GLB", export_animations=False,export_image_format="AUTO")
    rows.append(dict(ratio=ratio,triangles=len(result.loop_triangles),bytes=path.stat().st_size))
(root/"docs/m04/candidates.json").write_text(json.dumps(rows,indent=2))
