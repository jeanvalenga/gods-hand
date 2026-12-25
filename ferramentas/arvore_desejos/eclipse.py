"""Peças a mais da Árvore do Eclipse: espinhos, garras, raízes pontudas e correntes. Só precisa de numpy.
A árvore em si não muda: tronco, folhas, base e sol mudam de cor nos shaders. Cada peça nasce do próprio pé:
CUSTOM0 = pé e a hora (alinhamento de 0 a 1, onde 1 é -100%) em que começa a crescer. UV.y = do pé (0) à ponta (1)."""
import sys, os, json
import arvore as A
from arvore import *
SAI=sys.argv[1]; os.makedirs(SAI,exist_ok=True)
FERRO=hx('4a3a3c'); ESCURO=hx('3d2c2c'); COBRE=hx('7a4a30'); BRASA=hx('8a3426'); VINHO=hx('4a1a26')
galhos=[]; _corda=A.corda
def corda(l,n,seg,*k,**kk):
    p,r=_corda(l,n,seg,*k,**kk); galhos.append((p,r)); return p,r
A.corda=corda; BRA=A.tronco()
fios=[]; dono=['']
def cordao(m,a,b,r=.018): fios.append((dono[0],np.asarray(a,float),np.asarray(b,float)))
A.cordao=cordao
for f in ('criancas','comida','moradia'): dono[0]=f; getattr(A,f)()
E=Malha(); g=np.random.default_rng(66)
def chifre(o,pts,r,hora,c0,c1,seg=5,n=5,pot=.8,brasa=1.,sulco=0):
    """Peça curva e pontuda por `pts`, com o pé em `o`."""
    q=Malha(); c,_=spline(np.asarray(pts,float),n); t=np.linspace(0,1,n); raio=r*np.maximum(1-t,0)**pot+.004
    tubo(q,c,raio,seg,c0*(1-t[:,None]**2)+c1*t[:,None]**2,sulco,.16 if sulco else 0,.9 if sulco else 0.,tampa=False); a=q.arr(); k=np.repeat(t,seg+1)
    a['uv'][:,1]=k*brasa; E.add(a['v'],a['n'],a['uv'],np.clip(a['c']*(.55+.45*np.minimum(1,k*3))[:,None],0,1),a['i'],np.concatenate([np.tile(o,(len(k),1)),np.full((len(k),1),hora),np.zeros((len(k),1))],1))
def espinho(p,r,s,L,hora,ang=None,cima=.35):
    t=nz(p[min(s+1,len(p)-1)]-p[s-1]); fora=p[s]*[1,0,1]; fora=nz(fora-t*np.dot(fora,t)); lado=np.cross(t,fora); a=g.uniform(-1.25,1.25) if ang is None else ang
    d=nz(fora*np.cos(a)+lado*np.sin(a)+np.array([0,cima,0])); o=p[s]+d*r[s]*.80
    chifre(o,[o,o+d*L*.5+t*L*.10,o+d*L*.86+t*L*.46],min(r[s]*.34,.075)*(.7+L),hora,ESCURO,COBRE)
# Troncos e galhos grandes: poucos espinhos, maiores nos braços dos desejos, que é onde a silhueta aparece.
for i,(p,r) in enumerate(A.BR):
    for s in range(16,50,5): espinho(p,r,s+int(g.integers(-1,2)),g.uniform(.24,.40),g.uniform(.54,.72))
for k,(p,r) in BRA.items():
    for s in range(24,57,3): espinho(p,r,s,g.uniform(.34,.56),g.uniform(.50,.70),ang=g.uniform(-.9,.9) if s%2 else g.uniform(1.2,2.0)*g.choice([-1,1]),cima=.55)
# Coroa de pontas em cada braçadeira.
def ach(p,alvo): return int(np.argmin(np.abs(np.hypot(p[:,0],p[:,2])-alvo)+(np.arange(len(p))<20)*9))
for k,alvos in (('E',(6.35,4.15)),('D',(5.75,)),('T',(3.3,4.8))):
    p,r=BRA[k]
    for x in alvos:
        s=ach(p,x); t=nz(p[s+1]-p[s-1]); M=base_de(np.array([0,1.,0]),t); R0=r[s]*1.22
        for a in np.radians([-62,-22,22,62]):
            for e in (-1,1): d=nz(M[:,1]*np.cos(a)+M[:,0]*np.sin(a)); o=p[s]+d*R0+t*e*.17; chifre(o,[o,o+d*.17+t*e*.04,o+d*.34+t*e*.13],.045,.52+.03*abs(a),FERRO,COBRE*1.1,4,4)
# Garras na ponta de cada tufo: seguem a espiral e sobem.
for i,t in enumerate(TF):
    q=t.cl; f=nz(q[-1]-q[-8]); fora=nz(q[-1]*[1,0,1]); up=np.array([0,1.,0]); o=t.ponto(.80,0.)-[0,.10,0]; L=1.30+.18*np.sin(i*2.2)
    chifre(o,[o,o+f*L*.52+up*.22,o+f*L*.86+up*L*.42,o+f*L*.80+up*L*.88-fora*.10],.20,.74+.012*i,VINHO*.75,BRASA,7,10,.85)
    o=t.ponto(-.80,.10)-[0,.05,0]; b=nz(q[0]-q[6]); chifre(o,[o,o+b*.38+up*.16,o+b*.52+up*.50],.11,.80+.012*i,VINHO*.7,BRASA,6,7,.85)
    for z in (-1,1): o=t.ponto(.35,.80*z)-[0,.08,0]; d=nz(t.ponto(.35,.95*z)-t.ponto(.35,.5*z)); d=nz(d*[1,.2,1]); chifre(o,[o,o+d*.28+f*.10,o+d*.42+f*.30+up*.18],.075,.84,VINHO*.7,BRASA,5,6)
