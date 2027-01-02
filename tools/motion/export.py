import sys,os,math
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import anim,guns,crate
from guns import R,Gun,V,T,X,Y,add,around,LE,RE,AWAY,Matrix,KNOB,BAX
def f(x): s='%.3f'%x; s=s.rstrip('0').rstrip('.'); return '0' if s in('-0','') else s.replace('0.','.',1) if s.startswith('0.') else s.replace('-0.','-.',1) if s.startswith('-0.') else s
def vec(v): return 'V('+','.join(f(a) for a in v)+')'
def keys(k):
    k=sorted(k,key=lambda q:q[0]);out=[]
    for t,v in k:
        v=V(list(v)+[0]*(3-len(v)));
        if out and abs(out[-1][0]-t)<1e-6: out[-1]=(t,v)
        else: out.append((t,v))
    return '{'+','.join('{%s,%s}'%(f(t),vec(v)) for t,v in out)+'}'
def hand(k): return '{'+','.join('{%s,"%s",%s}'%(f(t),w,vec(v)) for t,w,v in k)+'}'
def prog(r):
    if not r.len: r.len=max(k[0] for k in r.pos)
    s='{len=%s,pos=%s,rot=%s,L=%s,R=%s,le=%s,re=%s'%(f(r.len),keys(r.pos),keys(r.rot),hand(r.L),hand(r.R),keys(r.le),keys(r.re))
    s+=',hits={'+','.join('{%s,%s,%s}'%(f(h),vec(p),vec(a)) for h,p,a in sorted(r.hits,key=lambda q:q[0]))+'}'
    s+=',p={'+','.join(n+'='+piece(k) for n,k in r.p.items())+'}'
    if r.props:
        q=[]
        for kind,iv in r.props:
            z=[]
            for a,b,mode,v in iv:
                if mode in('hand','rhand'): w=vec(v)
                elif mode=='drop': w=vec(v[0])+','+vec(v[1])
                else: w=keys([(a+(b-a)*i/8,v(a+(b-a)*i/8).translation) for i in range(9)])
                z.append('{%s,%s,"%s",%s}'%(f(a),f(b),mode,w))
            q.append('{"%s",%s}'%(kind,','.join(z)))
        s+=',props={'+','.join(q)+'}'
    if hasattr(r,'shown'): s+=',shown='+f(r.shown)
    return s+'}'
def piece(k):
    if 'pos' not in k: return '{out={%s,%s},hand={%s,%s},seat=%s,rest=%s}'%(*map(f,k['out']),*map(f,k['from_hand']),vec(k['seat']),vec(k['rest']))
    s='{pos='+keys(k['pos'])
    if 'rot' in k: s+=',piv='+vec(k['piv'])+',rot='+keys(k['rot'])
    return s+'}'
def ak(g):
    A=anim;r=R(g);w={'g':'g','m':'mag','h':'slide'}
    r.pos,r.rot=A.G_POS,A.G_ROT;r.p['mag']=dict(piv=A.HINGE,pos=A.M_POS,rot=A.M_TIP);r.p['slide']=dict(pos=[(t,(0,v,0)) for t,v in A.RACK])
    r.L=[(t,w[a],v) for t,(a,v) in A.L_IN+A.L_OUT];r.R=[(0,'g',A.GRIP)]+[(t,w[a],v) for t,(a,v) in A.R_IN+A.R_OUT]
    i=next(i for i,k in enumerate(r.R) if k[0]==1.67);r.R[i]=(1.67,'slide',r.R[i][2])
    r.le,r.re,r.hits,r.len=A.L_ELB,A.R_ELB,A.HITS,A.RL;return r
def cut(g,r,t,left):
    """the same reload without what comes after the magazine is home"""
    q=R(g)
    for n in('pos','rot','L','R','le','re'): setattr(q,n,[k for k in getattr(r,n) if k[0]<=t+1e-6])
    q.hits=[h for h in r.hits if h[0]<=t+1e-6];q.p={n:k for n,k in r.p.items() if n=='mag'}
    if q.R[-1][1]!='g' or (q.R[-1][2]-g.grip).length>.01: q.R=[(0,'g',g.grip)]
    q.L+=[(t+.13,'g',(g.left+left)/2+V((-.22,0,-.24))),(t+.30,'g',g.left+V((0,0,-.03))),(t+.38,'g',g.left)]
    return q.end(t+.78)
