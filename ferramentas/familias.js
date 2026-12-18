// Estudo de Ávora em minutos simulados. Não lê nem altera partidas.
"use strict";

const MARCOS = [20, 40, 80, 150, 300, 500, 750, 1000, 1500];
const PARTO = 2 + 10;
const PAUSA = PARTO + 5;

// Expectativa exata para um casal elegível com recursos durante 120 minutos.
// Cada minuto disponível permite uma tentativa. A pausa inclui a gestação.
function filhosEsperados(intervalo, minutos = 120) {
  const p = 1 / intervalo;
  const media = [0];
  for (let t = 1; t <= minutos; t++) {
    media[t] = t < PARTO ? 0 : (1 - p) * media[t - 1] +
      p * (1 + media[Math.max(0, t - PAUSA)]);
  }
  return media[minutos];
}

function calibrar(meta) {
  let melhor = 1;
  for (let i = 2; i <= 300; i++) {
    if (Math.abs(filhosEsperados(i) - meta) < Math.abs(filhosEsperados(melhor) - meta)) melhor = i;
  }
  return melhor;
}

const NATURAL = calibrar(2.2);
const INCENTIVO = calibrar(5);
const CENARIOS = {
  "Natural": {},
  "Natural · meta 2,5": { intervalo: calibrar(2.5) },
  "Natural · meta 3": { intervalo: calibrar(3) },
  "1 casa": { incentivos: 1 },
  "2 casas": { incentivos: 2 },
  "4 casas": { incentivos: 4 },
  "8 casas": { incentivos: 8 },
  "4 · sem compensação": { incentivos: 4, compensar: false },
  "4 · sem obras": { incentivos: 4, obra: 0 },
  "4 · obras lentas": { incentivos: 4, obra: 10 },
  "4 · poucos agricultores": { incentivos: 4, agricultores: 0.10 },
  "4 · sem ajuda": { incentivos: 4, agricultores: 0.10, ajuda: false },
  "4 · safra ruim": { incentivos: 4, rendimento: 2 },
  "4 · condição ruim": { incentivos: 4, intervalo: calibrar(0.5) },
  "4 · excelente": { incentivos: 4, intervalo: calibrar(3.5) },
  "4 · migração": { incentivos: 4, migracao: 30 },
};

function chanceHomem(homens, mulheres) {
  if (!homens && !mulheres) return 0.5;
  return Math.max(0.35, Math.min(0.65, mulheres / (homens + mulheres)));
}

// Oferta em equivalentes de trabalho por minuto. Adultos livres só cobrem
// tarefas necessárias, até o limite disponível. Uma ração sustenta 1 pessoa/min.
function economia(ativos, total, saldo, { agricultores, rendimento, ajuda }) {
  const livres = ativos * 0.30;
  const campo = ativos * agricultores;
  const outrasTarefas = ativos - livres - campo;
  const demanda = Math.max(0, (total * 11 - saldo) / rendimento);
  const especializados = Math.min(campo, demanda);
  const extras = ajuda ? Math.min(livres, demanda - especializados) : 0;
  const restante = saldo + (especializados + extras) * rendimento - total;
  return {
    saldo: Math.max(0, restante),
    fome: restante < -1e-8,
    ajuda: extras,
    // Tempo fora de tarefas econômicas inclui descanso, oração e lazer.
    semTarefa: ativos - outrasTarefas - especializados - extras,
  };
}

