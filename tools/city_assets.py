"""Compiled with Blender: -b --factory-startup -P tools/build_models.py -- assets/models --city
Coordinates follow build_models.py (+Y forward, +Z up)."""
palette.update(Graphite="23323a", Latte="c99661", Petrol="126160", Ember="ac4929",
               Bronze="ac8046", Cement="857f74", Core="4a4644", Rebar="734833",
               Jade="376133", Safety="ffba39", Asphalt="222930", Fern="678438")
for key,metal,rough in [("Graphite",.48,.35),("White",.29,.23),("Yellow",.26,.24),
                        ("Red",.31,.21),("Bronze",.62,.3),("DarkGlass",.52,.14)]:
    shader=material(key).node_tree.nodes["Principled BSDF"]
    shader.inputs["Metallic"].default_value=metal
    shader.inputs["Roughness"].default_value=rough

def wheels(width,pairs,r,detail):
    for side in [-1,1]:
        for y in pairs:
            def hub(a,b,rad,k):
                rod((side*(width+a),y,r),(side*(width+b),y,r),rad,k,20)
            hub(-.31,.015,r,"Rubber")
            hub(.015,.03,.69*r,"Steel")
            hub(.03,.04,.56*r,"Graphite")
            hub(.04,.09,.21*r,"Chrome")
            for i in range(detail):
                angle=tau*i/detail
                box((side*(width+.047),y+.39*r*cos(angle),r+.39*r*sin(angle)),
                    (.05,.44*r,.095*r),"Chrome",(angle,0,0))

def coach(sections,k):
    # Vary sill, shoulder, tumblehome and roof width along the body.
    v=[]
    faces=[]
    for i,(y,bottom,w,top,r) in enumerate(sections):
        row=[(w*.91,bottom),(w,bottom+.09),(w,top-.10),(r,top),(0,top+.025)]
        row+= [(-x,z) for x,z in reversed(row[:-1])]
        n=len(row)
        v.extend((x,y,z) for x,z in row)
        if i:
            for j in range(n):
                a=i*n+j
                b=i*n+(j+1)%n
                faces.append((a-n,a,b,b-n))
    faces.extend([tuple(range(n)),tuple(reversed(range(len(v)-n,len(v))))])
    geom((0,0,0),v,faces,k)

def car(taxi):
    begin()
    paint="Yellow" if taxi else "White"
    wheels(1.04,[-1.55,1.58],.388,9)
    box((0,0,.41),(1.56,4.6,.23),"Graphite")
    coach([(-2.46,.44,.85,1.02,.76),(-2.26,.31,.99,1.11,.92),(-1.75,.31,.99,1.10,.94),
           (.93,.31,.985,1.07,.92),(2.17,.34,.96,.95,.87),(2.46,.45,.81,.85,.7)],paint)
    coach([(-1.78,1,.9,1.13,.85),(-.99,1,.92,1.55,.75),(-.39,1,.935,1.61,.758),
           (.43,.99,.91,1.59,.735),(1.34,.92,.86,1.09,.78)],"DarkGlass")
    coach([(-1,1.49,.775,1.61,.71),(-.47,1.53,.79,1.674,.71),(.47,1.5,.77,1.62,.71)],paint)
    for s in [-1,1]:
        for y,z in [(-1.76,-.96),(-.33,-.34),(1.32,.43)]:
            rod((s*.921,y,1.08),(s*.754,z,1.57),.055,paint if y!=-.33 else "Graphite",6)
        box((.99*s,-.13,.39),(.055,2.08,.085),"Graphite")
        box((s*.992,-.36,.754),(.017,.019,.64),"Graphite")
        for y in [-1.16,.11]:
            box((s*.991,y,.97),(.045,.22,.047),"Chrome")
        rod((s*.88,.75,1.11),(s*1.125,.75,1.22),.035,"Graphite")
        ball((s*1.119,.74,1.23),(.148,.109,.077),paint,10,6)
        for y in [-1.55,1.58]:
            for i in range(10):
                a=i*pi/10
                rod((s*1.004,y+.43*cos(a),.4+.43*sin(a)),
                    (s*1.004,y+.43*cos(a+pi/10),.4+.43*sin(a+pi/10)),.029,"Graphite",5)
        box((s*.656,2.397,.764),(.51,.13,.128),"Light",(0,0,-s*.39))
        box((s*.651,-2.421,.91),(.52,.091,.167),"Red",(0,0,s*.25))
        box((s*.65,2.401,.498),(.27,.099,.069),"Graphite",(0,0,-s*.25))
        if taxi:
            for i in range(14):
                box((s*.991,(i-6.5)*.16,.83),(.029,.16,.125),"White" if i%2==0 else "Graphite")
    box((0,2.46,.627),(.985,.06,.33),"Graphite")
    for i in range(4):
        box((0,2.50,.524+.067*i),(.935,.02,.017),"Steel")
    for s in [-1,1]:
        box((0,s*2.523,.654),(.402,.035,.13),"White")
    if taxi:
        box((0,0,1.795),(.82,.32,.232),"Light")
        box((0,0,1.682),(.91,.37,.047),"Graphite")
    part("Body")
    save("vehicles/taxi" if taxi else "vehicles/sedan")

