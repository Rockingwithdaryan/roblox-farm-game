# First person R6 animation: every pose at 60 fps, in camera space (x right, y forward, z up, studs)
import math
from mathutils import Matrix, Vector, Euler
FPS=60
V=Vector
def rot(p,y,r): # pitch up, yaw to the left, roll (top to the right), degrees
    return (Matrix.Rotation(math.radians(y),4,'Z')@Matrix.Rotation(math.radians(p),4,'X')@Matrix.Rotation(math.radians(r),4,'Y'))
def pchip(keys,t):
    """flows through the keys without stopping at each one (stops only where the direction turns)"""
    n=len(keys)
    if t<=keys[0][0]: return keys[0][1]
    if t>=keys[-1][0]: return keys[-1][1]
    i=next(k for k in range(n-1) if t<keys[k+1][0])
    vec=isinstance(keys[0][1],(Vector,tuple,list))
    if vec: return V([_p([(k[0],k[1][c]) for k in keys],i,t) for c in range(len(keys[0][1]))])
    return _p(keys,i,t)
def _p(k,i,t):
    n=len(k)
    def d(j): return (k[j+1][1]-k[j][1])/(k[j+1][0]-k[j][0])
    def m(j):
        if j==0 or j==n-1: return 0.0
        a,b=d(j-1),d(j)
        if a*b<=0: return 0.0
        h0,h1=k[j][0]-k[j-1][0],k[j+1][0]-k[j][0]
        w1,w2=2*h1+h0,h1+2*h0
        return (w1+w2)/(w1/a+w2/b)
    h=k[i+1][0]-k[i][0];u=(t-k[i][0])/h
    return (2*u**3-3*u**2+1)*k[i][1]+(u**3-2*u**2+u)*h*m(i)+(-2*u**3+3*u**2)*k[i+1][1]+(u**3-u**2)*h*m(i+1)
class Spring:
    def __init__(s,n,f,z): s.x=[0.0]*n;s.v=[0.0]*n;s.w=2*math.pi*f;s.z=z
    def step(s,target,dt,sub=4):
        h=dt/sub
        for _ in range(sub):
            for i in range(len(s.x)):
                s.v[i]+=(s.w*s.w*(target[i]-s.x[i])-2*s.z*s.w*s.v[i])*h; s.x[i]+=s.v[i]*h
        return s.x
