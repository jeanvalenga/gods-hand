# Backlog — Mão Divina (Ilha de Ávora)

Jogo: https://jeanvalenga.github.io/gods-hand/
Código-fonte: Godot 4.8 em `godot/` e versão web em `index.html`, `aldeao.json` e `tests/`.

## Fluxo de cada rodada
1. Seguir a ordem do backlog, uma tarefa por vez. Ao terminar cada fase, esperar o Jean jogar e aprovar antes de começar a próxima.
2. Sugerir melhorias por iniciativa própria (pedido do Jean, 16 dez). Se mudarem o jogo, esperar aprovação antes de implementar. Corrigir bugs, detalhes visuais e ajustes óbvios de usabilidade direto e contar no resumo.
3. Escrever ou ajustar o teste da tarefa em `tests/`, rodar todos os testes e conferir os critérios de pronto e a lista de regressão abaixo. Atualizar o `backlog.md` e a seção “Onde paramos” do `AGENTS.md` com o que foi feito e o que ficou pendente.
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

## Feito
- [x] Manutenção pós-Fase 1 — cancelamento por Esc antes de soltar o ponteiro, detecção de exceções em eventos nos testes e atualização dos guias. Os nove testes passaram.
- [x] R1 (15 dez): construções subindo do chão, objetivo de crescimento, fé e milagres, Tutu que aprende, céu e som
- [x] R2 (15 dez): mão menor e mira pela ponta dos dedos, Tutu menor e fofo, visual arredondado
- [x] R3 (15 dez): ilha maior, árvore arremessada solta no chão, modelos CC0 animados, texturas
- [x] R4 (15 dez): Tutu gatinho, aldeões sem cabeça corrigidos, vila num platô

## A fazer (backlog aprovado por fases)
Status: APROVADO pelo Jean em 15 dez 2026 (com ajustes na 2.3 e Fase 3). No fim de cada fase, parar e esperar ele jogar e aprovar.

### Fase 1: Base da cidade
Fase concluída e aprovada. A 2.1 só começa depois que o Jean jogar e aprovar os dois ajustes pós-Fase 1 do commit `8978d4a` (molde rápido e desvio dos aldeões).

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
### Fase 2: Comida e profissões
- [ ] 2.1 Campos (Jean 16 dez: campo de trigo é construído, segue a obra da 2.4, mas NÃO fica na aba Construções; vai numa outra aba, tipo Vegetação, a definir depois): construir; cresce em estágios visíveis; colheita vai pro depósito.
- [ ] 2.2 Comida: contador na tela; cada aldeão come por dia; falta = ícone de fome, rezam menos, param de nascer, depois vão embora.
- [ ] 2.3 (Jean 16 dez: começo com profissões) O jogo já começa com alguns aldeões em cada profissão básica: lenhador, coletor de pedra (pedreiro), agricultor (trigo), construtor e reprodutor. Só reprodutores geram aldeões novos. Profissões: soltar aldeão no campo/floresta/obra vira agricultor/lenhador/construtor; perto das pedras vira pedreiro e junta pedra sozinho; visível pela roupa/ícone; trabalha sozinho; troca soltando em outro lugar. (Jean 16 dez) Coleta com estoque e carga: cada árvore/pedra tem uma quantidade de recurso (sugestão: árvore 12 madeira, pedra grande 20 pedra); o coletor fica um tempo trabalhando nela (~2 s por unidade), sai com no máximo o que carrega (sugestão: 4 madeira ou 3 pedra), leva ao depósito e volta pro restante; o recurso some da árvore/pedra conforme é tirado; árvore com estágios de crescimento (Jean 16 dez; valores sugeridos): muda (0 madeira, não dá pra cortar) → jovem (6) → adulta (12) → velha (16), uns 3 min de jogo por estágio; árvore esgotada: 30% de chance de virar toco que rebrota como muda depois de um tempo, 70% some; de tempos em tempos brota uma muda em grama livre aleatória (chance baixa, ~1 a cada 2 min no mapa, nunca em rua/plantação/construção, com teto de árvores no mapa pra não virar floresta). Pronto quando: dá pra ver o coletor indo e voltando com carga, a árvore/pedra mostrando quanto resta e acabando; estágios visíveis; toco em ~30% das árvores esgotadas; mudas novas aparecendo raramente sem passar do teto.
- [ ] 2.4 (Jean 16 dez) Obra de verdade: ao construir aparece só a fundação; os construtores andam até lá, vão gastando os recursos aos poucos (não tudo de uma vez) e a construção sobe em etapas visíveis; o tempo depende do tamanho e da quantidade de recurso (segundos a minutos); só no fim vira a construção pronta. Pronto quando: nenhuma construção (casa, santuário, totem, e as da Fase 3) aparece pronta na hora; sem construtor a obra fica parada na fundação; os recursos baixam conforme a obra avança; dá pra ver a obra subindo. (Jean 16 dez) Material buscado no depósito: o construtor vai ao depósito, pega madeira/pedra até o limite de carga (mesmo da coleta), leva até a obra e faz quantas viagens precisar; a obra só avança com o material que chegou. (Jean 16 dez) Visual por etapa, em vez de a casa subir do chão: 0–30% só a fundação; 30–70% paredes até a metade; 70–100% paredes completas sem telhado; 100% construção completa. Vale pra todas as construções. Pronto quando: obra grande exige várias viagens visíveis e para se o depósito ficar sem material.
- [ ] 2.5 (Jean 16 dez) Lago de peixes, na aba Vegetação: construir um lago; aldeão solto perto vira pescador e pesca sozinho; o peixe conta como comida. Guardar no depósito/celeiro junto com o resto da comida (APROVADO pelo Jean 16 dez). Regras (aprovadas pelo Jean 16 dez): trigo rende mais mas é por safra (planta, cresce, colhe tudo de uma vez; precisa terreno plano e construtor); peixe rende pouco mas entra todo dia; o lago tem estoque de peixe que baixa com pesca demais e se repõe devagar; aldeão que come trigo e peixe fica mais feliz e reza mais (bônus de variedade, mostrado na tela). Pronto quando: lago construível, pescador visível trabalhando, contador de comida sobe com o peixe, estoque do lago visível e caindo com muitos pescadores e voltando devagar, bônus de variedade aparece quando há os dois tipos de comida.
- [ ] 2.6 (Jean 16 dez) Aldeões preferem a rua: indo a um lugar (coletar, construir, depósito), andam pelas ruas/estradas até o ponto mais perto do destino e só então saem pela grama. Pronto quando: com rua ligando os dois pontos, o aldeão não corta pela grama; sem rua até o destino, ele usa a rua até onde dá.
### Fase 3: Construções novas (cada uma construível, funcionando, com efeito sentido)
- [ ] 3.1 Celeiro: construir; limite de comida na tela aumenta; agricultores levam a colheita pra ele.
- [ ] 3.2 Oficina: construir; aldeão nela transforma madeira em tábuas (contador na tela); casas, celeiro e muralha gastam tábuas além de madeira; com tábua no estoque obras sobem mais rápido.
- [ ] 3.3 Muralha e portão: desenhar arrastando como estrada, gastando pedra; aldeões só atravessam pelo portão; perde pedaços com pedra jogada ou milagre de fogo; valor de defesa na tela aumenta.
- [ ] 3.4 Praça ou taverna: construir; aldeões sem trabalho vão descansar lá; felicidade e admiração na tela aumentam enquanto funciona.
### Fase 4: Ilhas e conquista
- [ ] 4.1 Mapa com 3 ilhas, só a 1ª liberada, progresso salvo.
- [ ] 4.2 Cada ilha: cidade inimiga maior (cresce sozinha, tem admiração) + cidades pequenas conquistáveis.
- [ ] 4.3 Conquista por admiração (bondoso) ou força (cruel); conquistar libera a próxima ilha.
- [ ] 4.4/4.5/4.6 Ilhas 1–3: história de abertura, objetivos próprios, ≥3 quests completáveis.
### Fora das fases
- Dia e noite; casas/telhados/paredes mais caprichados.
- [ ] Ideia do Jean (17 dez): dois tipos de rua. Estrada de terra, que custa madeira, e calçada de pedra, que custa pedra. Na calçada os aldeões andam mais rápido.
- [x] Godot, 18 dez. Tirar o mato das ruas novas à medida que cada trecho começa. Usar o piso real e recompor a limpeza na recarga, sem mudar o formato do save.
- [x] Godot, 18 dez. Giro pelo botão central restaurado a pedido do Jean. Mantido o botão direito, inclusive com molde ativo. A versão web conserva o comportamento anterior.
- [ ] Feature futura (pedido do Jean, 17 dez): ilha inicial com layout aleatório, com posição das casas e direção das estradas sorteadas. Regras: a praça sempre no centro, as estradas sempre ligadas a ela, as casas viradas para a rua. Usar uma semente (código) para dar para repetir uma ilha de que o jogador gostou.
- [ ] Publicar na Steam (pedido do Jean, 16 dez; depois das fases): empacotar como instalável (Electron ou Tauri), three.js e arquivos dentro do pacote pra rodar offline, conferir licença de tudo (inclusive o modelo do aldeão), Steamworks (conquistas, save na nuvem) e página da loja. A conta de desenvolvedor e a taxa são do Jean.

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

