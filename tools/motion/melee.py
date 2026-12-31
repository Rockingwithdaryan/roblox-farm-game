# First person melee: every blow is an arc through an impact pose, with wind-up and follow-through
import math
from mathutils import Matrix, Vector as V, Quaternion
from anim import Spring,pchip
FPS=60;T=Matrix.Translation;rX=lambda d:Matrix.Rotation(math.radians(d),4,'X')
def basis(d,e):
    y=V(d).normalized();z=-V(e);z=(z-y*z.dot(y)).normalized();return Matrix((y.cross(z),y,z)).transposed()
class Track:
    """one weapon (or one of a pair): keys of place and turn that the motion flows through"""
    def __init__(s,rest,side=1): s.side=side;s.rest=rest;s.k=[];s.put(0,*rest)
    def raw(s,t,p,m):
        q=m.to_quaternion()
        if s.k and s.k[-1][2].dot(q)<0: q.negate()
        s.k.append((t,V(p),q))
    def flip(s,v): return V((v[0]*s.side,v[1],v[2]))
    def put(s,t,p,d,e): s.raw(t,s.flip(p),basis(s.flip(d),s.flip(e)))
    def back(s,t): s.put(t,*s.rest)
    def arc(s,t,r,name,big=1):
        P,d,e,(a,b)=ARC[name];d=s.flip(d).normalized();e=s.flip(e).normalized();n=d.cross(e).normalized()
        def at(u,p,th): R=Matrix.Rotation(math.radians(th),3,n);s.raw(t+u*r,s.flip(p),basis(R@d,R@e))
        w,i,f=(V(p) for p in P)
        at(.30,w,a*.93*big);at(.40,w+V((.02,-.05,.03)),a*big);at(.52,(w+i)/2+V((0,.25,.05)),a*.45);at(.60,i,0);at(.68,(i+f)/2+V((0,.2,0)),b*.55);at(.80,f,b*big);at(.90,f+V((0,-.04,-.03)),b*1.04*big)
        return t+.60*r
    def at(s,t):
        k=s.k;p=pchip([(a,b) for a,b,_ in k],t)
        q=[pchip([(a,c[i]) for a,_,c in k],t) for i in range(4)];return V(p),Quaternion(q).normalized()
ARC=dict( # wind-up, impact and follow places of the hand; where the weapon points and cuts at impact; how far it turns
 down_left=(((1.30,1.9,-.75),(.35,2.6,-1.10),(-.60,2.0,-1.45)),(-.15,1,.42),(-.85,.2,-.50),(-88,74)),
 right=(((-.55,1.95,-1.25),(.40,2.6,-1.10),(1.25,1.9,-1.10)),(.0,1,.40),(.95,0,.05),(-86,78)),
 left=(((1.35,1.9,-1.10),(.35,2.6,-1.10),(-.60,1.95,-1.25)),(.0,1,.40),(-.95,0,-.05),(-88,80)),
 rise=(((-.45,1.95,-1.60),(.35,2.6,-1.05),(1.05,1.9,-.65)),(.0,1,.30),(.70,0,.65),(-80,72)),
 over=(((.60,1.75,-.25),(.32,2.6,-.95),(.28,2.2,-1.55)),(-.10,1,.22),(0,.2,-1),(-98,40)),
 jab=(((1.05,1.1,-1.15),(.42,3.0,-.80),(.65,2.3,-1.05)),(-.10,1,.08),(0,0,-1),(-10,5)),
 upper=(((.95,1.3,-1.8),(.42,2.6,-.80),(.45,2.2,-.15)),(-.1,.75,.65),(0,.6,-.75),(-0.01,.01)),
 dice=(((1.35,1.8,-.55),(.45,2.6,-.90),(-.35,2.0,-1.40)),(-.15,1,.30),(-.75,0,-.65),(-72,58)))
