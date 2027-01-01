# Como rodar o God's Hand

Para jogar no **Godot 4.8**, vá direto à [seção do Godot](#godot-48). As instruções abaixo até essa seção são da versão web.

## Arquivos
- `index.html`: o jogo inteiro (HTML, CSS e JavaScript numa página só).
- `aldeao.json`: modelo 3D animado dos aldeões (Quaternius, CC0), guardado em base64 dentro de um JSON porque o servidor de artifacts não serve `.glb`.

## Abrir no computador
O jogo precisa ser aberto por um servidor web simples. Abrir o `index.html` com dois cliques (endereço `file://`) não funciona, porque o navegador bloqueia o carregamento do `aldeao.json`.

1. Abra um terminal na raiz, onde ficam `index.html` e `aldeao.json`.
2. Rode um destes comandos:
   - Python: `python -m http.server 8000` (no Linux/macOS, `python3`)
   - Node: `npx serve . -l 8000`
3. No Chrome, Edge ou Firefox, abra `http://localhost:8000`.
4. Clique em **Começar**.

Precisa de internet: o three.js (r149) é baixado do cdn.jsdelivr.net. Sem internet aparece a mensagem "Não foi possível carregar o 3D". Se só o `aldeao.json` falhar, os aldeões aparecem com o modelo simples feito em código, e o resto do jogo funciona.

## Controles
- Mover o mouse: a mão segue, e brilha no que está na ponta dos dedos.
- Godot · Árvore, pedra e aldeão têm o mesmo gesto. O primeiro clique mantém o objeto na mão, mesmo se demorar para soltar o botão. Pressione de novo e solte. Movimento rápido ao soltar arremessa, lento deixa cair. Esc ou chacoalhar sem clicar também soltam.
- Godot · Essência e Livro da Criação: clique na Essência no alto da tela ou aperte **L**; o jogo pausa enquanto o Livro está aberto. À esquerda os marcos da ilha, à direita, em abas, o que dá pra aprender. A Casa de Ofícios custa 60 de Essência e depois aparece em Construir, aba Comunidade.
- Godot · A mão só alcança perto da cidade: a borda dourada no chão mostra até onde, e cada construção pronta empurra ela. Ela pega, solta e lança milagre até 5 m além da linha, e a construção pode sair até uns 3/4; mais longe não, mas dá pra arremessar pra lá. Câmera, martelo e Tutu continuam livres.
- Godot · Ofícios: solte o aldeão com a mão parada num campo (agricultor), numa árvore em pé (lenhador) ou numa obra (construtor). Pra trocar, é só soltar em outro trabalho; ninguém volta a ficar sem ofício. Clique no mural da praça pra ver a vila e, na aba Ofícios, quantos há de cada. Na Casa de Ofícios pronta, clique nela: o + dá ofício a quem não tem e, sem ninguém livre, tira um de outro ofício à sua escolha. Arremessar não muda nada.
- Só árvore planta. Após pegar a árvore, segure novamente por 0,3 s sem mover o mouse. Na rua ou na praça o tronco fica deitado. Ao pegar um tronco deitado ele volta à vertical.
- Pedras rolam nas encostas e podem derrubar aldeões. Pedras pesadas têm alcance menor e as grandes demais ficam no chão.
- Alt+Tab mantém a simulação e o objeto na mão. Volte e pressione de novo para retomar o gesto.
- Arrastar com o botão esquerdo no chão livre move o mapa. WASD e setas também movem. Rolar a roda dá zoom. Botão direito ou Q/E giram a câmera.
- Clicar no Tutu ou no cartão dele, embaixo à direita: abre os botões (carinho, tapa, seguir, pôr pra trabalhar ou dar folga, livrinho). Clicar de novo, X ou Esc fecha. **C** faz carinho e **T** dá tapa, com o Tutu à vista.
- Barra de baixo: construir casa, santuário, totem e estrada; milagres de Chuva e Fogo.
- Com o molde de casa, santuário ou totem na mão: roda do mouse ou Q/E giram a construção (15° por passo). No celular, os botões de girar da barra giram a construção (45°) enquanto o molde está na mão; sem molde, eles giram a câmera como antes.
- Para copiar uma casa, um santuário ou um totem pronto, arraste com o botão esquerdo ou segure por 0,3 s e solte onde o molde ficar verde. A obra tem o custo normal. Esc cancela.
- Sem material suficiente, a cópia aparece em vermelho mesmo em terreno livre. O aviso indica quanto falta. Soltar não cria obra nem consome recursos. Para voltar a pegar materiais, cancele o molde com Esc. Se o estoque aumentar enquanto você segura o molde em lugar válido, ele fica verde.
- Para puxar uma estrada nova, use o mesmo gesto sobre uma estrada pronta. No celular, arraste com o dedo ou segure por cerca de 0,3 s sobre a casa ou estrada.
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
- Passe a mão sobre uma casa pronta e arraste com o botão esquerdo. O molde deve manter o modelo e a rotação. A original fica no lugar. Soltar em lugar livre custa 6 de madeira.
- Estrada: arraste com o botão esquerdo sobre uma estrada pronta. O novo trecho parte dali e segue as regras da 1.2. Mesmo com zero madeira dá para ver o trecho em vermelho. Soltar encerra a prévia sem construir. Ao soltar, volta ao modo normal.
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
- Com zoom, pressione o botão esquerdo na parede ou no telhado e arraste. A câmera deve ficar parada. Segurar o esquerdo por 0,3 s também pega o molde. Arrastar com a rodinha no chão vazio ou com um molde na mão nunca gira a câmera. Confira também o giro com o botão direito.
- Arraste com a rodinha pressionada sobre a casa e a estrada. A câmera deve ficar parada e nenhum molde deve aparecer. O esquerdo continua colocando o molde escolhido na barra.
- Aldeões não atravessam mais templo, depósito, poço, casas e obras: contornam pelo mesmo cálculo de caminho do Tutu e, se forem jogados dentro de uma construção, saem pra fora. Na própria casa entram pela frente.

## O que conferir na revisão visual de Ávora
- Aproxime a câmera e gire em torno das casas, do templo e do depósito. Confira telhas, chaminés, janelas e colunas. Veja também o santuário e o totem na barra e depois de construir.
- Observe as copas e os tufos na borda da floresta. Puxe uma estrada em terreno com mato e recarregue o jogo para conferir se o caminho continua limpo.
- Pegue e solte uma árvore, uma pedra e um aldeão. Veja se os dedos se fecham em volta de cada um. Chame o Tutu e confira pelagem, olhos, patas e cauda em movimento.
- Compare a fluidez na vista geral e perto da floresta, especialmente no celular.

## Testes automáticos (opcional)
Em `tests/` ficam `town_test.js` (critérios da 1.1 e regressões principais), `road_test.js` (critérios da 1.2), `rot_test.js` (critérios da 1.3), `drag_test.js` (critérios da 1.4), `grip_test.js` (critérios da 1.5), `tray_test.js` (critérios da 1.6), `save_test.js` (critérios da 1.7), `vill_test.js` (aldeões desviando), `assets_test.js` (malhas, materiais, lotes e articulações) e `harness.js` (o teste geral das rodadas anteriores). Os testes simulam a cena 3D sem desenhar a imagem. A conferência visual fica com o Jean.

Na raiz do repositório, com Node 18+ e Python 3 (no Linux/macOS, troque `python` por `python3`):
```
cd tests
npm install --no-save --package-lock=false jsdom@26.1.0 three@0.149.0
python -X utf8 -c "import re;s=open('../index.html').read();open('game.js','w').write(re.findall(r'<script[^>]*>([\s\S]*?)</script>',s)[-1])"
falhas=0
for t in town_test road_test rot_test drag_test grip_test tray_test save_test vill_test assets_test harness; do
  node "$t.js" ../index.html game.js || falhas=1
done
test "$falhas" -eq 0
```
Quando passam, os nove arquivos `*_test.js` terminam com "TUDO OK" e `harness.js` termina com "OK no exceptions". Não suba `game.js` nem `node_modules`.

## Godot 4.8

1. No PC de desenvolvimento, use a cópia existente em `C:\Projetos\gods-hand`. Com a outra IA parada e as mudanças dela já enviadas, rode `git pull --ff-only origin main` na branch `main` antes de abrir.
2. No gerenciador do Godot 4, escolha **Importar** e selecione `godot/project.godot`. Aguarde a importação dos modelos. A versão testada foi a 4.8.
3. Aperte **F5** e escolha **Começar** ou **Continuar**. Use **1** para a vila e **2** para o Tutu. Arraste com o botão direito ou com o botão central (rodinha pressionada) para girar e inclinar a câmera, inclusive com um molde na mão. Rolar a roda dá zoom quando não há molde de prédio.

Arraste o chão com o esquerdo para mover a câmera. Os dedos agarram o terreno e o pulso inclina ao puxar ou empurrar. WASD e setas também movem, e Q/E giram. A mão segue o mouse sobre a ilha. Clique com o esquerdo para pegar uma árvore, pedra ou aldeão. No segundo clique, solte devagar para deixar cair ou em movimento rápido para arremessar. Para plantar uma árvore na grama, mantenha o segundo clique parado por 0,3 s. Na praça e nas vias, inclusive em obra, fica deitada e o Tutu pode recolhê-la. O Godot funciona offline e salva em user://avora.save, separado da partida do navegador.

**Dia, noite e velocidade (3A, 22 dez).** Um dia completo dura 20 min em 1× (amanhecer 2, dia 11, entardecer 2, noite 5). De noite os aldeões terminam a entrega em andamento e vão dormir, e as obras esperam o dia. No alto à direita ficam a hora (sol ou lua), o dia da partida e a velocidade. **Espaço** pausa e retoma; **+** e **−** mudam entre pausa, 1×, 2× e 3×. A mão, a câmera e os menus respondem igual em qualquer velocidade.

Com a mão vazia, **Esc** pausa e abre o menu: Continuar, Salvar (três espaços), Carregar (os três e o salvamento automático), Opções (som, vídeo, idioma e câmera, que valem na hora e ficam salvas) e Sair. Com algo na mão, o Esc só cancela. Trocar de janela mantém a partida rodando e preserva a pegada.

Uma nova partida começa com 16 aldeões, 4 madeiras, 2 pedras e 20 de fé. Solte árvores ou pedras sobre o depósito para ganhar 4 madeiras ou 3 pedras. Os objetivos são os marcos do Livro da Criação (**L**): passe o mouse num marco pra ver como se faz. Use Silenciar para desligar os sons.

### Testar o visual do bem e do mal

Abra `Testar-bem-e-mal.cmd` na raiz com dois cliques (ou `godot --path godot -- --arrastar-bem-e-mal`) e arraste a barra Cruel/Bondoso. Muda só o que se vê, nunca a partida nem o save; o botão direito volta pro valor de verdade. No jogo normal a barra não se arrasta.

### Teste de desempenho

1. Atualize a pasta do projeto com `git pull --ff-only` e feche o jogo. No Windows, abra `Testar-desempenho.cmd` na raiz com dois cliques. O atalho procura o Godot 4.8 na pasta Godot da área de trabalho ou no PATH.
2. Escolha **1** para medir com as opções do jogo ou **2** para comparar versões em 1280 × 720, em janela, com VSync desligado e FPS livre. O diagnóstico não grava essas mudanças. Confira o modo e os valores no cabeçalho. Use o notebook na tomada e mantenha a janela ativa, sem mexer na câmera. A barra de título indica a etapa. São 8 etapas de 10 segundos mais carregamentos. Esc interrompe sem atualizar o relatório.
3. Ao concluir, copie o texto que abrir. O último relatório também fica em `%APPDATA%\Godot\app_userdata\Ávora\desempenho.txt`. A partida salva fica separada.

Para comparar a distância em que as construções trocam pela versão simples, abra `Comparar-casas-de-longe.cmd`: mede a cidade cheia como era antes, a 60, a 80 e a 100 m e mostra uma tabela.

O teste em .exe (`Avora-teste-desempenho.exe`, exportado com a etiqueta `teste_desempenho`) não precisa do Godot. Monta uma cidade cheia (`godot/cidade_cheia.gd`: 300 moradores em todos os ofícios, todas as construções e melhorias, campos, obras e reformas em andamento) e mede sozinho de perto e de longe, na Baixa, na Média e na Alta, em 1280 × 720, sem VSync, com o FPS na tela. Uns 2 minutos. Mostra a tabela no fim e grava `resultado-desempenho-<data>.txt` ao lado do .exe a cada medida, então Esc ou fechar a janela guarda o que já saiu. Os .exe até 23 dez mediam outra vila (pequena, 300 a 1.500 aldeões): não compare com eles. Construção nova no jogo entra em `cidade_cheia.erguer`; a suíte `desempenho_cidade_test` acusa se faltar.

O teste carrega as opções do jogo, registra no cabeçalho a configuração em uso e recria a mesma vila para cada população. Há moradores extras compartilhando entradas de casas. A capacidade mostrada no HUD é a das casas originais. Isso mede a carga dos aldeões na vila inicial. Uma cidade com mais prédios terá outro custo.

Cada vista aquece por 2 s e mede por 8 s. Compare FPS, tempo dos quadros em ms, memória estática do Godot, movimento e pedidos de rota. Em cada vista o teste inicia quatro trechos de estrada diretamente, sem esperar a equipe. Compare os quadros comuns com os que iniciam trechos. O tempo do trecho inclui a chamada de limpeza e a atualização do piso. O custo de renderização pode aparecer em quadros seguintes.

Desde 19 dez cada vista tem também a linha **Custo por quadro**, que separa o processo (scripts e animações), a física (simulação dos aldeões e demais passos) e o render na CPU e na GPU. Sem tela (nuvem ou servidor), `godot --headless --path godot --script res://desempenho_cpu.gd` mede só a CPU: simulação por passo, processo do Godot por quadro, a mesma vila sem AnimationPlayer e sem a camada procedural, e os picos da estrada. Na nuvem os valores oscilam bastante; compare antes e depois na mesma máquina e em sequência.

### Construir e copiar no Godot

- Clique em **Construir** (ou aperte **B**) para abrir o menu de construções e escolha nas abas: **Moradia** (Casa, Creche), **Produção** (Campo de trigo, Pedreira), **Armazenamento** (Armazém, Celeiro), **Comunidade** (Poço, Mural, Casa de Ofícios, Recanto do Tutu), **Fé** (Templo, Santuário, Totem) e **Caminhos** (terra e ladrilho). O material que falta aparece em vermelho, mas dá pra escolher assim mesmo. B, Esc ou um clique no mundo fecham o menu. Para copiar um prédio pronto ou em obra, segure o clique parado nele por uns 0,4 s. Arrastar move o mapa. Depois de copiar, o molde segue a mão. Clique de novo no terreno para confirmar ou aperte **Esc** para cancelar. Chacoalhar a mão rápido de um lado para o outro também cancela qualquer molde, inclusive o da estrada, com um som curto e poeira.
- **Colher com a mão:** segure o clique num campo dourado e o trigo vai pra mão, até uma safra (35). Clique em cima de um celeiro para guardar, ou no chão para deixar pros agricultores. No campo dourado, é o clique curto que copia.
- Perto de uma via ou da praça, a porta se alinha à rua ou à borda da praça. Rolar a roda gira de 5 em 5°, segurar **Q** ou **E** (ou **R**) gira liso até soltar, e um toque curto ou as setas da interface (embaixo à direita, só construindo) giram 45°. Girar desliga o alinhamento automático até pegar o próximo molde.
- Verde indica posição válida e recursos disponíveis. Se aparecer “Clique para aguardar material”, você pode confirmar o molde vermelho em terreno válido. A obra espera sem ocupar construtores. Terreno inválido continua bloqueado.
- O contador mostra quanto já chegou de cada material. Construtores buscam no armazém ou na pilha acessível mais próxima da obra. O estoque diminui na retirada. O trabalho começa quando o prédio recebe todos os materiais.
- Para ajudar uma obra de prédio, pegue uma árvore, uma pedra ou uma pilha solta e clique de novo, com a mão parada sobre o lote. A obra desconta o que os construtores já reservaram ou estão levando. A sobra fica na mão em forma de pilha. Se o material não fizer falta, você continua com o objeto original.
- Para tirar uma obra, um prédio ou um trecho de estrada, use o martelo: botão **Demolir** na barra principal ou tecla **M**, aponte e confirme. As reservas são liberadas e o que sobra fica no lote em pilhas, que você pode recolher. Nos prédios, as pilhas ao lado da obra crescem com as entregas e encolhem com o consumo. A tecla Delete não cancela mais obras (Jean, 21 dez).
- Para melhorar casas, armazém e pedreira, aprenda a melhoria no Livro e pegue o cinzel: botão **Melhorias** na barra principal ou tecla **N**. Os prédios que dá pra melhorar ganham um contorno turquesa. Passe a mão pra ver como fica e quanto custa, e clique pra começar; o cinzel continua na mão pro próximo. Com os dois caminhos da casa aprendidos, escolha na faixa em cima da barra. Clique com o direito, **Esc** ou o botão de novo guardam. Clicar numa reforma em andamento mostra **Priorizar** e **Cancelar reforma**, que devolve todo o material.

Uma barra dourada mostra o andamento de cada obra e desaparece na conclusão. Se a estrada parar por falta de material, a barra mostra o aviso “Falta madeira”.

### Estradas no Godot

1. Escolha **Estrada de terra** (menu de construções, aba Caminhos) e clique numa rua ou em qualquer ponto da praça. Para usar o atalho, arraste com o esquerdo ou segure por 0,3 s numa via ou na beira da praça (de 3 m pra dentro a 1,5 m pra fora). As duas acendem em dourado onde dá pra puxar. Solte para continuar desenhando. Arrastar no miolo da praça move a câmera.
2. Mova o mouse sem segurar o botão. Volte pela ponta para apagar parte do traçado. Cada estrada pode ter de 3 a 120 m. Passando disso (ou numa curva fechada demais), o resto até a mão fica vermelho com o motivo, e o trecho verde ainda pode ser construído. A ponta encaixa perto de outra via, da própria curva ou da borda da praça. É possível cruzar vias, mas entrar na praça é inválido. Em subidas, descidas ou inclinações laterais acima de 25°, o trecho fica vermelho e aparece “Terreno muito inclinado”. Recue ou desvie até o traçado ficar válido.
3. Confira a metragem e a madeira na tela. Clique novamente para confirmar ou use **Esc** para sair. Pode confirmar mesmo sem madeira. Até três aldeões buscam até quatro madeiras por viagem em armazéns ou pilhas e avançam em trechos de 5 m. Cada trecho novo custa uma madeira ao iniciar. A obra para se faltar material e recomeça quando houver estoque.
   - **Estrada de ladrilho:** aparece depois de aprendida no Livro da Criação, custa uma pedra por trecho e é mais rápida. Com ela na mão, clique numa estrada de terra pronta pra trocar o piso. Ela não emenda em estrada de terra.
4. O mato sai do piso quando começa o trabalho em cada trecho, inclusive em curvas e junções. A prévia não corta mato. Ao continuar um jogo salvo, os trechos iniciados voltam limpos.

Na depuração, rode `godot --path godot -- --madeira-999` na raiz para começar com 999 madeiras. O modo usa `user://avora.save.teste` e preserva o estoque ao continuar.

Pra testar o Livro da Criação: rodando pelo Godot, a página da esquerda tem o botão **Teste · encher Essência**, que paga tudo o que falta aprender. Ele não cumpre marcos e não existe no jogo exportado como versão final (`OS.is_debug_build()`).

### Tutu e milagres no Godot

Clique em **Chamar Tutu** ou clique no gato e escolha **Seguir**. A tecla **2** só muda o enquadramento. Ele segue a mão por 18 s. Se estiver carregando uma árvore, ele a solta. Deixe o Tutu passear para que procure árvores e leve cada uma ao depósito por 4 madeiras.

O cartão dele fica aberto até você fechar, e o Tutu continua o que estava fazendo. Escolha **Carinho** para aumentar a chance de ajudar ou **Tapa** para reduzi-la. O primeiro gesto nos 14 s após uma entrega ou arremesso tem efeito cinco vezes maior. Se o Tutu arremessar um aldeão, o carinho reforça o arremesso e o tapa o desencoraja. A porcentagem ao lado do nome do Tutu mostra a chance de ajudar. A barra **Cruel / Bondoso** mostra o alinhamento do jogador.

A vila começa com 20 de fé. O brilho dourado indica uma oração. Com 40 de fé, escolha um milagre na barra. Esc cancela a seleção.

- **Chuva** custa 40 de fé ao soltar o clique no terreno. Mire o círculo sobre árvores em chamas ou em terreno livre para fazer brotar novas árvores.
- **Fogo** aparece sobre a palma aberta e custa 40 de fé ao lançar. Segure para mirar e solte em movimento para arremessar. Solte parado para atingir o chão logo abaixo.

### Trocar a arte de uma casa

A cena `godot/casa.tscn` mantém a colisão e a entrada. O nó Visual instancia a cena escolhida em `modelo`. Use um GLB ou uma cena 3D sem colisores próprios, com a base no centro do lote, Y para cima e a porta voltada para +Z. Ajuste a escala dentro do modelo para caber no lote quadrado de 3,748 unidades. Para testar uma arte nova com V, altere a referência CASA_B em `godot/avora.gd`.

Os GLBs provisórios em `godot/modelos/` vieram das malhas de Ávora no jogo web. O script de importação `materiais.gd` interpreta as cores de vértice desses modelos em sRGB. Para uma arte nova, confira o espaço de cores antes de usar esse script. No caso de personagens animados, confira também o esqueleto, as animações e os pontos de contato.

Para testar na raiz do repositório com o executável do Godot no PATH, rode os dois comandos em ordem.

```
godot --headless --path godot --import
godot --headless --path godot --script res://tests/avora_test.gd
```

O segundo comando deve imprimir TUDO OK e sair com código zero.

## Godot AI (MCP)

Ferramenta opcional para a IA abrir o jogo, ler a árvore de nós, simular mouse e teclado, tirar prints e ler erros. Versão 4.6.2 ([hi-godot/godot-ai](https://github.com/hi-godot/godot-ai), MIT). Fica só no PC de desenvolvimento, fora do Git, e o jogo não depende dela. Precisa do Godot 4.7 ou mais novo e do uv 0.9.25 ou mais novo.

### Instalação

1. Defina as variáveis de usuário `GODOT_AI_DISABLE_TELEMETRY=true` e `DISABLE_TELEMETRY=true` **antes** de abrir o editor com o plugin. Elas desligam a telemetria.
2. Instale o uv com `winget install --id astral-sh.uv -e`. Feche e reabra o terminal ou o Godot para o PATH valer.
3. Baixe `godot-ai-v4-plugin.zip` da release v4.6.2. Confira o SHA-256 com o publicado na release. Extraia a pasta `addons/godot_ai` dentro de `godot/`.
4. Inclua `/godot/addons/godot_ai/` e `/godot-ai-local/` em `.git/info/exclude`. Assim o plugin e os scripts locais nunca entram num commit.
5. Em `%APPDATA%\Godot\editor_settings-4.8.tres`, com o Godot fechado, logo abaixo de `[resource]`:

```
godot_ai/telemetry_enabled = false
vision_routing/enabled = false
godot_ai/excluded_domains = "animation,api,audio,autoload,batch,camera,client,csg,custom,filesystem,gridmap,input_map,material,navigation,particle,resource,signal,testing,theme,tilemap,tileset,ui"
godot_ai/auto_reconfigure_clients = false
godot_ai/allow_remote_hosts = ""
```

O Vision Routing envia prints a serviços externos e fica desligado. Sem `allow_remote_hosts`, o servidor escuta só em 127.0.0.1 (HTTP 8642 e WebSocket 9500) e gera credenciais novas a cada início em `%LOCALAPPDATA%\godot-ai\`. Os grupos excluídos deixam 23 ferramentas: núcleo, editor, game, node, project, scene e script. A lista ocupa cerca de 14 a 15 mil tokens por sessão.

### Conexão

O comando do servidor é o mesmo para os dois clientes. Troque `UVX` pelo caminho completo de `uvx.exe`. No Windows, o winget instala o uv em `%LOCALAPPDATA%\Microsoft\WinGet\Packages\astral-sh.uv_*\`.

```
UVX --isolated --no-config --no-env-file --no-sources --no-build --index-strategy first-index --keyring-provider disabled --exclude-newer 2026-12-15T14:25:37Z --exclude-newer-package godot-ai=false --python ">=3.11,<3.15" --index https://pypi.org/simple --default-index https://pypi.org/simple --find-links https://pypi.org/simple/godot-ai/ --link-mode copy --from godot-ai==4.6.2 godot-ai attach --port 8642 --ws-port 9500 --exclude-domains "<a mesma lista do passo 5>" --disable-telemetry
```

- **Claude Code.** Na raiz do projeto: `claude mcp add -s local godot-ai -e GODOT_AI_DISABLE_TELEMETRY=true -e DISABLE_TELEMETRY=true -- <comando acima>`. O escopo local vale só para esta pasta e fica em `~\.claude.json`. Não use `-s project`, porque ele criaria um `.mcp.json` no repositório. Confira com `claude mcp get godot-ai` e reinicie o Claude Code para carregar as ferramentas.
- **Codex CLI.** `codex mcp add godot-ai --env GODOT_AI_DISABLE_TELEMETRY=true --env DISABLE_TELEMETRY=true -- <comando acima>`. O Codex grava em `~\.codex\config.toml` e vale para todos os projetos. Para pausar sem remover, inclua `enabled = false` em `[mcp_servers.godot-ai]`.

### Uso

1. Feche o Godot e rode `godot-ai-local\ativar.ps1`. Abra o editor. O painel do Godot AI deve mostrar o servidor autenticado.
2. Antes de abrir uma partida pelo MCP, copie `%APPDATA%\Godot\app_userdata\Ávora\avora.save`. O jogo salva a cada 15 s. Restaure a cópia ao terminar.
3. `project_run` abre a partida. `game_manage get_ui_elements` mostra botões e textos. `editor_screenshot` com `source: "game"` tira o print do jogo. `logs_read` com `source: "game"` ou `"editor"` traz erros e avisos.
4. Mouse e teclado entram direto no jogo, mesmo em segundo plano, sem mover o cursor real. `input_mouse` usa coordenadas da janela do jogo, não do viewport 1440 × 810. Exemplo: o botão em (720, 508) no viewport fica em (494, 348) numa janela de 988 px.
5. Para print de um modelo, use `editor_screenshot` com `view_target` num nó instanciado, como `/Avora/Templo`. As casas de `avora.tscn` só ganham o visual durante a execução. Abrir um `.glb` direto deixa um diálogo de confirmação aberto no editor.
6. A execução de código (`editor_manage game_eval`) vem no mesmo grupo dos prints e dos logs, e não dá para desligar só ela. Usar `game_eval` apenas para ler estado ou em partidas de teste, nunca no save do Jean.
7. Depois de ativar, reinicie o Claude Code. Um agente por vez também aqui: não abrir o editor nem o servidor enquanto outro agente estiver trabalhando.
8. **Nunca commitar `godot/project.godot` com o plugin ativo.** Ativo, ele grava `[editor_plugins]` e o autoload `_mcp_game_helper`, que também carrega fora do editor.

### Desativar e remover

- **Desativar.** Feche o Godot e rode `godot-ai-local\desativar.ps1`. O script tira `[editor_plugins]` e o autoload `_mcp_game_helper` do `project.godot` e volta o arquivo ao estado do Git quando só sobrou a reformatação do editor. Sem o script, apague essas duas seções e confira com `git diff godot/project.godot`. Ao salvar, o editor omite `directional_shadow/size=4096`, que é o valor padrão. Restaure a linha para não deixar diferença.
- **Remover.** Rode `godot-ai-local\remover.ps1`. Ele desativa o plugin, apaga `godot/addons/godot_ai`, remove as entradas do Claude Code e do Codex, as linhas `godot_ai/*` e `vision_routing/*` das configurações do editor e as duas variáveis de telemetria. O uv continua instalado (`winget uninstall astral-sh.uv`). O cache do servidor sai com `uv cache clean godot-ai`.