## Hospedagem e revisão
- Jogo: God's Hand. Repo jeanvalenga/gods-hand, Pages https://jeanvalenga.github.io/gods-hand/.
- Antes de retomar, conferir a versão mais recente da `main` para preservar o trabalho da outra IA. O GitHub Pages publica a raiz da `main` (`index.html` e `aldeao.json`).
- O Jean joga, verifica o console e confere a imagem, inclusive aldeões, Tutu e construções de perto. Os testes em Node não renderizam a cena.
- Manter o crédito Quaternius (CC0) na tela de início. Não subir chaves, senhas, dados pessoais, `game.js` ou `node_modules`.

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

### Pendente de conferir jogando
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


## Checklist acumulada para o Jean · 18 dez após as 17h

Godot 4.8, F5. Conferir também as etapas 1 a 11 acima. A validação manual continua pendente.

- [ ] Arrastar com o botão central e com o direito sobre chão, casa e estrada. Ambos devem girar e inclinar sem copiar. Rolar a roda sem molde de prédio deve dar zoom.
- [ ] Copiar pelo esquerdo, soltar, girar a câmera com o central e girar o prédio com a roda. Confirmar que o molde fica na mão até clicar ou cancelar com Esc. Conferir o alinhamento automático antes de girar o prédio.
- [ ] Desenhar sobre mato e cancelar. A vegetação deve continuar intacta. Construir uma curva e um cruzamento com pouco estoque. O piso de cada trecho iniciado deve ficar limpo, com mato nas laterais e nos trechos ainda sem trabalho.
- [ ] Sair e continuar com obra parcial. Verificar a limpeza, repor madeira, acompanhar os trabalhadores até 100% e reabrir a partida. Observar se há travamentos quando um trecho começa.
- [ ] Girar em volta dos telhados, conferir a praça, árvores e desempenho. Testar pegadas, Tutu, cargas, menu e aldeões contornando os prédios por três minutos.
- [ ] Conferir abertura com save, leitura do HUD, som, milagres, missões, crescimento até Cidade e fluidez com 40 moradores.
