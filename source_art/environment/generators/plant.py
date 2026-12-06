import math
from common import box, bolt, rod, spindle, wheel, tube
from pipes import flange

def tank(p):
    w,d,h=p["dimensions"]
    r=.64
    z=.95
    box("Skid bed",(0,0,.095),(3.27,1.40,.19),"graphite",.09)
    for y in (-.59,.59):
        box("Skid rail",(0,y,.18),(3.36,.16,.22),"grey",.045)
    for x in (-1.03,1.03):
        box("Saddle plinth",(x,0,.31),(.37,1.38,.20),"graphite",.05)
        for y in (-.50,.50):
            box("Saddle cheek",(x,y,.51),(.29,.24,.43),"rust",.027)
            bolt((x,y,.73),.035)
    profile=[(0,.105),(.033,.26),(.09,.415),(.18,.535),(.285,.607),(.40,r),
             (3.10,r),(3.215,.607),(3.32,.535),(3.41,.415),(3.467,.26),(3.5,.105)]
    spindle("Dished vessel",(-1.75,0,z),(1,0,0),profile,"tank_shell" if p["finish"]=="grey" else p["finish"],32)
    for x in (-1.04,1.04):
        spindle("Retention band",(x-.065,0,z),(1,0,0),[(0,r),(.009,r+.023),(.121,r+.023),(.13,r)],"graphite",32)
    for x in (-1.32,1.32):
        spindle("Head weld",(x,0,z),(1,0,0),[(0,r),(.010,r+.007),(.022,r)],"rust",28)
    spindle("Manway neck",(-.48,0,1.54),(0,0,1),[(0,.24),(.081,.24),(.087,.29),(.13,.29)],"graphite",28)
    spindle("Bolted hatch",(-.48,0,1.669),(0,0,1),[(0,.272),(.023,.272),(.032,.24)],"grey",28)
    for k in range(8):
        a=math.tau*k/8
        bolt((-.48+.241*math.cos(a),.241*math.sin(a),1.698),.021)
    tube("Hatch bail",[(-.58,0,1.70),(-.55,0,1.765),(-.41,0,1.765),(-.38,0,1.70)],.014,"steel",8)
    tube("Fill manifold",[(.55,0,1.53),(.55,0,1.69),(.60,0,1.74),(.88,0,1.74),(.93,0,1.69),(.93,0,1.56)],.063,"olive",14)
    tube("Low draw-off",[(1.46,-.28,.66),(1.46,-.49,.56),(1.46,-.67,.49),(1.40,-.70,.49),(.63,-.70,.49)],.073,"olive",14)
    flange((.63,-.70,.49),(-1,0,0),.073)
    rod("Shutoff stem",(.93,-.70,.49),(.93,-.70,.71),.039,"steel")
    wheel((.93,-.70,.72),.115)
    # Shielded local status lamp on the fill manifold.
    box("Lamp housing",(.33,-.12,1.58),(.14,.11,.10),"graphite",.018)
    lens=box("Amber telltale",(.33,-.12,1.633),(.085,.065,.018),"yellow",.012)
    indicator=lens.data.materials[0].copy()
    indicator.name="Manifold amber indicator"
    shader=indicator.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Emission Color"].default_value=(.55,.18,.019,1)
    shader.inputs["Emission Strength"].default_value=.65
    lens.data.materials[0]=indicator
    plate=box("Tank class plate",(0,-.606,1.16),(.56,.018,.22),"fuel",.012,.002)
    plate.rotation_euler.x=-.28
    for x in (-.85,.85):
        box("Sill chevrons",(x,-.705,.16),(.41,.008,.08),"hazard",.008,.001)

def armour_face(y,sign):
    for x in (-1,1):
        box("Utility recess",(x,y,1.32),(1.68,.023,1.38),"graphite",.05)
        box("Armoured access panel",(x,y+sign*.019,1.32),(1.58,.017,1.25),"grey",.04)
        for a in (-.67,.67):
            for b in (-.49,.49):
                bolt((x+a,y+sign*.03,1.32+b),.033,(0,sign,0))
        box("Weather sill",(x,y+sign*.011,.62),(1.7,.032,.085),"rust",.017)
    box("Service plate",(-.96,y+sign*.034,1.42),(.55,.009,.24),"serial",.005,.001)

