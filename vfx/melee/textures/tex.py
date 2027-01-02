# slash textures. Slash strips: u (left to right) = tail to head, v (top to bottom) = outer edge to inner edge. White, tinted in Roblox.
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, zoom
rng=np.random.default_rng(4)
def sm(a,b,x): t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
def save(n,a,rgb=None):
    a=np.clip(a,0,1); h,w=a.shape
    im=np.ones((h,w,4)); 
    if rgb is not None: im[...,:3]=np.clip(rgb,0,1)
    im[...,3]=a
    Image.fromarray((im*255).astype('uint8')).resize((w//2,h//2),Image.LANCZOS).save(n+'.png')
def noise1(h,w,ny,nx):  # streaks: long in u
    g=rng.random((ny,nx)); z=zoom(g,(h/ny,w/nx),order=1)[:h,:w]; return z
W,H=2048,512
u,v=np.meshgrid((np.arange(W)+.5)/W,(np.arange(H)+.5)/H)
def strip(name,thick,rough,streaks,edge,cut):
    # outer boundary hugs v=.06, inner boundary swells toward the head, then snaps shut
    prof=sm(0,.78,u)**.8*(1-sm(.9,1,u)**1.5)
    inner=.08+thick*prof
    st=noise1(H,W,streaks,6)*.6+noise1(H,W,streaks*3,14)*.4
    inner2=inner*(1-rough*st*(1-u*.35))+.0
    outer=.055+.0*u
    body=sm(outer-.012,outer+.012,v)*(1-sm(inner2-.02,inner2+.01,v))
    # torn streaks trailing at the tail, in hard steps so it reads as drawn
    d=np.clip((v-outer)/np.maximum(inner-outer,1e-3),0,1)
    tear=(st>(.15+cut*(1-u)*1.1+d*.25)).astype(float); tear=gaussian_filter(tear,(1,3))
    tone=np.where(d<.28,1,np.where(d<.62,.72,.42))
    tone=gaussian_filter(tone,2)
    a=body*tone*(.25+.75*tear)*sm(0,.25,u)
    save(name,a)
    # hot edge, only the outer rim
    e=np.exp(-((v-outer-.02-edge*prof)/(.008+edge*prof*.9))**2)*sm(.05,.6,u)*(1-sm(.95,1,u))
    save(name+'_edge',e)
strip('slash_clean',.72,.35,26,.035,.55)
strip('slash_heavy',.9,.6,11,.07,.75)
strip('slash_thin',.42,.25,40,.03,.5)
S=1024
x,y=np.meshgrid((np.arange(S)+.5)/S*2-1,(np.arange(S)+.5)/S*2-1); r=np.hypot(x,y); th=np.arctan2(y,x)
# cut line: a long slit with a hot middle
hw=.055*np.clip(1-np.abs(x)/.97,0,1)**.8
a=1-sm(hw*.6,hw+.006,np.abs(y)); g=np.exp(-(np.abs(y)/(hw*2.4+.004))**2)*.45*(np.abs(x)<.97)
save('cut_line',np.maximum(a,g))
# chunky hit star 2x2 flipbook: four different ones
def star(n,seed,inner):
    q=np.random.default_rng(seed); s=512
    X,Y=np.meshgrid((np.arange(s)+.5)/s*2-1,(np.arange(s)+.5)/s*2-1); R=np.hypot(X,Y); T=np.arctan2(Y,X)
    out=np.zeros((s,s))
    for i in range(n):
        c=2*np.pi*i/n+q.uniform(-.22,.22); L=q.uniform(.55,.95) if i%2 else q.uniform(.8,.96); w=q.uniform(.09,.15)
        da=np.angle(np.exp(1j*(T-c))); al=R*np.cos(da); ac=np.abs(R*np.sin(da))
        hw=np.where(al<L*.25,w*al/(L*.25+1e-6),w*(1-(al-L*.25)/(L*.75)))
        out=np.maximum(out,(1-sm(hw-.012,hw+.012,ac))*(al>0)*(np.cos(da)>0))
    out=np.maximum(out,1-sm(inner-.02,inner+.02,R))
    return out
t=np.block([[star(8,1,.2),star(7,2,.22)],[star(9,3,.18),star(6,5,.2)]]); save('hit_star_2x2',t)
# broken ring, drawn, thicker on one side
ang=.5+.5*np.cos(th-.6); wid=.03+.1*ang
n=np.interp((th+np.pi)/(2*np.pi),np.linspace(0,1,41),np.r_[q:=rng.random(40),q[0]])
a=(1-sm(.93-.02,.93,r))*sm(.93-wid*(1-.5*n)-.02,.93-wid*(1-.5*n)+.01,r)*(n>.18)
save('punch_ring',gaussian_filter(a,2))
# chips 2x2: angular bits; leaf 2x2
def poly(p,s=512):
    from PIL import ImageDraw
    im=Image.new('L',(s,s)); ImageDraw.Draw(im).polygon([((a+1)*s/2,(b+1)*s/2) for a,b in p],fill=255); return np.array(im)/255
def shade(p,k):
    a=poly(p); s=512; X,Y=np.meshgrid(np.linspace(-1,1,s),np.linspace(-1,1,s)); return a,np.where(X*k+Y*.6<0,1,.68)
cs=[([(-.7,-.2),(-.1,-.7),(.6,-.3),(.5,.4),(-.3,.6)],.5),([(-.3,-.85),(.4,-.4),(.15,.8),(-.35,.3)],1),([(-.6,.5),(0,-.7),(.7,.4)],-.6),([(-.8,-.1),(.1,-.4),(.8,0),(.2,.35)],.2)]
A=[shade(*c) for c in cs]; f=lambda k:np.block([[A[0][k],A[1][k]],[A[2][k],A[3][k]]])
save('chips_2x2',gaussian_filter(f(0),1),np.repeat(f(1)[...,None],3,2))
def leaf(c,b):
    X,Y=np.meshgrid(np.linspace(-1,1,512),np.linspace(-1,1,512)); X2=X-c*(1-Y**2)*.5
    w=b*np.clip(1-Y**2,0,1)**.9*(1-.35*Y); a=1-sm(w-.02,w,np.abs(X2)); a*=np.abs(Y)<.94
    col=np.where(np.abs(X2)<.025,1,np.where(X2<0,.95,.7)); return a,col
A=[leaf(.3,.34),leaf(-.35,.28),leaf(.1,.42),leaf(.5,.3)]
save('leaf_2x2',f(0),np.repeat(f(1)[...,None],3,2))
# jet: fist fire cone, along u, bright root at left
ww=.10+.33*sm(0,.35,u)*(1-sm(.35,1,u))
st=noise1(H,W,9,7); c=np.abs(v-.5)*(1+.5*st*u); a=(1-sm(ww*.75,ww,c)); a*=(1-sm(.6+.35*st,.7+.35*st,u))*sm(0,.03,u)
save('jet',a*(np.where(c<ww*.45,1,.6)))
fs=['slash_clean','slash_heavy','slash_thin','slash_clean_edge','slash_heavy_edge','jet','cut_line','hit_star_2x2','punch_ring','chips_2x2','leaf_2x2']
sh=Image.new('RGB',(2100,1500),(40,44,56)); X=Y=10
for i,nm in enumerate(fs):
    im=Image.open(nm+'.png')
    if i<6: pos=(10+(i%2)*1040,10+(i//2)*270)
    else: pos=(10+(i-6)*415,840); im=im.resize((400,400))
    sh.paste(im,pos,im)
sh.save('sheet.png')
