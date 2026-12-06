"""Open every packed master in background Blender and optionally compare a second export tree."""
import hashlib
import json
from pathlib import Path
import sys
import bpy

ART=Path(__file__).resolve().parent
ROOT=ART.parents[1]
args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
second=Path(args[0]).resolve() if args else None
report={}
for a in json.loads((ROOT/"docs/m05a/asset-statistics.json").read_text()):
    key=a["key"]
    path=ROOT/a["source"]
    bpy.ops.wm.open_mainfile(filepath=str(path))
    parts=[o for o in bpy.context.scene.objects if o.type=="MESH"]
    images=[im for im in bpy.data.images if im.type=="IMAGE" and im.users]
    assert len(parts)>1 and all(len(o.data.uv_layers)>0 for o in parts),key
    assert images and all(im.packed_file and im.filepath.startswith("//") for im in images),key
    assert not bpy.data.libraries,key
    glb=(ROOT/a["runtime"]).read_bytes()
    row={"editable_parts":len(parts),"packed_maps":[im.name for im in images],
         "runtime_sha256":hashlib.sha256(glb).hexdigest()}
    if second:
        alternate=(second/a["runtime"]).read_bytes()
        assert alternate==glb,f"{key}: second export differs"
        row["independent_export_identical"]=True
    report[key]=row
(ROOT/"docs/m05a/source-audit.json").write_text(json.dumps(report,indent=2)+"\n")
print("Verified",len(report),"editable masters and embedded textures")
