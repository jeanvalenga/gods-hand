# Guia de estilo da interface

**Aprovado pelo Jean em 18 dez.** Vale para o Godot (HUD, menus, barras, mensagens, molde e recusas). Levantamento da tela atual feito em 18 dez. Toda tarefa de interface segue este guia.

## Direção, a partir da ideia do jogo

Você é um deus olhando uma ilha mediterrânea antiga de fantasia. A interface é o seu **instrumental divino**: o céu noturno acima de Ávora, o **bronze** do sol do templo, o **cobre envelhecido** (verde-água) das cúpulas, a **terracota** das telhas e, nos menus maiores, as páginas do **Livro da Criação**. Isso já combina com as cores que o jogo usa hoje, então a proposta organiza e dá sentido, sem jogar fora o que existe.

- **Símbolo próprio:** o sol entre dois arcos, do nosso templo (referências nº 13). Aparece no título, no ícone da Essência e como pequeno ornamento no topo das janelas. Nada de símbolos, telas ou ícones de outros god games.
- **Duas superfícies:**
  - **HUD (durante o jogo):** placas escuras e translúcidas, discretas, nos cantos. O centro da tela é da mão e da ilha.
  - **Livro (menus grandes: Livro da Criação, conhecimentos, missões, mapa de ilhas):** páginas claras cor de pergaminho com texto escuro e detalhes em bronze, abertas por cima do jogo escurecido. Quando a arte do Higgsfield chegar, as bordas lisas podem virar textura de pergaminho e bronze sem mudar o layout.
- **Deus × cidade no HUD:** o que é do deus fica no topo central (fé, Essência, alinhamento). O que é da cidade fica no topo esquerdo (madeira, pedra, comida, moradores). Quando houver várias cidades, só a parte da cidade troca.
- **O alinhamento tinge a interface** (ver seção própria), do mesmo jeito que já tinge o céu.
- Interface discreta: o ouro marca o que é importante ou clicável. Uma cor tem um papel só. Texto sempre sobre painel, nunca solto sobre o cenário. Sem % e números que o jogador não precise (ver B6).

## Paleta

Parte das cores que já existem no jogo. A lista toda mora num arquivo só (o tema). Nenhuma cor fica escrita direto no código das telas.

| Papel | Nome | Hex | Hoje |
|---|---|---|---|
| Fundo de painel | Noite | `082032` (93% opaco) | igual |
| Fundo de botão / painel elevado | Mar fundo | `103549` | igual |
| Fundo ao passar o mouse | Mar | `215367` | igual |
| Borda | Maré | `497382` | igual |
| Borda de foco / selecionado | Espuma | `90cfc9` | igual |
| Texto principal | Névoa | `efffff` | igual |
| Texto secundário | Bruma | `b2cbd1` | une `b2cbd1`, `b9e9e5` |
| Destaque (texto e borda) | Ouro | `ffda87` | une `ffda87`, `ffdf93`, `ffe39a`, `fff1c8` |
| Ação principal (fundo) | Ouro forte | `f5bc58` · hover `ffdc85` · pressionado `dfa043` | igual |
| Títulos grandes | Ouro claro | `ffe1a0` | igual |
| Texto sobre ouro | Tinta | `102739` | igual |
| Secundário frio (milagres, controles, som) | Água | `a9e9df` | une `a9e9df`, `99efea`, `8fe2cf` |
| Sucesso | Folha | `44bc87` | vem da barra do Tutu |
| Erro / recusa (fundo e borda) | Brasa | `cb493a` | vem da barra do Tutu |
| Erro (texto) | Brasa clara | `ffbfaa` | une `ffbfaa`, `ffbca5` |
| Atenção (crises, amarelo) | Ouro forte | `f5bc58` | novo papel |
| Alerta (crises, laranja) | Fogo | `e8833a` | novo; texto em Fogo claro `ffc08a` (4D) |
| Calor, tirano, Engenharia | Telha | `c9774a` | novo, das telhas |
| Essência Divina | Centelha | `cdbbff` com brilho | novo |
| Melhorias (contorno, faixa e cinzel) | Turquesa | `42e0c4` | novo, 29 dez |
| Pedreiro (aura e painel) | Rocha | `aeb6c6` | novo, 26 dez |
| Tutu (cartão, aprendizado) | Pelo | `f0a050` | novo, cor do gato |
| Página do Livro (fundo) | Pergaminho | `f3e6c8` | novo |
| Texto na página | Sépia | `3a2a1c` | novo |
| Detalhe na página | Bronze | `a8742f` | novo |
| Desativado | Pedra apagada | fundo `0d2a3a`, borda `2f4a57`, texto `6f8a93` | novo |
| Escurecer o jogo atrás de janelas | Véu | `031725` (50%) | igual |
| Sombra | — | `03111d` (40%) | igual |

