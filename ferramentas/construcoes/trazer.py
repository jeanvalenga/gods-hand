"""Traz pro jogo os modelos das construções desenhados pelo GPTÉCO (ramos arte/...), sem mudar o desenho.

    python3 ferramentas/construcoes/trazer.py PASTA_DA_ARTE      (a pasta referencias/construcoes-avora)

Lê os GLB que a pasta tiver e grava em godot/modelos/construcoes/ só a geometria: as texturas são as do poco.glb e entram em
construcoes_modelo.gd. Trocar um modelo = trocar o GLB da arte e rodar de novo. Só precisa de numpy.
Nós de cada arquivo: Predio (perto), Longe (o que troca à distância), Vidro (o que acende de noite) e, nas pedreiras, as
peças que se mexem. A cor do vértice é sRGB, como nos outros modelos. Na superfície lisa a UV não serve pra textura:
UV.x é o quanto o vento leva o ponto (metros), UV.y a fase."""
import json, os, struct, sys
import numpy as np

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'modelos', 'construcoes')
# Nome que a arte dá a cada material -> superfície do poço (marco.gd).
SUPERFICIES = {'material_0': 'liso', 'material_1': 'telha', 'material_2': 'reboco', 'material_3': 'madeira', 'material_4': 'pedra'}
TIPOS = {5121: np.uint8, 5123: np.uint16, 5125: np.uint32, 5126: np.float32}
PARTES = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}


