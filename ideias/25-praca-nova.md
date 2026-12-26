# 25 · Nova praça: o jogador escolhe onde a vila nasce

**Em discussão, nada implementado.** Proposta trazida pelo Jean em 26 dez, com duas artes do GPTÉCO (vista de cima e perspectiva). Analisado sobre a 7078301.

**Já decidido pelo Jean (26 dez):** saves antigos ficam com a praça de hoje. Só partida nova usa a nova.

## Conclusão

**Dá pra fazer, em cinco rodadas.** Trocar o lugar é a parte fácil: quase todo o código já pergunta por um centro só (`construcao.CENTRO`). O que pesa são três coisas:

1. **O formato quadrado.** Uns 10 trechos fazem conta de retângulo e precisam aprender o círculo.
2. **A base de pedra da árvore.** Ela tem 12 m. Numa praça de 17 m sobra um anel de 2,5 m. A arte mostra a árvore sem essa base.
3. **O lugar.** Só 27% da terra serve pra praça, e só 11% já tem madeira e pedra por perto. O jogo precisa garantir o material.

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

**Onde dá pra plantar:** a ilha tem uns 70 mil m² de terra. Testei um ponto a cada 4 m.

| Regra | Parte da terra |
|---|---:|
| Desnível de até 2,5 m na praça e metade do chão em 40 m boa pra construir | 27% |
| O mesmo, com desnível de até 1,5 m | 11% |
| Desnível de 2,5 m, mais 8 árvores em 45 m e 2 pedras em 60 m | 11% |

A pedra é o que mais falta: são só 6 na ilha, quase todas a oeste do centro de hoje.

## 1. O que depende da praça de hoje

**Só muda de endereço** (já usa `CENTRO`, giro de 0,55 rad ou `centro_da_praca()`): passeio e arredores, rede de caminhos, refugiados (`velhice.beira_da_vila`), Tutu desocupando lote, Recanto, celeiro inicial, mural, casas iniciais, árvore, sono e fome.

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
- Depósito, celeiro e mural usam a altura do depósito, porque hoje tudo é plano.
- `construcao.gd:1961` e `2267`: o ladrilho das ruas sai da malha da rua de pedra. Ela tem que continuar carregada, mesmo escondida.
- A malha da ilha tem terra pintada embaixo da praça antiga. `repintar_chao_de_terra` já apaga as ruas; passa a apagar a praça também.
- `desempenho.gd` e `desempenho_cpu.gd` espalham gente em volta de (5, 22).

**Não muda:** limites de caminho e câmera (150 m pra cada lado cobrem 98% da terra), grama (`proibir_piso` lê os triângulos do piso, redondo ou não) e coleta, que mede a partir do depósito.

**Árvore:** `desejos.lote()` é um quadrado de 12 × 12 m, fechado pra todo mundo. No meio de um círculo de 17 m, os cantos dele encostam na borda e cortam a praça em quatro. Precisa de lote redondo, como o Recanto já faz (`recanto.tampa`). Segue sem poder demolir.

**Testes:** umas 24 das 39 suítes usam coordenada da praça. Continuam valendo pros mapas antigos; o mapa novo ganha as dele.

## 2. Escolher o lugar

**Qualquer ponto onde o molde fica verde, com um lugar já sugerido.** Zonas desenhadas dão menos liberdade e teriam que ser refeitas em cada ilha. O molde verde e vermelho o jogador já vai usar em tudo.

O molde fica verde quando:

- o chão fica 1,9 m ou mais acima do mar em toda a praça;
- o desnível é de até 2,5 m, e o jogo aplaina ao plantar;
- pelo menos metade do chão em 40 m dá pra construir;
- há caminho a pé, sem ficar num pedaço ilhado.

Vermelho sempre diz o motivo. Árvore no meio não impede: ela vai pra grama ao lado, como `realocar_fontes` já faz. A da beira-mar da arte passa na regra se houver terra atrás.

**Nunca nascer sem material:** se faltar, o jogo traz as árvores e pedras mais longe pra perto da vila, até ter 8 árvores e 2 pedras. O total da ilha não muda, então a economia também não.

**A borda aplainada precisa ser mais larga.** `chao.aplainar` suaviza em uns 2 m. Com 1,25 m de corte, isso daria uma rampa de uns 40°, e estrada só sobe 25°: a praça ficaria sem saída por algum lado. Com 6 m de borda dá uns 17°, fora a ladeira que já existir.

## 3. Estradas em 360°

**Já serve:** puxar estrada da borda, o ímã, a ponta que entra 0,5 m na praça e o ladrilho pela coordenada do mundo, que não depende de direção.