O molde 3D continua com o verde `69ff81` e o vermelho `ff3027` (são materiais, não interface). A mensagem de recusa usa Brasa, para o vermelho ter o mesmo sentido na tela e no mundo.

## Tipografia

Hoje só o título usa uma fonte própria (Georgia, do sistema, que muda de PC para PC e não pode ir junto no jogo). O resto usa a fonte padrão do Godot.

Proposta, ambas gratuitas para uso comercial, licença **SIL Open Font License 1.1** (dá para vender na Steam, só precisa ir o arquivo da licença junto):
- **Títulos:** Cinzel (letras de inscrição antiga, combina com a ilha mediterrânea e o deus). Só para títulos curtos, sempre em maiúsculas.
- **Todo o resto:** Alegreya Sans (legível em tamanho pequeno, tem acentos e todo o alfabeto latino, então serve para inglês, espanhol etc.).
- Para idiomas com outro alfabeto no futuro (japonês, chinês, russo), adicionar Noto Sans como fonte reserva (também OFL).

Tamanhos, na resolução base 1440 × 810 (o jogo escala sozinho):

| Uso | Tamanho |
|---|---|
| Título da tela inicial | 56 |
| Título de janela ou painel | 28 |
| Texto normal, botões, avisos | 18 |
| Texto pequeno (créditos, dicas, custos) | 15 (nunca menos) |

## Espaços, bordas e cantos

- Espaços em múltiplos de 4: 4, 8, 12, 16, 24.
- Borda de 2 px em tudo. Cantos de 12 px em botões e caixas. Cantos de 20 px em janelas grandes (tela inicial, menu de pausa).
- Margem interna: 14 nas laterais e 8 em cima e embaixo nos botões e caixas; 24 em janelas.
- Distância da borda da tela: 18 px (já é o padrão do HUD).

## Botões

| Tipo | Normal | Passar o mouse | Pressionado | Desativado |
|---|---|---|---|---|
| **Principal** (Jogar, Continuar, Construir) | fundo Ouro forte, texto Tinta | fundo `ffdc85` | fundo `dfa043` | cores de desativado |
| **Secundário** (a maioria) | fundo Mar fundo, borda Maré, texto Névoa | fundo Mar, borda Espuma | fundo Noite, borda Espuma | cores de desativado |
| **Frio** (milagres, controles, som) | como o secundário, com texto e borda Água | igual ao secundário | igual ao secundário | cores de desativado |
| **Perigo** (Sair, Zerar, Tapa) | fundo Mar fundo, borda e texto Brasa clara | fundo Brasa, texto Névoa | fundo Brasa mais escuro | cores de desativado |

- Foco do teclado ou controle: contorno Espuma de 2 px por fora, em todos os tipos.
- Uma tela tem no máximo um botão Principal.
- Desativado é um estado de verdade (botão desativado), não só cor cinza por cima. Junto, uma dica dizendo por quê ("Falta fé: 30").
- Altura: 46 px (secundário), 58 px (principal em janela grande), 40 px na barra do HUD.

