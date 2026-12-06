"""Inspect the GLB container with standard Python. Does not require Blender."""
import json
import struct
from io import BytesIO
from pathlib import Path

root = Path(__file__).resolve().parents[2]

def dimensions(data):
    stream = BytesIO(data)
    if data.startswith(b'\x89PNG'):
        return struct.unpack_from('>II', data, 16)
    assert stream.read(2) == b'\xff\xd8'
    while stream.read(1):
        marker = stream.read(1)
        size = int.from_bytes(stream.read(2), 'big')
        if marker in [b'\xc0', b'\xc1', b'\xc2']:
            depth, height, width = struct.unpack('>BHH', stream.read(5))
            return width, height
        stream.seek(size-2, 1)
    raise ValueError("Missing JPEG dimensions")

def inspect(path):
    raw = path.read_bytes()
    assert raw[:4] == b'glTF'
    n = struct.unpack_from('<I', raw, 12)[0]
    doc = json.loads(raw[20:20+n])
    binary = raw[28+n:]
    textures = []
    for image in doc['images']:
        view = doc['bufferViews'][image['bufferView']]
        start = view.get('byteOffset',0)
        data = binary[start:start+view['byteLength']]
        textures.append(dict(name=image.get('name'), size=dimensions(data), bytes=len(data)))
    primitives = [p for mesh in doc['meshes'] for p in mesh['primitives']]
    return dict(file=path.name, bytes=len(raw), meshes=len(doc['meshes']), materials=len(doc['materials']),
                triangles=sum(doc['accessors'][p['indices']]['count']//3 for p in primitives),
                vertices=sum(doc['accessors'][p['attributes']['POSITION']]['count'] for p in primitives),
                positions=[{k:doc['accessors'][p['attributes']['POSITION']][k] for k in ('min','max')} for p in primitives],
                embedded_textures=textures, animations=len(doc.get('animations',[])), skins=len(doc.get('skins',[])))

paths=[root/'assets/flying_shark/flying_shark_v01.glb', *sorted((root/'assets/player_tank').glob('*.glb'))]
report=[inspect(path) for path in paths]
(root/'docs/m04/export-audit.json').write_text(json.dumps(report,indent=2)+'\n')
