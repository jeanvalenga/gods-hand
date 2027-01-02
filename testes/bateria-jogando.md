# Bateria de testes jogando — Ávora

Bateria de regressão feita jogando de verdade. Junta tudo que o Jean conferiu no jogo e o que ainda falta conferir. No fim do jogo, uma sessão do Claude roda a bateria inteira direto no PC do Jean e entrega o resultado.

## Como usar

- **Uma linha por teste:** o que fazer → o que deve acontecer. O ID (ex.: `DEM-03`) é fixo; não reaproveitar ID removido.
- **Quando uma regra do jogo muda, o teste muda junto.** Ajustar o texto ou remover o teste antigo no mesmo commit. Não acumular teste velho nem teste repetido.
- **Funcionalidade nova entra com seus testes** na área certa (ou numa área nova), com status `Não conferido`.
- **Status:** `OK dd/mm` (Jean conferiu jogando) · `Auto OK dd/mm (suíte)` (coberto por teste headless) · `Falhou dd/mm` · `Parcial` · `Não conferido` · `Opcional` (só com save antigo ou PC específico). Ao mudar o comportamento de um teste já OK, voltar pra `Não conferido`.
- **Obs:** `P#n` aponta pro item n da próxima rodada de pedidos de 21/12 (`/mnt/project-files/mao-divina/proxima-rodada-2026-12-21.md`, no projeto do Claude). Quando o pedido for implementado, ajustar o teste e tirar a referência.
- **Bateria final no PC do Jean:** abrir o jogo pelo `Avora.bat`, nunca no save real (`AppData\Godot\app_userdata\Ávora`); fazer backup do save antes e usar partida nova ou espaço de teste. Rodar todas as áreas, depois as [suítes headless](como-testar.md), e entregar um resumo por área.

**Mão:** o 1º clique pega e o objeto fica na mão. Com ele na mão: clique curto parado solta, clique curto mexendo arremessa, segurar ~0,3 s planta (só árvore). **Salvar:** Esc → Salvar → Espaço 1. **Carregar:** Esc → Carregar → Espaço 1. **Martelo:** botão Demolir (tecla M). **Pátio:** chão ao lado do depósito/armazém onde largam pilhas quando tudo está cheio.

Base: checklist de 21/12, versão main d01e4b4 (mesma do .exe de 21/12). Números antigos entre parênteses pra achar no histórico.

## Escala B (branch escala-b, 21/12)

Aldeões 60%, casas, santuário, totem, armazéns e poço 70%, templo 85%, Tutu 80%, árvores 85%, pedras 80%, mão 85%, câmera inicial 45% mais longe. Estradas a 70%.

| ID | Teste | Status | Obs |
|---|---|---|---|
| ESC-02 | Novo jogo → câmera começa mais longe; aldeões, casas, templo e Tutu em proporção boa; zoom aproxima até ver o aldeão de perto e afasta até a vista larga sem engasgar | Não conferido | Medir FPS perto e longe na 1050 Ti |
| ESC-03 | Aldeões andando e correndo (fuga, fogo) → passos batem com o chão, sem patinar nem deslizar; ir rezar anda normal, sem correr na rua; aldeão pegando fogo correndo → chamas e fumaça do tamanho do corpo, com rastro | Não conferido | Templo sem bônus próprio (Jean 21/12). Chamas em 60% (revisão do GPT) |
| ESC-04 | Pegar aldeão parado e andando, de perto e de longe → pega fácil; segurar no telhado de uma casa copia a casa, menos com um aldeão aceso na palma, que aí vem ele | Não conferido | Mudou 31/12: a mão pega inteira (MAO-22) |
| ESC-05 | Pegar, soltar e arremessar árvore e pedra → peso, voo e rolagem parecidos com antes; pedra grande continua pesada demais | Não conferido | Pedra pesa o mesmo de antes no tamanho novo |
| ESC-06 | Construir casa, santuário, totem e armazém (girados também) → molde, lote, laje, andaime e corte da obra do tamanho do prédio; moradores entram pela porta | Não conferido | |
| ESC-07 | Tutu: seguir a mão, pegar árvore e aldeão, entregar no depósito → anda com passada certa e não entra nos lotes | Não conferido | |
| ESC-08 | Mão segurando aldeão, árvore e pedra → dedos fecham em volta, sem atravessar nem ficar longe | Não conferido | Aldeão menor: dedos fecham mais |

## Mapa (o da praça nova é o único desde 27/12)

Os mapas antigos (praça quadrada, rua de pedra, vila que já nascia pronta) saíram do jogo em 27/12. Save de antes da praça nova não abre.

| ID | Teste | Status | Obs |
|---|---|---|---|
| MAP-02 | Continuar ou carregar um save de antes da praça nova → recado de que é de uma versão antiga e precisa começar do zero; o jogo não trava, o arquivo não é apagado (o salvamento automático fica guardado em `avora.save.antigo`) e Novo jogo funciona | Auto OK 27/12 (avora_test) | Conferir o texto na tela |
| MAP-04 | Sem casa sobrando → sem-teto sentam na praça, fora da árvore e dos prédios em volta | Auto OK 27/12 (avora_test) | Cabem 70; o resto senta na grama (ALD-18) |
| MAP-07 | Tela inicial → os figurantes dão a volta na praça por fora do templo | Não conferido | |

## Demolição

| ID | Teste | Status | Obs |
|---|---|---|---|
| DEM-01 | (1) Demolir (M) e passar sobre casa, santuário, totem, armazém, obra e estrada → ficam vermelhos com dica; a Árvore dos Desejos recusa | OK 21/12 | |
| DEM-02 | (2) Abrir a confirmação numa casa quase pronta e esperar ela terminar → aviso atualiza materiais e moradores e pede confirmação de novo | OK 21/12 | |
| DEM-03 | (3) Demolir casa com moradores → janela, casa afunda com poeira, pilhas no lote, moradores vão pra outra casa ou pra praça | OK 21/12 | |
| DEM-04 | (4) Demolir armazém cheio → pilhas que os aldeões levam | OK 21/12 | |
| DEM-06 | Martelo sobre uma rua com cruzamentos → acende só aquela parte: a estrada que você puxou, até o cruzamento ou a quina fechada (mudou em 25/12, ver EST-21); um clique tira ela; o cruzamento que perdeu um braço fica reto ou em curva, sem buraco; ponta curtinha que sobra some; dica avisa "N casas perdem o caminho" quando a porta fica sem rua. Com Shift, só o trecho de 5 m; as pontas cortadas ficam redondas e limpas | Não conferido | Item 17 (Rodada E, 22/12) |
| DEM-07 | Apertar M ou o botão Demolir → a mão fecha segurando um martelinho (cabo de madeira, cabeça de ferro); confirmar uma demolição → a mão dá uma martelada rápida e só então o prédio afunda; Esc ou outro botão → o martelo some e a mão volta ao normal | Não conferido | Item 6 (Rodada F, 22/12). Martelo provisório, feito no Godot; conferir se ele fica bem no punho |
| DEM-08 | Na janela de demolir, marcar "Demolir sem perguntar nas próximas vezes" e confirmar → o próximo clique do martelo demole direto, com a dica do que volta e de quem perde a casa ainda aparecendo com a mão em cima; Opções → Jogo → "Confirmar demolição" volta a ligar a janela (vale pra todos os saves) | Não conferido | Item 7 (Rodada F, 22/12) |
| DEM-05 | (5) Confirmar demolição, salvar na hora e carregar → nada volta nem duplica; botão Demolir na barra principal, dica em várias linhas | Não conferido | 3C.1: Demolir mudou pra barra principal (OK 21/12 antes) |

## Entrega pela mão e fundação

| ID | Teste | Status | Obs |
|---|---|---|---|
| ENT-01 | (6) Árvore na mão, mão parada sobre lote de casa, clique curto (ou segurar parado) → contador sobe, aparecem toras no canteiro e a árvore some na hora; o que a obra não precisa vira pilha de madeira no chão ao lado do lote; pedra sobre obra de armazém → vira pedras do canteiro, sobra em pilha ao lado; idem pilha de madeira e de pedra | Não conferido | Itens 9, 10 e 12 (Rodada D, 22/12) |
| ENT-02 | (7) Entregar com a mão junto com aldeão → obra aceita só o que falta (a mão passa à frente de quem só reservou; carga já na mão do aldeão conta), a sobra vira pilha ao lado do lote (não volta pra mão); Esc, chacoalhar ou arremessar sobre o lote não conta; aldeões terminam, levam a sobra e lote fica limpo | Não conferido | Item 9 (Rodada D, 22/12) |
| ENT-04 | Pedra (inteira) ou pilha de pedra sobre obra de casa (não usa pedra), também com a casa perto de armazém → cai no chão ao lado do lote, inteira, sem entrar (nem no armazém); árvore sobre obra já abastecida → vira pilha de madeira ao lado (junta com pilha ao lado que já tinha) | Não conferido | Item 10 (Rodada D, 22/12) |
| ENT-03 | (8) Armazém e casa girados em terreno inclinado → sem capim sobre a base; cancelar um logo após confirmar; no pronto, câmera baixa pelo lado alto: terreno não esconde base nem porta | Não conferido | Bug visto 21/12: morrinho atravessa a laje. P#13 |

## Ritmo

| ID | Teste | Status | Obs |
|---|---|---|---|
| RIT-01 | (9) Novo jogo, 15 min na velocidade normal → obras e entregas num ritmo bom | Não conferido | OK 21/12 antes da escala B. Na escala B os aldeões andam 60% da velocidade (passada menor): conferir de novo. P#16, reavaliar no balanceamento |

## Obras e materiais

| ID | Teste | Status | Obs |
|---|---|---|---|
| OBR-01 | (10) Construir casa, santuário, totem e armazém → base de pedra, prédio sobe do chão com andaime, telhado só no fim | OK 21/12 | |
| OBR-02 | (11) Placa da obra (com a mão em cima) → mostra fase (Fundação, Paredes, Acabamento) ou contador se faltar material; ao terminar base e andaime somem, cor normal | Não conferido | Item 4 (Rodada D, 22/12): placa só com a mão em cima |
| OBR-03 | (12) Câmera bem perto de obra na fase Paredes, girando → sem buraco nem sombra estranha; a 1ª obra da partida não trava | OK 21/12 | |
| OBR-05 | (14) Casa e armazém em obra, girar câmera → casa só toras, armazém toras e pedras; pilhas crescem com entregas e diminuem construindo; mão não pega; estrada sem pilhas | OK 21/12 | |
| OBR-06 | (15) Armazém em obra pela metade, demolir com martelo e recolher → volta o que estava no lote + 75% do usado | OK 21/12 | |
| OBR-07 | (16) Rua comprida → aldeão usa a mesma carga em vários pedaços; tronco na emenda de extensão meio pronta e demolir a extensão → rua antiga usável, aldeões desviam; demolir obra de casa entre outras não engasga | OK 21/12 |  |
| OBR-08 | (17) Madeira só pra uma casa, confirmar duas → a mais antiga recebe primeiro, a outra espera com contador e volta sozinha | OK 21/12 | |
| OBR-09 | (18) Salvar com aldeão indo buscar madeira pra obra e com a madeira na mão dele; repetir com estrada → totais batem, nada trava | Auto OK 21/12 (salvar_test) | |
| OBR-10 | (19) Obra com parte da madeira entregue, demolir → pilhas que dá pra pegar, lote livre; repetir com estrada em obra | OK 21/12 | |
| OBR-11 | (20) Armazém pelo menu de construções, aba Armazenamento (10 madeiras, 4 pedras), copiar e girar um pronto → pilhas no lote, dica com a mão parada, estoque somando no topo | OK 21/12 | Save antigo: sobra no depósito inicial (opcional) |
| OBR-12 | (21) Encher um armazém → aldeões e Tutu levam pro próximo; todos cheios, o Tutu para e os aldeões que já vinham largam no pátio do mais perto (até 2 pilhas de madeira e 2 de pedra por armazém); salvar com alguém no caminho → carga chega uma vez | Não conferido | Item 5 (Rodada D, 22/12) |
| OBR-13 | (22) Casa e estrada em obra → sem a mão em cima nada aparece; mão parada sobre o lote (ou sobre a estrada em obra) → barra, estágio/contador e "Falta madeira" aparecem e somem ao tirar a mão; na estrada comprida a placa aparece onde a mão está; barra some ao concluir; Tutu e vitória sem porcentagem | Não conferido | Item 4 (Rodada D, 22/12) |
| OBR-14 | (23) Copiar casa pronta, girar e construir; sem madeira molde continua verde e a dica diz o que falta; pronta ganha 5 vagas e morador entra pela porta; salvar com ele dentro → sai pela mesma porta, sem duplicar | OK 21/12 | |
| OBR-16 | Mão vazia, clicar numa obra (fundação ou no meio) girada → vira molde do mesmo tipo e rotação; construir → obra nova do zero (contador 0); com madeira ou pedra na mão o clique na obra continua sendo entrega | Não conferido | Item 15 (Rodada D, 22/12) |
| OBR-15 | (24) Sem árvores livres → aldeões parados 10–20 s (normal 1–5 s); soltar árvore → depois de uns 20 s só um vai buscar; casa, santuário, totem e armazém com até 3 construtores; pegar um com a mão → outro assume | Não conferido | Itens 18 e 24 (Rodada D, 22/12) |
| OBR-17 | Obra com 1, 2 e 3 construtores → com mais gente termina mais rápido, mas cada um a mais ajuda menos (1; 1,8; 2,4 vezes); estrada continua por trecho | Não conferido | Item 18 (Rodada D, 22/12). Números provisórios até o balanceamento |
| OBR-21 | Rua com casas dos dois lados pelo ímã, bem coladas → toda obra recebe gente de dia, inclusive a do meio; de noite todo aldeão com casa entra, ninguém fica dando passinhos na rua | Auto OK 23/12 (bolsao_test, com o desenho da vila do Jean de 22/12) | Conferir jogando |
| OBR-19 | Com 0 de madeira e pedra, escolher ou copiar cada construção, campo e estrada → molde verde onde dá para construir e vermelho só onde não dá; confirmar deixa a obra esperando material | Auto OK 23/12 (menu_construcoes_test) | Conferir jogando |
| OBR-20 | Rua numa ladeira e casas dos dois lados → a rua continua inteira por cima da grama, a laje de cada obra aparece inteira, casa com vão embaixo ganha base de pedra; carregar um save com rua engolida → rua volta | Auto OK 23/12 (chao_test) | Conferir jogando |
| OBR-22 | Pôr casa, armazém, celeiro e santuário, girados, em cima de vários aldeões (um levando material, um sentado) e do Tutu → molde verde; ao confirmar, todos saem andando pro lado mais perto, a obra só chama construtor com o lugar vazio, e ninguém fica dentro do prédio nem material embaixo dele. Se o Tutu não conseguir sair, ele é posto do lado depois de uns 12 s | Auto OK 23/12 (lote_ocupado_test) | Ideia do Jean de 23/12. Ver se a saída fica natural na tela, em 1× e 3× |
| OBR-23 | Pôr uma casa, pegar uma árvore e dar um clique rápido em cima da fundação, com a câmera bem inclinada e de cima → vira madeira da obra, nunca cai ou é plantada ao lado; igual com pedra num armazém e com pilha | Auto OK 26/12 (suprimentos_test) | Relato do Jean de 26/12 |
| OBR-24 | Lenhador tira a última madeira de uma árvore → ela cai e some; pedra que acabou afunda e some | Auto OK 26/12 (suprimentos_test) | Conferir como fica na tela |
| OBR-18 | Casa e armazém em encosta leve → molde verde, ao confirmar o chão sob o lote fica plano (sem degrau, borda suave, sem morrinho de grama atravessando a laje), sem pedra embaixo, grama da borda acompanha o chão novo; encosta média → dica "base de pedra", o alto é cortado e o prédio fica sobre uma base de pedra aparente do lado de baixo; encosta íngreme ou buraco → vermelho com "Terreno muito inclinado"; salvar e carregar → chão e base iguais; demolir → base afunda junto, chão fica plano; aldeões andam e entram normal | Não conferido | Item 13 (Rodada E, 22/12) |
| OBR-39 | Casa e armazém ao lado de rua que sobe um pouco, na esquina de duas ruas e girados → sem laje de pedra: terra com grama do piso até o chão, sem fresta com a câmera baixa; a rua e a casa vizinha não são cobertas; o caminho da porta emenda na rua e o aldeão entra sem afundar; rua nova do lado → a terra recua; demolir → a terra some; salvar e abrir → igual | Auto OK 30/12 (chao_test) | Relato do Jean de 30/12, com print |
| OBR-40 | Pôr uma casa ao lado da rua com gente passando; outra bem na frente de quem leva madeira, pedra e comida; outra com muita gente vindo → quem tem o caminho livre nem percebe; os outros dão a volta com a carga e entregam, sem parar nem deixar pilha no chão; quem estava em cima sai com a carga | Auto OK 01/01 (desvio_test) | Relato do Jean de 01/01. Ver o movimento da volta |
| OBR-16 | (25) Obra de casa sem madeira por 1 min → ninguém anda sem rumo; soltar árvore → só um vai buscar | OK 21/12 | |
| OBR-25 | Casa com parte da madeira entregue → ela sobe até onde a madeira dá, a pilha do canteiro some junto e a placa mostra quanto falta; chegou mais, continua | Auto OK 28/12 (construtores_test) | Relato do Jean de 28/12. Ver a casa parada pela metade |
| OBR-26 | Duas obras com material faltando → construtor sem serviço vai pra outra que dá pra erguer ou busca ele mesmo; ninguém fica parado na frente da casa, só uns segundos se a carga já está chegando | Auto OK 28/12 (construtores_test) | |
| OBR-27 | Armazém com toda a madeira e sem pedra → não anda; chegou metade da pedra, vai até a metade | Auto OK 28/12 (construtores_test) | |
| OBR-28 | Demolir uma obra parada pela metade; salvar e abrir com ela assim → volta o que sobrou mais 75% do gasto; abre no mesmo ponto e termina | Auto OK 28/12 (construtores_test) | |
| OBR-29 | Com o cinzel, melhorar casa e armazém com pouco material → a reforma anda até onde dá, com gente morando e o armazém funcionando | Auto OK 28/12 (construtores_test) | |
| OBR-30 | Casa, armazém ou obra: segurar parado uns 0,4 s → copia, com um brilho e um som curtos; mexer antes disso → arrasta o mapa; Esc ou alt-tab no meio → nada. Mural e Casa de Ofícios abrem no clique | Auto OK 28/12 (toque_test) | Sentir se 0,4 s está bom |
| OBR-31 | Molde na mão: roda gira de 5 em 5°, segurar Q ou E gira liso, toque curto em Q ou E gira 45°. Sem girar, a frente vira pra rua sozinha. Campo também | Auto OK 28/12 (lote_girado_test) | Pedido do Jean de 28/12 |
| OBR-32 | Prédio girado em qualquer ângulo, perto de templo, casa e rua inclinada → vermelho só quando encosta de verdade (menos de meio metro); toda porta com caminho até a praça; demolir e salvar funcionam igual | Auto OK 28/12 (lote_girado_test, 1.871 tentativas) | Os dois prints do Jean de 28/12 |
| OBR-33 | Segurar numa casa, creche, armazém, campo verde ou obra → a mão vai fechando e só aquele prédio fica dourado; copiou, o molde sobe dourado pra mão e desce quando ela sai dali. Soltar antes ou arrastar → a mão abre e o dourado some. Clique rápido não pisca. Em prédio único, segurar diz "A vila já tem um…" | Auto OK 28/12 (toque_test); imagem da nuvem OK | Pedido do Jean de 28/12 |
| OBR-34 | Segurar uma casa popular, confortável ou um armazém nível 2 → o molde já vem com a cara dele, e a dica mostra 17 / 17 e 7 / 36 e 14; nasce pronto numa obra só, e ninguém entra antes. Pelo menu Construir vem o inicial | Auto OK 28/12 (copia_melhorada_test) | Pedido do Jean de 28/12 |
| OBR-35 | Copiar uma casa em reforma, ou a obra dela → vem o que ela vai ser. Salvar no meio e abrir → continua igual | Auto OK 28/12 (copia_melhorada_test) | |
| OBR-36 | Várias reformas abertas e pouca pedra → enche uma de cada vez, na ordem em que foram mandadas, também depois de abrir o save | Auto OK 28/12 (carregadores_test) | Visto na foto do Jean de 28/12 |
| OBR-38 | Priorizar obra, reforma, estrada e trocar entre elas. Conferir mastro, pano, porta, andaime e circulação também de noite. | Não conferido | Jean |
| ANI-16 | Salvar antes e depois da proteção. Verificar crescimento, desejo resolvido e queda após falta de comida. | Não conferido | Jean |
| VIZ-01 | Comparar a Fé sem templo, com um e com três santuários. Mandar rezar, erguer templo e demolir. Conferir trabalho perto e fora do totem. | Não conferido | Jean |
| VIZ-02 | Abrir e fechar o Mural, mover a prévia de casa, totem e santuário, repetir o prédio e conferir a câmera longe e de perto. | Não conferido | Jean |
| VIZ-03 | Com casas em obra e prontas, segurar o Recanto e o Totem perto delas → as duas mostram a carinha, a da obra meio transparente; quando a obra termina, ela fica cheia | Auto OK 29/12 (animo_test) e imagem da nuvem | Pedido do Jean de 29/12 |
| VIZ-04 | Segurar uma casa perto do Recanto em obra → ela e o Recanto sorriem meio transparentes; pronto, ficam cheios. Perto da Pedreira, a Pedreira aparece de cara feia. Com um Santuário em obra perto de uma casa, segurar outro → essa casa não mostra carinha | Auto OK 29/12 (animo_test) e imagem da nuvem | Pedido do Jean de 29/12 |
| OBR-37 | Clique curto numa obra, casa em reforma ou estrada em andamento → "Priorizar esta construção"; ela ganha a bandeirinha e recebe antes o material e a gente. Clicar nela de novo tira; outra toma o lugar; pronta, some. Segurar segue copiando e arrastar segue movendo o mapa ou puxando rua | Auto OK 28/12 (prioridade_test); imagem da nuvem OK | Pedido do Jean de 28/12. Testar no segundo celeiro dele |

## Madeira e corte

| ID | Teste | Status | Obs |
|---|---|---|---|
| MAD-01 | (26) Salvar com aldeão que já tirou tora de uma árvore, e com depósito quase cheio → termina a mesma árvore e entrega uma vez | Auto OK 21/12 (salvar_test) | |
| MAD-02 | (27) Encher todos os armazéns de madeira → ninguém corta árvore, nem busca tronco caído (nem na rua; contornam) nem pilha solta; quem levava entrega no pátio ou, com o pátio lotado, fica parado segurando a carga; idem pedra | Não conferido | Itens 5 e 24 (Rodada D, 22/12) |
| MAD-03 | (28) Árvore atravessada na rua → fica parada, aldeões contornam e um corta; pegar o tronco antes libera o caminho | OK 21/12 | |
| MAD-04 | (29) Salvar com madeira em viagem ao depósito → entra uma vez só | Auto OK 21/12 (salvar_test) | |
| MAD-05 | (30) Juntar 100 madeiras → no máximo 2 pilhas extras no pátio de cada armazém; gastar → vila busca primeiro as pilhas do pátio, sem todo mundo sair junto | Não conferido | Item 5 (Rodada D, 22/12) |
| MAD-07 | Tudo cheio com alguém parado segurando madeira (ou sobra de estrada), criar uma casa, mesmo com todo mundo ocupado → o parado leva a carga direto pra obra; dois armazéns, um com pátio lotado e outro com pátio livre → quem carrega vai pro de pátio livre; salvar e carregar com os dois pátios cheios → cada um continua com 2 pilhas | Não conferido | Item 5 + revisão do GPT (Rodada D, 22/12) |
| MAD-09 | Tudo cheio e todo mundo parado segurando carga; puxar uma estrada, ou criar casa e abastecer pela mão, ou todos com pedra e casa pedindo madeira → na estrada, um vai com a madeira que já segura; na casa, um larga a carga numa pilha aos pés e vai trabalhar; obra que ninguém consegue atender (ex.: falta pedra na ilha) → ninguém larga nada; a pilha volta pro armazém quando abrir vaga | Não conferido | 2ª revisão do GPT da Rodada D (22/12) |
| MAD-08 | Soltar árvore deitada perto de aldeões (com espaço nos armazéns) → ninguém larga o que fazia pra buscar; quem passa desvia; uns 20 s depois vira serviço de corte normal (salvar e carregar no meio não zera a espera); com tudo cheio fica no chão | Não conferido | Item 24 (Rodada D, 22/12). Parte (c), replantar na beira da estrada, ficou pra Fase 4 (lenhador) |
| MAD-06 | (31) Pegar pilha pequena e grande e arremessar → a grande parece mais pesada; molde de obra não deixa construir em cima de pilha | OK 21/12 | |

## Estradas

