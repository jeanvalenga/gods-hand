const test = require("node:test");
const assert = require("node:assert/strict");
const { simular, resumir, CENARIOS } = require("../ferramentas/populacao.js");

test("Godot atual cria um morador por casa e preenche as vagas", () => {
  const { curva } = simular({ atual: true });
  assert.equal(curva[0], 16);
  assert.equal(curva[2], 21);
  assert.equal(curva[3], 22);
  assert.equal(curva[4], 24);
  assert.equal(curva[300], 321 - 2);
});

test("formação, gestação e recuperação de uma única reprodutora", () => {
  const { curva } = simular({ fixos: [1, 0], minutos: 29 });
  assert.equal(curva[11], 16);
  assert.equal(curva[12], 17);
  assert.equal(curva[28], 17);
  assert.equal(curva[29], 18);
});

test("sem profissão não há filhos e todos os fundadores envelhecem", () => {
  const r = simular({ reprodutores: 0 });
  assert.equal(r.nascidos, 0);
  assert.equal(r.mortes, 16);
});

test("vagas e alimento incluem a reserva para quem ainda vai nascer", () => {
  for (const minutos of [1, 10, 12, 15, 30, 70, 150, 300]) {
    for (const comida of [16, 17, 21, 25]) {
      const r = simular({ reprodutores: 8, casas: 0, comida, minutos });
      assert.ok(r.curva.at(-1) + r.reservas <= Math.min(21, comida));
    }
  }
});

test("novas gerações formam famílias e a contabilidade fecha", () => {
  const r = simular({ casas: Infinity, reprodutores: 4 });
  assert.ok(r.curva[300] > 150);
  assert.equal(r.curva[300], 16 + r.nascidos - r.mortes);
  assert.equal(r.chegada[150], r.curva.findIndex(n => n >= 150));
  assert.ok(simular({ infancia: 300 }).curva[300] < r.curva[300]);
});

test("pausa igual limita os dois parceiros, mesmo com titulares fixos", () => {
  for (const fixos of [[2, 0], [1, 1], [0, 2]]) {
    const r = simular({ fixos, pausaIgual: true, minutos: 28 });
    assert.equal(r.nascidos, 2);
  }
});

test("resultados reproduzíveis e marcos inalcançáveis explícitos", () => {
  const r = resumir(CENARIOS["Sem obras"], 5);
  assert.deepEqual(r, resumir({ casas: 0 }, 5));
  assert.ok(r.marcos.every(m => m.atingiram === 0 && m.minuto === null));
});
