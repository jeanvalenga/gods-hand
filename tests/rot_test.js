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
const V=THREE.Vector3,cv=$('c');const ev=(t,x,y,id=1,extra={})=>{const e=new w.MouseEvent(t,{clientX:x,clientY:y,button:0});e.pointerId=id;Object.assign(e,extra);cv.dispatchEvent(e)};
const scr=(x,z)=>G.toScreen(new V(x,G.getH(x,z),z));const D=a=>a*180/Math.PI;const nrm=a=>((a%(2*Math.PI))+2*Math.PI)%(2*Math.PI);const adiff=(a,b)=>Math.abs(((a-b)%(2*Math.PI)+3*Math.PI)%(2*Math.PI)-Math.PI);
const wheel=(dy,mode=0)=>{const e=new w.WheelEvent('wheel',{deltaY:dy,deltaMode:mode,cancelable:true});cv.dispatchEvent(e)};
const key=k=>w.dispatchEvent(new w.KeyboardEvent('keydown',{key:k}));
let lot=null;for(const l of G.LOTS.filter(l=>!l.used)){const bx=l.x-Math.sin(l.ry)*1.6,bz=l.z-Math.cos(l.ry)*1.6,f=G.face(bx,bz);if([0,1,-1,-2,-3,3].every(k=>G.canBuild(bx,bz,f+k*Math.PI/12,{cx:0,cz:0,hx:1.88,hz:1.88})&&G.canBuild(bx,bz,f+k*Math.PI/4,{cx:0,cz:0,hx:1.88,hz:1.88}))){lot={x:bx,z:bz,ry:f};break}}console.log('lot',!!lot);G.S.wood=60;G.camS.t.set(lot.x,0,lot.z);step(90);
$('bHouse').onclick();step(2);const sc=scr(lot.x,lot.z);ev('pointermove',sc.x,sc.y);step(3);
const auto=G.ghost.rotation.y;ok(adiff(auto,lot.ry)<.02&&G.bRot===null,'sem girar, o molde fica automático de frente pra rua ('+D(auto).toFixed(0)+'°)');
const d0=G.camS.dDist;wheel(-100);step(2);const r1=G.ghost.rotation.y;ok(adiff(r1,auto+Math.PI/12)<.01&&G.camS.dDist===d0,'roda do mouse gira o molde 15° e não dá zoom: '+D(r1-auto).toFixed(1));
wheel(100);wheel(100);step(2);ok(adiff(G.ghost.rotation.y,auto-Math.PI/12)<.01,'roda pro outro lado gira de volta');
for(let i=0;i<10;i++)wheel(12);step(2);ok(adiff(G.ghost.rotation.y,auto-Math.PI/6)<.01,'trackpad (passinhos) acumula até um passo');
wheel(-3,1);step(1);ok(adiff(G.ghost.rotation.y,auto-Math.PI/12)<.01,'roda em linhas (Firefox) também gira');
const y0=G.camS.dYaw;key('q');step(5);ok(adiff(G.ghost.rotation.y,auto)<.01&&G.camS.dYaw===y0,'Q gira o molde e não a câmera');
key('e');key('e');key('e');step(5);ok(adiff(G.ghost.rotation.y,auto-Math.PI/4)<.01&&G.camS.dYaw===y0,'E gira pro outro lado (3 toques = -45°)');
// moving keeps chosen rotation
const sc2=scr(lot.x+3,lot.z+2);ev('pointermove',sc2.x,sc2.y);step(3);ok(adiff(G.ghost.rotation.y,auto-Math.PI/4)<.01,'mexer o molde mantém a rotação escolhida');
ev('pointermove',sc.x,sc.y);step(3);
// mobile buttons
$('bRotL').onclick();step(2);ok(adiff(G.ghost.rotation.y,auto)<.01&&G.camS.dYaw===y0,'botão de girar (celular) gira o molde 45° quando tem molde na mão');
ok($('bRotL').getAttribute('aria-label').includes('construção'),'botão avisa que gira a construção');
$('bRotR').onclick();step(2);const want=G.ghost.rotation.y;
// build
console.log('why',JSON.stringify(G.buildWhy(lot.x,lot.z,want,G.ghost.userData.fp)),JSON.stringify(G.ghost.userData.fp));const nb=G.blds.length;ev('pointerdown',sc.x,sc.y);ev('pointerup',sc.x,sc.y);step(3);const b=G.blds[G.blds.length-1];
ok(G.blds.length===nb+1&&adiff(b.ry,want)<.01&&adiff(b.o.rotation.y,want)<.01,'casa construída na rotação escolhida: '+D(nrm(b.ry)).toFixed(0)+'° (automático seria '+D(nrm(auto)).toFixed(0)+'°)');
ok(adiff(b.ry,auto)>.5,'não ficou virada pro automático');
const BH=b,WANT=want;
ok($('bRotL').getAttribute('aria-label')==='Girar para a esquerda','fora do modo construir, botão volta a girar a câmera');
$('bRotL').onclick();step(2);ok(G.camS.dYaw!==y0,'botão gira a câmera sem molde');
wheel(100);step(2);ok(G.camS.dDist!==d0,'roda volta a dar zoom sem molde');
key('q');step(3);w.dispatchEvent(new w.KeyboardEvent('keyup',{key:'q'}));
// new build mode starts automatic again
$('bShrine').onclick&&(G.S.stone=20);$('bShrine').onclick();step(2);ok(G.bRot===null,'novo molde começa automático de novo');
wheel(-100);step(2);ok(G.bRot!==null,'santuário também gira');w.dispatchEvent(new w.KeyboardEvent('keydown',{key:'Escape'}));step(2);
// road mode: wheel still zooms
$('bRoad').onclick();step(2);const d1=G.camS.dDist;wheel(100);step(2);ok(G.camS.dDist!==d1,'no modo estrada a roda continua dando zoom');w.dispatchEvent(new w.KeyboardEvent('keydown',{key:'Escape'}));step(2);
// stuck pointer bug
{const c=scr(G.camS.t.x,G.camS.t.z);ev('pointermove',640,400);ev('pointerdown',640,400,7);step(2);ok(G.ptr.size===1,'toque registrado');
 w.dispatchEvent(new w.Event('blur'));step(2);ok(G.ptr.size===0&&G.mode===null,'perder o foco limpa os toques presos');
 ev('pointerdown',640,400,8);step(2);cv.dispatchEvent(Object.assign(new w.Event('lostpointercapture'),{pointerId:8}));step(2);ok(G.ptr.size===0&&G.mode===null,'lostpointercapture limpa o toque');
 // stale entry without any event: next primary pointerdown recovers instead of becoming pinch
 G.ptr.set(99,{x:10,y:10});ev('pointerdown',640,400,9);step(2);ok(G.mode!=='pinch'&&G.ptr.size===1,'toque preso não vira pinça no próximo clique: modo '+G.mode);ev('pointerup',640,400,9);step(2);
 // grab works after
 const tr=G.items.find(i=>i.k==='rock'&&i.st==='idle');G.camS.t.set(tr.o.position.x,0,tr.o.position.z);step(120);const s=G.toScreen(tr.o.position.clone().setY(tr.o.position.y+.35));
 ev('pointermove',s.x,s.y,10);step(20);ev('pointerdown',s.x,s.y,10);step(5);ok(G.hand.held===tr,'depois disso a mão pega de novo');ev('pointerup',s.x,s.y,10);step(30);
 ev('pointerdown',600,420,11);w.dispatchEvent(new w.Event('blur'));step(2);ok(!G.hand.held&&G.ptr.size===0,'blur segurando: solta e limpa');}
step(200);ok(errs.length===0,'sem erros no console '+errs.slice(0,3).join(' | '));
{let n=0;for(;n<3000&&BH.site;n++)step(1);ok(!BH.site,'obra da casa girada ficou pronta ('+n+' quadros a mais)')}
setTimeout(()=>{const nv=G.items.filter(i=>i.k==='vill'&&i.home&&Math.hypot(i.home.x-BH.x,i.home.z-BH.z)<.1);const v=nv[0];const fx=BH.x+Math.sin(WANT)*2.4,fz=BH.z+Math.cos(WANT)*2.4;ok(v&&Math.hypot(v.o.position.x-fx,v.o.position.z-fz)<1.5,'aldeão novo nasceu na porta da casa girada');console.log(fails?`${fails} FALHA(S)`:'TUDO OK');process.exit(0)},1700);