**Muda:** borda vira distância ao centro, uma conta mais simples que a de hoje. `beira_da_praca` devolve a tangente no ponto. O corte do calçamento usa um polígono de 48 lados.

**Emenda natural:** o piso é uma malha de contorno irregular, com pedras soltas por cima da borda, e a estrada entra por baixo. Só que a pedra rosada da arte não é o ladrilho das ruas de hoje. Pra emenda sumir, as estradas da partida nova usam a mesma pedra.

## 4. Construções iniciais

Hoje a partida abre com 16 moradores, 7 casas (21 vagas), depósito, celeiro com 60 de comida, poço, mural, Tutu e a árvore.

| O quê | Recomendo |
|---|---|
| Casas, depósito e celeiro | O jogo põe em volta, com a porta pra praça, em dois grupos, deixando pelo menos três saídas de 6 m |
| Poço e mural | O jogador põe, de graça, logo depois da árvore. O molde já aparece num lugar bom: um clique confirma |
| Tutu | Nasce ao lado da praça |
| Campos | Continua sem nenhum |

- Uma construção de cada vez, sem lista de tarefas. Sete casas na mão do jogador seriam sete cliques antes de o jogo começar.
- **Fora do Livro da Criação:** poço e mural são básicos, então entram na aba Vila, custo zero, uma de cada por cidade.
- O mural é a porta dos ofícios e o poço apaga quem pega fogo. Até o jogador pôr os dois, o código tem que aceitar que não existam (o poço é procurado pelo nome em cinco arquivos).
- Os dois não podem pagar o marco de primeiro prédio da Essência (`essencia.erguidos`).
- As casas do começo procuram o lugar plano mais perto, como `acomodar_inicial` já faz com o celeiro.

## 5. Saves antigos e as duas praças

O save já grava `mapa`. Partida nova passa a ser o mapa 4 e leva o centro, o giro e o raio da praça; os mapas 1, 2 e 3 abrem como hoje.

**Custo de manter as duas: baixo**, desde que toda pergunta sobre a praça passe por um arquivo só (`praca.gd`), com duas formas: quadrada e redonda. O código já convive com três mapas em sete lugares. O que fica pra sempre é testar mudança de praça nas duas formas. A malha antiga (`vias.glb`, 420 KB) continua no jogo.

## 6. Árvore e mosaico

O modelo aprovado não muda: copa, tronco, medalhão, desejos, Eclipse e Aurora ficam iguais.

**O que a arte mostra diferente, só pra constar:** seis tufos de copa mais separados, menores que a nossa copa, folhas laranja também no neutro e fios dourados no tronco. Eu não mexeria em nada disso.

**A base é a exceção.** Ela é peça separada (`Base`, com `Metal`, `Tigelas` e `Verde`). Tirando, a árvore desce uns 45 cm e as raízes, que já alcançam 3,7 m, tocam o calçamento como na arte. Os seis braseiros saem junto ou vão pro chão: eles acendem de noite, e vale manter no chão.

**Mosaico:**

- **Aproveita:** `desejos.lado`, `mal` e `bem`, que já mudam devagar, e as contas de cor do piso em `arvore_desejos.gdshader` (pedra negra, ouro, fio de brasa).
- **É novo:** o desenho das faixas curvas. Dá pra fazer no próprio shader do piso, sem textura e sem peça a mais.
- **Cores:** ouro e turquesa no zero, que é o meio sol, meio lua do medalhão. No bem, o ouro cresce e brilha; no mal, vira pedra negra com fio de brasa.

## 7. Animação e desempenho

**Ao plantar, uns 6 s, e um clique pula:** a semente cai da mão, a árvore cresce, as raízes correm, as pedras surgem do centro pra fora, as casas levantam poeira e os moradores chegam a pé. O relógio do dia só começa depois, e o save também.

A troca do lugar pode ser simples: remontar a ilha com o centro escolhido, atrás do clarão. Montar levou uns 0,7 a 0,9 s na nuvem, a grade de caminhos 0,1 s e aplainar 18 m, 25 ms.

**Peso:** praticamente igual. O piso é uma malha parada de 2 a 4 mil triângulos, no lugar de três com 1.948, e a base da árvore, com 6.680, sai. Nada disso roda no processador, que é quem segura o jogo. **Não medi FPS no PC do Jean.**

## 8. Outras ilhas

