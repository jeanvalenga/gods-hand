"""Traz pro jogo os GLB do visual florestal do GPTÉCO (ramos arte/florestal-*), sem mudar o desenho.

    python3 ferramentas/construcoes/florestal.py PASTA_DA_ARTE [OUTRA...]      (referencias/florestal-teste e florestal-construcoes)

Grava em godot/modelos/florestal/ a geometria de cada um (Predio, Longe, Vidro) e uma paleta só pra todos: três colunas (Eclipse,
Equilíbrio, Aurora), uma linha por peça. Na superfície lisa a UV.x segue sendo o vento e a UV.y vira a linha da paleta.
A cor do vértice da arte vem linear; o jogo usa sRGB."""
import json, os, struct, sys, zlib
import numpy as np
import trazer
from trazer import AMBAR, MEL, PARTES, TIPOS, pecas, segurar_claros

trazer.SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'modelos', 'florestal')
# A luz da noite fica à frente do vidro mesmo na versão de longe, que tem o vidro 1,1 cm mais saliente (popular).
FRENTE = 0.014
ESCALA = {'casa': 0.7, 'templo': 0.85}
# Nome novo entra no fim: a ordem é a das linhas da paleta.
NOMES = ('casa', 'popular', 'confortavel', 'templo', 'armazem', 'armazem_2', 'celeiro', 'santuario', 'totem', 'poco', 'mural', 'casa_de_oficios', 'pedreira', 'pedreira_2',
         'recanto', 'creche')
# Nós que ficam à parte: a chama e a água têm material próprio, e as peças da pedreira se mexem.
A_PARTE = ('Fogo', 'Agua', 'Roda', 'Corda', 'Carga', 'FrenteDeCorte')
# Materiais da arte que não são os do poço: a cor vem no vértice e o brilho é de construcoes_modelo.tinta.
# O pátio da pedreira veio a zero, colado no terreno, e piscava com ele: vai pra altura do pátio de antes.
PISO_DA_PEDREIRA = 0.046
OUTROS = {'Brasa': 'brasa', 'Agua': 'agua', 'Lampiao': 'liso'}


