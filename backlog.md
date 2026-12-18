# God's Hand · Alpha 0.1

**Godot 4.8 · Ilha de Ávora.** Fase 1 aprovada e 2.1 implementada. Antes de retomar, seguir as [prioridades](#prioridades). O objetivo da Alpha é jogar uma ilha do início à vitória e descobrir se vale começar outra partida. Este arquivo define o recorte da versão. Os números das tarefas remetem ao [plano completo](planejamento.md).

## Prioridades

Ordem de 18 dez, revista pelo Jean depois da comparação de renderizadores. Os detalhes de cada etapa estão no [planejamento](planejamento.md#antes-de-retomar-a-alpha). **Nenhuma funcionalidade nova começa sem aprovação do Jean.**

1. [x] **Godot AI** integrado (4.6.2) e testado, desativado por padrão. Ver [uso](COMO_RODAR.md#godot-ai-mcp) e [resultados](historico.md#18-dez--integração-do-godot-ai-462).
2. [ ] **Forward+.** [Comparação](historico.md#18-dez--comparação-compatibility--forward) feita no branch `teste/forward-plus`, sem merge. Falta validar na GTX 1050 Ti e concluir a migração com aprovação. Ver a [decisão](planejamento.md#renderização).
   - Forward+ com DirectX 12 no Windows. SSAO configurável. Experimentar um pequeno aumento da luz ambiente.
   - Problema do Vulkan anotado para investigar depois. Qualidades Baixo, Médio, Alto e Ultra no futuro.
3. [ ] **Movimentação, etapa curta,** priorizando o que for reaproveitável com os modelos futuros.
   - Mão: suavização, inércia visual, transições entre pegadas e sensação de peso, preservando a precisão.
   - Aldeões: aceleração, frenagem, giro gradual, sincronização dos passos e variações individuais.
   - Tutu: olhar procedural, aceleração, giro e transições mais naturais, mantendo a cauda e as orelhas atuais.
   - Animações simplificadas longe da câmera, conforme a necessidade de desempenho.
4. [ ] **Retomar a Alpha 0.1** pelos itens abaixo.
5. [ ] **Renovação visual geral com o Higgsfield,** no futuro.

Visual: o terreno é o que mais precisa melhorar, depois a vegetação e a integração das construções. A remodelagem detalhada fica para depois, com modelos fáceis de trocar e esqueleto humanoide padrão para os NPCs futuros. Aguardam os modelos definitivos: dedos por objeto, animações felinas e emoções do Tutu, posturas de carregar. PC alvo provisório: mínimo GTX 1650, Ryzen 5 2600 e 8 GB; recomendado RTX 3060 e 16 GB. O notebook fica como teste extra. Continuar investigando o custo da simulação dos aldeões. Ver [direção visual](planejamento.md#direção-visual) e [desempenho](planejamento.md#desempenho).

**Pendência técnica.** `godot/construcao.gd:827`: a variável local `comeco` sombreia a variável da classe declarada na linha 25 (aviso do GDScript). Corrigir com aprovação junto da próxima mudança nesse arquivo.

### Alpha 0.1

- [x] Separar a documentação e definir a Alpha 0.1.
- [x] [Simulações de famílias](planejamento.md#famílias-e-autonomia) concluídas. As decisões estão no plano, sem implementação no Godot.
- [x] Preparar o atalho de desempenho isolado do save. Medição no notebook pendente na checklist. Ver [estudos e métricas](planejamento.md#estudos-antes-de-fechar-o-balanceamento).
- [ ] **Em paralelo**, o Jean pode [testar a versão atual](#checklist-das-17h) sem esperar pelos estudos.
- [ ] Analisar e corrigir com aprovação os problemas encontrados. **Iniciar a 2.2 somente depois da checklist e do aval do Jean.**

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
- [ ] **2.2** · Construtores buscam material no depósito em viagens limitadas pela carga. A obra avança com as entregas e para sem material ou equipe. Mostrar fundação, meia parede, paredes sem telhado e prédio pronto. Testar retomada após reabastecer e recarregar.
- [ ] **2.3 a 2.5** · Construir ruas de terra e pedra, pavimentar mantendo curvas e junções, conferir custos, preferência de trajeto e velocidades.
- [ ] **2.6 a 2.8** · Testar uma reforma com dois modelos compatíveis e demolição com aviso, devolução de materiais e redistribuição dos moradores. Efeitos familiares e de felicidade ficam para depois.
- [ ] **3.1 e 3.2** · Priorizar moradias, depósito, campo de trigo delimitado pelas ruas e celeiro. Conferir acesso, lote, capacidade e salvamento.
- [ ] **4.1 a 4.5** · Pausa e velocidades, profissões básicas, coleta de superfície com carga limitada, plantio, colheita, estoque, consumo e fome. Incluir aldeão livre que ajuda na escassez e ponto marcado na praça para retirar profissão. Usar reprodução natural com comida e vaga, incentivo por casal na casa e compensação de 35–65%. O ciclo de vida completo continua na Fase 5. Conferir que a vila consegue voltar a crescer após uma escassez.
- [ ] **4.4 · Crises no Normal** · [Comida e moradia](planejamento.md#crises-da-alpha) com alertas na praça e no HUD. Testar estoque em minutos, retorno único a 1×, ordem das mortes, proteção dos sobreviventes e recuperação sem derrota definitiva.
- [ ] **Partida completa** · Validar os três momentos acima com Tutu, fé, Chuva, Fogo, missões e salvamento.

**Depois da Alpha.** Ficam no [planejamento](planejamento.md) o restante do catálogo, pesca, oficina, mineração avançada, escavadora, famílias, memórias, cultura, guerras e outras ilhas. A escala até Império depende das medições. A renovação visual geral aguarda o Higgsfield. Novas construções podem receber modelos próprios desde já.

## Checklist das 17h

18 dez · Godot 4.8 no Windows, F5. Conferir o save existente antes de iniciar outra partida. Todos os itens ainda aguardam o Jean.

- [ ] Desempenho · Fechar o jogo e abrir [Testar-desempenho.cmd](COMO_RODAR.md#teste-de-desempenho) no notebook. Deixar a janela ativa até terminar os oito cenários. Compartilhar o texto de desempenho.txt.
- [ ] 2.1 · Abrir uma partida anterior e conferir população e vagas. Copiar uma casa pelo esquerdo e girar. Sem madeira, o molde deve ficar vermelho. Com 6 madeiras, construir em terreno livre, sair no meio e continuar. Ao concluir, conferir mais 3 vagas e a entrada do morador. Reabrir e conferir se a casa e as vagas continuam lá.
- [ ] Arrastar com o botão central e com o direito sobre chão, casa e estrada. Ambos devem girar e inclinar sem copiar. Rolar a roda sem molde de prédio deve dar zoom.
- [ ] Copiar pelo esquerdo, soltar, girar a câmera com o central e girar o prédio com a roda. Confirmar que o molde fica na mão até clicar ou cancelar com Esc. Conferir o alinhamento automático antes de girar o prédio.
- [ ] Desenhar sobre mato e cancelar. A vegetação deve continuar intacta. Construir uma curva e um cruzamento com pouco estoque. O piso de cada trecho iniciado deve ficar limpo, com mato nas laterais e nos trechos ainda sem trabalho.
- [ ] Sair e continuar com obra parcial. Verificar a limpeza, repor madeira, acompanhar os trabalhadores até 100% e reabrir a partida. Observar se há travamentos quando um trecho começa.
- [ ] Girar em volta dos telhados, conferir a praça, árvores e desempenho. Testar pegadas, Tutu, cargas, menu e aldeões contornando os prédios por três minutos.
- [ ] Conferir abertura com save, leitura do HUD, som, milagres, missões, crescimento até Cidade e fluidez com 40 moradores.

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
2. Analisar a solicitação, apresentar a recomendação e esperar a aprovação do Jean antes de implementar uma mudança ou correção. Anotar sugestões no [planejamento](planejamento.md#sugestões-aguardando-aprovação-do-jean).
3. Ajustar o teste da mudança em `godot/tests/` ou `tests/`, rodar as suítes e conferir os critérios de pronto e a regressão. Atualizar o backlog e “Onde paramos” no [guia](AGENTS.md). Guardar entregas antigas no [histórico](historico.md).
4. Subir direto na `main` em commits pequenos, com mensagens claras. Entregar ao Jean um resumo curto das mudanças, dos resultados e do que ele precisa conferir jogando. Se a revisão apontar falha, corrigir e testar de novo. Depois de duas tentativas sem resolver, parar e explicar o problema ao Jean.

## Lista de regressão (o que já funciona e não pode quebrar)
- Mão pequena, seleção pela ponta dos dedos, brilho no que está apontado
- Pegar e soltar aldeão, pedra e árvore; arremessar
- Árvore arremessada cai deitada; replanta só se soltar com a mão parada; Tutu recolhe árvores deitadas
- Clique no Tutu abre o menu; carinho/tapa ensinam o Tutu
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
