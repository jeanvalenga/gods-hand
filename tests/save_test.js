// 1.7: salvar o jogo + aviso sem WebGL. Uso: node save_test.js ../src/index.html game.js
const fs=require('fs'),os=require('os'),path=require('path'),{JSDOM}=require('jsdom'),cp=require('child_process');
const PH=process.argv[4]||'a',SAVEF=path.join(os.tmpdir(),'gh_save_test.json'),EXPF=path.join(os.tmpdir(),'gh_save_expect.json');
const html=fs.readFileSync(process.argv[2],'utf8').replace(/<script[\s\S]*?<\/script>/g,'');
const dom=new JSDOM(html,{pretendToBeVisual:true});const w=dom.window;
const THREE=require('three');
class FakeRen{constructor(){if(PH==='nogl')throw new Error('Error creating WebGL context.');this.shadowMap={};this.domElement=w.document.createElement('canvas')}setPixelRatio(){}setSize(){}render(s,c){s.updateMatrixWorld()}}
const T=Object.assign({},THREE,{WebGLRenderer:FakeRen});
w.HTMLCanvasElement.prototype.getContext=function(){return new Proxy({},{get:(t,k)=>(k==='createRadialGradient'||k==='createLinearGradient')?()=>({addColorStop(){}}):(typeof k==='string'&&/^(fill|begin|move|bezier|line|close|arc|stroke|quadratic|save|restore|translate|rotate|scale|ellipse)/.test(k)?()=>{}:k==='measureText'?()=>({width:10}):k==='getImageData'?()=>({data:new Uint8ClampedArray(4)}):k==='createImageData'?(a,b)=>({data:new Uint8ClampedArray(a*b*4)}):k==='canvas'?{width:64,height:64}:()=>{})})};
w.HTMLCanvasElement.prototype.setPointerCapture=()=>{};w.HTMLCanvasElement.prototype.toDataURL=()=>'data:,';
w.matchMedia=q=>({matches:/hover:hover/.test(q)});
let rafs=[];w.requestAnimationFrame=f=>rafs.push(f);
let NOW=0;const perf={now:()=>NOW};const g=globalThis;
const store=new Map();let reloaded=0;
if(PH==='b')store.set('godshand-save-v1',fs.readFileSync(SAVEF,'utf8'));
if(PH==='bad')store.set('godshand-save-v1','{"v":1,"it":[{"k":"t"');
g.localStorage={getItem:k=>store.has(k)?store.get(k):null,setItem:(k,v)=>store.set(k,String(v)),removeItem:k=>store.delete(k)};
g.location={reload:()=>reloaded++};
Object.assign(g,{window:w,document:w.document,innerWidth:1280,innerHeight:800,devicePixelRatio:1,matchMedia:w.matchMedia,requestAnimationFrame:w.requestAnimationFrame,addEventListener:w.addEventListener.bind(w),getComputedStyle:w.getComputedStyle});
Object.defineProperty(g,'performance',{value:perf,configurable:true,writable:true});
w.THREE=T;g.THREE=T;
const js=fs.readFileSync(process.argv[3],'utf8');
const errs=[];w.console.error=(...a)=>errs.push(a.join(' '));
let fails=0;const ok=(c,m)=>{console.log((c?'PASS ':'FAIL ')+'['+PH+'] '+m);if(!c)fails++};
const $=id=>w.document.getElementById(id);
if(PH==='nogl'){let thrown=null;try{new Function(js)()}catch(e){thrown=e}
 ok(!!thrown,'sem WebGL o jogo para de carregar em vez de seguir quebrado');ok($('go').disabled&&$('go').textContent==='Sem 3D neste navegador','botão mostra "Sem 3D neste navegador" (não fica travado no carregando)');
 const p=w.document.querySelector('#intro .nogl');ok(!!p&&/WebGL/.test(p.textContent)&&/Chrome/.test(p.textContent),'mensagem explica o que houve e o que tentar: '+(p&&p.textContent.slice(0,60)));process.exit(fails?1:0)}
