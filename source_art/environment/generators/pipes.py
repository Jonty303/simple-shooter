"""One-metre spool pitch. Model axes +X, branch +Y (Godot -Z)."""
import math
import bmesh
from mathutils import Vector
from common import box, bolt, rod, spindle, tube, wheel, mesh

def ring(pos,axis,r,thick,finish="graphite"):
    return spindle("Flange casting",pos,axis,[(0,r*.94),(.14*thick,r),(.86*thick,r),(thick,r*.94)],finish,20)

def open_ends(obj):
    bm=bmesh.new()
    bm.from_mesh(obj.data)
    bm.faces.ensure_lookup_table()
    bmesh.ops.delete(bm,geom=[bm.faces[0],bm.faces[-1]],context="FACES_ONLY")
    bm.to_mesh(obj.data)
    bm.free()
    return obj

def sleeve(name,pos,axis,outer,inner,length,finish):
    # Hollow cast collar, including its machined annular mating faces.
    obj=spindle(name,pos,axis,[(0,inner),(0,outer),(length,outer),(length,inner),(0,inner)],finish,20)
    obj=open_ends(obj)
    for face in obj.data.polygons:
        face.use_smooth=abs(face.normal.z)<.5
    for edge in obj.data.edges:
        a,b=edge.vertices
        edge.use_edge_sharp=a//20==b//20
    return obj

def flange(pos,axis,r):
    p,n=Vector(pos),Vector(axis)
    thick=r*.32
    # Port is the mating plane. All hardware sits behind that plane.
    sleeve("Machined flange",p-n*thick,n,r*1.39,r*.82,thick,"graphite")
    q=n.to_track_quat("Z","Y")
    for k in range(6):
        a=math.tau*k/6
        collar=p-n*thick+q@Vector((r*1.15*math.cos(a),r*1.15*math.sin(a),0))
        bolt(collar,r*.15,-n)

def build(p):
    r=p["diameter"]/2
    half=p["pitch"]/2
    k=p["key"]
    left,right=(-half,0,0),(half,0,0)
    axis=(1,0,0)
    if k in ("straight","valve","gauge","tee"):
        open_ends(rod("Pipe barrel",left,right,r,p["finish"],20))
        flange(left,(-1,0,0),r)
        flange(right,axis,r)
    if k=="straight":
        for x in (-.31,.29):
            ring((x,0,0),axis,r*1.031,.016,"rust")
    if k=="elbow":
        curve=half*.72
        pts=[left,(-curve,0,0)]
        for j in range(1,9):
            a=math.pi*.5*j/8
            pts.append((-curve+curve*math.sin(a),curve*(1-math.cos(a)),0))
        pts.append((0,half,0))
        open_ends(tube("Long radius return",pts,r,p["finish"],18))
        flange(left,(-1,0,0),r)
        flange(pts[-1],(0,1,0),r)
    if k=="tee":
        open_ends(rod("Welded branch",(0,.07,0),(0,half,0),r,p["finish"],20))
        ring((0,.14,0),(0,1,0),r*1.05,.025,"rust")
        flange((0,half,0),(0,1,0),r)
    if k=="valve":
        spindle("Gate body",(-.20,0,0),axis,[(0,r),(.07,r*1.27),(.33,r*1.27),(.40,r)],"grey")
        box("Bonnet",(0,0,r*1.25),(r*1.8,r*2.15,r*.48),"graphite",.045)
        for x in (-.10,.10):
            for y in (-.12,.12):
                bolt((x,y,r*1.49))
        spindle("Valve stem",(0,0,r*1.48),(0,0,1),[(0,.049),(.068,.049),(.08,.023),(.17,.023)],"steel",12)
        wheel((0,0,r*1.48+.17),.15)
    if k=="gauge":
        rod("Instrument tap",(0,0,r*.8),(0,0,r+.13),.035,"steel")
        n=Vector((0,-.74,.67)).normalized()
        center=Vector((0,0,r+.19))
        spindle("Gauge bezel",center,n,[(0,.114),(.022,.123),(.056,.123),(.062,.113)],"graphite",28)
        spindle("Printed manometer",center+n*.062,n,[(0,.103),(.002,.103)],"dial",28)
    if k in ("flange","cap"):
        end=.12 if k=="flange" else .085
        if k=="flange":
            sleeve("Collar neck",(r*.32,0,0),axis,r*1.06,r*.82,end-r*.64,"grey")
        else:
            rod("Blind cover",(.003,0,0),(end,0,0),r*1.06,"grey",20)
        flange((0,0,0),(-1,0,0),r)
        if k=="flange":
            flange((end,0,0),axis,r)
        else:
            spindle("Forged end",(end,0,0),axis,[(0,r*1.05),(.015,r*.97),(.026,r*.69)],"red",20)
    if k=="support":
        box("Base shoe",(0,0,-.32),(.27,.50,.05),"graphite",.026)
        for y in (-.194,.194):
            bolt((0,y,-.295),.026)
        box("Pedestal",(0,0,-.227),(.12,.22,.15),"grey",.017)
        pts=[(0,r*1.08*math.cos(a*math.pi/12),-r*1.08*math.sin(a*math.pi/12)) for a in range(13)]
        tube("Saddle strap",pts,.023,"rust",8)