def tanker():
    begin()
    wheels(1.72,[-5.25,-3.58,1.24,4.88],.754,6)
    box((0,0,1.18),(2.94,12.87,.62),"Graphite")
    box((0,4.68,2.39),(3.38,3.43,2.32),"Red")
    box((0,4.56,3.81),(3.26,3.34,.49),"Red")
    box((0,6.344,3.01),(3.05,.084,1.17),"DarkGlass",(-.115,0,0))
    box((0,6.452,3.64),(3.36,.35,.146),"Graphite")
    box((0,6.426,1.8),(2.04,.11,1.07),"Graphite")
    for i in range(7):
        box((0,6.49,1.41+i*.136),(1.98,.035,.044),"Steel")
    box((0,6.398,1.014),(3.48,.32,.326),"Steel")
    box((0,-6.41,1.01),(3.56,.22,.29),"Steel")
    rod((0,-5.92,3.29),(0,2.451,3.29),1.68,"Chrome",32)
    for y in [-5.92,2.45]:
        ball((0,y,3.29),(1.68,.36,1.68),"Steel",24,10)
    for y in [-5.69,-3.08,-.48,2.24]:
        rod((0,y,3.29),(0,y+.144,3.29),1.721,"Graphite",24)
        rod((0,y,4.93),(0,y,5.14),.379,"Iron",12)
    for s in [-1,1]:
        box((s*1.706,-1.717,3.28),(.079,8.16,.375),"Red")
        box((s*1.72,-1.717,3.57),(.069,8.16,.09),"Safety")
        box((s*1.696,4.946,3.036),(.062,2.45,1.01),"DarkGlass")
        box((s*1.71,4.294,3.03),(.067,.13,1.19),"Graphite")
        box((s*1.69,4.78,2.24),(.08,2.99,.091),"Chrome")
        box((s*1.695,3.86,2.09),(.078,.44,.109),"Rubber")
        box((s*1.33,6.462,1.38),(.55,.102,.31),"Light")
        box((s*1.37,-6.48,1.37),(.51,.117,.27),"Red")
        rod((s*1.598,5.9,3.76),(s*1.98,6.1,3.36),.056,"Graphite")
        box((s*1.962,6.096,3.127),(.24,.23,.69),"Rubber")
        for j in range(3):
            box((s*1.475,3.64,.51+j*.26),(.58,1.191,.098),"Steel")
        rod((s*.59,-5.96,5.6),(s*.59,2.28,5.6),.044,"Steel")
        for y in [-5.92,-3.22,-.51,2.28]:
            rod((s*.59,y,4.8),(s*.59,y,5.6),.045,"Steel",6)
        rod((s*.41,-6.4,1.49),(s*.41,-6.4,5.6),.055,"Graphite")
        rod((s*1.58,-2.22,.93),(s*1.58,.12,.93),.19,"Steel",10)
    for j in range(12):
        box((0,-6.41,1.58+j*.36),(.86,.11,.069),"Steel")
    box((0,-1.831,5.01),(.68,8.34,.095),"Trim")
    part("FuelTanker")
    save("vehicles/fuel_tanker")

car(False)
car(True)
tanker()

