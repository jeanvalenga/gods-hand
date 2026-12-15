# Como rodar o God's Hand (pasta src/)

Esta pasta é o código oficial do jogo a partir da tarefa 1.1.

## Arquivos
- `index.html`: o jogo inteiro (HTML, CSS e JavaScript numa página só).
- `aldeao.json`: modelo 3D animado dos aldeões (Quaternius, CC0), guardado em base64 dentro de um JSON porque o servidor de artifacts não serve `.glb`.

## Abrir no computador
O jogo precisa ser aberto por um servidor web simples. Abrir o `index.html` com dois cliques (endereço `file://`) não funciona, porque o navegador bloqueia o carregamento do `aldeao.json`.

1. Abra um terminal nesta pasta (`src/`).
2. Rode um destes comandos:
   - Python: `python3 -m http.server 8000`
   - Node: `npx serve -l 8000`
3. No Chrome, Edge ou Firefox, abra `http://localhost:8000`.
4. Clique em **Começar**.

Precisa de internet: o three.js (r149) é baixado do cdn.jsdelivr.net. Sem internet aparece a mensagem "Não foi possível carregar o 3D". Se só o `aldeao.json` falhar, os aldeões aparecem com o modelo simples feito em código, e o resto do jogo funciona.

## Controles
- Mover o mouse: a mão segue, e brilha no que está na ponta dos dedos.
- Clicar e segurar em aldeão, árvore ou pedra: pega. Soltar parado: coloca no chão. Soltar com a mão em movimento: arremessa.
- Arrastar no chão, WASD ou setas: move a câmera. Roda do mouse: zoom. Botão direito (ou do meio) ou Q/E: gira a câmera.
- Clicar no Tutu: abre o menu (carinho, tapa).
- Barra de baixo: construir casa, santuário, totem; milagres de Chuva e Fogo.

## O que conferir na 1.1 (pré-cidade organizada)
- Uma rua principal de pedra cruzando a praça, duas ruas transversais de terra batida e uma travessa de terra saindo da praça; trilhas de terra levam para fora da vila.
- 7 casas em lotes, alinhadas e com a porta virada pra rua.
- Templo e depósito na praça calçada (com o poço), sem nada sobreposto.
- Lotes vazios ao longo das ruas: uma casa nova construída ali também fica de frente pra rua. O jogo não deixa construir em cima da rua nem dentro da praça.

## Testes automáticos (opcional)
Em `../tests/` ficam `town_test.js` (critérios da 1.1 e regressões principais) e `harness.js` (o teste geral das rodadas anteriores). Rodam no Node 18+ sem navegador, com uma cena 3D falsa:

```
cd ../tests
npm install jsdom three@0.149.0
python3 -c "import re;s=open('../src/index.html').read();open('game.js','w').write(re.findall(r'<script[^>]*>([\s\S]*?)</script>',s)[-1])"
node town_test.js ../src/index.html game.js
node harness.js ../src/index.html game.js
```
O `town_test.js` termina com "TUDO OK" quando tudo passa. Esses testes não substituem jogar de verdade: eles não desenham a imagem.