function simular({
  semente = 1, minutos = 1800, incentivos = 0, obra = 3, migracao = 0,
  agricultores = 0.25, rendimento = 5, ajuda = true, compensar = true,
  intervalo = NATURAL, acelerado = INCENTIVO,
} = {}) {
  let estado = semente >>> 0;
  const sorte = () => {
    estado = (Math.imul(1664525, estado) + 1013904223) >>> 0;
    return estado / 4294967296;
  };
  const inteiro = (a, b) => a + Math.floor(sorte() * (b - a + 1));
  const pessoas = [], partos = [], curva = [], chegada = {};
  let casais = [], reservas = 0, mortes = 0, nascidos = 0, imigrantes = 0;
  let saldo = 160, primeiraFome = null, fome120 = 0;
  let trabalhoPossivel = 0, semTarefa = 0, ajudaram = 0;

  function adicionar(homem, adulto) {
    const idoso = adulto + inteiro(108, 132);
    pessoas.push({ homem, adulto, idoso, morte: idoso + inteiro(25, 35), livre: 0, par: false });
  }
  for (let i = 0; i < 16; i++) adicionar(i % 2 === 0, -inteiro(0, 60));

  for (let t = 0; t <= minutos; t++) {
    const casas = 7 + (obra ? Math.floor(t / obra) : 0);
    const vagas = () => casas * 3 - pessoas.length - reservas;
    let homens = 0, mulheres = 0, ativos = 0;
    for (let i = pessoas.length - 1; i >= 0; i--) {
      const p = pessoas[i];
      if (p.morte <= t) {
        pessoas.splice(i, 1);
        mortes++;
      } else if (p.idoso > t) {
        if (p.homem) homens++;
        else mulheres++;
        if (p.adulto <= t) ativos++;
      }
    }
    // O sexo é sorteado no parto. Atualizar a proporção a cada bebê.
    for (let i = 0; i < (partos[t] || 0); i++) {
      const homem = sorte() < (compensar ? chanceHomem(homens, mulheres) : 0.5);
      adicionar(homem, t + 20);
      if (homem) homens++;
      else mulheres++;
      nascidos++;
      reservas--;
    }
    if (migracao && t && t % migracao === 0 && vagas() >= 2) {
      adicionar(true, t);
      adicionar(false, t);
      imigrantes += 2;
      ativos += 2;
    }
    curva.push(pessoas.length);
    for (const meta of MARCOS) {
      if (pessoas.length >= meta && chegada[meta] == null) chegada[meta] = t;
    }
    if (t === minutos) break;
    const e = economia(ativos, pessoas.length, saldo, { agricultores, rendimento, ajuda });
    saldo = e.saldo;
    if (e.fome && primeiraFome === null) primeiraFome = t + 1;
    if (t < 120) {
      trabalhoPossivel += ativos;
      semTarefa += e.semTarefa;
      ajudaram += e.ajuda;
      if (e.fome) fome120++;
    }

    // Um casal por casa. Sem coordenadas ou genealogia. Ao envelhecer,
    // libera o vínculo e a casa, mas preserva a pausa e o parto já agendado.
    casais = casais.filter(({ pai, mae }) => {
      if (pai.idoso > t && mae.idoso > t) return true;
      pai.par = mae.par = false;
      return false;
    });
    const eles = [], elas = [];
    for (const p of pessoas) {
      if (!p.par && p.adulto <= t && p.idoso > t) (p.homem ? eles : elas).push(p);
    }
    while (eles.length && elas.length && casais.length < casas) {
      const pai = eles.pop(), mae = elas.pop();
      pai.par = mae.par = true;
      casais.push({ pai, mae });
    }
    // Simula o jogador mantendo as primeiras N casas ocupadas incentivadas.
    // Arranjos de moradia são abstratos. As vagas dos filhos são da cidade.
    if (e.fome) continue;
    for (let i = 0; i < casais.length && vagas() > 0 && saldo >= reservas + 1; i++) {
      const { pai, mae } = casais[i];
      if (pai.livre > t || mae.livre > t || Math.min(pai.idoso, mae.idoso) < t + 2) continue;
      const espera = i < Math.min(incentivos, casas) ? acelerado : intervalo;
      if (sorte() >= 1 / espera) continue;
      pai.livre = mae.livre = t + PAUSA;
      partos[t + PARTO] = (partos[t + PARTO] || 0) + 1;
      reservas++;
    }
  }
  return { curva, chegada, reservas, mortes, nascidos, imigrantes, primeiraFome, fome120,
    ocioso: 100 * semTarefa / trabalhoPossivel, ajudaram };
}

function mediana(valores) {
  const ordem = valores.filter(v => v != null).sort((a, b) => a - b);
  return ordem[Math.floor((ordem.length - 1) / 2)] ?? null;
}

function resumir(opcoes, n = 100) {
  const grupo = Array.from({ length: n }, (_, i) => simular({ ...opcoes, semente: 10001 + i }));
  const tempos = valores => ({ minuto: mediana(valores), casos: valores.filter(t => t != null).length });
  return {
    populacao: [60, 120, 300, 1800].map(t => mediana(grupo.map(r => r.curva[t]))),
    atingiram40Em2h: grupo.filter(r => r.chegada[40] <= 120).length,
    marcos: MARCOS.map(m => tempos(grupo.map(r => r.chegada[m]))),
    ocioso: mediana(grupo.map(r => r.ocioso)),
    fome: tempos(grupo.map(r => r.fome120 ? r.primeiraFome : null)),
    extintas: grupo.filter(r => !r.curva.at(-1)).length,
  };
}

module.exports = { simular, resumir, chanceHomem, calibrar, filhosEsperados, CENARIOS, MARCOS };
if (require.main === module) {
  for (const meta of [0.5, 2.2, 3.5, 5]) {
    const i = calibrar(meta);
    console.log(meta, "filhos → chance por minuto 1/" + i, filhosEsperados(i).toFixed(2));
  }
  console.log("Primeiras 2h com meta de 2,5 filhos por casal natural");
  for (const incentivos of [0, 1, 2, 4, 8]) {
    const r = resumir({ minutos: 120, intervalo: calibrar(2.5), incentivos });
    console.log(incentivos, "incentivos, população", r.populacao[1], "chegaram a 40", r.atingiram40Em2h, "%");
  }
  console.log("Cenários completos, em ordem de marcos", MARCOS);
  for (const [nome, opcoes] of Object.entries(CENARIOS)) {
    console.log(nome, resumir(opcoes));
  }
}