## Painéis e janelas

- **Caixa de HUD** (contadores, legenda, cartão do Tutu): fundo Noite, borda Maré, cantos 12.
- **Janela** (tela inicial, menu de pausa, opções, confirmações): Véu escurecendo o jogo atrás, janela no centro com fundo Noite quase opaco, borda Ouro escuro `c59b55`, cantos 20, sombra.
- **Menu de pausa (M8):** janela de 480 px de largura, ornamento do sol no topo, título "PAUSA" em Cinzel 28, botões empilhados em coluna com 10 px entre eles: Continuar (principal), Salvar, Carregar, Opções (secundários), espaço maior e Sair (perigo) por último.
- **Opções:** a mesma janela, com abas no topo (Som, Vídeo, Idioma, Jogo). Controles deslizantes e caixas de marcar com as mesmas cores: trilho Mar fundo, parte cheia Água, alça Névoa.
- **Confirmação** ("Sair sem salvar?"): janela pequena, texto 18, dois botões lado a lado, a ação perigosa à direita e o Cancelar com o foco inicial.

## HUD de jogo

| Canto | O quê | Dono |
|---|---|---|
| Topo esquerdo | Madeira, pedra, comida, moradores e vagas, nome e porte da cidade | Cidade |
| Topo central | Fé, Essência e barra de alinhamento | Deus |
| Topo direito | Som, botão do menu e atalhos; a dica de plantar a árvore só no começo | — |
| Embaixo no centro | Barra principal (3C.1): Construir, Demolir, Chuva, Fogo e Chamar Tutu; mensagens e avisos logo acima | Deus |
| Embaixo, acima da barra | Menu de construções (3C.1), ~30% da altura, abas e cartões com miniatura | Deus |
| Embaixo à direita | Girar e cancelar, só construindo; cartão do Tutu, sempre; clicado, abre os botões dele | Deus |

O cartão do Tutu é fixo no canto, sem número: a carinha, o que ele faz e, aberto, Carinho e Tapa grandes com a tecla em Bruma. Contorno Ouro na hora de ensinar.

## Essência e Livro da Criação

- **Essência no HUD:** número ao lado da fé, com o ícone do sol entre arcos na cor Centelha. Ao ganhar num marco, o ícone brilha uma vez e a mensagem diz o motivo ("Primeira vez com 80% de felicidade · +3 Essência"). Nunca fica contando sozinha, porque ela não vem por tempo.
- **Livro da Criação:** abre como livro (superfície Página), com os seis ramos em volta do centro. Cada ramo tem cor e ícone próprios, para não depender só da cor (daltonismo):

| Ramo | Cor | Ícone |
|---|---|---|
| Prosperidade e agricultura | Ouro forte `f5bc58` | espiga |
| Engenharia e indústria | Telha `c9774a` | engrenagem |
| Cultura e admiração | Violeta `9a7fd1` | lira |
| Guerra e dominação | Brasa `cb493a` | lança (só quando existir combate) |
| Natureza e milagres | Folha `44bc87` | folha com gota |
| Evolução da criatura | Pelo `f0a050` | pata |

- Conhecimento bloqueado em silhueta em Bronze apagado, disponível com borda na cor do ramo, aprendido cheio na cor do ramo. Ligações entre conhecimentos em linha Bronze.
- Comprar com Essência usa o botão Principal. Conhecimento aprendido sem infraestrutura na ilha atual (ex.: Escavadora sem oficina) aparece aprendido com o aviso "Precisa de oficina nesta ilha".