def lamp():
    begin()
    for z,top,r in [(0,.29,.46),(.29,.45,.34),(.45,1.36,.231),(1.36,8.19,.133)]:
        rod((0,0,z),(0,0,top),r,"Graphite",12)
    for z in [.53,1.25,7.95]:
        rod((0,0,z),(0,0,z+.079),.247 if z<2 else .16,"Bronze")
    pts=[(0,0,8.14),(.11,0,8.61),(.36,0,9),(1.03,0,9.34),(1.89,0,9.48),(3.04,0,9.51)]
    for a,b in zip(pts,pts[1:]):
        rod(a,b,.129,"Graphite")
    rod((0,0,7.74),(1.71,0,9.45),.057,"Steel")
    ball((3.18,0,9.492),(1.06,.415,.21),"Graphite")
    ball((3.18,0,9.382),(.89,.326,.138),"Light")
    for z in [4.41,7]:
        rod((0,0,z),(-1.15,0,z),.044,"Graphite")
    box((-.659,0,5.71),(.91,.039,2.49),"Petrol")
    for z in [4.78,4.96,5.14]:
        box((-.665,0,z),(.85,.05,.061),"Latte")
    loop((-.65,0,6.15),(.296,.296),.053,"Light",(pi/2,0,0))
    part("Lamp")
    save("street/lamp")
    begin()
    for z,h,r,k in [(0,.14,.451,"Graphite"),(.14,1.16,.302,"Red"),(1.16,1.284,.41,"Red"),
                    (1.284,1.369,.35,"White"),(1.55,1.691,.135,"Steel")]:
        rod((0,0,z),(0,0,h),r,k,12)
    ball((0,0,1.32),(.35,.35,.292),"Red",14,7)
    for s in [-1,1]:
        rod((s*.23,0,.827),(s*.57,0,.827),.193,"Red")
        rod((s*.54,0,.827),(s*.66,0,.827),.215,"Steel",8)
    part("Hydrant")
    save("street/hydrant")

def frontage(w,style):
    begin()
    brand=["Graphite","Petrol","Ember"][style]
    bays=round(w/2.55)
    for face in range(4):
        a=face*pi/2
        def at(x,d,z):
            return (x*cos(a)-(w/2+d)*sin(a),x*sin(a)+(w/2+d)*cos(a),z)
        def panel(x,d,z,sx,sd,sz,k,tilt=0):
            box(at(x,d,z),(sx,sd,sz),k,(tilt,0,a))
        # Glazed double-height arcade, recessed entry and suspended awning.
        panel(0,.035,2.72,w,.091,4.94,"DarkGlass")
        panel(0,.02,7.91,w,.12,3.04,"Glass")
        panel(0,.11,.516,w,.35,.509,"Cement")
        panel(0,.13,5.78,w,.48,1.41,brand)
        panel(0,.31,6.52,w,.27,.095,"Bronze")
        panel(0,.31,5.08,w,.25,.101,"Bronze")
        for z in [3.65,4.92,7.42,9.875]:
            panel(0,.141,z,w,.154,.104,"Graphite")
        for j in range(bays+1):
            x=(j/bays-.5)*w
            panel(x,.14,2.91,.113,.225,4.77,"Graphite")
            panel(x,.16,7.942,.117,.157,2.89,"Graphite")
            if j%3==0:
                panel(x,.187,2.64,.298,.344,4.85,"Bronze" if not style else "Cement")
            if not style:
                panel(x,1.381,4.828,.142,2.671,.162,"Graphite")
                if j%2==0:
                    rod(at(x,.179,6.733),at(x,2.612,4.82),.048,"Steel",6)
            if j<bays:
                mid=x+w/(2*bays)
                panel(mid,.21,4.665,1.336,.113,.078,"Light")
                if abs(mid)>2.6:
                    # Thin sill, kick plate and a glazed transom. The shop fittings
                    # sit *behind* the glass in shop_window.gdshaderinc.
                    panel(mid,.195,.793,w/bays-.05,.249,.075,"Bronze")
                    panel(mid,.167,.956,w/bays-.15,.076,.245,"Graphite")
                    panel(mid,.151,3.776,w/bays-.08,.194,.041,"Chrome")
                    if j%2==0:
                        panel(mid,.22,4.41,.044,.148,.817,"Graphite")
                        panel(mid,.302,4.102,.461,.301,.087,"Light")
                if style:
                    panel(mid,1.081,4.63,w/bays,2.14,.128,brand,-.296)
                    panel(mid,2.1,4.162,w/bays,.15,.32,brand)
                    panel(mid,2.196,4.09,w/bays,.033,.063,"Latte")
        if not style:
            panel(0,1.361,4.795,w,2.609,.099,"Glass")
            panel(0,2.685,4.781,w,.148,.235,"Graphite")
        for s in [-1,1]:
            panel(s*.869,.354,2,1.664,.212,3.42,"Glass")
            for x in [.041,1.709]:
                panel(s*x,.506,2,.083,.139,3.56,"Bronze")
            panel(s*.21,.579,1.95,.073,.142,1.33,"Chrome")
            panel(s*2.04,.391,2,.082,.24,3.52,"Light")
            panel(s*(w/2-.47),.23,5.55,.833,.51,10.586,"Graphite" if not style else "Stone")
            panel(s*(w/2-.47),.501,5.55,.121,.043,10.56,"Bronze")
            # Raised planting troughs by the entrance.
            panel(s*3.64,1.16,.658,2.14,.928,.786,"Cement")
            panel(s*3.64,1.16,1.04,2.21,.99,.086,"Stone")
            panel(s*3.64,1.16,1.083,2.08,.87,.028,"Core")
            for i in [-1,1]:
                panel(s*3.64+i*.878,1.16,.304,.28,.83,.118,"Iron")
            panel(s*3.64,1.63,.882,2.096,.028,.046,"Bronze")
    part("Arcade")
    save("street/front_%d"%w)