| ID | Teste | Status | Obs |
|---|---|---|---|
| EST-01 | (32) Estrada nova do meio de uma pronta, de uma curva e do meio de uma rua de ladrilho → emenda com cantos arredondados na mesma altura, tijolos continuando de uma rua pra outra (mesmo desenho), sem rasgo nem ponta fina saindo no canto, beirada da antiga não atravessa | Não conferido | Item 3 (Rodada E, 22/12): ladrilho pelo mundo, cantos seguem a curva |
| EST-02 | (33) Puxar do meio de outra e Esc antes de confirmar → cantos somem, rua original como era | OK 21/12 | |
| EST-03 | (34) Puxar tremendo a mão e por cima de morro, em rua curta e comprida → sai reta e não solta com uma mexida pequena (só afastando ~1,5 m da linha); continuação reta, 90° e 45° da rua de origem grudam com a guia dourada; curva e volta seguem o mouse sem virar quadrado; Shift traço livre, Ctrl reta perfeita | Não conferido | Item 21 (Rodada E, 22/12): encaixe por distância com histerese |
| EST-04 | (35) Estrada quase paralela a outra → encaixa com guia dourada pontilhada, que some ao sair ou com Shift; não aparece em ponta reta sem vizinha | OK 21/12 | |
| EST-05 | (36) Puxar do meio de rua pronta e em obra → anel no ponto de saída, largura certa; passar por cima ou cruzar no meio fica vermelho | OK 21/12 | |
| EST-06 | (37) Puxar da ponta de rua pronta e em obra, chegando de lado → anel e curva sem quina; em morro e beira d'água prévia colada no chão; arrastar perto da rua longe da ponta mexe a câmera | OK 21/12 | |
| EST-07 | (38) Caminho de terra de casa colada na rua → não largo demais, não aparece em casa longe da rua | Não conferido |  |
| EST-08 | (39) Várias estradas da mesma rua, dos dois lados, e uma atravessando → T ou X reto, sem peça redonda, sem ponta esticada, sem piso piscando | OK 21/12 | P#3 |
| EST-09 | (40) Molde da estrada sobre a grama → a grama some conforme avança, volta ao recuar e toda com Esc | Auto OK 23/12 (avora_test) | Refeito na rodada 2 da varredura: conferir jogando |
| EST-10 | (41) Curva e cruzamento com pouca madeira → a grama da faixa some ao confirmar, laterais ficam, não volta após salvar/carregar | Auto OK 23/12 (paisagem_test) | Refeito na rodada 2 da varredura: conferir jogando |
| EST-11 | (42) Do plano até encosta íngreme → trecho vermelho com "Terreno muito inclinado", clicar não começa obra | OK 21/12 | |
| EST-12 | (43) Arrastar no chão livre da praça → mapa se move; com Estrada ainda puxa da beira da praça e do meio/ponta de rua | OK 21/12 | |
| EST-13 | Puxar uma estrada bem comprida em terreno aberto → vai até 120 m; com a mão mais longe, aparece uma faixa vermelha da ponta até a mão e o aviso "Comprida demais: no máximo 120 m por vez"; o trecho verde ainda constrói. Numa curva fechada demais, a faixa vermelha diz "Curva fechada demais". Recuando a mão, o vermelho some. Diga se o jogo engasga ao puxar perto dos 120 m | Não conferido | P#22 |
| EST-14 | Mão livre em cima de rua, da praça ou com o Tutu selecionado → nenhuma argola; no modo Estrada, um anel fino meio transparente rente ao chão na ponta, sem passar por cima de aldeão, casa ou árvore | Não conferido | Item 28 (Rodada E, 22/12). O arrasto da ponta com a mão livre continua puxando estrada, só sem a argola |
| EST-15 | Puxar estrada da ponta de uma rua mirando de lado (90°) ou na diagonal (45°) → sai em canto reto, sem arco e sem "curva fechada"; mirando em outro ângulo (60° a 70°) → curva como antes; Ctrl continua reto e Shift livre. Puxar 20 m e voltar o mouse rápido pela estrada → a prévia encolhe junto, sem aviso; cruzar a própria prévia de lado não apaga | Auto OK 22/12 (avora_test, canto da ponta) | Revisão do GPTÉCO, 22/12. Conferir a quina por dentro |
| EST-16 | Estrada passando entre casas bem juntas (como a rua entre a fileira e a praça do save de 22/12) → não fica parada em "Falta madeira" com madeira no armazém; se um pedaço não tem como chegar, a placa diz "Sem acesso" e os aldeões fazem os outros | Auto OK 22/12 (armazens_test) | Save do Jean, revisão do GPTÉCO |
| EST-17 | Puxar estrada da ponta de uma rua em 90° e em 45° → sem bico pra fora no canto de fora; terminar a estrada quase encostando na praça → ela encosta, sem vão nos lados | Auto OK 22/12 (avora_test) | Revisão do GPTÉCO |
| EST-18 | Rua estreita emendada na ponta da rua larga, com casas em obra e prontas dos dois lados até a ponta; continuar a rua reto pela grama, e depois passar outra rua entre as fileiras → fica verde e constrói. Mirar por cima de casa pronta, de obra ou atravessando uma rua → continua vermelho | Auto OK 23/12 (estrada_test) | Print do Jean de 23/12: "Passa por cima de construção ou de rua" só com grama na frente |
| EST-19 | Mão vazia, clicar numa estrada encostada num campo girado, em obra e pronto → puxa a estrada; clicar dentro do campo copia o campo | Auto OK 25/12 (calcamento_test) | Print do Jean de 25/12 |
| EST-20 | Demolir um braço de um T, de um X e de uma curva, um depois do outro → nenhum buraco no que ficou. Abrir o save que tinha buraco → fechou | Auto OK 25/12 (calcamento_test) | Conferir no save do Jean |
| EST-21 | Duas estradas puxadas formando um L → o martelo acende e tira uma de cada vez; o mesmo L numa puxada só também separa na quina; curva aberta sai inteira; Shift, 5 m | Auto OK 25/12 (calcamento_test) | Print do Jean de 25/12 |
| EST-22 | Puxar estrada da rua pro gramado, entre casas e em volta delas → verde, sem faixa vermelha solta; confirma, os aldeões constroem e andam nela, sem grama por cima nem estrada no ar. Morro íngreme e barranco alto (mais de 1,4 m) ao lado de casa → continua vermelho, com "Terreno muito inclinado" | Auto OK 25/12 (inclinacao_test) | Print do Jean de 25/12 |
| EST-23 | Aldeão, criança, idoso e Tutu andando numa estrada bem emendada, longe da praça, com a aba Ofícios aberta → pés à mostra e aura em cima do calçamento | Auto OK 26/12 (calcamento_test, rede) | Print do Jean de 26/12 |
| EST-24 | Olhar estradas e junções de perto e com o zoom todo afastado, girando a câmera → sem grama furando, sem piscar e sem fresta escura no encontro | Não conferido | A faixa ficou 8 cm mais baixa. O GPTÉCO aprovou a c2dfc16 sem placa de vídeo: piscar só dá pra ver no PC |
| EST-25 | Templo com uma rua em volta e outra ligando ela à rua das casas → quem vai rezar e quem volta pra casa segue pelas ruas, sem rastro na grama ao lado. Quem busca madeira ou pedra ainda corta reto | Auto OK 27/12 (rua_no_lote_test) | Prints do Jean de 26/12 |
| EST-26 | Partida nova, com a mão vazia, puxar uma estrada da praça e outra de uma rua pronta → as duas saem de ladrilho, sem aprender nada, 1 pedra a cada 5 m; curva, emenda, Cancelar e demolir como sempre | Não conferido | Jean, 1 jan: a estrada de terra está desligada. Auto OK (piso_test, casos `so_ladrilho` e `so_ladrilho_no_save`) |
| EST-27 | Abrir Construir e o Livro da Criação → nenhum dos dois fala de estrada, terra ou ladrilho | Não conferido | Auto OK (menu_construcoes_test, essencia_test) |
| EST-28 | Ladrilho na mão, clicar numa estrada de terra com curva e ramos → ela acende inteira com o preço, e vira ladrilho aos poucos, no mesmo traçado, com gente andando nela | Fora do jogo com a terra desligada (1 jan) | Segue no piso_test, que liga a terra |
| EST-29 | Puxar ladrilho do meio, da ponta ou até uma estrada de terra → vermelho, com o aviso de trocar primeiro. Terra saindo de ladrilho → pode | Fora do jogo com a terra desligada (1 jan) | Segue no piso_test, que liga a terra |
| EST-30 | Trocar sem pedra → "Falta pedra" na placa, e todos seguem andando na terra | Auto OK 27/12 (piso_test) | |
| EST-31 | Salvar e abrir no meio de uma troca → cada pedaço volta com o piso dele, e a obra continua | Auto OK 27/12 (piso_test) | |
| EST-32 | Estrada de ladrilho saindo da praça → a mesma pedra, sem emenda | Visual na nuvem 27/12 | |
| EST-33 | Curva, T e ponta de ladrilho → o desenho casa e a beira é de pedras inteiras | Visual na nuvem 27/12 | |
| EST-34 | Trocar terra por ladrilho → a beira de terra some e a de pedra aparece quando termina | Fora do jogo com a terra desligada (1 jan) | Segue no piso_test, que liga a terra |
| EST-35 | Passar a mão vazia em qualquer rua, pronta ou em obra → o pedaço perto da mão acende em dourado, só onde o clique puxaria estrada; na grama e com algo na mão, não | Auto OK 28/12 (brilho_da_rua_test); imagem da nuvem comparada com a praça, de dia e de noite, 28/12 | |
| EST-36 | Rua inclinada, em qualquer ângulo → quem passeia, reza ou carrega anda reto por ela, sem zigue-zague e sem cortar pela grama, de perto e de longe | Auto OK 28/12 (rua_torta_test) e na vila do Jean | Relato do Jean de 28/12 |
| EST-37 | Junção de estradas, com um toco passando dela: mão vazia sobre o toco e em cada braço → a luz fica embaixo da mão e pega todas as ruas que chegam ali, sem corte na emenda e sem ponto estourado; clicar e arrastar puxa daquele ponto (a até 1 m da emenda, puxa dela) | Auto OK 29/12 (brilho_da_rua_test); imagem da nuvem OK | Print do Jean de 29/12; ver na tela |
| EST-38 | Pouca pedra, puxar uma rua comprida e depois pedir um prédio ou melhoria que usa pedra → o prédio recebe primeiro e a rua fica com o que sobra; quem já levava pedra pra rua entrega lá. Com a bandeira na rua, ela passa na frente | Não conferido | Auto OK (prioridade_test) |

## Aldeões

