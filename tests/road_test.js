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
const V=THREE.Vector3,cv=$('c');const ev=(t,x,y)=>{const e=new w.MouseEvent(t,{clientX:x,clientY:y,button:0});e.pointerId=1;cv.dispatchEvent(e)};
const scr=(x,z)=>G.toScreen(new V(x,G.getH(x,z),z));
// 1 menu button
const bR=$('bRoad');ok(bR&&bR.dataset.b==='road'&&/Estrada/.test(bR.textContent),'botão Estrada no menu de construir: '+(bR&&bR.textContent));
// pick a spot: from cross street u=30 going +u (east) out of town at v=12 -> u=52
const n0=G.ROADS.length;G.S.wood=40;
const A=G.tw(30,-22),B=G.tw(52,-22);
G.camS.t.set((A.x+B.x)/2,0,(A.z+B.z)/2);G.camS.dDist=90;step(120);
bR.onclick();step(2);ok(G.build==='road','modo estrada ligado');
let sa=scr(A.x,A.z),sb=scr(B.x,B.z);console.log('screen',sa.x|0,sa.y|0,sb.x|0,sb.y|0);
const pl=G.planRoad(G.snapEnd(A),G.snapEnd(B));console.log('plan',pl.ok,pl.why,'L',pl.L.toFixed(1),'cost',pl.cost);
ev('pointermove',sa.x,sa.y);step(2);ev('pointerdown',sa.x,sa.y);step(2);
ok(!!G.roadA&&G.roadA.j&&G.roadA.j!=='praca','início grudou numa rua existente');
for(let i=1;i<=10;i++){ev('pointermove',sa.x+(sb.x-sa.x)*i/10,sa.y+(sb.y-sa.y)*i/10);step(2)}
ok(!!G.roadPrev,'prévia do trecho aparece durante o arraste');
const w0=G.S.wood;ev('pointerup',sb.x,sb.y);step(5);
const nr=G.ROADS.length;ok(nr===n0+1,'arrastar criou um trecho novo: '+n0+'→'+nr);
const r=G.ROADS[nr-1];
if(r){const L=Math.hypot(r.b.x-r.a.x,r.b.z-r.a.z);ok(L>15&&L<30,'comprimento do trecho '+L.toFixed(1));
 ok(G.S.wood===w0-Math.ceil(L/5),'custo cobrado '+(w0-G.S.wood)+' madeira');
 ok(r.o&&r.o.parent&&r.o.children.length===2,'malha da estrada na cena, com pontas arredondadas');
 ok(r.site&&G.items.some(i=>i.job===r),'estrada vira obra e aldeões são chamados: '+G.items.filter(i=>i.job===r).length);
 {let k=0;while(r.site&&k<4000){step(5);k++}ok(!r.site,'aldeões terminaram a estrada em '+(k*5*16/1000).toFixed(0)+' s de jogo');ok(!G.items.some(i=>i.job===r),'aldeões liberados depois da obra')}
 // 3 connection: start point on centerline of an existing road
 const others=G.ROADS.slice(0,n0);const dmin=Math.min(...others.map(o=>{const dx=o.b.x-o.a.x,dz=o.b.z-o.a.z,t=Math.max(0,Math.min(1,((r.a.x-o.a.x)*dx+(r.a.z-o.a.z)*dz)/(dx*dx+dz*dz)));return Math.hypot(r.a.x-o.a.x-dx*t,r.a.z-o.a.z-dz*t)}));
 ok(dmin<.05,'ponta da estrada nova fica no eixo da rua existente ('+dmin.toFixed(3)+')');
 // second segment chained from the new road's end
 let p2=null;const s0=G.snapEnd({x:r.b.x+.5,z:r.b.z+.3});for(let a=0;a<6.28;a+=.2){const C={x:r.b.x+Math.cos(a)*18,z:r.b.z+Math.sin(a)*18};const q=G.planRoad(s0,G.snapEnd(C));if(q.ok){p2=q;break}if(!p2||!p2.ok)p2=q}console.log('p2',p2.ok,p2.why);ok(p2.ok&&p2.a.j===r,'trecho seguinte gruda na estrada nova: '+(p2.ok||p2.why));
 const m2=G.makeRoad(p2.a,p2.b);ok(m2.ok,'segundo trecho construído');
 ok(m2.road&&Math.abs(m2.road.a.x-r.b.x)<.01&&Math.abs(m2.road.a.z-r.b.z)<.01,'segundo trecho começa exatamente no fim do primeiro');
 ok(m2.road.lift!==r.lift,'alturas diferentes na junção (sem cintilar): '+r.lift+' / '+m2.road.lift);
 // canBuild refuses on new road
 const mid={x:(r.a.x+r.b.x)/2,z:(r.a.z+r.b.z)/2};ok(!G.canBuild(mid.x,mid.z),'não dá pra construir casa em cima da estrada nova');
}
// invalid cases
const far=G.tw(70,40),far2=G.tw(80,40);ok(!G.planRoad(G.snapEnd(far),G.snapEnd(far2)).ok,'trecho solto, sem ligar em estrada, é recusado: '+G.planRoad(G.snapEnd(far),G.snapEnd(far2)).why);
const h=G.blds.find(b=>b.k==='house');const pq=G.planRoad(G.snapEnd(G.tw(19,0)),G.snapEnd({x:h.x+(h.x-G.tw(19,0).x)*2,z:h.z+(h.z-G.tw(19,0).z)*2}));console.log('thru house',pq.why);
{const L0=G.LOTS.find(l=>l.used&&Math.abs(l.v)===5.2);const a=G.snapEnd(G.tw(L0.u,0));const bb=G.tw(L0.u,L0.v*2.4);const pp=G.planRoad(a,{x:bb.x,z:bb.z,j:null});ok(!pp.ok&&/constru/.test(pp.why),'estrada por cima de casa é recusada: '+pp.why)}
{const t=G.planRoad(G.snapEnd(G.tw(-46,0)),G.snapEnd(G.tw(-20,0)));ok(!t.ok,'por cima de rua existente recusa: '+t.why)}
{G.S.wood=0;const a=G.snapEnd(G.tw(-30,20)),b={x:G.tw(-52,20).x,z:G.tw(-52,20).z,j:null};const m=G.makeRoad(a,b);ok(!m.ok&&m.poor,'sem madeira recusa: '+m.why);G.S.wood=40}
// water
{let wp=null;for(let a=0;a<6.28&&!wp;a+=.05)for(let d=60;d<220;d+=2){const x=Math.cos(a)*d,z=Math.sin(a)*d;if(G.getH(x,z)<0){wp={x,z};break}}
 const dl=Math.hypot(wp.x,wp.z),ux=wp.x/dl,uz=wp.z/dl;let land=null;for(let d=dl;d>0;d-=1){if(G.getH(ux*d,uz*d)>3){land={x:ux*d,z:uz*d};break}}
 const a={x:land.x-ux*6,z:land.z-uz*6,j:'praca'},b={x:wp.x+ux*4,z:wp.z+uz*4,j:null};const q=G.planRoad(a,b);ok(!q.ok&&/água|íngreme/.test(q.why),'estrada até dentro do mar é recusada: '+q.why)}