- **Ilha 0, introdutória ([ideia 23](23-ilha-introdutoria.md)):** lugar fixo. O tutorial precisa saber onde tudo está. Plantar a árvore pode ser o primeiro gesto dela, com um ponto só marcado.
- **Ilha 1 em diante:** o jogador escolhe em todas. Cada ilha recomeça a infraestrutura, então plantar vira o ritual de chegada, e a semente vem da árvore anterior. Cidades vizinhas usam a mesma praça, com o lugar definido pelo mapa.

## Riscos

| Risco | Como evitar |
|---|---|
| Partida travada num lugar ruim | Teste que funda a vila em 30 pontos sorteados e joga até 25 moradores em cada um |
| Balanceamento feito no centro de hoje | Comparar o tempo até 25 e até 40 moradores nesses pontos. Diferença acima de 20%: apertar a regra do molde |
| Menu inicial mostra a praça com gente em volta | Sem partida salva, mostrar a ilha vazia de longe |
| Praça cercada de casas, sem saída | Três saídas reservadas no começo; depois é escolha do jogador |
| Os testes que o Jean ainda não jogou são na praça antiga | A partida de hoje dele continua abrindo igual, então nada se perde |

## Rodadas, nesta ordem

Cada uma termina jogável, com teste próprio e as suítes do sistema tocado.

1. **A praça vira peça única.** `praca.gd` com as duas formas e o centro guardado na cidade. O jogo fica idêntico. Pronto quando todas as suítes passam nos mapas 1, 2 e 3 sem mudar nenhum número.
2. **Praça redonda, no lugar de hoje.** Partida nova: árvore no meio, sem a base, sem ruas, calçamento novo e estrada saindo de qualquer direção. Pronto quando estradas saem em 36 direções sem vão e a vila de 160 passa um dia sem ninguém preso.
3. **Escolher o lugar.** Semente na mão, molde com motivo, lugar sugerido, chão aplainado e material garantido. Pronto quando os 30 pontos sorteados chegam a 25 moradores e o save reabre no mesmo lugar.
4. **Poço e mural nas mãos do jogador.** Pronto quando a partida funciona antes, durante e depois de pôr os dois, e o save guarda.
5. **O bonito.** Mosaico mudando com o alinhamento, animação de fundação e estradas com a mesma pedra. Fotos ao lado das casas antes de subir, pela regra de modelo novo.

As rodadas 1, 3 e 4 mexem em save, então passam por revisão separada. A 1 convém vir antes de novas construções: cada sistema novo que usa a praça aumenta a conta.

## Decisões do Jean

1. **Tirar a base de pedra da árvore?** Recomendo sim. Com ela, a praça nova fica apertada.
2. **Plantar em qualquer lugar bom, ou só em zonas marcadas?** Recomendo qualquer lugar, com um sugerido.
3. **As casas do começo nascem sozinhas em volta?** Recomendo sim. O jogador põe só árvore, poço e mural.
4. **Escolher o lugar em toda ilha?** Recomendo sim, menos na introdutória.

Se ele não disser o contrário: 18 m de diâmetro, material trazido pra perto quando faltar e braseiros mantidos no chão.

**Pergunta pro teste:** quem abre uma partida nova planta a árvore em menos de um minuto, sem medo de escolher errado?

## Pesquisa (26 dez)

- **Timberborn:** começou com lugar fixo. O pedido pra escolher o lugar do centro juntou 135 votos, com quem defendia rejogar a mesma ilha de outro jeito e quem temia mexer na dificuldade. Também sugeriram um prédio fantasma mostrando um bom começo ([pedido no site de sugestões](https://timberborn.featureupvote.com/suggestions/217057/comment/317188)). O começo livre existe hoje como prêmio de mapa concluído ([notas da 1.1](https://gogdb.org/product/1711765822/releasenotes)).
- **Farthest Frontier:** o jogador escolhe onde pôr o centro, e o guia oficial manda olhar os recursos em volta ([guia](https://www.farthestfrontier.com/about/basics)). Num fórum, um jogador conta que errava sempre o lugar, ficava sem recursos e abriu umas 30 partidas numa semana testando ([Steam](https://steamcommunity.com/app/1044720/discussions/0/4029096934184778623)). Outro reclama de ter que fundar a vila só pra enxergar o mapa ([fórum da Crate](https://forums.crateentertainment.com/t/need-to-show-full-map-before-placing-towncenter-having-to-suicide-scout-and-explore-potential-maps-is-a-pointless-timesink/121871)).
- **O que isso muda aqui:** ilha toda à vista antes de plantar, lugar sugerido e material garantido.
- São poucos relatos, lidos em resumo. Não achei fonte boa sobre a escolha do centro em Black & White 2.
