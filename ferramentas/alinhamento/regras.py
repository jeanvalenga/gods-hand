#!/usr/bin/env python3
"""Refaz a conta do alinhamento com regras diferentes sobre as partidas anotadas por tests/alinhamento_sim.gd.
uso: regras.py PASTA nome=ilha1,ilha2,ilha3 ...   (cada ilha é um PASTA/x.json; ATE=vitoria corta na vitória)
A conta de `hoje` é a de godot/deus.gd e é conferida com o valor que o jogo deu."""
import json, os, sys
BASE = {"casa": 30, "colheita": 20, "santuario": 600, "chuva": 30, "carinho": 15, "totem": -500, "tapa": -20, "fogo": -30,
        "arremesso": -40, "arremesso_crianca": -150, "pedrada": -40, "pedrada_crianca": -120, "mar": -80, "mar_crianca": -150}
TRAVA = {"mar": "mar", "mar_crianca": "mar", "arremesso_crianca": "c", "pedrada_crianca": "c", "chuva": "chuva", "carinho": "carinho"}
PREDIO = {"santuario", "totem"}
ANTES = dict(santuario=200, totem=-300)
# nome -> (valores trocados, prédios que contam por ilha, vida ou None)
# vida: (bom por minuto, felicidade que começa, felicidade que rende tudo, mau por minuto com medo em 100, máximo por ilha), em centésimos de %
REGRAS = {
    "hoje 6/-5": ({}, 99, None),
    "antes 2/-3": (ANTES, 99, None),
    "casa e colheita 1%": (dict(ANTES, casa=100, colheita=100), 99, None),
    "vida, 65 a 80": (ANTES, 2, (200, 65, 80, 50, 2500)),
    "vida, 70 a 80": (ANTES, 2, (300, 70, 80, 50, 2500)),
    "vida, casa neutra": (dict(ANTES, casa=0), 2, (200, 65, 80, 50, 2500)),
    "vida sem teto": (ANTES, 2, (200, 65, 80, 50, 10**9)),
}

class Deus:
    def __init__(s, troca, predios, vida):
        s.at = dict(BASE, **troca); s.max = predios; s.vida = vida; s.a = 0; s.rep = {}; s.tr = {}; s.t = 0.0; s.fr = {}; s.ig = 0.0
        s.partes = {}
    def nova_ilha(s):
        s.t = 0.0; s.feitos = {}; s.viveu = 0.0
    def muda(s, x, de):
        n = max(-10000, min(10000, s.a + x)); s.partes[de] = s.partes.get(de, 0) + n - s.a; d = n - s.a; s.a = n; return d
    def ate(s, t):
        dt = t - s.t; s.t = t
        for k in list(s.rep):
            s.rep[k] -= dt / 180
            if s.rep[k] <= 0: del s.rep[k]
        for k in list(s.tr):
            s.tr[k][1] -= dt
            if s.tr[k][1] <= 0: del s.tr[k]
    def agir(s, ato, parte=1.0):
        v = s.at[ato]
        if ato in PREDIO:
            s.feitos[ato] = s.feitos.get(ato, 0) + 1
            if s.feitos[ato] > s.max: return
        if ato in TRAVA:
            k = s.tr.setdefault(TRAVA[ato], [0, 0]); x = v * 0.7 ** k[0]; k[0] = min(100, k[0] + 1); k[1] = 1200
        else:
            n = s.rep.get(ato, 0.0); s.rep[ato] = n + parte; x = v * parte / (1 + 0.25 * n)
        s.muda(int(abs(x) + 0.5) * (1 if x > 0 else -1), "predios" if ato in PREDIO else "casas" if ato == "casa" else "atos")
    def viver(s, feliz, medo, dt):
        if not s.vida: return
        bom, de, ate_, mau, teto = s.vida
        x = (bom * max(0.0, min(1.0, (feliz - de) / (ate_ - de))) * (1 - min(1, medo / 50)) - mau * medo / 100) * dt / 60
        n = max(-teto, min(teto, s.viveu + x)); s.muda(n - s.viveu, "vida"); s.viveu = n

def ilha(d, dados, fim):
    d.nova_ilha(); ev = [(e[0], 0, e) for e in dados["diario"]] + [(a[0], 1, a) for a in dados["amostras"]]
    ev.sort(key=lambda e: (e[0], e[1])); antes = 0
    for t, tipo, e in ev:
        if t > fim: break
        d.ate(max(t, d.t))
        if tipo == 1:
            d.viver(e[2] - 30 * e[3] / 100, e[3], t - antes); antes = t
        elif e[1] == "ato": d.agir(e[2])
        elif e[1] == "parte": d.agir(e[2], e[3])
        elif e[1] == "ignorou": d.muda(-e[2], "desejos")

def main():
    pasta = sys.argv[1]; ler = lambda n: json.load(open(os.path.join(pasta, n + ".json")))
    corta = os.environ.get("ATE") == "vitoria"
    for nome_r, r in REGRAS.items():
        if os.environ.get("REGRA", "") not in nome_r: continue
        print("\n" + nome_r)
        for arg in sys.argv[2:]:
            nome, ilhas = arg.split("="); d = Deus(*r); saida = []
            for i, n in enumerate(ilhas.split(",")):
                dados = ler(n); ilha(d, dados, dados["vitoria"] * 60 if corta else 1e9)
                if nome_r.startswith("hoje") and i == 0 and not corta and abs(d.a - dados["fino"]) > 12: print("   !! conta diferente do jogo", d.a, dados["fino"])
                saida.append(round(d.a / 100, 1))
            print("  %-22s %s   %s" % (nome, " / ".join("%+6.1f" % x for x in saida), {k: round(v / 100, 1) for k, v in d.partes.items()}))
main()
