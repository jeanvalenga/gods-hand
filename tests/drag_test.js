const fs=require('fs');
const html=fs.readFileSync(process.argv[2],'utf8').replace(/<script[\s\S]*?<\/script>/g,'');
const w=require('./test_window')(html);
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
const V=THREE.Vector3,cv=$('c');// Os gestos de cópia usam a rodinha por padrão. O toque não tem botão central.
const ev=(t,x,y,button=1,pointerType='mouse')=>{
 const e=new w.MouseEvent(t,{clientX:x,clientY:y,button,cancelable:true});
 e.pointerId=1;e.pointerType=pointerType;cv.dispatchEvent(e);return e
};
const touch=(t,x,y)=>ev(t,x,y,0,'touch');
function checkLeftPan(q,label){
 const center=G.camS.t.clone();
 ev('pointerdown',q.x,q.y,0);step(25);
 ev('pointermove',q.x+55,q.y,0);step(4);
 ok(!G.build&&!G.ghost&&G.camS.t.distanceTo(center)>1,'esquerdo sobre '+label+' move o mapa sem copiar, mesmo após segurar');
 ev('pointerup',q.x+55,q.y,0);G.camS.t.copy(center);step(60)
}
const scr=(x,z,dy=0)=>G.toScreen(new V(x,G.getH(x,z)+dy,z));const adiff=(a,b)=>Math.abs(((a-b)%(2*Math.PI)+3*Math.PI)%(2*Math.PI)-Math.PI);
const RED=0xff5a4a,GREEN=0x9dff7a,col=()=>G.ghost.material.color.getHex();const esc=()=>{w.dispatchEvent(new w.KeyboardEvent('keydown',{key:'Escape'}));step(2)};
const HFP={cx:0,cz:0,hx:1.88,hz:1.88};
// ---- 1 grab a finished house -> mold equal to it
G.S.wood=60;G.S.stone=30;
const H=G.blds.find(b=>b.k==='house');G.camS.t.set(H.x,0,H.z);G.camS.dDist=70;step(120);
let s=scr(H.x,H.z,1.7);ev('pointermove',s.x,s.y);step(20);ok(G.hover===H,'mão passa por cima da casa pronta e ela acende');
const w0=G.S.wood;{const nb=G.blds.length;ev('pointerdown',s.x,s.y);step(2);ev('pointerup',s.x,s.y);step(5);ok(G.build===null&&!G.ghost&&G.blds.length===nb&&G.S.wood===w0,'clique simples na casa (sem arrastar) não pega molde nem constrói');step(10);}
checkLeftPan(s,'a casa');
ok(ev('pointerdown',s.x,s.y).defaultPrevented,'rodinha bloqueia a rolagem automática do navegador');
step(30);ev('pointerup',s.x,s.y);step(2);
ok(!G.build&&!G.ghost,'segurar a rodinha sem arrastar não copia');
ok(ev('auxclick',s.x,s.y).defaultPrevented,'clique auxiliar não ativa o navegador');
// Com zoom, a ponta da mão cobre a parede de trás mesmo com o cursor no chão.
{
 const yaw=G.camS.dYaw;G.camS.dYaw=H.ry+Math.PI;G.camS.dDist=35;step(90);
 const q=scr(H.x-Math.sin(H.ry)*2.45,H.z-Math.cos(H.ry)*2.45);
 ev('pointermove',q.x,q.y);step(15);
 ok(G.hover===H,'ponta da mão sobre a parede seleciona a casa com zoom');
 const center=G.camS.t.clone();
 ev('pointerdown',q.x,q.y);ev('pointermove',q.x+2,q.y);step(2);
 ok(G.hover===H&&!G.build,'pequena tremida mantém a casa acesa sem duplicar');
 ev('pointermove',q.x+4,q.y);step(1);
 ok(G.build==='house'&&G.ghost.geometry===H.o.geometry,'arrasto curto de 4 px pega o molde da casa iluminada');
 ev('pointermove',q.x+65,q.y);step(4);
 ok(G.camS.t.distanceTo(center)<.01,'arrastar pela parede com zoom não desloca o mapa');
 esc();ev('pointerup',q.x+65,q.y);
 G.camS.t.set(H.x,0,H.z);G.camS.dYaw=yaw;G.camS.dDist=70;step(100);s=scr(H.x,H.z,1.7);
}
ev('pointerdown',s.x,s.y);esc();step(25);
ok(!G.build&&!G.ghost,'Esc antes de completar a pressão cancela o gesto');
ev('pointerup',s.x,s.y);
// 1.8: borda da casa, segurar, câmera parada
{const ca=Math.cos(H.ry),sa=Math.sin(H.ry);let hit=0,tot=0;for(const[a,b,h]of[[1.5,1.3,1],[-1.5,1.3,1],[1.4,-1.4,.8],[-1.3,-1.5,1.6],[0,1.6,.5],[1.6,0,2.2]]){const x=H.x+a*ca+b*sa,z=H.z-a*sa+b*ca,q=scr(x,z,h);ev('pointermove',q.x,q.y);step(3);tot++;if(G.hover===H)hit++}
 ok(hit===tot,'mão na borda/parede da casa também acende a casa ('+hit+'/'+tot+')');
 const q=(()=>{const x=H.x+1.5*ca+1.3*sa,z=H.z-1.5*sa+1.3*ca;return scr(x,z,1)})();ev('pointermove',q.x,q.y);step(3);const c0=G.camS.t.clone();
 ev('pointerdown',q.x,q.y);step(1);ev('pointermove',q.x+9,q.y);step(1);ok(G.build==='house'&&G.ghost&&G.ghost.geometry===H.o.geometry,'arrastar começando na borda da casa pega o molde na hora');
 for(let i=1;i<=5;i++){ev('pointermove',q.x+9+i*15,q.y+i*6);step(1)}ok(G.camS.t.distanceTo(c0)<.05,'arrastar a partir da casa não move o mapa ('+G.camS.t.distanceTo(c0).toFixed(3)+')');esc();ev('pointerup',q.x+80,q.y+30);step(3)
 ev('pointermove',s.x,s.y);step(5);const c1=G.camS.t.clone();touch('pointerdown',s.x,s.y);step(10);ok(G.build===null,'apertar rápido ainda não pega o molde');step(12);
 ok(G.build==='house'&&G.ghost&&G.ghost.geometry===H.o.geometry,'no celular segurar parado ~0,35 s na casa pega o molde');ok(G.camS.t.distanceTo(c1)<.05,'segurar na casa não move o mapa');const beforeCancel=G.blds.length;
 esc();touch('pointerup',s.x,s.y);step(3);
 ok(G.build===null&&!G.ghost&&G.blds.length===beforeCancel&&G.S.wood===w0,'Esc ao segurar a casa e soltar sem mover cancela sem obra nem gasto')}
