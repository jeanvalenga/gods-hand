# AGENTS.md — God's Hand

Guia rápido pra qualquer IA ou pessoa que for continuar este projeto.

## O que é
God's Hand é um god game 3D original que roda no navegador (three.js r149). Você é uma mão divina sobre a Ilha de Ávora: pega e arremessa árvores, pedras e aldeões, constrói casas e estradas, ganha fé com as rezas e usa milagres (Chuva e Fogo). Tem o Tutu, um gatinho que aprende com carinho e tapa, e uma barra de alinhamento entre Cruel e Bondoso. O objetivo é fazer a vila virar Cidade.

A ideia é chegar perto do estilo dos god games clássicos do gênero (cidade organizada, construções, quests, várias ilhas, conquista por admiração ou força), **sem copiar nomes, textos, personagens ou arte de jogos existentes**.

Jogo publicado: https://jeanvalenga.github.io/gods-hand/ (GitHub Pages, branch main, raiz).

## Arquivos
- `index.html`: o jogo inteiro numa página só (HTML, CSS e JS). O código do jogo fica dentro de `<script type="text/plain" id="game">` e é executado depois que o three.js carrega.
- `aldeao.json`: modelo 3D animado dos aldeões (Quaternius, CC0) em base64 dentro de um JSON.
- `tests/`: testes automáticos em Node, sem navegador, com uma cena 3D falsa (jsdom). Um arquivo por tarefa (`town_test`, `road_test`, `rot_test`, `drag_test`, `grip_test`, `tray_test`, `save_test`, `vill_test`) e o `harness.js` geral.
- `backlog.md`: fases, tarefas, critérios de pronto, lista de regressão e ajustes pendentes.
- `COMO_RODAR.md`: controles e como abrir o jogo.

## Rodar o jogo
Precisa de servidor web (abrir com `file://` não carrega o `aldeao.json`) e de um navegador com WebGL:
```
python3 -m http.server 8000
```
Abra http://localhost:8000 e clique em **Começar**. O jogo salva sozinho no navegador (localStorage).

## Rodar os testes
Na raiz do repositório, com Node 18+ e Python 3:
```
cd tests
npm install --no-save --package-lock=false jsdom@26.1.0 three@0.149.0
python3 -c "import re;s=open('../index.html').read();open('game.js','w').write(re.findall(r'<script[^>]*>([\s\S]*?)</script>',s)[-1])"
falhas=0
for t in town_test road_test rot_test drag_test grip_test tray_test save_test vill_test harness; do
  node "$t.js" ../index.html game.js || falhas=1
done
test "$falhas" -eq 0
```
Quando passam, os oito arquivos `*_test.js` terminam com "TUDO OK" e `harness.js` termina com "OK no exceptions". Não suba `game.js` nem `node_modules`.

## Onde paramos
- Fase 1 (base da cidade) está feita: 1.1 a 1.7 no backlog.
- Em andamento, antes da Fase 2:
  - Ajustes pós-Fase 1, já no código e aguardando revisão jogando: molde mais rápido (arrastar a partir de qualquer parte da casa ou de uma estrada pronta já pega o molde sem mover o mapa; segurar ~0,3 s também pega; clique simples não pega) e aldeões desviando de construções (testes `drag_test`, `rot_test`, `vill_test`).
- Depois: Fase 2 (comida e profissões), Fase 3 (construções novas), Fase 4 (ilhas e conquista). Detalhes e critérios no `backlog.md`.

## Regras de trabalho
- Uma tarefa por vez, na ordem do backlog.
- Sugerir melhorias e esperar o Jean aprovar antes de mudar o jogo. Bugs e ajustes óbvios podem ser corrigidos direto e devem entrar no resumo.
- Rodar todos os testes e conferir os critérios de pronto e a lista de regressão do backlog. Enviar um resumo e uma lista curta para o Jean jogar e conferir a imagem. Esperar a aprovação dele antes de iniciar a fase seguinte.
- Escrever ou ajustar o teste da tarefa em `tests/`.
- Ao terminar, atualizar o `backlog.md` (marcar feito, anotar o que ficou pendente).
- Fazer o commit em uma branch da tarefa, com mensagem clara, e abrir pull request para `main`. O Jean faz o merge e o GitHub Pages publica.
- Nada de chaves, senhas ou dados pessoais no repositório.
- Manter o crédito do modelo dos aldeões (Quaternius, CC0) na tela de início.
