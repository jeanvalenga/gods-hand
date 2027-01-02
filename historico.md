# Histórico de Ávora

Registros das entregas e revisões nas respectivas datas. Os números antigos e as pendências da época foram preservados. Consulte o [backlog ativo](backlog.md) para saber o que falta hoje.

## Revisão e teste pesado da rodada da vida (2 jan)

Feita por quem não escreveu o código, no ramo `claude2/verificacao`. Cada erro tem um caso que falhava antes (`revisao_test`). Nenhum número de equilíbrio mudou.

- **Erros consertados:** pedra que a obra não quer mudava de tamanho ao sair da esfera; pilha salva no meio da descida em cima de uma casa ficava presa dentro dela; quem conversava com alguém que morreu longe da câmera dava erro a cada quadro; em vila com mais de 60, o que estava aceso sumia e a conta de quem está longe parava no meio; ruas vizinhas da parte demolida mudavam de desenho ao abrir o save; a vila comia da carga do Tutu e a reserva dele ficava maior que a pilha.
- **Pedidos do Jean no caminho:** na borda da área a roda da Gravidade vale inteira, também pro lado de fora; trigo e comida não sobem mais.
- **Peso:** com todos inteiros, 1 ferido em 10 ou a esfera cheia, igual à b139f49 dentro da variação da medida. Com a vila inteira ferida o que pesava a mais caiu pela metade (turmas em `vida.atualizar` e barras sem montar o nome da arte a cada quadro).
- **Partidas malucas** (`maluca_sim`) e medidor (`peso_sim`) ficam em `godot/tests/`; como rodar em [como testar](testes/como-testar.md).

## Visual da Gravidade e ícones dos milagres (2 jan)

Arte aprovada do GPTÉCO (ramo `arte/milagre-gravidade`, 39e682c) no lugar do provisório. Nenhuma regra nem número do milagre mudou. Como usar em [guia](guia-sistemas.md#gravidade).

- **Esfera:** núcleo escuro com a beira clara, ramo que cresce por baixo pelos dois lados, casca que se abre em folhas de 6 a 8 s e luz que se apaga no último 0,3 s. Um quadro só, de frente pra câmera: o aro tem a mesma abertura com a câmera alta ou baixa.
- **Chão:** roda de quatro arcos, com uma folha em cada, que segue ladeira, praça e a terra dos lotes. Trocou a roda comum só neste milagre.
- **Fios:** no máximo dois, no que entrou por último; no tronco, dois na base, na frente dos galhos baixos.
- **Cores** de equilíbrio, Aurora e Eclipse, na mesma passagem da Cura. A curva de filme do jogo lavava o lilás: `tinta_exata.gdshaderinc` desfaz isso só nestes três shaders.
- **Mão:** palma pra cima, como estava, com os dedos mais em concha. Palma pra baixo, como na arte, tapa a esfera na câmera do jogo; fica pra fase da mão de madeira.
- **Escolhas:** com o aro cheio as folhas se tocam no alto, como manda o texto da arte (na prancha elas ficam dos lados). Escolhida e ainda fechada, a esfera é menor (60%) e a roda já aparece, como na Chuva.

## Vida, Cura, Gravidade e bugs juntos na main (2 jan)

- Juntados `claude2/gravidade` (já com vida e cura), `claude2/bugs` e `claude2/simulacao` em cima da b139f49. Só este arquivo deu conflito; nenhum código precisou de conserto.
- Teste novo, `vida_no_patio_test`, com o que os ramos não tinham visto juntos: mancando e exausto na creche e na Pedreira com vizinho colado; morte entrando, dentro e saindo do pátio; quem cuida morre e outro assume; esfera em cima do pátio; fruta puxada; viúvos por dano que juntam as famílias; save com dano, fogo, névoa e esfera cheia.

## Gravidade (2 jan)

Regras em [planejamento](planejamento.md#vida-mal-e-combate-2-jan); como usar em [guia](guia-sistemas.md#gravidade).

- Quarto botão, 100 de fé. Esfera na mão, limites, recurso e gente separados, depósito, arremesso, arranque de árvore, lugar sem muda por um dia e save. Com 300 pessoas e 60 pilhas na ilha, bem menos de 1,5 ms por passo na nuvem.
- **Escolhas do Claude onde a regra não dizia:** a fé só sai quando entra o primeiro; os 8 s são de relógio, iguais a 3x; idoso sobe, conta como adulto; a pedra solta vale os 20 dela e enche a esfera, mesmo a pesada demais pra mão; com a mão em cima de um tronco, o resto em volta espera; árvore deitada não sobe; vale muda também, pelo que ela tem de madeira; o lugar vedado tem 3 m de raio; solto parado numa obra, armazém ou celeiro, entrega; gente solta parada ganha o ofício do lugar, menos o de reprodutor; salvo no meio, tudo volta pro chão de onde saiu e a fé não volta.

## Milagre da Cura (2 jan)

Regras em [planejamento](planejamento.md#vida-mal-e-combate-2-jan); como usar em [guia](guia-sistemas.md#milagre-da-cura-e-custo-por-milagre).

- Terceiro botão, 60 de fé; cada milagre passa a ter o preço dele. Névoa, sinal e ícone com a arte do GPTÉCO, num desenho só por névoa. Nascer leva uns 2 ms na nuvem, e 300 feridos dentro dela custam 0,7 ms por passo.
- **Escolhas do Claude onde a regra não dizia:** qualquer arranhão conta como ferido; a névoa não apaga fogo, então um adulto em chamas empata; quem está dentro de casa ou na mão, em cima da névoa, também cura; repetir a Cura puxa cada vez menos pro bem, como a chuva, com contador próprio; ela não dá a ajuda permanente que a primeira chuva útil dá; o broto fica na ponta dos dedos, porque no meio da palma a mão o tapava.

## Vida dos aldeões e do Tutu (2 jan)

Regras em [planejamento](planejamento.md#vida-mal-e-combate-2-jan); como usar em [guia](guia-sistemas.md#vida-de-aldeões-e-tutu).

- Um arquivo cuida de tudo: dano por uma função só, cura, morte pelo caminho da velhice, Tutu se recuperando e save. Com todo mundo inteiro não custa nada por quadro (0,001 ms com 300 moradores); com os 300 feridos ao mesmo tempo, menos de 1 ms.
- **Escolhas do Claude onde a regra não dizia:** força da pedrada de 30 pra cima e batida de 70 m/s no arremesso já dão o máximo; a cocada do Tutu, que derruba, conta como arremesso fraco (5); quem está caído leva o dano da bola mas não pega fogo; correndo em chamas ou fugindo, ninguém manca; o Tutu pega fogo por 4 s, também se cura sozinho (à toa 0,10%, soneca na grama 0,25%, Recanto 0,50%) e o fogo dele não machuca ele; quem morre de dano não gera recado.
- **Bola no centro, com a queimadura, em quem não está com a vida cheia.** A proteção dos 10 só vale a 100%:

| Vida antes | Criança | Idoso | Adulto |
|---|---|---|---|
| 100% | fica com 10 | fica com 10 | fica com 20 |
| 99% | morre | morre | fica com 19 |
| 90% | morre | morre | fica com 10 |

## Bugs pequenos (2 jan)

Tarefa 8 da fila da noite, só os 🟡 de "Bugs raros", um commit por bug, cada um reproduzido num teste antes (`bugs_test`, `quina_test` e `tronco_no_portao_test`). Saiu da main b139f49.

- **Quina na creche e na Pedreira:** com um vizinho na frente, o trecho entre a célula livre e a boca cortava até 2 m dele (prédio a 45°). Agora dá a volta pelo vão de 55 cm.
- **Tronco no portão:** qualquer tronco a menos de uns 3 m prendia as crianças (24 de 36 não entravam, 12 não dormiam em casa). Colado na boca do pátio, a pessoa passa por cima.
- **Parado na porta:** não era sorteio, era mudança de casa. Quem muda agora segue direto pra casa nova.
- **Viúvos com filhos:** o único adulto de uma casa muda levando as crianças, se todos couberem.
- **Demolição:** pilhas fora dos prédios vizinhos; a pedra da pontinha de 1 m volta ao chão; no meio do cruzamento o martelo marca um lado só.
- **Exausto de dia** sem vão até a porta dorme ali (5 de 18 cortavam casas). De noite segue entrando, de propósito.
- **Comida:** o primeiro celeiro tem 60 s pra receber o trigo que está no chão antes de contar fome; campo sem caminho é reconferido ao abrir e a cada 8 s; fruta guardada volta como fruta.
- **Save:** freio dos nascimentos, fração da pena e frutas guardadas, todos opcionais. Sem conseguir copiar o save antigo, não grava por cima.
- **Mão e física:** mira da entrega a 2 m também na quina; C e T com a copa na frente do Tutu; cartão dele com dois botões; pedra de cima para na altura de verdade da obra e do Tutu; grávida tira a carga da frente da barriga.
- **Teste ajustado:** a `pedreira_test` cobrava mãos vazias de qualquer carga onde o caso é sobre pedra; um mineiro levando madeira a derrubava.
- **Não se repetiram ou já tinham saído:** aura com a pilha apagada, malha da rua vizinha no save, câmera incompleta e reza sobreposta.

## Casas melhoradas e armazém nível 2 no menu Construir (2 jan)

- Casa popular e confortável em Moradia e armazém nível 2 em Armazenamento, cada um logo depois do básico e só depois de aprendido no Livro. Tudo é o da cópia: preço (17 madeiras; 17 e 7; 36 e 14), molde, tempo, save e demolição. A Pedreira nível 2 segue só no cinzel.
- O Livro passa a dizer os dois jeitos, construir pela aba ou usar o cinzel, com os dois preços.
- **Na main junto com o desenho das ruas (2 jan):** só conflitaram este arquivo e a tradução, reimportada com os textos das duas. Diff lido pelo Claude; falta o GPT revisar as duas.

## Escolher o desenho das ruas ao plantar (1 jan)

- **Três botões com a semente na mão**, com os ícones do GPTÉCO: Círculo (padrão, em toda ilha nova), Cruz e Livre. Clicar no chão planta com o escolhido. A prévia mostra as ruas que vão nascer e o pontilhado da área de 32 m.
- **Círculo:** quatro saídas que param num anel a 27 m do meio. A prancha tinha 29, mas ali o templo ficava com só 15% do lote dentro da área; a 27 cabem casa, armazém, celeiro e templo encostados por fora. **Cruz:** saídas até a borda e 50 m de graça pra puxar. **Livre:** nenhuma rua e 100 m de graça.
- **Água e ladeira:** a saída encurta, o anel abre, e o pedaço que nenhuma saída inteira alcança não nasce. Na região de plantar da ilha 1 o chão é manso e nada é cortado (400 pontos conferidos); os cortes foram testados em dez lugares fora dela.
- **Rua de graça:** conta em metros redondos, do começo da rua pra ponta; o trecho em que ela acaba sai inteiro de graça. Demolir nunca devolve pedra nem metro dela.
- **Vão consertado:** uma rua que chegava pelo lado de dentro de outra em curva ficava com um pedaço de grama antes de encostar. Valia pra qualquer rua do jogador.
- Plantar o Círculo leva uns 90 ms na nuvem; a conta da prévia, 0,8 ms e só quando a mão anda ou a câmera gira.

Jogador automático (`desenho_sim`, deus neutro, 40 min de partida nova), média das sementes 17, 42, 93, 5, 8 e 23. "Até o prédio": cada prédio longe da rede ganha uma rua até ele, e ele só gasta uns 21 m. "Tudo no começo": gasta os metros no minuto zero; no Livre refaz a Cruz.

| Desenho | Rua de graça ao todo | 1º celeiro (min) | 25 moradores (min) | Pedra por dia | Tempo andando, de quem está acordado | Andando em rua |
|---|---|---|---|---|---|---|
| Círculo | 244 m | 2,9 | 19,1 nas seis | 48 | 74% | 35% |
| Cruz, tudo no começo | 144 m | 3,2 | 19,1 em cinco, 31,2 em uma | 50 | 72% | 29% |
| Cruz, até o prédio | 144 m | 2,5 | 19,1 em quatro, 30,3 em duas | 46 | 73% | 28% |
| Livre, tudo no começo | 100 m | 3,6 | 19,1 a 20,1 em quatro, 30,3 em duas | 43 | 73% | 24% |
| Livre, até o prédio | 100 m | 2,9 | 19,1 em quatro, 30,3 em duas | 43 | 71% | 10% |

- **Nenhum é disparado o melhor**, e os metros ficaram em 0, 50 e 100. Os 25 moradores dependem de um nascimento que às vezes fica pra leva seguinte; aos 40 min todos têm 31 ou 32. O Livre tira uns 10% menos pedra que o Círculo, e dar mais metros não muda isso: com 150 m foi a 45, e a Cruz com 100 m ficou em 51 (3 sementes).
- O jogador automático não perguntava por armazém e celeiro numa ilha sem rua nenhuma, e no Livre punha duas casas antes. Corrigido no `animo_sim` antes de medir.

## Só estrada de ladrilho (1 jan)

- **Terra desligada por um interruptor**, sem apagar nada. O ladrilho vale desde o começo, com os mesmos números, e saiu do Livro da Criação. O menu Construir perdeu os dois cartões e a aba Caminhos.
- **Só se puxa do chão**, com a mão vazia, da praça ou de uma rua. Uma dica no canto diz isso até a primeira estrada ou o fim do primeiro dia.
- As quatro ruas do começo nascem de ladrilho, de graça.

### Prédio pega pedra antes da rua (1 jan)

- Ideia do Claude, aprovada pelo Jean. Enquanto um prédio ou uma melhoria espera pedra que ninguém está trazendo, a rua só usa o que passa disso, mesmo que ela tenha sido pedida antes. Carga que já saiu pra rua segue; a obra da bandeira continua na frente de tudo; prédio sem caminho não conta.

Simulado com o jogador automático (`ruas_sim`), partida nova, 115 m de rua pedidos no minuto zero, três dias. Cada coluna: terra → só ladrilho → ladrilho com prédio na frente. Tempos em minutos.

| Semente | Primeiro celeiro | Prédio parado sem pedra no estoque | Ruas prontas | Pedra guardada no fim dos dias 1, 2 e 3 | 25 moradores |
|---|---|---|---|---|---|
| 17 | 4,7 → 6,0 → 3,1 | 0,0 → 4,0 → 0,0 | 2,9 → 5,3 → 6,2 | 21, 59, 88 → 9, 53, 85 → 7, 47, 89 | 20,1 → 19,2 → 19,1 |
| 42 | 3,9 → 6,0 → 2,7 | 0,0 → 3,8 → 0,7 | 2,5 → 5,0 → 7,7 | 21, 57, 96 → 7, 48, 83 → 12, 59, 99 | 19,1 → 19,1 → 19,2 |
| 93 | 4,2 → 5,3 → 3,6 | 0,0 → 4,4 → 1,3 | 2,7 → 5,7 → 6,6 | 24, 65, 105 → 4, 54, 81 → 12, 53, 85 | 19,2 → 19,2 → 19,2 |

- **A primeira medida do ladrilho estava errada:** o jogador automático contava rua em obra como obra dele e deixava de pedir prédio até as ruas acabarem. O atraso de então misturava isso com a falta de pedra. Os números acima são os certos.
- **Vila pequena que enche de rua:** com 207 m pedidos no minuto zero, que é o que coube na área do começo, o celeiro sai aos 2,5 a 3,6 min e os 25 moradores aos 19,1 a 20,1. As ruas é que demoram, 20 a 24 min.

### Pedreira rendendo mais (1 jan)

- Alvo do Jean: uns 45 por dia no nível 1 e 70 no nível 2, com ela cheia. Nível 1: 50 s por bloco (eram 120), um por viagem. Nível 2: 85 s e três por viagem (eram 120 e dois). Vagas, preços, madeira e pedra solta não mudaram. Com os mesmos 50 s nos dois, o nível 2 daria 118.

Pedra por dia de jogo, antes e depois. "Ao lado" é `pedreira_sim`: vila pronta de 30, ela a 14 m do armazém, sem pedra solta, um dia de aquecimento. "Partida inteira" é `ruas_sim` com tudo ligado, 119 min com 115 m de rua no começo, só os dias em que ela ficou cheia quase o dia todo.

| | Antes, ao lado (1 semente, 2 dias) | Depois, ao lado (17, 42, 93; 3 dias cada) | Partida inteira (17 / 42 / 93) |
|---|---|---|---|
| Nível 1 | 23 | 44,7 / 44,3 / 44,3 | 41, 45, 44, 47 / 39, 39, 45, 48 / 39, 42, 45, 45 |
| Nível 2 | 48 | 71,7 / 71,7 / 70,7 | 69, 72, 72 / 70, 72, 72 / 70, 72, 72 |

- **Longe rende menos**, mais no nível 1, que faz uma viagem por bloco: a 25 m, 36 e 65; a 40 m, 28 e 64.

### Junção com a obra que não para ninguém e a creche com cuidador (1 jan)

- Caso novo `semente_test disputa`, com seis pedras na partida nova: a dica some quando se puxa a rua e não quando se põe prédio; o prédio recebe as quatro dele e a rua fica com duas; casa posta na frente de quem leva pedra, pra um e pra outro, faz dar a volta com a mesma carga. A conta da pedra fecha o tempo todo, nas sementes 7, 17 e 42.
- Os textos da creche passaram a dizer que ela só abre com alguém livre pra cuidar.

## Obra nova não para quem está andando (1 jan)

- Relato do Jean: uma fundação na frente de quem passava fazia todos pararem e largarem o que levavam, até quem ia pela rua ao lado. `rotinas.bloquear` mandava esperar todo mundo cuja rota cruzava a caixa reta do lote com 0,8 m de folga.
- Agora só conta quem passa pela forma de verdade do prédio, e ele dá a volta pro mesmo destino com a mesma carga e reserva. Sem caminho nenhum, solta a reserva na hora e leva a carga a outro lugar; de noite, sem destino, faz a pilha de sempre. Quem está dentro do lote sai com a carga na mão (antes largava uma pilha ao lado).
- Até 4 rotas refeitas por passo, os mais perto da obra primeiro. Salvar no meio refaz as que faltam.
- **Teste:** `desvio_test`, seis casos; cinco falham no código de antes.

## Barra de cima com guardado e limite (1 jan)

- Madeira, pedra e comida mostram guardado/limite, somando os armazéns ou celeiros prontos, e à parte o que está no chão. Sem prédio, só o número. O total que os outros sistemas usam não mudou.
- **Duas linhas** com armazém ou celeiro: entre a barra e a caixa da fé cabem uns 500 px, e "31/100 +12" com a comida e a população já passava disso numa linha só. Com números grandes seriam uns 690; em duas linhas, uns 370.

## Mineiros fixos, cama da noite, reza na varanda e cuidador (31 dez)

- **Pedreira:** as vagas têm dono (`m.pedreira`, `m.corte`) e se enchem sozinhas quando ela fica pronta, com os mineiros mais perto. Um fica sempre de fora; sem pedra solta, ajuda nela se houver vaga. Automático: um mineiro por vaga e um de fora (eram dois por vaga, e os segundos já não rendiam nada).
- **Cama:** solteiro escolhe ao anoitecer a cama livre mais perto; casal, grávida, criança e quem cuida dela vão pra casa da família, e quem é do casal e está a mais de 90 m dorme perto só naquela noite. Quem dorme fora deixa a própria cama livre, então ninguém com casa sobra.
- **Reza:** 18 lugares medidos no `templo.glb`; sem lugar, entram pela porta. Saem pelos degraus ou pela porta em qualquer caso.
- **Creche:** `m.cuida`, no lugar do adulto da planta. Só enfeita.
- **Save:** mesma versão, com campos novos opcionais (`visita.cama`, `creche.lugar` 10). `pessoa.pedreira` agora pede `corte`: save de antes com mineiro solto na pedreira é recusado.

| Medida, antes → depois | |
|---|---|
| Pedra por dia, 5 mineiros e a ilha com pedra solta | 126 e 23 → 76 e 84 (a solta dura mais) |
| Pedra por dia, sem pedra solta, com 5 ou 9 mineiros | 23 → 24 |
| 300 espalhados até 50 m da praça: metade dormindo / último | 45 s / 89 s → 15 s / 68 s |
| Idem até 90 m | 68 s / 120 s → 43 s / 99 s |
| Fé em 8 min com 30 e 90 livres | 242 e 644 → 275 e 702 |
| Quadro com 300 moradores, nuvem, sem placa de vídeo | sem diferença fora do ruído (uns 3 ms) |

## Campo de 7 m, cocô que aduba e quatro ruas no começo (31 dez)

- **Campo:** de 9,3 pra 7 m de lado (43% menos chão), com os mesmos 35 de comida, as 4 vagas e o mesmo trabalho: as três contas por m² subiram junto. Os quatro lavram a 1,4 m um do outro no mais perto (eram 2,0). A beira anda menos, então uma colheita com quatro levou 95 s em vez de 109 no teste.
- **Cocô do Tutu:** troca os 45 s de uma vez por 15% a mais de velocidade no que falta crescer, enquanto ele estiver ali, solto ou enterrado, em até 3 campos a até 10 m da beira. Nunca soma dois no mesmo campo: o segundo vai pros que estão sem. Solto dura meio dia e a chuva leva; enterrado, um dia. Sai do que está no chão, então o save não muda.
- **Quatro ruas:** ao plantar, saem da praça quatro de terra de 12 m, prontas, nos eixos dela. Encurtam de metro em metro onde a regra da estrada recusa (água, ladeira, área) e abaixo de 4 m não nascem. Sobem do chão no fim da cena. Demolir não devolve nada. As pilhas do começo andaram uns 3 m pro lado, pra sair da rua da frente.
- **Save:** mesma versão. Os antigos abrem, com os campos encolhidos no lugar e sem as ruas novas.

| Simulação, antes → depois | Partida nova (12 sementes) | Vila de 150 (2) | Vila de 300 (2) |
|---|---|---|---|
| Comida guardada, média | 118 → 121 | 415 → 472 | 202 → 299 |
| Moradores por agricultor | 5,8 → 5,9 | 6,1 → 6,1 | 6,4 → 6,1 |
| Comida em zero | nunca → nunca | nunca → nunca | 340 s → 102 s |
| Campos no fim | 4,3 → 4,3 | 30 → 31 | 47 → 51 |

Vitória aos 51 min antes e 47 depois, em média; 46 é o comum nas duas, e menos partidas atrasam uma leva de nascimentos. As vilas prontas rodaram 40 min e dobraram de tamanho (305 e 612 no fim); a fome de 300 já existia, com 5 celeiros pra essa gente toda. Adubo: 8,5 vezes por partida nova (17% do tempo de crescer e esperar), quase nada na vila grande, que tem um Tutu só.

## Atalhos na tela e barra do bem e do mal em teste (31 dez)

- **Atalhos** (Jean: "tem umas opção aqui que n serve pra merda nenhuma"): ficam 1 Vila, 2 Tutu (era o 3) e L Livro. A câmera da casa e a da árvore saíram do código, V nunca fez nada, e B continua abrindo o Construir. O recado de C e T com o Tutu fora da tela agora fala da tecla 2. Demolir e Melhorias têm botão na barra de baixo, e Priorizar sai do clique na obra: nenhum dependia dessa lista.
- **Barra arrastável:** nasceu num atalho de teste à parte e, em 1 jan, passou a valer em todo jogo aberto pelo Godot (`OS.is_debug_build()`), nunca no executável de venda; o `Testar-bem-e-mal.cmd` saiu. O valor arrastado mora em `deus.arrastado` e só `porcento()`, `fracao()` e o texto olham pra ele; `alinhamento`, as contas e o save ficam com o de verdade. Árvore, construções, praça, céu e borda da área viram na hora.

## Pegar com a mão inteira (31 dez)

O Jean clicava com a mão em cima de uma pilha e ela puxava o mapa: só valia o ponto do mouse, que é a ponta do dedo do meio. Ele decidiu: vale tudo entre o começo da palma e a ponta dos dedos, em qualquer ângulo, e com dois ganha o mais central.

- **Área:** sai da malha da palma e dos ossos dos dedos, projetados na tela a cada quadro. O pulso fica fora.
- **Conferido** em 20 combinações de ângulo e distância, com o alvo na palma: 20 de 20 pra aldeão, pedra, pilha e árvore. Só com o dedo seriam 13, 9 e 11 nos três primeiros.
- **Ordem:** quem está à vista, depois o mais central. Nada de trás de prédio ou morro. Tutu, mural, Casa de Ofícios e trigo no ponto com o dedo em cima ficam com o clique deles.
- **Consequência:** com um aldeão aceso na palma e o dedo numa casa, o clique pega o aldeão em vez de copiar a casa.
- **Custo:** com 300 moradores em volta, 0,37 a 0,49 ms por quadro no processador da nuvem (era 0,17 a 0,19).
## Ladrilho antigo da praça, a copa que sumia e a troca de longe (31 dez)

- **Praça:** o Jean preferiu o piso de antes do chão florestal. Voltaram o mosaico das seis faixas ouro e turquesa e as cores da pedra, na praça e nas ruas de ladrilho, que usam a mesma. As plantas e a terra das estradas ficaram. Saiu `faixa_da_praca.res`.
- **Árvore pelada** (print de 30 dez, dia 2): a copa de perto some e a de longe aparece a 58 m, mas o Godot mede até o meio da caixa de cada malha, e os dois meios ficam a 10 cm um do outro. Com a câmera parada nesses 10 cm, nenhuma aparecia; a sombra, que é outra peça, continuava no chão, como no print. Reproduzido na tela (6 de 1.440 vistas sem folha, 3 sem flor). Agora as duas têm a mesma caixa: zero em 1.440, e a `desejos_test` varre 48 mil posições de câmera.
- **Casas que mudavam de cara** (prints de 30 dez): a versão de longe da arte tirava nervura do telhado, grade da janela e flores, e entrava a 41 m nas casas e a 83 m nos outros prédios (em 1080p; mais perto em janela menor). Comparadas de perto e de longe a 40, 60, 80, 100 e 130 m: a 60 e a 80 ainda se via em quase todas; a 100 a casa tem uns 45 pontos de largura e a diferença é pequena. Ficou 100 m para todas. A copa da Árvore dos Desejos trocava a 58 m com as folhas dobrando de tamanho: também foi pra 100. A mata já troca a 118 m e ficou.

| Cidade cheia, 300 moradores, 1080p, mil triângulos (tela + sombra) | Antes | 60 m | 80 m | 100 m | Nunca troca |
|---|---|---|---|---|---|
| Câmera a 32 m | 1.564 | 1.835 | 1.865 | 1.865 | 1.865 |
| Câmera a 60 m | 1.888 | 2.032 | 2.199 | 2.302 | 2.302 |
| Câmera a 92 m | 1.577 | 1.577 | 1.680 | 1.848 | 2.043 |
| Câmera a 130 m | 954 | 954 | 954 | 954 | 1.282 |

Na pior vista, 22% a mais que antes. Desenhos iguais em todas, e a simulação não muda. Falta a placa de vídeo: `Comparar-casas-de-longe.cmd` mede as quatro distâncias no PC do Jean. Ainda diferem de longe, à espera da arte: Casa de Ofícios (fundo sem ripas e janelas), pedreiras (rocha toda de uma cor), Recanto (palha e folhas da beira), creche (vãos entre os arcos), confortável (porta e nervuras), popular (nervuras e porta) e armazém 2 (nervuras).

## Visual florestal: todas as construções (31 dez)

Modelos do GPTÉCO, ramo `arte/florestal-construcoes` (`447355b` a `a14fa2c`, e a creche em `437d15c`), sem redesenho. Com eles não sobra construção no visual antigo.

- **O que entrou:** Armazém 1 e 2 com o telhado fechado, celeiro, santuário, totem, poço, mural, Casa de Ofícios, Pedreira 1 e 2, Recanto do Tutu e a creche da Lagarta, com abrigo, cinco berços, dez lugares e rotas novas.
- **Peso**, mesma vila da nuvem com uma de cada, antigo → florestal: vista normal 1.199 → 1.137 mil triângulos e 912 → 857 desenhos; do alto 862 → 803 mil e 764 → 698; longe 564 → 477 mil e 604 → 559. Falta a placa de vídeo.
- **Criança enterrada na ladeira** (print do Jean de 30 dez): era do jogo, não do modelo. O prédio sobe na base de pedra e quem entrava no pátio seguia andando no chão da ilha, até 0,9 m abaixo. Agora creche, Pedreira e Recanto têm piso próprio pra quem anda.
- **Criança que chegava e ia embora:** numa esquina reta fora da grade, quem cortava a curva parava em cima do destino sem contar que tinha chegado. Um centímetro de folga resolveu, e vale pra todo mundo que anda.
- **Ajustes na conversão:** piso da Pedreira 4,6 cm acima do zero; chão e rocha fora da linha do dourado, que no Eclipse ficavam vermelhos.

## Casa nivelada pela rua, sem laje de pedra (30 dez)

O Jean viu uma casa quase sem desnível ganhar uma laje de pedra, e aprovou nivelar pela rua, terra com grama no que sobrar e pedra só em ladeira.

- **Causa:** o chão colado na rua não muda (regra de 22 dez, pra grama não engolir a rua) e a malha tem 1,64 m, então metade do lote de uma casa ficava presa; qualquer sobra acima de 10 cm virava base de pedra. Em ruas sorteadas pela ilha, 73 de 123 casas em desnível leve ganhavam pedra, e 31 de 43 armazéns.
- **Agora:** nenhuma no leve. O prédio fica no ponto mais alto do chão preso do lote, e a terra desce macia até o chão em volta (`aterro.gd`). O vão continua existindo (metade das casas até 12 cm, 90% até 36 cm), porque a rua desce ao longo do lote; em armazém numa rua bem inclinada ele passa de 1 m e vira um barranco de grama.
- O caminho da porta e os pés dos aldeões sobem com a terra. Estrada, lote novo e física seguem no chão da ilha.

## Folga em volta da área de influência (30 dez)

O Jean mirou uma pedra colada na linha por fora e não dava pra pegar; também quis construir com um pouco mais da metade pra fora.

- **Mão e milagres:** 5 m além da linha, pra pegar, soltar, copiar, colher e lançar. O brilho e o recado seguem a mesma conta, e a mão cheia para nesses 5 m. A linha não mudou de lugar.
- **Construção:** basta um quarto do lote dentro (antes, o centro). Conferido com casa, armazém e templo em 24 rumos, girados. Estrada e campo ficaram como estavam.
- **Custo:** 0,13 ms por quadro no processador da nuvem, só com o molde em cima da linha.

## Chão florestal: plantas, ruas e praça (30 dez)

Arte do GPTÉCO, ramo `arte/ilha-florestal` `5c877f1`, sem redesenho.

- **Plantas:** margarida, lavanda, samambaia, moita e cogumelo no lugar das flores e moitas feitas em código. 44 flores e 12 moitas por setor de 16 m (eram 60 e 10), pro mesmo peso; 40% maiores que na arte, porque a margarida sumia na distância normal. A da chuva é a margarida, na cor que o save já guardava.
- **Praça e ladrilho:** ficou a pedra em relevo. A textura chapada foi posta no jogo pra comparar e de perto parecia papel; da arte vieram as cores. As oito folhas de mosaico entraram no lugar das seis faixas ouro e turquesa e seguem o alinhamento: azul no meio, ouro que acende no bem, pedra negra com nervura em brasa no mal.
- **Terra:** a textura dele, um pouco mais escura.
- **Peso**, mesma cena da nuvem, antes da mata → agora: vila 981 → 965 mil triângulos; praça de perto 1.029 → 1.027 mil; desenhos iguais. Falta a placa de vídeo.

## Mata florestal: quatro árvores e a pedra (30 dez)

Modelos do GPTÉCO, ramo `arte/ilha-florestal` `ed938fe`, sem redesenho; o Jean pediu que ele modele tudo e o Claude só ponha no jogo. Mesmas caixas de medida das de antes, então pegar, arremessar, cair, cortar e rebrotar seguem iguais.

- **Peso**, mesma cena da nuvem em 1080p, antes → depois: vista de abertura 647 → 638 mil triângulos; vila 1.013 → 1.007 mil; do alto 683 → 679 mil; longe 497 → 479 mil. Desenhos iguais. Cada folhosa tem 888 triângulos (eram 676), o pinheiro 894 (eram 528), a pedra 444 (eram 504) e a versão de longe uns 194. Falta a placa de vídeo.
- **Integração:** cor do vértice linear passada pra sRGB e os claros segurados, como nas construções (a pedra estourava em branco no sol); a versão de longe entra uns 100 m da câmera, porque a 55 m a troca do tronco aparecia.
- **Com o GPTÉCO:** o tronco é aberto embaixo e aparece com a árvore deitada (o jogo escurece o oco); no `Longe` o tronco sai mais escuro e inclinado que o de perto. A estrela no alto de cada bola da copa só aparece de cima e a menos de uns 20 m.

## Visual florestal: as três casas e o templo (30 dez)

O Jean viu a vila de teste dentro do jogo (21 casas, templo e praça, lado a lado com a de antes) e escolheu: "Gostei vamos trocar". Modelos do GPTÉCO, ramo `arte/florestal-teste` `13e4d38`, sem redesenho. O resto segue antigo até o modelo de cada um chegar ([lista](planejamento.md#visual-florestal)).

- **Peso**, na mesma cena da nuvem, antes → depois: vista normal 800 mil → 759 mil triângulos e 629 → 590 desenhos; de perto 851 → 812 mil e 536 → 513; do alto 695 → 645 mil e 597 → 543. Os quatro prédios somam 4 materiais (eram 15). Falta a placa de vídeo.
- **Consertos da integração:** cor do vértice linear passada pra sRGB; caixa sólida da casa cortada no lote, porque o beiral punha a porta da confortável dentro dela; os vidros do templo acesos a noite toda.
- **Cor pelo alinhamento** (mesmo dia, "Pode"): as construções florestais vão do Equilíbrio à Aurora ou ao Eclipse junto com a Árvore. Nenhum desenho a mais e 0,02 ms por mudança, no máximo umas quatro por segundo.
- **Consertos do GPTÉCO** (`f822d59`, `57897ca`), conferidos no jogo: a janela da popular acende também de longe, o canto da confortável não fica mais serrilhado e o telhado dela na Aurora puxa pro amarelo e se separa da grama.

## Revisão do Claude de 30 dez

`8935486`, `b6e85d6`, `b7e650b`, `30ad20d`, `61d04f1`, `35ee56c` e `b190cad` aprovados e juntos na main. Cada teste novo falha sem o conserto dele. A mais, 80 saves com o Tutu carregado (dois depósitos, armazém em reforma, celeiro, destino demolido): vagas e material iguais ao reabrir, e a entrega fecha a conta.

🔴 corrigido, da `8935486`: a caminho do novelo ou do peixe, com a rota zerada por uma obra e a entrada do Recanto fechada, `recanto.desistir()` deixava o `jeito` escolhido. Como `a_toa()` agora olha o `jeito`, o Tutu não atendia chamado, não cochilava e não socorria até conseguir entrar de novo ou reabrir o jogo (com o Recanto demolido, só reabrindo ou erguendo outro). Caso `brinquedo_fechado` no `tutu_ajudar_test`.

## Reserva de entrada do Tutu ao abrir a ilha

O save guardava a pilha nas patas, mas esquecia o destino e só voltava a procurar vaga no passo seguinte. Agora restaura o depósito e a reserva na abertura. Em `ajuda_tutu_test pedra_e_save`, as 29 pedras e 5 a caminho voltam iguais e a entrega deixa 34 no estoque e nenhuma a caminho.

## Três correções de jogo

Ao demolir um dos dois santuários ou totens que contam, outro pronto do mesmo tipo herda a contribuição sem repetir o prêmio. A creche confere a rota para a matrícula e o desconto, inclusive por irmão. Demolir durante o cálculo da borda descarta a textura pendente.

## Ajustes do Tutu após cad8d3c

O brinquedo reserva o Tutu desde a escolha do jeito. Na grama a chuva só impede ou interrompe a soneca a menos de 14 m. A prioridade da primeira tentativa de comer alguém começa em hora sorteada entre o entardecer do segundo dia e o fim do amanhecer do terceiro. O save guarda a hora em `cidade.tutu_primeira_em`.

## Brinquedos, cocô na porta, sorteio por tipo e soneca (30 dez)

Jean, jogando: "no livro do tutu não tem as interações com os brinquedos", "cagar na casa de aldeão", "a palavra livrinho é muito podre" e "o tutu atualmente só dorme a noite". As regras, no guia: [vida à toa e Aprendizados](guia-sistemas.md#vida-à-toa), [cocô](guia-sistemas.md#cocô), [sorteio](guia-sistemas.md#hábitos-e-ensino). Save com campos novos, todos opcionais.

**Simulado** (`tests/tutu_sim.gd`, 16 sementes de 100 min, com milagres, por dia de jogo, antes → depois):

| Ato | Antes | Depois |
|---|---:|---:|
| Brincar com gente | 1,92 | 2,11 |
| Obra, madeira, pedra e comida, somados | 7,67 | 7,38 |
| Jogar gente longe | 2,20 | 2,20 |
| Comer gente | 0,48 | 0,49 |
| Enterrar, comer e jogar cocô, somados | 1,34 | 1,27 |
| Cocô na porta | 0 | 0,60 |
| Milagres (chuva e fogo) | 0,91 | 0,92 |

Vitória em média 51,2 → 52,4 min (8 e 10 das 16 perdem uma leva de nascimentos, dentro do acaso), felicidade 60,7 → 61,7, ninguém passou fome.

- **O sorteio por tipo não muda o ritmo:** em 1,5 milhão de sorteios, cada ação saiu igual ao sorteio antigo, dentro do acaso. O teto por tipo só segura quando entrarem ações novas.
- **O cocô na porta é um a mais no dia,** e não o do dia: se gastasse, sobraria menos pra jogar em aldeão, e o Jean pediu pra não mexer nesse. Jogar, somando os três lotes de partidas, ficou em uma vez a cada 4 dias, como antes.
- **A soneca devolve o tempo,** pra os atos por dia não caírem: o que ele dormiu corre em dobro na espera do próximo ato.
- **Quatro testes dependiam da sorte** e agora não mais (`avora_test`, `inclinacao_test`, `oficios_test`, `tutu_ajudar_test`): um sorteio a mais no começo do dia mudava onde o Tutu estava. O `inclinacao_test` e o `oficios_test` já falhavam na main com outras sementes; no `avora_test`, a árvore caía a menos de 4 m do Tutu e ele comia.
- **Escolhas do Claude:** 5 a menos de felicidade na casa; casa a até 45 m; no máximo 200 s de soneca por dia; abas com desenho (casinha e novelo).

## Mão em cima do mouse (30 dez)

O Jean jogou com a câmera deitada: a mão aparecia em cima da casa e o cinzel não pegava nela. A escolha já usava o mouse; quem mentia era o desenho, porque a mão subia reto por cima do telhado (`acima`) e pairava 1,7 m acima do chão. De cima não se nota, deitada ela saía longe do mouse.

- **Agora** ela vem pela linha do mouse à câmera e encosta na frente da primeira coisa que está ali ([guia](guia-sistemas.md#a-mão-em-cima-do-mouse)). Em 668 lugares por ferramenta (6 inclinações, 4 distâncias), menos de 1 ponto de tela de diferença. No martelo o contato passou a ser a cabeça.
- **Segurando algo** continua subindo reto: a queda sai de onde o objeto está, e vir pra câmera mudaria o lugar dela. Se a mão se afasta do mouse, o cursor aparece no lugar da queda.
- **A escolha também errava** em dois casos com a câmera deitada, corrigidos: gente e pedra escondidas atrás de um prédio acendiam (e o Tutu abria o cartão), e o cinzel e o martelo pegavam a casa escondida atrás da copa da Árvore dos Desejos.
- **Custo** com 300 moradores, no processador da nuvem: mão 0,11 → 0,14 ms por quadro, escolha 0,14 → 0,18 ms.
- **Sobra:** com a câmera quase no chão e uma árvore do lado, em uns 3% dos lugares o punho do cinzel ou do martelo ainda encosta nela.

## Tutu come gente mais cedo (29 dez)

Jean, jogando: "já tô no dia 3 e até agora nada do Tutu comer 1 aldeão". Vontade de nascença de 0,04 pra 0,12, a primeira vez garantida do entardecer do dia 2 em diante, e ele pega gosto se ninguém corrige. As regras, no [guia](guia-sistemas.md#comer-gente). Save igual.

**Simulado** (`tests/tutu_sim.gd`, antes → depois):

| Partidas | Primeiro | Comidos por partida | Vitória, em média | Moradores no fim | Medo do Tutu |
|---|---:|---:|---:|---:|---:|
| Sem ensinar, 80 min (16 sementes) | quase nunca → 23 a 33 min | 0,5 → 1,5 | 48,8 → 52,0 min | 62 → 60 | 7 → 9 |
| Ensinando o bem, 80 min (4 e 6) | metade não teve → 24 a 33 | 0,5 → 1,5 | 49 → 52 | 62 → 60 | 2 → 3 |
| Ensinando o mal, 80 min (4 e 6) | 38 a 61, uma sem → 32 | 1,2 → 1,8 | 51 → 50 | 60 → 60 | 31 → 36 |
| Sem ensinar, 160 min (2 e 4) | 88 → 23 a 32 | 1 → 4 | 52 → 54 | 179 → 176 | 10 → 11 |

- **A vitória continua entre 46 e 58 min**, mas 5 das 16 partidas perdem uma leva de nascimentos e ganham uns 10 min depois: o jogador automático chega aos 40 moradores bem na conta. Ninguém passou fome.
- **0,25 e 0,35 testados:** quase o mesmo tanto, porque quem segura é o um por dia. Ficou 0,12.

## Frutas das árvores desligadas (29 dez)

Pedido do Jean: a fruta "tá mais me atrapalhando do que ajudando". Uma chave só, `mata.da_fruta`, e o código fica guardado ([guia](guia-sistemas.md#mata-que-rebrota-e-frutas)). As 7 frutíferas continuam na ilha, agora como árvore comum.

**Simulado** (16 partidas com e 16 sem fruta, 60 min cada): nenhum minuto sem comida nem de crise dos dois lados. A menor reserva do começo é a mesma, 46, e na média da partida o celeiro anda com 134 de comida, no lugar de 144. Templo aos 11,5 min nas duas. Os 40 moradores e a vitória vêm entre 46 e 58 min como antes; a média foi de 48,8 pra 50,7, dentro do vaivém de uma leva de nascimentos que já existia. Sem compensação. Já junto com o Tutu comendo gente mais cedo, 6 partidas: nenhuma fome, e a vitória aos 56 min em 5 delas (46 na outra), ainda na faixa de sempre.

## Construir em seis abas (29 dez)

Pedido do Jean, nomes fechados com o GPTÉCO: Vila e Vegetação viraram Moradia, Produção, Armazenamento e Comunidade; Fé e Caminhos ficaram. Cada aba ganhou um desenho no estilo do Livro, a descrição comprida quebra em duas linhas e o Livro diz a aba certa de cada construção. Save igual.

## Modo Melhorias com o cinzel (29 e 30 dez)

Jean, jogando: a janela perguntava em cada prédio, mesmo com "não perguntar". A ideia dele, fechada com o GPTÉCO: um botão Melhorias, uma ferramenta na mão e os prédios brilhando. As regras, no [planejamento](planejamento.md#modo-melhorias-29-dez); como funciona, no [guia](guia-sistemas.md#modo-melhorias-o-cinzel).

- **Modelo:** `cinzel.glb` do GPTÉCO (ramo `arte/cinzel`, 04b8dfa), sem mudança.
- **Saíram** a janela (`painel_melhoria.gd`), "não perguntar novamente" e as três opções dela.
- **Custo do contorno** na cidade cheia, com 52 prédios brilhando: 4 chamadas de desenho a mais, uns 10% de triângulos a mais e 0,12 ms por quadro no processador da nuvem. Falta a placa de vídeo.
- **Escolhas do Claude:** tecla N; botões da barra um pouco mais estreitos, pra caber em 1280; a prévia espera 0,1 s com a mão parada e fica enquanto o mouse está na faixa; a mão fica de lado e o cristal é quem aponta; cancelar devolve também o que a obra já tinha gasto, em pilhas do lado do prédio.
- **Cancelar conferido** 40 vezes em horas diferentes da obra, com carga no caminho, reserva, bandeira e o Tutu levando e erguendo: o total de material nunca muda.
- **Revisão do GPTÉCO** até 17ac8c6, aprovada sem 🔴. Os dois 🟡 do cinzel saíram em 30 dez: girar a câmera e soltar no mesmo lugar não guarda mais a ferramenta, e trocar de janela no meio do clique não puxa o mapa depois.

## Construtor avançado em qualquer prédio (29 dez)

Jean, jogando: com um armazém, várias casas e uma pedreira em obra, o Tutu entregou a última pedra do armazém e foi buscar madeira pras casas em vez de erguer ele. A regra só valia pra casa. "Pode fazer" no mesmo dia. As regras, no [guia](guia-sistemas.md#ajuda-e-construtor-avançado).

- **Ergue qualquer prédio e reforma** com o material completo, a da bandeira primeiro e depois a mais perto. Estrada e campo não. Mesma força de seis construtores.
- **Reage na hora quando trabalha pra vila:** indo buscar algo de patas vazias, larga a viagem; carregando, entrega e emenda sem o respiro. Cansado ou irritado, continua descansando.
- **Livre,** o chamado é o mesmo, com os prédios novos. Prédio grande ainda esperando material não prende a ajuda dele no resto.
- **De quebra:** obra em que ele não consegue chegar sai da escolha por 90 s, senão ele insistiria nela a cada segundo.
- **Simulado** (`tests/tutu_sim.gd`, 60 min, Construtor avançado desde o começo, antes e depois):

| Partidas | Vitória | Obras que ele ergueu | Parte do martelo que é dele | Tempo médio de uma obra |
|---|---:|---:|---:|---:|
| Sempre trabalhando (6 sementes) | 46 a 58 → 46 a 57 min | 3 a 6 → 8 a 11 | 8% → 37% | 118 → 101 s |
| O mesmo, seis obras de uma vez (3) | 46 a 57 → 46 a 57 | 4 ou 5 → 11 ou 12 | 9% → 39% | 155 → 137 s |
| Livre (3) | 56 a 57 → 46 a 57 | 0 a 3 → 5 ou 6 | 2% → 13% | 127 → 114 s |

  A vila não cresce mais rápido: quem segura são os nascimentos e o material. Nenhum minuto sem comida. O que muda é o construtor, que tem menos martelo quando o Tutu trabalha.
## Área menor e borda sempre à vista (30 dez)

O Jean jogou: a borda ficou bonita, mas longe demais da vila, e só dava pra achar ela procurando.

- **Raios novos:** praça 32 m (era 55), construção pronta 14 (18), santuário e totem 20 (24), templo 24 (28). O GPTÉCO sugeriu 35 na praça; ficou 32 porque nenhum começo travou.
- **Simulado** com a praça em 8 lugares: as mesmas partidas de antes, 40 moradores em 46 a 58 min, com todos os marcos. As 3 cargas saem só com o que a mão alcança de verdade, no lugar mais pobre também.
- **Começo medido** em 18 posições: 3 a 8 árvores e 0 a 3 pedras ao alcance, e mais de 100 lugares livres pra qualquer prédio.
- **Campo na beira** (Jean, no mesmo dia): com um pedaço do lote dentro da área já dá pra plantar, copiar e colher inteiro. Recusado por ele: o campo empurrar a borda uns 10 m.
- **Borda sempre à vista:** só o fio, a 40% da força cheia de dia e 28% de noite. O combinado era 15% e 8%, mas na imagem ela sumia na grama.
- **Custo:** 2% a mais no quadro desenhado pelo processador da nuvem, que é o pior caso; no processador do jogo, 0,12 ms com 72 círculos. Falta a placa de vídeo.

## Área de influência da mão (29 dez)

Pedido do Jean: a mão pegava coisa e lançava milagre na ilha inteira. Regras fechadas com o GPTÉCO e com o Jean no mesmo dia. Como funciona, no [guia](guia-sistemas.md#área-de-influência); a decisão, no [planejamento](planejamento.md).

- **Tamanhos aprovados, mantidos:** praça 55 m, construção pronta 18, santuário e totem 24, templo 28. Só vale o que encosta na praça, direto ou por outra construção.
- **Começo medido** com a praça em 18 pontos e 17 pedras: 22 a 31 árvores e 10 a 14 pedras ao alcance, com mais de 130 lugares livres pra qualquer prédio. Nenhum começo trava.
- **Simulado** (`equilibrio_test`, praça em 8 lugares): todas as partidas chegam a 40 moradores, em 46 a 58 min. Em 4 desses lugares a mesma partida sem o limite deu números iguais.
- **Custo** com 72 círculos, no processador da nuvem: 0,17 ms por quadro enquanto a borda muda, no pior quadro 1,8 ms. Falta a placa de vídeo.
- **Escolhas do Claude:** a fé da bola que passa da borda é gasta; árvore de fora vira arrasto do mapa e só o clique parado avisa; estrada para na borda em vez de ficar vermelha; a borda acende por uns 2 s quando cresce; canto entre dois círculos enche até 2,5 m, na regra e no desenho.
- Save igual: a área é refeita das construções ao abrir.
- **Prévia do território** (sugestão do GPTÉCO, aprovada pelo Jean no mesmo dia): com o prédio na mão, a área que ele traria aparece com a luz da borda mais transparente. A pergunta por quadro custa 0,02 ms com 89 círculos e 57 construções soltas, no processador da nuvem.

## Livro em abas, marco das cargas e 17 pedras (29 dez)

Pedidos do Jean jogando: a Pedreira nível 2 aparecia à venda sem a Pedreira, a lista de compras estava bagunçada, plantar 5 árvores não ajudava em nada e faltava pedra na ilha.

- **Livro:** abas Construções, Melhorias e Tutu, aprendido no fim, bolinha onde dá pra gastar. Melhoria espera o prédio dela, por regra tirada dos dados. [Guia](guia-sistemas.md#essência-marcos-e-livro).
- **Marco:** "Levar 3 cargas pro estoque com a mão" no lugar de "Plantar 5 árvores", mesmos 5 de Essência; o total segue 120. Num save de antes, o marco novo aparece por cumprir.
- **Pedras:** partida nova com 17 (340 unidades), eram 12. Conferidas com a praça em cinco lugares: apoiadas e com caminho (`comeco_test`, caso `pedras_da_ilha`).
- Save: `cidade.cargas` no lugar de `cidade.plantadas`, e a marca `levada` na pilha de comida que já esteve no celeiro.

## Cartão do Tutu (29 dez)

Pedido do Jean jogando: o menu em cima do Tutu ficava ruim de clicar em vários ângulos, e "Só ajudar" não dizia nada pra quem começa. Fechado com o GPTÉCO e aprovado pelo Jean no mesmo dia. As regras, no [guia](guia-sistemas.md#cartão-do-tutu).

- **Nomes:** "Pôr pra trabalhar", "Dar folga" e "Trabalhando pra vila" no lugar de "Só ajudar", "Deixar livre" e "Só ajudando".
- **O menu virou cartão fixo**, embaixo à direita, e o Tutu não para mais com ele aberto. C e T, contorno dourado na hora de ensinar e a olhadinha.
- **Escolha do Claude:** com algo na mão a tecla ensina, mas a mão não vai até ele, senão levava a árvore junto. O tempo da lição é curto demais pra recusar.
- **"À vista" conta o que está na frente:** só o quadro da câmera deixava ensinar com ele atrás da Árvore dos Desejos, visto numa imagem.
- **Aviso do meio** chega pro lado quando encostaria no cartão. Conferido em 1280 × 720, 1920 × 1080 e 1280 × 960.
- **Recusados:** retrato do Tutu no cartão (a carinha já faz isso; fica pro modelo novo) e carinho e tapa por gesto do mouse.

## Tutu solto, rodada 5 (29 dez)

Chuva e Fogo do Tutu, a última rodada da [ideia 34](ideias/34-tutu-natural.md#7-milagres-do-tutu). As regras, no [guia](guia-sistemas.md#milagres-do-tutu). Junto, dois achados do GPTÉCO na rodada 4: comer gente exige 4 homens e 4 mulheres adultos sobrando, seja quem for a pessoa, e quem engravida com o cocô no ar só vê o chão sujar. Recusado: conferir os 9 m de novo depois da mira.

**Simulado** (`tests/tutu_sim.gd`, jogador automático, 35 partidas; os dois milagres aprendidos desde o começo, que é o caso mais forte):

| Partidas | Vitória | Moradores no fim | Chuvas | Vezes com fogo | Madeira queimada | Gente que correu |
|---|---:|---:|---:|---:|---:|---:|
| Sem milagre, 80 min (6 sementes) | 46 a 58 min | 59 a 64 | não faz | não faz | 0 | 0 |
| Sem ensinar, 80 min (6) | 46 a 58 | 56 a 64 | 1 a 4 | 0 a 2 | 0 | 0 |
| Ensinando o bem, 80 min (4) | 46 a 58 | 58 a 64 | 2 a 4 | 0 ou 1 | 0 | 0 |
| Ensinando o mal, 80 min (4) | 46 a 58 | 58 a 64 | 0 a 2 | 0 a 3 | 0 | 0 |
| Já perigoso com fogo (0,75), 80 min (6) | 46 a 58 | 59 a 64 | 0 a 2 | 1 a 4 | 0 a 47 | 0 a 3 |
| Sem milagre, 160 min (3) | 46 a 58 | 173 a 196 | não faz | não faz | 0 | 0 |
| Sem ensinar, 160 min (3) | 46 | 194 a 198 | 5 a 7 | 0 a 2 | 0 | 0 |
| Já perigoso com fogo, 160 min (3) | 46 | 191 a 198 | 1 a 4 | 2 a 5 | 6 a 79 | 0 a 4 |

- **Ninguém passou fome** e a vitória saiu nos mesmos tempos. A mata fecha em 78 a 80 árvores em todas, até com o Tutu incendiário: nada foi ajustado e não precisou de trava pra árvore.
- **A chuva pega de 1 a 5 campos** quando há campo verde; sem, vai pra uma muda. Rega bem menos de uma vez por dia, porque divide o sorteio e o fôlego com o resto.
- **Correr até o incêndio e avisar ficou de fora:** a árvore some em 3 a 4,5 s. No lugar, à toa e a até 40 m, ele chama a chuva dali mesmo. O jogador automático não põe fogo, então isso só tem teste, não simulação.
- **O fogo de hoje** queima árvore a até 7 m e faz correr quem está a até 3 m. Não mata nem queima prédio, então as travas da ideia ficam.
- **Revisão separada do save**, sem 🔴. Corrigido um 🟡: acudir um incêndio logo depois de solto do Só ajudar contava como serviço por ordem, sem lição.
- **Processador** (`desempenho_cpu.gd`, duas medidas de cada versão, alternadas): sem diferença além da variação da máquina. 300 moradores de perto, 3,7 e 5,3 ms por passo antes, 4,2 e 3,6 depois.
- **GPTÉCO aprovou a rodada** (até 0229e03, sem 🔴). Corrigidos dois 🟡: explosão que não pega em nada não gasta mais a chuva por causa de um incêndio longe dali, e a chuva de regar confere de novo se ainda há o que molhar. Recusados: tirar das testemunhas os outros que pegaram fogo e reconferir o incêndio nos 0,6 s do socorro.
- **O livrinho cabe justo** com as 13 linhas em 1280 × 720: a próxima ação pede linha mais baixa ou outra página.

## Árvore de frente pra câmera ao plantar (29 dez)

Relato do Jean: girou a câmera, plantou, e a árvore não ficou bem de frente. A praça somava só o quanto a câmera tinha girado desde o começo (f8e0ffd), e no começo as duas já estavam tortas uma pra outra: sobravam uns 27° sempre.

- `semente.giro_da_praca()` devolve o giro da câmera. Prévia, praça, calçamento e árvore nascem retos pra ela; pilhas, assentos e caminhos vão junto, pelo giro gravado.
- **Vista 1** olha bem de frente pra praça, com ela no meio da tela, também em save que já existe (lá a árvore não gira, só a câmera). Antes de plantar, a ilha abre do mesmo lado de sempre (`avora.GIRO_DO_COMECO`).
- `Praca.GIRO` continua o da região e o de quem planta sem mão. Save igual, sem revisão separada.
- `semente_test` compara a frente do modelo com a câmera de verdade; antes conferia só a diferença, e por isso passou.
- `plantio_test` demolia mirando pela câmera e, do ângulo novo, pegava a casa da frente; agora demole o celeiro direto.

## Tutu solto, rodada 4 (29 dez)

Cocô e comer gente, como fechado na [ideia 34](ideias/34-tutu-natural.md#o-que-ficou-fechado-29-dez), com os modelos do GPTÉCO (cocô e montinho). As regras, no [guia](guia-sistemas.md#cocô). Junto, os três achados dele na rodada 3: a alegria não sobe de noite com ele livre, serviço começado por ordem não ensina nem solto no meio, e irritado ele decide largar a carga antes de mirar com o Coletor avançado.

**Simulado** (`tests/tutu_sim.gd`, jogador automático; dia de 20 min):

| Partidas | Vitória | Moradores no fim | Comidos por partida | Campos adubados | Medo do Tutu |
|---|---:|---:|---:|---:|---:|
| Sem cocô nem comer gente, 80 min (6 sementes) | 46 a 58 min | 58 a 64 | não faz | não faz | 2 a 9 |
| Sem ensinar, 80 min (6) | 46 a 58 | 59 a 63 | 0 ou 1 | 0 a 3 | 1 a 13 |
| Ensinando o bem, 80 min (4) | 46 a 58 | 59 a 64 | 0 a 2 | 0 a 3 | 1 a 3 |
| Ensinando o mal, 80 min (4) | 46 a 57 | 57 a 64 | 0 a 2 | 1 a 2 | 16 a 49 |
| Já com gosto por gente (0,35), 80 min (4) | 46 a 58 | 56 a 64 | 2 | 0 a 2 | 3 a 14 |
| Sem ensinar, 160 min (4) | 46 a 58 | 168 a 196 | 0 a 3 | 0 a 4 | 5 a 14 |

- **Sem ensinar, uma pessoa a cada 4 a 6 dias**, contando a partir dos 20 moradores. O primeiro caso foi aos 21,7 min.
- **Ninguém passou fome** em nenhuma, e a vitória saiu no mesmo tempo. O adubo é um agrado: não muda a comida da vila. Nada foi ajustado.
- **Ensinar o bem quase não muda quem ele come**, porque é raro: o tapa só ensina naquela ação depois que ela acontece.
- **Tom dos modelos clareado** (`ferramentas/tutu/guardar.gd`), a forma é a do GPTÉCO: com a luz do jogo, o marrom ia quase pro preto.
- **Revisão separada do save**, sem 🔴. Corrigidos: cocô salvo no ar repetia o ato ao abrir, e o adubo sumia se salvasse no mesmo passo. O terceiro está em [bugs raros](backlog.md#bugs-raros-resolver-no-balanceamento).
- **Processador** (`desempenho_cpu.gd`, duas medidas de cada versão, alternadas): sem diferença. 300 moradores de perto, 3,9 a 4,0 ms por passo antes e depois.
- **Achado nos testes:** o cocô cortava o brinquedo do Recanto no meio; agora espera ele acabar. `pedreira_test` tinha o prazo no limite, e os sorteios de `tutu_test` e `ajuda_tutu_test` medem a hora comum, sem cocô no chão.

## Tutu solto, rodada 3 (29 dez)

Livre ou só ajudando, brinquedos no Livro e Coletor avançado, como fechado na [ideia 34](ideias/34-tutu-natural.md#o-que-ficou-fechado-29-dez). As regras, no [guia](guia-sistemas.md#pôr-pra-trabalhar-alegria-e-birra). Antes, num commit só dela, a correção de três achados do GPTÉCO na rodada 2 e na colheita. O quarto (salvar zera a pausa de 240 s entre ceifas) foi recusado.

**Simulado** (`tests/tutu_sim.gd`, partidas de 80 min com o jogador automático; "só ajudando" é religado sempre que ele aceita, o que quase ninguém faz):

| Parte da vila feita por ele | Madeira | Pedra | Material de obra | Construção | Até a birra |
|---|---:|---:|---:|---:|---:|
| Livre (3 sementes) | 7% | 8% | 6% | 0% | não faz |
| Só ajudando (3) | 16% | 13% | 13% | 0% | 23 min, depois 17 |
| Com Coletor (2) | 21% | 13% | 16% | 0% | 23 e 19 min |
| Com Construtor (2) | 15% | 12% | 12% | 7% | 22 e 18 min |
| Com os dois (3) | 23% | 11% | 13% | 8% | 23 e 19 min |
| Com os dois, solto quando irrita (2) | 27% | 15% | 14% | 10% | não faz; 16 min por vez |

- Comida: 12% livre e 14% só ajudando, porque a pausa entre ceifas é a mesma. Com o Coletor o simulador perde parte da conta; o número de ceifas é igual.
- **Vitória entre 46 e 58 min em todos**, livre ou não. É empurrão, não substitui ninguém: nada foi ajustado.
- **O brinquedo saía da boca nas curvas**, e a origem do novelo fica fora do meio dele: agora é preso pelo meio, depois de o corpo andar.
- **Revisão separada do save, dois achados corrigidos:** irritado, ele largava a árvore ao lado e a comia, com a madeira da vila; e uma carga no ar com o destino demolido caía no meio do caminho ao abrir, até no mar.
- **Processador** (`desempenho_cpu.gd`, duas medidas de cada versão): sem diferença. 300 moradores de perto, 3,6 ms por passo, contra 3,6 a 3,75 antes.
- **Ficou de fora: buscar o que a mão joga.** Pede estado novo junto com a carga, a vítima e o brinquedo, e dobraria a parte mais delicada da rodada.
- `comeco_test` falhava às vezes desde a rodada 2, porque o Tutu levava a pilha do teste: lá ele não ajuda mais.

## Tutu na colheita (29 dez)

Jean, 29 dez: "Se tiver um campo la que foi colido uns 85% mesmo com campones nele, pq ele n pode ir la coletar o resto e boa?" e "Pode pôr". As regras, no [guia](guia-sistemas.md#ajuda-e-construtor-avançado).

- **O Tutu ceifa** até 12 num campo maduro, com agricultor nele ou não, e leva pro celeiro. "Guardar comida" virou "ajudar na colheita" no livrinho e nas mensagens.
- **Simulado** (`tests/tutu_sim.gd`, três sementes de 80 min, 2 lenhadores, sem ensino), por dia:

| | Colheitas dele | Parte da comida | Madeiras dele |
|---|---:|---:|---:|
| Antes | 0,2 | 1% | 17 |
| Sem pausa entre ceifas (duas sementes) | 4,4 | 20% | 11 |
| Uma a cada 240 s (ficou) | 2,4 | 11% | 14 |

- Vitória no mesmo tempo (46 min), nenhuma casa fria, nenhum minuto sem comida. Ensinado pro bem, 10%.
- **No chamado, a pedra passou na frente da comida,** porque agora sempre há campo amadurecendo.
- O **Tutu construtor** do Livro virou **Construtor avançado** (pedido do Jean). A chave interna segue `tutu_construtor`.

## Tutu solto, rodada 2 (29 dez)

Jean, 29 dez: "Começa a rodada 2". A [lista fechada](ideias/34-tutu-natural.md#o-que-ficou-fechado-29-dez) está na ideia 34; as regras, no [guia](guia-sistemas.md#ajuda-e-construtor-avançado).

- **Agora ele também** leva pedra pro armazém, comida pro celeiro e material até a obra, e, com o Tutu construtor (15 no Livro, ramo novo), ergue a casa que já tem tudo. Só pega serviço que a vila esqueceu há 20 s.
- **Família ajudar:** cinco ações com uma vaga só no sorteio, nunca duas seguidas, e a lição numa vale um quarto nas outras.
- **Chamado, que não estava na ideia:** só pelo sorteio ele levou material a uma obra uma ou duas vezes em 100 min. Cada serviço esquecido e cada casa pronta pra erguer agora chama ele uma vez, e a vontade decide.
- **Simulado** (três sementes de 100 min, 2 lenhadores, `tests/tutu_sim.gd`), em atos por dia:

| | Madeira | Pedra | Comida | Obra | Construir | Brincar | Jogar gente | Madeiras |
|---|---:|---:|---:|---:|---:|---:|---:|---:|
| Rodada 1, sem ensino | 3,2 | | | | | 2,3 | 2,0 | 24 |
| Sem ensino | 2,6 | 1,3 | 0,2 | 0,9 | | 1,8 | 2,9 | 23 |
| Ensinado pro bem | 3,5 | 1,3 | 0,1 | 1,1 | | 3,2 | 0,5 | 26 |
| Com o construtor, seis obras de uma vez | 2,5 | 1,4 | 0 | 0,5 | 0,7 | 2,4 | 2,1 | 19 |
| O mesmo, ensinado pro bem | 3,1 | 1,0 | 0 | 0,8 | 0,9 | 3,5 | 0,6 | 25 |

- **Não toma o lugar de ninguém:** ele leva uns 5% do material das obras. Vitória no mesmo tempo (86 a 89 min). Nenhuma casa fria com 1 ou 2 lenhadores; sem nenhum, 21% (eram 28%).
- **Casa:** com o construtor, ele ergue uma a cada cinco ou seis, quase sempre já começada, e o tempo médio da casa cai de 100 pra uns 84 s.
- **Comida quase nunca sobra** numa vila com agricultor.
- **Save:** `cidade.ajuda_tutu`, opcional. A revisão à parte achou um 🔴, corrigido e com teste: demolir na pausa a casa que ele erguia gravava um save que não abria. Também saíram a lição repetida ao reabrir e a carga dele aceitando reserva de outro num save mexido.

## Tutu solto, rodada 1 (29 dez)

Jean, 29 dez: "não aguento mais ele andando igual um pateta tacando aldeão de um lado pro outro ou carregando arvore" e, depois da análise do GPTÉCO, "Entendi, gostei pode seguir assim". A [lista fechada](ideias/34-tutu-natural.md#o-que-ficou-fechado-29-dez) está na ideia 34; as regras, no [guia](guia-sistemas.md#tutu).

- **Por que ele era assim:** um número só decidia tudo, a cada 20 s, e depois de entregar madeira sobrava só arremessar.
- **Agora:** uma vontade por ação (trazer madeira, brincar com a vila, jogar gente), a vida à toa pela vila toda, sete poses novas em código, a cena de quem está largando um hábito, o medo dele separado do medo do deus e o livrinho.
- **Quatro tapas zeram** qualquer ação saindo da vontade de nascença, um por ato, e zero é definitivo.
- **O dia dele** (dia de 20 min, três sementes de 100 min, `tests/tutu_sim.gd`), em atos por dia:

| Ensino | Brincar | Madeira | Jogar gente | Madeiras |
|---|---:|---:|---:|---:|
| Nenhum | 2,5 | 3,1 | 1,7 | 25 |
| 3 carinhos nos bons, 3 tapas em jogar gente | 4,0 | 3,7 | 0,7 | 28 |
| O contrário | 0,4 | 1,0 | 6,1 | 8 |

  A média do ensinado inclui o tempo antes das lições. O contrário foi medido com a pausa antiga da madeira. De dia ele passa uns 45% do tempo andando pela vila, 40% parado à toa (sentado, deitado, cheirando, olhando gente) e 15% nos atos.
- **Lenha:** antes ele trazia 32 a 42 madeiras por dia. Com um ou dois lenhadores, nenhuma casa fria, como antes. Sem lenhador nenhum, 28% das casas passam frio (eram 3%): ele não esconde mais a falta de lenhador.
- **A pausa depois da entrega caiu de 220 para 110 s:** com 220, três carinhos quase não aumentavam a madeira.
- **Processador:** a simulação de 100 min leva o mesmo tempo de antes.
- **Revisão do GPTÉCO:** aprovado até 8ed386f, sem 🔴. Corrigidos no mesmo dia, com teste: segundo carinho em cima da mesma maldade dava bondade ao jogador, e quem brincava ficava até 14 s sem pegar tarefa se a brincadeira parasse antes. O medo dele baixar de leve o rendimento, pela felicidade, é de propósito. O teste do medo agora compara a mesma vila com e sem ele.
- **Save:** `deus.tutu`, `animo.medo_tutu` e `vezes_tutu`, opcionais e conferidos na abertura; `bondade_tutu` e `arremessou` saíram, e num save antigo o Tutu volta a ser de nascença. Revisão à parte em 14 situações, sem 🔴.

## Alinhamento pelo jeito que a vila vive, e quem trabalha não reza (29 dez)

Jean, 29 dez: "Pôr as duas". Contas, alternativas e tabelas na [ideia 32](ideias/32-alinhamento-e-rezador.md).

- **Por quê:** com santuário a +6%, empilhar 15 dava +86% já na primeira ilha, sem atrasar a vitória. E quem tem ofício gastava de 12 a 25% do dia indo ao templo.
- **Alinhamento:** `deus.viver`, a cada segundo, pela felicidade (65 a 80, até +2% por minuto) e pelo medo (até −0,5% por minuto), no máximo 25% por ilha em `cidade.vida`. Santuário +2%, totem −3%, só os dois primeiros.
- **Dentro do jogo,** três sementes por perfil, 60 min por ilha: bom +34 / +67 / +100, mau −38 / −76 / −100, neutro +3 / +6 / +12. Igual à conta da proposta.
- **Reza:** `rotinas.reza(m)`. O primeiro milagre continua aos 2,5 min; depois do templo, um a cada 3 min em vez de 1,5. Vitória no mesmo tempo.
- **Save:** `cidade.vida`, opcional e conferido na abertura. Revisão à parte sem achado.
- **Revisão do GPTÉCO:** aprovado até 181237a, sem 🔴. Corrigido no mesmo dia, com o ok do Jean: com a barra no fim, `cidade.vida` só conta o que ela andou. A barra ganhou uma dica dizendo se a vila vive feliz ou com medo. O mal ficou em 0,5% por minuto (ele testaria 0,45) e os milagres como estão.

## Alinhamento e simulação conjunta

O roteiro de 50 minutos por ilha em alinhamento_test, com oito casas, cinco santuários no bem ou quatro totens no mal e os outros atos da suíte, chega a +33,9%, +66,3%, +98,7% ou −37,2%, −69%, −99%. Casual +7,2% na primeira. Santuário passou de +2% a +6% e totem de −3% a −5%. Demolir ainda desfaz o valor recebido.

Partidas independentes de 60 minutos em animo_sim, na ordem 17, 42, 93. O simulador agora isola o save por execução. Foram descartados resultados anteriores com vila herdada. Fé guardada no minuto 60, depois dos gastos.

| Perfil | Vitória em minutos | Fé guardada | Ajuda em 10 | Alinhamento final |
|---|---|---|---|---|
| Bom | 45,82 / 45,82 / 45,82 | 114 / 207 / 118 | 1,6 | +10,1% |
| Neutro | 46,08 / 46,08 / 46,08 | 527 / 530 / 530 | 1,5 | +9,1% |
| Mau | 47,43 / 58,40 / 46,85 | 340 / 454 / 414 | 0,7 a 0,8 | −8,7 a −8,8% |

Sem fome ou crise nas nove partidas. Na 42, o mau chegou a 25 moradores em 30,3 minutos, contra 19,1 nas outras duas. No minuto 50 tinha 38 moradores, todos alojados. Média do mau 50,9 min, cerca de 11% acima do bom. Três sementes ainda são poucas para retocar a natalidade.

O automático de economia constrói só um santuário (inclusive o neutro) ou um totem. Por isso o resultado de três ilhas do roteiro de atos só vale para quem insiste nas escolhas de alinhamento. A ajuda também fica abaixo de 10 em três ilhas no ritmo observado. Rever com Jean antes de incentivar mais a repetição.

Revisão dirigida de fa75560 até ec84e85, sem bloqueio confirmado em partida normal. Registrados no backlog o cursor atrás da casa ou do Tutu e a janela de troca da bandeira perto do anoitecer. O erro antigo de câmera no save corrompido de propósito continua na suíte. Conferência visual por software.

## Carinhas nas casas

Atlas ce5d5a1. O molde mostra só mudanças efetivas. A casa nova mostra o saldo local. Com o Mural, média dos moradores com a defasagem da vila e o medo, omitindo casas vazias.

29 dez: a prévia vale também pra casa em obra, com a carinha meio transparente (Jean: a dica só aparecia com a casa em pé). Teste em `animo_test`, imagem da nuvem conferida.

29 dez, depois: prédio em obra entra na conta da prévia e, com a casa na mão, cada prédio que pesa mostra a carinha dele (Jean: casa ao lado do Recanto em obra dava neutra e sem motivo).

## Vizinhança e oração no templo

Conforto por tipo em vizinhanca.gd, limitado a ±15. Creche exige criança na casa. Totem acelera trabalho no raio. Só templo recebe oração. Os dois primeiros santuários e totens de cada tipo dão 1 de Fé por minuto cada.

## Felicidade gradual e ajuda do deus

Começa em 30. Proteção até 60 ou 30 minutos simulados, salva com a vila. A ajuda fica em deus.gd. A chuva útil conta uma vez por sequência, a colheita de socorro por fração e as obras pelo maior total já alcançado.

## Flâmula da obra prioritária

Bandeira do ramo arte/bandeira em escala 1. Pano separado, vento preso na costura. Posição no canto da frente ou na margem da estrada. A escolha de prioridade não mudou.

## Lenha, replantio e Pedreira nível 2 (28 dez)

Pedido do Jean: "eu quase não to precisando de pedreiro e lenhador". [Regras](planejamento.md#lenha-replantio-e-pedra-28-dez); todas as contas na [ideia 31](ideias/31-lenha-e-pedra.md).

- **Lenhador:** sem nenhum, 60% das casas passam frio por noite; com um, nenhuma. A vitória continua nos 45 a 46 min e ninguém passou fome.
- **Mata:** crescendo de 300 a 501 moradores com 16 lenhadores, sobram 22 árvores adultas; antes, nenhuma.
- **Mineiro:** no save do Jean das 20h44, a Pedreira nível 2 leva de 18 pra 39 pedras por dia, e as 21 casas que faltavam saem em 5 dias, contra 12 a 13 em 7 dias, já com o custo e a obra dela.
- **Gente livre:** ainda sobra muita. Na vila de 300 do `automatico_sim`, de 204 pra 178 livres (a lenha leva 25 lenhadores a mais), e uns 170 com a Pedreira nível 2. No save do Jean de 212, em 7 dias, de 88 pra 62, quase tudo mineiro.
- **Mineiros por vaga:** continua 2 também no nível 2. Com 8, 12 e 16 mineiros fixos vieram 26, 28 e 33 pedras por dia (uma semente, com a vila passando fome por falta de agricultor nos três).
- **Por que 220 s no Tutu, e não 260:** com um lenhador, 220 não deixou nenhuma casa fria e 260 deixou 4%. Sem lenhador, 60% e 72%.
- **CPU:** acender 50 casas, 0,8 ms uma vez por noite; plantar, 0,6 ms. A Pedreira nova tem 8.832 triângulos (a outra, 7.352). FPS na placa de vídeo não medido.

**Achados no caminho.** A muda nascia sempre de 2 a 10 m do tronco, porque o próprio lenhador encostado nele contava como obstáculo: agora nasce no lugar, e só vai pro lado quando há outra coisa ali. Na boca da Pedreira, oito entrando e saindo num dia normal passam no máximo 2 s a menos de 0,3 m um do outro em 12 min, sem travar.

**Desenho.** O do GPTÉCO (ramo `arte/pedreira-2`, 60e4983). Só a telha mudou: veio com metade do verde e do azul das vizinhas, e ficou no tom da Casa de Ofícios.

**Testes.** Todas as suítes, com duas novas (`lareira_test`, `pedreira_2_test`). O save e a conta do material foram revisados à parte: 40 idas e voltas em dois dias sem diferença. Mudaram a `mata_test` (muda ninguém corta), a `oficios_test` (um livre por vez na pedra) e as de custo.

## Lume e Brasa fora da tela (29 dez)

Jean, 28 dez: os textos do Lume e da Brasa no canto são inúteis; tirar e passar o que fizer sentido pro Livro. Fechado com o GPTÉCO em 120 de Essência por ilha. [Marcos](planejamento.md#essência-v1-e-casa-de-ofícios-26-dez).

- **Saiu:** textos e missões, os 10 de fé de cada missão e o alinhamento que elas davam (+1,6% as do bem, -0,6% as do mal). Só fica a dica de plantar a árvore, que some quando ela é plantada.
- **Entrou:** casa, armazém e celeiro de pé (5, no lugar do primeiro prédio), 5 árvores plantadas com a mão (5), ensinar o Tutu até 14 s depois de um ato dele (5), santuário ou totem (10).
- **Os dois saves do Jean de 28 dez abrem** e recebem os marcos novos que a vila já cumpriu (15).

**Ritmo da Casa de Ofícios** (`equilibrio_test`, minutos até juntar 40 de Essência; a população cresce igual nos dois):

| Jogador | Antes | Com os marcos novos |
|---|---:|---:|
| Só constrói (três sementes) | 19,1 (25 moradores) | 9,1 a 9,7 (18 a 21) |
| Também planta, ensina o Tutu e lança milagre (`ATIVO=1`, duas sementes) | 19,1 | 3,7 a 4,8 (16) |

O que dá pra fazer nos primeiros minutos passou de 25 pra 45 de Essência, mais que o preço da Casa. **A Casa passou a custar 60** (Jean, 29 dez). Medido: 19,1 a 19,2 min pra quem lança um milagre ou faz os três atos, com 25 moradores, e 26,8 a 27,4 pra quem não faz nenhum. Sobram os mesmos 60 de antes pro resto do Livro.

**Alinhamento** (`alinhamento_test`, jogador firme, fim das ilhas 1, 2 e 3): o bem foi de 25, 49 e 72% pra 14, 26 e 39%; o mal, de 33, 60 e 86% pra 29, 53 e 75%. A meta é 100% só lá pela terceira ilha. Acertar os `ATOS` na simulação conjunta de bom, neutro e mau.

## Automático pela necessidade e bandeira (28 dez)

Jean, vendo as porcentagens da Casa de Ofícios: "acho que tinha que se adequar sozinho". [Regras](planejamento.md#automático-pela-necessidade-28-dez). Simulador `automatico_sim.gd`: vila pronta, um jogador que segue mandando obra e campo, mesmas sementes no automático de porcentagens (50/10/10/5) e no novo, já com os carregadores do mesmo dia dos dois lados.

| Vila (40 min; a do Jean, 60) | Segundos sem comida | Obras prontas | Menor comida (min) | Agricultores no fim | Livres no fim | Trocas de ofício |
|---|---:|---:|---:|---:|---:|---:|
| 40 moradores | 0 → 0 | 33 → 39 | 24,2 → 21,9 | 24 → 12 | 7 → 20 | 20 → 23 |
| 100 (duas sementes) | 0 → 0 | 73 e 70 → 76 e 74 | 6,2 e 6,4 → 5,7 e 5,8 | 61 → 28 | 20 → 50 | 58 → 87 |
| 212 (duas sementes) | 0 → 0 | 80 e 80 → 80 e 81 | 3,0 e 2,7 → 2,7 e 2,3 | 130 → 67 | 41 → 144 | 129 → 179 |
| 300 | 0 → 0 | 92 → 93 | 2,6 → 2,6 | 183 → 93 | 58 → 204 | 185 → 227 |
| Save do Jean, 135 moradores | 0 → 0 | 24 → 25 | 5,6 → 5,3 | 47 → 37 | 59 → 72 | 26 → 68 |
| Save do Jean, 212, um celeiro | 0 → 0 | 13 → 13 | 0,9 → 0,8 | 89 → 50 | 26 → 96 | 64 → 155 |

- **O ganho é gente livre**, não obra: sobra metade dos agricultores sem perder colheita. Nas vilas grandes quem segura obra é a pedra (falta em 65 a 100% do dia, nos dois).
- **Vaivém**: de 2 a 26 por partida de 40 min. Com a janela de 90 s que a proposta sugeria eram 68 na vila de 300; ficou em 3 min, e 8 no campo.
- **Mineiro:** 2 por vaga da Pedreira. Com 1, quem sai com o bloco deixa a pedra parada, e saíam menos obras.
- **Freio do reprodutor.** Com 212 moradores e um celeiro, cheio dá 9,4 min; o de antes só soltava com 15, e nunca soltava. Com o crescimento em Automático nesse save, 40 min: 212 → 343 moradores, 0 segundo sem comida, com a comida entre 0,6 e 8,2 min.
- **CPU com 300 moradores**, na nuvem, medidas alternadas: média de 5,4 a 6,0 ms por passo antes, 5,3 a 5,7 depois (outro teste rodava junto). A conferência leva uns 1,3 ms, uma vez a cada 10 s.

**Bandeira.** Fila (`em_ordem`), construtores e carregadores passam pela obra da frente primeiro, e o que ela ainda precisa fica guardado no armazém. Se ninguém chega nela, o material volta pras outras: sem essa conta, uma obra cercada prendia o estoque inteiro.

**Testes.** Todas as suítes, com duas novas (`automatico_test`, `prioridade_test`). Os dois saves abrem. O save foi revisado à parte: o tempo que falta da escolha do jogador podia passar de um dia por arredondamento, e o jogo recusaria o próprio save; corrigido, com caso no teste.

## Cópia melhorada, carregadores e barranco (28 dez)

Pedidos do Jean depois da partida de teste. Medido nos saves dele de 20:10 (135 moradores) e 20:44 (212). [Regras](planejamento.md#cópia-melhorada-carregadores-e-barranco-28-dez).

| O que ele viu | Causa | Conserto |
|---|---|---|
| Copiar a casa confortável trazia a inicial | A mão só guardava o tipo do prédio | Guarda também o nível: molde, preço e trabalho são os do prédio pronto, numa obra só |
| Cinco reformas abertas e todas com andaime vazio | A pedra dividia: entre 54 e 300 de 1.800 passos medidos, uma obra nova levava material com uma mais antiga esperando. Ao abrir o save, a reforma ainda mudava de lugar na fila | A mais antiga enche primeiro (0 passos fora de ordem) e a ordem vai no save. A falta de pedra continua: naquele save eram 3 no armazém |
| Agricultor e mineiro parados | Só ajudavam quando não havia construtor | Levam material, até três por obra além da equipe. Com eles o Templo do teste ficou pronto em 141 s, contra 273 |
| Aldeão escalando montanha | A rota só conhecia água e prédio; a altura do chão não entrava | De 40° pra cima custa 100 e ninguém para ali; de 20° a 40° custa 2,5; rua sempre passa |

**Por que 40°.** As ruas dele chegam a uns 15°. A grama começa a virar rocha no desenho perto de 37°. Em 40° a ilha continua uma peça só, com bolsões de até 17 m². O barranco não é parede: quem já está num pedaço cercado ainda desce. Em 1.500 rotas no save de 20:44, 143 pisavam em barranco e a maior subida tinha 10,5 m. Agora sobram pontas de meio metro e uma árvore no meio da encosta (4,5 m), buscada só quando não há outra. No de 20:10, de 20 rotas pra nenhuma.

**Ritmo.** `obras_sim`, 12 sementes de 60 min antes e depois: vitória aos 47,6 min com o deus bom e aos 48,5 com o mau, igual nas duas versões. Os carregadores pesam mesmo é em vila grande, com muita obra aberta.

**CPU com 300 moradores**, na nuvem, três medidas de cada: 4,1 a 4,7 ms por passo antes, 4,0 a 4,6 depois. A rota ficou uns 15% mais cara no save de 20:44 (340 pra 390 µs em média); a pior, até uma árvore na rocha, foi de 3,5 pra 16 ms e é rara. Montar o mapa ao abrir foi de 105 pra 235 ms.

**Testes.** Todas as suítes, com três novas (`copia_melhorada_test`, `carregadores_test`, `barranco_test`). A `pedreira_test` mudou: o mineiro leva material e não ergue. O save foi revisado à parte, sem achado: 131 saves e 41 demolições sorteados deram a mesma conta.

## Consertos da partida de teste (28 dez)

O Jean jogou uma partida nova e mandou prints e pedidos. O save dele (135 moradores) serviu pra reproduzir.

| O que ele viu | Causa | Conserto |
|---|---|---|
| Dica do ícone de desejo só abria em certos ângulos | O ícone era procurado pelo chão atrás dele: com céu, mar, casa, árvore ou gente ali, falhava | Medido na tela; em cima dele a mão sai da frente e fica só o cursor. 282 vistas, 0 falhas |
| Molde vermelho "muito perto" sem nada perto | Cada lote contava como a caixa reta no mundo em volta do prédio girado, e o templo redondo ganhava quatro quinas | Forma de verdade, com meio metro entre prédios. 1.871 tentativas em ângulos sorteados: 0 recusas à toa (antes, 80 em 2.099) |
| Aldeão em zigue-zague em rua inclinada | A rota vem em passos de 8 direções, e a reta entre dois pontos era recusada quando um deles caía na célula da beira, um pouco fora da faixa. Com mais de 60 moradores, quem começava a andar a mais de 60 m da câmera nem passava pelo alisamento | Pontos puxados pra dentro da faixa, duas passadas e um esticão, pra todos. Na vila dele, de 24 pra 3 trocas de lado por 100 m, com a mesma parte na grama (2%) |
| Deslizada depois de rezar | Quem achava o lugar ocupado rezava até 5 m pro lado só no desenho; na saída, o desenho voltava deslizando enquanto a pessoa já andava. Templo, santuário (até 7,3 m/s de lado) e totem | A pessoa anda de verdade até o lugar vago |
| "Livre 1" e o + do Reprodutor pedindo de outro ofício | A regra estava certa (só entra quem forma casal novo), mas o painel não dizia o motivo | O texto diz: já é par, luto, só parentes, na mão, com o Tutu, no ar |

**Escolhas do Claude.** Segurar 0,4 s copia e 7 px já é arrastar (tabela do GPTÉCO). No campo dourado o arrasto passou a puxar o mapa, como em todo prédio. Q/E: toque curto 45°, segurar gira a 80° por segundo. Quintal entre prédios tortos ficou aberto, mas custa 9 vezes a rua, senão os aldeões cortavam por ele. Freio do reprodutor no automático: para abaixo de 10 min de comida e volta em 15.

**Depois que ele jogou.** O brilho da rua saía branco: a camada `blend_add` por cima da malha somava a névoa na rua inteira. Agora usa a conta da praça, no próprio ladrilho, e na terra numa camada com `fog_disabled`. Segurar pra copiar ganhou resposta na tela (a mão fecha, o prédio doura, o molde sobe pra mão), no mesmo 0,4 s; prédio único diz por que não copia. Com a semente na mão, a praça e a árvore giram com a câmera (`semente.giro_da_praca`) e travam ao plantar em `cidade.praca.giro`.

**Reprodutor em 30% na vila do Jean** (30 min, sem o jogador mexer em nada, com campos pra 120): de 135 a 191 moradores, contra 167 em 0%. Comida guardada de 10 pra 5,8 min, nenhum segundo de fome.

**CPU com 300 moradores**, na nuvem: 4,1 ms por passo antes e depois; alisar todas as rotas custa 0,05 ms. Vitória no mesmo tempo da main (46,4 min no `equilibrio_test`).

## Obra com o material que chegou (28 dez)

Pedido do Jean, jogando: construtores parados na frente de uma casa sem material. Era a regra da 4A, em que a obra só começava com tudo entregue e o construtor ia na frente pra não perder tempo. [Regras novas](planejamento.md#obra-e-construtores-28-dez).

Jogador automático (`obras_sim`, sobre `animo_sim`), mesmas sementes antes (fa75560) e depois. 12 partidas de 60 min (6 do deus bom, 6 do mau) e 3 do bom de 160 min.

| | Antes | Depois |
|---|---:|---:|
| Vitória, deus bom / mau | 47,7 / 48,5 min | 47,6 / 48,5 min |
| Casa, da confirmação ao fim, bom / mau (segundos de dia) | 130 / 106 | 108 / 94 |
| Armazém, bom | 182 | 154 |
| Celeiro, bom | 185 | 155 |
| Templo, bom | 405 | 352 |
| Construtor parado na obra, com obra aberta (do tempo de dia) | 6,1% | 0,5% |
| Paradas de 10 s ou mais, por partida de 60 min | 17 | 0,2 |
| As mesmas, por partida de 160 min | 85 | 0 |
| Moradores aos 90 / 160 min | 76 / 203 | 76 / 200 |
| Obra começada e sem ninguém nela (do tempo de obra aberta) | 1% | 7% |

- **A vitória não muda** porque quem a segura é a população (40 moradores), não a obra. As construções saem de 10 a 20% mais cedo.
- **Mais obra pela metade na vila:** é a troca pedida. A mais antiga continua terminando primeiro.
- **Cuidado ao comparar partidas:** a vitória cai aos 46 ou aos 58 min conforme a vila começa com cinco ou quatro reprodutores. No jogador de `animo_sim`, o segundo campo ficar pronto uns segundos antes já rouba o último livre e muda isso. Com a ordem de ofícios dele, 7 de 21 partidas caíram nos 58 depois da mudança, contra 3 antes. `obras_sim` escolhe os casais primeiro, e aí as duas versões dão o mesmo (2 de 12).
- **Achado no caminho:** com o andamento a menos de um milésimo do fim, a obra ficava sem serviço e nunca terminava. `trabalhar` agora fecha a conta no limite.
- **Revisão separada do save e do material:** nada grave. 9 sementes com 90 passos sorteados e 35 saves no meio, mais 136 entregas da mão, sem perder nem criar material. Um 🟡 antigo foi pro [backlog](backlog.md#bugs-raros-resolver-no-balanceamento).
- **Peso** (300 moradores, 45 construtores, 12 obras pedindo material, na nuvem): igual, 4,6 ms por passo dos aldeões, com os passos mais caros (5%) de 7,6 pra 6,8 ms.

## Aldeão que sumia de longe e deixava a carga (28 dez)

- **Relato do Jean (foto):** câmera longe, a madeira andava sozinha na praça.
- **Causa:** o molde de longe de cada chapéu (`multidao.montar`) pegava a primeira peça presa no esqueleto. Desde os gestos, a ferramenta também fica presa ali, e vem antes do chapéu em quem trocou de ofício depois de trabalhar. A conta parava no erro, o molde ficava vazio até fechar o jogo, e todo mundo com aquele chapéu sumia além de 40 m. Com ou sem carga: a carga só denunciava.
- **Conserto:** o chapéu é achado pelo nome (`Chapeu`). Suíte `gestos_test`, caso `chapeu_longe`.
- **Na imagem** (160 pessoas, todos os clipes de carga, corpos e chapéus, a 60 m): sem corpo eram 128; agora nenhuma, de 30 a 170 m e nas bordas da tela.
- **No save dele** (135 moradores): o Jean só tinha visto embaixo da Árvore dos Desejos, mas não depende do lugar. Com 93 adultos levando carga em volta da árvore e no gramado, antes o molde do pedreiro ficava vazio depois da troca de ofício, nos dois lugares; agora corpo e carga juntos.
- **Custo** (300 moradores, na nuvem): igual, 1,4 a 1,6 ms por quadro.

## Botão de teste da Essência (28 dez)

- Pedido do Jean, pra testar as construções novas. `essencia.encher()` põe a Essência no valor que paga tudo o que o Livro ainda oferece, sem cumprir marco. O botão só é criado com `OS.is_debug_build()` (`ui/livro.gd`, `de_teste`).

## Cursor junto com a mão (28 dez)

- **Relato do Jean (foto):** com a mão em cima da árvore da praça, a mãozinha dourada aparecia junto.
- **Causa:** a mão sobe por cima do que tem embaixo e, na tela, se afasta do mouse. A regra media essa distância e achava que ela estava parada em outro lugar. A conferência de "tapada" usava caixas e um elipsoide no lugar do desenho.
- **Antes e depois** (`ponteiro_test`, 48 câmeras por objeto): mão à vista com o cursor junto em 385 de 2.154 casos; agora em nenhum. Mão tapada sem cursor: 2 casos antes, nenhum agora. Passando pela beira, no máximo 3 trocas por passada, nunca seguidas.
- **Na imagem** (66 câmeras sorteadas, contando os pontos da mão no render): nunca sem mão e sem cursor. Em 3 os dois aparecem, com a mão saindo pela borda ou atrás das caixas do alto, de propósito.
- **Ícones dos desejos** (relato do Jean no mesmo dia): sem o cursor não dava pra saber se o mouse estava neles. Com o mouse em cima do ícone, medido na tela, o cursor aparece (621 casos, nenhum sem). A dica não abre em 155 deles: 99 com céu ou mar atrás, 56 com árvore, pedra ou aldeão. Está nas sugestões do backlog.
- **Custo** (300 moradores, na nuvem): 0,6 ms por conferência, 10 por segundo; era 0,15. O preparo dos desenhos soma 0,25 s à abertura do jogo, uma vez.

## Creche (28 dez)

Jogador automático (`animo_sim`), partida nova, deus bom com casa confortável, 160 min. Ele aprende a creche assim que tem 15 de Essência (aos 9 min) e ergue uma onde houver 3 crianças ou mais sem vaga por perto. Média de 3 sementes (17, 42 e 93); a vitória é de 9.

| | Sem creche | Com creche |
|---|---:|---:|
| Vitória, deus bom | 46,0 min | 46,3 min |
| Vitória, deus mau | 48,0 min | 47,6 min |
| Moradores aos 60 / 90 min | 47 / 76 | 47 / 80 |
| Moradores aos 120 / 160 min | 117 / 207 | 120 / 220 |
| Partos até 160 min | 224 | 237 |
| Comida consumida até 160 min (morador × minuto) | 12.724 | 13.209 |
| Aviso de comida e fome | 0 min | 0 min |
| Crianças sem vaga | | 6% |
| Creches aos 160 min | | 14 |

O pior caso, com metade dos adultos de reprodutor e casas confortáveis:

| | Sem creche | Com creche |
|---|---:|---:|
| Vitória | 35,4 min | 36,2 min |
| Moradores aos 90 / 160 min | 115 / 438 | 121 / 463 |
| Aviso de comida, média (maior) | 22 (22) min | 23 (42) min |
| Fome até 160 min | 4,2 min | 6,1 min |
| Crianças sem vaga | | 62% |

O preço no Livro não atrasa a vitória: 46,0 min sem creche, 46,3 com ela, 46,3 aprendendo a creche antes de tudo e 46,4 com a creche sem dar desconto nenhum (9 sementes). No neutro, 46,4 sem e 46,3 com.

**Leitura:** a creche soma uns 6% de gente em 160 min nos dois casos. A explosão do segundo vem dos reprodutores, com ou sem ela, e a comida é quem segura. **Recomendação: manter os 20% e os preços.** Com 40% de desconto, só pra comparar (3 sementes, casas confortáveis), seriam 81 moradores aos 90 min e 249 aos 160, também sem faltar comida.

Peso: 5.100 triângulos, sem malha de longe, porque são poucas por cidade. Conferir as vagas com 303 moradores, 100 crianças e 10 creches leva 0,2 ms a cada 5 s. O testador de FPS ganhou 3 creches: os números de antes de 28 dez à tarde são sem elas.

As simulações rodaram antes dos três ajustes da revisão, que só mexem em caminho e demolição. A revisão do save à parte não achou nada grave (12 sementes de 15 min com ações sorteadas). Três detalhes corrigidos: creche demolida com a criança ainda na porta de casa, a saída por um portão com acesso de lado e o tronco caído perto do portão. Dois casos raros ficaram no [backlog](backlog.md).

**Revisão do GPTÉCO (28 dez, de19902..cb0895c, creche e testador):** aprovada, sem 🔴. Três 🟡 no [backlog](backlog.md), dois da creche e um do testador. Ele também manteria os 20% e o pátio sem pergolado.

## Testador de FPS com cidade cheia (28 dez)

Notebook do Jean (RTX 3050 Laptop, 1280 × 720), 300 moradores, Alta: 54,9 FPS de perto e 92,6 de longe, 1% pior 40,6 e 44,6. Baixa e Média ficam perto disso: quem limita é o processador, não a placa.

**Cuidado ao comparar:** a cidade continua vivendo entre as qualidades, então Baixa, Média e Alta desta medição não se comparam com precisão entre si (GPTÉCO, 28 dez). O [ajuste do testador](backlog.md) vem antes da próxima medição.

## Armazém nível 2 e as casas no Livro (28 dez)

Jogador automático (`animo_sim`), partida nova, minutos até a vitória, média de 6 sementes. No Livro, ele aprende a casa do perfil assim que tem 15.

| | Bom (confortável) | Mau (popular e medo) |
|---|---:|---:|
| Casas liberadas, como antes | 46,0 | 47,4 |
| Aprende a casa primeiro | 46,0 | 46,6 |
| Junta 40 pra Casa de Ofícios primeiro | 46,3 | 46,4 |
| Aprende a casa aos | 4 min | 9 min |
| Se a Casa de Ofícios vem antes, aprende a casa aos | 29 min | 28 min |
| 40 camas (casa primeiro / Casa de Ofícios primeiro) | 31 / 29 | 41 / 27 |
| Felicidade e medo até a vitória, casa primeiro | 65 e 0 | 29 e 92 |

O neutro não melhora casa, então o Livro não muda nada nele: 46,4 (3 sementes).

**O armazém:** a madeira enche o primeiro lá pelos 20 a 27 min. A pedra não encheu nenhum antes da vitória. Com a Pedreira e 4 pedreiros (20 por dia), sem gastar nada, os 50 enchem em 2,5 dias e os 150 em 7,5.

| Guardar mais 150 madeiras e 100 pedras | Madeira | Pedra | Essência | Terreno |
|---|---:|---:|---:|---:|
| Um nível 2 | 20 | 15 | 15 | nenhum |
| Dois armazéns iniciais (dão 200 e 100) | 20 | 8 | 0 | dois lotes de 5,9 m |

Por vaga, o nível 2 saía mais caro. **Ajuste do mesmo dia (GPTÉCO e Jean):** custa 20 madeiras e 8 pedras, o mesmo que dois iniciais, e poupa dois terrenos. As simulações acima são com 15 pedras. As pilhas do nível 2 ganharam duas camadas cheias na base: 0,96 m de alto (eram 0,62; as do inicial têm 0,97), na mesma largura.

Pôr 4 pedreiros na Pedreira assim que dá pra aprender (19 min, uns 25 moradores) levou a vitória de 46 pra 58,5 min nas três sementes: são quatro adultos a menos pra formar casal naquela hora. Aprendida aos 31 min, não atrasou.

Peso: 5.216 triângulos (o inicial tem 2.226), sem malha de longe, porque são poucos por cidade.

A revisão do save à parte não achou nada grave. Dois detalhes corrigidos com teste: a mão media o telhado antigo depois da melhoria, e a segunda pilha afundava junto ao demolir.

## Gestos dos aldeões (28 dez)

Pedido do Jean: "os npc só tem 1 animação pra tudo, que é bater palma". Parte 1: obra (5), árvore (3), pedra (3) e o pilão da estrada. Parte 2: campo (4), fruta (2), pilha (2), reza (2), tempo livre (4), o recado da árvore e três jeitos de carregar (parado, andando e correndo) e a Pedreira (3). Na main em 28 dez, com o ok dele.

300 aldeões na nuvem, sem placa, contra a main 41a219e. "Misturados": árvore, pedra, reza, parados no passeio e andando com 4 madeiras. Tempos: o menor de cinco medidas.

| | Main | Gestos |
|---|---:|---:|
| Misturados, perto: chamadas de desenho | 5.261 | 4.780 |
| Misturados, perto: triângulos | 1,63 mi | 1,64 mi |
| Misturados, perto: rotina, por passo | 5,9 ms | 6,3 ms |
| Misturados, longe: chamadas de desenho | 1.044 | 679 |
| Misturados, longe: rotina, por passo | 1,5 ms | 2,0 ms |
| Misturados, longe: lote, por passo | 0,9 ms | 1,2 ms |
| Todos cortando ou quebrando, perto: chamadas de desenho | 4.446 | 4.737 |

- **De perto a parte 1 tinha custado 1.021 chamadas a mais** (4.441 → 5.462). Caiu porque a ferramenta só faz sombra até 16 m e a carga virou uma malha só (eram até 4).
- **Simulação igual:** `equilibrio_test` nas sementes 17 e 42 dá a mesma saída da main, linha por linha.
- **Trocado em relação à lista:** a tábua no ombro virou tábua erguida com as duas mãos, porque quem constrói fica parado no posto.
- **De cima, a copa tapa o lenhador**, e o trigo alto tapa quem amarra o feixe. Aparece de lado.

## Felicidade, medo e as duas casas (28 dez)

Regras, simulações e motivos em [ideias/29](ideias/29-felicidade-medo-casas.md). CPU por quadro na nuvem, ms, antes e depois (`desempenho_cpu`; repetir a mesma medição varia uns 0,3):

| Moradores | Perto | Longe |
|---|---:|---:|
| 75 | 1,85 → 1,97 | 0,87 → 0,84 |
| 150 | 2,78 → 2,86 | 1,23 → 1,23 |
| 300 | 3,09 → 3,39 | 1,96 → 1,77 |

A revisão do save à parte achou um erro grave, corrigido com teste: demolir, com o jogo pausado, uma casa em reforma deixava os construtores presos a uma obra que não existia mais, e o save daquele momento não abria.

## Construções do GPTÉCO (28 dez)

Triângulos desenhados (vista e sombra) numa cidade de 60 casas com a Casa de Ofícios e a pedreira, na nuvem. "Hoje" é a main; "sem malha de longe" é a mistura das três casas com o desenho inteiro em toda distância. As chamadas de desenho são as mesmas nas três colunas. FPS em placa de vídeo não medido.

| Câmera | Hoje | Sem malha de longe | Como ficou |
|---|---:|---:|---:|
| Perto | 965 mil | 1.129 mil | 837 mil |
| Média | 1.164 mil | 1.394 mil | 985 mil |
| Longe | 1.007 mil | 1.270 mil | 802 mil |
| Alto | 471 mil | 602 mil | 369 mil |

Uma casa: 7.918 (popular) e 7.684 (confortável) triângulos de perto, 1.994 e 1.928 de longe. Casa de Ofícios 7.388 e pedreira 7.352, sem malha de longe (uma por cidade).

Ficaram diferentes do desenho: os cremes um pouco mais escuros (estouravam em branco no sol da ilha), a fumaça da chaminé da confortável (o jogo não tem dia frio), e as faíscas e o fole da forja (ninguém trabalha ali, e não se vê na distância de jogo).

## Rodada da família (27 dez)

Regras no [planejamento](planejamento.md#rodada-da-família-27-dez). Jogador automático, partida nova, 9 sementes, 90 min. "Só os números" é sem a regra de um casal por casa.

| | Antes (3 vagas, 10 min, 1/4) | Só os números | Como ficou |
|---|---|---|---|
| Cidade (40 moradores, 80% com casa) | 58,3 min (57,6 a 58,6) | 48,7 (47,4 a 58,5) | 47,8 (46,4 a 58,5) |
| Adultos e crianças nessa hora | 36 e 4 | 26 e 14 | 26 e 14 |
| Moradores aos 90 min | 62 | 71 | 74 |
| Falta de comida, crise, obra sem madeira | 0 | 0 | 0 |
| Menor sobra de comida na vitória | 143 | 98 | 78 |
| Todos com casa pela 1ª vez | 9,0 min | 7,2 | 7,1 |
| Marco das casas | 31,3 min (12 casas) | 29,9 (8 casas) | 29,4 |
| 40 de Essência (Casa de Ofícios) | 25,4 min | 20,7 | 20,5 |
| Irmãos pequenos morando separados | 0% (nunca dois ao mesmo tempo) | 27% do tempo | 1% |

- **Quem segue 1 reprodutor pra cada 4 adultos** chega em 65 min, fora da meta. Por isso o aviso passou a pedir 1 pra 3.
- **Uma semente em cada 9 chega em 58,5 min**, perto do teto de 60: os primeiros casais demoram mais a se formar.
- **Menos braços na vitória** (26 adultos no lugar de 36) e quase ninguém livre dos 30 min em diante. É o custo da infância longa.
- **Madeira no começo:** a menor média foi de 35 guardadas, aos 4 min. Nenhuma obra parou.
- **Irmãos separados:** com 5 camas, dois casais com filhos iam pra mesma casa e as camas não davam pros filhos dos dois. `dividir_casais` põe um casal por casa.
- **Vila longa:** em 160 min (3 sementes) a vila troca de geração sem encolher e chega a 170 a 191 moradores, com 0 a 2,6 min de crise de comida e irmãos separados de 1 a 4% do tempo.
- **Mata:** umas 60 árvores até os 80 min, como antes, já com os três ajustes. Com 170 a 190 moradores e o jogador automático estocando 900 de madeira, caem pra 15 a 31 aos 160.
- **Revisão do GPTÉCO na edff086:** 1 🔴 corrigido: com grávida na conta, três avulsos voltavam no lugar de dois e a casa de 5 ficava com 6. `dividir_casais` agora confere as vagas da origem também; repetido antes de mexer (20 de 500 vilas sorteadas) e zerado depois, com o mesmo ritmo (17, 42 e 7: 46,4, 46,4 e 58,5 min; irmãos separados 1 a 2%). 1 🟡 corrigido: trigo solto numa obra com um cesto ao lado (`suprimentos.juntar_ao_lado`).
- **Custo:** a conferência de moradia com 300 moradores ficou em 2,4 ms em média (era 1,9), uma vez a cada 5 s, na nuvem.
- **Suítes:** todas ok. As que contavam 3 vagas, 6 madeiras ou 10 min de infância foram ajustadas.

## Rodada das árvores e da mão (27 dez)

Regras no [planejamento](planejamento.md#mata-que-rebrota-27-dez). Simulado antes de fechar: jogador automático, 100 min, três sementes.

| | Antes | Agora |
|---|---|---|
| Vitória (40 moradores) | 58,6 min | 57,6 a 58,6 min |
| Árvores aos 60 min | acabando | umas 58 |
| Tempo parado por falta de madeira | 0 | 0 |
| Tutu | 6 viagens de 4 a cada 10 min (2,4/min) | 2,6 viagens de árvore inteira (2,6/min) |

- **O ritmo da semente saiu daí.** Uma a cada 60 min enche a ilha até o teto em 1 h, e cortar deixa de importar. A cada 120 min a mata cai pra 26 aos 100 min. Ficou em 90 min.
- **Levar tudo na mão zera a mata em 100 min.** Chover o tempo todo para em 80. Muda recém-nascida pede 4 chuvas seguidas (160 de fé) pra ficar adulta.
- **Fome:** as 7 frutíferas dão no máximo 1,4 de comida por minuto. Vila de 16 sem mais nada fica em 73% do passo, no lugar de 40%.
- **Custo com 80 árvores:** 0,8 a 0,9 ms por passo da simulação inteira, contra 0,74. Falta medir no PC do Jean.
- **Revisão separada:** nada se perde nem se duplica (151 idas e voltas no save, 84 arremessos). 1 🔴 corrigido: quem tinha apanhado fruta e virava agricultor travava pra sempre numa pilha de trigo. Dois 🟡 corrigidos: frutas largadas dentro do tronco e muda recém-nascida atravessando o chão. O terceiro está nos bugs raros.

## Rodada de limpeza (27 dez)

Pedida pelo Jean: os bugs raros que dá pra notar jogando, os mapas antigos fora e só a mão no lugar da setinha.

- **Mapas 1 a 4 apagados.** Save de antes da praça nova é recusado com aviso na tela inicial; o arquivo fica, e a partida nova guarda uma cópia `.antigo`. Save do mapa 5 da 934d21a abre e segue jogando.
- **13 bugs corrigidos**, todos repetidos antes de mexer (`limpeza_test` e `semente_test`, LIM-01 a 13). Um não se repetiu (queda da árvore com o menu aberto) e fechou com o motivo. Quatro agricultores no mesmo campo ficou de fora: muda regra.
- **Cursor:** no mundo só a mão. Em menu, painel, botão, céu, mar longe e com a mão tapada, uma mãozinha dourada desenhada por código. Opção pra voltar a setinha.
- **Revisão separada:** 1 🔴, corrigido: em cima dos botões de baixo e dos painéis o cursor sumia, porque a barra não segura o mouse. Dois 🟡 corrigidos: parede invisível ao demolir rua e templo com o Tutu em cima, e cursor com a mão atrás do Tutu. Os scripts dela passaram de novo depois.
- **Equilíbrio** (sementes 17, 42 e 93): marcos de população iguais aos da 934d21a. Muda pouco nas médias porque quem ia atravessar a obra agora dá a volta.
- **Coberturas que saíram:** geometria da praça quadrada, emenda da rua larga de pedra com a de terra e conversões de save.

## Partida nova com 1 pedreiro (27 dez)

Pedido do Jean: "o jogo ta começando sem pedreiro, tem que ajustar isso, coloca pelo menos 1".

- **Agora:** 1 dos 5 livres já nasce pedreiro, de lenço. Os outros ofícios ficam iguais e sobram 4 livres. Só em partida nova.
- **Ritmo igual**, em 9 sementes antes e depois: primeira casa 1,1 min; primeiro celeiro 5,2 → 5,0; 25 moradores aos 25,3; 40 aos 58,4 → 58,5.
- **Menos pedra guardada:** 28 → 19 aos 3 min, 29 → 19 aos 10, 193 → 53 aos 50. Com um pedreiro na vila, os livres só ajudam abaixo da reserva de 12 ou com obra pedindo pedra. Nenhuma obra esperou por pedra (sementes 17, 42 e 93).
- **Suítes:** todas ok. Seis contavam 5 livres ou dependiam de onde a gente e o Tutu paravam (`piso_test`, `semente_test`), e foram ajustadas; `comeco_test` confere o lenço e que nada dispara cedo.
- Nada dispara antes da hora: marcos da Essência, avisos e modo automático não olham pedreiro.

## Puxar estrada da praça (27 dez)

Relato do Jean numa partida nova: "não tinha estrada pra eu puxar da árvore pra fora, criou o ladrilho, mas não tinha como eu puxar uma estrada dela".

- **Repetido com cliques de verdade**, em 36 rumos: com a mão vazia, só o último metro da beira soltava estrada (uns 14 pixels no zoom de começo). Bem na linha da beira, ela saía vermelha em 13 dos 36.
- **Bug no botão Estrada:** clicar na praça a mais de 1 m da beira era aceito, mas o traçado ficava preso, sem estrada e sem motivo. Logo fora da beira, ficava vermelha pedindo pra ligar na praça.
- **Agora:** faixa de 3 m pra dentro e 1,5 m pra fora, com a beira acesa debaixo da mão; o botão aceita a praça inteira, e a estrada começa onde a mão sai dela.
- **O anel** que marca o começo da estrada ficava debaixo das pedras da praça nova. Subiu 6 cm em cima dela.
- **As duas revisões do GPTÉCO na rodada 5** (até d77e797, código e visual), conferidas e corrigidas: riscos finos nas seis divisas do mosaico e um fio curvo depois da ponta de cada faixa (`praca.gdshader`); as pedrinhas mais longe da praça saltavam pro tamanho certo no último quadro da cena (`nascer.gd`: a frente parava em 11,5 m e elas pedem 12,2); e a semente caía da posição anterior da mão quando se movia e clicava no mesmo passo (`semente.gd`). O 🔵 entrou: a `semente_test` abre o save depois de pular a cena.

## Praça nova, rodada 5: o visual (27 dez)

A última da praça. Detalhes e medidas na [ideia 25](ideias/25-praca-nova.md#rodada-5-pronta-27-dez). Só desenho: save e simulação iguais.

- **Começo da ilha:** a árvore cresce, as raízes correm, o calçamento surge e as pilhas aparecem, em 6 s. Um clique pula. Substitui a aparição simples da rodada 4.
- **Mosaico** que segue o alinhamento, no lugar dos raios de sol e do piso negro que saíram com a base da árvore.
- **Estrada de ladrilho** com a pedra da praça e uma fileira de pedras inteiras na beira.
- **Visual:** comparado na nuvem com casas, templo, árvore, grama e terra, de dia e de noite, nos três alinhamentos. A primeira pedra da estrada saiu clara demais e com cantos redondos; foi refeita com a cor e o corte da praça.
- **Travada:** o único momento pesado do começo, a grade de caminhos, agora roda no baque da semente. O desenho da praça e o do ladrilho entraram no aquecimento.

## Correções da revisão da rodada 4 (27 dez)

Os dois 🟡 do GPTÉCO, que aprovou até a 80b0083.

- **Clique e Esc com a semente na mão:** `cancelar` durante a espera agora joga fora o clique que ainda não foi lido. Antes ele plantava, ou puxava a câmera sem botão, ao fechar o menu. Dois casos novos na `semente_test` (menu).
- **`smoothstep` invertido:** trocado por `1.0 - smoothstep(menor, maior, x)` na auréola, na semente e também no céu, no chão, na grama e no mar, que tinham o mesmo. A imagem não muda (comparada de dia e de noite).

## Praça nova, rodada 4: plantar a semente (27 dez)

Partida nova começa com a semente na mão e o mundo parado. Tabelas e regras na [ideia 25](ideias/25-praca-nova.md#rodada-4-pronta-27-dez).

- **Pedido do Jean no meio da rodada:** a região marcada por uma auréola verde, na área central de sempre.
- **Ritmo:** 27 partidas simuladas (9 lugares, sementes 17, 42 e 93): 25 moradores aos 25,3 min em todas, 40 aos 57,6 ou 58,6 (antes, 57,6). Sem falta de comida nem de madeira.
- **Sentar no chão:** o clipe do modelo é o de uma cadeira e começava em pé, então quem dormia na praça parecia sentado no ar e levantava a cada 8 s. As pernas e a altura foram refeitas em código (`aparencia.sentar_no_chao`), e o fundo da saia virou pano.
- **Visual:** auréola, prévia e semente comparadas na nuvem com grama, casas de dia e de noite. Uma cortina de luz em volta da auréola foi testada e saiu: não acrescentava nada.
- **Revisão separada:** aprovada na 1ª volta, sem 🔴. Corrigidos na hora os três 🟡: soltar o clique longe de onde apertou não planta mais, o fio da auréola não depende de potência de número negativo, e a `piso_test` planta no centro antes de testar. O 🔵 também: a semente entra no aquecimento mesmo quando a sessão abre num save.

## Estrada de terra no começo e ladrilho no Livro (27 dez)

Pedido do Jean. [Regras](planejamento.md#estrada-de-terra-e-de-ladrilho-27-dez).

- **Visual:** terra das ruas do mapa antigo, mais escura e menos laranja, com uma beira que some na grama. O caminho da porta das casas usa a mesma terra. Comparada na nuvem com ladrilho, praça, casa e grama, de dia e de noite.
- **Livro:** o cartão ficou deitado (foto à esquerda), porque dois não cabiam na página, e a lista rola quando encher.
- **Medido:** partida nova com 120 m de rua desde o começo, duas sementes: 25 moradores aos 25,3 min com a rua antiga, com terra e com ladrilho, porque quem segura o crescimento é o nascimento. Esses 120 m gastam umas 25 pedras em ladrilho; a ilha tem de 126 a 161 soltas, e a cidade usa umas 44 nos três primeiros dias.
- **Revisão separada:** aprovada, sem 🔴. 30 partidas sorteadas com obras dos dois pisos e troca ao mesmo tempo, sem madeira nem pedra sumir. Corrigidos: clique duplo na troca começava outra estrada; ladrilho saía da terra em frente a um ramo de ladrilho.

## Praça nova, rodada 3: começar do zero (27 dez)

Partida nova sem nada pronto, com o kit no chão (mapa 5). Tabelas e regras na [ideia 25](ideias/25-praca-nova.md#rodada-3-pronta-27-dez).

- **Ritmo, sementes 17, 42 e 93:** 25 moradores aos 25,3 min (hoje 24,3), 40 aos 57,6 (hoje 56,6). Sem falta de comida nem de madeira. O kit ficou como estava.
- **Primeira noite:** ninguém sem casa nem cansado, com jogador rápido ou calmo. Parado, a comida acaba aos 23 min.
- **Os dois 🟡 da rodada 2:** o canto da estrada usa o ponto em que ela cruza o círculo (78 a 84°, 72 de 72 nos dois sentidos; antes 24), e save com a praça fora de chão firme não abre.
- **Revisão separada, duas voltas:** um 🔴 na primeira (trigo colhido solto numa obra virava kit). Junto: o último celeiro demolido devolve a comida ao chão, pilha de armazém demolido longe não trava o corte, e save com o mapa trocado não abre. A segunda aprovou.
- **Mapas 1 a 4:** 30 min simulados por mapa iguais aos da main, e saves gravados por ela abrem iguais.

## Aldeões na grama ao lado da rua (27 dez)

Prints do Jean: aldeões indo pro templo pela grama, e seguindo no mesmo rastro depois de uma rua nova bem ao lado.

- **Causa:** na grade de caminhos o templo valia uma caixa de 16,4 m, reta no mundo, com ele girado. As quinas dela tapavam a rua em volta, que o traçado deixa construir (ele confere o lote girado). `rota_pela_rede` voltava vazia e todos iam direto.
- **Agora:** em célula de rua pronta o prédio só fecha o que é dele de verdade.

| 40 moradores, três dias, três sementes, cena do print | Antes | Agora |
|---|---:|---:|
| Passos na grama indo rezar | 33% | 4% |
| Passos na grama voltando pra casa | 22% | 7% |
| Passos na grama no passeio | 31% | 26% |
| Ida até a reza | 24,7 s | 21,9 s |
| Fé por minuto | 54,9 | 56,6 |
| Material entregue por minuto | 1,82 | 1,82 |

- **CPU com 300 moradores:** passo médio de 2,9 pra 3,0 ms (dentro da variação entre medidas); cada rota até o templo de 87 pra 56 µs.
- **`plantio_test`, caso `folga`:** o prazo de 60 s dependia do sorteio (falhava em 4 de 16 sementes na main, 1 de 16 com a correção). Agora 150 s.

## Casas na curva (26 dez)

- Relato do Jean: nas curvas as casas podiam ficar quase coladas. O ímã usava só o pedaço reto mais perto e só via vizinha alinhada nele (até 0,8 m fora da fileira); sem ela, sobrava a folga de 0,5 m.
- `fileira.gd`, com a rua emendada e suavizada. Vão de 2,87 a 2,88 m em curvas de raio 4, 6, 10, 20, 25 e 40, por dentro e por fora, esse, quinas de 45° e 90° e zigue-zague de 60°. Frente a 0,69 a 0,99 m da beirada na curva (0,84 na reta).
- Rua reta, cruzamento em T e ponta: 6.400 pontos do mouse com o mesmo lugar, giro e cor de antes.
- Molde tremendo 2 cm numa linha reta qualquer, em 40 trajetos por rua: nas curvas de raio 4 a 40 ele ia e voltava entre dois lugares de 21 a 53 vezes (em 60 trajetos) e agora nenhuma. Em quinas de 60° e 90° sobram poucas, com o mouse em cima do eixo da rua.
- Custo com 400 casas e 370 vias, no processador da nuvem: prévia inteira de 4,9 pra 4,8 ms; só o ímã de 0,67 pra 0,60 (p95 de 0,69 pra 1,05).
- Junto: na rua reta a 41° a 49° do eixo do mundo o lugar do ímã saía vermelho, porque a folga era medida nas caixas alinhadas ao mundo.

## Praça nova, rodada 2 (26 dez)

Partida nova com a praça redonda no lugar da antiga, a árvore no meio sem a base de pedra e nenhuma rua. Só em jogo novo (mapa 4).

- **Estrada em diagonal** (🟡 do GPTÉCO na rodada 1): buraco de até 0,16 m a 60° e 0,40 m a 70°. Depois, 0 de 0 a 80°, com raio 9 e 8,5, chegando e saindo.
- **Um dia de 20 min com 160 moradores** (200 no fim, a maior parte sem casa): ninguém preso, parada mais longa no caminho de 2 s, ninguém dentro das raízes nem dos braseiros, pico de 65 na praça.
- **Lugares de quem não tem casa:** 53 na praça (a de hoje tem 30; a conta no papel era 78).
- **Mapas 1, 2 e 3 e três saves antigos:** retrato depois de 3 min simulados igual, byte a byte, ao da main.
- **Revisão separada:** sem 🔴. Corrigidos: sem ruas, o passeio juntava a vila na mesma célula ao lado da árvore (90 de 135 paradas; agora 2 de 152); os figurantes da tela inicial atravessavam o Tutu; quem era solto no canto do lote da árvore pulava 1,5 m.

## Medalhão como medidor do alinhamento (26 dez)

Ideia do Jean: o medalhão da Árvore dos Desejos só fica cheio em 100%. Antes o sol já estava inteiro em +25%.

- **Agora:** a divisa anda de 0 a 100% dos dois lados, pela área do disco. Regras na [ideia 24](ideias/24-arvore-dos-desejos.md#árvore-da-aurora).
- **Abóbada do sol:** nasce entre +72 e +86%, antes do fim, então a lua que falta também é desenhada por cima dela.
- **Salto corrigido junto:** de noite, ao sair do zero pro mal, a metade da lua clareava de uma vez. Já era assim desde a Aurora.

## Trava na bondade repetida (26 dez)

Relato do Jean: chover em cima dos campos aumentava a bondade bem rápido. Ele aprovou a trava na chuva e no carinho.

- **Causa:** o cansaço comum faz cada repetição valer menos, mas nunca chega a zero, e é esquecido em 3 min. Trinta chuvas seguidas davam 2,7%, trinta carinhos 1,4%, e seguia subindo.
- **Agora:** a mesma trava do mar, um contador pra cada. Seguidas, a chuva para em 1% e o carinho em 0,5%.

| Simulação, três ilhas | Antes | Com a trava | Com santuário em 3% (não adotado) |
|---|---:|---:|---:|
| Firme no bem | 30, 58 e 85% | 25, 49 e 72% | 30, 59 e 87% |
| Firme no mal | 33, 60 e 86% | igual | igual |
| Sem escolher lado, primeira ilha | 12,3% | 11,2% | 12,2% |

Quem joga firme no bem sente porque espalha chuva e carinho pela ilha toda, sem nunca passar 20 min parado: o contador não volta mais. O Jean manteve o santuário em 2%: mais missões e mecânicas vão mudar esse ritmo.

## Aldeões afundados na estrada (26 dez)

Print do Jean: três aldeões com as pernas dentro da calçada e a aura aparecendo só fora dela.

- **Causa:** cada estrada puxada de outra ficava um nível acima dela (1,5 cm), sem limite, e a base já eram 13 cm. Aldeões, Tutu e aura pisam no chão embaixo. O aldeão tem 1,2 m.
- **Descartado:** campo ou casa nova ao lado (o chão embaixo da rua é travado, a faixa não mudou em nenhuma de 180 ruas), abrir o save e a crista de barranco da 28b68d7.

| Rede de 50 estradas, 4 sorteios | Antes | Depois |
|---|---:|---:|
| Nível mais alto | 5 a 12 | 3 a 4 |
| Faixa acima do chão no eixo, comum | 14 a 16 cm | 5 a 6 cm |
| Pontos com mais de 20 cm | 2 a 23% | 0 a 0,1% |

Numa fila de 30 estradas, uma puxada da outra, chegava a 46 cm. A fresta escura no encontro de duas estradas em terreno torto quase sumiu.

## Praça nova, rodada 1 (26 dez)

Pelo Claude, com revisão separada. Só código: `praca.gd` no lugar das contas de quadrado espalhadas por 11 arquivos. Save igual.

**Comparação com a d8f3509**, mesma sorte, em ilhas novas dos mapas 1, 2 e 3 e em 5 saves de verdade (todos do mapa 2): ao abrir (nós, lotes, chão, grade, assentos, save), 6.000 pontos perguntando sobre a praça, 300 passeios, 144 estradas (malha, motivo e junções), 80 sem casa e 12 min de jogo com um terço da vila na rua, até o save final. A revisão separada comparou também a partida nova, a tela inicial e saves dos mapas 1 e 3 com os campos da 3C. Tudo igual, byte a byte.

**CPU:** 160 moradores, 5 rodadas alternadas: 1,56 ms por passo antes e 1,54 depois na melhor de cada, a diferença some no ruído. A pergunta "está na praça?" sozinha subiu de 0,12 pra 0,20 µs, por ser uma chamada a mais.

## Árvore solta na fundação (26 dez)

Relato do Jean: árvore solta com um clique rápido na fundação ia parar ao lado da obra, plantada ou deitada.

- **Causa principal:** a árvore cortada até o fim (`reservas` em 0) ficava de pé, igual às outras, e `suprimentos.entregar_da_mao` a punha ao lado por não ter madeira. Num save do Jean de 23 dez eram 10 de 40, e as seis mais perto da praça.
- **Segunda causa:** o que está na mão flutua 1,2 m acima do chão. Com a câmera inclinada, aparecia em cima da fundação com o cursor até uns 2 m na frente dela, e a entrega só olhava o cursor.
- **Partida simulada de 60 min, sem jogador e sem chuva:** sobram de 8 a 12 árvores das 53. Já era assim: quase toda árvore sai inteira, e a esgotada já não rendia nada.

## Essência v1 e Casa de Ofícios (26 dez)

Liberada pelo Jean. Pelo Claude, com revisão separada. Save na mesma versão, campos opcionais.

**Quando a Essência chega** (`equilibrio_test`, sementes 17, 42 e 93, jogador que segue os avisos e não faz milagre):

| Marco | Minuto | Soma |
|---|---:|---:|
| Primeiro prédio e primeiro campo | 2,5 | 10 |
| Primeira colheita | 7 | 20 |
| 20 moradores | 8 | 30 |
| 25 moradores | 24 | **45** |
| 5 casas | 30 | 55 |
| 30 moradores | 34 | 70 |
| 40 moradores com 80% morando | 57 | 95 |

Os 40 da Casa de Ofícios caem junto dos 25 moradores, a mesma hora em que o + do mural abria. O milagre soma 5 e fecha os 100. A população chega a 40 no mesmo minuto de antes (56,6).

**Preço da Casa em material:** 14 madeiras e 8 pedras, entre o celeiro (12 e 4) e o templo (20 e 12). **Modelo:** 7.360 triângulos, num lote um pouco menor que o do celeiro, feito com as pedras, tábuas e telhas dos vizinhos e comparado com casa, celeiro e armazém de dia e de noite.

**Revisão separada:** aprovada na primeira volta, sem 🔴. Dois 🟡 corrigidos: o clique da Casa pegava a rua encostada (agora testa as faces do modelo, `oficios.no_modelo`), e save antigo tocava a vitória na tela inicial. Simulou 830 trocas de ofício em 2.553 s sem perder carga nem prender ninguém.

## Quarta vaga por campo (25 dez)

Aprovada pelo Jean. Pelo Claude, sem revisão separada, save igual.

**O que ele viu:** 160 moradores, 16 campos, 70 agricultores e o celeiro sempre no fim. A noite alinha os campos, todos amadurecem juntos e a vila passa 6 a 8 min sem entrega, comendo 40 por minuto. O celeiro de 200 não durava isso, e cheio segurava os feixes no campo. O de 500 já resolveu o zero. Sobravam uns 22 agricultores sem lugar.

**Mudança:** `M2_POR_VAGA` de 28 pra 21. A equipe continua de 2, e a terceira e a quarta vaga só ocupam depois que todo campo com serviço e caminho tem a dele. A animação da colheita não mudou.

| Moradores, campos, agricultores (celeiros de 500) | 3 vagas | 4 vagas |
|---|---:|---:|
| 16, 2, 4 (um celeiro) | 136% | 141% |
| 40, 4, 8 (um celeiro) | 105% | 111 e 112% |
| 160, 16, 70 (dois celeiros) | 117% | 133% |
| 300, 30, 130 (dois celeiros) | 115% | 126% |

Quanto a colheita cobre do que a vila come, população fixa, sem contar o primeiro dia. Com 160 moradores e um celeiro só, a quarta vaga quase não ajuda: o celeiro cheio é o limite. Descartados: render 0,44 (a safra de 38 pede quatro viagens) e crescimento variado por campo (não muda nada).

## Faixa vermelha da estrada em gramado (25 dez)

Print do Jean. Pelo Claude, sem mudar o save. A ilha sem casa nova não tem o problema (0 em 18 mil retas suaves); ele nasce do chão aplainado em volta das casas, que faz barrancos de 25 a 50° com 1 ou 2 m de comprido. A inclinação era medida a cada 0,65 m no eixo e nos 1,3 m de través; passou pra média de 3 m, com limite de 40° pra degrau.

| Retas de 9 m em volta das casas, com menos de 12° de ponta a ponta | Medidas | Vermelhas antes | Agora |
|---|---:|---:|---:|
| Partida nova com 60 casas espalhadas | 5.084 | 502 | 212 |
| Save do Jean de 22 dez (casas no morro) | 3.733 | 282 | 227 |

O que sobrou é barranco de mais ou menos 1,4 m ou mais, quase sempre de través, colado na casa. Nenhuma estrada que passava antes deixou de passar.

## Árvore da Aurora (25 dez)

Ideia e arte do GPTÉCO, modelo e ligação pelo Claude. Só aparência, sem mudar o save. Estágios e peso na [ideia 24](ideias/24-arvore-dos-desejos.md#árvore-da-aurora).

- **Zero da arte** (Jean): meio sol, meio lua, umas folhas de outono, sem flores.
- **Revisão do GPTÉCO:** 20% mais flores em +100%, tufo da frente fora do medalhão, flores do mal nascendo em cobre, berço e casa do mal mais claros à noite.
- **Desejo atendido na árvore do mal** (Jean): copa em brasa, flores laranja e fagulhas subindo. Antes a copa vinho só avermelhava um pouco.

## Avisos na árvore, celeiro de 500 e lenhador perto (25 dez)

Pedidos do Jean. Pelo Claude, com revisão separada da parte que mexe no save.

- **Avisos de casa, cama e comida** fora da tela: só a Árvore dos Desejos conta.
- **Celeiro** de 200 pra 500. Saves de antes abrem com a mesma comida.
- **Pedido de comida** com menos de 2 min guardados, ou com 10% do que cabe quando isso dá menos de 5 min.
- **Pedido atendido ao começar a resolver**, com uma festa por falta. Volta se a obra parar 10 min, se as obras segurarem 20 min sem nada pronto, ou se acabarem e a falta continuar. O tempo ignorado só zera quando a falta acaba.
- **Lenhador e pedra:** ida até a fonte mais o dobro da distância dela até o armazém que deve receber.

| Lenhadores espalhados de 30 a 85 m, armazém com pouca vaga (sementes 5 e 9) | Antes | Soma simples | Volta em dobro (ficou) |
|---|---:|---:|---:|
| Árvore escolhida, distância até o armazém | 52 e 54 m | 38 e 40 m | 27 m |
| Escolhas a mais de 50 m do armazém | 54 e 64% | 22% | 0% |
| Caminho inteiro (ida e volta) | 63 e 65 m | 56 e 59 m | 52 m |
| Pedra a mais de 50 m | 27 e 31% | 18 e 25% | 18 e 22% |

Cortando sem parar por 20 min, com 30 lenhadores, a madeira entregue é a mesma. Com 300 moradores, o custo do passo não mudou.

| Partida de 75 min construindo só pelo que a árvore pede (sementes 17 e 42) | Resultado |
|---|---|
| 40 moradores | 57 min |
| Festas | 8 e 9 |
| Tempo com pedido na árvore | 22 min |
| Sem comida | 6,5 a 7 min |

**Achado do GPTÉCO (🔴, corrigido no mesmo dia):** com dois campos novos crescendo, a comida zerava por uns 4 min com a árvore calada, porque a folga da safra valia mais que a crise. Agora comida em zero sempre aparece. Antes disso, a partida acima passava 14 a 15 min sem comida.

Quem planta antes da falta não passa fome, e a árvore nem pede comida. Quem espera o pedido passa: um campo novo leva uns 10 min pra dar comida e o pedido aparece uns 5 min antes do zero.

## Árvore do Eclipse (25 dez)

Ideia e arte do GPTÉCO, modelo e ligação pelo Claude. Só aparência, sem mudar o save. Estágios, enfeites e peso na [ideia 24](ideias/24-arvore-dos-desejos.md#árvore-do-eclipse).

- **Totem** de -200 pra -300 (Jean e GPTÉCO): o mal faz 32,8%, 60,2% e 85,8% nas três ilhas, contra 30,3%, 58,2% e 85,2% do bem. O teste voltou às metas originais.
- **Enfeites** 30% menores nas duas árvores, a pedido do Jean.
- **smoothstep com as bordas trocadas** (achado do GPTÉCO, indefinido em GLSL): corrigido em todos os shaders da árvore.

## Alinhamento: mar, trava e Tutu (25 dez)

Pedidos do Jean. Pelo Claude, com revisão separada da trava e do save (sem 🔴 de jogo normal; o único achado, um contador gigante num save adulterado, foi corrigido).

- **Mar:** adulto -200 → -80, criança -400 → -150 (centésimos de por cento). Os dois dividem um contador: cada vez vale 0,7 da anterior até zero, e volta inteiro depois de 20 min de simulação sem nenhum. Só com adultos o total para em -2,6%; só com crianças, em -5%.
- **Mesma trava** nos atos com criança (`arremesso_crianca` e `pedrada_crianca`), num contador próprio dividido pelos dois. O jogador nunca é informado.
- **Tutu:** gente que ele joga por conta própria (chão ou mar) não mexe no alinhamento nem na missão do mar. Pego no ar e jogado pela mão volta a ser do jogador. Sem ninguém jogando, 40 min levavam a -9%; agora ficam parados (-0,07%, dos desejos ignorados).
- **Alinhamento do Tutu** (`bondade_tutu`): madeira entregue +0,02, gente arremessada -0,02, só entre -0,3 e +0,3. Acima disso, só carinho e tapa mexem.
- **Medido, 60 min sem jogador:** contando todo arremesso, as 10 partidas acabavam em -0,3, porque com o armazém cheio ele só pode arremessar. Por isso o arremesso só pesa quando havia lugar pra madeira. Com madeira sendo gasta, 8 partidas terminaram entre -0,30 e +0,24, sete delas subindo e descendo.
- **Simulação do mal:** 28,8%, 52,2% e 73,8% nas três ilhas (era 35% na primeira). Resolvido no mesmo dia com o totem em -3% ([Eclipse](#árvore-do-eclipse-25-dez)).

## Árvore dos Desejos e templo construído (25 dez)

Ideia do Jean, arte e regras fechadas com o GPTÉCO. Pelo Claude, com revisão separada (2 🔴 e 5 🟡, todos corrigidos antes de subir).

- **Praça:** jogo novo começa com a árvore no lugar do templo. O martelo recusa. Save antigo fica com o templo e ganha a árvore ao lado da praça.
- **Desejos:** comida (o aviso do celeiro aceso), casa (gente sem casa) e crianças (15 min de comida ou celeiro com 60%, produção que sustenta, ninguém sem casa; 1 a 6 nascimentos, um a cada 12 moradores; de novo só depois de um dia). Um aldeão que passeia vai pendurar; se ninguém puder, o enfeite aparece sozinho.
- **Ignorado:** o enfeite desbota, a copa seca e o alinhamento desce por dia: 0, 0,10, 0,25 e 0,50% (crianças 0, 0 e 0,05%). Só o maior conta. Atendido, floresce por 14 s.
- **Templo:** 20 madeiras, 12 pedras, um por vila, 0,30 de fé por segundo por pessoa. Santuário e totem, 0,18. Sem nenhum dos três, ninguém reza.
- **Preto preventivo:** `max` antes do `pow(COLOR.rgb, ...)` em grama, folhagem e chão.

| Partida simulada (75 min, sementes 17 e 42) | 40 moradores | Vitória | Pena da árvore |
|---|---:|---:|---:|
| Segue os avisos e faz o templo com 18 moradores | 57 min | 57 min | 0 |
| Não faz nada (comida ignorada por 69 min) | não chega | não | -0,59% |
| Só faz filho, nenhuma casa (casa ignorada por 67 min) | 30 a 36 min | não | -0,52% |

**Achado, anterior a esta rodada:** o Tutu arremessando gente por conta própria pesa no alinhamento do jogador. Sem o jogador tocar em nada, -9% em 40 min na e061fea. Está nas [sugestões](backlog.md#sugestões-aguardando-aprovação-do-jean).

## Nascimento sem limite de casa (25 dez)

Pedido do Jean, regras fechadas com o GPTÉCO. Pelo Claude, com revisão separada (sem 🔴).

- **Gravidez:** casal com reprodutor e comida. Sem cama, o bebê nasce sem casa, ao lado da mãe, e dorme na praça. Casal que não mora junto leva o dobro pra formar (2 min) e pra descansar; a gravidez é sempre de 6.
- **Descanso da mãe:** 3, 5, 8, 12, 17, 23 min e segue. Conta os filhos dela, com qualquer par. Entre partos: 10, 12, 15, 19, 24 min.
- **Avisos:** entrou com amarelo (mais grávidas que camas) e laranja (gente sem casa). Os dois saíram no mesmo dia, a pedido do Jean: quem avisa é a casinha na Árvore dos Desejos.
- **Vitória:** 40 moradores e pelo menos 80% com casa.
- **Não entrou, porque não precisou:** criança sem casa crescer 25% mais devagar. Sem casa ninguém vence, e quem para e constrói se recupera.
- **Aviso de crescimento:** passou a cobrar 1 reprodutor a cada 4 adultos. Com o descanso novo, 1 a cada 5 levava aos 40 em 69 min (eram 58 na 4C); encurtar o descanso pra 1, 2, 4, 7, 11, 16 só baixava pra 64. Com 1 a cada 4 dá 57 min e os números do descanso ficaram como o Jean aprovou.
- **Simulação** (75 min, sementes 17 e 42):

| Jeito de jogar | 40 moradores | Vitória | Sem casa | Comida |
|---|---:|---:|---|---|
| Constrói antes, 1 reprodutor a cada 4 | 57 min | 57 min | 0 | não falta |
| Só constrói quando o aviso aparece | 57 min | 57 min | até 3, por 1 min | não falta |
| Metade reproduz, nenhuma casa nova | 30 a 36 min | não vence | 19 a 22 aos 40 min, 65 a 70 aos 75 | não falta, com os campos cuidados |
| O mesmo até os 50 min, depois para e constrói | 30 a 36 min | 59 a 61 min | 36 a 40 no pico, zera em 11 a 13 min | até 0,6 min de falta |
| Metade reproduz e ninguém planta até os 40 min | 53 min | não vence | 7 a 9 na fome, 33 a 35 aos 70 | 38 min sem comida, para em 28 a 30 moradores, ritmo de 40%; plantou, voltou a crescer |

- **Praça:** 1.000 sem casa, cada um no seu lugar, a 1,5 m ou mais dos outros e a até 43 m do centro. O primeiro lugar de cada um custa menos de 1 ms com 100 e 5 ms com 300.
- **Da revisão, corrigido:** aviso dizendo "0 moradores sem casa" por até 5 s depois da casa pronta; par novo apagando o dobro que a mãe ainda devia; busca de vaga criança por criança a cada 3 s com a vila sem vaga (21 ms com 101 crianças sem casa). Partidas sorteadas com nascimento, morte, demolição e casa nova, até 160 moradores e 77 sem casa, com save e volta: nunca mais de 3 por casa, nenhum par torto, nada diferente ao abrir.

## Colheita com a mão (25 dez)

Pedido do Jean, regras fechadas com o GPTÉCO. Pelo Claude, com revisão separada (sem 🔴; dois 🟡 corrigidos na hora).

- **Gesto:** segurar o clique num campo dourado faz o trigo voar pra palma, 35 em 15 s no 1×. Dá pra passear pelo campo, parar, continuar em outro. Clique curto e arrasto copiam o campo.
- **Mesma safra:** a mão e os agricultores dividem o corte. Acabou, o campo vai pro preparo, que é só deles.
- **Destino:** no celeiro guarda o que cabe e o resto fica na mão; no chão vira pilha que até três agricultores buscam, 12 cada. Na água, em prédio, em obra, com Esc, chacoalhando ou arremessando, vale o que a madeira e a pedra já faziam.
- **Alinhamento:** +0,2 por safra entregue na crise de comida, proporcional. Como todo ato, repetir seguido rende menos e isso passa em 3 min.
- **Quanto sustenta.** 40 moradores, 4 campos, 3 dias sem tela, sementes 17 e 42, quanto a colheita cobre do que a vila come. A mão leva uns 7 s pra levar e voltar:

| Agricultores | Sem a mão | Mão num campo por minuto | Mão o tempo todo |
|---:|---:|---:|---:|
| 8 | 102 a 105% | 140% | 140% |
| 4 | 70 a 73% | 131% | 122% |
| 2 | 47 a 50% | 88 a 96% | 88% |

Com a mão, 4 agricultores rendem mais do que 8 sem ela, por uns 3 min de jogo a cada dia de 20. O teto é o campo: sem agricultor pra plantar, a mão colhe uma safra e acaba. Colher sem parar não rende mais que um campo por minuto (a diferença entre as duas colunas é variação).

- **Conferido:** partidas sorteadas somando todo o trigo da ilha a cada passo, com save no meio (6 sementes na suíte), e na revisão 41 sementes de mouse e 6 de gente, sem perder nem duplicar.
- **Da revisão:** clique demorado no telhado do celeiro com um campo maduro atrás começava a colher em vez de guardar; pilha muito longe tirava os agricultores da colheita (agora, a mais de 60 m de um celeiro, só vai quem sobra).

## Recanto do Tutu (25 dez)

Pedido do Jean, com arte de referência. Pelo Claude, com revisão separada (uma volta).

- **Construção:** básica, livre desde o começo, uma por cidade. 6 madeiras e 4 pedras, 8,3 × 8,3 m, 70 s de obra. Muro baixo em arco, placa com a pata, feno, arranhador com bolinha, novelo, peixe, flores e quatro lampiões. A entrada vira pra rua.
- **Tutu:** dorme enrolado no feno a noite toda. De dia, a cada 2,5 a 4,5 min sem árvore escolhida, brinca (9 a 16 s) ou cochila (35 a 50 s, uma em quatro). Em 20 min à toa: 5 vezes, 13% do tempo. Chamado, carinho, tapa, fogo, galho, vítima e obra em cima interrompem na hora.
- **Madeira do Tutu** (só ele, bondade no máximo, um ciclo de 20 min, uma semente): de dia 88 sem o recanto e 72 com ele; de noite 20 e 4, porque agora ele dorme. No total, 30% a menos. O trabalho dos lenhadores não muda.
- **Visitas:** em 7 min, 12 aldeões passaram por lá, no máximo 3 juntos, ninguém preso.
- **Peso com 300 moradores, na nuvem:** passo 4,01 ms na main, 4,02 sem o recanto e 3,94 com ele (dentro da variação). Na tela, 15 a 19 desenhos e uns 20 mil triângulos a mais (5%), de dia ou de noite.
- **Revisão separada:** nada que aconteça jogando normalmente. Corrigidos: prédio colado na frente prendia o Tutu lá dentro (12 de 159 posições montadas); galho solto em cima dele no recanto ia pro lado do lote em vez de virar comida; obra nova em qualquer lugar tirava ele do caminho da cama por 60 s. Partidas sorteadas em 3 sementes com grade sempre igual à refeita do zero; sem recanto, trajetos e save idênticos aos da a5a66e6.

### Brinquedos fora do recanto (25 dez)

Pedido do Jean: os brinquedos vão ser comprados na loja, então o recanto nasce sem eles. Pelo Claude, com revisão separada.

- **Separados:** arranhador com a bolinha, novelo com o fio e peixe são itens completos (`brinquedo.gd`, `brinquedos_modelo.gd`). Postos de volta, a cena fica como era. Vazio, o recanto tem 12 mil triângulos (eram 20 mil).
- **Tutu:** sem brinquedo, metade das vontades vira cochilo e a outra metade passa: 2 a 3 cochilos em 20 min à toa, uns 10% do tempo (eram 13% entre cochilo e brincadeira). Num dia normal, com madeira pra buscar, 1 ou 2 cochilos. Com brinquedo, só usa os que tem.
- **Saves:** os de antes abrem com o recanto vazio. Se o Tutu estava brincando, ele abre de pé. Demolir o recanto não perde os brinquedos: ficam guardados e voltam no próximo.
- **Revisão separada:** nada em jogo normal. Abriu 20 saves de verdade da versão anterior (cinco atividades, quatro momentos de cada) e sorteou 60 recantos com gente e o Tutu perto na hora de ganhar o brinquedo: grade sempre igual à refeita do zero, ninguém preso.

## Trigo rebalanceado e estradas (25 dez)

Pelo Claude, com a direção aprovada pelo Jean e pelo GPTÉCO. Nada novo no save, sem revisão separada. Aprovada pelo GPTÉCO em 25 dez até a a5a66e6 (sete suítes, sem 🔴); os 126 a 131% do começo ficam, como margem pro jogador aprender.

**Trigo.** Jogando, a comida acabava rápido mesmo com muito agricultor: um campo só aceitava dois. Medido na Fase 4 sem tela, população fixa, 4 dias, sem contar o primeiro; quanto a colheita cobre do que a vila come:

| Cenário | Antes | 0,35 e carga 10 | 0,40 e carga 12 (ficou) |
|---|---:|---:|---:|
| 40 moradores, 4 campos, 8 agricultores | 74 a 76% | 90% | 103 a 107% (6 sementes, média 105%) |
| 40 moradores, 4 campos, 12 agricultores | 78% | 110 a 115% | 128 a 132% |
| 16 moradores, 2 campos, 4 agricultores | 93 a 101% | 108 a 112% | 126 a 131% |

As duas opções já com três vagas por campo. Com 7 agricultores, os 40 ficam em 105 a 113%; com 16 moradores, os 3 do começo dão 116 a 131%.

**Partida inteira, 80 min, sementes 17, 42 e 93** (o "antes" de quem segue os avisos e de quem fica com 3 agricultores, só 17 e 42)**:**

| Jogador | Antes | Agora |
|---|---|---|
| Segue os avisos | 40 aos 57,7 min; 4,2 a 5,7 min sem comida | 40 aos 57,7 min; nunca falta |
| Planta conforme a vila cresce | 40 aos 57,7 min; 2 a 2,7 min sem comida | 40 aos 57,7 min; nunca falta |
| Faz campo, mas fica com 3 agricultores | 26 min sem comida, ritmo cai a 49 a 64% | 16 a 18 min sem comida, ritmo cai a uns 75% |
| Não planta | para em 22 moradores, 66 min sem comida, ritmo 40% | igual |

- **Distribuição:** a terceira vaga abriu um furo. Quem foi solto num campo enchia ele inteiro antes de o vizinho ter alguém. Agora todo campo com serviço e caminho completa dois antes, e a folga muda de campo ao entregar. Isso tirou uns 5 pontos de cobertura (sem a regra, 111 a 115%).
- **Painel:** um campo diz "Alimenta ≈10" (era 8) e um agricultor conta 6 (era 5). Medido com campo sobrando: 7 a 9 por agricultor; 6 deixa margem pra campo longe, cansaço e idade.

**Estradas (três pedidos do Jean, prints de 25 dez).**

- **Buraco no cruzamento.** Eram os dois erros juntos: a estrada que passava direto pelo cruzamento ficava com o recorte antigo, e as refeitas saíam e voltavam uma por vez, cada uma cedendo o mesmo pedaço pra outra. Agora o que sobra fica no lugar dela na ordem de construção e cada vizinha é redesenhada contando só as que vieram antes. Reproduzido em T, X, curva, quarteirão e obra em andamento (até 1,3 m² sem calçamento), zero depois.
- **Saves com buraco:** o save guarda só o traçado e abrir já redesenha na ordem, então o buraco some sozinho ao carregar. Rua certa não muda: malha comparada ponto a ponto antes e depois de salvar, sem martelo e depois de cada martelada.
- **Clique que copiava o campo.** A obra era procurada pela caixa reta em volta do campo girado, que cobria a rua. Vale também pra casa e celeiro em obra. Com o prédio pronto já estava certo.
- **Partes.** Cada estrada puxada sai separada; numa puxada só, corta na quina de uns 45° ou mais em 2 m. Shift segue nos 5 m.
- **Suíte nova:** `calcamento_test`.

## Rodada 4F, parte 2 · modelos novos dos aldeões (25 dez)

Pelo Claude, com o ok do Jean pra fazer os quatro juntos. Só visual, nada no save, sem revisão separada. Fecha as rodadas da Fase 4. Aprovada pelo GPTÉCO em 25 dez.

- **Corpos:** homem (túnica, cinto, calça na bota), mulher (vestido, avental, trança ou coque), menino, menina, velho (careca, barba comprida) e velha (xale), em código, no esqueleto e nas animações de sempre. Metade dos homens tem barba. As cores de cada pessoa são as mesmas de antes; os dois tons de pele claros e o grisalho desceram um pouco, porque estouravam no sol.
- **Barriga:** três estágios de 2 min, só de perto; o avental sobe por cima dela.
- **Comparado na ilha** com casa, poço, mural, celeiro e Tutu, de frente, de lado, por trás, de dia, no entardecer e de noite; andando, correndo, trabalhando, sentado, pulando, caído, com carga e na mão. Refeito por destoar: pano liso (ganhou trama), perna furando a túnica do velho, xale furado no ombro, chapéu cobrindo os olhos, avental piscando com o vestido, corpo de longe sem pescoço.

| Peso | Antes | Agora |
|---|---:|---:|
| Superfícies e materiais por corpo | 6 | 1 |
| Vértices por corpo, de perto | 3.967 | 1.126 a 1.304 |
| Triângulos por corpo, a menos de uns 12 m | 1.852 (mulher 2.130) | 1.921 a 2.166 |
| Triângulos por corpo, no meio | 1.141 a 1.852 | 741 a 821 |
| Trilhas de animação por clipe | 30 | 21 |
| 120 moradores de perto, desenhos na tela | 2.803 | 1.232 |
| 300 moradores de perto, desenhos na tela | 3.976 | 1.585 |
| 300 de perto, triângulos (tela e sombra) | 1,45 milhão | 1,07 milhão |
| 300 de longe, triângulos (tela e sombra) | 786 mil | 770 mil |

- **Processador, na nuvem, sem tela, vinte medidas de cada (a máquina alterna entre rápida e lenta; vale a rápida):** com 300, passo da simulação de 4,3 pra 4,1 ms, que é empate, porque o código dele não mudou; animação de 2,0 pra 1,6 ms, uns 19% a menos, também na lenta. Com 16, passo igual (0,51) e animação de 0,10 pra 0,09. O acumulado da fase segue nos uns 6%, contra o limite de 15%.
- **Na tela:** os 60% de desenhos a menos aliviam o processador, que é o gargalo do PC do Jean. Quanto isso dá em FPS só medindo lá, com o ok dele.
- **Ossos:** os mesmos 31. Os dos dedos ficaram parados.
- **Suíte nova:** `corpo_test` (3 casos).

## Rodada 4F, parte 1 · velhice e refugiados (24 dez)

Pelo Claude, com o desenho aprovado pelo Jean ([ideia 22](ideias/22-plano-fase4.md)). Revisão separada sem 🔴: 13 partidas sorteadas (uns 535 min simulados, 650 envelhecimentos e 430 mortes no meio do serviço, com mão, Tutu, fogo e demolição), uns 700 ciclos de salvar e abrir, dois saves da 4E rodando 11 min. Dois 🟡 corrigidos na hora (o idoso colhia a 100%; a vila vazia mostrava o aviso do trigo), outros dois em [bugs raros](backlog.md#bugs-raros-resolver-no-balanceamento).

**Partida de 16 até 40** (jogador que segue os avisos): 57,7 a 57,8 min nas sementes 17, 42 e 93, igual à 4C, 4D e 4E. Só um dos do começo envelhece antes disso.

**Depois dos 40** (230 min, a reage até 150)

| Jogador | População | Idosos no pico | Fim |
|---|---|---:|---|
| Continua construindo e repondo (semente 17) | cresce sem parar | 14% | 119 aos 150 min |
| Para de construir, só repõe ofícios (17 e 93) | de 38 a 45 | 38% | 43 |
| Larga o jogo aos 40 (17) | 45 até os 160 min, depois cai | 48% | 17 |
| Não faz nada desde o começo (17, 42 e 93) | 20, sem comida desde os 15 min | 100% | refugiados por volta dos 165 min, 2 idosos ainda vivos |

- **Troca de geração:** dos 80 aos 200 min os do começo e as primeiras levas morrem, no máximo 6 em 5 min. Quem repõe os reprodutores nunca vê a vila encolher de verdade.
- **Quem larga aos 40** vê "Os casais estão envelhecendo" perto dos 160 min e "Falta reprodutor" em seguida, com uns 30 adultos pra reagir.
- **Refugiados são raros:** com comida, a criança secreta resolve antes. Só vieram pra quem deixou a vila sem comida até sobrar só idoso.
- **Desempenho na nuvem, sem tela, 300 moradores, cinco medidas de cada (mediana do passo):** fim da Fase 3 3,54 ms, 4E 3,73, 4F 3,74. A fase inteira custou uns 6%, contra o limite de 15%. FPS de verdade fica pro PC do Jean.
- **Suíte nova:** `velhice_test` (15 casos). `equilibrio_test` não dá mais ofício a idoso.

## Rodada 4E · sono (24 dez)

Pelo Claude, com o desenho aprovado pelo Jean ([ideia 22](ideias/22-plano-fase4.md)) e três cuidados dele e do GPTÉCO: descanso progressivo, exausto solta todas as reservas, criança dorme sem atrasar o crescimento. Revisão separada sem 🔴 nem 🟡: 5 partidas sorteadas (20 a 70 moradores, 230 vezes salvando e abrindo, com exaustão forçada, mão, Tutu, fogo e demolição), 163 saves com trigo nas costas, saves da 4D de dia e de noite.

**Partida seguindo o aviso amarelo** (80 min, sementes 17, 42 e 93): 40 moradores aos 57,7 min, igual à 4D (57,7 a 57,8). Ninguém cansou; o mais tempo acordado foi 1023 s, e cansado começa em 1200. Só reagindo ao vermelho (semente 42), 60,3 min e 1051 s.

**Vila parada de 30 moradores, 6 dias**

| Vila | Cansados (parte do dia, vila toda) | Dormindo ou indo dormir de dia | Ritmo médio |
|---|---:|---:|---:|
| Cama pra todos, com comida | 0% | 0% | 100% |
| 9 sem cama, com comida | 5% no 2º dia, 13% no 3º, 17% do 5º em diante | 0% até o 3º dia, depois 2% | 98,5% |
| Cama pra todos, fome a 40% os 6 dias | 0 a 5% | até 1% | 40% |
| 9 sem cama, fome a 40% os 6 dias | até 17% | até 2% | 40% |

- **Sem cama:** quem dorme na praça fica cansado em mais da metade do dia e, do 4º dia em diante, cochila no fim da tarde. Quem tem casa não sente nada.
- **O descanso ficou mais rápido no meio da rodada** (10 por segundo em casa, era 6): com 40% do ritmo por dias, quem demorava pra voltar dormia pouco e acumulava, e o sono virava um segundo castigo da fome.
- **Desempenho na nuvem, sem tela** (4D e 4E, duas medidas): 16 moradores 0,46 e 0,46 ms por passo (mediana); 300, média de 4,4 a 5,4 e de 4,6 a 5,4, dentro da variação da máquina. A conta do sono custa 0,003 ms por passo com 300.
- **Suíte nova:** `sono_test`. Na `avora_test`, a parte de moradia falhava às vezes desde a 4C (o sorteio põe um casal na casa conferida; aconteceu igual na 4D): agora aceita os dois casos.

## Rodada 4D · fome e avisos de comida (24 dez)

Pelo Claude, com o desenho aprovado pelo Jean ([ideia 22](ideias/22-plano-fase4.md)). Revisão separada sem 🔴: 54 vezes salvando e abrindo no meio de partidas (27 em crise), saves da 0d54420, vilas de 70 a 87 pessoas a 40% do ritmo sem ninguém travar, cliques de verdade no aviso. Três detalhes dela corrigidos (socorro lento, aviso segurando o arrasto da câmera, deslize que não terminava fora do limite); o resto no [backlog](backlog.md#bugs-raros-resolver-no-balanceamento).

**Contas da 3E refeitas com agricultores** · 80 min por partida, sementes 17, 42 e 93, 1 reprodutor a cada 5 adultos. O jogador automático leva 15 s pra notar um aviso e faz uma coisa a cada 10 s.

| Quem cuida da comida | 40 moradores aos | Sem comida em 80 min | Pior ritmo |
|---|---:|---:|---:|
| Planta antes do aviso | 58 min | 2 a 3 min | 82 a 89% |
| Reage ao amarelo | 58 | 4 a 6 | 80 a 87% |
| Só reage ao laranja | 58 | 9 a 10 | 84 a 86% |
| Só reage ao vermelho | 61 a 65 | 19 a 23 | 40% uma vez, por 1 a 2 min |
| Faz campo, mas fica com 3 agricultores | 58 | 24 a 26 | 69 a 75% |
| Nunca planta | nunca (para em 22) | 66 | 40% direto |
| Um dia inteiro sem comida, depois reage | nunca em 80 min (36 a 37) | 36 a 38 | 40%; sai do vermelho uns 12 min depois |

- **Primeira noite:** quem planta passa quase sem falta (chega nela com 23 a 40 de comida e amanhece a 90% ou mais). Quem espera o laranja fica 4 min sem comida de noite, que não contam, e amanhece perto de 85%. Quem não faz nada amanhece bem e chega aos 40% aos 22,8 min.
- **Vermelho sem laranja antes:** nenhuma vez em 21 partidas, e nenhuma em mais 9 com o laranja novo.
- **Laranja mudou no mesmo dia (Jean):** "sempre abaixo de 5 min" ficava aceso de 54 a 77% da partida, quase sempre com campos e gente bastando, porque a vila grande vive com 2 a 5 min de reserva. Agora, com a produção bastando, só abaixo de 2 min: 18% do tempo com quem planta antes e 34 a 38% com quem reage ao amarelo. Continua vindo sempre antes do vermelho (9 partidas de 80 min), 40 moradores seguem aos 58 min, e no máximo um laranja por partida durou menos de 15 s. As três primeiras linhas da tabela já são com essa regra. A crise passou a acabar com 6 min guardados, senão o 1× voltava até cinco vezes por partida.
- **Trigo pingando segura o ritmo:** cada entrega devolve parte do ritmo, então os 40% só aparecem com zero de verdade. Olhar no balanceamento.
- **Desempenho na nuvem, sem tela** (0d54420 e 4D): 16 moradores 0,39 e 0,41 ms por passo (mediana); 300, de 3,7 a 5,7 e de 3,9 a 5,6, dentro da variação da máquina. Medido à parte, a conta da fome custa 0,001 ms e o `folego` dos 300, 0,1 ms.
- **`equilibrio_test`:** passou a exigir a vila acima de 75% do ritmo pra quem cuida dos campos. **Suíte nova:** `fome_test`.

## Rodada 4C · casais, gravidez e criança secreta (24 dez)

Pelo Claude, com o desenho aprovado pelo Jean ([decisões](planejamento.md#decisões-da-noite-de-23-dez-depois-da-4b)). Revisão separada sem 🔴 em jogo normal: 34 partidas sorteadas, uns 300 nascimentos, 34 crianças secretas e uns 300 vezes salvando e abrindo. Seis detalhes dela corrigidos (o + pegava gente de luto, reprodutor sem par possível não avisava, órfão travava a mudança do casal, bebê sem casa nascia dentro do lote, grávida sem casa não achava vaga, um teste dependia da sorte). Dois ficaram no backlog.

- **Partida até 40** (sementes 17, 42 e 93), com 1 reprodutor a cada 5 adultos, como o aviso cobra: 57,8, 57,8 e 57,7 min. Falta de comida: 1,3, 1,3 e 0 min, só no fim. Na 4B.1 eram 21 min, com 3,3 a 3,8 sem comida: crescendo devagar, a primeira noite não pega mais a vila desprevenida.
- **Outras proporções:** 1 a cada 4, 48 min; 1 a cada 3, 39.
- **Sem designar ninguém** (só os 2 do começo): não chega aos 40. Para em 34 aos 90 min, com 15 a 19 min sem comida. Agora cuidar da vila faz diferença.
- **Desempenho na nuvem, sem tela** (passo da simulação, 67ab62f e 4C): 16 moradores 0,48 e 0,47 ms; 300 moradores 4,1 a 4,6 e 3,9 a 4,2. Igual. A conferência das famílias custa 1,4 ms com 300 (pior caso 16), a cada 5 s, dividida em três passos.
- **Saves:** dois da 67ab62f abrem, ganham dois reprodutores e rodam 15 min.

## Mural da vila no lugar do poste dos ofícios (23 dez)

Pelo Claude, com o ok do Jean, que achou o marco da 4A muito abaixo dos outros modelos. Um pilar com placas chegou a ficar pronto e foi descartado: a praça não pode ter símbolo nem ficar limitada pela quantidade de profissões.

- **Modelo** (`godot/marco.gd`): quadro de madeira entre dois postes, telhadinho de duas águas, mureta de pedra em fiadas e seis papéis pregados em cada lado. Usa os materiais do `poco.glb`, sem textura nova, com menos de 2 mil triângulos. Lugar, lote e função iguais: clicar abre o painel e soltar aldeão ali tira o ofício.
- **Comparado na cena** com o poço, o celeiro e as casas, de perto, de lado, na distância de jogo e de noite, e refeito até combinar. Virou regra no [AGENTS.md](AGENTS.md#regra-de-modelo-3d-novo).
- **Painel:** mostra só os ofícios liberados (`Oficios.exige`). Hoje os três vêm desde o começo e nada muda pra quem joga. Cabem 10 linhas na tela sem mexer no desenho.

## Auras só quando precisa (23 dez)

Pelo Claude, a pedido do Jean, no lugar de "fraca no resto". Com o painel do marco aberto, todos com ofício mostram a aura; com um aldeão na mão, só a dele, debaixo dos pés; no resto do tempo nenhuma, e nada é desenhado. Aparece e some em um quarto de segundo, também com o jogo pausado. O desenho no chão é provisório: a aura no corpo do aldeão está anotada no [backlog](backlog.md).

## Construir em cima de gente (23 dez)

Ideia do Jean, com o ok dele, pelo Claude e com revisão separada.

- **Regra:** aldeão e Tutu não deixam o molde vermelho, em nenhum prédio. Ao confirmar, a grade de caminhos fecha na hora e quem está no lote sai em linha reta pela borda mais perto com caminho (`rotinas.esvaziar_lotes`, estado `desocupar`; `tutu.desocupar`). A obra só chama construtores com o lote vazio (`obra.vazio`). Depois de 12 s (`PRAZO_PARA_SAIR`) o jogo põe do lado de fora quem sobrou.
- **Fora da regra:** campo de trigo e estrada não fecham a passagem, então ninguém precisa sair. Quem dorme em casa, está na mão, no ar ou com o Tutu não conta. Caído, em chamas ou fugindo termina antes.
- **Save:** nada novo. Obra sem trabalho feito confere o lote de novo ao carregar.
- **Achados da revisão, corrigidos antes de subir:** em prédio girado, a folga somada por eixo fazia a quina contar uma célula livre como lote, e a obra podia nunca começar; quem levava material de outra obra largava a pilha embaixo do prédio novo (agora ao lado, em `suprimentos.interromper`).
- **Teste:** `lote_ocupado_test`, nove casos. Falha sem a espera, sem a saída, sem o prazo e sem as duas correções da revisão.

## Campo recusado no canto entre dois campos (23 dez)

Pelo Claude, com o print e o save do Jean: canto livre e plano, encostado em dois campos, e só "Local inválido".

- **Causa:** `construcao.validar_predio` conferia a caixa alinhada ao mundo (`lote`) do molde girado. No campo, que tem 9,3 m, ela passa uns 2 m do lugar de verdade e pegava os aldeões trabalhando no campo ao lado (no save, um deles a 2,5 m) e o celeiro vizinho. Em 3 min simulados no save, o canto ficou recusado em 81 de 180 conferências, e o lado do celeiro em todas. Mesma família da estrada ao lado de casa girada, logo abaixo.
- **Correção:** o campo confere o próprio quadrado girado contra o lote girado dos prédios (`lote_no_campo`, `dono_do_lote`), com a mesma folga de 0,5 m, e contra pedras, pilhas e árvores. Gente não impede campo: ele não fecha a passagem, nem em obra. As árvores fora do quadrado também deixam de sumir ao confirmar. Casas e os outros prédios seguem pela caixa, porque a grade de caminhos também usa a caixa.
- **Aviso:** toda recusa de prédio diz o motivo (construção, Tutu, campo, gente, pilha, pedra, água, altura, rua ou praça, ladeira).
- **Teste:** `testar_canto` em `campo_test`, em seis giros. Falha no código anterior. No save do Jean, o canto passou a aceitar nas 180 conferências.

## Tutu repetindo a madeira (23 dez)

Pelo Claude, com o print e o save do Jean: armazém em 100 e o Tutu ao lado das pilhas com um pinheiro na mão, sem parar.

- **Causa 1:** `patio_usavel` pergunta a `lugar_de_arvore`, que conta a área do Tutu (`fixos[indice_tutu]`). Ao chegar perto das pilhas ele mesmo as "fechava", o pátio aparecia sem espaço e ele largava o tronco ali. Quando saía de cima, o pátio abria de novo e ele voltava a buscar.
- **Causa 2:** `tem_lugar` aceitava qualquer vaga. Com 1 a 3 vagas e o pátio cheio ele trazia 4, entregava uma parte, largava o resto e pegava o mesmo tronco depois.
- **Correção:** `lugar_de_arvore(q, com_tutu)`; `madeira.cabe_tudo` e `tutu.onde_guardar` exigem lugar pra carga inteira (vagas primeiro, pátio depois). Trava geral: largou sem entregar ou passou 90 s com o mesmo tronco, fica 90 s sem buscar.
- **Teste:** `testar_tutu_repetindo` em `armazens_test`. Em 10 min simulados, o código anterior fazia 32 viagens com 23 troncos largados; agora são 7 e nenhum.
- **Parar no 100** (decisão do Jean no mesmo dia): o Tutu só sai atrás de madeira com vaga pra carga em armazém, qualquer um deles. O pátio só recebe a carga que já estava com ele quando encheu. Troca a regra de 22 dez, em que ele completava as 2 pilhas. Pedra não muda: o Tutu não carrega pedra.

## Estrada recusada ao lado de casa girada (23 dez)

Pelo Claude, com o ok do Jean. No print dele, a rua continuava reto por cima de grama livre e o jogo dizia "Passa por cima de construção ou de rua".

- **Causa:** `construcao.livre` media a estrada contra `vila.fixos`, que são caixas alinhadas ao mundo. Com a casa girada junto com a vila, o canto da caixa passa do lote e chega no eixo da rua. Uma casa cujo centro fica a menos de uns 1,2 m da ponta reprovava o primeiro ponto do prolongamento, e uma rua nova entre casas já feitas era sempre recusada. A emenda entre as ruas não tinha culpa.
- **Correção:** o ponto que cai na caixa ainda passa por `encosta_no_lote`, que confere o quadrado girado do prédio, pronto ou em obra, com a mesma margem de meia estrada. Templo, poço, depósito inicial e Tutu seguem pela caixa. Prédio contra prédio não mudou.
- **Teste:** `estrada_test` repete o print com as obras em 19 posições, compara cada ponto com a distância real ao prédio em 13 ângulos com e sem curva, e os aldeões constroem o trecho entre duas fileiras. Falha no código anterior.
- **À parte:** `testar_tema` já falhava desde f1806cf por causa da tabela do testador de FPS, que não é tela do jogo; `desempenho.gd` saiu dessa conferência.

## Rodada 4B · idade, sexo e moradia (23 dez)

Pelo Claude, com o desenho aprovado pelo Jean ([ideia 22](ideias/22-plano-fase4.md)). Revisão separada aprovada, sem 🔴: 18 partidas, 16 h simuladas, mais de mil vezes salvando e abrindo. Três 🟡 e uma 🔵 dela corrigidas (jovem salvo na hora de crescer, mudança de quem está saindo pela porta, vila sem nenhum casal, filho adulto contado como casal).

- **Partida até 40** (sementes 17, 42 e 93, designando): 21,2, 21,7 e 21,2 min. Na 4A eram 11 a 12. Casa nova não traz mais gente e criança não trabalha, então a primeira noite cai antes dos 40: as obras param 5 min e faltam de 3,3 a 3,8 min de comida (na 4A, nenhum até os 40; a falta vinha logo depois). Nascer mais rápido não resolve: com um bebê a cada 20 a 30 s dá 19 min. Ficou o intervalo de sempre.
- **Sem designar ninguém:** 21,2 a 23,3 min. A diferença entre cuidar e esquecer os ofícios quase some nesta fase, porque o ritmo depende de nascimento, comida e noite. Repetir depois da 4C.
- **`equilibrio_test`:** faixa nova de 18 a 25 min e até 5 min sem comida, provisória até a 4C; com `--sem-designar` só mede.
- **Corpos:** mulher e criança são outra malha no mesmo nó, feita uma vez de cada (2 a 4 ms). O cabelo e a saia entram nas partes que já existiam, com versão simples nos níveis de longe. No lote da multidão as peças vão em todos e o shader some com elas nos homens, sem lote novo.
- **Desempenho na nuvem, sem tela** (passo da simulação, Fase 3, 4A e 4B): 300 de perto 5,20, 4,82 a 5,06 e 4,68 a 4,81 ms; 1.000 de perto 11,7, 11,0 e 10,8; 1.000 de longe 9,3, 7,7 e 7,6. Igual dentro da variação. A conferência de idade e moradia custa perto de 2 ms com 300 pessoas em 100 casas, uma vez a cada 5 s. FPS falta medir no PC do Jean.
- **Saves:** o do Jean de 22 dez (74 moradores), um da Fase 3 e um da 4A (27) abrem, rodam 15 min e gravam de novo.

## Rodada 4A · ofícios (23 dez)

Pelo Claude, com o desenho aprovado pelo Jean ([ideia 22](ideias/22-plano-fase4.md)) e revisão separada: nenhum 🔴; três 🟡 corrigidos (construtores que viram livres no meio da obra, livre preso esperando material, agricultor que não largava a estrada).

- **Um agricultor alimenta uns 5 moradores** (3 dias simulados, 40 moradores): 2 seguram uns 12, 4 uns 20, 8 uns 37. Com 40, dá 6 campos e 8 agricultores (98%). O painel e o aviso usam o menor entre campos e gente. Caiu o teto de 40% da vila nos campos: quem limita são as vagas e os agricultores.
- **Partida até 40** com jogador que designa (sementes 17, 42 e 93): 11,1 a 12,0 min, sem falta de comida. Na Fase 3: 10,9 a 11,2. Quem nunca designa ninguém além dos 3 iniciais (semente 17): quase 20 min, com 5,7 min sem comida. A dificuldade ficou.
- **Construtor vai na frente:** no primeiro teste as casas levavam o dobro, porque o construtor só saía depois de todo o material chegar. Agora ele espera na obra enquanto os livres carregam (casa em 73 a 78 s; na Fase 3, 68 a 72). Se o material se perde no caminho, ele mesmo busca.
- **Ajuda de 4 de trigo por crise** entrou agora, e não na 4D como dizia a tabela da ideia 22: o texto do Jean põe isso no trabalho do livre. A crise começa com a comida em zero e só acaba com 10 min guardados.
- **Desempenho na nuvem, sem tela, contra o fim da Fase 3:** com 300, passo da simulação de 4,4 a 4,9 ms antes e de 4,2 a 4,7 agora (perto), igual dentro da variação da máquina; com 1.000, 10,2 e 9,2. Auras: 0,1 ms com 300 e perto de 0,5 com 1.000. FPS de verdade falta medir no PC do Jean.
- **Saves:** dois saves feitos com o código da Fase 3 (27 e 40 moradores) abrem e rodam 15 min.

## Rodada 3E · consumo e fechamento da Fase 3 (23 dez)

Pelo Claude, com a proposta aprovada pelo Jean e revisão separada (nenhum 🔴; um 🟡 no backlog).

- **Medido antes de mexer** (população fixa, 4 dias simulados): cada campo de 86 m² sustenta 7,2 a 7,9 moradores, porque com a noite saem 1,5 safra por dia. Com 40 moradores, 4 campos cobrem 76%, 5 cobrem 95% e 6 cobrem uns 116%. O rendimento ficou em 0,30 por m²: 5 campos no limite e o sexto de folga, dentro do planejado. De dia, 5 a 6 dos 40 ficam na lavoura, 12 no pico.
- **Consumo** em `celeiros.gd`: a cada 5 s, do celeiro mais cheio, fração guardada em 48 avos, sem dívida quando acaba. Igual em 1×, 2× e 3×.
- **Primeiro campo verde:** os 60 iniciais duram uns 9 min com a vila crescendo rápido e um campo broto leva uns 8 até a primeira entrega. Verde, leva uns 5. Uma vez por partida, gravado na cidade.
- **Aviso:** só a reserva não serve de gatilho. Com a vila grande ela vive abaixo de 10 min mesmo com campos sobrando (aceso de 74 a 100% do tempo na simulação); por isso o amarelo exige também campos de menos.
- **Partida até 40** (sementes 17, 42 e 93, primeiro campo no primeiro minuto): primeira entrega aos 6 min, 40 moradores entre 10 e 11 min, nenhum minuto sem comida. Depois dos 40, a primeira noite ainda deixa de 2 a 5 min sem comida (6 se o campo só sai aos 3 min); no ritmo planejado para a Fase 4 (40 aos 47 min), nenhum na partida simulada.

## Revisão do GPTÉCO da varredura e da 3D (23 dez)

De 545bd9e até 549cab3, com as 22 suítes passando na máquina dele. Aprovados: faxina, paisagem, colheita, molde e ladeira, bolsões entre casas, construções e pedra. Corrigidos em seguida:

- 🔴 **Carregar pelo menu principal fechava o jogo.** Os cinco figurantes da praça são filhos da ilha; ao trocar de ilha, `partida.passeio` guardava os da antiga e `comecar()` soltava de novo. Já existia antes da varredura. Agora `descartar_ilha()` tira os figurantes primeiro (carregar e voltar ao menu).
- 🟡 **Ilha sem um dos modelos ficava em "Carregando a ilha".** A cena abre mesmo sem o arquivo. `partida.falta_arquivo` confere todos os modelos da cena, `avora.montada` exige o chão e os nós essenciais, e sem chão depois de 120 passos a partida avisa. Nos três casos entra a importação automática, uma vez só.

Ficam: gravar sem campo obrigatório e `terminar()` da demolição em dobro no backlog (bugs raros); mínimo de dois no campo com menos de cinco moradores fica assim, para a vila se recuperar; alcance da pedra espera o Jean jogar.

## Rodada 3D · plantio, colheita e entrega (23 dez)

Pelo Claude, com revisão separada (nenhum 🔴; dois 🟡 corrigidos).

- `campos.gd`: estágio `PREPARO` depois da ceifa; `trabalho` (2,7 s por m², ceifa e preparo), `feixes` (comida cortada à espera) e a conta exata da safra pelo andamento do corte. `convocar` chama os livres por `rotinas.reservar`, um por campo antes do segundo, até `PARTE_NO_CAMPO` (40%) da vila. A ceifa vem de um lado e o preparo volta; o aldeão acompanha a beira. Restolho e feixes em MultiMesh, sem malha nova por passo.
- `celeiros.gd`: `acesso(n)` escolhe a célula de entrega. Olha as células livres até 2 m em volta do lote, separa em pedaços contínuos e testa cada pedaço uma vez até a praça, o da porta primeiro (guardado 8 s). `rota`, `partir`, `chegada` e `despachar`, com vaga reservada no celeiro (`Saldo.entradas`).
- `rotinas.gd`: `Morador.campo`, `vaga` e `trigo` (separado de `carga`, que é sempre madeira ou pedra). Interrompido, ele guarda o trigo e retoma: celeiro, senão devolve a um campo, senão leva pra casa e tenta de novo a cada 10 s.
- Celeiro cheio: o campo segura até uma safra em feixes e replanta; a seguinte espera em pé. Celeiro demolido: quem vinha entregar vai pra outro. Campo demolido: os feixes vão pros celeiros com espaço, o resto se perde (a dica avisa).
- Save: campos opcionais, com validação; saves da 3C abrem.
- Espiga do dourado refeita (fuso com barbas, no lugar do losango): de ~10 mil para ~24 mil triângulos por campo dourado.
- Revisão separada: campo cercado gastava rotas impossíveis a cada 5 s (até 61 ms num passo) e agora é conferido antes, de dentro pra fora; quem passeava com trigo por não ter porta alcançável demorava a entregar depois de o celeiro reabrir. Dela também: 37 idas e voltas de save iguais, 131 arremessos de aldeão, 110 moradores por um dia inteiro com passo médio de 2,2 ms.

## Correções da revisão do GPTÉCO e ímã das construções (22 dez, noite)

Pelo Claude, com a revisão do GPTÉCO das correções 1 a 5 (todas aprovadas, 17 execuções OK) e o save do Jean da estrada parada.

- Estrada (1d46507): `rotinas.posto_de_trecho` testa o lado de costume, o oposto e o meio do trecho e vale o primeiro com rota até a praça (`posto_acessivel`, guardado 8 s por trecho). Sem nenhum, `trecho_com_acesso` pula o trecho e a obra mostra "Sem acesso" (`obra.sem_acesso`, texto SEM_ACESSO_OBRA); "Falta madeira" some assim que acha madeira de novo. No save do Jean o trecho 3 caía numa ilhota de 3×3 células entre quatro casas.
- Tutu (75b6bdd): ajudar e ter lugar pra madeira viraram decisões separadas; sem lugar, ele não escolhe vítima no lugar de buscar árvore.
- Estrada (3ee12fe): canto da junção do lado de fora da ponta da rua antiga fica reto (`alem_da_ponta`); `encostar_na_praca` ao confirmar.
- Ímã: `Ficha.frente` (casa, armazém, celeiro) e `Ficha.espacar` (casa); `construcao.ima_da_rua` (AFASTAMENTO_DA_RUA 0,84, ESPACO_ENTRE_CASAS 5,5, alcance 3 m), Shift ou `sem_ima` soltam; `ponto_de_entrega` (frente da porta, servirá pra 3D) e `entrada_da_rua` (onde a ponta da estrada atraída para, fora da margem do lote). Suíte `ima_test`.

## Rodada 3C · campo de trigo (22 dez)

Pelo Claude, depois da revisão do GPTÉCO da 3B (aprovada, com o cuidado da porta do celeiro anotado pra 3D).

- `campos.gd` (novo): os três campos do mapa viram campos de verdade nos dois mapas (o modelo antigo só esconde), cada um num estágio pela distância ao celeiro inicial (dourado, verde, broto). Broto 3 min, verde 3 min, dourado esperando a colheita; crescimento no tempo da simulação, de noite também. Uma chuva por safra, até 10 m da borda, completa o estágio. Terra com sulcos e estacas acompanhando o relevo; plantas em MultiMesh por campo (~470), malha por estágio.
- `catalogo.gd`: ficha Campo (2 madeiras, 30 s de obra, ~86 m², aba Vegetação, sem andaime, só chão leve). As fichas ganharam `aba` e `descricao` para o menu de construções da 3C.1.
- Pronto, o campo construído não bloqueia a passagem, como os do mapa; casa, estrada e árvore nova não entram em nenhum campo (`campos.ocupa` no lugar do retângulo fixo de `construcao.livre`).
- Dica da mão livre: estágio, minutos até colher, trabalhadores (0 até a 3D) e "alimenta ≈10" (contas da ideia 18 com a área real).
- Save: `campos_iniciais` na cidade e `campo` na obra, com validação; saves sem o campo abrem com os estágios da partida nova. Martelo tira o construído (1 madeira volta) e recusa os do mapa.
- Suíte `campo_test`; CMP-01 a CMP-08 na bateria. Sem revisão separada do Claude (save só ganhou campos novos e opcionais; a física não mudou).
- Revisão do GPTÉCO (74068fb): um 🔴. O martelo e a cópia usavam a caixa de 4,6 m dos prédios no campo, então com a câmera a 31° e 49° a mira numa estrada a 2,35 m da borda pegava o campo. Corrigido: `Ficha.mira_no_chao` (só o campo) e `construcao.mira_no_lote`, usado por `predio_no_raio` e pelas obras em `demolicao.alvo_em`; o campo entra na mira só com o ponto do chão dentro do lote. Teste do cenário dele no `campo_test` (falhava antes). Junto: as plantas medem o relevo uma vez a cada 0,5 m e um campo por passo (menos raios no começo), e o `ciclo_test` passou a medir a pausa depois do quadro em que os aldeões ainda andam o tempo que já tinha passado (falhava às vezes, também na 3B).
- Campo colado em campo (Jean jogando, 22 dez): o campo em obra entrava nos `fixos` como prédio e o molde do vizinho exigia 0,5 m de folga do retângulo alinhado ao mapa (maior que o campo girado). Agora a obra de campo fica em `campos.em_obra` (ocupa o chão como o pronto, sem fixos e sem bloquear a passagem); o molde de prédio confere os campos pelo retângulo girado inteiro (`campos.invade`, campo com campo encosta com 5 cm de tolerância) e o de campo gruda na borda do campo mais perto a até 1,5 m, com o giro dele, alinhado na fileira quando a diferença é menor que 1,5 m (`campos.encaixar`). O chão aplainado ao lado não mexe mais no chão de um campo (`chao.protegido`). CMP-09 na bateria.

## Rodada 3B · celeiro e comida (22 dez)

Pelo Claude, depois da revisão do GPTÉCO da 3A (aprovada): Lua visível a 8° com a luz ainda vindo dos 26°; reza noturna nos bugs raros. Revisão separada da parte de save: nada grave; corrigido o celeiro de save antigo olhar as pilhas do save antes de escolher o lugar; dois 🟡 no backlog.

- `celeiros.gd`: comida por celeiro (200), total da cidade, sacos (um grupo a cada 20, até 10, alternando as baias, primeiro embaixo), dica da mão, demolição levando a comida pros outros celeiros, celeiro inicial e o lugar livre mais perto para saves antigos.
- `catalogo.gd`: ficha Celeiro (12 madeiras, 4 pedras, 100 s de obra) e o modelo em código pela ideia 20 (1,5× a largura e 1,15× a altura da casa, base de pedra, tábuas cor de mel, telhado terracota, espiga no frontão, porta dupla, duas baias).
- `arquivo.gd`: `celeiro_inicial` (comida e lugar) na cidade e `celeiro` em cada obra de celeiro pronta, com validação. Versão do save não mudou.
- Nascimento e o morador que chega com casa nova só com comida; painel com comida, aviso de celeiros vazios e adultos, crianças e vagas livres com o mouse em cima. Estrada foi pra fileira do martelo (a barra de prédios encostava nos milagres).
- Decisão do GPTÉCO no planejamento: campos atuais (~86 m², ~26 por colheita) e economia para 5 a 6 campos aos 40.

## Rodada 3A · dia de 20 min, noite e velocidades (22 dez)

Pelo Claude, com revisão separada curta (save e física): nada grave; cinco 🟡 corrigidos na hora (pausa pelo botão guarda a velocidade pro Espaço, tempo de jogo da vitória pelo tempo simulado, carregador parado sem armazém larga a carga e vai dormir, céu certo na tela inicial de um save noturno, monitor de deslize conta 60 passos por segundo de simulação). O céu passou a atualizar uma vez por quadro. Ritmo não é salvo: carregar volta em 1×.

- `ciclo.gd`: hora do céu (0 = começo do amanhecer), dias e tempo simulado; saves sem o campo abrem às 5 min do dia.
- `ceu.gd`: sol percorre o céu e vira luz azulada da lua de noite (a mesma DirectionalLight, sem luz nova); céu, ambiente e mar pelo período; 700 estrelas em lote surgindo aos poucos; lua; templo com cópia aditiva dourada e mancha de luz na praça; janelas pelo vidro (#394249) da malha da casa, uma MultiMesh por modelo, cada casa acende quando há alguém em casa e apaga numa hora própria da noite.
- `rotinas.gd`: de noite `distribuir()` não dá tarefa nova e manda os livres pra casa; quem construía solta a obra; quem cortava leva o que tem; ninguém reza nem passeia.
- `avora.gd`: `definir_ritmo` (ticks 60×k, time_scale k, até 9 passos por quadro em 3×); `tempo` virou relógio real; interação uma vez por quadro em 2× e 3×. `partida.gd` volta o motor ao normal no menu, na tela inicial e na vitória; salvamento automático em tempo real.
- Medição na CPU da nuvem (Engine.max_fps 60, sem placa de vídeo): 3× segura 3 s simulados por segundo com 300 e 1.000 aldeões, de dia e de noite (quadro médio 6,9 ms com 300 e 16 ms com 1.000). FPS de verdade em 3× e de noite fica pra medir na 1050 Ti (CIC-07).
- `equilibrio_test`: 40 moradores entre 9min27 e 10min25 nas três sementes (a noite começa aos 10 min de partida nova).

## Revisão do GPTÉCO das Rodadas E e F (22 dez)

Aprovadas até 1eee5df. Um 🔴 corrigido: no item 17, `demolicao.mesmo()` achava que a seleção não tinha mudado quando os dois lados de um cruzamento em T caíam no mesmo trecho de 5 m, então o destaque ficava no lado errado e demolia esse lado. Agora compara também os pedaços marcados (`mesmos_pedacos`). Teste do cenário dele em `demolicao_test.gd`. Três 🟡 foram pros Bugs raros (dedos do martelinho, centro do cruzamento, aviso de instâncias no fim da suíte).

## Item 13 · construir em desnível (Rodada E, 22 dez)

Pedido do Jean (21 dez): em desnível leve o jogo aplaina em vez de recusar. `godot/chao.gd` mexe nos vértices da grade do chão (281 × 281, passo 1,64 m) sob o lote e recalcula as normais em volta; leve aplaina na média, médio só corta o alto e põe base de pedra, íngreme recusa. A colisão do chão saiu do `create_trimesh_shape` único e virou blocos de 20 × 20 células no mesmo corpo, na mesma ordem e giro dos triângulos (conferido), para aplainar custar ~25 ms. Save com a lista dos cortes. Bug que isso resolve: morrinho de grama atravessando a laje da fundação em leve desnível (print do Jean 21/12 11:45).

## Terceira revisão do GPT da Rodada D e regra nova de revisão (22 dez)

O GPT achou dois travamentos de escolha: (1) em `liberar_parados_para_obras` o parado saía da lista antes de a obra aceitar, então obras impossíveis na frente da fila (três santuários pedindo pedra que não existe) gastavam os candidatos e a casa abastecida atrás ficava em 0%; agora ele só sai quando a obra aceita, e o mais perto é achado numa passada; (2) com um livre longe demais (mais de 140 m) a obra ficava sem ninguém: `distribuir` chama `liberar_parados_para_obras` também depois da convocação normal, e `reservar` sem ninguém em alcance não põe a obra em pausa. Testes (e) e (f) em `armazens_test.testar_obra_sem_ninguem`. Jean e GPT combinaram, no mesmo dia, uma revisão do GPT por rodada e a classificação dos achados (ver [AGENTS.md](AGENTS.md)); o que sobrou foi pra [Bugs raros](backlog.md#bugs-raros-resolver-no-balanceamento). Rodada D fechada.

## Segunda revisão do GPT da Rodada D (22 dez)

O GPT aprovou as cinco correções e achou mais um travamento: com todos parados segurando carga e armazéns lotados, estrada e prédio já abastecido (ou que precisa de outro material) ficavam sem ninguém. `rotinas.liberar_parados_para_obras()`, quando ninguém está livre: pra cada obra sem equipe, o parado mais perto é testado só nessa obra (`convocar_obras(livres, so)`); se ela aceita, ele larga a carga numa pilha perto dos pés (`largar_carga`, `chao_perto` a 1–4 m, junta com pilha do mesmo material a até 2 m); se não aceita, continua parado com a carga. Na estrada, a madeira que ele já segura vai pro trecho (`pegar_trecho`), sem largar. Testes dos três casos e de obra que ninguém consegue atender em `armazens_test.testar_obra_sem_ninguem`. Duas revisões separadas (subagente): largada à toa quando a obra não aceitava, parado indo completar outra obra, pilha nascendo longe e estrada sem usar a madeira da mão; tudo corrigido. Rodada D fechada.

## Revisão do GPT da Rodada D (22 dez)

O GPT revisou a main até 9b23ae1 e achou cinco casos, corrigidos pelo Claude em d9b5336. (1) Sem vaga em nenhum armazém, `armazens.rota(..., com_patio)` prefere o armazém cujo pátio ainda cabe a carga (antes ia pro mais perto e ficava parado). (2) `rotinas.chamar_parados`, no começo de `distribuir`, chama os carregadores parados (também com sobra de estrada, `m.madeira`) pras obras de prédio mesmo sem ninguém livre. (3) O save guarda o dono das pilhas do pátio (`patio_de`); saves antigos ficam com o armazém mais perto. (4) Pedra inteira em obra que não usa pedra vai direto pro lado (`acomodar`), sem o armazém vizinho engolir. (5) O save guarda o tempo que falta pro tronco caído virar serviço (`caida_espera`). Os cinco casos viraram teste em `armazens_test`. Revisão separada (subagente) sem achado grave; som da pedra e teste da sobra de estrada ajustados. Sugestão do GPT sobre o rendimento da árvore anotada no balanceamento do backlog.

## Rodada D (22 dez)

Pelo Claude, na ordem 9+10+12, 5, 24, 15, 4, 18. (9, 10, 12) `suprimentos.entregar_da_mao`: o que a obra precisa entra na hora; a sobra vira pilha no chão ao lado do lote (`lugar_ao_lado_da_obra`), juntando antes com pilha do mesmo material encostada; pedra inteira em obra que não usa pedra cai ao lado; pilha na mão segue a mesma regra; sem lugar ao lado, o resto fica na mão como antes. (5) `madeira.excedente` respeita 2 pilhas de pátio por material e armazém (`PILHAS_NO_PATIO`, dono pela meta `patio_de`, pátio até 20 m); `armazens.despachar` deixa o carregador parado com a carga (`sem_vaga`) sem vaga nem pátio; `rotinas.levar_carga_parada` leva essa carga direto pra uma obra; com tudo cheio ninguém junta pilha solta nem tronco caído; pátio primeiro ao abrir vaga. (24) Tronco caído só vira serviço depois de 20 s no chão (`CAIDA_VIRA_SERVICO`) e com espaço. (15) `construcao.copiar` copia obra de prédio (tipo e rotação). (4) `posicionar_barras(chao)` só mostra a placa com a mão no lote ou na faixa da estrada em obra. (18) `Ficha.construtores` (3) e `rotinas.ritmo_da_equipe` (ganhos 1; 0,8; 0,6; 0,4); obras 8–15% mais lentas no trabalho, 40 moradores sem piorar no `equilibrio_test`. Revisões separadas (subagente) em 9+10+12 (duplicação sem lugar ao lado), 5 (loop do carregador, dono do pátio, pilha solta virando pátio, tronco caído com tudo cheio), 24 (cancelar zerando o tempo) e 18 (posto do 4º construtor, teste do equilíbrio); tudo corrigido. Ficou pra Fase 4 a parte (c) do 24 (replantar com tudo cheio).

## Revisão do GPT da Rodada C (22 dez)

O GPT revisou a main até 3e86b6c e achou três casos. (1) Item 29: ao clicar em Seguir o menu fecha e o cursor guardado ainda é o da beirada dele; agora o ponto fica congelado (`congelado_ate_mexer`) até um evento do mouse chegar ao mundo ou a câmera se mexer. (2) Item 8: duas pilhas soltas no mesmo ponto do telhado iam pro mesmo lugar; agora a pilha junta com outra do mesmo material encostada no mesmo prédio (até 2 m das paredes) até a capacidade, e o resto vai pra um lugar sem pilha, árvore ou pedra (`ocupado_por_objeto`); no alcance de um armazém, a entrega vem antes. (3) Item 27: arremesso começando a 0,1–0,2 m do aldeão atravessava; a direção do impacto agora vem da posição anterior da pedra (ou do contrário da velocidade, se ela estava no centro) e a pedra bate uma vez por aldeão a cada 0,4 s, pra não quicar no lugar. Revisão separada (subagente) achou a pedra quicando no centro, o clique sem mexer, a câmera mexendo com o ponto congelado e a ordem com o armazém; tudo corrigido. Testes nos três testes dos itens.

## Segunda revisão do GPT da Rodada C (22 dez)

Sobre 6bf1d2f o GPT aprovou o item 8 e achou dois casos. (29) O movimento na beirada do menu ainda na fila (antes do passo de física) e o clique em Seguir no mesmo intervalo faziam o Tutu disparar: agora `tutu.fechar_menu_pelo_botao()` descarta os movimentos pendentes na área do menu (`avora.descartar_movimentos_em`) e congela o ponto. (27) O intervalo de 0,4 s guardava só o último aldeão: quicando entre dois, a pedra voltava a acertar o primeiro; agora cada pedra guarda o instante da última batida por aldeão (`batidas`). Testes dos dois casos. Rodada C fechada.

## Item 29 · Tutu não dispara com o mouse no menu (22 dez)

Pedido do Jean (21 dez): com o Tutu no modo Seguir, ao clicar em Carinho ou Tapa ele saía correndo. O ponto da mão era calculado pelo raio do mouse através do botão; de frente pro Tutu, o menu fica em cima dele e esse raio caía lá no fundo da ilha. Agora `terreno()` guarda o último ponto do chão e o devolve enquanto o mouse está sobre um controle que segura o mouse (`MOUSE_FILTER_STOP`) ou a até 24 px do menu do Tutu. Teste `testar_mao_no_menu`.

## Item 20 · dedo apontando no lugar certo (22 dez)

Pedido do Jean (21 dez): no modo estrada a ponta da rua seguia a palma e o indicador apontava bem acima dela. Causa: o ponto de contato da mão (`PONTA`) fica no meio dos dedos, 0,6 m ao lado e abaixo da ponta do indicador, e a mão flutua até 1,7 m acima do chão. Agora, apontando (qualquer modo de obra, estrada ou martelo), `aponta` vai de 0 a 1 em uns 0,17 s: o contato passa a ser a ponta do indicador (osso `Ponta0` mais 0,42 à frente), o alvo desce até 0,12 m acima do ponto do mouse e a mão inclina 0,55 rad com o dedo pra baixo, o punho no alto. Teste no começo da suíte (apontar) e em `testar_mao_por_cima` (estrada na grama).

## Item 2 · a mão passa por cima (22 dez)

Pedido do Jean (21 dez): a mão entrava no telhado das casas, na copa das árvores e, em encosta, punho e antebraço afundavam no morro. Agora, a cada quadro, `mao.medir_embaixo` guarda o ponto mais baixo de cada uma das 3×3 colunas da caixa da mão (da ponta ao punho), relativo ao ponto de contato, e os cantos de baixo do que ela segura. `folga_embaixo` mede em cada um o mais alto entre o chão, o telhado dos prédios prontos (caixa girada do item 19), templo, poço, depósito e armazéns (caixa do modelo), árvores, pedras e pilhas (topo da caixa; árvore deitada pela faixa do tronco), e a mão sobe o que faltar mais 0,35 m. `acima` sobe rápido e desce devagar, sem pulo nas quinas. Com um objeto aceso (a mão vai pegar), só o chão conta e ela desce até ele como antes. Puxando o mapa ou apontando (obras, estrada), a ponta fica no ponto do mouse. A bola de fogo sai de onde a mão está. Revisão separada (subagente): corrigidos o objeto segurado passando pelo telhado, a mão sem descer pra pegar no meio de outras árvores, templo e armazéns de fora, a bola de fogo caindo ao soltar, e o custo (9 raios por quadro em vez de 27). Teste `testar_mao_por_cima`.

## Item 27 · impacto de pedra no aldeão (22 dez)

Decisão do Jean (21 dez): colisão de verdade com o corpo, força pelo peso vezes a velocidade, cambalear quando é fraca, quicar pro lado e alinhamento só na queda. Antes, a pedra arremessada que pousava a até 2,6 m derrubava (pela distância) e a que rolava a mais de 4 m/s derrubava quem estava no caminho; solta em cima dele, nada. Agora `pedra_fisica.obstaculo` trata qualquer contato com o corpo no voo e chama `avora.impacto_de_pedra(m, vel, peso)`, com a velocidade em direção a ele: força abaixo de 1 não faz nada, de 1 a 4 cambaleia (`rotinas.cambalear`: 0,7 s parado no lugar, o corpo balança pro lado do tranco e volta, depois ele segue o que fazia), 4 ou mais cai como na B5 (pedrada, alinhamento −5, missão). A pedra quica pro lado (e pra cima, se veio de cima). Exemplos com as pedras do mapa (peso 0,15 a 0,69): pequena a 20 m/s cambaleia, média a 15 m/s ou grande a 8 m/s derruba, qualquer uma solta de 4 m em cima da cabeça derruba se pesar mais de uns 0,25. Save grava em pé quem está cambaleando. Árvore arremessada continua sem derrubar (o tronco não passa por esse ramo). Revisão separada (subagente) aprovou; ajustes: força só pela velocidade em direção a ele, velocidade zerada no cambaleio. Teste `testar_impacto_de_pedra`.

## Item 8 · nada fica dentro de prédio pronto (22 dez)

Pedido do Jean (21 dez): dava pra soltar pilha, árvore ou pedra dentro de uma casa pronta. Decisão dele: sem física nova; a pilha vai pro chão ao lado, no tipo de lugar das pilhas de obra. `predio_embaixo()` acha o prédio pronto (caixa girada do item 19) embaixo do ponto e `lugar_ao_lado()` escolhe o chão encostado nele, do lado de onde veio a mão, tentando oito rumos e até 5 m além da parede, fora de outros lotes. Vale pra pilha (`madeira.soltar`), árvore e pedra (`pousar`) e árvore parada pela física em cima do telhado (desce deitada, no mesmo rumo). A entrega no armazém é conferida antes, pelo ponto onde caiu; obra continua recebendo pela mão. Revisão separada (subagente): corrigidos a ordem com o armazém, a árvore inclinada no telhado, a folga da pilha e o caso sem lugar livre perto. Teste `testar_nada_dentro_de_predio`.

## Item 19 · sem parede invisível em volta das casas (22 dez)

Pedido do Jean (21 dez): árvore ou pedra arremessada perto de uma casa batia numa barreira que não existe. Causa: a árvore batia numa caixa alinhada ao mundo, do tamanho do retângulo do lote (a casa é girada, então o retângulo sobra nos cantos) e com 10 m de altura; a pedra batia no retângulo em qualquer altura até 8 m do chão. Agora `solidos_dos_lotes()` guarda, pra cada prédio pronto (menos depósito e armazéns, que continuam recebendo entregas), a caixa do modelo girada com ele, até o telhado. A árvore usa essa caixa no corpo rígido; a pedra testa a caixa girada com altura (`contra_predio`) e, se cair dentro dela por cima, fica no telhado e escorrega pra fora pelo lado mais perto. `acomodar`, `sobreposto_na_fisica` e a queda do aldeão usam `bate_no_lote()` (eixos separadores), então nada que para colado na parede é empurrado pelo canto do retângulo. Cache por quadro de física, sem o lote do Tutu. Revisão separada (subagente) achou pedra afundando pelo telhado, pouso empurrando pelo retângulo, depósito virando caixa e cache refeito a cada passo do Tutu; tudo corrigido. Teste `testar_parede_das_casas`. A parte (c) do pedido (ao reformar, o que estiver no lote vira pilha) e a área de expansão visível ficam pras reformas 2.3 a 2.7, que ainda não existem.

## Correções das revisões do GPT · Rodada B e passeio (22 dez)

- **Pedrada perto de casa:** a queda vira o corpo pro lado do tranco e a caixa girada podia entrar no lote de uma casa colada. A reacomodação saiu de `pousar()` e foi pra `rotinas.derrubar()` (mão, Tutu e pedra), olhando só os lotes (a pedra que acertou não conta).
- **Sem-teto além dos assentos:** passando dos 32 assentos da praça nova, cada um senta num lugar próprio na grama em volta dela (`lugar_em_volta_da_praca`, anéis de 1,6 m, fora de rua, lote, água, árvore e pedra). Se depois virar lote ou rua, escolhe outro.
- **Parada do passeio:** `parada_livre()` confere o ponto e a célula da grade onde a rota termina (1,8 m de árvores e pedras, fora de lotes) no sorteio, antes de cada trecho e na chegada; se caiu algo ali, ele não pausa e segue.
- **Limites do passeio:** praça e templo deixaram de ter 50% de folga; perto é 25 m e longe 90 m pra todo destino.
- **Teste da volta pra casa:** mede a distância da casa do próprio aldeão (limite 1% fora da rua perto dela; o GPT mediu 0 a 0,43%).

## Passeio perto e longe · item 32a (22 dez)

22 dez, pelo Claude, pedido do Jean de 21 dez ("pode colocar pra eles passearem pra longe também... contanto que prefiram as calçadas"). Com o mapa novo só há a praça e a rua de pedra, e o passeio (só na rede, até 25 m) virava uma faixa de ida e volta. `iniciar_passeio` sorteia perto (25 m) ou longe (90 m, rede inteira ligada à praça) e, em 35% dos passeios, um ponto de grama dos arredores (`ponto_nos_arredores`, `livre_para_passeio`), nunca por último quando há ponto de rua depois: sem isso a volta para casa saía da grama e passava do limite de 15% fora da rua. `rota_de_passeio` substitui a rota só pela rede no passeio e na retomada de rota travada: destino na rede continua só pela rede; destino na grama vai pela rua até perto (alcance 30 m, desvio aceito 1,6 vez mais 10 m) ou pela grama. `pontos_de_passeio` pega uma escolha por via, confere só até 8 pontos e tira pontos de rua dentro de prédios. Na nuvem, 30 moradores: de rua a rua 0% fora da rua, destinos até 57 m do centro (antes 32), mediana 19 m (antes 12). Revisão separada (subagente): sem bug; corrigidos os riscos de custo (pontos de rua repetidos por setor), grama sem rota (2 min fora do sorteio e segundo destino antes de desistir), grama colada na rua e espalhamento dos pontos. Testes: `testar_tempo_livre` (alguns vão longe e à grama, destinos válidos) e `testar_rotas_por_atividade` (de rua a rua fica na rua, pontos dos arredores válidos, até a grama além da rua de pedra a maior parte do caminho é na rua).

## Mapa inicial novo · item 1 (22 dez)

22 dez, pelo Claude, pedido do Jean de 21 dez (item 1) junto com a praça e as estradas a 70% da escala B. Só partidas novas: o save grava `mapa` (2); save sem o campo abre no mapa antigo (1), igual a antes, conferido vértice a vértice e via a via na revisão. Partida decide o mapa em `montar_vila`, antes da ilha entrar na árvore. No mapa novo, `avora.montar_mapa_novo` tira as malhas de terra do `vias.glb` (Mesh2 a Mesh7), encolhe a praça e a rua de pedra para 70% em volta do cruzamento, puxa depósito, poço, Tutu e mão para o centro na mesma proporção, põe o templo em v -8 e as 7 casas nos dois lados da rua de pedra, com a porta para a rua (o caminho da porta liga sozinho). O chão da ilha tem cor por vértice, e a terra das ruas antigas e da praça grande é repintada com a grama em volta (`repintar_chao_de_terra`, uns 60 ms ao abrir). Os vértices do chão não vêm em ordem de grade: cada um é posto na sua célula pela posição. A rua de pedra ficou com as pontas livres para puxar estrada. Estradas novas com meia largura 0,63 e ladrilho 0,25/0,7 por metro, igual à rua de pedra.

Achados pelo `avora_test` no mapa novo e corrigidos: assentos dos sem-teto fixos nas medidas da praça antiga (agora fileiras de 1,6 m dentro da praça e fora da rua, 32 livres); continuar reto pela ponta de uma rua recusava "passa por cima" porque a checagem de cobrir rua de terra valia além da ponta (agora só não vale além de uma ponta livre, o mapa antigo ficou igual); o ponto de passeio aleatório da praça caía dentro do templo (agora fora das construções). Depois da revisão separada: o aldeão arremessado podia acabar com a beira no lote de uma casa da rua, porque a queda gira o corpo depois de acomodado e o deslize só olhava o centro; agora reacomoda se encostar e o deslize para com o corpo em pé. A base redonda do templo (11,9 m) não cabe inteira entre a rua e o fundo da praça de 70%: ficou a rua livre e os degraus de trás passam um pouco da borda. Fica para a praça nova que o Jean quer refazer.

Testes: `testar_mapa_inicial` (mapa novo, mapa antigo, save com e sem o campo abrindo pela partida). Testes que usavam as ruas de terra para ter espaço longe da praça passaram a usar as pontas da rua de pedra ou, nos de traçado e relevo, as ruas antigas só como dado (sem malha), devolvidas no fim. Na volta para casa, no mapa novo o limite é para quem sai da rua a até 10 m de casa (do campo à vila só há grama). As 12 rodadas das suítes TUDO OK.

## Rodada A de 21 dez · pedidos jogando

- **25 · Fluidez ao afastar a câmera** · Depois da correção do relógio da animação, ainda havia saltos de posição a cada três ou seis atualizações. Agora o lote percorre o último trecho simulado, suavizando giro e carga. O desenho pode ficar até um intervalo atrás do corpo. Ao apontar, o aldeão volta ao ritmo individual. O shader mistura as poses vizinhas e fecha o ciclo de cada clipe separadamente. Sem mudanças no save.
- **Teste controlado** · Godot 4.8, Compatibility via Mesa llvmpipe, 64 moradores, um caminhante visível a 1,7 m/s, cadência simulada a 24 FPS. Em 48 quadros, a posição enviada ao MultiMesh mudou de 16 para 48 vezes a 55 m e de 8 para 48 a 95 m. O maior salto caiu de 21,3 e 42,5 cm para 7,1 cm nas duas vistas. Conferidas capturas de perfil com carga. Validação no PC do Jean pendente.
- **Partida simulada** · Com 64 moradores e 480 quadros por vista a 24 FPS, entre pares consecutivos de caminhada no lote com simulação espaçada, o corpo avançou mais de 1 mm em 3.542 de 11.052 amostras a 55 m de zoom e o desenho em 10.811. A 95 m foram 4.064 e 18.320 de 19.024. O monitor de animação detectou os congelamentos provocados e nenhum espontâneo a 30, 60 e 144 FPS.
- **CPU sem tela** · Mediana em ms por chamada de `multidao.atualizar` na mesma cena de desempenho, alternando a ordem das duas versões em cada passo, 90 de aquecimento e 300 amostras, metade do tempo do passo para cada chamada. Com 300 moradores, perto 0,55 → 0,75 e longe 0,71 → 0,99. Com 1.500, perto 5,82 → 7,30 e longe 5,51 → 7,33. O monitor agregado do Godot oscilou até 335,70 ms na vista longe com 300, por isso a comparação usa o cronômetro direto. Custo de GPU e FPS do PC ainda sem medição.
- **Revisão do Claude (22 dez)** · 0a7e12f aprovado: bbe7604 e b772d5a intactos, 13 suítes OK, monitor acusa o congelamento a 30, 60 e 144 FPS e a ~67 m com 64 moradores. Custo medido de novo com 300 moradores: `multidao.atualizar` +0,15 ms perto e +0,3 a 0,45 ms longe. Achado e corrigido: no Compatibility o INSTANCE_CUSTOM vai à GPU em meia precisão, então o código de cores acima de 2048 arredondava e quem tinha a calça 4 com camisa ímpar trocava de camisa ao entrar no lote (bug anterior ao 0a7e12f). As cores agora vão em dois canais de 6 bits (`multidao.dados()`). O quadro fracionário cabe com folga (264 linhas, erro até 1/4 de linha). Teste `testar_meia_precisao` em `render_test.gd`; shader conferido renderizando no llvmpipe.

- **12 · Árvore inteira não entregava na obra.** Causa: a entrega pela mão (2.2.6) descontava da falta os fretes que os aldeões só tinham reservado no depósito. Numa casa com toda a madeira reservada a falta dava zero, a mão tocava o som de cancelar e a árvore ficava presa. A pedra funcionava porque quase nunca está toda reservada. Agora a mão passa à frente: os fretes ainda não retirados são cancelados, do aldeão mais longe para o mais perto, e a reserva volta ao depósito. Carga já retirada continua contando. Teste em `suprimentos_test.gd`.
- **23 · Aldeão arremessado entrava na encosta.** O corpo deitado era sempre horizontal, então morro acima a cabeça ficava até 1 m dentro do chão. Deitado, agora inclina com o declive (de 6° a 50°, frente e lados) e sobe sobre lombadas; levanta em pé. Voo com checagem contínua do contato e queda começando sempre na superfície. Teste `testar_encosta` em `avora_test.gd`.
- **22 · Estrada até 120 m, sem parar em silêncio.** `MAX_ESTRADA` de 60 para 120 m. No limite ou numa curva fechada demais, faixa vermelha da ponta até a mão e motivo no aviso (`MOTIVO_COMPRIDA`, `MOTIVO_CURVA`). Prévia: até 60 m média 2,7 ms e pior 9,7 ms; de 60 a 120 m média 6,7 ms e pior 24 ms (headless). Teste `testar_estrada_120`.
- **25 · Aldeão deslizando com a pose parada.** Causa achada pelo F8 do Jean e reproduzida pelo GPT: só com mais de 60 moradores. Em casa o AnimationPlayer fica desligado; quem saía já longe da câmera entrava direto no lote da multidão e `detalhar_animacao()` (`rotinas.gd`) voltava antes de religá-lo. Com o player desligado, o `seek()` de `multidao.gd` não avança e o lote mostra o quadro zero. Agora o player é religado nesse retorno e `multidao.gd` nunca deixa desligado quem está no lote (regra de segurança). O monitor passou a olhar o lote (o tempo da animação tem que andar). Testes: `render_test` (saída de casa direto pro lote, nas duas ordens, e a regra de segurança) e fase de 64 moradores no `animacao_test` (sem a correção acusa 21 deslizes a 60 fps; com ela, 0 a 30, 60 e 144). Revisão do GPT: acima de 45 m a IA roda a cada 3 passos e o monitor zerava a contagem nos passos pulados; agora passos com a simulação pulada (`dt_pendente > 0`) não contam. Fase congelada a ~67 m no `animacao_test` (antes 0 acusados acima de 45 m, agora 48 a 59).

## 2.8 · Demolição e realojamento

Implementada pelo Claude em 21 dez, com as decisões do Jean do mesmo dia. Revisada pelo Codex. Falta a conferência do Jean jogando.

- **Revisão** · Ao confirmar, o martelo compara o alvo e as consequências atuais com o painel. Se uma obra terminou ou os dados mudaram, mostra os novos valores e exige novo clique. A mensagem distingue singular e plural para moradores e casas sem acesso. Teste com conclusão e nova mudança de ocupação na mesma janela, seguido de uma única devolução de três madeiras.

- **Martelo** · Botão Demolir numa fileira logo acima da barra de construções, e tecla M. A barra já ia até os milagres e o teste de HUD acusou a sobreposição, por isso a fileira própria. Só com a mão vazia. Apontar destaca em vermelho a casa, o santuário, o totem, o armazém construído, a obra em andamento ou o trecho de 5 m de estrada. A dica mostra o que volta, o estoque que vai para o chão, quantos moradores vão para outra casa e quantos ficam sem casa, o alinhamento desfeito e, na estrada, se a rua fica dividida ou se casas perdem o caminho até ela. Templo, depósito inicial e poço recusam. A dica tem uma linha por assunto, para não atravessar a tela. O clique abre uma janela de confirmação no centro e o martelo continua na mão depois de demolir. Esc ou chacoalhar cancelam. A pedido do Jean, a tecla Delete deixou de cancelar obras: só o martelo tira obras e prédios, sempre com confirmação e a conta da demolição.
- **Efeito** · Os dados mudam no clique de Demolir. Depois o prédio afunda no chão em 1,5 s com poeira e sai da cena. A sobra já nasce em pilhas de até 16 no lote, madeira de um lado e pedra do outro. Lote pequeno usa anéis em volta. Mão e carregadores pegam essas pilhas como as outras.
- **Quanto volta** · Arredondando para baixo: obra sem início devolve 100% do entregue. A reserva no armazém e o frete ainda não retirado são desfeitos, e a carga já retirada cai como pilha onde está o aldeão. Obra pela metade devolve o que sobrou entregue mais 75% do consumido. Prédio pronto devolve 50% do custo. Trecho de estrada devolve 1 madeira só se já estava pago e sem trabalho, porque 75% ou 50% de 1 dá 0.
- **Moradores** · Quem estava dentro sai pela porta, vai para a vaga livre mais perto ou fica sem casa na praça. Ganha vaga quando surgir, e ninguém nasce enquanto houver sem casa.
- **Armazém** · O estoque vai para o chão em pilhas. Quem vinha buscar material desiste e procura outra fonte. Quem vinha entregar segue para outro armazém com vaga, e o Tutu refaz a entrega.
- **Santuário, totem e casa** · Prédio feito pelo jogador desfaz o alinhamento que deu ao ficar pronto. A casa também entra (+3), pelo mesmo motivo do santuário e do totem: senão construir e demolir vira truque. As casas da ilha inicial não deram alinhamento e não desfazem.
- **Estrada** · O trecho sai e as partes antes e depois viram estradas próprias, com o avanço e a madeira paga de cada trecho. Os caminhos das portas que saíam do trecho são refeitos onde der.
- **Save** · Prédios e trechos feitos pelo jogador somem do histórico e o save não muda. As casas da ilha inicial vêm da cena, então o save guarda os nomes das demolidas em `cidades[].demolidos`. Campo opcional: saves antigos abrem iguais. Salvar durante a animação não perde nem duplica nada.
- **Teste** · `godot/tests/demolicao_test.gd` cobre recusas, casa com 3 moradores e 2 vagas, duas casas com 6 moradores e 2 vagas sem nascimento, casa nova abrigando o sem casa, materiais de casa da ilha, casa do jogador, santuário, obra pela metade e obra sem início, armazém com 37 madeiras e 12 pedras, trecho no meio de uma rua de três, save no meio da animação e depois de dividir a rua, e o martelo com confirmação e cancelamento.

## 2.2.7 · Ritmo das obras

**Metas da Alpha cumpridas nas três sementes.** A partir de Novo jogo com 16 aldeões, chegar a 40 entre 9 e 13 minutos, inclusive. A falta de madeira deve ocorrer em menos de 15% dos passos com obra aberta. Conta-se uma vez por passo quando o estoque livre de madeira nos armazéns está zerado e pelo menos uma obra precisa de madeira ainda sem frete. A espera total inclui viagens e serve apenas como informação.

| Semente | Tempo até 40 | Passos sem madeira / com obra aberta | Falta de madeira |
|---|---:|---:|---:|
| 17 | 10min00,8s | 337 / 5.337 | 6,31% |
| 42 | 10min21,1s | 501 / 5.397 | 9,28% |
| 93 | 10min10,4s | 282 / 5.319 | 5,30% |

**Cenário.** Godot 4.8 sem tela, passo de 0,1 s, sementes 17, 42 e 93. Comparação entre 79d4115 e a nova tabela de trabalho. O jogador automático verifica a cada segundo se há menos de três vagas, mais de 80% de madeira e pedra somadas em relação à capacidade total ou pelo menos 15 moradores sem santuário construído ou encomendado. Uma obra por tipo na fila, até duas simultâneas. Busca de lotes em anéis de 6 m a partir do depósito inicial. Sem ajuda da mão. Rodar `godot --headless --fixed-fps 60 --path godot --script res://tests/equilibrio_test.gd`.

**Início.** Novo jogo já tem 16 moradores, 21 vagas, 4 madeiras e 2 pedras. O marco de 10 já foi atingido. A variante `-- --cena` começa com os três moradores da cena, cada um numa casa. Sem casal e com 18 vagas sobrando, o jogador automático não pede casa e a população não cresce em 45 minutos. Manter os nascimentos para a Fase 4.

**Partida antes → depois.** Tempos em min e s arredondados. Espera é a parcela da partida com ao menos uma obra sem todo o material, inclusive durante o transporte. A coluna seguinte restringe o denominador aos passos com obra em aberto. Ociosidade é a parcela das vagas de corte sem lenhador alocado, ponderada pelo limite em cada passo.

| Semente | 10 | 20 | 30 | 40 | Casas prontas | Espera | Espera durante obras | Ociosidade |
|---|---|---|---|---|---|---|---|---|
| 17 | 0 → 0 | 2m02 → 2m10 | 5m35 → 6m03 | 10m07 → 10m01 | 7 → 7 | 60,18 → 59,44% | 85,99 → 66,91% | 1,40 → 6,52% |
| 42 | 0 → 0 | 2m01 → 2m01 | 5m46 → 5m56 | 10m09 → 10m21 | 7 → 7 | 63,24 → 61,31% | 87,79 → 70,56% | 0,58 → 5,43% |
| 93 | 0 → 0 | 1m52 → 1m52 | 5m50 → 5m56 | 10m10 → 10m10 | 7 → 7 | 61,43 → 62,79% | 86,23 → 72,06% | 0,58 → 6,65% |

**Médias em segundos por prédio concluído.** Cada célula mostra tempo desde a confirmação / tempo desde a primeira contribuição de trabalho. Os construtores chegam em momentos diferentes. O jogador não encomenda totem.

| Semente | Casa antes → depois | Santuário antes → depois | Armazém antes → depois |
|---|---|---|---|
| 17 | 45,9 / 8,5 → 60,6 / 25,7 | 70 / 8,7 → 107,9 / 46,6 | 72 / 11,1 → 83,3 / 51,2 |
| 42 | 40,1 / 8,7 → 55,2 / 24,4 | 91,3 / 10,1 → 133,5 / 52,3 | 71,1 / 12,4 → 84,5 / 45,7 |
| 93 | 43,3 / 8,2 → 58,8 / 24,4 | 83,4 / 10,1 → 125 / 51,7 | 65,8 / 10,5 → 91,9 / 46 |

**Decisões.** Com 60 s de trabalho, a média da casa desde a primeira contribuição passou de 28 s nas três sementes de exploração. Com 45 s ficou perto de 25 s. A equipe completa em condições controladas aplica três contribuições por passo desde o começo. Tempos medidos de casa, santuário, totem e armazém passaram de 3,1 / 3,4 / 2,7 / 4,7 s para 15,0 / 40,1 / 30,1 / 40,1 s, com resolução de 0,1 s.

Com o limite experimental de corte `max(3, floor(pop/6))`, a espera foi 65,55%, 73,21% e 57,80%, com ociosidade de 34–36%. Mantido o limite anterior. Na tabela escolhida, só 28–50 s da partida tiveram madeira livre zerada no armazém com demanda de madeira ainda sem frete. A espera inclui viagens. Sete casas deixam só duas vagas aos 40 moradores. Custos mantidos. Os critérios acima substituem os alvos iniciais de espera total abaixo de 50% e duração de 25–35 min. A cada casa concluída pode chegar mais um morador, além do relógio de nascimentos. A próxima revisão de ritmo deve separar o crescimento da população do tempo de obra.

**Save.** Sete suítes e cenário de equilíbrio aprovados. Comparação após gravar e carregar a partir de 27 moradores com obra aberta. Verifica tempo, população, próximo nascimento, vagas, saldos, reservas, pilhas, avanço e fretes. Saves novos guardam o total de trabalho. Saves antigos usam as durações anteriores para converter a fração concluída, inclusive no armazém pronto.

**Desempenho.** Mesmo `desempenho_cpu.gd -- --populacoes=300,1500 --obras` nas duas versões. Oito obras abastecidas, duas de cada tipo, avançam à mesma taxa percentual controlada sem convocação automática. A primeira tentativa com equipes livres terminava prédios antigos antes do fim da amostra. Mediana de simulação em ms/passo, 90 quadros de aquecimento e 300 medidos por vista. A ordem das colunas é a das execuções. Sem medição de GPU.

| População e vista | Antes 1 | Depois 1 | Antes 2 | Depois 2 |
|---|---:|---:|---:|---:|
| 300 perto | 4,47 | 3,85 | 3,63 | 3,71 |
| 300 longe | 2,17 | 1,81 | 1,79 | 1,74 |
| 1.500 perto | 13,96 | 13,16 | 13,17 | 12,46 |
| 1.500 longe | 12,44 | 9,76 | 9,13 | 10,00 |

As variações mudaram de sinal em 300 perto e 1.500 longe. Duas rodadas não mostram regressão consistente nem permitem prever FPS com renderização.

## Correção da laje em declive

- Após aprovação da 2.2.6, a fundação passou a medir o solo no centro e nos quatro cantos da planta girada. Topo 8 cm acima da maior amostra e fundo 10 cm abaixo da menor. O recorte do mato usa a fila das estradas e persiste ao cancelar.
- Sete suítes aprovadas no Godot 4.8. No armazém em X −32 e Z −3, desnível de 0,61 m e espessura de 0,79 m. O teste verifica as alturas e os índices visíveis do mato antes e após limpar e cancelar. Comparação visual no Compatibility com casa, santuário, totem e armazém. Modelo final sem alteração.

## 2.2.6 · Entrega manual em prédios

- Sete suítes aprovadas. Em cena no Compatibility, a casa recebeu seis madeiras de uma pilha de nove. A placa passou para Fundação e o peso da sobra na mão caiu de 9/16 para 3/16.

- O segundo clique sem impulso sobre o lote fornece uma pilha solta ou o rendimento de uma árvore (até 4 madeiras) ou pedra (até 3 pedras). Sem alterar o estoque, a missão do depósito, as estradas ou o formato do save. Esc, chacoalho e arremesso não abastecem o canteiro.
- Com quatro madeiras reservadas para uma casa, a obra aceitou duas de uma pilha de sete e recusou uma segunda entrega durante a viagem. A obra terminou com seis e sem reservas. Testada a recarga de um armazém abastecido com sobra na mão. Como nos demais objetos, a pilha volta ao chão no carregamento.

## Revisão isolada de 606769d

- As sete suítes passaram no Godot 4.8. Capturas no Compatibility em 10%, 20%, 50%, 80%, 95% e conclusão de casa, santuário, totem e armazém. A laje do armazém ficou coberta em parte pelo terreno e pela vegetação num declive.
- Duas casas compartilhando material em 30% e 90% mantiveram cortes distintos mesmo ao concluir a primeira. Conferido em Compatibility/OpenGL e Forward+/Vulkan via Mesa na nuvem. O nó temporário do aquecimento saiu da cena. Sem medição de tempo de compilação em GPU dedicada.

## 2.2.5 · Construção por estágios

21 dez, pelo Claude, opção 1 aprovada pelo Jean (só visual). A obra continua começando com todo o material entregue.

- Estágios pelo andamento, sem campo no save: Fundação até 20%, Paredes até 80% e Acabamento até 100%. A ficha guarda pares (andamento, fração da altura do modelo): 0 → 0, 20% → 8%, 80% → 58% (topo das paredes da casa e do armazém) e 100% → 100%. A meia parede fica perto de 33% da altura.
- O prédio não é mais achatado. Fica em escala 1 e só aparece do chão até a altura do corte (`godot/obra_corte.gdshader`, uniform por instância). Um material de corte por material original, em cache no `canteiro.gd`, copiando cor, textura, cor do vértice, aspereza e especular. Ao concluir, cada superfície volta ao material de antes. Faces internas visíveis para não ver através das paredes. Saves antigos guardavam a escala achatada no transform; ao carregar ela volta para 1.
- Laje procedural do tamanho da planta do prédio, limitada ao lote e enterrada para vencer o desnível. Andaime com quatro postes, ou seis em prédio comprido, visível em Paredes e Acabamento. Os dois ficam dentro do canteiro, sem física nem colisão, e somem com ele ao concluir ou cancelar.
- A placa mostra o nome do estágio quando o material está todo entregue. O texto só é refeito quando o estágio ou a entrega mudam.
- Aquecimento: um ponto quase invisível com o material de corte fica três quadros na frente da câmera ao abrir a ilha, para compilar o shader antes da primeira obra.
- Testado com Mesa no Compatibility (OpenGL) e no Forward+ (Vulkan): o corte por instância funciona nos dois, inclusive com material compartilhado. Sete suítes aprovadas. A suíte `suprimentos` ganhou estágio e corte em 0, 20, 50 e 80%, save no meio, save antigo achatado, conclusão, cancelamento e aviso sem refazer texto.
- Mediana de simulação em ms por passo, sem tela, com oito obras (casas, santuários, totem e armazém) avançando a cada passo. Variante temporária de `desempenho_cpu.gd -- --populacoes=300,1500`. Quatro rodadas: duas com a versão velha primeiro e duas com a nova primeiro. Valores p25 velha → nova.

| Aldeões e vista | Velha primeiro, 1 | Velha primeiro, 2 | Nova primeiro, 1 | Nova primeiro, 2 |
|---|---|---|---|---|
| 300 perto | 3,40 → 3,48 | 3,05 → 3,15 | 3,57 → 3,52 | 3,11 → 3,59 |
| 300 longe | 1,77 → 1,92 | 1,70 → 2,05 | 2,11 → 1,73 | 1,69 → 1,98 |
| 1500 perto | 9,40 → 13,40 | 10,38 → 12,58 | 9,62 → 9,87 | 11,22 → 11,99 |
| 1500 longe | 6,67 → 8,19 | 6,97 → 8,99 | 6,72 → 6,79 | 9,15 → 9,05 |

A versão que rodava depois sempre saía mais lenta; invertendo a ordem a diferença em 1500 cai para menos de 0,8 ms. As oito chamadas de `trabalhar()` custaram 0,06 a 0,11 ms na velha e 0,07 a 0,14 ms na nova. O custo de desenhar o prédio inteiro com descarte não aparece sem tela. Conferir fluidez com várias obras no PC.

## 2.2.4 · Pilhas visuais nos canteiros

- Madeira e pedra usam os quatro níveis de malha compartilhada, proporcionais ao custo de cada material. A representação fica separada do modelo do prédio. Não há física, coleta, alteração da navegação ou campo novo no save. Estradas seguem por trecho.
- Godot 4.8, sete suítes aprovadas. Armazém a 50% recuperou 5 madeiras e 2 pedras após salvar, carregar e cancelar. Conferência visual de casa e armazém no Compatibility via Mesa.
- Mediana de simulação em ms por passo, sem tela, 90 quadros de aquecimento e 300 medidos. Comparação e8384b9 → 2ee7570. Além de `desempenho_cpu.gd -- --populacoes=300,1500`, uma variante temporária iniciou oito santuários com 4 madeiras e 2 pedras cada. Na repetição, a versão nova rodou primeiro.

| Aldeões e vista | Padrão | Oito obras | Oito obras, repetição |
|---|---|---|---|
| 300 perto | 3,31 → 3,71 | 3,51 → 3,70 | 3,46 → 4,27 |
| 300 longe | 1,69 → 1,64 | 1,68 → 1,97 | 1,63 → 1,92 |
| 1500 perto | 10,77 → 13,28 | 12,84 → 13,34 | 13,08 → 13,79 |
| 1500 longe | 8,46 → 10,37 | 9,77 → 10,01 | 9,25 → 9,90 |

Com oito obras a mediana subiu nas duas rodadas. O cenário sem canteiros também variou até 2,51 ms. A medição não isola a causa nem mede o custo gráfico. Conferir fluidez com várias obras no PC.

## Ajustes após revisão da 2.2.3

- Aprovado até a83755f. Em teste com cinco trechos cobrados, a estrada ficou pronta com duas retiradas (4 + 1), cinco madeiras gastas e zero reservado ao final.
- Cancelar uma casa atualiza só o lote. Seis medições de tempo da função na nuvem, Godot 4.8 sem tela, passaram de 159,87–178,69 ms para 0,142–0,168 ms. Testes comparam as quatro grades e verificam a penalidade do tronco na emenda da estrada. Uma obra de teste devolveu 35 madeiras (16 + 16 + 3) e 18 pedras (16 + 2).
- O contador de passeantes incluía quem atravessava a porta para passear, mas o recolhimento ignorava essa pessoa. Reprodução isolada passou de um passeio restante para zero. Três rodadas de tempo livre com sementes distintas passaram. O teste de Esc agora controla a física da árvore sem a simulação automática da vila durante a queda.

## 2.2.3 · Transporte de materiais para obras

- Retirada física no armazém ou na pilha com menor percurso até a obra. Cada viagem leva até quatro madeiras ou três pedras para prédios. Nas estradas cada trabalhador busca uma madeira para seu trecho. Projetos sem estoque aguardam sem prender equipe.
- A obra mais antiga tem prioridade. Confirmar não desconta material. O contador registra as entregas. Delete cancela a obra sob a mão vazia e deixa pilhas. Esc continua cancelando apenas o molde ou abrindo a pausa com a mão vazia.
- Sete suítes no Godot 4.8. A nova suíte verifica concorrência, falta e reposição, reservas zeradas, cancelamento, reutilização, duas viagens de uma pilha, save antes e depois da retirada e compatibilidade com prédios já pagos. Contador conferido em Compatibility. Validação jogando na checklist das 17h.

## 2.2.2 · Armazéns e entregas

- O depósito inicial mantém posição e estoque, inclusive acima do limite. Cada armazém novo custa 10 madeiras e 4 pedras, leva 14 s de trabalho e guarda 100 madeiras e 50 pedras. Quatro níveis de pilhas indicam a ocupação de cada material.
- Aldeões e Tutu reservam espaço na saída, dividem a carga se necessário e usam o pátio quando os destinos acessíveis lotam. A dica separa estoque reservado para uso e carga a caminho. O HUD soma apenas o material armazenado.
- Godot 4.8, seis suítes aprovadas. Armazéns cobre migração com 142 madeiras e 74 pedras, interrupção, concorrência pela última vaga, destino inacessível, pátios e retomada das entregas do aldeão e do Tutu. Conferência visual em Compatibility. Teste jogando e revisão do Jean pendentes.
- Cobrança das obras mantida até a retirada física na 2.2.3.

## 2.2.1 · Retomada do corte

O save v2 registra na árvore o índice do cortador, meta, estado, caminho, alvo, tempo restante e tarefa após sair de casa. A carga já era salva com a pessoa. O campo é opcional para manter saves anteriores. Sem uma árvore válida, o aldeão segue a rotina com o que já carregava.

Antes da correção, o teste perdeu a tarefa após carregar a caminho da árvore. Depois, com 97 madeiras no depósito, a mesma viagem passou por três recargas (saída da casa, trajeto e após a primeira unidade). A entrega de três completou 100, sem sobra ou duplicação. Passaram as cinco suítes do Godot 4.8 sem tela. Revisão do Jean pendente.

## Madeira no mundo · parte 1

### Equilíbrio do corte

O Claude aprovou a parte 1 em `b894fb0`. A fila já barrava novas tarefas com o depósito cheio, mas reservas antigas continuavam em execução. Agora o orçamento considera o espaço disponível, a carga prevista e as reservas em andamento. Contar o trajeto até a árvore no limite, liberar a vaga no fim do corte e manter o transporte independente.

Teste comparativo no Godot 4.8 sem tela. Só a rotina de aldeões, 300 moradores com a distribuição de `desempenho.gd`, semente 42017, 1.200 passos de 0,1 s, sem derrubar troncos manualmente. Antes e depois, respectivamente, o pico de cortadores foi de 60 e 24, o depósito lotou em 54,3 e 65,7 s e o pátio terminou com 27 e zero pilhas. As duas execuções terminaram com 100 madeiras e 56 pedras. No teste separado com espaço de sobra, 30 reservas de corte simultâneas para 300 pessoas.

### Entrega inicial

O repouso da árvore registra o obstáculo nas células atingidas. Rede com custo alto preserva conectividade e o contorno local usa uma grade de até 17×17. Um coletor corta, reserva e transporta. Pilhas paradas compartilham quatro malhas sem corpos ativos. O save v2 recebe campos opcionais e associa as reservas pelo índice da pilha. Testes de lenha incluem duas recargas na mesma viagem. Conferência visual dos quatro tamanhos em Godot 4.8 Compatibility no Linux. Falta o teste do Jean no Windows.

## Render das cidades grandes

- Integrados os lotes de aldeões, casas, árvores e pedras, a união de superfícies das ruas prontas e o trabalho reduzido de seleção, carga e painel sobre a main `4abd35e`. Revisados o espaçamento da IA, a margem de 8 m fora da tela e os nascimentos por casal. Simulação mantida a qualquer distância. Passaram as suítes render, avora, reservas e desempenho sem tela no Godot 4.8.
- [Medições de CPU e desenho](backlog.md#render-das-cidades-grandes--20-dez). Compatibility e sombras mantidos. Falta validar o executável nas duas placas.

## Revisão de 19 e 20 dez

- Godot 4.8 Linux sem tela, base `03c62ba`. A guia aparecia até ao prolongar uma ponta sem paralela. Corrigida só a indicação. Testes de tremida, 4°, 6°, 8°, 45°, 90°, Shift, Ctrl e paralelismo.
- No mapa inicial, 583 células transitáveis fora do eixo tinham custo maior na grade geral e uniforme na rede de ruas. Após sincronizar os pesos ao registrar a via, nenhuma divergência na mesma amostra. A grade de fuga segue independente.
- Experimento local de passeio com 300 moradores, cenário de `desempenho.gd`, semente 42017, 1.200 atualizações de 0,1 s, quadro forçado em 8 ms. Contados moradores visíveis com rota em passeio pelo critério de rua da suíte Ávora (tolerância de 0,3 m). Fora da rua em `1f801d3`, 6.059 de 66.539 passos (9,11%). Em `03c62ba`, 2 de 52.608. Após o ajuste de pesos, 4 de 56.773. As duas últimas amostras ficaram abaixo de 0,01%. Cenário diferente do relato de 17% para 1%.
- Dez arremessos contra a Casa1 de direções diferentes. Todas as árvores saíram da física, nenhuma base terminou no lote e três terminaram na rua. Nos três casos um morador completou o percurso de 8 m passando pelo local. A menor distância horizontal à base foi de 6 cm. Conferir visualmente o contato.
- Colocados no meio de uma estrada isolada e enviados para casa, os três moradores iniciais conseguiram sair dela e entrar nas respectivas casas.
- Diagnóstico curto sem tela com as quatro populações do executável (300 a 1.500), nas duas vistas. Valida montagem e relatório. Os FPS do Windows precisam dos arquivos de cada PC.

## R8

Em dobras agudas, o aldeão alcança o vértice antes de mudar de direção. Após 1,5 s sem avanço, tenta uma rota ponto a ponto até o mesmo destino, sem renovar a reserva.

## R9

Troncos tombam no impacto, preservam 58% do impulso horizontal e usam a física da pedra com mais atrito. Giram ao rolar transversalmente e deslizam no sentido do tronco. O save guarda a fase da queda.

## R10

Removida a cambalhota de corpo inteiro no impacto. A animação deita o aldeão e a posição acompanha o chão, com repique e deslize, antes de levantar uma vez.

## R11

Preferência por ruas, praça e trechos prontos, com maior peso para a grama e preferência pelo centro da via nas curvas. Fuga e incêndio mantêm os caminhos de emergência. Antecipada a preferência de trajeto da 2.5.

No Godot 4.8 sem tela, uma rodada de `desempenho_cpu.gd -- --comparar` com 300 moradores antes e depois da R11. Simulação por passo perto 7,07 → 6,89 ms e longe 5,92 → 5,82 ms. Processo por quadro perto 26,70 → 21,86 ms e longe 21,55 → 16,54 ms. O ambiente oscila e uma rodada não comprova ganho. As suítes Ávora, reservas e desempenho passaram em cada entrega de R8 a R11.

## R16

Caminhada na grama a 1,90 m/s e passeio a 1,70 m/s. Ruas dão 25% de velocidade extra. A preferência de rota e os ritmos de templo, fuga e incêndio permanecem iguais.

## R7 · Nuvem da chuva

Doze camadas voltadas para a câmera em alturas diferentes compartilham uma textura procedural de 128 × 128 com transparência e mipmaps. A base é mais escura e o topo recebe mais luz. O deslocamento e a opacidade usam o tempo restante dos nove segundos do milagre, inclusive na retomada de saves. Sem efeito volumétrico, luz ou sombra adicional. Os emissores de gotas e respingos permanecem independentes. Testes em `avora_test.gd` cobrem formação, movimento, dissipação, limpeza e retomada.

## R6 em curvas

Revisada pelo Claude e integrada na main em 785adb7. Na revisão dele, com 300 moradores, o custo ficou 14% maior perto e igual longe. A retomada no meio da curva preservou o movimento e os trajetos respeitaram lotes e água.

### Medição antes da integração

Godot 4.8 Linux sem tela, 300 moradores, mesma vila e semente. Três rodadas por versão em ordem alternada, 90 quadros de aquecimento e 300 medidos por vista. Mediana das três medianas em ms, com mínimo e máximo entre parênteses. O processo inclui animação e scripts. Estas medidas não incluem renderização na GPU.

| Versão | Simulação perto / passo | Processo perto / quadro | Simulação longe / passo | Processo longe / quadro |
|---|---:|---:|---:|---:|
| main 3aed267 | 7,18 (5,96–7,75) | 29,90 (23,43–30,61) | 5,95 (5,30–6,56) | 18,55 (14,54–22,89) |
| curvas 9bc51b8 | 6,64 (6,47–7,17) | 26,67 (26,22–28,76) | 5,49 (5,45–5,53) | 14,68 (12,51–15,58) |
| curvas efcd59b | 6,91 (6,50–6,96) | 25,49 (22,01–26,27) | 5,71 (5,40–5,97) | 14,89 (14,55–24,34) |

A versão final ficou na faixa da main nas duas vistas. Nesta máquina a versão anterior também já estava nessa faixa. O processo perto caiu 4,4% frente ao início do branch, mas a simulação subiu cerca de 4% nas duas vistas. A variação entre rodadas impede concluir que houve ganho geral. Repetir no Windows com a opção 2 do diagnóstico e as mesmas configurações nas duas versões.

### Perfil das funções

Uma rodada separada por versão, câmera perto. Médias em ms por passo de física. Os tempos incluem o custo de medir e as chamadas internas, por isso não devem ser somados.

| Função | Antes | Depois |
|---|---:|---:|
| andar | 2,386 | 2,335 |
| detalhar_animacao | 1,771 | 1,670 |
| alvo_na_rota | 0,279 | 0,133 |
| ponto_adiante | 0,087 | 0,020 |
| iniciar_rota | 0,261 | 0,278 |
| calcular_rota | 0,059 | 0,056 |
| suavizar | 0,051 | 0,047 |
| linha_livre | 0,042 | 0,037 |
| distribuir | 0,257 | 0,274 |

O passo e o olhar aproveitam a mesma projeção. Quando o alvo cabe no trecho atual, o cálculo termina ali. As chamadas a `ponto_adiante` caíram de 52.208 para 6.677 (−87%) com as mesmas 52.023 consultas a `alvo_na_rota`. O ângulo de frenagem só é calculado dentro dos 2,5 m em que afeta a velocidade. Reutilizamos a distância à câmera, a referência ao reprodutor de animação e os parâmetros do raio para consultar o terreno.

Picos de 11 rotas novas por passo perto e 10 longe, iguais nas duas versões. A suavização já custava pouco, sobretudo longe (uma chamada). Mantivemos o início imediato das rotas e o recálculo a cada passo, sem fila nem cache que pudesse ficar desatualizado com obras. Longe, `detalhar_animacao` merece investigação se o custo persistir (2,784 → 2,911 ms/passo em uma rodada).

Na comparação automática com tempo de quadro fixo, as amostras dos trajetos, estados, velocidades e antecipação dos aldeões e da transformação do Tutu coincidiram nas duas vistas. A conferência visual está na [checklist](backlog.md#checklist-das-17h).

Para repetir no branch, usar o primeiro comando para os totais e o segundo para o perfil. Nas versões antigas, a comparação usou o mesmo teste original limitado às duas vistas de 300.

```sh
godot --headless --path godot --script res://desempenho_cpu.gd -- --comparar
godot --headless --path godot --script res://desempenho_cpu.gd -- --perfil
```

### Anotações iniciais do branch antes da otimização

- [ ] **R6 · Curvas e movimento natural — no branch `curvas` (9bc51b8), fora da main porque o custo subiu.** O Jean pediu que o GPT investigue o custo antes de integrar.
  - **O que faz:** ao começar uma rota, tira os pontos da grade que se enxergam em linha reta (`suavizar`/`linha_livre`, até 12 pontos adiante, amostras a cada 0,4 m exigindo os 4 cantos livres na grade). O aldeão mira um ponto 0,6 a 1,5 m adiante na rota, projetado no trecho atual (`alvo_na_rota`), então contorna esquinas em arco; freia até 55% antes de curva fechada; arranca com aceleração de 3,5 a 7 m/s²; de costas para a rota gira no lugar com passinhos (`girar_antes`); a cabeça e o tronco antecipam a curva 2,5 m adiante (`antecipa`, só a menos de 32 m da câmera). O Tutu usa a mesma rota suavizada e o alvo adiante, girando o corpo aos poucos. Em cidade grande (mais de 60), quem está a mais de 45 m segue a rota ponto a ponto e só quem está a menos de 60 m ganha a rota suavizada. Porta, pânico e desvios continuam exatos. Teste novo `testar_curvas` (virada máxima por passo 0,09 rad numa esquina de 90°, freio, arranque, meia-volta); suítes passando no branch.
  - **Custo com 300 (sem tela, `desempenho_cpu.gd`, medianas, nuvem oscila uns 20%):** simulação por passo perto 5,0 → 6,2 a 7,0 ms, longe 5,0 → 5,2 a 5,9 ms; processo por quadro perto 15,7 → 17,7 a 21,7 ms, longe 12,0 → 11,3 a 15,1 ms. Com 40 aldeões, quase igual (processo 5,0 → 4,0 a 6,3).
  - **O que já se sabe:** a primeira versão quase dobrava o processo (40 aldeões 5 → 12 ms; 300 15,7 → 33 ms). Desligar só a `suavizar` voltava ao normal, então o pico vinha das rotas novas: com o tempo livre, centenas de passeios começam rota a cada poucos segundos e cada `linha_livre` testava dezenas de amostras com a lista de lotes. Ajustes já feitos: testar do ponto mais longe para o mais perto (um teste em campo aberto), tirar a consulta aos lotes, amostra a cada 0,4 m, suavizar só perto da câmera e seguir ponto a ponto longe dela. **Suspeitas do que resta:** o custo das rotas suavizadas ainda concentrado nos quadros em que muitos passeios começam (picos, não média); `alvo_na_rota`/`ponto_adiante` chamados por aldeão a cada passo; a curva de freio com `angle_to` por passo; e o `rotate_toward` do Tutu, menor. Vale medir por função (contador de µs como o de `andar`) e considerar suavizar a rota de forma incremental ou guardar o resultado por par de células.

## Desempenho · tabela antes e depois (19 dez à noite)

Medido sem tela na nuvem com `desempenho_cpu.gd`, a mesma vila e a mesma semente, antes (7176d2c) e depois (089ecaa), duas rodadas de cada, alternadas. Valores em ms, média das medianas das duas rodadas. A nuvem oscila uns 20%; o render só aparece no `Testar-desempenho.cmd` no PC do Jean, agora com a linha de custos separados.

| População | Vista | Simulação por passo antes → depois | Processo por quadro (animações e scripts) antes → depois |
|---:|---|---:|---:|
| 40 | perto | 0,9 → 0,85 | 4,6 → 4,2 |
| 75 | perto | 2,0 → 1,5 | 9,6 → 5,5 |
| 75 | longe | 1,3 → 1,3 | 8,1 → 4,3 |
| 150 | perto | 3,2 → 2,9 | 13,5 → 11,9 |
| 150 | longe | 1,9 → 2,5 | 10,4 → 8,0 |
| 300 | perto | 3,4 → 4,9 | 16,3 → 15,8 |
| 300 | longe | 3,4 → 4,6 | 16,9 → 10,0 |

- **Estrada de 41 m sobre mato:** confirmar 30 a 45 ms → ~2 ms; trecho que começa 5 a 6 ms → 0,02 ms; a limpeza agora vai em fila, com pior quadro de 8 a 10 ms.
- **Simulação por passo com 300 subiu** porque o tempo livre põe muito mais aldeões andando (andar é o estado mais caro) e porque o avanço manual das animações distantes passou a contar dentro do passo. Em compensação, os passos por quadro agora param em 3: num quadro lento, antes eram até 6 × 3,4 ≈ 20 ms de simulação, agora no máximo 3 × 4,9 ≈ 15 ms.
- **Estimativa de CPU num quadro lento com 300** (passos máximos + processo): perto ≈ 37 → 31 ms, longe ≈ 37 → 24 ms. A válvula do tempo livre ainda pode cortar passeantes se o quadro passar de 33 ms.
- **Animação:** com 300 perto, parar os AnimationPlayer tira ~4 a 6 ms do processo, e tirar a camada procedural ~2 ms; o resto do processo é dos esqueletos e scripts e merece a próxima investigação.

## Tempo livre de dia e válvula de segurança

19 dez à noite, pelo Claude, com as decisões do Jean. De dia, o aldeão sem tarefa passa a maior parte do tempo na rua: ao acordar em casa sai para passear com 80% de chance (antes 35%), passeios de 3 a 5 pontos a até 40 m (antes 2 ou 3 a até 28 m), em ruas, na praça e perto do templo, pausas de 2 a 5 s, e descanso em casa de 4 a 8 s (antes 10 a 20). No teste de 5 min sem tarefas, com 70 moradores, a contagem foi de 182 mil amostras na rua contra 14 mil em casa. `rotinas.noite` já está pronto para o ciclo de dia e noite: ligado, ninguém começa passeio e quem passeia volta para casa. Válvula de segurança: com mais de 60 moradores e quadro acima de 33 ms por 3 s seguidos, o limite de passeantes cai para 75% (mínimo 10) e os excedentes voltam para casa, primeiro os mais longe da câmera; abaixo de 25 ms o limite sobe 10% a cada 5 s até liberar. Só mexe em quem está passeando. Constantes `VALVULA_*` em `rotinas.gd`; regra registrada no planejamento. `testar_tempo_livre` confere a proporção, a válvula descendo e voltando, a entrega intacta e a noite.

## Volta falhada vira passeio

19 dez à noite, pelo Claude. Quando a rota de volta não chega à frente da porta, o aldeão não insiste por 60 s (R3), mas ficava esse tempo parado na rua. Agora ele sai para um passeio pela cidade nesse intervalo, e a distribuição faz o mesmo com quem ainda está livre dentro desses 60 s. `testar_tempo_livre` confere o caso.

## Desempenho 4 · Custos separados no relatório

19 dez à noite, pelo Claude. O `desempenho.txt` ganhou, em cada vista, a linha “Custo por quadro em ms”: processo (scripts e animações), física (simulação), render CPU e render GPU, estes medidos pelo próprio servidor de render. A ferramenta sem tela `desempenho_cpu.gd` também compara a vila de 300 sem AnimationPlayer e sem a camada procedural, para isolar a animação. O teste do relatório confere a linha nova.

## Desempenho 3 · Animação por distância

19 dez à noite, pelo Claude. A camada procedural dos aldeões (inclinação, fôlego, olhar, pés no chão) vale até 32 m da câmera, sumindo dos 24 aos 32 m (antes até 48 m, sumindo dos 32 aos 48); nessa distância o aldeão tem poucos pixels e a diferença não aparece. Em cidades com mais de 60 moradores, o AnimationPlayer de quem está a mais de 40 m passa para o modo manual e avança a cada 3 passos com o tempo acumulado (20 vezes por segundo), e o de quem está escondido em casa fica parado. Perto da câmera nada muda. `testar_ritmo_longe` confere os três casos. Números na tabela desta rodada.

## Desempenho 2 · Mato da estrada sai em fila

19 dez à noite, pelo Claude. Ao confirmar uma estrada, `instalar()` recortava o mato da faixa inteira no mesmo quadro, e cada trecho que começava recortava de novo (já sem nada a tirar, mas varrendo todos os setores). Agora a faixa entra numa fila e sai um setor por quadro (`limpar_da_fila`, chamado em `_physics_process`). O trecho que começa só termina a fila da própria estrada se ela ainda não acabou, e ao carregar uma partida a fila é concluída de uma vez. Estrada de 41 m sobre mato, sem tela: confirmar passou de 28 a 45 ms para ~2 ms, o pior quadro da fila ficou em ~8 ms e o trecho que começa em ~0 ms (antes 3,5 a 6 ms).

## Desempenho 1 · Passos de física limitados e aldeões longe em ritmo próprio

19 dez à noite, pelo Claude. Com 300 aldeões o jogo chegava a ~6 passos de física por quadro, porque o projeto não limitava os passos: um quadro lento pedia mais passos, que deixavam o quadro mais lento. Agora `physics/common/max_physics_steps_per_frame = 3`: abaixo de 20 FPS o jogo anda um pouco mais devagar em vez de travar em bola de neve. Em cidades com mais de 60 moradores, quem está a mais de 45 m da câmera é simulado a cada 3 passos com o tempo acumulado, em turmas alternadas; perto da câmera, na mão, voando, caído, pegando fogo, fugindo ou olhando, todo passo. A fé de cada morador continua contando a cada passo. Ferramenta nova `godot/desempenho_cpu.gd` (sem tela) mede a simulação por passo e o processo do Godot por quadro. Teste novo `testar_ritmo_longe`. Números na tabela de desempenho desta rodada.

## R4 · Tempo livre

19 dez à noite, pelo Claude, com a decisão do Jean. Quando acorda em casa sem tarefa e sem oração, o aldeão tem 35% de chance de sair para um passeio: 2 ou 3 pontos em ruas prontas a até 28 m da casa (e às vezes a praça), andando 20% mais devagar, com pausas de 2 a 4 s em cada ponto, e depois volta para casa. Só sai se a primeira rota existir. Quem está passeando entra na distribuição como livre, então uma árvore, pedra ou obra o chama no meio do passeio. As rotas são curtas e decididas só quando ele acorda (a cada 10 a 20 s), para não pesar com muitos aldeões. A coleta por conta própria, com chance baixa e maior quando a profissão combina, ficou registrada no planejamento para a 2.2. Teste novo `testar_tempo_livre`; o teste de reservas aceita o passeio como alternativa a ficar em casa.

## R3 · Casas afastadas sem entra e sai

19 dez à noite, pelo Claude. Reproduzido primeiro em teste: uma casa a 88 m do depósito, sem árvores nem pedras livres. Depois de voltar da oração, o aldeão entrava com `sem_tarefa` desligado; em 1 a 5 s saía (`sair` → `espera` → `livre`) e a distribuição o mandava de volta para casa, repetindo o ciclo. Agora quem está em casa só sai com destino: entrega, oração ou uma tarefa da distribuição. Sem isso continua descansando e fica disponível para ser chamado. A tarefa escolhida com ele em casa passa pela porta (`sair_para`) e segue dali, mantendo a reserva; se travar na saída, o prazo libera a reserva como na rua. Se a rota de volta não chega à frente da porta, ele fica livre fora de casa por 60 s em vez de insistir a cada 2 s. `frente_da_casa` tenta a diagonal e os lados antes de cair na própria porta. Teste novo `testar_casa_afastada` (com e sem árvores livres e com a frente da casa bloqueada); o de porta passou a sair com carga para entregar. A coleta continua sem limite de distância na escolha do morador: uma busca longa é uma tarefa de verdade, não um loop.

## R2 · Queda única do aldeão

19 dez à noite, pelo Claude. No primeiro impacto forte, `atualizar_voos` devolvia o aldeão ao voo com um repique curto; nesse voo ele ficava `suspenso` em pé (Man_Jump) e só no segundo pouso vinha a queda da B5, então parecia cair, levantar e cair de novo. Agora o primeiro impacto já chama a queda (`pousar` → `derrubar`) e o repique (até 2,8 m/s, como antes) acontece deitado, dentro de `atualizar_queda`, somado à altura do corpo enquanto ele rola ou desliza. Vale para arremesso pela mão, pelo Tutu e para a pedrada. `testar_queda` ganhou o caso “queda única”: do primeiro toque até levantar, o aldeão não volta a voar nem fica em pé suspenso, e levanta uma vez.

## R1 · Árvore e pedra param onde a física deixou

19 dez à noite, pelo Claude. No fim do voo, `pousar()` recebia o objeto da física e chamava `acomodar()`, que recolocava pelo pivô e procurava anéis de 0,75 m livres das copas: a pedra pulava a diferença entre o pivô e o centro e qualquer coisa perto de uma árvore andava até sair da copa. Agora `pousar(..., assentado)` mantém o objeto onde a física parou; só acomoda se ele terminou dentro de um lote, do Tutu ou de outra pedra (`sobreposto_na_fisica`). Copas podem se cruzar, como as árvores da ilha. Plantar, soltar parado, depósito, coleta e save não mudaram. O som `soltar` (duas notas descendentes, parecido com cancelar) virou um baque curto por material (`baque_pedra`, `baque_madeira`, `baque_aldeao`). Teste novo `testar_pouso`; o teste de pegar e arremessar passou a conferir a pedra pela base sob o centro.

## Revisão após o teste do Jean

- Primeiro clique persistente para objetos, queda vertical da árvore antes de tombar, cancelamento de molde com poeira, painel fixo do Tutu e regressão de Esc em duas etapas.
- Descanso renovado sem destino, reserva individual e caminhada comum 15% mais lenta. Fuga e pânico preservados. Índice de vias por setor validado contra busca completa.
- Diagnóstico opcional em 720p sem VSync, contagem de atualizações e custo por passo. Chuva em disco com respingos. Cauda recentralizada, tufos nas juntas e material de pelo nas patas.
- Pendências manuais e corrida quadrúpede futura no [backlog](backlog.md#checklist-das-17h).

## Integração da fluidez e revisão dos controles

Jean aprovou a movimentação do branch `fluidez`, integrado até 729d89e. O jogo continua em Compatibility. A abertura mostra pedestres na praça sem avançar o save. Alt+Tab preserva a pegada. A mão agarra o chão ao arrastar a câmera e sustenta o fogo na palma. Tutu ganhou articulação nos membros e na base das orelhas.

A velocidade ao soltar decide entre queda e arremesso. Só árvores plantam. Pedras rolam e atingem aldeões. A chuva cria menos árvores e as chamas têm bordas suaves. O relatório de desempenho inclui a configuração usada. A [checklist](backlog.md#checklist-das-17h) reúne a conferência pendente no Windows.

## Movimento do Tutu e dos aldeões · somente no branch `fluidez`

- Tutu recebeu uma coluna de três ossos, respiração na barriga, rotação de ombros e quadril, orelhas independentes e cauda com nove ossos. O giro do corpo se propaga até a ponta branca. Preservadas as poses de interação e a locomoção bípede.
- O aldeão usa o esqueleto Quaternius com uma camada sobre as animações. Ela orienta o olhar para a mão ou o Tutu, varia a postura e a respiração, acompanha curvas e passos com tronco e membros e orienta os pés pela normal do chão. Uma amostra por morador próximo a cada 0,14 s. A camada perde intensidade entre 32 e 48 unidades da câmera e desliga além desse alcance.
- Testes em `avora_test.gd` cobrem a resposta da cauda ao giro, a ponta, as orelhas, a coluna, a postura, o olhar, a inclinação dos pés e a desativação à distância. A avaliação visual do Jean continua pendente antes da integração.

## Articulação da mão · somente no branch `fluidez`

- A mão provisória ganhou três ossos por dedo, incluindo a base móvel do polegar. A palma e os dedos são ajustados ao carregar a malha, mantendo o GLB original. As unhas acompanham as pontas.
- A suíte Ávora verifica as articulações, os tempos distintos dos gestos em repouso e as pegadas. A aparência em movimento ainda depende da avaliação do Jean antes de integrar.

## Segunda revisão após T1 · M6, M7 e M8

- M8 valida o arquivo uma vez antes de trocar de ilha. Se ele sumir ou falhar na leitura, a lista é atualizada e o menu mostra um aviso. Esc permite retomar a vila.
- M6 desconta 40 de fé ao lançar a bola de fogo. Cancelar ou trocar de janela com a bola na mão preserva a fé, inclusive no save automático.
- M7 salva a quantidade de tufos e o tempo até a próxima brotação de cada chuva. Saves anteriores sem esses campos usam os valores iniciais.
- Regressões em `godot/tests/avora_test.gd`. Ávora, reservas e desempenho passaram no Godot 4.8. Aviso de carregamento conferido em Linux com Compatibility.

## T1 · Estrutura de cidade

19 dez, pelo Claude, liberada pelo Jean. `godot/cidade.gd` guarda o que é de cada cidade: id (`avora-1`), dono (`jogador`), nome, estoque, moradores, prédios prontos, obras em andamento e feitas, vias, porte e o tempo até o próximo nascimento. `godot/deus.gd` guarda fé, Essência (0, ainda sem uso), conhecimentos, alinhamento, milagres aprendidos e o aprendizado do Tutu. A ilha tem `vila.deus`, `vila.cidade` (a do jogador) e `vila.cidades`, sem adversário. Para o jogo ficar igual, `rotinas.estoque`, `rotinas.moradores`, `rotinas.fe`, `construcao.prontos/obras/historico/vias`, `milagres.alinhamento`, `tutu.bondade` e `partida.nivel/nascimento` viraram propriedades que leem e gravam na cidade ou no deus. O save passou à versão 2, com `deus` e `cidades` (pessoas e obras dentro da cidade); a versão 1 é convertida ao ler, no salvamento automático e nos espaços da M8, sem perder nada. Teste novo `testar_cidade`, que confere os donos dos dados, o formato novo e um save versão 1 aberto pelo começo e por um espaço do menu.

## M8 · Ajustes depois da aprovação

19 dez, pelo Claude. Salvar num espaço que já tem partida pede confirmação (“Substituir a partida?”), com o foco no Cancelar e o resumo do save que seria apagado. Com o menu aberto, o jogo usa a pausa do Godot: a vila é pausável, então animações, partículas e sons param junto; a partida, a tela inicial e o menu seguem ativos. Carregar um espaço tira a pausa. `testar_menu` passou a conferir as duas coisas.

## U2 · HUD reorganizado pelo guia

19 dez, pelo Claude, com liberdade do Jean para refazer o layout. Cada canto agora tem um dono, como no guia. Alto à esquerda, a cidade: porte (“Aldeia • 12 de 25 para virar Vila”), madeira, pedra e população. Alto ao centro, o deus: fé, em oração, alinhamento e a barra Cruel/Bondoso, que saiu do cartão do Tutu. Alto à direita: Silenciar e um botão Menu novo (abre a pausa, como o Esc), com as missões de Lume e Brasa e os atalhos das câmeras embaixo. Embaixo à esquerda ficaram só as construções; Chuva e Fogo ganharam barra própria embaixo à direita, ao lado dos controles da câmera, e o cartão do Tutu (Chamar Tutu e o que ele está fazendo) fica logo acima, crescendo para cima. O aviso continua embaixo no centro. `testar_hud` confere, com números grandes, o Tutu ocupado e o aviso aceso, que nada sai da tela nem se sobrepõe em 960×540, 1280×720, 1366×768, 1920×1080, 2560×1440 e 1280×960.

## M8 · Menu de pausa

19 dez, pelo Claude. Com a mão vazia, o Esc pausa a vila e abre o menu (`godot/ui/menu_pausa.gd`, janela do guia): Continuar, Salvar, Carregar, Opções e Sair. Com molde, árvore ou pedra na mão, o Esc só cancela, como antes. Salvar tem três espaços (`avora-espaco-1..3.save`) com resumo de dia, aldeões e fé; Carregar lista os três e o salvamento automático, que continua sendo o `avora.save` de sempre (saves antigos abrem por ele). Sair pede confirmação quando há progresso desde o último salvamento, com o foco em Cancelar. Perder o foco da janela salva e abre o menu (decisão do Jean). As opções (`godot/opcoes.gd`, salvas em `user://opcoes.cfg`) têm som geral, efeitos e música em barramentos próprios, tela cheia, resolução, limite de FPS, sincronia vertical, idioma (só português) e velocidade e inversão da câmera; valem na hora. Todos os textos da interface saíram do código para `godot/ui/textos.csv` com `tr()`. O tema ganhou estilos de slider, caixa de marcar, abas e lista. Teste novo `testar_menu`.

## U1 · Ajustes da revisão

19 dez, pelo Claude. O teste do tema passou a cobrir `milagres.gd` e a pasta `ui/`, cores escritas com números e `theme_override` em scripts e cenas. As cores das flores de `milagres.gd` viraram constantes de texto, como as outras cores do mundo. O título da vitória usa o tamanho de título de janela (28) sem quebra, e o teste confere que cabe numa linha. Os botões de milagre ignoram o mouse, então a dica “Falta fé: N” aparece no lugar das mensagens enquanto o cursor está sobre o botão desativado.

## M7 · Limite das flores (revisão)

19 dez, pelo Claude. Chover muitas vezes no mesmo lugar gerava centenas de tufos sobrepostos, uma malha por chuva. Agora nenhum tufo nasce a menos de 0,5 m de outro (a vizinhança vale entre regiões), os tufos ficam num canteiro por região de 24 m (até 260 por região) e os que ficaram sob estrada ou construção saem da lista ao redesenhar e ao salvar. O save guarda 7 números por tufo num `PackedFloat32Array` e ainda abre a lista de tufos do formato anterior. No teste, 31 chuvas no mesmo ponto deixaram 521 tufos espaçados em até 4 malhas.

## U1 · Tema único da interface

19 dez, pelo Claude. O projeto usa `godot/ui/tema.tres` como tema padrão (`gui/theme/custom`). O tema é gerado por `godot/ui/gerar_tema.gd`, que guarda a paleta do guia (também acessível por `HUD.cor()` como tipo `Paleta`). Fontes Cinzel (títulos, peso 700) e Alegreya Sans (resto), com o `OFL.txt` de cada uma em `godot/ui/fontes/` e crédito na tela inicial. Variações: `BotaoPrincipal`, `BotaoFrio`, `BotaoPerigo`, `CaixaHUD` (texto e painel), `CaixaHUDOuro`, `CaixaHUDBruma`, `CaixaRecusa`, `Janela`, `Pagina`, `Titulo`, `TituloGrande`, `Subtitulo`, `TextoPequeno`, `TextoPagina`, `AvisoObra`, `BarraObra` e `BarraAlinhamento`. `hud.gd` ficou só com posição e a variação de cada legenda, e `partida.gd` perdeu a moldura própria. Os botões de milagre sem fé ficam desativados de verdade. Tamanhos reduzidos aos quatro do guia (56, 28, 18 e 15); o layout ficou o mesmo, com as caixas um pouco mais estreitas por causa da fonte nova. Teste novo `testar_tema`, que confere o tema e procura cor, fonte ou caixa escritas nos scripts de interface.

## M7 · Chuva brota flores e mato

19 dez, pelo Claude. Durante a chuva, a cada 0,35 s brotam até 3 tufos em volta do centro (até 40 por chuva): 60% de mato (três lâminas verdes) e 40% de flores (haste e pétalas em cruz, em cinco cores). Só na grama livre, com a mesma regra de lugar das árvores (`lugar_de_arvore`): nunca em estrada, praça, plantação ou perto das construções. Cada chuva ganha um canteiro `FloresDaChuva` dentro do nó Mato, então as estradas limpam as flores como limpam o mato. O save guarda os tufos em `flores`, opcional para saves antigos, e eles voltam antes das obras, que recortam de novo os que ficaram sob as estradas. Junto: o acinzentado dos botões de Chuva e Fogo sem fé voltou para `mirar()` (ajuste da revisão da M6). Teste novo `testar_flores`.

## M6 · Chama na mão e lançamento do fogo

19 dez, pelo Claude. Com o milagre do fogo escolhido e antes de virar bola, uma chama pequena (núcleo e labaredas) fica na ponta da mão e a acompanha depois do movimento do quadro. Ao arremessar, há um clarão na mão e a bola deixa um rastro de fogo e fumaça no mundo. A explosão ganhou um clarão grande que some sozinho e fumaça subindo, branca no mar. Tudo com partículas curtas que se apagam sozinhas. O teste de milagres passou a conferir a chama, o rastro e os efeitos da explosão.

## M5 · Pedra fica na mão

19 dez, pelo Claude. A pedra também fica na mão depois do clique. O próximo clique solta na hora em que o botão desce, com a velocidade da mão naquele momento: parada cai, em movimento é arremessada. Esc e chacoalhar sem clique soltam a pedra ali. A pedrada num aldeão agora usa a queda da B5, na direção da pedra, e a missão de acertar um aldeão passou a ser possível. O giro de atordoado saiu do jogo, porque mais nada o usava. Decisão do Jean: ao perder o foco da janela (Alt+Tab), o que está na mão volta para o lugar de origem em pé, em vez de cair deitado. Teste novo `testar_pedra_na_mao`, e o de árvore na mão passou a conferir o Alt+Tab.

## M4 · Árvore fica na mão

19 dez, pelo Claude. Um clique numa árvore arranca e ela fica na mão sem segurar o botão (`na_mao` em `avora.gd`). Segurar o clique de novo por 0,3 s planta no ponto, com as regras de antes: só fora da praça e das vias, e na via ela fica deitada (B4). Um clique curto solta com a velocidade da mão, como vai ser a pedra na M5: parada cai deitada, em movimento é arremessada. O backlog não dizia o que fazer com o clique curto, e essa escolha mantém o arremesso da árvore. Esc e chacoalhar sem clique soltam a árvore deitada onde a mão está. Aldeão e pedra continuam como antes. Junto: com algo na mão, mexer a câmera sem mexer o mouse agora também tira a mão do ponto de origem (antes, a árvore voltava ao lugar de origem). Teste novo `testar_arvore_na_mao` e o teste geral de pegar e arremessar ajustado.

## M3 · Chacoalhar cancela o molde

19 dez, pelo Claude. Com qualquer molde na mão (casa, santuário, totem ou estrada), chacoalhar o mouse cancela como o Esc, com o som curto `cancelar`. O detector fica em `godot/chacoalho.gd`, para ser reaproveitado na M4: conta viradas de sentido no movimento horizontal da tela, e cada golpe precisa cobrir 9% da largura da janela em até 0,3 s; três viradas em menos de 1 s disparam. Tremidas de até 12 px no sentido contrário não contam como virada. Girar a câmera com o direito ou o central e arrastar o mapa zeram a contagem. Teste novo `testar_chacoalho` em `godot/tests/avora_test.gd`.

## M2 · Mato some no molde da estrada

19 dez, pelo Claude. Enquanto o molde da estrada passa, o mato sob a faixa some. A malha anterior de cada setor tocado fica guardada e volta quando o traçado muda, recua ou é cancelado. Ao confirmar, o mato sai da faixa inteira de uma vez e não volta, também nos saves, porque a obra é refeita ao abrir. Para o molde não pesar, cada setor de mato ganha uma grade de 2 m com os vértices (feita uma vez). Depois da revisão, o molde guarda o recorte por trecho de 5 m e refaz só da ponta que mudou, no máximo 10 vezes por segundo e um setor de mato por quadro. Arrastando rápido uma estrada de 40 m no teste headless, o quadro ficou em 2,0 ms em média e 6 ms no pior caso, contra 1,6 ms e 4 ms sem o recorte (8 ms na primeira passada, quando a grade é montada). O teste de desempenho passou a contar o mato antes de confirmar a estrada. Teste novo dentro de `testar_tracado`.

## B5.1 · Aldeão pegando fogo

19 dez, pelo Claude, aprovado pelo Jean. A bola de fogo não deixa mais o aldeão girando. Quem é atingido em cheio (menos de 3 m) fica no estado `em_chamas`: corre a 5,5 m/s em zigue-zague em volta da rota, com chaminhas e fumaça pequenas presas ao corpo, por 4 a 6 s. Ao pegar fogo, procura uma vez o poço ou a água a até 14 m e corre para lá, apagando ao chegar. A chuva apaga quem estiver a até 10 m do centro dela. Senão, apaga sozinho no fim e sobra uma fumacinha. Sem morte nem dano. Pegar com a mão também apaga. Quem está a até 11 m fica no estado `olhar` por 2 a 3,5 s, virado para quem pegou fogo, e não foge mais. Ajustes da revisão da B5: o deslize da queda para no lago, e o susto ignora quem está caído ou em chamas. Teste novo `testar_fogo` em `godot/tests/avora_test.gd`.

## M1 · Encontro de estradas recortado

19 dez, pelo Claude. O encontro de uma estrada nova com outra rua não ganha mais a peça redonda de ladrilho por cima. A faixa nova é recortada rente à beira do que já está calçado: rua de ladrilho, rua de terra, praça e o próprio traçado mais de 4 m para trás. Cada triângulo da faixa é recortado e a altura e o ladrilho dos pontos novos vêm do próprio triângulo, então não há mais pontas esticadas nem peças sobrepostas. Nas emendas entre pedaços de uma rua, um disco cobre a quina da curva. As estradas de saves antigos são redesenhadas assim ao abrir. Teste novo `testar_cruzamentos` em `godot/tests/avora_test.gd`, com dois T e um X na mesma rua.

## B5 · Queda do aldeão arremessado

19 dez, pelo Claude. O aldeão arremessado pela mão ou pelo Tutu não fica mais girando no lugar. Ao pousar com força, ele cai de frente na direção do arremesso, dá até duas cambalhotas conforme a velocidade, desliza um pouco com atrito, fica deitado um instante, levanta com a animação de ficar em pé e volta à rotina. Pousar devagar não derruba. O deslize para na água, em subidas e na borda dos lotes. O giro acontece em torno do meio do corpo, sem afundar no chão. Pegar com a mão ou salvar durante a queda deixa o aldeão em pé. O tapa do fogo e a pedra continuam com o atordoamento antigo até existir o sistema de morte. Teste novo `testar_queda` em `godot/tests/avora_test.gd`.

## B6 · Progresso das obras e revisão do teste da B4

As obras usam barras de progresso sem porcentagem. As estradas mantêm o aviso de falta de madeira. O painel do Tutu mostra a ação atual e a tela de vitória mantém população, alinhamento e tempo de jogo. A chance de ajuda continua a mesma.

O teste da B4 valida a rua no ponto de soltura. Se houver um obstáculo, o tronco pode cair ao lado. A recarga continua exigindo que ele esteja deitado na posição final e disponível para o Tutu. Nenhuma regra de plantio mudou nesta revisão. A suíte de Ávora passou em sete rodadas seguidas.

## B4 · Árvores sobre vias

Soltar uma árvore na praça ou em via de terra, construída ou em obra deixa o tronco deitado e disponível para o Tutu. A busca por espaço livre também evita plantar em vias quando o ponto escolhido na grama está ocupado. Ao recarregar, o tronco permanece no lugar e disponível para coleta. A entrega no depósito e a alimentação direta do Tutu continuam com prioridade.

## Revisão de B1.1, B2 e B3

O Tutu volta a considerar moradores livres. Ao entrar na pausa de 5 s, a tarefa limpa a lista de candidatos que não encontraram caminho, inclusive depois de três trios. As dobras das trilhas de terra a leste, oeste e sul deixam de iniciar estradas. O limite de 25° também vale entre as bordas, usando as alturas já consultadas pelo molde. A convocação em casas com a obra parada ficou anotada no backlog.

## B3 · Inclinação das estradas

O molde mede a inclinação entre amostras consecutivas no eixo da estrada. Acima de 25° em qualquer sentido, destaca o intervalo em vermelho e avisa “Terreno muito inclinado”. O jogador precisa corrigir o traçado antes de iniciar a obra. O teste de Ávora cobre o limite, a subida e a descida numa encosta real, a marcação parcial e a recusa sem cobrança.

## B2 · Arrasto na praça

A rua principal sob a praça capturava o arrasto da câmera. O atalho agora aceita a faixa de 1 m junto à borda da praça e as pontas das vias prontas. Emendas internas de 5 m ficam fora do atalho. O botão Estrada continua permitindo ramificações. O teste de Ávora cobre a câmera, a borda, as pontas e uma emenda depois de concluir a obra.

## B1.1 · Descanso e reserva de trabalho

Sem tarefa, o morador fica de 10 a 20 s em casa. O descanso normal dura de 1 a 5 s. O save v1 guarda o motivo em campo opcional. Só quem recebe uma reserva interrompe o descanso sem tarefa. A seleção atende coleta, construção e estrada e substitui o chamado antigo das obras.

A cada 0,25 s de jogo, até quatro buscas comparam trajetos dos três candidatos livres mais próximos em linha reta. Se o grupo falha, a busca passa ao próximo trio. Após três rodadas sem sucesso ou ao esgotar os candidatos, a tarefa espera 5 s. Após 5 s sem avanço, o morador libera a reserva e fica 5 s fora da seleção.

Godot 4.8 Linux · Passaram as suítes de Ávora, reservas (40 moradores) e desempenho sem janela (até 300), além dos testes Node e web. Conferência visual com três moradores e uma árvore disponível. FPS do notebook pendente.

## B1 · Morador entra e sai pela porta

Ao concluir uma casa e ao voltar da rotina, o aldeão caminha até a entrada, some durante o descanso e sai pela mesma porta. O save v1 ganhou um campo opcional para retomar a visita. Corrigido também o aviso de variável local em `simplificar` nas estradas. Teste de casa girada, recarga e retorno em `avora_test.gd`, com conferência visual em Ávora no Godot 4.8 Linux.

## 18 dez · Comparação Compatibility × Forward+

Feita no notebook, no branch `teste/forward-plus`, sem mexer na `main`. Detalhes, prints e tabela de FPS em `godot/comparacao/LEIA-ME.md` nesse branch.

- **Branch.** Forward+ com driver D3D12 no Windows, SSAO baixo, sol mais quente, ambiente frio, Filmic e a mesma névoa. Simulação, controles, saves e HUD sem mudança.
- **Vulkan.** Casas, templo, poço, depósito, Tutu e pedras saem na cor do céu na Radeon 610M. Ligado às cores de vértice da malha com o material (`vertex_color_is_srgb`). Converter as cores na importação não resolveu e foi revertido. D3D12 e Mobile ficam certos.
- **Desempenho no notebook.** O Forward+ em D3D12 fica perto do Compatibility com 40 a 75 moradores e melhor com 150. O SSAO custa de 5 a 6 FPS. Com 300 moradores, o limite é a CPU.
- **Decisão do Jean.** Adotar Forward+ com D3D12 depois de validar na GTX 1050 Ti. Ver [renderização no planejamento](planejamento.md#renderização).

## 18 dez · Integração do Godot AI 4.6.2

Aprovada pelo Jean como ferramenta local, fora do Git. Plugin 4.6.2 (release de 15 dez, zip conferido pelo SHA-256), uv 0.13.17 e Godot 4.8. Clientes: Claude Code (escopo local do projeto) e Codex CLI 0.177.4 (global). Nenhuma mudança no jogo. Instruções em [COMO_RODAR.md](COMO_RODAR.md#godot-ai-mcp).

- **Segurança.** Telemetria desligada antes do primeiro uso, sem arquivos criados. Vision Routing desligado e sem chaves. Servidor só em 127.0.0.1 com credenciais por sessão. 22 grupos excluídos, ficando 23 ferramentas (cerca de 14 a 15 mil tokens). A execução de código (`game_eval`) não pode ser desligada sem perder prints e logs.
- **Efeito no projeto.** Ativo, o plugin grava `[editor_plugins]` e o autoload `_mcp_game_helper` em `project.godot`. O autoload também carrega no jogo fora do editor, nos testes headless e no teste de desempenho. Por isso o plugin fica desativado por padrão.
- **Teste prático,** com o jogo em segundo plano e outra janela em foco:
  - Partida aberta e botão Começar clicado. Casas localizadas pela árvore de nós e projetadas na tela.
  - Cópia da casa pelo arrasto de 4 px e por 0,3 s parado. O molde segue o ponteiro e fica na mão ao soltar.
  - Molde vermelho por local inválido e por falta de madeira ("Em falta • Madeira −4"). R e Q giram 45°. Esc cancela.
  - Nenhuma obra criada: 0 obras e 7 casas do início ao fim.
  - Prints do jogo com o quadro atual. Print de modelo no editor com `view_target`.
  - Erros lidos: nenhum no jogo. No editor, 6 avisos de GDScript já existentes.
  - O gesto começa e termina sem foco. O cursor real não se move e o input real não chega ao jogo.
  - Não testado: perda de foco no meio do gesto. O `avora.gd` cancela nesse caso.
- **Outras verificações.** Árvore de nós, inspeção da Casa1, `visible` alterado e restaurado com desfazer, validação de GDScript (script quebrado acusou erro de parse). Suítes Godot, web (9 + harness) e Node (15) passaram com o plugin instalado. A partida rodou com o MCP desligado.
- **Limites.** `input_mouse` usa coordenadas da janela do jogo. As casas de `avora.tscn` só têm visual em execução. Abrir `.glb` direto deixa um diálogo modal no editor. Durante a partida de teste o alinhamento caiu de 0 para −12 sem causa confirmada.

Desempenho no notebook (Ryzen 5 7520U, Radeon 610M, 15 GB), `Testar-desempenho.cmd`, FPS por cenário:

| Moradores · vista | Antes | Depois (plugin instalado) | Editor + MCP abertos |
|---|---|---|---|
| 40 · perto | 14,3* | 21,0 | 20,7 |
| 40 · longe | 24,3 | 21,0 | 19,9 |
| 75 · perto | 20,2 | 19,2 | 18,7 |
| 75 · longe | 19,9 | 16,3 | 17,3 |
| 150 · perto | 14,3 | 12,2 | 13,1 |
| 150 · longe | 12,6 | 13,3 | 10,5 |
| 300 · perto | 6,9 | 6,8 | 7,0 |
| 300 · longe | 5,6 | 6,8 | 6,5 |

\* Primeira etapa da primeira rodada, provavelmente com aquecimento.

As diferenças ficam dentro da variação entre rodadas. A CPU do jogo fica entre 4 e 15% nas três medições, então a placa de vídeo é o limite. Memória estática do Godot +1 MiB (139,8 MiB com 40 moradores). Memória do processo entre 610 e 1.090 MB. Editor parado: cerca de 600 MB e 0,5% de CPU. Servidor MCP parado: cerca de 110 MB e 0,1% de CPU.

## Teste de desempenho de Ávora

- Entrada separada da partida com 40, 75, 150 e 300 moradores, duas distâncias de câmera e amostragem do início dos trechos de estrada. Aguardar medições no notebook antes de concluir sobre a escala.

## 18 dez · Preparação da Alpha 0.1

- Segundo estudo com 16 cenários de 30 horas, incentivo por casa e ajuda dos livres. [Regras e resultados](planejamento.md#famílias-e-autonomia).

- Estudo independente de população em 1× com 1.600 simulações e sete testes. [Resultados e hipóteses](#simulação-da-população). Nenhuma mudança na partida.

- Godot 4.8 · 2.1 entregue em `9df7979` e documentada em `29b2775`. O Jean autorizou adiantar a implementação e manteve a conferência manual para as 17h.
- [x] **2.1 · Usar a casa existente como primeiro caso.** Identificar o que o Godot já compartilha entre construções. Separar os dados de cada tipo (modelo substituível, lote, custo, etapas, entrada, capacidade e pontos de uso) das regras comuns de posicionamento, obra e salvamento. Pronto quando a casa continua permitindo girar, copiar, validar o terreno, construir, ocupar e recarregar partidas existentes. Conferir que uma segunda configuração de teste reutiliza as mesmas regras sem duplicar a lógica.
  - 18 dez · Casa, santuário e totem usam fichas em `godot/catalogo.gd`. Estradas mantêm o traçado e o custo por trecho. Preservada a escala vertical da obra atual. A segunda moradia existe só no teste de integração. Conferida a leitura de dados v1 anteriores à mudança com uma casa pronta e outra em andamento.
- [x] Godot, 18 dez. Tirar o mato das ruas novas à medida que cada trecho começa. Usar o piso real e recompor a limpeza na recarga, sem mudar o formato do save.
- [x] Godot, 18 dez. Giro pelo botão central restaurado a pedido do Jean. Mantido o botão direito, inclusive com molde ativo. A versão web conserva o comportamento anterior.
- Organização dos documentos e definição do escopo inicial da Alpha, sem mudança de jogabilidade.

## Controles e estado das duas versões em 18 dez

- No Godot, arrastar com direito ou central gira e inclina a câmera. A roda dá zoom ou gira prédios em 45° como R e Q/E. O molde se volta para a rua ou praça até o primeiro giro manual. Soltar uma cópia mantém o molde na mão. Outro clique confirma. Esc cancela.
- Estradas no Godot usam dois cliques, curvas, encaixe e junções. Até três aldeões levam madeira e trabalham em trechos de 5 m. Cada trecho iniciado limpa o mato sobre o piso. Ao carregar, a limpeza é reconstituída pelo progresso salvo.
- Manutenção concluída. Esc cancela a construção antes de soltar o ponteiro e a suíte detecta exceções nos eventos.
- Revisão visual de Ávora implementada, aguardando o Jean conferir. As malhas e texturas novas são geradas no `index.html`. A mão usa ossos nos quatro dedos e polegar articulado. As árvores compartilham um atlas de folhagem e os tufos são agrupados por setor. Manter o contorno dos lotes nos novos modelos e testar com `assets_test.js`.
- Na web e no Godot, arraste com o botão esquerdo ou segure por cerca de 0,3 s sobre uma casa, santuário ou totem pronto para copiar. Na estrada pronta, o mesmo gesto inicia outro trecho. Mesmo sem materiais dá para puxar a cópia ou a estrada. A prévia fica vermelha e a obra só começa com recursos suficientes em local válido. Somente na web o botão central continua sem girar a câmera. No chão livre, o esquerdo move o mapa. Com um molde do menu, o esquerdo confirma a posição. No celular, o gesto de toque continua valendo. Falta o Jean conferir esse controle e o desvio de construções pelos aldeões (`drag_test`, `rot_test`, `vill_test`).

## Feito
- [x] Manutenção pós-Fase 1 — cancelamento por Esc antes de soltar o ponteiro, detecção de exceções em eventos nos testes e atualização dos guias. Os nove testes passaram.
- [x] R1 (15 dez): construções subindo do chão, objetivo de crescimento, fé e milagres, Tutu que aprende, céu e som
- [x] R2 (15 dez): mão menor e mira pela ponta dos dedos, Tutu menor e fofo, visual arredondado
- [x] R3 (15 dez): ilha maior, árvore arremessada solta no chão, modelos CC0 animados, texturas
- [x] R4 (15 dez): Tutu gatinho, aldeões sem cabeça corrigidos, vila num platô

## A fazer (backlog aprovado por fases)
A Fase 1 está aprovada. Em 18 dez o Jean reorganizou as oito fases seguintes. A numeração antiga fica nas anotações históricas.

### Fase 1: Base da cidade
Fase concluída e aprovada. O Jean autorizou a 2.1 antes da conferência manual dos ajustes pós-Fase 1 (`8978d4a`). Cópia e desvio continuam na lista das 17h.

- [x] 1.1 (APROVADA na revisão 15 dez, prints em reviews/1.1/) Pré-cidade organizada: rua principal + transversais; casas alinhadas de frente pra rua; nada sobreposto; templo e depósito numa praça.
- [x] 1.2 (APROVADA 16 dez, reviews/1.2/) Estrada como construção: no menu; arrastar desenha; liga às existentes; aldeões mais rápidos nela.
- [x] 1.3 (APROVADA 16 dez, reviews/1.3/) Girar antes de colocar: roda do mouse e Q/E giram o molde; fica na rotação escolhida.
- [x] 1.4 (APROVADA na revisão 16 dez, commit 983a040, reviews/1.4/REVISAO.md) Construir arrastando: pegar casa/estrada pronta gera molde igual; soltar em lugar livre manda construir; inválido fica vermelho.
  - Retomada 16 dez 17h28, implementada e aprovada 16 dez.
  - Já escrito, ainda NÃO testado: pegar casa pronta vira molde (estrada: segurar parado ~0,5 s); soltar cria obra que 1 a 3 aldeões vão construir; molde vermelho no inválido; checagem do contorno inteiro na rotação (rua, praça, plantação, água, casas).
  - (Jean 16 dez) Ajuste no critério: clicar numa estrada pronta, segurar o botão e arrastar pro lado já começa uma estrada NOVA saindo daquele ponto, sem precisar clicar no botão Estrada (não é copiar a estrada). Casa: segurar e arrastar uma casa pronta já vira molde de casa nova (isso já estava escrito). Rever o "segurar parado ~0,5 s" da estrada pra bater com isso.
  - Falta: rodar e corrigir rot_test, road_test, town_test, harness; escrever teste da 1.4; conferir town_test com casas feitas por aldeões; copiar pra src/; relatório ao coordenador.
- [x] 1.5 (APROVADA 16 dez, commit b919f56, reviews/1.5-v2/. Iniciada 16 dez 17h50, junto com o ponto 1 da revisão 1.4: clique simples sem arrastar numa casa não pega molde) Animação de agarrar (pedido do Jean 15 dez: 'ta horrivel'): pegada certa pra cada coisa (Jean: 'se agarrar uma arvore, a mão segura ela como se fosse um copo. Se agarrar um aldeão, agarra como se tivesse pegando um bonequinho'): árvore pelo tronco, em pé, dedos em volta como copo; aldeão pela cintura entre polegar e dedos, como bonequinho; pedra na mão fechada como bola; dedos fecham suave; aldeão/árvore/pedra presos na palma, sem flutuar nem atravessar; abre suave ao soltar/arremessar; nada treme ou pula.
- [x] 1.6 (APROVADA 16 dez na correção 1, commit f492fc8, reviews/1.6-v1/; inclui Tutu não atravessa construções; tests/tray_test.js) (Jean 16 dez) Barra de construções no estilo do Black & White 2 (pode ter outras abas depois, tipo Vegetação; definir com o Jean): botão "Construções" abre uma barra rolável pros lados com todas as construções possíveis; cada item com uma imagem da própria construção em cima (render do modelo do jogo) e o nome embaixo; clicar pega o molde. Pronto quando: a barra abre e fecha, rola pros lados (roda/arrastar/setas, e no celular arrastando), mostra imagem + nome de cada construção, e escolher uma pega o molde como hoje; o resto do HUD reorganizado sem cobrir a ilha.
- [x] 1.7 (APROVADA 16 dez na correção 1, commit 5717e95, reviews/1.7-v1/; inclui o aviso sem WebGL; tests/save_test.js) (sugestão minha, APROVADA pelo Jean 16 dez) Salvar o jogo: salva sozinho no navegador (localStorage) de tempos em tempos e ao fechar; ao abrir de novo continua de onde parou; botão de começar do zero. Pronto quando: construir, fechar a aba, abrir de novo e estar tudo lá.

## Migração gradual para Godot

- [x] Etapa 7 de 7, revisão de comportamento com o index.html em 17/12/2026. O projeto Godot 4.8 continua independente do site. A revisão encerra as sete etapas com diferenças registradas abaixo. A tarefa 2.1 continua aguardando aprovação.

### Comparação por sistema ao fim da etapa 7

Registro histórico. Para os controles atuais e as alterações posteriores de estradas, prevalecem o guia COMO_RODAR.md e as correções de 17 e 18 dez.

| Sistema | Conferido ou corrigido no Godot | Ainda diferente ou faltando |
| --- | --- | --- |
| Início e crescimento | Nova partida com 7 casas, 16/21 moradores, 4 madeiras, 2 pedras e 20 de fé. Mantidos nascimentos, bônus de 30 de fé e metas de 25 e 40. | Posições iniciais aproximadas. Vitória imediata com pausa e resumo próprio. A web espera 2,6 s. |
| Câmera, mouse e toque | Arrasto, zoom, Q/E, giro de 15° e cópia após 4 px. Toque emulado com espera de 0,3 s ou arrasto. Setas giram o molde 45°. HUD escalável e botão Cancelar. | Vistas 1–4 e troca com V são da prévia. Faltam gestos com vários dedos e validação em aparelho físico. |
| Mão e impactos | Destaque do alvo, limiar de lançamento, árvores deitadas e replantio, atordoamento por pedra ou queda forte. No mar os objetos somem e perder um morador custa 9 de alinhamento. | Seleção por caixas, mão e pegadas provisórias. Sem animação de afundar. O mar depende do fim da malha de colisão e exige arremesso. Em terra ainda se procura espaço livre para pousar. |
| Estoque e aldeões | Entregas manuais a menos de 5,5 m do depósito dão 4 madeiras ou 3 pedras. Orações simultâneas usam o limite de 28% arredondado para cima. Mantidos bônus de via e taxas de fé. | Preservada a coleta automática da etapa 2, ausente na web. Altera o ritmo econômico e de oração. Fontes esgotadas continuam no mapa. Rotas e desvio usam grade. |
| Construções e estradas | Conferidos custos, duração, conexão, rotação e prévia sem material. Até três postos por prédio e dois por via. Cópia de estrada termina ao soltar, inclusive sem recursos. | Barra fixa sem bandeja rolável e miniaturas. Recrutamento depende das rotinas. Lotes girados conservadores, limites aproximados de campos, relevo, vegetação e junções de vias. |
| Milagres e alinhamento | Chuva e Fogo custam 40. Mantidos brotos, incêndios, fuga e vapor. Tutu reage ao fogo próximo. Céu e neblina variam com o alinhamento. | Efeitos e cores simplificados, sem tremor de câmera. Posição dos brotos depende da malha. |
| Tutu | Além de seguir e entregar árvores, pode pegar um aldeão por 1,3 s e arremessá-lo. Carinho e tapa por 14 s após o gesto ensinam em sentidos opostos para entrega e arremesso. | Caminhada, carga, alimentação e reações visuais provisórias. A escolha de alvo considera também os estados de coleta do Godot. |
| Missões e áudio | Lume e Brasa têm 7 e 6 objetivos em sequência, com +10 de fé e ±6 de alinhamento. Sons sintetizados e botão Silenciar. | Faltam falas dos conselheiros, avisos animados, ajuda dentro da partida e parte dos efeitos sonoros. |
| Salvamento | Guarda missões, população após perdas, tipo de carga e ensino do Tutu. Saves da etapa 6 mantêm sua população e começam sem progresso de missões. | Arquivo próprio, sem conversão do localStorage. Rotas são recalculadas e o tempo de segurar um aldeão reinicia ao carregar. |

### Verificação da etapa 7

- [x] Godot 4.8 no Windows, importação headless, partida curta de 30 quadros e suíte avora_test.gd com TUDO OK. Testes incluem entregas, mar, replantio, impacto, equipes, toque simulado, destaque, mudo, Tutu, missões, recarga, formato antigo e vitória. Os nove testes web e o harness passaram com script temporário fora do repositório.
- [x] Cena renderizada em 900 × 506 com save temporário, inspeção do HUD e comandos automatizados de Casa e Chamar Tutu.
- [ ] Jean conferir uma partida completa até Cidade, desempenho com 40 moradores, ritmo da fé e das entregas, pegada, volume dos sons e gestos em tela de toque real.

### Histórico das etapas 1 a 6

As pendências abaixo registram o estado de cada entrega. A revisão da etapa 7 acima prevalece.

- [x] Base visual independente em `godot/`. A vila, o templo, a casa e o Tutu com a mão têm vistas próprias. A tecla V alterna dois modelos preservando a entrada e a colisão da casa. Teste em `godot/tests/avora_test.gd`.
- [x] Etapa 1 de controles no Godot 4.8. Arrastar o chão com o esquerdo move o mapa. Direito gira e inclina, rodinha aproxima e afasta, WASD/setas movem e Q/E giram. A mão acompanha o mouse. Segure o esquerdo para levantar árvores, pedras e aldeões e solte para colocar no terreno. A cena usa três aldeões do modelo Quaternius (CC0) do navegador, convertido para GLB sem quantização. Testes em `godot/tests/avora_test.gd`.
- [ ] Jean conferir a sensibilidade da câmera e a seleção de perto e de longe. A seleção usa caixas aproximadas.
- [x] Etapa 1 de 7 no Godot 4.8. A mão fecha ao pegar e abre ao soltar. Soltar após uma pausa coloca o objeto no chão. Arrastar acima de 13 unidades/s nos últimos 120 ms arremessa com velocidade limitada a 75 antes do impulso, como na web. Árvores, pedras e aldeões pousam em espaço livre próximo, respeitando outros objetos, casas, templo, depósito, poço e Tutu. Na borda, ficam em terra. Testes em `godot/tests/avora_test.gd`.
- [ ] Conferir jogando o gesto e o encaixe dos dedos. Ainda faltam árvores caídas de lado, efeitos de impacto e comportamento no mar. A plantação decorativa ainda não tem limites individuais.
- [x] Etapa 2 de 7 no Godot 4.8. Três aldeões caminham pelo relevo, contornam lotes, templo, poço, depósito e Tutu, rezam por 9 a 16 s e retornam à frente de casa. A mão interrompe a rota e preserva a carga. A prévia mostra os materiais entregues e a fé.
- [x] Coleta provisória no Godot com os valores sugeridos na 2.3. Dois aldeões buscam madeira e um busca pedra. Cada árvore fornece 12 unidades e cada pedra 20. A cada 2 s, uma unidade passa para a carga visível (até 4 toras ou 3 pedras). Só a entrega aumenta o estoque. Testes em `godot/tests/avora_test.gd` simulam 180 s e forçam um desvio ao redor do templo.
- [ ] Conferir em jogo o ritmo e as animações. Fontes esgotadas permanecem no cenário. Faltam crescimento e reposição, troca de profissão e ajuste das animações.
- [x] Etapa 3 de 7 no Godot 4.8. Barra de moldes, arrasto, rotação em passos de 15°, cópia com o botão esquerdo e Esc. Casa custa 6 madeiras, santuário 8 madeiras e 4 pedras, totem 6 de cada. Estradas conectadas de 3 a 45 m custam 1 madeira por 5 m ou fração. Prévia vermelha sem recursos ou em local inválido. Cobrança única ao confirmar. As obras bloqueiam os lotes, atualizam rotas e mostram progresso. Um aldeão trabalha em cada obra e pode ser interrompido pela mão. Vias prontas aceleram os aldeões. Testes em `godot/tests/avora_test.gd`.
- [ ] Jean conferir a cópia por arrasto e pressão longa, o encaixe das estradas nas encostas e o ritmo das obras com três aldeões. Santuário e totem têm arte provisória. Lotes girados usam retângulos alinhados ao mapa para navegação e separação, o que pode exigir folga extra. Faltam miniaturas, acabamento das junções e vegetação rasteira das vias, equipes maiores e efeitos de progressão das construções.
- [x] Etapa 4 de 7 no Godot 4.8. A vila começa com 20 de fé. Cada aldeão em terra gera 0,015 por segundo e a oração soma 0,18 no templo ou 0,30 no santuário ou totem pronto. O painel mostra a fé, quantos rezam e o alinhamento. Cada milagre custa 40 de fé.
- [x] Chuva dura 9 s, apaga incêndios próximos e faz brotar até 7 árvores coletáveis (+4 de alinhamento). Fogo cria uma bola na mão. O impacto em terra incendeia árvores, atordoa ou afugenta aldeões e reduz o alinhamento em 8. No mar só levanta vapor. Testes em `godot/tests/avora_test.gd` cobrem as taxas, os controles, os custos, o arremesso e a interação entre os milagres.
- [ ] Jean conferir em jogo o tempo até o primeiro milagre com três aldeões, a mira da chuva em encostas e a visibilidade da bola na mão. Efeitos provisórios. Faltam sons, tremor da câmera, reação do Tutu e integração com missões. A seleção de terreno para as mudas aproxima as regras da web com a malha do Godot.
- [x] Etapa 5 de 7 no Godot 4.8. Tutu passeia, segue a mão por 18 s e contorna os prédios e as obras em uma grade própria. Clique nele para abrir Carinho, Tapa e Seguir. Chamar Tutu interrompe a coleta e solta a árvore. O depósito recebe 4 madeiras por entrega.
- [x] Carinho e tapa mudam a disposição de ajudar em ±0,06 ou ±0,30 no primeiro gesto até 14 s após entregar. O painel mostra a chance de ajudar e a barra Cruel/Bondoso de −100 a +100. Gestos valem ±3. Casa, santuário e totem prontos valem +3, +14 e −14. Chuva e Fogo mantêm +4 e −8.
- [x] Testes em `godot/tests/avora_test.gd` cobrem menu, aprendizado, prazo, alinhamento, desvio de obra nova, disputa de árvore com a mão, interrupção, entrega e 180 s de simulação com aldeões.
- [ ] Conferir em jogo a frequência de entregas, a posição da árvore e o desvio em ruas estreitas. Reações visuais provisórias. Faltam animações de caminhada e carga, sons, arremesso de aldeões pelo Tutu e aprendizado dessa ação. Quando não ajuda, por enquanto ele passeia.
- [x] Etapa 6 de 7 no Godot 4.8. F5 abre a tela de início com crédito Quaternius (CC0). Começar ou Continuar libera a simulação. Começar do zero pede um segundo clique antes de apagar. A prévia mantém os três aldeões iniciais e o estoque da etapa anterior.
- [x] Salvamento independente em `user://avora.save` a cada 15 s, ao perder o foco, pausar o aplicativo, fechar a janela e chegar a Cidade. Guarda câmera, tempo, fé, alinhamento, estoque, moradores e cargas, Tutu, fontes, brotos, obras, prédios, vias e efeitos de chuva e fogo. Arquivo temporário e verificação de integridade. Ao carregar, moradores recalculam as rotas e objetos na mão voltam à origem.
- [x] HUD com população, capacidade e próxima meta. Cada casa pronta gera um aldeão e oferece três vagas. Primeiro nascimento aos 12 s, depois a cada 8–13 s se houver vagas. Vila com 25 e Cidade com 40, com 30 de fé por avanço. A vitória mostra um resumo e permite continuar.
- [x] `godot/tests/avora_test.gd` cobre início, salvamento em arquivo isolado, arquivo truncado, restauração com obra pela metade, estrada e milagres, lotação, vitória com 14 casas e recarga sem repetir bônus.
- [ ] Conferir o ritmo de crescimento e o desempenho com 40 aldeões numa partida completa. Revisar HUD em janelas pequenas e controles de toque na etapa 7. Manter o site funcionando e respeitar a aprovação pendente antes da tarefa 2.1.
- Arte provisória em GLB. Adiar ferramentas pagas como Higgsfield. Manter os modelos substituíveis e conferir as animações ao trocar personagens.

## Revisão visual de Ávora
- [~] Pedido do Jean após a Fase 1. Modelos originais com mais detalhes nas construções, na vegetação, na mão e no Tutu. Implementados em Three.js, com texturas geradas localmente. Aguardando avaliação visual e de desempenho pelo Jean.
- Casas com telhados de duas águas e arcos de pedra, depósito, poço, templo com cúpula, santuário e totem. Árvores com ramos e folhas, vegetação rasteira, rochas, campos decorativos e materiais de terreno. Mão articulada e Tutu laranja com pelagem listrada. Os campos continuam decorativos até a tarefa 2.1.
- Conferir com `tests/assets_test.js`, a suíte completa e a lista visual do `COMO_RODAR.md`. Manter os controles, o salvamento e o crédito Quaternius (CC0).

## Ajustes pequenos achados nas revisões (fazer no fim da fase ou quando couber)
- [~] Ajustes pós-Fase 1 (pedidos do Jean 16 dez 20:08 e 20:18), implementados 16 dez, aguardando revisão: (a) molde mais rápido (gesto original restaurado): arrastar a partir de qualquer parte da casa ou de uma estrada pronta já pega o molde/estrada sem mover o mapa; segurar ~0,3 s também pega; clique simples na casa não pega. (b) Aldeões não atravessam construções (templo, depósito, poço, casas, obras), mesmo desvio/caminho do Tutu; na própria casa entram pela frente. Pronto quando: nenhum aldeão dentro de construção em 3 min de jogo e eles ainda chegam no trabalho, na obra e em casa. Testes: tests/drag_test.js, rot_test.js, vill_test.js.
  - **Controle atual (Jean)**. Arraste com o esquerdo ou segure por cerca de 0,3 s sobre uma construção ou estrada pronta. Arrastar no chão livre move o mapa. O toque continua funcionando. Aguardando conferência junto com o desvio dos aldeões.
  - [x] Pedido do Jean — permitir copiar casa, santuário, totem e puxar estrada sem recursos. Prévia vermelha, aviso de material e nenhuma obra ou cobrança até haver recursos e espaço. O teste `drag_test` verifica a cor antes e depois de repor recursos.
  - [x] Corrigido o giro indevido da câmera com a rodinha fora do alvo ou com molde ativo. O teste `drag_test` cobre os dois casos e o giro pelo botão direito.
  - Histórico da revisão anterior do gesto de cópia. A ponta da mão também seleciona a parede com zoom. A casa fica acesa durante a pressão. No mouse, 4 px de arrasto já iniciam a cópia. Na estrada com madeira, a câmera fica parada desde o início. Conferir jogando antes da 2.1.
- [x] (Jean 17 dez) Voltar o gesto de copiar construção como era antes da rodinha. Na web e no Godot, arrastar com o esquerdo ou segurar por 0,3 s copia casa, santuário e totem prontos ou inicia um trecho de estrada. Clique curto e botão central não copiam. Passaram os nove testes web, harness.js, importação do Godot 4.8, 30 quadros e avora_test.gd. No Chrome com WebGL, conferidos o molde da casa e o botão central. Falta a conferência visual no Godot.
- [x] (Jean 17 dez) Modo de teste no Godot 4.8. Na raiz, execute `godot --path godot -- --madeira-999` em depura??o para come?ar com 999 de madeira. Usa `user://avora.save.teste` e mant?m o estoque salvo ao continuar. Sem o argumento, o jogo usa o save normal e come?a com 4 de madeira em partida nova. Importa??o, 30 quadros em cada modo e avora_test.gd passaram em headless.
- [x] Godot, layout parte 1. Abertura com título em destaque, objetivo, ações hierarquizadas e crédito Quaternius (CC0). Importação, 30 quadros e avora_test.gd passaram em headless. Abertura conferida em 960×540 com Enter em partida nova. Conferir visualmente com save existente.
- [x] Godot, layout parte 2 (17 dez). Recursos, atalhos, som, Tutu e missões em painéis. Ações com custos, destaque da seleção e aviso só dos materiais em falta. Mantida a escala proporcional da janela. Importação, 30 quadros e avora_test.gd passaram em headless. Suíte gráfica passou com testes de sobreposição em 960×540 e 1280×960. Captura conferida com molde de casa. Falta conferir o conforto de leitura em partida longa.
- [x] (Jean 17 dez) Godot: o menu de Carinho, Tapa e Seguir acompanha o Tutu e a c?mera, inclusive no zoom. Aparece abaixo se faltar espa?o acima e fecha quando o centro do Tutu sai da tela. Importa??o, 30 quadros e avora_test.gd passaram em headless. Pendente conferir visualmente com F5.
- Tutu atravessa construções (entra nas colunas do templo, fica dentro do depósito) — revisão 1.1. Jean pediu de novo em 16 dez: fazer junto com a 1.6 (Tutu desvia de templo, depósito, casas, obras e outras construções em vez de atravessar). Pronto quando: andando atrás da mão e indo ao depósito, o Tutu nunca fica dentro de construção.
- Templo a ~0,5 m da borda da rua principal — revisão 1.1.
- 3 árvores frutíferas dentro da praça (estética) — revisão 1.1.
- Mostrar mensagem clara quando o navegador não tem WebGL, em vez de travar em 100%. (feito junto com a 1.7)

### Histórico das revisões
As referências antigas a pastas de revisão e de código registram o fluxo da época. Essas pastas não fazem parte do repositório atual.

- Mão parou de responder uma vez após redimensionar a janela (revisão 1.2); limpar lista de toques (ptr) no blur e no lostpointercapture — corrigido na 1.3.
- Mancha escura comprida ao lado do laguinho a oeste da vila — revisão 1.2.
- Vinco diagonal na textura da curva entre trechos de estrada; prévia com ponta reta vs estrada com ponta redonda — revisão 1.2.
- Checagem de terreno olha só o centro do molde: totem fica verde sobre plantação, santuário saiu com borda na estrada (revisão 1.3) — incluído na 1.4 (checar contorno na rotação, recusar plantação).
- Um evento grande de roda (rolagem rápida) gira só 15° (revisão 1.3).
- Q segurado ao entrar no modo construir continua girando a câmera até soltar (revisão 1.3).

## Anotações do Jean (16 dez, durante a pausa)
Pedidos que o Jean for falando enquanto o trabalho está pausado. Cada pedido vai direto pra etapa certa do backlog (item existente ou novo item na fase que combina), marcado "(Jean 16 dez)"; aqui fica só a lista do que entrou e onde. Não fazer nada ainda.
- 1.4: estrada nova saindo do ponto onde se arrasta uma estrada pronta; casa arrastada vira molde (já estava).
- 1.6 nova: barra rolável de construções com imagem e nome.
- 2.3: começar com aldeões já em cada profissão; reprodutor é profissão e só ele gera aldeões.
- 2.4 nova: obra com fundação, construtores, gasto de recurso aos poucos e tempo.
- 2.1: campo de trigo é construído (obra da 2.4), mas fica em outra aba da barra (tipo Vegetação), não em Construções. Abas a definir depois.
- 2.5 nova: lago de peixes na aba Vegetação, com pescador.
- Regra nova no fluxo: sugerir melhorias; óbvias fazer direto.
- Peixe junto com a outra comida: aprovado. 1.7 nova: salvar o jogo (aprovado).
- 2.5: regras trigo x peixe aprovadas (safra x diário, estoque do lago, bônus de variedade).
- Fase 1 (junto com a 1.6): Tutu para de atravessar construções (Jean 16 dez).
- 2.3: coleta com estoque na árvore/pedra e limite de carga (Jean 16 dez). 2.4: construtor busca material no depósito em viagens. 2.6 nova: aldeões preferem andar na rua.

## Godot 4.8 — correções do teste de 17 dez
- [x] 1 de 4. Mão divina com dois ossos por dedo e polegar articulado. Repouso, apontar com molde, pegada em copo no tronco e no aldeão, pegada arredondada para pedra e fogo, abertura ao soltar e gestos no Tutu. A mão acompanha o relevo e ajusta a escala durante a pegada. Importação, execução curta e avora_test.gd passaram em modo headless.
- [ ] Conferir visualmente com F5 o contato dos dedos em diferentes níveis de zoom e os gestos de carinho e tapa no Tutu.

- [x] 2 de 4. Tutu animado pelos pivôs do GLB, seguindo a versão web. Repouso, caminhada, corrida, carga, carinho, tapa e salto com mastigação ao receber uma árvore. Importação, execução curta e avora_test.gd ampliado passaram no Godot 4.8 headless.
- [ ] Conferir com F5 a passada e o encaixe da carga nas patas do Tutu.
- [x] 3 de 4. Casa, santuário, totem e estrada usam molde translúcido ao selecionar ou copiar. Verde com local válido e recursos, vermelho se faltar material ou o local for inválido. Só a confirmação válida inicia a obra e cobra o custo. Importação, execução curta e avora_test.gd passaram em modo headless. Falta conferir a aparência em tela.
- [x] 4 de 4. Aldeões com paletas da web, três chapéus ou cabeça descoberta e aparência salva. Variação de ±6% sobre a escala fixa da web. Animações Quaternius com ritmo de caminhada, corrida, trabalho e oração (Man_Clapping), entrega com pacote, salto e morte no mar. Importação, 30 quadros e avora_test.gd passaram no Godot 4.8 headless.
- [ ] Conferir com F5 o encaixe dos chapéus e da carga em movimento.

## Godot 4.8 — correções pedidas pelo Jean (17 dez, noite)
Aprovadas pelo Jean. Uma etapa por commit.
- [x] 1. Telhado do armazém piscando ao girar a câmera. Causa: a camada de telhas ficava no mesmo plano da tábua do telhado (0,2 mm), então as duas brigavam pelo pixel (z-fighting). Telhas levantadas 3 cm nos GLB do depósito, das casas e do poço. Também geradas mipmaps com filtro anisotrópico para as texturas embutidas, que vinham sem e tremiam de longe. Teste `testar_telhados` no avora_test.gd.
- [x] 2. Estrada não entra mais na praça principal. Pode encostar na borda (até 1 m) para ligar nela. O molde fica vermelho e o aviso diz "Não dá para fazer estrada na praça". Por cima de casas, obras, depósito, poço e templo já era bloqueado e agora tem teste. Teste `testar_estrada_proibida` no avora_test.gd.
- [x] 3. Árvores no meio do chão. As 3 frutíferas que estavam dentro da praça foram para a grama ao lado. Árvores e pedras agora só ficam na grama: fora da praça, a 1,5 m das ruas e a 2 m das construções. Ao abrir um jogo novo ou salvo, o que estiver fora disso vai para a grama mais perto. O milagre que faz árvore nascer usa a mesma regra. Teste `testar_arvores` no avora_test.gd.
- [x] 4+5. Girar e molde na mão. A roda do mouse e a tecla R giram o prédio de 45° em 45° (Q/E e as setas da tela também, no mesmo passo). Escolher um prédio na barra ou arrastar uma casa pronta para copiar deixa o molde preso na mão. Soltar o botão não constrói mais. O prédio só é construído no próximo clique no chão. Esc cancela. O botão direito continua girando a câmera e não cancela. A estrada continua sendo puxada com arrasto (mudou na etapa 9). Testes em `testar_obras` no avora_test.gd.
- [x] 6. Rua construída com o mesmo ladrilho da praça, na mesma escala. As ruas antigas da vila continuam de terra. Enquanto está em obra a rua fica mais escura e clareia até ficar pronta. Teste em `testar_obras` no avora_test.gd.
- [x] 7. Mais árvores. A ilha começa com 60 árvores, eram 40. As 20 novas ficam na grama, de 36 a 80 m do centro da vila, com pelo menos 5,5 m entre uma e outra, e seguem a regra da etapa 3. Posições fixas na cena, sem custo extra ao abrir o jogo. Teste em `testar_arvores` no avora_test.gd.
- [x] 8. Com o molde na mão perto de uma rua (até uns 4,5 m da beira) ou da praça, o prédio vira sozinho com a porta para ela, no esquadro. Longe de rua segue como antes. Se o jogador girar com a roda, o R, Q/E ou as setas da tela, o giro dele vence e o automático desliga até pegar outro molde. Vale para Casa, Santuário e Totem. Teste `testar_frente_para_rua` no avora_test.gd.

- [x] 9. Estrada nova (pedido das 00:52 às 01:00). Um clique numa rua ou na praça começa o traçado, sem segurar. A estrada segue o mouse em curva suave, no máximo 15° por metro, e até 60 m. Passar o mouse de volta por cima da ponta apaga pedaço por pedaço; cruzar uma parte antiga sem voltar não apaga nada. Outro clique constrói, Esc cancela. Enquanto desenha mostra madeira e metros, e pinta de vermelho o pedaço que passa por construção, praça, pedra ou chão ruim. Encostar no próprio traçado ou numa rua gruda e liga: fechar um círculo fecha certinho, cruzar outra rua de ladrilho vira cruzamento sem ladrilho por cima, e trecho que já tem rua não cobra. Ao confirmar, a estrada vira molde escuro e os aldeões fazem de 5 em 5 m, começando pela ponta ligada à vila. Cada trecho cobra 1 madeira quando começa; sem madeira a obra para, os aldeões saem e voltam sozinhos quando entra madeira. Trecho pronto já vale como rua. Teste `testar_tracado` no avora_test.gd. Obra de estrada de save antigo volta como reta.

- [x] 10. Correção da estrada nova (pedido das 01:31 e 01:33). Obra parava em 99%: com o passo pequeno do jogo, a soma do trabalho ficava uma fração abaixo do fim do último trecho e a obra nunca fechava; agora cada trecho fecha certinho e a estrada vira pronta. Rótulos de % não ficam mais um em cima do outro. A ponta gruda bem antes: chegando a uns 2 m de uma rua, de uma rua de terra ou da borda da praça, ou do próprio traçado, ela liga sozinha. Junção: onde estradas de ladrilho se encontram (T, cruz ou círculo fechando), entra uma peça própria com ladrilho no padrão da praça, e a faixa que chega é cortada na beira da outra, sem ficar por cima. Na rua de terra e na praça o ladrilho para rente à beira, sem passar por cima. Antes a grudada podia puxar a ponta para trás numa rua comprida; corrigido. Testes em `testar_tracado` (obra chegando a 100% com passo de 1/60 s, círculo fechando com peça de junção, cruzamento cortado, ponta rente à rua de terra e à praça).
- [x] 11. Aldeões constroem a estrada acompanhando ela (pedido das 01:50). Cada aldeão só trabalha no trecho de 5 m onde está; terminou, anda até o próximo trecho livre e continua. Até 3 aldeões por estrada, cada um num trecho diferente. A madeira sai do armazém: o aldeão passa lá e leva um lote (até 4, nunca mais do que falta na estrada) e paga 1 por trecho quando começa; sobrou, devolve no armazém. Sem madeira no armazém a obra para com "falta madeira" e volta quando chegar. Save guarda o progresso de cada trecho e a madeira na mão. Teste em `testar_tracado`: dois aldeões pegam trechos diferentes, levam o lote certo, longe do trecho não avança, perto avança.

## Simulação da população

Executar `node ferramentas/populacao.js` e testar com `node --test tests/populacao.test.cjs`. Estudo separado do jogo. Foram 100 sementes por cenário (10001 a 10100), cinco horas em 1×, com observações a cada minuto. As colunas 1h a 5h mostram a população mediana. As cinco últimas mostram **minutos até o primeiro alcance** entre as partidas que chegaram lá. Sem percentual, todas chegaram. Travessão indica zero de 100. Usamos a mediana inferior.

| Cenário | 1h | 2h | 3h | 4h | 5h | 40 | 50 | 100 | 150 | 300 |
|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| Godot atual | 79 | 139 | 199 | 259 | 319 | 21 | 31 | 81 | 130 | 280 |
| Sem obras | 21 | 18 | 19 | 21 | 19 | — | — | — | — | — |
| Uma casa / 10 min | 33 | 48 | 67 | 83 | 98 | 82 | 120 | 296 (51%) | — | — |
| Uma casa / 3 min | 44 | 96 | 145 | 169 | 170 | 52 | 65 | 125 | 187 | — |
| Comida para 80 | 44 | 77 | 78 | 69 | 77 | 52 | 65 | — | — | — |
| Um casal por vez | 40 | 63 | 83 | 85 | 85 | 59 | 80 | — | — | — |
| Quatro reprodutores | 44 | 123 | 186 | 237 | 269 | 48 | 63 | 105 | 145 | — |
| Pausa igual | 43 | 93 | 142 | 168 | 170 | 52 | 67 | 128 | 192 | — |
| Pausa igual · 4 | 43 | 116 | 186 | 238 | 271 | 48 | 63 | 112 | 146 | — |
| Quatro · vagas livres | 44 | 123 | 231 | 311 | 340 | 48 | 63 | 103 | 136 | 230 |
| Dupla fixa · mista | 42 | 69 | 92 | 98 | 100 | 56 | 74 | 226 (90%) | — | — |
| Dupla fixa · mulheres | 22 | 24 | 23 | 24 | 25 | — | — | — | — | — |
| Dupla fixa · homens | 44 | 97 | 147 | 174 | 179 | 52 | 65 | 124 | 184 | — |
| Dupla mista · pausa igual | 22 | 23 | 21 | 22 | 22 | — | — | — | — | — |
| Dois homens · pausa igual | 22 | 24 | 23 | 25 | 25 | — | — | — | — | — |
| Seis fixos · pausa igual | 33 | 50 | 58 | 61 | 62 | 80 | 114 | — | — | — |

**Hipóteses, ainda sem efeito no jogo**

- Base da Fase 5 com dois reprodutores em rodízio, 21 vagas iniciais e uma nova casa de três vagas a cada 3 min, inclusive após a vitória. Comida suficiente, salvo indicação. Cada formação ocupa um reprodutor por 2 min. A profissão pode passar para outro adulto disponível. A mãe volta a formar casal após 17 min. O pai pode voltar em 2 min ou, nos cenários de pausa igual, em 17 min. O intervalo restringe a reprodução, não o trabalho.
- Nos grupos fixos, os primeiros adultos elegíveis de cada sexo mantêm a profissão durante a gestação e a recuperação até envelhecerem. Substitutos assumem por ordem de entrada na população. Cada par inclui pelo menos um titular. O cenário de duas mulheres fixas já inclui a recuperação das duas mães.
- Os 16 fundadores começam com 0 a 60 minutos de vida adulta. Sexo sorteado com 50% de chance por nascimento. Aos 20 min os filhos entram no grupo adulto. Vida adulta de 108 a 132 min e velhice de 25 a 35 min. O modelo combina adultos disponíveis sem simular parentesco, deslocamento, fidelidade ou tempo ocioso do jogador.
- Cada formação reserva uma vaga e alimentação até o parto. Comida para 80 representa capacidade de sustento, sem estoque, produtividade, emigração ou morte por fome. A cadência de obras é imposta. Não inclui custo de madeira, terrenos, equipes ou reformas.
- O cenário Godot atual usa a lógica anterior à alimentação, com um morador ao concluir cada casa, primeiro nascimento automático em 12 s e tentativas a cada 8–13 s enquanto houver espaço. Sem envelhecimento. A Alpha futura ainda precisa de balanceamento próprio.

**Leitura para discutir.** Dois postos em rodízio com pausa igual permitem aproximadamente um nascimento por minuto, sustentando perto de 170 pessoas com vida média de 170 min. A mediana atingiu 150 em 192 min. Quatro postos com a regra original chegaram a 300 apenas quando retiramos a restrição de moradia. No cenário de uma casa a cada 10 min, só 51 das 100 partidas chegaram a 100 pessoas. Testar o rodízio com pausa igual antes de alterar gestação ou infância. A meta provisória de 40 habitantes do Godot atual chegou em 21 min com construção regular. Ela não garante uma ilha de 3–5 h. Avaliar objetivos de abastecimento e expansão em partida real antes de ajustar a vitória.

## Diagnóstico do Jean antes da R8

Windows, AMD Radeon integrada, 1280 × 720, Compatibility, MSAA 4×, sem VSync. FPS perto e longe na opção 2.

| Moradores | Perto | Longe |
|---|---:|---:|
| 40 | 34,5 | 32,9 |
| 75 | 35,6 | 31,7 |
| 150 | 27,9 | 26,1 |
| 300 | 14,7 | 14,8 |

Com 300 perto houve 3 passos de física por quadro, 22,69 ms de física e 42,59 ms de GPU. Longe, 18,59 e 61,33 ms. Os tempos podem se sobrepor. Limpeza por trecho até 0,10 ms no pior caso das oito vistas. Repetir na mesma máquina para acompanhar a queda com 40 (antes 44,2 e 41,5 FPS) e o ganho com 300 (antes 9,3 e 11,9 FPS).

## Situação das rodadas até 28 dez

Saiu do “Onde paramos” do AGENTS.md em 29 dez, quando as regras de cada sistema foram pro [guia por sistema](guia-sistemas.md). É a situação daquele dia, da rodada mais nova pra mais antiga; não atualizar. “Na main com o ok do Jean” e “falta o Jean jogar” valem pra data. O que falta conferir hoje está na [bateria](testes/bateria-jogando.md).

- Lenha, replantio, pedra e Pedreira nível 2 (28 dez, pelo Claude, com o save revisado à parte; na main com o ok do Jean; revisado até ec84e85, falta o Jean jogar).
- Lume e Brasa fora da tela, marcos no Livro (29 dez, pelo Claude, sem revisão separada; na main com o ok do Jean; revisado até ec84e85, falta o Jean jogar).
- Automático pela necessidade e bandeira de prioridade (28 dez, pelo Claude, com o save revisado à parte; na main com o ok do Jean; revisado até ec84e85, falta o Jean jogar).
- Cópia melhorada, carregadores e barranco (28 dez, pelo Claude, com o save revisado à parte; na main com o ok do Jean; revisado até ec84e85, falta o Jean jogar).
- Consertos da partida de teste (28 dez, pelo Claude, sem revisão separada, save igual; na main com o ok do Jean; revisado até ec84e85, falta o Jean jogar).
- Aldeão que sumia de longe (28 dez, pelo Claude, só desenho, sem revisão separada, save igual; na main com o ok do Jean; revisado até ec84e85, falta o Jean conferir).
- Cursor e mão juntos (28 dez, pelo Claude, sem revisão separada, save igual; na main com o ok do Jean; revisado até ec84e85, falta o Jean conferir). Relato do Jean (foto): a mãozinha dourada aparecia junto com a mão em cima da árvore.
- Obra que sobe com o material que chegou (28 dez, pelo Claude, com o save e a conta do material revisados à parte; na main com o ok do Jean; revisado até ec84e85, falta o Jean jogar). Relato do Jean: construtores parados na frente da casa sem material.
- Creche (28 dez, pelo Claude, com o save revisado à parte; na main com o ok do Jean, aprovada pelo GPTÉCO em 28 dez até a cb0895c, sem 🔴).
- Armazém nível 2 e as casas no Livro (28 dez, pelo Claude, com o save revisado à parte; na main com o ok do Jean, aprovado pelo GPTÉCO; falta o Jean jogar).
- Gestos dos aldeões (28 dez, pelo Claude, na main com o ok do Jean; só desenho, sem revisão separada, save igual; aprovada pelo GPTÉCO, com dois 🟡 no backlog; falta o Jean jogar). Pedido do Jean: cada serviço com os gestos dele no lugar da palma, que ficou só na festa do nascimento.
- Pedreira (28 dez, pelo Claude, sobre o ramo de 26 dez; na main com o ok do Jean; aprovada pelo GPTÉCO; falta o Jean jogar).
- Felicidade, medo e os dois caminhos da casa (28 dez, pelo Claude, com o save revisado à parte; na main com o ok do Jean; aprovada pelo GPTÉCO até a 41a219e; falta o Jean jogar).
- Construções do GPTÉCO (28 dez, pelo Claude, sem revisão separada, save igual; na main com o ok do Jean; aprovada pelo GPTÉCO; falta o Jean jogar).
- Rodada da família (27 dez, pelo Claude, sem revisão separada; na main com o ok do Jean; revisada pelo GPTÉCO, com os dois achados corrigidos (falta ele conferir a correção); falta o Jean jogar).
- Rodada das árvores e da mão (27 dez, pelo Claude, com revisão separada; na main com o ok do Jean; aprovada pelo GPTÉCO; falta o Jean jogar).
- Rodada de limpeza (27 dez, pelo Claude, com revisão separada; na main com o ok do Jean; aprovada pelo GPTÉCO; falta o Jean jogar). saíram `mapa_de_partida`, `do_zero()`, a praça quadrada e as construções de fábrica.
- Partida nova com 1 pedreiro (27 dez, pelo Claude, sem revisão separada, save igual; na main a pedido do Jean; aprovada pelo GPTÉCO).
- Puxar estrada da praça (27 dez, pelo Claude, sem revisão separada, save igual; na main com o ok do Jean; aprovada pelo GPTÉCO; falta o Jean jogar). Relato do Jean: na praça nova não achou como puxar estrada. Só o último metro soltava, e pelo botão Estrada um clique mais pra dentro travava calado.
- Praça nova, rodada 5 de 5: o visual (27 dez, pelo Claude, na main com o ok do Jean; só desenho, save igual; aprovada pelo GPTÉCO; falta o Jean jogar).
- Praça nova, rodada 4 de 5: plantar a semente (27 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO; falta o Jean jogar).
- Estrada de terra e de ladrilho (27 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO; falta o Jean jogar).
- Praça nova, rodada 3 de 5: começar do zero (27 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO; falta o Jean jogar).
- Rua cortada pela caixa do prédio (27 dez, pelo Claude, sem revisão separada, save igual; aprovada pelo GPTÉCO; falta o Jean jogar). Relato do Jean (prints): aldeões na grama ao lado da rua.
- Equilíbrio da fé (27 dez, pelo Claude, sem revisão separada, formato do save igual; aprovada pelo GPTÉCO; falta o Jean jogar). Relato do Jean: 5 mil de fé em 40 min.
- Casas na curva (26 dez, pelo Claude, sem revisão separada, save igual; aprovada pelo GPTÉCO; falta o Jean jogar). Relato do Jean (print): na curva o espaçamento desligava e as casas ficavam quase coladas.
- Trava na bondade repetida (26 dez, pelo Claude, sem revisão separada, formato do save igual; aprovada pelo GPTÉCO; falta o Jean jogar). Relato do Jean: chover nos campos enchia a bondade · Quem joga firme no bem cai de 85 pra 72% na terceira ilha; o Jean manteve o santuário em 2%, e o ritmo do bem se revê quando entrarem mais missões e mecânicas (`metas_do_bem` na `alinhamento_test`).
- Praça nova, rodada 2 de 5 (26 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO; falta o Jean jogar).
- Pedreiro, ofícios automáticos e mais pedras (26 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 26 dez; falta o Jean jogar).
- Aldeões afundados na estrada (26 dez, pelo Claude, sem revisão separada, save igual; aprovada pelo GPTÉCO em 26 dez; falta o Jean jogar). Relato do Jean (print).
- Tutu de pé depois do sono (26 dez, pelo Claude, só visual, sem revisão separada; aprovada pelo GPTÉCO em 26 dez; falta o Jean jogar). Relato do Jean (prints): Tutu meio enterrado e de cabeça torta. Não era o chão nem a árvore: a pose em pé só escrevia `rotation.x` das pernas e `x`/`y` da cabeça, e o giro da pose de dormir ou cochilar ficava nos outros eixos (pernas viradas pra dentro do corpo).
- Praça nova, rodada 1 de 5 (26 dez, pelo Claude, com revisão separada, jogo e saves iguais; aprovada pelo GPTÉCO em 26 dez).
- Árvore solta na fundação (26 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO; falta o Jean jogar).
- Essência v1 e Casa de Ofícios (26 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO; falta o Jean jogar).
- Faixa vermelha da estrada em gramado (25 dez, pelo Claude, sem revisão separada, save igual; aprovada pelo GPTÉCO; falta o Jean jogar). Pedido do Jean (print). A causa é o chão aplainado das casas (`chao.gd`), que deixa barrancos de 1 ou 2 m de comprido.
- Avisos na árvore, celeiro de 500 e lenhador perto (25 dez, pelo Claude, com revisão separada da parte que mexe no save; aprovada pelo GPTÉCO; falta o Jean jogar).
- Árvore da Aurora (25 dez, pelo Claude, só visual, sem revisão separada; modelo aprovado pelo Jean e pelo GPTÉCO; ligação aprovada pelo GPTÉCO; falta o Jean jogar).
- Árvore do Eclipse (25 dez, pelo Claude, só visual, sem revisão separada; aprovada pelo GPTÉCO em 25 dez; falta o Jean jogar).
- Alinhamento: mar, trava e Tutu (25 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 25 dez; falta o Jean jogar).
- Árvore dos Desejos e templo construído (25 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 25 dez; falta o Jean jogar).
- Nascimento sem limite de casa (25 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 25 dez; falta o Jean jogar). (o amarelo e o laranja saíram em 25 dez, pedido do Jean: quem conta · `ADULTOS_POR_REPRODUTOR` virou 4.
- Colheita com a mão (25 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 25 dez; falta o Jean jogar).
- Recanto do Tutu (25 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 25 dez, menos a saída dos brinquedos, que falta ele revisar; falta o Jean jogar). (3 superfícies, materiais do poço; as lajes da frente saíram em 26 dez a pedido do Jean, com tufos na beira da terra, e `DEPOIS_DA_TERRA` mantém o resto do modelo no lugar).
- Trigo rebalanceado e três consertos de estrada (25 dez, pelo Claude, sem revisão separada, save igual; aprovada pelo GPTÉCO em 25 dez até a a5a66e6, com um 🟡 no backlog; falta o Jean jogar). (quatro vagas em 86 m²; eram três até a noite de 25 dez).
- Rodada 4F, parte 2 · modelos novos dos aldeões e barriga (25 dez, pelo Claude, só visual, sem revisão separada; aprovada pelo GPTÉCO em 25 dez; falta o Jean ver no jogo).
- Rodada 4F, parte 1 · velhice e refugiados (24 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 25 dez até a 370b9db; falta o Jean jogar).
- Rodada 4E · sono (24 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 24 dez até a 3f2f649; falta o Jean jogar).
- Rodada 4D · fome e avisos de comida (24 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 24 dez até a 23e3e28, sem achados; falta o Jean jogar).
- Rodada 4C · casais, gravidez, parentesco e criança secreta (24 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 24 dez até a 0d54420; falta o Jean jogar).
- Rodada 4B.1 · ofício, mural, chuva e alinhamento (23 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 24 dez até a 67ab62f; falta o Jean jogar). (saíram `menos` e o soltar no mural).
- Rodada 4B · idade, sexo e moradia (23 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO; falta o Jean jogar). O nascimento e o casal provisórios saíram na 4C.
- Mural da vila e auras só quando precisa (23 dez, pelo Claude; aprovada pelo GPTÉCO; falta o Jean ver no jogo).
- Rodada 4A · ofícios (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar).
- Construir em cima de gente (23 dez, pelo Claude, aprovada pelo GPTÉCO, falta o Jean jogar).
- Campo recusado no canto entre dois campos (23 dez, pelo Claude; aprovado pelo GPTÉCO, falta o Jean jogar).
- Estrada recusada ao lado de casa girada (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar).
- Fase 3 aprovada pelo GPTÉCO em 23 dez (até 32cc1d9); falta o Jean jogar.
- Rodada 3E (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar). Fecha a Fase 3.
- Rodada 3D (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar).
- Varredura (23 dez, pelo Claude). os lotes na grade de caminhos são retângulos alinhados ao mundo, então casas giradas fecham pedaços de chão sem saída. `rotinas.refazer_bolsoes` marca.
- Rodada 3C.1 (22 dez, pelo Claude; aprovada pelo GPTÉCO, 🟡 da dica corrigido, falta o Jean jogar).
- Rodada 3C (22 dez, pelo Claude; revisada pelo GPTÉCO, 🔴 da mira corrigido, falta o Jean jogar).
- Rodada 3B (22 dez, pelo Claude; revisada pelo GPTÉCO, aprovada).
- Rodada 3A (22 dez, pelo Claude; revisada pelo GPTÉCO, aprovada).
- Decisões de economia (22 dez, Jean e GPTÉCO).
- Rodada F (22 dez, pelo Claude; falta o GPT revisar).
- Rodada E (22 dez, pelo Claude; falta o GPT revisar).
- Rodada D (22 dez, pelo Claude; falta o GPT revisar).
- Item 29 · mão parada sobre menu (Rodada C).
- Item 20 · dedo no ponto (Rodada C).
- Item 2 · mão por cima (Rodada C).
- Item 27 · impacto de pedra (Rodada C).
- Item 8 · nada dentro de prédio pronto (Rodada C).
- Item 19 · parede invisível (Rodada C).
- Correções das revisões do GPT (22 dez).
- Passeio perto e longe (item 32a).
- Mapa inicial novo (item 1).
- Escala B (item 11). Save versão 3; saves 1 e 2 não abrem e a tela inicial avisa. Praça e estradas a 70% vieram com o mapa inicial novo. Mato e flores no tamanho antigo até o Jean jogar.
- Revisão da main até 03c62ba (19–20 dez).

### Estado da Alpha em 19 a 23 dez

- **Fase 3 aprovada pelo GPTÉCO em 23 dez (até 32cc1d9); falta o Jean jogar** · O desenho da Fase 4 foi aprovado em 23 dez: [decisões](planejamento.md#decisões-da-fase-4-23-dez) e [rodadas](ideias/22-plano-fase4.md). Todas as rodadas, da 4A à 4F, estão na main; faltam o GPTÉCO revisar a parte 2 da 4F, o Jean jogar e o FPS no PC dele.
- **2.2.3** · Revisão aprovada até a83755f. Estradas usam cargas de até quatro madeiras. O cancelamento atualiza apenas a área da obra e devolve pilhas de até 16 (desde a 2.8, só pelo martelo). O recolhimento noturno inclui a saída pela porta. `godot/suprimentos.gd` escolhe a fonte por rota e acompanha uma reserva por viagem. Saves anteriores já pagaram os prédios. Em `godot/armazens.gd`, cada prédio guarda seus saldos e as vagas de entrega. O estoque legado corresponde ao armazém inicial. Para o total da cidade, usar `armazens.total(tipo)`. Jean revisa as etapas que mexem em aldeões, física ou save. [Ordem da Alpha](planejamento.md#ordem-geral) · 2.2 → 2.8 demolição → Fase 3 essencial → Fase 4 → 2.3 a 2.7 → balanceamento. Otimização depois da Alpha.
- **Otimização de render** · Lotes de aldeões distantes e cenário integrados à simulação e aos nascimentos do Claude. Rodar também a suíte `render`. Revisão do Claude e medições nos dois PCs concluídas. Jean encerrou a otimização até depois da Alpha. Ver [resultados](backlog.md#render-das-cidades-grandes--20-dez).
- **Revisão da main até 03c62ba (19–20 dez)** · Menu, moradia, estradas, árvores, captura no ar, rotas e teste exportável revisados. Corrigidas a guia ao prolongar a rua e a preferência pelo centro nos passeios. Ver [histórico](historico.md#revisão-de-19-e-20-dez) e [checklist](backlog.md#checklist-das-17h). Para comparar os dois PCs, usar os relatórios do executável de diagnóstico.
- Jean aprovou a fluidez em jogo. Integrada na main, em Compatibility. Próximas verificações na [checklist](backlog.md#checklist-das-17h).
- Jean aprovou o fogo e a física das pedras. Na revisão seguinte, o primeiro clique mantém árvore, pedra ou aldeão na mão até o segundo gesto. Esc solta ou cancela sem pausar. Com a mão vazia, Esc abre a pausa. Conferir [a rodada no Windows](backlog.md#checklist-das-17h), inclusive o diagnóstico de desempenho (opção 2). A 2.2 aguarda o OK do Jean. Dano estrutural por pedra e corrida em quatro patas ficam para depois.
- **Godot 4.8 · Alpha 0.1 em planejamento.** Fase 1 aprovada. A 2.1 está implementada. As fichas em `godot/catalogo.gd` usam chaves de tipo e ordem das casas compatíveis com os saves v1. O save local `user://avora.save` é independente da web.
- Godot AI e fluidez concluídos. Manter Compatibility até reavaliar Forward+ após a Alpha. Renovação visual com Higgsfield no futuro. **Nenhuma funcionalidade nova começa sem aprovação do Jean.** Ver [prioridades no backlog](backlog.md#prioridades) e as decisões de [renderização](planejamento.md#renderização), [direção visual](planejamento.md#direção-visual) e [desempenho](planejamento.md#desempenho).
- [Simulação independente](planejamento.md#famílias-e-autonomia) concluída. Rodar com `node ferramentas/familias.js` e verificar com `node --test tests/familias.test.cjs tests/populacao.test.cjs`. Atalho de desempenho pronto. Repetir a medição com o novo cabeçalho no notebook. Na progressão planejada, 40 moradores é um marco. A tela de vitória atual ainda existe até definirmos os objetivos da ilha. **Checklist respondida pelo Jean em 18 dez:** as correções e mecânicas aprovadas estão em [correções da checklist](backlog.md#correções-da-checklist-de-18-dez) e já foram autorizadas. B1 a B3 implementadas no Godot 4.8, com revisão do Claude e ajustes em B1.1, B2 e B3. B4, B5 e B6 implementadas. B5 e M1 aprovadas na revisão.
- **Feito pelo Claude em 19 dez (revisado pelo GPT):** B5.1 aldeão pegando fogo e a chuva apagando; M2 mato some sob o molde da estrada; M3 chacoalhar a mão cancela; M4 árvore fica na mão; M5 pedra fica na mão (Alt+Tab agora preserva a pegada); M6 chama na mão e rastro do fogo; M7 chuva brota flores e mato (com limite e espaçamento); U1 tema único (`godot/ui/tema.tres`, gerado por `ui/gerar_tema.gd`); M8 menu de pausa no Esc com 3 espaços de save, opções em `user://opcoes.cfg` (`godot/opcoes.gd`), textos em `godot/ui/textos.csv` com `tr()`, pausa do Godot e confirmação ao salvar por cima; U2 HUD reorganizado pelo guia (cidade à esquerda, deus ao centro, ações do deus embaixo à direita, botão Menu); T1 estrutura de cidade (`godot/cidade.gd` e `godot/deus.gd`; os módulos antigos leem e gravam nelas por propriedades; save versão 2 com `deus` e `cidades`, e a versão 1 é convertida ao ler). B1 a B6, B1.1, B5.1, M1 a M8, U1, U2 e T1 estão implementadas e aprovadas na revisão do Claude. Segunda revisão do GPT concluída sobre 78b03c3 a 46e4c94. Corrigidos o carregamento de save indisponível, a cobrança do Fogo ao cancelar e a contagem de flores ao retomar a chuva. Cada item tem teste em `godot/tests/avora_test.gd`, entrada no [histórico](historico.md) e o que só dá pra ver jogando na [checklist das 17h](backlog.md#checklist-das-17h). A ordem geral e as regras da Essência estão em [progressão e economia](planejamento.md#progressão-e-economia). Conferências pendentes na checklist das 17h.
- Nova partida com 16 aldeões, 4 madeiras, 2 pedras e 20 de fé. Mão articulada, aldeões animados, coleta e entregas, equipes de obra, Tutu, milagres, alinhamento, áudio, crescimento até Cidade, abertura e HUD revisados.

## Pacote de ano novo (1 jan)

Na main em 1 jan, a partir de 4403c6c, com o ritmo e a coleta única do Tutu, o alinhamento pela população e o turno da noite ([números](planejamento.md#tutu-ritmo-de-trabalho-1-jan)). Código do GPTÉCO, revisado pelo Claude. O ramo de correções reúne o testador de FPS, a retomada do save, lenha e cama de visita, saída do templo e margem da copa. Se a rota da visita falhar, tenta a casa própria e até três alternativas. A leitura recusa câmera inválida. Os testes do mural e do ponteiro usam as superfícies reais e a mão sem realce ao segurar carga. O ramo visual reúne oito construções e a moita. [Fotos](testes/visual-ano-novo).

## Creche só com cuidador (1 jan)

A creche reserva uma pessoa por prédio com matrícula antes do automático. De dia, só recebe as crianças e encurta a espera da mãe quando o cuidador chega. À noite basta o vínculo. Se perder o cuidador, todos voltam pelo portão com vagas e descontos já concedidos preservados. A preferência por um idoso novo espera a saída do adulto à noite. A trava por retirada manual dura até virar o dia e sobrevive ao save. O mural e a Casa de Ofícios mostram Cuidador só para consulta.

Comparação com `3ef0332` no Godot 4.8, usando o mesmo cenário de `tests/vila_sim.gd` dos dois lados. Uma creche e uma Casa de Ofícios prontas, perfil neutro, um dia, médias das sementes 17, 42 e 93. Parâmetros `CUIDADOR=1 MINUTOS=20 ESTOQUE=100 ATE_O_FIM=1 PERFIL=neutro`, variando `SEMENTE` e `GENTE`.

| Moradores iniciais | Nascimentos antes → depois | Reformas confortáveis concluídas | Comida final |
|---|---|---|---|
| 16 | 4 → 4 | 4 → 4 | 587 → 591 |
| 40 | 8 → 8 | 9 → 9 | 562,7 → 577 |
| 100 | 22 → 22 | 22 → 22 | 505,3 → 509,7 |

Todas as reformas pedidas terminaram nos dois cenários. As três médias de comida subiram, mas houve variação nos dois sentidos por semente. A medição não avalia o longo prazo. Casos de entrada, perda, substituição e reabertura em `creche_test`. Conferência visual pendente em CRE-02, 03, 12 e 13.

### Ajuste do descanso com creche

Jean pediu um intervalo um pouco menor e fechou em 30% do descanso restante entre filhos (eram 20%, passou por 25% no mesmo dia). O primeiro descanso de 3 min passa de 2min24s para 2min06s. Formação, gravidez e infância seguem iguais.

Mesmo cenário acima com 100 moradores, uma creche e sementes 17, 42 e 93. Em um dia, cada partida teve 22 nascimentos e 22 reformas concluídas com 20% e com 25%. Os 30% não foram simulados, a pedido dele. Comida final média de 509,7 para 525. Essa amostra não mede o efeito acumulado de várias creches.
