"""Traz pro jogo as plantas e a terra do visual florestal do GPTÉCO (ramo arte/ilha-florestal).

    python3 ferramentas/construcoes/chao.py PASTA_DA_ARTE PASTA_PROVISORIA      (referencias/ilha-florestal/modelos)
    godot --headless --path godot --script ../ferramentas/construcoes/chao_guardar.gd -- PASTA_PROVISORIA

plantas.glb vai pra godot/modelos/ com a cor do vértice em sRGB. A terra vira .res (o jogo abre sem importar).
O calçamento e o mosaico da praça são os do jogo (praca_modelo.gd, praca.gdshader e ferramentas/ladrilho/gerar.py), não os da arte:
o Jean preferiu o piso de antes (30 dez)."""
import json, os, struct, sys
import numpy as np
from PIL import Image
from florestal import srgb

arte, saida = sys.argv[1:3]
aqui = os.path.dirname(os.path.abspath(__file__))

b = bytearray(open(os.path.join(arte, 'plantas.glb'), 'rb').read())
n = struct.unpack('<I', b[12:16])[0]
j = json.loads(b[20:20 + n])
assert [no['name'] for no in j['nodes']] == ['Samambaia', 'Cogumelo', 'Lavanda', 'Margarida', 'Moita']
for m in j['meshes']:
    a = j['accessors'][m['primitives'][0]['attributes']['COLOR_0']]
    v = j['bufferViews'][a['bufferView']]
    assert (a['componentType'], a['type']) == (5126, 'VEC3') and 'byteStride' not in v
    onde, tam = 28 + n + v.get('byteOffset', 0) + a.get('byteOffset', 0), a['count'] * 12
    b[onde:onde + tam] = srgb(np.frombuffer(bytes(b[onde:onde + tam]), '<f4')).astype('<f4').tobytes()
open(os.path.join(aqui, '..', '..', 'godot', 'modelos', 'plantas.glb'), 'wb').write(b)

# As falhas da terra, por onde a grama aparece na beira: ruído que repete, no alfa.
def ruido(lado, voltas, semente):
    s = np.random.default_rng(semente)
    y, x = np.mgrid[0:lado, 0:lado] * 2 * np.pi / lado
    r = sum(s.uniform(0.4, 1) * np.sin(a * x + c * y + s.uniform(0, 6.28)) / (a * a + c * c) ** 0.45
            for a in range(-voltas, voltas + 1) for c in range(0, voltas + 1) if (a, c) != (0, 0))
    r = (r - r.mean()) / r.std()
    return np.clip(0.9 + 0.55 * r, 0, 1)

# Um pouco mais escura que na arte, pra ficar abaixo do ladrilho e da praça na vista.
TOM = (0.74, 0.77, 0.82)
terra = np.array(Image.open(os.path.join(arte, 'terra.png')).convert('RGB').resize((512, 512), Image.LANCZOS)).astype(float) / 255 * TOM
Image.fromarray((np.dstack([terra, ruido(512, 14, 7)]) * 255).round().astype(np.uint8)).save(os.path.join(saida, 'terra.png'))