ev('pointermove',s.x,s.y);step(5);ev('pointerdown',s.x,s.y);step(2);ok(G.build===null,'só apertar ainda não pega o molde');ev('pointermove',s.x+12,s.y);step(2);
ok(G.build==='house'&&G.ghost&&G.ghost.geometry===H.o.geometry,'pegar a casa pronta gera molde igual a ela (mesmo modelo)');
ok(adiff(G.ghost.rotation.y,H.ry)<.01,'molde começa na mesma rotação da casa');
ok(G.blds.includes(H)&&H.o.parent,'a casa original continua no lugar');
// find a free spot near, with H's rotation
let F=null;for(let r=8;r<40&&!F;r+=2)for(let a=0;a<6.28;a+=.3){const x=H.x+Math.cos(a)*r,z=H.z+Math.sin(a)*r;if(G.canBuild(x,z,H.ry,H.fp)){F={x,z};break}}
const fq=scr(F.x,F.z);for(let i=1;i<=8;i++){ev("pointermove",s.x+(fq.x-s.x)*i/8,s.y+(fq.y-s.y)*i/8);step(2)}
ok(col()===GREEN,'molde verde em lugar livre');
// O último movimento pode chegar entre dois quadros.
ev('pointermove',s.x,s.y);step(1);
ok(col()===RED,'último quadro ainda mostra o molde em cima da original');
ev('pointermove',fq.x,fq.y);
const nb=G.blds.length;ev("pointerup",fq.x,fq.y);step(3);const B=G.blds[G.blds.length-1];
ok(G.blds.length===nb+1&&B.k==='house'&&B.site,'soltar em lugar livre cria a obra');
ok(Math.hypot(B.x-F.x,B.z-F.z)<.6&&adiff(B.ry,H.ry)<.01,'obra no lugar e na rotação do molde');
ok(G.S.wood===w0-6,'cobra o preço da casa: '+(w0-G.S.wood));ok(G.build===null,'molde sai da mão depois de soltar');
const wk=G.items.filter(i=>i.job===B);ok(wk.length>=1&&wk.length<=3,'aldeões chamados pra construir: '+wk.length);
const cap0=G.S&&w.document.getElementById('rP').textContent;
{let k=0,sawWork=false;while(B.site&&k<3000){step(5);k++;if(G.items.some(i=>i.job===B&&i.st==='work'))sawWork=true;if(k===40)ok(B.rise<1,'casa ainda não está pronta logo depois de soltar')}
 ok(sawWork,'aldeões chegam e trabalham na obra');ok(!B.site&&B.rise===1&&B.o.scale.y===1,'aldeões terminam a casa em '+(k*5*16/1000).toFixed(0)+' s de jogo');
 ok(!G.items.some(i=>i.job===B),'aldeões liberados');step(60);
 const nv=G.items.filter(i=>i.k==='vill'&&i.home&&Math.hypot(i.home.x-B.x,i.home.z-B.z)<.1);ok(nv.length>=1,'casa pronta ganha morador')}
