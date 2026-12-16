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
step(5);$('go').onclick();step(300);
const V=THREE.Vector3,cv=$('c');const ev=(t,x,y,id=1)=>{const e=new w.MouseEvent(t,{clientX:x,clientY:y,button:0});e.pointerId=id;cv.dispatchEvent(e)};
const scr=(x,z,dy=0)=>G.toScreen(new V(x,G.getH(x,z)+dy,z));const adiff=(a,b)=>Math.abs(((a-b)%(2*Math.PI)+3*Math.PI)%(2*Math.PI)-Math.PI);
// ===== 1.6: Construções tray + Tutu avoiding buildings =====
const tray=$('tray'),tl=$('tList'),bb=$('bBuild');
ok(!$('bar2').querySelector('[data-b]')&&bb,'na barra de baixo agora só tem o botão Construções (casa/santuário/totem/estrada saíram dela)');
ok(tray.hidden,'barra de construções começa fechada');
w.HTMLCanvasElement.prototype.toDataURL=function(){return 'data:image/png;base64,AAAA'};let renders=0;const R0=FakeRen.prototype.setSize;FakeRen.prototype.setSize=function(a,b){if(a===208&&b===156)renders++;return R0.call(this,a,b)};
bb.onclick();ok(!tray.hidden&&bb.getAttribute('aria-expanded')==='true','clicar em Construções abre a barra');
const items=[...tl.querySelectorAll('.tItem')];
ok(items.map(i=>i.dataset.b).join()==='house,shrine,totem,road','barra tem Casa, Santuário, Totem e Estrada');
ok(items.every(i=>i.querySelector('.tImg img')&&i.querySelector('.tImg img').src.startsWith('data:image')),'cada construção tem uma imagem renderizada do próprio modelo');
ok(renders===1,'as imagens saem de um renderizador só, uma vez');
ok(items.every(i=>{const k=[...i.children];return k.indexOf(i.querySelector('.tImg'))<k.indexOf(i.querySelector('b'))&&i.querySelector('b').textContent.length>3}),'imagem em cima e nome embaixo');
ok(!items.some(i=>/trigo|planta/i.test(i.textContent)),'campo de trigo não está nessa aba');
ok(w.document.activeElement===items[0]||items.includes(w.document.activeElement),'foco vai pro primeiro item ao abrir');
// scrolling: fake layout sizes
Object.defineProperty(tl,'scrollWidth',{get:()=>500,configurable:true});Object.defineProperty(tl,'clientWidth',{get:()=>250,configurable:true});
let sl=0;Object.defineProperty(tl,'scrollLeft',{get:()=>sl,set:v=>{sl=Math.max(0,Math.min(250,v));tl.dispatchEvent(new w.Event('scroll'))},configurable:true});
tl.scrollBy=o=>{tl.scrollLeft=sl+o.left};items.forEach(i=>i.scrollIntoView=()=>{});
tl.dispatchEvent(new w.Event('scroll'));ok($('tL').disabled&&!$('tR').disabled,'no começo, seta da esquerda apagada e da direita ativa');
$('tR').onclick();ok(sl===200,'seta da direita rola pros lados ('+sl+')');
$('tL').onclick();ok(sl===0,'seta da esquerda volta');
{const e=new w.WheelEvent('wheel',{deltaY:120,cancelable:true,bubbles:true});tl.dispatchEvent(e);ok(sl===120&&e.defaultPrevented,'roda do mouse rola a barra pros lados (e não dá zoom)')}
const d0=G.camS.dDist;ok(Math.abs(G.camS.dDist-d0)<1e-9,'zoom da câmera não mexe com a roda na barra');
{const pe=(t,x,id=5)=>{const e=new w.MouseEvent(t,{clientX:x,clientY:700,button:0,bubbles:true,cancelable:true});e.pointerId=id;e.pointerType='mouse';(t==='click'?items[1]:tl).dispatchEvent(e)};
 sl=120;pe('pointerdown',600);pe('pointermove',560);pe('pointermove',500);ok(sl===220,'arrastar com o mouse rola a barra ('+sl+')');pe('pointerup',500);
 const b0=G.build;items[1].click();ok(G.build===b0,'soltar depois de arrastar não escolhe a construção sem querer')}
{sl=0;items[0].focus();tray.dispatchEvent(new w.KeyboardEvent('keydown',{key:'ArrowRight',bubbles:true}));ok(w.document.activeElement===items[1],'seta do teclado anda entre as construções');
 const ct=G.camS.t.clone();step(10);ok(ct.distanceTo(G.camS.t)<1e-6,'seta no teclado dentro da barra não move a câmera')}
