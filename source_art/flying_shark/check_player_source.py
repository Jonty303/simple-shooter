"""Compare the latest source blend to the original M03B inventory without saving either asset."""
import json
import sys
from pathlib import Path
import bpy
root=Path(__file__).resolve().parents[2]
sys.dont_write_bytecode=True
sys.path.insert(0,str(root/'source_art/player_tank'))
from audit import inventory
new=json.loads(json.dumps(inventory()))
old=json.loads((root/'docs/m03b/source-audit.json').read_text())
def summary(data):
    meshes=[v for v in data['objects'].values() if v['type']=='MESH']
    return dict(meshes=len(meshes),triangles=sum(m['triangles'] for m in meshes),
                vertices=sum(m['vertices'] for m in meshes),images=len(data['images']),
                unpacked=[k for k,v in data['images'].items() if not v['packed']],libraries=data['libraries'])
result=dict(baseline=summary(old),latest=summary(new),changed_objects={},removed_objects=sorted(old['objects'].keys()-new['objects'].keys()),added_objects=sorted(new['objects'].keys()-old['objects'].keys()))
for name in new['objects'].keys() & old['objects'].keys():
    changed=[k for k,v in new['objects'][name].items() if v!=old['objects'][name].get(k)]
    if changed:
        result['changed_objects'][name]=changed
(root/'docs/m04/player-source-review.json').write_text(json.dumps(result,indent=2)+'\n')
