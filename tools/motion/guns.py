# First person animation for every gun, on the same engine as the approved AK-47 (anim.py)
import math
from mathutils import Matrix, Vector as V
from anim import Spring,pchip,rot
FPS=60;T=Matrix.Translation
X=lambda d:Matrix.Rotation(math.radians(d),4,'X');Y=lambda d:Matrix.Rotation(math.radians(d),4,'Y')
def around(p,m): return T(p)@m@T(-V(p))
class R:
    """a reload being written down: tracks of (time, value)"""
    def __init__(s,g):
        s.g=g;s.pos=[(0,(0,0,0))];s.rot=[(0,(0,0,0))];s.L=[(0,'g',g.left)];s.R=[(0,'g',g.grip)];s.le=[(0,LE)];s.re=[(0,getattr(g,'RE',RE))];s.hits=[];s.p={};s.props=[];s.len=0
    def gun(s,*k):
        for t,p,r in k: s.pos.append((t,p));s.rot.append((t,r))
    def end(s,t):
        s.pos+=[(t-.42,(-.01,.02,-.03)),(t,(0,0,0))];s.rot+=[(t-.42,(-2,-1,2)),(t,(0,0,0))];s.len=t
        s.le.append((t-.45,LE));s.re.append((t-.45,getattr(s.g,'RE',RE)));return s
LE,RE=(-1.15,-.9,-2.0),(1.15,-1.1,-1.75)
class Gun:
    def __init__(s,name,kind,grip,left,**k):
        s.name=name;s.kind=kind;s.grip=V(grip);s.left=V(left);s.long=True;s.hip=V((.76,2.08,-.80));s.hipr=(1,1.5,-1.5);s.kick=1;s.shots=4;s.gap=.13;s.auto=True;s.rack=None;s.__dict__.update(k)
AWAY=V((-1.0,-.9,-2.7)) # at the belt, out of sight (gun space)
def add(v,*d): return V(v)+V(d)
# ---- magazines
def rifle(g):
    r=R(g);m=V(g.mag);lo=add(m,-.03,.02,-(g.magh*.62)) # the hand holds the lower half
    k=g.slow; q=lambda t:t*k
    ax=V(g.axis) # the way the magazine slides out
    r.gun((q(.10),(.01,-.03,-.05),(-2,1,3)),(q(.34),(-.16,-.10,.20),(15,7,27)),(q(.50),(-.18,-.08,.16),(12,5,23)),(q(.80),(-.15,-.10,.22),(17,8,30)),(q(1.06),(-.17,-.09,.18),(14,6,26)),(q(1.28),(-.17,-.07,.21),(16,7,28)))
    if m.y<0:
        for i in range(len(r.pos)):
            t0,p0=r.pos[i]
            if .3<t0<2: r.pos[i]=(t0,(p0[0]-.20,p0[1]+.60,p0[2]+.24));r.rot[i]=(t0,tuple(a+b for a,b in zip(r.rot[i][1],(3,20,12))))
    r.p['mag']=dict(piv=m,pos=[(0,(0,0,0)),(q(.38),(0,0,0)),(q(.46),ax*.12),(q(.56),ax*.62+V((-.06,0,0))),(q(.72),ax*1.6+V((-.6,-.2,0))),(q(.85),AWAY),(q(.93),AWAY+V((.1,.1,.1))),(q(1.08),ax*1.0+V((-.28,-.03,0))),(q(1.17),ax*.42+V((-.03,0,0))),(q(1.23),ax*.30),(q(1.29),(0,0,0)),(99,(0,0,0))],
       rot=[(0,(0,0)),(q(.46),(0,0)),(q(.60),(-10,9)),(q(.85),(-18,34)),(q(.93),(-12,-14)),(q(1.10),(-9,-8)),(q(1.19),(0,0)),(99,(0,0))])
    r.hits+=[(q(.39),(0,0,.25),(14,0,-12)),(q(.46),(0,0,-.55),(-45,0,18)),(q(1.18),(0,0,.4),(18,0,-12)),(q(1.29),(0,0,1.8),(100,-20,-55))]
    r.L+=[(q(.09),'g',add(g.left,-.05,-.02,-.06)),(q(.22),'g',(g.left+lo)/2+V((-.24,0,-.28))),(q(.36),'mag',lo),(q(1.34),'mag',lo)]
    r.le+=[(q(.38),(-1.35,.1,-2.35)),(q(.86),(-1.5,-.2,-2.6)),(q(1.2),(-1.3,.2,-2.4))]
    t=q(1.34)
    if g.rack=='side' or g.rack=='rear':
        h=V(g.handle);side=g.rack=='side';hd=add(h,.10,-.10,-.17) if side else add(h,.10,-.20,-.06)
        r.L+=[(t+.14,'g',(g.left+lo)/2+V((-.2,0,-.25))),(t+.30,'g',g.left+V((0,0,-.03))),(t+.38,'g',g.left)]
        a=t+.32
        tilt=(-.20,-.02,.16),(11,15,-19)
        if not side: tilt=(-.30,.58,.10),(7,9,-4)
        else: tilt=(-.24,.26,.16),(11,15,-19)
        r.gun((a,*tilt),(a+.17,(tilt[0][0]-.01,tilt[0][1]-.12,tilt[0][2]-.03),(tilt[1][0]+4,tilt[1][1]+2,tilt[1][2]-5)),(a+.29,(tilt[0][0],tilt[0][1]+.02,tilt[0][2]-.03),(tilt[1][0]-3,tilt[1][1],tilt[1][2])))
        r.R+=[(t+.02,'g',g.grip),(t+.10,'g',add(g.grip,.14,-.03,.02)),(t+.21,'g',(g.grip+hd)/2+V((.42 if side else .34,-.12,.02))),(a,'slide',hd),(a+.19,'slide',hd),(a+.27,'g',add(hd,.13,-.42,.03)),(a+.38,'g',(g.grip+hd)/2+V((.22,-.2,0))),(a+.50,'g',g.grip)]
        r.re+=[(t,RE),(a,(1.30,-.45,-2.9)),(a+.2,(1.30,-.6,-2.9))]
        r.p['slide']=dict(pos=[(0,(0,0,0)),(a+.03,(0,0,0)),(a+.15,(0,-.36,0)),(a+.19,(0,-.36,0)),(a+.225,(0,0,0)),(99,(0,0,0))])
        r.hits+=[(a+.15,(0,-.7,0),(30,0,-25)),(a+.225,(0,1.5,-.2),(-95,10,50))]
        return r.end(a+1.02)
    # no handle: the free hand slaps the catch, then goes home
    h=V(g.handle);over=h.z>.45
    a=t+.24
    r.L+=[(t+.10,'g',(lo+h)/2+V((-.62,0,.0))),(a-.07,'g',add(h,-.34,0,.10) if not over else add(h,-.30,-.1,.42)),(a,'g',add(h,-.10,0,0) if not over else add(h,-.05,0,.10)),(a+.05,'g',add(h,-.11,0,-.02) if not over else add(h,-.06,0,.10)),(a+.20,'g',(h+g.left)/2+V((-.52,0,-.12))),(a+.40,'g',g.left+V((0,0,-.03))),(a+.48,'g',g.left)]
    r.le+=[(a,(-1.5,.3,-1.7)),(a+.1,(-1.5,.3,-1.8))]
    r.gun((a-.08,(-.12,-.06,.16),(10,4,15)),(a+.10,(-.08,-.02,.12),(7,2,9)))
    r.hits+=[(a,(.9,0,-.2) if not over else (0,0,-1.5),(-12,-45,60) if not over else (-85,0,20))]
    return r.end(a+.88)
