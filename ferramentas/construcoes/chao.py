"""Traz pro jogo as plantas, a terra e a faixa de folhas do visual florestal do GPTÉCO (ramo arte/ilha-florestal).

    python3 ferramentas/construcoes/chao.py PASTA_DA_ARTE PASTA_PROVISORIA      (referencias/ilha-florestal/modelos)
    godot --headless --path godot --script ../ferramentas/construcoes/chao_guardar.gd -- PASTA_PROVISORIA

plantas.glb vai pra godot/modelos/ com a cor do vértice em sRGB. A terra e a faixa viram .res (o jogo abre sem importar). A faixa é a mesma
folha oito vezes em volta da praça: guarda uma só, desenrolada (x em volta, y do meio pra fora). O calçamento segue de pedra em relevo
(praca_modelo.gd e ferramentas/ladrilho/gerar.py): da arte da praça e do ladrilho vieram as cores."""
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

f = np.array(Image.open(os.path.join(arte, 'faixa_folhas.png')).convert('RGBA')).astype(float) / 255
LARG, ALT, DE, ATE = 1024, 256, 0.69, 0.905            # raios da faixa, em partes do raio da praça (praca.gdshader)
f[..., :3] *= f[..., 3:]
ang = (np.arange(LARG * 2) + 0.5) / (LARG * 2) * 2 * np.pi / 8
raio = (DE + (np.arange(ALT * 2) + 0.5) / (ALT * 2) * (ATE - DE)) * f.shape[0] / 2
ang, raio = np.meshgrid(ang, raio)
x, y = f.shape[1] / 2 - 0.5 + raio * np.cos(ang), f.shape[0] / 2 - 0.5 + raio * np.sin(ang)
i, k = x.astype(int), y.astype(int)
u, v = (x - i)[..., None], (y - k)[..., None]
p = f[k, i] * (1 - u) * (1 - v) + f[k, i + 1] * u * (1 - v) + f[k + 1, i] * (1 - u) * v + f[k + 1, i + 1] * u * v
p = p.reshape(ALT, 2, LARG, 2, 4).mean((1, 3))
cor = np.where(p[..., 3:] > 0.004, p[..., :3] / np.maximum(p[..., 3:], 0.004), np.array([0.72, 0.52, 0.27]))   # fora dela, o tom do contorno
Image.fromarray((np.clip(np.dstack([cor, p[..., 3]]), 0, 1) * 255).round().astype(np.uint8)).save(os.path.join(saida, 'faixa.png'))
