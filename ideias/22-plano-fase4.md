# 22 · Em que ordem fazer a Fase 4?

**Proposta do Claude, 23/12/2026. Nada aqui está aprovado.** Junta as decisões de 18 a 23 dez ([planejamento](../planejamento.md#decisões-de-economia-da-alpha-22-dez)) com as propostas das ideias [15](15-fase3-fase4-economia.md), [18](18-conta-da-comida.md) e [19](19-vida-da-vila.md) e com o código da main em 32cc1d9. Onde divergir das três, vale este arquivo como proposta mais nova; onde divergir do planejamento, vale o planejamento até o Jean decidir.

## Resumo

Seis rodadas: **profissões → idade e casa → famílias → fome → sono → velhice e fechamento.** As famílias vêm antes da fome de propósito: com o crescimento mais lento, a falta de comida da primeira noite fica bem menor (conta abaixo), e só então a lentidão entra.

| Rodada | O que o jogador vê | Depende de |
|---|---|---|
| **4A · Profissões** | Solta o aldeão no campo, na mata ou na obra e ele ganha o ofício, com chapéu próprio. O marco da praça tira o ofício. Campo sem agricultor avisa | Fase 3 |
| **4B · Idade e casa** | Homens, mulheres e crianças pequenas que crescem. Casa nova não faz mais aparecer gente | 4A (criança não tem ofício) |
| **4C · Famílias** | Casais, gravidez, bebê saindo da casa dos pais, coração na casa. A vila cresce mais devagar | 4B |
| **4D · Fome e avisos** | Aviso laranja antes do vermelho. Sem comida a vila vai ficando lenta, menos os agricultores, e se recupera quando a comida volta | 4A e 4C |
| **4E · Sono** | Aldeão com sono boceja, anda mais devagar e vai dormir. Quem não tem casa descansa pior | 4D (dividem o mesmo piso de lentidão) |
| **4F · Velhice e fechamento** | Idosos, mortes por velhice, refugiados quando a vila não tem mais como crescer. Partida inteira até 40 | todas |

## O que já está decidido e o que foi só conversado

| Assunto | Aprovado (planejamento) | Só proposto, ainda sem ok |
|---|---|---|
| Profissões | Soltar no lugar define. Marco na praça tira, com prévia. Partida começa com alguns de cada. Corte é do lenhador, livre só raramente | 3 agricultores, 3 lenhadores, 3 construtores e 7 livres |
| Livres | Decidem a cada 3 a 8 s, reservam a tarefa, ajudam em falta de comida | Ajuda única de até 4 de trigo por crise |
| Famílias | Casal adulto de sexos diferentes, com comida e vaga. Coração na casa. Menino de 35 a 65%. Começo com 8 homens e 8 mulheres | Bebê fica na casa dos pais, um por vez |
| Tempos | 2 min pra formar casal, 10 de gravidez, 5 de recuperação, 20 até ser adulto. **E** 40 moradores entre 40 e 60 min | As duas coisas não cabem juntas (ver abaixo) |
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

### 4A · Profissões

- **Soltar com calma** define: no campo, agricultor; onde há 3 ou mais árvores a 8 m, lenhador; na obra, construtor; no marco, livre. Arremessar nunca muda ofício. Com o aldeão na mão, a dica mostra antes "vira agricultor". Lugar que não aceita mantém o ofício.
- **O ofício é da vila, não do prédio** (escolha minha). O agricultor prefere o campo onde foi solto e atende os outros quando sobra tempo. Assim demolir um campo não deixa ninguém perdido, e três agricultores pra seis campos continuam rendendo pouco: a dificuldade fica na quantidade de gente.
- **Chapéus que já existem viram uniforme:** palha no agricultor, gorro no lenhador, boné no construtor, cabeça livre no resto. Sem modelo novo e sem custo de desenho.
- **Começo:** 3 agricultores, 3 lenhadores, 3 construtores e 7 livres. Sem campo ainda, os agricultores ajudam como livres até o primeiro ficar pronto.
- **Avisos:** no campo e no aviso de comida, "Trigo pronto, sem agricultor. Solte um aldeão no campo". O painel da cidade, com o mouse, mostra quantos de cada ofício.
- **Aviso honesto:** `campos.sustentam` passa a contar os agricultores, não só os campos. Hoje seis campos sem ninguém apagariam o amarelo.
- **Pronto quando:** cada ofício trabalha sozinho; campo sem agricultor não rende; livre corta árvore só de vez em quando; ofício vai no save; obras e madeira não param com a divisão inicial.

### 4B · Idade e casa

- Homem ou mulher e data de nascimento em cada um. Começo com 8 e 8, de idades variadas.
- Criança é o mesmo corpo menor, anda, brinca, come e não trabalha. Ao crescer vira livre, com um aviso discreto.
- **Casa nova fica vazia** até alguém se mudar: primeiro sem-teto, depois casal que mora separado, depois adulto que cresceu na casa dos pais.
- Até a 4C, o nascimento provisório continua, mas o bebê nasce criança, na casa.
- **Pronto quando:** terminar uma casa não cria ninguém; o painel conta adultos e crianças; idade certa depois de salvar e carregar.

### 4C · Famílias

- Casal se forma sozinho entre dois adultos na mesma casa, ou um se muda. Barriga em três estágios, só de perto. Parto em casa. Os dois mantêm o ofício.
- Vaga reservada pro bebê desde o começo da gravidez, **na casa dos pais e um por vez**, que é o que cabe em 3 vagas. O próximo filho espera o anterior crescer ou se mudar.
- Clique na casa liga o coração, que aumenta a chance. Desligar não interrompe gravidez.
- Casos de borda: casa demolida leva a família e a vaga pra outra; mãe que cai no mar encerra a gravidez e libera a vaga; sem comida não começa gravidez nova, a que já existe continua.
- **Pronto quando:** partida simulada chega a 40 dentro da meta escolhida; duas famílias nunca usam a mesma vaga; recarregar não repete parto.

### 4D · Fome e avisos

- **Laranja** com menos de 5 min de comida, **sempre, mesmo com campos suficientes**. Resolve o "vermelho sem amarelo" anotado na 3E. Clicar no aviso leva à praça ou ao campo com problema.
- Vermelho: volta a 1× uma vez por crise, e o ritmo cai aos poucos até 75% (2 min) e 40% (5 min). Agricultor plantando, colhendo e entregando fica no ritmo normal.
- Aviso mostra o quanto a vila está lenta e o que fazer. Livre faz a ajuda única de até 4 por crise.
- Refazer as contas da 3E com agricultores designados: zero, poucos e suficientes. Manter a dificuldade.
- **Pronto quando:** um dia inteiro sem comida não mata nem trava; designar gente recupera a vila; jogador que reage no amarelo nunca chega aos 40%.

### 4E · Sono

- Cansaço pela conta de horas acordado, sem contador por quadro. Noite dormida em casa zera; na praça descansa pela metade.
- Cansado boceja e fica um pouco mais lento. Exausto entrega ou larga a carga em segurança e dorme, até de dia.
- Fome e sono juntos nunca passam do piso de 40%.
- Junto: aldeão que chega ao templo de noite vai pra casa em vez de rezar (já no backlog).
- **Pronto quando:** um dia comum não cansa ninguém além do normal, inclusive quem mora longe.

### 4F · Velhice e fechamento

- Idoso anda mais devagar, sai do ofício pesado e morre de velhice em casa, com datas espalhadas pra não morrerem juntos.
- Refugiados só no caso já aprovado. Aviso cedo quando faltam casais jovens ou casas, porque é assim que vilas parecidas definham em outros jogos.
- Partida completa simulada de 16 até 40, balanço da fase e bateria.

## As contas que mudam o plano

**1. A meta de 40 a 60 min não cabe nos tempos de família aprovados.** Rodei uma cópia de `ferramentas/familias.js` (o arquivo do repo não mudou) com 200 sementes por caso, uma casa nova a cada 3 min, um filho por vez em cada casa e comida sobrando. Minuto mediano em que a vila chega a 40:

| Casar + gravidez + recuperação, infância | Chance por minuto (sem/com coração) | Nenhum coração | 4 corações | 8 corações |
|---|---|---:|---:|---:|
| 2 + 10 + 5, 20 (aprovado) | 1/29 e 1/7 | mais de 240 | 97 | 74 |
| 2 + 10 + 5, 20 | 1/15 e 1/4 | 93 | 75 | 63 |
| **1 + 6 + 3, 12 (sugestão)** | **1/15 e 1/4** | **65** | **52** | **43** |

Com uma casa a cada 5 min a sugestão quase não muda (67, 52 e 44). A conta é otimista: não tem fome, distância nem casal separado. Medir de novo no jogo na 4C.

**2. A primeira noite fica bem mais leve com a vila crescendo devagar.** Nas contas da 3E, com 40 moradores por volta dos 47 min e quem planta quando o amarelo aparece, faltou comida de 0 a 1 min em 80 min de jogo; no ritmo rápido de hoje, 4 a 5 min na primeira noite. Por isso famílias antes de fome. Quem demora mais pra plantar ainda passa de 3 a 9 min sem comida, e essas contas usavam livres indo sozinhos pro campo: refazer na 4D com agricultores. Pra garantir, a sugestão é que **o tempo de fome não conte de noite**: a vila está dormindo, o campo não trabalha e o jogador não tem o que fazer. De manhã sobram os 2 min até a primeira queda.

**3. Vai precisar de gente no campo.** Com 40 moradores e 6 campos, a 3E mediu de 6 a 7 trabalhando em média e picos de 10 a 12. Com crianças na conta, os 40 devem ter perto de 28 adultos. Uns 8 agricultores, 4 lenhadores e 4 construtores deixam uns 12 livres. Apertado, sem ser impossível.

## Riscos

**Desempenho com 300 aldeões.** A 1050 Ti faz cerca de 30 FPS de perto nesse caso, então não há folga.

| Risco | Como evitar |
|---|---|
| Aldeões decidindo todos juntos | Hora marcada por aldeão, em turmas; no máximo 20 decisões por passo |
| Listas de ofício varrendo a vila inteira a cada chamado | Uma passada por rodada separa os livres por ofício. Hoje `convocar_obras` varre todos por obra |
| Idade, gravidez, fome e cansaço por quadro | Guardar datas e fazer a conta ao ler. Um verificador da cidade a cada 5 s |
| Corpo feminino multiplicando os lotes de longe | De longe, o mesmo corpo com cabelo e cor. Saia e barriga só de perto. Criança é só escala |

Limite por rodada: o passo da rotina com 300 não sobe mais de 5% na nuvem. FPS de verdade só no PC do Jean, uma vez, no fim da fase.

**Save antigo.** Tudo entra como campo opcional, conferido ao abrir, sem mudar a versão, como na Fase 3.

- Ofícios ao abrir: 1 agricultor por campo, mais 1 nos campos seguintes enquanto houver gente (até um terço da vila); lenhadores no limite de hoje (1 a cada 10, mínimo 2); 3 construtores; o resto livre. Sem isso, um save com seis campos abriria sem ninguém plantando.
- Sexo alternado e idade adulta espalhada, sempre igual pro mesmo save. Ninguém vira criança nem idoso logo ao abrir.
- Fome e cansaço começam zerados.
- Cada rodada tem teste com um save real da Fase 3. Como todas mexem em save, todas passam pela revisão separada.

## Decisões do Jean

1. **Ritmo das famílias.** A) Encurtar pra 1 + 6 + 3 min e 12 de infância: 40 moradores entre 43 e 65 min, conforme os corações. B) Manter os tempos longos e aceitar 40 entre 1h15 e bem mais de 2h. **Sugestão: A.**
2. **O que o livre faz sozinho.** A) Carrega pilhas, busca pedra e ajuda numa obra parada; não planta, e corta só raramente. B) Faz de tudo, mais devagar. C) Só passeia e reza. **Sugestão: A**, que mantém a dificuldade do campo sem travar as obras.
3. **Fome de noite.** A) O tempo de fome não conta de noite, e o laranja aparece sempre abaixo de 5 min. B) Conta sempre, com mais comida no começo. **Sugestão: A.** Mais comida no começo tira o sentido do primeiro campo (medido na 3E).
4. **Mulheres, crianças e idosos no visual.** A) Já na 4B, simples e feito em código (cabelo, saia, tamanho), trocável depois pela arte do Higgsfield. B) Só na dica do mouse até a arte chegar. **Sugestão: A**, senão a gravidez e as famílias ficam invisíveis.
5. **Praça.** A) Um marco só: tira o ofício, mostra quantos há de cada e acende com a cor da crise. B) Marco e, separadas, as maquetes de comida e moradia já desenhadas no planejamento. **Sugestão: A na Alpha**, maquetes depois.

**Fora desta fase:** pedreiro, pesca, casas maiores (2.6 e 2.7), felicidade, mexer no horário, pedra e árvore rendendo diferente pela mão (balanceamento).

## Pesquisa (23 dez)

- Banished, relatos de jogadores: a queda vem quando casas novas ficam com gente velha demais pra ter filhos, quando muitas casas saem de uma vez e depois nenhuma, e quando a reserva de comida cai sem ninguém notar ([GOG](https://gog.com/forum/banished/my_towns_refuse_to_breed), [Straight Dope](https://boards.straightdope.com/t/a-year-of-playing-banished-and-still-i-crash/766846)). Daí a mudança pra casa nova priorizar casal e o aviso cedo da 4F.
- Black & White 2, uma resenha: dá pra dizer quem planta e quem procria, mas repetir isso o tempo todo cansou o autor ([Slashdot](https://games.slashdot.org/story/05/10/25/1558250/review-black-and-white-2)). Daí o ofício ser da vila, e não de um campo só.
- São poucos relatos, lidos em resumo. O resto da pesquisa está nas ideias 15 e 19.

**Pergunta pro teste:** o jogador entende que precisa mandar mais gente pro campo antes de a comida acabar?
