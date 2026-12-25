"""Peças a mais da Árvore da Aurora: flores grandes da copa, veios de luz do tronco e o sol com coroa de raios. Só precisa de numpy.
O resto (folhas, tronco, piso, medalhão) muda de cor nos shaders. Mesmo formato do eclipse.py e mesmo conversor:
CUSTOM0 = pé da peça e a hora: nas flores, a ordem em que abrem (0 a 1); no sol e nos veios, o alinhamento bom em que nasce."""
import sys, os, json
import arvore as A
from arvore import *
SAI=sys.argv[1]; os.makedirs(SAI,exist_ok=True)
# O tronco é refeito só pra saber por onde passa cada cipó e como é a superfície dele.
CIPOS=[]; _corda=A.corda
def corda(l,n,seg,lobos=5,amp=.17,giro=.55,tom=1.,sem=0,uvu=2):
    p,r=_corda(l,n,seg,lobos,amp,giro,tom,sem,uvu); CIPOS.append((p,r,seg,lobos,amp,giro,sem)); return p,r
A.corda=corda; A.tronco()
PETALA=hx('fffdf4'); FUNDO=hx('ffe6a0'); MIOLO=hx('f7ac1c'); LUZ=hx('ffc93a'); OURO2=hx('f2ab22')
F=Malha(); g=np.random.default_rng(125)
def flor_grande(p,n,r,hora,giro):
    x=nz(np.cross(n,[.3,.1,1.])); z=np.cross(x,n); E=lambda k:np.concatenate([np.tile(p,(k,1)),np.full((k,1),hora),np.zeros((k,1))],1)
    for k in range(5):
        a=giro+k/5*6.2832; d=np.cos(a)*x+np.sin(a)*z; s=-np.sin(a)*x+np.cos(a)*z; q=lambda l,w,h:p+(d*l+s*w+n*h)*r
        V=np.array([q(.08,0,.05),q(.48,.27,.20),q(.84,.29,.20),q(1.04,.10,.10),q(1.04,-.10,.10),q(.84,-.29,.20),q(.48,-.27,.20),q(.60,0,.11)])
        N=nz(n+d*.18+s*np.array([0,.45,.45,.15,-.15,-.45,-.45,0])[:,None]); C=np.array([FUNDO*.93,FUNDO*.35+PETALA*.62,PETALA,PETALA,PETALA*.97,PETALA*.95,FUNDO*.35+PETALA*.57,FUNDO*.25+PETALA*.70])
        F.add(V,N,np.zeros((8,2)),np.clip(C,0,1),orienta(V,N,[[7,0,1],[7,1,2],[7,2,3],[7,3,4],[7,4,5],[7,5,6],[7,6,0]]),E(8))
    a=np.arange(7)/7*6.2832; B=(np.cos(a)[:,None]*x+np.sin(a)[:,None]*z); V=np.vstack([p+n*r*.34,p+B*r*.17+n*r*.29,p+B*r*.25+n*r*.10]); N=nz(np.vstack([n,B*.6+n,B+n*.3])); j=np.arange(7); w=(j+1)%7
    F.add(V,N,np.zeros((15,2)),np.vstack([MIOLO*1.12,np.tile(MIOLO,(7,1)),np.tile(MIOLO*.80,(7,1))]).clip(0,1),orienta(V,N,np.vstack([np.stack([0*j,j+1,w+1],1),np.stack([j+1,j+8,w+8],1),np.stack([j+1,w+8,w+1],1)])),E(15))
# Buquês soltos no alto de cada tufo, deixando folha aparecer entre eles; na saia, só no fim.
ordem=[]
for i,t in enumerate(TF+TF2):
    alto=not t.base; n=17 if alto else 5; pts=[]
    for k in range(4000):
        if len(pts)==n: break
        a=g.uniform(0,6.2832); rho=(g.uniform(0,1)**.62)*(.80 if alto else .62); q=np.array([rho*np.cos(a),rho*np.sin(a)]); P3=t.ponto(*q); N3=t.normal(*q)
        if N3[1]<.45: continue
        # mesma bossa: distância mínima; e um ruído que abre clareiras
        if any(np.linalg.norm(P3-o[0])<.50 for o in pts): continue
        if np.sin(P3[0]*2.1+i)*np.sin(P3[2]*2.3+i*1.7)<-.12: continue
        pts.append((P3,N3,rho))
    # As duas primeiras de cada tufo são do alto e longe uma da outra.
    pts.sort(key=lambda o:o[2]+g.uniform(0,.35)); 
    for k,(p,nn,rho) in enumerate(pts): ordem.append((p,nn,min(.999,(k+g.uniform(.1,.9))/n) if alto else .45+.5*(k+g.uniform(0,.9))/n))