// ---- 2 invalid spot turns red and does not build
{ s=scr(H.x,H.z,1.7);G.camS.t.set(H.x,0,H.z);step(60);s=scr(H.x,H.z,1.7);ev('pointermove',s.x,s.y);step(20);ev('pointerdown',s.x,s.y);step(2);ev('pointermove',s.x+9,s.y);step(2);ok(G.build==='house','pega a casa de novo');
 step(3);ok(col()===RED,'molde em cima da casa original fica vermelho');
 const n1=G.blds.length;ev('pointerup',s.x,s.y);step(3);ok(G.blds.length===n1&&G.build==='house','soltar em lugar inválido não constrói e o molde fica na mão');esc();ok(G.build===null,'Esc solta o molde')}
// field
{const f=G.tw(-15,25);G.camS.t.set(f.x,0,f.z);step(90);G.S.stone=30;$('bTotem').onclick();step(2);const fs=scr(f.x,f.z);ev('pointermove',fs.x,fs.y);step(3);
 ok(col()===RED&&/planta/.test(G.buildWhy(f.x,f.z,G.ghost.rotation.y,G.ghost.userData.fp)),'totem em cima da plantação fica vermelho');
 const g=G.tw(-15,25+4.5+1.2);ok(/planta/.test(G.buildWhy(g.x,g.z,0,G.ghost.userData.fp)),'totem com só a borda na plantação também é recusado');esc()}
