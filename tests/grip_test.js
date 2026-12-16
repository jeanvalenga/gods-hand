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
// ===== 1.5 grip test =====
const Q=THREE.Quaternion;const HS=G.HS,FR=G.FR,FL=[.95,1.1,1.05,.8];
const gripW=it=>{const gc=G.hand.gc;return gc.A.clone().applyMatrix4(G.hand.g.matrixWorld)};
const objGrip=it=>new V(0,G.hand.gc.gy,0).applyQuaternion(it.o.quaternion).add(it.o.position);
const upAng=it=>new V(0,1,0).applyQuaternion(it.o.quaternion).angleTo(new V(0,1,0));
function dObj(it,p){const gc=G.hand.gc,c=objGrip(it);if(!gc.cyl)return p.distanceTo(c);const ax=new V(0,1,0).applyQuaternion(it.o.quaternion),d=p.clone().sub(c);return d.sub(ax.multiplyScalar(d.dot(ax))).length()}
function contact(it){G.hand.g.updateMatrixWorld(true);const gc=G.hand.gc,out={min:1e9,tipErr:[],pen:0};
 G.hand.f.forEach((f,i)=>{const L=FL[i],fr=FR[i]*HS,want=gc.r+fr,q=f.userData.q;const pts=[f.localToWorld(new V(0,0,-L)),q.localToWorld(new V(0,0,-L*.36)),q.localToWorld(new V(0,0,-L*.72))];
  pts.forEach((p,j)=>{const d=dObj(it,p);out.min=Math.min(out.min,d-want);if(d<gc.r+fr*.4)out.pen++;if(j===2)out.tipErr.push(d-want)})});
 const th=G.hand.th,tp=th.localToWorld(new V(-.05,0,-1.25));out.thumb=dObj(it,tp)-(gc.r+.18*HS);
 const sc=G.hand.f[0].parent,pm=sc.localToWorld(new V(0,-.4,gc.zc));out.palm=dObj(it,pm)-gc.r;return out}
const near=(k,f=()=>true)=>G.items.filter(i=>i.k===k&&i.st==='idle'&&f(i)).sort((a,b)=>a.o.position.distanceTo(G.camS.t)-b.o.position.distanceTo(G.camS.t));
function test(k,label,yo){const cands=near(k);let it=null,s;
 for(const c of cands.slice(0,15)){const p=c.o.position;G.camS.t.set(p.x,0,p.z);step(40);const q=p.clone();q.y+=yo;s=G.toScreen(q);ev('pointermove',s.x,s.y);step(20);if(G.hover===c){it=c;break}}
 ok(!!it,label+': mão encontra um(a) para pegar');if(!it)return;
 const p0=it.o.position.clone();ev('pointerdown',s.x,s.y);
 let prev=p0.clone(),jmax=0,fc=[],first=null;for(let i=0;i<40;i++){step(1);const d=it.o.position.distanceTo(prev);if(first===null)first=d;jmax=Math.max(jmax,d);prev.copy(it.o.position);fc.push(G.hand.fc[1])}
 ok(G.hand.held===it,label+': está na mão');
 ok(first<.4,label+': no primeiro quadro não pula ('+first.toFixed(2)+' m)');
 ok(jmax<.6,label+': sobe até a mão sem salto (maior passo '+jmax.toFixed(2)+' m/quadro)');
 const tgt=G.hand.gc.c[1];let mono=true;for(let i=1;i<fc.length;i++)if(fc[i]<fc[i-1]-1e-4&&fc[i-1]<tgt-.02)mono=false;const nFr=fc.findIndex(c=>Math.abs(c-tgt)<.05);
 ok(mono&&nFr>=6,label+': dedos fecham aos poucos ('+nFr+' quadros) e chegam na pegada');
 step(30);let e=0,still=0;prev=it.o.position.clone();for(let i=0;i<30;i++){step(1);still=Math.max(still,it.o.position.distanceTo(prev));prev.copy(it.o.position);e=Math.max(e,objGrip(it).distanceTo(gripW()))}
 ok(e<.03,label+': ponto de pegada colado na mão ('+e.toFixed(3)+' m)');
 ok(still<.03,label+': parado, não treme ('+still.toFixed(3)+' m/quadro)');
 if(k!=='rock')ok(upAng(it)<.2,label+': em pé ('+(upAng(it)*57.3).toFixed(0)+'°)');
 const c=contact(it);console.log('  '+label+' contato: min',c.min.toFixed(2),'pontas',c.tipErr.map(x=>x.toFixed(2)).join(' '),'polegar',c.thumb.toFixed(2),'palma',c.palm.toFixed(2));
 ok(c.pen===0&&c.min>-.25,label+': nenhum dedo atravessa');
 ok(c.tipErr.every(x=>Math.abs(x)<.35)&&Math.abs(c.palm)<.2,label+': dedos e palma encostam (não flutua)');
 ok(Math.abs(c.thumb)<.4,label+': polegar do outro lado, encostado');
 // move across screen while holding
 let me=0,mj=0;prev=it.o.position.clone();for(let i=0;i<25;i++){ev('pointermove',s.x+i*12,s.y+i*4);step(1);me=Math.max(me,objGrip(it).distanceTo(gripW()));mj=Math.max(mj,it.o.position.distanceTo(prev));prev.copy(it.o.position)}
 ok(me<.03&&mj<2.5,label+': arrastando, continua preso na mão ('+me.toFixed(3)+' m)');
 step(40);const sx=s.x+24*12,sy=s.y+24*4;
 const hp=it.o.position.clone(),fh=G.hand.fc[1];ev('pointerup',sx,sy);step(1);const d1=it.o.position.distanceTo(hp),f1=G.hand.fc[1];let fo=[];for(let i=0;i<20;i++){step(1);fo.push(G.hand.fc[1])}
 ok(d1<.3&&it.st!=='held',label+': ao soltar, cai de onde estava ('+d1.toFixed(2)+' m)');
 const tc=G.hand.tc,mono2=fo.slice(0,10).every((x,i)=>!i||x<=fo[i-1]+1e-4);ok(f1>fh*.75&&mono2&&Math.min(...fo)<Math.max(.4,tc+.08),label+': mão abre suave ('+fo.map(x=>x.toFixed(2)).join(',')+' tc '+tc+' '+fh.toFixed(2)+' → '+f1.toFixed(2)+' → '+fo[19].toFixed(2)+')');
 step(240);return it}
