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
// ---- 1.8: aldeões não atravessam construções
const V3=THREE.Vector3;
const buildAt=(k,skip=0)=>{for(let a=skip;a<80;a++){const x=G.VIL.x+Math.cos(a*.9)*(20+a*.5),z=G.VIL.z+Math.sin(a*.9)*(20+a*.5);if(!G.canBuild(x,z))continue;G.camS.t.set(x,0,z);step(30);const s=G.toScreen(new V3(x,G.getH(x,z),z));G.setBuild(k);step(2);ev('pointermove',s.x,s.y);step(3);const nb=G.blds.length;ev('pointerdown',s.x,s.y);ev('pointerup',s.x,s.y);step(2);G.setBuild(null);if(G.blds.length>nb)return[G.blds[G.blds.length-1],a]}return[null,0]};
const own=(v,o)=>o.b&&o.b.k==='house'&&v.home&&Math.hypot(o.b.x-v.home.x,o.b.z-v.home.z)<.6;
const name=o=>o.b?o.b.k+(o.b.site?'(obra)':''):(o.r>5?'templo':'poço');
let worst=1e9,who='',viol=0,checks=0;const bad=new Set();
function check(){const O=G.tutuObs();for(const v of G.items){if(v.k!=='vill'||!['walk','idle','work','pray','flee'].includes(v.st))continue;const p=v.o.position;
 for(const o of O){if(own(v,o))continue;const d=G.obsDist(o,p.x,p.z,0);checks++;if(d<worst){worst=d;who=name(o)}if(d<-.05){viol++;bad.add(v)}}}}
function run(n){for(let i=0;i<n;i++){step(1);if(i%4===0)check()}}
G.S.wood=80;G.S.stone=40;
const [s1,a1]=buildAt('house'),[s2]=buildAt('house',a1+1);ok(!!s1&&!!s2&&s1.site&&s2.site,'duas obras de casa criadas');
const vills=()=>G.items.filter(i=>i.k==='vill');let pr=0,arr=0;const prev=new Map();
const t0=Date.now();for(let k=0;k<(process.env.DBG?8:45);k++){run(250);for(const v of vills()){const s=prev.get(v);if(s==='walk'&&v.st==='pray')pr++;if(s==='walk'&&v.st==='idle')arr++;prev.set(v,v.st)}}
const ms=(Date.now()-t0)/(45*250);
console.log('  3 min de jogo: pior folga',worst.toFixed(2),who,'| violações',viol,'em',checks,'| aldeões',bad.size,'| chegadas',arr,'orações',pr,'| ms/quadro',ms.toFixed(2));
ok(viol===0,'nenhum aldeão dentro de construção em 3 min de jogo (pior folga '+worst.toFixed(2)+' '+who+')');
ok(!s1.site&&!s2.site,'as duas obras de casa ficaram prontas (aldeões chegam na obra)');
ok(arr>20&&pr>0,'aldeões continuam chegando aonde vão ('+arr+' chegadas, '+pr+' começaram a rezar)');
// directed trips through every kind of building
function trip(o,label){const v=vills().find(q=>(q.st==='idle'||q.st==='walk')&&!q.job&&!(q.born<1));v.job=null;v.goPray=false;const ax=o.ax?[o.ax[0],o.ax[1]]:[1,0],L=(o.ax?Math.max(o.hx,o.hz):o.r)+5;
 const A={x:o.x-ax[0]*L,z:o.z-ax[1]*L},B={x:o.x+ax[0]*L,z:o.z+ax[1]*L};if(G.getH(A.x,A.z)<1.2||G.getH(B.x,B.z)<1.2){console.log('  pulei',label);return}
 v.o.position.set(A.x,G.getH(A.x,A.z),A.z);v.st='idle';v.wait=99;step(1);G.walkTo(v,B.x,B.z);let w=1e9;
 let ii=0;for(let i=0;i<1500;i++){ii=i;parkTutu(v);step(1);const d=G.obsDist(G.tutuObs().find(q=>q.x===o.x&&q.z===o.z)||o,v.o.position.x,v.o.position.z,0);if(d<w)w=d;if(v.st!=='walk')break}if(process.env.DBG)console.log('   dbg',label,ii,v.st,JSON.stringify(A),JSON.stringify(B),v.o.position.x.toFixed(1),v.o.position.z.toFixed(1),'tgt',v.tgt.x.toFixed(1),v.tgt.z.toFixed(1),'route',JSON.stringify(v.route),'tutu',G.tutu.p.x.toFixed(1),G.tutu.p.z.toFixed(1))
 const dd=Math.hypot(v.o.position.x-B.x,v.o.position.z-B.z);ok(w>-.05&&dd<1.5,label+': contorna e chega (folga '+w.toFixed(2)+', ficou a '+dd.toFixed(1)+' m)')}
function parkTutu(v){const t=G.tutu.p,p=v.o.position;if(Math.hypot(t.x-p.x,t.z-p.z)<14){t.set(G.VIL.x+40,0,G.VIL.z+40);G.tutu.tgt.copy(t)}}
const OB=G.tutuObs();trip(OB.find(o=>o.b&&o.b.k==='store'),'depósito');trip(OB.find(o=>o.r>5&&!o.ax),'templo');trip(OB.find(o=>!o.ax&&o.r<5),'poço');
trip(OB.find(o=>o.b&&o.b.k==='house'&&!o.b.site),'casa');{const[s3]=buildAt('house',30);if(s3)trip(G.tutuObs().find(o=>o.b===s3),'obra')}
// going home: may enter own house, from the front
{const v=vills().find(q=>q.home&&G.blds.some(b=>b.k==='house'&&Math.hypot(b.x-q.home.x,b.z-q.home.z)<.6)),H=G.blds.find(b=>b.k==='house'&&Math.hypot(b.x-v.home.x,b.z-v.home.z)<.6),fx=Math.sin(H.ry),fz=Math.cos(H.ry);
 v.job=null;v.goPray=false;v.o.position.set(H.x-fx*9,G.getH(H.x-fx*9,H.z-fz*9),H.z-fz*9);v.st='idle';v.wait=99;step(1);G.walkTo(v,H.x,H.z);const ho=G.tutuObs().find(o=>o.b===H);let back=0;
 for(let i=0;i<1500;i++){parkTutu(v);step(1);const p=v.o.position;if(G.obsDist(ho,p.x,p.z,0)<-.05&&((p.x-H.x)*fx+(p.z-H.z)*fz)<-.3)back++;if(v.st!=='walk')break}
 if(process.env.DBG)console.log('   dbg home',v.st,v.o.position.x.toFixed(1),v.o.position.z.toFixed(1),'H',H.x.toFixed(1),H.z.toFixed(1),'tgt',v.tgt.x.toFixed(1),v.tgt.z.toFixed(1),JSON.stringify(v.route));ok(Math.hypot(v.o.position.x-H.x,v.o.position.z-H.z)<1&&back===0,'indo pra casa por trás, dá a volta e entra pela frente (chegou, '+back+' quadros pela parede de trás)')}
step(100);ok(errs.length===0,'sem erros no console '+errs.slice(0,3).join(' | '));
console.log(fails?`${fails} FALHA(S)`:'TUDO OK');process.exit(0);
