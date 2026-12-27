# 25 · Nova praça: a vila nasce onde a árvore é plantada

**Aprovada em 26 dez**, com as cinco rodadas nesta ordem. Regras fechadas no [planejamento](../planejamento.md#praça-nova-e-começo-do-zero-26-dez); aqui ficam o estudo e as medidas. Proposta trazida pelo Jean, com duas artes do GPTÉCO (vista de cima e perspectiva), analisada sobre a 7078301. **As cinco rodadas prontas.**

## Decidido pelo Jean (26 dez)

1. **Saves antigos** ficam com a praça de hoje. Só partida nova usa a nova.
2. **A base de pedra da árvore sai.** O resto do modelo fica igual.
3. **A semente só pode ser plantada numa região pequena e fixa**, em toda ilha.
4. **Nada nasce pronto:** nem casas, nem armazém, nem celeiro. O jogador constrói tudo.
5. **Pilhas grátis de madeira, pedra e comida**, em boa quantidade, aparecem junto com a árvore, em toda ilha.
6. **Até plantar, o mundo espera:** moradores sentados no chão, o dia não escurece, ninguém sente fome e nada anda.

## Propostas do Claude, aprovadas com ajustes (26 dez)

| O quê | Decidido | Por quê |
|---|---|---|
| Região | Círculo de 40 m, testado antes em cada ilha. **Ajuste:** prévia visual da praça antes de plantar, e terreno pra vila crescer em qualquer ponto permitido | A praça de 18 m cabe com folga e a árvore anda até 11 m pra cada lado do meio |
| Kit | 60 madeiras, 16 pedras, 100 de comida. **Ajuste:** as pilhas ficam até serem gastas, e o jogador escolhe em quê | Paga o começo inteiro ([conta](#4-começar-do-zero)) |
| Sem celeiro | Os moradores comem da pilha no chão, e ela conta pra gravidez, fome e desejos. **Ajuste:** o agricultor produz pilha no chão | Senão passam fome com comida do lado |
| Sem armazém | Construtor pega direto das pilhas, como hoje. **Ajuste:** o lenhador produz pilha no chão | Gastar a madeira toda antes do armazém não pode travar a partida |
| Árvore | Um dia de carência antes do primeiro pedido | Todo mundo começa sem casa, e ela pediria casa em 15 s |
| Ofícios | **Ajuste:** 11 com profissão e 5 livres, como hoje. Na ilha tutorial, todos livres | Ensinar os ofícios |
| Primeira noite | **Ajuste:** cansaço normal | Dormir na praça já é uma consequência leve |
| Poço e mural | De graça, postos pelo jogador | São básicos e o mural é a porta dos ofícios |

## Conclusão

**Dá pra fazer, em cinco rodadas, e as decisões do Jean simplificam o lugar.** Com região fixa, some o risco de nascer num canto ruim, e cada ilha é testada uma vez. O que pesa agora:

1. **O formato quadrado.** Uns 10 trechos fazem conta de retângulo e precisam aprender o círculo.
2. **Começar sem armazém nem celeiro.** O código conta com os dois existindo desde o primeiro segundo, em uns 10 arquivos.
3. **O ritmo do começo.** Hoje a partida abre com 21 camas e 60 de comida; vai abrir com 16 pessoas na rua. Os tempos até 25 e 40 moradores precisam ser medidos de novo.

## Medidas (Godot 4.8 sem tela, 26 dez)

| O quê | Hoje | Círculo de 17 m | Círculo de 18 m |
|---|---:|---:|---:|
| Área da praça | 441 m² | 227 m² | 254 m² |
| Área livre com a base de 12 m | 214 m² | 114 m² | 141 m² |
| Área livre sem a base (raízes com raio de 4 m) | | 177 m² | 204 m² |
| Lugares pra quem não tem casa, com a base | 30 | 31 | 58 |
| Lugares sem a base | | 73 | 78 |

A área livre de hoje é a medida na grade. As do círculo são conta de geometria, com a árvore no meio e o poço e o mural fora.

**Vila grande:** num dia inteiro, com a praça de hoje e casa construída pra todos:

| Moradores | Média em cima da praça | Pico (de noite) | Pico de gente andando |
|---:|---:|---:|---:|
| 160 | 16 | 40 | 17 |
| 300 | 22 | 52 | 29 |

Cabe, porque quem passa dos lugares já senta na grama em volta (`lugar_em_volta_da_praca`). **Recomendo 18 m e sem a base.** A copa tem 14 m: de cima ela cobre uns 60% da praça de 18 m e 70% da de 17 m.

**Região de 40 m:** testei a ilha a cada 4 m, com a praça de 18 m, desnível de até 1,5 m, metade do chão em 40 m boa pra construir, 8 árvores em 45 m e 2 pedras em 60 m. **O centro da vila de hoje passa em todos os pontos**, então a região da ilha 1 pode ser ali mesmo, com as árvores e pedras que já existem. Em outros cantos costuma faltar pedra: são só 6 na ilha, quase todas a oeste.

## 1. O que depende da praça de hoje

*Levantamento de antes da rodada 1. As duas listas de forma e a maior parte dos lugares fixos já passam por `praca.gd`; o que sobrou está na [rodada 1](#rodada-1-pronta-26-dez).*

**Só muda de endereço** (já usa `CENTRO`, giro de 0,55 rad ou `centro_da_praca()`): passeio e arredores, rede de caminhos, refugiados (`velhice.beira_da_vila`), Tutu desocupando lote, Recanto, árvore, sono e fome.

`CENTRO` é uma `const` lida em 11 arquivos, alguns antes de a construção existir. Vira dado da **cidade** (`cidade.gd`), que é onde a T1 manda guardar o que cada vila tem. Isso já serve pras cidades vizinhas da Fase 9.

**Faz conta de quadrado e precisa do círculo:**

| Onde | O quê |
|---|---|
| `construcao.gd` | `na_praca`, porta virada pra praça (`frente_para_rua`), ímã da estrada, aviso de estrada colada, `encostar_na_praca`, `beira_da_praca`, corte do calçamento |
| `rotinas.gd` | sorteio do passeio, assentos, anéis em volta, células da praça |
| `partida.gd`, `avora.gd` | câmera e figurantes do menu, pintura do chão |

**Presos no lugar antigo sem usar a palavra praça:**

- `tutu.gd:499`: o passeio do Tutu gira em volta de (6, 24) escrito à mão.
- `avora.gd:316`: a vista da tecla 1 olha pra (5, 22), numa altura fixa.
- `avora.gd:497`: os três primeiros aldeões nascem em pontos fixos.
- `rotinas.gd:816`: os assentos leem `vias[0]`, a rua de pedra. **Sem rua inicial, isso quebra.**
- O centro da praça e o mural pegam a altura do depósito, que não vai mais existir no começo.
- `construcao.gd:1961` e `2267`: o ladrilho das ruas sai da malha da rua de pedra. Ela tem que continuar carregada, mesmo escondida.
- A malha da ilha tem terra pintada embaixo da praça antiga. `repintar_chao_de_terra` já apaga as ruas; passa a apagar a praça também.
- `desempenho.gd` e `desempenho_cpu.gd` espalham gente em volta de (5, 22).

**Não muda:** limites de caminho e câmera (150 m pra cada lado cobrem 98% da terra), grama (`proibir_piso` lê os triângulos do piso, redondo ou não).

**Árvore:** `desejos.lote()` é um quadrado de 12 × 12 m, fechado pra todo mundo. No meio de um círculo de 17 m, os cantos dele encostam na borda e cortam a praça em quatro. Precisa de lote redondo, como o Recanto já faz (`recanto.tampa`). Segue sem poder demolir.

**Testes:** umas 24 das 39 suítes usam coordenada da praça. Continuam valendo pros mapas antigos; o mapa novo ganha as dele.

## 2. Plantar dentro da região

- **A região aparece no chão**, com um contorno suave, e a câmera já começa nela. A semente está na mão.
- **O molde fica verde na região toda.** Como ela é testada antes, vermelho só aparece fora dela. É o que evita a dúvida de "será que escolhi errado?".
- Árvore ou pedra no caminho vai pra grama ao lado, como `realocar_fontes` já faz.
- **O teste de cada ilha é automático:** uma suíte planta em vários pontos da região e confere desnível, saída a pé, material perto e espaço pra crescer. Ilha nova só entra se passar.
- **A borda aplainada precisa ser mais larga.** `chao.aplainar` suaviza em uns 2 m. Num desnível de 1,5 m isso vira uma rampa de uns 28°, e estrada só sobe 25°. Com 6 m de borda, fica em uns 11°.

**O mundo parado:** a velocidade zero já existe (`definir_ritmo(0)`) e segura dia, fome, idade e rotinas com a mão e a câmera livres. Falta:

- a pose sentada dos moradores e do Tutu em volta da região;
- impedir os botões de velocidade, os milagres e a barra de construir até plantar, com a mão só segurando a semente;
- o save antes de plantar: não gravar nada e recomeçar dali, já que não há o que perder.

## 3. Estradas em 360°

**Já serve:** puxar estrada da borda, o ímã, a ponta que entra 0,5 m na praça e o ladrilho pela coordenada do mundo, que não depende de direção.

**Muda:** borda vira distância ao centro, uma conta mais simples que a de hoje. `beira_da_praca` devolve a tangente no ponto. O corte do calçamento usa um polígono de 48 lados.

**Emenda natural:** o piso é uma malha de contorno irregular, com pedras soltas por cima da borda, e a estrada entra por baixo. Só que a pedra rosada da arte não é o ladrilho das ruas de hoje. Pra emenda sumir, as estradas da partida nova usam a mesma pedra.

## 4. Começar do zero

Na ilha 1: 16 moradores, o Tutu, a semente e nada construído. Continua sem campos.

**O kit proposto paga este começo, sem cortar uma árvore:**

| Construção | Madeira | Pedra |
|---|---:|---:|
| 6 casas (18 camas pra 16 pessoas) | 36 | 0 |
| Armazém | 10 | 4 |
| Celeiro | 12 | 4 |
| 1 campo | 2 | 0 |
| **Total** | **60** | **8** |

Sobram 8 pedras. A comida, 100, dura uns 25 min pra 16 pessoas (4 por minuto). Um campo novo leva uns 10 min pra dar a primeira safra, e o primeiro da partida já nasce verde.

O serviço dessas obras soma uns 520 s de martelo, fora carregar. A primeira noite cai aos 13 min, então é provável que parte da vila durma na praça na primeira noite. **É conta, não medi.** Na praça nova cabem 78 sentados.

**No código:**

- **Já serve:** construtor buscar material em pilha solta (`suprimentos.fonte` olha armazéns e pilhas) e a mão levar pilha até a obra.
- **Pilhas:** a de madeira e a de pedra guardam 16, a de trigo 35. O kit vira 4 de madeira, 1 de pedra e 3 de comida.
- **Precisa mudar, armazém:** `armazens.inicial` e `$Deposito` são usados em avora, construcao, rotinas, oficios, madeira, mao, demolicao, celeiros, paisagem e arquivo. O estoque da cidade (4 madeiras e 2 pedras) mora dentro dele: passa a morar no primeiro armazém que o jogador erguer, e começa em zero.
- **Precisa mudar, corte sem armazém:** hoje ninguém corta árvore nem busca pedra sem vaga pra guardar (`espaco_madeira`). Sem armazém, o lenhador passa a deixar pilha no chão, e o agricultor também, sem celeiro (decidido).
- **Precisa mudar, comida:** `celeiros.total` e `gastar` só enxergam celeiro. Passam a contar também as pilhas do kit, com o celeiro na frente. Quando ele ficar pronto, os livres levam a pilha pra dentro.
- **Que trigo no chão vira comida? Decidido em 26 dez** (revisão da rodada 1, trazida pelo Jean): as pilhas do kit sempre e, sem celeiro, as do agricultor. **Com o celeiro pronto, só a comida do kit vale direto no chão**; trigo produzido precisa ser entregue. **A pilha do kit fica identificada no save**, pra ninguém transformar colheita em comida de chão. Caso a testar: a pilha que o agricultor deixou antes do celeiro para de valer no chão quando ele fica pronto, e alguém tem de levá-la pra dentro.
- **Árvore dos Desejos:** o pedido de casa nasce com 15 s de vontade. Com a carência de um dia, ela espera. O tempo ignorado também só conta depois.
- **Essência:** os marcos de primeiro prédio e de cinco casas saem logo no começo, umas 15 dos 100 pontos. Conferir se a Casa de Ofícios não chega cedo demais (hoje, uns 24 min).
- **Ofícios:** começa como hoje, 11 com profissão (3 deles construtores) e 5 livres, que ajudam em obra sem construtor a 40%. Na ilha tutorial, todos livres.
- **Poço e mural:** aba Vila, custo zero, uma de cada por cidade, fora do Livro da Criação e sem pagar marco de Essência. Até serem postos, o código tem que aceitar que não existam (o poço é procurado pelo nome em cinco arquivos).

## 5. Saves antigos e as duas praças

O save já grava `mapa`. Partida nova passa a ser o mapa 4 e leva o centro, o giro e o raio da praça; os mapas 1, 2 e 3 abrem como hoje.

**Custo de manter as duas: baixo**, desde que toda pergunta sobre a praça passe por um arquivo só (`praca.gd`), com duas formas: quadrada e redonda. O código já convive com três mapas em sete lugares. O que fica pra sempre é testar mudança de praça nas duas formas. A malha antiga (`vias.glb`, 420 KB) continua no jogo. O mesmo vale pro começo: mapas 1, 2 e 3 abrem com depósito e celeiro, o 4 abre sem.

## 6. Árvore e mosaico

O modelo aprovado não muda: copa, tronco, medalhão, desejos, Eclipse e Aurora ficam iguais.

**O que a arte mostra diferente, só pra constar:** seis tufos de copa mais separados, menores que a nossa copa, folhas laranja também no neutro e fios dourados no tronco. Eu não mexeria em nada disso.

**A base sai (decidido).** Ela é peça separada (`Base`, com `Metal`, `Tigelas` e `Verde`). Tirando, a árvore desce uns 45 cm e as raízes, que já alcançam 3,7 m, tocam o calçamento como na arte. Os seis braseiros saem junto ou vão pro chão: eles acendem de noite, e vale manter no chão.

**Mosaico:**

- **Aproveita:** `desejos.lado`, `mal` e `bem`, que já mudam devagar, e as contas de cor do piso em `arvore_desejos.gdshader` (pedra negra, ouro, fio de brasa).
- **É novo:** o desenho das faixas curvas. Dá pra fazer no próprio shader do piso, sem textura e sem peça a mais.
- **Cores:** ouro e turquesa no zero, que é o meio sol, meio lua do medalhão. No bem, o ouro cresce e brilha; no mal, vira pedra negra com fio de brasa.

## 7. Animação e desempenho

**Ao plantar, uns 6 s, e um clique pula:** a semente cai da mão, a árvore cresce, as raízes correm, as pedras surgem do centro pra fora, as pilhas aparecem na borda e os moradores se levantam. Aí o dia começa a andar, e o save também.

A troca do lugar pode ser simples: remontar a ilha com o centro escolhido, atrás do clarão. Montar levou uns 0,7 a 0,9 s na nuvem, a grade de caminhos 0,1 s e aplainar 18 m, 25 ms.

**Peso:** praticamente igual. O piso é uma malha parada de 2 a 4 mil triângulos, no lugar de três com 1.948, e a base da árvore, com 6.680, sai. Nada disso roda no processador, que é quem segura o jogo. **Não medi FPS no PC do Jean.**

## 8. Outras ilhas

- **Toda ilha começa igual:** região marcada, semente, pilhas grátis e mundo parado até plantar. A semente vem da árvore da ilha anterior.
- **Ilha 0, introdutória ([ideia 23](23-ilha-introdutoria.md)):** o mesmo gesto, com a região bem menor, porque o tutorial precisa saber onde tudo está. O começo do zero combina com ela: construir a primeira casa é o segundo passo do roteiro.
- **Kit nas ilhas seguintes:** quantidade própria de cada uma, pra dificuldade subir.
- Cidades vizinhas usam a mesma praça, com o lugar definido pelo mapa.

## Riscos

| Risco | Como evitar |
|---|---|
| Gastar o kit em coisa errada e travar | Sem armazém, o lenhador deixa pilha no chão; sem celeiro, o agricultor também. A mão levar árvore direto pra obra já funciona. Tem teste próprio na rodada 3 |
| Primeira noite ruim com todos na rua | Carência da árvore e jogador automático medindo cansaço e fome no primeiro dia |
| Começo lento demais ou balanceamento torto | Comparar tempo até 25 e 40 moradores com o de hoje, em três sementes. Diferença acima de 20%: mexer no kit |
| Jogador não sabe o que fazer primeiro | Lume pede a primeira casa, o armazém e o celeiro, nessa ordem |
| Menu inicial mostra a praça com gente em volta | Sem partida salva, mostrar a ilha vazia de longe |
| Os testes que o Jean ainda não jogou são na praça antiga | A partida de hoje dele continua abrindo igual, então nada se perde |

## Rodadas, nesta ordem

Cada uma termina jogável, com teste próprio e as suítes do sistema tocado.

1. **A praça vira peça única. Pronta em 26 dez** ([detalhes](#rodada-1-pronta-26-dez)). `praca.gd` com as duas formas e o centro guardado na cidade. O jogo fica idêntico. Pronto quando todas as suítes passam nos mapas 1, 2 e 3 sem mudar nenhum número.
2. **Praça redonda, no lugar de hoje. Pronta em 26 dez** ([detalhes](#rodada-2-pronta-26-dez)). Partida nova: árvore no meio, sem a base, sem ruas, calçamento novo e estrada saindo de qualquer direção. As construções do começo ainda nascem prontas. Pronto quando estradas saem em 36 direções sem vão e a vila de 160 passa um dia sem ninguém preso.
3. **Começar do zero. Pronta em 27 dez** ([detalhes](#rodada-3-pronta-27-dez)). Nada pronto, pilhas grátis, comer e construir das pilhas, carência da árvore, poço e mural do jogador. Pronto quando um jogador automático vai do kit até 25 moradores em três sementes, e o save abre antes e depois do primeiro armazém e do primeiro celeiro. **Exigências, cada uma com teste:** sem armazém o lenhador produz pilha no chão; sem celeiro o agricultor também; a comida inicial conta pra gravidez, fome e desejos; gastar toda a madeira do kit não trava a partida; as pilhas do kit não somem sozinhas; com o celeiro pronto, só elas valem como comida no chão, e o save diz quais são.
4. **Plantar a semente. Pronta em 27 dez** ([detalhes](#rodada-4-pronta-27-dez)). Região de 40 m marcada, prévia visual da praça, moradores sentados, mundo parado e chão aplainado. Pronto quando qualquer ponto da região passa no teste automático, com terreno pra vila crescer, e nada anda antes de plantar.
5. **O bonito. Pronta em 27 dez** ([detalhes](#rodada-5-pronta-27-dez)). Mosaico mudando com o alinhamento, estradas com a mesma pedra e a **assinatura visual do começo de cada ilha:** a semente faz a árvore crescer do chão, as raízes aparecem e o calçamento surge em volta. Fotos ao lado das casas antes de subir, pela regra de modelo novo.

As rodadas 1, 3 e 4 mexem em save, então passam por revisão separada. A 3 é a maior e a que mais muda o jogo; vem antes da semente porque dá pra balancear com o lugar parado.

## Rodada 1, pronta (26 dez)

**O que existe agora:** `godot/praca.gd`, guardada em `cidade.praca`. Responde tudo que depende da forma (dentro, margem, encosto da estrada, porta, tangente, contorno, células, assentos, volta, sorteio), pra quadrada (`Praca.do_mapa(mapa)`) e pra redonda (`Praca.redonda(centro, raio, giro)`). A redonda só roda na suíte: nenhuma partida a usa.

**O jogo ficou idêntico.** Comparado com a d8f3509 nos mapas 1, 2 e 3 e em 5 saves de verdade (do mapa 2), com a mesma sorte: posições, chão, grade de caminhos, assentos, 6.000 pontos perguntando sobre a praça, 144 estradas e 12 minutos de jogo até o save. Nenhum byte de diferença. A praça desses mapas sai do número do mapa e não vai no save.

**Já medido com a redonda de 18 m num descampado da ilha:** estradas em 36 rumos, saindo e chegando, sem vão e com os cantos na beira; 78 assentos, como na conta lá em cima.

**Ficou pra depois, de propósito:**

- Rodada 2: gravar centro, giro e raio no save do mapa 4; o lote redondo da árvore; a malha do piso; ilha sem a rua de pedra.
- Rodada 3: a altura do centro da praça e do mural, que ainda é a do depósito.
- Rodada 4: duas alturas fixas em `avora.gd`, a da vista da tecla 1 e a dos três primeiros aldeões.

## Rodada 2, pronta (26 dez)

**O que o jogador vê, só em partida nova:** praça redonda de 18 m de pedras irregulares, a Árvore dos Desejos no meio, com as raízes no calçamento e os seis braseiros no chão, e nenhuma rua. A estrada sai pra qualquer lado. As casas, o armazém, o celeiro e o poço ainda nascem prontos, em volta e a uns 4 m da beira.

**Como ficou:** mapa 4 (`avora.MAPA_ATUAL`). Centro, giro e raio vão em `cidade.praca` no save; mapas 1, 2 e 3 não têm o campo e abrem como sempre. O calçamento é `praca_modelo.gd` com `praca.gdshader`: pedras de verdade, com a cor no vértice e o grão da pedra da árvore, umas 14 mil faces paradas (a base da árvore, o aro dela e o piso antigo somavam 13 mil). As pedras soltas da beira somem debaixo de estrada e de prédio pela máscara da grama.

**Estrada em diagonal (achado do GPTÉCO na rodada 1):** o canto arredondado era calculado na tangente e deixava vão. Agora o centro do arco fica a `RAIO_CANTO` do círculo e da beira da estrada (`praca.canto`). Quase de raspão, a beira de fora passa ao largo da praça e a ponta arredonda até ela. Medido na malha, de 0 a 80°, chegando e saindo: nenhum buraco.

**Medido:**

| O quê | Resultado |
|---|---|
| Estradas em 36 rumos, saindo e chegando | Sem vão |
| Estrada de 4 m nos 36 rumos com as casas no lugar | Todas verdes |
| Um dia com 160 moradores, a maior parte sem casa | Ninguém preso; parada mais longa no caminho, 2 s; pico de 65 na praça |
| Lugares de quem não tem casa | 53 na praça, com o Tutu nela. A conta era 78, sem os braseiros fechando passagem. A de hoje tem 30 |

**Ficou diferente do plano:**

- Os raios de sol no piso (Aurora) e o piso negro (Eclipse) eram pintados na base de pedra e saíram com ela na partida nova. O mosaico da rodada 5 é quem traz isso de volta.
- O mural fica dentro da praça, entre a árvore e a beira. Sai do lugar na rodada 3, quando o jogador passa a pôr.

## Rodada 3, pronta (27 dez)

**O que o jogador vê, só em partida nova:** a praça com a árvore e mais nada. Do lado, 8 pilhas (60 madeiras, 16 pedras, 100 de comida). 16 moradores sem casa, 11 com ofício e 5 livres. Ele põe tudo, o poço e o mural também, que são de graça.

**Como ficou:** mapa 5 (`v.do_zero()`). O mapa 4, da rodada 2, continua existindo pra quem já salvou nele. Sem armazém, madeira e pedra vão pra um monte ao lado da praça, até 32 de cada. Sem celeiro, o trigo fica ao lado do campo, até 105. Celeiro pronto: só a comida do kit vale no chão, e a marca vai no save.

**Medido, três sementes, jogador automático:**

| O quê | Começo de hoje | Do zero |
|---|---|---|
| 25 moradores | 24,3 min | 25,3 min (+4%) |
| 40 moradores | 56,6 min | 57,6 min (+2%) |
| Primeira casa, armazém e celeiro | já prontos | 0,7, 3,6 e 4,9 min |
| Primeira noite, sem casa / cansados | 0 / 0 | 0 / 0 |
| Ritmo da vila na primeira noite | 100% | 100% |

A diferença ficou bem abaixo dos 20%: **o kit não muda.** Quem joga devagar, uma obra por vez, também chega à primeira noite com todos em casa. Quem não faz nada fica sem comida lá pelos 23 min, já no segundo dia.

**Com a fé nova ([ideia 26](26-fe.md)):** sem templo, o primeiro milagre sai em 2,5 min só com a fé parada, antes com as missões da casa, do armazém e do celeiro. O ritmo da vila não muda.

**Ficou diferente do plano:** o marco de Essência das casas pede 12 em vez de 5. Com 5, a Casa de Ofícios viria aos 9 min; com 12, aos 25, como hoje.

## Rodada 4, pronta (27 dez)

**O que o jogador vê, só em partida nova:** a semente da Árvore dos Desejos na palma da mão, uma auréola verde de 40 m no chão e os 16 moradores sentados do lado de fora, com o Tutu cochilando no meio deles. Debaixo da mão anda a prévia do calçamento, verde ou vermelha. Um clique planta: a árvore sobe, a praça abre em volta, as pilhas aparecem e todo mundo se levanta.

**Como ficou:** `godot/semente.gd`. Enquanto `v.esperando`, o passo da ilha só cuida de câmera, mão, prévia e céu; a simulação nem é chamada. Plantar é `avora.fundar(onde)`, na ilha que já está montada, sem remontar nada: a grade de caminhos só nasce no primeiro passo da simulação, então o resultado é igual ao de abrir um save com a praça ali (conferido célula por célula). O save não mudou de formato: a altura do chão sai do lugar (`praca.nivel`).

**A auréola** é somada no próprio desenho do chão e da grama, então acompanha o relevo sem malha por cima, sem piscar nem afundar.

**A região da ilha 1, testada de metro em metro:**

| O quê | Pior ponto |
|---|---|
| Desnível debaixo da praça | 2 cm |
| Árvores em 45 m | 10 |
| Pedras em 60 m | 10, a mais perto a 32 m no pior caso |
| Chão bom pra construir em 40 m | 100% |
| Saídas a pé, em 12 rumos | 12 |

**Partidas inteiras em 9 lugares (meio e 8 pontos da beira), três ilhas cada, 27 ao todo:** 25 moradores aos 25,3 min em todas; 40 aos 57,6 ou 58,6 (na rodada 3 e na estrada de terra, 25,3 e 57,6). Ninguém ficou sem comida nem obra sem madeira. Plantar na beira não atrasa nem adianta a vila.

**Ficou diferente do plano:**

- Não precisou de clarão nem de remontar a ilha: a praça nasce na hora.
- A borda aplainada ficou nos 6 m do estudo. Mais larga piora numa encosta comprida. Ilha nova precisa ter menos de 16° em volta da região, e a `semente_test` confere.
- Os aldeões sentavam no ar, como numa cadeira. Agora sentam no chão, na espera e também de noite na praça.

## Rodada 5, pronta (27 dez)

**O começo da ilha (6,2 s, um clique pula):** a semente cai e a auréola se fecha nela; a árvore sobe girando, as raízes saem do chão, as folhas abrem; as pedras surgem do centro pra fora com um anel de luz na frente; os braseiros e as pilhas aparecem; todo mundo se levanta e bate palmas. A câmera desliza até a praça e obedece o tempo todo.

**O mosaico:** seis faixas curvas que saem das raízes, entre os braseiros. É conta no desenho do piso, sem textura nem peça a mais.

**A estrada de ladrilho:** a pedra da praça foi assada numa textura de 8 m que repete, com as mesmas cores, vãos e chanfros. Ela segue a coordenada do mundo, então curva, canto e junção casam sozinhos.

**Medido contra a rodada 4, na nuvem, mesma vila e mesma câmera:**

| O quê | Rodada 4 | Rodada 5 |
|---|---|---|
| Triângulos por quadro, de perto / no meio / de longe | 694 / 553 / 226 mil | 693 / 552 / 227 mil |
| Chamadas de desenho | 433 / 443 / 229 | 431 / 441 / 232 |
| Oscilação da imagem com a câmera andando, de longe | 3,5 a 4,7 | 3,5 a 4,9 |
| Clique que planta | 22 a 26 ms | 30 a 33 ms |
| Grade de caminhos, uma vez | 118 a 157 ms, no passo seguinte ao clique | 116 a 119 ms, no baque da semente |

**FPS em placa de vídeo de verdade não foi medido.** Com o mesmo sorteio, 60 min de vila simulada dão o mesmo resultado, linha por linha.

**Ficou diferente do plano:** a partida é gravada no clique, e não depois da cena. A vila já está inteira ali por baixo, então fechar, salvar ou cair a luz no meio não perde nada. O ladrilho novo vale em todos os mapas, sem adaptar save antigo; a rua de pedra do mapa antigo continua com a dela.

## Em aberto

- 18 m de diâmetro e braseiros mantidos no chão, se ninguém for contra.

**Pergunta pro teste:** quem abre uma partida nova planta a árvore em menos de um minuto e sabe o que construir primeiro?

## Pesquisa (26 dez)

- **Timberborn:** começou com lugar fixo. O pedido pra escolher o lugar do centro juntou 135 votos, com quem defendia rejogar a mesma ilha de outro jeito e quem temia mexer na dificuldade. Também sugeriram um prédio fantasma mostrando um bom começo ([pedido no site de sugestões](https://timberborn.featureupvote.com/suggestions/217057/comment/317188)). O começo livre existe hoje como prêmio de mapa concluído ([notas da 1.1](https://gogdb.org/product/1711765822/releasenotes)).
- **Farthest Frontier:** o jogador escolhe onde pôr o centro, e o guia oficial manda olhar os recursos em volta ([guia](https://www.farthestfrontier.com/about/basics)). Num fórum, um jogador conta que errava sempre o lugar, ficava sem recursos e abriu umas 30 partidas numa semana testando ([Steam](https://steamcommunity.com/app/1044720/discussions/0/4029096934184778623)). Outro reclama de ter que fundar a vila só pra enxergar o mapa ([fórum da Crate](https://forums.crateentertainment.com/t/need-to-show-full-map-before-placing-towncenter-having-to-suicide-scout-and-explore-potential-maps-is-a-pointless-timesink/121871)).
- **O que isso muda aqui:** a região fixa e testada do Jean evita os dois problemas, o de escolher mal e o de precisar explorar antes. Perde a graça de rejogar a mesma ilha noutro canto, que era o pedido do Timberborn.
- São poucos relatos, lidos em resumo. Não achei fonte boa sobre a escolha do centro em Black & White 2.