**Como ficou (26 dez, primeira versão):** o botão da Essência fica na linha da fé, no alto ao centro, com o sol entre arcos em Centelha. O número do alinhamento desceu pra ponta da barra Cruel/Bondoso. O Livro tem capa Bronze e duas páginas: marcos à esquerda, um cartão por conhecimento à direita com ícone e cor do ramo, miniatura do próprio modelo e o botão Aprender. O vão entre as páginas e as sombras são do tema. **Só entra o que já existe:** ramo vazio não aparece, então a volta com os seis ramos espera eles terem itens.

**Abas (29 dez, Jean):** a página da direita tem Construções (engrenagem, Telha), Melhorias (seta, Folha) e Tutu (pata, Pelo), no tema `AbaDaPagina`: a aberta é clara, as outras escurecem. Bolinha Brasa no canto quando a Essência já paga algo dali.

## Alinhamento na interface

- Só os **detalhes** mudam: bordas das janelas, ornamentos, cor dos títulos e o brilho dos botões. Fundos e textos ficam sempre iguais, então a leitura não muda.
- **Bondoso:** bordas Espuma e Ouro, brilho suave e claro.
- **Neutro:** como hoje.
- **Tirano:** bordas e títulos puxando para Telha e Brasa escura, ouro vira bronze avermelhado, sombras um pouco mais pesadas.
- Muda em 5 degraus, com transição lenta, igual ao céu. Um script troca 3 ou 4 cores do mesmo tema. Os dois caminhos ficam igualmente legíveis e bonitos; nenhum vira "o certo".

## Várias ilhas e Steam

- Cada ilha pode ter uma cor de destaque só no mapa e na abertura. O resto da interface é igual em todas.
- Todos os botões funcionam com teclado e controle (estado de foco), pensando na Steam e no Steam Deck.
- O título e a arte da loja usam a mesma fonte de títulos e o símbolo do sol entre arcos.

## Ícones

- Hoje os botões são só texto. Quando entrarem ícones: silhueta simples de uma cor (Névoa ou Ouro), traço de 2 px, 24 px no HUD e 32 px no menu de construções.
- Mesmo estilo para todos. Sugestão de fonte: pacotes de ícones da Kenney (licença CC0, livre para vender), recoloridos com a paleta.
- Todo ícone sozinho ganha dica ao passar o mouse.

## Mensagens e avisos

| Tipo | Onde | Visual | Tempo |
|---|---|---|---|
| Informação | centro, embaixo (onde já fica o aviso) | caixa de HUD, texto Névoa | 3 s |
| Sucesso | mesmo lugar | borda Folha | 3 s |
| Recusa | mesmo lugar, junto com o molde vermelho | borda Brasa, texto Brasa clara, motivo curto ("Em cima de uma casa") | enquanto o problema existir |
| Crise (amarelo, laranja, vermelho) | ícone no HUD e aviso na praça | borda Ouro forte, Fogo ou Brasa conforme o nível | até resolver |

- Uma mensagem por vez no mesmo lugar. A nova substitui a antiga.
- Frases curtas, sem ponto final, dizendo o motivo e não só "não pode".
- Obra em andamento usa só uma barrinha com trilho Mar fundo e parte cheia Ouro. O aviso de falta de madeira aparece quando a estrada para.

## Escala e legibilidade

- Manter a base 1440 × 810 com escala automática (já está assim). Em 1080p tudo fica 1,33× maior, em 1440p 1,78×.
- No notebook (1366 × 768), o texto pequeno de 15 vira uns 14 px. Por isso 15 é o mínimo.
- Testar sempre em janela pequena e em tela cheia. Nenhum texto pode cortar.
- Futuro, junto das opções: tamanho da interface (90%, 100%, 115%) para quem joga longe da tela.
- Contraste: texto principal sobre Noite e Ouro sobre Mar fundo passam com folga. Não usar texto secundário sobre Mar.

## Como aplicar

