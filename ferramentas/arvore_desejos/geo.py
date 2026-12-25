import numpy as np
def hx(s): return np.array([int(s[i:i+2],16)/255 for i in (0,2,4)])
def nz(v): 
    v=np.asarray(v,float); return v/np.maximum(np.linalg.norm(v,axis=-1,keepdims=True),1e-9)
def cil(a,r,y): a=np.radians(a); return np.array([np.cos(a)*r,y,np.sin(a)*r])
def smooth(a,b,x): 
    t=np.clip((x-a)/(b-a),0,1); return t*t*(3-2*t)
class Malha:
    """Vértices soltos com normal, uv, cor e canais extras."""
    def __init__(s): s.v=[];s.n=[];s.uv=[];s.c=[];s.i=[];s.e=[];s.k=0
    def add(s,v,n,uv,c,i,e=None):
        v=np.asarray(v,float);m=len(v)
        c=np.asarray(c,float); c=np.broadcast_to(c,(m,3)) if c.ndim==1 else c
        s.v.append(v);s.n.append(np.asarray(n,float));s.uv.append(np.asarray(uv,float) if uv is not None else np.stack([v[:,0]+v[:,1]*.37,v[:,2]+v[:,1]*.61],1))
        s.c.append(c);s.i.append(np.asarray(i,int).reshape(-1,3)+s.k);s.e.append(np.zeros((m,5)) if e is None else np.asarray(e,float));s.k+=m
    def junta(s): 
        r=Malha();r.k=s.k
        for a in 'v n uv c i e'.split(): setattr(r,a,[np.concatenate(getattr(s,a))])
        return r
    def arr(s): s2=s.junta(); return {a:getattr(s2,a)[0] for a in 'v n uv c i e'.split()}
    def tris(s): return sum(len(x) for x in s.i)
    def une(s,o,M=None,T=(0,0,0)):
        a=o.arr(); M=np.eye(3) if M is None else M
        i=a['i'][:,[0,2,1]] if np.linalg.det(M)<0 else a['i']; s.add(a['v']@M.T+np.array(T),nz(a['n']@np.linalg.inv(M)),a['uv'],a['c'],i,a['e'])
def orienta(v,n,i):
    """Godot: frente em sentido horário. Vira cada triângulo pela normal média."""
    i=np.asarray(i).reshape(-1,3).copy()
    g=np.cross(v[i[:,1]]-v[i[:,0]],v[i[:,2]]-v[i[:,0]]); m=n[i].mean(1)
    f=(g*m).sum(1)>0
    i[f]=i[f][:,[0,2,1]]; return i
def normais(v,i):
    g=np.cross(v[i[:,1]]-v[i[:,0]],v[i[:,2]]-v[i[:,0]]); n=np.zeros_like(v)
    for k in range(3): np.add.at(n,i[:,k],g)
    return nz(n)
def spline(P,n,rad=None):
    """Catmull-Rom centrípeta com passo igual. P Nx(3+k)."""
    P=np.asarray(P,float); Q=np.vstack([2*P[0]-P[1],P,2*P[-1]-P[-2]]); out=[]
    for k in range(1,len(Q)-2):
        p0,p1,p2,p3=Q[k-1:k+3]; t0=0;t1=t0+np.linalg.norm(p1[:3]-p0[:3])**.5+1e-6;t2=t1+np.linalg.norm(p2[:3]-p1[:3])**.5+1e-6;t3=t2+np.linalg.norm(p3[:3]-p2[:3])**.5+1e-6
        t=np.linspace(t1,t2,24,endpoint=False)[:,None]
        A1=(t1-t)/(t1-t0)*p0+(t-t0)/(t1-t0)*p1;A2=(t2-t)/(t2-t1)*p1+(t-t1)/(t2-t1)*p2;A3=(t3-t)/(t3-t2)*p2+(t-t2)/(t3-t2)*p3
        B1=(t2-t)/(t2-t0)*A1+(t-t0)/(t2-t0)*A2;B2=(t3-t)/(t3-t1)*A2+(t-t1)/(t3-t1)*A3
        out.append((t2-t)/(t2-t1)*B1+(t-t1)/(t2-t1)*B2)
    C=np.vstack(out+[P[-1:]]); L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C[:,:3],axis=0),axis=1))]
    s=np.linspace(0,L[-1],n) if np.isscalar(n) else np.asarray(n)*L[-1]
    return np.stack([np.interp(s,L,C[:,j]) for j in range(C.shape[1])],1),s
def quadros(p):
    t=nz(np.gradient(p,axis=0)); u=np.zeros_like(p)
    a=np.array([0,0,1.]) if abs(t[0][2])<.9 else np.array([1.,0,0])
    u[0]=nz(np.cross(np.cross(t[0],a),t[0]))
    for k in range(1,len(p)):
        x=u[k-1]-t[k]*np.dot(u[k-1],t[k]); u[k]=nz(x)
    return t,u,np.cross(t,u)
