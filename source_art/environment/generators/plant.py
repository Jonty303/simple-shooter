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
    spindle("Dished vessel",(-1.75,0,z),(1,0,0),profile,p["finish"],32)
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

def wall(p):
    box("Precast spine",(0,0,1.343),(4,.32,2.086),"concrete",.004,.004)
    for y in (-.165,.165):
        sign=1 if y>0 else -1
        for x in (-1,1):
            box("Utility recess",(x,y,1.32),(1.68,.023,1.38),"graphite",.05)
            box("Armoured access panel",(x,y+sign*.019,1.32),(1.58,.017,1.25),"grey",.04)
            for a in (-.67,.67):
                for b in (-.49,.49):
                    bolt((x+a,y+sign*.03,1.32+b),.033,(0,sign,0))
            box("Weather sill",(x,y+sign*.011,.62),(1.7,.032,.085),"rust",.017)
        box("Service plate",(-.96,y+sign*.034,1.42),(.55,.009,.24),"serial",.005,.001)
        for x in (-1.88,0,1.88):
            box("Steel pilaster",(x,y,1.343),(.21,.07,2.086),"graphite",.03)
    box("Coping",(0,0,2.443),(4,.4,.114),"grey",.002,.003)
    box("Kick plate",(0,0,.15),(4,.398,.30),"graphite",.002,.003)

def build(p):
    if p["key"]=="cistern":
        tank(p)
    else:
        wall(p)
