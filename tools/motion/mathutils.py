import math
class Vector:
    def __init__(s,v=(0,0,0)): s.v=[float(a) for a in v]
    def __iter__(s): return iter(s.v)
    def __len__(s): return len(s.v)
    def __getitem__(s,i): return s.v[i]
    def __setitem__(s,i,a): s.v[i]=a
    def __add__(s,o): return Vector(a+b for a,b in zip(s,o))
    __radd__=__add__
    def __sub__(s,o): return Vector(a-b for a,b in zip(s,o))
    def __neg__(s): return Vector(-a for a in s)
    def __mul__(s,k): return Vector(a*k for a in s)
    __rmul__=__mul__
    def __truediv__(s,k): return Vector(a/k for a in s)
    def dot(s,o): return sum(a*b for a,b in zip(s,o))
    def cross(s,o): a,b=s.v,o.v;return Vector((a[1]*b[2]-a[2]*b[1],a[2]*b[0]-a[0]*b[2],a[0]*b[1]-a[1]*b[0]))
    @property
    def length(s): return math.sqrt(s.dot(s))
    def normalized(s): return s/s.length
    def copy(s): return Vector(s.v)
    def lerp(s,o,t): return s*(1-t)+Vector(o)*t
for i,n in enumerate('xyz'): setattr(Vector,n,property(lambda s,i=i:s.v[i],lambda s,a,i=i:s.v.__setitem__(i,a)))
class Matrix:
    def __init__(s,r): s.r=[list(map(float,q)) for q in r]
    @staticmethod
    def Identity(n): return Matrix([[float(i==j) for j in range(n)] for i in range(n)])
    @staticmethod
    def Rotation(a,n,ax):
        c,q=math.cos(a),math.sin(a)
        if ax in('X','Y','Z'): ax={'X':(1,0,0),'Y':(0,1,0),'Z':(0,0,1)}[ax]
        x,y,z=Vector(ax).normalized();k=1-c
        m=Matrix.Identity(n);R=[[c+x*x*k,x*y*k-z*q,x*z*k+y*q],[y*x*k+z*q,c+y*y*k,y*z*k-x*q],[z*x*k-y*q,z*y*k+x*q,c+z*z*k]]
        for i in range(3):
            for j in range(3): m.r[i][j]=R[i][j]
        return m
    @staticmethod
    def Translation(v):
        m=Matrix.Identity(4)
        for i in range(3): m.r[i][3]=v[i]
        return m
    def __matmul__(s,o):
        n=len(s.r)
        if isinstance(o,Matrix): return Matrix([[sum(s.r[i][k]*o.r[k][j] for k in range(n)) for j in range(n)] for i in range(n)])
        v=list(o)+([1] if n==4 else []);return Vector(sum(s.r[i][k]*v[k] for k in range(n)) for i in range(3))
    def transposed(s): return Matrix(zip(*s.r))
    def to_3x3(s): return Matrix([q[:3] for q in s.r[:3]])
    def to_4x4(s): return Matrix([list(s.r[i][:3])+[0] for i in range(3)]+[[0,0,0,1]])
    def copy(s): return Matrix(s.r)
    @property
    def translation(s): return Vector(s.r[i][3] for i in range(3))
    def inverted(s):
        R=s.to_3x3().transposed();t=R@s.translation;m=R.to_4x4()
        for i in range(3): m.r[i][3]=-t[i]
        return m
    def to_quaternion(s):
        m=s.r;t=m[0][0]+m[1][1]+m[2][2]
        if t>0: q=math.sqrt(t+1)*2;return Quaternion((q/4,(m[2][1]-m[1][2])/q,(m[0][2]-m[2][0])/q,(m[1][0]-m[0][1])/q))
        i=max(range(3),key=lambda i:m[i][i]);j,k=(i+1)%3,(i+2)%3
        q=math.sqrt(1+m[i][i]-m[j][j]-m[k][k])*2;o=[0]*4;o[0]=(m[k][j]-m[j][k])/q;o[1+i]=q/4;o[1+j]=(m[j][i]+m[i][j])/q;o[1+k]=(m[k][i]+m[i][k])/q;return Quaternion(o)
class Quaternion(Vector):
    def negate(s): s.v=[-a for a in s.v]
    def normalized(s): return Quaternion(Vector.normalized(s).v)
    def to_matrix(s):
        w,x,y,z=Vector.normalized(s).v
        return Matrix([[1-2*(y*y+z*z),2*(x*y-w*z),2*(x*z+w*y)],[2*(x*y+w*z),1-2*(x*x+z*z),2*(y*z-w*x)],[2*(x*z-w*y),2*(y*z+w*x),1-2*(x*x+y*y)]])
class Euler: pass
