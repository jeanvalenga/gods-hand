# Como rodar as suítes

Tirado do AGENTS.md em 29 dez. **Durante o trabalho, só a suíte do sistema mexido. Todas, uma vez só, no fim da rodada, mostrando só as falhas.** O nome da suíte de cada sistema está no [guia por sistema](../guia-sistemas.md). A bateria feita jogando é outra: [bateria-jogando.md](bateria-jogando.md).

## Godot

A partir da raiz, com Godot 4.8 no PATH. Primeiro importar, e de novo depois de mudar `textos.csv` ou arquivo de arte:

```
godot --headless --path godot --import
```

Uma suíte (o caso, no fim, só nas que aceitam nomes de casos):

```
godot --headless --path godot --script res://tests/oficios_test.gd -- nome_do_caso
```

Estas pedem quadro fixo, com `--fixed-fps N` logo depois de `--headless`:

| Quadros | Suítes |
|---|---|
| 60 | `bolsao_test`, `copia_melhorada_test`, `equilibrio_test`, `estrada_test`, `fe_test`, `inclinacao_test`, `melhoria_armazem_test` |
| 30 e depois 144 | `animacao_test`, uma vez em cada |

Todas, só com o resumo e as falhas (bash; no Windows, o Git Bash serve):

```bash
saida=$(mktemp -d)
roda() {
  godot --headless ${2:+--fixed-fps $2} --path godot --script res://tests/$1.gd > "$saida/$1$2.log" 2>&1
  if [ $? -ne 0 ] || grep -q 'SCRIPT ERROR' "$saida/$1$2.log"; then
    echo "FALHOU $1 $2"; grep -E ' false$|SCRIPT ERROR' "$saida/$1$2.log" | head -20
  fi
}
for f in godot/tests/*_test.gd; do
  n=$(basename "$f" .gd)
  case $n in
    animacao_test) roda $n 30; roda $n 144 ;;
    bolsao_test|copia_melhorada_test|equilibrio_test|estrada_test|fe_test|inclinacao_test|melhoria_armazem_test) roda $n 60 ;;
    *) roda $n ;;
  esac
done
echo "Fim. Logs em $saida"
```

- Conferir o código de saída, os erros no console e a linha final TUDO OK (a `paisagem_test` não escreve essa linha). O modo headless não verifica a imagem.
- `animacao_test`: acima de 60 fps há quadros sem passo de física. O monitor `godot/monitor_deslize.gd` conta só os quadros com física, e o teste prova que ele acusa a animação congelada de propósito.
- Diagnóstico de deslize no jogo: `godot/diagnostico_deslize.gd`, ligado com `-- --diagnostico-deslize` ou no export com a etiqueta `diagnostico_deslize`. Grava `deslizes.txt` ao lado do .exe, e F8 marca "vi deslizar".
- Simuladores (`godot/tests/*_sim.gd`): longos, só quando o Jean pedir. Os da revisão de 2 jan:
  - `maluca_sim.gd`: partida inteira com uma mão que pega, arremessa, lança os quatro milagres, constrói, demole, salva e abre ao acaso, e confere material, reservas, gente travada e vida a cada passo. `SEMENTE=11 PARTIDA=60 [MONTADA=160] godot --headless --fixed-fps 60 --path godot --script res://tests/maluca_sim.gd`. Cada falha sai com o minuto e os últimos atos.
  - `peso_sim.gd`: CPU por quadro na cidade do testador de FPS, com todos inteiros, 1 ferido em 10, todos feridos e a esfera cheia. `GENTE=300 SEMENTE=1 godot --headless --path godot --script res://tests/peso_sim.gd`. Medir com a máquina parada; de uma partida pra outra varia uns 15%.
- Versionar .import e .uid e ignorar o cache .godot.
- Controles e modo de teste com 999 madeiras: [COMO_RODAR.md](../COMO_RODAR.md).

## Simulação de famílias (Node)

Rodar com `node ferramentas/familias.js` e verificar com `node --test tests/familias.test.cjs tests/populacao.test.cjs`. [Estudo](../planejamento.md#famílias-e-autonomia).

## Rodar a versão web no navegador

Precisa de servidor web (abrir com `file://` não carrega o `aldeao.json`) e de um navegador com WebGL:

```
python -m http.server 8000
```

No Linux/macOS, troque `python` por `python3` (aqui e nos testes). Abra http://localhost:8000 e clique em **Começar**. O jogo salva sozinho no navegador (localStorage).

## Testes da versão web

Ficam em `tests/`, em Node 18+, sem navegador, com uma cena 3D falsa (jsdom): um arquivo por tarefa e o `harness.js` geral.

```
cd tests
npm install --no-save --package-lock=false jsdom@26.1.0 three@0.149.0
python -X utf8 -c "import re;s=open('../index.html').read();open('game.js','w').write(re.findall(r'<script[^>]*>([\s\S]*?)</script>',s)[-1])"
for t in town_test road_test rot_test drag_test grip_test tray_test save_test vill_test assets_test harness; do node $t.js ../index.html game.js; done
```

Quando passam, os nove arquivos `*_test.js` terminam com "TUDO OK" e `harness.js` termina com "OK no exceptions". Não suba `game.js` nem `node_modules`.