// 4 speed on road vs off road
G.finishSites();step(2);
{const vs=G.items.filter(i=>i.k==='vill'&&i.st!=='pray');const v=vs[0];const R=G.ROADS[0];
 const test=(x,z,tx,tz)=>{v.st='walk';v.goPray=false;v.route=[];v.o.position.set(x,G.getH(x,z),z);v.tgt.set(tx,0,tz);G.tutu.p.set(x+60,0,z+60);G.tutu.g.position.set(x+60,0,z+60);step(1);const p0=v.o.position.clone();step(30);return{d:v.o.position.distanceTo(p0)*0+Math.hypot(v.o.position.x-p0.x,v.o.position.z-p0.z),spd:v.spd,onRoad:v.onRoad}};
 const r=G.ROADS[G.ROADS.length-2];const ra=r.a,rb=r.b;const on=test(ra.x+(rb.x-ra.x)*.2,ra.z+(rb.z-ra.z)*.2,rb.x,rb.z);
 const nx=-(rb.z-ra.z),nz=rb.x-ra.x,nl=Math.hypot(nx,nz),o=8;const off=test(ra.x+(rb.x-ra.x)*.2+nx/nl*o,ra.z+(rb.z-ra.z)*.2+nz/nl*o,rb.x+nx/nl*o,rb.z+nz/nl*o);
 console.log('on',on,'off',off);ok(on.onRoad&&!off.onRoad&&on.spd>off.spd*1.5,'aldeão anda mais rápido em cima da estrada nova: '+on.spd.toFixed(2)+' vs '+off.spd.toFixed(2));
 ok(on.d>off.d*1.4,'distância percorrida no mesmo tempo: '+on.d.toFixed(2)+' vs '+off.d.toFixed(2));
 const main=test(G.tw(-40,0).x,G.tw(-40,0).z,G.tw(-20,0).x,G.tw(-20,0).z);ok(main.onRoad&&main.spd>2.5,'também vale na rua principal: '+main.spd.toFixed(2))}
// esc cancels mid drag
{G.S.wood=40;$('bRoad').onclick();step(2);const s=scr(G.tw(-30,20).x,G.tw(-30,20).z);ev('pointermove',s.x,s.y);ev('pointerdown',s.x,s.y);step(2);ev('pointermove',s.x+80,s.y);step(2);w.dispatchEvent(new w.KeyboardEvent('keydown',{key:'Escape'}));step(2);ok(!G.roadA&&!G.roadPrev&&G.build===null,'Esc cancela o arraste e sai do modo');ev('pointerup',s.x+80,s.y);step(2)}
step(200);ok(errs.length===0,'sem erros no console '+errs.slice(0,3).join(' | '));
console.log(fails?`${fails} FALHA(S)`:'TUDO OK');process.exit(0);
