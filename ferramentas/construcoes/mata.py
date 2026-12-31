"""Traz pro jogo as árvores e a pedra do visual florestal do GPTÉCO (ramo arte/ilha-florestal), sem mudar o desenho.

    python3 ferramentas/construcoes/mata.py PASTA_DA_ARTE      (referencias/ilha-florestal/modelos)

O arquivo entra como veio. Só a cor do vértice muda, como nas construções: a da arte vem linear e o jogo usa sRGB (oito bits não dão
conta do escuro linear), e os tons claros são segurados pro sol do jogo não estourar a pedra em branco.
Quem junta a versão de longe e veste a copa é godot/copas.gd."""
import json, os, struct, sys
import numpy as np
from florestal import srgb
from trazer import segurar_claros

SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'godot', 'modelos')

for nome in ('arvore', 'arvore_b', 'frutifera', 'pinheiro', 'pedra'):
    b = bytearray(open(os.path.join(sys.argv[1], nome + '.glb'), 'rb').read())
    n = struct.unpack('<I', b[12:16])[0]
    j = json.loads(b[20:20 + n])
    nos = [no.get('name') for no in j['nodes']]
    assert nos == [nome] + ([] if nome == 'pedra' else ['Longe']), nos
    assert not any(k in no for no in j['nodes'] for k in ('translation', 'rotation', 'scale', 'matrix'))
    feitos = set()
    for m in j['meshes']:
        assert len(m['primitives']) == 1
        i = m['primitives'][0]['attributes']['COLOR_0']
        a = j['accessors'][i]
        v = j['bufferViews'][a['bufferView']]
        assert (a['componentType'], a['type']) == (5126, 'VEC3') and 'byteStride' not in v and i not in feitos
        feitos.add(i)
        onde = 28 + n + v.get('byteOffset', 0) + a.get('byteOffset', 0)
        tam = a['count'] * 12
        q = dict(C=srgb(np.frombuffer(bytes(b[onde:onde + tam]), '<f4').reshape(-1, 3)))
        segurar_claros(q)
        b[onde:onde + tam] = q['C'].astype('<f4').tobytes()
    open(os.path.join(SAIDA, nome + '.glb'), 'wb').write(b)
    print(nome, sum(j['accessors'][m['primitives'][0]['indices']]['count'] // 3 for m in j['meshes'][:1]), 'triângulos')
