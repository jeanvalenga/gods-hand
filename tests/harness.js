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
new Function(js)();
const step=(n,dt=16)=>{for(let i=0;i<n;i++){NOW+=dt;const fs=rafs;rafs=[];fs.forEach(f=>f(NOW))}};
const $=id=>w.document.getElementById(id);
step(5);$('go').onclick();
const G=w.__g;
step(60*20); // 20 s
console.log('after 20s faith',G.S.faith.toFixed(1),'vills',G.S.vills,'prayers',G.S.prayers);
{const cv=$('c');const ev=(t,x,y)=>{const e=new w.MouseEvent(t,{clientX:x,clientY:y,button:0});e.pointerId=1;cv.dispatchEvent(e)};
 for(const k of ['vill','tree','rock']){const cands=G.items.filter(i=>i.k===k&&['idle','walk'].includes(i.st)).sort((a,b)=>a.o.position.distanceTo(G.camS.t)-b.o.position.distanceTo(G.camS.t));let ok=0,tried=0;
  for(const it of cands.slice(0,12)){const p=it.o.position.clone();p.y+=k==='tree'?2:k==='vill'?1:.3;const s=G.toScreen(p);if(s.x<20||s.y<20||s.x>1260||s.y>780)continue;tried++;
   const ox=s.x+(k==='tree'?14:10),oy=s.y+8;ev('pointermove',ox,oy);step(30);ev('pointerdown',ox,oy);step(2);const h=G.hand.held;if(h===it)ok++;else if(h)ok+=.5;ev('pointerup',ox,oy);step(30)}
  console.log('grab',k,'ok',ok,'of',tried)}
 {const tr=G.items.filter(i=>i.k==='tree'&&i.st==='idle').sort((a,b)=>a.o.position.distanceTo(G.camS.t)-b.o.position.distanceTo(G.camS.t))[0];const p=tr.o.position.clone();p.y+=2;const s=G.toScreen(p);ev('pointermove',s.x+14,s.y+8);step(30);ev('pointerdown',s.x+14,s.y+8);step(10);console.log('tree held',G.hand.held===tr);
  for(let i=0;i<8;i++){ev('pointermove',s.x+14+i*40,s.y+8);step(1)}ev('pointerup',s.x+14+320,s.y+8);step(1);console.log('thrown',tr.thrown,tr.st);step(200);console.log('after throw st',tr.st,'rotz',tr.o.rotation.z.toFixed(2),'y-ground',(tr.o.position.y-G.getH(tr.o.position.x,tr.o.position.z)).toFixed(2));
  const q=tr.o.position.clone();q.y+=.5;const s2=G.toScreen(q);ev('pointermove',s2.x,s2.y);step(40);console.log('hover fallen',G.hover===tr);ev('pointerdown',s2.x,s2.y);step(40);console.log('held fallen',G.hand.held===tr);ev('pointerup',s2.x,s2.y);step(200);console.log('after still drop',tr.st,'rotz',tr.o.rotation.z.toFixed(2))}
 const s=G.toScreen(G.tutu.g.position.clone().setY(G.tutu.g.position.y+3));ev('pointermove',s.x+20,s.y);step(2);ev('pointerdown',s.x+20,s.y);step(1);ev('pointerup',s.x+20,s.y);step(2);
 console.log('tutu click -> popup open',!w.document.getElementById('pop').classList.contains('off'),'tutu screen',Math.round(s.x),Math.round(s.y));
 G.hand.g.updateMatrixWorld(true);const tip=G.hand.f[1].userData.q.children[0].getWorldPosition(new THREE.Vector3());console.log('align after grabs',G.S.align);console.log('fingertip vs hand.p dist',tip.distanceTo(G.hand.p).toFixed(2));
 w.document.getElementById('pPet')&&0;}
step(60*60);
console.log('after 80s faith',G.S.faith.toFixed(1),'vills',G.S.vills,'prayers',G.S.prayers,'tutu act',!!G.tutu.act,'kind',G.tutu.kind);
console.log('praying states',G.items.filter(i=>i.k==='vill').map(i=>i.st).join(','));
// rain
w.document.querySelector('[data-m=rain]').onclick();
const cv=$('c');const ev=(t,x,y)=>{const e=new w.MouseEvent(t,{clientX:x,clientY:y,button:0});e.pointerId=1;cv.dispatchEvent(e)};
ev('pointerdown',640,400);ev('pointerup',640,400);
const trees0=G.items.filter(i=>i.k==='tree').length;
step(60*10);
console.log('rain: trees before',trees0,'after',G.items.filter(i=>i.k==='tree').length,'faith',G.S.faith.toFixed(1));
// fire
G.S.faith+=50;w.document.querySelector('[data-m=fire]').onclick();
ev('pointerdown',640,400);step(3);ev('pointerup',640,400);step(60*6);
console.log('fire: align',G.S.align,'burning trees',G.items.filter(i=>i.burn).length,'trees',G.items.filter(i=>i.k==='tree').length);
// build house
G.S.wood=30;$('bHouse').onclick();
for(const [x,y] of [[300,300],[900,500],[500,600],[1000,250]]){ev('pointermove',x,y);step(2);ev('pointerdown',x,y);ev('pointerup',x,y);step(2);if(!G.blds.some(b=>b.rise!==undefined))continue;else break}
step(120);
console.log('built',G.blds.filter(b=>b.rise!==undefined).map(b=>b.k+':'+b.o.scale.y.toFixed(2)).join(','),'wood',G.S.wood);
// tutu teach
G.tutu.lastAct={type:'carry',t:NOW/1000};$('pPet').onclick();console.log('kind after pet+carry',G.tutu.kind);
step(60*120);
console.log('after 2 more min: vills',G.S.vills,'faith',G.S.faith.toFixed(1),'wood',G.S.wood,'lvl text',$('lvT').textContent,'quests',$('qlist').textContent);
console.log('tutu kind',G.tutu.kind,'lastAct',G.tutu.lastAct&&G.tutu.lastAct.type,'tag',w.document.querySelectorAll('.tag')[3].textContent);
// force growth to Cidade
G.S.wood=200;
let tc=0,tt=0;const o=G.tutu;const orig=o.lastAct;for(let i=0;i<60*240;i++){step(1);if(o.lastAct&&o.lastAct!==orig&&o.lastAct.t!==tt){tt=o.lastAct.t;tc++;console.log('tutu did',o.lastAct.type)}}console.log('tutu acts in 4min',tc);console.log('OK no exceptions');
