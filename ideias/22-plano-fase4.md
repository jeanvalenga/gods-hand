# 22 · Em que ordem fazer a Fase 4?

**Desenho aprovado pelo Jean em 23/12/2026, com três cuidados do GPTÉCO. A 4A e a 4B estão na main desde 23/12 ([4A](../historico.md#rodada-4a--ofícios-23-dez), [4B](../historico.md#rodada-4b--idade-sexo-e-moradia-23-dez)).** As decisões estão no [planejamento](../planejamento.md#decisões-da-fase-4-23-dez); aqui ficam as rodadas, as contas e o porquê. A ilha introdutória está na [ideia 23](23-ilha-introdutoria.md).

## Os três cuidados do GPTÉCO, já dentro do plano

1. A prévia mostra o motivo quando o casal não serve ("já tem par", "ainda é criança", "é do mesmo sexo"). Entra na 4C.
2. O aviso de mais reprodutores vem antes de a vila estagnar. Entra na 4C; proposta de como detectar em [4C](#4c--famílias-feita-em-24-dez).
3. O + do reprodutor escolhe sozinho um adulto livre e um par compatível, e explica quando não há. Entra na 4C. **A confirmar com o Jean:** só o reprodutor precisa ser livre; o par pode ter qualquer ofício e continua trabalhando.

## Resumo

A ordem segue a mesma: **ofícios → idade e casa → famílias → fome → sono → velhice e fechamento.** O que muda é o motor do crescimento.

| Rodada | O que o jogador vê | Depende de |
|---|---|---|
| **4A · Ofícios** | Solta o aldeão no campo, na mata ou na obra e ele ganha o ofício, com chapéu e aura. Marco da praça tira o ofício e mostra quantos há de cada. Campo sem agricultor avisa | Fase 3 |
| **4B · Idade e casa** | Homens, mulheres e crianças pequenas que crescem. Casa nova não faz mais aparecer gente. Nascimento provisório continua | 4A |
| **4C · Reprodutor e famílias** | Soltar um adulto sobre outro cria o reprodutor. Par, coração na casa, gravidez, bebê. O nascimento provisório sai **no mesmo dia** em que o reprodutor entra | 4B |
| **4D · Fome e avisos** | Aviso laranja antes do vermelho. Sem comida a vila fica lenta, menos os agricultores | 4A e 4C |
| **4E · Sono** | Aldeão com sono boceja, anda devagar e vai dormir | 4D |
| **4F · Velhice e fechamento** | Idosos, mortes por velhice, refugiados. Partida inteira até 40 | todas |

## Por que cada ponto ficou assim

### 1. Reprodutor exclusivo: concordo, com par fixo e um aviso claro

Funciona como escolha de verdade: cada reprodutor é um par de braços a menos. Três coisas precisam entrar junto.

- **O segundo aldeão vira o par**, quando é adulto, do sexo oposto e sem par. Se não servir, o primeiro ganha o ofício do mesmo jeito e procura par sozinho; a prévia diz qual dos dois vai acontecer. Sem par fixo a conta quebra: um único homem reprodutor engravida a vila inteira e chega a 40 em 38 min, enquanto uma mulher reprodutora fica presa a uma gravidez por vez. O guia do primeiro Black & White descreve esse desequilíbrio. Com par fixo, homem e mulher valem igual.
- **Sem sorteio.** Com par, casa com vaga e comida, a gravidez começa. O jogador entende "um reprodutor dá um filho a cada 12 min", e decide com isso.
- **Aviso de vila parada.** "Ninguém nasce: falta reprodutor", "falta casa" ou "falta comida", sempre com a causa. Sem isso, esquecer o reprodutor parece defeito do jogo.

**Risco do gesto.** Em campo, obra e praça há sempre gente embaixo da mão, então soltar em cima de alguém acontece sem querer. O lugar vence; o reprodutor só vale depois de a mão ficar parada meio segundo sobre a pessoa, com ela acesa e o texto na tela. Se jogando ainda acontecer sem querer, soltar o aldeão na porta de uma casa é um alvo maior e pode virar o gesto.

O coração na casa deixa de ser botão e vira só indicador.

### 2. Ofícios e autonomia: concordo, com um limite

- Pedreiro depois, livre com pedra, pilhas e tronco na rua: sim.
- **Livre a 40% na obra, só em obra sem construtor e um por obra.** Três livres a 40% renderiam quase um construtor inteiro (2,4 × 0,4 = 0,96), e aí ninguém precisaria de construtor.
- Profissional ocioso ajuda como livre, menos o reprodutor: sim.
- Os 4 de trigo por crise dão 1 min de comida pra 16 moradores e 24 s pra 40. É um gesto de socorro, não resolve a crise. Bom assim.

### 3. Aura: concordo com a ideia, mudaria quando e como aparece

- **Forte enquanto se gerencia** (aldeão na mão, marco aberto ou tecla), bem fraca ou desligada no resto. Opção nos menus com três estados: sempre, ao gerenciar, nunca. Ao gerenciar é o padrão.
- **O verde some na grama e o amarelo some no trigo maduro**, justamente onde lenhador e agricultor trabalham. Na conta de contraste (diferença de cor; abaixo de uns 10 quase não se vê), o verde sobre a grama dá 14, e 6 pra quem tem o daltonismo mais comum. O amarelo sobre o trigo dá 8 pra todo mundo. Verde, laranja e vermelho também se confundem entre si pra quem é daltônico.
- **Como resolver sem trocar as cores dele:** borda fina clara e contorno escuro em volta do disco, e um desenho por ofício (liso, tracejado, pontilhado, duplo). O chapéu confirma. Se o verde ainda sumir, branco foi a cor que mais se destacou na conta.
- Vermelho, laranja, amarelo e verde já querem dizer recusa, alerta, atenção e lugar válido no [guia de estilo](../guia-estilo-ui.md). Soldado e mineiro ficam pra depois: decidir a cor quando existirem.
- **Desempenho:** os três PCs são limitados pelo processador. Então a aura vai num lote só, com posição escrita junto do aldeão que já é atualizado, sem nó, luz ou partícula por pessoa. Desligada, custa zero. Meta: até 0,3 ms por quadro com 300. O custo real só sai medindo.
- Criança e livre ficam sem aura; a criança se distingue pelo tamanho.

### 4. Gerenciar muita gente: concordo, com três regras

- Contadores no marco desde o começo; botões + e − aos 25 moradores, que é quando a aldeia vira Vila.
- **+ só pega gente livre**, a mais perto do trabalho; sem livre, o botão explica. **− solta quem está com menos serviço na mão.** Ninguém troca de ofício por engano.
- Sem cotas automáticas, mas com aviso quando um profissional morre ou envelhece ("menos um agricultor"). Em outros jogos, a reclamação é ter de abrir prédio por prédio; e quem defende a tela única pede justamente a reposição automática. O aviso fica no meio do caminho.
- No reprodutor, + escolhe sozinho um adulto livre e o par dele (o par pode ter ofício; a confirmar).

### 5. Ritmo: concordo com os tempos, menos a infância de 12 min

**Infância de 10 min** em vez dos 12 do texto. A gravidez seguinte só pode começar quando sobra cama na casa do casal, e 1 + 6 + 3 já dá 10. Com 12, todo casal fica 2 min parado por filho. Começando com dois reprodutores e o jogador reagindo, a chegada a 40 passa de 61 a 65 min pra 56 a 58.

### 6. Ordem: concordo, com o reprodutor inteiro na 4C

O texto põe o reprodutor na lista da 4A e diz que ele só funciona na 4C. No meio, o jogador tiraria gente do trabalho pra nada. **O ofício, o gesto, o contador e a cor dele só aparecem na 4C.** Na 4A e na 4B a vila cresce como hoje.

A fome não piorar de noite e o consumo continuar: sim, é o que a primeira versão já propunha. Comparar desempenho com o fim da Fase 3: sim, com o testador de FPS de hoje (f1806cf) como ponto de partida.

### 7 e 8. Ilha introdutória e quando fazer

Concordo com a ilha e com a ordem. O conteúdo não cabe em 20 a 30 min como está: contas e ajustes na [ideia 23](23-ilha-introdutoria.md). O que entra já na Fase 4 é pequeno: **cada mecânica nova pergunta se está liberada**, usando a lista `deus.conhecimentos`, que já existe, vai no save e já esconde construções do menu.

## Contas com reprodutor exclusivo

Simulação nova (`rep.js`, na pasta do projeto do Claude, fora do repo), 100 a 200 sementes por caso. Começa com 16 adultos e 7 casas, par fixo, um filho por vez em cada casa, tempos 1 + 6 + 3 e infância de 12, sem sorteio.

| Reprodutores | 40 moradores aos | População aos 60 min | Sobram no começo pra obra, madeira e resto |
|---:|---:|---:|---:|
| 0 | nunca | 16 | 13 |
| 1 | nunca | 21 | 12 |
| **2** | **nunca** (139 min sem velhice) | **26** | **11** |
| 3 | 93 min | 31 | 10 |
| 4 | 69 min | 36 | 9 |
| **5** | **56 min** | **41** | **8** |
| 6 | 55 min | 42 | 7 |
| 8 | 56 min | 41 | 5 |

A última coluna desconta 3 agricultores. Três leituras:

- **Dois reprodutores não levam a 40.** Com velhice, a vila estaciona perto de 33. Pra ficar entre 40 e 60 min são precisos 5 ou 6, perto de um terço dos adultos do começo. O guia de Black & White 2 que li também manda criar seis logo no início, três de cada sexo.
- **Passar de 6 não acelera**, porque falta gente pra construir as casas. Com obras sobrando, 8 chegariam a 40 aos 39 min. É a escolha que o Jean quer, aparecendo na conta.
- **O jogador que não percebe:** sem nenhum reprodutor até os 15 min, 40 chega aos 74 min; até os 30, aos 90; até os 60, aos 161. A partir de uns 110 min os adultos do começo estão velhos demais e a vila acaba sem refugiados.

| Começa com 2 e o jogador reage | Infância 12 | Infância 10 |
|---|---:|---:|
| Sobe pra 4 aos 10 min e pra 6 aos 20 | 61 min | 56 min |
| Sobe pra 5 aos 10 min | 65 min | 58 min |

**O que é simulação e o que é palpite.** Nascimentos, camas e idades são simulados. O ritmo das obras é palpite: tirei das partidas da 3E o trabalho por casa e supus que 60% de quem sobra constrói. Se as obras renderem metade disso, 5 reprodutores passam de 56 pra 73 min. Também não há fome, distância nem tempo perdido pelo jogador. Medir de novo no jogo na 4C.

**Com a infância aprovada de 10 min** (80 sementes por caso): 2 reprodutores dão 28 moradores aos 60 min e 33 aos 120; 4 chegam a 40 aos 61 min; 5, aos 50. Manter sempre 1 reprodutor a cada 5 adultos chega aos 55 min, e 1 a cada 4, aos 52.

**Começo da campanha (aprovado):** dois reprodutores, de propósito insuficientes pra vitória. Dois mostram como funciona, e subir pra 5 ou 6 é a primeira decisão grande do jogador.

## Pontos que não fechavam entre si e como ficaram

| O que não fechava | Como ficou |
|---|---|
| Dois reprodutores no começo e meta de 40 a 60 min | De propósito: dois ensinam, o aviso faz o jogador subir pra 5 ou 6 |
| Reprodutor listado na 4A, funcionando só na 4C | Aparece inteiro na 4C |
| "Casais" se formam, mas casal comum não tem filho | Casamento comum fica só como companhia de casa. O decidido em 18 dez (filho espontâneo e coração que acelera) deixa de valer |
| Livre a 40% sem limite de gente por obra | Um por obra, só sem construtor |
| Soltar em cima de gente em lugar de trabalho | Lugar vence; pessoa só com a mão parada |
| Ilha 0 com meta de 10 a 12 em 20 a 30 min | Ver [ideia 23](23-ilha-introdutoria.md) |
| Ilha 0 ensina a construir campo; o planejamento prevê campos fixos nela | Um campo fixo já maduro e o segundo construído pelo jogador |
| Save antigo grande abriria sem reprodutor na 4C | Ao abrir, dois livres viram reprodutores, com aviso |

## O que já estava decidido até 22 dez e o que foi só conversado

| Assunto | Aprovado (planejamento) | Só proposto, ainda sem ok |
|---|---|---|
| Profissões | Soltar no lugar define. Marco na praça tira, com prévia. Partida começa com alguns de cada. Corte é do lenhador, livre só raramente | 3 agricultores, 3 lenhadores, 3 construtores e 7 livres |
| Livres | Decidem a cada 3 a 8 s, reservam a tarefa, ajudam em falta de comida | Ajuda única de até 4 de trigo por crise. 40% em obra sem construtor |
| Famílias | Casal adulto de sexos diferentes, com comida e vaga. Menino de 35 a 65%. Começo com 8 homens e 8 mulheres. **Só com um reprodutor no par** (Jean, 23 dez) | Par fixo. Bebê fica na casa dos pais, um por vez |
| Tempos | 2 min pra formar casal, 10 de gravidez, 5 de recuperação, 20 até ser adulto. **E** 40 moradores entre 40 e 60 min | As duas coisas não cabiam juntas. Em 23 dez ficou 1 + 6 + 3 e infância de 10 |
| Crianças | Comem, ocupam vaga e contam pros 40. Não trabalham. Crescem livres | |
| Fome | Sem mortes nem game over. 75% aos 2 min, 40% aos 5 min, volta em até 1 min, uma volta a 1× por crise. Agricultor isento | Laranja abaixo de 5 min |
| Sono | Entra nesta fase. Mexer no horário fica fora | Bocejo, exaustão e como descansa |
| Velhice | Mortes só por velhice. Refugiados após 30 min sem como crescer | Idoso mais lento |

## O que já existe no código e o que falta

**Pronto pra aproveitar**

- Noite que manda todo mundo pra casa e solta quem está carregando (`rotinas.distribuir`), tempo da simulação que nunca volta (`ciclo.simulado`), pausa e velocidades.
- Campos com vagas, equipe, carga e entrega (`campos.convocar`). Obras com equipe e canteiro (`convocar_obras`). Reserva de tarefa que expira por falta de avanço (`expirou`): como ela conta avanço e não tempo, andar a 40% da velocidade não derruba a tarefa.
- Casa fixa com 3 vagas, busca da vaga mais perto, sem-teto na praça (`casa_com_vaga`, `realojar`). Refugiado já tem por onde chegar.
- Consumo, cobertura em minutos e avisos amarelo e vermelho (`celeiros.alerta`).
- Quatro tipos de cabeça (sem nada e três chapéus), também no desenho de longe. Hoje são sorteados.

**Falta**

- `Morador` não tem ofício, idade, sexo, casal nem cansaço. O campo `tipo` só diz se ele leva madeira ou pedra (1 em 3 é de pedra) e some como regra na 4A.
- `limite_lenhadores()` e o teto de 40% nos campos são provisórios e saem na 4A.
- Nascimento é um sorteio a cada 30 a 45 s, já adulto, e `ocupar_casa` cria um morador na hora em que a casa fica pronta. O primeiro caminho sai na 4C, o segundo na 4B.
- `Morador.velocidade_alvo` e o trabalho não têm multiplicador de fome ou cansaço.
- Não existe marco na praça, nem corpo feminino, criança ou idoso: o modelo é um só.

## As rodadas

### 4A · Ofícios, marco, auras e painel

- **Soltar com calma** define: no campo, agricultor; onde há 3 ou mais árvores a 8 m, lenhador; na obra, construtor; no marco, livre. Arremessar nunca muda ofício. Com o aldeão na mão, a dica mostra antes "vira agricultor". Lugar que não aceita mantém o ofício.
- **O ofício é da vila, não do prédio** (escolha minha). O agricultor prefere o campo onde foi solto e atende os outros quando sobra tempo. Assim demolir um campo não deixa ninguém perdido, e três agricultores pra seis campos continuam rendendo pouco: a dificuldade fica na quantidade de gente.
- **Chapéus que já existem viram uniforme:** palha no agricultor, gorro no lenhador, boné no construtor, cabeça livre no resto. Sem modelo novo. **Aura** e **marco com contadores** entram aqui.
- **Cada mecânica pergunta se está liberada** (`deus.conhecimentos`). Na campanha, tudo ligado.
- **Começo:** 3 agricultores, 3 lenhadores, 3 construtores e 7 livres. Sem campo ainda, os agricultores ajudam como livres até o primeiro ficar pronto.
- **Avisos:** no campo e no aviso de comida, "Trigo pronto, sem agricultor. Solte um aldeão no campo". O painel da cidade, com o mouse, mostra quantos de cada ofício.
- **Aviso honesto:** `campos.sustentam` passa a contar os agricultores, não só os campos. Hoje seis campos sem ninguém apagariam o amarelo.
- **Detalhes que o Claude decide na 4A** (não travam o começo; ajustar se o Jean não gostar jogando):

| Dúvida | Como fica |
|---|---|
| Nascimentos na 4A e na 4B | Continuam os provisórios de hoje. Reprodutor não aparece em lugar nenhum |
| Livre cortando árvore | No máximo um na vila por vez, e só com espaço no armazém |
| Livre em obra | Só se a obra não tem construtor, um por obra, a 40% do ritmo |
| Lugar de soltar com dois sentidos | O mais perto do dedo vence; a prévia mostra qual |
| Tutu levando um aldeão | Não muda ofício |
| Onde fica o marco | Na praça, em ponto livre, modelo feito em código, sem martelo. Save antigo com o lugar ocupado usa o ponto livre mais perto, como o celeiro inicial |
| + sem campo, mata ou obra | Dá o ofício do mesmo jeito; a pessoa ajuda como livre até haver serviço |
| − | Solta quem está com menos serviço na mão; a carga termina a entrega |
| Vila que cai abaixo de 25 | Os botões continuam liberados |
| Aura | Lote único. Em todos com o marco aberto, só no aldeão que está na mão, nenhuma no resto (Jean, 23 dez). Opção no menu: sempre, ao gerenciar, desligada |
| Mecânica liberada | Uma função só (`deus` responde se sabe). Lista vazia hoje quer dizer campanha com tudo ligado, então só a Ilha 0 liga o modo de aprender aos poucos; save antigo segue com tudo |
| Ajuda de 4 de trigo | Entrou na 4A (estava prevista pra 4D): o texto do Jean põe no trabalho do livre |

- **Pronto quando:** cada ofício trabalha sozinho; campo sem agricultor não rende; livre corta árvore só de vez em quando; ofício vai no save; obras e madeira não param com a divisão inicial.

### 4B · Idade e casa

- Homem ou mulher e data de nascimento em cada um. Começo com 8 e 8, de idades variadas.
- Criança é o mesmo corpo menor, anda, brinca, come e não trabalha. Ao crescer vira livre, com um aviso discreto.
- **Casa nova fica vazia** até alguém se mudar: primeiro sem-teto, depois casal que mora separado, depois adulto que cresceu na casa dos pais.
- Até a 4C, o nascimento provisório continua, mas o bebê nasce criança, na casa.
- **O que o plano não dizia e ficou assim** (23 dez): o casal provisório é um homem e uma mulher morando juntos; o bebê vai pra casa dos pais ou pra mais perto com vaga, sempre com um adulto, e um adulto se muda junto pra casa vazia quando só ela tem vaga; criança reza como os outros; saia e cabelo aparecem de longe também, no mesmo lote.
- **Pronto quando:** terminar uma casa não cria ninguém; o painel conta adultos e crianças; idade certa depois de salvar e carregar.

### 4B.1 · Ofício na mão, mural, chuva e alinhamento (feita em 23 dez)

Trocar soltando em outro trabalho, sem volta a livre; uma árvore basta; aba Vila no mural; uma fase do trigo por chuva; alinhamento lento. Decisões em [planejamento](../planejamento.md#decisões-da-noite-de-23-dez-depois-da-4b): **valem sobre o que estiver diferente abaixo.**

### 4C · Famílias (feita em 24 dez)

**Como ficou** (vale sobre o que estiver diferente abaixo): casal, gravidez, parentesco, luto, avisos, criança secreta e crianças sem reza, como nas [decisões](../planejamento.md#decisões-da-noite-de-23-dez-depois-da-4b). Diferenças do plano: a barriga foi pra 4F, junto dos modelos novos; o coração aparece como símbolo da aura e do painel, e na casa vai só o texto da dica; o aviso também diz quando um reprodutor não tem par possível.

- **Novo em 23 dez à noite:** soltar em cima de qualquer sexo dá o ofício; sem par compatível, ele procura sozinho. Criança secreta só com zero alternativas, sem nenhum aviso ao jogador. Viúvo forma outro par. Parentesco de verdade. Criança não reza. Resolver aqui o 🟡 do GPTÉCO: dois homens numa casa e duas mulheres em outra não formam casal (`familias.gd`, mudança de casa).

- Soltar um adulto sobre outro cria o reprodutor e, quando dá, o par. Os dois se mudam pra mesma casa. O reprodutor larga o trabalho; o par mantém o ofício. Barriga em três estágios, só de perto. Parto em casa.
- Vaga reservada pro bebê desde o começo da gravidez, **na casa dos pais e um por vez**, que é o que cabe em 3 vagas. O próximo filho espera o anterior crescer ou se mudar.
- Coração na casa mostra onde há um par reprodutor. Trocar o ofício não interrompe gravidez. Reprodutor que perde o par procura outro.
- Avisos com causa: sem reprodutor, sem casa ou sem comida.
- **Aviso antes de estagnar** (como detectar, a testar na 4C): há casa com vaga e comida, e menos de 1 reprodutor a cada 5 adultos. Primeira vez só depois do primeiro bebê, pra não cair em cima do começo; texto suave ("A vila cresce devagar. Mais reprodutores aceleram") e some quando o jogador reage ou dispensa. Na simulação, quem segue essa proporção chega a 40 aos 55 min. Zero reprodutor avisa na hora.
- O + do marco pro reprodutor, com escolha automática do par.
- Casos de borda: casa demolida leva a família e a vaga pra outra; mãe que cai no mar encerra a gravidez e libera a vaga; sem comida não começa gravidez nova, a que já existe continua.
- **Repetir a comparação com e sem designar aldeões** (GPTÉCO, 23 dez), nas sementes 17, 42 e 93. Na 4B a diferença quase sumiu (21,2 a 21,7 min designando, 21,2 a 23,3 sem), porque quem segura o ritmo é o nascimento, a comida e a noite.
- **Pronto quando:** partida simulada chega a 40 dentro da meta escolhida; duas famílias nunca usam a mesma vaga; recarregar não repete parto.

### 4D · Fome e avisos (feita em 24 dez)

**Como ficou:** o plano inteiro, com os números de 75% aos 2 min e 40% aos 5. "Crise" vai do primeiro zero até haver 6 min guardados e nenhum aviso. O livre que traz os 4 de socorro também mantém o ritmo. Contas da 3E refeitas no [histórico](../historico.md#rodada-4d--fome-e-avisos-de-comida-24-dez): quem reage ao amarelo ou ao laranja nunca desce de 80% do ritmo. O laranja mudou no mesmo dia (Jean): abaixo de 5 min só faltando campo ou agricultor; com a produção bastando, abaixo de 2.

- **Laranja** com menos de 5 min de comida, **sempre, mesmo com campos suficientes**. Resolve o "vermelho sem amarelo" anotado na 3E. Clicar no aviso leva à praça ou ao campo com problema.
- Vermelho: volta a 1× uma vez por crise, e o ritmo cai aos poucos até 75% (2 min) e 40% (5 min). Agricultor plantando, colhendo e entregando fica no ritmo normal.
- Aviso mostra o quanto a vila está lenta e o que fazer. A ajuda única de até 4 por crise já veio na 4A.
- Refazer as contas da 3E com agricultores designados: zero, poucos e suficientes. Manter a dificuldade.
- **Pronto quando:** um dia inteiro sem comida não mata nem trava; designar gente recupera a vila; jogador que reage no amarelo nunca chega aos 40%.

### 4E · Sono

**Feita em 24 dez, aprovada pelo GPTÉCO no mesmo dia.** Números e provisórios no [histórico](../historico.md#rodada-4e--sono-24-dez).

- Cansaço pela conta de horas acordado, sem contador por quadro. Noite dormida em casa zera; na praça descansa pela metade.
- Cansado boceja e fica um pouco mais lento. Exausto entrega ou larga a carga em segurança e dorme, até de dia.
- Fome e sono juntos nunca passam do piso de 40%.
- Junto: aldeão que chega ao templo de noite vai pra casa em vez de rezar (já no backlog).
- **Pronto quando:** um dia comum não cansa ninguém além do normal, inclusive quem mora longe.

### 4F · Velhice e fechamento

**Parte 1 (velhice, morte, refugiados, aviso e partida simulada) feita em 24 dez, aprovada pelo GPTÉCO em 25 dez; parte 2 (modelos novos e barriga) feita em 25 dez.** Números no histórico: [parte 1](../historico.md#rodada-4f-parte-1--velhice-e-refugiados-24-dez) e [parte 2](../historico.md#rodada-4f-parte-2--modelos-novos-dos-aldeões-25-dez).

**Como ficou o que o plano não dizia:** o idoso larga lenhador, construtor e reprodutor e pode seguir no campo; 75% do ritmo; sem ofício, só pilha solta e trigo de socorro. Só um do casal envelhecendo, o casal se desfaz e o outro procura par. Grávida espera o parto. Refugiados: 2 homens e 2 mulheres jovens. Aviso 15 min antes de todos os casais com filhos envelhecerem. Os modelos são seis malhas (menino e menina, velho e velha), com barba ou coque variando; a barriga muda de 2 em 2 min.

- **Barriga da gravidez** em três estágios, só de perto (veio da 4C): fazer no modelo novo da mulher, não no corpo atual, que vai sair.
- **NPCs refeitos (Jean, 23 dez): homem, mulher, criança e velho**, quatro modelos de verdade no lugar do corpo único com peças trocadas. Fazer os quatro juntos, com o mesmo traço e o mesmo esqueleto, pra parecerem da mesma vila. Regras: comparar de perto com os vizinhos antes de subir ([regra de modelo 3D](../AGENTS.md#regra-de-modelo-3d-novo)); aldeão perto da câmera é o que mais pesa no FPS hoje, então contar triângulos, ossos e materiais por corpo, manter o lote de longe e medir FPS antes e depois.

- Idoso anda mais devagar, sai do ofício pesado e morre de velhice em casa, com datas espalhadas pra não morrerem juntos.
- Refugiados só no caso já aprovado. Aviso cedo quando faltam casais jovens ou casas, porque é assim que vilas parecidas definham em outros jogos.
- Partida completa simulada de 16 até 40, balanço da fase e bateria.

## Outras contas

**1. Os tempos aprovados em 18 dez não davam a meta.** Com 2 + 10 + 5 e infância de 20, a vila só chegava a 40 depois de 74 min, mesmo com todos os casais incentivados. Por isso os tempos curtos.

**2. A primeira noite fica bem mais leve com a vila crescendo devagar.** Nas contas da 3E, com 40 moradores por volta dos 47 min e quem planta quando o amarelo aparece, faltou comida de 0 a 1 min em 80 min de jogo; no ritmo rápido de hoje, 4 a 5 min na primeira noite. Por isso famílias antes de fome. Quem demora mais pra plantar ainda passa de 3 a 9 min sem comida, e essas contas usavam livres indo sozinhos pro campo: refazer na 4D com agricultores. Pra garantir, **o tempo de fome não conta de noite** (aprovado): a vila está dormindo, o campo não trabalha e o jogador não tem o que fazer. De manhã sobram os 2 min até a primeira queda.

**3. Vai precisar de gente no campo.** Com 40 moradores e 6 campos, a 3E mediu de 6 a 7 trabalhando em média e picos de 10 a 12. Na simulação nova, a vila de 40 tem uns 35 adultos e 5 crianças. Uns 7 agricultores, 4 lenhadores, 4 construtores e 5 reprodutores deixam uns 15 livres. No fim da partida sobra gente; o aperto é no começo, com 16.

## Riscos

**Desempenho com 300 aldeões.** No testador de 23 dez (f1806cf, Alta), 300 de perto rodam a 52 FPS na 1050 Ti e a 43 na RTX 3050 de notebook. Baixar a qualidade quase não muda: quem segura é o processador, com animação, scripts e física de perto. O número antigo de 30 FPS estava errado, porque o testador desenhava uma segunda ilha.

| Risco | Como evitar |
|---|---|
| Aldeões decidindo todos juntos | Hora marcada por aldeão, em turmas; no máximo 20 decisões por passo |
| Listas de ofício varrendo a vila inteira a cada chamado | Uma passada por rodada separa os livres por ofício. Hoje `convocar_obras` varre todos por obra |
| Idade, gravidez, fome e cansaço por quadro | Guardar datas e fazer a conta ao ler. Um verificador da cidade a cada 5 s |
| Aura por aldeão | Um lote só, sem nó, luz ou partícula por pessoa; desligada, custo zero |
| Corpo feminino multiplicando os lotes de longe | De longe, o mesmo corpo com cabelo e cor. Saia e barriga só de perto. Criança é só escala |

Limite por rodada: o passo da rotina com 300 não sobe mais de 5% na nuvem, e **o acumulado da fase não passa de 15%** contra o fim da Fase 3. FPS de verdade no PC do Jean, com o testador, uma vez no fim da fase; 1.000 moradores entram só pra comparar.

**Save antigo.** Tudo entra como campo opcional, conferido ao abrir, sem mudar a versão, como na Fase 3.

- Ofícios ao abrir: 1 agricultor por campo, mais 1 nos campos seguintes enquanto houver gente (até um terço da vila); lenhadores no limite de hoje (1 a cada 10, mínimo 2); 3 construtores; o resto livre. Sem isso, um save com seis campos abriria sem ninguém plantando.
- Sexo alternado e idade adulta espalhada, sempre igual pro mesmo save. Ninguém vira criança nem idoso logo ao abrir.
- Fome e cansaço começam zerados.
- Cada rodada tem teste com um save real da Fase 3. Como todas mexem em save, todas passam pela revisão separada.

## Decisões do Jean (23 dez)

Aprovadas: par fixo com o segundo aldeão; dois reprodutores no começo e infância de 10 min; reprodutor só na 4C; aura forte ao gerenciar, com borda clara e símbolo por ofício; painel com + que só pega gente livre; Ilha 0 de 8 a 10 moradores. "O restante está aprovado."

**Falta confirmar, sem travar a 4A:** o par escolhido pelo + pode ter ofício? (vale pra 4C)

**Fora desta fase:** pedreiro, pesca, casas maiores (2.6 e 2.7), felicidade, mexer no horário, pedra e árvore rendendo diferente pela mão (balanceamento).

## Pesquisa (23 dez)

- Black & White 1: homem reprodutor engravida várias mulheres; mulher reprodutora tem um filho por gravidez; reprodutor demais vira excesso de gente, casa e comida, e o guia manda contar crianças e camas antes de tirar os reprodutores ([guia no GameFAQs](https://gamefaqs.gamespot.com/pc/914356-black-and-white/faqs/11124), [mesmo guia em outro site](https://strategygamers.com/walkthrough/black-and-white)). Uma tecla mostra balões com o ofício de cada um: o destaque aparece quando o jogador pede.
- Black & White 2: um guia manda criar logo quatro agricultores e três reprodutores de cada sexo ([Gamepressure](https://www.gamepressure.com/blackandwhite2/land-four-gameplay/zff9)). A resenha do GameSpot elogia soltar o aldeão do lado do serviço ([GameSpot](https://www.gamespot.com/black-and-white-2/reviews/black-and-white-2-review-6135160/)).
- Farthest Frontier: jogador reclama de abrir prédio por prédio pra pôr trabalhador; outro pede reposição automática de quem morre ([fórum da Crate](https://forums.crateentertainment.com/t/professions-tab-worker-slots/121377)).
- Cor: dificuldade com vermelho e verde atinge de 8 a 10% dos homens, e a recomendação é cor mais símbolo, forma ou padrão ([Game Accessibility Guidelines](https://gameaccessibilityguidelines.com/ensure-no-essential-information-is-conveyed-by-a-fixed-colour-alone/)). As contas de contraste usam cores aproximadas da grama e do trigo; conferir na tela.
- Banished, relatos de jogadores: a queda vem quando casas novas ficam com gente velha demais pra ter filhos, quando muitas casas saem de uma vez e depois nenhuma, e quando a reserva de comida cai sem ninguém notar ([GOG](https://gog.com/forum/banished/my_towns_refuse_to_breed), [Straight Dope](https://boards.straightdope.com/t/a-year-of-playing-banished-and-still-i-crash/766846)). Daí a mudança pra casa nova priorizar casal e o aviso cedo da 4F.
- Black & White 2, uma resenha: dá pra dizer quem planta e quem procria, mas repetir isso o tempo todo cansou o autor ([Slashdot](https://games.slashdot.org/story/05/10/25/1558250/review-black-and-white-2)). Daí o ofício ser da vila, e não de um campo só.
- São poucos relatos, lidos em resumo. O resto da pesquisa está nas ideias 15 e 19.

**Pergunta pro teste:** o jogador entende que precisa mandar mais gente pro campo antes de a comida acabar?
