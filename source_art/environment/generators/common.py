"""Editable named hard-surface parts; UVs address a shared trim and marking atlas."""
import math
import bpy
from mathutils import Vector, Matrix
from materials import NAMES

MAT = None

def mesh(name, verts, faces, finish, uv=None, smooth=()):
    data = bpy.data.meshes.new(name)
    data.from_pydata(verts, [], faces)
    data.update()
    obj = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(obj)
    data.materials.append(MAT)
    layer = data.uv_layers.new(name="Foundry atlas")
    for i, p in enumerate(data.polygons):
        cell = NAMES.index(finish if isinstance(finish,str) else finish[i]) if finish is not None else None
        p.use_smooth = i in smooth
        if uv is None or uv[i] is None:
            axis = max(range(3),key=lambda k: abs(p.normal[k]))
            axes = [(1,2),(0,2),(0,1)][axis]
            coords = [[verts[j][k] for k in axes] for j in p.vertices]
            low = list(map(min,zip(*coords)))
            high = list(map(max,zip(*coords)))
            coords = [[(v[k]-low[k])/max(high[k]-low[k],1e-6) for k in (0,1)] for v in coords]
        else:
            coords=uv[i]
        for idx,(u,v) in zip(p.loop_indices,coords):
            layer.data[idx].uv=(u,v) if cell is None else ((cell%4+.012+.976*u)/4,(cell//4+.012+.976*v)/4)
    return obj

def loft(name, rings, finish, curved=False, wrap=False):
    # A continuous longitudinal coordinate avoids repeating wear at every turned shoulder.
    travel=[0.]
    for a,b in zip(rings,rings[1:]):
        travel.append(travel[-1]+(Vector(b[0])-Vector(a[0])).length)
    length=max(travel[-1],1e-6)
    n=len(rings[0])
    faces=[list(reversed(range(n)))]
    uv=[None]
    smooth=set()
    for j in range(len(rings)-1):
        for k in range(n):
            a=j*n+k
            b=j*n+(k+1)%n
            faces.append([a,b,b+n,a+n])
            if curved:
                smooth.add(len(faces)-1)
            lo,hi=(k/n,(k+1)/n) if wrap else (0,1)
            v0,v1=(travel[j]/length,travel[j+1]/length) if wrap else (0,1)
            uv.append([(lo,v0),(hi,v0),(hi,v1),(lo,v1)])
    faces.append(list(range((len(rings)-1)*n,len(rings)*n)))
    uv.append(None)
    obj=mesh(name,[v for ring in rings for v in ring],faces,finish,uv,smooth)
    if curved:
        for e in obj.data.edges:
            a,b=e.vertices
            if a//n==b//n and a//n in (0,len(rings)-1):
                e.use_edge_sharp=True
    return obj

def box(name,pos,dims,finish="graphite",clip=.04,bevel=.008):
    x,y,z=(v/2 for v in dims)
    c=min(clip,x*.6,y*.6)
    b=min(bevel,z*.4,x*.15,y*.15)
    if min(dims)<.09:
        b=0
    profile=[(-z,b),(-z+b,0),(z-b,0),(z,b)] if b else [(-z,0),(z,0)]
    rings=[]
    for h,d in profile:
        a,t=x-d,y-d
        q=min(c,a*.7,t*.7)
        corners=[(-a+q,-t),(a-q,-t),(a,-t+q),(a,t-q),(a-q,t),(-a+q,t),(-a,t-q),(-a,-t+q)]
        rings.append([(px,py,h) for px,py in corners])
    obj=loft(name,rings,finish)
    obj.location=pos
    return obj

def spindle(name,origin,axis,profile,finish,steps=20):
    rings=[[(r*math.cos(k*math.tau/steps),r*math.sin(k*math.tau/steps),h)
            for k in range(steps)] for h,r in profile]
    obj=loft(name,rings,finish,steps>8,True)
    obj.location=origin
    obj.rotation_euler=Vector(axis).to_track_quat("Z","Y").to_euler()
    return obj

def rod(name,a,b,r,finish="steel",steps=12):
    v=Vector(b)-Vector(a)
    return spindle(name,a,v,[(0,r),(v.length,r)],finish,steps)

def bolt(pos,r=.019,axis=(0,0,1)):
    return spindle("Captive hex",pos,axis,[(0,r),(.35*r,r)],"steel",6)

def tube(name,points,r,finish,steps=12,closed=False):
    pts=[Vector(p) for p in points]
    rings=[]
    for j,p in enumerate(pts):
        prev=pts[j-1] if j or closed else p
        nxt=pts[(j+1)%len(pts)] if j+1<len(pts) or closed else p
        axis=((p-prev).normalized()+(nxt-p).normalized()).normalized()
        ref=Vector((0,0,1)) if abs(axis.z)<.9 else Vector((0,1,0))
        side=axis.cross(ref).normalized()
        up=axis.cross(side)
        rings.append([tuple(p+r*(side*math.cos(k*math.tau/steps)+up*math.sin(k*math.tau/steps))) for k in range(steps)])
    if closed:
        rings.append(rings[0])
    return loft(name,rings,finish,True,True)

def hoop(name,center,r,wire,finish="red",normal=(0,0,1),steps=20):
    q=Vector(normal).to_track_quat("Z","Y")
    pts=[Vector(center)+q@Vector((r*math.cos(k*math.tau/steps),r*math.sin(k*math.tau/steps),0)) for k in range(steps)]
    return tube(name,pts,wire,finish,6,True)

def wheel(center,r,normal=(0,0,1)):
    q=Vector(normal).to_track_quat("Z","Y")
    for k in range(4):
        a=k*math.pi/2
        rod("Cast spoke",center,Vector(center)+q@Vector((r*math.cos(a),r*math.sin(a),0)),r*.091,"red",6)
    hoop("Shutoff handwheel",center,r,r*.105,"red",normal)
    bolt(center,r*.22,normal)