# Raízes que viram garras: saltam da raiz, fazem arco e espetam o piso.
raiz=[(p,r) for p,r in galhos if p[-1][1]<A.PISO and np.hypot(p[-1][0],p[-1][2])>2.4 or p[0][1]<A.PISO and np.hypot(p[0][0],p[0][2])>3.2]
for j,(p,r) in enumerate(raiz):
    if np.hypot(p[0][0],p[0][2])>np.hypot(p[-1][0],p[-1][2]): p=p[::-1]; r=r[::-1]
    d0=np.hypot(p[:,0],p[:,2]); s=int(np.argmax(p[:,1]<A.PISO+.42)); s=min(max(s,2),len(p)-3); o=p[s]; f=nz((p[min(s+3,len(p)-1)]-p[s])*[1,0,1]); fora=nz(o*[1,0,1]); f=nz(f*.7+fora*.5); L=min(4.10-np.hypot(o[0],o[2]),2.1)
    if L<.35: continue
    rr=np.clip(r[s]*.72,.09,.21); lado=np.array([-f[2],0,f[0]])*g.uniform(-.28,.28); y=A.PISO+.03-o[1]; chifre(o,[o,o+f*L*.30+[0,.02,0],o+f*L*.66+lado+[0,y*.55+.05,0],o+f*L+lado*.4+[0,y,0]],rr,.62+.015*(j%9),ESCURO*.92,COBRE*1.05,10,11,.62,.66,5)
# ---- correntes: um elo de cada vez, por cima da corda.
C={k:Malha() for k in ('criancas','comida','moradia')}
for q,(k,a,b) in enumerate(fios):
    L=np.linalg.norm(b-a); n=max(2,round(L/.105)); d=nz(b-a); x=nz(np.cross(d,[.3,.2,1.])); z=np.cross(d,x)
    for i in range(n):
        c=a+(b-a)*(i+.5)/n; h=L/n*.74; e=x if i%2 else z; w=np.arange(9)/8*6.2832; m=Malha(); tubo(m,c+np.cos(w)[:,None]*e*.042+np.sin(w)[:,None]*d*h,.0165,4,FERRO*1.25,tampa=False); v=m.arr()
        C[k].add(v['v'],v['n'],v['uv']*0,v['c']*(.8+.3*np.clip(v['n'][:,1:2],0,1)),v['i'],np.concatenate([np.tile(c,(len(v['v']),1)),np.full((len(v['v']),1),.34+.12*i/n),np.zeros((len(v['v']),1))],1))
# Berço de ferro: espinhos pequenos do lado de fora, nas cabeceiras e nas grades.
def espeto(o,d,L):
    t=np.linspace(0,1,4); m=Malha(); tubo(m,o+np.outer(t,d*L)+np.outer(t*t,[0,L*.25,0]),.022*(1-t)+.002,5,FERRO*1.15*(1-t[:,None])+hx('b03a2a')*t[:,None],tampa=False); v=m.arr(); q=len(v['v'])
    C['criancas'].add(v['v'],v['n'],v['uv']*0,v['c'],v['i'],np.concatenate([np.tile(o,(q,1)),np.full((q,1),.46+g.uniform(0,.10)),np.zeros((q,1))],1))
T=np.array([0,-1.02,0])
for s in (-1,1):
    for z,y in ((-.33,.33),(-.20,.42),(-.10,.47),(0,.50),(.10,.47),(.20,.42),(.33,.33)): espeto(T+[s*.5,y-.01,z],nz(np.array([s*.75,1.,z*1.6])),.12)
    for x in np.linspace(-.36,.36,5): espeto(T+[x,.35,s*.31],nz(np.array([x*.3,.8,s*1.])),.105)
    for y in (.06,.20): 
        for z in (-.30,.30): espeto(T+[s*.52,y,z],nz(np.array([s*1.,.15,z*1.2])),.105)
# ---- luz quente da noite, sem oclusão: do sol e das tigelas.
SOL=np.array([0,4.6,0]); FO=[(SOL,4.6,1.)]+[(cil(30+60*k,4.42,A.PISO+.62),1.05,.22) for k in range(6)]
meta={}
def grava(nome,m,esc=1.):
    a=m.arr(); br=np.zeros(len(a['v']))
    for c,f,k in FO: d=c-a['v']; L=np.linalg.norm(d,axis=1); br+=f*np.clip((a['n']*d/L[:,None]).sum(1)*.8+.2,0,1)*.45/(L*L*.55+k)
    br=np.clip(1-np.exp(-br*.75),0,1) if nome=='espinhos' else np.full(len(br),.12)
    e=a['e'].copy(); e[:,:3]*=esc
    np.concatenate([a['v']*esc,a['n'],a['uv'],np.clip(a['c'],0,1),br[:,None],e],1).astype('<f4').tofile(f'{SAI}/{nome}.v'); a['i'].astype('<i4').tofile(f'{SAI}/{nome}.i'); meta[nome]=len(a['i'])
grava('espinhos',E)
for k in C: grava('corrente_'+k,C[k],1.77)
json.dump(meta,open(SAI+'/eclipse.json','w')); print(meta,len(raiz),'raízes')
