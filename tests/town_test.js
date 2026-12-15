const fs=require('fs'),{JSDOM}=require('jsdom');
const html=fs.readFileSync(process.argv[2],'utf8').replace(/<script[\s\S]*?<\/script>/g,'');
const dom=new JSDOM(html,{pretendToBeVisual:true});const w=dom.window;
const THREE=require('three');
class FakeRen{constructor(){this.shadowMap={};this.domElement=w.document.createElement('canvas')}setPixelRatio(){}setSize(){}render(s,c){s.updateMatrixWorld();}}
const T=Object.assign({},THREE,{WebGLRenderer:FakeRen});
w.HTMLCanvasElement.prototype.getContext=function(){return new Proxy({},{get:(t,k)=>(k==='createRadialGradient'||k==='createLinearGradient')?()=>({addColorStop(){}}):(typeof k==='string'&&/^(fill|begin|move|bezier|line|close|arc|stroke|quadratic|save|restore|translate|rotate|scale|ellipse)/.test(k)?()=>{}:t[k]),set:(t,k,v)=>(t[k]=v,true)})};
w.HTMLCanvasElement.prototype.setPointerCapture=()=>{};
w.matchMedia=q=>({matches:/hover:hover/.test(q)});
let rafs=[];w.requestAnimationFrame=f=>rafs.push(f);
let NOW=0;const perf={now:()=>NOW};
const g=globalThis;
Object.assign(g,{window:w,document:w.document,innerWidth:1280,innerHeight:800,devicePixelRatio:1,matchMedia:w.matchMedia,requestAnimationFrame:w.requestAnimationFrame,addEventListener:w.addEventListener.bind(w),getComputedStyle:w.getComputedStyle});
Object.defineProperty(g,'performance',{value:perf,configurable:true,writable:true});
w.THREE=T;g.THREE=T;
const js=fs.readFileSync(process.argv[3],'utf8');
const errs=[];w.console.error=(...a)=>errs.push(a.join(' '));
new Function(js)();
const step=(n,dt=16)=>{for(let i=0;i<n;i++){NOW+=dt;const fs=rafs;rafs=[];fs.forEach(f=>f(NOW))}};
const $=id=>w.document.getElementById(id);
const G=w.__g;let fails=0;const ok=(c,m)=>{console.log((c?'PASS ':'FAIL ')+m);if(!c)fails++};
// villagers at t=0
const v0=G.items.filter(i=>i.k==='vill').map(i=>({x:i.o.position.x,z:i.o.position.z}));
step(5);$('go').onclick();step(2);
// footprints from real geometry (local box rotated by ry)
const fp=G.blds.map(b=>{const g=b.o.geometry;g.computeBoundingBox();const bb=g.boundingBox,cx=(bb.min.x+bb.max.x)/2,cz=(bb.min.z+bb.max.z)/2,c=Math.cos(b.ry),s=Math.sin(b.ry);
 // three.js rotation.y: x'=x c + z s, z'=-x s + z c
 return{b,k:b.k,cx:b.x+cx*c+cz*s,cz:b.z-cx*s+cz*c,hx:(bb.max.x-bb.min.x)/2,hz:(bb.max.z-bb.min.z)/2,ax:[c,-s],az:[s,c]}});
