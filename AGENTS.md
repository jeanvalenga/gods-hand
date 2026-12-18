# AGENTS.md — God's Hand

Guia rápido pra qualquer IA ou pessoa que for continuar este projeto.

## O que é
God's Hand é um god game 3D original. O desenvolvimento atual usa Godot 4.8 e a edição web usa Three.js r149. Você é uma mão divina sobre a Ilha de Ávora: pega e arremessa árvores, pedras e aldeões, constrói casas e estradas, ganha fé com as rezas e usa milagres (Chuva e Fogo). Tem o Tutu, um gatinho que aprende com carinho e tapa, e uma barra de alinhamento entre Cruel e Bondoso. O objetivo é fazer a vila virar Cidade.

A ideia é chegar perto do estilo dos god games clássicos do gênero (cidade organizada, construções, quests, várias ilhas, conquista por admiração ou força), **sem copiar nomes, textos, personagens ou arte de jogos existentes**.

Versão web publicada: https://jeanvalenga.github.io/gods-hand/ (GitHub Pages, branch main, raiz).

## Arquivos
- `godot/project.godot`: abra com Godot 4.8 e use F5. A entrada é `partida.tscn`. A cena `avora.tscn` contém a ilha. Não substituir o site pelo projeto Godot.
- `godot/avora.gd` controla a câmera e a interação. Os módulos `construcao.gd`, `vegetacao.gd`, `rotinas.gd` e `arquivo.gd` cuidam de obras, recorte do mato, aldeões e saves. Conservar as colisões e a lógica separadas dos modelos em `godot/modelos/`.
- `index.html`: o jogo web inteiro numa página só (HTML, CSS e JS). O código do jogo fica dentro de `<script type="text/plain" id="game">` e é executado depois que o three.js carrega.
- `aldeao.json`: modelo 3D animado dos aldeões (Quaternius, CC0) em base64 dentro de um JSON.
- `tests/`: testes automáticos em Node, sem navegador, com uma cena 3D falsa (jsdom). Um arquivo por tarefa (`town_test`, `road_test`, `rot_test`, `drag_test`, `grip_test`, `tray_test`, `save_test`, `vill_test`, `assets_test`) e o `harness.js` geral.
- `backlog.md`: fases, tarefas, critérios de pronto, lista de regressão e ajustes pendentes.
- `COMO_RODAR.md`: controles e como abrir o jogo.

## Rodar e testar no Godot

A partir da raiz, com Godot 4.8 no PATH, execute em ordem:

```
godot --headless --path godot --import
godot --headless --path godot --script res://tests/avora_test.gd
```

Confira o código de saída, eventuais erros no console e a linha final TUDO OK. O modo headless não verifica a imagem. Versionar .import e .uid e ignorar o cache .godot. Para controles e modo de teste com 999 madeiras, ver `COMO_RODAR.md`.

## Rodar no navegador
Precisa de servidor web (abrir com `file://` não carrega o `aldeao.json`) e de um navegador com WebGL:
```
python -m http.server 8000
```
No Linux/macOS, troque `python` por `python3` (aqui e nos testes).
Abra http://localhost:8000 e clique em **Começar**. O jogo salva sozinho no navegador (localStorage).

## Rodar os testes web
Node 18+:
```
cd tests
npm install --no-save --package-lock=false jsdom@26.1.0 three@0.149.0
python -X utf8 -c "import re;s=open('../index.html').read();open('game.js','w').write(re.findall(r'<script[^>]*>([\s\S]*?)</script>',s)[-1])"
for t in town_test road_test rot_test drag_test grip_test tray_test save_test vill_test assets_test harness; do node $t.js ../index.html game.js; done
```
Quando passam, os nove arquivos `*_test.js` terminam com "TUDO OK" e `harness.js` termina com "OK no exceptions". Não suba `game.js` nem `node_modules`.