1. Criar `godot/ui/tema.tres` (um Theme do Godot) com a paleta, as duas fontes, os tamanhos e os estilos de todos os tipos acima. Definir como tema padrão do projeto em `project.godot` (`gui/theme/custom`), assim todo botão, painel e texto já nasce com o padrão.
2. Usar variações de tipo do tema para os casos especiais: `BotaoPrincipal`, `BotaoFrio`, `BotaoPerigo`, `CaixaHUD`, `Janela`, `Pagina`, `TextoPagina`, `Titulo`, `TextoPequeno`. No código, só `b.theme_type_variation = "BotaoPerigo"`.
3. `hud.gd` fica só com funções de posição (`canto`). As funções que montam caixas e botões saem, e `partida.gd` deixa de ter uma moldura própria.
4. **Proibido** `Color("…")`, `add_theme_*_override` ou `modulate` para cor de interface no código das telas. O que é desenhado à mão (como a barra do Tutu) lê a cor do tema.
5. Fontes em `godot/ui/fontes/` com o arquivo `OFL.txt` de cada uma. Crédito na tela de créditos.
6. O tom do alinhamento é um script pequeno que muda as cores de detalhe do mesmo tema em degraus. Nada de um segundo tema.
7. Todo texto visível passa pela tradução (`tr()`), já preparando o M8.
8. Um teste automático simples que procura `Color("` e `_override(` nos scripts de interface e falha se achar.

## O que muda na tela atual

**U1 feita em 19 dez:** o tema `godot/ui/tema.tres` é gerado por `godot/ui/gerar_tema.gd`, que guarda a paleta. As telas usam só variações de tipo. O tom do alinhamento na interface e a tradução com `tr()` ficam para depois. O levantamento abaixo é de antes da U1.

**U2 feita em 19 dez:** o HUD segue a tabela do [HUD de jogo](#hud-de-jogo). Cidade no alto à esquerda (porte, madeira, pedra, população), deus no alto ao centro (fé, em oração, alinhamento e barra Cruel/Bondoso), Silenciar e Menu no alto à direita com missões e atalhos embaixo deles, construções embaixo à esquerda, aviso embaixo no centro, milagres e câmera embaixo à direita e o cartão do Tutu logo acima deles. A Essência entra ao lado da fé quando existir.

- Não existe tema. Cada tela monta o estilo na mão com cores escritas no código (`hud.gd`, `partida.gd`, `tutu.gd`, `milagres.gd`, `som.gd`, `avora.gd`, `construcao.gd`, `rotinas.gd`).
- **Muitos tons de dourado para o mesmo papel:** `ffda87`, `ffdf93`, `ffe1a0`, `fff1c8`, `ffe39a`, `fff4ce`, `ffd783`, `ffdc85`. Ficam três (Ouro, Ouro forte e Ouro claro), com hover e pressionado do Ouro forte.
- **Três verdes-água quase iguais:** `a9e9df` (som e controles), `99efea` (milagres) e `8fe2cf` (nome da ilha). Fica um só.
- **Oito tamanhos de fonte soltos:** 64, 42, 23, 20, 19, 18, 17 e 15. Ficam quatro.
- **Dois jeitos de fazer botão:** o da tela inicial tem cantos, cores de hover e foco diferentes dos botões do HUD (`partida.gd` tem a própria `moldura()`). No HUD, o texto fica branco puro ao passar o mouse e não existe estilo de foco nem de desativado. Os milagres sem fé só ficam acinzentados por cima.
- **Fonte do título** vem do sistema (Georgia), então muda de PC para PC. O resto usa a fonte padrão do Godot.
- A barra do Tutu desenha as próprias cores, fora de qualquer padrão.
- A B6 já usa a barrinha em `ui/barra_obra.tscn`. Na U1, levar os estilos para o tema compartilhado.

## Ordem sugerida

Fazer o tema antes do menu de pausa (M8), porque o M8 é a primeira tela grande nova e já nasce no padrão. Passar as telas atuais para o tema no mesmo pacote, sem mudar o layout delas. Revisão por prints só dos itens visuais, no notebook.