fp.push({k:'temple',cx:G.TEM.x,cz:G.TEM.z,hx:7,hz:7,ax:[1,0],az:[0,1],circle:7});
const corners=f=>{const r=[];for(const[a,b]of[[1,1],[1,-1],[-1,-1],[-1,1]])r.push([f.cx+f.ax[0]*a*f.hx+f.az[0]*b*f.hz,f.cz+f.ax[1]*a*f.hx+f.az[1]*b*f.hz]);return r};
function overlap(A,B){const axes=[A.ax,A.az,B.ax,B.az];for(const ax of axes){const pa=corners(A).map(p=>p[0]*ax[0]+p[1]*ax[1]),pb=corners(B).map(p=>p[0]*ax[0]+p[1]*ax[1]);if(Math.max(...pa)<Math.min(...pb)||Math.max(...pb)<Math.min(...pa))return false}return true}
const inside=(f,x,z)=>{const dx=x-f.cx,dz=z-f.cz;if(f.circle)return Math.hypot(dx,dz)<f.circle;return Math.abs(dx*f.ax[0]+dz*f.ax[1])<f.hx&&Math.abs(dx*f.az[0]+dz*f.az[1])<f.hz};
fs.writeFileSync('/tmp/plan.json',JSON.stringify({fp:fp.map(f=>({k:f.k,c:corners(f),circle:f.circle,cx:f.cx,cz:f.cz,ry:f.b?f.b.ry:0})),roads:G.ROADS.map(r=>({a:r.a,b:r.b,w:r.w,k:r.k})),plaza:[[G.PLAZA.u0,G.PLAZA.v0],[G.PLAZA.u1,G.PLAZA.v0],[G.PLAZA.u1,G.PLAZA.v1],[G.PLAZA.u0,G.PLAZA.v1]].map(([u,v])=>G.tw(u,v)),lots:G.LOTS.map(l=>({x:l.x,z:l.z,used:l.used})),trees:G.items.filter(i=>i.k==='tree').map(t=>[t.o.position.x,t.o.position.z]),vills:v0,cam:[G.camS.t.x,G.camS.t.z]}));
console.log('blds',G.blds.map(b=>b.k).join(','));
console.log('footprints',fp.map(f=>f.k+' '+(2*f.hx).toFixed(1)+'x'+(2*f.hz).toFixed(1)).join(' | '));
const houses=G.blds.filter(b=>b.k==='house');
ok(houses.length===7,'7 casas no começo ('+houses.length+')');
// 1. streets
const main=G.ROADS.filter(r=>r.k==='rua'),cross=G.ROADS.filter(r=>r.k==='terra'),trails=G.ROADS.filter(r=>r.k==='trilha');
ok(main.length>=1&&cross.length>=2,'rua principal + transversais ('+main.length+' principal, '+cross.length+' de terra, '+trails.length+' trilhas)');
ok(G.ROADS.every(r=>r.o&&r.o.geometry.attributes.position.count>0&&r.o.parent),'toda rua tem malha desenhada no chão');
{let maxGap=0,minGap=9;for(const r of G.ROADS){const pos=r.o.geometry.attributes.position;for(let i=0;i<pos.count;i++){const gp=pos.getY(i)-G.getH(pos.getX(i),pos.getZ(i));maxGap=Math.max(maxGap,gp);minGap=Math.min(minGap,gp)}}ok(minGap>0&&maxGap<.2,'ruas coladas no chão (altura acima do terreno '+minGap.toFixed(2)+'..'+maxGap.toFixed(2)+')')}
// 2. houses face the street and are aligned
const streetOf=(x,z)=>{let best=null,bd=1e9;for(const r of G.ROADS){if(r.k==='trilha')continue;const dx=r.b.x-r.a.x,dz=r.b.z-r.a.z,t=Math.max(0,Math.min(1,((x-r.a.x)*dx+(z-r.a.z)*dz)/(dx*dx+dz*dz))),px=r.a.x+dx*t,pz=r.a.z+dz*t,d=Math.hypot(x-px,z-pz);if(d-r.w/2<bd){bd=d-r.w/2;best={r,px,pz,d,t}}}return best};
for(const h of houses){const st=streetOf(h.x,h.z),want=Math.atan2(st.px-h.x,st.pz-h.z);let da=Math.abs(((h.ry-want)%(2*Math.PI)+3*Math.PI)%(2*Math.PI)-Math.PI)*57.3;const front=st.d-st.r.w/2-1.6;
 ok(da<2&&front>0&&front<3.5,`casa em u=${G.tl(h.x,h.z).u.toFixed(1)} v=${G.tl(h.x,h.z).v.toFixed(1)}: porta virada pra rua ${st.r.k} (desvio ${da.toFixed(1)}°), frente a ${front.toFixed(1)} m da beira da rua`)}
{const byStreet={};for(const h of houses){const st=streetOf(h.x,h.z);(byStreet[G.ROADS.indexOf(st.r)]=byStreet[G.ROADS.indexOf(st.r)]||[]).push(st.d.toFixed(2))}ok(Object.values(byStreet).every(a=>new Set(a).size===1),'casas alinhadas: mesma distância do eixo da rua em cada rua '+JSON.stringify(byStreet))}
// 3. nothing overlaps; nothing on a street
let ov=[];for(let i=0;i<fp.length;i++)for(let j=i+1;j<fp.length;j++)if(overlap(fp[i],fp[j]))ov.push(fp[i].k+'×'+fp[j].k);
ok(ov.length===0,'nenhuma construção sobreposta '+(ov.join(' ')||''));
{let on=[];for(const f of fp){if(f.k==='temple'||f.k==='well')continue;for(let a=-1;a<=1;a+=.25)for(let b=-1;b<=1;b+=.25){const x=f.cx+f.ax[0]*a*f.hx+f.az[0]*b*f.hz,z=f.cz+f.ax[1]*a*f.hx+f.az[1]*b*f.hz;if(G.roadEdge(x,z)<0){on.push(f.k);a=b=9}}}ok(on.length===0,'nenhuma construção em cima de rua '+on.join(','))}
// fields vs buildings: the crop rows are scenery, sample them
// 4. square
const P=G.PLAZA,inP=(x,z,m=0)=>{const q=G.tl(x,z);return q.u>P.u0+m&&q.u<P.u1-m&&q.v>P.v0+m&&q.v<P.v1-m};
const st=fp.find(f=>f.k==='store');ok(corners(st).every(([x,z])=>inP(x,z)),'depósito inteiro dentro da praça');
{const q=G.tl(G.TEM.x,G.TEM.z);ok(q.u-7>P.u0&&q.u+7<P.u1&&q.v-7>P.v0&&q.v+7<P.v1,'templo inteiro dentro da praça (u '+q.u.toFixed(1)+', v '+q.v.toFixed(1)+')')}
ok(Math.abs(G.getH(G.TEM.x,G.TEM.z)-G.getH(G.STORE.x,G.STORE.z))<.05,'templo e depósito no mesmo nível da praça');
// 5. scenery not on streets / inside buildings
{const trees=G.items.filter(i=>i.k==='tree'),rocks=G.items.filter(i=>i.k==='rock');let tr=0,tb=0,rr=0;for(const t of trees){const p=t.o.position;if(G.roadEdge(p.x,p.z)<.6)tr++;if(fp.some(f=>inside(f,p.x,p.z)))tb++}for(const r of rocks){const p=r.o.position;if(G.roadEdge(p.x,p.z)<.6||fp.some(f=>inside(f,p.x,p.z)))rr++}
 ok(tr===0&&tb===0&&rr===0,`árvores/pedras fora das ruas e casas (árvores em rua ${tr}, dentro de construção ${tb}, pedras ${rr}); total árvores ${trees.length}, pedras ${rocks.length}`)}
{let bad=0;for(const p of v0)if(fp.some(f=>inside(f,p.x,p.z)))bad++;ok(bad===0,'aldeões nascem fora das construções ('+v0.length+')')}
// 6. plateau
{const gh=G.getH,ring=(r)=>{let a=0;for(let i=0;i<32;i++){const t=i/32*6.283;a+=gh(G.VIL.x+Math.cos(t)*r,G.VIL.z+Math.sin(t)*r)}return a/32};console.log('vila h',gh(G.VIL.x,G.VIL.z).toFixed(1),'VH',G.VH.toFixed(1),'anel 75',ring(75).toFixed(1),'anel 90',ring(90).toFixed(1));ok(G.VH>ring(75)&&G.VH>ring(90),'vila num platô acima do terreno em volta')}
// 7. building rules
{const m=main[0],mx=(m.a.x+m.b.x)/2+ (m.b.x-m.a.x)*.3,mz=(m.a.z+m.b.z)/2+(m.b.z-m.a.z)*.3;ok(!G.canBuild(mx,mz),'não deixa construir em cima da rua');ok(!G.canBuild(G.VIL.x+1,G.VIL.z+1),'não deixa construir na praça');
 const free=G.LOTS.filter(l=>!l.used&&G.canBuild(l.x,l.z));ok(free.length>10,'lotes vazios construíveis: '+free.length+' de '+G.LOTS.filter(l=>!l.used).length);
 let worst=0;for(const l of free){const d=Math.abs(((G.face(l.x,l.z)-l.ry)%(2*Math.PI)+3*Math.PI)%(2*Math.PI)-Math.PI)*57.3;worst=Math.max(worst,d)}ok(worst<1,'casa nova num lote vazio também fica de frente pra rua (pior desvio '+worst.toFixed(2)+'°)')}