def bench(x,y,z):
    for s in [-1,1]:
        box((x+s*1.03,y,z+.304),(.11,.61,.516),"Graphite")
        rod((x+s*1.03,y-.31,z+.34),(x+s*1.03,y-.433,z+1.275),.053,"Graphite")
    for j in range(4):
        box((x,y-.28+j*.17,z+.594),(2.53,.146,.088),"Latte")
        box((x,y-.372-j*.021,z+.786+j*.14),(2.53,.074,.121),"Latte",(.14,0,0))

def furnishings():
    begin()
    for x in [-3.3,-1.1,1.1,3.3]:
        box((x,-.827,1.974),(.133,.178,3.984),"Graphite")
    for j in range(4):
        box((0,-.835,1.105+j*.251),(6.72,.073,.068),"Steel")
    box((0,0,4.044),(7.54,2.754,.257),"Graphite")
    box((0,1.36,4.109),(7.5,.11,.142),"Petrol")
    box((0,1.31,3.907),(7.32,.06,.048),"Light")
    for s in [-1,1]:
        box((s*3.33,0,2.487),(.128,1.817,2.85),"Graphite")
        box((s*3.333,0,2.49),(.152,1.663,2.678),"Petrol")
        for j in range(6):
            box((s*3.334,.021,1.62+j*.214),(.164,1.27 if j%2 else .814,.058),"White")
        box((s*3.331,.02,3.285),(.167,1.011,.621),"Latte")
        bench(s*1.49,-.08,.032)
    part("Shelter")
    save("street/shelter")
    begin()
    for x in [-2,1.75]:
        rod((x,0,.02),(x,0,1.032),.079,"Graphite")
        rod((x,0,.014),(x,0,.117),.433,"Graphite")
        rod((x,0,1.02),(x,0,1.12),.768,"Latte",18)
        for i in range(3):
            a=tau*i/3
            at=(x+1.121*cos(a),1.121*sin(a))
            for s in [-1,1]:
                rod((*at,.61),(at[0]+s*.258,at[1],0),.039,"Iron")
            rod((*at,.548),(*at,.643),.344,"Petrol")
        rod((x,0,.4),(x,0,3.387),.043,"Graphite")
        for j in range(12):
            a,b=j*tau/12,(j+1)*tau/12
            p=(1.749*cos(a),1.749*sin(a))
            q=(1.749*cos(b),1.749*sin(b))
            geom((x,0,0),[(0,0,3.412),(*p,2.763),(*q,2.763),(*p,2.617),(*q,2.617)],
                 [(0,1,2),(2,1,0),(1,3,4,2)],"Ember" if j%2 else "Stone")
    part("Terrace")
    save("street/terrace")