// outline vs road: shrine whose center is 1.3 m from the road edge (old check passed) is refused
{const R=G.ROADS[0],dx=R.b.x-R.a.x,dz=R.b.z-R.a.z,L=Math.hypot(dx,dz),nx=-dz/L,nz=dx/L;G.S.stone=30;$("bShrine").onclick();step(2);const fp=G.ghost.userData.fp;let tried=0,refused=0;
 for(let t=.2;t<.8;t+=.03){const cx=R.a.x+dx*t+nx*(R.w/2+1.3),cz=R.a.z+dz*t+nz*(R.w/2+1.3);if(G.roadEdge(cx,cz)<1.25||G.inPlaza(cx,cz,2))continue;tried++;const why=G.buildWhy(cx,cz,0,fp);if(/rua/.test(why))refused++}
 ok(tried>3&&refused===tried,'santuário com o centro a 1,3 m da beira da rua é recusado pelo contorno ('+refused+'/'+tried+')');esc()}
// rotated house corner into road
{let pos=null;for(const L of G.LOTS.filter(l=>!l.used)){if(G.canBuild(L.x,L.z,L.ry,HFP)&&!G.canBuild(L.x,L.z,L.ry+Math.PI/4,HFP)){pos=L;break}}
 ok(!!pos&&/rua/.test(G.buildWhy(pos.x,pos.z,pos.ry+Math.PI/4,HFP)),'casa reta cabe no lote, girada 45° a quina entra na rua e é recusada')}
// water
{let wp=null;for(let a=0;a<6.28&&!wp;a+=.05){let prev=null;for(let d=60;d<220;d+=.5){const x=Math.cos(a)*d,z=Math.sin(a)*d;if(G.getH(x,z)<1.3){wp={x:x-Math.cos(a)*1.2,z:z-Math.sin(a)*1.2};break}}}
 ok(G.getH(wp.x,wp.z)>=1.3&&/água|íngreme/.test(G.buildWhy(wp.x,wp.z,0,HFP)),'casa com o centro em terra e a borda na água é recusada: '+G.buildWhy(wp.x,wp.z,0,HFP))}
