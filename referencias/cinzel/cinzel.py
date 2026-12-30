"""Ávora • blender -b -t 4 --python-exit-code 1 -P cinzel.py
Exporta cinzel.glb junto deste script. Blender 4.3, metros, Y vertical no GLB.
"""
import bpy
from math import cos, sin, tau
from pathlib import Path

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.unit_settings.system = 'METRIC'
destino = Path(__file__).resolve().with_suffix('.glb')
pecas = {nome: ([], [], []) for nome in ('Cabo','Aros','Cristal','Runa')}

def face(nome, pontos, tom=1):
    verts, faces, tons = pecas[nome]
    faces.append(list(range(len(verts), len(verts)+len(pontos))))
    verts.extend(pontos)
    tons.append(tom)

def corpo(nome, perfil, n=12, tons=None):
    # Seções em X. Faces largas horizontais no encaixe da runa.
    secoes = [[(x,r*cos(tau*(i+.5)/n),r*sin(tau*(i+.5)/n))
               for i in range(n)] for x,r in perfil]
    face(nome,secoes[0][::-1],.6)
    for k,(a,b) in enumerate(zip(secoes,secoes[1:])):
        for i in range(n):
            t = (tons[k] if tons else 1) * (1,.85,.96,.76,.92)[i%5]
            face(nome,[a[i-1],a[i],b[i],b[i-1]],t)
    face(nome,secoes[-1],.84)

def aro(x, largura, r, borda=.014):
    a,b = x-largura/2,x+largura/2
    corpo('Aros',[(a,r-borda),(a+borda,r),(b-borda,r),(b,r-borda)],
          tons=[1,.75,.98])

# A mão ocupa o trecho central sem anéis, com 20 cm de diâmetro.
corpo('Cabo',[(-.68,.126),(-.52,.126),(-.42,.10),(.43,.10),
              (.54,.117),(.68,.117),(.78,.135)])
corpo('Aros',[(-.75,.115),(-.727,.158),(-.65,.158),(-.623,.135),(-.62,.102)],
      tons=[.93,.74,1,.5])
aro(-.536,.064,.142)
aro(.50,.062,.135)
aro(.603,.036,.13,.009)

# Encaixe octogonal de bronze envelhecido.
corpo('Aros',[(.66,.114),(.71,.161),(.75,.189),(.79,.178),
              (1.14,.178),(1.19,.20),(1.24,.18)],8,[.56,1,.82,.23,.95,.52])
aro(.745,.064,.193)
aro(1.177,.078,.208)
# Runa nas quatro faces. Losango vazado e seta de crescimento.
for angle in (0,tau/4,tau/2,3*tau/4):
    def trait(points):
        pts = [(x,y*cos(angle)-.1655*sin(angle),y*sin(angle)+.1655*cos(angle))
               for x,y in points]
        face('Runa',pts)
    ext = [(.801,0),(.925,-.062),(1.024,0),(.925,.062)]
    inte = [(.868,0),(.925,-.029),(.975,0),(.925,.029)]
    for i in range(4):
        trait([ext[i-1],ext[i],inte[i],inte[i-1]])
    trait([(1.008,-.06),(1.066,-.06),(1.138,0),(1.077,0)])
    trait([(1.077,0),(1.138,0),(1.066,.06),(1.008,.06)])

# Cristal lapidado. O chanfro final desemboca num fio reto de 56 cm.
def secao(x,w,h,k):
    return [(x,y*w,z*h) for y,z in [(1,0),(k,.72),(0,1),(-k,.72),
                                    (-1,0),(-k,-.72),(0,-1),(k,-.72)]]
aneis = [secao(*p) for p in [(1.206,.153,.135,.65),(1.32,.178,.155,.62),
         (1.677,.266,.118,.69),(1.807,.30,.058,.81),(1.85,.28,.012,.92)]]
face('Cristal',aneis[0][::-1],.42)
for k,(a,b) in enumerate(zip(aneis,aneis[1:])):
    for i in range(8):
        luz = [.48,1,.88,.38,.55,.96,.77,.47][i] * [.5,1,.83,1][k]
        face('Cristal',[a[i],a[(i+1)%8],b[(i+1)%8],b[i]],luz)
face('Cristal',aneis[-1])

def linear(v):
    s = v/255
    return s/12.92 if s<=.04045 else ((s+.055)/1.055)**2.4

def criar(nome,cor,metal,rugosidade):
    vs,fs,tons = pecas[nome]
    mesh = bpy.data.meshes.new(nome)
    mesh.from_pydata(vs,[],fs)
    mesh.update()
    ob = bpy.data.objects.new(nome,mesh)
    bpy.context.collection.objects.link(ob)
    mat = bpy.data.materials.new(nome)
    mat.use_nodes = True
    bs = mat.node_tree.nodes.get('Principled BSDF')
    bs.inputs['Base Color'].default_value = [linear(v) for v in bytes.fromhex(cor)]+[1]
    bs.inputs['Metallic'].default_value = metal
    bs.inputs['Roughness'].default_value = rugosidade
    mesh.materials.append(mat)
    if nome!='Runa':
        cores = mesh.color_attributes.new(name='Facetas',type='FLOAT_COLOR',domain='CORNER')
        for pol,t in zip(mesh.polygons,tons):
            for j in pol.loop_indices:
                cores.data[j].color = (t,t,t,1)
    return sum(len(f)-2 for f in fs)

total = sum(criar(*p) for p in [('Cabo','79402A',0,.80),('Aros','DF9C50',.48,.42),
                                ('Cristal','42E0C4',.08,.24),('Runa','42E0C4',0,.36)])
assert total <= 1500
print(total,'triângulos')
bpy.ops.export_scene.gltf(filepath=str(destino),export_format='GLB',
    export_yup=True,export_animations=False,export_vertex_color='ACTIVE')