def grade(a,b,fecha=True):
    """Índices de a anéis com b colunas (b+1 vértices por anel, com costura)."""
    r=np.arange(a-1)[:,None];c=np.arange(b)[None]; q=r*(b+1)+c
    return np.stack([q,q+1,q+b+1,q+1,q+b+2,q+b+1],-1).reshape(-1,3)
def tubo(m,p,r,seg,cor,lobos=0,amp=0,giro=0.,uv=(1,1),fundo=.55,ruido=None,tampa=True,fase=0.,achata=None):
    """Tubo com sulcos que acompanham a torção: o anel gira junto, então o sulco cai sempre em vértice."""
    p=np.asarray(p,float);N=len(p);r=np.broadcast_to(np.asarray(r,float),(N,)); t,u,w=quadros(p)
    L=np.r_[0,np.cumsum(np.linalg.norm(np.diff(p,axis=0),axis=1))]
    j=np.arange(seg+1); f=j/seg*2*np.pi; F=f[None]+(giro*L)[:,None]+fase
    s=np.abs(np.cos(lobos*f/2))[None]**.75 if lobos else np.ones((1,seg+1))
    s=np.broadcast_to(s,(N,seg+1)); k=1+amp*(s-.62)*2 if lobos else np.ones((N,seg+1))
    if ruido is not None: 
        g=ruido[0]*(np.sin(F*2+L[:,None]*1.7+ruido[1])+.6*np.sin(F*3-L[:,None]*2.6+ruido[1]*2)); g[:,-1]=g[:,0]; k=k+g
    R=r[:,None]*k
    d=np.cos(F)[...,None]*u[:,None]+np.sin(F)[...,None]*w[:,None]
    V=p[:,None]+d*R[...,None]; I=grade(N,seg)
    Vf=V.reshape(-1,3); n=normais(Vf,I); 
    if (n*d.reshape(-1,3)).sum()<0: n=-n
    n=n.reshape(N,seg+1,3); n[:,0]=n[:,-1]=nz(n[:,0]+n[:,-1])
    U=np.stack([np.broadcast_to(j/seg*uv[0],(N,seg+1)),np.broadcast_to((L*uv[1])[:,None],(N,seg+1))],-1)
    c=np.broadcast_to(np.asarray(cor,float),(N,3))[:,None]*np.broadcast_to((fundo+(1-fundo)*s**1.3) if lobos else 1.,(N,seg+1))[...,None]
    n=n.reshape(-1,3); m.add(Vf,n,U.reshape(-1,2),c.reshape(-1,3),orienta(Vf,n,I))
    if tampa:
        for q,sg in ((0,-1),(N-1,1)):
            vv=np.vstack([V[q,:-1],p[q]+t[q]*sg*r[q]*.35]); nn=np.vstack([nz(d[q,:-1]+t[q]*sg),t[q:q+1]*sg]); a=np.arange(seg)
            ii=np.stack([a,(a+1)%seg,np.full(seg,seg)],1); m.add(vv,nn,None,np.vstack([c[q,:-1],c[q].mean(0)]),orienta(vv,nn,ii))
    return t,u,w
def torno(m,perfil,seg,cor,quina=.6,uv=1.,raio=None):
    """Perfil [(r,y)], girado em Y. Quebra a normal onde o ângulo passa de `quina`. cor por ponto ou única."""
    P=np.asarray(perfil,float); C=np.broadcast_to(np.asarray(cor,float),(len(P),3)) if np.ndim(cor)<2 else np.asarray(cor,float)
    d=nz(np.diff(P,axis=0)); ns=np.stack([d[:,1],-d[:,0]],1); f=np.arange(seg+1)/seg*2*np.pi
    L=0
    for k in range(len(P)-1):
        na=ns[k] if k==0 or np.dot(ns[k],ns[k-1])<np.cos(quina) else nz(ns[k]+ns[k-1])
        nb=ns[k] if k==len(P)-2 or np.dot(ns[k],ns[k+1])<np.cos(quina) else nz(ns[k]+ns[k+1])
        V=[];N=[];U=[];K=[]
        for (r,y),n,c,l in ((P[k],na,C[k],L),(P[k+1],nb,C[k+1],L+np.linalg.norm(P[k+1]-P[k]))):
            V.append(np.stack([np.cos(f)*r,np.full_like(f,y),np.sin(f)*r],1));N.append(np.stack([np.cos(f)*n[0],np.full_like(f,n[1]),np.sin(f)*n[0]],1))
            U.append(np.stack([f*(raio or max(P[:,0]))*uv,np.full_like(f,l*uv)],1));K.append(np.broadcast_to(c,(seg+1,3)))
        L+=np.linalg.norm(P[k+1]-P[k]); V,N,U,K=map(np.concatenate,(V,N,U,K)); m.add(V,N,U,K,orienta(V,N,grade(2,seg)))