// 8. replant only when released still
step(300);
{const cv=$('c');const ev=(t,x,y)=>{const e=new w.MouseEvent(t,{clientX:x,clientY:y,button:0});e.pointerId=1;cv.dispatchEvent(e)};
 const cands=G.items.filter(i=>i.k==='tree'&&i.st==='idle').map(t=>({t,s:G.toScreen(t.o.position.clone().setY(t.o.position.y+2))})).filter(o=>o.s.x>200&&o.s.x<1000&&o.s.y>150&&o.s.y<650);
 let tr,s;for(const c of cands){ev('pointermove',c.s.x+14,c.s.y+8);step(30);if(G.hover===c.t){tr=c.t;s=c.s;break}}console.log('picked tree hover ok',!!tr,'cands',cands.length);ev('pointerdown',s.x+14,s.y+8);step(20);const held=G.hand.held===tr;ev('pointerup',s.x+14,s.y+8);step(120);
 ok(held&&tr.st==='idle'&&Math.abs(tr.o.rotation.z)<.01,'árvore solta parada replanta em pé ('+tr.st+')');
 {const s1=G.toScreen(tr.o.position.clone().setY(tr.o.position.y+2));s.x=s1.x;s.y=s1.y}ev('pointermove',s.x+14,s.y+8);step(30);ev('pointerdown',s.x+14,s.y+8);step(10);console.log('regrab held',G.hand.held===tr,'hover',G.hover===tr);for(let i=0;i<8;i++){ev('pointermove',s.x+14+i*40,s.y+8);step(1)}ev('pointerup',s.x+14+320,s.y+8);step(240);
 const p=tr.o.position,landH=G.getH(p.x,p.z);ok(tr.st==='fallen'&&Math.abs(Math.abs(tr.o.rotation.z)-Math.PI/2)<.01,'árvore arremessada fica deitada ('+tr.st+', chão '+landH.toFixed(1)+')');
 if(landH>0){G.camS.t.set(p.x,0,p.z);step(120);const s2=G.toScreen(p.clone().setY(p.y+.5));ev('pointermove',s2.x,s2.y);step(40);ev('pointerdown',s2.x,s2.y);step(40);const h2=G.hand.held===tr;console.log('before drop',tr.o.position.x.toFixed(1),tr.o.position.z.toFixed(1),'gp',G.hand.gp.x.toFixed(1),G.hand.gp.z.toFixed(1),'h',G.getH(G.hand.gp.x,G.hand.gp.z).toFixed(1),'s2',s2.x|0,s2.y|0,s2.ok);ev('pointerup',s2.x,s2.y);step(3);console.log('after up',tr.st,tr.o.position.toArray().map(v=>v.toFixed(1)));step(197);ok(h2&&(tr.st==='idle'||tr.st==='sink'),'deitada, pega e solta parada: '+tr.st+' rotz '+tr.o.rotation.z.toFixed(2))}}

