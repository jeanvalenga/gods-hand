# AGENTS.md — God's Hand

Guia rápido pra qualquer IA ou pessoa que for continuar este projeto.

## O que é
God's Hand é um god game 3D original que roda no navegador (three.js r149). Você é uma mão divina sobre a Ilha de Ávora: pega e arremessa árvores, pedras e aldeões, constrói casas e estradas, ganha fé com as rezas e usa milagres (Chuva e Fogo). Tem o Tutu, um gatinho que aprende com carinho e tapa, e uma barra de alinhamento entre Cruel e Bondoso. O objetivo é fazer a vila virar Cidade.

A ideia é chegar perto do estilo dos god games clássicos do gênero (cidade organizada, construções, quests, várias ilhas, conquista por admiração ou força), **sem copiar nomes, textos, personagens ou arte de jogos existentes**.

Jogo publicado: https://jeanvalenga.github.io/gods-hand/ (GitHub Pages, branch main, raiz).

## Arquivos
- `index.html`: o jogo inteiro numa página só (HTML, CSS e JS). O código do jogo fica dentro de `<script type="text/plain" id="game">` e é executado depois que o three.js carrega.
- `aldeao.json`: modelo 3D animado dos aldeões (Quaternius, CC0) em base64 dentro de um JSON.
- `tests/`: testes automáticos em Node, sem navegador, com uma cena 3D falsa (jsdom). Um arquivo por tarefa (`town_test`, `road_test`, `rot_test`, `drag_test`, `grip_test`, `tray_test`, `save_test`, `vill_test`, `assets_test`) e o `harness.js` geral.
- `backlog.md`: fases, tarefas, critérios de pronto, lista de regressão e ajustes pendentes.
- `COMO_RODAR.md`: controles e como abrir o jogo.

## Rodar o jogo
Precisa de servidor web (abrir com `file://` não carrega o `aldeao.json`) e de um navegador com WebGL:
```
python -m http.server 8000
```
No Linux/macOS, troque `python` por `python3` (aqui e nos testes).
Abra http://localhost:8000 e clique em **Começar**. O jogo salva sozinho no navegador (localStorage).

## Rodar os testes
Node 18+:
```
cd tests
npm install --no-save --package-lock=false jsdom@26.1.0 three@0.149.0
python -X utf8 -c "import re;s=open('../index.html').read();open('game.js','w').write(re.findall(r'<script[^>]*>([\s\S]*?)</script>',s)[-1])"
for t in town_test road_test rot_test drag_test grip_test tray_test save_test vill_test assets_test harness; do node $t.js ../index.html game.js; done
```
Quando passam, os nove arquivos `*_test.js` terminam com "TUDO OK" e `harness.js` termina com "OK no exceptions". Não suba `game.js` nem `node_modules`.

## Onde paramos
- Godot, layout parte 1 concluída. Abertura revisada. Falta conferir visualmente com partida salva. Parte 2 concluída com menus e HUD agrupados. Testes de layout em 960×540 e 1280×960.
- Godot 4.8, revisão da etapa 7 de 7 concluída. Abrir godot/project.godot e usar F5. Nova partida com 16 aldeões, 4 madeiras, 2 pedras e 20 de fé. Entregas pela mão, missões de Lume e Brasa, equipes de obra, Tutu ajudando ou arremessando e salvamento em user://avora.save. Conferir uma partida até Cidade e as diferenças por sistema no backlog.md.
- Jean escolheu migrar gradualmente para Godot, com arte provisória substituível. A primeira entrega é uma prévia independente em `godot/project.godot` (Godot 4.8). A versão jogável continua no navegador. Não substituir o site durante a migração.
- Ver controles e comandos em `COMO_RODAR.md`. Rodar também `godot/tests/avora_test.gd` após importar. Versionar .import e .uid, ignorar o cache .godot. Manter lógica, entrada e colisão fora da arte. Higgsfield fica para o futuro e não é dependência do projeto.
- Fase 1 (base da cidade) está completa e aprovada (1.1 a 1.7).
- Manutenção concluída. Esc cancela a construção antes de soltar o ponteiro e a suíte detecta exceções nos eventos.
- Revisão visual de Ávora implementada, aguardando o Jean conferir. As malhas e texturas novas são geradas no `index.html`. A mão usa ossos nos quatro dedos e polegar articulado. As árvores compartilham um atlas de folhagem e os tufos são agrupados por setor. Manter o contorno dos lotes nos novos modelos e testar com `assets_test.js`.
- A tarefa 2.1 só começa quando o Jean jogar e aprovar os dois ajustes abaixo:
  - Na web e no Godot, arraste com o botão esquerdo ou segure por cerca de 0,3 s sobre uma casa, santuário ou totem pronto para copiar. Na estrada pronta, o mesmo gesto inicia outro trecho. Mesmo sem materiais dá para puxar a cópia ou a estrada. A prévia fica vermelha e a obra só começa com recursos suficientes em local válido. A rodinha nunca ativa o giro da câmera, mesmo sem alvo ou com um molde ativo. No chão livre, o esquerdo move o mapa. Com um molde do menu, o esquerdo confirma a posição. No celular, o gesto de toque continua valendo. Falta o Jean conferir esse controle e o desvio de construções pelos aldeões (`drag_test`, `rot_test`, `vill_test`).
- Depois: Fase 2 (comida e profissões), Fase 3 (construções novas), Fase 4 (ilhas e conquista). Detalhes e critérios no `backlog.md`.

## Ambiente local (Claude e Codex)
- Pasta local única para todos os agentes (Claude e Codex): `C:\Projetos\gods-hand`. Não criar outros clones.
- Godot 4.8 em `C:\Users\Jean Valenga\Desktop\Godot` (`Godot_v4.8-stable_win64.exe` e `Godot_v4.8-stable_win64_console.exe`).
- Só um agente trabalha por vez.
- Sempre `git pull` na `main` antes de começar e, ao terminar, commit + push na `main`.

## Regras de trabalho
- Uma tarefa por vez, na ordem do backlog.
- Testar antes de subir: rodar todos os testes e jogar de verdade. Não quebrar nada da lista de regressão do backlog.
- Escrever ou ajustar o teste da tarefa em `tests/`.
- Ao terminar, atualizar o `backlog.md` (marcar feito, anotar o que ficou pendente).
- Commit direto na `main`, com mensagem clara dizendo a tarefa (ex.: `2.1: campos de trigo`).
- Nada de chaves, senhas ou dados pessoais no repositório.
- Manter o crédito do modelo dos aldeões (Quaternius, CC0) na tela de início.
- Sugestões de melhoria: quando perceber algo que melhoraria a qualidade de vida do jogo, visual ou não, siga a regra abaixo.
  - Melhorias óbvias (correções pequenas e sem dúvida de gosto ou de design) podem ser feitas direto. Cite-as no fim da sua resposta.
  - As demais não devem ser implementadas por conta própria. Anote cada uma no `backlog.md`, na seção "Sugestões aguardando aprovação do Jean", dizendo o que é e por que melhora. Cite essas sugestões no fim da sua resposta e só implemente depois que o Jean aprovar.
