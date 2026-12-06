"""Bake the industrial trim sheet directly in UV space. No render-device dependency."""
from pathlib import Path
import bpy
import numpy as np

ART = Path(__file__).resolve().parents[1]
NAMES = ("olive", "grey", "red", "yellow", "steel", "graphite", "rust", "concrete",
         "rubber", "hazard", "fuel_lid", "tank_shell", "serial", "fuel", "chem", "dial")
COLORS = (
    (91, 99, 73), (101, 111, 112), (143, 70, 55), (174, 145, 66),
    (136, 141, 137), (61, 69, 71), (118, 76, 53), (114, 112, 101),
    (50, 54, 54), (179, 151, 78), (78, 81, 75), (107, 110, 103),
    (64, 71, 64), (123, 64, 51), (167, 143, 75), (197, 191, 162))
GLYPHS = dict(zip("0123456789FKCX", (
    "75557","26227","71747","71717","55711","74717","74757","71111","75757",
    "75717","74644","55655","74447","55255")))

def text_mask(chars, u, v, height):
    # Bridged three-column lettering, read left to right in a UV rectangle.
    x = (u-.5)*5/height + len(chars)*2-.5
    y = (.5-v)*5/height+2.5
    out = np.zeros(u.shape, dtype=bool)
    for i, char in enumerate(chars):
        for row, bits in enumerate(GLYPHS[char]):
            for col in range(3):
                if int(bits) & (4 >> col):
                    out |= (x >= 4*i+col) & (x < 4*i+col+.94) & (y >= row) & (y < row+.93)
    return out

def noise(rng, u, v, nx, ny):
    grid = rng.random((ny, nx))
    x, y = u*nx, v*ny
    ix, iy = x.astype(int), y.astype(int)
    fx, fy = x-ix, y-iy
    fx, fy = fx*fx*(3-2*fx), fy*fy*(3-2*fy)
    a = grid[iy%ny, ix%nx]*(1-fx) + grid[iy%ny, (ix+1)%nx]*fx
    b = grid[(iy+1)%ny, ix%nx]*(1-fx) + grid[(iy+1)%ny, (ix+1)%nx]*fx
    return a*(1-fy)+b*fy

def prop_deposits(rgb,rough,metal,v,edge,cloud,grit,run,strength):
    # Deposits collect at the foot of each pressing and around the edges of fittings.
    # Break the tide line with clumps; a few narrow oily runs cross the dry dust.
    foot=np.clip((.27+.16*(cloud-.5)-v)/.24,0,1)
    seam=np.exp(-edge/(.031+.047*cloud))
    pockets=np.clip((.58*cloud+.42*grit-.31)*2.2,0,1)
    dust=np.clip((.72*foot+.62*seam+.11*cloud)*pockets*strength,0,.68)
    drip=np.clip((run-.60)*3.5,0,1)*np.clip((.8-v+.35*(cloud-.5))*1.7,0,1)
    oil=np.clip((.20*seam+.49*drip)*(.28+.72*grit)*strength,0,.45)
    specks=np.clip((grit-.66)*5,0,1)*np.clip((.52-v)*2,0,1)
    dust=np.clip(dust+.25*specks*strength,0,.72)
    dusty=np.array((53,48,40))+(grit-.5)[:,:,None]*15
    rgb=rgb*(1-dust[:,:,None])+dusty*dust[:,:,None]
    rgb=rgb*(1-oil[:,:,None])+np.array((29,29,26))*oil[:,:,None]
    return rgb, np.clip(rough+.18*dust-.28*oil,.2,.97), metal*(1-.76*dust-.60*oil)

