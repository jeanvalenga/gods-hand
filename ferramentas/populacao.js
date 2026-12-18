// Estudo independente. Todos os tempos são minutos simulados em 1×.
"use strict";

const MARCOS = [40, 50, 100, 150, 300];
const CENARIOS = {
  "Godot atual": { atual: true },
  "Sem obras": { casas: 0 },
  "Uma casa / 10 min": { casas: 10 },
  "Uma casa / 3 min": {},
  "Comida para 80": { comida: 80 },
  "Um casal por vez": { reprodutores: 1 },
  "Quatro reprodutores": { reprodutores: 4 },
  "Pausa igual": { pausaIgual: true },
  "Pausa igual · 4": { pausaIgual: true, reprodutores: 4 },
  "Quatro · vagas livres": { casas: Infinity, reprodutores: 4 },
  "Dupla fixa · mista": { fixos: [1, 1] },
  "Dupla fixa · mulheres": { fixos: [2, 0] },
  "Dupla fixa · homens": { fixos: [0, 2] },
  "Dupla mista · pausa igual": { fixos: [1, 1], pausaIgual: true },
  "Dois homens · pausa igual": { fixos: [0, 2], pausaIgual: true },
  "Seis fixos · pausa igual": { fixos: [3, 3], pausaIgual: true },
};

function gerador(semente) {
  let estado = semente >>> 0;
  return () => {
    estado = (Math.imul(1664525, estado) + 1013904223) >>> 0;
    return estado / 4294967296;
  };
}

function simular({
  semente = 1, minutos = 300, casas = 3, comida = Infinity,
  reprodutores = 2, fixos = null, pausaIgual = false, atual = false,
  formar = 2, gestacao = 10, recuperacao = 5, bebe = 5, infancia = 15,
} = {}) {
  // Uma casa concluída a cada N minutos, sempre com três vagas.
  const vagas = t => casas === Infinity ? Infinity : 21 + (casas ? 3 * Math.floor(t / casas) : 0);
  const sorte = gerador(semente);
  const curva = [];
  const chegada = {};
  function registrar(t, total) {
    curva.push(total);
    for (const m of MARCOS) if (total >= m && chegada[m] == null) chegada[m] = t;
  }

  if (atual) {
    // Partida.gd e construcao.gd. Continuar logo após a vitória. Sem fome nem mortes.
    let total = 16, proximo = 12;
    for (let t = 0; t <= minutos; t++) {
      if (t && vagas(t) > vagas(t - 1)) total++;
      while (proximo <= 60 * t) {
        if (total < vagas(proximo / 60)) total++;
        proximo += 8 + 5 * sorte();
      }
      registrar(t, total);
    }
    return { curva, chegada };
  }

  const inteiro = (a, b) => a + Math.floor(sorte() * (b - a + 1));
  function pessoa(mulher, adulta) {
    const idosa = adulta + inteiro(108, 132);
    return { mulher, adulta, idosa, morte: idosa + inteiro(25, 35), livre: 0 };
  }
  let vivos = Array.from({ length: 16 }, (_, i) => pessoa(i % 2 === 0, -inteiro(0, 60)));
  let reservas = 0, mortes = 0, nascidos = 0;
  const partos = [];
  for (let t = 0; t <= minutos; t++) {
    const antes = vivos.length;
    vivos = vivos.filter(p => p.morte > t);
    mortes += antes - vivos.length;
    for (let i = 0; i < (partos[t] || 0); i++) {
      vivos.push(pessoa(sorte() < 0.5, t + bebe + infancia));
      reservas--;
      nascidos++;
    }
    registrar(t, vivos.length);

    // Sem fixos, cada dupla ocupa uma vaga profissional só durante a formação.
    // Com fixos, os primeiros adultos elegíveis de cada sexo exercem a
    // profissão até envelhecer, mesmo durante a gestação e a recuperação.
    const parto = t + formar + gestacao;
    let disponiveis = reprodutores;
    const cargos = fixos && fixos.slice();
    const maes = [], pais = [];
    for (const p of vivos) {
      if (p.formandoAte > t) disponiveis--;
      if (p.adulta > t || p.idosa < t + formar) continue;
      if (cargos) p.titular = cargos[p.mulher ? 0 : 1]-- > 0;
      if (p.livre > t) continue;
      if (p.mulher && p.morte <= parto) continue;
      (p.mulher ? maes : pais).push(p);
    }
    const limite = Math.min(vagas(t), comida) - vivos.length - reservas;
    if (cargos) {
      // Combinar titulares com não titulares sempre que possível.
      const titulares = lista => lista.filter(p => p.titular).length;
      disponiveis = titulares(maes) + titulares(pais);
      maes.sort((a, b) => b.titular - a.titular);
      pais.sort((a, b) => b.titular - a.titular);
    }
    const pares = Math.min(maes.length, pais.length, disponiveis, limite);
    for (let i = 0; i < pares; i++) {
      const mae = maes[i], pai = pais[pares - 1 - i];
      pai.formandoAte = t + formar;
      mae.livre = parto + recuperacao;
      pai.livre = pausaIgual ? mae.livre : pai.formandoAte;
      partos[parto] = (partos[parto] || 0) + 1;
      reservas++;
    }
  }
  return { curva, chegada, nascidos, mortes, reservas };
}

function quantil(valores, q) {
  const ordem = valores.slice().sort((a, b) => a - b);
  return ordem[Math.floor(q * (ordem.length - 1))];
}

function resumir(opcoes, n = 100) {
  const amostras = Array.from({ length: n }, (_, i) => simular({ ...opcoes, semente: 10001 + i }));
  const curvas = [0.1, 0.5, 0.9].map(q =>
    amostras[0].curva.map((_, t) => quantil(amostras.map(a => a.curva[t]), q)));
  const marcos = MARCOS.map(m => {
    const tempos = amostras.map(a => a.chegada[m]).filter(t => t != null);
    return { meta: m, atingiram: tempos.length, minuto: quantil(tempos, 0.5) ?? null };
  });
  return { curvas, marcos };
}

if (typeof module !== "undefined") {
  module.exports = { simular, resumir, CENARIOS };
  if (require.main === module) {
    console.log("Medianas em 1×. Marcos em minutos entre os que chegaram (êxitos/100).");
    for (const [nome, opcoes] of Object.entries(CENARIOS)) {
      const { curvas, marcos } = resumir(opcoes);
      console.log(nome, [60,120,180,240,300].map(t => curvas[1][t]).join(" / "),
        marcos.map(m => m.meta + ": " + (m.minuto ?? "—") + " (" + m.atingiram + "/100)").join("  "));
    }
  }
}