// O local é válido. Só a falta de material deve impedir a obra.
{
 G.S.wood=2;G.camS.t.set(H.x,0,H.z);step(60);
 const start=scr(H.x,H.z,1.7),fixed=G.camS.t.clone(),count=G.blds.length;
 const lot=G.LOTS.find(l=>G.canBuild(l.x,l.z,H.ry,H.fp)),end=scr(lot.x,lot.z);
 ev('pointerdown',start.x,start.y);ev('pointermove',end.x,end.y);step(3);
 ok(G.build==='house'&&G.ghost.geometry===H.o.geometry&&col()===RED,'com 2 de madeira a cópia da casa fica vermelha em lote livre');
 ok(G.camS.t.distanceTo(fixed)<.01,'sem madeira o arrasto da casa não vira movimento do mapa');
 ev('pointerup',end.x,end.y);step(2);
 ok(G.S.wood===2&&G.blds.length===count&&G.build==='house','soltar sem recursos mantém o molde sem cobrar nem iniciar obra');
 ok($('bA').textContent.includes('4 de madeira'),'aviso mostra quanto falta para a casa');
 G.S.wood=6;step(2);
 ok(G.ghost&&col()===GREEN,'o mesmo molde fica verde quando há material suficiente');
 esc();G.S.wood=60
}
// ---- 3 road: hold on a finished road and drag sideways -> new road from that point
{const R=G.ROADS.find(r=>r.k==='terra'&&!r.built&&!r.site);const P={x:(R.a.x+R.b.x)/2,z:(R.a.z+R.b.z)/2};const dx=R.b.x-R.a.x,dz=R.b.z-R.a.z,L=Math.hypot(dx,dz),nx=-dz/L,nz=dx/L;
 // pick a side that is free
 let side=0;for(const sg of[1,-1]){const q=G.planRoad(G.snapEnd(P),{x:P.x+nx*sg*16,z:P.z+nz*sg*16,j:null});if(q.ok){side=sg;break}}
 let Pt=P;if(!side){for(let t=.1;t<.9&&!side;t+=.05){const p={x:R.a.x+dx*t,z:R.a.z+dz*t};for(const sg of[1,-1]){const q=G.planRoad(G.snapEnd(p),{x:p.x+nx*sg*16,z:p.z+nz*sg*16,j:null});if(q.ok){side=sg;Pt=p;break}}}}
 ok(!!side,'achou um lado livre pra estrada nova');
 const E={x:Pt.x+nx*side*16,z:Pt.z+nz*side*16};G.camS.t.set((Pt.x+E.x)/2,0,(Pt.z+E.z)/2);G.camS.dDist=80;step(120);
 // Arrasto rápido inicia a estrada, Esc cancela.
 const n0=G.ROADS.length,sp=scr(Pt.x,Pt.z),se=scr(E.x,E.z),t0=G.camS.t.clone();checkLeftPan(sp,'a estrada');ev('pointermove',sp.x,sp.y);step(3);ev('pointerdown',sp.x,sp.y);ev('pointermove',sp.x+2,sp.y);step(2);
 ok(G.camS.t.distanceTo(t0)<.01,'mapa fica parado antes de puxar a estrada');
 ev('pointermove',sp.x+9,sp.y);step(1);ok(G.build==='road'&&G.roadA&&G.roadA.j===R,'arrastar rápido começando na estrada pronta já puxa estrada nova (1.8)');
 for(let i=1;i<=6;i++){ev('pointermove',sp.x+(se.x-sp.x)*i/6,sp.y+(se.y-sp.y)*i/6);step(1)}ok(!!G.roadPrev,'prévia da estrada aparece no arrasto rápido');ok(G.camS.t.distanceTo(t0)<.05,'arrastar a partir da estrada não move o mapa ('+G.camS.t.distanceTo(t0).toFixed(3)+')');
 esc();ev('pointerup',se.x,se.y);step(3);ok(G.ROADS.length===n0,'Esc cancela a estrada nova');
 G.S.wood=0;
 ev('pointerdown',sp.x,sp.y);ev('pointermove',se.x,se.y);step(3);
 ok(G.roadPrev&&G.roadPrev.material.color.getHex()===RED&&col()===RED,'estrada sem madeira mostra o trecho em vermelho');
 ok(G.camS.t.distanceTo(t0)<.05,'puxar estrada sem madeira não move o mapa');
 ev('pointerup',se.x,se.y);step(2);
 ok(G.ROADS.length===n0&&G.S.wood===0,'estrada sem madeira não inicia obra nem gera dívida');
 G.S.wood=60;
 {const far=scr(Pt.x+nx*side*-30,Pt.z+nz*side*-30);const g=far;ev('pointermove',g.x,g.y,0);step(3);const ct=G.camS.t.clone();
  const yaw=G.camS.dYaw,pitch=G.camS.dPitch;
  function wheelDrag(){
   ev('pointerdown',g.x,g.y);ev('pointermove',g.x+110,g.y+40);step(2);
   ev('pointerup',g.x+110,g.y+40);step(2)
  }
  wheelDrag();
  ok(G.camS.dYaw===yaw&&G.camS.dPitch===pitch&&!G.build,'rodinha no chão vazio nunca gira a câmera');
  G.setBuild('house');wheelDrag();
  ok(G.camS.dYaw===yaw&&G.camS.dPitch===pitch&&G.build==='house','rodinha com molde ativo não gira a câmera nem perde o molde');
  esc();
  ev('pointerdown',g.x,g.y,2);ev('pointermove',g.x+50,g.y,2);ev('pointerup',g.x+50,g.y,2);
  ok(G.camS.dYaw!==yaw,'botão direito ainda gira a câmera');
  G.camS.dYaw=yaw;G.camS.dPitch=pitch;step(70);
  ev('pointerdown',g.x,g.y,0);step(1);for(let i=1;i<=6;i++){ev('pointermove',g.x+i*20,g.y+i*8,0);step(1)}ev('pointerup',g.x+120,g.y+48,0);step(3);
  ok(G.build===null&&G.camS.t.distanceTo(ct)>1,'arrastar no chão vazio continua movendo o mapa')}
 G.camS.t.copy(t0);step(60);const sp2=scr(Pt.x,Pt.z),se2=scr(E.x,E.z);
 ev('pointermove',sp2.x,sp2.y);step(3);touch('pointerdown',sp2.x,sp2.y);step(30);
 ok(G.build==='road'&&G.roadA,'toque longo ainda começa estrada no celular');
 esc();touch('pointerup',sp2.x,sp2.y);step(2);
 ev('pointerdown',sp2.x,sp2.y);step(30);
 ok(!G.build,'pressionar a rodinha sem arrastar não inicia estrada');
 ev('pointermove',sp2.x+8,sp2.y);step(1);
 ok(G.build==='road'&&G.roadA&&G.roadA.j===R&&G.roadPress,'arrastar com a rodinha sobre a estrada pronta começa estrada nova daquele ponto');
 for(let i=1;i<=8;i++){ev('pointermove',sp2.x+(se2.x-sp2.x)*i/8,sp2.y+(se2.y-sp2.y)*i/8);step(2)}ok(!!G.roadPrev,'prévia aparece ao arrastar pro lado');
 const wb=G.S.wood;ev('pointerup',se2.x,se2.y);step(3);const NR=G.ROADS[G.ROADS.length-1];
 ok(G.ROADS.length===n0+1&&NR.site,'soltar cria a estrada nova como obra');
 const dd=(()=>{const t=Math.max(0,Math.min(1,((NR.a.x-R.a.x)*dx+(NR.a.z-R.a.z)*dz)/(L*L)));return Math.hypot(NR.a.x-R.a.x-dx*t,NR.a.z-R.a.z-dz*t)})();
 ok(dd<.05,'estrada nova sai do eixo da estrada pronta ('+dd.toFixed(3)+')');ok(G.S.wood<wb,'cobrou madeira: '+(wb-G.S.wood));
 ok(G.build===null,'depois de soltar volta ao modo normal (não fica no modo estrada)');
 ok(G.items.some(i=>i.job===NR),'aldeões chamados pra fazer a estrada');}
