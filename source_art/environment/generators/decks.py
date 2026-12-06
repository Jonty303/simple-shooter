"""Four-metre steel deck. Baked plate relief and rivets surround an open service grate."""
import bpy
import numpy as np
from materials import noise, write_image, image_material
from common import mesh

LEFT, RIGHT = .52, 1.26
# The plate break is staggered across the two courses.
PANELS = [(-2,-2,-.76,-.10),(-.76,-2,LEFT,-.10),(-2,-.10,LEFT,2),
          (RIGHT,-2,2,.90),(RIGHT,.90,2,2)]
PITCH = 4/32

# Both the meshes and the UV-space baker use these footprints (metres).
LAYOUTS = {
    "trench": (PANELS, [(LEFT,-2,RIGHT,2)]),
    "plates": ([(-2,-2,.64,-.72),(.64,-2,2,-.72),(-2,-.72,-.78,.69),
                (-.78,-.72,2,.69),(-2,.69,.18,2),(.18,.69,2,2)], []),
    "hatch": ([(-2,-2,2,-1.16),(-2,1.16,2,2),(-2,-1.16,-1.3,1.16),
               (1.3,-1.16,2,1.16),(-1.3,-1.16,1.3,1.16)], []),
    "sump": ([(-2,-2,-.31,-.38),(-.31,-2,2,-.38),(-2,.38,.78,2),
              (.78,.38,2,2),(-2,-.38,-1.35,.38),(1.35,-.38,2,.38)], [(-1.35,-.38,1.35,.38)])
}

def bake(preset, setup):
    key=preset["key"]
    panels,grates=LAYOUTS[preset.get("layout","trench")]
    size=setup["resolution"]
    yy,xx=np.mgrid[:size,:size]
    u,v=(xx+.5)/size,(yy+.5)/size
    x,y=4*u-2,4*v-2
    rng=np.random.default_rng(setup["seed"]+preset.get("seed_offset",0))
    cloud=noise(rng,u,v,9,9)
    grit=noise(rng,u,v,160,160)
    oxide=noise(rng,u,v,39,36)*.48+cloud*.52
    gain=setup["rust"] if key=="deck" else setup["rust"]*.20
    dirt=setup["dirt"] if key=="deck" else setup["dirt"]*.40
    steel=np.array((42,46,47))
    base=steel+((cloud-.5)*8+(grit-.5)*9)[:,:,None]
    relief=(grit-.5)*.00018
    rough=.65+.12*cloud
    metallic=np.full(x.shape,.72)
    def overlay(tone, weight):
        nonlocal base
        base=base*(1-weight[:,:,None])+np.array(tone)*weight[:,:,None]
    for index,(a,b,c,d) in enumerate(panels):
        inside=(x>=a)&(x<=c)&(y>=b)&(y<=d)
        edge=np.minimum.reduce([x-a,c-x,y-b,d-y])
        patina=np.exp(-np.maximum(edge,0)/.16)*inside
        rust=np.clip((oxide-.38)*3.5,0,1)*patina*gain
        base+=np.array([2,2,1])*(index%3-1)*inside[:,:,None]
        overlay((91,54,34),rust)
        rough+=rust*.14
        metallic-=rust*.52
        lip=np.clip(1-np.abs(edge-.016)/.006,0,1)*inside
        overlay((83,80,70),lip*(.25+.48*grit))
        relief+=lip*.0009
        # Flushed dome and dark annular seat at each bolt position, with a short oxide halo.
        nx=max(2,round((c-a)/.65)+1)
        ny=max(2,round((d-b)/.65)+1)
        bolts={(float(bx),float(by)) for bx in np.linspace(a+.095,c-.095,nx) for by in (b+.09,d-.09)}
        bolts.update((float(bx),float(by)) for bx in (a+.095,c-.095) for by in np.linspace(b+.09,d-.09,ny))
        for bx,by in sorted(bolts):
            rad=np.hypot(x-bx,y-by)
            halo=np.exp(-(rad/.063)**2)*oxide*gain
            overlay((100,55,31),halo)
            seat=np.clip((.041-rad)/.009,0,1)
            overlay((17,19,18),seat)
            dome=np.sqrt(np.clip(1-(rad/.026)**2,0,1))
            highlight=np.clip((.028-rad)/.004,0,1)
            overlay((83,84,76),highlight*(.66+.24*grit))
            relief+=.010*dome-.002*seat
            rough-=highlight*.15
    # Small rolled anti-slip lozenges next to the trench, in opposing rows.
    tread=(x>LEFT-.35)&(x<LEFT-.14)&(np.abs((y+.5)%1-.5)<.39)
    if preset.get("layout","trench")!="trench":
        tread=np.zeros_like(x,dtype=bool)
    tooth=1-np.abs(((y+x*1.15)/.115)%1-.5)*2
    bead=np.clip((tooth-.54)*3.8,0,1)*tread
    relief+=bead*.003
    overlay((83,78,64),bead*(.33+.22*grit))
    oil=np.clip((noise(rng,u,v,4,6)-.65)*3.0,0,1)*dirt
    base*=1-.20*oil[:,:,None]
    rough-=oil*.14
    for left,bottom,right,top in grates:
        grate=(x>left)&(x<right)&(y>bottom)&(y<top)
        pitch=(top-bottom)/round((top-bottom)/PITCH)
        cross=((y-bottom)%pitch)<.031
        ribs=np.linspace(left,right,round((right-left)/.185)+1)
        spine=np.minimum.reduce([abs(x-rib) for rib in ribs])<.018
        bare=(cross|spine)&grate
        overlay((18,21,22),grate.astype(float))
        overlay((57,58,53),bare*(.8+.18*grit))
        overlay((100,59,36),np.clip((oxide-.41)*2.7,0,1)*bare*gain)
    if preset.get("layout")=="hatch":
        # Two flush lifting cups and a ribbed lid with a worn perimeter seal.
        edge=np.minimum(1.25-abs(x),1.11-abs(y))
        seal=np.clip(1-abs(edge)/.017,0,1)
        overlay((18,20,20),seal)
        relief-=.006*seal
        for cx in (-.86,.86):
            cup=np.hypot(np.maximum(abs(x-cx)-.14,0),y+.79)
            inset=np.clip((.08-cup)/.014,0,1)
            bar=inset*(abs(y+.79)<.018)
            overlay((17,19,19),inset)
            overlay((81,83,77),bar*.84)
            relief+=.009*bar-.007*inset
        for cy in (-.42,0,.42):
            rib=np.clip((.048-np.hypot(np.maximum(abs(x)-.82,0),y-cy))/.015,0,1)
            overlay((65,67,64),rib*.55)
            relief+=.005*rib
    for _ in range(52):
        cx,cy=rng.uniform(-2,2,2)
        angle=rng.uniform(-1,1)
        scar=(abs(y-cy-angle*(x-cx))<rng.uniform(.001,.004))&(abs(x-cx)<rng.uniform(.02,.17))
        overlay((100,99,86),scar*.38)
    dy,dx=np.gradient(relief,4/size)
    norm=np.stack((-dx,-dy,np.ones_like(dx)),axis=-1)
    norm/=np.linalg.norm(norm,axis=-1)[:,:,None]
    orm=np.stack((np.ones_like(x),rough.clip(.25,.97),metallic.clip(.05,1)),axis=-1)
    for suffix,data in (("base",base.clip(0,255)/255),("orm",orm),("normal",norm*.5+.5)):
        pixels=np.ones((size,size,4),np.float32)
        pixels[:,:,:3]=data
        write_image(key+"_"+suffix,pixels)
    return image_material(key,"Oxidised deck steel" if key=="deck" else "Serviced deck steel",normal=True)

