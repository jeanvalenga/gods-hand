import numpy as np, json, sys, os
from geo import *
R=np.random.default_rng(7)
SAI=sys.argv[1] if len(sys.argv)>1 else os.path.join(os.path.dirname(os.path.abspath(__file__)),'sai'); os.makedirs(SAI,exist_ok=True)
VERDE_E,VERDE_C=hx('3b5c3a'),hx('bab862'); CASCA=hx('d0a176'); PEDRA=hx('E7D2AD'); BRONZE=hx('997141'); OURO=hx('E4AB3F'); VERM=hx('C8472C'); AZUL=hx('3a9c97'); CREME=hx('FFF0C2')
PATINA=hx('5f9682'); PISO=.70   # altura do piso da base
P={k:Malha() for k in ('tronco','folhas','flores','flores_festa','base','metal','sol','tigelas','desejo_criancas','desejo_comida','desejo_moradia','verde','folhas_longe','flores_longe','tronco_sombra')}
# ------------------------------------------------ copa: seis tufos em vírgula
# O da frente (D) era em 62 graus: 14 a menos deixam o medalhão à vista na câmera normal (GPTÉCO, 25 dez).
TUFOS=[('D',48,7.60,-38),('C',139,7.95,0),('A',197,8.85,38),('B',255,9.60,142),('E',312,9.15,180),('F',367,8.35,218)]
class Tufo:
    def __init__(s,ang,y,W=1.72,H=1.05,sem=0,esc=1.,rd=0.,base=False):
        s.base=base; s.y=y;s.H=H;s.W=W;s.sem=sem
        a=np.array([ang-56,ang-40,ang-20,ang,ang+13,ang+22,ang+27]);r=np.array([1.45,1.95,2.95,4.1,5.0,5.75,6.3]); a=ang+(a-ang)*esc; r=(4.3+(r-4.3)*esc+rd)*1.04
        q=np.stack([np.cos(np.radians(a))*r,np.zeros(7),np.sin(np.radians(a))*r],1); s.cl,s.L=spline(q,60)
        s.g=np.random.default_rng(100+sem); s.f=s.g.uniform(0,6.28,8)
    def ponto(s,a,b):
        """disco (a ao longo, b de través) -> mundo, sem normal"""
        a=np.asarray(a,float);b=np.asarray(b,float);t=np.clip((a+1)/2,0,1); rho=np.sqrt(a*a+b*b); th=np.arctan2(b,a)
        k=t*59; c=np.stack([np.interp(k,np.arange(60),s.cl[:,j]) for j in range(3)],-1)
        d=nz(np.stack([np.interp(k,np.arange(60),np.gradient(s.cl[:,j])) for j in range(3)],-1)); lado=np.stack([-d[...,2],0*k,d[...,0]],-1)
        g=.42+.58*smooth(0,.62,t)
        borda=1+rho**3*(.055*np.sin(5*th+s.f[0])+.05*np.sin(9*th+s.f[1])+.03*np.sin(14*th+s.f[2]))
        p=c+lado*(s.W*g*b*borda)[...,None]
        cup=np.clip(1-np.minimum(rho,1)**2.3,0,1)**.62
        bossa=1+.13*np.sin(a*5.2+s.f[3])*np.cos(b*3.6+s.f[4])+.07*np.sin(a*10+b*4+s.f[5])
        h=s.H*(.50+.50*smooth(0,.55,t))*cup*bossa
        inc=.30*(1-smooth(0,.55,t))-.22*smooth(.6,1,t)-.10*np.minimum(rho,1.1)**3-.10*b*g
        p[...,1]=s.y-.45+h+inc*.9
        return p
    def normal(s,a,b,e=.02):
        a,b=np.broadcast_arrays(np.asarray(a,float),np.asarray(b,float)); k=np.minimum(1,.955/np.maximum(np.sqrt(a*a+b*b),1e-6)); a=a*k;b=b*k
        u=s.ponto(a+e,b)-s.ponto(a-e,b);v=s.ponto(a,b+e)-s.ponto(a,b-e);n=nz(np.cross(v,u)); return n*np.sign(n[...,1:2]+1e-9)
TF=[Tufo(t[1],t[2],W=1.36 if i==0 else 1.62,sem=i,esc=.86 if i==0 else 1.,rd=.12 if i==0 else 0.,H=.78+.08*np.sin(i*2.1)) for i,t in enumerate(TUFOS)]
TF2=[Tufo(t[1]+(12 if i%2 else -7),t[2]-.58,W=1.0,sem=20+i,H=.52,esc=.60,rd=.95 if i%2 else 1.05,base=True) for i,t in enumerate(TUFOS) if i>0]
def folha(m,p,dirv,n,comp,larg,cor,ponta,curva,piv_rand,vento,nd):
    x=nz(np.cross(n,dirv)); d=nz(np.cross(x,n))
    def q(l,w,h): return p+d*l*comp+x*w*larg+n*h*comp
    b=q(0,0,0); me=q(.5,0,.10); tp=q(1,0,-curva); e1=q(.40,.5,-.02); e2=q(.40,-.5,-.02); f1=q(.74,.33,-.06-curva*.4); f2=q(.74,-.33,-.06-curva*.4)
    for lado,(e,f) in ((1,(e1,f1)),(-1,(e2,f2))):
        V=np.array([b,e,f,tp,me]); nn=nz(nd*.95+x*lado*.42+n*.25); N=np.tile(nn,(5,1)); N[2:4]=nz(nn+d*.35)
        C=np.array([cor*.62,cor*.95,cor*1.06,ponta,cor*.92])*(1.07 if lado>0 else .95)
        E=np.concatenate([np.tile(p,(5,1)),np.full((5,1),piv_rand),np.array([[0],[.4],[.8],[1],[.5]])*vento],1)
        m.add(V,N,np.array([[.5,0],[1,.4],[.9,.74],[.5,1],[.5,.5]]),np.clip(C,0,1),orienta(V,N,[[0,1,4],[1,2,4],[2,3,4]]),E)