class Melee:
    def __init__(s,name,title,**k):
        s.name=name;s.title=title;s.long=False;s.kind='melee';s.pieces=[];s.moving=();s.fly=None;s.leap=None;s.__dict__.update(k)
    def simulate(s,_=None):
        dt=1/FPS;tr,marks,hits,length=s.plan(s);N=int(length*FPS);out=[]
        sp=Spring(1,2.3,.80);shake=Spring(3,4.0,.42);phase=dist=0;fol={};runs=(1.5,3.7)
        for n,k in tr.items():
            p,q=k.at(0);f=fol[n]=Spring(7,s.quick,.62);f.x[:]=[*p,*q]
        last={n:None for n in tr}
        for i in range(N):
            t=i*dt;sv=sp.step([1.0 if runs[0]<=t<runs[1] else 0.0],dt)[0];sc=max(0,min(1,sv))
            phase+=dt*2*math.pi/.66*(.25+.75*sc);dist+=24*sc*dt;S=math.sin(phase)
            for h,a in hits:
                if abs(t-h)<=dt/2+1e-9:
                    for j in range(3): shake.v[j]+=a[j]
            w=2*math.pi/4;st2=math.cos(2*phase-.35)+.22*math.cos(4*phase-.9);parts={};arms={}
            for n,k in tr.items():
                sd=k.side;p,q=k.at(t);x=fol[n].step([*p,*q],dt);p=V(x[:3]);q=Quaternion(x[3:]).normalized()
                rp,rd,re=s.run;m=basis(k.flip(rd),k.flip(re)).to_quaternion()
                if m.dot(q)<0: m.negate()
                q=q.slerp(m,sc);p=p.lerp(k.flip(rp),sc)
                ph=0 if len(tr)==1 or sd>0 else math.pi # a pair swings in turn, like fists while running
                pair=len(tr)>1;sn=math.sin(phase+ph)
                p+=V((.006*math.sin(w*t*.5+.6),.004*math.sin(w*t+.3),.018*math.sin(w*t+(.5 if sd<0 else 0))))*(1-.7*sc)
                p+=V((.15*S,.05*math.cos(2*phase),-.09*st2))*sc if not pair else V((-.10*sn*sd,.34*sn,.16*sn-.05*st2))*sc
                sway=Matrix.Rotation(math.radians(.7*math.sin(w*t-.7)*(1-sc)+sc*(5*math.cos(2*phase-1.1) if not pair else 9*sn)),4,'X')@Matrix.Rotation(math.radians(sc*6*math.sin(phase-.45)),4,'Z')
                M=T(p)@sway@q.to_matrix().to_4x4();arms[n]=(M,k);parts[n]=M
            def arm(h,e,gx):
                z=(e-h).normalized();x=V((1,0,0))+gx*.25;x=(x-z*x.dot(z)).normalized();y=z.cross(x);m=Matrix((x,y,z)).transposed().to_4x4();m.translation=h;return m
            P={'Gun':T((0,0,0))}
            for n,(M,k) in arms.items():
                vis=s.fly(t,M) if s.fly else M;P[n]=vis
                for side,g in s.hands.items():
                    if len(tr)>1 and (side=='Right Arm')!=(k.side>0): continue
                    h=M@V(g);rgt=side=='Right Arm';home=V((.75,2,-1.05)) if rgt else V((.55 if len(tr)==1 else -.75,1.7,-1.4))
                    E=V((1.35,-1.0,-2.0)) if rgt else V((-1.2,-.9,-2.2));e=E+(h-home)*.45;e.y=min(e.y,h.y-.9)
                    P[side]=arm(h,e,M.to_3x3()@V((1,0,0)))
            if s.piston:
                for sd in('left','right'): P[sd+'_piston']=P[sd]@T((0,s.piston(t,sd),0))
            up,pit=s.leap(t) if s.leap else (0,0);sh=shake.step([0]*3,dt)
            head=(sc*(-.05*math.cos(2*phase)),up+sc*.05*S,pit+sh[0]+sc*.45*math.cos(2*phase-.6),sh[1]+sc*.35*S,sh[2]+sc*.8*math.sin(phase-.3))
            out.append(dict(t=t,head=head,dist=dist,sprint=sc,shot=False,parts=P,props={}))
        t0=marks[2][0];return out,dict(len=length,marks=marks,stills=s.stills(marks))
    piston=None
    def stills(s,marks): return s.shown
AT=4.8
def kick(name,f):
    return {'down_left':(-14,16,10),'right':(-4,-24,-9),'left':(-4,24,9),'rise':(14,-14,-10),'over':(-34,0,2),'jab':(-9,6,5),'upper':(22,3,3),'dice':(-9,11,8)}[name] and tuple(x*f for x in {'down_left':(-14,16,10),'right':(-4,-24,-9),'left':(-4,24,9),'rise':(14,-14,-10),'over':(-34,0,2),'jab':(-9,6,5),'upper':(22,3,3),'dice':(-9,11,8)}[name])
