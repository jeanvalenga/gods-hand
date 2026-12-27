# Assa a pedra da praça (godot/praca_modelo.gd) num ladrilho que repete, pra estrada de ladrilho: mesmas cores, tamanhos,
# vãos e chanfros. Sai em PNG; ferramentas/ladrilho/guardar.gd passa pra .res (o jogo abre sem importar).
#   python3 gerar.py <pasta>  ->  cor.png (cor de cada pedra), relevo.png (inclinação x, z), beira.png e beira_relevo.png
import sys, numpy as np
from PIL import Image
pasta = sys.argv[1]
LADO, PX = 8.0, 1024                 # metros e pixels do ladrilho
FIADAS, PEDRAS = 12, 10              # 0,67 x 0,80 m, como na praça
VAO, CHANFRO = 0.030, 0.045
CORES = [("d8c5ac", 5.0), ("ccb79c", 4.0), ("d6bda9", 3.4), ("c9a894", 2.4), ("b99482", 0.9), ("bfb09d", 1.8)]
REJUNTE = "8d7a63"
sorte = np.random.default_rng(254)
hexa = lambda c: np.array([int(c[i:i+2], 16) / 255 for i in (0, 2, 4)])
pesos = np.array([c[1] for c in CORES]); pesos /= pesos.sum()

def cor_da_pedra():
    cor = hexa(CORES[sorte.choice(len(CORES), p=pesos)][0])
    return cor + (1 - cor) * sorte.random() * 0.07 if sorte.random() < 0.5 else cor * (1 - sorte.random() * 0.09)

def assar(nome, larg, alto, pedras, com_alfa=False):
    # pedras: lista de (distancia até a beira da pedra, normal pra fora (x, y)) por pixel, já repetindo.
    n = np.zeros((alto, larg, 2)); rgb = np.zeros((alto, larg, 3)) + hexa(REJUNTE); a = np.zeros((alto, larg))
    for d, fx, fy, cor, tomba in pedras:
        dentro = d > 0
        t = np.clip(d / CHANFRO, 0, 1)                       # 0 na beira, 1 no topo
        rgb = np.where(dentro[..., None], cor * (1 - 0.22 * (1 - t))[..., None], rgb)
        # As normais da malha: no pé do chanfro 1/0,75, no alto dele 0,16, e zero no meio da pedra.
        incl = np.where(d < CHANFRO, 1.33 + (0.16 - 1.33) * t, 0.16 * np.clip(1 - (d - CHANFRO) / 0.28, 0, 1))
        for k, f in enumerate((fx, fy)):
            n[..., k] = np.where(dentro, incl * f + tomba[k], n[..., k])
        a = np.maximum(a, np.clip(d / 0.008 + 0.5, 0, 1))
    # Sombra no vão, encostada na pedra: a argamassa fica 4 cm abaixo.
    return rgb, n, a

def caixa(dl, dr, db, dt, dirs, canto):
    # Distância até a beira de um quadrilátero de cantos cortados, como os da praça, e pra onde ela fica.
    dh, lh = np.minimum(dl, dr), dl < dr
    dv, lv = np.minimum(db, dt), db < dt
    fx = np.where(lh, dirs[0], dirs[1]); fy = np.where(lv, dirs[2], dirs[3])
    corte = (dh + dv - canto) * 0.7071
    d = np.minimum(np.minimum(dh, dv), corte)
    no_corte = corte <= np.minimum(dh, dv); lado = dh < dv
    return d, np.where(no_corte, fx * 0.7071, np.where(lado, fx, 0)), np.where(no_corte, fy * 0.7071, np.where(lado, 0, fy))

def suave(x, partes):
    # Onda que repete em LADO: [amplitude, voltas, fase]
    return sum(a * np.sin(2 * np.pi * v * x / LADO + f) for a, v, f in partes)