def srgb(c):
    c = np.clip(c, 0, 1)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def ler_png(b):
    """RGB de 8 bits sem entrelaçar, que é o que a arte manda."""
    larg, alt, bits, tipo, _, _, entrelaca = struct.unpack('>IIBBBBB', b[16:29])
    assert (bits, tipo, entrelaca) == (8, 2, 0)
    dados, k = b'', 8
    while k < len(b):
        n = struct.unpack('>I', b[k:k + 4])[0]
        if b[k + 4:k + 8] == b'IDAT':
            dados += b[k + 8:k + 8 + n]
        k += 12 + n
    cru, passo = zlib.decompress(dados), larg * 3
    r = np.zeros((alt, passo), int)
    for y in range(alt):
        filtro, linha = cru[y * (passo + 1)], cru[y * (passo + 1) + 1:(y + 1) * (passo + 1)]
        for x in range(passo):
            a, c = (r[y, x - 3], r[y - 1, x - 3] if y else 0) if x >= 3 else (0, 0)
            cima = r[y - 1, x] if y else 0
            p = a + cima - c
            paeth = min((a, cima, c), key=lambda q: abs(p - q))
            r[y, x] = (linha[x] + (0, a, cima, (a + cima) // 2, paeth)[filtro]) & 255
    return r.reshape(alt, larg, 3)


def gravar_png(nome, img):
    alt, larg, _ = img.shape
    bloco = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
    cru = b''.join(b'\0' + img[y].astype(np.uint8).tobytes() for y in range(alt))
    with open(os.path.join(trazer.SAIDA, nome), 'wb') as arq:
        arq.write(b'\x89PNG\r\n\x1a\n' + bloco(b'IHDR', struct.pack('>IIBBBBB', larg, alt, 8, 2, 0, 0, 0)) + bloco(b'IDAT', zlib.compress(cru, 9)) + bloco(b'IEND', b''))


# Linha 0: igual nos três.
IGUAL = ((255,) * 3, (0,) * 3)
linhas = [(IGUAL,) * 3]


def ler(caminho):
    b = open(caminho, 'rb').read()
    n = struct.unpack('<I', b[12:16])[0]
    j, dados = json.loads(b[20:20 + n]), b[28 + n:]

    def pedaco(v):
        v = j['bufferViews'][v]
        return dados[v.get('byteOffset', 0):v.get('byteOffset', 0) + v['byteLength']]

    def lista(i):
        a = j['accessors'][i]
        t, c = np.dtype(TIPOS[a['componentType']]), PARTES[a['type']]
        r = np.frombuffer(pedaco(a['bufferView']), t, a['count'] * c, a.get('byteOffset', 0)).reshape(-1, c)
        return r / np.iinfo(t).max if a.get('normalized') else r
    mats = {m['name']: m for m in j['materials']}
    foto = lambda t: ler_png(pedaco(j['images'][j['textures'][t['index']]['source']]['bufferView']))[:, 0]
    paletas = [f for nome in ('Eclipse', 'Aurora') for f in (foto(mats[nome]['pbrMetallicRoughness']['baseColorTexture']), foto(mats[nome]['emissiveTexture']))]
    minhas = []
    for a, b, c, d in zip(*[p.tolist() for p in paletas]):
        k = ((tuple(a), tuple(b)), IGUAL, (tuple(c), tuple(d)))
        if k not in linhas:
            linhas.append(k)
        minhas.append(linhas.index(k))
    nos = {}
    for no in j['nodes']:
        if 'mesh' not in no:                                       # a Entrada do celeiro; o jogo já tem a dele no mesmo lugar
            continue
        assert not any(k in no for k in ('translation', 'rotation', 'scale', 'matrix')), no
        r = nos[no['name']] = {}
        for p in j['meshes'][no['mesh']]['primitives']:
            q, s = p['attributes'], j['materials'][p['material']]['name']
            u = lista(q['TEXCOORD_0']).astype(np.float64).copy()
            if s == 'liso':
                troca = 'KHR_materials_variants' in p.get('extensions', {})
                qual = np.floor(u[:, 1] * len(minhas)).astype(int) if troca else np.zeros(len(u), int)
                assert not troca or np.abs(u[:, 1] * len(minhas) - qual - 0.5).max() < 0.01, 'UV fora do centro da amostra'
                u[:, 1] = np.array(minhas)[qual] if troca else 0
            r[OUTROS.get(s, s)] = dict(P=lista(q['POSITION']), N=lista(q['NORMAL']), C=srgb(lista(q['COLOR_0'])[:, :3]), U=u, I=lista(p['indices']).reshape(-1, 3).astype(np.int64))
    return nos


def somar(malhas):
    r = {}
    for m in malhas:
        for s, q in m.items():
            if s not in r:
                r[s] = {k: v.copy() for k, v in q.items()}
            else:
                n = len(r[s]['P'])
                r[s] = {k: np.concatenate([r[s][k], q[k] + (n if k == 'I' else 0)]) for k in q}
    return r


def luz(m, cor, modos):
    """O nó Vidro da arte vira a luz: cor âmbar, e os quatro jeitos de acender (ceu.gd) por vidro."""
    q = m['liso']
    c = (q['P'][q['I']].mean(1) * 100).round()
    jeito = np.zeros((len(q['P']), 4))
    for t, k in zip(q['I'], c):
        jeito[t] = modos(k / 100)
    return {'liso': dict(P=q['P'] + q['N'] * FRENTE, N=q['N'], C=np.tile(np.clip(np.array(cor) / 255, 0, 1), (len(q['P']), 1)), U=jeito[:, :2], U2=jeito[:, 2:], I=q['I'])}


def modos_da_popular(c):
    """Como na de hoje: duas janelas por casa, sempre com uma na frente."""
    if c[2] > 0:
        return (1, 1, 0, 0) if c[0] < -0.3 else (0, 0, 1, 1) if c[0] > 0.3 else (1, 0, 1, 0)
    return (0, 1, 0, 0) if c[1] < 1.5 else (0, 0, 0, 1)


def folhas_das_casas(t, prontos):
    # Linhas das folhas na paleta conjunta. Mantém nervuras, madeira e a coluna do Eclipse.
    folhas = {
        'casa': [7, 8, 9],
        'popular': [*range(25, 33), *range(35, 40)],
        'confortavel': [59, 60, 62, 63, 64, 65, 66, 67],
    }
    for nome, linhas in folhas.items():
        for outro, nos in prontos.items():
            for parte in ('Predio', 'Longe'):
                if parte in nos and 'liso' in nos[parte]:
                    usadas = set(nos[parte]['liso']['U'][:, 1])
                    if outro != nome:
                        assert usadas.isdisjoint(linhas), (nome, outro, parte)
                    elif parte == 'Predio':
                        assert usadas.issuperset(linhas), (nome, parte)
        if nome == 'confortavel':
            # Volta ao verde da folha, reduzindo o azul que predomina sob o sol.
            t[linhas, 1] = t[linhas, 2]
            t[linhas, 2, 0] = (168, 195, 116)
            t[linhas, 2, 1] = 0
        elif nome == 'popular':
            t[linhas, 1] = t[linhas, 2]
            t[linhas, 2, 0] = (58, 255, 230)
            t[linhas, 2, 1] = (0, 34, 23)
        else:
            # A palha já começa amarela. Clareia as dobras sem apagar o sombreado.
            t[linhas, 1, 0] = (255, 255, 142)
            t[linhas, 1, 1] = (20, 21, 0)
            t[linhas, 2, 0] = (60, 175, 142)


if __name__ == '__main__':
    os.makedirs(trazer.SAIDA, exist_ok=True)
    prontos = {}
    for nome in NOMES:
        nos = ler(next(c for c in (os.path.join(pasta, nome + '.glb') for pasta in sys.argv[1:]) if os.path.exists(c)))
        if nome == 'casa_de_oficios':                              # as brasas da forja, acesas de dia também
            nos['Fogo'] = nos.pop('Vidro')
        elif nome in ('pedreira_2', 'recanto', 'creche'):                    # o vidro do lampião fica no prédio, e a luz da noite por cima dele
            nos['Predio'], nos['Longe'] = somar([nos['Predio'], nos['Vidro']]), somar([nos['Longe'], nos['Vidro']])
        if nome in ('pedreira', 'pedreira_2', 'recanto', 'creche'):          # o chão e a rocha vieram na linha do dourado: no Eclipse ficavam vermelhos
            for no in ('Predio', 'Longe'):
                q = nos[no]['liso']
                q['U'][(q['U'][:, 1] == 1) & (np.ptp(q['C'], axis=1) < 0.58 * q['C'].max(1)), 1] = 0
        if nome in ('pedreira', 'pedreira_2'):
            for no in ('Predio', 'Longe'):
                chao = [q for q in pecas(nos[no]) if q.hi[1] == 0]
                assert len(chao) == 1
                alto = nos[no]['liso']['P'].copy()
                alto[chao[0].v, 1] = PISO_DA_PEDREIRA
                nos[no]['liso']['P'] = alto
        novo = dict(Predio=somar([m for n, m in nos.items() if n not in A_PARTE + ('Longe', 'Vidro')]))
        if 'Longe' in nos:
            novo['Longe'] = nos['Longe']
        novo.update((n, nos[n]) for n in A_PARTE if n in nos)
        if 'Vidro' in nos:
            novo['Vidro'] = luz(nos['Vidro'], AMBAR if nome in ('popular', 'pedreira_2', 'recanto', 'creche') else MEL, modos_da_popular if nome == 'popular' else lambda c: (1, 1, 1, 1))
        # A casa inicial e o templo o jogo encolhe depois: a folga do vidro é em metros do mundo.
        if nome in ESCALA:
            q = novo['Vidro']['liso']
            q['P'] = q['P'] + q['N'] * FRENTE * (1 / ESCALA[nome] - 1)
        prontos[nome] = novo
    t = np.array(linhas)  # linha, coluna, cor ou brilho, rgb
    folhas_das_casas(t, prontos)
    for nome, nos in prontos.items():
        for no in nos:
            if no != 'Vidro' and 'liso' in nos[no]:
                q = nos[no]['liso']
                q['U'][:, 1] = (q['U'][:, 1] + 0.5) / len(linhas)
                segurar_claros(q)
        trazer.gravar(nome, nos)
    gravar_png('paleta.png', t[:, :, 0])
    gravar_png('paleta_brilho.png', t[:, :, 1])
    print(len(linhas), 'linhas na paleta')