def combo(names,rate,force,special=None):
    def plan(s):
        k=Track(s.rest);k.put(AT-.05,*s.rest);hits=[];t=AT;s.shown=[.5,2.8]
        for n in names:
            i=k.arc(t,rate,n);hits.append((i,kick(n,force)));s.shown+=[t+.40*rate,i-.02,t+.80*rate];t+=rate*.98
        k.back(t+.42);t+=1.3;marks=[(0,'Idle'),(1.5,'Sprint'),(3.7,'Stop'),(AT,'Combo')]
        if special: k.put(t-.05,*s.rest);marks.append((t,'Special'));t=special(s,k,t,hits);k.back(t);t+=.5
        marks.append((t,'Idle'));s.shown=(s.shown+[t-.3]*16)[:16] if len(s.shown)<16 else s.shown[:16]
        k.put(t+1,*s.rest);return {s.piece:k},marks,hits,t+.9
    return plan
# ---- the two special attacks that are in the game
def throw(s,k,t,hits):
    i=k.arc(t,.75,'left');a=i-.01;D=1.15;b=a+D
    # the empty hand reaches after it, then takes it back out of the air
    k.k=[x for x in k.k if x[0]<=i+1e-6]
    k.put(i+.18,(-.25,2.4,-.95),(-.5,.8,.3),(-.8,-.5,-.1));k.put(b-.35,(.55,2.3,-.70),(.1,.75,.65),(-.5,.6,-.6));k.put(b-.05,(.65,2.45,-.60),(.15,.75,.65),(-.5,.6,-.6))
    k.put(b+.12,(.95,1.7,-.80),(.55,.35,.75),(-.3,.8,-.3));hits+=[(i,(-6,30,14)),(b,(12,-14,-10))]
    com=V((0,1.6,-.6))
    def fly(tt,M):
        if not a<=tt<=b: return M
        u=(tt-a)/D;c=M@com;v=math.sin(math.pi*u);flat=Matrix.Rotation(0,4,'Z')
        return T(V((-2.2*math.sin(2*math.pi*u),15*v,.55*v)))@T(c)@Matrix.Rotation(-2*math.pi*5*(u if u<1 else 1),4,'Z').inverted()@T(-c)@M
    s.fly=fly;s.shown=s.shown[:8]+[t+.3,a,a+.12,a+.35,a+.7,b-.1,b+.05,b+.2];return b+.65
def slam(s,k,t,hits):
    up=.62;land=t+.30+up
    k.put(t+.22,(.70,1.8,-1.35),(-.2,.6,.75),(0,.8,-.6));k.arc(land-.60*.95,.95,'over',1.06)
    k.k=[x for x in k.k if not(t+.22<x[0]<land-.60*.95+.2)]
    L=k.k[-1];k.k.append((land+.55,L[1]+V((0,0,-.03)),L[2]))
    def leap(tt):
        if tt<t: return 0,0
        if tt<t+.30: u=(tt-t)/.30;return -.55*math.sin(math.pi*u*.5)**2*(1 if u<.75 else (1-u)/.25),0
        if tt<land: u=(tt-t-.30)/up;return 4*3.4*u*(1-u),-9*math.sin(math.pi*u*.5)**2
        u=(tt-land);return -.95*math.exp(-5*u)*math.sin(min(9*u,math.pi)),-9*math.exp(-6*u)
    s.leap=leap;hits+=[(t+.30,(16,0,0)),(land,(-70,8,22)),(land+.07,(30,-10,-26))]
    s.shown=s.shown[:8]+[t+.2,t+.45,t+.6,t+.75,land-.03,land+.06,land+.3,land+.7];return land+1.15
def pairplan(steps,force):
    def plan(s):
        R,L=Track(s.rest,1),Track(s.rest,-1);tr={'right':R,'left':L};hits=[];s.shown=[.5,2.8];s.fired=[]
        for k in tr.values(): k.put(AT-.05,*s.rest)
        free={'right':AT-.05,'left':AT-.05};t=AT
        for who,n,rate,adv in steps:
            for w in(('right','left') if who=='both' else (who,)):
                k=tr[w]
                if t+.02>free[w]+.35: k.put(t,*s.rest)
                i=k.arc(t,rate,n);free[w]=t+.92*rate;s.fired.append((w,i));f=kick(n,force);sg=1 if w=='right' else -1
                hits.append((i,(f[0],f[1]*sg if who!='both' else 0,f[2]*sg if who!='both' else 0)))
                nxt=[q for q in steps[steps.index((who,n,rate,adv))+1:] if q[0] in(w,'both')]
                if not nxt or adv>.75*rate: k.back(t+rate*.92+.32);free[w]=t+rate*.92+.32
            s.shown+=[t+.40*rate,i-.01,t+.8*rate];t+=adv
        t+=.7
        for k in tr.values(): k.back(max(t,k.k[-1][0]+.2));k.k.sort(key=lambda x:x[0]);k.k.append((t+3,k.k[-1][1],k.k[-1][2]))
        s.shown=(s.shown+[t]*16)[:16];return tr,[(0,'Idle'),(1.5,'Sprint'),(3.7,'Stop'),(AT,'Combo'),(t,'Idle')],hits,t+1.3
    return plan