def panel(name,a,b,c,d,z0,z1,clip=0,open_bottom=False):
    q=clip
    path=[(a+q,b),(c-q,b),(c,b+q),(c,d-q),(c-q,d),(a+q,d),(a,d-q),(a,b+q)] if q else [(a,b),(c,b),(c,d),(a,d)]
    n=len(path)
    verts=[(x,y,h) for h in (z0,z1) for x,y in path]
    faces=[list(range(n,2*n))]
    if not open_bottom:
        faces.append(list(reversed(range(n))))
    faces += [[i,(i+1)%n,(i+1)%n+n,i+n] for i in range(n)]
    uv=[]
    for f in faces:
        # Side walls read the same plate finish with a small vertical UV offset.
        uv.append([((verts[i][0]+2)/4,np.clip((verts[i][1]+2+(verts[i][2]-z1)*.8)/4,0,1)) for i in f])
    mesh(name,verts,faces,None,uv)

def build(p):
    panels,grates=LAYOUTS[p.get("layout","trench")]
    panel("Underdeck",-2,-2,2,2,0,.019)
    for i,(a,b,c,d) in enumerate(panels):
        panel("Riveted armour %d"%i,a+.006,b+.006,c-.006,d-.006,.018,.08,.024)
    for left,bottom,right,top in grates:
        for k,x in enumerate(np.linspace(left,right,round((right-left)/.185)+1)):
            panel("Longitudinal bearer %02d"%k,x-.018,bottom,x+.018,top,.018,.066,open_bottom=True)
        bars=round((top-bottom)/PITCH)
        for k in range(bars):
            y=bottom+k*(top-bottom)/bars
            panel("Grate crossbar %02d"%k,left,y,right,y+.031,.064,.079,open_bottom=True)
