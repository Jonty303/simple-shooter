"""Build the M03B editable master and three GLBs from the untouched Tripo scene."""
from collections import defaultdict
from math import cos, radians
from pathlib import Path

import bmesh
import bpy
import numpy as np
from mathutils import Matrix, Vector

ART = Path(__file__).resolve().parent
ROOT = ART.parents[1]
RUNTIME = ROOT / "assets/player_tank"
RUNTIME.mkdir(parents=True,exist_ok=True)
SOURCE = ROOT / "assets/models/Tripo_GravTank.blend"
assert Path(bpy.data.filepath).resolve() == SOURCE.resolve()
scene = bpy.context.scene
if bpy.data.use_autopack:
    bpy.ops.file.autopack_toggle()
scene.unit_settings.system = 'METRIC'
scene.unit_settings.scale_length = 1
bpy.context.preferences.filepaths.save_version = 0
source_frame = Matrix.Diagonal(Vector((-1.8,-1.8,1.8,1))) @ Matrix.Translation((0,-.001783,0))
mount = source_frame @ Vector((.007,.0958,.319))
missiles = []
parts = {}
names = {10:"Chassis_and_Hover_Pods",7:"Bearing_Socket",9:"Bearing_Collar",
         33:"Turret_and_Main_Cannon",8:"Twin_Launcher"}
salvos = {77:"Right_Lower_Outer",94:"Right_Lower_Middle",78:"Right_Lower_Inner",
          98:"Right_Upper_Outer",95:"Right_Upper_Middle",99:"Right_Upper_Inner",
          88:"Left_Lower_Inner",225:"Left_Lower_Middle",90:"Left_Lower_Outer",
          101:"Left_Upper_Inner",102:"Left_Upper_Middle",103:"Left_Upper_Outer"}
# Looking forward (+Y), source +X becomes the vehicle's left (-X).
for o in list(scene.objects):
    if o.type == 'MESH':
        parts[int(o.name.rsplit('_',1)[1])] = o
    elif o.name != 'ROOT':
        bpy.data.objects.remove(o,do_unlink=True)
root = bpy.data.objects['ROOT']
root.name = 'Player_Tank'
def empty(name, parent, location):
    o = bpy.data.objects.new(name,None)
    scene.collection.objects.link(o)
    o.parent, o.location = parent,location
    o.empty_display_size = .08
    return o
hull = empty('Hull',root,(0,0,0))
turret = empty('Turret_Pivot',root,mount)


def remove_fragment(mesh, low, high):
    # Isolated six-point reconstruction fleck on chassis and single interior
    # missile triangle. Select the complete geometric island through split seams.
    bm = bmesh.new()
    bm.from_mesh(mesh)
    seeds = {v for v in bm.verts if all(a<=x<=b for x,a,b in zip(v.co,low,high))}
    by_position = defaultdict(list)
    for v in bm.verts:
        by_position[tuple(v.co)].append(v)
    inside = seeds.copy()
    visited = set()
    while seeds:
        pending = [seeds.pop()]
        island = set()
        while pending:
            v = pending.pop()
            if v in island:
                continue
            island.add(v)
            pending.extend(w for w in by_position[tuple(v.co)] if w not in island)
            pending.extend(e.other_vert(v) for e in v.link_edges if e.other_vert(v) not in island)
        seeds.difference_update(island)
        if island <= inside:
            visited.update(island)
    assert len({tuple(v.co) for v in visited}) in (3,6)
    bmesh.ops.delete(bm,geom=list(visited),context='VERTS')
    bm.to_mesh(mesh)
    bm.free()
    mesh.update()