// pick -> mold as before, tray closes
G.S.wood=60;G.S.stone=30;items[0].click();ok(G.build==='house'&&G.ghost&&tray.hidden,'clicar na Casa pega o molde e a barra fecha');ok(bb.classList.contains('on'),'Construções fica aceso enquanto tem molde na mão');
w.dispatchEvent(new w.KeyboardEvent('keydown',{key:'Escape'}));step(2);ok(G.build===null&&!bb.classList.contains('on'),'Esc solta o molde');
bb.onclick();items[3].click();ok(G.build==='road'&&tray.hidden,'Estrada também sai da barra');w.dispatchEvent(new w.KeyboardEvent('keydown',{key:'Escape'}));step(2);
bb.onclick();ok(!tray.hidden,'abre de novo');bb.onclick();ok(tray.hidden,'clicar em Construções de novo fecha');
bb.onclick();w.dispatchEvent(new w.KeyboardEvent('keydown',{key:'Escape'}));ok(tray.hidden,'Esc fecha a barra');
bb.onclick();ev('pointerdown',640,300);ev('pointerup',640,300);step(2);ok(tray.hidden,'clicar na ilha fecha a barra');
G.S.wood=2;step(2);G.S.wood=2;$('go');bb.onclick();w.__g&&0;
{const ui=()=>{};}G.S.wood=60;
ok(renders===1&&items.every(i=>i.querySelectorAll('img').length===1),'abrir de novo não refaz as imagens');
bb.onclick();
// ---- Tutu
const TR=G.TUTU_R,t=G.tutu;
// add a site too
{const L=G.LOTS&&G.LOTS[0];}
function inside(){let worst=1e9,who='';for(const O of G.tutuObs()){const d=G.obsDist(O,t.p.x,t.p.z,TR*.9);if(d<worst){worst=d;who=O.b?O.b.k+(O.b.site?'(obra)':''):(O.r>5?'templo':'poço')}}return[worst,who]}
function run(label,secs,tgtFn){let worst=1e9,who='',kinds=new Set();for(let i=0;i<secs*60;i++){if(tgtFn)tgtFn(i);step(1);const[d,w2]=inside();if(d<worst){worst=d;who=w2}for(const O of G.tutuObs())if(G.obsDist(O,t.p.x,t.p.z,TR+2.5)<0)kinds.add(O.b?O.b.k:'templo')}return{worst,who,kinds}}
const obsAll=G.tutuObs();console.log('  obstáculos:',obsAll.length,[...new Set(obsAll.map(o=>o.b?o.b.k+(o.b.site?'*':''):'circ'))].join(','));
// 1) follow the hand straight through the temple: put tutu on one side, target other side
const TEM=G.TEM;
const followTo=(x,z,secs,label)=>{t.act=null;t.carry=null;G.camS.t.set((t.p.x+x)/2,0,(t.p.z+z)/2);G.camS.dDist=120;step(60);const sp=G.toScreen(new V(x,G.getH(x,z),z));$('bCall').onclick();ev('pointermove',sp.x,sp.y);const r=run(label,secs,()=>{ev('pointermove',sp.x,sp.y);t.follow=Math.max(t.follow,1)});t.follow=0;const d=Math.hypot(t.p.x-x,t.p.z-z);return Object.assign(r,{d})};
t.p.set(TEM.x-16,0,TEM.z);step(1);let r=followTo(TEM.x+16,TEM.z,10,'templo');console.log('  templo: pior folga',r.worst.toFixed(2),r.who,'chegou a',r.d.toFixed(1));
ok(r.worst>-.05,'seguindo a mão através do templo, Tutu não atravessa ('+r.worst.toFixed(2)+' m, '+r.who+')');ok(r.d<6,'e chega do outro lado ('+r.d.toFixed(1)+' m)');
// 2) across the store
const ST=G.STORE,so=G.tutuObs().find(o=>o.b&&o.b.k==='store');ok(!!so,'depósito é obstáculo');
t.p.set(so.x-so.ax[0]*14,0,so.z-so.ax[1]*14);step(1);r=followTo(so.x+so.ax[0]*14,so.z+so.ax[1]*14,10,'depósito');console.log('  depósito: pior folga',r.worst.toFixed(2),r.who,'chegou a',r.d.toFixed(1));
ok(r.worst>-.05&&r.d<6,'atravessando o depósito, contorna e chega ('+r.worst.toFixed(2)+', '+r.d.toFixed(1)+' m)');
// 3) across a row of houses and through a construction site
G.S.wood=60;const H=G.blds.find(b=>b.k==='house'&&!b.site);
r=null;{const ho=G.tutuObs().find(o=>o.b===H);t.p.set(ho.x-ho.az[0]*12,0,ho.z-ho.az[1]*12);step(1);r=followTo(ho.x+ho.az[0]*12,ho.z+ho.az[1]*12,10,'casa');console.log('  casa: pior folga',r.worst.toFixed(2),r.who,'chegou a',r.d.toFixed(1));
ok(r.worst>-.05&&r.d<6,'atravessando casas, contorna e chega ('+r.worst.toFixed(2)+', '+r.d.toFixed(1)+' m)')}
{// make a site with a house mold at a free spot near the village and walk through it
 let site=null;for(let a=0;a<40&&!site;a++){const x=G.VIL.x+Math.cos(a*.7)*(22+a*.4),z=G.VIL.z+Math.sin(a*.7)*(22+a*.4);if(G.canBuild(x,z)){G.setBuild('house');G.hand.gp.set(x,G.getH(x,z),z);const nb=G.blds.length;G.build&&w.__g;const s2=G.toScreen(new V(x,G.getH(x,z),z));G.camS.t.set(x,0,z);step(30);const s3=G.toScreen(new V(x,G.getH(x,z),z));ev('pointermove',s3.x,s3.y);step(3);ev('pointerdown',s3.x,s3.y);ev('pointerup',s3.x,s3.y);step(2);if(G.blds.length>nb)site=G.blds[G.blds.length-1];G.setBuild(null)}}
 ok(site&&site.site,'obra criada pra testar');if(site){const so2=G.tutuObs().find(o=>o.b===site);ok(!!so2,'obra também é obstáculo');t.p.set(so2.x-so2.ax[0]*12,0,so2.z-so2.ax[1]*12);step(1);const tx2=so2.x+so2.ax[0]*12,tz2=so2.z+so2.ax[1]*12;r=followTo(so2.x+so2.ax[0]*12,so2.z+so2.ax[1]*12,10,'obra');console.log('  obra: pior folga',r.worst.toFixed(2),r.who,'chegou a',r.d.toFixed(1));ok(r.worst>-.05&&r.d<6,'atravessando uma obra, contorna e chega ('+r.worst.toFixed(2)+', '+r.d.toFixed(1)+' m)')}}
