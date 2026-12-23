#!/bin/bash
# Repete o atalho do Jean: cópia antiga já importada, recebe a versão nova e abre direto, sem importar.
# Pega arquivo novo que só funciona depois da importação (PNG, GLB, fonte, som).
# Uso, na raiz do repositório, com tudo commitado: testes/atualizar-sem-importar.sh [commit antigo, padrão HEAD~1]
set -e
antigo=$(git rev-parse "${1:-HEAD~1}")
novo=$(git rev-parse HEAD)
pasta=$(mktemp -d)
git clone -q --no-checkout . "$pasta/jogo"
cd "$pasta/jogo"
git checkout -q "$antigo"
# A primeira importação reclama das fontes que ainda não existem; o que vale é o começo do jogo, lá embaixo.
godot --headless --path godot --import >/dev/null 2>&1 || true
git checkout -qf "$novo"
XDG_DATA_HOME="$pasta/dados" timeout 120 godot --headless --path godot --quit-after 600 >"$pasta/saida.txt" 2>&1 || true
if grep -q "Failed loading resource\|Failed to load script\|SCRIPT ERROR" "$pasta/saida.txt"; then
	grep -m 12 "ERROR" "$pasta/saida.txt"
	echo "FALHOU: a versão nova não abre sem importar ($pasta/saida.txt)"
	exit 1
fi
echo "OK: ${novo:0:7} abre em cima de ${antigo:0:7} sem importar"
