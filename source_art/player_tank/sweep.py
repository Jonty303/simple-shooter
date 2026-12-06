"""Measure triangle crossings against the stationary chassis and socket over one turn."""
import json
import math
from pathlib import Path
import bpy
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

root = Path(__file__).resolve().parents[2]
pivot = bpy.data.objects['Turret_Pivot']
mount = pivot.matrix_world.translation
def geometry(o):
    return ([o.matrix_world @ v.co for v in o.data.vertices],
            [tuple(f.vertices) for f in o.data.polygons])
def tree(g):
    return BVHTree.FromPolygons(*g,all_triangles=True)
static = {o.name:tree(geometry(o)) for o in bpy.data.objects['Hull'].children}
moving = {o.name:geometry(o) for o in pivot.children}
result = {}
for angle in range(360):
    rotation = Matrix.Rotation(math.radians(angle),3,'Z')
    for name,(positions,faces) in moving.items():
        points = [mount + rotation @ (p-mount) for p in positions]
        mesh = tree((points,faces))
        for fixed,solid in static.items():
            pairs = mesh.overlap(solid)
            if pairs:
                key = fixed+' / '+name
                row = result.setdefault(key,dict(angles=[],max_pairs=0,max_face_radius=0))
                row['angles'].append(angle)
                row['max_pairs']=max(row['max_pairs'],len(pairs))
                radius=max((points[i]-mount).xy.length for f,_ in pairs for i in faces[f])
                row['max_face_radius']=max(row['max_face_radius'],round(radius,5))
(root/'docs/m03b/rotation-audit.json').write_text(json.dumps(result,indent=1)+'\n')
for k,v in result.items():
    print(k,len(v['angles']),v['max_pairs'],v['max_face_radius'])
