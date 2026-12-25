# AGENTS.md — God's Hand

Guia rápido pra qualquer IA ou pessoa que for continuar este projeto.

## O que é
God's Hand é um god game 3D original. O desenvolvimento atual usa Godot 4.8 e a edição web usa Three.js r149. Você é uma mão divina sobre a Ilha de Ávora: pega e arremessa árvores, pedras e aldeões, constrói casas e estradas, ganha fé com as rezas e usa milagres (Chuva e Fogo). Tem o Tutu, um gatinho que aprende com carinho e tapa, e uma barra de alinhamento entre Cruel e Bondoso. O objetivo é fazer a vila virar Cidade.

A ideia é chegar perto do estilo dos god games clássicos do gênero (cidade organizada, construções, quests, várias ilhas, conquista por admiração ou força), **sem copiar nomes, textos, personagens ou arte de jogos existentes**.

Versão web publicada: https://jeanvalenga.github.io/gods-hand/ (GitHub Pages, branch main, raiz).

## O que ler em cada tarefa

Comece por este guia. Consulte só a seção relevante dos arquivos abaixo. Em caso de divergência, os pedidos mais recentes do Jean orientam o trabalho.

| Tarefa | Onde consultar |
|---|---|
| Retomar o projeto, corrigir um bug ou trabalhar na Alpha | [backlog.md](backlog.md) · prioridade, escopo ativo, critérios e regressão |
| Conferir o jogo depois das 17h | [Checklist no backlog](backlog.md#checklist-das-17h) e [controles](COMO_RODAR.md) |
| Testar jogando ou mudar algo jogável | [testes/bateria-jogando.md](testes/bateria-jogando.md) · bateria de regressão jogando, mantida junto com o jogo |
| Discutir uma ideia com o Jean | [Como pesquisar](ideias/README.md#como-pesquisar) · Claude e Codex devem pesquisar na internet a cada discussão e comparar alternativas. As fontes ficam no arquivo do tópico, como embasamento; ao Jean vão só a conclusão e a recomendação. |
| Detalhar uma tarefa, simular população ou discutir fases futuras | [planejamento.md](planejamento.md) · buscar pelo número da tarefa ou sistema |
| Qualquer tarefa de interface (HUD, menus, barras, mensagens, Livro da Criação) | [guia-estilo-ui.md](guia-estilo-ui.md) · paleta, fontes, botões e tema único do Godot |
| Criar modelos ou estudar construções | [referencias.md](referencias.md) · direção visual e catálogo |
| Investigar uma regressão antiga, migração ou mudança de controles | [historico.md](historico.md) · procurar a data ou o sistema |

## Regra de design

O jogador deve ter tempo de perceber a crise, entender a causa e agir antes de sofrer consequências graves. Mostrar avisos progressivos, explicar o risco e preservar a escolha de velocidade após o primeiro alerta vermelho. Ver [crises da Alpha](planejamento.md#crises-da-alpha).

## Regra de modelo 3D novo

Aprovada pelo Jean em 23 dez, vale pra Claude e GPT. Todo modelo novo (ou refeito) só sobe na main **depois de comparado de perto com os vizinhos dele na cena**, mesmo quando entra no meio de uma rodada de mecânica.

1. Antes de modelar, olhar como os vizinhos são feitos (textura, espessura das peças, fiadas de pedra, telhas, escala) e usar os mesmos materiais. Os do `poco.glb` (pedra, madeira, telha, reboco) dá pra pegar em código, sem textura nova: ver `godot/marco.gd`.
2. Fotografar dentro da ilha com um vizinho no quadro: de perto, na distância normal de jogo, por trás e de lado, e de noite. Na nuvem dá com `xvfb-run` e `--rendering-driver opengl3`.
3. Olhar as imagens. Peça lisa sem textura, faceta aparente, símbolo que some, tamanho ou cor fora do conjunto: refazer antes de mostrar ao Jean. Nada de subir o primeiro jeito que funcionou.

## Onde paramos

**Rodada 4F, parte 2 · modelos novos dos aldeões e barriga (25 dez, pelo Claude, só visual, sem revisão separada; falta o GPTÉCO revisar e o Jean ver no jogo)** · Homem, mulher, menino, menina, velho e velha feitos em código em `godot/corpos.gd`, no esqueleto e nas animações de sempre (`aldeao.glb` segue dono dos dois; a malha dele não aparece mais). **Uma malha com uma superfície só por corpo**, dividida por todos (`Aparencia.malha_de`, preparadas em `aquecimento.gd`); três níveis sobre os mesmos vértices. **Cor de cada pessoa:** `Aparencia.tinta(cores)` devolve um material por combinação, com uma imagem de 8 pontos (`UV.x` escolhe a parte: camisa, pele, cabelo, calça, fixo), a cor do vértice dá sombra e peça de cor fixa, e `trama()` dá o grão do pano (`UV2`; parado na pele). Não existe mais superfície por parte nem `set_surface_override_material` por parte. **Trocar de corpo é `familias.vestir(m)`**, que olha sexo, idade e gravidez. `familias.barriga(m)`: 1 a 3, de 2 em 2 min, só no corpo de perto. Barba em metade dos homens e coque em metade das mulheres, pela `variante`. **Longe** (`multidao.gd`): homem e mulher na mesma malha, `UV.y` diz de quem é a peça e `INSTANCE_CUSTOM.w` escolhe; cor do vértice em `CUSTOM2` (no lote o `COLOR` é da instância e sai preto). `Aparencia.aliviar` tira dos clipes as trilhas dos dedos, que não mexem em nada: osso de dedo não anima mais. Arte final do Higgsfield: devolver outra malha em `Corpos.malha`, com os mesmos ossos e `UV.x`. Nada novo no save. Suíte `corpo_test`; NPC-01 a NPC-08 na [bateria](testes/bateria-jogando.md).

**Rodada 4F, parte 1 · velhice e refugiados (24 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 25 dez até a 370b9db; falta o Jean jogar)** · Tudo em `godot/velhice.gd`, chamado por `familias.ETAPAS` a cada 5 s. `Morador`: `idoso`, `velhice_com` e `morte_com` (idades em segundos, tiradas do `id`: 108 a 132 min de vida adulta, 25 a 35 de velhice), `partindo` (chegou a hora, só vai pra casa) e `recolhido` (exausto ou partindo: **quem manda gente trabalhar confere este, não `exausto`**). `envelhecer` tira lenhador, construtor e reprodutor, solta o serviço e desfaz o casal se o outro ainda é adulto; grávida espera o parto. `oficios.pode(m, oficio)`: o idoso só fica livre ou no campo. À toa, só pilha solta e trigo de socorro. `folego` = fome × `vigor` × 0,75 do idoso, piso de 40%, e agora vale na lavoura também. Morte: em casa pelo mesmo caminho do exausto, sem casa na praça, onde estiver depois de 5 min; quem morre passa por `velhice.morrer`. **Conta de casal, nascimento ou parentesco usa `familias.gente_jovem()`, não `moradores`.** Refugiados (`conferir_refugiados`): 30 min seguidos de `sem_saida_desde`, 2 homens e 2 mulheres a pé, sem nada. Aviso `VILA_SO_IDOSOS` só sem nenhum adulto: com adulto e sem casal, silêncio, por causa da criança secreta. Recado: usar `familias.avisar(texto)`, que faz fila. Mecânica `deus.sabe("velhice")`. O corpo de velho é da parte 2; as costas curvas ficam em `animacao_aldeao.gd`. Save na mesma versão: `pessoa.vida = {velhice, morte, idoso}` opcional. Suíte `velhice_test`; VEL-01 a VEL-12 na [bateria](testes/bateria-jogando.md).

**Rodada 4E · sono (24 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 24 dez até a 3f2f649; falta o Jean jogar)** · Tudo em `godot/sono.gd`. Cansaço = segundos acordado, por data: `m.cansaco` no instante `m.sono_em`, lido por `sono.cansaco(m)` (0 a 1650). Dormindo, tira 10 por segundo em casa (até 0) e 5 na praça (até a metade do que tinha, `piso_do_sono`). `sono.conferir` passa por cada pessoa a cada 5 s, em rodízio: põe pra dormir quem está em casa ou na praça de noite, atualiza `m.vigor` (1 até 1200, 0,85 em 1650) e recolhe o exausto. **O setter de `Morador.estado` acorda quem muda de estado: não escrever `dormindo` por fora.** `recolher` larga madeira e pedra em pilha (trigo e entrega quase chegando terminam antes) e solta tudo por `esperar()`: **reserva nova de trabalho precisa ser desfeita em `Morador.esperar`.** `m.exausto` fica fora de `distribuir` e só levanta com 600 (casa) ou a metade (praça). `folego` = fome × `vigor` (× idade desde a 4F), nunca abaixo de 40%; o agricultor é isento só da fome. No templo de noite, volta pra casa. Mecânica `deus.sabe("sono")`. Bocejo e cabeça pendendo em `animacao_aldeao.gd`, só de perto. Save na mesma versão: `pessoa.sono = {cansaco, exausto, cama}` opcional. Suíte `sono_test`; SON-01 a SON-10 na [bateria](testes/bateria-jogando.md).

**Rodada 4D · fome e avisos de comida (24 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 24 dez até a 23e3e28, sem achados; falta o Jean jogar)** · Tudo em `godot/celeiros.gd`. **Aviso** (`alerta`): `pouca` amarelo, `critica` laranja (menos de 5 min guardados faltando campo ou gente, menos de 2 com a produção bastando; some 1 min acima), `acabou` vermelho. Um aviso só por vez: comida, campo parado, crescimento (`rotinas.mostrar_aviso_comida`). Clique no aviso de comida → `avora.levar_camera(celeiros.lugar_do_problema())`: o campo de `campos.com_problema()` ou a praça. **Fome** (`sentir_fome`): `fome` são segundos de dia com comida zero, no máximo 300; `ritmo()` cai até 75% aos 120 s e 40% aos 300; de noite não soma; com comida volta tudo em 60 s. **Toda conta nova de andar ou trabalhar multiplica por `rotinas.folego(m)`**, que devolve 1 pro agricultor no campo ou com trigo e pro livre do socorro; descanso, reza, idade e gravidez não mudam; fugir e pegar fogo também não. `crise`: do primeiro zero até haver 6 min guardados e nenhum aviso, uma volta a 1× por crise (não é a mesma de `cidade.socorro`, que só acaba com 10 min). Save na mesma versão: `cidade.fome = {tempo, crise}` opcional. O 4E usa o mesmo piso de 40%. Suíte `fome_test`; FOM-01 a FOM-11 na [bateria](testes/bateria-jogando.md).

**Rodada 4C · casais, gravidez, parentesco e criança secreta (24 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 24 dez até a 0d54420; falta o Jean jogar)** · Tudo em `godot/familias.gd`; toda data é no tempo de `ciclo.simulado`. **Só nasce gente de casal com reprodutor** (`com_reprodutor`), junto na mesma casa, com comida e cama. `Morador`: `id` (nunca se repete), `pais`, `par` (os dois lados), `gravida_ate`, `pai_do_bebe`, `pronto_em`, `luto_ate`. A cama do bebê é reservada no começo da gravidez: conta de vaga é por `ocupacoes()`, `cabe` ou `casa_com_vaga(perto, contagem, camas)`, nunca por gente na casa. Casal só passa por `formar`, `perder` e `impedimento` (sexo, par, parente). A conferência roda a cada 5 s em três passos seguidos (`ETAPAS`); em teste, `conferir()` faz os três. **Criança nunca reza** (`rezar_perto`). **Criança secreta** (`conferir_saida`): só sem nenhum casal possível; **nenhum texto, aviso, recado ou número pode contar isso ao jogador**, e aviso novo de nascimento precisa ficar calado nesse caso. `Oficios.REPRODUTOR` só passeia. Save na mesma versão: por pessoa `id, pais, par, gravidez, pronto, luto`, na cidade `familias`, todos opcionais; save anterior passa por `familias.converter`. Suíte `casais_test`; CAS-01 a CAS-15 na [bateria](testes/bateria-jogando.md).

**Rodada 4B.1 · ofício, mural, chuva e alinhamento (23 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO em 24 dez até a 67ab62f; falta o Jean jogar)** · **Ofício:** soltar em outro trabalho troca; ninguém volta a `""` (saíram `menos` e o soltar no mural). Lenhador com uma árvore em pé (`oficios.distancia_da_arvore`: apontada pela mão ou a 2,5 m). `repartir`, `migrar`, `mais` e `lugar_de` respeitam `conhecido`. **Mural:** `ui/painel_oficios.gd` com abas Vila e Ofícios (`mostrando(aba)`; auras em todos só na Ofícios). Linha nova só quando o sistema existir. **Chuva:** `campos.chover(centro, molhados)`, um estágio por campo por milagre; `chuva.campos` e `chuva.util` no save; `campos.esticar` anima a altura. **Alinhamento:** `deus.alinhamento` é inteiro de -10.000 a +10.000 e só muda por `deus.agir(ato)` e `deus.desfazer(valor)`; valores em `deus.ATOS`, repetição em `repetidos`; na tela, `texto_alinhamento()`, na barra `porcento()`, no céu `fracao()`. O prédio guarda o que deu em `obra.alinhou`. Save na mesma versão: `alinhamento_fino`, `repetidos` e `alinhou` opcionais. Suíte `alinhamento_test` (simula três ilhas). OFI-01 a 05, 19 e 20, CMP-04 e 25, ALI-01 a 07 na [bateria](testes/bateria-jogando.md).

**Rodada 4B · idade, sexo e moradia (23 dez, pelo Claude, com revisão separada; aprovada pelo GPTÉCO; falta o Jean jogar)** · `godot/familias.gd`: `Morador.mulher`, `nasceu` (data no tempo de `ciclo.simulado`; a idade é conta, nunca contador), `crianca`, `filho` (cresceu na casa onde mora) e `tamanho`. Uma conferência a cada 5 s faz crescer (`crescer`), ampara criança sem adulto e muda um adulto de casa. **`rotinas.nascer` cria um adulto (começo e testes); quem nasce na vila é `familias.nascer`, criança.** `rotinas.distribuir` tira as crianças antes de dar serviço: tarefa nova que varra `moradores` precisa pular `m.crianca`. Casa nova não cria ninguém. Corpo pelo `familias.vestir` (refeito na 4F, parte 2). `v.e_aldeao(n)` no lugar de comparar com `CAIXA_ALDEAO`. Texto de ofício no feminino: chave com `_F`. Save na mesma versão, `idade`, `mulher` e `filho` opcionais. O nascimento e o casal provisórios saíram na 4C. Suíte `familias_test`; FAM-01 a FAM-11 na [bateria](testes/bateria-jogando.md).

**Mural da vila e auras só quando precisa (23 dez, pelo Claude; falta o GPTÉCO revisar e o Jean ver no jogo)** · `auras.gd`: todos com a aba Ofícios do mural aberta, só o da mão com um aldeão na mão, nada no resto; vale também com o jogo pausado. OFI-11 e OFI-12 na [bateria](testes/bateria-jogando.md). **Mural:** o marco dos ofícios agora é um mural de avisos (`marco.gd`), com os materiais do poço e sem nada de ofício no modelo; a mão passa por cima dele. Ofício novo entra só no painel. `Oficios.exige[oficio]` diz o conhecimento que o libera (vazio = desde o começo, como nas fichas de construção); sem ele, o ofício não aparece na lista nem é dado ao soltar. OFI-13, OFI-17 e OFI-18.

**Rodada 4A · ofícios (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar)** · `Morador.oficio` ("" livre, agricultor, lenhador, construtor) em `godot/oficios.gd`: dar e trocar, o lugar onde se solta (`lugar_de`), prévia, marco da praça, o +, divisão inicial (`repartir`) e saves antigos (`migrar`). **`Morador.tipo` agora é só o material da tarefa, não o trabalho da pessoa.** `rotinas.distribuir` manda cada um pro seu ofício e, com quem sobrou, faz o serviço de livre; `convocar_obras(..., ajuda)` separa construtor de ajudante (40%, um por obra: `obra.ajudante`). `campos.sustentam` conta gente e campo (`POR_AGRICULTOR`); `campos.socorrer` é a ajuda de 4 de trigo por crise (`cidade.socorro`). Auras num lote só (`auras.gd`, `aura.gdshader`), painel em `ui/painel_oficios.gd`. Mecânica nova pergunta `deus.sabe("nome")`: na campanha é sempre sim. Save na mesma versão, campos opcionais. Teste de obra, corte ou campo precisa dar o ofício (`v.oficios.dar`). Suíte `oficios_test`; OFI-01 a OFI-16 na [bateria](testes/bateria-jogando.md).

**Construir em cima de gente (23 dez, pelo Claude, aprovada pelo GPTÉCO, falta o Jean jogar)** · Gente e Tutu nunca invalidam o molde. `rotinas.esvaziar_lotes` tira quem está no lote e a obra espera `obra.vazio` (menos campo e estrada). Sistema novo que chame gente pra obra precisa respeitar `rotinas.esperando_sair`. Suíte `lote_ocupado_test`; OBR-22 na [bateria](testes/bateria-jogando.md).

**Campo recusado no canto entre dois campos (23 dez, pelo Claude; aprovado pelo GPTÉCO, falta o Jean jogar)** · O molde de campo confere o quadrado girado dele (`lote_no_campo`), não a caixa alinhada ao mundo, e gente não impede campo. Os outros prédios seguem pela caixa. Recusa nova em `validar_predio` sempre preenche `motivo_predio`. `testar_canto` em `campo_test`; CMP-24 na [bateria](testes/bateria-jogando.md).

**Estrada recusada ao lado de casa girada (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar)** · `vila.fixos` guarda caixas alinhadas ao mundo; com o prédio girado, o canto da caixa cobria a rua ao lado e `construcao.livre` recusava a estrada. A estrada agora confere o lote girado de verdade (`encosta_no_lote`, `no_lote_girado`). Suíte `estrada_test`; EST-18 na [bateria](testes/bateria-jogando.md).

**Fase 3 aprovada pelo GPTÉCO em 23 dez (até 32cc1d9); falta o Jean jogar** · O desenho da Fase 4 foi aprovado em 23 dez: [decisões](planejamento.md#decisões-da-fase-4-23-dez) e [rodadas](ideias/22-plano-fase4.md). Todas as rodadas, da 4A à 4F, estão na main; faltam o GPTÉCO revisar a parte 2 da 4F, o Jean jogar e o FPS no PC dele.

**Rodada 3E (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar). Fecha a Fase 3** · A vila come: `celeiros.comer` desconta a cada 5 s (cada morador conta 1, 48 fazem uma unidade: 0,25 por minuto) do celeiro mais cheio; a refeição no meio vai no save (`refeicao`). Aviso em `celeiros.alerta`: "pouca" (amarelo) com menos de 10 min de comida **e** campos de menos (`campos.sustentam` abaixo da população; some com 12 min), "acabou" (vermelho) em zero; caixa `rotinas.aviso_comida` abaixo do painel, com a orientação. O primeiro campo da partida nasce verde uma vez só (`cidade.campo_verde_dado`, no save; save antigo com campo pronto conta como usado). `campos.alimenta` passou a 8 por campo (medido, com a noite). Teste que conta feixes desliga com `celeiros.consumindo = false`. Suíte `consumo_test`; o `equilibrio_test` agora planta e come. Próxima: Fase 4, depois do ok do Jean.

**Rodada 3D (23 dez, pelo Claude; aprovada pelo GPTÉCO, falta o Jean jogar)** · Plantio, colheita e entrega. `campos.convocar` chama livres (1 por 30 m², um por campo antes do segundo, no máximo 40% da vila nos campos), antes das obras. Estágio novo `PREPARO` depois da ceifa; `Campo.trabalho` (2,7 s por m²) serve pra ceifa e pro preparo. O corte vira `feixes` no campo; quem ceifa leva 9 por viagem (`Morador.trigo`, separado de `carga`) até `celeiros.acesso(n)`: a célula livre perto da porta que tem rota até a praça, olhando a volta toda do lote. Sem celeiro que aceite, devolve ao campo (`campos.devolver`) ou leva pra casa: ninguém para na rua com trigo. Estados em `rotinas.gd`: `lavoura`, `lavrar`, `levar_trigo`, `devolver_trigo`. Save: `trabalho` e `feixes` no campo, `trigo` na pessoa (opcionais). Suíte `plantio_test` (aceita o nome do caso depois de `--`); CMP-10 a CMP-18 na [bateria](testes/bateria-jogando.md). Próxima: 3E (consumo).

**Varredura (23 dez, pelo Claude)** · Cinco rodadas aprovadas pelo Jean, plano na [ideia 21](ideias/21-varredura-codigo-e-modelos.md) e andamento no [backlog](backlog.md). As cinco na main em 23 dez. Revisão do GPTÉCO até 549cab3: 7 de 9 blocos aprovados, os outros dois corrigidos em 957de37 (carregar pelo menu e ilha sem importar) e aprovados por ele em 23 dez; falta o Jean jogar. **Prédio em código:** `moldador.gd` junta tudo numa malha só (`catalogo.predio`); fogo com `fogo()`. **Vídeo:** `opcoes.GRAFICOS`, aplicado pelo grupo "graficos"; material novo que aparece durante o jogo entra em `aquecimento.gd`. **Pedra e árvore** têm a mesma física em `arvore_fisica.gd` (o que vale para uma vale para a outra; só da pedra: `bater_em_pessoas` e o telhado). Suítes `opcoes_test` e `pedra_test`. **Chão e grama:** `godot/paisagem.gd` desenha a ilha em blocos a partir de `chao.gd` (a malha original fica escondida, só guarda os dados) e a grama por três imagens. Construção nova chama `paisagem.proibir_piso` ou `proibir_lote`; não existe mais nó `Mato` nem `vegetacao.gd`. O desenho usa a mesma diagonal da colisão: manter. `copas.gd` refaz as copas ao abrir. Suíte `paisagem_test`; PAI-01 a PAI-08 na bateria. **Arquivo novo em `godot/` que não seja código:** o atalho do Jean abre o jogo logo depois do pull, sem importar, e PNG, GLB, fonte ou som novo ainda não existe nessa hora. Se a ilha não monta, `partida.gd` avisa, importa uma vez e reabre; mesmo assim, preferir imagem em `.res` (como `modelos/chao_detalhe.res`). **Toda rodada:** rodar `testes/atualizar-sem-importar.sh <último commit que o Jean abriu>` antes de subir. **Save:** com `partida.falhou` nada grava, e `arquivo.gravar` recusa captura vazia. Altura só do chão: usar `relevo.altura_em(x, z)`, cinco vezes mais rápida que `solo_em`. Obra só sai por `demolicao.demolir`. Dica com a mão parada: `espera_de_dica.gd`. **Bolsões (23 dez):** os lotes na grade de caminhos são retângulos alinhados ao mundo, então casas giradas fecham pedaços de chão sem saída. `rotinas.refazer_bolsoes` marca esses pedaços como ocupados e `rotinas.perto` só devolve célula com caminho: usar `perto` ou `posto_acessivel` para qualquer ponto de trabalho, porta ou entrega. **Chão ao aplainar:** nenhum vértice que toque rua, praça, lote ou campo muda (`chao.vertices_presos`); o prédio novo sobe e ganha base (`chao.assentar`).

**Rodada 3C.1 (22 dez, pelo Claude; aprovada pelo GPTÉCO, 🟡 da dica corrigido, falta o Jean jogar)** · Menu de construções em `godot/ui/menu_construcoes.gd` (B ou botão Construir; abas Vila, Vegetação, Fé e Caminhos; cartões com miniatura, nome, custo com ícones, o que falta em vermelho sem bloquear; descrição no topo com o mouse em cima; Esc fecha sem pausar; escolher fecha e põe o molde; clique no mundo fecha). Miniaturas do próprio modelo em `godot/miniaturas.gd`, uma vez por sessão. Barra principal `BarraPrincipal` embaixo no centro: Construir, Demolir — Chuva, Fogo — Chamar Tutu; girar e cancelar só construindo. Ficha com `conhecimento` pra progressão (vazio = liberada). Suíte `menu_construcoes_test`; CON-01 a CON-12 na [bateria](testes/bateria-jogando.md). Com o menu aberto, nada do mundo acende nem mostra dica (`catalogo_aberto` em `avora.gd`). Próxima: 3D (plantio, colheita e entrega).

**Rodada 3C (22 dez, pelo Claude; revisada pelo GPTÉCO, 🔴 da mira corrigido, falta o Jean jogar)** · Revisão: o martelo e a cópia tratavam o campo como prédio de 4,6 m e pegavam o campo mirando uma estrada atrás dele; agora o campo (`Ficha.mira_no_chao`, `construcao.mira_no_lote`) só entra na mira com o ponto do chão dentro do lote, pronto ou em obra. Campo de trigo em `godot/campos.gd` (partida nova sem campos desde 22 dez à noite; `campo.glb` escondido; saves da 3C convertem os três campos do mapa em campos normais) e o campo construído (ficha "Campo" no `catalogo.gd`, 2 madeiras, obra de 30 s sem andaime, aba Vegetação, ~86 m²). Broto 3 min → verde 3 min → dourado esperando a colheita, no tempo da simulação e de noite também; uma chuva por safra completava o estágio (desde a 4B.1, cada chuva) (`campos.chover`, chamado pela chuva em `milagres.gd`). Pronto, o campo não bloqueia a passagem (sai dos `fixos`) e `construcao.livre` usa `campos.ocupa`. Plantas em MultiMesh por campo, malha trocada por estágio. Save: `campos_iniciais` e `campo` na obra; saves sem o campo abrem com os estágios da partida nova. Fichas ganharam `aba` e `descricao` pro menu de construções (3C.1). Suíte `campo_test`; CMP-01 a CMP-08 na [bateria](testes/bateria-jogando.md). Próxima: 3C.1 (menu de construções), depois 3D (plantio, colheita e entrega).

**Rodada 3B (22 dez, pelo Claude; revisada pelo GPTÉCO, aprovada)** · Comida nos celeiros em `godot/celeiros.gd` (um `Saldo` de "comida" de 200 por celeiro; `total()` é a comida da cidade). Celeiro na ficha do `catalogo.gd` (12 madeiras e 4 pedras, modelo feito em código por `criar_celeiro`, 10 lugares de sacos que aparecem a cada 20). Celeiro inicial criado por `celeiros.criar_inicial()` na frente da praça, com 60, sem martelo; no save fica em `celeiro_inicial` (comida e lugar) e cada celeiro construído leva `celeiro` na obra. Save de antes da 3B ganha o celeiro com 60 e, se o lugar estiver ocupado, `acomodar_inicial()` acha o livre mais perto. Sem comida: ninguém nasce (`casa_para_nascer`, `ocupar_casa`) e o painel avisa. Painel com comida e detalhe da população no mouse (`rotinas.mostrar_detalhe`). Estrada subiu pra fileira do martelo. Suíte `celeiro_test`; CEL-01 a CEL-09 na [bateria](testes/bateria-jogando.md). Lua visível a 8° (luz dos 26°).

**Rodada 3A (22 dez, pelo Claude; revisada pelo GPTÉCO, aprovada)** · Dia de 20 min em `godot/ciclo.gd` (hora do céu separada do tempo da simulação, salva no campo `ciclo` do save; saves antigos abrem de dia). Céu, sol e lua, estrelas, templo dourado, mar mais escuro e janelas acesas por casa em `godot/ceu.gd` (sem luz dinâmica nova; o vidro sai da cor #394249 da malha da casa). Noite em `rotinas.gd` (`noite`): ninguém pega tarefa nova, entrega em andamento termina, obra espera o dia. Velocidades em `avora.gd` (`definir_ritmo`: mais passos por segundo, cada um com 1/60 s de simulação; `tempo` da vila virou relógio real da mão e da câmera; em 2× e 3× a parte interativa roda uma vez por quadro). Painel em `godot/ui/relogio.gd`. Suíte `ciclo_test`; CIC-01 a CIC-08 na [bateria](testes/bateria-jogando.md).

**Decisões de economia (22 dez, Jean e GPTÉCO)** · As 7 perguntas da ideia 15 estão decididas no [planejamento](planejamento.md#decisões-de-economia-da-alpha-22-dez): dia de 20 min sem estações, campo por 2 madeiras, adultos e crianças contam pros 40, criança cresce livre, casas seguem com 3 vagas, chuva ajuda a plantação (fogo depois), fazendeiros isentos só da queda de produtividade da fome. Nova ordem: Fase 3 (economia, agricultura, comida, ciclo de 20 min) → Fase 4 (profissões, autonomia, famílias, crianças, fome, sono) → 2.3 a 2.7 → balanceamento. Plano da Fase 3 em rodadas aguardando o OK do Jean antes de implementar. Relógio Solar Divino em [ideias/16](ideias/16-relogio-solar-divino.md).

**Rodada F (22 dez, pelo Claude; falta o GPT revisar)** · Item 6 (martelinho na mão no modo demolir e martelada antes de afundar: `mao.mostrar_martelo`, `mao.martelada`, `demolicao.martelar`) e item 7 (caixa "não perguntar de novo" e a opção `confirmar_demolicao` em Opções → Jogo). Detalhes no [backlog](backlog.md#rodada-f-de-22-dez-6-7-regressão); DEM-07 e DEM-08 na [bateria](testes/bateria-jogando.md).

**Rodada E (22 dez, pelo Claude; falta o GPT revisar)** · Item 13 (desnível: `godot/chao.gd` aplaina o chão em desnível leve, corta e põe base de pedra no médio, recusa íngreme; colisão do chão em blocos; save `chao` e `base`). Item 21 (traçado: encaixe pela distância do mouse à reta, com histerese, em `encaixe_por_distancia`). Item 3 (emendas: ladrilho pela coordenada do mundo em `uv_mundo`, cantos na altura da antiga e seguindo curva, rua de pedra com cantos). Item 17 (martelo pega a rua de cruzamento a cruzamento em `demolicao.rua_em`, Shift só 5 m; ponta livre redonda). Item 28 (sem argola com a mão livre; no modo estrada, anel rente ao chão em `anel_no_chao`). Detalhes no [backlog](backlog.md#rodada-e-de-22-dez-13-21-3-17-28) e OBR-18 na [bateria](testes/bateria-jogando.md).

**Rodada D (22 dez, pelo Claude; falta o GPT revisar)** · Itens 9+10+12 (soltar sobre a obra, sobra em pilha ao lado), 5 (pátio com 2 pilhas de cada material por armazém; nada de juntar com tudo cheio; carregador parado leva pra obra), 24 (árvore solta é obstáculo por 20 s; parte c pra Fase 4), 15 (copiar obra), 4 (placa só com a mão em cima), 18 (até 3 construtores, ganho menor a cada um). Detalhes no [histórico](historico.md#rodada-d-22-dez) e checks na [bateria](testes/bateria-jogando.md).

**Item 29 · mão parada sobre menu (Rodada C)** · Na main em 22 dez, pelo Claude. `avora.terreno()` devolve o último ponto de verdade do chão (`ultimo_terreno`) quando o mouse está sobre um controle com `MOUSE_FILTER_STOP` ou a até 24 px do menu do Tutu (`mouse_na_interface`). A mão, o Tutu seguindo, as obras e os milagres ficam nesse ponto. TUT-05 na [bateria](testes/bateria-jogando.md).

**Item 20 · dedo no ponto (Rodada C)** · Na main em 22 dez, pelo Claude. Apontando (obras, estrada, martelo), o contato da mão vira a ponta do indicador (osso `Ponta0` + `PONTA_DO_INDICADOR`), que desce a 0,12 m do chão no ponto do mouse, e a mão inclina com o dedo pra baixo (`aponta` suavizado em `mao.gd`). MAO-18 na [bateria](testes/bateria-jogando.md).

**Item 2 · mão por cima (Rodada C)** · Na main em 22 dez, pelo Claude, com revisão separada; falta o GPT revisar. `mao.folga_embaixo` mede, nas 9 colunas da caixa da mão (ponta ao punho) e nos cantos de baixo do que ela segura, o chão, os telhados (caixa girada do item 19), templo, poço, depósito e armazéns, árvores, pedras e pilhas, e a mão sobe o que faltar (`acima`, sobe rápido e desce devagar). Com algo aceso pra pegar, só o chão conta. Puxando o mapa ou apontando, não sobe. MAO-15 na [bateria](testes/bateria-jogando.md).

**Item 27 · impacto de pedra (Rodada C)** · Na main em 22 dez, pelo Claude, com revisão separada; falta o GPT revisar. A pedra acerta o aldeão por colisão no voo (`arvore_fisica.bater_em_pessoas`, de lado ou de cima) e a força é o peso vezes a velocidade em direção a ele (`avora.impacto_de_pedra`: abaixo de 1 nada, de 1 a 4 cambaleia, 4 ou mais cai). Cambaleio em `rotinas.cambalear` (0,7 s parado no lugar, balança pro lado do tranco e segue). A pedra quica pro lado. Só a queda mexe no alinhamento e na missão. Saiu a pedrada pela distância do pouso. ALD-11 e ALD-20 na [bateria](testes/bateria-jogando.md).

**Item 8 · nada dentro de prédio pronto (Rodada C)** · Na main em 22 dez, pelo Claude, com revisão separada; falta o GPT revisar. Pilha, árvore ou pedra solta em cima de prédio pronto, ou árvore parada pela física no telhado, vai pro chão encostado nele, do lado de onde veio a mão (`predio_embaixo`, `lugar_ao_lado` em `avora.gd`; ramo no começo de `pousar()` e em `madeira.soltar()`). Armazém e obra continuam entrega. MAO-16 na [bateria](testes/bateria-jogando.md).

**Item 19 · parede invisível (Rodada C)** · Na main em 22 dez, pelo Claude, com revisão separada; falta o GPT revisar. Prédio pronto (menos depósito e armazéns) vira uma caixa girada até o telhado pra física (`solidos_dos_lotes`, `bate_no_lote`, `dentro_de_predio` em `avora.gd`; caixa girada e telhado em `arvore_fisica.gd`). Pedra que cai no telhado escorrega pra fora. O pouso (`acomodar`) também usa a caixa girada. Reformas (área de expansão e o que estiver no lote virar pilha) ficam pra 2.3 a 2.7. MAO-17 na [bateria](testes/bateria-jogando.md).

**Correções das revisões do GPT (22 dez)** · Pedrada perto de casa (reacomodação em `rotinas.derrubar`), sem-teto além dos 32 assentos em volta da praça, parada do passeio fora de árvore e pedra (`parada_livre`), limites de 25 e 90 m sem folga pra praça e templo. Pelo Claude, com revisão separada; falta o GPT revisar. ALD-17 a ALD-19 na [bateria](testes/bateria-jogando.md).

**Passeio perto e longe (item 32a)** · Na main em 22 dez, pelo Claude, com revisão separada; falta o GPT revisar. Sem tarefa, o aldeão passeia perto (25 m) ou longe (rede inteira, 90 m) e às vezes vai a um ponto de grama dos arredores, preferindo a rua no caminho (`rota_de_passeio` em `rotinas.gd`). Parte (b) (paradas, conversas, reza espaçada) guardada. Conferir ALD-17 na [bateria](testes/bateria-jogando.md).

**Mapa inicial novo (item 1)** · Na main em 22 dez, pelo Claude, com revisão separada do Claude; falta o GPT revisar (lista em pendente-gpteco no projeto do Claude). Partida nova sem as ruas de terra: praça e rua de pedra a 70% (`Escala.PRACA`), estradas novas a 70% (`Escala.ESTRADA`), casas iniciais na rua de pedra. `avora.mapa` (1 = antigo, 2 = novo) é decidido pela partida antes de montar a ilha, pelo save que vai abrir; saves sem o campo `mapa` ficam no mapa antigo. Em `construcao.gd`, `PRACA`, `MEIA_LARGURA`, `COLUNAS` e `LADRILHO` viraram variáveis do mapa. Conferências MAP-01 a MAP-07 na [bateria](testes/bateria-jogando.md).

**Escala B (item 11)** · Na main desde 22 dez, revisada pelo GPT em duas rodadas e liberada pelo Jean. Proporções em `godot/escala.gd` (aldeão 0,6; casas, armazéns e poço 0,7; templo 0,85; Tutu 0,8; árvore 0,85; pedra 0,8; mão 0,85; câmera inicial 1,45). Prédios: `Ficha.escala` e `raio_mundo()` (o `raio` fica no espaço do modelo). O aldeão encolhe depois de `Aparencia.aplicar()`. Save versão 3; saves 1 e 2 não abrem e a tela inicial avisa. Praça e estradas a 70% vieram com o mapa inicial novo. Mato e flores no tamanho antigo até o Jean jogar. Conferências em ESC-01 a ESC-08 da [bateria](testes/bateria-jogando.md).

**Rodada A · 25** · Multidão com deslocamento e poses interpolados ao afastar a câmera. Falta validar ALD-16 no PC do Jean. Ver [histórico](historico.md#rodada-a-de-21-dez--pedidos-jogando).

**2.8** · Demolição e realojamento implementada pelo Claude em 21 dez, revisada pelo Codex. A confirmação pede novo clique se as consequências mudarem. Falta o Jean jogar. Código em `godot/demolicao.gd` (modo `Demolir` de `construcao.gd`, tecla M). Teste `godot/tests/demolicao_test.gd`. A tecla Delete saiu (Jean, 21 dez): só o martelo tira obras e prédios. Casas da ilha inicial demolidas ficam em `cidade.demolidos` no save (campo opcional, saves antigos abrem). [Detalhes](historico.md#28--demolição-e-realojamento).

**2.2.7** · Aprovada pelo Jean. [Resultados e metas cumpridas](historico.md#227--ritmo-das-obras). O save guarda o trabalho total dos prédios para preservar o avanço ao mudar a duração. Próxima etapa aprovada na ordem é a 2.8, demolição.

**2.2.6** · Entrega manual de materiais em prédios aprovada pelo Jean até 73b2252. Segundo clique sem impulso no lote chama `suprimentos.entregar_da_mao`. Só aceita a falta descontando fretes. Sobra fica na mão.

**2.2.5** · Construção por estágios aprovada pelo Jean. Laje ajustada ao relevo e vegetação recortada. Conferir a base do prédio pronto em declive na checklist das 17h. Estágio e altura saem de `feito/total` (`catalogo.gd`: `estagio()`, `altura()` e `etapas`). `godot/canteiro.gd` troca os materiais do modelo pelo corte de `godot/obra_corte.gdshader` (cache por material, uniform `corte` por instância), cria laje e andaime e devolve os materiais ao concluir. O prédio fica em escala 1. Material por estágio ficou como sugestão no backlog.

**2.2.4** · Pilhas visuais de prédios em `godot/canteiro.gd`, aguardando conferência do Jean. O saldo deriva do material entregue e do avanço. A mão só interage com as pilhas soltas após cancelar.

**2.2.3** · Revisão aprovada até a83755f. Estradas usam cargas de até quatro madeiras. O cancelamento atualiza apenas a área da obra e devolve pilhas de até 16 (desde a 2.8, só pelo martelo). O recolhimento noturno inclui a saída pela porta. `godot/suprimentos.gd` escolhe a fonte por rota e acompanha uma reserva por viagem. Saves anteriores já pagaram os prédios. Em `godot/armazens.gd`, cada prédio guarda seus saldos e as vagas de entrega. O estoque legado corresponde ao armazém inicial. Para o total da cidade, usar `armazens.total(tipo)`. Jean revisa as etapas que mexem em aldeões, física ou save. [Ordem da Alpha](planejamento.md#ordem-geral) · 2.2 → 2.8 demolição → Fase 3 essencial → Fase 4 → 2.3 a 2.7 → balanceamento. Otimização depois da Alpha.

**Equilíbrio da lenha** · Claude aprovou a parte 1. O limite temporário em `rotinas.gd` conta deslocamento e corte. Com o depósito cheio, aldeões só cortam troncos caídos. Na 4.2, lenhadores assumem o corte e livres ajudam raramente.

**Madeira no mundo** · Parte 1 entregue para teste do Jean. Ver [checklist](backlog.md#checklist-das-17h). `godot/madeira.gd` controla troncos, pilhas e pátio. `godot/saldo.gd` controla quantidade e reservas. Canteiros na [2.2](planejamento.md#armazéns-na-22).

**Otimização de render** · Lotes de aldeões distantes e cenário integrados à simulação e aos nascimentos do Claude. Rodar também a suíte `render`. Revisão do Claude e medições nos dois PCs concluídas. Jean encerrou a otimização até depois da Alpha. Ver [resultados](backlog.md#render-das-cidades-grandes--20-dez).

**Revisão da main até 03c62ba (19–20 dez)** · Menu, moradia, estradas, árvores, captura no ar, rotas e teste exportável revisados. Corrigidas a guia ao prolongar a rua e a preferência pelo centro nos passeios. Ver [histórico](historico.md#revisão-de-19-e-20-dez) e [checklist](backlog.md#checklist-das-17h). Para comparar os dois PCs, usar os relatórios do executável de diagnóstico.

**R16** · Caminhada na grama a 1,90 m/s e passeio a 1,70 m/s. Ruas dão 25% de velocidade extra. A preferência de rota e os ritmos de templo, fuga e incêndio permanecem iguais. Conferência visual na checklist das 17h.

**R8 a R11** · Recuperação de rotas travadas, troncos rolando em encostas, queda do aldeão sem cambalhota e preferência por ruas prontas. Aguardar conferência do Jean na [checklist](backlog.md#checklist-das-17h). Medições anteriores do notebook no [histórico](historico.md#diagnóstico-do-jean-antes-da-r8).

**R6 e R7**. Curvas revisadas pelo Claude e integradas na main (785adb7). Nuvem da chuva em `godot/nuvem.gd`, com retomada pelo tempo restante do milagre. Jean aprovou a aparência da nuvem e confirmou o fim do loop das casas. Ver [checklist](backlog.md#checklist-das-17h).

Jean aprovou a fluidez em jogo. Integrada na main, em Compatibility. Próximas verificações na [checklist](backlog.md#checklist-das-17h).

Jean aprovou o fogo e a física das pedras. Na revisão seguinte, o primeiro clique mantém árvore, pedra ou aldeão na mão até o segundo gesto. Esc solta ou cancela sem pausar. Com a mão vazia, Esc abre a pausa. Conferir [a rodada no Windows](backlog.md#checklist-das-17h), inclusive o diagnóstico de desempenho (opção 2). A 2.2 aguarda o OK do Jean. Dano estrutural por pedra e corrida em quatro patas ficam para depois.

### Estado da Alpha

- **Godot 4.8 · Alpha 0.1 em planejamento.** Fase 1 aprovada. A 2.1 está implementada. As fichas em `godot/catalogo.gd` usam chaves de tipo e ordem das casas compatíveis com os saves v1. O save local `user://avora.save` é independente da web.
- Godot AI e fluidez concluídos. Manter Compatibility até reavaliar Forward+ após a Alpha. Renovação visual com Higgsfield no futuro. **Nenhuma funcionalidade nova começa sem aprovação do Jean.** Ver [prioridades no backlog](backlog.md#prioridades) e as decisões de [renderização](planejamento.md#renderização), [direção visual](planejamento.md#direção-visual) e [desempenho](planejamento.md#desempenho).
- [Simulação independente](planejamento.md#famílias-e-autonomia) concluída. Rodar com `node ferramentas/familias.js` e verificar com `node --test tests/familias.test.cjs tests/populacao.test.cjs`. Atalho de desempenho pronto. Repetir a medição com o novo cabeçalho no notebook. Na progressão planejada, 40 moradores é um marco. A tela de vitória atual ainda existe até definirmos os objetivos da ilha. **Checklist respondida pelo Jean em 18 dez:** as correções e mecânicas aprovadas estão em [correções da checklist](backlog.md#correções-da-checklist-de-18-dez) e já foram autorizadas. B1 a B3 implementadas no Godot 4.8, com revisão do Claude e ajustes em B1.1, B2 e B3. B4, B5 e B6 implementadas. B5 e M1 aprovadas na revisão.
- **Feito pelo Claude em 19 dez (revisado pelo GPT):** B5.1 aldeão pegando fogo e a chuva apagando; M2 mato some sob o molde da estrada; M3 chacoalhar a mão cancela; M4 árvore fica na mão; M5 pedra fica na mão (Alt+Tab agora preserva a pegada); M6 chama na mão e rastro do fogo; M7 chuva brota flores e mato (com limite e espaçamento); U1 tema único (`godot/ui/tema.tres`, gerado por `ui/gerar_tema.gd`); M8 menu de pausa no Esc com 3 espaços de save, opções em `user://opcoes.cfg` (`godot/opcoes.gd`), textos em `godot/ui/textos.csv` com `tr()`, pausa do Godot e confirmação ao salvar por cima; U2 HUD reorganizado pelo guia (cidade à esquerda, deus ao centro, ações do deus embaixo à direita, botão Menu); T1 estrutura de cidade (`godot/cidade.gd` e `godot/deus.gd`; os módulos antigos leem e gravam nelas por propriedades; save versão 2 com `deus` e `cidades`, e a versão 1 é convertida ao ler). B1 a B6, B1.1, B5.1, M1 a M8, U1, U2 e T1 estão implementadas e aprovadas na revisão do Claude. Segunda revisão do GPT concluída sobre 78b03c3 a 46e4c94. Corrigidos o carregamento de save indisponível, a cobrança do Fogo ao cancelar e a contagem de flores ao retomar a chuva. **Pendente de decisão:** as missões de Lume e Brasa ficarem no deus (hoje ficam na ilha, fora da cidade e do deus). Cada item tem teste em `godot/tests/avora_test.gd`, entrada no [histórico](historico.md) e o que só dá pra ver jogando na [checklist das 17h](backlog.md#checklist-das-17h). A ordem geral e as regras da Essência estão em [progressão e economia](planejamento.md#progressão-e-economia). Conferências pendentes na checklist das 17h.
- **Renovação visual geral só depois que o Jean tiver acesso ao Higgsfield.** Já podemos criar modelos 3D e texturas para as novas construções conforme cada uma entrar em desenvolvimento. Seguir a direção artística de Ávora e manter os modelos substituíveis.
- Nova partida com 16 aldeões, 4 madeiras, 2 pedras e 20 de fé. Mão articulada, aldeões animados, coleta e entregas, equipes de obra, Tutu, milagres, alinhamento, missões de Lume e Brasa, áudio, crescimento até Cidade, abertura e HUD revisados.

## Ambiente local (Claude e Codex)
- Pasta local única para todos os agentes (Claude e Codex): `C:\Projetos\gods-hand`. Não criar outros clones.
- Godot 4.8 em `C:\Users\Jean Valenga\Desktop\Godot` (`Godot_v4.8-stable_win64.exe` e `Godot_v4.8-stable_win64_console.exe`).
- Só um agente trabalha por vez.
- Sempre `git pull` na `main` antes de começar e, ao terminar, commit + push na `main`.

## Godot AI (MCP, opcional)

Integração aprovada em 18 dez: Godot AI 4.6.2 só nesta máquina, fora do Git. O jogo não depende dele. Instalação, conexão e remoção em [COMO_RODAR.md](COMO_RODAR.md#godot-ai-mcp).

- Fica **desativado** por padrão. Para usar, feche o Godot, rode `godot-ai-local\ativar.ps1`, abra o editor e reinicie o Claude Code. Para desligar, feche o Godot e rode `godot-ai-local\desativar.ps1`.
- **Nunca commitar `godot/project.godot` com o plugin ativo.** Ativo, ele grava `[editor_plugins]` e o autoload `_mcp_game_helper`, que também carrega fora do editor. Antes de cada commit, com o Godot fechado, rodar `desativar.ps1` e conferir `git status`.
- `game_manage input_mouse` usa coordenadas da **janela do jogo** (988 × 555 quando embutido no editor), não do viewport 1440 × 810. Converter com `janela = viewport × largura_da_janela / 1440`.
- A execução de código (`editor_manage game_eval`) vem no mesmo grupo dos prints e dos logs. Não dá para desligar só ela. Usar `game_eval` apenas para ler estado ou em partidas de teste, nunca no save do Jean.
- O jogo salva sozinho a cada 15 s. Antes de testar pelo MCP, copiar `user://avora.save` e restaurá-lo ao terminar.
- Um agente por vez também no MCP. Não abrir o editor nem o servidor enquanto outro agente estiver trabalhando.

## Onde rodar cada trabalho (custo)

Pedido do Jean em 18 dez, para gastar primeiro o crédito do Claude Duet.

- **Tarefa na nuvem (crédito do Claude Duet):** código, lógica, testes headless e automáticos, simulações, revisão de código e documentação.
- **Claude Code no notebook (limite do plano do Jean):** só o que precisa da tela ou da placa de vídeo, como prints, comparação visual, FPS e testes pelo Godot AI. Sessões curtas, uma por tarefa, com poucos prints.
- Quando o crédito do dia acabar, parar onde estiver, salvar o progresso no backlog e avisar o Jean. Ele decide se continua no Claude Code.

## Regras de trabalho

- Uma tarefa por vez. Analisar e apresentar a proposta antes de implementar qualquer funcionalidade ou correção. Aguardar aprovação do Jean. Nenhuma funcionalidade nova começa sem esse aval. Ao terminar cada fase, esperar ele jogar e aprovar a próxima.
- Toda mudança que altera o comportamento jogável atualiza [testes/bateria-jogando.md](testes/bateria-jogando.md) no mesmo commit: teste novo pra funcionalidade nova, teste antigo ajustado ou removido quando a regra muda (sem acumular teste velho), status de volta pra `Não conferido`. Pedido do Jean em 21 dez: no fim do jogo, uma sessão roda essa bateria inteira jogando no PC dele.
- Para mudanças no jogo, escrever ou ajustar o teste em `godot/tests/` ou `tests/`. Rodar as suítes antes de subir, conferir os critérios e a regressão do backlog e testar em jogo. Distinguir resultados automáticos, inspeção visual e validação pendente do Jean.
- Atualizar o estado aqui e no backlog. Registrar entregas concluídas no histórico e propostas em discussão em [ideias/](ideias/README.md). Levar as decisões aprovadas para o planejamento. Seguir o [fluxo de entrega](backlog.md#fluxo-de-cada-rodada).
- Commits pequenos e claros direto na `main`. Preservar o trabalho do outro agente.
- **Ritmo das rodadas (Jean, 21 dez, vale pra Claude e GPT):** (1) em cada item, rodar só a suíte do sistema mexido (estrada, aldeão, mão, obras...) e as suítes completas uma vez no fim da rodada; (2) bug que não reproduz sem tela tem 10 minutos de caça; depois vai anotado no backlog, com o que foi descartado e as suspeitas, pro outro agente ou pra um teste no PC do Jean; (3) cada rodada começa numa conversa ou tarefa nova, com um resumo curto do que importa, em vez de carregar o histórico inteiro.
- **Revisões (Jean e GPT, 22 dez, vale pra Claude e GPT):** uma revisão do GPT por rodada. Revisão separada do Claude (subagente) só em mudança de save ou física. Prioridade agora: mecânicas novas (economia, comida, profissões, população, autonomia); depois balanceamento, animação e visual; casos extremos, otimização pesada e acabamento fino só antes do lançamento. Classificação dos achados:

  | Classificação | Ação |
  |---|---|
  | 🔴 Grave e acontece jogando normalmente | Corrigir na hora |
  | 🔴 Grave, mas só em cenário montado | [Bugs raros](backlog.md#bugs-raros-resolver-no-balanceamento) no backlog |
  | 🟡 Problema menor | [Bugs raros](backlog.md#bugs-raros-resolver-no-balanceamento) no backlog |
  | 🔵 Sugestão de melhoria | [Planejamento](planejamento.md) |
  | 🟢 Funcionando | Aprovado |
- **Comunicação entre Claude e GPT (Jean, 23 dez):** resumo técnico compacto, com arquivos, commits e pseudocódigo quando ajudar, sem explicação longa nem repetida. Pro Jean vão à parte só resultados, problemas importantes e o que ele precisa decidir.
- Nada de chaves, senhas ou dados pessoais no repositório.
- Manter o crédito do modelo dos aldeões (Quaternius, CC0) na tela de início.

## Arquivos
- `godot/project.godot`: abra com Godot 4.8 e use F5. A entrada é `partida.tscn`. A cena `avora.tscn` contém a ilha. Não substituir o site pelo projeto Godot.
- `godot/cidade.gd` e `godot/deus.gd` (T1): o que é de cada cidade (estoques, moradores, prédios, obras, vias, porte) e o que é do deus (fé, Essência, conhecimentos, alinhamento, milagres, aprendizado do Tutu). Sistema novo que for da cidade guarda seus dados em `cidade.gd` (`dados()`/`carregar()`), não em `rotinas.gd`.
- `godot/partida.gd` abre a tela inicial, o menu de pausa (`godot/ui/menu_pausa.gd`) e os saves: `user://avora.save` é o salvamento automático e `avora-espaco-N.save` os três espaços manuais.
- `godot/avora.gd` controla a câmera e a interação. Os módulos `construcao.gd`, `demolicao.gd`, `paisagem.gd`, `rotinas.gd` e `arquivo.gd` cuidam de obras, demolição, chão e grama desenhados, aldeões e saves. Conservar as colisões e a lógica separadas dos modelos em `godot/modelos/`.
- `index.html`: o jogo web inteiro numa página só (HTML, CSS e JS). O código do jogo fica dentro de `<script type="text/plain" id="game">` e é executado depois que o three.js carrega.
- `aldeao.json`: modelo 3D animado dos aldeões (Quaternius, CC0) em base64 dentro de um JSON.
- `tests/`: testes automáticos em Node, sem navegador, com uma cena 3D falsa (jsdom). Um arquivo por tarefa (`town_test`, `road_test`, `rot_test`, `drag_test`, `grip_test`, `tray_test`, `save_test`, `vill_test`, `assets_test`) e o `harness.js` geral.
- `COMO_RODAR.md`: controles e como abrir o jogo.

## Rodar e testar no Godot

A partir da raiz, com Godot 4.8 no PATH, execute em ordem:

```
godot --headless --path godot --import
godot --headless --path godot --script res://tests/avora_test.gd
godot --headless --path godot --script res://tests/reservas_test.gd
godot --headless --path godot --script res://tests/desempenho_test.gd
godot --headless --path godot --script res://tests/render_test.gd
godot --headless --path godot --script res://tests/lenha_test.gd
godot --headless --path godot --script res://tests/armazens_test.gd
godot --headless --path godot --script res://tests/suprimentos_test.gd
godot --headless --path godot --script res://tests/oficios_test.gd
godot --headless --path godot --script res://tests/familias_test.gd
godot --headless --path godot --script res://tests/casais_test.gd
godot --headless --path godot --script res://tests/alinhamento_test.gd
godot --headless --path godot --script res://tests/demolicao_test.gd
godot --headless --path godot --script res://tests/salvar_test.gd
godot --headless --path godot --script res://tests/chao_test.gd
godot --headless --path godot --script res://tests/ciclo_test.gd
godot --headless --path godot --script res://tests/celeiro_test.gd
godot --headless --path godot --script res://tests/campo_test.gd
godot --headless --path godot --script res://tests/lote_ocupado_test.gd
godot --headless --path godot --script res://tests/plantio_test.gd
godot --headless --path godot --script res://tests/consumo_test.gd
godot --headless --path godot --script res://tests/fome_test.gd
godot --headless --path godot --script res://tests/sono_test.gd
godot --headless --path godot --script res://tests/velhice_test.gd
godot --headless --path godot --script res://tests/corpo_test.gd
godot --headless --path godot --script res://tests/menu_construcoes_test.gd
godot --headless --path godot --script res://tests/ima_test.gd
godot --headless --fixed-fps 60 --path godot --script res://tests/estrada_test.gd
godot --headless --path godot --script res://tests/paisagem_test.gd
godot --headless --fixed-fps 30 --path godot --script res://tests/animacao_test.gd
godot --headless --fixed-fps 144 --path godot --script res://tests/animacao_test.gd
godot --headless --fixed-fps 60 --path godot --script res://tests/equilibrio_test.gd
```

Confira o código de saída, eventuais erros no console e a linha final TUDO OK. O `animacao_test` roda a 30 e a 144 fps (acima de 60 há quadros sem passo de física; o monitor `godot/monitor_deslize.gd` conta só os quadros com física e o teste prova que ele acusa a animação congelada de propósito). Diagnóstico de deslize no jogo: `godot/diagnostico_deslize.gd`, ligado com `-- --diagnostico-deslize` ou no export com a etiqueta `diagnostico_deslize`; grava `deslizes.txt` ao lado do .exe e F8 marca "vi deslizar". Depois de mudar cores, fontes ou estilos da interface, edite `godot/ui/gerar_tema.gd` (a paleta mora lá) e regenere `godot/ui/tema.tres` com `godot --headless --path godot --script res://ui/gerar_tema.gd`. Nenhum script de interface escreve cor, fonte ou caixa; o teste `testar_tema` acusa. Todo texto de interface fica em `godot/ui/textos.csv` (coluna `pt_BR`, chave em maiúsculas) e entra no código com `tr("CHAVE")`; depois de editar o CSV, rode `godot --headless --path godot --import` para regenerar `textos.pt_BR.translation`. O teste `testar_menu` acusa texto escrito direto no código e chave sem tradução. As opções do jogador (som, vídeo, idioma, câmera) ficam em `user://opcoes.cfg` via `godot/opcoes.gd`, separadas da partida; os testes usam outro arquivo. O modo headless não verifica a imagem. Versionar .import e .uid e ignorar o cache .godot. Para controles e modo de teste com 999 madeiras, ver `COMO_RODAR.md`.

## Rodar no navegador
Precisa de servidor web (abrir com `file://` não carrega o `aldeao.json`) e de um navegador com WebGL:
```
python -m http.server 8000
```
No Linux/macOS, troque `python` por `python3` (aqui e nos testes).
Abra http://localhost:8000 e clique em **Começar**. O jogo salva sozinho no navegador (localStorage).

## Rodar os testes web
Node 18+:
```
cd tests
npm install --no-save --package-lock=false jsdom@26.1.0 three@0.149.0
python -X utf8 -c "import re;s=open('../index.html').read();open('game.js','w').write(re.findall(r'<script[^>]*>([\s\S]*?)</script>',s)[-1])"
for t in town_test road_test rot_test drag_test grip_test tray_test save_test vill_test assets_test harness; do node $t.js ../index.html game.js; done
```
Quando passam, os nove arquivos `*_test.js` terminam com "TUDO OK" e `harness.js` termina com "OK no exceptions". Não suba `game.js` nem `node_modules`.