def placa(m,cont,y0,y1,cor,chanfro=.02,uv=.5,desl=(0,0)):
    """Prisma vertical de contorno convexo (Nx2 em xz) com chanfro em cima."""
    c=np.asarray(cont,float); ce=c.mean(0); n=len(c); ar=np.roll(c,-1,0)-c
    area=np.sum(c[:,0]*np.roll(c[:,1],-1)-c[:,1]*np.roll(c[:,0],-1)); 
    if area<0: c=c[::-1]; ar=np.roll(c,-1,0)-c
    no=nz(np.stack([ar[:,1],-ar[:,0]],1)); nv=no+np.roll(no,1,0); nv=nv/np.maximum((nv*no).sum(1,keepdims=True),.3)
    t=c-nv*chanfro
    def P(q,y): return np.stack([q[:,0],np.full(len(q),y),q[:,1]],1)
    top=P(t,y1); m.add(top,np.tile([0,1,0],(n,1)),t*uv+desl,cor,orienta(top,np.tile([0.,1,0],(n,1)),[[0,k,k+1] for k in range(1,n-1)]))
    for k in range(n):
        q=(k+1)%n; N3=np.array([no[k,0],0,no[k,1]]); l=np.linalg.norm(ar[k])
        for A,B,nn,cc in (((P(c,y0),P(c,y1-chanfro)),None,N3,.93),((P(c,y1-chanfro),top),None,nz(N3+[0,1,0]),1.12)):
            V=np.array([A[0][k],A[0][q],A[1][q],A[1][k]]); N=np.tile(nn,(4,1)); m.add(V,N,np.array([[0,0],[l,0],[l,y1-y0],[0,y1-y0]])*uv+desl,np.clip(np.asarray(cor)*cc,0,1),orienta(V,N,[[0,1,2],[0,2,3]]))
def caixa(m,centro,tam,cor,ch=.015,M=None,uv=1.,varia=None):
    """Caixa com as 12 arestas chanfradas."""
    h=np.asarray(tam,float)/2;ch=min(ch,h.min()*.6);M=np.eye(3) if M is None else M; ce=np.asarray(centro,float)
    F=[]
    for a in range(3):
        for s in (-1,1):
            b,c=(a+1)%3,(a+2)%3;n=np.zeros(3);n[a]=s;q=[]
            for x,y in ((-1,-1),(1,-1),(1,1),(-1,1)):
                p=np.zeros(3);p[a]=s*h[a];p[b]=x*(h[b]-ch);p[c]=y*(h[c]-ch);q.append(p)
            F.append((n,np.array(q),1.,b,c))
    for a in range(3):
        b,c=(a+1)%3,(a+2)%3
        for x in (-1,1):
            for y in (-1,1):
                n=np.zeros(3);n[b]=x;n[c]=y;q=[]
                for e,(pb,pc) in ((-1,(h[b],h[c]-ch)),(1,(h[b],h[c]-ch)),(1,(h[b]-ch,h[c])),(-1,(h[b]-ch,h[c]))):
                    p=np.zeros(3);p[a]=e*(h[a]-ch);p[b]=x*pb;p[c]=y*pc;q.append(p)
                F.append((nz(n),np.array(q),1.14,a,b))
    for x in (-1,1):
        for y in (-1,1):
            for z in (-1,1):
                S=np.array([x,y,z]);q=np.array([S*(h-np.array(k)*ch) for k in ((0,1,1),(1,0,1),(1,1,0))]);F.append((nz(S.astype(float)),q,1.14,0,1))
    for n,q,k,b,c in F:
        V=q@M.T+ce;N=np.tile(M@n,(len(q),1));I=[[0,1,2]] if len(q)==3 else [[0,1,2],[0,2,3]]
        m.add(V,N,np.stack([q[:,b],q[:,c]],1)*uv,np.clip(np.asarray(cor)*k,0,1),orienta(V,N,I))
def rot(eixo,a):
    e=nz(np.asarray(eixo,float));K=np.array([[0,-e[2],e[1]],[e[2],0,-e[0]],[-e[1],e[0],0]]);return np.eye(3)+np.sin(a)*K+(1-np.cos(a))*K@K
def base_de(y,z):
    """Matriz com colunas x,y,z: z na direção dada, y o mais perto do pedido."""
    z=nz(z);x=nz(np.cross(y,z));return np.stack([x,np.cross(z,x),z],1)
