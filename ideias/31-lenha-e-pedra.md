# Por que quase não preciso de lenhador nem de mineiro?

Pedido do Jean em 28 dez, jogando: "eu quase não to precisando de pedreiro e lenhador". O sentido é **uma leve importância a mais**: sentir falta de um quando não tem nenhum, sem pôr meia vila no ofício nem travar o começo. No mesmo dia ele ficou sem pedra melhorando as casas. **É só simulação: nada disso está no jogo nem aprovado.** O código fica no ramo `sim/lenha`.

## O que eu usaria

| Assunto | Número | Por quê |
|---|---|---|
| Lenha | 2 madeiras por casa com gente, ao anoitecer, a partir da segunda noite | Com 1 quase ninguém nota; com 3 a vila grande depende demais |
| Reserva pra obra | 12, além do que já está reservado | Nenhuma obra parou por causa da lenha com 1 lenhador ou mais |
| Noite sem lenha | Somem só **65%** do cansaço (não 85%) | Perder 15% não muda nada; perder metade leva à exaustão na terceira noite |
| Tutu | Descansa 260 s entre uma árvore e outra (hoje 150): uns 25% menos madeira | É ele quem esconde a falta do lenhador |
| Replantio | O lenhador planta outra igual onde derrubou | Não muda nada até 160 moradores e salva a mata perto dos 300 |
| Pedra | Confortável fica em 6; creche 6, templo 18, Casa de Ofícios 12 | Mesma vitória de hoje |
| Pedra sem mineiro | Os livres buscam uma por vez, a cada 90 s, como já é na árvore | Hoje, sem mineiro, a vila junta **mais** pedra do que com ele |
| Pedreira nível 2 | 8 vagas, por 30 madeiras, 12 pedras e 15 de Essência | Dá serviço pra quem sobra e quase dobra a pedra |

## Lenha

Jogador automático, 120 min, 2 ou 3 sementes (17, 42, 7), consumo 2 com replantio e a pedra nova, na 4cc8739. São 5 noites com lenha, com a vila indo até uns 117 moradores. Uma partida foi até 160 min.

| Caso | Noites com casa fria | Casas frias | Madeira por dia: lenhador, Tutu, livres e outros, mão |
|---|---:|---:|---|
| Nenhum lenhador, Tutu de hoje | 2 de 5 | 34% | 0, 54, 27, 0 |
| Nenhum, Tutu com 25% menos | 4,5 de 5 | 78% | 0, 39, 29, 0 |
| Nenhum, Tutu sem madeira | 5 de 5 | 100% | 0, 0, 34, 0 |
| Nenhum, e o jogador leva até uma árvore a cada 2 min | 0 | 0% | 0, 51, 24, 62 |
| 1 lenhador, Tutu de hoje | 0 | 0% | 28, 58, 22, 0 |
| 1 lenhador, Tutu com 25% menos | 1 de 5 | 3% | 31, 34, 28, 0 |
| **2 lenhadores, Tutu de hoje** (o caso pedido) | 0 | 0% | 55, 49, 20, 0 |
| 2 lenhadores, Tutu com 25% menos | 0 | 0% | 58, 37, 19, 0 |
| 2 lenhadores, Tutu sem madeira | 2 de 5 | 45% | 58, 0, 19, 0 |
| 4 lenhadores, Tutu de hoje | 0 | 0% | 82, 36, 14, 0 |