# Um quinto a mais que só abre depois de +75% (GPTÉCO, 25 dez), nas clareiras que as outras deixaram.
g2=np.random.default_rng(126); mais=[]; quer_=round(len(ordem)*.2); alto=[t for t in TF]
while len(mais)<quer_:
    t=alto[len(mais)%6]; a=g2.uniform(0,6.2832); rho=g2.uniform(0,1)**.5*.86; q=(rho*np.cos(a),rho*np.sin(a)); P3=t.ponto(*q); N3=t.normal(*q)
    if N3[1]>.40 and all(np.linalg.norm(P3-o[0])>.46 for o in ordem+mais): mais.append((P3,N3,g2.uniform(.75,.99)))
for o,g_ in ((ordem,g),(mais,g2)):
    for p,n,h in o: flor_grande(p+n*.16,nz(n+np.array([0,.35,0])+g_.normal(0,.10,3)),g_.uniform(.25,.34),h,g_.uniform(0,6.28))
# ---- sol: abóbada lisa, aro e quatorze raios em pirâmide, nas duas faces. Origem no gancho, como a malha do sol.
S=Malha(); Y=np.array([0,-1.10,0]); R0=.65
def peca(m,pe,hora): a=m.arr(); k=len(a['v']); S.add(a['v'],a['n'],a['uv'],np.clip(a['c'],0,1),a['i'],np.concatenate([np.tile(pe,(k,1)),np.full((k,1),hora),np.zeros((k,1))],1))
for sg in (1,-1):
    G=np.array([[1,0,0],[0,0,1.],[0,1,0]]); G[2]*=sg
    q=Malha(); torno(q,[(.60,.02),(.585,.085),(.535,.105),(.50,.075)],30,np.array([OURO2*.8,OURO2,LUZ,OURO2*.7])); m=Malha(); m.une(q,G,Y); peca(m,Y,.76)
    a=np.linspace(0,1,6); q=Malha(); torno(q,[(.505*np.cos(x*1.5708),.05+.20*np.sin(x*1.5708)) for x in a],24,hx('ffab14')*(1-a[:,None]**1.3)+hx('ffdf62')*a[:,None]**1.3,quina=3.); m=Malha(); m.une(q,G,Y); peca(m,Y,.72)
for k in range(14):
    a=(k+.5)/14*6.2832+1.5708; d=np.array([np.cos(a),np.sin(a),0]); s=np.array([-d[1],d[0],0]); L=1.04 if k%2 else .94; w=.125; h=.075; o=Y+d*.62; z=np.array([0,0,1.]); m=Malha(); tp=Y+d*L
    for A,B in ((s*w,z*h),(z*h,-s*w),(-s*w,-z*h),(-z*h,s*w)):
        V=np.array([o+A,o+B,tp]); n=nz(A/np.linalg.norm(A)+B/np.linalg.norm(B)+d*.25); N=np.tile(n,(3,1)); m.add(V,N,np.array([[0,0],[0,0],[0,1.]]),np.clip(np.array([OURO2,OURO2,LUZ])*(1.06 if n[1]>0 else .90),0,1),orienta(V,N,[[0,1,2]]))
    peca(m,o-d*.04,.78+.004*(k*5%14))
# ---- veios: fitas finas que correm pela crista dos cipós grandes e das raízes, afinando nas duas pontas.
V_=Malha(); COMP=[np.r_[0,np.cumsum(np.linalg.norm(np.diff(c[0],axis=0),axis=1))] for c in CIPOS]; PED=.013
def superficie(c,k,f):
    """Ponto e normal na casca do cipó c, no anel k, no ângulo f do anel (mesma conta de geo.tubo)."""
    p,r,seg,lobos,amp,giro,sem=CIPOS[c]; t,u,w=Q[c]; L=COMP[c][k]
    def pt(j):
        g=j/seg*2*np.pi; F=g+giro*L+sem*.9; e=abs(np.cos(lobos*g/2))**.75; q=1+amp*(e-.62)*2+.055*(np.sin(F*2+L*1.7+sem*1.3)+.6*np.sin(F*3-L*2.6+sem*2.6)); return p[k]+(np.cos(F)*u[k]+np.sin(F)*w[k])*r[k]*q
    x=(f/(2*np.pi)*seg)%seg; j=int(x); a=pt(j); b=pt(j+1); F=f+giro*L+sem*.9; return a+(b-a)*(x-j),nz(np.cos(F)*u[k]+np.sin(F)*w[k])