def flor(m,p,n,r,g,rnd):
    x=nz(np.cross(n,g.normal(size=3))); z=np.cross(x,n)
    for k in range(5):
        a=k/5*6.283; d=np.cos(a)*x+np.sin(a)*z; s=-np.sin(a)*x+np.cos(a)*z
        V=np.array([p+n*.02,p+d*r*.62+s*r*.36+n*r*.24,p+d*r*1.05+n*r*.14,p+d*r*.62-s*r*.36+n*r*.24]); N=np.tile(nz(n+d*.25),(4,1))
        m.add(V,N,None,np.array([hx('f3d98a'),hx('fffaec'),hx('ffffff'),hx('fbf0dc')]),orienta(V,N,[[0,1,2],[0,2,3]]),np.concatenate([np.tile(p,(4,1)),np.full((4,1),rnd),np.zeros((4,1))],1))
    V=np.array([p+n*r*.34]+[p+n*r*.12+(np.cos(a)*x+np.sin(a)*z)*r*.24 for a in np.arange(5)/5*6.283]); N=nz(np.vstack([n]+[(q-p)+n*.02 for q in V[1:]]))
    m.add(V,N,None,hx('EDB23C'),orienta(V,N,[[0,k+1,(k+1)%5+1] for k in range(5)]),np.concatenate([np.tile(p,(6,1)),np.full((6,1),rnd),np.zeros((6,1))],1))
def folha_longe(m,p,dirv,n,comp,larg,cor,ponta,curva,piv_rand,vento,nd):
    x=nz(np.cross(n,dirv)); d=nz(np.cross(x,n)); V=np.array([p,p+d*comp*.5+x*larg*.5,p+d*comp-n*curva*comp,p+d*comp*.5-x*larg*.5,]); 
    N=nz(np.array([nd,nd+x*.4,nd+d*.35,nd-x*.4])); m.add(V,N,np.array([[.5,0],[1,.5],[.5,1],[0,.5]]),np.clip(np.array([cor*.62,cor,ponta,cor*.95]),0,1),orienta(V,N,[[0,1,2],[0,2,3]]),np.concatenate([np.tile(p,(4,1)),np.full((4,1),piv_rand),np.array([[0],[.5],[1],[.5]])*vento],1))
def flor_longe(m,c,n,r):
    x=nz(np.cross(n,[.3,.1,1.])); z=np.cross(x,n); V=np.array([c]+[c+(np.cos(a)*x+np.sin(a)*z)*r*(1 if k%2 else .55) for k,a in enumerate(np.arange(10)/10*6.283)]); N=np.tile(n,(11,1)); m.add(V,N,None,np.vstack([hx('f6dc92')]+[hx('fffaee')]*10),orienta(V,N,[[0,k+1,(k+1)%10+1] for k in range(10)]),np.concatenate([np.tile(c,(11,1)),np.full((11,1),.5),np.zeros((11,1))],1))
def copa():
    for i,t,LONGE in [(i,t,z) for z in (0,1) for i,t in enumerate(TF+TF2)]:
        g=np.random.default_rng(40+i); alvo=P['folhas_longe' if LONGE else 'folhas']
        # Miolo escuro fechado: tapa os vãos entre as folhas e dá o fundo por baixo.
        A,B=np.meshgrid(np.linspace(0,.93,7),np.arange(27)/26*2*np.pi,indexing='ij'); a=A*np.cos(B);b=A*np.sin(B); V=t.ponto(a,b); n=t.normal(a,b)
        V=V-n*.13; h=(V[...,1]-t.y+.6)/1.5; c=VERDE_E*(.62+.35*np.clip(h,0,1))[...,None]*(1-smooth(.55,0,A)[...,None]*0)+(VERDE_C*.80-VERDE_E*.6)*smooth(0,1,1-A/.5)[...,None]
        pv=np.concatenate([np.broadcast_to(t.ponto(-.1,0.)-[0,.3,0],V.shape),np.full(V.shape[:2]+(1,),2.),np.zeros(V.shape[:2]+(1,))],-1)
        alvo.add(V.reshape(-1,3),n.reshape(-1,3),np.full((7*27,2),.5),c.reshape(-1,3),orienta(V.reshape(-1,3),n.reshape(-1,3),grade(7,26)),pv.reshape(-1,5))
        U=V.copy();U[...,1]=np.minimum(V[...,1],V[-1:,:,1].mean()+.10+.30*(1-A**2)); nn=np.broadcast_to(np.array([0,-1.,0]),U.shape).reshape(-1,3)
        U[-1]=V[-1]; alvo.add(U.reshape(-1,3),nn,np.full((7*27,2),.5),VERDE_E*.62,orienta(U.reshape(-1,3),nn,grade(7,26)),pv.reshape(-1,5))
        # Folhas em telhas, da borda para o alto.
        aneis=[(1.02,.95,.10),(1.0,.55,.0)]+[(r,None,0) for r in np.linspace(.92,.12,(4 if t.base else 5) if LONGE else (8 if t.base else 11))]+([] if LONGE else [(.02,None,0)])
        for q,(rho,tomba,dy) in enumerate(aneis[1:] if LONGE else aneis):
            th=np.linspace(0,2*np.pi,200); C=t.ponto(rho*np.cos(th),rho*np.sin(th)); l=np.r_[0,np.cumsum(np.linalg.norm(np.diff(C,axis=0),axis=1))]
            m=max(4,int(l[-1]/(.50 if LONGE else .265 if q<2 else .30)))
            for k in range(m):
                a0=np.interp((k+.5*(q%2)+g.uniform(-.25,.25))/m%1*l[-1],l,th); r0=np.clip(rho+g.uniform(-.035,.035),.02,1.05); a,b=r0*np.cos(a0),r0*np.sin(a0)
                p=t.ponto(a,b); n=t.normal(a,b); r1=min(r0,.93); fora=nz(t.ponto(r1*1.06*np.cos(a0),r1*1.06*np.sin(a0))-t.ponto(r1*.9*np.cos(a0),r1*.9*np.sin(a0)))
                rad=nz(np.array([fora[0],0,fora[2]])); nl=n
                if tomba: 
                    fora=nz(rad*np.cos(tomba)-np.array([0,np.sin(tomba),0])); nl=nz(rad*np.sin(tomba)+np.array([0,np.cos(tomba),0])); p=p-np.array([0,dy,0])-rad*.10
                giro=rot(nl,g.normal(0,.30)); fora=giro@fora; nl=nz(nl+fora*-.10+g.normal(0,.10,3))
                alt=np.clip((p[1]-t.y+.65)/1.5,0,1); luz=np.clip(.14+.74*alt+g.normal(0,.13)-(.12 if tomba else 0),0,1); cor=VERDE_E*(1-luz)+VERDE_C*luz
                cor=cor*np.array([1+g.normal(0,.04),1.04,1+g.normal(0,.05)]); pt=np.clip(cor*1.12+np.array([.05,.06,.0])*(.4+luz),0,1)
                comp=g.uniform(.46,.62)*(1.75 if LONGE else 1)*(1.0 if rho>.3 else .85)
                (folha_longe if LONGE else folha)(alvo,p+nl*.02,fora,nl,comp,comp*g.uniform(.50,.60),cor,pt,g.uniform(.05,.20),g.uniform(0,1),.6+.6*rho,nz(n*.9+nl*.5+rad*.18))
        if LONGE: continue
        # Flores em cachos.
        for fk,(m,nc,cach) in enumerate((('flores',2 if t.base else 5,(4,6)),('flores_festa',6 if t.base else 13,(5,8)))):
            for c in range(nc):
                a0=(c+g.uniform(-.25,.25))/nc*6.283*(1 if fk==0 else 2.618); r0=g.uniform(.30,.78) if fk==0 else np.sqrt((c+.5)/nc)*.9; q=t.ponto(r0*np.cos(a0),r0*np.sin(a0)); n=t.normal(r0*np.cos(a0),r0*np.sin(a0))
                if n[1]<.35: continue
                if fk==0: flor_longe(P['flores_longe'],q+n*.17,n,.27)
                for j in range(g.integers(*cach)):
                    x=nz(np.cross(n,[.3,.1,1.])); z=np.cross(x,n); w=j*2.4; d=(np.cos(w)*x+np.sin(w)*z)*.17*np.sqrt(j)
                    flor(P[m],q+d+n*(.15-.05*j/6),nz(n+d*1.2+g.normal(0,.12,3)),g.uniform(.125,.165),g,g.uniform(0,1))
