// Integridade das malhas. A avaliação do estilo continua sendo visual.
const assert = require('node:assert/strict');
const fs = require('node:fs');
const THREE = require('three');
const html = fs.readFileSync(process.argv[2], 'utf8').replace(/<script[\s\S]*?<\/script>/g, '');
const w = require('./test_window')(html);
class Renderer {
  constructor() { this.shadowMap = {}; }
  setPixelRatio() {}
  setSize() {}
  render(scene) { scene.updateMatrixWorld(true); }
}
const ctx = new Proxy({}, {
  get(obj, key) {
    if (key in obj) return obj[key];
    if (key === 'createRadialGradient' || key === 'createLinearGradient') return () => ({addColorStop() {}});
    return () => {};
  }
});
w.HTMLCanvasElement.prototype.getContext = () => ctx;
const frame = [];
w.THREE = {...THREE, WebGLRenderer: Renderer};
Object.assign(globalThis, {
  window: w, document: w.document, THREE: w.THREE, innerWidth: 1280, innerHeight: 800,
  devicePixelRatio: 1, matchMedia: () => ({matches: false}),
  requestAnimationFrame: f => frame.push(f), addEventListener: w.addEventListener.bind(w)
});
new Function(fs.readFileSync(process.argv[3], 'utf8'))();
frame.shift()(performance.now()+16);
const {blds, items, hand, tutu, setBuild} = w.__g;
const seen = new Set();
function checkMesh(obj) {
  if (!obj.isMesh || seen.has(obj.geometry)) return;
  const geo = obj.geometry;
  seen.add(geo);
  for (const [key, attr] of Object.entries(geo.attributes)) {
    assert.equal(attr.count, geo.attributes.position.count, key + ' incompleto');
    assert(attr.array.every(Number.isFinite), key + ' inválido');
  }
  if (geo.index) assert(geo.index.array.every(i => i < geo.attributes.position.count));
  if (Array.isArray(obj.material)) {
    for (const group of geo.groups) assert(obj.material[group.materialIndex], 'material ausente');
  }
}
hand.g.parent.traverse(checkMesh);
for (const k of ['house', 'shrine', 'totem']) {
  setBuild(k);
  const ghost = w.__g.ghost;
  checkMesh(ghost);
  const half = {house: 2.65/Math.SQRT2, shrine: 1.8, totem: 1.5}[k];
  for (const axis of ['hx','hz']) assert(Math.abs(ghost.userData.fp[axis]-half)<.0001, k+' alterou o lote');
}
setBuild(null);
for (const b of blds.filter(b => b.k === 'house')) {
  assert(Math.abs(b.fp.hx-b.fp.hz)<.0001);
  assert(b.o.geometry.groups.some(g => b.o.material[g.materialIndex].map), 'casa sem textura');
}
assert(Math.abs(blds.find(b => b.k === 'store').fp.hz-2.89560)<.0001);
console.log('PASS modelos, atributos, materiais e espaço ocupado pelas construções');

const trees = items.filter(i => i.k === 'tree');
for (const kind of [0,1,2,3]) {
  const group = trees.filter(i => i.sp === kind);
  assert(group.length && group.every(i => i.o.geometry === group[0].o.geometry));
  assert(group[0].o.material.map && group[0].o.material.alphaTest>0);
}
assert(tutu.fur.map && tutu.eyes.length===2 && tutu.legs.length===2 && tutu.arms.length===2);
assert(tutu.head.parent===tutu.body && tutu.tail.parent===tutu.body);
console.log('PASS quatro espécies com malhas compartilhadas, pelagem e articulações do Tutu');

// Comparar os vértices deformados com as pontas dos ossos detecta dedos sobrepostos
// mesmo que todos os pontos de contato da simulação ainda estejam corretos.
const fingers = [];
hand.g.traverse(m => { if (m.isSkinnedMesh) fingers.push(m); });
assert.equal(fingers.length, 4);
for (const curl of [0,1.25]) {
  for (const finger of fingers) {
    const [root, joint] = finger.skeleton.bones;
    root.rotation.x = -.85*curl;
    joint.rotation.x = -1.05*curl;
    hand.g.updateMatrixWorld(true);
    const tip = joint.localToWorld(new THREE.Vector3(0,-.014,joint.position.z*.705));
    const positions = finger.geometry.attributes.position;
    const vertex = new THREE.Vector3();
    let nearest = Infinity;
    for (let i=0; i<positions.count; i++) {
      vertex.fromBufferAttribute(positions,i);
      finger.boneTransform(i,vertex).applyMatrix4(finger.matrixWorld);
      nearest = Math.min(nearest,vertex.distanceTo(tip));
    }
    assert(nearest < .01, 'a malha do dedo não acompanha a falange');
  }
}
console.log('PASS dedos alinhados à mão aberta e fechada');
console.log('TUDO OK');