lamp()
furnishings()
for idx,width in enumerate([36,24,18]):
    frontage(width,idx)


from mathutils.geometry import tessellate_polygon

def broken_slabs(w,h,stories,skin):
    begin()
    r=w*.494
    rise=(h-12)/4
    def edge(u):
        j=int(u)%4
        t=(u-int(u))*2-1
        return V([(t*r,-r),(r,t*r),(-t*r,r),(-r,-t*r)][j])
    for level in range(4):
        z0=12+level*rise
        count=round((level+1)*stories/4)-round(level*stories/4)
        dh=rise/count
        center=V((r*random.uniform(-.15,.15),r*random.uniform(-.15,.15)))
        hits=[level+.26,level+1.58,level+2.87,level+4.26]
        seams=[]
        for x in hits[:3]:
            d=edge(x)-center
            normal=V((-d.y,d.x)).normalized()
            seams.append([center+d*(j/10)+normal*(random.uniform(-1,1)*w*.034 if j%10 else 0)
                          for j in range(11)])
        for section in range(3):
            a,b=hits[section:section+2]
            facade=[edge(a)]+[edge(j) for j in range(int(a)+1,int(b)+1)]+[edge(b)]
            c=sum(facade,center.copy())/(len(facade)+1)
            fracture=seams[section]+facade[1:-1]+list(reversed(seams[(section+1)%3][1:]))
            for storey in range(count):
                z=z0+storey*dh
                # Matched torn edges reveal concrete aggregate and broken bars.
                outline=[pt.lerp(c,.014) for pt in fracture]
                n=len(outline)
                thickness=min(.47,dh*.21)
                v=[(*pt,dz) for dz in [0,thickness] for pt in outline]
                f=tessellate_polygon([[V((*p,0)) for p in outline]])
                geom((0,0,z),v,[tuple(i+n for i in tri) for tri in f]+[tri[::-1] for tri in f],"Cement")
                geom((0,0,z),v,[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],"Core")
                for side in [section,(section+1)%3]:
                    for pt in seams[side][2::3]:
                        out=(pt-c).normalized()
                        end=pt+out*random.uniform(.55,1.83)
                        rod((*pt.lerp(c,.11),z+.16),(*end,z+random.uniform(-.58,.73)),.055,"Rebar",5)
                for p,q in zip(facade,facade[1:]):
                    L=(q-p).length
                    cols=max(1,round(L/3.1))
                    angle=math.atan2(q.y-p.y,q.x-p.x)
                    for j in range(cols):
                        corner=p.lerp(q,j/cols)*.975
                        pt=p.lerp(q,(j+.5)/cols)*.985
                        box((*corner,z+dh*.5),(.37,.48,dh),"Iron" if stories==35 else "Core",(0,0,angle))
                        if random.random()<.58:
                            depth=random.uniform(.23,1)*dh
                            # Irregular upper edges where cladding has torn from the piers.
                            half=(L/cols-.17)/2
                            lip=[(-half,0),(half,0),(half,depth),(.39*half,.9*depth),
                                 (.14*half,.63*depth),(-.35*half,.82*depth),(-half,.94*depth)]
                            v=[(x,d,hz) for d in [-.109,.109] for x,hz in lip]
                            n=len(lip)
                            front=tessellate_polygon([[V((x,0,hz)) for x,hz in lip]])
                            sides=[(k,k+n,(k+1)%n+n,(k+1)%n) for k in range(n)]
                            geom((*pt,z),v,front+[tuple(i+n for i in tri[::-1]) for tri in front]+sides,skin,(0,0,angle))
                        elif random.random()<.58:
                            box((*pt,z+dh-.29),(L/cols,.25,.29),"Steel",(0,0,angle))
                box((*c,z+dh/2),(.82,.82,dh),"Core")
                if random.random()<.78:
                    box((*c,z+.89),(2.25,.29,1.67),"Stone",(0,0,random.random()*pi))
            part("Fracture_%02d"%(3*level+section),(*c,z0+rise/2))
    save("buildings/fracture_%d"%w)
random.seed(731)
for spec in [(36,135,35,"DarkGlass"),(24,46,12,"Brick"),(18,24,5,"Glass")]:
    broken_slabs(*spec)

