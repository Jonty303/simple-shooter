"""Verify glTF 2.0 headers, buffers, texture payloads, hierarchy and measured geometry.
Python standard library only. Run after prepare.py has written all three exports.
"""
import json
import math
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ART = ROOT / 'source_art/player_tank'


def image_size(data):
    if data[:8] == b'\x89PNG\r\n\x1a\n':
        return struct.unpack_from('>II',data,16)
    assert data[:2] == b'\xff\xd8'
    i = 2
    while i < len(data):
        assert data[i] == 255
        marker = data[i+1]
        n = struct.unpack_from('>H',data,i+2)[0]
        if marker in (192,193,194):
            h,w = struct.unpack_from('>HH',data,i+5)
            return w,h
        i += 2+n
    raise ValueError("JPEG lacks dimensions")


def inspect(path):
    raw = path.read_bytes()
    magic,version,size,js,kind = struct.unpack_from('<4sIII4s',raw)
    assert (magic,version,size,kind)==(b'glTF',2,len(raw),b'JSON')
    doc=json.loads(raw[20:20+js])
    binary_len,kind=struct.unpack_from('<I4s',raw,20+js)
    binary=memoryview(raw)[28+js:]
    assert kind==b'BIN\0' and len(binary)==binary_len and 'uri' not in doc['buffers'][0]
    assert not any(doc.get(k) for k in ('cameras','animations','skins','extensionsRequired'))
    def view(idx):
        v=doc['bufferViews'][idx]
        start=v.get('byteOffset',0)
        assert start+v['byteLength']<=len(binary)
        return binary[start:start+v['byteLength']]
    textures={}
    for image in doc['images']:
        assert 'uri' not in image
        textures[image['name']]=image_size(view(image['bufferView']))
    mats={}
    for m in doc['materials']:
        pbr=m['pbrMetallicRoughness']
        assert 'baseColorTexture' in pbr and m.get('alphaMode','OPAQUE')=='OPAQUE'
        mats[m['name']]=dict(factor=pbr.get('baseColorFactor',[1]*4),roughness=pbr['roughnessFactor'],
                             emission='emissiveTexture' in m)
    vertices,triangles=0,0
    points={}
    def node(idx,base):
        nonlocal vertices,triangles
        n=doc['nodes'][idx]
        assert 'matrix' not in n and n.get('scale',[1,1,1])==[1,1,1] and n.get('rotation',[0,0,0,1])==[0,0,0,1]
        position=tuple(a+b for a,b in zip(base,n.get('translation',[0,0,0])))
        if 'mesh' in n:
            rows=[]
            for p in doc['meshes'][n['mesh']]['primitives']:
                assert p.get('mode',4)==4 and 'NORMAL' in p['attributes'] and 'TEXCOORD_0' in p['attributes']
                a=doc['accessors'][p['attributes']['POSITION']]
                assert a['componentType']==5126 and a['type']=='VEC3'
                v=doc['bufferViews'][a['bufferView']]
                stride=v.get('byteStride',12)
                data=view(a['bufferView'])
                for i in range(a['count']):
                    xyz=struct.unpack_from('<3f',data,a.get('byteOffset',0)+stride*i)
                    rows.append(tuple(x+y for x,y in zip(position,xyz)))
                vertices += a['count']
                triangles += doc['accessors'][p['indices']]['count']//3
            points[n['name']]=rows
        for child in n.get('children',[]):
            node(child,position)
    roots=doc['scenes'][doc.get('scene',0)]['nodes']
    for idx in roots:
        node(idx,(0,0,0))
    coords=[p for pts in points.values() for p in pts]
    bounds=[[round(fn(p[i] for p in coords),6) for i in range(3)] for fn in (min,max)]
    result=dict(bytes=len(raw),roots=[doc['nodes'][i]['name'] for i in roots],meshes=len(points),
                vertices=vertices,triangles=triangles,materials=mats,images=textures,bounds=bounds)
    if 'Chassis_and_Hover_Pods' in points:
        chassis=points['Chassis_and_Hover_Pods']
        result['chassis_max_horizontal_radius_m']=max(math.hypot(x,z) for x,_,z in chassis)
        result['chassis_radius_when_bearing_over_actor_m']=max(math.hypot(x+.0126,z-.1692306) for x,_,z in chassis)
    return result


out={k:inspect((ART if k=='assembled' else ROOT/'assets/player_tank')/f'player_tank_{k}_v01.glb')
     for k in ('hull','turret','assembled')}
assert out['hull']['triangles']+out['turret']['triangles']==out['assembled']['triangles']
assert max(max(v) for v in out['assembled']['images'].values())<=2048
assert len(out['assembled']['materials'])==6
assert abs(out['assembled']['materials']['Chassis_and_Hover_Pods_Finish']['factor'][0]-.68)<1e-5
(ROOT/'docs/m03b/glb-audit.json').write_text(json.dumps(out,indent=2)+'\n')
for k,v in out.items():
    print(k,v['bytes'],v['meshes'],v['vertices'],v['triangles'],v['bounds'])
