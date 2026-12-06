from common import box, spindle, bolt, hoop, tube
import math

def build(p):
    r=p["dimensions"][0]/2
    h=p["dimensions"][2]
    key,finish=p["key"],p["finish"]
    ribs={"fuel":[.28,.68],"chemical":[.32,.38,.72],"utility":[.22,.54,.80]}[key]
    profile=[(0,r*.95),(.018,r),(.040,r),(.049,r*.945)]
    for z in ribs:
        profile.extend([(h*z-.021,r*.949),(h*z,r*.994),(h*z+.022,r*.949)])
    profile += [(h*.94,r*.948),(h*.955,r),(h*.981,r),(h*.986,r*.94)]
    spindle("Rolled drum shell",(0,0,0),(0,0,1),profile,finish,20)
    for z in [.018,h*.965]:
        spindle("Crimped steel chime",(0,0,z),(0,0,1),[(0,r*1.006),(.011,r*1.006)],"graphite",20)
    spindle("Recessed head",(0,0,h*.982),(0,0,1),[(0,r*.925),(.009,r*.925)],"fuel_lid" if key=="fuel" and finish=="red" else finish,20)
    if key=="utility":
        hoop("Locking ring",(0,0,h*.993),r*.89,.009,"steel",(0,0,1),24)
        for y in (-.08,.08):
            box("Pressed lid rib",(0,y,h*.997),(.34,.025,.012),"grey",.01,.003)
        box("Ring toggle",(.22,0,h*.997),(.065,.12,.024),"graphite",.01)
    else:
        for x,y,rad in [(-.14,.12,.055),(.12,-.14,.030)]:
            spindle("Bung collar",(x,y,h*.99),(0,0,1),[(0,rad*1.2),(.009,rad*1.2),(.015,rad)],"graphite",12)
            spindle("Threaded bung",(x,y,h*.99+.012),(0,0,1),[(0,rad),(.012,rad)],"steel",8)
            box("Key slot",(x,y,h*.99+.025),(rad*1.1,rad*.2,.003),"graphite",.001,.0005)
        box("Contents mark",(0,.003,h*.994),(.19,.13,.006),"fuel" if key=="fuel" else "chem",.005,.001)
    if key=="chemical":
        for x in (-.17,.17):
            tube("Protected lifting loop",[(x,-.065,h*.997),(x,-.043,h*1.05),
                 (x,.043,h*1.05),(x,.065,h*.997)],.011,"graphite",8)
    if key!="utility":
        # Conform the contents placard to the cylindrical face.
        from common import mesh
        verts=[]
        for z in (.435,.609):
            for j in range(7):
                a=-math.pi/2+(j/6-.5)*1.48
                verts.append((r*.958*math.cos(a),r*.958*math.sin(a),h*z))
        faces=[[j,j+1,j+8,j+7] for j in range(6)]
        uv=[[(j/6,0),((j+1)/6,0),((j+1)/6,1),(j/6,1)] for j in range(6)]
        mesh("Contents placard",verts,faces,"fuel" if key=="fuel" else "chem",uv)