new Function(js)();
const step=(n,dt=16)=>{for(let i=0;i<n;i++){NOW+=dt;const fs2=rafs;rafs=[];fs2.forEach(f=>f(NOW))}};
const G=w.__g,V=THREE.Vector3,cv=$('c');const ev=(t,x,y,id=1)=>{const e=new w.MouseEvent(t,{clientX:x,clientY:y,button:0});e.pointerId=id;cv.dispatchEvent(e)};
const K='godshand-save-v1',r2=v=>Math.round(v*100)/100,near=(a,b,e=.06)=>Math.abs(a-b)<=e;
if(PH==='bad'){step(30);ok(!store.has(K)&&reloaded===1,'jogo salvo estragado: apaga e recarrega do zero (não trava)');ok(!G.SAVE.loaded&&$('go').textContent==='Começar'&&$('reset').hidden,'tela inicial volta ao normal');ok(errs.length===0,'sem erros no console');process.exit(fails?1:0)}
const facts=()=>{const its=G.items.filter(i=>['tree','rock','vill'].includes(i.k));const trees=its.filter(i=>i.k==='tree'),rocks=its.filter(i=>i.k==='rock'),vills=its.filter(i=>i.k==='vill');
 const B0=G.blds.length-G.snapGame().bl.length;
 return{nT:trees.length,nF:trees.filter(t=>t.st==='fallen').length,nR:rocks.length,nV:vills.length,
  tp:trees.filter((_,i)=>i%25===0).map(t=>[r2(t.o.position.x),r2(t.o.position.z),r2(t.o.position.y),r2(t.o.rotation.y),r2(t.o.scale.y)]).sort((a,b)=>a[0]-b[0]||a[1]-b[1]),
  rp:rocks.map(t=>[r2(t.o.position.x),r2(t.o.position.z)]).sort((a,b)=>a[0]-b[0]||a[1]-b[1]),vh:vills.map(v=>[r2(v.home.x),r2(v.home.z)]).sort((a,b)=>a[0]-b[0]||a[1]-b[1]),
  bl:G.blds.slice(B0).map(b=>({k:b.k,x:r2(b.x),z:r2(b.z),ry:r2(b.ry),site:!!b.site,w:b.site?r2(b.work):0,v:b.o.geometry.userData.v,gi:G.blds.findIndex(c=>c.o.geometry===b.o.geometry)})),B0,
  nRd:G.ROADS.length,rd:G.ROADS.filter(r=>r.isRoad).map(r=>({a:[r2(r.a.x),r2(r.a.z)],b:[r2(r.b.x),r2(r.b.z)],site:!!r.site,w:r.site?r2(r.work):0})),deco:G.DECO.filter(d=>d.gone).length,
  S:{wood:G.S.wood,stone:G.S.stone,faith:r2(G.S.faith),align:r2(G.S.align)},q:[G.qs.a.i,G.qs.a.n,G.qs.d.i,G.qs.d.n],lvl:G.lvl,
  tu:[r2(G.tutu.p.x),r2(G.tutu.p.z),r2(G.tutu.kind)],cam:[r2(G.camS.t.x),r2(G.camS.t.z),r2(G.camS.dDist),r2(G.camS.dYaw)]}};