- **Consumo 1:** sem lenhador, 3% das casas frias. **Consumo 3:** 50%, e com 1 lenhador, 7%.
- **O Tutu** traz de 34 madeiras por dia (armazém quase sempre cheio) a 58 (com espaço). Os 52 do GPTÉCO estavam no meio.
- **Vila parada sem lenhador:** tirando todos aos 60 min, com 47 moradores, 12 casas e o Tutu, o consumo 2 passou 6 e 7 noites sem nenhuma casa fria (2 sementes). O consumo 3 também não falhou (6 noites). Uma vila pequena e parada aguenta sem fim; quem sente falta é a que cresce. A vila encolheu até 26 a 36 moradores nesse teste, sem reprodutor.
- **A vitória não muda:** 53,2 min com e sem lenha e pedra nova, nas mesmas 3 sementes, já com os construtores novos. Só há uma ou duas noites com lenha antes dela. A média de 46 virou 53 por causa dos casais do jogador automático ([histórico](../historico.md#obra-com-o-material-que-chegou-28-dez)), igual nos dois lados.
- **Lenhador ocupado:** 53 a 55% do dia com 1 ou 2; 47% com 4.

### Por que 85% de descanso não serve

Um dia acordado soma 900 s de cansaço, e dormindo em casa somem 10 por segundo. "Cansado" começa em 1.200 e "exausto" em 1.650, quando a pessoa larga o serviço.

| Some na noite fria | Cansaço ao anoitecer depois de 1, 2 e 3 noites frias | Medido no pior caso (nenhum lenhador, Tutu com 25% menos, 4 noites frias de 5) |
|---|---|---|
| 85% | 1.035, 1.055, 1.058 | Ninguém cansado, nem com todas as casas frias por 5 noites |
| **65%** | 1.215, 1.325, 1.364, e para em 1.385 | 2% do tempo cansado |
| 50% | 1.350, 1.575, 1.687 | 6% do tempo cansado, e a terceira noite já passa da exaustão |

Com 65% o fim do dia fica até 6% mais lento e nunca chega na exaustão, então a falta de lenha não puxa mais falta de lenha. É a leve importância. A vitória não mudou em nenhum.

## Mata

| Vila (consumo 2) | Árvores adultas no começo | No fim, com replantio | Sem replantio |
|---|---:|---:|---:|
| Do zero, 2 lenhadores, aos 90 e 120 min | 60 | 73 a 76 | não medido |
| 160 crescendo até 300, 4 lenhadores, 70 min | 56 | 64 | 73 |
| 300 crescendo até 480, 8 lenhadores, 50 min | 40 | 30 | 17 |
| A mesma, 20 lenhadores | 40 | 26 | **1** |

- Na de 160, com 4 lenhadores e sem replantio, 57 de 69 casas ficaram frias na terceira noite: naquela partida o Tutu parou de ajudar aos 10 min. Com replantio, e o Tutu ajudando, nenhuma. Sem o Tutu, 4 são poucos pra quase 300.
- Com 8 lenhadores a vila de 300 a 480 passou frio (67 de 109 casas na segunda noite); com 20, nenhuma. Uns 4 a 6% da vila.
- Até 300 a mata aguenta com ou sem replantio. Acima disso, só com ele. As mudas do lenhador ninguém corta antes de crescer.
- Uma semente por linha. A vila grande constrói muito, então isso é mais puxado que uma vila parada.

## Pedra e Pedreira

O nome do ofício no jogo passou a ser mineiro. Sete dias de jogo (140 min), sem pedra solta na ilha.

| Vila e caso | Pedra por dia | Casas melhoradas | Mineiro ocupado |
|---|---:|---|---:|
| **Save do Jean, 20h44** (212 moradores, 9 mineiros), hoje | 15 | 8 de 21 em 7 dias | 49% |
| 8 vagas | 25 | 18 de 21 em 7 dias | 76% |
| 8 vagas, 16 mineiros | 27 | 21 em 6,6 dias | 54% |
| 8 vagas e 2 blocos por viagem | 31 | 21 em 5,6 dias | 78% |
| 4 vagas, 80 s por bloco e 2 blocos por viagem | 26 | 20 de 21 em 7 dias | 48% |
| **Save do Jean, 20h10** (135 moradores, 10 mineiros), hoje | 16 | 14 em 6,5 dias | 47% |
| 8 vagas | 30 | 14 em 3,7 dias | 77% |
| 1, 2 e 4 mineiros, Pedreira de hoje | 4, 7 e 13 | 2, 4 e 11 de 14 em 7 dias | 82 a 85% |
| **Montada com 160**, 25 casas: 1, 2 e 4 mineiros | 3, 8 e 14 | 9, 14 e 22 em 7 dias | 78 a 82% |
| Montada com 160, 8 vagas e 8 mineiros | 33 | 25 em 3,6 dias | 76% |

- **As "20 por dia com quatro" são 13 a 16 na prática:** cada bloco é uma viagem, e o mineiro anda metade do dia. É lento demais pra fase de melhorias. Oito vagas dão 25 a 33, longe das 70 que o Jean achou demais em 26 dez.
- **8 vagas com só 4 mineiros não muda nada.** O ganho é pôr pra trabalhar quem hoje fica sem vaga. Mais que uns 9 mineiros quase não rende a mais.
- **Custo:** a 10 a 14 pedras a mais por dia, as 12 voltam em um dia. Mais pedra que isso trava justamente quem está sem.
- **Confortável a 10 pedras** (só referência): no save das 20h10, com 4 mineiros, a 10 pedras foram 13 casas em 15 dias; a 6, foram 14 em 8 dias (4cc8739, sem repor reprodutor).
- **Sem mineiro nenhum** (do zero, 70 min, 2 sementes): hoje livres e outros trazem 67 pedras por dia, contra uns 35 a 40 da vila com 1 mineiro, e sobram 98 guardadas. Com a regra de uma por vez, 23 por dia, 4 guardadas e 4,4 min de obra esperando pedra. A vitória é a mesma.

### A vila do Jean (save das 20h44)

- 212 moradores, 50 casas: 22 confortáveis, 7 populares e 21 iniciais pra melhorar (126 pedras).
- 3 pedras guardadas, **nenhuma pedra solta na ilha**. As obras abertas pedem 37, e as ruas de ladrilho mais 44: as ruas disputam com as casas.
- 9 mineiros pra 4 vagas, com o automático em 5%.
- 154 madeiras e 17 lenhadores, ocupados 7% do dia: o armazém enche e eles param. Com a lenha, 29% e de 22 pra 100 madeiras por dia.
- Hoje a madeira vem quase toda deles (22 por dia; o Tutu traz 5). Sem nenhum lenhador e com a lenha, o Tutu e os livres seguraram 3 noites sem frio, com o estoque caindo de 154 pra 100.

## CPU

Na vila do Jean, na nuvem: acender as 50 casas leva 0,8 ms uma vez por noite (pior 2,2); plantar, 0,6 ms (pior 2,3); fora disso, 0,3 microssegundo por passo. FPS não medido.

## Incerto

- Quase tudo de vila grande tem uma semente só. O jogador automático não gasta tempo nem erra; o Jean com a mão muda a conta.
- A regra "mineiro e agricultor sem serviço carregam material" (na main depois da 4b04ac0) não entrou nas medidas.
- "Tutu com 30% menos" deu 25% medido. A madeira que ele traz depende da vaga no armazém.
- A Pedreira nível 2 foi simulada com dois mineiros em cada posto do desenho de hoje. O desenho novo é do GPTÉCO.
- Ligado de noite, o consumo não tem aviso nem número na tela: precisa entrar junto.

## Outros jogos (28 dez)

- **Banished:** casas queimam lenha no inverno, e cortar tudo seca a mata perto da vila. Nos fóruns sugerem um guarda-florestal por 100 pessoas só pra lenha e mais dois pra obra. A queixa é o começo lento. [Discussão](https://steamcommunity.com/app/242920/discussions/0/540734423706583088/)
- **Farthest Frontier:** jogadores pedem que quem corta também plante, e reclamam de madeira no fim de jogo, com mais de 800 moradores. [Discussão](https://steamcommunity.com/app/1044720/discussions/0/3463850618810960797/)

Li só o resumo dessas duas páginas. O replantio pelo próprio lenhador resolve os dois sem criar ofício novo.

## Repetir

`tests/lenha_sim.gd` (do zero), `lenha_cidade_sim.gd` (160 e 300) e `vila_sim.gd` (save ou vila montada); as variáveis estão no alto de `lenha_medidas.gd` e de `vila_sim.gd`. Commits: do zero, 4cc8739; vitória com e sem, 160 e 300, noite sem lenha pela metade e Pedreira, 4b04ac0.