husk=Gun('husker','ak',anim.GRIP,anim.GUARD,mag=(0,.62,-.74));guns.MAKE['ak']=ak
ALL=[husk]+guns.GUNS+crate.CRATE
O={}
for l in open(sys.argv[1]): n,a,b,c=l.split();O[n]=(float(a),float(b),float(c))
out=[];info=[]
for g in ALL:
    r=guns.MAKE[g.kind](g);q=None;full=None
    if g.kind in('pump','lever'): full='shells={'+','.join(prog(guns.shells(g,n)) for n in range(1,7))+'}';r=guns.shells(g,6);info.append((g.name,'1 shell',guns.shells(g,1).len,'6',r.len))
    else:
        full='full='+prog(r)
        if g.kind=='ak': q=cut(g,r,1.44,V(anim.MAGG))
        elif g.kind=='rifle': q=cut(g,r,1.34*g.slow,V(g.mag))
        elif g.kind=='pistol': q=cut(g,r,1.10,V(g.mag))
        if q:
            # an empty pistol's slide is open, with a round left it is shut
            full+=',quick='+prog(q)
        info.append((g.name,g.kind,round(r.len,2),'quick',round(q.len,2) if q else None))
    cy=None;b=.24
    if g.kind in('pump','lever','bolt'):
        cy=R(g)
        if g.kind=='pump':
            cy.p['pump']=dict(pos=[(0,(0,0,0)),(b,(0,0,0)),(b+.11,(0,-.42,0)),(b+.14,(0,-.42,0)),(b+.24,(0,0,0)),(99,(0,0,0))]);cy.L=[(0,'pump',g.left)];cy.hits=[(b+.11,(0,-.8,0),(36,0,-20)),(b+.24,(0,1.3,0),(-62,6,30))]
            cy.gun((b,(0,0,.02),(3,1,-3)),(b+.12,(-.02,-.10,.05),(8,2,-9)),(b+.45,(0,0,0),(0,0,0)))
        elif g.kind=='lever': guns.swing(cy,b);cy.gun((b,(0,0,.02),(3,1,-2)),(b+.14,(-.02,-.06,.08),(10,2,-8)),(b+.48,(0,0,0),(0,0,0)))
        else:
            kn=add(KNOB,.10,-.06,-.10)
            cy.R+=[(.20,'g',g.grip),(.29,'g',(g.grip+kn)/2+V((.24,-.05,.02))),(.38,'bolt',kn),(.80,'bolt',kn),(.88,'g',(g.grip+kn)/2+V((.22,-.08,0))),(.98,'g',g.grip)]
            cy.re+=[(.2,RE),(.38,(1.15,-.5,-2.9)),(.8,(1.15,-.5,-2.9)),(1,RE)]
            cy.p['bolt']=dict(piv=BAX,pos=[(0,(0,0,0)),(.47,(0,0,0)),(.57,(0,-.52,0)),(.61,(0,-.52,0)),(.70,(0,0,0)),(99,(0,0,0))],rot=[(0,(0,0)),(.39,(0,0)),(.46,(0,-58)),(.71,(0,-58)),(.78,(0,0)),(99,(0,0))])
            cy.gun((.32,(-.10,.34,.05),(3,5,-9)),(.57,(-.13,.30,.08),(8,7,-14)),(.72,(-.12,.36,.05),(2,6,-9)),(1.08,(0,0,0),(0,0,0)))
            cy.hits=[(.46,(0,0,.3),(10,0,-18)),(.57,(0,-.8,0),(28,0,-12)),(.70,(0,1.1,0),(-52,4,14)),(.78,(0,0,-.4),(-16,0,24))]
            cy.props=[('case',[(.56,1.2,'drop',(V((.12,-.05,.34)),V((3.2,-.6,2.6))))])]
        full+=',cycle='+prog(cy)
    if g.kind=='bow':
        # draw: follows the trigger. next: after a shot. last: after a shot with no arrow left to nock
        full+=',draw='+prog(crate.bowdraw(g))+',next='+prog(crate.bownext(g))
        full+=',last='+prog(g.extra([1.0])[1][1])
    rp,rr=(g.run if hasattr(g,'run') else ((-.62,-.12,-.10),(-9,46,17)) if g.long else ((-.26,-.42,-.02),(34,24,-4)) if g.left.y<.5 else ((-.34,-.20,-.16),(12,32,8)))
    out.append('M.%s={kind="%s",slow=%s,zero=%s,grip=%s,left=%s,hip=%s,hipr=%s,run=%s,runr=%s,re=%s,kick=%s,long=%s,auto=%s,%s}'%(g.name,g.kind,f(getattr(g,'slow',1) or 1),vec(O['W_'+g.name.upper()]),vec(g.grip),vec(g.left),vec(g.hip),vec(g.hipr),vec(rp),vec(rr),vec(getattr(g,'RE',RE)),f(g.kick),str(bool(g.long)).lower(),str(bool(g.auto and g.kick<1.6)).lower(),full))
# ---- blows: an arc of melee.py from START on, so that it lands soon after the click. The hands' spring joins it to whatever came before
import melee
def dirs(q): m=q.to_matrix();return V(m@V((0,1,0))),V(m@V((0,0,-1)))
def blow(g,name,rate,force=1,start=.16,big=1,tail=None,hold=.42):
    k=melee.Track(g.rest);k.k=[];hit=k.arc(-start*rate,rate,name,big);end=(.92-start)*rate
    if tail: k.k=[q for q in k.k if q[0]<=hit+1e-6];k.k+=[q for t in tail for q in [put(g,t[0]+hit,*t[1:])]];end=k.k[-1][0]
    K=[q for q in k.k if q[0]>=0]
    if hold is not None: K.append(put(g,end+hold,*g.rest))
    return swing(K,hit,melee.kick(name,force))