Q=[quadros(c[0]) for c in CIPOS]
def tapado(c,o):
    for e,(p,r,*_) in enumerate(CIPOS):
        if e!=c and r.max()>.2:
            d=np.linalg.norm(p-o,axis=1); k=int(np.argmin(d))
            if d[k]<r[k]*1.10: return True
    return False
def fita(c,k0,k1,f,larg):
    """Do anel k0 ao k1, no trecho mais longo que não some dentro de outro cipó."""
    k=np.arange(k0,k1+1); P3=[superficie(c,x,f+.10*np.sin(x*.55+c)) for x in k]; ok=[p[1]>PISO+.03 and not tapado(c,p) for p,_ in P3]; ini=fim=a=0
    for x in range(len(k)+1):
        if x==len(k) or not ok[x]:
            if x-a>fim-ini: ini,fim=a,x
            a=x+1
    if fim-ini<5: return 0
    P3=P3[ini:fim]; m=max(8,int(len(P3)*1.6)); c3,_=spline(np.array([np.r_[p,n] for p,n in P3]),m); p=c3[:,:3]; n=nz(c3[:,3:]); t=nz(np.gradient(p,axis=0)); b=nz(np.cross(t,n)); x=np.linspace(0,1,m); g_=larg*(np.sin(np.pi*x**.85)**.65+.02)
    hora=.50+.24*np.clip((p[:,1]-PISO)/8.5,0,1); K=[(-1,-.012,0),(-.45,.020,.75),(.45,.020,.75),(1,-.012,0)]
    W=np.stack([p+b*(q*g_)[:,None]+n*(h+PED*(h>0))for q,h,_ in K],1); N=np.stack([nz(n+b*q*.8) for q,_,_ in K],1); U=np.stack([np.stack([np.full(m,e),x],1) for *_,e in K],1); cor=np.array([hx('d98a1e')*(1-e)+hx('ffdc7a')*e for *_,e in K]); C=np.broadcast_to(cor,(m,4,3))
    I=(np.arange(m-1)[:,None]*4+np.arange(3)[None]).reshape(-1); I=np.stack([I,I+1,I+4,I+1,I+5,I+4],1).reshape(-1,3); W=W.reshape(-1,3); N=N.reshape(-1,3)
    V_.add(W,N,U.reshape(-1,2),C.reshape(-1,3),orienta(W,N,I),np.concatenate([np.repeat(p,4,0),np.repeat(hora,4)[:,None],np.zeros((m*4,1))],1)); return 1
total=0; gv=np.random.default_rng(9)
for c,(p,r,seg,lobos,*_) in enumerate(CIPOS):
    if len(p)<20: continue
    grande=len(p)>40; giro,sem=CIPOS[c][5:7]; passo=17 if grande else 21
    for q,meio_ in enumerate(range(9,len(p)-4,14) if grande else [10]):
        if r[meio_]<.17: continue
        t,u,w=Q[c]; fora=nz(p[meio_]*[1,0,1]); fora=nz(fora+[0,.35,0]); m_=[]
        for j in range(lobos):
            f=j/lobos*2*np.pi; y_=f+giro*COMP[c][meio_]+sem*.9; m_.append((np.dot(np.cos(y_)*u[meio_]+np.sin(y_)*w[meio_],fora),f))
        m_.sort(reverse=True)
        for e in range(2 if grande and r[meio_]>.36 else 1): total+=fita(c,max(1,meio_-passo//2-e*2),min(len(p)-3,meio_+passo//2+1-e*3),m_[e][1],(.024+.050*r[meio_])*(1 if e==0 else .75))
print(total,'veios')
meta={}
for nome,m,luz in (('flores_aurora',F,.10),('sol_aurora',S,.35),('veios_aurora',V_,0.)):
    a=m.arr(); np.concatenate([a['v'],a['n'],a['uv'],np.clip(a['c'],0,1),np.full((len(a['v']),1),luz),a['e']],1)[:,:17].astype('<f4').tofile(f'{SAI}/{nome}.v'); a['i'].astype('<i4').tofile(f'{SAI}/{nome}.i'); meta[nome]=len(a['i'])
json.dump(meta,open(SAI+'/eclipse.json','w')); print(meta,len(ordem),'flores e mais',len(mais))
