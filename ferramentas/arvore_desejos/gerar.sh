#!/bin/bash
# Refaz a Árvore dos Desejos: gerar.sh. Precisa de Python 3 com numpy, scipy, pillow, trimesh e embreex, e do Godot 4.8 como `godot`.
set -e
cd "$(dirname "$0")"; aqui=$PWD; jogo=$aqui/../../godot
python3 texturas.py; python3 faz.py "$aqui/sai"
godot --headless --path "$jogo" --script "$aqui/converter.gd" -- "$aqui/sai"
python3 -c "
s=open('modelo.gd').read().replace('#PONTOS\n',open('sai/pontos.txt').read()); open('$jogo/arvore_desejos.gd','w').write(s)"