def hard_surface_normals(m, angle):
    # Average normals inside each smooth fan, including UV splits, but never
    # cross a non-manifold edge or a crease above the selected angle.
    coords = [tuple(v.co) for v in m.vertices]
    parents = list(range(len(m.loops)))
    def find(i):
        while parents[i]!=i:
            parents[i]=parents[parents[i]]
            i=parents[i]
        return i
    edges = defaultdict(list)
    vectors = [None]*len(m.loops)
    for f in m.polygons:
        f.use_smooth=True
        loops = list(f.loop_indices)
        for j,i in enumerate(loops):
            k = loops[(j+1)%len(loops)]
            prev = m.vertices[m.loops[loops[j-1]].vertex_index].co
            a,b = coords[m.loops[i].vertex_index],coords[m.loops[k].vertex_index]
            theta = (prev-Vector(a)).angle(Vector(b)-Vector(a),0)
            vectors[i] = f.normal * (theta * max(f.area,1e-12)**.35)
            edges[tuple(sorted((a,b)))].append((a,b,i,k,f.index,m.loops[i].edge_index))
    cutoff = cos(radians(angle))
    for pair in edges.values():
        if len(pair)!=2:
            continue
        a,b = pair
        smooth = a[0]==b[1] and m.polygons[a[4]].normal.dot(m.polygons[b[4]].normal)>=cutoff
        for entry in pair:
            m.edges[entry[5]].use_edge_sharp = not smooth
        if smooth:
            parents[find(a[2])]=find(b[3])
            parents[find(a[3])]=find(b[2])
    sums = defaultdict(lambda:Vector((0,0,0)))
    for i,v in enumerate(vectors):
        sums[find(i)] += v
    m.normals_split_custom_set([sums[find(i)].normalized() for i in range(len(vectors))])
    m.update()


def pixels(image):
    w,h = image.size
    a = np.empty(w*h*4,dtype=np.float32)
    image.pixels.foreach_get(a)
    return a.reshape(h,w,4)


def packed_image(name, rgba):
    h,w = rgba.shape[:2]
    image = bpy.data.images.new(name,w,h,alpha=False)
    image.file_format = 'PNG'
    image.pixels.foreach_set(np.ascontiguousarray(rgba,dtype=np.float32).ravel())
    image.update()
    image.pack()
    image.filepath_raw = '//'+name+'.png'
    image.packed_files[0].filepath = image.filepath
    return image


def emission(mat, source, kind, mesh):
    temp = source.copy()
    n = min(1024, source.size[0])
    if n != source.size[0]:
        temp.scale(n,n)
    a = pixels(temp)
    bpy.data.images.remove(temp)
    r,g,b = a[:,:,0],a[:,:,1],a[:,:,2]
    ramp = lambda x: np.clip(x,0,1)
    if kind in (10,33):
        weight = ramp((g-.47)*4)*ramp((g-r-.20)*5)*ramp((b-g+.04)*10)
        # Confine the chassis mask to UV triangles on the nose lamps and low
        # propulsion outlets. Side and top painted panels cannot light up.
        if kind == 10:
            region = np.zeros((n,n),dtype=bool)
            uv = mesh.uv_layers.active.data
            for f in mesh.polygons:
                x,y,z = f.center
                if not ((abs(x)>.30 and z<.13) or (y<-.36 and abs(x)<.30)):
                    continue
                tri = np.array([tuple(uv[i].uv) for i in f.loop_indices])*n
                lo = np.maximum(0,np.floor(tri.min(0)-1).astype(int))
                hi = np.minimum(n,np.ceil(tri.max(0)+1).astype(int))
                if np.any(hi<=lo):
                    continue
                yy,xx = np.mgrid[lo[1]:hi[1],lo[0]:hi[0]]
                signs = [(q[0]-p[0])*(yy+.5-p[1])-(q[1]-p[1])*(xx+.5-p[0])
                         for p,q in zip(tri,np.roll(tri,-1,axis=0))]
                region[lo[1]:hi[1],lo[0]:hi[0]] |= (np.min(signs,axis=0)>=0)|(np.max(signs,axis=0)<=0)
            weight *= region
    else:
        weight = ramp((r-.55)*3)*ramp((g-b-.12)*5)
    a[:,:,:3] *= weight[:,:,None]
    node = mat.node_tree.nodes.new('ShaderNodeTexImage')
    node.image = packed_image(mat.name+'_Emission',a)
    node.label = "Selective light mask"
    node.location = (-340,-310)
    bs = mat.node_tree.nodes['Principled BSDF']
    mat.node_tree.links.new(node.outputs['Color'],bs.inputs['Emission Color'])
    bs.inputs['Emission Strength'].default_value = .8