def vent_face(sign):
    # A shallow backed plenum with folded blades; the gaps remain dark at grazing angles.
    box("Plenum recess",(-.19,sign*.109,1.35),(2.91,.035,1.48),"graphite",.045)
    for x in (-1.66,1.28):
        box("Duct jamb",(x,sign*.15,1.35),(.10,.090,1.58),"grey",.016)
    for z in (.58,2.12):
        box("Duct rail",(-.19,sign*.15,z),(3.04,.09,.105),"grey",.024)
    for i in range(7):
        z=.75+i*.196
        blade=box("Folded exhaust louvre",(-.19,sign*.135,z),(2.82,.088,.100),"grey",.012)
        blade.rotation_euler.x=-sign*.53
        box("Rolled blade lip",(-.19,sign*.191,z-.026),(2.80,.015,.025),"steel",.005)
    box("Centre blade stay",(-.19,sign*.191,1.34),(.058,.017,1.43),"graphite",.005)
    box("Damper inspection cover",(1.55,sign*.142,1.38),(.32,.072,1.31),"grey",.022)
    for z in (.85,1.9):
        bolt((1.55,sign*.18,z),.035,(0,sign,0))
    box("Damper index",(1.55,sign*.18,1.43),(.19,.008,.27),"serial",.005)

def access_face(sign):
    # Hinged equipment cabinet, with a narrower bay carrying the protected cable run.
    cx=-.38
    box("Cabinet jamb",(cx,sign*.13,1.34),(2.30,.072,1.87),"graphite",.075)
    box("Door gasket",(cx,sign*.167,1.34),(2.20,.014,1.75),"rubber",.054)
    box("Removable door",(cx,sign*.177,1.34),(2.12,.018,1.67),"grey",.045)
    for z in (.82,1.84):
        box("Hinge leaf",(-1.38,sign*.186,z),(.23,.014,.15),"graphite",.009)
        rod("Hinge pin",(-1.40,sign*.18,z-.11),(-1.40,sign*.18,z+.11),.019,"steel",10)
    box("Latch pocket",(.40,sign*.187,1.31),(.31,.009,.40),"graphite",.03)
    box("Quarter-turn latch",(.40,sign*.195,1.31),(.14,.008,.050),"steel",.009)
    box("Inspection tag",(cx-.35,sign*.189,1.74),(.37,.006,.16),"serial",.004)
    for z in (.78,.89):
        box("Pressed door rib",(cx,sign*.187,z),(1.19,.012,.052),"graphite",.018)
    box("Cable junction box",(1.22,sign*.146,1.62),(.66,.08,.53),"grey",.045)
    box("Junction cap",(1.22,sign*.190,1.62),(.55,.013,.42),"graphite",.02)
    for x in (1.08,1.35):
        tube("Conduit",[(x,sign*.145,.43),(x,sign*.145,1.27),(x+.03,sign*.145,1.33),
                        (x+.03,sign*.145,1.38)],.024,"steel",8)
    for z in (.62,1.12):
        box("Conduit clamp",(1.215,sign*.173,z),(.39,.027,.052),"graphite",.012)

def wall(p):
    style=p.get("panel","armour")
    depth=.32 if style=="armour" else .20
    box("Precast spine",(0,0,1.343),(4,depth,2.086),"concrete",.004,.004)
    for sign in (-1,1):
        y=sign*.165
        if style=="vent":
            vent_face(sign)
        elif style=="access":
            access_face(sign)
        else:
            armour_face(y,sign)
        for x in ((-1.88,0,1.88) if style=="armour" else (-1.88,1.88)):
            box("Steel pilaster",(x,y,1.343),(.21,.07,2.086),"graphite",.03)
    box("Coping",(0,0,2.443),(4,.4,.114),"grey",.002,.003)
    box("Kick plate",(0,0,.15),(4,.398,.30),"graphite",.002,.003)

def build(p):
    if p["key"]=="cistern":
        tank(p)
    else:
        wall(p)