// O botão esquerdo ainda coloca moldes escolhidos na barra.
for(const k of ['shrine','totem']){
 const lot=G.LOTS.find(l=>G.canBuild(l.x,l.z,l.ry,HFP));
 G.camS.t.set(lot.x,0,lot.z);step(80);
 const pt=scr(lot.x,lot.z);
 G.setBuild(k,{ry:lot.ry});
 ev('pointerdown',pt.x,pt.y,0);ev('pointerup',pt.x,pt.y,0);
 const b=G.blds.at(-1);
 ok(b.k===k&&b.site,'esquerdo coloca molde do menu: '+k);
 G.finishSites();step(30);
 const target=scr(b.x,b.z,1.9),stone=G.S.stone;G.S.stone=0;
 ev('pointerdown',target.x,target.y);ev('pointermove',target.x+20,target.y);step(2);
 ok(G.build===k&&G.ghost.geometry===b.o.geometry,'rodinha copia a construção pronta: '+k);
 const free=G.LOTS.find(l=>G.canBuild(l.x,l.z,b.ry,b.fp)),end=scr(free.x,free.z);
 ev('pointermove',end.x,end.y);step(2);
 ok(G.ghost&&col()===RED&&$('bA').textContent.includes('de pedra'),'sem pedra o molde fica vermelho e avisa: '+k);
 G.S.stone=stone;step(2);
 ok(G.ghost&&col()===GREEN,'repor pedra libera o molde: '+k);
 esc();ev('pointerup',end.x,end.y)
}
step(200);ok(errs.length===0,'sem erros no console '+errs.slice(0,3).join(' | '));
console.log(fails?`${fails} FALHA(S)`:'TUDO OK');process.exit(fails?1:0);