def put(g,t,p,d,e): k=melee.Track(g.rest);k.k=[];k.put(t,p,d,e);return k.k[0]
def swing(K,hit,kick):
    s='{len=%s,hit=%s,kick=%s'%(f(K[-1][0]),f(hit),vec(kick))
    for n,h in(('pos',lambda q:q[1]),('d',lambda q:dirs(q[2])[0]),('e',lambda q:dirs(q[2])[1])): s+=','+n+'='+keys([(q[0],h(q)) for q in K])
    return s+'}'
for g in melee.MELEE[:6]:
    names,rate,force={'pitchfork':(['down_left','right','over'],.62,.8),'bloodmoon':(['left','right'],.72,1.0),'stormbell':(['down_left','right'],.90,1.4),
        'katana':(['down_left','rise','left','over'],.50,.7),'broadsword':(['left','right','over'],.78,1.1),'battleaxe':(['down_left','right','over'],.92,1.35)}[g.name]
    x=',combo={'+','.join(blow(g,n,rate,force) for n in names)+'}'
    if g.name=='bloodmoon': # let go, the empty hand reaches after it, and takes it out of the air .95 s later
        D=.95;x+=',special='+blow(g,'left',.60,1.2,.2,tail=[(.18,(-.25,2.4,-.95),(-.5,.8,.3),(-.8,-.5,-.1)),(D-.35,(.55,2.3,-.70),(.1,.75,.65),(-.5,.6,-.6)),(D-.05,(.65,2.45,-.60),(.15,.75,.65),(-.5,.6,-.6)),(D+.12,(.95,1.7,-.80),(.55,.35,.75),(-.3,.8,-.3))],hold=.5)
    if g.name=='stormbell': # raised while in the air, brought down on landing
        up=put(g,.22,(.70,1.8,-1.35),(-.2,.6,.75),(0,.8,-.6));t=melee.Track(g.rest);t.k=[];t.arc(-.40*.95,.95,'over',1.06);w=min(t.k,key=lambda q:abs(q[0]))
        x+=',raise='+swing([up,(.45,w[1],w[2]),(3,w[1],w[2])],9,(8,0,0))
        t=melee.Track(g.rest);t.k=[];t.arc(0,.95,'over',1.06);L=t.k[-1]
        x+=',special='+blow(g,'over',.95,2.0,.42,1.06,tail=[(.08*.95,*[t.k[4][1]],*dirs(t.k[4][2])),(.20*.95,L[1],*dirs(L[2])),(.75,L[1]+V((0,0,-.03)),*dirs(L[2]))],hold=.5)
    m=dict(grip={'pitchfork':(0,-.75,.33),'bloodmoon':(0,.10,0),'stormbell':(0,-.45,0)}.get(g.name) or -g.mat0['all'].translation,gap=-g.hands['Left Arm'][1])
    def pose(q): a=put(g,0,*q);return '{%s,%s,%s}'%(vec(a[1]),*map(vec,dirs(a[2])))
    out.append('M.%s={kind="melee",zero=%s,grip=%s,left=V(0,%s,0),upright=%s,quick=%s,rest=%s,run=%s%s}'%(g.name,vec(O['W_'+g.name.upper()]),vec(m['grip']),f(-m['gap']),str(g.name in('bloodmoon','stormbell')).lower(),f(g.quick),pose(g.rest),pose(g.run),x))
# pairs: one blow for one hand or both. Written for the right hand, Client.Hands mirrors it for the left. rate: as in the plans of melee.py
PAIRS=dict(hedgefang=(.8,[('right','dice',.46),('left','dice',.46),('right','left',.46),('left','left',.46),('both','dice',.62)]),
 backfire=(1.2,[('right','jab',.46),('left','jab',.46),('right','upper',.60),('both','jab',.70)]))
for g in melee.MELEE[6:]:
    force,steps=PAIRS[g.name];z=V(O['W_'+g.name.upper()])
    def pose(q): a=put(g,0,*q);return '{%s,%s,%s}'%(vec(a[1]),*map(vec,dirs(a[2])))
    x=',combo={'+','.join('{who="%s",'%who+blow(g,n,rate,force)[1:] for who,n,rate in steps)+'}'
    if g.piston: x+=',ram=.55' # how far the fists shoot out
    out.append('M.%s={kind="melee",pair=true,zero=%s,grip=%s,left=V(0,0,0),upright=false,quick=%s,rest=%s,run=%s%s}'%(g.name,vec(z),vec(-g.mat0['right'].translation),f(g.quick),pose(g.rest),pose(g.run),x))
head='''-- GENERATED from the animation files (anim.py, guns.py, crate.py, melee.py) by export.py. Don't edit by hand: change those and run it again.
-- First person motion as numbers, played by Client.Hands. x right, y forward, z up, in studs and seconds.
-- zero: from the model's pivot to the space the motion is written in (in the model's own axes).
local V=Vector3.new
local M={}
'''
open(sys.argv[2],'w',newline='\n').write(head+'\n'.join(out)+'\nreturn M\n')
for i in info: print(*i)
