# Planejamento de Ávora

O [backlog](backlog.md) define a entrega da Alpha 0.1 e acompanha o andamento. Aqui ficam as especificações completas, inclusive as partes adiadas. O plano de longo prazo cobre nove fases. As caixas abaixo descrevem o escopo completo. Registrar o andamento da Alpha somente no backlog. A [Fase 1](historico.md#fase-1-base-da-cidade) está aprovada. A 2.1 foi implementada com o catálogo de prédios.

**Depois da Alpha.** Rever os resultados de uma partida completa antes de ampliar as fases 2 a 4 ou abrir as fases 5 a 9. Usar modelos substituíveis. Ver [direção visual e referências](referencias.md).

## Área de influência da mão (29 dez)

Ideia do Jean, fechada com o GPTÉCO e aprovada no mesmo dia. A mão só age perto da cidade, e a área cresce com ela: construir passa a ser também ganhar espaço.

| Origem | Raio |
|---|---:|
| Praça | 32 m |
| Construção pronta | 14 m |
| Santuário e totem | 20 m |
| Templo | 24 m |

Os primeiros números, 55, 18, 24 e 28, ficaram grandes demais quando o Jean jogou (30 dez).

- **União de círculos ligados à praça**, direto ou uns pelos outros, sem mudar com o nível do prédio. Não contam estrada, campo, poço, mural nem obra inacabada. Pedaço que se solta da praça perde a área, os prédios dele seguem funcionando, e religando ela volta sozinha.
- **A mão vai 5 m além da linha** (Jean, 30 dez) pra pegar, soltar, copiar e colher, e os milagres também; a linha dourada fica onde está. Mais longe não pega nem lança. A chuva cai no máximo ali e molha um pouco além; a bola de fogo que passa dali se apaga sem efeito. Objeto e pessoa podem ser arremessados pra fora.
- **Construir conta a partir da linha:** até uns 3/4 do lote podem ficar pra fora (Jean, 30 dez; antes valia o centro). O campo só precisa de um pedacinho dentro, e a estrada fica toda dentro.
- **Prédio na mão, em lugar que vale,** mostra o território que ele traria, com a mesma luz da borda mais transparente, sem texto nem botão.
- **Segurando algo**, a mão para nesses 5 m. Se a área encolher, ela volta com a carga.
- **Livres em qualquer lugar:** câmera, martelo, cartões, painéis, carinho e tapa no Tutu. Aldeões e Tutu trabalham fora, e os milagres dele também.
- **Borda no chão**, dourada no bem, suave no neutro e avermelhada no mal. Fica sempre à vista como um fio leve, mais fraco de noite (30 dez), e acende inteira perto da mão ou com construção, carga ou milagre. Cresce em 2 s quando uma obra termina. Com o martelo em cima de um prédio, o que se perderia fica em vermelho suave.
- **Negado:** resgatar aldeão de fora (ninguém morre lá hoje). **Mais pra frente:** disputa de espaço com outras vilas; a conta já é por cidade.

## Felicidade gradual

A vila começa em 30 e vai em direção às condições reais. Sobe 1,5 por minuto até 60 e 0,75 acima, cai 2. Até alcançar 60 ou completar meia hora, ignorar os efeitos negativos. Comida 25, cama 20, descanso 15, conforto até 15, vizinhança até 15 e ajuda permanente até 10. Ajuda de 0,1 por desejo visto e atendido, casa adicional ou primeira chuva útil de uma sequência. Santuário adicional ou safra inteira entregue na crise rendem 0,3. A ajuda não gera Fé ou Essência.

## Antes de retomar a Alpha

Ordem definida pelo Jean em 18 dez e revista no mesmo dia, depois de ele analisar os prints da comparação. Cada etapa precisa de proposta e aprovação antes de implementar, como as demais. **Nenhuma funcionalidade nova começa sem aprovação do Jean.**

1. **Godot AI.** Integração concluída em 18 dez (4.6.2). Ver o [histórico](historico.md#18-dez--integração-do-godot-ai-462).
2. **Compatibility e Forward+.** Comparação e ajuste da luz básica no branch separado `teste/forward-plus`. Validar na GTX 1050 Ti antes de migrar. Ver a [decisão de renderização](#renderização) e o [histórico da comparação](historico.md#18-dez--comparação-compatibility--forward).
3. **Fluidez, etapa curta.** Jean aprovou a etapa integrada na `main` em Compatibility. Forward+ continua separado.
   - Suavizar apenas a apresentação da mão. Preservar a resposta imediata da seleção e dos gestos.
   - Acelerar e frear os aldeões, suavizar as curvas e transições, sincronizar os passos com o deslocamento e variar a fase da caminhada.
   - Fazer o Tutu olhar para a mão ou um alvo próximo. Manter a cauda articulada e a base das orelhas presa à cabeça.
   - Manter repouso com dedos independentes, pulso inclinado e preparação da pegada. Para pedras, estimar o peso pelo volume da caixa local multiplicado pelo fator de escala de volume. Limite experimental de 12 m³ de caixa. Acima disso, avisar e impedir a pegada. A coleta dos aldeões continua igual.
   - Conferir as pegadas do terreno e da bola de fogo e a flexão dos membros do Tutu no jogo.
4. **Retomar a Alpha 0.1** pelo [backlog](backlog.md), a partir da checklist e da 2.2.
5. **Visual florestal no jogo inteiro,** uma construção por vez. Ver [Visual florestal](#visual-florestal).

### Renderização

Decisões de 18 dez, a partir da [comparação](historico.md#18-dez--comparação-compatibility--forward) no branch `teste/forward-plus` (`godot/comparacao/LEIA-ME.md`). O branch não é mesclado direto: a migração é feita com aprovação, depois da validação.

- **Forward+ com DirectX 12 no Windows,** depois de validar na GTX 1050 Ti do desktop. Até lá, a `main` continua em Compatibility.
- **SSAO configurável.** Custa de 5 a 6 FPS no notebook com 40 a 75 moradores.
- **Luz ambiente.** Experimentar um pequeno aumento.
- **Problema do Vulkan, para investigar depois.** No Forward+ com Vulkan (Radeon 610M, driver AMD 25.10), casas, templo, poço, depósito, Tutu e pedras saem na cor do céu. A causa está ligada à conversão sRGB das cores de vértice da malha junto com o material (`vertex_color_is_srgb`). No D3D12 e no renderizador Mobile tudo aparece certo. Falta conferir o Vulkan numa GTX 1650.
- **Qualidade gráfica.** Considerar no futuro as opções Baixo, Médio, Alto e Ultra. A simulação dos aldeões não muda com a qualidade.

### Visual florestal

Decidido pelo Jean em 30 dez, depois de ver a vila de teste dentro do jogo ("Gostei vamos trocar"). Vale pro jogo inteiro e fica no lugar do mediterrâneo e da renovação com o Higgsfield.

- **Como:** uma construção por vez. O GPTÉCO faz o modelo e o Claude põe no jogo. O visual antigo de cada uma fica até o modelo novo dela chegar.
- **Regras do modelo:** mesmo lote e porta no centro do +Z; beiral pode passar do lote só acima de 1,30 m, e a colisão para no lote; nós `Predio`, `Longe` e `Vidro`. Na versão atual, Aurora e Eclipse usam a mesma malha e só trocam de cor.
- [ ] **IMPORTANTE · Alinhamento na ambientação (quando vier o Higgsfield).** Jean pediu uma revisão ampla após ver a cidade em vídeo. Preservar o tom natural da ilha e a luz de cada horário nos dois caminhos. Retirar o banho vermelho do Eclipse. A mudança deve aparecer aos poucos nas formas e nos detalhes do mundo.
  - **Eclipse.** Espinhos brotam de todas as construções, acompanhando a forma de cada uma. As flores do chão murcham, com hastes curvadas e pétalas caídas.
  - **Aurora.** Definir com o Jean. Sugestão para estudo: nos mesmos pontos em que cresceriam espinhos, surgem ramos novos e flores abertas.
  - **Conferência.** Comparar a mesma rua no Equilíbrio, na Aurora e no Eclipse, com câmera e horário iguais. De cima, o contorno dos prédios deve revelar o caminho escolhido. De perto, conferir as plantas junto à rua. Só visual, sem efeito na produção.
- [x] Casa inicial, popular, confortável e templo (30 dez).
- [x] Consertos do GPTÉCO: vidro da popular na malha de longe e faixa do alto da parede da confortável (30 dez).
- [x] Armazém e Armazém nível 2, com o telhado fechado por dentro (31 dez).
- [x] Celeiro, santuário, totem, poço, mural, Casa de Ofícios, Pedreira, Pedreira nível 2, Recanto do Tutu e creche, que virou a Lagarta (31 dez).
- [ ] Consertos do GPTÉCO, sem pressa: nervura solta atrás do telhado da Casa de Ofícios; na creche, as folhas claras que não mudam com o alinhamento; chão e rocha fora da linha do dourado na paleta.
- [ ] Versões `Longe` mais parecidas com a de perto, do GPTÉCO: Casa de Ofícios, pedreiras, Recanto, creche, confortável, popular e armazém 2 (lista no [histórico](historico.md#ladrilho-antigo-da-praça-a-copa-que-sumia-e-a-troca-de-longe-31-dez)).
- [x] Quatro árvores e a pedra (30 dez).
- [x] Consertos do GPTÉCO na mata: tronco fechado, tronco do `Longe` e copa mais cheia (31 dez).
- [x] Plantas do chão e terra das estradas (30 dez). A praça e as ruas de pedra voltaram ao piso de antes, a pedido do Jean (31 dez).
- [ ] Roupas e o Tutu novo.
- **Referências visuais dos aldeões para a etapa do Higgsfield** (Jean). Preservar o corpo e as roupas da primeira arte florestal de Ávora. Priorizar a fluidez dos movimentos em cidades grandes.
  - **The Settlers: New Allies** — observar como os moradores caminham, carregam materiais e trabalham junto às construções. Conferir quais gestos e ferramentas ainda permitem reconhecer o ofício com a câmera afastada.
  - **Pioneers of Pagonia** — estudar as silhuetas e os rostos de perto. Em Ávora, usar proporções mais naturais e traços menos caricatos, com formas suaves e poucos detalhes à distância.
- [x] Construções acompanharem o alinhamento, no passo da Árvore dos Desejos e sem aviso nenhum (30 dez). Modelo novo entra sozinho.
- [ ] Com o FPS medido na placa do Jean, tirar os quatro modelos antigos e o `--visual-antigo`.

### Direção visual

- O **terreno** é hoje o que mais precisa melhorar. Depois vêm a **vegetação** e a **integração das construções** com o ambiente.
- A remodelagem detalhada fica para depois. Blender, novos pacotes CC0 e modelagem detalhada ficam em espera.
- Manter os modelos fáceis de trocar. Usar um esqueleto humanoide padrão para os NPCs futuros, para reaproveitar animações.
- **Aguardam os modelos definitivos.** Dedos ajustados a cada objeto pego. Animações felinas e emoções do Tutu. Posturas de carregar madeira, pedra e aldeões.

### Desempenho

- **PC alvo provisório.** Mínimo: GTX 1650, Ryzen 5 2600 e 8 GB de RAM. Recomendado: RTX 3060 e 16 GB.
- O notebook (Ryzen 5 7520U, Radeon 610M) é equipamento adicional de testes, abaixo do mínimo.
#### Varredura de código, desempenho e modelos (aprovada em 22 dez)

O Jean reabriu a otimização e aprovou as cinco rodadas da [ideia 21](ideias/21-varredura-codigo-e-modelos.md). Ordem: 1 (faxina) e 2 (paisagem) antes da 3D; 3 (santuário, totem e celeiro), 4 (qualidade gráfica e trancos) e 5 (pedra com a física da árvore) depois dela. Aldeão, Tutu, casas e mão esperam o Higgsfield. A rodada 4 cobre a lista abaixo.

#### Otimização depois da Alpha 0.1

Jean encerrou a rodada de desempenho em 20/12. A próxima começa após o balanceamento da Alpha. Referência medida pelo Jean no executável do Godot 4.8 com Compatibility/OpenGL 3, 1280×720, VSync desligado, MSAA 4×, sombras solares de 4.096 px a 110 m, SSAO desligado e neblina ligada.

| Moradores | GTX 1050 Ti · FPS perto / longe | RX 7600 · FPS perto / longe |
|---|---:|---:|
| 300 | 30 / 58 | 52 / 150 |
| 600 | 22 / 53 | 45 / 127 |
| 1.000 | 15 / 43 | 30 / 73 |
| 1.500 | 12 / 34 | 22 / 49 |

Com 1.500 moradores de longe, as chamadas de desenho caíram de cerca de 12.400 para 700. Na GTX, com 1.000 a 1.500 de perto, a física chegou a três passos por quadro e 17–24 ms. Na RX, quadros isolados de 818 ms com 300 e 308 ms com 1.500 de perto exigem investigação. Compilação de shaders é uma hipótese.

- 🔵 O A* pode escolher rota até 8,5% mais cara num cenário montado, com os pesos de piso abaixo de 1 (GPTÉCO, revisão da 2836f02, 27 dez). Aceitável pelo desempenho de hoje; rever junto com a rede de ruas.
- Sorteio de passeio na grama (`livre_para_passeio` e `parada_livre` em `rotinas.gd`) varre todas as árvores e pedras. Trocar por consulta por setores (GPT, 22 dez: 0,06 ms com 66 recursos, 0,52 ms com 1.566).
- Comparar limites de passos de física sem desacelerar a simulação. Testar qualidade com sombras de 2.048 ou 1.024 px, alcance ajustável e MSAA desligável.
- Medir o primeiro desenho e o aquecimento de shaders. Comparar Compatibility e Forward+ na GTX 1050 Ti antes de decidir a migração. Repetir nas mesmas condições da tabela.
- **Cidades grandes (decidido com o Jean em 19 dez, depois da Alpha 0.1).** Uma etapa própria de otimização mira até 1.500 aldeões: detalhe por distância nos modelos (LOD), desenho em lote dos distantes (instancing) e IA com menos atualizações para quem está longe (a primeira parte desta, com animação e ritmo próprio acima de 60 moradores, entrou em 19 dez). Se não couber no PC mínimo da Steam (GTX 1650), o teto da cidade fica entre 800 e 1.000 aldeões.

## População, fome e autonomia (antes da 2.2)

Decisões de projeto para a Alpha. A implementação segue a ordem do backlog. **O jogador sempre tem tempo de perceber a crise, entender a causa e reagir.** A cidade usa o que já existe. O jogador decide onde construir, ampliar a produção e distribuir as profissões.

| Sistema | Decisão | Pronto quando |
|---|---|---|
| Reprodução | **Mudou em 23 dez:** só casal com um reprodutor tem filhos, com comida e vaga reservada. Ver [decisões da Fase 4](#decisões-da-fase-4-23-dez). | Sem reprodutor não começa gravidez. Tirar o ofício preserva a gestação em curso. Duas famílias nunca reservam a mesma vaga. |
| Equilíbrio | A chance de nascer menino acompanha a proporção feminina entre jovens e adultos, limitada a 35–65%. | Testar os dois extremos e o equilíbrio. As probabilidades devem ser 35%, 65% e 50%, respectivamente. |
| Autonomia limitada | Cada livre reavalia necessidades e urgências a cada 3 a 8 s, em momentos diferentes. Reserva uma tarefa antes de sair. | Na falta de comida, um livre ajuda com uma colheita disponível. Uma única tarefa atrai um trabalhador. Se ele travar, a reserva expira. Após a crise, a rotina volta ao normal. |
| Profissão | Soltar no monumento marcado da praça torna o aldeão livre. Mostrar prévia e confirmação visual. | Soltar no restante da praça mantém a profissão. O monumento informa a mudança e libera a tarefa anterior. |
| Tempo livre e coleta por conta própria | (Jean 19 dez) Sem tarefa, o aldeão passeia pela cidade e volta para casa (já no jogo, R4). Se houver árvore ou pedra livre, ele tem uma chance baixa de ir coletar por conta própria, maior quando a profissão combina (lenhador com árvore, pedreiro com pedra). | Sem profissão, a coleta espontânea é rara e não esvazia o tempo livre. Com a profissão certa, a chance sobe de forma visível. Nunca sai sem destino válido nem tira alguém de uma obra convocada. |
| Dia, noite e válvula do tempo livre | (Jean 19 dez) De dia o aldeão sem tarefa passa a maior parte do tempo andando pela cidade (ruas, praça, perto do templo) e a casa é um descanso curto; à noite todos vão para casa. No código, `rotinas.noite` já faz isso: ninguém começa passeio e quem passeia volta. Válvula de segurança: com mais de 60 moradores e quadro acima de 33 ms por 3 s, o limite de passeantes cai para 75% (mínimo 10), voltando para casa primeiro os ociosos mais longe da câmera (sem profissão, quando houver profissões); abaixo de 25 ms o limite sobe 10% a cada 5 s. Nunca interrompe tarefa, obra, entrega ou reza. Limites são constantes `VALVULA_*` em `rotinas.gd`. | O ciclo dia/noite só precisa ligar `noite`. Calibrar os limites da válvula no PC alvo e preferir ociosos sem profissão quando as profissões existirem. |
| Alertas | A praça detalha comida e moradia. Do laranja em diante, um ícone no HUD leva à praça. No vermelho, voltar a 1× uma vez por crise. | Mesmo longe, o jogador vê o risco, a próxima consequência e como agir. Pode acelerar de novo e recarregar sem novo retorno a 1×. |
| Fome no Normal | (Jean, 22 dez) **Ninguém morre de fome e não há game over.** A fome deixa os aldeões cada vez mais lentos: 75% da velocidade e da produtividade com 2 min de fome e 40% com 5 min. Agricultores mantêm o ritmo ao plantar, colher e entregar comida. Nascimentos param. Recuperação gradual depois que o abastecimento volta. Sem perda extra de Fé. Derrota por fome só num futuro modo Desafiador. Mortes por velhice continuam previstas. | Tanto na falta súbita quanto na gradual, reabastecer a tempo evita mortes. Em crise prolongada, a vila permanece jogável e pode se recuperar. |
| Refugiados | Se a recuperação demográfica for inviável, chegam sem recursos após 30 min de jogo nessa condição. Intervalo mínimo de 30 min entre grupos. Chegam sem casa (R13): descansam na praça até surgir vaga. | Pausa e recarga preservam o prazo. Recuperar a capacidade de crescer antes da chegada cancela a ajuda. |

**Em aberto.** A duração do dia foi decidida em 22 dez (20 min, ver [decisões de economia](#decisões-de-economia-da-alpha-22-dez)). Mostrar o consumo em minutos de jogo em 1×. Calibrar limites dos alertas, tempos de fome, frequência de nascimentos, pesos das necessidades, idades mínimas para ordenar as mortes e tamanho dos grupos de refugiados. Ver [crises](#crises-da-alpha) e [simulações de famílias](#famílias-e-autonomia).

**Decidido (Jean, 28 dez).** As missões de Lume e Brasa saíram do jogo; o que fazia sentido virou [marco do Livro](#essência-v1-e-casa-de-ofícios-26-dez). Os dois ficam guardados pra ilha introdutória e pra missões especiais.

## Decisões de economia da Alpha (22 dez)

Jean e GPTÉCO fecharam as sete perguntas da [ideia 15](ideias/15-fase3-fase4-economia.md). Valem para a Fase 3 e a Fase 4 e substituem os números da proposta onde divergem. Todos os valores estão sujeitos ao balanceamento.

| Pergunta | Decisão |
|---|---|
| 1. Dia e estações | Ciclo completo de **20 min** em 1×: amanhecer 2 min, dia 11 min, entardecer 2 min, noite 5 min. Sem estações por enquanto. |
| 2. Custo do campo | **2 madeiras.** Custo baixo para facilitar a produção de comida, a expansão agrícola e a saída de crises alimentares. |
| 3. Meta de 40 | **Adultos e crianças contam igualmente.** Os dois ocupam vaga e comem. Criança não trabalha até virar adulta. O HUD continua com população total e capacidade (ex.: 👥 32/45) e, com o mouse em cima, mostra adultos, crianças e vagas livres. |
| 4. Criança que cresce | **Vira aldeão livre.** Sem herdar a profissão dos pais e sem profissão obrigatória. Pode ajudar a cidade pelas regras de autonomia. |
| 5. Casa de 6 vagas | **Não entra agora.** Casas maiores vêm nas melhorias das construções (2.3 a 2.7). **Desde 27 dez a casa inicial tem 5 vagas por 10 madeiras** (eram 3 por 6). |
| 6. Chuva e fogo na economia | **Chuva sim, desde a agricultura:** beneficia as plantações. **Fogo depois:** destruição de plantações, perda de estoque e dano à produção ficam para uma etapa posterior. O fogo atual continua como está. |
| 7. Fome dos fazendeiros | **Isentos só da queda de produtividade da fome.** Continuam comendo e sofrem as demais consequências. Evita o ciclo em que a falta de comida trava quem produz comida. Conferir nas simulações de equilíbrio. |

**Fase 3 · seis pontos aprovados pelo Jean (22 dez), com os cuidados do GPTÉCO.** Plano em rodadas 3A a 3E na [ideia 15](ideias/15-fase3-fase4-economia.md#plano-da-fase-3-em-rodadas-proposta-do-claude-22-dez-aguardando-o-ok-do-jean).

| Ponto | Decisão |
|---|---|
| Ritmo até 40 | Na Fase 3 só nasce gente com comida no celeiro. A meta de 40 moradores entre 40 e 60 min fica para a Fase 4. |
| Quem planta e colhe | Quem estiver livre, chamado pelo campo como nas obras. **Limite de trabalhadores por campo**, para metade da vila não largar o resto quando o trigo amadurecer. Vira agricultor na Fase 4. |
| Sem comida | Param os nascimentos e aparece um **aviso de escassez**. A lentidão da fome entra na Fase 4 (sem mortes por fome, decisão de 22 dez). |
| Noite | Obras e campos param. Quem está numa entrega **termina antes de ir dormir**. As plantações **continuam crescendo à noite**. |
| Velocidades | Pausa, 1×, 2× e 3× já na 3A. Câmera, mão e interface respondem igual em todas. Atenção ao desempenho e à física em 3×. |
| Ilha inicial | Celeiro pronto com 60 de comida. ~~Três campos do mapa funcionando em estágios diferentes~~ (Jean, 22 dez à noite: saem da partida nova; o jogador constrói os campos). **Futura ilha introdutória:** campos iniciais fixos, sem demolir nem copiar, em estágios diferentes, pra apresentar a agricultura. |

**Medir na 3E (GPTÉCO; primeiros números da 3D no [backlog](backlog.md#entregas-da-alpha)).** Quantos moradores cada campo sustenta e quantos minutos duram os 60 de comida iniciais, para saber se o jogador aprende antes da primeira crise.

**Tamanho dos campos (Jean, 30 dez):** 7 x 7 m, com a mesma safra (35), o mesmo trabalho e as mesmas 4 vagas do campo de 86 m². O cocô do Tutu por perto acelera em 15% o que falta crescer, em até 3 campos ([regras](guia-sistemas.md)). O texto abaixo é o de antes.

**Tamanho dos campos (GPTÉCO, revisão da 3A, 22 dez).** Manter os campos atuais do mapa (~86 m², ~26 de comida por colheita) e dimensionar a economia para **5 a 6 campos aos 40 moradores**, conforme os agricultores e as entregas. A ideia é o jogador precisar ampliar a lavoura durante a partida. Conta com consumo de 0,25 por minuto:

| Campos | 1,5 safra/dia | 2 safras/dia |
|---:|---:|---:|
| 3 | 23 moradores | 31 moradores |
| 4 | 31 moradores | 41 moradores |
| 5 | 39 moradores | 52 moradores |
| 6 | 46 moradores | 62 moradores |

**Decidido na 3E (Jean, 23 dez).** Rendimento do trigo fica em 0,30 por m²: 5 campos no limite para 40 moradores e o sexto de folga. O primeiro campo da partida nasce verde, uma vez só. Amarelo com menos de 10 min de comida e produção insuficiente, vermelho ao acabar, os dois com orientação curta.

**Trigo da Fase 4 (Jean e GPTÉCO, 25 dez; substitui o rendimento e os 5 a 6 campos acima).** 0,40 de comida por m² e quatro vagas por campo (eram três; a quarta foi aprovada pelo Jean na mesma noite, pra dar lugar aos agricultores que sobravam na vila grande). O jogador enfrenta dificuldade por administrar mal a produção, sem transformar metade da ilha em plantação. Meta de 105 a 115% de cobertura com 4 campos e 8 agricultores aos 40. Com gente de sobra no campo a cobertura passa disso, de propósito.

| População | Campos desejáveis |
|---:|---:|
| 16 | 2 |
| 40 | 4 |
| 100 | 10 |
| 300 | 30 |

**Celeiro nas melhorias (ideia do GPTÉCO, 25 dez, pra 2.6 e 2.7).** Depois: três níveis de celeiro. **Ponto aberto:** a ideia era 200, 400 e 800, mas o celeiro comum passou a guardar 500 no mesmo dia (o Jean não quer encher a vila de celeiro). Os três valores precisam ser refeitos com ele quando as melhorias entrarem.

**Rever na Fase 4 (Jean, 23 dez).**

- **Primeira noite.** Hoje a vila que cresce rápido fica de 2 a 6 min sem comida na primeira noite, e isso só segura os nascimentos. Resolver **antes** de ligar a lentidão da fome (75% aos 2 min e 40% aos 5 min).
- **Balanceamento com agricultores.** Os números da 3E valem com os livres indo sozinhos para o campo. Quando o jogador tiver de designar agricultores, repetir as contas. Manter essa dificuldade: campo sem gente designada não rende.
- **Vermelho sem amarelo.** Com campos suficientes não há amarelo, então a comida pode acabar sem aviso antes (todos em broto, por exemplo). Hoje não pesa; com a lentidão, conferir a [regra de design](AGENTS.md#regra-de-design).

**Sono.** O sistema de sono entra com as necessidades individuais na Fase 4. Mexer no horário fica para depois que as consequências do sono funcionarem. Ver [Relógio Solar Divino](ideias/16-relogio-solar-divino.md).

**Ordem de implementação**

| Etapa | Conteúdo |
|---|---|
| Fase 3 | Economia, agricultura, produção de comida e ciclo natural de 20 min |
| Fase 4 | Profissões, autonomia, famílias, crianças, fome, sono e necessidades individuais |
| 2.3 a 2.7 | Melhorias das construções, casas maiores e demais funcionalidades pendentes |
| Balanceamento | Custos, produtividade, duração dos ciclos e crescimento populacional |
| Ilha introdutória | Prólogo e tutorial antes da campanha ([ideia 23](ideias/23-ilha-introdutoria.md)); depois, narrativa e cinemáticas |
| Futuramente | Relógio Solar Divino, mexer no horário, consequências econômicas do fogo e [estações e eventos do clima](ideias/40-estacoes-e-eventos.md) (depois do Alpha) |

**Diretrizes aprovadas pelo Jean**

- Apresentar as mecânicas aos poucos, sem sobrecarregar o jogador iniciante.
- Interface limpa e simples.
- Priorizar informação visual no próprio mundo e nas animações dos aldeões.
- Evitar microgerenciamento obrigatório.
- Liberdade de ação, com consequências naturais para as decisões.
- O jogador sempre tem tempo de perceber e reagir aos problemas da cidade.
- Não aumentar o escopo da Alpha 0.1 sem necessidade. As funcionalidades futuras não atrasam a economia básica.

## Decisões da Fase 4 (23 dez)

**Desenho fechado pelo Jean em 23 dez, com os cuidados do GPTÉCO. A 4A e a 4B entraram na main em 23 dez; cada rodada seguinte espera ele.** Rodadas, contas e detalhes na [ideia 22](ideias/22-plano-fase4.md). Onde divergir do que está em [população, fome e autonomia](#população-fome-e-autonomia-antes-da-22), em [famílias](#famílias-e-autonomia) e nas fases 4 e 5 antigas, vale esta seção. Números sujeitos ao balanceamento.

| Assunto | Decisão |
|---|---|
| Ordem | 4A ofícios, marco, auras e painel → 4B idade, sexo e casa → 4C reprodutor e famílias → 4D fome e avisos → 4E sono → 4F velhice, refugiados e fechamento |
| Ofícios | Agricultor, lenhador, construtor, reprodutor (só a partir da 4C) e livre; **pedreiro desde 26 dez** ([regras](#pedreiro-e-ofícios-automáticos-26-dez)). Soltar no campo, numa árvore (uma basta), na obra ou numa pedra define, e soltar em outro trabalho troca, sem aviso, custo nem espera. Ninguém volta a livre. Prévia antes de soltar. Arremessar nunca muda ofício (Jean, 23 dez à noite) |
| Livre | Carrega material, busca pedra **só quando falta pedreiro (26 dez)**, junta pilhas e desobstrui rua. Ajuda em obra **sem construtor**, um por obra, a 40%. Corta árvore raramente e não planta. Até 4 de trigo maduro por crise de comida. Profissional ocioso ajuda como livre, menos o reprodutor; agricultor e mineiro só carregam, sem erguer (28 dez) |
| Reprodutor | Ofício exclusivo: sem ele, nenhuma gravidez nova. Vale pra homem e mulher, e basta um no casal. Não trabalha; cuida dos filhos, passeia e socializa. Trocar o ofício não interrompe gravidez. Troca o "filho espontâneo" e o "coração que incentiva" de 18 dez; o coração na casa vira só indicador |
| Casal | Soltar um adulto sobre outro, com a mão parada, dá o ofício ao que estava na mão, **seja qual for o sexo do alvo** (Jean, 23 dez à noite). Se o alvo for adulto, solteiro e compatível, forma casal e mantém o ofício dele; senão o reprodutor procura outro par sozinho |
| Começo da campanha | 16 adultos, 8 homens e 8 mulheres, **dois reprodutores**. São de propósito insuficientes pra vitória: administrar o crescimento é parte do jogo |
| Aviso de crescimento | Aparece **antes de a população estagnar**, com tempo de reagir, e diz a causa (falta reprodutor, casa ou comida) |
| Tempos | 1 min pra formar casal, 6 de gravidez, 3 de recuperação, **20 de infância** (Jean, 27 dez; eram 10). Meta de 40 moradores entre 40 e 60 min **Desde 25 dez a recuperação cresce a cada filho da mãe: 3, 5, 8, 12, 17, 23 min** |
| Auras | Cor suave no chão: rosa reprodutor, amarelo agricultor, verde lenhador, azul construtor, livre sem aura. **Só aparece quando precisa (Jean, 23 dez, no lugar de "fraca no resto"):** em todos com o painel do marco aberto e só no aldeão que está na mão; no resto do tempo, nenhuma. Com a mão parada em cima, continua só o nome do ofício. Opção de desligar. Borda clara e um símbolo ou desenho por ofício. Chapéus continuam. Um lote só, sem luz nem partícula por pessoa |
| Mural da vila | O marco da praça é um mural de avisos, sem símbolo nem nada contado por ofício (Jean, 23 dez). Ofício novo não mexe no modelo |
| Ofícios no painel | **Só aparecem os que o jogador já desbloqueou** (Jean, 23 dez). O que falta não aparece nem apagado; entra na lista quando for liberado. Agricultor, lenhador e construtor vêm desde o começo. O que libera cada ofício novo se decide quando ele entrar |
| Idade, sexo e casa (4B) | Criança come, ocupa vaga, conta pra vitória, brinca e não trabalha; em 20 min (um dia inteiro) vira adulto livre. Pode ser pega e arremessada como qualquer um, não tem aura nem ofício e aparece à parte no painel do mural. Casa nova fica vazia até alguém se mudar. Criança nunca mora sem adulto. Nascimento é o da 4C, abaixo |
| Painel do mural | Aba Vila: população, homens, mulheres, crianças, adultos sem ofício e alinhamento; idosos desde a 4F; felicidade entra quando existir (Jean, 23 dez à noite). Aba Ofícios: só quantos há em cada um. **O + saiu do mural em 26 dez** e mora na Casa de Ofícios. Sem − e sem cotas automáticas até 200 moradores; daí em diante a Casa tem o [modo automático](#pedreiro-e-ofícios-automáticos-26-dez) |
| + do reprodutor | O jogo escolhe sozinho um adulto livre e um par compatível, e explica quando não há. **Feito assim na 4C, a confirmar com o Jean:** só o reprodutor precisa ser livre; o par pode ter qualquer ofício e continua trabalhando |
| Praça | Um marco só (o mural), com ofícios, contadores e a cor da crise. Maquetes de comida e moradia depois da Alpha |
| Fome | De noite o consumo continua, mas a penalidade não se agrava. Laranja abaixo de 5 min de comida faltando campo ou agricultor e abaixo de 2 com a produção bastando (Jean, 24 dez, no lugar de "sempre abaixo de 5"). O resto como em [crises](#crises-da-alpha). **Feito na 4D (24 dez)**, inclusive o clique no aviso que leva ao campo com problema ou à praça. **Desde 25 dez nenhum nível aparece na tela (Jean):** só o trigo na Árvore dos Desejos, com menos de 2 min guardados, ou com 10% da capacidade quando isso dá menos de 5 min. |
| Sono | Cansaço pelas horas acordado. Dormir recupera **aos poucos, pelo tempo dormido**: entrar e sair de casa não zera. Noite em casa zera; na praça, só a metade. Cansado boceja e fica um pouco mais lento; exausto **solta todas as reservas de trabalho** e dorme, até de dia. Criança também cansa e dorme, sem atrasar o crescimento. Fome e sono juntos nunca abaixo de 40% (Jean e GPTÉCO, 24 dez). Um dia comum não cansa ninguém. **Feito na 4E (24 dez).** Provisórios: cansado aos 20 min acordado, exausto aos 27,5; ritmo até 85%; quem dorme de dia em casa levanta com 10 min |
| Visual | Mulheres, crianças e idosos simples, feitos em código, trocáveis pela arte do Higgsfield |
| Desempenho | Medir cada rodada e o acumulado contra o fim da Fase 3, com 300 e 1.000 moradores |
| Dificuldade | Números da 4A mantidos (GPTÉCO, 23 dez). **Depois da 4C, repetir a comparação com e sem designar aldeões** (sementes 17, 42 e 93): com reprodução, gravidez e infância a economia muda, e a meta passa a 40 a 60 min. Feito em 24 dez: 58 min seguindo o aviso (1 reprodutor a cada 5 adultos), 48 com 1 a cada 4; só com os 2 do começo, não chega aos 40 |
| Mecânicas liberadas aos poucos | Cada mecânica nova pergunta se está liberada, pra servir à ilha introdutória. Na campanha, tudo ligado |

### Decisões da noite de 23 dez (depois da 4B)

Jean decidiu; o GPTÉCO e o Claude propuseram os números. **Provisório** quer dizer valor de teste, a ajustar.

| Assunto | Decisão do Jean | Provisório ou proposta |
|---|---|---|
| Criança secreta (4C) | Se o jogador ficar com **zero** alternativas de crescer, um ou alguns NPCs geram uma criança. **O jogador nunca é informado** | **Feito na 4C:** só sem nenhum casal possível entre os adultos (sexo, parentesco), nem gravidez ou criança crescendo que resolva. Espera de 3 min de bloqueio seguido, uma por vez, 5 min entre elas, sexo e família que garantam casal futuro, estado no save. Não conta na tela nem por um aviso que se cala ou aparece na hora errada. Refugiados como último recurso (4F) |
| Reprodutor viúvo (4C) | | **Feito:** mantém o ofício e forma outro casal depois de 2 min de luto; se era ele o pai, a gravidez da viúva continua. Soltar um viúvo em cima de alguém forma par na hora, porque a escolha foi do jogador |
| Parentesco (4C) | | **Feito:** pais e filhos, e irmãos por parte de pai ou de mãe, nunca formam casal, mesmo morando em casas diferentes |
| Tempos do casal (4C) | | 1 min até a gravidez, 6 min grávida, 3 de recuperação e mais 1 até a próxima: um filho a cada 10 min no começo. **Com a infância de 20 min (27 dez), dois irmãos pequenos moram juntos com os pais** |
| Nascer sem casa (Jean e GPTÉCO, 25 dez) | Casa deixa de limitar nascimento: o desafio é cuidar de gente demais. Casal sem casa ou em casas separadas também tem filhos, com o dobro pra formar e descansar (gravidez sempre 6 min). Sem penalidade de alinhamento. Criança secreta e refugiados não mudam | **Feito em 25 dez.** Teto escondido de 1000. Criança sem casa crescer 25% mais devagar ficou de fora: a simulação não pediu. Perda de felicidade quando o sistema existir |
| Descanso da mãe (Jean, 25 dez) | Cada filho faz a mãe descansar mais | **Feito em 25 dez:** 3, 5, 8, 12, 17, 23 min e segue, por mãe; uns 6 a 7 filhos na vida, no lugar de 12 |
| Vitória da Alpha (Jean, 25 dez) | 40 moradores **e pelo menos 80% com casa** | **Feito em 25 dez,** com as duas partes no objetivo |
| Crianças (4C) | **Feito:** não rezam; só passeiam e brincam. Arremessar criança pesa mais no alinhamento | |
| Creche e parquinho (depois, sem rodada marcada) | Lugares pras crianças irem | A creche saiu em 28 dez, com [regras próprias](#creche-28-dez); o parquinho segue sem ok |
| Alinhamento | Muito mais lento: **100% só lá pela terceira ilha**, conforme o ritmo do jogador | 30 a 40% na primeira ilha, 60 a 80% na segunda, 90 a 100% na terceira. **Desde 29 dez (Jean) a barra segue como a vila vive:** felicidade acima de 65 puxa pro bem, medo puxa pro mal, até 25% por ilha. Santuário +2% e totem −3%, só os dois primeiros. [Contas](ideias/32-alinhamento-e-rezador.md) |
| Preços em Essência | **Na casa dos milhares no fim; pequenos por enquanto, só pra teste** | 100 de Essência por ilha no teste, 10.000 no final, com ganho e preço subindo juntos e os valores num lugar só. Madeira e pedra seguem na escala atual |
| Casa de Ofícios | Construção que assume o painel de ofícios, liberada com Essência Divina. Antes dela, ofício só na mão | Depois da Fase 4, junto da primeira Essência. 40 de 100 no teste, 4.000 no final. Permite transferir profissional quando não há livre. [Regras da primeira versão](#essência-v1-e-casa-de-ofícios-26-dez) |
| Construção nova | **A que não for básica do começo vai direto pro Livro da Criação**; os custos se regulam com o tempo | |
| Velhice (4F) | Vida adulta de uns 120 min e velhice de 30; mais devagar, fora do ofício pesado, morre em casa. Até 2 jan só se morria de velhice; desde então também de [dano](#vida-mal-e-combate-2-jan) | **Feito em 24 dez.** Adulta 108 a 132 min, velhice 25 a 35, espalhadas. Ritmo de 75% (com fome e sono, nunca abaixo de 40%). Larga lenhador, construtor e reprodutor com um recado; pode ser agricultor. Casal se desfaz se só um envelhece |
| Refugiados (4F) | Só sem nenhuma chance de crescer por 30 min, 30 min entre grupos, sem recursos e sem casa | **Feito em 24 dez.** Grupo de 4 (2 homens e 2 mulheres jovens), a pé. Na prática só quando sobram idosos, ou adultos de um sexo só e sem comida: nos outros casos a criança secreta resolve antes |
| NPCs novos (4F, parte 2) | Refazer os modelos: **homem, mulher, criança e velho** | **Feito em 25 dez.** Os quatro juntos, no mesmo esqueleto e com o mesmo traço, em código (`corpos.gd`): criança em menino e menina, velho nos dois sexos. Barriga em três estágios de 2 min, só de perto |

**Ilha introdutória (Jean, 23 dez).** Ilha 0, O Despertar: prólogo e tutorial dentro do mundo, antes da campanha. Começa com 8 moradores e termina com 10, porque o objetivo é ensinar, não crescer. Entra depois da Fase 4, das construções pendentes da Alpha (2.3 a 2.7) e do balanceamento; narrativa e cinemáticas vêm em seguida. O tutorial precisa explicar o "+12" da barra de cima: é o que está no chão, fora do armazém ou do celeiro, e ainda falta guardar. Conteúdo na [ideia 23](ideias/23-ilha-introdutoria.md).

### Árvore dos Desejos e templo (25 dez)

- A praça começa com a Árvore dos Desejos. O templo virou construção básica, liberada desde o começo, fora do Livro da Criação.
- Fé: templo 0,30 por segundo, santuário e totem 0,18 (0,24 [desde 27 dez](#equilíbrio-da-fé-27-dez)). Sem lugar de oração ninguém reza, e na árvore também não.
- Desejo ignorado mexe pouco no alinhamento e nunca dá prêmio. Regras em [ideias/24](ideias/24-arvore-dos-desejos.md).

- **Medalhão, polimento opcional** (🔵 do GPTÉCO, 27 dez): entre -50% e -70% o contorno da lua mostra um serrilhado pequeno em cima dos raios do sol.

### Equilíbrio da fé (27 dez)

Aprovado pelo Jean em 27 dez. Contas, simulações e pesquisa em [ideias/26](ideias/26-fe.md).

- **Fé parada:** meia por minuto por pessoa, contando até 16 pessoas (8 por minuto no máximo), só até 80.
- **Reza:** templo 0,30 por segundo, santuário e totem 0,24 (eram 0,18). Inteira até 40 moradores; depois cada reza rende `raiz(40 / moradores)`. O total sempre cresce com a vila.
- **Quem reza (Jean, 29 dez):** só quem não tem trabalho: livres, idosos sem ofício e reprodutores. [Contas](ideias/32-alinhamento-e-rezador.md).
- **Cabe guardado:** 120 sem templo, 400 com templo, mais 100 por santuário ou totem, sem máximo.
- Missão (+10) e virar vila ou cidade (+30) entram inteiras, mesmo no limite. Save com mais que o limite não perde nada, só não junta até gastar.
- Milagre que custar mais de 120 passa a exigir templo. O rezador, quando vier, precisa de regra própria: dez deles dariam mais fé que uma vila de 160.

## Progressão e economia

Decisões aprovadas pelo Jean em 18 dez, discutidas entre ele, o GPT e o Claude. Princípio: **planejar grande, implementar pequeno.**

### Ordem geral

**Ordem aprovada para a Alpha 0.1 (revista pelo Jean e pelo GPTÉCO em 22 dez)** · 2.2 (logística e obras) → 2.8 (demolição e realojamento) → **Fase 3** (economia, agricultura, produção de comida e ciclo natural de 20 min) → **Fase 4** (profissões, autonomia, famílias, crianças, fome, sono e necessidades individuais) → **2.3 a 2.7** (vias, melhorias das construções, casas maiores e o que faltar) → **balanceamento** (custos, produtividade, duração dos ciclos e crescimento até 40 moradores). Depois, fora da Alpha: Relógio Solar Divino, mexer no horário, fogo na economia e estações. A numeração identifica o assunto. A ordem de execução segue esta sequência. Detalhes em [decisões de economia](#decisões-de-economia-da-alpha-22-dez).

Na Fase 4, o corte é trabalho do lenhador. Aldeões sem profissão ajudam raramente. Substituir a cota temporária como descrito na 4.2. Jean revisa cada etapa que alterar aldeões, física ou salvamento antes da próxima.

**Próximas etapas (Jean, 26 dez):** praça nova, até a última rodada, e ajuste da fé → **limpeza do backlog** → novidades seguintes.

- **Limpeza do backlog: feita em 27 dez** (13 [bugs raros](backlog.md#bugs-raros-resolver-no-balanceamento), mapas 1 a 4 apagados, só a mão no mundo). Save de antes da praça nova não abre mais, com aviso claro.
- O resto dos bugs raros fica pro balanceamento da Alpha. As 17 sugestões do backlog seguem esperando a decisão do Jean.

| Etapa | Objetivo |
|---|---|
| Alpha 0.1 | Uma ilha divertida e funcional |
| Pós-Alpha | Essência Divina e Livro da Criação completos (a [primeira versão](#essência-v1-e-casa-de-ofícios-26-dez), com a Casa de Ofícios, entrou em 26 dez) |
| Campanha | Várias ilhas e adversários simples |
| Evolução | Criaturas rivais e novas estratégias |
| Acesso Antecipado | Venda na Steam, se estiver pronto |
| Pós-lançamento | Modo Conquista completo, possivelmente como grande atualização gratuita |

### Progressão entre ilhas

O jogador leva para a ilha seguinte os conhecimentos e a Essência, mas precisa reconstruir a infraestrutura local para usá-los. Exemplo: já conhece a Escavadora, mas precisa construir uma oficina e produzir ferramentas antes de usá-la. Assim cada ilha recomeça desafiadora.

### Livro da Criação

**Regra (Jean, 23 dez):** toda construção nova que não seja básica do começo entra direto aqui. A primeira é a Casa de Ofícios ([decisões](#decisões-da-noite-de-23-dez-depois-da-4b)).

O catálogo vira uma árvore de conhecimentos divinos com ramos interligados:

- Prosperidade e agricultura.
- Engenharia e indústria.
- Cultura e admiração.
- Guerra e dominação.
- Natureza e milagres.
- Evolução da criatura.

Começar pequena, com 2 ou 3 itens por ramo. O ramo de Guerra só entra quando existir combate. Cada jogador desenvolve a civilização de um jeito diferente.

### Essência Divina

| Origem | Participação estimada |
|---|---|
| Missões e objetivos principais | 40% |
| Missões secundárias | 20% |
| Descobertas e conquistas | 15% |
| Desenvolvimento da civilização | 25% |

A parte de desenvolvimento depende do alinhamento:

- **Bondoso:** felicidade, prosperidade, admiração e bem-estar.
- **Tirano:** disciplina, produtividade, medo e expansão territorial.
- **Ambos:** crescimento populacional, crença e desenvolvimento tecnológico.

Regras:

- Mesma quantidade total de Essência por ilha nos dois alinhamentos, para nenhum caminho virar o "jeito certo".
- Recompensas únicas por marco ou recorde. Exemplo: chegar a 80% de felicidade pela primeira vez dá Essência; cair e voltar a 80% não dá de novo.
- Nada de geração contínua por tempo.
- No início, só objetivos e marcos comuns (os de "ambos"). Os marcos de cada alinhamento chegam junto com os sistemas de medo, disciplina e território.
- Alternar entre bondade e tirania não paga duas vezes recompensas equivalentes.

### Essência v1 e Casa de Ofícios (26 dez)

Primeira versão, liberada pelo Jean depois da Fase 4. **Dele e do GPTÉCO (23 dez):** 100 de Essência por ilha no teste e 10.000 no final (120 e 12.000 desde 28 dez), marcos únicos e neutros, Casa de Ofícios por 40 (4.000; 60 e 6.000 desde 29 dez), painel só com os ofícios liberados, transferência quando não há livre, ofício só na mão antes dela. O resto é escolha do Claude, aberta a ajuste.

**Marcos da ilha.** Cada um paga uma vez por ilha. Perder e recuperar, ou demolir e refazer, não paga de novo. Nada vem por tempo nem depende do alinhamento.

| Marco | Essência | O que mudou da tabela do GPTÉCO |
|---|---:|---|
| Casa, armazém e celeiro de pé | 5 | Jean e GPTÉCO, 28 dez, no lugar de "primeiro prédio erguido" |
| 3 cargas levadas com a mão pro estoque: árvore ou pedra no armazém, trigo no celeiro | 5 | Jean, 29 dez, no lugar de "plantar 5 árvores", que não ajudava a vila. Só conta o que entrou |
| Primeiro campo de trigo | 5 | |
| Primeira colheita no celeiro, de agricultor ou da mão | 10 | Conta a colheita com a mão |
| Primeiro milagre, chuva ou fogo | 5 | |
| Ensinar o Tutu, com carinho ou tapa, logo depois de um ato dele | 5 | 28 dez |
| Santuário ou totem, um dos dois | 10 | 28 dez. Paga igual pro deus bom e pro mau |
| 20 moradores | 10 | |
| 25 moradores | 15 | |
| 30 moradores | 15 | |
| Virar Cidade: 40 moradores e 80% com casa | 25 | Era só "40 moradores". Segue a vitória de 25 dez, porque casa não limita mais nascimento |
| Camas pra 40 moradores nas casas de pé (era por casa até 28 dez: 5, 12 e 8) | 10 | Continua valendo como o marco de quem cuida da moradia |
| **Total** | **120** | Era 100 até 28 dez |

- **De quem é:** a Essência, os conhecimentos e os marcos cumpridos são do deus, guardados por ilha, e passam pra ilha seguinte.
- **Valores num lugar só:** `godot/essencia.gd`. `ESCALA` multiplica ganho e preço juntos (1 no teste, 100 no final).
- **Save de antes:** ao abrir, recebe uma vez os marcos que a vila já cumpriu. Colheita e milagre não ficavam anotados: vale o que dá pra provar pelo save (vila com 25 ou mais, comida acima da inicial), e o que faltar sai na próxima vez.
- **Livro da Criação:** abre pela Essência no alto da tela ou pela tecla L, com o jogo em pausa. De um lado os marcos da ilha, do outro os conhecimentos. **Abas (Jean, 29 dez):** Construções, Melhorias e Tutu, com o aprendido no fim e uma bolinha onde a Essência já paga algo. Melhoria de prédio que se aprende só aparece depois dele (a Pedreira nível 2 espera a Pedreira). **Só mostra o que já existe**, sem lista de promessas; hoje, a Casa de Ofícios, a estrada de ladrilho, a Pedreira e as três [melhorias](#melhorias-no-livro-28-dez). Aba nova aparece quando tiver o primeiro item.
- **Casa de Ofícios:** 60 de Essência pra aprender (Jean, 29 dez; era 40, e com os marcos novos ela saía aos 4 a 10 min); depois 14 madeiras e 12 pedras (eram 8 até 28 dez), obra de 150 s, uma por cidade, aba Comunidade. O preço fica entre o celeiro (12 e 4) e o templo (20 e 18): é a primeira construção avançada, e quem chega nela já tem vila formada.
- **Painel da Casa:** clicar no prédio pronto. O + dá o ofício a um adulto livre, como o do mural fazia. **Sem ninguém livre, o jogador escolhe de qual ofício sai um**, sem sorteio nem cota. Quem leva carga termina a entrega. Reprodutor continua exigindo par possível, e idoso continua fora do ofício pesado.
- **Mural:** continua com a vila e com quantos há em cada ofício. O + de 25 moradores saiu.
- **Demolir a Casa** tira o painel e mantém o conhecimento: dá pra construir outra sem pagar Essência de novo.

### Obra e construtores (28 dez)

Pedido do Jean: construtor não fica parado na frente de uma casa sem material. Aprovado por ele no mesmo dia.

- **A obra anda com o que chegou.** Vai até a menor proporção entregue entre madeira e pedra: metade da pedra e toda a madeira dão metade do prédio. É a mesma conta em que o canteiro gasta as pilhas e o martelo devolve material. Vale pra prédio novo e reforma; a estrada segue por trecho.
- **Quem entrega, ergue.** O construtor que traz uma carga já trabalha com ela. Os livres seguem carregando.
- **Acabou o material:** ele vai pra outra obra que já dê pra erguer (um construtor em cada, antes de buscar material). Sem nenhuma, busca ele mesmo, primeiro o material que segura a obra.
- **Espera curta:** só fica na obra se a próxima carga está a uns 10 m.
- **Sem construtor na vila**, um livre ergue sozinho, a 40%, quando não há mais o que buscar.
- **Prioridade igual:** o material vai primeiro pra obra mais antiga, então pouca madeira termina uma casa em vez de deixar três pela metade.

### Cópia melhorada, carregadores e barranco (28 dez)

Pedidos do Jean jogando com 135 e 212 moradores, aprovados por ele no mesmo dia.

- **Copiar um prédio melhorado traz ele melhorado.** Nasce pronto numa obra só e custa uns 20% a mais que construir o inicial e reformar: casa popular 17 madeiras (reformando, 14), confortável 17 e 7 pedras (14 e 6), armazém nível 2 36 e 14 (30 e 12). O trabalho é a soma dos dois. Ninguém mora até acabar. Copiar um prédio em obra ou em reforma leva o que ele vai ser. Só vale pro que o deus já aprendeu no Livro. **Desde 2 jan (Jean) o menu Construir também ergue os três direto**, por esse mesmo preço: popular e confortável em Moradia, armazém nível 2 em Armazenamento, cada um logo depois do básico e só depois de aprendido. A Pedreira nível 2 continua só no cinzel. Demolir pronto devolve metade do que ele custou.
- **Agricultor e mineiro à toa carregam material pras obras e não erguem.** Vão além da equipe de construtores, até três por obra. Na estrada, deixam o material no trecho. O agricultor larga quando um campo pede gente: quem só ia buscar volta na hora, quem já leva entrega antes. O mineiro só carrega sem vaga na Pedreira e sem pedra solta. Ofício novo pode entrar na mesma regra.
- **Pouco material enche uma obra de cada vez**, na ordem em que o jogador mandou, e essa ordem vai no save. Obra sem ninguém nela não segura o material das outras.
- **Ninguém escala barranco.** De 40° pra cima, onde a grama vira rocha, o aldeão dá a volta. De 20° a 40° passa, mas prefere o plano. Rua sempre passa. Quem está num pedaço todo cercado ainda desce, e árvore ou pedra na encosta só é buscada quando não há outra.

### Lenha, replantio e pedra (28 dez)

Pedido do Jean ("quase não to precisando de pedreiro e lenhador"), com os números aprovados por ele e pelo GPTÉCO na [ideia 31](ideias/31-lenha-e-pedra.md). O sentido é uma leve importância a mais, sem aviso fixo na tela.

- **Lenha:** ao entardecer, cada casa com gente gasta 2 madeiras dos armazéns. Começa no segundo dia, com o primeiro armazém pronto, e demolir o armazém não desliga. Pilha no chão não conta.
- **A obra vem antes:** ficam 12 madeiras guardadas, além do que já está reservado e do que a bandeira segura.
- **Faltou, a vez roda:** na noite seguinte recebem primeiro as que ficaram sem.
- **Casa no frio:** quem dorme nela recupera 65% do cansaço. A janela fica apagada, a dica da casa diz que está sem lenha (a vazia não diz) e o mural conta quantas são. Quando a lenha volta, a luz sobe devagar no anoitecer.
- **Dica do armazém:** uma linha com o que falta pras obras e outra com a lenha da noite.
- **O lenhador replanta** uma igual onde derrubou uma adulta, ou ali perto, e se abaixa pra plantar. Mão, Tutu e livres não replantam.
- **O Tutu descansa 110 s** entre uma entrega e outra (eram 220 até 29 dez, quando ele passou a viver à toa e a trazer menos madeira por dia).
- **Quem não é mineiro busca pedra solta um por vez, a cada 90 s**, como já era na árvore. Levar pedra do armazém pra obra não tem limite.
- **Custos de pedra:** templo 18 (eram 12), Casa de Ofícios 12 (eram 8), creche 6 (eram 4). Confortável segue em 6.
- **Pedreira nível 2** (desenho do GPTÉCO): 15 de Essência no Livro, depois da Pedreira de pé 30 madeiras, 12 pedras e 120 s de obra, com os quatro trabalhando enquanto isso. **Oito vagas e três blocos por viagem** (eram dois até 1 jan), 85 s por bloco, uns 70 por dia. Com lugar pra um bloco só no armazém, o mineiro leva um; de noite entrega o que tiver. Na hora da troca, quem está cortando sai e volta pro lugar novo, e o bloco pela metade se perde. De noite acendem os dois lampiões da entrada.

### Melhorias no Livro (28 dez)

Pedido do Jean, com os números aprovados pelo GPTÉCO.

- **Armazém nível 2:** pelo [modo Melhorias](#modo-melhorias-29-dez), no lugar do inicial. De 100 madeiras e 50 pedras pra 250 e 150, por 20 madeiras e 8 pedras (eram 15 pedras até 28 dez; GPTÉCO e Jean). Um nível só. Ele recebe e entrega durante a obra, e nada do estoque se perde. Desenho do GPTÉCO: duas pilhas de cada material na frente, que enchem de fora pra dentro, com duas camadas cheias a mais na base que as comuns (6 no total, na mesma largura), e janelas que acendem de noite.
- **No Livro, 15 de Essência cada:** casa popular, casa confortável e armazém nível 2, separados. Sem aprender, o prédio não brilha com o cinzel; na casa, só vale o caminho aprendido.
- **Os preços do Livro vão mudar mais pra frente**, no balanceamento geral (Jean, 28 dez: "Pode deixar esse preço por enquanto").
- **A conta de hoje:** tudo junto custa 160 com a creche, e a ilha rende 100 (75 até a vitória e 25 com ela). Vencer não depende de nada do Livro. Mas quem gastar mais de 60 em outras coisas só chega na Casa de Ofícios (40) na ilha seguinte.
- Números da simulação no [histórico](historico.md#armazém-nível-2-e-as-casas-no-livro-28-dez).

### Modo Melhorias (29 dez)

Ideia do Jean, fechada com o GPTÉCO, no lugar da janela que abria em cada prédio. O cinzel é desenho do GPTÉCO.

- **Botão Melhorias** na barra, só depois da primeira melhoria aprendida no Livro. A mão pega o cinzel, como pega o martelo; direito, Esc ou o botão guardam. Construir, demolir e milagre tiram ele da mão.
- **Quem dá pra melhorar ganha um contorno turquesa** (#42E0C4), suave, mais forte debaixo da mão, sem pintar o prédio. Em reforma, no máximo ou sem ter aprendido, nada. Vale fora da área de influência.
- **Um clique começa na hora,** sem janela, e o cinzel fica na mão. Material faltando não impede.
- **Casa com os dois caminhos:** uma faixa pequena com Popular e Confortável. Na primeira vez nada vem escolhido, e clicar só chama atenção pra ela. Depois a escolha vale até trocar e vai na partida.
- **Com a mão em cima:** uma linha com o que muda e o custo, e o prédio melhorado meio transparente no lugar do atual. É só desenho.
- **Cancelar reforma,** ao clicar numa em andamento, do lado de Priorizar: devolve todo o material que chegou e perde só o trabalho. Obra nova continua com o martelo.
- Vale pra toda melhoria que vier, sem código novo.

### Creche (28 dez)

Aprovada pelo Jean com o GPTÉCO, que desenhou o prédio. Só ajuda, não castiga ninguém.

- **Construção:** 15 de Essência no Livro, 12 madeiras e 6 pedras, quantas quiser por vila. Cuidador automático. Igual pro deus bom e pro mau.
- **Vagas:** 10. A criança vai pra creche mais perto com vaga, a até 30 m da casa dela e com caminho. As mais novas entram primeiro nas vagas livres; quem já tem fica até crescer ou mudar pra longe, e um bebê novo não tira ninguém.
- **Quem cuida (1 jan)** é um idoso sem ofício ou, na falta dele, um adulto livre, inclusive o último. Cada creche com matrícula reserva uma pessoa antes de distribuir ofícios. Não entram crianças nem quem estiver de partida. O cuidador aparece separado dos livres, sem controles no painel.
- O pátio abre quando o cuidador chega. Sem ele, as crianças voltam e mantêm as vagas. A troca voluntária de adulto por idoso espera a noite. Pegar na mão ou dar ofício libera o posto para outra pessoa e impede a volta de quem saiu naquele dia.
- **Sem casa:** não ganha vaga (escolha do Claude: a creche é do bairro). Quem perde a casa mantém a que tinha.
- **Rotina:** de dia no pátio, de noite em casa. Mão, arremesso, medo, fogo, sono e Tutu vêm antes.
- **Mãe:** o descanso que sobra depois da felicidade cai 30%. Um desconto por parto, se o recém-nascido ou um irmão tem vaga. Vaga que vem depois vale uma vez, sobre o que ainda falta. O minuto de formar o casal e os 6 min de gravidez não mudam. De dia precisa de cuidador no pátio, à noite basta ter responsável. Fechar não desfaz o desconto. Demolir e refazer não vale de novo.
- **Dica:** vagas ocupadas, fila e situação do cuidador. Sem ninguém disponível para as crianças matriculadas, mostra “Fechada: ninguém livre pra cuidar”.
- **Fora:** criança crescendo mais rápido, mãe rendendo menos sem creche, "famílias beneficiadas" na dica, dez gestos diferentes (são quatro: palmas, dançar, pular e apontar).
- Números no [histórico](historico.md#creche-28-dez).

#### Revisão de arte das construções

Anotado em 28 dez. **Trocada em 30 dez pelo [visual florestal](#visual-florestal);** as ideias abaixo ficam como registro.

- **Por quê:** o Jean achou a creche "meio deslocada" no mundo de fantasia, e GPTÉCO e Claude concordaram. A casa combina com as vizinhas; o pátio, com cores vivas e lisas, parece uma escolinha de hoje.
- **Ordem:** primeiro um guia de estilo com umas 5 referências. Depois, a revisão de todas as construções juntas, inclusive as já aprovadas, com a creche na frente da fila.
- **Ideias pra creche, do GPTÉCO e do Claude:** cerca baixa de pedra com trepadeiras e flores; pilares de madeira trabalhada e arcos de pedra; telhado de barro levemente irregular; cata-vento de madeira, bronze e tecido envelhecido; bandeirinhas menos saturadas; chão de mosaico de pedra, como o medalhão da praça; brinquedos de madeira e tecido, talvez um Tutu no lugar do cavalo.
- **Sem pergolado:** a vila é vista de cima, e ele taparia as crianças brincando.
- **Corpos dos aldeões:** no gesto da colheita o braço entra no corpo. Acertar quando os corpos forem refeitos.

### Estrada de terra e de ladrilho (27 dez)

**Só ladrilho (Jean, 1 jan).** A estrada de terra está desligada, não apagada: o desenho e as regras dela ficam guardados, e o jogador não cria terra de jeito nenhum.

| | Ladrilho | Terra (desligada) |
|---|---|---|
| Quando | Desde o começo, sem aprender nada | |
| Custo | 1 pedra a cada 5 m | 1 madeira a cada 5 m |
| Passo dos aldeões | +40% (Jean; a proposta era 50%) | +20% |

- **Um jeito só de fazer:** com a mão vazia, arrastar da praça ou de uma rua pronta ou em obra. Saiu do menu Construir, que ficou com cinco abas, e do Livro da Criação. Pro jogador o nome é só "Estrada".
- **Dica:** depois de plantar, o canto diz de onde ela sai, até a primeira estrada ou o fim do primeiro dia.
- **As quatro do começo** nascem de ladrilho, de graça, e nunca devolvem pedra: nem cortadas no meio, nem emendadas, nem depois do save.
- **A praça** continua dando 25%, como antes.
- **Pedreiro:** a estrada pedida conta como pedra que falta.
- **Essência:** o Livro tem 30 a menos onde gastar. Os outros preços não mudaram; o Jean vai rebalancear.
- **Guardado pra quando a terra voltar:** a troca de terra por ladrilho por cima da rua pronta e a regra de que ladrilho não emenda em terra (o jogo recusa e diz pra trocar primeiro).
- **Prédio antes da rua (Jean, 1 jan):** prédio ou melhoria esperando pedra que ninguém está trazendo vem primeiro, também o pedido depois dela; a rua fica com o que sobra. O que já saiu pra rua segue viagem. A bandeira continua na frente de tudo, e prédio sem caminho não segura a pedra de ninguém.
- **Medido (1 jan):** com 115 m de rua pedidos no minuto zero, o primeiro celeiro sai aos 2,7 a 3,6 min (com a terra, 3,9 a 4,7; só com o ladrilho, 5,3 a 6,0) e os 25 moradores na mesma hora ([tabela](historico.md#prédio-pega-pedra-antes-da-rua-1-jan)). A rua é que espera: pronta aos 6,2 a 7,7 min.

### Automático pela necessidade (28 dez)

Jean: "eu acho que tinha que se adequar sozinho". Desenho dele com o GPTÉCO e o Claude, aprovado em 28 dez. [Simulação](historico.md#automático-pela-necessidade-e-bandeira-28-dez).

**A vila decide pelo que falta.** Cada ofício diz quantos ela garante primeiro e quantos têm serviço de verdade; com pouca gente, primeiro o garantido de cada um, depois o resto na proporção do que falta.

| Ofício | Garante | Até |
|---|---|---|
| Agricultor | 2 por campo com caminho (menos, se há campo demais pra vila) | As vagas dos campos, conforme a comida guardada aperta ou a vila passa do que os campos sustentam com 2 |
| Lenhador | 1 | O que falta pras obras e pra lenha da noite, mais meio armazém, 6 madeiras por pessoa, e nunca mais que as árvores |
| Mineiro | 1 | O mesmo com a pedra (80% do armazém), nas pedras soltas e em 2 por vaga da Pedreira, 16 no nível 2 (enquanto um leva a pedra, o outro bate) |
| Construtor | 2 | As vagas das obras que têm como andar, até 20% dos adultos; sem obra, 4% de prontidão |

- **Obra parada por falta de material não chama construtor.**
- **Sai gente de ofício:** só o que passou do maior número pedido nos últimos 3 min (no campo, 8, pra esperar a colheita seguinte), quem está lá há 3 min ou mais, à toa ou a caminho, e até 3 a cada 10 s. Quem tem carga entrega antes. Sem lugar que precise, vira livre e ajuda.
- **De noite nada muda**, e a noite não conta nesses minutos.
- **Comida acabando** (menos de 1 min) com campo chamando: o reforço vem na hora, de qualquer ofício.
- **Quem o jogador põe num ofício, com a mão ou no painel, fica nele por um dia.** Permanente faria o automático perder a margem com o tempo.
- **A comida se mede pelo que cabe nos celeiros:** com 212 moradores e um celeiro, cheio dá 9,4 min. A meta é 10 min ou 60% do que cabe, o que for menor.
- **Crescimento da população** à parte: Manual (padrão) não põe nem tira reprodutor. Automático vai até um a cada três adultos, só formando casal novo, enquanto os campos aguentam mais gente.
- **Freio do reprodutor:** para com menos de 10 min ou 35% do que cabe, volta com 15 min ou 60%. Com 15 fixos, a vila de um celeiro só travava pra sempre.
- **Tela:** ligar, crescimento, uma frase com a prioridade e o que mais trava, e o botão pros números. Sem lista de avisos.
- Igual pro deus bom e o mau. Demolir a Casa para o modo; outra continua de onde estava.
- Ofício novo entra com uma função em `automatico.regras`; sem ela, o automático não mexe nele.
- **Negado:** obra essencial ganhar prioridade sozinha na crise, e lista de diagnósticos.

**Bandeira de prioridade na obra**

- Clique curto numa obra, reforma ou estrada em andamento → "Priorizar esta construção". Uma por vez; outra tira a anterior; clicar nela de novo cancela; pronta ou demolida, volta a ordem normal. Nenhuma obra ganha prioridade sozinha.
- Ela recebe antes o material e a gente que ficar livre, e **o que ela ainda precisa fica guardado no armazém pra ela**. Entrega já começada termina. Se ninguém consegue chegar nela, o material volta pras outras.
- Bandeirinha dourada provisória no canto do lote; o desenho definitivo é do GPTÉCO.

**Armazém:** a dica ganha uma linha com quanto falta de madeira e de pedra pras obras abertas, só quando falta.

### Reza na varanda do templo (31 dez)

Ideia do Jean: rezar em cima da estrutura, em roda, na parte de fora, com lugar limitado. "Quem couber vai fora, e quem não couber entra la dentro."

- Cabem 18 no desenho de hoje: três em cada vão das diagonais, dois nos dos lados e no de trás; o da frente fica livre pra porta.
- Dentro ninguém aparece, e a fé é a mesma. Ritmo de fé medido com 30 e 90 livres: uns 10% acima do de antes, porque a caminhada ficou mais curta.
- Quem está lá sai pelos degraus ou pela porta: fim da reza, noite, trabalho novo ou demolição.

### Cama da noite (31 dez)

Ideia do Jean ("se a gente não deixasse casas fixas?"), fechada no "Meio-termo": na cidade grande, quem trabalhava longe chegava em casa quando já era dia.

- Casal, grávida, criança e quem cuida dela mantêm a casa da família, com a cama guardada.
- Os outros dormem na cama livre mais perto de onde estão ao anoitecer, e ficam nela até acordar. A casa deles continua a mesma.
- Quem é do casal e ficou a mais de 90 m de casa dorme perto só naquela noite, se alguém ficar com as crianças.
- Quem não tem casa continua na praça.
- Simulado com 300 moradores espalhados até 50 m da praça: metade dormindo em 15 s (eram 45) e o último em 68 s (eram 89).

### Pedreiro e ofícios automáticos (26 dez)

Pedido do Jean. O 45/15/10 da conversa era só exemplo de proporção.

**Pedreiro** (desde 28 dez o jogador lê **mineiro**; pedido do Jean, porque pedreiro é quem constrói casa. Na chave interna, no save e nestes documentos continua `pedreiro`, e o prédio, Pedreira)

- Existe desde o começo. Soltar o aldeão numa pedra, com a mão parada, dá o ofício, como o lenhador na árvore. As regras são as dos outros: trocável, sem aviso, prévia antes de soltar, arremesso não muda, idoso larga.
- **Vaga fixa na Pedreira (Jean, 31 dez):** pronta, ela se enche sozinha, e o mineiro só sai da vaga mudando de ofício ou morrendo. Um fica sempre de fora ("Deixa 1 fora"); sem pedra solta, ele ajuda nela se houver vaga.
- Junta pilha de pedra e quebra as pedras soltas da ilha. Sem pedra ou sem vaga no armazém, ajuda como livre.
- **O livre só busca pedra quando falta pedreiro, um por vez e a cada 90 s** (28 dez): a vila não tem nenhum, ou há menos guardado do que as obras ainda pedem mais uma reserva de 12. Sem a reserva, dar o ofício a um só deixaria a vila com menos pedra do que sem pedreiro.
- **A partida nova começa com 1 pedreiro** (Jean, 27 dez), tirado dos livres: 3 agricultores, 3 lenhadores, 3 construtores, 2 reprodutores, 1 pedreiro e 4 livres. Como já há pedreiro, os livres só buscam pedra abaixo da reserva desde o primeiro minuto: a vila junta bem menos (53 no lugar de 193 aos 50 min), sem obra nenhuma esperando por ela.
- Lenço azulado na cabeça, aura cinza em hexágono.

**Modo automático da Casa de Ofícios**

- **Libera quando a cidade, com a Casa de pé, chega a 100 moradores** (crianças contam; eram 200, o Jean baixou em 26 dez). Antes disso a aba nem aparece. Se a cidade encolher depois, continua liberado.
- Desde 28 dez à noite ele decide sozinho: [regras](#automático-pela-necessidade-28-dez). As porcentagens saíram.

**Mais pedra no começo**

- Partida nova com 17 pedras de 20 (340 unidades): as 6 da cena, 6 a mais de 26 dez e 5 de 29 dez (Jean). As novas ficam a uns 40 a 60 m do centro, em volta da vila toda, fora da região de plantar da praça nova. Save antigo não muda. O kit de 16 pedras da praça nova continua o mesmo.

### Rodada da família (27 dez)

Aprovado pelo Jean com o GPTÉCO. Números da [simulação](historico.md#rodada-da-família-27-dez).

- **Casa inicial:** 5 vagas por 10 madeiras (2 por morador, como antes). Popular e confortável ficam pra rodada das casas.
- **Infância de 20 min**, um dia inteiro. A vida adulta e a velhice não mudam.
- **Aviso de crescimento:** 1 reprodutor a cada 3 adultos (eram 4). É o que devolve os 40 moradores pra dentro da meta de 40 a 60 min.
- **Refugiados** chegam com 5 a 25 min de vida adulta, contados depois da infância.
- **Marco de Essência das casas:** 8 de pé (eram 12). Sai na mesma hora de antes.
- **Quem mora com quem:** um casal com filhos por casa, sempre que houver outra. Dois na mesma casa se separam, e o que sai leva os filhos que moram ali. A criança que nasceu longe volta pros pais; com a casa deles cheia, troca de lugar com um adulto avulso. Ninguém perde a cama nessas trocas.

### Mata que rebrota (27 dez)

Aprovado pelo Jean com o GPTÉCO. Código em `godot/mata.gd`, com todos os números no topo.

**Árvores**

- 60 na ilha 1: 36 pinheiros (10 de madeira), 12 comuns (16), 5 grandes (16) e 7 frutíferas (12). Total de 716.
- **Muda leva 10 min pra crescer**, e a madeira acompanha o tamanho. Arrancada, no ar ou pegando fogo, ela não cresce.
- **Teto de 80 nesta ilha, proporcional à área nas próximas.** No teto ninguém solta semente e a chuva não faz muda.
- **Rebrota:** cada adulta solta uma semente a cada 4,5 dias (90 min), a até 10 m dela, longe de lote, campo, praça e rua. Nasce do tipo que mais falta entre os que ainda existem; sem lugar em volta da mãe, tenta o tipo seguinte. **Sem nenhuma adulta não rebrota:** aí só a chuva.
- **Chuva:** até 2 mudas por chuva, do tipo da adulta mais perto, e adianta 3 min das mudas molhadas. Duas chuvas juntas no mesmo lugar valem uma.

**Frutíferas** (frutas desligadas em 29 dez)

- **O Jean mandou desligar:** "tá mais me atrapalhando do que ajudando". As 7 árvores ficam e são árvore comum: a mão pega direto, lenhador e Tutu cortam junto com as outras. A função fica guardada e volta se um dia fizer sentido. As regras abaixo valem só com ela ligada.
- 2 de comida a cada 10 min, com as frutas à mostra na copa. Quem colhe é o aldeão sem ofício (idoso também) ou a mão. Vale como comida colhida, mas não paga a primeira colheita.
- Na mão, o primeiro clique tira as frutas e o seguinte pega a árvore.

**Quem corta e entrega**

- **Mão e Tutu entregam tudo o que resta na árvore ou na pedra**; o que não cabe vira pilha de até 16.
- O Tutu descansa depois de cada entrega ([lenha](#lenha-replantio-e-pedra-28-dez)) e só busca árvore que cabe inteira. Traz por minuto quase o mesmo de antes.
- Dando fruta, o lenhador deixa as frutíferas por último enquanto houver outra adulta. **Muda ninguém corta** (28 dez).

O milagre da floresta fica pra depois e precisa de uma vantagem sobre a chuva.

**Pedreira** (28 dez, com o modelo do GPTÉCO; na main com o ok do Jean)

- Construção do Livro da Criação, 30 de Essência. 20 madeiras e nenhuma pedra, pra vila sem pedra conseguir erguer. Uma por cidade.
- **Até 4 pedreiros.** Soltar o aldeão nela dá o ofício, e ele passa a preferir aquela. Pedreiro sem pedra solta por perto ocupa vaga livre sozinho. Livre não trabalha nela.
- **Pedra sem fim, aos poucos:** 50 s por bloco (na pedra solta são 2 s), levado de um em um pro armazém. **Com as 4 vagas cheias, uns 45 por dia** (Jean, 1 jan; eram 2 min e uns 20 desde 26 dez); no nível 2, com 8, **uns 70**. Setenta é o alvo, não o mínimo: 100 é demais. Vale com ela perto do armazém; a 25 m cai pra 36 e 65, a 40 m pra 28 e 64. Os mesmos 4 nas pedras soltas tiram de 125 a 160: a solta continua valendo mais enquanto houver.
- **Preço bem mais alto no Livro só no balanceamento geral**, quando houver mais ilhas e missões dando Essência (Jean, 28 dez). Sem trava por pedra restante.
- **Melhoria:** [Pedreira nível 2](#lenha-replantio-e-pedra-28-dez) (28 dez).
- **Só pro futuro, sem aprovação ainda** (GPTÉCO, 28 dez): barulho e poeira baixando a felicidade de quem mora perto, e a quantidade de blocos empilhados variando com a atividade dos pedreiros.
- Para de noite. Com o armazém cheio, os pedreiros também param, sem largar pilha, e ajudam como os livres. O recurso é um dado de cada pedreira (hoje só pedra): **quando os minérios entrarem (4.8 a 4.10), ela pode mudar** (Jean, 26 dez).

### Praça nova e começo do zero (26 dez)

Regras fechadas: o Jean decidiu, o GPTÉCO aprovou com ajustes que o Jean trouxe. O estudo, as medidas e as cinco rodadas estão na [ideia 25](ideias/25-praca-nova.md). **As cinco rodadas estão prontas** e na main, aprovadas pelo GPTÉCO.

**Plantar a árvore**

- Partida nova começa com a semente da Árvore dos Desejos na mão. Onde ela é plantada vira o centro da vila.
- Ela só pode ser plantada numa **região fixa de 40 m de diâmetro**, em toda ilha. Antes de plantar, o jogador vê a **prévia da praça** no chão.
- **A praça tem de caber inteira na região**, então a árvore anda até 11 m pra cada lado do meio. Na ilha 1 o meio é o centro de sempre (Jean, 27 dez).
- **A região é marcada por uma auréola verde no chão** (Jean, 27 dez), que aparece com a semente na mão e some ao plantar. A prévia do calçamento é verde onde vale e vermelha, com o motivo, onde não dá.
- **Clique curto planta**, e não tem volta. Arrastar puxa o mapa.
- **Antes de plantar não existe save:** fechar o jogo é recomeçar dali. Ao plantar, grava na hora.
- **Qualquer ponto da região tem de dar terreno pra vila crescer.** Cada ilha é testada antes de entrar no jogo.
- **Até plantar, o mundo espera:** moradores sentados no chão, o dia não escurece, ninguém sente fome e nada anda.
- **Saves antigos ficam com a praça de hoje.**

**A praça**

- Redonda, de 18 m, com calçamento irregular emendado na grama. Ao plantar, o jogador escolhe o desenho das ruas que nascem com ela, prontas e de graça (Jean, 1 jan): Círculo, quatro saídas e um anel; Cruz, quatro saídas até a borda da área, e mais uns metros de graça pra puxar; Livre, nenhuma, com mais metros de graça. A estrada sai de qualquer direção. Com a mão vazia, puxa-se de uma faixa na beira (3 m pra dentro, 1,5 m pra fora), que acende debaixo da mão.
- A base de pedra da árvore sai. O resto do modelo fica igual.
- O mosaico acompanha o alinhamento: metade ouro, metade turquesa em zero; no bem o ouro toma a faixa e acende; no mal ela vira pedra negra com um fio de brasa. As oito folhas da arte florestal ficaram um dia e o Jean preferiu estas.
- **Assinatura visual do começo de cada ilha:** a semente faz a árvore crescer do chão, as raízes aparecem e o calçamento surge em volta. Dura 6 s e um clique pula. O dia só anda depois, e a partida já fica gravada no clique que planta.
- **A estrada usa a pedra da praça**, com uma fileira de pedras inteiras na beira.

**Começar do zero**

- **Nada nasce pronto:** nem casa, nem armazém, nem celeiro. Poço e mural são postos pelo jogador.
- **Kit de toda ilha:** 60 madeiras, 16 pedras e 100 de comida, em pilhas que aparecem com a árvore. **Ficam lá até serem gastas**, e o jogador escolhe em quê.
- **Ofícios:** 12 com profissão (1 pedreiro desde 27 dez) e 4 livres (`oficios.repartir`). Na **ilha tutorial, todos começam livres**, pra ensinar.
- **Primeira noite:** cansaço normal. Dormir na praça já é a consequência.
- **Árvore dos Desejos:** um dia de carência antes do primeiro pedido.
- **Poço e mural:** de graça, um de cada por vila. Sem eles tudo funciona; o mural é onde se vê a conta dos ofícios.
- **Primeiro objetivo:** casa, armazém e celeiro, em qualquer ordem, são um marco do Livro (29 dez; antes era o Lume que pedia).
- **Essência:** o marco das casas pede 12 em vez de 5. Antes as 7 do começo não contavam, e a Casa de Ofícios viria aos 9 min em vez de 25.

**O começo não pode travar** (exigência da rodada 3, cada linha com teste):

- Sem armazém, o lenhador corta e deixa a madeira em pilha no chão.
- Sem celeiro, o agricultor colhe e deixa a comida em pilha no chão.
- A comida inicial conta pra gravidez, pra fome e pros desejos.
- **Com o celeiro pronto, só a comida do kit vale direto no chão.** Trigo produzido precisa ser entregue. O save identifica as pilhas do kit (26 dez, revisão da rodada 1).
- Quem gastar a madeira toda antes do armazém ainda consegue seguir a partida.
- O último celeiro demolido devolve a comida em pilhas, já como colhida (27 dez).

### Deus e cidades

Preparar desde já os sistemas para várias cidades, implementando só o necessário para os sistemas atuais.

| Pertence ao deus | Pertence a cada cidade |
|---|---|
| Essência Divina | Identificador e dono |
| Conhecimentos desbloqueados | População e moradias |
| Alinhamento moral | Estoques e produção |
| Milagres aprendidos | Felicidade e medo |
| Evolução e aprendizado do Tutu | Território e infraestrutura |
| | Necessidades individuais dos moradores |

O Modo Conquista ([Fase 9](#fase-9--conquista-guerras-e-ilhas)) usa essa estrutura. A primeira etapa está no [backlog](backlog.md#alpha-01). **T1 feita em 19 dez:** `godot/cidade.gd` (id `avora-1`, dono `jogador`) e `godot/deus.gd`; save versão 2 com `deus` e `cidades`.

## Equivalência com a numeração antiga

| Fase | Entrega | Correspondência com o plano de 15 dez |
|---|---|---|
| 2 | Construção, estradas, reformas e demolição | Obras 2.4 e circulação 2.6 |
| 3 | Construções e objetos por categoria | Estruturas das antigas 2.1, 2.5 e 3.1 a 3.4 |
| 4 | Agricultura, mineração, economia e profissões | Trigo 2.1, comida 2.2, profissões 2.3, pesca 2.5 e produção 3.1 e 3.2 |
| 5 | Reprodução, envelhecimento e famílias | Parte familiar da antiga 2.3 |
| 6 | Rotinas sociais e uso dos objetos | Convívio da antiga 3.4 |
| 7 | Memórias e personalidade do Tutu | Novo |
| 8 | Felicidade, medo e cultura | Efeitos sociais e antiga proposta de sociedade e política |
| 9 | Conquista, guerras e ilhas | Antiga Fase 4 |

## Fase 2 — Sistema modular de construções

- [x] 2.1 · Sistema modular entregue. Ver [histórico](historico.md) e checklist da Alpha para a conferência manual.
- [x] 2.2 **Obras e logística.** Frete por rota, reserva da quantidade disponível, entrega manual e consumo visível. A obra pausa sem material ou equipe. Fundação até 20%, paredes até 80% e acabamento até 100%. Ver [armazéns](#armazéns-na-22).
- **2.2.7 · Calibração aprovada pelo Jean.** Em 1×, cada construtor soma um segundo de trabalho por segundo. Equipe máxima de três. Valores abaixo excluem deslocamento e entregas. Permanecem os custos, as cargas de 4 madeiras ou 3 pedras, os armazéns de 100/50 e o limite de corte `max(2, floor(população/10))`.

| Obra | Madeira | Pedra | Trabalho em segundos | Com três no posto |
|---|---:|---:|---:|---:|
| Casa | 6 | 0 | 45 | 15 s |
| Santuário | 8 | 4 | 120 | 40 s |
| Totem | 6 | 6 | 90 | 30 s |
| Armazém | 10 | 4 | 120 | 40 s |

Estrada mantém 1 madeira e 1,5 s de trabalho por trecho de 5 m. **Metas cumpridas nas três sementes.** Novo jogo começa com 16 moradores em 21 vagas. A meta é chegar a 40 entre 9 e 13 minutos em 1×. A falta de madeira disponível deve ficar abaixo de 15% dos passos com obra aberta. Os resultados foram de 10min01s a 10min21s e de 5,30% a 9,28%. A espera total inclui transporte e é apenas informativa. O ritmo mais lento fica para a Fase 4, com alimentação e reprodução. [Resultados](historico.md#227--ritmo-das-obras).

- [x] 2.3 **Estrada de terra desde o início, ladrilho no Livro** (Jean, 27 dez) · Terra: 1 madeira a cada 5 m, +20%. Ladrilho: 1 pedra a cada 5 m, +40% (era +50% no plano), 30 de Essência. Troca por cima da rua pronta. **Desde 1 jan, só ladrilho, desde o começo.** Falta o Jean jogar. [Regras](#estrada-de-terra-e-de-ladrilho-27-dez).
- [ ] 2.4 Reduzir a caminhada de 1,70 para 1,45 m/s na grama. Esperado 1,74 m/s na terra e cerca de 2,03 m/s no ladrilho. Ajustar a ida à oração na mesma proporção, sincronizar a passada e manter a fuga a 5 m/s.
- [x] 2.5 (antecipada na R11) · Aldeões preferem ruas prontas e a praça para coleta, construção, entregas e passeios. Podem sair pela grama para chegar ao destino ou evitar uma volta desproporcional. Conferir em jogo as curvas e a preferência quando houver pavimentação.
- [ ] 2.6 **Reforma ou obra nova.** Construir diretamente qualquer modelo liberado, manter bairros antigos ou reformar com construtores e economia de materiais. Permitir visualizar o espaço de futuras ampliações ao posicionar. Mostrar em vermelho o lote inválido e destacar os obstáculos. Testar a ampliação vertical de casa melhorada para sobrado entre vizinhos colados.
- [ ] 2.7 **Efeitos das reformas.** Conferir avisos de lotação e a distribuição dos moradores ao trocar de modelo. Efeitos de felicidade e gestação dependem das fases correspondentes.
- [ ] 2.8 **Demolição e realojamento (antecipada).** Decisões do Jean em 21 dez: sem equipe de demolição, o prédio afunda no chão com uma animação curta e a sobra fica no lote em pilhas; 100/75/50% arredondando para baixo; estoque do armazém vai para o chão; santuário e totem desfazem o alinhamento; estrada que deixa casas sem acesso é permitida com aviso; o martelo sempre confirma e é o único jeito de tirar obras e prédios (a tecla Delete saiu). Templo, depósito inicial e poço não são demolidos. Texto original: Martelo para construções do jogador e trechos individuais de estrada. Destacar em vermelho, mostrar materiais recuperáveis e pedir confirmação. Exibir desmoronamento, poeira e entulho. Recuperar 100% do reservado em projeto sem início, 75% do aplicado em obra parcial e 50% em obra pronta ou estrada. Evitar crédito em dobro de material ainda no depósito. Avisar quantos ficarão sem vaga antes de demolir. Redistribuir conforme vagas livres e aplicar perda de felicidade a quem permanecer sem teto até encontrar casa. Testar seis moradores com apenas duas vagas disponíveis e conferir as reservas de gestação.

Aproveitar a coleta e as equipes de obra atuais até a especialização da Fase 4. Nesta fase, testar a reforma com dois modelos compatíveis. A Fase 3 amplia o catálogo. Validar reservas de gestação na Fase 5 e a perda de felicidade na Fase 8. Até lá, conferir o aviso e a redistribuição de moradores com as vagas disponíveis.

## Fase 3 — Construções e objetos por categoria

Trabalhar em um item por vez dentro de cada grupo. As [43 referências](referencias.md) orientam modelos e variantes. Não é preciso produzir as 43 antes de testar a primeira construção.

**Critério comum de pronto.** Cada item tem modelo provisório, custo, implantação, etapas de obra, função básica, salvamento e demolição. Quando aplicável, conferir acesso pela entrada, lotação e pontos de interação mesmo após girar, reformar e recarregar. Ao demolir, liberar o terreno e os pontos ocupados. Uma taverna, por exemplo, já recebe aldeões e reserva assentos. Conversas e amizades entram depois.

- [ ] **3.1 · Moradias.** Integrar as sete opções abaixo, uma por vez. Testar construção direta após a liberação, ampliação com vizinhos e capacidade por modelo. Validar os requisitos econômicos e familiares à medida que esses sistemas entrarem.
  - Decisão do Jean (20 dez): a casa básica continua com 3 moradores (**5 desde 27 dez**). Casas melhores liberadas depois aumentam a capacidade. A vaga já é propriedade da ficha de cada tipo de casa (`vagas` no catálogo), então cada modelo novo só declara o seu número.
  - Sem casa (R13): a praça tem cerca de 36 lugares para quem fica sem vaga. Além disso, o excedente se amontoa no centro da praça. Resolver quando entrarem refugiados ou demolição, com mais lugares ou abrigos provisórios.

Usar população e infraestrutura para evoluir. Os requisitos exatos de infraestrutura por nível continuam em aberto. Felicidade e medo ficam fora dos requisitos por enquanto. Os marcos contam os moradores de cada cidade. Ao atingir Império com 1.500 habitantes, a cidade pode continuar crescendo conforme o espaço e o desempenho permitirem. Os números abaixo substituem os marcos atuais apenas quando a progressão for implementada.

| Nível | Habitantes | Nova moradia liberada | Vagas | Terreno |
|---|---:|---|---:|---|
| Acampamento | 16 | Cabana | 3 | 4 × 4 m |
| Povoado | 40 | Casa simples | 6 | 5 × 5 m |
| Aldeia | 80 | Casa melhorada | 10 | 6 × 6 m |
| Vila | 150 | Sobrado | 16 | 6 × 6 m |
| Cidade | 300 | Residência | 24 | 8 × 8 m |
| Cidade Grande | 500 | Residência coletiva | 36 | 10 × 10 m |
| Metrópole | 750 | Edifício residencial | 50 | 10 × 10 m |
| Capital | 1.000 | — | — | — |
| Império | 1.500 | — | — | — |

- [ ] **3.2 · Abastecimento e trabalho.** Preparar depósito, campo, lago, celeiro, oficina, fundição, posto de prospecção, mina e escavadora. Campo e lago ficam em Produção. Conferir limites, locais de trabalho, acesso e entrega. A produção completa entra na Fase 4.
  - [ ] **Campos delimitados por estradas.** Ao arrastar o trigo na aba Produção, as fileiras acompanham as curvas até a borda da via. Testar um campo entre duas ruas, sem invadir o piso nem atravessar construções. Preservar o contorno ao recarregar.
- [ ] 3.3 **Serviços e objetos.** Organizar praça, taverna, feira, espaços de culto, serviços públicos e mobiliário. Conferir entradas, interação básica e capacidade. Uma banca deve ter local de atendimento e um banco deve permitir sentar.
  - [x] **Recanto do Tutu** (25 dez, [histórico](historico.md#recanto-do-tutu-25-dez)).
  - [ ] **Futuro do recanto** (Jean, 25 dez): presentear o Tutu com brinquedos novos e decorar o recanto.
    - [x] **Loja de brinquedos.** Virou o Livro da Criação: 5 de Essência cada (29 dez, [histórico](historico.md#tutu-solto-rodada-3-29-dez)).
- [ ] 3.4 Muralha e portão: desenhar arrastando como estrada, gastando pedra; aldeões só atravessam pelo portão; perde pedaços com pedra jogada ou milagre de fogo; valor de defesa na tela aumenta.
- [ ] **3.5 · Estruturas especiais.** Preparar por grupo os espaços de defesa, arsenais, monumentos e demais categorias aprovadas. Testar a implantação e a função básica de cada item escolhido. Reservar efeitos políticos, tropas e poderes para as fases correspondentes.

## Fase 4 — Agricultura, mineração, economia e profissões

**4.2 · Vida dos aldeões e corte de madeira.** O corte passa a ser trabalho do lenhador. Quem estiver sem profissão ajuda raramente, por iniciativa própria. Substituir a regra provisória de `limite_lenhadores()` em `rotinas.gd` ao ativar as profissões. Manter a prioridade dos troncos caídos, especialmente nas ruas, e a reserva de tarefa. Até a 2.2, o depósito cheio suspende o corte de árvores em pé. Com armazéns múltiplos, considerar a capacidade acessível.

- [ ] 4.1 **Velocidade.** Pausa, 1×, 2× e 3×. Acelerar a simulação mantendo mão, câmera e interface em tempo real. Comparar produção, obras e nascimentos depois do mesmo tempo simulado. Cada ilha deve render horas em 1×. Medir a curva de população antes de fechar durações por ilha.
- [ ] 4.2 (Jean 16 dez: começo com profissões) O jogo já começa com alguns aldeões em cada profissão básica: lenhador, agricultor (trigo) e construtor. Reservar também moradores livres. Ver [famílias e autonomia](#famílias-e-autonomia) para a Alpha. Profissões: soltar aldeão no campo/floresta/obra vira agricultor/lenhador/construtor; perto das pedras faz coleta básica automática até a futura especialização; visível pela roupa/ícone; trabalha sozinho; troca soltando em outro lugar. (Jean 16 dez) Coleta com estoque e carga: cada árvore/pedra tem uma quantidade de recurso (sugestão: árvore 12 madeira, pedra grande 20 pedra); o coletor fica um tempo trabalhando nela (~2 s por unidade), sai com no máximo o que carrega (sugestão: 4 madeira ou 3 pedra), leva ao depósito e volta pro restante; o recurso some da árvore/pedra conforme é tirado; árvore com estágios de crescimento (Jean 16 dez; valores sugeridos): muda (0 madeira, não dá pra cortar) → jovem (6) → adulta (12) → velha (16), uns 3 min de jogo por estágio; árvore esgotada: 30% de chance de virar toco que rebrota como muda depois de um tempo, 70% some; de tempos em tempos brota uma muda em grama livre aleatória (chance baixa, ~1 a cada 2 min no mapa, nunca em rua/plantação/construção, com teto de árvores no mapa pra não virar floresta). Pronto quando: dá pra ver o coletor indo e voltando com carga, a árvore/pedra mostrando quanto resta e acabando; estágios visíveis; toco em ~30% das árvores esgotadas; mudas novas aparecendo raramente sem passar do teto.
- [ ] 4.3 Campos (Jean 16 dez: campo de trigo é construído, segue a obra da 2.2, mas NÃO fica na aba Construções; vai na aba Produção): construir; cresce em estágios visíveis; colheita vai pro depósito.
- [ ] 4.4 **Comida e moradia.** Exibir estoque e minutos de consumo. Implementar os [avisos e a recuperação no Normal](#crises-da-alpha).
- [ ] 4.5 Celeiro: construir; limite de comida na tela aumenta; agricultores levam a colheita pra ele.
- [ ] 4.6 (Jean 16 dez) Lago de peixes, na aba Produção: construir um lago; aldeão solto perto vira pescador e pesca sozinho; o peixe conta como comida. Guardar no depósito/celeiro junto com o resto da comida (APROVADO pelo Jean 16 dez). Regras (aprovadas pelo Jean 16 dez): trigo rende mais mas é por safra (planta, cresce, colhe tudo de uma vez; precisa terreno plano e construtor); peixe rende pouco mas entra todo dia; o lago tem estoque de peixe que baixa com pesca demais e se repõe devagar; aldeão que come trigo e peixe fica mais feliz e reza mais (bônus de variedade, mostrado na tela). Pronto quando: lago construível, pescador visível trabalhando, contador de comida sobe com o peixe, estoque do lago visível e caindo com muitos pescadores e voltando devagar, bônus de variedade aparece quando há os dois tipos de comida.
- [ ] 4.7 Oficina: construir; aldeão nela transforma madeira em tábuas (contador na tela); casas, celeiro e muralha gastam tábuas além de madeira; com tábua no estoque obras sobem mais rápido.
- [ ] 4.8 **Recursos finitos.** Manter a coleta simples de superfície. Planejar pedra, ferro e ouro em fontes esgotáveis, com jazidas expostas junto às montanhas e veios subterrâneos com pistas visuais. Sortear por partida, garantir recursos iniciais acessíveis e conservar reservas e descobertas no save. Quantidades a definir.
- [ ] 4.9 **Especialização posterior.** O pedreiro entrou em 26 dez ([regras](#pedreiro-e-ofícios-automáticos-26-dez)). O nome mineiro já é o do antigo pedreiro (28 dez). Introduzir o prospector. Soltar um aldeão no Posto de Prospecção o torna prospector. Ele explora áreas inéditas e prioriza a região onde o jogador o soltar. Marcar achados com bandeira, tipo e quantidade estimada. O jogador escolhe se abre a mina.
  - A [Pedreira](#pedreiro-e-ofícios-automáticos-26-dez) já dá pedra sem fim. Rever junto com esta fase: o que ela tira, quanto, e o que sobra pra mina e pra escavadora.
- [ ] 4.10 **Mina desde Vila.** Instalar sobre jazida, empregar 1 a 5 trabalhadores, produzir bastante sem manutenção e parar ao esgotar a reserva. Conferir que a mesma jazida não se renova ao demolir ou recarregar.
- [ ] 4.11 **Escavadora desde Cidade Grande.** Máquina medieval de madeira com engrenagens animadas e 1 a 8 trabalhadores. Consome madeira e entrega um fluxo pequeno e contínuo de pedra e ferro, raramente ouro. Produz mais em solo rico. Deve funcionar em terreno livre adequado mesmo sem reservas naturais. Verificar que a construção e o caminho até o desbloqueio não dependem de minério já esgotado. Mostrar cratera 3D progressiva. Testar deformação real do terreno em protótipo separado antes de decidir.

Ao ativar a economia, testar a primeira oficina sem exigir tábuas que só ela produz. Conferir o efeito da variedade sobre a felicidade na Fase 8.

## Fase 5 — Reprodução, envelhecimento e famílias

- [ ] 5.1 **Famílias.** Começar com 16 adultos de idades variadas, oito homens e oito mulheres. Qualquer profissão serve para ambos. Para formar um casal, exigir dois adultos de sexos diferentes, comida e vaga reservada para a criança. O parceiro volta ao trabalho. Aplicar a compensação aprovada e salvar o casal e a vaga reservada. (23 dez: um dos dois precisa ser reprodutor; ver [decisões da Fase 4](#decisões-da-fase-4-23-dez).)
- [ ] 5.2 **Gestação e idade.** A mulher pode engravidar em qualquer profissão. Mostrar três estágios de barriga no modelo, reduzir a produtividade no fim e voltar para casa para o parto. Salvar casal, vaga, gestação, idade e recuperação. Conferir que retomar uma partida não duplica nascimentos. Variar idades e longevidade para evitar mortes em bloco.
- [ ] 5.3 **Tempo de simulação.** (Tempos novos em 23 dez.) Em 1×, contar 1 min para formar o casal, 6 min de gestação e 3 min de recuperação da mãe após o parto. A infância inteira, com a fase de bebê, dura 20 min (eram 10 até 27 dez). A vida adulta dura em média 120 min e a velhice 30 min. Total aproximado desde o nascimento de 2h50.
- [ ] **5.4 · Integração.** Acompanhar uma família da gestação à velhice, incluindo troca de moradia, demolição e recarga. Conferir que a mesma vaga não recebe duas crianças.

## Fase 6 — Rotinas sociais e interação com objetos

- [ ] 6.1 Praça ou taverna: construir; aldeões sem trabalho vão descansar lá; felicidade e admiração na tela aumentam enquanto funciona.
- [ ] 6.2 **Praça com pedidos.** Mostrar as necessidades por maquetes na praça. Ao apontar a mão, detalhar a demanda, como o número de famílias sem casa. Atualizar o pedido ao resolver a falta.
- [ ] **6.3 · Uso compartilhado.** Testar dois moradores disputando o último assento, troca de atividade e demolição durante o uso. Ao sair, o aldeão libera a vaga. Conferir os efeitos de felicidade e admiração da 6.1 na Fase 8.

## Fase 7 — Memórias e personalidade do Tutu

- [ ] **7.1 · Memórias.** Prototipar um acontecimento que um morador recorde e que altere uma reação posterior. Conferir que a lembrança sobrevive à recarga. Decidir depois quais histórias passarão entre gerações.
- [ ] **7.2 · Tutu solto.** Aprovado pelo Jean em 29 dez, em cinco rodadas. A [lista fechada](ideias/34-tutu-natural.md#o-que-ficou-fechado-29-dez) é o que vale.
  - [x] **1.** Uma vontade por ação, vida à toa, brincar com aldeão, medo dele separado do teu e o livrinho ([histórico](historico.md#tutu-solto-rodada-1-29-dez)).
  - [x] **2.** Ajuda de verdade (pedra solta, comida, material até a obra) e Construtor avançado no Livro ([histórico](historico.md#tutu-solto-rodada-2-29-dez)).
  - [x] **3.** Livre ou só ajudando, alegria, cansaço em três fases, birra, brinquedos no Livro e o Coletor avançado ([histórico](historico.md#tutu-solto-rodada-3-29-dez)).
  - [x] **4.** Cocô (enterrar e adubar, comer, jogar em aldeão) e comer gente, com os modelos do GPTÉCO ([histórico](historico.md#tutu-solto-rodada-4-29-dez)).
  - [x] **5.** Milagres do Tutu no Livro, chuva e fogo, pagos com o fôlego dele ([histórico](historico.md#tutu-solto-rodada-5-29-dez)).
  - **Quantas interações (Jean, 29 dez):** umas 40 ensináveis, umas 25 no lançamento, entrando aos poucos com o que o jogo ganhar. Fora elas, animações de charme à vontade, que não entram no livrinho nem no sorteio. **Sem linha pra encher linguiça:** milagre ou construção nova entra numa linha que já existe; linha nova, só pra um comportamento diferente de verdade. Hoje são 17 ([como criar uma](guia-sistemas.md#hábitos-e-ensino)).
  - **Colheita com a mão feita em 25 dez** ([histórico](historico.md#colheita-com-a-mão-25-dez)). Pro balanceamento: com ela, 4 agricultores rendem mais do que 8 sem ela. Se ficar fácil, mexer nos 15 s por campo (`campos.COM_A_MAO`).
  - **Pedido do Jean (25 dez), pro futuro:** visual novo do Tutu, um pro alinhamento bom e outro pro ruim.
  - **Pedido do Jean (25 dez), pro futuro:** o Tutu ajuda os aldeões a colher ([feito em 29 dez](historico.md#tutu-na-colheita-29-dez)) e ganha poderes divinos, como fazer chover, e de vez em quando rega as plantações.

## Fase 8 — Felicidade, medo e cultura

- [ ] 8.1 **Governo.** Felicidade e medo são independentes, de 0 a 100%, com efeitos graduais. Uma cidade pode ser rica e temer o deus. Medo aumenta o esforço e reduz a felicidade, com risco de queda na reprodução. Bem-estar favorece crescimento e trabalho sustentado. Começar por produtividade e reprodução. Testar extremos e governo misto. Percentuais de bônus e penalidades continuam em aberto.
- [ ] 8.2 **Densidade.** Casas próximas favorecem o crescimento populacional e reduzem a felicidade. Comparar dois bairros com os mesmos serviços e lotes mais ou menos espaçados. Definir raio e intensidade depois de testar, respeitando comida e vagas.
- [ ] **8.3 · Cultura.** Definir com o Jean como escolhas recorrentes influenciam os costumes. Comparar duas vilas de mesma população sob decisões diferentes e verificar se a diferença persiste após recarregar.
- [ ] 8.4 **Proposta · Sociedade e política.** Avaliar revoltas, sabotagem, doenças, exaustão, consumo, longevidade e pressão para manter o medo. No caminho da prosperidade, explorar exigências de lazer e serviços, pressão sobre comida e resistência à guerra. Validar os efeitos com o Jean antes de detalhar tarefas.

## Vida, mal e combate (2 jan)

Regras do Jean.

- **O caminho do mal nunca é matar ou destruir o próprio povo sem motivo.** Cada ato cruel dá um ganho na hora, e o mal é o caminho mais rápido e mais fácil.
- **Ordem combinada:** vida, cura, Gravidade, invasores de barco (avistados aos 50 moradores, atacam aos 70), quartel com espada e escudo, raio. **A mão nunca pega inimigo.**
- **Vida (feita em 2 jan, falta o Jean jogar):** criança 60, idoso 80, adulto 100, Tutu 800; crescer ou envelhecer mantém a porcentagem.

| Dano | Quanto |
|---|---|
| Bola de fogo | 60 no centro, caindo até 15 a 3 m |
| Em chamas | 5 por segundo, por no máximo 4 s; fogo novo renova, não soma |
| Pedrada | fraca 12; forte, até 30 pela força |
| Arremesso | 5 a 40 pelo impacto, só quando derruba |

- Uma bola de fogo, com a queimadura dela, nunca mata quem estava com a vida cheia: sobram pelo menos 10. O que vem do Tutu machuca e nunca mata. Comer gente continua igual.
- Zerou, o aldeão morre na hora, sem caído esperando socorro e sem ressurreição. Abaixo de 40%, manca e anda a 75%, mas continua trabalhando.
- **Cura, por segundo, da vida máxima:** trabalhando, andando ou lutando nada; à toa 0,10%; dormindo na praça 0,25%; em casa 0,50%. Começa 10 s depois do último dano. Chuva não cura.
- **Milagre da Cura (feito em 2 jan, falta o Jean jogar):** 60 de fé, no lugar que o jogador escolhe dentro da área da cidade. Névoa de 8 m por 10 s, 5% da vida máxima por segundo em aldeões e Tutu, sem somar duas. Curou alguém ferido, puxa pro bem o mesmo que a chuva útil, uma vez por lançamento. O Tutu não aprende por agora.
- **Gravidade (feita em 2 jan, falta o Jean jogar):** 100 de fé. Segurando o botão, o que está a até 9 m do chão apontado sobe e gira na esfera: pilhas, pedra solta e adultos. Nunca prédio, obra, Tutu, criança ou grávida. Cabem 20 de material **ou** 4 pessoas, nunca os dois: o mais perto do centro decide, até esvaziar. 8 s desde o primeiro; no fim, ou solta parada, deposita devagar; com a mão rápida, arremessa até uns 28 m. Com o centro 3 s num tronco em pé, arranca: vira madeira na hora, sem muda, ali não nasce árvore por 1 dia, e pesa 5 centésimos pro mal. Juntar e depositar não mexe na barra. Só dentro da área da cidade. Visual provisório, falta a arte.
- **Tutu** nunca morre: zerado, larga tudo, vai pro Recanto (sem ele, pra Árvore dos Desejos), cura 0,50% por segundo e só volta a agir com 100%.
- Alinhamento e medo seguem como estavam.

## Fase 9 — Conquista, guerras e ilhas

- [ ] 9.1 Mapa com 3 ilhas, só a 1ª liberada, progresso salvo.
- [ ] 9.2 Cada ilha: cidade inimiga maior (cresce sozinha, tem admiração) + cidades pequenas conquistáveis.
- [ ] 9.3 Conquista por admiração (bondoso) ou força (cruel); conquistar libera a próxima ilha.
- [ ] 9.4/9.5/9.6 Ilhas 1–3: história de abertura, objetivos próprios, ≥3 quests completáveis.
- [ ] 9.7 **Relações entre cidades.** Explorar imigração, fugas, influência entre cidades, obediência e mobilização militar. Relacionar com conquista por admiração ou força.
- [ ] **9.8 · Guerras.** Integrar defesa, recrutamento, cerco e poderes aprovados às cidades da campanha. Testar a conclusão de uma ilha por força e por admiração em partidas separadas.

## Fora das fases
- [x] Pegar com a mão inteira, da palma à ponta dos dedos, o mais central (Jean, 30 dez; feito em 31 dez).
- [x] Barra de atalhos só com 1 Vila, 2 Tutu e L Livro (Jean, 30 dez; feito em 31 dez).
- [x] Arrastar a barra do bem e do mal, só na versão de teste (Jean, 30 dez; feito em 31 dez).
- **Animações ambientais:** nessa rodada o GPTÉCO faz a peça do fole da forja da Casa de Ofícios, com as faíscas e o movimento (28 dez). Até lá, a forja fica sem.
- **Gestos em dupla** (ideia do GPTÉCO, 28 dez, sem aprovação do Jean): na mesma rodada, pequenas interações entre trabalhadores próximos, como dois construtores conferindo juntos a obra.
- Casas/telhados/paredes mais caprichados. (O dia e a noite entraram na Fase 3, com o ciclo de 20 min decidido em 22 dez.)
- A ideia das duas ruas de 17 dez entrou no planejamento da 2.3.
- Pedidos do Jean na checklist de 18 dez, sem prioridade agora: refazer a praça inteira no visual; aba de compras no HUD, prevista para chegar com o Livro da Criação; música de fundo; fogo queimando coisas de verdade (árvores, casas, mato); aldeão atingido pelo milagre do fogo pega fogo ou morre, quando existir o sistema de morte.

- [ ] Feature futura (pedido do Jean, 17 dez): ilha inicial com layout aleatório, com posição das casas e direção das estradas sorteadas. Regras: a praça sempre no centro, as estradas sempre ligadas a ela, as casas viradas para a rua. Usar uma semente (código) para dar para repetir uma ilha de que o jogador gostou.
- [ ] **Mapas aleatórios (decidido com o Jean em 19 dez, depois da Alpha 0.1).** O modo história mantém os mapas feitos à mão. Mapas aleatórios só num modo livre separado, com a ilha gerada por semente. Meio-termo possível na história: o desenho da ilha fixo, com os detalhes variando (árvores, pedras e missões secundárias). A ilha gerada tem que ser jogável: praça plana e caminho até a água. Isto substitui a ideia de 17 dez para a ilha inicial da história.
- [ ] Publicar na Steam (pedido do Jean, 16 dez; depois das fases): empacotar como instalável (Electron ou Tauri), three.js e arquivos dentro do pacote pra rodar offline, conferir licença de tudo (inclusive o modelo do aldeão), Steamworks (conquistas, save na nuvem) e página da loja. A conta de desenvolvedor e a taxa são do Jean.
- [ ] **Versão pra celular (Jean, 25 dez) · possibilidade bem remota.** Só segue se o jogo render na Steam. Android primeiro; iPhone precisa de Mac pra gerar. Exige aliviar o peso e o limite de aldeões, trocar mouse e teclado por toque e refazer os menus maiores. Nada pra implementar agora.


## Hipóteses para balancear com o Jean

Valores para simular e revisar antes de adotar. Não são critérios de pronto.

- **Duração em 1×.** Experimentar 3–5 h, 5–8 h e 8–12 h nas ilhas 1, 2 e 3. Medir se o jogador continua tomando decisões entre safras, obras e nascimentos. Comparar com a aceleração em 3×.
- **Infraestrutura.** Avaliar comida para Povoado, celeiro e templo para Aldeia, oficina e estradas para Vila, mercado e praça para Cidade, monumentos e comércio nos níveis avançados e várias cidades para Império. Evitar exigir algo que só o próprio nível libera. Avaliar preservar desbloqueios após queda populacional.
- **Governo.** Como ponto de partida, comparar felicidade alta (+10% de produtividade e +20% de reprodução) com medo alto (+30% e −20%, respectivamente). Medir o efeito combinado antes de definir a fórmula. Observar se os dois caminhos permitem prosperar.

## Estudos antes de fechar o balanceamento

- **População.** Usar os tempos da Fase 5 como hipóteses. Simular coortes de ambos os sexos, novos adultos que também formam casais, recuperação, envelhecimento e mortes. Comparar disponibilidade de reprodutores, comida e vagas. Registrar população ao longo do tempo e tempo até 50, 100, 150 e 300 habitantes, inclusive quando um marco não for alcançado. Separar os resultados do crescimento simplificado da Alpha.
- **Desempenho.** Usar [o atalho](COMO_RODAR.md#teste-de-desempenho) com 40, 75, 150 e 300 moradores. Considerar 500, 1.000 e 1.500 conforme a margem observada. Comparar a mesma câmera, resolução, velocidade e carga de trabalho. Medir FPS, tempo por quadro, memória e custo de movimentação e caminhos no notebook. 30, 45 e 60 FPS são referências a discutir. Só avaliar simulação simplificada a distância se a medição indicar necessidade.
- **Mato nas estradas.** Comparar o tempo dos quadros comuns com o dos quadros em que começa um trecho de 5 m. Se houver picos, investigar processamento por setor ou em lotes e reconferir a limpeza e a recarga.
- **Escala.** Os 1.500 moradores de Império são uma meta de design. A viabilidade e o ritmo até lá dependem desses estudos.

### Crises da Alpha

**Design aprovado, implementação pendente.** Na dificuldade Normal, uma crise pode custar moradores e paralisar a economia. A ilha, as construções e os desbloqueios são preservados. Os aldeões livres ajudam com os recursos e locais disponíveis. Cabe ao jogador ampliar fazendas, moradias e infraestrutura.

**Avisos.** A praça detalha comida e moradia. Ao apontar para o símbolo, mostrar estoque, produção, consumo e trabalhadores ou vagas e desabrigados, conforme o caso. A partir do laranja, exibir um ícone no canto da tela que leva a câmera à praça. Explicar a consequência seguinte e como evitá-la, mesmo longe do centro.

**Comida.** Até definir o ciclo diário, usar minutos de jogo em 1×. Calcular a cobertura dividindo o estoque pelo consumo da população por minuto, sem contar colheitas futuras. Se o consumo for zero, indicar “sem consumo”. Definir os dois limites de reserva em testes de balanceamento. Os tempos de fome e as quantidades abaixo são provisórios.

| Alerta | Condição | Efeito |
|---|---|---|
| Verde | Reserva suficiente | Rotina normal |
| Amarelo | Poucos minutos de reserva | Aviso preventivo na praça |
| Laranja | Reserva crítica | Ícone no HUD e prioridade para ajuda na colheita |
| Vermelho | Estoque esgotado com demanda | Lentidão progressiva (75% aos 2 min, 40% aos 5 min), menos nos agricultores. Mostrar quanto a vila já está lenta e como sair |

**Fome sem mortes (Jean, 22 dez; substitui a regra anterior de mortes aos 10 e 15 min e a proteção dos 6 últimos).** Contar apenas tempo de fome efetiva, sem avançar em pausa. Sem comida, os nascimentos param na hora. A velocidade de deslocamento e trabalho cai aos poucos até 75% aos 2 min e 40% aos 5 min, e esse piso se mantém mesmo com cansaço, para os transportes não travarem. Agricultores continuam comendo, mas mantêm o ritmo enquanto plantam, colhem e entregam. Com refeições atendidas de novo, o ritmo volta em até 1 min. Sem perda extra de Fé. Ninguém morre de fome no Normal e não há game over. Mortes por velhice continuam previstas para a Fase 4. Números de [ideias/19](ideias/19-vida-da-vila.md), a validar no balanceamento. Se o estoque cair de repente, avisar imediatamente e manter o prazo de reação.

**Velocidade.** Se a partida estiver acelerada ao entrar no vermelho, voltar a 1× uma única vez por crise. O jogador pode acelerar de novo. Preservar a pausa e, ao salvar e continuar, o tempo de fome e o estado do alerta. Só rearmar o retorno automático após a resolução da crise.

**Moradia.** Desabrigados procuram vagas, descansam pior e trabalham menos. Sem vaga para o bebê, não iniciar nova gestação. Exibir a falta de vagas e os moradores sem teto. Calibrar os níveis de alerta de moradia separadamente dos de comida.

**Recuperação.** Quando a cidade não conseguir se recuperar demograficamente, como quando restarem apenas idosos ou adultos de um único sexo sem reposição, receber refugiados sem recursos após 30 min nessa condição, com pelo menos 30 min entre grupos. O jogador continua responsável por recuperar o abastecimento. Conferir que recarregar o save não antecipa outro grupo.

**Critérios de teste.** Provocar escassez gradual e súbita, conferir os avisos e a lentidão em 75% e 40%. Entrar no vermelho em 3×, voltar manualmente a 3× e continuar após recarregar. A velocidade deve permanecer em 3× até outra crise. Manter uma cidade sem comida por um dia inteiro: ninguém morre, as tarefas seguem devagar e o jogo continua aberto; designar agricultores e conferir a recuperação sem reiniciar.

Felicidade, fugas, avisos do Tutu e acampamentos improvisados ficam para depois. Medo e revoltas ficam na Fase 8. Avaliar Pacífico e Desafiador futuramente, com derrota por fome ou extinção apenas no Desafiador.

### Famílias e autonomia

**Casa nova não traz aldeão (Jean, 22 dez à noite; resolver na Fase 4).** Hoje, quando a obra de uma casa termina, um aldeão aparece na cidade na hora (nascimento provisório = vaga + comida), e o Jean achou estranho. Fica como está até a Fase 4, que resolve com: nascimento só em casa com casal, depois de alguns minutos, e a criança saindo daquela casa; casa nova vazia só recebe quem se muda pra ela.

**Substituído em 23 dez pelo reprodutor exclusivo** ([decisões da Fase 4](#decisões-da-fase-4-23-dez)); seguem valendo comida, vaga reservada, linhagem e a chance de menino. Texto de 18 dez: qualquer casal adulto elegível pode ter filhos espontaneamente. Ativar ou desativar o incentivo em uma casa prioriza um casal daquela residência, sinalizado por um coração. Ambos mantêm as profissões. Exigir comida e reservar uma vaga para o bebê. Desativar o incentivo preserva uma gestação em curso. Não rastrear linhagem. A chance de nascer menino é a proporção feminina entre jovens e adultos, limitada a 35–65%. Em equilíbrio, usar 50%.

Aldeões livres ajudam em tarefas urgentes. Soltar um aldeão no monumento marcado da praça retira a profissão com prévia e confirmação visual. Soltar fora dele mantém a função. Na Alpha, testar a ajuda em uma falta de comida e a retomada das atividades após reabastecer. Na Alpha, decidir por necessidade a cada 3–8 s com reserva de tarefa. Na Fase 6, refinar os pesos de fome, cansaço, fé, sociabilidade e carências da cidade conforme a profissão. Medir o tempo gasto em cada atividade sem impor cotas.

#### Como ler o estudo

Rodar `node ferramentas/familias.js` e `node --test tests/familias.test.cjs`. Foram 100 sementes por cenário (10001–10100), começando com 16 adultos em 1×. Estudo da futura dinâmica familiar, sem alteração no jogo. As colunas de população são medianas inferiores. Nos marcos, tempo mediano entre os que chegaram **em até 30h**. Percentual entre parênteses indica a fração de êxito quando inferior a 100%. Traço indica que nenhum atingiu. A coluna “40 até 2h” mede o marco de população no intervalo prioritário.

**Calibração.** Para um casal elegível durante 120 min completos, calcular a expectativa de nascimentos variando a chance de iniciar o ciclo por minuto livre. O ciclo ocupa ambos por 17 min para reprodução, com 2 de formação, 10 de gestação e 5 de recuperação. Ambos podem trabalhar. Os valores são hipóteses a testar, sem garantir o mesmo resultado em uma cidade com idades variadas.

| Condição | Meta de filhos | Chance por minuto livre | Expectativa |
|---|---:|---:|---:|
| Ruim | 0–1 | 1/203 | 0,50 |
| Normal | 2–3 | 1/35 | 2,19 |
| Excelente | 3–4 | 1/16 | 3,54 |
| Incentivo | 4–6 | 1/7 | 5,00 |

#### Primeiras duas horas

| Cenário | Pop. 1h | Pop. 2h | 40 até 2h | Até 20 | Até 40 | Até 80 | Sem tarefa | 1ª falta em 2h |
|---|---:|---:|---:|---|---|---|---:|---|
| Natural | 24 | 27 | 1% | 0h33 | 6h49 (65%) | 17h41 (42%) | 27,8% | — |
| Natural · meta 2,5 | 25 | 31 | 4% | 0h29 | 3h52 | 8h53 (98%) | 27,2% | — |
| Natural · meta 3 | 28 | 36 | 34% | 0h25 | 2h40 | 5h06 | 26,6% | — |
| 1 casa | 26 | 31 | 6% | 0h29 | 3h44 | 10h24 | 27,2% | — |
| 2 casas | 27 | 34 | 21% | 0h24 | 2h50 | 6h59 | 26,9% | — |
| 4 casas | 30 | 42 | 82% | 0h20 | 1h33 | 4h21 | 25,8% | — |
| 8 casas | 36 | 58 | 100% | 0h16 | 1h10 | 2h49 | 24,7% | — |
| 4 · sem compensação | 30 | 42 | 83% | 0h20 | 1h34 | 4h49 | 25,9% | — |
| 4 · sem obras | 21 | 17 | 0% | 0h20 | — | — | 30,0% | — |
| 4 · obras lentas | 30 | 42 | 80% | 0h20 | 1h35 | 4h29 | 26,0% | — |
| 4 · poucos agricultores | 30 | 42 | 82% | 0h20 | 1h33 | 4h21 | 10,8% | — |
| 4 · sem ajuda | 21 | 14 | 0% | 0h19 (93%) | — | — | 30,0% | 0h19 |
| 4 · safra ruim | 30 | 27 | 1% | 0h20 | 1h55 (1%) | — | 0,4% | 1h06 |
| 4 · condição ruim | 26 | 32 | 1% | 0h22 | 4h34 | — | 27,2% | — |
| 4 · excelente | 33 | 54 | 100% | 0h18 | 1h16 | 2h48 | 24,8% | — |
| 4 · migração | 34 | 54 | 99% | 0h20 | 1h15 | 3h06 | 26,2% | — |

**Sem tarefa** é a mediana da fração de minutos adultos sem trabalho econômico, incluindo lazer, descanso e oração. A falta marca o primeiro minuto em que as rações não cobrem o consumo. Com poucos agricultores, a ajuda dos livres evitou a escassez nas 100 sementes. Sem a ajuda, a primeira falta veio aos 19 min.

**Comparação adicional em 2h.** Alterando apenas a meta natural para 2,5 filhos, com as mesmas 100 sementes, a probabilidade observada de chegar a 40 varia bastante com o incentivo. Nenhum dos cinco grupos ficou sem alimento em duas horas.

| Casas incentivadas | População mediana às 2h | Chegaram a 40 até 2h |
|---|---:|---:|
| 0 | 31 | 4% |
| 1 | 34 | 18% |
| 2 | 37 | 47% |
| 4 | 45 | 95% |
| 8 | 59 | 100% |

#### Horizonte de 30 horas

| Cenário | Pop. 5h | Pop. 30h | Até 150 | Até 300 | Até 500 | Até 750 | Até 1.000 | Até 1.500 | Extintas |
|---|---:|---:|---|---|---|---|---|---:|
| Natural | 27 | 54 | 24h22 (26%) | 27h37 (9%) | 27h36 (3%) | — | — | — | 31% |
| Natural · meta 2,5 | 44 | 1690 | 13h01 (97%) | 17h01 (95%) | 19h46 (94%) | 21h58 (91%) | 23h28 (89%) | 26h32 (81%) | 0% |
| Natural · meta 3 | 77 | 1696 | 7h19 | 9h42 | 11h21 | 13h12 | 17h34 | 26h27 | 0% |
| 1 casa | 45 | 557 | 16h11 (98%) | 22h37 (85%) | 26h27 (59%) | 28h17 (23%) | 29h32 (7%) | 28h45 (1%) | 0% |
| 2 casas | 60 | 1098 | 11h39 | 17h33 | 22h24 (97%) | 25h34 (88%) | 27h27 (62%) | 29h33 (13%) | 0% |
| 4 casas | 89 | 1687 | 7h55 | 12h35 | 16h31 | 19h56 | 22h33 | 26h39 (98%) | 0% |
| 8 casas | 144 | 1691 | 5h05 | 8h32 | 11h47 | 14h45 | 17h39 | 26h30 | 0% |
| 4 · sem compensação | 82 | 1673 | 8h43 | 13h58 | 18h25 | 22h03 | 24h55 | 27h53 (75%) | 0% |
| 4 · sem obras | 19 | 19 | — | — | — | — | — | — | 1% |
| 4 · obras lentas | 86 | 517 | 8h15 | 16h53 | 28h39 | — | — | — | 0% |
| 4 · poucos agricultores | 89 | 1687 | 7h55 | 12h35 | 16h31 | 19h56 | 22h33 | 26h39 (98%) | 0% |
| 4 · sem ajuda | 0 | 0 | — | — | — | — | — | — | 100% |
| 4 · safra ruim | 1 | 0 | — | — | — | — | — | — | 100% |
| 4 · condição ruim | 38 | 39 | — | — | — | — | — | — | 0% |
| 4 · excelente | 218 | 1692 | 4h10 | 5h43 | 8h45 | 13h03 | 17h36 | 26h29 | 0% |
| 4 · migração | 131 | 1693 | 5h35 | 9h21 | 12h48 | 15h54 | 18h16 | 26h30 | 0% |

**Limites e interpretação**

- “Casas” indica quantas residências recebem incentivo. Cada par fica junto até um dos adultos envelhecer. O modelo mantém os primeiros pares incentivados, com redistribuição automática. As vagas são contadas na cidade, sem deslocamentos ou endereços físicos. Começa com 7 casas de 3 vagas e ganha uma a cada 3 min, salvo sem obras ou obras lentas (10 min). Chegar a 1.500 requer ao menos 500 casas nesse modelo, logo o próprio espaço exige 24h39. A ilha real pode nem comportá-las. Não estimar desempenho ou duração da campanha por esta tabela.
- Fundadores com 0–60 min de vida adulta. Filhos se tornam adultos aos 20 min. Vida adulta de 108–132 min e velhice de 25–35 min. A migração experimental traz dois adultos a cada 30 min se houver vagas. A comparação sem compensação usa 50/50. Extinta significa zero moradores ao final.
- Economia abstrata por minuto. Estoque inicial para 10 min, consumo de uma ração por pessoa/min, produtividade 5 rações por trabalhador/min (safra ruim 2). Destinar até 25% da força adulta ao campo (10% nos cenários de poucos agricultores e sem ajuda), até 30% à ajuda livre e o restante a outras tarefas. São capacidades agregadas de teste. A falta de comida bloqueia novos ciclos. Não foram simulados transporte, perdas de safra, mortes por fome, rotinas individuais ou custos de construção.
- A referência de 2,2 filhos por casal não impediu extinção em 31 das 100 partidas naturais. Com meta de 2,5 (1/29), foram zero nessas sementes. A proposta para validação é testar 1/29 sem incentivo. Reavaliar o crescimento tardio, já que 81% dessas partidas atingiram 1.500 em 30h com construção contínua.

#### Estudo anterior com profissão individual

O [estudo original](historico.md#simulação-da-população) fica arquivado para comparação. O incentivo pela casa substitui a profissão individual no plano atual.

## Sugestões aguardando aprovação do Jean

As propostas em discussão ficam em [ideias/](ideias/README.md), um arquivo por tópico. As duas sugestões que estavam aqui foram para [histórias emergentes](ideias/10-historias-emergentes.md) e [modo livre e lançamento](ideias/11-modo-livre-e-lancamento.md).

## Madeira no mundo

Parte 1 aprovada antes da 2.2. Critérios de pronto

- A árvore só entra na fila ao parar. Marcar o trecho ocupado na rede, contornar localmente e liberar ao mover ou cortar, sem reconstruir o mapa. Atender primeiro ruas, depois a proximidade ao depósito. Um cortador por tronco.
- Um saldo por recurso em cada local, com quantidade e reservas por responsável. Uma pilha parada tem um único modelo entre quatro tamanhos, sem física individual. O jogador move o conjunto e sente seu peso.
- Entregar no depósito até o limite. Juntar sobras à pilha próxima que tiver espaço, depois usar o pátio fora da via. Guardar quantidades, reservas e transporte no save. Preservar partidas anteriores.
- Valores iniciais para teste, ajustáveis após jogar. Tronco arrancado entrega tudo o que resta nele (27 dez; eram até 4), carga de 4, pilha de 16 e depósito de 100 madeiras. Estoques antigos acima disso permanecem disponíveis.
- Na 2.2 o canteiro poderá usar o mesmo saldo. Adiar viagens à obra, consumo por etapa e novos materiais até concluir esta parte.

## Armazéns na 2.2

Decisões aprovadas pelo Jean. Revisão aprovada até a 2.2.6 e correção da laje. A 2.2.6 permite abastecer prédios com a mão.

- **Construção.** O depósito inicial vira armazém pronto no mesmo lugar. Migrar o estoque atual para ele sem descartar excedentes dos saves antigos. Permitir construir e copiar por 10 madeiras e 4 pedras. Um modelo na 2.2. Uma ampliação de capacidade na fase de reformas.
- **Capacidade.** Cada armazém guarda até 100 madeiras e 50 pedras em saldos locais independentes. Comida fica no celeiro. O HUD soma os estoques da cidade.
- **Entrega.** Aldeões e Tutu usam o caminho mais curto até um armazém acessível com vaga naquele material. Se lotar, procurar o próximo. Se todos os acessíveis lotarem, usar o pátio do mais próximo.
- **Retirada.** O construtor reserva só material disponível no armazém ou pilha acessível com o caminho mais curto até a obra. Se faltar, buscar o restante na próxima fonte. Retirar fisicamente em viagens limitadas pela carga. Sem transferência automática entre armazéns ou prioridades manuais.
- **Fila de obras.** Aceitar obra em lote válido mesmo sem estoque. Priorizar a mais antiga que possa avançar. Cada viagem reserva apenas a quantidade disponível para aquela carga. Liberar a equipe sem material e retomar automaticamente após reposição. Ao cancelar, devolver em pilhas o que chegou e ainda não foi consumido e liberar as reservas.
- **Leitura do estoque.** Toras e pedras visíveis dentro do lote crescem com o estoque local, sem contar o recurso duas vezes. Ao manter a mão parada por um instante sobre o armazém, mostrar armazenado, reservado e capacidade por material. Passar rapidamente não abre o painel.
- **Obra.** Cada pilha do canteiro representa a quantidade entregue menos o consumo, calculado por material com `floor(custo × feito / total)`. As pilhas são apenas visuais e não fornecem material para outras obras. A mão entrega material ao lote até o limite que falta, descontando fretes reservados e já retirados. O excedente permanece na mão. A equipe continua responsável pelo trabalho. Quando a obra parar, indicar se o recurso está em trânsito, reservado ou inacessível.
- **Validação.** Testar dois bairros com depósitos a distâncias distintas, um cheio ou isolado, duas obras disputando o mesmo material e recarga no meio de uma viagem. Conferir saldos locais, reservas, soma no HUD e ausência de aviso em passagem rápida.

## Vizinhança em simulação

Raio e conforto por casa, uma vez por tipo. Santuário 18 m +6, templo 22 m +4, creche 30 m +4 com criança, poço 14 m +3, Recanto 18 m +3, totem 18 m −6 e trabalho +10%, Pedreira 20 m −8. Limite ±15. Até dois de cada tipo religioso menor dão 1 Fé/min cada. Todos ainda ampliam o teto em 100.

## Tutu, ritmo de trabalho (1 jan)

Coleta única por déficit, entrega até o fim, pausa de 3 a 5 s, arremesso de até 28 m. Mantida a ida para erguer a 5,5 após medir 4,8. Outros serviços a 4,0. Em teste, sementes 17 e 42, perfil neutro, SABE=1 COLETOR=1 AJUDAR=sempre. Partida nova de 60 min e vila com 100 pessoas por 40 min (GENTE=100 ESTOQUE=100 ATE_O_FIM=1). Entregas incluem material para obra. Obras são conclusões pelo Tutu. Parado é a fração do dia sem rota, serviço, carga ou árvore em vista, incluindo descanso.

| Cenário | Ida | Entregas/dia | Obras/dia | Parado |
|---|---:|---:|---:|---:|
| tutu_sim | anterior | 11,17 | 3,67 | 55,0% |
| tutu_sim | 4,8 | 13,33 | 3,33 | 52,8% |
| tutu_sim | 5,5 | 13,00 | 3,33 | 51,7% |
| vila_sim | anterior | 6,50 | 4,00 | 47,9% |
| vila_sim | 4,8 | 7,00 | 2,00 | 44,2% |
| vila_sim | 5,5 | 7,25 | 3,25 | 43,8% |

## Alinhamento por população (1 jan)

Três partidas encadeadas por perfil de alinhamento_sim, 60 min cada, sementes 17, 42 e 93. BARRA recebe fino e AJUDA recebe ajuda da anterior. Demais condições reiniciadas. Cada coluna mostra a barra em % aos 20, 40 e 60 min.

| Perfil | Ilha 1 | Ilha 2 | Ilha 3 |
|---|---|---|---|
| Bom | 4,12 / 6,62 / 16,97 | 20,96 / 23,55 / 33,52 | 37,54 / 40,17 / 50,14 |
| Neutro | 3,35 / 4,88 / 8,04 | 11,37 / 13,21 / 16,52 | 19,87 / 21,73 / 25,22 |
| Mau | −7,73 / −15,82 / −25,81 | −33,56 / −41,59 / −51,42 | −59,47 / −67,53 / −77,20 |

A vila deu +32,40 / +10,62 / −56,43 pontos acumulados, respectivamente. A meta de 100% não fechou. Testar no futuro atos exclusivos de cada perfil mais fortes (faltam cerca de 16,6 pontos por ilha no bom e 7,6 no mau). Não aumentar o ganho passivo, que alcança também o neutro. Nenhum ato foi alterado.

## Turno da noite (1 jan)

Botão da lua na obra, disponível também para programar a próxima noite. Uma ordem ativa. Máximo de quatro construtores, limitado pelas vagas do prédio. A cada minuto efetivo por pessoa, +3 pontos de medo bruto e −0,1 ponto percentual de alinhamento como primeira calibração. Medo continua caindo normalmente. A equipe dorme quando a ordem termina. Não há débito artificial de sono.

Godot 4.8, turno_test -- medir, semente 7, templo com os materiais entregues, 900 segundos iniciais acordados. Capacidade perdida é a diferença em segundos-pessoa de repouso, retorno e redução de vigor ao longo do dia seguinte contra a mesma população sem ordem. É uma estimativa de disponibilidade, não uma segunda obra medida. Valores em segundos.

| Construtores disponíveis | Ordem | Obra adiantada | Capacidade perdida |
|---|---|---:|---:|
| 4 | Anoitecer | 220 | 3 |
| 4 | Faltando 40 s | 53,26 | 113 |
| 1 | Anoitecer | 220 | 12,66 |

A ordem cedo compensa quase sempre neste cenário. Sobra noite para repor sono. Proposta para Jean testar depois, sem alteração nesta rodada, é reduzir a recuperação por segundo na noite em que trabalhou, proporcional ao período de serviço. Evitar alterar a equipe inteira ou penalizar o clique.

### Segundo teste do turno

A dívida começa no amanhecer. Com 50% individuais, quatro construtores somaram 133,47 s de dívida para 220 s de obra. Com 48%, turno_test -- medir, semente 7, amostragem de 0,1 s, capacidade perdida no dia seguinte contra o controle sem ordem (sono, retorno em repouso e perda de vigor, em segundos-pessoa).

| Equipe | Ordem | Obra ganha (s) | Perda (s-pessoa) | Perda/ganho |
|---|---|---:|---:|---:|
| 1 | Anoitecer | 220 | 105,5 | 48,0% |
| 1 | Últimos 40 s | 17,90 | 8,4 | 46,9% |
| 4 | Anoitecer | 220 | 127,6 | 58,0% |
| 4 | Últimos 40 s | 53,26 | 28 | 52,6% |