# ---- the AK in its own space
GRIP=V((0,-.33,-.42)); GUARD=V((-.15,1.22,-.27)); HANDLE=V((.50,.42,.29)); MAGG=V((0,.62,-.74)); HINGE=V((0,.86,-.16))
HIP=V((.76,2.08,-.80)); HIPR=(1.0,1.5,-1.5)
# ---- the reload, seconds from its start
RL=2.75
G_POS=[(0,(0,0,0)),(.10,(.01,-.03,-.05)),(.34,(-.17,-.10,.20)),(.52,(-.19,-.08,.17)),(.80,(-.15,-.10,.23)),(1.10,(-.17,-.09,.19)),(1.36,(-.18,-.07,.22)),(1.60,(-.20,-.02,.16)),(1.84,(-.22,-.12,.12)),(1.96,(-.20,-.02,.12)),(2.30,(-.02,.02,-.03)),(2.75,(0,0,0))]
G_ROT=[(0,(0,0,0)),(.12,(-2,1,3)),(.38,(15,7,27)),(.55,(12,5,23)),(.84,(17,8,30)),(1.12,(14,6,26)),(1.36,(16,7,28)),(1.66,(11,15,-19)),(1.84,(15,17,-24)),(1.96,(8,14,-18)),(2.32,(-2,-1,2)),(2.75,(0,0,0))]
# magazine: how far it is from its place in the gun, and how it is tipped round its front lip
M_POS=[(0,(0,0,0)),(.40,(0,0,0)),(.50,(0,.03,-.05)),(.58,(-.05,.10,-.42)),(.74,(-.55,-.35,-1.7)),(.88,(-.9,-.8,-2.7)),(.96,(-.8,-.7,-2.6)),(1.12,(-.28,-.06,-1.0)),(1.24,(-.03,.04,-.20)),(1.30,(0,.02,-.05)),(1.37,(0,0,0)),(3,(0,0,0))]
M_TIP=[(0,(0,0)),(.40,(0,0)),(.50,(27,0)),(.60,(34,6)),(.88,(10,35)),(.96,(14,-14)),(1.14,(30,-7)),(1.27,(27,0)),(1.37,(0,0)),(3,(0,0))]
HOLD=(.38,1.44)
RACK=[(0,0),(1.71,0),(1.84,-.36),(1.885,-.36),(1.925,0),(3,0)]
RHOLD=(1.67,1.885)
HITS=[(.41,(0,0,.25),(16,0,-14)),(.50,(0,0,-.5),(-55,0,20)),(1.27,(0,0,.5),(28,0,-18)),(1.36,(0,0,1.7),(105,-20,-60)),(1.84,(0,-.7,0),(30,0,-25)),(1.925,(0,1.5,-.2),(-95,10,50))]
L_IN=[(0,('g',GUARD)),(.09,('g',GUARD+V((-.05,-.02,-.06)))),(.22,('g',V((-.30,.92,-.72)))),(.38,('m',MAGG))]
L_OUT=[(1.44,('m',MAGG)),(1.56,('g',V((-.22,.92,-.72)))),(1.72,('g',GUARD+V((0,0,-.03)))),(1.80,('g',GUARD))]
R_IN=[(1.38,('g',GRIP)),(1.46,('g',GRIP+V((.14,-.03,.02)))),(1.57,('g',V((.74,.0,-.05)))),(1.67,('g',HANDLE+V((.13,-.10,-.17))))]
R_OUT=[(1.885,('h',HANDLE+V((.13,-.10,-.17)))),(1.95,('g',HANDLE+V((.26,-.46,-.14)))),(2.07,('g',V((.30,-.42,-.22)))),(2.19,('g',GRIP))]
L_ELB=[(0,(-1.15,-.9,-2.0)),(.38,(-1.35,.1,-2.35)),(.9,(-1.5,-.2,-2.6)),(1.25,(-1.3,.2,-2.4)),(1.75,(-1.15,-.9,-2.0)),(3,(-1.15,-.9,-2.0))]
R_ELB=[(0,(1.15,-1.1,-1.75)),(1.4,(1.15,-1.1,-1.75)),(1.68,(1.45,-.35,-2.7)),(1.9,(1.45,-.5,-2.7)),(2.2,(1.15,-1.1,-1.75)),(3,(1.15,-1.1,-1.75))]
def simulate(length,sprints=(),shots=(),reloads=(),speed=24):
    """-> list of frames: dict of 4x4 matrices in camera space, plus the camera's own shake"""
    out=[];dt=1/FPS
    sway=Spring(6,2.6,.62); jolt=Spring(6,5.2,.34); sp=Spring(1,2.3,.80); shake=Spring(3,4.2,.42); follow=Spring(6,4.6,.62)
    phase=0;dist=0
    for f in range(int(round(length*FPS))):
        t=f*dt
        run=1.0 if any(a<=t<b for a,b in sprints) else 0.0
        s=sp.step([run],dt)[0]; sc=max(0,min(1,s))
        phase+=dt*2*math.pi/.66*(.25+.75*sc); dist+=speed*sc*dt
        for q in shots:
            if abs(t-q)<dt/2:
                k=(math.sin(q*91.7),math.cos(q*57.3))
                jolt.v[1]-=6.4; jolt.v[2]+=.7; jolt.v[3]+=62; jolt.v[4]+=16*k[0]; jolt.v[5]+=46*k[1]
                shake.v[0]+=11; shake.v[1]+=5*k[0]; shake.v[2]+=9*k[1]
        r0=next((a for a in reloads if a<=t<a+RL),None); r=t-r0 if r0 is not None else None
        if r is not None:
            for h,p,a in HITS:
                if abs(r-h)<dt/2:
                    for i in range(3): jolt.v[i]+=p[i]; jolt.v[i+3]+=a[i]
                    shake.v[0]+=a[0]*.07; shake.v[2]+=a[2]*.10
        # idle: slow breath, the turn trails the lift
        w=2*math.pi/4
        b=[.006*math.sin(w*t*.5+.6),.004*math.sin(w*t+.3),.016*math.sin(w*t),.55*math.sin(w*t-.7),.35*math.sin(w*t*.5),.6*math.sin(w*t*.5-.5)]
        # sprint: figure of eight. One step each half turn, the landing sharper than the lift
        S,C=math.sin(phase),math.cos(phase); st=math.cos(2*phase-.35); st2=st+.22*math.cos(4*phase-.9)
        tgt=[sc*.165*S,sc*(.05*math.cos(2*phase)-.02),sc*(-.092*st2),sc*(4.6*math.cos(2*phase-1.1)),sc*7.5*math.sin(phase-.45),sc*(8.5*math.sin(phase-.7))]
        sw=[b[i]*(1-.7*sc)+tgt[i] for i in range(6)]
        # poses
        P=V(pchip(G_POS,r)) if r is not None else V((0,0,0)); R=V(pchip(G_ROT,r)) if r is not None else V((0,0,0))
        fx=follow.step([*P,*R],dt)
        # leaving a run overshoots a little through the spring in s
        run_p=V((-.62,-.12,-.10)); run_r=(-9,46,17)
        arc=4*sc*(1-sc)
        pos=HIP+run_p*s+V((0,0,-.10*arc))+V(fx[:3])+V(sw[:3])+V(jolt.step([0]*6,dt)[:3])
        rr=[HIPR[i]+run_r[i]*s+fx[3+i]+sw[3+i]+jolt.x[3+i] for i in range(3)]
        rr[2]+=9*arc
        piv=GRIP+V((0,-.35,.2))
        gun=Matrix.Translation(pos+piv)@rot(*rr)@Matrix.Translation(-piv)
        # moving parts
        mag=Matrix.Identity(4); slide=0.0
        if r is not None:
            mp,mt=V(pchip(M_POS,r)),pchip(M_TIP,r)
            mag=Matrix.Translation(mp+HINGE)@Matrix.Rotation(math.radians(mt[1]),4,'Y')@Matrix.Rotation(math.radians(mt[0]),4,'X')@Matrix.Translation(-HINGE)
            slide=pchip(RACK,r)
        for q in shots:
            if 0<=t-q<.075: slide=min(slide,-.34*math.sin(math.pi*(t-q)/.075))
        def at(q):
            k,p=q
            return gun@(mag@p if k=='m' else p+V((0,slide,0)) if k=='h' else p)
        lh,rh=at(('g',GUARD)),at(('g',GRIP))
        le,re=V(L_ELB[0][1]),V(R_ELB[0][1])
        if r is not None:
            le,re=V(pchip(L_ELB,r)),V(pchip(R_ELB,r))
            if r<HOLD[0]: lh=pchip([(k,at(q)) for k,q in L_IN],r)
            elif r<HOLD[1]: lh=at(('m',MAGG))
            elif r<L_OUT[-1][0]: lh=pchip([(k,at(q)) for k,q in L_OUT],r)
            if R_IN[0][0]<r<RHOLD[0]: rh=pchip([(k,at(q)) for k,q in R_IN],r)
            elif RHOLD[0]<=r<RHOLD[1]: rh=at(('h',HANDLE+V((.13,-.10,-.17))))
            elif RHOLD[1]<=r<R_OUT[-1][0]: rh=pchip([(k,at(q)) for k,q in R_OUT],r)
        le=le+V((sw[0]*.5,0,sw[2]*.6))+V((.25,-.1,.15))*sc; re=re+V((sw[0]*.5,0,sw[2]*.6))+V((.05,0,-.05))*sc
        gx=(gun.to_3x3()@V((1,0,0)))
        def arm(h,e):
            z=(e-h).normalized(); x=(gx*.6+V((.6,0,0))); x=(x-z*x.dot(z)).normalized(); y=z.cross(x)
            m=Matrix((x,y,z)).transposed().to_4x4(); m.translation=h; return m
        shk=shake.step([0]*3,dt)
        head=(sc*(-.05*math.cos(2*phase)),sc*.05*S,shk[0]+sc*.45*math.cos(2*phase-.6),shk[1]+sc*.35*S,shk[2]+sc*.8*math.sin(phase-.3))
        out.append(dict(t=t,gun=gun,mag=gun@mag,slide=gun@Matrix.Translation((0,slide,0)),larm=arm(lh,le),rarm=arm(rh,re),head=head,dist=dist,sprint=sc,shot=any(0<=t-q<.034 for q in shots)))
    return out
# the film: idle, run, stop, a burst, reload, idle
SHOTS=[7.3+i*.1 for i in range(9)]
FILM=dict(length=12.6,sprints=[(2.6,6.0)],shots=SHOTS,reloads=[8.55])