def ler(caminho):
    b = open(caminho, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j, dados = json.loads(b[20:20 + n]), b[28 + n:]

    def lista(i):
        a = j['accessors'][i]
        v = j['bufferViews'][a['bufferView']]
        t, c = np.dtype(TIPOS[a['componentType']]), PARTES[a['type']]
        assert v.get('byteStride', t.itemsize * c) == t.itemsize * c
        return np.frombuffer(dados, t, a['count'] * c, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, c)
    nos = [n for n in j['nodes'] if 'mesh' in n]
    assert not any(k in n for n in j['nodes'] for k in ('translation', 'rotation', 'scale', 'matrix')), caminho
    if len(nos) > 1:                                                # a arte já veio separada: {nó: superfícies}
        return {n['name']: superficies(j, lista, n['mesh']) for n in nos}
    return superficies(j, lista, nos[0]['mesh'])


def superficies(j, lista, malha):
    r = {}
    for p in j['meshes'][malha]['primitives']:
        q = p['attributes']
        uv = lista(q['TEXCOORD_0']).astype(np.float32)
        s = SUPERFICIES[j['materials'][p['material']]['name']]
        r[s] = dict(P=lista(q['POSITION']), N=lista(q['NORMAL']), C=np.clip(lista(q['COLOR_0'])[:, :3], 0, 1),
                    U=np.zeros_like(uv) if s == 'liso' else uv.copy(), I=lista(p['indices']).reshape(-1, 3).astype(np.int64))
    return r


class Peca:
    """Pedaço de uma superfície cujos triângulos se tocam: uma telha, uma tábua, um pano."""
    def __init__(s, sup, malha, tris):
        s.sup, s.tris, s.v = sup, tris, np.unique(malha['I'][tris])
        p = malha['P'][s.v]
        s.lo, s.hi = p.min(0), p.max(0)
        s.c, s.t, s.cor = (s.lo + s.hi) / 2, s.hi - s.lo, malha['C'][s.v].mean(0)

    def tom(s, r, g, b, folga=0.09):
        return np.abs(s.cor - np.array([r, g, b])).max() < folga


def pecas(m):
    r = []
    for sup, q in m.items():
        _, w = np.unique(np.round(q['P'], 4), axis=0, return_inverse=True)
        w = w.ravel()
        pai = np.arange(w.max() + 1)

        def raiz(a):
            while pai[a] != a:
                pai[a] = pai[pai[a]]
                a = pai[a]
            return a
        for a, b, c in w[q['I']]:
            a = raiz(a)
            pai[raiz(b)] = a
            pai[raiz(c)] = a
        dono = np.array([raiz(a) for a in w[q['I'][:, 0]]])
        r += [Peca(sup, q, np.nonzero(dono == k)[0]) for k in dict.fromkeys(dono.tolist())]
    return r


def so(m, escolhidas):
    """As superfícies só com os triângulos dessas peças."""
    r = {}
    for sup in m:
        t = [p.tris for p in escolhidas if p.sup == sup]
        if t:
            r[sup] = dict(m[sup], I=m[sup]['I'][np.sort(np.concatenate(t))])
    return r


def enxugar(q):
    """Vértices usados e sem repetição, com a cor em 8 bits."""
    usados, i = np.unique(q['I'], return_inverse=True)
    linhas = np.concatenate([np.round(q['P'][usados], 5), np.round(q['N'][usados], 3), np.round(q['U'][usados], 4),
                             np.round(np.clip(q['C'][usados], 0, 1) * 255)] + ([q['U2'][usados]] if 'U2' in q else []), 1)
    linhas, novo = np.unique(linhas, axis=0, return_inverse=True)
    return linhas, novo.ravel()[i.ravel()].reshape(-1, 3)


def gravar(nome, nos):
    sups, dados = list(SUPERFICIES.values()), bytearray()
    sups += sorted({s for malha in nos.values() for s in malha} - set(sups))
    j = dict(asset=dict(version='2.0', generator='ferramentas/construcoes/trazer.py'), scene=0, scenes=[dict(nodes=[])], nodes=[], meshes=[],
             materials=[dict(name=s) for s in sups], accessors=[], bufferViews=[], buffers=[])

    def por(a, tipo, comp, limites=False):
        while len(dados) % 4:
            dados.append(0)
        j['bufferViews'].append(dict(buffer=0, byteOffset=len(dados), byteLength=a.nbytes))
        dados.extend(a.tobytes())
        d = dict(bufferView=len(j['bufferViews']) - 1, componentType=comp, count=len(a), type=tipo)
        if limites:
            d.update(min=a.min(0).tolist(), max=a.max(0).tolist())
        if comp == 5121:
            d['normalized'] = True
        j['accessors'].append(d)
        return len(j['accessors']) - 1
    for no, malha in nos.items():
        prim = []
        for sup in [s for s in sups if s in malha]:
            v, i = enxugar(malha[sup])
            f = lambda a, b: v[:, a:b].astype(np.float32)
            n = f(3, 6)
            n = n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-6)
            q = dict(POSITION=por(f(0, 3), 'VEC3', 5126, True), NORMAL=por(n.astype(np.float32), 'VEC3', 5126), TEXCOORD_0=por(f(6, 8), 'VEC2', 5126),
                     COLOR_0=por(np.concatenate([v[:, 8:11], np.full((len(v), 1), 255)], 1).astype(np.uint8), 'VEC4', 5121))
            if v.shape[1] > 11:
                q['TEXCOORD_1'] = por(f(11, 13), 'VEC2', 5126)
            grande = len(v) > 65535
            prim.append(dict(attributes=q, indices=por(i.ravel().astype(np.uint32 if grande else np.uint16), 'SCALAR', 5125 if grande else 5123), material=sups.index(sup)))
        j['meshes'].append(dict(name=no, primitives=prim))
        j['nodes'].append(dict(name=no, mesh=len(j['meshes']) - 1))
        j['scenes'][0]['nodes'].append(len(j['nodes']) - 1)
    while len(dados) % 4:
        dados.append(0)
    j['buffers'].append(dict(byteLength=len(dados)))
    t = json.dumps(j, separators=(',', ':')).encode()
    t += b' ' * (-len(t) % 4)
    os.makedirs(SAIDA, exist_ok=True)
    with open(os.path.join(SAIDA, nome + '.glb'), 'wb') as arq:
        arq.write(struct.pack('<4sII', b'glTF', 2, 28 + len(t) + len(dados)) + struct.pack('<I4s', len(t), b'JSON') + t + struct.pack('<I4s', len(dados), b'BIN\0') + bytes(dados))
    print(nome, os.path.getsize(os.path.join(SAIDA, nome + '.glb')) // 1024, 'KB', {n: sum(len(q['I']) for q in m.values()) for n, m in nos.items()})


# --- Noite ---------------------------------------------------------------------------------------------------------------

VIDRO = (0x39 / 255, 0x47 / 255, 0x48 / 255)
# A luz soma por cima do vidro azulado da noite: o que vai no vértice é o tom pedido pela arte menos o do vidro.
AMBAR, MEL = [(np.array(c) - (30, 45, 75)) / 1.15 for c in ((0xFF, 0xC4, 0x76), (0xFF, 0xD1, 0x8A))]


def vidro(m, acesas):
    """Só a face de fora de cada peça, um pouco à frente. `acesas`: (peça, direção de fora, cor, modos), e os modos são os quatro
    jeitos de uma casa acender (ceu.gd sorteia um por casa)."""
    q = dict(P=[], N=[], C=[], U=[], U2=[], I=[])
    n = 0
    for p, fora, cor, modos in acesas:
        a = m[p.sup]
        t = [k for k in a['I'][p.tris] if (a['N'][k] @ np.array(fora, float) > 0.9).all()]
        assert t, 'peça sem face de fora'
        v, i = np.unique(np.array(t), return_inverse=True)
        q['P'].append(a['P'][v] + np.array(fora) * 0.009)
        q['N'].append(a['N'][v])
        q['C'].append(np.tile(np.array(cor) / 255.0, (len(v), 1)))
        q['U'].append(np.tile([float(0 in modos), float(1 in modos)], (len(v), 1)))
        q['U2'].append(np.tile([float(2 in modos), float(3 in modos)], (len(v), 1)))
        q['I'].append(i.reshape(-1, 3) + n)
        n += len(v)
    return {'liso': {k: np.concatenate(v) for k, v in q.items()}}


def ventar(m, p, y, alcance, fase):
    """O vento leva os pontos da peça que passam de `y`, na proporção da distância."""
    q = m[p.sup]
    longe = np.abs(q['P'][p.v][:, 1] - y)
    q['U'][p.v] = np.stack([alcance * longe / max(longe.max(), 1e-6), np.full(len(p.v), fase)], 1)


def segurar_claros(q, joelho=0.55, resto=0.45):
    """O sol do jogo passa de 1 nos tons claros da arte e o creme virava branco puro. Acima do joelho o brilho sobe mais devagar, com
    o mesmo matiz e a mesma ordem entre os tons."""
    brilho = q['C'] @ np.array([0.299, 0.587, 0.114])
    q['C'] = q['C'] * np.where(brilho > joelho, (joelho + (brilho - joelho) * resto) / np.maximum(brilho, 1e-6), 1)[:, None]


# --- De longe ------------------------------------------------------------------------------------------------------------
# Só as casas, que são muitas: as mesmas superfícies lisa e de madeira com menos triângulos, usadas a partir do ponto em que o que
# saiu tem um ponto de tela (construcoes_modelo.LONGE). Fica o que a arte manda preservar; o resto encolhe assim: travessa e caixilho
# saem, tábuas coladas viram uma, tábua chanfrada vira caixa, telha de beirada perde gomos, flores viram três manchas.

class Monte:
    """Triângulos novos, cada um com os vértices dele."""
    def __init__(s):
        s.q = {k: dict(P=[], N=[], C=[], U=[]) for k in ('liso', 'madeira')}

    def tri(s, sup, p, cor, uv=((0, 0),) * 3, n=None):
        p = np.array(p, float)
        f = np.cross(p[1] - p[0], p[2] - p[0])
        if np.linalg.norm(f) < 1e-10:
            return
        # Nos GLB a frente é a volta anti-horária.
        s.q[sup]['P'].append(p)
        s.q[sup]['N'].append(np.tile(f / np.linalg.norm(f), (3, 1)) if n is None else np.array(n))
        s.q[sup]['C'].append(np.array(cor) if np.ndim(cor) == 2 else np.tile(cor, (3, 1)))
        s.q[sup]['U'].append(np.array(uv, float))

    def quad(s, sup, p, cor, fora, uv=((0, 0),) * 4):
        """Quatro pontos em volta; `fora` diz pra que lado é a frente."""
        p, uv = np.array(p, float), np.array(uv, float)
        if np.cross(p[1] - p[0], p[2] - p[0]) @ np.array(fora, float) < 0:
            p, uv = p[::-1], uv[::-1]
        for t in ([0, 1, 2], [0, 2, 3]):
            s.tri(sup, p[t], cor, uv[t])

    def igual(s, m, p, tris=None):
        q = m[p.sup]
        for t in q['I'][p.tris if tris is None else tris]:
            s.tri(p.sup, q['P'][t], q['C'][t], q['U'][t], q['N'][t])

    def malha(s):
        r = {}
        for k, q in s.q.items():
            if q['P']:
                r[k] = {a: np.concatenate(v).astype(np.float32) for a, v in q.items()}
                r[k]['I'] = np.arange(len(r[k]['P'])).reshape(-1, 3)
        return r


class Tabua:
    """A caixa de uma tábua chanfrada (barra, no jogo): três eixos, meio e meias medidas, e a cor e a UV de cada face larga."""
    def __init__(s, m, tris):
        q = m['madeira']
        v = q['I'][tris]
        p = q['P'][v].astype(float)
        f = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
        area = np.linalg.norm(f, axis=1)
        n = f / area[:, None]
        a = n[area.argmax()]
        de_lado = np.abs(n @ a) < 0.2
        b = n[np.where(de_lado, area, 0).argmax()]
        s.e = np.array([a, b, np.cross(a, b)])
        t = p.reshape(-1, 3) @ s.e.T
        s.lo, s.hi = t.min(0), t.max(0)
        s.faces = {}
        for k, eixo in ((0, a), (1, b)):
            for lado in (1, -1):
                i = np.nonzero(n @ eixo * lado > 0.95)[0]
                if len(i):
                    x = (p[i].reshape(-1, 3) @ s.e.T)[:, [1 - k, 2]]
                    uv = q['U'][v[i]].reshape(-1, 2)
                    conta = np.linalg.lstsq(np.c_[x, np.ones(len(x))], uv, rcond=None)[0]
                    s.faces[k, lado] = (conta, q['C'][v[i]].reshape(-1, 3).mean(0))
        s.reta = np.abs(s.e).max(1).min() > 0.999
        s.t = s.hi - s.lo

    def por(s, monte, costas=None):
        """As seis faces, menos a que dá pra parede (`costas`, direção no mundo)."""
        for k in range(3):
            for lado in (1, -1):
                fora = s.e[k] * lado
                if costas is not None and fora @ costas > 0.95:
                    continue
                o = [i for i in range(3) if i != k]
                cantos = []
                for x, y in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    c = np.zeros(3)
                    c[k] = s.hi[k] if lado > 0 else s.lo[k]
                    c[o[0]], c[o[1]] = (s.lo, s.hi)[x][o[0]], (s.lo, s.hi)[y][o[1]]
                    cantos.append(c)
                if k < 2:
                    conta, cor = s.faces.get((k, lado)) or s.faces.get((k, -lado)) or next(iter(s.faces.values()))
                    uv = [np.array([c[1 - k], c[2], 1]) @ conta for c in cantos]
                else:
                    cor, uv = next(iter(s.faces.values()))[1] * 0.7, [(0.5, 0.05)] * 4
                monte.quad('madeira', [c @ s.e for c in cantos], cor, fora, uv)


def juntar(tabuas):
    """Tábuas retas do mesmo tamanho, lado a lado no mesmo plano, viram uma."""
    r = []
    for t in tabuas:
        t.eixo = np.abs(t.e).argmax(1) if t.reta else None
        t.mlo, t.mhi = np.minimum(t.lo @ t.e, t.hi @ t.e), np.maximum(t.lo @ t.e, t.hi @ t.e)
        for u in r:
            if t.eixo is None or u.eixo is None:
                continue
            iguais = [k for k in range(3) if abs(t.mlo[k] - u.mlo[k]) < 0.012 and abs(t.mhi[k] - u.mhi[k]) < 0.012]
            if len(iguais) == 2:
                k = 3 - sum(iguais)
                if max(t.mlo[k], u.mlo[k]) - min(t.mhi[k], u.mhi[k]) < 0.02 and abs((t.mhi - t.mlo)[k] - (u.mhi - u.mlo)[k]) < 0.03:
                    u.mlo[k], u.mhi[k] = min(t.mlo[k], u.mlo[k]), max(t.mhi[k], u.mhi[k])
                    a, b = u.mlo @ u.e.T, u.mhi @ u.e.T
                    u.lo, u.hi = np.minimum(a, b), np.maximum(a, b)
                    break
        else:
            r.append(t)
    return r


def telha(monte, m, tris):
    """Meia-cana (capa, no jogo) de cinco gomos com dois: 15 triângulos viram 5."""
    q = m['liso']
    v = q['I'][tris]
    tom = q['C'][v].mean((1, 2))
    boca = v[tom < tom.mean()]
    corpo = v[tom >= tom.mean()]
    assert len(boca) == 5 and len(corpo) == 10
    arred = lambda x: np.unique(np.round(q['P'][x.ravel()].astype(float), 4), axis=0)
    todos, frente = arred(corpo), arred(boca)
    na_frente = np.array([np.abs(frente - p).max(1).min() < 2e-4 for p in todos])

    def meio(anel):
        d = np.linalg.norm(anel[:, None] - anel[None], axis=2)
        i, j = np.unravel_index(d.argmax(), d.shape)
        do_alto = [k for k in range(len(anel)) if k not in (i, j)]
        base = (anel[i] + anel[j]) / 2
        alto = sorted(do_alto, key=lambda k: -np.linalg.norm(anel[k] - base - ((anel[k] - base) @ (anel[j] - anel[i])) * (anel[j] - anel[i]) / d.max() ** 2))[:2]
        return anel[i], anel[alto].mean(0), anel[j]
    a, b = meio(todos[na_frente]), meio(todos[~na_frente])
    if np.linalg.norm(a[0] - b[0]) > np.linalg.norm(a[0] - b[2]):
        b = b[::-1]
    dentro = (a[0] + a[2] + b[0] + b[2]) / 4
    cor, escura = q['C'][corpo].reshape(-1, 3).mean(0), q['C'][boca].reshape(-1, 3).mean(0)
    for k in (0, 1):
        p = [a[k], a[k + 1], b[k + 1], b[k]]
        monte.quad('liso', p, cor, np.mean(p, 0) - dentro)
    monte.quad('liso', [a[0], a[1], a[2], a[2]], escura, a[0] - b[0])


def caixa(monte, lo, hi, cor, aperta=0.0):
    """Caixa sem o fundo; `aperta` afina o alto."""
    c = lambda x, y, z: [(lo[0], hi[0])[x] + (aperta if y else 0) * (1 - 2 * x), (lo[1], hi[1])[y], (lo[2], hi[2])[z] + (aperta if y else 0) * (1 - 2 * z)]
    for fora, p in (((1, 0, 0), [(1, 0, 0), (1, 1, 0), (1, 1, 1), (1, 0, 1)]), ((-1, 0, 0), [(0, 0, 0), (0, 1, 0), (0, 1, 1), (0, 0, 1)]), ((0, 0, 1), [(0, 0, 1), (1, 0, 1), (1, 1, 1), (0, 1, 1)]),
                    ((0, 0, -1), [(0, 0, 0), (1, 0, 0), (1, 1, 0), (0, 1, 0)]), ((0, 1, 0), [(0, 1, 0), (1, 1, 0), (1, 1, 1), (0, 1, 1)])):
        monte.quad('liso', [c(*k) for k in p], cor, fora)


def bola(monte, p):
    r = p.t / 2
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (-1, 1):
                t = [p.c + [x * r[0], 0, 0], p.c + [0, y * r[1], 0], p.c + [0, 0, z * r[2]]]
                monte.tri('liso', t if x * y * z > 0 else t[::-1], p.cor)


def longe(m, ps, ja_feitas=(), fina=0.045):
    """`ja_feitas`: as peças lisas que cada casa resolve do jeito dela. Devolve o monte pra ela completar."""
    monte, tabuas = Monte(), []
    q = m['liso']
    for p in ps:
        if any(p is x for x in ja_feitas):
            continue
        if p.sup == 'madeira':
            assert len(p.tris) % 16 == 0
            tabuas += [Tabua(m, p.tris[k:k + 16]) for k in range(0, len(p.tris), 16)]
        elif p.sup != 'liso' or (len(p.tris) == 6 and p.t.min() < 0.03):
            continue                                                # os outros materiais já são leves; ponta de tábua entra na caixa
        elif len(p.tris) % 15 == 0 and p.cor[0] > p.cor[2] * 2:
            for k in range(0, len(p.tris), 15):
                telha(monte, m, p.tris[k:k + 15])
        elif p.tom(*VIDRO, 0.02):
            n = q['N'][q['I'][p.tris, 0]]
            fora = np.zeros(3)
            k = p.t.argmin()
            fora[k] = np.sign(p.c[k])
            monte.igual(m, p, p.tris[n @ fora > 0.9])
        elif len(p.tris) == 48 and p.t.max() < 0.2:
            bola(monte, p)
        else:
            monte.igual(m, p)
    for t in juntar(tabuas):
        meio = (t.mlo + t.mhi) / 2
        balcao = meio[2] > 1.2 and meio[1] > 1.4
        if np.sort(t.t)[1] < fina and not balcao:
            continue
        # Encostada na parede, a face de trás não aparece.
        k = np.abs(meio[[0, 2]]).argmax()
        costas = None
        if t.reta and np.sort(t.t)[0] < 0.08 and not balcao and meio[1] < 2.4:
            costas = np.array([-np.sign(meio[0]), 0, 0]) if k == 0 else np.array([0, 0, -np.sign(meio[2])])
        t.por(monte, costas)
    return monte


# --- As quatro -----------------------------------------------------------------------------------------------------------

def popular(m):
    ps = pecas(m)
    panos = [p for p in ps if p.sup == 'liso' and p.c[2] > 1.25 and p.t[0] > 0.25 and p.t[1] > 0.25]
    assert len(panos) == 3
    for k, p in enumerate(sorted(panos, key=lambda p: p.c[0])):
        ventar(m, p, p.hi[1], 0.055, k * 0.27)
    altas = [p for p in ps if p.sup == 'liso' and p.tom(*VIDRO, 0.02) and p.c[1] > 1.5]
    assert len(altas) == 8
    # Duas por casa, sempre com uma na frente.
    lado = {('f', -1): (0, 1), ('f', 1): (0, 2, 3), ('d', 1): (1,), ('e', 1): (2,), ('t', -1): (3,)}
    acesas = []
    for p in altas:
        x, z = p.c[0], p.c[2]
        onde = ('f', np.sign(x)) if z > 0.9 else ('t', np.sign(x)) if z < -0.9 else ('d' if x > 0 else 'e', np.sign(z))
        if onde in lado:
            fora = {'f': (0, 0, 1), 't': (0, 0, -1), 'd': (1, 0, 0), 'e': (-1, 0, 0)}[onde[0]]
            acesas.append((p, fora, AMBAR, lado[onde]))
    assert len(acesas) == 5
    return dict(Predio=m, Longe=longe(m, ps).malha(), Vidro=vidro(m, acesas))


def confortavel(m):
    ps = pecas(m)
    for p in ps:
        # Flor (pétalas ou miolo): 20 e 4 triângulos.
        if p.sup == 'liso' and len(p.tris) in (4, 20) and p.t.max() < 0.2:
            m['liso']['U'][p.v] = [0.018 if p.c[1] < 2 else 0.03, (p.c[0] + p.c[2]) * 0.4 % 1]
    frente = [p for p in ps if p.sup == 'liso' and p.tom(*VIDRO, 0.02) and p.c[2] > 0.9]
    sol = [p for p in ps if p.sup == 'liso' and abs(p.c[0]) < 0.01 and abs(p.c[1] - 1.24) < 0.02 and 0.15 < p.t[0] < 0.2]
    assert len(frente) == 2 and len(sol) == 1
    # Os cantos de pedra viram uma coluna cada um; do arco e do sol da porta fica a frente.
    liso = [p for p in ps if p.sup == 'liso']
    cantos = [p for p in liso if len(p.tris) == 10 and abs(abs(p.c[0]) - 0.98) < 0.02 and abs(abs(p.c[2]) - 0.88) < 0.02]
    fundos = [p for p in liso if len(p.tris) in (48, 96) and p.t[2] > 0.9]
    ramos = [p for p in liso if len(p.tris) in (36, 42)]
    flores = [p for p in liso if len(p.tris) == 20 and p.t.max() < 0.2]
    miolos = [p for p in liso if len(p.tris) == 4]
    assert len(cantos) == 32 and len(fundos) == 2 and len(ramos) == 29 and len(flores) == len(miolos) == 29
    monte = longe(m, ps, cantos + fundos + ramos + flores + miolos)
    junto = lambda l: (np.min([p.lo for p in l], 0), np.max([p.hi for p in l], 0), np.mean([p.cor for p in l], 0))
    for x in (-1, 1):
        for z in (-1, 1):
            lo, hi, cor = junto([p for p in cantos if p.c[0] * x > 0 and p.c[2] * z > 0])
            caixa(monte, lo, hi - [0, 0.001, 0], cor)
    for p in fundos:
        monte.igual(m, p, p.tris[m['liso']['N'][m['liso']['I'][p.tris, 0]][:, 2] > 0.9])
    vasos = {}
    for p in ramos + flores:
        onde = 'alto' if p.c[1] > 2 else (np.sign(p.c[2]), np.sign(p.c[0]))
        vasos.setdefault(onde, ([], []))[len(p.tris) == 20].append(p)
    assert len(vasos) == 5
    for onde, (verde, cores) in vasos.items():
        lo, hi, cor = junto(verde)
        caixa(monte, lo, hi - [0, 0.02, 0], cor, 0.05 if onde == 'alto' else 0.03)
        cores.sort(key=lambda p: p.c[0])
        a, b, _ = junto(cores)
        vento = m['liso']['U'][cores[0].v[0]]
        for k in range(3):
            x0, x1 = a[0] + (b[0] - a[0]) * (k + 0.08) / 3, a[0] + (b[0] - a[0]) * (k + 0.92) / 3
            z0, z1 = (a[2], b[2]) if onde == 'alto' or onde[0] > 0 else (b[2], a[2])
            y0, y1 = (b[1], b[1]) if onde == 'alto' else (a[1], b[1])
            monte.quad('liso', [(x0, y0, z1), (x1, y0, z1), (x1, y1, z0), (x0, y1, z0)], cores[k * 2 if len(cores) > 5 else k * 2 % 5].cor, (0, 1, 0), [vento] * 4)
    return dict(Predio=m, Longe=monte.malha(), Vidro=vidro(m, [(p, (0, 0, 1), MEL, (0, 1, 2, 3)) for p in frente + sol]))


def pedreira(m):
    ps = pecas(m)
    eixo = np.array([-2.37, 2.59])
    roda = [p for p in ps if p.lo[2] > -1.60 and p.hi[2] < -1.05 and np.abs(p.lo[:2] - eixo).max() < 0.76 and np.abs(p.hi[:2] - eixo).max() < 0.76 and p.t[2] < 0.3]
    corda = [p for p in ps if p.sup == 'liso' and abs(p.c[0] - 0.23) < 0.02 and p.t[0] < 0.08 and p.t[1] > 0.5]
    carga = [p for p in ps if p.sup == 'liso' and p.lo[1] > 2.45 and p.hi[1] < 3.35 and p.lo[0] > -0.3 and p.lo[2] > -1.2]
    assert len(corda) == 1 and len(carga) == 7, (len(corda), len(carga))
    soltas = roda + corda + carga
    resto = [p for p in ps if not any(p is q for q in soltas)]
    return dict(Predio=so(m, resto), Roda=so(m, roda), Corda=so(m, corda), Carga=so(m, carga))


def pedreira_2(nos):
    """Já vem com as peças separadas. O vidro dos dois lampiões fica no prédio, e a luz da noite por cima dele."""
    p, v = nos['Predio']['liso'], nos['Vidro']['liso']
    # A telha veio mais vermelha que a das vizinhas: o mesmo claro e escuro, nos tons da Casa de Ofícios.
    c = p['C'].copy()
    telha = (c[:, 0] > c[:, 1] * 2.5) & (c[:, 0] > 0.5)
    assert telha.sum() == 1512
    cume = telha & (c[:, 0] > 0.75)
    c[telha & ~cume] *= (1.0, 1.77, 2.0)
    c[cume] *= (0.99, 1.33, 1.8)
    p['C'] = c
    n = len(p['P'])
    for k in ('P', 'N', 'C', 'U'):
        p[k] = np.concatenate([p[k], v[k]])
    p['I'] = np.concatenate([p['I'], v['I'] + n])
    vidros = pecas({'liso': v})
    assert len(vidros) == 2
    lados = ((0, 0, 1), (0, 0, -1), (1, 0, 0), (-1, 0, 0))
    return dict(nos, Vidro=vidro(nos['Vidro'], [(q, fora, AMBAR, (0, 1, 2, 3)) for q in vidros for fora in lados]))


def casa_de_oficios(m):
    return dict(Predio=m)


def armazem_2(m):
    vidros = [p for p in pecas(m) if p.sup == 'liso' and p.tom(*VIDRO, 0.02)]
    assert len(vidros) == 8
    # Acendem as duas da frente e a mais da frente de cada lado.
    acesas = [(p, (0, 0, 1), MEL, (0, 1, 2, 3)) for p in vidros if p.c[2] > 0.7]
    acesas += [(p, (np.sign(p.c[0]), 0, 0), MEL, (0, 1, 2, 3)) for p in vidros if abs(p.c[0]) > 2 and p.c[2] > 0]
    assert len(acesas) == 4
    return dict(Predio=m, Vidro=vidro(m, acesas))


def creche(m):
    vidros = [p for p in pecas(m) if p.sup == 'liso' and p.tom(*VIDRO, 0.02)]
    assert len(vidros) == 4
    # Só as duas janelas que dão pro pátio; os fundos ficam escuros.
    acesas = [(p, (0, 0, 1), MEL, (0, 1, 2, 3)) for p in vidros if p.c[2] > -1]
    assert len(acesas) == 2
    return dict(Predio=m, Vidro=vidro(m, acesas))


if __name__ == '__main__':
    for pasta, faz in [('01-Casa-popular', popular), ('02-Casa-confortavel', confortavel), ('03-Pedreira', pedreira), ('04-Casa-de-Oficios', casa_de_oficios),
                       ('05-Armazem-2', armazem_2), ('06-Creche', creche), ('07-Pedreira-2', pedreira_2)]:
        arte = next((c for c in (os.path.join(sys.argv[1], pasta, n + '.glb') for n in (pasta, pasta[3:])) if os.path.exists(c)), None)
        if arte is None:
            continue
        nos = faz(ler(arte))
        for no in nos:
            if no != 'Vidro' and 'liso' in nos[no]:
                segurar_claros(nos[no]['liso'])
        gravar(faz.__name__, nos)