for num,o in sorted(parts.items()):
    mesh = o.data
    if num==10:
        remove_fragment(mesh,(.3016,-.2000,.1765),(.3077,-.1917,.1834))
    if num==225:
        remove_fragment(mesh,(.0881,.2426,.5046),(.0984,.2431,.5095))
    name = names.get(num) or 'Missile_'+salvos[num]
    o.name,mesh.name = name,name+'_Mesh'
    mat = o.active_material
    mat.name = name+'_Finish'
    tex = mat.node_tree.nodes['Image Texture'].image
    tex.filepath_raw = '//'+tex.name
    tex.packed_files[0].filepath = tex.filepath
    bs = mat.node_tree.nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value = .62 if num in (10,33,8) else .70
    if num in (10,33,8):
        # Leave highlight headroom under M02's key plus ambient illumination.
        multiply = mat.node_tree.nodes.new('ShaderNodeMix')
        multiply.data_type = 'RGBA'
        multiply.blend_type = 'MULTIPLY'
        multiply.inputs[0].default_value = 1
        multiply.inputs[7].default_value = (.68,.68,.68,1)
        multiply.location = (-100,150)
        mat.node_tree.links.new(mat.node_tree.nodes['Image Texture'].outputs['Color'],multiply.inputs[6])
        mat.node_tree.links.new(multiply.outputs[2],bs.inputs['Base Color'])
    if num in (10,33) or num in salvos:
        emission(mat,tex,num,mesh)
    # Preserve UV split topology. Read imported object matrices before parenting.
    world = source_frame @ o.matrix_world
    group = hull if num in (7,10) else turret
    origin = group.location.copy()
    if num in salvos or num==8:
        origin = world @ (sum((Vector(p) for p in o.bound_box),Vector())/8)
    mesh.transform(Matrix.Translation(-origin) @ world)
    o.parent = group
    o.matrix_parent_inverse = Matrix.Identity(4)
    o.matrix_basis = Matrix.Translation(origin-group.location)
    hard_surface_normals(mesh, 38 if num in (10,33,8) else 45)
    if num in salvos:
        missiles.append(o)

scene.render.engine = 'CYCLES'
bpy.context.view_layer.update()
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type=='VIEW_3D':
            space = area.spaces.active
            space.region_3d.view_distance = 3.2
            space.region_3d.view_location = (0,0,.48)
            space.region_3d.view_rotation = Vector((-3,-4,-2.8)).to_track_quat('-Z','Y')
            space.shading.color_type = 'TEXTURE'
            space.overlay.show_overlays = False
bpy.ops.object.select_all(action='DESELECT')
turret.select_set(True)
bpy.context.view_layer.objects.active = turret
bpy.ops.wm.save_as_mainfile(filepath=str(ART/'player_tank_v01.blend'),compress=True,relative_remap=False)


def atlas_missiles():
    # Runtime only. Copy each full-resolution 128px tile and extend its borders
    # by 16px for filtering. Preserve separate origins and geometry.
    atlas = bpy.data.materials.new('Missile_Salvo')
    atlas.use_nodes=True
    bs = atlas.node_tree.nodes['Principled BSDF']
    bs.inputs['Roughness'].default_value=.70
    bs.inputs['Emission Strength'].default_value=.8
    for slot in ('Base Color','Emission Color'):
        canvas=np.zeros((640,640,4),np.float32)
        for i,o in enumerate(missiles):
            src=o.active_material.node_tree.nodes['Principled BSDF'].inputs[slot].links[0].from_node.image
            tile=np.pad(pixels(src),((16,16),(16,16),(0,0)),mode='edge')
            x,y=i%4*160,i//4*160
            canvas[y:y+160,x:x+160]=tile
        node=atlas.node_tree.nodes.new('ShaderNodeTexImage')
        node.image=packed_image('Salvo_'+slot.replace(' ',''),canvas)
        atlas.node_tree.links.new(node.outputs['Color'],bs.inputs[slot])
    for i,o in enumerate(missiles):
        for corner in o.data.uv_layers.active.data:
            u,v=corner.uv
            assert -.001<=u<=1.001 and -.001<=v<=1.001
            corner.uv=((i%4*160+16+128*u)/640,(i//4*160+16+128*v)/640)
        o.data.materials[0]=atlas


atlas_missiles()
base = parts[10].active_material.node_tree.nodes['Image Texture'].image
base.scale(2048,2048)
base.pack()
def export(folder, label, objects):
    bpy.ops.object.select_all(action='DESELECT')
    for o in objects:
        o.select_set(True)
    bpy.context.view_layer.update()
    bpy.ops.export_scene.gltf(filepath=str(folder/f'player_tank_{label}_v01.glb'),
        export_format='GLB',use_selection=True,export_yup=True,export_animations=False,
        export_cameras=False,export_lights=False,export_extras=False,export_image_format='AUTO')
export(ART,'assembled',[root,*root.children_recursive])
export(RUNTIME,'hull',[hull,*hull.children_recursive])
turret.location = (0,0,0)
export(RUNTIME,'turret',[turret,*turret.children_recursive])
