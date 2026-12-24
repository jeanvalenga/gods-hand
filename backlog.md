# God's Hand · Alpha 0.1

**Godot 4.8 · Ilha de Ávora.** Fase 1 aprovada e 2.1 implementada. Antes de retomar, seguir as [prioridades](#prioridades). O objetivo da Alpha é jogar uma ilha do início à vitória e descobrir se vale começar outra partida. Este arquivo define o recorte da versão. Os números das tarefas remetem ao [plano completo](planejamento.md).

## Prioridades

A ordem atual da Alpha está nas [entregas](#entregas-da-alpha). Marcos anteriores e pendências técnicas seguem abaixo. Os detalhes de cada etapa estão no [planejamento](planejamento.md#antes-de-retomar-a-alpha). **Nenhuma funcionalidade nova começa sem aprovação do Jean.**

1. [x] **Godot AI** integrado (4.6.2) e testado, desativado por padrão. Ver [uso](COMO_RODAR.md#godot-ai-mcp) e [resultados](historico.md#18-dez--integração-do-godot-ai-462).
2. [ ] **Compatibility e Forward+ com iluminação básica.** Validação adiada para depois da Alpha. [Comparação](historico.md#18-dez--comparação-compatibility--forward) feita no branch `teste/forward-plus`, sem merge. Falta validar na GTX 1050 Ti e concluir a migração com aprovação. Ver a [decisão](planejamento.md#renderização).
   - Forward+ com DirectX 12 no Windows. SSAO configurável. Experimentar um pequeno aumento da luz ambiente.
   - Problema do Vulkan anotado para investigar depois. Qualidades Baixo, Médio, Alto e Ultra no futuro.
3. [x] **Fluidez** aprovada pelo Jean e integrada na main (mão, aldeões e Tutu até 729d89e).
4. [ ] **Retomar a Alpha 0.1** pelos itens abaixo.
5. [ ] **Renovação visual geral com o Higgsfield,** no futuro.

Visual: o terreno é o que mais precisa melhorar, depois a vegetação e a integração das construções. Blender, novos pacotes CC0 e modelagem detalhada ficam em espera, com modelos fáceis de trocar e esqueleto humanoide padrão para os NPCs futuros. Aguardam os modelos definitivos: dedos por objeto, animações felinas e emoções do Tutu, posturas de carregar. PC alvo provisório: mínimo GTX 1650, Ryzen 5 2600 e 8 GB; recomendado RTX 3060 e 16 GB. O notebook fica como teste extra. Continuar investigando o custo da simulação dos aldeões. Ver [direção visual](planejamento.md#direção-visual) e [desempenho](planejamento.md#desempenho).

### Alpha 0.1

- [x] Separar a documentação e definir a Alpha 0.1.
- [x] [Simulações de famílias](planejamento.md#famílias-e-autonomia) concluídas. Ver [decisões e critérios de pronto](planejamento.md#população-fome-e-autonomia-antes-da-22), ainda sem implementação no Godot.
- [x] Preparar o atalho de desempenho isolado do save. Medição normal recebida. Repetir em modo diagnóstico. Ver [estudos e métricas](planejamento.md#estudos-antes-de-fechar-o-balanceamento).
- [ ] **Em paralelo**, o Jean pode [testar a versão atual](#checklist-das-17h) sem esperar pelos estudos.
- [ ] Corrigir os problemas da checklist, já aprovados pelo Jean em 18 dez: ver [correções da checklist](#correções-da-checklist-de-18-dez). Jean liberou a 2.2.2.

### Correções da checklist de 18 dez

O Jean testou a [checklist das 17h](#checklist-das-17h) em 18 dez e aprovou tudo abaixo para implementar. **Jean liberou em 19 dez seguir direto até a M8, na ordem: M2, M3, M4, M5, M6, M7, U1, M8. B5 e M1 aprovadas na revisão. B5.1, M1 a M8, U1, U2 e T1 aprovadas na revisão do Claude; segunda revisão do GPT concluída com correções em M6, M7 e M8. Jean liberou a T1 em 19 dez. A 2.2 só depois do OK do Jean. A regra de foco de 19 dez foi substituída. Alt+Tab mantém a partida e a pegada.** Concluir a lista antes da 2.2. Uma tarefa por vez, com teste em `godot/tests/` quando der e a [lista de regressão](#lista-de-regressão-o-que-já-funciona-e-não-pode-quebrar) conferida.

**Bugs**

- [x] **B1 · Entrada do morador corrigida (2.1).** Relato original — Ao concluir a casa, o morador anda até a porta e fica parado na frente, como estátua. Pronto quando: o morador entra, some dentro da casa e volta a sair na rotina normal; vale também depois de reabrir o save.
- [x] **B1.1 · Descanso e reserva de trabalho.** Sem recurso livre, descansar em casa por 10 a 20 s. Só sai antes quem recebeu uma tarefa. Coleta e obras usam a mesma seleção por proximidade, com prazo para liberar reservas e pausa quando o destino está inacessível.
- [x] **B2 · Arrastar no meio da praça vira estrada.** Arrastar com o esquerdo no meio da praça começa uma estrada. Pronto quando: a estrada só começa pela ponta de uma rua ou pela borda da praça; arrastar no resto da praça não desenha estrada e não copia nada.
- [x] **B3 · Estrada em montanha.** Dá para construir estrada subindo a montanha. Pronto quando: existe um limite de inclinação, o trecho acima dele fica com o molde vermelho e não é construído, e o jogo diz o motivo como nas outras recusas.
- [x] **B4 · Árvore plantada sobre estrada.** Soltar uma árvore em cima de estrada (ou rua da praça) planta a árvore ali. Pronto quando: sobre estrada a árvore nunca planta, fica deitada solta no chão e o Tutu consegue recolher, como a árvore arremessada.
- [x] **B5 · Aldeão girando igual barata.** Ao ser arremessado pela mão ou levar tapa do Tutu, o aldeão fica girando sem parar. Pronto quando: ele cai, rola um pouco conforme a força, para, levanta e volta ao que fazia. **Fogo fica pendente:** atingido pelo milagre do fogo, o certo é pegar fogo ou morrer, o que depende do sistema de morte; até lá, não precisa mexer no caso do fogo.
- [x] **B5.1 · Aldeão pegando fogo (aprovado pelo Jean em 19 dez).** Substitui o giro antigo do fogo. Pronto quando: atingido pela bola de fogo, o aldeão corre em pânico em zigue-zague, mais rápido, com chaminhas e fumaça no corpo, por 4 a 6 s; com poço ou água a até 14 m, corre para lá e apaga ao chegar; a chuva em cima apaga na hora; senão apaga sozinho e sobra uma fumacinha; volta à rotina, sem morte nem dano. Quem está perto para e olha, sem fugir. Junto: o deslize da queda (B5) para também no lago e o susto não põe de pé quem está caído.
- [x] **B6 · Esconder a %.** A porcentagem que aparece na tela polui a vista. Pronto quando: a % não aparece mais; se for o andamento da obra, fica só a barrinha.

**Observação para avaliar depois**

- [ ] Uma obra de casa parada ainda chama trabalhadores em `convocar_obras`. Esse comportamento já existia antes da B1.1. Conferir a convocação na pausa e na retomada da obra quando o Jean autorizar.

**Mecânicas aprovadas**

- [x] **M1 · Conexão de estradas limpa.** Hoje várias ligações viram um emaranhado com círculo e peças sobrepostas (print do Jean). Pronto quando: a estrada nova gruda na existente e vira um cruzamento em T ou em X limpo, sem círculo, sem sobreposição e sem ladrilho piscando; testar com várias ligações seguidas na mesma rua.
- [x] **M2 · Mato some já no molde da estrada.** Hoje o mato só some quando o trecho é construído. Pronto quando: o mato some enquanto o molde da estrada passa por cima e volta se o molde for cancelado (o cancelamento continua deixando a vegetação intacta).
- [x] **M3 · Chacoalhar a mão cancela o molde.** Vale para qualquer construção (casa, santuário, totem, estrada), sem precisar do Esc. Pronto quando: mexer a mão rápido de um lado pro outro algumas vezes cancela o molde com um som curto de cancelar; o limite de força é alto, para não disparar ao girar a câmera nem ao mover o mouse normalmente.
- [x] **M4 · Árvore fica na mão.** Pronto quando: a árvore arrancada fica na mão sem segurar o botão; segurar o clique de novo planta no ponto (respeitando B4); Esc ou chacoalhar (M3) solta a árvore, que cai deitada. Substitui a regra antiga de replantar só soltando com a mão parada; atualizar a lista de regressão ao entregar.
- [x] **M5 · Pedra fica na mão.** Hoje a pedra se comporta como a árvore e é plantada ao soltar o botão, o que impede a missão de acertar um aldeão. Pronto quando: a pedra fica na mão depois de pegar; o clique solta e ela sai com a velocidade da mão naquele momento (parada cai, em movimento é arremessada); chacoalhar só cancela se não houver clique; a missão de acertar um aldeão com pedra fica possível.
- [x] **M6 · Fogo visível e lançamento melhor.** Hoje a mão fica vazia com o milagre do fogo ativo e não dá para saber se está pronto. Pronto quando: uma chama aparece na mão enquanto o milagre está ativo e o lançamento tem um efeito mais bonito. Espalhar fogo de verdade fica para depois.
- [x] **M7 · Chuva brota flores e mato.** Pronto quando: além de árvores, a chuva faz brotar flores e mato na grama livre, nunca em estrada, praça, plantação ou construção.

- [x] **U1 · Tema único do Godot (interface).** Fazer depois de B1–B6 e M1–M7, antes do M8. Seguir o [guia de estilo](guia-estilo-ui.md#como-aplicar). Criar `godot/ui/tema.tres` como tema padrão do projeto, com a paleta, os tamanhos e as variações de botão e painel do guia. Empacotar as fontes Cinzel e Alegreya Sans em `godot/ui/fontes/` com o `OFL.txt` de cada uma e crédito na tela de créditos. Migrar as telas atuais para o tema sem mudar o layout. Pronto quando: tela inicial, HUD, barra de construções, Tutu, milagres e avisos usam o tema; não sobra `Color("…")` nem `add_theme_*_override` de cor nos scripts de interface; um teste automático acusa cor solta; o jogo fica com a mesma disposição de antes.
- [x] **M8 · Menu de pausa no Esc.** Fazer depois de U1, antes da 2.2. Seguir o [guia de estilo](guia-estilo-ui.md#painéis-e-janelas). Com molde, árvore ou pedra na mão, o Esc continua cancelando (M3, M4, M5). Com a mão vazia, o Esc abre o menu e pausa o jogo. Itens:
  - **Continuar.**
  - **Salvar e Carregar:** 3 espaços manuais mais o salvamento automático. O save atual (`user://avora.save`, incluindo saves v1) continua abrindo, como salvamento automático.
  - **Opções:** som (geral, efeitos e música); vídeo (tela cheia, resolução, limite de FPS e sincronia vertical; a qualidade gráfica entra depois); idioma; jogo (velocidade e inversão da câmera). As opções ficam salvas entre sessões, separadas da partida.
  - **Idioma:** textos da interface preparados para tradução com o sistema de tradução do Godot. Só português por enquanto; inglês depois, para a Steam.
  - **Sair:** pede confirmação de sair sem salvar quando houver progresso desde o último salvamento.
  Pronto quando: Esc com a mão vazia abre e fecha o menu com o jogo pausado; Esc com algo na mão só cancela; salvar num espaço, sair e carregar devolve a partida igual; o save antigo abre; mudar volume, tela cheia ou inversão vale na hora e continua depois de fechar o jogo; nenhum texto da interface fica escrito direto no código, fora do arquivo de tradução.
- [x] **U2 · HUD reorganizado pelo guia.** Fazer depois da M8, antes da T1. Jean liberou em 19 dez mudar a posição e refazer o layout inteiro se ficar melhor. Seguir o [guia de estilo](guia-estilo-ui.md): no alto ao centro o deus (fé, Essência quando existir, alinhamento); no alto à esquerda a cidade (estoques, moradores); barra de construções, milagres e avisos onde o guia indica. Pronto quando: nenhuma informação ou botão some; nada se sobrepõe nem corta em 960×540, 1280×720, 1920×1080 e 2560×1440, com teste automático.

**Técnico**

- [x] **T1 · Estrutura de cidade.** Fazer depois de B1–B6, M1–M7 e M8, antes da 2.2 e dos sistemas de população e fome. Ver [deus e cidades](planejamento.md#deus-e-cidades). Transformar o que hoje é global (estoques, população, moradias e construções) numa cidade com identificador e dono. Essência (quando existir), conhecimentos, alinhamento, milagres e o Tutu ficam no deus. Só o necessário para os sistemas atuais: uma cidade do jogador em Ávora, sem IA de adversário. Pronto quando: o jogo se comporta igual a antes; os testes passam; saves antigos (v1 e o atual) abrem e são convertidos para a cidade do jogador sem perder nada; os sistemas novos (fome, moradia, autonomia) já leem e gravam na cidade.

**Para depois, sem prioridade agora:** refazer a praça inteira no visual; aba de compras no HUD, prevista para chegar com o Livro da Criação; música de fundo; fogo queimando coisas de verdade; aldeão pegando fogo ou morrendo com o milagre do fogo, junto do sistema de morte. Ver [planejamento](planejamento.md#fora-das-fases).


## Partida da Alpha

| Momento | O que o jogador deve conseguir fazer |
|---|---|
| Início | Começar em Ávora com 16 aldeões, 4 madeiras, 2 pedras e 20 de fé. Conhecer a mão, o Tutu e as missões de Lume e Brasa. |
| Expansão | Distribuir trabalho, coletar madeira e pedra, plantar trigo, alimentar a população, abrir ruas e construir moradias. Usar milagres e recuperar a vila de uma falta de materiais ou comida. |
| Progressão e vitória | Vila com 25 e Cidade com 40 são marcos provisórios. Definir objetivos maiores para vencer a ilha. Permitir continuar depois de vencer e preservar o progresso ao reabrir. A versão atual ainda mostra a vitória aos 40. |

**Critério de entrega.** Completar uma partida com estoque normal, sem comandos de teste. Salvar durante uma obra e uma safra, continuar sem perda ou duplicação e chegar à vitória sem repetir o bônus. Registrar duração em 1×, períodos de espera, clareza dos objetivos e fluidez no notebook. O Jean joga e decide os ajustes antes de ampliar o escopo.

## Entregas da Alpha

Executar uma tarefa por vez, com aprovação. A Alpha usa apenas as partes abaixo das fases 2 a 4. Consultar a especificação pelo número quando for implementar.

- [x] **2.1** · Fichas de casa, santuário e totem, com saves v1. Validação manual pendente.
- [x] **Madeira no mundo** · Parte 1 aprovada na revisão do Claude. Ajuste de equilíbrio entregue com teto de um cortador por dez moradores, mínimo de duas vagas, e parada ao lotar. [Comparação com 300 moradores](historico.md#equilíbrio-do-corte).
- [x] **Logística** · [Parte 1](planejamento.md#madeira-no-mundo) com contorno local, coleta, quatro tamanhos de pilha, pátio, mão, reserva de quantidade e transporte salvo. Aguardando teste do Jean.
- [x] **2.2.1** · Salvar meta, árvore, percurso e tempo restante do corte. Aprovado pelo Jean.
- [x] **2.2.2** · [Armazéns construíveis e estoques individuais](planejamento.md#armazéns-na-22), estoque visível, dica após 0,4 s, entregas por rota, pátios e migração dos saves. Aprovado pelo Jean.
- [x] **2.2.3** · Retirada pelo construtor por rota acessível. A obra mais antiga tem prioridade sobre material disponível. Sem material a equipe fica livre. Contador nos prédios, retomada automática, cancelamento e save dos dois sentidos da viagem. Revisão aprovada até a83755f.
- [x] **Ajustes da 2.2.3** · Estradas usam até quatro madeiras por viagem. Cancelamento local preserva bloqueios e separa pilhas por material e limite. Teste da noite inclui quem ainda está na porta. Medições no [histórico](historico.md).
- [x] **2.2.4** · Pilhas visuais de madeira e pedra em prédios. Recriação ao carregar, devolução do saldo ao cancelar e remoção ao concluir. Medições no [histórico](historico.md).
- [x] **2.2.5** · Construção por estágios, só visual (opção 1 do Jean em 21 dez). Fundação até 20% com laje, paredes até 80% com andaime e acabamento com telhado. O prédio fica em escala 1 e aparece do chão até a altura do andamento. A placa mostra o estágio. Sem campo novo no save. Medições no [histórico](historico.md#225--construção-por-estágios).
- [x] **2.2.6** · Entrega de toras, pedras e pilhas diretamente ao lote de prédios. Preserva reservas, carga em viagem e sobras. Aprovada pelo Jean até 73b2252.
- [x] **Laje em terreno inclinado (2.2.5)** · Altura pelos quatro cantos e centro. A fila de limpeza recorta a vegetação da planta girada e o cancelamento preserva o recorte.
- [x] **2.2.7** · Simulação, ajuste dos tempos e regressão. [Medições](historico.md#227--ritmo-das-obras). Aprovada pelo Jean. Metas cumpridas nas três sementes. Ritmo mais lento na Fase 4 com alimentação e reprodução.
- [ ] **2.8 · Demolição antecipada** · Implementada pelo Claude em 21 dez, revisada pelo Codex. Falta a conferência do Jean jogando. Martelo (botão Demolir e tecla M), destaque vermelho, dica com o que volta e quem perde a casa, confirmação, prédio afundando com poeira e sobra em pilhas no lote. [Detalhes](historico.md#28--demolição-e-realojamento). Felicidade e gestação ficam para quando existirem.
- [ ] **Fase 3 · Economia, agricultura e ciclo de 20 min** (ordem revista pelo Jean e pelo GPTÉCO em 22 dez; [decisões](planejamento.md#decisões-de-economia-da-alpha-22-dez)). Dia e noite de 20 min (2 amanhecer, 11 dia, 2 entardecer, 5 noite), sem estações. Celeiro, campo de trigo por 2 madeiras na aba Vegetação, plantio, crescimento em estágios, colheita, estoque de comida e consumo da cidade. Chuva ajuda a plantação desde o início. Fogo na economia fica pra depois. HUD com população total e capacidade, adultos, crianças e vagas no mouse em cima. Plano em rodadas aprovado pelo Jean em 22 dez ([ideia 15](ideias/15-fase3-fase4-economia.md)); números da comida em [ideias/18](ideias/18-conta-da-comida.md) e visual em [ideias/20](ideias/20-visual-celeiro-e-campo.md). Rodada 3A (dia de 20 min, noite, velocidades) entregue em 22 dez pelo Claude, aprovada pelo GPTÉCO; falta o Jean jogar (CIC-01 a CIC-08 na bateria). Rodada 3B (celeiro e comida) entregue em 22 dez pelo Claude, aprovada pelo GPTÉCO; falta o Jean jogar (CEL-01 a CEL-09). Rodada 3C (campo de trigo) entregue em 22 dez pelo Claude, aprovada pelo GPTÉCO; falta o Jean jogar (CMP-01 a CMP-08). Rodada 3C.1 (menu de construções) entregue em 22 dez pelo Claude, aprovada pelo GPTÉCO; falta o Jean jogar (CON-01 a CON-11). Rodada 3D (plantio, colheita e entrega) entregue em 23 dez pelo Claude, aprovada pelo GPTÉCO; falta o Jean jogar (CMP-10 a CMP-18). **Fase 3 (3A a 3E) aprovada pelo GPTÉCO em 23 dez, até 32cc1d9; falta o Jean jogar.**
  - **3C · o que entrou.** `godot/campos.gd`: os três campos do mapa viraram campos de verdade (o modelo `campo.glb` só esconde), dourado o mais perto do celeiro inicial, verde e broto no começo do estágio. Broto 3 min, verde 3 min, dourado espera a colheita; cresce no tempo da simulação, de noite também. Uma chuva por safra (até 10 m da borda) completa o estágio. Campo construído é a ficha "Campo" do catálogo (2 madeiras, obra de 30 s, aba Vegetação, sem andaime, só chão leve, 9,3 × 9,3 m ≈ 86 m²); pronto, sai dos `fixos` e libera a grade (aldeões passam por cima, como nos do mapa) e começa no broto. `construcao.livre` usa `campos.ocupa` no lugar do retângulo fixo. Dica com a mão livre: estágio, minutos até colher, trabalhadores 0/vagas e "alimenta ≈N" (contas da ideia 18). Save: `campos_iniciais` na cidade e `campo` na obra; saves sem o campo abrem com os estágios da partida nova. Martelo tira o construído (volta 1 madeira) e recusa os do mapa. Suíte `campo_test`.
  - **3D · o que entrou** (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar CMP-10 a CMP-18). Livres ceifam, levam os feixes ao celeiro e preparam a terra de novo; 2 por campo de 86 m², teto de 40% da vila. Faixas de restolho, feixes em pé na borda, feixes nas costas. De noite param e quem está levando termina. Celeiros cheios: os feixes esperam no campo e a safra seguinte espera em pé. A entrega usa a célula livre perto da porta que tem rota até a praça (fecha os dois avisos do GPTÉCO sobre o ponto de entrega). Campo cercado avisa no painel. Espiga do trigo refeita. Suíte `plantio_test`. Detalhes no [histórico](historico.md#rodada-3d--plantio-colheita-e-entrega-23-dez).
  - **Medido para a 3E.** Um campo a 17 m do celeiro, 2 aldeões: primeira entrega em 1min17, tudo guardado em 3min19, plantado de novo em 5min24, safra completa em ~11,5 min sem noite. Na partida simulada até 40 com 4 campos postos aos poucos, entraram ~105 de comida nos primeiros 20 min, e 40 moradores vão comer 200 por dia: rever números ou quantidade de campos na 3E. Os campos atrasam a chegada a 40 em cerca de 1 min (11min07 contra 10min06 na semente 17).
  - **3E · o que entrou** (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar CMP-19 a CMP-23). A vila come 0,25 por morador por minuto, do celeiro mais cheio. Aviso amarelo (menos de 10 min de comida e campos de menos) e vermelho (acabou) abaixo do painel, com a orientação. O mouse no painel mostra os minutos de comida e quantos os campos alimentam. O primeiro campo da partida nasce verde, uma vez só. A dica do campo diz "Alimenta ≈8". Suíte `consumo_test`. Detalhes no [histórico](historico.md#rodada-3e--consumo-e-fechamento-da-fase-3-23-dez). **Com ela a Fase 3 está toda na main**; só fecha quando o Jean jogar. O que rever na Fase 4 está no [planejamento](planejamento.md#decisões-de-economia-da-alpha-22-dez).
- [ ] **Varredura de código e modelos** (aprovada pelo Jean em 22 dez, [plano e medidas](ideias/21-varredura-codigo-e-modelos.md)).
  - [x] **Rodada 1 · Faxina.** Entregue em 23 dez pelo Claude, com revisão separada; falta o GPTÉCO. Sem mudança para quem joga. Saiu o código sem uso (a obra agora só sai pela demolição, inclusive nos testes; o ramo antigo de tronco da física da pedra) e o repetido (dica com espera em `espera_de_dica.gd`). Chapéus, luz da reza e cargas dividem malhas leves. Mapa de caminhos lê a altura pela grade (`chao.altura_em`): 218 ms para 75 ms no começo da partida. Textos do HUD a cada 15 passos e na hora de um nascimento.
  - [ ] **Rodada 2 · Paisagem.** Na main em 23 dez pelo Claude, com revisão separada; faltam o FPS na 1050 Ti e o Jean olhar (PAI-01 a PAI-08 na [bateria](testes/bateria-jogando.md)). Chão em blocos, mar, grama, flores, samambaias e copas novas em `godot/paisagem.gd` e `godot/copas.gd`. A grama some no molde da estrada e volta ao cancelar, sai de vez ao confirmar, e volta com chuva onde um prédio foi demolido. As flores da chuva usam a mesma grama. Saíram `mato.glb`, `campo.glb` (21 MB) e `vegetacao.gd`. Triângulos com 300 moradores: perto de 2.192 para 1.366 mil, longe de 2.058 para 1.015 mil. Save e física iguais. Se o FPS piorar, reverter os três commits "Varredura rodada 2" (6177bb2, 030ee32 e 37b8305).
  - [ ] **Rodada 3 · Construções.** Na main em 23 dez (3ac28a6): santuário, totem e celeiro numa malha só cada, pelo `moldador.gd`. Falta o Jean olhar (PAI-11).
  - [ ] **Rodada 4 · Opções de vídeo e trancos.** Na main em 23 dez (6f38823, 989e1d2, 20a4c3d), com revisão separada. Falta o Jean comparar o FPS nas três qualidades (VID-01 a VID-03).
  - [ ] **Rodada 5 · Pedra com a física da árvore.** Na main em 23 dez, com revisão separada. `pedra_fisica.gd` saiu; tudo em `arvore_fisica.gd`. Falta o Jean sentir jogando (PED-01, PED-02).
- [ ] **Rodada 3C.1 · Menu de construções** (Jean e GPTÉCO, 22 dez; logo depois da 3C). Volta o menu da versão web, com identidade visual própria do Ávora. Entregue em 22 dez pelo Claude, aprovada pelo GPTÉCO (🟡 da dica do armazém por cima dos cartões corrigido: com o menu aberto nada do mundo acende nem mostra dica); falta o Jean jogar (CON-01 a CON-12 na [bateria](testes/bateria-jogando.md)).
  - **3C.1 · o que entrou.** `godot/ui/menu_construcoes.gd`: painel embaixo (30% da altura, acima da barra principal, placa `Catalogo` com borda de bronze), abas `AbaCatalogo` só das que têm algo liberado, cartões `CartaoObra` (miniatura, nome, custo com ícones desenhados de madeira e pedra; o número que falta usa `CustoFalta`, vermelho, sem desativar), descrição no topo do painel com o mouse em cima. Ficha ganhou `conhecimento` (vazio = desde o começo; sem o conhecimento em `deus.conhecimentos` a construção e a aba somem). `godot/miniaturas.gd`: miniatura do próprio modelo num SubViewport (mundo próprio, câmera de três quartos, sol, fundo transparente), uma vez por sessão (`cache` estático), o campo dourado com trigo e a estrada com um trecho de terra; sem tela não desenha. Barra principal `BarraPrincipal` em `avora.gd`, embaixo no centro: `construcao.barra` (Construir, Demolir) — milagres — Chamar Tutu (saiu do cartão do Tutu, que agora só aparece quando ele está fazendo algo e some com o menu aberto). Girar e cancelar só com `construcao.tipo` preenchido. B abre e fecha (com a mão vazia ou com obra/martelo na mão), Esc fecha sem a pausa, clique no mundo fecha, escolher fecha e põe o molde. `construcao.acender()` acende Construir (menu aberto ou construção na mão) ou Demolir (martelo). Suíte `menu_construcoes_test`.
  - **Fica pra depois.** Abas e cartões ainda sem navegação pelo teclado ou controle (B e Esc só). Ícones das abas (espiga, casa, sol entre arcos, caminho) quando vier a arte do Higgsfield.
  - **Painel** abrindo embaixo, ~30% da altura, com a cidade visível atrás. Abas: 🏠 Vila (casa, armazém, celeiro), 🌾 Vegetação (campo de trigo; depois árvores e lagos), 🏛 Fé (santuário e totem), 🛤 Caminhos (estradas e melhorias futuras). As fichas já têm `aba` e `descricao` em `catalogo.gd` (3C); a Estrada entra em Caminhos.
  - **Cartões:** miniatura 3D em perspectiva gerada do próprio modelo (uma vez só, reaproveitada, como a versão web fazia), nome, custo com ícones dos materiais e descrição curta com o mouse em cima. **Não bloquear nem apagar quando faltar material** (decisão da 2.2.3: dá pra começar a obra sem estoque); só o recurso que falta em vermelho.
  - **Barra principal** sempre visível só com [Construir] [Demolir] — [Chuva] [Fogo] — [Chamar Tutu]. Girar e cancelar só aparecem construindo.
  - **Comportamento:** B abre e fecha; Esc fecha o catálogo sem abrir a pausa junto; escolher uma construção fecha o painel e põe o molde na mão; continua dando pra copiar construções clicando no cenário.
  - **Progressão futura:** construções e abas aparecem conforme os conhecimentos são desbloqueados, sem mostrar dezenas de itens bloqueados desde o começo.
- [ ] **Fase 4 · Profissões, autonomia, famílias, crianças, fome, sono e necessidades.** **Desenho aprovado pelo Jean em 23 dez. 4A, 4B e 4B.1 na main e aprovadas pelo GPTÉCO; 4C na main em 24 dez, falta o GPTÉCO; a 4D espera o Jean mandar.** [Decisões](planejamento.md#decisões-da-fase-4-23-dez) e [rodadas](ideias/22-plano-fase4.md): 4A ofícios, marco, auras e painel; 4B idade, sexo e casa; 4C reprodutor e famílias; 4D fome; 4E sono; 4F velhice e fechamento. Profissões soltando no lugar, livre que ajuda na escassez, marco na praça que tira a profissão. Só casal com reprodutor tem filhos (ofício exclusivo), com comida e vaga; coração na casa só indica; compensação de 35 a 65%. Criança que cresce vira livre, sem herdar profissão. Adultos e crianças contam pros 40. Fome sem mortes no Normal (Jean, 22 dez): lentidão de 75% aos 2 min e 40% aos 5 min, agricultores mantêm o ritmo na comida, recuperação gradual, sem perda extra de Fé, sem game over. Mortes só por velhice. Sono entra aqui, junto das necessidades individuais. Conferir que a vila volta a crescer depois de uma escassez.
  - **4A · o que entrou** (23 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO, falta o Jean jogar OFI-01 a OFI-16). Ofícios dados pela mão, marco da praça com painel, auras e chapéus, livre como ajudante, aviso de falta de agricultor, saves antigos com a divisão do plano. Detalhes e números no [histórico](historico.md#rodada-4a--ofícios-23-dez).
  - **4C · o que entrou** (24 dez, pelo Claude, com revisão separada; falta o GPTÉCO e o Jean jogar CAS-01 a CAS-15). Casal com reprodutor, gravidez, parentesco, luto, crianças sem reza, avisos de nascimento. Números no [histórico](historico.md#rodada-4c--casais-gravidez-e-criança-secreta-24-dez). Ficou pra 4F a barriga em três estágios, junto dos modelos novos.
  - [ ] **Aura de verdade no corpo do aldeão** (pedido do Jean, 23 dez; só anotado, não começar sem o ok dele). O círculo, o triângulo e o quadrado no chão são provisórios: trocar por uma aura decente no corpo do aldeão, na cor do ofício. Continua valendo quando ela aparece (painel aberto ou aldeão na mão).
  - **4B · o que entrou** (23 dez, pelo Claude, com revisão separada; faltam o GPTÉCO e o Jean jogar FAM-01 a FAM-11). Idade, sexo e casa de cada um em `godot/familias.gd`, bebê que nasce criança e vira adulto livre em 10 min, casa nova vazia até alguém se mudar, corpo de mulher e de criança, recado de quem cresceu, crianças no painel do mural. Suíte `familias_test`. [Números](historico.md#rodada-4b--idade-sexo-e-moradia-23-dez).
- [ ] **4.4 · Crises no Normal** (dentro da Fase 4) · [Comida e moradia](planejamento.md#crises-da-alpha) com alertas na praça e no HUD. Testar estoque em minutos, retorno único a 1×, lentidão progressiva (75% e 40%) sem mortes por fome, agricultores no ritmo normal e recuperação sem reiniciar a partida.
- [ ] **2.3 a 2.5** · Construir ruas de terra e pedra, pavimentar mantendo curvas e junções, conferir custos, preferência de trajeto e velocidades.
- [ ] **2.6 e 2.7** · Testar reforma entre modelos compatíveis, espaço e ocupação. Casas maiores que 3 vagas entram aqui (decisão de 22 dez). Efeitos familiares e de felicidade ficam para depois.
- [ ] **Balanceamento e partida completa** · Validar os três momentos acima com Tutu, fé, Chuva, Fogo, missões e salvamento.
  - Sugestão do GPT na revisão da Rodada D (22 dez), pra decidir no balanceamento: hoje a árvore em pé tem 12 de madeira, mas entregue pela mão (obra ou armazém) rende 4 e o resto some. Proposta: lenhador cortando a árvore em pé 12, árvore arrancada pela mão 8, tronco derrubado com violência 6, pra mão resolver emergência e os aldeões continuarem valendo. Não mexer antes.

**Futuramente (fora da Alpha, decisão de 22 dez).** [Relógio Solar Divino](ideias/16-relogio-solar-divino.md), mexer no horário (depois do sono), consequências econômicas do fogo e estações. Não atrasam a economia básica.

**Depois da Alpha.** Ficam no [planejamento](planejamento.md) o restante do catálogo, pesca, oficina, mineração avançada, escavadora, famílias, memórias, cultura, guerras e outras ilhas. A escala até Império depende das medições. A renovação visual geral aguarda o Higgsfield. Novas construções podem receber modelos próprios desde já.

### Rodada de 19 dez à noite

Lista do GPT depois do teste do Jean, sobre 54740c6. O Claude faz os itens 1 a 3 e o tempo livre; desempenho, curvas e nuvem ficam para depois.

- [x] **R1 · Árvore e pedra param onde a física deixou.** Sem pulo nem som de cancelar no fim. Só são acomodadas se pararem dentro de um lote, do Tutu ou de outra pedra. Baque de impacto por material (pedra, madeira, aldeão).
- [x] **R2 · Queda dupla do aldeão.** Arremesso, impacto, rola ou desliza, repouso e levanta uma vez só. O repique acontece já caído.
- [x] **R3 · Loop das casas afastadas.** Teste com casas afastadas; o aldeão só sai com destino válido (tarefa, oração ou entrega).
- [x] **R4 · Tempo livre.** Aldeão sem tarefa passeia pela cidade e volta para casa (decisão do Jean em 19 dez). A coleta por conta própria, com chance baixa e maior com profissão, ficou no [planejamento](planejamento.md#população-fome-e-autonomia-antes-da-22) para a 2.2.
- [x] **R5 · Desempenho.** Passos de física limitados a 3, aldeões e animações longe da câmera em ritmo próprio, mato da estrada em fila, custos separados no relatório, volta falhada vira passeio, tempo livre de dia com válvula de segurança. Tabela no [histórico](historico.md#desempenho--tabela-antes-e-depois-19-dez-à-noite).
- [x] R6 · Curvas e movimento natural revisados pelo Claude e integrados na main em 785adb7. [Medições e detalhes](historico.md#r6-em-curvas).
- [x] R7 · Nuvem irregular em camadas, base escura, bordas suaves e movimento interno. Formação e dissipação graduais. Gotas e respingos preservados.

- [x] R8 · Em dobras agudas, o aldeão alcança o vértice antes de mudar de direção. Após 1,5 s sem avanço, tenta uma rota ponto a ponto até o mesmo destino, sem renovar a reserva.

- [x] R9 · Troncos tombam no impacto, preservam 58% do impulso horizontal e usam a física da pedra com mais atrito. Giram ao rolar transversalmente e deslizam no sentido do tronco. O save guarda a fase da queda.

- [x] R10 · Removida a cambalhota de corpo inteiro no impacto. A animação deita o aldeão e a posição acompanha o chão, com repique e deslize, antes de levantar uma vez.

- [x] R11 · Preferência por ruas, praça e trechos prontos, com maior peso para a grama e preferência pelo centro da via nas curvas. Fuga e incêndio mantêm os caminhos de emergência. Antecipada a preferência de trajeto da 2.5.

- [x] R16 · Caminhada na grama a 1,90 m/s e passeio a 1,70 m/s. Ruas dão 25% de velocidade extra. A preferência de rota e os ritmos de templo, fuga e incêndio permanecem iguais.

### Revisão de 19 e 20 dez · integrada na main

- [x] **Guia dourada** · Aparecia ao prolongar uma ponta reta mesmo sem rua paralela. Agora só aparece nessa direção se houver uma vizinha alinhada. O traçado não mudou.
- [x] **Centro da rua** · A grade de passeios ignorava os pesos das bordas. Agora usa os mesmos pesos da grade geral. A fuga continua sem essa preferência.
- [ ] **Junção e demolição** · Cancelar a prévia remove os cantos e mantém a rua original. O martelo da 2.8 já remove um trecho concluído e refaz as duas partes que sobram. Conferir jogando os cantos de outra rua que saía do trecho removido.
- [ ] **Árvores contra casas** · Em 3 de 10 lançamentos contra a Casa1, a base parou na rua. Os aldeões passaram nos três casos, um a 6 cm da base em planta. Conferir de perto se os pés atravessam o tronco. Manter o ponto de repouso físico.

- [x] R13 · Cada aldeão tem casa fixa, com até 3 moradores, e só os moradores entram. Nascimento só em casa com vaga. Sem vaga, o aldeão descansa sentado na praça, o painel mostra "Sem casa N" e ele ganha a vaga mais perto quando surgir. Casa nova abriga primeiro quem está sem casa. Saves antigos com casa lotada são redistribuídos ao carregar. O save guarda a residência (-1 sem casa). Apontar uma casa mostra a ocupação (2/3). A perda de casa já está pronta no código, mas o jogo ainda não destrói casas.
- [x] R12 · Menu inicial com Continuar (o salvamento automático), Novo jogo (pede confirmação quando há save), Carregar (automático e espaços), Opções (as mesmas da pausa) e Sair. A ilha continua girando ao fundo. Saíram o objetivo e os textos longos. Só aparece aviso quando o save não abre. Créditos discretos no rodapé.
- [x] R15 · A ponta da rua pega com até 3 m de folga e ganha um anel dourado sob a mão. A estrada em obra já pode ser continuada pela ponta. Puxada de uma ponta livre, a estrada nova sai na direção da rua e curva aos poucos, sem quina na emenda. A faixa, inclusive a vermelha, tem cinco colunas de través na altura do chão. O chão passava até 0,41 m por dentro dela e agora no máximo 0,08 m, e ela não mergulha mais onde falta chão. Desenhar 60 m custa cerca de 10 ms, antes 7 ms. Longe das pontas, o arrasto continua movendo a câmera.
- [x] Menu principal no menu de pausa (Jean 20 dez). Pede confirmação, grava o salvamento automático e volta à tela inicial, de onde dá para Continuar, começar um Novo jogo ou Carregar.
- [x] R14 · A árvore em pé continua um nó comum. Ao ser arremessada, solta da mão ou do Tutu, ganha um RigidBody3D com tronco (cápsula) e copa (esfera). Ela cai, tomba sozinha, rola no morro e bate em construções, pedras e outras árvores. Ao parar, o corpo some e ela fica exatamente onde parou, sem endireitar nem acomodar. A prova foi com `arvore` e já vale para as quatro espécies. Depósito, Tutu comendo, coleta e save no meio da queda (velocidade e giro) continuam funcionando. A pedra não mudou. Com 20 árvores caindo, o código leva ≈ 0,9 ms por quadro, igual ao de antes. Deitada, a copa redonda apoia a árvore inclinada.
- [x] R18 · Estradas 2 (Jean 20 dez). A estrada nova sai de qualquer ponto de uma rua, pronta ou em obra, com o anel dourado onde ela vai sair. Do meio, ela sai de través e curva aos poucos; da ponta, segue a direção da rua. Fora das ruas e da borda da praça, o arrasto continua mexendo a câmera. As estradas construídas ficaram 40% mais estreitas (1,8 m, `MEIA_LARGURA`), e as dos saves também, porque são refeitas pelo traçado. As ruas de terra do mapa não mudaram. A estrada só pode encostar em outra na ligação do começo ou do fim, por até 5 m. Passou por cima no meio, de comprido ou de través, a prévia inteira fica vermelha e é recusada, então o cruzamento em X deixou de valer.
- [x] Regarrar (Jean 20 dez). Árvore rolando, pedra voando e aldeão no ar podem ser pegos de novo no meio do movimento. A velocidade some e o corpo rígido da árvore é desligado. Ao soltar, vale a regra normal. Se a mão perder o foco (Esc ou menu) ou o jogo for salvo com o objeto na mão, ele volta a cair de onde foi pego, sem ficar parado no ar.
- [x] Junção em T contínua (Jean 20 dez). Onde uma estrada nova sai de uma estrada construída (pronta ou em obra) ou chega nela, dois cantos arredondados (raio 0,8 m) ligam a beira da antiga às beiras da nova. Eles usam o mesmo ladrilho da antiga, com arco e lateral iguais, então a antiga parece abrir para a nova. A faixa nova é recortada fora dos cantos. Os cantos ficam na malha da nova: cancelar devolve a antiga inteira, e o save os refaz ao redesenhar. As ruas do mapa (terra e a rua principal) não ganham cantos.
- [x] Assistência de traçado de estrada (Jean 20 dez). O desvio é medido no plano, do começo da reta até o mouse, então tremida e desnível não entortam. Até 4° mantém a reta, de 4° a 8° suaviza e acima de 8° vira curva. Perto do mouse, o desvio conta como se ele estivesse a 6 m, o que filtra a tremida. A estrada encaixa em 45° e 90° da rua de origem (ou da praça) quando o mouse passa a até 3°. Shift deixa o traçado livre, como antes, e Ctrl faz uma reta perfeita do começo ao mouse (Ctrl não era usado no jogo). Os limites são constantes ajustáveis em `construcao.gd`.
- [x] Paralelismo e guia dourada (Jean 20 dez), na main. Com outra estrada perto (de 0,6 m entre as beiras até 15 m de eixo a eixo) e quase paralela à mira (até 5°), a ponta segue exatamente a direção dela; vale a mais perto, e a curva da vizinha conta pelo pedaço ao lado. O encaixe de 45°/90° da rua de origem vem antes. Enquanto a ponta está encaixada (paralela ou 45°/90°), traços dourados de 0,6 m mostram a direção por 12 m à frente; somem quando ela sai do encaixe, no modo livre (Shift) e ao cancelar ou construir. Ctrl (reta) também encaixa paralelo.
- [x] Teste de desempenho exportado (Jean 20 dez). Um .exe do Windows feito da main com a etiqueta `teste_desempenho` abre direto o `desempenho.gd` em modo diagnóstico (1280x720, sem VSync, FPS livre) com 300, 600, 1.000 e 1.500 aldeões, perto e longe. Grava `resultado-desempenho.txt` ao lado do .exe, com um resumo por vista (média, 1% pior e mínimo em FPS) antes dos detalhes. Usa a pasta própria `Avora-teste-desempenho`, sem ler nem gravar a partida e as opções do jogo. O resumo também vale para o Testar-desempenho.cmd. As populações podem ser trocadas com `-- --populacoes=300,600`.
- [x] Teste de FPS em .exe refeito (Jean 23 dez, `desempenho.gd`). Passa sozinho por Baixa, Média e Alta com 300 a 1.500 aldeões, tabela na tela e num texto ao lado do .exe, Esc guarda o que já mediu. **Achado:** os .exe de 20 dez abriam também a tela inicial, com uma segunda ilha desenhada junto, e a câmera que valia era a dela (a primeira a entrar), tanto no perto quanto no longe. Aqueles números (1050 Ti 30/58, RX 7600 52/150) não são o FPS do jogo; o esperado é que tenham saído piores. Agora ela sai antes de medir e a linha `Alta*` a põe de volta com 300 aldeões, só para comparar. O `Testar-desempenho.cmd` nunca teve esse problema.
- [x] Prolongar rua reto pela ponta era recusado com casas ao lado (print do Jean, 23 dez). Corrigido em `construcao.gd`; ver [histórico](historico.md#estrada-recusada-ao-lado-de-casa-girada-23-dez).
- [x] Nascimento mais lento (Jean 20 dez), revisado e na main (133350e). Nasce um aldeão a cada 30 a 45 s de jogo (antes 8 a 13 s), só de uma casa com casal: dois adultos morando juntos, porque o jogo ainda não tem gênero. O bebê fica na casa dos pais se houver vaga, senão na vaga mais perto. Casa nova continua recebendo um morador na hora, e com alguém sem casa ninguém nasce. Com as casas já prontas, ir de 23 a 40 leva 10,5 min de jogo (antes uns 3 min). Comida, criança crescendo e refugiados ficam para a 4.x.

### Otimização de 20 dez (Claude: simulação e física; GPT: render, animação e gargalos novos)

Resultado do .exe na 1050 Ti do Jean (Compatibility, 1280x720, sem VSync): 300 aldeões 13 a 15 FPS, 600 8 a 9, 1.000 5 a 6, 1.500 4. Na RX 7600 do amigo: 19 a 30, 11 a 13, 9 e 6. A placa 3 a 4 vezes mais forte rendeu só uns 50% a mais, então o limite é a CPU. Meta: 300 aldeões a 30+ FPS na 1050 Ti e 1.500 jogável na RX.

- [x] Otimização da simulação, revisada e na main (042b82b, com folga de 8 m em volta da tela na revisão). Medido sem tela na nuvem com `desempenho_cpu.gd -- --populacoes=300,1500` (p25 por passo de simulação | processo do Godot por quadro, em ms):
  - Antes: 300 perto 6,95 | 25,9; 300 longe 5,07 | 22,2; 1.500 perto 34,4 | 83,1; 1.500 longe 32,2 | 59,9.
  - Depois: 300 perto 5,03 | 19,0; 300 longe 4,25 | 11,8; 1.500 perto 20,8 | 57,3; 1.500 longe 20,7 | 39,2.
  - **Simulação 1 vez por quadro.** Abaixo de 60 FPS o Godot faz até 3 passos de física por quadro, e os aldeões eram simulados nos três. Agora rodam uma vez por quadro desenhado, com o tempo dos passos somado (`avora.simular_aldeoes`). Mão, voos, árvores e pedras continuam em todo passo. A 15 FPS isso corta a simulação a um terço, ganho que a medição acima (um passo por quadro) não mostra.
  - **IA espaçada fora da tela.** Com mais de 60 moradores, quem está fora da câmera ou a mais de 90 m é atualizado a cada 6 passos (antes 3 só pela distância de 45 m), com o tempo acumulado. Quem está em perigo, na mão ou voando continua todo passo. A animação seguiu o ritmo de antes.
  - **Troca de animação.** `animar` regravava o `loop_mode` da animação, que é um recurso compartilhado: cada troca avisava todos os AnimationPlayer (≈0,36 ms por troca com 1.500 aldeões, e o cache deles era refeito). Agora só grava se mudar: 9 µs por troca.
  - **Reserva de tarefa.** `reservar` ordenava todos os livres para pegar os 3 mais perto. Agora guarda os 3 numa passada.
  - Corpos parados dormindo: nada a fazer. Árvore só tem RigidBody3D enquanto se move e pedra só é integrada no voo; paradas, não custam física.
- [x] Animação distante em lotes. No perfil de 90 passos com 1.500, `detalhar_animacao` ficou em cerca de 1,95 ms perto e 1,83 ms longe. A medição anterior do Claude (14 a 18 ms) usou outro ambiente.
- [x] Revisão e executável concluídos. Jean encerrou a otimização até depois da Alpha 0.1.
- [x] R17 · Caminho da porta, na main. Uma casa com a porta a até 2,5 m da beira de uma rua pronta, com a rua à frente da porta, ganha sozinha um caminho de terra de 0,7 m até dentro da rua. Ele segue o relevo, não custa nada nem passa por obra, e não atravessa outros lotes. Na grade dos aldeões ele conta como rua. O caminho surge quando a casa fica pronta ou quando uma rua perto dela fica pronta, e é refeito ao carregar o save. `remover_caminho` tira o caminho junto com a casa, mas o jogo ainda não destrói casas. As 7 casas do mapa já nascem com o caminho.
- [x] Rotas por atividade (Jean 20 dez). Todo aldeão no campo precisa de motivo. Passear anda só em rua pronta, praça e caminho da porta ligados à praça, com destinos nas ruas até 25 m (antes 40) e exceção de até 37,5 m para praça e templo e sem a grama em volta do templo; estrada isolada nunca vira destino. Voltar, trabalhar e rezar vão pela rua até perto do destino quando o desvio é pequeno (até 1,4× a rota direta + 6 m). Coletar vai direto e fugir usa a grade de emergência. O custo da grama não mudou para ninguém. A rede abre pelo menos 0,75 m do eixo, então as ruas de 1,8 m não se partem nas diagonais e curvas, e a suavização confere cada amostra dentro da faixa de verdade. Em 450 s com 30 aldeões, os passos fora da rua caíram de 13% para 0% no passeio e de 6% para 0% na volta para casa; trabalho e coleta seguem indo ao campo.

## Render das cidades grandes · 20 dez

Base `06e4f1d`. Godot 4.8 Linux, Compatibility, Mesa llvmpipe, 1280×720, mesma vila de `desempenho.gd`, semente 42017, câmera a 32/92 m, três passos fixos por vista. Contagem do quadro completo, incluindo sombras. Não são FPS da GTX ou da RX.

| Moradores | Vista | Chamadas antes → com lotes | Primitivas antes → com lotes |
|---|---|---:|---:|
| 300 | perto | 3.236 → 1.434 | 2.959.697 → 2.470.264 |
| 300 | longe | 4.893 → 569 | 3.311.452 → 2.172.051 |
| 1.500 | perto | 6.924 → 1.564 | 4.283.632 → 3.234.994 |
| 1.500 | longe | 12.397 → 771 | 6.061.902 → 3.376.815 |

- [x] Lotes de aldeões acima de 60 moradores e 40 m. Mantém corpo da simulação e paleta. Usa poses do próprio esqueleto a 16 Hz e os níveis de detalhe importados. Volta ao modelo individual a 38 m, ao apontar, segurar, lançar ou cair. Conferir a passagem de distância em movimento.
- [x] Experimento de CPU sem tela, 35 passos de aquecimento e mediana de 90 passos fixos. Com 1.500 perto/longe, simulação de 31,86/40,96 para 18,48/14,15 ms. Intervalo do fim da simulação ao próximo quadro de 20,21/13,07 para 21,60/10,85 ms. Com 300, simulação de 4,12/4,17 para 4,20/3,04 ms e intervalo de 4,09/1,27 para 6,67/3,06 ms. O envio dos lotes tem custo próprio. Valores da nuvem oscilam, validar a soma no executável.
- [x] Cores compartilhadas por material. Ao destruir 32 modelos no teste de aparência, o renderizador sem tela acusou 32 erros de material liberado. Com a paleta compartilhada foram zero.
- [x] Recursos e casas em grupos de 32 m. Destaque, voo, carga e broto ficam individuais. Na estrada concluída de 41 m, 9 superfícies viraram uma com os mesmos UVs. Na vila inicial com essa estrada, chamadas perto/longe de 466/524 para 433/436. Primitivas de 1.829.326/1.729.486 para 1.884.018/1.736.622, porque o descarte passa a ser por grupo. Conferir o saldo em GPU real.
- [x] Perfil com 1.500 longe, mediana de 80 amostras após 20 de aquecimento, em ms. Envio da multidão 5,55 → 4,83, seleção pelo raio 1,62 → 1,12, painel 0,57 → 0,39. Consulta exata mantida para os candidatos próximos do raio. As malhas de carga só nascem quando há algo para levar. Na medição dos 90 passos, com os esqueletos distantes suspensos, simulação perto/longe de 18,48/14,15 para 14,60/11,32 ms e intervalo até o próximo quadro de 21,60/10,85 para 15,64/5,83 ms. Com 300, simulação de 4,20/3,04 para 2,85/1,44 ms e intervalo de 6,67/3,06 para 4,23/0,89 ms.
- [x] Executável de 20/12, relatos do Jean antes da logística. Compatibility 1280×720, sem VSync, MSAA 4×, sombras 4096 px a 110 m. FPS perto/longe com 300, 600, 1.000 e 1.500 moradores, respectivamente. GTX 1050 Ti 30/58, 22/53, 15/43 e 12/34. RX 7600 52/150, 45/127, 30/73 e 22/49.
- [ ] Após a Alpha, avaliar limite de passos de física, qualidade gráfica, aquecimento de shaders (investigar picos de 818 e 308 ms), mais LOD e IA distante, Compatibility x Forward+ e plano B de 800 a 1.000 moradores.
- [x] Revisão do Claude (20 dez, main 61b10eb): aprovado. Suítes, `render_test` e 60 s com 300 aldeões aproximando e afastando a câmera, com save no meio: lotes sempre com o mesmo número de aldeões fora do modelo individual, nenhum sumiço nem modelo duplicado, árvores e casas agrupadas sem cópia visível. CPU sem tela contra 133350e, duas rodadas alternadas (p25 simulação | processo, ms): 1.500 perto ≈ 18 → 11,5 | 40 → 33,5; 1.500 longe ≈ 15 → 9 | 32 → 23; 300 longe ≈ 3,6 → 2,8 | 7,8 → 7,5; 300 perto sem ganho (processo ≈ 14 → 16, dentro da oscilação). O ganho maior, de chamadas de desenho, só aparece em placa de verdade.
- [x] R14 · Tronco parado fica no lugar. A vila contorna e prioriza o corte. Ver Madeira no mundo.

### Comparação final do render

Mesmo cenário, sem alterar o projeto para alternar o renderizador. A contagem inclui passagens extras de sombras e não equivale a tempo de GPU.

| Moradores e vista | Compatibility inicial | Compatibility final | Forward+ Vulkan final | Primitivas finais nos dois |
|---|---:|---:|---:|---:|
| 300 perto | 3.236 | 1.409 | 1.386 | 2.524.956 |
| 300 longe | 4.893 | 497 | 466 | 2.179.187 |
| 1.500 perto | 6.924 | 1.539 | 1.516 | 3.289.686 |
| 1.500 longe | 12.397 | 699 | 665 | 3.383.951 |

- Conferência visual no Linux com Mesa, capturas de 300 moradores. O Vulkan rodou sem o defeito azul naquele ambiente. A vantagem de 23 a 34 chamadas por quadro sobre o Compatibility não demonstra vantagem de FPS na RX 7600.
- A medição isolada sem sombras solares com 1.500 contou 694 chamadas perto e 386 longe. Desligar as sombras retira também passagens de desenho. Reduzir a resolução do mapa por si só não elimina essas chamadas. O projeto mantém 4.096 px e alcance de 110 m.

### CPU após integrar as mudanças do Claude

Godot 4.8 sem tela, `desempenho_cpu.gd -- --populacoes=300,1500`, main `4abd35e` → `f96371f`. Uma execução por versão, no mesmo ambiente Linux. As colunas medem intervalos diferentes e não devem ser somadas. Os tempos variam na nuvem.

| Moradores e vista | Simulação ms/passo p25 | Mediana | Processo ms/quadro p25 | Mediana |
|---|---:|---:|---:|---:|
| 300 perto | 4,63 → 3,73 | 5,41 → 4,17 | 18,30 → 14,17 | 20,90 → 15,33 |
| 300 longe | 3,67 → 2,07 | 4,14 → 2,34 | 12,79 → 9,87 | 14,82 → 9,87 |
| 1.500 perto | 19,06 → 11,25 | 21,70 → 12,19 | 48,99 → 38,28 | 53,63 → 47,71 |
| 1.500 longe | 16,46 → 8,28 | 17,48 → 9,36 | 35,63 → 22,96 | 40,49 → 24,85 |

### Rodada A de 21 dez (pedidos jogando: 25, 12, 23, 22)

- [x] **25 · Trancos ao afastar a câmera** · Interpolação visual de movimento e poses. Em 48 quadros controlados a 95 m, o deslocamento passou de 8 para 48 atualizações. Na vista longe, custo adicional mediano de CPU da multidão de 0,28 ms com 300 e 1,82 ms com 1.500. Falta ALD-16. Revisado pelo Claude em 22 dez (aprovado), com a correção das cores do lote em meia precisão ([histórico](historico.md#rodada-a-de-21-dez--pedidos-jogando)).

Ordem aprovada pelo Jean. Claude implementa; GPT revisa o 25 e o 23.

- [x] **25 · Aldeão desliza com a pose parada.** **Corrigido (Claude, 21 dez à noite):** causa e testes no [histórico](historico.md#rodada-a-de-21-dez--pedidos-jogando). Falta o Jean confirmar jogando (ALD-15). Registro da caça: Monitor novo `godot/tests/animacao_test.gd`: partida nova com 16 aldeões, 4.000 quadros; acusa quem anda 10 quadros seguidos sem o AnimationPlayer avançar nem a perna (UpperLeg.L) mudar a pose global. Passou com `--fixed-fps` 30, 60 e 144, e numa versão de diagnóstico com 56, 96 e 216 aldeões (10 min simulados). Descartado no headless: `animar()` sem reiniciar o passo, `speed_scale` zerado, AnimationPlayer inativo ou em modo manual fora da multidão, esqueleto sem atualizar (a pose global confere com a local) e o modificador `animacao_aldeao.gd`. Sobra o que só existe com tela: skinning do renderizador Compatibility (GPU), LOD da malha importada, ritmo real de quadros irregular no PC do Jean e o lote da multidão (só acima de 60). **Pista do Jean (21 dez, 18h47):** com a câmera bem perto ninguém desliza; só acontece depois de afastar um pouco, mesmo com poucos aldeões. Trocas por distância que existem com menos de 60 aldeões: a camada `animacao_aldeao.gd` desliga a partir de 24–32 m (no headless o esqueleto segue certo dos dois lados) e o LOD automático da malha importada (`modelos/aldeao.glb.import`, `meshes/generate_lods=true`), que só existe com tela. Teste barato no PC: desligar o LOD do aldeão (`lod_bias` alto nas malhas do aldeão ou reimportar sem LODs) e ver se o deslize some. Próximo passo sugerido: rodar o mesmo monitor no jogo de verdade no PC (Godot AI ou modo debug) e, se ele não acusar com o deslize na tela, o problema é de render, não de simulação. **Revisão do GPT (21 dez):** o monitor zerava a contagem nos quadros sem passo de física, então acima de 60 fps não via nem a animação congelada de propósito. **Corrigido (Claude, 21 dez):** monitor em `godot/monitor_deslize.gd`, conta só quadros com física; `animacao_test.gd` agora também congela a animação de todos e exige que ele acuse, a 30, 60 e 144 fps (passou nos três: normal 0 deslizes, congelado 29, 20 e 14). **Diagnóstico no PC do Jean:** build com a etiqueta `diagnostico_deslize` (`godot/diagnostico_deslize.gd`) grava `deslizes.txt` ao lado do .exe: um registro por episódio por aldeão na tela (rotina, distância da câmera, fps, animação e posição, estado do AnimationPlayer, modo, camada procedural, lote, LOD, velocidade), a linha de fim, sinal de vida a cada 5 min, até 300 registros. F8 marca "vi deslizar agora" com o estado dos aldeões andando na tela. Se o Jean marcar F8 e o monitor não tiver acusado ninguém, o deslize é de render (skinning ou LOD), não da simulação.
- [x] **12 · Árvore inteira não entrega na obra.** A mão agora passa à frente de fretes só reservados (cancela, devolve a reserva). Carga já retirada continua contando. Sobra continua na mão até a Rodada D (itens 9/10). Falta o Jean conferir (ENT-01, ENT-02).
- [x] **23 · Aldeão arremessado entra na encosta.** Causa: deitado, o corpo (1,8 m, da raiz à cabeça) ficava sempre na horizontal; morro acima, cabeça e tronco ficavam até 1 m dentro do chão. Agora, deitado, ele inclina com o declive (frente e lados, entre 6° e 50°) e sobe o que uma lombada no meio pedir; ao levantar, volta aos poucos e fica em pé. No voo, o contato com o chão é procurado ao longo do passo. A queda começa sempre em cima da superfície. Teste `testar_encosta` em `avora_test.gd` (antes: cabeça 1,0 m dentro; agora 0). Pedra e árvore na mesma encosta não entram no chão (já não entravam). Revisão independente: GPT. Falta o Jean conferir (ALD-10, ALD-14).
- [x] **22 · Estrada para do nada.** Causa provável do print das 15:32: o limite de 60 m por traçado, que parava em silêncio. Limite agora 120 m (decisão do Jean). Passando do limite, ou numa curva fechada demais, aparece uma faixa vermelha da ponta até a mão e o motivo no aviso; o trecho verde continua construindo. Custo medido no headless (`testar_estrada_120`, CPU da nuvem): até 60 m, média 2,7 ms e pior 9,7 ms por atualização da prévia; de 60 a 120 m, média 6,7 ms e pior 24 ms (só nos quadros em que o traçado cresce). Antes de fechar: o Jean puxa uma de 120 m e diz se engasga; se engasgar, desenhar a faixa só no trecho novo. Falta conferir (EST-13).

### Rodada B de 21 dez · item 11, escala B (na main em 22 dez)

- [ ] **11 · Escala B** (Jean e GPT, 21 dez): aldeões 60%, casas, santuário, totem, armazéns e poço 70%, templo 85%, Tutu 80%, árvores 85%, pedras 80%, mão 85%, câmera inicial 45% mais longe, zoom até a vista larga sem limite novo. Tudo em `godot/escala.gd`. Feito no branch: velocidade e passos dos aldeões e do Tutu proporcionais; caixa de pegar do aldeão com a largura de antes e a altura do corpo; pedra pesa o mesmo de antes; lotes, porta, laje, andaime e corte da obra pela escala do prédio (`Ficha.escala`, `raio_mundo()`); folga dos lotes na grade encolhe com o aldeão; save versão 3, saves 1 e 2 não abrem e a tela inicial avisa; ir ao templo no ritmo normal (Jean). **Revisão do GPT:** duas rodadas (aldeão sem escala corrigido, figurantes, chamas, testes de proporção e de copiar casa com aldeão na frente); liberado pelo Jean em 22 dez. **Praça e estradas 70%:** feitas com o mapa inicial novo (item 1, abaixo). **Falta:** mato e flores ficam como estão até o Jean jogar; Jean conferir ESC-01 a ESC-08 e RIT-01 e medir FPS na 1050 Ti. CPU na nuvem sem diferença acima do ruído (300 e 1.500 aldeões). O ritmo do jogo fica mais lento (aldeão anda 60%): 40 moradores em 632 s no `equilibrio_test`.

- [x] **1 · Mapa inicial sem as ruas de terra, praça e estradas a 70%** (Claude, 22 dez). Só partidas novas: `avora.mapa` 2 (save grava `mapa`; save sem o campo abre no mapa antigo, 1, com tudo como era). Saem as quatro ruas de terra e as trilhas (malhas e vias) e a terra pintada no chão embaixo delas (`repintar_chao_de_terra`). Praça e rua de pedra a 70% em volta do cruzamento (`Escala.PRACA`); estradas novas 0,63 m de meia largura (`Escala.ESTRADA`), ladrilho acompanhando. Templo no fundo da praça (v -8), depósito, poço, Tutu e mão a 70% do centro; 7 casas dos dois lados da rua de pedra, porta para a rua e caminho da porta. Pontas da rua de pedra livres para puxar estrada. Corrigido junto: continuar reto pela ponta livre de uma rua (antes recusava "passa por cima"), assentos dos sem-teto pela praça (32 na praça menor), ponto de passeio na praça fora das construções, aldeão arremessado não para com a beira dentro do lote de uma casa (deslize e giro da queda). Teste `testar_mapa_inicial` e ajustes nos testes que usavam as ruas de terra (alguns emprestam as ruas antigas só como dado). Revisão separada do Claude feita. A praça inteira vai ser refeita depois (Jean). Conferir MAP-01 a MAP-07.
- [x] **Rodada C (22 dez, Claude)** · 19 parede invisível (física na casa de verdade), 8 nada dentro de prédio pronto, 27 impacto de pedra pela força (cambaleia ou cai), 2 mão por cima de telhado, copa e encosta, 20 ponta do indicador no ponto do mouse, 29 mão parada sobre menu. Antes, correções das revisões do GPT (pedrada perto de casa, sem-teto em volta da praça, parada e limites do passeio). Cada item no [histórico](historico.md) e na [bateria](testes/bateria-jogando.md) (MAO-15 a MAO-18, ALD-11, ALD-18 a ALD-20, TUT-05). Falta o GPT revisar. Ficou de fora: tronco arremessado derrubar aldeão (item 10 "onde fizer sentido") e a parte (c) do 19 (reforma vira pilha), que depende das reformas 2.3 a 2.7.
- [x] **Rodada D (22 dez, Claude)** · 9+10+12 soltar sobre a obra entrega na hora e a sobra fica em pilha ao lado (pedra em obra que não usa pedra cai inteira ao lado), 5 pátio com até 2 pilhas de cada material por armazém e ninguém junta nada com tudo cheio (quem carrega fica parado com a carga ou leva direto pra uma obra; ao abrir vaga, pátio primeiro), 24 árvore solta é obstáculo e só vira serviço depois de 20 s e com espaço, 15 copiar obra (tipo e rotação, começa do zero), 4 placa da obra só com a mão em cima, 18 até 3 construtores nos prédios de agora com ganho menor a cada um (1; 1,8; 2,4). Revisão separada em 9+10+12, 5, 24 e 18. 12 suítes TUDO OK no fim. Bateria: ENT-01, ENT-02, ENT-04, OBR-02, OBR-12, OBR-13, OBR-15 a OBR-17, MAD-02, MAD-05, MAD-07, MAD-08. Falta o GPT revisar. **Ficou de fora:** parte (c) do 24 (com tudo cheio, lenhador replanta árvore jogada na beira da estrada), que depende da profissão de lenhador (Fase 4).
- [x] **32a · Passeio perto e longe** (Claude, 22 dez, pedido do Jean de 21 dez 22:46). Antes, sem tarefa, o aldeão só passeava na rede de ruas até 25 m e todos ficavam numa faixa curta. Agora: 45% dos passeios usam a rede inteira ligada à praça (até 90 m, `PASSEIO_LONGE`), os outros ficam perto (25 m); 35% incluem um ponto de grama dos arredores (da metade do raio da vila até 25 m além dela, no máximo 75 m do centro), com 3 m de folga da água e de lotes, fora de ruas, obras, árvores e pedras, a mais de 4 m da rua, e nunca por último quando há ponto de rua depois (a volta pra casa começa na rua). Rota (`rota_de_passeio`): destino na rua vai só pela rua; destino na grama vai pela rua até perto dele quando o desvio é até 1,6 vez a rota direta mais 10 m, e pela grama no resto. Pontos de rua dentro de prédio (o poço no cruzamento) não viram destino. Grama sem rota fica 2 min fora do sorteio. Uma escolha por via e no máximo 8 pontos conferidos por passeio. 300 moradores: passo da rotina 4,8 ms contra 4,5 ms antes; iniciar passeio 0,34 ms. Revisão separada feita. **Parte (b) guardada:** paradas, conversas, reza espaçada, destinos como poço, lago e borda da mata. Conferir ALD-17 e ALD-03.
- [x] **16 · Ritmo** · Sem mudança agora (era observação). Fica no RIT-01 e no balanceamento da Alpha.

### Rodada E de 22 dez (13, 21, 3, 17, 28)

- [x] **13 · Construir em desnível** (Claude, branch `item-13-desnivel`, na main) · O chão medido no lote (7 × 7 pontos) cai em três faixas pela razão desnível/largura (`chao.gd`): até 0,30 (ou 25 cm) é leve, o chão sob o lote fica plano na altura média e a borda se suaviza por 2,5 passos da grade; até 0,65 (e no máximo 3 m) é médio, só o que fica acima do piso é cortado e o prédio ganha uma base de pedra aparente do piso até 35 cm abaixo do chão mais baixo; acima disso é íngreme e fica vermelho com "Terreno muito inclinado". Rua, praça e lote de outro prédio mudam no máximo 12 cm. A colisão do chão virou 196 blocos de 20 × 20 células, e aplainar refaz só os blocos mexidos (25 ms por prédio, contra ~160 ms reconstruindo a ilha inteira). O mato sai onde o chão mudou mais de 15 cm; árvores, pedras e pilhas na borda acompanham o chão. Save: campo `chao` com as alturas dos vértices que mudaram (volta antes das obras ao carregar; saves sem o campo abrem com o chão original) e `base` na obra. A sombra do chão passa a sair da própria malha (a importada era a do chão de antes). Caminhos de terra das portas perto são refeitos. Demolir leva a base junto e deixa o chão plano. Pedra extra pela base ficou de fora (opcional na decisão). Teste `godot/tests/chao_test.gd`; bateria OBR-18. Revisão separada feita.

- [x] **21 · Traçado reto estável** (Claude, na main) · O encaixe mede a distância do mouse à linha reta (`encaixe_por_distancia` em `construcao.gd`), não o ângulo: gruda a até 0,8 m da continuação, dos 90° ou dos 45° da rua de origem e só solta passando de 1,6 m (histerese). Seguir na direção em que a estrada já vai vale pela distância (até 8° de mira, pra não grudar tudo bem perto da origem); virar pra outra direção (45°/90°) também pede o mouse mirando nela (3°) e solta a 1 m, senão volta e retorno viravam quadrado. No meio de curva (menos de 3 m de reta) não gruda. Sem rua ou praça na origem, só o paralelismo. Sem encaixe, a ponta segue reta até 0,6 m de desvio e vira curva aos poucos até 1,6 m. Testes do traçado assistido ganharam os casos de distância (rua curta e comprida) e histerese; dois testes antigos ajustados pro mouse sair de lado. Bateria EST-03.

- [x] **3 · Emenda de ruas de pedra** (Claude, na main) · (a) O ladrilho das ruas novas e dos cantos vai pela coordenada do mundo (`uv_mundo`), no mesmo desenho da rua de pedra do mapa (a relação sai da própria malha dela): ruas que se encontram mostram os mesmos tijolos, também em curva. (b) Cantos arredondados na altura da rua antiga, um fio acima (0,6 cm); cada canto segue o pedaço da rua antiga do seu lado (`via_do_lado`), então saindo de uma curva o canto fica na beira dela, sem ponta saindo. A rua de pedra do mapa agora também ganha cantos (era tratada como terra). (c) Rua por cima de rua sobe 1,5 cm por nível (era 5 cm), sem degrau visível na emenda. A praça só aceita estrada pelas saídas da rua de pedra (como antes); a peça de junção com a borda da praça ficou pronta pra quando a praça for refeita. Testes: junção contínua com altura do canto, rua curva e rua de pedra; R15 ignora os cantos na conta da largura. Bateria EST-01.

- [x] **17 · Demolir rua por trecho inteiro** (Claude, na main) · O martelo sobre a rua acende do cruzamento até o próximo (`rua_em` em `demolicao.gd`): cruzamento é onde a ponta de outra estrada encosta, a rua de pedra, a praça ou uma ponta onde chegam 3 ou mais; onde uma estrada só continua outra pela ponta, a rua segue por ela. Um clique tira todos os pedaços; o que sobra de cada estrada volta como obra própria (sobra menor que 3 m some junto) e as estradas que encostavam nos pontos cortados são refeitas, então o T que perdeu o braço fica reto e o recorte da junção acompanha. A dica avisa as casas que perdem o caminho e não têm outra rua perto da porta (não bloqueia). Shift: só o trecho de 5 m, como antes. Ponta livre (sem nada encostando) ganha acabamento redondo, em toda estrada. Ficou de fora: emendar numa estrada só as duas que se encontram depois do corte (fica um L com os cantos de junção, não uma curva desenhada). Trecho em andamento cortado ao meio perde o avanço parcial (1,5 s de trabalho). Testes em `demolicao_test.gd` (rua até o cruzamento, resto e saída ficam, ponta redonda, toco some, rua emendada pela ponta sai junto). Bateria DEM-06.

- [x] **28 · Argola fora do modo estrada** (Claude, na main) · A argola dourada de mão livre saiu (`destacar_ponta` só no modo estrada, e o jogo não chama mais lá): some sobre o Tutu, sobre a praça e perto de aldeão. No modo estrada, antes de puxar, o molde é um anel fino (0,45 a 0,68 m) na cor do molde, meio transparente, com cada vértice rente ao relevo e com teste de profundidade (`anel_no_chao`), então não desenha por cima de criatura, casa ou árvore. Com o menu do Tutu aberto o anel some. O arrasto da ponta com a mão livre continua puxando estrada (só sem a argola). Teste R15 (anel). Bateria EST-14.

### Rodada F de 22 dez (6, 7, regressão)

- [x] **6 · Martelinho na mão** (Claude, na main) · No modo demolir a mão fecha (curvas e polegar da pegada de pedra) e mostra um martelo feito no Godot (`mao.mostrar_martelo`: cabo cilíndrico atravessando o punho, cabeça de ferro do lado do mindinho), escondido fora do modo. Ao demolir pelo martelo (`demolicao.martelar`), `mao.martelada()` sobe o punho e desce batendo em 0,32 s; o afundar começa depois desse tempo (`atraso_afundar` no tween), os dados mudam na hora como antes. Posição do martelo no punho é provisória (sem tela pra conferir), trocar junto com a arte nova. Bateria DEM-07.
- [x] **7 · Não perguntar de novo** (Claude, na main) · Caixa "Demolir sem perguntar nas próximas vezes" na janela de demolir; marcada ao confirmar, desliga `confirmar_demolicao` em `user://opcoes.cfg` (vale pra todos os saves). Opções → Jogo → "Confirmar demolição" liga de volta (a caixa do menu se atualiza ao aparecer). Sem confirmação, o clique do martelo demole direto; a dica com a mão em cima continua mostrando o que volta e quem perde a casa. Bateria DEM-08.

### Bugs raros (resolver no balanceamento)

- [x] 🟡 **Dois homens numa casa e duas mulheres em outra não formam casal** (GPTÉCO, revisão da 4B, 23 dez). Resolvido na 4C: o casal se forma de qualquer casa e os dois se mudam, trocando de lugar com alguém se tudo estiver cheio.
- [ ] 🟡 **Viúvo e viúva com filhos demoram a morar juntos** (revisão separada da 4C, 24 dez): se cada um vive só com as próprias crianças e nenhuma casa cabe todos, eles esperam elas crescerem (até 10 min) sem aviso. Correção: levar as crianças junto quando couber, ou avisar que falta casa.
- [ ] 🟡 **Pico quando muita gente vira reprodutor de uma vez** (revisão separada da 4C, 24 dez): com 300 moradores e 100 virando juntos, um passo custa 17,5 ms. Jogando, viram um por vez. Ver na otimização.
- [ ] 🔵 **Apontar uma árvore distante com a câmera baixa** (revisão separada da 4B.1, 23 dez): a linha da mão pega a copa até 16 m à frente do chão apontado, então soltar no gramado atrás de uma árvore pode dar lenhador. A prévia avisa; ver jogando se incomoda.

- [ ] 🟡 **Alguém ainda atravessa o lote recém-posto** (revisão separada, 23 dez): `rotinas.bloquear` olha só os pontos da rota, não os trechos. Quem vem de fora em linha reta passa por cima da obra e sai do outro lado; ninguém fica preso. Correção: conferir os segmentos.
- [ ] 🟡 **Aldeão caído flutua numa ladeira aplainada** (revisão separada, 23 dez): `chao_queda` guarda a altura antiga, 0,2 a 0,4 m por uns 3 s. Correção: somar a diferença em `chao.acomodar_objetos`.
- [ ] 🟡 **Detalhe do painel da cidade fora da tela por um quadro** (GPTÉCO, 23 dez): na primeira vez que o mouse passa no painel, a caixa aparece em X = −157 e volta pra X = 18 no quadro seguinte (`rotinas.gd`, linhas 219 a 223 e 2814 a 2820 na 32cc1d9). Correção sugerida: `detalhe.grow_horizontal = Control.GROW_DIRECTION_END`, como no aviso de comida.
- [ ] 🟡 **Campo que voltou a ter caminho continua fora da conta do aviso** (revisão separada da 3E, 23 dez): se o caminho fecha no fim do preparo e reabre depois, `alcancavel` só é reconferido quando o trigo fica dourado (uns 6 min), e o amarelo pode pedir campo sem precisar. Não atrapalha a colheita. Correção: reconferir de tempos em tempos os campos sem caminho.
- [ ] 🟡 **Gravar aceita dados sem um campo obrigatório** (GPTÉCO, 23 dez): sem `fontes`, `arquivo.gravar` devolve certo e `ler` recusa depois. Não acontece jogando. Correção: passar pela mesma verificação da leitura antes de trocar o arquivo.
- [ ] 🟡 **`demolicao.terminar()` chamado duas vezes** (GPTÉCO, 23 dez, e de novo na revisão da 4A): `demolicao.gd:815` tenta tirar de `afundando` um nó já liberado e enche o console do `suprimentos_test`, que encerra a demolição à mão. Conferido na 3c77bee: acontece só no teste, sem efeito na partida. Correção: conferir `is_instance_valid(no)` antes do `erase()` e ajustar o teste.
- [x] 🟡 **`equilibrio_test` com `--sem-designar` acusava a dificuldade esperada como falha** (GPTÉCO, revisão da 4A, 23 dez): cobrava a vitória na mesma faixa da partida com designações. Resolvido na 4B, que já mexia nesses critérios: agora essa modalidade só mede.
- [ ] 🟡 **Criança sozinha com a vila toda cheia** (4B, 23 dez): se os adultos da casa caem no mar e nenhum outro adulto pode sair de onde está, ela mora sozinha até abrir uma vaga. Na 4C ficou mais raro, porque um adulto solteiro vai morar com ela.
- [ ] 🟡 **Pedra ou árvore para em cima da caixa invisível de obra, poço e Tutu** (8 m de altura, `arvore_fisica.refazer_obstaculos`) e aparece no chão ao lado meio segundo depois. Só jogando bem de cima. Correção: usar a altura real de cada um.
Regra de 22 dez: 🔴 que só acontece em cenário montado e 🟡 vão pra cá, em vez de corrigir na hora. Resolver no balanceamento da Alpha ou quando a mecânica for refeita (a logística dos carregadores muda na Fase 4).

- [ ] **Carregador parado com rota presa gasta o orçamento da rodada** (revisão do Claude, 22 dez) · Se o parado mais perto não tem rota, ele é testado em várias obras na mesma rodada e gasta até as 4 tentativas; depois as obras entram em pausa de 5 s. Ideia: se o orçamento caiu e ele não pegou a obra, tirar ele da lista só nessa rodada.
- [ ] **`liberar_parados_para_obras` e `chamar_parados` com muitos parados** · Com 300 moradores todos parados e 6 obras sem equipe, a rodada custava ~16 ms (corrigido pra busca do mais perto em uma passada); `chamar_parados` ainda varre os moradores por obra (~2,5 ms nesse caso). Rever junto da otimização.
- [ ] **Estrada parada pra sempre** · Estrada marcada sem madeira (`parada`) só volta quando alguém paga um trecho; com todos parados antes disso, pode ficar sem gente. Rever com a Fase 4. (1d46507: o aviso agora some assim que a madeira é achada de novo, e trecho sem acesso vira "Sem acesso".)
- [ ] **Ímã em curva dá saltos** (revisão do GPTÉCO de 18385f5, 🟡) · Na estrada curva o molde pula quando o segmento mais perto troca: casa até 1,69 m (com ~8 cm de mira), armazém 2,62 m, celeiro 2,08 m. Sugestão dele: suavizar a direção entre segmentos vizinhos e manter o segmento atual enquanto o próximo não estiver claramente mais perto. Acabamento, sem pressa.
- [ ] **Pátio olha só o armazém da rota em alguns casos e sobra de estrada** · `chamar_parados` atende só obra de prédio; estrada com todo mundo parado é atendida por `liberar_parados_para_obras`. Juntar os dois na Fase 4.
- [ ] **Tutu vai atrás de árvore recém-caída na hora** (item 24) · Só os aldeões esperam os 20 s.
- [ ] **Flores da chuva na borda aplainada** (item 13, revisão separada) · Os tufos guardam a altura de quando nasceram e não acompanham o chão aplainado. Ajustar ou tirar junto com o mato da borda.
- [ ] **Porta alta no desnível médio** (item 13, revisão separada) · No lado de baixo a porta pode ficar até ~1,7 m acima do chão, sem degrau; o aldeão entra pelo chão baixo. A base de pedra não tem colisão (pedra ou tronco atravessa). Ideias: degrau ou rampa na porta, ou girar pra porta ficar no lado cortado.
- [ ] **Trava de 12 cm perto de rua e vizinho** (item 13) · Pode subir o chão um pouco além da faixa da rua ou da laje vizinha. Conferir jogando (OBR-18).
- [ ] **Martelinho com dedos abertos** (revisão do GPTÉCO, Rodada F, 🟡) · Os dedos ainda ficam meio abertos e o cabo atravessa a mão. Acertar junto com a arte nova da mão.
- [ ] **Aldeão dentro do lote do celeiro em save antigo** (revisão separada da 3B, 🟡, não reproduzido) · Ao abrir um save de antes da 3B, o celeiro inicial aparece e quem estiver parado em cima do lugar dele fica dentro do lote. Ideia: depois de restaurar as pessoas, `acomodar` quem estiver no lote, só quando o celeiro foi acrescentado.
- [ ] **Celeiro inicial sem lugar livre** (revisão separada da 3B, 🔵) · Se não houver lugar livre em 39 m, ele fica no lugar de sempre por cima do que estiver lá (só avisa no console). Muito improvável.
- [ ] **Aldeão reza no templo de noite** (revisão do GPTÉCO, Rodada 3A, 🟡) · Quem já estava indo ao templo quando anoitece chega e reza de noite, depois volta pra casa normalmente. Ideia: ao chegar no templo de noite, ir direto pra casa sem rezar (ou cancelar a ida ao templo no entardecer).
- [ ] **Martelo no centro do cruzamento** (revisão do GPTÉCO, Rodada E, 🟡) · Apontando exatamente no centro de um T, a seleção pode pegar os dois lados da rua.
- [ ] **Aviso de 90 instâncias ao fechar a suíte Ávora** (revisão do GPTÉCO, 🟡) · Só no fim do teste headless; sem sinal de vazamento numa partida normal. Ver na otimização.
- [ ] **`tentativas[...].rodadas` em `distribuir`** supõe que todo `reservar` nulo grava a chave; o retorno novo (ninguém em alcance) não grava. Hoje só acontece em "canteiro", então não quebra; trocar por `tentativas.get(id, {}).get("rodadas", 0)` quando mexer ali.

### Correções da revisão do GPTÉCO de 22 dez (depois da 3C)

- [x] **Tutu e o limite do armazém** · Com armazém e pátio cheios ele criava uma pilha nova na grama a cada entrega. Agora reserva o lugar antes de arrancar a árvore (`tutu.onde_guardar`), procura outro armazém ou pátio se perder o destino, e sem lugar nenhum não busca árvore e larga o tronco com a sobra (vira tronco caído pros aldeões). Dica do armazém: "Madeira 94/100 · 6 a caminho · Sem espaço livre". TUT-06.
- [x] **Mão atravessando prédios ao arrastar o mapa** · `mao.gd` desligava a altura de segurança puxando o mapa. Agora puxando conta telhados, templo, árvores, pedras e pilhas (sem o chão: na grama ela agarra a terra como antes); a âncora do arrasto e a câmera não mudam. MAO-19.
- [x] **Estrada em 90° da ponta e recuo da prévia** · Da ponta de uma rua, mirando até 12° de 45° ou 90°, o primeiro passo sai em canto (sem o limite de 15° por metro); fora disso, curva natural; Ctrl e Shift como antes; do meio da rua, igual a antes. Recuo: nos últimos 6 m basta passar perto; mais atrás, só voltando contra o sentido do traçado. EST-15. A pontinha do canto (bico) saiu em 3ee12fe.
- [x] **Partida nova sem campos** (Jean, 22 dez à noite) · Os três campos do mapa saem da partida nova (o modelo antigo segue escondido). Saves da 3C com eles os ganham como campos normais (martelo tira, mão copia), no mesmo lugar e estágio, com o chão aplainado uma vez (`campos.converter_do_mapa`). Os fixos voltam na futura ilha introdutória (planejamento). CMP-01 e CMP-08.
- [x] **Nivelamento entre campos colados** (Jean, 22 dez à noite) · Em ladeira, o chão entre dois campos colados subia em rampa por cima da terra de um deles (o campo novo aplainava na própria média e o chão do vizinho ficava protegido). Agora o colado fica na altura do vizinho (`campos.encaixar` devolve a altura); diferença grande pra média do lote recusa como ladeira. CMP-09.

- **Revisadas pelo GPTÉCO em 22 dez (main até 18385f5): rodada aprovada, 18 execuções OK.** No save do Jean a estrada travada terminou sozinha em 47 s; o vão da praça continua só na estrada já gravada (o encaixe vale pra estradas novas). Os dois 🟡 foram pro backlog (ímã em curva) e pra 3D (ponto de entrega).
- [x] **Ímã das construções** (Jean, 22 dez à noite) · Casa perto de uma rua gruda com a porta virada pra ela, sempre a 0,84 m da beirada (a distância das casas da rua de pedra), seguindo a curva; com outra casa do lado na mesma rua, fica a 5,5 m dela (de centro a centro). Armazém e celeiro (têm frente) só grudam na rua; santuário e totem ficam livres. Shift solta. A estrada desenhada perto da entrada de um prédio que não tem rua gruda na frente da porta (`entrada_da_rua`). Suíte `ima_test`. IMA-01 a IMA-03.
- [x] **Estrada travada em "Falta madeira"** (save do Jean, reproduzido pelo GPTÉCO) · O posto do trecho caiu numa ilhota cercada por quatro casas; sem rota, a obra achava que faltava madeira. Agora o trecho usa o primeiro posto com acesso (lado de costume, oposto, meio); sem nenhum, pula pro próximo e a obra avisa "Sem acesso". EST-16.
- [x] **Tutu bondoso arremessando com o armazém cheio** (revisão do GPTÉCO) · Sem lugar pra madeira ele caía sempre em escolher vítima (100 de 100). Agora só passeia e brinca (5 de 100, a chance normal). TUT-07.
- [x] **Construir em cima de gente** (ideia do Jean, 23 dez) · Gente e Tutu não deixam mais o molde vermelho; quem está no lugar sai, e a obra espera o lote vazio. Aprovado pelo GPTÉCO; falta o Jean jogar (OBR-22).
- [x] **Campo recusado no canto entre dois campos** (print e save do Jean, 23 dez) · A caixa reta do campo girado pegava os aldeões do campo ao lado e o celeiro. O campo confere o lugar de verdade, e toda recusa diz o motivo. Aprovado pelo GPTÉCO; falta o Jean jogar (CMP-24).
- [x] **Tutu repetindo a madeira** (print e save do Jean, 23 dez) · Chegando com o tronco em cima das pilhas do pátio, o lugar do próprio Tutu fazia elas contarem como fechadas: ele largava o tronco e pegava de novo. Com 1 a 3 vagas, trazia 4 e largava a sobra. Agora o Tutu não conta no lugar das pilhas, só sai atrás de árvore quando a carga inteira cabe, e quem larga sem entregar fica 90 s sem buscar. TUT-08. **Parar no 100** (Jean, 23 dez): com os armazéns cheios ele não busca mais, nem pra completar o pátio; se encheu com ele no caminho, entrega uma vez. TUT-06.
- [x] **Bico no canto e vão na praça** (revisão do GPTÉCO) · Saindo da ponta de uma rua, o canto arredondado do lado de fora passava 0,80 m da lateral (1,37 m a 45°); esse lado agora fica reto. A ponta que para a até 1,2 m da praça, vindo na direção dela, entra 0,5 m nela ao confirmar (era 0,34 m de vão). EST-17.

### Sugestões aguardando aprovação do Jean

- [ ] **Quem segue o aviso devia chegar mais folgado nos 40** (4C, 24 dez) · Com 1 reprodutor a cada 5 adultos, que é o que o aviso cobra, a vila chega aos 40 em 58 min, no fim da faixa. Cobrar 1 a cada 4 dá 48 min. Mudar só `ADULTOS_POR_REPRODUTOR` em `familias.gd`; decidir depois de jogar.
- [ ] **Arremesso médio da pedra 15% a 20% mais forte** (GPTÉCO, 23 dez) · No chão plano ela rola menos que antes da rodada 5. Só mexer se o Jean achar curto jogando (`avora.impulso_do_arrasto`).
- [ ] **Placa da obra avisando que espera o dia** (23 dez) · De noite a obra para e nada na placa dela diz isso; só o painel do relógio avisa "as obras esperam o dia". Uma linha "Esperando o dia" na placa evitaria parecer obra esquecida.
- [ ] **Foice na mão de quem ceifa** (3D) · Hoje quem trabalha no campo usa a mesma animação de palmas das obras e do corte. Uma foice ou enxada na mão e um gesto de ceifar deixariam a colheita muito mais viva. Pode entrar junto da arte do Higgsfield ou antes, com um modelo simples.
- [ ] **Saco de trigo quando o campo é demolido** (3D) · Com os celeiros cheios, demolir um campo perde os feixes que não cabem (a dica do martelo avisa, como no celeiro). Daria pra deixar uma pilha de comida no chão.
- [ ] **Campo arrastando o tamanho** (3C) · O plano original da 3C era arrastar de 6×6 a 14×14 m acompanhando as ruas curvas; ficou do tamanho dos campos do mapa (~86 m², decisão do GPTÉCO na revisão da 3A). Dá pra voltar a isso junto com "campos delimitados por estradas" (planejamento 3.2), se a partida pedir campos maiores.

- [ ] **Pedra extra pela base de pedra** (item 13) · A decisão dizia "pode custar pedra extra"; ficou sem custo. Ex.: +1 pedra por metro de desnível no médio.
- [ ] **LODs do chão** (item 13) · A malha refeita do chão nasce sem LODs (o mapa novo já era assim). Ver na fase de otimização.

- [ ] **Rosto distante** · Ampliando a vista de perfil a 55 m no Compatibility, faltou parte do rosto sob o chapéu, inclusive em b772d5a. O penúltimo LOD da pele resolveu na captura, mas passou de 158 para 446 triângulos só nessa superfície. Conferir em zoom normal antes de trocar ou simplificar a malha.


- [ ] **Material por estágio (opção 2 da 2.2.5)** · A obra começa com o material da fundação e pede o resto por estágio. Mexe na rotina dos construtores e pede revisão completa. Jean escolheu a opção 1 em 21 dez e deixou esta para um passo próprio.
- [ ] **Coluna en nos textos** · `godot/ui/textos.csv` só tem pt_BR. Os nomes dos estágios entraram só em português. Criar a coluna en quando o jogo for traduzido.

- [ ] Comparar sombras de 2.048 px e menor alcance para a última faixa em perfil de qualidade separado. Conferir degraus, telhados e transição de sombras ao dar zoom.
- [ ] Testar a mesma cena em Vulkan e Compatibility na RX 7600 e na GTX 1050 Ti antes de decidir se vale mudar a iluminação ou o renderizador padrão.

## Checklist das 17h

- [ ] **ALD-16** · Com mais de 60 moradores, afastar e aproximar a câmera seguindo um carregador. Conferir a passada, a carga e a seleção pela mão.

- [ ] **2.8** · Clicar em Demolir (ou M), passar sobre casa, santuário, totem, armazém, obra e trecho de estrada. Conferir o vermelho, a dica e que templo, depósito inicial e poço recusam.
- [ ] **2.8** · Abrir a confirmação pouco antes de uma casa ficar pronta. Esperar concluir e clicar em Demolir. Conferir se o aviso atualiza os materiais e moradores e a casa continua de pé até confirmar de novo.
- [ ] **2.8** · Demolir uma casa com moradores. Conferir a janela de confirmação, a casa afundando com poeira, as pilhas no lote e os moradores indo para outra casa ou para a praça.
- [ ] **2.8** · Demolir um armazém cheio e um trecho no meio de uma rua. Conferir as pilhas, os carregadores levando tudo embora e as duas partes da rua sem buraco nos cantos.
- [ ] **2.8** · Salvar logo depois de confirmar, carregar e conferir que nada voltou nem duplicou. Conferir o botão Demolir acima da barra de construções e a dica em várias linhas.

- [ ] **2.2.7** · Jogar 15 min do zero em 1× e dizer se o ritmo das obras e das entregas ficou bom.

- [ ] **Laje em declive** · Construir um armazém e uma casa girados em encosta. Conferir as quatro bordas sem capim e cancelar uma obra logo após confirmar. Na outra, olhar com a câmera baixa pelo lado alto quando a laje sumir. Verificar se o terreno esconde a base ou a porta do prédio pronto. Modelo e altura do prédio permanecem iguais.

- [ ] **2.2.6** · Pegar uma árvore e clicar parado no lote de uma casa. Conferir o contador e as toras. Repetir com uma pedra numa casa (recusa) e em um armazém (aceita). Testar também uma pilha de cada material.
- [ ] **2.2.6** · Entregar com construtor a caminho. Conferir a sobra na mão, salvar, carregar e verificar o saldo. Testar Esc, chacoalhar e arremessar sobre o lote sem entrega. Ver se a equipe conclui e o canteiro desaparece.

- [ ] **2.2.5** · Construir casa, santuário, totem e armazém. Conferir a laje no começo, o prédio subindo do chão, a meia parede no meio, o andaime em Paredes e Acabamento e o telhado só no fim.
- [ ] **2.2.5** · Conferir o nome do estágio na placa e, sem material, o contador no lugar dele. Ao terminar, laje e andaime somem e o prédio fica igual a antes, sem mudar a cor.
- [ ] **2.2.5** · Girar a câmera bem perto de uma obra em Paredes: o interior das paredes aparece, sem buracos nem sombra errada. Conferir se a primeira obra da partida não engasga.
- [ ] **2.2.5** · Carregar um save com obra pela metade feito antes da 2.2.5. O prédio volta em tamanho normal, cortado na altura certa.

- [ ] **2.2.4** · Construir uma casa e um armazém. Conferir só toras na casa e também pedras no armazém. Girar a câmera, observar as pilhas crescerem com as entregas e diminuírem durante a obra. Conferir que a mão não as pega, que somem junto com a placa e que estradas continuam sem pilhas.
- [ ] **2.2.4** · Salvar com o armazém pela metade, carregar e comparar as pilhas. Demolir com o martelo e recolher a sobra. A 50% exatos voltam o que sobrou entregue mais 75% do consumido.

- [ ] **Revisão 2.2.3** · Fazer uma rua longa e observar o construtor usar a mesma carga em vários trechos. Cancelar uma extensão parcialmente pronta com tronco caído na junção. Conferir se a rua original continua acessível e os aldeões desviam do tronco. Cancelar uma casa perto de outras e observar se há engasgo.

- [ ] **2.2.3** · Confirmar duas casas com madeira para uma só. Conferir prioridade da mais antiga, contador, equipe livre na espera e retomada após entregar madeira. Comparar a rota até uma pilha próxima com a de um armazém distante.
- [ ] **2.2.3** · Salvar a caminho da fonte e depois com a carga na mão. Recarregar cada vez, conferir os totais e as reservas zeradas no fim. Repetir em estrada.
- [ ] **2.2.3** · Com o martelo, demolir a obra após uma entrega parcial. Conferir pilhas recuperáveis, reservas liberadas e lote livre. Repetir numa estrada em andamento.

- [ ] **2.2.2** · Abrir save antigo e conferir o excedente no armazém inicial. Construir pela barra, copiar e girar. Conferir custo de 10 madeiras e 4 pedras, pilhas no lote, dica ao parar a mão e soma no HUD.
- [ ] **Entregas** · Lotar um prédio e observar aldeões e Tutu indo ao próximo. Lotar todos e conferir o pátio mais próximo. Salvar e carregar durante a viagem e conferir se a carga chega uma única vez.
- [ ] **Câmera** · girar a câmera rápido numa cidade grande e ver se ninguém aparece pulando na beira da tela.

- [ ] **2.2.1** · Salvar quando o aldeão já cortou uma madeira. Carregar e conferir que termina na mesma árvore, completa a carga prevista e entrega uma vez. Repetir com poucas vagas no depósito.

- [ ] Equilíbrio do corte · Com o depósito cheio, conferir que os aldeões deixam árvores em pé, liberam ruas com troncos caídos e entregam o que já carregavam. Gastar madeira e conferir que usam o pátio e voltam ao corte sem mobilizar a vila inteira.

- [ ] Derrubar um tronco atravessado na rua. Conferir se fica onde parou, os pedestres contornam e um aldeão vai cortar. Pegar o tronco antes do corte e conferir se o caminho libera.
- [ ] Salvar durante o transporte, carregar e conferir uma única entrega. Com 100 madeiras, observar as pilhas no pátio. Gastar madeira e conferir que a vila volta a buscar o excedente.
- [ ] Pegar uma pilha pequena e uma grande, sentir a diferença no arremesso, soltar e recolher. Conferir se o molde de obra respeita a pilha.

- [ ] **Nascimento** · Jogar uns 10 minutos construindo casas e ver se o crescimento ficou num ritmo bom: casa nova ganha 1 morador na hora e os outros chegam aos poucos.
- [ ] Afastar e aproximar a câmera em uma multidão. Conferir passos, variedade dos chapéus, cores, sombras, seleção e arremesso.

- [ ] **Desempenho no PC de casa** · Baixar Avora-teste-desempenho.zip (Biblioteca do projeto), extrair, abrir o .exe e deixar uns 5 minutos na frente. Mandar o texto do resultado-desempenho.txt que abre no fim (300, 600, 1.000 e 1.500 aldeões).

- [ ] **Regarrar** · Jogar uma árvore no morro e pegar de novo enquanto rola. Fazer o mesmo com uma pedra no ar e com um aldeão arremessado. Conferir que nada sai voando sozinho ao pegar.

- [ ] **Junção** · Puxar estrada do meio de uma estrada construída e ver os cantos arredondados com o ladrilho seguindo a antiga, sem a beira dela atravessando a emenda.

- [ ] **Traçado** · Puxar estradas retas com a mão tremendo um pouco e por cima de morro, e ver que saem retas. Fazer curvas de verdade, virar a 90° da rua de origem e conferir o encaixe. Segurar Shift (livre) e Ctrl (reta perfeita).

- [ ] **Paralela** · Puxar uma estrada ao lado de outra, quase paralela, e ver que encaixa certinho com a guia dourada pontilhada à frente. Ver que a guia some ao sair do encaixe e com Shift. Prolongar uma ponta reta sem paralela e conferir que não aparece guia.

- [ ] **Menu principal** · Esc, Menu principal, Ir ao menu. Voltar à tela inicial com a ilha girando, Continuar trazendo a partida de volta e Novo jogo pedindo confirmação.

- [ ] **R14** · Jogar árvores no morro, contra casa, contra outra árvore e no depósito. Soltar em pé e ver tombar. Ver se rola demais ou de menos e se a árvore deitada, com a copa apoiada no chão, fica natural. Conferir que nada pula quando para.

- [ ] **R17** · Ver o caminho de terra das casas do mapa e de uma casa nova colada na rua. Conferir que ele não fica largo demais e que não aparece em casa longe da rua.

- [ ] **Rotas** · Com a cidade sem tarefa, ver os aldeões passeando só nas ruas, na praça e nos caminhos das portas, sem ninguém perdido no campo. Quem coleta ou constrói continua indo ao campo.

- [ ] **R18** · Puxar estrada do meio de uma rua e de uma em obra e ver o anel. Ver a largura nova (casas coladas na rua, aldeões andando, mato limpo). Tentar passar por cima de uma rua e cruzar no meio: tudo vermelho.

- [ ] **R15** · Puxar estrada da ponta de uma rua pronta e de uma em obra, chegando de lado, e ver o anel. Desenhar sobre morro e beira de água e ver a prévia (verde e vermelha) colada no chão. Puxar de lado a partir da ponta e ver a curva sem quina. Arrastar perto da rua, longe da ponta, e ver a câmera mexer.

- [ ] **R12** · Abrir o jogo com e sem save. Conferir a janela enxuta, o rodapé dos créditos, Carregar e Opções voltando para a tela inicial com Esc, e o Novo jogo pedindo confirmação.

- [ ] **R13** · Apontar casas e ver 3/3. Num save antigo com muita gente, conferir quem fica sentado na praça e o aviso no painel. Construir uma casa e ver os sem casa irem para ela.

- [ ] **R16** · Acompanhar um coletor e um aldeão passeando na grama e na rua. Conferir o ritmo dos pés, o ganho de velocidade e as curvas.

- [ ] **R11** · Observar entregas entre casas e depósito, uma estrada em L e outra incompleta. Conferir se usam a rua, saem para alcançar a árvore e não dão uma volta enorme para um destino próximo.

- [ ] **R10** · Arremessar com a mão e com o Tutu e acertar com pedra. Conferir de lado se o corpo deita sem girar para dentro do chão e levanta uma vez.

- [ ] **R9** · Soltar na encosta, arremessar de lado, observar colisões com pedras, casas e árvores, salvar rolando e pegar de novo em pé.

- [ ] **R8** · Observar cruzamentos e entregas no lugar do print. Distinguir pausas de passeio de aldeões andando sem sair do lugar.

- [ ] **R6** · Conferir esquinas, freio, olhar, meia-volta, saída pela porta, pânico e Tutu contornando casas. Afastar e aproximar a câmera. Comparar o diagnóstico do Windows na mesma máquina e configuração.
- [ ] **R7** · Visual aprovado pelo Jean. Falta confirmar a retomada pelo save durante a chuva.

**Revisão após o teste do Jean** · Fogo e física da pedra aprovados. Conferir primeiro os ajustes novos.

- [ ] Pegar árvore, pedra e aldeão sem segurar. Usar o segundo gesto para soltar ou lançar. Esc solta, outro Esc pausa. Testar também Alt+Tab. Chacoalhar um projeto deve deixar só poeira, sem consumir material.
- [ ] Soltar uma árvore e ver a base tocar o solo antes de tombar. Segurar o segundo clique por 0,3 s planta na grama. Na via, cai.
- [ ] Clicar no Tutu em movimento, escolher carinho, tapa e seguir sem perseguir o menu. Clicar fora libera o Tutu. Ver cauda dos dois lados, ombros, patas e orelhas de perto.
- [ ] Observar uma casa sem recursos livres por um minuto. Ninguém deve sair sem destino. Liberar uma árvore e observar a reserva individual.
- [ ] Usar chuva em terreno inclinado e examinar gotas e respingos. Repetir o teste de desempenho na opção 2 e enviar o cabeçalho e as oito vistas.

**Rodada de 19 dez à noite**

- [ ] R1 · Jogar pedras e árvores em vários lugares, perto de árvores, casas e no morro. Elas devem parar onde caíram, sem pular no fim, e soar como um baque de pedra ou de madeira, não como cancelar. Jogar uma pedra num lote ainda a tira de cima da casa.
- [ ] R2 · Arremessar aldeões com a mão (forte e fraco), deixar o Tutu jogar um e acertar um com pedra. Cada um deve cair uma vez (com um pulinho já deitado), deslizar, ficar no chão e levantar uma vez só.
- [x] R3 · Jean confirmou que acabou o loop das casas.
- [ ] R4 · Com poucas árvores livres, observar os aldeões que ficam sem tarefa: de vez em quando um sai de casa, anda devagar por ruas e pela praça perto de casa, para um pouco, segue e volta. Soltar uma árvore perto de quem está passeando: ele deve ir buscá-la.
- [ ] R5 · Rodar o Testar-desempenho.cmd na opção 2 e mandar o texto: agora cada vista tem a linha de custos (processo, física, render CPU e GPU). Observar também se, com muita gente, os aldeões longe da câmera andam e animam normal (eles atualizam 20 vezes por segundo) e se o jogo não fica lento demais quando o FPS cai.

**Conferências anteriores**

- [ ] Arraste o chão com o esquerdo para frente, para trás e de lado. Confira os dedos firmes na terra, o esforço do pulso e a mão relaxando ao soltar, inclusive com a câmera girada.

- [ ] Testar-desempenho.cmd usa as opções salvas e registra renderizador, driver, resolução, qualidade e sombras. Rodar no Windows, comparar o cabeçalho com o jogo e repetir as oito medições.

- [ ] Fogo na palma aberta com núcleo animado. Conferir de perto chamas arredondadas, fumaça, rastro, aldeões e cancelamento sem custo de fé.

- [ ] Chuva passa de sete para quatro ou cinco árvores no máximo, média de 36% a menos em área livre. Conferir a densidade, flores e mato, inclusive após salvar e continuar.

- [ ] Orelhas do Tutu encaixadas na cabeça, com base fixa e ponta flexível. Observar pelo, forro e contorno durante o olhar, o carinho e o susto.

- [ ] Mão unificada. Testar primeiro clique curto e demorado, depois pressionar de novo e soltar rápido ou devagar com aldeão, pedra e árvore, chacoalhar um molde, reerguer tronco e plantar apenas árvore. Conferir quique, ladeira, colisão e missão da pedrada. Próximo passo pendente — definir dano e reparo de construções.

- [ ] Tutu ganhou ombros e coxas mais cheios, cotovelos e joelhos flexíveis e patas presas aos ossos. Ver de perto ao andar, correr, receber carinho e erguer tronco.

- [ ] Alt+Tab mantém a partida e a mão. Conferir árvore e bola de fogo ao soltar fora da janela e voltar, inclusive em outra tela. Testar Esc para cancelar e depois pausar.

- [ ] Abertura implementada. Conferir a órbita e os pedestres na praça, legibilidade do painel e retorno à câmera salva ao continuar.

Itens anteriores de 18 dez · Godot 4.8 no Windows, F5. Conferir o save existente antes de iniciar outra partida. Respostas do Jean em 18 dez anotadas em cada item; as correções estão em [correções da checklist](#correções-da-checklist-de-18-dez).

- [ ] Revisão M6–M8 · Com pelo menos 40 de fé, segurar a bola de fogo e usar Alt+Tab. Voltar e conferir que a fé foi preservada. Lançar uma bola e conferir o desconto único de 40. Salvar em um espaço durante a chuva e recarregar. Conferir se ela continua sem excesso de flores e se o Esc funciona. A falha de leitura de arquivo já tem teste automático com save temporário.
- [ ] Desempenho · Fechar o jogo e abrir [Testar-desempenho.cmd](COMO_RODAR.md#teste-de-desempenho) no notebook. Deixar a janela ativa até terminar os oito cenários. Compartilhar o texto de desempenho.txt.
- [ ] T1 · Abrir o jogo com o save que você já tem (ele é de antes da T1): tudo deve voltar igual, com estoques, aldeões, casas, obras, fé, alinhamento, Tutu e missões. Jogar uns minutos, salvar, fechar e abrir de novo. Nada muda no jogo; é só a base para as próximas fases.
- [ ] U2 · Conferir o HUD novo em janela pequena e em tela cheia: no alto à esquerda a cidade (porte, madeira, pedra, população); no alto ao centro o deus (fé, em oração, alinhamento e a barra Cruel/Bondoso); no alto à direita Silenciar, Menu, missões e atalhos; embaixo construções à esquerda, aviso no centro e milagres e câmera à direita, com o cartão do Tutu acima. Nada pode cortar nem se sobrepor. O botão Menu abre a pausa. Dizer se a disposição ficou melhor que a antiga.
- [ ] M8 · Com a mão vazia, apertar Esc: o jogo pausa (aldeões parados) e abre o menu. Esc de novo fecha. Com molde, árvore ou pedra na mão, o Esc só cancela. Salvar no Espaço 1, jogar um pouco, carregar o Espaço 1: volta igual. Salvar de novo no Espaço 1 pede confirmação. Com o menu aberto, aldeões, Tutu, fogo e chuva ficam congelados. Sair e Continuar abre o salvamento automático. Em Opções, mexer no volume de efeitos e música, tela cheia, resolução, limite de FPS e inverter a câmera: vale na hora e continua depois de fechar o jogo. Sair com progresso pede confirmação.
- [ ] U1 · Abrir o jogo e conferir a tela inicial (título em Cinzel, texto em Alegreya Sans, Jogar em ouro, Zerar com borda vermelha clara), o HUD, a barra de construções, os milagres (cinza e desativados sem fé), o cartão e o menu do Tutu (Tapa em vermelho), o aviso, a barra das obras e o “Falta madeira”. Nada pode cortar nem se sobrepor, em janela pequena e em tela cheia. Dizer se o texto ficou legível e se o tom combina.
- [ ] M7 · Fazer chover na grama, perto de uma estrada e da praça. Além das árvores, devem brotar aos poucos tufos de mato e flores coloridas (amarelas, brancas, rosas, lilases e vermelhas), nunca na estrada, na praça, na plantação ou perto das construções. Puxar uma estrada por cima: as flores somem como o mato. Salvar e continuar: as flores continuam lá. Ver se o tamanho e as cores combinam com a ilha.
- [ ] M6 · Escolher Fogo com fé suficiente: a bola deve acompanhar a palma aberta. Arremessar: deve aparecer um clarão na mão, um rastro de fogo e fumaça no ar, e na explosão um clarão maior e fumaça subindo. Esc apaga a chama da mão. Jogar no mar também. Ver se pesa.
- [ ] M5 · O primeiro clique, mesmo demorado, mantém a pedra na mão. Pressionar de novo e soltar com a mão parada (cai ali) e mexendo rápido (arremessa na direção do movimento). Acertar um aldeão: ele deve cair, rolar e levantar como na B5, e a missão de acertar um aldeão deve contar. Chacoalhar sem clicar solta a pedra.
- [ ] M4 · O primeiro clique, mesmo demorado, mantém a árvore na mão. Andar com ela, girar e aproximar a câmera. Segurar o clique na grama para plantar, numa estrada para ver que fica deitada e perto do Tutu ou do depósito. Clique curto parado (cai deitada) e em movimento (arremessa). Esc e chacoalhar soltam deitada. Dizer se 0,3 s para plantar está bom.
- [ ] M3 · Com o molde de casa, santuário, totem e estrada na mão, chacoalhar o mouse rápido de um lado para o outro umas três vezes. O molde deve sumir com um som curto e poeira. Mover o mouse normal, girar a câmera com o direito ou o central, arrastar o mapa e mexer devagar não podem cancelar. Dizer se o chacoalhão está fácil ou difícil demais.
- [ ] M2 · Passar o molde da estrada por cima de mato alto. O mato deve sumir conforme a faixa avança, voltar quando o mouse recua a ponta e voltar todo com Esc. Ao confirmar, o mato da faixa inteira some e não volta, nem ao salvar e continuar. Ver se desenhar uma estrada longa sobre muito mato dá engasgo.
- [ ] B5.1 · Jogar a bola de fogo em cima de um aldeão longe da água. Ele deve correr em zigue-zague com chaminhas e fumaça por uns 4 a 6 s, apagar sozinho deixando uma fumacinha e voltar ao trabalho. Repetir perto do poço e perto do lago: ele corre para lá e apaga ao chegar. Repetir e chover em cima: apaga na hora. Os aldeões perto devem parar e olhar, sem fugir. Ver se as chamas ficam no tamanho certo no corpo e se pesa com vários pegando fogo.
- [ ] M1 · Puxar várias estradas da mesma rua de ladrilho, dos dois lados, e uma atravessando a rua. Cada encontro deve virar um T ou um X reto, rente à beira, sem peça redonda, sem pontas esticadas e sem ladrilho piscando ao girar a câmera. Fechar um círculo no próprio traçado e encostar na praça e numa rua de terra. Abrir um save com estradas antigas emaranhadas: elas devem aparecer recortadas, sem as peças redondas. Ver se o degrau de 5 cm da estrada nova sobre a antiga incomoda.
- [ ] B5 · Arremessar um aldeão devagar e depois bem forte na grama. Ele deve cair de frente na direção do arremesso, dar uma cambalhota quando o arremesso for forte, deslizar um pouco, ficar deitado um instante, levantar e voltar à rotina, sem girar no lugar e sem afundar no chão. Soltar com a mão parada não derruba. Esperar o Tutu jogar um aldeão e conferir a mesma queda. Pegar um aldeão caído e soltar: ele deve ficar em pé. Salvar e continuar com alguém caído: deve voltar em pé. Fogo e pedra na cabeça continuam como antes.
- [ ] B6 · Começar uma casa e uma estrada. Conferir se as barras acompanham as obras ao girar e aproximar a câmera, se “Falta madeira” aparece e some ao retomar e se a barra desaparece ao concluir. Conferir as ações do Tutu e a vitória sem porcentagens.
- [ ] B4 · Soltar com a mão parada na praça, numa rua de terra e numa estrada construída, longe do depósito e do Tutu. A árvore deve ficar deitada. Salvar e continuar, verificar se o tronco permaneceu no lugar. Conferir se o Tutu consegue levá-la ao depósito e se outra árvore replanta na grama.
- [ ] Revisão B1.1–B3 · Observar se o Tutu volta a interagir com moradores livres. Após uma pausa de 5 s por falta de caminho, conferir se o mais próximo volta a concorrer. Arrastar nas dobras das trilhas leste, oeste e sul deve mover a câmera. Experimentar também cortar uma encosta de lado acima de 25°.
- [ ] B3 · Com madeira disponível, puxar uma estrada do plano até uma encosta acima de 25°. Conferir o trecho íngreme vermelho e o aviso “Terreno muito inclinado”. Clicar e verificar que nenhuma obra começa. Recuar até o trecho suave e confirmar a construção.
- [ ] B2 · Arrastar com o esquerdo no piso livre no meio da praça deve mover o mapa. Puxar uma estrada pela borda e pela ponta de uma rua pronta. Conferir se o botão Estrada ainda permite ramificar no meio da rua.
- [ ] B1.1 · Sem recursos livres, observar o descanso de 10 a 20 s (normal de 1 a 5 s). Liberar uma árvore e conferir que só um coletor sai. Iniciar casa e estrada, conferir até três trabalhadores por obra e pegar um deles com a mão. Ver se o trabalho continua com outro livre.
- [ ] 2.1 · **Jean 18 dez: cópia e giro da casa, molde e quantidade de casas certos; falta conferir a correção da entrada ([B1](#correções-da-checklist-de-18-dez)).** Abrir uma partida anterior e conferir população e vagas. Copiar uma casa pelo esquerdo e girar. Sem madeira, o molde deve ficar vermelho. Com 6 madeiras, construir em terreno livre, sair no meio e continuar. Ao concluir, conferir mais 3 vagas e observar o morador sumir na porta. Fechar enquanto estiver dentro e continuar. Ele deve sair pela mesma porta e retomar a rotina, sem duplicar população ou vagas.
- [x] **Aprovado pelo Jean em 18 dez.** Arrastar com o botão central e com o direito sobre chão, casa e estrada. Ambos devem girar e inclinar sem copiar. Rolar a roda sem molde de prédio deve dar zoom.
- [x] **Aprovado pelo Jean em 18 dez; pediu também cancelar chacoalhando ([M3](#correções-da-checklist-de-18-dez)).** Copiar pelo esquerdo, soltar, girar a câmera com o central e girar o prédio com a roda. Confirmar que o molde fica na mão até clicar ou cancelar com Esc. Conferir o alinhamento automático antes de girar o prédio.
- [ ] **Jean 18 dez: mato some na construção; pediu sumir já no molde (M2), conexões limpas (M1), estrada em montanha (B3) e praça virando estrada (B2).** Desenhar sobre mato e cancelar. A vegetação deve continuar intacta. Construir uma curva e um cruzamento com pouco estoque. Desde a M2, o mato sai da faixa inteira ao confirmar, inclusive dos trechos ainda sem trabalho. O mato das laterais fica.
- [x] **Aprovado pelo Jean em 18 dez.** Em palavras simples: começar uma estrada com pouca madeira, para ela parar no meio; fechar o jogo; reabrir; repor madeira e ver se a obra termina sozinha, sem travar quando começa um trecho novo. Sair e continuar com obra parcial. Verificar a limpeza, repor madeira, acompanhar os trabalhadores até 100% e reabrir a partida. Observar se há travamentos quando um trecho começa.
- [ ] **Jean 18 dez: árvore plantando na estrada (B4), árvore e pedra devem ficar na mão (M4, M5), aldeão girando (B5); praça feia fica para depois.** Girar em volta dos telhados, conferir a praça, árvores e desempenho. Testar pegadas, Tutu, cargas, menu e aldeões contornando os prédios por três minutos.
- [ ] **Jean 18 dez: fogo sem chama na mão (M6), chuva pode brotar flores e mato (M7), esconder a % (B6); som e crescimento até Cidade com 40 moradores aprovados; música, aba de compras e fogo queimando ficam para depois.** Conferir abertura com save, leitura do HUD, som, milagres, missões, crescimento até Cidade e fluidez com 40 moradores.

### Detalhes dos testes de estrada, câmera e cenário

- Etapa 10: construir estradas e ver todas chegarem a 100%. Encostar uma estrada nova numa rua de terra, numa rua de ladrilho e na borda da praça e ver se liga sem grama no meio. Cruzar duas estradas e fechar um círculo e ver se a peça de junção ficou bonita.
- Etapa 11: ver os aldeões indo no armazém, levando madeira e andando junto da estrada trecho por trecho; com 2 ou 3 na obra, cada um num trecho. Aldeão de pedra carrega a madeira da estrada sem mostrar as toras na mão (só o de madeira mostra).
- Etapa 9: clicar numa rua, desenhar uma curva e voltar o mouse por cima para apagar um pedaço. Fechar um círculo e cruzar outra rua nova, ver se a junção fica limpa (sem ladrilho piscando por cima). Construir uma estrada longa com pouca madeira e ver ela parar e voltar sozinha. Ver se os aldeões trabalham no trecho certo.
- Etapa 8: passar o molde da casa ao longo de uma rua e da praça e ver a porta virar para elas. Girar com a roda e ver que ela não volta sozinha.
- Etapa 7: ver se a ilha ficou com mais mato sem pesar no notebook (FPS parecido com antes).
- Etapa 6: construir uma rua ligada à praça e ver se, pronta, ela fica igual ao ladrilho da praça (cor, tamanho das pedras e direção).
- Etapas 4+5: escolher Casa na barra, girar com a roda e com R, clicar no chão para construir. Arrastar uma casa pronta, soltar, ver o molde seguir o mouse, girar a câmera com o botão direito e construir com outro clique. Esc deve cancelar.
- Etapa 3: começar jogo novo e ver se a praça e as ruas estão sem árvores, e se as 3 frutíferas ficaram bonitas na grama ao lado.
- Etapa 2: tentar puxar estrada para dentro da praça (fica vermelha) e ligar uma estrada nova na borda da praça (fica verde).
- Etapa 1: girar a câmera em volta do depósito, das casas e do poço, de perto e de longe, e ver se o telhado fica estável.

Complementar com o encaixe dos dedos, chapéus e cargas em movimento, carinho e tapa, ritmo de fé e entregas, volume dos sons, console e HUD em janela pequena. Conferir gestos em tela de toque real quando disponível. No Godot, o botão central gira a câmera. Na web, conferir a cópia e o desvio separadamente.

## Fluxo de cada rodada

1. Seguir a ordem do backlog, uma tarefa por vez. Ao terminar cada fase, esperar o Jean jogar e aprovar antes de começar a próxima.
2. Analisar a solicitação, apresentar a recomendação e esperar a aprovação do Jean antes de implementar uma mudança ou correção. Anotar sugestões em [ideias/](ideias/README.md), um arquivo por tópico; só as aprovadas vão para o planejamento.
3. Ajustar o teste da mudança em `godot/tests/` ou `tests/`, rodar as suítes e conferir os critérios de pronto e a regressão. Atualizar o backlog e “Onde paramos” no [guia](AGENTS.md). Guardar entregas antigas no [histórico](historico.md).
4. Subir direto na `main` em commits pequenos, com mensagens claras. Entregar ao Jean um resumo curto das mudanças, dos resultados e do que ele precisa conferir jogando. Se a revisão apontar falha, corrigir e testar de novo. Depois de duas tentativas sem resolver, parar e explicar o problema ao Jean.

## Lista de regressão (o que já funciona e não pode quebrar)
- Mão pequena, seleção pela ponta dos dedos, brilho no que está apontado
- Pegar e soltar aldeão, pedra e árvore; arremessar; pedra e árvore ficam na mão depois do clique (M4, M5); Alt+Tab mantém a pegada e a simulação.
- Árvore fica na mão depois do clique (M4); segurar o clique de novo planta, só fora da praça e das vias, inclusive as em obra (na via fica deitada); clique curto solta (parada cai deitada, em movimento é arremessada); Esc ou chacoalhar soltam deitada; árvore arremessada cai deitada; Tutu recolhe árvores deitadas
- Clique no Tutu para o gato e abre o menu fixo; carinho/tapa ensinam o Tutu
- Construir casa, santuário, totem (sobem do chão)
- Casas abrem vagas; aldeões nascem; Aldeia→Vila (25)→Cidade (40) com tela de vitória
- Aldeões rezam no Templo e geram fé; milagres Chuva e Fogo
- Céu muda com o alinhamento; sons e botão de mudo
- Vila num platô acima do terreno; ilha grande (~480 árvores, ~70 pedras)
- Aldeões com cabeça e chapéu; Tutu gatinho laranja
- Crédito dos modelos Quaternius (CC0) na tela de início
- No Godot, preservar a cópia com o esquerdo, cancelamento com Esc, prévia vermelha, giro, desvio de prédios, entregas, limpeza de trechos e retomada dos saves v1.

## Hospedagem e revisão
- Jogo: God's Hand. Repo jeanvalenga/gods-hand, Pages https://jeanvalenga.github.io/gods-hand/.
- Antes de retomar, conferir a versão mais recente da `main` para preservar o trabalho da outra IA. O GitHub Pages publica a raiz da `main` (`index.html` e `aldeao.json`).
- O Jean joga, verifica o console e confere a imagem, inclusive aldeões, Tutu e construções de perto. Os testes em Node não renderizam a cena.
- Manter o crédito Quaternius (CC0) na tela de início. Não subir chaves, senhas, dados pessoais, `game.js` ou `node_modules`.

### Tutu · animação futura

- [ ] Corrida em quatro patas nos deslocamentos rápidos e em combate. Manter o andar bípede comum. Conferir transição de postura sem saltos nem patas deslizando quando houver um esqueleto adequado.

### Desempenho · hipóteses para testar, sem mudança gráfica aplicada

O teste normal do Jean em 1440 × 810, VSync ligado e MSAA 4×, deu 24,4 / 20,7 / 14,1 / 7,2 FPS de perto e 24,9 / 21,3 / 14,7 / 7,1 de longe (40 / 75 / 150 / 300 moradores). Não comparar diretamente com o teste antigo. O diagnóstico usa 1280 × 720 sem VSync e sem limite de FPS. Registrar uma nova referência com a mesma configuração. Cada quadro pode acumular várias atualizações de física. Comparar também µs por passo. A busca das vias agora consulta setores de 8 m.

Radeon 610M a 1280 × 720 no teste antigo. Com 40, 75, 150 e 300 moradores, o Jean mediu 27, 23, 16 e 9 FPS. Os 36 ms de quadro comum incluem espera, lógica e desenho. Os contadores de caminhada e rotas não medem toda a CPU. Repetir na mesma resolução, registrar VSync e limite e comparar tempo de GPU, CPU e chamadas de desenho.

- [ ] Medir separadamente o custo das sombras de tufos pequenos e copas distantes. Experimentar encurtar apenas a última faixa de sombras, preservando a praça e os primeiros planos.
- [ ] Comparar malhas simplificadas de árvores e moradores distantes, mantendo silhueta, cor e transição suave. Medir agrupamento das instâncias repetidas por setor.
- [ ] Medir a grama por setor visível, reduzir sobreposição de lâminas subpixel e testar descarte gradual à distância. Comparar capturas próximas e distantes e só manter ganhos sem diferença perceptível.