def pistol(g):
    r=R(g);m=V(g.mag);ax=V(g.axis);lo=m+ax*.32
    uzi=g.name=='switchback'
    if uzi: lo=m+ax*.6
    r.gun((.09,(0,-.04,-.03),(-3,0,3)),(.27,(-.12,-.02,.42),(25,16,30)),(.44,(-.14,-.01,.38),(22,14,27)),(.70,(-.11,-.04,.43),(27,17,33)),(.96,(-.13,-.02,.40),(23,15,30)))
    # the empty one drops out by itself, the free hand is already on its way to the next
    drop=[(.20,(0,0,0)),(.27,ax*.35),(.34,ax*1.1),(.42,ax*2.4+V((0,0,-.4))),(.50,ax*4)] if not uzi else [(.30,(0,0,0)),(.38,ax*.5),(.48,ax*1.2+V((-.3,0,0))),(.62,AWAY)]
    r.p['mag']=dict(piv=m,pos=[(0,(0,0,0)),*drop,(.66,AWAY),(.72,AWAY),(.86,ax*1.15+V((-.22,0,0))),(.95,ax*.62+V((-.02,0,0))),(1.0,ax*.5),(1.07,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(.27,(0,0)),(.45,(-14,10)),(.70,(-10,-20)),(.88,(-7,-9)),(.97,(0,0)),(99,(0,0))])
    if uzi: r.L+=[(.12,'g',g.left+V((-.18,-.1,-.15))),(.28,'mag',lo),(1.10,'mag',lo)]
    else: r.L+=[(.10,'g',g.left+V((-.16,0,-.12))),(.30,'g',AWAY+V((.2,.3,.5))),(.60,'g',AWAY+ax*.32+m),(.70,'mag',lo),(1.10,'mag',lo)]
    r.hits+=[(.20,(0,0,.3),(10,0,-8)),(.96,(0,0,.4),(14,0,-8)),(1.07,(0,0,1.7),(95,-12,-40))]
    r.le+=[(.35,(-1.35,-.2,-2.4)),(.95,(-1.2,.2,-2.7)),(1.35,(-1.45,.25,-2.8))]
    h=V(g.handle);hd=add(h,-.30,-.02,-.05) if g.name!='switchback' else add(h,-.20,0,.12)
    a=1.34
    r.L+=[(1.18,'g',m+ax*.5+V((-.40,.05,0))),(1.27,'g',add(hd,-.32,.12,-.02)),(a,'slide',hd),(a+.17,'slide',hd),(a+.25,'g',add(hd,-.16,-.40,.05)),(a+.40,'g',g.left+V((-.26,-.05,.02))),(a+.50,'g',g.left)]
    fw=.10 if uzi else .50
    r.gun((1.30,(.04,fw,.20),(10,16,14)),(a+.13,(.04,fw-.10,.19),(13,17,12)),(a+.24,(.03,fw+.04,.17),(5,13,10)))
    lock=0 if uzi else -.28 # an empty pistol's slide stands open
    r.p['slide']=dict(pos=[(0,(0,lock,0)),(a+.02,(0,lock,0)),(a+.13,(0,-.36,0)),(a+.17,(0,-.36,0)),(a+.205,(0,0,0)),(99,(0,0,0))])
    r.hits+=[(a+.13,(0,-.5,0),(26,0,-16)),(a+.205,(0,1.4,-.1),(-85,8,36))]
    return r.end(a+.95)
# ---- shells pushed in one by one. The middle part repeats for each shell
def shells(g,n=3):
    r=R(g);port=V(g.port);over=(-.42,.50,.50),(19,24,30)
    r.gun((.10,(.01,-.03,-.05),(-2,1,4)),(.36,*over))
    r.L+=[(.10,'g',add(g.left,-.06,-.04,-.10)),(.30,'g',AWAY+V((.15,.5,.6)))]
    r.le+=[(.4,(-1.2,.2,-2.7)),(.6+.46*n,(-1.2,.2,-2.6))];r.re+=[(.34,(.95,-.55,-2.8)),(.46+.46*n,(.95,-.55,-2.8)),(.86+.46*n,RE)]
    s=.46;t=.36
    for i in range(n):
        a=t+i*s
        r.L+=[(a+.08,'g',AWAY+V((.3,.55,.7))),(a+.24,'g',port+V((-.30,-.34,-.40))),(a+.32,'g',port+V((-.07,-.26,-.20))),(a+.41,'g',port+V((-.03,.08,-.17)))]
        r.gun((a+.24,(over[0][0],over[0][1],over[0][2]+.02),over[1]),(a+.41,(over[0][0]-.01,over[0][1]+.04,over[0][2]+.06),(over[1][0]+2,over[1][1],over[1][2]+3)))
        r.props.append(('shell',[(a+.05,a+.41,'hand',V((.03,.28,.12)))]))
        r.hits+=[(a+.33,(0,0,.3),(10,0,-8)),(a+.41,(0,.4,.7),(34,0,-22))]
    a=t+n*s
    if g.kind=='lever':
        r.L+=[(a+.10,'g',port+V((-.30,.2,-.42))),(a+.30,'g',g.left)]
        r.gun((a+.26,(-.05,-.02,.08),(8,4,2)))
        b=a+.30;swing(r,b)
        r.gun((b+.14,(-.04,-.08,.12),(13,5,-8)),(b+.34,(-.02,.01,.04),(3,2,-2)))
        return r.end(b+1.0)
    r.L+=[(a+.10,'g',port+V((-.30,.25,-.42))),(a+.30,'pump',g.left),(a+.62,'pump',g.left)]
    r.gun((a+.28,(-.04,-.02,.10),(7,4,-4)))
    b=a+.32
    r.p['pump']=dict(pos=[(0,(0,0,0)),(b,(0,0,0)),(b+.11,(0,-.42,0)),(b+.145,(0,-.42,0)),(b+.24,(0,0,0)),(99,(0,0,0))])
    r.gun((b+.12,(-.02,-.14,.10),(12,4,-10)),(b+.25,(-.02,.03,.05),(3,2,-3)))
    r.hits+=[(b+.11,(0,-.8,0),(36,0,-20)),(b+.24,(0,1.4,0),(-70,6,34))]
    return r.end(b+.92)
def swing(r,b):
    """the lever goes down and forward and comes back, with the hand on it"""
    r.p['lever']=dict(piv=V(r.g.leverpiv),pos=[(0,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(b,(0,0)),(b+.13,(52,0)),(b+.17,(52,0)),(b+.29,(0,0)),(99,(0,0))])
    w=r.g.grip+V((0,.06,-.16))
    r.R+=[(max(r.R[-1][0]+.01,b-.10),'g',r.g.grip),(b,'lever',w),(b+.30,'lever',w),(b+.40,'g',r.g.grip)]
    r.hits+=[(b+.13,(0,-.3,-.3),(30,0,-16)),(b+.29,(0,.7,.6),(-60,5,26))]
def boltmove(r,a,close=False):
    pass
KNOB=V((.40,-.58,.08));BAX=V((0,-.3,.24))
def bolt(g):
    r=R(g);kn=add(KNOB,.10,-.06,-.10)
    # open
    r.gun((.12,(-.04,.12,.05),(4,3,-8)),(.30,(-.20,.50,.12),(8,10,-19)),(.46,(-.26,.68,.12),(9,12,-22)))
    r.R+=[(.02,'g',g.grip),(.14,'g',(g.grip+kn)/2+V((.24,-.05,.02))),(.25,'bolt',kn),(.50,'bolt',kn)]
    r.re+=[(.25,(1.15,-.5,-2.9)),(.55,(1.15,-.6,-2.9))]
    bp=[(0,(0,0,0)),(.36,(0,0,0)),(.47,(0,-.52,0))];br=[(0,(0,0)),(.26,(0,0)),(.35,(0,-58))]
    r.hits+=[(.35,(0,0,.3),(12,0,-22)),(.47,(0,-.8,0),(34,0,-14))]
    if g.mag:
        m=V(g.mag);ax=V((0,.03,-1));lo=add(m,-.02,0,-.34)
        up=(-.24,-.04,.24),(15,9,22)
        r.R+=[(.60,'g',(g.grip+kn)/2+V((.22,-.2,0))),(.72,'g',g.grip)]
        r.re+=[(.75,RE)]
        r.L+=[(.42,'g',g.left),(.54,'g',(g.left+lo)/2+V((-.24,0,-.22))),(.68,'mag',lo),(1.58,'mag',lo),(1.72,'g',(g.left+lo)/2+V((-.24,0,-.22))),(1.88,'g',g.left)]
        r.le+=[(.4,LE),(.7,(-1.35,.1,-2.35)),(1.15,(-1.5,-.2,-2.6)),(1.5,(-1.3,.2,-2.4))]
        r.gun((.72,*up),(.86,(-.24,-.03,.20),(12,8,18)),(1.12,(-.22,-.05,.25),(16,10,25)),(1.40,(-.24,-.04,.22),(14,9,21)),(1.54,(-.24,-.03,.25),(16,9,23)))
        r.p['mag']=dict(piv=m,pos=[(0,(0,0,0)),(.72,(0,0,0)),(.80,ax*.12),(.90,ax*.55),(1.05,ax*1.5+V((-.6,-.2,0))),(1.17,AWAY),(1.24,AWAY),(1.38,ax*.9+V((-.25,0,0))),(1.46,ax*.36+V((-.03,0,0))),(1.50,ax*.26),(1.56,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(.80,(0,0)),(.95,(-9,8)),(1.17,(-14,30)),(1.24,(-9,-12)),(1.40,(-6,-6)),(1.48,(0,0)),(99,(0,0))])
        r.hits+=[(.72,(0,0,.2),(12,0,-10)),(.80,(0,0,-.5),(-38,0,14)),(1.47,(0,0,.4),(14,0,-10)),(1.56,(0,0,1.7),(92,-14,-46))]
        c=1.86
    else:
        # rounds thumbed in from above, through the open bolt
        port=V((0,.02,.34));n=3;t=.62;s=.42
        r.R+=[(.58,'g',add(kn,.08,-.7,.02))]
        r.gun((.70,(-.22,.40,.02),(3,11,-16)))
        for i in range(n):
            a=t+i*s
            r.R+=[(a+.08,'g',V((1.0,-.95,-1.3))),(a+.22,'g',port+V((.40,-.42,.26))),(a+.29,'g',port+V((.10,-.24,.19))),(a+.36,'g',port+V((.06,-.12,.02)))]
            r.props.append(('round',[(a+.04,a+.36,'rhand',V((-.03,.26,.10)))]))
            r.gun((a+.24,(-.22,.40,.02),(3,11,-16)),(a+.36,(-.22,.41,-.03),(0,11,-15)))
            r.hits+=[(a+.36,(0,0,-1.1),(-52,0,12))]
        r.re+=[(t+.1,(2.5,.1,-2.0)),(t+n*s,(2.4,0,-2.0))]
        c=t+n*s+.06
    # close
    r.gun((c+.05,(-.26,.66,.12),(9,10,-18)),(c+.30,(-.16,.46,.08),(3,8,-13)))
    if g.mag: r.R+=[(c-.12,'g',g.grip),(c-.02,'g',(g.grip+kn)/2+V((.26,-.3,.04)))]
    else: r.R+=[(c-.02,'g',V((.55,-1.05,.35)))]
    r.R+=[(c+.09,'bolt',kn),(c+.34,'bolt',kn),(c+.44,'g',(g.grip+kn)/2+V((.22,-.08,0))),(c+.54,'g',g.grip)]
    r.re+=[(c+.08,(1.15,-.6,-2.9)),(c+.34,(1.15,-.5,-2.9))]
    r.p['bolt']=dict(piv=BAX,pos=bp+[(c+.11,(0,-.52,0)),(c+.21,(0,0,0)),(99,(0,0,0))],rot=br+[(c+.22,(0,-58)),(c+.30,(0,0)),(99,(0,0))])
    r.hits+=[(c+.21,(0,1.2,0),(-60,5,16)),(c+.30,(0,0,-.5),(-20,0,30))]
    return r.end(c+1.05)
def revolver(g):
    r=R(g);d=V((0,.12,.10));hinge=V((-.10,.12,-.10));op=lambda n:Y(-82*n)
    r.gun((.10,(0,-.03,-.03),(-3,0,4)),(.26,(-.10,-.08,.20),(12,16,-20)),(.44,(-.14,-.16,.34),(52,16,-10)),(.58,(-.14,-.16,.32),(48,15,-10)),(.82,(-.04,.36,.22),(-8,20,-6)),(1.14,(-.03,.40,.20),(-10,21,-7)),(1.30,(-.04,.30,.20),(-6,16,-2)))
    r.p['drum']=dict(piv=hinge,pos=[(0,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(.20,(0,0)),(.31,(0,-86)),(.36,(0,-80)),(1.40,(0,-80)),(1.49,(0,0)),(99,(0,0))])
    side=add(d,-.36,0,-.06)
    back=around(hinge,Y(-80))@d # where the open drum's middle is
    r.L+=[(.08,'g',g.left+V((-.08,.1,.05))),(.20,'g',side),(.31,'g',back+V((-.34,.05,-.02))),(.42,'g',back+V((-.40,.10,.05))),(.48,'g',back+V((-.30,.38,.02))),(.55,'g',back+V((-.26,.24,.02))),(.76,'g',AWAY+V((.2,.2,.4))),(.86,'g',AWAY+V((.2,.2,.5))),(1.02,'g',back+V((-.14,-.85,.12))),(1.12,'g',back+V((-.05,-.62,-.03))),(1.19,'g',back+V((-.03,-.47,0))),(1.24,'g',back+V((-.03,-.50,0))),(1.38,'g',back+V((-.42,-.1,.02))),(1.49,'g',side),(1.55,'g',side),(1.72,'g',g.left+V((-.14,.05,.02))),(1.80,'g',g.left)]
    r.le+=[(.45,(-1.35,.2,-2.6)),(.85,(-1.2,.1,-2.9)),(1.2,(-1.0,.2,-2.9)),(1.5,(-1.3,.2,-2.6))]
    for i in range(6):
        a=i*math.pi/3;r.props.append(('case',[(.50+.012*i,.95,'drop',(back+V((.11*math.cos(a),-.24,.11*math.sin(a))),V((-.25+.13*i,-1.1-.12*(i%3),.1))))]))
    r.props.append(('loader',[(.80,1.22,'hand',V((.03,.32,.0))),(1.22,1.7,'drop',(back+V((0,-.34,0)),V((-.5,-.8,.4))))]))
    r.hits+=[(.31,(-.5,0,0),(0,20,50)),(.48,(0,-.5,-.6),(50,0,0)),(1.19,(0,1.0,-.2),(-60,0,0)),(1.49,(.6,0,.5),(20,-40,-85))]
    return r.end(2.30)
def breaks(g):
    r=R(g);h=V((0,.35,-.05))
    r.gun((.10,(0,-.02,-.04),(-2,1,3)),(.26,(-.14,-.10,.20),(20,12,16)),(.38,(-.18,-.12,.16),(24,13,14)),(.56,(-.18,-.12,.18),(22,12,16)),(.98,(-.18,-.12,.17),(23,12,16)),(1.18,(-.18,-.09,.15),(20,12,15)),(1.40,(-.12,-.06,.12),(10,8,6)))
    r.p['barrel']=dict(piv=h,pos=[(0,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(.22,(0,0)),(.35,(-41,0)),(.41,(-37,0)),(.46,(-38,0)),(1.30,(-38,0)),(1.41,(0,0)),(99,(0,0))])
    op=around(h,X(-38));br=op@V((0,.36,.15)) # the open end of the barrels
    r.L+=[(.14,'barrel',g.left),(.40,'barrel',g.left),(.56,'g',AWAY+V((.2,.5,.7))),(.72,'g',AWAY+V((.2,.4,.6))),(.90,'g',br+V((-.16,-.72,.42))),(1.02,'g',br+V((-.05,-.42,.22))),(1.11,'g',br+V((-.05,-.24,.10))),(1.20,'g',br+V((-.34,-.12,.02))),(1.30,'barrel',g.left+V((-.05,0,-.06))),(1.44,'barrel',g.left),(1.6,'g',g.left)]
    r.le+=[(.6,(-1.4,-.2,-2.6)),(1.05,(-1.5,.2,-2.7)),(1.35,(-1.3,-.2,-2.5))]
    for sx in(-.13,.13):
        r.props.append(('shell',[(.36,.90,'drop',(br+V((sx,-.12,.10)),V((sx*3,-2.6,3.0)))),]))
        r.props.append(('shell',[(.62,1.12,'hand',V((sx*.8+.03,.30,.02)))]))
    r.hits+=[(.23,(0,0,.4),(18,0,-10)),(.36,(0,-.2,-.9),(-70,0,18)),(1.11,(0,.8,-.4),(-36,0,8)),(1.41,(0,0,1.8),(120,-8,-50))]
    return r.end(2.08)
def launcher(g):
    r=R(g);hinge=V((-.50,.6,-.36));back=around(hinge,Y(-78))
    up=(-.12,.62,.06),(16,20,-10);low=(-.14,.70,.02),(5,22,-12)
    r.gun((.12,(0,-.03,-.06),(-3,1,3)),(.36,*up),(.62,(-.12,.60,.10),(28,20,-8)),(.86,*low))
    r.p['drum']=dict(piv=hinge,pos=[(0,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(.34,(0,0)),(.52,(0,-84)),(.60,(0,-76)),(.66,(0,-78)),(3.02,(0,-78)),(3.18,(0,0)),(99,(0,0))])
    g0=V((-.62,.6,-.05));swung=back@V((0,.6,0))
    r.L+=[(.12,'g',g.left+V((-.12,-.1,.05))),(.30,'g',g0),(.52,'g',swung+V((-.55,0,.05))),(.72,'g',AWAY+V((0,.6,.6)))]
    r.le+=[(.4,(-1.6,0,-2.2)),(.9,(-1.5,-.3,-2.7)),(3.0,(-1.5,-.2,-2.6))]
    t=.86;s=.35
    P6=[(0,.29),(-.25,.14),(-.25,-.14),(0,-.29),(.25,-.14),(.25,.14)]
    for i in range(6):
        a=t+i*s;x,z=P6[i];seat=back@V((x,.6,z))
        r.L+=[(a+.05,'g',AWAY+V((0,.6,.6))),(a+.19,'g',seat+V((-.10,-1.25,.02))),(a+.31,'g',seat+V((-.02,-.62,0)))]
        r.gun((a+.20,low[0],low[1]),(a+.31,(low[0][0],low[0][1]+.05,low[0][2]),(4,24,-12)))
        r.hits+=[(a+.30,(0,.9,.1),(-26,0,10))]
        r.p[f'round{i+1}']=dict(drum=True,out=(.60+.02*i,a+.02),from_hand=(a+.02,a+.31),seat=V((0,.62,0)),rest=V((x,.6,z)))
    r.L+=[(3.02,'g',swung+V((-.55,0,.05))),(3.18,'g',g0),(3.24,'g',g0),(3.42,'g',g.left+V((-.16,-.05,.05))),(3.52,'g',g.left)]
    r.gun((3.0,(-.14,.66,.04),(8,20,-14)),(3.24,(-.06,.40,.06),(8,8,8)))
    r.hits+=[(.52,(-.7,0,0),(0,30,60)),(3.18,(1.0,0,.6),(20,-50,-100))]
    return r.end(4.05)
P=dict(long=False,hip=V((.60,2.45,-.68)),hipr=(1,2,-1))
PAX=V((0,-.33,-.94));SG=(-.06,-.18,-.30)
GUNS=[
 Gun('ranger','rifle',(0,-.40,-.48),(-.15,1.45,-.24),mag=(0,.55,-.2),magh=.95,axis=(0,.16,-.98),slow=1,rack='rear',handle=(0,-.60,.36),kick=.85,shots=8,gap=.09),
 Gun('sunlance','rifle',(0,-.36,-.48),(-.12,1.38,-.40),mag=(0,.55,-.2),magh=.95,axis=(0,.16,-.98),slow=1,rack='rear',handle=(0,-.60,.36),kick=.9,shots=5,gap=.13),
 Gun('rattle','rifle',(0,-.43,-.46),(-.15,1.02,-.24),mag=(0,.55,-.2),magh=1.1,axis=(0,0,-1),slow=.95,rack='side',handle=(.50,.20,.24),kick=.6,shots=9,gap=.075),
 Gun('kestrel','rifle',(0,-.26,-.46),(-.12,.97,-.36),mag=(0,-.75,-.2),magh=.75,axis=(0,-.10,-.99),slow=1.02,handle=(-.24,-.25,.18),kick=.8,shots=7,gap=.10),
 Gun('undertow','rifle',(0,-.45,-.44),(-.12,1.25,-.32),mag=(0,.45,-.1),magh=1.0,axis=(0,0,-1),slow=1.08,handle=(-.24,.10,.22),kick=.8,shots=9,gap=.085),
 Gun('breach','rifle',(0,-.46,-.48),(-.15,1.38,-.26),mag=(0,.45,-.2),magh=.95,axis=(0,.16,-.98),slow=1.06,handle=(-.27,.0,.20),kick=1.5,shots=4,gap=.24),
 Gun('ox','rifle',(0,-.62,-.44),(-.16,1.52,-.28),mag=(0,.45,-.2),magh=.75,axis=(-.12,0,-.99),slow=1.35,handle=(0,.15,.56),kick=1.0,shots=10,gap=.09),
 Gun('popper','pistol',(0,-.50,-.46),(-.24,-.44,-.52),mag=(0,-.42,-.35),axis=PAX,handle=(0,-.38,.28),kick=1.15,shots=5,gap=.19,**P),
 Gun('latch','pistol',(0,-.50,-.46),(-.24,-.44,-.52),mag=(0,-.42,-.35),axis=PAX,handle=(0,-.38,.28),kick=.8,shots=6,gap=.11,**P),
 Gun('switchback','pistol',(0,-.20,-.42),(-.12,.83,-.34),mag=(0,-.18,-.8),axis=(0,-.02,-1),handle=(0,.20,.40),kick=.55,shots=9,gap=.065,long=False,hip=V((.64,2.35,-.72)),hipr=(1,2,-1)),
 Gun('deputy','revolver',(0,-.45,-.46),(-.24,-.38,-.52),kick=1.5,shots=3,gap=.34,**P),
 Gun('marshal','revolver',(0,-.45,-.46),(-.24,-.38,-.52),kick=2.3,shots=3,gap=.48,**P),
 Gun('harrow','pump',(0,-.72,-.08),(-.10,1.35,-.16),port=(0,.35,-.28),kick=3.0,shots=2,gap=.85),
 Gun('gatekeeper','pump',(0,-.72,-.08),(-.10,1.30,-.20),port=(0,.35,-.28),kick=2.6,shots=2,gap=.75),
 Gun('copperline','lever',(0,-.72,-.12),(-.13,1.15,-.16),port=(0,.35,-.25),leverpiv=(0,.10,-.15),kick=2.4,shots=2,gap=.75),
 Gun('cutdown','break',(0,-.74,-.34),(-.12,1.02,-.10),kick=3.4,shots=2,gap=.42,long=False,hip=V((.68,2.25,-.72)),hipr=(1,2,-1)),
 Gun('longspur','bolt',(0,-.80,-.16),(-.13,1.25,-.18),mag=None,kick=3.0,shots=2,gap=1.15),
 Gun('longstalk','bolt',(0,-.80,-.28),(-.14,1.20,-.18),mag=(0,.30,-.1),kick=3.2,shots=2,gap=1.2),
 Gun('lookout','bolt',(0,-.65,-.46),(-.14,.98,-.24),mag=(0,.37,-.1),kick=3.6,shots=2,gap=1.25),
 Gun('gourd','launcher',(0,-.60,-.50),(-.06,1.26,-.76),kick=2.6,shots=2,gap=.55),
]
MAKE=dict(rifle=rifle,pistol=pistol,pump=shells,lever=shells,bolt=bolt,revolver=revolver,launcher=launcher);MAKE['break']=breaks
def simulate(g):
    prog=MAKE[g.kind](g);runs=(1.5,3.7);first=4.9
    shots=[first+i*g.gap for i in range(g.shots)];cyc=g.kind in('pump','lever','bolt')
    r0=shots[-1]+(.55 if not cyc else 1.0 if g.kind!='bolt' else 1.2);length=r0+prog.len+.9
    out=[];dt=1/FPS;jolt=Spring(6,5.2,.34);sp=Spring(1,2.3,.80);shake=Spring(3,4.2,.42);follow=Spring(6,4.6,.62);phase=dist=0
    # what each shot sets going
    cy=None
    if cyc:
        cy=R(g);b=.24
        if g.kind=='pump':
            cy.p['pump']=dict(pos=[(0,(0,0,0)),(b,(0,0,0)),(b+.11,(0,-.42,0)),(b+.14,(0,-.42,0)),(b+.24,(0,0,0)),(99,(0,0,0))]);cy.L=[(0,'pump',g.left),(9,'pump',g.left)];cy.hits=[(b+.11,(0,-.8,0),(36,0,-20)),(b+.24,(0,1.3,0),(-62,6,30))]
            cy.gun((b,(0,0,.02),(3,1,-3)),(b+.12,(-.02,-.10,.05),(8,2,-9)),(b+.45,(0,0,0),(0,0,0)))
        elif g.kind=='lever':
            swing(cy,b);cy.gun((b,(0,0,.02),(3,1,-2)),(b+.14,(-.02,-.06,.08),(10,2,-8)),(b+.48,(0,0,0),(0,0,0)))
        else:
            kn=add(KNOB,.10,-.06,-.10)
            cy.R+=[(.20,'g',g.grip),(.29,'g',(g.grip+kn)/2+V((.24,-.05,.02))),(.38,'bolt',kn),(.80,'bolt',kn),(.88,'g',(g.grip+kn)/2+V((.22,-.08,0))),(.98,'g',g.grip)]
            cy.re+=[(.2,RE),(.38,(1.15,-.5,-2.9)),(.8,(1.15,-.5,-2.9)),(1,RE)]
            cy.p['bolt']=dict(piv=BAX,pos=[(0,(0,0,0)),(.47,(0,0,0)),(.57,(0,-.52,0)),(.61,(0,-.52,0)),(.70,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(.39,(0,0)),(.46,(0,-58)),(.71,(0,-58)),(.78,(0,0)),(99,(0,0))])
            cy.gun((.32,(-.10,.34,.05),(3,5,-9)),(.57,(-.13,.30,.08),(8,7,-14)),(.72,(-.12,.36,.05),(2,6,-9)),(1.08,(0,0,0),(0,0,0)))
            cy.hits=[(.46,(0,0,.3),(10,0,-18)),(.57,(0,-.8,0),(28,0,-12)),(.70,(0,1.1,0),(-52,4,14)),(.78,(0,0,-.4),(-16,0,24))]
            cy.props=[('case',[(.56,1.2,'drop',(V((.12,-.05,.34)),V((3.2,-.6,2.6))))])]
    pistolslide=g.kind=='pistol';extra=g.extra(shots) if hasattr(g,'extra') else []
    empt=.0
    for f in range(int(round(length*FPS))):
        t=f*dt
        s=sp.step([1.0 if runs[0]<=t<runs[1] else 0.0],dt)[0];sc=max(0,min(1,s))
        phase+=dt*2*math.pi/.66*(.25+.75*sc);dist+=24*sc*dt
        for i,q in enumerate(shots):
            if abs(t-q)<dt/2:
                k=(math.sin((i+1)*91.7),math.cos((i+1)*57.3));n=g.kick;a=n**.75;tw=1 if g.auto and n<1.6 else .45
                jolt.v[1]-=6.4*a;jolt.v[2]+=.7*n;jolt.v[3]+=(62 if g.long else 105)*n;jolt.v[4]+=16*k[0]*tw*a;jolt.v[5]+=46*k[1]*tw*a
                shake.v[0]+=11*a;shake.v[1]+=5*k[0]*tw*a;shake.v[2]+=9*k[1]*tw*a
        act,r=None,None
        if r0<=t<r0+prog.len: act,r=prog,t-r0
        elif cy:
            q=[x for x in shots if x<=t]
            if q and t-q[-1]<1.4: act,r=cy,t-q[-1]
        if not act:
            for a0,pg in extra:
                if a0<=t<a0+pg.len: act,r=pg,t-a0
        if act:
            for h,p,a in act.hits:
                if abs(r-h)<=dt/2+1e-9:
                    for i in range(3): jolt.v[i]+=p[i];jolt.v[i+3]+=a[i]
                    shake.v[0]+=a[0]*.07;shake.v[2]+=a[2]*.10
        w=2*math.pi/4
        b=[.006*math.sin(w*t*.5+.6),.004*math.sin(w*t+.3),.016*math.sin(w*t),.55*math.sin(w*t-.7),.35*math.sin(w*t*.5),.6*math.sin(w*t*.5-.5)]
        S=math.sin(phase);st2=math.cos(2*phase-.35)+.22*math.cos(4*phase-.9)
        tg=[sc*.165*S,sc*(.05*math.cos(2*phase)-.02),sc*(-.092*st2),sc*4.6*math.cos(2*phase-1.1),sc*7.5*math.sin(phase-.45),sc*8.5*math.sin(phase-.7)]
        sw=[b[i]*(1-.7*sc)+tg[i] for i in range(6)]
        z3=V((0,0,0));Po=V(pchip(act.pos,r)) if act else z3;Ro=V(pchip(act.rot,r)) if act else z3
        fx=follow.step([*Po,*Ro],dt)
        rp,rr0=(V((-.62,-.12,-.10)),(-9,46,17)) if g.long else (V((-.26,-.42,-.02)),(34,24,-4)) if g.left.y<.5 else (V((-.34,-.20,-.16)),(12,32,8))
        if hasattr(g,'run'): rp,rr0=V(g.run[0]),g.run[1]
        arc=4*sc*(1-sc);jolt.step([0]*6,dt)
        pos=g.hip+rp*s+V((0,0,-.10*arc))+V(fx[:3])+V(sw[:3])+V(jolt.x[:3])
        rr=[g.hipr[i]+rr0[i]*s+fx[3+i]+sw[3+i]+jolt.x[3+i] for i in range(3)];rr[2]+=9*arc
        piv=g.grip+V((0,-.35 if g.long else -.1,.2));gun=T(pos+piv)@rot(*rr)@T(-piv)
        pc={}
        if act:
            for n,k in act.p.items():
                if 'pos' not in k: continue
                m=T(V(pchip(k['pos'],r)))
                if 'rot' in k:
                    a=pchip(k['rot'],r);m=m@around(k['piv'],Y(a[1])@X(a[0]))
                pc[n]=m
        # the action slams back with every shot
        for q in shots:
            if 0<=t-q<.075 and g.kind in('rifle','pistol'): pc['slide']=T((0,-.32*math.sin(math.pi*(t-q)/.075),0))
        if pistolslide and g.name!='switchback' and shots[-1]+.03<=t<r0: pc['slide']=T((0,-.28,0))
        if g.kind=='revolver':
            i=sum(1 for q in shots if t>q+.05);u=max([0]+[min(1,(t-q)/.10) for q in shots if t>=q]) if shots[0]<=t<r0 else 0
            n=sum(1 for q in shots if t>=q);turn=60*((n-1)+u) if n else 0
            if t>=r0+.6: turn=0
            pc['drum']=pc.get('drum',Matrix.Identity(4))@around((0,.12,.10),Y(turn))
        base=dict(pc)
        if hasattr(g,'fx'): g.fx(t,shots,r0,r if act is prog else None,pc)
        def at(k): return V(k[2]) if k[1]=='c' else gun@((base.get(k[1],Matrix.Identity(4)) if k[1]!='g' else Matrix.Identity(4))@V(k[2]))
        L=act.L if act else [(0,'pump' if g.kind=='pump' else 'g',g.left)];Rr=act.R if act else [(0,'g',g.grip)]
        lh=V(pchip([(k[0],at(k)) for k in L],r)) if act and len(L)>1 else at(L[0])
        rh=V(pchip([(k[0],at(k)) for k in Rr],r)) if act and len(Rr)>1 else at(Rr[0])
        le=V(pchip(act.le,r)) if act else V(LE);re=V(pchip(act.re,r)) if act else V(getattr(g,'RE',RE))
        le=le+V((sw[0]*.5,0,sw[2]*.6))+V((.25,-.1,.15))*sc;re=re+V((sw[0]*.5,0,sw[2]*.6))+V((.05,0,-.05))*sc
        gx=gun.to_3x3()@V((1,0,0))
        def arm(h,e):
            z=(e-h).normalized();x=gx*.6+V((.6,0,0));x=(x-z*x.dot(z)).normalized();y=z.cross(x);m=Matrix((x,y,z)).transposed().to_4x4();m.translation=h;return m
        shk=shake.step([0]*3,dt)
        head=(sc*(-.05*math.cos(2*phase)),sc*.05*S,shk[0]+sc*.45*math.cos(2*phase-.6),shk[1]+sc*.35*S,shk[2]+sc*.8*math.sin(phase-.3))
        fr=dict(t=t,head=head,dist=dist,sprint=sc,shot=any(0<=t-q<.034 for q in shots),parts={'Gun':gun,'Left Arm':arm(lh,le),'Right Arm':arm(rh,re)},r=r if act is prog else None)
        for n in g.pieces:
            m=pc.get(n,Matrix.Identity(4));m=gun@m if m is not None else None
            if n.startswith('round'):
                d=pc.get('drum',Matrix.Identity(4));m=gun@d
                k=prog.p.get(n) if act is prog else None
                if k:
                    if k['out'][0]<=r<k['out'][1]:
                        q=r-k['out'][0];m=gun@d@T((0,-3.2*q,0));m=T((0,0,-14*q*q))@m
                        if q>.42: m=None
                    elif k['from_hand'][0]<=r<k['from_hand'][1]:
                        inv=(gun.inverted()@lh);m=gun@T(inv+k['seat']-V(d@k['rest']))@d
            fr['parts'][n]=m
        pr={}
        for j,src in enumerate((prog,cy,*[e[1] for e in extra])):
            if not src: continue
            for i,(kind,iv) in enumerate(src.props):
                nm=f'{kind}{"_"+str(j)}_{i}';pr[nm]=None
                if act is not src: continue
                for a,bb,mode,v in iv:
                    if a<=r<bb:
                        if mode in('hand','rhand'):
                            h=lh if mode=='hand' else rh;pr[nm]=T(h)@gun.to_3x3().to_4x4()@T(v)
                        elif mode=='gun': pr[nm]=gun@v(r)
                        else:
                            q=r-a;g0=st_gun.setdefault((nm,round(t-r,3)),gun.copy()) if (st_gun:=simulate.__dict__.setdefault('s',{})) is not None else gun
                            pr[nm]=T(g0@v[0]+g0.to_3x3()@v[1]*q+V((0,0,-12*q*q)))@g0.to_3x3().to_4x4()@X(-420*q)
        fr['props']=pr;out.append(fr)
    simulate.__dict__.pop('s',None)
    return out,dict(shots=shots,r0=r0,len=prog.len,length=length)
