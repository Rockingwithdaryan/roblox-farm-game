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
head='''-- GENERATED from the animation files (anim.py, guns.py, crate.py) by export.py. Don't edit by hand: change those and run it again.
-- First person motion as numbers, played by Client.Hands. x right, y forward, z up, in studs and seconds.
-- zero: from the model's pivot to the space the motion is written in (in the model's own axes).
local V=Vector3.new
local M={}
'''
open(sys.argv[2],'w',newline='\n').write(head+'\n'.join(out)+'\nreturn M\n')
for i in info: print(*i)