def campo():
    e = (np.arange(PX) + 0.5) * LADO / PX
    x, y = np.meshgrid(e, e)
    # A pedra não é quadrada na régua: o chão inteiro torce um pouco.
    y0 = y + suave(x, [(0.05, 2, 1.0), (0.035, 5, 4.0)]) + 0.012 * np.sin(2 * np.pi * 9 * x / LADO + 2 * np.pi * 7 * y / LADO)
    x0 = x + suave(y, [(0.05, 1, 2.0), (0.03, 4, 0.5)])
    ondas = [[(sorte.uniform(0.03, 0.055), sorte.integers(2, 4), sorte.random() * 6.28), (sorte.uniform(0.008, 0.016), sorte.integers(5, 9), sorte.random() * 6.28)] for _ in range(FIADAS)]
    passo = LADO / FIADAS
    base = [passo * i + sorte.uniform(-0.05, 0.05) for i in range(FIADAS)]
    divisa = lambda i: base[i % FIADAS] + LADO * (i // FIADAS) + suave(x0, ondas[i % FIADAS])
    for i in range(FIADAS):
        de, ate = divisa(i), divisa(i + 1)
        # A fiada que passa da borda volta do outro lado.
        yy = np.mod(y0 - de, LADO) + de
        alt = ate - de; t = np.clip((yy - de) / alt, 0, 1)
        larg = LADO / PEDRAS
        fase = sorte.random() * larg
        juntas = [fase + larg * (k + sorte.uniform(-0.22, 0.22)) for k in range(PEDRAS)]
        torto = [sorte.uniform(-0.07, 0.07) for _ in range(PEDRAS)]
        for k in range(PEDRAS):
            a = juntas[k] + torto[k] * (t - 0.5)
            b = juntas[(k + 1) % PEDRAS] + (LADO if k == PEDRAS - 1 else 0) + torto[(k + 1) % PEDRAS] * (t - 0.5)
            xx = np.mod(x0 - a, LADO) + a
            partes = [(de, ate)]
            if sorte.random() < 0.10:
                corte = de + alt * sorte.uniform(0.42, 0.58); partes = [(de, corte), (corte, ate)]
            for p, q in partes:
                c = sorte.uniform(0.09, 0.14)
                yield (*caixa(xx - a - VAO / 2, b - xx - VAO / 2, yy - p - VAO / 2, q - yy - VAO / 2, (-1, 1, -1, 1), c), cor_da_pedra(), (sorte.uniform(-0.012, 0.012), sorte.uniform(-0.012, 0.012)))

FUNDO, PY = 0.34, 64                 # a beira: uma fileira de pedras inteiras por fora da faixa
def beira():
    x, y = np.meshgrid((np.arange(PX) + 0.5) * LADO / PX, (np.arange(PY) + 0.5) * FUNDO / PY)
    n = 13; larg = LADO / n
    juntas = [larg * (k + sorte.uniform(-0.26, 0.26)) for k in range(n)]
    for k in range(n):
        a, b = juntas[k], juntas[(k + 1) % n] + (LADO if k == n - 1 else 0)
        xx = np.mod(x - a, LADO) + a
        fora = sorte.uniform(0.17, 0.31); meio = np.clip((xx - a) / (b - a), 0, 1) * 2 - 1
        ate = fora - 0.10 * meio ** 2 * (fora / 0.31)
        yield (*caixa(xx - a - VAO / 2, b - xx - VAO / 2, y - VAO * 0.4, ate - y, (-1, 1, -1, 1), min(0.12, fora * 0.45)), cor_da_pedra(), (0, 0))

def gravar(nome, m, modo=None): Image.fromarray(np.clip(np.round(m * 255), 0, 255).astype(np.uint8), modo).save("%s/%s.png" % (pasta, nome))
def relevo(n): return np.dstack([np.clip(n / 1.6 * 0.5 + 0.5, 0, 1), np.zeros(n.shape[:2])])
rgb, n, a = assar("campo", PX, PX, campo())
gravar("cor", rgb); gravar("relevo", relevo(n))
rgb, n, a = assar("beira", PX, PY, beira())
y = (np.arange(PY) + 0.5) * FUNDO / PY
a = np.maximum(a, (y < VAO * 0.6)[:, None])                 # o rejunte entre a faixa e a fileira
gravar("beira", np.dstack([rgb, a])); gravar("beira_relevo", relevo(n))
