const test = require("node:test");
const assert = require("node:assert/strict");
const { simular, resumir, chanceHomem, calibrar, filhosEsperados } = require("../ferramentas/familias");

test("a compensação é simétrica e não ultrapassa 35–65%", () => {
  assert.equal(chanceHomem(0, 0), 0.5);
  assert.equal(chanceHomem(8, 8), 0.5);
  assert.equal(chanceHomem(6, 4), 0.4);
  assert.equal(chanceHomem(10, 0), 0.35);
  assert.equal(chanceHomem(0, 10), 0.65);
});

test("calibração da família de referência e duração do ciclo", () => {
  assert.equal(filhosEsperados(1, 11), 0);
  assert.equal(filhosEsperados(1, 28), 1);
  assert.equal(filhosEsperados(1, 29), 2);
  for (const meta of [0.5, 2.2, 3.5, 5]) {
    assert.ok(Math.abs(filhosEsperados(calibrar(meta)) - meta) < 0.05);
  }
});

test("nascimentos naturais independem de incentivo e reservam vaga", () => {
  const r = simular({ obra: 0, intervalo: 1, minutos: 40 });
  assert.equal(r.curva[11], 16);
  assert.equal(r.curva[12], 21);
  assert.equal(r.nascidos, 5);
  assert.equal(r.reservas, 0);
  assert.equal(simular({ intervalo: 1, minutos: 1 }).reservas, 5);
});

test("incentivo de uma casa usa o mesmo casal e respeita a recuperação", () => {
  const r = simular({ incentivos: 1, acelerado: 1, intervalo: Infinity, minutos: 29 });
  assert.equal(r.curva[12], 17);
  assert.equal(r.curva[28], 17);
  assert.equal(r.curva[29], 18);
});

test("ajuda espontânea cobre escassez e reduz tempo sem tarefa", () => {
  const opcoes = { minutos: 120, agricultores: 0.1, intervalo: Infinity };
  const livre = simular(opcoes);
  const sem = simular({ ...opcoes, ajuda: false });
  assert.equal(livre.primeiraFome, null);
  assert.equal(sem.primeiraFome, 21);
  assert.ok(livre.ajudaram > 0 && livre.ocioso < sem.ocioso);
  assert.equal(sem.ajudaram, 0);
});

test("sem alimento não inicia nova gestação, mas honra reservas", () => {
  const r = simular({ rendimento: 0, intervalo: 1, minutos: 45 });
  assert.equal(r.primeiraFome, 11);
  assert.equal(r.nascidos, 8);
  assert.equal(r.reservas, 0);
});

test("migração não ocupa vagas reservadas e gerações fecham o balanço", () => {
  for (const obra of [0, 3, 10]) {
    const r = simular({ migracao: 30, obra, incentivos: 4 });
    assert.equal(r.curva.at(-1), 16 + r.nascidos + r.imigrantes - r.mortes);
    assert.ok(r.mortes >= 16);
    assert.ok(r.curva.every((n,t) => n <= 21 + (obra ? 3 * Math.floor(t/obra) : 0)));
    assert.equal(r.chegada[20], r.curva.findIndex(n => n >= 20));
  }
});

test("resultados reproduzíveis e marcos não atingidos", () => {
  const r = resumir({ obra: 0 }, 3);
  assert.deepEqual(r, resumir({ obra: 0 }, 3));
  assert.deepEqual(r.marcos[1], { minuto: null, casos: 0 });
});
