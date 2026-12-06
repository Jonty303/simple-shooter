"""Run with Blender -b --factory-startup --python-exit-code 1 -P ... -- [keys] [--views]."""
import argparse
import importlib
import json
from pathlib import Path
import sys
import bpy
from mathutils import Matrix, Vector

ART=Path(__file__).resolve().parent
ROOT=ART.parents[1]
sys.dont_write_bytecode=True
sys.path.insert(0,str(ART/"generators"))
import common, materials, studio
CONFIG=json.loads((ART/"presets/collection.json").read_text())
GROUPS={"crates":"supply cargo equipment","barrels":"fuel chemical utility","plant":"cistern bulkhead","decks":"deck deck_clean",
        "pipes":"straight elbow tee flange valve gauge support cap"}
parser=argparse.ArgumentParser()
parser.add_argument("keys",nargs="*")
parser.add_argument("--views",action="store_true")
args=parser.parse_args(sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else [])
known={p["key"] for p in CONFIG["assets"]}
if set(args.keys)-known:
    parser.error("Unknown asset key(s): "+str(set(args.keys)-known))
for dest in [ART/"masters",ROOT/"assets/environment",ROOT/"docs/m05a/views"]:
    dest.mkdir(parents=True,exist_ok=True)
selected=[p for p in CONFIG["assets"] if not args.keys or p["key"] in args.keys]
uses_wall=any(p.get("prototype",p["key"])=="bulkhead" for p in selected)
materials.bake(CONFIG["atlas"],CONFIG["wall_tints"] if uses_wall else None)
for preset in selected:
    key=preset["key"]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    prototype=preset.get("prototype",key)
    module=next(k for k,v in GROUPS.items() if prototype in v.split())
    if module=="decks":
        common.MAT=importlib.import_module(module).bake(preset,CONFIG["deck"])
    elif prototype=="bulkhead":
        common.MAT=materials.image_material("foundry","Charcoal wall armour",base_map="bulkhead_base")
    else:
        common.MAT=materials.material()
    if module=="pipes":
        preset={**preset,**CONFIG["pipe"]}
    importlib.import_module(module).build({**preset,"key":prototype})
    bpy.context.view_layer.update()
    parts=[o for o in bpy.context.scene.objects if o.type=="MESH"]
    # Use actual vertex bounds: rotated cylindrical parts have loose world-space boxes.
    coords=[o.matrix_world@v.co for o in parts for v in o.data.vertices]
    lo,hi=(Vector([fn(v[k] for v in coords) for k in range(3)]) for fn in (min,max))
    fit=Matrix.Identity(4)
    if preset["dimensions"]:
        dims=preset["dimensions"]
        scale=Matrix.Diagonal(Vector([dims[i]/(hi[i]-lo[i]) for i in range(3)]+[1]))
        fit=scale@Matrix.Translation((-(lo.x+hi.x)/2,-(lo.y+hi.y)/2,-lo.z))
    for obj in parts:
        obj.data.transform(fit@obj.matrix_world)
        obj.matrix_world=Matrix.Identity(4)
    extent=[fit@lo,fit@hi]
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.scene.unit_settings.system="METRIC"
    bpy.ops.wm.save_as_mainfile(filepath=str(ART/"masters"/(key+".blend")),compress=True)
    for obj in parts:
        obj.select_set(True)
    bpy.context.view_layer.objects.active=parts[0]
    bpy.ops.object.join()
    bpy.context.object.name=preset["name"]
    bpy.ops.export_scene.gltf(filepath=str(ROOT/"assets/environment"/(key+".glb")),export_format="GLB",
                              use_selection=True,export_yup=True,export_texcoords=True,export_animations=False)
    if args.views:
        studio.render(key,ROOT/"docs/m05a/views",extent)
