# Guia por sistema — Ávora

Regras do código que quem mexe em cada sistema precisa saber: que função chamar, o que nunca fazer, qual suíte roda. **Não leia inteiro.** Busque o nome do sistema (ou da função) e leia só o tópico; cada seção começa com `## ` e cada tópico com `### `.

- **Regra nova de sistema entra aqui**, no tópico dela, no mesmo commit do código. Regra que muda é corrigida no lugar, sem parágrafo novo embaixo do velho.
- Aqui não entra história: quem aprovou, data, números medidos e revisão vão pro [histórico](historico.md). As decisões de jogo ficam no [planejamento](planejamento.md).
- Os IDs (`OBR-25`, `CMP-10`) são da [bateria](testes/bateria-jogando.md). Como rodar as suítes: [testes/como-testar.md](testes/como-testar.md).

## Qualquer sistema novo

Leia se for criar arquivo, prédio, ofício, ato, aviso ou material.

### Segredos: o que nunca aparece pro jogador

- **A criança secreta** e **a trava da bondade repetida** não podem ser contadas por nenhum texto, aviso, recado ou número. Ver [casais e criança secreta](#casais-gravidez-e-criança-secreta) e [alinhamento](#alinhamento).

### Mapa e partida nova

- **Só existe o mapa 5** (`avora.MAPA`). Save de outro mapa, ou com estrada sem `piso`, é `Arquivo.antigo`: a tela inicial avisa, o arquivo fica, e a partida nova guarda a cópia `.antigo`. Armazém, celeiro, poço, mural e templo **podem não existir**.
- **Mapa 5** (`avora.MAPA`) = partida nova sem nada pronto. `armazens.inicial`, `celeiros.inicial`, `oficios.marco`, `v.poco` e o `$Deposito` **podem ser nulos**.
- Sistema novo que ande por conta própria (`_process`, timer, tween) olha `v.esperando` e `v.nascendo`: ver [plantar a semente](#plantar-a-semente).

### Mecânica nova, Livro e conhecimento

- Mecânica nova pergunta `deus.sabe("nome")`: na campanha é sempre sim. Prédio que não é básico entra trancado no Livro: ver [conhecimento novo](#essência-marcos-e-livro).

### Arquivo novo e modelo em código

- **Arquivo novo em `godot/` que não seja código:** o atalho do Jean abre o jogo logo depois do pull, sem importar, e PNG, GLB, fonte ou som novo ainda não existe nessa hora. Se a ilha não monta, `partida.gd` avisa, importa uma vez e reabre; mesmo assim, preferir imagem em `.res` (como `modelos/chao_detalhe.res`).
- **Toda rodada:** rodar `testes/atualizar-sem-importar.sh <último commit que o Jean abriu>` antes de subir.
- **Prédio em código:** `moldador.gd` junta tudo numa malha só (`catalogo.predio`); fogo com `fogo()`.
- **Vídeo:** `opcoes.GRAFICOS`, aplicado pelo grupo "graficos"; material novo que aparece durante o jogo entra em `aquecimento.gd`.

### Sombreador

- **`smoothstep` em sombreador: sempre do menor pro maior; pra cair, `1.0 - smoothstep(menor, maior, x)`** (invertido não tem resultado definido entre placas).
- Camada `blend_add` sempre com `fog_disabled`: a névoa somada embranquece a malha inteira.

### Escala

- Proporções em `godot/escala.gd` (aldeão 0,6; casas, armazéns e poço 0,7; templo 0,85; Tutu 0,8; árvore 0,85; pedra 0,8; mão 0,85; câmera inicial 1,45). Prédios: `Ficha.escala` e `raio_mundo()` (o `raio` fica no espaço do modelo). O aldeão encolhe depois de `Aparencia.aplicar()`. Estradas a 70% (`Escala.ESTRADA`). Mato e flores seguem no tamanho antigo. Conferências em ESC-01 a ESC-08 da [bateria](testes/bateria-jogando.md).

### Save

- **Save:** com `partida.falhou` nada grava, e `arquivo.gravar` recusa captura vazia. Altura só do chão: usar `relevo.altura_em(x, z)`, cinco vezes mais rápida que `solo_em`. Obra só sai por `demolicao.demolir`. Dica com a mão parada: `espera_de_dica.gd`.
- Campo novo é opcional e fica na mesma versão (`arquivo.VERSAO`) enquanto der. Save que não serve é recusado com aviso (`Arquivo.antigo`), sem travar nem apagar.

## Tela, menus e avisos

Paleta, botões e fontes: [guia-estilo-ui.md](guia-estilo-ui.md).

### Cores, fontes e textos

- **Nenhum script de interface escreve cor, fonte ou caixa** (o caso `testar_tema` acusa). Pra mudar, edite `godot/ui/gerar_tema.gd`, onde mora a paleta, e regenere `godot/ui/tema.tres` com `godot --headless --path godot --script res://ui/gerar_tema.gd`.
- **Todo texto de interface fica em `godot/ui/textos.csv`** (coluna `pt_BR`, chave em maiúsculas) e entra no código com `tr("CHAVE")`. Depois de editar, rode `godot --headless --path godot --import` pra regenerar `textos.pt_BR.translation`. O caso `testar_menu` acusa texto escrito direto no código e chave sem tradução.
- As opções do jogador (som, vídeo, idioma, câmera) ficam em `user://opcoes.cfg` via `godot/opcoes.gd`, separadas da partida; os testes usam outro arquivo.

### Menu de construções e barra

- Menu de construções em `godot/ui/menu_construcoes.gd` (B ou botão Construir; abas Moradia, Produção, Armazenamento, Comunidade e Fé, cada uma com um desenho de `desenhar_aba`, e reabre na última usada; toda ficha escolhe a sua em `Ficha.aba`, e a ordem dos cartões é a de `catalogo.predios()`; cartões com miniatura, nome, custo com ícones, o que falta em vermelho sem bloquear; descrição no topo com o mouse em cima; Esc fecha sem pausar; escolher fecha e põe o molde; clique no mundo fecha). Miniaturas do próprio modelo em `godot/miniaturas.gd`, uma vez por sessão. Barra principal `BarraPrincipal` embaixo no centro: Construir, Demolir, Melhorias (só depois da primeira aprendida) — Chuva, Fogo, Cura — Chamar Tutu; girar e cancelar só construindo. Ficha com `conhecimento` pra progressão (vazio = liberada). Suíte `menu_construcoes_test`; CON-01 a CON-12 na [bateria](testes/bateria-jogando.md). Com o menu aberto, nada do mundo acende nem mostra dica (`catalogo_aberto` em `avora.gd`).

### Clique, segurar e arrastar

- **Clique em prédio e obra** é de `toque.gd` (curto, segurar, arrastar; `aperto()` fecha a mão e doura o prédio, `animar` solta o molde); os botões da obra (Priorizar e, na reforma, Cancelar reforma) são de `ui/botoes_da_obra.gd`. Prédio pronto não mostra nada no clique curto: melhorar é do [cinzel](#modo-melhorias-o-cinzel).

### Dica do começo

- No canto só aparece `avora.dica_do_comeco()`, até plantar a árvore.

### Avisos e recados

- Na tela, um aviso só por vez (`rotinas.mostrar_aviso`); recado de família usa `familias.avisar(texto)`, que faz fila. Comida, casa e cama não têm aviso: só a [Árvore dos Desejos](#árvore-dos-desejos) fala.

## Mão, câmera e cursor

### Pegar, soltar e cancelar

- O primeiro clique mantém árvore, pedra ou aldeão na mão até o segundo gesto. Esc solta ou cancela sem pausar; com a mão vazia, abre a pausa. Chacoalhar a mão também cancela. Dano estrutural por pedra fica pra depois.
- **Pega com a mão inteira** (Jean, 30 dez), `pegada.gd`: vale o que estiver, na tela, entre o começo da palma e a ponta dos dedos; com dois, o mais central; a árvore conta com a copa; à vista ganha de escondido, e nada sai de trás de prédio ou morro. A área sai da mão desenhada (`mao.medir_area`, `area_na_tela`), medida na malha. `mirar(chao)` diz o que acende e `no_clique(chao)` pega o que já estava aceso.
- `avora.escolher` continua sendo só o que está debaixo da ponta do dedo: vale pra dar o recado de pesado ou longe demais. Coisa nova que precise do clique exato com gente na palma (como Tutu, mural, Casa de Ofícios e trigo no ponto) entra em `pegada.so_o_dedo`.
- Aceso pela palma (`fora_do_dedo`), a mão não muda de pose nem de altura: mudando, a área muda junto e o aceso pisca. Suíte `pegada_test` (aceita nomes de casos); MAO-22 a 25 na [bateria](testes/bateria-jogando.md).

### Área de influência

- [Regras](planejamento.md#área-de-influência-da-mão-29-dez). **A conta** é de `influencia.gd`, uma por cidade: `cidade.area()` dá a área em dia, com `tem(p)`, `perto(p)` e `distancia(lista, p)`, a mesma pra regra e pro desenho. Sai de `prontos` e `praca`, então não vai no save: **quem mexer em `cidade.prontos` ou na praça chama `cidade.influencia.mudou()`**.
- **A mão** é de `alcance.gd` (`v.alcance`). Ação nova da mão no mundo pergunta `alcanca(p)` ou `tem_o(n)`, que já dão a folga de 5 m (`FOLGA`); construir e puxar estrada contam da linha, com `tem(p)`; se for recusada, `sinal()` (som e recado de 1,8 s). O que a mão cheia faz usa `prender(chao)` ou `da_mao(chao)`, nunca `terreno()` cru; só o gesto do arremesso (`amostrar`) usa o mouse de verdade, senão não dava pra jogar pra fora.
- **Quem anda sozinho não pergunta nada** (aldeões, Tutu, milagres do Tutu), nem câmera, martelo e painéis.
- **Construção:** um quarto do lote girado dentro da linha (`tem_predio`, `NA_AREA`; a conta é `influencia.quanto`, 10 por 10 pontos, e só roda com o centro fora).
- **Campo** (Jean, 30 dez): basta um pedaço do lote girado dentro (`influencia.toca`, com `tem_lote` pro molde); o de pé se colhe e copia se a mão alcança um pedaço (`tem_campo`); `tem_o` já responde assim pra campo. Com trigo na mão, ela anda também por cima dele. Continua sem empurrar a borda.
- **Prédio novo** entra com 14 m (praça 32, santuário e totem 20, templo 24); outro raio em `RAIOS`, de graça ou barato demais em `NAO_CONTAM`.
- **O desenho** (`influencia.gdshaderinc`, incluído em `chao` e `grama`) lê a distância até a borda de imagens de 128 × 128, refeitas só no pedaço em volta do que entrou ou saiu, no máximo 0,9 ms por quadro (`adiantar`). **A borda nunca apaga** depois que a cidade nasce: longe da mão é só o fio (`area_fio`, `DE_DIA` e `DE_NOITE` pelo `ceu.escuro`), e o chão a mais de 9 m dela sai do shader sem fazer conta. `por()` só manda pro material o que mudou.
- **Prédio na mão, em lugar que vale:** a área que ele traria aparece com a mesma luz, mais transparente (`medir_ganho`). O círculo do molde vai direto pro shader (`area_novo`); as construções soltas que ele religaria (`influencia.ganho`) usam a imagem `area_sem`, a mesma da prévia do martelo, refeita só quando muda a lista delas. É só desenho: a regra continua valendo só pra prédio pronto.
- **Suíte que constrói ou pega longe da praça** liga `alcance.gd.livre`; o jogo nunca liga. Suíte `alcance_test` (aceita nomes de casos); ARE-01 a ARE-20 na [bateria](testes/bateria-jogando.md).

### Cursor

- **Cursor:** `godot/ponteiro.gd` esconde o do sistema só com a mão 3D à vista perto do mouse; em cima de qualquer coisa que o HUD desenhe (`no_painel`), a mãozinha dourada volta. `mouse_na_interface` não serve pra isso: a barra de baixo deixa o clique passar. Opção `setinha`. Suítes `limpeza_test` (aceita nomes de casos) e `ponteiro_test`; LIM-01 a 13 e CUR-01 a 06 na [bateria](testes/bateria-jogando.md).
- `ponteiro.gd`: a distância até o mouse sai de `mao.toca`; mais de 10% da altura da tela, o cursor aparece. Tapada se decide em `pontos_a_vista()`: 12 pontos da mão contra os triângulos desenhados, a borda da tela e as caixas do HUD.
- **Prédio novo entra sozinho** (`construcao.prontos` e `obras`); coisa grande fora dessas listas e de `reservas` precisa entrar ali. Com o mouse em cima do ícone de um desejo (`desejos.no_mouse`, medido na tela) o cursor aparece junto de propósito: a mão sai de cima dele. Suíte `ponteiro_test`.

### Mão sobre menu

- `avora.terreno()` devolve o último ponto de verdade do chão (`ultimo_terreno`) quando o mouse está sobre um controle com `MOUSE_FILTER_STOP`, ou sobre um vão ou lista dentro dele (`mouse_na_interface`). A mão, o Tutu seguindo, as obras e os milagres ficam nesse ponto. TUT-05 na [bateria](testes/bateria-jogando.md).
- **Roda em cima de menu não dá zoom:** o Godot passa a roda adiante mesmo com `MOUSE_FILTER_STOP` (`mouse_force_pass_scroll_events`), então quem barra é `camera_pelo_mouse`, pra todos os painéis. Painel novo só precisa ser `STOP`. Girar o molde continua valendo em qualquer lugar. Suíte `roda_no_menu_test`; CON-13 na [bateria](testes/bateria-jogando.md).

### Dedo apontando

- Apontando (obras, estrada, martelo), o contato da mão vira a ponta do indicador (`PONTA_DO_INDICADOR`), que desce a 0,12 m do chão no ponto do mouse, e a mão inclina com o dedo pra baixo (`aponta` suavizado em `mao.gd`). MAO-18 na [bateria](testes/bateria-jogando.md).

### A mão em cima do mouse

- **Mão livre, cinzel, martelo e puxando o mapa:** o contato (dedos, cristal, cabeça do martelo) fica na linha da câmera ao chão debaixo do mouse, então na tela não sai dele. `desvio_da_mao.gd` acha a primeira coisa sólida nessa linha (`formas`, `primeira`) e quanto a mão ainda vem pra caber até o punho (`livrar`); `mao.na_linha_do_mouse` suaviza (`vem`) e trata o morro. **Nunca subir a mão reto**: com a câmera deitada ela sai do mouse. MAO-15 e MAO-20 na [bateria](testes/bateria-jogando.md).
- **Coisa grande nova** que não esteja em `prontos`, `obras`, `reservas` ou `pilhas` precisa entrar em `formas`.
- **Segurando algo** (e a bola de fogo) ela sobe reto (`folga_embaixo`, `acima`), porque o que solta cai dali. `mao.toca` é o ponto que devia estar no mouse; longe dele, `ponteiro.gd` mostra o cursor.
- **Quem está perto da mão** se mede por `mao.lugar()` (o que ela toca), não por `mao.ponto` (onde ela está desenhada, mais perto da câmera).
- **O que o mouse aponta** (construção, ferramenta e milagre; o que se pega é da [mão inteira](#pegar-soltar-e-cancelar)): atrás de prédio desenhado ninguém acende (`construcao.atras_de_predio`), e a copa da Árvore dos Desejos tapa prédio, obra e rua atrás dela (`desejos.distancia_ate`).
- Suíte `mao_no_mouse_test` (aceita nomes de casos), `avora_test` e `ponteiro_test`.

## Chão, grama e caminhos

### Desenho do chão e da grama

- **Chão e grama:** `godot/paisagem.gd` desenha a ilha em blocos a partir de `chao.gd` (a malha original fica escondida, só guarda os dados) e a grama por três imagens. Construção nova chama `paisagem.proibir_piso` ou `proibir_lote`. O desenho usa a mesma diagonal da colisão: manter. `copas.gd` monta as árvores ao abrir ([a mata florestal](#desenho-da-mata)). Suíte `paisagem_test`; PAI-01 a PAI-08 na bateria.

- **Flores e moitas** são as do `plantas.glb` do GPTÉCO (`paisagem.FLORES` e `MOITAS`, uma por setor), plantadas pela mesma conta da grama: `grama.gdshader` e `planta.gdshader` dividem o `grama_corpo.gdshaderinc`. A cor da flor da chuva vai no z do dado da cópia. Arte nova entra por `ferramentas/construcoes/chao.py`, que também traz a terra das ruas (`terra.res`, com as falhas da beira no alfa).

### Aplainar e construir em desnível

- `godot/chao.gd` aplaina o chão em desnível leve, corta e põe base de pedra no médio, recusa íngreme; colisão do chão em blocos; save `chao` e `base`. Faixas e medidas no [backlog](backlog.md#rodada-e-de-22-dez-13-21-3-17-28). OBR-18 na [bateria](testes/bateria-jogando.md).
- **Chão ao aplainar:** nenhum vértice que toque rua, praça, lote ou campo muda (`chao.vertices_presos`), então é o chão preso que manda: no leve, o prédio fica no ponto mais alto dele dentro do lote e o resto do terreno é nivelado com isso (`chao.assentar`, `altura_da_rua`).
- **Vão que sobra** (Jean, 30 dez): no leve vira terra com grama (`aterro.gd`, um nó por prédio em `obra.aterro`); **base de pedra só no médio**. O aterro é desenho, com o material do chão, e não muda a grade: acaba antes de rua, praça, campo e lote vizinho, e se refaz sozinho quando algo muda perto (`chao.mudou_em_volta`; quem mexer em `vias` ou `fixos` por fora chama). Não vai no save: sai da altura do prédio e do chão.
- **Pé e caminho da porta usam `relevo.pisar_em`**, que soma o aterro; estrada, lote novo, pilha e física seguem em `vila.solo_em`.

### Grade: lotes, pátios e bolsões

- **Lote:** `vila.fixos` continua com a caixa reta no mundo, mas **quem decide se encosta pergunta a forma de verdade**, girada ou redonda (`Ficha.redondo`, o templo): `construcao.no_lote(fixo, p, margem)` e `lote_encosta`. A grade de gente fecha só essa forma (`rotinas.fecha(lote, p, forma)`); o que sobra da caixa é quintal, aberto e caro (`CUSTO_QUINTAL`). A grade do Tutu segue nas caixas.
- A caixa de `vila.fixos` é reta no mundo; a do templo girado avança uns 2 m em cada quina, por cima da rua.
- **Em célula de rua pronta (`rotinas.rua_pronta`) o prédio fecha só a forma girada dele, sem folga; no resto do chão, a forma com folga.** Quem marca a grade de gente pergunta `rotinas.fecha`, e `marcar_via` reabre ou fecha as células quando a rua fica pronta ou sai (`conferir_lotes_da_via`). `construcao.instalar` chama `bloquear` só depois de a obra entrar em `obras`, porque `fecha` procura o dono do lote. Coleta segue direta. Suíte `rua_no_lote_test`; EST-25 na [bateria](testes/bateria-jogando.md).
- **Bolsões (23 dez):** lotes juntos podem fechar pedaços de chão sem saída. `rotinas.refazer_bolsoes` marca esses pedaços como ocupados e `rotinas.perto` só devolve célula com caminho: usar `perto` ou `posto_acessivel` para qualquer ponto de trabalho, porta ou entrega.
- **Célula debaixo do Tutu** guarda em `rotinas.embaixo_do_tutu` se fecha ou abre quando ele sair.

### Barranco

- **Barranco:** célula de 40° ou mais (`rotinas.BARRANCO`, onde o desenho vira rocha) **não é sólida, custa 100**: quem não tem outro caminho ainda passa. Quem escolhe lugar pra alguém parar pergunta `rotinas.barranco(id)`; `perto` já evita. O custo do chão fora da rua é `custo_do_chao(id)`, nunca `CUSTO_GRAMA` direto. O chão que muda passa por `chao.reconstruir`, que chama `rotinas.chao_mudou`. O Tutu não segue isso.

### Rota, passo e passeio

- **Rota:** `rotinas.suavizar` puxa os pontos da rua pra dentro da faixa (`dentro_da_faixa`), encurta duas vezes e estica; vale pra todo mundo, perto ou longe da câmera. Reza: `Gestos.lugar_vago` dá o lugar e o corpo anda até ele.
- **O desenho (`lado`, `avanco`) só sai do lugar da pessoa pra gesto de poucos centímetros.**
- Na grama, 1,90 m/s; passeando, 1,70 m/s. O piso multiplica por `rotinas.RITMO_DO_PISO`.
- Sem tarefa, o aldeão passeia perto (25 m) ou longe (rede inteira, 90 m) e às vezes vai a um ponto de grama dos arredores, preferindo a rua no caminho (`rota_de_passeio` em `rotinas.gd`). Parte (b) (paradas, conversas, reza espaçada) guardada. ALD-17 na [bateria](testes/bateria-jogando.md).
- Quem cai perto de casa é reacomodado em `rotinas.derrubar`. Ainda: sem-teto além dos 32 assentos em volta da praça, parada do passeio fora de árvore e pedra (`parada_livre`), limites de 25 e 90 m sem folga pra praça e templo. ALD-17 a ALD-19 na [bateria](testes/bateria-jogando.md).
- Suítes `barranco_test`, `rua_torta_test`, `lote_girado_test` e `bolsao_test`; EST-35 e 36, OBR-30 a 32 e ALD-23 na [bateria](testes/bateria-jogando.md).

## Praça e começo da ilha

[Regras](planejamento.md#praça-nova-e-começo-do-zero-26-dez) e [estudo](ideias/25-praca-nova.md).

### A praça

- A praça é uma peça só, `godot/praca.gd`, guardada em `cidade.praca` (posta por `avora.preparar_ilha`, antes de tudo; `construcao.praca` é a mesma, com tipo).
- **Toda conta que depende de onde a praça está ou da forma dela é um método de lá**: pergunta nova entra lá e na `praca_test`, que acusa `CENTRO`, `PRACA`, `rotated(0.55)` ou `Vector2(6, 24)` escritos em `godot/` e `godot/ui/`. Suíte `praca_test` (aceita nomes de casos).
- Praça redonda (raio 9), a árvore no meio sem a base e nenhuma rua. Centro, giro e raio vão em `cidade.praca` no save; sem esse campo certo o save é inválido (`arquivo.ler`).
- **Lote que não fecha inteiro** (recanto e pé da árvore): caminho, assento e parada perguntam a `vila.tampa(lote, folga, ponto)` e `vila.lote_aberto(lote)`, nunca direto ao retângulo. Piso em `praca_modelo.gd` com `praca.gdshader`. Suíte `praca_test` (o caso `dia`, só pelo nome, simula um dia com 160); PRA-01 a 07 na [bateria](testes/bateria-jogando.md).

### Começar do zero e kit

- [Regras](planejamento.md#praça-nova-e-começo-do-zero-26-dez) e [estudo](ideias/25-praca-nova.md#rodada-3-pronta-27-dez).
- **Sem armazém**, as funções de pátio de `madeira.gd` recebem `local = null` e usam `v.patio_da_vila()`, até 2 pilhas de 16 por material, madeira e pedra iguais.
- **Sem celeiro**, trigo fica em pilha no chão (`celeiros.NO_CHAO` 105, fora o kit).
- **Kit:** a pilha de trigo tem a meta `kit`, no save `pilha.kit`, e nas costas `m.trigo_do_kit`. `celeiros.vale(n)` diz qual pilha alimenta: a do kit sempre, a colhida só sem celeiro.
- **Kit e colhido nunca se misturam: todo caminho que junta pilha de trigo compara a marca.** `desejos.em_carencia()` segura a árvore por um dia (comida em zero aparece, sem cobrar). Poço e Mural são fichas grátis e únicas. `praca.cabe(centro, raio, altura)` diz se a praça cabe no chão. Suíte `comeco_test` (aceita nomes de casos; `noite` só mede); PRA-08 a 16 na [bateria](testes/bateria-jogando.md).

### Plantar a semente

- [Regras](planejamento.md#praça-nova-e-começo-do-zero-26-dez) e [estudo](ideias/25-praca-nova.md#rodada-4-pronta-27-dez).
- **A praça e a árvore ficam retas pra câmera até plantar (28 e 29 dez):** `semente.giro_da_praca()` é o próprio `v.giro` (a frente da árvore é o +Z), gravado em `cidade.praca.giro`; o que depende do lado da praça usa esse giro, nunca `Praca.GIRO`. Tudo em `godot/semente.gd` (`v.semente`). Partida sem save põe `vila.esperando` antes de a ilha entrar na árvore: `_physics_process` só chama `semente.passo` (câmera, mão, prévia, céu) e **nada da simulação roda**; sistema novo que ande por conta própria (`_process`, timer, tween) tem de olhar `esperando`.
- **Plantar é `avora.fundar(onde)`**: praça, chão (`relevo.aplainar_praca`, corte redondo com `raio`), calçamento, árvore (`desejos.por_na_praca`) e grama, na ilha já montada. O resultado tem de ser igual ao de abrir o save (`semente_test`, caso `igual_ao_save`): o que passar a depender da praça na montagem entra também em `fundar`. Até plantar, `desejos.colocada` é falso, `v.calcada` é nulo e `cidade.praca` é a do meio da região.
- **Região** em `praca.REGIAO`; ilha nova põe a dela e passa no caso `terreno`.
- **Desenho das ruas (1 jan):** tudo em `desenho_das_ruas.gd` (`v.semente.ruas`). `DESENHOS` tem a ficha de cada um (até onde vão as saídas e os metros de graça, **que só existem ali**: dica, conta e save leem de lá). Círculo (padrão, a cada ilha nova): quatro saídas que param no anel, a `ANEL` (27 m) do meio; Cruz: saídas até a borda (`DA_PRACA`); Livre: nenhuma. Com 28 m ou mais o templo já não cabe do lado de fora do anel.
- **`tracado(centro, giro)`** é a única conta de onde a rua cabe, de metro em metro, na altura que o chão vai ter depois de aplainado: a prévia (`mirar`) e o plantar (`trilhas` e `semente.abrir_rua`) usam a mesma, então nasce o que se viu. É um fio mais exigente que `construcao.desenhar_faixa`; mudou uma regra de lá, rodar o caso `cortes`. Pedaço de anel que nenhuma saída inteira alcança não nasce. A prévia é uma malha só; andar e girar só mexe no nó, e a imagem dos metros (`vale`) troca quando muda um corte.
- As ruas do começo são obras comuns com todo trecho feito, por isso o martelo não devolve nada. O kit fica em `RUMO_DO_KIT`, fora da rua da frente. Ilha de suíte que usa `avora.pronta` não ganha ruas; a que planta ganha o Círculo; a que mede outra rua põe `semente.com_ruas = false`. Suíte `desenho_das_ruas_test` (aceita nomes de casos) e `semente_test`; PRA-36 a 42 na [bateria](testes/bateria-jogando.md). Simulador `desenho_sim`.
- **Altura da praça** é `praca.nivel()`, tirada do lugar, fora do save.
- **Auréola e prévia** são contas no `chao.gdshader` e no `grama.gdshader` (`aureola`, `previa`), zeradas ao plantar. Antes de plantar nada é gravado; `plantou` grava na hora.
- **As suítes que abrem partida nova põem `avora.plantar_em`; o jogo nunca escreve nela.** Sentar no chão: `aparencia.sentar_no_chao` refaz o clipe `Man_Sitting` uma vez. PRA-18 a 24 na [bateria](testes/bateria-jogando.md).

### Cena do nascimento, mosaico e ladrilho

- [Regras](planejamento.md#praça-nova-e-começo-do-zero-26-dez) e [estudo](ideias/25-praca-nova.md#rodada-5-pronta-27-dez).
- **O começo da ilha** é `godot/nascer.gd` (`v.semente.cena`), só no clique do jogador (`semente.plantar(onde, true)`); as suítes e `plantar_em` plantam direto, sem cena. A vila já está fundada **e gravada** quando a cena começa: **nada ali pode mudar um valor da ilha**. A árvore se mexe pelas peças (`pecas`), as pilhas são cópias, folhas e raízes por `arvore_desejos.brotar`, calçamento por `nasce` no `praca.gdshader` (`CUSTOM0` = meio da pedra e atraso). Enquanto `v.nascendo`, `_physics_process` só chama `cena.passo` com o tempo real; sistema novo que ande sozinho olha `esperando` **e** `nascendo`. Tudo sai de `t` (`mostrar`), e `concluir` serve em qualquer momento.
- **Mosaico:** conta no `praca.gdshader` (`faixa`), com `mal` e `bem` vindos de `desejos.escurecer`. As faixas ouro e turquesa e as cores da pedra são as que o Jean escolheu (30 dez): não trocar pelas da arte florestal.
- **Ladrilho:** `ladrilho.gd` (faixa e beira), sempre pela coordenada do mundo, então a malha não precisa de UV; textura assada por `ferramentas/ladrilho` com as medidas e cores do `praca_modelo.gd`: **mudou a pedra da praça, assa de novo**. A beira de pedras inteiras é a malha `BeiraDePedra`, irmã da `Beira` de terra. PRA-25 a 31 e EST-32 a 34 na [bateria](testes/bateria-jogando.md).

## Estradas

### Puxar estrada

- **Mão vazia:** `construcao.saida_do_arrasto(q)` responde de onde sai (praça ou via), de `PUXA_DE_DENTRO` (3 m) a `PUXA_DE_FORA` (1,5 m) da beira. `sob_o_clique(p)` é a única conta do que o clique acha: `copiar` e `acender_beira` usam a mesma, então **a beira só acende onde o clique puxa**; coisa nova que segure o clique entra ali. A copa na frente (`desejos.na_frente`) devolve o arrasto pro mapa.
- **Rua de graça pra puxar (1 jan):** `cidade.ruas` ({desenho, gratis, comeco}, no save) diz quantos metros restam. `construcao.contar_de_graca` marca em `gratis` os trechos que não custam, do começo da rua pra ponta; só `confirmar` gasta, e demolir não devolve metro. A obra guarda `o.gratis` por trecho (opcional no save): esse trecho não pede pedra (`trecho_precisa_material`) e não devolve (`demolicao.recuperavel`), nem cortado. Quem perguntar se um trecho custa usa `trecho_precisa_material`, nunca `o.cobra` sozinho.
- **Começo da estrada:** com `puxada` (o ponto clicado na praça) e nada traçado ainda, `inicio` corre pela beira até a mão sair (`praca.saida`), sempre a `Praca.ENTRA` (0,5 m) pra dentro. O botão Estrada aceita a praça inteira. Caso `puxar` da `semente_test`; PRA-32 a 34 na [bateria](testes/bateria-jogando.md).
- **Brilho de puxar estrada:** `construcao.acender_beira`, praça e ruas; nas ruas é a global `rua_puxada` (`puxar_cor.gdshaderinc`, conta da praça), no próprio ladrilho e, na terra, por `rua_brilho.gdshader`. Camada `blend_add` sempre com `fog_disabled`: a névoa somada embranquece a malha inteira. Acendem **todas** as ruas a até `ALCANCE_DO_BRILHO` (5 m) do ponto; em troca de piso a camada vai por trecho (`next_pass`), só nos de terra. Numa emenda, `saida_perto` só puxa pra ponta a até `PERTO_DA_EMENDA` (1 m); além disso vale o ponto do eixo embaixo da mão. Suíte `brilho_da_rua_test`.

### Traçado, emendas e malha

- **Traçado:** encaixe pela distância do mouse à reta, com histerese, em `encaixe_por_distancia`. **Emendas:** ladrilho pela coordenada do mundo em `uv_mundo`, cantos na altura da antiga e seguindo curva. Sem argola com a mão livre; no modo estrada, anel rente ao chão em `anel_no_chao`. Detalhes no [backlog](backlog.md#rodada-e-de-22-dez-13-21-3-17-28).
- **Estradas:** a malha de cada uma é recortada só pelas que vêm **antes** no `historico`; `construcao.redesenhar_estrada(o)` refaz só a malha com essa regra, e o resultado tem de ser igual ao de abrir o save. Quem mexer em estrada pronta mantém a ordem do `historico`. `demolicao.rua_em` dá uma parte só: a obra que o Jean puxou, cortada em cruzamento e em quina fechada (`quinas`), e `com_tocos` põe no destaque a sobra de menos de 3 m que sai junto. Clique: `obra_no_ponto` usa o lote girado, e `na_rua` faz o calçamento ganhar, menos com um prédio na frente. Suíte `calcamento_test` (casos `clique`, `partes`, `obra`); CMP-26 a 28 e EST-19 a 21 na [bateria](testes/bateria-jogando.md).

### Altura da faixa

- Todo mundo pisa em `solo_em`, o chão embaixo da faixa; então **a altura da faixa é o quanto os pés somem**. `construcao.ALTURA_DA_FAIXA` 0,05 e `ALTURA_NIVEL` 0,01.
- **`nivel_novo` é o menor nível que nenhuma rua embaixo usa**, nunca o maior mais um (senão a rede sobe a cada emenda, sem fim). `erguer_nas_cristas` vale pra faixa toda (`FOLGA_NA_CRISTA` 0,03) e `assentar_triangulo` faz canto de junção e ponta redonda acompanharem o chão. `demolir_pedacos` refaz em cadeia as ruas que mudam de nível, igual ao que o save abre. Suíte `calcamento_test`, caso `rede`; EST-23 e 24 na [bateria](testes/bateria-jogando.md).

### Inclinação e faixa vermelha

- O chão aplainado das casas (`chao.gd`) deixa barrancos de 1 ou 2 m de comprido, que não podem recusar a estrada. Em `construcao.gd`: `rampas_do_eixo` recusa a **média de 3 m** (`TRECHO_DA_INCLINACAO`) acima de 25°, e pinta só os intervalos que passam disso, ou um intervalo sozinho acima de 40° (`INCLINACAO_CURTA`, degrau). De través (`tombada`), beiras acima de 25° só recusam se a encosta segue por 3 m ou se é degrau. Na prática, desnível de mais ou menos 1,4 m em 3 m continua vermelho. `erguer_nas_cristas` sobe a faixa onde a crista do barranco passaria por cima dela. Molde e clique usam a mesma conta (`desenhar_faixa`). Suíte `inclinacao_test`; EST-22 na [bateria](testes/bateria-jogando.md).

### Terra e ladrilho

- **Terra desligada (1 jan):** `construcao.TERRA_LIGADA`. Com ela falsa, `selecionar` só dá ladrilho e save com terra abre como ladrilho. Desenho, material, troca e emenda seguem no código; só `piso_test`, `brilho_da_rua_test` e `limpeza_test` ligam. Ligar de novo pede também devolver o cartão ao menu e um nome pra cada estrada: hoje as duas se chamam "Estrada". **Estrada não tem cartão nem saber no Livro**: só se puxa da praça ou de uma rua; a dica é `avora.dica_do_comeco`.
- [Regras](planejamento.md#estrada-de-terra-e-de-ladrilho-27-dez). A obra e as vias seguem do tipo `"Estrada"` e ganham `piso` (`construcao.PISOS`: nome e material). Na mão, `construcao.piso` e `nome_na_mao()`; quem seleciona passa `"Estrada"` ou `ESTRADA_DE_LADRILHO`.
- **Troca** (`trocar`): a obra volta pra `obras` com `sobre_terra`, as vias continuam prontas e cada trecho vira ladrilho em `avancar_trecho`; `historico` não muda, então a malha é a mesma. `estrada_em(q)` é a que aparece onde duas se encontram (a mais antiga).
- **Material:** o que o aldeão leva pra estrada está em `m.madeira`, e `m.material` diz se é madeira ou pedra; quem quer saber o que há nas costas pergunta `m.leva()`.
- **Passo e rota:** `piso_em(p)`, `rotinas.RITMO_DO_PISO` e `PESO_DO_PISO`; via nova precisa de `piso`.
- **Beira:** malha filha `Beira`, só na de terra, fora da máscara da grama e do molde. Save: `obra.piso`, `obra.sobre_terra` e `pessoa.material`, opcionais, mesma versão. Suíte `piso_test` (aceita nomes de casos); EST-26 a 31 na [bateria](testes/bateria-jogando.md).

### Estrada em obra cortada

- **Estrada em obra cortada** guarda `obra.fase` (0 a 5 m, opcional no save): os trechos de 5 m ficam onde estavam; conta de trecho passa por `construcao.quantos_trechos` e `meio_do_trecho`.

### Estrada ao lado de prédio girado

- `vila.fixos` guarda caixas alinhadas ao mundo. A estrada confere o lote girado de verdade (`encosta_no_lote`, `no_lote_girado`). Suíte `estrada_test`; EST-18 na [bateria](testes/bateria-jogando.md).

## Construções e obras

### Desenho e modelos do GPTÉCO

- O desenho das construções é dele: forma, cor e proporção não se mexem aqui, e mudança vira pergunta pra ele. Entra pelo `ferramentas/construcoes/trazer.py` (GLB da arte → `godot/modelos/construcoes/`, só malha e nós; **os materiais são os do `poco.glb`**) e se usa por `construcoes_modelo.gd`: `criar(nome)` e `vestir_casa(casa, nivel)` (`""`, `popular`, `confortavel`), que troca só o desenho.
- **Quem trocar o modelo de uma casa de pé zera `vila._solidos_chave`**, senão a colisão fica com a forma antiga. Janela acesa é o nó `Vidro` do modelo, com cor por vértice e quatro jeitos de acender (`ceu.gd`); **`MultiMesh` com dado por cópia e cor por vértice precisa de `use_colors` ligado e cópia branca**, senão a cor zera no Compatibility. Pano e flor balançam no `vento.gdshader` (peso em UV.x). As casas têm uma malha de longe dentro da própria malha (a partir de uns 38 m).
- **No jogo: a Casa de Ofícios (`oficina_modelo.gd`, luz da forja em `Luzes`, só com o prédio pronto) as casas popular e confortável, e a pedreira (`pedreira_modelo.gd`).** Suíte `modelos_test` (aceita nomes de casos); MOD-01 a 07 na [bateria](testes/bateria-jogando.md); [peso](historico.md#construções-do-gptéco-28-dez).
- `trazer.py` aceita arte já separada em nós. A telha da Pedreira 2 é a única cor mexida.
- **Visual florestal** (todas as construções; [o que falta](planejamento.md#visual-florestal)): entra pelo `ferramentas/construcoes/florestal.py PASTA_DA_ARTE [OUTRA...]`, que refaz `godot/modelos/florestal/` e **a paleta única de todos**, então as pastas passadas precisam ter juntas todos os GLB, e não só o novo. Nome novo vai no fim de `NOMES` do `florestal.py` e em `FLORESTAIS` (`construcoes_modelo.gd`). A cor do vértice da arte é linear e vira sRGB ali. O liso é um material só, `florestal.gdshader`: UV.x é o vento e UV.y a linha da paleta.
- **Nós da arte:** `Predio`, `Longe` e `Vidro` (a luz da noite) são de todos; `Fogo`, `Agua`, `Roda`, `Corda`, `Carga` e `FrenteDeCorte` (`A_PARTE` no `florestal.py`) ficam soltos porque o jogo mexe neles. Os materiais `brasa` e `agua` saem do mesmo sombreador (`construcoes_modelo.tinta`). O conversor também tira o chão e a rocha da linha do dourado, que no Eclipse ficavam vermelhos, e levanta o piso da pedreira pra 4,6 cm, porque no zero ele brigava com a grama.
- **Cor pelo alinhamento** (Jean, 27 e 30 dez): a cidade muda bem devagar e **o jogo não avisa**. `desejos.escurecer` chama `construcoes_modelo.virar(lado)` no passo da Árvore, e ele reescreve duas texturas de uma coluna (`valendo`) que o prédio pronto, a obra e a prévia do cinzel dividem. Nada por casa: quem precisar da cor lê `tinta("florestal")` ou o `parado` dela, sem copiar a textura. A miniatura do menu é refeita quando a cidade mudou mais de 0,2 (`miniaturas.MUDOU`). `modelos_test`, caso `cores`.
- A malha `Longe` entra a 100 m em toda construção, medido em 1080p (`LONGE`): mais perto, o Jean via a casa mudar de cara. A copa da Árvore dos Desejos usa a mesma distância e a mata uns 118 m (`copas.gd`). Duas peças que se revezam por `visibility_range` precisam da mesma `custom_aabb`, senão há um vão em que nenhuma aparece.
- O beiral florestal passa do lote, e a caixa sólida da casa é cortada no lote (`solidos_dos_lotes`): sem isso a porta caía dentro da caixa. PNG e GLB novos se abrem com `load`, nunca `preload`, e entram em `construcoes_modelo.falta()`, que faz a partida importar sozinha depois do pull.

### Girar o molde

- **Giro:** `construcao.girar(sentido, quanto)`, `apertar_giro`/`soltar_giro`/`girar_liso`.

### Casas na curva

- `godot/fileira.gd` (`construcao.fileira`): emenda os pedaços da rua pela ponta (14 m pra cada lado; no cruzamento segue pela que continua quase reto), suaviza e traça a linha do meio das casas de cada lado. A vaga ao lado da vizinha é a primeira em que as quinas mais próximas guardam o vão da reta (2,875 m).
- **Só casa (`espacar`) com dobra a menos de 10 m da rua passa por lá; rua reta segue em `ima_da_rua`, com o mesmo resultado de antes.** Sem vaga a até 3 m e perto demais da vizinha, vermelho. `ultimo` e `livre_antes` seguram o molde na divisa entre dois lugares (`TEIMOSIA`); zeram em `selecionar`. Entre casas da mesma fileira a folga de 0,5 m é medida nos lotes girados (`longe_da_vizinha`), senão a reta a 45° recusava o próprio lugar do ímã. Quem mexer em `vias` passa por `indexar_via`, que refaz a rua guardada. Suíte `fileira_test`; IMA-04 a 06 na [bateria](testes/bateria-jogando.md).

### Gente e Tutu no lote

- Gente e Tutu nunca invalidam o molde. `rotinas.esvaziar_lotes` tira quem está no lote e a obra espera `obra.vazio` (menos campo e estrada). Sistema novo que chame gente pra obra precisa respeitar `rotinas.esperando_sair`. Suíte `lote_ocupado_test`; OBR-22 na [bateria](testes/bateria-jogando.md).
- **Obra nova não para ninguém nem derruba carga (Jean, 1 jan).** `rotinas.bloquear` só marca (`m.cortada`) quem tem a rota passando pela forma de verdade do prédio (`tapa`), e `dar_a_volta` refaz até `DESVIOS_POR_PASSO` rotas por passo com o mesmo destino, tarefa, carga e reserva. Sem caminho, `guardar_na_mao` passa o frete pra `m.carga` antes do `esperar()`, que solta a reserva, e `decidir` acha outro destino. Quem precisar tirar alguém do lugar chama `guardar_na_mao` antes de `esperar`. Suíte `desvio_test`; OBR-40.

### Estágios, canteiro e andaime

- Estágio e altura saem de `feito/total` (`catalogo.gd`: `estagio()`, `altura()` e `etapas`). `godot/canteiro.gd` troca os materiais do modelo pelo corte de `godot/obra_corte.gdshader` (cache por material, uniform `corte` por instância), cria laje e andaime e devolve os materiais ao concluir. O prédio fica em escala 1.
- Pilhas visuais de prédios em `godot/canteiro.gd`. O saldo deriva do material entregue e do avanço. A mão só interage com as pilhas soltas após cancelar.
- O save guarda o trabalho total dos prédios (`total`), pra preservar o avanço quando a duração da ficha muda. [Metas de ritmo](historico.md#227--ritmo-das-obras).

### Trabalho e material na obra

- [Regras](planejamento.md#obra-e-construtores-28-dez) e [números](historico.md#obra-com-o-material-que-chegou-28-dez).
- **Quem quer saber se dá pra trabalhar num prédio ou reforma pergunta `construcao.tem_servico(obra)`**, nunca `entregue == custo` (que agora só quer dizer "não falta trazer nada"); `coberto(obra)` é até onde ela vai: `total` × a menor proporção entregue entre madeira e pedra, a mesma conta de `canteiro.consumido`. `trabalhar` para nela sem sobra de arredondamento. Em `rotinas`: `erguer_com_o_que_tem` manda um construtor a cada obra com serviço antes de buscar material; quem fica sem serviço só espera com carga a até uns 10 m (`CARGA_PERTO`, `suprimentos.proxima_carga`), senão volta pra fila. Busca primeiro o que segura a obra (`suprimentos.na_ordem`). Estrada não muda. Save igual. Suíte `construtores_test` (aceita nomes de casos; `sorteio` confere que nenhum material some nem aparece); simulador `obras_sim.gd`; OBR-25 a 29 na [bateria](testes/bateria-jogando.md).
- Soltar material sobre a obra entrega o que falta, e a sobra vira pilha ao lado do lote. Cópia de obra e placa que só aparece com a mão em cima. Até 3 construtores por obra, com ganho menor a cada um. [Detalhes](historico.md#rodada-d-22-dez).

### Busca de material e fila

- `godot/suprimentos.gd` escolhe a fonte por rota e acompanha uma reserva por viagem. Estradas usam cargas de até quatro madeiras. Desmanchar uma obra atualiza só a área dela e devolve pilhas de até 16.
- **Fila:** em `convocar_obras`, `devido` guarda o que as obras mais antigas ainda esperam; a mais nova só leva o que sobra. **Rua vem depois de prédio e melhoria, em qualquer ordem** (`suprimentos.pedem_os_predios`, em `pedido_estrada`, por onde passam todos que levam pedra pra rua), menos a da bandeira; obra sem caminho (`tem_caminho`) não conta. A ordem das obras vai no save em `vez`.

### Entrega pela mão

- Segundo clique sem impulso no lote chama `suprimentos.entregar_da_mao`. A mão passa à frente de quem só reservou o material (o frete é cancelado e a reserva volta); carga já retirada conta como a caminho.
- **Mira da entrega** (`suprimentos.obra_na_mira`): vale a obra debaixo do cursor e, sem nenhuma, a que o objeto na mão cobre na tela, com o cursor a até 2 m do lote e nada mais debaixo dele (armazém, prédio, Tutu). A vitória chama `essencia.conferir()` antes de pausar, e a câmera não desliza com o Livro aberto. Suítes `suprimentos_test` (`testar_mira`, `testar_mira_de_outro`, `testar_esgotada`) e `essencia_test` (`livro`, `vitoria`); OBR-23 a 25 na [bateria](testes/bateria-jogando.md).

### Obra prioritária e bandeira

- **Bandeira:** `construcao.priorizar(obra)`, `da_vez()` (limpa sozinha a que acabou) e `em_ordem()`: **quem distribui gente ou material pelas obras percorre `em_ordem()`, não `obras`**. `suprimentos.guardar_pra_prioridade` roda a cada rodada, e `pode_usar(obra, tipo)` diz se as outras podem pegar. Compare obras com `is_same`. O botão no alto é de `ui/botoes_da_obra.gd` (`mostrar(obra)`). Save na mesma versão: `automatico.crescimento`, `obra.prioridade` e `pessoa.da_mao`, opcionais. Suítes `automatico_test` e `prioridade_test` (aceitam nomes de casos); simulador `automatico_sim.gd`; ESS-13 a 15, 22, 23 e OBR-37 na [bateria](testes/bateria-jogando.md).
- Bandeira do ramo `arte/bandeira` em escala 1. Pano separado, vento preso na costura. Posição no canto da frente ou na margem da estrada.

### Cópia melhorada

- **Cópia:** `construcao.nivel_na_mao` (põem `copiar_o_que` e o cartão do menu, os dois por `selecionar(nome, nivel)`) e `preco_na_mao()`; quem quer o preço do que está na mão usa essa, não `preco_base`. A obra que nasce melhorada tem **`obra.nivel`** e continua no histórico, sem `reforma`; o preço dela é `preco_direto(nivel)`, e o martelo olha isso. O modelo é vestido **depois** de entrar na árvore (`visual.gd` põe o inicial no `_ready`). Save na mesma versão: `nivel` + `direto`, opcionais.
- **No menu Construir** o item do melhorado é a própria chave de `MELHORIAS`: nome, preço, aba e prédio saem de `nome_de`, `preco_de`, `aba_de` e `predio_de`, e quais aparecem, de `construcao.niveis_diretos` (aprendido e de prédio que não é único). Melhoria nova entra sozinha; só pede `DESC_<CHAVE>` e, no Livro, já usa o texto `_DIRETO`.
- Suíte `copia_melhorada_test`; OBR-34 a 36 na [bateria](testes/bateria-jogando.md). [Regras](planejamento.md#cópia-melhorada-carregadores-e-barranco-28-dez).

### Melhorias de casa e reforma

- **A reforma é uma obra fora do histórico** (`construcao.reformar`, `reforma_de`; no save vai junto da casa, e o frete dela pelo índice da casa), o andaime dela (`canteiro.andaime_da_reforma`) nasce em `reformar` e sai em `parar_reforma`, e o nível só muda por `construcao.por_nivel`, que troca o modelo. Cama se conta por `construcao.vagas_de`/`capacidade`, nunca por número de casas; o marco de Essência é `CAMAS` 40. Quem começa é o [cinzel](#modo-melhorias-o-cinzel). **Cancelar** (`construcao.cancelar_reforma`) devolve tudo que já chegou, também o que a obra gastou, em pilhas do lado do prédio; só o trabalho se perde. A carga no caminho e a reserva saem por `m.esperar()`, e o Tutu larga sozinho (`tutu_ajuda.aberta`). Só reforma: obra nova é do martelo. Perto da mão, com medo: encolher e tremer em `animacao_aldeao.gd`, correr em `rotinas.correr_da_mao`, só quem está à toa.
- **Desenho das casas é do GPTÉCO**: modelo por `construcoes_modelo.gd`. Suíte que mede ritmo desliga com `animo.ligado = false`. `animo_test`; ANI-01 a 13 na [bateria](testes/bateria-jogando.md).

### Modo Melhorias: o cinzel

- `cinzel.gd`, com `construcao.tipo == "Melhorias"`: **ferramenta de mão é o que está em `construcao.FERRAMENTAS`** (martelo e cinzel), e quem perguntava pelo martelo pra saber se a mão está ocupada pergunta por ela. Botão da barra ou N; direito parado, Esc ou o botão guardam. Vale fora da área de influência. [Regras](planejamento.md#modo-melhorias-29-dez).
- **Melhoria nova entra sozinha** pela linha em `construcao.MELHORIAS`: brilho, custo, faixa (dois ou mais caminhos do mesmo tipo) e clique. A prévia aparece se o desenho estiver em `construcoes_modelo.MELHORADOS`. O caso `nova` do teste usa uma que não existe.
- **Contorno** (`contorno.gd`): uma casca por desenho de prédio, simplificada (até 1.500 triângulos, 4.000 na prévia), em lote; o sombreador engrossa em pontos de tela e empurra pra trás do prédio, então ele nunca é pintado. Cem casas são as mesmas 4 chamadas de desenho. Só lê a malha dos prédios, não muda.
- **Prévia** (`previa_melhoria.gd`): o prédio some por `layers = 0`, nunca por `visible`, porque colisão, janelas, lote e save olham `visible`. Quem desenha algo do prédio por fora dele (`ceu.gd` nas janelas, `cenario_lotes.gd`) pula quem está em `previa.recolhidas`. Qualquer saída passa por `esconder()`.
- **Escolha do caminho** (`cinzel.caminho`, tipo → melhoria) vai no save em `caminhos`, opcional. Sem escolha, o clique só chama a faixa.
- Cascas, prévias, onda e cinzel ficam prontos em `aquecimento.gd`. Suíte `cinzel_test` (aceita nomes de casos); MEL-01 a 14 na [bateria](testes/bateria-jogando.md).

### Nada dentro de prédio pronto

- Pilha, árvore ou pedra solta em cima de prédio pronto, ou árvore parada pela física no telhado, vai pro chão encostado nele, do lado de onde veio a mão (`predio_embaixo`, `lugar_ao_lado` em `avora.gd`; ramo no começo de `pousar()` e em `madeira.soltar()`). Armazém e obra continuam entrega. MAO-16 na [bateria](testes/bateria-jogando.md).

### Parede invisível: a forma dos prédios na física

- Prédio pronto (menos depósito e armazéns) vira uma caixa girada até o telhado pra física (`solidos_dos_lotes`, `bate_no_lote`, `dentro_de_predio` em `avora.gd`; caixa girada e telhado em `arvore_fisica.gd`). Pedra que cai no telhado escorrega pra fora. O pouso (`acomodar`) também usa a caixa girada. MAO-17 na [bateria](testes/bateria-jogando.md).

## Demolição

### Martelo e confirmação

- A confirmação pede novo clique se as consequências mudarem. Código em `godot/demolicao.gd` (modo `Demolir` de `construcao.gd`, tecla M). Teste `godot/tests/demolicao_test.gd`. Só o martelo tira obras e prédios. [Detalhes](historico.md#28--demolição-e-realojamento).
- **Martelo na mão** no modo demolir e martelada antes de afundar (`mao.mostrar_martelo`, `mao.martelada`, `demolicao.martelar`). **Não perguntar de novo:** caixa na janela e a opção `confirmar_demolicao` em Opções → Jogo. Detalhes no [backlog](backlog.md#rodada-f-de-22-dez-6-7-regressão); DEM-07 e DEM-08 na [bateria](testes/bateria-jogando.md).
- O martelo pega a rua inteira em `demolicao.rua_em` (Shift: só 5 m); a ponta que fica livre é redonda.

## Armazéns e carregadores

### Armazéns, saldos e pátio

- Cada prédio de `godot/armazens.gd` guarda seus saldos e as vagas de entrega. Para o total da cidade, usar `armazens.total(tipo)`, que soma o que está solto no chão.
- **Barra de cima** (`rotinas.texto_da_cidade`): `guardado` e `limite` dos armazéns e dos celeiros, e `madeira.no_chao(tipo)` à parte, no `+12`. Não servem de conta pra outro sistema. Sem armazém (ou celeiro), só o `total`. Com um deles, sempre em duas linhas: numa só encosta na caixa da fé. Suíte `barra_estoque_test` (aceita nomes de casos); BAR-01 a 06 na [bateria](testes/bateria-jogando.md).
- `godot/madeira.gd` controla troncos, pilhas e pátio. `godot/saldo.gd` controla quantidade e reservas. Canteiros na [2.2](planejamento.md#armazéns-na-22).
- Pátio com 2 pilhas de cada material por armazém (`madeira.PILHAS_NO_PATIO`); com tudo cheio ninguém junta nada, e o carregador parado leva a carga pra uma obra. [Detalhes](historico.md#rodada-d-22-dez).

### Armazém nível 2

- [Regras](planejamento.md#melhorias-no-livro-28-dez). Toda melhoria de prédio é uma linha em `construcao.MELHORIAS`, com o `tipo` do prédio; **a mesma chave em `essencia.CONHECIMENTOS` a tranca no Livro** (`construcao.melhorias_de` diz o que o cinzel oferece; `pode_reformar` e `reformar` não olham o Livro, porque o save abre as obras antes do deus). O armazém segue funcionando na obra e **só o `limite` dos saldos muda** (`armazens.por_nivel`): nunca trocar o `Saldo`, que guarda reservas e viagens. O que a mão solta num armazém em obra vai pro estoque, e a equipe tira dali. As pilhas da frente têm a meta `estoque` e os lugares em `armazens.PILHAS`: quem varre as malhas do armazém pra medir o prédio pula elas. Modelo do GPTÉCO por `construcoes_modelo.vestir_armazem`. `melhoria_armazem_test` (aceita nomes de casos); ARZ-01 a 09 e ANI-14 na [bateria](testes/bateria-jogando.md).

### Quem só carrega

- **Carregadores:** quem está em `Oficios.SO_CARREGAM` só leva (`rotinas.so_carrega`), além da equipe de construtores. Ofício novo com a mesma regra entra nessa lista. Na estrada, `trecho_pra_levar`. O campo chama de volta por `devolver_ao_campo`, com a conta em `campos.faltam`/`pedindo`.
- Suíte `carregadores_test`; OFI-26 e 27 na [bateria](testes/bateria-jogando.md).

## Árvores, pedras e lenha

### Física de árvore e pedra

- **Caixa de obra e do Tutu:** a altura sai de `arvore_fisica.altura_em`; lote novo que não é prédio pronto fica com 8 m se não entrar ali.
- **Pedra e árvore** têm a mesma física em `arvore_fisica.gd` (o que vale para uma vale para a outra; só da pedra: `bater_em_pessoas` e o telhado). Suítes `opcoes_test` e `pedra_test`.
- A pedra acerta o aldeão por colisão no voo (`arvore_fisica.bater_em_pessoas`, de lado ou de cima) e a força é o peso vezes a velocidade em direção a ele (`avora.impacto_de_pedra`: abaixo de 1 nada, de 1 a 4 cambaleia, 4 ou mais cai). Cambaleio em `rotinas.cambalear` (0,7 s parado no lugar, balança pro lado do tranco e segue). O dano é de [vida.gd](#vida-de-aldeões-e-tutu), também no Tutu (`bater_no_tutu`). A pedra quica pro lado. Só a queda mexe no alinhamento e na missão. ALD-11 e ALD-20 na [bateria](testes/bateria-jogando.md).
- Árvore solta é obstáculo por 20 s (`rotinas.CAIDA_VIRA_SERVICO`) antes de virar serviço.

### Desenho da mata

- As quatro árvores e a pedra são do GPTÉCO e não se redesenham aqui. Arte nova entra por `ferramentas/construcoes/mata.py PASTA_DA_ARTE`, que só acerta a cor do vértice e grava por cima de `godot/modelos/` (**o nome do arquivo é o tipo da árvore em todo o jogo e no save**).
- **A árvore é uma malha só:** a importação (`materiais.gd`) guarda o nó `Longe` na malha de perto e tira ele da cena; `copas.gd` junta as duas ao abrir. `cenario_lotes.gd` só agrupa objeto de uma malha.
- `folhagem.gdshader`: alfa do vértice 1 é folha e balança, 0 é tronco. Quem é folha sai da altura na textura (`copas.CASCA`). Suíte `paisagem_test`; MAT-17 a 20 na [bateria](testes/bateria-jogando.md).
- **GLB trocado no mesmo nome abre o velho até importar**, sem erro nenhum. `copas.falta()` percebe e a partida importa sozinha.

### Mata que rebrota e frutas

- **As frutas estão desligadas** (Jean, 29 dez) por uma chave só, `mata.da_fruta := false`: ninguém entra em `mata.frutas`, nem abrindo save, e a frutífera é árvore comum pra mão, lenhador e Tutu. O código fica; pra religar basta `true`. Todo o resto do jogo pergunta por `mata.frutas`, nunca pelo modelo. Os casos de fruta da `mata_test` ligam a chave (`COM_FRUTAS`); `desligadas` prova o jogo como está.
- [Regras](planejamento.md#mata-que-rebrota-27-dez) e [simulação](historico.md). Tudo em `godot/mata.gd` (`v.mata`): `mudas` (idade), `frutas` (tempo desde a última colheita) e as constantes.
- **Árvore nova nasce só por `mata.criar`**, e quem tira fonte continua passando por `tirar_das_fontes`, que chama `mata.esquecer`.
- **`madeira.rendimento(n)` é tudo o que resta**, pedra também; sobra vira pilha por `madeira.empilhar`. Fruta é `trigo` com a marca `fruta` (`Morador.fruta`, meta da pilha): vale como colhida e não paga o marco `colheita`.
- **`m.tipo == "fruta"` só vale com a fonte em `mata.frutas`**, porque o tipo fica do serviço anterior. Save na mesma versão, campos opcionais `muda`, `porte`, `fruta` e `semente`.
- **Teste em que a comida ou quem está à toa importa** limpa (com a chave ligada) `v.mata.frutas` antes. `mata_test` aceita nomes de casos; MAT-01 a 14 na [bateria](testes/bateria-jogando.md).
- **Replantio:** `mata.replantar`, chamada só por `rotinas` no estado `plantar` (não vai no save: a muda já nasceu e ele volta a entregar). `mata.pra_cortar` nunca devolve muda.

### Fonte que acabou

- **Fonte que acabou some:** quem tira a última unidade chama `vila.esgotar(fonte)` (`avora.gd`): sai de `reservas` e `caixas` na hora e fica só o desenho, a árvore cai e a pedra afunda.
- **Nada em `reservas` fica em 0.** `remover_arvore` continua sumindo direto; as duas passam por `tirar_das_fontes`.

### Escolher a árvore ou a pedra

- **Lenhador e pedra** (`rotinas.ir_a_fonte`): vale a menor soma da ida até a fonte com o dobro da distância dela até o armazém que deve receber (`voltas_das_fontes`: o mais perto da fonte com vaga); com peso igual as árvores do caminho empatam. Números no [histórico](historico.md#avisos-na-árvore-celeiro-de-500-e-lenhador-perto-25-dez). Suítes `desejos_test` (casos `cuidar` e `crise`), `celeiro_test` e `armazens_test`; ARV-19 a ARV-22, CEL-10 e ALD-21 na [bateria](testes/bateria-jogando.md).
- **Pedra solta por quem não é mineiro:** `proxima_pedra_rara`, irmã de `proximo_corte_raro`.
- **Pedras:** `avora.espalhar_pedras`, chamada só na partida nova (`partida.gd`). Save na mesma versão: `cidade.automatico` opcional e o ofício `pedreiro`. Suítes `oficios_test` e `pedra_test`.

### Lareira: lenha das casas

- **Lenha:** `godot/lareira.gd` (`v.lareira`). Uma volta por dia, no começo do entardecer (`paga` guarda o dia); quem quer saber de uma casa pergunta `lareira.fria(predio)`.
- **O que conta como guardado é só o saldo dos armazéns**, menos o reservado, menos o maior entre `RESERVA` e o que a bandeira segura. `sono.piso` é onde o frio pesa; a janela, `ceu.atualizar_janelas`.
- **Suíte que mede madeira ou sono por mais de um dia e quebrar com isso desliga `Lareira.ligada`.**
- Suítes `lareira_test` e `pedreira_2_test` (aceitam nomes de casos); LEN-01 a 09 e PED2-01 a 10 na [bateria](testes/bateria-jogando.md).
- [Regras](planejamento.md#lenha-replantio-e-pedra-28-dez), [números](historico.md#lenha-replantio-e-pedreira-nível-2-28-dez) e [simulação](ideias/31-lenha-e-pedra.md).

## Campos, trigo e comida

### Campo

- `godot/campos.gd`; ficha "Campo" no `catalogo.gd` (2 madeiras, obra de 30 s sem andaime, aba Produção, 7 x 7 m). A partida nova não tem campo. **Mira:** o campo (`Ficha.mira_no_chao`, `construcao.mira_no_lote`) só entra na mira do martelo e da cópia com o ponto do chão dentro do lote, pronto ou em obra. Broto 3 min → verde 3 min → dourado esperando a colheita, no tempo da simulação e de noite também; cada chuva completa um estágio (`campos.chover`, chamado pela chuva em `milagres.gd`). Pronto, o campo não bloqueia a passagem (sai dos `fixos`) e `construcao.livre` usa `campos.ocupa`. Plantas em MultiMesh por campo, malha trocada por estágio. Save: `campo` na obra. Suíte `campo_test`; CMP-01 a CMP-08 na [bateria](testes/bateria-jogando.md).
- O molde de campo confere o quadrado girado dele, não a caixa alinhada ao mundo, e gente não impede campo. Recusa nova em `validar_predio` sempre preenche `motivo_predio`. `testar_canto` em `campo_test`; CMP-24 na [bateria](testes/bateria-jogando.md).

### Plantio, colheita e entrega

- `campos.convocar` chama gente antes das obras. Estágio `PREPARO` depois da ceifa; `Campo.trabalho` serve pra ceifa e pro preparo. O corte vira `feixes` no campo; quem ceifa leva `CARGA` por viagem (`Morador.trigo`, separado de `carga`) até `celeiros.acesso(n)`: a célula livre perto da porta que tem rota até a praça, olhando a volta toda do lote. Sem celeiro que aceite, devolve ao campo (`campos.devolver`) ou leva pra casa: ninguém para na rua com trigo. Estados em `rotinas.gd`: `lavoura`, `lavrar`, `levar_trigo`, `devolver_trigo`. Save: `trabalho` e `feixes` no campo, `trigo` na pessoa (opcionais). Suíte `plantio_test` (aceita o nome do caso depois de `--`); CMP-10 a CMP-18 na [bateria](testes/bateria-jogando.md).
- **Trigo** (`campos.gd`): cada campo dá 35 de comida, quatro vagas e uns 233 s de trabalho por ceifa e por preparo. As contas são por m² (`COMIDA_POR_M2`, `M2_POR_VAGA`, `TRABALHO_POR_M2`): mudou `catalogo.CAMPO_RAIO`, mudam as três juntas. `CARGA` 12, `POR_AGRICULTOR` 6; `alimenta` arredonda pra baixo e dá 10 por campo. `EQUIPE` = 2: a vaga seguinte é folga. `convocar` completa a equipe de todos os campos com caminho antes da folga (`RODADAS`), mesmo contra a preferência; `voltar` manda a folga pro campo sem equipe ao entregar. "Gente de menos" e `andando` olham a equipe, não as quatro vagas.

### Colheita com a mão

- Tudo em `godot/colheita_mao.gd` (`v.colheita`). Segurar o clique 0,3 s parado num campo dourado colhe: 15 s de simulação por campo (`campos.COM_A_MAO`), até `SAFRA_NA_MAO` = 35.
- **No dourado, clique curto copia, arrasto puxa o mapa (28 dez), segurar colhe**; o gesto é de `toque.gd`. `campos.ceifar_com_a_mao` anda o mesmo `c.trabalho` e `c.ceifado` dos agricultores, sem virar feixe.
- **O trigo na mão é uma pilha de `madeira.gd` do tipo "trigo"**: limite por material em `LIMITES` (não usar `MAX_PILHA` direto), `na_palma` põe em pé na mão aberta. Celeiro: `colheita.entregar` (na mão e em `lenha.soltar`), o que não cabe fica na mão. Chão: `campos.recolher_pilhas` manda agricultor, `m.saldo.tipo == "trigo"` diferencia da madeira e da pedra; `lenha.recolher` põe em `m.trigo`. Alinhamento: ato `colheita` (20) por `deus.agir_em_parte`, só na entrega pela mão com `celeiros.crise`.
- **Trigo que entrou no celeiro não vira pilha de novo, menos no mapa 5 com o último celeiro demolido; a do kit (meta `kit`) não paga alinhamento nem marco.** Save na mesma versão: pilha com `tipo = "trigo"`; fechar com trigo na mão deixa a pilha no campo de onde saiu. Suíte `colheita_mao_test`; CMP-29 a CMP-38 na [bateria](testes/bateria-jogando.md).

### Pilha de trigo

- **Pilha de trigo que recebe outra** passa por `madeira.misturar`: entrou trigo, sai a marca de fruta. Save na mesma versão. CAS-24 a 28, MAT-15, MAT-16 e VEL-13 na [bateria](testes/bateria-jogando.md).

### Celeiro

- `godot/celeiros.gd`: um `Saldo` de "comida" por celeiro, até `CAPACIDADE` (500); `total()` é a comida da cidade: com celeiro pronto, o trigo solto só entra nela depois de entregue (a barra de cima mostra ele no `+12`). Ficha no `catalogo.gd` (12 madeiras e 4 pedras), modelo em código por `criar_celeiro`, com 10 lugares de sacos que aparecem a cada 50. Cada celeiro leva `celeiro` na obra, no save. Painel com comida e detalhe da população no mouse (`rotinas.mostrar_detalhe`). Suíte `celeiro_test`; CEL-01 a CEL-09 na [bateria](testes/bateria-jogando.md).

### Consumo

- `celeiros.comer` desconta a cada 5 s (cada morador conta 1, 48 fazem uma unidade: 0,25 por minuto) do celeiro mais cheio; a refeição no meio vai no save (`refeicao`). O primeiro campo da partida nasce verde uma vez só (`cidade.campo_verde_dado`, no save). Teste que conta feixes desliga com `celeiros.consumindo = false`. Suíte `consumo_test`; o `equilibrio_test` planta e come.

### Fome e crise de comida

- `estreando()`: por 60 s depois do primeiro celeiro, trigo no chão ou nas costas segura a crise. Caminho do campo (`alcancavel`) é conferido por `campos.atualizar`, e não só na colheita.
- Tudo em `godot/celeiros.gd`.
- **Desde 25 dez a comida não tem aviso na tela (pedido do Jean): quem fala é o trigo na Árvore dos Desejos.** O pedido entra com `celeiros.comida_no_fim()` (menos de 2 min guardados, ou 10% da capacidade somada com menos de 5 min) e sai com `comida_de_volta()` (20% e 4 min, ou 10 min, ou 80% cheio).
- **Nível** (`alerta`), só interno, pra crise e pro desejo de crianças: `pouca` amarelo, `critica` laranja (menos de 5 min guardados faltando campo ou gente, menos de 2 com a produção bastando; some 1 min acima), `acabou` vermelho. Na tela, um aviso só por vez: campo parado, depois crescimento, também com pouca comida (`rotinas.mostrar_aviso`, `rotinas.aviso`); em zero, os de crescimento calam. Clique no aviso de campo parado → `avora.levar_camera(celeiros.lugar_do_problema())`: o campo de `campos.com_problema()` ou a praça.
- **Fome** (`sentir_fome`): `fome` são segundos de dia com comida zero, no máximo 300; `ritmo()` cai até 75% aos 120 s e 40% aos 300; de noite não soma; com comida volta tudo em 60 s.
- **Toda conta nova de andar ou trabalhar multiplica por `rotinas.folego(m)`**, que devolve 1 pro agricultor no campo ou com trigo e pro livre do socorro; descanso, reza, idade e gravidez não mudam; fugir e pegar fogo também não. `crise`: do primeiro zero até haver 6 min guardados e nenhum aviso, uma volta a 1× por crise (não é a mesma de `cidade.socorro`, que só acaba com 10 min). Save na mesma versão: `cidade.fome = {tempo, crise}` opcional. O sono usa o mesmo piso de 40%. Suíte `fome_test`; FOM-01 a FOM-11 na [bateria](testes/bateria-jogando.md).

## Ofícios e automático

### Ofícios

- `Morador.oficio` ("" é livre) em `godot/oficios.gd`: dar e trocar, o lugar onde se solta (`lugar_de`), prévia, marco da praça, o + (na Casa de Ofícios) e a divisão inicial (`repartir`).
- **`Morador.tipo` é só o material da tarefa, não o trabalho da pessoa.** `rotinas.distribuir` manda cada um pro seu ofício e, com quem sobrou, faz o serviço de livre; `convocar_obras(..., ajuda)` separa construtor de ajudante (40%, um por obra: `obra.ajudante`). `campos.sustentam` conta gente e campo (`POR_AGRICULTOR`); `campos.socorrer` é a ajuda de 4 de trigo por crise (`cidade.socorro`). Auras num lote só (`auras.gd`, `aura.gdshader`), painel em `ui/painel_oficios.gd`. Mecânica nova pergunta `deus.sabe("nome")`: na campanha é sempre sim. Save na mesma versão, campos opcionais. Teste de obra, corte ou campo precisa dar o ofício (`v.oficios.dar`). Suíte `oficios_test`; OFI-01 a OFI-16 na [bateria](testes/bateria-jogando.md).
- **Ofício:** soltar em outro trabalho troca; ninguém volta a `""`. Lenhador com uma árvore em pé (`oficios.distancia_da_fonte`: apontada pela mão ou a 2,5 m). `repartir`, `mais` e `lugar_de` respeitam `conhecido`.
- **Ofícios:** a lista é `Oficios.TODOS` com `NOMES`, `COR`, `FORMA`; painéis, conta e automático saem dela. Por que um livre não serve: `oficios.nao_serve`.
- **O jogador lê "mineiro"; a chave segue `pedreiro`.**

### Pedreiro (o "mineiro") e ofício novo

- **Pedreiro:** `oficios.distancia_da_fonte(chao, pedra)` serve árvore e pedra; serviço em `rotinas.quebrar_pedra`, e `falta_pedreiro()` diz quando o livre também busca. Ofício novo entra em `oficios.gd` (tabelas e a lista `TODOS`), `velhice.PESADOS`, `auras.INDICE` com a cor e a forma no shader, `desenhar` do painel, chapéu em `aparencia.vestir` (cada um usa duas linhas da paleta da `multidao`).
- Suítes `oficios_test` e `pedra_test`. [Regras](planejamento.md#pedreiro-e-ofícios-automáticos-26-dez).

### Divisão do começo

- A partida nova começa com 1 pedreiro, tirado dos livres (ficam 4). A divisão do começo é a lista `oficios.NO_COMECO`, na ordem dos moradores; quem passa dela começa livre. Com pedreiro desde o começo, `falta_pedreiro()` já nasce valendo a reserva de 12, e a vila guarda bem menos pedra sem parar obra. OFI-10 na [bateria](testes/bateria-jogando.md).

### Automático

- [Regras](planejamento.md#automático-pela-necessidade-28-dez) e [simulação](historico.md#automático-pela-necessidade-e-bandeira-28-dez). `godot/automatico.gd`: **ofício novo entra com uma função em `regras`** que devolve `{minimo, quer, vagas}`; `medir` reparte a gente, `antes` guarda os alvos das últimas conferências e **só sobra o que passou do maior deles** (`sobram`). Troca de gente passa por `oficios.trocar`; **ato do jogador chama `oficios.da_mao(m)`** (soltar e o painel já chamam), e o automático respeita por um dia. Meta de comida e freio saem de `cheio()`, o que cabe nos celeiros, nunca de minutos fixos. A frase do painel é `frase()`, uma chave de texto.

### Mural, auras e Casa de Ofícios

- **Casa de Ofícios:** `oficios.casa` é a obra pronta, `pode_gerir()` pergunta por ela, painel em `ui/painel_casa.gd` (`oficios.gestao`), `transferir(de, para)` quando não há livre. O mural (`oficios.painel`) só conta. Demolir chama `oficios.fechar_casa()`.
- Modelo em `oficina_modelo.gd`. Suíte `essencia_test`; ESS-01 a ESS-12 na [bateria](testes/bateria-jogando.md).
- **Mural:** `ui/painel_oficios.gd` com abas Vila e Ofícios (`mostrando(aba)`; auras em todos só na Ofícios). Linha nova só quando o sistema existir.
- `auras.gd`: todos com a aba Ofícios do mural ou o painel da Casa de Ofícios aberto, só o da mão com um aldeão na mão, nada no resto; vale também com o jogo pausado. OFI-11 e OFI-12 na [bateria](testes/bateria-jogando.md).
- **Mural:** o marco dos ofícios é um mural de avisos (`marco.gd`), com os materiais do poço e sem nada de ofício no modelo; a mão passa por cima dele. Ofício novo entra só no painel. `Oficios.exige[oficio]` diz o conhecimento que o libera (vazio = desde o começo, como nas fichas de construção); sem ele, o ofício não aparece na lista nem é dado ao soltar. OFI-13, OFI-17 e OFI-18.

## Pedreira

### Pedreira

- [Regras](planejamento.md#pedreiro-e-ofícios-automáticos-26-dez). `godot/pedreiras.gd` (`v.pedreiras`): `locais` (prédio → recurso e lote), vagas, `preencher` e `convocar`. Uma por cidade (`Ficha.unico`).
- **Postos, rota, sólidos, grua e golpe são os do desenho do GPTÉCO** (`pedreira_modelo.gd`). O lugar é fixo: ver a linha da vaga.
- **A vaga é de uma pessoa (Jean, 31 dez):** `m.pedreira` e `m.corte` (o lugar no corte), dados só por `fixar` e tirados só por `largar` (mudou de ofício, `oficios.dar`) ou pela morte. `preencher`, a cada rodada de dia, dá as vagas sem dono aos mineiros mais perto e **deixa sempre um de fora**; soltar um aldeão nela com a mão dá a vaga mesmo que ele seja o último. `quebrar_pedra`: dono só vai pra pedreira; o de fora, pilhas, pedra solta e, sem nenhuma, ajuda num lugar sem dono, uma viagem por vez. Trocar de ofício pelo painel ou pelo automático tira primeiro quem está de fora, menos o último (`oficios.candidato`). Demolida, todos ficam sem vaga; erguida de novo, enche outra vez.
- **Entre a célula livre e a boca (creche e Pedreira), o caminho é `passagem(...)`, de `boca_do_patio.gd`:** sem vizinho por perto é a linha reta de sempre; com vizinho, dá a volta pelo vão. `pontos[0]` é a célula livre. Ninguém liga as duas em linha reta por conta própria. Suíte `quina_test`.
- **O lote é fechado na grade, e o pátio só se anda pela boca:** a rota vai até `acesso`, `encostar` entra pelo caminho do desenho, e quem está lá dentro sai por ele (`origem` em `calcular_rota`, `sair_do_patio` em `iniciar_rota`); rota nova que não passe por essas duas atravessa a rocha. Pessoa só bate em `partes`; pedra e árvore, na caixa toda. Ritmo em `SEGUNDOS`, por nível, e `CARGA`; mexeu, mede com `pedreira_sim`.
- **Quem trabalha nela tem `fonte` = o prédio**, que não está em `reservas`: conta nova sobre `fonte` precisa olhar `pedreiras.locais`. Pó e lascas saem de `bater`, quando a ferramenta encosta. Save na mesma versão: `pessoa.pedreira` (índice da obra) com `pessoa.corte`, e `pessoa.bloco` (obra, posto, tempo), opcionais. Suíte `pedreira_test` (aceita nomes de casos; `dia` mede o ritmo); ESS-16 a 19 na [bateria](testes/bateria-jogando.md).

### Pedreira por nível

- **Pedreira por nível:** vagas, blocos e desenho saem de `pedreiras.vagas(n)`, `blocos(n)` e `pedreira_modelo.nivel(n)` (posto, pra onde olha, caminho, sólidos e grua de cada desenho); nunca de `VAGAS` direto. Quantos blocos a viagem traz é `m.blocos`. Outra pedreira = outra linha em `NIVEIS` e em `construcao.MELHORIAS`.
- Suíte `pedreira_2_test`; PED2-01 a 10 na [bateria](testes/bateria-jogando.md).

## Famílias e idades

### Idade, sexo e moradia

- `godot/familias.gd`: `Morador.mulher`, `nasceu` (data no tempo de `ciclo.simulado`; a idade é conta, nunca contador), `crianca`, `filho` (cresceu na casa onde mora) e `tamanho`. Uma conferência a cada 5 s faz crescer (`crescer`), ampara criança sem adulto e muda um adulto de casa.
- **`rotinas.nascer` cria um adulto (começo e testes); quem nasce na vila é `familias.nascer`, criança.** `rotinas.distribuir` tira as crianças antes de dar serviço: tarefa nova que varra `moradores` precisa pular `m.crianca`. Casa nova não cria ninguém. Corpo pelo `familias.vestir`. `v.e_aldeao(n)` no lugar de comparar com `CAIXA_ALDEAO`. Texto de ofício no feminino: chave com `_F`. Save na mesma versão, `idade`, `mulher` e `filho` opcionais. Suíte `familias_test`; FAM-01 a FAM-11 na [bateria](testes/bateria-jogando.md).
- [Regras](planejamento.md#rodada-da-família-27-dez) e [simulação](historico.md#rodada-da-família-27-dez). Casa de 5 vagas por 10 madeiras (`catalogo.gd`), `familias.INFANCIA` 1200, `ADULTOS_POR_REPRODUTOR` 3.
- **Tempo que depende de alguém ser adulto sai de `INFANCIA`** (`velhice.IDADE_DO_REFUGIADO` também), nas suítes inclusive.
- **Um casal com reprodutor por casa:** `familias.dividir_casais`, uma mudança por conferência, só de dia, conferindo as vagas das duas casas com a cama guardada das grávidas; `mudar_alguem` troca a criança longe dos pais por um avulso da casa deles. Sem isso, com 5 camas, dois casais dividiam a casa e irmãos pequenos passavam uns 30% do tempo separados.
- **Suíte que conta cama** fixa `fichas["Casa"].vagas`.

### Casais, gravidez e criança secreta

- **Mudar de casa passa por `mudar`**, que já manda a pessoa andando pra casa nova. Quem é o único adulto da casa leva as crianças (`juntar`).
- Tudo em `godot/familias.gd`; toda data é no tempo de `ciclo.simulado`.
- **Só nasce gente de casal com reprodutor** (`com_reprodutor`) e com comida (casa e cama não contam). `Morador`: `id` (nunca se repete), `pais`, `par` (os dois lados), `gravida_ate`, `pai_do_bebe`, `pronto_em`, `luto_ate`. A cama do bebê é reservada no começo da gravidez: conta de vaga é por `ocupacoes()`, `cabe` ou `casa_com_vaga(perto, contagem, camas)`, nunca por gente na casa. Casal só passa por `formar`, `perder` e `impedimento` (sexo, par, parente). A conferência roda a cada 5 s em três passos seguidos (`ETAPAS`); em teste, `conferir()` faz os três.
- **Criança nunca reza** (`rezar_perto`).
- **Criança secreta** (`conferir_saida`): só sem nenhum casal possível; **nenhum texto, aviso, recado ou número pode contar isso ao jogador**, e aviso novo de nascimento precisa ficar calado nesse caso. `Oficios.REPRODUTOR` só passeia. Save na mesma versão: por pessoa `id, pais, par, gravidez, pronto, luto`, na cidade `familias`, todos opcionais. Suíte `casais_test`; CAS-01 a CAS-15 na [bateria](testes/bateria-jogando.md).

### Nascimento, descanso da mãe e vitória

- Tudo em `godot/familias.gd`.
- **Gravidez pede só casal com reprodutor e comida**: cama e casa não seguram ninguém, então **grávida pode não ter cama e `camas_livres()` pode ser negativo**. A cama que houver continua reservada no começo da gravidez; sem nenhuma, o bebê nasce sem casa, ao lado da mãe.
- **Descanso da mãe:** `descanso(n)` = 3, 5, 8, 12, 17, 23 min e segue, por `m.filhos` (dela, com qualquer par), mais o minuto de formar. `m.pronto_em` é a data do descanso simples e `m.espera` o tamanho inteiro: `proxima_gravidez(m)` soma a espera de novo enquanto o casal não mora junto (`juntos`), e a casa no meio do caminho tira o dobro na hora. Gravidez sempre 6 min (GPTÉCO, 25 dez). Mudar espera só por `esperar_por`.
- **Avisos** (`conferir_aviso`): só os de crescimento.
- **Nenhum fala de cama nem de casa** (quem conta é a casinha na Árvore dos Desejos, por `familias.falta_casa()`, calculada na hora e fora do save; a linha "Sem casa" do painel e do mural fica).
- **Sem casal possível entre os adultos, avisos e casinha calados, por causa da criança secreta**. Teto escondido `MAXIMO_DE_GENTE` = 1000.
- **Vitória:** `partida.virou_cidade()`, 40 moradores e 80% com casa; o objetivo mostra as duas partes. Save na mesma versão: `pessoa.espera` e `filhos` opcionais, `pronto` pode ser negativo. Suíte `casais_test`; CAS-16 a CAS-24 na [bateria](testes/bateria-jogando.md).

### Creche

- [Regras](planejamento.md#creche-28-dez) e [simulação](historico.md#creche-28-dez). `godot/creches.gd` (`v.creches`): `locais`, vagas em `conferir` (etapa de `familias.ETAPAS`, logo depois dos partos) e ida em `levar`, chamada por `rotinas.distribuir` antes de as crianças irem brincar.
- **A vaga é `m.creche` e o lugar do pátio é `m.posto`**, fixos até ela sair (`sair`). Estados `ir_creche`, `patio_creche` e `creche`. Como na Pedreira, o lote é fechado na grade e o pátio se anda pelo caminho do desenho (`creche_modelo.LUGARES`): rota nova passa por `rotinas.origem_da_rota` e por `sair_do_patio`.
- **Cuidador** ocupa o posto 10, fora das dez vagas. Use `creches.onde(m)` para os trajetos de crianças e cuidadores. `atribuir` e `sair` mantêm `m.cuida` e o responsável do prédio juntos. `procurar_cuidador` preenche os postos antes de distribuir ofícios. Prefere idoso sem ofício, depois qualquer adulto livre, inclusive o último. Com titular adulto, a troca por idoso espera a noite e a saída do titular do pátio.
- **De dia** só `aberta(n)` libera o trajeto e o desconto. Se o cuidador sai, as crianças voltam pelo portão sem perder a vaga. À noite, basta o vínculo para descontar. A mão e a atribuição de ofício chamam `retirar`, que impede voltar até virar o dia (`pessoa.retirado_creche` no save). A contagem e os painéis mostram Cuidador separado dos livres, sem botão e fora de `Oficios.TODOS`.
- **Pátio aberto** (creche, Pedreira e Recanto): `chao.abrir_patio` faz `pisar_em` devolver o piso do prédio lá dentro, com uma rampa de 1 m na frente do vão. Na ladeira o prédio fica na base de pedra e o chão da ilha passa até 1 m abaixo: quem anda por `solo_em` afunda. Prédio novo com gente andando dentro tem de abrir e fechar o dele.
- **O desconto de 30% da mãe só mora em `encurtar`** e a marca é `m.descontou`, zerada em `dar_a_luz`: mexer em `pronto_em` ou `espera` por outro caminho não pode perder nem repetir isso. Gestos por `Gestos.brincar`, escolhidos pelo lugar e não pelo sorteio; `Pular`, `Dancar` e `Apontar` são novos. Janelas do pátio em `ceu.atualizar_janelas`. Save na mesma versão: `pessoa.creche` (obra, lugar, brinca; lugar 10 é quem cuida) e `pessoa.descontou`, opcionais. Suíte `creche_test` (aceita nomes de casos); CRE-01 a 13 na [bateria](testes/bateria-jogando.md).

### Velhice e refugiados

- Tudo em `godot/velhice.gd`, chamado por `familias.ETAPAS` a cada 5 s. `Morador`: `idoso`, `velhice_com` e `morte_com` (idades em segundos, tiradas do `id`: 108 a 132 min de vida adulta, 25 a 35 de velhice), `partindo` (chegou a hora, só vai pra casa) e `recolhido` (exausto ou partindo: **quem manda gente trabalhar confere este, não `exausto`**). `envelhecer` tira lenhador, construtor e reprodutor, solta o serviço e desfaz o casal se o outro ainda é adulto; grávida espera o parto. `oficios.pode(m, oficio)`: o idoso só fica livre ou no campo. À toa, só pilha solta e trigo de socorro. `folego` = fome × `vigor` × 0,75 do idoso, piso de 40%, e agora vale na lavoura também. Morte: em casa pelo mesmo caminho do exausto, sem casa na praça, onde estiver depois de 5 min; quem morre passa por `velhice.morrer`.
- **Conta de casal, nascimento ou parentesco usa `familias.gente_jovem()`, não `moradores`.** Refugiados (`conferir_refugiados`): 30 min seguidos de `sem_saida_desde`, 2 homens e 2 mulheres a pé, sem nada. Aviso `VILA_SO_IDOSOS` só sem nenhum adulto: com adulto e sem casal, silêncio, por causa da criança secreta. Recado: usar `familias.avisar(texto)`, que faz fila. Mecânica `deus.sabe("velhice")`. As costas curvas ficam em `animacao_aldeao.gd`. Save na mesma versão: `pessoa.vida = {velhice, morte, idoso}` opcional. Suíte `velhice_test`; VEL-01 a VEL-12 na [bateria](testes/bateria-jogando.md).

## Vida, dano e cura

### Vida de aldeões e Tutu

- Tudo em `godot/vida.gd` (`v.vida`), com [regras do Jean de 2 jan](planejamento.md#vida-mal-e-combate-2-jan). `quem` é o `Morador` ou o `v.tutu`, e cada um leva a sua em `quem.vital`. **O que se guarda é a parte (0 a 1), não os pontos:** quem cresce ou envelhece troca de máximo e mantém a porcentagem sem ninguém fazer nada.
- **Dar dano:** `v.vida.ferir(quem, pontos, origem, do_tutu := false)`, e nada mais mexe na vida pra baixo. Zerou, o aldeão morre ali mesmo por `velhice.morrer` e o Tutu vai se recuperar. Com `do_tutu`, sobra sempre 1. Prontos: `levar_fogo(quem, distancia, do_tutu)`, `levar_pedra(quem, forca, do_tutu)`, `levar_arremesso(quem, impacto, do_tutu)`. Quem percorre `moradores` e fere alguém percorre uma cópia, porque a pessoa pode sair da lista.
- **Curar:** `v.vida.curar(quem, parte)`, em parte da vida máxima (`0.05 * dt` = 5% por segundo). Vale na hora, sem os 10 s da cura natural, e devolve true só se a vida subiu: é a pergunta do milagre ("curou alguém ferido?") e do sinal em cima da pessoa.
- **Perguntar:** `v.vida.parte(quem)`, `pontos(quem)`, `maximo(quem)`, `inteiro(quem)`; `quem.vital.manco` (abaixo de 40%) e `quem.vital.morto`. `v.vida.feridos` tem só quem não está inteiro, pega fogo ou ainda mostra a barra: **varrer essa lista, e não a vila, pra achar quem curar.**
- **Com mais de 40 feridos, quem só espera sarar é conferido a cada 6 passos** (`vida.POUCOS`, `RITMO`), com o tempo somado em `vital.pendente`. Em chamas, sempre todo passo.
- **Gente nova** (soldado, inimigo, idade do Tutu): uma linha em `MAXIMO` e um caso em `tipo`. Precisa de `corpo`, `vital` e, se não for `Morador`, do próprio jeito de morrer em `ferir` e de curar em `ritmo`.
- **A pedrada forte passa por `derrubar`, que não fere:** quem cobra é quem chama (`impacto_de_pedra`, `pousar`, a cocada), pra nunca cobrar duas vezes.
- **Fogo:** a queimadura corre em `vida.atualizar` enquanto o estado é `em_chamas`; apagar o fogo por qualquer caminho já para a dor. Fogo novo põe de novo os 4 s. `vital.piso` é o que esta bola pode deixar: 10 pra quem estava com a vida cheia, zero pros outros.
- **Cura natural** (`ritmo`): só quem está parado à toa, na praça ou em casa. Entre duas etapas do serviço a pessoa passa por `espera` e `livre`: `livre` só conta depois de 5 s.
- **Mancar** é `vital.manco`: o passo em `rotinas.andar` (x 0,75, fora a fuga) e o corpo em `animacao_aldeao.gd`. Ninguém larga o serviço nem rende menos.
- **Tutu se recuperando** (`v.vida.recuperando`): é dono do turno em `tutu.atualizar`, logo depois de sair de baixo de obra, e `a_toa` responde falso. Dorme no Recanto; sem Recanto ou sem caminho, ao pé da Árvore dos Desejos; sem caminho nenhum, onde está, no máximo 90 s depois. `tutu.acordar` não vale nessa hora, só com `mesmo_ferido`.
- **Barra:** `godot/ui/barras_de_vida.gd`, com os SVGs do GPTÉCO em `godot/ui/vida`. No projeto ela desenha direto do SVG, sem importar.
- Save na mesma versão: `pessoa.saude` e `cidade.saude_tutu`, opcionais, só de quem está ferido. Suítes `vida_test` e, com creche, Pedreira e Gravidade, `vida_no_patio_test` (aceitam nomes de casos); VIT-01 a VIT-15 na [bateria](testes/bateria-jogando.md).

## Noite e sono

### Dia, noite e velocidades

- Dia de 20 min em `godot/ciclo.gd` (hora do céu separada do tempo da simulação, salva no campo `ciclo` do save). Céu, sol e lua, estrelas, templo dourado, mar mais escuro e janelas acesas por casa em `godot/ceu.gd` (sem luz dinâmica nova; o vidro sai da cor #394249 da malha da casa). Noite em `rotinas.gd` (`noite`): ninguém pega tarefa nova, entrega em andamento termina, obra espera o dia. Velocidades em `avora.gd` (`definir_ritmo`: mais passos por segundo, cada um com 1/60 s de simulação; `tempo` da vila virou relógio real da mão e da câmera; em 2× e 3× a parte interativa roda uma vez por quadro). Painel em `godot/ui/relogio.gd`. Suíte `ciclo_test`; CIC-01 a CIC-08 na [bateria](testes/bateria-jogando.md).

### Sono

- **Turno da noite** (ramo de teste). A lua em `ui/botoes_da_obra.gd` marca uma obra até o próximo amanhecer. `rotinas.turno` (turno.gd) usa a convocação comum, só para construtores adultos aptos, até quatro IDs. O primeiro trabalho consome a ordem até amanhecer, mesmo após cancelar, concluir ou carregar. Cada minuto efetivo de construção por pessoa dá −0,30 ponto percentual de alinhamento e +3 de medo bruto. A cada segundo de trabalho a pessoa deve 0,48 s da manhã, mesmo se voltar a dormir à noite. A dívida individual vai no save e corre em paralelo à exaustão comum.
- Tudo em `godot/sono.gd`. Cansaço = segundos acordado, por data: `m.cansaco` no instante `m.sono_em`, lido por `sono.cansaco(m)` (0 a 1650). Dormindo, tira 10 por segundo em casa (até 0) e 5 na praça (até a metade do que tinha, `piso_do_sono`). `sono.conferir` passa por cada pessoa a cada 5 s, em rodízio: põe pra dormir quem está em casa ou na praça de noite, atualiza `m.vigor` (1 até 1200, 0,85 em 1650) e recolhe o exausto.
- **O setter de `Morador.estado` acorda quem muda de estado: não escrever `dormindo` por fora.** `recolher` larga madeira e pedra em pilha (trigo e entrega quase chegando terminam antes) e solta tudo por `esperar()`: **reserva nova de trabalho precisa ser desfeita em `Morador.esperar`.** `m.exausto` fica fora de `distribuir` e só levanta com 600 (casa) ou a metade (praça). `folego` = fome × `vigor` × idade, nunca abaixo de 40%; o agricultor é isento só da fome. No templo de noite, volta pra casa. Mecânica `deus.sabe("sono")`. Bocejo e cabeça pendendo em `animacao_aldeao.gd`, só de perto. Save na mesma versão: `pessoa.sono = {cansaco, exausto, cama}` opcional. Suíte `sono_test`; SON-01 a SON-10 na [bateria](testes/bateria-jogando.md).

### Cama da noite

- `godot/camas.gd` (`v.camas`). [Regra do Jean](planejamento.md#cama-da-noite-31-dez) ("Meio-termo", 31 dez): casal, grávida, criança e quem cuida dela dormem na casa da família; os outros escolhem, ao anoitecer, a cama livre mais perto. Quem é do casal e está a mais de `LONGE` (90 m) também dorme perto, só naquela noite, se não deixar criança sozinha.
- Se a rota da visita falhar, tenta a própria casa com vaga e até três outras livres mais próximas antes da praça.
- **`m.casa` é onde ele mora e não muda por causa do sono; `m.cama` é a entrada de onde dorme hoje, e `m.pouso`, a porta que vale agora** (a cama, ou a casa). Código de porta, rota, janela e frio da noite usa `pouso`; ocupação, família, creche, felicidade e lenha usam `casa`.
- **Mandar alguém pra casa é `rotinas.voltar(m)`**, nunca `ir(m, frente_da_casa(m), "voltar")`: é ela que escolhe a cama. O setter de `Morador.estado` larga a cama quando a pessoa sai pra outra coisa. Save: `visita.cama`, opcional. Suíte `camas_test` (aceita nomes de casos); SON-11 a 14 na [bateria](testes/bateria-jogando.md).

## Corpo e gestos dos aldeões

### Corpos, cores e barriga

- Homem, mulher, menino, menina, velho e velha feitos em código em `godot/corpos.gd`, no esqueleto e nas animações de sempre (`aldeao.glb` segue dono dos dois; a malha dele não aparece mais).
- **Uma malha com uma superfície só por corpo**, dividida por todos (`Aparencia.malha_de`, preparadas em `aquecimento.gd`); três níveis sobre os mesmos vértices.
- **Cor de cada pessoa:** `Aparencia.tinta(cores)` devolve um material por combinação, com uma imagem de 8 pontos (`UV.x` escolhe a parte: camisa, pele, cabelo, calça, fixo), a cor do vértice dá sombra e peça de cor fixa, e `trama()` dá o grão do pano (`UV2`; parado na pele). Não usar superfície nem `set_surface_override_material` por parte.
- **Trocar de corpo é `familias.vestir(m)`**, que olha sexo, idade e gravidez. `familias.barriga(m)`: 1 a 3, de 2 em 2 min, só no corpo de perto. Barba em metade dos homens e coque em metade das mulheres, pela `variante`.
- **Longe** (`multidao.gd`): homem e mulher na mesma malha, `UV.y` diz de quem é a peça e `INSTANCE_CUSTOM.w` escolhe; cor do vértice em `CUSTOM2` (no lote o `COLOR` é da instância e sai preto). `Aparencia.aliviar` tira dos clipes as trilhas dos dedos, que não mexem em nada: osso de dedo não anima mais. Arte final do Higgsfield: devolver outra malha em `Corpos.malha`, com os mesmos ossos e `UV.x`. Nada novo no save. Suíte `corpo_test`; NPC-01 a NPC-08 na [bateria](testes/bateria-jogando.md).
- Mexeu no lote de longe ou no cenário em lote: rodar também a `render_test`.

### Gestos

- Tudo em `godot/gestos.gd`: `GESTOS` (ferramenta, apoio no chão, alcance), `SERVICOS` (serviço → gesto → peso) e `desenhos()`, poses dizendo só onde ficam mãos, pés, tronco e ferramenta; `posar` acha o resto do corpo e `clipe` grava, uma vez, no esqueleto de sempre.
- **Quem trabalha parado chama `Gestos.trabalhar(m, dt, ritmo)` a cada passo, no lugar de `animar`**, e `servico(m)` diz qual é; reza entra por `rezar` e tempo livre por `folga`.
- **A ferramenta é do clipe:** `Morador.animar` chama `equipar`, então trocar de animação já a guarda. Ela vai no osso `MiddleHand`, que o corpo não usa.
- **Carga:** `rotinas.mostrar_pacote` chama `carregar`, que sorteia ombro, colo ou costas (`JEITOS`); daí em diante `animar("Man_Walk")` já vira o clipe com os braços na carga (`COM_CARGA`), então **não compare `current_animation` com `Man_Walk` pra saber se alguém anda**. A carga é uma malha só, já no lugar; trabalhando, fica no chão.
- **O desenho sai do lugar, a pessoa não:** `giro_alvo`, `avanco_alvo` e `lado_alvo` movem só `m.figura` (chegar no tronco, virar pra quem conversa, abrir espaço na reza); nunca mexa em `corpo` por causa de um gesto. O susto (`animo.gd`) segura o golpe e levanta os braços com a ferramenta. Na Pedreira, os gestos batem de frente no corte (`aproximar` usa `Modelo.GOLPE`) e o pó sai quando `Gestos.bateu(m)`, não pelo relógio. Sorteio próprio: nada aqui chama `randf` da simulação, e `equilibrio_test` tem de sair igual.
- **Clipe novo no lote de longe** entra sozinho por `multidao.CLIPES` (até 64), em 6 bits do `INSTANCE_CUSTOM`. Suíte `gestos_test` (aceita nomes de casos); GES-01 a 19 na [bateria](testes/bateria-jogando.md).

### Peças presas no esqueleto

- **O esqueleto do aldeão tem mais de uma peça presa (`Chapeu` e `Ferramenta`), em qualquer ordem: pegar pelo nome, nunca a primeira.** Suíte `gestos_test`, caso `chapeu_longe`; [causa](historico.md#aldeão-que-sumia-de-longe-e-deixava-a-carga-28-dez).

## Felicidade, medo e vizinhança

### Felicidade e proteção do começo

- [Regras, números e simulações](ideias/29-felicidade-medo-casas.md). `godot/animo.gd` (`v.animo`): `felicidade()`, `medo`, `assustar(ato, onde)`; **todo ato novo que assusta passa por `assustar`**, e o que o Tutu faz, por `assustar_do_tutu` ([medo dele](#vida-à-toa)). Ritmo de trabalho sai de `rotinas.folego` e `folego_na_obra`, com o piso de 40% depois do ânimo.
- Começa em 30. Proteção até 60 ou 30 minutos simulados, salva com a vila. A ajuda fica em `godot/deus.gd`. A chuva útil conta uma vez por sequência, a colheita de socorro por fração e as obras pelo maior total já alcançado.

### Vizinhança

- Conforto por tipo em `godot/vizinhanca.gd`, limitado a ±15. Creche exige criança na casa. Totem acelera trabalho no raio. Só templo recebe oração. Os dois primeiros santuários e totens de cada tipo dão 1 de Fé por minuto cada.

### Carinhas nas casas

- Atlas do commit ce5d5a1. O molde mostra só mudanças efetivas. A casa nova mostra o saldo local. Com o Mural, média dos moradores com a defasagem da vila e o medo, omitindo casas vazias.
- Casa em obra: com o molde na mão, a mesma conta pelo lugar dela, sem criança, com a carinha a 60% (`EM_OBRA`). É só prévia: a obra não entra no conforto nem no cache de `vizinhanca.gd`. Reforma conta como casa pronta.
- Prédio com efeito (`EFEITOS`) em obra conta na prévia como se já estivesse de pé, também pra não prometer o efeito de um segundo igual. Com a casa na mão, `vizinhanca.motivos` põe a carinha em cima de cada prédio que pesa, um por tipo: o pronto mais perto ou, sem nenhum, a obra mais perto a 60%. A carinha da própria casa só fica a 60% quando a obra muda a carinha. A Creche não entra: casa nova não tem criança.

## Fé, milagres e alinhamento

### Fé

- [Regras](planejamento.md#equilíbrio-da-fé-27-dez) e [contas](ideias/26-fe.md). Tudo em `rotinas.gd`, junto de `FE_NO_TEMPLO`.
- **Fé que a vila ganha sozinha passa por `juntar_fe(quanto, ate)`**, que nunca tira de quem já tem mais; prêmio (missão, porte) soma direto em `fe` e pode passar do limite. `rendimento_da_reza()` é a queda por tamanho de vila, `limite_de_fe()` o que cabe. Prédio novo de reza entra nos dois: `Ficha.permite_oracao` e a conta de `limite_de_fe`.
- **Quem reza é `rotinas.reza(m)`:** livre, reprodutor e idoso sem ofício. Quem tem trabalho não vai ao templo, e ofício novo fica de fora sozinho. FE-06 na [bateria](testes/bateria-jogando.md).
- **A fé parada tem de continuar lenta:** só limitada, quem gasta sempre nunca chega ao limite e ela paga tudo. Suíte `fe_test`; FE-01 a 05 na [bateria](testes/bateria-jogando.md).

### Templo

- **Templo:** ficha comum, aba Fé, 20 madeiras e 12 pedras, `unico` (`construcao.ja_tem`); fé 0,30 por segundo de reza (`rotinas.FE_NO_TEMPLO`), só nele; `rotinas.rezar_perto` devolve falso sem lugar de oração; o brilho da noite entra por `ceu.iluminar_templo`. Save na mesma versão: `cidade.desejos` opcional, e dentro dele `cuidando` e `festejou` também. Suíte `desejos_test` (aceita nomes de casos); ARV-01 a ARV-14 e ARV-19 a ARV-22 na [bateria](testes/bateria-jogando.md).

### Chuva

- **Chuva:** `campos.chover(centro, molhados)`, um estágio por campo por milagre; `chuva.campos` e `chuva.util` no save; `campos.esticar` anima a altura.
- Nuvem da chuva em `godot/nuvem.gd`, com retomada pelo tempo restante do milagre.

### Milagre da Cura e custo por milagre

- **Fé de cada milagre:** `milagres.CUSTO[nome]` (Chuva e Fogo 40, Cura 60, Gravidade 100), que também dá a ordem dos botões. Milagre novo: uma linha ali e outra em `AVISOS`, com os dois textos em `textos.csv`, o ícone em `ICONES` (SVG branco de 28 px em `ui/`, lido por `Cura.arte`), e o lançamento em `milagres.mouse`, que cobra por `gastar(nome)`. Se cai onde o jogador clica, o raio da roda vai em `NO_CHAO`; o ponto já chega preso na área da cidade por `alcance.prender`.
- **A névoa** é de `godot/cura.gd` (`v.milagres.cura`): `abrir(centro)`, 8 m, 10 s, 5% da vida máxima por segundo por `vida.curar`, desde o começo e na área toda. Percorre `vida.feridos`, nunca a vila. Em cada pessoa vale só a névoa mais antiga que a cobre, então duas não somam.
- **Quem cura:** `vida.aliado(quem)`. Inimigo, quando existir, ganha o tipo `inimigo` em `vida.tipo` e fica de fora sozinho (`vida.INIMIGOS`).
- **Alinhamento:** ato `cura` em `deus.ATOS`, igual ao da chuva e com contador próprio na trava; uma vez por névoa, só se a vida de alguém subiu. O Tutu não aprende: `Cura` não tem par em `essencia.CONHECIMENTOS`.
- **Desenho:** uma malha por névoa, em três alturas (`CAMADAS`), com a altura do chão medida uma vez ao nascer; fases, fios e faíscas em `cura.gdshader` pela `idade`. Cor por `cores()`, na mesma passagem da borda da área. Arte do GPTÉCO em `godot/ui/cura`, lida direto do arquivo no projeto.
- **Sinal:** `cura.curando` tem quem ganhou vida no último passo (em chamas não entra), e `ui/barras_de_vida.gd` desenha em cima da cabeça ou ao lado da barra.
- Save na mesma versão: `nevoas` opcional (`centro`, `tempo`, `util`). Suíte `cura_test` (aceita nomes de casos); MIL-08 a MIL-17 na [bateria](testes/bateria-jogando.md).

### Gravidade

- Tudo em `godot/gravidade.gd` (`v.milagres.gravidade`): `abrir`, `soltar` (mão rápida arremessa, parada deposita), `fechar` (tempo, Esc, chacoalhão, foco: deposita sempre). A fé sai por `milagres.gastar` quando entra o primeiro; aberta à toa não custa.
- **O que gira e o que desce fica em `v.voos`, mas quem move é ela:** `gravidade.tem(n)`, que `avora.atualizar_voos` respeita, igual à carga no ar do Tutu. Por isso quem já pula o que está em `voos` não precisa saber dela. Arremessado, vira voo comum.
- **Trigo e comida ficam de fora (Jean, 2 jan):** `puxar` pula pilha de `tipo` "trigo" (o cesto de fruta também é), que não sobe, não decide o tipo e não custa.
- **Nunca mistura:** com a esfera vazia, o mais perto do centro decide (empate é recurso); `puxar` só procura o outro tipo quando ela esvazia. Limites em `CABEM` (20) e `PESSOA` (5). Pilha divide em `pegar_da_pilha`; pedra solta e árvore, não. Coisa nova que ela possa pegar entra em `puxar`; quem pode subir, em `serve`. **Inimigo fica de fora: a mão nunca pega inimigo.**
- **Borda da área (Jean, 2 jan):** só o centro respeita a folga (`alcance.prender`, em `chao`); `livre` não pergunta o alcance de cada item, então a roda de 9 m vale inteira. Ao descer, `vago` só dá lugar onde a mão alcança. Os outros milagres e a mão seguem com `alcance.tem_o`.
- **Reservas:** as da mão, por `lenha.cancelar`; dividindo, só cancela quando o que sobra não cobre o reservado.
- **Pousar** usa `suprimentos.entregar_da_mao` na obra e `avora.pousar` no resto, sem a marca `da_mao`: depositar não mexe na barra nem conta pras cargas do Livro. Arremesso leva a marca, como na mão.
- **Arrancar:** tronco a até 1,2 m do centro por 3 s (`mirar_tronco`), ato `arrancar` em `deus.ATOS`. Com o tronco no centro, o resto em volta espera. `mata.vedar(q)` marca o lugar, e `mata.lugar` e `replantar` respeitam por um dia (`vedado`).
- O tempo é o de verdade (`dt / Engine.time_scale`), porque o gesto é da mão: a 3x não encurta, em pausa para.
- **Save:** a esfera não é salva. `gravidade.no_chao(n)` dá ao `arquivo.corpo` a pose de onde cada um saiu ou vai pousar; o que descia em cima de prédio ou obra (`entra`) volta pra de onde saiu, porque aberto o jogo ninguém faz a entrega. `vedados` (`p`, `falta`) é opcional, na mesma versão.
- **Desenho** em `godot/gravidade_visual.gd` (`gravidade.visual`), que só lê a regra e nunca a muda. Seis peças que nascem uma vez com a vila: a esfera (`gravidade.gdshader`, um quadro de frente pra câmera com núcleo, ramo, halo, fendas e lascas), a roda de 9 m (`gravidade_roda.gdshader`), dois fios (`gravidade_fio.gdshader`) e uma malha só pra luz do pé, de noite. Por quadro só mudam uniforms; nada pode ser criado ali.
- O ramo é `carga() / CABEM` do aro: 18° por unidade, 90° por pessoa. Casca por `resta` (abre nos últimos `SOME`, luz e roda se apagam em `APAGA`). O relógio é `visual.passo`, que em pausa não anda: **não usar `v.tempo` nele**. `fechar` e `milagres.cancelar` chamam `visual.limpar()`.
- **A roda acompanha o chão** por 240 alturas (`assentar`), medidas de novo só quando ela sai do lugar. A altura vem de `relevo.com_a_terra`, a mesma conta de `pisar_em` sem o raio de física.
- **Cor pintada = cor na tela:** os três shaders passam por `tinta_exata.gdshaderinc`, que desfaz a curva de filme do ambiente. Mudou a exposição em `avora.gd`, mudar lá (a suíte confere). Serve pra qualquer shader `unshaded` com cor de prancha.
- Na mão ela usa a pose da bola de fogo, mais alta (`ERGUE`) e com os dedos em concha (`mao.CONCHA`). Suíte `gravidade_test` (aceita nomes de casos); MIL-18 a MIL-35 na [bateria](testes/bateria-jogando.md).

### Alinhamento

- **Alinhamento:** `deus.alinhamento` é inteiro de -10.000 a +10.000 e só muda por `deus.agir(ato)`, `deus.desfazer(valor)`, `deus.ignorar` e `deus.viver`; valores em `deus.ATOS`, repetição em `repetidos`; na tela, `texto_alinhamento()`, na barra `porcento()`, no céu `fracao()`. Essas três são só de mostrar, porque arrastar a barra troca o valor (`arrastado`, `ui/arrastar_alinhamento.gd`, ligado em depuração e fora do executável de venda); conta de regra e save usam `alinhamento`. O prédio guarda o que deu em `obra.alinhou`. Save na mesma versão: `alinhamento_fino`, `repetidos` e `alinhou` opcionais. Suíte `alinhamento_test`. OFI-01 a 05, 19 e 20, CMP-04 e 25, ALI-01 a 07 na [bateria](testes/bateria-jogando.md).
- **O grosso vem de como a vila vive:** `animo.atualizar` chama `deus.viver` a cada segundo com `felicidade_do_deus()` e `medo` (o susto que o Tutu deu fica de fora); o que a cidade já deu fica em `cidade.vida` (centésimos de %, ±25% × min(1, cidade.pico_populacao / 40), ambos no save) e o alinhamento anda igual. Com 40 pessoas a taxa cheia é de 0,5% por minuto para cada lado. O ritmo usa a população atual, até 80. Mudar a barra por felicidade ou medo é só ali. Com a barra em 100%, `vida` só conta o que ela andou. A dica da barra sai de `deus.como_vive` (feliz, com medo ou nenhum lado), sem número, teto nem trava. [Contas](ideias/32-alinhamento-e-rezador.md).
- **Santuário +2%, totem −3%, só os dois primeiros de pé de cada tipo** (`deus.PREDIOS_QUE_CONTAM`, em `construcao.gd`): conta quem tem `obra.alinhou` diferente de zero. Demolido um que conta, outro pronto do mesmo tipo herda o `alinhou` (`demolicao.sucessor`), sem mexer na barra nem repetir a ajuda. A ajuda do santuário também para no segundo (`animo.nova_obra`). ALI-07 e ALI-13 a 15 na [bateria](testes/bateria-jogando.md).
- **Antes de alterar o excedente de gente livre ou medir FPS da Pedreira 2 e dos gestos em GPU, combinar com o Jean.**

### Trava dos atos repetidos

- **Trava** em `deus.TRAVA` (ato → contador): cada repetição vale 0,7 da anterior até zero e volta inteira depois de 20 min sem nenhum.
- **Nenhum texto, aviso ou número pode contar isso ao jogador.** `agir_em_parte` não passa pela trava.
- `chuva`, `cura` e `carinho` também estão na `TRAVA`, cada um com contador próprio: param em 1%, 1% e 0,5%.
- Trigo, fogo, custo de fé e o que o Tutu aprende não mudam. Ato novo que dê pra repetir de graça entra na `TRAVA`. Ritmo esperado por ilha: `metas` na `alinhamento_test`. ALI-11 e 12 na [bateria](testes/bateria-jogando.md).

### Reza na varanda

- `godot/rezas.gd` (`v.rezas`). [Regra do Jean](planejamento.md#reza-na-varanda-do-templo-31-dez): sobem os degraus e rezam em roda na varanda, 18 lugares entre as colunas (`lugares`); sem lugar, entram pela porta e rezam escondidos, com a mesma fé. Santuário e totem seguem sem reza.
- **O lugar é `Morador.roda`** (número, `DENTRO` ou `SEM`), largado pelo setter de `estado`. Estados: `templo` (pelo chão), `subir` (em linha reta) e `rezar`. Só quem chega perto guarda lugar. `m.alvo` é sempre o templo. Quem reza dentro tem `corpo.visible` falso sem estar `em_casa`.
- **O lote do templo é fechado na grade:** rota nova passa por `rotinas.origem_da_rota` e por `rezas.descer`, como na Pedreira e na creche. O pé nos degraus vem de `chao.abrir_degraus`. As medidas (varanda, degraus, parede, colunas) são as do `templo.glb`: modelo novo do templo pede medir de novo.
- O Tutu não pega quem está rezando. Quem ganha trabalho sai na hora (`oficios.dar`). Suíte `reza_test` (aceita nomes de casos); FE-07 a 10 na [bateria](testes/bateria-jogando.md).

## Árvore dos Desejos

Modelo aprovado: **não mudar o modelo**.

### Desejos

- Regras em `godot/desejos.gd` (`v.desejos`), modelo aprovado em `arvore_desejos.gd` (**não mudar o modelo**).
- `v.templo` é o templo construído e pode ser nulo: **ninguém mais usa `get_node("Templo")`**, e pra "tem chão?" ou "centro da praça" existe `v.centro_da_praca()`.
- **Desejos:** `quer` (nasce, com 15 s de vontade), `atendido`, `faz_sentido`, `resolvendo`; conferência a cada 5 s.
- **Começou a resolver, conta como atendido (Jean, 25 dez):** com `resolvendo` verdadeiro, `cuidar` tira o pedido da árvore, com uma festa por falta (`festejou`), e a falta segue acompanhada em `cuidando`, nunca junto com `ativo`. Quem já estava cuidando quando a falta nasce nem vê o pedido. Vale como resolver: obra que recebeu material ou trabalho nos últimos 10 min (`OBRA_PARADA`; de noite não conta como parada; no máximo 20 min ao todo sem nada ficar pronto, `PAUSA_MAXIMA`), casa pronta com outra riscada (3 min), produção de campo pronto acima da `marca` (uma safra de folga), produção que já sustenta todos, gravidez em curso. Parou de resolver e a vontade (`quer`) continua por 15 s: o pedido volta.
- **Comida em zero nunca fica calada** (`comida_zerou`, que é a `celeiros.crise`; achado do GPTÉCO): o trigo aparece mesmo com ele resolvendo, e enquanto ele resolve o relógio não corre. O relógio `ignorado` só corre com o pedido na árvore e só zera quando a falta acaba de verdade (`resolveu`); sumir por outro motivo o guarda por 5 min. Crianças: nasceu alguma e não há mais grávida, atendido. Pena por dia em `PENA`, só a maior, por `deus.ignorar`.
- **Criança secreta:** casa segue `familias.falta_casa()` e crianças pede casal possível; desejo novo que envolva gente precisa da mesma trava. Na tela nunca há número nem prêmio. O mensageiro é só um passeio (`disponivel_em` segura as tarefas), sem estado novo.

### Ícone de desejo

- **Ícone de desejo:** medido na tela (`desejos.no_mouse(cursor)`), e com `vila.lendo` a mão sai da frente.

### Árvore da Aurora (bem) e medalhão

- `godot/arvore_aurora.gd`: `vestir(raiz)` depois do Eclipse, `clarear(raiz, bem)` de 0 a 1 e `equilibrar(raiz, fracao)`, o zero da arte, que some das folhas e flores a 25% de cada lado.
- **O medalhão é o medidor (Jean, 26 dez):** materiais `sol` e `sol_aurora` recebem `meio` e `linha` até 100% de cada lado; a divisa e a metade da lua ficam em `medalhao.gdshaderinc`, usado pelos dois. `desejos.lado` (-1 a 1) é o alinhamento mostrado; `mal` e `bem` saem dele. Peças de `aurora.py`. Suíte `desejos_test`, caso `aurora`; ARV-23 a 26 e 28 na [bateria](testes/bateria-jogando.md).

### Árvore do Eclipse (mal)

- `godot/arvore_eclipse.gd`: `vestir(raiz)` põe espinhos, correntes e coroa; `escurecer(raiz, mal)` recebe de 0 a 1. Quem chama é `desejos.escurecer`: segue `deus.fracao()` devagar, pula direto com `lado = INF` (ilha nova e save).
- **Mudança do mal nos shaders `arvore_desejos*.gdshader` fica dentro de `if (mal > 0.0)`, a do bem em `bem > 0.0`, a do zero em `meio > 0.0`.** `papel` diz o que cada malha é (7 a 9, os enfeites, que têm material próprio em `desejos.materiais`). Peça nova nasce do próprio pé (`CUSTOM0`), gerada por `ferramentas/arvore_desejos/eclipse.py`; fotos com `eclipse_foto.gd`. Enfeites em `Modelo.ESCALA_DOS_DESEJOS`. As medalhas não mudam de cor. Murchar é só do desejo ignorado, em qualquer estágio. Suíte `desejos_test`, caso `eclipse`; ARV-15 a 18 na [bateria](testes/bateria-jogando.md).

## Essência e Livro da Criação

[Regras](planejamento.md#essência-v1-e-casa-de-ofícios-26-dez).

### Essência, marcos e Livro

- **Essência** em `godot/essencia.gd` (`v.essencia`): marcos, preços e `ESCALA` só lá. Marco novo: chave em `MARCOS` e, se for ato, `essencia.acontecer(marco)` no lugar do ato; se dá pra ver olhando a vila, em `cumpriu()`. Guardado no deus: `essencia`, `conhecimentos`, `marcos` (ilha → lista); um marco na lista nunca paga de novo.
- **Abas:** o `ramo` de cada linha de `CONHECIMENTOS` é a aba dela (`construcoes`, `melhorias`, `tutu`); aba nova é uma linha em `livro.RAMOS` e nasce sozinha. O aprendido desce pro fim, a bolinha acende com `essencia.da_pra_aprender`, e a última aba aberta fica só na sessão. Depois de comprar, `RESPIRO` ignora o clique dobrado.
- **Melhoria de prédio só existe depois do prédio:** `essencia.pede(c)` acha sozinha, pelo `predio`, o conhecimento que ensina ele; prédio básico não pede nada. Vale no cartão, na compra, no aviso, na bolinha e no botão de teste.
- **Conhecimento novo:** uma linha em `CONHECIMENTOS` (ramo, custo, prédio) e `ficha.conhecimento` com o mesmo nome em `catalogo.gd`; o Livro (`ui/livro.gd`, L) monta o cartão sozinho. **Habilidade do Tutu** é a linha com `predio` vazio, `nome` próprio e ramo `tutu`: o cartão mostra a pata, e a ação dela em `tutu_habitos.ACOES` leva o mesmo nome em `saber`. Com `milagre`, o cartão fica escondido até o jogador lançar o dele (`essencia.aparece`). **Brinquedo** é a linha com `brinquedo`: o cartão mostra o modelo e pede o Recanto.
- **Livro aberto pausa** (`definir_ritmo(0)`) e bloqueia teclado e câmera.
- [Regras](planejamento.md#essência-v1-e-casa-de-ofícios-26-dez) e [números](historico.md#lume-e-brasa-fora-da-tela-29-dez). `avora.missao()`, `LUME`, `BRASA` e o campo `missoes` do save  não existem mais: **objetivo novo é marco em `essencia.MARCOS`**, com `MARCO_X` (o que fazer) e `MARCO_DICA_X` (como, em uma linha, no mouse). No canto só aparece `avora.dica_do_comeco()`, até plantar a árvore. São 12 marcos somando 120. `essencia.levou()` conta em `cidade.cargas` (save opcional) o que a mão põe no estoque: árvore ou pedra em `avora.pousar` (marca `da_mao`, posta ao soltar ou segurar) e trigo ou fruta em `colheita_mao.entregar`, uma vez por pilha. Kit, monte de madeira ou pedra e comida que já esteve no celeiro (marca `levada`, no save) não contam. Lume e Brasa ficam guardados pra ilha introdutória.
- Suíte `essencia_test`; ESS-01 a ESS-12 e ESS-25 a ESS-30 na [bateria](testes/bateria-jogando.md).

## Tutu

### Poses

- **`animacao_tutu.atualizar` escreve tronco, cabeça, pernas e braços inteiros, todo quadro**; as poses do recanto e da vida à toa entram por cima, por `peso`. Pedida uma pose com ele em outra, ele fica em pé antes (`seguinte`). Eixo ou peça nova numa pose precisa ser escrita também na pose em pé. Nada disso vai no save. Suíte `recanto_test` (`de_pe`); TUT-10 na [bateria](testes/bateria-jogando.md).

### O que o Tutu solta e o alinhamento dele

- **O que o Tutu solta ou joga sozinho leva a marca `do_tutu`** (meta no nó), que sai em `pousar` e em `iniciar_queda`: sem alinhamento e sem missão pro jogador; ato novo do Tutu precisa da mesma marca.
- **O tapa nunca pesa no jogador** (não existe em `deus.ATOS`), e carinho em cima de um ato mau também não (no neutro, como comer cocô, vale como um carinho qualquer). Save: `corpo.do_tutu` opcional. Suíte `alinhamento_test`; ALI-08 a 10 na [bateria](testes/bateria-jogando.md).

### Hábitos e ensino

- **`tutu_habitos.gd`, em `deus.tutu`:** `ACOES` é a tabela (tipo, lado, vontade de nascença, o `saber` do Livro que ela pede, nome, mensagem de depois, e `pesa`, `carinho` e `vivido` pra quem foge do padrão). Por ação, `vontade` (0 a 1), `rumo` da última lição e `feitas`. Carinho sobe 30% do que falta, tapa multiplica por 0,6 e **abaixo de 15% da vontade de nascença vira zero, definitivo**: quatro tapas saindo dela. Cada ato sobe `0,02 × v × (1 − v)`, sem teto.
- **Ação nova:** uma linha em `ACOES`, o caso dela em `tutu.alvo_de` (nulo = não dá agora) e em `tutu.comecar_ato`, `habitos.comecou(a)` quando começa de verdade, `tutu.terminou(a)` no fim, e os dois textos em `textos.csv`. Sorteio, ensino, índole, save e livrinho entram sozinhos.
- **Linha nova só pra comportamento diferente de verdade (regra do Jean, 29 dez).** Milagre, construção ou brinquedo novo entra numa linha que já existe. Meta: umas 40 ensináveis, umas 25 no lançamento. Animação de charme (se espreguiçar, cheirar flor) é à vontade e fica fora de `ACOES`: nem livrinho, nem sorteio.
- **Sorteio** a cada 50 a 90 s à toa (`tutu.ENTRE_ATOS`), em dois passos: primeiro o tipo (`tipo` de cada ação, `TIPOS`), mais `A_TOA`, que está sempre lá; depois a ação dentro dele, pela vontade. O tipo pesa a soma das vontades do que dá pra fazer agora, até o teto dele, e o que passou da vontade de nascença por ensino ou gosto soma ao teto. **Ação nova entra sem mexer no teto:** divide a vez com as do mesmo tipo e não tira a dos outros. Mudou a vontade de nascença de uma que já existe, o teto anda junto (`tutu_test`, `sorteio`).
- **Com hora própria, fora desse sorteio:** `coco_na_porta` (`tutu_coco.gd`) e as três de brinquedo (`recanto.gd`).
- **Família ajudar** (tipo `ajudar`: madeira, pedra, comida, obra e construir): pesa só a maior vontade dela, e conta uma vez na índole; nunca duas ajudas seguidas, nem de tipos diferentes. A lição numa vale um quarto nas outras (`×1,1` ou `×0,9`, sem descer de 0,02): só o tapa direto zera. Ação com `saber` não aprendido não sai no sorteio, não recebe a lição da família e não aparece no livrinho (`habitos.existe`).
- **Lição:** `tutu.ato_aberto()` diz qual ato o carinho ou tapa pega: o que ele está fazendo ou o que acabou há até 14 s. **Uma por ato** (`ensinado`). Tapa no meio larga o que ele tem nas patas, mesmo depois da lição; fora de um ato não ensina nada. `ato_de_agora()` diz o ato mesmo já ensinado: carinho em cima de um ato mau nunca vira bondade do jogador.
- **Índole** (`indole`, −1 a 1): sai do que ele aprendeu e viveu, no máximo 0,05 por minuto. A soma é dividida por 3 (`INDOLE_CHEIA`), sem depender de quantas ações existem; as do cocô pesam metade e a neutra não conta. **Nada dela aparece na tela**; a aparência dele vai ler daqui.
- Save: `deus.tutu` opcional; ação desconhecida é esquecida, valor impossível recusa o save.

### Ajuda e Construtor avançado

- **Coleta única:** madeira e pedra dividem vontade, lição e peso (chave interna `madeira`). Com as duas fontes disponíveis, compara pedidos das obras e lenha da noite menos estoques e entradas. Empate favorece madeira.
- **`tutu_ajuda.gd` (`tutu.ajuda`)**: pedra pro armazém, comida pro celeiro, material até a obra e erguer prédio ou reforma. `procurar(a)` guarda o plano e devolve o alvo; `comecar(a)` reserva na fonte; `cuidar(dt)` é dono do turno enquanto `ocupado()`. A árvore inteira continua em `tutu.gd`. **Quem interrompe ele chama `ajuda.desistir()`**, que larga a carga se houver.
- **Só o que sobrou:** pilha, feixe cortado em campo sem ninguém ou falta de obra que passou 20 s (`SOBRA_POR`) sem reserva, só de dia, a até 60 m. Não corta e **não quebra pedra**: das pedras da ilha, só leva a que já tem 6 ou menos. Na obra, segue `em_ordem`, a bandeira e o que se deve às mais antigas; estrada fica de fora.
- **Ceifa (exceção ao que sobrou):** campo dourado serve na hora, com agricultor nele ou não; o quase colhido parece até 60% mais perto (`QUASE_NO_FIM`), e **com agricultor lá os últimos 3 trigos ficam pra ele, na escolha e durante o corte** (`pode_ceifar`). Fase `ceifando`: guarda a vaga no celeiro antes de cortar, leva primeiro os feixes sem dono e completa até 12 com `campos.ceifar_com_a_mao`, a mesma safra dos agricultores, sem virar feixe. O monte ao lado dele já é a carga. Para cheio, no fim do maduro ou ao anoitecer, e a vaga que sobra é devolvida. **Uma ceifa a cada 240 s no máximo** (`ENTRE_CEIFAS`): sem isso ele trazia 21% da comida; assim, uns 11%. Pose: a do novelo.
- **Carga:** até 12 madeiras, 12 comidas ou 6 pedras. **Nas patas ela é uma pilha comum de `lenha.pilhas`, toda reservada no nome dele e com o limite no que já tem**: os totais seguem certos, ninguém pega dela e nada junta nela. `suprimentos.falta` já desconta o que ele traz; conta nova de material a caminho pergunta `ajuda.trazendo(obra, tipo)`.
- **Chamado:** cada serviço esquecido, cada campo que amadurece e cada obra com tudo entregue chama ele uma vez, e a vontade decide (`ouvir_o_chamado`). O que já chamou não esconde outro do mesmo tipo mais longe; no sorteio ele continua valendo. Só com o sorteio ele quase nunca pegava uma obra na hora certa. Sabendo construir, só obra pra erguer chama enquanto houver casa subindo, ou outro prédio sem mais nada pra buscar que ainda não chamou (`espera_obra`): templo esperando pedra não prende a ajuda dele.
- **Construir:** qualquer prédio, novo ou em reforma, com tudo entregue (`pronta_pra_erguer`; Jean, 29 dez, antes só casa). Estrada e campo não (`NAO_ERGUE`). A da bandeira primeiro, depois a mais perto, a até 60 m, pela força de 6 construtores (`construcao.trabalhar(obra, dt × 6)`), somada à de quem já está lá. Obra em que ele não chega sai da escolha por 90 s (`sem_caminho`).
- **Obra que some ou se completa com ele carregado:** ele guarda no armazém e o ato não conta. Sem lugar, larga ali e descansa 90 s.
- Save: `cidade.ajuda_tutu`, opcional, só com carga nas patas ou erguendo. Para entrega em armazém ou celeiro, `local` guarda o índice do destino no histórico. A carga volta com as vagas reservadas antes do primeiro passo. Ceifando, volta já levando o que cortou. A caminho da fonte ele esquece, e a reserva não vai pro save.
- Suíte `ajuda_tutu_test` (aceita os nomes dos casos); TUT-20 a 30 na [bateria](testes/bateria-jogando.md).

### Cartão do Tutu

- **Fixo, embaixo à direita (`tutu.cartao`, Jean e GPTÉCO, 29 dez).** Fechado, a carinha e o que ele faz; sempre à vista, menos com o menu de construções aberto e antes de plantar. `abrir()`, `fechar()`, `alternar()`; aberto é `menu.visible`, e os botões estão em `botoes`.
- **Só fecha por clique nele, no Tutu, no X ou Esc.** Vista, giro, zoom, clique no mapa, `cancelar()` e os próprios botões não fecham. Aberto, ele tem largura única (`LARGURA_ABERTO`): texto novo do cartão tem que caber nela (`tutu_cartao_test` mede).
- **Aberto não para o Tutu.** Ao abrir, ele olha pra mão por 1,5 s (`olhadinha`), só com a cabeça e só se `pode_olhar()`; nada é interrompido.
- **C e T (`pela_tecla`)** valem com o cartão aberto ou fechado e só com ele à vista (`na_tela`: no quadro e sem árvore, prédio, morro ou o cartão na frente, pela mesma conta do ponteiro). Não valem com o jogo parado, livro, painel ou menu aberto. Painel novo entra nessa lista.
- **Com algo na mão** (`mao_vazia()` falso) a lição vale, mas a mão não vai até ele.
- **Contorno dourado (`hora_de_ensinar`):** segue `recente`, os 14 s da lição, e some na hora em que ela é dada. **Zero enquanto `em_ato()`: nada pode avisar antes nem durante uma maldade (regra do Jean).**
- **Gesto que começou no mundo passa por cima dele** (`deixar_passar`), e o aviso comprido do meio chega pro lado (`avora.desviar_aviso`).
- Suíte `tutu_cartao_test` (aceita os nomes dos casos); TUT-01, 05 e 50 a 54 na [bateria](testes/bateria-jogando.md).

### Pôr pra trabalhar, alegria e birra

- **`tutu_humor.gd` (`tutu.humor`)** cuida do modo; o que vai no save (`alegria`, `ajudando`, `birra`, `emburrado`, afagos) é do deus, em `tutu_habitos.gd`, com os números. Botão no [cartão dele](#cartão-do-tutu), que troca de nome conforme o modo.
- **Trabalhando pra vila** (`ajudando`; na tela, "Pôr pra trabalhar" e "Dar folga") ele não apronta, não brinca, **não aprende nem muda de lado** (`ato_aberto()` fica vazio e `fez` não conta gosto; serviço começado por ordem leva `habitos.mandado`, que vai no save, e segue sem contar mesmo se ele for solto no meio) e não passeia fora da vila. `trabalhar(dt)` escolhe o próximo serviço: obra com tudo pra erguer, obra esperando material, e o resto pelo gosto dele, sem repetir enquanto houver outro. Termina a viagem antes de escolher a obra pronta. Velocidade 4,0 no serviço, 5,5 indo erguer. Descansa de 3 a 5 s entre serviços. Entre duas árvores continua valendo a pausa específica da madeira.
- **Alegria, de 0 a 100, começa em 70:** servindo cai 5 por minuto, sem serviço 2; livre sobe 2,5 até 80; de noite não muda, só com a noite no Recanto. Brinquedo +6, brincar com gente +5, noite no Recanto +10, carinho +4 (repetir vale 0,7 do anterior; zera em 20 min), tapa −4. Fugirem dele não tira nada.
- **Três fases, no corpo:** normal; abaixo de 60, cansado (20% mais devagar, orelha caída, cauda arrastando, para pra respirar, boceja); abaixo de 30, irritado (descansa emburrado, termina o que começou).
- **Birra no zero:** termina o serviço, corre pro mato, não atende chamado e volta no outro dia. Os hábitos de ajudar perdem 5%, sem nunca chegar a zero. O botão só volta com a alegria em 50.
- **Solto,** termina o que leva, se espreguiça e sai correndo.
- **O que ele solta não vira comida dele:** a árvore com a marca `do_tutu` que para ao lado dele continua da vila (`avora.pousar`). Toda carga que ele larga leva a marca.
- Suíte `tutu_ajudar_test` (aceita os nomes dos casos). A de física de verdade é `larga_arvore`: as outras não derrubam árvore. TUT-31 a 36 e TUT-55 na [bateria](testes/bateria-jogando.md).

### Coletor avançado

- **`tutu_coletor.gd` (`tutu.coletor`), 15 no Livro (`tutu_coletor`), nos dois modos.** Madeira, pedra e comida pro armazém ou celeiro voam de até 28 m; mais longe, ele anda até dar. Material de obra segue a pé.
- **A vaga é passada dele pra carga antes de lançar** (`entradas` com o id do nó), e a pilha no ar continua toda reservada: não some do total, não encontra gente nem prédio, e ninguém pega dela. A posição é uma curva, sem física. `atualizar_voos` e a mão pulam o que está em `no_ar`.
- **Destino demolido no caminho:** cai lá mesmo e volta a ser de todos. Sem vaga, sobra no pátio.
- Save: `jogada` na própria pilha ou árvore, sem índice. Sem destino ao abrir, a carga vai pro fim da curva, nunca cai no meio (podia ser o mar).

### Vida à toa

- **`tutu_vida.gd` (`tutu.vida`)** é como o recanto: `cuidar(dt)` devolve true enquanto for dono do turno, `largar()` deixa ele em pé. Lugares e o que ele faz em cada um são dados (`LUGARES`, `DURA`). **Todo motivo novo de interromper o Tutu chama `tutu.acordar(segundos)`**, que larga a vida à toa e o recanto.
- **Soneca de dia (`tutu_soneca.gd`, `tutu.soneca`; Jean, 30 dez):** uma ou duas por dia, de 90 a 150 s, no máximo 200 s somados (uns 22% do dia claro). No feno do Recanto, se ele está a até 45 m, ou enrolado na grama; na grama, só chuva a menos de 14 m impede ou interrompe o sono. Só livre. Cansado ou depois de comer alguém, mais. `tutu.dormindo()` vale pros dois lugares, e tudo que acorda ele passa por `tutu.acordar`. **Não tira a vez de nada:** o tempo dormido volta como disposição (`disposto`), com a espera do próximo ato correndo em dobro. Não ensina nada nem entra no livrinho. Save: `cidade.soneca_tutu`.
- **Brincar:** até quatro pessoas à toa a 7 m; elas ficam em `passeio_pausa` com gesto e `disponivel_em` à frente, então nenhuma tarefa as pega no meio.
- **Medo dele:** `animo.medo_tutu`, com repetição própria, entra por `animo.assustar_do_tutu(ato, vitima)` e só com testemunha que não seja a vítima. O mural mostra a soma (`medo_total`). O bônus de trabalho e fé, o tremer da mão, o fim da proteção e o alinhamento olham só `medo`. **De propósito,** o medo dele tira felicidade, e por ela pode baixar de leve o rendimento de trabalho, obra e fé: é o preço de um Tutu mau. Com 8 ou mais, quem está à toa se afasta dele (`espantar`) e o convite vira a cena triste.
- **Largando um hábito:** com tapa e abaixo de metade da vontade de nascença, metade das vezes ele vai, olha o alvo, olha pra mão e desiste (`habitos.hesita`).
- **Livrinho:** `ui/livrinho_tutu.gd`, aberto pelo cartão dele. **Na tela ele se chama Aprendizados**; "livrinho" é só o nome no código. O gosto é uma barrinha dourada sem número (a `vontade` de 0 a 1), e zero diz "nunca mais". Abas "Na vila" e "Brinquedos": aba nova é uma entrada em `ABAS`, com os tipos de ação que moram nela, e a que não tem nada que ele possa fazer some. A lista inteira tem de caber em 1280 × 720, sem rolar. O que é comum com o Livro da Criação está em `ui/paginas.gd`; quem pergunta se há livro aberto usa `vila.lendo_livro()`.
- Suíte `tutu_test` (aceita os nomes dos casos). O dia dele em números: `tests/tutu_sim.gd`. TUT-11 a 19 na [bateria](testes/bateria-jogando.md).

### Cocô

- **`tutu_coco.gd` (`tutu.coco`)** é dono do turno enquanto `ativo()`, entre a birra e a brincadeira. `tutu.acordar` larga o cocô no chão. Um por dia, dois se comeu alguém (`encher`), só livre e de dia, num canto de grama, e sem interromper brinquedo do Recanto; depois cheira e sorteia só entre os atos do cocô e deixar lá (`tutu.decidir(ATOS)`). O que ficou continua no sorteio de sempre.
- **Enterrar (bom):** leva até a beira de um campo crescendo a até 45 m, ou enterra ali mesmo. Fica o montinho por um dia, e a chuva não leva. **Adubo (30 dez):** `tutu_coco.adubar()` diz quem aduba quem, uma vez por segundo e a cada cocô que entra ou sai: cada um, solto ou enterrado, pega até 3 campos crescendo a até 10 m da beira, os mais perto que ainda estão sem. `campo.adubo` são os segundos que restam, e enquanto é maior que zero o campo cresce a `campos.COM_ADUBO` (1,15). Nunca soma dois. Sai do que está no chão, então não vai no save. **Comer (neutro):** careta. **Jogar em aldeão (mau):** de até 9 m, sempre acerta adulto na rua, nunca grávida, nem se engravidar com ele no ar (aí só suja o chão); ele cai (`derrubar`), levanta e corre; medo do Tutu +4.
- **Na porta de casa (mau, pesa metade; Jean, 29 dez):** com vontade de fazer, ele sorteia entre a porta (`coco_na_porta`, 0,35) e um cantinho (`NO_CANTO`). Casa pronta, sem reforma e com gente, a até 45 m, na grama ao lado da porta (`na_porta_de`), nunca na rua, e nunca na proteção do começo. Uma por vez na vila (`porta`), uma por dia (`dia_da_porta`). **Não gasta o cocô do dia:** assim enterrar, comer e jogar seguem na frequência de antes. O ato começa ao agachar e acaba depois da fuga; interrompido na fuga, já conta.
- **O efeito:** quem mora ali fica com 5 a menos (`coco.tira(casa)`, somado em `animo.de`) até a chuva lavar ou ele sumir. O texto da casa diz "cocô na porta", e com o mural aberto a carinha do motivo aparece em cima dele. Os outros atos não mexem no cocô da porta; sem a casa, ele vira um como os outros.
- **No chão** ele some em 10 min, com chuva a até 10 m (`milagres` chama `coco.chover`) ou com obra em cima (`arrumar`, a cada segundo). Até 6 de cada. Não é sólido, não está em `caixas` e a mão não pega.
- **Modelos do GPTÉCO** em `modelos/tutu/*.res`, feitos dos GLB de `ferramentas/tutu` por `guardar.gd` (abre sem importar). A forma é a dele; `guardar.gd` só multiplica o tom, porque a luz do jogo escurecia. As mosquinhas são código.
- Save: `cidade.coco_tutu` (`porta`, o índice em `cocos`, e `dia_da_porta` são opcionais). O que está na pata volta no chão; o que está no ar já foi jogado e some.

### Comer gente

- **`tutu_fome.gd` (`tutu.fome`)** tem as travas (`pode`): nunca criança, grávida ou quem leva pedido; 20 moradores ou mais; sobram 4 homens **e** 4 mulheres adultos, fora os idosos, seja quem for a pessoa; 1.200 s entre uma e outra (`cheio`, `cidade.tutu_cheio` no save); nunca na proteção do começo. Conferidas ao escolher, ao pegar e ao engolir: mudou, a pessoa desce viva.
- **Pega como quem vai jogar** (`tutu.intencao`) e segura 4 s sem nenhum aviso; o cartão diz só "Segurando aldeão". Tapa solta viva. Sai da vila por `velhice.tirar(m)`, **o caminho de toda morte que não é no mar**.
- **Ritmo:** começa em 0,12. Cada pessoa comida depois de outra que passou sem tapa sobe a vontade 25% do que falta (`gosto`); repreendido, sobe só os 2% de sempre. Quatro tapas de nascença zeram, e com dois ele já hesita.
- **Primeira vez garantida (`fome.primeira_vez`):** a partir de uma hora sorteada entre o início do entardecer do dia 2 e o fim do amanhecer do dia 3 (salva em `cidade.tutu_primeira_em`), sem ninguém comido e sem lição nisso (`habitos.conhecida`, que já vai no save), `decidir` escolhe esse ato assim que `procurar` acha alguém. Vale uma vez: comeu ou levou tapa na hora, dali em diante é sorteio. Não vale com a vontade em zero nem no Só ajudar; solto, volta a valer.
- Medo do Tutu +30, com testemunha, sem mexer na barra do jogador. Carinho ensina só 10%, e cada pessoa comida pesa 0,10 na índole.
- Suíte `tutu_coco_test` (aceita os nomes dos casos); TUT-37 a 43 na [bateria](testes/bateria-jogando.md).

### Milagres do Tutu

- **`tutu_milagres.gd` (`tutu.milagre`)** é dono do turno enquanto `ativo()`, depois do cocô. Chuva e Fogo, 10 cada no Livro (`tutu_chuva`, `tutu_fogo`). **O cartão só existe depois que o jogador lança aquele milagre** (`milagres.gastar` → `essencia.lancou` → `deus.lancados`), com um recado. Milagre novo ganha o par dele com `milagre = "Nome"` em `CONHECIMENTOS`, uma linha em `ACOES` e o caso em `procurar` e `comecar`.
- **Quem paga é o fôlego:** um a cada 1.200 s, dos dois juntos (`descanso`, `cidade.tutu_descanso` no save), só livre e de dia. Interrompido antes de lançar, não gasta.
- **Nada vai pro jogador:** a chuva dele nasce com `util = true` e o fogo passa `do_tutu` a `milagres.explodir`. Sem fé, alinhamento, ajuda, marco nem medo do deus. Milagre novo dele precisa do mesmo cuidado.
- **Chuva (bom, 0,50):** no sorteio, vai até o campo em que ela adianta mais trigo, contando os vizinhos (pelo menos 60 s somados), a até 60 m; sem campo, onde há mais mudas. Ao chegar e ao chamar, `ainda_rega` confere de novo: nada pra molhar ou já chovendo, larga sem gastar o fôlego. **Incêndio não espera sorteio:** a árvore some em 3 a 4,5 s, então `explodir` chama `socorrer`, e, se a explosão pegou em alguma coisa (`pegou_fogo`, 7 m), ele, se estiver à toa a até 40 m, chama a chuva dali mesmo (a vontade decide). Por isso não existe "correr e avisar".
- **Fogo (mau, 0,15):** só brinca com uma chama na pata, a mais de 20 m de gente, árvore, campo e prédio (`isolado`, conferido de novo antes de acender). **Perigoso** só com vontade de 0,60 ou mais, última lição de carinho e fora da proteção do começo: mira 4 s numa árvore ou num adulto, de 9 a 15 m, e joga. Alvo, distância, proteção e outro fogo são conferidos de novo no lançamento; um tapa na mira cancela. Nunca pega em criança nem em grávida.
- **O fogo do jogador fere e pode matar ([vida](#vida-de-aldeões-e-tutu)); o do Tutu fere e nunca mata.** Nenhum queima prédio: se um dia queimar casa, rever estas travas.
- Medo do Tutu +25, com testemunha que não esteja pegando fogo.
- Suíte `tutu_milagres_test` (aceita os nomes dos casos); TUT-44 a 49 na [bateria](testes/bateria-jogando.md).

### Recanto do Tutu

- Construção básica na aba Comunidade, livre desde o começo e fora do Livro da Criação: 6 madeiras e 4 pedras, lote de 8,3 m, obra de 70 s, **uma por cidade** (`Ficha.unico`: a segunda é recusada pelo molde e não dá pra copiar). Modelo em `recanto_modelo.gd` (3 superfícies, materiais do poço), regras em `recanto.gd`.
- **Lote aberto:** pronto, ele continua inteiro em `vila.fixos` (molde, ímã, pilhas e árvores tratam como prédio), mas só fecha o que é sólido.
- **Quem marca grade pergunta `recanto.tampa(lote, folga, p)` em vez de `cobre(lote.grow(folga), p)`; física, mão e queda usam `recanto.partes()`.** Em obra, o lote fecha inteiro como os outros.
- **Tutu:** `recanto.cuidar(dt)` é chamado em `tutu.atualizar` depois da carga e da vida à toa e antes da árvore, e devolve true enquanto for dono do turno.
- **Brinquedos:** o recanto nasce só com a cama. Arranhador, novelo e peixe custam 5 cada no Livro, ramo Tutu, e o cartão pede o Recanto pronto. São itens em `brinquedo.gd` (`TODOS`) com modelo em `brinquedos_modelo.gd`. **Quem manda é `deus.conhecimentos`** (`recanto.tem(id)`): recanto demolido e refeito volta com eles. `recanto.ganhar(id)` aprende e `por_brinquedos()` põe; o que é sólido espera sair quem estiver no lugar (`tem_gente`).
- **Novelo e peixe (Jean, 29 dez):** ele faz carinho, bate ou joga longe, sorteado pela vontade de cada jeito (`Brinquedo.JEITOS` diz o hábito; de nascença, 3, 4 e 3 em 10); o arranhador só arranha. **Os três se ensinam** com carinho e tapa, valem pra todos os soltos e não mexem na índole; existem com um solto aprendido (`habitos.SOLTOS`). O ato vai de pegar o brinquedo até largar, e o de jogar, até trazer de volta. Zerou os três, ele só procura o arranhador (`quer`). Jogado (`tutu_brincadeira.gd`), ele corre atrás, brinca lá e traz na boca. **O brinquedo nunca se perde:** no mar, em cima de prédio, sem caminho, interrompido, anoitecendo, com o Recanto demolido ou em 75 s ele reaparece no lugar, e no save está sempre lá. No ar não encosta em nada. Desde a escolha do jeito até terminar a brincadeira, o Tutu não está à toa para chamados. Quem encerra a ida (`largar`, `desistir`) limpa o `jeito`, senão ele nunca mais fica à toa.
- **Turno no recanto:** `fazendo` (dormir, cochilar ou o `faz` do brinquedo) e `fase` (indo, entrando, nele, levantando). Todo motivo novo de interromper o Tutu chama `tutu.acordar(segundos)`. Com `animacao.peso` alto ele não anda. As poses saem de `animacao_tutu.posar(nome)` e se misturam com a de pé por `peso`. De noite dorme até amanhecer; de dia, uma vontade de brincar a cada 150 a 260 s, só livre e sem árvore escolhida; o cochilo tem [hora própria](#vida-à-toa). `soltar_preso()` tira ele em linha reta se um prédio fechar a entrada.
- **Visitas:** `iniciar_passeio` pergunta `recanto.visita()` (30%, até 3 ao mesmo tempo, até 60 m, só de dia).
- **Luz:** uma malha somada à cor com o parâmetro `noite`, sem luz de verdade nem sombra.
- **Save:** campo opcional `recanto` no nível de cima; os brinquedos não estão nele, vêm dos conhecimentos. Suíte `recanto_test` (aceita os nomes dos casos depois de `--`).

## Suítes

### Vila pronta pra testar

- **Suíte que precisa de vila pronta** usa `godot/vila_pronta.gd` (`Avora.pronta = Pronta`, `Pronta.rua(v, rumo, longe, piso)`, `Pronta.estoque(v)`); o jogo nunca usa.

### Suítes sem tópico próprio

- Suítes `toque_test`, `lote_girado_test`, `rua_torta_test`, `brilho_da_rua_test`, e casos novos em `desejos_test`, `gestos_test` e `essencia_test`; na [bateria](testes/bateria-jogando.md), ARV-29, OBR-30 a 32, EST-35 e 36, GES-20, OFI-25, ESS-21 e 22, ANI-15.