if(PH==='a'){
 step(5);ok(!store.has(K),'antes de começar não salva nada');ok($('go').textContent==='Começar'&&$('reset').hidden&&$('saveInfo').hidden,'sem jogo salvo: tela inicial normal, sem "Começar do zero"');ok(w.getComputedStyle($('reset')).display==='none'&&w.getComputedStyle($('saveInfo')).display==='none','"Começar do zero" e o aviso ficam realmente escondidos (o estilo não fura o hidden)');
 $('go').onclick();step(300);
 store.clear();w.dispatchEvent(new w.Event('pagehide'));ok(store.has(K),'salva ao fechar a aba (pagehide)');
 store.clear();Object.defineProperty(w.document,'hidden',{value:true,configurable:true});w.document.dispatchEvent(new w.Event('visibilitychange'));ok(store.has(K),'salva ao trocar de aba ou minimizar');Object.defineProperty(w.document,'hidden',{value:false,configurable:true});
 store.clear();step(60*8);ok(!store.has(K),'não fica salvando a cada quadro');step(60*8);ok(store.has(K),'salva sozinho a cada ~15 s');
 G.S.wood=300;G.S.stone=100;
 const buildAt=(k,opt,skip=0)=>{for(let a=skip;a<80;a++){const x=G.VIL.x+Math.cos(a*.9)*(20+a*.5),z=G.VIL.z+Math.sin(a*.9)*(20+a*.5);if(!G.canBuild(x,z))continue;G.camS.t.set(x,0,z);step(30);const s=G.toScreen(new V(x,G.getH(x,z),z));G.setBuild(k,opt);step(2);ev('pointermove',s.x,s.y);step(3);const nb=G.blds.length;ev('pointerdown',s.x,s.y);ev('pointerup',s.x,s.y);step(2);G.setBuild(null);if(G.blds.length>nb)return[G.blds[G.blds.length-1],a]}return[null,0]};
 const [h1,a1]=buildAt('house');ok(!!h1,'casa nova construída');
 const H0=G.blds.find(b=>b.k==='house');const [h2,a2]=buildAt('house',{geo:H0.o.geometry,ry:.7},a1+1);ok(!!h2&&h2.o.geometry===H0.o.geometry,'cópia (molde) de uma casa da vila construída');
 let r1=null;for(const u of[-40,-20,20,40])for(const sg of[1,-1]){if(r1)break;const a=G.snapEnd(G.tw(u,sg*2.4)),b=G.tw(u,sg*22);const res=G.makeRoad(a,b);if(res.ok)r1=res.road}
 ok(!!r1,'estrada nova');G.finishSites();step(30);
 const [sh,a3]=buildAt('shrine',undefined,a2+1);ok(!!sh&&sh.site,'santuário em obra');
 let r2d=null;for(const u of[-36,-16,16,36])for(const sg of[-1,1]){if(r2d)break;const a=G.snapEnd(G.tw(u,sg*2.4)),b=G.tw(u,sg*18);const res=G.makeRoad(a,b);if(res.ok)r2d=res.road}
 ok(!!r2d,'estrada em obra');G.items.forEach(i=>{if(i.job)i.job=null});step(1);if(sh)sh.work=sh.need*.4;if(r2d)r2d.work=r2d.need*.5;
 const trees=G.items.filter(i=>i.k==='tree'&&i.st==='idle');const tf=trees[3];tf.st='fallen';tf.o.rotation.z=1.4;tf.o.position.y=G.getH(tf.o.position.x,tf.o.position.z)+.5;
 const tg=trees[7];tg.grow=.5;tg.o.scale.copy(tg.base).multiplyScalar(.875);tg.st='idle';
 G.items.find(i=>i.k==='rock').o.position.set(G.VIL.x+3,G.getH(G.VIL.x+3,G.VIL.z+30)+.3,G.VIL.z+30);
 G.tutu.p.set(G.VIL.x+8,0,G.VIL.z-6);G.tutu.tgt.copy(G.tutu.p);G.tutu.kind=.4;G.S.align=30;G.S.faith=55;G.qs.a.i=1;G.qs.a.n=1;G.camS.t.set(G.VIL.x+12,0,G.VIL.z+4);G.camS.dDist=95;G.camS.dYaw=1.1;
 G.S.wood=77;G.S.stone=33;step(1);
 w.dispatchEvent(new w.Event('pagehide'));const raw=store.get(K);ok(raw.length<120000,'tamanho do jogo salvo: '+(raw.length/1024).toFixed(0)+' KB');
 fs.writeFileSync(SAVEF,raw);const F=facts();F.el=JSON.parse(raw).el;fs.writeFileSync(EXPF,JSON.stringify(F));
 ok(errs.length===0,'sem erros no console ('+errs.slice(0,2).join(' | ')+')');
 console.log('  salvo:',F.nT,'árvores',F.nR,'pedras',F.nV,'aldeões',F.bl.length,'construções novas',F.rd.length,'estradas novas');
 let child=0;for(const ph of['b','bad','nogl']){try{cp.execFileSync(process.execPath,[__filename,process.argv[2],process.argv[3],ph],{stdio:'inherit'})}catch(e){child++}}
 console.log(fails||child?`FALHOU ${fails+child}`:'TUDO OK');process.exit(fails||child?1:0)}
