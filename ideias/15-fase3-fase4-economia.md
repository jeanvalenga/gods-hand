# Fase 3 e Fase 4 da Alpha · construções, profissões, comida e fome

**Atualização de 22 dez.** Jean e GPTÉCO decidiram as 7 perguntas do fim e mudaram a divisão das fases: Fase 3 = economia, agricultura, comida e ciclo de 20 min; Fase 4 = profissões, autonomia, famílias, crianças, fome, sono e necessidades. As decisões valem sobre os números abaixo e estão no [planejamento](../planejamento.md#decisões-de-economia-da-alpha-22-dez). O resto continua como proposta.

**Proposta em discussão (Claude, 21 dez).** Nada aqui está aprovado. Serve para o Jean aprovar as próximas fases enquanto a 2.2 termina. Parte das decisões de 18 e 20 dez ([população, fome e autonomia](../planejamento.md#população-fome-e-autonomia-antes-da-22), [crises](../planejamento.md#crises-da-alpha), [famílias](../planejamento.md#famílias-e-autonomia), [armazéns](../planejamento.md#armazéns-na-22) e [ideia 14](14-armazens.md)) e as encaixa numa sequência de entregas pequenas.

Ordem já decidida: 2.2 → Fase 3 → Fase 4 → 2.3 a 2.8 → balanceamento. Alpha 0.1 = uma ilha, vitória provisória em 40 moradores.

## Onde estamos (main em 4cb8589)

- Não existe comida, idade nem sexo no Godot. Nascimento provisório a cada 30–45 s com vaga (`NASCIMENTO_INTERVALO` em `rotinas.gd`).
- Corte de madeira com teto provisório de 1 cortador a cada 10 moradores (`limite_lenhadores()`).
- Catálogo com Casa (3 vagas), Santuário e Totem. Depósito vira armazém na 2.2. Obra em etapas e canteiro chegam na 2.2.
- `cidade.gd` já é o lugar certo para estoques, profissões, comida e famílias (T1).

## Recomendação em uma frase

Fazer a menor economia que gera decisão: **um campo de trigo, um celeiro, quatro funções (lenhador, agricultor, construtor, livre) e fome com aviso cedo**, tudo calculado por cidade e por campo, nunca por aldeão a cada quadro. Reprodução real só depois que comida e avisos estiverem de pé.

## O que os outros jogos ensinam

Resumo do que foi observado. Fontes no fim.

- **Black & White 2.** Profissão se dá soltando o aldeão no lugar do trabalho: no campo vira agricultor, na rocha vira minerador. Criadores (breeders) aceleram a população. O depósito tem uma entrada por recurso e as ruas ligam campos e minas a ele. A chuva sobre o campo aumenta a colheita. Um celeiro entre campos e depósito aumenta o rendimento quando tem trabalhadores. Casas muito juntas reduzem a felicidade. Aldeões terminam a tarefa que começaram, mesmo com o depósito cheio. Os detalhes de consumo e fome do B&W2 não aparecem em fontes confiáveis.
- **Banished.** Quem não tem profissão é "trabalhador geral" e faz transporte e coleta. O jogador define quantos vão para cada profissão numa tela. Profissional sem trabalho (agricultor no inverno, construtor sem obra) ajuda como trabalhador geral. Campos não custam material. A fome para serviços, derruba a felicidade e mata. Crítica recorrente: o jogo não diz quantas pessoas cada fonte alimenta, então o jogador aprende errando, e a fome pega de surpresa depois de horas.
- **Farthest Frontier.** Campos de 5×5 a 12×12, de 1 a 7 agricultores conforme o tamanho. Preparar o solo leva tempo. Colheitas maduras ao mesmo tempo exigem muitos braços, senão estragam. Comida estraga, com depósitos melhores para ela. Profundo, mas pesado para o começo.
- **The Settlers II.** A sobra vai para o armazém mais próximo e o material de obra sai do mais próximo. Profissão vem da ferramenta disponível. Cadeias longas (trigo → moinho → padaria) ficam para depois do básico.
- **Anno 1800.** Necessidade básica atendida enche a casa. Sem ela, a casa não lota nem evolui. Falta vira estagnação, não morte imediata.

**Conclusão para Ávora.** Do B&W2 vem o gesto (soltar no lugar define a função) e a chuva ajudando a lavoura. Do Banished vem o livre que ajuda quando sobra tempo e o profissional ocioso que vira ajudante. O ponto fraco do Banished (fome sem aviso) é exatamente o que o nosso princípio já evita: mostrar quantas pessoas cada campo alimenta e quantos minutos de comida restam. Estragar comida, solo, rotação e moinho ficam fora da Alpha.

## Fase 3 · construções essenciais à economia

Critério comum de pronto (já no planejamento): modelo provisório, custo, implantação, obra em etapas da 2.2, função básica, salvamento e demolição quando ela existir.

| Construção | Função | Custo sugerido | Observações |
|---|---|---|---|
| Celeiro | Guarda só comida. Capacidade 200. Mostra sacos e feixes proporcionais ao saldo. Mão sobre ele mostra guardado, reservado e capacidade. | 12 madeira + 4 pedra | Um celeiro inicial pronto ao lado da praça, com 60 de comida. HUD soma todos, como nos armazéns. |
| Campo de trigo | Produz comida (Fase 4). Arrastado na aba Vegetação, retangular de 6×6 a 14×14 m, encostando nas ruas sem invadir. | 2 madeira (marcos e cerca baixa) | Obra curta de preparo (≈30 s com 1 construtor). Vagas de agricultor: 1 a cada 30 m², de 1 a 5. Um campo inicial de 10×10 já plantado. |
| Marco das profissões | Monumento na praça. Soltar um aldeão nele tira a profissão (vira livre). | Já existe no início, não se constrói | Prévia ao segurar o aldeão em cima e confirmação visual. Soltar no resto da praça não muda nada. |
| Quadro da praça | Maquetes de comida e moradia na praça, com a cor do alerta. Mão sobre elas mostra estoque, produção, consumo, agricultores, vagas e desabrigados. | Já existe no início | Base dos avisos da Fase 4. Pode nascer só com números e ganhar as cores na 4.5. |

**Fora da Alpha:** lago de peixes, oficina, moinho, padaria, casas melhores. A Casa simples de 6 vagas fica como pergunta (ver abaixo). Não há "casa do lenhador": o lenhador trabalha onde há árvores, como no B&W2.

## Fase 4 · profissões, agricultura, comida e fome

### Tempo

- **Um dia de jogo = 10 min em 1×** (7 min de dia, 3 de noite). A noite só liga `rotinas.noite`, que já existe. Sem estações na Alpha.
- Todos os números abaixo estão em minutos de jogo em 1×. Em 2× e 3× tudo acelera junto. Pausa congela tudo.

### Profissões

| Função | Como ganha | O que faz | Quando sobra tempo |
|---|---|---|---|
| Agricultor | Soltar no campo com vaga | Prepara, planta e colhe o próprio campo. Leva a colheita ao celeiro mais próximo com espaço. | Ajuda como livre |
| Lenhador | Soltar perto de árvores (3 ou mais num raio de 8 m) | Corta árvores, prioriza troncos caídos na rua, leva ao armazém. Substitui o teto de `limite_lenhadores()`. | Ajuda como livre. Com armazéns cheios, só junta troncos caídos. |
| Construtor | Soltar num canteiro | Busca material e ergue obras (2.2). | Ajuda como livre |
| Livre | Soltar no Marco das profissões, ou nascer e crescer | Decide sozinho por necessidade (ver autonomia). | Passeia (R4) |

- A pedra continua com coleta básica de quem for solto perto das rochas, como hoje. Pedreiro fica para a 4.9 do plano.
- **O que o jogador controla:** quem tem cada função (soltando) e onde ficam campos, celeiros e armazéns. Não há tela de cotas.
- **O que a vila decide sozinha:** livres cobrem falta urgente sem mudar de função. Criança que vira adulta fica livre. O campo com vaga vazia mostra um aviso pequeno em cima dele.
- **Visual:** chapéu ou ferramenta por função. Livre sem nada.
- **Início da partida:** 16 adultos, 8 homens e 8 mulheres. 3 agricultores, 3 lenhadores, 3 construtores e 7 livres.

### Ciclo da comida

Campo → colheita → celeiro → consumo da cidade.

| Etapa | Número inicial sugerido |
|---|---|
| Preparar e plantar | 1 agricultor por 30 m², ≈1,5 min para um campo de 10×10 com 3 agricultores |
| Crescer | 6 min, em 3 estágios visíveis (broto, verde, dourado). Não precisa de ninguém. |
| Colher | ≈1,5 min com 3 agricultores. Rende 0,3 comida por m² (30 num campo de 10×10). |
| Ciclo completo | ≈9 min. Campo 10×10 com 3 agricultores ≈ 3,3 comida/min. |
| Consumo | Adulto 0,25 comida/min (uma refeição a cada 4 min). Criança e idoso 0,15. |
| Proporção | Um agricultor sustenta ≈4–5 pessoas. 16 moradores comem 4/min e pedem ≈1,2 campo de 10×10. |
| Estoque inicial | 60 de comida no celeiro inicial (≈15 min para 16 pessoas). O campo inicial já está verde e dá a primeira colheita por volta do 4º minuto. |

- **Consumo é da cidade, não do aldeão.** A cada 5 s a cidade desconta a refeição de todos de uma vez, do celeiro com mais comida. Ninguém precisa andar até o celeiro para comer. Para dar vida, alguns aldeões perto da câmera levam uma cesta do celeiro para casa, só como efeito.
- **Colheita parada.** Se todos os celeiros lotarem, a colheita fica em feixes no próprio campo, sem perda, até haver espaço.
- **Milagres.** Chuva sobre o campo adianta um estágio, uma vez por ciclo, como no B&W2. Fogo queima a plantação, que volta ao início sem colheita. Os dois ligam o campo ao deus sem regra nova.
- **Painel do campo** (mão em cima): estágio, minutos até colher, agricultores e vagas e **"alimenta ≈N pessoas"**. É a resposta à crítica do Banished.

### Avisos e fome (Normal)

Já aprovado em [crises](../planejamento.md#crises-da-alpha). Proposta de números para a Alpha:

| Cor | Cobertura (estoque ÷ consumo, sem contar colheita futura) | Efeito |
|---|---|---|
| Verde | 10 min ou mais | Normal |
| Amarelo | 5 a 10 min | Maquete da praça amarela |
| Laranja | Menos de 5 min | Ícone laranja no HUD (leva à praça). Livres passam a ajudar na colheita e no plantio. Novos casais não se formam. |
| Vermelho | Zero com consumo | Volta a 1× uma vez por crise. Produtividade −25% e reza −50%, **menos agricultores**, para a vila conseguir sair da crise. Contador até as primeiras mortes. |

Fome efetiva (sem contar pausa): 5 min suspende gestações novas, 10 min começam mortes (idosos primeiro, crianças por último, uma a cada 2 min), 15 min uma por minuto. Os 6 últimos nunca morrem de fome. Sem derrota no Normal. Refugiados como já aprovado (30 min sem chance de recuperar, mínimo de 30 min entre grupos).

### Autonomia dos livres

- Cada livre reavalia a cada 3 a 8 s, em momentos sorteados. Ordem: comida em laranja ou vermelho → colher ou plantar; obra sem construtor → carregar material; tronco na rua → cortar; senão passeio (R4) e, raramente, coleta por conta própria.
- **Reserva de tarefa** com validade de 60 s. Uma tarefa atrai um trabalhador. Travou, a reserva expira.
- Profissional ocioso (agricultor esperando o trigo crescer) entra na mesma lista, como no Banished, e volta quando o próprio campo precisar.

### Reprodução real (substitui a provisória)

- Cada aldeão ganha **sexo** e **idade** (data de nascimento em tempo de jogo). Criança até 20 min (não trabalha, menor no modelo). Adulto 108–132 min. Idoso 25–35 min, anda mais devagar e morre de velhice.
- **Casal**: dois adultos de sexos diferentes na mesma casa. Se não houver, um solteiro pode mudar para a casa do outro quando tiver vaga.
- **Condições** para começar: comida em verde ou amarelo, uma vaga reservada para o bebê, mãe sem gestação nem recuperação.
- **Chance** por minuto livre do casal: 1/29 natural (meta de 2,5 filhos, que no estudo não extinguiu nenhuma vila). Com coração na casa, 1/7. Desligar o coração não interrompe a gestação.
- Gestação 10 min, recuperação 5 min. Compensação: chance de menino = proporção feminina entre jovens e adultos, entre 35% e 65%.
- Saves antigos: cada aldeão recebe sexo alternado e idade adulta sorteada entre 0 e 60 min. O nascimento provisório sai quando esta entrega entrar.

## Entregas pequenas e critério de pronto

| Entrega | O que entra | Pronto quando |
|---|---|---|
| **3.1 Celeiro** | Ficha, obra da 2.2, comida na cidade, HUD, celeiro inicial com 60 | Constrói pela obra, mostra estoque visível e na mão, HUD soma vários celeiros, salva e carrega sem duplicar. |
| **3.2 Campo de trigo** | Aba Vegetação, arrastar entre ruas, custo, obra curta, estágios visuais por tempo | Campo encosta nas curvas sem invadir rua nem casa, cresce em 3 estágios com um único timer, salva o estágio. Colheita ainda não. |
| **3.3 Marco e quadro da praça** | Marco das profissões e maquetes com números | Soltar no marco mostra prévia e confirma; no resto da praça nada muda. Maquetes mostram comida e moradia ao apontar. |
| **4.1 Tempo** | Pausa, 1×, 2×, 3× e dia de 10 min | Mão, câmera e interface em tempo real. Mesmo tempo simulado rende a mesma produção em 1× e 3×. Noite liga `rotinas.noite`. |
| **4.2 Idade e sexo** | Dados no aldeão e na cidade, criança menor, migração de save | Save v2 abre com sexos alternados e idades sorteadas. Teste confere idades após salvar e carregar. |
| **4.3 Profissões** | Soltar define função, chapéu, distribuição inicial, fim do teto de lenhadores | Cada função trabalha sozinha. Lenhador corta, livre raramente. Agricultor só ocupa vaga do campo. Salva a função. |
| **4.4 Plantio e colheita** | Ciclo do campo, entrega no celeiro mais próximo com espaço, feixes no campo quando lotado, chuva e fogo | Ciclo de ≈9 min com 3 agricultores e 30 de comida. Painel mostra "alimenta ≈N". Salvar no meio da safra não perde nem duplica. |
| **4.5 Consumo e avisos** | Desconto por cidade a cada 5 s, cobertura em minutos, cores na praça e ícone no HUD | Escassez gradual e súbita mostram a cor certa na hora. Ícone leva à praça. Sem consumo mostra "sem consumo". |
| **4.6 Fome** | Efeitos do vermelho, volta a 1× única, mortes por idade, proteção dos 6 | Reabastecer a tempo evita mortes. Em 3× volta a 1× uma vez. Recarregar não rearma nem adianta prazos. |
| **4.7 Livres** | Decisão espaçada, reserva, ajuda na colheita | Em falta de comida os livres ajudam e a rotina volta ao normal depois. Uma tarefa nunca atrai dois. Reserva travada expira. |
| **4.8 Reprodução** | Casal, coração, compensação, gestação, crescimento, velhice | Nascem sem coração. Coração aumenta a frequência. Extremos de gênero dão 35%, 65% e 50%. Duas famílias nunca reservam a mesma vaga. Sai o provisório. |
| **4.9 Refugiados e partida até 40** | Refugiados e uma partida completa simulada e jogada | Vila sai de uma escassez e volta a crescer. Tempo até 40 medido em 1×. |

Cada entrega tem teste em `godot/tests/`. As que mexem em aldeões, física ou save (4.2, 4.3, 4.7, 4.8) passam pela revisão separada.

## Desempenho · riscos e como evitar

Meta: centenas de aldeões numa GTX 1650, sem varrer todos a cada quadro.

| Risco | Como evitar |
|---|---|
| Todos os livres decidindo no mesmo quadro | Fila por horário da próxima decisão. Cada quadro processa no máximo 20 decisões. O resto espera a vez. |
| Procurar trabalho varrendo o mundo | Quadro de tarefas por cidade: campos, obras e troncos publicam vagas. O aldeão consulta a lista, não a cena. Mais próximo por grade espacial. |
| Consumo por aldeão | Um desconto por cidade a cada 5 s. |
| Idade e gestação contando a cada quadro | Guardar a data de nascimento e a de parto. Idade é conta na hora de ler. Um verificador por cidade a cada 5 s cuida das mudanças de fase. |
| Trigo com milhares de nós | Um timer por campo. Espigas desenhadas em lote (MultiMesh) trocando de cor e altura por estágio. Sem física nem nó por planta. |
| Picos ao criar campo ou celeiro | Gerar o lote do campo uma vez e reaproveitar. Aquecer os shaders novos junto com os atuais. |
| Rotas longas até celeiro distante | Entrega no mais próximo com espaço, como nos armazéns. Rotas reaproveitam a rede de ruas que já existe. |

Rodar as suítes `desempenho` e `render` após 4.3, 4.7 e 4.8, com 300 e 1.000 moradores.

## Perguntas para o Jean (decididas em 22 dez, ver planejamento)

1. Um dia de jogo de 10 min em 1×, sem estações na Alpha?
2. Campo custa 2 madeiras e precisa de uma obra curta, ou é grátis como no B&W2 e no Banished?
3. Crianças contam para os 40 da vitória, ou só adultos?
4. Quem vira adulto fica livre (recomendado) ou ocupa sozinho uma vaga aberta de campo?
5. A Casa simples de 6 vagas entra na Alpha, liberada aos 25? Recomendo deixar de fora e só trazer se a partida ficar lenta.
6. Chuva adiantando o campo e fogo queimando a plantação entram já na 4.4?
7. Agricultores ficam fora da queda de produtividade da fome (recomendado), para a vila sempre conseguir se recuperar?

## Fontes (consultadas em 21 dez)

- [Black & White 2 walkthrough, GameSpot](https://www.gamespot.com/articles/black-and-white-2-walkthrough/1100-6135701/): soltar no campo ou na rocha cria discípulos, breeders, chuva no campo, celeiro com refinadores, depósito com três entradas.
- [GameBalanceVillager, fórum bwgame.net](https://www.bwgame.net/threads/gamebalancevillager-villager-jobs.6490/latest): lista de funções do B&W2 e aldeões que terminam a tarefa mesmo com o depósito cheio. Dados de arquivos do jogo, não confirmados.
- [Village Store, wiki Black & White](https://blackandwhite.fandom.com/wiki/Village_Store): bandeiras de desejo de comida e madeira no B&W1.
- [Black & White 2 review, GamesRadar](https://www.gamesradar.com/black-and-white-2-review/): elogio ao construir arrastando e soltando.
- [Banished: Job, banished-wiki](https://www.banished-wiki.com/wiki/Job): trabalhador geral e profissional ocioso que ajuda.
- [Banished: Assigning professions, Gamepressure](https://www.gamepressure.com/banished/assigning-professions/z16083): tela de profissões e limites por prédio.
- [Banished: Production of food, Gamepressure](https://www.gamepressure.com/banished/production-of-food/z1608c) e [Food production](https://www.gamepressure.com/banished/food-production/z3608e): campos sem custo, efeitos da fome.
- [They die of starvation, fórum GOG](https://gog.com/forum/banished/they_die_of_starvation): crítica à falta de informação sobre quantos cada fonte alimenta e elogio à profundidade quando o jogador resolve.
- [Farthest Frontier, guia oficial de agricultura](https://www.farthestfrontier.com/guide/gameplay/farming) e [guia de comida](https://farthestfrontier.com/?p=1202): tamanhos de campo, agricultores por campo, colheita e estrago.
- [Farthest Frontier: falta de comida, eXputer](https://exputer.com/guides/food-shortage-in-farthest-frontier/): estrago e armazenamento.
- [Settlers II, guia de construções](https://settlers2.net/guides/guide-to-buildings/): armazém mais próximo, cadeia trigo, moinho e padaria, profissão por ferramenta.
- [Anno 1800 Wiki, Population](https://anno1800.fandom.com/wiki/Population?oldid=3313): necessidade básica controla a lotação da casa.

**Limites da pesquisa.** O FAQ de discípulos do GameFAQs e a wiki de discípulos não abriram. Não há fonte confiável com números de consumo e fome do B&W2. Os números desta proposta vêm do estudo de famílias de Ávora e precisam de teste em jogo.

## Plano da Fase 3 em rodadas (proposta do Claude, 22 dez, aguardando o OK do Jean)

**Aprovado pelo Jean em 22 dez, com os seis pontos abaixo e os cuidados do GPTÉCO.** Ver o [planejamento](../planejamento.md#decisões-de-economia-da-alpha-22-dez).

Segue a nova divisão (Fase 3 = economia, agricultura, comida e ciclo de 20 min). Profissões, fome com consequências, famílias e sono ficam na Fase 4.

| Rodada | Itens | Como conferir |
|---|---|---|
| **3A · Dia de 20 min** | Relógio do dia na cidade, salvo no save (campo opcional); céu, sol, luz e neblina por período (2/11/2/5); a noite liga `rotinas.noite`, que já existe e nunca é ligado; ícone discreto de sol e lua no HUD; horário do céu separado do tempo da simulação (preparo do Relógio Solar); pausa, 1×, 2× e 3× se o Jean antecipar a 4.1 | Teste headless avança 20 min e confere os períodos; salvar de noite volta na mesma hora; 1× e 3× rendem o mesmo no mesmo tempo simulado; jogando, a virada é suave e a noite continua jogável |
| **3B · Celeiro e comida** | Comida como recurso da cidade (`cidade.gd`, `saldo.gd`); ficha do Celeiro (12 madeira + 4 pedra, 200 de comida, obra da 2.2); sacos visíveis e dica com a mão; celeiro inicial com 60 perto da praça; HUD com comida somada e população total/capacidade, com adultos, crianças e vagas no mouse em cima | Constrói pela obra, salva e carrega sem duplicar, HUD soma dois celeiros, martelo demole |
| **3C · Campo de trigo** | Aba Vegetação, arrastar de 6×6 a 14×14 m encostando nas ruas sem invadir, 2 madeiras e obra curta; estágios broto, verde e dourado com um timer por campo e espigas em lote; painel com estágio, minutos até colher, trabalhadores e "alimenta ≈N"; chuva adianta um estágio por ciclo; save e martelo | Campo entre duas ruas curvas não invade; estágio volta igual ao carregar; chuva adianta só uma vez por ciclo |
| **3D · Plantio, colheita e entrega** | Campo publica vagas (1 por 30 m², até 5) atendidas por quem está livre, como as equipes de obra; colheita em cargas até o celeiro mais próximo com espaço; celeiros cheios deixam feixes no campo; trabalho no campo para à noite como as obras | Ciclo de ≈9 min com 3 no campo rende 30; salvar no meio da safra não perde nem duplica; uma vaga nunca atrai dois |
| **3E · Consumo e fechamento** | Consumo da cidade a cada 5 s, do celeiro mais cheio; cobertura em minutos na dica do HUD; sem comida só param os nascimentos provisórios (fome de verdade na Fase 4); `equilibrio_test` refeito de 16 até 40 com comida; bateria jogando, todas as suítes e revisão do GPTÉCO | Partida simulada chega a 40 sem travar por comida; HUD mostra a cobertura certa em falta gradual e súbita |

**Pontos para o Jean decidir antes de começar**

1. **Ritmo até 40.** Hoje a vitória chega em ~10 min, meio dia de 20 min, sem ver uma noite. Crianças contando deixam mais rápido quando a reprodução chegar. Recomendação: na Fase 3, nascer só com comida no celeiro; o ritmo final sai na Fase 4 e no balanceamento, com uma meta como 40 em 2 a 3 dias de jogo (40 a 60 min).
2. **Quem planta e colhe na Fase 3.** Recomendação: quem está livre, chamado pelo campo como as equipes de obra; na Fase 4 vira agricultor soltando no campo. Alternativa: antecipar só a profissão de agricultor.
3. **Consumo sem fome.** Recomendação: consumo e cobertura já na Fase 3, e sem comida só param os nascimentos. Produtividade, mortes e avisos coloridos na Fase 4.
4. **Noite.** Recomendação: obras e campos param à noite e as entregas em curso terminam. São 5 de 20 min a menos de trabalho, a calibrar no balanceamento.
5. **Velocidades.** Recomendação: trazer pausa, 1×, 2× e 3× (4.1) pra rodada 3A, porque com dia de 20 min e safra de 9 min o 1× fica parado demais.
6. **Ilha inicial.** Recomendação: celeiro pronto com 60 de comida e os 3 campos de enfeite do mapa virando campos de verdade, um já verde. Saves antigos ganham o celeiro com 60 ao abrir.