# ------------------------------------------------ tronco trançado
def cip(l): return [np.r_[cil(a,r,y),q] for a,r,y,q in l]
def corda(l,n,seg,lobos=5,amp=.17,giro=.55,tom=1.,sem=0,uvu=2):
    c,_=spline(cip(l) if len(l[0])==4 and not isinstance(l[0],np.ndarray) else l,n); p=c[:,:3].copy(); p[:,1]+=PISO
    al=np.clip((p[:,1]-PISO)/6,0,1)[:,None]; cor=CASCA*tom*(.80+.30*al)
    tubo(P['tronco'],p,c[:,3],seg,cor,lobos,amp,giro,(uvu,.30),.50,(.055,sem*1.3),fase=sem*.9); k=max(4,n//2); q=np.linspace(0,n-1,k).astype(int); tubo(P['tronco_sombra'],p[q],c[q,3]*.60,max(5,seg//3),CASCA); return p,c[:,3]
BR=[]
def tronco():
    for i,(nome,T,yt,H) in enumerate(TUFOS):
        yt=yt-PISO; a1=H+38; d=T-a1
        l=[(H-104,3.55,-.04,.13),(H-97,2.85,.16,.33),(H-84,1.95,.72,.53),(H-58,1.08,1.75,.60),(H-22,1.34,2.45,.54),(H-2,1.92,3.50,.45),(H+5,2.0,4.45,.42),(a1,1.42,5.55,.41),
           (a1+.34*d,1.78,5.55+.40*(yt-6.2),.38),(a1+.64*d,2.6,5.55+.74*(yt-6.2),.32),(a1+.86*d,3.35,yt-.72,.25),(T,4.1,yt-.42,.19),(T+9,5.0,yt-.42,.10)]
        p,r=corda(l,58,20,5,.25,.42,1+.05*np.sin(i*2.4),i); BR.append((p,r))
        g=np.random.default_rng(60+i); t=TF[i]
        for k in range(9):
            s=int(58*(.70+.028*k)); s=min(s,55); o=p[s]; a=g.uniform(-.55,.80); b=(1 if k%2 else -1)*g.uniform(.35,.8); f=t.ponto(a*.9,b*.9); f[1]-=.30
            m=(o+f)/2+np.array([0,-.12,0])+g.normal(0,.08,3); q=[np.r_[o-[0,PISO,0],r[s]*.62],np.r_[m-[0,PISO,0],.085],np.r_[f-[0,PISO,0],.035]]
            corda([np.array(x) for x in q],9,7,3,.10,1.2,.95,k,1)
    bracos={'D':[(152,3.6,-.04,.15),(141,2.85,.18,.37),(123,2.0,.80,.55),(95,1.42,1.85,.57),(60,1.80,2.75,.54),(36,2.35,3.70,.50),(25,3.3,4.55,.43),(20,4.5,4.95,.36),(17,5.7,5.15,.29),(15,6.4,5.55,.18),(14,6.7,6.0,.09),(13,6.75,6.45,.03)],
     'E':[(-42,3.6,-.04,.15),(-54,2.85,.18,.37),(-77,2.0,.80,.55),(-112,1.38,1.85,.57),(-146,1.80,2.75,.54),(-170,2.35,3.70,.50),(-182,3.3,4.55,.43),(-190,4.5,4.95,.37),(-195,5.7,5.12,.31),(-198,6.6,5.38,.19),(-200,6.95,5.85,.09),(-202,7.05,6.35,.03)],
     'T':[(203,3.6,-.04,.15),(217,2.8,.18,.36),(234,1.95,.80,.52),(258,1.35,1.85,.55),(276,1.50,2.85,.50),(286,2.0,3.75,.45),(289,2.95,4.45,.38),(286,4.0,4.75,.31),(281,5.0,5.05,.24),(276,5.4,6.2,.16),(273,5.4,7.8,.07)]}
    BRA={}
    for i,(k,l) in enumerate(bracos.items()): BRA[k]=corda(l,60,20,5,.25,.42,1.06,10+i)
    for k,(p,r) in BRA.items():
        g=np.random.default_rng(ord(k)); 
        tu=TF[{'D':5,'E':1,'T':3}[k]]
        for j in range(6):
            s=49+int(1.8*j); o=p[s]; f=tu.ponto(g.uniform(.35,.95),(1 if j%2 else -1)*g.uniform(.2,.7)); f[1]-=.30; q=[np.r_[o-[0,PISO,0],r[s]*.6],np.r_[(o+f)/2-[0,PISO+.15,0],.075],np.r_[f-[0,PISO,0],.03]]; corda([np.array(x) for x in q],8,7,3,.10,1.2,.95,j,1)
    # Ponta dos braços: um raminho com folhas, para não acabar em toco.
    for k in 'DE':
        p=BRA[k][0]; t=nz(p[-1]-p[-4]); g=np.random.default_rng(80+ord(k))
        for j in range(16):
            o=p[-1-(j%7)]; a=j*2.4; d=nz(np.array([np.cos(a),.35+.25*(j%3),np.sin(a)])+t*.4); n=nz(np.array([0,1.,0])+d*.2); luz=g.uniform(.45,.95); c=VERDE_E*(1-luz)+VERDE_C*luz; L=g.uniform(.38,.52)
            for m in (P['folhas'],P['folhas_longe']): folha(m,o+PISO*0,d,n,L,L*.55,c,np.clip(c*1.15,0,1),.12,g.uniform(0,1),.9,n)
    # Raízes soltas entre as principais.
    g=np.random.default_rng(5)
    for k in range(13):
        a=k*360/13+g.uniform(-7,7); L=g.uniform(2.75,3.75); s=g.uniform(8,20)*g.choice([-1,1]); r0=g.uniform(.26,.38)
        l=[(a+34,.75,1.7,r0*.9),(a+22,1.25,1.0,r0*1.05),(a+10,1.8,.46,r0*1.08),(a+s*.5,2.45,.17,r0*.86),(a-s*.3,L*.86,.05,r0*.55),(a+s*.2,L,-.08,r0*.2)]
        p,r=corda(l,22,12,3,.15,.5,.92,20+k)
        if k%2==0:
            s0=12; o=p[s0]; d=nz(o*[1,0,1]); x=np.array([-d[2],0,d[0]])*g.choice([-1,1]); q=[np.r_[o-[0,PISO,0],r[s0]*.7],np.r_[o+d*.45+x*.28-[0,PISO+.12,0],r[s0]*.5],np.r_[o+d*.95+x*.62-[0,PISO+.02,0],.08],np.r_[o+d*1.3+x*.7,.03]]; q[1][1]=max(.03,q[1][1]-.0);q[2][1]=.01;q[3][1]=-.07
            corda([np.array(z) for z in q],11,9,3,.12,.5,.9,k,1)
    return BRA
# ------------------------------------------------ metal
def solzinho(m,c,n,r,raios=12,disco=False,cor=OURO,cima=(0,1,0),esp=.35):
    n=nz(np.asarray(n,float)); M=base_de(np.asarray(cima,float),n); s=Malha()
    a=np.arange(raios)/raios*6.283
    for k,x in enumerate(a):
        L=r*(1. if k%2==0 else .78); d=np.array([np.cos(x),np.sin(x),0]);t=np.array([-d[1],d[0],0]);w=r*.135;h=r*esp*.45
        V=np.array([d*r*.40-t*w,d*r*.68+[0,0,h],d*L,d*r*.40+t*w,d*r*.40+[0,0,h*.8]]); 
        for tri,sg in (((0,2,1),-1),((0,1,4),-1),((3,1,2),1),((3,4,1),1)):
            q=V[list(tri)]; nn=nz(np.array([0,0,1.])+t*sg*.75); N=np.tile(nn,(3,1)); s.add(q,N,q[:,:2],cor*(1.08 if sg*t[1]>0 else .84),orienta(q,N,[[0,1,2]]))
    pr=[(r*.44,0),(r*.44,r*esp*.35),(r*.38,r*esp*.45),(r*.34,r*esp*.42),(r*.31,r*esp*.62),(r*.19,r*esp*.9),(0,r*esp)]; q=Malha(); torno(q,pr,14,cor*np.array([[.8],[.95],[1.1],[.75],[1.],[1.1],[1.18]])); s.une(q,np.array([[1,0,0],[0,0,-1],[0,1,0]],float).T@np.eye(3) if False else np.array([[1,0,0],[0,0,1.],[0,1,0]]))
    if 0: pass
    m.une(s,M,c)
def anel(m,c,n,R0,r,cor,seg=16,ts=6,ini=0,fim=6.2832):
    M=base_de(np.array([0,1.,0.001]),np.asarray(n,float)); a=np.linspace(ini,fim,seg+1); p=np.stack([np.cos(a)*R0,np.sin(a)*R0,0*a],1)@M.T+c; tubo(m,p,r,ts,cor,tampa=fim-ini<6.28)
def corrente(m,a,b,cor,elo=.10,r=.018):
    a=np.asarray(a,float);b=np.asarray(b,float);L=np.linalg.norm(b-a);n=max(2,int(L/(elo*1.45)));d=nz(b-a);x=nz(np.cross(d,[.3,.2,1.]));z=np.cross(d,x)
    for k in range(n):
        c=a+(b-a)*(k+.5)/n;h=L/n*.72;e=x if k%2 else z;t=np.arange(11)/10*6.2832;p=c+np.cos(t)[:,None]*e*h*.42+np.sin(t)[:,None]*d*h; tubo(m,p,r,5,cor,tampa=False)
def bracadeira(p,r,s,desejo):
    m=P['metal']; c=p[s]; t=nz(p[s+1]-p[s-1]); M=base_de(np.array([0,1.,0]),t); R0=r[s]*1.16; 
    larg=.25; q=Malha(); b=BRONZE*1.25; o=OURO*.96
    pr=[(R0*.9,-larg),(R0*1.10,-larg),(R0*1.13,-larg*.86),(R0*1.10,-larg*.72),(R0*1.03,-larg*.68),(R0*1.03,larg*.68),(R0*1.10,larg*.72),(R0*1.13,larg*.86),(R0*1.10,larg),(R0*.9,larg)]
    torno(q,pr,18,np.array([b*.7,o,o*1.1,o,b*.6,b*.6,o,o*1.1,o,b*.7])); G=np.array([[1,0,0],[0,0,1.],[0,1,0]]); m.une(q,M@G,c)
    for sg in (-1,1):
        n=M[:,0]*sg; solzinho(m,c+n*R0*1.02,nz(n+np.array([0,.25,0])),larg*.82,12,cima=t,esp=.4)
    solzinho(m,c+M[:,1]*R0*1.02,M[:,1],larg*.82,12,cima=t,esp=.4)
    f=c-np.array([0,1,0])*(R0*1.06); anel(m,f-[0,.07,0],t,.085,.026,OURO*.95,14,6)
    return f-np.array([0,.15,0])
def sol():
    # No vão em gota, pendurado do alto. Origem no gancho, para poder balançar.
    m=P['sol']; R0=.65; y=-1.10; q=Malha()
    pr=[(0,.0),(R0*.80,.0),(R0*.84,.035),(R0*.93,.055),(R0,.02),(R0,-.02)]
    for sg in (1,-1):
        s=Malha(); torno(s,[(r,abs(h)+.03) for r,h in pr[::-1]],30,np.array([BRONZE,OURO*1.05,OURO*1.15,BRONZE*1.1,OURO*.92,OURO*.86]),uv=.6); G=np.array([[1,0,0],[0,0,1.],[0,1,0]]); G[2]*=sg; q.une(s,G)
        solzinho(q,np.array([0,0,.035*sg]),[0,0,sg],R0*.78,16,esp=.32)
    tubo(q,np.stack([np.cos(np.linspace(0,6.2832,31))*R0,np.sin(np.linspace(0,6.2832,31))*R0,np.zeros(31)],1),.055,7,OURO*.9,tampa=False)
    m.une(q,None,(0,y,0)); anel(m,np.array([0,y+R0+.09,0]),[0,0,1],.075,.024,OURO); corrente(m,[0,y+R0+.15,0],[0,.1,0],BRONZE*1.05,.105,.019)
def tigelas():
    for k in range(6):
        c=cil(30+60*k,4.42,PISO); m=P['tigelas']; q=Malha()
        torno(q,[(.27,0),(.275,.045),(.25,.07),(.15,.09),(.11,.15),(.13,.2)],18,np.array([PATINA*.8,PATINA*1.05,PATINA*1.15,PATINA*.9,BRONZE*.8,BRONZE*.8]))
        torno(q,[(.11,.17),(.25,.215),(.35,.30),(.395,.40),(.415,.42),(.395,.425),(.33,.33),(.20,.275),(0,.26)],20,np.array([BRONZE*.75,BRONZE*.95,OURO*.85,OURO,OURO*1.12,OURO*1.1,BRONZE*.9,BRONZE*.7,BRONZE*.6])); m.une(q,None,c)
# ------------------------------------------------ base de pedra
def setor(r0,r1,a0,a1,n):
    a=np.linspace(a0,a1,n+1); return np.vstack([np.stack([np.cos(a)*r1,np.sin(a)*r1],1),np.stack([np.cos(a[::-1])*r0,np.sin(a[::-1])*r0],1)])
def degrau(r0,r1,y0,y1,n,g):
    m=P['base']; ju=.011
    c=np.arange(n)/n*2*np.pi+g.uniform(0,1); c=c+g.uniform(-.12,.12,n)*2*np.pi/n
    for k in range(n):
        a0=c[k];a1=c[(k+1)%n]+(2*np.pi if k==n-1 else 0); j=ju/r1; cor=PEDRA*g.uniform(.90,1.06)*np.array([1,1+g.normal(0,.012),1+g.normal(0,.03)]); ch=.03; s=4; dy=g.uniform(-.008,.008); a=np.linspace(a0+j,a1-j,s+1); D=np.stack([np.cos(a),0*a,np.sin(a)],1); up=np.array([0,1.,0])
        pr=[(r1,y0),(r1,y1-ch+dy),(r1-ch,y1+dy),(r0,y1+dy)]; ns=[D,nz(D+up),np.tile(up,(s+1,1))]; de=g.uniform(0,3,2)
        for q,(A,B,f) in enumerate(((pr[0],pr[1],.9),(pr[1],pr[2],1.12),(pr[2],pr[3],1.))):
            V=np.vstack([D*A[0]+up*A[1],D*B[0]+up*B[1]]);N=np.vstack([ns[q]]*2); u=np.concatenate([a*r1]*2)
            U=np.stack([u,np.r_[np.full(s+1,A[1]+A[0]),np.full(s+1,B[1]+B[0])]],1)*.6+de; C=np.tile(np.clip(cor*f,0,1),(2*s+2,1)); 
            if q==2: C[s+1:]*=.80
            if q==0: C[:s+1]*=.80
            I=[]; 
            for e in range(s): I+=[[e,e+1,e+s+2],[e,e+s+2,e+s+1]]
            m.add(V,N,U,C,orienta(V,N,I))
        for ang,sg in ((a0+j,-1),(a1-j,1)):
            d=np.array([np.cos(ang),0,np.sin(ang)]);nl=np.array([-d[2],0,d[0]])*sg; V=np.array([d*r0+up*y0,d*r1+up*y0,d*r1+up*(y1-ch+dy),d*(r1-ch)+up*(y1+dy),d*r0+up*(y1+dy)]);N=np.tile(nl,(5,1)); m.add(V,N,None,cor*.72,orienta(V,N,[[0,1,2],[0,2,3],[0,3,4]]))
def base():
    g=np.random.default_rng(3); m=P['base']; f=lambda k,n:k/n*2*np.pi
    degrau(5.45,6.0,-.45,.17,30,g); degrau(4.95,5.62,.0,.34,28,g)
    torno(m,[(5.9,.10),(4.9,.12)],48,PEDRA*.45); torno(m,[(5.5,.29),(4.9,.30)],48,PEDRA*.45)
    # Faixa verde-cobre com filetes de ouro.
    pr=[(5.22,.30),(5.22,.345),(5.17,.36),(5.17,.625),(5.22,.64),(5.22,.70),(5.19,.725),(5.05,.725),(5.03,.70)]
    k=np.array([OURO*.75,OURO*.85,PATINA*.72,PATINA*1.05,OURO*.8,OURO*.95,OURO*1.1,OURO*.95,OURO*.6]); torno(P['metal'],pr,64,k)
    for q in range(20):
        a=f(q+.5,20); d=np.array([np.cos(a),0,np.sin(a)]); solzinho(P['metal'],d*5.165+[0,.49,0],d,.185,12,esp=.5)
        a=f(q,20); d=np.array([np.cos(a),0,np.sin(a)]); caixa(P['metal'],d*5.17+[0,.49,0],(.035,.27,.03),PATINA*.55,.008,rot([0,1,0],-a+np.pi/2))
    # Piso: rejunte escuro, lajes irregulares e raios de ouro.
    torno(m,[(5.06,PISO-.045),(3.0,PISO-.045)],48,PEDRA*.50)
    nr=20
    for q in range(nr):
        a0,a1=f(q,nr),f(q+1,nr); jr=.05
        d=np.array([np.cos(a0),np.sin(a0)]);t=np.array([-d[1],d[0]]); w=.030; c2=np.array([d*3.1-t*w,d*5.03-t*w,d*5.03+t*w,d*3.1+t*w]); placa(P['metal'],c2,PISO-.05,PISO+.012,OURO*g.uniform(.86,1.),.010)
        cortes=np.array([3.05,g.uniform(3.62,3.9),g.uniform(4.3,4.55),5.03])
        for r in range(3):
            r0,r1=cortes[r]+.012,cortes[r+1]-.012; b0,b1=a0+jr/((r0+r1)/2),a1-jr/((r0+r1)/2); mei=[b0,b1]
            if r>0 or g.random()<.35: mei=[b0,b0+(b1-b0)*g.uniform(.36,.64),b1]
            for z in range(len(mei)-1):
                j0=.010/r1 if z>0 else 0; j1=.010/r1 if z<len(mei)-2 else 0; c2=setor(r0,r1,mei[z]+j0,mei[z+1]-j1,2)
                if len(mei)>2 and z==0: x=g.uniform(-.05,.05); c2[2]+=0
                placa(m,c2,PISO-.05,PISO+g.uniform(-.006,.008),np.clip(PEDRA*g.uniform(.86,1.05)*np.array([1,1+g.normal(0,.015),1+g.normal(0,.04)]),0,1),.014,.6,g.uniform(0,3,2))
    # Terra em volta das raízes, com beirada torta.
    n=40; a=np.arange(n+1)/n*2*np.pi; rr=3.32+.16*np.sin(a*5+1)+.12*np.sin(a*9)+.06*np.sin(a*17); rr[-1]=rr[0]
    V=np.vstack([[[0,PISO+.10,0]],np.stack([np.cos(a)*rr*.75,np.full(n+1,PISO+.09),np.sin(a)*rr*.75],1),np.stack([np.cos(a)*rr,np.full(n+1,PISO-.01),np.sin(a)*rr],1)]);N=np.tile([0,1.,0],(len(V),1))
    I=[[0,k+1,k+2] for k in range(n)]+[t for k in range(n) for t in ([k+1,k+2,k+n+3],[k+1,k+n+3,k+n+2])]
    P['verde'].add(V,N,None,np.vstack([np.tile(hx('4a4a2c'),(n+2,1)),np.tile(hx('5f6a34'),(n+1,1))]),orienta(V,N,I))
    for k in range(120):
        an=g.uniform(0,360); r=g.uniform(2.3,3.45); o=cil(an,r,PISO+.0); cor=hx('5d7a2f')*g.uniform(.8,1.25)
        for b in range(6):
            d=nz(np.array([g.normal(),0,g.normal()])); h=g.uniform(.12,.27); s=np.array([-d[2],0,d[0]])*.028; tp=o+d*h*.75+[0,h,0]; md=o+d*h*.25+[0,h*.62,0]
            V=np.array([o-s,o+s,md+s*.8,md-s*.8,tp]); N=np.tile(nz(np.array([0,1,0])+d*.3),(5,1)); P['verde'].add(V,N,None,np.clip(np.array([cor*.6,cor*.6,cor,cor,cor*1.25]),0,1),orienta(V,N,[[0,1,2],[0,2,3],[3,2,4]]))
    import trimesh
    for k in range(20):
        an=g.uniform(0,360); s=trimesh.creation.icosphere(1); v=s.vertices*(1+g.normal(0,.10,(len(s.vertices),1)))*g.uniform(.07,.17)*[1,.7,1]; q=s.faces; vv=v[q].reshape(-1,3)+cil(an,g.uniform(2.7,3.5),PISO+.02); nn=np.repeat(nz(np.cross(v[q[:,1]]-v[q[:,0]],v[q[:,2]]-v[q[:,0]])),3,0); nn=nz(nn+.8*nz(v[q].reshape(-1,3))); ii=np.arange(len(vv)); m.add(vv,nn,vv[:,[0,2]]*1.5,PEDRA*g.uniform(.72,.92),orienta(vv,nn,ii))
# ------------------------------------------------ desejos (origem no gancho)
CORDA=hx('c9a368')
def cordao(m,a,b,r=.018): 
    a=np.asarray(a,float);b=np.asarray(b,float); n=max(3,int(np.linalg.norm(b-a)/.07)); p=a+(b-a)*np.linspace(0,1,n)[:,None]; tubo(m,p,r,6,CORDA,3,.16,14.,(1,1),.6)
def no(m,p,r=.036):
    q=Malha(); torno(q,[(.001,-r),(r*.8,-r*.6),(r,0),(r*.8,r*.6),(.001,r)],8,CORDA*.92); m.une(q,None,p)
def gancho(m):
    t=np.linspace(-.3,3.9,14); p=np.stack([np.sin(t)*.05-.01,np.cos(t)*.05-.11,0*t],1); p=np.vstack([[0,.03,0],[0,-.02,0],p]); tubo(m,p,.017,6,BRONZE*1.1)
    return np.array([0,-.16,0])
def criancas():
    m=P['desejo_criancas']; o=gancho(m); no(m,o-[0,.05,0],.05); V=VERM; T=np.array([0,-1.02,0]); L,A,H=.50,.30,.36
    # Cabeceiras recortadas nos dois lados, com sol.
    for s in (-1,1):
        z=np.array([-.30,-.33,-.335,-.29,-.20,-.10,0,.10,.20,.29,.335,.33,.30]);y=np.array([-.02,.16,.33,.40,.42,.47,.50,.47,.42,.40,.33,.16,-.02]); q=Malha(); placa(q,np.stack([z,-y],1),-.035,.035,V*.98,.014); G=np.array([[0,1.,0],[0,0,-1],[1,0,0]]); G[0]*=s; m.une(q,G,T+[s*L,0,0])
        solzinho(m,T+[s*(L+.035),.22,0],[s,0,0],.15,12,esp=.35)
        for zz in (-.30,.30): no(m,T+[s*L,.40,zz],.04); cordao(m,T+[s*L,.41,zz],o-[0,.05,0])
        # Pés e balanço.
        a=np.linspace(-.78,.78,13); p=np.stack([np.full(13,s*(L-.06)),-.02-.20-.42*(np.cos(a)-np.cos(.0))*-1-.0,np.sin(a)*.62],1); p[:,1]=-.24+.42*(1-np.cos(a)); 
        for k in range(12): caixa(m,T+(p[k]+p[k+1])/2,(.075,.07,np.linalg.norm(p[k+1]-p[k])*1.12),V*(.92),.012,base_de(np.array([0,1.,0]),p[k+1]-p[k]))
        for zz in (-.2,.2): caixa(m,T+[s*(L-.06),-.10,zz*1.05],(.07,.22,.07),V*.88,.012,rot([1,0,0],-zz*.9))
    for zz in (-A,A):
        for y in (.0,.33): caixa(m,T+[0,y,zz],(2*L,.07,.055),V*1.03,.012)
        for x in np.linspace(-.40,.40,8): caixa(m,T+[x,.165,zz],(.048,.28,.035),V*.96,.008)
    caixa(m,T+[0,.0,0],(2*L-.05,.05,2*A),V*.7,.01)
    q=Malha(); 
    for c,t in (((.05,.13,0),(.74,.20,.50)),((-.30,.27,0),(.26,.15,.44))): caixa(q,c,t,CREME*.98,.06)
    m.une(q,None,T)
def comida():
    m=P['desejo_comida']; o=gancho(m); cordao(m,o,o-[0,.22,0],.026); no(m,o-[0,.06,0],.045); C=o-np.array([0,.80,0]); g=np.random.default_rng(2)
    # Hastes que se cruzam no laço e espigas abertas em leque.
    H=[(0,0)]+[(a,.36) for a in np.arange(5)/5*6.283]+[(a+.35,.80) for a in np.arange(8)/8*6.283]
    for k,(a,ab) in enumerate(H):
        d=np.array([np.cos(a),0,np.sin(a)*.9]); topo=C+d*ab*.36+[0,.24+.14*(1-ab),0]; pe=C-d*ab*.24-np.array([0,.50+.05*np.sin(k*2),0]); l=[np.r_[pe,.028],np.r_[C+d*ab*.055,.024],np.r_[topo,.018]]
        c,_=spline(l,7); tubo(m,c[:,:3],c[:,3],6,OURO*np.array([.96,.93,.85])*g.uniform(.86,1.06)); e=nz(c[-1,:3]-c[-3,:3]+d*ab*.05); x=nz(np.cross(e,[.2,.1,1.])); z=np.cross(e,x); L=.40
        for j in range(6):
            for s in range(3):
                w=s*2.094+j*1.047; q=np.cos(w)*x+np.sin(w)*z; p0=topo+e*(j/6*L); dg=nz(e*1.0+q*.62); r=.058*(1-.07*j); n=q; t=np.cross(dg,n); V=np.array([p0+q*.01,p0+dg*.075+t*r*.72+q*.02,p0+dg*.17+q*.01,p0+dg*.075-t*r*.72+q*.02,p0+dg*.07+q*r*1.15]); N=nz(np.array([q-dg*.4,q*.6+t,q*.5+dg,q*.6-t,q])); cc=OURO*g.uniform(.95,1.1); m.add(V,N,None,np.clip(np.array([cc*.62,cc*.92,cc*1.12,cc*.92,cc*1.12]),0,1),orienta(V,N,[[0,1,4],[1,2,4],[2,3,4],[3,0,4]]))
        for s in range(3):
            w=s*2.094; q=np.cos(w)*x+np.sin(w)*z; p0=topo+e*L*.95; V=np.array([p0+q*.02,p0-q*.02+z*.012,p0+e*.20+q*.055]); N=np.tile(nz(q+e*.2),(3,1)); m.add(V,N,None,OURO*1.12,orienta(V,N,[[0,1,2]])); m.add(V,-N,None,OURO*.9,orienta(V,-N,[[0,1,2]]))
    q=Malha(); torno(q,[(.115,-.055),(.13,-.03),(.13,.03),(.115,.055)],14,AZUL*np.array([[.8],[1.],[1.08],[.85]])); m.une(q,None,C)
    for f in (1,-1):
        no2=Malha(); caixa(no2,(0,0,.145*f),(.075,.085,.05),AZUL*1.08,.018)
        for s in (-1,1):
            t=np.linspace(0,6.283,13); p=np.stack([s*(.13-.13*np.cos(t)),.07*np.sin(t)+.035*(1-np.cos(t))*.5,np.full(13,.145*f)],1)
            for k in range(12):
                d=p[k+1]-p[k]; caixa(no2,(p[k]+p[k+1])/2,(np.linalg.norm(d)*1.2,.016,.085),AZUL*(1.0 if k<6 else .82),.004,rot([0,0,1],np.arctan2(d[1],d[0])))
            for k in range(5): 
                a0=np.array([s*(.03+.035*k),-.03-.062*k,.150*f]); caixa(no2,a0,(.075,.075,.014),AZUL*(.95-.03*k),.004,rot([0,0,1],s*.45+.12*np.sin(k)))
        m.une(no2,None,C)
def moradia():
    m=P['desejo_moradia']; o=gancho(m); T=np.array([0,-1.22,0]); W=np.array([.72,.42,.60]); no(m,o-[0,.05,0],.045)
    for x in (-.13,.13): cordao(m,o-[0,.05,0],T+[x,.80,0]); no(m,T+[x,.79,0],.05)
    g=np.random.default_rng(9); px=PEDRA*.98
    for k in range(4): 
        for zz in (-.30,.30): caixa(m,T+[-.30+.2*k,.045,zz],(.192,.12,.10),px*g.uniform(.9,1.04),.018)
    for xx in (-.36,.36):
        for k in range(2): caixa(m,T+[xx,.045,-.12+.24*k],(.10,.12,.232),px*g.uniform(.9,1.04),.018)
    for k in range(5): 
        y=.145+.085*k; c=AZUL*np.array([1.02,1.05,1.02])*g.uniform(.93,1.08); caixa(m,T+[0,y,0],(W[0],.081,W[2]),np.clip(c*1.05,0,1),.010)
    # Empenas e telhado de duas águas com telhas em fiadas. A cumeeira corre em X.
    for s in (-1,1):
        for k in range(4): y=.565+.062*k; caixa(m,T+[s*(W[0]/2-.03),y,0],(.06,.058,W[2]*(1-.235*(k+.5))),AZUL*1.05*g.uniform(.94,1.06),.008)
        caixa(m,T+[s*(W[0]/2+.005),.64,0],(.03,.10,.09),px,.008); caixa(m,T+[s*(W[0]/2+.012),.64,0],(.03,.06,.05),hx('4a2f22'),.004)
    inc=np.arctan2(.32,.40)
    for s in (-1,1):
        M=rot([1,0,0],s*inc); 
        for f in range(4):
            for k in range(6):
                l=.135; c=np.array([0,.80,0])+M@np.array([-.40+.16*k,.03+.012*(3-f)*0+.0,s*(.05+.115*f+.03)]); q=Malha(); a=np.linspace(0,np.pi,6); pr=np.stack([np.cos(a)*.079,np.sin(a)*.042,0*a],1)
                V=np.vstack([pr+[0,0,-s*l*.55],pr*[1.06,1.25,1]+[0,.012,s*l*.55]]);N=nz(np.vstack([np.stack([np.cos(a)*.5,np.sin(a)+.3,0*a],1)]*2)); co=hx('d4552c')*g.uniform(.86,1.10); I=[t for z in range(5) for t in ([z,z+1,z+7],[z,z+7,z+6])]
                q.add(V,N,None,np.clip(np.vstack([np.tile(co*.80,(6,1)),np.tile(co*1.08,(6,1))]),0,1),orienta(V,N,I)); V2=np.vstack([V[6:],[[0,.0,s*l*.55]]]); N2=np.tile([0,0,float(s)],(7,1)); q.add(V2,N2,None,co*.55,orienta(V2,N2,[[6,z,z+1] for z in range(5)])); m.une(q,M,T+c)
        caixa(m,T+[0,.80,0]+M@np.array([0,.005,s*.26]),(.96,.03,.50),hx('8a3a20'),.006,M)
    for k in range(6): q=Malha(); tubo(q,np.array([[-.09,0,0],[.09,0,0.]]),[.055,.062],10,hx('dd6234')*g.uniform(.92,1.06)); m.une(q,None,T+[-.40+.16*k,.835,0])
    caixa(m,T+[.24,.92,.10],(.13,.26,.13),px*.96,.012); caixa(m,T+[.24,1.055,.10],(.175,.05,.175),hx('cf5a32'),.012); caixa(m,T+[.24,1.085,.10],(.08,.012,.08),hx('4a2f22'),.002)
    # Janela e porta: uma de cada lado, para ler dos dois.
    for s in (-1,1):
        z=s*(W[2]/2); caixa(m,T+[-.17*s,.34,z],(.24,.26,.05),px,.012); caixa(m,T+[-.17*s,.34,z+s*.018],(.17,.19,.03),hx('5a3018'),.004); 
        for x in (-.042,.042):
            for y in (-.045,.045): caixa(m,T+[-.17*s+x,.34+y,z+s*.026],(.066,.074,.02),hx('f0c566'),.003)
        caixa(m,T+[.17*s,.29,z],(.25,.40,.05),px,.012); caixa(m,T+[.17*s,.27,z+s*.018],(.175,.35,.03),hx('1f6664'),.006)
        for x in (-.042,.042): caixa(m,T+[.17*s+x,.28,z+s*.03],(.062,.27,.012),hx('2a7f7c'),.004)
        caixa(m,T+[.17*s+.06,.26,z+s*.045],(.025,.025,.02),OURO,.006)