def bake(config,wall_tints=None):
    size = config["resolution"]//4
    yy, xx = np.mgrid[:size,:size]
    u, v = (xx+.5)/size, (yy+.5)/size
    color = np.ones((size*4,size*4,4), np.float32)
    orm = color.copy()
    wall = color.copy() if wall_tints else None
    wall_orm = orm.copy() if wall_tints else None
    for i, (name, base) in enumerate(zip(NAMES, COLORS)):
        base = config.get("colors",{}).get(name,base)
        rng = np.random.default_rng(config["seed"]+i)
        cloud = noise(rng,u,v,6,6)
        grit = noise(rng,u,v,48,52)
        run = noise(rng,u,v,31,3)
        edge = np.minimum.reduce([u,v,1-u,1-v])
        lower = (1-v)**4
        dirt = config["dirt"] * (.21*lower*run + .12*(1-cloud) + .21*run**4)
        rgb = np.array(base)*(1-dirt[:,:,None])+((cloud-.5)*14+(grit-.5)*7)[:,:,None]
        metal = .12 if name in ("tank_shell","concrete","rubber","fuel_lid","dial") else .42
        rough = .66+.14*cloud+.06*grit
        chips = edge < config["wear"]*(.015*grit+.045*cloud**3)
        pits = (edge < .12) & (grit+.6*cloud+lower*.12 > 1.33)
        if name in ("tank_shell","concrete","fuel_lid"):
            stain = np.clip((noise(rng,u,v,3,4)-.58)*4,0,1)
            strength = {"tank_shell":.025,"concrete":.12,"fuel_lid":.38}[name]
            # Low contrast horizontal paving: eliminate vertical rain runs used on painted steel.
            neutral = np.array((83,86,84)) if name!="concrete" else np.array((92,93,87))
            rgb = neutral + ((cloud-.5)*6+(grit-.5)*4)[:,:,None]
            rgb -= (strength*22*stain)[:,:,None]
            rough = .88 + .045*grit - strength*.12*stain
            chips = pits = np.zeros_like(chips)
        if name == "hazard":
            rgb[(u*4+v*1.4)%1 < .49] *= .31
        if name in ("serial","fuel","chem"):
            code = {"serial":"K17","fuel":"F04","chem":"CX5"}[name]
            ink = text_mask(code,u,v,.34) | ((abs(v-.23)<.012) & (abs(u-.5)<.36))
            ink &= grit+.45*cloud>.35
            rgb[ink] = (203,197,157) if name!="chem" else (57,57,48)
        if name == "dial":
            dx, dy = u-.5, v-.5
            r, ang = np.hypot(dx,dy), np.arctan2(dy,dx)
            ticks = (r>.32)&(r<.42)&(np.cos(ang*24)>.88)
            rgb[ticks | ((np.abs(dy-.65*dx)<.013)&(dx>-.07)&(dx<.29)) | (r<.035)] = (52,48,40)
            rgb[(r>.37)&(r<.42)&(ang>.1)&(ang<.65)] = (153,65,44)
        if name not in ("rubber","dial"):
            rgb[chips] = np.array((139,139,126))*(.7+.35*grit[chips,None])
            rgb[pits] = np.array((122,81,56))*(.8+.3*cloud[pits,None])*config["rust"]
            for _ in range(12 if name!="tank_shell" else 2):
                x,y = rng.uniform(.03,.97,2)
                scar = (abs(v-y-(u-x)*rng.uniform(-.6,.6))<.0016)&(abs(u-x)<rng.uniform(.012,.08))
                rgb[scar] = .7*rgb[scar]+.3*np.array((161,158,141))
        tile = np.s_[i//4*size:(i//4+1)*size,i%4*size:(i%4+1)*size]
        metal=np.where(chips,.78,metal)
        if wall_tints:
            wall[tile][:,:,:3]=np.clip(rgb/255,0,1)*wall_tints.get(name,(1,1,1))
            wall_orm[tile][:,:,1]=rough.clip(.18,.96)
            wall_orm[tile][:,:,2]=metal
        if name in ("olive","grey","red","yellow","steel","graphite","rust","rubber","hazard"):
            rgb,rough,metal=prop_deposits(rgb,rough,metal,v,edge,cloud,grit,run,config["prop_grime"])
        elif name=="fuel_lid":
            # The fuel drum head maps XY across its diameter. Pool residue beside the vent bung.
            red=NAMES.index("red")
            rgb=color[red//4*size:(red//4+1)*size,red%4*size:(red%4+1)*size,:3].astype(float)*255
            drain=np.hypot((u-.25)/.19,(v-.716)/.17)
            puddle=np.clip((1.15+.50*(cloud-.5)+.18*(grit-.5)-drain)*3.7,0,1)
            tail=np.exp(-((u-.255-.035*np.sin(9*v))/.04)**2)*np.clip((v-.10)/.35,0,1)*(v<.69)
            residue=np.clip((.75*puddle+.44*tail)*config["prop_grime"],0,.78)
            rgb=rgb*(1-residue[:,:,None])+np.array((33,30,26))*residue[:,:,None]
            rough=np.clip(.72-.53*residue+.07*grit,.2,.93)
            metal=.36*(1-residue)
        elif name=="tank_shell":
            grey=NAMES.index("grey")
            panel=np.s_[grey//4*size:(grey//4+1)*size,grey%4*size:(grey%4+1)*size]
            rgb=color[panel][:,:,:3].astype(float)*255
            rough=orm[panel][:,:,1].copy()
            metal=orm[panel][:,:,2].copy()
            # U wraps around the vessel (crown at .25); V runs from head to head.
            # Dust sits next to the two straps. Oil creeps down from the manway and fill.
            straps=np.minimum(abs(v-.247),abs(v-.753))
            seam=np.exp(-((straps-.020)/.015)**2)*(.24+.60*grit)
            stain=np.zeros_like(u)
            for station,width in ((.384,.057),(.646,.033)):
                ring=np.hypot((v-station)/width,(u-.25)/(.88*width))
                halo=np.exp(-((ring-1)/.46)**2)
                runoff=np.clip((u-.255)*16,0,1)*np.clip((.51-u)*5,0,1)
                line=(v-station+.012*np.sin(19*u))/.025
                stain=np.maximum(stain,halo*.62+runoff*np.exp(-line**2)*.72)
            dry=np.clip(seam*config["prop_grime"],0,.63)
            grease=np.clip(stain*(.62+.43*grit)*config["prop_grime"],0,.63)
            rgb=rgb*(1-dry[:,:,None])+np.array((58,50,38))*dry[:,:,None]
            rgb=rgb*(1-grease[:,:,None])+np.array((34,30,24))*grease[:,:,None]
            rough=np.clip(rough+.15*dry-.24*grease,.25,.95)
            metal=metal*(1-.70*dry-.50*grease)
        color[tile][:,:,:3] = np.clip(rgb/255,0,1)
        orm[tile][:,:,1] = rough.clip(.18,.96)
        orm[tile][:,:,2] = metal
    out = ART/"textures"
    out.mkdir(exist_ok=True)
    for name, pixels in (("foundry_base",color),("foundry_orm",orm)):
        write_image(name,pixels)

    if wall_tints:
        write_image("bulkhead_base",wall)
        write_image("bulkhead_orm",wall_orm)

def write_image(name,pixels):
    height,width=pixels.shape[:2]
    img=bpy.data.images.new(name,width,height,alpha=False,is_data=True)
    img.pixels.foreach_set(pixels.ravel())
    img.filepath_raw=str(ART/"textures"/(name+".png"))
    img.file_format="PNG"
    img.save()
    bpy.data.images.remove(img)

def material():
    return image_material("foundry","Foundry • enamel, concrete and iron")

def image_material(prefix,title,normal=False):
    mat=bpy.data.materials.new(title)
    mat.use_nodes = True
    nt = mat.node_tree
    shader = nt.nodes.get("Principled BSDF")
    for suffix in (("base","orm","normal") if normal else ("base","orm")):
        tex = nt.nodes.new("ShaderNodeTexImage")
        filename = prefix+"_"+suffix+".png"
        tex.image = bpy.data.images.load(str(ART/"textures"/filename))
        tex.image.colorspace_settings.name = "sRGB" if suffix=="base" else "Non-Color"
        tex.image.pack()
        tex.image.filepath = "//../textures/"+filename
        if suffix=="base":
            nt.links.new(tex.outputs["Color"],shader.inputs["Base Color"])
        elif suffix=="normal":
            bump=nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(tex.outputs["Color"],bump.inputs["Color"])
            nt.links.new(bump.outputs["Normal"],shader.inputs["Normal"])
        else:
            sep = nt.nodes.new("ShaderNodeSeparateColor")
            nt.links.new(tex.outputs["Color"],sep.inputs[0])
            for channel, prop in (("Green","Roughness"),("Blue","Metallic")):
                nt.links.new(sep.outputs[channel],shader.inputs[prop])
    return mat
