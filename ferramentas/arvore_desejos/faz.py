import time;t0=time.time()
from arvore import *
import trimesh
from trimesh.ray.ray_pyembree import RayMeshIntersector
copa(); BRA=tronco(); base(); tigelas(); sol(); criancas(); comida(); moradia()
pt={}
pD,rD=BRA['D'];pE,rE=BRA['E'];pT,rT=BRA['T']
def ach(p,alvo): return int(np.argmin(np.abs(np.hypot(p[:,0],p[:,2])-alvo)+(np.arange(len(p))<20)*9))
pt['gancho_criancas']=bracadeira(pE,rE,ach(pE,6.35),1); pt['gancho_comida']=bracadeira(pE,rE,ach(pE,4.15),1)
pt['gancho_moradia']=bracadeira(pD,rD,ach(pD,5.75),1); pt['gancho_vago_1']=bracadeira(pT,rT,ach(pT,3.3),0); pt['gancho_vago_2']=bracadeira(pT,rT,ach(pT,4.8),0)
# O sol pende de onde a trança fecha em cima do vão.
A={k:P[k].arr() for k in P}
T=trimesh.Trimesh(A['tronco']['v'],A['tronco']['i'],process=False); y0=PISO+3.45; h=T.ray.intersects_location([[0,y0,0]],[[0,1,0]])[0]; topo=PISO+4.98; pt['gancho_sol']=np.array([0,topo+.02,0]); 
pt['centro_do_sol']=pt['gancho_sol']+[0,-1.10,0]
for k in range(6): pt[f'chama_{k+1}']=cil(30+60*k,4.42,PISO+.30)
LUG={'sol':'gancho_sol','desejo_criancas':'gancho_criancas','desejo_comida':'gancho_comida','desejo_moradia':'gancho_moradia'}
# ---- oclusão e brilho da noite cozidos na cor
fixos=['tronco','folhas','base','metal','tigelas','verde']; V=[];I=[];k=0
for n in fixos: V.append(A[n]['v']);I.append(A[n]['i']+k);k+=len(A[n]['v'])
RI=RayMeshIntersector(trimesh.Trimesh(np.vstack(V),np.vstack(I),process=False))
g=np.random.default_rng(1); q=np.arange(48)+.5; cz=1-q/48; fi=q*2.39996; H=np.stack([np.sqrt(1-cz**2)*np.cos(fi),np.sqrt(1-cz**2)*np.sin(fi),cz],1); PESO=1
FO=[(pt['centro_do_sol'],4.6,1.0)]+[(pt[f'chama_{j}']+[0,.32,0],1.05,.22) for j in range(1,7)]
def cozer(nome,desl=np.zeros(3)):
    a=A[nome]; v=a['v']+desl; n=a['n']; x=nz(np.cross(n,np.where(np.abs(n[:,1:2])<.9,[[0,1.,0]],[[1.,0,0]]))); y=np.cross(n,x); o=v+n*.035
    ao=np.zeros(len(v))
    for h in H: ao+=~RI.intersects_any(o,x*h[0]+y*h[1]+n*h[2])
    # Só o que está a menos de ~3 m escurece.
    ao/=len(H); br=np.zeros(len(v))
    for c,f,k in FO:
        d=c-v; L=np.linalg.norm(d,axis=1); d=d/L[:,None]; cosn=(n*d).sum(1); lam=np.clip(cosn*.8+.2,0,1) if not nome.startswith('folhas') else np.clip(np.abs(cosn)*.5+.4,0,1)
        lo,ri=RI.intersects_id(o,d,multiple_hits=False,return_locations=True)[1:3] if False else (None,None)
        loc,ir,_=RI.intersects_location(o,d,multiple_hits=False); vis=np.ones(len(v)); dist=np.linalg.norm(loc-o[ir],axis=1); vis[ir]=np.where(dist<L[ir]-.6,.06,1)
        br+=f*lam*vis/(L*L*.55+k)
    return ao,np.clip(1-np.exp(-br*.75),0,1)
meta={}
for n in P:
    if not P[n].k: continue
    a=A[n]; d=pt[LUG[n]] if n in LUG else np.zeros(3); ao,br=cozer(n,d)
    if n.startswith('desejo_'): br=np.maximum(br,.35 if n=='desejo_comida' else .12); br[np.abs(a['c']-hx('f0c566')).sum(1)<.06]=.95
    if n=='tronco_sombra': ao[:]=1
    if n=='sol': ao=.75+.25*ao; br=np.maximum(br,.95)
    if n in('flores','flores_festa','flores_longe'): ao=.6+.4*ao
    if n=='desejo_comida': ao=.55+.45*ao
    if n.startswith('folhas'): q=a['e'][:,3]>1.5; ao[q]=.55+.45*ao[q]   # miolo da copa: sem buraco preto entre as folhas
    ex=.75 if n.startswith('folhas') else .9
    a['c']=np.clip(a['c']*((.30+.70*np.clip(ao*1.12,0,1)**ex)[:,None]),0,1)
    
    if n.startswith('desejo_'): a['v']=a['v']*1.77
    b=np.concatenate([a['v'],a['n'],a['uv'],a['c'],br[:,None],a['e']],1).astype('<f4'); open(f'{SAI}/{n}.v','wb').write(b.tobytes()); open(f'{SAI}/{n}.i','wb').write(a['i'].astype('<i4').tobytes()); meta[n]=[len(b),len(a['i'])]
for n,h in (('criancas','gancho_criancas'),('comida','gancho_comida'),('moradia','gancho_moradia')): q=pt[h]; pt['icone_'+n]=np.array([q[0]*1.02,10.4,q[2]*1.02])
json.dump({'malhas':meta,'pontos':{k:list(map(float,v)) for k,v in pt.items()}},open(f'{SAI}/meta.json','w'),indent=1)
print({k:v[1] for k,v in meta.items()},'total',sum(v[1] for v in meta.values()),round(time.time()-t0,1),'s'); print({k:np.round(v,2).tolist() for k,v in pt.items()})
