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
- Barra de baixo: construir casa, santuário, totem e estrada; milagres de Chuva e Fogo.
- Com o molde de casa, santuário ou totem na mão: roda do mouse ou Q/E giram a construção (15° por passo). No celular, os botões de girar da barra giram a construção (45°) enquanto o molde está na mão; sem molde, eles giram a câmera como antes.
- Pegar uma casa pronta com a mão (clicar e segurar em cima dela) gera um molde igual; arraste até um lugar livre e solte. Os aldeões vão até lá e constroem.
- Clicar numa estrada pronta, segurar um instante (o anel da mão cresce e fica dourado) e arrastar pro lado começa uma estrada nova saindo dali. Arrastar sem segurar continua movendo a câmera.
- Estrada: clique em **Estrada**, segure numa rua e arraste até onde ela deve ir. Solte para construir. Esc (ou o botão de novo) sai do modo.

## O que conferir na 1.1 (pré-cidade organizada)
- Uma rua principal de pedra cruzando a praça, duas ruas transversais de terra batida e uma travessa de terra saindo da praça; trilhas de terra levam para fora da vila.
- 7 casas em lotes, alinhadas e com a porta virada pra rua.
- Templo e depósito na praça calçada (com o poço), sem nada sobreposto.
- Lotes vazios ao longo das ruas: uma casa nova construída ali também fica de frente pra rua. O jogo não deixa construir em cima da rua nem dentro da praça.

## O que conferir na 1.2 (estrada como construção)
- **Estrada** aparece na barra de construir, custando 1 madeira a cada 5 m (o custo do trecho é cobrado ao soltar).
- Segurar e arrastar mostra a prévia do trecho: verde quando dá, vermelha quando não dá. A argola no cursor fica verde quando está em cima de uma rua.
- A estrada nova precisa começar ou terminar numa rua, trilha, estrada já feita ou na praça. A ponta gruda no meio da rua existente, então os trechos se emendam sem buraco. Dá para continuar a partir da ponta de uma estrada que você mesmo fez.
- Não deixa passar por cima de casa, templo, depósito, poço, plantação, pedra solta, água ou morro muito íngreme, nem repetir uma rua que já existe. Trechos de 3 a 45 m; para mais, faça em partes.
- Árvores e matinhos no caminho somem quando a estrada é feita.
- Aldeões andam 1,6 vez mais rápido em cima de qualquer rua ou estrada.
- Não dá para construir casa em cima da estrada nova, e casas novas perto dela ficam de frente para ela.

## O que conferir na 1.3 (girar antes de colocar)
- Escolha Casa (ou Santuário, Totem). O molde começa sozinho de frente pra rua mais próxima.
- Roda do mouse gira o molde 15° por passo e, nesse modo, não dá zoom. Q e E giram pros dois lados e, nesse modo, não giram a câmera.
- Os botões de girar (setas na barra) giram o molde 45° quando ele está na mão (é o jeito de girar no celular). Fora do modo construir, voltam a girar a câmera.
- Mover o molde pela ilha mantém a rotação escolhida. A casa sai construída exatamente nessa rotação, e o aldeão novo nasce na porta dela.
- No modo Estrada, a roda continua dando zoom.
- Correção: se a janela perder o foco ou o navegador soltar o toque (por exemplo ao redimensionar), a lista de toques é limpa e a mão volta a responder.

## O que conferir na 1.4 (construir arrastando)
- Passe a mão por cima de uma casa pronta: ela acende. Clique, segure e arraste um pouco: vira um molde igual (desde a 1.5, um clique simples sem arrastar não pega o molde) (mesmo modelo e mesma rotação), e a casa original fica onde está. Arraste e solte num lugar livre. Custa o mesmo que uma casa nova (6 madeira); sem madeira, não pega.
- Estrada: clique numa estrada pronta, segure cerca de 0,3 s parado (o anel cresce) e arraste pro lado. Sai uma estrada nova daquele ponto, com as mesmas regras e o mesmo custo da 1.2. Ao soltar, volta ao modo normal. Arrastar rápido sem segurar move a câmera como antes.
- Toda construção agora vira obra: aparece um contorno claro do prédio e ele sobe aos poucos enquanto 1 a 3 aldeões (estrada: 2) vão até lá e trabalham. Quando termina, os aldeões voltam à vida normal e a casa ganha um morador. Vale também pra casa, santuário, totem e estrada escolhidos no menu. Se ninguém estiver livre, o conselheiro avisa e alguém vai assim que puder.
- Lugar inválido fica vermelho, e soltar ali não constrói (o molde fica na mão, Esc solta).
- A checagem agora olha o contorno inteiro da construção na rotação escolhida: não deixa encostar na rua, na praça, na plantação, na água, no templo, no poço nem em outra construção. Exemplo: uma casa que cabe reta no lote é recusada se for girada 45° e a quina entrar na rua.

