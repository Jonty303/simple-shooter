"""Read-only Blender geometry and material inventory. Run against source or master."""
import json
from collections import Counter
from pathlib import Path

import bmesh
import bpy
import numpy as np

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "docs/m03b"
OUT.mkdir(parents=True, exist_ok=True)


def vec(value):
    return [round(float(v), 7) for v in value]


def topology(bm):
    remaining = set(bm.verts)
    islands = []
    closed_volumes = []
    while remaining:
        pending = [remaining.pop()]
        island = []
        while pending:
            v = pending.pop()
            island.append(v)
            for edge in v.link_edges:
                other = edge.other_vert(v)
                if other in remaining:
                    remaining.remove(other)
                    pending.append(other)
        islands.append(len(island))
        if all(e.is_manifold and e.is_contiguous for v in island for e in v.link_edges):
            faces = {f for v in island for f in v.link_faces}
            # Signed tetrahedron volumes. Only meaningful for a closed oriented shell.
            volume = 0.0
            for f in faces:
                corners = [v.co for v in f.verts]
                for j in range(1,len(corners)-1):
                    volume += corners[0].dot(corners[j].cross(corners[j+1])) / 6
            closed_volumes.append(round(volume,10))
    return dict(island_vertex_counts=sorted(islands, reverse=True),
                closed_shell_signed_volumes=sorted(closed_volumes),
                loose_vertices=sum(not v.link_edges for v in bm.verts),
                loose_edges=sum(not e.link_faces for e in bm.edges),
                boundary=sum(e.is_boundary for e in bm.edges),
                non_manifold=sum(not e.is_manifold for e in bm.edges),
                inconsistent_winding=sum(e.is_manifold and not e.is_contiguous for e in bm.edges),
                degenerate_faces=sum(f.calc_area() < 1e-12 for f in bm.faces))


def inspect(o):
    row = dict(type=o.type, parent=o.parent and o.parent.name, local_position=vec(o.location),
               origin_world=vec(o.matrix_world.translation), rotation_euler=vec(o.rotation_euler),
               scale=vec(o.scale), hidden=[o.hide_get(),o.hide_viewport,o.hide_render],
               modifiers=[m.type for m in o.modifiers])
    if o.type != 'MESH':
        return row
    m = o.data
    world = np.array([o.matrix_world @ v.co for v in m.vertices])
    evaluated = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).data
    evaluated.calc_loop_triangles()
    bm = bmesh.new()
    bm.from_mesh(m)
    row.update(bounds=[vec(world.min(0)),vec(world.max(0))], dimensions=vec(np.ptp(world,axis=0)),
               vertices=len(m.vertices), polygons=len(m.polygons), triangles=len(evaluated.loop_triangles),
               smooth_faces=sum(p.use_smooth for p in m.polygons), sharp_edges=sum(e.use_edge_sharp for e in m.edges),
               custom_normals=m.has_custom_normals, uv=[uv.name for uv in m.uv_layers],
               materials=[s.name for s in o.material_slots], slot_faces=dict(Counter(p.material_index for p in m.polygons)),
               exact_coincident=len(m.vertices)-len({tuple(v.co) for v in m.vertices}),raw=topology(bm))
    # Diagnostic only. Imported UV/normal seams can split an otherwise continuous shell.
    bmesh.ops.remove_doubles(bm,verts=list(bm.verts),dist=1e-7)
    row["weld_probe"] = topology(bm)
    bm.free()
    return row


def material(m):
    if not m.node_tree:
        return {}
    n = next((n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED'), None)
    return dict(users=m.users, surface_method=m.surface_render_method,
                parameters={k:n.inputs[k].default_value for k in ('Roughness','Metallic','Alpha','Emission Strength')} if n else {},
                links=[(l.from_node.name,l.from_socket.name,l.to_node.name,l.to_socket.name) for l in m.node_tree.links],
                images=[n.image.name for n in m.node_tree.nodes if n.type=='TEX_IMAGE' and n.image])


def inventory():
    return dict(objects={o.name:inspect(o) for o in bpy.context.scene.objects},
            materials={m.name:material(m) for m in bpy.data.materials},
            images={i.name:dict(size=list(i.size),filepath=i.filepath,packed=bool(i.packed_file),colour_space=i.colorspace_settings.name)
                    for i in bpy.data.images if i.type=='IMAGE'},
            libraries=[l.filepath for l in bpy.data.libraries])


if __name__ == '__main__':
    name = "source" if Path(bpy.data.filepath).stem == "Tripo_GravTank" else "master"
    (OUT / (name+"-audit.json")).write_text(json.dumps(inventory(),indent=2)+"\n")
