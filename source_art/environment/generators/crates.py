from common import box, bolt, tube

def build(p):
    w,d,h=p["dimensions"]
    kind,paint=p["key"],p["finish"]
    heavy=kind=="cargo"
    small=kind=="equipment"
    foot=.15*h if heavy else .052*h
    box("Armoured tub",(0,0,(h*.82+foot)/2),(w*.94,d*.94,h*.82-foot),paint,w*.07,.018)
    for sx in (-1,1):
        for sy in (-1,1):
            x,y=sx*w*.415,sy*d*.399
            box("Stacking shoe",(x,y,foot/2),(w*.17,d*.20,foot),"graphite",.03)
            box("Corner casting",(x,y,h*.44),(w*(.16 if heavy else .12),d*.18,h*.71),"graphite",.035)
            box("Corner facing",(x,sy*d*.465,h*.45),(w*.085,d*.036,h*.50),"grey" if heavy else paint,.009)
    for z,tone,height in ((.17,"graphite",.07),(.80,"rubber",.055),(.87,paint,.12)):
        box("Perimeter band",(0,0,z*h),(w,d,h*height),tone,w*.065)
    box("Lid pressing",(0,0,h*.929),(w*.90,d*.90,h*.077),paint,w*.07)
    for sy in (-1,1):
        y=sy*d
        box("Recess gasket",(0,y*.472,h*.48),(w*.69,.012,h*.42),"graphite",.024)
        box("Inset face",(0,y*.48,h*.48),(w*.66,.012,h*.37),paint,.025)
        for sx in (-1,1):
            x=sx*w*(.32 if heavy else .27)
            box("Latch housing",(x,y*.493,h*.77),(w*.084,.028,h*.18),"graphite",.012)
            box("Latch tongue",(x,y*.51,h*.80),(w*.045,.014,h*.091),"steel",.005)
        half=w*(.115 if small else .102)
        grip_z=h*.51
        tube("Folding bail",[(-half,y*.49,grip_z),(-half,y*.53,grip_z-h*.065),
              (-half*.8,y*.54,grip_z-h*.09),(half*.8,y*.54,grip_z-h*.09),
              (half,y*.53,grip_z-h*.065),(half,y*.49,grip_z)],.012 if small else .018,"steel",8)
    if heavy:
        # Paired diagonal stamped braces transfer the lid load to the skid shoes.
        for sy in (-1,1):
            for sx in (-1,1):
                brace=box("Angled load brace",(sx*w*.20,sy*d*.49,h*.47),
                          (w*.054,d*.044,h*.64),"grey",.016)
                brace.rotation_euler.y=sx*.69
        for x in (-w*.29,w*.29):
            box("Load rail",(x,0,h*.962),(w*.11,d*.91,h*.076),"graphite",.044)
            box("Forklift wear strip",(x,0,foot*.48),(w*.14,d*.95,foot*.93),"graphite",.02)
            for sy in (-1,1):
                tube("Lifting eye",[(x-.07,sy*d*.32,h*.98),(x-.052,sy*d*.32,h*1.046),
                     (x+.052,sy*d*.32,h*1.046),(x+.07,sy*d*.32,h*.98)],.018,"steel",8)
        box("Load limit stripes",(0,d*.22,h*.972),(w*.38,d*.10,.008),"hazard",.008)
    else:
        for sx in (-1,1):
            x=sx*w*.32
            box("Lid runner",(x,0,h*.97),(w*.102,d*.84,h*.06),"graphite",.026)
            for sy in (-1,1):
                bolt((x,sy*d*.32,h*.999),w*.014)
        for y in (-.27,.27):
            box("Lid emboss",(0,d*y,h*.973),(w*.44,d*.08,h*.021),paint,.012)
    if small:
        for y in (-.32,-.21,.21,.32):
            box("Moulded crown rib",(0,d*y,h*.984),(w*.74,.033,.024),paint,.012)
    box("Inventory plate",(0,-d*.037,h*.976),(w*.29,d*.28,.009),"serial",.007,.001)