## O que conferir na 1.5 (pegada real)
- Árvore: a mão gira de lado e segura o tronco como um copo, dedos em volta, polegar por cima, árvore em pé com a copa acima da mão.
- Aldeão: preso pela cintura como um bonequinho, virado pra câmera, cabeça acima e pernas abaixo dos dedos.
- Pedra e bola de fogo: mão fechada por baixo, como segurando uma bola.
- Ao pegar, o objeto sobe até a mão em cerca de 0,3 s enquanto os dedos fecham; ao soltar, os dedos abrem aos poucos e o objeto cai de onde estava. Nada deve flutuar longe da mão, atravessar os dedos, tremer ou pular. Arremessar continua igual.

## O que conferir na 1.6 (barra de construções + Tutu desviando)
- O botão "Construções" abre uma barra que rola de lado (setas, roda do mouse ou arrastando). Cada item mostra a imagem da construção em cima e o nome embaixo (Casa, Santuário, Totem, Estrada). A plantação não fica nessa barra.
- Clicar num item pega o molde e fecha a barra. Esc ou o X também fecham; clicar no mapa fecha sem pegar nada.
- Tutu não atravessa mais templo, depósito, poço, casas nem obras: contorna seguindo a mão (Chamar Tutu) e quando leva coisa ao depósito. Se não avança (por exemplo, no canto entre duas casas), calcula um caminho em volta e segue por ele, sem ficar tremendo parado. A velocidade dele não mudou.

## O que conferir na 1.7 (salvar o jogo + aviso sem 3D)
- O jogo salva sozinho no navegador a cada uns 15 s, ao trocar de aba ou minimizar, e ao fechar a aba. Só salva depois de clicar em Começar.
- Construa algo (uma casa pronta e uma obra pela metade), mexa em árvores e pedras, feche a aba e abra de novo: a tela inicial mostra "Seu jogo salvo foi carregado", o botão vira "Continuar" e tudo está como estava (construções, obras no mesmo ponto, estradas, árvores, pedras, aldeões, madeira, pedra, fé, missões, Tutu e câmera).
- "Começar do zero" aparece na tela inicial quando há jogo salvo, e no botão de ajuda durante o jogo. O primeiro clique pede confirmação; o segundo apaga o jogo salvo e recomeça.
- Sem WebGL (por exemplo, com a aceleração de hardware desligada), a tela inicial mostra "Sem 3D neste navegador" e explica o que tentar, em vez de ficar parada em "Carregando… 100%".

## Ajustes depois da Fase 1 (molde rápido e aldeões desviando)
- Copiar casa: arrastar começando em qualquer parte da casa (borda ou parede, não só o meio) já pega o molde, sem mover o mapa. Segurar parado uns 0,3 s em cima da casa também pega. Clique simples continua sem pegar.
- Copiar estrada: arrastar começando numa estrada pronta já puxa a estrada nova na hora, sem mover o mapa (antes era preciso segurar). Segurar parado continua funcionando. Sem madeira, o arrasto na estrada só move o mapa. Arrastar no chão vazio continua movendo o mapa.
- Aldeões não atravessam mais templo, depósito, poço, casas e obras: contornam pelo mesmo cálculo de caminho do Tutu e, se forem jogados dentro de uma construção, saem pra fora. Na própria casa entram pela frente.

## Testes automáticos (opcional)
Em `../tests/` ficam `town_test.js` (critérios da 1.1 e regressões principais), `road_test.js` (critérios da 1.2), `rot_test.js` (critérios da 1.3), `drag_test.js` (critérios da 1.4), `grip_test.js` (critérios da 1.5), `tray_test.js` (critérios da 1.6), `save_test.js` (critérios da 1.7), `vill_test.js` (aldeões desviando) e `harness.js` (o teste geral das rodadas anteriores). Rodam no Node 18+ sem navegador, com uma cena 3D falsa:

```
cd ../tests
npm install jsdom three@0.149.0
python3 -c "import re;s=open('../src/index.html').read();open('game.js','w').write(re.findall(r'<script[^>]*>([\s\S]*?)</script>',s)[-1])"
node town_test.js ../src/index.html game.js
node road_test.js ../src/index.html game.js
node rot_test.js ../src/index.html game.js
node drag_test.js ../src/index.html game.js
node grip_test.js ../src/index.html game.js
node tray_test.js ../src/index.html game.js
node save_test.js ../src/index.html game.js
node vill_test.js ../src/index.html game.js
node harness.js ../src/index.html game.js
```
O `town_test.js`, o `road_test.js`, o `rot_test.js` o `drag_test.js`, o `grip_test.js`, o `tray_test.js`, o `save_test.js` e o `vill_test.js` terminam com "TUDO OK" quando tudo passa. Esses testes não substituem jogar de verdade: eles não desenham a imagem.