## Onde paramos
- 18 dez · Planejamento e tarefa 2.1. Ver [Planejamento de Ávora](backlog.md#planejamento-de-ávora) para as decisões por fase, 43 referências e pontos em aberto. A progressão planejada vai de 16 moradores a Império com 1.500 por cidade, com crescimento possível além desse marco. Essa escala ainda não foi implementada. A ordem foi revista. A antiga 2.1 (trigo) agora se divide entre 3.2 (terreno) e 4.3 (cultivo).
- A prévia visual evoluiu para uma partida jogável no Godot 4.8. As sete etapas da migração foram implementadas. Há diferenças em relação à web documentadas no backlog. O save local `user://avora.save` é independente do navegador.
- **Renovação visual geral só depois que o Jean tiver acesso ao Higgsfield.** Já podemos criar modelos 3D e texturas para as novas construções conforme cada uma entrar em desenvolvimento. Seguir a direção artística de Ávora e manter os modelos substituíveis.
- Nova partida com 16 aldeões, 4 madeiras, 2 pedras e 20 de fé. Mão articulada, aldeões animados, coleta e entregas, equipes de obra, Tutu, milagres, alinhamento, missões de Lume e Brasa, áudio, crescimento até Cidade, abertura e HUD revisados.
- No Godot, arrastar com direito ou central gira e inclina a câmera. A roda dá zoom ou gira prédios em 45° como R e Q/E. O molde se volta para a rua ou praça até o primeiro giro manual. Soltar uma cópia mantém o molde na mão. Outro clique confirma. Esc cancela.
- Estradas no Godot usam dois cliques, curvas, encaixe e junções. Até três aldeões levam madeira e trabalham em trechos de 5 m. Cada trecho iniciado limpa o mato sobre o piso. Ao carregar, a limpeza é reconstituída pelo progresso salvo.
- Pendente de validação manual no Windows. Ver checklist de 18 dez no backlog, incluindo câmera, vegetação, desempenho e recarga.
- Fase 1 (base da cidade) está completa e aprovada (1.1 a 1.7).
- Manutenção concluída. Esc cancela a construção antes de soltar o ponteiro e a suíte detecta exceções nos eventos.
- Revisão visual de Ávora implementada, aguardando o Jean conferir. As malhas e texturas novas são geradas no `index.html`. A mão usa ossos nos quatro dedos e polegar articulado. As árvores compartilham um atlas de folhagem e os tufos são agrupados por setor. Manter o contorno dos lotes nos novos modelos e testar com `assets_test.js`.
- **2.1 implementada no Godot.** `godot/catalogo.gd` define os prédios. Manter as chaves de tipo e a ordem das casas nos saves v1. O Jean autorizou seguir com a 2.1 e conferir cópia e desvio depois das 17h. Próxima proposta a confirmar com ele — 2.2, obra por etapas com transporte de materiais.
  - Na web e no Godot, arraste com o botão esquerdo ou segure por cerca de 0,3 s sobre uma casa, santuário ou totem pronto para copiar. Na estrada pronta, o mesmo gesto inicia outro trecho. Mesmo sem materiais dá para puxar a cópia ou a estrada. A prévia fica vermelha e a obra só começa com recursos suficientes em local válido. Somente na web o botão central continua sem girar a câmera. No chão livre, o esquerdo move o mapa. Com um molde do menu, o esquerdo confirma a posição. No celular, o gesto de toque continua valendo. Falta o Jean conferir esse controle e o desvio de construções pelos aldeões (`drag_test`, `rot_test`, `vill_test`).
- Ordem aprovada após a Fase 1 — 2 construção e demolição, 3 edifícios e objetos por grupo, 4 economia e profissões, 5 famílias, 6 rotinas sociais, 7 memórias e Tutu, 8 felicidade, medo e cultura, 9 guerras e ilhas. Detalhes e critérios no `backlog.md`.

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
- Commit direto na `main`, com mensagem clara dizendo a tarefa (ex.: `2.1: sistema modular de construções`).
- Nada de chaves, senhas ou dados pessoais no repositório.
- Manter o crédito do modelo dos aldeões (Quaternius, CC0) na tela de início.
- Sugestões de melhoria: quando perceber algo que melhoraria a qualidade de vida do jogo, visual ou não, siga a regra abaixo.
  - Melhorias óbvias (correções pequenas e sem dúvida de gosto ou de design) podem ser feitas direto. Cite-as no fim da sua resposta.
  - As demais não devem ser implementadas por conta própria. Anote cada uma no `backlog.md`, na seção "Sugestões aguardando aprovação do Jean", dizendo o que é e por que melhora. Cite essas sugestões no fim da sua resposta e só implemente depois que o Jean aprovar.
