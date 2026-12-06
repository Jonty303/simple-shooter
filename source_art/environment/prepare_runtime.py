"""Audit the exported GLBs, emit reusable Godot wrappers and the showroom catalogue."""
import json
import math
import struct
from pathlib import Path

ART=Path(__file__).resolve().parent
ROOT=ART.parents[1]
OUT=ROOT/"scenes/environment"
REPORT=ROOT/"docs/m05a"
PRESETS=json.loads((ART/"presets/collection.json").read_text())
PIPE={"straight","elbow","tee","flange","valve","gauge","support","cap"}

def inspect(path):
    raw=path.read_bytes()
    magic,version,size,length,kind=struct.unpack_from("<4sIII4s",raw)
    assert (magic,version,size,kind)==(b"glTF",2,len(raw),b"JSON")
    doc=json.loads(raw[20:20+length])
    binary=raw[28+length:]
    assert all("uri" not in entry for entry in doc["buffers"]+doc["images"])
    assert all(n.get("scale",[1]*3)==[1]*3 and not any(k in n for k in ("matrix","translation","rotation")) for n in doc["nodes"])
    assert not any(doc.get(k) for k in ("animations","skins","cameras"))
    images=[]
    for image in doc["images"]:
        view=doc["bufferViews"][image["bufferView"]]
        offset=view.get("byteOffset",0)
        assert binary[offset:offset+8]==b"\x89PNG\r\n\x1a\n"
        images.append(list(struct.unpack_from(">II",binary,offset+16)))
    for mat in doc["materials"]:
        pbr=mat["pbrMetallicRoughness"]
        assert {"baseColorTexture","metallicRoughnessTexture"}<=pbr.keys()
    prim=[p for m in doc["meshes"] for p in m["primitives"]]
    assert all({"NORMAL","TEXCOORD_0"}<=p["attributes"].keys() and p.get("mode",4)==4 for p in prim)
    acc=doc["accessors"]
    coords=[acc[p["attributes"]["POSITION"]] for p in prim]
    lo,hi=([round(fn(p[k][i] for p in coords),5) for i in range(3)] for k,fn in (("min",min),("max",max)))
    return dict(bytes=len(raw),triangles=sum(acc[p["indices"]]["count"]//3 for p in prim),
                meshes=len(doc["meshes"]),materials=len(doc["materials"]),surfaces=len(prim),textures=images,
                bounds=[lo,hi],size=[round(h-l,5) for l,h in zip(lo,hi)])

def vector(nums):
    return "Vector3("+", ".join(str(round(v,6)) for v in nums)+")"

def wrapper(p,info):
    key=p["key"]
    kind=p["collision"]
    nodes=['[gd_scene format=3]',f'[ext_resource type="PackedScene" path="res://assets/environment/{key}.glb" id="model"]']
    if kind!="none":
        size=info["size"]
        if kind=="box":
            shape='[sub_resource type="BoxShape3D" id="shape"]\nsize = '+vector(size)
        else:
            shape=f'[sub_resource type="CylinderShape3D" id="shape"]\nradius = {size[0]/2}\nheight = {size[1]}'
        nodes.append(shape)
    nodes+=['[node name="'+key.title()+'" type="Node3D"]','[node name="VisualModel" parent="." instance=ExtResource("model")]']
    if kind!="none":
        nodes+=['[node name="Body" type="StaticBody3D" parent="."]\ncollision_layer = 1\ncollision_mask = 0',
                '[node name="Collision" type="CollisionShape3D" parent="Body"]\nposition = '+vector([0,size[1]/2,0])+'\nshape = SubResource("shape")']
    family=p.get("prototype",key)
    if family in PIPE:
        pitch=PRESETS["pipe"]["pitch"]
        h=pitch/2
        ports={}
        if family not in ("support","cap","flange"):
            ports["Inlet"]=(-h,0,0)
            if family!="elbow":
                ports["Outlet"]=(h,0,0)
            if family in ("elbow","tee"):
                ports["Branch"]=(0,0,-h)
        elif family!="support":
            ports["Inlet"]=(0,0,0)
            if family=="flange":
                ports["Outlet"]=(.12,0,0)
        for name,pos in ports.items():
            nodes.append(f'[node name="{name}" type="Marker3D" parent="."]\nposition = '+vector(pos))
    return "\n\n".join(nodes)+"\n"

def example():
    h=PRESETS["pipe"]["pitch"]/2
    # X and Z use half-pitches. The single 0.12 m collar has a fixed machined length.
    parts=[("straight",-4,0,0),("valve",-2,0,0),("tee",0,0,0),("gauge",2,0,0),("elbow",4,0,0),
           ("straight",4,-2,90),("straight",0,-2,90),("flange",-5,0,180),
           ("cap",4,-3,90),("cap",0,-3,90),("support",-4,0,0),("support",2,0,0),("support",4,-2,90)]
    lines=['[gd_scene format=3]']
    for k in sorted(PIPE):
        lines.append(f'[ext_resource type="PackedScene" path="res://scenes/environment/{k}.tscn" id="{k}"]')
    lines.append('[node name="TransferManifold" type="Node3D"]')
    parts.append(("cap",-5-.12/h,0,180))
    for i,(k,x,z,deg) in enumerate(parts):
        lines.append(f'[node name="{k.title()}{i}" parent="." instance=ExtResource("{k}")]\nposition = '+
                     vector((x*h,.345,z*h))+'\nrotation = '+vector((0,math.radians(deg),0)))
    lines.append('[node name="LeakReference" type="Marker3D" parent="."]\nposition = '+vector((0,.345,-3*h)))
    return "\n\n".join(lines)+"\n"

def main():
    OUT.mkdir(parents=True,exist_ok=True)
    catalog=[]
    for p in PRESETS["assets"]:
        key=p["key"]
        runtime=f'assets/environment/{key}.glb'
        source=f'source_art/environment/masters/{key}.blend'
        a=inspect(ROOT/runtime)
        assert (ROOT/source).is_file()
        if p["dimensions"]:
            w,d,h=p["dimensions"]
            assert max(abs(v-t) for v,t in zip(a["size"],(w,h,d)))<.0001,key
            assert abs(a["bounds"][0][1])<.0001
        a.update(key=key,id=p["id"],name=p["name"],runtime=runtime,source=source,collision=p["collision"])
        catalog.append(a)
        (OUT/(key+".tscn")).write_text(wrapper(p,a),encoding="utf8")
        # The project's M04 import policy keeps portable images embedded.
        imp=ROOT/(runtime+".import")
        if not imp.exists():
            imp.write_text('[remap]\nimporter="scene"\ntype="PackedScene"\n\n[params]\nanimation/import=false\ngltf/embedded_image_handling=3\n')
    (OUT/"transfer_manifold.tscn").write_text(example())
    (REPORT/"asset-statistics.json").write_text(json.dumps(catalog,indent=2)+"\n")
    view=[{k:a[k] for k in ("key","id","name","size","triangles","materials","textures")} for a in catalog]
    (OUT/"catalog.gd").write_text("extends RefCounted\n\nconst ASSETS := "+json.dumps(view,indent=1)+"\n")
    print(len(catalog),"exports,",sum(a["bytes"] for a in catalog),"bytes")

if __name__=="__main__":
    main()