UPR=Matrix.Rotation(math.radians(-90),4,'X') # scythe and hammer are modelled standing up
MD='/mnt/project-files/assets/overhaul/melee/'
def two(name,title,grip,gap,rest,plan,quick=6.5,turn=None,path=None,run=((.70,1.75,-1.30),(-.62,.55,.60),(.1,.6,-.7))):
    m=T(-V(grip))@(turn or Matrix.Identity(4));g=Melee(name,title,mat0={'all':m},hands={'Right Arm':(0,0,0),'Left Arm':(0,-gap,0)},rest=rest,plan=plan,quick=quick,run=run,piece='Gun')
    if path: g.path=MD+path
    return g
AXE=((.80,2.05,-1.15),(-.22,.50,.85),(-.1,.85,-.5));SW=((.55,2.0,-1.25),(-.16,.62,.77),(0,.75,-.65))
MELEE=[
 two('pitchfork','Field Axe',(0,-.75,.33),.72,AXE,combo(['down_left','right','over'],.62,.8),8),
 two('bloodmoon','Bloodmoon',(0,.10,0),1.05,((.85,2.25,-1.35),(-.30,.42,.86),(-.75,.6,-.1)),combo(['left','right'],.72,1.0,throw),6.2,UPR),
 two('stormbell','Stormbell',(0,-.45,0),.95,((.85,2.05,-1.35),(-.12,.45,.88),(-.3,.85,-.4)),combo(['down_left','right'],.90,1.4,slam),5.6,UPR),
 two('katana','Katana',(0,-.55,.33),.80,SW,combo(['down_left','rise','left','over'],.50,.7),9,path='W_KATANA.glb'),
 two('broadsword','Broadsword',(0,-.65,.33),.72,SW,combo(['left','right','over'],.78,1.1),6.4,path='W_BROADSWORD.glb'),
 two('battleaxe','Battle Axe',(0,-.65,.33),.85,AXE,combo(['down_left','right','over'],.80,1.25),6,path='W_BATTLEAXE.glb'),
]
def pair(name,title,**k):
    g=Melee(name,title,path=MD+f'W_{name.upper()}.glb',**k);return g
MELEE+=[
 pair('hedgefang','Hedgefang',mat0=dict(right=T((-.9,.05,0)),left=T((.9,.05,0))),hands={'Right Arm':(0,0,0),'Left Arm':(0,0,0)},rest=((.80,2.05,-.95),(-.28,.85,.42),(-.15,.3,-.9)),run=((.85,1.65,-1.10),(-.35,.75,.5),(0,.4,-.9)),quick=9,moving=('left','right'),
  plan=pairplan([('right','dice',.46,.27),('left','dice',.46,.30),('right','left',.46,.27),('left','left',.46,.42),('both','dice',.62,.62)],.8)),
 pair('backfire','Backfire',mat0=dict(right=T((-.9,.30,0)),left=T((.9,.30,0))),hands={'Right Arm':(0,0,0),'Left Arm':(0,0,0)},rest=((1.0,2.15,-1.25),(-.16,.95,.22),(0,.2,-1)),run=((1.05,1.75,-1.35),(-.2,.85,.35),(0,.3,-.9)),quick=9,moving=('left','right','left_piston','right_piston'),alias=dict(left_glow='left',right_glow='right'),
  plan=pairplan([('right','jab',.46,.30),('left','jab',.46,.36),('right','upper',.60,.55),('both','jab',.70,.70)],1.2)),
]
def ram(g):
    def f(t,sd):
        for w,i in g.fired:
            if w==sd and -.03<=t-i<.35: u=t-i+.03;return .55*min(1,u/.04)*(1 if u<.08 else math.exp(-9*(u-.08)))
        return 0
    return f
MELEE[-1].piston=ram(MELEE[-1])