// 9. growth: build houses on empty lots through the real build button, then Aldeia -> Vila -> Cidade
{const cv=$('c');const ev=(t,x,y)=>{const e=new w.MouseEvent(t,{clientX:x,clientY:y,button:0});e.pointerId=1;cv.dispatchEvent(e)};
 let built=0;const before=G.blds.filter(b=>b.k==='house').length;
 for(const l of G.LOTS.filter(l=>!l.used)){if(built>=8)break;G.S.wood=50;G.camS.t.set(l.x,0,l.z);step(90);$('bHouse').onclick();const sc=G.toScreen(new THREE.Vector3(l.x,G.getH(l.x,l.z),l.z));ev('pointermove',sc.x,sc.y);step(2);ev('pointerdown',sc.x,sc.y);ev('pointerup',sc.x,sc.y);step(3);
  const nb=G.blds.filter(b=>b.k==='house').length;if(nb>before+built){built++;const b=G.blds[G.blds.length-1];const da=Math.abs(((b.ry-l.ry)%(2*Math.PI)+3*Math.PI)%(2*Math.PI)-Math.PI)*57.3;if(da>3||Math.hypot(b.x-l.x,b.z-l.z)>1.5)console.log('  casa construída fora do lote/rotação',da.toFixed(1),Math.hypot(b.x-l.x,b.z-l.z).toFixed(1))}else{$('bHouse').onclick&&G.S&&0}}
 ok(built>=6,'construiu casas novas pelos botões: '+built);
 G.camS.t.set(G.VIL.x,0,G.VIL.z);
 let lv=[];for(let i=0;i<60*60*12&&$('win').classList.contains('off');i++){step(1);const t=$('lvT').textContent;if(!lv.length||lv[lv.length-1].split(' ')[0]!==t.split(' ')[0])lv.push(t)}
 console.log('níveis',lv.join(' -> '));ok(/Cidade/.test($('lvT').textContent),'chegou na Cidade (aldeões '+G.S.vills+')')}
step(60*30);
ok(errs.length===0,'sem erros no console '+errs.slice(0,3).join(' | '));
setTimeout(()=>{ok(!$('win').classList.contains('off'),'tela de vitória aparece: '+$('winT').textContent);console.log(fails?`${fails} FALHA(S)`:'TUDO OK');process.exit(0)},3200);