G.S.wood=60;
const tr=test('tree','árvore',1.5);if(tr)ok(tr.st==='idle'&&Math.abs(tr.o.rotation.z)<.05&&Math.abs(tr.o.rotation.x)<.05,'árvore solta parada replanta em pé');
const vl=test('vill','aldeão',1);if(vl)ok(!['dizzy','held','fly'].includes(vl.st),'aldeão solto devagar fica bem ('+vl.st+')');
test('rock','pedra',.3);
// tree held: roll means trunk vertical; rock: palm down
// fire ball
{G.S.faith=200;$('go');const b=w.document.querySelector('[data-m=fire]');b.onclick();const s=G.toScreen(G.camS.t.clone().setY(G.getH(G.camS.t.x,G.camS.t.z)));ev('pointermove',s.x,s.y);step(5);ev('pointerdown',s.x,s.y);step(60);const f=G.hand.held;
 ok(f&&f.k==='fire'&&objGrip(f).distanceTo(gripW())<.03,'bola de fogo segura na mão fechada');const c=f&&contact(f);if(c){const gc=G.hand.gc,fc=G.hand.fc,rv=f.o.scale.x*1.1;console.log('  fogo contato',c.min.toFixed(2),'pontas',c.tipErr.map(x=>x.toFixed(2)).join(' '),'palma',c.palm.toFixed(2),'curl',fc.map(x=>x.toFixed(2)).join(' '),'zc',gc.zc.toFixed(2),'raio visto',rv.toFixed(2));
 ok(c.pen===0,'nenhum dedo atravessa a bola de fogo');
 ok(Math.min(...fc)>.9,'bola de fogo: dedos bem dobrados, mão fechada como na pedra');
 ok(gc.zc>-1.7,'bola de fogo: encaixe perto da palma, não no limite da busca');
 ok(Math.abs(c.palm)<.15&&c.tipErr.every(x=>Math.abs(x)<.35),'bola de fogo: palma e pontas encostam (não presa só pelas pontas)');
 ok(Math.abs(rv-gc.r)<.08,'bola de fogo: tamanho na mão bate com a pegada ('+rv.toFixed(2)+' m)')}
 const flight=(lab,mv)=>{const f=G.hand.held;const sc=[];if(mv){for(let i=1;i<=6;i++){ev('pointermove',s.x+i*60,s.y);step(1)}ev('pointerup',s.x+360,s.y)}else ev('pointerup',s.x,s.y);
  for(let i=0;i<120&&G.items.includes(f);i++){step(1);if(G.items.includes(f))sc.push(f.o.scale.x)}
  const late=sc.slice(15),jmp=Math.max(0,...sc.slice(1).map((x,i)=>Math.abs(x-sc[i])));console.log('  fogo '+lab+': quadros no voo',sc.length,'escala',sc.slice(0,16).map(x=>x.toFixed(2)).join(' '));
  ok(sc.length>15&&late.length&&Math.min(...late)>.9,'bola de fogo '+lab+': no voo volta ao tamanho normal em ~0,25 s');
  if(mv)ok(late.length>30&&Math.max(...late)-Math.min(...late)>.05,'bola de fogo '+lab+': pulsação volta no voo');
  ok(jmp<.12,'bola de fogo '+lab+': cresce sem salto ('+jmp.toFixed(3)+')')};
 flight('jogada',true);step(200);
 G.S.faith=200;b.onclick();ev('pointermove',s.x,s.y);step(5);ev('pointerdown',s.x,s.y);step(60);ok(G.hand.held&&G.hand.held.k==='fire'&&Math.abs(G.hand.held.o.scale.x-.6)<.04,'bola de fogo de novo na mão, pequena');flight('largada',false);step(200)}
// after release everything back to normal hand: tip at hand.p
step(60);G.hand.g.updateMatrixWorld(true);ok(G.hand.hb===0&&G.hand.gc===null,'depois de soltar, a mão volta ao normal');
ok(errs.length===0,'nenhum erro no console ('+errs.length+')');
console.log(fails?'FALHOU '+fails:'TUDO OK');