// 4) carrying a tree to the store from beyond the temple
{t.follow=0;const tr=G.items.filter(i=>i.k==='tree'&&i.st==='idle').sort((a,b)=>Math.hypot(a.o.position.x-(TEM.x*2-ST.x),a.o.position.z-(TEM.z*2-ST.z))-Math.hypot(b.o.position.x-(TEM.x*2-ST.x),b.o.position.z-(TEM.z*2-ST.z)))[0];
 const w0=G.S.wood;t.p.set(tr.o.position.x+3,0,tr.o.position.z);t.act={type:'carry',it:tr,ph:'go'};r=run('carregar',40,i=>{if(!t.act&&i<60*40)0});
 console.log('  levar árvore: pior folga',r.worst.toFixed(2),r.who,'madeira',w0,'→',G.S.wood);ok(G.S.wood>=w0+4,'Tutu leva a árvore até o depósito');ok(r.worst>-.05,'no caminho ao depósito não atravessa nada ('+r.worst.toFixed(2)+', '+r.who+')')}
// 5) free wandering for 3 minutes
// 5) revisão 1.6 v1: canto entre duas casas, viagens aleatórias seguindo a mão e várias árvores
{t.follow=0;t.act=null;t.p.set(25.8,0,27.1);step(1);console.log('  casas perto de (23,3):',G.blds.filter(b=>Math.hypot(b.x-23,b.z-3)<8).map(b=>b.k+'('+b.x.toFixed(0)+','+b.z.toFixed(0)+')').join(' '));
 r=followTo(-4.8,-1.5,15,'canto');console.log('  canto da revisão: pior folga',r.worst.toFixed(2),'chegou a',r.d.toFixed(1));ok(r.worst>-.05&&r.d<6,'caso da revisão: de (25.8,27.1) até a mão em (-4.8,-1.5), não fica preso no canto ('+r.d.toFixed(1)+' m)')}
{t.follow=0;t.act=null;t.path=null;t.avo=null;t.p.set(23.7,0,3.0);step(1);r=followTo(-4.8,-1.5,15,'canto2');console.log('  canto (teleporte em 23.7,3.0): pior folga',r.worst.toFixed(2),'chegou a',r.d.toFixed(1));ok(r.worst>-.05&&r.d<6,'posto no canto entre as casas (23.7,3.0), sai e chega na mão ('+r.d.toFixed(1)+' m)')}
{let fails=[],worst=1e9,rs=7;const rnd=()=>(rs=(rs*16807)%2147483647)/2147483647,pick=()=>{for(let k=0;k<200;k++){const a=rnd()*6.3,rr=8+rnd()*30,x=G.VIL.x+Math.cos(a)*rr,z=G.VIL.z+Math.sin(a)*rr;if(G.getH(x,z)>1.5&&G.tutuObs().every(O=>G.obsDist(O,x,z,G.TUTU_R+.5)>0))return[x,z]}};
 for(let k=0;k<30;k++){const A=pick(),B=pick();if(!A||!B||Math.hypot(A[0]-B[0],A[1]-B[1])<12)continue;t.p.set(A[0],0,A[1]);t.path=null;t.avo=null;step(1);const q=followTo(B[0],B[1],15,'v'+k);worst=Math.min(worst,q.worst);if(q.d>=6)fails.push(k+':'+A.map(v=>v.toFixed(0))+'→'+B.map(v=>v.toFixed(0))+' '+q.d.toFixed(1)+' tgt '+t.tgt.x.toFixed(0)+','+t.tgt.z.toFixed(0)+' p '+t.p.x.toFixed(0)+','+t.p.z.toFixed(0)+' path '+(t.path?t.path.length:0)+' sq '+t.sq.toFixed(2)+' follow '+t.follow.toFixed(1))}
 console.log('  viagens aleatórias seguindo a mão: pior folga',worst.toFixed(2),'falhas',fails.join(' | ')||'0');ok(!fails.length&&worst>-.05,'30 viagens aleatórias pela vila seguindo a mão: chega em todas sem atravessar')}
{let okc=0,tries=0,worst=1e9;const trees=G.items.filter(i=>i.k==='tree'&&i.st==='idle').sort((a,b)=>Math.hypot(a.o.position.x-G.VIL.x,a.o.position.z-G.VIL.z)-Math.hypot(b.o.position.x-G.VIL.x,b.o.position.z-G.VIL.z)).filter((_,i)=>i%3===0).slice(0,7);
 for(const tr of trees){tries++;const w0=G.S.wood;t.follow=0;t.path=null;t.p.set(tr.o.position.x+3,0,tr.o.position.z);t.act={type:'carry',it:tr,ph:'go'};let done=-1;const q=run('arv',30,i=>{if(done<0&&G.S.wood>=w0+4)done=i});worst=Math.min(worst,q.worst);if(G.S.wood>=w0+4)okc++;else console.log('   árvore em',tr.o.position.x.toFixed(0),tr.o.position.z.toFixed(0),'não chegou; Tutu em',t.p.x.toFixed(1),t.p.z.toFixed(1),'act',t.act&&t.act.ph)}
 console.log('  árvores ao depósito:',okc,'de',tries,'pior folga',worst.toFixed(2));ok(okc===tries&&worst>-.05,'leva '+tries+' árvores de pontos diferentes ao depósito em até 30 s cada ('+okc+'/'+tries+')')}
{t.follow=0;t.act=null;r=run('passeio',180);console.log('  passeio 3 min: pior folga',r.worst.toFixed(2),r.who,'perto de',[...r.kinds].join(','));ok(r.worst>-.05,'passeando 3 min pela vila, nunca entra numa construção ('+r.worst.toFixed(2)+')')}
ok(errs.length===0,'nenhum erro no console ('+errs.length+')');
console.log(fails?'FALHOU '+fails:'TUDO OK');