| ID | Teste | Status | Obs |
|---|---|---|---|
| ALD-01 | (44) Uma partida até 40 → casa nova não faz aparecer gente (4B); só nasce de casal com reprodutor; ritmo bom (uns 57 min na simulação) | Não conferido | Mudou em 25/12 |
| ALD-02 | (45) Afastar e aproximar numa multidão → passos, chapéu de cada ofício, cores, sombras, pegar e arremessar | OK 21/12 | P#11 teste de escala |
| ALD-03 | (46) Vila sem tarefa → de rua a rua o passeio fica nas ruas, praça e caminhos das portas; quem coleta ou constrói vai ao campo | Não conferido | Mudou 22/12 (item 32a): o passeio também vai à grama dos arredores (ALD-17) |
| ALD-04 | (47) Poucas árvores livres → de vez em quando um sai de casa, passeia e volta; soltar árvore perto → ele vai buscar | Não conferido | |
| ALD-05 | (48) Mão sobre casas mostra "5/5"; mais gente que vagas → sem casa senta na praça com aviso; casa nova → vão pra ela | OK 21/12 | |
| ALD-06 | (49) Aldeão coletando e outro passeando, grama e rua → pés acompanham velocidade e curvas, sem deslizar | Não conferido | |
| ALD-15 | Vila com mais de 60 moradores; afastar a câmera uns 35–50 m e acompanhar quem sai de casa, passeia e volta, por uns 10 min → ninguém anda com a pose parada; se vir, apertar F8 no build de diagnóstico | Não conferido | P#25, corrigido 21/12 (animacao_test e render_test cobrem sem tela) |
| ALD-17 | Vila sem tarefa, uns 10 min com 20 a 40 moradores. Acompanhar alguns passeios → uns ficam perto, outros vão até o fim das ruas e outros a pontos de grama em volta da vila (até uns 75 m do centro); a caminho, usam as estradas enquanto dá e só saem pra grama perto do destino; ninguém entra na água, em lote, no templo nem sai da ilha; ninguém para em cima de árvore ou pedra | Não conferido | Item 32a, 22/12. Revisão do GPT 22/12: perto é até 25 m e longe até 90 m também pra praça e templo; jogar uma pedra no ponto onde alguém vai parar → ele não para em cima, segue. Paradas, conversas e reza espaçada ficam pra parte (b) |
| ALD-18 | Mais gente sem casa que lugares na praça (demolir casas cheias) → os que não cabem na praça sentam na grama em volta dela, cada um no seu lugar, fora de rua, lote e água; construir casa ou estrada em cima de um desses lugares → ele vai pra outro | Não conferido | Revisão do GPT, 22/12 |
| ALD-19 | Aldeão parado colado numa casa; acertar com pedra vindo de vários lados (e arremessar ele contra a casa) → cai pra fora, nunca fica dentro da casa | Não conferido | Revisão do GPT, 22/12 |
| ALD-16 | Com mais de 60 moradores, seguir alguém carregando madeira. Afastar aos poucos até o máximo, apontar para ele e aproximar de novo. Conferir se passos e curvas seguem fluidos, a carga acompanha, a roupa não muda de cor ao afastar e a mão seleciona o aldeão certo | Não conferido | P#25, fluidez no zoom |
| ALD-07 | (50) Entregas entre casas e depósito, estrada em L e incompleta → usam a rua, saem só pra chegar na árvore, sem volta enorme | OK 21/12 | |
| ALD-08 | (51) Cruzamentos e entregas → parar um pouco no passeio é normal; "andando" sem sair do lugar não pode | OK 21/12 | |
| ALD-09 | (52) Esquinas (freiam, olham, meia-volta), saindo pela porta, em pânico; Tutu contornando casas, afastando/aproximando → nada trava nem atravessa parede | OK 21/12 | |
| ALD-10 | (53) Arremessar com a mão, Tutu jogar um, acertar um com pedra; olhar de lado → deita sem girar pra dentro do chão, levanta uma vez | Não conferido | Mudou 21/12 (P#23): no declive o corpo deitado inclina junto com o chão |
| ALD-11 | (54) Arremessos forte e fraco, pelo Tutu e com pedra pesada e rápida → cai uma vez (pulinho já deitado), desliza, levanta uma vez | Não conferido | Mudou 22/12 (item 27): pedra leve ou devagar só faz cambalear (ALD-20) |
| ALD-20 | Pedra pequena jogada devagar num aldeão andando → ele balança um instante parado no lugar e segue andando, sem cair e sem mexer no alinhamento; pedra grande ou rápida (ou soltar uma pedra de uns 4 m em cima da cabeça dele) → cai como antes e o alinhamento cai; a pedra quica pro lado, não fica em cima dele; pedra que pousa a 2 m dele sem encostar → nada | Não conferido | Item 27, 22/12. Auto OK na suíte avora |
| ALD-12 | (55) Arremessar devagar e forte na grama → cai de frente pro lado do arremesso (cambalhota se forte), levanta e volta à rotina; soltar parado não derruba; salvar com alguém caído volta em pé | OK 21/12 | |
| ALD-13 | (56) Bola de fogo em aldeão inteiro e longe da água → zigue-zague com chamas 4–6 s, apaga e volta, ferido; perto de poço/lago corre pra água; chuva apaga na hora | OK 21/12 | |
| ALD-14 | Arremessar um aldeão forte morro acima, contra encosta íngreme, e olhar de lado → no voo não atravessa o morro; deitado, o corpo inclina com a encosta e cabeça, tronco e pés ficam por cima do chão; levanta em pé, em cima da superfície. Repetir com árvore e pedra na mesma encosta → nada entra no chão | Não conferido | P#23 |
| ALD-21 | Lenhadores passeando longe e o armazém com vaga → vão primeiro nas árvores perto do armazém, não na que está do lado deles; pedra igual | Auto OK 25/12 (armazens_test) | Ver na vila grande |
| ALD-22 | Vila com mais de 60, trocar o ofício de gente que já trabalhou e afastar a câmera → quem leva carga aparece inteiro, com chapéu, de perto e de longe | Auto OK 28/12 (gestos_test, `chapeu_longe`; imagem na nuvem) | Ver na tela |
| ALD-23 | Barranco ao lado de um campo ou de uma rua, e a montanha → ninguém sobe pela rocha, dão a volta; pela rua passam; ninguém fica preso em cima | Auto OK 28/12 (barranco_test) | Foto do Jean de 28/12. Ver na vila dele |

## Gestos dos aldeões (28/12)

Só desenho: tempo, custo e rota não mudam. Suíte `gestos_test`.

| ID | Teste | Status | Obs |
|---|---|---|---|
| GES-01 | Obra com 3 construtores, câmera perto → martelo de joelhos, martelo em pé, serrote, tábua erguida e conferindo a obra; cada um num gesto e trocando de vez em quando | Não conferido | |
| GES-02 | Lenhador na árvore → machado de lado, machado de cima e, às vezes, a pausa pra enxugar a testa; árvore caída no chão → machado de cima | Não conferido | De cima a copa tapa: olhar de lado |
| GES-03 | Pedreiro na pedra solta → picareta, marreta dando a volta e alavanca | Não conferido | |
| GES-04 | Estrada em obra → martelo de joelhos, pilão socando o chão e conferir | Não conferido | |
| GES-05 | Pegar, assustar e pôr fogo em quem trabalha; deixar o serviço acabar → a ferramenta some na hora, junto com a tábua ou o cavalete do chão | Auto OK 28/12 (gestos_test) | Ver na tela |
| GES-06 | Afastar e aproximar a câmera de uma obra em vila com mais de 60 → o gesto e a ferramenta continuam iguais na troca, uns 40 m | Não conferido | |
| GES-07 | Pausa, 1×, 2× e 3× → os gestos param e aceleram junto | Não conferido | |
| GES-08 | Salvar com alguém cortando e carregar → volta com o machado na mão | Auto OK 28/12 (gestos_test) | |
| GES-09 | Mulher de vestido e homem → braço, mão e ferramenta certos, sem a mão soltar do cabo | Não conferido | |
| GES-10 | Campo dourado com 4 agricultores → foice e amarrar o feixe; depois do corte, enxada e semear | Não conferido | |
| GES-11 | Qualquer um numa pilha do chão → abaixa e cata | Não conferido | |
| GES-12 | Vários rezando no templo → de joelhos ou de braços pro céu, lado a lado e não um dentro do outro; criança não reza | Não conferido | |
| GES-13 | Levar madeira, pedra e trigo → no ombro, no colo ou nas costas, com as mãos na carga andando, parado e correndo | Não conferido | |
| GES-14 | Cortar com carga já feita → a carga fica no chão do lado dele e sobe quando ele anda | Não conferido | Em ladeira ela pode afundar ou flutuar um pouco |
| GES-15 | Passeio de dia → param pra conversar de frente um pro outro, sentam, se espreguiçam e acenam; perto do Tutu, acenam pra ele | Não conferido | |
| GES-16 | Medo alto e a mão em cima de quem trabalha → o golpe quase para, ele se encolhe com a ferramenta na mão; tirou a mão, volta a bater | Auto OK 28/12 (gestos_test) | Ver na tela |
| GES-17 | Lenhador em várias árvores → a lâmina encosta na casca, sem parar no ar nem atravessar o tronco | Auto OK 28/12 (gestos_test) | Ver na tela |
| GES-18 | Recado da Árvore dos Desejos → quem leva pendura com as duas mãos no alto | Não conferido | |
| GES-19 | Pedreira com 4 pedreiros → picareta de frente, talhadeira com martelo e a pausa do suor; nada entra na rocha e o pó sai na batida | Auto OK 28/12 (gestos_test) | Ver na tela |
| GES-20 | Vários rezando só no templo → quem chega depois anda até um lugar vago; ao acabar, levanta e sai andando de onde está, sem deslizar pro lado | Auto OK 28/12 (gestos_test, caso reza) | Relato do Jean de 28/12 |

## Mão, árvores e pedras

Regra do Jean (21/12): tudo que vale pra madeira vale pra pedra. Teste novo de madeira entra com o par de pedra.

| ID | Teste | Status | Obs |
|---|---|---|---|
| MAO-01 | (57) Pegar de novo no ar: árvore rolando no morro, pedra no ar, aldeão arremessado → nada sai voando ao pegar | OK 21/12 | |
| MAO-02 | (58) Árvores no morro, contra casa, contra árvore, no depósito; soltar uma em pé → rolam na medida, deitada fica natural, nada pula ao parar | Não conferido | Mudou 22/12 (item 19): a árvore bate na casa de verdade (girada, até o telhado), não mais numa caixa alta em volta do lote |
| MAO-03 | (59) Troncos na encosta e arremesso de lado batendo em pedras, casas e árvores; pegar de novo depois que parar | OK 21/12 | Salvar/carregar com tronco rolando também OK |
| MAO-04 | (60) Árvore contra casa com aldeões perto, olhar de perto → pés não atravessam o tronco | OK 21/12 | |
| MAO-05 | (61) Pedras e árvores em vários lugares → param sem pular, som de baque certo; pedra em lote de obra sai de cima | OK 21/12 | |
| MAO-06 | (62) Árvore, pedra e aldeão sem segurar o clique; 2º clique solta parado ou lança mexendo; Esc solta, outro Esc pausa; Alt+Tab não estraga; chacoalhar molde some com poeira sem gastar | OK 21/12 | |
| MAO-07 | (63) Soltar árvore → base toca o chão antes de tombar; segurar 2º clique ~0,3 s planta na grama; na rua só cai | OK 21/12 | |
| MAO-08 | (64) Cliques curto e demorado com aldeão, pedra, árvore; chacoalhar molde, levantar tronco caído e plantar (só árvore); pedra em aldeão derruba | OK 21/12 | |
| MAO-09 | (65) Arrastar o chão pra frente, trás e lado, com câmera girada → dedos firmam, pulso faz força, mão relaxa ao soltar | OK 21/12 | |
| MAO-10 | (66) Árvore ou bola de fogo na mão, Alt+Tab, soltar fora e voltar (também em outra tela) → partida e mão continuam; Esc cancela e depois pausa | OK 21/12 | |
| MAO-11 | (67) Pedra na mão mesmo segurando o clique; 2º clique parado solta, mexendo arremessa; acertar aldeão derruba e conta; chacoalhar sem clicar solta | OK 21/12 | |
| MAO-12 | (68) Árvore na mão andando, girando e aproximando; segurar na grama planta (na estrada fica deitada); curto parado cai deitada, mexendo arremessa | OK 21/12 | |
| MAO-13 | (69) Molde de casa, santuário, totem ou estrada, chacoalhar rápido ~3 vezes → some com som e poeira; mexer normal, girar câmera e arrastar mapa não cancelam | OK 21/12 | |
| MAO-14 | (70) Soltar árvore parada na praça e na estrada → fica deitada, continua lá após salvar/carregar, Tutu leva ao depósito | OK 21/12 |  |
| MAO-15 | Mão vazia passando devagar e rápido sobre telhados, templo, árvores altas, pedras e numa encosta íngreme (olhar de lado) → a mão inteira, até o punho, passa pela frente ou por cima, sem atravessar e sem pulo nas quinas; apontando pra pegar uma árvore, ela encosta nela; segurando pedra ou árvore, o que está na mão passa por cima do telhado; a bola de fogo sai de onde a mão está | Não conferido | Mudou 30/12: a livre desvia vindo pra câmera. Auto OK (avora_test, mao_no_mouse_test) |
| MAO-20 | Câmera bem deitada, de perto e de longe, mouse em casa, armazém, árvore, Árvore dos Desejos e aldeão, com a mão livre, o cinzel e o martelo → a ponta dos dedos, o cristal e a cabeça do martelo ficam no ponto do mouse, e o que acende é o que está debaixo deles; gente e casa escondidas atrás não acendem; mouse parado, a mão não treme | Não conferido | Jean, 30/12. Auto OK (mao_no_mouse_test) |
| MAO-21 | Câmera deitada, segurando pedra, árvore ou aldeão por cima de uma casa → a mão sobe com ele e a mãozinha dourada mostra onde ele cai; no chão limpo, só a mão | Não conferido | 30/12. Auto OK (ponteiro_test) |
| MAO-22 | Mão por cima de aldeão, pedra, pilha e árvore sem encostar o dedo neles, em vários ângulos e zooms → o que está entre o começo da palma e a ponta dos dedos acende, e o clique pega esse; com o bracelete em cima, nada | Não conferido | 31/12. Auto OK (pegada_test, 20 ângulos e distâncias) |
| MAO-23 | Dois na mão (criança do lado do adulto, pedra perto de árvore) → acende o mais central, e parado não fica trocando | Não conferido | 31/12. Auto OK (pegada_test) |
| MAO-24 | Gente atrás de casa ou de copa, com a mão por cima → não vem através da casa; da árvore, vem a árvore | Não conferido | 31/12. Auto OK (pegada_test) |
| MAO-25 | No meio das árvores e no meio do povo: arrastar o mapa, copiar casa, colher, clicar no Tutu e no mural → dá pra fazer sem pegar coisa sem querer | Não conferido | 31/12. Ver se incomoda |
| MAO-19 | Arrastar o mapa com a mão em cima de uma casa, do templo e de uma árvore → a mão fecha apoiada no telhado, na cúpula e na copa, sem atravessar; na grama ela agarra a terra como antes; a câmera não dá salto | Auto OK 22/12 (avora_test, mão por cima) | Revisão do GPTÉCO, 22/12 |
| MAO-17 | Arremessar pedra e árvore contra uma casa: baixo, pelo canto (na diagonal da casa girada) e por cima do telhado → baixo bate na parede e volta; no canto só bate onde tem parede; por cima do telhado passa; pedra que cai no telhado escorrega pra fora e para no chão, nunca dentro da casa; parada colada na parede não pula pra longe | Não conferido | Item 19, 22/12. Auto OK na suíte avora (testar_parede_das_casas) |
| MAO-18 | Modo estrada, casa, santuário e martelo: mexer a mão devagar e parar → a ponta do dedo indicador fica exatamente no ponto do mouse (onde a rua termina ou o molde está), com o punho para cima, em grama, encosta e perto de casas; sair do modo → a mão volta ao normal sem pulo | Não conferido | Item 20, 22/12. Auto OK na suíte avora |
| MAO-16 | Soltar pilha de madeira, pilha de pedra, árvore e pedra em cima de uma casa pronta (e arremessar uma árvore pra parar no telhado) → vai pro chão encostado nela, do lado de onde veio a mão, nunca dentro nem em cima; em obra e armazém continua sendo entrega | Não conferido | Item 8, 22/12 (Falhou 21/12 antes da correção). Auto OK na suíte avora |

## Área de influência da mão (29/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| ARE-01 | Partida nova, plantar → a borda dourada sai da praça e se abre em 2 s, depois fica só um fio leve | Auto OK 29/12 (alcance_test) e imagem | Ver em movimento |
| ARE-02 | Passar a mão vazia perto da borda → acende forte só o pedaço em volta dela, e volta pro fio leve ao sair | Auto OK 29/12 (alcance_test) e imagem | |
| ARE-03 | Clicar numa árvore, pedra, pilha ou pessoa a mais de 5 m da linha → não pega: som curto e "A mão não alcança aqui"; arrastar dali puxa o mapa | Auto OK 29/12 (alcance_test) | |
| ARE-04 | Com uma árvore na mão, levar o mouse pra longe → a mão para 5 m depois da linha e corre por ali sem tremer nem pular | Auto OK 29/12 (alcance_test) | Sentir na mão |
| ARE-05 | Arremessar pedra, árvore e pessoa pra fora → voa e cai lá | Auto OK 29/12 (alcance_test) | Pessoa no teste |
| ARE-06 | Casa quase toda pra fora da linha → molde vermelho com o motivo; com um quarto do lote dentro vale (ARE-20) | Auto OK 29/12 (alcance_test) | |
| ARE-07 | Puxar estrada pra longe → ela para na borda e diz por quê; de uma rua lá de fora não sai outra | Auto OK 29/12 (alcance_test) | |
| ARE-08 | Chuva mirando longe → a mira para 5 m depois da linha, cai ali e apaga fogo um pouco além | Auto OK 29/12 (alcance_test) | |
| ARE-09 | Bola de fogo jogada pra fora → some numa fumacinha ao passar dos 5 m de folga, sem queimar; a fé foi gasta | Auto OK 29/12 (alcance_test) | |
| ARE-10 | Casas em fila pra fora → a área vai junto; martelo na do meio mostra em vermelho o que se perde; demolir solta as de fora, e refazer a do meio devolve tudo | Auto OK 29/12 (alcance_test) e imagem | |
| ARE-11 | Segurar uma casa que ficou fora → não copia; clique curto não faz nada, e o cinzel e o martelo alcançam | Auto OK 30/12 (alcance_test, cinzel_test) | |
| ARE-12 | Obra na beira da vila → borda cresce em 2 s. Demolir antes de terminar a textura → sem expansão fantasma. No meio da vila, a borda fica parada | Auto OK (alcance_test) | Não conferido em tela |
| ARE-13 | Deus bom, neutro e mau → borda dourada, suave e avermelhada, mudando aos poucos; de noite não ofusca | Imagens da nuvem 29/12 | Conferir na tela |
| ARE-14 | Carinho e tapa no Tutu fora da área → funcionam; ele e os aldeões trabalham lá normal | Auto OK 29/12 (alcance_test) | |
| ARE-15 | Prédio na mão perto da borda, verde → aparece bem clarinho o território que ele traz, junto com as casas soltas que ele religa; vermelho, campo, poço, mural, estrada ou no meio da vila, nada; cancelou, some | Auto OK 29/12 (alcance_test) e imagem | Ver em movimento |
| ARE-16 | Mão longe da borda, de dia e de noite, de perto e de longe → dá pra ver onde ela está sem procurar, e não incomoda | Imagens da nuvem 30/12 | Sentir a força na tela |
| ARE-17 | Partida nova → a área é só um anel em volta da praça (32 m), com árvore e pedra dentro pra levar as 3 cargas, e cresce com cada casa | Auto OK 30/12 (alcance_test, 8 partidas simuladas) | Sentir o tamanho |
| ARE-18 | Campo com só um pedaço dentro da área → molde verde, planta, copia e se colhe inteiro, também do lado de fora; todo fora → vermelho e nada disso | Auto OK 30/12 (alcance_test) | Sentir jogando |
| ARE-19 | Pedra, árvore ou pessoa até 5 m pra fora da linha → acende e se pega; dá pra soltar lá e pegar de novo; mais longe, só o recado | Auto OK 30/12 (alcance_test) | Sentir na mão |
| ARE-20 | Casa, armazém e templo com pouco mais da metade pra fora da linha, em qualquer giro → verde; quase todo fora → vermelho | Auto OK 30/12 (alcance_test) | Sentir jogando |

## Tutu

| ID | Teste | Status | Obs |
|---|---|---|---|
| TUT-01 | (72) Clicar no Tutu ou no cartão dele, embaixo à direita → abre os 5 botões, com Carinho e Tapa maiores. Mover, girar, zoom, trocar de vista e clicar no mapa não fecham; clicar de novo, X ou Esc fecham | Auto OK 29/12 (tutu_cartao_test) e imagem | Cartão fixo, 29/12 (antes era um menu em cima dele) |
| TUT-02 | (73) Bem perto do Tutu olhando, recebendo carinho e levando susto → orelhas presas na cabeça, ponta mexendo, pelo por fora | OK 21/12 | |
| TUT-03 | (74) Tutu andando, correndo, recebendo carinho e levantando tronco → ombros e coxas cheios, cotovelos e joelhos dobram, patas presas ao corpo | OK 21/12 | |
| TUT-04 | (75) Tutu volta a brincar com moradores sem tarefa; arrastar o mapa fora das ruas → câmera mexe | Não conferido |  |
| TUT-05 | Tutu no modo Seguir; passar o mouse pelo cartão dele aberto e por outros botões do HUD → a mão fica parada no último ponto do chão e o Tutu não dispara pro fundo; tirar o mouse dali → a mão volta a seguir | Não conferido | Item 29, 22/12. Auto OK 29/12 (avora_test) |
| TUT-06 | Encher o armazém até 100, com o pátio vazio ou não (com `--madeira-999` ou jogando) → o Tutu não sai mais atrás de árvore e não larga pilha nova na grama; se já estava levando, entrega uma vez (pode ser no pátio) e volta a brincar. Abriu espaço pra uma árvore inteira num armazém → volta a buscar. O que você põe com a mão no pátio continua valendo. Mão em cima do armazém → "Madeira 94/100 · 6 a caminho · Sem espaço livre" | Auto OK 23/12 (armazens_test) | Regra "Parar no 100" do Jean, 23/12 (antes ele enchia o pátio) |
| TUT-07 | Tutu com a madeira ensinada e armazém e pátio cheios → passeia, brinca ou fica à toa; armazém cheio não faz ele jogar gente no lugar de ajudar | Auto OK 29/12 (armazens_test) | Revisão do GPTÉCO |
| TUT-08 | Armazém cheio ou com 1 a 3 vagas, uns 10 min com obra gastando madeira → toda viagem do Tutu termina em entrega; ele não larga o tronco do lado das pilhas pra pegar de novo. Sem vaga pra árvore inteira, nem sai atrás dela | Auto OK 23/12 (armazens_test, e o save do Jean sem janela) | Print e save do Jean, 23/12 |
| TUT-09 | Jogar uns 30 min sem carinho nem tapa → o Tutu passa a maior parte do tempo à toa e, de vez em quando, traz madeira, brinca ou joga alguém; nada na tela fala do lado bom ou mau dele | Não conferido | Simulado em 29/12 (tutu_sim) |
| TUT-10 | Esperar o Tutu dormir ou cochilar no recanto e levantar (sozinho, chamado, com carinho e com tapa) → sai andando de pé, com as quatro patas e a cabeça reta | Auto OK 26/12 (recanto_test) | Ver o levantar, que agora é mais suave |
| TUT-11 | Seguir o Tutu uns 5 min sem mexer nele → anda pela vila toda, senta, se lambe, cheira casa, deita no sol e senta pra ver gente trabalhando; as poses entram e saem macias e as patas encostam no chão. Oferecer um tronco enquanto se lambe → come sem manter a pose anterior | Não conferido | Rodada 1 do Tutu, 29/12 |
| TUT-12 | Esperar ele jogar alguém e dar um tapa logo depois, umas quatro vezes seguidas (uma por arremesso) → a cada tapa o cartão diz o que ele entendeu; no último, "Nunca mais vai jogar gente", e ele nunca mais joga | Auto OK 29/12 (tutu_test) | |
| TUT-13 | Clicar nele com alguém erguido nas patas e dar um tapa → solta a pessoa viva, sem jogar, mesmo se antes levou um carinho. Com um tronco, larga o tronco | Auto OK 29/12 (tutu_test) | |
| TUT-14 | Dar tapa e carinho quando ele não fez nada → só a reação dele, nada aprendido nos Aprendizados; o tapa não mexe na barra cruel e bondoso | Auto OK 29/12 (tutu_test) | |
| TUT-15 | Esperar ele chamar gente pra brincar → se abaixa e pula, até quatro pessoas em volta pulam, dançam e acenam, viradas pra ele; depois cada um segue o caminho | Não conferido | |
| TUT-16 | Depois de ele jogar alguém na frente de outros → o medo sobe no mural e a barra cruel e bondoso não mexe; quem está à toa se afasta quando ele chega perto e, se ele chamar pra brincar, correm e ele fica de orelha caída | Auto OK 29/12 (tutu_test) | Ver a cena |
| TUT-17 | Com um ou dois tapas a mais num hábito já baixo → às vezes ele vai até a pessoa ou a árvore, olha, olha pra mão e desiste, sem fazer | Auto OK 29/12 (tutu_test) | Ver a cena |
| TUT-18 | Clicar no Tutu e em Aprendizados → abre com o jogo parado; o que ele já fez com uma barrinha dourada do quanto gosta e uma setinha, o que zerou como "nunca mais", o que nunca fez como ???, nenhum número; fecha no X, no Esc e clicando fora. Só a aba Na vila até aprender o novelo ou o peixe; aí aparece a aba Brinquedos | Auto OK 29/12 (tutu_test, tutu_ajudar_test) e imagem | Não conferido |
| TUT-19 | Ensinar umas coisas, salvar, fechar e abrir → os Aprendizados mostram o mesmo | Auto OK 29/12 (tutu_test) | |
| TUT-20 | Aprendizados tem uma linha para trazer madeira ou pedra. Com ambas disponíveis, a coleta prioriza o maior déficit de obras e lenha. Encher um estoque deixa só a outra opção. Trigo continua separado. | Não conferido | |
| TUT-21 | Confirmar várias obras de uma vez, com material no armazém → de vez em quando ele leva uma carga até uma delas; a obra nunca recebe mais do que pede | Auto OK 29/12 (ajuda_tutu_test) | Ver a cena |
| TUT-22 | Tapa com ele carregado → a carga cai ali e vira pilha comum, que qualquer um pega. Chamar o Tutu também faz ele largar | Auto OK 29/12 (ajuda_tutu_test) | |
| TUT-23 | Demolir a obra pra onde ele vai, ou completar ela com a mão, com ele carregado → ele guarda no armazém; nada some | Auto OK 29/12 (ajuda_tutu_test) | |
| TUT-24 | Livro da Criação, aba Tutu, Construtor avançado por 15 → antes de aprender, os Aprendizados não falam dele; depois, aparece como ??? até ele construir a primeira | Auto OK 29/12 (ajuda_tutu_test) e imagem | |
| TUT-25 | Com ele aprendido, fazer casa, armazém, templo e uma reforma → quando o material de uma obra já chegou todo, às vezes ele corre até ela e termina em poucos segundos (o templo, uns 40), batendo com as patas e levantando poeira; o construtor que está lá continua. Estrada e campo, nunca | Auto OK 29/12 (ajuda_tutu_test) | Ver a cena |
| TUT-26 | Tapa com ele construindo → para na hora, e a obra fica como está. Carinho → ensina, e ele continua | Auto OK 29/12 (ajuda_tutu_test) | |
| TUT-27 | Salvar com ele carregado e com ele construindo, fechar e abrir → continua de onde parou, sem perder nem ganhar material | Auto OK (ajuda_tutu_test, pedra_e_save) | Não conferido no PC. Com o Tutu levando 5 pedras, reabrir em pausa e conferir as 5 a caminho no mesmo depósito. Após a entrega, o estoque sobe 5 e a reserva some. |
| TUT-28 | Campo dourado, com ou sem agricultor nele → de vez em quando o Tutu vai até a beira do trigo, se abaixa e corta com as patas; o monte cresce do lado dele, e ele leva até 12 na cabeça pro celeiro. Num campo quase colhido, termina o que falta | Auto OK 29/12 (ajuda_tutu_test) e imagem | Ver a cena em movimento |
| TUT-29 | Tapa, chamar, demolir o campo ou o celeiro com ele cortando → para, e o que já cortou fica no chão ou vai pra outro celeiro; nada some | Auto OK 29/12 (ajuda_tutu_test) | |
| TUT-30 | Salvar com ele cortando, fechar e abrir → ele volta já levando o que cortou; o resto do campo continua em pé | Auto OK 29/12 (ajuda_tutu_test) | |
| TUT-31 | Pôr pra trabalhar → anda a 4,0 e vai erguer a 5,5. Descansa com gesto por 3 a 5 s só entre serviços. Dar folga → termina o que leva e se espreguiça. | Não conferido | |
| TUT-32 | Cansado, para pra respirar. Irritado, termina até com o coletor e descansa emburrado. | Não conferido | |
| TUT-33 | No zero, conclui a viagem antes da birra. Só volta no outro dia e aceita ordens aos 50 de alegria. | Não conferido | |
| TUT-34 | Livro, aba Tutu: sem Recanto os brinquedos não podem ser aprendidos; com ele, 5 de Essência cada e o brinquedo aparece lá. Ficar com o Tutu ou um aldeão no lugar do arranhador → ele só aparece quando saírem | Auto OK 29/12 (tutu_ajudar_test, essencia_test) | |
| TUT-35 | Olhar ele com o novelo e o peixe → às vezes faz carinho, às vezes bate, às vezes joga longe, corre atrás, brinca lá e traz na boca. Caiu no mar ou em cima de prédio → reaparece no Recanto. O arranhador ele só arranha | Auto OK 29/12 (tutu_ajudar_test) e imagem | Ver a cena em movimento |
| TUT-36 | Aprender o Coletor avançado → a mais de 28 m se aproxima e só então mira e joga madeira, pedra e comida, que cai certinho no armazém ou no celeiro sem acertar ninguém. Demolir o destino com a carga no ar, ou salvar e abrir → ela cai no chão ou chega; nada some | Não conferido | Ver a cena em movimento |
| TUT-37 | Deixar o Tutu livre um dia → uma vez ele procura um canto de grama, se agacha e faz um cocô, cheira e resolve o que fazer | Auto OK 29/12 (tutu_coco_test) e imagem | Ver a cena em movimento |
| TUT-38 | Ele enterra → leva na pata até perto de um campo que está crescendo, cava, fica o montinho com a patada, e saem brilhos do trigo | Auto OK 29/12 (tutu_coco_test) e imagem | Ver a cena em movimento |
| TUT-39 | Ele come o cocô → faz careta balançando a cabeça. Joga num aldeão → acerta, a pessoa cai, levanta e corre dele | Auto OK 29/12 (tutu_coco_test) e imagem | Ver a cena em movimento |
| TUT-40 | Chuva em cima do cocô, ou uma obra → some. Tapa ou Chamar Tutu com ele na pata → larga no chão | Auto OK 29/12 (tutu_coco_test) | |
| TUT-41 | Vila de 20 ou mais, fora da proteção do começo → de vez em quando ele pega alguém (sem ter comido ninguém nem recebido lição, ganha prioridade em hora sorteada entre o entardecer do dia 2 e a manhã do dia 3, mantida ao reabrir), segura uns 4 s e come, sem sangue; a mensagem só vem depois, a vila fica com medo dele e a barra não anda. Nunca criança nem grávida, no máximo uma por dia | Auto OK 29/12 (tutu_coco_test) | Não conferido no ritmo novo: 1 a cada 2 dias, mais ou menos, sem ensinar |
| TUT-42 | Tapa enquanto ele segura a pessoa → solta ela viva, e ele entende que não pode | Auto OK 29/12 (tutu_coco_test) | |
| TUT-43 | Dar folga ao Tutu no meio de um serviço → ele termina, se espreguiça, e não pede carinho nem tapa por aquilo | Auto OK 29/12 (tutu_ajudar_test) | |
| TUT-44 | Lançar a chuva pela primeira vez → recado de página nova e o cartão Chuva do Tutu no Livro, por 10; com o fogo, igual. Antes disso, nenhum dos dois aparece | Auto OK 29/12 (tutu_milagres_test) e imagem | |
| TUT-45 | Com a Chuva do Tutu → uma vez por dia, no máximo, ele ergue as patas perto de um campo verde e chove; o trigo pula um estágio e a tua fé não mexe | Auto OK 29/12 (tutu_milagres_test) e imagem | Ver a cena em movimento |
| TUT-46 | Pôr fogo numa árvore com ele à toa ali perto → às vezes ele chama a chuva na hora e salva a árvore | Auto OK 29/12 (tutu_milagres_test) | Ver a cena em movimento |
| TUT-47 | Com o Fogo do Tutu, sem ensinar → raramente ele vai pra um canto vazio e brinca com uma chama na pata; nada queima | Auto OK 29/12 (tutu_milagres_test) e imagem | Ver a cena em movimento |
| TUT-48 | Três carinhos por mexer com fogo → passa a mirar e jogar numa árvore ou num adulto, uma vez por dia; a vila fica com medo dele, a tua barra não anda, ninguém morre | Auto OK 29/12 (tutu_milagres_test) e imagem | Ver a cena em movimento |
| TUT-49 | Tapa enquanto ele mira com a chama → apaga, ele entende que não pode, e nada queima | Auto OK 29/12 (tutu_milagres_test) | |
| TUT-50 | Deixar o cartão aberto e ficar olhando → o Tutu segue a vida. Abrir com ele à toa → uma olhadinha pra mão; com ele carregando, comendo ou dormindo → nem isso | Auto OK 29/12 (tutu_cartao_test) | Ver a olhadinha em movimento |
| TUT-51 | C e T com o cartão fechado, vendo o Tutu → carinho e tapa, um por aperto. Com ele fora da tela ou atrás da árvore ou de uma casa → não ensina e avisa que a tecla 2 leva até ele | Auto OK 29/12 (tutu_cartao_test) | |
| TUT-52 | Esperar ele acabar de fazer algo → Carinho e Tapa com contorno dourado, que vai apagando em 14 s; com o cartão fechado, um fio dourado em volta dele. Deu a lição → apaga na hora | Auto OK 29/12 (tutu_cartao_test) e imagem | Ver se chama atenção sem incomodar |
| TUT-53 | Ele pegando, levando ou mirando alguém → nenhum contorno até o fato acontecer; o tapa já vale | Auto OK 29/12 (tutu_cartao_test) | Regra do Jean: nada avisa antes nem durante |
| TUT-54 | T com uma árvore, pedra ou molde na mão → ele leva a lição, e a mão continua onde está, sem largar nada | Auto OK 29/12 (tutu_cartao_test) | Ver se dá pra entender sem a mão ir até ele |
| TUT-55 | Obra pronta com ele indo buscar algo → não desvia, termina a entrega, descansa e vai construir. A bandeira desempata. | Não conferido | |
| TUT-56 | Chamado de obra não corta a brincadeira. Fechar a entrada do Recanto com ele a caminho do brinquedo → ele desiste e volta a atender chamado e a cochilar. Com o novelo ou o peixe, dar carinho ou tapa enquanto ele acaricia, bate ou joga longe, ou logo depois → a linha certa sobe ou desce na aba Brinquedos. Com carinho ele continua; com tapa ele larga, e o brinquedo volta pro lugar. Zerou os três → ele só usa o arranhador | Auto OK 29/12 (tutu_ajudar_test) e imagem | Não conferido |
| TUT-57 | Vila fora da proteção do começo → de vez em quando ele vai até uma casa com gente, faz cocô ao lado da porta e sai de fininho; a mensagem só vem depois. Apontar a casa diz "cocô na porta, menos felizes"; com o mural aberto, carinha triste em cima dele. Chuva em cima lava, ou some em meio dia | Auto OK 29/12 (tutu_coco_test) e imagem | Não conferido; ver a cena em movimento |
| TUT-58 | Tapa nele agachado, saindo de fininho ou logo depois → entende que não pode; uns quatro, e nunca mais. Agachado, ele larga sem fazer | Auto OK 29/12 (tutu_coco_test) | Não conferido |
| TUT-59 | Tutu livre por um dia → uma ou duas vezes ele dorme, no feno do Recanto ou enrolado na grama, por um ou dois minutos; o cartão diz "Tirando uma soneca" e ele acorda se espreguiçando. Chamar, carinho, tapa ou chuva a menos de 14 m acordam na grama. Chuva longe deixa deitar. Trabalhando pra vila, ele não dorme de dia | Auto OK 30/12 (tutu_ajudar_test) | Não conferido |
| TUT-60 | Cocô do Tutu a até 10 m de campos crescendo → até três deles soltam pontos dourados, e a dica diz "adubado pelo Tutu: cresce mais rápido"; o segundo cocô vai pros que estão sem. A chuva leva o solto e o adubo junto; o montinho enterrado fica um dia e a chuva não tira | Não conferido | Auto OK (tutu_coco_test, caso `aduba`) |

## Recanto do Tutu (25/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| REC-01 | Construir na aba Comunidade sem recurso → molde verde, entrada virada pra rua, obra sobe como as outras | Auto OK 25/12 (recanto_test) | Ver de perto ao lado das casas |
| REC-02 | Com um pronto, tentar outro ou copiar → não deixa e diz que já existe | Auto OK 25/12 (recanto_test) | |
| REC-03 | Anoitecer → lampiões acendem aos poucos e o Tutu vai pro feno, enrolado | Auto OK 25/12 (recanto_test); luz vista em imagens da nuvem | Ver se a luz agrada |
| REC-04 | De dia, esperar uns minutos → cochila de vez em quando no feno, 1 a 2 vezes por dia de jogo; não há brinquedo nenhum lá | Auto OK 25/12 (recanto_test) | Ver se o espaço vazio agrada e se é a frequência certa |
| REC-05 | Chamar, dar carinho ou tapa com ele dormindo ou cochilando → levanta na hora | Auto OK 25/12 (recanto_test) | |
| REC-06 | Soltar uma árvore em cima dele no recanto → come | Auto OK 25/12 (recanto_test) | |
| REC-07 | Aldeões passeando → entram, olham pro Tutu e saem, até 3 juntos | Auto OK 25/12 (recanto_test) | |
| REC-08 | Jogar pedra, árvore e aldeão no muro e lá dentro → bate só no que é sólido | Auto OK 25/12 (recanto_test, revisão separada) | Sentir na mão |
| REC-09 | Demolir com ele dormindo → sai, a sobra fica e dá pra construir de novo | Auto OK 25/12 (recanto_test) | |
| REC-10 | Salvar com ele dormindo ou cochilando e abrir → continua na mesma pose | Auto OK 25/12 (recanto_test) | |
| REC-11 | Abrir um save que já tinha o recanto → ele aparece sem os brinquedos, com o Tutu normal | Auto OK 25/12 (recanto_test) | |
| REC-12 | Quando a loja existir: comprar um brinquedo → aparece no recanto e o Tutu brinca só com o que tem | Auto OK 25/12 com os três dados pela suíte (recanto_test) | Só dá pra jogar com a loja |

## Árvore dos Desejos e templo (25/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| ARV-01 | Novo jogo → a árvore no lugar do templo, e o martelo recusa | Auto OK 25/12 (desejos_test) | Ver se ficou bonita de dia e de noite |
| ARV-02 | Uns 5 min sem construir templo → ninguém reza | Auto OK 25/12 (desejos_test) | |
| ARV-03 | Menu, aba Fé → templo por 20 madeiras e 18 pedras; pronto, a vila reza nele e ele brilha de noite | Auto OK 25/12 (desejos_test) | Ver a obra subindo |
| ARV-04 | Tentar um segundo templo → molde vermelho dizendo que já tem um | Auto OK 25/12 (desejos_test) | |
| ARV-05 | Deixar a comida baixar a menos de 5 min (vila pequena) ou a 10% do que cabe nos celeiros; com mais de 100 moradores num celeiro só, a menos de 2 min → um aldeão vai até a árvore e o feixe de trigo aparece; nada de aviso na tela; sai com 10 min guardados, ou 20% do que cabe e 4 min | Auto OK 25/12 (desejos_test) | Ver se dá pra notar e se dá tempo de agir |
| ARV-06 | Ter gente sem casa → aparece a casinha; a casa em obra recebe o primeiro material → a casinha sai e a árvore floresce | Auto OK 25/12 (desejos_test) | |
| ARV-07 | Comida sobrando, campos bastando e todos com casa → aparece o berço se ninguém estiver grávida; alguém engravida → floresce | Auto OK 25/12 (desejos_test) | |
| ARV-08 | Parar a mão em cima de um enfeite → diz o que a vila quer, sem número | Auto OK 25/12 (desejos_test) | |
| ARV-09 | Câmera alta ou longe → medalhas por cima da copa, com a mesma dica | Auto OK 25/12 (desejos_test) | Ver se atrapalham |
| ARV-10 | Ignorar um pedido por 2 ou 3 dias → o enfeite desbota e a copa seca; o alinhamento quase não anda | Auto OK 25/12 (desejos_test) | |
| ARV-11 | Com pedido desbotado, começar a resolver → ele sai da árvore e a copa se recupera; nenhuma dica fala em "cuidando" | Auto OK 25/12 (desejos_test) | |
| ARV-12 | Riscar e cancelar casas sem parar → não segura o tempo ignorado; obra começada e largada segura uns 10 min; várias assim, 20 min ao todo | Auto OK 25/12 (desejos_test) | |
| ARV-14 | Mão passando por cima da árvore → sobe por cima da copa sem atravessar | Auto OK 25/12 (avora_test) | |
| ARV-15 | Ir pro mal numa partida → a árvore da praça escurece aos poucos: em -25% umas folhas ruivas, em -50% tronco escuro e correntes, em -75% espinhos e rachaduras, em -100% eclipse, garras e braseiros acesos de dia. Voltar pro bem desfaz | Auto OK 25/12 (desejos_test), visual na nuvem | FPS no PC do Jean |
| ARV-16 | Árvore do mal com desejos → berço de ferro, trigo queimado e casa de carvão, dá pra reconhecer cada um; medalhas com as cores de sempre | Não conferido | |
| ARV-17 | Ignorar um desejo com a árvore do mal → as folhas desbotam e caem igual; atender → floresce | Não conferido | |
| ARV-18 | Salvar no mal e abrir → a árvore já abre no estágio certo | Auto OK 25/12 (desejos_test) | |
| ARV-19 | Largar a obra por 10 min com gente na praça → o pedido volta, já desbotado como estava; retomar → sai sem outra festa | Auto OK 25/12 (desejos_test) | |
| ARV-20 | Três casas em fila pra muita gente sem casa → uma festa só; se ainda faltar casa no fim, a casinha volta | Auto OK 25/12 (desejos_test) | |
| ARV-21 | Campos e agricultores bastando e pouca comida → a árvore não pede; se a comida zerar, pede e não desbota, mesmo com campo novo crescendo ou em obra | Auto OK 25/12 (desejos_test) | Ver na vila grande se o pedido ainda incomoda |
| ARV-22 | Salvar com a obra andando e abrir → o pedido continua fora da árvore, sem festa | Auto OK 25/12 (desejos_test) | |
| ARV-23 | Jogo novo → a árvore no meio-termo: umas folhas amarelas e ruivas, sem flores, medalhão metade sol, metade lua, à vista | Auto OK 26/12 (desejos_test), visual na nuvem | |
| ARV-24 | Ir pro bem numa partida → em +25% as primeiras flores grandes, em +50% pontas douradas, em +75% veios de luz e braseiros acesos de dia, em +100% copa florida, sol com raios e vaga-lumes. Voltar desfaz | Auto OK 25/12 (desejos_test), visual na nuvem | FPS no PC do Jean |
| ARV-25 | Árvore do bem: atender um desejo → a copa doura e chove pétala; ignorar → as flores caem e a luz apaga | Auto OK 25/12 (desejos_test), visual na nuvem | |
| ARV-26 | Do bem pro mal → passa pelo meio-termo, e as flores do mal já nascem em cobre | Auto OK 25/12 (desejos_test), visual na nuvem | |
| ARV-27 | Árvore do mal: atender um desejo → a copa acende em brasa e sobem fagulhas; ignorar → fica cinza e sem flores. Dá pra distinguir em cada estágio, de dia e de noite | Auto OK 25/12 (desejos_test), visual na nuvem | |
| ARV-28 | Medalhão da árvore indo pro bem ou pro mal → o sol (ou a lua) vai tomando o disco aos poucos e só fica inteiro em 100%. Em +75% ainda sobra lua embaixo à direita, em -75% ainda sobra sol à esquerda | Auto OK 26/12 (desejos_test), visual na nuvem | |
| ARV-29 | Ícone de um desejo, de cima, de lado e com a câmera baixa, com céu, mar, casa, árvore ou gente atrás → a dica abre sempre que a ponta do cursor está nele, a mão sai da frente, e o clique ali só arrasta o mapa | Auto OK 28/12 (desejos_test, 282 vistas) | Relato do Jean de 28/12 |
| ARV-30 | Afastar e aproximar o zoom olhando a Árvore dos Desejos, parando em vários pontos → a copa nunca some | Auto OK 31/12 (desejos_test, caso copa) | |

## Praça redonda (partida nova, 26/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| PRA-01 | Novo jogo → praça redonda de pedras, a árvore no meio com as raízes no chão, seis braseiros e nenhuma rua | Auto OK 26/12 (praca_test), visual na nuvem | |
| PRA-02 | Puxar estradas da beira pra vários lados, também de lado, quase raspando → encosta sem buraco e as pedrinhas da beira somem embaixo dela | Auto OK 26/12 (praca_test), visual na nuvem | |
| PRA-03 | Olhar a praça de perto e com o zoom todo afastado, girando a câmera → as pedras não piscam | Não conferido | Só no PC |
| PRA-04 | Noite → os braseiros acendem e clareiam as pedras em volta | Visual na nuvem 26/12 | |
| PRA-05 | Vila cheia → gente passeia em volta da árvore sem entrar nas raízes nem ficar presa; quem não tem casa senta na praça | Auto OK 26/12 (praca_test, caso `dia`) | |
| PRA-07 | Salvar uma partida nova e abrir → a mesma praça redonda, com as estradas ligadas nela | Auto OK 26/12 (praca_test) | |
| PRA-08 | Novo jogo → nada construído, 8 pilhas ao lado da praça e 16 moradores sem casa | Auto OK 27/12 (comeco_test) | Ver se as pilhas estão bonitas |
| PRA-09 | Gastar toda a madeira antes do armazém → os lenhadores deixam pilhas perto da praça e a obra anda | Auto OK 27/12 (comeco_test) | Igual com pedra e pedreiro |
| PRA-10 | Colher antes do celeiro → pilhas de trigo do lado do campo, e a vila come delas | Auto OK 27/12 (comeco_test) | |
| PRA-11 | Celeiro pronto → os agricultores levam as pilhas pra dentro | Auto OK 27/12 (comeco_test) | |
| PRA-12 | Poço e Mural na aba Comunidade → de graça, um de cada; clicar no mural abre o painel | Auto OK 27/12 (comeco_test) | Ver o tamanho dos dois perto das casas |
| PRA-13 | Primeira noite com umas 7 casas → todo mundo dorme em casa, sem fome | Auto OK 27/12 (comeco_test, caso `noite`) | |
| PRA-14 | Primeiro dia → a árvore não pede nada; depois dele, volta a pedir | Auto OK 27/12 (comeco_test) | |
| PRA-15 | Salvar e abrir antes e depois do primeiro armazém e do primeiro celeiro → tudo igual | Auto OK 27/12 (comeco_test) | |
| PRA-16 | Demolir o único celeiro cheio → a comida fica em pilhas no chão | Auto OK 27/12 (comeco_test) | |
| PRA-17 | Começo sem templo → a fé junta sozinha até 80 e dá pra fazer a primeira chuva cedo | Auto OK 27/12 (comeco_test, caso `fe`) | |
| PRA-18 | Novo jogo → semente na mão, auréola verde no meio da ilha e os 16 sentados em volta, com o Tutu cochilando | Auto OK 27/12 (semente_test), visual na nuvem | Ver se a semente aparece bem na mão |
| PRA-19 | Passear com a prévia → verde dentro da auréola; saindo dela, vermelha com o motivo, e o clique não planta | Auto OK 27/12 (semente_test) | |
| PRA-20 | Esperar uns minutos sem plantar → não escurece, a comida não cai e ninguém se mexe | Auto OK 27/12 (semente_test) | |
| PRA-21 | Arrastar, girar, dar zoom e abrir o menu com a semente → a câmera obedece e ela não cai | Auto OK 27/12 (semente_test) | Ver se um arrasto curto não planta sem querer |
| PRA-22 | Plantar encostado na beira da auréola → árvore, praça e as 8 pilhas ali, e todo mundo vem a pé | Auto OK 27/12 (semente_test) | Ver a árvore subindo |
| PRA-23 | Fechar antes de plantar → abre de novo na semente; plantar, fechar e continuar → a vila no lugar escolhido | Auto OK 27/12 (semente_test) | |
| PRA-24 | Gente sem casa de noite na praça → sentada no chão, não no ar | Visual na nuvem 27/12 | |
| PRA-25 | Partida nova, plantar → a semente cai, a árvore cresce, o calçamento surge, as pilhas aparecem e todos se levantam, em uns 6 s | Auto OK 27/12 (semente_test) | Ver se é bonito e se não engasga |
| PRA-26 | Clicar no meio da cena → pula pro fim, sem pegar nada nem puxar o mapa | Auto OK 27/12 (semente_test) | |
| PRA-27 | Durante a cena: girar, zoom, Esc, trocar de janela → a câmera obedece, o menu pausa e ela continua de onde parou | Auto OK 27/12 (semente_test) | |
| PRA-28 | Fechar o jogo no meio da cena e continuar → a vila já de pé, sem repetir | Auto OK 27/12 (semente_test) | |
| PRA-29 | Alinhamento em zero, bom e mau → faixas ouro e turquesa saindo das raízes, ouro aceso, pedra negra com brasa; as ruas de pedra na mesma cor da praça | Não conferido | Imagens da nuvem OK 31/12 |
| PRA-30 | Praça de noite, nos três lados → braseiros iluminam as pedras e o mosaico não estoura | Visual na nuvem 27/12 | |
| PRA-31 | Afastar o zoom todo e girar → praça e estrada não piscam | Medido na nuvem 27/12 | Ver na tela |
| PRA-32 | Partida nova, assim que a praça termina de nascer, passar a mão vazia perto da beira → as pedras dali acendem em dourado; arrastar pra fora solta uma estrada de ladrilho | Auto OK 27/12 (semente_test, caso `puxar`), visual na nuvem | Ver se a luz chama atenção sem incomodar |
| PRA-33 | Arrastar o mapa clicando no meio da praça, na copa da árvore e na grama a mais de 1,5 m da beira → o mapa anda e nada acende; na faixa da beira, aldeão, Tutu, pilha e casa vêm antes da estrada | Auto OK 27/12 (semente_test; casa só na conta) | Ver se puxa estrada sem querer |
| PRA-34 | Construir → Estrada, clicar no meio da praça e levar a mão pra fora → a estrada começa onde a mão sai da praça | Auto OK 27/12 (semente_test) | |
| PRA-35 | Partida nova, semente na mão: girar a câmera (Q e E ou botão direito) → a marca da praça gira junto, e plantando de qualquer lado, sem girar também, a árvore nasce reta pra câmera, com o medalhão de frente pra você e as pilhas na frente. Depois de plantar, girar a câmera não mexe em nada; a vista 1 olha bem de frente, com a praça no meio da tela | Auto OK 29/12 (semente_test); imagem da nuvem OK; jogando, não conferido | Pedido do Jean de 28/12, acertado em 29/12 |
| PRA-36 | Partida nova, com a semente na mão → três botões embaixo do recado, Círculo já aceso; clicar em Cruz ou Livre troca a prévia no chão e não planta; a dica de cada um diz o que vem de graça. Clicar no chão planta com o escolhido, sem confirmar. Outra ilha volta pro Círculo | Não conferido | Auto OK (desenho_das_ruas_test, casos `botoes` e `previa`) |
| PRA-37 | Partida nova, plantar a árvore → o canto passa a dizer "Pra fazer estrada, arraste da beira da praça"; some ao confirmar a primeira estrada ou no fim do primeiro dia | Não conferido | Auto OK (semente_test) |
| PRA-38 | Demolir uma das ruas do começo: inteira, só o meio, com outra rua emendada nela e depois de salvar e abrir → nunca cai pedra dela; a emendada devolve só a pedra que já tinha chegado e não foi assentada | Não conferido | Auto OK (semente_test, caso `rua_de_graca`) |
| PRA-39 | Plantar com cada desenho → Círculo: quatro saídas que param num anel de ladrilho; Cruz: quatro saídas até a borda da área; Livre: só a praça. As ruas saem do chão no fim da cena, no lugar que a prévia mostrava, retas com a praça, sem árvore nem pedra em cima | Não conferido | Auto OK (desenho_das_ruas_test, casos `desenhos`, `cortes` e `fontes`; semente_test, caso `ruas`). Na ilha 1 o chão da região é manso e nada é cortado: o corte na água e na ladeira só dá pra ver em ilha nova |
| PRA-40 | No Círculo, pôr uma fileira de casas do lado de fora do anel, um armazém e o templo → todos cabem encostados nele, com a porta pra rua, mesmo antes de a área crescer | Não conferido | Auto OK (desenho_das_ruas_test, caso `em_volta`). O anel ficou a 27 m: a 29 o templo não cabia |
| PRA-41 | Na Cruz ou no Livre, puxar ruas → o recado mostra quanto resta de graça; enquanto resta, não gasta pedra; a que passa do fim cobra só o que passou; acabou, volta o recado de sempre. Salvar e abrir mantém o que resta | Não conferido | Auto OK (desenho_das_ruas_test, casos `de_graca`, `obra` e `save`) |
| PRA-42 | Demolir rua puxada de graça, inteira e cortada, e outra metade de graça e metade paga → a de graça nunca devolve pedra nem metro; a outra devolve só a pedra paga que ainda não foi assentada | Não conferido | Auto OK (desenho_das_ruas_test, caso `demolir`) |

## Limpeza de bugs (27/12)

Cada um foi reproduzido antes de corrigir.

| ID | Teste | Status | Obs |
|---|---|---|---|
| LIM-01 | Puxar estrada passando por baixo do Tutu parado → fica verde e constrói; ele sai andando | Auto OK 27/12 (limpeza_test) | |
| LIM-02 | Câmera baixa, uma rua pronta atrás da copa da Árvore dos Desejos → clicar e arrastar na copa puxa o mapa, não a estrada | Auto OK 27/12 (semente_test) | |
| LIM-03 | Demolir um pedaço do meio de uma estrada em obra → o que estava pronto continua pronto dos dois lados, e não volta mais pedra do que entrou | Auto OK 27/12 (limpeza_test) | |
| LIM-04 | Mouse por dentro de uma quina fechada da rua, com a casa na mão → o molde não pula longe; perto da fileira gruda como sempre | Auto OK 27/12 (limpeza_test) | |
| LIM-05 | Demolir uma rua com o Tutu em cima, do lado do templo, e ele sair → ninguém passa por dentro do templo; demolindo o templo também, não sobra parede invisível | Auto OK 27/12 (limpeza_test) | |
| LIM-06 | Guardar a comida do começo, demolir o único celeiro, fazer outro e deixar levarem → o marco da primeira colheita não paga; só paga com trigo colhido | Auto OK 27/12 (limpeza_test) | |
| LIM-07 | Todos os casais com filho, uma casa vazia e uma criança na praça → um dos pais muda pra casa vazia com ela; ninguém fica trocando de casa toda hora | Auto OK 27/12 (limpeza_test) | |
| LIM-08 | Vila cheia, crianças sem adulto numa casa e outra na rua → nenhuma casa passa das camas dela | Auto OK 27/12 (limpeza_test) | |
| LIM-09 | Celeiros cheios e um idoso com trigo em casa → abriu espaço, ele leva; se morrer antes, o trigo fica no chão e alguém guarda | Auto OK 27/12 (limpeza_test) | |
| LIM-10 | Pôr uma construção no caminho de quem vem em linha reta → ele para e dá a volta, não atravessa a obra | Auto OK 27/12 (limpeza_test) | |
| LIM-11 | Soltar alguém em cima de dois aldeões alinhados com a câmera → vale o da frente | Auto OK 27/12 (limpeza_test) | |
| LIM-12 | Aplainar o chão embaixo de alguém caído → ele desce junto, sem flutuar | Auto OK 27/12 (limpeza_test) | |
| LIM-13 | Primeira vez que o mouse passa no painel da cidade → o detalhe já abre no lugar | Auto OK 27/12 (limpeza_test) | |
| BUG-01 | Construir bem na frente do portão da creche ou da boca da Pedreira, reto e torto → crianças e mineiros entram e saem pelo vão, sem cortar a quina do vizinho | Auto OK 02/01 (quina_test) | |
| BUG-02 | Largar uma árvore deitada bem na frente do portão da creche → as crianças entram, e de noite voltam pra casa, sem esperar tirarem o tronco | Auto OK 02/01 (tronco_no_portao_test) | |
| BUG-03 | Demolir um armazém cheio (melhor o de nível 2) colado em casas → nenhuma pilha cai dentro de uma casa, e o material todo fica no chão | Auto OK 02/01 (bugs_test) | |
| BUG-04 | Marcar uma estrada de 31 m, esperar entregarem as pedras e tirar 5 m de um pedaço → volta ao chão ou fica na obra toda pedra que não foi usada | Auto OK 02/01 (bugs_test) | |
| BUG-05 | Erguer uma casa nova com gente morando apertada → quem muda sai pela porta da casa antiga e vai andando pra nova, sem ficar parado na porta | Auto OK 02/01 (bugs_test) | |
| BUG-06 | Casal formado por dois viúvos, cada um numa casa só com os filhos → a família de um vai inteira pra casa do outro, se couber; nenhuma criança fica sozinha | Auto OK 02/01 (bugs_test) | |
| BUG-07 | Com uma árvore na mão tapando o Tutu na tela, apertar C ou T → avisa que ele está fora da vista, em vez de ensinar | Auto OK 02/01 (bugs_test) | |
| BUG-08 | Arrastar o mapa por cima do cartão do Tutu com dois botões apertados e soltar um → o mapa continua seguindo o outro | Auto OK 02/01 (bugs_test) | |
| BUG-09 | Com material na mão, soltar na diagonal de uma obra, a uns 2,5 m da quina → cai no chão; a menos de 2 m, entra na obra | Auto OK 02/01 (bugs_test) | |
| BUG-10 | Automático ligado e sem criar gente por pouca comida; salvar e abrir → continua sem criar até a comida passar do ponto de voltar | Auto OK 02/01 (bugs_test) | |
| BUG-11 | Cercar um campo de construções e tirar uma depois → em uns 10 s ele volta a contar na comida, sem esperar o trigo dourar; salvar e abrir com ele cercado não conta | Auto OK 02/01 (bugs_test) | |
| BUG-12 | Mulher levando pedra ou madeira na frente do corpo engravida no caminho → passa a carga pro ombro ou pras costas | Auto OK 02/01 (bugs_test) | |
| BUG-13 | Comer toda a comida do começo, colher sem celeiro e então construir o primeiro → os agricultores levam o trigo e não aparece crise de fome; sem trigo nenhum, ela aparece na hora | Auto OK 02/01 (bugs_test) | |
| BUG-14 | Quarteirão de casas coladas, alguém exausto de dia e sem vão até a porta → dorme ali mesmo, sem atravessar a casa do vizinho | Auto OK 02/01 (bugs_test) | |
| BUG-15 | Soltar uma pedra bem do alto em cima de uma obra recém-começada ou do Tutu → ela cai até ele ou até a fundação e rola pro lado, sem ficar parada no ar | Auto OK 02/01 (bugs_test) | |
| BUG-16 | Martelo bem no centro de um cruzamento em T → fica vermelho um lado da rua, não os dois | Auto OK 02/01 (bugs_test) | |
| BUG-17 | Vila com mais de 60 pessoas: dois conversando longe da câmera e um deles morre → o outro para de falar sozinho e segue a vida, sem erro no log | Auto OK 02/01 (revisao_test) | |
| BUG-18 | Vila com mais de 60 pessoas: o que está aceso debaixo do mouse some (pilha levada, árvore cortada) → nenhum tranco em quem está longe, sem erro no log | Auto OK 02/01 (revisao_test) | |
| BUG-19 | Demolir o começo de uma rua com duas transversais, salvar e abrir → as ruas ficam com o mesmo desenho | Auto OK 02/01 (revisao_test) | |
| BUG-20 | Celeiro vazio, comida no chão e o Tutu levando uma carga dela: a vila come parte do que ele leva → ele segue com o que sobrou e guarda só isso | Auto OK 02/01 (revisao_test) | |

## Cursor do mouse (27/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| CUR-01 | No mundo, com a mão no chão, arrastando o mapa, segurando algo e construindo → só a mão aparece, sem setinha | Auto OK 27/12 (ponteiro_test) | Conferir se a mão acompanha bem no notebook |
| CUR-02 | Tela de título, menu, Livro, botões de baixo (Construir, Demolir, Chuva, Fogo, Cura, Gravidade), painel da cidade e dicas → mãozinha dourada no lugar da setinha; a ponta do dedo é onde clica | Auto OK 27/12 (ponteiro_test) | Conferir o tamanho e se combina com o jogo |
| CUR-03 | Mouse no céu ou no mar longe → a mão some e a mãozinha dourada aparece | Auto OK 27/12 (ponteiro_test) | |
| CUR-04 | Câmera baixa, mouse na parede de uma casa ou no Tutu → a mão fica na frente, sem a mãozinha dourada junto | Não conferido | Mudou 30/12: antes a mão ficava atrás. Auto OK (ponteiro_test) |
| CUR-05 | Alt-tab, sair da janela e voltar, começo da ilha com a semente → sempre tem mão ou cursor na tela | Não conferido | Foco e janela: Auto OK (ponteiro_test) |
| CUR-06 | Opções → Jogo → "Mostrar a setinha do mouse" → a setinha do sistema volta e fica sempre; desligar → volta ao normal; continua valendo ao reabrir | Auto OK 27/12 (ponteiro_test) | |
| CUR-07 | Passar a mão por cima da árvore da praça, de árvore, casa, armazém, obra, pedra e Tutu, de cima e de lado → só a mão, sem a mãozinha dourada junto e sem piscar | Auto OK 28/12 (ponteiro_test) | Se a mão sair pela borda da tela ou ficar atrás das caixas do alto, a mãozinha volta |
| CUR-08 | Mouse em cima do ícone de um desejo na Árvore, de cima e de lado → a mãozinha dourada aparece ali; saiu do ícone, só a mão | Auto OK 28/12 (ponteiro_test) | Junto com ARV-29 |

## Mata, mudas e frutas (27/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| MAT-01 | Partida nova → pinheiros, comuns, grandes e 7 frutíferas, nenhuma com fruta na copa, nem depois de uns dias | Auto OK 30/12 (mata_test) | Frutas desligadas em 29/12 |
| MAT-02 | Fazer chover na grama e acelerar → a muda cresce aos poucos e fica adulta em 10 min | Auto OK 27/12 (mata_test) | Conferir se o crescimento não dá saltos |
| MAT-03 | Fazer chover em cima de uma muda → cresce depressa, sem ficar adulta na hora | Auto OK 27/12 (mata_test) | |
| MAT-04 | Deixar umas adultas e esperar uns dias → nascem mudas perto delas, longe das casas, campos e ruas | Auto OK 27/12 (mata_test) | |
| MAT-05 | Mata cheia (80) → a chuva não faz mais mudas | Auto OK 27/12 (mata_test) | |
| MAT-06 | Soltar uma árvore adulta no armazém → entra toda a madeira dela; o que não cabe vira pilha do lado | Auto OK 27/12 (mata_test) | |
| MAT-07 | O mesmo com uma pedra | Auto OK 27/12 (mata_test) | |
| MAT-08 | Tutu leva uma árvore → entrega ela inteira e fica uns minutos sem buscar outra | Auto OK 27/12 (mata_test) | Conferir se ele não parece parado demais |
| MAT-09 | Lenhadores cortando → muda nunca cortam; frutífera vai junto com as outras | Auto OK 30/12 (mata_test) | |
| MAT-11 | Clicar numa frutífera → o primeiro clique já pega a árvore, e parar a mão nela não mostra dica | Auto OK 30/12 (mata_test) | |
| MAT-14 | Abrir um save de antes, com frutas nas árvores e cesto no chão ou nas costas → as frutas somem das copas e a comida dos cestos vai pro celeiro | Auto OK 30/12 (mata_test) | |
| MAT-15 | Soltar trigo em cima de um cesto de frutas do lado de um prédio e guardar → vira uma pilha de trigo e paga a primeira colheita | Auto OK 27/12 (mata_test) | |
| MAT-16 | Deixar uma árvore só de um tipo, cercada → a mata continua rebrotando com as outras; nada nasce a menos de 8 m da praça | Auto OK 27/12 (mata_test) | |
| MAT-17 | Partida nova → árvores e pedras no visual florestal, combinando com as casas e a árvore da praça; sem folha piscando ao mexer a câmera | Não conferido | Imagens da nuvem OK 30/12 |
| MAT-18 | Afastar e aproximar a câmera devagar com mata na tela → a troca pra versão de longe (uns 100 m) não se nota | Não conferido | Imagens da nuvem OK 30/12 |
| MAT-19 | Pegar, arremessar e queimar cada tipo de árvore e a pedra; Tutu levando uma → mão no tronco, tomba e queima como antes; o oco embaixo do tronco fica escuro | Não conferido | Auto OK 30/12 (mata_test, pedra_test, mao_no_mouse_test) |
| MAT-20 | FPS com a mata inteira na tela, antes e depois do pull → não cai | Não conferido | Na nuvem: 1 a 4% menos triângulos, desenhos iguais; falta a placa de vídeo |

## Lenha e replantio (28/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| LEN-01 | Partida nova → na primeira noite ninguém gasta lenha; do segundo dia em diante, ao entardecer, saem 2 madeiras do armazém por casa com gente | Auto OK 28/12 (lareira_test) | Sentir se pesa no começo |
| LEN-02 | Armazém com pouca madeira → sobram pelo menos 12 pra obra, e as casas no frio mudam de uma noite pra outra | Auto OK 28/12 (lareira_test) | |
| LEN-03 | De noite, casa no frio → janela apagada com gente dentro, e a dica diz que está sem lenha; a casa vazia não diz | Auto OK 28/12 (lareira_test) | Ver se dá pra bater o olho e entender |
| LEN-04 | A lenha volta → as janelas dessas casas acendem devagar no anoitecer | Auto OK 28/12 (lareira_test) | Ver se fica bonito |
| LEN-05 | Mural → "Casas no frio" só aparece quando há alguma, com explicação | Auto OK 28/12 (lareira_test) | |
| LEN-06 | Dica do armazém → uma linha com o que falta pras obras e outra com a lenha da noite | Auto OK 28/12 (lareira_test) | |
| LEN-07 | Lenhador derruba uma árvore → se abaixa e planta outra igual ali | Auto OK 28/12 (lareira_test) | Ver o gesto de perto |
| LEN-08 | Vila sem mineiro e com pedra solta → um livre por vez vai buscar, não a vila toda | Auto OK 28/12 (lareira_test) | |
| LEN-09 | Salvar no meio da noite com casas no frio e abrir → as mesmas continuam no frio, sem gastar de novo | Auto OK 28/12 (lareira_test) | |

## Pedreira nível 2 (28/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| PED2-01 | Aprender no Livro (15 de Essência) → com o cinzel ela brilha, e a linha diz 8 mineiros e 3 blocos por viagem, por 30 madeiras e 12 pedras | Auto OK 28/12 (pedreira_2_test) | |
| PED2-02 | Durante a obra → os quatro seguem cortando; pronta, saem e voltam pros lugares novos | Auto OK 28/12 (pedreira_2_test) | Ver a troca em movimento |
| PED2-03 | Oito mineiros → quatro no fundo e dois de cada lado, cada um de frente pro corte dele, com pó e lascas no lugar certo | Auto OK 28/12 (pedreira_2_test); imagem da nuvem OK | |
| PED2-04 | Deixar um dia inteiro → entram e saem pela mesma boca sem travar nem atravessar pedra, com três blocos nas costas; o dia rende uns 70 | Auto OK 28/12 (pedreira_2_test, quatro giros) | Ver o vai e vem de perto |
| PED2-05 | Bloco pronto → a roda gira, a corda encurta e a carga sobe | Auto OK 28/12 (modelos_test) | Ver em movimento |
| PED2-06 | De noite → os dois lampiões da entrada acendem | Auto OK 28/12 (pedreira_2_test); imagem da nuvem OK | |
| PED2-07 | Armazém com lugar pra um bloco → vai um mineiro buscar um; enchendo com alguém cortando, ele sai com o que cabe; sem sobra no chão | Auto OK 28/12 (pedreira_2_test) | |
| PED2-08 | Anoitecer e salvar no meio do segundo bloco → entrega o que tem; ao abrir, cada um no lugar, com um bloco nas costas e o outro pela metade | Auto OK 28/12 (pedreira_2_test) | |
| PED2-09 | Demolir no meio da obra e depois de pronta → volta metade da Pedreira e da melhoria, e solta todo mundo | Auto OK 28/12 (pedreira_2_test) | |
| PED2-10 | Ao lado das vizinhas, de dia e de noite → parece do mesmo jogo | Imagens da nuvem OK 28/12 | Conferir na tela |

## Milagres

| ID | Teste | Status | Obs |
|---|---|---|---|
| MIL-01 | (76) Chuva em terreno inclinado, de perto → gotas e respingos no chão certo, sem flutuar nem sumir no morro | OK 21/12 | |
| MIL-02 | Chuva em área livre → nascem até 2 mudas, nunca árvore pronta | Auto OK 27/12 (mata_test) | Eram 4 ou 5 árvores |
| MIL-03 | (78) Chuva na grama perto de estrada e praça → grama e flores aos poucos, nunca em estrada, praça, plantação ou perto de construção; estrada por cima apaga as flores; onde um prédio foi demolido a chuva faz a grama voltar | Auto OK 23/12 (avora_test, paisagem_test) | Refeito na rodada 2 da varredura: conferir jogando |
| MIL-04 | (79) Salvar chovendo e carregar → chuva continua sem flores a mais, Esc funciona | Auto OK 21/12 (salvar_test) | |
| MIL-05 | (80) Fogo com fé suficiente, de perto → chamas arredondadas, fumaça e rastro; Esc apaga sem gastar fé | OK 21/12 | |
| MIL-06 | (81) Arremessar a bola → clarão na mão, rastro e fumaça, explosão com clarão maior; no mar também; ver se pesa | OK 21/12 | |
| MIL-07 | (82) Com 40+ de fé, segurar a bola, Alt+Tab e voltar → fé igual; ao lançar desconta 40 uma vez | OK 21/12 | |
| MIL-08 | Com 60 de fé ou mais, escolher Cura → a mão baixa a palma com um broto de luz na ponta dos dedos e a roda no chão mostra 8 m; Esc não gasta. Com menos de 60 o botão apaga e diz quanto falta | Auto OK 2/1 (cura_test) e imagem da nuvem | Ver se o broto aparece bem com a câmera baixa |
| MIL-09 | Soltar a Cura em gente ferida → a luz desce, a névoa se abre em 1 s, fica 10 s parada no lugar e some; custa 60 uma vez. Quem está dentro ganha metade da vida | Auto OK 2/1 (cura_test) | Sentir se 60 de fé e 8 m estão na medida |
| MIL-10 | Mirar a Cura longe da cidade → cai no fim da folga da área, como a chuva | Auto OK 2/1 (cura_test) | |
| MIL-11 | Estrela entre folhas em cima de quem está melhorando, e ao lado da barra quando ela aparece → some ao sair, ao encher a vida, no fim da névoa e em quem está em chamas | Auto OK 2/1 (cura_test) e imagem da nuvem | |
| MIL-12 | Duas Curas no mesmo lugar → cura no mesmo ritmo de uma; a segunda só continua depois da primeira | Auto OK 2/1 (cura_test) | |
| MIL-13 | Cura em ladeira e em cima da praça → a névoa acompanha o chão, abaixo da cintura do aldeão | Auto OK 2/1 (cura_test) | Ver em ladeira e no meio das casas |
| MIL-14 | Cura com a barra no meio, no bem e no mal → verde-água, verde com dourado e roxo com turquesa | Auto OK 2/1 (cura_test) e imagem da nuvem | |
| MIL-15 | Tutu zerado, deitado no Recanto ou ao pé da Árvore → a névoa enche metade da barra dele, e com 100% ele levanta e volta à vida normal | Auto OK 2/1 (cura_test) | |
| MIL-16 | Curar alguém ferido → a barra anda pro bem como na chuva que ajuda; com todo mundo inteiro, não anda | Auto OK 2/1 (cura_test) | |
| MIL-17 | Salvar com a névoa no meio e abrir → continua no lugar, na mesma fase e só pelo tempo que faltava | Auto OK 2/1 (cura_test) | |
| MIL-18 | Com 100 de fé, escolher Gravidade e segurar o botão perto de pilhas → elas sobem e giram em volta da esfera na mão; os 100 saem quando a primeira sobe. Sem nada em volta, não custa e ela continua escolhida | Auto OK 2/1 (gravidade_test) e imagem da nuvem | Sentir se 9 m, 8 s e 20 de material estão na medida |
| MIL-19 | Muita coisa em volta → param em 20 de material, o ramo de luz fecha no alto e a última pilha divide; pedra solta só sobe se couber inteira | Auto OK 2/1 (gravidade_test) |  |
| MIL-20 | Segurar em cima de gente → no máximo 4, nunca criança, grávida nem Tutu; soltas paradas, descem de pé e sem se machucar | Auto OK 2/1 (gravidade_test) e imagem da nuvem |  |
| MIL-21 | Gente e pilha juntas → só sobe o tipo que estava mais perto do centro, e passar por cima do outro não mistura | Auto OK 2/1 (gravidade_test) |  |
| MIL-22 | Segurar até o fim → nos últimos 2 s a casca se abre em folhas e some, sem o ramo encolher, e tudo desce devagar embaixo dela | Auto OK 2/1 (gravidade_test) |  |
| MIL-23 | Soltar com a mão rápida → voa até uns 28 m; gente cai, se machuca e pesa pro mal como no arremesso de sempre | Auto OK 2/1 (gravidade_test) | Sentir a força do gesto |
| MIL-24 | Mão parada 3 s em cima de um tronco → a árvore acende, solta poeira e vira madeira na esfera; a barra anda 5 centésimos pro mal e ali não nasce muda por 1 dia | Auto OK 2/1 (gravidade_test) | Ver se dá pra mirar o tronco sem sofrer |
| MIL-25 | Soltar parado em cima do armazém e de uma obra → entra no estoque ou na obra, e a sobra fica do lado. Gente em cima de uma árvore, campo ou obra → ganha o ofício | Auto OK 2/1 (gravidade_test) |  |
| MIL-26 | Esc, chacoalhar, Alt+Tab, pausa ou outro botão com a esfera cheia → tudo desce, nada voa | Auto OK 2/1 (gravidade_test) | Conferir o chacoalhão no notebook |
| MIL-27 | Salvar com a esfera cheia e com as coisas descendo, e abrir → tudo no chão, nem a mais nem a menos; o que descia em cima de uma casa volta pra onde saiu, e não fica preso dentro dela | Auto OK 2/1 (gravidade_test e revisao_test) |  |
| MIL-28 | Gravidade com o mouse bem além da borda da cidade → o centro e a roda param no fim da folga de 5 m, e tudo dentro da roda sobe, também do lado de fora: madeira, pedra, gente e tronco. Solto parado, no Esc ou no fim do tempo, pousa onde a mão alcança; jogado pra fora, voa; a mão vazia não pega além da folga | Auto OK 2/1 (gravidade_test) | Sentir se dá pra buscar a tora de fora |
| MIL-29 | Gravidade em cima do pátio da Pedreira e da creche → sobem só os adultos; soltos parados, voltam ao serviço. Quem cuidava larga o posto | Auto OK 2/1 (vida_no_patio_test) | |
| MIL-30 | Escolher Gravidade e passar o mouse em grama, ladeira e praça → a roda de 9 m, quatro arcos com folha, fica deitada no chão sem sumir nem flutuar; some fora da ilha | Auto OK 2/1 (gravidade_test) e imagem da nuvem | Conferir mexendo o mouse depressa |
| MIL-31 | Erguer coisas uma a uma → o ramo cresce embaixo pelos dois lados, um fio fino liga o chão a quem sobe (no máximo dois) e some quando entra em órbita; em cima de um tronco, dois fios abraçam a base | Auto OK 2/1 (gravidade_test) e imagem da nuvem | Ver em movimento se o fio aparece o bastante |
| MIL-32 | Gravidade com a barra no meio, no bem e no mal, de dia e de noite → lilás, azul e roxo; de noite uma luz curta atrás do pé do que gira | Auto OK 2/1 (gravidade_test) e imagem da nuvem | Medir o FPS |
| MIL-33 | Chuva, Fogo, Cura e Gravidade → cada botão com o seu ícone, nome e custo legíveis em 1280x720 | Auto OK 2/1 (gravidade_test) e imagem da nuvem |  |
| MIL-34 | Soltar com a Gravidade uma pedra em cima de obra que não quer pedra → ela cai do lado, do mesmo tamanho | Auto OK 2/1 (revisao_test) | |
| MIL-35 | Gravidade com trigo ou cesto de comida em volta, até bem no centro → o trigo fica no chão, não custa, não decide se sobe recurso ou gente e não atrapalha o resto; o aviso diz "madeira, pedra, árvore ou gente" | Auto OK 2/1 (gravidade_test) | Ver se o aviso está claro |

## Vida, dano e cura (2/1)

| ID | Teste | Status | Obs |
|---|---|---|---|
| VIT-01 | Bola de fogo em cheio num adulto inteiro → sai correndo em chamas, a barra aparece em cima da cabeça e desce até uns 20%; ele não morre | Auto OK 2/1 (vida_test) | Sentir se machuca na medida |
| VIT-02 | Outra bola em cheio no mesmo → morre na hora, cai e some; o que levava fica no chão | Auto OK 2/1 (vida_test) | |
| VIT-03 | Uma bola em cheio em criança e em idoso inteiros → sobra um fiozinho vermelho; a segunda mata | Auto OK 2/1 (vida_test) | Com a vida a 99% a primeira já mata: dúvida com o Jean |
| VIT-04 | Chuva, poço ou água em quem está em chamas → apaga e a barra para de descer | Auto OK 2/1 (vida_test) | |
| VIT-05 | Pedrada fraca e forte, e arremessar alguém devagar e com força → quanto mais forte, mais a barra desce; soltar baixinho não machuca | Auto OK 2/1 (vida_test) | Soltar de mais de 1,3 m derruba e tira uns 5 |
| VIT-06 | Deixar alguém no vermelho → manca, curvado, com a mão na barriga, mais devagar, e segue no mesmo serviço | Auto OK 2/1 (vida_test) e imagem da nuvem | Ver o andar em movimento |
| VIT-07 | Passar a noite → quem dorme em casa amanhece bem melhor; de dia, trabalhando, ninguém melhora | Auto OK 2/1 (vida_test) | |
| VIT-08 | Barra: 4 s depois do dano, com a mão em cima e sempre no vermelho; verde, âmbar (abaixo de 70%) e vermelha (abaixo de 40%); aldeão azul, Tutu dourada; no lugar certo de perto e de longe | Auto OK 2/1 (vida_test) e imagem da nuvem | Conferir com a câmera longe e muita gente ferida |
| VIT-09 | Fogo e pedra no Tutu → a barra dele desce (são uns 10 acertos de fogo em cheio pra zerar), pega fogo e a chuva apaga | Auto OK 2/1 (vida_test) e imagem da nuvem | |
| VIT-10 | Zerar o Tutu com o Recanto pronto → larga tudo, anda até lá e deita; o cartão diz "Se recuperando"; não vem quando chamam; levanta com a barra cheia, uns 3 min depois | Auto OK 2/1 (vida_test) | Ver a cena |
| VIT-11 | O mesmo sem Recanto → deita ao pé da Árvore dos Desejos | Auto OK 2/1 (vida_test) | Ver a cena |
| VIT-12 | Tutu jogando gente e fogo → machuca, ninguém morre | Auto OK 2/1 (vida_test) | |
| VIT-13 | Salvar com alguém em chamas, alguém mancando e o Tutu se recuperando → abre igual, e cada um continua de onde estava | Auto OK 2/1 (vida_test) | |
| VIT-14 | Matar lenhador, construtor e carregador no meio do serviço → outro assume; nenhuma pilha, árvore ou obra fica presa | Auto OK 2/1 (vida_test) | |
| VIT-15 | Ferir mineiros e quem cuida da creche com um prédio colado na frente do portão → entram e saem mancando pelo vão; morrendo lá dentro, outro assume a vaga | Auto OK 2/1 (vida_no_patio_test) | |

## Fé (27/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| FE-01 | Partida nova sem mexer → primeiro milagre em uns 2,5 min, e a fé para em 80 | Auto OK 27/12 (fe_test) | Sentir se o começo ficou lento |
| FE-02 | Alto da tela mostra `Fé 80/120` → 400 com templo, mais 100 por santuário ou totem | Auto OK 27/12 (fe_test) | |
| FE-03 | Vila de uns 30 a 40 com templo → um milagre a cada 3 min; com 160, a cada minuto | Simulado 29/12 | Sentir se falta ou sobra |
| FE-04 | Save com 5 mil → continua com 5 mil e só volta a juntar abaixo do limite | Auto OK 27/12 (fe_test) | |
| FE-06 | Olhar o templo de dia → só livres, idosos e reprodutores rezam; agricultor, lenhador, construtor e mineiro ficam no trabalho | Auto OK 29/12 (fe_test) | A descrição do templo no menu conta isso |
| FE-07 | Gente à toa com templo de pé → sobem os degraus e rezam em roda na varanda, entre as colunas, de frente pro meio; até 18 | Auto OK 31/12 (reza_test); imagens da nuvem OK | Ver a subida e a roda em movimento |
| FE-08 | Roda cheia → quem chega entra pela porta da frente e some lá dentro; a fé sobe igual; na saída aparecem na porta | Auto OK 31/12 (reza_test) | Ver na vila grande |
| FE-09 | Demolir o templo com gente rezando, anoitecer, dar um trabalho a quem reza → todos aparecem e saem pelos degraus ou pela porta, ninguém some nem fica no ar | Auto OK 31/12 (reza_test) |  |
| FE-10 | Prédio colado num lado do templo ou templo em ladeira → a roda perde só os lugares daquele lado; pé no degrau, sem afundar | Auto OK 31/12 (reza_test) |  |
| FE-05 | Demolir o templo com fé guardada → a fé fica, o limite cai, sobra um milagre a cada 5 min | Auto OK 27/12 (fe_test, com santuário) | |

## Menus, HUD e save

| ID | Teste | Status | Obs |
|---|---|---|---|
| MEN-16 | Barra de atalhos no alto à direita → só 1 Vila, 2 Tutu e L Livro; 1 e 2 levam a câmera, 3, 4 e V não fazem nada, B continua abrindo o Construir | Não conferido | 31/12. Auto OK (tutu_cartao_test) |
| MEN-01 | (84) Esc → Menu principal → Ir ao menu → tela inicial com ilha girando; Continuar volta à partida; Novo jogo pede confirmação | OK 21/12 | |
| MEN-02 | (85) Tela inicial com save (sem save só via Zerar, apaga a partida) → janela enxuta, créditos no rodapé, Carregar e Opções voltam com Esc | OK 21/12 | |
| MEN-03 | (86) Abertura → câmera dá volta na ilha com gente na praça; Continuar volta pra onde parou; painel legível | OK 21/12 | |
| MEN-04 | (87) Save bem antigo → estoques, aldeões, casas, obras, fé, alinhamento e Tutu iguais; jogar, salvar, fechar e abrir | OK 21/12 | |
| MEN-05 | (88) HUD em janela pequena e tela cheia → topo: cidade, fé/alinhamento e Menu; embaixo no centro a barra principal, aviso acima dela, cartão do Tutu à direita, sempre; nada cortado; Menu abre a pausa | Não conferido | 3C.1 mudou a parte de baixo (OK 21/12 antes). Auto OK 22/12 (avora_test) |
| MEN-06 | (89) Tela inicial, HUD, barra principal, menu de construções, milagres (cinza sem fé), cartão do Tutu (Tapa vermelho), avisos, barra das obras → nada cortado, texto legível, estilo combina | Não conferido | 3C.1 (OK 21/12 antes) |
| MEN-07 | (90) Mão vazia: Esc pausa e abre menu, Esc fecha; com algo na mão Esc só cancela; Opções: volume, tela cheia, resolução, FPS, inverter câmera → vale na hora e após fechar o jogo | OK 21/12 | Salvar por cima pedindo confirmação: coberto no salvar_test |

## Dia, noite e velocidade (Fase 3 · 3A, 22/12)

Dia de 20 min em 1×: amanhecer 2, dia 11, entardecer 2, noite 5. Partida nova começa no meio da manhã. **Espaço** pausa e retoma, **+** e **−** mudam a velocidade, e os botões ficam no alto à direita.

| ID | Teste | Status | Obs |
|---|---|---|---|
| CIC-01 | Jogar um dia inteiro em 3× (≈7 min) → céu muda do azul ao dourado no entardecer, escurece em azul-marinho, amanhece dourado; sol desliza pelo céu e as sombras acompanham sem pular | Não conferido | Ícone muda: sol, meio sol no horizonte, lua |
| CIC-02 | De noite → terreno, ruas e prédios ainda visíveis; dá pra construir casa e estrada normalmente; mar escurece; algumas estrelas cintilando; lua baixa no céu (8°) aparece ao baixar a câmera | Não conferido | Escuridão equilibrada (GPTÉCO) |
| CIC-03 | De noite → templo dourado e mancha de luz dourada na praça; janelas das casas com gente acendem amareladas em horas diferentes e vão apagando ao longo da noite; de dia ninguém acende | Auto OK 22/12 (ciclo_test) | Conferir na tela se a luz cai no vidro da janela (casa e casa_b) |
| CIC-04 | Entardecer → aldeões terminam a entrega que estavam levando e vão pra casa; de noite ninguém passeia, reza, corta ou constrói; obra para onde estava e volta a andar de manhã | Auto OK 22/12 (ciclo_test) | |
| CIC-05 | Salvar de noite, sair e carregar → volta de noite, no mesmo dia, com o céu certo na tela inicial | Auto OK 22/12 (ciclo_test) | |
| CIC-06 | Espaço pausa: aldeões, árvores no ar e obras param; a mão, a câmera, o molde e o HUD seguem respondendo; Espaço de novo volta na velocidade de antes | Auto OK 22/12 (ciclo_test) | Conferir na tela |
| CIC-07 | Em 2× e 3× → mão, câmera (WASD, Q/E, roda) e menus no ritmo normal; arremessar árvore e pedra cai no mesmo lugar que em 1×; aldeões e obras mais rápidos | Não conferido | Medir FPS em 3× com 300 moradores na 1050 Ti |
| CIC-08 | Esc em 3× ou em pausa → menu abre e fecha normal; ao voltar, a velocidade escolhida continua | Auto OK 22/12 (ciclo_test) | |

## Celeiro e comida (Fase 3 · 3B, 22/12)

Comida fica nos celeiros (500 cada desde 25 dez, eram 200). A ilha começa com um celeiro pronto com 60 na frente da praça. Nesta rodada a comida ainda não cai (consumo na 3E).

| ID | Teste | Status | Obs |
|---|---|---|---|
| CEL-01 | Partida nova → celeiro pronto logo fora da frente da praça, porta virada pra ela; galpão mais largo e baixo que as casas, base de pedra, telhado terracota, espiga dourada no frontão; 2 grupos de sacos nas baias da frente (um a cada 50) | Auto OK 22/12 (celeiro_test) | Conferir na tela se lê como celeiro de longe |
| CEL-02 | Painel da cidade mostra "Comida 60/500" e "População X/Y"; mouse em cima do painel → linha com adultos, crianças (0 por enquanto) e vagas livres | Auto OK 22/12 (celeiro_test) | |
| CEL-03 | Mão em cima do celeiro → dica "Celeiro • Comida 60/500" | Não conferido | |
| CEL-04 | Construir um celeiro (botão Celeiro, 12 madeira · 4 pedra) → obra por estágios como as outras; pronto começa vazio, sem sacos; o painel soma os dois e o limite vai a 1000 | Auto OK 22/12 (celeiro_test) | Conferir os estágios da obra na tela |
| CEL-05 | Martelo no celeiro construído → a comida vai pro celeiro inicial se couber (a dica diz quanto vai e quanto se perde); o celeiro inicial não pode ser demolido | Auto OK 22/12 (celeiro_test) | |
| CEL-06 | Salvar e carregar com dois celeiros → mesmos lugares, mesma comida, sacos certos, nada duplicado | Auto OK 22/12 (celeiro_test) | |
| CEL-08 | Comida em 0 (teste) → nenhum aviso na tela, o painel mostra Comida 0/500, nenhuma gravidez começa; com comida volta ao normal | Auto OK 25/12 (celeiro_test) | |
| CEL-09 | Barra de baixo → Estrada, Campo de trigo e Demolir na fileira de cima (3C); Casa, Santuário, Totem, Armazém e Celeiro embaixo, sem encostar nos milagres | Não conferido | Conferir em 960×540 e 1920×1080. Sai quando entrar o menu de construções (3C.1) |

## Campo de trigo (Fase 3 · 3C, 22/12)

Desde a 4A (23/12) só agricultor ceifa o dourado, leva o trigo ao celeiro e planta de novo. Pra testar esta área, solte aldeões num campo antes.

| ID | Teste | Status | Obs |
|---|---|---|---|
| CMP-01 | Partida nova → nenhum campo de trigo; o lugar dos campos antigos fica livre (grama) | Auto OK 22/12 (campo_test) | Jean, 22/12 à noite: campos iniciais saem; voltam fixos na futura ilha introdutória |
| CMP-02 | Construir um campo e pôr a mão livre em cima dele → dica "Campo de trigo • estágio • colhe em ~N min • Trabalhadores 0/4 • Alimenta ≈10"; o dourado diz "pronto pra colher" e depois "colhendo (N%)"; colhido, "plantando (N%)"; com feixes no chão, quanto de comida espera | Auto OK 23/12 (campo_test e plantio_test, texto) | Conferir a dica na tela |
| CMP-03 | Esperar ~3 min em 1× → broto vira verde; mais ~3 min → verde vira dourado. Em pausa não cresce; em 3× cresce 3× mais rápido; de noite continua crescendo | Auto OK 22/12 (campo_test) | |
| CMP-04 | Chuva (milagre) em cima de um campo broto ou verde → ele passa pro próximo estágio quando as gotas começam, com o trigo subindo à vista em ~1,6 s e pontos dourados; a mesma chuva só conta uma vez, outra chuva adianta de novo, sem limite por safra; no dourado não faz nada; chuva longe não pega | Auto OK 23/12 (campo_test); crescimento visto em imagem da nuvem | Sentir se dá pra notar com a chuva caindo |
| CMP-05 | Botão Campo de trigo (2 madeira) → molde de 7 x 7 m, menor que o de antes, vira de frente pra rua; vermelho em cima de casa, estrada, praça, outro campo ou ladeira (não aceita desnível médio); obra curta sem andaime ("Arando a terra", "Semeando"); pronto começa no broto | Não conferido | Jean, 30/12: era 9,3 x 9,3 m. Auto OK (campo_test) |
| CMP-06 | Aldeões, Tutu, árvores e pedras passam por cima dos campos (prontos não bloqueiam); casa, estrada e árvore nova não entram neles | Auto OK 22/12 (campo_test, grade e lugar) | Ver um aldeão atravessando o campo |
| CMP-07 | Martelo no campo construído → afunda e devolve 1 madeira. Com o martelo (e com a mão vazia, copiando) mirando uma estrada logo atrás de um campo, com a câmera baixa, pega a estrada e não o campo | Auto OK 22/12 (campo_test) | Conferir a mira com a câmera baixa |
| CMP-09 | Construir um campo colado em outro, com o vizinho ainda em obra e depois pronto → fica verde; perto da borda (até 1,5 m) o molde gruda nela com o mesmo giro e, perto da fileira, alinhado. Em ladeira, os dois ficam na mesma altura, sem faixa de grama subindo por cima da terra. Casa e estrada continuam sem entrar em campo nenhum | Auto OK 22/12 (campo_test) | Conferir o encaixe e a ladeira na tela |
| CMP-24 | Campo novo no canto entre dois campos, com gente trabalhando nos vizinhos, e ao lado do celeiro → fica verde sem piscar e constrói. Em cima de pedra, casa, rua, praça, água ou ladeira → vermelho, e a barra diz qual é o motivo (nunca "Local inválido") | Auto OK 23/12 (campo_test) | Print do Jean de 23/12. Conferir no canto da partida dele |
| CMP-08 | Salvar com campos em estágios diferentes e carregar → mesmo estágio, mesmo tempo | Auto OK 22/12 (campo_test) |  |
| CMP-10 | Campo dourado de dia, com três agricultores → os três vão, o trigo some em faixas deixando restolho, aparecem feixes em pé na borda; depois a terra é preparada e os brotos nascem. Perto do celeiro, primeira entrega em menos de 2 min | Auto OK 23/12 (plantio_test) | Ver se a colheita se lê bem na câmera normal |
| CMP-11 | Seguir quem leva trigo → feixes nas costas, vai até a porta do celeiro e entrega de frente pra ela; painel e sacos sobem; 35 por campo no total | Auto OK 23/12 (plantio_test) | Conferir os feixes nas costas de perto e de longe |
| CMP-12 | Quatro campos maduros com 5 agricultores → cada campo ganha um antes de algum ganhar o segundo; os outros ofícios não vão pro campo | Auto OK 23/12 (plantio_test) | |
| CMP-13 | Anoitecer com um ceifando e outro levando → quem ceifa para e vai pra casa, quem leva termina a entrega; de manhã a colheita continua de onde parou | Auto OK 23/12 (plantio_test) | |
| CMP-14 | Celeiro com 500/500 → o trigo fica em feixes no campo e a dica diz "celeiros cheios"; o campo é plantado de novo; com espaço, os feixes vão pro celeiro | Auto OK 23/12 (plantio_test) | |
| CMP-15 | Cercar a porta do celeiro com casas → a entrega usa outro lado dele; celeiro todo fechado → o trigo volta pro campo, a dica avisa e ninguém fica parado na rua com feixe nas costas; cercar o campo → a dica diz que ninguém chega | Auto OK 23/12 (plantio_test) | Fazer com casas de verdade |
| CMP-16 | Salvar no meio da colheita com alguém levando trigo e carregar → mesmo ponto da colheita, mesmos feixes, a pessoa volta com o trigo e entrega | Auto OK 23/12 (plantio_test) | |
| CMP-17 | Martelo no campo com feixes → a dica diz quanto vai pros celeiros; martelo no celeiro de destino → quem levava segue pra outro | Auto OK 23/12 (plantio_test) | |
| CMP-18 | Pegar e arremessar um aldeão com trigo nas costas → levanta e segue pra entregar. Trigo dourado bem de perto → espigas cheias com barbas, não losangos | Não conferido | Arremesso conferido por script na revisão separada |
| CMP-19 | Deixar a partida andar → a comida do painel cai aos poucos (16 moradores: 4 por minuto), de noite também; em pausa não cai, em 3× cai 3× mais rápido; os sacos do celeiro somem junto | Auto OK 23/12 (consumo_test) | |
| CMP-20 | Partida nova, construir o primeiro campo → nasce já verde ("colhe em ~3 min"); o segundo nasce broto. Demolir e refazer, ou salvar e carregar → não vem outro verde | Auto OK 23/12 (consumo_test) | |
| CMP-21 | Crescer sem plantar → nada na tela; o detalhe do painel diz quantos minutos e quantos os campos alimentam. Campo maduro sem agricultor continua avisando | Auto OK 25/12 (consumo_test) | |
| CMP-22 | Deixar a comida acabar → nenhum aviso na tela, o trigo fica na árvore, nenhuma gravidez começa; com o celeiro enchendo volta ao normal | Auto OK 25/12 (consumo_test, desejos_test) | |
| CMP-23 | Mouse em cima do painel da cidade → "Comida pra ~N min • Campos alimentam ≈X de Y" (conta também os agricultores), sem ficar por cima do aviso | Auto OK 23/12 (consumo_test) | |
| CMP-26 | Vila de 40 com 4 campos e 8 agricultores → a comida segura, com pequena sobra | Simulado 25/12 | Ver se ainda precisa cuidar |
| CMP-27 | Soltar 5 agricultores no mesmo campo, com outro campo pedindo gente → 3 ficam e 2 vão pro outro. Com 8, ficam 4 em cada | Auto OK 25/12 (plantio_test) | |
| CMP-28 | Mouse no campo → "Trabalhadores 0/4 • Alimenta ≈10" | Auto OK 25/12 (campo_test) | |
| CMP-29 | Segurar o clique num campo dourado → o trigo voa pra mão, uns 15 s por campo | Auto OK 25/12 (colheita_mao_test) | Ver espigas voando e o feixe crescendo na palma |
| CMP-30 | Clique curto no dourado copia; arrastar puxa o mapa; campo verde e restolho como os outros prédios (segurar copia) | Auto OK 28/12 (colheita_mao_test, toque_test) | O arrasto copiava até 28/12 |
| CMP-31 | Parar no meio, continuar no mesmo campo e em outro → soma até 35 e para | Auto OK 25/12 (colheita_mao_test) |  |
| CMP-32 | Soltar no celeiro, inclusive clicando no telhado → guarda; quase cheio, o resto fica na mão | Auto OK 25/12 (colheita_mao_test) |  |
| CMP-33 | Soltar no chão → pilha de feixes; agricultores buscam e levam ao celeiro | Auto OK 25/12 (colheita_mao_test) | Comparar o tamanho com as pilhas de madeira e pedra |
| CMP-34 | Esc, chacoalhar, arremessar, soltar em casa e em obra → nada some em terra | Auto OK 25/12 (colheita_mao_test) |  |
| CMP-35 | Colher no mesmo campo com agricultores → ninguém trava, a safra é uma só, eles replantam | Auto OK 25/12 (colheita_mao_test) |  |
| CMP-36 | Entregar uma safra com comida em zero → alinhamento +0,2; sem crise, nada | Auto OK 25/12 (colheita_mao_test) |  |
| CMP-37 | Pausa, 2×, 3× e noite colhendo; martelo no campo com trigo na mão | Auto OK 25/12 (colheita_mao_test) |  |
| CMP-38 | Fechar com trigo na mão e abrir → pilha no campo de onde saiu | Auto OK 25/12 (colheita_mao_test) |  |
| CMP-39 | Campo de 7 x 7 m dourado com quatro agricultores → os quatro cabem lado a lado, sem um em cima do outro, e a colheita dá os mesmos 35 de comida; segurar o clique e o Tutu também colhem, e a chuva adianta | Não conferido | Auto OK (campo_test, plantio_test, colheita_mao_test, ajuda_tutu_test): 1,4 m entre os dois mais perto |
| CMP-25 | Salvar com a chuva caindo sobre um campo e carregar → a chuva continua e não adianta o mesmo campo outra vez | Auto OK 23/12 (campo_test) | |

## Menu de construções (Fase 3 · 3C.1, 22/12)

Barra principal embaixo no centro: Construir, Demolir, Chuva, Fogo, Cura, Gravidade e Chamar Tutu. O menu abre acima dela.

| ID | Teste | Status | Obs |
|---|---|---|---|
| CON-01 | Começar partida → embaixo só [Construir] [Demolir] — [Chuva] [Fogo] [Cura] [Gravidade] — [Chamar Tutu]; sem setas de girar nem Cancelar; Chamar Tutu chama como antes | Auto OK 22/12 (menu_construcoes_test) | Conferir o visual |
| CON-02 | Clicar em Construir ou apertar B → painel embaixo com ~30% da tela, cidade visível acima; abas Moradia, Produção, Armazenamento, Comunidade e Fé (sem Caminhos, desde 1 jan), cada uma com um desenho; B de novo e Construir de novo fecham | Auto OK 29/12 (menu_construcoes_test) | Conferir o visual |
| CON-03 | Passear pelas abas com tudo aprendido → Moradia: Casa, Casa popular, Casa confortável, Creche; Produção: Campo de trigo, Pedreira; Armazenamento: Armazém, Armazém nível 2, Celeiro; Comunidade: Poço, Mural, Casa de Ofícios, Recanto do Tutu; Fé: Templo, Santuário, Totem. Nenhum cartão de estrada. Cada cartão com miniatura, nome e custo. Fechar e abrir → volta na última aba | Auto OK 29/12 (menu_construcoes_test); imagem da nuvem OK | Pedido do Jean de 29/12 |
| CON-04 | Mouse em cima de um cartão → descrição curta no topo do painel; tirar o mouse → volta a dica | Não conferido | |
| CON-05 | Com pouca madeira/pedra → número do material que falta em vermelho, cartão continua clicável; escolher → molde na mão e dá pra confirmar a obra esperando material | Auto OK 22/12 (menu_construcoes_test) | Ver se o vermelho dá pra ler |
| CON-06 | Escolher um cartão → painel fecha e o molde fica na mão; setas de girar e Cancelar aparecem embaixo à direita; Esc cancela o molde e elas somem | Auto OK 22/12 (menu_construcoes_test) | |
| CON-07 | Menu aberto, apertar Esc → menu fecha e a pausa NÃO abre; Esc de novo com a mão vazia → pausa | Auto OK 22/12 (menu_construcoes_test) | |
| CON-08 | Menu aberto, clicar no mundo (num prédio pronto, segurando pra copiar) → menu fecha e a cópia funciona; arrastar o chão também fecha | Não conferido | Clique no mundo fecha: Auto OK |
| CON-09 | Menu aberto, passar o mouse por cima do painel → a mão fica parada no último ponto do chão, nada é pego nem construído por baixo do painel | Não conferido | |
| CON-10 | Com uma construção na mão, clicar em Construir → solta o molde e abre o menu; Demolir com o menu aberto → fecha e pega o martelo | Auto OK 22/12 (menu_construcoes_test) | |
| CON-11 | Abrir o menu várias vezes e começar partida nova → miniaturas aparecem na hora, sem engasgo ao abrir | Não conferido | Feitas uma vez só por sessão (Auto OK) |
| CON-12 | Mão parada sobre o armazém (aparece o estoque) e apertar B → a dica do armazém some e nada do mundo fica aceso enquanto o menu está aberto; fechar o menu → a dica volta com a mão parada | Auto OK 22/12 (menu_construcoes_test) | Revisão do GPTÉCO da 3C.1 |
| CON-13 | Rolar a roda em cima do Construir até a lista acabar, e em cima dos outros menus (Livro, Aprendizados, mural, Casa de Ofícios, melhoria, demolir, cartão do Tutu, barra de baixo) → a câmera não dá zoom; no mapa, dá. Com o molde na mão, a roda gira o prédio | Auto OK 29/12 (roda_no_menu_test) | Pedido do Jean de 29/12 |
| CON-14 | Aprender a casa popular, a confortável ou o armazém nível 2 no Livro e abrir Construir → o cartão aparece logo depois do básico, com a foto dele, o preço (17; 17 e 7; 36 e 14) e o que muda; sem aprender, não aparece; a Pedreira nível 2, nunca | Não conferido | Jean, 2 jan. Auto OK (copia_melhorada_test, menu_construcoes_test) |
| CON-15 | Escolher um deles → o molde já é o melhorado; a obra, o prédio pronto, o save no meio e o que o martelo devolve são os de uma cópia | Não conferido | Auto OK (copia_melhorada_test) |

## Ímã das construções (22/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| IMA-01 | Casa perto de uma rua reta e de uma curva, chegando mais perto e mais longe → gruda com a porta pra rua, sempre na mesma distância da beirada; longe (mais de 3 m) fica onde a mão está; com Shift fica solta | Auto OK 27/12 (ima_test, fileira_test) | Conferir jogando |
| IMA-02 | Segunda casa ao lado de uma pronta ou em obra na mesma rua → mesmo espaço entre elas e mesma frente; armazém e celeiro grudam na rua sem esse espaço; santuário e totem ficam livres | Auto OK 22/12 (ima_test) | |
| IMA-03 | Casa longe de rua; puxar estrada até perto da porta → a ponta gruda na frente da porta e a casa ganha o caminho | Auto OK 22/12 (ima_test) | |
| IMA-04 | Casas em fila numa curva aberta e numa fechada, por dentro e por fora → mesmo vão da rua reta entre as quinas, portas pra rua, nenhuma casa colada; por dentro da curva fechada cabem menos | Auto OK 27/12 (fileira_test) | Conferir jogando |
| IMA-05 | Passear com o molde da casa devagar pela curva, perto e longe da rua → ele desliza e gira junto, sem tremer nem ficar pulando entre dois lugares; muda de lado só quando o mouse atravessa a rua | Auto OK 27/12 (fileira_test) | Conferir jogando |
| IMA-06 | Molde em cima ou colado numa casa da curva, sem lugar perto → vermelho, "Muito perto de uma construção"; com Shift fica onde a mão está | Auto OK 27/12 (fileira_test) | |

## Paisagem (varredura, rodada 2, 23/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| PAI-01 | Verde da ilha de dia, no entardecer e de noite → nem forte demais nem apagado | Não conferido | |
| PAI-02 | Andar com a câmera baixa → a grama aparecendo longe não incomoda | Não conferido | |
| PAI-03 | Aldeões subindo e descendo morro → pés no chão, sem afundar nem flutuar | Auto OK 23/12 (paisagem_test: desenho igual à colisão) | Conferir jogando |
| PAI-04 | Praia → água clara no raso, espuma na beira, sem tremular de longe | Não conferido | |
| PAI-05 | Arrancar, carregar e arremessar cada uma das quatro árvores → copa nova inteira, mesma física | Auto OK 23/12 (avora_test) | Conferir jogando |
| PAI-06 | Prédio em ladeira → chão plano sem emenda de luz ou buraco em volta | Não conferido | |
| PAI-09 | Abrir pelo atalho logo depois de uma atualização, sem importar → sai do "Carregando a ilha" e mostra os botões | Auto OK 23/12 (testes/atualizar-sem-importar.sh) | Parou no PC com Radeon em 23/12 |
| PAI-10 | Se a ilha não montar → aviso na tela com Sair, sem erro repetindo; save que não abre inteiro → aviso, sem Continuar; nos dois casos o arquivo do save não muda | Auto OK 23/12 (salvar_test) | |
| PAI-11 | Construir santuário, totem e celeiro → modelos novos (cúpula verde, fera com chifres, celeiro com telhas e vigas); de noite a chama do santuário e as brasas do totem brilham; em obra o fogo não aparece; os sacos continuam nas baias | Auto OK 23/12 (menu_construcoes_test, fotos na nuvem) | Conferir na tela do Jean |
| PAI-12 | Jogar, salvar num espaço, Menu principal, esperar os aldeões andarem na praça e Carregar o espaço → abre a partida, sem fechar o jogo; Continuar e Novo jogo pelo mesmo caminho | Auto OK 23/12 (salvar_test) | |
| PAI-13 | Modelo da ilha ainda não importado (ilha, templo, poço) → prepara os arquivos sozinho uma vez e reabre; se não der, avisa | Auto OK 23/12 (salvar_test; com janela na nuvem) | |
| PAI-14 | Andar pela ilha → margaridas, lavandas, samambaias, moitas e cogumelos em grupos, balançando; somem embaixo de prédio, rua, campo e do molde | Não conferido | Auto OK 30/12 (paisagem_test); imagens da nuvem OK |
| PAI-15 | Fazer chover → nascem margaridas de cores variadas; salvar e abrir → as mesmas | Não conferido | Auto OK 30/12 (avora_test); imagem da nuvem OK |
| VID-01 | Opções, Vídeo, Qualidade gráfica: Baixa, Média e Alta mudam na hora (sombra, serrilhado, alcance da grama), nenhum aldeão some e a escolha fica depois de fechar | Auto OK 23/12 (opcoes_test) | Comparar o FPS nas três no PC da Radeon |
| VID-02 | Primeiro molde, primeira obra, primeira noite, primeira chuva e primeira bola de fogo sem engasgo; a tela de carregamento fecha escura e abre no menu | Auto OK 23/12 (contagem de programas da placa na nuvem: 37 viraram 0) | Conferir na tela do Jean |
| VID-03 | Molde na mão parado e mexendo: segue o mouse igual a antes; duas casas não entram no mesmo lugar com dois cliques rápidos | Auto OK 23/12 (opcoes_test) | |
| PED-01 | Pedra solta, arremessada, contra casa, no telhado, em aldeão, no armazém e no mar: rola e tomba com a forma dela, para, não atravessa nada e entrega como antes | Auto OK 23/12 (pedra_test, avora_test) | Sentir jogando: alcance, peso e se rola demais na ladeira |
| PED-02 | Pedra e árvore jogadas uma contra a outra se empurram; salvar com a pedra no ar e abrir continua a queda | Auto OK 23/12 (pedra_test) | Conferir jogando |
| PAI-08 | `Testar-desempenho.cmd` opção 2 com 300 moradores → igual ou melhor que antes (1050 Ti: 30 perto, 58 longe; RX 7600: 52 e 150) | Não conferido | |

## Ofícios (Fase 4 · 4A, 23/12)

Agricultor (amarelo, círculo, chapéu de palha), lenhador (verde, triângulo, gorro), construtor (azul, quadrado, boné) e livre (sem aura e sem chapéu).

| ID | Teste | Status | Obs |
|---|---|---|---|
| OFI-01 | Com um aldeão na mão e a mão parada em cima de um campo, de uma árvore em pé (uma basta) ou de uma obra → a barra diz o que ele vira; clicar solta e ele ganha chapéu, levanta e vai trabalhar ali | Auto OK 23/12 (oficios_test) | Conferir a prévia e a queda na tela |
| OFI-02 | Arremessar no campo, na árvore, na obra ou no mural → nunca dá nem troca ofício. Tutu carregando também não | Auto OK 23/12 (oficios_test) | |
| OFI-03 | Soltar quem já tem ofício em outro trabalho → troca na hora, sem aviso; soltar em cima do mural → continua com o ofício que tinha | Auto OK 23/12 (oficios_test) | |
| OFI-04 | Clicar no mural → abre na aba Vila: população e vagas, homens, mulheres, crianças, casais com reprodutor, grávidas, adultos sem ofício, alinhamento, e sem casa só quando há alguém; clicar de novo, no X ou Esc fecha sem pausar | Auto OK 23/12 (oficios_test) | Ver se não atrapalha a vista |
| OFI-05 | Casa de Ofícios pronta → + pega um livre; sem livre, escolher de qual ofício sai. Não existe − | Auto OK 26/12 (oficios_test, essencia_test) | Detalhes em ESS-08 e ESS-09 |
| OFI-06 | Obra sem construtor → um livre trabalha devagar; solte alguém nela → ele assume e o livre sai | Auto OK 23/12 (oficios_test) | |
| OFI-07 | Livres por uns minutos → carregam material, buscam pedra, juntam pilhas, tiram tronco da rua; árvore em pé, só um de vez em quando | Auto OK 23/12 (oficios_test) | Ver se a vila parece viva |
| OFI-08 | Campo dourado sem agricultor → depois de uns 40 s aparece "Trigo pronto, sem agricultor"; solte alguém no campo → some | Auto OK 23/12 (oficios_test) | |
| OFI-09 | Comida em zero, trigo maduro e nenhum agricultor → um livre traz 4 e só; o campo continua esperando agricultor | Auto OK 23/12 (oficios_test) | |
| OFI-10 | Partida nova → 3 agricultores, 3 lenhadores, 3 construtores, 2 reprodutores (com pares diferentes), 1 pedreiro já de lenço e 4 livres; sem campo, os agricultores ajudam como livres até o primeiro ficar pronto | Auto OK 27/12 (oficios_test, comeco_test) | Ver o pedreiro indo quebrar pedra logo no começo |
| OFI-11 | Vila normal ou mural na aba Vila → ninguém com cor no chão. Aba Ofícios ou painel da Casa de Ofícios aberto → todos com ofício mostram; fechou, some. Aldeão na mão → só o dele, debaixo dos pés. Legíveis na grama, no trigo, na praça, de noite e de longe | Auto OK 23/12 (oficios_test) | Conferir a leitura na tela |
| OFI-12 | Opções → Jogo → Cor do ofício no chão: sempre visível, com o painel ou o aldeão na mão, desligada | Auto OK 23/12 (oficios_test) | |
| OFI-13 | Mural da vila na praça (é o marco) → combina com o poço e as casas de perto, de longe e de noite; não atrapalha o caminho e o martelo não pega | Auto OK 23/12 (oficios_test, caminho); imagens da nuvem OK | Conferir na tela do Jean |
| OFI-14 | Mão livre parada em cima de um aldeão → a barra diz o ofício dele | Não conferido | |
| OFI-15 | Salvar e carregar → cada um com seu ofício. Save da Fase 3 → abre com gente distribuída, campos com agricultor e o marco em lugar livre | Auto OK 23/12 (oficios_test) | Conferir numa cópia do save do Jean |
| OFI-17 | Mão vazia ou com um aldeão passando em cima do mural → passa por cima do telhado, sem atravessar; clicar nele ainda abre o painel | Auto OK 23/12 (oficios_test) | Sentir jogando |
| OFI-18 | Ofício ainda não liberado → não aparece no painel nem é dado ao soltar; liberou, entra na lista e o painel cresce | Auto OK 23/12 (oficios_test) | Só dá pra ver jogando quando existir um ofício bloqueado |
| OFI-16 | `Testar-desempenho.cmd` com 300 e 1.000 → comparar com as tabelas de 23/12 | Não conferido | Uma vez no fim da Fase 4 |
| OFI-19 | Soltar um aldeão em cima de uma árvore sozinha, apontando a copa ou o pé, também na beira da rua → vira lenhador | Auto OK 23/12 (oficios_test) | Pedido do Jean de 23/12 |
| OFI-20 | Mural, aba Ofícios → só quantos há de cada, sem +, e diz onde trocar. Trocar de aba não faz o painel pular | Auto OK 26/12 (oficios_test) | O + mora na Casa de Ofícios desde 26/12 |
| OFI-21 | Soltar um aldeão, com a mão parada, em cima de uma pedra ou ao lado dela → vira pedreiro, ganha lenço na cabeça e quebra pedra; arremessar nela não dá ofício | Auto OK 26/12 (oficios_test) | Conferir a prévia e o lenço na tela |
| OFI-22 | Vila com um ou dois pedreiros → os livres param de buscar pedra; obra pedindo pedra que não há → eles ajudam | Auto OK 26/12 (oficios_test) | |
| OFI-23 | Aura do pedreiro (aba Ofícios aberta ou ele na mão) → hexágono cinza, legível na grama e na praça | Imagem da nuvem OK | Conferir na tela |
| OFI-24 | Partida nova → 17 pedras na ilha, umas perto de cada lado da vila | Auto OK 29/12 (pedra_test, comeco_test) | Eram 12 |
| OFI-25 | Mural, Casa de Ofícios, dicas e Livro → Mineiro no lugar de Pedreiro; o prédio segue Pedreira | Textos trocados 28/12 | Pedido do Jean |
| OFI-26 | Trigo crescendo e obra pedindo material → agricultores levam madeira e pedra, sem erguer; trigo maduro → voltam pro campo, e quem já leva entrega antes | Auto OK 28/12 (carregadores_test) | Pedido do Jean de 28/12 |
| OFI-27 | Pedreira cheia e nenhuma pedra solta → o mineiro que sobra leva material pras obras; apareceu pedra, ele volta a quebrar | Auto OK 28/12 (carregadores_test) | |

## Idade, sexo e moradia (Fase 4 · 4B, 23/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| FAM-01 | Partida nova → 8 homens e 8 mulheres; elas de cabelo comprido e vestido, com e sem chapéu do ofício | Auto OK 23/12 (familias_test) | Visto só em imagens da nuvem. Olhar de perto, andando, rezando e sentada |
| FAM-02 | Afastar a câmera com mais de 60 moradores → mulher continua de cabelo e vestido, criança continua pequena, sem trocar de cor nem pular | Não conferido | Visto numa imagem da nuvem com 74 |
| FAM-03 | Esperar nascer → o bebê fica dentro da casa e sai pequeno depois de uns 30 s; o mouse no painel da cidade mostra crianças e a dica da casa diz "1 criança" | Auto OK 23/12 (familias_test) | |
| FAM-04 | Acompanhar uma criança → anda, corre, pula e volta pra casa, sempre perto dela; nunca pega serviço | Auto OK 23/12 (familias_test) | Ver se a corrida e o pulo ficam naturais |
| FAM-05 | 20 min depois de nascer → vira adulto livre, aparece o recado "Um menino da vila cresceu" embaixo do painel e some em uns 6 s | Auto OK 23/12 (familias_test) | Conferir o pulo de tamanho |
| FAM-06 | Terminar uma casa → ninguém aparece do nada; quem está sem casa vai pra ela, depois quem sobra numa casa de três adultos ou quem cresceu com os pais | Auto OK 23/12 (familias_test) | |
| FAM-07 | Pegar uma criança → a barra diz "Menina • vira adulta em ~6 min"; em campo, obra, mata ou marco, "criança não trabalha"; soltar ali não dá ofício | Auto OK 23/12 (familias_test) | Ver se ela é fácil de pegar |
| FAM-08 | Arremessar criança, Tutu pegar criança, construir em cima dela → igual a um adulto | Auto OK 23/12 (familias_test) | Tutu só na simulação da revisão |
| FAM-09 | Mural → linha "Crianças" na aba Vila; na Casa de Ofícios o + nunca pega criança; mulher aparece como agricultora, lenhadora, construtora | Auto OK 23/12 (familias_test) | |
| FAM-10 | Demolir casa com criança ou jogar os adultos dela no mar → em poucos segundos ela está na casa de um adulto | Auto OK 23/12 (familias_test) | |
| FAM-11 | Salvar e carregar → mesma idade, sexo, tamanho e casa | Auto OK 23/12 (familias_test) | Save real de 22/12 abriu e rodou 15 min |

## Casais, gravidez e nascimento (Fase 4 · 4C, 24/12)

Tempos: 1 min pra formar casal, 6 de gravidez, descanso da mãe de 3, 5, 8, 12, 17 e 23 min conforme os filhos dela, 10 de infância. Meta de 40 moradores entre 40 e 60 min.

| ID | Teste | Status | Obs |
|---|---|---|---|
| CAS-01 | Segurar um adulto com a mão parada em cima de outro → a barra diz "Solte aqui: vira reprodutor" e se forma par ou por que não (mesmo sexo, já tem um, é da família); clicar solta e ele vira reprodutor do mesmo jeito | Auto OK 24/12 (casais_test) | Ver se é fácil mirar em alguém andando |
| CAS-02 | Soltar em cima de alguém compatível e solteiro → par na hora, os dois vão pra mesma casa e o alvo continua no ofício dele | Auto OK 24/12 (casais_test) | |
| CAS-03 | Soltar em cima de alguém que não serve → vira reprodutor e acha um par sozinho em pouco tempo | Auto OK 24/12 (casais_test) | |
| CAS-04 | Perto de campo, árvore ou obra com gente em volta → vale o trabalho, não o reprodutor | Auto OK 24/12 (casais_test) | Sentir no meio da multidão |
| CAS-05 | Esperar um casal → grávida em 1 min, bebê 6 min depois dentro da casa; mouse nela ou na casa mostra quanto falta | Auto OK 24/12 (casais_test) | |
| CAS-06 | Trocar o ofício do reprodutor no meio da gravidez → o bebê nasce, o casal continua, e não vem outro filho sem reprodutor | Auto OK 24/12 (casais_test) | |
| CAS-07 | Sem comida → nenhuma gravidez nova; a que já começou continua. Sem cama → engravida do mesmo jeito | Auto OK 25/12 (casais_test) | Mudou em 25/12 |
| CAS-08 | Jogar no mar o par do reprodutor → "de luto" por 2 min, depois forma outro par. Se quem ficou é a grávida, o bebê nasce | Auto OK 24/12 (casais_test) | |
| CAS-09 | Dois homens numa casa e duas mulheres em outra → formam casais e se mudam. Irmãos, pais e filhos nunca formam | Auto OK 24/12 (casais_test) | 🟡 do GPTÉCO na 4B |
| CAS-10 | Tirar todos os reprodutores → aviso "Falta reprodutor"; poucos → "A vila cresce devagar", de vez em quando; todos sem par → "Reprodutor sem par possível" | Auto OK 24/12 (casais_test) | Ver se algum incomoda |
| CAS-11 | Acompanhar crianças no templo e na praça → nunca rezam, só passeiam e brincam | Auto OK 24/12 (casais_test) | |
| CAS-12 | Aba Ofícios e aldeão na mão → aura rosa com coração no reprodutor; o + do reprodutor (Casa de Ofícios) pega um livre e já dá um par | Auto OK 24/12 (casais_test); imagem da nuvem OK | Conferir a leitura na tela |
| CAS-13 | Salvar e carregar no meio de uma gravidez e de um luto → mesmos pares, pais e tempos | Auto OK 24/12 (casais_test) |  |
| CAS-14 | Interno, o jogador não sabe: deixar só homens (ou só mulheres, ou uma família só) → em 3 min aparece uma criança numa casa, **sem aviso, recado nem mudança nos textos**; a vila volta a ter casal quando ela cresce | Auto OK 24/12 (casais_test) | |
| CAS-15 | Partida inteira seguindo os avisos → 40 moradores entre 40 e 60 min | Simulado 27/12: 48 min com 1 reprodutor a cada 3 adultos, 65 com 1 a cada 4 | Sentir se o meio da partida fica parado |
| CAS-16 | Vila cheia, casal grávida → nenhum aviso de cama nem de casa na tela; o bebê nasce sem casa e a casinha aparece na árvore | Auto OK 25/12 (casais_test, desejos_test) | |
| CAS-17 | Deixar nascer sem cama → o bebê aparece ao lado da mãe, sem casa; o painel conta quantos; casa nova recolhe todos e a casinha sai da árvore | Auto OK 25/12 (casais_test) | Ver se a casinha basta pra lembrar de construir |
| CAS-18 | Vários filhos da mesma mãe → 10, 12 e 15 min entre um parto e outro; o mouse nela diz quanto ainda descansa | Auto OK 25/12 (casais_test) | |
| CAS-19 | Casal sem casa ou em casas separadas → a dica diz que o descanso dobra; dando casa, volta ao normal | Auto OK 25/12 (casais_test) | |
| CAS-20 | Metade da vila reproduzindo e nenhuma casa nova → de noite, 20 ou mais dormindo em volta da praça, cada um no seu lugar | Auto OK 25/12 (300 em lugares separados) | Só na tela: ver se fica bonito e sem gente em cima de gente |
| CAS-21 | Depois disso, parar de reproduzir e construir → a vila se ajeita em uns 10 a 15 min | Simulado 25/12 | Sentir se dá tempo de reagir |
| CAS-22 | Objetivo da Vila no painel → mostra moradores (39/40) e parte com casa (77%/80%); cabe na tela | Auto OK 25/12 (casais_test) | Olhar em janela pequena |
| CAS-23 | 40 moradores com menos de 80% com casa → não vence; passou de 80%, a tela de vitória aparece | Auto OK 25/12 (casais_test) | |
| CAS-24 | Partida nova → a casa custa 10 madeiras, o cartão diz "Moradia para 5 aldeões" e a dica mostra até 5/5 | Auto OK 27/12 (casais_test) | Sentir se 10 madeiras pesa no começo |
| CAS-25 | Casal com dois filhos pequenos → os dois moram com os pais; a dica da casa mostra 2 crianças | Auto OK 27/12 (casais_test) | |
| CAS-26 | Dois casais com filhos na mesma casa e outra sem casal → de dia um deles se muda com os filhos; ninguém fica sem cama nem trocando de casa | Auto OK 27/12 (casais_test) | Ver se a mudança parece natural |
| CAS-27 | Acompanhar uma criança por um dia inteiro → cresce aos poucos e vira adulta em 20 min | Auto OK 27/12 (familias_test) | Sentir se a infância ficou longa demais |
| CAS-28 | Vila lotada com grávidas → nenhuma casa mostra mais de 5/5 | Auto OK 27/12 (casais_test, 500 vilas sorteadas) | |

## Fome e avisos de comida (Fase 4 · 4D, 24/12)

Sem comida a vila fica lenta aos poucos: 75% com 2 min, 40% com 5 min. Ninguém morre.

| ID | Teste | Status | Obs |
|---|---|---|---|
| FOM-01 | Deixar a comida cair → nenhum aviso amarelo, laranja ou vermelho na tela, só o trigo na árvore | Auto OK 25/12 (consumo_test) | |
| FOM-02 | Clicar no aviso de campo maduro sem gente → a câmera desliza até o campo. Mexer na câmera no meio para o deslize | Auto OK 25/12 (consumo_test) | Sentir a velocidade do deslize |
| FOM-03 | Zerar a comida em 3× → volta a 1× uma vez; acelerar de novo → fica em 3× até outra crise | Auto OK 24/12 (fome_test) | |
| FOM-04 | Ficar sem comida → o detalhe do painel mostra "Vila com fome: N% do ritmo" caindo, e todos andam, constroem e cortam mais devagar | Auto OK 25/12 (fome_test) | Ver se dá pra entender por que a vila ficou lenta |
| FOM-05 | Com a vila a 40%, olhar um agricultor colhendo e entregando → anda no passo normal | Auto OK 24/12 (fome_test) | |
| FOM-06 | Zerar a comida de noite → o ritmo não cai até amanhecer | Auto OK 25/12 (fome_test) | |
| FOM-07 | Depois da fome, chegar trigo → o ritmo volta aos poucos, inteiro em até 1 min | Auto OK 24/12 (fome_test) | |
| FOM-08 | Um dia inteiro sem comida → ninguém morre, as obras terminam devagar; pondo gente no campo a vila se recupera | Auto OK 24/12 (fome_test) | |
| FOM-09 | Sem comida com alguém grávida → o bebê nasce no tempo certo; nenhuma gravidez nova; nenhum aviso de crescimento | Auto OK 25/12 (fome_test) | |
| FOM-10 | Salvar com a vila lenta e carregar → mesmo ritmo, sem voltar a 1× outra vez | Auto OK 24/12 (fome_test) |  |
| FOM-11 | Partida nova reagindo aos avisos → 40 moradores em uns 58 min, sem a vila cair a 40% do ritmo | Simulado 24/12: pior ritmo 80% | Sentir se a comida dá aperto sem virar castigo |

## Sono (Fase 4 · 4E, 24/12)

Um dia comum não cansa ninguém. Pra ver o sono sem esperar: segurar um aldeão na mão a noite inteira (em 3× são menos de 2 min) e soltar de manhã.

| ID | Teste | Status | Obs |
|---|---|---|---|
| SON-01 | Jogar dois dias normais com casa pra todos → ninguém boceja nem fica lento, nem quem mora longe | Auto OK 24/12 (sono_test) | |
| SON-02 | Segurar um aldeão a noite toda e soltar → boceja espreguiçando, anda um pouco mais devagar, e a dica diz "com sono" | Auto OK 24/12 (sono_test); bocejo visto em imagem da nuvem | Ver se o bocejo fica natural andando e trabalhando |
| SON-03 | Esperar esse aldeão ficar exausto (uns 7 min acordado depois do amanhecer) → larga a madeira ou pedra numa pilha, vai pra casa e dorme de dia; levanta sozinho em uns 2 min | Auto OK 24/12 (sono_test) | |
| SON-04 | Exausto com trigo nas costas → entrega no celeiro e só depois vai dormir | Auto OK 24/12 (sono_test) | |
| SON-05 | Soltar um exausto num campo, árvore ou obra → ganha o ofício, dorme primeiro e trabalha depois | Auto OK 24/12 (sono_test) | |
| SON-06 | Deixar gente sem casa por uns 3 dias → dormem sentados na praça com a cabeça baixa, e no 3º dia bocejam desde cedo; dando casa, na manhã seguinte estão bem | Simulado 24/12 | Sentir se pesa demais |
| SON-07 | Criança acordada até tarde → também cansa e dorme de dia; vira adulta nos mesmos 20 min | Auto OK 24/12 (sono_test) | |
| SON-08 | Anoitecer com gente a caminho do templo → chega e volta pra casa sem rezar | Auto OK 24/12 (sono_test) | |
| SON-09 | Pegar quem dorme na praça de noite → acorda na mão; soltando, volta a dormir | Auto OK 24/12 (revisão separada) | |
| SON-10 | Salvar com gente cansada e dormindo e carregar → mesmo cansaço, dormindo no mesmo lugar | Auto OK 24/12 (sono_test) |  |
| SON-11 | Anoitecer com gente trabalhando longe → os solteiros entram na casa com cama livre mais perto deles, não na própria; as janelas acendem onde há gente. De manhã, saem dali direto pro serviço | Auto OK 31/12 (camas_test) | Ver o entra e sai na vila grande |
| SON-12 | Casal, grávida e criança → dormem na casa da família. Um do casal do outro lado da vila (mais de 90 m) → dorme perto, só naquela noite | Auto OK 31/12 (camas_test) | |
| SON-13 | Demolir de noite uma casa com visita dormindo → ela sai pela porta e procura outra cama | Auto OK 31/12 (camas_test) | |
| SON-14 | Salvar de noite e abrir → cada um na mesma cama | Auto OK 31/12 (camas_test) | |
| SON-15 | Caminho da visita bloqueado → tenta a casa própria com vaga e até três outras livres mais perto. Sem caminho, vai à praça | Não conferido | |
| SON-16 | Marcar a lua num templo com material. Conferir lanterna à noite, equipe de até quatro, bocejo de manhã, um turno só. Cancelar durante a viagem e repetir após salvar no meio. Comparar o repouso de quem trabalhou mais ou menos tempo, inclusive com exaustão. Cancelar antes do primeiro golpe libera outra ordem. Depois, a lua fica apagada até amanhecer. Um minuto por pessoa dá −0,30 ponto e +3 de medo antes do decaimento. Sem trabalho a barra não muda pelo clique. | Não conferido | turno_test |

## Velhice e refugiados (Fase 4 · 4F, 24/12)

Os do começo envelhecem entre 48 e 132 min de jogo e morrem uns 30 min depois. Em 3× dá pra ver os primeiros em uns 16 min de relógio.

| ID | Teste | Status | Obs |
|---|---|---|---|
| VEL-01 | Alguém chega na idade → cabelo branco, costas curvas, anda mais devagar; a dica diz "Idoso" | Auto OK 24/12 (velhice_test) | Ver se dá pra reconhecer de perto e de longe |
| VEL-02 | Lenhador, construtor ou reprodutor envelhece → recado "Menos um lenhador" e larga o ofício; agricultor continua no campo | Auto OK 24/12 (velhice_test) | Ver se o recado de 6 s basta |
| VEL-03 | Soltar um idoso na árvore, na obra ou em alguém → a prévia diz "só pode trabalhar no campo" e nada muda; no campo, vira agricultor | Auto OK 24/12 (velhice_test) | |
| VEL-04 | Idoso sem ofício → passeia, reza, junta pilha solta; nunca corta, quebra pedra nem constrói | Auto OK 24/12 (velhice_test) | |
| VEL-05 | Mural → linha Idosos; homens, mulheres, crianças e idosos somam a população | Auto OK 24/12 (velhice_test) | Conferir o aperto das linhas |
| VEL-06 | Idoso chega na hora → vai pra casa e morre lá, com recado; sem casa, cai na praça | Auto OK 24/12 (velhice_test) | Ver a queda na praça |
| VEL-07 | Um do casal envelhece → o outro, se é adulto, forma novo par; grávida só envelhece depois do parto | Auto OK 24/12 (velhice_test) | |
| VEL-08 | Todos os casais com menos de 15 min de vida adulta → aviso "Os casais estão envelhecendo"; dando o ofício a gente nova, some | Auto OK 24/12 (velhice_test) | |
| VEL-09 | Só idosos na vila → aviso, e em 30 min chegam 4 refugiados a pé; com vaga, ganham casa | Auto OK 24/12 (velhice_test) | Ver a chegada na tela |
| VEL-10 | Interno: só homens ou só mulheres, com comida → quem resolve é a criança secreta, sem aviso; refugiado não vem | Auto OK 24/12 (velhice_test) | |
| VEL-11 | Salvar e carregar com idosos → mesma idade e ofício | Auto OK 24/12 (velhice_test, revisão separada) |  |
| VEL-12 | Partida longa, uns 150 min → a vila passa pela troca de geração sem encolher pra quem repõe os reprodutores | Simulado 24/12 | Sentir se é gente demais envelhecendo junto |
| VEL-13 | Refugiados chegam → os quatro são adultos | Auto OK 27/12 (velhice_test) | |

## Modelos dos aldeões (Fase 4 · 4F, 25/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| NPC-01 | Câmera perto da praça → homem, mulher, menino, menina, velho e velha se reconhecem na hora e combinam com casas, poço e Tutu | Visto em imagens da nuvem 25/12 | Jean ver no PC, de dia e de noite |
| NPC-02 | Andar, correr, trabalhar, rezar, sentar e pular → pé no chão, roupa sem furar nem esticar | Visto em imagens da nuvem 25/12 | Ver em movimento |
| NPC-03 | Pegar com a mão, soltar e arremessar cada tipo → presos pela cintura, caem e levantam como antes | Visto em imagens da nuvem 25/12 (na mão) | Ver a queda |
| NPC-04 | Grávida → a barriga cresce em 2 e em 4 min e some quando nasce | Auto OK 25/12 (corpo_test) | Ver se dá pra notar na distância normal |
| NPC-05 | Criança cresce e adulto envelhece → troca de corpo com as mesmas cores; no velho, só o cabelo muda | Auto OK 25/12 (corpo_test) |  |
| NPC-06 | Chapéu de agricultor, lenhador e construtor em homem, mulher e velho → assenta na cabeça e não cobre os olhos | Visto em imagens da nuvem 25/12 |  |
| NPC-07 | Afastar e aproximar a câmera com mais de 80 moradores → a troca do corpo de longe (uns 40 m) não chama a atenção; barriga e barba só de perto | Visto em imagens da nuvem 25/12 | Ver em movimento |
| NPC-08 | FPS com 300 moradores de perto e de longe → igual ou melhor que o de 23/12 (52 na 1050 Ti de perto) | Não conferido | Uma vez, no fim da fase, com o ok do Jean |

## Essência, Livro da Criação e Casa de Ofícios (26/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| ESS-01 | Partida nova, erguer casa, armazém e celeiro, o 1º campo e colher → Essência 5, 10 e 20 no alto, com recado e brilho | Auto OK 29/12 (essencia_test) | Sentir se dá pra notar |
| ESS-02 | Demolir e refazer, ou cair pra 19 e voltar a 20 moradores → não paga de novo | Auto OK 26/12 (essencia_test) | |
| ESS-03 | Clicar na Essência ou apertar L → Livro abre e o jogo pausa; Esc, L ou × fecha e volta na velocidade de antes | Auto OK 26/12 (essencia_test) | |
| ESS-04 | Livro em janela pequena e tela cheia → texto legível, nada cortado, combina com o resto | Não conferido | Só imagem da nuvem |
| ESS-05 | Com 60 de Essência → Aprender acende; aprendeu, some 60 e a Casa aparece em Construir, aba Comunidade | Auto OK 26/12 (essencia_test) | |
| ESS-06 | Chegar aos 60 de Essência jogando normal → lá pelos 25 moradores (uns 19 min) | Não conferido | Simulação: 19,1 min; 27 sem plantar, ensinar o Tutu nem usar milagre |
| ESS-07 | Erguer a Casa de Ofícios → só uma por cidade; perto das casas e do celeiro parece do mesmo jogo | Auto OK 26/12 (essencia_test); imagens da nuvem OK | Conferir na tela |
| ESS-08 | Clicar na Casa → painel com todos os ofícios; + dá a um livre. Clicar na rua encostada nela puxa a estrada, sem abrir o painel | Auto OK 26/12 (essencia_test) | |
| ESS-09 | Sem ninguém livre, + e depois "Tirar daqui" em outro ofício → um troca; quem leva carga entrega antes | Auto OK 26/12 (essencia_test) | |
| ESS-10 | Demolir a Casa com o painel aberto → fecha; dá pra erguer outra sem pagar Essência | Auto OK 26/12 (essencia_test) | |
| ESS-11 | Salvar e abrir → mesma Essência, marcos e conhecimento; nada paga de novo | Auto OK 26/12 (essencia_test) | |
| ESS-13 | Chegar a 100 moradores com a Casa de Ofícios de pé → recado, e o painel ganha a aba Automático, desligada, com o crescimento no Manual | Auto OK 28/12 (automatico_test) | |
| ESS-14 | Ligar o automático e não mexer mais → em uns minutos cada ofício fica com quem tem serviço, sobra gente livre e a frase diz o que mais trava. A comida não acaba, e ninguém fica pulando de ofício | Auto OK 28/12 (automatico_test, automatico_sim) | Pedido do Jean de 28/12 |
| ESS-15 | Com ele ligado, pôr um aldeão num ofício (mão ou painel) → fica nele por um dia, mesmo sobrando. Demolir a Casa → para; refazer → continua | Auto OK 28/12 (automatico_test) | |
| ESS-16 | Aprender a Pedreira no Livro (30 de Essência), construir (20 madeiras), com 5 mineiros na vila → assim que fica pronta, 4 entram sozinhos pela frente e cortam, com pó e lascas, e o quinto segue nas pedras soltas; a dica conta quantos | Auto OK 31/12 (pedreira_test); imagens da nuvem OK | Olhar de perto e de noite |
| ESS-17 | Ilha sem pedra solta → o mineiro de fora também ajuda na Pedreira, se houver vaga; a pedra chega aos poucos (uns 45 por dia com 4, com ela perto do armazém) e nunca acaba; de noite param; armazém cheio, param e ajudam nas obras | Auto OK 28/12 (pedreira_test) | Sentir o ritmo |
| ESS-18 | Demolir a Pedreira com gente trabalhando → entregam o que levavam e vão pras pedras soltas; erguer outra → ela enche sozinha. Salvar e abrir → cada um segue no posto dele, com o bloco pela metade | Auto OK 28/12 (pedreira_test) | |
| ESS-19 | Celeiros colados dos dois lados da Pedreira → as quatro vagas continuam ocupadas | Auto OK 28/12 (pedreira_test) | |
| ESS-31 | Seguir um mineiro da Pedreira por um dia → corta, entrega e volta sempre pro mesmo lugar, mesmo com pedra solta do lado. Mudar o ofício dele → outro mineiro pega a vaga, e um fica sempre de fora | Auto OK 31/12 (pedreira_test, ordem e de_fora) | Ver o vai e vem |
| ESS-20 | Rodando pelo Godot, abrir o Livro e clicar em "Teste · encher Essência" → dá pra aprender tudo; nenhum marco fica marcado por isso. No jogo exportado como versão final o botão não aparece | Auto OK 28/12 (essencia_test) | |
| ESS-21 | Casa de Ofícios com livre sobrando e o + do Reprodutor pedindo de outro ofício → o texto diz por que aquele livre não serve (já é par, luto, só parentes, na mão, com o Tutu, no ar) | Auto OK 28/12 (essencia_test) | |
| ESS-22 | Automático, crescimento no Manual → nenhum reprodutor novo. No Automático → entram aos poucos, sempre em casal, param com pouca comida e voltam, também numa vila de 200 com um celeiro só | Auto OK 28/12 (automatico_test) | |
| ESS-23 | Passar a mão no armazém com obra esperando material → uma linha diz quanto falta de madeira e de pedra; sem faltar nada, ela não aparece | Auto OK 28/12 (prioridade_test) | |
| ESS-24 | Partida nova → no canto só a dica de plantar a semente; plantou, some, e nada de Lume nem Brasa na tela | Auto OK 29/12 (semente_test, avora_test) | |
| ESS-28 | Livro, página da direita → abas Construções, Melhorias e Tutu; reabrir volta na última; bolinha só na aba onde a Essência já paga algo | Auto OK 29/12 (essencia_test) e imagem | Pedido do Jean |
| ESS-29 | Sem aprender a Pedreira → a nível 2 não aparece em Melhorias nem dá aviso; aprendeu, aparece na hora. Casa popular, confortável e Armazém nível 2 sempre aparecem | Auto OK 29/12 (essencia_test) | Pedido do Jean |
| ESS-30 | Aprender algo no meio da lista → vai pro fim da aba sem a página pular, e clique dobrado não compra o de baixo | Auto OK 29/12 (essencia_test) | Sentir jogando |
| ESS-25 | Livro (L), página da esquerda → 12 marcos que dizem o que fazer; passar o mouse mostra como, em uma linha | Auto OK 29/12 (essencia_test) | Conferir se dá pra ler |
| ESS-26 | Levar com a mão uma árvore e uma pedra pro armazém e trigo pro celeiro (soltando, segurando o clique ou jogando) → o marco conta 1/3, 2/3 e paga 5. Só mudar a árvore de lugar, monte já juntado, kit ou estoque cheio não conta | Auto OK 29/12 (essencia_test) | Era plantar 5 árvores |
| ESS-27 | Carinho ou tapa no Tutu logo depois de ele trazer madeira ou jogar alguém → paga 5; à toa, não. Santuário ou totem → paga 10, um dos dois só | Auto OK 29/12 (essencia_test) | |

## Barra de cima: guardado e limite (1/1)

| ID | Teste | Status | Obs |
|---|---|---|---|
| BAR-01 | Partida nova, sem armazém nem celeiro → madeira, pedra e comida só com o número, numa linha, como sempre foi | Auto OK 1/1 (barra_estoque_test) | |
| BAR-02 | Primeiro armazém pronto → madeira e pedra viram guardado/limite (31/100, 39/50), e a barra passa a duas linhas: materiais em cima, comida e população embaixo. A comida só ganha limite com o celeiro | Auto OK 1/1 (barra_estoque_test) | Sentir se duas linhas incomodam |
| BAR-03 | Largar madeira, pedra ou trigo no chão → aparece "+12" do lado daquele recurso; guardou tudo, some | Auto OK 1/1 (barra_estoque_test) | Ver se dá pra entender sem tutorial |
| BAR-04 | Segundo armazém, melhorar pro nível 2, demolir um → o limite soma, sobe só com a melhoria pronta e cai na hora; o que estava no demolido vai pro "+" | Auto OK 1/1 (barra_estoque_test) | |
| BAR-05 | Salvar e abrir → a barra volta igual | Auto OK 1/1 (barra_estoque_test) | |
| BAR-06 | Números grandes (1250/1500 +300) em 1280x720 e 1920x1080 → nada cortado nem por cima da caixa da fé | Auto OK 1/1 (barra_estoque_test); imagens da nuvem OK | |

## Armazém nível 2 (28/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| ARZ-01 | Armazém sem ter aprendido → não brilha com o cinzel. Aprender no Livro (15 de Essência) → brilha, e a linha diz 250 e 150 por 20 madeiras e 8 pedras | Auto OK 30/12 (melhoria_armazem_test, cinzel_test) | |
| ARZ-02 | Durante a obra → andaime em volta das paredes, e aldeões e Tutu seguem trazendo e tirando material | Auto OK 28/12 (melhoria_armazem_test); imagem da nuvem OK | Ver em movimento |
| ARZ-03 | Soltar pilha, árvore ou pedra com a mão no armazém em obra → entra no estoque | Auto OK 28/12 (melhoria_armazem_test, com pilha) | |
| ARZ-04 | Pronto → modelo novo, a dica diz Armazém nível 2 com /250 e /150, e o estoque de antes continua lá | Auto OK 28/12 (melhoria_armazem_test); imagem da nuvem OK | |
| ARZ-05 | Encher → a primeira pilha de cada material cresce até o alto (6 camadas, da altura da pilha do armazém comum) e só então nasce a segunda; ninguém fica preso entre elas e o portão | Auto OK 28/12 (melhoria_armazem_test) | Ver a entrega na tela |
| ARZ-06 | Ao lado do armazém comum, das casas e da Casa de Ofícios, de dia e de noite → parece do mesmo jogo; as janelas acendem e apagam como as das casas | Imagens da nuvem OK 28/12 | Conferir na tela |
| ARZ-07 | Passar a mão por cima → ela sobe o telhado novo sem entrar nele | Auto OK 28/12 (melhoria_armazem_test) | |
| ARZ-08 | Demolir no meio da obra e depois de pronto → o estoque e a metade do que custou ficam no chão, e as pilhas da frente somem na hora | Auto OK 28/12 (melhoria_armazem_test) | |
| ARZ-09 | Salvar e abrir com a obra no começo, na metade e pronta → tudo volta igual, e a equipe termina | Auto OK 28/12 (melhoria_armazem_test) | |

## Creche (28/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| CRE-01 | Sem aprender → não aparece no menu. Aprender no Livro (15 de Essência) → cartão na aba Moradia, 12 madeiras e 6 pedras, e dá pra ter mais de uma | Auto OK 28/12 (creche_test); imagem da nuvem OK | |
| CRE-02 | Pronta perto das casas, de dia e com cuidador no posto → até dez crianças saem de casa, entram pelo portão e brincam no pátio (palmas, dançar, pular, apontar), cada uma no seu tempo | Não conferido | Ver em movimento |
| CRE-03 | Anoitece → saem uma de cada vez pelo portão e vão dormir em casa; de manhã voltam depois do cuidador | Não conferido | |
| CRE-04 | Mão parada em cima dela → vagas ocupadas e, se houver, quantas crianças de perto esperam | Auto OK 28/12 (creche_test) | |
| CRE-05 | Mais de dez crianças por perto → erguer outra; as que esperavam vão pra nova e ninguém perde a vaga | Auto OK 28/12 (creche_test) | |
| CRE-06 | Pegar uma criança do pátio, jogar pedra ou fogo → ela reage como na rua e depois volta | Auto OK 28/12 (creche_test) | |
| CRE-07 | Demolir com o pátio cheio → todas saem andando, nenhuma fica presa | Auto OK 28/12 (creche_test) | |
| CRE-08 | Salvar e abrir com o pátio cheio → cada uma volta no mesmo lugar, brincando | Auto OK 28/12 (creche_test) | |
| CRE-09 | Ao lado das casas e da Casa de Ofícios, de dia e de noite → parece do mesmo jogo; só as duas janelas do abrigo acendem | Imagens da nuvem OK 31/12 | Conferir na tela |
| CRE-10 | Bloquear o caminho após a matrícula → sem desconto, mesmo com irmão matriculado. Reabrir → descontar 30% do descanso restante uma vez, sem encurtar o minuto de formação | Não conferido | |
| CRE-11 | Creche da Lagarta em chão plano e em ladeira, com as dez crianças → todas em cima do piso, entram e saem pelo portão sem travar | Auto OK 31/12 (creche_test, ladeira); imagens da nuvem OK | Conferir na tela |
| CRE-12 | Matricular com todos ocupados → fechada, sem desconto. Liberar um adulto → automático reserva até o último. Só quando chega saem as crianças e vale o desconto. Conferir Cuidador na placa e nos dois painéis, sem botões. Idoso tem preferência e substitui o adulto à noite sem interromper o dia. | Não conferido | Duas creches e uma pessoa. À noite basta ter responsável para descontar. |
| CRE-13 | Com dez no pátio, retirar pela mão, dar ofício ou perder o cuidador → voltam pelo portão com matrícula, posto e desconto já dado preservados. Salvar e abrir → quem a mão tirou só volta no dia seguinte. Com substituto, conferir também o posto dele depois de abrir. | Não conferido | Conferir saída e chegada em jogo. |

## Felicidade, medo e as duas casas (28/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| ANI-01 | Clicar no mural → a aba Vila mostra Felicidade e Medo em %; parar o mouse em cada um explica | Auto OK 28/12 (animo_test); imagem da nuvem OK | |
| ANI-14 | Casa popular e casa confortável → uma página cada no Livro, 15 de Essência; sem nenhuma, não tem o botão Melhorias; com uma, o cinzel faz só ela, sem faixa | Auto OK 30/12 (cinzel_test) | |
| ANI-04 | Mão em cima da casa em reforma → a placa mostra o material e depois "Virando casa popular", com a barra | Auto OK 28/12 (animo_test); imagem da nuvem OK | |
| ANI-13 | Casa em reforma → postes de madeira nos cantos e nos fundos, sem tapar a porta; o clique e o martelo pegam a casa igual; some quando fica pronta ou é demolida e volta ao abrir o save | Auto OK 28/12 (animo_test); imagem da nuvem OK | |
| ANI-05 | Reforma pronta → a casa troca de modelo com um pouco de poeira; a dica diz Casa popular 5/8 ou Casa confortável | Auto OK 28/12 (animo_test); imagem da nuvem OK | Ver a troca em movimento |
| ANI-06 | Salvar e abrir com a reforma na metade, com o construtor indo buscar e com ele carregando → tudo volta igual | Auto OK 28/12 (animo_test) | |
| ANI-07 | Pausar, demolir uma casa em reforma e fechar o jogo → abre normal, com o material no chão | Auto OK 28/12 (animo_test) | |
| ANI-08 | Demolir casa melhorada → volta metade da casa e da melhoria | Auto OK 28/12 (animo_test); imagem da nuvem OK | |
| ANI-09 | Fogo, pedra e arremesso perto de gente → o medo sobe no mural, cada vez menos se repetir, e some uns 4 por minuto | Auto OK 28/12 (animo_test) | |
| ANI-10 | Medo acima de 25% e a mão perto → os aldeões se encolhem pra longe dela e tremem | Auto OK 28/12 (animo_test); imagem da nuvem OK | Ver em movimento |
| ANI-11 | Medo acima de 60% e a mão em cima de quem está à toa → ele corre; quem trabalha fica tremendo no serviço | Auto OK 28/12 (animo_test); imagem da nuvem OK | Sentir se ainda dá pra pegar gente |
| ANI-12 | Camas pra 40 moradores → sai o marco de Essência, com casa comum, popular ou misturadas | Auto OK 28/12 (essencia_test) | |

## Modo Melhorias: o cinzel (29/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| MEL-01 | Partida nova → a barra não tem Melhorias. Aprender a primeira no Livro → o botão aparece do lado de Demolir | Não conferido | Auto OK 30/12 (cinzel_test) |
| MEL-02 | Clicar em Melhorias (ou N) → o cinzel vem pra mão, bem diferente do martelo; o botão de novo, Esc ou o direito parado guardam; Demolir, Construir ou um milagre tomam o lugar dele | Não conferido | Auto OK 30/12; imagem da nuvem OK |
| MEL-03 | Com o cinzel, de dia e de noite, de perto e de longe → contorno turquesa suave em quem dá pra melhorar, mais forte debaixo da mão, sem pintar o prédio e sem tremer com a câmera andando | Não conferido | Imagem parada da nuvem OK; ver em movimento |
| MEL-04 | Casa já melhorada, em reforma ou de tipo não aprendido → sem contorno | Não conferido | Auto OK 30/12 |
| MEL-05 | Um clique numa casa → batida curta, uma onda turquesa sobe pela parede, o andaime aparece e o cinzel continua na mão pra próxima | Não conferido | Auto OK 30/12; ver em movimento |
| MEL-06 | Clicar sem material no armazém → começa igual, e a linha avisa que a obra espera | Não conferido | Auto OK 30/12 |
| MEL-07 | Com o cinzel, arrastar com o esquerdo em cima de uma casa → move o mapa e não começa nada; arrastar com o direito gira a câmera e não guarda, nem soltando onde apertou; Alt+Tab no meio do clique → na volta o mapa não anda sozinho | Não conferido | Auto OK 30/12 |
| MEL-08 | Com os dois caminhos da casa → a faixa aparece sem nada escolhido; clicar numa casa só faz a faixa piscar; escolher e clicar → começa; a escolha vale pras próximas e volta ao abrir o save | Não conferido | Auto OK 30/12 |
| MEL-09 | Parar a mão numa casa → ela dá lugar à melhorada meio transparente, com uma linha de custo; tirar a mão, trocar o caminho, guardar o cinzel ou salvar → volta certo, sem piscar | Não conferido | Auto OK 30/12; ver em movimento |
| MEL-10 | A mesma prévia no armazém e na pedreira, de dia e de noite → modelo certo no lugar, sem luz de janela solta no ar | Não conferido | Imagem da nuvem OK |
| MEL-11 | Clicar numa reforma → Priorizar e Cancelar reforma lado a lado; numa obra nova, só Priorizar | Não conferido | Auto OK 30/12 |
| MEL-12 | Cancelar com gente trazendo material e com a obra quase pronta → o prédio fica como era e o material volta inteiro, em pilhas do lado ou nas mãos de quem levava | Não conferido | Auto OK 30/12 (40 cancelamentos em horas diferentes, e com o Tutu levando e erguendo) |
| MEL-13 | Opções e o prédio clicado → não existe mais a janela nem "não perguntar novamente" | Não conferido | Auto OK 30/12 (opcoes_test, toque_test) |
| MEL-14 | Vila com umas 50 casas pra melhorar → pegar o cinzel não derruba o FPS | Não conferido | Na nuvem: 4 desenhos a mais e 0,12 ms por quadro no processador com 52 prédios; falta a placa de vídeo |

## Construções do GPTÉCO (28/12)

| ID | Teste | Status | Obs |
|---|---|---|---|
| MOD-01 | Erguer a Casa de Ofícios → a obra sobe com o modelo novo, pronta fica igual ao desenho e combina com as casas do lado | Auto OK 28/12 (modelos_test); imagens da nuvem OK | Conferir na tela |
| MOD-02 | De noite → brasa na forja e fresta de luz na porta, só com ela pronta; de dia, nada aceso | Auto OK 28/12 (modelos_test); imagens da nuvem OK | |
| MOD-03 | Martelo em cima dela → fica toda vermelha e, demolida, afunda; a miniatura do menu mostra o modelo novo inteiro | Auto OK 28/12 (modelos_test); imagens da nuvem OK | |
| MOD-04 | Mão e pedra em cima dela → batem na forma nova; clicar abre o painel | Auto OK 28/12 (modelos_test, essencia_test) | |
| MOD-05 | Casa que vira popular ou confortável (com a rodada delas) → mesma porta, janelas certas de noite, floreira e cortina balançando | Auto OK 28/12 (modelos_test); imagens da nuvem OK | Jogar quando entrar |
| MOD-06 | Afastar e aproximar a câmera com casas novas → a troca pra malha de longe não se nota | Visto em imagens da nuvem 28/12 | Ver em movimento |
| MOD-07 | Pedreira → quatro pedreiros de frente pro corte, ninguém atravessa pedra, bloco pronto sobe na grua uma vez | Auto OK 28/12 (modelos_test); imagens da nuvem OK | Conferir na tela |
| MOD-08 | Partida nova, erguer casa, melhorar pra popular e pra confortável e erguer o templo → todos no visual florestal, porta virada pra rua, obra subindo do chão, miniatura certa no menu | Não conferido | Auto OK 30/12 (modelos_test); imagens da nuvem OK |
| MOD-09 | De noite → janela acesa nas casas com gente e no templo a noite toda; casa sem lenha fica no escuro | Não conferido | Na popular, também de longe; imagens da nuvem OK 30/12 |
| MOD-10 | Morador entra e sai das casas de telhado largo, e pedra jogada em cima escorrega pra fora → ninguém trava na porta | Não conferido | Auto OK 30/12 (modelos_test) |
| MOD-11 | Mesma vila com e sem `-- --visual-antigo` → o FPS não cai no florestal | Não conferido | Na nuvem: 5% menos triângulos e 6% menos desenhos; falta a placa de vídeo |
| MOD-12 | Ser bem cruel (ou bem bondoso) por bastante tempo → casas, templo, obras e a foto do menu vão indo pro Eclipse (ou pra Aurora) junto com a Árvore, sem salto e sem aviso; salvar e abrir volta na mesma cor | Não conferido | Auto OK 30/12 (modelos_test); imagens da nuvem OK |
| MOD-13 | Erguer armazém, encher de madeira e pedra e melhorar pro nível 2 → os dois no visual florestal, pilhas na frente sem tapar o portão nem entrar na parede, janela acesa de noite, prévia do cinzel e miniatura certas, aldeão entrega na frente | Não conferido | Auto OK 30/12 (modelos_test, armazem); imagens da nuvem OK |
| MOD-14 | Câmera bem baixa em volta dos armazéns → não se vê o céu por baixo do telhado; afastando, a troca de malha não salta | Não conferido | Imagens da nuvem OK 31/12 |
| MOD-15 | Erguer celeiro e encher de comida → sacos dentro das baias, entrada livre, aldeão entrega e pega na porta | Não conferido | Auto OK 31/12 (modelos_test, celeiro_test); imagens da nuvem OK |
| MOD-16 | Erguer santuário e totem → na obra sem fogo; prontos, a chama acende e brilha de noite | Não conferido | Auto OK 31/12 (modelos_test); imagens da nuvem OK |
| MOD-17 | Poço e mural → água no poço, aldeão usa o poço, clicar no mural abre o painel | Não conferido | Auto OK 31/12 (menu_construcoes_test); imagens da nuvem OK |
| MOD-18 | Casa de Ofícios de noite → brasa e brilho na boca da forja, janelas acesas, porta livre | Não conferido | Auto OK 31/12 (oficios_test, modelos_test); imagens da nuvem OK |
| MOD-19 | Pedreira e Pedreira nível 2 → pedreiros no corte sem atravessar pedra, grua e roda mexendo, lampiões da nível 2 acesos de noite; em ladeira, ninguém enterrado | Não conferido | Auto OK 31/12 (pedreira_test, pedreira_2_test); imagens da nuvem OK |
| MOD-20 | Recanto com todos os brinquedos → Tutu dorme na cama e brinca sem atravessar nada, lampiões acesos de noite; em ladeira, ele anda no piso | Não conferido | Auto OK 31/12 (recanto_test); imagens da nuvem OK |
| MOD-21 | Afastar e aproximar a câmera devagar com a vila na tela → nenhuma construção muda de cara à vista; a troca vem a uns 100 m | Não conferido | Medido na nuvem 31/12. Ainda aparece de leve na Casa de Ofícios, nas pedreiras, no Recanto e na creche, até chegar a versão nova do GPTÉCO |

## Alinhamento (4B.1, 23/12)

Valores em `godot/deus.gd` (`ATOS` e `viver`). Meta de quem joga firme de um lado: 30 a 40% na primeira ilha, 100% só lá pela terceira.

| ID | Teste | Status | Obs |
|---|---|---|---|
| ALI-01 | Construir uma casa, dar carinho no Tutu, chover num campo → a barra anda pouco (uns 0,3%, 0,15% e 0,3%), com o número em % no alto e no mural | Auto OK 23/12 (alinhamento_test) | Sentir se dá pra notar cada ato |
| ALI-02 | Vários tapas seguidos → cada um vale menos; parando uns minutos volta a valer tudo | Auto OK 23/12 (alinhamento_test) | |
| ALI-03 | Chuva que não pega campo nem apaga fogo → não mexe no alinhamento; a que ajuda conta uma vez só | Auto OK 23/12 (avora_test) | |
| ALI-04 | Arremessar criança com força ou jogar no mar → pesa bem mais que com adulto | Auto OK 23/12 (alinhamento_test, valores) | |
| ALI-05 | Demolir casa, santuário ou totem → desfaz exatamente o que aquele prédio deu, e a confirmação mostra o valor | Auto OK 23/12 (demolicao_test) | |
| ALI-07 | Jogar uma ilha inteira cuidando bem (casas confortáveis, dois santuários, sem assustar) e outra assustando → uns +33% e −38% depois de 60 min de jogo; céu e medalhão acompanham aos poucos | Não conferido | Simulado 29/12 dentro do jogo: +34% e −38% |
| ALI-13 | Vila feliz (acima de 65 no mural) e sem medo → a barra sobe sozinha, devagar; vila com medo → desce sozinha; vila só bem cuidada, em casa inicial → quase parada | Não conferido | Regra: Testar com 26, 40 e 80 moradores. Depois de perder moradores e reabrir, o teto mantém o pico e a taxa diminui. Sentir se dá pra entender por que ela anda |
| ALI-16 | Mouse parado na barra de alinhamento → "A vila vive feliz", "A vila vive com medo" ou "A vila não puxa pra nenhum lado", conforme o que puxa mais; clicar ali continua valendo no mundo | Auto OK 29/12 (alinhamento_test, texto) | Ver a dica aparecer |
| ALI-17 | No jogo normal, com a mão vazia, arrastar a barra de Cruel até Bondoso → Árvore, casas, templo, construções, céu e a borda da área mudam na hora; botão direito volta; fechar e abrir de novo → tudo no valor de verdade; girar a câmera, carregar algo ou rolar a roda por cima da barra não mexe nela | Não conferido | 31/12. Auto OK (alinhamento_test, arrastar) |
| ALI-14 | Com três santuários ou totens prontos, salvar e abrir. Demolir um dos dois que contam → o terceiro assume sem mudar a barra. Reconstruir não dá outra ajuda | Auto OK (alinhamento_test) | Não conferido no PC |
| ALI-15 | Fechar e abrir com a barra andando → continua do mesmo lugar | Auto OK 29/12 (alinhamento_test) | |
| ALI-08 | Jogar vários adultos no mar seguidos → o primeiro tira uns 0,8%, cada um tira menos, e depois de uns 3% não muda mais. Nenhum texto fala disso | Auto OK 25/12 (alinhamento_test) | |
| ALI-09 | Esperar um dia do jogo sem jogar ninguém no mar e jogar de novo → volta a tirar 0,8% | Auto OK 25/12 (alinhamento_test) | |
| ALI-10 | Deixar o Tutu arremessar aldeões sozinho → a barra não mexe; arremessar com a mão continua tirando | Auto OK 25/12 (alinhamento_test) | |
| ALI-11 | Chover várias vezes seguidas nos campos → o trigo cresce igual em todas; a barra sobe cada vez menos e para em 1%. Nenhum texto fala disso | Auto OK 26/12 (alinhamento_test) | |
| ALI-12 | Carinho seguido no Tutu → ele reage igual em todos; a barra para em 0,5%. Um dia do jogo sem carinho e volta a valer | Auto OK 26/12 (alinhamento_test) | |

## Desempenho

| ID | Teste | Status | Obs |
|---|---|---|---|
| DES-01 | (91) Cidade grande, girar a câmera rápido → ninguém aparece pulando na beira da tela | OK 21/12 | |
| DES-02 | (92) Avora-teste-desempenho no PC de casa, 5 min → texto de 300 a 1.500 aldeões | OK 21/12 | |
| DES-03 | (93) Testar-desempenho.cmd opção 2 → texto com linha de custos; aldeões longe andam normal | OK 21/12 | |
| DES-04 | (94) Testar-desempenho.cmd opção 1 → cabeçalho (renderizador, resolução, qualidade, sombras) bate com as Opções | OK 21/12 | |
| DES-06 | Avora-teste-desempenho de 23/12 no PC de casa → tabela com Baixa, Média e Alta de 300 a 1.500 aldeões e a linha Alta* | Na nuvem OK 23/12 (sem placa de vídeo, FPS não vale) | Jean mandar o texto |
| DES-05 | (95) Testar-desempenho.cmd no notebook, na tomada, janela ativa, 8 cenários → texto | OK 21/12 | |
| DES-07 | Avora-teste-desempenho de 28/12: cidade cheia de 300, uns 2 min → tabela com Baixa, Média e Alta, de perto e de longe | OK 28/12 (notebook, Jean) | |
| DES-08 | `Comparar-casas-de-longe.cmd`, uns 2 min sem mexer na janela → tabela com o FPS trocando as casas como antes, a 60, a 80 e a 100 m | Auto OK 31/12 (desempenho_cidade_test) | Jean mandar a tabela; na nuvem não tem placa de vídeo |

Removidos na consolidação de 21/12: (71) e (83), que só repetiam MAO-12, MAO-11, ALD-12, MAO-14, MIL-05, MIL-03 e OBR-13.
