# Cuts the pieces that move in a reload out of three weapon bodies: python -I split_glb.py weapons_pack.glb out.glb out.txt
# Loose parts of a mesh are sorted by where they are. x right, y forward, z up, as in the motion files.
import sys,json,struct
d=open(sys.argv[1],'rb').read();n=struct.unpack('<I',d[12:16])[0];J=json.loads(d[20:20+n]);B=d[28+n:]
def acc(i):
    a=J['accessors'][i];v=J['bufferViews'][a['bufferView']];k={'VEC3':3,'VEC2':2,'SCALAR':1}[a['type']];t={5126:'f',5123:'H',5125:'I',5121:'B'}[a['componentType']]
    assert 'byteStride' not in v or v['byteStride']==k*struct.calcsize(t)
    q=struct.unpack_from('<%d%s'%(k*a['count'],t),B,v.get('byteOffset',0)+a.get('byteOffset',0));return [q[j:j+k] for j in range(0,len(q),k)] if k>1 else list(q)
WANT={'W_BASILISK':(('body','venom_glow'),'mag',lambda lo,hi:lo[2]>.435 and lo[1]>-.08 and hi[1]<.56 and hi[2]-lo[2]>.22 and lo[2]!=.97 and hi[0]-lo[0]>.3),
 'W_ENCORE':(('body','wave_glow'),'mag',lambda lo,hi:lo[2]>.62 and (lo[1]+hi[1])/2>-.27 and hi[1]<.8),
 'W_CUTDOWN':(('body','dot_glow'),'barrel',lambda lo,hi:lo[1]>.30)}
out=bytearray();S=dict(asset=J['asset'],scene=0,scenes=[{'nodes':[]}],nodes=[],meshes=[],accessors=[],bufferViews=[],materials=J['materials'][:1],textures=J['textures'][:1],samplers=J.get('samplers',[]),images=[])
S['textures'][0]=dict(S['textures'][0]);src=J['images'][S['textures'][0]['source']];S['textures'][0]['source']=0
def view(b,**k):
    while len(out)%4: out.append(0)
    S['bufferViews'].append(dict(buffer=0,byteOffset=len(out),byteLength=len(b),**k));out.extend(b);return len(S['bufferViews'])-1
v=J['bufferViews'][src['bufferView']];o=v.get('byteOffset',0);S['images'].append(dict(mimeType=src['mimeType'],name='pal',bufferView=view(B[o:o+v['byteLength']])))
info=[]
for w,(parts,name,pick) in WANT.items():
    for p in parts:
        node=next(x for x in J['nodes'] if x.get('name')==w+'_'+p);off=node.get('translation',[0,0,0]);assert 'rotation' not in node and 'scale' not in node
        pr=J['meshes'][node['mesh']]['primitives'][0];P=[tuple(a+b for a,b in zip(q,off)) for q in acc(pr['attributes']['POSITION'])];N=acc(pr['attributes']['NORMAL']);U=acc(pr['attributes']['TEXCOORD_0']);I=acc(pr['indices'])
        par={}
        def find(a):
            while par.setdefault(a,a)!=a: a=par[a]
            return a
        key=[tuple(round(c,3) for c in q) for q in P]
        for t in range(0,len(I),3):
            a=find(key[I[t]])
            for k in(1,2): par[find(key[I[t+k]])]=a
        gr={}
        for i in range(len(P)): gr.setdefault(find(key[i]),[]).append(i)
        far=set()
        for g in gr.values():
            c=[(P[i][0],-P[i][2],P[i][1]) for i in g]
            if pick([min(q[j] for q in c) for j in range(3)],[max(q[j] for q in c) for j in range(3)]): far|=set(g)
        for label,keep in((p,False),(name,True)):
            ids=[i for i in range(len(P)) if (i in far)==keep]
            if not ids: info.append((w,p,label,'none'));continue
            m={a:b for b,a in enumerate(ids)};tri=[m[i] for t in range(0,len(I),3) for i in I[t:t+3] if (I[t] in far)==keep]
            lo=[min(P[i][j] for i in ids) for j in range(3)];hi=[max(P[i][j] for i in ids) for j in range(3)];c=[(a+b)/2 for a,b in zip(lo,hi)]
            A={}
            for nm,q,k in(('POSITION',[tuple(a-b for a,b in zip(P[i],c)) for i in ids],3),('NORMAL',[N[i] for i in ids],3),('TEXCOORD_0',[U[i] for i in ids],2)):
                x=dict(bufferView=view(b''.join(struct.pack('<%df'%k,*z) for z in q),target=34962),componentType=5126,count=len(q),type='VEC%d'%k)
                if nm=='POSITION': x['min']=[min(z[j] for z in q) for j in range(3)];x['max']=[max(z[j] for z in q) for j in range(3)]
                S['accessors'].append(x);A[nm]=len(S['accessors'])-1
            S['accessors'].append(dict(bufferView=view(struct.pack('<%dI'%len(tri),*tri),target=34963),componentType=5125,count=len(tri),type='SCALAR'))
            nn=f'{w}__{p}__{label}';S['meshes'].append(dict(name=nn,primitives=[dict(attributes=A,indices=len(S['accessors'])-1,material=0)]))
            S['nodes'].append(dict(name=nn,mesh=len(S['meshes'])-1,translation=c));S['scenes'][0]['nodes'].append(len(S['nodes'])-1)
            info.append((nn,*('%.3f'%q for q in c),*('%.3f'%(a-b) for a,b in zip(hi,lo)),len(tri)//3))
while len(out)%4: out.append(0)
S['buffers']=[dict(byteLength=len(out))];j=json.dumps(S).encode();j+=b' '*(-len(j)%4)
open(sys.argv[2],'wb').write(struct.pack('<4sII',b'glTF',2,28+len(j)+len(out))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(out),0x004E4942)+out)
open(sys.argv[3],'w').write('\n'.join(' '.join(map(str,i)) for i in info));print(open(sys.argv[3]).read())
