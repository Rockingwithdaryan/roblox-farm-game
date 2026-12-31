# The ten special crate guns, on the same engine as guns.py
import math,guns
from guns import R,Gun,V,T,X,Y,add,around,LE,RE,AWAY,Matrix
def sm(u): u=max(0,min(1,u));return u*u*(3-2*u)
def swap(g):
    """one big piece comes off and a new one goes on; w says where from"""
    w=g.swap;r=R(g);k=g.slow;q=lambda t:t*k;hold=V(w['hold']);n=w['piece'];mid=(g.left+hold)/2+V((-.45,0,-.15))
    A,B=w['tilt']
    r.gun((q(.10),(.01,-.03,-.05),(-2,1,3)),(q(.36),A[0],A[1]),(q(.62),B[0],B[1]),(q(.95),A[0],A[1]),(q(1.18),add(A[0],0,-.02,.02),A[1]),(q(1.40),B[0],B[1]))
    o1,o2,near,touch=map(V,w['way'])
    if w.get('drops'): # falls off by itself while the hand is already at the belt
        out=[(q(.26),(0,0,0)),(q(.34),o1),(q(.52),o2),(q(.66),AWAY+V((0,0,-3)))]
        r.L+=[(q(.09),'g',add(g.left,-.05,-.02,-.06)),(q(.40),'g',AWAY),(q(.78),'g',AWAY+hold),(q(.88),n,hold),(q(1.40),n,hold)]
    else:
        out=[(q(.38),(0,0,0)),(q(.46),o1*.3),(q(.56),o1),(q(.70),o2),(q(.84),AWAY)]
        r.L+=[(q(.09),'g',add(g.left,-.05,-.02,-.06)),(q(.23),'g',mid),(q(.35),n,hold),(q(1.40),n,hold)]
    r.p[n]=dict(piv=V(w['piv']),pos=[(0,(0,0,0)),*out,(q(.88),AWAY),(q(1.08),near),(q(1.19),touch),(q(1.24),touch*.9),(q(1.31),(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(q(.42),(0,0)),(q(.62),w['spin']),(q(.88),w['spin']),(q(1.12),tuple(a*.35 for a in w['spin'])),(q(1.20),(0,0)),(99,(0,0))])
    r.hits+=[(q(.36),(0,0,.25),(14,0,-12)),(q(.44),w['pull'][0],w['pull'][1]),(q(1.19),(0,0,.3),(12,0,-10)),(q(1.31),w['seat'][0],w['seat'][1])]
    r.le+=[(q(.38),w['elbow']),(q(.86),(-1.5,-.2,-2.6)),(q(1.25),w['elbow'])]
    t=q(1.40)
    if 'pat' in w: # a slap to finish
        h=V(w['pat']);r.L+=[(t+.14,'g',add(h,-.42,.05,.12)),(t+.22,'g',h),(t+.27,'g',h),(t+.44,'g',(h+g.left)/2+V((-.45,0,-.1))),(t+.60,'g',g.left)];r.hits+=[(t+.22,*w['hit'])];r.le+=[(t+.2,(-1.6,.2,-1.9))];return r.end(t+1.05)
    r.L+=[(t+.18,'g',mid),(t+.36,'g',g.left+V((-.05,0,-.03))),(t+.44,'g',g.left)]
    return r.end(t+.90)
def eventide(g):
    r=R(g);c=V((0,1.95,.12))
    r.gun((.10,(0,-.03,-.05),(-2,1,2)),(.36,(.10,-.25,.16),(6,42,10)),(.8,(.12,-.30,.12),(3,39,8)),(1.2,(.10,-.24,.18),(7,42,11)),(1.62,(.06,-.18,.12),(4,34,6)))
    r.L+=[(.12,'g',add(g.left,-.06,0,-.08)),(.42,'g',AWAY),(.74,'g',AWAY+V((.1,.8,.4))),(1.0,'g',c+V((-.75,-.35,-.45))),(1.18,'g',c+V((-.40,-.12,-.05))),(1.30,'g',c+V((-.36,-.10,-.02))),(1.46,'g',c+V((-.85,-.5,-.25))),(1.72,'g',add(g.left,-.08,0,-.05)),(1.80,'g',g.left)]
    r.le+=[(.45,(-1.35,0,-2.5)),(1.15,(-1.5,.3,-2.3)),(1.45,(-1.4,.2,-2.3))]
    for n,s in(('claw_top',1),('claw_bottom',-1)):
        p=V((0,1.35,.52 if s>0 else -.28));r.p[n]=dict(piv=p,pos=[(0,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(.20,(0,0)),(.36,(34*s,0)),(.46,(29*s,0)),(1.36,(31*s,0)),(1.42,(33*s,0)),(1.52,(-5*s,0)),(1.60,(2*s,0)),(1.70,(0,0)),(99,(0,0))])
    def orb(r_):
        u=sm((r_-1.52)/.30);return T(c+V((0,-1.0*u,0)))@T((0,0,.03*math.sin(r_*22)*(1-u)))
    r.props.append(('orb',[(.62,1.30,'hand',V((.36,.10,.02))),(1.30,1.84,'gun',orb)]))
    r.hits+=[(.30,(0,-.3,.2),(16,0,-8)),(1.30,(0,-.3,0),(-14,0,8)),(1.52,(0,1.2,.4),(70,-12,-34)),(1.82,(0,-.9,0),(26,0,0))]
    return r.end(2.45)
def hive(g):
    r=R(g);seat=V((-.40,.50,.12));a0=.44;s=.42;end=a0+3*s
    r.gun((.10,(0,-.03,-.05),(-2,1,2)),(.36,(-.10,.05,.16),(7,-4,20)),(1.0,(-.11,.05,.14),(6,-4,19)),(end,(-.10,.05,.17),(7,-4,20)))
    r.L+=[(.10,'g',add(g.left,-.06,0,-.08)),(.34,'g',AWAY)]
    for i in range(3):
        a=a0+i*s;c=seat+V((-.12,.30-.30*i,0))
        r.L+=[(a,'g',AWAY+V((0,.5,.7))),(a+.16,'g',c+V((-.75,-.10,-.35))),(a+.27,'g',c+V((-.22,0,-.04))),(a+.32,'g',c+V((.0,0,0)))]
        r.props.append(('comb',[(a-.06,a+.31,'hand',V((.16,.12,.12)))]))
        r.hits+=[(a+.31,(.7,0,.3),(6,-34,26))]
    r.le+=[(.4,(-1.5,.2,-2.3)),(end,(-1.5,.2,-2.3))]
    r.L+=[(end+.12,'g',seat+V((-.6,.3,-.3))),(end+.32,'g',add(g.left,-.05,0,-.04)),(end+.40,'g',g.left)]
    r.hits+=[(end+.40,(0,0,-.5),(-24,0,10))]
    r.land=end+.40;return r.end(end+1.0)
def organ(g):
    r=R(g);seat=V((-.62,.30,.22));key=V((-.72,0,-.12))
    r.gun((.10,(0,-.03,-.05),(-2,1,2)),(.38,(.06,.10,.12),(4,26,12)),(.90,(.06,.10,.14),(5,28,14)),(1.25,(.08,.12,.12),(3,26,10)),(1.7,(.07,.10,.10),(3,22,8)))
    r.L+=[(.10,'g',add(g.left,-.06,0,-.08)),(.40,'g',AWAY),(.62,'g',AWAY+V((0,.5,.7))),(.82,'g',seat+V((-.80,-.10,-.30))),(.96,'g',seat+V((-.28,0,0))),(1.03,'g',seat+V((-.12,0,0))),(1.18,'g',key+V((-.22,.85,.12))),(1.28,'g',key+V((0,.68,0))),(1.62,'g',key+V((0,-.50,0))),(1.74,'g',key+V((-.30,-.40,.10))),(1.98,'g',add(g.left,-.10,0,-.05)),(2.06,'g',g.left)]
    r.props.append(('note',[(.56,1.03,'hand',V((.22,.10,.05)))]))
    r.le+=[(.5,(-1.5,.1,-2.4)),(1.7,(-1.6,.2,-2.2))]
    r.hits+=[(1.03,(1.2,0,.3),(10,-50,40))]+[(1.30+.055*i,(.06,0,-.16),(-7,0,3)) for i in range(7)]
    return r.end(2.6)
BRE=(2.3,-.3,-2.0)
# ---- the bow: the left hand holds it, the right hand has the string
NK=V((0,-.80,.10));HK=V((.24,-.90,-.14)) # the string's nock, and where the hand holds it
def bowstring(d): return [(0,(0,0,0)),*d,(99,(0,0,0))]
def bowdraw(g):
    r=R(g);r.R=[(0,'string',HK),(9,'string',HK)];r.p['string']=dict(pos=bowstring([(.10,(0,0,0)),(.62,(0,-1.0,0)),(.80,(0,-1.06,0)),(1.0,(0,-1.04,0))]))
    r.gun((.2,(.03,.05,.05),(1,0,-3)),(.62,(.10,.12,.18),(1,-8,-9)),(1.0,(.10,.12,.19),(1,-8,-9)));r.re+=[(.6,(2.9,-.3,-1.0)),(1,(2.9,-.3,-1.0))];r.len=1.0;return r
def fetch(r,a,quick=1):
    """right hand: quiver behind the shoulder, arrow over the bow, onto the string"""
    q=lambda t:a+t*quick
    r.R+=[(q(.16),'c',V((1.35,.45,-.35))),(q(.28),'c',V((1.45,-.25,-.05))),(q(.36),'c',V((1.45,-.20,-.05))),(q(.56),'arrow',HK),(q(.98),'arrow',HK)]
    r.re+=[(q(.2),(2.1,-.9,-1.9)),(q(.4),(2.1,-.9,-1.9)),(q(.9),BRE)]
    r.p['arrow']=dict(piv=NK,pos=[(q(.40),(1.5,-1.3,1.3)),(q(.56),(.85,-.75,.75)),(q(.74),(.16,-.42,.10)),(q(.84),(.03,-.20,.01)),(q(.93),(0,0,0)),(99,(0,0,0))],rot=[(q(.40),(-35,0)),(q(.60),(-20,0)),(q(.80),(-3,0)),(q(.93),(0,0)),(99,(0,0))])
    r.shown=q(.40);r.hits+=[(q(.93),(0,-.3,0),(8,0,-8))];return q(.98)
def bownext(g):
    r=R(g);r.R=[(0,'g',HK+V((0,-1.04,0))),(.07,'g',HK+V((.16,-1.28,.05)))];r.re=[(0,(2.9,-.3,-1.0))]
    r.p['string']=dict(pos=[(0,(0,-1.04,0)),(.035,(0,.10,0)),(.07,(0,-.05,0)),(.11,(0,.03,0)),(.15,(0,0,0)),(99,(0,0,0))])
    r.pos=[(0,(.10,.12,.19))];r.rot=[(0,(1,-8,-9))];r.gun((.35,(-.02,.0,-.02),(-1,1,4)),(.75,(.02,-.05,.02),(2,2,6)))
    r.R.append((.98,'string',HK)) if 0 else None
    e=fetch(r,.06);r.R.append((e+.05,'string',HK));r.pos+=[(1.15,(0,0,0))];r.rot+=[(1.15,(0,0,0))];r.len=1.15;return r
def bowload(g):
    r=R(g);r.R=[(0,'g',HK),(.15,'g',HK+V((.12,-.16,.04)))]
    r.R+=[(.24,'c',V((1.35,.45,-.35))),(.36,'c',V((1.45,-.25,-.05))),(.46,'c',V((1.45,-.20,-.05))),(.72,'c',V((.80,1.75,-.45))),(.86,'c',V((.62,1.95,-.42))),(.98,'c',V((.66,1.90,-.50))),(1.12,'c',V((.95,1.4,-1.0))),(1.30,'c',V((1.2,.2,-2.0)))]
    r.re+=[(.3,(2.1,-.9,-1.9)),(.5,(2.1,-.9,-1.9)),(.8,(1.5,-.6,-2.3)),(1.3,(1.4,-1.2,-3.2))]
    r.props.append(('bundle',[(.46,1.32,'rhand',V((-.10,.85,.05)))]))
    r.gun((.12,(0,-.02,-.03),(-1,1,2)),(.42,(-.16,-.08,.0),(2,6,14)),(.86,(-.12,-.14,.05),(4,8,18)),(1.3,(-.10,-.05,.0),(2,4,10)),(1.8,(-.03,-.05,.02),(1,2,5)))
    r.hits+=[(.88,(-.4,.2,.1),(12,18,-24))]
    e=fetch(r,1.36,.85);r.R.append((e+.05,'string',HK));return r.end(e+.45)
guns.MAKE.update(swap=swap,claws=eventide,hive=hive,organ=organ,bow=bowload)
# ---- what moves with each shot
def fx_saw(g):
    def f(t,shots,r0,r,pc):
        P=V((0,1.7,.06));sp=lambda a:around(P,X(a))
        if r is not None:
            if r<.26*g.slow: pc['blade']=sp(-240*t)
            elif r>1.42*g.slow: pc['blade']=sp(-900*(r-1.42*g.slow)**2)
            return
        if t>r0: pc['blade']=sp(-240*t);return
        q=[x for x in shots if x<=t];ang=-240*t
        if q:
            u=t-q[-1]
            if u<.16: pc['blade']=T((0,95*u,0))@sp(ang*5);return
            if u<.50: pc['blade']=None;return
            if u<.64: pc['blade']=T((0,95*(.64-u),0))@sp(ang*5);return
        pc['blade']=sp(ang)
    return f
def fx_harpoon(g):
    def f(t,shots,r0,r,pc):
        P=V((0,-.42,.12));q=[x for x in shots if x<=t]
        if r is not None:
            if r<.88*g.slow: pc['harpoon']=None
            pc['drum']=around(P,X(-300*sm((r-1.45*g.slow)/.5)));return
        if not q or t>r0: return
        u=t-q[-1];last=q[-1]==shots[-1]
        if u<.12: pc['harpoon']=T((0,120*u,0));pc['drum']=around(P,X(-2400*u))
        elif u<.62 or last: pc['harpoon']=None
        elif u<.90: v=1-(u-.62)/.28;pc['harpoon']=T((0,14*v*v,0));pc['drum']=around(P,X(900*v))
    return f
def fx_claws(g):
    def f(t,shots,r0,r,pc):
        q=[x for x in shots if x<=t]
        if r is not None or not q: return
        u=t-q[-1];a=17*math.exp(-6*u)*math.cos(9*u)*min(1,u/.04)
        for n,s in(('claw_top',1),('claw_bottom',-1)): pc[n]=around(V((0,1.35,.52 if s>0 else -.28)),X(a*s))
    return f
def fx_bee(g):
    def f(t,shots,r0,r,pc):
        P=V((0,.45,.65));q=[x for x in shots if x<=t]
        if r is not None:
            L=1.70+.40;u=sm((r-.12)/.35)*(1-sm((r-(L-.34))/.34))
            pc['bee']=T(V((.10*math.sin(r*4.3),.10*math.sin(r*3.1),.50+.07*math.sin(r*9)))*u)@around(P,Matrix.Rotation(math.radians(14*math.sin(r*3.4)*u),4,'Z')@X((-8+5*math.sin(r*11))*u));return
        a=1.6*math.sin(t*2.1)*max(0,math.sin(t*.9))
        if q and t-q[-1]<.5: a+=10*math.exp(-7*(t-q[-1]))*math.sin(50*(t-q[-1]))
        pc['bee']=around(P,X(a))
    return f
def fx_bow(g):
    def f(t,shots,r0,r,pc):
        s=pc.get('string',Matrix.Identity(4));pc['string']=s;d=-s.translation.y
        for n,z in(('string_top',2.62),('string_bot',-2.70)):
            a=math.degrees(math.atan2(d,abs(z-.10)));pc[n]=around(V((0,-.78,z)),X(-a if z>0 else a))
        q=[x for x in shots if x<=t]
        if r is not None:
            if r<1.36+.34: pc['arrow']=None
        elif q and t<r0:
            if q[-1]==shots[-1]: pc['arrow']=None if t-q[-1]>.10 else T((0,-1.04+130*(t-q[-1]),0))
            elif t-q[-1]<.10: pc['arrow']=T((0,-1.04+130*(t-q[-1]),0))
            elif t-q[-1]<.46: pc['arrow']=None
            elif 'arrow' not in pc: pc['arrow']=s.copy()
        elif 'arrow' not in pc: pc['arrow']=s.copy()
    return f
def bowextra(g):
    def f(shots):
        o=[]
        for i,q in enumerate(shots):
            o.append((q-1.0,bowdraw(g)))
            n=bownext(g)
            if i==len(shots)-1: # nothing left to nock
                n.R=[(0,'g',HK+V((0,-1.04,0))),(.07,'g',HK+V((.16,-1.28,.05))),(.30,'g',HK+V((.10,-.35,.02))),(.5,'g',HK)];n.re=[(0,(2.9,-.3,-1.0)),(.4,BRE)];n.p.pop('arrow');n.hits=[];n.pos=[(0,(.10,.12,.19)),(.5,(0,0,0))];n.rot=[(0,(1,-8,-9)),(.5,(0,0,0))];n.len=.55
            o.append((q,n))
        return o
    return f
def hum(length,sway): # holding the trigger before the shot
    def mk(g):
        def f(shots):
            r=R(g);r.gun((.25*length,(-.02,-.08,.04),(2,sway,-2)),(.65*length,(-.03,-.12,.05),(3,-sway,-3)),(length,(-.02,-.14,.05),(3,0,-3)));r.len=length
            if not sway: r.hits=[(.05*i,(.05*(-1)**i*i/16,0,.05*(-1)**(i//2)*i/16),(2.4*(-1)**i*i/16,0,3*(-1)**(i//2)*i/16)) for i in range(int(length/.05))]
            r.L.append((9,'g',g.left));r.R.append((9,'g',g.grip))
            return [(q-length,r) for q in(shots if not sway else shots[:1])]
        return f
    return mk
G=(0,-.68,-.56);H=dict(hip=V((.92,2.35,-1.10)))
TOP=(((-.16,.10,.02),(3,8,-8)),((-.17,.06,-.02),(1,7,-6)))
FRONT=(((-.24,-.62,.20),(8,14,14)),((-.22,-.66,.16),(5,12,11)))
UP=dict(way=((0,0,.42),(-.62,-.15,.62),(-.40,-.05,.85),(0,0,.34)),spin=(-8,-16),pull=((0,0,.6),(34,0,-12)),seat=((0,0,-1.6),(-88,8,26)),elbow=(-1.7,.2,-1.5),tilt=TOP)
CRATE=[
 Gun('basilisk','swap',G,(-.12,.95,-.62),slow=1.05,swap=dict(UP,piece='mag',piv=(0,.24,.7),hold=(-.30,.22,.78),pat=(-.42,-.05,.30),hit=((.8,0,-.2),(-10,-40,44))),split=lambda lo,hi:lo[2]>.435 and lo[1]>-.08 and hi[1]<.56 and hi[2]-lo[2]>.22 and lo[2]!=.97 and hi[0]-lo[0]>.3,kick=1.7,shots=3,gap=.5,glow=(.2,1,.25),**H),
 Gun('cindermaw','rifle',G,(-.12,1.37,-.62),mag=(0,.60,-.55),magh=.2,axis=(-.10,-.05,-1),slow=1.12,handle=(-.62,-.85,.10),kick=.30,shots=16,gap=.10,glow=(1,.35,.05),**H),
 Gun('whiteout','rifle',G,(-.12,1.12,-.62),mag=(0,.12,-.40),magh=.45,axis=(0,.05,-1),slow=1.12,handle=(-.36,-.35,.20),kick=3.6,shots=2,gap=1.7,glow=(.5,.85,1),**H),
 Gun('encore','swap',G,(-.12,.77,-.60),slow=.98,swap=dict(UP,piece='mag',piv=(0,.2,.8),hold=(-.18,.20,.92),pat=(-.52,.20,.20),hit=((.9,0,-.1),(-8,-44,50))),split=lambda lo,hi:lo[2]>.62 and (lo[1]+hi[1])/2>-.27 and hi[1]<.8,kick=1.5,shots=4,gap=.6,glow=(.3,.9,1),**H),
 Gun('ripsaw','swap',G,(-.16,.40,-.36),slow=1.08,swap=dict(piece='blade',piv=(0,1.7,.06),hold=(-.20,1.62,-.25),drops=True,way=((0,.45,-.05),(-.1,1.0,-1.6),(-.35,.85,-.25),(0,.42,0)),spin=(30,-14),pull=((0,.5,.3),(26,0,-8)),seat=((0,-1.3,.2),(40,8,-34)),elbow=(-1.4,.2,-2.5),tilt=FRONT),moving=('blade',),kick=1.4,shots=2,gap=1.05,glow=(1,.45,.1),**H),
 Gun('leviathan','swap',G,(-.12,1.00,-.62),slow=1.02,swap=dict(piece='harpoon',piv=(0,1.7,.12),hold=(-.14,1.72,.06),drops=True,way=((0,0,0),(0,0,0),(-.45,1.05,-.45),(0,.95,0)),spin=(-14,0),pull=((0,0,.1),(6,0,-4)),seat=((0,-1.5,.2),(38,6,-26)),elbow=(-1.4,.3,-2.5),tilt=(((.10,-.42,.16),(6,40,8)),((.10,-.38,.12),(3,37,6)))),moving=('harpoon',),kick=2.8,shots=2,gap=1.5,glow=(.2,1,.8),**H),
 Gun('requiem','organ',G,(-.12,1.05,-.50),kick=.95,shots=6,gap=.13,glow=(.75,.3,1),hip=V((1.0,2.5,-1.38))),
 Gun('eventide','claws',G,(-.12,.46,-.66),kick=2.4,shots=2,gap=1.1,moving=('claw_top','claw_bottom'),alias=dict(claw_glow_top='claw_top',claw_glow_bottom='claw_bottom'),glow=(.45,.15,1),**H),
 Gun('hivequeen','hive',G,(-.12,1.24,-.64),kick=1.7,shots=3,gap=.7,moving=('bee',),alias=dict(bee_eye_glow='bee'),glow=(1,.7,.1),**H),
 Gun('sunfall','bow',HK,(0,.02,-.40),kick=.9,shots=2,gap=2.4,long=False,RE=BRE,hip=V((.10,3.3,-.98)),hipr=(1,13,30),run=((-.25,-.35,-.45),(-6,14,26)),moving=('arrow','string_top','string_bot'),glow=(1,.55,.1)),
]
N={g.name:g for g in CRATE}
N['ripsaw'].fx=fx_saw(N['ripsaw']);N['leviathan'].fx=fx_harpoon(N['leviathan']);N['eventide'].fx=fx_claws(0);N['hivequeen'].fx=fx_bee(0);N['sunfall'].fx=fx_bow(0)
N['whiteout'].extra=hum(.9,0)(N['whiteout']);N['requiem'].extra=hum(1.0,6)(N['requiem']);N['sunfall'].extra=bowextra(N['sunfall'])