if(PH==='b'){const E=JSON.parse(fs.readFileSync(EXPF,'utf8'));const F=facts();step(5);
 ok(w.getComputedStyle($('reset')).display!=='none','com jogo salvo, "Começar do zero" aparece de verdade');ok($('go').textContent==='Continuar'&&!$('reset').hidden&&!$('saveInfo').hidden,'com jogo salvo: botão "Continuar", aviso de jogo carregado e "Começar do zero"');

 ok(F.nT===E.nT&&F.nF===E.nF&&F.nR===E.nR&&F.nV===E.nV,`mesmas quantidades: árvores ${F.nT}/${E.nT}, deitadas ${F.nF}/${E.nF}, pedras ${F.nR}/${E.nR}, aldeões ${F.nV}/${E.nV}`);
 ok(JSON.stringify(F.tp)===JSON.stringify(E.tp),'árvores no mesmo lugar, mesma altura, giro e tamanho');
 ok(JSON.stringify(F.rp)===JSON.stringify(E.rp),'pedras no mesmo lugar (incluindo a que foi movida)');ok(JSON.stringify(F.vh)===JSON.stringify(E.vh),'cada aldeão com a mesma casa');
 const fl=G.items.filter(i=>i.k==='tree'&&i.st==='fallen');ok(fl.some(t=>near(t.o.rotation.z,1.4)),'árvore deitada continua deitada');ok(G.items.some(i=>i.k==='tree'&&near(i.grow??1,.5)),'árvore crescendo continua crescendo de onde parou');
 ok(F.B0===E.B0&&JSON.stringify(F.bl.map(b=>[b.k,b.x,b.z,b.ry,b.site,b.w]))===JSON.stringify(E.bl.map(b=>[b.k,b.x,b.z,b.ry,b.site,b.w])),'construções novas no mesmo lugar, mesmo giro, obra no mesmo ponto: '+F.bl.map(b=>b.k+(b.site?'(obra '+b.w+')':'')).join(', '));
 ok(F.bl.every((b,i)=>b.k!=='house'||(E.bl[i].gi<E.B0?b.gi===E.bl[i].gi:b.v===E.bl[i].v)),'casas com a mesma cor (a cópia igual à casa de origem)');
 const sh=G.blds.find(b=>b.site);f=sh.work/sh.need,e=f-1;ok(sh&&sh.plan&&near(sh.rise,f,.01)&&near(sh.o.scale.y,Math.max(.01,1+2.70158*e*e*e+1.70158*e*e),.01),'obra aparece como obra, com a planta e na altura do progresso');
 ok(F.nRd===E.nRd&&JSON.stringify(F.rd)===JSON.stringify(E.rd),'estradas novas iguais, a em obra continua em obra');ok(F.deco===E.deco,'enfeites embaixo das estradas continuam sumidos ('+F.deco+')');
 ok(JSON.stringify(F.S)===JSON.stringify(E.S),'madeira, pedra, fé e alinhamento iguais '+JSON.stringify(F.S));ok(JSON.stringify(F.q)===JSON.stringify(E.q)&&F.lvl===E.lvl,'missões e nível iguais');
 ok(JSON.stringify(F.tu)===JSON.stringify(E.tu),'Tutu no mesmo lugar e com o mesmo jeito');ok(JSON.stringify(F.cam)===JSON.stringify(E.cam),'câmera onde estava');
 step(5);$('go').onclick();step(2);ok(near(NOW/1000-G.S.t0,E.el,.2),'tempo de jogo continua contando de onde parou ('+(NOW/1000-G.S.t0).toFixed(1)+' s)');ok($('saveInfo').hidden,'aviso de carregado some ao continuar');
 const sh2=G.blds.find(b=>b.site),w0=sh2.work;step(60*20);ok(sh2.work>w0||!sh2.site,'aldeões voltam a trabalhar na obra salva');
 ok(errs.length===0,'sem erros no console ('+errs.slice(0,2).join(' | ')+')');
 $('bHelp').onclick();ok(!$('reset').hidden,'"Começar do zero" também aparece no menu de ajuda durante o jogo');
 $('reset').onclick();ok(/Clique de novo/.test($('reset').textContent)&&store.has(K)&&reloaded===0,'primeiro clique só pede confirmação');
 $('reset').onclick();ok(!store.has(K)&&reloaded===1,'segundo clique apaga o jogo salvo e recomeça');w.dispatchEvent(new w.Event('pagehide'));ok(!store.has(K),'depois de apagar não salva de novo ao fechar');
 process.exit(fails?1:0)}
